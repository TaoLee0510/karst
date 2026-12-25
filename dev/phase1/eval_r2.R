#!/usr/bin/env Rscript
# Phase 1, R2 (dev/PLAN.md, clarifications 2-3): does adding (i) the
# uncertainty of the fitted scales or (iii) the spread over missegregation
# rates 5e-5 x {1, 4, 16} to the model sd give calibrated intervals?
# For base, R2(i) and R2(iii): refit (floor, deficit) on the dev GRF core
# datasets, then the common coverage criterion on every set, and the width
# rule. Reads phase1/r2/<kind>/ (R2(i), with the base fit's nodes),
# phase1/eset/base_x1b/<set>/ and phase1/fits/base_b{1,4,16}/<kind>/.
source(file.path(Sys.getenv("DEV_REPO", getwd()), "dev", "R", "common.R"))
source(file.path(dev_repo, "dev", "R", "calibration.R"))
kinds <- c("dev", "heldout", "e1", "e2", "e3", "e4", "rmf", "nk", "misseg")

# Base nodes and R2(i)'s added variance, from the R2(i) runs.
read_r2i <- function(kind) {
  files <- list.files(file.path(dev_results, "phase1", "r2", kind), full.names = TRUE)
  do.call(rbind, lapply(files, function(f) {
    x <- readRDS(f)
    if (!identical(x$status, "ok")) return(NULL)
    n <- x$nodes
    keep <- intersect(c("karyotype", "distance", "truth_relative", "pred_relative", "model_sd", "relative", "shell",
                        "count_t0", "count_t1", "var_add"), names(n))
    n <- n[keep]
    n$kind <- kind; n$dataset_id <- x$dataset_id
    n$cell <- dev_r2_cell(kind, x$dataset_id, x$meta)
    n
  }))
}
dev_r2_cell <- function(kind, id, meta) {
  if (kind %in% c("e1", "e2", "e3", "e4")) return(paste(meta$bottleneck, meta$spacing, meta$depth, meta$samples))
  if (kind == "misseg") return(paste(meta$design, meta$pmis))
  if (!is.null(meta$scenario)) return(paste(meta$scenario, if (is.null(meta$wavelength_class)) "" else meta$wavelength_class))
  "all"
}
# Prediction (relative to the scoring reference) and model sd at other rates.
read_rate <- function(method, kind) {
  files <- list.files(file.path(dev_results, "phase1", "fits", method, kind), full.names = TRUE)
  do.call(rbind, lapply(files, function(f) {
    x <- readRDS(f)
    if (!identical(x$status, "ok")) return(NULL)
    data.frame(dataset_id = x$dataset_id, karyotype = x$nodes$karyotype, pred = x$nodes$pred_relative,
               sd = x$nodes$model_sd, stringsAsFactors = FALSE)
  }))
}
nodes <- do.call(rbind, lapply(kinds, function(k) tryCatch(read_r2i(k), error = function(e) NULL)))
nodes <- nodes[nodes$distance <= 2, ]
nodes$error <- nodes$pred_relative - nodes$truth_relative
cat("datasets per kind (R2(i) ok):\n"); print(tapply(nodes$dataset_id, nodes$kind, function(v) length(unique(v))))

# R2(iii): mixture over the rates, point at the lowest (x1 = the base fit).
mix <- nodes[c("kind", "dataset_id", "karyotype", "pred_relative", "model_sd")]
for (m in c(4, 16)) {
  r <- do.call(rbind, lapply(kinds, function(k) {
    x <- read_rate(paste0("base_b", m), k)
    if (is.null(x)) return(NULL)
    x$kind <- k
    x
  }))
  names(r)[names(r) == "pred"] <- paste0("pred_", m); names(r)[names(r) == "sd"] <- paste0("sd_", m)
  mix <- merge(mix, r, by = c("kind", "dataset_id", "karyotype"), all.x = TRUE)
}
mbar <- (mix$pred_relative + mix$pred_4 + mix$pred_16) / 3
mix$sd_mix <- sqrt(((mix$model_sd^2 + (mix$pred_relative - mbar)^2) + (mix$sd_4^2 + (mix$pred_4 - mbar)^2) +
                      (mix$sd_16^2 + (mix$pred_16 - mbar)^2)) / 3)
nodes <- merge(nodes, mix[c("kind", "dataset_id", "karyotype", "sd_mix")], by = c("kind", "dataset_id", "karyotype"),
               all.x = TRUE)
