# Steps 06-08 (local, after the lock and the RED collect): scores, attribution, MC precision,
# strata, diagnostics and the pre-registered decisions.
#   Rscript scripts/s07_analysis.R [SEED_MAX]        (default 20; seeds 1..SEED_MAX of the random arms)
# Inputs: results/scores/collect/<set>/<id>.rds, results/index/*.rds, results/inventory/*.rds.
# Score of a row: L = [sum_k y_k log Q_k + y_OTHER log Q_OTHER] / n, Q_k = (1 - pi)(0.99 q_k + 0.01/|E|),
# Q_OTHER = pi + (1 - pi) 0.99 u, q the seed mixture (each seed normalised, then averaged).
# Hierarchy: row -> (source, target_uid) -> source, equal weights. G_X = mean[L(K,X) - L(N,X)].
args <- commandArgs(TRUE); SMAX <- if (length(args)) as.integer(args[[1]]) else 20L
dir.create("scores", showWarnings = FALSE); dir.create("attribution", showWarnings = FALSE); dir.create("qa", showWarnings = FALSE)
cfg <- jsonlite::fromJSON("manifest/config.json")
load_col <- function(set) { f <- list.files(file.path("results/scores/collect", set), pattern = "\\.rds$", full.names = TRUE)
  x <- lapply(f, readRDS); names(x) <- vapply(x, function(z) z$traj_id, ""); x }
COL <- list(main = load_col("main"), panel = load_col("panel"))
hm <- function(d, v) { if (is.null(d) || !nrow(d) || is.null(d[[v]])) return(list(o = NA_real_, s = numeric(0), nt = 0L, ns = 0L, nr = 0L)); d <- d[is.finite(d[[v]]), , drop = FALSE]; if (!nrow(d)) return(list(o = NA_real_, s = numeric(0), nt = 0L, ns = 0L, nr = 0L))
  t <- tapply(d[[v]], paste(d$source, d$target_uid), mean); s <- tapply(t, sub(" .*$", "", names(t)), mean)
  list(o = mean(s), s = s, nt = length(t), ns = length(s), nr = nrow(d)) }
stratum <- function(d) ifelse(d <= 15, "(0,15]", ifelse(d <= 30, "(15,30]", ifelse(d <= 60, "(30,60]", ">60")))
rand <- c("AB", "FB", "FL", "AL", "FB_early", "FB_late", "FL_rev")
sc <- function(r, pi, nE, q, u) { QE <- (1 - pi) * (0.99 * q + 0.01 / nE); QO <- pi + (1 - pi) * 0.99 * u
  (sum(r$yE * log(QE)) + (if (r$y_other > 0) r$y_other * log(QO) else 0)) / r$cells }
# mixture of a random arm on a seed set (NULL unless every seed of the set is present and ok)
mixr <- function(a, S) { if (is.null(a) || !length(S)) return(NULL); i <- match(S, a$seeds); if (anyNA(i) || !all(a$ok[i])) return(NULL)
  list(q = colMeans(a$q[i, , drop = FALSE]), u = mean(a$u[i]), g = colMeans(a$g[i, , drop = FALSE]), qmaj = if (ncol(a$qmaj)) colMeans(a$qmaj[i, , drop = FALSE]) else numeric(0)) }
# all row-level scores for one seed set
row_scores <- function(set, S, arms = c(rand, "DA", "DF", "DF_early", "DF_late", "DA_c1", "DF_c1", "DA_m2", "DF_m2")) {
  out <- list()
  for (c in COL[[set]]) for (r in c$rows) {
    rec <- list(set = set, traj_id = c$traj_id, source = c$source, target_uid = r$target_uid, key = r$key, days = r$days, main_pair = r$main_pair,
                shared_AC = c$shared_AC, cells = r$cells, L_P = sc(r, c$pi, c$nE, r$P$q, r$P$u))
    for (ar in arms) for (me in c("K", "N")) {
      f <- if (ar %in% rand) mixr(r$arms[[ar]][[me]], S) else r$det[[ar]][[me]]
      rec[[paste0("L_", me, "_", ar)]] <- if (is.null(f)) NA_real_ else sc(r, c$pi, c$nE, f$q, f$u)
    }
    out[[length(out) + 1L]] <- as.data.frame(rec, stringsAsFactors = FALSE)
  }
  if (!length(out)) return(NULL)
  do.call(rbind, out)
}
six <- c("AB", "DA", "FB", "FL", "AL", "DF")
G_of <- function(D, ar) { D$v <- D[[paste0("L_K_", ar)]] - D[[paste0("L_N_", ar)]]; hm(D, "v") }
contr <- list(delta = c("DA", "AB"), T = c("FB", "AB"), B = c("FL", "FB"), R = c("DF", "FL"), U = c("DA", "DF"), B_auto = c("AL", "AB"),
              T_lowvar = c("FL", "AL"), shift_DF_early = c("DF_early", "DF"), shift_DF_late = c("DF_late", "DF"),
              shift_FB_early = c("FB_early", "FB"), shift_FB_late = c("FB_late", "FB"), closure_DA = c("DA_c1", "DA"), closure_DF = c("DF_c1", "DF"),
              kernel_m2_DA = c("DA_m2", "DA"), kernel_m2_DF = c("DF_m2", "DF"))
