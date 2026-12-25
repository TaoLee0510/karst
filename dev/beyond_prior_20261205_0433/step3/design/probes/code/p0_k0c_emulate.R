# W3.1, exploratory, no fit: what K0c could reach at a threshold T if it moved the true driver, and only it,
# whenever the stored gain V(A0) - V(A1) + 4.712798 exceeds T (step-1 HPC fits; values.tsv of the analysis).
# An upper case: no false move, no pre-screen miss, no guard, one driver. Also: the tmbstan data sets.
#   Rscript step3/design/probes/code/p0_k0c_emulate.R > step3/design/probes/out/p0_k0c_emulate.txt
study <- normalizePath("."); out_dir <- file.path(study, "step3", "design", "probes", "out")
eg <- utils::read.delim(file.path(out_dir, "p0_exact_gain_true_driver.tsv"), stringsAsFactors = FALSE)
v <- utils::read.delim(file.path(study, "results/step1/analysis/all/values.tsv"), stringsAsFactors = FALSE)
v <- v[v$label %in% c("A0", "A1") & v$measure %in% c("m1_all", "driver_part_all", "major_recovery"), ]
w <- stats::reshape(v[c("dataset_id", "label", "measure", "value")], idvar = c("dataset_id", "measure"), timevar = "label", direction = "wide")
x <- merge(w, eg[c("dataset_id", "gain", "timing", "effect", "test", "landscape_id", "both0")], by = "dataset_id")
# exact bootstrap quantile of the median of n values (odd or even n): the distribution of the two middle order
# statistics of a resample of size n drawn with replacement
exact_median_q <- function(z, p) {
  z <- sort(z[is.finite(z)]); n <- length(z); if (n < 1) return(NA_real_)
  if (n %% 2 == 1) { k <- (n + 1) / 2; cdf <- stats::pbinom(k - 1, n, seq_len(n) / n, lower.tail = FALSE); return(z[[which(cdf >= p)[1L]]]) }
  k <- n / 2; vals <- numeric(0); prob <- numeric(0)
  # P(X_(k) <= z_i and X_(k+1) <= z_j) = P(N_i >= k, N_j >= k + 1), N counts of draws <= z_i, <= z_j (i <= j)
  F2 <- function(i, j) { if (i == j) return(stats::pbinom(k, n, i / n, lower.tail = FALSE))
    a <- 0:n; pa <- stats::dbinom(a, n, i / n); s <- 0
    for (t in seq_along(a)) if (a[t] >= k) { need <- max(k + 1 - a[t], 0); s <- s + pa[t] * stats::pbinom(need - 1, n - a[t], (j - i) / (n - i), lower.tail = FALSE) }
    s }
  G <- matrix(0, n, n); for (i in 1:n) for (j in i:n) G[i, j] <- F2(i, j)
  for (i in 1:n) for (j in i:n) {
    pij <- G[i, j] - (if (i > 1) G[i - 1, j] else 0) - (if (j > i) G[i, j - 1] else 0) + (if (i > 1 && j > i) G[i - 1, j - 1] else 0)
    if (i == j) pij <- G[i, i] - (if (i > 1) G[i - 1, i] else 0)
    vals <- c(vals, (z[i] + z[j]) / 2); prob <- c(prob, pij) }
  o <- order(vals); cs <- cumsum(prob[o]) / sum(prob); vals[o][which(cs >= p)[1L]]
}
cat("Paired gain in M1_all over A0, median over landscapes [exact 2.5%, 97.5% bootstrap quantiles], by threshold T\n")
cat("(a landscape's value is the mean over its data sets of the test; 'A1' = the oracle, every data set moved)\n\n")
for (te in c("P-A", "P-B")) for (ti in c("a", "b")) for (ef in c(1.1, 1.3, 2)) {
  s <- x[x$test == te & x$timing == ti & x$effect == ef & x$measure == "m1_all", ]
  line <- sprintf("%s %s x%.1f (n=%2d data sets, %2d landscapes):", te, ti, ef, nrow(s), length(unique(s$landscape_id)))
  for (T in c(-Inf, 0, 2, 3, 5, 8)) {
    g <- ifelse(s$gain > T, s$value.A1 - s$value.A0, 0)
    per <- tapply(g, s$landscape_id, mean, na.rm = TRUE)
    line <- paste0(line, sprintf("  %s: %.3f [%.3f, %.3f] moved %.2f |", if (is.finite(T)) paste0("T=", T) else "A1", stats::median(per, na.rm = TRUE), exact_median_q(per, 0.025), exact_median_q(per, 0.975), mean(s$gain > T)))
  }
  cat(line, "\n")
}
cat("\nCheck of the exact quantile on 15 values: the 2.5% point is the 4th lowest:", exact_median_q(1:15, 0.025), "; 14 values 1..14:", exact_median_q(1:14, 0.025), exact_median_q(1:14, 0.975), "\n")

cat("\n== Data sets for the MCMC check of K0a (rule: per cell the P-A data set with the fewest states among those with A0 and A1 code 0, at least 3 majors and a stored gain > 0; controls: the fewest states among code-0 A0 fits with at least 3 majors)\n")
fits <- utils::read.delim(file.path(out_dir, "p0_fits.tsv"), stringsAsFactors = FALSE)
a0 <- fits[fits$label == "A0" & fits$set == "TB-D", ]
a1 <- fits[fits$label == "A1", c("dataset_id", "convergence")]; names(a1)[2] <- "convergence_A1"
d <- merge(a0, a1, by = "dataset_id", all.x = TRUE); d <- merge(d, eg[c("dataset_id", "gain")], by = "dataset_id", all.x = TRUE)
pick <- function(s) { s <- s[order(s$n_states, s$dataset_id), ]; s[1L, c("dataset_id", "n_states", "n_major", "seconds", "gain")] }
for (ti in c("a", "b")) for (ef in c(1.3, 2)) { s <- d[d$role == "driver" & d$test %in% "P-A" & d$timing == ti & d$effect %in% ef & d$convergence == 0 & d$convergence_A1 %in% 0 & d$n_major >= 3 & d$gain > 0, ]
  cat(sprintf("driver %s x%.1f (%d eligible): ", ti, ef, nrow(s))); print(pick(s), row.names = FALSE) }
for (ti in c("a", "b")) { s <- d[d$role == "control" & d$timing == ti & d$convergence == 0 & d$n_major >= 3 & d$depth_label == "main", ]
  cat(sprintf("control %s (%d eligible): ", ti, nrow(s))); print(pick(s), row.names = FALSE) }
