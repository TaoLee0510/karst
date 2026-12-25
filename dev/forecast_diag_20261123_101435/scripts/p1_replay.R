# Step 01 (local): lock the Salehi denominators and replay the historical
# scores from the historical objects (TTR p1/collect, TTR inventory, OLD
# fit_summary; all read only). Recomputes the fold pi and s from scratch,
# takes the fold w of OLD/TTR, and compares every anchor with tolerance 1e-10.
#   Rscript scripts/p1_replay.R        (in the run folder)
# Output p1_salehi/eligibility.tsv, historical_replay.tsv, failures.tsv, rows.tsv
TTR <- "../two_timepoint_reliability_20261122_152133"; OLD <- "../p1_p2_20261121_2328"
dir.create("p1_salehi", showWarnings = FALSE)
inv <- file.path(TTR, "p1", "inventory")
o <- utils::read.delim(file.path(inv, "origins.tsv"), stringsAsFactors = FALSE)
ft <- utils::read.delim(file.path(inv, "future_targets.tsv"), stringsAsFactors = FALSE)
fs <- utils::read.delim(file.path(OLD, "p1", "fit_summary.tsv"), stringsAsFactors = FALSE)
folds_ttr <- utils::read.delim(file.path(TTR, "p1", "scores", "folds.tsv"), stringsAsFactors = FALSE)
ins_ttr <- utils::read.delim(file.path(TTR, "p1", "scores", "instances.tsv"), stringsAsFactors = FALSE)
src_ttr <- utils::read.delim(file.path(TTR, "p1", "scores", "sources.tsv"), stringsAsFactors = FALSE)
mj_ttr <- utils::read.delim(file.path(TTR, "p1", "reliability", "major_karyotypes.tsv"), stringsAsFactors = FALSE)
col <- lapply(list.files(file.path(TTR, "p1", "collect"), pattern = "\\.rds$", full.names = TRUE), readRDS)
names(col) <- vapply(col, function(x) x$traj_id, character(1))

## ---- master index: one row per origin x future target ----
ft$key <- paste(ft$traj_id, ft$target_uid, sep = "|")
stopifnot(!any(duplicated(ft$key[ft$target_status == "ok"])))
ok <- ft[ft$target_status == "ok" & ft$window %in% c("main", "long"), ]
ok <- merge(ok, o[, c("traj_id", "n_timepoints", "A_uid", "C_uid", "interval_days", "cells_A", "cells_C", "input_hash", "instance_id")],
            by = "traj_id", suffixes = c("", ".o"))
stopifnot(all(ok$input_hash == ok$input_hash.o))
ok$native_two_point <- ok$n_timepoints == 2L
ok$status_K <- fs$status_K[match(ok$traj_id, fs$id)]
ok$status_K[is.na(ok$status_K)] <- "not_fitted"
M <- ok[ok$window == "main", ]; L <- ok[ok$window == "long", ]

