# test_kn_l1e_toy.R -- unit tests of R/kn_l1e_toy.R (design/D1e_FORM.md section 5 and 6).
#   Rscript R/tests/test_kn_l1e_toy.R [--study=DIR]
# Writes only to a temporary directory. Synthetic numbers only. Exit status 1 on any failure.
args <- commandArgs(TRUE)
a_study <- sub("^--study=", "", grep("^--study=", args, value = TRUE))
study <- if (length(a_study)) a_study else getwd()
source(file.path(study, "R", "kn_l1e_toy.R"))
t_start <- proc.time()[1]
n_pass <- 0L; n_fail <- 0L
check <- function(cond, msg) { ok <- isTRUE(cond); if (ok) n_pass <<- n_pass + 1L else { n_fail <<- n_fail + 1L; cat("FAIL:", msg, "\n") }; invisible(ok) }
near <- function(a, b, tol, msg) check(all(abs(a - b) <= tol), sprintf("%s (max diff %.3g, tol %.3g)", msg, max(abs(a - b)), tol))
tmp <- tempfile("l1e_test_"); dir.create(tmp)
info <- l1e_fallback_info()

## ---- 1. seeds: reproducible, path-free ---------------------------------------------------------------
k1 <- l1e_key("design", 0.01, 200L, 2L, "x2", "non_major_high", 7L)
check(identical(k1, "L1E_TOY_v1|design|s0=0.01|n=200|k=2|size=x2|class=non_major_high|rep=7"), "key format of P10")
check(identical(l1e_key("core", 0.05, 50L, 0L, "none", "none", 1L, TRUE), "L1E_TOY_v1_pilot|core|s0=0.05|n=50|k=0|size=none|class=none|rep=1"), "pilot key prefix")
check(!grepl("/", k1, fixed = TRUE) && !grepl(Sys.info()[["nodename"]], k1, fixed = TRUE), "key holds no path or host")
sha_shell <- strsplit(system(sprintf("printf %%s '%s' | shasum -a 256", k1), intern = TRUE), " ")[[1]][1]
check(identical(l1e_seed_of(k1), strtoi(substr(sha_shell, 1, 7), 16L)), "seed = first 7 hex digits of SHA-256 (independent shasum)")
check(identical(l1e_sha256_str("abc"), "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"), "SHA-256 of 'abc'")
set.seed(1); d1 <- l1e_make_dataset(info, 0.01, 200L, 2L, "x2", "non_major_high", 7L)
old <- setwd(tmp); set.seed(99); invisible(runif(10)); d2 <- l1e_make_dataset(info, 0.01, 200L, 2L, "x2", "non_major_high", 7L); setwd(old)
check(identical(d1$x, d2$x) && identical(d1$lam, d2$lam) && identical(d1$e, d2$e), "same key gives the same data, whatever the global RNG state and working directory")
d3 <- l1e_make_dataset(info, 0.01, 200L, 2L, "x2", "non_major_high", 8L)
check(!identical(d1$x, d3$x), "another replicate index gives other data")
d4 <- l1e_make_dataset(info, 0.01, 200L, 2L, "x2", "non_major_high", 7L, pilot = TRUE)
check(!identical(d1$x, d4$x), "pilot seeds differ from study seeds")
d5 <- l1e_make_dataset(info, 0.05, 200L, 2L, "x2", "non_major_high", 7L)
check(!identical(d1$e[!d1$large][1:5], d5$e[!d5$large][1:5] / 5), "sigma0 enters the key (other core draws)")

## ---- 2. generation counts per cell (P4, P5) ------------------------------------------------------------
check(identical(l1e_counts(info$share, 50L), c(5L, 23L, 22L)), "n = 50: largest remainder gives 5, 23, 22 (tie to table order)")
check(identical(l1e_counts(info$share, 200L), c(20L, 90L, 90L)) && identical(l1e_counts(info$share, 1000L), c(100L, 450L, 450L)), "n = 200, 1000 counts")
for (n in L1E_NS) for (cfg in list(c(0, "none", "none"), c(1, "x1.3", "major"), c(2, "x2", "non_major_low"), c(5, "x1.3", "non_major_high"))) {
  k <- as.integer(cfg[1]); ds <- l1e_make_dataset(info, 0.01, n, k, cfg[2], cfg[3], 3L)
  cnt <- l1e_counts(info$share, n)
  check(length(ds$x) == n && sum(cnt) == n, sprintf("n=%d length", n))
  check(identical(as.integer(table(factor(ds$st_lab, info$label))), cnt), sprintf("n=%d class counts", n))
  check(sum(ds$large) == k, sprintf("n=%d k=%d number of large states", n, k))
  if (k > 0) {
    check(all(ds$st_lab[ds$large] == cfg[3]), "large states lie in the cell's class")
    check(all(abs(abs(ds$e[ds$large]) - L1E_STEP_A[[cfg[2]]]) < 1e-15), "large states have size A")
  }
  for (i in seq_len(nrow(info))) check(all(ds$lam[ds$st_lab == info$label[i]] %in% info$lam_set[[i]]), "lambda from the fallback list of its class")
}
sg <- unlist(lapply(1:60, function(r) sign(l1e_make_dataset(info, 0.01, 50L, 5L, "x2", "non_major_low", r)$e[l1e_make_dataset(info, 0.01, 50L, 5L, "x2", "non_major_low", r)$large])))
check(mean(sg > 0) > 0.4 && mean(sg < 0) > 0.4, "signs of large steps are both present")
big <- lapply(1:20, function(r) l1e_make_dataset(info, 0.01, 1000L, 0L, "none", "none", r))
check(abs(sd(unlist(lapply(big, function(d) d$e))) / 0.01 - 1) < 0.03, "other residuals ~ N(0, sigma0^2)")
check(abs(sd(unlist(lapply(big, function(d) (d$x - d$e) * sqrt(d$lam)))) - 1) < 0.03, "x = e + eps / sqrt(lambda) with eps ~ N(0, 1)")
tiny <- info; tiny$share <- c(0.02, 0.49, 0.49)
check(l1e_cell_skipped(tiny, 50L, 2L, "major") && !l1e_cell_skipped(tiny, 50L, 1L, "major") && !l1e_cell_skipped(info, 50L, 5L, "major"), "cell skipped when the class has fewer than k states")
check(nrow(l1e_cells(info)) == 1L + 3 * 2 * 3 && identical(l1e_cells(info)$cell[1], "0|none|none"), "19 cells, k = 0 first")
# file mode: quantile interpolation of log lambda, u in (0.05, 0.95)
q <- rbind(c(10, 20, 40, 80, 160), c(1e3, 2e3, 4e3, 8e3, 16e3))
tf <- file.path(tmp, "information_classes.tsv")
write.table(data.frame(state_class = c("non_major", "major"), info_class = c("low", "high"), share = c(0.9, 0.1),
                       lambda_q05 = q[, 1], lambda_q25 = q[, 2], lambda_q50 = q[, 3], lambda_q75 = q[, 4], lambda_q95 = q[, 5]), tf, sep = "\t", quote = FALSE, row.names = FALSE)
