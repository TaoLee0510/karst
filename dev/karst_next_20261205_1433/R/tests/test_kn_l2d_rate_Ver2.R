# Tests of step M1.5 of line L2d (stage M1, a missegregation rate per chromosome): the rate patch, the fit plug-in, the gates that the code must make testable
# (design/D2d_RATE_M1_r2.md, sha256 efaa61a24e1906a48a89fdd30aa8bb816521db1933a05700bbee714e0e38568c, sections 2, 3.1 to 3.4, 4, 6 gates 1 to 3, 11).
#   KN_L2D_RATE_LIB=<library with the patched karst> KN_L2D_RATE_BASE_LIB=<library with the package at db9893c1 as it is> Rscript R/tests/test_kn_l2d_rate_Ver2.R
#   (defaults: results_local/l2d_m1_dev/lib and results_local/l2d_m1_dev/lib_base; KN_L2D_TEST_SECTIONS=1,2,... runs some sections only.)
# SYNTHETIC fixtures only: toy count tables made here (22 chromosomes, three majors and some neighbours), random domains, made-up row ids. No population, data
# set, fit, forecast or design table with a `split` column is read, and the split guard is not started (nothing here reads one). The only files read from the
# study are the two frozen tables (weights, lengths), code files and the checks file of the weights. Scratch under results_local/l2d_m1_dev/. One R process at
# a time; child R processes (one library each) are run one after the other.
#
# Sections: 1 frozen tables and the one place of the rates (W1-W4); 2 kernel and self probability without the attribute and with 22 ones against the unpatched
# library (gate 1, functions); 3 kernel law on the probability scale (gate 2); 4 refusals of the patch (A3); 5 one fit and its export against the unpatched library
# (gate 1, fit and map); 6 round trip of the weights and the guard (gate 3, B1-B4); 7 the plug-in (C1-C4, section 4.2 and 4.3); 8 the patch's scope and the static guard
# check; 9 the plug-in's refusals.
args <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args[grep("^--file=", args)])))
study <- normalizePath(file.path(here, "..", ".."))
dev <- file.path(study, "results_local", "l2d_m1_dev")
lib <- Sys.getenv("KN_L2D_RATE_LIB", file.path(dev, "lib")); lib_base <- Sys.getenv("KN_L2D_RATE_BASE_LIB", file.path(dev, "lib_base"))
if (!dir.exists(file.path(lib, "karst")) || !dir.exists(file.path(lib_base, "karst"))) stop("the patched and the unpatched karst libraries are needed: ", lib, ", ", lib_base, call. = FALSE)
.libPaths(c(lib, .libPaths()))
Sys.setenv(KN_STUDY = study, KN_L2D_TEST = "1")
suppressPackageStartupMessages({ library(digest); requireNamespace("karst"); requireNamespace("TMB") })
for (f in c("kn_run2_lib.R", "kn_l2d_rate_plugins_Ver2.R", "kn_split_guard_check.R")) source(file.path(study, "R", f))
ns <- asNamespace("karst")
scratch <- file.path(dev, "test_scratch"); dir.create(scratch, recursive = TRUE, showWarnings = FALSE)
sections <- as.integer(strsplit(Sys.getenv("KN_L2D_TEST_SECTIONS", "1,2,3,4,5,6,7,8,9"), ",", fixed = TRUE)[[1L]])
fails <- 0L; n_ok <- 0L
ok <- function(cond, msg) { p <- isTRUE(cond); cat(if (p) "PASS " else "FAIL ", msg, "\n", sep = ""); if (p) n_ok <<- n_ok + 1L else fails <<- fails + 1L }
ok_child <- function(o, msg) { ok(identical(o, "done"), msg); if (!identical(o, "done")) cat(paste(utils::head(o, 15L), collapse = "\n"), "\n") }
err_class <- function(expr) tryCatch({ expr; character(0) }, error = function(e) class(e))
err_msg <- function(expr) tryCatch({ expr; "" }, error = function(e) conditionMessage(e))
quiet <- function(expr) suppressWarnings(expr)
rscript <- file.path(R.home("bin"), "Rscript")
# A child R process: the code is written to a file and run with one library first; the output lines are returned.
child <- function(code, libs) {
  f <- tempfile("child_", tmpdir = scratch, fileext = ".R"); writeLines(code, f)
  out <- suppressWarnings(system2(rscript, c("--vanilla", shQuote(f)), stdout = TRUE, stderr = TRUE,
                                  env = c(paste0("R_LIBS=", libs), paste0("KN_STUDY=", study), "KN_L2D_TEST=1")))
  unlink(f); out
}

