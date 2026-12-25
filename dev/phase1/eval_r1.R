#!/usr/bin/env Rscript
# Phase 1, R1 against base on the e sets: criteria 1-5 of dev/PLAN.md with
# clarification 2. Reads dev/results/phase1/eset/{base,r1}_{x1b,x4} and
# dev/results/phase1/devbench/{base,r1}. Prints the tables and the verdict and
# saves dev/results/phase1/r1_evaluation.rds.
#   Rscript dev/phase1/eval_r1.R [BASE R1]   (method name prefixes; default base r1)
source(file.path(Sys.getenv("DEV_REPO", getwd()), "dev", "R", "common.R"))
source(file.path(dev_repo, "dev", "R", "calibration.R"))
a <- commandArgs(TRUE)
base <- if (length(a) >= 2) a[[1]] else "base"
cand <- if (length(a) >= 2) a[[2]] else "r1"
eset_dir <- file.path(dev_results, "phase1", "eset")

read_fits <- function(method, set) {
  files <- list.files(file.path(eset_dir, method, set), full.names = TRUE, pattern = "rds$")
  lapply(files, readRDS)
}
index_of <- function(set) {
  x <- utils::read.csv(file.path(dev_set_inputs(set), "dataset_index.csv"), stringsAsFactors = FALSE)
  x[intersect(c("dataset_id", "bottleneck", "spacing", "depth", "samples", "start"), names(x))]
}
cells <- c("bottleneck", "spacing", "depth", "samples")
status_table <- function(method, set) {
  f <- read_fits(method, set)
  c(n = length(f), ok = sum(vapply(f, function(x) identical(x$status, "ok"), logical(1))))
}
cat("Fits (n / ok):\n")
for (m in c(paste0(base, "_x1b"), paste0(base, "_x4"), paste0(cand, "_x1b"), paste0(cand, "_x4"))) {
  for (s in c("e1", "e2", "e3", "e4")) cat(sprintf("  %-10s %s %s\n", m, s, paste(status_table(m, s), collapse = " / ")))
}

rmse_rows <- function(method, set) {
  do.call(rbind, lapply(read_fits(method, set), function(x) {
    if (!identical(x$status, "ok")) return(NULL)
    m <- x$metrics[x$metrics$stratum %in% c("d0", "d1", "d2"), c("stratum", "rmse")]
    cbind(dataset_id = x$dataset_id, m)
  }))
}

# ---- criterion 1: e3 share |rho| / model sd > 4.5 per cell -----------------------
share45 <- function(method) {
  rows <- do.call(rbind, lapply(read_fits(method, "e3"), function(x) {
    if (!identical(x$status, "ok")) return(NULL)
    n <- x$nodes
    ok <- n$available & is.finite(n$model_sd) & n$model_sd > 0
    data.frame(dataset_id = x$dataset_id, n = sum(ok), hit = sum(abs(n$pred_relative[ok]) / n$model_sd[ok] > 4.5))
  }))
  m <- merge(rows, index_of("e3"), by = "dataset_id")
  stats::aggregate(cbind(n, hit) ~ bottleneck + spacing + depth + samples, m, sum)
}
s_base <- share45(paste0(base, "_x1b")); s_cand <- share45(paste0(cand, "_x1b"))
c1 <- merge(s_base, s_cand, by = cells, suffixes = c("_base", "_cand"))
c1$share_base <- c1$hit_base / c1$n_base; c1$share_cand <- c1$hit_cand / c1$n_cand
b200 <- c1$bottleneck == 200
c1_pass <- all(c1$share_cand <= c1$share_base) &&
  (sum(c1$hit_cand[b200]) / sum(c1$n_cand[b200])) <= 0.5 * (sum(c1$hit_base[b200]) / sum(c1$n_base[b200]))
cat("\n== Criterion 1 (e3, share of |rho|/s_model > 4.5) ==\n")
print(c1[order(c1$bottleneck, c1$spacing, c1$depth, c1$samples), c(cells, "share_base", "share_cand")], digits = 3,
      row.names = FALSE)
cat(sprintf("bottleneck 200 pooled: base %.3f, cand %.3f; cells higher: %d -> %s\n",
            sum(c1$hit_base[b200]) / sum(c1$n_base[b200]), sum(c1$hit_cand[b200]) / sum(c1$n_cand[b200]),
            sum(c1$share_cand > c1$share_base), if (c1_pass) "PASS" else "FAIL"))

