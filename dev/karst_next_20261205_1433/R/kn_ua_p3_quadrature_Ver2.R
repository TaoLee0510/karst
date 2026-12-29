# kn_ua_p3_quadrature_Ver2.R -- Ver2 (fix round UA_P3F after log/UA_P3_audit.md: M1, M2, S1, S2, R1, R2). Line UA, pre-diagnostic P3 (design/D_UA_P3_r2.md, sha256 345c0a59, parts 2, 3 "Time" and 4): at the sparse karyotypes of a default KARST fit, the posterior mean and sd of the
# relative fitness by the normal approximation (`mode`, the package's own), by Gauss-Hermite rules on the path through the normal approximation (`normal`, `curv`, `quad`) and with the other latent
# variables at their conditional mode (`full`), and the timed refit that the rule of part 3 needs. A new file; it sources nothing (the loader is R/kn_ua_p3_pick_Ver2.R).
# needs_truth = FALSE: it reads the counts of the data set, the stored K0 forecast record, the stored default fit record (and, where given, a bundle of step 2A). No population, target or truth object
# is opened.
#
#   Rscript R/kn_ua_p3_quadrature_Ver2.R TABLE TASK --root ROOT [--bundle-root DIR]
#     ROOT = <study>/results_hpc/ua/ua_p3_<date> (the only write root); TABLE: tasks_ua_p3_lib<i>.tsv of ROOT/tables; DIR: a label of step 2A (results_hpc/ua/ua_s2a_<date>) whose bundles are used
#     where they exist. R_LIBS holds lib_alfak_dev_f93b2d2 and the karst library of the stored fit (the manifest of the tables names it).
#   Writes: values/<rate>/<ds>__ua__p3.rds with its run record (and, where the fit was refitted here, maps/, draws/, fits/ of R/kn_ua_fit.R).
#   Exit codes: 0 done, 1 a defect or a failed check, 3 an input is missing, 4 out of memory, 5 a guard refused a read.

KUP3 <- list(
  version = "UA P3 Ver2 (design/D_UA_P3_r2.md 345c0a59)",
  spec_file = "design/D_UA_P3_r2.md",
  spec_sha256 = "345c0a59e0326ff96e0f8bf8f3b77cef19dbf048005255a0024a693b0831548c",
  spec_gate = "log/gate_ua_p3_spec.txt",
  pilot_gate = "log/gate_ua_s1_pilot.txt",
  needs_truth = FALSE,
  label_re = "^ua_p3_[0-9]{8}$",
  format = "ua_p3_values_v2",
  manifest = "ua_p3_manifest.tsv", count_manifest = "ua_p3_count_manifest.tsv", counts_file = "ua_p3_counts.tsv", list_file = "ua_p3_list.tsv",
  table_re = "^tasks_ua_p3_lib[0-9]+\\.tsv$",
  n_pts = 5L, n_check = 7L, n_ref = 25L,    # n_ref: `quad25` at the `full` nodes, reported, no rule
  sparse_max_cells = 2,
  min_scored = 20L, n_per_rate = 4L, rates = c("lit1", "lit2", "lit3"),
  walk_key = "UA|p3|", full_key = "UA|p3|full|", n_full = 20L,
  tol_grad = 1e-8, tol_mode = 1e-8, tol_timing = 1e-8,
  unstable_value = 0.1, unstable_sd = 0.1, unstable_weight = 0.9,
  full_line = 0.1, full_sets = 3L, sets_needed = 10L, n_sets = 12L, time_ratio = 0.5, z = 1.96,
  chunk = 100L, newton_max = 100L, newton_tol = 1e-8, newton_loose = 1e-5, newton_decrement = 1e-10,
  # ---- readings of the spec where it can be read in two ways (log/UA_P3.md); each is one setting ----
  unstable_sd_ref = "five",                  # "the two sds by more than 10%": of the 5-point sd (the value used); "seven": of the 7-point sd
  full_sd_ref = "mode",                      # "above 0.1 sd" of |full - quad|: relative_sd_model (as in `unstable`); "quad": the corrected sd of quad
  walk_base_scope = "rate",                  # "its base has none yet": among the data sets taken in this rate's walk; "all": among all taken so far
  time_alone_beats_shortcut = TRUE           # only rule 3 fails and the shortcut's condition also holds: TRUE: M5 closes, time alone; FALSE: not decided
)

kup3_defect <- function(msg) stop(structure(class = c("kn_run2_fail", "error", "condition"), list(message = msg, call = NULL, exit = 1L)))
kup3_missing <- function(msg) stop(structure(class = c("kn_run2_input_missing", "kn_run2_fail", "error", "condition"), list(message = msg, call = NULL, exit = 3L)))

# ---- gates and places ------------------------------------------------------------------------------------------------------------------------

