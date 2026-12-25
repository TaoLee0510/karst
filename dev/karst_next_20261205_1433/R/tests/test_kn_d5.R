# Tests of step D6 (PLAN_Ver6 11.4 steps 2.3 and 2.3b): the L2 forms L2-T and L2-S of lib_d5_l2, the L2 plug-in, its task
# tables, the calibration reader and the modes runner (design/D5_L2.md, revision 1, sha256 e8727031...; brief briefs/D6_L2.md).
#   KN_D5_LIB_L2=<lib_d5_l2> KN_D5_LIB_ORACLE=<lib_d2_oracle> Rscript R/tests/test_kn_d5.R
#   (defaults: build/d5/lib_d5_l2 and build/d2/lib_d2_oracle. KN_D5_TEST_SECTIONS=1,...,6 runs the unit tests of note 6.1 only
#    (no child process; hpc/d5_identity.sh item (f)); KN_D5_TMP a folder to keep the results; KN_D5_RVSIM_LIB the simulator
#    library (default build/lib_rvsim_kn_V4).)
# SYNTHETIC data only: the dry-run data sets of RUN-2 (R/kn_d2_identity.R kn_d2_identity_datasets, and the populations of
# R/tests/test_kn_d2b.R built the same way on the landscapes of the calibration base seeds 160001-160003, with the same seed
# and calls), made-up coefficients, constructed records and constructed task tables with made-up ids. The study's design is
# read only through scripts that start the split guard (R/kn_d5_make_tables.R), and conditions.tsv (no split column) for
# the landscapes. No population, data set or fit of the study is read.
#
# Sections (note 6.1 items 1 to 6 are sections 1 to 6):
#   1  the pair term of the template against its R reference (1e-10), TMB's gradient against the formulas of note 4.2, the
#      information mode, the neutral items without the option
#   2  the weights of the expected information, in a fit and in its rebuild
#   3  the pair statistic against m'(D + V)^-1 m and theta'(D - Sigma)^-1 theta; directions left out; NA cases
#   4  the screen: Inf moves nothing; 1e-300 moves; max kept; a test fit made to fail; the caller's set; several histories
#   5  guards and rebuild: every stop; as_alfak(xval = FALSE) runs and xval = TRUE is refused; rebuild gradient; crossings
#   6  no random numbers in a fit
#   7  the plug-in's names, purposes, calibration lookup, beta check, patch hash, gate check (no fit)
#   8  the plug-in in this process on the dry-run data sets: calibration, pilot, crossings, modes, not defined, defects
#   9  through the runner (child processes): truth objects, L2 rows, stage 2's plug-in on B7b and O-L2 in the default arm
#      (the D8 references, F-12), the wrong library refused
#  10  the task tables (child processes): every count; the cal stage; the modes and d8 stages refuse without their inputs;
#      the d8 stage with a constructed freeze
#  11  the calibration rules on constructed rows; the reader and the freeze on a constructed table and records
#  12  the modes check: the 5 starts; the class rule against the multi-mode study's R/analyse.R; the verdict; the reader
#  13  (fix round 1) the memory floors of hpc/d5_floor.sh on constructed reports; the F6 refusals of the two HPC wrappers
# Fix round 1 (log/D7.md; copies before the round in log/D6_work/before_fix1/): F10 in section 4; D7's constructed cases of
# F5, the freeze's refusals and a freeze on the production calibration table in section 11; the D8 pilot lists (F2) in
# section 10; section 13.
lib_l2 <- Sys.getenv("KN_D5_LIB_L2", ""); lib_oracle <- Sys.getenv("KN_D5_LIB_ORACLE", "")
args <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args[grep("^--file=", args)])))
study <- normalizePath(file.path(here, "..", ".."))
if (!nzchar(lib_l2)) lib_l2 <- file.path(study, "build", "d5", "lib_d5_l2")
if (!nzchar(lib_oracle)) lib_oracle <- file.path(study, "build", "d2", "lib_d2_oracle")
if (!dir.exists(file.path(lib_l2, "karst"))) stop("no lib_d5_l2 at ", lib_l2, call. = FALSE)
.libPaths(c(lib_l2, .libPaths()))                                                   # before the guard is installed (rule 1)
suppressPackageStartupMessages(requireNamespace("karst"))
suppressPackageStartupMessages(requireNamespace("TMB"))
tmp_out <- if (nzchar(Sys.getenv("KN_D5_TMP"))) Sys.getenv("KN_D5_TMP") else file.path(tempdir(), "d5_tests")
dir.create(tmp_out, recursive = TRUE, showWarnings = FALSE)
tmp_out <- normalizePath(tmp_out)
rvsim <- Sys.getenv("KN_D5_RVSIM_LIB", Sys.getenv("RVSIM_LIB", file.path(study, "build", "lib_rvsim_kn_V4")))
Sys.setenv(KN_STUDY = study, KN_OUT = tmp_out, RVSIM_LIB = rvsim, KN_D5_IDENTITY_JOB = "1")
source(file.path(study, "R", "kn_task_common.R"))                  # kn_guard, simulators, landscape code, kn_build_landscape
source(file.path(study, "R", "kn_split_guard.R"))
source(file.path(study, "R", "kn_run2_lib.R"))
source(file.path(study, "R", "kn_d5_plugins.R"))                   # the stage-2 setup (R/kn_d2_plugins.R), the engine, the L2 files
source(file.path(study, "R", "kn_d5_analysis_lib.R"))
source(file.path(study, "R", "kn_d2_identity.R"))                  # kn_d2_identity_datasets (functions only when sourced)
source(file.path(study, "R", "kn_d5_identity.R"))                  # kn_d5_id_* (functions only when sourced)
kn_split_guard_start()                                             # last setup step: the guard is on for every read below
stopifnot(isTRUE(kn_split_guard_active()))
ns <- asNamespace("karst")
sections <- as.integer(strsplit(Sys.getenv("KN_D5_TEST_SECTIONS", "1,2,3,4,5,6,7,8,9,10,11,12,13"), ",", fixed = TRUE)[[1L]])
fails <- 0L; n_ok <- 0L
ok <- function(cond, msg) { p <- isTRUE(cond); cat(if (p) "PASS " else "FAIL ", msg, "\n", sep = ""); if (p) n_ok <<- n_ok + 1L else fails <<- fails + 1L }
err_msg <- function(expr) tryCatch({ expr; "" }, error = function(e) conditionMessage(e))
quiet <- function(expr) suppressWarnings(expr)
strip <- function(f) kn_d5_id_strip(f)
nos <- function(f) { f$diagnostics$seconds <- NULL; f }
cat(sprintf("karst %s from %s, KnD5Build %s\n", utils::packageVersion("karst"), lib_l2, utils::packageDescription("karst")$KnD5Build))

# ---- the dry-run data sets of the identity check (two time points) ----
dsets <- kn_d2_identity_datasets()
cnt2 <- dsets[[2]]$counts; storage.mode(cnt2) <- "double"; tm2 <- as.numeric(colnames(cnt2)); dt2 <- diff(tm2)
cnt3 <- dsets[[3]]$counts; storage.mode(cnt3) <- "double"                         # four time points
fit2 <- function(...) quiet(karst::fit_sparse_joint(cnt2, dt = dt2, beta = 5e-5, history = dt2, ...))
f_single <- fit2()
data2 <- f_single$data; set0 <- f_single$settings
n_chr <- 22L

if (1L %in% sections) {
cat("== 1. the pair term (note 6.1 item 1) ==\n")
p_off <- ns$sparse_joint_problem(data2, set0)
neutral <- list(coef_pair = rep(0L, 2L * n_chr + 2L), pair_dosage = integer(0), pair_curvature = integer(0), pair_df = 0, pair_log_constant = 0,
                pair_information = 0L, pair_weight = numeric(0))
ok(all(vapply(names(neutral), function(k) identical(p_off$tmb_data[[k]], neutral[[k]]), NA)),
   "without the option the template gets the seven neutral items (coef_pair all 0, empty index vectors and weights, nu, constant and information 0)")
set.seed(61); coef <- c(0, stats::rnorm(2L * n_chr, 0, 0.05), 0.1)
coef[1L + 3L] <- 0.31; coef[1L + n_chr + 3L] <- -0.22; coef[1L + 9L] <- -0.12               # pairs with r^2 > nu and in between
lsc <- log(c(0.04, 0.03, 1, 0.02))
pars <- p_off$parameters; pars$coef <- coef; pars$log_scale <- lsc
obj_of <- function(d) TMB::MakeADFun(d, pars, map = p_off$map, DLL = "karst", silent = TRUE)
o_off <- obj_of(p_off$tmb_data); v_off <- o_off$fn(o_off$par); g_off <- as.numeric(o_off$gr(o_off$par))
s1 <- 0.04; s2 <- 0.03
a <- coef[1L + seq_len(n_chr)]; q <- coef[1L + n_chr + seq_len(n_chr)]; r2 <- (a / s1)^2 + (q / s2)^2
n_term <- -stats::dnorm(a, 0, s1, log = TRUE) - stats::dnorm(q, 0, s2, log = TRUE)
pn <- names(o_off$par); at_coef <- which(pn == "coef"); at_ls <- which(pn == "log_scale")
for (nu in c(5, 7, 10)) {
  p_on <- ns$sparse_joint_problem(data2, c(set0, list(chromosome_prior = "student", chromosome_df = nu)))
  o_on <- obj_of(p_on$tmb_data)
  dv <- o_on$fn(o_on$par) - v_off
  t_term <- -(lgamma((nu + 2) / 2) - lgamma(nu / 2) - log(nu * pi)) + log(s1) + log(s2) + (nu + 2) / 2 * log(1 + r2 / nu)
  ref <- sum(t_term - n_term)
  ok(abs(dv - ref) <= 1e-10 * max(1, abs(ref)) && identical(p_on$tmb_data$pair_dosage, seq_len(n_chr)) && identical(p_on$tmb_data$pair_curvature, n_chr + seq_len(n_chr)),
     sprintf("nu = %d: the template's 22 t terms minus the normal terms = the R reference of note 4.1 (difference %.2e; r^2 from %.3f to %.1f)", nu, abs(dv - ref), min(r2), max(r2)))
  w <- (nu + 2) / (nu + r2)
  dg <- as.numeric(o_on$gr(o_on$par)) - g_off
  want <- rep(0, length(dg))
  want[at_coef[1L + seq_len(n_chr)]] <- w * a / s1^2 - a / s1^2
  want[at_coef[1L + n_chr + seq_len(n_chr)]] <- w * q / s2^2 - q / s2^2
  want[at_ls[1L]] <- sum(1 - w * a^2 / s1^2) - sum(1 - a^2 / s1^2)
  want[at_ls[2L]] <- sum(1 - w * q^2 / s2^2) - sum(1 - q^2 / s2^2)
  ok(max(abs(dg - want)) <= 1e-8 * max(1, max(abs(want))),
     sprintf("nu = %d: TMB's gradient of the t terms in a, q and the two log scales = the formulas of note 4.2 (w (a, q) / s^2; 1 - w a^2 / s^2), nothing else moves (largest difference %.2e of %.1f)",
             nu, max(abs(dg - want)), max(abs(want))))
  wt <- seq(0.4, 1.9, length.out = n_chr)
  d_info <- p_on$tmb_data; d_info$pair_information <- 1L; d_info$pair_weight <- wt
  o_info <- obj_of(d_info)
  ref_info <- sum(-stats::dnorm(a, 0, s1 / sqrt(wt), log = TRUE) - stats::dnorm(q, 0, s2 / sqrt(wt), log = TRUE) - n_term)
  di <- o_info$fn(o_info$par) - v_off
  ok(abs(di - ref_info) <= 1e-10 * max(1, abs(ref_info)), sprintf("nu = %d: with pair_information = 1 the pair term = N(a; 0, s1^2/w) N(q; 0, s2^2/w) with the given weights (difference %.2e)", nu, abs(di - ref_info)))
}
p_drv <- ns$sparse_joint_problem(data2, c(set0, list(driver_chromosomes = c(2L, 5L), chromosome_prior = "student", chromosome_df = 5)))
ok(identical(p_drv$tmb_data$pair_dosage, setdiff(seq_len(n_chr), c(2L, 5L))) && all(p_drv$tmb_data$coef_pair[1L + c(2L, 5L, n_chr + 2L, n_chr + 5L)] == 0L) &&
   sum(p_drv$tmb_data$coef_pair) == 2L * 20L && all(p_drv$tmb_data$coef_group[1L + c(2L, 5L)] == 3L),
   "with driver_chromosomes 2 and 5 the t pairs are the other 20 chromosomes; the two stay in group 3 with their normal N(0, 1)")
}

