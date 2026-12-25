# Ver4 (fix round L2D_3.3_fix3; the Ver3 test file is unchanged): the checks file is the Ver3 one (item 2 of the source check) and section 21 tests it.
# Ver3 (fix round L2D_3.3_fix2; design/D2d_PLUGIN_r3.md 6b0fd873..., "(r3, Tao at S-3)"): U13 has the case table of row `none` of r3; tests of the Ver3 selection (n given explicitly, its source written) and scorer. The Ver2 test file is unchanged.
# Ver2 (fix round L2D_3.3_fix after audit log/L2D_3.4b.md; the audited test file R/tests/test_kn_l2d_form.R is unchanged): tests of the Ver2 set and new section 20 (the findings of the audit).
# Tests of step 3.3 of line L2d (stage 3): the study copy of the package with its patch, the plug-in, the checks, the selection, the sizing, the scorer
# and the reading rule (design/D2d_PLUGIN_r2.md, sha256 6f988ffe8bfd6174328e1e2b18452fab30978295c692141301b667d69a6966b5, section 11, tests U1 to U19).
#   KN_L2D_LIB=<library with the patched karst> [KN_L2D_BASE_LIB=<library with the package at db9893c1 as it is>] Rscript R/tests/test_kn_l2d_form_Ver4.R
#   (defaults: results_local/l2d_s3_dev/lib and results_local/l2d_s3_dev/lib_base; KN_L2D_TEST_SECTIONS=1,2,... runs some sections only.)
# SYNTHETIC fixtures only: toy count tables made here, constructed records, made-up truth objects and unit tables with made-up ids. No population, data
# set, fit, forecast or design table of the study is read, and the split guard is not started (nothing here reads one). Scratch under
# results_local/l2d_s3_dev/. One R process at a time; child R processes are run one after the other.
#
# Sections: 1 design columns and groups (U1); 2 U0 identical to the package (U2); 3 U1 and U2 fit end to end (U3); 4 rebuild in a fresh process (U4, U17);
# 5 prediction outside the domain (U5); 6 as_alfak (U6); 7 the five refusals (U7); 8 U1 = U2 on the first shell (U8); 9 seed route and the task tables (U9);
# 10 the plug-in against E2's (U10); 11 trend_start and the four starts (U11); 12 the scorer (U12); 13 the reading rule (U13); 14 selection (U14);
# 15 gradient and structure checks (U15); 16 errors in the post-fit work (U16); 17 the readers of the checks and the scorer against stage 1; 18 generator of a mode variant (U18); 19 sizing (U19).
args <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args[grep("^--file=", args)])))
study <- normalizePath(file.path(here, "..", ".."))
dev <- file.path(study, "results_local", "l2d_s3_dev")
lib <- Sys.getenv("KN_L2D_LIB", file.path(dev, "lib")); lib_base <- Sys.getenv("KN_L2D_BASE_LIB", file.path(dev, "lib_base"))
if (!dir.exists(file.path(lib, "karst"))) stop("no patched karst library at ", lib, call. = FALSE)
.libPaths(c(lib, .libPaths()))
Sys.setenv(KN_STUDY = study, KN_L2D_TEST = "1")
suppressPackageStartupMessages({ library(digest); requireNamespace("karst"); requireNamespace("TMB") })
for (f in c("kn_run2_lib.R", "kn_measures.R", "kn_d4_score_lib.R", "kn_d4_table_lib.R", "kn_d4b_score_lib.R", "kn_l1e_lib_Ver3.R", "kn_l2d_lib_Ver3.R",
            "kn_l2d_form_plugins_Ver2.R", "kn_l2d_pilot_select_Ver3.R", "kn_l2d_pilot_size.R", "kn_l2d_pilot_score_Ver3.R")) source(file.path(study, "R", f))
source(file.path(study, "R", "kn_l2d_form_checks_Ver3.R"))      # the Ver3 checks on top of the plug-in's Ver2 ones (same names)
ns <- asNamespace("karst")
scratch <- file.path(dev, "test_scratch"); dir.create(scratch, recursive = TRUE, showWarnings = FALSE)
sections <- as.integer(strsplit(Sys.getenv("KN_L2D_TEST_SECTIONS", "1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21"), ",", fixed = TRUE)[[1L]])
fails <- 0L; n_ok <- 0L
ok <- function(cond, msg) { p <- isTRUE(cond); cat(if (p) "PASS " else "FAIL ", msg, "\n", sep = ""); if (p) n_ok <<- n_ok + 1L else fails <<- fails + 1L }
err_msg <- function(expr) tryCatch({ expr; "" }, error = function(e) conditionMessage(e))
quiet <- function(expr) suppressWarnings(expr)
nos <- function(f) { f$diagnostics$seconds <- NULL; f }

# ---- fixtures -----------------------------------------------------------------------------------------------------------------------------------------
lab <- function(m) paste(m, collapse = ".")
# A toy count table: p = 4 chromosomes, three majors and their one-step neighbours (copy number >= 1), counts of the neighbours made up.
toy_counts <- function(seed = 1L, p = 4L) {
  set.seed(seed)
  base <- rbind(rep(2, p), c(3, rep(2, p - 1L)), c(2, 3, rep(2, p - 2L)))
  nb <- list()
  for (i in seq_len(nrow(base))) for (cc in seq_len(p)) for (d in c(-1, 1)) { x <- base[i, ]; x[cc] <- x[cc] + d; nb[[length(nb) + 1L]] <- x }
  nb <- do.call(rbind, nb); nb <- nb[!duplicated(apply(nb, 1L, lab)), , drop = FALSE]
  nb <- nb[!(apply(nb, 1L, lab) %in% apply(base, 1L, lab)), , drop = FALSE]
  m <- cbind(t0 = c(2500, 1500, 1000, stats::rpois(nrow(nb), 3)), t1 = c(2000, 2200, 1200, stats::rpois(nrow(nb), 4)))
  rownames(m) <- c(apply(base, 1L, lab), apply(nb, 1L, lab)); m
}
cnt <- toy_counts()
fitf <- function(form = "U0", counts = cnt, ...) quiet(karst::fit_sparse_joint(counts, dt = 10, beta = 5e-5, history = 10, trend_form = form, ...))
f_u0 <- fitf("U0"); f_u1 <- fitf("U1"); f_u2 <- fitf("U2")
cat(sprintf("karst %s from %s, KnL2dBuild %s\n", utils::packageVersion("karst"), dirname(system.file(package = "karst")), utils::packageDescription("karst")$KnL2dBuild))
rscript <- file.path(R.home("bin"), "Rscript")
# A child R process: the code is written to a file and run with the study library first; the output lines are returned.
child <- function(code, libs = lib) {
  f <- tempfile("child_", tmpdir = scratch, fileext = ".R"); writeLines(code, f)
  out <- suppressWarnings(system2(rscript, c("--vanilla", shQuote(f)), stdout = TRUE, stderr = TRUE, env = c(paste0("R_LIBS=", libs), paste0("KN_STUDY=", study), "KN_L2D_TEST=1")))
  unlink(f); out
}

if (1L %in% sections) {
cat("== 1. design columns and groups (U1) ==\n")
K <- rbind(c(2, 2, 2), c(3, 2, 2), c(1, 2, 2), c(2, 2, 4))
centre <- c(2.25, 2, 2.5); major <- rbind(c(2, 2, 2), c(2, 2, 4)); sp <- 0.85
dx <- K - matrix(centre, 4L, 3L, byrow = TRUE)
shell <- c(0, 1, 1, 0)^sp
by_hand <- cbind(1, dx[, 1], dx[, 2], dx[, 3], dx[, 1]^2, dx[, 2]^2, dx[, 3]^2, shell)
d0 <- ns$sparse_joint_design(K, centre, major, sp)
ok(identical(dim(d0$design), c(4L, 8L)) && max(abs(d0$design - by_hand)) < 1e-15 && identical(d0$group, c(0L, 1L, 1L, 1L, 2L, 2L, 2L, 4L)), "U0: intercept, dx, dx^2, shell; groups 0, 1 x3, 2 x3, 4")
d0b <- ns$sparse_joint_design(K, centre, major, sp, "U0", NULL)
ok(identical(d0, d0b), "U0 with the argument given equals U0 without it")
d1 <- ns$sparse_joint_design(K, centre, major, sp, "U1")
ok(max(abs(d1$design - by_hand)) < 1e-15 && identical(d1$group, c(0L, rep(1L, 6L), 4L)), "U1: the same columns; groups 0, 1 x6, 4")
r <- c(2L, 2L, 2L)
up <- cbind(c(0, 1, 0, 0), 0, c(0, 0, 0, 2)); down <- cbind(c(0, 0, 1, 0), 0, 0)
by_hand2 <- cbind(1, up, down, shell)
d2 <- ns$sparse_joint_design(K, centre, major, sp, "U2", r)
ok(max(abs(d2$design - by_hand2)) < 1e-15 && identical(d2$group, c(0L, rep(1L, 6L), 4L)) && ncol(d2$design) == 8L, "U2: intercept, copies above r, copies below r, shell; groups 0, 1 x6, 4")
ok(grepl("integer vector", err_msg(ns$sparse_joint_design(K, centre, major, sp, "U2", c(2L, 2L)))) && grepl("trend_form", err_msg(ns$sparse_joint_design(K, centre, major, sp, "U3"))),
   "U2 without a reference of length p stops; an unknown form stops")
}

if (2L %in% sections) {
cat("== 2. U0 is the package (U2) ==\n")
a <- nos(fitf("U0")); b <- nos(quiet(karst::fit_sparse_joint(cnt, dt = 10, beta = 5e-5, history = 10)))
ok(identical(a, b), "a fit with trend_form = \"U0\" and a fit without the argument are identical apart from diagnostics$seconds")
ok(!any(c("trend_form", "trend_start", "trend_form_reference") %in% names(b$settings)) && !any(c("form", "form_reference") %in% names(b$trend)), "the U0 fit's settings and trend hold no new name")
p <- ns$sparse_joint_problem(b$data, b$settings)
ok(identical(p$free_scale, c(TRUE, TRUE, FALSE, TRUE)) && identical(p$tmb_data$log_scale_prior_mean, rep(log(0.01), 4L)) && identical(as.integer(p$design$group), c(0L, rep(1L, 4L), rep(2L, 4L), 4L)),
   "U0: free scales, prior means and groups are the package's expressions")
if (dir.exists(file.path(lib_base, "karst"))) {
  code <- c("suppressPackageStartupMessages(requireNamespace('karst'))", sprintf("cnt <- unserialize(readBin('%s', 'raw', 1e7))", file.path(scratch, "cnt.bin")),
            "f <- suppressWarnings(karst::fit_sparse_joint(cnt, dt = 10, beta = 5e-5, history = 10)); f$diagnostics$seconds <- NULL",
            "cat('SHA', digest::digest(f, algo = 'sha256'), '\\n')")
  writeBin(serialize(cnt, NULL), file.path(scratch, "cnt.bin"))
  out <- child(code, lib_base); sha_base <- trimws(sub("^SHA ", "", grep("^SHA ", out, value = TRUE)))
  sha_here <- digest::digest(b, algo = "sha256")
  ok(length(sha_base) == 1L && identical(sha_base, sha_here), "a fit of the study copy equals, bit for bit, a fit of the package at db9893c1 (the library without the patch)")
} else cat("SKIP the comparison with the package's own library (no", lib_base, ")\n")
}

if (3L %in% sections) {
cat("== 3. U1 and U2 end to end (U3) ==\n")
for (form in c("U1", "U2")) {
  f <- if (form == "U1") f_u1 else f_u2
  ok(identical(f$settings$trend_form, form) && identical(f$trend$form, form), sprintf("%s: the form is in the settings and in the trend", form))
  dom_total <- rowSums(as.matrix(f$summary[grep("^count_", names(f$summary))]))
  r <- ns$sparse_joint_problem(f$data, f$settings)$domain$karyotypes[which.max(dom_total), ]
  if (form == "U2") ok(identical(as.integer(unname(r)), f$trend$form_reference) && identical(f$settings$trend_form_reference, f$trend$form_reference) && identical(f$trend$form_reference, c(2L, 2L, 2L, 2L)),
                       "U2: the reference is the dominant state of the domain (2.2.2.2), in the settings and the trend") else
    ok(is.null(f$trend$form_reference) && is.null(f$settings$trend_form_reference), "U1: no reference")
  ok(isTRUE(all.equal(exp(f$posterior$log_scale[2L]), 0.01)) && identical(ns$sparse_joint_problem(f$data, f$settings)$free_scale, c(TRUE, FALSE, FALSE, TRUE)), sprintf("%s: slot 2 equals 0.01 and is not free", form))
  ok(f$diagnostics$convergence == 0L && isTRUE(f$diagnostics$finite_uncertainty), sprintf("%s: the fit converged with finite uncertainty", form))
  problem <- ns$sparse_joint_problem(f$data, f$settings); domain <- problem$domain
  objective <- TMB::MakeADFun(problem$tmb_data, problem$parameters, map = problem$map, random = problem$random, DLL = "karst", silent = TRUE, inner.control = f$settings$inner_control)
  nm <- names(objective$env$par)[objective$env$random]
  labels <- ns$sparse_joint_latent_labels(nm, states = data.frame(karyotype = domain$labels, cells = apply(domain$y, 1L, paste, collapse = " -> "), major = seq_len(length(domain$labels)) <= domain$n_major, stringsAsFactors = FALSE),
                                          state_index = ns$sparse_joint_latent_states(problem, nm))
  ok(nrow(labels) == length(nm), sprintf("%s: every latent label has the length of the latent vector (Q7)", form))
}
ok(isTRUE(all.equal(exp(f_u2$posterior$log_scale[1L]) / exp(f_u1$posterior$log_scale[1L]), 1, tolerance = 5)), "U1 and U2 fitted their own trend scales (information only)")
}

