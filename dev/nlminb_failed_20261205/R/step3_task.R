# One step 3 task (PLAN.md) on row SLURM_ARRAY_TASK_ID (or NF_ROW) of
# step3_manifest.tsv: a fit reported after "nlminb failed".
#   (a) cause: nlminb of the chosen candidate rerun from the same start, the
#       error message and the last point evaluated kept;
#   (b) the scales re-optimised from the stored mode (inner start fixed there);
#       usable if the end is stationary (inner gradient <= 1e-6) and healthy
#       (smallest inner eigenvalue >= 2e-3);
#   (c) relative fitness: reported, (b) and (d), against truth where it exists;
#   (d) karst's own scale optimiser with option karst.convergence_restarts.
# Writes step3/<id>.rds. Nothing in karst is changed; internals are read only.
lib <- Sys.getenv("NF_LIB", "")
if (nzchar(lib)) .libPaths(c(lib, .libPaths()))
suppressPackageStartupMessages(library(karst))
if (as.character(utils::packageVersion("karst")) != "1.1.4") stop("karst 1.1.4 (50e5889) expected")
ns <- asNamespace("karst")
manifest <- utils::read.delim(Sys.getenv("NF_STEP3_MANIFEST", "step3_manifest.tsv"), stringsAsFactors = FALSE)
row <- manifest[as.integer(Sys.getenv("NF_ROW", Sys.getenv("SLURM_ARRAY_TASK_ID"))), ]
out_dir <- Sys.getenv("NF_STEP3_OUT", "step3")
out <- file.path(out_dir, paste0(row$id, ".rds"))
if (file.exists(out)) { cat("exists:", out, "\n"); quit(save = "no") }
started <- Sys.time()
eigen_ok <- 2e-3
grad_ok <- 1e-6

# Truth, as in benchmark_rc (own: landscape.R; paper: R/abm.R).
grf <- function(labels, centroids, wavelength) {
  k <- do.call(rbind, lapply(strsplit(labels, ".", fixed = TRUE), as.numeric))
  squared <- outer(rowSums(k^2), rowSums(centroids^2), "+") - 2 * k %*% t(centroids)
  rowSums(sin(sqrt(pmax(squared, 0)) / wavelength)) / (pi * sqrt(nrow(centroids)))
}
truth_of <- function(labels) {
  if (row$truth_kind == "own") {
    t <- readRDS(row$truth_path)$truth
    return(log1p(pmax(grf(labels, t$centroids, t$wavelength), 0) * t$abm_delta_t) / t$abm_delta_t)
  }
  if (row$truth_kind %in% c("abm", "misseg")) return(grf(labels, readRDS(row$truth_path)$true_landscape, row$wavelength))
  NULL
}
metrics <- function(rel, truth, set) {
  if (is.null(rel) || sum(set) < 3) return(c(n = sum(set), spearman = NA, rmse = NA))
  c(n = sum(set), spearman = suppressWarnings(stats::cor(rel[set], truth[set], method = "spearman")),
    rmse = sqrt(mean((rel[set] - truth[set])^2)))
}