fi <- l1e_read_info(tf)
set.seed(5); l <- l1e_draw_lambda(fi, 1, 20000)
check(all(l >= 10 - 1e-9 & l <= 160 + 1e-9) && abs(median(l) / 40 - 1) < 0.03, "file mode: lambda within [q05, q95], median at q50")
check(identical(l1e_read_info(file.path(tmp, "absent.tsv"))$label, info$label), "absent table -> fallback grid")

## ---- 3. the fit of G against a closed form; gradients; inner solve --------------------------------------
set.seed(11); n <- 80
lam <- exp(runif(n, log(3), log(1e5))); x <- rnorm(n, 0, sqrt(0.02^2 + 1 / lam))
gs <- l1e_spec("G")
for (eta in log(c(0.003, 0.01, 0.08))) {
  s <- exp(2 * eta) + 1 / lam; cf <- 0.5 * log(2 * pi * s) + x^2 / (2 * s)
  near(l1e_eval(gs, x, lam, eta)$l, cf, 1e-9, sprintf("G Laplace term = exact marginal (eta = %.2f)", eta))
  B <- lam * exp(2 * eta) / (1 + lam * exp(2 * eta))
  near(l1e_eval(gs, x, lam, eta)$e, B * x, 1e-9 * max(abs(x)), "G mode = B x")
}
Lcf <- function(h) sum(0.5 * log(2 * pi * (exp(2 * h) + 1 / lam)) + x^2 / (2 * (exp(2 * h) + 1 / lam))) + l1e_hyper(h)
ft <- l1e_fit(gs, x, lam)
oo <- optimize(Lcf, c(L1E_LOG_LO, L1E_LOG_HI), tol = 1e-12)
near(ft$eta, oo$minimum, 2e-5, "nlminb fit of G = optimum of the closed-form objective")
check(ft$code == 0, "nlminb converged")
near(ft$L, oo$objective, 1e-6, "objective value at the optimum")
# score equation of G in the text: sigma^2 sum (x^2 - s)/s^2 = (eta - log 0.01)/1.5^2
h0 <- ft$eta; s0 <- exp(2 * h0) + 1 / lam
near(exp(2 * h0) * sum((x^2 - s0) / s0^2), (h0 - L1E_LOG_MU) / L1E_LOG_SD^2, 1e-5, "G score equation (3.2 text)")
# S2 equals two separate G fits
grp <- ifelse(lam > 1e3, 1L, 2L)
f2 <- l1e_fit(gs, x, lam, grp, 2L)
fa <- l1e_fit(gs, x[grp == 1], lam[grp == 1]); fb <- l1e_fit(gs, x[grp == 2], lam[grp == 2])
near(f2$eta, c(fa$eta, fb$eta), 2e-5, "S2 = two independent G fits (own hyperprior and bounds)")
# analytic gradient (section 3 score) against central differences, all forms with a gradient
for (fm in c("G", "Hk1", "Hk2", "Hk3", "Ha5", "Ha10", "Ha20", "T6")) {
  sp <- l1e_spec(fm); xx <- c(x, 0.25, -0.7, 0.4); ll <- c(lam, 300, 1e4, 30)
  for (h0 in log(c(0.004, 0.02, 0.1))) {
    r <- l1e_eval(sp, xx, ll, h0, deriv = TRUE); ga <- sum(l1e_score(r$ev, ll))
    hh <- 1e-4; gn <- (sum(l1e_eval(sp, xx, ll, h0 + hh)$l) - sum(l1e_eval(sp, xx, ll, h0 - hh)$l)) / (2 * hh)
    check(abs(ga - gn) <= 1e-5 * max(1, abs(gn)), sprintf("score of %s at eta=%.2f: analytic %.8g, numeric %.8g", fm, h0, ga, gn))
  }
}
# inner solve: g(e_hat) = 0 to 1e-10 max(|x|, sigma), log-concave forms
for (fm in c("Hk1", "Hk2", "Hk3", "Ha5", "Ha10", "Ha20")) {
  sp <- l1e_spec(fm); h0 <- log(0.02); m <- l1e_modes(sp, x, lam, h0)$first
  gfun <- function(e, xi, li) li * (e - abs(xi)) + l1e_ev(sp, e, h0)$psi
  ref <- vapply(seq_along(x), function(i) uniroot(gfun, c(0, abs(x[i])), xi = x[i], li = lam[i], tol = 1e-15 * max(abs(x[i]), 1e-300), extendInt = "no")$root, 0)
  check(all(abs(m - ref) <= 1e-10 * pmax(abs(x), 0.02) + 1e-15), sprintf("inner solve of %s to 1e-10 max(|x|, sigma)", fm))
}
# non-log-concave: the scan with the monotone certificate and the cached global grid against a literal per-state scan
literal <- function(sp, xi, li, eta) {
  s <- exp(eta); ax <- abs(xi); g <- function(e) li * (e - ax) + l1e_ev(sp, e, eta)$psi
  grid <- sort(unique(c(seq(0, ax, length.out = 600), pmin(ax, s * 10^seq(-3, 3, length.out = 600)))))
  gv <- g(grid); up <- which(gv[-length(gv)] < 0 & gv[-1] >= 0)
  rt <- vapply(up, function(i) uniroot(g, c(grid[i], grid[i + 1]), tol = 1e-15 * max(ax, 1e-300))$root, 0)
  list(first = rt[1], last = rt[length(rt)], n = length(rt))
}
set.seed(21); nb <- 150
lb <- exp(runif(nb, log(3), log(3000))); xb <- exp(runif(nb, log(0.002), log(1.5))) * sample(c(-1, 1), nb, TRUE)
for (cfg in list(list("T6", log(0.01)), list("T6", log(0.003)), list("C1", log(0.05)))) {
  sp <- l1e_spec(cfg[[1]]); eta <- cfg[[2]]; nn <- if (cfg[[1]] == "C1") 60L else nb
  mm <- l1e_modes(sp, xb[1:nn], lb[1:nn], eta, need_last = TRUE)
  lit <- lapply(seq_len(nn), function(i) literal(sp, xb[i], lb[i], eta))
  tol <- 1e-8 * pmax(abs(xb[1:nn]), exp(eta))
  check(all(abs(mm$first - vapply(lit, function(z) z$first, 0)) <= tol), sprintf("%s eta=%.2f: first local minimum = literal scan", cfg[[1]], eta))
  check(all(abs(mm$last - vapply(lit, function(z) z$last, 0)) <= tol), sprintf("%s eta=%.2f: last local minimum = literal scan", cfg[[1]], eta))
  check(identical(as.integer(mm$ncross), vapply(lit, function(z) as.integer(z$n), 1L)), sprintf("%s eta=%.2f: number of local minima = literal scan (%d states with two)", cfg[[1]], eta, sum(mm$ncross >= 2)))
}

