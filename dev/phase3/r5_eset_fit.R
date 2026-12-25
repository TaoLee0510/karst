#!/usr/bin/env Rscript
# R5 fits of the e sets (dev/phase3/r5_spec.md), in the layout of dev/phase1/eset_fit.R
# so that dev/phase1/eval_r1.R reads them. Task columns as eset tasks; the
# passages come from the phase-0 replay; drift_variance holds R1's F (c 1.777)
# for criterion 4's cells only.
#   Rscript dev/phase3/r5_eset_fit.R TASK_FILE ID
source(file.path(Sys.getenv("DEV_REPO", getwd()), "dev", "R", "common.R"))
source(file.path(dev_repo, "dev", "R", "eset.R"))
source(file.path(dev_repo, "dev", "phase3", "r5_helpers.R"))
args <- commandArgs(TRUE)
tasks <- utils::read.delim(args[[1L]], stringsAsFactors = FALSE)
ids <- if (grepl("-", args[[2L]], fixed = TRUE)) {
  r <- as.integer(strsplit(args[[2L]], "-", fixed = TRUE)[[1L]]); seq(r[[1L]], r[[2L]])
} else as.integer(args[[2L]])
library_dir <- Sys.getenv("DEV_LIBDIR", "")
if (!nzchar(library_dir)) library_dir <- file.path(dev_results, "lib", tasks$lib[[ids[[1L]]]])
.libPaths(c(library_dir, .libPaths()))
loadNamespace("karst")
for (id in ids[ids <= nrow(tasks)]) {
  task <- tasks[id, , drop = FALSE]
  if (basename(library_dir) != task$lib) stop("Task ", id, " needs library ", task$lib)
  path <- dev_eset_output(task)
  if (file.exists(path)) next
  result <- dev_eset_fit(task)
  dataset <- readRDS(file.path(dev_set_inputs(task$set), "datasets", paste0(task$dataset_id, ".rds")))
  result$drift_variance <- tryCatch(dev_drift_variance(dev_eset_passages(task$set, dataset)$after, 1.777),
                                    error = function(e) NA_real_)
  dev_save_rds(result, path)
}
