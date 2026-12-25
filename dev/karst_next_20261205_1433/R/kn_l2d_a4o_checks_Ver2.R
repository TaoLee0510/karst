# L2D-A4o fix1: Ver2 of kn_l2d_a4o_checks.R (sha256 07edfaa651f498ba7366e86f2f1f694cdccf468129c0d6e96fee2ae14e58a80f), step L2D_A4_1.2a_fix after the audit log/L2D_A4_1.3a.md; every change against it is marked `L2D-A4o fix1` (one line, or a block).
# L2D-A4o change (begin; replaces lines 1-54 of the original)
# kn_l2d_a4o_checks_Ver2.R -- the helpers of the plug-in of forms U1, U3, U4a, U4b on the study's own landscapes and the check jobs of its fits (line L2d, PLAN_L2d_AMENDMENT_4_r4.md, step 1.2 part a).   # L2D-A4o fix1
# A MARKED COPY of R/kn_l2d_s6_checks_Ver2.R (sha256 6709c15c05a40d4e7c949e82b70802b42ce41bf68e40a40aec149373c855a0b9).
# Every change is marked `L2D-A4o change` (one line, or a block between `L2D-A4o change (begin ...)` and `L2D-A4o change (end)`); every other line is the original's.
# Specification: PLAN_L2d_AMENDMENT_4_r4.md (sha256 e94b702674d092046305d21fe17967eac7b1c42a19e748566e5eefcca1a073b5) 2.10, 3.13, 6.1 to 6.3; design/D2d_STAGE4_r2.md 4.4.
#
#   Rscript R/kn_l2d_a4o_checks_Ver2.R nodes     --l2d-root DIR --s3-root DIR --s6-root DIR [--out DIR]   # L2D-A4o fix1
#   Rscript R/kn_l2d_a4o_checks_Ver2.R carryover --l2d-root DIR --s3-root DIR --s6-root DIR --node-kinds FILE [--out DIR]   # L2D-A4o fix1
#   Rscript R/kn_l2d_a4o_checks_Ver2.R classify  --l2d-root DIR --tasks TABLE --states FILE --jobs FILE [--out DIR]   # L2D-A4o fix1
#     --l2d-root  results_hpc/l2d/l2d_a4own_<date> (the new label); --s3-root and --s6-root: stage 3's and stage 6's label folders (read only)
#     nodes       the node of every new and stored fit of the first array (input of hpc/l2d_form_nodekinds.sh)
#     carryover   2.10: U3, U4a, U4b against stage 6's records, U1 against stage 3's; exit 1 on any difference that the node rule does not allow (stop S-A4-2)
#     classify    every row of one fit table: completed, recorded outcome, failure by cause; map_outside_Rd of every completed record; the shares of 5.8 and S-A4-6
# Setup order of rule 1: kn_boot_guard first, packages and sources, kn_split_guard_start() LAST; kn_run2_assert_guard() before every read.

KL2DC <- list(
  version = "L2d a4 own checks Ver1 (PLAN_L2d_AMENDMENT_4_r4 e94b7026)",
  design_tol = 1e-12,              # relative, floating design columns
  forms = c("U1", "U3", "U4a", "U4b"),
  form_of = c(U1 = "U1", U3 = "U3", U4a = "U4", U4b = "U4"),
  share = c(U4a = 0.5, U4b = 0.1),                                # as stage 6 (constants of the plug-in)
  free_scale = list(U1 = c(TRUE, FALSE, FALSE, TRUE), U3 = c(TRUE, FALSE, FALSE, TRUE), U4 = c(TRUE, TRUE, FALSE, TRUE)),
  node_tol = 1e-8,                                                 # map and prediction on a node of another kind (the carry-over rule)
  gate_file = file.path("log", "gate_l2d_a4_own_fits.txt"),
  label_re = "^l2d_a4own_[0-9]{8}$",
  s3_label = "l2d_s3_20261218", s6_label = "l2d_s6_20261220",       # the stored folders of 2.10
  carry_fields = c("status", "convergence", "map", "domain", "prediction", "minobs", "seed", "seed_key", "as_alfak_seed", "rng", "reference"),
  build_fields = c("l2d_build_sha256", "extra_build_sha256"),       # U3, U4a, U4b only (2.10: U1 moves from lib_l2d_form to lib_l2d_form3)
  fail_share = 0.05
)
# L2D-A4o change (end)

# L2D-S6 change (begin): what a form's row of note 11.1 says (the prior means of the log scales, the groups), as the structure check wants it
kn_l2d_prior_mean <- function(form, share = NA_real_) {
  switch(form,
         U0 = , U1 = rep(log(0.01), 4L),   # L2D-A4o change
         U2 = , U3 = c(log(0.01 * sqrt(2)), rep(log(0.01), 3L)),
         U4 = c(log(0.01 * sqrt(2) * sqrt(share)), log(0.01 * sqrt(2) * sqrt(1 - share)), log(0.01), log(0.01)),
         stop("no prior means for form ", form, call. = FALSE))
}
kn_l2d_group_want <- function(form, p, n_steps = NA_integer_) {
  switch(form,
         U0 = c(0L, rep(1L, p), rep(2L, p), 4L),
         U1 = , U2 = c(0L, rep(1L, 2L * p), 4L),   # L2D-A4o change
         U3 = c(0L, rep(1L, n_steps), 4L),
         U4 = c(0L, rep(1L, p), rep(2L, n_steps), 4L),
         stop("no groups for form ", form, call. = FALSE))
}
# The form of a record, and its key (U3, U4a, U4b, U2, U0): the setting of U4 is part of the key.
kn_l2d_form_key <- function(rec) {
  f <- kn_l2d_get(rec, "extra", "l2d", "form"); if (is.null(f)) return("U0")
  if (identical(f, "U4")) kn_l2d_get(rec, "extra", "l2d", "setting") else f
}
# L2D-S6 change (end)

kn_l2d_ns <- function() asNamespace("karst")
# A path relative to the study folder (no absolute path in any output table).
kn_l2d_rel <- function(path, study = Sys.getenv("KN_STUDY")) { pre <- paste0(sub("/+$", "", study), "/"); ifelse(startsWith(path, pre), substring(path, nchar(pre) + 1L), path) }

# An error caught for the record. The errors the runner treats as fatal (a guard refusal, a lack of memory) are passed on.
kn_l2d_try <- function(expr) {
  tryCatch(expr, error = function(e) {
    if (exists("kn_run2_fatal_error", mode = "function") && kn_run2_fatal_error(e)) stop(e)
    structure(list(message = conditionMessage(e)), class = "kn_l2d_caught")
  })
}
kn_l2d_caught <- function(x) inherits(x, "kn_l2d_caught")
kn_l2d_elapsed <- function() proc.time()[["elapsed"]]