# ---- a child process for the rebuild (sections 4 and 17) --------------------------------------------------------------------------------------------------
rebuild_child <- function(fit, l2d, map, form, strip_form = FALSE) {
  writeBin(serialize(list(fit = fit, l2d = l2d, map = map, form = form), NULL), file.path(scratch, "rb_in.bin"))
  code <- c("suppressPackageStartupMessages({library(digest); requireNamespace('karst'); requireNamespace('TMB')})",
            sprintf("source(file.path('%s', 'R', 'kn_l2d_form_checks_Ver3.R'))", study),
            sprintf("x <- unserialize(readBin('%s', 'raw', 1e8))", file.path(scratch, "rb_in.bin")),
            if (strip_form) "x$fit$settings$trend_form <- NULL; x$fit$settings$trend_form_reference <- NULL",
            "r <- kn_l2d_rebuild_check(x$fit, x$l2d, x$map, x$form)",
            "cat('PASS', paste(r$pass, collapse = ','), '\\n'); cat('DIFF', paste(signif(r$abs_diff, 3), collapse = ','), '\\n')")
  out <- child(code)
  pass <- sub("^PASS ", "", grep("^PASS ", out, value = TRUE)); if (!length(pass)) { cat(utils::head(out, 8L), sep = "\n"); return(NA) }
  as.logical(strsplit(trimws(pass), ",")[[1L]])
}
plug_input <- function(variant, purpose = "L2d-s3-check", ds = "ds_toy_1", counts = cnt, arm = "oracle") {
  cn <- counts; colnames(cn) <- c("0", "11")
  key0 <- sprintf("fit|%s|karst|default", ds)
  list(row = list(dataset_id = ds, variant = variant, purpose = purpose, arm = arm, row_id = paste0(ds, "__fit__karst__", arm, "__", variant)),
       train = list(counts = cn), beta = 5e-5, seed = kn_run2_seed(key0), seed_key = key0)
}
plug <- kn_run2_plugin("fit", "karst")
run_plug <- function(variant, ...) plug$run(plug_input(variant, ...), list(tmp = tempdir()))

if (4L %in% sections) {
cat("== 4. rebuild in a fresh R process (U4, U17) ==\n")
for (form in c("U0", "U1", "U2")) {
  res <- run_plug(paste0("L2d-", form))
  pass <- rebuild_child(res$state$fit, res$extra$l2d, res$map, form)
  ok(length(pass) == 4L && all(pass %in% TRUE), sprintf("%s: the rebuild check passes in a fresh R process (items 1 to 4)", form))
  if (form != "U0") {
    pass2 <- rebuild_child(res$state$fit, res$extra$l2d, res$map, form, strip_form = TRUE)
    ok(length(pass2) == 4L && !(pass2[1L] %in% TRUE) && !(pass2[2L] %in% TRUE) && !(pass2[3L] %in% TRUE), sprintf("%s: with the form removed from the settings the rebuild check fails at items 1, 2 and 3", form))
  }
}
}

if (5L %in% sections) {
cat("== 5. prediction outside the domain (U5) ==\n")
labs <- c("1.1.1.1", "4.4.4.4", "2.2.2.5", "3.3.1.2")
for (form in c("U1", "U2")) {
  f <- if (form == "U1") f_u1 else f_u2
  pr <- predict(f, labs)
  cn <- karst:::parse_karyotypes(labs); tr <- f$trend
  Hm <- kn_l2d_ref_design(cn, tr$centre, tr$major, tr$shell_power, form, tr$form_reference)
  lb <- as.numeric(Hm %*% tr$coefficients); lbsd <- sqrt(rowSums((Hm %*% tr$covariance) * Hm) + tr$scales[["residual"]]^2)
  self <- 2 * ns$sparse_joint_self_probability(cn, f$data$beta) - 1
  ok(max(abs(pr$fitness_mean - self * exp(lb)) / pmax(1, abs(pr$fitness_mean))) < 1e-12 && max(abs(pr$fitness_sd - self * exp(lb) * lbsd) / pmax(1e-3, abs(pr$fitness_sd))) < 1e-12,
     sprintf("%s: predict() outside the domain equals a direct computation from the reference, the coefficients and the covariance (1e-12)", form))
}
}

if (6L %in% sections) {
cat("== 6. as_alfak under U1 and U2 (U6) ==\n")
labs <- c("1.1.1.1", "4.4.4.4", "2.2.2.5", "3.3.1.2", "1.2.3.4", "1.1.2.2")
for (form in c("U1", "U2")) {
  f <- if (form == "U1") f_u1 else f_u2
  ok(!any(predict(f, labs)$in_domain), sprintf("%s: the six karyotypes of the draws test lie outside the domain", form))
  out <- karst::as_alfak(f, minobs = 10, nboot = 20, n0 = NULL, nb = NULL, correct_efflux = TRUE, xval = FALSE, seed = 11L)
  pred <- predict(f, as.character(out$landscape$k))
  outside <- !pred$in_domain
  divisor <- 2 * ns$sparse_joint_self_probability(karst:::parse_karyotypes(as.character(out$landscape$k)), f$data$beta) - 1
  expect <- (pred$relative_fitness + f$trend$reference$fitness) / divisor
  ok(any(outside) && max(abs(out$landscape$mean[outside] - expect[outside])) < 1e-10, sprintf("%s: the landscape at karyotypes outside the domain equals (prediction + level) / divisor (1e-10)", form))
  # the draws at karyotypes outside the domain, recomputed with a hand-built design at the same random state
  solver <- ns$sparse_joint_rebuild(f)$solver
  pr <- predict(f, labs); k <- 10L
  set.seed(5L); res <- ns$sparse_joint_relative_draws(f, solver, labs, pr, k)
  set.seed(5L); latent <- solver$draw(k)
  Hm <- kn_l2d_ref_design(karst:::parse_karyotypes(labs), f$trend$centre, f$trend$major, f$trend$shell_power, form, f$trend$form_reference)
  coef_index <- which(solver$names == "coef"); g_index <- which(solver$names == "g")
  lb <- Hm %*% latent[coef_index, , drop = FALSE] + f$trend$scales[["residual"]] * matrix(stats::rnorm(length(labs) * k), length(labs), k)
  fit_m <- pr$fitness_mean * lb
  major <- seq_len(f$diagnostics$n_major); w <- rowSums(as.matrix(f$summary[grep("^count_t[0-9]+$", names(f$summary))]))[major]; w <- w / sum(w)
  refv <- colSums(w * f$summary$fitness_mean[major] * latent[g_index[major], , drop = FALSE])
  rel <- sweep(fit_m, 2L, refv, "-"); extra <- sqrt(pmax(pr$relative_sd^2 - pr$relative_sd_model^2, 0))
  rel <- rel + extra * matrix(stats::rnorm(length(labs) * k), length(labs), k)
  ok(max(abs(res$relative - rel)) < 1e-10, sprintf("%s: the draws outside the domain equal a recomputation with a hand-built design at the same random state", form))
}
}

if (7L %in% sections) {
cat("== 7. the five refusals ==\n")
cnt3 <- cbind(cnt, t2 = cnt[, 2L] + 1)
ok(grepl("two time points only", err_msg(quiet(karst::fit_sparse_joint(cnt3, times = c(0, 10, 20), beta = 5e-5, history = 10, trend_form = "U1")))), "1: a form other than U0 with more than two time points stops")
op <- options(karst.sparse_joint_template = "series")
ok(grepl("two-time-point template only", err_msg(ns$sparse_joint_problem(f_u1$data, c(f_u1$settings, list(template = "series"))))), "1: the series template forced for two time points stops under U1")
options(op)
ok(grepl("xval = TRUE", err_msg(karst::as_alfak(f_u1, nboot = 20))) && grepl("xval = TRUE", err_msg(karst::as_alfak(f_u2, nboot = 20))), "2: as_alfak() with its default xval = TRUE stops under U1 and U2")
ok(grepl("Held-out folds", err_msg(ns$sparse_joint_alfak_xval(f_u1, "2.2.2.2", c(a = 1), 0, 1))), "2: the cross-validation function stops by itself under U1 (second guard)")
ok(grepl("replaced `design`", err_msg(ns$sparse_joint_rebuild(f_u2, design = ns$sparse_joint_problem(f_u2$data, f_u2$settings)$design$design))), "3: a replaced design in sparse_joint_rebuild() stops under U2")
ok(err_msg(ns$sparse_joint_rebuild(f_u0)) == "", "3: the same rebuild of a U0 fit is fine")
ok(grepl("should be one of|trend_form", err_msg(fitf("U3"))), "4: an unknown form stops")
bad <- f_u2$settings; bad$trend_form_reference <- c(2L, 2L, 2L)
ok(grepl("stored reference", err_msg(ns$sparse_joint_problem(f_u2$data, bad))), "4: a stored reference of the wrong length (not the dominant state) stops")
bad <- f_u2$settings; bad$trend_form_reference <- c(3L, 2L, 2L, 2L)
ok(grepl("stored reference", err_msg(ns$sparse_joint_problem(f_u2$data, bad))), "4: a stored reference that differs from the recomputed one stops")
bad_fit <- f_u2; bad_fit$trend$form_reference <- c(3L, 2L, 2L, 2L)
ok(grepl("reference karyotype stored", err_msg(ns$sparse_joint_rebuild(bad_fit))), "4: a rebuild whose problem has another reference than the fit's stops")
ok(grepl("trend_start", err_msg(fitf("U1", trend_start = list(coef = rep(0.01, 5), log_scale_shift = c(0, 0, 0, 0))))), "5: trend_start with coefficients of the wrong length stops")
ok(grepl("not free", err_msg(fitf("U1", trend_start = list(coef = rep(0.01, 8), log_scale_shift = c(0, 1, 0, 0))))) && grepl("not free", err_msg(fitf("U0", trend_start = list(coef = rep(0.01, 8), log_scale_shift = c(0, 0, 1, 0))))),
   "5: a shift at a scale that is not free stops (slot 2 under U1, slot 3 under U0)")
ok(grepl("trend_start", err_msg(fitf("U1", trend_start = list(coef = rep(0.01, 8))))), "5: trend_start without log_scale_shift stops")
}

