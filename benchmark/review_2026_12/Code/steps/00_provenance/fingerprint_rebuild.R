# Hash the scientific fields of a frozen artifact, excluding runtime metadata.
args <- commandArgs(trailingOnly = TRUE)
stopifnot(length(args) == 2L)
artifact <- readRDS(args[[2L]])
fields <- switch(args[[1L]],
  truth = c("trajectory_id", "abm_seed", "landscape", "snapshots", "passage_snapshots", "passages"),
  observation = c("dataset_id", "seed", "days", "counts", "truth", "nodes"),
  stop("Unexpected frozen artifact type")
)
stopifnot(all(fields %in% names(artifact)))
path <- tempfile()
saveRDS(artifact[fields], path, version = 2, compress = FALSE)
checksum <- system2("sha256sum", shQuote(path), stdout = TRUE)
stopifnot(length(checksum) == 1L, grepl("^[a-f0-9]{64} ", checksum))
cat(substr(checksum, 1L, 64L), "\n", sep = "")
