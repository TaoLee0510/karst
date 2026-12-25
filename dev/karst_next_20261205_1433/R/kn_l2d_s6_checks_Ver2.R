# Ver2 (fix round of L2D_6.3 after audit 6.5, log/L2D_6.5.md; R/kn_l2d_s6_checks.R is unchanged). Every changed line is marked `L2D-S6 fix1`; the marks of Ver1 (`L2D-S6 change`) stay. Changes: file names (Ver2 files), S1 (marks on the comment lines), S4 (the refused m4 starts of U4 are listed, the modes table says `refused_start`).
# L2D-S6 change (begin; replaces lines 1-41 of the original)
# kn_l2d_s6_checks_Ver2.R -- the checks before the pilot of stage 6 of line L2d (step 6.3, code A).   # L2D-S6 fix1
# A MARKED COPY of R/kn_l2d_form_checks_Ver3.R (stage 3's checks, sha256 89e461b45353ac4fbb535dffe923d79f15c1c6ddd98993bba79a721a184ebb37, the latest version of the file
# and the one design/D2d_STAGE4_r2.md 14 and the stage-4 note name as the identity function in force; it already contains stage 3's Ver2 file). Every change is marked
# `L2D-S6 change` (one line, or a block between `L2D-S6 change (begin)` and `L2D-S6 change (end)`); every other line is the original's, unchanged.
# Specification: design/D2d_U3U4_r2.md (sha256 083f41fe2e9c026d210a9c741d7444028872b622a2863ffdbf9e3ca7a4fdcb27), sections 8.2, 8.4, 11 to 13; PLAN_L2d_AMENDMENT_3_r3.md (sha256
# fc19a493724ab69c3fc07dc2a222681824271f3236ca2a4216ac1ecc93fa9416) section 5.3; decisions of Tao at S-6a (2026-12-20): D1 (i), candidate I; D4 (a) is the rule of record, a second export
# under (b) is run beside; D13 p = 0.5 for U4a and 0.1 for U4b; the mode check of U4a uses rule M; the flags of note 8.4 with kind `saddle`.
#
# Part 1 (functions; no file is read): the structure check (with R1 as a number, R10 and the fitted set), the gradient check, the Laplace check, the rebuild check on a fit in
#   memory, the start of a mode variant, the silent-data reference pi0 and the flags of U4, the hash of a build. The plug-in R/kn_l2d_s6_plugins_Ver2.R sources this file and calls them   # L2D-S6 fix1
#   inside the fit's own session; the scorer R/kn_l2d_s6_score_Ver2.R sources it for the share functions. Needs the study library lib_l2d_form3 (karst with KnL2dBuild form3) and, for the   # L2D-S6 fix1
#   runner's conditions, R/kn_run2_lib.R sourced before.
# Part 2 (the check jobs, run as a script): reads stored default records, stage 3's records and new L2d records through the split guard and writes the check tables of note section 13.
#   Every check job starts the guard last in its set-up (kn_split_guard_start()).
#
#   Rscript R/kn_l2d_s6_checks_Ver2.R MODE --l2d-root DIR --run2-root DIR --select-dir DIR [--out DIR] [mode options]   # L2D-S6 fix1
#     MODE  source | identity | control | compare | rebuild | rebuild_collect | modes | r8 | times | timing | gate
#   (details at each mode, section 9 of this file). Nothing here fits a model or reads a data set, a population or a truth object.
#
# What the checks are for (note 4 of the plug-in note): a failure is a stop for the main session, not a finding about the forms. A check judges a fit
# only when the fit's own `convergence` is 0 (Tao's ruling (a), 2026-12-18); the structure check does not depend on it.

KL2DC <- list(
  version = "L2d s6 checks Ver1 (design/D2d_U3U4_r2.md 083f41fe)",
  note_sha256 = "083f41fe2e9c026d210a9c741d7444028872b622a2863ffdbf9e3ca7a4fdcb27",
  fd_h = c(1e-3, 1e-4),            # step sizes of the finite difference (amendment 3.3)
  grad_tol = 1e-4,                 # |g - g_fd| <= grad_tol * max(1, |g|) (amendment 3.3)
  inner_tol = 1e-6,                # largest absolute inner gradient (note C3, 4.4 and 4.5)
  rebuild_tol = 1e-8,              # absolute, coefficients and joint objective (amendment 3.3; T4)
  map_tol = 1e-12,                 # relative, the re-exported map (C11)
  design_tol = 1e-12,              # relative, floating design columns (C11)
  lower_gap = 0.01,                # an extra start is lower when J(standard) - J(extra) > this (fixed)
  log4 = log(4),
  chromosome_min_z = 1e-6, chromosome_min_zdiff = 1e-9,
  min_judged = 20L,                # fewer judged fits of 30 per form: told to Tao (C12)
  # L2D-S6 change (begin): the five forms of the stage, the two settings of U4 (D13), the gate and the constants of note 8.4
  forms = c("U0", "U2", "U3", "U4a", "U4b"), new_forms = c("U3", "U4a", "U4b"),
  form_of = c(U0 = "U0", U2 = "U2", U3 = "U3", U4a = "U4", U4b = "U4"),
  share = c(U4a = 0.5, U4b = 0.1),                                # D13 (Tao at S-6a, 2026-12-20); constants of the plug-in
  free_scale = list(U0 = c(TRUE, TRUE, FALSE, TRUE), U2 = c(TRUE, FALSE, FALSE, TRUE), U3 = c(TRUE, FALSE, FALSE, TRUE), U4 = c(TRUE, TRUE, FALSE, TRUE)),
  first_step_sd = 0.01 * sqrt(2),                                 # s_F of the mode starts
  scale_box = c(1e-4, 0.5),                                        # the box of the scale search
  scale_prior_sd = 1.5,
  flags = list(T1a = 0.0212, T2a = 0.0283, Tb = 0.0528, T2b = 0.0576, delta = 0.05, near_bound = 1e-6, set_gap = 0.01),   # note 8.4
  mode_stop = 5L, mode_min_reading = 12L,                         # r3 5.3: stop at 5 or more of 15, or fewer than 12 readings
  mode_u_gap = 0.1,                                                # |u_1 - u_2| >= 0.1 for the start m4 of U4 (note 13 item 6)
  node_tol = 1e-8,                                                 # map and prediction on a node of another kind (the carry-over rule)
  gate_file = file.path("log", "gate_l2d_s6_checks.txt"),
  label_re = "^l2d_s6_[A-Za-z0-9_.-]+$"
  # L2D-S6 change (end)
)
# L2D-S6 change (end; the block that began on line 1)