if (8L %in% sections) {
cat("== 8. U1 = U2 on the first shell of one major at the centre (U8) ==\n")
p8 <- 3L; lab8 <- function(m) paste(m, collapse = ".")
K8 <- rep(2, p8); labs8 <- lab8(K8); y0 <- 5000; y1 <- 4000
for (cc in seq_len(p8)) { g <- K8; g[cc] <- 3; l <- K8; l[cc] <- 1; labs8 <- c(labs8, lab8(g), lab8(l)); y0 <- c(y0, 3, 1); y1 <- c(y1, 1, 3) }
m8 <- cbind(t0 = y0, t1 = y1); rownames(m8) <- labs8
tot8 <- rowSums(m8); share8 <- pmax(m8[, 1L] / sum(m8[, 1L]), m8[, 2L] / sum(m8[, 2L]))
ok(sum(share8 >= 0.01) == 1L && all(tot8[-1L] >= 3) && all(share8[-1L] < 0.01), "U8 precondition: one major; the neighbours are each below 1% at both time points")
gain <- seq(2L, 2L * p8, 2L); loss <- gain + 1L
ok(all(tot8[gain] == tot8[loss]) && !any(m8[gain, 1L] == m8[loss, 1L]), "U8 precondition: for each chromosome the gain and the loss neighbour have the same total count and different time courses")
for (h in c(10, 3000)) {
  f1 <- quiet(karst::fit_sparse_joint(m8, dt = 10, beta = 5e-5, history = h, trend_form = "U1")); f2 <- quiet(karst::fit_sparse_joint(m8, dt = 10, beta = 5e-5, history = h, trend_form = "U2"))
  ok(identical(f1$trend$centre, rep(2, p8)), sprintf("U8 precondition (history %g): the centre is the major exactly (integer arithmetic), so x = 0", h))
  J1 <- f1$diagnostics$posterior_objective; J2 <- f2$diagnostics$posterior_objective
  ok(abs(J1 - J2) <= 1e-6, sprintf("U8 (history %g): |J(U1) - J(U2)| = %.2g <= 1e-6", h, abs(J1 - J2)))
  ok(max(abs(f1$summary$relative_fitness - f2$summary$relative_fitness)) <= 1e-5, sprintf("U8 (history %g): in-domain relative fitness equal to 1e-5", h))
  s1 <- exp(f1$posterior$log_scale); s2 <- exp(f2$posterior$log_scale)
  ok(abs(s2[1L] / s1[1L] / sqrt(2) - 1) <= 1e-3 && abs(s2[4L] / s1[4L] - 1) <= 1e-3, sprintf("U8 (history %g): the scale of U2 is sqrt(2) times U1's (1e-3 relative); the residual scales are equal", h))
  ok(all(c(s1[c(1L, 4L)], s2[c(1L, 4L)]) > 2e-4 & c(s1[c(1L, 4L)], s2[c(1L, 4L)]) < 0.25), sprintf("U8 (history %g): the fitted trend and residual scales lie at least a factor 2 inside the optimiser's bounds (1e-4 and 0.5)", h))
}
}

if (9L %in% sections) {
cat("== 9. seed route and the task tables (U9) ==\n")
for (v in KL2DF$variants) {
  r <- tryCatch(run_plug(v, purpose = "L2d-s3-modes"), error = function(e) e)
  ok(!inherits(r, "error") && identical(r$status, "ok") && identical(r$extra$l2d$variant, v) && identical(r$extra$l2d$form, sub("^L2d-(U[012]).*$", "\\1", v)), sprintf("U9: variant %s runs with key0", v))
}
inp <- plug_input("L2d-U1"); inp$seed_key <- "fit|ds_toy_1|karst|L2d-U1"; inp$seed <- kn_run2_seed(inp$seed_key)
ok(inherits(tryCatch(plug$run(inp, list()), error = function(e) e), "kn_run2_fail"), "U9: a variant key (form in the seed key) stops the plug-in as a defect")
inp <- plug_input("L2d-U1"); inp$seed <- inp$seed + 1L
ok(inherits(tryCatch(plug$run(inp, list()), error = function(e) e), "kn_run2_fail"), "U9: another seed under key0 stops the plug-in as a defect")
ok(inherits(tryCatch(run_plug("L2d-U3"), error = function(e) e), "kn_run2_fail"), "U9: a variant outside the 15 stops")
# the task tables
mk_base <- function(ids, rate_of) {
  ds <- data.frame(dataset_id = ids, population_id = paste0("pop_", ids), base_seed = paste0("b", seq_along(ids)), condition_id = "MD-G0p8-iso-x2", set = "A", rate_id = rate_of, generator = "abm", design_id = "dz",
                   split = "development", cutoff_day = 11, n_tp = 2L, beta_own = unname(KR2$beta_levels[rate_of]), stringsAsFactors = FALSE)
  do.call(rbind, list(kn_run2_rows(ds, "fit", "E2", "karst", "default", "default"), kn_run2_rows(ds, "fit", "E2", "karst", "oracle", "default")))
}
ids <- sprintf("dsx%02d", 1:30); base <- mk_base(ids, rep(c("lit1", "lit2", "lit3"), 10))
fr <- data.frame(dataset_id = ids, base_id = sprintf("b%02d", 1:30), group = "iso", rate_id = rep(c("lit1", "lit2", "lit3"), 10), stringsAsFactors = FALSE)
sel <- data.frame(stratum = c(rep("check", 15), rep("avg_core", 25)), dataset_id = c(ids[1:15], ids[1:25]), arms = c(rep("oracle,default", 15), rep("oracle,default", 25)), stringsAsFactors = FALSE)
tabs <- kn_l2d_task_tables(base, sel)
ok(nrow(tabs$check) == 90L && nrow(tabs$modes) == 180L, "U9: the first array has 90 rows (30 identity + 60) and the mode check 180")
ok(all(tabs$check$seed_key == sprintf("fit|%s|karst|default", tabs$check$dataset_id)) && all(tabs$modes$seed_key == sprintf("fit|%s|karst|default", tabs$modes$dataset_id)) && all(tabs$pilot$seed_key == sprintf("fit|%s|karst|default", tabs$pilot$dataset_id)), "U9: the L2d task tables hold key0 in every row")
ok(!any(tabs$pilot$row_id %in% tabs$check$row_id) && all(tabs$pilot$variant %in% c("L2d-U1", "L2d-U2")) && nrow(tabs$pilot) == 2L * 2L * 25L - 60L, "U9: the pilot table leaves out the 60 rows of the first array")
ok(all(tabs$check$purpose == "L2d-s3-check") && all(tabs$modes$purpose == "L2d-s3-modes") && all(tabs$pilot$purpose == "L2d-s3-pilot") && all(tabs$modes$arm == "oracle"), "U9: purposes; modes in the oracle arm only")
ok(all(startsWith(tabs$check$row_id, paste0(tabs$check$dataset_id, "__fit__karst__"))) && all(tabs$check$variant %in% KL2DF$variants), "U9: fit ids <data set>__fit__karst__<arm>__<variant>; every variant is one of the plug-in's")
}

if (9L %in% sections) {
cat("== 9b. the gate for pilot rows (T7) ==\n")
gate <- file.path(scratch, "gate_test.txt"); bsha <- kn_l2d_build_sha256()
Sys.setenv(KN_L2D_TEST_GATE = gate)
if (file.exists(gate)) unlink(gate)
ok(inherits(tryCatch(run_plug("L2d-U1", purpose = "L2d-s3-pilot"), error = function(e) e), "kn_run2_fail"), "T7: a pilot row stops when the gate file is missing")
writeLines(c("PASS", "build_sha256=0000"), gate)
ok(inherits(tryCatch(run_plug("L2d-U1", purpose = "L2d-s3-pilot"), error = function(e) e), "kn_run2_fail"), "T7: ... or reads PASS for another build")
writeLines(c("FAIL", paste0("build_sha256=", bsha)), gate)
ok(inherits(tryCatch(run_plug("L2d-U1", purpose = "L2d-s3-pilot"), error = function(e) e), "kn_run2_fail"), "T7: ... or does not read PASS")
writeLines(c("PASS", paste0("build_sha256=", bsha)), gate)
r <- run_plug("L2d-U1", purpose = "L2d-s3-pilot")
ok(identical(r$status, "ok") && identical(r$extra$build_sha256, bsha) && identical(r$extra$patch_sha256, .kn_l2d_patch_sha256) && nchar(bsha) == 64L, "T7: with PASS for the loaded build the pilot row runs; the record carries build_sha256 and patch_sha256")
ok(identical(run_plug("L2d-U1", purpose = "L2d-s3-check")$status, "ok") && identical(run_plug("L2d-U1", purpose = "L2d-s3-modes")$status, "ok"), "T7: check and mode rows need no gate")
Sys.unsetenv("KN_L2D_TEST_GATE")
}

if (10L %in% sections) {
cat("== 10. the plug-in with L2d-U0 against E2's (U10) ==\n")
inp <- plug_input("L2d-U0", purpose = "L2d-s3-modes")
a <- plug$run(inp, list(tmp = tempdir()))
e2p <- list(row = inp$row, train = inp$train, beta = inp$beta, seed = inp$seed, seed_key = inp$seed_key)
b <- kn_e2_run_karst(e2p, list(tmp = tempdir()))
ok(identical(a$map, b$map) && identical(a$domain, b$domain) && identical(a$convergence, b$convergence) && identical(a$status, b$status), "U10: map, domain, convergence and status are E2's, identical()")
labs <- c(as.character(a$map$k)[1:10], "1.1.1.1", "4.4.4.4")
ok(identical(kn_e2_predict_karst(a$state, labs), kn_e2_predict_karst(b$state, labs)), "U10: the prediction is E2's, identical()")
ok(identical(a$extra$rng, b$extra$rng) && identical(a$extra$as_alfak_seed, b$extra$as_alfak_seed) && identical(a$extra$fit_seed, b$extra$fit_seed), "U10: the random-number record and both seeds are E2's")
}

if (11L %in% sections) {
cat("== 11. trend_start and the four starts (U11) ==\n")
a <- nos(fitf("U2")); b <- nos(fitf("U2", trend_start = NULL))
ok(identical(a, b), "U11: trend_start = NULL changes nothing")
st <- list(coef = seq(0.01, 0.08, length.out = 8L), log_scale_shift = c(0.5, 0, 0, -0.5))
pr <- ns$sparse_joint_problem(f_u2$data, c(f_u2$settings, list(trend_start = st)))
pr0 <- ns$sparse_joint_problem(f_u2$data, f_u2$settings)
ok(identical(pr$parameters$coef[2:9], st$coef) && pr$parameters$coef[1L] == pr0$parameters$coef[1L] && pr$parameters$coef[10L] == 0, "U11: a start sets the 2p trend coefficients; the intercept and the shell coefficient keep their starts")
ok(max(abs(pr$parameters$g - as.numeric(pr$design$design %*% pr$parameters$coef))) < 1e-15, "U11: the states start on the trend the coefficients give")
ok(max(abs(pr$parameters$log_scale - (pr0$tmb_data$log_scale_prior_mean + st$log_scale_shift))) < 1e-15 && identical(pr$tmb_data$log_scale_prior_mean, pr0$tmb_data$log_scale_prior_mean), "U11: the log scales start at their prior means plus the shift; the prior means are unchanged")
fs <- fitf("U2", trend_start = st)
ok(identical(fs$settings$trend_start, st) && fs$diagnostics$convergence %in% c(0L, 1L), "U11: the start is stored in the settings and the fit runs")
# the four starts of 4.6, from their keys
for (form in c("U0", "U1", "U2")) for (k in 1:4) {
  s1 <- kn_l2d_mode_start("dsx01", k, form, 4L); s2 <- kn_l2d_mode_start("dsx01", k, form, 4L)
  RNGkind("Mersenne-Twister", "Inversion", "Rejection"); set.seed(kn_run2_seed(sprintf("l2d|s3|modes|dsx01|m%d", k))); u <- stats::runif(4L, -1, 1); z <- stats::rnorm(8L)
  free <- KL2DC$free_scale[[form]]; sF <- if (form == "U2") 0.01 * sqrt(2) else 0.01
  want_shift <- switch(k, ifelse(free, log(4), 0), ifelse(free, -log(4), 0), rep(0, 4L), ifelse(free, u * log(4), 0)); want_coef <- if (k >= 3L) sF * z else rep(0, 8L)
  ok(identical(s1, s2) && max(abs(s1$trend_start$log_scale_shift - want_shift)) < 1e-15 && max(abs(s1$trend_start$coef - want_coef)) < 1e-15 && s1$record$key == sprintf("l2d|s3|modes|dsx01|m%d", k),
     sprintf("U11: start m%d of form %s is reproduced from its key", k, form))
}
a <- kn_l2d_mode_start("dsx01", 3L, "U0", 4L); b <- kn_l2d_mode_start("dsx01", 3L, "U2", 4L)
ok(max(abs(a$trend_start$coef / 0.01 - b$trend_start$coef / (0.01 * sqrt(2)))) < 1e-12, "U11: the key holds no form: the three forms get the same draws")
}

