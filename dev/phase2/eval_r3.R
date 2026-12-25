#!/usr/bin/env Rscript
# Phase 2: R3 (shell-2 aggregate) and R9 (reverting decline + link, with R3)
# against base (dev/PLAN.md). Judged on held-out GRF and RMF; dev GRF reported.
# Aggregation as far_results.R: mean over scenarios within a landscape, then
# over landscapes (per wavelength for GRF).
source(file.path(Sys.getenv("DEV_REPO", getwd()), "dev", "R", "common.R"))
root <- file.path(dev_results, "phase2", "fits")
read_method <- function(method, kind) {
  files <- list.files(file.path(root, method, kind), full.names = TRUE)
  do.call(rbind, lapply(files, function(f) {
    x <- readRDS(f)
    if (!identical(x$status, "ok")) return(NULL)
    m <- rbind(x$near_metrics[x$near_metrics$stratum %in% c("d0", "d1", "d2"), ],
               x$far_metrics[x$far_metrics$stratum %in% c("d3", "d4"), ])
    landscape <- sub("_P01_.*$", "", x$dataset_id)
    data.frame(method = method, kind = kind, dataset_id = x$dataset_id, landscape = landscape,
               wl = if (is.null(x$meta$wavelength_class)) kind else x$meta$wavelength_class,
               stratum = m$stratum, rmse = m$rmse, rmse_zero = m$rmse_zero, bias = m$bias, spearman = m$spearman,
               coverage = m$coverage95, stringsAsFactors = FALSE)
  }))
}
agg <- function(x) {
  per_land <- stats::aggregate(cbind(rmse, rmse_zero, bias, spearman, coverage) ~ method + kind + wl + landscape + stratum,
                               x, mean, na.action = stats::na.pass)
  stats::aggregate(cbind(rmse, rmse_zero, bias, spearman, coverage) ~ method + kind + wl + stratum, per_land, mean,
                   na.action = stats::na.pass)
}
status <- function(method, kind) {
  files <- list.files(file.path(root, method, kind), full.names = TRUE)
  ok <- vapply(files, function(f) identical(readRDS(f)$status, "ok"), logical(1))
  sprintf("%d/%d", sum(ok), length(files))
}
for (m in c("base", "r3", "r9")) cat(m, ":", paste(vapply(c("dev", "heldout", "rmf", "nk"), function(k) paste(k, status(m, k)), ""),
                                              collapse = "; "), "\n")
all_rows <- do.call(rbind, lapply(c("base", "r3", "r9"), function(m) do.call(rbind, lapply(c("dev", "heldout", "rmf", "nk"),
                                                                                            function(k) read_method(m, k)))))
# compare on datasets every method fitted
common <- Reduce(intersect, lapply(split(all_rows$dataset_id, all_rows$method), unique))
all_rows <- all_rows[all_rows$dataset_id %in% common, ]
a <- agg(all_rows)
a$ratio <- a$rmse / a$rmse_zero
wide <- stats::reshape(a[c("method", "kind", "wl", "stratum", "ratio", "bias", "spearman", "coverage")],
                       idvar = c("kind", "wl", "stratum"), timevar = "method", direction = "wide")
options(width = 220)
print(wide[order(wide$kind, wide$wl, wide$stratum), ], digits = 3, row.names = FALSE)

judge <- function(cand, kinds = c("heldout", "rmf")) {
  w <- wide[wide$kind %in% kinds, ]
  b <- w[["bias.base"]]; c <- w[[paste0("bias.", cand)]]
  far <- w$stratum %in% c("d3", "d4") & (w$kind == "rmf" | w$wl %in% c("w0.4", "w0.8"))
  bias_ok <- all(abs(c[far]) <= 0.6 * abs(b[far]))
  rmse_ok <- all(w[[paste0("ratio.", cand)]] <= w[["ratio.base"]] + 0.02)
  cov_ok <- all(w[[paste0("coverage.", cand)]] >= 0.90)
  # ranking (D2 rule applies): pooled d3-d4 Spearman gain >= 0.05, landscape bootstrap CI excluding 0
  r <- all_rows[all_rows$kind %in% kinds & all_rows$stratum %in% c("d3", "d4") & all_rows$method %in% c("base", cand), ]
  per_land <- stats::aggregate(spearman ~ method + landscape, r, mean)
  pl <- stats::reshape(per_land, idvar = "landscape", timevar = "method", direction = "wide")
  gain <- pl[[paste0("spearman.", cand)]] - pl[["spearman.base"]]
  set.seed(1)
  boot <- replicate(2000, mean(sample(gain, replace = TRUE), na.rm = TRUE))
  ci <- stats::quantile(boot, c(0.025, 0.975), na.rm = TRUE)
  rank_ok <- mean(gain, na.rm = TRUE) >= 0.05 && ci[[1]] > 0
  cat(sprintf("\n%s vs base on %s: bias reduced >= 40%% at far cells: %s; RMSE ratio within +0.02: %s; coverage >= 0.90: %s; Spearman d3-4 gain %.3f [%.3f, %.3f]: %s\n",
              cand, paste(kinds, collapse = "+"), bias_ok, rmse_ok, cov_ok, mean(gain, na.rm = TRUE), ci[[1]], ci[[2]], rank_ok))
  c(bias = bias_ok, rmse = rmse_ok, coverage = cov_ok, ranking = rank_ok)
}
v3 <- judge("r3")
v9 <- judge("r9")
w <- wide[wide$kind %in% c("heldout", "rmf"), ]
v9 <- c(v9, rmse_not_worse = all(w[["ratio.r9"]] <= w[["ratio.base"]]))
cat("\nVERDICT R3:", if (all(v3)) "PASSES" else "FAILS", "(", paste(names(v3), v3, collapse = ", "), ")\n")
cat("VERDICT R9:", if (all(v9)) "PASSES" else "FAILS", "(", paste(names(v9), v9, collapse = ", "), ")\n")
dev_save_rds(list(table = wide, r3 = v3, r9 = v9), file.path(dev_results, "phase2", "r3_r9_evaluation.rds"))
