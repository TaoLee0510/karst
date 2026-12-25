# P2 confirmation scorer (frozen with alpha before the confirmation data exist).
#   Rscript scripts/p2_confirm_aggregate.R ALPHA      (run in the run folder)
# Reads p2/confirm/eval/*.rds and p2/confirm/dataset_manifest.tsv.
# Primary: RMSE on native D (node -> dataset -> landscape -> lambda, sqrt),
# C_alpha / B; direction on edges between two observed karyotypes with at least
# one in D (true ties dropped, predicted |difference| < 1e-12 scores 0.5),
# dataset -> landscape -> lambda. Uncertainty: within each lambda, landscapes
# resampled with replacement 2000 times (seed 51122), all scenarios and methods
# of a landscape together; percentile 95% intervals; a replicate missing a whole
# lambda is NA; fewer than 95% valid replicates gives no interval verdict.
# Pass line: core fit rate >= 0.95; every lambda >= 10/20 landscapes with D and
# >= 5/20 with scorable edges; ratio <= 0.95 and upper bound < 1; direction
# difference > 0 and lower bound > 0; numeric regression passes.
args <- commandArgs(TRUE)
alpha <- as.numeric(args[[1]]); a_col <- sprintf("C%.2f", alpha)
dir <- "p2/confirm"
man <- utils::read.delim(file.path(dir, "dataset_manifest.tsv"), stringsAsFactors = FALSE)
ev <- lapply(list.files(file.path(dir, "eval"), pattern = "\\.rds$", full.names = TRUE), readRDS)
names(ev) <- vapply(ev, function(e) e$dataset_id, character(1))
lam <- function(w) as.numeric(sub("^w", "", w))
ok <- ev[vapply(ev, function(e) identical(e$status, "ok"), logical(1))]
core_ids <- man$dataset_id[man$role == "core"]
fit_rate <- mean(core_ids %in% names(ok))
NODES <- do.call(rbind, lapply(ok, function(e) { n <- e$nodes
  n$dataset_id <- e$dataset_id; n$landscape_id <- e$landscape_id; n$lambda <- lam(e$wavelength_class); n$role <- e$role
  n$scenario <- e$scenario; n }))
EDGES <- do.call(rbind, lapply(ok, function(e) if (is.null(e$edges)) NULL else
  cbind(dataset_id = e$dataset_id, landscape_id = e$landscape_id, lambda = lam(e$wavelength_class), role = e$role,
        e$edges, stringsAsFactors = FALSE)))
lambdas <- sort(unique(lam(man$wavelength_class)))
D <- NODES[NODES$category == "D" & NODES$role == "core", ]
D$se_B <- (D$B - D$truth)^2; D$se_C <- (D[[a_col]] - D$truth)^2; D$se_T <- (D$T - D$truth)^2; D$se_F <- (D$Freq - D$truth)^2
eD <- EDGES[EDGES$role == "core" & (EDGES$cat_from == "D" | EDGES$cat_to == "D") & EDGES$dt != 0, ]
sc <- function(dp, dt) { dp[abs(dp) < 1e-12] <- 0; ifelse(dp == 0, 0.5, as.numeric(sign(dp) == sign(dt))) }
eD$s_B <- sc(eD$dp_B, eD$dt); eD$s_C <- sc(eD[[paste0("dp_", a_col)]], eD$dt)
eD$s_T <- sc(eD$dp_T, eD$dt); eD$s_F <- sc(eD$dp_Freq, eD$dt)
# per-landscape means (dataset -> landscape), then the statistic from landscape rows
land_se <- stats::aggregate(cbind(se_B, se_C, se_T, se_F) ~ dataset_id + landscape_id + lambda, D, mean)
land_se <- stats::aggregate(cbind(se_B, se_C, se_T, se_F) ~ landscape_id + lambda, land_se, mean)
land_dir <- stats::aggregate(cbind(s_B, s_C, s_T, s_F) ~ dataset_id + landscape_id + lambda, eD, mean)
land_dir <- stats::aggregate(cbind(s_B, s_C, s_T, s_F) ~ landscape_id + lambda, land_dir, mean)
stat_of <- function(ls, ld) {
  if (!all(lambdas %in% ls$lambda) || !all(lambdas %in% ld$lambda)) return(c(ratio = NA, diff = NA))
  l <- stats::aggregate(cbind(se_B, se_C) ~ lambda, ls, mean)
  d <- stats::aggregate(cbind(s_B, s_C) ~ lambda, ld, mean)
  c(ratio = sqrt(mean(l$se_C)) / sqrt(mean(l$se_B)), diff = mean(d$s_C) - mean(d$s_B))
}
point <- stat_of(land_se, land_dir)
rmse <- vapply(c("se_B", "se_C", "se_T", "se_F"), function(v) sqrt(mean(stats::aggregate(land_se[[v]], list(land_se$lambda), mean)$x)), numeric(1))
dirs <- vapply(c("s_B", "s_C", "s_T", "s_F"), function(v) mean(stats::aggregate(land_dir[[v]], list(land_dir$lambda), mean)$x), numeric(1))
set.seed(51122)
all_land <- unique(man[man$role == "core", c("landscape_id", "wavelength_class")]); all_land$lambda <- lam(all_land$wavelength_class)
boot <- t(vapply(seq_len(2000), function(b) {
  pick <- unlist(lapply(lambdas, function(l) { x <- all_land$landscape_id[all_land$lambda == l]; x[sample.int(length(x), length(x), TRUE)] }))
  ls <- land_se[match(pick, land_se$landscape_id), ]; ls <- ls[!is.na(ls$landscape_id), ]
  ld <- land_dir[match(pick, land_dir$landscape_id), ]; ld <- ld[!is.na(ld$landscape_id), ]
  stat_of(ls, ld)
}, numeric(2)))
valid <- is.finite(boot[, 1]) & is.finite(boot[, 2])
ci <- if (mean(valid) >= 0.95) apply(boot[valid, , drop = FALSE], 2, stats::quantile, c(0.025, 0.975)) else NULL
per_lambda <- do.call(rbind, lapply(lambdas, function(l) data.frame(lambda = l,
  landscapes = sum(all_land$lambda == l), with_D = length(unique(D$landscape_id[D$lambda == l])),
  with_edges = length(unique(eD$landscape_id[eD$lambda == l])),
  rmse_B = sqrt(mean(land_se$se_B[land_se$lambda == l])), rmse_C = sqrt(mean(land_se$se_C[land_se$lambda == l])),
  dir_B = mean(land_dir$s_B[land_dir$lambda == l]), dir_C = mean(land_dir$s_C[land_dir$lambda == l]))))