# ---- fixtures -----------------------------------------------------------------------------------------------------------------------------------------
lab <- function(m) paste(m, collapse = ".")
# A toy count table, 22 chromosomes: three majors and their one-step neighbours on chromosomes 1 to 4, 21 and 22 (copy number >= 1), counts of the neighbours made up.
toy_counts <- function(seed = 1L, p = 22L) {
  set.seed(seed)
  base <- rbind(rep(2, p), c(3, rep(2, p - 1L)), c(2, 3, rep(2, p - 2L)))
  nb <- list()
  for (i in 1:3) for (cc in c(1:4, 21:22)) for (d in c(-1, 1)) { x <- base[i, ]; x[cc] <- x[cc] + d; nb[[length(nb) + 1L]] <- x }
  nb <- do.call(rbind, nb); nb <- nb[!duplicated(apply(nb, 1L, lab)), , drop = FALSE]
  nb <- nb[!(apply(nb, 1L, lab) %in% apply(base, 1L, lab)), , drop = FALSE]
  m <- cbind(t0 = c(2500, 1500, 1000, stats::rpois(nrow(nb), 3)), t1 = c(2000, 2200, 1200, stats::rpois(nrow(nb), 4)))
  rownames(m) <- c(apply(base, 1L, lab), apply(nb, 1L, lab)); m
}
cnt <- toy_counts()
w_tab <- KL2DR$tables$w
w_arb <- c(0.5, 1.5, 1, 0.8, 1.2, rep(1, 17)); w_arb <- w_arb / mean(w_arb)       # an arbitrary positive vector with mean 1 to double precision
betas <- c(5e-5, 0.00049, 0.01)
cat(sprintf("karst %s from %s\n", utils::packageVersion("karst"), dirname(system.file(package = "karst"))))

# code that makes a random domain of 22-chromosome karyotypes (copy numbers 1 to 5), used by section 2 in both libraries
domain_code <- 'set.seed(11); K <- matrix(2L, 1L, 22L); for (i in 1:600) { x <- K[sample(nrow(K), 1L), ]; c1 <- sample(22L, 1L); x[c1] <- max(1L, min(5L, x[c1] + sample(c(-1L, 1L), 1L))); K <- rbind(K, x) }; K <- unique(K); storage.mode(K) <- "integer"; rownames(K) <- NULL'

if (1L %in% sections) {
cat("== 1. frozen tables and the rates (W1 to W4) ==\n")
chk <- readLines(file.path(study, "design", "tables", "l2d_m1_weights_checks.txt"))
exp_w <- sub("^weights_sha256 ", "", chk[grepl("^weights_sha256 ", chk)]); exp_l <- sub("^lengths_sha256 ", "", chk[grepl("^lengths_sha256 ", chk)])
ok(identical(KL2DR$tables$weights_sha256, exp_w) && nzchar(exp_w), "the recorded weights hash is the one of the checks file")
ok(identical(KL2DR$tables$lengths_sha256, exp_l) && nzchar(exp_l), "the recorded lengths hash is the one of the checks file")
ok(identical(KL2DR$tables$weights_sha256, digest::digest(file = file.path(study, "design", "tables", "l2d_m1_weights.tsv"), algo = "sha256")), "the weights hash is of the file")
ok(setequal(names(w_tab), c("wuni", "wlin3", "wlen", "wlin3rev", "wlenrev")), "five rules")
ok(all(vapply(w_tab, function(v) length(v) == 22L && all(is.finite(v)) && all(v > 0) && abs(mean(v) - 1) < 1e-14, NA)), "22 finite positive weights per rule, mean 1 to 1e-14")
ok(identical(w_tab$wuni, rep(1, 22)), "wuni is exactly 1")
ok(max(abs(w_tab$wlen - (KL2DR_len <- {
  L <- as.numeric(utils::read.delim(file.path(study, "design", "tables", "l2d_m1_lengths.tsv"), stringsAsFactors = FALSE)$length_bp); L / mean(L) }))) < 1e-14, "wlen = L_c / mean(L) within 1e-14")
ok(all(vapply(betas, function(b) all(b * unlist(w_tab) < 1), NA)), "beta * w below 1 for the rates in use")
ok(identical(kn_l2d_beta_chr(0.00049, w_tab$wlen), 0.00049 * w_tab$wlen) && identical(kn_l2d_beta_chr(structure(0.01, kn_rate_w = w_tab$wlen), w_tab$wlen), 0.01 * w_tab$wlen),
   "kn_l2d_beta_chr(beta, w) = as.numeric(beta) * w, the attribute dropped")
ok(identical(kn_l2d_rate_weights("wlen"), w_tab$wlen) && nzchar(err_msg(kn_l2d_rate_weights("wnone"))), "weights by rule id only; an unknown id stops")
}

