# Step 09: the two-time-point reliability tables (local; run whatever the
# development verdict). Reads p1/scores/instances.tsv (fold rows of step 06),
# p1/collect/, p1/inventory/ and, for the fitness table, the own benchmark
# report (read only).
#   Rscript scripts/s09_reliability.R
# Writes p1/reliability/{future_by_horizon,future_by_source,input_quality,input_quality_bins,
# calibration,ploidy,interval_checks,major_karyotypes,fitness_truth}.tsv
source("scripts/score_lib.R")
suppressPackageStartupMessages(library(karst, lib.loc = "lib"))
dir.create("p1/reliability", showWarnings = FALSE)
canon_counts_local <- function(v, labels) {   # as scripts/common.R canon_counts()
  v <- as.numeric(v); lab <- karst:::format_karyotypes(karst:::parse_karyotypes(labels)); keep <- v > 0
  out <- tapply(v[keep], lab[keep], sum); stats::setNames(as.numeric(out), names(out))[order(names(out))]
}
TS <- utils::read.delim("p1/scores/instances.tsv", stringsAsFactors = FALSE)
inv <- "p1/inventory"
inp <- readRDS(file.path(inv, "inputs_two_point.rds"))
col <- load_collect()
TS$stratum <- as.character(cut(TS$days, c(0, 15, 30, 60), labels = c("(0,15]", "(15,30]", "(30,60]")))
methods <- c(P = "S_P", N = "S_N", K = "S_K", W = "S_W", S = "S_S")
MP <- TS[TS$main_pair, ]

