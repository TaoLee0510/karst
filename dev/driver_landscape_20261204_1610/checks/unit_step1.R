# Unit tests of W1.3 (metrics, analysis, decision table, forecast engine) on a
# toy lattice with known answers.
#
#   Rscript checks/unit_step1.R
#
# Writes checks/out/unit_step1.txt: one line per test, PASS, FAIL or SKIP,
# with what was compared. Light: no fit, no simulation.

study <- local({
  arg <- grep("^--file=", commandArgs(FALSE), value = TRUE)
  if (length(arg)) normalizePath(file.path(dirname(sub("^--file=", "", arg[[1L]])), "..")) else getwd()
})
Sys.setenv(DL_STUDY = study)
for (f in c("dl_landscape.R", "dl_design.R", "dl_generate.R", "dl_score.R", "dl_edges.R", "dl_forecast.R", "dl_analyse.R")) {
  source(file.path(study, "R", f))
}
out_file <- file.path(study, "checks", "out", "unit_step1.txt")
dir.create(dirname(out_file), recursive = TRUE, showWarnings = FALSE)

results <- data.frame(test = character(), result = character(), detail = character(), stringsAsFactors = FALSE)
check <- function(name, expr) {
  r <- tryCatch(expr, error = function(e) list(ok = FALSE, detail = paste("error:", conditionMessage(e))))
  res <- if (isTRUE(r$skip)) "SKIP" else if (isTRUE(r$ok)) "PASS" else "FAIL"   # NA is a FAIL
  results[nrow(results) + 1L, ] <<- list(name, res, r$detail)
  cat(sprintf("%-4s %s: %s\n", res, name, r$detail))
}
near <- function(a, b, tol = 1e-12) isTRUE(all(abs(a - b) <= tol))

# ---- Toy lattice -----------------------------------------------------------------
# Three chromosomes, copy numbers 1-8, a two-wave GRF background whose fitness
# is positive near the observed karyotypes, one step driver on chromosome 1
# (gain, reference 2, m = 2).
toy_centroids <- matrix(c(0.5, 1.5, 2.5, 3.5, 2.5, 1.0), nrow = 2L, byrow = TRUE)
toy_wavelength <- 1.3
toy_driver <- list(chr = 1L, dir = 1L, ref = 2L, m = 2, shape = "step")
toy_control_driver <- list(chr = 1L, dir = 1L, ref = 2L, m = 1, shape = "none")
toy_scoring <- list(min_cn = 1L, max_cn = 8L, d1_cap = 2000L, d2_cap = 2000L)
toy_labels <- c("2.2.2", "3.2.2", "2.3.2", "3.3.2", "2.2.3", "3.2.3", "2.1.2", "3.1.2", "2.2.1", "3.2.1",
                "2.4.2", "2.2.4", "3.1.1", "3.3.3", "2.3.3", "2.1.3", "2.4.3", "2.3.1")
toy_counts <- function() {
  counts <- cbind(c(40, 20, 10, 8, 9, 7, 6, 5, 4, 3, 0, 2, 0, 1, 2, 0, 1, 0), c(30, 35, 9, 12, 6, 9, 3, 7, 2, 4, 2, 0, 3, 2, 0, 1, 0, 2))
  rownames(counts) <- toy_labels
  colnames(counts) <- c("0", "10")
  storage.mode(counts) <- "integer"
  counts
}
make_toy <- function(id, driver = toy_driver, role = "driver", control_id = "toy_ctl", landscape_id = "L1",
                     arm = "A3", label = "T50", depth = "main", counts = toy_counts()) {
  ds <- list(dataset_id = id, landscape_id = landscape_id, wavelength_class = "toy", timing = "a", arm = arm,
             role = role, control_id = if (role == "driver") control_id else NA_character_,
             timepoint_label = if (role == "driver") label else NA_character_, depth_label = depth,
             t0_day = 0, t1_day = 10, interval = 10, beta = 5e-5, counts = counts, driver = driver,
             t1_day_moved_by = 0, t1_day_was_moved = FALSE,
             truth = list(centroids = toy_centroids, wavelength = toy_wavelength, abm_delta_t = 0.1, driver = driver,
                          forecast_day = 20, favoured_t0 = c(c1 = 0.3), favoured_t1 = c(c1 = 0.5)))
  ds$nodes <- dl_nodes(ds, toy_scoring)
  ds
}
toy_fit <- function(method, fitness, labels, sd = NA_real_, status = "ok", detail = "convergence=0", extract = NULL) {
  dl_fit_record(list(status = status, detail = detail, seconds = 1, extract = extract,
                     prediction = if (status == "ok") data.frame(karyotype = labels, fitness = fitness, fitness_sd = sd,
                                                                 stringsAsFactors = FALSE) else NULL), method)
}

arm <- make_toy("toy_arm")
ctl <- make_toy("toy_ctl", driver = toy_control_driver, role = "control", arm = "A0")
truth <- arm$nodes$truth_rate
labels <- arm$nodes$karyotype

check("toy lattice is usable", {
  e <- dl_edge_table(arm)
  f <- e[e$favoured, ]
  list(ok = all(c(f$truth_lo, f$truth_hi) > 0) && sum(f$both_observed) >= 5 && sum(f$n_observed == 1) >= 5 && all(f$dr != 0),
       detail = sprintf("%d nodes, true rates > 0 at both ends of every favoured edge; favoured edges: %d both observed, %d one observed",
                        nrow(arm$nodes), sum(f$both_observed), sum(f$n_observed == 1)))
})

check("edge table: favoured steps, orientation, observed ends", {
  e <- dl_edge_table(arm)
  k_lo <- stt_parse_karyotypes(e$lo)
  k_hi <- stt_parse_karyotypes(e$hi)
  fav <- e$favoured
  one_apart <- all(rowSums(abs(k_hi - k_lo)) == 1)
  orient <- all(k_lo[fav, 1] == 2 & k_hi[fav, 1] == 3) && all(!(e$chromosome[!fav] == 1 & k_lo[!fav, 1] == 2 & k_hi[!fav, 1] == 3))
  obs <- all(e$n_observed >= 1)
  dr_ok <- near(e$dr, e$truth_hi - e$truth_lo)
  # every partner pair of dl_favoured_partners() from observed karyotypes is a favoured edge
  obs_labels <- arm$nodes$karyotype[arm$nodes$distance == 0]
  part <- dl_favoured_partners(obs_labels, 1L, 1L, 2L)
  key <- function(a, b) paste(pmin(a, b), pmax(a, b))
  covered <- all(key(part$from, part$to) %in% key(e$lo[fav], e$hi[fav]))
  list(ok = one_apart && orient && obs && dr_ok && covered,
       detail = sprintf("one copy apart %s; favoured lo->hi is cn 2->3 on chr1 %s; >= 1 observed end %s; dr = hi - lo %s; all partners of observed karyotypes covered %s",
                        one_apart, orient, obs, dr_ok, covered))
})

check("M1 = 1 when predictions equal the truth", {
  e <- dl_edge_table(arm, list(m = data.frame(karyotype = labels, fitness = truth)))
  r <- dl_m1(e, "m")
  list(ok = near(r$value, c(1, 1, 1)), detail = paste(sprintf("%s %.15f (n %d)", r$version, r$value, r$n_edges), collapse = "; "))
})

check("M1 = 0.5 for halved differences (also with an additive shift)", {
  e <- dl_edge_table(arm, list(m = data.frame(karyotype = labels, fitness = 0.5 * truth + 3)))
  r <- dl_m1(e, "m")
  list(ok = near(r$value, c(0.5, 0.5, 0.5)), detail = paste(sprintf("%s %.15f", r$version, r$value), collapse = "; "))
})

check("M1 = 0 for flat predictions", {
  e <- dl_edge_table(arm, list(m = data.frame(karyotype = labels, fitness = 0.7)))
  r <- dl_m1(e, "m")
  list(ok = near(r$value, c(0, 0, 0)), detail = paste(sprintf("%s %g", r$version, r$value), collapse = "; "))
})

check("M1 missing below 5 edges", {
  e <- dl_edge_table(arm, list(m = data.frame(karyotype = labels, fitness = truth)))
  f <- which(e$favoured)
  keep4 <- e[c(which(!e$favoured), f[1:4]), ]
  keep5 <- e[c(which(!e$favoured), f[1:5]), ]
  a <- dl_m1(keep4, "m")
  b <- dl_m1(keep5, "m")
  r <- dl_recovery(c(1, 2, 3, 4), c(1, 2, 3, 4))
  list(ok = is.na(a$value[a$version == "all"]) && near(b$value[b$version == "all"], 1) && is.na(r[["value"]]),
       detail = sprintf("4 edges: %s; 5 edges: %s; dl_recovery on 4 pairs: %s", a$value[1], b$value[1], r[["value"]]))
})

