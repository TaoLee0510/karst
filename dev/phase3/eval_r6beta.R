#!/usr/bin/env Rscript
# Phase 3, R6 beta prior (with base, since R1 failed): dev/PLAN.md R6. The
# rate is chosen per dataset as argmin_m objective(m) + (log m)^2 / (2 log(4)^2)
# over m in {1/16, 1/4, 1, 4, 16, 64} (x 5e-5); the prior is centred on x1 with
# log sd log 4. Step-2 criterion on e1-e3; e4 (truth 4x/16x, inside the prior):
# median RMSE ratio (picked / x1) at distance 1 < 1.
source(file.path(Sys.getenv("DEV_REPO", getwd()), "dev", "R", "common.R"))
grid <- c("0.0625" = 1 / 16, "0.25" = 1 / 4, "1" = 1, "4" = 4, "16" = 16, "64" = 64)
read_fit <- function(m, set) {
  dir <- if (m == "1") file.path(dev_results, "phase1", "eset", "base_x1b", set) else
    file.path(dev_results, "phase1", "fits", paste0("base_b", m), set)
  do.call(rbind, lapply(list.files(dir, full.names = TRUE), function(f) {
    x <- readRDS(f)
    if (!identical(x$status, "ok")) return(NULL)
    mm <- x$metrics[x$metrics$stratum %in% c("d0", "d1", "d2"), ]
    data.frame(dataset_id = x$dataset_id, multiple = grid[[m]], objective = x$objective, stratum = mm$stratum,
               rmse = mm$rmse, stringsAsFactors = FALSE)
  }))
}
index_of <- function(set) utils::read.csv(file.path(dev_set_inputs(set), "dataset_index.csv"), stringsAsFactors = FALSE)
ratios <- function(set) {
  x <- do.call(rbind, lapply(names(grid), read_fit, set = set))
  obj <- unique(x[c("dataset_id", "multiple", "objective")])
  obj$score <- obj$objective + log(obj$multiple)^2 / (2 * log(4)^2)
  pick <- do.call(rbind, lapply(split(obj, obj$dataset_id), function(d) d[which.min(d$score), c("dataset_id", "multiple")]))
  one <- x[x$multiple == 1, c("dataset_id", "stratum", "rmse")]
  picked <- merge(x, pick, by = c("dataset_id", "multiple"))[c("dataset_id", "stratum", "rmse", "multiple")]
  r <- merge(picked, one, by = c("dataset_id", "stratum"), suffixes = c("_pick", "_x1"))
  r$ratio <- r$rmse_pick / r$rmse_x1
  merge(r, index_of(set), by = "dataset_id")
}
e1 <- ratios("e1")
cells <- c("bottleneck", "spacing", "depth", "samples")
per_cell <- stats::aggregate(ratio ~ bottleneck + spacing + depth + samples + stratum, e1, stats::median)
worst <- stats::aggregate(ratio ~ bottleneck + spacing + depth + samples, per_cell, max)
over <- stats::aggregate(ratio ~ stratum, per_cell, stats::median)
e2 <- stats::aggregate(ratio ~ stratum, ratios("e2"), stats::median)
e3 <- stats::aggregate(ratio ~ stratum, ratios("e3"), stats::median)
e4r <- ratios("e4")
e4 <- stats::aggregate(ratio ~ stratum, e4r, stats::median)
cat("picks on e1 (multiple):\n"); print(table(unique(e1[c("dataset_id", "multiple")])$multiple))
cat("picks on e4 (multiple):\n"); print(table(unique(e4r[c("dataset_id", "multiple")])$multiple))
cat(sprintf("e1 cells within 1.03: %d/%d; median over cells d0/d1/d2 %s; e2 %s; e3 %s; e4 %s\n",
            sum(worst$ratio <= 1.03), nrow(worst), paste(sprintf("%.3f", over$ratio), collapse = "/"),
            paste(sprintf("%.3f", e2$ratio), collapse = "/"), paste(sprintf("%.3f", e3$ratio), collapse = "/"),
            paste(sprintf("%.3f", e4$ratio), collapse = "/")))
pass_null <- sum(worst$ratio <= 1.03) >= 18 && all(over$ratio <= 1.02) && all(e2$ratio <= 1.03) && all(e3$ratio <= 1.03)
pass_e4 <- e4$ratio[e4$stratum == "d1"] < 1
cat("VERDICT R6 beta prior:", if (pass_null && pass_e4) "PASSES" else "FAILS", "(null", pass_null, ", e4", pass_e4, ")\n")
dev_save_rds(list(per_cell = per_cell, over = over, e2 = e2, e3 = e3, e4 = e4, pass = c(null = pass_null, e4 = pass_e4)),
             file.path(dev_results, "phase3", "r6beta_evaluation.rds"))
