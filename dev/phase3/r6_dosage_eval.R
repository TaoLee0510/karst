#!/usr/bin/env Rscript
# R6 dosage prior: the four criteria of dev/phase3/r6_dosage_spec.md.
source(file.path(Sys.getenv("DEV_REPO", getwd()), "dev", "R", "common.R"))
root <- file.path(dev_results, "phase3", "r6d", "fits")
read <- function(method, kind) {
  files <- list.files(file.path(root, method, kind), full.names = TRUE)
  rows <- lapply(files, readRDS)
  ok <- vapply(rows, function(x) identical(x$status, "ok"), logical(1))
  cat(sprintf("%s %s: %d fits, %d ok\n", method, kind, length(rows), sum(ok)))
  rows[ok]
}
metric_rows <- function(rows, which) {
  do.call(rbind, lapply(rows, function(x) {
    m <- x[[which]]
    cbind(data.frame(dataset_id = x$dataset_id, landscape_id = x$meta$landscape_id,
                     wavelength_class = x$meta$wavelength_class, stringsAsFactors = FALSE),
          m[c("stratum", "rmse", "rmse_zero", "spearman", "coverage95")])
  }))
}
paired <- function(kind, which, strata) {
  b <- metric_rows(read("base", kind), which); r <- metric_rows(read("r6d", kind), which)
  m <- merge(b[b$stratum %in% strata, ], r[r$stratum %in% strata, ],
             by = c("dataset_id", "landscape_id", "wavelength_class", "stratum"), suffixes = c("_base", "_r6d"))
  m$ratio_base <- m$rmse_base / m$rmse_zero_base
  m$ratio_r6d <- m$rmse_r6d / m$rmse_zero_r6d
  m
}

# 1. held-out GRF, no harm, per (wavelength x distance 0-2)
h <- paired("heldout", "near_metrics", c("d0", "d1", "d2"))
c1 <- stats::aggregate(cbind(ratio_base, ratio_r6d, spearman_base, spearman_r6d) ~ wavelength_class + stratum, h,
                       mean, na.action = stats::na.omit)
c1$d_ratio <- c1$ratio_r6d - c1$ratio_base
c1$d_spearman <- c1$spearman_r6d - c1$spearman_base
cat("\n== 1. held-out GRF (cell means; change R6d - base) ==\n")
print(c1[order(c1$wavelength_class, c1$stratum), c("wavelength_class", "stratum", "ratio_base", "d_ratio",
                                                      "spearman_base", "d_spearman")], digits = 3, row.names = FALSE)
pass1 <- all(c1$d_ratio <= 0.01) && all(c1$d_spearman >= -0.02)
cat("criterion 1:", pass1, "\n")

# 2. kappa interval covers 0 on held-out GRF
k <- do.call(rbind, lapply(read("r6d", "heldout"), function(x) data.frame(mean = x$kappa[["mean"]], sd = x$kappa[["sd"]])))
covers <- abs(k$mean) <= 1.96 * k$sd
pass2 <- mean(covers) >= 0.90
cat(sprintf("\n== 2. kappa: covers 0 in %.3f of %d datasets; median kappa %.3f (sd %.3f) -> %s\n",
            mean(covers), nrow(k), stats::median(k$mean), stats::median(k$sd), pass2))

# 3. score family, distance 3-4 Spearman gain, landscape bootstrap
s <- paired("score", "far_metrics", c("d3", "d4"))
per_ds <- stats::aggregate(cbind(spearman_base, spearman_r6d) ~ dataset_id + landscape_id, s, mean)
per_ds$gain <- per_ds$spearman_r6d - per_ds$spearman_base
gain <- mean(per_ds$gain)
by_land <- split(per_ds$gain, per_ds$landscape_id)
set.seed(20261119)
boot <- replicate(2000, { pick <- sample(names(by_land), length(by_land), replace = TRUE); mean(unlist(by_land[pick])) })
ci <- stats::quantile(boot, c(0.025, 0.975))
pass3 <- gain >= 0.10 && ci[[1]] > 0
cat(sprintf("\n== 3. score family d3-4 Spearman: base %.3f, R6d %.3f, gain %.3f, 95%% CI [%.3f, %.3f] -> %s\n",
            mean(per_ds$spearman_base), mean(per_ds$spearman_r6d), gain, ci[[1]], ci[[2]], pass3))

# 4. score family coverage per distance (R6d)
r <- rbind(metric_rows(read("r6d", "score"), "near_metrics"), metric_rows(read("r6d", "score"), "far_metrics"))
r <- r[r$stratum %in% c("d0", "d1", "d2", "d3", "d4"), ]
cov <- stats::aggregate(coverage95 ~ stratum, r, mean)
b <- rbind(metric_rows(read("base", "score"), "near_metrics"), metric_rows(read("base", "score"), "far_metrics"))
b <- b[b$stratum %in% c("d0", "d1", "d2", "d3", "d4"), ]
cov$coverage_base <- stats::aggregate(coverage95 ~ stratum, b, mean)$coverage95
pass4 <- all(cov$coverage95 >= 0.90)
cat("\n== 4. score family coverage (R6d, base) ==\n"); print(cov, digits = 3, row.names = FALSE)
cat("criterion 4:", pass4, "\n")
nr <- stats::aggregate(cbind(ratio_base, ratio_r6d, spearman_base, spearman_r6d) ~ stratum,
                       paired("score", "near_metrics", c("d0", "d1", "d2")), mean)
cat("\n(report) score family near, means:\n"); print(nr, digits = 3, row.names = FALSE)
verdict <- c(c1 = pass1, c2 = pass2, c3 = pass3, c4 = pass4)
cat("\nVERDICT R6 dosage prior:", paste(names(verdict), ifelse(verdict, "pass", "fail"), collapse = ", "), "->",
    if (all(verdict)) "通过" else "不通过", "\n")
dev_save_rds(list(c1 = c1, kappa = k, gain = gain, ci = ci, coverage = cov, verdict = verdict),
             file.path(dev_results, "phase3", "r6d", "evaluation.rds"))