# The spec gate: line 1 PASS, a line that starts with the spec's sha256, and the spec in the folder is that one.
kup3_spec_gate <- function(study) {
  f <- file.path(study, KUP3$spec_gate)
  if (!file.exists(f)) kup3_defect(paste("refused: the gate file of the spec is missing:", KUP3$spec_gate))
  l <- readLines(f, warn = FALSE)
  if (length(l) < 2L || l[1L] != "PASS" || !any(startsWith(l, KUP3$spec_sha256))) kup3_defect("refused: the gate file of the spec does not hold PASS and the spec's sha256")
  if (!identical(digest::digest(file = file.path(study, KUP3$spec_file), algo = "sha256"), KUP3$spec_sha256)) kup3_defect("refused: the spec differs from its frozen sha256")
  invisible(TRUE)
}
# The pilot gate (brief): line 1 PASS and the pilot table's sha256 in the file; kus_pilot_gate (stage 1) also checks every drawing script that the file names.
kup3_pilot_gate <- function(study, table_sha) {
  if (!(is.character(table_sha) && length(table_sha) == 1L && grepl("^[0-9a-f]{64}$", table_sha))) kup3_defect("refused: the sha256 of the pilot table is not 64 hex digits")
  r <- kus_pilot_gate(study, file.path(study, KUP3$pilot_gate), table_sha)
  if (!isTRUE(r$ok)) kup3_defect(paste("refused:", r$reason))
  invisible(TRUE)
}
# The only output root: <study>/results_hpc/ua/ua_p3_<date>.
kup3_root <- function(study, root) {
  root <- sub("/+$", "", root)
  if (!nzchar(root) || !identical(dirname(root), file.path(study, "results_hpc", "ua")) || !grepl(KUP3$label_re, basename(root)))
    kup3_defect(sprintf("refused: the output root must be <study>/results_hpc/ua/ua_p3_<date>, not '%s'", root))
  root
}
kup3_values_file <- function(root, rate_id, dataset_id) file.path(root, "values", rate_id, paste0(dataset_id, "__ua__p3.rds"))

# A file of the tables folder, checked against the sha256 that the manifest names for it.
kup3_manifest_check <- function(root, man_name, file) {
  m <- kl2g_read_plain(file.path(root, "tables", man_name))
  k <- which(m$role == "output" & m$file == file)
  f <- file.path(root, "tables", file)
  if (length(k) != 1L || !file.exists(f) || !identical(kn_run2_sha256(f), m$sha256[k])) kup3_defect(paste("the file differs from the manifest of the tables:", file))
  invisible(m)
}

# ---- the quadrature rule ---------------------------------------------------------------------------------------------------------------------

# Gauss-Hermite rule with `m` points for the weight exp(-x^2) (Golub-Welsch).
kup3_gh <- function(m) {
  J <- matrix(0, m, m)
  if (m > 1L) for (k in seq_len(m - 1L)) J[k, k + 1L] <- J[k + 1L, k] <- sqrt(k / 2)
  e <- eigen(J, symmetric = TRUE)
  o <- order(e$values)
  x <- e$values[o]; w <- sqrt(pi) * e$vectors[1L, o]^2
  list(x = (x - rev(x)) / 2, w = (w + rev(w)) / 2)
}
# The product rule in two dimensions: z (m^2 x 2) and the log weights.
kup3_grid <- function(m) {
  r <- kup3_gh(m)
  i <- rep(seq_len(m), times = m); j <- rep(seq_len(m), each = m)
  list(m = m, z = cbind(r$x[i], r$x[j]), logw = log(r$w[i]) + log(r$w[j]))
}

# ---- the model: what the quadrature needs of a fit -------------------------------------------------------------------------------------------
# uhat (the latent variables), ell(u) (minus the joint objective), grad(u) (its gradient), hess(u) (minus its Hessian, i.e. of the objective), solve(rhs) (A^-1 rhs, A the package's information),
# zeta, g (positions of zeta_i and g_i of state i in u), s (2P - 1 per state), majors (states), omega (their weights), h, dh (exp and its derivative).

kup3_model <- function(uhat, ell, grad, hess, solve, zeta, g, s, majors, omega, h = exp, dh = exp) {
  list(uhat = uhat, ell = ell, grad = grad, hess = hess, solve = solve, zeta = zeta, g = g, s = s, majors = majors, omega = omega / sum(omega), h = h, dh = dh)
}

# The model of a fit from sparse_joint_rebuild() (the real counts, log_scale mapped out). Stops when the rebuilt objective is not the full latent vector at the stored mode.
kup3_fit_model <- function(fit, rb) {
  obj <- rb$objective
  uhat <- obj$env$par
  nm <- names(uhat); uhat <- unname(uhat)
  if (!identical(as.integer(obj$env$random), seq_along(uhat))) kup3_defect("the latent variables are not the whole parameter vector of the rebuilt objective")
  if (length(rb$solver$mode) != length(uhat) || !identical(as.character(rb$solver$names), nm) || max(abs(rb$solver$mode - uhat)) > KUP3$tol_mode)
    kup3_defect("the rebuilt mode differs from the objective's parameter vector")
  s <- fit$summary
  labels <- as.character(s$karyotype)
  dom <- rb$problem$domain
  if (!identical(as.character(dom$labels), labels)) kup3_defect("the states of the rebuilt problem are not those of the fit's summary")
  zeta <- which(nm == "zeta"); g <- which(nm == "g")
  if (length(zeta) != length(labels) || length(g) != length(labels)) kup3_defect("zeta and g do not have one value per state")
  if (ncol(dom$y) != 2L) kup3_defect("the fit does not have two time points")
  self <- 2 * exp(rb$problem$kernel$log_self) - 1
  majors <- which(s$major %in% TRUE)
  total <- dom$y[, 1L] + dom$y[, 2L]
  if (!length(majors) || !(sum(total[majors]) > 0)) kup3_defect("the fit has no major with cells")
  list(model = kup3_model(uhat, ell = function(u) -as.numeric(obj$env$f(u, order = 0))[1L], grad = function(u) -as.numeric(obj$env$f(u, order = 1)),
                          hess = function(u) { H <- obj$env$spHess(u, random = TRUE); H@x <- H@x + 0; H },   # a copy: spHess() overwrites one object
                          solve = function(rhs) as.matrix(rb$solver$solve(rhs)),
                          zeta = zeta, g = g, s = self, majors = majors, omega = total[majors]),
       states = data.frame(karyotype = labels, y0 = unname(dom$y[, 1L]), y1 = unname(dom$y[, 2L]), major = s$major %in% TRUE,
                           mode = s$relative_fitness, sd_model = s$relative_sd_model, sd_cal = s$relative_sd, stringsAsFactors = FALSE))
}

