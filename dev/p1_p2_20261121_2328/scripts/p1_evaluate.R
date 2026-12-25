# P1 development evaluation (local; reads p1/collect/*.rds and p1/inventory/).
#   Rscript scripts/p1_evaluate.R      (run in the run folder)
# Score of one instance x target, per interpretable target cell:
#   S = [sum_{k in E} y_k log Q_k + y_OTHER log pi] / N,
#   Q_k = (1 - pi) [0.99 q_k + 0.01 / |E|], Q_OTHER = pi,
# q the method's probability on E (seed-averaged, each seed normalised).
# Levels: instances of one target -> targets of one source -> sources, equal
# weights at each level. Folds: leave one source out; w (grid 0, 0.05, ..., 1,
# ties <= 1e-12 to the smaller) and pi (hierarchical mean of y_OTHER / N over the
# main-window rows of the training sources, clipped to [0.001, 0.999]) from the
# training sources; final w and pi from all sources.
# Main pairing: K and N each with 10 valid seeds at the target and P
# computable. Fallback analysis: every scorable main-window row; where K or N
# fails, K, N and W are P.
# Writes p1/{fold_weights,target_scores,source_scores,instance_scores,failures,
# decomposition,horizon,secondary,history,influence,f16,alfak}.tsv,
# p1/verdict.json and prints the verdict.
suppressWarnings(dir.create("p1", showWarnings = FALSE))
inv <- "p1/inventory"
ot <- utils::read.delim(file.path(inv, "origins_targets.tsv"), stringsAsFactors = FALSE)
den <- utils::read.delim(file.path(inv, "targets_main.tsv"), stringsAsFactors = FALSE)
inst_tab <- utils::read.delim(file.path(inv, "instances.tsv"), stringsAsFactors = FALSE)
files <- list.files("p1/collect", pattern = "\\.rds$", full.names = TRUE)
col <- lapply(files, readRDS)
names(col) <- vapply(col, function(x) x$instance_id, character(1))
w_grid <- col[[1]]$w_grid
tags <- c("K_F1", "N_F1", "A_F1", "K_F16", "N_F16")

## ---- rows: one per instance x target ----
rows <- list(); vec <- list()
for (c in col) for (t in c$targets) {
  key <- paste(c$instance_id, t$target_uid, sep = "|")
  ok <- vapply(tags, function(g) !is.null(t$q[[g]]$all), logical(1))
  okb <- vapply(tags, function(g) !is.null(t$q[[g]]$b1) && !is.null(t$q[[g]]$b2), logical(1))
  rows[[key]] <- data.frame(key = key, instance_id = c$instance_id, source = t$source, target_uid = t$target_uid,
                            days = t$days, window = t$window, depth = t$depth, cells = t$cells, y_other = t$y_other,
                            nE = t$nE, status_K = c$status_K, status_A = c$status_A,
                            ok_K1 = ok[["K_F1"]], ok_N1 = ok[["N_F1"]], ok_A1 = ok[["A_F1"]],
                            ok_K16 = ok[["K_F16"]], ok_N16 = ok[["N_F16"]], okb_K1 = okb[["K_F1"]], okb_N1 = okb[["N_F1"]],
                            stringsAsFactors = FALSE)
  vec[[key]] <- t
}
R <- do.call(rbind, rows); rownames(R) <- NULL
R$main_pair <- R$ok_K1 & R$ok_N1
R$f16_pair <- R$ok_K16 & R$ok_N16
M <- R[R$window == "main", ]
L <- R[R$window == "long", ]

