# Steps 04 and 08: one ABM forecast (trajectory x arm x method x seed).
#   Rscript scripts/s04_forecast.R TASK_FILE ID
# Task columns: traj_id, arm, method, seed.
#   arm "future": from C (the last input time point) to the future target days.
#   arm "interp": from A (the first input time point) to the days of the hidden
#                 time points B (two-point fit: interpolation given A and C).
#   arm "multi_<series>": from C to the future target days on the multi-time-point
#                 fit of that series (fitness_M.rds, its own list E).
# method: K (f_k), N (the constant f_N), S0.10 / S0.25 / S0.50 (f_N + s (f_k - f_N));
#   for multi arms only K.
# Inputs: the locked inventory object inputs_two_point.rds (counts of A and C,
# the prediction days) and the fit's fitness file: this run's p1/fits/<id>/ if
# it exists, else the OLD run's (reused_verified). Never a target's counts.
# Settings as OLD p1_forecast.R: align_abm_forecast(), p 5e-5, pop 1e5, max 1e7,
# step 0.1 day, culling 0.01, record interval 10, times 0, 1, ..., last day.
# Output RUN_RESULTS/p1/forecasts/<arm>/<method>/<traj_id>/seed_<s>.rds
source(file.path(Sys.getenv("RUN_CODE", getwd()), "scripts", "common.R"))
load_paper_helpers()
args <- commandArgs(TRUE)
task <- task_row(args[[1]], args[[2]])
id <- task$traj_id; arm <- task$arm; method <- task$method; seed <- as.integer(task$seed)
out_file <- file.path(run_results, "p1", "forecasts", arm, method, id, sprintf("seed_%02d.rds", seed))
if (file.exists(out_file)) quit(save = "no")
done <- function(status, ...) {
  save_rds_atomic(c(list(task = task, status = status, host = Sys.info()[["nodename"]], peak_mb = peak_rss_mb()),
                    list(...)), out_file)
  cat(id, arm, method, seed, status, "\n"); quit(save = "no")
}
inp <- readRDS(file.path(run_results, "p1", "inventory", "inputs_two_point.rds"))[[id]]
days <- if (arm == "interp") inp$hidden_days else inp$future_days
if (!length(days)) done("no_targets")
fz <- if (startsWith(arm, "multi_")) {
  file.path(run_results, "p1", "multitime", "fits", sub("^multi_", "", arm), id, "fitness_M.rds")
} else {
  f_new <- file.path(run_results, "p1", "fits", id, "fitness_K.rds")
  if (file.exists(f_new)) f_new else file.path(old_results, "p1", "fits", id, "fitness_K.rds")
}
if (!file.exists(fz)) done("no_fitness", fitness_file = fz)
source_fitness <- fz
fz <- readRDS(fz)
E <- fz$E
x <- inp$x
x_start <- canon_counts(x[, if (arm == "interp") 1L else ncol(x)], rownames(x))
if (!all(names(x_start) %in% E)) done("start_outside_E")
x0 <- x_start / sum(x_start)
s_of <- function(m) as.numeric(sub("^S", "", m))
mean <- switch(substr(method, 1, 1), K = fz$mean, N = rep(fz$N_const, length(E)),
               S = fz$N_const + s_of(method) * (fz$mean - fz$N_const))
if (!all(is.finite(mean))) done("nonfinite_fitness")
times <- seq(0, max(days), by = 1)
t0 <- proc.time()[["elapsed"]]
fc <- tryCatch(align_abm_forecast(E, mean, x0, times, p = 5e-5, pop_size = 1e5, delta_t = 0.1, max_pop = 1e7,
                                  culling = 0.01, record_interval = 10, seed = seed), error = function(e) e)
seconds <- proc.time()[["elapsed"]] - t0
if (inherits(fc, "error")) done("abm_error", message = conditionMessage(fc), seconds = seconds)
j <- match(days, fc$time)
freq <- fc$freq[j]
valid <- vapply(freq, function(v) length(v) > 0 && all(is.finite(v)) && all(v >= 0) && sum(v) > 0 &&
                  abs(sum(v) - 1) <= 1e-10 && all(names(v) %in% E), logical(1))
done("ok", days = days, freq = freq, valid = valid, seconds = seconds, n_E = length(E),
     fitness_file = source_fitness, mean_hash = obj_hash(signif(mean, 15)), x0_hash = counts_hash(x_start))