# The gradient check of part 4: the largest absolute gradient of ell over the latent variables at uhat against the one that sparse_joint_rebuild() returns.
kup3_gradient_check <- function(model, stored_gradient, tol = KUP3$tol_grad) {
  ours <- max(abs(model$grad(model$uhat)))
  data.frame(ours = ours, rebuild = stored_gradient, difference = abs(ours - stored_gradient), pass = is.finite(ours) && is.finite(stored_gradient) && abs(ours - stored_gradient) <= tol)
}

# r_i(u): net rate of state i minus the reference's.
kup3_r <- function(model, u, i) model$s[i] * model$h(u[model$g[i]]) - sum(model$omega * model$s[model$majors] * model$h(u[model$g[model$majors]]))

# The linearised reference: c_ref, C c_ref and its variance.
kup3_ref <- function(model) {
  rhs <- numeric(length(model$uhat))
  j <- model$g[model$majors]
  rhs[j] <- model$omega * model$s[model$majors] * model$dh(model$uhat[j])
  cov <- as.numeric(model$solve(matrix(rhs, ncol = 1L)))
  list(rhs = rhs, cov = cov, var = sum(rhs * cov))
}

# The columns of C = A^-1 of zeta_i and g_i for the states `states`: an n x 2 length(states) matrix.
kup3_columns <- function(model, states) {
  idx <- as.vector(rbind(model$zeta[states], model$g[states]))
  E <- Matrix::sparseMatrix(i = idx, j = seq_along(idx), x = 1, dims = c(length(model$uhat), length(idx)))
  as.matrix(model$solve(E))
}

# State i: C_ii, its lower Cholesky factor (order zeta_i, g_i), B = C_.i C_ii^-1 and the variances of the linearised r_i (whole, and along the path).
kup3_prep <- function(model, ref, i, Cc) {
  iz <- model$zeta[i]; ig <- model$g[i]
  Cii <- Cc[c(iz, ig), , drop = FALSE]; Cii <- (Cii + t(Cii)) / 2
  L <- t(chol(Cii))
  Ci <- solve(Cii)
  B <- Cc %*% Ci
  B[iz, ] <- c(1, 0); B[ig, ] <- c(0, 1)
  ci <- model$s[i] * model$dh(model$uhat[ig])
  q <- ci * Cc[ig, ] - as.numeric(crossprod(ref$rhs, Cc))                     # c' C_.i
  var_path <- as.numeric(crossprod(q, Ci %*% q))
  var_total <- ci^2 * Cc[ig, 2L] - 2 * ci * sum(ref$rhs * Cc[, 2L]) + ref$var  # c' C c
  list(i = i, iz = iz, ig = ig, Cii = Cii, L = L, B = B, var_path = var_path, var_total = var_total)
}

# The points of the path: d (K x 2, the moves of a = (zeta_i, g_i)) and U (n x K, the latent vectors).
kup3_path <- function(model, prep, grid) {
  d <- sqrt(2) * grid$z %*% t(prep$L)
  U <- model$uhat + tcrossprod(prep$B, d)
  U[prep$iz, ] <- model$uhat[prep$iz] + d[, 1L]
  U[prep$ig, ] <- model$uhat[prep$ig] + d[, 2L]
  list(d = d, U = U)
}

# Weighted mean and sd of r under exp(logW) (+ var_rest in squares); w_max: the largest scaled weight.
kup3_combine <- function(r, logW, var_rest) {
  m <- max(logW)
  if (!is.finite(m) || any(is.nan(logW))) return(list(value = NA_real_, sd = NA_real_, w_max = NA_real_, W = rep(NA_real_, length(logW))))
  W <- exp(logW - m); W <- W / sum(W)
  v <- sum(W * r)
  list(value = v, sd = sqrt(sum(W * (r - v)^2) + var_rest), w_max = max(W), W = W)
}

# The log weights of the three rules on the path. `dl` = ell(u_k) - ell(uhat); D = B' H B.
kup3_logw_normal <- function(grid) grid$logw
kup3_logw_curv <- function(grid, d, D) grid$logw - 0.5 * rowSums((d %*% D) * d) + rowSums(grid$z^2)
kup3_logw_quad <- function(grid, dl) grid$logw + dl + rowSums(grid$z^2)