check("M1 obs/unobs split", {
  e0 <- dl_edge_table(arm)
  # predictions: truth everywhere, then the unobserved ends of favoured edges
  # moved so that their differences are halved: obs = 1, unobs = 0.5.
  p <- stats::setNames(truth, labels)
  f <- e0[e0$favoured & e0$n_observed == 1, ]
  unobs_end <- ifelse(f$lo_observed, f$hi, f$lo)
  obs_end <- ifelse(f$lo_observed, f$lo, f$hi)
  # each unobserved end belongs to exactly one such edge here (checked)
  unique_ok <- !anyDuplicated(unobs_end)
  p[unobs_end] <- p[obs_end] + 0.5 * (p[unobs_end] - p[obs_end])
  e <- dl_edge_table(arm, list(m = data.frame(karyotype = labels, fitness = unname(p))))
  r <- dl_m1(e, "m")
  fe <- e[e$favoured, ]
  expect_all <- (sum(fe$dr[fe$both_observed]^2) + 0.5 * sum(fe$dr[fe$n_observed == 1]^2)) / sum(fe$dr^2)
  list(ok = unique_ok && near(r$value[r$version == "obs"], 1) && near(r$value[r$version == "unobs"], 0.5) &&
         near(r$value[r$version == "all"], expect_all) && r$n_edges[1] == r$n_edges[2] + r$n_edges[3],
       detail = sprintf("obs %.15f, unobs %.15f, all %.12f (expected %.12f); n all = n obs + n unobs: %d = %d + %d",
                        r$value[2], r$value[3], r$value[1], expect_all, r$n_edges[1], r$n_edges[2], r$n_edges[3]))
})

# Toy extract: the domain is the observed karyotypes and their partners; log
# birth = trend + residual with trend a linear function of copy numbers.
toy_extract <- function(ds, residual_scale = 0.05) {
  e <- dl_edge_table(ds)
  dom <- unique(c(ds$nodes$karyotype[ds$nodes$distance == 0], e$lo[e$favoured], e$hi[e$favoured]))
  k <- stt_parse_karyotypes(dom)
  co <- data.frame(name = c("intercept", paste0("dosage_chr", 1:3), paste0("curvature_chr", 1:3), "shell"),
                   term = c("intercept", rep("dosage", 3), rep("curvature", 3), "shell"),
                   chromosome = c(NA, 1:3, 1:3, NA), group = c(0, 1, 1, 1, 2, 2, 2, 4),
                   estimate = c(0.1, 0.3, -0.05, 0.02, -0.01, 0.005, 0, -0.04), se = 0.01, stringsAsFactors = FALSE)
  centre <- c(2.4, 2.1, 2.0)
  major <- c("2.2.2", "3.2.2")
  shell <- vapply(seq_len(nrow(k)), function(i) min(rowSums(abs(sweep(stt_parse_karyotypes(major), 2L, k[i, ], "-")))), numeric(1))
  dx <- sweep(k, 2L, centre, "-")
  trend <- as.numeric(0.1 + dx %*% co$estimate[2:4] + dx^2 %*% co$estimate[5:7] - 0.04 * shell^0.85)
  set.seed(11)
  residual <- residual_scale * stats::rnorm(length(dom))
  self <- 1 - 0.004 - 0.001 * rowSums(k) / 10
  log_birth <- trend + residual
  states <- data.frame(karyotype = dom, major = dom %in% major, shell = shell, log_birth = log_birth, trend = trend,
                       residual = residual, self = self, fitness_mean = self * exp(log_birth), stringsAsFactors = FALSE)
  list(states = states, coefficients = co, scales = c(dosage = 0.03, curvature = 0.01, interaction = 0.01, residual = 0.1),
       centre = centre, shell_power = 0.85, convergence = 0L, reference_fitness = 1.2, dropped = character(),
       observed_level = NULL)
}

check("M3: trend and residual parts add up to M1 on the domain edges", {
  x <- toy_extract(arm)
  pred <- data.frame(karyotype = x$states$karyotype, fitness = x$states$fitness_mean - x$reference_fitness)
  e <- dl_edge_table(arm, list(karst_default = pred))
  r <- dl_m3(e, x, e$dp_karst_default)
  use <- e$favoured & e$lo %in% x$states$karyotype & e$hi %in% x$states$karyotype
  m1_direct <- dl_recovery(e$dp_karst_default[use], e$dr[use])[["value"]]
  x0 <- x
  x0$states$residual <- 0
  x0$states$log_birth <- x0$states$trend
  x0$states$fitness_mean <- x0$states$self * exp(x0$states$trend)
  pred0 <- data.frame(karyotype = x0$states$karyotype, fitness = x0$states$fitness_mean)
  e0 <- dl_edge_table(arm, list(karst_default = pred0))
  r0 <- dl_m3(e0, x0, e0$dp_karst_default)
  list(ok = near(r$m3_trend + r$m3_residual, r$m1_domain, 1e-14) && near(r$m1_domain, m1_direct, 1e-12) &&
         r$max_abs_dp_mismatch < 1e-12 && near(r0$m3_residual, 0, 1e-14) && near(r0$m3_trend, r0$m1_domain, 1e-14) &&
         r$n_edges_domain >= 5,
       detail = sprintf("trend %.6f + residual %.6f = %.6f, M1 on the same edges %.6f (n %d); zero residuals: residual part %g",
                        r$m3_trend, r$m3_residual, r$m1_domain, m1_direct, r$n_edges_domain, r0$m3_residual))
})

check("M3: the extract interface is checked", {
  x <- toy_extract(arm)
  x$states$trend <- NULL
  err <- tryCatch({dl_m3(dl_edge_table(arm), x); "no error"}, error = function(e) conditionMessage(e))
  list(ok = grepl("trend", err), detail = err)
})

check("M3: driver coefficient record and rank", {
  x <- toy_extract(arm)
  co <- dl_karst_coefficients(x, list(chr = c(1L, 2L), dir = c(1L, -1L), ref = c(2L, 2L), m = 2, shape = "step"))
  d <- co$drivers
  # dosage: chr1 0.3, chr2 -0.05, chr3 0.02. Driver 1 (chr1, gain): 0.3 is the largest of (0.3, -0.05, 0.02),
  # rank 1. Driver 2 (chr2, loss): -0.05 is the most negative, so dir * estimate ranks it 1 of
  # (-0.3, 0.05, -0.02); by size it is 2nd (0.3 > 0.05 > 0.02).
  list(ok = d$rank_dosage_signed[1] == 1 && d$rank_dosage_signed[2] == 1 && d$rank_dosage_abs[1] == 1 && d$rank_dosage_abs[2] == 2 &&
         near(d$dosage, c(0.3, -0.05)) && nrow(co$scales) == 4,
       detail = sprintf("ranks signed %s, abs %s", paste(d$rank_dosage_signed, collapse = ","), paste(d$rank_dosage_abs, collapse = ",")))
})

check("driver-part split of favoured edges (Q3 = B) on the toy pair", {
  e <- dl_edge_table(arm)
  f <- e[e$favoured, ]
  fb <- function(l) stt_grf_fitness(stt_parse_karyotypes(l), toy_centroids, toy_wavelength)
  r <- function(f) log1p(pmax(f, 0) * 0.1) / 0.1
  bg_hand <- r(fb(f$hi)) - r(fb(f$lo))
  drv_hand <- r(2 * fb(f$hi)) - r(fb(f$hi))         # hi is favoured (x2), lo is not
  s <- dl_driver_split_summary(e)
  list(ok = near(f$dr_background, bg_hand, 1e-12) && near(f$dr_driver, drv_hand, 1e-12) && near(f$s_dh, log(2), 1e-15) &&
         near(s$m1_background_only, dl_recovery(f$dr_background, f$dr)[["value"]]),
       detail = sprintf("%d favoured edges: background part and driver part equal the hand formulas; s*dh = log 2; background-only M1 %.4f, share dr < 0 %.2f",
                        nrow(f), s$m1_background_only, s$share_dr_negative))
})

check("paired driver-part recovery on the toy pair (1 and 0.5)", {
  truth_ctl <- ctl$nodes$truth_rate
  pa <- function(fit) data.frame(karyotype = labels, fitness = fit)
  ea1 <- dl_edge_table(arm, list(m = pa(truth)))
  ec1 <- dl_edge_table(ctl, list(m = data.frame(karyotype = ctl$nodes$karyotype, fitness = truth_ctl)), driver = arm$driver)
  r1 <- dl_driver_part_recovery(ea1, ec1, "m")
  # arm prediction = control truth + half the driver part
  ctl_at <- stats::setNames(truth_ctl, ctl$nodes$karyotype)[labels]
  ea2 <- dl_edge_table(arm, list(m = pa(ctl_at + 0.5 * (truth - ctl_at))))
  r2 <- dl_driver_part_recovery(ea2, ec1, "m")
  list(ok = near(r1$value, 1) && near(r2$value, 0.5) && r1$max_abs_driver_part_check < 1e-12 && r1$n_edges >= 5,
       detail = sprintf("recovery %.15f and %.15f on %d common edges; |(dr_arm - dr_ctl) - dr_driver| <= %g",
                        r1$value, r2$value, r1$n_edges, r1$max_abs_driver_part_check))
})

