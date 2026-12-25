# kn_d2_fit.R -- the oracle fit plug-in of package D for the stage-2 runner (step D2 of karst_next): KARST 1.1.4 rc
# with the oracle options of the D2 build, kind "fit", method "karst", the 11 oracle variants of D1
# (O-L1, O-L2, O-L3, O-L4, O-all, each with and without B7b, and B7b alone). The default fit is E2's plug-in, not this one.
#
# Interface: R/kn_run2_lib.R section 5 and design/RECORD_SPEC.md 4, 10 and 11. This file reads nothing itself: the full
# data set and the population come through the runner (ctx$dataset_full, ctx$read_population; needs_truth = TRUE).
#
# Version 3 (2026-12-12, log/D3_D2.md re-check 1, R3): E2's function gets the runner's ctx, as the runner gives it to
# E2's own plug-in (version 2 gave NULL; E2's function does not use ctx now, so no fit changes). Version 2 is kept in
# log/D2_work/Ver2/R/ (sha256 f9312fe0...).
# Version 2 (2026-12-12, fix round after the D3 audit, log/D3_D2.md). Version 1 is kept in log/D2_work/Ver1/R/
# (sha256 ccb08cbd...). Changes: F1 the fit is E2's own function with one statement extended (below), no copy of it;
# F3 no fit without a passed identity check of the loaded library (kn_d2_identity, R/kn_d2_lib.R); F4 the gap
# between the fitted and the true levels of the majors in every record.
#
# The fit (F1). kn_d2_run_karst() runs E2's KARST fit function, kn_e2_run_karst() of R/kn_e2_fit.R, as it is when
# the plug-in file is sourced, with ONE statement changed: its fit call
#     fit <- do.call(karst::fit_sparse_joint, args)
# becomes
#     fit <- do.call(karst::fit_sparse_joint, c(args, oracle_args))
# (kn_d2_extend_e2). Everything else is E2's code: the seeds, as_alfak() and its arguments, the map on R_d, a fit
# without a map (status ok, map NULL, no_map_reason, state; RECORD_SPEC 10) and a map outside R_d as a defect. So the
# oracle fits follow E2's function when it changes. If the fit statement is not found exactly once in E2's function,
# sourcing this file stops (a defect): then E2's call has changed shape and this file must be looked at.
# (E2's function takes no further argument, so it cannot be called with the oracle arguments as it is.)
# Seeds as E2: set.seed(<runner's seed of fit|<data set>|karst|<variant>>) before the fit; as_alfak(seed =) the
# sub-seed of the key + "|as_alfak".
#
# What the variant adds comes from R/kn_d2_oracle.R, from the truth object of the data set (rebuilt in memory by
# kn_run2_truth_object, the function that wrote the stored one), the population's landscape and, for B7b, the true
# population at the first time point. An oracle is defined for two time points only (the patches act in the
# two-time-point template): on a series design the plug-in records "not defined" (status "error", message
# "not defined: ...", extra$not_defined TRUE) without a fit. That is not a failed fit and is not counted as one.
#
# beta. The plug-in fits with the beta of the task row. It checks it: a row of the oracle arm (arm "oracle", or
# "both" at r1) must give the population's own (generating) rate; a row of the default arm must give 5e-5.
#
# Errors. The library, patch and gate identity (kn_d2_identity), the frames and the beta check are the plug-in's own
# duty: a failure there is a defect and fails the task (exit 1). So does a map outside R_d (E2's rule). An error of
# fit_sparse_joint() or as_alfak() is the method's outcome: recorded with status "error", with the variant's hashes
# and what the oracle gave.

kn_d2_fit_plugin <- function() {
  list(
    name = "karst", kind = "fit", needs_truth = TRUE, variants = kn_d2_variants(), packages = "karst",
    code_files = c("R/kn_d2_plugins.R", "R/kn_d2_lib.R", "R/kn_d2_oracle.R", "R/kn_d2_fit.R", "R/kn_e2_lib.R", "R/kn_e2_fit.R",
                   "R/kn_run2_truth_lib.R", "R/kn_measures.R",
                   "landscape/code/sim/sim_api.R", "landscape/code/sim/landscape/kn_landscape.R", "landscape/code/sim/landscape/landscape.R",
                   "patches/ORDER.tsv", "patches/copied/driver_known.patch", "patches/copied/01_common.patch",
                   "patches/copied/02_B4_initial_centring.patch", "patches/copied/03_B7_initial_prior_override.patch",
                   "patches/d2/04_d2_common.patch", "patches/d2/05_d2_OL1.patch", "patches/d2/06_d2_OL3.patch", "patches/d2/07_d2_OL4.patch"),
    # the build hash of the loaded library, after the checks of kn_d2_identity (wrong library, changed patch, no passed
    # identity check for this library): the code hash of an array cannot be taken without them (D3 F3)
    library_hash = function() kn_d2_identity()$build_sha256,
    run = function(input, ctx) kn_d2_run(input, ctx),
    predict = function(state, karyotypes) kn_e2_predict_karst(state, karyotypes)
  )
}

# E2's KARST fit function with its fit call given the oracle arguments as well (see the header). Returns a function
# (input, ctx, oracle_args = list()) in the environment of E2's.
KD2_FIT_STATEMENT <- list(from = quote(fit <- do.call(karst::fit_sparse_joint, args)),
                          to = quote(fit <- do.call(karst::fit_sparse_joint, c(args, oracle_args))))