# The K evaluations of one state: r at each point and ell(u_k) - ell(uhat).
kup3_eval <- function(model, prep, grid, ell0) {
  p <- kup3_path(model, prep, grid)
  r <- vapply(seq_len(ncol(p$U)), function(k) kup3_r(model, p$U[, k], prep$i), 0)
  dl <- vapply(seq_len(ncol(p$U)), function(k) model$ell(p$U[, k]) - ell0, 0)
  dl[is.nan(dl)] <- -Inf                        # an overflowing rate: the likelihood there is 0
  list(r = r, dl = dl, d = p$d, U = p$U)
}

# ---- full: the other latent variables at their conditional mode ------------------------------------------------------------------------------

kup3_pd_solve <- function(H, b) {
  tryCatch(withCallingHandlers({
    if (is.matrix(H)) { R <- chol(H); backsolve(R, forwardsolve(t(R), b)) } else
      as.numeric(Matrix::solve(Matrix::Cholesky(Matrix::forceSymmetric(H), LDL = FALSE, perm = TRUE), b))
  }, warning = function(w) stop(conditionMessage(w))), error = function(e) NULL)
}
kup3_logdet <- function(H) {
  if (is.matrix(H)) return(2 * sum(log(diag(chol(H)))))
  as.numeric(Matrix::determinant(Matrix::forceSymmetric(H), logarithm = TRUE)$modulus)
}
# Newton for the free variables with the two of `fixed` held, from u0. converged: the largest gradient below tol, or the Newton decrement of an undamped step below newton_decrement (rounding can
# hold the gradient above tol), or no step lowers the objective any more and the gradient is below newton_loose.
kup3_conditional <- function(model, u0, fixed, maxit = KUP3$newton_max, tol = KUP3$newton_tol) {
  free <- seq_along(u0)[-fixed]
  u <- u0; n_eval <- 0L
  f <- -model$ell(u); n_eval <- n_eval + 1L
  fail <- function(why) list(ok = FALSE, why = why, u = u, n_eval = n_eval)
  if (!is.finite(f)) return(fail("objective not finite at the start"))
  converged <- !length(free)
  for (it in seq_len(maxit)) {
    if (converged) break
    gr <- -model$grad(u)[free]
    if (any(!is.finite(gr))) return(fail("gradient not finite"))
    if (max(abs(gr)) < tol) { converged <- TRUE; break }
    H <- model$hess(u)[free, free, drop = FALSE]
    step <- kup3_pd_solve(H, gr); damped <- is.null(step)
    lambda <- 1e-6 * max(1, max(abs(Matrix::diag(H))))
    while (is.null(step) && lambda < 1e12) {
      HH <- if (is.matrix(H)) H + diag(lambda, nrow(H)) else H + Matrix::Diagonal(nrow(H), lambda)
      step <- kup3_pd_solve(HH, gr)
      lambda <- lambda * 10
    }
    if (is.null(step)) return(fail("no positive definite step"))
    p <- -as.numeric(step)
    if (!damped && -sum(gr * p) < KUP3$newton_decrement) { converged <- TRUE; break }
    alpha <- 1; moved <- FALSE
    for (h in 1:40) {
      v <- u; v[free] <- u[free] + alpha * p
      fv <- -model$ell(v); n_eval <- n_eval + 1L
      if (is.finite(fv) && fv <= f + 1e-4 * alpha * sum(gr * p) + 1e-12 * max(1, abs(f))) { u <- v; f <- fv; moved <- TRUE; break }
      alpha <- alpha / 2
    }
    if (!moved) { if (max(abs(gr)) < KUP3$newton_loose) { converged <- TRUE; break }; return(fail("line search failed")) }
  }
  if (!converged) return(fail("not converged"))
  ld <- if (length(free)) {
    H <- model$hess(u)[free, free, drop = FALSE]
    if (is.null(kup3_pd_solve(H, rep(0, length(free))))) return(fail("Hessian not positive definite at the end"))
    kup3_logdet(H)
  } else 0
  list(ok = TRUE, why = "", u = u, ell = -f, logdet = ld, n_eval = n_eval)
}
# `full` of one state on the grid: at each point of the path a_k the others go to their conditional mode (started on the path).
kup3_full <- function(model, prep, grid, var_rest) {
  p <- kup3_path(model, prep, grid)
  K <- ncol(p$U)
  r <- numeric(K); logW <- numeric(K); n_eval <- 0L
  for (k in seq_len(K)) {
    if (!is.finite(model$ell(p$U[, k]))) { logW[k] <- -Inf; next }
    z <- kup3_conditional(model, p$U[, k], c(prep$iz, prep$ig))
    n_eval <- n_eval + z$n_eval
    if (!z$ok) return(list(ok = FALSE, why = z$why, value = NA_real_, sd = NA_real_, n_eval = n_eval))
    r[k] <- kup3_r(model, z$u, prep$i)
    logW[k] <- grid$logw[k] + z$ell - 0.5 * z$logdet + sum(grid$z[k, ]^2)
  }
  cb <- kup3_combine(r, logW, var_rest)
  list(ok = is.finite(cb$value), why = "", value = cb$value, sd = cb$sd, n_eval = n_eval)
}

# ---- the data set ----------------------------------------------------------------------------------------------------------------------------

