#!/usr/bin/env Rscript
# R10 W2 (for information; dev/phase3/r10_spec.md): dev GRF core datasets (no
# WGD), RMSE ratio (WGD fit / base, both max_cn 10) median at d0, d1, d2 <= 1.01.
source(file.path(Sys.getenv("DEV_REPO", getwd()), "dev", "R", "common.R"))
idx <- utils::read.csv(file.path(dev_inputs, "devbench", "dataset_index_dev.csv"), stringsAsFactors = FALSE)
core <- idx$dataset_id[idx$scoreboard & idx$role == "core"]
read <- function(m) do.call(rbind, lapply(list.files(file.path(dev_results, "phase1", "fits", m, "dev"), full.names = TRUE),
                                          function(f) {
  x <- readRDS(f)
  if (!identical(x$status, "ok") || !(x$dataset_id %in% core)) return(NULL)
  mm <- x$metrics[x$metrics$stratum %in% c("d0", "d1", "d2"), c("stratum", "rmse")]
  cbind(dataset_id = x$dataset_id, mm)
}))
b <- read("r10_w2_base")
for (m in c("r10_w2_o4", "r10_w2_o3")) {
  r <- merge(read(m), b, by = c("dataset_id", "stratum"), suffixes = c("_w", "_b"))
  r$ratio <- r$rmse_w / r$rmse_b
  med <- stats::aggregate(ratio ~ stratum, r, stats::median)
  cat(m, ": datasets", length(unique(r$dataset_id)), "; median ratio d0/d1/d2",
      paste(sprintf("%.4f", med$ratio), collapse = "/"), "->", if (all(med$ratio <= 1.01)) "<= 1.01" else "> 1.01", "\n")
}
