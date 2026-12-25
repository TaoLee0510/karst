# W3.1, exploratory, no fit: one-coefficient emulation of K0a (Student-t) and K0b (own scale) for the driver's
# dosage coefficient, and of K0b's and K0c's behaviour on data without a driver, from the stored step-1 fits.
#
# The emulation takes the likelihood of one coefficient as Gaussian, N(m_L, v), read from a stored fit:
#   posterior N(m, s^2) under the prior N(0, s0^2)  =>  1/v = 1/s^2 - 1/s0^2,  m_L = m / (s^2 / v).
# It ignores the curvature coefficient, the other latent variables and the refitting of the other scales.
# It is a guide for the design note, not a result.
#   Rscript step3/design/probes/code/p0_emulate.R > step3/design/probes/out/p0_emulate.txt
study <- normalizePath(".")
out_dir <- file.path(study, "step3", "design", "probes", "out")
fits <- utils::read.delim(file.path(out_dir, "p0_fits.tsv"), stringsAsFactors = FALSE)
chrs <- utils::read.delim(file.path(out_dir, "p0_chromosomes.tsv"), stringsAsFactors = FALSE)
lik <- function(m, s, s0) { p <- 1 / s^2 - 1 / s0^2; ok <- p > 1e-8; list(ok = ok, v = ifelse(ok, 1 / p, NA), ml = ifelse(ok, m / (s^2 * p), NA)) }
# posterior mode of c under the likelihood N(ml, v) and the prior t_nu(0, sigma): the global one, on a grid
t_mode <- function(ml, v, sigma, nu) {
  if (!is.finite(ml) || !is.finite(v)) return(NA_real_)
  grid <- seq(0, abs(ml) * 1.05 + 1e-9, length.out = 4001)
  f <- -(grid - abs(ml))^2 / (2 * v) - (nu + 1) / 2 * log1p(grid^2 / (nu * sigma^2))
  sign(ml) * grid[[which.max(f)]]
}
# number of local modes of the same one-dimensional posterior
t_modes <- function(ml, v, sigma, nu) {
  if (!is.finite(ml) || !is.finite(v)) return(NA_integer_)
  grid <- seq(0, abs(ml) * 1.05 + 1e-9, length.out = 4001)
  f <- -(grid - abs(ml))^2 / (2 * v) - (nu + 1) / 2 * log1p(grid^2 / (nu * sigma^2))
  d <- diff(f)
  sum(d[-length(d)] > 0 & d[-1L] <= 0) + as.integer(d[[1L]] <= 0)
}
# K0b: own scale by penalised marginal likelihood, log sigma ~ N(log 0.01, 1.5^2), box [1e-4, 0.5]
own_scale <- function(ml, v) {
  if (!is.finite(ml) || !is.finite(v)) return(NA_real_)
  ls <- seq(log(1e-4), log(0.5), length.out = 2001)
  f <- stats::dnorm(ml, 0, sqrt(v + exp(2 * ls)), log = TRUE) + stats::dnorm(ls, log(0.01), 1.5, log = TRUE)
  exp(ls[[which.max(f)]])
}
q <- function(x) paste(format(round(stats::quantile(x, c(0.05, 0.25, 0.5, 0.75, 0.95), na.rm = TRUE, names = FALSE), 3), nsmall = 3), collapse = "  ")

