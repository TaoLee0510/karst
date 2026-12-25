#!/usr/bin/env Rscript
# Phase 0, D3 (dev/PLAN.md): gain4 = objective(x1) - objective(x4) of the base
# fits of e1, split into the data term (-log Poisson of both time points at
# the mode) and the rest (priors and the Laplace log determinant). Positive
# gain4 = the fit prefers 4x the true rate.
source(file.path(Sys.getenv("DEV_REPO", getwd()), "dev", "R", "common.R"))
read_method <- function(m) {
  files <- list.files(file.path(dev_results, "phase1", "eset", m, "e1"), full.names = TRUE)
  do.call(rbind, lapply(files, function(f) {
    x <- readRDS(f)
    if (!identical(x$status, "ok")) return(NULL)
    data.frame(dataset_id = x$dataset_id, objective = x$objective, data_nll = x$data_nll)
  }))
}
a <- read_method("base_x1"); b <- read_method("base_x4")
m <- merge(a, b, by = "dataset_id", suffixes = c("_x1", "_x4"))
index <- utils::read.csv(file.path(dev_set_inputs("e1"), "dataset_index.csv"), stringsAsFactors = FALSE)
m <- merge(m, index[c("dataset_id", "bottleneck", "spacing", "depth", "samples")], by = "dataset_id")
m$gain4 <- m$objective_x1 - m$objective_x4
m$gain_data <- m$data_nll_x1 - m$data_nll_x4
m$gain_rest <- m$gain4 - m$gain_data
tab <- stats::aggregate(cbind(prefers_x4 = gain4 > 0, gain4, gain_data, gain_rest) ~ depth + bottleneck + spacing, m,
                        function(v) if (is.logical(v)) mean(v) else stats::median(v))
tab$prefers_x4 <- stats::aggregate((gain4 > 0) ~ depth + bottleneck + spacing, m, mean)[[4]]
print(tab[order(tab$depth, tab$bottleneck, tab$spacing), ], digits = 3, row.names = FALSE)
for (d in c(200, 1000)) {
  x <- m[m$depth == d & m$gain4 > 0, ]
  cat(sprintf("depth %d, datasets preferring x4 (%d): median share of the data term in gain4 = %.2f; rest = %.2f\n",
              d, nrow(x), stats::median(x$gain_data / x$gain4), stats::median(x$gain_rest / x$gain4)))
}
dev_save_rds(list(table = tab, rows = m), file.path(dev_results, "phase0", "d3_summary.rds"))
