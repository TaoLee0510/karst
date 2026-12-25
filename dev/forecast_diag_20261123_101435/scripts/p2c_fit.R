# Step 10.6 (RED): one KARST fit of one P2 dataset, blind: reads only
# <P2_BASE>/fit_inputs/<alias>.rds (id, counts, interval, beta), checks beta
# against the frozen configuration, fits with OLD p2_fit_counts()
# (karst_sparse_joint_balance: birth_rate 1, min_cn 1, max_cn 8, balance).
#   Rscript scripts/p2c_fit.R TASK_FILE ID        (task column: alias)
# Output RUN_RESULTS/<P2_BASE>/fits/<alias>.rds, fit_status/<alias>.rds
source(file.path(Sys.getenv("RUN_CODE", getwd()), "scripts", "common.R"))
source(file.path(run_code, "scripts", "p2c_common.R"))
source(file.path(run_code, "scripts", "p2_lib.R"))
base <- file.path(run_results, Sys.getenv("P2_BASE", "p2_confirm"))
cfg <- p2c_read_config()
task <- task_row(commandArgs(TRUE)[[1]], commandArgs(TRUE)[[2]])
status_file <- file.path(base, "fit_status", paste0(task$alias, ".rds"))
if (file.exists(status_file)) quit(save = "no")
inp <- readRDS(file.path(base, "fit_inputs", paste0(task$alias, ".rds")))
stopifnot(identical(sort(names(inp)), sort(c("id", "counts", "interval", "beta"))), identical(inp$id, task$alias))
if (!identical(inp$beta, cfg$beta)) stop("fit input beta ", inp$beta, " differs from the frozen ", cfg$beta)
counts <- inp$counts; interval <- inp$interval; beta <- inp$beta
rm(inp)
t0 <- proc.time()[["elapsed"]]
fit <- tryCatch(p2_fit_counts(counts, interval, beta), error = function(e) e)
seconds <- proc.time()[["elapsed"]] - t0
ok <- !inherits(fit, "error")
if (ok) { stopifnot(identical(fit$data$beta, 5e-5)); run_save_rds(fit, file.path(base, "fits", paste0(task$alias, ".rds"))) }
run_save_rds(list(alias = task$alias, status = if (ok) "ok" else "fit_failed",
                  condition_class = if (ok) NA else class(fit)[[1L]], message = if (ok) NA else conditionMessage(fit),
                  seconds = seconds, peak_mb = peak_rss_mb(), host = Sys.info()[["nodename"]], job = Sys.getenv("SLURM_JOB_ID"),
                  fit_beta = if (ok) fit$data$beta else NA, n_major = if (ok) fit$diagnostics$n_major else NA,
                  n_states = if (ok) fit$diagnostics$n_states else NA, dropped = if (ok) length(fit$dropped) else NA,
                  convergence = if (ok) fit$diagnostics$convergence else NA,
                  optimisation = if (ok) fit$diagnostics$optimisation[c("stage", "status")] else NULL), status_file)
cat(task$alias, if (ok) "ok" else conditionMessage(fit), round(seconds, 1), "s\n")
