# Step 11.1-11.2: rebuild the landscape-level table of the OLD P2 confirmation
# from its per-dataset evaluation records (read only), with the frozen OLD
# definitions (scripts/p2_confirm_aggregate.R of the OLD run): native D,
# B / C1 (alpha 1) / T / Freq, edges between two observed karyotypes one copy
# apart with at least one end in D, true ties dropped, predicted |diff| < 1e-12
# scores 0.5; dataset -> landscape -> lambda; lambdas equal.
#   Rscript scripts/s11_p2_rebuild.R        (run in the run folder)
# Writes p2_design/historical_landscapes.tsv, p2_design/historical_checks.tsv
old <- "../p1_p2_20261121_2328/p2/confirm"
man <- utils::read.delim(file.path(old, "dataset_manifest.tsv"), stringsAsFactors = FALSE)
ev <- lapply(list.files(file.path(old, "eval"), pattern = "\\.rds$", full.names = TRUE), readRDS)
names(ev) <- vapply(ev, function(e) e$dataset_id, character(1))
fs <- lapply(list.files(file.path(old, "fit_status"), pattern = "\\.rds$", full.names = TRUE), readRDS)
conv <- stats::setNames(vapply(fs, function(s) as.integer(s$convergence), 1L), vapply(fs, function(s) s$dataset_id, ""))
lam <- function(w) as.numeric(sub("^w", "", w))
ok <- ev[vapply(ev, function(e) identical(e$status, "ok"), logical(1))]
NODES <- do.call(rbind, lapply(ok, function(e) { n <- e$nodes
  n$dataset_id <- e$dataset_id; n$landscape_id <- e$landscape_id; n$lambda <- lam(e$wavelength_class); n$role <- e$role; n }))
EDGES <- do.call(rbind, lapply(ok, function(e) if (is.null(e$edges)) NULL else
  cbind(dataset_id = e$dataset_id, landscape_id = e$landscape_id, lambda = lam(e$wavelength_class), role = e$role,
        e$edges, stringsAsFactors = FALSE)))
D <- NODES[NODES$category == "D" & NODES$role == "core", ]
D$se_B <- (D$B - D$truth)^2; D$se_C <- (D$C1.00 - D$truth)^2; D$se_T <- (D$T - D$truth)^2; D$se_F <- (D$Freq - D$truth)^2
D$conv <- conv[D$dataset_id]
eA <- EDGES[EDGES$role == "core" & (EDGES$cat_from == "D" | EDGES$cat_to == "D"), ]
true_ties <- sum(eA$dt == 0)
eD <- eA[eA$dt != 0, ]
sc <- function(dp, dt) { dp[abs(dp) < 1e-12] <- 0; ifelse(dp == 0, 0.5, as.numeric(sign(dp) == sign(dt))) }
eD$s_B <- sc(eD$dp_B, eD$dt); eD$s_C <- sc(eD$dp_C1.00, eD$dt); eD$s_T <- sc(eD$dp_T, eD$dt); eD$s_F <- sc(eD$dp_Freq, eD$dt)
eD$tie_B <- abs(eD$dp_B) < 1e-12; eD$tie_C <- abs(eD$dp_C1.00) < 1e-12; eD$tie_T <- abs(eD$dp_T) < 1e-12
eD$conv <- conv[eD$dataset_id]
core <- man[man$role == "core", ]
land <- unique(core[, c("landscape_id", "wavelength_class")]); land$lambda <- lam(land$wavelength_class)
per_land <- function(Dx, ex, ds_ok) {
  a <- if (nrow(Dx)) stats::aggregate(cbind(se_B, se_C, se_T, se_F) ~ dataset_id + landscape_id, Dx, mean) else NULL
  b <- if (!is.null(a)) stats::aggregate(cbind(se_B, se_C, se_T, se_F) ~ landscape_id, a, mean) else NULL
  c1 <- if (nrow(ex)) stats::aggregate(cbind(s_B, s_C, s_T, s_F) ~ dataset_id + landscape_id, ex, mean) else NULL
  d1 <- if (!is.null(c1)) stats::aggregate(cbind(s_B, s_C, s_T, s_F) ~ landscape_id, c1, mean) else NULL
  out <- land
  out$core_ok <- vapply(out$landscape_id, function(l) sum(core$landscape_id == l & core$dataset_id %in% ds_ok), 0L)
  out$datasets_with_D <- vapply(out$landscape_id, function(l) if (is.null(a)) 0L else sum(a$landscape_id == l), 0L)
  out$datasets_with_edges <- vapply(out$landscape_id, function(l) if (is.null(c1)) 0L else sum(c1$landscape_id == l), 0L)
  out$n_D <- vapply(out$landscape_id, function(l) sum(Dx$landscape_id == l), 0L)
  out$n_edges <- vapply(out$landscape_id, function(l) sum(ex$landscape_id == l), 0L)
  for (v in c("se_B", "se_C", "se_T", "se_F")) out[[sub("se_", "mse_", v)]] <- if (is.null(b)) NA else b[[v]][match(out$landscape_id, b$landscape_id)]
  for (v in c("s_B", "s_C", "s_T", "s_F")) out[[sub("s_", "dir_", v)]] <- if (is.null(d1)) NA else d1[[v]][match(out$landscape_id, d1$landscape_id)]
  out
}
all_ok <- names(ok)
conv_ok <- names(conv)[conv == 0L]
H_all <- per_land(D, eD, all_ok); H_all$subset <- "all scorable"
H_conv <- per_land(D[D$conv %in% 0L, ], eD[eD$conv %in% 0L, ], intersect(all_ok, conv_ok)); H_conv$subset <- "passed the scale-optimisation check"
H <- rbind(H_all, H_conv)
H$ties_pred_B <- NA; H$ties_pred_T <- NA
for (l in unique(H$landscape_id)) {
  H$ties_pred_B[H$landscape_id == l & H$subset == "all scorable"] <- sum(eD$tie_B[eD$landscape_id == l])
  H$ties_pred_T[H$landscape_id == l & H$subset == "all scorable"] <- sum(eD$tie_T[eD$landscape_id == l])
}
H$fallback_D <- vapply(H$landscape_id, function(l) sum(D$landscape_id == l & !(D$reason %in% c("", NA))), 0L)
H$core_conv1 <- vapply(H$landscape_id, function(l) sum(core$landscape_id == l & conv[core$dataset_id] %in% 1L), 0L)
utils::write.table(H, "p2_design/historical_landscapes.tsv", sep = "\t", quote = FALSE, row.names = FALSE)