# targeted states (large x, low information) so that C1 and T show several local minima
set.seed(22); xt <- exp(runif(60, log(0.1), log(1.5))) * sample(c(-1, 1), 60, TRUE); lt <- exp(runif(60, log(3), log(300)))
for (cfg in list(list("C1", log(0.05)), list("C1", log(0.02)), list("T6", log(0.02)))) {
  sp <- l1e_spec(cfg[[1]]); eta <- cfg[[2]]
  mm <- l1e_modes(sp, xt, lt, eta, need_last = TRUE); lit <- lapply(seq_along(xt), function(i) literal(sp, xt[i], lt[i], eta))
  tol <- 1e-8 * pmax(abs(xt), exp(eta))
  check(all(abs(mm$first - vapply(lit, function(z) z$first, 0)) <= tol) && all(abs(mm$last - vapply(lit, function(z) z$last, 0)) <= tol) &&
          identical(as.integer(mm$ncross), vapply(lit, function(z) as.integer(z$n), 1L)),
        sprintf("%s sigma=%.2f targeted states: first, last and count of minima = literal scan (%d states with two)", cfg[[1]], exp(eta), sum(mm$ncross >= 2)))
}

# a chunk of flagged states whose |x| lies below the smallest positive grid point (no crossing column)
set.seed(3); xc <- c(10^runif(160, -12, -9), 0.5, -0.8, 0.3, 1.1); lc <- c(runif(160, 3, 30), 5, 50, 20, 8)
mc <- l1e_modes(l1e_spec("T6"), xc, lc, log(0.01), need_last = TRUE)
litc <- lapply(c(1:5, 100, 160, 161:164), function(i) literal(l1e_spec("T6"), xc[i], lc[i], log(0.01)))
ii <- c(1:5, 100, 160, 161:164)
check(all(is.finite(mc$first)) && all(abs(mc$first[ii] - vapply(litc, function(z) z$first, 0)) <= 1e-8 * pmax(abs(xc[ii]), 0.01)) && all(mc$ncross[1:160] == 1L),
      "scan: chunk with no positive grid point below its largest |x| falls back to the bracket [0, |x|]")
check(inherits(try(l1e_read_info({ f <- file.path(tmp, "bad.tsv"); write.table(data.frame(state_class = "major", info_class = "a|b", share = 1, lambda_q05 = 1, lambda_q25 = 2, lambda_q50 = 3, lambda_q75 = 4, lambda_q95 = 5), f, sep = "\t", quote = FALSE, row.names = FALSE); f }), silent = TRUE), "try-error"),
      "l1e_read_info refuses a class label that contains '|'")

