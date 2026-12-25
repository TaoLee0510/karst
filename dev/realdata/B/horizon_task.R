#!/usr/bin/env Rscript
# B2(a) of dev/realdata/PLAN.md: validation/sparse_joint/salehi_horizon/
# forecast_score.R, unchanged, on this round's cd342db fits.
#   Rscript dev/realdata/B/horizon_task.R TASK_FILE TASK_ID
# Rows go to DEV_RESULTS/realdata/B/horizon/.
source(file.path(Sys.getenv("DEV_REPO", getwd()), "dev", "R", "common.R"))
source(file.path(dev_repo, "dev", "realdata", "R", "realdata.R"))
rd_load_karst()
.horizon_args <- c(normalizePath(commandArgs(TRUE)[[1]]), commandArgs(TRUE)[[2]], file.path(rd_results, "B", "horizon"))
setwd(file.path(dev_repo, "benchmark", "paper"))
Sys.setenv(BENCH_RESULTS = file.path(rd_results, "salehi"))
# forecast_score.R reads its arguments with commandArgs(TRUE)
commandArgs <- function(trailingOnly = FALSE) .horizon_args
source(file.path(dev_repo, "validation", "sparse_joint", "salehi_horizon", "forecast_score.R"))