if (2L %in% sections) {
cat("== 2. kernel and self probability against the unpatched library (gate 1, functions) ==\n")
code <- paste0('.libPaths(c("%s", .libPaths())); suppressPackageStartupMessages(library(karst)); ns <- asNamespace("karst")\n', domain_code, '\n',
  'betas <- c(5e-5, 0.00049, 0.01); res <- list(patch = exists("kn_l2d_rate_patch", envir = ns, inherits = FALSE))\n',
  'for (b in betas) { nm <- format(b); res[[paste0("k0_", nm)]] <- ns$sparse_division_kernel(K, b); res[[paste0("s0_", nm)]] <- ns$sparse_joint_self_probability(K, b)\n',
  '  if (res$patch) { bw <- structure(b, kn_rate_w = rep(1, 22)); res[[paste0("k1_", nm)]] <- ns$sparse_division_kernel(K, bw); res[[paste0("s1_", nm)]] <- ns$sparse_joint_self_probability(K, bw) } }\n',
  'res$n <- nrow(K); saveRDS(res, "%s"); cat("done\\n")')
f_base <- file.path(scratch, "s2_base.rds"); f_pat <- file.path(scratch, "s2_patched.rds")
o1 <- child(sprintf(code, lib_base, f_base), lib_base); o2 <- child(sprintf(code, lib, f_pat), lib)
ok_child(o1, "the unpatched child session ran"); ok_child(o2, "the patched child session ran")
rb <- readRDS(f_base); rp <- readRDS(f_pat)
ok(!rb$patch && rp$patch, "the unpatched library has no marker, the patched one has it")
ok(rb$n > 100L && rb$n == rp$n, sprintf("a random domain of %d karyotypes on 22 chromosomes", rb$n))
for (b in betas) {
  nm <- format(b)
  ok(identical(rb[[paste0("k0_", nm)]], rp[[paste0("k0_", nm)]]) && identical(rb[[paste0("s0_", nm)]], rp[[paste0("s0_", nm)]]),
     sprintf("beta %s, no attribute: kernel and self probability identical to the unpatched library", nm))
  ok(identical(rb[[paste0("k0_", nm)]], rp[[paste0("k1_", nm)]]) && identical(rb[[paste0("s0_", nm)]], rp[[paste0("s1_", nm)]]),
     sprintf("beta %s, 22 ones: kernel (from, to, log_prob, log_self) and self probability identical to the unpatched library (per-chromosome path)", nm))
}
}

if (3L %in% sections) {
cat("== 3. kernel law on the probability scale (gate 2) ==\n")
d <- matrix(2L, 6L, 22L)
d[2L, 1L] <- 1L; d[3L, 1L] <- 3L; d[4L, 21L] <- 3L; d[5L, 1:2] <- 3L; d[6L, 1:4] <- 1:4
storage.mode(d) <- "integer"
brute <- function(d, rate) {                                   # a plain loop: the product of the chromosomes' own laws (rate per chromosome)
  n <- nrow(d); p <- ncol(d)
  prob <- matrix(0, n, n)
  for (i in seq_len(n)) for (j in seq_len(n)) {
    diff <- d[j, ] - d[i, ]
    if (sum(abs(diff)) == 1L || i == j) {
      pr <- 1
      for (c in seq_len(p)) pr <- pr * karst_pij_cpp_ns(d[i, c], d[j, c], rate[c])
      prob[i, j] <- pr
    }
  }
  prob
}
karst_pij_cpp_ns <- function(a, b, r) ns$karst_pij_cpp(as.integer(a), as.integer(b), r)
for (wn in c("wlen", "arbitrary")) {
  w <- if (wn == "wlen") w_tab$wlen else w_arb
  for (b in betas) {
    rate <- b * w
    bf <- brute(d, rate)
    kk <- ns$sparse_division_kernel(d, structure(b, kn_rate_w = w))
    got <- matrix(0, 6L, 6L); got[cbind(kk$from, kk$to)] <- exp(kk$log_prob)
    off <- bf; diag(off) <- 0
    rel <- function(x, y) { z <- abs(x - y) / pmax(abs(y), .Machine$double.xmin); z[y == 0 & x == 0] <- 0; max(z) }
    ok(rel(got, off) < 1e-14 && all((got > 0) == (off > 0)), sprintf("weights %s, beta %g: exp(log_prob) of every edge = brute force within 1e-14 relative (max %.2g), same edges", wn, b, rel(got, off)))
    ok(rel(exp(kk$log_self), diag(bf)) < 1e-14, sprintf("weights %s, beta %g: exp(log_self) = brute force within 1e-14 relative (max %.2g)", wn, b, rel(exp(kk$log_self), diag(bf))))
    sp <- ns$sparse_joint_self_probability(d, structure(b, kn_rate_w = w))
    ok(rel(sp, diag(bf)) < 1e-14, sprintf("weights %s, beta %g: the self probability = brute force within 1e-14 relative (max %.2g)", wn, b, rel(sp, diag(bf))))
  }
}
# the weights act: equal rates give another kernel under wlen
k_u <- ns$sparse_division_kernel(d, 0.00049); k_w <- ns$sparse_division_kernel(d, structure(0.00049, kn_rate_w = w_tab$wlen))
ok(!identical(k_u$log_prob, k_w$log_prob) && !identical(k_u$log_self, k_w$log_self), "under wlen the kernel differs from the equal-rate kernel (the weights act)")
}

