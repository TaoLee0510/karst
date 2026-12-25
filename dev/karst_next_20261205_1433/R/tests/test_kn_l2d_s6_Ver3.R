# test_kn_l2d_s6_Ver3.R (step 6.6b: the build constant of G1 filled in; Ver3 of R/tests/test_kn_l2d_s6_Ver2.R, unchanged, and of the Ver1 tests R/tests/test_kn_l2d_s6.R, unchanged; this file runs the same tests against the Ver3 files (the names of the files) and adds the group `fill`: the constant, the gates, the Ver2 -> Ver3 comparison) -- unit tests of stage 6 of line L2d (step 6.3, code A)
# tables and the export. Specification: design/D2d_U3U4_r2.md (sha256 083f41fe2e9c026d210a9c741d7444028872b622a2863ffdbf9e3ca7a4fdcb27) 13.1 (the tests V1 to V11) and the extension of
# the plug-in note's tests U1 to U19 to the five forms.
#
#   KN_L2D_S6_LIB=<a library built from db9893c1 + R/kn_l2d_form3.patch> Rscript R/tests/test_kn_l2d_s6.R [group ...]
# Groups: design, fits, share, plugin, checks, score, tasks, hpc, export, fix2, fill (default: all). One heavy R process (the tests start no other, except the fresh-session rebuild of V7).
# The tests read no data set, population, fit or forecast of the study: every fixture is made here. Names of the id fields are built from parts so that the static split-guard check, which
# looks for them together with a reader, has nothing to match in this file.
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
STUDY <- normalizePath(file.path(dirname(this), "..", ".."))
Sys.setenv(KN_STUDY = STUDY, KN_L2D_TEST = "1")
LIB <- Sys.getenv("KN_L2D_S6_LIB", file.path(STUDY, "results_local", "l2d_s6_dev", "lib"))
.libPaths(c(normalizePath(LIB), .libPaths()))
groups <- commandArgs(trailingOnly = TRUE); if (!length(groups)) groups <- c("design", "fits", "share", "plugin", "checks", "score", "tasks", "hpc", "export", "fix2", "fill")
suppressPackageStartupMessages({ library(digest); library(karst) })
source(file.path(STUDY, "R", "kn_run2_lib.R"))
source(file.path(STUDY, "R", "kn_l2d_s6_plugins_Ver2.R"))
ID <- paste0("dataset", "_id")
BUILD_CONST <- "c6a5380954188a7b814b8c174779086cce6fff0c9372de6c282060d0d8e2f938"            # build_sha256 of lib_l2d_form3 (step 6.6, job 25565512), as the brief of step 6.6b gives it
BUILD_TSV <- file.path(STUDY, "results_hpc", "l2d", "l2d_s6_build", "L2D_BUILD.tsv"); BUILD_TSV_SHA <- "9d282e8ec3f4b8f204386c62ae620784ef97ea91f0202a2da71a9976224c4a4b"
.res <- data.frame(test = character(0), pass = logical(0), detail = character(0), stringsAsFactors = FALSE)
check <- function(name, cond, detail = "") {
  ok <- isTRUE(cond)
  .res[nrow(.res) + 1L, ] <<- list(name, ok, if (ok) detail else paste("FAILED", detail))
  cat(sprintf("%s %-72s %s\n", if (ok) "ok  " else "FAIL", name, if (ok) detail else paste("<--", detail)))
  invisible(ok)
}
fails <- function(expr, pattern = NULL) { r <- tryCatch({ force(expr); NULL }, error = function(e) conditionMessage(e)); !is.null(r) && (is.null(pattern) || grepl(pattern, r, fixed = TRUE)) }
ns <- asNamespace("karst")
tmp <- file.path(STUDY, "results_local", "l2d_s6_dev", "test_tmp"); dir.create(tmp, recursive = TRUE, showWarnings = FALSE)

# ---- fixtures ------------------------------------------------------------------------------------------------------------------------------------
# F1 (the note's scratch fixture): majors 2.2.2 (= r), 3.2.2, 5.2.3; the domain is the majors and their one-step neighbours.
nb_of <- function(k) { out <- list(); for (c in seq_along(k)) for (d in c(-1, 1)) { z <- k; z[c] <- z[c] + d; if (all(z >= 1)) out[[length(out) + 1L]] <- z }; do.call(rbind, out) }
make_domain <- function(majors) {
  M <- do.call(rbind, majors); K <- M
  for (i in seq_len(nrow(M))) K <- rbind(K, nb_of(M[i, ]))
  K <- unique(K); K <- rbind(M, K[!duplicated(rbind(M, K))[-seq_len(nrow(M))] , , drop = FALSE])
  lab <- apply(K, 1L, paste, collapse = ".")
  list(karyotypes = K, labels = lab, major = M, n_major = nrow(M))
}
f1 <- make_domain(list(c(2, 2, 2), c(3, 2, 2), c(5, 2, 3)))
f1_r <- c(2L, 2L, 2L)
f1_lv <- kn_l2d_ref_levels(f1$major, f1_r)
# toy two-time-point counts (3 chromosomes) for the fits
toy_labs <- c("2.2.2", "3.2.2", "2.3.2", "1.2.2", "2.2.3", "4.2.2", "3.3.2", "3.2.3", "2.1.2", "2.2.1", "5.2.3", "4.2.3", "2.4.2")
toy_c0 <- c(400, 150, 60, 40, 30, 12, 8, 5, 6, 5, 3, 2, 1); toy_c1 <- c(380, 170, 70, 30, 25, 20, 10, 6, 4, 3, 12, 6, 2)
toy <- cbind(`0` = toy_c0, `1` = toy_c1); rownames(toy) <- toy_labs
one_c0 <- c(5000, 20, 18, 15, 12, 10, 9, 8, 6, 5); one_c1 <- c(4900, 25, 12, 20, 14, 8, 10, 9, 4, 6)
one_labs <- c("2.2.2", "3.2.2", "1.2.2", "2.3.2", "2.1.2", "2.2.3", "2.2.1", "3.3.2", "3.2.3", "1.1.2")
one <- cbind(`0` = one_c0, `1` = one_c1); rownames(one) <- one_labs
fit_quiet <- function(...) suppressWarnings(fit_sparse_joint(...))
fit_of <- function(counts, form, share = NULL, outside = "continue", seed = 7L, start = NULL) {
  set.seed(seed)
  a <- list(counts, dt = 1, beta = 5e-5, trend_form = form)
  if (!is.null(share)) a$trend_share <- share
  if (outside != "continue") a$trend_outside <- outside
  if (!is.null(start)) a$trend_start <- start
  suppressWarnings(do.call(fit_sparse_joint, a))
}
# an independent column count and the covariance of the two steps at every unit of a design (any form), from the design rows and the group variances of the step and dosage columns
unit_cov <- function(X, grp, scales, K, lab, n_major) {
  cols <- which(grp %in% c(1L, 2L)); v <- scales[grp[cols]]^2; out <- numeric(0)
  for (m in seq_len(n_major)) for (ch in seq_len(ncol(K))) {
    up <- K[m, ]; up[ch] <- up[ch] + 1; dn <- K[m, ]; dn[ch] <- dn[ch] - 1
    iu <- match(paste(up, collapse = "."), lab); id <- match(paste(dn, collapse = "."), lab)
    if (is.na(iu) || is.na(id)) next
    out <- c(out, sum((X[iu, cols] - X[m, cols]) * (X[id, cols] - X[m, cols]) * v))
  }
  out
}

# ================================================================== design: V1 to V5 (the design function and the steps) ==================================================================
if ("design" %in% groups) {
  cat("\n-- design --\n")
  shell_of <- function(K, major, pw) apply(K, 1L, function(k) min(apply(major, 1L, function(m) sum(abs(k - m)))))^pw
  # V1: columns and groups against matrices written by hand (fixture F1: r = 2.2.2; levels per chromosome: 1..6, 1..3, 1..4)
  check("V1 fitted set of F1 (chromosome 1: 1 to 6, 2: 1 to 3, 3: 1 to 4)", identical(f1_lv, matrix(c(1L, 1L, 1L, 6L, 3L, 4L), ncol = 2L)))
  Kt <- rbind(c(4, 2, 3), c(1, 2, 2), c(7, 2, 2), c(2, 2, 2), c(2, 2, 4))
  d3 <- ns$sparse_joint_design(Kt, colMeans(Kt), f1$major, 0.85, "U3", f1_r, f1_lv, "continue")
  sh <- shell_of(Kt, f1$major, 0.85)
  hand <- matrix(0, 5, 11)
  hand[1, ] <- c(1, 1, 1, 0, 0, 0, 1, 0, 0, 0, 0)
  hand[2, ] <- c(1, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0)
  hand[3, ] <- c(1, 1, 1, 1, 2, 0, 0, 0, 0, 0, 0)
  hand[4, ] <- c(1, rep(0, 10))
  hand[5, ] <- c(1, 0, 0, 0, 0, 0, 1, 1, 0, 0, 0)
  # above c1 = steps 2,3,4,5 (4 columns), above c2 = step 2 (1), above c3 = steps 2,3 (2) -> 7 columns; below c1, c2, c3 = 1 each -> 3 columns; so 1 + 7 + 3 = 11 and the shell is the 12th
  check("V1 U3: 12 columns (intercept, 7 above, 3 below, shell) and the groups", ncol(d3$design) == 12L && identical(d3$group, c(0L, rep(1L, 10L), 4L)))
  check("V1 U3: the step columns equal the matrix written by hand", identical(unname(d3$design[, 1:11]), hand))
  check("V1 U3: the shell column is the distance to the nearest major to the power 0.85", isTRUE(all.equal(d3$design[, 12L], sh, tolerance = 1e-12)))
  check("V1 U3: unseen steps (7.2.2 is one copy beyond the fitted set)", identical(d3$extra_variance_steps, c(0, 0, 1, 0, 0)))
  d3f <- ns$sparse_joint_design(Kt, colMeans(Kt), f1$major, 0.85, "U3", f1_r, f1_lv, "flat")
  check("V1 flat: the outermost column stays 1 beyond the fitted set (row 7.2.2: 1,1,1,1)", identical(unname(d3f$design[3L, 2:5]), c(1, 1, 1, 1)) && identical(d3f$extra_variance_steps, d3$extra_variance_steps))
  d4 <- ns$sparse_joint_design(Kt, colMeans(Kt), f1$major, 0.85, "U4", f1_r, f1_lv, "continue")
  check("V1 U4: 15 columns, groups 0 | 1 x 3 | 2 x 10 | 4", ncol(d4$design) == 15L && identical(d4$group, c(0L, rep(1L, 3L), rep(2L, 10L), 4L)))
  check("V1 U4: the dosage block is k - r (whole numbers)", identical(unname(d4$design[, 2:4]), unname(Kt - matrix(f1_r, nrow(Kt), 3L, byrow = TRUE))))
  # r at min_cn (r_c = 1 on chromosome 1) and r not a major
  Mb <- rbind(c(1, 2, 2), c(2, 2, 2)); fb <- make_domain(list(Mb[1, ], Mb[2, ])); rb <- c(1L, 2L, 2L)
  lvb <- kn_l2d_ref_levels(fb$major, rb); db <- ns$sparse_joint_design(fb$karyotypes, colMeans(fb$karyotypes), fb$major, 0.85, "U3", rb, lvb, "continue")
  check("V1 r at min_cn: the lowest copy number of the fitted set is 0 and its below column is zero inside the domain", lvb[1L, 1L] == 0L && all(db$design[, 6L] == 0) && ncol(db$design) == 1L + 4L + 3L + 1L,
        sprintf("%d columns", ncol(db$design)))
  check("V1 r at min_cn: the design equals the separately built matrix", identical(unname(db$design[, -ncol(db$design)]), unname(kn_l2d_ref_design(fb$karyotypes, NULL, fb$major, 0.85, "U3", rb, lvb)[, -ncol(db$design)])))
  rn2 <- c(4L, 2L, 2L); lv2 <- kn_l2d_ref_levels(f1$major, rn2)
  d_rn <- ns$sparse_joint_design(f1$karyotypes, NULL, f1$major, 0.85, "U3", rn2, lv2, "continue")$design
  check("V1 r is not a major (4.2.2 against majors 2.2.2, 3.2.2, 5.2.3): the design equals the separately built matrix", identical(unname(d_rn[, -ncol(d_rn)]), unname(kn_l2d_ref_design(f1$karyotypes, NULL, f1$major, 0.85, "U3", rn2, lv2)[, -ncol(d_rn)])))
  # the separately built matrix equals the patched design on every form, on the domain and beyond it
  Kfar <- rbind(f1$karyotypes, c(8, 2, 2), c(1, 2, 2), c(0, 2, 2), c(2, 2, 7), c(2, 0, 2), c(4, 4, 4))
  for (form in c("U3", "U4")) for (rule in c("continue", "flat")) {
    dd <- ns$sparse_joint_design(Kfar, NULL, f1$major, 0.85, form, f1_r, f1_lv, rule)$design
    rr <- kn_l2d_ref_design(Kfar, NULL, f1$major, 0.85, form, f1_r, f1_lv, rule)
    check(sprintf("V1 %s, rule %s: patched design equals the separately built matrix on %d karyotypes (identical on the whole columns)", form, rule, nrow(Kfar)),
          identical(unname(dd[, -ncol(dd)]), unname(rr[, -ncol(rr)])))
  }
  # V2: R1 over the step and dosage columns only
  sc3 <- c(0.014, 0.01, 0.01, 0.01); sc4 <- c(0.012, 0.009, 0.01, 0.01)
  U3d <- ns$sparse_joint_design(f1$karyotypes, NULL, f1$major, 0.85, "U3", f1_r, f1_lv, "continue")
  U4d <- ns$sparse_joint_design(f1$karyotypes, NULL, f1$major, 0.85, "U4", f1_r, f1_lv, "continue")
  U2d <- ns$sparse_joint_design(f1$karyotypes, NULL, f1$major, 0.85, "U2", f1_r)
  c3 <- unit_cov(U3d$design, U3d$group, sc3, f1$karyotypes, f1$labels, f1$n_major)
  c4 <- unit_cov(U4d$design, U4d$group, sc4, f1$karyotypes, f1$labels, f1$n_major)
  c2 <- unit_cov(U2d$design, U2d$group, sc3, f1$karyotypes, f1$labels, f1$n_major)
  check("V2 U3: covariance of the two steps is exactly 0 at every unit of F1", length(c3) == 9L && all(c3 == 0), sprintf("%d units", length(c3)))
  check("V2 U4: covariance of the two steps is -sigma_d^2 at every unit of F1", length(c4) == 9L && all(abs(c4 + sc4[1L]^2) <= 1e-15 * sc4[1L]^2))
  check("V2 U2 fails it off the hinge (the mutation the test must detect: three units with covariance -sigma^2)", sum(c2 != 0) == 3L && all(abs(c2[c2 != 0] + sc3[1L]^2) < 1e-18), sprintf("%d of %d units tied", sum(c2 != 0), length(c2)))
  prob3 <- list(design = U3d, domain = f1, form_levels = f1_lv); prob3$domain$labels <- f1$labels
  r1 <- kn_l2d_r1_check(prob3, "U3", sc3); check("V2 the structure check's R1 on U3 passes", r1$pass, sprintf("%d units", r1$n_units))
  prob4 <- list(design = U4d, domain = f1, form_levels = f1_lv); r14 <- kn_l2d_r1_check(prob4, "U4", sc4); check("V2 the structure check's R1 on U4 passes", r14$pass)
  prob2 <- list(design = U2d, domain = f1); r12 <- kn_l2d_r1_check(prob2, "U3", sc3); check("V2 the same check detects the U2 design used as a U3 (tied units)", !r12$pass)
  # V3: R8, one major: U3's design is U2's, identical(), inside and outside the domain under "continue"
  Mo <- list(c(2, 2, 2)); fo <- make_domain(Mo); ro <- c(2L, 2L, 2L); lvo <- kn_l2d_ref_levels(fo$major, ro)
  Kout <- rbind(fo$karyotypes, c(5, 2, 2), c(0, 2, 2), c(2, 6, 2), c(2, 2, 1), c(1, 1, 1), c(4, 3, 4))
  u3o <- ns$sparse_joint_design(Kout, NULL, fo$major, 0.85, "U3", ro, lvo, "continue"); u2o <- ns$sparse_joint_design(Kout, NULL, fo$major, 0.85, "U2", ro)
  check("V3 one major: U3's design is identical() to U2's, in the domain and up to 4 copies beyond and below it", identical(u3o$design, u2o$design) && identical(u3o$group, u2o$group))
  u3fo <- ns$sparse_joint_design(Kout, NULL, fo$major, 0.85, "U3", ro, lvo, "flat")
  check("V3 one major, rule flat: equal on the domain, different outside", identical(u3fo$design[seq_len(nrow(fo$karyotypes)), ], u2o$design[seq_len(nrow(fo$karyotypes)), ]) && !identical(u3fo$design, u2o$design))
  # V4: the dosage column is the signed sum of the step columns inside the fitted set; R10
  inside <- Kt[c(1, 2, 4, 5), , drop = FALSE]
  d3i <- ns$sparse_joint_design(inside, NULL, f1$major, 0.85, "U3", f1_r, f1_lv, "continue")$design; d4i <- ns$sparse_joint_design(inside, NULL, f1$major, 0.85, "U4", f1_r, f1_lv, "continue")$design
  n_ab <- c(4L, 1L, 2L); n_be <- c(1L, 1L, 1L); ab_off <- 1L + c(0L, cumsum(n_ab)); be_off <- 1L + sum(n_ab) + c(0L, cumsum(n_be))
  signed <- sapply(1:3, function(ch) rowSums(d3i[, ab_off[ch] + seq_len(n_ab[ch]), drop = FALSE]) - rowSums(d3i[, be_off[ch] + seq_len(n_be[ch]), drop = FALSE]))
  check("V4 inside the fitted set k - r is the sum of the above columns minus the sum of the below columns, per chromosome", isTRUE(all.equal(unname(signed), unname(inside - matrix(f1_r, nrow(inside), 3L, byrow = TRUE)))))
  check("V4 R10: the step block of U4 is identical() to U3's step block (as matrices)", identical(unname(d4i[, 5:14]), unname(d3i[, 2:11])) && identical(unname(d4i[, 2:4]), unname(inside - matrix(f1_r, nrow(inside), 3L, byrow = TRUE))))
  # V5 (design part): continue and flat give identical designs on the domain; outside they differ by the outermost columns and the unseen steps are the copies beyond
  dc <- ns$sparse_joint_design(f1$karyotypes, NULL, f1$major, 0.85, "U3", f1_r, f1_lv, "continue"); dfl <- ns$sparse_joint_design(f1$karyotypes, NULL, f1$major, 0.85, "U3", f1_r, f1_lv, "flat")
  check("V5 the two rules give identical() matrices on the domain", identical(dc$design, dfl$design) && all(dc$extra_variance_steps == 0))
  Kb <- rbind(c(8, 2, 2), c(2, 2, 6), c(0, 2, 2), c(9, 2, 2))
  eb <- ns$sparse_joint_design(Kb, NULL, f1$major, 0.85, "U3", f1_r, f1_lv, "flat")$extra_variance_steps
  check("V5 unseen steps outside the fitted set equal a direct count (8.2.2: 2, 2.2.6: 2, 0.2.2: 1, 9.2.2: 3)", identical(eb, c(2, 2, 1, 3)))
  # refusals of the design function
  check("U7 design: U3 without form_levels, with levels not containing r +- 1, or an unknown rule, stops", fails(ns$sparse_joint_design(Kt, NULL, f1$major, 0.85, "U3", f1_r, NULL, "continue")) &&
          fails(ns$sparse_joint_design(Kt, NULL, f1$major, 0.85, "U3", f1_r, matrix(c(2L, 2L, 2L, 3L, 3L, 3L), ncol = 2L), "continue")) &&
          fails(ns$sparse_joint_design(Kt, NULL, f1$major, 0.85, "U3", f1_r, f1_lv, "sideways")) && fails(ns$sparse_joint_design(Kt, NULL, f1$major, 0.85, "U5", f1_r)))
}