# ---- 1. Hashes of files that are code or library (not data) ------------------------------------------------------------------------
# The hash of a file only after the split guard has checked its path, when the guard is on.
kn_l2d_sha256 <- function(path) {
  if (exists("kn_split_guard_active", mode = "function") && isTRUE(kn_split_guard_active())) kn_assert_dev_path(path)
  digest::digest(file = path, algo = "sha256")
}
# sha256 of the lines "<sha256>  <path>" (two spaces; paths relative to the package folder) of DESCRIPTION, R/karst.rdb, R/karst.rdx
# and libs/karst.so, sorted by path in the C locale, each line ended by a newline: what `sha256sum ... | sort -k2 | sha256sum` gives.
kn_l2d_build_sha256 <- function(pkg_dir = dirname(system.file("DESCRIPTION", package = "karst"))) {
  rel <- c("DESCRIPTION", "R/karst.rdb", "R/karst.rdx", "libs/karst.so")
  rel <- rel[order(rel, method = "radix")]
  f <- file.path(pkg_dir, rel)
  if (!all(file.exists(f))) stop("the installed karst lacks: ", paste(rel[!file.exists(f)], collapse = ", "), call. = FALSE)
  lines <- paste0(vapply(f, kn_l2d_sha256, ""), "  ", rel, "\n")
  digest::digest(enc2utf8(paste(lines, collapse = "")), algo = "sha256", serialize = FALSE)
}
# The library hash of the runner (R/kn_run2_lib.R kn_run2_code_hashes, default branch) for one package folder.
kn_l2d_library_hash <- function(pkg_dir, pkg = "karst") {
  f <- c(file.path(pkg_dir, "DESCRIPTION"), file.path(pkg_dir, "R", paste0(pkg, ".rdb")))
  kn_run2_sha_text(paste0(pkg, ":", vapply(f, kn_l2d_sha256, "")))
}

# ---- 2. The study library and the gate ------------------------------------------------------------------------------------------------
# L2D-S6 change (begin; replaces lines 79-102 of the original)
# The loaded karst must be the study build of stage 6 (KnL2dBuild form3) from the study's lib_l2d_form3 folder. Tests set KN_L2D_TEST = 1 to
# waive the folder rule only.
kn_l2d_assert_library <- function(study = Sys.getenv("KN_STUDY")) {
  d <- tryCatch(utils::packageDescription("karst"), error = function(e) NULL)
  if (is.null(d) || !identical(d$KnL2dBuild, "form3")) {
    stop(structure(class = c("kn_run2_fail", "error", "condition"),
                   list(message = "the loaded karst is not the study build of stage 6 (KnL2dBuild form3): put lib_l2d_form3 first in R_LIBS", call = NULL, exit = 1L)))
  }
  lib <- dirname(system.file(package = "karst"))
  if (!identical(Sys.getenv("KN_L2D_TEST"), "1")) {
    ok <- identical(basename(lib), "lib_l2d_form3") && nzchar(study) &&
      startsWith(normalizePath(lib, mustWork = FALSE), paste0(normalizePath(study, mustWork = FALSE), "/"))
    if (!ok) stop(structure(class = c("kn_run2_fail", "error", "condition"),
                            list(message = sprintf("karst was loaded from %s, not from lib_l2d_form3 under the study folder", lib), call = NULL, exit = 1L)))
  }
  invisible(TRUE)
}
# The gate file of step 6.9: line 1 "PASS", line 2 "build_sha256=<the build the checks passed for>", line 3 "label=<the label of stage 6>" (when `label` is given).
# TRUE only for the loaded build (and the label).
kn_l2d_gate_ok <- function(gate_file, build_sha256, label = NULL) {
  if (!file.exists(gate_file)) return(FALSE)
  x <- readLines(gate_file, warn = FALSE)
  ok <- length(x) >= 2L && identical(trimws(x[[1L]]), "PASS") && identical(trimws(x[[2L]]), paste0("build_sha256=", build_sha256))
  if (!is.null(label)) ok <- ok && length(x) >= 3L && identical(trimws(x[[3L]]), paste0("label=", label))
  ok
}
# L2D-S6 change (end)

# L2D-A4o change: lines 145-159 of the original left out (the DESCRIPTION comparison: a source check of stage 6, not run here)
# ---- 3. The structure check (note 13 item 4; R9) -------------------------------------------------------------------------------------------   # L2D-S6 change (S1)
# L2D-S6 change (begin; replaces lines 119-170 of the original)
# A matrix built here, not by the patched function and not by the same loops: the intercept, then dx and dx^2 (U0), the copies above and below the reference (U2), the steps
# crossed (U3, U4) and, for U4, k - r, then the shell (distance to the nearest major, to the power shell_power). `levels`: the p x 2 matrix of the lowest and highest copy number of
# the fitted set, derived here from the majors and r (kn_l2d_ref_levels). A step column is built row by row from the steps the row crosses on its way from r (note 5.1).
kn_l2d_ref_levels <- function(major, r) {
  A <- rbind(as.matrix(major), matrix(as.numeric(r), nrow = 1L))
  matrix(as.integer(cbind(apply(A, 2L, min) - 1, apply(A, 2L, max) + 1)), ncol = 2L)
}
kn_l2d_ref_steps <- function(K, r, lv, outside = "continue") {
  K <- as.matrix(K); n <- nrow(K); p <- ncol(K); r <- as.integer(r)
  w_ab <- lv[, 2L] - r; w_be <- r - lv[, 1L]                          # steps above and below r in the fitted set, per chromosome
  off_ab <- c(0L, cumsum(w_ab)); off_be <- c(0L, cumsum(w_be))
  A <- matrix(0, n, sum(w_ab)); B <- matrix(0, n, sum(w_be))
  for (i in seq_len(n)) for (ch in seq_len(p)) {
    k <- K[i, ch]
    if (k > r[ch]) for (j in r[ch]:(k - 1L)) {                       # the step j (j -> j + 1) is crossed going up; beyond the fitted set the outermost column counts on
      pos <- off_ab[ch] + (min(j, lv[ch, 2L] - 1L) - r[ch] + 1L); A[i, pos] <- A[i, pos] + 1
    }
    if (k < r[ch]) for (j in (r[ch] - 1L):k) {                       # the step j (j + 1 -> j) is crossed going down
      pos <- off_be[ch] + (r[ch] - max(j, lv[ch, 1L])); B[i, pos] <- B[i, pos] + 1
    }
  }
  if (outside == "flat") { A <- pmin(A, 1); B <- pmin(B, 1) }
  list(above = A, below = B)
}
kn_l2d_ref_design <- function(K, centre, major, shell_power, form, r = NULL, levels = NULL, outside = "continue") {
  K <- as.matrix(K); major <- as.matrix(major); storage.mode(K) <- "double"
  n <- nrow(K); p <- ncol(K)
  shell <- vapply(seq_len(n), function(i) min(colSums(abs(t(major) - K[i, ]))), 0)^shell_power
  if (form == "U2") {
    d <- K - matrix(as.numeric(r), n, p, byrow = TRUE)
    return(unname(cbind(1, ifelse(d > 0, d, 0), ifelse(d < 0, -d, 0), shell)))
  }
  if (form %in% c("U3", "U4")) {
    lv <- if (is.null(levels)) kn_l2d_ref_levels(major, r) else levels
    st <- kn_l2d_ref_steps(K, r, lv, outside)
    dos <- K - matrix(as.numeric(r), n, p, byrow = TRUE)
    return(unname(if (form == "U3") cbind(1, st$above, st$below, shell) else cbind(1, dos, st$above, st$below, shell)))
  }
  dx <- K - matrix(as.numeric(centre), n, p, byrow = TRUE)
  unname(cbind(1, dx, dx * dx, shell))
}

