# WP2: run several scripts of the round one after another in one job, each in
# a fresh R process (used by run_all.sh for its single jobs).
#
#   Rscript wp2_realdata/run_steps.R STEPS_FILE
#
# STEPS_FILE: one script per line, relative to ROUND_HOME, optionally
# followed by its arguments (space separated). Stops at the first script that
# fails.
args <- commandArgs(trailingOnly = TRUE)
home <- Sys.getenv("ROUND_HOME")
f <- args[[1L]]
if (!startsWith(f, "/")) f <- file.path(home, f)
steps <- readLines(f)
steps <- steps[nzchar(trimws(steps))]
rscript <- file.path(R.home("bin"), "Rscript")
for (s in steps) {
  a <- strsplit(trimws(s), "[[:space:]]+")[[1L]]
  t <- proc.time()[["elapsed"]]
  status <- system2(rscript, c(rc_child_options, file.path(home, a[1L]), a[-1L]), env = rc_child_env(a))
  cat(sprintf("STEP %s exit %d %.0f s\n", s, status, proc.time()[["elapsed"]] - t))
  if (status != 0L) stop("step failed: ", s)
}
