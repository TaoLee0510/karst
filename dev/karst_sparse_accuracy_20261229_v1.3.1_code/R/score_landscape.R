# score_landscape.R -- numerical and directional accuracy of a landscape (plan 3.1, 3.2). Pure functions on objects already read; no file, no truth generator.
# Units: b = division rate per day; G = realised log growth per day over the generator's step. Written for this study; tests/T08.R compares with the old code.

UA_ACC_SCORE <- list(delta = 0.1, min_ref_count = 5, theta_factor = 3, theta_floor = 0.005, min_edges = 5L, small_effect = 0.005, tol = 1e-12)

ua_acc_cn <- function(labels) {                                     # copy-number matrix of labels "2.2.3..."
  if (!length(labels)) return(matrix(0L, 0L, 0L))
  p <- strsplit(labels, ".", fixed = TRUE); n <- lengths(p)
  if (length(unique(n)) != 1L) ua_acc_stop("karyotype labels of different lengths")
  m <- matrix(suppressWarnings(as.integer(unlist(p, use.names = FALSE))), ncol = n[1L], byrow = TRUE)
  if (anyNA(m)) ua_acc_stop("a karyotype label holds a part that is not a copy number")
  m
}
ua_acc_label <- function(m) if (nrow(m)) do.call(paste, c(as.data.frame(m), sep = ".")) else character(0)

# Probability that a daughter keeps `cn` copies when each of cn copies missegregates with rate beta (kernel of src/karst_core.h, parent = child).
ua_acc_stay <- function(cn, beta) vapply(cn, function(n) { m <- seq(0, n, by = 2); sum(choose(n, m) * beta^m * (1 - beta)^(n - m) * 0.5^m * choose(m, m / 2)) }, 0)
ua_acc_self <- function(K, beta) {                                  # P_kk; beta: one rate, or one per chromosome
  if (length(beta) == 1L) beta <- rep(beta, ncol(K))
  if (length(beta) != ncol(K) || any(!is.finite(beta) | beta < 0 | beta > 1)) ua_acc_stop("beta must be one rate or one rate per chromosome")
  logp <- numeric(nrow(K))
  for (c in seq_len(ncol(K))) { cn <- unique(K[, c]); logp <- logp + log(ua_acc_stay(cn, beta[c]))[match(K[, c], cn)] }
  exp(logp)
}
ua_acc_v <- function(K, beta, generator) {
  if (!generator %in% c("abm_karst", "abm_alfak")) ua_acc_stop(paste("no growth transform for generator:", generator))
  2 * ua_acc_self(K, beta) - 1 - if (generator == "abm_alfak") mean(beta) else 0
}
# G(b, beta) = log1p(delta b v) / delta. NA where b is not finite or the argument leaves the domain; the caller tells truth (excluded target) from prediction (method failure).
ua_acc_G <- function(b, v, delta = UA_ACC_SCORE$delta) { a <- delta * b * v; ifelse(is.finite(b) & is.finite(a) & a > -1, log1p(pmax(a, -1 + 1e-300)) / delta, NA_real_) }

# One table per data set and method, on the fixed benchmark. truth: karyotype, distance (0,1,2), count (all training times), fitness (NA: not viable).
# pred: karyotype, b_native, optional b_fc and H (historical prediction). Returns nodes with truth and predictions on every scale, uncentred.
ua_acc_node_table <- function(truth, pred, beta_given, beta_true, generator) {
  if (anyDuplicated(truth$karyotype) || anyDuplicated(pred$karyotype)) ua_acc_stop("a karyotype appears twice")
  K <- ua_acc_cn(truth$karyotype); vt <- ua_acc_v(K, beta_true, generator); vg <- ua_acc_v(K, beta_given, generator)
  i <- match(truth$karyotype, pred$karyotype)
  b <- ifelse(is.finite(truth$fitness) & truth$fitness > 0, truth$fitness, NA_real_)
  gt <- ua_acc_G(b, vt)
  n <- data.frame(karyotype = truth$karyotype, distance = truth$distance, count = truth$count, b_true = b, G_true = gt, truth_valid = is.finite(gt), stringsAsFactors = FALSE)
  n$b_native <- pred$b_native[i]; n$G_native <- ua_acc_G(n$b_native, vg)
  n$b_fc <- if (is.null(pred$b_fc)) NA_real_ else pred$b_fc[i]; n$G_map <- ua_acc_G(n$b_fc, vg)
  n$H <- if (is.null(pred$H)) NA_real_ else pred$H[i]
  n$G_btrue_given <- ua_acc_G(b, vg)                                # for the split of the error into rate estimate and supplied beta
  n$illegal <- (is.finite(n$b_native) & !is.finite(n$G_native)) | (is.finite(n$b_fc) & !is.finite(n$G_map))
  n
}