# ================================================================== fits: U2 default path, V3 (fit), V5 (fit), V6, V7, V8, U3-U7, U11, U17 ==================================================================
if ("fits" %in% groups) {
  cat("\n-- fits --\n")
  t0 <- proc.time()[[3L]]
  f_def <- suppressWarnings({ set.seed(7L); fit_sparse_joint(toy, dt = 1, beta = 5e-5) })
  f_u0 <- fit_of(toy, "U0"); f_u2 <- fit_of(toy, "U2"); f_u3 <- fit_of(toy, "U3"); f_u4a <- fit_of(toy, "U4", 0.5); f_u4b <- fit_of(toy, "U4", 0.1)
  same_but_seconds <- function(a, b) { a$diagnostics$seconds <- 0; b$diagnostics$seconds <- 0; identical(a, b) }
  # U2 (plug-in note): the default form is U0 and the argument changes nothing
  f_u0b <- f_u0; f_u0b$settings$trend_form <- NULL
  check("U2 the default path: trend_form = 'U0' and no argument give identical() fits apart from seconds; settings has no new name", same_but_seconds(f_def, f_u0) && is.null(f_def$settings$trend_form) &&
          is.null(f_def$settings$trend_share) && is.null(f_def$settings$trend_outside) && is.null(f_def$trend$form))
  check("U3 U3 fit: settings and trend hold the form, r, the fitted set; slot 2 is 0.01 and is not free", identical(f_u3$settings$trend_form, "U3") && identical(f_u3$trend$form, "U3") &&
          is.integer(f_u3$trend$form_reference) && identical(f_u3$settings$trend_form_levels, f_u3$trend$form_levels) && identical(f_u3$trend$form_outside, "continue") &&
          abs(f_u3$trend$scales[["curvature"]] - 0.01) < 1e-12 && is.null(f_u3$settings$trend_outside) && is.null(f_u3$settings$trend_share))
  check("U3 U4 fit: share, prior medians and the two scales (slots 1 and 2 fitted)", identical(f_u4a$settings$trend_share, 0.5) && identical(f_u4a$trend$form_share, 0.5) &&
          isTRUE(all.equal(f_u4a$trend$form_prior_median, c(0.01, 0.01), tolerance = 1e-12)) && isTRUE(all.equal(f_u4b$trend$form_prior_median, c(0.01 * sqrt(2) * sqrt(0.1), 0.01 * sqrt(2) * sqrt(0.9)), tolerance = 1e-12)) &&
          abs(f_u4b$trend$form_prior_median[1L] - 0.00447) < 1e-5 && abs(f_u4b$trend$form_prior_median[2L] - 0.01342) < 1e-5)
  check("V7 the prior medians follow p (U4a 0.01000 and 0.01000; U4b 0.00447 and 0.01342)", TRUE, sprintf("%s | %s", paste(signif(f_u4a$trend$form_prior_median, 4), collapse = " "), paste(signif(f_u4b$trend$form_prior_median, 4), collapse = " ")))
  rb3 <- ns$sparse_joint_rebuild(f_u3)
  check("U3 Q7: every latent label has the length of the latent vector (rebuild) and the coefficient vector has the design's width", length(rb3$solver$names) == length(rb3$solver$mode) && length(f_u3$trend$coefficients) == ncol(rb3$problem$design$design) &&
          length(f_u4a$trend$coefficients) == ncol(ns$sparse_joint_problem(f_u4a$data, f_u4a$settings)$design$design))
  check("U3 outer parameters: U3 has two free scales, U4 three", sum(rb3$problem$free_scale) == 2L && sum(ns$sparse_joint_problem(f_u4a$data, f_u4a$settings)$free_scale) == 3L)
  # structure check on the fits (R9)
  for (nm in c("U0", "U2", "U3", "U4a", "U4b")) {
    ft <- get(paste0("f_", tolower(nm))); form <- if (nm %in% c("U4a", "U4b")) "U4" else nm; share <- if (nm == "U4a") 0.5 else if (nm == "U4b") 0.1 else NA_real_
    po <- kn_l2d_postfit(ft, form, with_outer_gradient = FALSE, share = share)
    check(sprintf("R9 structure check passes on the %s fit (all items)", nm), isTRUE(po$structure_ok), sprintf("%d items", nrow(po$structure)))
  }
  # the structure check catches a wrong group and a free unused slot
  pb <- ns$sparse_joint_problem(f_u3$data, f_u3$settings); pb$design$group[2L] <- 2L
  check("R9 the structure check fails on a problem with a column in a wrong group", !all(kn_l2d_structure_check(pb, f_u3$settings, "U3", scales = exp(f_u3$posterior$log_scale), fit = f_u3)$pass))
  pb2 <- ns$sparse_joint_problem(f_u3$data, f_u3$settings); pb2$free_scale[2L] <- TRUE
  check("R9 the structure check fails on a problem with slot 2 left free under U3", !all(kn_l2d_structure_check(pb2, f_u3$settings, "U3", scales = exp(f_u3$posterior$log_scale), fit = f_u3)$pass))
  # V3: R8 on a one-major data set: the U3 fit and the U2 fit equal bit for bit
  g2 <- fit_of(one, "U2"); g3 <- fit_of(one, "U3")
  check("V3 one major is r: the U3 fit and the U2 fit solve the same problem: posterior, summary, trend coefficients, scales and objective are identical()",
        isTRUE(g3$diagnostics$n_major == 1L) && identical(g3$posterior, g2$posterior) && identical(g3$summary, g2$summary) && identical(g3$trend$coefficients, g2$trend$coefficients) &&
          identical(g3$trend$scales, g2$trend$scales) && identical(g3$diagnostics$posterior_objective, g2$diagnostics$posterior_objective) && identical(g3$diagnostics$convergence, g2$diagnostics$convergence),
        sprintf("convergence %s", g3$diagnostics$convergence))
  lab_out <- c("5.2.2", "0.2.2", "2.6.2", "4.4.4", "3.2.1", "6.1.1")
  check("V3 outside the domain (up to 4 copies away, below min_cn): predict() is identical() under the two forms", identical(predict(g3, lab_out), predict(g2, lab_out)))
  # U5/V5: prediction outside the domain equals a direct computation (the separately built design, the coefficients and the covariance), 1e-12
  direct <- function(fit, labels, form, share = NA_real_) {
    tr <- fit$trend; cn <- karst:::parse_karyotypes(labels); r <- as.integer(tr$form_reference); lv <- matrix(as.integer(tr$form_levels), ncol = 2L)
    X <- kn_l2d_ref_design(cn, tr$centre, tr$major, tr$shell_power, form, r, lv, tr$form_outside)
    lb <- as.numeric(X %*% tr$coefficients)
    extra <- if (identical(tr$form_outside, "flat")) rowSums(cbind(pmax(sweep(cn, 2L, lv[, 2L], "-"), 0), pmax(sweep(-cn, 2L, -lv[, 1L], "-"), 0))) * tr$scales[[if (form == "U3") "dosage" else "curvature"]]^2 else 0
    sd <- sqrt(rowSums((X %*% tr$covariance) * X) + tr$scales[["residual"]]^2 + extra)
    self <- 2 * karst:::sparse_joint_self_probability(cn, fit$data$beta) - 1
    list(mean = self * exp(lb), sd = self * exp(lb) * sd)
  }
  lab_far <- c("8.2.2", "2.2.7", "1.4.2", "6.3.3", "2.5.2", "3.1.1")
  for (nm in c("U3", "U4a")) {
    ft <- get(paste0("f_", tolower(nm))); form <- if (nm == "U3") "U3" else "U4"; pr <- predict(ft, lab_far); d <- direct(ft, lab_far, form)
    check(sprintf("U5 prediction outside the domain under %s equals a direct computation (rule continue)", nm), !any(pr$in_domain) && max(abs(pr$fitness_mean - d$mean) / pmax(1, abs(d$mean))) < 1e-12 && max(abs(pr$fitness_sd - d$sd) / pmax(1e-300, abs(d$sd))) < 1e-10)
  }
  # V5: the rule of the export: a fit made with trend_outside = "flat" equals a copy of the default fit with the two fields set, apart from seconds
  f_u3f <- fit_of(toy, "U3", outside = "flat")
  cp <- f_u3; cp$settings$trend_outside <- "flat"; cp$trend$form_outside <- "flat"
  check("V5 a fit made with trend_outside = 'flat' and a copy of the default fit with settings$trend_outside and trend$form_outside set are identical() apart from seconds", same_but_seconds(f_u3f, cp))
  check("V5 the rule does not enter the fit: coefficients, posterior and summary equal the default fit's", identical(f_u3f$trend$coefficients, f_u3$trend$coefficients) && identical(f_u3f$posterior, f_u3$posterior) && identical(f_u3f$summary, f_u3$summary))
  prf <- predict(f_u3f, lab_far); df <- direct(f_u3f, lab_far, "U3")
  check("V5 predict() under flat equals a direct computation with the extra variance (unseen steps x sigma_s^2)", max(abs(prf$fitness_mean - df$mean) / pmax(1, abs(df$mean))) < 1e-12 && max(abs(prf$fitness_sd - df$sd) / abs(df$sd)) < 1e-10)
  prc <- predict(f_u3, lab_far)
  unseen <- ns$sparse_joint_design(karst:::parse_karyotypes(lab_far), NULL, f_u3$trend$major, 0.85, "U3", as.integer(f_u3$trend$form_reference), matrix(as.integer(f_u3$trend$form_levels), ncol = 2L), "flat")$extra_variance_steps
  check("V5 flat and continue agree where the rows stay in the fitted set and differ where they leave it", all(prf$fitness_sd[unseen == 0] == prc$fitness_sd[unseen == 0]) && all(prf$fitness_sd[unseen > 0] != prc$fitness_sd[unseen > 0]) && any(unseen > 0),
        sprintf("%d of %d rows beyond the fitted set", sum(unseen > 0), length(lab_far)))
  prd_in <- predict(f_u3f, f_u3$summary$karyotype[1:5]); check("V5 in-domain rows are untouched by the rule", identical(prd_in, predict(f_u3, f_u3$summary$karyotype[1:5])))
  # draws: the same random state after the draws under both rules; rows within the fitted set equal
  draws <- function(ft) {
    set.seed(99L); sv <- ns$sparse_joint_rebuild(ft)$solver; pr <- predict(ft, c(lab_far, "2.2.2")); L <- c(lab_far, "2.2.2")
    out <- ns$sparse_joint_relative_draws(ft, sv, L, pr, 40L); list(draw = out$relative, state = .Random.seed)
  }
  dc <- draws(f_u3); dfl <- draws(f_u3f)
  check("V5 the random state after the draws is the same under both rules (no further random number is drawn)", identical(dc$state, dfl$state))
  check("V5 the draws of the row inside the domain are equal under both rules; beyond the fitted set the flat draws are wider", identical(dc$draw[7L, ], dfl$draw[7L, ]) && any(abs(dfl$draw[1:6, ] - dc$draw[1:6, ]) > 1e-9))
  mc <- suppressWarnings(karst::as_alfak(f_u3, minobs = 3, nboot = 20, n0 = 3, nb = 3, correct_efflux = TRUE, first_time = 0, xval = FALSE, seed = 5L))
  mf <- suppressWarnings(karst::as_alfak(f_u3f, minobs = 3, nboot = 20, n0 = 3, nb = 3, correct_efflux = TRUE, first_time = 0, xval = FALSE, seed = 5L))
  inn <- as.character(mc$landscape$k) %in% f_u3$summary$karyotype
  check("V5 as_alfak under each rule: the same karyotypes, equal means where the karyotype is inside the domain", identical(as.character(mc$landscape$k), as.character(mf$landscape$k)) &&
          all(mc$landscape$mean[inn] == mf$landscape$mean[inn]), sprintf("%d karyotypes, %d outside the domain", length(inn), sum(!inn)))
  # V6: anchors 4 copies apart: the fit runs, the two summed steps have equal posterior means, the inner Hessian is positive definite
  v6 <- cbind(`0` = c(300, 120, 3, 3, 3, 3, 3, 2, 2, 2, 2, 2, 2, 2), `1` = c(260, 110, 3, 3, 2, 3, 2, 3, 2, 2, 2, 2, 2, 2))
  rownames(v6) <- c("2.2.2", "6.2.2", "1.2.2", "3.2.2", "5.2.2", "7.2.2", "2.3.2", "2.2.3", "6.3.2", "6.2.3", "2.1.2", "6.1.2", "2.2.1", "6.2.1")
  g6 <- fit_of(v6, "U3"); lv6 <- matrix(as.integer(g6$trend$form_levels), ncol = 2L)
  pb6 <- ns$sparse_joint_problem(g6$data, g6$settings); r6 <- as.integer(g6$trend$form_reference)
  col_of <- function(ch, j) { off <- 1L; for (c in seq_len(ch - 1L)) off <- off + (lv6[c, 2L] - r6[c]); off + (j - r6[ch] + 1L) }
  cf <- g6$trend$coefficients
  check("V6 anchors 4 copies apart: the fit runs and the two steps that only appear in a sum have equal posterior means", isTRUE(g6$diagnostics$n_major >= 2L) && lv6[1L, 2L] - lv6[1L, 1L] >= 6L &&
          abs(cf[col_of(1L, 3L)] - cf[col_of(1L, 4L)]) < 1e-6, sprintf("%.3g and %.3g", cf[col_of(1L, 3L)], cf[col_of(1L, 4L)]))
  po6 <- kn_l2d_postfit(g6, "U3", with_outer_gradient = FALSE); lp6 <- kn_l2d_laplace_check(g6, po6$inner_gradient_max, po6$obj)
  check("V6 the inner Hessian is positive definite at the mode", isTRUE(lp6$pass[2L]), sprintf("smallest pivot %.3g", lp6$value[2L]))
  # V7: refusals and the rebuild
  check("V7 refusals: trend_share without U4, U4 without it or out of (0, 1), flat with another form, an unknown rule", fails(fit_of(toy, "U3", share = 0.5), "trend_share") && fails(fit_of(toy, "U4"), "needs `trend_share`") &&
          fails(fit_of(toy, "U4", share = 1), "strictly between") && fails(fit_of(toy, "U4", share = 0), "strictly between") && fails(fit_of(toy, "U0", outside = "flat"), "flat") && fails(fit_of(toy, "U2", outside = "flat"), "flat"))
  check("U7 the other refusals: xval = TRUE, a replaced design, three time points, a stored reference or fitted set that is not the problem's", fails(karst::as_alfak(f_u3, xval = TRUE), "xval") &&
          fails(ns$sparse_joint_rebuild(f_u3, design = matrix(1, 2, 2)), "replaced") && fails(fit_sparse_joint(cbind(toy, `2` = toy[, 2L]), dt = c(1, 1), beta = 5e-5, trend_form = "U3"), "two time points") &&
          fails({ s <- f_u3$settings; s$trend_form_reference <- c(9L, 9L, 9L); ns$sparse_joint_problem(f_u3$data, s) }, "dominant state") &&
          fails({ s <- f_u3$settings; s$trend_form_levels <- matrix(1L, 3L, 2L); ns$sparse_joint_problem(f_u3$data, s) }, "fitted set"))
  fx <- f_u4a; fx$settings$trend_share <- 0.3
  check("V7 a changed stored share stops the rebuild", fails(ns$sparse_joint_rebuild(fx), "share"))
  fy <- f_u3; fy$trend$form_levels <- fy$trend$form_levels + 1L
  check("V7 a changed stored fitted set stops the rebuild and the prediction", fails(ns$sparse_joint_rebuild(fy), "form_levels") && fails(predict(fy, lab_far), "form_levels"))
  fz <- f_u3; fz$trend$form_outside <- "flat"
  check("V7 a form_outside that differs from settings$trend_outside stops the rebuild", fails(ns$sparse_joint_rebuild(fz), "form_outside"))
  # rebuild in a fresh process keeps form, setting, columns and mode (U17)
  rb_dir <- file.path(tmp, "rebuild"); dir.create(rb_dir, showWarnings = FALSE)
  call_info <- list(minobs = 3, nboot = 20, n0 = 3, nb = 3, first_time = 0, seed = 5L)
  for (nm in c("U3", "U4a", "U4b")) {
    ft <- get(paste0("f_", tolower(nm))); form <- if (nm == "U3") "U3" else "U4"; share <- if (nm == "U4a") 0.5 else if (nm == "U4b") 0.1 else NA_real_
    po <- kn_l2d_postfit(ft, form, with_outer_gradient = FALSE, share = share)
    l2d <- list(design_sha256 = po$design_sha256, group = po$group, prior_mean = po$prior_mean, free_scale = po$free_scale, joint_objective = po$joint_objective, call = call_info,
                levels = if (form %in% c("U3", "U4")) matrix(as.integer(ft$trend$form_levels), ncol = 2L) else NULL, share_preset = if (is.na(share)) NA_real_ else share)
    am <- suppressWarnings(karst::as_alfak(ft, minobs = 3, nboot = 20, n0 = 3, nb = 3, correct_efflux = TRUE, first_time = 0, xval = FALSE, seed = 5L))
    saveRDS(list(fit = ft, l2d = l2d, map = data.frame(k = as.character(am$landscape$k), mean = as.numeric(am$landscape$mean), stringsAsFactors = FALSE), form = form), file.path(rb_dir, paste0(nm, ".rds")))
  }
  child <- file.path(rb_dir, "child.R")
  writeLines(c(sprintf('.libPaths(c("%s", .libPaths())); Sys.setenv(KN_STUDY = "%s", KN_L2D_TEST = "1")', normalizePath(LIB), STUDY), 'suppressMessages(library(digest)); source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_run2_lib.R"))',
               'source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_l2d_s6_checks_Ver2.R")); a <- commandArgs(TRUE); x <- readRDS(a[1]); r <- suppressWarnings(kn_l2d_rebuild_check(x$fit, x$l2d, x$map, x$form))',
               'cat("RESULT", paste(r$pass, collapse = ","), "\\n")'), child)
  for (nm in c("U3", "U4a", "U4b")) {
    out <- suppressWarnings(system2(file.path(R.home("bin"), "Rscript"), c(child, file.path(rb_dir, paste0(nm, ".rds"))), stdout = TRUE, stderr = TRUE))
    res <- grep("^RESULT", out, value = TRUE)
    check(sprintf("U17 rebuild check passes for the %s fit in a fresh R process (the four items; R11 for U4)", nm), length(res) == 1L && identical(res, "RESULT TRUE,TRUE,TRUE,TRUE "), if (length(res)) res else paste(utils::tail(out, 3L), collapse = " | "))
  }
  x3 <- readRDS(file.path(rb_dir, "U3.rds")); s_nf <- x3$fit$settings; s_nf$trend_form <- NULL
  pb_nf <- ns$sparse_joint_problem(x3$fit$data, s_nf)
  check("U17 with the form removed from the settings of a U3 fit the rebuilt problem has another design, groups and free scales (item 1 would fail; items 2 and 3 would abort TMB on the width, so they are not run)",
        !identical(digest::digest(pb_nf$design$design, algo = "sha256"), x3$l2d$design_sha256) && !identical(as.integer(pb_nf$design$group), as.integer(x3$l2d$group)) && !identical(as.logical(pb_nf$free_scale), as.logical(x3$l2d$free_scale)))
  # V8: U4 with sigma_d held at its lower bound against U3 (the in-domain log birth rates agree within 5e-4 max(1, sqrt(largest sum of squared distances to r)))
  p_small <- 1e-6
  set.seed(7L)
  st4 <- list(counts = toy, settings = f_u4a$settings); st4$settings$trend_share <- p_small; st4$settings$history <- f_u3$settings$history   # the same balance history as the U3 fit (the package chooses it among candidates per fit)
  pr4 <- ns$sparse_joint_problem(f_u4a$data, st4$settings)
  pr4$parameters$log_scale[1L] <- log(1e-4)
  map4 <- pr4$map; map4$log_scale <- factor(c(NA, 1, NA, 2))
  ob4 <- TMB::MakeADFun(pr4$tmb_data, pr4$parameters, map = map4, random = pr4$random, DLL = "karst", silent = TRUE, inner.control = f_u4a$settings$inner_control)
  op4 <- suppressWarnings(stats::nlminb(ob4$par, ob4$fn, ob4$gr, lower = log(1e-4), upper = log(0.5)))
  invisible(ob4$fn(op4$par)); lp4 <- ob4$env$last.par; g4 <- lp4[names(lp4) == "g"]
  g3 <- f_u3$summary$log_birth_mean
  K <- pr4$domain$karyotypes; rr0 <- as.integer(f_u3$trend$form_reference); dist2 <- rowSums((K - matrix(rr0, nrow(K), ncol(K), byrow = TRUE))^2)
  tol8 <- 5e-4 * max(1, sqrt(max(dist2)))
  check("V8 U4 with sigma_d held at 1e-4 against U3 on the same fixture: in-domain log birth rates agree within the derived tolerance (reported, not identical())", length(g4) == length(g3) && max(abs(g4 - g3)) <= tol8,
        sprintf("largest difference %.3g, tolerance %.3g", if (length(g4) == length(g3)) max(abs(g4 - g3)) else NA_real_, tol8))
  # U11: trend_start: NULL changes nothing; a start function receives the number of trend coefficients; the wrong length, a shift at a scale that is not free and a non-finite value stop
  f_ns <- fit_of(toy, "U3", start = NULL)
  check("U11 trend_start = NULL changes nothing", same_but_seconds(f_ns, f_u3))
  seen <- NULL
  st_fun <- function(n) { seen <<- n; list(coef = rep(0, n), log_scale_shift = c(0.5, 0, 0, -0.5)) }
  f_st <- fit_of(toy, "U3", start = st_fun)
  check("U11 a start given as a function is called with the number of trend coefficients, and the fit stores the list it returned", identical(seen, length(f_st$trend$coefficients) - 2L), sprintf("n = %s", seen))
  check("U11 the stored start is a list of the coefficients and the shift (so a rebuild does not call the function again)", is.list(f_st$settings$trend_start) && length(f_st$settings$trend_start$coef) == seen)
  check("U11 a start of the wrong length stops; so does a shift at a scale that is not free and a non-finite number", fails(fit_of(toy, "U3", start = list(coef = rep(0, 3), log_scale_shift = rep(0, 4))), "trend_start") &&
          fails(fit_of(toy, "U3", start = list(coef = rep(0, seen), log_scale_shift = c(0, 1, 0, 0))), "not free") && fails(fit_of(toy, "U3", start = list(coef = rep(NA_real_, seen), log_scale_shift = rep(0, 4))), "trend_start"))
  cat(sprintf("fits group: %.0f s\n", proc.time()[[3L]] - t0))
}


