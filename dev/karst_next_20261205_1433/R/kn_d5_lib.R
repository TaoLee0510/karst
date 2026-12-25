# kn_d5_lib.R -- the L2 forms of stage 3 for the stage-2 runner: names, variants, the identity of lib_d5_l2 and its gate,
# the frozen calibration, the L2 part of a record (step D6 of karst_next, PLAN_Ver6 11.4 steps 2.3 and 2.3b;
# specification design/D5_L2.md, revision 1, sha256 e8727031...).
#
# Pure helpers for the L2 fit plug-in (R/kn_d5_fit.R) and the modes runner (R/kn_d5_modes.R). The only files read here are
# code and build records inside the study folder: patches/ORDER_D5.tsv and patches/ORDER.tsv, the patch files (hashed), the
# gate file of the L2 identity check (log/gate_d5_identity.txt), the frozen calibration (design/D5_L2_calibration.tsv, no
# `split` column), the code files the gate names (hashed), and the installed karst library of the session (hashed; its
# DESCRIPTION through utils::packageDescription). No data set, population or fit.
#
# Needs, loaded before this file (R/kn_d5_plugins.R sources R/kn_d2_plugins.R first): R/kn_run2_lib.R (KR2, kn_run2_sha_text),
# R/kn_e2_lib.R (kn_e2_defect), R/kn_d2_lib.R (kn_d2_file_sha256, kn_d2_build_sha256, kn_d2_gate_read, kn_d2_gate_entry).
#
# The library (design/D5_L2.md 6): lib_d5_l2 = the export of karst db9893c + patches/ORDER_D5.tsv (the 8 rows of
# patches/ORDER.tsv, unchanged, then d5/09_d5_common.patch, d5/10_d5_L2T.patch, d5/11_d5_L2S.patch). One library serves every
# L2 variant, the crossings with B7b and O-L2 included. Its DESCRIPTION carries KnD5Build "l2" and KnD5OrderSha256
# (build/d5/d5_build_common.sh). The stage-2 plug-ins refuse it (it has no KnD2Build), and this plug-in refuses every other
# library.

KD5 <- list(
  version = "D6 Ver1",
  # the record specification an L2 record follows (extra$record_spec; the runner's own top-level stamp comes from KR2)
  record_spec = "design/RECORD_SPEC.md Ver1 + sections 10-14 (2026-12-13)",
  note = "design/D5_L2.md",
  build = "l2",                                       # the KnD5Build field of the library the plug-in needs
  order = "patches/ORDER_D5.tsv",
  order_d2 = "patches/ORDER.tsv",
  # the patch file of each part a record names (patch_sha256): the common part, the two forms, the two crossings
  patch_of = c(L2 = "d5/09_d5_common.patch", `L2-T` = "d5/10_d5_L2T.patch", `L2-S` = "d5/11_d5_L2S.patch",
               B7b = "copied/03_B7_initial_prior_override.patch", `O-L2` = "copied/driver_known.patch"),
  # the arguments of fit_sparse_joint() the plug-in sets (the L2 options and the two oracle options of the crossings)
  arguments = c("chromosome_prior", "chromosome_df", "chromosome_screen", "driver_chromosomes", "initial_prior_override"),
  # the gate of the L2 identity check (hpc/d5_identity.sh, build/d5/identity_local.sh) and the code files whose sha256 it
  # names: no L2 task runs unless the gate reads PASS for the loaded build and these files as they are now
  gate = "log/gate_d5_identity.txt",
  gate_files = c("R/kn_d5_lib.R", "R/kn_d5_fit.R", "R/kn_d5_plugins.R", "R/kn_d5_identity.R", "R/kn_d5_modes.R",
                 "R/copied/multimode/mm_engine.R"),
  build_files = c("DESCRIPTION", "R/karst.rdb", "R/karst.rdx", "libs/karst.so"),
  # L2-T (note 4.4): the grid of nu, and a release: a t pair with r > 5 at the mode
  nu_grid = c(5, 7, 10),
  release_r = 5,
  # L2-S (note 5.1, 5.3, 7.1, 10.3): the floor of tau (2 log(22 / 0.02)), the pilot's threshold, the number of stages
  tau_floor = 14.006,
  pilot_threshold = 14.1,
  max = 3L,
  cal_max = 1L,
  kappa_rank = 1e-4,
  kappa_test = 0.5,
  # the frozen calibration (note 7.4): written by R/kn_d5_calibration.R freeze; read by every later candidate record
  calibration_file = "design/D5_L2_calibration.tsv",
  # purposes of the task rows (R/kn_d5_make_tables.R) and the variants each allows
  purposes = c("CAL-S", "CAL-T", "pilot", "D8-null", "D8-gain", "D8-crossed", "D8-modes"),
  # modes tasks (note 8.2): own variant names, so that their ids never meet a fit of the same data set and form
  modes_prefix = "MM-",
  wide_scale = 0.5,
  n_wide_j = 4L
)