if (12L %in% sections) {
cat("== 12. the scorer (U12) ==\n")
set.seed(12L)
# a toy data set: three chromosomes, three majors, every one-step neighbour a node; a prediction per form
toy_truth <- function(seed) {
  set.seed(seed); p <- 6L
  maj <- rbind(rep(2, p), c(3, rep(2, p - 1L)), c(2, 3, rep(2, p - 2L))); nb <- list()
  for (i in 1:3) for (cc in 1:p) for (d in c(-1, 1)) { x <- maj[i, ]; x[cc] <- x[cc] + d; nb[[length(nb) + 1L]] <- x }
  nb <- do.call(rbind, nb); nb <- nb[!duplicated(apply(nb, 1L, lab)), , drop = FALSE]; nb <- nb[!(apply(nb, 1L, lab) %in% apply(maj, 1L, lab)), , drop = FALSE]
  K <- rbind(maj, nb); labs <- apply(K, 1L, lab)
  c0 <- c(800, 500, 300, stats::rpois(nrow(nb), 0.12)); c1 <- c(700, 600, 350, stats::rpois(nrow(nb), 0.12))
  nodes <- data.frame(karyotype = labs, count_t0 = c0, count_t1 = c1, rate = 1 + stats::rnorm(length(labs), 0, 0.02), multiplier = 1, in_benchmark = TRUE, stringsAsFactors = FALSE)
  list(nodes = nodes, summary = list(theta = 0.03), domain = labs)
}
toy_ds <- function(i, base) {
  tr <- toy_truth(100L + i); lab_all <- tr$nodes$karyotype
  F <- lapply(c(U0 = 0.01, U1 = 0.012, U2 = 0.012), function(s) stats::setNames(tr$nodes$rate + stats::rnorm(length(lab_all), 0, s), lab_all))
  row <- data.frame(dataset_id = sprintf("t%02d_%d", base, i), base_id = sprintf("b%02d", base), group = "iso", background = "G", rate_id = "lit1", generator = "abm", dt = 11, stringsAsFactors = FALSE)
  list(row = row, truth = tr, F = F)
}
build_units <- function(n_bases = 6L, per_base = 8L, drop_one = FALSE) {
  U <- list()
  for (b in seq_len(n_bases)) for (i in seq_len(per_base)) {
    d <- toy_ds(i, b); dom <- d$truth$domain
    maj <- l2d_majors(dom, 3L, d$truth$nodes)
    sk <- l2d_skeleton(d$truth, dom, maj, list(oracle = d$F$U0, default = d$F$U0), 11)
    Fv <- d$F
    if (drop_one && b == 1L && i == 1L) Fv$U1[[sk$units$gain_kary[1L]]] <- NA_real_
    for (arm in c("oracle", "default")) {
      tb <- kn_l2d_arm_table(sk, d$row, arm, Fv, list(U0 = 5e-5, U1 = 5e-5, U2 = 5e-5), list(U0 = "a", U1 = "b", U2 = "c"), list(U2 = "2.2.2"), dom, d$truth$nodes$karyotype, 0.03)
      for (k in c("in_avg_core", "in_avg_ext", "in_evt", "in_bkg", "in_check")) tb[[k]] <- (k == "in_avg_core")
      U[[length(U) + 1L]] <- tb
    }
  }
  do.call(rbind, U)
}
Ut <- build_units()
ok(nrow(Ut) > 0L && all(c("in_common", "in_pair", "has_value", "err_unf", "lev_fit_p", "form") %in% names(Ut)) && setequal(unique(Ut$form), c("U0", "U1", "U2")) && !("split" %in% names(Ut)), "U12: the unit table has the forms and the columns of 9.2 and no column named split")
# U0 scored as a form: every ratio is exactly 1 and its word is `none`
e <- stats::rnorm(240L); b <- rep(sprintf("b%d", 1:6), each = 40L); dsx <- rep(sprintf("d%d", 1:24), each = 10L)
rb <- kn_l2d_ratio_bases(b, dsx, e, e)
ok(!is.null(rb) && nrow(rb) == 6L && all(rb$value == 1), "U12: U0 scored as a form gives a ratio of exactly 1 in every base")
cs <- kn_l2d_cell_stat(rb$base_id, rb$value, "d1|table|l2d_s3|cell|test"); ok(cs$median == 1 && cs$lo == 1 && cs$hi == 1 && kn_l2d_word(cs$median, cs$lo, cs$hi, cs$n_base, 0.05) == "none" && kn_l2d_word(cs$median, cs$lo, cs$hi, cs$n_base, 0.02) == "none", "U12: ... and its word is `none` for both tolerances")
# A0^2 = A1^2 + msU - 2 cross (profile note 4.4)
U0c <- Ut[Ut$form == "U0" & Ut$arm == "oracle" & Ut$in_common, ]; V <- l2d_view(U0c, "primary"); T <- l2d_terms(V)
for (f in c("raw", "n")) { t <- T[[paste0("m4_", f)]]; i <- which(t$e); ok(length(i) > 0L && max(abs(t$e0sq[i] - (t$e1sq[i] + t$d2[i] - 2 * t$cr[i]))) < 1e-14, sprintf("U12: A0^2 = A1^2 + msU - 2 cross on every unit of M4 (%s form)", f)) }
# a unit without a value under one form leaves all forms
Ud <- build_units(drop_one = TRUE)
x1 <- Ud[Ud$dataset_id == "t01_1" & Ud$arm == "oracle", ]
bad <- x1[x1$form == "U1" & !x1$has_value, ]
ok(nrow(bad) >= 1L && all(!x1$in_common[x1$form == "U0"][match(paste(bad$major, bad$chrom), paste(x1$major, x1$chrom)[x1$form == "U0"])]) && sum(x1$in_common[x1$form == "U2"]) == sum(x1$in_common[x1$form == "U0"]) &&
     sum(Ud$in_common[Ud$form == "U0"]) == sum(Ud$in_common[Ud$form == "U1"]), "U12: a unit without a value under U1 is dropped under U0 and U2 as well (the common set)")
# the pipeline: base rule, cells, words, rows
S <- kn_l2d_s3_summarise(Ut)
cu <- S$cell[S$cell$measure == "Cu" & S$cell$form == "U1" & S$cell$unit_set == "common" & S$cell$split_by == "none" & S$cell$stratum_set == "avg" & S$cell$arm == "oracle", ]
ok(nrow(cu) == 1L && cu$n_base == 6L && is.finite(cu$median) && is.finite(cu$pooled) && cu$n_units > 0, "U12: the main cell Cu (U1, avg, oracle, common set) has six bases, a median and a pooled ratio")
ok(any(S$cell$measure == "ratio_raw" & S$cell$form == "U0") && any(S$cell$measure == "low_A0_raw") && any(S$cell$split_by == "group") && any(S$cell$split_by == "rate"), "U12: M4 and M5 cells per form and the group and rate splits are written")
W <- kn_l2d_words_table(S$cell); ok(!is.null(W) && all(W$word %in% c("cost", "help", "none", "open")), "U12: every Cu and Ci cell has a word")
fits_t <- data.frame(form = rep(c("U1", "U2"), each = 20L), arm = "oracle", variant = rep(c("L2d-U1", "L2d-U2"), each = 20L), purpose = "L2d-s3-pilot", in_avg_core = TRUE, in_avg_ext = FALSE, file_state = "ok", stringsAsFactors = FALSE)
rw <- kn_l2d_rows_table(S$cell, fits_t); ok(nrow(rw) == 2L && all(rw$row %in% c("fail", "open_counts", "cost", "help", "mixed", "none", "open")) && all(nzchar(rw$sentence)), "U12: a row of 8.2 for each form")
}

if (13L %in% sections) {
cat("== 13. the reading rule (U13) ==\n")
w <- kn_l2d_word
ok(w(1.0501, 1.01, 1.1, 10, 0.05) == "cost" && w(1.05, 1.01, 1.1, 10, 0.05) != "cost", "U13: median above 1 + t with lo above 1 is cost; median = 1 + t is not cost")
ok(w(1.2, 0.99, 1.4, 10, 0.05) == "open" && w(1.2, 1.0, 1.4, 10, 0.05) == "open", "U13: cost needs lo above 1 (lo = 1 is not)")
ok(w(0.94, 0.9, 0.99, 10, 0.05) == "help" && w(0.95, 0.9, 0.99, 10, 0.05) != "help" && w(0.94, 0.9, 1.0, 10, 0.05) == "open", "U13: help is the mirror; median = 1 - t is not help; hi = 1 is not")
ok(w(1, 0.95, 1.05, 10, 0.05) == "none" && w(1, 0.9499, 1.05, 10, 0.05) == "open" && w(1, 0.95, 1.0501, 10, 0.05) == "open", "U13: lo = 1 - t and hi = 1 + t are none; either end outside is open")
ok(w(1, 0.98, 1.02, 10, 0.02) == "none" && w(1, 0.97, 1.02, 10, 0.02) == "open", "U13: the tolerance of Ci is 0.02")
ok(w(1, 0.99, 1.01, 4, 0.05) == "open" && w(NA, NA, NA, 10, 0.05) == "open", "U13: fewer than five bases, or no interval: open")
r <- kn_l2d_row
ok(r("U2", 0.05, 12, 12, 300, "none", "none")$row == "none" && r("U2", 0.0501, 12, 12, 300, "none", "none")$row == "fail", "U13: a share of exactly 0.05 is not `fail`; above it is")
ok(r("U2", 0, 9, 12, 300, "cost", "cost")$row == "open_counts" && r("U2", 0, 12, 9, 300, "cost", "cost")$row == "open_counts" && r("U2", 0, 12, 12, 199, "cost", "cost")$row == "open_counts" && r("U2", 0, 12, 12, 200, "cost", "cost")$row == "cost", "U13: fewer than 10 bases for either ratio, or fewer than 200 one-sided units: open (counts); 10 bases and 200 units are enough")
ok(r("U2", 0, 12, 12, 300, "cost", "none")$row == "cost" && r("U2", 0, 12, 12, 300, "none", "help")$row == "help" && r("U2", 0, 12, 12, 300, "cost", "help")$row == "mixed" && r("U2", 0, 12, 12, 300, "open", "none")$row == "open", "U13: cost, help, mixed, open")
ok(grepl("sides without data", r("U2", 0, 12, 12, 300, "cost", "none")$sentence) && grepl("sides with data", r("U2", 0, 12, 12, 300, "none", "help")$sentence), "U13: the sentences name the ratio")
ok(r("U2", 0.2, 3, 3, 10, "cost", "help")$row == "fail", "U13: `fail` is tested first")
# r3, Tao at S-3: row `none` = Cu none and Ci neither cost nor help. Cases (word of Cu, word of Ci) -> row, each tested in this order of the rows.
case_row <- function(wu, wi) r("U2", 0, 12, 12, 300, wu, wi, 1.004, 0.985, 1.031)
cases <- list(c("none", "none", "none"), c("none", "open", "none"), c("none", "cost", "cost"), c("none", "help", "help"), c("open", "none", "open"), c("open", "open", "open"),
              c("cost", "none", "cost"), c("cost", "open", "cost"), c("help", "none", "help"), c("help", "open", "help"), c("cost", "help", "mixed"), c("help", "cost", "mixed"))
for (cs in cases) ok(case_row(cs[1L], cs[2L])$row == cs[3L], sprintf("U13 (r3): (Cu %s, Ci %s) gives row %s", cs[1L], cs[2L], cs[3L]))
s_none <- case_row("none", "none")$sentence; s_open <- case_row("none", "open")$sentence
ok(grepl("within the tolerance at sides without data and at sides with data", s_none, fixed = TRUE) && !grepl("1.004", s_none, fixed = TRUE), "U13 (r3): row none with Ci none: the first sentence")
ok(grepl("within no tolerance band but show no material cost", s_open, fixed = TRUE) && grepl("1.004 [0.985, 1.031]", s_open, fixed = TRUE) && grepl("at sides without data", s_open, fixed = TRUE), "U13 (r3): row none with Ci open: the second sentence, with Ci's median and interval in it")
ok(r("U2", 0.06, 12, 12, 300, "none", "open")$row == "fail" && r("U2", 0, 9, 12, 300, "none", "open")$row == "open_counts", "U13 (r3): `fail` and `open` (counts) are tested before row none; the order of the rows is unchanged")
# the rows table: a Ci that is open gives row none (the sentence carries Ci's interval); a Ci that is cost gives cost
mk_cell <- function(cu_med, cu_lo, cu_hi, ci_med, ci_lo, ci_hi) data.frame(stratum_set = "avg", arm = "oracle", unit_set = "common", split_by = "none", form = rep("U1", 2L), measure = c("Cu", "Ci"),
                                                                    median = c(cu_med, ci_med), lo = c(cu_lo, ci_lo), hi = c(cu_hi, ci_hi), n_base = 23L, n_units = 5000L, stringsAsFactors = FALSE)
fx <- data.frame(form = "U1", arm = "oracle", variant = "L2d-U1", purpose = "L2d-s3-pilot", in_avg_core = TRUE, in_avg_ext = FALSE, file_state = "ok", stringsAsFactors = FALSE)
u1 <- function(x) x[x$form == "U1", , drop = FALSE]
rt1 <- u1(kn_l2d_rows_table(mk_cell(1.00, 0.98, 1.03, 1.00, 0.95, 1.06), fx)); rt2 <- u1(kn_l2d_rows_table(mk_cell(1.00, 0.98, 1.03, 1.10, 1.06, 1.14), fx)); rt3 <- u1(kn_l2d_rows_table(mk_cell(1.00, 0.98, 1.03, 1.00, 0.99, 1.01), fx))
ok(rt1$word_Cu == "none" && rt1$word_Ci == "open" && rt1$row == "none" && grepl("[0.95, 1.06]", rt1$sentence, fixed = TRUE), "rows table (r3): Cu none and Ci open (interval wider than its band) gives row none, with Ci's interval in the sentence")
ok(rt2$word_Ci == "cost" && rt2$row == "cost" && rt3$word_Ci == "none" && rt3$row == "none", "rows table (r3): a Ci that is cost gives row cost; Cu and Ci none give row none")
ew <- kn_l2d_evt_word
ok(ew(-0.1, -0.2, -0.01, 12, 150) == "lower" && ew(0.1, 0.01, 0.2, 12, 150) == "higher" && ew(0.1, -0.01, 0.2, 12, 150) == "no difference shown" && ew(-0.1, -0.2, -0.01, 12, 99) == "too little to tell" && ew(-0.1, -0.2, -0.01, 4, 150) == "too little to tell",
   "U13: Tao's point: lower, higher, no difference shown; fewer than 100 units or 5 bases: too little to tell")
}

