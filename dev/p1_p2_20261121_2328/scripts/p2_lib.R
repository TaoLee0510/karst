# P2 helpers: candidate point predictions for observed karyotypes outside the
# model domain, block masks, truth and prediction centring.
# Sourced after common.R.

p2_alphas <- c(0, 0.25, 0.5, 0.75, 1)
p2_sort <- function(x) sort(x, method = "radix")   # C-locale order on every platform
p2_parse <- function(labels) karst:::parse_karyotypes(labels)

# Fit arguments: the own benchmark's karst_sparse_joint_balance
# (birth_rate 1, min_cn 1, max_cn 8, initial_state "balance"), the dataset's
# interval and beta.
p2_fit_counts <- function(counts, interval, beta) {
  storage.mode(counts) <- "integer"
  karst::fit_sparse_joint(counts, dt = interval, beta = beta, birth_rate = 1, min_cn = 1L, max_cn = 8L,
                          initial_state = "balance")
}

# R: karyotypes of the fit the likelihood uses (a cell at some time point;
# two time points) that are not major.
p2_R <- function(fit) {
  s <- fit$summary
  which(karst:::sparse_joint_summary_total(s) > 0 & !s$major)
}
p2_level_error <- function(fit) {
  lv <- fit$trend$observed_level
  if (is.null(lv)) return(NA_real_)
  abs(mean(fit$summary$log_birth_mean[p2_R(fit)]) - lv[["log_birth"]])
}
p2_design <- function(fit, cn) {
  tr <- fit$trend
  d <- karst:::sparse_joint_design(cn, tr$centre, tr$major, tr$shell_power)
  stopifnot(ncol(d$design) == length(tr$coefficients))
  d
}
# dosage + curvature score u (design columns of groups 1 and 2 times the coefficients)
p2_u <- function(fit, cn) {
  d <- p2_design(fit, cn); sel <- d$group %in% c(1L, 2L)
  as.numeric(d$design[, sel, drop = FALSE] %*% fit$trend$coefficients[sel])
}
p2_trend_full <- function(fit, cn) as.numeric(p2_design(fit, cn)$design %*% fit$trend$coefficients)
# net growth relative to the fit's major reference, from a log birth rate g
p2_rho <- function(fit, cn, g) {
  self <- 2 * karst:::sparse_joint_self_probability(cn, fit$data$beta) - 1
  self * exp(g) - fit$trend$reference$fitness
}

# Point predictions of B, C_alpha (alpha grid) and T for karyotypes treated as
# observed and outside the domain of `fit`. Returns a data frame; `reason` is
# why C falls back to B ("" when corrected).
p2_candidates <- function(fit, labels, alphas = p2_alphas) {
  n <- length(labels)
  out <- data.frame(karyotype = labels, stringsAsFactors = FALSE)
  lv <- fit$trend$observed_level
  if (!n) return(out)
  cn <- p2_parse(labels)
  if (is.null(lv)) {
    out$B <- NA_real_; out$T <- NA_real_; for (a in alphas) out[[sprintf("C%.2f", a)]] <- NA_real_
    out$reason <- "no_common_level"; out$u <- NA_real_; out$shell <- NA_real_
    return(out)
  }
  l0 <- lv[["log_birth"]]
  R <- p2_R(fit)
  uR <- if (length(R)) p2_u(fit, p2_parse(fit$summary$karyotype[R])) else numeric(0)
  uk <- p2_u(fit, cn)
  shell <- karst:::sparse_joint_major_distance(cn, fit$trend$major)
  centre_u <- if (length(uR)) mean(uR) else NA_real_
  reason <- rep("", n)
  if (length(R) < 5L) reason[] <- "R_lt_5"
  else if (!all(is.finite(uR)) || diff(range(uR)) == 0) reason[] <- "uR_no_variation"
  else {
    reason[!is.finite(uk)] <- "nonfinite"
    out_range <- reason == "" & (uk < min(uR) | uk > max(uR))
    reason[out_range] <- "u_outside_R"
    reason[reason == "" & shell > 4] <- "shell_gt_4"
  }
  out$B <- p2_rho(fit, cn, rep(l0, n))
  raw <- lapply(alphas, function(a) p2_rho(fit, cn, l0 + a * (uk - centre_u)))
  for (v in raw) reason[reason == "" & !is.finite(v)] <- "nonfinite"
  for (i in seq_along(alphas)) {
    v <- raw[[i]]
    v[reason != ""] <- out$B[reason != ""]
    out[[sprintf("C%.2f", alphas[i])]] <- v
  }
  out$T <- p2_rho(fit, cn, p2_trend_full(fit, cn))
  out$reason <- reason; out$u <- uk - centre_u; out$shell <- shell
  out$n_R <- length(R)
  out
}

# Freq: two-time-point composition change rate on the union of observed
# karyotypes, relative to the majors (weights: both ends' major cells).
p2_freq_rate <- function(counts, interval, majors) {
  y0 <- counts[, 1]; y1 <- counts[, 2]; keep <- (y0 + y1) > 0
  y0 <- y0[keep]; y1 <- y1[keep]; lab <- rownames(counts)[keep]; K <- length(lab)
  r <- log(((y1 + 0.5) / (sum(y1) + 0.5 * K)) / ((y0 + 0.5) / (sum(y0) + 0.5 * K))) / interval
  m <- lab %in% majors
  w <- (y0 + y1)[m]
  stats::setNames(r - sum(w * r[m]) / sum(w), lab)
}

# Majors of a fit and their weights (cells at both ends)
p2_major_weights <- function(fit) {
  s <- fit$summary[fit$summary$major, ]
  stats::setNames(karst:::sparse_joint_summary_total(s), s$karyotype)
}
p2_truth_relative <- function(labels, truth, fit) {
  w <- p2_major_weights(fit)
  tr <- stt_true_growth_rate(labels, truth)
  ref <- sum(w * stt_true_growth_rate(names(w), truth)) / sum(w)
  tr - ref
}
p2_pred_reference <- function(fit) {
  w <- p2_major_weights(fit)
  rel <- fit$summary$relative_fitness[match(names(w), fit$summary$karyotype)]
  sum(w * rel) / sum(w)
}

# Mask blocks of a fit: every seen karyotype goes to its nearest major
# (Manhattan distance; ties to the first major in C-locale label order); a
# block is one major and the seen karyotypes given to it at distance exactly 1.
p2_blocks <- function(fit, seen) {
  majors <- p2_sort(fit$summary$karyotype[fit$summary$major])
  cm <- p2_parse(majors); cs <- p2_parse(seen)
  dist <- sapply(seq_along(majors), function(j) rowSums(abs(sweep(cs, 2L, cm[j, ], "-"))))
  dist <- matrix(dist, nrow = length(seen))
  nearest <- apply(dist, 1L, which.min)   # first minimum = first in label order
  dmin <- dist[cbind(seq_along(seen), nearest)]
  lapply(seq_along(majors), function(j) {
    members <- seen[nearest == j & dmin == 1]
    list(major = majors[j], masked = c(majors[j], setdiff(members, majors[j])))
  })
}