# ---- variants -------------------------------------------------------------------------------------------------------

# Every variant the plug-in runs (note 10.1 and 11; "+" is "_" in ids):
#   L2-S-cal                 the calibration pass of L2-S: chromosome_screen = list(threshold = Inf, max = 1)
#   L2-S-pilot               the pilot-only tasks: chromosome_screen = list(threshold = 14.1, max = 3)
#   L2-S                     the frozen tau: chromosome_screen = list(threshold = tau, max = 3)
#   L2-T-nu5, -nu7, -nu10    chromosome_prior = "student", chromosome_df = nu
#   <form>+B7b, <form>+O-L2  the crossings of L2-S and of each L2-T-nu<nu> (D8 uses the frozen nu only)
#   MM-default, MM-<form>    the modes tasks of note 8.2 (the fit, then the engine; no map)
kn_d5_forms <- function() c("L2-S", paste0("L2-T-nu", KD5$nu_grid))
kn_d5_variants <- function() {
  f <- kn_d5_forms()
  c("L2-S-cal", "L2-S-pilot", f, paste0(f, "+B7b"), paste0(f, "+O-L2"), paste0(KD5$modes_prefix, c("default", f)))
}

# The parts of a variant name. An unknown name is an error.
kn_d5_parse <- function(variant) {
  stopifnot(is.character(variant), length(variant) == 1L)
  if (!(variant %in% kn_d5_variants())) stop("not an L2 variant: ", variant, call. = FALSE)
  modes <- startsWith(variant, KD5$modes_prefix)
  core <- sub(paste0("^", KD5$modes_prefix), "", variant)
  cross <- c(B7b = grepl("[+]B7b$", core), `O-L2` = grepl("[+]O-L2$", core))
  core <- sub("[+](B7b|O-L2)$", "", core)
  form <- if (core == "default") "default" else if (startsWith(core, "L2-T")) "T" else "S"
  list(variant = variant, modes = modes, core = core, form = form, cross = cross,
       nu = if (form == "T") as.numeric(sub("^L2-T-nu", "", core)) else NA_real_,
       screen = if (form == "S") switch(core, `L2-S-cal` = "cal", `L2-S-pilot` = "pilot", `L2-S` = "frozen") else NA_character_)
}

# Which purposes a variant may have (the task tables give each row its purpose; a mismatch is a defect of the table):
# the calibration passes and the pilot run without the frozen calibration, every other L2 row needs it.
kn_d5_check_purpose <- function(v, purpose) {
  ok <- if (v$modes) purpose == "D8-modes" else if (identical(v$screen, "cal")) purpose == "CAL-S" else
    if (identical(v$screen, "pilot")) purpose == "pilot" else if (purpose == "CAL-T") v$form == "T" && !any(v$cross) else
      purpose %in% c("D8-null", "D8-gain", "D8-crossed")
  if (!isTRUE(ok)) kn_e2_defect(sprintf("the variant %s does not belong to a task row of purpose %s", v$variant, purpose))
  invisible(TRUE)
}
# TRUE when a row of this variant and purpose needs the frozen calibration (note 7.4, 11: calibration_sha256 is NA in the
# calibration passes, in the pilot-only records and for the default fits of the modes check).
kn_d5_needs_calibration <- function(v, purpose) {
  !(v$form == "default" || identical(v$screen, "cal") || identical(v$screen, "pilot") || purpose == "CAL-T")
}

# ---- the library and the gate --------------------------------------------------------------------------------------