a0 <- fits[fits$label == "A0", ]; a1 <- fits[fits$label == "A1", ]
d0 <- chrs[chrs$label == "A0" & chrs$is_driver, ]; d1 <- chrs[chrs$label == "A1" & chrs$is_driver, ]
d <- merge(d0[c("dataset_id", "dosage", "dosage_se")], d1[c("dataset_id", "dosage", "dosage_se")], by = "dataset_id", suffixes = c("_A0", "_A1"))
d <- merge(d, a1[c("dataset_id", "timing", "effect", "test", "sigma_dosage")], by = "dataset_id")
names(d)[names(d) == "sigma_dosage"] <- "sigma_A1"
d <- merge(d, a0[c("dataset_id", "sigma_dosage")], by = "dataset_id"); names(d)[names(d) == "sigma_dosage"] <- "sigma_A0"
L <- lik(d$dosage_A1, d$dosage_se_A1, 1)
d$ml <- L$ml; d$v <- L$v
for (nu in c(5, 3, 1)) {
  d[[paste0("t", nu)]] <- mapply(t_mode, d$ml, d$v, d$sigma_A1, nu)
  d[[paste0("t", nu, "_modes")]] <- mapply(t_modes, d$ml, d$v, d$sigma_A1, nu)
  # the same with the shared scale that A0 fitted (the scale inflated by the driver): an upper case for K0a
  d[[paste0("t", nu, "_s0")]] <- mapply(t_mode, d$ml, d$v, d$sigma_A0, nu)
}
d$own <- mapply(own_scale, d$ml, d$v)
d$k0b <- d$ml * d$own^2 / (d$own^2 + d$v)
d$sgn <- sign(d$dosage_A1)
cat("== Driver's dosage coefficient: share of the A1 estimate kept (median over data sets; 5% 25% 50% 75% 95%)\n")
cat("   A0 = stored default fit; t5/t3/t1 = emulated Student-t at the shared scale of A1 (the other 21 chromosomes);\n")
cat("   t5@A0 = the same at A0's shared scale; K0b = emulated own scale\n")
for (te in c("P-A", "P-B")) for (ti in c("a", "b")) for (ef in c(1.1, 1.3, 2)) {
  s <- d[d$test == te & d$timing == ti & d$effect == ef, ]
  r <- function(x) q(x * s$sgn / abs(s$dosage_A1))
  cat(sprintf("%s %s x%.1f n=%2d\n   A0   : %s\n   t5   : %s   (two modes in %.2f)\n   t5@A0: %s\n   t3   : %s   (two modes in %.2f)\n   t1   : %s\n   K0b  : %s   own scale median %.3f, released (> 0.03) in %.2f\n",
              te, ti, ef, nrow(s), r(s$dosage_A0), r(s$t5), mean(s$t5_modes > 1, na.rm = TRUE), r(s$t5_s0), r(s$t3), mean(s$t3_modes > 1, na.rm = TRUE), r(s$t1), r(s$k0b),
              stats::median(s$own, na.rm = TRUE), mean(s$own > 0.03, na.rm = TRUE)))
}
utils::write.table(d, file.path(out_dir, "p0_emulate_driver.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)

cat("\n== Data without a driver (A0 fits): emulated K0b own scales of the 22 dosage and 22 curvature coefficients\n")
c0 <- chrs[chrs$label == "A0" & is.na(chrs$driver_chr), ]
c0 <- merge(c0, a0[c("dataset_id", "set", "role", "timing", "scenario_class", "sigma_dosage", "sigma_curvature")], by = "dataset_id")
Ld <- lik(c0$dosage, c0$dosage_se, c0$sigma_dosage); Lc <- lik(c0$curvature, c0$curvature_se, c0$sigma_curvature)
c0$own_d <- mapply(own_scale, Ld$ml, Ld$v); c0$own_c <- mapply(own_scale, Lc$ml, Lc$v)
c0$group <- ifelse(c0$set == "TB-O", paste("TB-O", c0$scenario_class), paste("TB-D control", c0$timing))
per <- do.call(rbind, lapply(split(c0, c0$dataset_id), function(s) data.frame(
  dataset_id = s$dataset_id[[1L]], group = s$group[[1L]], sigma_dosage = s$sigma_dosage[[1L]],
  n_d_rel = sum(s$own_d > 0.03, na.rm = TRUE), n_c_rel = sum(s$own_c > 0.03, na.rm = TRUE),
  n_d_no_info = sum(is.na(s$own_d)), med_own_d = stats::median(s$own_d, na.rm = TRUE), stringsAsFactors = FALSE)))
for (g in sort(unique(per$group))) {
  s <- per[per$group == g, ]
  cat(sprintf("%-16s n=%3d data sets with a dosage scale > 0.03: %.3f (mean number %.2f); with a curvature scale > 0.03: %.3f; median own dosage scale %.4f; A0 shared scale median %.4f; coefficients without information (median of 22): %.0f\n",
              g, nrow(s), mean(s$n_d_rel > 0), mean(s$n_d_rel), mean(s$n_c_rel > 0), stats::median(s$med_own_d, na.rm = TRUE), stats::median(s$sigma_dosage), stats::median(s$n_d_no_info)))
}
utils::write.table(per, file.path(out_dir, "p0_emulate_null_k0b.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)

cat("\n== K0c pre-screen: is the true driver among the top m chromosomes of the A0 fit? (TB-D drivers, by cell)\n")
x <- chrs[chrs$label == "A0" & !is.na(chrs$driver_chr), ]
x$absd <- abs(x$dosage); x$absc <- abs(x$curvature)
x$zd <- abs(x$dosage) / x$dosage_se
eg <- utils::read.delim(file.path(out_dir, "p0_exact_gain_true_driver.tsv"), stringsAsFactors = FALSE)
rk <- do.call(rbind, lapply(split(x, x$dataset_id), function(s) data.frame(
  dataset_id = s$dataset_id[[1L]], r_absd = rank(-s$absd, ties.method = "min")[s$is_driver],
  r_gain = rank(-s$gain, ties.method = "min")[s$is_driver], r_zd = rank(-s$zd, ties.method = "min")[s$is_driver])))
rk <- merge(rk, eg[c("dataset_id", "gain", "timing", "effect", "test", "both0")], by = "dataset_id")
for (te in c("P-A", "P-B")) for (ti in c("a", "b")) for (ef in c(1.1, 1.3, 2)) {
  s <- rk[rk$test == te & rk$timing == ti & rk$effect == ef, ]
  hi <- s[s$gain > 3, ]
  cat(sprintf("%s %s x%.1f n=%2d top1/top3 by |dosage|: %.2f/%.2f; by approximate gain: %.2f/%.2f | among the %2d with exact gain > 3: top3 by |dosage| %.2f, by approximate gain %.2f\n",
              te, ti, ef, nrow(s), mean(s$r_absd <= 1), mean(s$r_absd <= 3), mean(s$r_gain <= 1), mean(s$r_gain <= 3), nrow(hi),
              if (nrow(hi)) mean(hi$r_absd <= 3) else NA, if (nrow(hi)) mean(hi$r_gain <= 3) else NA))
}
cat("\n== TB-O core, largest approximate gain by landscape (number of the 8 core data sets above 0 / above 3)\n")
nul <- utils::read.delim(file.path(out_dir, "p0_null_max_gain_A0.tsv"), stringsAsFactors = FALSE)
o <- nul[nul$group == "TB-O core", ]
print(do.call(rbind, lapply(split(o, o$landscape_id), function(s) data.frame(landscape = s$landscape_id[[1L]], n = nrow(s), above0 = sum(s$max_gain > 0), above3 = sum(s$max_gain > 3), max = round(max(s$max_gain), 2)))), row.names = FALSE)
