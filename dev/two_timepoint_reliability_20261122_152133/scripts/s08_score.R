# Step 08 (local): (A) the same future D predicted with all time points (three
# series) against the two-point forecasts; (B) the hidden intermediate time
# points B reconstructed from A by the two-point fit (interpolation given A and C).
#   Rscript scripts/s08_score.R        (after s06_score.R; reads p1/collect/, p1/scores/folds.tsv)
# Fold parameters s, w, pi (future) come from the frozen step-06 folds; the
# interpolation pi (pi_interp) is estimated per fold from the training sources'
# hidden B of the same queue. Nothing is chosen on B.
source("scripts/score_lib.R")
inv <- "p1/inventory"
mp <- utils::read.delim(file.path(inv, "multitime_paths.tsv"), stringsAsFactors = FALSE)
ft <- utils::read.delim(file.path(inv, "future_targets.tsv"), stringsAsFactors = FALSE)
ht <- utils::read.delim(file.path(inv, "hidden_targets.tsv"), stringsAsFactors = FALSE)
folds <- utils::read.delim("p1/scores/folds.tsv", stringsAsFactors = FALSE)
fp <- function(src, v) folds[[v]][match(src, folds$source)]
col <- load_collect()
dir.create("p1/multitime", showWarnings = FALSE); dir.create("p1/interpolation", showWarnings = FALSE)
src_of <- stats::setNames(mp$source, mp$traj_id)