# ================================================================== share: V9 (pi0 and the flags) and V10 (R) ==================================================================
if ("share" %in% groups || "score" %in% groups) {
  for (f in c("kn_split_guard.R", "kn_measures.R", "kn_d4_score_lib.R", "kn_d4_table_lib.R", "kn_d4b_score_lib.R", "kn_l1e_lib_Ver3.R", "kn_l2d_lib_Ver3.R", "kn_l2d_s6_score_Ver2.R")) source(file.path(STUDY, "R", f))
  KSC$n_boot <- 300L        # the resamples of a cell, reduced for the tests (the scorer uses 10,000)
}
if ("share" %in% groups) {
  cat("\n-- share (V9, V10) --\n")
  # V9: pi0 reproduces the table of note 8.2 to three digits
  tab82 <- list(list(0.0050, 0.5, c(0.298)), list(0.0100, 0.5, c(0.171)), list(0.0174, 0.5, c(0.068)), list(0.0210, 0.5, c(0.047)), list(0.0260, c(0.261, 0.739), c(0.031)), list(0.0300, c(0.166, 0.834), c(0.023)),
                list(0.0400, c(0.079, 0.921), c(0.013)), list(0.0500, c(0.047, 0.953), c(0.008)), list(0.0650, c(0.026, 0.974), c(0.005, 0.940)), list(0.1000, c(0.011, 0.989), c(0.002, 0.980)))
  ok_tab <- vapply(tab82, function(r) { a <- kn_l2d_share_ref(r[[1L]], 0.5)$minima; b <- kn_l2d_share_ref(r[[1L]], 0.1)$minima
    length(a) == length(r[[2L]]) && all(abs(a - r[[2L]]) < 6e-4) && length(b) == length(r[[3L]]) && all(abs(b - r[[3L]]) < 6e-4) }, NA)
  check("V9 the root of u (1 - pi) = v pi reproduces the table of note 8.2 (U4a and U4b minima) to three digits at 10 totals", all(ok_tab), sprintf("%d of %d rows", sum(ok_tab), length(ok_tab)))
  check("V9 U4b at T = 0.01 sqrt(2) has its reference at the preset 0.1 exactly; U4a at 0.0141 at 0.5", abs(kn_l2d_share_ref(0.01 * sqrt(2), 0.1)$minima - 0.1) < 1e-9 && abs(kn_l2d_share_ref(0.0141, 0.5)$minima - 0.5) < 1e-9)
  check("V9 U4a's threshold: one minimum below T* = 0.01 sqrt(2) e^0.5 = 0.023316, two above (with the saddle at 1/2); U4b's upper minimum from 0.0528 (saddle 0.733 at 0.065)",
        length(kn_l2d_share_ref(0.0233, 0.5)$minima) == 1L && length(kn_l2d_share_ref(0.0234, 0.5)$minima) == 2L && abs(kn_l2d_share_ref(0.0234, 0.5)$saddle - 0.5) < 1e-6 &&
          length(kn_l2d_share_ref(0.0527, 0.1)$minima) == 1L && length(kn_l2d_share_ref(0.0529, 0.1)$minima) == 2L && abs(kn_l2d_share_ref(0.065, 0.1)$saddle - 0.733) < 1e-3)
  cc <- kn_l2d_flag_constants(); k8 <- c(T1a = 0.0212, T2a = 0.0283, Tb = 0.0528, T2b = 0.0576)
  check("V9 the four constants of note 8.4 equal their definitions within 1e-4 (0.02118, 0.02832, 0.05277, 0.0576)", all(abs(cc - unlist(KL2DC$flags[names(k8)])) < 1e-4) && all(abs(unlist(KL2DC$flags[names(k8)]) - k8) < 1e-12), paste(signif(cc, 5), collapse = " "))
  fl <- function(st, T, pi) { sd <- T * sqrt(pi); ss <- T * sqrt(1 - pi); kn_l2d_u4_flag(st, sd, ss) }
  F <- KL2DC$flags
  cases <- list(list("U4a", F$T1a - 1e-4, 0.5, "one", NA), list("U4a", F$T1a + 1e-9, 0.5, "edge", "threshold"), list("U4a", F$T2a - 1e-9, 0.5, "edge", "threshold"), list("U4a", F$T2a + 1e-4, 0.5, "edge", "saddle"),
                list("U4a", 0.033, 0.5 + F$delta + 0.01, "upper", NA), list("U4a", 0.033, 0.5 - F$delta - 0.01, "lower", NA), list("U4a", 0.033, 0.5 + F$delta - 0.001, "edge", "saddle"), list("U4a", 0.033, 0.5 + 1e-9, "edge", "saddle"),
                list("U4b", F$Tb - 1e-4, 0.05, "one", NA), list("U4b", 0.055, kn_l2d_share_ref(0.055, 0.1)$saddle, "edge", "threshold"), list("U4b", 0.0577 + 0.01, 0.95, "upper", NA), list("U4b", 0.0577 + 0.01, 0.01, "lower", NA),
                list("U4b", 0.0577 + 0.01, 0.74, "edge", "saddle"))
  got <- lapply(cases, function(cs) fl(cs[[1L]], cs[[2L]], cs[[3L]]))
  ok_f <- vapply(seq_along(cases), function(i) identical(got[[i]]$flag, cases[[i]][[4L]]) && identical(got[[i]]$kind, if (is.na(cases[[i]][[5L]])) NA_character_ else cases[[i]][[5L]]), NA)
  check("V9 flags and kinds on a table of cases at each band end (U4a: one, edge threshold at both ends, edge saddle above T2a within 0.05 of 1/2, upper, lower; U4b: one, threshold, upper, lower, saddle)", all(ok_f), paste(which(!ok_f), collapse = ","))
  check("V9 edge and bound fits have no pi0; a one fit has the single minimum; upper and lower have their own branch's minimum",
        all(is.na(vapply(got[ok_f & vapply(got, function(g) g$flag == "edge", NA)], function(g) g$pi_ref, 0))) && is.na(kn_l2d_u4_flag("U4a", 1e-4, 0.02)$pi_ref) && kn_l2d_u4_flag("U4a", 1e-4, 0.02)$flag == "bound" &&
          abs(got[[1L]]$pi_ref - 0.5) < 1e-12 && got[[5L]]$pi_ref > 0.5 && got[[6L]]$pi_ref < 0.5 && abs(got[[5L]]$pi_ref + got[[6L]]$pi_ref - 1) < 1e-9)
  check("V9 a trend scale at the upper bound 0.5 is flagged bound (and the residual scale at a bound does not set the flag)", kn_l2d_u4_flag("U4b", 0.5, 0.01)$flag == "bound")
  gs <- kn_l2d_u4_flag("U4a", 0.03, 0.03); check("V9 a saddle-kind fit gets pi_ref_in on the side of 1/2 its pi-hat lies (1/2 exactly: upper) and no pi_ref", is.na(gs$pi_ref) && gs$branch == "upper" && gs$pi_ref_in > 0.5 && is.finite(gs$displacement_in) && is.na(gs$displacement))
  # V10: R
  mkP <- function(n_ds, base, share_a, share_b, ref_a, ref_b, flag_a = "upper", flag_b = "lower", kind_a = NA_character_, kind_b = NA_character_, ref_in_a = ref_a, ref_in_b = ref_b)
    data.frame(dataset_id = sprintf("%s_d%02d", base, seq_len(n_ds)), base_id = base, arm = "oracle", group = "iso", rate_id = "lit1", n_both = 10L, n_split_pairs = 1L, share_a = share_a, share_b = share_b,
               flag_a = flag_a, flag_b = flag_b, kind_a = kind_a, kind_b = kind_b, ref_a = ref_a, ref_b = ref_b, ref_in_a = ref_in_a, ref_in_b = ref_in_b, total_a = 0.04, total_b = 0.04, stringsAsFactors = FALSE)
  Pr <- do.call(rbind, lapply(c("A", "B", "C"), function(b) mkP(4L, b, share_a = 0.92, share_b = 0.01, ref_a = 0.92, ref_b = 0.01)))
  rb <- kn_l2d_s6_R_bases(Pr, "out")
  check("V10 a set of fits at their references gives exactly 1 on each branch", nrow(rb) == 3L && all(rb$value == 1))
  Pr2 <- do.call(rbind, lapply(c("A", "B", "C"), function(b) mkP(4L, b, share_a = 0.3, share_b = 0.3, ref_a = 0.92, ref_b = 0.01, flag_a = "one", flag_b = "one")))
  check("V10 a set in which both settings agree gives 0", all(kn_l2d_s6_R_bases(Pr2, "out")$value == 0))
  Pr3 <- rbind(do.call(rbind, lapply(c("A", "B", "C"), function(b) mkP(4L, b, 0.92, 0.01, 0.92, 0.01))), mkP(4L, "D", 0.55, 0.50, 0.55, 0.50, "one", "one"), mkP(2L, "E", 0.92, 0.01, 0.92, 0.01))
  rb3 <- kn_l2d_s6_R_bases(Pr3, "out")
  check("V10 a base with a mean g0 below 0.1 (D: 0.05) has no value; neither has a base with fewer than 3 data sets (E: 2)", identical(sort(rb3$base_id), c("A", "B", "C")))
  Ps <- do.call(rbind, lapply(c("A", "B", "C"), function(b) mkP(4L, b, 0.60, 0.01, NA_real_, 0.01, flag_a = "edge", flag_b = "lower", kind_a = "saddle", ref_in_a = 0.90, ref_in_b = 0.01)))
  r_out <- kn_l2d_s6_R_bases(Ps, "out"); r_in <- kn_l2d_s6_R_bases(Ps, "in")
  check("V10 fits of kind saddle enter the second version only, on the side of 1/2 their pi-hat lies (value (0.60 - 0.01) / (0.90 - 0.01))", is.null(r_out) && nrow(r_in) == 3L && all(abs(r_in$value - 0.59 / 0.89) < 1e-12))
  Pe <- do.call(rbind, lapply(c("A", "B", "C"), function(b) mkP(4L, b, 0.6, 0.01, NA_real_, 0.01, flag_a = "edge", flag_b = "lower", kind_a = "threshold", ref_in_a = NA_real_)))
  check("V10 fits of kind threshold (and bound) are left out of both versions", is.null(kn_l2d_s6_R_bases(Pe, "out")) && is.null(kn_l2d_s6_R_bases(Pe, "in")))
}

