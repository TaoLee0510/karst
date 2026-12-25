#!/usr/bin/env Rscript
# Phase 2 task table: Rscript dev/phase2/make_tasks.R NAME METHOD LIB KINDS EXTRA
# dev/heldout: core scoreboard datasets (those with far nodes).
source(file.path(Sys.getenv("DEV_REPO", getwd()), "dev", "R", "common.R"))
a <- commandArgs(TRUE)
ids <- function(kind) {
  if (kind %in% c("dev", "heldout")) {
    x <- utils::read.csv(file.path(dev_inputs, "devbench", sprintf("dataset_index_%s.csv", kind)))
    return(x$dataset_id[x$scoreboard & x$role == "core"])
  }
  utils::read.csv(file.path(dev_results, "phase0", "d1", kind, "dataset_index.csv"))$dataset_id
}
rows <- do.call(rbind, lapply(strsplit(a[[4]], ",")[[1]], function(k)
  data.frame(method = a[[2]], lib = a[[3]], kind = k, dataset_id = ids(k), extra = a[[5]], stringsAsFactors = FALSE)))
path <- file.path(dev_repo, "dev", "phase2", "tasks", paste0(a[[1]], ".tsv"))
utils::write.table(rows, path, sep = "\t", quote = FALSE, row.names = FALSE)
cat(path, nrow(rows), "tasks\n")