# ---- criterion 2: RMSE ratios ------------------------------------------------------
ratios <- function(set) {
  r <- merge(rmse_rows(paste0(cand, "_x1b"), set), rmse_rows(paste0(base, "_x1b"), set),
             by = c("dataset_id", "stratum"), suffixes = c("_cand", "_base"))
  r$ratio <- r$rmse_cand / r$rmse_base
  merge(r, index_of(set), by = "dataset_id")
}
e1r <- ratios("e1")
per_cell <- stats::aggregate(ratio ~ bottleneck + spacing + depth + samples + stratum, e1r, stats::median)
worst <- stats::aggregate(ratio ~ bottleneck + spacing + depth + samples, per_cell, max)
over <- stats::aggregate(ratio ~ stratum, per_cell, stats::median)
e2r <- ratios("e2")
e2m <- stats::aggregate(ratio ~ stratum, e2r, stats::median)
c2_pass <- sum(worst$ratio <= 1.03) >= 18 && all(over$ratio <= 1.02) && all(e2m$ratio <= 1.03)
cat("\n== Criterion 2 (RMSE ratio cand/base) ==\n")
print(stats::reshape(per_cell, idvar = cells, timevar = "stratum", direction = "wide")[order(per_cell$bottleneck[!duplicated(per_cell[cells])]), ],
      digits = 3, row.names = FALSE)
cat(sprintf("e1 cells within 1.03: %d / %d; median over cells d0/d1/d2: %s; e2 median d0/d1/d2: %s -> %s\n",
            sum(worst$ratio <= 1.03), nrow(worst), paste(sprintf("%.3f", over$ratio), collapse = "/"),
            paste(sprintf("%.3f", e2m$ratio), collapse = "/"), if (c2_pass) "PASS" else "FAIL"))
e3r <- ratios("e3"); e4r <- ratios("e4")
cat("(report only) e3 median d0/d1/d2:", paste(sprintf("%.3f", stats::aggregate(ratio ~ stratum, e3r, stats::median)$ratio), collapse = "/"),
    "; e4:", paste(sprintf("%.3f", stats::aggregate(ratio ~ stratum, e4r, stats::median)$ratio), collapse = "/"), "\n")

# ---- criterion 3: power at the e3 5% threshold --------------------------------------
pooled_counts <- function(method, set, kind) {
  rows <- do.call(rbind, lapply(read_fits(method, set), function(x) {
    if (!identical(x$status, "ok")) return(NULL)
    p <- x$power_counts
    p[p$stratum == "all" & p$kind == kind, c("z", "n", "exceed")]
  }))
  stats::aggregate(cbind(n, exceed) ~ z, rows, sum)
}
power_at_5 <- function(method) {
  null <- pooled_counts(method, "e3", "null")
  null$fp <- null$exceed / null$n
  z_star <- min(null$z[null$fp <= 0.05])
  eff <- pooled_counts(method, "e1", "effect_0.05")
  c(z_star = z_star, power = eff$exceed[eff$z == z_star] / eff$n[eff$z == z_star])
}
p_base <- power_at_5(paste0(base, "_x1b")); p_cand <- power_at_5(paste0(cand, "_x1b"))
c3_pass <- p_cand[["power"]] >= p_base[["power"]] - 0.02
cat(sprintf("\n== Criterion 3 == base z* %.1f power %.3f; cand z* %.1f power %.3f -> %s\n",
            p_base[["z_star"]], p_base[["power"]], p_cand[["z_star"]], p_cand[["power"]], if (c3_pass) "PASS" else "FAIL"))

