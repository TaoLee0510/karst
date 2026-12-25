#!/usr/bin/env Rscript
# One input x design of the ALFA-K paper's ABM (or a range "a-b"); see
# dev/R/paper_abm.R.
#   Rscript dev/phase1/paper_abm_fit.R TASK_FILE ID
# The karst library is DEV_LIBDIR (HPC) or dev/results/lib/<lib column>.
# Output: DEV_RESULTS/phase1/paper_abm/<method>/<source>/<dataset>__<design>.rds,
# a data frame with one row per minobs.
source(file.path(Sys.getenv("DEV_REPO", getwd()), "dev", "R", "common.R"))
source(file.path(dev_repo, "dev", "R", "eset.R"))      # dev_drift_variance() for `extra`
source(file.path(dev_repo, "dev", "R", "paper_abm.R"))
args <- commandArgs(TRUE)
tasks <- utils::read.delim(args[[1L]], stringsAsFactors = FALSE, colClasses = c(minobs = "character"))
ids <- if (grepl("-", args[[2L]], fixed = TRUE)) {
  r <- as.integer(strsplit(args[[2L]], "-", fixed = TRUE)[[1L]]); seq(r[[1L]], r[[2L]])
} else as.integer(args[[2L]])
library_dir <- Sys.getenv("DEV_LIBDIR", "")
if (!nzchar(library_dir)) library_dir <- file.path(dev_results, "lib", tasks$lib[[ids[[1L]]]])
if (!dir.exists(file.path(library_dir, "karst"))) stop("No karst in ", library_dir)
.libPaths(c(library_dir, .libPaths()))
loadNamespace("karst")
dev_paper_source()
for (id in ids[ids <= nrow(tasks)]) {
  task <- tasks[id, , drop = FALSE]
  if (basename(library_dir) != task$lib) stop("Task ", id, " needs library ", task$lib, ", loaded ", library_dir)
  path <- dev_paper_output(task)
  if (file.exists(path)) next
  dev_save_rds(dev_paper_fit(task), path)
}
