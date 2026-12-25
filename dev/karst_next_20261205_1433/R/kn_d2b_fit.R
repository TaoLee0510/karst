# kn_d2b_fit.R -- the oracle fit plug-in with the two O-L1b variants (step 1.3 of PLAN_Ver6 11.4; design/D1b_OL1B.md
# sections 3 and 5.1). Kind "fit", method "karst".
#
# One plug-in for the runner (R/kn_run2_lib.R section 5): its variants are D2's eleven (R/kn_d2_fit.R, run by D2's own
# kn_d2_run, untouched) and "O-L1b", "O-L1b+B7b" (run by kn_d2b_run below). The runner keys plug-ins by kind and method,
# so the O-L1b variants are added to D2's plug-in instead of registering a second "fit|karst". A row of a D2 variant
# goes to D2's run function exactly as under R/kn_d2_plugins.R.
#
# kn_d2b_run is kn_d2_run (R/kn_d2_fit.R, version 3, sha256 fae37df4...) with these changes only:
#   * the options and the patch hash come from kn_d2b_options / kn_d2b_patch_sha256 (KD2B);
#   * the frames come from kn_d2b_oracle (R/kn_d2b_oracle.R), which gets the task row's condition id as well;
#   * the check of the fit's settings takes the arguments from KD2B: `intersect(unique(unname(KD2B$argument_of)), ...)` in
#     place of `intersect(unname(KD2$argument_of), ...)` (equivalent: O-L1b's argument is O-L1's, intersect() drops the
#     duplicate; fix round 1, F3);
#   * the record carries `d2b_version` and `record_spec` (= KD2B$record_spec, naming RECORD_SPEC section 13; F11);
#   * before returning, the plug-in checks itself what the runner checks for D2's variants only (RECORD_SPEC 4:
#     patch_sha256, build_sha256, and frame_sha256 with B7b; kn_run2_check_fit_result keys that check on KR2's D4 names).
# Identity gate of O-L1b (fix round 1, ruling 1 of log/D2b_A.md). The plug-in's library hash, which the runner takes at the
# start of every task and run2_submit.sh at every submission (the code hash), first requires that log/gate_d2b_identity.txt
# (written by hpc/d2b_identity.sh) reads PASS for the loaded oracle build and names the current sha256 of the four O-L1b
# files (KD2B$gate_files). So no pilot (1.8) or array (1.9) task of this plug-in file runs before the identity passed; the
# same check as a separate pre-submission script for the submission log: hpc/d2b_gate_check.sh. The one exception is the
# identity job itself (it must run before the gate exists): hpc/d2b_identity.sh sets KN_D2B_IDENTITY_JOB=1 for its runner
# calls. No other script sets it. kn_d2b_run (the fit) does not check the gate: its callers do.
#
# Version 2: fix round 1 after the audit of step 1.4 (log/D2b_A.md): F3 the header lists every change against kn_d2_run;
# F11 extra$record_spec; ruling 1 the identity gate in library_hash. Version 1: log/D2b_work/before_fix1/R/ (sha256 3c904c1c...).
#
# The fit itself is D2's: kn_d2_run_karst (E2's function with the oracle arguments added to its fit call), the same
# identity check of the library (kn_d2_identity: the D2 oracle build and a PASS of log/gate_d2_identity.txt for it),
# the same beta check, seeds, map, rebuild gradient, major gap and option diagnostics.

kn_d2b_fit_plugin <- function() {
  base <- kn_d2_fit_plugin()
  list(
    name = "karst", kind = "fit", needs_truth = TRUE, variants = c(base$variants, KD2B$variants), packages = base$packages,
    code_files = c(base$code_files, "R/kn_d2b_plugins.R", "R/kn_d2b_oracle.R", "R/kn_d2b_fit.R"),
    library_hash = function() { kn_d2b_gate_require(); base$library_hash() },
    run = function(input, ctx) if (input$row$variant %in% KD2B$variants) kn_d2b_run(input, ctx) else base$run(input, ctx),
    predict = base$predict
  )
}

