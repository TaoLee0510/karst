# Step 03.5 (local): unit tests of the deterministic operator (fp_det.cpp) and of the
# added modes of the random kernel (fp_abm.cpp), on small lists; no Salehi data.
#   Rscript scripts/s03_tests.R        -> qa/one_step.tsv, qa/unit_tests.tsv
cache <- file.path(tempdir(), "fpt"); dir.create(cache, showWarnings = FALSE)
Rcpp::sourceCpp("scripts/fp_abm.cpp", cacheDir = cache); Rcpp::sourceCpp("scripts/fp_det.cpp", cacheDir = cache)
R <- list(); add <- function(test, item, value, expected, tol) R[[length(R) + 1L]] <<- data.frame(test = test, item = item,
  value = value, expected = expected, tolerance = tol, pass = isTRUE(abs(value - expected) <= tol))
nomat <- matrix(numeric(0), 0, 0)
rabm <- function(init, E, f, beta, n_steps, M, rec = 1L, seed = 1L, ...) fp_run_abm(init, stats::setNames(as.list(f), E), beta, 0.1, as.integer(n_steps),
  M, 0.01, as.integer(rec), as.integer(seed), nomat, NA_real_, ...)
## 1. b(n) = E[min(Poisson(n a), n)]: closed form vs direct sum
for (n in c(1, 2, 3, 7, 50, 400)) for (a in c(0.01, 0.1, 0.9, 2.5)) {
  k <- 0:(n + 200); direct <- sum(pmin(k, n) * dpois(k, n * a)) + n * ppois(n + 200, n * a, lower.tail = FALSE)
  add("b(n) closed form", sprintf("n=%d a=%.2f", n, a), fp_det_b(n, a, 0L), direct, 1e-12 * max(1, direct)) }