check("M2: subset metrics reproduce the scorer's strata", {
  set.seed(3)
  nodes <- dl_benchmark_nodes(arm)
  pred <- data.frame(karyotype = nodes$karyotype, fitness = nodes$truth_rate + stats::rnorm(nrow(nodes), 0, 0.1),
                     fitness_sd = 0.1)
  sc <- stt_score_predictions(nodes, nodes$truth_rate, pred)
  edges <- dl_scorer_edges(nodes)
  cols <- c("rmse", "rmse_zero", "spearman", "edge_rmse", "edge_rmse_zero", "edge_sign_accuracy", "coverage95", "n_nodes", "n_edges")
  worst <- 0
  for (d in 0:2) {
    mine <- dl_subset_metrics(sc$nodes, edges, nodes$distance == d, edges$distance == d)
    theirs <- sc$metrics[sc$metrics$stratum == paste0("d", d), ]
    worst <- max(worst, max(abs(unlist(mine[cols]) - unlist(theirs[cols]))))
  }
  list(ok = worst < 1e-12, detail = sprintf("d0-d2, %s: largest difference %g", paste(cols, collapse = ", "), worst))
})

check("M2 of a fit: subsets, strata, coverage for KARST only", {
  nodes <- dl_benchmark_nodes(arm)
  k <- dl_m2_fit(arm, toy_fit("karst_default", nodes$truth_rate, nodes$karyotype, sd = 0.1))
  a <- dl_m2_fit(arm, toy_fit("alfak", nodes$truth_rate, nodes$karyotype, sd = 0.1))
  c0 <- dl_m2_fit(ctl, toy_fit("karst_default", ctl$nodes$truth_rate[ctl$nodes$benchmark_set], dl_benchmark_nodes(ctl)$karyotype))
  list(ok = nrow(k) == 9 && all(near(k$rmse, 0)) && all(is.na(a$coverage95)) && all(k$coverage95[k$n_nodes > 0] == 1) &&
         nrow(c0) == 3 && all(c0$subset == "all"),
       detail = sprintf("driver: %d rows (3 subsets x 3 strata), rmse 0 for the truth, KARST coverage 1, alfak coverage NA; control: %d rows (subset all)",
                        nrow(k), nrow(c0)))
})

check("M2 pairing by control_id", {
  m2 <- rbind(
    data.frame(dataset_id = "arm1", method = "karst_default", subset = "all", stratum = "d0", rmse = 3, stringsAsFactors = FALSE),
    data.frame(dataset_id = "arm2", method = "karst_default", subset = "all", stratum = "d0", rmse = 5, stringsAsFactors = FALSE),
    data.frame(dataset_id = "arm3", method = "karst_default", subset = "all", stratum = "d0", rmse = 7, stringsAsFactors = FALSE),
    data.frame(dataset_id = "ctlA", method = "karst_default", subset = "all", stratum = "d0", rmse = 1, stringsAsFactors = FALSE),
    data.frame(dataset_id = "ctlB", method = "karst_default", subset = "all", stratum = "d0", rmse = 2, stringsAsFactors = FALSE))
  for (col in setdiff(dl_m2_metrics, c("rmse", "n_nodes", "n_edges"))) m2[[col]] <- 0
  info <- data.frame(dataset_id = c("arm1", "arm2", "arm3", "ctlA", "ctlB"), role = c("driver", "driver", "driver", "control", "control"),
                     control_id = c("ctlB", "ctlA", "ctlZ", NA, NA), stringsAsFactors = FALSE)
  p <- dl_m2_paired(m2, info)
  p <- p[p$metric == "rmse", ]
  list(ok = nrow(p) == 2 && near(p$difference[p$dataset_id == "arm1"], 1) && near(p$difference[p$dataset_id == "arm2"], 4),
       detail = sprintf("arm1 - ctlB = %g, arm2 - ctlA = %g, arm3 (control missing) dropped: %s",
                        p$difference[p$dataset_id == "arm1"], p$difference[p$dataset_id == "arm2"], !"arm3" %in% p$dataset_id))
})

check("M4: truth gives 0 and Spearman 1; flat gives 1; edges off driver chromosomes in the reference state", {
  nodes <- dl_benchmark_nodes(arm)
  r1 <- dl_m4_fit(arm, toy_fit("karst_default", nodes$truth_rate, nodes$karyotype), arm$driver)
  r0 <- dl_m4_fit(arm, toy_fit("karst_default", rep(0, nrow(nodes)), nodes$karyotype), arm$driver)
  edges <- dl_scorer_edges(nodes)
  k <- stt_parse_karyotypes(nodes$karyotype)
  hand <- sum(edges$distance == 1 & edges$chromosome != 1 & k[edges$from, 1] == 2 & k[edges$to, 1] == 2)
  list(ok = near(r1$edge_rmse_rel_zero, 0) && near(r1$spearman_d1, 1) && near(r0$edge_rmse_rel_zero, 1) && r1$n_edges == hand && hand > 0,
       detail = sprintf("truth: rel %g, spearman %g; flat: rel %g; %d edges (hand count %d), %d nodes",
                        r1$edge_rmse_rel_zero, r1$spearman_d1, r0$edge_rmse_rel_zero, r1$n_edges, hand, r1$n_nodes))
})

check("fit status Q1 = B: error, code 99, non-finite on a favoured edge fail; code 1 and other non-finite stay", {
  e <- dl_edge_table(arm)
  ends <- unique(c(e$lo[e$favoured], e$hi[e$favoured]))
  other <- setdiff(labels, ends)[1]
  base <- truth
  st <- function(fit) dl_fit_status(fit, ends)
  f_err <- st(toy_fit("karst_default", base, labels, status = "failed", detail = "boom"))
  f_99 <- st(toy_fit("karst_default", base, labels, detail = "states=1 convergence=99"))
  f_1 <- st(toy_fit("karst_default", base, labels, detail = "states=1 convergence=1"))
  b1 <- base; b1[match(ends[1], labels)] <- NA
  f_nf <- st(toy_fit("karst_default", b1, labels))
  b2 <- base; b2[match(other, labels)] <- Inf
  f_nf2 <- st(toy_fit("karst_default", b2, labels))
  f_ext <- st(toy_fit("karst_known", base, labels, detail = "convergence=0", extract = list(convergence = 99L)))
  a_err <- st(toy_fit("alfak", base, labels, status = "failed", detail = "too few"))
  ok <- f_err$failed && f_99$failed && !f_1$failed && f_nf$failed && !f_nf2$failed && f_ext$failed && a_err$failed &&
    f_1$convergence == 1L
  list(ok = ok, detail = paste(sprintf("%s: %s", c("error", "code 99", "code 1", "NA on a favoured end", "Inf off favoured edges",
                                                   "code 99 from the extract", "alfak error"),
                                       c(f_err$fail_reason, f_99$fail_reason, f_1$fail_reason, f_nf$fail_reason, f_nf2$fail_reason,
                                         f_ext$fail_reason, a_err$fail_reason)), collapse = "; "))
})

check("a failed alfak fit is counted and not scored", {
  fits <- list(karst_default = toy_fit("karst_default", truth, labels),
               karst_known = dl_fit_record(NULL, "karst_known"),
               alfak = toy_fit("alfak", truth, labels, status = "failed", detail = "too few frequent karyotypes"))
  cfits <- list(karst_default = toy_fit("karst_default", ctl$nodes$truth_rate, ctl$nodes$karyotype),
                alfak = toy_fit("alfak", ctl$nodes$truth_rate, ctl$nodes$karyotype))
  r <- dl_dataset_metrics(arm, fits, ctl, cfits)
  fr <- r$fits
  scored_alfak <- any(r$m1$method == "alfak") || any(r$m2$method == "alfak") || any(r$m4$method == "alfak" & r$m4$of == "driver") ||
    any(r$driver_part_recovery$method == "alfak")
  list(ok = fr$failed[fr$method == "alfak"] && !scored_alfak && !fr$available[fr$method == "karst_known"] &&
         !fr$failed[fr$method == "karst_known"] && all(r$m1$value[r$m1$method == "karst_default"] == 1),
       detail = sprintf("alfak failed = %s, reason '%s'; alfak rows in M1/M2/M4/recovery: %s; driver known missing (not failed); KARST M1 = 1",
                        fr$failed[fr$method == "alfak"], fr$fail_reason[fr$method == "alfak"], scored_alfak))
})