## ---- 4. best of 40 for T and C1 (P8) ---------------------------------------------------------------------
find_two <- function(sp, eta, want_last_lower) {
  s <- exp(eta); res <- NULL
  for (l in c(20, 50, 100, 200, 400, 800, 1600)) for (xv in seq(0.02, 1.2, by = 0.02)) {
    lit <- literal(sp, xv, l, eta); if (lit$n >= 2) {
      jo <- function(e) l / 2 * (xv - e)^2 + l1e_ev(sp, e, eta)$nld
      if (!want_last_lower || jo(lit$last) < jo(lit$first) - 1e-6) return(c(l, xv))
    } }
  NULL
}
for (cfg in list(list("T6", log(0.01)), list("C1", log(0.05)))) {
  sp <- l1e_spec(cfg[[1]]); eta <- cfg[[2]]
  tw <- find_two(sp, eta, TRUE)
  check(!is.null(tw), sprintf("%s: found a state with two local minima and the larger one lower", cfg[[1]]))
  if (is.null(tw)) next
  set.seed(31); nn <- 14
  lamv <- c(rep(tw[1], 6), exp(runif(8, log(50), log(3000)))); xv <- c(rep(c(1, -1), 3) * tw[2], rnorm(8, 0, 0.005))
  sk <- l1e_key("starts", 0.01, nn, 1L, "x2", "major", 1L)
  m40 <- l1e_modes40(sp, xv, lamv, eta, sk)
  m40b <- l1e_modes40(sp, xv, lamv, eta, sk)
  check(identical(m40, m40b), "best of 40 is reproducible from its seed")
  mm <- l1e_modes(sp, xv, lamv, eta, need_last = TRUE)
  # independent count of states with two local minima: dense sign scan
  nloc <- vapply(seq_along(xv), function(i) { ax <- abs(xv[i]); gr <- sort(unique(c(seq(0, ax, length.out = 40000), exp(eta) * 10^seq(-3, 3, length.out = 4000)))); gr <- gr[gr <= ax]
    gv <- lamv[i] * (gr - ax) + l1e_ev(sp, gr, eta)$psi; sum(gv[-length(gv)] < 0 & gv[-1] >= 0) }, 0)
  check(m40$n_two_min == sum(nloc >= 2) && m40$n_two_min >= 6 - 0, sprintf("%s: exact count of states with two local minima (%d) = dense scan", cfg[[1]], m40$n_two_min))
  check(m40$n_modes >= 2 && m40$n_modes <= 40, sprintf("%s: number of distinct modes among 40 starts = %d", cfg[[1]], m40$n_modes))
  # independent joint objective of start 1 (all at 0 -> first) and start 2 (all at x -> last)
  Jall <- function(em) sum(lamv / 2 * (abs(xv) - em)^2 + l1e_ev(sp, em, eta)$nld)
  check(abs(m40$J_first - Jall(mm$first)) < 1e-9, "joint objective of the default (first-minimum) mode")
  check(m40$J_best <= min(Jall(mm$first), Jall(mm$last)) + 1e-9, "best of 40 is at most start 1 and start 2")
  check(m40$J_best < m40$J_first - 1e-6, sprintf("%s: best of 40 has a lower joint objective than the default start (%.4f < %.4f)", cfg[[1]], m40$J_best, m40$J_first))
  # every coordinate of the best mode is a local minimum (g = 0 with g' >= 0) and equals first or last
  eb <- abs(m40$e_best); gb <- lamv * (eb - abs(xv)) + l1e_ev(sp, eb, eta)$psi
  check(all(abs(gb) < 1e-6 * pmax(1, lamv * abs(xv))) && all(abs(eb - mm$first) < 1e-9 | abs(eb - mm$last) < 1e-9), "best mode: each coordinate is the first or the last local minimum")
  check(all(sign(m40$e_best) == sign(xv)), "estimates keep the sign of x")
}
# log-concave forms are unimodal: the fit path reports one mode, no second minimum
dsx <- l1e_make_dataset(info, 0.01, 50L, 5L, "x2", "major", 2L)
rr <- l1e_run_dataset(dsx, info, 1L, forms = c("G", "Hk2", "Ha10", "S2"))
check(all(rr$rows$n_modes40 == 1L) && all(rr$rows$n_two_min == 0L) && all(rr$rows$sse_def == rr$rows$sse_b40), "log-concave forms: one mode, best of 40 = default")