add("b(n) fractional interpolation", "x=2.25 a=0.3", fp_det_b(2.25, 0.3, 0L), 0.75 * fp_det_b(2, 0.3, 0L) + 0.25 * fp_det_b(3, 0.3, 0L), 1e-14)
add("b(n) non-positive rate", "f<=0", fp_det_b(10, 0, 0L), 0, 0)
## 2. beta = 0: one type, two types; analytic multi-step recursion
E1 <- "2.2.2"; d <- fp_det_run(E1, 0.5, 1000, 0, 0.1, 10L, c(0L, 10L), 2L, 1e12, 0.01, integer(0), numeric(0), 0L, 1L)
x <- 1000; for (s in 1:10) x <- x + fp_det_b(x, 0.05, 0L)
add("beta 0 single type", "total after 10 steps vs recursion", d$total[11], x, 1e-9 * x)
add("beta 0 single type", "composition constant", d$freq[["10"]], 1, 1e-15)
E2 <- c("2.2.2", "3.2.2"); d2 <- fp_det_run(E2, c(0.9, 0.3), c(500, 500), 0, 0.1, 20L, c(0L, 20L), 2L, 1e12, 0.01, integer(0), numeric(0), 0L, 1L)
add("beta 0 two types", "faster type frequency rises", as.numeric(d2$freq[["20"]][1] > 0.5), 1, 0)
## 3. kernel rows and sparse vs dense one step (beta 0.02, open list)
E3 <- c("2.2.2", "3.2.2", "1.2.2", "2.3.2", "2.1.2", "2.2.3", "2.2.1", "3.3.2", "4.2.2")
k1 <- fp_det_kernel_check(E3, 0.02, 1L); k6 <- fp_det_kernel_check(E3, 0.02, 6L)
add("kernel", "max |in_E + out_of_E + tail - 1| (m 1)", max(abs(k1$in_E + k1$out_of_E + k1$tail - 1)), 0, 1e-12)
add("kernel", "max |in_E + out_of_E + tail - 1| (m 6)", max(abs(k6$in_E + k6$out_of_E + k6$tail - 1)), 0, 1e-12)
dense_P <- function(k, n) { P <- matrix(0, n, n); for (i in 1:n) { if (k$start[i + 1] > k$start[i]) { ix <- (k$start[i] + 1):k$start[i + 1]; P[i, k$child[ix] + 1] <- k$prob[ix] } }; P }
P6 <- dense_P(k6, length(E3)); f3 <- c(0.9, 0.5, 0.3, 0.8, 0.4, 1.2, 0.2, 0.6, 0.7); x3 <- c(500, 30, 2, 0.4, 0, 7, 1, 0, 3.5)
b3 <- fp_det_b(x3, pmax(f3, 0) * 0.1, 0L); xd <- x3 - b3 + as.numeric(2 * b3 %*% P6)
ds <- fp_det_run(E3, f3, x3, 0.02, 0.1, 1L, 1L, 2L, 1e12, 0.01, integer(0), numeric(0), 0L, 6L)
add("sparse vs dense one step", "max |difference| / total", max(abs(ds$freq[["1"]] * sum(xd) - xd)) / sum(xd), 0, 1e-12)
add("sparse vs dense one step", "boundary loss = 2 sum b out_of_E", ds$boundary_loss[2], sum(2 * b3 * k6$out_of_E), 1e-12)
## 4. one step from the same parent state: random mean vs conditional mean (closed list around a parent, high beta)
lab <- function(v) paste(v, collapse = ".")
nb <- function(v) { out <- list(); for (c in seq_along(v)) for (s in c(-2, -1, 1, 2)) { w <- v; w[c] <- w[c] + s; if (all(w >= 0)) out[[length(out) + 1L]] <- w }; out }
par <- c(2, 1, 2); E4 <- unique(c(lab(par), vapply(nb(par), lab, ""), unlist(lapply(nb(par), function(w) vapply(nb(w), lab, "")))))
f4 <- rep(0.6, length(E4)); beta4 <- 0.05
k4 <- fp_det_kernel_check(E4, beta4, 5L)
os <- list()
for (n in c(1L, 2L, 5L, 50L, 1000L)) {
  init <- stats::setNames(list(n), lab(par)); nrep <- 4000L
  sims <- vapply(1:nrep, function(s) { r <- rabm(init, E4, f4, beta4, 1L, 1e12, 1L, s); v <- r[["1"]]; out <- stats::setNames(numeric(length(E4)), E4); out[names(v)] <- v; out }, numeric(length(E4)))
  m <- rowMeans(sims); se <- apply(sims, 1, stats::sd) / sqrt(nrep)
  x0 <- stats::setNames(numeric(length(E4)), E4); x0[lab(par)] <- n
  dd <- fp_det_run(E4, f4, x0, beta4, 0.1, 1L, 1L, 2L, 1e12, 0.01, integer(0), numeric(0), 0L, 5L)
  ex <- stats::setNames(dd$freq[["1"]] * dd$total[2], E4)
  obs <- se > 0
  z <- (m[obs] - ex[obs]) / se[obs]
  rare_ok <- all(exp(-ex[!obs] * nrep) > 1e-4 | m[!obs] > 0)   # labels never seen: zero occurrences plausible (P > 1e-4)
  os[[length(os) + 1L]] <- data.frame(n = n, replicates = nrep, labels_seen = sum(obs), labels_unseen = sum(!obs), unseen_max_expected = if (any(!obs)) max(ex[!obs]) else 0, unseen_plausible = rare_ok, max_abs_z = max(abs(z)), parent_mean_sim = m[lab(par)], parent_exp = ex[lab(par)],
    total_mean_sim = sum(m), total_exp = sum(ex), total_z = (sum(m) - sum(ex)) / (stats::sd(colSums(sims)) / sqrt(nrep)), tail_bound_m5 = max(k4$tail))
  add("one-step conditional mean", sprintf("n=%d max |z| over labels (<= 4)", n), as.numeric(max(abs(z)) <= 4), 1, 0)
  add("one-step conditional mean", sprintf("n=%d unseen labels plausible", n), as.numeric(rare_ok), 1, 0)
}
utils::write.table(do.call(rbind, os), "qa/one_step.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
## 5. dilution triggers (strictly greater than M), same-day read, proportional dilution keeps frequencies, extinction
d5 <- fp_det_run(E2, c(0.0, 0.0), c(600, 400), 0, 0.1, 3L, c(1L, 3L), 0L, 1000, 0.01, integer(0), numeric(0), 0L, 1L)
add("trigger", "total == M: no event", nrow(d5$events), 0, 0)
d6 <- fp_det_run(E2, c(0.5, 0.0), c(600, 400), 0, 0.1, 3L, c(1L, 3L), 0L, 1000, 0.01, integer(0), numeric(0), 0L, 1L)
add("trigger", "total > M: event at step 1", d6$events$step[1], 1, 0)
add("trigger", "read after the same-step dilution (total after)", d6$total[2], d6$events$total_after[1], 1e-9)
d7 <- fp_det_run(E2, c(0.5, 0.5), c(600, 400), 0, 0.1, 1L, 1L, 1L, 1e12, 0.01, 1L, 0.37, 0L, 1L)
d8 <- fp_det_run(E2, c(0.5, 0.5), c(600, 400), 0, 0.1, 1L, 1L, 2L, 1e12, 0.01, integer(0), numeric(0), 0L, 1L)
add("proportional dilution", "frequencies unchanged at large counts", max(abs(d7$freq[["1"]] - d8$freq[["1"]])), 0, 1e-12)
ex <- rabm(list("2.2.2" = 5, "3.2.2" = 3), E2, c(0.1, 0.1), 0, 2L, 1e12, 1L, 1L, dilution_mode = 1L, fixed_steps = 1L, fixed_r = 1e-9, log_events = TRUE)
add("extinction", "records after a total loss are empty", length(ex$records[["2"]]), 0, 0)
r1 <- rabm(list("2.2.2" = 999, "3.2.2" = 1), E2, c(0.0, 0.0), 0, 2L, 1000, 1L, 1L, log_events = TRUE)
add("trigger (random kernel)", "total == M: no event", nrow(r1$events), 0, 0)
r2 <- rabm(list("2.2.2" = 1000, "3.2.2" = 1), E2, c(0.0, 0.0), 0, 2L, 1000, 1L, 1L, log_events = TRUE)
add("trigger (random kernel)", "total > M: event at step 1", r2$events$step[1], 1, 0)
## 6. equal K and N tables, same seed: identical
eqa <- rabm(list("2.2.2" = 900, "3.2.2" = 100), E3, rep(0.7, length(E3)), 0.02, 30L, 5000, 10L, 3L)
eqb <- rabm(list("2.2.2" = 900, "3.2.2" = 100), E3, rep(0.7, length(E3)), 0.02, 30L, 5000, 10L, 3L)
add("equal tables", "identical records, same seed", as.numeric(identical(eqa, eqb)), 1, 0)
## 7. low-variance retention: marginal unbiasedness and the total
n7 <- c(1, 2, 3, 5, 40, 7, 1, 1, 900); E7 <- E3; init7 <- stats::setNames(as.list(n7), E7)
lv <- vapply(1:4000, function(s) { r <- rabm(init7, E7, rep(0, 9), 0, 1L, 1e12, 1L, 1L, dilution_mode = 1L, fixed_steps = 1L, fixed_r = 0.3,
  sampling_mode = 1L, lowvar_seed = 10000L + s); v <- r$records[["1"]]; o <- stats::setNames(numeric(9), E7); o[names(v)] <- v; o }, numeric(9))
mz <- max(abs(rowMeans(lv) - 0.3 * n7) / pmax(apply(lv, 1, stats::sd) / sqrt(4000), 1e-12))
add("low-variance retention", "max |z| of the mean survivors vs r n (<= 4)", as.numeric(mz <= 4), 1, 0)
add("low-variance retention", "total survivors within floor/ceiling of r T", as.numeric(all(colSums(lv) %in% c(floor(0.3 * sum(n7)), ceiling(0.3 * sum(n7))))), 1, 0)
## 8. known direction: a fitter neighbour gains under K-like rates and not under N-like rates (deterministic)
fk <- c(0.6, 1.2, 0.6, 0.6, 0.6, 0.6, 0.6, 0.6, 0.6)
dk <- fp_det_run(E3, fk, c(1e4, 100, 0, 0, 0, 0, 0, 0, 0), 0.02, 0.1, 100L, 100L, 0L, 1e6, 0.01, integer(0), numeric(0), 0L, 1L)
dn <- fp_det_run(E3, rep(sum(c(1e4, 100) * fk[1:2]) / 10100, 9), c(1e4, 100, 0, 0, 0, 0, 0, 0, 0), 0.02, 0.1, 100L, 100L, 0L, 1e6, 0.01, integer(0), numeric(0), 0L, 1L)
add("known direction", "fitter type has a higher share under K than under N", as.numeric(dk$freq[["100"]][2] > dn$freq[["100"]][2]), 1, 0)
U <- do.call(rbind, R); dir.create("qa", showWarnings = FALSE)
utils::write.table(U, "qa/unit_tests.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
print(U[!U$pass, ]); cat(sum(U$pass), "of", nrow(U), "unit tests pass\n")
print(do.call(rbind, os))