# Reference weights: observed karyotypes with at least 5 cells over all training times, else all observed; proportional to the count; truth-valid keys only (the same for every method).
ua_acc_weights <- function(nodes) {
  obs <- nodes$distance == 0L & nodes$truth_valid & nodes$count > 0
  e <- obs & nodes$count >= UA_ACC_SCORE$min_ref_count
  if (!any(e)) e <- obs
  w <- ifelse(e, nodes$count, 0)
  if (sum(w) > 0) w / sum(w) else rep(NA_real_, nrow(nodes))
}
# Centres truth and one prediction column on the same keys. A missing value at a key with weight makes the centred comparison unavailable; weights are never renormalised around it.
ua_acc_center <- function(nodes, column, w = ua_acc_weights(nodes)) {
  t <- nodes$G_true; p <- nodes[[column]]
  if (anyNA(w)) return(list(status = "no reference karyotype", t = NULL, p = NULL))
  if (any(!is.finite(p[w > 0]))) return(list(status = "missing value at a reference karyotype", t = t - sum(w[w > 0] * t[w > 0]), p = NULL))
  list(status = "ok", t = t - sum(w[w > 0] * t[w > 0]), p = p - sum(w[w > 0] * p[w > 0]), level_error = sum(w[w > 0] * (p - t)[w > 0]))
}
ua_acc_node_scores <- function(nodes, column) {
  z <- ua_acc_center(nodes, column); w <- ua_acc_weights(nodes)
  one <- function(use, label) {
    n <- sum(use); if (is.null(z$p)) return(data.frame(part = label, n = n, n_finite = 0L, rmse = NA_real_, mae = NA_real_, bias = NA_real_, p90 = NA_real_, rmse_constant = NA_real_, spearman = NA_real_))
    ok <- use & is.finite(z$p); e <- (z$p - z$t)[ok]; m <- sum(ok); enough <- m >= UA_ACC_SCORE$min_edges
    sp <- if (enough && stats::sd(z$p[ok]) > 0 && stats::sd(z$t[ok]) > 0) stats::cor(z$p[ok], z$t[ok], method = "spearman") else NA_real_
    data.frame(part = label, n = n, n_finite = m, rmse = if (enough) sqrt(mean(e^2)) else NA_real_, mae = if (enough) mean(abs(e)) else NA_real_, bias = if (enough) mean(e) else NA_real_,
               p90 = if (enough) unname(stats::quantile(abs(e), 0.9, type = 7)) else NA_real_, rmse_constant = if (enough) sqrt(mean(z$t[ok]^2)) else NA_real_, spearman = sp)
  }
  v <- nodes$truth_valid
  out <- do.call(rbind, lapply(0:2, function(d) one(v & nodes$distance == d, paste0("d", d))))
  ok <- !is.null(z$p); d0 <- v & nodes$distance == 0L
  out$weighted_rmse <- NA_real_; if (ok) out$weighted_rmse[1L] <- sqrt(sum((w * (z$p - z$t)^2)[d0 & w > 0]))
  out$status <- z$status; out$level_error <- if (ok) z$level_error else NA_real_
  out
}

# Edges: unordered pairs of benchmark karyotypes one copy apart, both truth-valid, at least one observed; step = value(higher) - value(lower).
# major, in_domain: labels from the unmodified fit (training only). Tags of the candidate are kept apart by the caller.
ua_acc_edges <- function(nodes, major = character(0), in_domain = character(0)) {
  K <- ua_acc_cn(nodes$karyotype); id <- seq_len(nrow(nodes)); lo <- hi <- chr <- integer(0)
  for (c in seq_len(ncol(K))) { M <- K; M[, c] <- M[, c] + 1L; j <- match(ua_acc_label(M), nodes$karyotype); k <- !is.na(j); lo <- c(lo, id[k]); hi <- c(hi, j[k]); chr <- c(chr, rep(c, sum(k))) }
  obs <- nodes$distance == 0L; keep <- (obs[lo] | obs[hi]) & nodes$truth_valid[lo] & nodes$truth_valid[hi]
  lo <- lo[keep]; hi <- hi[keep]
  mj <- nodes$karyotype %in% major; dm <- nodes$karyotype %in% in_domain
  data.frame(lo = lo, hi = hi, key = paste(nodes$karyotype[lo], nodes$karyotype[hi], sep = ">"), chromosome = chr[keep], t = nodes$G_true[hi] - nodes$G_true[lo],
             n_observed = obs[lo] + obs[hi], n_major = mj[lo] + mj[hi], major_is_hi = mj[hi] & !mj[lo], both_in_domain = dm[lo] & dm[hi], min_count = pmin(nodes$count[lo], nodes$count[hi]), stringsAsFactors = FALSE)
}
ua_acc_step <- function(edges, nodes, column) { p <- nodes[[column]][edges$hi] - nodes[[column]][edges$lo]; p[!is.finite(p)] <- NA_real_; p }
ua_acc_theta <- function(t) { t <- abs(t[is.finite(t)]); if (length(t)) max(UA_ACC_SCORE$theta_factor * stats::median(t), UA_ACC_SCORE$theta_floor) else NA_real_ }