## ---- scores ----
score_q <- function(t, q, pi) {
  qq <- 0.99 * q + 0.01 / t$nE
  (sum(t$yE * log((1 - pi) * qq)) + (if (t$y_other > 0) t$y_other * log(pi) else 0)) / t$cells
}
score_E <- function(t, q) sum(t$yE * log(0.99 * q + 0.01 / t$nE)) / sum(t$yE)
qv <- function(key, method, block = "all", w = NA, fallback = FALSE, F = "1") {
  t <- vec[[key]]
  get <- function(g) t$q[[paste0(g, "_F", F)]][[block]]
  if (method == "P") return(t$qP)
  kq <- get("K"); nq <- get("N")
  if (fallback && (is.null(kq) || is.null(nq))) return(t$qP)
  switch(method, K = kq, N = nq, A = t$q$A_F1[[block]], W = (1 - w) * nq + w * kq)
}
row_score <- function(key, method, pi, ...) { q <- qv(key, method, ...); if (is.null(q)) NA_real_ else score_q(vec[[key]], q, pi) }
# hierarchical mean: instances -> targets -> sources; returns overall and per source
hmean <- function(df, value) {
  df <- df[is.finite(df[[value]]), ]
  if (!nrow(df)) return(list(overall = NA_real_, by_source = stats::setNames(numeric(0), character(0)), n_targets = 0))
  tgt <- stats::aggregate(df[[value]], list(source = df$source, target_uid = df$target_uid), mean)
  src <- stats::aggregate(tgt$x, list(source = tgt$source), mean)
  list(overall = mean(src$x), by_source = stats::setNames(src$x, src$source), n_targets = nrow(tgt))
}
pi_of <- function(df) {
  df$r <- df$y_other / df$cells
  min(max(hmean(df, "r")$overall, 0.001), 0.999)
}
choose_w <- function(df) {
  vals <- vapply(w_grid, function(w) {
    df$s <- vapply(df$key, function(k) score_q(vec[[k]], qv(k, "W", w = w), 0.5), numeric(1))
    hmean(df, "s")$overall
  }, numeric(1))
  best <- max(vals)
  list(w = w_grid[which(vals >= best - 1e-12)[1]], curve = vals)
}

sources <- sort(unique(M$source))
MP <- M[M$main_pair, ]
valid_sources <- sort(unique(MP$source))

## ---- outer folds ----
folds <- list(); fold_rows <- list()
for (s in valid_sources) {
  train <- MP[MP$source != s, ]
  cw <- choose_w(train)
  pis <- pi_of(M[M$source != s, ])
  folds[[s]] <- list(source = s, w = cw$w, pi = pis, curve = cw$curve)
  held <- MP[MP$source == s, ]
  for (k in held$key) {
    fold_rows[[length(fold_rows) + 1L]] <- data.frame(
      key = k, source = s, target_uid = vec[[k]]$target_uid, days = vec[[k]]$days, w = cw$w, pi = pis,
      S_W = row_score(k, "W", pis, w = cw$w), S_N = row_score(k, "N", pis), S_K = row_score(k, "K", pis),
      S_P = row_score(k, "P", pis), S_A = row_score(k, "A", pis),
      S_W_b1 = row_score(k, "W", pis, block = "b1", w = cw$w), S_N_b1 = row_score(k, "N", pis, block = "b1"),
      S_W_b2 = row_score(k, "W", pis, block = "b2", w = cw$w), S_N_b2 = row_score(k, "N", pis, block = "b2"),
      stringsAsFactors = FALSE)
  }
}
FR <- do.call(rbind, fold_rows)
FR$instance_id <- sub("\\|.*$", "", FR$key)
for (d in c("WN", "WK", "WP", "WN_b1", "WN_b2")) {
  a <- switch(d, WN = c("S_W", "S_N"), WK = c("S_W", "S_K"), WP = c("S_W", "S_P"), WN_b1 = c("S_W_b1", "S_N_b1"),
              WN_b2 = c("S_W_b2", "S_N_b2"))
  FR[[d]] <- FR[[a[1]]] - FR[[a[2]]]
}
per_source <- function(df, value) { h <- hmean(df, value); h$by_source }
fold_mean <- function(df, value) { v <- per_source(df, value); list(mean = mean(v), by_source = v) }
res <- lapply(c(WN = "WN", WK = "WK", WP = "WP", WN_b1 = "WN_b1", WN_b2 = "WN_b2", S_W = "S_W", S_N = "S_N",
                S_K = "S_K", S_P = "S_P"), function(v) fold_mean(FR, v))

## ---- final w, pi ----
final <- choose_w(MP); final_pi <- pi_of(M)

## ---- coverage, fallback ----
cov_num <- unique(MP[, c("source", "target_uid")])
coverage <- nrow(merge(den, cov_num)) / nrow(den)
fb_rows <- list()
for (s in valid_sources) {
  f <- folds[[s]]
  for (k in M$key[M$source == s]) fb_rows[[length(fb_rows) + 1L]] <- data.frame(
    key = k, source = s, target_uid = vec[[k]]$target_uid, fallback = !(k %in% MP$key),
    WN = row_score(k, "W", f$pi, w = f$w, fallback = TRUE) - row_score(k, "N", f$pi, fallback = TRUE),
    WK = row_score(k, "W", f$pi, w = f$w, fallback = TRUE) - row_score(k, "K", f$pi, fallback = TRUE),
    WP = row_score(k, "W", f$pi, w = f$w, fallback = TRUE) - row_score(k, "P", f$pi), stringsAsFactors = FALSE)
}
FB <- do.call(rbind, fb_rows)
fallback <- lapply(c(WN = "WN", WK = "WK", WP = "WP"), function(v) fold_mean(FB, v))