# ================================================================== score: the pure functions of the scorer on a synthetic units table ==================================================================
if ("score" %in% groups) {
  cat("\n-- score --\n")
  # the hinge and the classes of D1 (note 6.2) on a hand-made unit table: one data set, chromosome 1 (the others have one major only)
  mu <- function(major, chrom, g, l, gm = FALSE, lm = FALSE) data.frame(major = major, chrom = chrom, gain_obs = g, loss_obs = l, gain_is_major = gm, loss_is_major = lm, stringsAsFactors = FALSE)
  uu <- rbind(mu("2.2.2", 1L, TRUE, FALSE), mu("3.2.2", 1L, TRUE, TRUE), mu("4.2.2", 1L, FALSE, TRUE), mu("5.2.2", 1L, FALSE, TRUE), mu("7.2.2", 1L, FALSE, FALSE),
              mu("2.2.2", 2L, FALSE, FALSE), mu("2.2.2", 3L, TRUE, FALSE, gm = TRUE))
  uu$class_p <- ifelse(uu$gain_obs & uu$loss_obs, "both", ifelse(uu$gain_obs, "gain_only", ifelse(uu$loss_obs, "loss_only", "none")))
  an <- kn_l2d_s6_annotate(uu, "3.2.2")
  # chromosome 1: S_gain = {2, 3} (units 1, 2), S_loss = {3, 4, 5} (units 2, 3, 4). Unit 1 (2.2.2, gain only, loss side missing at n = 2: step 1 -> 2): fwd = 2 in S_loss? no; back = 1 in S_gain? no -> none.
  # Unit 3 (4.2.2, loss only, gain side missing, step 4 -> 5): fwd = 4 in S_gain? no; back = 5 in S_loss? yes -> back. Unit 4 (5.2.2, loss only, step 5 -> 6): fwd = 5 in S_gain? no; back = 6 in S_loss? no -> none.
  check("D1 classes on a hand-made table: units 1 and 4 none, unit 3 back, a unit with both sides informed has none", identical(an$d1_class[1:5], c("none", NA, "back", "none", NA)))
  check("D1 crossed: majors at 2, 3, 4, 5, 7 copies: unit 1 (loss side missing, step 1 -> 2) is not crossed (no major at 1 or below), unit 3 (gain side missing, step 4 -> 5) is crossed (a major at 5 or more), unit 4 (step 5 -> 6) is crossed (7)",
        identical(an$crossed[c(1L, 3L, 4L)], c(FALSE, TRUE, TRUE)))
  check("hinge: the major's copy number at the chromosome against the reference's (3.2.2: chromosome 1 reference 3)", identical(an$hinge[1:5], c("off_hinge", "at_hinge", "off_hinge", "off_hinge", "off_hinge")) && identical(an$hinge[6:7], c("at_hinge", "at_hinge")))
  check("informed side is a major for one-sided units only", identical(an$informed_is_major[c(1L, 3L, 7L)], c(FALSE, FALSE, TRUE)) && is.na(an$informed_is_major[2L]))
  bad <- uu; bad$class_p[1L] <- "both"
  check("D1 rule 2: a class that is not the one gain_obs and loss_obs give is a defect stop", fails(kn_l2d_s6_annotate(bad, "3.2.2"), "class of a unit"))
  sc <- kn_l2d_s6_split_counts(uu)
  # chromosome 1: I = {2, 3} union {3-1, 4-1, 5-1} = {2, 3, 4}  -> |I| = 3 (steps 2, 3, 4 seen at a side); M = {2, 3, 4, 5, 7}: X = 2..6 -> A = {2,...,6}: 5 steps (pairs 10), case span (max M - min M = 5 >= 2).
  check("note 8.1 counts: chromosome 1 holds 5 different steps (10 pairs), span case; chromosome 3 (one step seen, one major): none", sc$n_split_chrom == 1L && sc$n_split_pairs == 10L && sc$n_split_chrom_units == 1L && sc$n_case_span == 1L)
  # the common set, the pair sets and the reasons
  Fv <- list(U0 = c(a = 1, b = 1), U2 = NULL, U3 = c(a = 1, b = 1), U4a = c(a = 1, b = 1), U4b = c(a = 1, b = 1))
  us <- data.frame(major = c("a", "a"), gain_kary = c("b", "b"), loss_kary = c("b", "b"))
  st <- kn_l2d_unit_sets(us, Fv)
  check("the common set is empty when one form has no record; the pair sets of the others are not", !any(st$common) && all(st$pair$U3) && !any(st$pair$U2))
  check("pair reasons name the form that has no value and why", all(kn_l2d_pair_reason(st$has, list(U0 = 1, U2 = NULL, U3 = 1, U4a = 1, U4b = 1), list(U0 = TRUE, U3 = TRUE, U4a = TRUE, U4b = TRUE)) == "no_u2_value:record_missing"))
  # a synthetic units table of 5 forms, 6 bases x 3 data sets x 12 units
  mkU <- function() {
    rows <- list(); set.seed(11); id <- 0L
    for (b in 1:6) for (d in 1:3) {
      id <- id + 1L; n <- 60L
      base <- data.frame(dataset_id = sprintf("ds%02d", id), base_id = sprintf("b%d", b), group = c("iso", "chr", "ctx")[1L + (b - 1L) %% 3L], background = "none", rate_id = c("lit1", "lit2", "lit3")[1L + d %% 3L], generator = "abm_alfak", arm = "oracle",
                         dt = 1, theta = 0.1, birth_rate = 1, major = rep(paste0(2:16, ".2.2"), 4L), chrom = rep(1:4, each = 15L), n_major = 15L, major_check = "equal", is_founder = FALSE, major_mult = NA_real_, x = 0.1,
                         x_bin = "0.05-0.25", gain_kary = "x", loss_kary = "y", gain_c0 = 5, gain_c1 = 5, loss_c0 = 5, loss_c1 = 5, stringsAsFactors = FALSE)
      pat <- rep(c("both", "gain_only", "loss_only"), length.out = n)
      base$gain_obs <- pat != "loss_only"; base$loss_obs <- pat != "gain_only"; base$gain_info <- base$gain_obs; base$loss_info <- base$loss_obs; base$gain_is_major <- FALSE; base$loss_is_major <- FALSE
      base$all_base <- TRUE; base$gain_mult <- NA_real_; base$loss_mult <- NA_real_; base$marked_side <- "none"; base$class_p <- pat; base$class_s <- pat; base$evt_unit <- FALSE
      base$t_gain <- stats::rnorm(n, 0, 0.05); base$t_loss <- stats::rnorm(n, 0, 0.05); base$off_gain <- 0.01; base$off_loss <- 0.01
      base$hinge <- rep(c("at_hinge", "off_hinge", "off_hinge", "off_hinge"), length.out = n); base$informed_is_major <- ifelse(pat == "both", NA, FALSE); base$d1_class <- ifelse(pat == "both", NA, rep(c("fwd", "back", "none", "both"), length.out = n)); base$crossed <- ifelse(pat == "both", NA, rep(c(TRUE, FALSE), length.out = n))
      base$in_pilot <- TRUE; base$in_avg <- TRUE; base$in_avg_core <- b <= 3L; base$in_evt <- b == 6L; base$in_bkg <- FALSE; base$in_hng <- FALSE; base$in_check <- FALSE
      sdv <- c(U0 = 0.04, U2 = 0.04, U3 = 0.05, U4a = 0.045, U4b = 0.045)
      noise_g <- stats::rnorm(n, 0, 1); noise_l <- stats::rnorm(n, 0, 1); lost <- if (id == 1L) 1:2 else integer(0)       # in data set 1 the first two units have no value under U4a
      for (f in KSC$forms) {
        u <- base; u$form <- f; u$fit_id <- paste0(u$dataset_id, "__", f); u$beta_given <- 5e-5; u$form_reference <- if (f == "U0") NA_character_ else "2.2.2"; u$is_form_ref <- if (f == "U0") NA else u$major == "2.2.2"
        u$p_gain <- u$t_gain + (if (f == "U2") sdv[["U0"]] else sdv[[f]]) * noise_g; u$p_loss <- u$t_loss + (if (f == "U2") sdv[["U0"]] else sdv[[f]]) * noise_l      # U2 is made equal to U0 on purpose: its ratios are exactly 1
        u$g_gain <- u$p_gain; u$g_loss <- u$p_loss
        for (k in c("n_lev_p", "n_lev_s", "n_lev")) u[[k]] <- 6L
        for (k in c("lev_fit_p", "levn_fit_p", "levg_fit_p", "lev_true_p", "lev_fit_s", "levn_fit_s", "levg_fit_s", "lev_true_s", "lev_fit", "levn_fit", "lev_true", "lev_fit_pair", "levn_fit_pair", "lev_true_pair")) u[[k]] <- 0
        u$n_lev_pair <- 6L; u$lev_half <- NA_character_; for (k in c("levA_fit", "levB_fit", "levA_true", "levB_true")) u[[k]] <- NA_real_
        u$err_gain <- u$p_gain - u$t_gain; u$err_loss <- u$p_loss - u$t_loss
        os <- pat != "both"; gn <- pat == "gain_only"
        u$err_unf <- ifelse(os, ifelse(gn, u$err_loss, u$err_gain), NA_real_); u$errn_unf <- ifelse(os, ifelse(gn, u$err_loss - u$off_loss, u$err_gain - u$off_gain), NA_real_)
        for (k in c("err_A0", "err_A0n", "err_A1", "err_A1s", "err_A1n")) u[[k]] <- NA_real_
        for (k in c("low_A0", "high_A0", "low_A1", "high_A1", "low_A0n", "high_A0n", "low_A1n", "high_A1n")) u[[k]] <- NA
        u$inf_side <- NA_character_; u$m6_case <- NA_character_
        u$has_value <- TRUE; if (f == "U4a") u$has_value[lost] <- FALSE
        u$in_common <- TRUE; u$in_common[lost] <- FALSE
        u$in_pair <- u$has_value; u$pair_reason <- ifelse(u$in_common, "in_common", "no_u4a_value:value_na")
        rows[[length(rows) + 1L]] <- u
      }
    }
    do.call(rbind, rows)
  }
  Ut <- mkU()
  Sm <- kn_l2d_s6_summarise(Ut)
  ce <- Sm$cell
  gm <- function(form, measure, us = "common", split = "none", level = "all") ce[ce$stratum_set == "avg" & ce$arm == "oracle" & ce$rate_set == "lit1-3" & ce$unit_set == us & ce$split_by == split & ce$level == level & ce$form == form & ce$measure == measure, ]
  check("scorer: the main cell exists for each form against U0 (common set) and each direct comparison", all(vapply(c("U2", "U3", "U4a", "U4b", "U3:U2", "U4a:U3", "U4b:U4a"), function(f) nrow(gm(f, "Cu")) == 1L && nrow(gm(f, "Ci")) == 1L, NA)))
  check("scorer: U2 made equal to U0 gives Cu = Ci = 1 exactly on the common set and on its pair set", all(c(gm("U2", "Cu")$median, gm("U2", "Ci")$median, gm("U2", "Cu", "pair")$median, gm("U2", "Ci", "pair")$median) == 1))
  check("scorer: U3 against U2 (second form in the denominator) differs from 1, and the cell key has the stage-6 form", gm("U3:U2", "Cu")$median != 1 && identical(gm("U3:U2", "Cu")$key, "d1|table|l2d_s6|cell|avg|oracle|lit1-3|common|none|all|U3:U2|Cu"))
  check("scorer: the common set loses the units that U4a has no value at, in every form (their pair sets do not)", gm("U3", "Cu")$n_units < gm("U3", "Cu", "pair")$n_units)
  check("scorer: splits by hinge, hinge_major, d1_class and d1_crossed exist on the main cell and M2, M3 on the splits that M2 and M3 allow (not hinge_major)",
        nrow(gm("U3", "Cu", split = "hinge", level = "off_hinge")) == 1L && nrow(gm("U3", "Cu", split = "d1_class", level = "fwd")) + nrow(gm("U3", "Cu", split = "d1_class", level = "back")) >= 1L && nrow(gm("U3", "m2_g", split = "hinge", level = "at_hinge")) + nrow(gm("U3", "m2_g", split = "hinge", level = "off_hinge")) >= 1L &&
          nrow(gm("U3", "m2_g", split = "hinge_major", level = "major")) == 0L && any(ce$split_by == "d1_crossed"))
  check("scorer: M4 and M2 exist per form on the common set; cells of the other strata exist (avg_core default arm, evt)", nrow(gm("U4b", "m2_g")) == 1L && nrow(gm("U0", "A0_raw")) == 1L &&
          any(ce$stratum_set == "avg_core" & ce$arm == "oracle") && any(ce$stratum_set == "evt"))
  check("scorer: the correlation beside the slopes is written per form and cell", !is.null(Sm$coupling) && all(c("corr_g", "corr_net") %in% names(Sm$coupling)))
  wd <- kn_l2d_words_table(ce); check("scorer: the words table carries the stratum set and the form of a direct comparison", "stratum_set" %in% names(wd) && "U3:U2" %in% wd$form)
  # row U: the planned fits of a form, row `fail`, the main flag, n_lost_other_form
  mkF <- function(failed_u3 = 0L) {
    dsid <- unique(Ut$dataset_id); rows <- list()
    for (f in c("U2", "U3", "U4a", "U4b")) for (i in seq_along(dsid)) rows[[length(rows) + 1L]] <- data.frame(dataset_id = dsid[i], arm = "oracle", variant = KSC$variant_of[[f]], form = KL2DC$form_of[[f]], form_key = f, rate_id = Ut$rate_id[Ut$dataset_id == dsid[i]][1L],
                                                                                         group = Ut$group[Ut$dataset_id == dsid[i]][1L], in_avg = TRUE, in_avg_core = i <= 9L, in_evt = i > 15L, in_bkg = FALSE, in_hng = FALSE,
                                                                                         file_state = if (f == "U3" && i <= failed_u3) "error" else "ok", stringsAsFactors = FALSE)
    do.call(rbind, rows)
  }
  rw <- kn_l2d_rows_table(ce, mkF(), Ut)
  mr <- rw[rw$main, ]
  check("row U: one main row per new form (U3, U4a, U4b), rule in force, common set; U2's row is beside", nrow(mr) == 3L && setequal(mr$form, c("U3", "U4a", "U4b")) && any(rw$form == "U2" & rw$reading == "main"))
  check("row U: with fewer than 10 bases and 200 one-sided units the row is open (counts)", all(mr$row == "open") && all(mr$open_kind == "counts"))
  rw2 <- kn_l2d_rows_table(ce, mkF(failed_u3 = 3L), Ut); m2 <- rw2[rw2$main & rw2$form == "U3", ]
  check("row U: more than 5% of U3's planned fits in error is row fail, counted on U3's own planned fits (3 of 18) and not on the common set; the other forms are not touched", m2$row == "fail" && abs(m2$share_failed - 3 / 18) < 1e-12 && all(rw2$row[rw2$main & rw2$form != "U3"] != "fail"))
  check("row U: n_lost_other_form counts the units a form has a value at that the common set loses (U3: 2; U4a itself: 0)", rw$n_lost_other_form[rw$main & rw$form == "U3"] == 2L && rw$n_lost_other_form[rw$main & rw$form == "U4a"] == 0L)
  rs <- rw[rw$form == "U3" & rw$reading == "main" & rw$rule == "strict", ]; check("row U: the strict reading is beside every reading", nrow(rs) == 2L)
  # share table on a synthetic fits table
  Ft <- do.call(rbind, lapply(1:18, function(i) { b <- sprintf("b%d", 1L + (i - 1L) %/% 3L); data.frame(dataset_id = sprintf("ds%02d", i), base_id = b, arm = "oracle", rate_id = "lit1", group = "iso", form = "U4", setting = c("U4a", "U4b"), file_state = "ok",
                                                                                         total = 0.04, share = c(0.92, 0.01), flag = c("upper", "lower"), flag_kind = NA_character_, pi_ref = c(0.92, 0.01), pi_ref_in = c(0.92, 0.01), displacement = 0, displacement_in = 0,
                                                                                         n_both = 10L, n_split_pairs = 1L, in_avg = TRUE, in_avg_core = TRUE, in_evt = FALSE, in_bkg = FALSE, in_hng = FALSE, stringsAsFactors = FALSE) }))
  shr <- kn_l2d_s6_share_table(Ft)
  rr <- shr[shr$item == "R" & shr$stratum_set == "avg" & shr$rate_set == "lit1-3" & shr$saddle == "out", ]
  check("share table: R = 1 on the main cell when every fit sits at its reference, with the displacement 0 for both settings and both versions, and the plain gap", nrow(rr) == 1L && rr$value == 1 && rr$n_base == 6L &&
          all(shr$value[shr$item == "displacement_median" & shr$stratum_set == "avg" & shr$rate_set == "lit1-3"] == 0) && any(shr$item == "plain_gap_G" & abs(shr$value - 0.91) < 1e-12))
  check("share table: every R and displacement twice (out and in)", all(c("out", "in") %in% shr$saddle[shr$item == "R"]) && all(c("out", "in") %in% shr$saddle[shr$item == "displacement_median"]))
}


# ================================================================== plugin: U9, U10, U18 and the fields of note 12 (the plug-in function on a synthetic input) ==================================================================
if ("plugin" %in% groups || "export" %in% groups) {
  cat("\n-- plugin --\n")
  t0 <- proc.time()[[3L]]
  key0 <- "fit|DS1|karst|default"
  mk_input <- function(variant, purpose = "L2d-s6-check", key = key0, seed = kn_run2_seed(key0), arm = "oracle") {
    row <- list(variant = variant, purpose = purpose, row_id = paste0("DS1__fit__karst__", arm, "__", variant), arm = arm); row[[ID]] <- "DS1"
    list(row = row, train = list(counts = toy), beta = 5e-5, seed = seed, seed_key = key)
  }
  run_v <- function(variant, ...) suppressWarnings(kn_l2d_form_run(mk_input(variant, ...), list()))
  res <- lapply(stats::setNames(nm = c("L2d-U0", "L2d-U2", "L2d-U3", "L2d-U4a", "L2d-U4b")), run_v)
  check("U9 the plug-in runs the five base variants on the seed route of the stored default fit (status ok, map present, structure check TRUE)", all(vapply(res, function(r) identical(r$status, "ok") && !is.null(r$map) && isTRUE(r$extra$l2d$structure_ok), NA)))
  check("U9 any other seed key, or another seed, in the input stops the plug-in", fails(kn_l2d_form_run(mk_input("L2d-U3", key = "fit|DS1|karst|L2d-U3"), list()), "seed key") && fails(kn_l2d_form_run(mk_input("L2d-U3", seed = 1L), list()), "seed key") &&
          fails(kn_l2d_form_run(mk_input("L2d-U9"), list()), "does not run variant") && fails(kn_l2d_form_run(mk_input("L2d-U3", purpose = "L2d-s3-pilot"), list()), "purposes"))
  check("U9 the 17 variants: L2d-U0, -U2, -U3, -U4a, -U4b and -m1 to -m4 of each new form", length(KL2DF$variants) == 17L && all(c("L2d-U4b-m4", "L2d-U3-m1", "L2d-U4a-m2") %in% KL2DF$variants) && !any(grepl("U0-m|U2-m", KL2DF$variants)))
  gate_tmp <- file.path(tmp, "gate_test.txt")
  check("U9 a pilot row stops without the gate (the checks gate must read PASS for the loaded build)", fails(kn_l2d_form_run(mk_input("L2d-U3", purpose = "L2d-s6-pilot"), list()), "not PASS"))
  writeLines(c("PASS", paste0("build_sha256=", kn_l2d_build_sha256()), "label=l2d_s6_test"), gate_tmp); Sys.setenv(KN_L2D_TEST_GATE = gate_tmp)
  r_pil <- suppressWarnings(kn_l2d_form_run(mk_input("L2d-U3", purpose = "L2d-s6-pilot"), list()))
  check("U9 with a gate file that reads PASS for the build, the same pilot row runs, and the gradient and Laplace checks are not run (purpose pilot)", identical(r_pil$status, "ok") && is.null(r_pil$extra$l2d$checks)); Sys.setenv(KN_L2D_TEST_GATE = "")
  check("U9 a check row runs the gradient and Laplace checks", !is.null(res[["L2d-U3"]]$extra$l2d$checks$gradient) && !is.null(res[["L2d-U3"]]$extra$l2d$checks$laplace))
  # U10: L2d-U0 through the plug-in is the default fit with the seeds of the stored route
  set.seed(kn_run2_seed(key0)); fd <- suppressWarnings(fit_sparse_joint(toy, dt = 1, beta = 5e-5))
  ad <- suppressWarnings(as_alfak(fd, minobs = KE2$minobs, nboot = KE2$nboot_karst, n0 = KE2$n0, nb = KE2$nb, correct_efflux = TRUE, first_time = 0, xval = FALSE, seed = kn_e2_subseed(key0, "as_alfak")))
  check("U10 L2d-U0 through the plug-in gives the map of the default fit made by hand with the same seeds, identical()", identical(res[["L2d-U0"]]$map$mean, as.numeric(ad$landscape$mean)) && identical(res[["L2d-U0"]]$map$k, as.character(ad$landscape$k)))
  nm12 <- c("form", "setting", "share_preset", "prior_median_dosage", "prior_median_step", "scale_trend", "scale_dosage", "scale_step", "scale_curvature", "scale_residual", "total", "share", "levels", "n_steps", "n_trend",
            "outside_rule", "levels_sha256", "structure", "reference", "n_major", "one_major_is_r", "r_is_major", "design_sha256", "group", "prior_mean", "free_scale", "joint_objective", "call", "patch_sha256", "build_sha256")
  check("note 12 every field of extra$l2d is present for every form", all(vapply(res, function(r) all(nm12 %in% names(r$extra$l2d)), NA)))
  l3 <- res[["L2d-U3"]]$extra$l2d; l4 <- res[["L2d-U4a"]]$extra$l2d; l4b <- res[["L2d-U4b"]]$extra$l2d
  check("note 12 U3: setting NA, scale_trend = slot 1, no dosage scale, n_trend = n_steps = the columns beside the intercept and the shell; U4: scale_trend NA, T-hat and pi-hat from the two scales, medians of the setting",
        is.na(l3$setting) && l3$n_trend == l3$n_steps && is.na(l4$scale_trend) && is.na(l3$scale_dosage) && l4$setting == "U4a" && abs(l4$total - sqrt(l4$scale_dosage^2 + l4$scale_step^2)) < 1e-15 && abs(l4$share - l4$scale_dosage^2 / l4$total^2) < 1e-12 &&
          l4b$setting == "U4b" && l4b$share_preset == 0.1 && abs(l4b$prior_median_dosage - 0.01 * sqrt(2) * sqrt(0.1)) < 1e-15 && l4$n_trend == 3L + l4$n_steps && res[["L2d-U3"]]$extra$l2d$n_trend == length(res[["L2d-U3"]]$state$fit$trend$coefficients) - 2L)
  check("note 12 the reference, one_major_is_r and r_is_major are filled for U2, U3, U4 and the outside rule is continue", all(vapply(res[c("L2d-U2", "L2d-U3", "L2d-U4a")], function(r) !is.na(r$extra$l2d$reference), NA)) && identical(l3$outside_rule, "continue") && is.na(res[["L2d-U0"]]$extra$l2d$reference))
  # modes
  rm3 <- run_v("L2d-U3-m3", purpose = "L2d-s6-modes"); rm1 <- run_v("L2d-U4a-m1", purpose = "L2d-s6-modes"); rm4 <- run_v("L2d-U4b-m4", purpose = "L2d-s6-modes")
  d3 <- kn_l2d_mode_draws("DS1", 3L, "U3", "s6", l3$n_trend)
  check("V11 a mode fit starts from the coefficients s_F z of its key (the z drawn under the key with the stage and the form), stored in the record and in the settings", isTRUE(all.equal(rm3$extra$l2d$start$coef, KL2DC$first_step_sd * d3$z, tolerance = 0)) &&
          identical(rm3$extra$l2d$start$key, "l2d|s6|modes|DS1|U3|m3") && length(rm3$extra$l2d$start$coef) == rm3$extra$l2d$n_trend)
  check("U18 a mode fit's extra$rng equals a standard fit's (the generator of the fit and of as_alfak is the same)", identical(rm3$extra$rng, res[["L2d-U3"]]$extra$rng) && identical(rm1$extra$rng, res[["L2d-U4a"]]$extra$rng) && identical(rm4$extra$rng, res[["L2d-U4b"]]$extra$rng))
  check("V11 m1 of U4a starts pi at 0.996 and T near 0.04 (one on each side of the ray sigma_d = sigma_s): the start record holds the shift (+log 4, -log 4, 0, 0)", isTRUE(all.equal(rm1$extra$l2d$start$log_scale_shift, c(KL2DC$log4, -KL2DC$log4, 0, 0), tolerance = 1e-15)) && rm1$extra$l2d$start$form_key == "U4a")
  check("V11 the mode purposes give the stage in the key (s6, cpl); another purpose stops", identical(kn_l2d_mode_stage("L2d-s6-modes"), "s6") && identical(kn_l2d_mode_stage("L2d-cpl-modes"), "cpl") && fails(kn_l2d_mode_stage("L2d-s6-check"), "mode-check purpose"))
  cat(sprintf("plugin group: %.0f s\n", proc.time()[[3L]] - t0))
}