## ---- scores from the TTR collect (formulas of TTR s06_score.R) ----
vec <- list()
for (c in col) for (t in c$targets) if (t$kind == "future") { t$nE <- c$nE; vec[[paste(c$traj_id, t$target_uid, sep = "|")]] <- t }
score_f <- function(t, f, pi) {
  Qk <- (1 - pi) * (0.99 * f$q + 0.01 / t$nE); QO <- pi + (1 - pi) * 0.99 * f$u
  (sum(t$yE * log(Qk)) + (if (t$y_other > 0) t$y_other * log(QO) else 0)) / t$cells
}
fc <- function(key, m, block = "all", w = NA) {
  t <- vec[[key]]
  if (m == "P") return(t$P)
  if (m == "W") { a <- fc(key, "N", block); b <- fc(key, "K", block); if (is.null(a) || is.null(b)) return(NULL)
    return(list(q = (1 - w) * a$q + w * b$q, u = (1 - w) * a$u + w * b$u, q_major = (1 - w) * a$q_major + w * b$q_major)) }
  t$forecast[[m]][[block]]
}
sc <- function(key, m, pi, block = "all", w = NA) { f <- fc(key, m, block, w); if (is.null(f)) NA_real_ else score_f(vec[[key]], f, pi) }
hmean <- function(df, value) {
  df <- df[is.finite(df[[value]]), ]
  if (!nrow(df)) return(list(overall = NA_real_, by_source = numeric(0), n_targets = 0L))
  tgt <- stats::aggregate(df[[value]], list(source = df$source, target_uid = df$target_uid), mean)
  s <- stats::aggregate(tgt$x, list(source = tgt$source), mean)
  list(overall = mean(s$x), by_source = stats::setNames(s$x, s$source), n_targets = nrow(tgt))
}
M$cells <- vapply(M$key, function(k) vec[[k]]$cells, numeric(1)); M$y_other <- vapply(M$key, function(k) vec[[k]]$y_other, numeric(1))
M$ok_K <- vapply(M$key, function(k) !is.null(fc(k, "K")), logical(1)); M$ok_N <- vapply(M$key, function(k) !is.null(fc(k, "N")), logical(1))
s_grid <- c(0, 0.10, 0.25, 0.50, 1); s_tag <- function(s) if (s == 0) "N" else if (s == 1) "K" else sprintf("S%.2f", s)
M$all_s_ok <- M$ok_K & M$ok_N & vapply(M$key, function(k) all(!vapply(c("S0.10", "S0.25", "S0.50"), function(m) is.null(fc(k, m)), logical(1))), logical(1))
sources <- sort(unique(M$source))
folds <- list(); rows <- list()
for (H in sources) {
  trn <- M[M$source != H, ]; trn$r <- trn$y_other / trn$cells
  pi <- min(max(hmean(trn, "r")$overall, 0.001), 0.999)
  tr_s <- M[M$source != H & M$all_s_ok, ]
  curve <- vapply(s_grid, function(s) { tr_s$v <- vapply(tr_s$key, function(k) sc(k, s_tag(s), pi), numeric(1)); hmean(tr_s, "v")$overall }, numeric(1))
  s <- s_grid[which(curve >= max(curve) - 1e-12)[1]]
  w <- folds_ttr$w[folds_ttr$source == H]
  folds[[H]] <- data.frame(source = H, pi = pi, s = s, w = w, pi_ttr = folds_ttr$pi[folds_ttr$source == H], s_ttr = folds_ttr$s[folds_ttr$source == H])
  for (i in which(M$source == H)) { k <- M$key[i]
    rows[[length(rows) + 1L]] <- data.frame(key = k, S_K = sc(k, "K", pi), S_N = sc(k, "N", pi), S_P = sc(k, "P", pi),
      S_W = sc(k, "W", pi, w = w), S_S = sc(k, s_tag(s), pi), S_K_b1 = sc(k, "K", pi, "b1"), S_N_b1 = sc(k, "N", pi, "b1"),
      S_K_b2 = sc(k, "K", pi, "b2"), S_N_b2 = sc(k, "N", pi, "b2"), pi = pi, w = w, s = s) }
}
FO <- do.call(rbind, folds); RS <- do.call(rbind, rows)
M <- merge(M, RS, by = "key")
M$main_pair <- is.finite(M$S_K) & is.finite(M$S_N)
MP <- M[M$main_pair, ]
d <- function(df, a, b) { df$v <- df[[a]] - df[[b]]; hmean(df, "v") }
NP <- d(MP, "S_N", "S_P"); KN <- d(MP, "S_K", "S_N"); WN <- d(MP, "S_W", "S_N"); SN <- d(MP, "S_S", "S_N")
# against TTR's delivered row scores
mm <- match(MP$key, ins_ttr$key)
## ---- major MAE (TTR s09 definition: Q scale, majors equal within a row) ----
mae_of <- function(m) {
  r <- lapply(seq_len(nrow(MP)), function(i) { k <- MP$key[i]; t <- vec[[k]]; f <- fc(k, m); pi <- MP$pi[i]
    if (is.null(f) || !length(f$q_major)) return(NULL)
    Q <- (1 - pi) * (0.99 * f$q_major + 0.01 / t$nE); ob <- t$y_major / t$cells
    data.frame(source = MP$source[i], target_uid = MP$target_uid[i], mae = mean(abs(Q - ob)), tot = abs(sum(Q) - sum(ob)))
  })
  r <- do.call(rbind, r); c(mae = hmean(r, "mae")$overall, total = hmean(r, "tot")$overall)
}
MAE <- sapply(c("K", "N", "P"), mae_of)
## ---- replay table ----
rep_row <- function(item, expected, recomputed, tol, file) data.frame(item = item, expected = expected, recomputed = recomputed,
  abs_diff = abs(recomputed - expected), tolerance = tol, pass = abs(recomputed - expected) <= tol, source_file = file)
