# Steps 05-07: scores, whole-source folds, coverage, fallbacks and the
# development verdict of the pre-propagation shrinkage S(s) (local).
#   Rscript scripts/s06_score.R          (run in the run folder; reads p1/collect/)
# Score of one origin x target row, per readable target cell (natural log):
#   Q_k = (1 - pi) [0.99 q_k + 0.01 / |E_AC|],  Q_OTHER = pi + (1 - pi) 0.99 u,
#   S = [sum_k y_k log Q_k + y_OTHER log Q_OTHER] / n_readable.
# Hierarchy: origin rows of a target -> targets of a source -> sources (equal
# weights); paired differences are taken in the row first. Folds leave one
# biological source out; s (grid 0, 0.10, 0.25, 0.50, 1; ties <= 1e-12 to the
# smaller) on the training rows where every s and K, N, P score; w as the OLD
# run (its choose_w on the training K/N pairs); pi from every main-window row
# of the training sources with a readable target (failed origins included),
# clipped to [0.001, 0.999]. Writes p1/scores/*.tsv, p1/qa/probability_checks.tsv
# and p1/dev_verdict.json.
suppressPackageStartupMessages(library(jsonlite))
cfg <- jsonlite::fromJSON("manifest/config.json")
dir.create("p1/scores", showWarnings = FALSE, recursive = TRUE); dir.create("p1/qa", showWarnings = FALSE)
inv <- "p1/inventory"
ft <- utils::read.delim(file.path(inv, "future_targets.tsv"), stringsAsFactors = FALSE)
den <- unique(ft[ft$window == "main" & ft$target_status == "ok", c("source", "target_uid")])
old_fs <- utils::read.delim("../p1_p2_20261121_2328/p1/fit_summary.tsv", stringsAsFactors = FALSE)
conv_of <- function(id) {
  f <- file.path("../p1_p2_20261121_2328/p1/fit_status", id, "status.rds")
  if (!file.exists(f)) return(NA_integer_)
  s <- readRDS(f); v <- s$diagnostics$convergence; if (is.null(v)) NA_integer_ else as.integer(v)
}
col <- lapply(list.files("p1/collect", pattern = "\\.rds$", full.names = TRUE), readRDS)
names(col) <- vapply(col, function(x) x$traj_id, character(1))
s_grid <- cfg$candidate$s_grid
s_tag <- function(s) if (s == 0) "N" else if (s == 1) "K" else sprintf("S%.2f", s)
w_grid <- seq(0, 1, by = cfg$W$w_grid_step)

## ---- rows: future origin x target ----
vec <- list(); rows <- list()
for (c in col) for (t in c$targets) if (t$kind == "future") {
  key <- paste(c$traj_id, t$target_uid, sep = "|")
  r <- ft[ft$traj_id == c$traj_id & ft$target_uid == t$target_uid, ][1, ]
  t$nE <- c$nE
  vec[[key]] <- t
  ok <- vapply(c("N", "S0.10", "S0.25", "S0.50", "K"), function(m) !is.null(t$forecast[[m]]$all), logical(1))
  rows[[key]] <- data.frame(key = key, traj_id = c$traj_id, source = r$source, target_uid = t$target_uid, days = t$days,
                            window = t$window, cells = t$cells, y_other = t$y_other, nE = c$nE,
                            status_K = old_fs$status_K[match(c$traj_id, old_fs$id)], convergence = conv_of(c$traj_id),
                            ok_N = ok[["N"]], ok_S0.10 = ok[["S0.10"]], ok_S0.25 = ok[["S0.25"]], ok_S0.50 = ok[["S0.50"]],
                            ok_K = ok[["K"]], stringsAsFactors = FALSE)
}
R <- do.call(rbind, rows); rownames(R) <- NULL
M <- R[R$window == "main", ]; L <- R[R$window == "long", ]
stopifnot(nrow(M) == 440L, nrow(L) == 45L)