# Everything about the steps of one data set and one method. p: fitted steps (NA: missing). A missing or zero fitted step is a miss for every class of true sign.
ua_acc_edge_scores <- function(edges, p) {
  t <- edges$t; fin <- is.finite(p); n <- length(t); e <- (p - t)[fin]; enough <- sum(fin) >= UA_ACC_SCORE$min_edges
  theta <- ua_acc_theta(t); large <- abs(t) >= theta; hit <- fin & p * t > 0; pos <- t > 0; neg <- t < 0
  recall <- function(cls) if (any(cls)) mean(hit[cls]) else NA_real_
  ba <- function(sub) (recall(pos & sub) + recall(neg & sub)) / 2      # NA when a class is empty
  slope <- function(sub) { s <- sub & fin; if (sum(s) >= UA_ACC_SCORE$min_edges && sum(t[s]^2) > 0) sum(p[s] * t[s]) / sum(t[s]^2) else NA_real_ }
  one <- edges$n_major == 1L; to <- ifelse(edges$major_is_hi, -1, 1)    # orientation major -> neighbour
  fav <- one & to * t > 0; all <- rep(TRUE, n); q <- function(x) if (length(x)) x else NA_real_
  c(n_edges = n, n_finite = sum(fin), coverage = if (n) mean(fin) else NA_real_, theta = theta,
    rmse = if (enough) sqrt(mean(e^2)) else NA_real_, mae = if (enough) mean(abs(e)) else NA_real_, bias = if (enough) mean(e) else NA_real_,
    p90 = if (enough) unname(stats::quantile(abs(e), 0.9, type = 7)) else NA_real_, sse = sum(e^2), rmse_zero = if (enough) sqrt(mean(t[fin]^2)) else NA_real_,
    n_pos = sum(pos), hit_pos = sum(hit & pos), n_neg = sum(neg), hit_neg = sum(hit & neg), recall_pos = recall(pos), recall_neg = recall(neg), BA = ba(all),
    BA_small_out = ba(abs(t) >= UA_ACC_SCORE$small_effect), sign_raw = if (any(fin & t != 0)) mean((p * t > 0)[fin & t != 0]) else NA_real_, abstention = if (n) mean(!fin | p %in% 0) else NA_real_,
    n_fav = sum(fav), hit_fav = sum(hit & fav), recall_fav = recall(fav),
    n_large = sum(large), wrong_large = sum(large & fin & p * t < 0), wrong_or_zero_large = sum(large & !hit), slope_large = slope(large), slope_small = slope(!large),
    false_large = if (enough) mean(abs(p[fin]) >= theta & !large[fin]) else NA_real_, rms_step = if (enough) sqrt(mean(p[fin]^2)) else NA_real_)
}
# Is the target flat? A constant division rate can still give steps in G through P_kk, so flatness is judged on G itself.
ua_acc_flat <- function(edges) all(abs(edges$t) <= UA_ACC_SCORE$tol)

# Split of each step's error: G(b_hat, beta_given) - G(b_true, beta_given) and G(b_true, beta_given) - G(b_true, beta_true); squares and twice the product add up to the squared error.
ua_acc_beta_split <- function(edges, nodes, column = "G_native") {
  d <- function(x) nodes[[x]][edges$hi] - nodes[[x]][edges$lo]
  a <- d(column) - d("G_btrue_given"); b <- d("G_btrue_given") - edges$t; ok <- is.finite(a) & is.finite(b)
  out <- c(estimate = sum(a[ok]^2), beta = sum(b[ok]^2), cross = 2 * sum(a[ok] * b[ok]), total = sum((a[ok] + b[ok])^2), n = sum(ok))
  if (abs(sum(out[1:3]) - out[["total"]]) > 1e-12 * max(1, out[["total"]])) ua_acc_stop("the split of the error does not add up")
  out
}
# Common shift around each frequent karyotype (plan 4, step 4): error of each star = shift^2 + spread within. Returns the share of the squared error that is a common shift.
ua_acc_star_shift <- function(edges, p) {
  s <- rbind(data.frame(m = edges$lo, e = p - edges$t)[edges$n_major > 0 & !(edges$major_is_hi), ], data.frame(m = edges$hi, e = -(p - edges$t))[edges$major_is_hi | edges$n_major == 2L, ])
  s <- s[is.finite(s$e), ]; if (!nrow(s)) return(c(F_shift = NA_real_, n_major = 0, n_steps = 0))
  a <- stats::ave(s$e, s$m); tot <- sum(s$e^2); chk <- sum(a^2) + sum((s$e - a)^2)
  if (abs(tot - chk) > 1e-12 * max(1, tot)) ua_acc_stop("the split into shift and spread does not add up")
  c(F_shift = if (tot > 0) sum(a^2) / tot else NA_real_, n_major = length(unique(s$m)), n_steps = nrow(s))
}