# R1 as a number (note 13 item 4 (viii)): at every unit of the fit (a major, a chromosome whose two neighbours are in the domain) the prior covariance of the gain step and the loss step,
# from the design rows and the variances of the step and dosage columns ONLY (groups 1 and 2; no shell, no intercept). `scales`: the four scales (the fitted ones, or the prior medians).
# U3: the covariance is exactly 0. U4: it is -sigma_d^2 within 1e-15 * sigma_d^2, and each variance is sigma_d^2 + sigma_s^2 within 1e-12 relative. Returns list(n_units, worst_cov, worst_var, pass).
kn_l2d_r1_check <- function(problem, form, scales) {
  X <- problem$design$design; grp <- problem$design$group
  K <- problem$domain$karyotypes; lab <- as.character(problem$domain$labels); p <- ncol(K)
  cols <- which(grp %in% c(1L, 2L)); var_col <- scales[grp[cols]]^2
  sd2 <- scales[1L]^2; ss2 <- scales[2L]^2
  want_cov <- if (form == "U4") -sd2 else 0
  want_var <- if (form == "U4") sd2 + ss2 else scales[1L]^2
  worst_cov <- 0; worst_var <- 0; n_units <- 0L
  for (m in seq_len(problem$domain$n_major)) for (ch in seq_len(p)) {
    up <- K[m, ]; up[ch] <- up[ch] + 1; dn <- K[m, ]; dn[ch] <- dn[ch] - 1
    iu <- match(paste(up, collapse = "."), lab); id <- match(paste(dn, collapse = "."), lab)
    if (is.na(iu) || is.na(id)) next
    dg <- X[iu, cols] - X[m, cols]; dl <- X[id, cols] - X[m, cols]
    n_units <- n_units + 1L
    worst_cov <- max(worst_cov, abs(sum(dg * dl * var_col) - want_cov))
    worst_var <- max(worst_var, abs(sum(dg * dg * var_col) - want_var) / want_var, abs(sum(dl * dl * var_col) - want_var) / want_var)
  }
  tol_cov <- if (form == "U4") 1e-15 * sd2 else 0
  list(n_units = n_units, worst_cov = worst_cov, worst_var = worst_var, pass = n_units > 0L && worst_cov <= tol_cov && worst_var <= 1e-12)
}

