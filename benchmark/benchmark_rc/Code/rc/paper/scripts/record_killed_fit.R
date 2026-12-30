# benchmark_rc: record a fit that Slurm killed for running out of memory at
# the round's top memory tier as a failed fit.
#
#   Rscript scripts/record_killed_fit.R TASK_FILE TASK_ID JOB MEM SECONDS
#
# At the top tier (RC_FINAL_MEMORY=1) R/fit.R records an out-of-memory error
# that R raises as a failed fit (fit_error_message()). A task that the kernel
# kills when it passes the job's memory (Slurm OUT_OF_MEMORY, oom_kill) ends
# before R can write anything, so its minobs folders have no run.Rds and the
# collect steps stop on a missing fit. brc_paper.sh record_killed checks in
# Slurm's accounting that the task ended OUT_OF_MEMORY at the top tier and
# runs this script, which writes the run.Rds that fit_alfak()/fit_karst() would
# have written (status "failed"), with the same task key as run_task.R (so
# its provenance names the fit). Every minobs folder of the task without
# run.Rds is recorded; folders with run.Rds are kept. Files the killed fit
# left (e.g. alfak's bootstrap_res.Rds) stay; only forecasts and scores of an
# earlier fit are removed, as run_task.R does before a refit.
# JOB is the killed Slurm task (job_task), MEM its memory, SECONDS its run time.

args <- commandArgs(TRUE)
stopifnot(length(args) == 5L)
for (f in list.files("R", full.names = TRUE)) source(f)
paths <- bench_paths()
tasks <- utils::read.delim(args[[1]], stringsAsFactors = FALSE, colClasses = c(minobs = "character"))
task <- tasks[tasks$task == as.integer(args[[2]]), ]
stopifnot(nrow(task) == 1L)
if (!is.null(task$beta_label) && !is.na(task$beta_label) && nzchar(task$beta_label))
  stop("candidate tasks (beta_label) are not handled")
if (!is.null(task$beta_multiple) && !is.na(task$beta_multiple))
  stop("tasks with a beta_multiple are not handled")
if (nzchar(Sys.getenv("ABM_CELLS"))) stop("ABM_CELLS is set: not handled")
# the fit's key, as run_task.R makes it
fit_key <- paste("paper_fit", task$source, task$dataset, task$design, task$method, "-",
                 format(task$pm, digits = 15), format(task$n0, digits = 15), format(task$nb, digits = 15), sep = "|")
rc_task_init(fit_key)
cat("Fit key:", fit_key, "\n")
minobs <- as.numeric(strsplit(task$minobs, ",", fixed = TRUE)[[1]])
outdir <- file.path(paths$results, "fits", task$source, task$dataset, task$design, task$method)
message <- sprintf("out of memory at the top memory tier (%s): Slurm killed task %s after %s s", args[[4]], args[[3]],
                   args[[5]])
for (m in minobs) {
  dir <- file.path(outdir, paste0("minobs_", m))
  if (file.exists(file.path(dir, "run.Rds"))) {
    cat("kept (run.Rds exists):", dir, "\n")
    next
  }
  unlink(file.path(dir, c("abm_preds", "forecast.Rds", "score.Rds", "score_landscape.Rds")), recursive = TRUE)
  package <- if (task$method == "alfak") find.package("alfakR") else find.package("karst")
  write_run(dir, "failed", as.numeric(args[[5]]), message,
            list(package = package, killed = list(job = args[[3]], memory = args[[4]])))
  cat("recorded as a failed fit:", dir, "\n")
}
cat("Done.\n")