# ---- Decision layer on synthetic per-data-set tables -------------------------------
syn_info <- function(n_land = 12, arms = names(dl_rules$effects), timings = c("a", "b")) {
  rows <- list()
  for (tm in timings) for (a in arms) for (l in sprintf("L%02d", seq_len(n_land))) {
    for (lab in c("T15", "T50", "T85")) {
      id <- paste(l, tm, a, lab, "main", sep = "_")
      rows[[length(rows) + 1L]] <- data.frame(dataset_id = id, landscape_id = l, timing = tm, arm = a, role = "driver",
                                              timepoint_label = lab, depth_label = "main", visibility_c1 = "visible",
                                              control_id = paste(l, tm, "A0", lab, "main", sep = "_"), stringsAsFactors = FALSE)
    }
    rows[[length(rows) + 1L]] <- data.frame(dataset_id = paste(l, tm, a, "T50", "sparse", sep = "_"), landscape_id = l, timing = tm,
                                            arm = a, role = "driver", timepoint_label = "T50", depth_label = "sparse",
                                            visibility_c1 = "visible", control_id = paste(l, tm, "A0", "T50", "sparse", sep = "_"),
                                            stringsAsFactors = FALSE)
  }
  do.call(rbind, rows)
}
syn_m1 <- function(info, def_all, def_obs, def_unobs, known_all) {
  d <- info[info$role == "driver", ]
  rbind(data.frame(dataset_id = d$dataset_id, method = "karst_default", version = "all", value = def_all(d), n_edges = 10),
        data.frame(dataset_id = d$dataset_id, method = "karst_default", version = "obs", value = def_obs(d), n_edges = 10),
        data.frame(dataset_id = d$dataset_id, method = "karst_default", version = "unobs", value = def_unobs(d), n_edges = 10),
        data.frame(dataset_id = d$dataset_id, method = "karst_known", version = "all", value = known_all(d), n_edges = 10))
}
syn_fits <- function(info, conv = function(d, m) rep(0L, nrow(d)), failed = function(d, m) rep(FALSE, nrow(d))) {
  d <- info[info$role == "driver", ]
  do.call(rbind, lapply(dl_methods, function(m) {
    data.frame(dataset_id = d$dataset_id, method = m, available = TRUE, status = "ok", failed = failed(d, m),
               fail_reason = "ok", convergence = conv(d, m), code1 = conv(d, m) == 1L, stringsAsFactors = FALSE)
  }))
}
const <- function(v) function(d) rep(v, nrow(d))
jitter <- function(v, sd = 0.01) function(d) v + sd * sin(seq_len(nrow(d)))

check("bootstrap resamples landscapes, not data sets, and is reproducible", {
  # L1 has 10 data sets of value 0, L2-L5 one data set of value 1 each.
  x <- data.frame(landscape_id = c(rep("L1", 10), "L2", "L3", "L4", "L5"), value = c(rep(0, 10), 1, 1, 1, 1),
                  g = "x", stringsAsFactors = FALSE)
  s <- dl_summarise(x, "g")$cells
  again <- dl_summarise(x, "g")$cells
  b1 <- dl_bootstrap(data.frame(landscape_id = sprintf("L%02d", 1:15), a = 1:15, b = 1:15, c = (1:15) * 2), c("a", "b", "c"))
  b2 <- dl_bootstrap(data.frame(landscape_id = sprintf("L%02d", 1:15), a = 1:15, b = 1:15, c = (1:15) * 2), c("a", "b", "c"))
  b3 <- dl_bootstrap(data.frame(landscape_id = sprintf("L%02d", 1:15), a = 1:15), "a", seed = 1L)
  # by hand: the same draws
  dl_set_seed(dl_rules$boot_seed)
  draws <- matrix(sample.int(15L, 15L * 10000L, replace = TRUE), nrow = 10000L)
  hand <- stats::quantile(apply(matrix((1:15)[draws], nrow = 10000L), 1L, stats::median), c(0.025, 0.975), names = FALSE)
  ok <- s$median == 1 && s$n_landscapes == 5 && identical(s, again) && identical(b1, b2) &&
    identical(b1$ci_low[1], b1$ci_low[2]) && near(b1$ci_low[3], 2 * b1$ci_low[1]) && near(c(b1$ci_low[1], b1$ci_high[1]), hand) &&
    b1$median[1] == 8
  list(ok = ok, detail = sprintf("median over landscapes %g (5 landscapes; a data-set median would be 0); repeat identical; 1:15: median %g, interval [%g, %g] = by hand [%g, %g]; same draws for all statistics; seed 1 gives [%g, %g]",
                                 s$median, b1$median[1], b1$ci_low[1], b1$ci_high[1], hand[1], hand[2], b3$ci_low, b3$ci_high))
})

boot_rows <- function(...) {
  v <- list(...)
  do.call(rbind, lapply(names(v), function(s) data.frame(statistic = s, n_landscapes = v[[s]][[1]], median = v[[s]][[2]],
                                                          ci_low = v[[s]][[3]], ci_high = v[[s]][[4]], stringsAsFactors = FALSE)))
}

check("classes of section 8: one case per class, boundaries and not enough data", {
  sd <- dl_classify(boot_rows(def_all = c(12, 0.5, 0.3, 0.9), known_all = c(12, 0.9, 0.8, 1.0), diff_all = c(12, 0.4, 0.1, 0.6),
                              def_obs = c(12, 0.6, 0.4, 0.8), def_unobs = c(12, 0.5, 0.3, 0.7)))
  cr <- dl_classify(boot_rows(def_all = c(12, 0.8, 0.7, 0.9), known_all = c(12, 0.8, 0.7, 0.9), diff_all = c(12, 0, -0.1, 0.1),
                              def_obs = c(12, 0.9, 0.8, 1.0), def_unobs = c(12, 0.6, 0.4, 0.9)))
  ni <- dl_classify(boot_rows(def_all = c(12, 0.5, 0.3, 0.9), known_all = c(12, 0.6, 0.4, 0.95), diff_all = c(12, 0.1, -0.1, 0.3),
                              def_obs = c(12, 0.6, 0.4, 0.8), def_unobs = c(12, 0.5, 0.3, 0.7)))
  nd <- dl_classify(boot_rows(def_all = c(12, 0.9, 0.8, 1.0), known_all = c(12, 0.95, 0.9, 1.0), diff_all = c(12, 0.05, 0, 0.1),
                              def_obs = c(12, 0.9, 0.8, 1.0), def_unobs = c(12, 0.85, 0.8, 0.95)))
  im <- dl_classify(boot_rows(def_all = c(12, 0.8, 0.7, 0.9), known_all = c(12, 0.8, 0.7, 0.9), diff_all = c(12, 0, -0.1, 0.1),
                              def_obs = c(12, 0.8, 0.7, 0.9), def_unobs = c(12, 0.8, 0.7, 0.9)))
  ne <- dl_classify(boot_rows(def_all = c(9, 0.5, 0.3, 0.9), known_all = c(12, 0.9, 0.8, 1.0), diff_all = c(9, 0.4, 0.1, 0.6),
                              def_obs = c(9, 0.9, 0.8, 1.0), def_unobs = c(9, 0.5, 0.3, 0.7)))
  # boundaries: 0.70 is not "< 0.70"; an interval reaching 1 is not "below 1"; a difference interval touching 0 is not "above 0"
  b1 <- dl_classify(boot_rows(def_all = c(12, 0.70, 0.5, 0.9), known_all = c(12, 0.9, 0.8, 1.0), diff_all = c(12, 0.2, 0.1, 0.3),
                              def_obs = c(12, 0.7, 0.5, 0.9), def_unobs = c(12, 0.85, 0.8, 0.95)))
  b2 <- dl_classify(boot_rows(def_all = c(12, 0.5, 0.3, 1.0), known_all = c(12, 0.9, 0.8, 1.0), diff_all = c(12, 0.4, 0.1, 0.6),
                              def_obs = c(12, 0.6, 0.4, 0.8), def_unobs = c(12, 0.5, 0.3, 0.7)))
  b3 <- dl_classify(boot_rows(def_all = c(12, 0.5, 0.3, 0.9), known_all = c(12, 0.85, 0.8, 1.0), diff_all = c(12, 0.4, 0, 0.6),
                              def_obs = c(12, 0.6, 0.4, 0.8), def_unobs = c(12, 0.5, 0.3, 0.7)))
  # no driver-known values (fewer than 10 landscapes): its conditions are NA
  nk <- dl_classify(boot_rows(def_all = c(12, 0.5, 0.3, 0.9), known_all = c(0, NA, NA, NA), diff_all = c(0, NA, NA, NA),
                              def_obs = c(12, 0.6, 0.4, 0.8), def_unobs = c(12, 0.5, 0.3, 0.7)))
  got <- c(sd$class, cr$class, ni$class, nd$class, im$class, ne$class, b1$class, b2$class, b3$class, nk$class)
  want <- c("shrinkage deficit", "credited to residuals", "not recovered with drivers known", "no deficit", "intermediate", "not enough data",
            "intermediate", "intermediate", "intermediate", "not enough data (driver known)")
  list(ok = identical(got, want) && is.na(nk$conditions[["shrinkage deficit"]]) && is.na(nk$conditions[["not recovered with drivers known"]]) &&
         ni$matched == "not recovered with drivers known" && sd$matched == "shrinkage deficit",
       detail = paste(sprintf("%s -> %s", c("SD", "CR", "NR (plan: not identifiable)", "ND", "intermediate", "n=9", "median 0.70", "interval to 1",
                                            "diff interval at 0", "no driver known"), got), collapse = "; "))
})