# The items of the structure check. `problem` = sparse_joint_problem(fit$data, fit$settings); `form` the fit's form (U0, U2, U3 or U4); `share` p of U4;
# `scales` the fitted scales exp(log_scale) (default: the prior medians); `fit` for the stored fields (U3, U4). Returns data.frame(item, check, pass, detail).
# Items 1 to 4 are the original's (the fitted set and the stored fields are compared in items 5 to 8, for U3 and U4 only).
kn_l2d_structure_check <- function(problem, settings, form, share = NA_real_, scales = NULL, fit = NULL) {
  p <- ncol(problem$domain$karyotypes)
  fk <- form
  free_want <- KL2DC$free_scale[[fk]]
  K <- problem$domain$karyotypes
  r <- if (fk %in% c("U2", "U3", "U4")) K[which.max(problem$total), ] else NULL
  lv <- if (fk %in% c("U3", "U4")) kn_l2d_ref_levels(problem$domain$major, r) else NULL
  n_steps <- if (fk %in% c("U3", "U4")) sum(lv[, 2L] - lv[, 1L]) else NA_integer_
  group_want <- kn_l2d_group_want(fk, p, n_steps)
  prior_want <- kn_l2d_prior_mean(fk, share)
  n_outer <- sum(problem$free_scale)
  r1 <- n_outer == (if (fk %in% c("U0", "U4")) 3L else 2L)
  group <- problem$design$group
  prior <- problem$tmb_data$log_scale_prior_mean
  r2 <- identical(as.logical(problem$free_scale), free_want) && identical(as.integer(group), group_want) &&
    isTRUE(all(prior == prior_want)) && length(prior) == 4L
  free_slots <- setdiff(which(problem$free_scale), 4L)
  r3 <- all(free_slots %in% group)
  ref <- kn_l2d_ref_design(K, problem$centre, problem$domain$major, settings$shell_power, fk, r, lv, "continue")
  got <- problem$design$design
  r4 <- identical(dim(ref), dim(got))
  detail4 <- ""
  if (r4) {
    float <- ncol(ref)                                            # the shell is the only floating column of U2, U3, U4; U0 has the dx columns
    whole <- if (fk %in% c("U0", "U1")) 1L else setdiff(seq_len(ncol(ref)), float)   # intercept and, for U2, U3, U4, every trend column: whole numbers, identical()   # L2D-A4o change
    float <- setdiff(seq_len(ncol(ref)), whole)
    same_whole <- identical(unname(ref[, whole, drop = FALSE]), unname(got[, whole, drop = FALSE]))
    err <- if (length(float)) max(abs(ref[, float, drop = FALSE] - got[, float, drop = FALSE]) / pmax(1, abs(ref[, float, drop = FALSE]))) else 0
    r4 <- same_whole && is.finite(err) && err <= KL2DC$design_tol
    detail4 <- sprintf("whole columns identical %s; largest relative difference of floating columns %.3g", same_whole, err)
  } else detail4 <- sprintf("dimensions differ: %s against %s", paste(dim(ref), collapse = "x"), paste(dim(got), collapse = "x"))
  out <- data.frame(item = 1:4,
             check = c("number of outer parameters", "free scales, groups and prior means equal the form's row", "every free trend slot is the group of a column",
                       "design equals a separately built matrix"),
             pass = c(r1, r2, r3, r4),
             detail = c(sprintf("%d outer parameters", n_outer), sprintf("free %s; groups %s; prior means %s", paste(as.integer(problem$free_scale), collapse = ""),
                                                                          paste(unique(group), collapse = ","), paste(signif(prior, 6), collapse = ",")),
                        sprintf("free slots %s", paste(free_slots, collapse = ",")), detail4), stringsAsFactors = FALSE)
  if (!(fk %in% c("U3", "U4"))) return(out)
  sc <- if (is.null(scales)) exp(prior_want) else scales
  # (v) the fitted set equals the recomputation, here and in the fit's stored fields
  stored_ok <- if (is.null(fit)) TRUE else identical(matrix(as.integer(fit$trend$form_levels), ncol = 2L), lv) &&
    identical(matrix(as.integer(fit$settings$trend_form_levels), ncol = 2L), lv) && identical(as.integer(fit$trend$form_reference), as.integer(r))
  r5 <- identical(problem$form_levels, lv) && stored_ok
  # (vi) R10: for U4 the step block equals the block built for U3 (built here, by the same separate code), and the dosage block equals k - r
  r6 <- TRUE; d6 <- "U3: no dosage block"
  if (fk == "U4") {
    st <- kn_l2d_ref_steps(K, r, lv, "continue"); k_step <- ncol(st$above) + ncol(st$below)
    step_cols <- (1L + p) + seq_len(k_step)
    dos <- unname(K - matrix(as.numeric(r), nrow(K), p, byrow = TRUE)); storage.mode(dos) <- "double"
    r6 <- identical(unname(got[, step_cols, drop = FALSE]), unname(cbind(st$above, st$below))) && identical(unname(got[, 1L + seq_len(p), drop = FALSE]), dos)
    d6 <- sprintf("step block identical to U3's block; dosage block identical to k - r (%d step columns)", k_step)
  }
  # (vii) U4: p and the prior medians are the setting's
  r7 <- TRUE; d7 <- "U3: no share"
  if (fk == "U4") {
    want <- c(log(0.01 * sqrt(2) * sqrt(share)), log(0.01 * sqrt(2) * sqrt(1 - share)))
    r7 <- identical(settings$trend_share, share) && identical(unname(prior[1:2]), want) &&
      (is.null(fit) || (identical(fit$trend$form_share, share) && identical(log(fit$trend$form_prior_median), want)))
    d7 <- sprintf("p %.2f; prior medians %.5f and %.5f", share, exp(want[1L]), exp(want[2L]))
  }
  # (viii) R1 as a number
  r1n <- kn_l2d_r1_check(problem, fk, sc)
  r8 <- r1n$pass
  rbind(out, data.frame(item = 5:8,
                        check = c("the fitted set equals the recomputation (and the stored fields)", "R10: step block and dosage block", "U4: share and prior medians are the setting's",
                                  "R1 as a number: covariance of the two steps at every unit"),
                        pass = c(r5, r6, r7, r8),
                        detail = c(sprintf("levels %d x 2; %d step columns", p, n_steps), d6, d7,
                                   sprintf("%d units; largest covariance deviation %.3g; largest variance deviation %.3g", r1n$n_units, r1n$worst_cov, r1n$worst_var)), stringsAsFactors = FALSE))
}
# L2D-S6 change (end)


# L2D-A4o change: lines 305-393 of the original left out (the silent-data reference of U4 and the flags: not needed by stage 1)
# ---- 4. The objectives of a fit, the gradient check and the Laplace check (notes 4.3, 4.4) -------------------------------------------------
# Two TMB objectives built as the fit builds its own (R/sparse-joint.R fit_sparse_joint): at the problem's starting values, and at
# the fit's stored mode and scales. Outer parameters = the free log scales.
kn_l2d_objectives <- function(fit) {
  ns <- kn_l2d_ns()
  problem <- ns$sparse_joint_problem(fit$data, fit$settings)
  inner <- fit$settings$inner_control
  build <- function(par) TMB::MakeADFun(problem$tmb_data, par, map = problem$map, random = problem$random, DLL = "karst", silent = TRUE, inner.control = inner)
  pm <- problem$parameters
  stored <- intersect(names(pm), names(fit$posterior))
  pm[stored] <- fit$posterior[stored]
  free <- problem$free_scale
  list(problem = problem, at_start = build(problem$parameters), at_mode = build(pm),
       theta0 = as.numeric(problem$tmb_data$log_scale_prior_mean[free]), theta_hat = as.numeric(pm$log_scale[free]))
}

# L2D-A4o change: lines 410-433 of the original left out (the finite-difference point of the gradient check: left out)

# The gradient of the objective at one point with the inner start fixed at `u` (the outer gradient of 3.5); NA values where TMB fails.
kn_l2d_outer_gradient <- function(objective, theta, u) {
  ns <- kn_l2d_ns(); env <- objective$env
  state <- ns$sparse_joint_tmb_state(env)
  on.exit(ns$sparse_joint_restore_tmb_state(env, state), add = TRUE)
  ns$sparse_joint_fix_inner_start(env, u)
  tryCatch(as.numeric(objective$gr(theta)), error = function(e) rep(NA_real_, length(theta)))
}

# L2D-A4o change: lines 444-494 of the original left out (the gradient check, the smallest pivot and the Laplace check: left out)
# ---- 5. The post-fit values every new fit carries (note 3.5) ---------------------------------------------------------------------------------
# From the fit alone: the structure check, the joint objective and the inner gradient of the package's own rebuild at the stored mode,
# the design hash, the groups and prior means, the outer gradient at the mode. Returns a named list (fields of extra$l2d) or a
# kn_l2d_caught error; the caller records the message in `post_error`.
# L2D-S6 change (begin; replaces lines 273-295 of the original): the share of U4 and the fitted scales go to the structure check
kn_l2d_postfit <- function(fit, form, with_outer_gradient = TRUE, share = NA_real_) {
  ns <- kn_l2d_ns()
  obj <- kn_l2d_objectives(fit)
  problem <- obj$problem
  st <- kn_l2d_structure_check(problem, fit$settings, form, share, scales = exp(as.numeric(fit$posterior$log_scale)), fit = fit)
  rb <- ns$sparse_joint_rebuild(fit)
  o <- rb$objective
  joint <- as.numeric(o$env$f(o$env$par, order = 0L))
  out <- list(joint_objective = joint, inner_gradient_max = as.numeric(rb$solver$gradient),
              design_sha256 = digest::digest(problem$design$design, algo = "sha256"),
              group = as.integer(problem$design$group), prior_mean = as.numeric(problem$tmb_data$log_scale_prior_mean),
              free_scale = as.logical(problem$free_scale), structure_ok = all(st$pass), structure = st)
  if (with_outer_gradient) {
    g <- kn_l2d_outer_gradient(obj$at_mode, obj$theta_hat, obj$at_mode$env$par[obj$at_mode$env$random])
    out$outer_gradient <- g; out$outer_gradient_max <- if (all(is.finite(g))) max(abs(g)) else NA_real_
  }
  out$obj <- obj
  out
}
# L2D-S6 change (end)