result <- tryCatch({
  fit <- readRDS(row$fit_path)
  opt_record <- fit$diagnostics$optimisation
  if (!identical(opt_record$stage, "none")) stop("the fit is not marked nlminb failed")
  problem <- ns$sparse_joint_problem(fit$data, fit$settings)
  inner <- fit$settings$inner_control
  control <- list(eval.max = 200, iter.max = 100)  # fit_sparse_joint()'s default
  lower <- if (is.null(problem$scale_bounds)) log(1e-4) else problem$scale_bounds$lower
  upper <- if (is.null(problem$scale_bounds)) log(0.5) else problem$scale_bounds$upper
  make <- function(parameters) TMB::MakeADFun(problem$tmb_data, parameters, map = problem$map,
                                              random = problem$random, DLL = "karst", silent = TRUE,
                                              inner.control = inner)
  # Reported fit: its stored mode, as the rebuild gives it.
  rb <- ns$sparse_joint_rebuild(fit)
  env0 <- rb$objective$env
  latent_names <- names(env0$par)[env0$random]
  g_index <- which(latent_names == "g")
  labels <- problem$domain$labels
  n_major <- problem$domain$n_major
  self <- 2 * exp(problem$kernel$log_self) - 1
  weight <- ifelse(seq_along(labels) <= n_major, rowSums(problem$domain$y), 0)
  weight <- weight / sum(weight)
  relative <- function(g) { f <- self * exp(g); f - sum(weight * f) }
  u0 <- unname(env0$par[env0$random])
  rel_reported <- relative(u0[g_index])

  # (a) Cause.
  obj_a <- make(problem$parameters)
  trace <- new.env()
  trace$n_fn <- 0L; trace$n_gr <- 0L; trace$values <- numeric(0)
  fn <- function(p) { trace$n_fn <- trace$n_fn + 1L; trace$fn_par <- p; v <- obj_a$fn(p)
    trace$values <- c(trace$values, v); v }
  gr <- function(p) { trace$n_gr <- trace$n_gr + 1L; trace$gr_par <- p; g <- obj_a$gr(p); trace$gr <- g; g }
  t_a <- Sys.time()
  run_a <- tryCatch(suppressWarnings(stats::nlminb(obj_a$par, fn, gr, lower = lower, upper = upper,
                                                   control = control)),
                    error = function(e) e)
  cause <- list(reproduced = inherits(run_a, "error"),
                error = if (inherits(run_a, "error")) conditionMessage(run_a) else NA_character_,
                nlminb = if (inherits(run_a, "error")) NULL else run_a[c("par", "objective", "convergence", "message")],
                n_fn = trace$n_fn, n_gr = trace$n_gr, start = unname(obj_a$par),
                last_fn_par = unname(trace$fn_par), last_gr_par = unname(trace$gr_par),
                last_gr = unname(trace$gr), values = trace$values,
                seconds = as.numeric(difftime(Sys.time(), t_a, units = "secs")))

  # (b) Scales re-optimised from the stored mode.
  t_b <- Sys.time()
  parameters <- problem$parameters
  stored <- intersect(names(parameters), names(fit$posterior))
  parameters[stored] <- fit$posterior[stored]
  obj_b <- make(parameters)
  ns$sparse_joint_fix_inner_start(obj_b$env, u0)
  start_value_b <- obj_b$fn(obj_b$par)
  run_b <- tryCatch(suppressWarnings(stats::nlminb(obj_b$par, obj_b$fn, obj_b$gr, lower = lower, upper = upper)),
                    error = function(e) e)
  rescale <- if (inherits(run_b, "error")) list(error = conditionMessage(run_b)) else {
    value_b <- obj_b$fn(run_b$par)
    par_b <- obj_b$env$last.par
    u_b <- unname(par_b[obj_b$env$random])
    grad_b <- max(abs(as.numeric(obj_b$env$f(par_b, order = 1L))[obj_b$env$random]))
    eig_b <- suppressWarnings(tryCatch(ns$sparse_joint_inner_min_eigen(obj_b$env, par_b), error = function(e) NA_real_))
    list(start_value = start_value_b, value = value_b, par = unname(run_b$par), message = run_b$message,
         convergence = run_b$convergence, grad_end = grad_b, min_eigen_end = eig_b,
         usable = is.finite(grad_b) && grad_b <= grad_ok && is.finite(eig_b) && eig_b >= eigen_ok,
         scale_gradient = tryCatch(max(abs(obj_b$gr(run_b$par))), error = function(e) NA_real_),
         dist_from_stored = max(abs(u_b - u0)), u = u_b)
  }
  rescale$seconds <- as.numeric(difftime(Sys.time(), t_b, units = "secs"))
  rel_rescaled <- if (!is.null(rescale$u)) relative(rescale$u[g_index]) else NULL

  # (d) karst's optimiser with its internal restarts.
  t_d <- Sys.time()
  obj_d <- make(problem$parameters)
  old <- options(karst.convergence_restarts = TRUE)
  run_d <- tryCatch(ns$sparse_joint_optimise_scales(obj_d, control, lower = lower, upper = upper),
                    error = function(e) e)
  options(old)
  restart <- if (inherits(run_d, "error")) list(error = conditionMessage(run_d)) else {
    solver <- tryCatch(ns$sparse_joint_posterior(obj_d, problem$tmb_data, problem$parameters, problem$map,
                                                 problem$random, run_d$par, inner),
                       error = function(e) e)
    g_d <- if (inherits(solver, "error")) NULL else solver$mode[solver$names == "g"]
    list(status = run_d$check$status, stage = run_d$check$stage, reasons = run_d$check$reasons,
         objective = run_d$objective, par = unname(run_d$par), min_eigen = run_d$check$min_eigen,
         posterior_error = if (inherits(solver, "error")) conditionMessage(solver) else NA_character_, g = g_d)
  }
  restart$seconds <- as.numeric(difftime(Sys.time(), t_d, units = "secs"))
  rel_restart <- if (!is.null(restart$g)) relative(restart$g) else NULL

  # (c) Effect and truth.
  major <- seq_along(labels) <= n_major
  change <- function(rel) if (is.null(rel)) c(major = NA, all = NA) else
    c(major = max(abs(rel - rel_reported)[major]), all = max(abs(rel - rel_reported)))
  truth_raw <- truth_of(labels)
  truth <- NULL
  if (!is.null(truth_raw)) {
    truth_rel <- truth_raw - sum(weight * truth_raw)
    sets <- list(majors = major, nonmajor = !major, all = rep(TRUE, length(labels)))
    truth <- do.call(rbind, lapply(names(sets), function(s) {
      a <- metrics(rel_reported, truth_rel, sets[[s]])
      b <- metrics(rel_rescaled, truth_rel, sets[[s]])
      d <- metrics(rel_restart, truth_rel, sets[[s]])
      data.frame(id = row$id, set = s, n = a[["n"]], spearman_reported = a[["spearman"]],
                 spearman_rescaled = b[["spearman"]], spearman_restart = d[["spearman"]],
                 rmse_reported = a[["rmse"]], rmse_rescaled = b[["rmse"]], rmse_restart = d[["rmse"]])
    }))
  }
  list(id = row$id, kind = row$kind, reported = list(objective = fit$diagnostics$objective,
                                                     log_scale = fit$posterior$log_scale,
                                                     reasons = opt_record$reasons, history = fit$diagnostics$history,
                                                     history_profile = fit$diagnostics$history_profile),
       n_states = length(labels), n_major = n_major,
       cause = cause, rescale = rescale[setdiff(names(rescale), "u")], restart = restart[setdiff(names(restart), "g")],
       change_rescaled = change(rel_rescaled), change_restart = change(rel_restart), truth = truth,
       rel = list(reported = rel_reported, rescaled = rel_rescaled, restart = rel_restart), labels = labels)
}, error = function(e) list(id = row$id, kind = row$kind, error = conditionMessage(e)))
result$row <- row
result$seconds_total <- as.numeric(difftime(Sys.time(), started, units = "secs"))
result$karst <- list(version = as.character(utils::packageVersion("karst")), path = find.package("karst"))
result$node <- Sys.info()[["nodename"]]
result$written <- format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z")
dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)
saveRDS(result, paste0(out, ".tmp"))
invisible(file.rename(paste0(out, ".tmp"), out))
cat(row$id, if (is.null(result$error)) "ok" else paste("ERROR", result$error),
    sprintf("%.0f s\n", result$seconds_total))
