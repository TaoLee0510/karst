# Step 01: endpoint regression of one trajectory on the fixed platform (HPC,
# this run's library), against the OLD run's stored fit, landscape, E vector
# and ABM forecasts, plus the three `series` on two and on all time points.
#   Rscript scripts/s01_regression.R TASK_FILE ID     (columns: id, role)
# role: "propagable" (full checks) or "failure" (fit and export status only).
# Output RUN_RESULTS/p1/regression/<id>.rds
source(file.path(Sys.getenv("RUN_CODE", getwd()), "scripts", "common.R"))
load_paper_helpers()
paths <- bench_paths()
args <- commandArgs(TRUE)
task <- task_row(args[[1]], args[[2]])
id <- task$id
out_file <- file.path(run_results, "p1", "regression", paste0(id, ".rds"))
old_fit_dir <- file.path(old_results, "p1", "fits", id)
res <- list(id = id, role = task$role, host = Sys.info()[["nodename"]], karst = find.package("karst"))
fit2 <- function(x, times, series = "anchored")
  tryCatch(karst::fit_sparse_joint(x, dt = diff(times), beta = 5e-5, birth_rate = 1, initial_state = "balance",
                                   min_cn = 0, series = series), error = function(e) e)
export10 <- function(fit, times, dir) tryCatch({
  set.seed(1L)
  a <- karst::as_alfak(fit, minobs = 10, nboot = 500, n0 = 1e5, nb = 1e7, correct_efflux = TRUE, xval = FALSE,
                       first_time = times[1])
  karst::write_alfak_outputs(a, dir); "ok" }, error = function(e) conditionMessage(e))
cmp_fit <- function(a, b) {
  if (inherits(a, "error") || inherits(b, "error")) return(list(same_status = inherits(a, "error") == inherits(b, "error")))
  m <- match(a$summary$karyotype, b$summary$karyotype)
  list(same_domain = identical(sort(a$summary$karyotype), sort(b$summary$karyotype)),
       max_diff_relative = if (anyNA(m)) NA_real_ else max(abs(a$summary$relative_fitness - b$summary$relative_fitness[m])),
       max_diff_reference = abs(a$trend$reference$fitness - b$trend$reference$fitness),
       same_majors = identical(sort(a$summary$karyotype[a$summary$major]), sort(b$summary$karyotype[b$summary$major])),
       history = c(a$diagnostics$history, b$diagnostics$history),
       times = list(a$diagnostics$times, b$diagnostics$times))
}

## ---- two time points, as OLD p1_fit.R ----
ye <- salehi_input(id, ends = TRUE, paths)
x <- as.matrix(ye$x); storage.mode(x) <- "double"
times <- input_times(ye)
fit <- fit2(x, times)
res$fit_status <- if (inherits(fit, "error")) paste("fit_failed:", class(fit)[[1L]]) else "fit_ok"
old_status <- readRDS(file.path(old_fit_dir, "status.rds"))
res$old_status <- old_status$status
if (!inherits(fit, "error")) {
  tmp <- file.path(tempdir(), "minobs_10")
  res$export_status <- export10(fit, times, tmp)
  res$convergence <- fit$diagnostics$convergence
  if (file.exists(file.path(old_fit_dir, "karst_fit.rds"))) res$vs_old_fit <- cmp_fit(fit, readRDS(file.path(old_fit_dir, "karst_fit.rds")))
  if (identical(res$export_status, "ok") && file.exists(file.path(old_fit_dir, "fitness_K.rds"))) {
    ol <- readRDS(file.path(old_fit_dir, "minobs_10", "landscape.Rds")); nl <- readRDS(file.path(tmp, "landscape.Rds"))
    res$landscape_same_k <- identical(as.character(ol$k), as.character(nl$k))
    res$landscape_max_diff <- if (res$landscape_same_k) max(abs(ol$mean - nl$mean)) else NA
    of <- readRDS(file.path(old_fit_dir, "fitness_K.rds"))
    lst <- align_list(x); E <- lst$E
    K <- align_karst_landscape(fit, tmp, E, correct_efflux = TRUE)
    res$E_identical <- identical(E, of$E)
    res$K_max_diff <- max(abs(K$mean - of$mean))
    x1 <- canon_counts(x[, ncol(x)], rownames(x))
    po <- x1[as.character(nl$k)]; po[is.na(po)] <- 0
    N_const <- sum(po * nl$mean) / sum(po)
    res$N_const_diff <- abs(N_const - of$N_const)
    # S(s) on the stored vectors: ends exact, interior points between N and K
    s_vec <- function(s) if (s == 0) rep(of$N_const, length(of$E)) else if (s == 1) of$mean else of$N_const + s * (of$mean - of$N_const)
    res$S_ends_exact <- identical(s_vec(0), rep(of$N_const, length(of$E))) && identical(s_vec(1), of$mean)
    res$S_interior_between <- all(vapply(c(0.10, 0.25, 0.50), function(s) {
      v <- s_vec(s); lo <- pmin(of$mean, of$N_const); hi <- pmax(of$mean, of$N_const)
      all(v >= lo - 1e-15 & v <= hi + 1e-15) }, logical(1)))
    # ABM: seed 1 of K and N against the OLD forecast files
    for (m in c("K", "N")) {
      oldf <- file.path(old_results, "p1", "forecasts", paste0(m, "_F1"), id, "seed_01.rds")
      if (!file.exists(oldf)) next
      o <- readRDS(oldf)
      mean <- if (m == "K") of$mean else rep(of$N_const, length(of$E))
      fc <- align_abm_forecast(of$E, mean, of$x0, seq(0, max(o$days), by = 1), p = 5e-5, pop_size = 1e5, delta_t = 0.1,
                               max_pop = 1e7, culling = 0.01, record_interval = 10, seed = 1L)
      new <- fc$freq[match(o$days, fc$time)]
      d <- mapply(function(a, b) { k <- union(names(a), names(b)); va <- a[k]; vb <- b[k]; va[is.na(va)] <- 0; vb[is.na(vb)] <- 0
        max(abs(va - vb)) }, new, o$freq)
      res[[paste0("abm_", m, "_max_diff")]] <- max(d)
    }
  }
  ## ---- the three series on the two time points ----
  if (task$role == "propagable") {
    sr <- lapply(c(pairwise = "pairwise", state_space = "state_space"), function(s) cmp_fit(fit2(x, times, s), fit))
    res$two_point_series_vs_anchored <- sr
  }
}

## ---- all time points: the three series reach their branches ----
if (task$role == "propagable") {
  ya <- salehi_input(id, ends = FALSE, paths)
  xa <- as.matrix(ya$x); storage.mode(xa) <- "double"; ta <- input_times(ya)
  res$multi <- lapply(c(anchored = "anchored", pairwise = "pairwise", state_space = "state_space"), function(s) {
    f <- fit2(xa, ta, s)
    if (inherits(f, "error")) return(list(status = paste("fit_failed:", class(f)[[1L]]), message = conditionMessage(f)))
    d <- f$diagnostics
    list(status = "fit_ok", requested = s, effective = if (is.null(d$series)) (if (ncol(xa) - NROW(d$dropped_samples) > 2) "anchored" else "two_point") else d$series,
         n_input = ncol(xa), times_input = ta, times_fitted = d$times, dropped = d$dropped_samples,
         intermediate_weight = d$intermediate_weight, drift = d$drift, convergence = d$convergence,
         stage = d$optimisation$stage, export = export10(f, ta, file.path(tempdir(), paste0("multi_", s))))
  })
}
save_rds_atomic(res, out_file)
str(res, max.level = 2)