if (4L %in% sections) {
cat("== 4. refusals of the patch (A3) ==\n")
d <- matrix(2L, 3L, 22L); d[2L, 1L] <- 3L; d[3L, 2L] <- 1L
bad <- function(beta, f = ns$sparse_division_kernel, K = d) nzchar(err_msg(f(K, beta)))
ok(bad(structure(5e-5, kn_rate_w = w_tab$wlen[-1L])) && bad(structure(5e-5, kn_rate_w = w_tab$wlen[-1L]), ns$sparse_joint_self_probability), "21 weights: stop (kernel and self probability)")
ok(bad(structure(5e-5, kn_rate_w = w_tab$wlen * 1.01)) && bad(structure(5e-5, kn_rate_w = w_tab$wlen * 1.01), ns$sparse_joint_self_probability), "mean not 1: stop")
ok(bad(structure(5e-5, kn_rate_w = replace(rep(1, 22), 3L, 0))) && bad(structure(5e-5, kn_rate_w = replace(rep(1, 22), 3L, NA))) && bad(structure(5e-5, kn_rate_w = replace(rep(1, 22), 3L, Inf))),
   "a zero, an NA or an infinite weight: stop")
ok(bad(structure(0.6, kn_rate_w = w_tab$wlen)) && bad(structure(0.6, kn_rate_w = w_tab$wlen), ns$sparse_joint_self_probability), "beta * w_c of 1 or more: stop")
ok(bad(structure(5e-5, kn_rate_w = rep(1, 22)), K = d[, 1:21]) && bad(structure(5e-5, kn_rate_w = rep(1, 22)), ns$sparse_joint_self_probability, K = d[, 1:21]), "21 columns: stop")
ok(bad(structure(c(5e-5, 1e-4), kn_rate_w = rep(1, 22))), "two betas: stop")
ok(!bad(structure(5e-5, kn_rate_w = rep(1, 22))) && !bad(structure(5e-5, kn_rate_w = w_tab$wlen)), "a valid attribute runs")
ok(!bad(5e-5) && !bad(5e-5, K = d[, 1:21]), "no attribute: the package's own code (21 columns too)")
}

# ---- sections 5 to 7 share these fits ---------------------------------------------------------------------------------------------------------------------
fit_code <- function(libpath, out, which) sprintf(paste0(
  '.libPaths(c("%s", .libPaths())); suppressPackageStartupMessages({library(karst); library(digest)}); ns <- asNamespace("karst")\n',
  'cnt <- readRDS("%s"); w <- readRDS("%s"); res <- list()\n',
  'run <- function(beta) { set.seed(42); f <- suppressWarnings(karst::fit_sparse_joint(cnt, dt = 10, beta = beta)); labs <- c(rownames(cnt), paste(replace(rep(2, 22), 22, 4), collapse = "."), paste(replace(rep(2, 22), 1:2, 3), collapse = "."))\n',
  '  a <- suppressWarnings(karst::as_alfak(f, minobs = 10, nboot = 30, n0 = 5e4, nb = 2e6, correct_efflux = TRUE, first_time = 0, xval = FALSE, seed = 7L))\n',
  '  d <- f$diagnostics; d$seconds <- NULL; list(summary = f$summary, trend = f$trend, posterior = f$posterior, settings = f$settings, objective = d$objective, post_obj = d$posterior_objective, history = d$history, conv = d$convergence,\n',
  '       pred = stats::predict(f, labs), landscape = a$landscape, fit = f) }\n',
  'for (nm in strsplit("%s", ",")[[1]]) res[[nm]] <- run(switch(nm, none = 5e-5, ones = structure(5e-5, kn_rate_w = rep(1, 22)), wlen = structure(5e-5, kn_rate_w = w$wlen)))\n',
  'saveRDS(res, "%s"); cat("done\\n")'), libpath, file.path(scratch, "toy_counts.rds"), file.path(scratch, "weights.rds"), which, out)
saveRDS(cnt, file.path(scratch, "toy_counts.rds")); saveRDS(w_tab, file.path(scratch, "weights.rds"))