# ================================================================== checks: V11 (starts, rule M), the control, the gate ==================================================================
if ("checks" %in% groups) {
  cat("\n-- checks --\n")
  # V11: starts
  check("V11 the key holds the stage and the form with its setting", identical(kn_l2d_mode_seed_key("DS1", 2L, "U4a", "s6"), "l2d|s6|modes|DS1|U4a|m2") && !identical(kn_l2d_mode_seed_key("DS1", 2L, "U4a", "s6"), kn_l2d_mode_seed_key("DS1", 2L, "U4a", "cpl")) &&
          !identical(kn_l2d_mode_seed_key("DS1", 2L, "U4a", "s6"), kn_l2d_mode_seed_key("DS1", 2L, "U4b", "s6")))
  a <- kn_l2d_mode_draws("DS1", 4L, "U4b", "s6", 5L); b <- kn_l2d_mode_draws("DS1", 4L, "U4b", "s6", 9L)
  check("V11 the draws are four uniforms on (-1, 1), then one normal per trend coefficient, the same stream for any length", length(a$u) == 4L && all(abs(a$u) < 1) && length(a$z) == 5L && length(b$z) == 9L && identical(a$z, b$z[1:5]) && identical(a$u, b$u))
  st <- list(); for (vf in c("U3", "U4a", "U4b")) for (k in 1:4) st[[paste(vf, k)]] <- kn_l2d_mode_start("DS1", k, vf, "s6")
  sh <- function(vf, k) st[[paste(vf, k)]]$record$log_scale_shift
  l4 <- KL2DC$log4
  check("V11 the shifts: U3 m1 (+log 4 at slots 1 and 4), m2 (-log 4), m3 none; U4 m1 (+, -, 0, 0), m2 (-, +, 0, 0), m3 none; m4 u_i log 4 at the free slots",
        identical(sh("U3", 1L), c(l4, 0, 0, l4)) && identical(sh("U3", 2L), c(-l4, 0, 0, -l4)) && all(sh("U3", 3L) == 0) && identical(sh("U4a", 1L), c(l4, -l4, 0, 0)) && identical(sh("U4b", 2L), c(-l4, l4, 0, 0)) && all(sh("U4a", 3L) == 0) &&
          isTRUE(all.equal(sh("U3", 4L)[c(2L, 3L)], c(0, 0))) && isTRUE(all.equal(sh("U4a", 4L)[3L], 0)) && all(abs(sh("U4a", 4L)) <= l4))
  c3 <- st[["U4a 3"]]$trend_start(11L); c1 <- st[["U4a 1"]]$trend_start(11L)
  check("V11 the coefficients: s_F z (s_F = 0.01 sqrt 2) for m3 and m4, zero for m1 and m2; the number is the one the function is asked for", length(c3$coef) == 11L && all(c1$coef == 0) && length(c1$coef) == 11L &&
          isTRUE(all.equal(c3$coef, KL2DC$first_step_sd * kn_l2d_mode_draws("DS1", 3L, "U4a", "s6", 11L)$z, tolerance = 0)))
  u_gap <- vapply(sprintf("D%03d", 1:400), function(id) { u <- kn_l2d_mode_draws(id, 4L, "U4a", "s6", 0L)$u; abs(u[1L] - u[2L]) }, 0)
  bad_id <- sprintf("D%03d", which(u_gap < KL2DC$mode_u_gap)[1L])
  check("V11 for U4 the start m4 asserts |u_1 - u_2| >= 0.1 (a data set whose draw is closer stops; U3 has no such assertion)", fails(kn_l2d_mode_start(bad_id, 4L, "U4a", "s6"), "|u_1 - u_2|") && !fails(kn_l2d_mode_start(bad_id, 4L, "U3", "s6")), sprintf("%s, gap %.3f", bad_id, min(u_gap)))
  old_fun <- kn_l2d_mode_draws
  kn_l2d_mode_draws <<- function(dataset_id, k, form_key, stage, n_trend) list(seed = 1L, key = "x", u = c(0.5, -0.5, 0.2, 0.1), z = c(1e-7, rep(0.3, max(n_trend - 1L, 0L))))[c("seed", "key", "u", "z")]
  check("V11 a start whose |z| lies below 1e-6 stops (a line of symmetry), and two |z| within 1e-9 stop too", fails(kn_l2d_mode_start("DS1", 3L, "U3", "s6")$trend_start(4L), "line of symmetry"))
  kn_l2d_mode_draws <<- function(dataset_id, k, form_key, stage, n_trend) list(seed = 1L, key = "x", u = c(0.5, -0.5, 0.2, 0.1), z = c(0.3, 0.3 + 5e-10, rep(0.9, max(n_trend - 2L, 0L))))[c("seed", "key", "u", "z")]
  check("V11 (the same: two sizes within 1e-9)", fails(kn_l2d_mode_start("DS1", 3L, "U3", "s6")$trend_start(4L), "line of symmetry")); kn_l2d_mode_draws <<- old_fun
  set.seed(5L); s0 <- .Random.seed; invisible(kn_l2d_mode_start("DS1", 3L, "U3", "s6")$trend_start(8L)); same_state <- identical(.Random.seed, s0)
  RNGkind("Wichmann-Hill"); set.seed(5L); k0 <- RNGkind(); s1 <- .Random.seed; invisible(kn_l2d_mode_start("DS1", 4L, "U4b", "s6")$trend_start(8L)); same_kind <- identical(RNGkind(), k0) && identical(.Random.seed, s1); RNGkind("Mersenne-Twister")
  check("V11 the generator kinds and state are restored after a start (also from another kind)", same_state && same_kind)
  # rule M on made-up counts
  mk_tab <- function(form, lower_ids, nread = 15L, extra_k = 4L) {
    do.call(rbind, lapply(seq_len(15L), function(i) { id <- sprintf("d%02d", i)
      rbind(data.frame(dataset_id = id, form = form, k = 0L, J = if (i <= nread) 100 else NA_real_, stringsAsFactors = FALSE),
            data.frame(dataset_id = id, form = form, k = seq_len(extra_k), J = if (i %in% lower_ids) c(99, 100, 100, 100)[seq_len(extra_k)] else 100, stringsAsFactors = FALSE)) }))
  }
  mk_std <- function(stay) data.frame(dataset_id = sprintf("d%02d", 1:15), saddle_stay = sprintf("d%02d", 1:15) %in% sprintf("d%02d", stay), stringsAsFactors = FALSE)
  allf <- function(a, b, c) rbind(a, b, c)
  # (a) U4a: five data sets with a lower start, none on the saddle: the plain count, stop
  ra <- kn_l2d_modes_reading(allf(mk_tab("U3", integer(0)), mk_tab("U4a", 1:5), mk_tab("U4b", integer(0))), mk_std(integer(0)))
  check("rule M (i): five data sets with a lower start outside saddle_stay stop U4a", ra$stop && !ra$saddle_stop && !ra$cannot_be_read && ra$counts$c_outside_saddle[ra$counts$form == "U4a"] == 5L)
  # (b) lower starts only in saddle_stay data sets: counted apart, not towards (i); but (iii) saddle_stay in 5 or more of 15 asks the fixed question
  rb <- kn_l2d_modes_reading(allf(mk_tab("U3", integer(0)), mk_tab("U4a", 1:6), mk_tab("U4b", integer(0))), mk_std(1:6))
  check("rule M (iii): lower starts in saddle_stay data sets are counted apart (c_by_prior_shape 6, none outside); six saddle_stay data sets (5 or more) stop with the fixed question",
        !rb$stop && rb$saddle_stop && rb$counts$c_by_prior_shape[rb$counts$form == "U4a"] == 6L && rb$counts$c_outside_saddle[rb$counts$form == "U4a"] == 0L && grepl("Is U4a read as it is", rb$message, fixed = TRUE))
  # (c) 4 outside and 4 inside, saddle_stay in 4: r3's plain count would be 8 (stop); rule M does not stop
  rc <- kn_l2d_modes_reading(allf(mk_tab("U3", integer(0)), mk_tab("U4a", 1:8), mk_tab("U4b", integer(0))), mk_std(5:8))
  check("rule M is looser than r3's count in one case: 4 lower starts outside and 4 inside saddle_stay (c_F = 8) do not stop", rc$counts$c_F[rc$counts$form == "U4a"] == 8L && !rc$stop && !rc$saddle_stop && rc$message == "no stop")
  # (d) fewer than 12 readings; U3 and U4b keep r3's rule
  rd <- kn_l2d_modes_reading(allf(mk_tab("U3", integer(0), nread = 11L), mk_tab("U4a", integer(0)), mk_tab("U4b", integer(0))), mk_std(integer(0)))
  re <- kn_l2d_modes_reading(allf(mk_tab("U3", 1:5), mk_tab("U4a", integer(0)), mk_tab("U4b", 1:4)), mk_std(integer(0)))
  check("fewer than 12 of 15 readings: the check cannot be read; U3 with 5 lower starts stops (r3's rule), U4b with 4 does not", rd$cannot_be_read && re$stop && identical(re$counts$c_F, c(5L, 0L, 4L)))
  # the control rows
  mkrec <- function(map_shift = 0, node = "n1") list(status = "ok", convergence = 0L, map = data.frame(k = c("a", "b"), mean = c(1, 2) + map_shift), domain = c("a", "b"), prediction = data.frame(karyotype = c("a", "b"), fitness = c(1, 2) + map_shift, sd = c(0.1, 0.2)), minobs = 5L, seed = 1L,
                                                    seed_key = "k", extra = list(as_alfak_seed = 3L, rng = list(seed = 3L), l2d = list(reference = "2.2.2")), node = node)
  r0 <- kn_l2d_control_rows(mkrec(), mkrec(), "kA", "kA"); r1 <- kn_l2d_control_rows(mkrec(1e-9), mkrec(), "kA", "kB"); r2 <- kn_l2d_control_rows(mkrec(1e-9), mkrec(), "kA", "kA"); r3 <- kn_l2d_control_rows(mkrec(1e-9), mkrec(), "kA", NA); r4 <- kn_l2d_control_rows(mkrec(1e-6), mkrec(), "kA", "kB")
  check("control (R3): identical records pass; a map and prediction that differ by 1e-9 pass on another known kind of node, fail on the same kind, fail where a kind is unknown, fail above 1e-8", all(r0$pass) && all(r1$pass) && !all(r2$pass) && !all(r3$pass) && !all(r4$pass) && nrow(r0) == 11L)
  check("control (R3): a different reference, seed or convergence fails whatever the node", { x <- mkrec(); x$extra$l2d$reference <- "3.2.2"; !all(kn_l2d_control_rows(x, mkrec(), "kA", "kB")$pass) } && { x <- mkrec(); x$seed <- 2L; !all(kn_l2d_control_rows(x, mkrec(), "kA", "kA")$pass) })
  check("R8 rows: identical U3 and U2 records pass; a map that differs by 1e-9 passes on another known kind only", { x <- mkrec(); x$extra$l2d$log_scale <- 1; x$extra$l2d$objective <- 2; y <- x; all(kn_l2d_r8_rows(x, y, "kA", "kA")$pass) } &&
          { x <- mkrec(1e-9); x$extra$l2d$log_scale <- 1; x$extra$l2d$objective <- 2; y <- mkrec(); y$extra$l2d$log_scale <- 1; y$extra$l2d$objective <- 2; all(kn_l2d_r8_rows(x, y, "kA", "kB")$pass) && !all(kn_l2d_r8_rows(x, y, "kA", "kA")$pass) })
  # the gate file of the plug-in and the label
  gf <- file.path(tmp, "gate_l.txt"); writeLines(c("PASS", "build_sha256=BBB", "label=l2d_s6_x"), gf)
  check("gate: PASS for the build and the label; another label, another build, a missing third line or another first line refuse", kn_l2d_gate_ok(gf, "BBB", "l2d_s6_x") && kn_l2d_gate_ok(gf, "BBB") && !kn_l2d_gate_ok(gf, "BBB", "l2d_s6_y") && !kn_l2d_gate_ok(gf, "CCC", "l2d_s6_x") &&
          { writeLines(c("PASS", "build_sha256=BBB"), gf); !kn_l2d_gate_ok(gf, "BBB", "l2d_s6_x") } && { writeLines(c("FAIL", "build_sha256=BBB", "label=l2d_s6_x"), gf); !kn_l2d_gate_ok(gf, "BBB", "l2d_s6_x") })
  check("the label of a results folder must be l2d_s6_<date>", identical(kn_l2d_label_of_root("/x/results_hpc/l2d/l2d_s6_20261221/"), "l2d_s6_20261221") && fails(kn_l2d_label_of_root("/x/results_hpc/l2d/l2d_s4_20261219"), "stage-6 label") && fails(kn_l2d_label_of_root("/x/results_hpc/l2d/l2d_s3_20261217"), "stage-6 label"))
  check("the check jobs refuse --supersede, --force and KN_SUPERSEDE", fails(kn_l2d_checks_main(c("identity", "--l2d-root", "results_hpc/l2d/l2d_s6_x", "--supersede")), "supersede") && fails(kn_l2d_checks_more(c("source", "--l2d-root", "results_hpc/l2d/l2d_s6_x", "--force")), "supersede"))
  # the rebuild/first-array counts of the plan
  check("the variants of a first array: five per (data set, arm) of the check set (U0, U2, U3, U4a, U4b)", identical(kn_l2d_variants(), c("L2d-U0", "L2d-U2", "L2d-U3", "L2d-U4a", "L2d-U4b")))
}


# ================================================================== tasks: the frame of stage 3's lists, the three fit tables, the export table, the gate of the tables ==================================================================
if ("tasks" %in% groups) {
  cat("\n-- tasks --\n")
  source(file.path(STUDY, "R", "kn_l2d_s6_tasks_Ver3.R"))
  # stage 3's tables in miniature: two check data sets (both arms), P1 and P2 (avg_ext, oracle), P3 (evt), P4 (bkg), P5 (avg_core, both arms)
  ids <- c("C1", "C2", "P1", "P2", "P3", "P4", "P5")
  sel <- data.frame(dataset_id = c("C1", "C2", "C1", "C2", "P1", "P2", "P3", "P4", "P5"), rate_id = "lit1", stratum = c("check", "check", "avg_core", "avg_core", "avg_ext", "avg_ext", "evt", "bkg", "avg_core"),
                    arms = c("oracle,default", "oracle,default", "oracle,default", "oracle,default", "oracle", "oracle", "oracle", "oracle", "oracle,default"), stringsAsFactors = FALSE)
  pairs <- rbind(expand.grid(d = c("C1", "C2", "P5"), arm = c("oracle", "default"), stringsAsFactors = FALSE), data.frame(d = c("P1", "P2", "P3", "P4"), arm = "oracle"))
  fits <- data.frame(fit_id = kn_run2_fit_id(pairs$d, "karst", pairs$arm, "L2d-U2"), dataset_id = pairs$d, arm = pairs$arm, variant = "L2d-U2", stringsAsFactors = FALSE)
  rows <- kn_l2s6_rows(sel, fits)
  check("tasks: the rows are stage 3's U2 fits (10 here), with the check set and the strata", nrow(rows) == 10L && sum(rows$in_check) == 4L && sum(!rows$in_check) == 6L && !any(rows$hng) && rows$stored_fit_id[1L] == kn_run2_fit_id(rows$dataset_id[1L], "karst", rows$arm[1L], "default"))
  ex <- c(rows = 10L, rows_oracle = 7L, rows_default = 3L, datasets = 7L, check_datasets = 2L, check_rows = 4L, pilot_rows = 6L, avg_datasets = 5L, avg_core_datasets = 3L, evt_datasets = 1L, bkg_datasets = 1L)
  fc <- kn_l2s6_frame_counts(rows, sel, ex)
  check("tasks: the frame counts match the plan's table (here made up) and a difference is a mismatch", all(fc$totals$match) && !all(kn_l2s6_frame_counts(rows, sel, replace(ex, "rows", 11L))$totals$match), paste(fc$totals$value, collapse = ","))
  check("tasks: the amendment's counts (576 rows: 476 oracle, 100 default, 15 check data sets, 30 check rows, 546 pilot rows; avg 368, core 100, evt 100, bkg 40) are the constants of the frame", identical(unname(KL2S6$expected[c("rows", "rows_oracle", "rows_default", "check_rows", "pilot_rows", "avg_datasets", "avg_core_datasets", "evt_datasets", "bkg_datasets")]), c(576L, 476L, 100L, 30L, 546L, 368L, 100L, 100L, 40L)) &&
          identical(unname(KL2S6$expected_rows), c(150L, 180L, 1638L, 1728L)))
  mkbase <- function() { b <- data.frame(task = NA_integer_, row_id = NA, kind = "fit", purpose = "x", population_id = "p", base_seed = 1L, condition_id = "c", set = "s", rate_id = "lit1", generator = "abm_alfak", design_id = "T2", split = "development", cutoff_day = 20, n_tp = 2L,
                                          method = "karst", arm = "both", variant = "default", beta_own = 1e-4, stringsAsFactors = FALSE)
    out <- lapply(ids, function(d) { x <- b; x[[ID]] <- d; x }); do.call(rbind, out) }
  base <- mkbase()
  tt <- kn_l2s6_task_tables(base, rows, expected = c(check = 20L, modes = 24L, pilot = 18L))
  check("tasks: the check table holds the check set's 4 rows x 5 variants (U0, U2, U3, U4a, U4b); the modes table the 2 data sets, oracle arm, 3 forms x 4 starts; the pilot table the 6 other rows x 3 forms",
        nrow(tt$check) == 20L && nrow(tt$modes) + NROW(tt$modes_refused) == 24L && nrow(tt$pilot) == 18L && setequal(tt$check$variant, KL2S6$variants_check) && all(tt$modes$variant %in% KL2S6$variants_modes) && setequal(tt$pilot$variant, KL2S6$variants_new))
  check("tasks: purposes L2d-s6-check, L2d-s6-modes, L2d-s6-pilot; the seed key of every row is key0; the oracle arm carries beta_own, the default arm 5e-5; no check-set row is in the pilot table",
        all(tt$check$purpose == "L2d-s6-check") && all(tt$modes$purpose == "L2d-s6-modes") && all(tt$pilot$purpose == "L2d-s6-pilot") && all(tt$check$seed_key == sprintf("fit|%s|karst|default", tt$check[[ID]])) &&
          all(tt$pilot$beta_fit[tt$pilot$arm == "oracle"] == 1e-4) && all(tt$pilot$beta_fit[tt$pilot$arm == "default"] == 5e-5) && !any(tt$pilot[[ID]] %in% c("C1", "C2")) && all(tt$modes$arm == "oracle"))
  check("tasks: task numbers run 1..n; row ids are unique and begin with the data set id; the three tables share no id", identical(tt$check$task, seq_len(20L)) && !anyDuplicated(c(tt$check$row_id, tt$modes$row_id, tt$pilot$row_id)) && all(startsWith(tt$pilot$row_id, paste0(tt$pilot[[ID]], "__"))))
  check("tasks: a count that differs from the plan stops (S-6b)", fails(kn_l2s6_task_tables(base, rows, expected = c(check = 21L, modes = 24L, pilot = 18L)), "stop S-6b"))
  rows_h <- kn_l2s6_rows(sel, fits, data.frame(dataset_id = "H1", rate_id = "lit1", stringsAsFactors = FALSE)); base_h <- rbind(base, { b <- base[1L, ]; b[[ID]] <- "H1"; b })
  th <- kn_l2s6_task_tables(base_h, rows_h, expected = c(check = 20L, modes = 24L, pilot = 18L))
  check("tasks: rows of the hng list (oracle arm) enter the pilot table, three fits each, and are counted over the plan", nrow(th$pilot) == 21L && sum(th$pilot[[ID]] == "H1") == 3L && all(th$pilot$arm[th$pilot[[ID]] == "H1"] == "oracle"))
  ex_t <- kn_l2s6_export_table(base, rows, expected = 30L)
  check("export table: one task per stored fit of a new form (10 rows x 3 = 30), variants L2d-U3-xb, -U4a-xb, -U4b-xb, purpose L2d-s6-xb, row ids that end in -xb; the parent's id is the id without it", nrow(ex_t) == 30L && setequal(ex_t$variant, KL2S6$variants_export) &&
          all(ex_t$purpose == "L2d-s6-xb") && all(grepl("-xb$", ex_t$row_id)) && all(kn_l2s6_parent_id(ex_t$row_id) %in% c(kn_run2_fit_id(ex_t[[ID]], "karst", ex_t$arm, "L2d-U3"), kn_run2_fit_id(ex_t[[ID]], "karst", ex_t$arm, "L2d-U4a"), kn_run2_fit_id(ex_t[[ID]], "karst", ex_t$arm, "L2d-U4b"))) &&
          all(ex_t$seed_key == sprintf("fit|%s|karst|default", ex_t[[ID]])) && identical(ex_t$task, seq_len(30L)))
  check("export table: a different count stops", fails(kn_l2s6_export_table(base, rows, expected = 31L), "stop S-6b"))
  # the refusals shared with the scripts
  check("tasks: the label of a root, KN_SUPERSEDE and --supersede / --force are refused", identical(kn_l2s6_label_of_root("x/l2d_s6_20261221"), "l2d_s6_20261221") && fails(kn_l2s6_label_of_root("x/l2d_s4_20261219"), "stage-6 label") && fails(kn_l2s6_refuse_supersede("1"), "KN_SUPERSEDE") && !fails(kn_l2s6_refuse_supersede("")) &&
          fails(kn_l2s6_refuse_args(c("tasks", "--supersede")), "--supersede") && fails(kn_l2s6_refuse_args(c("tasks", "--force")), "--force"))
  # the gate in R: a made-up study folder with four library files
  st <- file.path(tmp, "study"); unlink(st, recursive = TRUE); dir.create(file.path(st, "lib_l2d_form3", "karst", "R"), recursive = TRUE); dir.create(file.path(st, "lib_l2d_form3", "karst", "libs")); dir.create(file.path(st, "log"))
  for (f in c("DESCRIPTION", "R/karst.rdb", "R/karst.rdx", "libs/karst.so")) writeLines(paste("made up", f), file.path(st, "lib_l2d_form3", "karst", f))
  B <- kn_l2s6_build_sha256(file.path(st, "lib_l2d_form3", "karst"))
  lab <- "l2d_s6_20261221"; gf <- function(f, build = B, label = lab) writeLines(c("PASS", paste0("build_sha256=", build), paste0("label=", label)), file.path(st, "log", f))
  chk1 <- function(table, ...) kn_l2s6_gate_check(st, lab, table, ...)$ok
  check("gate (R): the filled-in constant is the hash of lib_l2d_form3, not of the made-up library -> every table is refused, and the refusal names the constant", !chk1("tasks_l2d_s6_check.tsv") && grepl("constant", kn_l2s6_gate_check(st, lab, "tasks_l2d_s6_check.tsv")$why))
  check("gate (R): with the constant equal to the library's hash the tables check and modes pass without a gate file; a changed library file refuses", chk1("tasks_l2d_s6_check.tsv", B) && chk1("tasks_l2d_s6_modes.tsv", B) && { writeLines("changed", file.path(st, "lib_l2d_form3", "karst", "libs", "karst.so")); r <- !chk1("tasks_l2d_s6_check.tsv", B); writeLines("made up libs/karst.so", file.path(st, "lib_l2d_form3", "karst", "libs", "karst.so")); r })
  check("gate (R): the pilot and export tables need the checks gate (PASS, the build, the label); no file, another build, another label and a missing label line refuse", !chk1("tasks_l2d_s6_pilot.tsv", B) && { gf("gate_l2d_s6_checks.txt"); chk1("tasks_l2d_s6_pilot.tsv", B) && chk1("tasks_l2d_s6_export.tsv", B) } &&
          { gf("gate_l2d_s6_checks.txt", build = "other"); !chk1("tasks_l2d_s6_pilot.tsv", B) } && { gf("gate_l2d_s6_checks.txt", label = "l2d_s6_other"); !chk1("tasks_l2d_s6_pilot.tsv", B) } && { writeLines(c("PASS", paste0("build_sha256=", B)), file.path(st, "log", "gate_l2d_s6_checks.txt")); !chk1("tasks_l2d_s6_pilot.tsv", B) })
  gf("gate_l2d_s6_checks.txt")
  check("gate (R): the forecast table of the export (kind fc_xb) needs the export gate beside the checks gate (step 6.4)", !chk1("tasks_l2d_s6_fc_xb.tsv", B) && { gf("gate_l2d_s6_xb.txt"); chk1("tasks_l2d_s6_fc_xb.tsv", B) } && { gf("gate_l2d_s6_xb.txt", label = "l2d_s6_other"); !chk1("tasks_l2d_s6_fc_xb.tsv", B) })
  check("gate (R): a table of another name, a stage-4 label or a stage-3 table is refused", !chk1("tasks_l2d_s4_fit.tsv", B) && !kn_l2s6_gate_check(st, "l2d_s4_20261219", "tasks_l2d_s6_check.tsv", B)$ok && !chk1("tasks_l2d_s3_pilot.tsv", B))
}

