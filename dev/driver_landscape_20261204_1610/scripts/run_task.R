# One task of step 1.  Rscript scripts/run_task.R <row> <task table>
#   <row>         row number (column `row`; on the HPC SLURM_ARRAY_TASK_ID)
#   <task table>  results/step1/tasks_<fit_type>[_sens1pct].tsv, relative to the study folder or absolute
# Environment: DL_LIB (library of the fit type, or "image"), BRC (benchmark_rc), DL_OUT (where
# results/step1/fits is written; default the study folder), DL_BUILD_<fit_type>.
# Exit 0: done, or the output exists with the same input hash. Any other exit: failed.
script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
study <- normalizePath(file.path(dirname(script), ".."))
args <- commandArgs(TRUE)
if (length(args) < 2L) stop("usage: run_task.R <row> <task table>", call. = FALSE)
row <- as.integer(args[[1L]])
if (is.na(row)) stop("The row must be a whole number: ", args[[1L]], call. = FALSE)
table_file <- if (file.exists(args[[2L]])) normalizePath(args[[2L]]) else file.path(study, args[[2L]])
out_root <- Sys.getenv("DL_OUT", unset = study)
source(file.path(study, "R", "dl_task.R"))
dl_task_run(row, table_file, study, out_root)
