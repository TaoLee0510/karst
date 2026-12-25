#!/usr/bin/env Rscript
# R10 WGD data (dev/phase3/r10_spec.md): truths and core datasets of the 6
# landscapes, and the admissibility rule (median share of ploidy-4 cells at the
# first time point in [2%, 50%]; one change of the gain allowed).
#   Rscript dev/phase3/r10_wgd_data.R GAIN_SET [LANDSCAPE]
source(file.path(Sys.getenv("DEV_REPO", getwd()), "dev", "R", "common.R"))
source(file.path(dev_repo, "dev", "R", "r10_wgd.R"))
.libPaths(c(file.path(dev_results, "lib", "karst_base"), .libPaths()))
a <- commandArgs(TRUE)
config <- r10_config(a[[1]])
which <- if (length(a) >= 2) as.integer(a[[2]]) else seq_len(nrow(config$landscapes))
for (i in which) r10_make_datasets(config, i)
files <- list.files(file.path(config$output_dir, "datasets"), full.names = TRUE)
share <- vapply(files, function(f) r10_ploidy4_share(readRDS(f)$counts, 1L), numeric(1))
share1 <- vapply(files, function(f) r10_ploidy4_share(readRDS(f)$counts, 2L), numeric(1))
cat(length(files), "datasets; ploidy-4 share at t0: median", round(stats::median(share), 3), "range",
    round(range(share), 3), "; at t1: median", round(stats::median(share1), 3), "\n")
cat("rule (median at t0 in [0.02, 0.5]):", stats::median(share) >= 0.02 && stats::median(share) <= 0.5, "\n")