# L2D-A4o change: lines 521-644 of the original left out (the rebuild check and the starts of the mode variants: left out)
# ---- 8. Reading the checks of the records (the compare, identity and modes jobs); functions ------------------------------------------------------
# A field of a record's extra$l2d, NULL when absent.
kn_l2d_get <- function(x, ...) { for (k in c(...)) { if (!is.list(x) || is.null(x[[k, exact = TRUE]])) return(NULL); x <- x[[k, exact = TRUE]] }; x }
kn_l2d_form_of <- function(rec) { f <- kn_l2d_get(rec, "extra", "l2d", "form"); if (is.null(f)) "U0" else f }

# The identity of 4.2 for one pair of records: the new L2d-U0 record against the stored default record.
# Fields: status, convergence, map, domain, prediction (the fixed ones) and, tightened (T1), minobs, seed, seed_key,
# extra$as_alfak_seed, extra$rng. Returns data.frame(field, identical, n_diff, max_abs_diff).
kn_l2d_identity_rows <- function(new, old) {
  fields <- list(status = function(r) r$status, convergence = function(r) r$convergence, map = function(r) r$map, domain = function(r) r$domain,
                 prediction = function(r) r$prediction, minobs = function(r) r$minobs, seed = function(r) r$seed, seed_key = function(r) r$seed_key,
                 as_alfak_seed = function(r) r$extra$as_alfak_seed, rng = function(r) r$extra$rng)
  do.call(rbind, lapply(names(fields), function(nm) {
    a <- fields[[nm]](new); b <- fields[[nm]](old)
    same <- identical(a, b)
    nd <- NA_integer_; mx <- NA_real_
    if (!same) {
      if (is.data.frame(a) && is.data.frame(b) && identical(dim(a), dim(b)) && identical(names(a), names(b))) {
        diff_col <- vapply(names(a), function(cn) {
          x <- a[[cn]]; y <- b[[cn]]
          if (is.numeric(x) && is.numeric(y)) sum(!(x == y | (is.na(x) & is.na(y)))) else sum(!(as.character(x) == as.character(y) | (is.na(x) & is.na(y))))
        }, 0L)
        nd <- sum(diff_col)
        mx <- suppressWarnings(max(c(0, unlist(lapply(names(a)[vapply(a, is.numeric, NA)], function(cn) abs(a[[cn]] - b[[cn]])))), na.rm = TRUE))
      } else if (is.numeric(a) && is.numeric(b) && length(a) == length(b)) {
        nd <- sum(!(a == b | (is.na(a) & is.na(b)))); mx <- suppressWarnings(max(c(0, abs(a - b)), na.rm = TRUE))
      } else nd <- NA_integer_
    } else { nd <- 0L; mx <- 0 }
    data.frame(field = nm, identical = same, n_diff = nd, max_abs_diff = mx, stringsAsFactors = FALSE)
  }))
}

