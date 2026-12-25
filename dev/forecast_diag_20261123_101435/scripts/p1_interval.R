# Step 05 (local): reliability of two-point prediction intervals for "the observed
# frequency of a preset major karyotype (and of OTHER) at a given future depth n".
#   Rscript scripts/p1_interval.R [COLLECT_DIR ROWS_TSV OUT_PREFIX METHODS [TRAJ_IDS]]
# ROWS_TSV: step 01 rows (pi from every eligible main row; events from main_pair rows)
# Baseline: binomial central interval with the frozen Q (TTR s09 definition).
# Candidate (one, fixed): beta-binomial with mean Q and one intra-class correlation rho
# per method x event type (major, OTHER), 0 <= rho <= 0.99 (rho = 0 is binomial),
# fitted on the training sources of each outer fold (leave one source out) by the
# hierarchically weighted marginal log likelihood (event weight 1 / majors in row,
# rows -> targets -> sources equal). Training rows are scored with an inner pi
# from the sources other than the held-out source and the row's own source, so
# no held-out target enters (directly or through pi). A non-finite likelihood or
# failed optimisation falls back to binomial and is flagged.
# Coverage: per row the majors are averaged first (new main measure), then rows ->
# targets -> sources; the old event-pooled measure is reported beside it.
# Interval score (per event, frequency units): width + (2/alpha)(distance outside).
args <- commandArgs(TRUE)
coll <- if (length(args) >= 1) args[[1]] else "results/p1_salehi/collect"
rows_file <- if (length(args) >= 2) args[[2]] else "p1_salehi/rows.tsv"
prefix <- if (length(args) >= 3) args[[3]] else "p1_salehi/interval"
methods <- if (length(args) >= 4) strsplit(args[[4]], ",")[[1]] else c("K", "N", "P")
Rall <- utils::read.delim(rows_file, stringsAsFactors = FALSE)
Rall <- Rall[Rall$window == "main", ]   # pi: every eligible main row (failed origins included)
R <- if ("main_pair" %in% names(Rall)) Rall[Rall$main_pair, ] else Rall   # events: rows with every method
if (length(args) >= 5) R <- R[R$traj_id %in% strsplit(args[[5]], ",")[[1]], ]
col <- lapply(list.files(coll, pattern = "\\.rds$", full.names = TRUE), readRDS)
names(col) <- vapply(col, function(x) x$traj_id, character(1))
hmean <- function(df, value) {
  df <- df[is.finite(df[[value]]), ]
  if (!nrow(df)) return(list(overall = NA_real_, by_source = numeric(0)))
  tgt <- stats::aggregate(df[[value]], list(source = df$source, target_uid = df$target_uid), mean)
  s <- stats::aggregate(tgt$x, list(source = tgt$source), mean)
  list(overall = mean(s$x), by_source = stats::setNames(s$x, s$source))
}
pi_of <- function(d) { d$r <- d$y_other / d$cells; min(max(hmean(d, "r")$overall, 0.001), 0.999) }
sources <- sort(unique(R$source))
# events: one row per (origin x target row, method, event)
ev <- list()
for (i in seq_len(nrow(R))) {
  r <- R[i, ]; c <- col[[r$traj_id]]; if (is.null(c)) next
  t <- Filter(function(z) z$target_uid == r$target_uid, c$targets); if (!length(t)) next; t <- t[[1]]
  for (m in methods) {
    f <- if (m == "P") t$P else t$forecast[[m]]$all
    if (is.null(f)) next
    ev[[length(ev) + 1L]] <- data.frame(key = r$key, traj_id = r$traj_id, source = r$source, target_uid = r$target_uid, method = m,
      event = c(rep("major", length(f$q_major)), "OTHER"), q = c(f$q_major, NA), u = f$u, nE = c$nE,
      y = c(t$y_major, t$y_other), n = t$cells, n_in_row = c(rep(length(f$q_major), length(f$q_major)), 1L), stringsAsFactors = FALSE)
  }
}
EV <- do.call(rbind, ev)
Qof <- function(e, pi) ifelse(e$event == "major", (1 - pi) * (0.99 * e$q + 0.01 / e$nE), pi + (1 - pi) * 0.99 * e$u)
# hierarchical weights of events within a set: 1/n_in_row, rows of a target equal, targets of a source equal, sources equal
hweights <- function(e) {
  w <- 1 / e$n_in_row
  rows_per_target <- stats::ave(e$key, e$source, e$target_uid, FUN = function(k) length(unique(k)))
  targets_per_source <- stats::ave(paste(e$source, e$target_uid), e$source, FUN = function(k) length(unique(k)))
  w / as.numeric(rows_per_target) / as.numeric(targets_per_source) / length(unique(e$source))
}
ldbb <- function(y, n, Q, rho) {
  if (rho <= 1e-12) return(stats::dbinom(y, n, Q, log = TRUE))
  a <- Q * (1 - rho) / rho; b <- (1 - Q) * (1 - rho) / rho
  lchoose(n, y) + lbeta(y + a, n - y + b) - lbeta(a, b)
}
fit_rho <- function(e, Q) {
  w <- hweights(e)
  nll <- function(rho) -sum(w * ldbb(e$y, e$n, Q, rho))
  o <- tryCatch(stats::optimize(nll, c(0, 0.99), tol = 1e-8), error = function(err) NULL)
  if (is.null(o) || !is.finite(o$objective)) return(list(rho = 0, flag = "fallback_binomial"))
  # the binomial end point itself is a candidate
  if (nll(0) <= o$objective) return(list(rho = 0, flag = "binomial_best"))
  list(rho = o$minimum, flag = if (o$minimum > 0.99 - 1e-6) "upper_bound" else "estimated")
}
bb_interval <- function(n, Q, rho, level) {
  a <- (1 - level) / 2
  if (rho <= 1e-12) return(c(stats::qbinom(a, n, Q), stats::qbinom(1 - a, n, Q)))
  y <- 0:n; p <- exp(ldbb(y, n, Q, rho)); p <- p / sum(p); cdf <- cumsum(p)
  c(y[which(cdf >= a - 1e-12)[1]], y[which(cdf >= 1 - a - 1e-12)[1]])
}
res <- list(); rhos <- list()
for (H in sources) {
  pi_H <- pi_of(Rall[Rall$source != H, ])
  for (m in methods) for (et in c("major", "OTHER")) {
    tr <- EV[EV$method == m & EV$event == et & EV$source != H, ]
    if (nrow(tr)) {
      pin <- vapply(unique(tr$source), function(S) pi_of(Rall[!(Rall$source %in% c(H, S)), ]), numeric(1))
      Qtr <- Qof(tr, pin[tr$source])
      fr <- fit_rho(tr, Qtr)
    } else fr <- list(rho = 0, flag = "no_training")
    rhos[[length(rhos) + 1L]] <- data.frame(fold = H, method = m, event = et, rho = fr$rho, flag = fr$flag, train_events = nrow(tr))
    te <- EV[EV$method == m & EV$event == et & EV$source == H, ]
    if (!nrow(te)) next
    Q <- Qof(te, pi_H)
    for (lv in c(0.8, 0.95)) for (model in c("binomial", "beta_binomial")) {
      rho <- if (model == "binomial") 0 else fr$rho
      iv <- t(mapply(function(n, q) bb_interval(n, q, rho, lv), te$n, Q))
      lo <- iv[, 1] / te$n; hi <- iv[, 2] / te$n; o <- te$y / te$n; al <- 1 - lv
      res[[length(res) + 1L]] <- data.frame(te[, c("key", "source", "target_uid", "method", "event", "n_in_row")], model = model, level = lv,
        rho = rho, cover = as.numeric(o >= lo - 1e-12 & o <= hi + 1e-12), width = hi - lo,
        score = (hi - lo) + (2 / al) * pmax(lo - o, 0) + (2 / al) * pmax(o - hi, 0), stringsAsFactors = FALSE)
    }
  }
}
RES <- do.call(rbind, res); RH <- do.call(rbind, rhos)
# summaries: new main measure (majors averaged within a row first) and old event-pooled measure
summ <- list()
for (m in methods) for (et in c("major", "OTHER")) for (lv in c(0.8, 0.95)) for (model in c("binomial", "beta_binomial")) {
  d <- RES[RES$method == m & RES$event == et & RES$level == lv & RES$model == model, ]
  if (!nrow(d)) next
  rowd <- stats::aggregate(cbind(cover, width, score) ~ key + source + target_uid, d, mean)
  cs <- hmean(rowd, "cover"); ws <- hmean(rowd, "width"); ss <- hmean(rowd, "score")
  old <- hmean(d, "cover")$overall
  worst <- names(which.min(cs$by_source))
  summ[[length(summ) + 1L]] <- data.frame(method = m, event = et, level = lv, model = model, events = nrow(d), rows = nrow(rowd),
    targets = nrow(unique(rowd[, c("source", "target_uid")])), sources = length(unique(rowd$source)),
    coverage = cs$overall, coverage_old_event_pooled = old, gap = cs$overall - lv, width = ws$overall, interval_score = ss$overall,
    worst_source = worst, worst_source_coverage = min(cs$by_source), width_reference_full_range = 1,
    by_source = paste(sprintf("%s %.3f", names(cs$by_source), cs$by_source), collapse = "; "))
}
SUM <- do.call(rbind, summ)
utils::write.table(SUM, paste0(prefix, "_summary.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
utils::write.table(RH, paste0(prefix, "_rho.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
utils::write.table(RES, paste0(prefix, "_events.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
print(SUM[, c("method", "event", "level", "model", "events", "coverage", "coverage_old_event_pooled", "width", "interval_score", "worst_source", "worst_source_coverage")], row.names = FALSE)
print(stats::aggregate(rho ~ method + event, RH, function(v) round(c(min = min(v), max = max(v)), 4)))