if (5L %in% sections) {
cat("== 5. one fit and its export against the unpatched library (gate 1, fit and map) ==\n")
f_b <- file.path(scratch, "s5_base.rds"); f_p <- file.path(scratch, "s5_patched.rds")
o1 <- child(fit_code(lib_base, f_b, "none"), lib_base); o2 <- child(fit_code(lib, f_p, "none,ones,wlen"), lib)
ok_child(o1, "the unpatched child session ran (fit, predict, as_alfak)"); ok_child(o2, "the patched child session ran (fits, predict, as_alfak)")
rb <- readRDS(f_b); rp <- readRDS(f_p)
same_parts <- function(a, b) all(vapply(c("summary", "trend", "posterior", "settings", "objective", "post_obj", "history", "conv", "pred", "landscape"), function(n) identical(a[[n]], b[[n]]), NA))
ok(same_parts(rb$none, rp$none), "no attribute: summary, trend, posterior, settings, objective, history, predict output and exported map identical to the unpatched library")
ok(same_parts(rb$none, rp$ones), "22 ones: the same parts identical to the unpatched library (per-chromosome path; only the attribute on data$beta differs)")
ok(is.null(attributes(rb$none$fit$data$beta)) && identical(attr(rp$ones$fit$data$beta, "kn_rate_w"), rep(1, 22)), "the attribute is the only difference in the stored data")
ok(!same_parts(rp$none, rp$wlen) && !identical(rp$none$summary$log_birth_mean, rp$wlen$summary$log_birth_mean), "under wlen the fit differs (the weights act)")
ok(rp$none$conv == 0 && rp$ones$conv == 0 && rp$wlen$conv == 0, "all three fits converged")
}

if (6L %in% sections) {
cat("== 6. round trip of the weights and the guard (gate 3; B1 to B4) ==\n")
f_w <- file.path(scratch, "s6_wlen.rds")
o <- child(fit_code(lib, f_w, "wlen"), lib)
ok_child(o, "a fit under wlen, predict and as_alfak (seed given) in the fitting session")
r1 <- readRDS(f_w)$wlen
# a fresh session with the rate library: the stored fit, predict and as_alfak again
code_again <- sprintf(paste0('.libPaths(c("%s", .libPaths())); suppressPackageStartupMessages(library(karst))\n',
  'r1 <- readRDS("%s")$wlen; f <- r1$fit; labs <- c(rownames(readRDS("%s")), paste(replace(rep(2, 22), 22, 4), collapse = "."), paste(replace(rep(2, 22), 1:2, 3), collapse = "."))\n',
  'a <- suppressWarnings(karst::as_alfak(f, minobs = 10, nboot = 30, n0 = 5e4, nb = 2e6, correct_efflux = TRUE, first_time = 0, xval = FALSE, seed = 7L))\n',
  'saveRDS(list(pred = stats::predict(f, labs), landscape = a$landscape, w = attr(f$data$beta, "kn_rate_w")), "%s"); cat("done\\n")'),
  lib, f_w, file.path(scratch, "toy_counts.rds"), file.path(scratch, "s6_again.rds"))
o <- child(code_again, lib)
ok_child(o, "the stored fit read in a fresh session with the rate library, predict and as_alfak again")
r2 <- readRDS(file.path(scratch, "s6_again.rds"))
ok(identical(r1$pred, r2$pred) && identical(r1$landscape, r2$landscape) && identical(r2$w, w_tab$wlen), "predict and the exported map identical in the two sessions; the weights travelled with the fit")
fit <- r1$fit
g <- kn_l2d_rate_guard(fit, "wlen", recorded = "wlen")
ok(isTRUE(g$passed) && nzchar(g$time), "the guard passes for the right rule")
ok("kn_l2d_rate_mismatch" %in% err_class(kn_l2d_rate_guard(fit, "wuni", recorded = "wuni")), "another rule active: stop, class kn_l2d_rate_mismatch")
ok("kn_l2d_rate_mismatch" %in% err_class(kn_l2d_rate_guard(fit, "wlen", recorded = "wuni")), "the rule of the record differs: stop, class kn_l2d_rate_mismatch")
f_noattr <- fit; f_noattr$data$beta <- 5e-5
ok("kn_l2d_rate_mismatch" %in% err_class(kn_l2d_rate_guard(f_noattr, "wlen")), "a fit without the attribute: stop")
f_in <- fit; f_in$input <- list(beta = structure(5e-5, kn_rate_w = w_tab$wuni))
ok("kn_l2d_rate_mismatch" %in% err_class(kn_l2d_rate_guard(f_in, "wlen")), "fit$input with other weights: stop")
f_in2 <- fit; f_in2$input <- list(beta = fit$data$beta)
ok(isTRUE(kn_l2d_rate_guard(f_in2, "wlen")$passed), "fit$input with the same weights: passes")
# the unpatched library: the guard stops (the test waives the folder rule, not the marker)
code_guard <- sprintf(paste0('.libPaths(c("%s", .libPaths())); Sys.setenv(KN_STUDY = "%s", KN_L2D_TEST = "1"); suppressPackageStartupMessages(library(digest))\n',
  'source(file.path("%s", "R", "kn_run2_lib.R")); source(file.path("%s", "R", "kn_l2d_rate_plugins_Ver2.R"))\n',
  'r <- readRDS("%s")$wlen; cl <- tryCatch({ kn_l2d_rate_guard(r$fit, "wlen"); "passed" }, error = function(e) class(e))\n',
  'cat(paste(cl, collapse = ","), "\\n"); cat(utils::packageDescription("karst")$Version, dirname(system.file(package = "karst")), "\\n")'),
  lib_base, study, study, study, f_w)
o <- child(code_guard, lib_base)
ok(length(o) >= 1L && grepl("kn_l2d_rate_mismatch", o[1L]), "in a session with the unpatched library the guard stops, class kn_l2d_rate_mismatch")
# B4: two rules, two kernel hashes; one rule, one hash
k_ones <- kn_l2d_rate_kernel_sha256(fit)
f_pat5 <- file.path(scratch, "s5_patched.rds")
if (file.exists(f_pat5)) {
  p5 <- readRDS(f_pat5)
  ok(!identical(kn_l2d_rate_kernel_sha256(p5$ones$fit), kn_l2d_rate_kernel_sha256(p5$wlen$fit)) && identical(kn_l2d_rate_kernel_sha256(p5$ones$fit), kn_l2d_rate_kernel_sha256(p5$ones$fit)),
     "kernel_sha256: different under wuni and wlen on one data set, repeatable")
}
}

