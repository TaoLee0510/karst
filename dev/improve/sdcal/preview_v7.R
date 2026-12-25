#!/usr/bin/env Rscript
# Read-only preview for planning (2026-11-21): on the existing v7 x1 fits of
# datasets whose true rate is x1, where do the true values fall relative to the
# current symmetric 95% interval (pred +- 1.96 relative_sd)? "inner" = beyond
# the bound on the side of zero, "outer" = beyond the far bound. Scoring
# reference (as stored); no new fits. -> improve/sdcal/preview_v7.rds
#   Rscript dev/improve/sdcal/preview_v7.R TASK_FILE ID
source(file.path(Sys.getenv("DEV_REPO", getwd()), "dev", "R", "common.R"))
args <- commandArgs(TRUE); task <- dev_task_row(args[[1]], args[[2]])
source(file.path(dev_repo, "dev", "improve", "common_improve.R"))
files <- list.files(imp_path("fits", "sim", "x01"), pattern = "[.]rds$", full.names = TRUE)
one <- function(p) {
  f <- readRDS(p)
  if (!identical(f$status, "ok") || !identical(as.numeric(f$truth_multiple), 1)) return(NULL)
  nd <- f$nodes; u <- nd$available & nd$distance <= 2L & is.finite(nd$sd) & nd$sd > 0
  nd <- nd[u, ]; r <- nd$pred; s <- nd$sd; t <- nd$truth; lo <- r - 1.96 * s; hi <- r + 1.96 * s
  pos <- r >= 0
  inner <- ifelse(pos, t < lo, t > hi); outer <- ifelse(pos, t > hi, t < lo)
  q <- t / r
  do.call(rbind, lapply(0:2, function(d) { k <- nd$distance == d
    data.frame(design = f$design, family = f$family, wavelength = f$wavelength, distance = d, nodes = sum(k),
               inner = sum(inner[k]), outer = sum(outer[k]),
               opposite = sum(k & sign(t) != sign(r) & abs(t) >= imp_null_band),
               ratio_lt0 = sum(k & q < 0, na.rm = TRUE), ratio_0_05 = sum(k & q >= 0 & q < 0.5, na.rm = TRUE),
               ratio_05_1 = sum(k & q >= 0.5 & q < 1, na.rm = TRUE), ratio_1_2 = sum(k & q >= 1 & q < 2, na.rm = TRUE),
               ratio_ge2 = sum(k & q >= 2, na.rm = TRUE), zmax = if (any(k)) max(abs(r[k]) / s[k]) else NA_real_)
  }))
}
res <- do.call(rbind, parallel::mclapply(files, one, mc.cores = 8L, mc.preschedule = TRUE))
dev_save_rds(res, imp_path("sdcal", "preview_v7.rds")); cat("rows", nrow(res), "\n")