# ---- criterion 4: gain4 on e1 --------------------------------------------------------
objectives <- function(method) {
  do.call(rbind, lapply(read_fits(method, "e1"), function(x) {
    if (!identical(x$status, "ok")) return(NULL)
    data.frame(dataset_id = x$dataset_id, objective = x$objective,
               drift = if (is.null(x$drift_variance)) NA_real_ else x$drift_variance)
  }))
}
gain <- function(prefix) {
  m <- merge(objectives(paste0(prefix, "_x1b")), objectives(paste0(prefix, "_x4")), by = "dataset_id",
             suffixes = c("_x1", "_x4"))
  data.frame(dataset_id = m$dataset_id, gain4 = m$objective_x1 - m$objective_x4, drift = m$drift_x1)
}
g <- merge(gain(base)[c("dataset_id", "gain4")], gain(cand), by = "dataset_id", suffixes = c("_base", "_cand"))
g <- merge(g, index_of("e1"), by = "dataset_id")
g$phi <- (g$depth - 1) * g$drift
c4 <- stats::aggregate(cbind(base = gain4_base > 0, cand = gain4_cand > 0) ~ bottleneck + spacing + depth + samples, g, mean)
c4$phi <- stats::aggregate(phi ~ bottleneck + spacing + depth + samples, g, stats::median)$phi
big <- c4$phi >= 1
c4_pass <- all(c4$cand[big] <= 0.5 * c4$base[big]) && all(c4$cand <= c4$base)
cat("\n== Criterion 4 (e1 share gain4 > 0) ==\n")
print(c4[order(c4$bottleneck, c4$spacing, c4$depth, c4$samples), ], digits = 3, row.names = FALSE)
cat(sprintf("cells with phi >= 1: %d; halved in all of them: %s; higher in any cell: %s -> %s\n", sum(big),
            all(c4$cand[big] <= 0.5 * c4$base[big]), any(c4$cand > c4$base), if (c4_pass) "PASS" else "FAIL"))

# ---- criterion 5: coverage with constants refitted on the dev GRF ------------------
devbench_nodes <- function(method) {
  files <- list.files(file.path(dev_results, "phase1", "devbench", method), full.names = TRUE)
  idx <- utils::read.csv(file.path(dev_inputs, "devbench", "dataset_index_dev.csv"), stringsAsFactors = FALSE)
  core <- idx$dataset_id[idx$scoreboard & idx$role == "core"]
  do.call(rbind, lapply(files, function(f) {
    x <- readRDS(f)
    if (!identical(x$status, "ok") || !(x$dataset_id %in% core)) return(NULL)
    n <- x$nodes
    n$dataset_id <- x$dataset_id
    n$error <- n$pred_relative - n$truth_relative
    n[c("dataset_id", "distance", "error", "model_sd", "relative", "shell", "count_t0", "count_t1")]
  }))
}
eset_nodes <- function(method, set) {
  do.call(rbind, lapply(read_fits(method, set), function(x) {
    if (!identical(x$status, "ok")) return(NULL)
    n <- x$nodes
    n$dataset_id <- x$dataset_id
    n$error <- n$pred_relative - n$truth_relative
    n[n$distance <= 2, c("dataset_id", "distance", "error", "model_sd", "relative", "shell")]
  }))
}
k_base <- dev_calib_fit(devbench_nodes(base)); k_cand <- dev_calib_fit(devbench_nodes(cand))
cat(sprintf("\n== Criterion 5 == constants (floor, deficit): base %.4f %.3f; cand %.4f %.3f\n",
            k_base[1], k_base[2], k_cand[1], k_cand[2]))
cov5 <- do.call(rbind, lapply(c("e1", "e2", "e3"), function(s) {
  cb <- dev_calib_coverage(eset_nodes(paste0(base, "_x1b"), s), k_base)
  cc <- dev_calib_coverage(eset_nodes(paste0(cand, "_x1b"), s), k_cand)
  data.frame(set = s, distance = cb$distance, coverage_base = cb$covered, coverage_cand = cc$covered,
             width_base = cb$width, width_cand = cc$width)
}))
print(cov5, digits = 3, row.names = FALSE)
c5_pass <- all(cov5$coverage_cand >= 0.95)
cat("->", if (c5_pass) "PASS" else "FAIL", "\n")

verdict <- c(c1 = c1_pass, c2 = c2_pass, c3 = c3_pass, c4 = c4_pass, c5 = c5_pass)
cat("\nVERDICT", cand, "vs", base, ":", paste(names(verdict), ifelse(verdict, "pass", "fail"), collapse = ", "),
    "->", if (all(verdict)) "R1 PASSES" else "R1 FAILS", "\n")
dev_save_rds(list(c1 = c1, per_cell = per_cell, worst = worst, over = over, e2 = e2m, power = rbind(p_base, p_cand),
                  c4 = c4, constants = rbind(base = k_base, cand = k_cand), c5 = cov5, verdict = verdict),
             file.path(dev_results, "phase1", sprintf("%s_evaluation.rds", cand)))