kup3_sparse_states <- function(states, max_cells = KUP3$sparse_max_cells) which(!states$major & states$y0 + states$y1 <= max_cells)
# The states that get `full`: the first n by SHA-256 of "UA|p3|full|<dataset_id>|<karyotype>".
kup3_full_pick <- function(dataset_id, karyotypes, n = KUP3$n_full) {
  h <- vapply(karyotypes, function(k) digest::digest(enc2utf8(paste0(KUP3$full_key, dataset_id, "|", k)), algo = "sha256", serialize = FALSE), "", USE.NAMES = FALSE)
  karyotypes[order(h, method = "radix")][seq_len(min(n, length(karyotypes)))]
}
kup3_unstable <- function(v5, v7, sd5, sd7, sd_model, w_max, ref = KUP3$unstable_sd_ref) {
  base <- switch(ref, five = sd5, seven = sd7, kup3_defect(paste("unknown reading of the 10% rule:", ref)))
  out <- abs(v5 - v7) > KUP3$unstable_value * sd_model | abs(sd7 - sd5) > KUP3$unstable_sd * base | w_max > KUP3$unstable_weight
  out | is.na(out)                                     # a node without a finite 5 or 7 point value is unstable
}

# All values at the sparse states. First pass, timed (spec 3 "Time"): solves, points, evaluations, sums of `quad` at 5 points for all sparse states, and nothing else.
# Second pass, not timed: normal, curv, the 7-point check and full. Returns list(nodes, quad_seconds, n_eval, sec_per_eval, sd_check).
kup3_values <- function(model, states, dataset_id, n_pts = KUP3$n_pts, n_check = KUP3$n_check, n_full = KUP3$n_full, chunk = KUP3$chunk, n_ref = KUP3$n_ref) {
  sp <- kup3_sparse_states(states)
  if (!length(sp)) kup3_defect(paste(dataset_id, ": the fit has no sparse state"))
  grid <- kup3_grid(n_pts); grid_chk <- kup3_grid(n_check)
  chunks <- split(sp, ceiling(seq_along(sp) / chunk))
  n <- length(sp)
  q <- data.frame(quad = numeric(n), sd_quad = numeric(n), w_max = numeric(n), var_rest = numeric(n), var_path = numeric(n), var_total = numeric(n))
  keep_r <- vector("list", n); keep_d <- vector("list", n)
  n_zero <- integer(n)
  invisible(gc())
  t0 <- proc.time()[["elapsed"]]
  ref <- kup3_ref(model)
  ell0 <- model$ell(model$uhat)
  at <- 0L
  for (cs in chunks) {
    cols <- kup3_columns(model, cs)
    for (j in seq_along(cs)) {
      at <- at + 1L
      pr <- kup3_prep(model, ref, cs[j], cols[, c(2L * j - 1L, 2L * j), drop = FALSE])
      var_rest <- max(states$sd_model[cs[j]]^2 - pr$var_path, 0)
      ev <- kup3_eval(model, pr, grid, ell0)
      cb <- kup3_combine(ev$r, kup3_logw_quad(grid, ev$dl), var_rest)
      q[at, ] <- list(cb$value, cb$sd, cb$w_max, var_rest, pr$var_path, pr$var_total)
      keep_r[[at]] <- ev$r; keep_d[[at]] <- ev$d
      n_zero[at] <- sum(ev$dl == -Inf)
    }
  }
  quad_seconds <- proc.time()[["elapsed"]] - t0

  # the package's model variance of r_i must be c' C c of the linearisation used here
  sd_lin <- sqrt(pmax(q$var_total, 0))
  sd_check <- max(abs(sd_lin - states$sd_model[sp]) / (1e-8 + states$sd_model[sp]))

  H <- model$hess(model$uhat)
  grid_ref <- kup3_grid(n_ref)
  full_keys <- kup3_full_pick(dataset_id, states$karyotype[sp], n_full)
  out <- data.frame(normal = rep(NA_real_, n), sd_normal = NA_real_, curv = NA_real_, sd_curv = NA_real_, quad7 = NA_real_, sd_quad7 = NA_real_,
                    full_sel = states$karyotype[sp] %in% full_keys, full = NA_real_, sd_full = NA_real_, full_why = "", quad25 = NA_real_,
                    sd_quad25 = NA_real_, stringsAsFactors = FALSE)
  at <- 0L; n_full_eval <- 0L
  for (cs in chunks) {
    cols <- kup3_columns(model, cs)
    for (j in seq_along(cs)) {
      at <- at + 1L
      pr <- kup3_prep(model, ref, cs[j], cols[, c(2L * j - 1L, 2L * j), drop = FALSE])
      vr <- q$var_rest[at]
      cb <- kup3_combine(keep_r[[at]], kup3_logw_normal(grid), vr)
      out$normal[at] <- cb$value; out$sd_normal[at] <- cb$sd
      D <- crossprod(pr$B, as.matrix(H %*% pr$B))
      cb <- kup3_combine(keep_r[[at]], kup3_logw_curv(grid, keep_d[[at]], (D + t(D)) / 2), vr)
      out$curv[at] <- cb$value; out$sd_curv[at] <- cb$sd
      ev <- kup3_eval(model, pr, grid_chk, ell0)
      cb <- kup3_combine(ev$r, kup3_logw_quad(grid_chk, ev$dl), vr)
      out$quad7[at] <- cb$value; out$sd_quad7[at] <- cb$sd
      if (out$full_sel[at]) {
        fu <- kup3_full(model, pr, grid, vr)
        out$full[at] <- fu$value; out$sd_full[at] <- fu$sd; out$full_why[at] <- fu$why
        n_full_eval <- n_full_eval + fu$n_eval
        ev <- kup3_eval(model, pr, grid_ref, ell0)                                # not in quad_seconds
        cb <- kup3_combine(ev$r, kup3_logw_quad(grid_ref, ev$dl), vr)
        out$quad25[at] <- cb$value; out$sd_quad25[at] <- cb$sd
      }
    }
  }
  n_bench <- 100L
  t1 <- proc.time()[["elapsed"]]
  for (k in seq_len(n_bench)) model$ell(model$uhat)
  sec_per_eval <- (proc.time()[["elapsed"]] - t1) / n_bench

  nodes <- cbind(states[sp, c("karyotype", "y0", "y1", "mode", "sd_model", "sd_cal")], q[, c("quad", "sd_quad", "w_max", "var_rest", "var_path")], out)
  nodes$n_zero <- n_zero
  nodes$sd_extra <- sqrt(pmax(nodes$sd_cal^2 - nodes$sd_model^2, 0))
  nodes$unstable <- kup3_unstable(nodes$quad, nodes$quad7, nodes$sd_quad, nodes$sd_quad7, nodes$sd_model, nodes$w_max)
  rownames(nodes) <- NULL
  n_ref_eval <- sum(out$full_sel) * nrow(grid_ref$z)
  list(nodes = nodes, quad_seconds = quad_seconds, sec_per_eval = sec_per_eval,
       n_eval = c(quad5 = n * nrow(grid$z) + 1L, quad7 = n * nrow(grid_chk$z), full = n_full_eval, quad25 = n_ref_eval,
                  total = n * (nrow(grid$z) + nrow(grid_chk$z)) + n_full_eval + n_ref_eval + 1L),
       sd_check = sd_check)
}