kn_d2b_run <- function(input, ctx) {
  row <- input$row
  variant <- row$variant
  on <- kn_d2b_options(variant)
  identity <- kn_d2_identity()
  hashes <- list(patch_sha256 = kn_d2b_patch_sha256(variant, identity), build_sha256 = identity$build_sha256,
                 patch_order_sha256 = identity$order_sha256, patches = identity$patches, d2_build = identity$build,
                 identity_gate = identity$gate, d2_version = KD2$version, d2b_version = KD2B$version, record_spec = KD2B$record_spec)
  n_tp <- ncol(as.matrix(input$train$counts))
  if (n_tp != 2L) {
    return(list(status = "error", extra = c(hashes, list(not_defined = TRUE)),
                message = sprintf("not defined: the oracle variant %s needs two time points (the patches act in the two-time-point template only); this design has %d", variant, n_tp)))
  }
  ct <- kn_e2_counts_times(input$train)
  # the variant's frames, from the truth: a failure here is a defect of the plug-in or of its inputs (no record)
  built <- tryCatch({
    full <- ctx$dataset_full()
    pop <- ctx$read_population()
    beta_own <- as.numeric(pop$row$beta)
    checked <- kn_d2_check_beta(input$beta, row$arm, beta_own)
    truth <- kn_run2_truth_object(full, pop, row)
    first_day <- format(full$days[1L], scientific = FALSE, trim = TRUE)
    b <- kn_d2b_oracle(variant, ct$counts, diff(ct$times), input$beta, truth, pop$landscape, row$generator, beta_own, row$condition_id,
                       if (on[["B7b"]]) pop$snapshots[[first_day]] else NULL)
    b$info$beta <- list(given = input$beta, own = beta_own, arm = row$arm, check = checked)
    b$info$truth <- list(theta = truth$summary$theta, n_nodes = truth$summary$n_nodes, n_large_all = truth$summary$n_large_all,
                         truth_valid = truth$truth_valid, first_day = first_day)
    b
  }, error = function(e) e)
  if (inherits(built, "error")) {
    if (kn_run2_fatal_error(built)) stop(built)
    kn_e2_defect(paste0("oracle frames of ", variant, " (", row$row_id, "): ", conditionMessage(built)))
  }
  if (on[["B7b"]]) hashes$frame_sha256 <- unname(built$frame_sha256[["B7b"]])
  oracle <- list(oracle = built$info, oracle_arguments = names(built$args), oracle_frame_sha256 = built$frame_sha256)
  # the fit: an error of the method is its outcome, recorded with the hashes and with what the oracle gave
  res <- tryCatch(kn_d2_run_karst(input, built$args, ctx), error = function(e) e)
  if (inherits(res, "error")) {
    if (kn_run2_fatal_error(res)) stop(res)
    return(list(status = "error", message = conditionMessage(res), extra = c(hashes, oracle)))
  }
  fit <- res$state$fit
  if (!identical(as.character(fit$summary$karyotype), built$domain$labels) || !identical(as.integer(fit$diagnostics$n_major), as.integer(built$domain$n_major))) {
    kn_e2_defect(paste0("the oracle frames of ", variant, " were built for another domain than the fit's (", row$row_id, ")"))
  }
  set <- intersect(unique(unname(KD2B$argument_of)), names(fit$settings))
  if (!setequal(set, setdiff(names(built$args), "residual_wide_sd"))) kn_e2_defect(paste0("the fit's settings do not hold the oracle arguments given (", row$row_id, ")"))
  oracle$oracle$major_gap <- kn_d2_major_gap(built$domain, built$rate, fit$summary$log_birth_mean)
  res$extra <- c(res$extra, hashes, oracle,
                 list(rebuild_gradient = res$rebuild_gradient, scales = fit$trend$scales, history = fit$diagnostics$history,
                      option_diagnostics = fit$diagnostics[intersect(c("residual_wide", "neighbourhood_scale", "parent_shift", "initial_prior_override"), names(fit$diagnostics))]))
  res$rebuild_gradient <- NULL
  kn_d2b_check_hashes(res$extra, on)
  res
}

# RECORD_SPEC 4 for an O-L1b record (the runner checks it for KR2's D4 names only): patch_sha256 and build_sha256, and
# frame_sha256 with B7b, each one non-empty string. A missing one is a defect of the plug-in.
kn_d2b_check_hashes <- function(extra, on) {
  need <- c("patch_sha256", "build_sha256", if (isTRUE(on[["B7b"]])) "frame_sha256")
  miss <- need[!vapply(need, function(k) is.character(extra[[k]]) && length(extra[[k]]) == 1L && nzchar(extra[[k]]), NA)]
  if (length(miss)) kn_e2_defect(paste0("an O-L1b fit must give extra$", paste(miss, collapse = ", extra$"), " (RECORD_SPEC 4)"))
  invisible(TRUE)
}

# The O-L1b identity gate (header): `file` the verdict file, `build_sha256` the loaded oracle build, `study` the folder whose
# R/ holds the files of KD2B$gate_files. Stops unless line 1 is PASS, `oracle_build_sha256` is the loaded build and every
# `<file>_sha256` line is the sha256 of that file now. Entries are read by their exact names. Returns the gate's sha256.
kn_d2b_gate_check <- function(file, build_sha256, study) {
  if (!file.exists(file)) stop("no O-L1b identity gate: ", KD2B$gate, " (hpc/d2b_identity.sh writes it)", call. = FALSE)
  lines <- readLines(file, warn = FALSE)
  kv <- lines[-1L][grepl("=", lines[-1L], fixed = TRUE)]
  keys <- sub("=.*$", "", kv); vals <- sub("^[^=]*=", "", kv)
  one <- function(k) if (sum(keys == k) == 1L) vals[keys == k] else NA_character_
  if (!length(lines) || !identical(lines[[1L]], "PASS")) stop("the O-L1b identity gate does not read PASS (", KD2B$gate, ": ", if (length(lines)) lines[[1L]] else "empty", ")", call. = FALSE)
  if (!identical(one("oracle_build_sha256"), build_sha256)) stop("the O-L1b identity gate passed for another oracle build than the loaded one", call. = FALSE)
  for (f in KD2B$gate_files) {
    want <- one(paste0(sub("[.]R$", "", basename(f)), "_sha256"))
    have <- kn_d2_file_sha256(file.path(study, f))
    if (!identical(want, have)) stop("the O-L1b identity gate names another version of ", f, " than the one here", call. = FALSE)
  }
  kn_d2_file_sha256(file)
}
# The check the plug-in's library hash makes (header): a defect (the task fails, the submission is refused) unless the gate
# passes, except inside the identity job (KN_D2B_IDENTITY_JOB=1, set only by hpc/d2b_identity.sh).
kn_d2b_gate_require <- function(study = Sys.getenv("KN_STUDY")) {
  if (identical(Sys.getenv("KN_D2B_IDENTITY_JOB"), "1")) return(invisible("identity job"))
  g <- tryCatch(kn_d2b_gate_check(file.path(study, KD2B$gate), kn_d2_identity(study)$build_sha256, study), error = function(e) e)
  if (inherits(g, "error")) kn_e2_defect(paste0("no O-L1b fit outside the identity job without a passed O-L1b identity check: ", conditionMessage(g)))
  invisible(g)
}