if (7L %in% sections) {
cat("== 7. the plug-in (C1 to C4; note 4.2 and 4.3) ==\n")
mk_row <- function(rule, true = "wlen", ds = "toy__G-w0p8__S1__lit2__wlen__T2") {
  data.frame(task = 1L, row_id = paste0(ds, "__fit__karst__", rule, "__default"), kind = "fit", method = "karst", arm = rule, variant = "default", rate_id = "lit2",
             beta_own = 0.00049, beta_fit = 0.00049, beta_forecast = NA_real_, n_tp = 2L, fit_rule_id = rule, true_rule_id = true,
             seed_key = paste0("fit|", ds, "|karst|default"), stringsAsFactors = FALSE)
}
mk_input <- function(row, beta = row$beta_fit, key = row$seed_key) {
  tr <- list(counts = cnt); colnames(tr$counts) <- c("0", "26")
  list(row = row, train = tr, beta = beta, seed = kn_run2_seed(key), seed_key = key)
}
res <- list()
for (rule in c("wuni", "wlen")) {
  t0 <- proc.time()[["elapsed"]]
  res[[rule]] <- tryCatch(kn_l2d_rate_run(mk_input(mk_row(rule)), list(tmp = tempdir())), error = function(e) e)
  cat(sprintf("  plug-in run %s: %.1f s\n", rule, proc.time()[["elapsed"]] - t0))
}
ok(!inherits(res$wuni, "error") && !inherits(res$wlen, "error"), if (inherits(res$wlen, "error")) paste("both runs completed:", conditionMessage(res$wlen)) else "both runs (wuni, wlen) completed")
if (!inherits(res$wuni, "error") && !inherits(res$wlen, "error")) {
  a <- res$wuni; b <- res$wlen
  ok(identical(kn_run2_plugin("fit", "karst")$variants, "default") && isTRUE(kn_run2_plugin("fit", "karst")$keep_state), "the registered fit|karst is the M1 plug-in: variant default, state kept")
  ok(identical(a$status, "ok") && !is.null(a$map) && all(c("k", "mean", "in_domain") %in% names(a$map)) && is.character(a$domain), "the result has a map (k, mean, in_domain) and a domain")
  ok(is.finite(a$convergence) && a$convergence == 0L && b$convergence == 0L, "both fits converged")
  ok(is.null(err_class(kn_run2_check_fit_result(a, "karst", "default"))) || length(err_class(kn_run2_check_fit_result(a, "karst", "default"))) == 0L, "the runner's own check of a fit result accepts the plug-in's result")
  ra <- a$extra$l2d_rate; rb <- b$extra$l2d_rate
  ok(identical(rb$w, w_tab$wlen) && identical(ra$w, w_tab$wuni) && identical(rb$beta_chr, 0.00049 * w_tab$wlen), "the record holds the weights as used and the 22 rates from kn_l2d_beta_chr")
  ok(identical(rb$weights_sha256, KL2DR$tables$weights_sha256) && identical(rb$lengths_sha256, KL2DR$tables$lengths_sha256) && !is.null(rb$patch_sha256) && !is.null(rb$build_sha256), "both table hashes, the patch hash and the build hash are recorded")
  ok(identical(rb$rule_id, "wlen") && identical(rb$r, as.numeric(KL2DR$tables$rules$r[KL2DR$tables$rules$rule_id == "wlen"])) && is.na(rb$w_given), "rule_id, rule, r, w_given (NA)")
  ok(isTRUE(rb$guard$passed) && nzchar(rb$guard$time) && identical(rb$arm_rate, "own") && identical(rb$rate_rule_own, "wlen") && identical(ra$rate_rule_fit, "wuni"), "the guard passed and its time are recorded; arm_rate own; rate_rule_own, rate_rule_fit")
  ok(!identical(ra$kernel_sha256, rb$kernel_sha256) && nchar(ra$kernel_sha256) == 64L, "kernel_sha256 differs between the two rules (B4)")
  ok(identical(ra$kernel_sha256, kn_l2d_rate_kernel_sha256(a$state$fit)), "kernel_sha256 is the hash of the fit's own kernel vectors")
  ok(identical(a$extra$fit_seed, b$extra$fit_seed) && identical(a$extra$as_alfak_seed, b$extra$as_alfak_seed), "the fit seed and the as_alfak sub-seed are the same under every rule (common random numbers)")
  ok(identical(attr(b$state$fit$data$beta, "kn_rate_w"), w_tab$wlen) && identical(attr(a$state$fit$data$beta, "kn_rate_w"), rep(1, 22)), "every M1 fit carries the attribute, also under wuni (B3)")
  ok(identical(a$extra$l2d_m1$majors, b$extra$l2d_m1$majors) && identical(a$domain, b$domain), "the same majors and domain under both rules (C5 holds on this data set)")
  ro <- b$extra$l2d_m1
  ok(identical(names(ro$scales), c("dosage", "curvature", "interaction", "residual")) && identical(unname(ro$scale_fitted), c(TRUE, TRUE, FALSE, TRUE)), "the four scales, three of them fitted")
  ok(nrow(ro$coefficients) == 46L && identical(ro$coefficients$group, c(0L, rep(1L, 22L), rep(2L, 22L), 4L)) && identical(ro$coefficients$name[c(1, 2, 24, 46)], c("intercept", "dosage_c1", "curvature_c1", "shell")),
     "46 named trend coefficients with column groups 0, 1, 2, 4")
  st <- ro$steps
  ok(nrow(st) == length(ro$majors) * 22L * 2L && all(st$neighbour_cn >= 1L & st$neighbour_cn <= 8L), sprintf("step table: %d rows = majors x 22 chromosomes x 2 directions (copy numbers 1 to 8)", nrow(st)))
  ok(identical(st$in_domain, st$neighbour %in% b$state$fit$summary$karyotype) && all(is.na(st$residual_neighbour[!st$in_domain])) && all(is.finite(st$residual_neighbour[st$in_domain])), "in_domain and residual agree (residual only for a neighbour in the domain)")
  pr <- stats::predict(b$state$fit, unique(c(st$neighbour, st$major)))
  ok(all(abs(st$relative_fitness_neighbour - pr$relative_fitness[match(st$neighbour, pr$karyotype)]) == 0) && all(abs(st$relative_fitness_major - pr$relative_fitness[match(st$major, pr$karyotype)]) == 0), "relative fitness of neighbour and major come from predict")
  # residual by hand for one in-domain neighbour
  i <- which(st$in_domain)[1L]; s <- b$state$fit$summary; tr <- b$state$fit$trend
  des <- ns$sparse_joint_design(ns$parse_karyotypes(st$neighbour[i]), tr$centre, tr$major, tr$shell_power)$design
  ok(abs(st$residual_neighbour[i] - (s$log_birth_mean[match(st$neighbour[i], s$karyotype)] - sum(des * tr$coefficients))) < 1e-12, "the residual is the fitted log birth rate minus the trend at that state")
  pf <- kn_run2_plugin("fit", "karst")$predict
  p1 <- pf(b$state, rownames(cnt)[1:3])
  ok(is.data.frame(p1) && nrow(p1) == 3L && all(c("karyotype", "fitness", "sd", "in_domain") %in% names(p1)), "predict(state, karyotypes) runs the guard and returns the node table")
  st_bad <- b$state; st_bad$rule_id <- "wuni"
  ok("kn_l2d_rate_mismatch" %in% err_class(pf(st_bad, rownames(cnt)[1:3])), "predict with another rule in the state: the guard stops")
}
}