check("decision table end to end on synthetic data: classes per test and every verdict branch", {
  info <- syn_info(12)
  # deficit (shrinkage) in timing a x2 only; elsewhere no deficit
  def_all <- function(d) ifelse(d$timing == "a" & d$arm == "A3", 0.5, 0.95) + 0.01 * sin(seq_len(nrow(d)))
  known <- function(d) rep(0.95, nrow(d)) + 0.01 * cos(seq_len(nrow(d)))
  res1 <- dl_decision(info, syn_m1(info, def_all, const(0.95), def_all, known), syn_fits(info))
  cls1 <- res1$table$class
  v1 <- res1$verdict
  res2 <- dl_decision(info, syn_m1(info, jitter(0.95), const(0.95), jitter(0.95), known), syn_fits(info))
  res3 <- dl_decision(info, syn_m1(info, jitter(0.8), const(0.95), jitter(0.8), known), syn_fits(info))
  info9 <- syn_info(9)
  res4 <- dl_decision(info9, syn_m1(info9, jitter(0.95), const(0.95), jitter(0.95), known), syn_fits(info9))
  ok <- nrow(res1$table) == 12 && sum(cls1 == "shrinkage deficit") == 2 && all(cls1[!(res1$table$timing == "a" & res1$table$arm == "A3")] == "no deficit") &&
    v1$verdict == "propose step 2" && v1$propose_timings == "a" &&
    res2$verdict$verdict == "close the line" && res3$verdict$verdict == "report without a proposal" &&
    all(res4$table$class == "not enough data") && res4$verdict$verdict == "report without a proposal"
  list(ok = ok, detail = sprintf("deficit at a/x2: classes %s, verdict '%s' (timings %s); all 0.95: '%s'; all 0.8: '%s'; 9 landscapes: %s, '%s'",
                                 paste(unique(cls1), collapse = "/"), v1$verdict, v1$propose_timings, res2$verdict$verdict,
                                 res3$verdict$verdict, paste(unique(res4$table$class), collapse = "/"), res4$verdict$verdict))
})

check("P-A uses visible data sets only and averages T15-T85 per landscape; P-B takes sparse T50", {
  info <- syn_info(12, arms = "A1", timings = "a")
  info$visibility_c1[info$timepoint_label == "T15" & info$depth_label == "main"] <- "not_yet"
  val <- function(d) ifelse(d$depth_label == "sparse", 0.3, ifelse(d$timepoint_label == "T15", 0, ifelse(d$timepoint_label == "T50", 0.6, 0.8)))
  m1 <- syn_m1(info, val, val, val, val)
  prim <- dl_primary_values(info, m1, syn_fits(info))
  pa <- dl_test_landscapes(prim, dl_test_rows(prim, "a", "A1", "P-A"))
  pb <- dl_test_landscapes(prim, dl_test_rows(prim, "a", "A1", "P-B"))
  list(ok = all(near(pa$def_all, 0.7)) && all(pa$n_datasets == 2) && all(near(pb$def_all, 0.3)) && all(pb$n_datasets == 1),
       detail = sprintf("P-A per landscape %g from 2 visible data sets (T15 not yet, left out); P-B %g", pa$def_all[1], pb$def_all[1]))
})

check("Q1 = B: stop rule counts failures only; code-1 rate reported; code-0 sensitivity drops code-1 fits", {
  info <- syn_info(12, arms = "A2", timings = "b")
  m1 <- syn_m1(info, jitter(0.95), const(0.95), jitter(0.95), jitter(0.95))
  # code 1 in every second default fit (50%), no failure
  conv <- function(d, m) ifelse(m == "karst_default" & seq_len(nrow(d)) %% 2 == 0, 1L, 0L)
  fits <- syn_fits(info, conv = conv)
  main <- dl_decision(info, m1, fits, "main")
  sens <- dl_decision(info, m1, fits, "code0_sensitivity", code0_only = TRUE)
  t <- main$table[main$table$timing == "b" & main$table$arm == "A2" & main$table$test == "P-A", ]
  s <- sens$values
  dropped <- all(is.na(s$def_all[s$dataset_id %in% fits$dataset_id[fits$method == "karst_default" & fits$code1]]))
  kept <- all(!is.na(main$values$def_all))
  # P-A has 36 data sets, 72 KARST fits. Failures: 7 of 72 (9.7%) do not stop; 8 of 72 (11.1%) do.
  pa_rows <- function(d) which(d$depth_label == "main")
  fail3 <- function(d, m) m == "karst_default" & seq_len(nrow(d)) %in% pa_rows(d)[1:7]
  fail5 <- function(d, m) m == "karst_default" & seq_len(nrow(d)) %in% pa_rows(d)[1:8]
  st3 <- dl_cell_fit_status(info, syn_fits(info, failed = fail3), "b", "A2", "P-A")
  st5 <- dl_cell_fit_status(info, syn_fits(info, failed = fail5), "b", "A2", "P-A")
  v5 <- dl_decision(info, m1, syn_fits(info, failed = fail5))$verdict
  pa_ids <- info$dataset_id[info$depth_label == "main" & info$timepoint_label %in% dl_rules$pa_labels]
  want_rate <- mean(fits$code1[fits$method == "karst_default" & fits$dataset_id %in% pa_ids])
  ok <- !t$stop_rule && near(t$code1_rate_default, want_rate) && want_rate > 0 &&
    st3$karst_failed == 7 && st5$karst_failed == 8 &&
    dropped && kept && !st3$stop_rule && st5$stop_rule && v5$verdict == "stop: report and wait" && v5$verdict_by_classes != "stop: report and wait"
  list(ok = ok, detail = sprintf("code-1 rate (P-A default) %.2f with no stop; code-0 sensitivity drops %d code-1 values, main keeps them; failures %d/%d stop %s, %d/%d stop %s; verdict with the stop: '%s'",
                                 t$code1_rate_default, sum(fits$code1), st3$karst_failed, st3$karst_fits_available, st3$stop_rule, st5$karst_failed,
                                 st5$karst_fits_available, st5$stop_rule, v5$verdict))
})

# ---- Forecast engine ---------------------------------------------------------------

check("engine: zero missegregation and equal rates keep the frequencies", {
  lab <- c("2.2.2", "3.2.2", "2.3.2", "2.2.3", "1.2.2")
  eng <- dl_engine_build(lab)
  n0 <- c(50, 20, 10, 5, 15)
  p <- dl_engine_run(eng, n0, rep(0.9, 5), beta = 0, steps = 500)
  list(ok = near(unname(p), n0 / sum(n0), 1e-12), detail = sprintf("500 steps, largest change %g", max(abs(p - n0 / sum(n0)))))
})