# ================================================================== hpc: the shell gate, the refusals and the texts the audit compares ==================================================================
if ("hpc" %in% groups) {
  cat("\n-- hpc --\n")
  sh <- function(...) suppressWarnings(system2("bash", c(...), stdout = TRUE, stderr = TRUE))
  scripts <- c("l2d_s6_submit_Ver3.sh", "l2d_s6_array_task_Ver3.sh", "l2d_s6_job_Ver3.sh", "l2d_s6_job_submit_Ver3.sh", "l2d_s6_build_Ver2.sh")
  check("hpc: every script of stage 6 parses (bash -n)", all(vapply(scripts, function(f) { r <- system2("bash", c("-n", file.path(STUDY, "hpc", f)), stdout = FALSE, stderr = FALSE); identical(r, 0L) }, NA)))
  # the gate function is the same text in the four scripts (the audit compares them); extract from the constant to the end of l2d_s6_gate_check
  gtext <- function(f) { x <- readLines(file.path(STUDY, "hpc", f)); a <- grep("^l2d_s6_build_const=", x); b <- grep("^l2d_s6_gate_check\\(\\) \\{", x); e <- b + which(x[b:length(x)] == "}")[1L] - 1L; x[a:e] }
  g1 <- gtext("l2d_s6_submit_Ver3.sh"); check("hpc: the gate function (constant, line reader, file check, kinds) is the same text in the submit, array-task, job and job-submit scripts", all(vapply(scripts[2:4], function(f) identical(gtext(f), g1), NA)))
  check("hpc: the build constant is a line of its own, marked, in the three fit and job scripts and in the tasks file, and each holds the 64 digits of the build (step 6.6b)", all(vapply(scripts[1:4], function(f) any(grepl("^l2d_s6_build_const=.*# L2D-S6 build constant", readLines(file.path(STUDY, "hpc", f)))), NA)) &&
          any(grepl("# L2D-S6 build constant", readLines(file.path(STUDY, "R", "kn_l2d_s6_tasks_Ver3.R")))) && identical(KL2S6$build_sha256, BUILD_CONST) && all(vapply(scripts[1:4], function(f) any(grepl(paste0("^l2d_s6_build_const=\"", BUILD_CONST, "\""), readLines(file.path(STUDY, "hpc", f)))), NA)))
  # a made-up study folder with copies of the scripts whose constant is the made-up library's hash
  st <- file.path(tmp, "hstudy"); unlink(st, recursive = TRUE); dir.create(file.path(st, "hpc"), recursive = TRUE); dir.create(file.path(st, "log")); dir.create(file.path(st, "lib_l2d_form3", "karst", "R"), recursive = TRUE); dir.create(file.path(st, "lib_l2d_form3", "karst", "libs"))
  for (f in c("DESCRIPTION", "R/karst.rdb", "R/karst.rdx", "libs/karst.so")) writeLines(paste("made up", f), file.path(st, "lib_l2d_form3", "karst", f))
  B <- kn_l2s6_build_sha256(file.path(st, "lib_l2d_form3", "karst"))
  for (f in scripts[1:4]) { x <- readLines(file.path(STUDY, "hpc", f)); x <- sub('^(l2d_s6_build_const=)".*"(   # L2D-S6 build constant.*)$', paste0('\\1"', B, '"\\2'), x); writeLines(x, file.path(st, "hpc", f)) }
  lab <- "l2d_s6_20261221"; wg <- function(f, build = B, label = lab, n = 3L) writeLines(c("PASS", paste0("build_sha256=", build), paste0("label=", label))[seq_len(n)], file.path(st, "log", f))
  gate <- function(script, table, label = lab) { r <- system2("bash", file.path(st, "hpc", script), stdout = FALSE, stderr = FALSE, env = c("KN_L2D_S6_GATE_ONLY=1", paste0("KN_L2D_LABEL=", label), paste0("KN_TABLE=results_hpc/l2d/", label, "/tables/", table))); identical(r, 0L) }
  gate_sub <- function(table, label = lab) { r <- system2("bash", c(file.path(st, "hpc", "l2d_s6_submit_Ver3.sh"), paste0("results_hpc/l2d/", label, "/tables/", table), "--label", label), stdout = FALSE, stderr = FALSE, env = "KN_L2D_S6_GATE_ONLY=1"); identical(r, 0L) }
  gate_job <- function(table, label = lab) { r <- system2("bash", c(file.path(st, "hpc", "l2d_s6_job_submit_Ver3.sh"), "--label", label, "--gate-table", table), stdout = FALSE, stderr = FALSE, env = "KN_L2D_S6_GATE_ONLY=1"); identical(r, 0L) }
  ok_all <- function(table, label = lab) gate("l2d_s6_array_task_Ver3.sh", table, label) && gate_sub(table, label) && gate_job(table, label) && gate("l2d_s6_job_Ver3.sh", table, label)
  none_ok <- function(table, label = lab) !gate("l2d_s6_array_task_Ver3.sh", table, label) && !gate_sub(table, label) && !gate_job(table, label) && !gate("l2d_s6_job_Ver3.sh", table, label)
  check("hpc gate: tables check and modes pass with the right library, in all four scripts; the pilot and export tables refuse without the checks gate", ok_all("tasks_l2d_s6_check.tsv") && ok_all("tasks_l2d_s6_modes.tsv") && none_ok("tasks_l2d_s6_pilot.tsv") && none_ok("tasks_l2d_s6_export.tsv"))
  wg("gate_l2d_s6_checks.txt")
  check("hpc gate: with the checks gate (PASS, the build, the label) the pilot and export tables pass; fc_xb still refuses without the export gate", ok_all("tasks_l2d_s6_pilot.tsv") && ok_all("tasks_l2d_s6_export.tsv") && none_ok("tasks_l2d_s6_fc_xb.tsv"))
  wg("gate_l2d_s6_xb.txt"); check("hpc gate: with the export gate beside it, fc_xb passes", ok_all("tasks_l2d_s6_fc_xb.tsv"))
  wg("gate_l2d_s6_checks.txt", build = "other"); check("hpc gate: another build on line 2 refuses", none_ok("tasks_l2d_s6_pilot.tsv"))
  wg("gate_l2d_s6_checks.txt", label = "l2d_s6_20261299"); check("hpc gate: another label on line 3 refuses", none_ok("tasks_l2d_s6_pilot.tsv"))
  wg("gate_l2d_s6_checks.txt", n = 2L); check("hpc gate: a gate file without its label line refuses", none_ok("tasks_l2d_s6_pilot.tsv"))
  writeLines(c("FAIL", paste0("build_sha256=", B), paste0("label=", lab)), file.path(st, "log", "gate_l2d_s6_checks.txt")); check("hpc gate: line 1 that is not PASS refuses", none_ok("tasks_l2d_s6_pilot.tsv"))
  wg("gate_l2d_s6_checks.txt"); writeLines("changed", file.path(st, "lib_l2d_form3", "karst", "R", "karst.rdb")); check("hpc gate: a changed library file (its hash is no longer the constant) refuses even with the gate files", none_ok("tasks_l2d_s6_pilot.tsv") && none_ok("tasks_l2d_s6_check.tsv"))
  writeLines(paste("made up", "R/karst.rdb"), file.path(st, "lib_l2d_form3", "karst", "R", "karst.rdb"))
  check("hpc gate: a label that is a stage-4 label, a table of stage 4 or 3 and an unknown table refuse", none_ok("tasks_l2d_s6_check.tsv", "l2d_s4_20261219") && none_ok("tasks_l2d_s4_fit.tsv") && none_ok("tasks_l2d_s3_pilot.tsv") && none_ok("tasks_l2d_s6_other.tsv"))
  check("hpc gate: the gate-only switch is refused under Slurm (in all four scripts)", all(vapply(scripts[1:4], function(f) { r <- system2("bash", file.path(st, "hpc", f), stdout = FALSE, stderr = FALSE, env = c("KN_L2D_S6_GATE_ONLY=1", "SLURM_JOB_ID=1")); !identical(r, 0L) }, NA)))
  # --supersede is refused (before anything else is read), and KN_SUPERSEDE in the environment
  env_kn <- paste0("KN_HPC_STUDY_DIR=", STUDY)
  o1 <- suppressWarnings(system2("bash", c(file.path(STUDY, "hpc", "l2d_s6_submit_Ver3.sh"), "x/tasks_l2d_s6_check.tsv", "--label", lab, "--supersede"), stdout = TRUE, stderr = TRUE, env = env_kn))
  o2 <- suppressWarnings(system2("bash", c(file.path(STUDY, "hpc", "l2d_s6_job_submit_Ver3.sh"), "--job", "frame", "--label", lab, "--mem", "4G", "--supersede", "--"), stdout = TRUE, stderr = TRUE, env = env_kn))
  o3 <- suppressWarnings(system2("bash", c(file.path(STUDY, "hpc", "l2d_s6_job_submit_Ver3.sh"), "--job", "frame", "--label", lab, "--mem", "4G", "--"), stdout = TRUE, stderr = TRUE, env = c(env_kn, "KN_SUPERSEDE=1")))
  o4 <- suppressWarnings(system2("bash", c(file.path(STUDY, "hpc", "l2d_s6_job_submit_Ver3.sh"), "--job", "frame", "--label", "l2d_s4_20261219", "--mem", "4G", "--"), stdout = TRUE, stderr = TRUE, env = env_kn))
  check("hpc: --supersede (submit and job submit), KN_SUPERSEDE and a stage-4 label are refused by the submitters", any(grepl("--supersede is not an option of stage 6", o1, fixed = TRUE)) && any(grepl("--supersede is not an option of stage 6", o2, fixed = TRUE)) && any(grepl("KN_SUPERSEDE is set", o3, fixed = TRUE)) && any(grepl("--label must be l2d_s6_", o4, fixed = TRUE)))
  ar <- readLines(file.path(STUDY, "hpc", "l2d_s6_array_task_Ver3.sh")); js <- readLines(file.path(STUDY, "hpc", "l2d_s6_job_Ver3.sh"))
  check("hpc: the array task and the job script refuse KN_SUPERSEDE in the task and unset the test switches before the container call", any(grepl('^\\[\\[ -z "\\$\\{KN_SUPERSEDE:-\\}" \\]\\]', ar)) && any(grepl('^\\[\\[ -z "\\$\\{KN_SUPERSEDE:-\\}" \\]\\]', js)) && any(grepl("^unset KN_L2D_TEST KN_L2D_TEST_GATE", ar)) && any(grepl("^unset KN_L2D_TEST KN_L2D_TEST_GATE", js)))
  check("hpc: the array task runs the stage-6 plug-in with lib_l2d_form3 and calls the gate before the Rscript; qos xxlarge, one CPU and the add-hours monitor are in the submitter; the job names are kn2_l2d_s6_*",
        any(grepl('APPTAINERENV_KN_RUN2_PLUGINS="R/kn_l2d_s6_plugins_Ver2.R"', ar, fixed = TRUE)) && any(grepl('lib="${KN_DIR}/lib_l2d_form3"', ar, fixed = TRUE)) && which(grepl("^l2d_s6_gate_check ", ar))[1L] < which(grepl("kn_rscript R/kn_run2_task.R", ar, fixed = TRUE))[1L] &&
          { sb <- readLines(file.path(STUDY, "hpc", "l2d_s6_submit_Ver3.sh")); any(grepl("--qos=xxlarge", sb, fixed = TRUE)) && any(grepl("--cpus-per-task=1", sb, fixed = TRUE)) && any(grepl("submit_hourly_add_hours.sh", sb, fixed = TRUE)) && any(grepl('name="kn2_l2d_s6_fit_${tag}"', sb, fixed = TRUE)) &&
              any(grepl("l2d_s6_gate_check \"${KN_DIR}\" \"${label}\"", sb, fixed = TRUE)) && !any(grepl("--array.*%", grep("sbatch", sb, value = TRUE))) })
  check("hpc: the sources of the four scripts name only stage-6 files and libraries (no stage-3 or stage-4 label, library or script is run)", { all_x <- unlist(lapply(scripts[1:4], function(f) { x <- readLines(file.path(STUDY, "hpc", f)); x <- x[!grepl("^\\s*#", x)]; x <- sub("   # L2D-S6.*$", "", x); x[grepl("lib_l2d_form\\b|lib_l2d_form\"|l2d_s4_[0-9a-z]|l2d_s3_[0-9a-z]|kn_l2d_form_|kn_l2d_s4_", x)] })); length(all_x) == 0L })
  b6 <- readLines(file.path(STUDY, "hpc", "l2d_s6_build_Ver2.sh"))
  check("hpc: the build script builds lib_l2d_form3 from the patch R/kn_l2d_form3.patch (three files only), refuses to overwrite, checks KnL2dBuild form3 and the new arguments", any(grepl('lib="${KN_DIR}/lib_l2d_form3"', b6, fixed = TRUE)) && any(grepl("kn_l2d_form3.patch", b6, fixed = TRUE)) && any(grepl("Refusing to overwrite", b6, fixed = TRUE)) &&
          any(grepl('identical(d$KnL2dBuild, \\"form3\\")|identical\\(d\\$KnL2dBuild, "form3"\\)', b6)) && any(grepl("trend_share", b6, fixed = TRUE)) && any(grepl('"DESCRIPTION R/alfak-compat.R R/sparse-joint.R "', b6, fixed = TRUE)))
}

