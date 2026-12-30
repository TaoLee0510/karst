# Fit the example trajectory (Salehi SA609, passages X4-X7) with one of the
# multi-time-point methods of fit_sparse_joint(), for the explainer document.
#   Rscript 01_fit_series.R LIB METHOD OUT_DIR      (METHOD: anchored, pairwise or state_space)
# LIB is a library with karst installed from the commit the document describes.
args <- commandArgs(TRUE)
.libPaths(c(args[[1]], .libPaths()))
library(karst)
method <- args[[2]]; out <- args[[3]]
input <- "/Users/4482173/Documents/GitHub/karst/benchmark/rc_1.1.4/data/paper/processed/salehi/alfak_inputs/SA609_X7_l_4_d1_2_d2_1.Rds"
yi <- readRDS(input)
x <- yi$x[rowSums(yi$x) > 0, ]
times <- as.numeric(colnames(x)) * yi$dt          # days: passage number x 15
started <- Sys.time()
fit <- fit_sparse_joint(x, times = times, beta = 5e-5, min_cn = 0, series = method)
seconds <- as.numeric(difftime(Sys.time(), started, units = "secs"))
fit$diagnostics$example_seconds <- seconds
saveRDS(fit, file.path(out, sprintf("fit_series_%s.rds", method)))
cat(method, "done in", round(seconds), "s\n")
