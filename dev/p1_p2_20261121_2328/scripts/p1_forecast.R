# P1 step 3: one ABM forecast (instance x method x F x seed) on E.
#   Rscript scripts/p1_forecast.R TASK_FILE ID
# Task columns: instance_id, method (K | N | A), F (1 | 16), seed (1-10).
# align_abm_forecast() (alfakR's run_karyotype_abm, as predict_evo()):
# population 1e5, max 1e7, step 0.1 day, culling 0.01, record interval 10,
# p = 5e-5 * F; times 0, 1, ..., horizon (days), as the extend forecasts; the
# start is the last input time point's frequencies (all of them lie in E).
#   K: KARST on E (align_karst_landscape()); N: K's original-list fitness
#   weighted by the last input's cells on that list, one constant on E;
#   A: alfak on E (align_alfak_landscape()).
# Stored: the frequencies at each target day (main and long windows), sparse.
# Output RUN_RESULTS/p1/forecasts/<method>_F<F>/<instance>/seed_<s>.rds
source(file.path(Sys.getenv("RUN_CODE", getwd()), "scripts", "common.R"))
load_paper_helpers()
paths <- bench_paths()
args <- commandArgs(TRUE)
task <- task_row(args[[1]], args[[2]])
id <- task$instance_id; method <- task$method; Fm <- as.numeric(task$F); seed <- as.integer(task$seed)
out_file <- file.path(run_results, "p1", "forecasts", paste0(method, "_F", task$F), id, sprintf("seed_%02d.rds", seed))
if (file.exists(out_file)) quit(save = "no")
done <- function(status, ...) {
  save_rds_atomic(c(list(task = task, status = status, host = Sys.info()[["nodename"]], peak_mb = peak_rss_mb()),
                    list(...)), out_file)
  cat(id, method, Fm, seed, status, "\n"); quit(save = "no")
}
ot <- utils::read.delim(file.path(run_results, "p1", "inventory", "origins_targets.tsv"), stringsAsFactors = FALSE)
ot <- ot[ot$instance_id == id & ot$target_status == "ok" & ot$window %in% c("main", "long"), ]
days <- sort(unique(ot$horizon_days))
if (!length(days)) done("no_targets")
fz <- file.path(run_results, "p1", "fits", id, if (method == "A") "fitness_A.rds" else "fitness_K.rds")
if (!file.exists(fz)) done("no_fitness")
fz <- readRDS(fz)
E <- fz$E
yi <- salehi_input(id, ends = TRUE, paths)
x1 <- canon_counts(yi$x[, ncol(yi$x)], rownames(yi$x))
if (!all(names(x1) %in% E)) done("start_outside_E")
x0 <- x1 / sum(x1)
mean <- switch(method, K = fz$mean, A = fz$mean, N = rep(fz$N_const, length(E)))
if (!all(is.finite(mean))) done("nonfinite_fitness")
times <- seq(0, max(days), by = 1)
t0 <- proc.time()[["elapsed"]]
fc <- tryCatch(align_abm_forecast(E, mean, x0, times, p = 5e-5 * Fm, pop_size = 1e5, delta_t = 0.1, max_pop = 1e7,
                                  culling = 0.01, record_interval = 10, seed = seed), error = function(e) e)
seconds <- proc.time()[["elapsed"]] - t0
if (inherits(fc, "error")) done("abm_error", message = conditionMessage(fc), seconds = seconds)
j <- match(days, fc$time)
freq <- fc$freq[j]
valid <- vapply(freq, function(v) length(v) > 0 && all(is.finite(v)) && sum(v) > 0 &&
                  abs(sum(v) - 1) <= 1e-10 && all(names(v) %in% E), logical(1))
done("ok", days = days, freq = freq, valid = valid, seconds = seconds, n_E = length(E))