if (2L %in% sections) {
cat("== 2. the weights of the expected information (note 6.1 item 2) ==\n")
for (nu in c(5, 10)) {
  ft <- fit2(chromosome_prior = "student", chromosome_df = nu)
  cp <- ft$diagnostics$chromosome_prior
  a <- ft$trend$coefficients[1L + seq_len(n_chr)]; q <- ft$trend$coefficients[1L + n_chr + seq_len(n_chr)]
  r2 <- (a / ft$trend$scales[["dosage"]])^2 + (q / ft$trend$scales[["curvature"]])^2
  w <- (nu + 2) / (nu + r2)
  rb <- ns$sparse_joint_rebuild(ft)
  ok(identical(ft$settings$chromosome_prior, "student") && identical(ft$settings$chromosome_df, nu) && nrow(cp$table) == n_chr && all(cp$table$pair) &&
     max(abs(cp$table$weight - w)) <= 1e-12 && max(abs(rb$solver$pair_weight - w)) <= 1e-12 && isTRUE(all.equal(cp$r_max, sqrt(max(r2)), tolerance = 1e-12)) &&
     max(abs(w - 1)) > 0.05,
     sprintf("nu = %d: pair_weight of the fit's expected information = (nu + 2) / (nu + r^2) from the mode and the fitted scales, and the same in the rebuilt fit (weights %.3f to %.3f; r_max %.3f)",
             nu, min(w), max(w), cp$r_max))
}
}

if (3L %in% sections) {
cat("== 3. the pair statistic (note 6.1 item 3) ==\n")
ps <- ns$sparse_joint_pair_statistic
set.seed(63)
good <- TRUE; good2 <- TRUE
for (k in 1:20) {
  m <- stats::rnorm(2, 0, 0.3); B <- matrix(stats::rnorm(4, 0, 0.05), 2); V <- crossprod(B) + diag(stats::runif(2, 1e-4, 4e-3))
  P <- diag(stats::runif(2, 0.2, 2)); D <- diag(stats::runif(2, 1e-4, 1e-2))
  Sigma <- solve(solve(V) + solve(P)); theta <- as.numeric(Sigma %*% solve(V, m))
  r <- ps(theta, Sigma, diag(P), diag(D), 1e-8)
  want <- as.numeric(t(m) %*% solve(D + V) %*% m)
  good <- good && r$dof == 2L && abs(r$value - want) <= 1e-8 * max(1, want)
  r0 <- ps(theta, Sigma, diag(P), diag(P), 1e-8)
  want0 <- as.numeric(t(theta) %*% solve(P - Sigma) %*% theta)
  good2 <- good2 && r0$dof == 2L && abs(r0$value - want0) <= 1e-8 * max(1, want0)
}
ok(good, "prior != null: value = m' (D + V)^-1 m for 20 made-up m, V, P, D (dof 2)")
ok(good2, "prior = null: value = theta' (D - Sigma)^-1 theta for the same 20 cases")
# one direction with little information from the data: V huge along (1, 1)
u <- c(1, 1) / sqrt(2); vv <- c(1, -1) / sqrt(2)
V <- 1e4 * tcrossprod(u) + 1e-3 * tcrossprod(vv); P <- diag(c(1, 1)); m <- c(0.2, -0.1)
Sigma <- solve(solve(V) + solve(P)); theta <- as.numeric(Sigma %*% solve(V, m))
r1 <- ps(theta, Sigma, c(1, 1), c(1e-3, 1e-3), 0.5)
e <- eigen(Sigma, symmetric = TRUE); kap <- 1 - e$values; J <- which(kap >= 0.5); y <- as.numeric(crossprod(e$vectors, theta))[J]
A <- kap[J]^2 * as.numeric(crossprod(e$vectors[, J], diag(c(1e-3, 1e-3)) %*% e$vectors[, J])) + kap[J] * e$values[J]
ok(r1$dof == 1L && abs(r1$value - y^2 / A) <= 1e-10 && length(J) == 1L && min(kap) < 1e-3,
   sprintf("a direction with kappa below kappa_min (%.1e) is left out: dof 1, value from the other direction alone", min(kap)))
V2 <- diag(c(1e6, 1e6)); Sigma2 <- solve(solve(V2) + diag(2)); theta2 <- as.numeric(Sigma2 %*% solve(V2, m))
r2s <- ps(theta2, Sigma2, c(1, 1), c(1, 1), 0.5)
ok(identical(r2s$value, 0) && identical(r2s$dof, 0L), "no direction left: value 0, dof 0")
r3 <- ps(c(NA, 1), Sigma, c(1, 1), c(1, 1), 0.5); r4 <- ps(c(1, 1), Sigma, c(1, Inf), c(1, 1), 0.5); r5 <- ps(c(1, 1), Sigma, c(1, 1), c(0, 1), 0.5)
ok(is.na(r3$value) && r3$dof == 0L && is.na(r4$value) && r4$dof == 0L && is.na(r5$value) && r5$dof == 0L, "a non-finite input (or a variance not above 0): value NA, dof 0")
}

if (4L %in% sections) {
cat("== 4. the screen (note 6.1 item 4) ==\n")
s_inf <- fit2(chromosome_screen = list(threshold = Inf, max = 3))
cs <- s_inf$diagnostics$chromosome_screen
ok(length(cs$moved) == 0L && is.null(s_inf$settings$driver_chromosomes) && nrow(cs$stages) == 1L && isTRUE(cs$stages$eligible) && !cs$stages$moved &&
   identical(s_inf$settings$chromosome_screen, list(threshold = Inf, max = 3L)) && identical(strip(s_inf), nos(f_single)),
   sprintf("threshold Inf moves nothing: one stage, test of chromosome %d (R %.2f, T %.2f), the returned fit is the default fit but the three exceptions", cs$stages$chromosome, cs$stages$R, cs$stages$T))
s_tiny <- fit2(chromosome_screen = list(threshold = 1e-300, max = 3))
ct <- s_tiny$diagnostics$chromosome_screen
s_drv <- fit2(driver_chromosomes = ct$chromosomes)
ok(length(ct$moved) == 3L && identical(s_tiny$settings$driver_chromosomes, ct$chromosomes) && all(ct$stages$moved) && all(ct$stages$refit_status == "the test fit") &&
   identical(strip(s_tiny), nos(s_drv)) && ct$stages$chromosome[[1L]] == ct$stages$chromosome1[[1L]],
   sprintf("threshold 1e-300 moves %s in 3 stages (one history: the test fit is the refit); the returned fit = driver_chromosomes = %s", paste(ct$moved, collapse = ","), paste(ct$chromosomes, collapse = ",")))
s_max2 <- fit2(chromosome_screen = list(threshold = 1e-300, max = 2))
ok(nrow(s_max2$diagnostics$chromosome_screen$stages) == 2L && length(s_max2$diagnostics$chromosome_screen$moved) == 2L && s_max2$diagnostics$chromosome_screen$max == 2L &&
   grepl("largest number", s_max2$diagnostics$chromosome_screen$stop), "max is kept: max = 2 gives two stages and two moves")
trace("fit_sparse_joint", where = ns, print = FALSE,
      tracer = quote(if (!is.null(driver_chromosomes) && is.null(chromosome_screen)) stop("made to fail (test)")))
s_fail <- tryCatch(fit2(chromosome_screen = list(threshold = 1e-300, max = 3)), error = function(e) e)
untrace("fit_sparse_joint", where = ns)
cf <- if (inherits(s_fail, "error")) NULL else s_fail$diagnostics$chromosome_screen
ok(!is.null(cf) && length(cf$moved) == 0L && nrow(cf$stages) == 1L && identical(cf$stages$status, "error") && grepl("made to fail", cf$stages$message) &&
   identical(cf$stop, "the test fit failed") && !cf$stages$moved && identical(strip(s_fail), nos(f_single)),
   "a test fit made to fail moves nothing and is recorded (status error, its message, stop reason); the returned fit is the default fit")
s_given <- fit2(driver_chromosomes = 3, chromosome_screen = list(threshold = 1e-300, max = 2))
cg <- s_given$diagnostics$chromosome_screen
ok(identical(cg$given, 3L) && !(3L %in% cg$stages$chromosome) && all(3L %in% cg$chromosomes) && identical(cg$stages$S_before[[1L]], "3") &&
   identical(s_given$settings$driver_chromosomes, cg$chromosomes) && !any(3L %in% cg$moved) && !(3L %in% c(cg$stages$chromosome1, cg$stages$chromosome2, cg$stages$chromosome3)),
   sprintf("the caller's driver_chromosomes (3) is the starting set and is never tested or ranked (moved %s)", paste(cg$moved, collapse = ",")))
s_hist <- quiet(karst::fit_sparse_joint(cnt2, dt = dt2, beta = 5e-5, chromosome_screen = list(threshold = 1e-300, max = 1)))
ch <- s_hist$diagnostics$chromosome_screen
f_hist <- quiet(karst::fit_sparse_joint(cnt2, dt = dt2, beta = 5e-5, driver_chromosomes = ch$chromosomes))
f_multi <- quiet(karst::fit_sparse_joint(cnt2, dt = dt2, beta = 5e-5))   # F: the default fit over every history (fix round 1, F10)
ok(length(ch$moved) == 1L && identical(ch$stages$refit_status, "ok") && !is.null(s_hist$diagnostics$history_profile) && !is.null(f_multi$diagnostics$history_profile) &&
   identical(ch$stages$history, as.numeric(f_multi$diagnostics$history)) && identical(strip(s_hist), nos(f_hist)),
   sprintf("several histories: the test fit at the kept history (%s), the refit over every history; returned = driver_chromosomes = %s", format(ch$stages$history), paste(ch$chromosomes, collapse = ",")))
}

