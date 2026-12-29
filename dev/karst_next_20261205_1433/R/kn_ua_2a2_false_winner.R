# kn_ua_2a2_false_winner.R -- made-up normal data for design/D_UA_STAGE2A2_r1.md part 7: how often a rule names a winner where there is none.
# Line UA, step 2A2.1. Reads no file. Writes nothing; prints tables. Run: Rscript R/kn_ua_2a2_false_winner.R [reps]
# Statistic as in stage 2A: median over bases, 95% percentile interval over resamples of whole bases. The resampling distribution of the median is computed exactly, not drawn.
# Unit of all numbers: the standard deviation of a base's difference. `g` = the 10% line of the words in that unit.

reps <- suppressWarnings(as.integer(commandArgs(trailingOnly = TRUE)[1L])); if (is.na(reps)) reps <- 400000L
set.seed(20261226L)

# chance that the median of a resample of n sorted values is the mean of values i and j (i <= j)
pairs_of <- function(n) {
  cdf <- function(m) pbinom(m - 1L, n, (0:n) / n, lower.tail = FALSE)          # chance that the m-th smallest index is at most 0..n
  if (n %% 2L) { m <- (n + 1L) %/% 2L; return(data.frame(i = 1:n, j = 1:n, p = diff(cdf(m)))) }
  h <- n %/% 2L; out <- NULL; marg <- diff(cdf(h))
  for (i in 1:n) {
    j <- if (i < n) (i + 1L):n else integer()
    pj <- choose(n, h) * ((i / n)^h - ((i - 1) / n)^h) * (((n - j + 1) / n)^h - ((n - j) / n)^h)
    out <- rbind(out, data.frame(i = i, j = c(i, j), p = c(marg[i] - sum(pj), pj)))
  }
  out
}
PR <- lapply(c(`6` = 6L, `9` = 9L, `11` = 11L, `12` = 12L), pairs_of)
stopifnot(all(vapply(PR, function(p) abs(sum(p$p) - 1) < 1e-12 && all(p$p > -1e-12), TRUE)))

# reading of a matrix (rows = trials, columns = bases): above 0, below 0, size, inside the 10% band
read <- function(x, g) {
  n <- ncol(x); x <- matrix(x[order(row(x), x)], ncol = n, byrow = TRUE); p <- PR[[as.character(n)]]
  le0 <- lt0 <- leg <- legm <- numeric(nrow(x))
  for (k in seq_len(nrow(p))) { m <- (x[, p$i[k]] + x[, p$j[k]]) / 2
    le0 <- le0 + p$p[k] * (m <= 0); lt0 <- lt0 + p$p[k] * (m < 0); leg <- leg + p$p[k] * (m <= g); legm <- legm + p$p[k] * (m < -g) }
  D <- if (n %% 2L) x[, (n + 1L) %/% 2L] else (x[, n / 2] + x[, n / 2 + 1]) / 2
  up <- le0 < 0.025; dn <- lt0 > 0.975
  nodiff <- g > 0 & legm < 0.025 & leg > 0.975
  list(better = up & D > g & !nodiff, up = up & !nodiff, down = dn & !nodiff)
}
step_up <- function(a, b) (a$better & b$up) | (b$better & a$up)
trigger <- function(a, b) (a$better & !b$down) | (b$better & !a$down)
nrm <- function(n, mu = 0) matrix(rnorm(reps * n, mu), ncol = n)
pc <- function(x) sprintf("%.2f%%", 100 * mean(x))