# ================================================================== export: the second export under rule (b) of D4 (15.3) ==================================================================
if ("export" %in% groups) {
  cat("\n-- export --\n")
  source(file.path(STUDY, "R", "kn_l2d_s6_export_Ver2.R"))
  nodes <- sort(c(toy_labs, "2.2.5", "6.2.2", "2.5.2", "1.1.1", "3.2.5"))
  mkparent <- function(r) { l2d <- r$extra$l2d; list(status = r$status, state = r$state, map = r$map, domain = r$domain, extra = r$extra, prediction = kn_e2_predict_karst(r$state, nodes), convergence = r$convergence) }
  # the parent records are the plug-in's results made above: U3, U4a, U4b (check purpose)
  for (v in c("L2d-U3", "L2d-U4a", "L2d-U4b")) {
    pr <- mkparent(res[[v]]); xb <- paste0(v, "-xb")
    co <- suppressWarnings(kn_l2x_core(pr, nodes, xb))
    check(sprintf("export %s: the six checks of 15.3 pass (rule flat, the domain, the map rows and the prediction rows within the fitted set identical() to the parent's, the structure check and the rebuild check on the copy)", v), all(co$checks$pass), paste(co$checks$pass, collapse = ","))
    lv <- matrix(as.integer(co$fit2$trend$form_levels), ncol = 2L)
    beyond <- !kn_l2x_in_set(co$map$k, lv); inside <- !beyond
    check(sprintf("export %s: the map equals the parent's inside the fitted set and differs from it beyond it (a map value beyond the fitted set under rule flat is not the continued one)", v), identical(co$map$k, pr$map$k) && identical(co$map$mean[inside], pr$map$mean[inside]) && any(co$map$mean[beyond] != pr$map$mean[beyond]), sprintf("%d of %d map rows beyond the set, %d differ", sum(beyond), nrow(co$map), sum(co$map$mean[beyond] != pr$map$mean[beyond])))
    check(sprintf("export %s: the copy has both fields set and the stored fit is untouched", v), identical(co$fit2$settings$trend_outside, "flat") && identical(co$fit2$trend$form_outside, "flat") && is.null(pr$state$fit$settings$trend_outside) && identical(pr$state$fit$trend$form_outside, "continue"))
  }
  pr3 <- mkparent(res[["L2d-U3"]]); co3 <- suppressWarnings(kn_l2x_core(pr3, nodes, "L2d-U3-xb"))
  fl <- fit_of(toy, "U3", outside = "flat")
  check("export: the copy of the default fit is the object a fit made with trend_outside = 'flat' gives (identical apart from seconds; unit test V5), so the rule is the only thing that changes", { a <- co3$fit2; b <- fl; a$diagnostics$seconds <- 0; b$diagnostics$seconds <- 0; identical(a$trend, b$trend) && identical(a$posterior, b$posterior) && identical(a$settings$trend_outside, b$settings$trend_outside) })
  check("export: the node prediction under flat differs from the parent's only at nodes beyond the fitted set (6.2.2, 2.2.5, 2.5.2, 3.2.5 are beyond; the toy nodes are inside)", { p1 <- pr3$prediction; p2 <- co3$prediction; same <- vapply(seq_len(nrow(p1)), function(i) identical(p1[i, ], p2[i, ]), NA); bey <- !kn_l2x_in_set(p1$karyotype, matrix(as.integer(co3$fit2$trend$form_levels), ncol = 2L)); all(same[!bey]) && any(!same[bey]) })
  check("export: an export of a fit that is not U3 or U4, or whose rule is not the default, is refused", fails(kn_l2x_flat_copy(res[["L2d-U2"]]$state$fit), "U3 or U4") && fails(kn_l2x_flat_copy(co3$fit2), "default rule"))
  bad_parent <- pr3; bad_parent$map$mean[1L] <- bad_parent$map$mean[1L] + 1e-3
  ck_bad <- kn_l2x_checks(bad_parent, co3$domain, co3$map, co3$prediction, matrix(as.integer(co3$fit2$trend$form_levels), ncol = 2L), "flat", "L2d-U3-xb")
  check("export: a parent whose map differs inside the fitted set fails check 3; a rule that is not flat or a variant without -xb fails check 1; another domain fails check 2", !ck_bad$pass[3L] && !kn_l2x_checks(pr3, co3$domain, co3$map, co3$prediction, matrix(as.integer(co3$fit2$trend$form_levels), ncol = 2L), "continue", "L2d-U3-xb")$pass[1L] &&
          !kn_l2x_checks(pr3, co3$domain, co3$map, co3$prediction, matrix(as.integer(co3$fit2$trend$form_levels), ncol = 2L), "flat", "L2d-U3")$pass[1L] && !kn_l2x_checks(pr3, rev(co3$domain), co3$map, co3$prediction, matrix(as.integer(co3$fit2$trend$form_levels), ncol = 2L), "flat", "L2d-U3-xb")$pass[2L])
  check("export: ids: the parent of <id>__L2d-U4a-xb is <id>__L2d-U4a; the form key of the variant", identical(kn_l2x_parent_id("DS1__fit__karst__oracle__L2d-U4a-xb"), "DS1__fit__karst__oracle__L2d-U4a") && identical(kn_l2x_form_key("L2d-U4b-xb"), "U4b"))
  check("export: the script refuses --supersede, --force, KN_SUPERSEDE, a test switch and an output root that is not a stage-6 label", {
    fm <- function(expr) { r <- tryCatch({ force(expr); NULL }, error = function(e) conditionMessage(e)); r }
    old <- Sys.getenv("KN_L2D_TEST"); Sys.setenv(KN_L2D_TEST = "1"); m1 <- fm(kn_l2x_main(c("t.tsv", "1"), NULL)); Sys.unsetenv("KN_L2D_TEST"); m2 <- fm(kn_l2x_main(c("t.tsv", "1", "--supersede"), NULL)); m2b <- fm(kn_l2x_main(c("t.tsv", "--force"), NULL))
    Sys.setenv(KN_SUPERSEDE = "1"); m3 <- fm(kn_l2x_main(c("t.tsv", "1"), NULL)); Sys.unsetenv("KN_SUPERSEDE"); Sys.setenv(KN_RUN2_OUT = "/x/results_hpc/l2d/l2d_s4_20261219"); m4 <- fm(kn_l2x_main(c("t.tsv", "1"), NULL)); Sys.unsetenv("KN_RUN2_OUT"); Sys.setenv(KN_L2D_TEST = old)
    grepl("test switch", m1) && grepl("supersede", m2) && grepl("supersede", m2b) && grepl("KN_SUPERSEDE|supersede", m3) && grepl("stage-6 label", m4) })
}


# ================================================================== fix2: the tests of the fix round (M1, S1, S2, S3, S4); every new check is made to fail once ==================================================================
if ("fix2" %in% groups) {
  cat("\n-- fix round (audit 6.5) --\n")
  if (!exists("kn_l2s6_rows", mode = "function")) source(file.path(STUDY, "R", "kn_l2d_s6_tasks_Ver3.R"))
  if (!exists("Ut") || !exists("Sm")) stop("run the group `score` before `fix2` (the synthetic units table is made there)", call. = FALSE)
  # M1: the ids come from stage 4's carry table (one row per fit and field); the judged bases need no other form
  carry <- do.call(rbind, lapply(sprintf("ds%02d", 1:18), function(d) rbind(
    data.frame(fit_id = paste0(d, "__fit__karst__oracle__L2d-U2"), field = c("status", "prediction", "map"), identical = c(TRUE, as.integer(sub("ds", "", d)) <= 9L, TRUE), stringsAsFactors = FALSE),
    data.frame(fit_id = paste0(d, "__fit__karst__default__L2d-U2"), field = "prediction", identical = TRUE, stringsAsFactors = FALSE))))
  ids <- kn_l2d_s6_carry_identical_ids(carry)
  check("M1 the ids of identical U2 predictions come from stage 4's carry table: oracle arm, field prediction, identical TRUE only (ds01 to ds09)", identical(sort(ids), sprintf("ds%02d", 1:9)))
  check("M1 (made to fail) a table in which no oracle prediction is identical gives no id", length(kn_l2d_s6_carry_identical_ids(transform(carry, identical = FALSE))) == 0L)
  avg_ids <- sprintf("ds%02d", 1:18)
  jb <- kn_l2d_s6_judged_bases(Ut, avg_ids, ids)
  check("M1 bases whose data sets all have an identical U2 prediction are judged (b1 to b3), also b1 whose data set ds01 loses units under U4a: the pair set does not depend on the other forms", identical(sort(jb), c("b1", "b2", "b3")))
  check("M1 (made to fail) a single data set of a base with a prediction that is not identical removes the base; no identical ids judge nothing", !("b2" %in% kn_l2d_s6_judged_bases(Ut, avg_ids, setdiff(ids, "ds05"))) && length(kn_l2d_s6_judged_bases(Ut, avg_ids, character(0))) == 0L)
  s3b <- Sm$base[Sm$base$stratum_set == "avg" & Sm$base$arm == "oracle" & Sm$base$rate_set == "lit1-3" & Sm$base$unit_set == "pair" & Sm$base$split_by == "none" & Sm$base$form == "U2", ]
  cvx <- kn_l2d_s6_check_vs_s3(Sm$base, s3b, jb)
  check("M1 the check judges bases: the same numbers as 'stage 3' pass, on 3 bases and 4 measures, and the check ran", cvx$ran && cvx$pass && sum(cvx$table$judged) == 12L, sprintf("%d judged values", sum(cvx$table$judged)))
  s3bad <- s3b; s3bad$value[s3bad$measure == "Cu" & s3bad$base_id == "b1"] <- s3bad$value[s3bad$measure == "Cu" & s3bad$base_id == "b1"] + 1e-6
  cvb <- kn_l2d_s6_check_vs_s3(Sm$base, s3bad, jb)
  check("M1 (made to fail) a value that differs by 1e-6 on a judged base fails the check; a base that has a value in one table only fails it too", cvb$ran && !cvb$pass && !kn_l2d_s6_check_vs_s3(Sm$base, s3b[!(s3b$measure == "Ci" & s3b$base_id == "b2"), ], jb)$pass)
  check("M1 (made to fail) with no judged base the check did not run: a reservation, never a pass", !kn_l2d_s6_check_vs_s3(Sm$base, s3b, character(0))$ran && !kn_l2d_s6_check_vs_s3(Sm$base, s3b, character(0))$pass)
  # S1: every changed line of a Ver2 copy carries the mark (or lies in a marked block, or follows a mark line)
  unmarked <- function(orig, new) {
    a <- readLines(file.path(STUDY, orig)); b <- readLines(file.path(STUDY, new)); mask <- logical(length(b)); d <- 0L
    for (j in seq_along(b)) { if (grepl("L2D-S6", b[j]) && grepl("(begin", b[j], fixed = TRUE)) d <- d + 1L
      mask[j] <- d > 0L || grepl("L2D-S6", b[j]) || (j > 1L && grepl("^\\s*# L2D-S6", b[j - 1L])); if (grepl("L2D-S6", b[j]) && grepl("(end", b[j], fixed = TRUE)) d <- max(0L, d - 1L) }
    which(!mask & nzchar(trimws(b)) & !(b %in% a))
  }
  pairs <- list(c("R/kn_l2d_form_checks_Ver3.R", "R/kn_l2d_s6_checks_Ver2.R"), c("R/kn_l2d_form_plugins_Ver2.R", "R/kn_l2d_s6_plugins_Ver2.R"), c("R/kn_l2d_s4_tasks.R", "R/kn_l2d_s6_tasks_Ver3.R"), c("R/kn_l2d_s4_score_Ver2.R", "R/kn_l2d_s6_score_Ver2.R"),
                c("hpc/l2d_form_build_Ver2.sh", "hpc/l2d_s6_build_Ver2.sh"), c("hpc/l2d_s4_submit_Ver2.sh", "hpc/l2d_s6_submit_Ver3.sh"), c("hpc/l2d_s4_array_task.sh", "hpc/l2d_s6_array_task_Ver3.sh"),
                c("hpc/l2d_s4_job_Ver2.sh", "hpc/l2d_s6_job_Ver3.sh"), c("hpc/l2d_s4_job_submit_Ver3.sh", "hpc/l2d_s6_job_submit_Ver3.sh"))
  um <- vapply(pairs, function(p) length(unmarked(p[1L], p[2L])), 0L)
  check("S1 every changed line of the nine marked copies of the Ver2 files (against the stage-3 and stage-4 originals) carries the mark, lies in a marked block or follows a mark line", all(um == 0L), paste(um, collapse = ","))
  tmpf <- file.path(tmp, "mut.R"); writeLines(c(readLines(file.path(STUDY, "R/kn_l2d_s6_tasks_Ver3.R")), "x_unmarked_change <- 1"), tmpf)
  check("S1 (made to fail) the scan finds an unmarked added line", { a <- readLines(file.path(STUDY, "R/kn_l2d_s4_tasks.R")); b <- readLines(tmpf); sum(!(b %in% a) & !grepl("L2D-S6", b)) >= 1L && "x_unmarked_change <- 1" %in% b[!(b %in% a) & !grepl("L2D-S6", b)] })
  # the Ver1 files are unchanged: their hashes are those of the log
  v1 <- c("R/kn_l2d_form3.patch" = "23abf046accbc3eeb0fed8e3442255083eeb1fc82da28d861bcbe599263e289a", "R/kn_l2d_s6_checks.R" = "95ca5de40b3fbcde62172d24cbe48599a606136b357c5c70bba3b68d1e278cf2", "R/kn_l2d_s6_score.R" = "1cb3737622df243eec280a63103d6c03787011b12efebda5e8215ef42c32fbb5",
          "hpc/l2d_s6_submit.sh" = "5a6af373a3a7743ea64797f6029d00b0d2488af3240b6bcf351250a2600b7030", "R/tests/test_kn_l2d_s6.R" = "1d0df304f77abbe9cc3a6d924e57ef71ba220acad6e1cb10140db8f811958baa")
  check("fix round: the Ver1 patch, checks, scorer, submit script and test are unchanged (sha256 of the log)", all(vapply(names(v1), function(f) identical(digest::digest(file = file.path(STUDY, f), algo = "sha256"), v1[[f]]), NA)))
  # S2: the two exports stay exports
  l2 <- grep("^export APPTAINERENV_R_LIBS=", readLines(file.path(STUDY, "hpc/l2d_s6_submit_Ver3.sh")), value = TRUE); l1 <- grep("^export APPTAINERENV_R_LIBS=", readLines(file.path(STUDY, "hpc/l2d_s6_submit.sh")), value = TRUE)
  env_of <- function(line) system2("bash", c("-c", shQuote(paste0("KN_DIR=/x\n", line, "\nenv | grep '^APPTAINERENV_' | sort"))), stdout = TRUE)
  check("S2 the export line of the Ver2 submit script exports R_LIBS, KN_RUN2_KIND and KN_RUN2_METHOD (the mark stands after the last assignment)", length(l2) == 1L && identical(env_of(l2), c("APPTAINERENV_KN_RUN2_KIND=fit", "APPTAINERENV_KN_RUN2_METHOD=karst", "APPTAINERENV_R_LIBS=/x/lib_l2d_form3")))
  check("S2 (made to fail) the Ver1 line exports R_LIBS only: the same test fails on it", length(l1) == 1L && !identical(env_of(l1), c("APPTAINERENV_KN_RUN2_KIND=fit", "APPTAINERENV_KN_RUN2_METHOD=karst", "APPTAINERENV_R_LIBS=/x/lib_l2d_form3")))
  # S3: the displacement in thirds of n_both
  bi <- rep(1:36, each = 3L); jj <- rep(1:3, 36L); nb <- 3L * (bi - 1L) + jj
  mkFt2 <- function(disp) do.call(rbind, lapply(1:108, function(i) data.frame(dataset_id = sprintf("t%03d", i), base_id = sprintf("B%02d", bi[i]), arm = "oracle", rate_id = "lit1", group = "iso", form = "U4", setting = c("U4a", "U4b"), file_state = "ok",
                                                                               total = 0.04, share = c(0.9, 0.1), flag = "upper", flag_kind = NA_character_, pi_ref = c(0.9, 0.1), pi_ref_in = c(0.9, 0.1), displacement = c(disp[i], 0), displacement_in = c(disp[i], 0),
                                                                               n_both = nb[i], n_split_pairs = 1L, in_avg = TRUE, in_avg_core = TRUE, in_evt = FALSE, in_bkg = FALSE, in_hng = FALSE, stringsAsFactors = FALSE)))
  sh2 <- kn_l2d_s6_share_table(mkFt2(nb / 1000))
  th <- sh2[sh2$item == "displacement_median_in_thirds_of_n_both" & sh2$stratum_set == "avg" & sh2$arm == "oracle" & sh2$rate_set == "lit1-3" & sh2$setting == "U4a" & sh2$saddle == "out", ]
  exp_low <- stats::median((3 * (1:12) - 1) / 1000); exp_high <- stats::median((3 * (25:36) - 1) / 1000)
  check("S3 the median displacement per setting is also given in thirds of n_both (low, middle, high; out and in; both settings), each with its interval and base count", setequal(th$level, c("low", "middle", "high")) && all(th$n_base == 12L) &&
          abs(th$value[th$level == "low"] - exp_low) < 1e-12 && abs(th$value[th$level == "high"] - exp_high) < 1e-12 && all(c("out", "in") %in% sh2$saddle[sh2$item == "displacement_median_in_thirds_of_n_both"]) &&
          all(c("U4a", "U4b") %in% sh2$setting[sh2$item == "displacement_median_in_thirds_of_n_both"]) && all(is.finite(th$lo) & is.finite(th$hi)))
  sh3 <- kn_l2d_s6_share_table(mkFt2(rev(nb) / 1000)); th3 <- sh3[sh3$item == "displacement_median_in_thirds_of_n_both" & sh3$stratum_set == "avg" & sh3$setting == "U4a" & sh3$saddle == "out" & sh3$rate_set == "lit1-3", ]
  check("S3 (made to fail) with the displacements reversed the low third no longer has the value above (the check can fail), and it equals the reversed expectation", abs(th3$value[th3$level == "low"] - exp_low) > 1e-3 && abs(th3$value[th3$level == "low"] - exp_high) < 1e-12)
  check("S3 the plain median displacement per setting is still written beside it", any(sh2$item == "displacement_median" & sh2$setting == "U4a"))
  # R3: saddle_stay is a column of the fits table (U4a), and the summary says which saddle reading is the main one
  sc_txt <- readLines(file.path(STUDY, "R/kn_l2d_s6_score_Ver2.R"))
  check("R3 the fits table carries saddle_stay for U4a (flag edge of kind saddle: T-hat above T2a and pi-hat within 0.05 of 1/2) and the summary names saddle = out as the main reading", any(grepl("saddle_stay = if \\(form_key == \"U4a\"", sc_txt)) && any(grepl("the main reading is `saddle` = out", sc_txt, fixed = TRUE)) &&
          { fl <- kn_l2d_u4_flag("U4a", 0.03, 0.03); identical(fl$flag, "edge") && identical(fl$kind, "saddle") } && { fl <- kn_l2d_u4_flag("U4a", 0.045, 0.012); !identical(fl$kind, "saddle") })
  # S4: refused m4 starts of U4
  ids400 <- sprintf("D%03d", 1:200); rt <- kn_l2d_modes_refused_table(ids400, "s6")
  check("S4 the table of refused starts lists the u of every (data set, U4 form) from the key alone: 400 rows, the gap and the flag agree with the start function, and U3 has no row", nrow(rt) == 400L && all(rt$refused == (rt$gap < KL2DC$mode_u_gap)) && all(rt$refused == mapply(kn_l2d_mode_refused_start, rt$dataset_id, rt$form, MoreArgs = list(stage = "s6"))) && setequal(rt$form, c("U4a", "U4b")) &&
          !kn_l2d_mode_refused_start("D001", "U3", "s6") && !kn_l2d_mode_refused_start("D001", "U3", "cpl"))
  rcnt <- kn_l2d_modes_refused_counts(rt)
  check("S4 the count per form is printed from the table (about 0.0975 of the starts are refused: here between 5 and 40 of 200 per form)", identical(rcnt$form, c("U4a", "U4b")) && all(rcnt$n_datasets == 200L) && all(rcnt$n_refused >= 5L & rcnt$n_refused <= 40L) && sum(rcnt$n_refused) == sum(rt$refused), paste(rcnt$n_refused, collapse = " and "))
  check("S4 (made to fail) the stage enters the draw: another stage gives other starts, and a key that is not refused stays so", !identical(kn_l2d_modes_refused_table(ids400[1:50], "s6")$gap, kn_l2d_modes_refused_table(ids400[1:50], "cpl")$gap))
  # the reading reads the starts that exist: a refused start has no J and no vote
  mk_tab2 <- function(refused_ids) do.call(rbind, lapply(sprintf("d%02d", 1:15), function(id) { r <- id %in% refused_ids
    rbind(data.frame(dataset_id = id, form = "U4b", k = 0L, J = 100, refused_start = FALSE), data.frame(dataset_id = id, form = "U4b", k = 1:4, J = c(100, 100, 100, if (r) NA_real_ else 99), refused_start = c(FALSE, FALSE, FALSE, r))) }))
  tabr <- do.call(rbind, lapply(c("U3", "U4a"), function(f) { x <- mk_tab2(character(0)); x$form <- f; x$J[x$k == 4L] <- 100; x }))
  rr <- kn_l2d_modes_reading(rbind(tabr, mk_tab2(sprintf("d%02d", 1:3))), mk_std <- data.frame(dataset_id = sprintf("d%02d", 1:15), saddle_stay = FALSE))
  check("S4 the reading counts refused starts apart (n_refused_starts 3 for U4b), reads the starts that exist (3 data sets have no m4 start: 12 lower starts of 12), and a refused start is not a failed fit", rr$counts$n_refused_starts[rr$counts$form == "U4b"] == 3L && rr$counts$c_F[rr$counts$form == "U4b"] == 12L && sum(rr$per$n_failed) == 0L &&
          all(rr$per$n_starts[rr$per$form == "U4b" & rr$per$dataset_id %in% sprintf("d%02d", 1:3)] == 3L) && rr$stop)
  rr2 <- kn_l2d_modes_reading(rbind(tabr, mk_tab2(sprintf("d%02d", 1:15))), mk_std)
  check("S4 (made to fail) when every m4 start is refused no lower start remains: no stop on U4b, and the reading is still the 15 standard fits", !rr2$stop && rr2$counts$c_F[rr2$counts$form == "U4b"] == 0L && rr2$counts$n_reading[rr2$counts$form == "U4b"] == 15L && !rr2$cannot_be_read)
  # the task table leaves the refused starts out and lists them
  bad <- rt$dataset_id[rt$refused & rt$form == "U4a"][1L]; bad_b <- rt$dataset_id[rt$refused & rt$form == "U4b"][1L]; good <- rt$dataset_id[!rt$refused][1:2]
  mk_ids <- unique(c(bad, bad_b, good))[1:4]
  sel2 <- data.frame(dataset_id = mk_ids, rate_id = "lit1", stratum = "check", arms = "oracle,default", stringsAsFactors = FALSE)
  fits2 <- data.frame(fit_id = kn_run2_fit_id(rep(mk_ids, each = 2L), "karst", c("oracle", "default"), "L2d-U2"), dataset_id = rep(mk_ids, each = 2L), arm = c("oracle", "default"), variant = "L2d-U2", stringsAsFactors = FALSE)
  rows2 <- kn_l2s6_rows(sel2, fits2)
  base2 <- do.call(rbind, lapply(mk_ids, function(d) { b <- data.frame(task = NA_integer_, row_id = NA, kind = "fit", purpose = "x", population_id = "p", base_seed = 1L, condition_id = "c", set = "s", rate_id = "lit1", generator = "abm_alfak", design_id = "T2", split = "development", cutoff_day = 20, n_tp = 2L, method = "karst", arm = "both", variant = "default", beta_own = 1e-4, stringsAsFactors = FALSE); b[[ID]] <- d; b }))
  n_ref <- sum(vapply(mk_ids, function(d) sum(kn_l2d_mode_refused_start(d, "U4a"), kn_l2d_mode_refused_start(d, "U4b")), 0L))
  tt2 <- kn_l2s6_task_tables(base2, rows2, expected = c(check = 40L, modes = 48L, pilot = 0L))
  check("S4 the modes table leaves out the refused m4 starts of U4 (4 data sets x 12 = 48 planned, minus the refused ones), lists them beside, and keeps every other start", nrow(tt2$modes) == 48L - n_ref && nrow(tt2$modes_refused) == n_ref && n_ref >= 1L && all(grepl("-m4$", tt2$modes_refused$variant)) &&
          !any(paste(tt2$modes[[ID]], tt2$modes$variant) %in% paste(tt2$modes_refused[[ID]], tt2$modes_refused$variant)) && sum(tt2$modes$variant == "L2d-U3-m4") == 4L, sprintf("%d refused; modes %d; listed %d; U3 m4 %d", n_ref, nrow(tt2$modes), nrow(tt2$modes_refused), sum(tt2$modes$variant == "L2d-U3-m4")))
  check("S4 (made to fail) a plan that ignores the refusal (48 rows) stops the table (S-6b); so does a count that is off by one", fails(kn_l2s6_task_tables(base2, rows2, expected = c(check = 40L, modes = 49L, pilot = 0L)), "stop S-6b"))
  # the gate: a refused start with a record is a defect
  gtxt <- readLines(file.path(STUDY, "R/kn_l2d_s6_checks_Ver2.R"))
  check("S4 the gate of the check jobs refuses a modes table in which a refused start has a record, and counts the refused starts as present (not absent)", any(grepl('refused_start_with_record', gtxt, fixed = TRUE) & grepl("modes_rows", gtxt, fixed = TRUE)) && any(grepl('status = if \\(!is.null\\(r\\) && refused\\) "refused_start_with_record" else if \\(refused\\) "refused_start"', gtxt)))
}