nodes$sd_hyper <- sqrt(nodes$model_sd^2 + nodes$var_add)

idx <- utils::read.csv(file.path(dev_inputs, "devbench", "dataset_index_dev.csv"), stringsAsFactors = FALSE)
core <- idx$dataset_id[idx$scoreboard & idx$role == "core"]
stress_ids <- unique(c(idx$dataset_id[idx$role == "stress"],
                       utils::read.csv(file.path(dev_inputs, "devbench", "dataset_index_heldout.csv"))$dataset_id[
                         utils::read.csv(file.path(dev_inputs, "devbench", "dataset_index_heldout.csv"))$role == "stress"]))
nodes$stress <- nodes$kind == "e4" | nodes$dataset_id %in% stress_ids
nodes$class <- ifelse(nodes$distance == 0L,
                      ifelse(!is.na(nodes$count_t0) & (nodes$count_t0 + nodes$count_t1) >= 5, "obs5+", "obs<5"),
                      paste0("unobs_d", nodes$distance))

evaluate <- function(label, sd_column) {
  train <- nodes[nodes$kind == "dev" & nodes$dataset_id %in% core & is.finite(nodes[[sd_column]]), ]
  k <- dev_calib_fit(train, model_sd = train[[sd_column]])
  x <- nodes[is.finite(nodes[[sd_column]]), ]
  sd <- dev_calib_sd(k, x, 1, x[[sd_column]])
  x$covered <- abs(x$error) <= stats::qnorm(0.975) * sd
  x$width <- 2 * stats::qnorm(0.975) * sd
  per_ds_class <- stats::aggregate(cbind(covered, width) ~ kind + dataset_id + cell + class + stress, x, mean)
  cells <- stats::aggregate(covered ~ kind + cell + class + stress, per_ds_class, mean)
  pooled <- stats::aggregate(covered ~ class, per_ds_class, mean)
  per_ds <- stats::aggregate(covered ~ kind + dataset_id, per_ds_class, mean)
  width <- stats::median(x$width)
  ok_cells <- all(cells$covered[!cells$stress] >= 0.90)
  ok_pooled <- all(pooled$covered >= 0.93 & pooled$covered <= 0.97)
  ok_datasets <- mean(per_ds$covered >= 0.85) >= 0.90
  cat(sprintf("\n== %s == constants floor %.4f deficit %.3f; median width %.4f\n", label, k[1], k[2], width))
  print(pooled, digits = 3, row.names = FALSE)
  worst <- stats::aggregate(covered ~ kind + class, cells[!cells$stress, ], min)
  cat("worst non-stress cell coverage by kind and class:\n"); print(worst, digits = 3, row.names = FALSE)
  cat(sprintf("cells >= 0.90: %s (%d of %d); pooled in [0.93, 0.97]: %s; datasets with own coverage >= 0.85: %.2f -> %s\n",
              ok_cells, sum(cells$covered[!cells$stress] >= 0.90), sum(!cells$stress), ok_pooled,
              mean(per_ds$covered >= 0.85), ok_datasets))
  list(constants = k, width = width, pass = ok_cells && ok_pooled && ok_datasets, pooled = pooled, worst = worst)
}
current_width <- {
  x <- nodes[is.finite(nodes$model_sd), ]
  stats::median(2 * stats::qnorm(0.975) * {
    deficit <- ifelse(x$distance == 0L, 0.6, 1.1)
    sqrt(x$model_sd^2 + (deficit * x$relative)^2 + (0.009 * (1 + x$shell))^2)
  })
}
cat(sprintf("current package constants (0.009, 0.6, 1.1): median width %.4f\n", current_width))
res <- list(base = evaluate("base (refitted constants)", "model_sd"),
            r2i = evaluate("R2(i) scale uncertainty", "sd_hyper"),
            r2iii = evaluate("R2(iii) rate mixture", "sd_mix"))
keep <- function(r) r$pass && r$width <= 1.25 * current_width &&
  (r$width <= 0.95 * res$base$width || !res$base$pass)
verdict <- c(r2i = keep(res$r2i), r2iii = keep(res$r2iii))
cat("\nVERDICT R2: (i)", if (verdict[["r2i"]]) "kept" else "not kept", "; (iii)", if (verdict[["r2iii"]]) "kept" else "not kept", "\n")
dev_save_rds(c(res, list(verdict = verdict, current_width = current_width)), file.path(dev_results, "phase1", "r2_evaluation.rds"))