## ---- probabilities and scores ----
fc <- function(key, m, block = "all", w = NA) {
  t <- vec[[key]]
  if (m == "P") return(t$P)
  if (m == "W") {
    if (w == 0) return(fc(key, "N", block)); if (w == 1) return(fc(key, "K", block))
    a <- fc(key, "N", block); b <- fc(key, "K", block)
    if (is.null(a) || is.null(b)) return(NULL)
    return(list(q = (1 - w) * a$q + w * b$q, u = (1 - w) * a$u + w * b$u, q_low = (1 - w) * a$q_low + w * b$q_low,
                q_high = (1 - w) * a$q_high + w * b$q_high, q_major = (1 - w) * a$q_major + w * b$q_major))
  }
  t$forecast[[m]][[block]]
}
score_f <- function(t, f, pi) {
  Qk <- (1 - pi) * (0.99 * f$q + 0.01 / t$nE)
  QO <- pi + (1 - pi) * 0.99 * f$u
  (sum(t$yE * log(Qk)) + (if (t$y_other > 0) t$y_other * log(QO) else 0)) / t$cells
}
sc <- function(key, m, pi, block = "all", w = NA) { f <- fc(key, m, block, w); if (is.null(f)) NA_real_ else score_f(vec[[key]], f, pi) }
hmean <- function(df, value) {
  df <- df[is.finite(df[[value]]), ]
  if (!nrow(df)) return(list(overall = NA_real_, by_source = stats::setNames(numeric(0), character(0)), n_targets = 0L))
  tgt <- stats::aggregate(df[[value]], list(source = df$source, target_uid = df$target_uid), mean)
  src <- stats::aggregate(tgt$x, list(source = tgt$source), mean)
  list(overall = mean(src$x), by_source = stats::setNames(src$x, src$source), n_targets = nrow(tgt))
}
pi_of <- function(df) { df$r <- df$y_other / df$cells; min(max(hmean(df, "r")$overall, 0.001), 0.999) }
choose_grid <- function(df, values, score_of) {
  curve <- vapply(values, function(v) { df$s <- vapply(df$key, function(k) score_of(k, v), numeric(1)); hmean(df, "s")$overall }, numeric(1))
  list(value = values[which(curve >= max(curve) - 1e-12)[1]], curve = curve)
}
M$all_s_ok <- M$ok_N & M$ok_S0.10 & M$ok_S0.25 & M$ok_S0.50 & M$ok_K
M$KN_ok <- M$ok_N & M$ok_K
sources <- sort(unique(M$source))

## ---- probability checks and the hand example ----
qa <- list()
for (k in names(vec)) for (m in c("N", "S0.10", "S0.25", "S0.50", "K", "multi_anchored", "multi_pairwise", "multi_state_space")) {
  f <- vec[[k]]$forecast[[m]]$all
  if (is.null(f)) next
  qa[[length(qa) + 1L]] <- data.frame(key = k, method = m, mass_E = f$q_low + f$q_high, u = f$u,
    conservation_error = abs(f$q_low + f$q_high + f$u - 1), min_q = if (length(f$q)) min(f$q) else NA_real_)
}
QA <- do.call(rbind, qa)
hand <- local({ pi <- 0.1; q <- c(0.5, 0.3); u <- 0.2; nE <- 2
  Q <- c((1 - pi) * (0.99 * q + 0.01 / nE), pi + (1 - pi) * 0.99 * u); c(Q, sum(Q)) })
utils::write.table(QA, "p1/qa/probability_checks.tsv", sep = "\t", quote = FALSE, row.names = FALSE)

