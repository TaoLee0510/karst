# kn_ua_p3_test_lib_Ver2.R -- Ver2 (fix round UA_P3F): helpers of the tests of line UA, pre-diagnostic P3 (R/tests/test_ua_p3_Ver2.R): made-up models with fine-grid answers, and a made-up study folder under tempdir() with stored
# records of the form the earlier studies wrote. A new file. No real record is read. Needs KT_STUDY (the study folder) and KT_CODE (the folder whose own files are tested) set by the caller.

# ---- made-up models ------------------------------------------------------------------------------------------------------------------------

# A Gaussian ell with precision A over zeta_1..S, g_1..S and `extra` further variables; the first two states are majors.
kt_gauss <- function(E, S = 4L, extra = 3L, seed = 7L, h = exp, dh = exp) {
  set.seed(seed)
  n <- 2L * S + extra
  A <- (crossprod(matrix(stats::rnorm(n * n), n)) + diag(n)) * 40
  uhat <- stats::rnorm(n, 0, 0.2)
  s <- seq(0.98, by = -0.01, length.out = S)
  model <- E$kup3_model(uhat, ell = function(u) -0.5 * sum((u - uhat) * (A %*% (u - uhat))), grad = function(u) -as.numeric(A %*% (u - uhat)), hess = function(u) A,
                        solve = function(rhs) base::solve(A, as.matrix(rhs)), zeta = seq_len(S), g = S + seq_len(S), s = s, majors = 1:2, omega = c(3, 1), h = h, dh = dh)
  # the package's mode value and model sd, worked out apart from the code under test
  C <- base::solve(A)
  w <- c(3, 1) / 4
  one <- function(i) {
    value <- s[i] * h(uhat[S + i]) - sum(w * s[1:2] * h(uhat[S + 1:2]))
    cvec <- numeric(n)
    cvec[S + i] <- s[i] * dh(uhat[S + i])
    cvec[S + 1:2] <- cvec[S + 1:2] - w * s[1:2] * dh(uhat[S + 1:2])
    c(value, sqrt(sum(cvec * (C %*% cvec))))
  }
  v <- vapply(seq_len(S), one, numeric(2))
  states <- data.frame(karyotype = paste0("s", seq_len(S)), y0 = c(100, 50, rep_len(c(0, 1), S - 2L)), y1 = c(80, 40, rep_len(c(0, 1), S - 2L)),
                       major = seq_len(S) <= 2L, mode = v[1L, ], sd_model = v[2L, ], sd_cal = 1.3 * v[2L, ], stringsAsFactors = FALSE)
  list(model = model, states = states)
}