# The patch stack of lib_d5_l2 as patches/ORDER_D5.tsv lists it, every patch file hashed and compared with its row, rows
# 1 to 8 compared with patches/ORDER.tsv. Returns the rows with `ok` and the sha256 of the two order files as attributes.
kn_d5_order <- function(study) {
  f <- file.path(study, KD5$order); f2 <- file.path(study, KD5$order_d2)
  if (!file.exists(f) || !file.exists(f2)) stop("no patch order file: ", KD5$order, " or ", KD5$order_d2, call. = FALSE)
  lines <- readLines(f, warn = FALSE); lines2 <- readLines(f2, warn = FALSE)
  if (length(lines) != length(lines2) + 3L || !identical(lines[seq_along(lines2)], lines2))
    stop(KD5$order, " must be the lines of ", KD5$order_d2, " and three more", call. = FALSE)
  parts <- strsplit(lines, "\t", fixed = TRUE)
  head <- parts[[1L]]
  if (!identical(head[1:4], c("order", "file", "strip", "sha256"))) stop(KD5$order, " has other columns than expected", call. = FALSE)
  x <- as.data.frame(do.call(rbind, lapply(parts[-1L], function(p) p[1:4])), stringsAsFactors = FALSE)
  names(x) <- head[1:4]
  x$have <- vapply(file.path(study, "patches", x$file), function(p) if (file.exists(p)) kn_d2_file_sha256(p) else NA_character_, "")
  x$ok <- !is.na(x$have) & x$have == x$sha256
  attr(x, "order_sha256") <- kn_d2_file_sha256(f)
  attr(x, "order_d2_sha256") <- kn_d2_file_sha256(f2)
  x
}

# The fields build/d5/d5_build_common.sh adds to the DESCRIPTION of lib_d5_l2 (NA where the library has none).
kn_d5_build_fields <- function() {
  d <- tryCatch(utils::packageDescription("karst"), error = function(e) NULL)
  get <- function(k) if (is.null(d) || is.null(d[[k]])) NA_character_ else as.character(d[[k]])
  list(version = get("Version"), build = get("KnD5Build"), export_tree_sha256 = get("KnD5ExportTreeSha256"),
       order_sha256 = get("KnD5OrderSha256"), d2_order_sha256 = get("KnD5D2OrderSha256"),
       source_tree_sha256 = get("KnD5SourceTreeSha256"), built = get("Built"))
}

# The gate against the loaded library and the code (note 6; as O-L1b's gate, R/kn_d2b_fit.R). Stops unless line 1 reads
# PASS, `l2_build_sha256` is `build_sha256` (the library of this session) and every `<file>_sha256` line names the sha256 of
# that file of KD5$gate_files now. Entries are read by their exact names (kn_d2_gate_entry). Returns the gate's entries and
# its sha256.
kn_d5_gate_check <- function(file, build_sha256, study) {
  g <- kn_d2_gate_read(file)
  hex <- function(x) is.character(x) && length(x) == 1L && grepl("^[0-9a-f]{64}$", x)
  verdict <- kn_d2_gate_entry(g, "verdict")
  if (!identical(verdict, "PASS")) stop("the L2 identity check did not pass (", KD5$gate, " reads ", paste0(verdict, ""), ")", call. = FALSE)
  l2 <- kn_d2_gate_entry(g, "l2_build_sha256")
  if (!hex(l2) || !identical(l2, build_sha256))
    stop("the L2 identity check passed for another build (", KD5$gate, ": ", substr(paste0(l2, ""), 1L, 12L), "...) than the library of this session (",
         substr(build_sha256, 1L, 12L), "...)", call. = FALSE)
  for (f in KD5$gate_files) {
    key <- paste0(sub("[.]R$", "", basename(f)), "_sha256")
    want <- kn_d2_gate_entry(g, key)
    have <- kn_d2_file_sha256(file.path(study, f))
    if (!identical(want, have)) stop("the L2 identity check names another version of ", f, " than the one here", call. = FALSE)
  }
  c(g, list(gate_sha256 = kn_d2_file_sha256(file)))
}