reg <- do.call(rbind, lapply(ok, function(e) data.frame(level_error = e$regression$level_error,
  manual = e$regression$manual_B_vs_predict, c0 = e$regression$C0_vs_B_all, nodes = isTRUE(e$regression$nodes_non_D_identical))))
reg_pass <- all(reg$level_error <= 1e-10, na.rm = TRUE) && all(reg$manual <= 1e-12, na.rm = TRUE) && all(reg$c0 <= 1e-12) && all(reg$nodes)
cond <- c(fit_rate_ge_0.95 = fit_rate >= 0.95,
          D_landscapes_ge_10 = all(per_lambda$with_D >= 10), edge_landscapes_ge_5 = all(per_lambda$with_edges >= 5),
          ratio_le_0.95 = isTRUE(point[["ratio"]] <= 0.95), ratio_upper_lt_1 = !is.null(ci) && ci[2, "ratio"] < 1,
          direction_gt_0 = isTRUE(point[["diff"]] > 0), direction_lower_gt_0 = !is.null(ci) && ci[1, "diff"] > 0,
          regression = reg_pass)
verdict <- if (!all(is.finite(point))) "不可评估（缺整档 λ）" else if (all(cond)) "通过：新 GRF 景观的原生域外已见节点点预测改善" else
  if (cond[["ratio_le_0.95"]] && cond[["ratio_upper_lt_1"]] && !(cond[["direction_gt_0"]] && cond[["direction_lower_gt_0"]]))
    "误差改善、方向未证实" else "未通过"
stress_D <- NODES[NODES$category == "D" & NODES$role == "stress", ]
stress <- if (nrow(stress_D)) do.call(rbind, lapply(split(stress_D, list(stress_D$scenario, stress_D$lambda), drop = TRUE), function(d)
  data.frame(scenario = d$scenario[1], lambda = d$lambda[1], n_D = nrow(d), rmse_B = sqrt(mean((d$B - d$truth)^2)),
             rmse_C = sqrt(mean((d[[a_col]] - d$truth)^2))))) else NULL
# other groups (reported only; outside D every method is B)
grp_rmse <- function(df, col) {
  if (!nrow(df)) return(NA_real_)
  df$se <- (df[[col]] - df$truth)^2
  a <- stats::aggregate(se ~ dataset_id + landscape_id + lambda, df, mean)
  b <- stats::aggregate(se ~ landscape_id + lambda, a, mean)
  sqrt(mean(stats::aggregate(se ~ lambda, b, mean)$se))
}
CN <- NODES[NODES$role == "core", ]
groups <- data.frame(group = c("major", "domain_minor", "all_d0_B", paste0("all_d0_", a_col)),
                     rmse = c(grp_rmse(CN[CN$category == "major", ], "B"), grp_rmse(CN[CN$category == "domain_minor", ], "B"),
                              grp_rmse(CN, "B"), grp_rmse(CN, a_col)))
utils::write.table(groups, file.path(dir, "other_groups.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
out <- list(verdict = verdict, alpha = alpha, conditions = as.list(cond), fit_rate = fit_rate, point = as.list(point),
            ci = if (is.null(ci)) NULL else list(ratio = ci[, "ratio"], diff = ci[, "diff"]), valid_replicates = mean(valid),
            rmse = as.list(rmse), rmse_abs_diff_C_minus_B = rmse[["se_C"]] - rmse[["se_B"]], direction = as.list(dirs),
            n_D = nrow(D), n_edges = nrow(eD), n_core_ok = sum(core_ids %in% names(ok)), n_core = length(core_ids),
            fallback_reasons = as.list(table(D$reason, useNA = "ifany")))
dir.create(dir, showWarnings = FALSE)
writeLines(jsonlite::toJSON(out, auto_unbox = TRUE, pretty = TRUE, digits = 8), file.path(dir, "verdict.json"))
utils::write.table(per_lambda, file.path(dir, "per_lambda.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
if (!is.null(stress)) utils::write.table(stress, file.path(dir, "stress.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
cat("P2 confirmation:", verdict, "\n"); str(out[-1]); print(per_lambda)
