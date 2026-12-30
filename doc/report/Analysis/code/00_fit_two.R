# The two-time-point fit of the example (Part I): the first and the last
# passage of Salehi SA609_X7_l_4_d1_2_d2_1 (X4 and X7, 45 days apart), with the
# settings of the ALFA-K paper benchmark for Salehi data (min_cn = 0).
#   Rscript 00_fit_two.R LIB RESULTS_DIR
args <- commandArgs(TRUE)
.libPaths(c(args[[1]], .libPaths())); library(karst)
input <- "/Users/4482173/Documents/GitHub/karst/benchmark/rc_1.1.4/data/paper/processed/salehi/alfak_inputs/SA609_X7_l_4_d1_2_d2_1.Rds"
yi <- readRDS(input)
x <- yi$x
times <- as.numeric(colnames(x)) * yi$dt
ends <- x[, c(1, ncol(x))]
ends <- ends[rowSums(ends) > 0, ]
fit <- fit_sparse_joint(ends, dt = diff(times[c(1, ncol(x))]), beta = 5e-5, min_cn = 0)
saveRDS(fit, file.path(args[[2]], "fit_two.rds"))
cat("two-time-point fit:", fit$diagnostics$n_states, "states,", round(fit$diagnostics$seconds), "s\n")
