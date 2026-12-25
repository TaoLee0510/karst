#!/usr/bin/env Rscript
# R8(a): one dataset (or a range "a-b") of one round.
#   Rscript dev/phase3/r8a_run.R TASK_FILE ID ROUND [N_REP]
# Task columns: kind, dataset_id. Library: DEV_LIBDIR (karst_base).
# Output: DEV_RESULTS/phase3/r8a/round<ROUND>/<kind>/<dataset_id>.rds
source(file.path(Sys.getenv("DEV_REPO", getwd()), "dev", "R", "common.R"))
for (f in c("eset.R", "devbench.R", "adapters.R")) source(file.path(dev_repo, "dev", "R", f))
args <- commandArgs(TRUE)
tasks <- utils::read.delim(args[[1L]], stringsAsFactors = FALSE)
ids <- if (grepl("-", args[[2L]], fixed = TRUE)) {
  r <- as.integer(strsplit(args[[2L]], "-", fixed = TRUE)[[1L]]); seq(r[[1L]], r[[2L]])
} else as.integer(args[[2L]])
round <- as.integer(args[[3L]])
n_rep <- if (length(args) >= 4L) as.integer(args[[4L]]) else 50L
library_dir <- Sys.getenv("DEV_LIBDIR", file.path(dev_results, "lib", "karst_base"))
.libPaths(c(library_dir, .libPaths()))
loadNamespace("karst")
source(file.path(dev_repo, "dev", "R", "r8a.R"))
for (i in ids[ids <= nrow(tasks)]) {
  task <- tasks[i, , drop = FALSE]
  path <- file.path(dev_results, "phase3", "r8a", paste0("round", round), task$kind, paste0(task$dataset_id, ".rds"))
  if (file.exists(path)) next
  r1 <- file.path(dev_results, "phase3", "r8a", "round1", task$kind, paste0(task$dataset_id, ".rds"))
  started <- proc.time()[["elapsed"]]
  result <- tryCatch(r8a_one(task$kind, task$dataset_id, round, n_rep, r1),
                     error = function(e) list(kind = task$kind, dataset_id = task$dataset_id, round = round,
                                              status = "failed", detail = conditionMessage(e)))
  result$seconds <- proc.time()[["elapsed"]] - started
  dev_save_rds(result, path)
}