# Identity of the session's karst library, of the patch files and of the gate, checked once per process:
#   * the library is lib_d5_l2 (KnD5Build "l2"), made from the patch stack that patches/ORDER_D5.tsv lists now
#     (KnD5OrderSha256), every patch file has the sha256 of its row, rows 1 to 8 are patches/ORDER.tsv;
#   * fit_sparse_joint() has every argument the plug-in sets;
#   * the gate reads PASS for exactly this library and the current code files (kn_d5_gate_check), unless this process is
#     the identity job or a test of it (KN_D5_IDENTITY_JOB=1; set only by hpc/d5_identity.sh, build/d5/identity_local.sh
#     and R/tests/test_kn_d5.R).
# A failure is a defect of the environment: the task fails, and so does the code hash of an array at its submission (the
# plug-in's library hash calls this).
.kn_d5_cache <- new.env(parent = emptyenv())
kn_d5_identity <- function(study = Sys.getenv("KN_STUDY"), gate = file.path(study, KD5$gate)) {
  if (!is.null(.kn_d5_cache$identity)) return(.kn_d5_cache$identity)
  ord <- tryCatch(kn_d5_order(study), error = function(e) e)
  if (inherits(ord, "error")) kn_e2_defect(conditionMessage(ord))
  if (!all(ord$ok)) kn_e2_defect(paste0("a patch file does not have the sha256 of ", KD5$order, ": ", paste(ord$file[!ord$ok], collapse = ", ")))
  miss <- setdiff(unname(KD5$patch_of), ord$file)
  if (length(miss)) kn_e2_defect(paste0(KD5$order, " does not list: ", paste(miss, collapse = ", ")))
  b <- kn_d5_build_fields()
  if (!identical(b$build, KD5$build)) kn_e2_defect(paste0("the L2 variants need lib_d5_l2; the loaded karst has KnD5Build = ", b$build,
                                                           " (put lib_d5_l2 first in R_LIBS / KN_RUN2_LIBS)"))
  if (!identical(b$order_sha256, attr(ord, "order_sha256"))) kn_e2_defect(paste0("the loaded karst was built from another patch stack than ", KD5$order, " lists now"))
  have <- names(formals(karst::fit_sparse_joint))
  if (!all(KD5$arguments %in% have)) kn_e2_defect(paste0("fit_sparse_joint() of the loaded karst lacks: ", paste(setdiff(KD5$arguments, have), collapse = ", ")))
  build_sha256 <- kn_d2_build_sha256()
  job <- identical(Sys.getenv("KN_D5_IDENTITY_JOB"), "1")
  g <- if (job) list(verdict = "identity job (KN_D5_IDENTITY_JOB=1): the gate is not read") else tryCatch(kn_d5_gate_check(gate, build_sha256, study), error = function(e) e)
  if (inherits(g, "error")) kn_e2_defect(paste0("no L2 fit without a passed L2 identity check: ", conditionMessage(g)))
  keep <- c("verdict", "l2_build_sha256", "base_build_sha256", "oracle_build_sha256", "reference_library_hash_e2", "d2_gate_sha256",
            "order_d5_sha256", "time", "gate_sha256")
  id <- list(order_sha256 = attr(ord, "order_sha256"), order_d2_sha256 = attr(ord, "order_d2_sha256"),
             patches = stats::setNames(ord$sha256, ord$file), build_sha256 = build_sha256, build = b,
             gate = g[intersect(keep, names(g))], identity_job = job)
  .kn_d5_cache$identity <- id
  id
}

# The `patch_sha256` of a record: "<part>:<sha256 of the part's patch file>" for the common part, the form and each crossing,
# joined by ";" (one string, as stage 2). The default fit of the modes check names the common patch only.
kn_d5_patch_sha256 <- function(v, identity) {
  part <- c("L2", if (v$form == "T") "L2-T", if (v$form == "S") "L2-S", names(v$cross)[v$cross])
  paste(paste0(part, ":", unname(identity$patches[KD5$patch_of[part]])), collapse = ";")
}

# ---- the frozen calibration ---------------------------------------------------------------------------------------