if (5L %in% sections) {
cat("== 5. guards and rebuild (note 6.1 item 5) ==\n")
stops <- c(
  student_no_df = err_msg(fit2(chromosome_prior = "student")),
  df_2 = err_msg(fit2(chromosome_prior = "student", chromosome_df = 2)),
  df_text = err_msg(fit2(chromosome_prior = "student", chromosome_df = "5")),
  df_normal = err_msg(fit2(chromosome_df = 5)),
  both = err_msg(fit2(chromosome_prior = "student", chromosome_df = 5, chromosome_screen = list(threshold = 20, max = 3))),
  thr0 = err_msg(fit2(chromosome_screen = list(threshold = 0, max = 3))),
  thrNA = err_msg(fit2(chromosome_screen = list(threshold = NA_real_, max = 3))),
  max0 = err_msg(fit2(chromosome_screen = list(threshold = 20, max = 0))),
  max23 = err_msg(fit2(chromosome_screen = list(threshold = 20, max = 23))),
  maxfrac = err_msg(fit2(chromosome_screen = list(threshold = 20, max = 1.5))),
  extra = err_msg(fit2(chromosome_screen = list(threshold = 20, max = 3, candidates = 2))),
  nolist = err_msg(fit2(chromosome_screen = 20)))
ok(all(nzchar(stops)) && grepl("chromosome_df", stops[["student_no_df"]]) && grepl("cannot be set together", stops[["both"]]) && grepl("read only", stops[["df_normal"]]),
   sprintf("the stops of the options: %s", paste(names(stops), collapse = ", ")))
opts <- list(T = list(chromosome_prior = "student", chromosome_df = 5), S = list(chromosome_screen = list(threshold = 20, max = 3)))
for (o in names(opts)) {
  m_series <- err_msg(do.call(karst::fit_sparse_joint, c(list(cnt3, dt = diff(as.numeric(colnames(cnt3))), beta = 5e-5, series = "anchored"), opts[[o]])))
  m_auto <- err_msg(do.call(karst::fit_sparse_joint, c(list(cnt2, dt = dt2, beta = 5e-5, initial_state = "auto"), opts[[o]])))
  m_free <- err_msg(do.call(karst::fit_sparse_joint, c(list(cnt2, dt = dt2, beta = 5e-5, balance_level = "free"), opts[[o]])))
  m_rates <- err_msg(do.call(karst::fit_sparse_joint_rates, c(list(cnt2, dt = dt2, beta_range = c(1e-5, 1e-4)), opts[[o]])))
  m_compat <- err_msg(do.call(karst::alfak_compat, c(list(list(x = data.frame(cnt2, check.names = FALSE), dt = 1), file.path(tmp_out, "compat")), opts[[o]])))
  ok(grepl("two time points", m_series) && grepl("auto", m_auto) && grepl("auto", m_free) && grepl("does not take", m_rates) && grepl("does not take", m_compat),
     sprintf("L2-%s refused: more than two time points, initial_state \"auto\", a free balance level, fit_sparse_joint_rates(), alfak_compat()", o))
}
ft <- fit2(chromosome_prior = "student", chromosome_df = 5)
fs <- fit2(chromosome_screen = list(threshold = 1e-300, max = 1))
for (f in list(list("L2-T", ft), list("L2-S (moved)", fs))) {
  a1 <- tryCatch(karst::as_alfak(f[[2]], minobs = 10, nboot = 50, xval = FALSE, seed = 1L), error = function(e) e)
  a2 <- err_msg(karst::as_alfak(f[[2]], minobs = 10, nboot = 50, xval = TRUE, seed = 1L))
  g <- ns$sparse_joint_rebuild(f[[2]])$solver$gradient
  ok(!inherits(a1, "error") && nrow(a1$landscape) > 0L && grepl("not available", a2) && is.finite(g) && g < 1e-8,
     sprintf("%s: as_alfak(xval = FALSE) runs (%d rows), xval = TRUE is refused; the rebuilt objective's gradient at the stored mode %.1e", f[[1]], if (inherits(a1, "error")) -1L else nrow(a1$landscape), g))
}
frame <- kn_d5_id_frame(cnt2)
cross <- list(T_drv = fit2(chromosome_prior = "student", chromosome_df = 5, driver_chromosomes = 3),
              S_drv = fit2(chromosome_screen = list(threshold = Inf, max = 1), driver_chromosomes = 3),
              T_b7 = fit2(chromosome_prior = "student", chromosome_df = 5, initial_prior_override = frame),
              S_b7 = fit2(chromosome_screen = list(threshold = Inf, max = 1), initial_prior_override = frame))
ok(!cross$T_drv$diagnostics$chromosome_prior$table$pair[3L] && sum(cross$T_drv$diagnostics$chromosome_prior$table$pair) == 21L &&
   identical(cross$S_drv$settings$driver_chromosomes, 3L) && !is.null(cross$T_b7$settings$initial_prior_override) && !is.null(cross$S_b7$settings$initial_prior_override) &&
   identical(strip(cross$S_drv), nos(fit2(driver_chromosomes = 3))),
   "the crossings run: L2-T with driver_chromosomes (no t pair on 3), L2-S starting from it (= the driver_known fit), both with initial_prior_override")
}

if (6L %in% sections) {
cat("== 6. no random numbers in a fit (note 6.1 item 6) ==\n")
calls <- list(default = list(), T = list(chromosome_prior = "student", chromosome_df = 5), S = list(chromosome_screen = list(threshold = 1e-300, max = 2)))
for (k in names(calls)) {
  set.seed(1L); before <- .Random.seed
  fa <- do.call(fit2, calls[[k]])
  same_seed <- identical(.Random.seed, before)
  set.seed(987654L); fb <- do.call(fit2, calls[[k]])
  fa$diagnostics$seconds <- NULL; fb$diagnostics$seconds <- NULL
  if (k == "S") { fa$diagnostics$chromosome_screen$stages$seconds <- NULL; fb$diagnostics$chromosome_screen$stages$seconds <- NULL }   # times of the stages
  ok(same_seed && identical(fa, fb), sprintf("%s: the fit leaves .Random.seed as it was (%s) and is the same under two seeds (%s; times left out)", k, same_seed, identical(fa, fb)))
}
}

# ---- the dry-run populations and data sets (the builder of R/tests/test_kn_d2b.R, the same seed and calls) ----
if (any(7:12 %in% sections)) {
cond <- utils::read.delim(file.path(study, "design", "tables", "conditions.tsv"), stringsAsFactors = FALSE)
ls_d <- kn_build_landscape(cond[cond$condition_id == "MD-J3P4g-chr-x2", ], 160001L, cond)
K0 <- matrix(2L, 1, 22); founder <- paste(rep(2, 22), collapse = ".")
nb_all <- kn_run2_stt_format_karyotypes(kn_run2_stt_one_step_neighbours(K0, 1, 8))
ls_g <- kn_build_landscape(cond[cond$condition_id == "G-w0p8", ], 160003L, cond)
set.seed(20261212)
mk_pop <- function(gen, cid, S, rate, landscape) {
  nb <- sample(nb_all, 6)
  snaps <- stats::setNames(lapply(c(0, 30, 41, 56, 100), function(d) { x <- c(5e4 - d * 300, round(stats::runif(6, 10, 50 + 40 * d))); stats::setNames(x, c(founder, nb)) }),
                           c("0", "30", "41", "56", "100"))
  pid <- kt_population_id(gen, kt_landscape_id(cid, S), rate)
  list(row = data.frame(population_id = pid, generator = gen, beta = KR2$beta_levels[[rate]], stringsAsFactors = FALSE), landscape = landscape, snapshots = snaps,
       digests = "synthetic")
}
mk_ds <- function(pop, design, days, depth) {
  cols <- lapply(days, function(d) { s <- pop$snapshots[[as.character(d)]]; x <- stats::rmultinom(1, depth, s / sum(s))[, 1]; x[x > 0] })
  labs <- unique(unlist(lapply(cols, names)))
  m <- vapply(cols, function(x) { o <- stats::setNames(numeric(length(labs)), labs); o[names(x)] <- x; o }, numeric(length(labs)))
  m <- matrix(m, nrow = length(labs), dimnames = list(labs, as.character(days - days[1])))
  list(dataset_id = kt_dataset_id(pop$row$population_id, design), counts = m, days = days, days_rel = days - days[1], depth = depth,
       targets = list(`100` = list(d3 = pop$snapshots[["100"]])), scored_fit = TRUE, scored_forecast = c(`100` = TRUE), first_invalid_day = NA_real_,
       cutoff_day = max(days), t0 = days[1], status = data.frame(day = days, status = "ok"))
}
ls_m <- kn_build_landscape(cond[cond$condition_id == "MG-J3-P4-g", ], 160002L, cond)
P <- list(mk_pop("abm_karst", "MD-J3P4g-chr-x2", 160001L, "r1", ls_d), mk_pop("abm_karst", "MG-J3-P4-g", 160002L, "lit2", ls_m), mk_pop("abm_alfak", "G-w0p8", 160003L, "lit1", ls_g))
D <- list(mk_ds(P[[1]], "T2-i1-d2", c(30, 41), 220), mk_ds(P[[2]], "T2-i2-d2", c(30, 56), 220), mk_ds(P[[3]], "S4-d2", c(0, 30, 56, 100), 220))
dsr <- data.frame(dataset_id = vapply(D, `[[`, "", "dataset_id"), population_id = vapply(P, function(p) p$row$population_id, ""),
                  base_seed = c(160001L, 160002L, 160003L), condition_id = c("MD-J3P4g-chr-x2", "MG-J3-P4-g", "G-w0p8"), set = c("M-D", "M-G patchy", "M-G controls"),
                  rate_id = c("r1", "lit2", "lit1"), generator = c("abm_karst", "abm_karst", "abm_alfak"), design_id = c("T2-i1-d2", "T2-i2-d2", "S4-d2"),
                  split = "development", cutoff_day = c(41, 56, 100), n_tp = c(2L, 2L, 4L), stringsAsFactors = FALSE)
# a fourth data set (after the three, so that their draws stay those of the dry run): the chr landscape at lit2, for rows of
# the default arm at a main rate (the D8 references of the default arm, F-12; crossings of the oracle arm)
P[[4]] <- mk_pop("abm_karst", "MD-J3P4g-chr-x2", 160001L, "lit2", ls_d); D[[4]] <- mk_ds(P[[4]], "T2-i2-d2", c(30, 56), 220)
dsr <- rbind(dsr, data.frame(dataset_id = D[[4]]$dataset_id, population_id = P[[4]]$row$population_id, base_seed = 160001L, condition_id = "MD-J3P4g-chr-x2",
                             set = "M-D", rate_id = "lit2", generator = "abm_karst", design_id = "T2-i2-d2", split = "development", cutoff_day = 56, n_tp = 2L,
                             stringsAsFactors = FALSE))
dsr$beta_own <- KR2$beta_levels[dsr$rate_id]
row_of <- function(i, v, arm, purpose) { x <- kn_run2_rows(dsr[i, ], "fit", purpose, "karst", arm, v); x$interval_days <- diff(D[[i]]$days)[1L]; x$depth <- D[[i]]$depth; x$group <- km_group_of(x$condition_id); x }
ctx_of <- function(i) list(tmp = tempfile("d5_"), memory_tier = "", log = function(m) NULL, dataset_full = function() D[[i]], read_population = function() P[[i]])
input_of <- function(r) {
  key <- r$seed_key
  list(row = r, train = list(dataset_id = r$dataset_id, counts = D[[match(r$dataset_id, dsr$dataset_id)]]$counts, days = D[[match(r$dataset_id, dsr$dataset_id)]]$days),
       beta = r$beta_fit, seed = kn_run2_seed(key), seed_key = key)
}
defect_msg <- function(expr) tryCatch({ expr; "" }, error = function(e) conditionMessage(e))
fake_frozen <- list(sha256 = strrep("ab", 32L), tau = 14.1, tau_status = "calibrated", nu = 5, nu_status = "calibrated")
nodes_of <- function(i) sort(rownames(D[[i]]$counts))
}

