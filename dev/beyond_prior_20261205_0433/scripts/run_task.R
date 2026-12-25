# One task of step 1.  Rscript scripts/run_task.R <row> <task table>
#   <row>         row number (column `row`; on the HPC SLURM_ARRAY_TASK_ID)
#   <task table>  results/step1/tasks_<array>_b<batch>.tsv, relative to the study folder or absolute
# Environment: BP_LIB (library with karst), BRC (benchmark_rc), BP_DRV (driver study, read only), BP_OUT (where
# results/step1/fits is written; default the study folder), BP_BUILD_HASH (required), BP_RUN_CONTEXT. See R/bp_task.R.
# Exit 0: done, or the output exists with the same input hash and key. Any other exit: failed.
script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
study <- normalizePath(file.path(dirname(script), ".."))
args <- commandArgs(TRUE)
if (length(args) < 2L) stop("usage: run_task.R <row> <task table>", call. = FALSE)
row <- as.integer(args[[1L]])
if (is.na(row)) stop("The row must be a whole number: ", args[[1L]], call. = FALSE)
table_file <- if (file.exists(args[[2L]])) normalizePath(args[[2L]]) else file.path(study, args[[2L]])
out_root <- Sys.getenv("BP_OUT", unset = study)
Sys.setenv(BP_STUDY = study)
source(file.path(study, "R", "bp_common.R"))
source(file.path(study, "R", "bp_task.R"))
bp_task_run(row, table_file, study, out_root)