# design/D5_L2_calibration.tsv (written once by R/kn_d5_calibration.R freeze): the rows with section "frozen" give tau
# (form S) and nu (form T) with their status ("calibrated" or "not calibratable"). Read once per process.
kn_d5_frozen <- function(study = Sys.getenv("KN_STUDY")) {
  if (!is.null(.kn_d5_cache$frozen)) return(.kn_d5_cache$frozen)
  f <- file.path(study, KD5$calibration_file)
  if (!file.exists(f)) return(NULL)
  x <- utils::read.delim(f, stringsAsFactors = FALSE, colClasses = "character", quote = "", comment.char = "")
  one <- function(form, item) {
    r <- x[x$section == "frozen" & x$form == form & x$item == item, , drop = FALSE]
    if (nrow(r) != 1L) kn_e2_defect(sprintf("%s has not exactly one frozen row for form %s, item %s", KD5$calibration_file, form, item))
    r
  }
  s <- one("S", "tau"); t <- one("T", "nu")
  out <- list(sha256 = kn_d2_file_sha256(f), tau = as.numeric(s$value), tau_status = s$status, nu = as.numeric(t$value), nu_status = t$status)
  if (identical(out$tau_status, "calibrated") && !(is.finite(out$tau) && out$tau >= KD5$tau_floor))
    kn_e2_defect(sprintf("%s: a calibrated tau must be finite and at least %s", KD5$calibration_file, KD5$tau_floor))
  if (identical(out$nu_status, "calibrated") && !(out$nu %in% KD5$nu_grid))
    kn_e2_defect(sprintf("%s: a calibrated nu must be one of %s", KD5$calibration_file, paste(KD5$nu_grid, collapse = ", ")))
  .kn_d5_cache$frozen <- out
  out
}

# What a row of variant `v` and purpose `purpose` takes from the calibration: `sha256` (NA when it needs none), `tau` (L2-S),
# `nu` (L2-T). A row that needs the frozen calibration stops (a defect) before the freeze, for a form that is not
# calibratable, and for an L2-T variant whose nu is not the frozen one. `frozen`: kn_d5_frozen(), read only when needed
# (another list only in tests).
kn_d5_calibration_for <- function(v, purpose, frozen = kn_d5_frozen()) {
  out <- list(sha256 = NA_character_, tau = NA_real_, nu = v$nu)
  if (identical(v$screen, "cal")) out$tau <- Inf
  if (identical(v$screen, "pilot")) out$tau <- KD5$pilot_threshold
  if (!kn_d5_needs_calibration(v, purpose)) return(out)
  fz <- frozen
  if (is.null(fz)) kn_e2_defect(paste0("no frozen calibration (", KD5$calibration_file, "; design/D5_L2.md 7.4): before the freeze only the calibration, pilot and default modes rows run"))
  out$sha256 <- fz$sha256
  if (v$form == "S") {
    if (!identical(fz$tau_status, "calibrated")) kn_e2_defect("L2-S is not calibratable (frozen calibration): it has no D8 or later row")
    out$tau <- fz$tau
  } else if (v$form == "T") {
    if (!identical(fz$nu_status, "calibrated")) kn_e2_defect("L2-T is not calibratable (frozen calibration): it has no D8 or later row")
    if (!identical(as.numeric(v$nu), as.numeric(fz$nu))) kn_e2_defect(sprintf("the variant %s is not the frozen nu %s", v$variant, format(fz$nu)))
  }
  out
}

# The L2 arguments of a fit call.
kn_d5_l2_args <- function(v, cal) {
  if (v$form == "T") return(list(chromosome_prior = "student", chromosome_df = as.numeric(v$nu)))
  if (v$form == "S") return(list(chromosome_screen = list(threshold = as.numeric(cal$tau),
                                                           max = if (identical(v$screen, "cal")) KD5$cal_max else KD5$max)))
  list()
}

# The beta of the row against its arm, from the task row alone (the plain L2 variants read no population): the default
# arm gives 5e-5, the oracle arm (and "both" at r1) the generating level of the row's rate (KR2$beta_levels; the task tables
# take beta_own from populations.tsv and check it against these levels). A mismatch is a defect of the table.
kn_d5_check_beta <- function(beta, arm, rate_id) {
  want <- if (identical(arm, "default")) KR2$beta_default else if (arm %in% c("oracle", "both")) unname(KR2$beta_levels[rate_id]) else NA_real_
  if (!(is.finite(beta) && is.finite(want) && abs(beta - want) <= 1e-12 * want))
    kn_e2_defect(sprintf("the row gives beta %s; the %s arm at %s needs %s", format(beta, digits = 15), arm, rate_id, format(want, digits = 15)))
  if (identical(arm, "default")) "default rate" else "own rate"
}

# ---- the L2 part of a record (note 11; RECORD_SPEC 14) ---------------------------------------------------------------