tt <- list(
  rep_row("main rows (440)", 440, nrow(M), 0, "TTR p1/inventory/future_targets.tsv"),
  rep_row("main (source, target) (62)", 62, nrow(unique(M[, c("source", "target_uid")])), 0, "same"),
  rep_row("long rows (45)", 45, nrow(L), 0, "same"),
  rep_row("main-pair rows (328)", 328, nrow(MP), 0, "TTR p1/collect"),
  rep_row("main-pair targets (61)", 61, nrow(unique(MP[, c("source", "target_uid")])), 0, "TTR p1/collect"),
  rep_row("sources (6)", 6, length(unique(MP$source)), 0, "TTR p1/collect"),
  rep_row("failed rows (112)", 112, sum(!M$main_pair), 0, "TTR p1/collect"),
  rep_row("failed rows from SA609 (112)", 112, sum(!M$main_pair & M$source == "SA609"), 0, "TTR p1/collect"),
  rep_row("failed rows, fit_failed (62)", 62, sum(!M$main_pair & M$status_K == "fit_failed"), 0, "OLD p1/fit_summary.tsv"),
  rep_row("failed rows, export_failed (50)", 50, sum(!M$main_pair & M$status_K == "export_failed"), 0, "OLD p1/fit_summary.tsv"),
  rep_row("native two-point rows eligible (159)", 159, sum(M$native_two_point), 0, "TTR p1/inventory/origins.tsv"),
  rep_row("native two-point rows scored (117)", 117, sum(MP$native_two_point), 0, "same"),
  rep_row("native two-point origins eligible (47)", 47, length(unique(M$traj_id[M$native_two_point])), 0, "same"),
  rep_row("N-P (+0.749166)", 0.749166, NP$overall, 5e-7, "TTR p1/dev_verdict.json (6 decimals)"),
  rep_row("K-N (-0.980394)", -0.980394, KN$overall, 5e-7, "same"),
  rep_row("W-N (+0.001004)", 0.001004, WN$overall, 5e-7, "OLD p1/verdict.json (6 decimals)"),
  rep_row("S-N (0)", 0, SN$overall, 1e-10, "TTR p1/dev_verdict.json"),
  rep_row("fold s all 0 (count of folds with s = 0)", 6, sum(FO$s == 0), 0, "TTR p1/scores/folds.tsv"),
  rep_row("fold pi max |recomputed - TTR|", 0, max(abs(FO$pi - FO$pi_ttr)), 1e-10, "TTR p1/scores/folds.tsv"),
  rep_row("row S_K max |recomputed - TTR|", 0, max(abs(MP$S_K - ins_ttr$S_K[mm])), 1e-10, "TTR p1/scores/instances.tsv"),
  rep_row("row S_N max |recomputed - TTR|", 0, max(abs(MP$S_N - ins_ttr$S_N[mm])), 1e-10, "same"),
  rep_row("row S_P max |recomputed - TTR|", 0, max(abs(MP$S_P - ins_ttr$S_P[mm])), 1e-10, "same"),
  rep_row("row S_W max |recomputed - TTR|", 0, max(abs(MP$S_W - ins_ttr$S_W[mm])), 1e-10, "same"),
  rep_row("major MAE K (0.036790)", 0.036790, MAE["mae", "K"], 5e-7, "TTR p1/reliability/major_karyotypes.tsv"),
  rep_row("major MAE N (0.053435)", 0.053435, MAE["mae", "N"], 5e-7, "same"),
  rep_row("major MAE P (0.053833)", 0.053833, MAE["mae", "P"], 5e-7, "same"),
  rep_row("major MAE K exact vs TTR table", mj_ttr$mae[mj_ttr$method == "K" & mj_ttr$horizon == "all main"], MAE["mae", "K"], 1e-10, "same"),
  rep_row("major MAE N exact vs TTR table", mj_ttr$mae[mj_ttr$method == "N" & mj_ttr$horizon == "all main"], MAE["mae", "N"], 1e-10, "same"),
  rep_row("major MAE P exact vs TTR table", mj_ttr$mae[mj_ttr$method == "P" & mj_ttr$horizon == "all main"], MAE["mae", "P"], 1e-10, "same"),
  rep_row("major total abs err K exact vs TTR table", mj_ttr$total_abs_err[mj_ttr$method == "K" & mj_ttr$horizon == "all main"], MAE["total", "K"], 1e-10, "same"),
  rep_row("major total abs err N exact vs TTR table", mj_ttr$total_abs_err[mj_ttr$method == "N" & mj_ttr$horizon == "all main"], MAE["total", "N"], 1e-10, "same"))
