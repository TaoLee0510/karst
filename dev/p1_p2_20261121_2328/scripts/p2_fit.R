# P2: one full KARST fit of one simulated dataset (own benchmark settings,
# karst_sparse_joint_balance). Only counts, interval and beta are read from
# the input file; its truth is not touched.
#   Rscript scripts/p2_fit.R TASK_FILE ID     (columns: dataset_id, split, input_file)
# Output RUN_RESULTS/p2/<split>/fits/<dataset_id>.rds, .../fit_status/<dataset_id>.rds
source(file.path(Sys.getenv("RUN_CODE", getwd()), "scripts", "common.R"))
source(file.path(run_code, "scripts", "p2_lib.R"))
args <- commandArgs(TRUE)
task <- task_row(args[[1]], args[[2]])
base <- file.path(run_results, "p2", task$split)
status_file <- file.path(base, "fit_status", paste0(task$dataset_id, ".rds"))
if (file.exists(status_file)) quit(save = "no")
inp <- readRDS(if (startsWith(task$input_file, "/")) task$input_file else file.path(run_code, task$input_file))
stopifnot(identical(inp$dataset_id, task$dataset_id))
counts <- inp$counts; interval <- inp$interval; beta <- inp$beta
rm(inp)
t0 <- proc.time()[["elapsed"]]
fit <- tryCatch(p2_fit_counts(counts, interval, beta), error = function(e) e)
seconds <- proc.time()[["elapsed"]] - t0
ok <- !inherits(fit, "error")
if (ok) save_rds_atomic(fit, file.path(base, "fits", paste0(task$dataset_id, ".rds")))
save_rds_atomic(list(dataset_id = task$dataset_id, status = if (ok) "ok" else "fit_failed",
                     condition_class = if (ok) NA else class(fit)[[1L]], message = if (ok) NA else conditionMessage(fit),
                     seconds = seconds, peak_mb = peak_rss_mb(), host = Sys.info()[["nodename"]],
                     n_major = if (ok) fit$diagnostics$n_major else NA, n_states = if (ok) fit$diagnostics$n_states else NA,
                     dropped = if (ok) length(fit$dropped) else NA, convergence = if (ok) fit$diagnostics$convergence else NA),
                status_file)
cat(task$dataset_id, if (ok) "ok" else conditionMessage(fit), round(seconds, 1), "s\n")