# L2D-S6 change (begin): what a form's row of note 11.1 says (the prior means of the log scales, the groups), as the structure check wants it
kn_l2d_prior_mean <- function(form, share = NA_real_) {
  switch(form,
         U0 = rep(log(0.01), 4L),
         U2 = , U3 = c(log(0.01 * sqrt(2)), rep(log(0.01), 3L)),
         U4 = c(log(0.01 * sqrt(2) * sqrt(share)), log(0.01 * sqrt(2) * sqrt(1 - share)), log(0.01), log(0.01)),
         stop("no prior means for form ", form, call. = FALSE))
}
kn_l2d_group_want <- function(form, p, n_steps = NA_integer_) {
  switch(form,
         U0 = c(0L, rep(1L, p), rep(2L, p), 4L),
         U2 = c(0L, rep(1L, 2L * p), 4L),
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

# ---- 2b. DESCRIPTION against the file at db9893c1 (note 4.1 item 2) ----------------------------------------------------------------------------------------
kn_l2d_norm_ws <- function(x) trimws(gsub("[[:space:]]+", " ", as.character(x)))
# `base`, `now`: the matrices of read.dcf() (one record each). Returns data.frame(field, status, base, installed): status equal, differs, missing (a field of the db9893c1 file that the installed file lacks) or added.
kn_l2d_description_compare <- function(base, now) {
  fb <- colnames(base); fn <- colnames(now)
  val <- function(m, k) if (k %in% colnames(m)) kn_l2d_norm_ws(m[1L, k]) else NA_character_
  rows <- lapply(fb, function(k) {
    b <- val(base, k); n <- val(now, k)
    data.frame(field = k, status = if (is.na(n)) "missing" else if (identical(b, n) || (!is.na(b) && !is.na(n) && b == n)) "equal" else "differs", base = b, installed = n, stringsAsFactors = FALSE)
  })
  add <- setdiff(fn, fb)
  if (length(add)) rows <- c(rows, lapply(add, function(k) data.frame(field = k, status = "added", base = NA_character_, installed = val(now, k), stringsAsFactors = FALSE)))
  do.call(rbind, rows)
}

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
    whole <- if (fk == "U0") 1L else setdiff(seq_len(ncol(ref)), float)   # intercept and, for U2, U3, U4, every trend column: whole numbers, identical()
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


# ---- 3b. The silent-data reference of U4 and the flags (note 8.2 and 8.4) -----------------------------------------------------------------   # L2D-S6 change (S1)
# L2D-S6 change (begin; added)
# The penalty of the two log trend scales at total T and split pi (nll units) for the preset p (note 8.2): u and v are the distances of log(sigma_d) and log(sigma_s) from the
# prior medians 0.01 * sqrt(2) * sqrt(p) and 0.01 * sqrt(2) * sqrt(1 - p), the prior SD of a log scale is 1.5.
kn_l2d_share_penalty <- function(T, pi, p) {
  u <- log(T * sqrt(pi)) - log(0.01 * sqrt(2) * sqrt(p)); v <- log(T * sqrt(1 - pi)) - log(0.01 * sqrt(2) * sqrt(1 - p))
  (u^2 + v^2) / (2 * KL2DC$scale_prior_sd^2)
}
# The stationary points in pi of that penalty: the roots of u * (1 - pi) = v * pi on the part of (0, 1) that the box of the scale search allows (1e-4 to 0.5 on each scale).
# The scorer and the re-computation solve it by a one-dimensional root search on each branch; no table is read. Returns data.frame(pi, type) with type "min" (the derivative
# of the penalty goes from below 0 to above 0) or "saddle" (from above to below), in increasing order of pi.
kn_l2d_share_stationary <- function(T, p, n_grid = 8001L) {
  box <- KL2DC$scale_box
  lo <- max((box[1L] / T)^2, 1 - box[2L]^2 / T^2); hi <- min(1 - (box[1L] / T)^2, box[2L]^2 / T^2)
  if (!(lo < hi)) return(data.frame(pi = numeric(0), type = character(0), stringsAsFactors = FALSE))
  G <- function(pi) { u <- log(T * sqrt(pi)) - log(0.01 * sqrt(2) * sqrt(p)); v <- log(T * sqrt(1 - pi)) - log(0.01 * sqrt(2) * sqrt(1 - p)); u * (1 - pi) - v * pi }
  # a grid that is fine near 0 and 1 and near 0.5: equally spaced on the logit scale between the box ends
  z <- seq(stats::qlogis(lo), stats::qlogis(hi), length.out = n_grid)
  x <- stats::plogis(z); g <- G(x)
  idx <- which(is.finite(g[-1L]) & is.finite(g[-length(g)]) & sign(g[-1L]) != sign(g[-length(g)]) | g[-1L] == 0)
  out <- lapply(idx, function(i) {
    if (g[i + 1L] == 0 && g[i] != 0) { r <- x[i + 1L] } else
      r <- stats::uniroot(G, c(x[i], x[i + 1L]), tol = 1e-14, extendInt = "no")$root
    data.frame(pi = r, type = if (g[i] < 0) "min" else "saddle", stringsAsFactors = FALSE)
  })
  if (!length(out)) return(data.frame(pi = numeric(0), type = character(0), stringsAsFactors = FALSE))
  r <- do.call(rbind, out); r[order(r$pi), , drop = FALSE]
}
kn_l2d_share_ref <- function(T, p) {
  s <- kn_l2d_share_stationary(T, p)
  list(minima = s$pi[s$type == "min"], saddle = if (any(s$type == "saddle")) s$pi[s$type == "saddle"][1L] else NA_real_)
}
# The width of the set of pi whose penalty lies within `gap` of the penalty's minimum over pi (note 8.3: gap 0.01).
kn_l2d_share_width <- function(T, p, gap = KL2DC$flags$set_gap, n = 400001L) {
  box <- KL2DC$scale_box
  lo <- max((box[1L] / T)^2, 1 - box[2L]^2 / T^2); hi <- min(1 - (box[1L] / T)^2, box[2L]^2 / T^2)
  x <- seq(lo, hi, length.out = n); v <- kn_l2d_share_penalty(T, x, p)
  mean(v <= min(v) + gap) * (hi - lo)
}
# The four constants of note 8.4 from their definitions (to be compared with KL2DC$flags within 1e-4; unit test V9).
kn_l2d_flag_constants <- function() {
  Tstar <- 0.01 * sqrt(2) * exp(0.5)                                  # U4a's threshold
  depth_a <- function(T) { r <- kn_l2d_share_ref(T, 0.5); kn_l2d_share_penalty(T, 0.5, 0.5) - kn_l2d_share_penalty(T, r$minima[1L], 0.5) }
  T1a <- stats::uniroot(function(T) kn_l2d_share_width(T, 0.5, n = 200001L) - 0.5, c(0.012, Tstar), tol = 1e-9)$root
  T2a <- stats::uniroot(function(T) depth_a(T) - KL2DC$flags$set_gap, c(Tstar * 1.0001, 0.05), tol = 1e-9)$root
  has_upper <- function(T) length(kn_l2d_share_ref(T, 0.1)$minima) >= 2L
  lo <- 0.03; hi <- 0.09
  for (i in 1:60) { mid <- (lo + hi) / 2; if (has_upper(mid)) hi <- mid else lo <- mid }
  Tb <- hi
  depth_b <- function(T) { r <- kn_l2d_share_ref(T, 0.1); kn_l2d_share_penalty(T, r$saddle, 0.1) - kn_l2d_share_penalty(T, max(r$minima), 0.1) }
  T2b <- stats::uniroot(function(T) depth_b(T) - KL2DC$flags$set_gap, c(Tb * 1.001, 0.09), tol = 1e-9)$root
  c(T1a = T1a, T2a = T2a, Tb = Tb, T2b = T2b)
}
# The flag of one U4 fit from its two fitted trend scales (note 8.4), in the order of the note: `bound`; then by setting. Returns a one-row data frame:
# total (T-hat), share (pi-hat), flag (one, upper, lower, edge, bound), kind (threshold, saddle or NA), pi_ref (pi0 at T-hat on the fit's own branch; NA for edge and bound),
# displacement (pi-hat - pi0), branch (the side of 1/2, or of the saddle of U4b, on which pi-hat lies for upper, lower and edge; "none" for one and bound), and, for the reading that
# puts the fits of kind `saddle` on the side on which their pi-hat lies (note 8.4, change 2), pi_ref_in and displacement_in: the same as pi_ref and displacement, and for a fit of
# kind saddle the minimum on its side (pi-hat = 1/2 exactly: upper).
kn_l2d_u4_flag <- function(setting, scale_dosage, scale_step, flags = KL2DC$flags) {
  p <- KL2DC$share[[setting]]
  T <- sqrt(scale_dosage^2 + scale_step^2); pi <- scale_dosage^2 / (scale_dosage^2 + scale_step^2)
  bnd <- log(KL2DC$scale_box)
  at_bound <- function(s) any(abs(log(s) - bnd) <= flags$near_bound)
  res <- function(flag, kind = NA_character_, ref = NA_real_, branch = "none", ref_in = ref)
    data.frame(setting = setting, total = T, share = pi, flag = flag, kind = kind, pi_ref = ref, displacement = if (is.finite(ref)) pi - ref else NA_real_, branch = branch,
               pi_ref_in = ref_in, displacement_in = if (is.finite(ref_in)) pi - ref_in else NA_real_, stringsAsFactors = FALSE)
  if (!all(is.finite(c(scale_dosage, scale_step)))) return(res("bound"))
  if (at_bound(scale_dosage) || at_bound(scale_step)) return(res("bound"))
  if (setting == "U4a") {
    if (T < flags$T1a) return(res("one", ref = 0.5))
    if (T <= flags$T2a) return(res("edge", "threshold", branch = if (pi >= 0.5) "upper" else "lower"))
    mins <- kn_l2d_share_ref(T, 0.5)$minima
    if (pi > 0.5 + flags$delta) return(res("upper", ref = max(mins), branch = "upper"))
    if (pi < 0.5 - flags$delta) return(res("lower", ref = min(mins), branch = "lower"))
    side <- if (pi >= 0.5) "upper" else "lower"
    return(res("edge", "saddle", branch = side, ref_in = if (side == "upper") max(mins) else min(mins)))
  }
  ref <- kn_l2d_share_ref(T, p)
  if (T < flags$Tb) return(res("one", ref = ref$minima[1L]))
  ps <- ref$saddle
  if (!is.finite(ps)) return(res("edge", "threshold", branch = if (pi >= 0.5) "upper" else "lower"))
  if (pi < ps - flags$delta) return(res("lower", ref = min(ref$minima), branch = "lower"))
  if (pi > ps + flags$delta && T > flags$T2b) return(res("upper", ref = max(ref$minima), branch = "upper"))
  side <- if (pi >= ps) "upper" else "lower"
  kind <- if (T <= flags$T2b) "threshold" else "saddle"
  res("edge", kind, branch = side, ref_in = if (kind == "saddle") (if (side == "upper") max(ref$minima) else min(ref$minima)) else NA_real_)
}
# L2D-S6 change (end)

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

# One finite-difference gradient comparison at a point. The inner start is fixed at `u` with the package's own
# sparse_joint_fix_inner_start() before every single evaluation of f and of g (finding 3 of the review of the note); TMB's state is
# restored afterwards. Returns list(rows, pass (one logical per parameter), g).
kn_l2d_fd_point <- function(objective, theta, u, point) {
  ns <- kn_l2d_ns(); env <- objective$env
  state <- ns$sparse_joint_tmb_state(env)
  on.exit(ns$sparse_joint_restore_tmb_state(env, state), add = TRUE)
  f_at <- function(th) { ns$sparse_joint_fix_inner_start(env, u); tryCatch(as.numeric(objective$fn(th)), error = function(e) NA_real_) }
  g_at <- function(th) { ns$sparse_joint_fix_inner_start(env, u); tryCatch(as.numeric(objective$gr(th)), error = function(e) rep(NA_real_, length(th))) }
  g <- g_at(theta)
  hs <- KL2DC$fd_h
  rows <- list(); pass <- logical(length(theta))
  for (i in seq_along(theta)) {
    fd <- vapply(hs, function(h) { e <- numeric(length(theta)); e[i] <- h; (f_at(theta + e) - f_at(theta - e)) / (2 * h) }, 0)
    bound <- KL2DC$grad_tol * max(1, abs(g[i]))
    row_pass <- is.finite(g[i]) & is.finite(fd) & abs(g[i] - fd) <= bound
    any_pass <- any(row_pass)
    reason <- if (any_pass) "ok" else if (!is.finite(g[i]) || any(!is.finite(fd))) "not_finite" else
      if (abs(fd[1L] - fd[2L]) > bound) "finite difference not stable" else "gradient differs from the finite difference"
    pass[i] <- any_pass
    rows[[i]] <- data.frame(point = point, param = i, h = hs, g = g[i], g_fd = fd, bound = bound, pass = row_pass, reason = reason, stringsAsFactors = FALSE)
  }
  list(rows = do.call(rbind, rows), pass = pass, g = g)
}

# The gradient of the objective at one point with the inner start fixed at `u` (the outer gradient of 3.5); NA values where TMB fails.
kn_l2d_outer_gradient <- function(objective, theta, u) {
  ns <- kn_l2d_ns(); env <- objective$env
  state <- ns$sparse_joint_tmb_state(env)
  on.exit(ns$sparse_joint_restore_tmb_state(env, state), add = TRUE)
  ns$sparse_joint_fix_inner_start(env, u)
  tryCatch(as.numeric(objective$gr(theta)), error = function(e) rep(NA_real_, length(theta)))
}

# The gradient check of a fit (4.3). Returns list(table, pass, outer_gradient (at the mode), seconds, error).
kn_l2d_gradient_check <- function(fit, obj = kn_l2d_objectives(fit)) {
  t0 <- kn_l2d_elapsed(); ns <- kn_l2d_ns()
  at_start <- kn_l2d_try({
    ns$sparse_joint_inner_mode(obj$at_start, obj$theta0)
    obj$at_start$env$last.par[obj$at_start$env$random]
  })
  p_start <- if (kn_l2d_caught(at_start)) NULL else kn_l2d_fd_point(obj$at_start, obj$theta0, at_start, "start")
  u_mode <- obj$at_mode$env$par[obj$at_mode$env$random]
  p_mode <- kn_l2d_fd_point(obj$at_mode, obj$theta_hat, u_mode, "mode")
  rows <- rbind(if (!is.null(p_start)) p_start$rows else NULL, p_mode$rows)
  if (is.null(p_start)) rows <- rbind(data.frame(point = "start", param = NA_integer_, h = NA_real_, g = NA_real_, g_fd = NA_real_, bound = NA_real_,
                                                 pass = FALSE, reason = paste("no inner mode at the start:", at_start$message), stringsAsFactors = FALSE), rows)
  pass <- !is.null(p_start) && all(p_start$pass) && all(p_mode$pass)
  list(table = rows, pass = pass, outer_gradient = p_mode$g, seconds = kn_l2d_elapsed() - t0)
}

# Smallest pivot (D of an LDL factorisation) of a sparse symmetric matrix; NA when it cannot be factorised.
kn_l2d_min_pivot <- function(H) {
  f <- tryCatch(Matrix::Cholesky(H, LDL = TRUE, super = FALSE), warning = function(w) NULL, error = function(e) NULL)
  if (is.null(f)) return(NA_real_)
  d <- tryCatch(Matrix::diag(Matrix::expand2(f, LDL = TRUE)$D), error = function(e) NULL)
  if (is.null(d)) NA_real_ else min(d)
}

# The Laplace check (4.4): health, not accuracy. `inner_gradient_max`: the package's own gradient of the rebuild at the stored mode.
kn_l2d_laplace_check <- function(fit, inner_gradient_max, obj = kn_l2d_objectives(fit)) {
  t0 <- kn_l2d_elapsed(); ns <- kn_l2d_ns()
  o <- obj$at_mode; env <- o$env
  state <- ns$sparse_joint_tmb_state(env)
  on.exit(ns$sparse_joint_restore_tmb_state(env, state), add = TRUE)
  ns$sparse_joint_fix_inner_start(env, env$par[env$random])
  value <- tryCatch(as.numeric(o$fn(obj$theta_hat)), error = function(e) NA_real_)
  mode <- env$last.par
  pivot <- if (is.finite(value)) {
    H <- tryCatch(env$spHess(mode, random = TRUE), error = function(e) NULL)
    if (is.null(H)) NA_real_ else kn_l2d_min_pivot(H)
  } else NA_real_
  item1 <- is.finite(value) && is.finite(inner_gradient_max) && inner_gradient_max <= KL2DC$inner_tol
  item2 <- is.finite(pivot) && pivot > 0
  fin <- isTRUE(fit$diagnostics$finite_uncertainty) && all(is.finite(fit$trend$covariance))
  data.frame(item = 1:3, check = c("inner optimisation converges", "inner Hessian positive definite", "reported standard deviations finite"),
             pass = c(item1, item2, fin),
             value = c(value, pivot, NA_real_),
             detail = c(sprintf("objective %.10g; inner gradient %.3g (limit %.0e)", value, inner_gradient_max, KL2DC$inner_tol),
                        sprintf("smallest pivot %.4g", pivot),
                        sprintf("finite_uncertainty %s; trend covariance finite %s; prediction$sd is read from the record by the compare job",
                                isTRUE(fit$diagnostics$finite_uncertainty), all(is.finite(fit$trend$covariance)))),
             seconds = kn_l2d_elapsed() - t0, stringsAsFactors = FALSE)
}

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

# ---- 6. The rebuild check (note 4.5) on a fit in memory, for a fresh R session ------------------------------------------------------------------
# `l2d`: the record's extra$l2d (design_sha256, group, prior_mean, free_scale, joint_objective, call). `rec_map`: the record's map
# (k, mean) or NULL. Four items. Returns data.frame(item, check, value, recorded, abs_diff, pass, seconds).
kn_l2d_rebuild_check <- function(fit, l2d, rec_map, form) {
  ns <- kn_l2d_ns()
  one <- function(item, check, f) {
    t0 <- kn_l2d_elapsed(); r <- kn_l2d_try(f())
    if (kn_l2d_caught(r)) return(data.frame(item = item, check = check, value = NA_real_, recorded = NA_real_, abs_diff = NA_real_, pass = FALSE,
                                            seconds = kn_l2d_elapsed() - t0, note = paste("error:", r$message), stringsAsFactors = FALSE))
    data.frame(item = item, check = check, value = r$value, recorded = r$recorded, abs_diff = r$diff, pass = isTRUE(r$pass),
               seconds = kn_l2d_elapsed() - t0, note = if (is.null(r$note)) "" else r$note, stringsAsFactors = FALSE)
  }
  problem <- NULL; rb <- NULL
  r1 <- one(1L, "structure of the rebuilt problem", function() {
    problem <<- ns$sparse_joint_problem(fit$data, fit$settings)
    same <- identical(digest::digest(problem$design$design, algo = "sha256"), l2d$design_sha256) &&
      identical(as.integer(problem$design$group), as.integer(l2d$group)) && identical(as.logical(problem$free_scale), as.logical(l2d$free_scale)) &&
      isTRUE(all(problem$tmb_data$log_scale_prior_mean == l2d$prior_mean)) &&
      (!(form %in% c("U2", "U3", "U4")) || identical(as.integer(problem$form_reference), as.integer(fit$trend$form_reference)))   # L2D-S6 change
    # L2D-S6 change (begin): the fitted set of U3 and U4; for U4 R11 (p and the prior medians, the same expression on both sides)
    if (form %in% c("U3", "U4")) same <- same && identical(problem$form_levels, matrix(as.integer(fit$trend$form_levels), ncol = 2L)) &&
        identical(problem$form_levels, matrix(as.integer(l2d$levels), ncol = 2L))
    if (form == "U4") {
      p <- fit$settings$trend_share
      want <- c(log(0.01 * sqrt(2) * sqrt(p)), log(0.01 * sqrt(2) * sqrt(1 - p)))
      same <- same && identical(p, fit$trend$form_share) && identical(p, l2d$share_preset) && identical(log(fit$trend$form_prior_median), want) &&
        identical(want, problem$tmb_data$log_scale_prior_mean[1:2])
    }
    # L2D-S6 change (end)
    list(value = NA_real_, recorded = NA_real_, diff = NA_real_, pass = same,
         note = sprintf("design hash, groups, free scales, prior means%s", if (form %in% c("U2", "U3", "U4")) ", reference" else ""))   # L2D-S6 change
  })
  r2 <- one(2L, "the package's own gradient of the rebuild", function() {
    rb <<- ns$sparse_joint_rebuild(fit)
    g <- as.numeric(rb$solver$gradient)
    list(value = g, recorded = KL2DC$inner_tol, diff = NA_real_, pass = isTRUE(rb$solver$stored) && is.finite(g) && g <= KL2DC$inner_tol,
         note = sprintf("stored mode used %s", isTRUE(rb$solver$stored)))
  })
  r3 <- one(3L, "joint objective and trend coefficients at the stored mode", function() {
    if (is.null(rb)) stop("no rebuild")
    o <- rb$objective
    jo <- as.numeric(o$env$f(o$env$par, order = 0L))
    cf <- as.numeric(rb$solver$mode[rb$solver$names == "coef"])
    d_j <- abs(jo - l2d$joint_objective); d_c <- max(abs(cf - as.numeric(fit$trend$coefficients)))
    list(value = jo, recorded = l2d$joint_objective, diff = max(d_j, d_c),
         pass = is.finite(d_j) && is.finite(d_c) && d_j <= KL2DC$rebuild_tol && d_c <= KL2DC$rebuild_tol,
         note = sprintf("objective difference %.3g, largest coefficient difference %.3g (limit %.0e)", d_j, d_c, KL2DC$rebuild_tol))
  })
  r4 <- one(4L, "as_alfak() again: k identical, mean within 1e-12 relative", function() {
    if (is.null(rec_map)) return(list(value = NA_real_, recorded = NA_real_, diff = NA_real_, pass = TRUE, note = "not applicable: the record holds no map"))
    cl <- l2d$call
    out <- karst::as_alfak(fit, minobs = cl$minobs, nboot = cl$nboot, n0 = cl$n0, nb = cl$nb, correct_efflux = TRUE, first_time = cl$first_time,
                           xval = FALSE, seed = cl$seed)
    ls <- out$landscape
    same_k <- identical(as.character(ls$k), as.character(rec_map$k))
    m <- as.numeric(ls$mean); mr <- as.numeric(rec_map$mean)
    d <- if (same_k) max(abs(m - mr) / pmax(1, abs(mr))) else NA_real_
    list(value = d, recorded = 0, diff = d, pass = same_k && is.finite(d) && d <= KL2DC$map_tol,
         note = sprintf("k identical %s; mean identical %s", same_k, same_k && identical(m, mr)))
  })
  do.call(rbind, list(r1, r2, r3, r4))
}

# ---- 7. The start of a mode variant (note 13 item 6; D8, D12) --------------------------------------------------------------------------------------   # L2D-S6 change (S1)
# Variants -m1 .. -m4 of U3, U4a and U4b. The key holds the stage (s6 or cpl, from the row's purpose) and the form with its setting (R9): the number of draws differs by form.   # L2D-S6 change (S1)
# The session's generator kinds and state are saved, the start drawn under Mersenne-Twister with inversion and rejection sampling, and the session's generator restored   # L2D-S6 change (S1)
# before the caller sets the fit's own seed. Four uniforms on (-1, 1) come first, then one standard normal per trend coefficient; the number of trend coefficients is known   # L2D-S6 change (S1)
# only inside the fit's problem, so the coefficients are given as a function of it (the patch's `trend_start` accepts a function of that number).   # L2D-S6 change (S1)
# L2D-S6 change (begin; replaces lines 350-390 of the original)
kn_l2d_mode_seed_key <- function(dataset_id, k, form_key, stage) sprintf("l2d|%s|modes|%s|%s|m%d", stage, dataset_id, form_key, as.integer(k))
kn_l2d_mode_stage <- function(purpose) {
  s <- c(`L2d-s6-modes` = "s6", `L2d-cpl-modes` = "cpl")[as.character(purpose)]
  if (is.na(s)) stop(structure(class = c("kn_run2_fail", "error", "condition"), list(message = sprintf("the purpose %s is not a mode-check purpose", purpose), call = NULL, exit = 1L)))
  unname(s)
}
kn_l2d_mode_draws <- function(dataset_id, k, form_key, stage, n_trend) {
  seed <- kn_run2_seed(kn_l2d_mode_seed_key(dataset_id, k, form_key, stage))
  env <- globalenv()
  had <- exists(".Random.seed", envir = env, inherits = FALSE)
  old_state <- if (had) get(".Random.seed", envir = env, inherits = FALSE)
  old_kind <- RNGkind()
  on.exit({
    suppressWarnings(RNGkind(old_kind[[1L]], old_kind[[2L]], old_kind[[3L]]))
    if (had) assign(".Random.seed", old_state, envir = env) else if (exists(".Random.seed", envir = env, inherits = FALSE)) rm(".Random.seed", envir = env)
  }, add = TRUE)
  RNGkind("Mersenne-Twister", "Inversion", "Rejection")
  set.seed(seed)
  u <- stats::runif(4L, -1, 1)
  z <- stats::rnorm(n_trend)
  list(seed = seed, key = kn_l2d_mode_seed_key(dataset_id, k, form_key, stage), u = u, z = z)
}
# The shift of the four log scales of start k (note 13 item 6). `free`: the form's free scales; `u`: the four uniforms.
kn_l2d_mode_shift <- function(k, form_key, free, u) {
  l4 <- KL2DC$log4
  if (form_key == "U3") return(switch(k, `1` = ifelse(free, l4, 0), `2` = ifelse(free, -l4, 0), `3` = rep(0, 4L), `4` = ifelse(free, u * l4, 0)))
  switch(k, `1` = c(l4, -l4, 0, 0), `2` = c(-l4, l4, 0, 0), `3` = rep(0, 4L), `4` = ifelse(free, u * l4, 0))
}
# The start of variant k: list(trend_start = list(coef, log_scale_shift) as a function of the number of trend coefficients, record = a function that fills the record from the
# coefficients the fit stored). `form_key`: U3, U4a or U4b.
kn_l2d_mode_start <- function(dataset_id, k, form_key, stage) {
  stopifnot(k %in% 1:4, form_key %in% KL2DC$new_forms, stage %in% c("s6", "cpl"))
  free <- KL2DC$free_scale[[KL2DC$form_of[[form_key]]]]
  s_f <- KL2DC$first_step_sd
  d0 <- kn_l2d_mode_draws(dataset_id, k, form_key, stage, 0L)                       # the four uniforms do not depend on the number of coefficients
  shift <- as.numeric(kn_l2d_mode_shift(k, form_key, free, d0$u))
  if (k == 4L && form_key != "U3" && abs(d0$u[1L] - d0$u[2L]) < KL2DC$mode_u_gap)
    stop(structure(class = c("kn_run2_fail", "error", "condition"), list(message = sprintf("the start m4 of %s %s has |u_1 - u_2| below %g", dataset_id, form_key, KL2DC$mode_u_gap), call = NULL, exit = 1L)))
  trend_start <- function(n_trend) {
    dr <- kn_l2d_mode_draws(dataset_id, k, form_key, stage, n_trend)
    if (k >= 3L) {
      a <- abs(dr$z)
      if (any(a < KL2DC$chromosome_min_z) || any(abs(outer(a, a, "-"))[upper.tri(diag(length(a)))] < KL2DC$chromosome_min_zdiff)) {
        stop(structure(class = c("kn_run2_fail", "error", "condition"),
                       list(message = sprintf("the start of %s m%d lies on a line of symmetry (|z| below 1e-6 or two |z| within 1e-9)", dataset_id, k), call = NULL, exit = 1L)))
      }
    }
    list(coef = as.numeric(if (k >= 3L) s_f * dr$z else rep(0, n_trend)), log_scale_shift = shift)
  }
  list(trend_start = trend_start,
       record = list(k = k, key = d0$key, seed = d0$seed, form_key = form_key, stage = stage, u = d0$u, type = c("scales up", "scales down", "coefficients", "scales and coefficients")[k],
                     log_scale_shift = shift, s_F = s_f))
}
# L2D-S6 change (end)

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

# L2D-S6 fix1 (begin; S4 of the audit 6.5: the refused m4 starts of U4)
# The m4 start of U4a and U4b is refused when |u_1 - u_2| < 0.1 (note 13 item 6: the two scales must start apart). The four uniforms come from the key alone (no data), so the refused starts of every data set are known when the tables are made.
# Main-session ruling of 2026-12-20 (Tao may change it): a refused start counts as "no start" for that data set and form; it is not redrawn (no new seed key); rule M and the count "fewer than 12 of 15 data sets give a reading" read the starts that exist.
kn_l2d_mode_refused_start <- function(dataset_id, form_key, stage = "s6") {
  if (!(form_key %in% c("U4a", "U4b"))) return(FALSE)
  u <- kn_l2d_mode_draws(dataset_id, 4L, form_key, stage, 0L)$u
  abs(u[1L] - u[2L]) < KL2DC$mode_u_gap
}
# One row per (data set, U4 form): u_1, u_2, their gap and whether the m4 start is refused. Returns data.frame(dataset_id, form, k, u1, u2, gap, refused).
kn_l2d_modes_refused_table <- function(dataset_ids, stage = "s6") {
  g <- expand.grid(dataset_id = as.character(dataset_ids), form = c("U4a", "U4b"), stringsAsFactors = FALSE)
  u <- lapply(seq_len(nrow(g)), function(i) kn_l2d_mode_draws(g$dataset_id[i], 4L, g$form[i], stage, 0L)$u)
  data.frame(dataset_id = g$dataset_id, form = g$form, k = 4L, u1 = vapply(u, `[`, 0, 1L), u2 = vapply(u, `[`, 0, 2L), gap = abs(vapply(u, `[`, 0, 1L) - vapply(u, `[`, 0, 2L)),
             refused = abs(vapply(u, `[`, 0, 1L) - vapply(u, `[`, 0, 2L)) < KL2DC$mode_u_gap, stringsAsFactors = FALSE)
}
# The printed count per form: data sets, refused starts.
kn_l2d_modes_refused_counts <- function(rt) do.call(rbind, lapply(c("U4a", "U4b"), function(f) data.frame(form = f, n_datasets = sum(rt$form == f), n_refused = sum(rt$refused[rt$form == f]), stringsAsFactors = FALSE)))
# L2D-S6 fix1 (end)

# L2D-S6 change (begin; added): the control of the U2 path (R3) and the R8 comparison, and the reading of the mode check with rule M
# Two data frames (a map or a prediction) are close when they have the same dimensions and names, equal non-numeric columns, and numeric columns that differ by at most `tol`.
kn_l2d_close <- function(a, b, tol = KL2DC$node_tol) {
  if (!is.data.frame(a) || !is.data.frame(b)) return(identical(a, b))
  if (!identical(dim(a), dim(b)) || !identical(names(a), names(b))) return(FALSE)
  all(vapply(names(a), function(cn) {
    x <- a[[cn]]; y <- b[[cn]]
    if (is.numeric(x) && is.numeric(y)) all((is.na(x) & is.na(y)) | (!is.na(x) & !is.na(y) & abs(x - y) <= tol)) else identical(as.character(x), as.character(y))
  }, NA))
}
# The U2 control (R3): the ten fields of the identity, and extra$l2d$reference, of a new L2d-U2 record against stage 3's record of the same fit id. The build hashes are not compared: the two
# libraries (lib_l2d_form, lib_l2d_form3) differ in DESCRIPTION, so their build hashes differ by construction. status, convergence, seed, seed_key, as_alfak seed, rng, minobs, domain and the
# reference must be identical(); map and prediction identical() on nodes of the same known kind, else close to 1e-8 (the carry-over rule of stage 4); an unknown kind is a failure.
# Returns data.frame(field, identical, n_diff, max_abs_diff, new_kind, old_kind, rule, pass).
kn_l2d_control_rows <- function(new, old, kind_new, kind_old) {
  rows <- kn_l2d_identity_rows(new, old)
  rows <- rbind(rows, data.frame(field = "reference", identical = identical(new$extra$l2d$reference, old$extra$l2d$reference), n_diff = NA_integer_, max_abs_diff = NA_real_, stringsAsFactors = FALSE))
  known <- !is.na(kind_new) && !is.na(kind_old)
  same_kind <- known && identical(kind_new, kind_old)
  vals <- list(map = function(r) r$map, prediction = function(r) r$prediction)
  rows$rule <- ifelse(rows$field %in% names(vals), if (same_kind) "identical on the same kind of node" else "1e-8 on another kind of node (unknown kind: failure)", "identical")
  rows$new_kind <- kind_new; rows$old_kind <- kind_old
  rows$pass <- rows$identical
  for (nm in names(vals)) {
    i <- which(rows$field == nm)
    if (!rows$identical[i] && known && !same_kind) rows$pass[i] <- kn_l2d_close(vals[[nm]](new), vals[[nm]](old), KL2DC$node_tol)
  }
  rows
}
# R8: the U3 fit of a data set whose only major is r against the U2 fit of the same row: map, domain, prediction, convergence, the fitted log scales and J.
kn_l2d_r8_rows <- function(u3, u2, kind_3, kind_2) {
  known <- !is.na(kind_3) && !is.na(kind_2); same_kind <- known && identical(kind_3, kind_2)
  f <- list(map = function(r) r$map, domain = function(r) r$domain, prediction = function(r) r$prediction, convergence = function(r) r$convergence,
            log_scale = function(r) r$extra$l2d$log_scale, J = function(r) r$extra$l2d$objective)
  do.call(rbind, lapply(names(f), function(nm) {
    a <- f[[nm]](u3); b <- f[[nm]](u2); same <- identical(a, b)
    ok <- same || (nm %in% c("map", "prediction") && known && !same_kind && kn_l2d_close(a, b, KL2DC$node_tol))
    data.frame(field = nm, identical = same, pass = ok, new_kind = kind_3, old_kind = kind_2, stringsAsFactors = FALSE)
  }))
}

# The reading of the mode check (note 13 item 6) from a table with one row per data set, form key (U3, U4a, U4b) and start:
#   data set, form, k (0 = standard start), J (NA when the fit ended in error or has no finite J).
# `standard`: for U4a, data.frame(dataset_id, saddle_stay) (the standard-start fit has T-hat above T2a and pi-hat within 0.05 of 1/2; note 13 item 6 rule M item 1).
# U3 and U4b: r3's rule: stop when 5 or more of the data sets have a lower start, or fewer than 12 have a reading. U4a: rule M (Tao at S-6a): a lower start in a data set with
# saddle_stay is counted apart and not towards the stop; stop S-6b if (i) 5 or more data sets have a lower start outside saddle_stay, or (ii) fewer than 12 give a reading, or (iii)
# saddle_stay holds in 5 or more. Returns list(per, counts, stop, cannot_be_read, saddle_stop, message).
kn_l2d_modes_reading <- function(tab, standard = NULL) {
  per <- do.call(rbind, lapply(split(tab, list(tab$dataset_id, tab$form), drop = TRUE), function(d) {
    J0 <- d$J[d$k == 0L]; J0 <- if (length(J0)) J0[[1L]] else NA_real_
    ex <- d[d$k > 0L, , drop = FALSE]
    reading <- is.finite(J0)
    lower <- reading & is.finite(ex$J) & (J0 - ex$J > KL2DC$lower_gap)
    nref <- if ("refused_start" %in% names(ex)) sum(ex$refused_start %in% TRUE) else 0L   # L2D-S6 fix1 (S4)
    data.frame(dataset_id = d$dataset_id[[1L]], form = d$form[[1L]], J_standard = J0, reading = reading, n_starts = nrow(ex) - nref, n_lower = sum(lower),   # L2D-S6 fix1 (S4): the starts that exist
               any_lower = reading && any(lower), n_failed = sum(!is.finite(ex$J)) - nref, n_refused = nref, stringsAsFactors = FALSE)
  }))
  rownames(per) <- NULL
  per$saddle_stay <- FALSE
  if (!is.null(standard)) { m <- match(paste(per$dataset_id, per$form), paste(standard$dataset_id, "U4a")); per$saddle_stay <- per$form == "U4a" & (standard$saddle_stay[m] %in% TRUE) }
  counts <- do.call(rbind, lapply(KL2DC$new_forms, function(f) {
    p <- per[per$form == f, , drop = FALSE]
    data.frame(form = f, n_datasets = nrow(p), n_reading = sum(p$reading), c_F = sum(p$any_lower), c_outside_saddle = sum(p$any_lower & !p$saddle_stay),
               c_by_prior_shape = sum(p$any_lower & p$saddle_stay), n_saddle_stay = sum(p$saddle_stay), n_refused_starts = sum(p$n_refused), stringsAsFactors = FALSE)   # L2D-S6 fix1 (S4)
  }))
  few <- any(counts$n_reading < KL2DC$mode_min_reading)
  stop_form <- ifelse(counts$form == "U4a", counts$c_outside_saddle >= KL2DC$mode_stop, counts$c_F >= KL2DC$mode_stop)
  saddle_stop <- any(counts$form == "U4a" & counts$n_saddle_stay >= KL2DC$mode_stop)
  stop_rule <- any(stop_form)
  msg <- if (few) "fewer than 12 of the 15 data sets have a reading for a form: the check cannot be read (stop S-6b)" else
    if (stop_rule) sprintf("stop S-6b: a new form has a lower start in %s data sets (5 or more; U4a counts those outside saddle_stay)", paste(counts$form[stop_form], collapse = ", ")) else
      if (saddle_stop) sprintf("stop S-6b, question to Tao: \"The standard fit of U4a sits on the saddle of its own prior in %d of 15 data sets. Is U4a read as it is, with those fits flagged; or are its readings of pi-hat dropped and its rows kept; or does the start change, in a revised note?\"",
                               counts$n_saddle_stay[counts$form == "U4a"]) else "no stop"
  list(per = per, counts = counts, stop = stop_rule, cannot_be_read = few, saddle_stop = saddle_stop, message = msg)
}
# L2D-S6 change (end)


# ---- 9. The check jobs (run as a script) ------------------------------------------------------------------------------------------------------------
# L2D-S6 change (begin; replaces lines 449-826 of the original: the five forms, the control of the U2 path, rule M, R8, the label in the gate)
# Modes:
#   source           note 13 item 1: the 30 stored default records of the check set against the code and the library. Needs --stage2-lib (the library the
#                    stored fits loaded), --study-lib (lib_l2d_form3), --base-export (an export of db9893c1 with DESCRIPTION), optional --node-kinds FILE.
#                    Item 8 (karst.so of the study library equals stage 2's: no change in C++) is a stop here.
#   identity         the 30 L2d-U0 records of the stage-6 label against the stored default records (R2).
#   control          the 30 L2d-U2 records of the stage-6 label against stage 3's records of the same fit ids (R3). Needs --s3-root (stage 3's label folder) and --node-kinds.
#   compare          gradient, Laplace and structure results written in the 150 records (120 new fits, 30 controls) -> tables, judged counts.
#   rebuild          ONE record (--fit-id or --index 1..150), a fresh session; writes <out>/rebuild/<fit_id>.tsv
#   rebuild_collect  merges the rebuild files into l2d_s6_chk_rebuild.tsv, with judged counts
#   modes            the 180 mode fits + the standard fits -> l2d_s6_chk_modes*.tsv (rule M for U4a)
#   r8               R8: the U3 record of every data set whose only major is r against the U2 record of stage 4 (--s4-root) -> l2d_s6_chk_r8.tsv; none is a reservation, not a pass
#   times            the stored cost of every pilot row; the first array's estimate (the stored U0 seconds x 5)
#   timing           T_fit of the first array against the stored seconds, record sizes, the estimates of the mode check and of the pilot array
#   gate             writes log/gate_l2d_s6_checks.txt (PASS, the build, the label) from the tables; used by the main session at step 6.9 only
# Options: --l2d-root DIR (results_hpc/l2d/<label>), --run2-root DIR (stage 2's results with the stored fits), --select-dir DIR (folder of stage 3's lists, default <l2d-root>/tables),
# --out DIR (default <l2d-root>/tables), --accepted-control ID,ID (control fits whose failure of the gradient check Tao accepted in stage 3 and that does not stop again).
if (!exists("kn_l2d_checks_main_defined")) kn_l2d_checks_main_defined <- TRUE

kn_l2d_checks_args <- function(a) {
  opt <- function(k, d = NULL) if (k %in% a) a[match(k, a) + 1L] else d
  list(mode = a[1L], l2d_root = opt("--l2d-root"), run2_root = opt("--run2-root"), select_dir = opt("--select-dir"), out = opt("--out"),
       fit_id = opt("--fit-id"), stage2_lib = opt("--stage2-lib"), study_lib = opt("--study-lib"), base_export = opt("--base-export"),
       node_kinds = opt("--node-kinds"), first_array = opt("--first-array"), stored_times = opt("--stored-times"), gate_file = opt("--gate-file"),
       index = opt("--index"), s3_root = opt("--s3-root"), s4_root = opt("--s4-root"), accepted = opt("--accepted-control"), supersede = any(a %in% c("--supersede", "--force")))
}

kn_l2d_read_tsv <- function(f) {                        # tables of this study without a split column (note 9): lists, check tables, kinds
  kn_run2_assert_guard()
  utils::read.delim(f, stringsAsFactors = FALSE, quote = "", comment.char = "", colClasses = "character", na.strings = "NA")
}
kn_l2d_write_tsv <- function(x, f) {
  dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE)
  tmp <- paste0(f, ".tmp", Sys.getpid())
  utils::write.table(x, tmp, sep = "\t", quote = FALSE, row.names = FALSE, na = "NA")
  if (!file.rename(tmp, f)) stop("could not write ", f, call. = FALSE)
  invisible(f)
}
kn_l2d_read_rds <- function(f) { kn_run2_assert_guard(); readRDS(f) }
kn_l2d_record_file <- function(root, rate_id, fit_id) kn_run2_out_file(root, list(kind = "fit", method = "karst", rate_id = rate_id, row_id = fit_id))
kn_l2d_key0 <- function(dataset_id) sprintf("fit|%s|karst|default", dataset_id)
kn_l2d_fit_id <- function(dataset_id, arm, variant) kn_run2_fit_id(dataset_id, "karst", arm, variant)
kn_l2d_stored_id <- function(dataset_id, arm) kn_l2d_fit_id(dataset_id, arm, "default")
kn_l2d_variants <- function() paste0("L2d-", KL2DC$forms)
# The label of a --l2d-root folder (its last part): stage 6 has one label, l2d_s6_<date>.
kn_l2d_label_of_root <- function(root) {
  lab <- basename(sub("/+$", "", root))
  if (!grepl(KL2DC$label_re, lab)) stop(sprintf("refused: %s is not a stage-6 label folder (l2d_s6_<date>)", root), call. = FALSE)
  lab
}

kn_l2d_checks_main <- function(argv) {
  A <- kn_l2d_checks_args(argv)
  if (isTRUE(A$supersede) || nzchar(Sys.getenv("KN_SUPERSEDE", ""))) stop("refused: --supersede, --force and KN_SUPERSEDE are not accepted: a stage-6 label is never overwritten", call. = FALSE)
  modes_ok <- c("source", "identity", "control", "compare", "rebuild", "rebuild_collect", "modes", "r8", "times", "timing", "gate")
  if (is.na(A$mode) || !(A$mode %in% modes_ok)) stop("usage: kn_l2d_s6_checks_Ver2.R MODE ...; MODE is one of ", paste(modes_ok, collapse = ", "), call. = FALSE)   # L2D-S6 fix1
  if (is.null(A$l2d_root)) stop("--l2d-root is required", call. = FALSE)
  label <- kn_l2d_label_of_root(A$l2d_root)
  A$select_dir <- if (is.null(A$select_dir)) file.path(A$l2d_root, "tables") else A$select_dir
  A$out <- if (is.null(A$out)) file.path(A$l2d_root, "tables") else A$out
  kn_run2_assert_guard()
  sel <- kn_l2d_read_tsv(file.path(A$select_dir, "l2d_s3_select.tsv"))
  chk <- sel[sel$stratum == "check", , drop = FALSE]
  say <- function(...) cat(sprintf(...), "\n", sep = "")
  say("L2d stage-6 checks %s (%s), label %s, %d check data sets in the list", A$mode, KL2DC$version, label, length(unique(chk$dataset_id)))
  stored_rec <- function(d, arm, rate) kn_l2d_read_rds(kn_l2d_record_file(A$run2_root, rate, kn_l2d_stored_id(d, arm)))
  new_rec <- function(d, arm, rate, variant) kn_l2d_read_rds(kn_l2d_record_file(A$l2d_root, rate, kn_l2d_fit_id(d, arm, variant)))
  grid <- expand.grid(i = seq_len(nrow(chk)), arm = c("oracle", "default"), stringsAsFactors = FALSE)
  grid$dataset_id <- chk$dataset_id[grid$i]; grid$rate_id <- chk$rate_id[grid$i]

  if (A$mode == "identity") {
    # an identity record ran on a node of the kind of its stored fit, with the stored array's cores per task (1); a different kind or another core count is a stop
    kinds <- if (!is.null(A$node_kinds)) kn_l2d_read_tsv(A$node_kinds) else NULL
    st_times <- file.path(A$out, "l2d_s6_stored_times.tsv")
    cores <- if (file.exists(st_times)) suppressWarnings(as.integer(kn_l2d_read_tsv(st_times)$stored_cores_per_task)) else NA_integer_
    cores <- if (length(cores) && any(is.finite(cores))) unique(cores[is.finite(cores)]) else NA_integer_
    rows <- list(); nrows <- list()
    for (j in seq_len(nrow(grid))) {
      g <- grid[j, ]; nw <- new_rec(g$dataset_id, g$arm, g$rate_id, "L2d-U0"); sd <- stored_rec(g$dataset_id, g$arm, g$rate_id)
      fid <- kn_l2d_fit_id(g$dataset_id, g$arm, "L2d-U0")
      rows[[j]] <- cbind(data.frame(fit_id = fid, dataset_id = g$dataset_id, arm = g$arm, stringsAsFactors = FALSE), kn_l2d_identity_rows(nw, sd))
      k_old <- if (is.null(kinds)) NA_character_ else kinds$kind[match(as.character(sd$node), kinds$node)]
      k_new <- if (is.null(kinds)) NA_character_ else kinds$kind[match(as.character(nw$node), kinds$node)]
      nrows[[j]] <- data.frame(fit_id = fid, stored_node = as.character(sd$node), new_node = as.character(nw$node), stored_kind = k_old, new_kind = k_new,
                               kind_equal = !is.na(k_old) && !is.na(k_new) && identical(k_old, k_new), stringsAsFactors = FALSE)
    }
    tab <- do.call(rbind, rows); nt <- do.call(rbind, nrows)
    nt$stored_cores_per_task <- if (length(cores) == 1L) cores else NA_integer_
    nt$cores_ok <- length(cores) == 1L && !is.na(cores) && cores == 1L
    kn_l2d_write_tsv(tab, file.path(A$out, "l2d_s6_chk_identity.tsv")); kn_l2d_write_tsv(nt, file.path(A$out, "l2d_s6_chk_identity_nodes.tsv"))
    n_ok <- sum(tapply(tab$identical, tab$fit_id, all))
    say("identity: %d of %d fits equal in every field", n_ok, length(unique(tab$fit_id)))
    if (is.null(kinds)) say("STOP: no --node-kinds file: the node kind of the stored and of the new fits cannot be compared (note 4.1 item 7)")
    if (!all(nt$kind_equal)) say("STOP: %d identity fit(s) ran on a node of another kind than the stored fit (or a kind is unknown): see l2d_s6_chk_identity_nodes.tsv", sum(!nt$kind_equal))
    if (!all(nt$cores_ok)) say("STOP: the stored array's cores per task is %s, not 1 (run `times` with --first-array first): the L2d arrays use 1 core per task",
                               if (length(cores) == 1L && !is.na(cores)) cores else "unknown")
    quit(status = if (n_ok == length(unique(tab$fit_id)) && all(nt$kind_equal) && all(nt$cores_ok)) 0L else 1L)
  }
  if (A$mode == "control") {
    if (is.null(A$s3_root) || is.null(A$node_kinds)) stop("--s3-root and --node-kinds are required", call. = FALSE)
    kinds <- kn_l2d_read_tsv(A$node_kinds)
    rows <- list()
    for (j in seq_len(nrow(grid))) {
      g <- grid[j, ]; fid <- kn_l2d_fit_id(g$dataset_id, g$arm, "L2d-U2")
      nw <- new_rec(g$dataset_id, g$arm, g$rate_id, "L2d-U2")
      old <- kn_l2d_read_rds(kn_l2d_record_file(A$s3_root, g$rate_id, fid))
      k_new <- kinds$kind[match(as.character(nw$node), kinds$node)]; k_old <- kinds$kind[match(as.character(old$node), kinds$node)]
      rows[[j]] <- cbind(data.frame(fit_id = fid, dataset_id = g$dataset_id, arm = g$arm, stringsAsFactors = FALSE), kn_l2d_control_rows(nw, old, k_new, k_old))
    }
    tab <- do.call(rbind, rows)
    kn_l2d_write_tsv(tab, file.path(A$out, "l2d_s6_chk_control.tsv"))
    n_ok <- sum(tapply(tab$pass, tab$fit_id, all))
    say("U2 control: %d of %d fits pass (ten fields and the reference; map and prediction by the kind of node)", n_ok, length(unique(tab$fit_id)))
    quit(status = if (n_ok == length(unique(tab$fit_id))) 0L else 1L)
  }
  if (A$mode == "compare") {
    accepted <- if (is.null(A$accepted)) character(0) else strsplit(A$accepted, ",", fixed = TRUE)[[1L]]
    ids <- list()
    for (j in seq_len(nrow(grid))) for (v in kn_l2d_variants()) {
      g <- grid[j, ]
      ids[[length(ids) + 1L]] <- data.frame(dataset_id = g$dataset_id, arm = g$arm, rate_id = g$rate_id, variant = v, stringsAsFactors = FALSE)
    }
    ids <- do.call(rbind, ids)
    G <- list(); L <- list(); S <- list(); H <- list()
    for (k in seq_len(nrow(ids))) {
      g <- ids[k, ]; fid <- kn_l2d_fit_id(g$dataset_id, g$arm, g$variant)
      f <- kn_l2d_record_file(A$l2d_root, g$rate_id, fid)
      if (!file.exists(f)) next
      r <- kn_l2d_read_rds(f); l2d <- r$extra$l2d
      conv <- r$convergence; judged <- is.finite(conv) && conv == 0L
      id <- data.frame(fit_id = fid, dataset_id = g$dataset_id, arm = g$arm, form = kn_l2d_form_key(r), convergence = conv, judged = judged, stringsAsFactors = FALSE)
      ck <- l2d$checks
      if (!is.null(ck$gradient$table)) G[[length(G) + 1L]] <- cbind(id, ck$gradient$table, seconds = ck$gradient$seconds, stringsAsFactors = FALSE)
      lp <- ck$laplace
      if (!is.null(lp)) {
        # item 3 also needs prediction$sd finite at every node with a finite fitness (the runner predicts after run())
        lp$pass[3L] <- isTRUE(lp$pass[3L]) && !is.null(r$prediction) && all(is.finite(r$prediction$sd[is.finite(r$prediction$fitness)]))
        L[[length(L) + 1L]] <- cbind(id, lp, stringsAsFactors = FALSE)
      }
      if (!is.null(l2d$structure)) S[[length(S) + 1L]] <- cbind(id, l2d$structure, stringsAsFactors = FALSE)
      H[[length(H) + 1L]] <- cbind(id, data.frame(gradient_pass = isTRUE(ck$gradient$pass), laplace_pass = !is.null(lp) && all(lp$pass),
                                                    structure_ok = isTRUE(l2d$structure_ok), post_error = if (is.null(l2d$post_error)) NA_character_ else l2d$post_error, stringsAsFactors = FALSE))
    }
    bind <- function(l) if (length(l)) do.call(rbind, l) else NULL
    Gt <- bind(G); Lt <- bind(L); St <- bind(S); Ht <- bind(H)
    if (!is.null(Gt)) kn_l2d_write_tsv(Gt, file.path(A$out, "l2d_s6_chk_gradient.tsv"))
    if (!is.null(Lt)) kn_l2d_write_tsv(Lt, file.path(A$out, "l2d_s6_chk_laplace.tsv"))
    if (!is.null(St)) kn_l2d_write_tsv(St, file.path(A$out, "l2d_s6_chk_structure.tsv"))
    judged <- do.call(rbind, lapply(c("gradient", "laplace", "structure"), function(ch) {
      do.call(rbind, lapply(KL2DC$forms, function(fm) {
        h <- Ht[Ht$form == fm, , drop = FALSE]
        pass <- switch(ch, gradient = h$gradient_pass, laplace = h$laplace_pass, structure = h$structure_ok)
        jd <- if (ch == "structure") rep(TRUE, nrow(h)) else h$judged
        failed_ids <- h$fit_id[jd & !pass]
        acc <- if (fm == "U0" && ch == "gradient") sum(failed_ids %in% accepted) else 0L
        data.frame(check = ch, form = fm, fits = nrow(h), judged = sum(jd), passed = sum(jd & pass), failed = sum(jd & !pass), failed_accepted = acc, not_judged = sum(!jd),
                   fewer_than_20 = ch != "structure" && sum(jd) < KL2DC$min_judged, stringsAsFactors = FALSE)
      }))
    }))
    kn_l2d_write_tsv(judged, file.path(A$out, "l2d_s6_chk_judged.tsv"))
    print(judged)
    unaccepted <- judged$failed - judged$failed_accepted
    stop_now <- any(unaccepted > 0L)
    ctrl <- any(unaccepted[judged$form == "U0" & judged$check != "structure"] > 0L)
    say("compare: %s", if (ctrl) "A JUDGED U0 CONTROL FAILED A CHECK: the check is at fault (a stop of its own; the main session gets the control's numbers)" else if (stop_now) "A JUDGED FIT FAILED A CHECK: a stop" else sprintf("no judged fit failed (accepted control failures: %d)", sum(judged$failed_accepted)))
    quit(status = if (stop_now) 1L else 0L)
  }
  if (A$mode == "rebuild") {
    # the 150 fits of the rebuild array, in the order of the first array's pairs: for each (data set, arm) of the check set the five variants
    all_ids <- as.vector(t(outer(seq_len(nrow(grid)), kn_l2d_variants(), function(j, v) kn_l2d_fit_id(grid$dataset_id[j], grid$arm[j], v))))
    if (is.null(A$fit_id) && !is.null(A$index)) A$fit_id <- all_ids[as.integer(A$index)]
    if (is.null(A$fit_id) || is.na(A$fit_id)) stop("--fit-id or --index (1 to 150) is required", call. = FALSE)
    kn_l2d_assert_library()
    j <- which(vapply(seq_len(nrow(grid)), function(j) any(A$fit_id == kn_l2d_fit_id(grid$dataset_id[j], grid$arm[j], kn_l2d_variants())), NA))
    if (length(j) != 1L) stop("the fit id is not one of the check set's fits: ", A$fit_id, call. = FALSE)
    g <- grid[j, ]
    r <- kn_l2d_read_rds(kn_l2d_record_file(A$l2d_root, g$rate_id, A$fit_id))
    fit <- r$state$fit
    form <- kn_l2d_get(r, "extra", "l2d", "form"); if (is.null(form)) form <- "U0"
    res <- kn_l2d_rebuild_check(fit, r$extra$l2d, r$map, form)
    res <- cbind(data.frame(fit_id = A$fit_id, dataset_id = g$dataset_id, arm = g$arm, form = kn_l2d_form_key(r), convergence = r$convergence,
                            judged = is.finite(r$convergence) && r$convergence == 0L, node = Sys.info()[["nodename"]], stringsAsFactors = FALSE), res)
    kn_l2d_write_tsv(res, file.path(A$out, "rebuild", paste0(A$fit_id, ".tsv")))
    judged_fail <- res$judged[1L] && !all(res$pass)
    say("rebuild %s: %s", A$fit_id, if (judged_fail) "A JUDGED FIT FAILED" else "done")
    quit(status = 0L)                      # a failure is read by the collect job, not by the exit code
  }
  if (A$mode == "rebuild_collect") {
    fs <- list.files(file.path(A$out, "rebuild"), pattern = "\\.tsv$", full.names = TRUE)
    tab <- do.call(rbind, lapply(fs, function(f) utils::read.delim(f, stringsAsFactors = FALSE, quote = "", comment.char = "")))
    kn_l2d_write_tsv(tab, file.path(A$out, "l2d_s6_chk_rebuild.tsv"))
    per <- stats::aggregate(pass ~ fit_id + form + judged, tab, all)
    say("rebuild: %d fits; judged %d; failed among judged %d", nrow(per), sum(per$judged), sum(per$judged & !per$pass))
    quit(status = if (any(per$judged & !per$pass)) 1L else 0L)
  }
  if (A$mode == "r8") {
    if (is.null(A$s4_root) || is.null(A$node_kinds)) stop("--s4-root and --node-kinds are required", call. = FALSE)
    kinds <- kn_l2d_read_tsv(A$node_kinds)
    fdir <- file.path(A$l2d_root, "fits", "karst"); rates <- list.dirs(fdir, recursive = FALSE, full.names = FALSE)
    rows <- list(); n_seen <- 0L
    for (rt in rates) for (f in sort(list.files(file.path(fdir, rt), pattern = "__L2d-U3\\.rds$", full.names = TRUE))) {
      r3 <- kn_l2d_read_rds(f); l <- r3$extra$l2d
      if (!identical(r3$status, "ok") || !isTRUE(l$one_major_is_r)) next
      n_seen <- n_seen + 1L
      id2 <- sub("__L2d-U3$", "__L2d-U2", sub("\\.rds$", "", basename(f)))
      f2 <- kn_l2d_record_file(A$s4_root, rt, id2)
      if (!file.exists(f2)) { rows[[length(rows) + 1L]] <- data.frame(fit_id = sub("\\.rds$", "", basename(f)), field = "u2_record", identical = FALSE, pass = FALSE, new_kind = NA_character_, old_kind = NA_character_, stringsAsFactors = FALSE); next }
      r2 <- kn_l2d_read_rds(f2)
      rows[[length(rows) + 1L]] <- cbind(data.frame(fit_id = sub("\\.rds$", "", basename(f)), stringsAsFactors = FALSE),
                                          kn_l2d_r8_rows(r3, r2, kinds$kind[match(as.character(r3$node), kinds$node)], kinds$kind[match(as.character(r2$node), kinds$node)]))
    }
    tab <- if (length(rows)) do.call(rbind, rows) else NULL
    if (!is.null(tab)) kn_l2d_write_tsv(tab, file.path(A$out, "l2d_s6_chk_r8.tsv"))
    say("R8: %d data set(s) whose only major is r; %s", n_seen, if (n_seen == 0L) "none: the check did not run on fits (a reservation, not a pass); the synthetic fixture of the unit tests stands" else
          sprintf("%d of %d field comparisons pass", sum(tab$pass), nrow(tab)))
    quit(status = if (!is.null(tab) && !all(tab$pass)) 1L else 0L)
  }
  stop("mode ", A$mode, " is run by kn_l2d_checks_more() (source, modes, times, timing, gate): see the second part of this file", call. = FALSE)
}

# The remaining modes read more of the stored records; kept in a second function so that the first stays short.
kn_l2d_checks_more <- function(argv) {
  A <- kn_l2d_checks_args(argv)
  if (isTRUE(A$supersede) || nzchar(Sys.getenv("KN_SUPERSEDE", ""))) stop("refused: --supersede, --force and KN_SUPERSEDE are not accepted: a stage-6 label is never overwritten", call. = FALSE)
  label <- kn_l2d_label_of_root(A$l2d_root)
  A$select_dir <- if (is.null(A$select_dir)) file.path(A$l2d_root, "tables") else A$select_dir
  A$out <- if (is.null(A$out)) file.path(A$l2d_root, "tables") else A$out
  kn_run2_assert_guard()
  say <- function(...) cat(sprintf(...), "\n", sep = "")
  sel <- kn_l2d_read_tsv(file.path(A$select_dir, "l2d_s3_select.tsv"))
  chk <- sel[sel$stratum == "check", , drop = FALSE]
  grid <- expand.grid(i = seq_len(nrow(chk)), arm = c("oracle", "default"), stringsAsFactors = FALSE)
  grid$dataset_id <- chk$dataset_id[grid$i]; grid$rate_id <- chk$rate_id[grid$i]
  stored_rec <- function(d, arm, rate) kn_l2d_read_rds(kn_l2d_record_file(A$run2_root, rate, kn_l2d_stored_id(d, arm)))

  if (A$mode == "source") {
    study <- Sys.getenv("KN_STUDY")
    recs <- lapply(seq_len(nrow(grid)), function(j) stored_rec(grid$dataset_id[j], grid$arm[j], grid$rate_id[j]))
    get1 <- function(f) vapply(recs, function(r) { v <- f(r); if (is.null(v) || !length(v)) NA_character_ else as.character(v[[1L]]) }, "")
    stored <- data.frame(dataset_id = grid$dataset_id, arm = grid$arm, library_hash = get1(function(r) r$library_hash), code_hash = get1(function(r) r$code_hash),
                         runner_hash = get1(function(r) r$runner_hash), method_hash = get1(function(r) r$method_hash), node = get1(function(r) r$node),
                         seed = get1(function(r) r$seed), seed_key = get1(function(r) r$seed_key), convergence = get1(function(r) r$convergence),
                         build_commit = get1(function(r) r$extra$build$remote_sha), as_alfak_seed = get1(function(r) r$extra$as_alfak_seed),
                         rng_kind = get1(function(r) paste(r$extra$rng$kind, collapse = "/")), stringsAsFactors = FALSE)
    items <- list(); add <- function(item, name, pass, detail) items[[length(items) + 1L]] <<- data.frame(item = item, name = name, pass = pass, detail = detail, stringsAsFactors = FALSE)
    # today's hashes, by the runner's own functions
    plug_e2 <- kn_run2_plugin("fit", "karst")
    today_files <- list(runner = kn_run2_runner_files(study), method = c(kn_run2_abs("R/kn_e2_plugins.R", study), kn_run2_abs(plug_e2$code_files, study)))
    hash_rows <- do.call(rbind, lapply(names(today_files), function(k) data.frame(hash = k, file = kn_l2d_rel(today_files[[k]], study),
                                                                                     sha256 = vapply(today_files[[k]], kn_l2d_sha256, ""), stringsAsFactors = FALSE)))
    lib2 <- file.path(A$stage2_lib, "karst")
    lib_today <- kn_l2d_library_hash(lib2)
    runner_today <- kn_run2_sha_text(vapply(today_files$runner, kn_l2d_sha256, ""))
    method_today <- kn_run2_sha_text(vapply(unique(today_files$method), kn_l2d_sha256, ""))
    code_today <- kn_run2_sha_text(c(runner_today, method_today, lib_today))
    add(1L, "one library_hash, equal to today's", length(unique(stored$library_hash)) == 1L && identical(unique(stored$library_hash), lib_today),
        sprintf("stored %s; today %s", paste(unique(stored$library_hash), collapse = ","), lib_today))
    d_now <- read.dcf(file.path(lib2, "DESCRIPTION")); d_base <- read.dcf(file.path(A$base_export, "DESCRIPTION"))
    desc_tab <- kn_l2d_description_compare(d_base, d_now)
    same_desc <- !any(desc_tab$status %in% c("differs", "missing"))
    kn_l2d_write_tsv(desc_tab, file.path(A$out, "l2d_s6_chk_source_description.tsv"))
    commit_ok <- all(is.na(stored$build_commit) | startsWith(stored$build_commit, "db9893c"))
    add(2L, "the stage-2 library is a build of db9893c1", same_desc && commit_ok, sprintf("DESCRIPTION: %d fields of the db9893c1 file equal after white space is normalised, %d differ, %d missing; %d fields added by the installation (l2d_s6_chk_source_description.tsv); build commit named in %d records",
                                                                                                    sum(desc_tab$status == "equal"), sum(desc_tab$status == "differs"), sum(desc_tab$status == "missing"), sum(desc_tab$status == "added"), sum(!is.na(stored$build_commit))))
    add(3L, "method_hash equals today's", all(stored$method_hash == method_today), sprintf("today %s", method_today))
    add(4L, "runner_hash and code_hash equal today's", all(stored$runner_hash == runner_today) && all(stored$code_hash == code_today), sprintf("runner today %s; code today %s", runner_today, code_today))
    key0 <- kn_l2d_key0(grid$dataset_id)
    add(5L, "seed_key is key0 and seed is seed0", all(stored$seed_key == key0) && all(as.integer(stored$seed) == kn_run2_seed(key0)), sprintf("%d of %d", sum(stored$seed_key == key0 & as.integer(stored$seed) == kn_run2_seed(key0)), nrow(stored)))
    add(6L, "convergence is 0 for all", all(stored$convergence == "0"), sprintf("%d of %d", sum(stored$convergence == "0"), nrow(stored)))
    kinds <- if (!is.null(A$node_kinds)) kn_l2d_read_tsv(A$node_kinds) else NULL
    stored$node_kind <- if (is.null(kinds)) NA_character_ else kinds$kind[match(stored$node, kinds$node)]
    add(7L, "node kinds of the stored fits known", !is.null(kinds) && !anyNA(stored$node_kind), if (is.null(kinds)) "no --node-kinds file: the kinds are not mapped yet" else sprintf("%d kinds", length(unique(stored$node_kind))))
    so2 <- kn_l2d_sha256(file.path(lib2, "libs", "karst.so")); so1 <- kn_l2d_sha256(file.path(A$study_lib, "karst", "libs", "karst.so"))
    add(8L, "karst.so of lib_l2d_form3 equals stage 2's (no change in C++; a difference is a stop before submission)", identical(so1, so2), sprintf("stage 2 %s; study %s", so2, so1))   # L2D-S6 change: a stop
    tab <- do.call(rbind, items)
    kn_l2d_write_tsv(tab, file.path(A$out, "l2d_s6_chk_source.tsv"))
    kn_l2d_write_tsv(hash_rows, file.path(A$out, "l2d_s6_chk_source_files.tsv"))
    kn_l2d_write_tsv(stored, file.path(A$out, "l2d_s6_chk_source_records.tsv"))
    print(tab[, c("item", "name", "pass")])
    quit(status = if (all(tab$pass[tab$item %in% 1:8])) 0L else 1L)
  }
  if (A$mode == "modes") {
    rows <- list(); preds <- list()
    for (j in seq_len(nrow(grid))) {
      g <- grid[j, ]; if (g$arm != "oracle") next
      for (fm in KL2DC$new_forms) for (k in 0:4) {
        variant <- if (k == 0L) paste0("L2d-", fm) else sprintf("L2d-%s-m%d", fm, k)
        f <- kn_l2d_record_file(A$l2d_root, g$rate_id, kn_l2d_fit_id(g$dataset_id, "oracle", variant))
        refused <- k == 4L && kn_l2d_mode_refused_start(g$dataset_id, fm, "s6")   # L2D-S6 fix1 (S4)
        r <- if (file.exists(f)) kn_l2d_read_rds(f) else NULL
        preds[[paste(g$dataset_id, fm, k)]] <- if (is.null(r) || is.null(r$prediction)) NULL else stats::setNames(as.numeric(r$prediction$fitness), as.character(r$prediction$karyotype))
        J <- if (is.null(r) || !identical(r$status, "ok")) NA_real_ else as.numeric(kn_l2d_get(r, "extra", "l2d", "objective"))
        if (length(J) != 1L || !is.finite(J)) J <- NA_real_
        fl <- if (substr(fm, 1L, 2L) == "U4" && !is.null(r) && identical(r$status, "ok"))
          kn_l2d_u4_flag(fm, as.numeric(kn_l2d_get(r, "extra", "l2d", "scale_dosage")), as.numeric(kn_l2d_get(r, "extra", "l2d", "scale_step"))) else NULL
        rows[[length(rows) + 1L]] <- data.frame(dataset_id = g$dataset_id, form = fm, k = k, variant = variant, J = J, status = if (!is.null(r) && refused) "refused_start_with_record" else if (refused) "refused_start" else if (is.null(r)) "absent" else r$status, refused_start = refused,   # L2D-S6 fix1 (S4)
                                                convergence = if (is.null(r)) NA_integer_ else r$convergence,
                                                structure_ok = if (is.null(r) || !identical(r$status, "ok")) NA else isTRUE(kn_l2d_get(r, "extra", "l2d", "structure_ok")),
                                                total = if (is.null(fl)) NA_real_ else fl$total, share = if (is.null(fl)) NA_real_ else fl$share,
                                                flag = if (is.null(fl)) NA_character_ else fl$flag, kind = if (is.null(fl)) NA_character_ else fl$kind,
                                                branch = if (is.null(fl)) NA_character_ else fl$branch, stringsAsFactors = FALSE)
      }
    }
    tab <- do.call(rbind, rows)
    # L2D-S6 fix1 (begin; S4): the refused m4 starts of U4 are listed (side table), counted per form and printed; a refused start has no record and counts as no start
    rt <- kn_l2d_modes_refused_table(unique(tab$dataset_id), "s6")
    kn_l2d_write_tsv(rt, file.path(A$out, "l2d_s6_chk_modes_refused.tsv"))
    rc <- kn_l2d_modes_refused_counts(rt); for (i in seq_len(nrow(rc))) say("refused m4 starts of %s: %d of %d data sets (counted as no start; not redrawn)", rc$form[i], rc$n_refused[i], rc$n_datasets[i])
    if (any(tab$status == "refused_start_with_record")) say("STOP: %d refused start(s) have a record: the table of tasks was not the one of this note", sum(tab$status == "refused_start_with_record"))
    # L2D-S6 fix1 (end)
    # the structure check stops on every new fit (Tao's ruling): a mode fit (or a standard fit of this table) whose status is ok and whose structure_ok is not TRUE is a stop
    bad_struct <- which(tab$structure_ok %in% FALSE)
    if (length(bad_struct)) say("STOP: %d fit(s) failed the structure check: %s", length(bad_struct), paste(utils::head(paste(tab$dataset_id, tab$variant)[bad_struct], 6L), collapse = "; "))
    # rule M, item 1: saddle_stay of a data set = its standard-start U4a fit has T-hat above T2a and pi-hat within 0.05 of 1/2
    s0 <- tab[tab$form == "U4a" & tab$k == 0L, , drop = FALSE]
    standard <- data.frame(dataset_id = s0$dataset_id, saddle_stay = s0$total > KL2DC$flags$T2a & abs(s0$share - 0.5) <= KL2DC$flags$delta, stringsAsFactors = FALSE)
    rd <- kn_l2d_modes_reading(tab, standard)
    tab$J_standard <- rd$per$J_standard[match(paste(tab$dataset_id, tab$form), paste(rd$per$dataset_id, rd$per$form))]
    tab$lower <- tab$k > 0L & is.finite(tab$J) & is.finite(tab$J_standard) & (tab$J_standard - tab$J > KL2DC$lower_gap)
    tab$saddle_stay <- rd$per$saddle_stay[match(paste(tab$dataset_id, tab$form), paste(rd$per$dataset_id, rd$per$form))]
    # beside, not gating: for each lower start, the largest absolute difference of prediction$fitness over the nodes against the standard start
    tab$max_dfitness <- vapply(seq_len(nrow(tab)), function(i) {
      if (!tab$lower[i]) return(NA_real_)
      a <- preds[[paste(tab$dataset_id[i], tab$form[i], tab$k[i])]]; b <- preds[[paste(tab$dataset_id[i], tab$form[i], 0L)]]
      if (is.null(a) || is.null(b)) return(NA_real_)
      d <- abs(a - b[names(a)]); if (any(is.finite(d))) max(d[is.finite(d)]) else NA_real_
    }, 0)
    kn_l2d_write_tsv(tab, file.path(A$out, "l2d_s6_chk_modes.tsv"))
    kn_l2d_write_tsv(cbind(rd$counts, stop = rd$stop, saddle_stop = rd$saddle_stop, cannot_be_read = rd$cannot_be_read, message = rd$message), file.path(A$out, "l2d_s6_chk_modes_counts.tsv"))
    print(rd$counts); say("modes: %s", rd$message)
    quit(status = if (rd$stop || rd$saddle_stop || rd$cannot_be_read || length(bad_struct) || any(tab$status == "refused_start_with_record")) 1L else 0L)   # L2D-S6 fix1 (S4)
  }
  if (A$mode == "times") {                                                     # the stored cost of every pilot row; the first array's estimate
    arms_of <- function(a) strsplit(a, ",", fixed = TRUE)[[1L]]
    rows <- do.call(rbind, lapply(seq_len(nrow(sel)), function(i) data.frame(dataset_id = sel$dataset_id[i], rate_id = sel$rate_id[i], stratum = sel$stratum[i],
                                                                              arm = arms_of(sel$arms[i]), stringsAsFactors = FALSE)))
    key <- unique(rows[, c("dataset_id", "rate_id", "arm")])
    one <- lapply(seq_len(nrow(key)), function(i) {
      f <- kn_l2d_record_file(A$run2_root, key$rate_id[i], kn_l2d_stored_id(key$dataset_id[i], key$arm[i]))
      if (!(file.exists(f) && file.exists(paste0(f, ".run.tsv")))) return(data.frame(stored_seconds = NA_real_, stored_peak_memory = NA_real_, stored_tier = NA_character_, stored_node = NA_character_, stored_convergence = NA_integer_))
      r <- kn_l2d_read_rds(f)
      data.frame(stored_seconds = as.numeric(r$seconds), stored_peak_memory = as.numeric(r$peak_memory), stored_tier = as.character(r$memory_tier),
                 stored_node = as.character(r$node), stored_convergence = as.integer(r$convergence))
    })
    tab <- cbind(key, do.call(rbind, one), stringsAsFactors = FALSE)
    tab$strata <- vapply(seq_len(nrow(tab)), function(i) paste(sort(unique(rows$stratum[rows$dataset_id == tab$dataset_id[i] & rows$arm == tab$arm[i]])), collapse = ";"), "")
    cores <- NA_integer_
    if (!is.null(A$first_array) && file.exists(A$first_array)) {      # --first-array: the stored array's submit script (code), for its cores per task
      ln <- readLines(A$first_array, warn = FALSE); m <- regmatches(ln, regexpr("--cpus-per-task=[0-9]+", ln)); if (length(m)) cores <- as.integer(sub(".*=", "", m[[1L]]))
    }
    tab$stored_cores_per_task <- cores
    kn_l2d_write_tsv(tab, file.path(A$out, "l2d_s6_stored_times.tsv"))
    ck <- tab[paste(tab$dataset_id, tab$arm) %in% paste(rep(chk$dataset_id, 2L), rep(c("oracle", "default"), each = nrow(chk))), , drop = FALSE]
    est <- data.frame(dataset_id = ck$dataset_id, arm = ck$arm, stored_tier = ck$stored_tier, est_seconds_first_array = 5 * ck$stored_seconds, stringsAsFactors = FALSE)   # L2D-S6 change: x 5 (r3 5.3)
    kn_l2d_write_tsv(est, file.path(A$out, "l2d_s6_estimate_first_array.tsv"))
    say("stored times: %d rows, %d without a record; cores per task of the stored array: %s", nrow(tab), sum(is.na(tab$stored_seconds)), if (is.na(cores)) "not read" else cores)
    # each (data set, arm) of the check set has five fits in the first array (L2d-U0, -U2, -U3, -U4a, -U4b), each estimated at 5 x the stored seconds (the rebuild array: factor 1)
    say("rebuild array (%d tasks, factor 1, stored tiers): CPU hours %.1f, longest task %.0f s", 5L * nrow(ck), sum(ck$stored_seconds, na.rm = TRUE) * 5 / 3600, max(c(0, ck$stored_seconds), na.rm = TRUE))
    say("first array (30 identity + 30 control + 90 new fits = %d tasks, factor 5, stored tiers): longest task %.0f s, CPU hours %.1f; (data set, arm) pairs by stored tier: %s",
        5L * nrow(ck), max(c(0, 5 * ck$stored_seconds), na.rm = TRUE), 5 * sum(5 * ck$stored_seconds, na.rm = TRUE) / 3600,
        paste(names(table(ck$stored_tier)), as.vector(table(ck$stored_tier)), sep = ":", collapse = ", "))
    quit(status = 0L)
  }
  if (A$mode == "timing") {                                                    # T_fit of the first array against the stored seconds; the estimates of the mode check and of the pilot
    st <- kn_l2d_read_tsv(file.path(A$out, "l2d_s6_stored_times.tsv"))
    rows <- list()
    for (j in seq_len(nrow(grid))) for (v in kn_l2d_variants()) {
      g <- grid[j, ]; fid <- kn_l2d_fit_id(g$dataset_id, g$arm, v); f <- kn_l2d_record_file(A$l2d_root, g$rate_id, fid)
      if (!file.exists(f)) next
      r <- kn_l2d_read_rds(f); l2d <- r$extra$l2d
      t_post <- as.numeric(l2d$seconds_post); t_chk <- as.numeric(l2d$seconds_checks)
      s0 <- as.numeric(st$stored_seconds[st$dataset_id == g$dataset_id & st$arm == g$arm][1L])
      rows[[length(rows) + 1L]] <- data.frame(fit_id = fid, form = kn_l2d_form_key(r), dataset_id = g$dataset_id, arm = g$arm, seconds = r$seconds,
                                              seconds_post = t_post, seconds_checks = t_chk, t_fit = r$seconds - t_post - t_chk, stored_seconds = s0,
                                              ratio = (r$seconds - t_post - t_chk) / s0, peak_memory = r$peak_memory, memory_tier = r$memory_tier,
                                              node = r$node, record_bytes = file.info(f)$size, stringsAsFactors = FALSE)
    }
    tab <- do.call(rbind, rows)
    kn_l2d_write_tsv(tab, file.path(A$out, "l2d_s6_timing.tsv"))
    med <- tapply(tab$ratio, tab$form, stats::median)
    say("median T_fit / stored seconds: %s", paste(names(med), signif(med, 4), sep = " ", collapse = "; "))
    # the estimates of the mode check (180 fits) and of the pilot (the other 546 rows x 3 forms = 1,638 fits): stored seconds x the form's measured ratio + the median seconds_post; x 1.5 for a mode fit (C9)
    post_med <- stats::median(tab$seconds_post, na.rm = TRUE)
    chk_pairs <- paste(rep(chk$dataset_id, 2L), rep(c("oracle", "default"), each = nrow(chk)))
    est <- do.call(rbind, lapply(seq_len(nrow(st)), function(i) {
      s0 <- as.numeric(st$stored_seconds[i]); arms <- st$arm[i]
      in_chk <- paste(st$dataset_id[i], st$arm[i]) %in% chk_pairs
      pil <- if (!in_chk) data.frame(dataset_id = st$dataset_id[i], arm = arms, kind = "pilot", form = KL2DC$new_forms, stringsAsFactors = FALSE) else NULL
      mod <- if (st$arm[i] == "oracle" && in_chk) data.frame(dataset_id = st$dataset_id[i], arm = arms, kind = "modes", form = rep(KL2DC$new_forms, each = 4L), stringsAsFactors = FALSE) else NULL
      x <- rbind(pil, mod); if (is.null(x)) return(NULL)
      r <- med[x$form]; r[is.na(r)] <- stats::median(tab$ratio, na.rm = TRUE)
      x$stored_tier <- st$stored_tier[i]; x$est_seconds <- (s0 * as.numeric(r) + post_med) * ifelse(x$kind == "modes", 1.5, 1)
      x
    }))
    kn_l2d_write_tsv(est, file.path(A$out, "l2d_s6_estimates.tsv"))
    for (kd in c("modes", "pilot")) { e <- est[est$kind == kd, ]; say("estimate %s: %d fits, CPU hours %.1f, longest %.0f s; by stored tier: %s", kd, nrow(e), sum(e$est_seconds, na.rm = TRUE) / 3600, max(c(0, e$est_seconds), na.rm = TRUE),
                                                                    paste(names(table(e$stored_tier)), as.vector(table(e$stored_tier)), sep = ":", collapse = ", ")) }
    say("record size: median %.1f MB, largest %.1f MB", stats::median(tab$record_bytes) / 1e6, max(tab$record_bytes) / 1e6)
    quit(status = 0L)
  }
  if (A$mode == "gate") {                                                      # the gate file of step 6.9 (written only with --gate-file): every planned check result must be there
    need <- c("l2d_s6_chk_source.tsv", "l2d_s6_chk_identity.tsv", "l2d_s6_chk_identity_nodes.tsv", "l2d_s6_chk_control.tsv", "l2d_s6_chk_judged.tsv", "l2d_s6_chk_gradient.tsv", "l2d_s6_chk_laplace.tsv",
              "l2d_s6_chk_structure.tsv", "l2d_s6_chk_rebuild.tsv", "l2d_s6_chk_modes.tsv", "l2d_s6_chk_modes_counts.tsv")
    miss <- need[!file.exists(file.path(A$out, need))]
    if (length(miss)) { say("gate: not PASS, missing: %s", paste(miss, collapse = ", ")); quit(status = 1L) }
    n_chk <- length(unique(chk$dataset_id)); n_pairs <- 2L * n_chk; n_forms <- length(KL2DC$forms)
    rd <- function(f) kn_l2d_read_tsv(file.path(A$out, f))
    src <- rd("l2d_s6_chk_source.tsv"); idt <- rd("l2d_s6_chk_identity.tsv"); idn <- rd("l2d_s6_chk_identity_nodes.tsv"); ctl <- rd("l2d_s6_chk_control.tsv"); jd <- rd("l2d_s6_chk_judged.tsv")
    gr <- rd("l2d_s6_chk_gradient.tsv"); lp <- rd("l2d_s6_chk_laplace.tsv"); st <- rd("l2d_s6_chk_structure.tsv"); rb <- rd("l2d_s6_chk_rebuild.tsv"); md <- rd("l2d_s6_chk_modes.tsv"); mc <- rd("l2d_s6_chk_modes_counts.tsv")
    # counts: every planned check fit has its row
    cnt <- list(source_items = length(unique(src$item[src$item %in% as.character(1:8)])) == 8L, identity_fits = length(unique(idt$fit_id)) == n_pairs && length(unique(idn$fit_id)) == n_pairs,
                control_fits = length(unique(ctl$fit_id)) == n_pairs,
                compare_fits = all(as.integer(jd$fits) == n_pairs) && nrow(jd) == 3L * n_forms, gradient_fits = length(unique(gr$fit_id)) == n_forms * n_pairs, laplace_fits = length(unique(lp$fit_id)) == n_forms * n_pairs,
                structure_fits = length(unique(st$fit_id)) == n_forms * n_pairs, rebuild_fits = length(unique(rb$fit_id)) == n_forms * n_pairs,
                modes_rows = nrow(md) == n_chk * length(KL2DC$new_forms) * 5L && sum(md$status == "absent") == 0L && sum(md$status == "refused_start_with_record") == 0L)   # L2D-S6 fix1 (S4)
    ok_src <- all(src$pass[src$item %in% as.character(1:8)] == "TRUE")
    ok_idt <- all(idt$identical == "TRUE") && all(idn$kind_equal == "TRUE") && all(idn$cores_ok == "TRUE")
    ok_ctl <- all(ctl$pass == "TRUE")
    ok_jd <- all(as.integer(jd$failed) - as.integer(jd$failed_accepted) == 0L)
    per <- stats::aggregate(pass ~ fit_id + judged, rb, function(x) all(x == "TRUE" | x == TRUE))
    ok_rb <- !any(as.logical(per$judged) & !per$pass)
    ok_md <- !any(mc$stop == "TRUE") && !any(mc$saddle_stop == "TRUE") && !any(mc$cannot_be_read == "TRUE") && !any(md$structure_ok == "FALSE")
    all_ok <- ok_src && ok_idt && ok_ctl && ok_jd && ok_rb && ok_md && all(unlist(cnt))
    say("gate: source %s, identity (fields, node kind, cores) %s, U2 control %s, gradient/Laplace/structure %s, rebuild %s, modes (J, rule M and structure) %s; planned results present: %s -> %s", ok_src, ok_idt, ok_ctl, ok_jd, ok_rb, ok_md,
        paste(names(cnt), unlist(cnt), sep = "=", collapse = " "), if (all_ok) "PASS" else "not PASS")
    if (!all(unlist(cnt))) say("gate: missing results against the plan (%d check data sets: %d identity fits, %d compare fits, %d modes rows): %s", n_chk, n_pairs, n_forms * n_pairs, n_chk * 15L, paste(names(cnt)[!unlist(cnt)], collapse = ", "))
    if (all_ok && !is.null(A$gate_file)) {
      bs <- kn_l2d_build_sha256(file.path(A$study_lib, "karst"))
      writeLines(c("PASS", paste0("build_sha256=", bs), paste0("label=", label), format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z")), A$gate_file)
      say("gate file written: %s (build_sha256 %s, label %s)", kn_l2d_rel(A$gate_file), bs, label)
    }
    quit(status = if (all_ok) 0L else 1L)
  }
  stop("mode ", A$mode, " is not implemented in this job", call. = FALSE)
}

# Run only when this file is the script of the Rscript call (the tests source it for its functions).
local({
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  if (!is.na(this) && identical(basename(this), "kn_l2d_s6_checks_Ver2.R")) {   # L2D-S6 fix1
    Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
    source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) the strict guard first
    suppressPackageStartupMessages(library(digest))                                   # (2) packages and sources
    source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_split_guard.R"))
    source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_run2_lib.R"))
    argv <- commandArgs(trailingOnly = TRUE)
    mode <- if (length(argv)) argv[[1L]] else ""
    if (mode %in% c("source", "modes", "times", "timing", "gate")) source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_e2_plugins.R"))
    if (mode %in% c("rebuild", "rebuild_collect", "identity", "control", "compare", "r8", "modes", "source", "times", "timing", "gate")) {
      if (mode == "rebuild") suppressPackageStartupMessages(loadNamespace("karst"))
      kn_split_guard_start()                                                           # (3) LAST setup step
      if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)
      if (mode %in% c("rebuild", "rebuild_collect", "identity", "control", "compare", "r8")) kn_l2d_checks_main(argv) else kn_l2d_checks_more(argv)
    } else stop("unknown mode ", mode, call. = FALSE)
  }
})
# L2D-S6 change (end)
