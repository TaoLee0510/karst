# Step 04.6 (local): scores of the alfak development panel (K, N, P, ALFAK) from
# results/p1_alfak/collect (p1_collect.R with COLLECT_MODE=panel) and the RED fit /
# forecast status files pulled to results/p1_alfak/{fits,inputs}.
#   Rscript scripts/p1a_score.R
# Rows: every eligible main and long target of the 21 panel origins (TTR inventory);
# pi: the TTR fold pi of the row's source (the same for all arms). Main table: main
# rows where all four arms score; also every K-ALFAK pairable row and both fallbacks
# (common: an arm missing -> every arm of the row P; per method: the missing arm P).
# Output p1_alfak/{paired_scores, summary, method_status, historical_vs_rebuilt, group_contributions}.tsv
TTR <- "../two_timepoint_reliability_20261122_152133"; OLD <- "../p1_p2_20261121_2328"
panel <- utils::read.delim("p1_alfak/panel.tsv", stringsAsFactors = FALSE); panel <- panel[panel$chosen, ]
ft <- utils::read.delim(file.path(TTR, "p1", "inventory", "future_targets.tsv"), stringsAsFactors = FALSE)
ft <- ft[ft$traj_id %in% panel$traj_id & ft$target_status == "ok" & ft$window %in% c("main", "long"), ]
folds <- utils::read.delim("inputs/ttr_folds.tsv", stringsAsFactors = FALSE)
ins_ttr <- utils::read.delim(file.path(TTR, "p1", "scores", "instances.tsv"), stringsAsFactors = FALSE)
old_is <- utils::read.delim(file.path(OLD, "p1", "instance_scores.tsv"), stringsAsFactors = FALSE)
hmean <- function(df, value) {
  df <- df[is.finite(df[[value]]), ]
  if (!nrow(df)) return(list(overall = NA_real_, by_source = numeric(0), n_targets = 0L, n_sources = 0L, n_rows = 0L))
  tgt <- stats::aggregate(df[[value]], list(source = df$source, target_uid = df$target_uid), mean)
  s <- stats::aggregate(tgt$x, list(source = tgt$source), mean)
  list(overall = mean(s$x), by_source = stats::setNames(s$x, s$source), n_targets = nrow(tgt), n_sources = nrow(s), n_rows = nrow(df))
}
stratum <- function(d) ifelse(d <= 15, "(0,15]", ifelse(d <= 30, "(15,30]", ifelse(d <= 60, "(30,60]", ">60")))
col <- lapply(list.files("results/p1_alfak/collect", pattern = "\\.rds$", full.names = TRUE), readRDS)
names(col) <- vapply(col, function(x) x$traj_id, character(1))
ms <- c("K", "N", "A", "P")
fc <- function(t, m, b = "all") if (m == "P") t$P else t$forecast[[m]][[b]]
rows <- list(); grp <- list()
for (i in seq_len(nrow(ft))) {
  r <- ft[i, ]; c <- col[[r$traj_id]]; pi <- folds$pi[folds$source == r$source]
  t <- if (is.null(c)) NULL else Filter(function(z) z$target_uid == r$target_uid, c$targets)
  t <- if (length(t)) t[[1]] else NULL
  sc <- function(m, b = "all") { if (is.null(t)) return(NA_real_); f <- fc(t, m, b); if (is.null(f)) return(NA_real_)
    QE <- (1 - pi) * (0.99 * f$q + 0.01 / c$nE); QO <- pi + (1 - pi) * 0.99 * f$u
    (sum(t$yE * log(QE)) + (if (t$y_other > 0) t$y_other * log(QO) else 0)) / t$cells }
  mj <- function(m) { if (is.null(t)) return(c(NA, NA, NA)); f <- fc(t, m); if (is.null(f) || !length(f$q_major)) return(c(NA, NA, NA))
    Q <- (1 - pi) * (0.99 * f$q_major + 0.01 / c$nE); o <- t$y_major / t$cells; c(mean(abs(Q - o)), abs(sum(Q) - sum(o)), sum(Q) - sum(o)) }
  S <- vapply(ms, sc, 0); M <- sapply(ms, mj)
  key <- paste(r$traj_id, r$target_uid, sep = "|")
  tvv <- if (is.null(t)) rep(NA_real_, 6) else (1 - pi) * 0.99 * t$tv[c("KN", "AK", "AN", "K1K2", "N1N2", "A1A2")]
  rows[[i]] <- data.frame(key = key, traj_id = r$traj_id, source = r$source, target_uid = r$target_uid, days = r$horizon_days,
    window = r$window, stratum = stratum(r$horizon_days), pi = pi, cells = if (is.null(t)) NA else t$cells,
    S_K = S[["K"]], S_N = S[["N"]], S_A = S[["A"]], S_P = S[["P"]],
    S_K_b1 = sc("K", "b1"), S_K_b2 = sc("K", "b2"), S_N_b1 = sc("N", "b1"), S_N_b2 = sc("N", "b2"), S_A_b1 = sc("A", "b1"), S_A_b2 = sc("A", "b2"),
    TVQ_KN = tvv[1], TVQ_AK = tvv[2], TVQ_AN = tvv[3], TVQ_K1K2 = tvv[4], TVQ_N1N2 = tvv[5], TVQ_A1A2 = tvv[6],
    MAE_K = M[1, "K"], MAE_N = M[1, "N"], MAE_A = M[1, "A"], MAE_P = M[1, "P"], TOT_K = M[2, "K"], TOT_N = M[2, "N"], TOT_A = M[2, "A"],
    TOT_P = M[2, "P"], BIAS_K = M[3, "K"], BIAS_N = M[3, "N"], BIAS_A = M[3, "A"],
    hist_S_K = ins_ttr$S_K[match(key, ins_ttr$key)], hist_S_N = ins_ttr$S_N[match(key, ins_ttr$key)], hist_S_P = ins_ttr$S_P[match(key, ins_ttr$key)],
    hist_S_A = old_is$S_A[match(key, old_is$key)], stringsAsFactors = FALSE)
  if (!is.null(t)) for (pr in list(c("K", "A"), c("N", "A"), c("K", "N"), c("N", "P"))) {
    fx <- fc(t, pr[1]); fy <- fc(t, pr[2]); if (is.null(fx) || is.null(fy)) next
    Qx <- (1 - pi) * (0.99 * fx$q + 0.01 / c$nE); Qy <- (1 - pi) * (0.99 * fy$q + 0.01 / c$nE); lr <- t$yE * log(Qx / Qy) / t$cells
    grp[[length(grp) + 1L]] <- data.frame(key = key, source = r$source, target_uid = r$target_uid, window = r$window, comparison = paste(pr, collapse = "-"),
      g1 = sum(lr[t$label_grp == 1]), g2 = sum(lr[t$label_grp == 2]), g3 = sum(lr[t$label_grp %in% 3:4]),
      g4 = if (t$y_other > 0) t$y_other * log((pi + (1 - pi) * 0.99 * fx$u) / (pi + (1 - pi) * 0.99 * fy$u)) / t$cells else 0)
  }
}
PS <- do.call(rbind, rows); GC <- do.call(rbind, grp)
utils::write.table(PS, "p1_alfak/paired_scores.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
utils::write.table(GC, "p1_alfak/group_contributions.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
M <- PS[PS$window == "main", ]
all4 <- M[is.finite(M$S_K) & is.finite(M$S_N) & is.finite(M$S_A) & is.finite(M$S_P), ]
pairKA <- M[is.finite(M$S_K) & is.finite(M$S_A), ]
dd <- function(d, a, b) { d$v <- d[[a]] - d[[b]]; h <- hmean(d, "v"); c(value = h$overall, rows = h$n_rows, targets = h$n_targets, sources = h$n_sources,
  sources_positive = sum(h$by_source > 0), min_source = if (length(h$by_source)) min(h$by_source) else NA, max_source = if (length(h$by_source)) max(h$by_source) else NA) }
fbc <- M; miss <- !(is.finite(M$S_K) & is.finite(M$S_N) & is.finite(M$S_A))
for (m in c("S_K", "S_N", "S_A")) fbc[[m]][miss] <- M$S_P[miss]
fbm <- M; for (m in c("S_K", "S_N", "S_A")) fbm[[m]] <- ifelse(is.finite(M[[m]]), M[[m]], M$S_P)
cmp <- list(c("S_K", "S_A"), c("S_N", "S_A"), c("S_K", "S_N"), c("S_N", "S_P"), c("S_A", "S_P"), c("S_K", "S_P"),
            c("S_K_b1", "S_A_b1"), c("S_K_b2", "S_A_b2"), c("S_N_b1", "S_A_b1"), c("S_N_b2", "S_A_b2"),
            c("MAE_A", "MAE_K"), c("MAE_A", "MAE_N"), c("MAE_N", "MAE_K"), c("TOT_A", "TOT_K"), c("TOT_N", "TOT_K"))
sm <- list()
for (cm in cmp) for (set in c("four arms (main)", "K-ALFAK pairable (main)", "common fallback (all selected main rows)", "per-method fallback (all selected main rows)")) {
  d <- switch(set, "four arms (main)" = all4, "K-ALFAK pairable (main)" = pairKA, "common fallback (all selected main rows)" = fbc,
              "per-method fallback (all selected main rows)" = fbm)
  ka <- paste(cm, collapse = ",") %in% c("S_K,S_A", "S_K_b1,S_A_b1", "S_K_b2,S_A_b2", "MAE_A,MAE_K", "TOT_A,TOT_K")
  if (startsWith(set, "K-ALFAK") && !ka) next
  if (grepl("fallback", set) && !(cm[1] %in% c("S_K", "S_N", "S_A"))) next
  v <- dd(d, cm[1], cm[2])
  sm[[length(sm) + 1L]] <- data.frame(comparison = paste(sub("^S_", "", cm[1]), "-", sub("^S_", "", cm[2])), set = set, t(v))
}
SM <- do.call(rbind, sm)
tvq <- function(v) stats::median(all4[[v]], na.rm = TRUE)
SM2 <- data.frame(item = c("TV_Q(K,N) median", "TV_Q(ALFAK,K) median", "TV_Q(ALFAK,N) median", "TV_Q(K1,K2) median", "TV_Q(N1,N2) median", "TV_Q(A1,A2) median"),
                  value = c(tvq("TVQ_KN"), tvq("TVQ_AK"), tvq("TVQ_AN"), tvq("TVQ_K1K2"), tvq("TVQ_N1N2"), tvq("TVQ_A1A2")))
utils::write.table(SM, "p1_alfak/summary.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
utils::write.table(SM2, "p1_alfak/summary_tv.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
gsum <- do.call(rbind, lapply(unique(GC$comparison), function(cm) { d <- GC[GC$comparison == cm & GC$window == "main" & GC$key %in% all4$key, ]
  data.frame(comparison = cm, rows = nrow(d), g1_major = hmean(d, "g1")$overall, g2_C_seen = hmean(d, "g2")$overall,
             g3_not_in_C = hmean(d, "g3")$overall, g4_OTHER = hmean(d, "g4")$overall) }))
utils::write.table(gsum, "p1_alfak/group_contributions_summary.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
# method status and regression against history
st <- list(); reg <- list()
for (id in panel$traj_id) {
  for (m in c("K", "ALFAK")) { f <- file.path("results/p1_alfak/fits", id, paste0("status_", m, ".rds"))
    s <- if (file.exists(f)) readRDS(f) else list(status = "missing")
    seeds <- if (!is.null(col[[id]]) && length(col[[id]]$targets)) col[[id]]$targets[[1]]$seed_status[[if (m == "ALFAK") "A" else "K"]] else rep("missing", 10)
    st[[length(st) + 1L]] <- data.frame(traj_id = id, source = panel$source[panel$traj_id == id], method = m, fit_status = s$status,
      message = if (is.null(s$message) || is.na(s$message)) "" else substr(s$message, 1, 120),
      fit_seconds = if (is.null(s$fit_seconds)) NA else s$fit_seconds, export_or_align_seconds = if (!is.null(s$export_seconds)) s$export_seconds else if (!is.null(s$align_seconds)) s$align_seconds else NA,
      peak_mb = if (is.null(s$peak_mb)) NA else s$peak_mb, n_E = if (is.null(s$n_E)) NA else s$n_E, n_orig = if (is.null(s$n_orig)) NA else s$n_orig,
      share_kriging = if (is.null(s$share_kriging)) NA else s$share_kriging, agreement = if (is.null(s$agreement)) NA else s$agreement,
      seeds_valid_first_target = sum(seeds == "ok")) }
  sk <- file.path("results/p1_alfak/fits", id, "status_K.rds")
  if (file.exists(sk)) { s <- readRDS(sk); g <- s$regression
    reg[[length(reg) + 1L]] <- data.frame(traj_id = id, times_equal_ttr = g$times_equal_ttr, A_counts_equal_ttr = g$A_counts_equal_ttr,
      C_counts_equal_ttr = g$C_counts_equal_ttr, E_set_equal_ttr = g$E_set_equal_ttr, E_order_equal_ttr = g$E_order_equal_ttr,
      rows_rebuilt = g$rows_rebuilt, rows_raw = g$rows_raw, old_fit_found = isTRUE(g$old_fitness_found),
      old_mean_max_abs_diff = if (is.null(g$old_mean_max_abs_diff)) NA else g$old_mean_max_abs_diff,
      old_N_const_diff = if (is.null(g$old_N_const_diff)) NA else g$old_N_const_diff, fit_status = s$status) }
}
ST <- do.call(rbind, st); RG <- do.call(rbind, reg)
sc_reg <- data.frame(traj_id = M$traj_id, key = M$key, dK = M$S_K - M$hist_S_K, dN = M$S_N - M$hist_S_N, dP = M$S_P - M$hist_S_P, dA = M$S_A - M$hist_S_A)
RG <- merge(RG, stats::aggregate(cbind(max_abs_dS_K = abs(dK), max_abs_dS_N = abs(dN), max_abs_dS_P = abs(dP), max_abs_dS_A_vs_old_extend = abs(dA)) ~ traj_id,
                                 sc_reg, function(v) if (all(is.na(v))) NA else max(v, na.rm = TRUE), na.action = na.pass), by = "traj_id", all.x = TRUE)
utils::write.table(ST, "p1_alfak/method_status.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
utils::write.table(RG, "p1_alfak/historical_vs_rebuilt.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
print(SM, row.names = FALSE); print(SM2); print(gsum); print(table(ST$method, ST$fit_status))
