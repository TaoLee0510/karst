# aggregate.R -- from data sets to families to a verdict (plan 3.5, 12). A family is one connected component of shared random origin; it is the unit of every interval.
UA_ACC_AGG <- list(n_boot = 10000L, min_valid = 9900L, conf = 0.95, min_family_screen = 3L, min_family_interval = 6L, min_family_endpoint = 20L, min_share_endpoint = 0.8, min_class = 5L)

# Mean over nested levels with equal weight at each: population repeats within design, designs within driver or coupling level, then level, rate, simulator, within family.
UA_ACC_LEVELS <- c("family_id", "generator", "rate_id", "level_id", "design_id", "population_id")
ua_acc_family_means <- function(x, value, levels = UA_ACC_LEVELS) {
  x <- x[is.finite(x[[value]]), , drop = FALSE]
  for (d in rev(seq_along(levels))) { key <- interaction(x[levels[seq_len(d)]], drop = TRUE, lex.order = TRUE); m <- tapply(x[[value]], key, mean); f <- !duplicated(key)
    y <- x[f, levels[seq_len(d)], drop = FALSE]; y[[value]] <- as.numeric(m[as.character(key[f])]); x <- y }
  x[order(x$family_id), , drop = FALSE]
}
# Weight of every data set inside its family under the same rule (used for pooled sign counts).
ua_acc_family_weights <- function(x, levels = UA_ACC_LEVELS) {
  w <- rep(1, nrow(x)); up <- x[["family_id"]]
  for (d in 2:length(levels)) { key <- do.call(paste, c(x[levels[seq_len(d)]], sep = "|")); par <- do.call(paste, c(x[levels[seq_len(d - 1L)]], sep = "|")); w <- w / tapply(key, par, function(k) length(unique(k)))[par] }
  key <- do.call(paste, c(x[levels], sep = "|")); as.numeric(w / table(key)[key])
}
# Balanced accuracy of a family: every step gets its data set's weight divided by the number of steps; hits and totals are summed per class; each class needs 5 distinct steps.
ua_acc_family_ba <- function(x) {
  w <- ua_acc_family_weights(x) / x$n_edges
  do.call(rbind, lapply(split(seq_len(nrow(x)), x$family_id), function(i) { r <- function(h, n) if (sum(x[[n]][i]) >= UA_ACC_AGG$min_class) sum(w[i] * x[[h]][i]) / sum(w[i] * x[[n]][i]) else NA_real_
    a <- r("hit_pos", "n_pos"); b <- r("hit_neg", "n_neg"); data.frame(family_id = x$family_id[i[1L]], BA = (a + b) / 2, recall_pos = a, recall_neg = b, stringsAsFactors = FALSE) }))
}
# Pairs two methods row by row on the whole key; the fields that may differ are named by the caller. Many-to-many joins stop.
ua_acc_pair <- function(x, a, b, value, key = c("dataset_id", "beta_input", "horizon")) {
  key <- intersect(key, names(x)); id <- do.call(paste, c(x[key], sep = "|")); A <- x$method == a; B <- x$method == b
  if (anyDuplicated(id[A]) || anyDuplicated(id[B])) ua_acc_stop("the pairing key is not unique within a method")
  j <- match(id[A], id[B]); y <- x[A, setdiff(names(x), value), drop = FALSE]; y$a <- x[[value]][A]; y$b <- x[[value]][B][j]
  attr(y, "unmatched") <- c(id[A][is.na(j)], setdiff(id[B], id[A])); y[!is.na(j), , drop = FALSE]
}
# Effect per family: difference, or log ratio of errors. A zero numerator over a positive denominator is kept apart (-Inf); 0/0 counts as no difference; x/0 is not defined.
ua_acc_effect <- function(a, b, type = c("difference", "log_ratio")) {
  type <- match.arg(type); if (type == "difference") return(a - b)
  ifelse(!is.finite(a) | !is.finite(b), NA_real_, ifelse(a == 0 & b == 0, 0, ifelse(b == 0, NA_real_, log(a) - log(b))))
}
# Whole-family draws: one matrix of multiplicities per run, the same for every method, endpoint and day. Strata: pattern of coverage; strata of one family form a remainder.
ua_acc_draws <- function(family, stratum, key, n_boot = UA_ACC_AGG$n_boot) {
  o <- order(family, method = "radix"); family <- family[o]; stratum <- as.character(stratum[o]); if (anyDuplicated(family)) ua_acc_stop("a family appears twice in the draw")
  t <- table(stratum); stratum[stratum %in% names(t)[t == 1L]] <- "(remainder)"
  old <- if (exists(".Random.seed", globalenv())) get(".Random.seed", globalenv()); on.exit(if (is.null(old)) rm(".Random.seed", envir = globalenv()) else assign(".Random.seed", old, globalenv()))
  set.seed(ua_acc_seed(paste0("boot|", key)), "Mersenne-Twister", "Inversion", "Rejection")
  M <- matrix(0L, n_boot, length(family), dimnames = list(NULL, family))
  for (s in sort(unique(stratum), method = "radix")) { i <- which(stratum == s); d <- matrix(sample.int(length(i), n_boot * length(i), replace = TRUE), n_boot); for (j in seq_along(i)) M[, i[j]] <- rowSums(d == j) }
  M
}
# Median with multiplicities (each copy counts): row-wise over the draws, NA families left out of that statistic.
ua_acc_boot_median <- function(x, M) {
  x <- x[colnames(M)]; ok <- !is.na(x); if (!any(ok)) return(rep(NA_real_, nrow(M)))
  o <- order(x[ok]); v <- unname(x[ok])[o]; C <- M[, ok, drop = FALSE][, o, drop = FALSE]; for (j in seq_along(v)[-1L]) C[, j] <- C[, j - 1L] + C[, j]   # running count of families up to each value
  n <- C[, ncol(C)]; at <- function(k) v[max.col(C >= k, ties.method = "first")]
  r <- (at(pmax(1, floor((n + 1) / 2))) + at(pmax(1, ceiling((n + 1) / 2)))) / 2; r[n == 0] <- NA_real_; r
}
# Estimate and two-sided interval (type 7) of the median effect over families. planned: number of families planned for this cell.
ua_acc_summary <- function(effect, M, planned, role = c("screen", "guard", "endpoint"), log = FALSE) {
  role <- match.arg(role); n <- sum(!is.na(effect)); b <- ua_acc_boot_median(effect, M); valid <- sum(!is.na(b)); a <- (1 - UA_ACC_AGG$conf) / 2
  ci <- if (n >= UA_ACC_AGG$min_family_interval && valid >= min(UA_ACC_AGG$min_valid, 0.99 * nrow(M))) stats::quantile(b, c(a, 1 - a), type = 7, na.rm = TRUE, names = FALSE) else c(NA_real_, NA_real_)
  est <- if (n) stats::median(effect, na.rm = TRUE) else NA_real_; if (log) { est <- exp(est); ci <- exp(ci) }
  readable <- switch(role, screen = n >= UA_ACC_AGG$min_family_screen, guard = n >= UA_ACC_AGG$min_family_interval, endpoint = n >= UA_ACC_AGG$min_family_endpoint && n >= UA_ACC_AGG$min_share_endpoint * planned)
  data.frame(estimate = est, ci_low = ci[1L], ci_high = ci[2L], n_family = n, planned = planned, valid_draws = valid, readable = readable, reason = if (readable) "" else sprintf("%d of %d families", n, planned), stringsAsFactors = FALSE)
}
# A threshold is judged only on a readable cell; insufficient evidence never passes. Unrounded numbers.
ua_acc_judge <- function(value, op, bound, readable) ifelse(!readable | is.na(value), "not readable", ifelse(switch(op, `<=` = value <= bound, `>=` = value >= bound, `<` = value < bound, `>` = value > bound), "pass", "fail"))
# Exact one-sided sign test over families: a difference of zero counts as no success; an unreadable hypothesis has p = 1.
ua_acc_sign_p <- function(gain) { g <- gain[!is.na(gain)]; if (!length(g)) return(1); stats::pbinom(sum(g > 0) - 1, length(g), 0.5, lower.tail = FALSE) }
# Holm step-down at one-sided alpha 0.025 over the fixed list of hypotheses (ties by id); m is the length of the list, unreadable ones included.
ua_acc_holm <- function(id, p, alpha = 0.025) {
  if (anyDuplicated(id)) ua_acc_stop("a hypothesis is listed twice"); p[is.na(p)] <- 1; o <- order(p, id, method = "radix"); m <- length(p); bound <- alpha / (m - seq_len(m) + 1)
  rej <- cumprod(p[o] <= bound) == 1; out <- logical(m); out[o] <- rej; b <- numeric(m); b[o] <- bound; data.frame(id = id, p = p, bound = b, rejected = out, stringsAsFactors = FALSE)
}
# Weighted midrank correlation: families have equal total weight. Used by the movement check; ranks are made anew in every draw.
ua_acc_wrank <- function(x, w) { o <- order(x); r <- numeric(length(x)); cw <- cumsum(w[o]); g <- match(x[o], unique(x[o])); hi <- tapply(cw, g, max); tw <- tapply(w[o], g, sum); r[o] <- (hi - tw / 2)[g]; r }
ua_acc_wspearman <- function(x, y, w) { ok <- is.finite(x) & is.finite(y) & w > 0; x <- x[ok]; y <- y[ok]; w <- w[ok] / sum(w[ok]); if (length(x) < 3L || length(unique(x)) < 2L || length(unique(y)) < 2L) return(NA_real_)
  a <- ua_acc_wrank(x, w); b <- ua_acc_wrank(y, w); a <- a - sum(w * a); b <- b - sum(w * b); sum(w * a * b) / sqrt(sum(w * a^2) * sum(w * b^2)) }