## ---- verdict ----
n_valid <- length(valid_sources)
n_pos <- sum(res$WN$by_source > 0)
cond <- c(
  w_inside = final$w > 0 && final$w < 1,
  WN_ge_0.05 = res$WN$mean >= 0.05,
  WK_ge_0.05 = res$WK$mean >= 0.05,
  WP_gt_0 = res$WP$mean > 0,
  majority_WN_pos = n_pos > n_valid / 2,
  block1_WN_pos = res$WN_b1$mean > 0,
  block2_WN_pos = res$WN_b2$mean > 0,
  coverage_ge_0.8 = coverage >= 0.8,
  fallback_WN_pos = fallback$WN$mean > 0
)
verdict <- if (!cond[["coverage_ge_0.8"]] || !cond[["fallback_WN_pos"]]) "证据不足" else
  if (final$w == 0) "当前设计中选择无额外预报收益（w=0）" else
  if (final$w == 1) "最优为纯 K（w=1），不宣称混合获益" else
  if (all(cond)) "通过开发条件" else "未通过开发条件"

## ---- tables ----
fw <- do.call(rbind, lapply(folds, function(f) data.frame(held_out = f$source, w = f$w, pi = f$pi,
                                                         n_train_sources = n_valid - 1L)))
fw <- rbind(fw, data.frame(held_out = "(final, all sources)", w = final$w, pi = final_pi, n_train_sources = n_valid))
utils::write.table(fw, "p1/fold_weights.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
curves <- do.call(rbind, c(lapply(folds, function(f) data.frame(fold = f$source, w = w_grid, train_score = f$curve)),
                           list(data.frame(fold = "final", w = w_grid, train_score = final$curve))))
utils::write.table(curves, "p1/w_curves.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
utils::write.table(FR, "p1/instance_scores.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
tgt <- stats::aggregate(FR[, c("S_W", "S_N", "S_K", "S_P", "WN", "WK", "WP", "WN_b1", "WN_b2")],
                        list(source = FR$source, target_uid = FR$target_uid), mean)
tgt$n_instances <- stats::aggregate(FR$S_W, list(FR$source, FR$target_uid), length)$x
utils::write.table(tgt, "p1/target_scores.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
ss <- data.frame(source = valid_sources, w = fw$w[match(valid_sources, fw$held_out)],
                 pi = fw$pi[match(valid_sources, fw$held_out)],
                 S_W = res$S_W$by_source[valid_sources], S_N = res$S_N$by_source[valid_sources],
                 S_K = res$S_K$by_source[valid_sources], S_P = res$S_P$by_source[valid_sources],
                 WN = res$WN$by_source[valid_sources], WK = res$WK$by_source[valid_sources],
                 WP = res$WP$by_source[valid_sources], WN_b1 = res$WN_b1$by_source[valid_sources],
                 WN_b2 = res$WN_b2$by_source[valid_sources],
                 fallback_WN = fallback$WN$by_source[valid_sources],
                 n_targets = as.integer(table(tgt$source)[valid_sources]),
                 n_instances = vapply(valid_sources, function(s) length(unique(FR$instance_id[FR$source == s])), integer(1)),
                 n_rows = as.integer(table(FR$source)[valid_sources]),
                 den_targets = as.integer(table(den$source)[valid_sources]))
utils::write.table(ss, "p1/source_scores.tsv", sep = "\t", quote = FALSE, row.names = FALSE)

## ---- failures and denominators ----
fs <- utils::read.delim("p1/fit_summary.tsv", stringsAsFactors = FALSE)
fail <- data.frame(
  item = c("trajectories fitted (attempted)", "KARST fit ok", "KARST fit failed (domain coverage)", "KARST export failed",
           "alfak on E ok", "alfak historical fit failed", "trajectories with a scorable main target",
           "instances", "instances with a main target", "main rows (instance x target)", "main rows in main pairing",
           "main rows K or N without 10 valid seeds (fit ok)", "main rows without a KARST fit",
           "main rows with A (10 seeds)", "coverage denominator (source, target)", "covered (source, target)",
           "long rows (>60 d)", "long rows in pairing"),
  n = c(nrow(fs), sum(fs$status_K == "ok"), sum(fs$status_K == "fit_failed"), sum(fs$status_K == "export_failed"),
        sum(fs$status_A == "ok"), sum(fs$status_A == "alfak_fit_failed_historical"),
        length(unique(ot$traj_id[ot$window == "main" & ot$target_status == "ok"])),
        nrow(inst_tab), sum(inst_tab$n_main_targets > 0), nrow(M), nrow(MP),
        sum(!M$main_pair & M$status_K == "ok"), sum(M$status_K != "ok"), sum(M$main_pair & M$ok_A1),
        nrow(den), nrow(merge(den, cov_num)), nrow(L), sum(L$main_pair)))
utils::write.table(fail, "p1/failures.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
seed_fail <- do.call(rbind, lapply(col, function(c) do.call(rbind, lapply(names(c$seed_status), function(g)
  data.frame(instance_id = c$instance_id, forecast = g, status = names(table(c$seed_status[[g]])),
             n = as.integer(table(c$seed_status[[g]])), stringsAsFactors = FALSE)))))
utils::write.table(stats::aggregate(n ~ forecast + status, seed_fail, sum), "p1/seed_status.tsv", sep = "\t",
                   quote = FALSE, row.names = FALSE)

## ---- decomposition by the source of each value, horizon strata ----
cats <- c("domain", "observed_level", "trend", "OTHER")
dec_rows <- list()
for (i in seq_len(nrow(FR))) {
  k <- FR$key[i]; t <- vec[[k]]; pi <- FR$pi[i]
  for (m in c("W", "N", "K", "P")) {
    q <- qv(k, m, w = FR$w[i])
    lq <- log((1 - pi) * (0.99 * q + 0.01 / t$nE))
    part <- vapply(cats[1:3], function(cc) sum((t$yE * lq)[t$category %in% cc]) / t$cells, numeric(1))
    dec_rows[[length(dec_rows) + 1L]] <- data.frame(key = k, source = FR$source[i], target_uid = FR$target_uid[i],
      method = m, category = cats, contribution = c(part, if (t$y_other > 0) t$y_other * log(pi) / t$cells else 0),
      cell_fraction = c(vapply(cats[1:3], function(cc) sum(t$yE[t$category %in% cc]) / t$cells, numeric(1)),
                        t$y_other / t$cells), stringsAsFactors = FALSE)
  }
}
DEC <- do.call(rbind, dec_rows)
dec <- do.call(rbind, lapply(split(DEC, list(DEC$method, DEC$category), drop = TRUE), function(d)
  data.frame(method = d$method[1], category = d$category[1], contribution = hmean(d, "contribution")$overall,
             cell_fraction = hmean(d, "cell_fraction")$overall)))
utils::write.table(dec, "p1/decomposition.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
FR$stratum <- cut(FR$days, c(0, 15, 30, 60), labels = c("(0,15]", "(15,30]", "(30,60]"))
hz <- do.call(rbind, lapply(levels(FR$stratum), function(s) {
  d <- FR[FR$stratum == s, ]
  data.frame(stratum = s, n_rows = nrow(d), n_targets = nrow(unique(d[, c("source", "target_uid")])),
             n_sources = length(unique(d$source)), WN = hmean(d, "WN")$overall, WK = hmean(d, "WK")$overall,
             WP = hmean(d, "WP")$overall, S_W = hmean(d, "S_W")$overall, S_N = hmean(d, "S_N")$overall)
}))
# long window: each row scored with its source's fold w and pi
LP <- L[L$main_pair & L$source %in% valid_sources, ]
long <- if (nrow(LP)) {
  LP$S_W <- mapply(function(k, s) row_score(k, "W", folds[[s]]$pi, w = folds[[s]]$w), LP$key, LP$source)
  LP$S_N <- mapply(function(k, s) row_score(k, "N", folds[[s]]$pi), LP$key, LP$source)
  LP$S_K <- mapply(function(k, s) row_score(k, "K", folds[[s]]$pi), LP$key, LP$source)
  LP$S_P <- mapply(function(k, s) row_score(k, "P", folds[[s]]$pi), LP$key, LP$source)
  LP$WN <- LP$S_W - LP$S_N; LP$WK <- LP$S_W - LP$S_K; LP$WP <- LP$S_W - LP$S_P
  data.frame(stratum = ">60", n_rows = nrow(LP), n_targets = nrow(unique(LP[, c("source", "target_uid")])),
             n_sources = length(unique(LP$source)), WN = hmean(LP, "WN")$overall, WK = hmean(LP, "WK")$overall,
             WP = hmean(LP, "WP")$overall, S_W = hmean(LP, "S_W")$overall, S_N = hmean(LP, "S_N")$overall)
} else data.frame(stratum = ">60", n_rows = 0, n_targets = 0, n_sources = 0, WN = NA, WK = NA, WP = NA, S_W = NA, S_N = NA)
utils::write.table(rbind(hz, long), "p1/horizon.tsv", sep = "\t", quote = FALSE, row.names = FALSE)

## ---- secondary: appearance AUC, score inside E ----
sec_rows <- lapply(seq_len(nrow(FR)), function(i) {
  k <- FR$key[i]; t <- vec[[k]]; wi <- match(FR$w[i], w_grid)
  data.frame(key = k, source = FR$source[i], target_uid = FR$target_uid[i],
             auc_W = t$auc_W[wi], auc_N = t$auc[["N"]], auc_K = t$auc[["K"]], auc_A = t$auc[["A"]], auc_P = t$auc[["P"]],
             E_W = score_E(t, qv(k, "W", w = FR$w[i])), E_N = score_E(t, qv(k, "N")), E_K = score_E(t, qv(k, "K")),
             E_P = score_E(t, qv(k, "P")))
})
SEC <- do.call(rbind, sec_rows)
sec <- data.frame(measure = names(SEC)[-(1:3)],
                  value = vapply(names(SEC)[-(1:3)], function(v) hmean(SEC, v)$overall, numeric(1)),
                  n_rows = vapply(names(SEC)[-(1:3)], function(v) sum(is.finite(SEC[[v]])), integer(1)))
utils::write.table(sec, "p1/secondary.tsv", sep = "\t", quote = FALSE, row.names = FALSE)

## ---- F 16 sensitivity (fold w from F 1) ----
f16 <- do.call(rbind, lapply(valid_sources, function(s) {
  f <- folds[[s]]; ks <- M$key[M$source == s & M$main_pair & M$f16_pair]
  if (!length(ks)) return(NULL)
  data.frame(key = ks, source = s, target_uid = vapply(ks, function(k) vec[[k]]$target_uid, numeric(1)),
             WN = vapply(ks, function(k) row_score(k, "W", f$pi, w = f$w, F = "16") - row_score(k, "N", f$pi, F = "16"), numeric(1)),
             WK = vapply(ks, function(k) row_score(k, "W", f$pi, w = f$w, F = "16") - row_score(k, "K", f$pi, F = "16"), numeric(1)),
             WP = vapply(ks, function(k) row_score(k, "W", f$pi, w = f$w, F = "16") - row_score(k, "P", f$pi), numeric(1)))
}))
f16s <- data.frame(measure = c("WN", "WK", "WP"), fold_mean = vapply(c("WN", "WK", "WP"), function(v) fold_mean(f16, v)$mean, numeric(1)),
                   n_rows = nrow(f16))
utils::write.table(f16s, "p1/f16.tsv", sep = "\t", quote = FALSE, row.names = FALSE)

## ---- alfak on the common set ----
AF <- FR[is.finite(FR$S_A), ]
AF$AW <- AF$S_A - AF$S_W; AF$AN <- AF$S_A - AF$S_N; AF$AK <- AF$S_A - AF$S_K; AF$AP <- AF$S_A - AF$S_P
alf <- data.frame(measure = c("A-W", "A-N", "A-K", "A-P"),
                  fold_mean = vapply(c("AW", "AN", "AK", "AP"), function(v) fold_mean(AF, v)$mean, numeric(1)),
                  n_rows = nrow(AF), n_main_rows = nrow(FR),
                  A_unavailable_rows = sum(!is.finite(FR$S_A)))
utils::write.table(alf, "p1/alfak.tsv", sep = "\t", quote = FALSE, row.names = FALSE)

## ---- influence: leave one source out of the summary ----
infl <- do.call(rbind, lapply(valid_sources, function(s) {
  keep <- setdiff(valid_sources, s)
  data.frame(dropped = s, WN = mean(res$WN$by_source[keep]), WK = mean(res$WK$by_source[keep]),
             WP = mean(res$WP$by_source[keep]), final_w_without = choose_w(MP[MP$source != s, ])$w)
}))
utils::write.table(infl, "p1/influence.tsv", sep = "\t", quote = FALSE, row.names = FALSE)

## ---- history check (seeds 1-5, extend ll_E) ----
ev_file <- "../results/realdata/extend/evaluation.rds"
hist <- NULL
if (file.exists(ev_file)) {
  ev <- readRDS(ev_file)$rows
  ev <- ev[ev$list == "ext" & ev$method %in% c("karst", "neutral_karst"), ]
  hrows <- list()
  for (k in names(vec)) {
    t <- vec[[k]]; id <- sub("\\|.*$", "", k)
    for (Fx in c("1", "16")) {
      hk <- t$hist[[paste0("K_F", Fx)]]; hn <- t$hist[[paste0("N_F", Fx)]]
      if (is.null(hk) || is.null(hn)) next
      hrows[[length(hrows) + 1L]] <- data.frame(id = id, uid = t$target_uid, F = as.numeric(Fx),
        new_K = hk[["ll_E"]], new_N = hn[["ll_E"]], new_K_orig = hk[["ll_E_orig_part"]], new_N_orig = hn[["ll_E_orig_part"]],
        new_K_new = hk[["ll_E_new_part"]], new_N_new = hn[["ll_E_new_part"]])
    }
  }
  H <- do.call(rbind, hrows)
  ek <- ev[ev$method == "karst", ]; en <- ev[ev$method == "neutral_karst", ]
  H$old_K <- ek$ll_E[match(paste(H$id, H$uid, H$F), paste(ek$id, ek$uid, ek$F))]
  H$old_N <- en$ll_E[match(paste(H$id, H$uid, H$F), paste(en$id, en$uid, en$F))]
  H$group <- ek$group[match(paste(H$id, H$uid, H$F), paste(ek$id, ek$uid, ek$F))]
  hist <- do.call(rbind, lapply(c(1, 16), function(Fx) {
    d <- H[H$F == Fx & H$group %in% "confirm" & is.finite(H$old_K) & is.finite(H$old_N), ]
    data.frame(F = Fx, trajectories = length(unique(d$id)), pairs = nrow(d),
               old_K_minus_N = mean(d$old_K - d$old_N), new_K_minus_N = mean(d$new_K - d$new_N),
               new_orig_part = mean(d$new_K_orig - d$new_N_orig), new_added_part = mean(d$new_K_new - d$new_N_new),
               max_abs_K_diff = max(abs(d$new_K - d$old_K)), cor_K = stats::cor(d$new_K, d$old_K))
  }))
  utils::write.table(hist, "p1/history.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
  utils::write.table(H, "p1/history_rows.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
}

## ---- verdict ----
out <- list(verdict = verdict, conditions = as.list(cond), final_w = final$w, final_pi = final_pi,
            fold_mean = lapply(res[c("WN", "WK", "WP", "WN_b1", "WN_b2")], function(r) r$mean),
            by_source = lapply(res[c("WN", "WK", "WP")], function(r) as.list(r$by_source)),
            n_sources_valid = n_valid, n_sources_WN_pos = n_pos, coverage = coverage,
            fallback = lapply(fallback, function(r) r$mean),
            denominators = list(sources = n_valid, targets = nrow(tgt), instances = length(unique(FR$instance_id)),
                                rows = nrow(FR), coverage_denominator = nrow(den)))
writeLines(jsonlite::toJSON(out, auto_unbox = TRUE, pretty = TRUE, digits = 8), "p1/verdict.json")
cat("P1 verdict:", verdict, "\n"); print(unlist(cond)); cat("final w", final$w, " pi", final_pi, "\n")
print(fw); print(ss[, c("source", "w", "WN", "WK", "WP", "WN_b1", "WN_b2", "fallback_WN", "n_targets", "n_instances")])
cat("fold means: WN", res$WN$mean, " WK", res$WK$mean, " WP", res$WP$mean, " b1", res$WN_b1$mean, " b2", res$WN_b2$mean, "\n")
cat("coverage", coverage, " fallback WN", fallback$WN$mean, "\n")
if (!is.null(hist)) print(hist)
