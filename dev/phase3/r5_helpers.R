# R5 helpers (dev/phase3/r5_spec.md): passage records as data frames for
# fit_sparse_joint(passages = ). Sourced after common.R and eset.R.
dev_r5_eset_passages <- function(set, dataset) {
  p <- dev_eset_passages(set, dataset)
  data.frame(time = p$day, survivors = p$after)
}
dev_r5_devbench_passages <- function(dataset_id) {
  p <- readRDS(file.path(dev_results, "phase3", "r5_devbench_passages.rds"))
  row <- p[p$dataset_id == dataset_id, ]
  if (nrow(row) != 1L || !row$check) stop("No checked passage record for ", dataset_id)
  data.frame(time = row$times[[1L]], survivors = row$survivors[[1L]])
}