## ================= 08A =================
arms <- c("multi_anchored", "multi_pairwise", "multi_state_space")
# multi fit statuses (pulled from HPC: p1/multitime/fit_status/<series>/<id>.rds)
st_rows <- list()
for (s in c("anchored", "pairwise", "state_space")) for (id in mp$traj_id[mp$queue == "primary"]) {
  f <- file.path("p1/multitime/fit_status", s, paste0(id, ".rds"))
  g <- if (file.exists(f)) readRDS(f) else list(status = "missing")
  nz <- function(x) if (is.null(x) || !length(x)) NA else paste(x, collapse = ",")
  st_rows[[length(st_rows) + 1L]] <- data.frame(traj_id = id, source = src_of[[id]], requested_series = s, status = g$status,
    effective_series = nz(g$effective_series), input_uids = nz(g$input_uids), used_uids = nz(g$used_uids),
    left_out_uids = nz(g$left_out_uids), n_input = length(g$input_uids), n_used = length(g$used_uids),
    used_any_B = length(g$used_uids) > 2, intermediate_weight = nz(g$intermediate_weight), drift = nz(g$drift),
    convergence = nz(g$convergence), stage = nz(g$stage), export_status = if (g$status %in% c("ok", "check_failed")) "ok" else
      if (g$status == "export_failed") "failed" else NA, message = nz(if (!is.null(g$message)) substr(g$message, 1, 160) else g$export_message),
    stringsAsFactors = FALSE)
}
paths_used <- do.call(rbind, st_rows)
utils::write.table(paths_used, "p1/multitime/paths_used.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
used_B <- function(id, arm) isTRUE(paths_used$used_any_B[paths_used$traj_id == id & paths_used$requested_series == sub("multi_", "", arm)])
rows <- list()
for (id in mp$traj_id[mp$queue == "primary"]) {
  c <- col[[id]]; if (is.null(c)) next
  for (t in c$targets) if (t$kind == "future" && t$window %in% c("main", "long")) {
    t$nE <- c$nE; src <- src_of[[id]]; pi <- fp(src, "pi"); s <- fp(src, "s"); w <- fp(src, "w")
    r <- data.frame(key = paste(id, t$target_uid, sep = "|"), traj_id = id, source = src, target_uid = t$target_uid,
                    days = t$days, window = t$window, pi = pi, s = s, w = w,
                    S_K = score_f(t, fc_t(t, "K"), pi), S_N = score_f(t, fc_t(t, "N"), pi), S_P = score_f(t, fc_t(t, "P"), pi),
                    S_S = score_f(t, fc_t(t, s_tag(s)), pi), S_W = score_f(t, fc_t(t, "W", w = w), pi), stringsAsFactors = FALSE)
    for (a in arms) { f <- fc_t(t, a); r[[paste0("S_", a)]] <- score_f(t, f, pi); r[[paste0("u_", a)]] <- if (is.null(f)) NA else f$u
                      r[[paste0("usedB_", a)]] <- used_B(id, a) }
    rows[[length(rows) + 1L]] <- r
  }
}
X <- do.call(rbind, rows)
cmp <- list(c("multi_anchored", "S_K"), c("multi_pairwise", "S_K"), c("multi_state_space", "S_K"),
            c("multi_anchored", "S_S"), c("multi_anchored", "S_N"), c("multi_anchored", "S_P"),
            c("multi_pairwise", "S_N"), c("multi_pairwise", "S_P"), c("multi_state_space", "S_N"), c("multi_state_space", "S_P"),
            c("multi_pairwise", "multi_anchored"), c("multi_state_space", "multi_anchored"))
col_of <- function(m) if (startsWith(m, "multi_")) paste0("S_", m) else m
out <- list(); bys <- list(); byh <- list()
X$stratum <- as.character(cut(X$days, c(0, 15, 30, 60, Inf), labels = c("(0,15]", "(15,30]", "(30,60]", ">60")))
all_cols <- c("S_K", "S_N", "S_P", "S_S", "S_W", paste0("S_", arms))
for (cc in cmp) for (subset in c("all arms available", "all requested", "used at least one B")) {
  a <- col_of(cc[1]); b <- col_of(cc[2]); nm <- paste(sub("S_", "", a), "-", sub("S_", "", b))
  d <- X[X$window == "main", ]; d$diff <- d[[a]] - d[[b]]
  # main pairing of plan 08A.4: the same A/C/D rows on which every method is available
  if (subset == "all arms available") d <- d[rowSums(!is.finite(as.matrix(d[, all_cols]))) == 0, ]
  if (subset == "used at least one B") { keep <- d[[paste0("usedB_", cc[1])]]; if (startsWith(cc[2], "multi_")) keep <- keep & d[[paste0("usedB_", cc[2])]]; d <- d[keep, ] }
  h <- hmean(d, "diff")
  out[[length(out) + 1L]] <- data.frame(comparison = nm, subset = subset, rows = sum(is.finite(d$diff)), targets = h$n_targets,
                                        sources = h$n_sources, difference = h$overall,
                                        sources_positive = sum(h$by_source > 0), min_source = if (length(h$by_source)) min(h$by_source) else NA,
                                        max_source = if (length(h$by_source)) max(h$by_source) else NA)
  if (subset != "used at least one B") {
    bys[[length(bys) + 1L]] <- data.frame(comparison = nm, subset = subset, source = names(h$by_source), difference = h$by_source)
    for (z in c("(0,15]", "(15,30]", "(30,60]")) { hz <- hmean(d[d$stratum == z, ], "diff")
      byh[[length(byh) + 1L]] <- data.frame(comparison = nm, subset = subset, stratum = z, rows = sum(is.finite(d$diff[d$stratum == z])),
                                            targets = hz$n_targets, sources = hz$n_sources, difference = hz$overall) }
  }
}
paired <- do.call(rbind, out)
# full eligibility queue with fallback to P when an arm or K is missing
fb <- X[X$window == "main", ]
for (v in c("S_K", paste0("S_", arms))) { m <- !is.finite(fb[[v]]); fb[[v]][m] <- fb$S_P[m] }
fb$diff <- fb$S_multi_anchored - fb$S_K
hfb <- hmean(fb, "diff")
paired <- rbind(paired, data.frame(comparison = "multi_anchored - K", subset = "full queue, failures fall back to P",
                                   rows = nrow(fb), targets = hfb$n_targets, sources = hfb$n_sources, difference = hfb$overall,
                                   sources_positive = sum(hfb$by_source > 0), min_source = min(hfb$by_source), max_source = max(hfb$by_source)))
hist <- c("all:anchored - ends:anchored" = 0.507486966120776, "all:state_space - ends:anchored" = 0.372970845991158,
          "all:state_space - all:anchored" = -0.14282549084844, "all:pairwise - all:anchored" = -0.062852909426002)
paired$historical_gain_common <- NA_real_
paired$historical_gain_common[paired$comparison == "multi_anchored - K" & paired$subset == "all requested"] <- hist[[1]]
paired$historical_gain_common[paired$comparison == "multi_state_space - K" & paired$subset == "all requested"] <- hist[[2]]
paired$historical_gain_common[paired$comparison == "multi_state_space - multi_anchored" & paired$subset == "all requested"] <- hist[[3]]
paired$historical_gain_common[paired$comparison == "multi_pairwise - multi_anchored" & paired$subset == "all requested"] <- hist[[4]]
utils::write.table(paired, "p1/multitime/paired_future.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
utils::write.table(do.call(rbind, bys), "p1/multitime/by_source.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
utils::write.table(do.call(rbind, byh), "p1/multitime/by_horizon.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
M <- X[X$window == "main", ]
cov <- do.call(rbind, lapply(c("S_K", "S_N", "S_S", "S_W", paste0("S_", arms)), function(v) data.frame(method = sub("S_", "", v),
  rows = nrow(M), rows_scored = sum(is.finite(M[[v]])), targets = nrow(unique(M[, c("source", "target_uid")])),
  targets_scored = nrow(unique(M[is.finite(M[[v]]), c("source", "target_uid")])),
  mean_u = if (startsWith(v, "S_multi")) mean(M[[sub("S_", "u_", v)]], na.rm = TRUE) else 0)))
utils::write.table(cov, "p1/multitime/coverage.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
utils::write.table(X, "p1/multitime/rows.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
cat("08A\n"); print(paired[, c("comparison", "subset", "rows", "targets", "sources", "difference", "sources_positive")], digits = 4)

## ================= 08B =================
irows <- list()
for (id in mp$traj_id) {
  c <- col[[id]]; if (is.null(c)) next
  q <- mp$queue[mp$traj_id == id]
  for (t in c$targets) if (t$kind == "interp") {
    t$nE <- c$nE
    hb <- ht[ht$traj_id == id & ht$B_uid == t$target_uid, ][1, ]
    irows[[length(irows) + 1L]] <- list(t = t, row = data.frame(key = paste(id, t$target_uid, sep = "|"), traj_id = id,
      source = src_of[[id]], queue = q, target_uid = t$target_uid, days_from_A = t$days, r = t$r,
      interval_AC = hb$t_C - hb$t_A, cells = t$cells, y_other = t$y_other, stringsAsFactors = FALSE))
  }
}
I <- do.call(rbind, lapply(irows, `[[`, "row")); tI <- lapply(irows, `[[`, "t")
I$idx <- seq_len(nrow(I))
pi_interp <- list()
for (qq in c("primary", "supplementary")) for (src in sort(unique(I$source))) {
  tr <- I[I$queue == qq & I$source != src, ]
  pi_interp[[paste(qq, src)]] <- if (nrow(tr)) pi_clip(tr) else NA_real_
}
meth <- c("K", "N", "S", "W", "hold_A", "linear")
for (m in meth) I[[paste0("S_", m)]] <- NA_real_
err_rows <- list()
for (i in seq_len(nrow(I))) {
  t <- tI[[i]]; src <- I$source[i]; pi <- pi_interp[[paste(I$queue[i], src)]]; I$pi[i] <- pi
  s <- fp(src, "s"); w <- fp(src, "w")
  fl <- list(K = fc_t(t, "K"), N = fc_t(t, "N"), S = fc_t(t, s_tag(s)), W = fc_t(t, "W", w = w), hold_A = t$hold_A, linear = t$linear)
  for (m in meth) I[[paste0("S_", m)]][i] <- if (is.finite(pi)) score_f(t, fl[[m]], pi) else NA_real_
  obs_major <- if (length(t$y_major)) t$y_major / t$cells else numeric(0)
  obs_low <- (t$obs_low_E + t$obs_low_other) / t$cells
  for (m in meth) { f <- fl[[m]]; if (is.null(f)) next
    err_rows[[length(err_rows) + 1L]] <- data.frame(key = I$key[i], source = src, queue = I$queue[i], target_uid = I$target_uid[i], method = m,
      major_mae = if (length(obs_major)) mean(abs(f$q_major - obs_major)) else NA_real_,
      major_bias = if (length(obs_major)) mean(f$q_major - obs_major) else NA_real_,
      low_ploidy_in_E_error = f$q_low - t$obs_low_E / t$cells, observed_low_ploidy_share = obs_low) }
}
I$K_lin <- I$S_K - I$S_linear; I$N_lin <- I$S_N - I$S_linear; I$S_lin <- I$S_S - I$S_linear; I$W_lin <- I$S_W - I$S_linear
I$K_A <- I$S_K - I$S_hold_A; I$N_A <- I$S_N - I$S_hold_A; I$S_A <- I$S_S - I$S_hold_A; I$S_N_ <- I$S_S - I$S_N
I$K_N <- I$S_K - I$S_N; I$lin_A <- I$S_linear - I$S_hold_A
# common fallback, as in step 06 (method missing -> parent unchanged): here the
# interpolation starts at A, so a missing K / N / S / W is scored as hold_A
for (m in c("K", "N", "S", "W")) { v <- paste0("S_", m); I[[paste0("F_", m)]] <- ifelse(is.finite(I[[v]]), I[[v]], I$S_hold_A) }
I$fb_K_lin <- I$F_K - I$S_linear; I$fb_N_lin <- I$F_N - I$S_linear; I$fb_S_lin <- I$F_S - I$S_linear; I$fb_W_lin <- I$F_W - I$S_linear
I$fb_K_A <- I$F_K - I$S_hold_A; I$fb_N_A <- I$F_N - I$S_hold_A; I$fb_K_N <- I$F_K - I$F_N
ERR <- do.call(rbind, err_rows)
summ <- list(); bysrc <- list()
for (qq in c("primary", "supplementary")) {
  d <- I[I$queue == qq, ]
  for (v in c("S_K", "S_N", "S_S", "S_W", "S_hold_A", "S_linear", "K_lin", "N_lin", "S_lin", "W_lin", "K_A", "N_A", "S_A", "S_N_", "K_N", "lin_A",
               "fb_K_lin", "fb_N_lin", "fb_S_lin", "fb_W_lin", "fb_K_A", "fb_N_A", "fb_K_N")) {
    h <- hmean(d, v)
    summ[[length(summ) + 1L]] <- data.frame(queue = qq, measure = v, value = h$overall, rows = sum(is.finite(d[[v]])), targets = h$n_targets,
                                            sources = h$n_sources, sources_positive = sum(h$by_source > 0))
    bysrc[[length(bysrc) + 1L]] <- data.frame(queue = qq, measure = v, source = names(h$by_source), value = h$by_source)
  }
  for (m in meth) { e <- ERR[ERR$queue == qq & ERR$method == m, ]
    for (v in c("major_mae", "major_bias", "low_ploidy_in_E_error")) { h <- hmean(e, v)
      summ[[length(summ) + 1L]] <- data.frame(queue = qq, measure = paste(m, v), value = h$overall, rows = sum(is.finite(e[[v]])),
                                              targets = h$n_targets, sources = h$n_sources, sources_positive = NA) } }
}
S8 <- do.call(rbind, summ)
utils::write.table(I[, setdiff(names(I), "idx")], "p1/interpolation/targets.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
utils::write.table(do.call(rbind, bysrc), "p1/interpolation/by_source.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
utils::write.table(S8, "p1/interpolation/summary.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
utils::write.table(ERR, "p1/interpolation/errors.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
covI <- do.call(rbind, lapply(c("primary", "supplementary"), function(qq) { d <- I[I$queue == qq, ]
  data.frame(queue = qq, rows = nrow(d), targets = nrow(unique(d[, c("source", "target_uid")])), sources = length(unique(d$source)),
             rows_K = sum(is.finite(d$S_K)), rows_N = sum(is.finite(d$S_N)), rows_S = sum(is.finite(d$S_S)), rows_W = sum(is.finite(d$S_W)),
             median_r = stats::median(d$r), median_interval_AC = stats::median(d$interval_AC),
             pi_interp = paste(sprintf("%s=%.4f", sort(unique(d$source)), unlist(pi_interp[paste(qq, sort(unique(d$source)))])), collapse = "; ")) }))
utils::write.table(covI, "p1/interpolation/coverage.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
cat("08B\n"); print(S8[S8$measure %in% c("K_lin", "N_lin", "S_lin", "W_lin", "K_A", "N_A", "S_A", "K_N", "lin_A", "fb_K_lin", "fb_N_lin", "fb_K_N"), ], digits = 4); print(covI)
