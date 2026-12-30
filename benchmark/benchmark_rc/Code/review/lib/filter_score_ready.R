# Release only score tasks whose planned run files are all present.
# Rscript lib/filter_score_ready.R COMPLETE_TASK_TABLE RELEASE_TSV
suppressPackageStartupMessages(library(data.table))
args <- commandArgs(trailingOnly = TRUE)
stopifnot(length(args) == 2L)
task <- fread(args[[1L]])
roster <- unique(task$roster)
stopifnot(length(roster) == 1L, !anyDuplicated(task$file))
fit <- fread(roster)[file %in% task$file]
beta <- vapply(fit$beta, format, character(1), scientific = TRUE)
fit[, run := file.path(out_root, set, sprintf("%s__b%s", method, beta), dataset_id, "run.Rds")]
fit[, available := file.exists(run)]
group <- fit[, .(ready = all(available)), by = file]
stopifnot(setequal(group$file, task$file), any(group$ready))
out <- task[file %in% group[ready == TRUE, file]]
fwrite(out, args[[2L]], sep = "\t")
cat(nrow(out), "datasets ready;", nrow(task) - nrow(out), "waiting for fit status\n")
