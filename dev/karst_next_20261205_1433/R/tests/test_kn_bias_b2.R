# Test of check B2 (kb_b2_cells of R/kn_bias_build_report.R) on made-up q and CORRECT draws: the pooled statistic must fall inside the 0.1%..99.9% range of its chi-square at about the
# stated rate (0.998), also for a population with one clone at 0.93; a wrong q must fall outside; a case with no kept karyotype is left out and "not evaluable" when df < 1.
#   Rscript R/tests/test_kn_bias_b2.R        (cwd: the study folder)
suppressWarnings(RNGkind("Mersenne-Twister", "Inversion", "Rejection")); set.seed(20261207)
src <- readLines("R/kn_bias_build_report.R"); i <- grep("^kb_b2_cells <- ", src); j <- grep("^if \\(sys.nframe", src)[1L] - 1L
eval(parse(text = src[i:j]))     # the function only (the script's main block is not run)
res <- data.frame(check = character(), ok = logical(), stringsAsFactors = FALSE)
chk <- function(name, ok, detail = "") { res[nrow(res) + 1L, ] <<- list(name, isTRUE(ok)); cat(if (isTRUE(ok)) "PASS " else "FAIL ", name, if (nzchar(detail)) paste0("  [", detail, "]") else "", "\n", sep = "") }
depth <- 220L
run <- function(q, q_true = q, n_tp = 400L, reps = 100L) {      # share of repeats whose pooled statistic is inside the range (n_tp correct first time points per repeat)
  inside <- logical(reps); dfs <- numeric(reps)
  for (r in seq_len(reps)) {
    X <- 0; df <- 0
    for (t in seq_len(n_tp)) { o <- stats::rmultinom(1L, depth, q_true)[, 1L]; a <- kb_b2_cells(depth * q, o, depth); X <- X + a[["x"]]; df <- df + a[["df"]] }
    dfs[r] <- df
    inside[r] <- df >= 1 && X >= stats::qchisq(0.001, df) && X <= stats::qchisq(0.999, df)
  }
  c(inside = mean(inside), df = mean(dfs))
}
qs <- list(
  mocklike = c(0.40, 0.20, 0.15, 0.10, 0.06, 0.04, 0.02, 0.015, 0.01, 0.005),
  one_clone_093 = c(0.93, rep(0.07 / 700, 700)),
  two_clones_rest_0.0001 = c(0.7, 0.2999, 0.0001),
  heavy_tail = { x <- 1 / (1:300)^1.2; x / sum(x) },
  tiny_only = rep(1 / 5000, 5000))
for (nm in names(qs)) {
  q <- qs[[nm]]; r <- run(q)
  if (nm == "tiny_only") chk(paste0("B2 ", nm, ": no karyotype with E >= 5 is left out (df 0), not evaluable"), r[["df"]] == 0 && r[["inside"]] == 0, sprintf("mean df %.0f", r[["df"]]))
  else chk(paste0("B2 correct draws, ", nm, ": inside the 99.8% range in at least 97% of 100 repeats"), r[["inside"]] >= 0.97, sprintf("inside %.2f, mean df %.0f", r[["inside"]], r[["df"]]))
}
q <- qs$mocklike; qw <- c(0.30, 0.25, 0.15, 0.10, 0.06, 0.04, 0.04, 0.03, 0.02, 0.01)
chk("B2 a wrong q (draws from another distribution) falls outside in at least 95% of 100 repeats", run(q, qw, n_tp = 100L)[["inside"]] <= 0.05)
chk("B2 one first time point whose only kept cell is the whole population: df 0, X 0", identical(unname(kb_b2_cells(c(220, 0.5), c(219, 1), 220)), c(0, 0)))
a <- kb_b2_cells(c(100, 50, 10, rep(0.1, 600)), c(100, 50, 10, rep(0, 600)), 220)   # E_rest = 220 - 160 = 60 >= 5: 4 cells
chk("B2 rest E 60: 4 cells, df 3", a[["df"]] == 3)
b <- kb_b2_cells(c(100, 90, 20, rep(0.1, 100)), c(100, 90, 20, rep(0, 100)), 220)   # E_rest = 10 >= 5: kept: 4 cells
c3 <- kb_b2_cells(c(100, 100, 15, rep(0.01, 500)), c(100, 100, 15, rep(0, 500)), 220)   # E_rest = 5 -> kept (>= 5)
d <- kb_b2_cells(c(100, 100, 17, rep(0.001, 500)), c(100, 100, 17, rep(0, 500)), 220)   # E_rest = 3 < 5: merged into the smallest kept cell: 3 cells
chk("B2 rest E 3 (below 5) is merged into the smallest kept cell: 3 cells, df 2", d[["df"]] == 2 && b[["df"]] == 3)
n <- sum(!res$ok); cat(sprintf("\n%d of %d checks pass\n", nrow(res) - n, nrow(res))); if (n) quit(status = 1L)