check("engine: truth rates on a two-karyotype toy give the closed form", {
  lab <- c("2.2", "3.2")
  eng <- dl_engine_build(lab)
  f <- c(0.8, 1.3)                                 # simulator fitness (division probability f dt per step)
  r <- log1p(f * 0.1) / 0.1                        # what dl_true_rate() gives
  n0 <- c(90, 10)
  steps <- 200
  p <- dl_engine_run(eng, n0, r, beta = 0, steps = steps)
  closed <- n0 * (1 + f * 0.1)^steps
  closed <- closed / sum(closed)
  closed2 <- n0 * exp(r * steps * 0.1)
  closed2 <- closed2 / sum(closed2)
  # with missegregation: the one-step map by hand (2 chromosomes, N = 4 and 5 copies)
  beta <- 0.01
  pm <- function(N) c(p0 = (1 - beta)^N, p1 = N * beta * (1 - beta)^(N - 1))
  d <- f * 0.1
  a <- pm(4); b <- pm(5)
  A <- matrix(0, 2, 2)
  A[1, 1] <- 1 - d[1] + 2 * a[["p0"]] * d[1]
  A[2, 2] <- 1 - d[2] + 2 * b[["p0"]] * d[2]
  A[2, 1] <- d[1] * a[["p1"]] * 2 / 4               # 2.2 -> 3.2 (chr1 has 2 of 4 copies)
  A[1, 2] <- d[2] * b[["p1"]] * 3 / 5               # 3.2 -> 2.2 (chr1 has 3 of 5 copies)
  x <- n0
  for (s in seq_len(steps)) x <- A %*% x
  hand <- as.numeric(x / sum(x))
  pb <- dl_engine_run(eng, n0, r, beta = beta, steps = steps)
  list(ok = near(unname(p), closed, 1e-12) && near(closed, closed2, 1e-12) && near(unname(pb), hand, 1e-12),
       detail = sprintf("beta 0: %.12f vs closed form %.12f; beta 0.01: %.12f vs hand map %.12f",
                        p[[2]], closed[2], pb[[2]], hand[2]))
})

check("engine: daughters outside [1, 8] die and off-list daughters are lost", {
  lab <- c("1.2", "8.2")
  eng <- dl_engine_build(lab)
  m <- dl_engine_matrix(eng, c(1, 1), beta = 0.01)
  list(ok = is.na(eng$minus[1, 1]) && is.na(eng$plus[2, 1]) && m$lethal[1] > 0 && m$offlist[1] > 0 && m$lethal[2] > 0,
       detail = sprintf("1.2: lethal %.3g, off list %.3g per cell and step; 8.2: lethal %.3g", m$lethal[1], m$offlist[1], m$lethal[2]))
})

check("forecast list: second-time-point karyotypes, then one- and two-step neighbours", {
  ds <- make_toy("toy_arm")
  l <- dl_forecast_list(ds)
  obs1 <- rownames(ds$counts)[ds$counts[, 2] > 0]
  k <- stt_parse_karyotypes(l)
  dist <- vapply(seq_len(nrow(k)), function(i) min(rowSums(abs(sweep(stt_parse_karyotypes(obs1), 2L, k[i, ], "-")))), numeric(1))
  full2 <- sum(dist <= 2)
  list(ok = identical(l[seq_along(obs1)], obs1) && all(dist <= 2) && !anyDuplicated(l) && all(k >= 1 & k <= 8),
       detail = sprintf("%d karyotypes: %d observed at t1, %d at distance 1, %d at distance 2", length(l), sum(dist == 0), sum(dist == 1), sum(dist == 2)))
})

check("M5 on the toy: truth and equal rates run; a method without rates on the whole list is missing", {
  ds <- make_toy("toy_arm")
  l <- dl_forecast_list(ds)
  ds$truth$frequency_forecast <- stats::setNames(c(0.5, 0.3, 0.2), c("2.2.2", "3.2.2", "3.3.2"))
  out <- dl_forecast_dataset(ds, list(partial = c(rep(1, length(l) - 1), NA)), l)
  list(ok = all(out$status[out$rates %in% c("truth", "equal")] == "ok") && grepl("missing", out$status[out$rates == "partial"]) &&
         all(is.finite(out$w1[1:2])) && all(c("angle", "fav_error_c1") %in% names(out)),
       detail = sprintf("truth W1 %.3f angle %.1f; equal W1 %.3f; partial: %s", out$w1[1], out$angle[1], out$w1[2], out$status[3]))
})

check("KARST rates on the list reproduce predict() on a real fit (W1.1 check output, read only)", {
  src <- file.path(study, "checks", "out", "w11", "base_unset", "drv_L01_a_A3_T50_main.rds")
  ds_file <- file.path(study, "results", "pilot", "datasets", "drv_L01_a_A3_T50_main.rds")
  if (!file.exists(src) || !file.exists(ds_file)) return(list(skip = TRUE, detail = "W1.1 output not present"))
  .libPaths(c(file.path(study, "lib_base"), .libPaths()))
  x <- readRDS(src)
  ds <- readRDS(ds_file)
  l <- dl_forecast_list(ds)
  rates <- dl_karst_rates_on_list(x$wrapper$extract, l, check = list(prediction = x$wrapper$prediction, beta = ds$beta))
  full <- x$full_prediction
  lb <- log(rates[match(full$karyotype, l)])
  have <- !is.na(lb)
  # predict()'s fitness_mean = self * exp(log_birth); its self from karst
  self <- 2 * asNamespace("karst")$sparse_joint_self_probability(stt_parse_karyotypes(full$karyotype[have]), ds$beta) - 1
  dev <- max(abs(self * exp(lb[have]) - full$fitness_mean[have]) / full$fitness_mean[have])
  chk <- attr(rates, "max_abs_check")
  list(ok = is.finite(chk) && chk < 1e-10 && dev < 1e-6,
       detail = sprintf("list of %d; against the fit's relative fitness on %d scored karyotypes: max abs %.3g; fitness_mean of predict(): max rel %.3g on %d karyotypes of the list (in-domain self from the extract, rest from karst)",
                        length(l), nrow(x$wrapper$prediction), chk, dev, sum(have)))
})


# ---- Changes after the patch audit (A1, A2, A5) ------------------------------------

check("A1: the plan's 'not identifiable' is labelled 'not recovered with drivers known', same condition, with its note", {
  info <- syn_info(12, arms = "A3", timings = "a")
  low <- function(d) rep(0.5, nrow(d)) + 0.01 * sin(seq_len(nrow(d)))
  res <- dl_decision(info, syn_m1(info, low, low, low, low), syn_fits(info))
  r <- res$table[res$table$test == "P-A" & res$table$arm == "A3" & res$table$timing == "a", ]
  other <- res$table[res$table$class != "not enough data" & res$table$class != dl_class_nr, ]
  list(ok = r$class == dl_class_nr && isTRUE(r$cond_not_recovered_with_drivers_known) && r$class_note == dl_class_nr_note &&
         !any(grepl("not identifiable", unlist(res$table))) && nrow(other) == 0 && res$verdict$verdict == "report without a proposal",
       detail = sprintf("both fits at M1 0.5: class '%s', condition column cond_not_recovered_with_drivers_known = %s, note set: %s; verdict '%s'",
                        r$class, r$cond_not_recovered_with_drivers_known, r$class_note == dl_class_nr_note, res$verdict$verdict))
})

raw_toy <- function(counts, freq) {
  ds <- make_toy("toy_raw", counts = counts)
  ds$truth$frequency_t0 <- freq
  ds
}
raw_counts <- function(fav0) {
  m <- cbind(c(100, fav0, 0, 50), c(100, 40, 3, 5))
  rownames(m) <- c("2.2.2", "3.2.2", "4.2.2", "1.2.2")
  colnames(m) <- c("0", "10")
  storage.mode(m) <- "integer"
  m
}

check("A1: raw-count estimate of the favoured step on a toy with a known answer", {
  # favoured (u >= 1): 3.2.2 and 4.2.2; reference (u = 0): 2.2.2; 1.2.2 (u = -1) is in neither class.
  freq <- c("2.2.2" = 0.6, "3.2.2" = 0.1, "4.2.2" = 0.1, "1.2.2" = 0.2)
  r <- dl_raw_step(raw_toy(raw_counts(10), freq))
  est_hand <- (log(43 / 100) - log(10 / 100)) / 10
  f <- function(l, m) log1p(m * stt_grf_fitness(stt_parse_karyotypes(l), toy_centroids, toy_wavelength) * 0.1) / 0.1
  true_hand <- (0.1 * f("3.2.2", 2) + 0.1 * f("4.2.2", 2)) / 0.2 - f("2.2.2", 1)
  z <- dl_raw_step(raw_toy(raw_counts(0), freq))
  est_zero <- (log(43 / 100) - log(0.5 / 100)) / 10
  list(ok = near(r$raw_est, est_hand, 1e-14) && near(r$raw_true, true_hand, 1e-12) && r$zero_counts == 0 &&
         near(r$raw_ratio, est_hand / true_hand, 1e-12) && z$zero_counts == 1 && near(z$raw_est, est_zero, 1e-14),
       detail = sprintf("estimate %.10f = hand %.10f; true %.10f = hand %.10f; ratio %.4f; with a zero count: %d replaced, estimate %.6f = hand %.6f",
                        r$raw_est, est_hand, r$raw_true, true_hand, r$raw_ratio, z$zero_counts, z$raw_est, est_zero))
})