if (7L %in% sections) {
cat("== 7. the plug-in's names, purposes, calibration, beta, patch hash, gate (no fit) ==\n")
vs <- kn_d5_variants()
pv <- lapply(vs, kn_d5_parse)
ids <- kn_run2_fit_id("x__T2-i1-d1", "karst", "oracle", vs)
ok(length(vs) == 19L && all(kn_run2_id_ok(ids)) && !anyDuplicated(ids) && sum(vapply(pv, `[[`, NA, "modes")) == 5L &&
   identical(kn_d5_parse("L2-T-nu7+B7b")$nu, 7) && isTRUE(kn_d5_parse("L2-T-nu7+B7b")$cross[["B7b"]]) && identical(kn_d5_parse("MM-L2-S")$screen, "frozen") &&
   identical(kn_d5_parse("L2-S-cal")$screen, "cal") && identical(kn_d5_parse("MM-default")$form, "default") && nzchar(err_msg(kn_d5_parse("L2-T-nu6"))),
   sprintf("19 variants (%s), ids valid and distinct, parsed into form, nu, screen, crossings, modes", paste(vs, collapse = " ")))
okp <- function(v, p) !nzchar(defect_msg(kn_d5_check_purpose(kn_d5_parse(v), p)))
ok(okp("L2-S-cal", "CAL-S") && !okp("L2-S-cal", "D8-null") && okp("L2-T-nu7", "CAL-T") && !okp("L2-T-nu7+B7b", "CAL-T") && okp("L2-S-pilot", "pilot") && !okp("L2-S", "pilot") &&
   okp("L2-S", "D8-null") && okp("L2-T-nu5+O-L2", "D8-crossed") && okp("MM-default", "D8-modes") && !okp("MM-L2-S", "D8-gain") && !okp("L2-S", "CAL-S"),
   "the purpose of a row must fit its variant (CAL-S: L2-S-cal; CAL-T: plain L2-T; pilot: L2-S-pilot; D8-modes: MM-*)")
nc <- function(v, p) kn_d5_needs_calibration(kn_d5_parse(v), p)
ok(!nc("L2-S-cal", "CAL-S") && !nc("L2-T-nu5", "CAL-T") && !nc("L2-S-pilot", "pilot") && !nc("MM-default", "D8-modes") && nc("L2-T-nu5", "D8-gain") &&
   nc("L2-S", "D8-null") && nc("MM-L2-T-nu5", "D8-modes") && nc("L2-S+B7b", "D8-crossed"), "which rows need the frozen calibration (note 7.4, 11)")
cf <- function(v, p, fz) kn_d5_calibration_for(kn_d5_parse(v), p, frozen = fz)
c1 <- cf("L2-S-cal", "CAL-S", NULL); c2 <- cf("L2-S-pilot", "pilot", NULL); c3 <- cf("L2-S", "D8-null", fake_frozen); c4 <- cf("L2-T-nu5+B7b", "D8-crossed", fake_frozen)
ok(is.na(c1$sha256) && identical(c1$tau, Inf) && is.na(c2$sha256) && identical(c2$tau, 14.1) && identical(c3$tau, 14.1) && identical(c3$sha256, fake_frozen$sha256) &&
   identical(c4$nu, 5) && grepl("no frozen", defect_msg(cf("L2-S", "D8-null", NULL))) && grepl("not the frozen nu", defect_msg(cf("L2-T-nu7", "D8-gain", fake_frozen))) &&
   grepl("not calibratable", defect_msg(cf("L2-S", "D8-gain", modifyList(fake_frozen, list(tau = Inf, tau_status = "not calibratable"))))) &&
   grepl("not calibratable", defect_msg(cf("L2-T-nu5", "D8-gain", modifyList(fake_frozen, list(nu = NA, nu_status = "not calibratable"))))),
   "the calibration lookup: Inf and 14.1 with no hash for the calibration and pilot rows; the frozen tau and nu with the file's hash; defects before the freeze, for a form not calibratable, for another nu")
ok(identical(kn_d5_l2_args(kn_d5_parse("L2-S-cal"), c1), list(chromosome_screen = list(threshold = Inf, max = 1L))) &&
   identical(kn_d5_l2_args(kn_d5_parse("L2-S"), c3), list(chromosome_screen = list(threshold = 14.1, max = 3L))) &&
   identical(kn_d5_l2_args(kn_d5_parse("L2-T-nu10"), list(nu = 10)), list(chromosome_prior = "student", chromosome_df = 10)) && identical(kn_d5_l2_args(kn_d5_parse("MM-default"), c1), list()),
   "the L2 arguments of a fit call: calibration (Inf, max 1), frozen (tau, max 3), L2-T (student, nu), none for the default")
ok(identical(kn_d5_check_beta(5e-5, "default", "lit3"), "default rate") && identical(kn_d5_check_beta(0.00049, "oracle", "lit2"), "own rate") &&
   identical(kn_d5_check_beta(5e-5, "both", "r1"), "own rate") && nzchar(defect_msg(kn_d5_check_beta(5e-5, "oracle", "lit2"))) && nzchar(defect_msg(kn_d5_check_beta(0.00049, "default", "lit2"))),
   "beta against the arm from the row: 5e-5 in the default arm, the level of the rate in the oracle arm and at r1")
idt <- kn_d5_identity()
ok(identical(idt$build$build, "l2") && isTRUE(idt$identity_job) && grepl("^L2:[0-9a-f]{64};L2-T:[0-9a-f]{64};O-L2:[0-9a-f]{64}$", kn_d5_patch_sha256(kn_d5_parse("L2-T-nu5+O-L2"), idt)) &&
   grepl("^L2:[0-9a-f]{64};L2-S:[0-9a-f]{64};B7b:[0-9a-f]{64}$", kn_d5_patch_sha256(kn_d5_parse("L2-S+B7b"), idt)) && grepl("^L2:[0-9a-f]{64}$", kn_d5_patch_sha256(kn_d5_parse("MM-default"), idt)) &&
   identical(unname(idt$patches[["d5/10_d5_L2T.patch"]]), kn_d2_file_sha256(file.path(study, "patches", "d5", "10_d5_L2T.patch"))),
   "the identity of the session (lib_d5_l2, ORDER_D5.tsv, patches) and the patch hash of a record (common part, form, crossing)")
# the gate on constructed gate files
gdir <- file.path(tmp_out, "gate"); dir.create(gdir, showWarnings = FALSE)
gate_lines <- function(verdict = "PASS", build = idt$build_sha256, change = NULL) {
  l <- c(verdict, paste0("l2_build_sha256=", build), "time=now")
  for (f in KD5$gate_files) { h <- kn_d2_file_sha256(file.path(study, f)); if (identical(f, change)) h <- strrep("0", 64L); l <- c(l, paste0(sub("[.]R$", "", basename(f)), "_sha256=", h)) }
  l
}
gt <- function(lines) { f <- file.path(gdir, "gate.txt"); writeLines(lines, f); defect_msg(kn_d5_gate_check(f, idt$build_sha256, study)) }
ok(!nzchar(gt(gate_lines())) && grepl("did not pass", gt(gate_lines("FAIL"))) && grepl("another build", gt(gate_lines(build = strrep("1", 64L)))) &&
   grepl("another version of R/kn_d5_fit.R", gt(gate_lines(change = "R/kn_d5_fit.R"))) && grepl("another version", gt(gate_lines()[-5L])),
   "the gate check: PASS for the loaded build and the current code files passes; FAIL, another build, a changed or missing code file is refused")
fz_dir <- file.path(tmp_out, "frozen_study"); dir.create(file.path(fz_dir, "design"), recursive = TRUE, showWarnings = FALSE)
utils::write.table(data.frame(section = c("frozen", "frozen", "cell"), form = c("S", "T", "S"), item = c("tau", "nu", "tau_cell"), value = c("14.3", "7", "12"),
                              status = c("calibrated", "calibrated", "meets"), stringsAsFactors = FALSE), file.path(fz_dir, KD5$calibration_file), sep = "\t", quote = FALSE, row.names = FALSE)
.kn_d5_cache$frozen <- NULL
fz <- kn_d5_frozen(study = fz_dir); .kn_d5_cache$frozen <- NULL
ok(identical(fz$tau, 14.3) && identical(fz$nu, 7) && identical(fz$tau_status, "calibrated") && grepl("^[0-9a-f]{64}$", fz$sha256) && is.null(kn_d5_frozen(study = file.path(tmp_out, "none"))),
   "the frozen calibration read from its tsv (tau, nu, status, sha256); none before the freeze")
.kn_d5_cache$frozen <- NULL
}

if (8L %in% sections) {
cat("== 8. the plug-in in this process (dry-run data sets) ==\n")
.kn_d5_cache$frozen <- NULL
t0 <- proc.time()[["elapsed"]]
rT <- quiet(kn_d5_run(input_of(row_of(1L, "L2-T-nu5", "default", "CAL-T")), ctx_of(1L)))
x <- rT$extra
ok(identical(rT$status, "ok") && identical(x$l2$form, "T") && identical(x$l2$nu, 5) && nrow(x$l2$table) == 22L && is.na(x$calibration_sha256) &&
   grepl("^L2:.*;L2-T:", x$patch_sha256) && identical(x$build_sha256, kn_d5_identity()$build_sha256) && is.finite(x$rebuild_gradient) && x$rebuild_gradient < 1e-6 &&
   identical(x$record_spec, KD5$record_spec) && is.null(x$oracle) && !is.null(rT$map) && identical(x$beta_check, "own rate"),
   sprintf("L2-T-nu5 (CAL-T, r1): ok; extra$l2 (r_max %.2f, released %d), no calibration hash, patch and build hashes, rebuild gradient %.1e (%.0f s)",
           x$l2$r_max, x$l2$n_released, x$rebuild_gradient, proc.time()[["elapsed"]] - t0))
rS <- quiet(kn_d5_run(input_of(row_of(2L, "L2-S-cal", "oracle", "CAL-S")), ctx_of(2L)))
r_def <- quiet(kn_e2_run_karst(input_of(row_of(2L, "default", "oracle", "E2")), NULL))
pS <- kn_e2_predict_karst(rS$state, nodes_of(2L)); pD <- kn_e2_predict_karst(r_def$state, nodes_of(2L))
ok(identical(rS$status, "ok") && identical(rS$extra$l2$form, "S") && identical(rS$extra$l2$tau, Inf) && rS$extra$l2$n_moved == 0L && rS$extra$l2$max == 1L &&
   is.finite(rS$extra$l2$T1) && rS$extra$l2$T1 >= 0 && nrow(rS$extra$l2$stages) == 1L && kn_d5_free_same(pS, pD) && identical(strip(rS$state$fit), nos(r_def$state$fit)),
   sprintf("L2-S-cal (CAL-S, lit2, oracle arm): moves nothing; T1 %.2f (dof %d); the prediction and the fit equal E2's default fit of the data set (the free check of note 8.1 item 5)", rS$extra$l2$T1, rS$extra$l2$dof1))
rP <- quiet(kn_d5_run(input_of(row_of(4L, "L2-S-pilot", "oracle", "pilot")), ctx_of(4L)))
ok(identical(rP$status, "ok") && identical(rP$extra$l2$tau, 14.1) && rP$extra$l2$max == 3L && is.na(rP$extra$calibration_sha256),
   sprintf("L2-S-pilot (pilot, chr lit2): tau 14.1, max 3, no calibration hash; moved %d", rP$extra$l2$n_moved))
.kn_d5_cache$frozen <- fake_frozen
rX <- quiet(kn_d5_run(input_of(row_of(4L, "L2-S+O-L2", "oracle", "D8-crossed")), ctx_of(4L)))
ev <- kn_d2_event_chromosomes(P[[4]]$landscape)
ok(identical(rX$status, "ok") && isTRUE(rX$extra$oracle$acts[["O-L2"]]) && identical(rX$extra$l2$given, as.integer(ev)) && all(ev %in% rX$extra$l2$chromosomes) &&
   identical(rX$extra$calibration_sha256, fake_frozen$sha256) && identical(rX$extra$l2$tau, 14.1) && grepl(";O-L2:", rX$extra$patch_sha256) && !is.null(rX$extra$oracle$major_gap),
   sprintf("L2-S+O-L2 (D8-crossed): starts from the event chromosomes %s, never tests them; frozen tau and hash; oracle fields of RECORD_SPEC 11", paste(ev, collapse = ",")))
rB <- quiet(kn_d5_run(input_of(row_of(2L, "L2-T-nu5+B7b", "oracle", "D8-crossed")), ctx_of(2L)))
ok(identical(rB$status, "ok") && grepl("^[0-9a-f]{64}$", rB$extra$frame_sha256) && "initial_prior_override" %in% rB$extra$l2_arguments && isTRUE(rB$extra$oracle$acts[["B7b"]]),
   "L2-T-nu5+B7b (D8-crossed): the B7b frame of stage 2, its hash in the record")
rM <- quiet(kn_d5_run(input_of(row_of(2L, "MM-default", "default", "D8-modes")), ctx_of(2L)))
m <- rM$extra$modes
ok(identical(rM$status, "ok") && is.null(rM$map) && grepl("modes task", rM$no_map_reason) && is.null(m$error) && nrow(m$starts) >= 41L && "wide" %in% m$starts$type &&
   sum(startsWith(m$starts$type, "wide_")) == min(4L, sum(is.finite(m$l2_starts$rank$R))) && is.na(rM$extra$calibration_sha256),
   sprintf("MM-default (D8-modes): no map; the engine with %d starts (40 + wide + %d wide_j); class %s", nrow(m$starts), sum(startsWith(m$starts$type, "wide_")), kn_d5_modes_class(m)$class))
rMT <- quiet(kn_d5_run(input_of(row_of(2L, "MM-L2-T-nu5", "default", "D8-modes")), ctx_of(2L)))
ok(identical(rMT$status, "ok") && is.null(rMT$extra$modes$error) && identical(rMT$extra$l2$form, "T") && identical(rMT$extra$calibration_sha256, fake_frozen$sha256),
   sprintf("MM-L2-T-nu5: the engine on the L2-T fit (frozen nu 5); class %s", kn_d5_modes_class(rMT$extra$modes)$class))
r_ser <- kn_d5_run(input_of(row_of(3L, "L2-S-cal", "default", "CAL-S")), ctx_of(3L))
ok(identical(r_ser$status, "error") && isTRUE(r_ser$extra$not_defined) && grepl("^not defined", r_ser$message), "a series design: not defined (status error, extra$not_defined), no fit")
ok(grepl("not the frozen nu", defect_msg(kn_d5_run(input_of(row_of(2L, "L2-T-nu7", "oracle", "D8-gain")), ctx_of(2L)))) &&
   grepl("does not belong", defect_msg(kn_d5_run(input_of(row_of(2L, "L2-S", "oracle", "CAL-S")), ctx_of(2L)))),
   "defects: an L2-T variant other than the frozen nu; a row whose purpose does not fit its variant")
.kn_d5_cache$frozen <- NULL
ok(grepl("no frozen calibration", defect_msg(kn_d5_run(input_of(row_of(2L, "L2-S", "oracle", "D8-null")), ctx_of(2L)))), "a D8 row before the freeze is a defect")
}