## ---- folds ----
folds <- list(); test <- list(); curves <- list()
for (H in sources) {
  tr_s <- M[M$source != H & M$all_s_ok, ]
  pis <- pi_of(M[M$source != H, ])
  if (!nrow(tr_s)) { folds[[H]] <- list(source = H, s = NA, w = NA, pi = pis, n_train_s = 0L, n_train_w = NA); next }
  cs <- choose_grid(tr_s, s_grid, function(k, s) sc(k, s_tag(s), pis))
  tr_w <- M[M$source != H & M$KN_ok, ]
  cw <- choose_grid(tr_w, w_grid, function(k, w) sc(k, "W", 0.5, w = w))
  folds[[H]] <- list(source = H, s = cs$value, w = cw$value, pi = pis, n_train_s = nrow(tr_s), n_train_w = nrow(tr_w),
                     n_train_sources = length(unique(tr_s$source)), n_train_targets = nrow(unique(tr_s[, c("source", "target_uid")])))
  curves[[H]] <- rbind(data.frame(fold = H, parameter = "s", value = s_grid, train_score = cs$curve),
                       data.frame(fold = H, parameter = "w", value = w_grid, train_score = cw$curve))
  st <- s_tag(cs$value); f <- folds[[H]]
  for (i in which(M$source == H)) {
    k <- M$key[i]
    main_pair <- !is.na(sc(k, st, pis)) && M$KN_ok[i]
    row <- data.frame(key = k, traj_id = M$traj_id[i], source = H, target_uid = M$target_uid[i], days = M$days[i],
                      status_K = M$status_K[i], convergence = M$convergence[i], s = cs$value, w = cw$value, pi = pis,
                      main_pair = main_pair,
                      S_S = sc(k, st, pis), S_N = sc(k, "N", pis), S_K = sc(k, "K", pis), S_P = sc(k, "P", pis),
                      S_W = sc(k, "W", pis, w = cw$value),
                      S_S_b1 = sc(k, st, pis, "b1"), S_N_b1 = sc(k, "N", pis, "b1"),
                      S_S_b2 = sc(k, st, pis, "b2"), S_N_b2 = sc(k, "N", pis, "b2"),
                      S_A = NA_real_, stringsAsFactors = FALSE)
    for (s in s_grid) row[[paste0("S_s", s)]] <- sc(k, s_tag(s), pis)
    test[[length(test) + 1L]] <- row
  }
}
TS <- do.call(rbind, test)
d <- function(a, b) TS[[a]] - TS[[b]]
TS$SN <- d("S_S", "S_N"); TS$SK <- d("S_S", "S_K"); TS$SP <- d("S_S", "S_P"); TS$SW <- d("S_S", "S_W")
TS$NP <- d("S_N", "S_P"); TS$WN <- d("S_W", "S_N"); TS$KN <- d("S_K", "S_N"); TS$WP <- d("S_W", "S_P"); TS$WK <- d("S_W", "S_K")
TS$SN_b1 <- d("S_S_b1", "S_N_b1"); TS$SN_b2 <- d("S_S_b2", "S_N_b2")
MPS <- TS[TS$main_pair, ]
## ---- regression: the OLD scores (u = 0) and fold weights must be reproduced ----
old_is <- utils::read.delim("../p1_p2_20261121_2328/p1/instance_scores.tsv", stringsAsFactors = FALSE)
old_fw <- utils::read.delim("../p1_p2_20261121_2328/p1/fold_weights.tsv", stringsAsFactors = FALSE)
mm <- match(old_is$key, TS$key)
old_reg <- data.frame(item = c("OLD rows found", "max |S_N new - OLD|", "max |S_K new - OLD|", "max |S_P new - OLD|",
                               "max |S_W new - OLD| (fold w)", "fold w equal to OLD (|diff| <= 1e-12; grid 0.15 is 0.15000000000000002 in memory)", "fold pi max |new - OLD|"),
  value = c(sum(!is.na(mm)) / nrow(old_is), max(abs(TS$S_N[mm] - old_is$S_N)), max(abs(TS$S_K[mm] - old_is$S_K)),
            max(abs(TS$S_P[mm] - old_is$S_P)), max(abs(TS$S_W[mm] - old_is$S_W)),
            as.numeric(all(vapply(old_fw$held_out[old_fw$held_out %in% names(folds)], function(s) abs(folds[[s]]$w - old_fw$w[old_fw$held_out == s]) <= 1e-12, logical(1)))),
            max(vapply(old_fw$held_out[old_fw$held_out %in% names(folds)], function(s) abs(folds[[s]]$pi - old_fw$pi[old_fw$held_out == s]), 0))),
  tolerance = c(1, 1e-10, 1e-10, 1e-10, 1e-10, 1, 1e-10))