# L2D-A4o change: lines 677-697 of the original left out (the refused m4 starts of the mode check: left out)
kn_l2d_close <- function(a, b, tol = KL2DC$node_tol) {
  if (!is.data.frame(a) || !is.data.frame(b)) return(identical(a, b))
  if (!identical(dim(a), dim(b)) || !identical(names(a), names(b))) return(FALSE)
  all(vapply(names(a), function(cn) {
    x <- a[[cn]]; y <- b[[cn]]
    if (is.numeric(x) && is.numeric(y)) all((is.na(x) & is.na(y)) | (!is.na(x) & !is.na(y) & abs(x - y) <= tol)) else identical(as.character(x), as.character(y))
  }, NA))
}
# L2D-A4o change: lines 706-773 of the original left out (the U2 control, R8 and the reading of the mode check: left out; the carry-over rows are in section 9)
# L2D-A4o change (begin; replaces lines 774-1231 of the original)
# ---- 9. The check jobs (run as a script) ------------------------------------------------------------------------------------------------------------
kn_l2d_checks_args <- function(a) {
  opt <- function(k, d = NULL) if (k %in% a) a[match(k, a) + 1L] else d
  list(mode = a[1L], l2d_root = opt("--l2d-root"), s3_root = opt("--s3-root"), s6_root = opt("--s6-root"), node_kinds = opt("--node-kinds"), tasks = opt("--tasks"),
       states = opt("--states"), jobs = opt("--jobs"), out = opt("--out"), supersede = any(a %in% c("--supersede", "--force")))
}
kn_l2d_say <- function(...) cat(sprintf(...), "\n", sep = "")
kn_l2d_read_tsv <- function(f) {                        # tables of this study without a split column: node kinds
  kn_run2_assert_guard()
  utils::read.delim(f, stringsAsFactors = FALSE, quote = "", comment.char = "", colClasses = "character", na.strings = "NA")
}
kn_l2d_read_task <- function(f) {                       # a task table (split column): development rows through the guard
  kn_run2_assert_guard()
  x <- utils::read.delim(f, stringsAsFactors = FALSE, quote = "", comment.char = "", colClasses = "character", na.strings = "NA")
  x <- kn_dev_rows(x)
  x$task <- as.integer(x$task)
  x
}
kn_l2d_write_tsv <- function(x, f) {
  dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE)
  tmp <- paste0(f, ".tmp", Sys.getpid())
  utils::write.table(x, tmp, sep = "\t", quote = FALSE, row.names = FALSE, na = "NA")
  if (!file.rename(tmp, f)) stop("could not write ", f, call. = FALSE)
  invisible(f)
}
kn_l2d_record_file <- function(root, rate_id, fit_id, method = "karst") kn_run2_out_file(root, list(kind = "fit", method = method, rate_id = rate_id, row_id = fit_id))
# A fit record with its run record: list(file, run, completed, node, sha_ok). The record is not opened here.
kn_l2d_fit_files <- function(root, rate_id, fit_id, method = "karst") {
  kn_run2_assert_guard()
  f <- kn_l2d_record_file(root, rate_id, fit_id, method); rf <- paste0(f, ".run.tsv")
  run <- if (file.exists(f) && file.exists(rf)) kn_run2_read_record(rf) else NULL
  done <- !is.null(run) && !is.na(kn_run2_record_value(run, "status"))
  list(file = f, run = run, completed = done, node = if (done) kn_run2_record_value(run, "node") else NA_character_,
       sha_ok = done && identical(kn_run2_sha256(f), kn_run2_record_value(run, "result_sha256")))
}
kn_l2d_read_rds <- function(f) { kn_run2_assert_guard(); readRDS(f) }
# The stored root of a variant: U1 is stage 3's record, U3, U4a, U4b are stage 6's (2.10).
kn_l2d_stored_root <- function(variant, s3_root, s6_root) if (identical(variant, "L2d-U1")) s3_root else s6_root
kn_l2d_check_stored_roots <- function(s3_root, s6_root) {
  if (is.null(s3_root) || is.null(s6_root)) stop("--s3-root and --s6-root are required", call. = FALSE)
  if (!identical(basename(sub("/+$", "", s3_root)), KL2DC$s3_label)) stop(sprintf("refused: --s3-root is not the folder %s", KL2DC$s3_label), call. = FALSE)
  if (!identical(basename(sub("/+$", "", s6_root)), KL2DC$s6_label)) stop(sprintf("refused: --s6-root is not the folder %s", KL2DC$s6_label), call. = FALSE)
  invisible(TRUE)
}
# The fields of 2.10 of one pair of fit records. `u1`: the build hashes are left out. Returns data.frame(field, identical, n_diff, max_abs_diff, new_kind, old_kind, rule, pass).
# seed, seed_key, as_alfak_seed, rng, minobs, reference, domain, status, convergence and the build hashes must be identical(); map and prediction identical() on the same known kind of node,
# else (two known kinds) the same rows, columns and texts and numbers within 1e-8; an unknown kind with a difference fails.
# L2D-A4o fix1 (begin; S6: the fields that must be present in EACH record; a field absent on both sides must not count as identical)
# The first array of the label: 2,304 fits, 576 of each form (assertion off only in the tests on small made-up tables).
kn_l2d_first_expected <- c(rows = 2304L, per_form = 576L)
kn_l2d_small_test <- function() identical(Sys.getenv("KN_L2D_TEST"), "1") && identical(Sys.getenv("KN_L2D_TEST_SMALL"), "1")
# The names of the required fields that record `r` of form `variant` does not hold. Every record: status, map_status, seed, seed_key. status not `ok`: message.
# status `ok`: convergence, domain, prediction, minobs, as_alfak_seed, reference (NA allowed for U1 only); map and rng unless map_status is `none`;
# for U3, U4a, U4b also the two build hashes (present and not NA).
kn_l2d_absent_fields <- function(r, variant) {
  want <- list(status = r$status, map_status = r$map_status, seed = r$seed, seed_key = r$seed_key)
  if (!identical(r$status, "ok")) want <- c(want, list(message = r$message)) else {
    want <- c(want, list(convergence = r$convergence, domain = r$domain, prediction = r$prediction, minobs = r$minobs, as_alfak_seed = r$extra$as_alfak_seed,
                         reference = r$extra$l2d$reference))
    if (!identical(r$map_status, "none")) want <- c(want, list(map = r$map, rng = r$extra$rng))
    if (!identical(variant, "L2d-U1")) want <- c(want, list(reference_value = if (isTRUE(is.na(r$extra$l2d$reference))) NULL else r$extra$l2d$reference,
        l2d_build_sha256 = if (isTRUE(is.na(r$extra$l2d$build_sha256))) NULL else r$extra$l2d$build_sha256,
        extra_build_sha256 = if (isTRUE(is.na(r$extra$build_sha256))) NULL else r$extra$build_sha256))
  }
  names(want)[vapply(want, is.null, NA)]
}
# L2D-A4o fix1 (end)
kn_l2d_carry_rows <- function(new, old, variant, kind_new, kind_old) {
  rows <- kn_l2d_identity_rows(new, old)
  extra <- list(reference = function(r) r$extra$l2d$reference)
  if (!identical(variant, "L2d-U1")) extra <- c(extra, list(l2d_build_sha256 = function(r) r$extra$l2d$build_sha256, extra_build_sha256 = function(r) r$extra$build_sha256))
  for (nm in names(extra)) {
    a <- extra[[nm]](new); b <- extra[[nm]](old)
    rows <- rbind(rows, data.frame(field = nm, identical = identical(a, b), n_diff = NA_integer_, max_abs_diff = NA_real_, stringsAsFactors = FALSE))
  }
  # L2D-A4o fix1 (begin; S6: map_status is compared; a pair with a record that did not end ok also compares the message; an absent required field is a failing row)
  also <- "map_status"
  if (!identical(new$status, "ok") || !identical(old$status, "ok")) also <- c(also, "message")
  for (nm in also) rows <- rbind(rows, data.frame(field = nm, identical = identical(new[[nm]], old[[nm]]), n_diff = NA_integer_, max_abs_diff = NA_real_, stringsAsFactors = FALSE))
  absent <- c(sprintf("absent: %s (new)", kn_l2d_absent_fields(new, variant)), sprintf("absent: %s (stored)", kn_l2d_absent_fields(old, variant)))
  if (length(absent)) rows <- rbind(rows, data.frame(field = absent, identical = FALSE, n_diff = NA_integer_, max_abs_diff = NA_real_, stringsAsFactors = FALSE))
  # L2D-A4o fix1 (end)
  known <- !is.na(kind_new) && !is.na(kind_old)
  same_kind <- known && identical(kind_new, kind_old)
  vals <- list(map = function(r) r$map, prediction = function(r) r$prediction)
  rows$new_kind <- kind_new; rows$old_kind <- kind_old
  rows$rule <- ifelse(rows$field %in% names(vals), if (same_kind) "identical on the same kind of node" else "1e-8 on another kind of node (unknown kind: failure)", "identical")
  rows$pass <- rows$identical
  for (nm in names(vals)) {
    i <- which(rows$field == nm)
    if (!rows$identical[i] && known && !same_kind) rows$pass[i] <- kn_l2d_close(vals[[nm]](new), vals[[nm]](old), KL2DC$node_tol)
  }
  rows
}
# The rows of the first array (the karst forms) with their new and stored files.
kn_l2d_first_rows <- function(root) {
  tab <- kn_l2d_read_task(file.path(root, "tables", "tasks_l2d_a4o_first.tsv"))
  if (!nrow(tab)) stop("the first fit table is empty", call. = FALSE)
  if (!all(tab$method == "karst" & tab$kind == "fit" & tab$variant %in% kn_l2d_variants())) stop("a row of the first fit table is not a karst fit of the four forms", call. = FALSE)
# L2D-A4o fix1 (begin; S6: no row twice, the same number of rows for every form, 2,304 rows and 576 per form)
  if (anyDuplicated(tab$row_id)) stop("a fit id is twice in the first fit table", call. = FALSE)
  per <- vapply(kn_l2d_variants(), function(v) sum(tab$variant == v), 0L)
  if (length(unique(per)) != 1L) stop(sprintf("the forms do not have the same number of rows in the first fit table (%s)", paste(names(per), per, sep = " ", collapse = ", ")), call. = FALSE)
  if (!kn_l2d_small_test() && (nrow(tab) != kn_l2d_first_expected[["rows"]] || !all(per == kn_l2d_first_expected[["per_form"]])))
    stop(sprintf("the first fit table has %d rows, not %d (%d per form)", nrow(tab), kn_l2d_first_expected[["rows"]], kn_l2d_first_expected[["per_form"]]), call. = FALSE)
# L2D-A4o fix1 (end)
  tab
}
kn_l2d_mode_nodes <- function(A, tab) {
  out <- do.call(rbind, lapply(seq_len(nrow(tab)), function(i) {
    p <- tab[i, ]
    nw <- kn_l2d_fit_files(A$l2d_root, p$rate_id, p$row_id)
    od <- kn_l2d_fit_files(kn_l2d_stored_root(p$variant, A$s3_root, A$s6_root), p$rate_id, p$row_id)
    data.frame(row_id = p$row_id, side = c("new", "stored"), node = c(nw$node, od$node), completed = c(nw$completed, od$completed), stringsAsFactors = FALSE)
  }))
# L2D-A4o fix1 (begin; M2 (same rule for the node list): with a record missing, a stamped file is written under another name and the job fails)
  miss <- sum(!out$completed)
  name <- if (miss) sprintf("l2d_a4o_carry_nodes_incomplete__%s.tsv", format(Sys.time(), "%Y%m%dT%H%M%S")) else "l2d_a4o_carry_nodes.tsv"
  kn_l2d_write_tsv(out[!is.na(out$node), , drop = FALSE], file.path(A$out, name))
  kn_l2d_say("nodes: %d rows, %d without a completed record (new %d, stored %d); written %s", nrow(tab), miss, sum(!out$completed & out$side == "new"), sum(!out$completed & out$side == "stored"), name)
  if (miss) 1L else 0L
# L2D-A4o fix1 (end)
}
kn_l2d_mode_carryover <- function(A, tab) {
  if (is.null(A$node_kinds)) stop("--node-kinds is required (hpc/l2d_form_nodekinds.sh on the file of mode nodes)", call. = FALSE)
  kinds <- kn_l2d_read_tsv(A$node_kinds)
  kind_of <- function(n) { k <- kinds$kind[match(n, kinds$node)]; if (is.na(k) || identical(k, "unknown")) NA_character_ else k }
  res <- lapply(seq_len(nrow(tab)), function(i) {
    p <- tab[i, ]
    nw <- kn_l2d_fit_files(A$l2d_root, p$rate_id, p$row_id)
    od <- kn_l2d_fit_files(kn_l2d_stored_root(p$variant, A$s3_root, A$s6_root), p$rate_id, p$row_id)
    id <- data.frame(fit_id = p$row_id, dataset_id = p$dataset_id, arm = p$arm, variant = p$variant, new_node = nw$node, old_node = od$node, stringsAsFactors = FALSE)
    why <- c(if (!nw$completed) "new record missing" else if (!nw$sha_ok) "new record differs from its run record",
             if (!od$completed) "stored record missing" else if (!od$sha_ok) "stored record differs from its run record")
    if (length(why)) return(cbind(id, data.frame(field = paste(why, collapse = "; "), identical = FALSE, n_diff = NA_integer_, max_abs_diff = NA_real_, new_kind = NA_character_,
                                                 old_kind = NA_character_, rule = "both records completed and unchanged", pass = FALSE, stringsAsFactors = FALSE)))
    cbind(id, kn_l2d_carry_rows(kn_l2d_read_rds(nw$file), kn_l2d_read_rds(od$file), p$variant, kind_of(nw$node), kind_of(od$node)))
  })
  x <- do.call(rbind, res)
  # L2D-A4o fix1 (begin; M2 (same rule for the carry-over): with a record missing or changed, the table gets a stamped name, so that the complete run can still write its own)
  unread <- sum(x$rule == "both records completed and unchanged")
  name <- if (unread) sprintf("l2d_a4o_carryover_incomplete__%s.tsv", format(Sys.time(), "%Y%m%dT%H%M%S")) else "l2d_a4o_carryover.tsv"
  if (unread) kn_l2d_say("INCOMPLETE: %d pair(s) without two completed, unchanged records; written %s", unread, name)
  kn_l2d_write_tsv(x, file.path(A$out, name))
  # L2D-A4o fix1 (end)
  ok <- tapply(x$pass, x$fit_id, all)
  within <- length(unique(x$fit_id[x$pass & !x$identical]))
  for (v in kn_l2d_variants()) { ids <- unique(x$fit_id[x$variant == v]); kn_l2d_say("carry-over %s: %d of %d fits pass", v, sum(ok[ids]), length(ids)) }
  kn_l2d_say("carry-over: %d of %d fits pass; %d fit(s) pass within 1e-8 on another kind of node", sum(ok), nrow(tab), within)
  if (sum(ok) != nrow(tab)) { kn_l2d_say("STOP S-A4-2: %d fit(s) do not match the stored records (fields: %s)", sum(!ok), paste(unique(x$field[!x$pass]), collapse = ", ")); return(1L) }
  0L
}
# Every row of one fit table (karst forms: the member is the variant; alfak: the method).
kn_l2d_mode_classify <- function(A) {
  if (is.null(A$tasks) || is.null(A$states) || is.null(A$jobs)) stop("classify needs --tasks, --states and --jobs", call. = FALSE)
  tab <- kn_l2d_read_task(A$tasks)
  if (!nrow(tab) || !all(tab$kind == "fit")) stop("classify takes a fit table", call. = FALSE)
  kn_run2_assert_guard()
  sacct <- kn_run2_read_sacct(readLines(A$states, warn = FALSE))
  jobs <- utils::read.delim(A$jobs, header = FALSE, stringsAsFactors = FALSE, colClasses = c("character", "integer", "integer"), col.names = c("job", "offset", "order"))
  files <- vapply(seq_len(nrow(tab)), function(i) kn_run2_out_file(A$l2d_root, tab[i, ]), "")
  state <- vapply(files, kn_run2_row_state, "")
  cls <- data.frame(class = ifelse(state %in% c("ok", "error"), state, NA_character_), final = FALSE, tier = NA_character_, next_tier = NA_character_, stringsAsFactors = FALSE)
  todo <- is.na(cls$class)
  if (any(todo)) {
    r <- kn_run2_classify(tab[todo, , drop = FALSE], state[todo], sacct, jobs, rep(FALSE, sum(todo)))
    cls$class[todo] <- r$class; cls$final[todo] <- r$final; cls$tier[todo] <- r$tier; cls$next_tier[todo] <- r$next_tier
  }
  outside <- rep(NA_integer_, nrow(tab))
# L2D-A4o fix1 (begin; S3: an ok fit with a map and no value of map_outside_Rd is counted, printed and stops)
  has_map <- rep(FALSE, nrow(tab)); no_value <- rep(FALSE, nrow(tab))
  for (i in which(state == "ok")) {
    rec <- kn_l2d_read_rds(files[i]); n <- kn_l2d_get(rec, "extra", "map_outside_Rd")
    if (!is.null(n)) outside[i] <- as.integer(n)
    has_map[i] <- !is.null(rec$map); no_value[i] <- has_map[i] && (is.null(n) || is.na(n))
  }
  kn_l2d_say("map_outside_Rd read on %d of %d fits with a map", sum(has_map & !no_value), sum(has_map))
# L2D-A4o fix1 (end)
  member <- ifelse(tab$method == "karst", tab$variant, tab$method)
  nc <- cbind(tab[, intersect(c("task", "row_id", "dataset_id", "rate_id", "arm", "method", "variant"), names(tab))], file_state = state, cls)
  tag <- sub("\\.tsv$", "", basename(A$tasks)); stamp <- format(Sys.time(), "%Y%m%dT%H%M%S")     # every classification keeps its own files: none is overwritten
  kn_l2d_write_tsv(nc[!(cls$class %in% c("ok", "error")), , drop = FALSE], file.path(A$l2d_root, "failed", sprintf("%s__%s__fit_rows.tsv", tag, stamp)))
  final <- c("failed_crash", "failed_missing_file", "failed_timeout", "failed_oom_top", "guard_refusal")
  sh <- do.call(rbind, lapply(sort(unique(member), method = "radix"), function(m) {
    i <- member == m
    data.frame(table = tag, member = m, n_planned = sum(i), n_ok = sum(cls$class[i] == "ok"), n_recorded_outcome = sum(cls$class[i] == "error"), n_final_failed = sum(cls$class[i] %in% final),
               n_pending = sum(!(cls$class[i] %in% c("ok", "error", final))), n_guard_refusal = sum(cls$class[i] == "guard_refusal"), n_map_outside_Rd = sum(outside[i] > 0L, na.rm = TRUE), n_map = sum(has_map[i]), n_map_outside_Rd_missing = sum(no_value[i]),   # L2D-A4o fix1
               final_share = sum(cls$class[i] %in% final) / sum(i), stringsAsFactors = FALSE)
  }))
  a <- stats::aggregate(list(n = rep(1L, nrow(tab))), list(member = member, class = cls$class), sum)
  kn_l2d_write_tsv(a[order(a$member, a$class, method = "radix"), , drop = FALSE], file.path(A$out, sprintf("l2d_a4o_fit_classes__%s__%s.tsv", tag, stamp)))
  kn_l2d_write_tsv(sh, file.path(A$out, sprintf("l2d_a4o_fit_shares__%s__%s.tsv", tag, stamp)))
  for (i in seq_len(nrow(sh))) kn_l2d_say("%s %s: %d planned, %d ok, %d recorded outcomes, %d final failures (%.4f), %d pending", tag, sh$member[i], sh$n_planned[i], sh$n_ok[i], sh$n_recorded_outcome[i], sh$n_final_failed[i], sh$final_share[i], sh$n_pending[i])
  if (sum(sh$n_pending)) kn_l2d_say("PENDING: %d row(s) are oom, cancelled, active, input_missing or not submitted: the classification is not final", sum(sh$n_pending))
  bad <- sh$final_share > KL2DC$fail_share | sh$n_guard_refusal > 0L | sh$n_map_outside_Rd > 0L | sh$n_map_outside_Rd_missing > 0L   # L2D-A4o fix1
  if (any(bad)) { kn_l2d_say("STOP S-A4-6: %s (final failures above 5%%, a guard refusal, a map outside R_d, or a map without map_outside_Rd: %d)", paste(sh$member[bad], collapse = ", "), sum(sh$n_map_outside_Rd_missing)); return(1L) }   # L2D-A4o fix1
  if (sum(sh$n_pending)) 1L else 0L
}
kn_l2d_variants <- function() paste0("L2d-", KL2DC$forms)
kn_l2d_label_of_root <- function(root) {
  lab <- basename(sub("/+$", "", root))
  if (!grepl(KL2DC$label_re, lab)) stop(sprintf("refused: %s is not a label folder of stage 1 of amendment 4 (l2d_a4own_<date>)", root), call. = FALSE)
  lab
}
kn_l2d_checks_main <- function(argv) {
  A <- kn_l2d_checks_args(argv)
  if (isTRUE(A$supersede) || nzchar(Sys.getenv("KN_SUPERSEDE", ""))) stop("refused: --supersede, --force and KN_SUPERSEDE are not accepted: a label is never overwritten", call. = FALSE)
  if (is.na(A$mode) || !(A$mode %in% c("nodes", "carryover", "classify"))) stop("usage: kn_l2d_a4o_checks_Ver2.R nodes|carryover|classify ...", call. = FALSE)   # L2D-A4o fix1
  if (is.null(A$l2d_root)) stop("--l2d-root is required", call. = FALSE)
  label <- kn_l2d_label_of_root(A$l2d_root)
  A$out <- if (is.null(A$out)) file.path(A$l2d_root, "tables") else A$out
  kn_run2_assert_guard()
  kn_l2d_say("L2d a4 own checks %s (%s), label %s", A$mode, KL2DC$version, label)
  if (A$mode == "classify") return(kn_l2d_mode_classify(A))
  kn_l2d_check_stored_roots(A$s3_root, A$s6_root)
  tab <- kn_l2d_first_rows(A$l2d_root)
  if (A$mode == "nodes") kn_l2d_mode_nodes(A, tab) else kn_l2d_mode_carryover(A, tab)
}
local({
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  if (!is.na(this) && identical(basename(this), "kn_l2d_a4o_checks_Ver2.R")) {   # L2D-A4o fix1
    Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
    source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) the strict guard first
    suppressPackageStartupMessages(library(digest))                                   # (2) packages and sources
    source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_split_guard.R"))
    source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_run2_lib.R"))
    argv <- commandArgs(trailingOnly = TRUE)
    kn_split_guard_start()                                                             # (3) LAST setup step
    if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)
    quit(status = kn_l2d_checks_main(argv))
  }
})
# L2D-A4o change (end)