if (any(9:12 %in% sections)) {
tdir <- file.path(tmp_out, "tables"); dir.create(tdir, showWarnings = FALSE)
wr_rec <- function(f) writeLines(c("item\tvalue", "status\tsynthetic"), paste0(f, ".run.tsv"))
for (i in c(1L, 2L, 4L)) {
  g <- P[[i]]$row$generator
  pf <- file.path(tmp_out, "populations", g, paste0(P[[i]]$row$population_id, ".rds")); dir.create(dirname(pf), recursive = TRUE, showWarnings = FALSE); saveRDS(P[[i]], pf); wr_rec(pf)
  df <- file.path(tmp_out, "datasets", g, paste0(D[[i]]$dataset_id, ".rds")); dir.create(dirname(df), recursive = TRUE, showWarnings = FALSE); saveRDS(D[[i]], df); wr_rec(df)
}
node_root <- file.path(tmp_out, "run2", "truths", "truth")
child <- function(script, args, kind = "fit", method = "karst", plugins = "R/kn_d5_plugins.R", out_root = file.path(tmp_out, "run2"), libs = lib_l2, job = TRUE, env = character(0)) {
  e <- c(paste0("KN_STUDY=", study), paste0("KN_OUT=", tmp_out), paste0("RVSIM_LIB=", rvsim), paste0("KN_RUN2_PLUGINS=", plugins), paste0("KN_RUN2_KIND=", kind),
         paste0("KN_RUN2_METHOD=", method), paste0("R_LIBS=", libs), paste0("KN_RUN2_NODES=", node_root), "KN_RUN2_REQUIRE_NODES=1",
         paste0("KN_D5_IDENTITY_JOB=", if (job) "1" else ""), paste0("KN_RUN2_OUT=", out_root), env)
  t0 <- proc.time()[["elapsed"]]
  o <- suppressWarnings(system2("Rscript", c("--vanilla", file.path(study, script), args), stdout = TRUE, stderr = TRUE, env = e))
  list(status = if (is.null(attr(o, "status"))) 0L else attr(o, "status"), out = o, seconds = proc.time()[["elapsed"]] - t0)
}
}

if (9L %in% sections) {
cat("== 9. through the runner (child processes) ==\n")
truth_tab <- kn_run2_table_truth(dsr[c(1L, 2L, 4L), ])
kn_run2_write_tsv(truth_tab, file.path(tdir, "d5_truth.tsv"))
for (i in seq_len(nrow(truth_tab))) { r <- child("R/kn_run2_truth.R", c(file.path(tdir, "d5_truth.tsv"), truth_tab$task[i]), kind = "truth", method = "none"); ok(r$status == 0L, sprintf("truth object of %s: exit 0", truth_tab$dataset_id[i])) }
fit_tab <- kn_run2_finish(list(row_of(2L, "L2-S-cal", "oracle", "CAL-S"), row_of(1L, "L2-T-nu5", "default", "CAL-T"), row_of(4L, "MM-default", "default", "D8-modes"),
                               row_of(4L, "B7b", "default", "D8-ref"), row_of(4L, "O-L2", "default", "D8-ref")))
kn_run2_write_tsv(fit_tab, file.path(tdir, "d5_fit.tsv"))
tk <- function(id) fit_tab$task[fit_tab$row_id == id]
rec_of <- function(id) { f <- kn_run2_out_file(file.path(tmp_out, "run2"), fit_tab[fit_tab$row_id == id, ]); if (file.exists(f)) readRDS(f) else NULL }
for (id in fit_tab$row_id[fit_tab$variant %in% c("L2-S-cal", "L2-T-nu5", "MM-default")]) {
  r <- child("R/kn_run2_task.R", c(file.path(tdir, "d5_fit.tsv"), tk(id)))
  rec <- rec_of(id)
  ok(r$status == 0L && identical(rec$status, "ok") && identical(rec$prediction_on, "nodes") && !is.null(rec$extra$l2) && !isTRUE(rec$truth_read) &&
     grepl("^[0-9a-f]{64}$", rec$extra$build_sha256) && identical(rec$extra$record_spec, KD5$record_spec),
     sprintf("%s through the runner: exit 0, record ok with a prediction on the nodes, extra$l2, no truth read (%.0f s)", rec$variant, r$seconds))
}
# F-12 (note 8.4): stage 2's plug-in and library run B7b and O-L2 alone in the default arm as they are
if (dir.exists(file.path(lib_oracle, "karst"))) {
  for (id in fit_tab$row_id[fit_tab$variant %in% c("B7b", "O-L2")]) {
    r <- child("R/kn_run2_task.R", c(file.path(tdir, "d5_fit.tsv"), tk(id)), plugins = "R/kn_d2_plugins.R", libs = lib_oracle, job = FALSE)
    rec <- rec_of(id)
    ok(r$status == 0L && identical(rec$status, "ok") && identical(rec$arm, "default") && identical(rec$extra$oracle$beta$check, "default rate") &&
       isTRUE(rec$extra$oracle$acts[[sub("^.*?(B7b|O-L2)$", "\\1", rec$variant)]]) && grepl("^[0-9a-f]{64}$", rec$extra$build_sha256),
       sprintf("%s in the default arm by stage 2's plug-in (R/kn_d2_plugins.R, lib_d2_oracle), unchanged: exit 0, record ok, beta check \"default rate\", the option acts (%.0f s)", rec$variant, r$seconds))
  }
} else cat("SKIP the D8 references: no lib_d2_oracle\n")
r_wrong <- child("R/kn_run2_task.R", c(file.path(tdir, "d5_fit.tsv"), tk(fit_tab$row_id[fit_tab$variant == "L2-T-nu5"])), libs = lib_oracle, out_root = file.path(tmp_out, "run2_wrong"))
ok(r_wrong$status == 1L && any(grepl("lib_d5_l2", r_wrong$out)), "the L2 plug-in refuses another library (lib_d2_oracle): exit 1, no record")
}

if (10L %in% sections) {
cat("== 10. the task tables (child processes) ==\n")
r <- child("R/kn_d5_make_tables.R", "check")
ok(r$status == 0L && any(grepl("^all counts of design/D5_L2.md 10.1 reproduced", r$out)) && !any(grepl(" FAIL$", r$out)), "check: every count of note 10.1 reproduced (exit 0)")
writeLines(r$out, file.path(tmp_out, "tables_check.out"))
r <- child("R/kn_d5_make_tables.R", c("cal", "--out", tdir))
cal <- kn_dev_rows(utils::read.delim(file.path(tdir, "tasks_d5_cal.tsv"), stringsAsFactors = FALSE))
po <- kn_dev_rows(utils::read.delim(file.path(tdir, "tasks_d5_pilot_only.tsv"), stringsAsFactors = FALSE))
pl <- function(f) kn_run2_expand(readLines(file.path(tdir, f)))
ps_ <- pl("d5_pilot_cal_S.txt"); pt_ <- pl("d5_pilot_cal_T.txt")
mf <- utils::read.delim(file.path(tdir, "d5_tables_manifest_cal.tsv"), stringsAsFactors = FALSE)
ok(r$status == 0L && nrow(cal) == 8640L && all(table(cal$variant) == 2160L) && setequal(cal$purpose, c("CAL-S", "CAL-T")) && all(cal$group %in% c("ctrl", "flat")) &&
   all(cal$split == "development") && all(c("interval_days", "depth", "group") %in% names(cal)) && length(ps_) == 108L && length(pt_) == 108L &&
   all(cal$variant[ps_] == "L2-S-cal") && all(cal$variant[pt_] == "L2-T-nu5") && setequal(cal$dataset_id[ps_], cal$dataset_id[pt_]) &&
   length(unique(cal$dataset_id[ps_])) == 60L && nrow(po) == 24L && all(po$variant == "L2-S-pilot") && all(po$group == "chr") && all(po$arm %in% c("oracle", "both")) &&
   all(c("tasks_d5_cal.tsv", "tasks_d5_pilot_only.tsv", "d5_pilot_cal_S.txt") %in% basename(mf$file[mf$role == "output"])),
   "cal: 8,640 rows (2,160 per variant, null set only), pilot lists of 108 + 108 rows on 60 data sets, 24 pilot-only rows (chr, oracle arm), manifest")
r <- child("R/kn_d5_make_tables.R", c("modes", "--out", tdir), out_root = file.path(tmp_out, "run2_empty"))
ok(r$status == 1L && any(grepl("modes cells without enough", r$out)), "modes: refused when E2's default records are missing (none here)")
# the modes stage on constructed E2 run records: every two-time-point development data set "ok" in both arms, except a seeded
# tenth "error" in the default arm; the sample must be, per cell, the first data sets in the order of note 8.2 that are ok
dv <- kn_dev_rows(utils::read.delim(file.path(study, "design", "tables", "datasets.tsv"), stringsAsFactors = FALSE))
dv <- dv[dv$n_tp == 2L, , drop = FALSE]
e2root <- file.path(tmp_out, "run2_e2")
set.seed(1010); bad_ds <- dv$dataset_id[stats::runif(nrow(dv)) < 0.1]
for (i in seq_len(nrow(dv))) for (arm in if (dv$rate_id[i] == "r1") "default" else c("default", "oracle")) {
  f <- kn_run2_out_file(e2root, list(kind = "fit", method = "karst", rate_id = dv$rate_id[i], row_id = kn_run2_fit_id_for(dv$dataset_id[i], "karst", arm, "default", dv$rate_id[i])))
  if (i == 1L || !dir.exists(dirname(f))) dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE)
  file.create(f); writeLines(c("item\tvalue", paste0("status\t", if (arm == "default" && dv$dataset_id[i] %in% bad_ds) "error" else "ok")), paste0(f, ".run.tsv"))
}
r <- child("R/kn_d5_make_tables.R", c("modes", "--out", tdir), out_root = e2root)
smp_real <- if (file.exists(file.path(tdir, "d5_modes_sample.tsv"))) kn_dev_rows(utils::read.delim(file.path(tdir, "d5_modes_sample.tsv"), stringsAsFactors = FALSE)) else NULL
mmd <- if (file.exists(file.path(tdir, "tasks_d5_modes_default.tsv"))) kn_dev_rows(utils::read.delim(file.path(tdir, "tasks_d5_modes_default.tsv"), stringsAsFactors = FALSE)) else NULL
want <- local({
  g <- km_group_of(dv$condition_id); cl <- ifelse(g == "chr", "chr", ifelse(g %in% c("ctrl", "flat"), "null", "other"))
  key <- vapply(dv$dataset_id, function(id) digest::digest(paste0("karst_next|D8|modes|", id), algo = "sha256", serialize = FALSE), "")
  okd <- !(dv$dataset_id %in% bad_ds)
  unlist(lapply(split(seq_len(nrow(dv)), list(cl, dv$rate_id, dv$interval_days), drop = TRUE), function(i) {
    k <- c(chr = 4L, null = 3L, other = 2L)[[cl[i[1L]]]] + if (cl[i[1L]] == "other" && dv$interval_days[i[1L]] == 11) 1L else 0L
    i <- i[order(key[i], method = "radix")]; dv$dataset_id[utils::head(i[okd[i]], k)]
  }), use.names = FALSE)
})
ok(r$status == 0L && !is.null(smp_real) && nrow(smp_real) == 140L && setequal(smp_real$dataset_id, want) && !any(smp_real$dataset_id %in% bad_ds) &&
   nrow(mmd) == 252L && all(mmd$variant == "MM-default") && length(kn_run2_expand(readLines(file.path(tdir, "d5_pilot_modes.txt")))) == 10L,
   sprintf("modes on constructed E2 records (%d data sets, %d with a default error): the 140 data sets are the first ok ones per cell in the SHA-256 order of note 8.2 (recomputed here); 252 MM-default rows; 10 pilot rows",
           nrow(dv), length(bad_ds)))