# The package's mode values at every observed or fitted karyotype (the reference nodes of the scorer can lie outside the domain). `api$predict` as kua2_api().
kup3_mode_all <- function(fit, counts, api) {
  keys <- unique(c(as.character(fit$summary$karyotype), rownames(as.matrix(counts))))
  p <- api$predict(fit, keys)
  if (!identical(as.character(p$karyotype), keys)) kup3_defect("predict() returns other labels than asked for")
  data.frame(karyotype = keys, mode = p$relative_fitness, sd_model = p$relative_sd_model, sd_cal = p$relative_sd, in_domain = as.logical(p$in_domain), stringsAsFactors = FALSE)
}

# ---- the fit of a data set -------------------------------------------------------------------------------------------------------------------

# The refit that is only timed: the calls of kn_e2_run_karst with the stored seed, counts, times and beta. `fr`: the stored fit record.
kup3_timing_refit <- function(counts, fr) {
  ct <- kn_e2_counts_times(list(counts = counts))
  if (ncol(ct$counts) != 2L) kup3_defect("the data set does not have two time points")
  set.seed(fr$seed)
  invisible(gc())
  karst::fit_sparse_joint(ct$counts, dt = diff(ct$times), beta = fr$beta_given)
}
kup3_compare_fits <- function(used, timed, tol = KUP3$tol_timing) {
  a <- used$summary; b <- timed$summary
  m <- match(a$karyotype, b$karyotype)
  if (nrow(a) != nrow(b) || anyNA(m)) return(Inf)
  max(abs(a$relative_fitness - b$relative_fitness[m]), abs(a$relative_sd_model - b$relative_sd_model[m]))
}

# The fit that is evaluated. A bundle of step 2A.4 or 2A.5 is used where it exists (its own checks, check (a) against the stored map among them, must pass); else R/kn_ua_fit.R refits
# and checks (a) to (d) under this label. Returns list(fit, source, fit_sha, checks, bundle_sha).
kup3_provider <- function(study, root, table_file, task_no, row, bundle_root = NULL) {
  from_bundle <- function(dir, source) {
    bf <- kua2_bundle_file(dir, row$rate_id, row$dataset_id)
    B <- kua2_read_done(bf)
    b <- B$rec
    if (!identical(as.character(b$dataset_id), row$dataset_id)) kup3_defect("the bundle holds another data set")
    if (!identical(b$outcome, "")) kup3_defect(paste("the bundle has no map:", b$outcome))
    if (any(b$checks$pass %in% FALSE) || !any(b$checks$check == "a_map_bit_for_bit" & b$checks$pass %in% TRUE)) kup3_defect("the check of the bundle against the stored map did not pass")
    s <- b$sources
    if (!identical(s$sha256[s$role == "fit"], row$fit_sha) || !identical(s$sha256[s$role == "K0"], row$k_sha)) kup3_defect("the bundle was made from other stored records than the table names")
    ff <- kua2_refit_file(dir, row$rate_id, row$dataset_id)
    if (!file.exists(ff)) kup3_missing(paste("the refitted fit of the bundle is missing:", ff))
    if (!identical(kn_run2_sha256(ff), b$fit_sha256)) kup3_defect("the refitted fit differs from the sha256 of its bundle")
    list(fit = readRDS(ff), source = source, fit_sha = b$fit_sha256, checks = b$checks, bundle_sha = B$sha)
  }
  if (!is.null(bundle_root) && file.exists(kua2_bundle_file(bundle_root, row$rate_id, row$dataset_id))) return(from_bundle(bundle_root, "bundle"))
  if (row$ua_group == "stageC_old") kup3_defect("P3 uses own data sets only")
  st <- kua2_fit_task(study, root, table_file, task_no)
  if (!identical(st, 0L)) kup3_defect("R/kn_ua_fit.R did not finish")
  from_bundle(root, "refit")
}

