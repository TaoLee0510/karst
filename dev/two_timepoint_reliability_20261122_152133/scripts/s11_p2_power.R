# Step 11.5-11.6: sample size of a new P2 confirmation, by resampling the OLD
# landscape table only (no new truth landscapes are generated).
#   Rscript scripts/s11_p2_power.R        (run in the run folder; after s11_p2_rebuild.R)
# H1 (direction): T - B neighbour-edge direction accuracy, the five lambdas
#   equal; pass: point >= 0.05 and one-sided lower bound > 0 (alpha 0.025).
# H2 (smooth error): lambda 1.2 and 1.6 only, sqrt(mean_lambda MSE_C1) /
#   sqrt(mean_lambda MSE_B), landscape means of dataset MSEs; pass: ratio <= 0.95
#   and one-sided upper bound < 1 (alpha 0.025). Bonferroni over the two: family 0.05.
# Coverage rule (per lambda the hypothesis uses): >= ceiling(n/2) landscapes with D
#   and >= ceiling(n/4) with scorable edges; otherwise the replicate is not evaluable.
# Designs: n = 20, 40, 60, 80, 100 new landscapes per lambda. For each, 2000
# synthetic confirmation sets: per lambda n of the 20 OLD landscapes drawn with
# replacement (whole landscapes, every scenario and method together); inside each
# set a percentile bootstrap of 1000 landscape resamples within lambda gives the bound.
# Effect scenarios scale the paired landscape differences by k:
#   dir_T' = dir_B + k (dir_T - dir_B);  mse_C1' = mse_B + k (mse_C1 - mse_B)
#   k = 1 (OLD effect), k at the pass line (5 pp; ratio 0.95), k = 0.5, k = 0.
# H1's statistic and its bootstrap are linear in k; H2's ratio is a closed form
# in k of the same bootstrap sums, so one resampling serves every k.
# Writes p2_design/power_grid.tsv.
set.seed(20261122)
H <- utils::read.delim("p2_design/historical_landscapes.tsv", stringsAsFactors = FALSE)
H <- H[H$subset == "all scorable", ]
lams <- sort(unique(H$lambda)); smooth <- c(1.2, 1.6)
R_out <- 2000L; B_in <- 1000L; designs <- c(20L, 40L, 60L, 80L, 100L)
H$d <- H$dir_T - H$dir_B; H$mD <- H$mse_C - H$mse_B
# OLD effects and the k at each pass line
lm_ <- function(x, v) mean(tapply(x[[v]], x$lambda, mean, na.rm = TRUE))
eff1 <- lm_(H[is.finite(H$d), ], "d")
sm <- H[H$lambda %in% smooth & is.finite(H$mse_B), ]
SB <- sum(tapply(sm$mse_B, sm$lambda, mean)); SD <- sum(tapply(sm$mD, sm$lambda, mean))
ratio_k <- function(k, sb, sd) sqrt((sb + k * sd) / sb)
k_thr1 <- 0.05 / eff1; k_thr2 <- (0.95^2 - 1) / (SD / SB)
ks <- c(old = 1, threshold_H1 = k_thr1, threshold_H2 = k_thr2, half = 0.5, zero = 0)
cat("OLD H1 effect", eff1, " OLD H2 ratio", ratio_k(1, SB, SD), " k at H1 line", k_thr1, " k at H2 line", k_thr2, "\n")
by_l <- lapply(stats::setNames(lams, lams), function(l) H[H$lambda == l, ])
# bootstrap means within one lambda: values (NA = landscape without D / edges)
boot_means <- function(v, idx) {
  vv <- v[idx]; ok <- !is.na(vv); vv[!ok] <- 0
  dim(vv) <- dim(idx); dim(ok) <- dim(idx)
  rowSums(vv) / rowSums(ok)
}
one_design <- function(n) {
  out <- replicate(R_out, {
    pick <- lapply(by_l, function(x) x[sample.int(nrow(x), n, replace = TRUE), ])
    evH1 <- all(vapply(pick, function(x) sum(x$n_edges > 0) >= ceiling(n / 4) && sum(x$n_D > 0) >= ceiling(n / 2), logical(1)))
    evH2 <- all(vapply(pick[as.character(smooth)], function(x) sum(x$n_D > 0) >= ceiling(n / 2), logical(1)))
    idx <- matrix(sample.int(n, n * B_in, replace = TRUE), B_in, n)
    # H1
    p1 <- mean(vapply(pick, function(x) mean(x$d, na.rm = TRUE), 0))
    b1 <- rowMeans(sapply(pick, function(x) boot_means(x$d, idx)))
    # H2 sums
    sb <- sum(vapply(pick[as.character(smooth)], function(x) mean(x$mse_B, na.rm = TRUE), 0))
    sd <- sum(vapply(pick[as.character(smooth)], function(x) mean(x$mD, na.rm = TRUE), 0))
    bb <- rowSums(sapply(pick[as.character(smooth)], function(x) boot_means(x$mse_B, idx)))
    bd <- rowSums(sapply(pick[as.character(smooth)], function(x) boot_means(x$mD, idx)))
    c(evH1 = evH1, evH2 = evH2, p1 = p1, lo1 = unname(stats::quantile(b1, 0.025, na.rm = TRUE)),
      hi1 = unname(stats::quantile(b1, 0.975, na.rm = TRUE)), sb = sb, sd = sd,
      unlist(lapply(ks, function(k) { r <- ratio_k(k, bb, bd)
        c(hi2 = unname(stats::quantile(r, 0.975, na.rm = TRUE)), lo2 = unname(stats::quantile(r, 0.025, na.rm = TRUE))) })))
  })
  t(out)
}
rows <- list()
for (n in designs) {
  t0 <- proc.time()[["elapsed"]]
  X <- one_design(n)
  for (kn in names(ks)) {
    k <- ks[[kn]]
    p1 <- k * X[, "p1"]; lo1 <- k * X[, "lo1"]; hi1 <- k * X[, "hi1"]
    pass1_point <- p1 >= 0.05; pass1_bound <- lo1 > 0
    pass1 <- X[, "evH1"] == 1 & pass1_point & pass1_bound
    r2 <- ratio_k(k, X[, "sb"], X[, "sd"]); hi2 <- X[, paste0(kn, ".hi2")]; lo2 <- X[, paste0(kn, ".lo2")]
    pass2_point <- r2 <= 0.95; pass2_bound <- hi2 < 1
    pass2 <- X[, "evH2"] == 1 & pass2_point & pass2_bound
    se <- function(p) sqrt(p * (1 - p) / R_out)
    rows[[length(rows) + 1L]] <- data.frame(landscapes_per_lambda = n, total_landscapes = n * length(lams), scenario = kn, k = k,
      H1_effect = k * eff1, H2_ratio = ratio_k(k, SB, SD),
      H1_not_evaluable = mean(X[, "evH1"] == 0), H1_point_pass = mean(pass1_point), H1_bound_pass = mean(pass1_bound),
      H1_pass = mean(pass1), H1_pass_mc_se = se(mean(pass1)), H1_mean_interval_width = mean(hi1 - lo1, na.rm = TRUE),
      H2_not_evaluable = mean(X[, "evH2"] == 0), H2_point_pass = mean(pass2_point), H2_bound_pass = mean(pass2_bound),
      H2_pass = mean(pass2), H2_pass_mc_se = se(mean(pass2)), H2_mean_interval_width = mean(hi2 - lo2, na.rm = TRUE),
      both_pass = mean(pass1 & pass2), both_pass_mc_se = se(mean(pass1 & pass2)))
  }
  cat("n", n, "done in", round(proc.time()[["elapsed"]] - t0), "s\n")
}
P <- do.call(rbind, rows)
utils::write.table(P, "p2_design/power_grid.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
print(P[, c("landscapes_per_lambda", "scenario", "H1_effect", "H1_pass", "H1_not_evaluable", "H2_ratio", "H2_pass", "H2_not_evaluable", "both_pass")], digits = 3)