rowdiff <- function(D, a, b) (D[[paste0("L_K_", a)]] - D[[paste0("L_N_", a)]]) - (D[[paste0("L_K_", b)]] - D[[paste0("L_N_", b)]])
stat_all <- function(D) {   # every reported statistic on a fixed row set D
  s <- c(); for (ar in c(six, "FB_early", "FB_late", "FL_rev", "DF_early", "DF_late", "DA_c1", "DF_c1", "DA_m2", "DF_m2")) s[paste0("G_", ar)] <- G_of(D, ar)$o
  for (nm in names(contr)) { D$v <- rowdiff(D, contr[[nm]][1], contr[[nm]][2]); s[nm] <- hm(D, "v")$o }
  D$v <- rowdiff(D, "AL", "AB") - rowdiff(D, "FL", "FB"); s["I"] <- hm(D, "v")$o
  for (ar in six) for (me in c("K", "N")) { D$v <- D[[paste0("L_", me, "_", ar)]]; s[paste0("L_", me, "_", ar)] <- hm(D, "v")$o
    D$v <- D[[paste0("L_", me, "_", ar)]] - D$L_P; s[paste0(me, "_minus_P_", ar)] <- hm(D, "v")$o }
  s }
## ---- scores with seeds 1..SMAX and the main row set ----
S_all <- seq_len(SMAX)
M <- row_scores("main", S_all)
M$stratum <- stratum(M$days)
ok6 <- Reduce(`&`, lapply(six, function(ar) is.finite(M[[paste0("L_K_", ar)]]) & is.finite(M[[paste0("L_N_", ar)]])))
M$six_valid <- ok6
MAIN <- M[M$main_pair & ok6, ]
cov <- data.frame(item = c("eligible rows (159)", "historically scorable rows (117)", "origins with a frozen landscape (41)", "rows valid in all six arms (main set)",
                           "sources in the main set", "targets in the main set"),
                  value = c(nrow(M) + 0, sum(M$main_pair), length(COL$main), nrow(MAIN), length(unique(MAIN$source)), nrow(unique(MAIN[, c("source", "target_uid")]))))
for (ar in c(six, "FB_early", "FB_late", "FL_rev", "DF_early", "DF_late", "DA_c1", "DF_c1", "DA_m2", "DF_m2"))
  cov <- rbind(cov, data.frame(item = paste("historical rows valid for", ar, "(K and N)"), value = sum(M$main_pair & is.finite(M[[paste0("L_K_", ar)]]) & is.finite(M[[paste0("L_N_", ar)]]))))
