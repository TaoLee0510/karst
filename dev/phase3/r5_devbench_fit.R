#!/usr/bin/env Rscript
# R5 fits of the development benchmark (dev split), layout of dev/phase1/devbench_fit.R.
#   Rscript dev/phase3/r5_devbench_fit.R TASK_FILE ID
source(file.path(Sys.getenv("DEV_REPO", getwd()), "dev", "R", "common.R"))
source(file.path(dev_repo, "dev", "R", "eset.R"))
source(file.path(dev_repo, "dev", "R", "devbench.R"))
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
  path <- dev_devbench_output(task)
  if (file.exists(path)) next
  dev_save_rds(dev_devbench_fit(task), path)
}