if (14L %in% sections) {
cat("== 14. selection (U14) ==\n")
ok(kn_l2d_digest("l2d|s3|select|avg|b1|d1") == "ba8abde2509d067c7ddbeabf2e655251fcfbb105499aec2b713294b95967bd6c" && kn_l2d_digest("l2d|s3|size|n4|r1|b1|d1") == "f335532c1efece3a9632e4d117c957bafaa241656e49815142b8f7980d97a092",
   "U14: the two anchor digests (sha256 of karst_next|<key>, written here from shasum)")
ok(all(kn_l2d_digest(c("a", "b")) == kn_l2d_digest(c("a", "b"))) && identical(kn_l2d_order_by_key(c("x", "y", "z")), kn_l2d_order_by_key(c("x", "y", "z"))), "U14: the order is a function of the keys (no random number)")
# a synthetic frame: 23 base landscapes in iso, chr, ctx (8, 8, 7), ten data sets each; background groups 8 + 8 bases
mk_frame <- function() {
  b <- 1:23; grp <- c(rep("iso", 8), rep("chr", 8), rep("ctx", 7)); rate <- rep(c("lit1", "lit2", "lit3"), length.out = 23)
  fr <- do.call(rbind, lapply(b, function(i) data.frame(dataset_id = sprintf("s%02d_%02d", i, 1:10), base_id = sprintf("b%02d", i), group = grp[i], rate_id = rate[i], stringsAsFactors = FALSE)))
  bg <- do.call(rbind, lapply(1:16, function(i) data.frame(dataset_id = sprintf("g%02d_%02d", i, 1:6), base_id = sprintf("c%02d", i), group = if (i <= 8) "bg-G" else "bg-MG", rate_id = "lit1", stringsAsFactors = FALSE)))
  rbind(fr, bg)
}
fr <- mk_frame()
avg <- kn_l2d_sel_avg(fr[fr$group %in% c("iso", "chr", "ctx"), ], 4L, 23L)
ok(nrow(avg$core) == 100L && is.null(avg$ext) && sum(avg$core$rank == 5L) == 8L && all(table(avg$core$base_id) >= 4L), "U14: the core has 23 x 4 + 8 = 100 data sets, a fifth for 8 bases")
avg2 <- kn_l2d_sel_avg(fr[fr$group %in% c("iso", "chr", "ctx"), ], 8L, 23L)
ok(identical(avg2$core, avg$core) && nrow(avg2$ext) == 8L * 3L + 15L * 4L && !any(avg2$ext$dataset_id %in% avg2$core$dataset_id), "U14: the extension (ranks 5 to n, the fifths already in the core left out) does not change the core")
avg3 <- kn_l2d_sel_avg(fr[fr$group %in% c("iso", "chr", "ctx"), ], 16L, 23L)
ok(all(table(c(avg3$core$base_id, avg3$ext$base_id)) == 10L), "U14: the extension stops at the data sets a base has (10 here); the cap of 16 per base holds")
ok(grepl("not 23", err_msg(kn_l2d_sel_avg(fr[fr$group %in% c("iso", "chr") , ], 4L, 23L))), "U14: the selection stops if the frame does not hold 23 base landscapes (open question O6)")
ok(identical(kn_l2d_sel_avg(fr[fr$group %in% c("iso", "chr", "ctx"), ][sample(sum(fr$group %in% c("iso", "chr", "ctx"))), ], 4L, 23L)$core[order(avg$core$dataset_id), "dataset_id"], avg$core[order(avg$core$dataset_id), "dataset_id"]), "U14: the order of the input rows does not change the list")
# r3, Tao at S-3: n = 16 given explicitly; a frame of 40 data sets per base gives 23 x 16 = 368 data sets in avg, 100 in the core and 268 in the extension
big <- do.call(rbind, lapply(1:23, function(i) data.frame(dataset_id = sprintf("w%02d_%02d", i, 1:40), base_id = sprintf("b%02d", i), group = c(rep("iso", 8), rep("chr", 8), rep("ctx", 7))[i], rate_id = rep(c("lit1", "lit2", "lit3"), length.out = 23)[i], stringsAsFactors = FALSE)))
a16 <- kn_l2d_sel_avg(big, 16L, 23L)
ok(nrow(a16$core) == 100L && nrow(a16$ext) == 268L && nrow(a16$core) + nrow(a16$ext) == 23L * 16L && all(table(c(a16$core$base_id, a16$ext$base_id)) == 16L) && !anyDuplicated(c(a16$core$dataset_id, a16$ext$dataset_id)), "U14 (r3): n = 16: 368 data sets in avg, 100 in the core and 268 in the extension, 16 per base")
nr <- kn_l2d_sel_n_rows(16L, "Tao at S-3, 2026-12-18")
ok(nr$n[1L] == 16L && nr$what[1L] == "n_per_base_given" && nr$what[2L] == "n_per_base_source: Tao at S-3, 2026-12-18" && all(nr$n == 16L), "U14 (r3): the n the selection was given and its source are written as rows of the counts table")
kn_run2_assert_guard <- function() invisible(TRUE)
ok(grepl("--n-per-base N is required", err_msg(kn_l2d_select_main(c("lists", "--s1-dir", "a", "--run2-root", "b", "--out", scratch)))), "U14 (r3): `lists` without --n-per-base stops (it never reads l2d_s3_size_rule.tsv)")
rm(kn_run2_assert_guard)
# evt: a round over bases
units <- do.call(rbind, lapply(seq_len(nrow(fr)), function(i) data.frame(dataset_id = fr$dataset_id[i], class_p = c("gain_only", "both", "loss_only")[i %% 3L + 1L], marked_side = c("informed", "none", "both", "uninformed")[i %% 4L + 1L], stringsAsFactors = FALSE)))
ev <- kn_l2d_sel_evt(fr, units)
ok(nrow(ev$selected) == min(100L, nrow(ev$qualifying)) && all(units$class_p[match(ev$selected$dataset_id, units$dataset_id)] %in% c("gain_only", "loss_only")) &&
     all(units$marked_side[match(ev$selected$dataset_id, units$dataset_id)] %in% c("informed", "both")), "U14: evt takes data sets with a one-sided unit at an event neighbour, at most 100")
first_round <- ev$selected[ev$selected$rank == 1L, ]; ok(!anyDuplicated(first_round$base_id) && all(ev$selected$rank[seq_len(nrow(first_round))] == 1L), "U14: evt is a round over bases (the first item of each base comes first)")
ok(all(c("data_sets_informed_or_both", "units_informed_only", "units_both") %in% ev$counts$what), "U14: the counts of qualifying data sets and units are written for `informed` and `both` apart")
bk <- kn_l2d_sel_bkg(fr); ok(sum(bk$label == "bg-G") == 20L && sum(bk$label == "bg-MG") == 20L && all(bk$rank[bk$label == "bg-G"][1:8] == 1L), "U14: bkg: 20 data sets of each background group by a round over bases")
# the check set
core <- fr[match(avg$core$dataset_id, fr$dataset_id), ]
qual <- stats::setNames(rep(TRUE, nrow(core)), core$dataset_id)
ck <- kn_l2d_sel_check(core, qual)
tb <- table(ck$picked$group, ck$picked$rate_id)
ok(nrow(ck$picked) == 15L && all(rowSums(tb) == 5L) && all(colSums(tb) == 5L) && tb["iso", "lit1"] == 2L && tb["chr", "lit2"] == 2L && tb["ctx", "lit3"] == 2L, "U14: the check set: 15 data sets, 5 per group and 5 per rate (the cycle starts at lit1, lit2, lit3)")
qual2 <- qual; qual2[ck$picked$dataset_id[1L]] <- FALSE; ck2 <- kn_l2d_sel_check(core, qual2)
ok(nrow(ck2$picked) == 15L && !(ck$picked$dataset_id[1L] %in% ck2$picked$dataset_id) && ck$picked$dataset_id[1L] %in% ck2$skipped$dataset_id, "U14: a data set that does not qualify (convergence not 0) is skipped and the next one taken")
qual3 <- stats::setNames(rep(FALSE, nrow(core)), core$dataset_id); ck3 <- kn_l2d_sel_check(core, qual3); ok(is.null(ck3$picked), "U14: with nothing qualifying no data set is drawn (the main session is told)")
# the columns
ok(grepl("may not read", err_msg(kn_l2d_sel_assert_columns(c("dataset_id", "err_A0"), KSEL$allowed_unit_cols))) && grepl("may not read", err_msg(kn_l2d_sel_assert_columns("x", KSEL$allowed_unit_cols))) &&
     grepl("may not read", err_msg(kn_l2d_sel_assert_columns("p_gain", c("p_gain", KSEL$allowed_unit_cols)))) && err_msg(kn_l2d_sel_assert_columns(KSEL$allowed_unit_cols, KSEL$allowed_unit_cols)) == "" && err_msg(kn_l2d_sel_assert_columns(KSEL$allowed_dataset_cols, KSEL$allowed_dataset_cols)) == "",
   "U14: the selection reads none of p_*, lev_*, err_*, low_*, high_*, I_*, U_*, kappa*, sd_*, g_*, x: a forbidden column stops it, the allowed lists pass")
ok(!any(grepl(KSEL$forbidden_re, c(KSEL$allowed_dataset_cols, KSEL$allowed_unit_cols))), "U14: no allowed column matches the forbidden pattern")
# the sizing uses no key that begins with l2d|s3|select
keys <- character(0); orig_digest <- kn_l2d_digest
assign("kn_l2d_digest", function(key) { keys <<- c(keys, key); orig_digest(key) }, envir = globalenv())
ds_toy <- data.frame(dataset_id = sprintf("q%02d_%d", rep(1:6, each = 6), 1:6), base_id = sprintf("b%d", rep(1:6, each = 6)), stringsAsFactors = FALSE)
for (n in KSZ$n_values) invisible(kn_l2d_subsample(ds_toy, n, 3L))
assign("kn_l2d_digest", orig_digest, envir = globalenv())
ok(length(keys) > 0L && !any(startsWith(keys, "l2d|s3|select")) && all(startsWith(keys, "l2d|s3|size|n")), "U14: the sizing uses no key that begins with l2d|s3|select (its keys begin with l2d|s3|size|n)")
}

