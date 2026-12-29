# kn_ua_m2_line.R -- design note D_UA_M2_r2.md 6.5: how often the proposed line of step 1 gives a wrong answer when nothing changes.
# Made-up numbers only; reads no data. Differences per base are drawn around 0 (points), independent between readings.
# Percentile intervals from B resamples of whole bases. Run: Rscript --vanilla R/kn_ua_m2_line.R
set.seed(20261228)
B <- 2000L; R <- 1500L
W <- lapply(c(`11` = 11, `13` = 13, `15` = 15, `23` = 23), function(n) t(rmultinom(B, n, rep(1, n))) / n)
draws <- function(n, sd, kind) {                       # n bases x R studies
  x <- matrix(rnorm(n * R), n)
  if (kind == "skewed") x <- x * ifelse(matrix(runif(n * R), n) < 0.2, 2.1, 0.38)   # most bases near 0, a few large
  x * sd
}
ends <- function(x, tails) { m <- apply(W[[as.character(nrow(x))]] %*% x, 2, sort); list(lo = m[pmax(1, floor(tails[1] * B)), ], hi = m[ceiling((1 - tails[2]) * B), ]) }
part1 <- list(c(11, 8, 2.7), c(23, 8, 3.2), c(13, 8, 6.2))   # bases, spread, least fall: E true; S own default; S coupled default
rest10 <- list(c(11, 2), c(23, 2), c(13, 6), c(23, 5), c(23, 5), c(15, 5), c(15, 5))   # E default; S true x2; W x4
rest14 <- list(c(11, 2), c(23, 2), c(13, 6), c(23, 3), c(23, .8), c(15, .8), c(15, .2), c(23, 5), c(23, 5), c(15, 5), c(15, 5))
run <- function(f, kind, rest, k) {
  ok <- stop_ <- logical(R)
  for (p in part1) { x <- draws(p[1], p[2] * f, kind); e <- ends(x, c(0.025 / k, 0.05 / 6)); m <- colMeans(x)
    ok <- ok | (e$hi < 0 & -m >= p[3]); stop_ <- stop_ | (e$lo > 0 & m > 1) }
  for (p in rest) { x <- draws(p[1], p[2] * f, kind); e <- ends(x, c(0.025 / k, 0.05 / 6)); stop_ <- stop_ | (e$lo > 0 & colMeans(x) > 1) }
  100 * c(mean(ok), mean(stop_))
}
cat("wrong pass of part 1, wrong stop of part 2, in % of", R, "made-up studies in which nothing changes\n")
for (f in c(0.5, 1, 2)) for (kind in c("normal", "skewed")) {
  a <- run(f, kind, rest14, 1); b <- run(f, kind, rest10, 10)
  cat(sprintf("spread x %-3s %-6s | first draft (14 readings, 95%%): pass %4.1f stop %4.1f | now (10 readings, 99.5%%): pass %4.1f stop %4.1f\n", f, kind, a[1], a[2], b[1], b[2]))
}