cat("trials", reps, "\n\n## A. Stage 2A-2: 12 own and 6 coupled bases, no true difference anywhere\n")
for (g in c(0, 0.5, 1.3)) for (rho in c(0, 0.5, 0.9)) {
  d <- lapply(c(12L, 6L), function(n) { r <- lapply(1:2, function(rung) { s <- nrm(n); lapply(1:2, function(b) read(sqrt(rho) * s + sqrt(1 - rho) * nrm(n), g)) }); r })
  w <- function(rung, b) step_up(d[[1]][[rung]][[b]], d[[2]][[rung]][[b]])
  z1 <- w(1, 1); z2 <- w(1, 2); p1 <- w(2, 1); p2 <- w(2, 2)
  cat(sprintf("line %.1f, correlation of the branches %.1f: one step %s; two steps of one branch %s; any of four %s; trigger of one branch %s, of either %s\n", g, rho, pc(z1), pc(z1 | p1), pc(z1 | z2 | p1 | p2),
              pc(trigger(d[[1]][[2]][[1]], d[[2]][[2]][[1]])), pc(trigger(d[[1]][[2]][[1]], d[[2]][[2]][[1]]) | trigger(d[[1]][[2]][[2]], d[[2]][[2]][[2]]))))
}
cat("\n## A2. No true difference on one main set, a sure gain on the other: chance that the step moves up\n")
for (n in c(12L, 6L)) cat(sprintf("null set has %d bases: %s\n", n, pc(read(nrm(n), 0)$up)))

cat("\n## B. Stage 2B: 11 own and 9 coupled bases\n")
for (g in c(0, 0.5, 1.3)) for (mu in c(0, 1)) {
  # base scores of default KARST and of the two branches; mu = true gain of BOTH branches over default, in the same unit
  e <- lapply(c(11L, 9L), function(n) { k <- nrm(n) / sqrt(2); a <- nrm(n) / sqrt(2) + mu; b <- nrm(n) / sqrt(2) + mu; list(c1 = read(a - k, g), c2 = read(b - k, g), cc = read(b - a, g)) })
  both <- function(x) e[[1]][[x]]$better & e[[2]][[x]]$better
  v1 <- both("c1"); v2 <- both("c2"); su <- step_up(e[[1]]$cc, e[[2]]$cc)
  for (q in if (mu == 0) c(1, 0.5) else c(1, 0.6)) {
    g1 <- runif(reps) < q; g2 <- runif(reps) < q
    fb <- ifelse(su & g2, v2, v1 & g1); st <- ifelse(su, v2 & g2, v1 & g1); free <- (v1 & g1) | (v2 & g2)
    cat(sprintf("line %.1f, true gain of both over default %.0f, chance that a branch holds its guardrails %.1f: branch 2 named though equal %s; verified: branch 1 alone %s, rule with fall-back %s, strict rule %s, 'either branch counts' %s\n",
                g, mu, q, pc(su & g2), pc(v1 & g1), pc(fb), pc(st), pc(free)))
  }
}

cat("\n## C. The guardrail on the selection signal, normal approximation from the stored pilot intervals (half width / 1.96, scaled by the root of the numbers of bases)\n")
se <- function(lo, hi, n, m) (hi - lo) / 3.919928 * sqrt(n / m)
cat("chance that a point-value line of -0.03 stops an arm without any true loss (pilot spread of second form minus base, own start):\n")
s_o <- se(-0.20465670852729, 0.20729415647582, 12, 11); s_c <- se(0.198620612403287, 0.334031513039204, 6, 9)
cat(sprintf("  own %.2f (se %.3f), coupled %.2f (se %.3f), at least one %.2f\n", pnorm(-0.03 / s_o), s_o, pnorm(-0.03 / s_c), s_c, 1 - pnorm(0.03 / s_o) * pnorm(0.03 / s_c)))
cat("chance that a true loss is shown (interval wholly below 0), own / coupled:\n")
for (l in c(0.1, 0.2, 0.3)) cat(sprintf("  loss %.1f: %.2f / %.2f\n", l, pnorm(l / s_o - 1.96), pnorm(l / s_c - 1.96)))
hold <- function(est, lo, hi, n, m) pnorm(est / se(lo, hi, n, m) - 1.96)
b1 <- c(hold(0.380862, 0.0955008, 0.7600259, 12, 11), hold(-0.0968761, -0.2302686, 0.0712257, 6, 9))
b2 <- c(hold(0.3910156, 0.1925736, 0.6763325, 12, 11), hold(0.1679827, 0.0162237, 0.3483014, 6, 9))
cat(sprintf("chance that 'above neutral' holds in 2B if the pilot value were the truth: branch 1 own %.2f coupled %.2f both %.2f; branch 2 own %.2f coupled %.2f both %.2f\n",
            b1[1], b1[2], prod(b1), b2[1], b2[2], prod(b2)))
