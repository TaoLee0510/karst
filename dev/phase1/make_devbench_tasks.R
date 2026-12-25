#!/usr/bin/env Rscript
# Task table of development-benchmark fits.
#   Rscript dev/phase1/make_devbench_tasks.R METHOD LIB DRIFT [C_DRIFT] [SPLITS] [BETA_MULTIPLE] [EXTRA]
# SPLITS: dev,heldout (scoreboard datasets; with DRIFT record only those with a
# checked passage record).
source(file.path(Sys.getenv("DEV_REPO", getwd()), "dev", "R", "common.R"))
a <- commandArgs(TRUE)
splits <- if (length(a) >= 5 && nzchar(a[[5]])) strsplit(a[[5]], ",")[[1]] else "dev"
input <- file.path(dev_inputs, "devbench")
index <- do.call(rbind, lapply(splits, function(s) {
  x <- utils::read.csv(file.path(input, sprintf("dataset_index_%s.csv", s)), stringsAsFactors = FALSE)
  x[x$scoreboard, c("dataset_id", "split", "role")]
}))
if (identical(a[[3]], "record")) {
  p <- readRDS(file.path(dev_results, "phase1", "devbench_passages.rds"))
  index <- index[index$dataset_id %in% p$dataset_id[p$check], ]
}
rows <- data.frame(method = a[[1]], lib = a[[2]], dataset_id = index$dataset_id, split = index$split,
                   role = index$role, drift = a[[3]], c_drift = if (length(a) >= 4) as.numeric(a[[4]]) else NA_real_,
                   beta_multiple = if (length(a) >= 6) as.numeric(a[[6]]) else 1,
                   extra = if (length(a) >= 7) a[[7]] else "", stringsAsFactors = FALSE)
dir <- file.path(dev_repo, "dev", "phase1", "tasks")
dir.create(dir, recursive = TRUE, showWarnings = FALSE)
path <- file.path(dir, paste0("devbench_", a[[1]], ".tsv"))
utils::write.table(rows, path, sep = "\t", quote = FALSE, row.names = FALSE, na = "NA")
cat(path, nrow(rows), "tasks\n")
