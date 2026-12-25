#!/usr/bin/env Rscript
# Task table for dev/phase1/adapter_fit.R.
#   Rscript dev/phase1/make_adapter_tasks.R NAME METHOD LIB KINDS EXTRA [FILTER]
# KINDS: comma-separated (e1..e4, dev, heldout, rmf, nk, diverse, diverse2, paper3);
# dev/heldout take the scoreboard datasets; FILTER: regex on dataset_id.
source(file.path(Sys.getenv("DEV_REPO", getwd()), "dev", "R", "common.R"))
a <- commandArgs(TRUE)
kinds <- strsplit(a[[4]], ",")[[1]]
ids <- function(kind) {
  if (kind %in% c("e1", "e2", "e3", "e4")) return(utils::read.csv(file.path(dev_set_inputs(kind), "dataset_index.csv"))$dataset_id)
  if (kind %in% c("dev", "heldout")) {
    x <- utils::read.csv(file.path(dev_inputs, "devbench", sprintf("dataset_index_%s.csv", kind)))
    return(x$dataset_id[x$scoreboard])
  }
  if (kind %in% c("rmf", "nk")) return(utils::read.csv(file.path(dev_results, "phase0", "d1", kind, "dataset_index.csv"))$dataset_id)
  utils::read.csv(file.path(dev_inputs, "cloud", kind, "dataset_index.csv"))$dataset_id
}
rows <- do.call(rbind, lapply(kinds, function(k) {
  x <- ids(k)
  if (length(a) >= 6 && nzchar(a[[6]])) x <- x[grepl(a[[6]], x)]
  data.frame(method = a[[2]], lib = a[[3]], kind = k, dataset_id = x, extra = a[[5]], stringsAsFactors = FALSE)
}))
path <- file.path(dev_repo, "dev", "phase1", "tasks", paste0(a[[1]], ".tsv"))
utils::write.table(rows, path, sep = "\t", quote = FALSE, row.names = FALSE)
cat(path, nrow(rows), "tasks\n")