cov$sources <- c(rep(NA, nrow(cov)))
utils::write.table(cov, "attribution/coverage.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
utils::write.table(M, "scores/paired_rows.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
st <- stat_all(MAIN)
## ---- identities ----
ids <- data.frame(item = c("delta - (T + B + R + U), aggregate", "I: (G_AL - G_AB) - (G_FL - G_FB) vs (G_FB - G_AB) - (G_FL - G_AL)",
                           "delta - (T + B + R + U), max over rows"),
                  value = c(st["delta"] - (st["T"] + st["B"] + st["R"] + st["U"]), st["I"] - ((st["G_FB"] - st["G_AB"]) - (st["G_FL"] - st["G_AL"])),
                            max(abs(rowdiff(MAIN, "DA", "AB") - (rowdiff(MAIN, "FB", "AB") + rowdiff(MAIN, "FL", "FB") + rowdiff(MAIN, "DF", "FL") + rowdiff(MAIN, "DA", "DF"))))))
ids$pass <- abs(ids$value) <= 1e-10
## ---- MC precision: delete-one-seed jackknife over seed indices (all rows, arms, methods at once) ----
JK <- lapply(S_all, function(j) { D <- row_scores("main", setdiff(S_all, j), c(rand, "DA", "DF", "DF_early", "DF_late", "DA_c1", "DF_c1", "DA_m2", "DF_m2"))
  D <- D[match(MAIN$key, D$key), ]; D$source <- MAIN$source; D$target_uid <- MAIN$target_uid; stat_all(D) })
JK <- do.call(rbind, JK); n <- nrow(JK)
se <- sqrt((n - 1) / n * colSums(sweep(JK, 2, colMeans(JK))^2))
# the two non-overlapping halves of the seed set (1..SMAX/2 and SMAX/2+1..SMAX); with 20 seeds 1-10 / 11-20
hh <- SMAX %/% 2
halves_sets <- list(h1 = seq_len(hh), h2 = if (hh >= 1) (hh + 1):(2 * hh) else integer(0))
halves <- lapply(list(h1 = seq_len(hh), h2 = if (hh >= 1) (hh + 1):(2 * hh) else integer(0)), function(S) { if (!length(S)) return(NULL)
  D <- row_scores("main", S); D <- D[match(MAIN$key, D$key), ]; D$source <- MAIN$source; D$target_uid <- MAIN$target_uid; stat_all(D) })
## ---- by source, LOSO, horizon, shared endpoints ----
key_stats <- c("delta", "T", "B", "R", "U", "I", "B_auto", "T_lowvar")
bys <- list(); loso <- list(); byh <- list()
for (nm in c(paste0("G_", six), key_stats)) {
  if (nm == "I") MAIN$v <- rowdiff(MAIN, "AL", "AB") - rowdiff(MAIN, "FL", "FB") else if (startsWith(nm, "G_")) { ar <- sub("^G_", "", nm); MAIN$v <- MAIN[[paste0("L_K_", ar)]] - MAIN[[paste0("L_N_", ar)]] } else MAIN$v <- rowdiff(MAIN, contr[[nm]][1], contr[[nm]][2])
  h <- hm(MAIN, "v")
  bys[[nm]] <- data.frame(statistic = nm, source = names(h$s), value = as.numeric(h$s))
  loso[[nm]] <- data.frame(statistic = nm, dropped = c("none", names(h$s)), value = c(h$o, vapply(names(h$s), function(s) hm(MAIN[MAIN$source != s, ], "v")$o, 0)))
  for (z in c("(0,15]", "(15,30]", "(30,60]")) { d <- MAIN[MAIN$stratum == z, ]; hz <- hm(d, "v")
    byh[[paste(nm, z)]] <- data.frame(statistic = nm, stratum = z, value = hz$o, rows = hz$nr, targets = hz$nt, sources = hz$ns, days = paste(sort(unique(d$days)), collapse = ",")) }
  for (z in c(TRUE, FALSE)) { d <- MAIN[MAIN$shared_AC == z, ]; hz <- hm(d, "v")
    byh[[paste(nm, z)]] <- data.frame(statistic = nm, stratum = paste("shared endpoints", z), value = hz$o, rows = hz$nr, targets = hz$nt, sources = hz$ns, days = paste(sort(unique(d$days)), collapse = ",")) }
}
BYS <- do.call(rbind, bys); LOSO <- do.call(rbind, loso); BYH <- do.call(rbind, byh)
utils::write.table(BYS, "scores/by_source.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
utils::write.table(LOSO, "scores/source_leave_one_out.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
utils::write.table(BYH, "scores/by_horizon.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
## ---- contrasts table, MC precision and decisions ----
CT <- data.frame(statistic = names(st), value = as.numeric(st), mc_se = as.numeric(se[names(st)]),
                 half_1 = if (!is.null(halves$h1)) as.numeric(halves$h1[names(st)]) else NA, half_2 = if (!is.null(halves$h2)) as.numeric(halves$h2[names(st)]) else NA)
CT$two_se <- 2 * CT$mc_se; CT$mc_ok <- CT$two_se <= cfg$judgement$mc_target_2se
utils::write.table(CT, "attribution/contrasts.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
utils::write.table(data.frame(statistic = names(se), mc_se = as.numeric(se), two_se = 2 * as.numeric(se), seeds = SMAX,
                              target_two_se = cfg$judgement$mc_target_2se, reached = 2 * as.numeric(se) <= cfg$judgement$mc_target_2se),
                   "attribution/mc_precision.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
dec <- list()
for (nm in key_stats) {
  v <- st[[nm]]; s2 <- 2 * se[[nm]]; bs <- BYS$value[BYS$statistic == nm]; lo <- LOSO$value[LOSO$statistic == nm & LOSO$dropped != "none"]
  h1 <- if (!is.null(halves$h1)) halves$h1[[nm]] else NA; h2 <- if (!is.null(halves$h2)) halves$h2[[nm]] else NA
  cond <- c(coverage = nrow(MAIN) >= cfg$judgement$coverage_rows && length(unique(MAIN$source)) == 6, magnitude = abs(v) >= cfg$judgement$practical,
            halves_same_sign = isTRUE(sign(h1) == sign(v) && sign(h2) == sign(v)), beyond_mc = abs(v) > s2 + cfg$judgement$numeric_budget,
            mc_precision = s2 <= cfg$judgement$mc_target_2se, sources_same_sign = sum(sign(bs) == sign(v)) >= cfg$judgement$sources_same_sign,
            loso_no_flip = all(sign(lo) == sign(v)))
  small <- isTRUE((v + s2 + cfg$judgement$numeric_budget) <= cfg$judgement$practical && (v - s2 - cfg$judgement$numeric_budget) >= -cfg$judgement$practical)
  cond[is.na(cond)] <- FALSE
  label <- if (all(cond)) "稳定贡献" else if (small && cond[["mc_precision"]]) "在本方案精度和实用尺度下差异小" else if (!cond[["mc_precision"]]) "MC 精度不足" else
    if (abs(v) >= cfg$judgement$practical) "局部信号或混合影响" else "信息不足"
  dec[[nm]] <- data.frame(statistic = nm, value = v, two_se = s2, half_1 = h1, half_2 = h2, sources_same_sign = sum(sign(bs) == sign(v)),
                          loso_range = paste(signif(range(lo), 4), collapse = " to "), t(cond), small = small, label = label)
}
DEC <- do.call(rbind, dec)
utils::write.table(DEC, "attribution/decisions.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
## ---- maximal available pairs (supplementary, plan 06.4): each key contrast on the historical rows valid for its own arms ----
mpr <- list()
for (nm in key_stats) {
  need <- if (nm == "I") c("AB", "AL", "FB", "FL") else contr[[nm]]
  f <- function(DD) if (nm == "I") rowdiff(DD, "AL", "AB") - rowdiff(DD, "FL", "FB") else rowdiff(DD, need[1], need[2])
  okp <- Reduce(`&`, lapply(need, function(ar) is.finite(M[[paste0("L_K_", ar)]]) & is.finite(M[[paste0("L_N_", ar)]])))
  D <- M[M$main_pair & okp, ]; D$v <- f(D); h <- hm(D, "v")
  subv <- function(S) { DD <- row_scores("main", S, need); DD <- DD[match(D$key, DD$key), ]; DD$source <- D$source; DD$target_uid <- D$target_uid; DD$v <- f(DD); hm(DD, "v")$o }
  jk <- vapply(S_all, function(j) subv(setdiff(S_all, j)), 0); se_ <- sqrt((length(jk) - 1) / length(jk) * sum((jk - mean(jk))^2))
  h1 <- subv(halves_sets$h1); h2 <- if (length(halves_sets$h2)) subv(halves_sets$h2) else NA
  lo <- vapply(names(h$s), function(sx) hm(D[D$source != sx, ], "v")$o, 0)
  v <- h$o; s2 <- 2 * se_
  cond <- c(coverage = nrow(D) >= cfg$judgement$coverage_rows && h$ns == 6, magnitude = abs(v) >= cfg$judgement$practical,
            halves_same_sign = isTRUE(sign(h1) == sign(v) && sign(h2) == sign(v)), beyond_mc = abs(v) > s2 + cfg$judgement$numeric_budget,
            mc_precision = s2 <= cfg$judgement$mc_target_2se, sources_same_sign = sum(sign(h$s) == sign(v)) >= cfg$judgement$sources_same_sign,
            loso_no_flip = all(sign(lo) == sign(v)))
  cond[is.na(cond)] <- FALSE
  small <- isTRUE((v + s2 + cfg$judgement$numeric_budget) <= cfg$judgement$practical && (v - s2 - cfg$judgement$numeric_budget) >= -cfg$judgement$practical)
  label <- if (all(cond)) "稳定贡献" else if (small && cond[["mc_precision"]]) "在本方案精度和实用尺度下差异小" else if (!cond[["mc_precision"]]) "MC 精度不足" else
    if (abs(v) >= cfg$judgement$practical) "局部信号或混合影响" else "信息不足"
  mpr[[nm]] <- data.frame(statistic = nm, arms = paste(need, collapse = ","), rows = nrow(D), targets = h$nt, sources = h$ns, value = v, two_se = s2, half_1 = h1, half_2 = h2,
                          sources_same_sign = sum(sign(h$s) == sign(v)), by_source = paste(sprintf("%s:%+.3f", names(h$s), h$s), collapse = " "),
                          loso_range = paste(signif(range(lo), 4), collapse = " to "), t(cond), small = small, label = label)
}
MPR <- do.call(rbind, mpr)
utils::write.table(MPR, "attribution/max_pairs.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
## ---- historical regression of AB (seeds 1-10) and the panel ----
M10 <- row_scores("main", 1:10, c("AB")); M10 <- M10[M10$main_pair, ]; M10$stratum <- stratum(M10$days)
M10$KN <- M10$L_K_AB - M10$L_N_AB; M10$NP <- M10$L_N_AB - M10$L_P
reg <- data.frame(item = c("K-N all (-1.419764)", "N-P all (+0.772048)", "K-N (0,15] (-1.414593)", "K-N (15,30] (-2.225376)", "K-N (30,60] (-1.519691)",
                           "N-P (0,15] (+1.079332)", "N-P (15,30] (+0.971221)", "N-P (30,60] (+0.752182)", "rows (117)"),
                  expected = c(-1.419764, 0.772048, -1.414593, -2.225376, -1.519691, 1.079332, 0.971221, 0.752182, 117),
                  value = c(hm(M10, "KN")$o, hm(M10, "NP")$o, hm(M10[M10$stratum == "(0,15]", ], "KN")$o, hm(M10[M10$stratum == "(15,30]", ], "KN")$o,
                            hm(M10[M10$stratum == "(30,60]", ], "KN")$o, hm(M10[M10$stratum == "(0,15]", ], "NP")$o, hm(M10[M10$stratum == "(15,30]", ], "NP")$o,
                            hm(M10[M10$stratum == "(30,60]", ], "NP")$o, sum(is.finite(M10$KN))))
reg$abs_diff <- abs(reg$value - reg$expected); reg$pass <- reg$abs_diff <= c(rep(1e-6, 8), 0)
P10 <- row_scores("panel", 1:10, c("AB")); if (!is.null(P10)) { P10 <- P10[P10$main_pair, ]; P10$KN <- P10$L_K_AB - P10$L_N_AB }
reg <- rbind(reg, data.frame(item = "panel K-N, seeds 1-10, 42 rows (FD -1.648026)", expected = -1.648026, value = hm(P10, "KN")$o, abs_diff = abs(hm(P10, "KN")$o + 1.648026),
                             pass = abs(hm(P10, "KN")$o + 1.648026) <= 1e-6))
PAN <- row_scores("panel", S_all, c("AB", "DA")); if (is.null(PAN)) PAN <- M[0, ] else PAN <- PAN[PAN$main_pair, ]
pan <- data.frame(statistic = c("panel G_AB (seeds 1-20)", "panel G_DA", "panel delta = G_DA - G_AB", "panel rows", "panel sources"),
                  value = c(G_of(PAN, "AB")$o, G_of(PAN, "DA")$o, { PAN$v <- rowdiff(PAN, "DA", "AB"); hm(PAN, "v")$o }, sum(is.finite(PAN$L_K_AB) & is.finite(PAN$L_K_DA)), length(unique(PAN$source))))
## ---- low-variance order sensitivity: FL_rev vs FL on seeds 1-10 (FL_rev has seeds 1-10 only) ----
D10 <- row_scores("main", 1:10, c("FL", "FL_rev")); D10 <- D10[match(MAIN$key, D10$key), ]; D10$source <- MAIN$source; D10$target_uid <- MAIN$target_uid
D10$v <- rowdiff(D10, "FL_rev", "FL"); flrev <- data.frame(statistic = "G_FL_rev - G_FL (seeds 1-10)", value = hm(D10, "v")$o, rows = hm(D10, "v")$nr,
  G_FL_1_10 = G_of(D10, "FL")$o, G_FL_rev_1_10 = G_of(D10, "FL_rev")$o)
utils::write.table(flrev, "attribution/lowvar_order.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
## ---- full-eligibility fallback (159 rows): a row missing any arm -> every arm P ----
Mf <- M; for (ar in six) for (me in c("K", "N")) Mf[[paste0("L_", me, "_", ar)]] <- ifelse(Mf$six_valid, Mf[[paste0("L_", me, "_", ar)]], Mf$L_P)
fb <- stat_all(Mf); FBK <- data.frame(statistic = c(paste0("G_", six), key_stats), fallback_159 = as.numeric(fb[c(paste0("G_", six), key_stats)]),
                                      main = as.numeric(st[c(paste0("G_", six), key_stats)]), rows_159 = nrow(Mf), rows_replaced = sum(!Mf$six_valid))
## ---- group contributions and major errors (K - N per arm, seed mixture 1..SMAX) ----
gc <- list(); mj <- list()
for (c in COL$main) for (r in c$rows) { if (!(r$key %in% MAIN$key)) next
  for (ar in six) { fK <- if (ar %in% rand) mixr(r$arms[[ar]]$K, S_all) else r$det[[ar]]$K; fN <- if (ar %in% rand) mixr(r$arms[[ar]]$N, S_all) else r$det[[ar]]$N
    QK <- (1 - c$pi) * (0.99 * fK$q + 0.01 / c$nE); QN <- (1 - c$pi) * (0.99 * fN$q + 0.01 / c$nE); lr <- r$yE * log(QK / QN) / r$cells
    gK <- (1 - c$pi) * (0.99 * fK$g + 0.01 * c$n_grp / c$nE); gN <- (1 - c$pi) * (0.99 * fN$g + 0.01 * c$n_grp / c$nE); ob <- r$y_grp / r$cells
    gc[[length(gc) + 1L]] <- data.frame(key = r$key, source = c$source, target_uid = r$target_uid, arm = ar,
      g1_major = sum(lr[r$label_grp == 1]), g2_C_seen = sum(lr[r$label_grp == 2]), g3a_A_only = sum(lr[r$label_grp == 3]), g3b_unseen_in_E = sum(lr[r$label_grp == 4]),
      g4_OTHER = if (r$y_other > 0) r$y_other * log((c$pi + (1 - c$pi) * 0.99 * fK$u) / (c$pi + (1 - c$pi) * 0.99 * fN$u)) / r$cells else 0,
      massK_g3b = gK[4], massN_g3b = gN[4], obs_g3b = ob[4], abs_err_K_g3b = abs(gK[4] - ob[4]), abs_err_N_g3b = abs(gN[4] - ob[4]))
    if (length(c$majors)) { QmK <- (1 - c$pi) * (0.99 * fK$qmaj + 0.01 / c$nE); QmN <- (1 - c$pi) * (0.99 * fN$qmaj + 0.01 / c$nE); om <- r$y_major / r$cells
      mj[[length(mj) + 1L]] <- data.frame(key = r$key, source = c$source, target_uid = r$target_uid, arm = ar, mae_K = mean(abs(QmK - om)), mae_N = mean(abs(QmN - om)),
        tot_K = abs(sum(QmK) - sum(om)), tot_N = abs(sum(QmN) - sum(om))) } } }
GC <- do.call(rbind, gc); MJ <- do.call(rbind, mj)
gcs <- do.call(rbind, lapply(six, function(ar) { d <- GC[GC$arm == ar, ]; d$tot <- d$g1_major + d$g2_C_seen + d$g3a_A_only + d$g3b_unseen_in_E + d$g4_OTHER
  data.frame(arm = ar, rows = nrow(d), g1_major = hm(d, "g1_major")$o, g2_C_seen = hm(d, "g2_C_seen")$o, g3a_A_only = hm(d, "g3a_A_only")$o,
             g3b_unseen_in_E = hm(d, "g3b_unseen_in_E")$o, g4_OTHER = hm(d, "g4_OTHER")$o, total = hm(d, "tot")$o, G = G_of(MAIN, ar)$o,
             mass_K_g3b = hm(d, "massK_g3b")$o, mass_N_g3b = hm(d, "massN_g3b")$o, obs_g3b = hm(d, "obs_g3b")$o,
             abs_err_K_g3b = hm(d, "abs_err_K_g3b")$o, abs_err_N_g3b = hm(d, "abs_err_N_g3b")$o,
             mae_major_K = hm(MJ[MJ$arm == ar, ], "mae_K")$o, mae_major_N = hm(MJ[MJ$arm == ar, ], "mae_N")$o,
             tot_major_err_K = hm(MJ[MJ$arm == ar, ], "tot_K")$o, tot_major_err_N = hm(MJ[MJ$arm == ar, ], "tot_N")$o) }))
utils::write.table(GC, "scores/group_contributions_rows.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
utils::write.table(gcs, "scores/group_contributions.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
## ---- TV diagnostics (seed mixtures 1..20 from the collector) ----
tvr <- list(); for (c in COL$main) for (r in c$rows) { if (!(r$key %in% MAIN$key)) next
  for (ar in names(r$tv)) tvr[[length(tvr) + 1L]] <- data.frame(key = r$key, source = c$source, target_uid = r$target_uid, arm = ar, t(r$tv[[ar]]), pi = c$pi) }
TV <- do.call(rbind, tvr)
tvs <- do.call(rbind, lapply(unique(TV$arm), function(ar) { d <- TV[TV$arm == ar, ]; d$KNQ <- d$KN * (1 - d$pi) * 0.99
  data.frame(arm = ar, rows = nrow(d), TV_KN_median = stats::median(d$KN), TV_KN_Q_median = stats::median(d$KNQ), TV_K_obs = hm(d, "K_obs")$o, TV_N_obs = hm(d, "N_obs")$o,
             TV_K_vs_AB_median = stats::median(d$K_vs_AB, na.rm = TRUE), TV_N_vs_AB_median = stats::median(d$N_vs_AB, na.rm = TRUE),
             TV_K_halves_median = stats::median(d$K_b1b2, na.rm = TRUE), TV_N_halves_median = stats::median(d$N_b1b2, na.rm = TRUE)) }))
utils::write.table(tvs, "scores/tv_diagnostics.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
## ---- QA: no-event paths must coincide across arms with the same seed ----
ev <- readRDS("results/index/events.rds"); ixp <- readRDS("results/index/predictions.rds")
noev <- list(); for (c in COL$main) for (r in c$rows) { if (!(r$key %in% MAIN$key)) next
  st_day <- round(r$days / 0.1)
  for (me in c("K", "N")) for (s in S_all) { e <- ev[ev$traj_id == c$traj_id & ev$method == me & ev$seed == s & ev$arm %in% c("AB", "FB", "FL", "AL") & ev$step <= st_day, ]
    if (nrow(e)) next
    qs <- lapply(c("AB", "FB", "FL", "AL"), function(ar) { a <- r$arms[[ar]][[me]]; i <- match(s, a$seeds); if (is.na(i)) NULL else a$q[i, ] })
    if (any(vapply(qs, is.null, TRUE))) next
    noev[[length(noev) + 1L]] <- data.frame(key = r$key, method = me, seed = s, identical = all(vapply(qs[-1], function(q) identical(q, qs[[1]]), TRUE))) } }
NOEV <- do.call(rbind, noev)
## ---- write the summary tables ----
qa <- rbind(data.frame(check = "identity", item = ids$item, value = ids$value, pass = ids$pass),
            data.frame(check = "historical regression (AB seeds 1-10)", item = reg$item, value = reg$value, pass = reg$pass),
            data.frame(check = "no-event paths identical across AB/FB/FL/AL (same seed)", item = "pairs checked / identical",
                       value = if (is.null(NOEV)) 0 else nrow(NOEV), pass = if (is.null(NOEV)) NA else all(NOEV$identical)))
utils::write.table(qa, "qa/analysis_checks.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
utils::write.table(pan, "scores/panel.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
utils::write.table(FBK, "scores/fallback_159.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
saveRDS(list(st = st, se = se, halves = halves, MAIN = MAIN, JK = JK), "results/analysis_state.rds")
print(qa); print(CT[CT$statistic %in% c(paste0("G_", six), key_stats), ], row.names = FALSE); print(DEC[, c("statistic", "value", "two_se", "label")], row.names = FALSE); print(pan)