# ---- the task --------------------------------------------------------------------------------------------------------------------------------

kup3_code_files <- function() c("R/kn_ua_p3_quadrature_Ver2.R", "R/kn_ua_p3_pick_Ver2.R", "R/kn_ua_fit.R", "R/kn_ua_s2a_lib.R", "R/kn_ua_s1_io.R")

kup3_task <- function(study, root, table_file, task_no, bundle_root = NULL, provider = kup3_provider, api = kua2_api()) {
  kup3_spec_gate(study)
  table_file <- kl2g_abs(table_file, study)
  if (!grepl(KUP3$table_re, basename(table_file)) || dirname(table_file) != file.path(root, "tables")) kup3_defect(paste("not a values table of this label:", table_file))
  man <- kup3_manifest_check(root, KUP3$manifest, basename(table_file))
  psha <- man$sha256[man$role == "pilot"]
  if (length(psha) != 1L) kup3_defect("the manifest names no pilot table")
  kup3_pilot_gate(study, psha)
  tab <- kl2g_read_table(table_file)
  row <- tab[tab$task == task_no, , drop = FALSE]
  if (nrow(row) != 1L) kup3_defect(sprintf("task %d is not exactly one development row of %s", task_no, basename(table_file)))
  row <- as.list(row)
  if (!identical(row$ua_group, "pool3") || !(row$rate_id %in% KUP3$rates)) kup3_defect("a row of the values table is not an own data set with an event at lit1 to lit3")

  data_f <- kua2_data_file(study, row$data_root, row$generator, row$dataset_id)
  k_f <- kua2_record_file(study, row$k_root, "forecast", "karst", row$rate_id, row$k_id)
  fit_f <- kua2_record_file(study, row$fit_root, "fit", "karst", row$rate_id, row$fit_id)
  kua2_need(kua2_with_run(c(`data set` = data_f, `K0 forecast record` = k_f, `default fit record` = fit_f)))
  out <- kup3_values_file(root, row$rate_id, row$dataset_id)
  kua2_assert_out(out, root)

  code_hash <- kua2_hash_files(study, c(kup3_code_files(), kua2_deps(c("fit", "fc"))))
  build <- c(karst = kn_e2_build_id("karst"), alfakR = kn_e2_build_id("alfakR"))
  inputs <- c(dataset = kn_run2_sha256(data_f), K0 = row$k_sha, fit = row$fit_sha)
  if (!is.null(bundle_root) && file.exists(kua2_bundle_file(bundle_root, row$rate_id, row$dataset_id)))
    inputs <- c(inputs, bundle = kn_run2_sha256(kua2_bundle_file(bundle_root, row$rate_id, row$dataset_id)))
  cmp <- c(code_hash = code_hash, row_md5 = digest::digest(paste(unlist(row[setdiff(names(row), "task")]), collapse = "|"), algo = "md5", serialize = FALSE),
           library_karst = build[["karst"]], stats::setNames(inputs, paste0("input_sha256:", names(inputs))))
  info <- rbind(kn_run2_info(row_id = paste0(row$dataset_id, "__ua__p3"), task = task_no, table = basename(table_file), kind = "p3values", memory_tier = kn_run2_memory_tier(),
                             node = Sys.info()[["nodename"]], R = R.version.string, started = format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z"), slurm_job = Sys.getenv("SLURM_JOB_ID"),
                             slurm_array_job = Sys.getenv("SLURM_ARRAY_JOB_ID"), slurm_array_task = Sys.getenv("SLURM_ARRAY_TASK_ID")),
                data.frame(item = paste0("cmp:", names(cmp)), value = kn_run2_clean(cmp), stringsAsFactors = FALSE))
  dir.create(dirname(out), recursive = TRUE, showWarnings = FALSE)
  if (kn_run2_begin(out, info) == "exists") { cat(sprintf("EXISTS, not rerun (record verifies): %s\n", row$dataset_id)); return(invisible(0L)) }
  t0 <- proc.time()[["elapsed"]]

  got <- provider(study, root, table_file, task_no, row, bundle_root)
  ds <- kl2g_read_counts(row$data_root, study, row$generator, row$dataset_id)
  FR <- kua2_read_fit(study, row$fit_root, row$rate_id, row$fit_id, row$dataset_id, row$fit_sha)
  timed <- kup3_timing_refit(ds$counts, FR$rec)
  fit_seconds <- timed$diagnostics$seconds
  if (!(is.numeric(fit_seconds) && length(fit_seconds) == 1L && is.finite(fit_seconds) && fit_seconds > 0)) kup3_defect("the timing refit has no time")
  d_fit <- kup3_compare_fits(got$fit, timed)
  if (!(d_fit <= KUP3$tol_timing)) kup3_defect(sprintf("STOP (spec 4): the refit differs from the fit that passed the check against the stored map (largest difference %s)", format(d_fit)))
  rm(timed)

  t_rb <- proc.time()[["elapsed"]]
  rb <- api$rebuild(got$fit)
  rebuild_seconds <- proc.time()[["elapsed"]] - t_rb
  fm <- kup3_fit_model(got$fit, rb)
  gc_row <- kup3_gradient_check(fm$model, rb$solver$gradient)
  if (!gc_row$pass) kup3_defect(sprintf("STOP (spec 4): the gradient check fails (%s against %s)", format(gc_row$ours), format(gc_row$rebuild)))
  # u_hat gives the package's relative fitness at every state
  mode_diff <- max(abs(vapply(seq_len(nrow(fm$states)), function(i) kup3_r(fm$model, fm$model$uhat, i), 0) - fm$states$mode))
  if (!(mode_diff <= KUP3$tol_mode)) kup3_defect(sprintf("the value at the mode differs from the package's relative fitness by %s", format(mode_diff)))
  v <- kup3_values(fm$model, fm$states, row$dataset_id)
  if (!(v$sd_check <= 1e-6)) kup3_defect(sprintf("the linearised model sd differs from relative_sd_model by %s (relative)", format(v$sd_check)))
  mode_all <- kup3_mode_all(got$fit, ds$counts, api)

  rec <- list(format = KUP3$format, dataset_id = row$dataset_id, rate_id = row$rate_id, nodes = v$nodes, mode_all = mode_all,
              n_states = nrow(fm$states), n_major = sum(fm$states$major), fit_seconds = fit_seconds, quad_seconds = v$quad_seconds, rebuild_seconds = rebuild_seconds, n_eval = v$n_eval, sec_per_eval = v$sec_per_eval,
              checks = data.frame(check = c("gradient", "gradient_rebuild", "gradient_difference", "timing_refit_difference", "mode_difference", "sd_model_relative_difference"),
                                  value = c(gc_row$ours, gc_row$rebuild, gc_row$difference, d_fit, mode_diff, v$sd_check), stringsAsFactors = FALSE),
              fit_source = got$source, fit_sha = got$fit_sha, bundle_sha = got$bundle_sha, fit_checks = got$checks, inputs = inputs,
              readings = KUP3[c("unstable_sd_ref", "full_sd_ref", "walk_base_scope", "time_alone_beats_shortcut")], node = Sys.info()[["nodename"]],
              seconds = proc.time()[["elapsed"]] - t0, peak_memory = kn_run2_peak_memory_mb(), memory_tier = kn_run2_memory_tier(), code_hash = code_hash, truth_read = FALSE)
  kn_run2_atomic_rds(rec, out)
  kn_run2_complete(out, kn_run2_info(status = "ok", message = "", seconds = sprintf("%.3f", rec$seconds), peak_memory_mb = sprintf("%.1f", rec$peak_memory), result_sha256 = kn_run2_sha256(out)))
  cat(sprintf("%s: ok, fit %s; %d states, %d sparse, %d unstable; fit %.1f s, quadrature %.1f s; %d evaluations (%.2f ms each)\n", row$dataset_id, got$source, rec$n_states, nrow(v$nodes),
              sum(v$nodes$unstable), fit_seconds, v$quad_seconds, v$n_eval[["total"]], 1000 * v$sec_per_eval))
  invisible(0L)
}

