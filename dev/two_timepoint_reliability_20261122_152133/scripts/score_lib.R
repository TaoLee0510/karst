# Shared scoring helpers of steps 08 and 09 (the same formulas as
# scripts/s06_score.R, which steps 05-07 use and which stays as run).
# Score of one row, per readable target cell (natural log):
#   Q_k = (1 - pi) [0.99 q_k + 0.01 / |E_AC|],  Q_OTHER = pi + (1 - pi) 0.99 u.
load_collect <- function(dir = "p1/collect") {
  col <- lapply(list.files(dir, pattern = "\\.rds$", full.names = TRUE), readRDS)
  names(col) <- vapply(col, function(x) x$traj_id, character(1))
  col
}
s_tag <- function(s) if (s == 0) "N" else if (s == 1) "K" else sprintf("S%.2f", s)
mix <- function(a, b, w) {
  if (is.null(a) || is.null(b)) return(NULL)
  list(q = (1 - w) * a$q + w * b$q, u = (1 - w) * a$u + w * b$u, q_low = (1 - w) * a$q_low + w * b$q_low,
       q_high = (1 - w) * a$q_high + w * b$q_high, q_major = (1 - w) * a$q_major + w * b$q_major)
}
# forecast summary of target t for method m (exact ones: P, hold_A, linear)
fc_t <- function(t, m, block = "all", w = NA) {
  if (m %in% c("P", "hold_A", "linear")) return(t[[m]])
  if (m == "W") {
    if (w == 0) return(fc_t(t, "N", block)); if (w == 1) return(fc_t(t, "K", block))
    return(mix(fc_t(t, "N", block), fc_t(t, "K", block), w))
  }
  t$forecast[[m]][[block]]
}
score_f <- function(t, f, pi) {
  if (is.null(f)) return(NA_real_)
  Qk <- (1 - pi) * (0.99 * f$q + 0.01 / t$nE)
  QO <- pi + (1 - pi) * 0.99 * f$u
  (sum(t$yE * log(Qk)) + (if (t$y_other > 0) t$y_other * log(QO) else 0)) / t$cells
}
hmean <- function(df, value, unit = "target_uid") {
  df <- df[is.finite(df[[value]]), ]
  if (!nrow(df)) return(list(overall = NA_real_, by_source = stats::setNames(numeric(0), character(0)), n_targets = 0L, n_sources = 0L))
  tgt <- stats::aggregate(df[[value]], list(source = df$source, unit = df[[unit]]), mean)
  src <- stats::aggregate(tgt$x, list(source = tgt$source), mean)
  list(overall = mean(src$x), by_source = stats::setNames(src$x, src$source), n_targets = nrow(tgt), n_sources = nrow(src))
}
pi_clip <- function(df, unit = "target_uid") { df$r <- df$y_other / df$cells; min(max(hmean(df, "r", unit)$overall, 0.001), 0.999) }
