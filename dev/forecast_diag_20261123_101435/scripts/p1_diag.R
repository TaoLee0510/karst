# Steps 02-03 (local): distribution distances of K and N, group contributions,
# major-karyotype metrics, strata, fallbacks and the major decision, from
# results/p1_salehi/collect (RED p1_collect.R output) and p1_salehi/rows.tsv (step 01).
#   Rscript scripts/p1_diag.R
# Score scale Q_k = (1 - pi)(0.99 q_k + 0.01/|E|), Q_OTHER = pi + (1 - pi) 0.99 u, fold pi
# of the row's source. Hierarchy: rows -> targets -> sources, equal weights.
# Outputs p1_salehi/{tv_by_task, tv_by_source_horizon, group_contributions, group_probabilities,
# ploidy, major_by_source, input_horizon, fallback, loso, checks}.tsv, major_decision.json, tv_by_source.pdf
suppressPackageStartupMessages(library(jsonlite))
R <- utils::read.delim("p1_salehi/rows.tsv", stringsAsFactors = FALSE)
col <- lapply(list.files("results/p1_salehi/collect", pattern = "\\.rds$", full.names = TRUE), readRDS)
names(col) <- vapply(col, function(x) x$traj_id, character(1))
stratum <- function(d) ifelse(d <= 15, "(0,15]", ifelse(d <= 30, "(15,30]", ifelse(d <= 60, "(30,60]", ">60")))
hmean <- function(df, value) {
  df <- df[is.finite(df[[value]]), ]
  if (!nrow(df)) return(list(overall = NA_real_, by_source = numeric(0), n_targets = 0L, n_sources = 0L, n_rows = 0L))
  tgt <- stats::aggregate(df[[value]], list(source = df$source, target_uid = df$target_uid), mean)
  s <- stats::aggregate(tgt$x, list(source = tgt$source), mean)
  list(overall = mean(s$x), by_source = stats::setNames(s$x, s$source), n_targets = nrow(tgt), n_sources = nrow(s), n_rows = nrow(df))
}
methods <- c("K", "N", "A", "P")
fc <- function(t, m, b = "all") if (m == "P") t$P else t$forecast[[m]][[b]]
Qof <- function(f, pi, nE) list(QE = (1 - pi) * (0.99 * f$q + 0.01 / nE), QO = pi + (1 - pi) * 0.99 * f$u)
rows <- list(); grp_rows <- list(); gp_rows <- list(); pl_rows <- list(); chk <- list()
for (i in seq_len(nrow(R))) {
  r <- R[i, ]; c <- col[[r$traj_id]]
  t <- Filter(function(z) z$target_uid == r$target_uid, c$targets)
  stopifnot(length(t) == 1L); t <- t[[1]]
  pi <- r$pi; nE <- c$nE; n <- t$cells
  stopifnot(abs(n - r$cells) < 1e-9, abs(t$y_other - r$y_other) < 1e-9)
  nvalid <- vapply(c("K", "N", "A"), function(m) sum(t$seed_status[[m]] == "ok"), numeric(1))
  sc <- function(m, b = "all") { f <- fc(t, m, b); if (is.null(f)) return(NA_real_); Q <- Qof(f, pi, nE)
    (sum(t$yE * log(Q$QE)) + (if (t$y_other > 0) t$y_other * log(Q$QO) else 0)) / n }
  S <- vapply(methods, sc, numeric(1))
  Sb <- c(K_b1 = sc("K", "b1"), N_b1 = sc("N", "b1"), K_b2 = sc("K", "b2"), N_b2 = sc("N", "b2"), A_b1 = sc("A", "b1"), A_b2 = sc("A", "b2"))
  # majors on the Q scale
  maj <- function(m, b = "all") { f <- fc(t, m, b); if (is.null(f) || !length(f$q_major)) return(c(mae = NA_real_, tot_abs = NA_real_, tot_bias = NA_real_))
    Q <- (1 - pi) * (0.99 * f$q_major + 0.01 / nE); o <- t$y_major / n
    c(mae = mean(abs(Q - o)), tot_abs = abs(sum(Q) - sum(o)), tot_bias = sum(Q) - sum(o)) }
  MJ <- sapply(methods, maj); MJb <- sapply(c("K", "N"), function(m) c(b1 = maj(m, "b1")[1], b2 = maj(m, "b2")[1]))
  tvq <- (1 - pi) * 0.99 * t$tv
  flag <- min(t$tv[["K1N1"]], t$tv[["K2N2"]]) > max(t$tv[["K1K2"]], t$tv[["N1N2"]])
  rows[[i]] <- data.frame(key = r$key, traj_id = r$traj_id, source = r$source, target_uid = r$target_uid, days = r$horizon_days,
    stratum = stratum(r$horizon_days), window = r$window, native_two_point = r$native_two_point, shared_AC = c$shared_AC,
    main_pair = r$main_pair, status_K = r$status_K, pi = pi, nE = nE, cells = n,
    valid_K = nvalid[["K"]], valid_N = nvalid[["N"]], valid_A = nvalid[["A"]],
    S_K = S[["K"]], S_N = S[["N"]], S_A = S[["A"]], S_P = S[["P"]], S_K_b1 = Sb[["K_b1"]], S_N_b1 = Sb[["N_b1"]],
    S_K_b2 = Sb[["K_b2"]], S_N_b2 = Sb[["N_b2"]], S_A_b1 = Sb[["A_b1"]], S_A_b2 = Sb[["A_b2"]],
    TVQ_KN = tvq[["KN"]], TVQ_K1K2 = tvq[["K1K2"]], TVQ_N1N2 = tvq[["N1N2"]], TVQ_K1N1 = tvq[["K1N1"]], TVQ_K2N2 = tvq[["K2N2"]],
    TVQ_K1N2 = tvq[["K1N2"]], TVQ_K2N1 = tvq[["K2N1"]], TVQ_AK = tvq[["AK"]], TVQ_AN = tvq[["AN"]], TVQ_A1A2 = tvq[["A1A2"]],
    TV_KN = t$tv[["KN"]], TV_K1K2 = t$tv[["K1K2"]], TV_N1N2 = t$tv[["N1N2"]], TV_AK = t$tv[["AK"]], TV_AN = t$tv[["AN"]],
    TV_KP = t$tv[["KP"]], TV_NP = t$tv[["NP"]],
    flag_KN_beyond_noise = flag,
    TVobsQ_K = t$tv_obs$K[["Q"]], TVobsQ_N = t$tv_obs$N[["Q"]], TVobsQ_A = t$tv_obs$A[["Q"]], TVobsQ_P = t$tv_obs$P[["Q"]],
    TVobs_K = t$tv_obs$K[["raw"]], TVobs_N = t$tv_obs$N[["raw"]], TVobs_A = t$tv_obs$A[["raw"]], TVobs_P = t$tv_obs$P[["raw"]],
    MAE_K = MJ["mae", "K"], MAE_N = MJ["mae", "N"], MAE_A = MJ["mae", "A"], MAE_P = MJ["mae", "P"],
    TOT_K = MJ["tot_abs", "K"], TOT_N = MJ["tot_abs", "N"], TOT_A = MJ["tot_abs", "A"], TOT_P = MJ["tot_abs", "P"],
    BIAS_K = MJ["tot_bias", "K"], BIAS_N = MJ["tot_bias", "N"], BIAS_A = MJ["tot_bias", "A"], BIAS_P = MJ["tot_bias", "P"],
    MAE_K_b1 = MJb[1, "K"], MAE_K_b2 = MJb[2, "K"], MAE_N_b1 = MJb[1, "N"], MAE_N_b2 = MJb[2, "N"],
    n_major = length(c$majors), y_major_frac = sum(t$y_major) / n, stringsAsFactors = FALSE)
  # group contributions (log score) and group probabilities
  gl <- t$label_grp
  for (pr in list(c("K", "N"), c("K", "P"), c("N", "P"), c("A", "K"), c("A", "N"), c("A", "P"))) {
    fx <- fc(t, pr[1]); fy <- fc(t, pr[2]); if (is.null(fx) || is.null(fy)) next
    Qx <- Qof(fx, pi, nE); Qy <- Qof(fy, pi, nE)
    lr <- t$yE * log(Qx$QE / Qy$QE)
    g <- vapply(1:3, function(k) sum(lr[if (k < 3) gl == k else gl %in% 3:4]) / n, numeric(1))
    go <- if (t$y_other > 0) t$y_other * log(Qx$QO / Qy$QO) / n else 0
    tot <- (sum(lr) + (if (t$y_other > 0) t$y_other * log(Qx$QO / Qy$QO) else 0)) / n
    grp_rows[[length(grp_rows) + 1L]] <- data.frame(key = r$key, source = r$source, target_uid = r$target_uid,
      stratum = stratum(r$horizon_days), main_pair = r$main_pair, native_two_point = r$native_two_point, shared_AC = c$shared_AC,
      comparison = paste(pr, collapse = "-"), g1_major = g[1], g2_C_seen = g[2], g3_not_in_C = g[3], g4_OTHER = go,
      total = tot, closure_error = abs(g[1] + g[2] + g[3] + go - (S[[pr[1]]] - S[[pr[2]]])))
  }
  for (m in methods) { f <- fc(t, m); if (is.null(f)) next
    gm <- (1 - pi) * (0.99 * f$g + 0.01 * c$n_grp / nE); QO <- pi + (1 - pi) * 0.99 * f$u
    obs <- c(t$y_grp, t$y_other) / n
    gp_rows[[length(gp_rows) + 1L]] <- data.frame(key = r$key, source = r$source, target_uid = r$target_uid,
      stratum = stratum(r$horizon_days), main_pair = r$main_pair, method = m,
      Q_g1 = gm[1], Q_g2 = gm[2], Q_g3a = gm[3], Q_g3b = gm[4], Q_OTHER = QO, Q_sum = sum(gm) + QO,
      o_g1 = obs[1], o_g2 = obs[2], o_g3a = obs[3], o_g3b = obs[4], o_OTHER = obs[5], raw_g1 = f$g[1], raw_g2 = f$g[2],
      raw_g3a = f$g[3], raw_g3b = f$g[4], raw_u = f$u)
    lowQ <- (1 - pi) * (0.99 * f$q_low + 0.01 * c$n_low / nE)
    highQ <- (1 - pi) * (0.99 * (1 - f$u - f$q_low) + 0.01 * (nE - c$n_low) / nE)
    pl_rows[[length(pl_rows) + 1L]] <- data.frame(key = r$key, source = r$source, target_uid = r$target_uid, main_pair = r$main_pair,
      method = m, Q_low_E = lowQ, Q_high_E = highQ, Q_OTHER = QO, Q_sum = lowQ + highQ + QO,
      o_low_E = t$y_low_E / n, o_high_E = (n - t$y_other - t$y_low_E) / n, o_OTHER = t$y_other / n)
  }
  if (!is.null(c$dense_check) && identical(c$dense_check[["target_uid"]], as.numeric(r$target_uid)))
    chk[[r$traj_id]] <- c$dense_check
}
TB <- do.call(rbind, rows); GC <- do.call(rbind, grp_rows); GP <- do.call(rbind, gp_rows); PL <- do.call(rbind, pl_rows)
DC <- do.call(rbind, chk)
utils::write.table(TB, "p1_salehi/tv_by_task.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
utils::write.table(GC, "p1_salehi/group_contributions.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
utils::write.table(GP, "p1_salehi/group_probabilities.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
utils::write.table(PL, "p1_salehi/ploidy.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
## ---- checks ----
MP <- TB[TB$main_pair & TB$window == "main", ]
checks <- data.frame(
  item = c("main-pair rows", "main-pair rows with 10 valid K and N seeds", "max |S_K - step 01 (TTR collect)|", "max |S_N - step 01|",
           "max |S_P - step 01|", "group closure max error", "group probabilities: max |sum - 1|", "ploidy: max |sum - 1|",
           "dense vs sparse TV (raw), max diff", "dense vs formula TV (Q), max diff", "dense vs sparse TV to observed (Q), max diff",
           "dense Q sums, max |1 - sum|", "dense checks run (trajectories)", "max u of K/N/A forecasts"),
  value = c(nrow(MP), sum(MP$valid_K == 10 & MP$valid_N == 10),
            max(abs(MP$S_K - R$S_K[match(MP$key, R$key)])), max(abs(MP$S_N - R$S_N[match(MP$key, R$key)])),
            max(abs(MP$S_P - R$S_P[match(MP$key, R$key)])), max(GC$closure_error), max(abs(GP$Q_sum - 1)), max(abs(PL$Q_sum - 1)),
            max(abs(DC[, "tv_raw_sparse"] - DC[, "tv_raw_dense"])), max(abs(DC[, "tv_Q_dense"] - DC[, "tv_Q_formula"])),
            max(abs(DC[, "tvobs_Q_sparse"] - DC[, "tvobs_Q_dense"])), max(abs(DC[, "sumQ_dense"] - 1)), nrow(DC),
            max(GP$raw_u[GP$method != "P"])))
checks$pass <- c(checks$value[1] == 328, checks$value[2] == 328, checks$value[3:12] <= 1e-10, checks$value[13] > 0, TRUE)
utils::write.table(checks, "p1_salehi/checks.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
print(checks)
## ---- step 02 summaries ----
q3 <- function(v) stats::quantile(v, c(0.25, 0.5, 0.75), na.rm = TRUE, names = FALSE)
tvs <- list()
for (s in c("all", sort(unique(MP$source)))) for (h in c("all main", "(0,15]", "(15,30]", "(30,60]")) {
  d <- MP[(s == "all" | MP$source == s) & (h == "all main" | MP$stratum == h), ]
  if (!nrow(d)) next
  dd <- d; dd$dKN <- dd$TVobsQ_K - dd$TVobsQ_N; dd$dS <- dd$S_K - dd$S_N
  tvs[[length(tvs) + 1L]] <- data.frame(source = s, stratum = h, rows = nrow(d), targets = nrow(unique(d[, c("source", "target_uid")])),
    sources = length(unique(d$source)), TVQ_KN_q25 = q3(d$TVQ_KN)[1], TVQ_KN_median = q3(d$TVQ_KN)[2], TVQ_KN_q75 = q3(d$TVQ_KN)[3],
    TVQ_K1K2_median = q3(d$TVQ_K1K2)[2], TVQ_N1N2_median = q3(d$TVQ_N1N2)[2], TVQ_K1N1_median = q3(d$TVQ_K1N1)[2],
    TVQ_cross_median = q3(c(d$TVQ_K1N2, d$TVQ_K2N1))[2], share_beyond_noise = mean(d$flag_KN_beyond_noise),
    TV_KN_raw_median = q3(d$TV_KN)[2], TVobsQ_K_median = q3(d$TVobsQ_K)[2], TVobsQ_N_median = q3(d$TVobsQ_N)[2],
    TVobsQ_P_median = q3(d$TVobsQ_P)[2], TVobsQ_K_minus_N = hmean(dd, "dKN")$overall, score_K_minus_N = hmean(dd, "dS")$overall)
}
TS <- do.call(rbind, tvs)
utils::write.table(TS, "p1_salehi/tv_by_source_horizon.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
grDevices::pdf("p1_salehi/tv_by_source.pdf", width = 9, height = 5)
graphics::par(mar = c(7, 4.5, 3, 1))
src <- sort(unique(MP$source)); pos <- seq_along(src)
graphics::plot(NA, xlim = c(0.5, length(src) + 0.5), ylim = c(0, max(MP$TVQ_KN, MP$TVQ_K1K2, MP$TVQ_N1N2, na.rm = TRUE)), xaxt = "n",
               xlab = "", ylab = "TV on the score scale Q", main = "K vs N full-distribution distance per task (main pairing, 328 rows)")
graphics::axis(1, at = pos, labels = paste0(src, "\n(", as.integer(table(MP$source)[src]), " rows)"), las = 1, padj = 0.5)
for (j in pos) { d <- MP[MP$source == src[j], ]
  graphics::points(rep(j - 0.15, nrow(d)) + stats::runif(nrow(d), -0.07, 0.07), d$TVQ_KN, pch = 16, col = grDevices::adjustcolor("#1f77b4", 0.6), cex = 0.7)
  graphics::points(rep(j + 0.15, nrow(d)) + stats::runif(nrow(d), -0.07, 0.07), pmax(d$TVQ_K1K2, d$TVQ_N1N2), pch = 16, col = grDevices::adjustcolor("#d62728", 0.6), cex = 0.7) }
graphics::legend("topright", c("TV(K, N), 10 seeds", "max(TV(K1,K2), TV(N1,N2)), half-block noise"), pch = 16, col = c("#1f77b4", "#d62728"), bty = "n")
grDevices::dev.off()
## ---- step 03: groups, majors, strata, fallbacks ----
gsum <- list()
for (cmp in unique(GC$comparison)) for (h in c("all main", "(0,15]", "(15,30]", "(30,60]")) {
  d <- GC[GC$comparison == cmp & GC$main_pair & GC$stratum != ">60" & (h == "all main" | GC$stratum == h), ]
  if (!nrow(d)) next
  v <- vapply(c("g1_major", "g2_C_seen", "g3_not_in_C", "g4_OTHER", "total"), function(k) hmean(d, k)$overall, numeric(1))
  gsum[[length(gsum) + 1L]] <- data.frame(comparison = cmp, stratum = h, rows = nrow(d), targets = nrow(unique(d[, c("source", "target_uid")])),
    sources = length(unique(d$source)), t(v), sum_of_groups = sum(v[1:4]))
}
GS <- do.call(rbind, gsum)
utils::write.table(GS, "p1_salehi/group_contributions_summary.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
MP$dMAE_NK <- MP$MAE_N - MP$MAE_K; MP$dTOT_NK <- MP$TOT_N - MP$TOT_K; MP$dS_KN <- MP$S_K - MP$S_N
MP$dMAE_NK_b1 <- MP$MAE_N_b1 - MP$MAE_K_b1; MP$dMAE_NK_b2 <- MP$MAE_N_b2 - MP$MAE_K_b2
MP$dMAE_PK <- MP$MAE_P - MP$MAE_K; MP$dMAE_PN <- MP$MAE_P - MP$MAE_N
strata <- list(all = rep(TRUE, nrow(MP)), "(0,15]" = MP$stratum == "(0,15]", "(15,30]" = MP$stratum == "(15,30]",
               "(30,60]" = MP$stratum == "(30,60]", native_two_point = MP$native_two_point, with_intermediate = !MP$native_two_point,
               shared_AC = MP$shared_AC, no_shared_AC = !MP$shared_AC)
ih <- list()
for (nm in names(strata)) { d <- MP[strata[[nm]], ]; if (!nrow(d)) next
  tw <- stats::aggregate(d$dMAE_NK, list(source = d$source, target_uid = d$target_uid), mean)
  ih[[length(ih) + 1L]] <- data.frame(stratum = nm, rows = nrow(d), targets = nrow(tw), sources = length(unique(d$source)),
    days = paste(sort(unique(d$days)), collapse = ","),
    MAE_K = hmean(d, "MAE_K")$overall, MAE_N = hmean(d, "MAE_N")$overall, MAE_P = hmean(d, "MAE_P")$overall,
    gain_MAE_N_minus_K = hmean(d, "dMAE_NK")$overall, TOT_K = hmean(d, "TOT_K")$overall, TOT_N = hmean(d, "TOT_N")$overall,
    TOT_P = hmean(d, "TOT_P")$overall, gain_TOT_N_minus_K = hmean(d, "dTOT_NK")$overall,
    BIAS_K = hmean(d, "BIAS_K")$overall, BIAS_N = hmean(d, "BIAS_N")$overall, BIAS_P = hmean(d, "BIAS_P")$overall,
    score_K_minus_N = hmean(d, "dS_KN")$overall,
    targets_K_better_MAE = sum(tw$x > 1e-12), targets_tie = sum(abs(tw$x) <= 1e-12), targets_K_worse_MAE = sum(tw$x < -1e-12),
    sources_positive_MAE = sum(hmean(d, "dMAE_NK")$by_source > 0))
}
IH <- do.call(rbind, ih)
utils::write.table(IH, "p1_salehi/input_horizon.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
mbs <- list()
for (s in sort(unique(MP$source))) { d <- MP[MP$source == s, ]
  mbs[[s]] <- data.frame(source = s, rows = nrow(d), targets = length(unique(d$target_uid)), majors_per_row = mean(d$n_major),
    MAE_K = hmean(d, "MAE_K")$overall, MAE_N = hmean(d, "MAE_N")$overall, MAE_P = hmean(d, "MAE_P")$overall,
    gain_MAE_N_minus_K = hmean(d, "dMAE_NK")$overall, TOT_K = hmean(d, "TOT_K")$overall, TOT_N = hmean(d, "TOT_N")$overall,
    BIAS_K = hmean(d, "BIAS_K")$overall, BIAS_N = hmean(d, "BIAS_N")$overall, score_K_minus_N = hmean(d, "dS_KN")$overall,
    gain_MAE_b1 = hmean(d, "dMAE_NK_b1")$overall, gain_MAE_b2 = hmean(d, "dMAE_NK_b2")$overall) }
MBS <- do.call(rbind, mbs)
utils::write.table(MBS, "p1_salehi/major_by_source.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
# fallbacks over all 440 main rows: common (both K and N -> P where either is missing) and per method
AM <- TB[TB$window == "main", ]
fb <- function(v, p) ifelse(is.finite(v), v, p)
AM$S_K_fbc <- ifelse(is.finite(AM$S_K) & is.finite(AM$S_N), AM$S_K, AM$S_P); AM$S_N_fbc <- ifelse(is.finite(AM$S_K) & is.finite(AM$S_N), AM$S_N, AM$S_P)
AM$S_K_fbm <- fb(AM$S_K, AM$S_P); AM$S_N_fbm <- fb(AM$S_N, AM$S_P)
AM$MAE_K_fbc <- ifelse(is.finite(AM$MAE_K) & is.finite(AM$MAE_N), AM$MAE_K, AM$MAE_P); AM$MAE_N_fbc <- ifelse(is.finite(AM$MAE_K) & is.finite(AM$MAE_N), AM$MAE_N, AM$MAE_P)
AM$MAE_K_fbm <- fb(AM$MAE_K, AM$MAE_P); AM$MAE_N_fbm <- fb(AM$MAE_N, AM$MAE_P)
AM$d1 <- AM$S_K_fbc - AM$S_N_fbc; AM$d2 <- AM$S_K_fbm - AM$S_N_fbm; AM$d3 <- AM$MAE_N_fbc - AM$MAE_K_fbc; AM$d4 <- AM$MAE_N_fbm - AM$MAE_K_fbm
AM$d5 <- AM$S_N_fbc - AM$S_P
FB <- data.frame(analysis = c("score K-N, common fallback", "score K-N, per-method fallback", "major MAE N-K, common fallback",
                              "major MAE N-K, per-method fallback", "score N-P, common fallback"),
                 rows = nrow(AM), rows_replaced = sum(!(is.finite(AM$S_K) & is.finite(AM$S_N))),
                 targets = nrow(unique(AM[, c("source", "target_uid")])), sources = length(unique(AM$source)),
                 value = c(hmean(AM, "d1")$overall, hmean(AM, "d2")$overall, hmean(AM, "d3")$overall, hmean(AM, "d4")$overall, hmean(AM, "d5")$overall),
                 main_pair_value = c(hmean(MP, "dS_KN")$overall, hmean(MP, "dS_KN")$overall, hmean(MP, "dMAE_NK")$overall, hmean(MP, "dMAE_NK")$overall,
                                     { MP$dNP <- MP$S_N - MP$S_P; hmean(MP, "dNP")$overall }))
utils::write.table(FB, "p1_salehi/fallback.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
lo <- list()
for (s in c("none", sort(unique(MP$source)))) { d <- MP[MP$source != s, ]
  lo[[s]] <- data.frame(dropped = s, sources = length(unique(d$source)), score_K_minus_N = hmean(d, "dS_KN")$overall,
    gain_MAE_N_minus_K = hmean(d, "dMAE_NK")$overall, gain_TOT_N_minus_K = hmean(d, "dTOT_NK")$overall) }
LO <- do.call(rbind, lo)
utils::write.table(LO, "p1_salehi/loso.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
## ---- major decision (protocol 2.3) ----
g_all <- hmean(MP, "dMAE_NK"); g_b1 <- hmean(MP, "dMAE_NK_b1")$overall; g_b2 <- hmean(MP, "dMAE_NK_b2")$overall
g_nat <- hmean(MP[MP$native_two_point, ], "dMAE_NK")$overall
cond <- list(gain_ge_0.005 = g_all$overall >= 0.005, sources_positive_ge_4 = sum(g_all$by_source > 0) >= 4,
             seed_blocks_same_sign = g_b1 > 0 && g_b2 > 0, native_two_point_same_sign = g_nat > 0,
             common_fallback_positive = hmean(AM, "d3")$overall > 0)
decision <- if (all(unlist(cond))) "主要核型点预测值得另立验证" else if (g_all$overall > 0) "局部信号" else "证据不足"
out <- list(rule = "MAE_N - MAE_K >= 0.005 (Q scale, majors equal in a row, rows -> targets -> sources), >= 4/6 sources positive, both seed blocks > 0, native two-point subset > 0, all-eligible common fallback > 0",
            gain_MAE_N_minus_K = g_all$overall, by_source = as.list(g_all$by_source), seed_block_1 = g_b1, seed_block_2 = g_b2,
            native_two_point = g_nat, common_fallback = hmean(AM, "d3")$overall, conditions = cond, decision = decision,
            costs = list(total_mass_abs_err_N_minus_K = hmean(MP, "dTOT_NK")$overall, score_K_minus_N = hmean(MP, "dS_KN")$overall,
                         loso_gain_range = range(LO$gain_MAE_N_minus_K[LO$dropped != "none"])),
            note = "descriptive development line; does not change the P1 verdict (s = 0) and does not unseal Kester")
writeLines(jsonlite::toJSON(out, auto_unbox = TRUE, pretty = TRUE, digits = NA), "p1_salehi/major_decision.json")
print(IH[, c("stratum", "rows", "targets", "sources", "MAE_K", "MAE_N", "gain_MAE_N_minus_K", "TOT_K", "TOT_N", "BIAS_K", "BIAS_N", "score_K_minus_N", "sources_positive_MAE")])
print(GS[GS$stratum == "all main", ]); print(FB); print(LO); cat("decision:", decision, "\n"); str(cond)
print(TS[TS$stratum == "all main", c("source", "rows", "TVQ_KN_median", "TVQ_K1K2_median", "TVQ_N1N2_median", "share_beyond_noise", "TVobsQ_K_minus_N", "score_K_minus_N")])
