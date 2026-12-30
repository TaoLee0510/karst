# L1: read the frozen Salehi scripts in their original working directory.
# Route all result writes to this review round. The optional fourth argument
# is a scratch root for timing and verification.
# Rscript wp5_rate/41_salehi_low_task.R STAGE LABEL INDEX [PILOT_RESULTS_ROOT]
args <- commandArgs(trailingOnly = TRUE)
stopifnot(length(args) %in% c(3L, 4L))
stage <- args[[1L]]
label <- args[[2L]]
index <- as.integer(args[[3L]])
stopifnot(stage %in% c("fit", "score", "noise", "collect"), label %in% c("x1_2", "x1_4"), !is.na(index))
home <- Sys.getenv("ROUND_HOME")
rc <- Sys.getenv("RC_HOME")
root <- if (length(args) == 4L) args[[4L]] else file.path(home, "work", "salehi_rate_grid")
dir.create(root, recursive = TRUE, showWarnings = FALSE)
root <- normalizePath(root, mustWork = TRUE)
stopifnot(startsWith(paste0(root, "/"), paste0(normalizePath(home, mustWork = TRUE), "/")))
out <- file.path(root, label)
tasks <- file.path(home, "tasks", "salehi_rate_low", label)
stopifnot(file.exists(file.path(tasks, "tasks_salehi.tsv")))
dir.create(out, recursive = TRUE, showWarnings = FALSE)
Sys.setenv(BENCH_RESULTS = out, BENCH_TASKS = tasks, PAPER_DATA = file.path(rc, "data", "paper"),
           PAPER_REF = file.path(rc, "data", "reference", "paper"), SCORE_METHODS = "", ALIGN = "")
setwd(file.path(rc, "Code", "paper"))
rscript <- file.path(R.home("bin"), "Rscript")
run <- function(script, ...) {
  status <- system2(rscript, shQuote(c(rc_child_options, file.path("scripts", script), ...)),
                    env = rc_child_env(c(file.path("scripts", script), ...)))
  if (status != 0L) stop(script, " exited with status ", status)
}
switch(stage,
       fit = run("run_task.R", file.path(tasks, "tasks_salehi.tsv"), index),
       score = run("score_salehi.R", "--index", index),
       noise = run("fig2d_noise.R", "--stage=chunk", paste0("--index=", index)),
       collect = {
         run("check_ksets.R", "salehi")
         run("collect_salehi.R")
         run("analyse_salehi.R")
         run("fig2d_noise.R", "--stage=analyse")
         if (length(args) == 3L) {
           target <- file.path(home, "scores", "wp5", "salehi_rate_grid", label)
           dir.create(target, recursive = TRUE, showWarnings = FALSE)
           if (!all(file.copy(file.path(out, c("tables", "analysis")), target, recursive = TRUE, overwrite = TRUE))) {
             stop("could not collect Salehi low-rate analysis tables into ", target)
           }
         }
       })