check("A5: history pair of the default and driver-known fit", {
  rec <- function(h) toy_fit("karst_default", truth, labels, extract = if (is.null(h)) NULL else list(convergence = 0L, history = h))
  same <- dl_history_pair(rec(30), rec(30))
  diff <- dl_history_pair(rec(14), rec(1000))
  none <- dl_history_pair(rec(14), rec(NULL))
  miss <- dl_history_pair(rec(14), dl_fit_record(NULL, "karst_known"))
  list(ok = isTRUE(same$same_history) && identical(diff$same_history, FALSE) && is.na(none$same_history) &&
         grepl("no fit extract", none$history_status) && is.na(miss$same_history) && same$history_status == "ok",
       detail = sprintf("30/30 same %s; 14/1000 same %s; no extract: %s; missing fit: %s", same$same_history, diff$same_history,
                        none$history_status, miss$history_status))
})

check("A2 and A5 in the written tables: driver-known rows tagged in M2 and M5 (not dropped); history counted per cell", {
  out_dir <- file.path(tempdir(), "w13_unit_tables")
  unlink(out_dir, recursive = TRUE)
  x <- toy_extract(arm)
  pred <- data.frame(karyotype = labels, fitness = truth, fitness_sd = 0.1)
  kfit <- function(method, h) dl_fit_record(list(status = "ok", detail = "convergence=0", seconds = 1, prediction = pred,
                                                 extract = c(x, list(history = h))), method)
  fits <- list(karst_default = kfit("karst_default", 10), karst_known = kfit("karst_known", 30),
               alfak = toy_fit("alfak", truth, labels, sd = 0.1))
  cpred <- data.frame(karyotype = ctl$nodes$karyotype, fitness = ctl$nodes$truth_rate)
  cfits <- list(karst_default = toy_fit("karst_default", cpred$fitness, cpred$karyotype), alfak = toy_fit("alfak", cpred$fitness, cpred$karyotype))
  ctl_fits <- lapply(cfits, function(f) f)
  res <- list(dl_dataset_metrics(arm, fits, ctl, cfits), dl_dataset_metrics(ctl, ctl_fits))
  m5 <- data.frame(dataset_id = "toy_arm", rates = c("truth", "karst_default", "karst_known", "alfak"), status = "ok",
                   w1 = c(0.1, 0.2, 0.3, 0.4), angle = 1, fav_error_c1 = 0.01, stringsAsFactors = FALSE)
  invisible(dl_analyse(res, m5, out_dir, set = "unit",
                       expected = dl_expected_fits(data.frame(dataset_id = c("toy_arm", "toy_ctl"), role = c("driver", "control")))))
  rd <- function(n) utils::read.delim(file.path(out_dir, paste0(n, ".tsv")), stringsAsFactors = FALSE)
  m2 <- rd("m2"); m5t <- rd("m5"); su <- rd("summaries"); hp <- rd("history_pairs"); cc <- rd("cell_counts"); rs <- rd("raw_step")
  known_m2 <- m2[m2$method == "karst_known", ]
  known_su <- su[grepl("^M[25] ", su$quantity) & (su$method %in% "karst_known" | su$rates %in% "karst_known"), ]
  ok <- nrow(known_m2) > 0 && all(known_m2$note == dl_known_note) && all(m2$note[m2$method != "karst_known"] %in% c("", NA)) &&
    all(m5t$note[m5t$rates == "karst_known"] == dl_known_note) && nrow(known_su) > 0 && all(known_su$note == dl_known_note) &&
    identical(hp$same_history, FALSE) && cc$history_pairs == 1 && cc$history_differ == 1 && "raw_est" %in% names(rs) &&
    all(rs$label == "exploratory, outside the verdict")
  list(ok = ok, detail = sprintf("M2: %d driver-known rows tagged; M5: tagged; summaries: %d driver-known M2/M5 rows tagged; history 10 vs 30: same = %s, cell counts pairs %d differ %d; raw_step.tsv labelled exploratory",
                                 nrow(known_m2), nrow(known_su), hp$same_history, cc$history_pairs, cc$history_differ))
})


# ---- Fixes after the step-1 audit (S1, S2, S4, S9, S10, S13) ----------------------------

check("S1: a missing KARST fit counts as failed in the stop rule (8 of 72 missing, none failed: stop)", {
  info <- syn_info(12, arms = "A2", timings = "b")
  fits <- syn_fits(info)
  pa <- info$dataset_id[info$depth_label == "main"]
  drop7 <- fits$method == "karst_known" & fits$dataset_id %in% pa[1:7]
  drop8 <- fits$method == "karst_known" & fits$dataset_id %in% pa[1:8]
  st7 <- dl_cell_fit_status(info, fits[!drop7, ], "b", "A2", "P-A")
  st8 <- dl_cell_fit_status(info, fits[!drop8, ], "b", "A2", "P-A")
  list(ok = !st7$stop_rule && st8$stop_rule && st8$karst_failed == 0 && st8$karst_fits_missing == 8 && st8$karst_fits_expected == 72 &&
         near(st8$karst_failed_fraction, 8 / 72),
       detail = sprintf("7 missing: fraction %.3f, stop %s; 8 missing: fraction %.3f, stop %s (failed 0, missing %d of %d expected)",
                        st7$karst_failed_fraction, st7$stop_rule, st8$karst_failed_fraction, st8$stop_rule,
                        st8$karst_fits_missing, st8$karst_fits_expected))
})

check("S1: with an expected list (the pilot's: no driver known) the stop rule counts that list's KARST fits only", {
  info <- syn_info(12, arms = "A2", timings = "b")
  fits <- syn_fits(info)
  fits <- fits[fits$method != "karst_known", ]
  exp <- dl_expected_fits(info[c("dataset_id", "role")], fit_types = c("karst_default", "alfak"))
  st <- dl_cell_fit_status(info, fits, "b", "A2", "P-A", expected = exp)
  st_all <- dl_cell_fit_status(info, fits, "b", "A2", "P-A")      # no list: driver known expected
  list(ok = !st$stop_rule && st$karst_fits_expected == 36 && st$karst_fits_missing == 0 && st_all$stop_rule &&
         st_all$karst_fits_missing == 36,
       detail = sprintf("expected list without driver known: %d expected, %d missing, stop %s; without a list: %d missing, stop %s",
                        st$karst_fits_expected, st$karst_fits_missing, st$stop_rule, st_all$karst_fits_missing, st_all$stop_rule))
})

check("S1: collect writes INCOMPLETE and no decision table or verdict unless every expected fit is present or recorded failed", {
  out_dir <- file.path(tempdir(), "w13_unit_incomplete")
  unlink(out_dir, recursive = TRUE)
  dir.create(out_dir)
  writeLines("old", file.path(out_dir, "verdict.tsv"))          # a verdict left from an earlier run must go
  fits <- list(karst_default = toy_fit("karst_default", truth, labels), karst_known = dl_fit_record(NULL, "karst_known"),
               alfak = toy_fit("alfak", truth, labels, status = "failed", detail = "too few"))
  cf <- list(karst_default = toy_fit("karst_default", ctl$nodes$truth_rate, ctl$nodes$karyotype),
             alfak = toy_fit("alfak", ctl$nodes$truth_rate, ctl$nodes$karyotype))
  res <- list(dl_dataset_metrics(arm, fits, ctl, cf))
  exp <- dl_expected_fits(data.frame(dataset_id = c("toy_arm", "toy_ctl", "toy_other"), role = c("driver", "control", "driver")))
  r <- dl_analyse(res, NULL, out_dir, set = "unit", expected = exp)
  p <- r$problems
  files <- list.files(out_dir)
  # complete when only the arm is expected and driver known is not: alfak recorded failed counts as present
  out2 <- file.path(tempdir(), "w13_unit_complete")
  unlink(out2, recursive = TRUE)
  r2 <- dl_analyse(res, NULL, out2, set = "unit",
                   expected = dl_expected_fits(data.frame(dataset_id = "toy_arm", role = "driver"), c("karst_default", "alfak")))
  ok <- !r$complete && setequal(files, c("INCOMPLETE.md", "incomplete.tsv")) &&
    any(p$dataset_id == "toy_arm" & p$fit_type %in% "karst_known") && any(p$dataset_id == "toy_ctl" & p$problem == "no task output") &&
    any(p$dataset_id == "toy_other") && !any(p$fit_type %in% "alfak") &&
    isTRUE(r2$complete) && file.exists(file.path(out2, "verdict.tsv"))
  list(ok = ok, detail = sprintf("incomplete: %d problems (%s); files written: %s; with a matching expected list: complete = %s, verdict written",
                                 nrow(p), paste(unique(p$problem), collapse = " / "), paste(files, collapse = ", "), r2$complete))
})

