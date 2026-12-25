#!/usr/bin/env Rscript
# Task tables of the e-set fits (dev/R/eset.R), one file per method.
#   Rscript dev/phase1/make_tasks.R METHOD LIB BETA_MULTIPLE DRIFT [C_DRIFT] [SETS] [EXTRA]
# e.g.  make_tasks.R base_x1 karst_base 1 none
#       make_tasks.R r1_x4 karst_r1 4 record 2.1
source(file.path(Sys.getenv("DEV_REPO", getwd()), "dev", "R", "common.R"))
a <- commandArgs(TRUE)
sets <- if (length(a) >= 6 && nzchar(a[[6]])) strsplit(a[[6]], ",")[[1]] else c("e1", "e2", "e3", "e4")
rows <- do.call(rbind, lapply(sets, function(set) {
  index <- utils::read.csv(file.path(dev_set_inputs(set), "dataset_index.csv"), stringsAsFactors = FALSE)
  data.frame(method = a[[1]], lib = a[[2]], set = set, dataset_id = index$dataset_id,
             beta_multiple = as.numeric(a[[3]]), drift = a[[4]],
             c_drift = if (length(a) >= 5) as.numeric(a[[5]]) else NA_real_,
             extra = if (length(a) >= 7) a[[7]] else "", stringsAsFactors = FALSE)
}))
dir <- file.path(dev_repo, "dev", "phase1", "tasks")
dir.create(dir, recursive = TRUE, showWarnings = FALSE)
path <- file.path(dir, paste0(a[[1]], ".tsv"))
utils::write.table(rows, path, sep = "\t", quote = FALSE, row.names = FALSE, na = "NA")
cat(path, nrow(rows), "tasks\n")