if (15L %in% sections) {
cat("== 15. gradient, Laplace and structure checks (U15) ==\n")
for (form in c("U0", "U1", "U2")) {
  res <- run_plug(paste0("L2d-", form)); l2d <- res$extra$l2d
  ok(isTRUE(l2d$checks$gradient$pass) && all(l2d$checks$laplace$pass[1:3]) && isTRUE(l2d$structure_ok) && is.na(l2d$post_error), sprintf("U15: gradient, Laplace and structure checks pass on a correct %s fit", form))
  ok(nrow(l2d$checks$gradient$table) == 2L * (if (form == "U0") 3L else 2L) * 2L && all(c("g", "g_fd", "bound", "pass", "reason") %in% names(l2d$checks$gradient$table)), sprintf("U15: %s: the gradient table has a row per point, outer parameter and step", form))
  ok(is.finite(l2d$outer_gradient_max) && is.finite(l2d$joint_objective) && l2d$inner_gradient_max < 1e-6, sprintf("U15: %s: the post-fit values (outer gradient, joint objective, inner gradient) are finite and the inner gradient is below 1e-6", form))
}
# negative controls of the structure check
problem <- ns$sparse_joint_problem(f_u1$data, f_u1$settings)
st <- kn_l2d_structure_check(problem, f_u1$settings, "U1"); ok(all(st$pass), "U15: the structure check passes on a correct U1 problem")
p2 <- problem; p2$free_scale[2L] <- TRUE; st2 <- kn_l2d_structure_check(p2, f_u1$settings, "U1")
ok(!st2$pass[1L] && !st2$pass[2L], "U15: the structure check fails on a problem with slot 2 left free under U1 (items 1 and 2)")
p3 <- problem; p3$design$group[2L] <- 2L; st3 <- kn_l2d_structure_check(p3, f_u1$settings, "U1"); ok(!st3$pass[2L], "U15: ... and on one with a column in a wrong group (item 2)")
p4 <- problem; p4$design$design[, c(2L, 3L)] <- p4$design$design[, c(3L, 2L)]; st4 <- kn_l2d_structure_check(p4, f_u1$settings, "U1"); ok(!st4$pass[4L], "U15: ... and on one with two columns swapped (item 4)")
p5 <- ns$sparse_joint_problem(f_u2$data, f_u2$settings); p5$design$design[, 2L] <- p5$design$design[, 2L + 4L]; st5 <- kn_l2d_structure_check(p5, f_u2$settings, "U2"); ok(!st5$pass[4L], "U15: ... and on a U2 design with a copy column replaced (item 4)")
# the fixed inner start: the same numbers whatever was evaluated before; a wrong gradient is caught
o1 <- kn_l2d_objectives(f_u1); o2 <- kn_l2d_objectives(f_u1)
u1 <- o1$at_mode$env$par[o1$at_mode$env$random]
a <- kn_l2d_fd_point(o1$at_mode, o1$theta_hat, u1, "mode")
invisible(o2$at_mode$fn(o2$theta_hat + c(1.3, -0.7))); invisible(o2$at_mode$fn(o2$theta_hat - 2))
b <- kn_l2d_fd_point(o2$at_mode, o2$theta_hat, o2$at_mode$env$par[o2$at_mode$env$random], "mode")
ok(max(abs(a$rows$g_fd - b$rows$g_fd)) < 1e-9 && max(abs(a$rows$g - b$rows$g)) < 1e-9, "U15: the gradient check gives the same numbers after other evaluations have moved TMB's inner start (the inner start is fixed)")
bad <- list(env = o1$at_mode$env, fn = o1$at_mode$fn, gr = function(th) 1.01 * o1$at_mode$gr(th) + 1e-3)
ok(!all(kn_l2d_fd_point(bad, o1$theta_hat, u1, "mode")$pass), "U15: a wrong gradient fails the check")
}

if (16L %in% sections) {
cat("== 16. errors in the post-fit work (U16) ==\n")
orig_post <- kn_l2d_postfit; orig_grad <- kn_l2d_gradient_check
assign("kn_l2d_postfit", function(fit, form, with_outer_gradient = FALSE) stop("boom in the post-fit work"), envir = globalenv())
r <- run_plug("L2d-U1")
ok(identical(r$status, "ok") && grepl("boom", r$extra$l2d$post_error) && !isTRUE(r$extra$l2d$structure_ok) && !is.null(r$map), "U16: an R error in the post-fit work leaves the fit's status ok, with the message in post_error")
assign("kn_l2d_postfit", orig_post, envir = globalenv())
assign("kn_l2d_gradient_check", function(fit, obj) stop("boom in the gradient check"), envir = globalenv())
r <- run_plug("L2d-U1")
ok(identical(r$status, "ok") && is.na(r$extra$l2d$post_error) && !isTRUE(r$extra$l2d$checks$gradient$pass) && grepl("boom", r$extra$l2d$checks$gradient$error), "U16: an R error in a check is that check's failure (status ok, the message in the check's result)")
assign("kn_l2d_gradient_check", orig_grad, envir = globalenv())
assign("kn_l2d_postfit", function(fit, form, with_outer_gradient = FALSE) stop("cannot allocate vector of size 8.0 Gb"), envir = globalenv())
r <- tryCatch(run_plug("L2d-U1"), error = function(e) e)
ok(inherits(r, "error") && grepl("cannot allocate", conditionMessage(r)), "U16: a memory error is passed on (the runner fails the task and reruns it at the next tier)")
assign("kn_l2d_postfit", orig_post, envir = globalenv())
}

if (18L %in% sections) {
cat("== 18. the generator of a mode variant (U18) ==\n")
RNGkind("L'Ecuyer-CMRG", "Inversion", "Rejection"); set.seed(7L)
k0 <- RNGkind(); s0 <- get(".Random.seed", envir = globalenv())
for (k in 1:4) invisible(kn_l2d_mode_start("dsx01", k, "U1", 4L))
ok(identical(RNGkind(), k0) && identical(get(".Random.seed", envir = globalenv()), s0), "U18: drawing the four starts leaves the session's generator kinds and state as they were")
rm(".Random.seed", envir = globalenv()); invisible(kn_l2d_mode_start("dsx01", 3L, "U2", 4L))
ok(!exists(".Random.seed", envir = globalenv(), inherits = FALSE) && identical(RNGkind(), k0), "U18: a session with no random state has none afterwards")
RNGkind("Mersenne-Twister", "Inversion", "Rejection")
std <- run_plug("L2d-U1", purpose = "L2d-s3-modes"); m3 <- run_plug("L2d-U1-m3", purpose = "L2d-s3-modes")
ok(identical(std$extra$rng, m3$extra$rng) && !is.null(std$extra$rng$kind), "U18: a mode variant's extra$rng equals a standard fit's")
ok(identical(std$extra$l2d$start, NULL) && identical(m3$extra$l2d$start$k, 3L) && identical(m3$extra$l2d$start$key, "l2d|s3|modes|ds_toy_1|m3"), "U18: the record of a mode variant holds its start (k, key, values)")
}

if (19L %in% sections) {
cat("== 19. sizing (U19) ==\n")
set.seed(19L)
mk_units <- function(n_bases = 6L, per = 20L, units_per = 8L) {
  rows <- list()
  for (b in seq_len(n_bases)) for (d in seq_len(per)) for (u in seq_len(units_per)) {
    idd <- sprintf("z%d_%02d", b, d); sd_o <- 0.02 * (1 + b / 10); sd_d <- 0.03 * (1 + b / 10)
    for (arm in c("oracle", "default")) {
      sd <- if (arm == "oracle") sd_o else sd_d
      rows[[length(rows) + 1L]] <- data.frame(dataset_id = idd, base_id = sprintf("b%d", b), arm = arm, major = "2.2.2", chrom = u, class_p = c("gain_only", "loss_only", "both", "none")[u %% 4L + 1L], gain_obs = u %% 4L %in% c(0L, 2L), loss_obs = u %% 4L %in% c(1L, 2L),
                                              p_gain = stats::rnorm(1, 0, sd), p_loss = stats::rnorm(1, 0, sd), off_gain = 0, off_loss = 0, t_gain = 0, t_loss = 0, err_A0 = stats::rnorm(1, 0, 0.05), err_A1 = stats::rnorm(1, 0, 0.04), stringsAsFactors = FALSE)
    }
  }
  do.call(rbind, rows)
}
un <- mk_units()
sums <- kn_l2d_size_sums(un); full_R <- kn_l2d_full_R(sums)
pi_all <- kn_l2d_proxy_bases(sums, "Pi", full_R)
ok(nrow(pi_all) == 6L && all(pi_all$value == 1), "U19: P_i of a subsample that holds every data set of every base is exactly 1")
cl <- kn_l2d_proxy_cell(pi_all, "l2d|s3|size|boot|Pi|test"); ok(cl[["half_width"]] == 0 && cl[["median"]] == 1, "U19: ... with half-width 0")
pu_all <- kn_l2d_proxy_bases(sums, "Pu", full_R); ok(nrow(pu_all) == 6L && all(pu_all$value > 0.5 & pu_all$value < 2), "U19: P_u is a ratio of root mean squares per base")
sub4 <- kn_l2d_subsample(sums[, c("dataset_id", "base_id")], 4L, 1L)
ok(length(sub4) == 6L * 4L + 6L && identical(sub4, kn_l2d_subsample(sums[, c("dataset_id", "base_id")], 4L, 1L)) && !identical(sub4, kn_l2d_subsample(sums[, c("dataset_id", "base_id")], 4L, 2L)), "U19: n = 4 takes a fifth data set for up to 8 bases (here 6 bases: 6 x 4 + 6), is reproducible, differs between subsamples")
sub6 <- kn_l2d_subsample(sums[, c("dataset_id", "base_id")], 6L, 1L); ok(length(sub6) == 36L, "U19: n = 6 takes 6 data sets per base")
res <- kn_l2d_size_run(un, reps = 4L)
ok(nrow(res$table) == 5L * 4L * 2L && all(c("proxy", "n", "rep", "half_width") %in% names(res$table)) && is.finite(res$w_u_all) && length(res$per_base) == 6L, "U19: the run gives a row per proxy, n and subsample, and w_u(all)")
w_full <- res$w$w[res$w$proxy == "Pi" & res$w$n == 16L]; w_four <- res$w$w[res$w$proxy == "Pi" & res$w$n == 4L]
ok(is.finite(w_full) && is.finite(w_four), "U19: the half-widths of P_i are finite at n = 4 and n = 16")
# the rule on made-up widths
mkw <- function(wu, wi) data.frame(proxy = rep(c("Pu", "Pi"), each = 5L), n = rep(KSZ$n_values, 2L), w = c(wu, wi), stringsAsFactors = FALSE)
r1 <- kn_l2d_size_rule(mkw(c(0.06, 0.05, 0.039, 0.03, 0.02), c(0.05, 0.03, 0.014, 0.01, 0.008)), 0.016, rep(30L, 6L))
ok(r1$chosen_n == 8L && is.na(r1$stop), "U19: the rule takes the smallest n at which both widths are within their limits (the widths fall)")
r1b <- kn_l2d_size_rule(mkw(rep(0.01, 5L), c(0.01, 0.016, 0.02, 0.03, 0.04)), 0.016, rep(30L, 6L))
ok(r1b$stop == "defect" && is.na(r1b$chosen_n), "U19: widths of P_i that do not fall with n although bases hold more than 16 data sets: a defect stop, not S-3")
r2 <- kn_l2d_size_rule(mkw(rep(0.05, 5L), c(0.05, 0.03, 0.02, 0.017, 0.016)), 0.05, rep(30L, 6L))
ok(r2$stop == "S-3" && is.na(r2$chosen_n) && grepl("between bases", r2$message), "U19: the floor of P_u above its limit fires S-3 and says the spread is between bases")
r3 <- kn_l2d_size_rule(mkw(c(0.09, 0.08, 0.07, 0.06, 0.05), c(0.05, 0.03, 0.02, 0.017, 0.016)), 0.016, rep(30L, 6L))
ok(r3$stop == "S-3" && grepl("sampling noise", r3$message), "U19: widths above the limit at 16 with a low floor: S-3, for sampling noise")
r4 <- kn_l2d_size_rule(mkw(c(0.06, 0.05, 0.045, 0.039, 0.039), c(0.05, 0.03, 0.02, 0.017, 0.0149)), 0.016, rep(12L, 6L))
ok(r4$chosen_n == 16L, "U19: a limit met only at n = 16 chooses 16 (bases of 12 data sets: no defect check)")
}

