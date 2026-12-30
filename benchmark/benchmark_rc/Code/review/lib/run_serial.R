# Run rows of a fit task table one after another in one job (timing tests):
#
#   Rscript lib/run_serial.R TASK_FILE ROWS
#
# ROWS: 0-based data rows separated by "+" (sbatch --export splits on commas). Each row runs lib/fit_task.R in a
# fresh R process (the job's ALFAK setting applies), so that one fit's memory
# does not carry into the next. Prints one line per fit with its time.
args <- commandArgs(trailingOnly = TRUE)
home <- Sys.getenv("ROUND_HOME")
tasks <- utils::read.delim(args[[1L]], stringsAsFactors = FALSE, colClasses = "character")
rows <- as.integer(strsplit(args[[2L]], "[+,]")[[1L]])
rscript <- file.path(R.home("bin"), "Rscript")
for (r in rows) {
  t <- tasks[r + 1L, ]
  started <- proc.time()[["elapsed"]]
  status <- system2(rscript, c(rc_child_options, file.path(home, "lib", "fit_task.R"), t$file, t$method, t$fit_beta,
                               shQuote(t$minobs), t$out_root),
                    env = rc_child_env(c("lib/fit_task.R", t$file, t$method, t$fit_beta, t$minobs, t$out_root)))
  cat(sprintf("ROW %d %s %s exit %d %.0f s\n", r, t$method, basename(t$file), status, proc.time()[["elapsed"]] - started))
}