# One node with two latent variables (zeta, g): prior zeta ~ N(0, 1), g ~ N(0, res^2), counts y at days 0 and dt, value s exp(g). A = the expected information at the mode (the package's A);
# hess = the observed curvature. `answer`: posterior mean and sd of the value on an 801 x 801 grid, +-8 sd of C.
kt_one_node <- function(E, y, dt, res, s = 0.98, grid_n = 801L) {
  logp <- function(z, g) -0.5 * z^2 - 0.5 * g^2 / res^2 + y[1L] * z - exp(z) + y[2L] * (z + (s * exp(g) - s) * dt) - exp(z + (s * exp(g) - s) * dt)
  grad <- function(u) {
    m0 <- exp(u[1L]); m1 <- exp(u[1L] + (s * exp(u[2L]) - s) * dt); d <- s * exp(u[2L]) * dt
    c(-u[1L] + y[1L] - m0 + y[2L] - m1, -u[2L] / res^2 + (y[2L] - m1) * d)
  }
  hess <- function(u) {
    m0 <- exp(u[1L]); m1 <- exp(u[1L] + (s * exp(u[2L]) - s) * dt); d <- s * exp(u[2L]) * dt
    matrix(c(1 + m0 + m1, m1 * d, m1 * d, 1 / res^2 + m1 * d^2 - (y[2L] - m1) * d), 2L)
  }
  u <- c(0, 0)
  for (it in 1:200) {
    step <- base::solve(hess(u), grad(u))
    a <- 1
    while (logp(u[1L] + a * step[1L], u[2L] + a * step[2L]) < logp(u[1L], u[2L]) - 1e-12 && a > 1e-8) a <- a / 2
    u <- u + a * step
    if (max(abs(grad(u))) < 1e-11) break
  }
  m1 <- exp(u[1L] + (s * exp(u[2L]) - s) * dt); d <- s * exp(u[2L]) * dt
  A <- diag(c(1, 1 / res^2)) + exp(u[1L]) * matrix(c(1, 0, 0, 0), 2L) + m1 * matrix(c(1, d, d, d^2), 2L)
  C <- base::solve(A)
  model <- E$kup3_model(u, ell = function(v) logp(v[1L], v[2L]), grad = grad, hess = hess, solve = function(rhs) base::solve(A, as.matrix(rhs)), zeta = 1L, g = 2L, s = s,
                        majors = integer(0), omega = numeric(0))
  value <- s * exp(u[2L]); sd <- s * exp(u[2L]) * sqrt(C[2L, 2L])
  states <- data.frame(karyotype = "n", y0 = y[1L], y1 = y[2L], major = FALSE, mode = value, sd_model = sd, sd_cal = sd, stringsAsFactors = FALSE)
  zs <- u[1L] + seq(-8, 8, length.out = grid_n) * sqrt(C[1L, 1L]); gs <- u[2L] + seq(-8, 8, length.out = grid_n) * sqrt(C[2L, 2L])
  answer <- function() {
    L <- outer(zs, gs, logp)
    W <- exp(L - max(L)); wg <- colSums(W) / sum(W)
    m <- sum(wg * s * exp(gs))
    c(mean = m, sd = sqrt(sum(wg * (s * exp(gs) - m)^2)))
  }
  list(model = model, states = states, answer = answer)
}

# Three latent variables (zeta, g, b) with b given g Gaussian about m g^2 with precision k0 exp(kappa g): the Laplace approximation over b is exact, so `full` has a fine-grid answer on (zeta, g),
# and b's conditional mode is not linear in (zeta, g).
kt_cond <- function(E, y = c(0, 1), dt = 26, res = 0.2, kappa = 4, m = 3, k0 = 100, s = 0.98, grid_n = 801L) {
  f <- function(z, g) -0.5 * z^2 - 0.5 * g^2 / res^2 + y[1L] * z - exp(z) + y[2L] * (z + (s * exp(g) - s) * dt) - exp(z + (s * exp(g) - s) * dt)
  logp <- function(u) f(u[1L], u[2L]) - 0.5 * k0 * exp(kappa * u[2L]) * (u[3L] - m * u[2L]^2)^2
  grad <- function(u) {
    z <- u[1L]; g <- u[2L]; b <- u[3L]; m0 <- exp(z); m1 <- exp(z + (s * exp(g) - s) * dt); d <- s * exp(g) * dt; P <- k0 * exp(kappa * g); r <- b - m * g^2
    c(-z + y[1L] - m0 + y[2L] - m1, -g / res^2 + (y[2L] - m1) * d - 0.5 * kappa * P * r^2 + P * r * 2 * m * g, -P * r)
  }
  num_hess <- function(u) {
    H <- matrix(0, 3L, 3L)
    for (j in 1:3) { e <- numeric(3L); e[j] <- 1e-5; H[, j] <- -(grad(u + e) - grad(u - e)) / 2e-5 }
    (H + t(H)) / 2
  }
  u <- c(0, 0, 0)
  for (it in 1:200) {
    step <- base::solve(num_hess(u), grad(u))
    a <- 1
    while (!(logp(u + a * step) >= logp(u) - 1e-12) && a > 1e-8) a <- a / 2
    u <- u + a * step
    if (max(abs(grad(u))) < 1e-10) break
  }
  A <- num_hess(u)
  C <- base::solve(A)
  model <- E$kup3_model(u, ell = logp, grad = grad, hess = num_hess, solve = function(rhs) base::solve(A, as.matrix(rhs)), zeta = 1L, g = 2L, s = s, majors = integer(0), omega = numeric(0))
  zs <- u[1L] + seq(-8, 8, length.out = grid_n) * sqrt(C[1L, 1L]); gs <- u[2L] + seq(-8, 8, length.out = grid_n) * sqrt(C[2L, 2L])
  answer <- function() {
    L <- outer(zs, gs, f) - matrix(0.5 * kappa * gs, grid_n, grid_n, byrow = TRUE)
    W <- exp(L - max(L)); wg <- colSums(W) / sum(W)
    mm <- sum(wg * s * exp(gs))
    c(mean = mm, sd = sqrt(sum(wg * (s * exp(gs) - mm)^2)))
  }
  list(model = model, answer = answer)
}