old_reg$pass <- c(old_reg$value[1] == 1, old_reg$value[2:5] <= 1e-10, old_reg$value[6] == 1, old_reg$value[7] <= 1e-10)
utils::write.table(old_reg, "p1/qa/old_score_regression.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
print(old_reg)
fold_mean <- function(df, v) { h <- hmean(df, v); list(mean = mean(h$by_source), by_source = h$by_source, n_targets = h$n_targets) }
res <- lapply(stats::setNames(c("SN", "SK", "SP", "SW", "NP", "WN", "KN", "WP", "WK", "SN_b1", "SN_b2", "S_S", "S_N", "S_K", "S_P", "S_W"),
                              c("SN", "SK", "SP", "SW", "NP", "WN", "KN", "WP", "WK", "SN_b1", "SN_b2", "S_S", "S_N", "S_K", "S_P", "S_W")),
              function(v) fold_mean(MPS, v))

## ---- final s, w on all sources (reported separately) ----
all_s <- M[M$all_s_ok, ]; pi_all <- pi_of(M)
fin_s <- choose_grid(all_s, s_grid, function(k, s) sc(k, s_tag(s), pi_all))
fin_w <- choose_grid(M[M$KN_ok, ], w_grid, function(k, w) sc(k, "W", 0.5, w = w))
curves[["final"]] <- rbind(data.frame(fold = "final", parameter = "s", value = s_grid, train_score = fin_s$curve),
                           data.frame(fold = "final", parameter = "w", value = w_grid, train_score = fin_w$curve))
all_s$Sf <- vapply(all_s$key, function(k) sc(k, s_tag(fin_s$value), pi_all), 0)
all_s$Nf <- vapply(all_s$key, function(k) sc(k, "N", pi_all), 0); all_s$SNf <- all_s$Sf - all_s$Nf
same_data_SN <- hmean(all_s, "SNf")$overall

## ---- coverage (two denominators) ----
cov_t <- unique(MPS[, c("source", "target_uid")])
target_cov <- nrow(merge(den, cov_t)) / nrow(den)
row_cov <- nrow(MPS) / nrow(TS)
cov_src <- do.call(rbind, lapply(sources, function(s) data.frame(source = s,
  targets_denominator = sum(den$source == s), targets_covered = nrow(merge(den[den$source == s, ], cov_t)),
  rows_denominator = sum(TS$source == s), rows_covered = sum(MPS$source == s))))
coverage <- rbind(data.frame(source = "all", targets_denominator = nrow(den), targets_covered = nrow(merge(den, cov_t)),
                             rows_denominator = nrow(TS), rows_covered = nrow(MPS)), cov_src)
coverage$target_coverage <- coverage$targets_covered / coverage$targets_denominator
coverage$row_coverage <- coverage$rows_covered / coverage$rows_denominator

## ---- fallbacks ----
fb_common <- TS; fb_per <- TS
for (v in c("S_S", "S_N", "S_K", "S_W")) fb_common[[v]][!fb_common$main_pair] <- fb_common$S_P[!fb_common$main_pair]
fb_common$SN <- fb_common$S_S - fb_common$S_N; fb_common$SK <- fb_common$S_S - fb_common$S_K
fb_common$SP <- fb_common$S_S - fb_common$S_P; fb_common$SW <- fb_common$S_S - fb_common$S_W
fb_common$NP <- fb_common$S_N - fb_common$S_P; fb_common$WN <- fb_common$S_W - fb_common$S_N
for (v in c("S_S", "S_N", "S_K", "S_W")) { miss <- !is.finite(fb_per[[v]]); fb_per[[v]][miss] <- fb_per$S_P[miss] }
fb_per$SN <- fb_per$S_S - fb_per$S_N; fb_per$SK <- fb_per$S_S - fb_per$S_K; fb_per$SP <- fb_per$S_S - fb_per$S_P
fb_per$SW <- fb_per$S_S - fb_per$S_W; fb_per$NP <- fb_per$S_N - fb_per$S_P; fb_per$WN <- fb_per$S_W - fb_per$S_N
fbm <- function(df) do.call(rbind, lapply(c("SN", "SK", "SP", "SW", "NP", "WN"), function(v) {
  h <- hmean(df, v); data.frame(measure = v, source = c("fold mean", names(h$by_source)), value = c(mean(h$by_source), h$by_source))
}))
fallback_common <- fbm(fb_common); fallback_per <- fbm(fb_per)
fb_counts <- do.call(rbind, lapply(sources, function(s) {
  x <- TS[TS$source == s, ]
  data.frame(source = s, rows = nrow(x), common_fallback_rows = sum(!x$main_pair),
             common_fallback_targets = length(unique(x$target_uid[!x$main_pair])),
             fallback_fit_failed = sum(!x$main_pair & x$status_K == "fit_failed"),
             fallback_export_failed = sum(!x$main_pair & x$status_K == "export_failed"),
             fallback_other = sum(!x$main_pair & !(x$status_K %in% c("fit_failed", "export_failed"))),
             per_method_fallback_S = sum(!is.finite(x$S_S)), per_method_fallback_N = sum(!is.finite(x$S_N)),
             per_method_fallback_K = sum(!is.finite(x$S_K)), per_method_fallback_W = sum(!is.finite(x$S_W)))
}))

## ---- horizons: own source weights, and contributions with the fixed overall weights ----
MPS$stratum <- as.character(cut(MPS$days, c(0, 15, 30, 60), labels = c("(0,15]", "(15,30]", "(30,60]")))
wt <- local({ tg <- stats::aggregate(MPS$key, list(source = MPS$source, target_uid = MPS$target_uid), length)
  ns <- table(tg$source); nsrc <- length(ns)
  w <- 1 / nsrc / as.numeric(ns[MPS$source]) / tg$x[match(paste(MPS$source, MPS$target_uid), paste(tg$source, tg$target_uid))]
  w })
hz <- do.call(rbind, lapply(c("(0,15]", "(15,30]", "(30,60]"), function(h) {
  x <- MPS[MPS$stratum == h, ]
  data.frame(stratum = h, rows = nrow(x), targets = nrow(unique(x[, c("source", "target_uid")])), sources = length(unique(x$source)),
             SN = hmean(x, "SN")$overall, SK = hmean(x, "SK")$overall, SP = hmean(x, "SP")$overall, SW = hmean(x, "SW")$overall,
             NP = hmean(x, "NP")$overall, WN = hmean(x, "WN")$overall, KN = hmean(x, "KN")$overall,
             S_S = hmean(x, "S_S")$overall, S_N = hmean(x, "S_N")$overall, S_P = hmean(x, "S_P")$overall,
             SN_fixed_weight_contribution = sum(wt[MPS$stratum == h] * MPS$SN[MPS$stratum == h]),
             NP_fixed_weight_contribution = sum(wt[MPS$stratum == h] * MPS$NP[MPS$stratum == h]))
}))
LP <- L[L$ok_N & L$ok_K, ]
long <- if (nrow(LP)) {
  for (v in c("S_S", "S_N", "S_K", "S_P", "S_W")) LP[[v]] <- NA_real_
  for (i in seq_len(nrow(LP))) { f <- folds[[LP$source[i]]]; k <- LP$key[i]
    LP$S_S[i] <- sc(k, s_tag(f$s), f$pi); LP$S_N[i] <- sc(k, "N", f$pi); LP$S_K[i] <- sc(k, "K", f$pi)
    LP$S_P[i] <- sc(k, "P", f$pi); LP$S_W[i] <- sc(k, "W", f$pi, w = f$w) }
  LP$SN <- LP$S_S - LP$S_N; LP$SK <- LP$S_S - LP$S_K; LP$SP <- LP$S_S - LP$S_P; LP$SW <- LP$S_S - LP$S_W
  LP$NP <- LP$S_N - LP$S_P; LP$WN <- LP$S_W - LP$S_N; LP$KN <- LP$S_K - LP$S_N
  data.frame(stratum = ">60 (descriptive)", rows = nrow(LP), targets = nrow(unique(LP[, c("source", "target_uid")])),
             sources = length(unique(LP$source)), SN = hmean(LP, "SN")$overall, SK = hmean(LP, "SK")$overall,
             SP = hmean(LP, "SP")$overall, SW = hmean(LP, "SW")$overall, NP = hmean(LP, "NP")$overall,
             WN = hmean(LP, "WN")$overall, KN = hmean(LP, "KN")$overall, S_S = hmean(LP, "S_S")$overall,
             S_N = hmean(LP, "S_N")$overall, S_P = hmean(LP, "S_P")$overall,
             SN_fixed_weight_contribution = NA, NP_fixed_weight_contribution = NA)
} else NULL
horizons <- rbind(hz, long)

## ---- seed blocks, sources, targets, convergence subset ----
seed_blocks <- data.frame(block = c("seeds 1-5", "seeds 6-10"), SN = c(res$SN_b1$mean, res$SN_b2$mean))
src_tab <- data.frame(source = names(res$SN$by_source), s = vapply(names(res$SN$by_source), function(s) folds[[s]]$s, 0),
                      w = vapply(names(res$SN$by_source), function(s) folds[[s]]$w, 0),
                      pi = vapply(names(res$SN$by_source), function(s) folds[[s]]$pi, 0))
for (v in c("S_S", "S_N", "S_K", "S_P", "S_W", "SN", "SK", "SP", "SW", "NP", "WN", "KN", "SN_b1", "SN_b2"))
  src_tab[[v]] <- res[[v]]$by_source[src_tab$source]
src_tab$fallback_common_SN <- fallback_common$value[fallback_common$measure == "SN"][match(src_tab$source, fallback_common$source[fallback_common$measure == "SN"])]
src_tab$targets <- vapply(src_tab$source, function(s) nrow(unique(MPS[MPS$source == s, c("source", "target_uid")])), 0L)
src_tab$instances <- vapply(src_tab$source, function(s) length(unique(MPS$traj_id[MPS$source == s])), 0L)
src_tab$rows <- vapply(src_tab$source, function(s) sum(MPS$source == s), 0L)
tgt <- stats::aggregate(MPS[, c("S_S", "S_N", "S_K", "S_P", "S_W", "SN", "SK", "SP", "SW", "NP", "WN")],
                        list(source = MPS$source, target_uid = MPS$target_uid), mean)
tgt$n_origins <- stats::aggregate(MPS$key, list(MPS$source, MPS$target_uid), length)$x
conv_sub <- MPS[MPS$convergence %in% 0L, ]
conv_res <- data.frame(subset = "KARST fit passed the scale-optimisation check (convergence 0)",
                       rows = nrow(conv_sub), targets = nrow(unique(conv_sub[, c("source", "target_uid")])),
                       sources = length(unique(conv_sub$source)), SN = mean(hmean(conv_sub, "SN")$by_source),
                       SK = mean(hmean(conv_sub, "SK")$by_source), SP = mean(hmean(conv_sub, "SP")$by_source),
                       NP = mean(hmean(conv_sub, "NP")$by_source), WN = mean(hmean(conv_sub, "WN")$by_source),
                       rows_convergence_1 = sum(MPS$convergence %in% 1L))
infl <- do.call(rbind, lapply(names(res$SN$by_source), function(s) { k <- setdiff(names(res$SN$by_source), s)
  data.frame(dropped = s, SN = mean(res$SN$by_source[k]), SK = mean(res$SK$by_source[k]), SP = mean(res$SP$by_source[k]),
             NP = mean(res$NP$by_source[k]), WN = mean(res$WN$by_source[k])) }))

## ---- verdict ----
n_valid <- length(res$SN$by_source); n_pos <- sum(res$SN$by_source > 0)
fb_SN <- fallback_common$value[fallback_common$measure == "SN" & fallback_common$source == "fold mean"]
reg_ok <- local({ rg <- utils::read.delim("manifest/regression.tsv", stringsAsFactors = FALSE); all(rg$conclusion == "pass") })
cond <- list(
  D1_final_s_inside = list(threshold = "0 < s < 1", value = fin_s$value, pass = fin_s$value > 0 && fin_s$value < 1, unit = "s",
                           denominator = paste(nrow(all_s), "rows, all sources"), table = "p1/scores/training_curves.tsv"),
  D1_endpoint_regression = list(threshold = "all pass", value = reg_ok, pass = reg_ok, table = "manifest/regression.tsv"),
  D2_SN = list(threshold = ">= 0.05", value = res$SN$mean, pass = res$SN$mean >= 0.05, unit = "nat per readable cell",
               denominator = paste(nrow(MPS), "rows;", n_valid, "sources"), table = "p1/scores/sources.tsv"),
  D2_SK = list(threshold = ">= 0.05", value = res$SK$mean, pass = res$SK$mean >= 0.05, unit = "nat per readable cell", table = "p1/scores/sources.tsv"),
  D2_SP = list(threshold = "> 0", value = res$SP$mean, pass = res$SP$mean > 0, unit = "nat per readable cell", table = "p1/scores/sources.tsv"),
  D3_majority_SN = list(threshold = paste(">", n_valid / 2, "of", n_valid, "sources"), value = n_pos, pass = n_pos > n_valid / 2,
                        table = "p1/scores/sources.tsv"),
  D3_seed_block_1 = list(threshold = "> 0", value = res$SN_b1$mean, pass = res$SN_b1$mean > 0, table = "p1/scores/seed_blocks.tsv"),
  D3_seed_block_2 = list(threshold = "> 0", value = res$SN_b2$mean, pass = res$SN_b2$mean > 0, table = "p1/scores/seed_blocks.tsv"),
  D4_target_coverage = list(threshold = ">= 0.8", value = target_cov, pass = target_cov >= 0.8,
                            denominator = paste(nrow(den), "(source, target_uid)"), table = "p1/scores/coverage.tsv"),
  D4_common_fallback_SN = list(threshold = "> 0", value = fb_SN, pass = fb_SN > 0, denominator = paste(nrow(TS), "rows"),
                               table = "p1/scores/fallback_common.tsv"))
all_pass <- all(vapply(cond, function(x) isTRUE(x$pass), logical(1)))
verdict <- list(verdict = if (all_pass) "开发通过" else if (fin_s$value == 0) "未达标（最终 s = 0：交付中性结果）" else
                  if (fin_s$value == 1) "未达标（最终 s = 1：交付原 K 的结果）" else "未达标",
                conditions = cond, final_s = fin_s$value, final_w = fin_w$value, final_pi = pi_all,
                final_s_same_data_SN = same_data_SN, fold_s = sapply(folds, `[[`, "s"), fold_w = sapply(folds, `[[`, "w"),
                fold_pi = sapply(folds, `[[`, "pi"), SW = res$SW$mean, NP = res$NP$mean, WN = res$WN$mean, KN = res$KN$mean,
                row_coverage = row_cov, hand_example = hand,
                probability_conservation_max_error = max(QA$conservation_error), negative_probabilities = sum(QA$min_q < 0, na.rm = TRUE))
writeLines(jsonlite::toJSON(verdict, auto_unbox = TRUE, pretty = TRUE, digits = 10), "p1/dev_verdict.json")

## ---- tables ----
wt_ <- function(d, f) utils::write.table(d, file.path("p1/scores", f), sep = "\t", quote = FALSE, row.names = FALSE)
wt_(do.call(rbind, lapply(folds, function(f) as.data.frame(f[c("source", "s", "w", "pi", "n_train_s", "n_train_w")]))), "folds.tsv")
wt_(do.call(rbind, curves), "training_curves.tsv")
wt_(TS, "instances.tsv"); wt_(tgt, "targets.tsv"); wt_(src_tab, "sources.tsv"); wt_(horizons, "horizons.tsv")
wt_(seed_blocks, "seed_blocks.tsv"); wt_(coverage, "coverage.tsv"); wt_(fallback_common, "fallback_common.tsv")
wt_(fallback_per, "fallback_per_method.tsv")
wt_(fb_counts, "fallback_counts.tsv"); wt_(conv_res, "convergence_subset.tsv"); wt_(infl, "influence.tsv")
cat("verdict:", verdict$verdict, "\n"); str(lapply(cond, function(x) c(x$value, x$pass)))
cat("fold s:", verdict$fold_s, " fold w:", verdict$fold_w, " final s:", fin_s$value, " final w:", fin_w$value, "\n")
cat("S-W", res$SW$mean, " N-P", res$NP$mean, " W-N", res$WN$mean, " row coverage", row_cov, "\n")