## ---- future by horizon ----
win_rate <- function(d, v) { tg <- stats::aggregate(d[[v]], list(d$source, d$target_uid), mean); c(mean(tg$x > 0), nrow(tg)) }
fb <- TS; for (v in c("S_S", "S_N", "S_K", "S_W")) fb[[v]][!fb$main_pair] <- fb$S_P[!fb$main_pair]
rows <- list()
for (h in c("(0,15]", "(15,30]", "(30,60]", "all main")) {
  d <- if (h == "all main") MP else MP[MP$stratum == h, ]
  dall <- if (h == "all main") TS else TS[TS$stratum == h, ]
  dfb <- if (h == "all main") fb else fb[fb$stratum == h, ]
  for (m in names(methods)) {
    v <- methods[[m]]; d$gN <- d[[v]] - d$S_N; d$gP <- d[[v]] - d$S_P; dfb$gN <- dfb[[v]] - dfb$S_N; dfb$gP <- dfb[[v]] - dfb$S_P
    wrN <- win_rate(d, "gN"); wrP <- win_rate(d, "gP")
    rows[[length(rows) + 1L]] <- data.frame(horizon = h, method = m, score_per_cell = hmean(d, v)$overall,
      gain_vs_N = hmean(d, "gN")$overall, gain_vs_P = hmean(d, "gP")$overall,
      target_win_rate_vs_N = if (m == "N") NA else wrN[1], target_win_rate_vs_P = if (m == "P") NA else wrP[1],
      targets = wrN[2], sources = length(unique(d$source)), rows = nrow(d),
      eligible_rows = nrow(dall), eligible_targets = nrow(unique(dall[, c("source", "target_uid")])),
      row_coverage = nrow(d) / nrow(dall),
      target_coverage = nrow(unique(d[, c("source", "target_uid")])) / nrow(unique(dall[, c("source", "target_uid")])),
      fallback_gain_vs_N = hmean(dfb, "gN")$overall, fallback_gain_vs_P = hmean(dfb, "gP")$overall)
  }
}
FH <- do.call(rbind, rows)
utils::write.table(FH, "p1/reliability/future_by_horizon.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
bs <- do.call(rbind, lapply(names(methods), function(m) { v <- methods[[m]]; d <- MP; d$gN <- d[[v]] - d$S_N; d$gP <- d[[v]] - d$S_P
  h <- hmean(d, v); hn <- hmean(d, "gN"); hp <- hmean(d, "gP")
  data.frame(method = m, source = names(h$by_source), score_per_cell = h$by_source, gain_vs_N = hn$by_source[names(h$by_source)],
             gain_vs_P = hp$by_source[names(h$by_source)]) }))
utils::write.table(bs, "p1/reliability/future_by_source.tsv", sep = "\t", quote = FALSE, row.names = FALSE)

## ---- input quality (only what is known at prediction time) ----
iq <- do.call(rbind, lapply(names(inp), function(id) {
  x <- as.matrix(inp[[id]]$x); storage.mode(x) <- "double"
  ok <- vapply(rownames(x), function(l) !inherits(tryCatch(karst:::parse_karyotypes(l), error = function(e) e), "error"), logical(1))
  a <- canon_counts_local(x[ok, 1], rownames(x)[ok]); c <- canon_counts_local(x[ok, ncol(x)], rownames(x)[ok])
  shared <- intersect(names(a), names(c))
  cov <- tryCatch({
    lab <- sort(union(names(a), names(c))); m <- cbind(A = a[lab], C = c[lab]); m[is.na(m)] <- 0; rownames(m) <- lab
    mx <- max(karst:::parse_karyotypes(lab)) + 1L
    dom <- karst:::sparse_joint_domain(m, 0.01, 3, 5000, 0L, as.integer(mx))
    karst:::sparse_joint_domain_coverage(m, dom, 0.01, 3)$fraction }, error = function(e) c(NA_real_, NA_real_))
  data.frame(traj_id = id, cells_A = sum(a), cells_C = sum(c), unreadable_A = sum(x[!ok, 1]), unreadable_C = sum(x[!ok, ncol(x)]),
             shared_karyotypes = length(shared), shared_share_A = sum(a[shared]) / sum(a), shared_share_C = sum(c[shared]) / sum(c),
             domain_fraction_A = cov[1], domain_fraction_C = cov[2], domain_fraction_min = min(cov),
             interval_days = diff(inp[[id]]$times), no_shared = length(shared) == 0)
}))
utils::write.table(iq, "p1/reliability/input_quality.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
feat <- c("cells_A", "cells_C", "shared_share_A", "shared_share_C", "domain_fraction_A", "domain_fraction_C", "domain_fraction_min", "interval_days")
TSq <- merge(TS, iq, by = "traj_id")
binrows <- list()
summ_bin <- function(d, feature, bin, cut_desc) {
  dm <- d[d$main_pair, ]
  data.frame(feature = feature, bin = bin, cut_points = cut_desc, rows = nrow(dm), eligible_rows = nrow(d),
             targets = nrow(unique(dm[, c("source", "target_uid")])), sources = length(unique(dm$source)),
             max_source_share = if (nrow(dm)) max(table(dm$source)) / nrow(dm) else NA,
             S_P = hmean(dm, "S_P")$overall, S_N = hmean(dm, "S_N")$overall, NP = hmean(dm, "NP")$overall,
             KN = hmean(dm, "KN")$overall, WN = hmean(dm, "WN")$overall, SN = hmean(dm, "SN")$overall,
             common_fallback_rows = sum(!d$main_pair))
}
for (flag in c(TRUE, FALSE)) binrows[[length(binrows) + 1L]] <- summ_bin(TSq[TSq$no_shared == flag, ], "no_shared", if (flag) "no shared karyotype" else "shared karyotypes", "-")
for (f in feat) {
  TSq$bin <- NA_character_; TSq$cuts <- NA_character_
  for (H in unique(TSq$source)) {
    tr <- iq[iq$traj_id %in% unique(TSq$traj_id[TSq$source != H]), f]
    qs <- unique(stats::quantile(tr, c(1/3, 2/3), na.rm = TRUE, names = FALSE))
    br <- c(-Inf, qs, Inf); lab <- if (length(qs) == 2) c("low", "mid", "high") else if (length(qs) == 1) c("low", "high") else "all"
    i <- TSq$source == H
    TSq$bin[i] <- as.character(cut(TSq[[f]][i], br, labels = lab)); TSq$cuts[i] <- paste(signif(qs, 4), collapse = "/")
  }
  for (b in c("low", "mid", "high")) { d <- TSq[TSq$bin %in% b, ]; if (!nrow(d)) next
    binrows[[length(binrows) + 1L]] <- summ_bin(d, f, b, paste(sort(unique(paste(d$source, d$cuts))), collapse = "; ")) }
}
utils::write.table(do.call(rbind, binrows), "p1/reliability/input_quality_bins.tsv", sep = "\t", quote = FALSE, row.names = FALSE)

## ---- calibration, ploidy, interval checks (main-window rows, fold pi) ----
keyrows <- split(TS, TS$key)
ev <- list(); pl <- list(); iv <- list()
for (r in seq_len(nrow(TS))) {
  row <- TS[r, ]; c <- col[[row$traj_id]]
  t <- Filter(function(z) z$kind == "future" && z$target_uid == row$target_uid, c$targets)[[1]]; t$nE <- c$nE
  pi <- row$pi
  for (m in names(methods)) {
    f <- switch(m, P = t$P, N = fc_t(t, "N"), K = fc_t(t, "K"), W = fc_t(t, "W", w = row$w), S = fc_t(t, s_tag(row$s)))
    if (is.null(f)) next
    Qmaj <- (1 - pi) * (0.99 * f$q_major + 0.01 / t$nE)
    obs_maj <- t$y_major / t$cells
    if (length(Qmaj)) ev[[length(ev) + 1L]] <- data.frame(key = row$key, source = row$source, target_uid = row$target_uid,
      main_pair = row$main_pair, method = m, event = "major karyotype", predicted = Qmaj, observed = obs_maj, n = t$cells, y = t$y_major)
    a_low <- (1 - pi) * 0.99 * f$q_low; a_high <- (1 - pi) * 0.99 * f$q_high; QO <- pi + (1 - pi) * 0.99 * f$u
    floor_ <- (1 - pi) * 0.01
    o_low <- t$obs_low_E / t$cells; o_high <- t$obs_high_E / t$cells; o_other <- t$y_other / t$cells
    ev[[length(ev) + 1L]] <- data.frame(key = row$key, source = row$source, target_uid = row$target_uid, main_pair = row$main_pair,
      method = m, event = c("E_AC low ploidy (assigned)", "E_AC high ploidy (assigned)", "OTHER"),
      predicted = c(a_low, a_high, QO), observed = c(o_low, o_high, o_other), n = t$cells, y = c(t$obs_low_E, t$obs_high_E, t$y_other))
    whole_low <- (t$obs_low_E + t$obs_low_other) / t$cells
    pl[[length(pl) + 1L]] <- data.frame(key = row$key, source = row$source, target_uid = row$target_uid, main_pair = row$main_pair,
      method = m, pred_low_E = a_low, pred_high_E = a_high, pred_other = QO, unassigned = QO + floor_,
      obs_low_E = o_low, obs_high_E = o_high, obs_other = o_other, obs_whole_low = whole_low,
      whole_low_range_lo = a_low, whole_low_range_hi = a_low + QO + floor_,
      whole_low_in_range = whole_low >= a_low - 1e-12 & whole_low <= a_low + QO + floor_ + 1e-12)
  }
}
EV <- do.call(rbind, ev); PL <- do.call(rbind, pl)
bins <- c(0, 0.01, 0.05, 0.1, 0.2, 0.4, 0.6, 0.8, 1 + 1e-9)
EV$bin <- as.character(cut(EV$predicted, bins, right = FALSE, labels = c("[0,0.01)", "[0.01,0.05)", "[0.05,0.1)", "[0.1,0.2)",
                                                                           "[0.2,0.4)", "[0.4,0.6)", "[0.6,0.8)", "[0.8,1]")))
EV$abs_err <- abs(EV$predicted - EV$observed); EV$err <- EV$predicted - EV$observed
cal <- list()
for (m in names(methods)) for (e in c("major karyotype", "E_AC low ploidy (assigned)", "E_AC high ploidy (assigned)", "OTHER"))
  for (b in c(unique(EV$bin), "all")) {
    d <- EV[EV$method == m & EV$event == e & EV$main_pair & (b == "all" | EV$bin == b), ]
    if (!nrow(d)) next
    cal[[length(cal) + 1L]] <- data.frame(method = m, event = e, bin = b, predicted = hmean(d, "predicted")$overall,
      observed = hmean(d, "observed")$overall, bias = hmean(d, "err")$overall, mae = hmean(d, "abs_err")$overall,
      events = nrow(d), targets = nrow(unique(d[, c("source", "target_uid")])), sources = length(unique(d$source)))
  }
CAL <- do.call(rbind, cal)
utils::write.table(CAL, "p1/reliability/calibration.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
pls <- do.call(rbind, lapply(names(methods), function(m) { d <- PL[PL$method == m & PL$main_pair, ]
  data.frame(method = m, rows = nrow(d), pred_low_E = hmean(d, "pred_low_E")$overall, obs_low_E = hmean(d, "obs_low_E")$overall,
             pred_high_E = hmean(d, "pred_high_E")$overall, obs_high_E = hmean(d, "obs_high_E")$overall,
             pred_other = hmean(d, "pred_other")$overall, obs_other = hmean(d, "obs_other")$overall,
             obs_whole_low = hmean(d, "obs_whole_low")$overall, range_lo = hmean(d, "whole_low_range_lo")$overall,
             range_hi = hmean(d, "whole_low_range_hi")$overall, share_rows_whole_low_in_range = mean(d$whole_low_in_range),
             targets = nrow(unique(d[, c("source", "target_uid")])), sources = length(unique(d$source))) }))
utils::write.table(pls, "p1/reliability/ploidy.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
EVm <- EV[EV$main_pair & EV$event %in% c("major karyotype", "OTHER"), ]
for (lv in c(0.8, 0.95)) {
  a <- (1 - lv) / 2
  lo <- stats::qbinom(a, EVm$n, pmin(pmax(EVm$predicted, 0), 1)); hi <- stats::qbinom(1 - a, EVm$n, pmin(pmax(EVm$predicted, 0), 1))
  EVm[[paste0("cover_", lv)]] <- as.numeric(EVm$y >= lo & EVm$y <= hi); EVm[[paste0("width_", lv)]] <- (hi - lo) / EVm$n
}
ivs <- list()
for (m in names(methods)) for (e in c("major karyotype", "OTHER")) { d <- EVm[EVm$method == m & EVm$event == e, ]
  ivs[[length(ivs) + 1L]] <- data.frame(method = m, event = e, events = nrow(d), targets = nrow(unique(d[, c("source", "target_uid")])),
    sources = length(unique(d$source)), coverage_80 = hmean(d, "cover_0.8")$overall, width_80 = hmean(d, "width_0.8")$overall,
    coverage_95 = hmean(d, "cover_0.95")$overall, width_95 = hmean(d, "width_0.95")$overall,
    note = "binomial sampling noise only, given the frozen predicted probability and the target's readable cells") }
IV <- do.call(rbind, ivs)
IV <- rbind(IV, data.frame(method = "historical PPI (realdata B)", event = "karyotypes counted per passage", events = NA, targets = NA,
  sources = NA, coverage_80 = NA, width_80 = NA, coverage_95 = 0.416, width_95 = NA,
  note = "dev/realdata/B: 140 trajectories, Salehi confirm + dev; a different object and denominator (HANDOFF Ver5 section 5.3)"))
utils::write.table(IV, "p1/reliability/interval_checks.tsv", sep = "\t", quote = FALSE, row.names = FALSE)

## ---- major karyotypes (step 09.3): the majors fixed by the input of each row are equally
## weighted within the row, then rows -> targets -> sources; probabilities on the score scale ----
EM <- EV[EV$event == "major karyotype", ]
grp <- list(key = EM$key, method = EM$method)
MR <- stats::aggregate(EM$predicted, grp, mean); names(MR)[3] <- "pred_mean"
MR$obs_mean <- stats::aggregate(EM$observed, grp, mean)$x; MR$bias <- stats::aggregate(EM$err, grp, mean)$x
MR$mae <- stats::aggregate(EM$abs_err, grp, mean)$x; MR$n_major <- stats::aggregate(EM$predicted, grp, length)$x
MR$pred_total <- stats::aggregate(EM$predicted, grp, sum)$x; MR$obs_total <- stats::aggregate(EM$observed, grp, sum)$x
MR$total_abs_err <- abs(MR$pred_total - MR$obs_total)
MR <- merge(MR, TS[, c("key", "source", "target_uid", "main_pair", "stratum")], by = "key")
mjs <- list()
for (m in names(methods)) for (h in c("(0,15]", "(15,30]", "(30,60]", "all main")) {
  base <- MP[if (h == "all main") rep(TRUE, nrow(MP)) else MP$stratum %in% h, ]
  d <- MR[MR$method == m & MR$main_pair & MR$key %in% base$key, ]
  mjs[[length(mjs) + 1L]] <- data.frame(method = m, horizon = h, rows = nrow(base), rows_with_major = nrow(d),
    rows_without_major = nrow(base) - nrow(d), majors_per_row = mean(d$n_major),
    pred_mean = hmean(d, "pred_mean")$overall, obs_mean = hmean(d, "obs_mean")$overall, bias = hmean(d, "bias")$overall,
    mae = hmean(d, "mae")$overall, pred_total = hmean(d, "pred_total")$overall, obs_total = hmean(d, "obs_total")$overall,
    total_abs_err = hmean(d, "total_abs_err")$overall, targets = nrow(unique(d[, c("source", "target_uid")])),
    sources = length(unique(d$source)))
}
MJ <- do.call(rbind, mjs)
utils::write.table(MJ, "p1/reliability/major_karyotypes.tsv", sep = "\t", quote = FALSE, row.names = FALSE)

## ---- fitness truth (existing own benchmark, read only) ----
rep <- readLines("../../benchmark/sparse_two_timepoint/docs/report_6ae2a24.md")
grab <- function(header_regex, n = 5) {
  i <- grep(header_regex, rep)[1]; j <- grep("^\\| 0\\.2", rep); j <- j[j > i][1]
  lines <- rep[j:(j + n - 1)]
  do.call(rbind, lapply(lines, function(l) { v <- trimws(strsplit(l, "\\|")[[1]])[-1]
    v <- sub(" \\[.*", "", v); as.numeric(v[1:6]) }))
}
mk <- function(m, measure, line) data.frame(family = "GRF (own benchmark, sparse_two_timepoint)", round = "6ae2a24, 100 held-out landscapes per lambda",
  lambda = m[, 1], measure = measure, distance_to_nearest_observed = rep(0:4, each = nrow(m)), value = as.vector(m[, 2:6]),
  fit_beta = 5e-5, true_beta = 5e-5, input = "two time points, 8 core designs, patient 1", reference = "zero prediction (all fitness equal) for the error ratio",
  denominator = "800 datasets per lambda x distance (100 landscapes x 8 designs); design means, then landscape means",
  shell_to_nearest_major = "not reported (missing)", source_line = line)
er <- grab("^\\*\\*default：\\*\\*"); di <- grab("^## 5\\. 方向精度"); sp <- grab("^## 6\\. Spearman")
FT <- rbind(mk(er, "error ratio (RMSE / zero prediction RMSE), KARST default", "report_6ae2a24.md section 4"),
            mk(di, "neighbour direction accuracy, KARST default (ties 1/2)", "report_6ae2a24.md section 5"),
            mk(sp, "Spearman, KARST default", "report_6ae2a24.md section 6"))
utils::write.table(FT, "p1/reliability/fitness_truth.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
cat("future_by_horizon\n"); print(FH[FH$horizon == "all main", c("method", "score_per_cell", "gain_vs_N", "gain_vs_P", "target_win_rate_vs_P", "targets", "sources")], digits = 4)
print(pls, digits = 3); print(IV[, 1:9], digits = 3)