if (8L %in% sections) {
cat("== 8. the patch's scope and the static guard check ==\n")
pt <- readLines(file.path(study, "R", "kn_l2d_rate.patch"))
files <- sub("^\\+\\+\\+ b/", "", pt[grepl("^\\+\\+\\+ ", pt)])
ok(setequal(files, c("R/forward-closed-form.R", "R/sparse-joint.R")), "the patch touches two files: R/forward-closed-form.R and R/sparse-joint.R")
changed <- function(file) {
  a <- parse(file.path(dev, "base", "R", file), keep.source = FALSE); b <- parse(file.path(dev, "patched", "R", file), keep.source = FALSE)
  key <- function(e) vapply(e, function(x) if (is.call(x) && identical(x[[1L]], as.name("<-"))) as.character(x[[2L]]) else paste(deparse(x), collapse = " "), "")
  ka <- key(a); kb <- key(b)
  list(added = setdiff(kb, ka), removed = setdiff(ka, kb),
       differ = ka[vapply(seq_along(ka), function(i) { j <- match(ka[i], kb); !is.na(j) && !identical(deparse(a[[i]]), deparse(b[[j]])) }, NA)])
}
c1 <- changed("forward-closed-form.R"); c2 <- changed("sparse-joint.R")
ok(identical(c1$differ, "sparse_division_kernel") && identical(c1$added, "kn_l2d_rate_patch") && !length(c1$removed), "forward-closed-form.R: one function body changed, one marker object added")
ok(identical(c2$differ, "sparse_joint_self_probability") && !length(c2$added) && !length(c2$removed), "sparse-joint.R: one function body changed, nothing else")
ok(identical(ns$kn_l2d_rate_patch, "D2d_RATE_M1_r2 rate1"), "the marker kn_l2d_rate_patch is in the namespace")
# the patch applies to a clean copy of the package at db9893c1 and gives the patched tree
tmp <- file.path(scratch, "apply_check"); unlink(tmp, recursive = TRUE); dir.create(tmp)
file.copy(file.path(dev, "base", c("R")), tmp, recursive = TRUE)
r <- system2("patch", c("-p1", "-d", shQuote(tmp), "-i", shQuote(file.path(study, "R", "kn_l2d_rate.patch"))), stdout = TRUE, stderr = TRUE)
ok(all(tools::md5sum(file.path(tmp, "R", c("forward-closed-form.R", "sparse-joint.R"))) == tools::md5sum(file.path(dev, "patched", "R", c("forward-closed-form.R", "sparse-joint.R")))), "the patch applies to the package's files and gives the patched files")
chk <- kn_split_guard_static_check(file.path(study, "R", c("kn_l2d_rate_plugins_Ver2.R", "tests/test_kn_l2d_rate_Ver2.R")))
ok(length(chk$unguarded) == 0L && chk$scanned == 2L, sprintf("static guard check on the new R files: %d scanned, %d read populations or data sets, %d unguarded", chk$scanned, chk$readers, length(chk$unguarded)))
}

