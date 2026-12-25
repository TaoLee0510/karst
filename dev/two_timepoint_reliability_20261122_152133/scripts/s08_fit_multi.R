# Step 08A: one multi-time-point KARST fit (A, every B, C) of one trajectory
# with one `series`, its minobs-10 landscape, and the K vector on its own list
# E_multi (align_list() on the time points the fit actually used).
#   Rscript scripts/s08_fit_multi.R TASK_FILE ID      (columns: traj_id, series)
# Same beta, base division rate, initial state, min_cn and export as the
# two-point fits (benchmark/paper/R/fit.R passes times as dt = diff(times)).
# anchored uses the package default intermediate = "majors".
# Output RUN_RESULTS/p1/multitime/fits/<series>/<id>/: karst_fit.rds,
#   minobs_10/, fitness_M.rds, status.rds
source(file.path(Sys.getenv("RUN_CODE", getwd()), "scripts", "common.R"))
load_paper_helpers()
args <- commandArgs(TRUE)
task <- task_row(args[[1]], args[[2]])
id <- task$traj_id; series <- task$series
out <- file.path(run_results, "p1", "multitime", "fits", series, id)
status_file <- file.path(out, "status.rds")
if (file.exists(status_file)) quit(save = "no")
dir.create(out, recursive = TRUE, showWarnings = FALSE)
done <- function(status, ...) {
  save_rds_atomic(c(list(id = id, requested_series = series, status = status, host = Sys.info()[["nodename"]],
                         job = Sys.getenv("SLURM_JOB_ID"), peak_mb = peak_rss_mb()), list(...)), status_file)
  cat(id, series, status, "\n"); quit(save = "no")
}
inp <- readRDS(file.path(run_results, "p1", "inventory", "inputs_multi.rds"))[[id]]
x <- as.matrix(inp$x); storage.mode(x) <- "double"
times <- inp$times; uids <- inp$uids
t0 <- proc.time()[["elapsed"]]
fit <- tryCatch(karst::fit_sparse_joint(x, dt = diff(times), beta = 5e-5, birth_rate = 1, initial_state = "balance",
                                        min_cn = 0, series = series), error = function(e) e)
fit_seconds <- proc.time()[["elapsed"]] - t0
if (inherits(fit, "error"))
  done("fit_failed", condition_class = class(fit)[[1L]], message = conditionMessage(fit), fit_seconds = fit_seconds,
       input_uids = uids, times_input = times)
d <- fit$diagnostics
left_out <- if (is.null(d$dropped_samples) || !NROW(d$dropped_samples)) integer(0) else as.integer(d$dropped_samples$sample)
used <- setdiff(seq_len(ncol(x)), left_out)
effective <- if (!is.null(d$series)) d$series else if (length(used) > 2L) "anchored" else "two_point"
info <- list(input_uids = uids, used_uids = uids[used], left_out_uids = uids[left_out], times_input = times,
             times_fitted = d$times, effective_series = effective, intermediate_weight = d$intermediate_weight,
             intermediate_dispersion = d$intermediate_dispersion, drift = d$drift, convergence = d$convergence,
             stage = d$optimisation$stage, history = d$history, fit_seconds = fit_seconds)
save_rds_atomic(fit, file.path(out, "karst_fit.rds"))
dir10 <- file.path(out, "minobs_10")
exp_res <- tryCatch({
  set.seed(1L)
  a <- karst::as_alfak(fit, minobs = 10, nboot = 500, n0 = 1e5, nb = 1e7, correct_efflux = TRUE, xval = FALSE,
                       first_time = times[1])
  karst::write_alfak_outputs(a, dir10)
  a$rebuild
}, error = function(e) e)
if (inherits(exp_res, "error")) do.call(done, c(list("export_failed", export_message = conditionMessage(exp_res)), info))
xu <- x[, used, drop = FALSE]
lst <- align_list(xu)
E <- lst$E
K <- align_karst_landscape(fit, dir10, E, correct_efflux = TRUE)
xC <- canon_counts(x[, ncol(x)], rownames(x))
if (!all(names(xC) %in% E)) do.call(done, c(list("start_outside_E"), info))
save_rds_atomic(list(id = id, series = series, E = E, dist = lst$dist, mean = K$mean, level = K$level,
                     level_spread = K$level_spread, check_original = K$check_original, x0 = xC / sum(xC),
                     N_const = NA_real_), file.path(out, "fitness_M.rds"))
do.call(done, c(list(if (K$check_original <= 1e-8) "ok" else "check_failed", n_E = length(E),
                     check_original = K$check_original, level_spread = K$level_spread, rebuild = exp_res), info))