HR <- do.call(rbind, tt)
utils::write.table(HR, "p1_salehi/historical_replay.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
utils::write.table(FO, "p1_salehi/folds_replay.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
## ---- eligibility and failures ----
el <- rbind(
  data.frame(item = "main rows", value = nrow(M)), data.frame(item = "main (source, target)", value = nrow(unique(M[, c("source", "target_uid")]))),
  data.frame(item = "main origins", value = length(unique(M$traj_id))), data.frame(item = "main-pair rows", value = nrow(MP)),
  data.frame(item = "main-pair targets", value = nrow(unique(MP[, c("source", "target_uid")]))),
  data.frame(item = "main-pair origins", value = length(unique(MP$traj_id))), data.frame(item = "long rows", value = nrow(L)),
  data.frame(item = "native two-point origins (eligible)", value = length(unique(M$traj_id[M$native_two_point]))),
  data.frame(item = "native two-point rows (eligible)", value = sum(M$native_two_point)),
  data.frame(item = "native two-point rows (scored)", value = sum(MP$native_two_point)))
for (s in sources) el <- rbind(el, data.frame(item = paste0("main rows / main-pair rows / targets, ", s),
  value = paste(sum(M$source == s), sum(MP$source == s), nrow(unique(M[M$source == s, c("source", "target_uid")])), sep = " / ")))
utils::write.table(el, "p1_salehi/eligibility.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
FA <- M[!M$main_pair, c("key", "traj_id", "source", "target_uid", "horizon_days", "status_K", "native_two_point")]
utils::write.table(FA, "p1_salehi/failures.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
keep <- c("key", "traj_id", "instance_id", "source", "target_uid", "depth", "horizon_days", "window", "n_timepoints", "native_two_point",
          "A_uid", "C_uid", "interval_days", "cells_A", "cells_C", "input_hash", "status_K", "cells", "y_other", "main_pair",
          "pi", "w", "s", "S_K", "S_N", "S_P", "S_W", "S_S", "S_K_b1", "S_N_b1", "S_K_b2", "S_N_b2")
utils::write.table(M[, keep], "p1_salehi/rows.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
print(HR[, c("item", "expected", "recomputed", "pass")], row.names = FALSE)
cat("all pass:", all(HR$pass), "\n")