if (17L %in% sections) {
cat("== 17. the readers of the checks: identity rows, mode reading, the scorer against stage 1 ==\n")
rec_a <- list(status = "ok", convergence = 0L, map = data.frame(k = c("a", "b"), mean = c(0.1, 0.2), stringsAsFactors = FALSE), domain = c("a", "b"), prediction = data.frame(karyotype = c("a", "b"), fitness = c(0, 0.1), sd = 0.01),
              minobs = 10L, seed = 5L, seed_key = "k", extra = list(as_alfak_seed = 7L, rng = list(seed = 7L, kind = c("a", "b", "c"))))
ir <- kn_l2d_identity_rows(rec_a, rec_a)
ok(nrow(ir) == 10L && all(ir$identical) && all(ir$n_diff == 0L), "identity rows: two equal records are identical in all 10 fields (status, convergence, map, domain, prediction, minobs, seed, seed_key, as_alfak seed, rng)")
rec_b <- rec_a; rec_b$map$mean[2L] <- 0.2 + 1e-9; rec_b$extra$rng$seed <- 8L
ir2 <- kn_l2d_identity_rows(rec_b, rec_a)
ok(!ir2$identical[ir2$field == "map"] && ir2$n_diff[ir2$field == "map"] == 1L && abs(ir2$max_abs_diff[ir2$field == "map"] - 1e-9) < 1e-12 && !ir2$identical[ir2$field == "rng"] && ir2$identical[ir2$field == "status"], "identity rows: a difference is reported with the field, the number of differing values and the largest absolute difference")
# the mode reading (4.6)
mk_modes <- function(lower_u0 = 0L, lower_u1 = 0L, lower_u2 = 0L, n_ds = 15L, na_u1 = 0L) {
  rows <- list()
  for (d in seq_len(n_ds)) for (fm in KL2DC$forms) {
    low <- d <= switch(fm, U0 = lower_u0, U1 = lower_u1, U2 = lower_u2)
    rows[[length(rows) + 1L]] <- data.frame(dataset_id = sprintf("m%02d", d), form = fm, k = 0:4, J = c(100, 100 - 0.005, 100 + 1, 100, if (low) 99 else 100 - 0.009), stringsAsFactors = FALSE)
    if (fm == "U1" && d <= na_u1) rows[[length(rows)]]$J[1L] <- NA_real_
  }
  do.call(rbind, rows)
}
r0 <- kn_l2d_modes_reading(mk_modes()); ok(!r0$stop && !r0$cannot_be_read && all(r0$counts$c_F == 0L) && all(r0$counts$n_reading == 15L), "modes: no start lower by more than 0.01 (starts 0.005 and 0.009 lower are not lower): no stop")
ok(kn_l2d_modes_reading(mk_modes(lower_u2 = 3L))$stop && !kn_l2d_modes_reading(mk_modes(lower_u2 = 2L))$stop, "modes: c_U2 - c_U0 >= 3 stops; 2 does not")
ok(kn_l2d_modes_reading(mk_modes(lower_u1 = 3L))$stop && kn_l2d_modes_reading(mk_modes(lower_u0 = 3L, lower_u1 = 3L, lower_u2 = 3L))$stop && !kn_l2d_modes_reading(mk_modes(lower_u0 = 2L, lower_u1 = 2L, lower_u2 = 2L))$stop, "modes: c_U1 - c_U0 >= 3 stops; c_U0 >= 3 stops; 2 of each does not")
ok(kn_l2d_modes_reading(mk_modes(na_u1 = 4L))$cannot_be_read && !kn_l2d_modes_reading(mk_modes(na_u1 = 3L))$cannot_be_read, "modes: fewer than 12 of 15 data sets with a reading for a form: the check cannot be read (T5)")
# the scorer against stage 1 (7.4)
U0t <- Ut[Ut$form == "U0", ]; s1x <- U0t[, c("dataset_id", "arm", "major", "chrom", "err_A0", "err_A1")]
ck <- kn_l2d_scorer_check(Ut, s1x); ok(ck$pass && ck$n_A0 > 0L && ck$n_A1 > 0L && ck$n_unmatched == 0L, "scorer check: the U0 errors equal stage 1's (1e-12)")
s1y <- s1x; i <- which(is.finite(s1y$err_A0))[1L]; s1y$err_A0[i] <- s1y$err_A0[i] + 1e-6
ok(!kn_l2d_scorer_check(Ut, s1y)$pass, "scorer check: a difference of 1e-6 in stage 1's err_A0 fails it")
# the gate file reader
gf <- file.path(scratch, "gate_reader.txt"); writeLines(c("PASS", "build_sha256=abc", "2026-12-18"), gf)
ok(kn_l2d_gate_ok(gf, "abc") && !kn_l2d_gate_ok(gf, "abd") && !kn_l2d_gate_ok(file.path(scratch, "nofile.txt"), "abc"), "gate reader: PASS only for the named build; a missing file is not a pass")
}