kn_d2_extend_e2 <- function(f = kn_e2_run_karst) {
  b <- body(f)
  hit <- if (is.call(b) && identical(b[[1L]], as.name("{"))) which(vapply(as.list(b), function(s) identical(s, KD2_FIT_STATEMENT$from), NA)) else integer(0)
  if (length(hit) != 1L || !identical(names(formals(f)), c("input", "ctx"))) {
    kn_e2_defect("E2's KARST fit function (kn_e2_run_karst, R/kn_e2_fit.R) does not hold the statement `fit <- do.call(karst::fit_sparse_joint, args)` exactly once: the oracle plug-in cannot extend it (look at R/kn_d2_fit.R)")
  }
  b[[hit]] <- KD2_FIT_STATEMENT$to
  attributes(b) <- NULL                               # source references of E2's file do not describe the changed body
  g <- f
  formals(g) <- c(formals(f), alist(oracle_args = list()))
  body(g) <- b
  g
}
kn_d2_e2_karst <- kn_d2_extend_e2()

# The KARST fit and its map by E2's function, with `oracle_args` added to the fit call. With an empty list this is
# kn_e2_run_karst() itself (tested equal). Adds `rebuild_gradient`: the largest gradient of the objective that
# as_alfak() rebuilds from the fit's stored settings, at the stored mode (about 1e-10 when the rebuilt problem is the
# fitted one; patches/NOTES_D2.md 2). Taken from a rebuild of its own (a fraction of a second), for a fit without a map too.
# `ctx`: the runner's ctx of the task, given on to E2's function as the runner gives it to E2's plug-in (R3).
kn_d2_run_karst <- function(input, oracle_args = list(), ctx = NULL) {
  res <- kn_d2_e2_karst(input, ctx, oracle_args = oracle_args)
  res$rebuild_gradient <- tryCatch(asNamespace("karst")$sparse_joint_rebuild(res$state$fit)$solver$gradient, error = function(e) NA_real_)
  res
}

# The beta of the row against its arm: the oracle arm gives the population's own rate, the default arm 5e-5.
kn_d2_check_beta <- function(beta, arm, beta_own) {
  near <- function(a, b) is.finite(a) && is.finite(b) && abs(a - b) <= 1e-12 * abs(b)
  if (arm %in% c("oracle", "both")) {
    if (!near(beta, beta_own)) stop(sprintf("the oracle arm must give the population's own rate %s; the row gives %s", format(beta_own, digits = 15), format(beta, digits = 15)), call. = FALSE)
    "own rate"
  } else if (arm == "default") {
    if (!near(beta, KR2$beta_default)) stop(sprintf("the default arm must give %s; the row gives %s", format(KR2$beta_default), format(beta, digits = 15)), call. = FALSE)
    "default rate"
  } else stop("unknown arm: ", arm, call. = FALSE)
}

kn_d2_run <- function(input, ctx) {
  row <- input$row
  variant <- row$variant
  on <- kn_d2_options(variant)
  identity <- kn_d2_identity()
  hashes <- list(patch_sha256 = kn_d2_patch_sha256(variant, identity), build_sha256 = identity$build_sha256,
                 patch_order_sha256 = identity$order_sha256, patches = identity$patches, d2_build = identity$build,
                 identity_gate = identity$gate, d2_version = KD2$version)
  n_tp <- ncol(as.matrix(input$train$counts))
  if (n_tp != 2L) {
    return(list(status = "error", extra = c(hashes, list(not_defined = TRUE)),
                message = sprintf("not defined: the oracle variant %s needs two time points (the patches act in the two-time-point template only); this design has %d", variant, n_tp)))
  }
  ct <- kn_e2_counts_times(input$train)
  # the variant's frames, from the truth: a failure here is a defect of the plug-in or of its inputs
  built <- tryCatch({
    full <- ctx$dataset_full()
    pop <- ctx$read_population()
    beta_own <- as.numeric(pop$row$beta)
    checked <- kn_d2_check_beta(input$beta, row$arm, beta_own)
    truth <- kn_run2_truth_object(full, pop, row)
    first_day <- format(full$days[1L], scientific = FALSE, trim = TRUE)
    b <- kn_d2_oracle(variant, ct$counts, diff(ct$times), input$beta, truth, pop$landscape, row$generator, beta_own,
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
  # (a defect raised inside E2's function, such as a map outside R_d, is fatal and fails the task)
  res <- tryCatch(kn_d2_run_karst(input, built$args, ctx), error = function(e) e)
  if (inherits(res, "error")) {
    if (kn_run2_fatal_error(res)) stop(res)
    return(list(status = "error", message = conditionMessage(res), extra = c(hashes, oracle)))
  }
  fit <- res$state$fit
  # the frames were built for the domain of this fit
  if (!identical(as.character(fit$summary$karyotype), built$domain$labels) || !identical(as.integer(fit$diagnostics$n_major), as.integer(built$domain$n_major))) {
    kn_e2_defect(paste0("the oracle frames of ", variant, " were built for another domain than the fit's (", row$row_id, ")"))
  }
  set <- intersect(unname(KD2$argument_of), names(fit$settings))
  if (!setequal(set, setdiff(names(built$args), "residual_wide_sd"))) kn_e2_defect(paste0("the fit's settings do not hold the oracle arguments given (", row$row_id, ")"))
  # D3 F4: the gap between the fitted and the true levels of the majors (every variant)
  oracle$oracle$major_gap <- kn_d2_major_gap(built$domain, built$rate, fit$summary$log_birth_mean)
  res$extra <- c(res$extra, hashes, oracle,
                 list(rebuild_gradient = res$rebuild_gradient, scales = fit$trend$scales, history = fit$diagnostics$history,
                      option_diagnostics = fit$diagnostics[intersect(c("residual_wide", "neighbourhood_scale", "parent_shift", "initial_prior_override"), names(fit$diagnostics))]))
  res$rebuild_gradient <- NULL
  res
}
