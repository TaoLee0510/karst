# One task of step 3.  Rscript scripts/s3_run_task.R <row> <task table>
#   <task table>  results/step3/dev/tasks_<array>_b1.tsv, relative to the study folder or absolute
# Environment: BP_LIB (lib_s3), BRC, BP_DRV, BP_OUT (where fits/ is written; default results/step3/dev), BP_BUILD_HASH (required), BP_RUN_CONTEXT.
script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
study <- normalizePath(file.path(dirname(script), ".."))
args <- commandArgs(TRUE)
if (length(args) < 2L) stop("usage: s3_run_task.R <row> <task table>", call. = FALSE)
row <- as.integer(args[[1L]])
if (is.na(row)) stop("The row must be a whole number: ", args[[1L]], call. = FALSE)
table_file <- if (file.exists(args[[2L]])) normalizePath(args[[2L]]) else file.path(study, args[[2L]])
out_root <- Sys.getenv("BP_OUT", unset = file.path(study, "results", "step3", "dev"))
Sys.setenv(BP_STUDY = study)
source(file.path(study, "R", "bp_common.R")); source(file.path(study, "R", "bp_task.R")); source(file.path(study, "R", "s3_task.R"))
s3_task_run(row, table_file, study, out_root)