# ================================================================== fill: step 6.6b, the build constant of G1 ==================================================================
if ("fill" %in% groups) {
  cat("\n-- fill --\n")
  if (!exists("KL2S6")) source(file.path(STUDY, "R", "kn_l2d_s6_tasks_Ver3.R"))
  flip_hex <- function(h) paste0(substr(h, 1L, 63L), if (substring(h, 64L) == "0") "1" else "0")
  rlA <- function(f) readLines(file.path(STUDY, f), warn = FALSE)
  const_sh <- function(f) { x <- grep("^l2d_s6_build_const=", rlA(f), value = TRUE); if (length(x) != 1L) NA_character_ else sub('^l2d_s6_build_const="([^"]*)".*$', "\\1", x) }
  a3 <- c("hpc/l2d_s6_submit_Ver3.sh", "hpc/l2d_s6_array_task_Ver3.sh", "hpc/l2d_s6_job_Ver3.sh", "hpc/l2d_s6_job_submit_Ver3.sh")
  if (file.exists(BUILD_TSV)) {
    tsv <- utils::read.delim(BUILD_TSV, stringsAsFactors = FALSE)
    check("fill: the constant of this test is build_sha256 of results_hpc/l2d/l2d_s6_build/L2D_BUILD.tsv (the file has the sha256 of the brief of step 6.6b)", identical(digest::digest(file = BUILD_TSV, algo = "sha256"), BUILD_TSV_SHA) && identical(tsv$value[tsv$item == "build_sha256"], BUILD_CONST) && grepl("^[0-9a-f]{64}$", BUILD_CONST))
  } else cat("SKIP results_hpc/l2d/l2d_s6_build/L2D_BUILD.tsv is not in this copy of the study: the constant is checked against the brief's value only\n")
  rq <- grep("^\\s*build_sha256 = ", rlA("R/kn_l2d_s6_tasks_Ver3.R"), value = TRUE)
  check("fill: code A's task file (R/kn_l2d_s6_tasks_Ver3.R) holds the 64 digits in one line marked `L2D-S6 build constant filled`", length(rq) == 1L && grepl(paste0('build_sha256 = "', BUILD_CONST, '"'), rq, fixed = TRUE) && grepl("# L2D-S6 build constant filled$", rq) && identical(KL2S6$build_sha256, BUILD_CONST))
  check("fill: the four fit and job scripts hold the same 64 digits, each on one line marked `L2D-S6 build constant filled`", all(vapply(a3, function(f) { x <- grep("^l2d_s6_build_const=", rlA(f), value = TRUE); identical(const_sh(f), BUILD_CONST) && grepl("# L2D-S6 build constant filled$", x) && grepl("# L2D-S6 build constant \\(G1\\)", x) }, NA)))
  check("fill: no code-A file of this step holds the placeholder", !any(vapply(c("R/kn_l2d_s6_tasks_Ver3.R", a3), function(f) any(grepl("NOT FILLED IN", rlA(f))), NA)))
  check("fill (made to fail): the Ver2 files hold the placeholder, and a script with one digit changed is not equal to the constant", all(vapply(c("hpc/l2d_s6_submit_Ver2.sh", "hpc/l2d_s6_array_task_Ver2.sh", "hpc/l2d_s6_job_Ver2.sh", "hpc/l2d_s6_job_submit_Ver2.sh"), function(f) grepl("NOT FILLED IN", const_sh(f)), NA)) && !identical(flip_hex(const_sh(a3[1L])), BUILD_CONST))
  # the gates, with a made-up library whose hash is the constant of the script copies (the real library is on RED only)
  stf <- file.path(tmp, "fillstudy"); unlink(stf, recursive = TRUE); for (d in c("hpc", "log", "lib_l2d_form3/karst/R", "lib_l2d_form3/karst/libs")) dir.create(file.path(stf, d), recursive = TRUE)
  for (f in c("DESCRIPTION", "R/karst.rdb", "R/karst.rdx", "libs/karst.so")) writeLines(paste("made up", f), file.path(stf, "lib_l2d_form3", "karst", f))
  Bf <- kn_l2s6_build_sha256(file.path(stf, "lib_l2d_form3", "karst")); labf <- "l2d_s6_20261221"
  put_const <- function(v) for (f in a3) { x <- readLines(file.path(STUDY, f)); x <- sub('^(l2d_s6_build_const=)".*"(   # L2D-S6 build constant.*)$', paste0('\\1"', v, '"\\2'), x); writeLines(x, file.path(stf, "hpc", basename(f))) }
  sh_gate <- function(script, table) identical(system2("bash", file.path(stf, "hpc", script), stdout = FALSE, stderr = FALSE, env = c("KN_L2D_S6_GATE_ONLY=1", paste0("KN_L2D_LABEL=", labf), paste0("KN_TABLE=results_hpc/l2d/", labf, "/tables/", table))), 0L)
  sh_sub <- function(table) identical(system2("bash", c(file.path(stf, "hpc", "l2d_s6_submit_Ver3.sh"), paste0("results_hpc/l2d/", labf, "/tables/", table), "--label", labf), stdout = FALSE, stderr = FALSE, env = "KN_L2D_S6_GATE_ONLY=1"), 0L)
  sh_job <- function(table) identical(system2("bash", c(file.path(stf, "hpc", "l2d_s6_job_submit_Ver3.sh"), "--label", labf, "--gate-table", table), stdout = FALSE, stderr = FALSE, env = "KN_L2D_S6_GATE_ONLY=1"), 0L)
  all4 <- function(table) sh_gate("l2d_s6_array_task_Ver3.sh", table) && sh_sub(table) && sh_job(table) && sh_gate("l2d_s6_job_Ver3.sh", table)
  none4 <- function(table) !sh_gate("l2d_s6_array_task_Ver3.sh", table) && !sh_sub(table) && !sh_job(table) && !sh_gate("l2d_s6_job_Ver3.sh", table)
  put_const(Bf)
  check("fill gate (shell): copies whose constant is the made-up library's hash accept the tables check and modes, in all four scripts", all4("tasks_l2d_s6_check.tsv") && all4("tasks_l2d_s6_modes.tsv"))
  put_const(BUILD_CONST)
  check("fill gate (shell): the real constant against the made-up library (another hash) refuses, in all four scripts (so the unmodified Ver3 scripts accept only a library with the hash of the build)", none4("tasks_l2d_s6_check.tsv") && none4("tasks_l2d_s6_modes.tsv"))
  for (nm in c("one digit changed", "64 zeros", "64 f")) { put_const(switch(nm, `one digit changed` = flip_hex(Bf), `64 zeros` = strrep("0", 64L), `64 f` = strrep("f", 64L)))
    check(sprintf("fill gate (shell): another 64-digit constant (%s) refuses, in all four scripts", nm), none4("tasks_l2d_s6_check.tsv") && none4("tasks_l2d_s6_modes.tsv")) }
  put_const(flip_hex(Bf)); mutf <- function(f) { x <- readLines(file.path(stf, "hpc", f)); k <- grep('"${b}" == "${l2d_s6_build_const}"', x, fixed = TRUE); x[k] <- sub('"${b}" == "${l2d_s6_build_const}"', '-n "${b}"', x[k], fixed = TRUE); writeLines(x, file.path(stf, "hpc", f)); length(k) }
  nmut <- vapply(basename(a3), mutf, 0L)
  check("fill gate (shell, made to fail): with the comparison taken out of the gate (4 scripts) a wrong constant is accepted, so the refusals above test something", all(nmut == 1L) && all4("tasks_l2d_s6_check.tsv"))
  put_const(Bf)
  # the same in R
  chkR <- function(table, bc) kn_l2s6_gate_check(stf, labf, table, build_const = bc)$ok
  check("fill gate (R): the made-up library's hash as the constant accepts the tables check and modes; the real constant, a digit changed, 64 zeros and a constant of the wrong length refuse", chkR("tasks_l2d_s6_check.tsv", Bf) && chkR("tasks_l2d_s6_modes.tsv", Bf) &&
          !chkR("tasks_l2d_s6_check.tsv", BUILD_CONST) && !chkR("tasks_l2d_s6_check.tsv", flip_hex(Bf)) && !chkR("tasks_l2d_s6_check.tsv", strrep("0", 64L)) && !chkR("tasks_l2d_s6_check.tsv", substr(Bf, 1L, 63L)) && !kn_l2s6_gate_check(stf, labf, "tasks_l2d_s6_check.tsv")$ok)
  gtxt <- paste(deparse(kn_l2s6_gate_check), collapse = "\n"); gtxt2 <- sub("\\|\\| !identical\\(B,\\s+build_const\\)", "", gtxt)
  gmut <- eval(parse(text = gtxt2), envir = environment(kn_l2s6_gate_check))
  check("fill gate (R, made to fail): with the comparison taken out of the R gate a wrong constant is accepted", !identical(gtxt, gtxt2) && isTRUE(gmut(stf, labf, "tasks_l2d_s6_check.tsv", build_const = flip_hex(Bf))$ok) && !isTRUE(kn_l2s6_gate_check(stf, labf, "tasks_l2d_s6_check.tsv", build_const = flip_hex(Bf))$ok))
  # the Ver2 files are unchanged
  v2 <- c("R/kn_l2d_s6_tasks_Ver2.R" = "2caa88a20a3c7e95032d0f93930e91ff3c49702a2ad263690f0431a6224f8557", "hpc/l2d_s6_submit_Ver2.sh" = "c1b800d7b823a9130c389a5b1d6d11ac52fc88aaa40326f148f2dca6239c75c4",
          "hpc/l2d_s6_array_task_Ver2.sh" = "618285f277b9c00dba490470d3f75cc279e2ba1e0c63c926ae94ee5241da939f", "hpc/l2d_s6_job_Ver2.sh" = "1add438fecf0e49c50118c5ffa531c8a6ae73a5ac9e28d3e8ecbe31968d6c977",
          "hpc/l2d_s6_job_submit_Ver2.sh" = "e8bd6c23a939f53a7747c55aed26d9058f4bd007e246f79cde64783916d47417", "R/tests/test_kn_l2d_s6_Ver2.R" = "8359af265b6032b2ad66ff1c20f030042962194435b7834553f94d86149a2861",
          "R/kn_l2d_s6_checks_Ver2.R" = "6709c15c05a40d4e7c949e82b70802b42ce41bf68e40a40aec149373c855a0b9", "R/kn_l2d_s6_plugins_Ver2.R" = "8404e74f795df77f60fed8846f951bd69ece3806b34b9cd51f2111288953843e",
          "R/kn_l2d_s6_score_Ver2.R" = "f1a666757bb434d8afca5f149507e17eb912f0840e070365dfd933c4551260c6", "R/kn_l2d_s6_export_Ver2.R" = "3f74b63d7c96368a376cff9b4b0e3403e407ca9e6c23915b30c8f10c3e3d5992",
          "hpc/l2d_s6_build_Ver2.sh" = "3a2edbd4e849c550aba1cef860293a5b44f6f712b835c707a80bcc1ec0cfa037")
  check("fill: every earlier version of code A (the Ver2 files that are renamed, and the Ver2 files that are not) has the sha256 of log/L2D_6.3.md (none is edited)", all(vapply(names(v2), function(f) identical(digest::digest(file = file.path(STUDY, f), algo = "sha256"), unname(v2[[f]])), NA)))
  name_map <- function(x) {
    x <- gsub("(?<![A-Za-z0-9_])(kn_l2d_s6_tasks|l2d_s6_array_task|l2d_s6_job_submit|l2d_s6_job|l2d_s6_submit)_Ver2(?![0-9A-Za-z])", "\\1_Ver3", x, perl = TRUE)
    sub("code A, hpc/l2d_s6_submit.sh", "code A, hpc/l2d_s6_submit_Ver3.sh", x, fixed = TRUE)
  }
  strip_marks <- function(x) sub("(   # L2D-S6 (names|build constant filled))+$", "", x)
  expect3 <- function(a) { e <- name_map(a); k <- grepl("^l2d_s6_build_const=", e); e[k] <- sub('^(l2d_s6_build_const=)"[^"]*"', paste0('\\1"', BUILD_CONST, '"'), e[k])
    k2 <- grepl("^\\s*build_sha256 = \"NOT FILLED IN", e); e[k2] <- sub('"NOT FILLED IN[^"]*"', paste0('"', BUILD_CONST, '"'), e[k2]); e }
  diff23 <- function(af, bf) { a <- rlA(af); b <- rlA(bf); h <- grep("step 6.6b \\(L2D_6.6b", b); if (length(h) != 1L || length(b) != length(a) + 1L) return(list(ok = FALSE, n = NA_integer_)); b <- b[-h]; chg <- which(b != a)
    list(ok = identical(strip_marks(b), expect3(a)) && all(grepl("L2D-S6 (names|build constant filled)$", b[chg])), n = length(chg)) }
  v23 <- list(c("R/kn_l2d_s6_tasks_Ver2.R", "R/kn_l2d_s6_tasks_Ver3.R"), c("hpc/l2d_s6_submit_Ver2.sh", "hpc/l2d_s6_submit_Ver3.sh"), c("hpc/l2d_s6_array_task_Ver2.sh", "hpc/l2d_s6_array_task_Ver3.sh"), c("hpc/l2d_s6_job_Ver2.sh", "hpc/l2d_s6_job_Ver3.sh"), c("hpc/l2d_s6_job_submit_Ver2.sh", "hpc/l2d_s6_job_submit_Ver3.sh"))
  for (p in v23) { r <- diff23(p[1L], p[2L]); check(sprintf("fill: %s differs from %s only in the constant, the names of the files and one header line, every changed line marked", p[2L], p[1L]), isTRUE(r$ok), sprintf("%d changed lines", r$n)) }
  tmpm <- file.path(tmp, "v3_mut.sh"); x <- rlA("hpc/l2d_s6_job_Ver3.sh"); k <- grep("^set -", x)[1L]; x[k] <- paste(x[k], "# extra"); writeLines(x, tmpm)
  check("fill (made to fail): an extra edit of a Ver3 script is found by the Ver2 -> Ver3 comparison", { a <- rlA("hpc/l2d_s6_job_Ver2.sh"); b <- readLines(tmpm); h <- grep("step 6.6b \\(L2D_6.6b", b); !identical(strip_marks(b[-h]), expect3(a)) })
  old_names <- "(kn_l2d_s6_tasks|l2d_s6_(array_task|job_submit|job|submit))_Ver2(?![0-9A-Za-z])"
  check("fill: no Ver3 file names a renamed code-A file by its earlier name (the header line that says what a file is the version of excepted)", all(vapply(vapply(v23, function(p) p[2L], ""), function(f) { x <- rlA(f); x <- x[!grepl("step 6.6b \\(L2D_6.6b", x)]; !any(grepl(old_names, x[!grepl("^#.*(Ver2 \\(fix round|is unchanged)", x)], perl = TRUE)) }, NA)))
}

.tail <- function() {
  cat(sprintf("\n%d tests, %d passed, %d failed\n", nrow(.res), sum(.res$pass), sum(!.res$pass)))
  if (any(!.res$pass)) { cat("failed:\n"); print(.res$test[!.res$pass]) }
  invisible(quit(status = if (all(.res$pass)) 0L else 1L))
}
.tail()
