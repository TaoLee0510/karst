# Shared settings of dev/improve/PLAN.md.
imp_root <- file.path(dev_results, "improve")
imp_path <- function(...) {
  p <- file.path(imp_root, ...)
  if (any(grepl("(^|/)[.][.](/|$)", p))) stop("improve path with '..': ", p[1], call. = FALSE)
  p
}
imp_multiples <- c(1, 4, 16)
imp_beta_default <- 5e-5
imp_delta <- 0.02       # P form threshold, per day
imp_null_band <- 0.005  # |truth| below this counts as no effect
imp_power_effect <- 0.02

# Count features of item 3 from a two-column count matrix.
imp_count_features <- function(counts, dt) {
  c0 <- as.numeric(counts[, 1]); c1 <- as.numeric(counts[, 2]); n0 <- sum(c0); n1 <- sum(c1)
  both <- c0 > 0 & c1 > 0
  data.frame(log_n0 = log(n0), log_n1 = log(n1), kpc0 = sum(c0 > 0) / n0, kpc1 = sum(c1 > 0) / n1,
             shared_share = sum((c0 + c1)[both]) / (n0 + n1), tvd = 0.5 * sum(abs(c0 / n0 - c1 / n1)),
             log_dt = log(dt))
}

# Fit features of item 3 from a successful fit and the sd of its distance-0 predictions.
imp_fit_features <- function(fit, sd0) {
  cov <- fit$diagnostics$domain_coverage
  data.frame(coverage_min = min(cov$fraction), log_majors = log(max(1, fit$diagnostics$n_major)),
             log_sd0 = if (any(is.finite(sd0) & sd0 > 0)) log(stats::median(sd0[is.finite(sd0) & sd0 > 0])) else NA_real_)
}

imp_seed <- function(text) {
  v <- as.numeric(utf8ToInt(text))
  as.integer((sum(v * seq_along(v) * 7919) + sum(v^2) * 104729) %% 2147483646) + 1L
}