r <- child("R/kn_d5_make_tables.R", c("d8", "--out", tdir))
ok(r$status == 1L && any(grepl("no frozen calibration", r$out)), "d8: refused before the freeze")
# the d8 stage with a constructed freeze (KN_D5_DESIGN_ROOT, tests only) and the modes sample of the stage above
droot <- file.path(tmp_out, "design_root"); dir.create(file.path(droot, "design"), recursive = TRUE, showWarnings = FALSE)
utils::write.table(data.frame(section = c("frozen", "frozen"), form = c("S", "T"), item = c("tau", "nu"), value = c("14.1", "7"), status = "calibrated", stringsAsFactors = FALSE),
                   file.path(droot, KD5$calibration_file), sep = "\t", quote = FALSE, row.names = FALSE)
# (the modes sample of the stage above is in tdir)
r <- child("R/kn_d5_make_tables.R", c("d8", "--out", tdir), env = paste0("KN_D5_DESIGN_ROOT=", droot))
d8 <- if (file.exists(file.path(tdir, "tasks_d5_d8.tsv"))) kn_dev_rows(utils::read.delim(file.path(tdir, "tasks_d5_d8.tsv"), stringsAsFactors = FALSE)) else NULL
ref <- if (file.exists(file.path(tdir, "tasks_d5_d8_ref.tsv"))) kn_dev_rows(utils::read.delim(file.path(tdir, "tasks_d5_d8_ref.tsv"), stringsAsFactors = FALSE)) else NULL
mfm <- if (file.exists(file.path(tdir, "tasks_d5_modes_forms.tsv"))) kn_dev_rows(utils::read.delim(file.path(tdir, "tasks_d5_modes_forms.tsv"), stringsAsFactors = FALSE)) else NULL
pl8 <- function(f) if (file.exists(file.path(tdir, f))) kn_run2_expand(readLines(file.path(tdir, f))) else integer(0)
p_d8 <- pl8("d5_pilot_d8.txt"); p_ref <- pl8("d5_pilot_ref.txt"); p_mf <- pl8("d5_pilot_modes_forms.txt")
mf8 <- if (file.exists(file.path(tdir, "d5_tables_manifest_d8.tsv"))) utils::read.delim(file.path(tdir, "d5_tables_manifest_d8.tsv"), stringsAsFactors = FALSE) else NULL
ok(length(p_d8) == 12L && all(table(d8$variant[match(p_d8, d8$task)]) == 2L) && length(p_ref) == 10L && all(table(ref$variant[match(p_ref, ref$task)]) == 5L) &&
   length(p_mf) == 10L && all(table(mfm$variant[match(p_mf, mfm$task)]) == 5L) &&
   all(c("d5_pilot_d8.txt", "d5_pilot_ref.txt", "d5_pilot_modes_forms.txt") %in% basename(mf8$file[mf8$role == "output"])),
   "fix round 1 (F2): the d8 stage writes a pilot list of each D8 table (about 10 rows: ceiling(10 / variants) per variant, SHA-256 order of the row id), in its manifest")
ok(r$status == 0L && !is.null(d8) && nrow(d8) == 2160L + 6L * 1260L && setequal(unique(d8$variant), c("L2-S", "L2-S+B7b", "L2-S+O-L2", "L2-T-nu7", "L2-T-nu7+B7b", "L2-T-nu7+O-L2")) &&
   sum(d8$purpose == "D8-null") == 2160L && all(d8$group[d8$purpose != "D8-null"] == "chr") && nrow(ref) == 1080L && all(ref$arm == "default") &&
   setequal(ref$variant, c("B7b", "O-L2")) && nrow(mfm) == 2L * 252L && setequal(mfm$variant, c("MM-L2-S", "MM-L2-T-nu7")),
   "d8 after a (constructed) freeze at nu 7: D8 null 2,160, gain and crossed 6 x 1,260, references 1,080 (default arm), modes rows of both forms 2 x 252")
}

if (11L %in% sections) {
cat("== 11. the calibration rules and the reader ==\n")
mk <- function(n_cell = 50L, form = "S", nu = NA_real_) {
  g <- expand.grid(k = seq_len(n_cell), iv = KD5A$intervals, rate = c("r1", KD5A$main_rates), arm = c("default", "oracle"), stringsAsFactors = FALSE)
  g <- g[!(g$rate == "r1" & g$arm == "oracle"), ]
  g$arm[g$rate == "r1"] <- "both"
  data.frame(dataset_id = sprintf("d%05d", seq_len(nrow(g))), form = form, variant = if (form == "S") "L2-S-cal" else paste0("L2-T-nu", nu), nu = nu, arm = g$arm,
             rate_id = g$rate, interval_days = g$iv, depth = 220, generator = "abm_karst", group = "ctrl", default_status = "ok", status = "ok",
             T1 = 0, n_released = 0L, stringsAsFactors = FALSE)
}
x <- mk(); set.seed(111); x$T1 <- stats::rexp(nrow(x), 0.5)
tr <- kn_d5_cal_tau(x)
c1 <- tr$cells[tr$cells$cell == "C1" & tr$cells$arm == "default" & tr$cells$interval_days == 11, ]
v <- sort(x$T1[x$rate_id != "r1" & x$arm == "default" & x$interval_days == 11], decreasing = TRUE)
ok(nrow(tr$cells) == 6L + 3L + 9L && c1$n == 200L && c1$a == 4L && identical(c1$tau_cell, v[5L]) && tr$tau == ceiling(round(max(c(14.006, tr$cells$tau_cell)) * 10, 9)) / 10 &&
   all(tr$cells$count <= tr$cells$a) && identical(tr$status, "calibrated"),
   sprintf("tau: 18 cells (C1 6, C1r 3, C2 9); a cell's (a + 1)-th largest T1; tau = max(14.006, cells) rounded up to 0.1 = %s; every cell meets it", format(tr$tau)))
x2 <- x; big <- which(x2$rate_id == "r1" & x2$interval_days == 70)[1:3]; x2$T1[big] <- c(30, 31.234, 40)
x2$default_status[which(x2$rate_id == "lit3")[1:2]] <- "error"; x2$status[which(x2$rate_id == "lit4")[1]] <- "error"
tr2 <- kn_d5_cal_tau(x2)
c2 <- tr2$cells[tr2$cells$cell == "C1r" & tr2$cells$interval_days == 70, ]
ok(tr2$tau == 31.3 && c2$a == 1L && c2$count <= c2$a && sum(tr2$cells$default_error) == 2L * 2L && sum(tr2$cells$failed[tr2$cells$cell == "C1"]) == 1L,
   sprintf("tau follows the binding cell (C1r 70 days: n %d, a %d, second largest 31.234 -> 31.3); default errors leave the count (in C1 and C2); a failed task counts as T1 = Inf", c2$n, c2$a))
x3 <- x; x3$status[which(x3$rate_id == "r1" & x3$interval_days == 26)[1:2]] <- "error"
ok(identical(kn_d5_cal_tau(x3)$status, "not calibratable") && is.infinite(kn_d5_cal_tau(x3)$tau), "more failed tasks in a cell than a (C1r, n 50, a 1): tau = Inf, not calibratable")
y <- rbind(mk(form = "T", nu = 5), mk(form = "T", nu = 7), mk(form = "T", nu = 10))
rel <- function(nu, rate, arm, iv, n) { i <- which(y$nu == nu & y$rate_id == rate & y$arm == arm & y$interval_days == iv)[seq_len(n)]; y$n_released[i] <<- 1L }
rel(5, "lit1", "default", 11, 6); rel(7, "lit1", "default", 11, 3)
ny <- kn_d5_cal_nu(y)
y2 <- y; y2$n_released[y2$nu == 7 & y2$rate_id == "r1" & y2$interval_days == 11][1:2] <- 1L; ny2 <- kn_d5_cal_nu(y2)
y3 <- y2; y3$n_released[y3$nu == 10 & y3$rate_id == "r1"][1:20] <- 1L; ny3 <- kn_d5_cal_nu(y3)
ok(identical(ny$nu, 7) && identical(unname(ny$meets), c(FALSE, TRUE, TRUE)) && identical(ny2$nu, 10) && is.na(ny3$nu) && identical(ny3$status, "not calibratable"),
   "nu: the smallest grid value such that it and every larger one meet the target (7; 10 when 7 fails a cell; none when 10 fails)")
# fix round 1 (F5): the constructed cases of log/D7_work/check_F5.R
mk7 <- function(form, variant, nu, n_per = 20L) {
  g <- expand.grid(k = seq_len(n_per), rate_id = c("r1", "lit1", "lit2", "lit3", "lit4"), interval_days = c(11, 26, 70), arm0 = c("default", "oracle"), stringsAsFactors = FALSE)
  g <- g[!(g$rate_id == "r1" & g$arm0 == "oracle"), ]
  data.frame(dataset_id = paste(g$rate_id, g$interval_days, g$k, sep = "_"), form = form, variant = variant, nu = nu,
             arm = ifelse(g$rate_id == "r1", "both", g$arm0), rate_id = g$rate_id, interval_days = g$interval_days, depth = 1, generator = "g", group = "ctrl",
             default_status = "ok", status = "ok", T1 = 1, n_released = 0L, stringsAsFactors = FALSE)
}
xt7 <- do.call(rbind, lapply(c(5, 7, 10), function(nu) mk7("T", paste0("L2-T-nu", nu), nu)))
xs7 <- mk7("S", "L2-S-cal", NA_real_); i7 <- which(xs7$rate_id == "r1" & xs7$interval_days == 11); xs7$T1[i7[1]] <- 15.3 + 1e-11
t7b <- kn_d5_cal_tau(xt7); t7d <- kn_d5_cal_tau(xs7); n7 <- kn_d5_cal_nu(xt7)
exp7 <- unique(paste(xs7$dataset_id, xs7$arm, sep = "|"))
rec_ok <- data.frame(gate_ok = TRUE, build_ok = TRUE, args_ok = TRUE)
pb7 <- kn_d5_cal_freeze_problems(xt7, t7b, n7, exp7, rec_ok, data.frame(nu = c(5, 7, 10), cell = "x", arm = "default", item = "i", value = 1), list(n = 1L, differ = 0L))
x7all <- rbind(xs7, xt7)
pd7 <- kn_d5_cal_freeze_problems(x7all, t7d, kn_d5_cal_nu(x7all), exp7, rec_ok, data.frame(nu = c(5, 7, 10), cell = "x", arm = "default", item = "i", value = 1), list(n = 1L, differ = 0L))
xs7c <- xs7; xs7c$default_status[xs7c$rate_id == "lit1" & xs7c$arm == "oracle"] <- "error"
t7c <- kn_d5_cal_tau(xs7c)
pc7 <- kn_d5_cal_freeze_problems(rbind(xs7c, xt7), t7c, kn_d5_cal_nu(rbind(xs7c, xt7)), exp7, rec_ok, NULL, list(n = 1L, differ = 0L))
ok(any(grepl("no row of L2-S-cal", pb7)) && t7d$tau == 15.4 && all(t7d$cells$meets) && !length(pd7) && t7c$empty_cells == 1L &&
   any(grepl("L2-S: 1 cells without", pc7)) && any(grepl("no N-d table", pc7)) && identical(kn_d5_round_up(15.3 + 1e-11), 15.4) && identical(kn_d5_round_up(14.2), 14.2),
   sprintf("D7's cases: (b) a table without L2-S rows is refused; (d) raw 15.3 + 1e-11 freezes tau %s and every cell meets it; (c) an empty cell (C2 lit1 oracle) is refused; no --nd is refused", format(t7d$tau)))
pa <- data.frame(karyotype = c("a", "b"), fitness = c(0.1, NA), sd = c(0.01, 0.02)); pb <- pa[2:1, ]
ok(kn_d5_free_same(pa, pb) && !kn_d5_free_same(pa, transform(pa, fitness = c(0.1 + 1e-15, NA))) && !kn_d5_free_same(pa, pa[1, ]), "the free check: the same karyotypes and exactly the same fitness and sd")
lg <- kn_d5_cal_long(tr, ny, list(kn_d5_cal_by(rbind(x, y), "depth", tr$tau)), kn_d5_cal_tau(x, main_rates = c("lit1", "lit2", "lit3")), NULL, list(n = 10L, differ = 0L))
ok(sum(lg$section == "frozen") == 2L && identical(lg$value[lg$section == "frozen" & lg$form == "T"], "7") && any(lg$item == "tau_without_lit4") && any(lg$item == "N-d") &&
   identical(lg$status[lg$item == "free_check_8.1_item5"], "PASS"), "the long table: two frozen rows, cells, beside (tau without lit4, N-d not computed here), the free check")
# the reader end to end on a constructed table and records (made-up ids; KN_RUN2_OUT a temporary root)
croot <- file.path(tmp_out, "run2_cal"); ctab <- file.path(tdir, "tasks_d5_cal_test.tsv")
cds <- data.frame(dataset_id = sprintf("tst__d%03d__T2-i%d-d2", 1:60, rep(1:3, 20)), population_id = sprintf("tst__p%03d", 1:60), base_seed = 1L, condition_id = rep(c("G-w0p2", "N-flat"), 30),
                  set = "M-G controls", split = "development", cutoff_day = 0, generator = "abm_karst", design_id = "T2", rate_id = rep(c("r1", "lit1", "lit2", "lit3", "lit4"), each = 12),
                  n_tp = 2L, beta_own = 0, stringsAsFactors = FALSE)
cds$beta_own <- KR2$beta_levels[cds$rate_id]
mkrow <- function(d, purpose, arm, v) { if (!nrow(d)) return(NULL); z <- kn_run2_rows(d, "fit", purpose, "karst", arm, v); z$interval_days <- c(11, 26, 70)[as.integer(sub(".*-i([0-9])-.*", "\\1", z$dataset_id))]; z$depth <- 220; z$group <- km_group_of(z$condition_id); z }
both <- function(v, p) list(mkrow(cds, p, "default", v), mkrow(cds[cds$rate_id != "r1", ], p, "oracle", v))
ct <- kn_run2_finish(c(both("L2-S-cal", "CAL-S"), unlist(lapply(paste0("L2-T-nu", c(5, 7, 10)), both, p = "CAL-T"), recursive = FALSE)))
kn_run2_write_tsv(ct, ctab)
pred <- data.frame(karyotype = c("k1", "k2"), fitness = c(0.01, -0.02), sd = c(0.1, 0.2), stringsAsFactors = FALSE)
put <- function(row, rec, status) { f <- kn_run2_out_file(croot, row); dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE); saveRDS(rec, f)
  writeLines(c("item\tvalue", paste0("status\t", status)), paste0(f, ".run.tsv")) }