# ---- a made-up study folder -----------------------------------------------------------------------------------------------------------------

# A record with its completed run record, as the earlier studies wrote them. Returns the sha256 of the record.
kt_store <- function(f, rec, items = list()) {
  dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE)
  saveRDS(rec, f)
  sha <- digest::digest(file = f, algo = "sha256")
  info <- do.call(kn_run2_info, c(list(status = "ok", result_sha256 = sha), items))
  utils::write.table(info, paste0(f, ".run.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
  sha
}
kt_tsv <- function(x, f) { dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE); utils::write.table(x, f, sep = "\t", quote = FALSE, row.names = FALSE, na = "NA"); f }

# The frozen parts of a made-up study: the split guard's design tables, the spec and its gate, the files whose hashes the code takes. Returns the folder.
kt_study_base <- function(ids, name = "kt_p3") {
  fs <- file.path(normalizePath(tempdir()), name)
  unlink(fs, recursive = TRUE)
  files <- unique(c("design/D_UA_P3_r2.md", "R/kn_ua_p3_quadrature_Ver2.R", "R/kn_ua_p3_pick_Ver2.R", "R/kn_ua_fit.R", "R/kn_ua_s2a_lib.R", "R/kn_ua_f1c.R", "R/kn_ua_s1_io.R", kua2_deps(c("fit", "fc"))))
  for (f in files) {
    src <- if (file.exists(file.path(KT_CODE, f))) file.path(KT_CODE, f) else file.path(KT_STUDY, f)
    dir.create(dirname(file.path(fs, f)), recursive = TRUE, showWarnings = FALSE); stopifnot(file.copy(src, file.path(fs, f)))
  }
  dt <- file.path(fs, "design", "tables")
  kt_tsv(data.frame(population_id = c(paste0("pop_", ids), "pop_sealed"), split = c(rep("development", length(ids)), "sealed")), file.path(dt, "populations.tsv"))
  kt_tsv(data.frame(dataset_id = ids, population_id = paste0("pop_", ids), split = "development"), file.path(dt, "datasets.tsv"))
  kt_tsv(data.frame(bias_dataset_id = "bias_1", split = "sealed"), file.path(dt, "datasets_bias.tsv"))
  kt_tsv(data.frame(landscape_id = "land_1", split = "sealed"), file.path(dt, "landscapes.tsv"))
  dir.create(file.path(fs, "log"), recursive = TRUE, showWarnings = FALSE)
  writeLines(c("PASS", "345c0a59e0326ff96e0f8bf8f3b77cef19dbf048005255a0024a693b0831548c  design/D_UA_P3_r2.md"), file.path(fs, "log", "gate_ua_p3_spec.txt"))
  kn_split_guard_start(tables_dir = dt)
  fs
}
kt_pilot_gate <- function(fs, pilot_sha) {
  writeLines("# a made-up drawing script", file.path(fs, "R", "kt_draw.R"))
  writeLines(c("PASS", paste("pilot table", pilot_sha), paste0(digest::digest(file = file.path(fs, "R", "kt_draw.R"), algo = "sha256"), "  R/kt_draw.R")), file.path(fs, "log", "gate_ua_s1_pilot.txt"))
}