check("S2: a task output records its input hashes; a rerun skips when unchanged, recomputes when a fit changes or a missing one appears", {
  d <- file.path(tempdir(), "w13_unit_s2")
  unlink(d, recursive = TRUE)
  dir.create(file.path(d, "datasets"), recursive = TRUE)
  for (t in dl_methods) dir.create(file.path(d, "fits", t), recursive = TRUE)
  saveRDS(arm, file.path(d, "datasets", "toy_arm.rds"))
  saveRDS(ctl, file.path(d, "datasets", "toy_ctl.rds"))
  fit_raw <- function(f) list(status = "ok", detail = "convergence=0", seconds = 1,
                              prediction = data.frame(karyotype = labels, fitness = f, fitness_sd = 0.1))
  saveRDS(fit_raw(truth), file.path(d, "fits", "karst_default", "toy_arm.rds"))
  saveRDS(fit_raw(truth), file.path(d, "fits", "alfak", "toy_arm.rds"))
  out <- file.path(d, "tasks", "toy_arm.rds")
  run <- function() dl_analysis_task(file.path(d, "datasets", "toy_arm.rds"), file.path(d, "datasets"),
                                     dl_fit_index_step1(file.path(d, "fits")), out, set = "unit", m5 = FALSE)
  a1 <- run(); a2 <- run()
  inp <- readRDS(out)$inputs
  saveRDS(fit_raw(truth), file.path(d, "fits", "karst_known", "toy_arm.rds"))       # a missing fit appears
  a3 <- run()
  stale_before <- dl_stale_tasks(list(readRDS(out)))
  saveRDS(fit_raw(0.5 * truth), file.path(d, "fits", "alfak", "toy_arm.rds"))      # a fit changes
  stale_after <- dl_stale_tasks(list(readRDS(out)))
  a4 <- run()
  m1 <- readRDS(out)$metrics$m1
  ok <- a1 == "computed" && a2 == "skipped" && a3 == "recomputed" && a4 == "recomputed" &&
    sum(is.na(inp$sha256)) == 3 && all(nchar(inp$sha256[!is.na(inp$sha256)]) == 64) &&
    is.null(stale_before) && nrow(stale_after) == 1 && near(m1$value[m1$method == "alfak" & m1$version == "all"], 0.5)
  list(ok = ok, detail = sprintf("runs: %s, %s, %s (driver known added), %s (alfak changed); first inputs: %d files, %d not yet present (driver known, control's two fits); stale check after the change: %d row; alfak M1 after rerun %.2f",
                                 a1, a2, a3, a4, nrow(inp), sum(is.na(inp$sha256)), if (is.null(stale_after)) 0L else nrow(stale_after),
                                 m1$value[m1$method == "alfak" & m1$version == "all"]))
})

check("S4 and S9: alfak's prediction_forecast feeds M5; kriging_only is counted from fitness_sd on the scored rows", {
  ds <- make_toy("toy_arm")
  ds$truth$frequency_forecast <- stats::setNames(c(0.5, 0.3, 0.2), c("2.2.2", "3.2.2", "3.3.2"))
  l <- dl_forecast_list(ds)
  rates <- dl_forecast_truth_rates(ds, l)
  sd <- ifelse(seq_along(labels) %% 3 == 0, NA, 0.1)
  raw <- list(status = "ok", detail = "frequent=3 kriging_only=999", seconds = 1,
              prediction = data.frame(karyotype = labels, fitness = 0.7, fitness_sd = sd),     # flat on the scored rows
              prediction_forecast = data.frame(karyotype = l, fitness = rates, fitness_sd = NA))   # the truth on the list
  with_fc <- dl_forecast_task(ds, list(alfak = dl_fit_record(raw, "alfak")))
  raw$prediction_forecast <- NULL
  without <- dl_forecast_task(ds, list(alfak = dl_fit_record(raw, "alfak")))
  rec <- dl_fit_record(c(raw, list(prediction_forecast = NULL)), "alfak")
  a <- with_fc[with_fc$rates == "alfak", ]
  t <- with_fc[with_fc$rates == "truth", ]
  wo <- without[without$rates == "alfak", ]
  ok <- a$status == "ok" && near(a$w1, t$w1, 1e-6) &&   # W1 by revsimplex: equal to about 1e-9 (grepl("missing", wo$status) || !near(wo$w1, t$w1, 1e-6)) &&
    rec$kriging_only == sum(is.na(sd)) && rec$n_frequent == 3
  list(ok = ok, detail = sprintf("scored rows flat, prediction_forecast = true rates: alfak W1 %.4f = truth's %.4f; without the field the scored rows are used: W1 %.4f (%s); kriging_only %d (detail string said 999)",
                                 a$w1, t$w1, wo$w1, wo$status, rec$kriging_only))
})

check("S10: level alignment shifts by one constant to the truth's mean over the start sample; both variants report only", {
  truth_r <- c(1.0, 0.8, 0.5, 0.2)
  r <- c(3.0, 2.5, 2.0, -1.0)
  w <- c(60, 30, 10, 0)
  a <- dl_align_rates(r, truth_r, w)
  ds <- make_toy("toy_arm")
  ds$truth$frequency_forecast <- stats::setNames(c(0.5, 0.3, 0.2), c("2.2.2", "3.2.2", "3.3.2"))
  l <- dl_forecast_list(ds)
  tr <- dl_forecast_truth_rates(ds, l)
  raw <- list(status = "ok", detail = "frequent=3", seconds = 1, prediction = data.frame(karyotype = labels, fitness = truth, fitness_sd = 0.1),
              prediction_forecast = data.frame(karyotype = l, fitness = 2 * tr + 1.5, fitness_sd = NA))
  out <- dl_forecast_task(ds, list(alfak = dl_fit_record(raw, "alfak")))
  al <- out[out$rates == "alfak_aligned", ]
  tt <- out[out$rates == "truth", ]
  rw <- out[out$rates == "alfak", ]
  ok <- near(sum(w * a) / sum(w), sum(w * truth_r) / sum(w)) && near(diff(a), diff(r)) &&
    near(al$mean_rate_start, tt$mean_rate_start, 1e-12) && !near(rw$mean_rate_start, tt$mean_rate_start, 1e-6) &&
    al$variant == "aligned" && rw$variant == "raw" && al$label == "report only, outside the verdict" &&
    rw$label == "report only, outside the verdict" && tt$label == ""
  list(ok = ok, detail = sprintf("weighted mean after alignment %.4f = truth %.4f, differences kept; toy alfak (2 x truth + 1.5): mean rate at start raw %.3f, aligned %.3f, truth %.3f; labels '%s'",
                                 sum(w * a) / sum(w), sum(w * truth_r) / sum(w), rw$mean_rate_start, al$mean_rate_start, tt$mean_rate_start, al$label))
})

check("S13: def_all below 0.70 with driver known (or the difference) under 10 landscapes is 'not enough data (driver known)'", {
  base <- function(known_n, diff_n, def_med = 0.5) dl_classify(boot_rows(def_all = c(12, def_med, 0.3, 0.9), known_all = c(known_n, 0.9, 0.8, 1.0),
                                                                         diff_all = c(diff_n, 0.4, 0.1, 0.6), def_obs = c(12, 0.6, 0.4, 0.8),
                                                                         def_unobs = c(12, 0.5, 0.3, 0.7)))
  a <- base(9, 12); b <- base(12, 9); c <- base(12, 12); d <- base(9, 9, def_med = 0.9)
  # credited to residuals still listed in matched when it holds
  cr <- dl_classify(boot_rows(def_all = c(12, 0.6, 0.4, 0.8), known_all = c(5, 0.9, 0.8, 1.0), diff_all = c(5, 0.1, 0, 0.2),
                              def_obs = c(12, 0.9, 0.85, 1.0), def_unobs = c(12, 0.5, 0.3, 0.7)))
  ok <- a$class == "not enough data (driver known)" && b$class == "not enough data (driver known)" && c$class == "shrinkage deficit" &&
    d$class != "not enough data (driver known)" && cr$class == "not enough data (driver known)" && cr$matched == "credited to residuals"
  list(ok = ok, detail = sprintf("known n 9: %s; difference n 9: %s; both 12: %s; def_all 0.9 with known n 9: %s; credited to residuals kept in matched: '%s'",
                                 a$class, b$class, c$class, d$class, cr$matched))
})

writeLines(c(sprintf("W1.3 unit tests, %s (R %s)", format(Sys.time(), "%Y-%m-%d %H:%M:%S %Z"), getRversion()),
             sprintf("%d PASS, %d FAIL, %d SKIP", sum(results$result == "PASS"), sum(results$result == "FAIL"), sum(results$result == "SKIP")),
             "", sprintf("%-4s %s: %s", results$result, results$test, results$detail)), out_file)
cat("\nwritten", out_file, "\n")
if (any(results$result == "FAIL")) quit(status = 1L)