## ---- checks against the OLD verdict ----
lam_mean <- function(x, v) mean(stats::aggregate(x[[v]], list(x$lambda), mean, na.rm = TRUE)$x)
A <- H_all
ratio <- sqrt(lam_mean(A[is.finite(A$mse_C), ], "mse_C")) / sqrt(lam_mean(A[is.finite(A$mse_B), ], "mse_B"))
dirdiff <- lam_mean(A[is.finite(A$dir_C), ], "dir_C") - lam_mean(A[is.finite(A$dir_B), ], "dir_B")
TB <- lam_mean(A[is.finite(A$dir_T), ], "dir_T") - lam_mean(A[is.finite(A$dir_B), ], "dir_B")
sm <- A[A$lambda %in% c(1.2, 1.6) & is.finite(A$mse_B), ]
h2 <- sqrt(mean(stats::aggregate(sm$mse_C, list(sm$lambda), mean)$x)) / sqrt(mean(stats::aggregate(sm$mse_B, list(sm$lambda), mean)$x))
v <- jsonlite::fromJSON(file.path(old, "verdict.json"))
chk <- data.frame(item = c("landscapes", "lambda classes", "core datasets", "stress datasets", "core scorable", "native D nodes",
                           "scorable edges", "true ties dropped", "C1/B RMSE ratio (5 lambdas)", "C1-B direction (5 lambdas)",
                           "T direction", "B direction", "T-B direction (H1 statistic, seen data)", "C1/B RMSE ratio lambda 1.2+1.6 (H2 statistic, seen data)",
                           "core convergence 0", "core convergence 1"),
  expected = c(100, 5, 800, 200, 800, v$n_D, v$n_edges, NA, v$point$ratio, v$point$diff, v$direction$s_T, v$direction$s_B, NA, NA, 583, 217),
  observed = c(nrow(land), length(unique(land$lambda)), nrow(core), sum(man$role == "stress"), sum(core$dataset_id %in% all_ok),
               nrow(D), nrow(eD), true_ties, ratio, dirdiff, lam_mean(A[is.finite(A$dir_T), ], "dir_T"),
               lam_mean(A[is.finite(A$dir_B), ], "dir_B"), TB, h2, sum(conv[core$dataset_id] == 0L), sum(conv[core$dataset_id] == 1L)))
chk$difference <- abs(chk$observed - chk$expected)
utils::write.table(chk, "p2_design/historical_checks.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
print(chk)