# Writes the stored unit table (own), the unit records, K0 records, fit records, data sets, truth objects and the pilot table. `sets`: one row per data set (dataset_id, rate_id, base_seed, group,
# design_id, beta, pilot ua_group, event). `parts(i, row)` gives list(counts, fit_record (without ids), map, truth_nodes).
kt_stored <- function(fs, sets, parts) {
  S <- KL2G$src
  rows <- list()
  for (i in seq_len(nrow(sets))) {
    s <- sets[i, ]; ds <- s$dataset_id; rate <- s$rate_id; gen <- "made_up"
    p <- parts(i, s)
    ds_sha <- kt_store(file.path(fs, S$own_data, "datasets", gen, paste0(ds, ".rds")), list(dataset_id = ds, counts = p$counts))
    fit_id <- paste0(ds, "__fit__karst__oracle__none")
    fit_sha <- kt_store(file.path(fs, S$run2, "fits", "karst", rate, paste0(fit_id, ".rds")), p$fit_record)
    K <- list(dataset_id = ds, method = "karst", map = p$map, beta_fit = s$beta, beta_forecast = s$beta, seeds = kn_run2_seed(kn_run2_fc_seed_keys(ds)),
              fit_ids = data.frame(fit_id = fit_id, sha256 = fit_sha, stringsAsFactors = FALSE))
    k_id <- paste0(ds, "__fc__karst__oracle__none")
    k_sha <- kt_store(kn_run2_out_file(file.path(fs, S$run2), list(kind = "forecast", method = "karst", rate_id = rate, row_id = k_id)), K, list(`cmp:input_sha256:dataset` = ds_sha))
    urow <- paste0(ds, "__l2d_a4o_units")
    mem <- data.frame(member = c("K0", "T", "N"), status = "ok", source_member = c("K0", "T", "N"),
                      forecast_id = c(k_id, paste0(ds, "__t"), paste0(ds, "__n")), stringsAsFactors = FALSE)
    kt_store(file.path(fs, S$a4own, paste0("a4_units_", S$units_tag), rate, paste0(urow, ".rds")),
             list(dataset_id = ds, records = list(list(arm = "oracle", members = mem, checks = data.frame(member = c("K0", "T", "N"), done = TRUE))), inputs = c(`record:K0:oracle` = k_sha)))
    rows[[i]] <- data.frame(dataset_id = ds, population_id = paste0("pop_", ds), base_seed = s$base_seed, condition_id = "c1", set = "made_up", rate_id = rate, generator = gen, design_id = s$design_id,
                            split = "development", cutoff_day = 11, n_tp = 2, beta_own = format(s$beta, digits = 17), group = s$group, row_id = urow, stringsAsFactors = FALSE)
    kt_store(file.path(fs, S$run2, "truths", "truth", rate, paste0(ds, "__truth.rds")), list(dataset_id = ds, status = "ok", truth = list(nodes = p$truth_nodes, truth_valid = TRUE)))
  }
  tabs <- file.path(fs, S$a4own, "tables")
  tf <- kt_tsv(do.call(rbind, rows), file.path(tabs, S$units_table[["own"]]))
  kt_tsv(data.frame(role = "output", file = basename(tf), sha256 = kn_run2_sha256(tf), stringsAsFactors = FALSE), file.path(tabs, S$units_manifest[["own"]]))
  pil <- data.frame(slot = seq_len(nrow(sets) + 1L), ua_group = c(sets$ua_group, "bg-G"), dataset_id = c(sets$dataset_id, NA), base_seed = c(sets$base_seed, NA), rate_id = c(sets$rate_id, NA),
                    design_id = c(sets$design_id, NA), beta_own = c(format(sets$beta, digits = 17), NA), event = c(sets$event, NA), split = "development", stringsAsFactors = FALSE)
  # empty slots as the drawn table holds them: group and base are set, everything that would name a data set is NA (first, in the middle and at the end)
  empty <- data.frame(slot = 900L + 1:3, ua_group = "pool3", dataset_id = NA, base_seed = sets$base_seed[1:3], rate_id = NA, design_id = NA, beta_own = NA, event = NA, split = "development",
                      stringsAsFactors = FALSE)
  pil <- rbind(empty[1L, ], pil[1:2, ], empty[2L, ], pil[-(1:2), ], empty[3L, ])
  pf <- kt_tsv(pil, file.path(fs, "design", "tables", "ua_pilot_360.tsv"))
  psha <- kn_run2_sha256(pf)
  kt_pilot_gate(fs, psha)
  list(pilot = pf, pilot_sha = psha)
}
