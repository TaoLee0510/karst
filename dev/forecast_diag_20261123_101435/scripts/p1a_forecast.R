# Step 04.5 (RED): one ABM forecast of the alfak panel (origin x method x seed).
#   Rscript scripts/p1a_forecast.R TASK_FILE ID      (task columns: traj_id, method, seed)
# method K (fitness_K mean on E), N (its N_const on all of E), ALFAK (fitness_ALFAK
# mean on E). All from C's observed composition (the rebuilt input), the same
# ordered E, align_abm_forecast(), p 5e-5, pop 1e5, max 1e7, step 0.1 day,
# culling 0.01, record interval 10, days 0, 1, ..., last future target day.
# Never reads a target's counts.
# Output RUN_RESULTS/p1_alfak/forecasts/<method>/<traj_id>/seed_<s>.rds
source(file.path(Sys.getenv("RUN_CODE", getwd()), "scripts", "common.R"))
load_paper_helpers()
args <- commandArgs(TRUE)
task <- task_row(args[[1]], args[[2]])
id <- task$traj_id; method <- task$method; seed <- as.integer(task$seed)
out_file <- file.path(run_results, "p1_alfak", "forecasts", method, id, sprintf("seed_%02d.rds", seed))
if (file.exists(out_file)) quit(save = "no")
done <- function(status, ...) {
  run_save_rds(c(list(task = task, status = status, host = Sys.info()[["nodename"]], peak_mb = peak_rss_mb()), list(...)), out_file)
  cat(id, method, seed, status, "\n"); quit(save = "no")
}
inp <- readRDS(file.path(run_results, "p1_alfak", "inputs", paste0(id, ".rds")))
days <- inp$future_days
fz_file <- file.path(run_results, "p1_alfak", "fits", id, if (method == "ALFAK") "fitness_ALFAK.rds" else "fitness_K.rds")
st_file <- file.path(run_results, "p1_alfak", "fits", id, if (method == "ALFAK") "status_ALFAK.rds" else "status_K.rds")
st <- if (file.exists(st_file)) readRDS(st_file) else NULL
if (is.null(st) || !identical(st$status, "ok")) done("no_fitness", fit_status = if (is.null(st)) "missing" else st$status)
fz <- readRDS(fz_file)
stopifnot(identical(fz$E, inp$E))
E <- fz$E
x1 <- canon_counts(inp$x[, ncol(inp$x)], rownames(inp$x))
x0 <- x1 / sum(x1)
mean <- switch(method, K = fz$mean, ALFAK = fz$mean, N = rep(fz$N_const, length(E)))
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
     mean_hash = obj_hash(signif(mean, 15)), x0_hash = counts_hash(x1), E_hash = obj_hash(E))