if (9L %in% sections) {
cat("== 9. the plug-in's refusals ==\n")
mk_row <- function(rule, true = "wlen", ds = "toy__G-w0p8__S1__lit2__wlen__T2") {
  data.frame(row_id = paste0(ds, "__fit__karst__", rule, "__default"), method = "karst", arm = rule, variant = "default", rate_id = "lit2", beta_own = 0.00049, beta_fit = 0.00049,
             n_tp = 2L, fit_rule_id = rule, true_rule_id = true, seed_key = paste0("fit|", ds, "|karst|default"), stringsAsFactors = FALSE)
}
mk_input <- function(row, beta = row$beta_fit, key = row$seed_key, seed = kn_run2_seed(key), cn = cnt) { tr <- list(counts = cn); colnames(tr$counts) <- c("0", "26", "52")[seq_len(ncol(cn))]; list(row = row, train = tr, beta = beta, seed = seed, seed_key = key) }
refused <- function(inp) tryCatch({ kn_l2d_rate_run(inp, list(tmp = tempdir())); "" }, error = function(e) conditionMessage(e))
r <- mk_row("wlen"); r$arm <- "wuni"
ok(grepl("differs from arm", refused(mk_input(r))), "fit_rule_id different from arm: stop")
r <- mk_row("wlen"); r$fit_rule_id <- "wnone"; r$arm <- "wnone"
ok(grepl("not a rule", refused(mk_input(r))), "an unknown rule: stop")
r <- mk_row("wlen"); r$variant <- "L2d-U0"
ok(grepl("variant default", refused(mk_input(r))), "another variant: stop")
r <- mk_row("wlen")
ok(grepl("seed key", refused(mk_input(r, key = "fit|other|karst|default"))), "a seed key that is not the row's: stop")
ok(grepl("seed key", refused(mk_input(r, seed = 1L))), "a seed that is not the key's: stop")
ok(grepl("own mean rate", refused(mk_input(r, beta = 0.001))), "a mean rate that is not the population's own: stop")
r2 <- mk_row("wlen"); r2$beta_own <- 0.001
ok(grepl("own mean rate", refused(mk_input(r2))), "beta_own that is not the population's own: stop")
r3 <- mk_row("wlen"); r3$row_id <- "toy__fit__karst__wuni__default"
ok(grepl("does not end in", refused(mk_input(r3))), "a row id that holds another rule: stop")
ok(grepl("two-time-point", refused(mk_input(mk_row("wlen"), cn = cbind(cnt, t2 = cnt[, 2L])))), "three time points: stop")
}

cat(sprintf("\nkn_l2d_rate tests: %d passed, %d failed\n", n_ok, fails))
if (fails > 0L) quit(status = 1L)