set.seed(112)
for (i in seq_len(nrow(ct))) {
  r <- ct[i, ]
  d_id <- kn_run2_fit_id_for(r$dataset_id, "karst", if (r$arm == "both") "default" else r$arm, "default", r$rate_id)
  put(list(kind = "fit", method = "karst", rate_id = r$rate_id, row_id = d_id), list(status = "ok", prediction = pred), "ok")
  l2 <- if (r$variant == "L2-S-cal") list(form = "S", T1 = stats::rexp(1, 1), dof1 = 2L, n_moved = 0L, stages = data.frame(status = "ok")) else
    list(form = "T", n_released = as.integer(r$variant == "L2-T-nu5" && i %% 7L == 0L), r_max = 1, released = integer(0))
  put(r, list(status = "ok", prediction = pred, extra = list(l2 = l2)), "ok")
}
outc <- file.path(tmp_out, "cal_out")
rc <- child("R/kn_d5_calibration.R", c("analyse", "--table", ctab, "--out", outc), out_root = croot)
cells_T <- if (file.exists(file.path(outc, "d5_calibration_cells_T.tsv"))) utils::read.delim(file.path(outc, "d5_calibration_cells_T.tsv")) else NULL
ok(rc$status == 0L && any(grepl("FREE CHECK PASS", rc$out)) && any(grepl("^L2-S: tau 14.1 \\(calibrated", rc$out)) && !is.null(cells_T) && nrow(cells_T) == 3L * 18L,
   sprintf("analyse on a constructed table (%d rows) and records: the free check passes, tau 14.1, the cells of each nu", nrow(ct)))
# fix round 1 (F4, F5): freeze on this constructed table is refused (not the production table, its rows are not the null set)
nd_file <- file.path(tmp_out, "nd_test.tsv")
utils::write.table(data.frame(nu = c(5, 7, 10), cell = "ctrl+flat", arm = "default", item = "edge_rmse_ratio_d1", value = 1), nd_file, sep = "\t", quote = FALSE, row.names = FALSE)
rf0 <- child("R/kn_d5_calibration.R", c("freeze", "--table", ctab), out_root = croot, env = paste0("KN_D5_DESIGN_ROOT=", file.path(tmp_out, "freeze_root")))
rfs <- child("R/kn_d5_calibration.R", c("freeze", "--table", ctab, "--nd", nd_file, "--out", file.path(tmp_out, "cal_out2")), out_root = croot, env = paste0("KN_D5_DESIGN_ROOT=", file.path(tmp_out, "freeze_root")))
ok(rf0$status == 1L && any(grepl("needs --table FILE and --nd FILE", rf0$out)) && rfs$status == 1L && any(grepl("FREEZE REFUSED: the table is not tasks_d5_cal.tsv", rfs$out)) &&
   any(grepl("FREEZE REFUSED: the rows of L2-S-cal are not the expected 2160", rfs$out)) && any(grepl("did not run under a passed identity gate", rfs$out)) &&
   !file.exists(file.path(tmp_out, "freeze_root", KD5$calibration_file)),
   "freeze without --nd is refused; on a constructed table it is refused (not the manifest's tasks_d5_cal.tsv, rows not the null set, records without the gate); nothing written")
# the freeze on the production calibration table (R/kn_d5_make_tables.R cal) with constructed records for all 8,640 rows
pdir <- file.path(tmp_out, "tables11"); r_cal <- child("R/kn_d5_make_tables.R", c("cal", "--out", pdir))
pt <- kn_dev_rows(utils::read.delim(file.path(pdir, "tasks_d5_cal.tsv"), stringsAsFactors = FALSE))
proot <- file.path(tmp_out, "run2_cal_full")
gate_l2 <- kn_d2_gate_entry(kn_d2_gate_read(file.path(study, KD5$gate)), "l2_build_sha256")
put2 <- function(row, rec, status) { f <- kn_run2_out_file(proot, row); saveRDS(rec, f); writeLines(c("item\tvalue", paste0("status\t", status)), paste0(f, ".run.tsv")) }
for (rt in unique(pt$rate_id)) dir.create(file.path(proot, "fits", "karst", rt), recursive = TRUE, showWarnings = FALSE)
set.seed(113)
for (i in seq_len(nrow(pt))) {
  r <- pt[i, ]
  if (r$variant == "L2-S-cal") put2(list(kind = "fit", method = "karst", rate_id = r$rate_id, row_id = kn_run2_fit_id_for(r$dataset_id, "karst", if (r$arm == "both") "default" else r$arm, "default", r$rate_id)),
                                   list(status = "ok", prediction = pred), "ok")
  nu_i <- if (r$variant == "L2-S-cal") NA_real_ else as.numeric(sub("^L2-T-nu", "", r$variant))
  l2 <- if (r$variant == "L2-S-cal") list(form = "S", tau = Inf, max = 1L, T1 = stats::rexp(1, 1), dof1 = 2L, n_moved = 0L, stages = data.frame(status = "ok")) else
    list(form = "T", nu = nu_i, n_released = as.integer(stats::runif(1) < 0.004 * (10 - nu_i)), r_max = 1, released = integer(0))
  put2(r, list(status = "ok", variant = r$variant, prediction = pred, extra = list(l2 = l2, identity_gate = list(verdict = "PASS"), build_sha256 = gate_l2)), "ok")
}
froot <- file.path(tmp_out, "freeze_root_full")
rff <- child("R/kn_d5_calibration.R", c("freeze", "--table", file.path(pdir, "tasks_d5_cal.tsv"), "--nd", nd_file, "--out", file.path(tmp_out, "cal_full")), out_root = proot,
             env = paste0("KN_D5_DESIGN_ROOT=", froot))
.kn_d5_cache$frozen <- NULL
fzr <- if (file.exists(file.path(froot, KD5$calibration_file))) kn_d5_frozen(study = froot) else NULL; .kn_d5_cache$frozen <- NULL
lgf <- if (file.exists(file.path(froot, KD5$calibration_file))) utils::read.delim(file.path(froot, KD5$calibration_file), stringsAsFactors = FALSE) else NULL
rff2 <- child("R/kn_d5_calibration.R", c("freeze", "--table", file.path(pdir, "tasks_d5_cal.tsv"), "--nd", nd_file, "--out", file.path(tmp_out, "cal_full2")), out_root = proot,
              env = paste0("KN_D5_DESIGN_ROOT=", froot))
ok(r_cal$status == 0L && nrow(pt) == 8640L && rff$status == 0L && any(grepl("^FROZEN", rff$out)) && !is.null(fzr) && identical(fzr$tau_status, "calibrated") &&
   fzr$tau >= 14.1 && identical(fzr$nu_status, "calibrated") && sum(grepl("^N-d nu", lgf$item)) == 3L && file.exists(file.path(froot, "design", "D5_L2_CALIBRATION.md")) &&
   rff2$status == 1L && any(grepl("never overwritten", rff2$out)),
   sprintf("freeze on the production table (8,640 rows, constructed records under the gate's build %s): tau %s, nu %s, the N-d rows in the file; a second freeze is refused",
           substr(gate_l2, 1L, 8L), format(fzr$tau), format(fzr$nu)))
# three defective records: no passed gate, another build, another threshold; the freeze names each and writes nothing
sv <- pt[pt$variant == "L2-S-cal", ][1:3, ]
l2s <- list(form = "S", tau = Inf, max = 1L, T1 = 0.5, dof1 = 2L, n_moved = 0L, stages = data.frame(status = "ok"))
put2(sv[1, ], list(status = "ok", variant = sv$variant[1], prediction = pred, extra = list(l2 = l2s, identity_gate = list(verdict = "identity job"), build_sha256 = gate_l2)), "ok")
put2(sv[2, ], list(status = "ok", variant = sv$variant[2], prediction = pred, extra = list(l2 = l2s, identity_gate = list(verdict = "PASS"), build_sha256 = strrep("0", 64L))), "ok")
put2(sv[3, ], list(status = "ok", variant = sv$variant[3], prediction = pred, extra = list(l2 = modifyList(l2s, list(tau = 14.1, max = 3L)), identity_gate = list(verdict = "PASS"), build_sha256 = gate_l2)), "ok")
rfd <- child("R/kn_d5_calibration.R", c("freeze", "--table", file.path(pdir, "tasks_d5_cal.tsv"), "--nd", nd_file, "--out", file.path(tmp_out, "cal_full3")), out_root = proot,
             env = paste0("KN_D5_DESIGN_ROOT=", file.path(tmp_out, "freeze_root_bad")))