if (20L %in% sections) {
cat("== 20. the findings of the audit L2D_3.4b ==\n")
# finding 2: the 5% rule counts the L2d-U1 and L2d-U2 pilot and check fits only, never the mode fits; planned_fits likewise
mk_fit <- function(form, variant, purpose, state, n) data.frame(fit_id = paste(variant, purpose, state, seq_len(n)), form = form, arm = "oracle", variant = variant, purpose = purpose, in_avg_core = TRUE, in_avg_ext = FALSE,
                                                               in_evt = FALSE, in_bkg = FALSE, in_check = TRUE, file_state = state, stringsAsFactors = FALSE)
ft <- rbind(mk_fit("U1", "L2d-U1", "L2d-s3-pilot", "ok", 38L), mk_fit("U1", "L2d-U1", "L2d-s3-check", "ok", 2L), mk_fit("U1", "L2d-U1-m1", "L2d-s3-modes", "error", 60L),
            mk_fit("U2", "L2d-U2", "L2d-s3-pilot", "ok", 38L), mk_fit("U2", "L2d-U2", "L2d-s3-check", "error", 2L), mk_fit("U2", "L2d-U2-m3", "L2d-s3-modes", "error", 60L))
rw2 <- kn_l2d_rows_table(S$cell, ft)
ok(rw2$n_planned[rw2$form == "U1"] == 40L && rw2$n_error_recorded[rw2$form == "U1"] == 0L && rw2$share_error[rw2$form == "U1"] == 0 && rw2$n_planned[rw2$form == "U2"] == 40L && rw2$n_error_recorded[rw2$form == "U2"] == 2L,
   "finding 2: row fail counts the 40 pilot and check fits of a form, not its 60 mode-check fits (which all ended in error here)")
Ucnt <- Ut[Ut$form == "U0", ]; ct <- kn_l2d_counts(ft, Ucnt)
ok(all(ct$value[ct$item == "planned_fits" & ct$stratum_set == "avg" & ct$arm == "oracle"] == 40L), "finding 2: planned_fits counts the same 40 per form")
ft2 <- ft; ft2$file_state[ft2$form == "U1" & ft2$variant == "L2d-U1"][1L] <- "absent"
rw3 <- kn_l2d_rows_table(S$cell, ft2)
ok(rw3$row[rw3$form == "U1"] == "not_readable" && rw3$n_not_complete[rw3$form == "U1"] == 1L && grepl("neither complete nor classified", rw3$sentence[rw3$form == "U1"]) && rw3$row[rw3$form == "U2"] != "not_readable", "finding 8: a planned main-cell fit neither complete nor classified makes the row not_readable")
ft2$file_state[ft2$form == "U1" & ft2$variant == "L2d-U1"][1L] <- "failed_final"
ok(kn_l2d_rows_table(S$cell, ft2)$n_failed_final[1L] == 1L && kn_l2d_rows_table(S$cell, ft2)$row[1L] != "not_readable", "finding 8: classified: the row is read again")
# finding 3: relative paths
ok(kn_l2d_rel(file.path(study, "R", "kn_run2_lib.R"), study) == "R/kn_run2_lib.R" && kn_l2d_rel("/elsewhere/x.R", study) == "/elsewhere/x.R" && !any(startsWith(kn_l2d_rel(kn_run2_runner_files(study), study), "/")), "finding 3: paths are written relative to the study folder")
# finding 4: the outer gradient for every new fit (pilot and mode rows)
Sys.setenv(KN_L2D_TEST_GATE = file.path(scratch, "gate_test.txt")); writeLines(c("PASS", paste0("build_sha256=", kn_l2d_build_sha256())), file.path(scratch, "gate_test.txt"))
for (pu in c("L2d-s3-pilot", "L2d-s3-modes", "L2d-s3-check")) { r <- run_plug("L2d-U2", purpose = pu); ok(is.finite(r$extra$l2d$outer_gradient_max) && length(r$extra$l2d$outer_gradient) == 2L, sprintf("finding 4: the outer gradient is computed for a fit of purpose %s", pu)) }
Sys.unsetenv("KN_L2D_TEST_GATE")
# findings 1, 5 and the whole units job: a synthetic stage-1 and stage-2 layout, the stubs of the guard (nothing here reads a design table)
kn_run2_assert_guard <- function() invisible(TRUE); kn_dev_rows <- function(t) t[t$split == "development", , drop = FALSE]
root <- file.path(scratch, "integ"); unlink(root, recursive = TRUE); s1 <- file.path(root, "s1"); run2 <- file.path(root, "run2"); l2dr <- file.path(root, "l2d"); tabs20 <- file.path(l2dr, "tables")
dir.create(file.path(s1, "iso"), recursive = TRUE); dir.create(tabs20, recursive = TRUE)
dd <- toy_ds(1L, 1L); trr <- dd$truth; domd <- trr$domain; majr <- l2d_majors(domd, 3L, trr$nodes)
skd <- l2d_skeleton(trr, domd, majr, list(oracle = dd$F$U0, default = dd$F$U0), 11)
rowd <- cbind(dd$row, data.frame(split = "development", condition_id = "MD-G0p8-iso-x2", kept = TRUE, n_major = 3L, major_check = "equal", n_units = nrow(skd$units), stringsAsFactors = FALSE))
utils::write.table(rowd, file.path(s1, "iso", "l2d_datasets.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
mkrec2 <- function(Fv, form, arm, variant, structure_ok = TRUE, seed = NULL) {
  id <- kn_run2_fit_id(rowd$dataset_id, "karst", arm, variant); key0 <- sprintf("fit|%s|karst|default", rowd$dataset_id)
  list(status = "ok", message = "", prediction_on = "nodes", prediction = data.frame(karyotype = names(Fv), fitness = unname(Fv), sd = 0.01, stringsAsFactors = FALSE), domain = domd, beta_given = 5e-5, fit_id = id, convergence = 0L,
       seed = if (is.null(seed)) kn_run2_seed(key0) else seed, seed_key = key0, seconds = 5, peak_memory = 50, memory_tier = "4G", node = "n1", library_hash = "h",
       extra = list(n_domain = length(domd), as_alfak_seed = 1L, patch_sha256 = "p", build_sha256 = "b", l2d = list(reference = "2.2.2.2.2.2", structure_ok = structure_ok, post_error = NA, objective = 1, scale_trend = 0.01, scale_residual = 0.02,
                                                                                                               outer_gradient_max = 1e-6, seconds_post = 1, seconds_checks = 0, centre = skd$centre, stored_fit_id = "x")))
}
put <- function(rec, root_, rate, id) { f <- kn_run2_out_file(root_, list(kind = "fit", method = "karst", rate_id = rate, row_id = id)); kn_run2_atomic_rds(rec, f); kn_run2_write_tsv(kn_run2_info(status = rec$status), paste0(f, ".run.tsv")) }
put_all <- function(bad_structure = FALSE, bad_seed = FALSE) {
  for (a in c("oracle", "default")) {
    put(mkrec2(dd$F$U0, "U0", a, "default"), run2, "lit1", kn_run2_fit_id(rowd$dataset_id, "karst", a, "default"))
    for (f in c("U1", "U2")) put(mkrec2(dd$F[[f]], f, a, paste0("L2d-", f), structure_ok = !(bad_structure && f == "U2" && a == "oracle"), seed = if (bad_seed && f == "U1" && a == "default") 99L else NULL), l2dr, "lit1", kn_run2_fit_id(rowd$dataset_id, "karst", a, paste0("L2d-", f)))
  }
}
tf <- kd4_truth_file(run2, list(rate_id = "lit1", dataset_id = rowd$dataset_id)); kn_run2_atomic_rds(list(truth = trr), tf); kn_run2_write_tsv(kn_run2_info(status = "ok"), paste0(tf, ".run.tsv"))
# stage 1's unit table: the U0 errors the scorer must reproduce
tb0 <- kn_l2d_arm_table(skd, rowd, "oracle", dd$F[c("U0", "U1", "U2")], list(U0 = 5e-5, U1 = 5e-5, U2 = 5e-5), list(U0 = "a", U1 = "b", U2 = "c"), list(U2 = "2.2.2.2.2.2"), domd, trr$nodes$karyotype, 0.03)
s1u <- do.call(rbind, lapply(c("oracle", "default"), function(a) { u <- tb0[tb0$form == "U0", c("major", "chrom", "err_A0", "err_A1")]; data.frame(dataset_id = rowd$dataset_id, split = "development", arm = a, u, stringsAsFactors = FALSE) }))
con <- gzfile(file.path(s1, "iso", "l2d_units.tsv.gz"), "w"); utils::write.table(s1u, con, sep = "\t", quote = FALSE, row.names = FALSE); close(con)
utils::write.table(data.frame(stratum = "avg_core", dataset_id = rowd$dataset_id, arms = "oracle,default", stringsAsFactors = FALSE), file.path(tabs20, "l2d_s3_select.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
run_units <- function() tryCatch({ kn_l2d_score_main(c("units", "--s1-dir", s1, "--run2-root", run2, "--l2d-root", l2dr, "--select-dir", tabs20, "--out", tabs20, "--part", "1", "--of", "1")); "ok" }, error = function(e) conditionMessage(e))
put_all(); r1 <- run_units()
ok(identical(r1, "ok") && file.exists(file.path(tabs20, "parts", "units_001.tsv.gz")) && file.exists(file.path(tabs20, "parts", "fits_001.tsv.gz")) && !file.exists(file.path(tabs20, "parts", "later_001.tsv.gz")), "units job: runs end to end on a synthetic layout (an empty part is not written)")
fp <- utils::read.delim(gzfile(file.path(tabs20, "parts", "fits_001.tsv.gz")), stringsAsFactors = FALSE)
ok(nrow(fp) == 4L && all(fp$seed_equal_stored %in% c(TRUE, "TRUE")) && all(fp$structure_ok %in% c(TRUE, "TRUE")) && all(!is.na(fp$centre_diff)) && !any(fp$centre_flag %in% c(TRUE, "TRUE")), "units job: four fit rows (two forms, two arms), seeds equal the stored ones, structure ok, centre equal")
unlink(file.path(tabs20, "parts"), recursive = TRUE); put_all(bad_structure = TRUE); r2 <- run_units()
ok(grepl("failed the structure check", r2) && file.exists(file.path(tabs20, "parts", "units_001.tsv.gz")), "finding 1: a new pilot record whose structure_ok is not TRUE stops the units job (after its part is written)")
unlink(file.path(tabs20, "parts"), recursive = TRUE); put_all(bad_seed = TRUE); r3 <- run_units()
ok(grepl("another seed", r3), "finding 5: a seed unequal to the stored record's stops the units job")
rm(kn_run2_assert_guard, kn_dev_rows)
# findings 1 and 7: the modes job and the gate, in a child process (the jobs end with quit(); the guard is stubbed there)
wtab <- function(x, f) utils::write.table(x, f, sep = "\t", quote = FALSE, row.names = FALSE)
chk_root <- file.path(scratch, "integ_chk"); unlink(chk_root, recursive = TRUE); dir.create(file.path(chk_root, "tables"), recursive = TRUE); tb20 <- file.path(chk_root, "tables")
wtab(data.frame(stratum = "check", dataset_id = "dsx01", rate_id = "lit1", arms = "oracle,default", stringsAsFactors = FALSE), file.path(tb20, "l2d_s3_select.tsv"))
child_chk <- function(argv, extra_code = character(0)) {
  code <- c("suppressPackageStartupMessages(library(digest)); Sys.setenv(KN_STUDY = Sys.getenv('KN_STUDY'))", sprintf("source(file.path('%s', 'R', 'kn_run2_lib.R')); source(file.path('%s', 'R', 'kn_l2d_form_checks_Ver3.R'))", study, study),
            "kn_run2_assert_guard <- function() invisible(TRUE)", extra_code, sprintf("kn_l2d_checks_more(c(%s))", paste(sprintf("'%s'", argv), collapse = ", ")))
  f <- tempfile("child_", tmpdir = scratch, fileext = ".R"); writeLines(code, f)
  out <- suppressWarnings(system2(rscript, c("--vanilla", shQuote(f)), stdout = TRUE, stderr = TRUE, env = c(paste0("R_LIBS=", lib), paste0("KN_STUDY=", study), "KN_L2D_TEST=1"))); unlink(f)
  list(status = if (is.null(attr(out, "status"))) 0L else attr(out, "status"), out = out)
}
for (f in c("U0", "U1", "U2")) for (k in 0:4) {
  variant <- if (k == 0L) paste0("L2d-", f) else sprintf("L2d-%s-m%d", f, k)
  rec <- mkrec2(dd$F$U0, f, "oracle", variant); rec$extra$l2d$form <- f
  rec$extra$l2d$structure_ok <- !(f == "U2" && k == 3L && identical(Sys.getenv("KN_L2D_T_BAD"), "1"))
  put(rec, chk_root, "lit1", kn_run2_fit_id("dsx01", "karst", "oracle", variant))
}
r_ok <- child_chk(c("modes", "--l2d-root", chk_root, "--run2-root", run2, "--select-dir", tb20, "--out", tb20))
ok(!any(grepl("failed the structure check", r_ok$out)) && file.exists(file.path(tb20, "l2d_s3_chk_modes.tsv")) && "structure_ok" %in% names(utils::read.delim(file.path(tb20, "l2d_s3_chk_modes.tsv"))), "finding 1: the modes job writes structure_ok for every fit and reports no structure failure when all pass (its exit 1 here is the T5 rule: one data set only)")
rec <- mkrec2(dd$F$U0, "U2", "oracle", "L2d-U2-m3"); rec$extra$l2d$structure_ok <- FALSE; put(rec, chk_root, "lit1", kn_run2_fit_id("dsx01", "karst", "oracle", "L2d-U2-m3"))
r_bad <- child_chk(c("modes", "--l2d-root", chk_root, "--run2-root", run2, "--select-dir", tb20, "--out", tb20))
ok(r_bad$status == 1L && any(grepl("STOP: 1 fit\\(s\\) failed the structure check", r_bad$out)), "finding 1: a mode fit that fails the structure check is a stop of the modes job (exit 1)")
# the gate: every planned check result must be there (one check data set: 2 identity fits, 6 fits of the three checks, 15 mode rows)
src_t <- data.frame(item = 1:8, name = "x", pass = TRUE, detail = "", stringsAsFactors = FALSE)
fid2 <- kn_run2_fit_id("dsx01", "karst", c("oracle", "default"), "L2d-U0"); fid6 <- as.vector(outer(c("oracle", "default"), c("L2d-U0", "L2d-U1", "L2d-U2"), function(a, v) kn_run2_fit_id("dsx01", "karst", a, v)))
wtab(src_t, file.path(tb20, "l2d_s3_chk_source.tsv")); wtab(data.frame(fit_id = rep(fid2, each = 10), field = "status", identical = TRUE, n_diff = 0L, max_abs_diff = 0), file.path(tb20, "l2d_s3_chk_identity.tsv"))
wtab(data.frame(fit_id = fid2, kind_equal = TRUE, cores_ok = TRUE), file.path(tb20, "l2d_s3_chk_identity_nodes.tsv"))
wtab(data.frame(check = rep(c("gradient", "laplace", "structure"), each = 3L), form = rep(c("U0", "U1", "U2"), 3L), fits = 2L, judged = 2L, passed = 2L, failed = 0L, not_judged = 0L, fewer_than_20 = TRUE), file.path(tb20, "l2d_s3_chk_judged.tsv"))
for (nm in c("gradient", "laplace", "structure")) wtab(data.frame(fit_id = fid6, pass = TRUE), file.path(tb20, sprintf("l2d_s3_chk_%s.tsv", nm)))
wtab(data.frame(fit_id = rep(fid6, each = 4L), judged = TRUE, pass = TRUE), file.path(tb20, "l2d_s3_chk_rebuild.tsv"))
wtab(data.frame(dataset_id = "dsx01", form = rep(c("U0", "U1", "U2"), each = 5L), k = rep(0:4, 3L), status = "ok", structure_ok = TRUE), file.path(tb20, "l2d_s3_chk_modes.tsv"))
wtab(data.frame(form = c("U0", "U1", "U2"), stop = FALSE, cannot_be_read = FALSE), file.path(tb20, "l2d_s3_chk_modes_counts.tsv"))
g_ok <- child_chk(c("gate", "--l2d-root", chk_root, "--run2-root", run2, "--select-dir", tb20, "--out", tb20))
ok(g_ok$status == 0L && any(grepl("-> PASS", g_ok$out)), "finding 7: the gate is PASS when every planned check result is there and passes")
wtab(data.frame(fit_id = rep(fid6[-1L], each = 4L), judged = TRUE, pass = TRUE), file.path(tb20, "l2d_s3_chk_rebuild.tsv"))
g_miss <- child_chk(c("gate", "--l2d-root", chk_root, "--run2-root", run2, "--select-dir", tb20, "--out", tb20))
ok(g_miss$status == 1L && any(grepl("missing results against the plan", g_miss$out)) && any(grepl("rebuild_fits", g_miss$out)), "finding 7: one rebuild result missing: the gate is not PASS and names what is missing")
wtab(data.frame(fit_id = rep(fid6, each = 4L), judged = TRUE, pass = TRUE), file.path(tb20, "l2d_s3_chk_rebuild.tsv")); wtab(data.frame(dataset_id = "dsx01", form = rep(c("U0", "U1", "U2"), each = 5L), k = rep(0:4, 3L), status = "ok", structure_ok = c(rep(TRUE, 14L), FALSE)), file.path(tb20, "l2d_s3_chk_modes.tsv"))
g_st <- child_chk(c("gate", "--l2d-root", chk_root, "--run2-root", run2, "--select-dir", tb20, "--out", tb20))
ok(g_st$status == 1L, "finding 1: the gate is not PASS when a mode fit fails the structure check")
wtab(data.frame(fit_id = fid2, kind_equal = c(TRUE, FALSE), cores_ok = TRUE), file.path(tb20, "l2d_s3_chk_identity_nodes.tsv")); wtab(data.frame(dataset_id = "dsx01", form = rep(c("U0", "U1", "U2"), each = 5L), k = rep(0:4, 3L), status = "ok", structure_ok = TRUE), file.path(tb20, "l2d_s3_chk_modes.tsv"))
g_nk <- child_chk(c("gate", "--l2d-root", chk_root, "--run2-root", run2, "--select-dir", tb20, "--out", tb20))
ok(g_nk$status == 1L, "finding 6: the gate is not PASS when an identity fit ran on another kind of node")
}


if (21L %in% sections) {
cat("== 21. item 2 of the source check: DESCRIPTION against the file at db9893c1 ==\n")
mk_dcf <- function(...) { f <- c(...); m <- matrix(unname(f), nrow = 1L); colnames(m) <- names(f); m }
base_d <- mk_dcf(Package = "karst", Title = "KARST: Karyotype Abundance-Based Reconstruction of Fitness Landscape from Sparse Time Points", Version = "1.1.4",
                 Depends = "R (>= 4.1.0)", Imports = "stats,\n    methods,\n    Matrix,\n    Rcpp,\n    TMB", Suggests = "ggplot2,\n    knitr")
now_d <- mk_dcf(Package = "karst", Title = "KARST: Karyotype Abundance-Based Reconstruction of Fitness Landscape from\nSparse Time Points", Version = "1.1.4",
                Depends = "R (>= 4.1.0)", Imports = "stats, methods, Matrix, Rcpp, TMB", Suggests = "ggplot2, knitr", KnD2Build = "x", Built = "R 4.4.2; ; 2026-12-17; unix")
ct <- kn_l2d_description_compare(base_d, now_d)
ok(all(ct$status[ct$field %in% colnames(base_d)] == "equal") && all(ct$status[!(ct$field %in% colnames(base_d))] == "added") && sum(ct$status == "added") == 2L, "U21: a wrapped-but-equal DESCRIPTION passes: every field of the base file is equal after white space is normalised; fields added at installation are listed as added")
ok(!any(ct$status %in% c("differs", "missing")), "U21: ... and fails nothing (added fields do not fail the item)")
now_c <- now_d; now_c[1L, "Version"] <- "1.1.5"
cc <- kn_l2d_description_compare(base_d, now_c); ok(cc$status[cc$field == "Version"] == "differs" && any(cc$status %in% c("differs", "missing")), "U21: a field that differs in content fails it")
now_c2 <- now_d; now_c2[1L, "Imports"] <- "stats, methods, Matrix, Rcpp"
ok(kn_l2d_description_compare(base_d, now_c2)$status[3L + 1L] == "differs" || any(kn_l2d_description_compare(base_d, now_c2)$status == "differs"), "U21: a dropped entry inside a wrapped field is a difference in content")
now_m <- now_d[, colnames(now_d) != "Depends", drop = FALSE]
cm <- kn_l2d_description_compare(base_d, now_m); ok(cm$status[cm$field == "Depends"] == "missing" && any(cm$status %in% c("differs", "missing")), "U21: a field of the base file that is missing in the installed file fails it")
if (file.exists(file.path(dev, "base", "DESCRIPTION")) && file.exists(file.path(lib_base, "karst", "DESCRIPTION"))) {
  rc <- kn_l2d_description_compare(read.dcf(file.path(dev, "base", "DESCRIPTION")), read.dcf(file.path(lib_base, "karst", "DESCRIPTION")))
  ok(!any(rc$status %in% c("differs", "missing")) && any(rc$status == "added") && !identical(read.dcf(file.path(dev, "base", "DESCRIPTION"))[1L, "Imports"], read.dcf(file.path(lib_base, "karst", "DESCRIPTION"))[1L, "Imports"]),
     "U21: the real case: the DESCRIPTION exported at db9893c1 and the one R installed (line wrapping rewritten, fields added) pass, where the Ver2 comparison with identical() fails")
}
ok(kn_l2d_norm_ws("  a \n  b\t c  ") == "a b c", "U21: white space is normalised: runs of spaces, tabs and newlines become one space and the ends are trimmed")
}

cat(sprintf("\n%d passed, %d failed\n", n_ok, fails))
quit(status = if (fails) 1L else 0L)