# extra$l2 of a fit. L2-T: form, nu, the per-chromosome table (chromosome, pair, r, weight), r_max, the released chromosomes
# (t pairs with r > 5) and their number, the fitted scales. L2-S: form, tau, max, the moved chromosomes and their number, the
# given and final sets, T1 and dof1 (stage 1: T and dof when the test fit was eligible, else 0), why the screen stopped,
# K0c's constant, the stage table (one row per stage; RECORD_SPEC 14). The default fit of the modes check: form "default".
kn_d5_l2_record <- function(v, fit, cal) {
  if (v$form == "T") {
    cp <- fit$diagnostics$chromosome_prior
    if (is.null(cp)) kn_e2_defect("an L2-T fit without diagnostics$chromosome_prior")
    tab <- cp$table
    released <- tab$chromosome[tab$pair & is.finite(tab$r) & tab$r > KD5$release_r]
    return(list(form = "T", nu = as.numeric(v$nu), table = tab, r_max = cp$r_max, released = as.integer(released),
                n_released = length(released), scales = fit$trend$scales))
  }
  if (v$form == "S") {
    cs <- fit$diagnostics$chromosome_screen
    if (is.null(cs)) kn_e2_defect("an L2-S fit without diagnostics$chromosome_screen")
    st <- cs$stages
    first <- if (nrow(st)) st[st$stage == 1L, , drop = FALSE] else st
    use1 <- nrow(first) == 1L && identical(first$status, "ok") && isTRUE(first$eligible)
    return(list(form = "S", tau = cs$threshold, max = cs$max, moved = as.integer(cs$moved), n_moved = length(cs$moved),
                given = as.integer(cs$given), chromosomes = as.integer(cs$chromosomes),
                T1 = if (use1) first$T else 0, dof1 = if (use1) as.integer(first$dof) else 0L,
                stop = cs$stop, constant = cs$constant, stages = st, scales = fit$trend$scales))
  }
  list(form = "default", scales = fit$trend$scales)
}

# The L2 part of a record whose fit failed: what was asked, nothing measured.
kn_d5_l2_failed <- function(v, cal) {
  list(form = v$form, nu = if (v$form == "T") as.numeric(v$nu) else NA_real_, tau = if (v$form == "S") as.numeric(cal$tau) else NA_real_,
       status = "error")
}

# RECORD_SPEC 4 for an L2 record (the runner checks it for KR2's D4 names only): patch_sha256 and build_sha256, and
# frame_sha256 with B7b, each one non-empty string. A missing one is a defect of the plug-in.
kn_d5_check_hashes <- function(extra, v) {
  need <- c("patch_sha256", "build_sha256", if (isTRUE(v$cross[["B7b"]])) "frame_sha256")
  miss <- need[!vapply(need, function(k) is.character(extra[[k]]) && length(extra[[k]]) == 1L && nzchar(extra[[k]]), NA)]
  if (length(miss)) kn_e2_defect(paste0("an L2 fit must give extra$", paste(miss, collapse = ", extra$"), " (RECORD_SPEC 4)"))
  invisible(TRUE)
}

# ---- helpers shared with the modes runner and the analyses ---------------------------------------------------------

# The ranking statistic R_j of note 5.1 a for every chromosome outside group 3 of a fit (the modes check's "wide_j" starts,
# note 8.2): the pair statistic with `prior` = `null` = the squared dosage and curvature scales, or for a t pair those divided
# by its weight w_c (the variances of the normal the expected information gives it), `kappa_min` = 1e-4.
kn_d5_rank <- function(fit) {
  ps <- asNamespace("karst")$sparse_joint_pair_statistic
  pair <- asNamespace("karst")$sparse_joint_chromosome_pair
  n_chr <- (length(fit$trend$coefficients) - 2L) %/% 2L
  cand <- setdiff(seq_len(n_chr), fit$settings$driver_chromosomes)
  s2 <- unname(fit$trend$scales[c("dosage", "curvature")])^2
  w <- rep(1, n_chr)
  cp <- fit$diagnostics$chromosome_prior
  if (!is.null(cp)) { at <- cp$table$pair; w[cp$table$chromosome[at]] <- cp$table$weight[at] }
  R <- vapply(cand, function(j) { p <- pair(fit, j, n_chr); ps(p$theta, p$Sigma, s2 / w[j], s2 / w[j], KD5$kappa_rank)$value }, numeric(1))
  data.frame(chromosome = cand, R = R, weight = w[cand], stringsAsFactors = FALSE)
}