ok(rfd$status == 1L && any(grepl("1 L2 records did not run under a passed identity gate", rfd$out)) && any(grepl("1 L2 records name another build", rfd$out)) &&
   any(grepl("1 L2 records were made with other arguments", rfd$out)) && !file.exists(file.path(tmp_out, "freeze_root_bad", KD5$calibration_file)),
   "a record without a passed gate, one of another build and one made with another threshold each stop the freeze; nothing written")
bad <- ct[ct$variant == "L2-S-cal", ][1, ]
put(bad, list(status = "ok", prediction = transform(pred, fitness = fitness + 1e-12), extra = list(l2 = list(form = "S", T1 = 1, dof1 = 2L, n_moved = 0L, stages = data.frame(status = "ok")))), "ok")
rb <- child("R/kn_d5_calibration.R", c("analyse", "--table", ctab, "--out", file.path(tmp_out, "cal_out4")), out_root = croot)
file.remove(kn_run2_out_file(croot, ct[ct$variant == "L2-S-cal", ][2, ]))
rm_ <- child("R/kn_d5_calibration.R", c("analyse", "--table", ctab, "--out", file.path(tmp_out, "cal_out5")), out_root = croot)
ok(rb$status == 1L && any(grepl("FREE CHECK FAIL", rb$out)) && rm_$status == 1L && any(grepl("missing", rm_$out)),
   "a prediction that differs by 1e-12 fails the free check (exit 1, nothing frozen); a missing record stops a full analysis")
}

if (12L %in% sections) {
cat("== 12. the modes check ==\n")
fd <- f_single; ft <- fit2(chromosome_prior = "student", chromosome_df = 5); fsx <- fit2(chromosome_screen = list(threshold = 1e-300, max = 1))
md <- kn_d5_modes_check(fd, "test_default", seed = kn_run2_seed("test|modes|default"))
mt <- kn_d5_modes_check(ft, "test_T", seed = kn_run2_seed("test|modes|T"))
ms <- kn_d5_modes_check(fsx, "test_S", seed = kn_run2_seed("test|modes|S"))
nw <- function(m) sum(startsWith(m$starts$type, "wide"))
ok(nw(md) == 5L && nw(mt) == 5L && nw(ms) == 5L && nrow(md$starts) == 45L && identical(md$starts$type[41:45], c("wide", paste0("wide_", md$l2_starts$taken))) &&
   !any(fsx$settings$driver_chromosomes %in% ms$l2_starts$taken) && isTRUE(md$stored$self_return) && md$relative_check < 1e-8,
   sprintf("40 + 5 starts for the default, L2-T and L2-S fits; wide_j on the 4 largest R_j outside group 3 (default: %s; L2-S without %s); the stored mode returns to itself",
           paste(md$l2_starts$taken, collapse = ","), paste(fsx$settings$driver_chromosomes, collapse = ",")))
u0 <- md$u0; coef_at <- which(md$latent_names == "coef"); j <- md$l2_starts$taken[[1L]]
ok(isTRUE(md$l2_starts$wide$grad < 1e-4) && md$l2_starts$wide$dist_stored > 0, sprintf("the wide start is the inner mode at scales 0.5 (gradient %.1e, distance from the stored mode %.3f)", md$l2_starts$wide$grad, md$l2_starts$wide$dist_stored))
# the class rule against the multi-mode study's own script (run unchanged in a temporary folder on these three results)
an <- normalizePath(file.path(study, "..", "multimode_20261204_1520", "R", "analyse.R"))
if (file.exists(an) && identical(kn_d2_file_sha256(an), "718b85b1ec2a6266a5e4464e32829373d68292b19f5de6159d57432ee5beb8db")) {
  adir <- file.path(tmp_out, "analyse"); dir.create(file.path(adir, "results"), recursive = TRUE, showWarnings = FALSE)
  for (m in list(md, mt, ms)) { m$seconds_total <- 1; saveRDS(m, file.path(adir, "results", paste0(m$id, ".rds"))) }   # as the study's task.R records it
  o <- suppressWarnings(system2("bash", c("-c", shQuote(sprintf("cd %s && Rscript --vanilla %s results", shQuote(adir), shQuote(an)))), stdout = TRUE, stderr = TRUE))
  ref <- utils::read.delim(file.path(adir, "report", "fits.tsv"), stringsAsFactors = FALSE)
  mine <- do.call(rbind, lapply(list(md, mt, ms), function(m) { m$seconds_total <- 1; kn_d5_modes_class(m) }))
  ref <- ref[match(mine$id, ref$id), ]
  cols <- c("class", "stored_flat", "self_return", "undetermined", "other_modes", "starts_to_stored", "reference")
  ok(all(vapply(cols, function(k) identical(as.character(mine[[k]]), as.character(ref[[k]])), NA)),
     sprintf("kn_d5_modes_class = the multi-mode study's R/analyse.R (sha256 718b85b1..., run unchanged) on %s (classes %s)", paste(cols, collapse = ", "), paste(mine$class, collapse = ", ")))
} else cat("SKIP the class rule against analyse.R: the script is not at its place or has another sha256\n")
vx <- data.frame(dataset_id = rep(sprintf("d%02d", 1:20), 2), arm = "default", form = rep(c("default", "T"), each = 20), failed = FALSE,
                 class = c(rep("single", 20), rep("single", 19), "comparable"), stored_flat = c(rep(FALSE, 20), rep(TRUE, 2), rep(FALSE, 18)), stringsAsFactors = FALSE)
vd <- kn_d5_modes_verdict(vx)
vx2 <- vx; vx2$failed[1:15] <- TRUE; vd2 <- kn_d5_modes_verdict(vx2)
ok(vd$peaks_difference[vd$arm == "default"] == 0.05 && !vd$peaks_pass[vd$arm == "default"] && vd$flat_difference[vd$arm == "default"] == 0.1 &&
   identical(vd$verdict[vd$arm == "default"], "fail") && identical(vd2$verdict[vd2$arm == "default"], "not evaluable"),
   "the verdict: share of better or comparable peaks form - default <= 0.03 and of flat stored modes <= 0.05, paired on data sets; more than 14 failures: not evaluable")
# the reader on constructed modes records
mroot <- file.path(tmp_out, "run2_modes"); mtab <- file.path(tdir, "tasks_d5_modes_test.tsv")
mds <- cds[1:4, ]
mt_tab <- kn_run2_finish(list(mkrow(mds, "D8-modes", "default", "MM-default"), mkrow(mds[mds$rate_id != "r1", ], "D8-modes", "oracle", "MM-default"),
                              mkrow(mds, "D8-modes", "default", "MM-L2-T-nu5"), mkrow(mds[mds$rate_id != "r1", ], "D8-modes", "oracle", "MM-L2-T-nu5")))
kn_run2_write_tsv(mt_tab, mtab)
for (i in seq_len(nrow(mt_tab))) { r <- mt_tab[i, ]; put2 <- if (r$variant == "MM-default") md else mt; f <- kn_run2_out_file(mroot, r); dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE)
  saveRDS(list(status = "ok", extra = list(modes = put2)), f); writeLines(c("item\tvalue", "status\tok"), paste0(f, ".run.tsv")) }
mo <- file.path(tmp_out, "modes_out")
rmo <- child("R/kn_d5_modes_analyse.R", c("--default", mtab, "--forms", file.path(tmp_out, "none.tsv"), "--out", mo), out_root = mroot)
vt <- if (file.exists(file.path(mo, "d5_modes_verdict.tsv"))) utils::read.delim(file.path(mo, "d5_modes_verdict.tsv"), stringsAsFactors = FALSE, colClasses = c(form = "character")) else NULL
ok(rmo$status == 0L && !is.null(vt) && nrow(vt) == 2L && all(vt$compared == 4L) && all(vt$form == "T"),
   "the modes reader on constructed records: one verdict row per arm (r1's \"both\" record in both arms), 4 data sets compared")
}

if (13L %in% sections) {
cat("== 13. the HPC wrappers on the Mac (fix round 1: F1 floors, F6 refusals) ==\n")
wdir <- file.path(tmp_out, "wrappers"); dir.create(wdir, showWarnings = FALSE)
env_file <- function(name, group, memt) { f <- file.path(wdir, name); writeLines(c("KN_KIND=fit", "KN_METHOD=karst", "KN_TABLE=results/run2/tables/tasks_d5_cal.tsv",
  paste0("KN_GROUP=", group), "KN_TASKS=1-10", "KN_N_TASKS=10", paste0("KN_MEM=", memt), "KN_TIME=12:00:00", "KN_CPU_HOURS=1.0", "KN_VERDICT=ok", "KN_BASIS=pilot"), f); f }
fl <- function(rep_file, modes) {
  o <- suppressWarnings(system2("bash", c("-c", shQuote(sprintf("source %s && d5_floor_report %s %d %s", shQuote(file.path(study, "hpc", "d5_floor.sh")), shQuote(rep_file), modes,
                                                          shQuote(file.path(wdir, "raised.env"))))), stdout = TRUE, stderr = TRUE))
  list(status = if (is.null(attr(o, "status"))) 0L else attr(o, "status"), out = o)
}
memof <- function(f) sub("^KN_MEM=", "", grep("^KN_MEM=", readLines(f), value = TRUE))
a1 <- fl(env_file("lit3.env", "fit|karst|oracle|lit3", "8G"), 0L); m1 <- memof(a1$out[1L])
a2 <- fl(env_file("lit3m.env", "fit|karst|oracle|lit3", "8G"), 1L); m2 <- memof(a2$out[1L])
a3 <- fl(env_file("lit4.env", "fit|karst|default|lit4", "64G"), 0L)
a4 <- fl(env_file("r1.env", "fit|karst|both|r1", "4G"), 1L); m4 <- memof(a4$out[1L])
a5 <- fl(env_file("norate.env", "fit|karst|oracle", "8G"), 0L)
a6 <- fl(env_file("lit1.env", "fit|karst|default|lit1", "4G"), 0L); m6 <- memof(a6$out[1L])
ok(a1$status == 0L && m1 == "16G" && a2$status == 0L && m2 == "32G" && a3$status == 0L && identical(a3$out[1L], file.path(wdir, "lit4.env")) && memof(a3$out[1L]) == "64G" &&
   m4 == "8G" && a5$status == 1L && any(grepl("exactly one rate", a5$out)) && m6 == "8G" && any(grepl("raised from 4G to the floor 8G", readLines(file.path(wdir, "raised.env")))),
   "floors of note 8.5 (hpc/d5_floor.sh): lit3 8G -> 16G, a modes table lit3 -> 32G, r1 modes 4G -> 8G, lit1 4G -> 8G; 64G at lit4 stays; a group without one rate is refused")
f6 <- vapply(c("KN_D5_IDENTITY_JOB=1", "APPTAINERENV_KN_D5_IDENTITY_JOB=1", "SINGULARITYENV_KN_D5_IDENTITY_JOB=1"), function(e) {
  # this process runs with KN_D5_IDENTITY_JOB=1 (the tests' gate switch): the child gets exactly one of the three variables
  run <- function(script, a) suppressWarnings(system2("env", c("-u", "KN_D5_IDENTITY_JOB", "-u", "APPTAINERENV_KN_D5_IDENTITY_JOB", "-u", "SINGULARITYENV_KN_D5_IDENTITY_JOB",
                                                                e, "bash", file.path(study, "hpc", script), a), stdout = TRUE, stderr = TRUE))
  o1 <- run("d5_submit.sh", c("pilot", "cal-S")); o2 <- run("d5_job_submit.sh", c("tables", "--", "cal"))
  v <- sub("=1$", "", e)
  identical(attr(o1, "status"), 1L) && identical(attr(o2, "status"), 1L) && any(grepl(paste0("refused: ", v, " is set"), o1)) && any(grepl(paste0("refused: ", v, " is set"), o2))
}, NA)
ok(all(f6), "F6: hpc/d5_submit.sh and hpc/d5_job_submit.sh refuse when KN_D5_IDENTITY_JOB (or its APPTAINERENV_ / SINGULARITYENV_ form) is set")
}

cat(sprintf("\n%d passed, %d failed\n", n_ok, fails))
cat(if (fails == 0L) "D5 TESTS PASS\n" else "D5 TESTS FAIL\n")
quit(status = if (fails == 0L) 0L else 1L)
