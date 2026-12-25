# W3.1, exploratory, no fit: the emulation of p0_emulate.R repeated with the likelihood of the driver's dosage
# coefficient read from the A0 fit (curvature held under its shared scale), not from the A1 fit (where dosage and
# curvature of the driver are both free and nearly collinear). Shares are of the unshrunk value m_L of that likelihood.
#   Rscript step3/design/probes/code/p0_emulate_cond.R > step3/design/probes/out/p0_emulate_cond.txt
study <- normalizePath("."); out_dir <- file.path(study, "step3", "design", "probes", "out")
d <- utils::read.delim(file.path(out_dir, "p0_emulate_driver.tsv"), stringsAsFactors = FALSE)
p <- 1 / d$dosage_se_A0^2 - 1 / d$sigma_A0^2; ok <- p > 1e-8
d$v0 <- ifelse(ok, 1 / p, NA); d$ml0 <- ifelse(ok, d$dosage_A0 / (d$dosage_se_A0^2 * p), NA); d$z2 <- d$ml0^2 / d$v0
t_mode <- function(ml, v, sigma, nu) { if (!is.finite(ml) || !is.finite(v)) return(NA_real_)
  g <- seq(0, abs(ml) * 1.05 + 1e-9, length.out = 4001)
  sign(ml) * g[[which.max(-(g - abs(ml))^2 / (2 * v) - (nu + 1) / 2 * log1p(g^2 / (nu * sigma^2)))]] }
own_scale <- function(ml, v) { if (!is.finite(ml) || !is.finite(v)) return(NA_real_)
  ls <- seq(log(1e-4), log(0.5), length.out = 2001)
  exp(ls[[which.max(stats::dnorm(ml, 0, sqrt(v + exp(2 * ls)), log = TRUE) + stats::dnorm(ls, log(0.01), 1.5, log = TRUE))]]) }
d$t5 <- mapply(t_mode, d$ml0, d$v0, d$sigma_A1, 5); d$t3 <- mapply(t_mode, d$ml0, d$v0, d$sigma_A1, 3)
d$own <- mapply(own_scale, d$ml0, d$v0); d$k0b <- d$ml0 * d$own^2 / (d$own^2 + d$v0)
q <- function(x) paste(format(round(stats::quantile(x, c(0.05, 0.25, 0.5, 0.75, 0.95), na.rm = TRUE, names = FALSE), 2), nsmall = 2), collapse = " ")
cat("share of the unshrunk conditional value m_L kept: 5% 25% 50% 75% 95% over data sets\n")
for (te in c("P-A", "P-B")) for (ti in c("a", "b")) for (ef in c(1.1, 1.3, 2)) {
  s <- d[d$test == te & d$timing == ti & d$effect == ef, ]
  cat(sprintf("%s %s x%.1f n=%2d no information in %d | z2: %s | A0: %s | t5: %s | t3: %s | K0b: %s | A1/m_L: %s | K0b released (own > 0.03): %.2f | z2 > 24: %.2f\n",
              te, ti, ef, nrow(s), sum(is.na(s$ml0)), q(s$z2), q(s$dosage_A0 / s$ml0), q(s$t5 / s$ml0), q(s$t3 / s$ml0), q(s$k0b / s$ml0),
              q(s$dosage_A1 / s$ml0), mean(s$own > 0.03, na.rm = TRUE), mean(s$z2 > 24, na.rm = TRUE)))
}