## ---- 5. the data-set runner and the part runner -----------------------------------------------------------
ra <- l1e_run_dataset(dsx, info, 1L)
check(nrow(ra$rows) == 10L && identical(ra$rows$form, L1E_FORMS) && nrow(ra$planted) == 5L * 10L, "ten form settings; five planted states each")
G <- ra$rows[ra$rows$form == "G", ]
chk <- l1e_fit(l1e_spec("G"), dsx$x, dsx$lam)
check(abs(G$sigma_hat - exp(chk$eta)) < 1e-12 && abs(G$sse_def - sum(((chk$e_hat - dsx$e)[!dsx$large])^2)) < 1e-12, "dataset runner: G scale and sse of the other states")
cn <- make.names(info$label)
check(all(abs(ra$rows$sse_def - rowSums(ra$rows[, paste0("sse_def_", cn)])) < 1e-10) && all(ra$rows$n_other == rowSums(ra$rows[, paste0("nn_", cn)])), "per-class sums add up to the totals")
check(all(is.na(ra$rows$sigma_hat_nonmajor[ra$rows$form != "S2"])) && is.finite(ra$rows$sigma_hat_nonmajor[ra$rows$form == "S2"]), "S2 reports two scales")
check(all(ra$rows$sse_def[ra$rows$form %in% c("T6", "C1")] >= 0) && all(is.na(ra$rows$grid_nlocmin[ra$rows$form == "S2"])), "grid diagnostics skipped for S2")
l1e_design_list_orig <- l1e_design_list
# the part runner on a tiny design (n = 50 only), stop rule, ledger, partial-row cleaning, projection, summary, rule
l1e_design_list <- function() list(c(0.01, 50L))
L1E_CPU_STOP <- 3
d1dir <- file.path(tmp, "run"); dir.create(d1dir)
cpu1 <- l1e_run_part(d1dir, info, 1L, log = function(...) invisible())
lg <- read.delim(file.path(d1dir, "toy_cpu_part1.tsv"))
check(identical(sort(unique(lg$rep)), 1L) && nrow(lg) == 19L && all(lg$status == "done"), "stop rule: part 1 finished replicate index 1 and did not start index 3")
dd <- read.delim(file.path(d1dir, "toy_datasets_part1.tsv"), check.names = FALSE); pp <- read.delim(file.path(d1dir, "toy_planted_part1.tsv"))
check(nrow(dd) == 190L && nrow(pp) == 10L * sum(c(1, 2, 5)) * 2 * 3, "rows of toy_datasets (19 cells x 10 forms) and toy_planted")
check(!"split" %in% names(dd) && !"split" %in% names(pp), "no split column")
# a partial data set (rows without ledger entry) is removed on restart
write.table(dd[1:10, ], file.path(d1dir, "toy_datasets_part1.tsv"), sep = "\t", quote = FALSE, row.names = FALSE, append = FALSE)
l1e_append(transform(dd[dd$k == 1 & dd$class == "major" & dd$size == "x1.3", ][1:10, ], rep = 3L), file.path(d1dir, "toy_datasets_part1.tsv"))
l1e_clean_partial(d1dir, 1L)
check(nrow(read.delim(file.path(d1dir, "toy_datasets_part1.tsv"), check.names = FALSE)) == 10L, "clean_partial drops rows without a ledger entry")
write.table(dd, file.path(d1dir, "toy_datasets_part1.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
cpu2 <- l1e_run_part(d1dir, info, 1L, log = function(...) invisible())
check(nrow(read.delim(file.path(d1dir, "toy_cpu_part1.tsv"))) == 19L, "restart skips data sets in the ledger (and stops at the CPU limit)")
L1E_CPU_STOP <- 3
l1e_run_part(d1dir, info, 2L, log = function(...) invisible())
l1e_run_part(d1dir, info, 0L, pilot = TRUE, log = function(...) invisible())
pj <- l1e_project(d1dir)
check(nrow(pj) == 1L && pj$part1_reps >= 1L && pj$part2_reps >= 1L && pj$required == 50L, "projection from the pilot ledger")
sm <- l1e_summarise(d1dir, info, B = 200L)$summary
check(!any(sm$complete), "two replicate indices < 50: reported incomplete")
check(all(sm$R_star == 2L), "R* = replicate indices 1..2 complete in all cells")
sg_ <- sm[sm$form == "G" & sm$measure == "rmse_pooled", ]
check(is.na(sg_$contrast) && sg_$value > 0, "G has no contrast; RMSE value positive")
sh <- sm[sm$form == "Hk2" & sm$measure == "rmse_pooled", ]
dall <- read.delim(file.path(d1dir, "toy_datasets_part1.tsv"), check.names = FALSE); dall2 <- read.delim(file.path(d1dir, "toy_datasets_part2.tsv"), check.names = FALSE)
da <- rbind(dall, dall2)
rm_ <- function(f) sqrt(sum(da$sse_def[da$form == f]) / sum(da$n_other[da$form == f]))
check(abs(sh$value - rm_("Hk2")) < 1e-12 && abs(sh$contrast - rm_("Hk2") / rm_("G")) < 1e-12 && is.finite(sh$mcse) && sh$contrast_type == "ratio", "summary pooled RMSE and ratio to G recomputed from the part files")
pa <- rbind(read.delim(file.path(d1dir, "toy_planted_part1.tsv")), read.delim(file.path(d1dir, "toy_planted_part2.tsv")))
pc <- pa[pa$form == "Hk2" & pa$class == "major", ]; pg <- pa[pa$form == "G" & pa$class == "major", ]
bs <- sum(pc$eh_def * pc$e) / sum(pc$e^2); bg <- sum(pg$eh_def * pg$e) / sum(pg$e^2)
ss <- sm[sm$form == "Hk2" & sm$measure == "slope" & sm$group == "major", ]
check(abs(ss$value - bs) < 1e-12 && abs(ss$contrast - (bs - bg)) < 1e-12 && ss$contrast_type == "diff", "summary slope b and difference from G recomputed from the planted rows")
k0 <- sm[sm$form == "Hk2" & sm$measure == "rmse_k0", ]; d0 <- da[da$k == 0 & da$form == "Hk2", ]; g0 <- da[da$k == 0 & da$form == "G", ]
check(abs(k0$contrast - sqrt(sum(d0$sse_def) / sum(g0$sse_def))) < 1e-12, "k = 0 RMSE ratio recomputed")
check(all(sm$value[sm$measure == "share_nonfinite"] == 0) && length(unique(sm$form[sm$measure == "share_nonfinite"])) == 10L && identical(l1e_nonfinite_note(sm), ""), "Fix D: share_nonfinite rows for all ten forms, zero, no note")
check(all(c("T6", "C1") %in% sm$form[sm$est == "best40"]) && !any(sm$est[sm$form == "Hk2"] == "best40"), "best40 rows only for T and C1")
ru <- l1e_rule(sm)
check(is.character(ru$verdict) && nrow(ru$table) == 9L, "rule runs on a real summary")
# command line: argument parser and the summarise mode on a temporary study folder
pa_ <- l1e_parse_args(c("--part", "2", "--pilot", "--study=/x/y", "--info_conversion=B/((1 - B) s)"))
check(identical(pa_$part, "2") && isTRUE(pa_$pilot) && identical(pa_$study, "/x/y") && identical(pa_$info_conversion, "B/((1 - B) s)"), "argument parser: --part 2, --pilot, --key=value")
tstudy <- file.path(tmp, "study"); dir.create(file.path(tstudy, "results_local", "l1e_toy"), recursive = TRUE)
invisible(file.copy(list.files(d1dir, "^toy_(datasets|planted|cpu)_part", full.names = TRUE), file.path(tstudy, "results_local", "l1e_toy")))
invisible(capture.output(l1e_main(c("--summarise", paste0("--study=", tstudy)))))
rl <- read.delim(file.path(tstudy, "results_local", "l1e_toy", "toy_rule.tsv"), stringsAsFactors = FALSE)
check(file.exists(file.path(tstudy, "results_local", "l1e_toy", "toy_summary.tsv")) && tail(rl$form, 1) == "VERDICT" && grepl("study incomplete", tail(rl$verdict, 1)) && grepl("50", tail(rl$verdict, 1)), "--summarise writes toy_summary.tsv and toy_rule.tsv; fewer than 50 indices -> incomplete, nothing selected")
check(!file.exists(file.path(tstudy, "results_local", "l1e_toy", "protocol_hash.txt")), "--summarise does not write protocol_hash.txt")
dn <- read.delim(file.path(tstudy, "results_local", "l1e_toy", "toy_datasets_part1.tsv"), check.names = FALSE)
dn$nonfinite[dn$form == "C1"][1] <- 2L
write.table(dn, file.path(tstudy, "results_local", "l1e_toy", "toy_datasets_part1.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
invisible(capture.output(l1e_main(c("--summarise", paste0("--study=", tstudy)))))
rl2 <- read.delim(file.path(tstudy, "results_local", "l1e_toy", "toy_rule.tsv"), stringsAsFactors = FALSE)
check(grepl("\\[note: non-finite state terms occurred: C1\\]", tail(rl2$verdict, 1)), "Fix D: verdict line carries the non-finite note")
sm2 <- read.delim(file.path(tstudy, "results_local", "l1e_toy", "toy_summary.tsv"), stringsAsFactors = FALSE)
check(sm2$value[sm2$measure == "share_nonfinite" & sm2$form == "C1"] > 0 && sm2$value[sm2$measure == "share_nonfinite" & sm2$form == "G"] == 0, "Fix D: share_nonfinite in toy_summary.tsv")
# Fix A: completeness over all four design points
mk_inc <- function(rows) do.call(rbind, lapply(rows, function(r) data.frame(sigma0 = r[1], n = r[2], R_star = r[3], complete = r[4] == 1)))
l1e_design_list_tiny <- l1e_design_list; l1e_design_list <- l1e_design_list_orig
Sa <- mk_inc(list(c(0.01, 50, 100, 1), c(0.01, 200, 100, 1), c(0.01, 1000, 30, 1), c(0.05, 200, 100, 1)))
check(length(l1e_incomplete_points(Sa)) == 0L, "Fix A: all four design points complete")
Sb <- Sa; Sb$complete[4] <- FALSE; Sb$R_star[4] <- 40
check(identical(l1e_incomplete_points(Sb), "sigma0 = 0.05, n = 200"), "Fix A: an incomplete sigma0 = 0.05 point makes the study incomplete")
check(identical(l1e_incomplete_points(Sa[1:3, ]), "sigma0 = 0.05, n = 200"), "Fix A: a design point with no row at all is incomplete")
check(identical(l1e_incomplete_points(Sa[c(1, 2, 4), ]), "sigma0 = 0.01, n = 1000"), "Fix A: n = 1000 missing")
l1e_design_list <- l1e_design_list_tiny
# hash: only from l1e_write_hash; fallback word; a recorded table sha is checked
hd <- file.path(tmp, "hashdir"); dir.create(hd)
hv <- l1e_write_hash(study, hd, list(file = "f.tsv", sha256 = "abc", column = "col", conversion = "line 1"))
check(file.exists(file.path(hd, "protocol_hash.txt")) && identical(unname(hv["info_table"]), "fallback") && identical(unname(hv["info_conversion"]), "line 1"), "protocol_hash.txt written by l1e_write_hash with the word fallback and the four source fields")
check(!file.exists(file.path(d1dir, "protocol_hash.txt")), "a run never writes protocol_hash.txt")
check(identical(l1e_check_hash(hd), "ok"), "hash check passes for fallback")
dir.create(file.path(hd, "input")); invisible(file.copy(tf, file.path(hd, "input", "information_classes.tsv")))
check(inherits(try(l1e_check_hash(hd), silent = TRUE), "try-error"), "hash check stops when the table in use differs from the recorded one")

## ---- 6. the selection rule on hand-made summary rows (section 6) -------------------------------------------
cls <- c("major", "non_major_high", "non_major_low")
mkS <- function(form, d = list(), rp = c(1, 1, 1), r0 = c(1, 1, 1), est = NULL, mc = 0.001, s0 = 0.01, ns = L1E_NS) {
  if (is.null(est)) est <- if (form %in% L1E_NONLC) "best40" else "default"
  out <- list()
  for (i in seq_along(ns)) {
    for (cl in cls) { v <- if (!is.null(d[[cl]])) d[[cl]][i] else 0
      out[[length(out) + 1L]] <- data.frame(sigma0 = s0, n = ns[i], R_star = 100L, complete = TRUE, form = form, est = est, measure = "slope", group = cl, value = 0.5, contrast_type = "diff", contrast = v, mcse = mc) }
    out[[length(out) + 1L]] <- data.frame(sigma0 = s0, n = ns[i], R_star = 100L, complete = TRUE, form = form, est = est, measure = "rmse_pooled", group = "all", value = 1, contrast_type = "ratio", contrast = rp[i], mcse = mc)
    out[[length(out) + 1L]] <- data.frame(sigma0 = s0, n = ns[i], R_star = 100L, complete = TRUE, form = form, est = est, measure = "rmse_k0", group = "all", value = 1, contrast_type = "ratio", contrast = r0[i], mcse = mc)
  }
  do.call(rbind, out)
}
rule_of <- function(...) l1e_rule(do.call(rbind, list(...)))
row_of <- function(r, f) r$table[r$table$form == f, ]
# (a) a qualifying log-concave form
r <- rule_of(mkS("Hk2", list(major = c(0.12, 0.15, 0.11))))
check(row_of(r, "Hk2")$qualifies && grepl("^form Hk2 goes on", r$verdict), "(a) Hk2 qualifies with +0.10 in one class at every n")
# (b) equality at the thresholds counts
r <- rule_of(mkS("Hk2", list(major = c(0.10, 0.10, 0.10)), rp = c(1.02, 1.02, 1.02), r0 = c(1.02, 1.02, 1.02)))
check(row_of(r, "Hk2")$qualifies, "(b) b - b(G) = 0.10 and ratio = 1.02 pass (>= and <=)")
# (c) the k = 0 clause: pooled ratio fine, k = 0 ratio 1.03 at one n
r <- rule_of(mkS("Ha10", list(major = c(0.2, 0.2, 0.2)), rp = c(1.0, 1.0, 1.0), r0 = c(1.0, 1.03, 1.0)))
check(row_of(r, "Ha10")$clause1 && !row_of(r, "Ha10")$clause2 && !row_of(r, "Ha10")$qualifies && grepl("default Gaussian stays", r$verdict), "(c) k = 0 clause turns 'qualifies' into 'does not qualify'")
r <- rule_of(mkS("Ha10", list(major = c(0.2, 0.2, 0.2)), rp = c(1.0, 1.03, 1.0), r0 = c(1.0, 1.0, 1.0)))
check(!row_of(r, "Ha10")$clause2, "(c2) pooled ratio 1.03 at one n fails")
# (d) J10: same class at every n
r <- rule_of(mkS("Hk2", list(major = c(0.15, 0.15, 0.05), non_major_high = c(0.05, 0.05, 0.15))))
check(!row_of(r, "Hk2")$clause1, "(d) class A at n = 50, 200 and class B at n = 1000 does not satisfy 'the same class at every n'")
# (e) ordering: log-concave first, then the larger gain; T6 with the larger gain ranks after
r <- rule_of(mkS("Hk2", list(major = c(0.12, 0.12, 0.12))), mkS("Ha10", list(non_major_high = c(0.18, 0.2, 0.19))), mkS("T6", list(major = c(0.4, 0.4, 0.4))))
check(row_of(r, "Ha10")$rank == 1L && row_of(r, "Hk2")$rank == 2L && row_of(r, "T6")$rank == 3L && grepl("^form Ha10 goes on", r$verdict), "(e) log-concave before T/C1; larger gain first (gain = max over classes of min over n)")
check(abs(row_of(r, "Ha10")$gain - 0.18) < 1e-12, "(e) gain = smallest over n")
# (f) only T or C1 qualifies: the route statement
r <- rule_of(mkS("Hk2", list(major = c(0.12, 0.12, 0.12)), r0 = c(1.0, 1.05, 1.0)), mkS("C1", list(major = c(0.2, 0.2, 0.2))))
check(grepl("non-log-concave prior with a fixed multi-start search whose instability is measured, not removed", r$verdict) && grepl("Tao's decision at the gate", r$verdict), "(f) no log-concave form qualifies, C1 does: the stated words")
# (g) T and C1 are judged on the best of 40, not the default start
r <- rule_of(mkS("T6", list(major = c(0.2, 0.2, 0.2)), est = "default"), mkS("T6", list(major = c(0.01, 0.01, 0.01)), est = "best40"))
check(!row_of(r, "T6")$qualifies && row_of(r, "T6")$est == "best40", "(g) T6: the default-start result does not count")
r <- rule_of(mkS("T6", list(major = c(0.2, 0.2, 0.2)), est = "default"), mkS("T6", list(major = c(0.2, 0.2, 0.2)), est = "best40", r0 = c(1, 1, 1.5)))
check(!row_of(r, "T6")$qualifies, "(g2) T6 fails on the best-of-40 k = 0 ratio")
# (h) nothing qualifies
r <- rule_of(mkS("Hk2", list(major = c(0.05, 0.05, 0.05))), mkS("C1", list(major = c(0.05, 0.05, 0.05))))
check(identical(r$verdict, "no form qualifies: the default Gaussian stays"), "(h) the default Gaussian stays")
# (i) within Monte Carlo error and sensitivity flag
r <- rule_of(mkS("Hk2", list(major = c(0.101, 0.2, 0.2)), mc = 0.01), mkS("Hk1", list(major = c(0.01, 0.01, 0.01))), mkS("Hk3", list(major = c(0.01, 0.01, 0.01))))
check(row_of(r, "Hk2")$qualifies && row_of(r, "Hk2")$within_mc && grepl("within Monte Carlo error", r$verdict), "(i) 0.101 vs 0.10 with se 0.01: within Monte Carlo error")
check(isTRUE(row_of(r, "Hk2")$sens_both_fail) && grepl("both of its sensitivity constants fail", r$verdict), "(i) primary qualifies while both sensitivity constants fail: flagged")
r <- rule_of(mkS("Hk2", list(major = c(0.3, 0.3, 0.3))), mkS("Hk1", list(major = c(0.3, 0.3, 0.3))), mkS("Hk3", list(major = c(0.01, 0.01, 0.01))))
check(!isTRUE(row_of(r, "Hk2")$sens_both_fail) && !row_of(r, "Hk2")$within_mc, "(i2) one sensitivity passes: no flag; far from the thresholds: not within error")
# (j) sigma0 = 0.05 sensitivity does not change the verdict
r <- rule_of(mkS("Hk2", list(major = c(0.3, 0.3, 0.3))), mkS("Hk2", list(non_major_high = c(0, 0.0, 0)), s0 = 0.05, ns = 200L))
check(row_of(r, "Hk2")$qualifies && identical(row_of(r, "Hk2")$s05_qualifies, FALSE) && grepl("goes on", r$verdict), "(j) sigma0 = 0.05 reported beside the verdict, it does not change it")
# (k) a missing n leaves a clause unmet
r <- rule_of(mkS("Hk2", list(major = c(0.3, 0.3)), ns = c(50L, 200L)))
check(!row_of(r, "Hk2")$qualifies, "(k) a form without results at n = 1000 does not qualify")

# (l) Fix B: within_mc over all classes and n, and the verdict words in every branch
r <- rule_of(mkS("Hk2", list(major = c(0.3, 0.3, 0.3), non_major_high = c(0.101, 0.2, 0.3)), mc = 0.01))
check(row_of(r, "Hk2")$qualifies && row_of(r, "Hk2")$within_mc && !row_of(r, "Hk2")$within_mc_deciding && grepl("goes on \\(within Monte Carlo error: Hk2\\)", r$verdict),
      "(l) a second class within two se of 0.10 flags within_mc; the deciding class does not; words after the verdict")
r <- rule_of(mkS("Hk2", list(major = c(0.3, 0.3, 0.3)), rp = c(1.021, 1, 1), mc = 0.01))
check(row_of(r, "Hk2")$within_mc && !row_of(r, "Hk2")$qualifies && grepl("^no form qualifies: the default Gaussian stays \\(within Monte Carlo error: Hk2\\)", r$verdict),
      "(l2) a primary that fails within Monte Carlo error: the words on 'the default Gaussian stays'")
r <- rule_of(mkS("Hk2", list(major = c(0.099, 0.3, 0.3)), mc = 0.01), mkS("C1", list(major = c(0.2, 0.2, 0.2))))
check(grepl("Tao's decision at the gate \\(within Monte Carlo error: Hk2\\)", r$verdict), "(l3) the words on the T/C1 route statement")
r <- rule_of(mkS("Hk2", list(major = c(0.3, 0.3, 0.3))), mkS("Hk1", list(major = c(0.1, 0.1, 0.1)), mc = 0.01))
check(!grepl("within Monte Carlo", r$verdict), "(l4) no primary within error: no words")

## ---- 7. Fix C: the --part guard ---------------------------------------------------------------------------------
gstudy <- file.path(tmp, "gstudy"); gdir <- file.path(gstudy, "results_local", "l1e_toy")
dir.create(file.path(gstudy, "design"), recursive = TRUE); dir.create(file.path(gstudy, "R", "tests"), recursive = TRUE); dir.create(file.path(gdir, "input"), recursive = TRUE)
invisible(file.copy(file.path(study, "design", "D1e_FORM.md"), file.path(gstudy, "design", "D1e_FORM.md")))
invisible(file.copy(file.path(study, "R", "kn_l1e_toy.R"), file.path(gstudy, "R", "kn_l1e_toy.R")))
invisible(file.copy(file.path(study, "R", "tests", "test_l1e_h_density.R"), file.path(gstudy, "R", "tests", "test_l1e_h_density.R")))
gfail <- function() inherits(try(l1e_part_guard(gstudy, gdir), silent = TRUE), "try-error")
gmsg <- function() conditionMessage(attr(try(l1e_part_guard(gstudy, gdir), silent = TRUE), "condition"))
check(gfail() && grepl("run not started; tell the main session", gmsg()) && grepl("protocol_hash.txt does not exist", gmsg()), "Fix C: no protocol_hash.txt -> run not started")
invisible(l1e_write_hash(gstudy, gdir, list(file = "f", sha256 = "a", column = "c", conversion = "B/((1 - B) s)")))
check(gfail() && grepl("no pilot run", gmsg()), "Fix C: no pilot projection -> run not started")
pj_ok <- data.frame(sigma0 = c(0.01, 0.01, 0.01, 0.05), n = c(50L, 200L, 1000L, 200L), projected_complete = c(86, 86, 30, 86), required = c(50L, 50L, 15L, 50L), ok = TRUE)
write.table(pj_ok, file.path(gdir, "toy_pilot_projection.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
check(!gfail(), "Fix C: hash, files and projection all in order -> the guard passes")
pj_bad <- pj_ok; pj_bad$ok[2] <- FALSE; write.table(pj_bad, file.path(gdir, "toy_pilot_projection.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
check(gfail() && grepl("fewer complete replicate indices", gmsg()), "Fix C: a not-ok projection -> run not started")
write.table(pj_ok, file.path(gdir, "toy_pilot_projection.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
cat("# changed\n", file = file.path(gstudy, "R", "kn_l1e_toy.R"), append = TRUE)
check(gfail() && grepl("code_toy_sha256", gmsg()), "Fix C: the code in use differs from the recorded hash")
invisible(file.copy(file.path(study, "R", "kn_l1e_toy.R"), file.path(gstudy, "R", "kn_l1e_toy.R"), overwrite = TRUE))
cat("x\n", file = file.path(gstudy, "design", "D1e_FORM.md"), append = TRUE)
check(gfail() && grepl("note_sha256", gmsg()), "Fix C: the note differs from the recorded hash")
invisible(file.copy(file.path(study, "design", "D1e_FORM.md"), file.path(gstudy, "design", "D1e_FORM.md"), overwrite = TRUE))
check(!gfail(), "Fix C: files restored -> the guard passes again")
invisible(file.copy(tf, file.path(gdir, "input", "information_classes.tsv")))
check(gfail() && grepl("info_table", gmsg()), "Fix C: an information table appeared after the hash was written")
invisible(file.remove(file.path(gdir, "input", "information_classes.tsv")))
# through the command line: the failing guard stops before any part file exists
unlink(file.path(gdir, "toy_pilot_projection.tsv"))
rr_ <- try(l1e_main(c("--part", "1", paste0("--study=", gstudy))), silent = TRUE)
check(inherits(rr_, "try-error") && !any(grepl("^toy_(datasets|planted|cpu)_part", list.files(gdir))), "Fix C: --part with a failing guard stops before any fit and writes no part file")

cat(sprintf("test_kn_l1e_toy: %d passed, %d failed, CPU %.1f s\n", n_pass, n_fail, proc.time()[1] - t_start))
unlink(tmp, recursive = TRUE)
if (n_fail > 0L) quit(status = 1)