if (identical(basename(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "kn_ua_p3_quadrature_Ver2.R")) {
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
  source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
  suppressPackageStartupMessages(library(digest))
  source(file.path(KN_STUDY, "R", "kn_ua_p3_pick_Ver2.R"))
  kup3_load(KN_STUDY)
  args <- commandArgs(trailingOnly = TRUE)
  usage <- "usage: kn_ua_p3_quadrature_Ver2.R TABLE TASK --root ROOT [--bundle-root DIR]"
  if (length(args) < 4L || is.na(suppressWarnings(as.integer(args[[2L]])))) stop(usage, call. = FALSE)
  if (nzchar(Sys.getenv("KN_SUPERSEDE"))) stop("KN_SUPERSEDE is set: a label is never overwritten", call. = FALSE)
  opt <- function(k) { i <- match(k, args); if (is.na(i)) return(NULL); if (i == length(args)) stop("missing value of ", k, call. = FALSE); args[[i + 1L]] }
  for (p in c("karst", "alfakR")) suppressPackageStartupMessages(loadNamespace(p))
  r <- tryCatch({
    root <- kup3_root(KN_STUDY, kup3_need_opt(opt("--root"), usage))
    bundle_root <- opt("--bundle-root")
    if (!is.null(bundle_root)) bundle_root <- kua2_out_root(KN_STUDY, bundle_root)
    api <- kua2_api()
    kua2_guard_on(KN_STUDY)
    kn_split_guard_start()                        # the split guard (kua2_guard_on has started it already; named here for R/kn_split_guard_check.R)
    kup3_task(KN_STUDY, root, args[[1L]], as.integer(args[[2L]]), bundle_root = bundle_root, api = api)
  }, error = function(e) e)
  if (inherits(r, "error")) {
    code <- kup3_exit_code(r)
    message("kn_ua_p3_quadrature: ", if (code == KR2$exit_guard) "GUARD REFUSAL (stop rule of PLAN 13): " else "", conditionMessage(r))
    quit(status = code)
  }
}
