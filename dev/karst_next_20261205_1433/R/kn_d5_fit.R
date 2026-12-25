# kn_d5_fit.R -- the L2 fit plug-in for the stage-2 runner (step D6 of karst_next, PLAN_Ver6 11.4 step 2.3b; specification
# design/D5_L2.md, revision 1, sha256 e8727031..., sections 4, 5, 7.1, 8.2, 8.4, 10.1 and 11). Kind "fit", method "karst",
# the variants of kn_d5_variants() (R/kn_d5_lib.R). Interface: R/kn_run2_lib.R section 5; records: design/RECORD_SPEC.md 4,
# 10, 11 and 14.
#
# The fit. A non-modes variant runs stage 2's oracle fit call, kn_d2_run_karst() of R/kn_d2_fit.R (not edited): E2's KARST
# fit function (R/kn_e2_fit.R) with ONE statement extended so that its fit call takes further arguments, and the rebuild
# gradient taken after it. Here those arguments are the L2 arguments (kn_d5_l2_args) and, in a crossing, the oracle
# arguments of stage 2 (B7b: initial_prior_override; O-L2: driver_chromosomes), built by stage 2's kn_d2_oracle() from the
# truth exactly as for D2's variants "B7b" and "O-L2". Everything else is E2's code: the seeds (set.seed(<the runner's seed of
# fit|<data set>|karst|<variant>>) before the fit; as_alfak(seed = <sub-seed "|as_alfak">)), as_alfak(xval = FALSE) and its
# arguments, the map on R_d, a fit without a map (RECORD_SPEC 10) and a map outside R_d as a defect.
# A modes variant (MM-*; note 8.2) fits with E2's call, fit_sparse_joint(counts, dt, beta) and the L2 arguments, makes no map
# (status ok, map NULL, no_map_reason; RECORD_SPEC 10) and runs the modes engine on the fit at once (R/kn_d5_modes.R); its
# result goes into extra$modes. An error of the engine is recorded there (extra$modes$error), not raised.
#
# What the plug-in checks itself (a failure is a defect: exit 1, no record):
#   * the library, the patch stack and the L2 identity gate (kn_d5_identity: lib_d5_l2, patches/ORDER_D5.tsv, and
#     log/gate_d5_identity.txt PASS for the loaded build and the current code files; also in library_hash(), so that
#     hpc/run2_submit.sh refuses an array without it);
#   * the purpose of the row against its variant, and the frozen calibration for every row that needs it (kn_d5_calibration_for:
#     no D8 or later row before the freeze, none of a form that is not calibratable, none of an L2-T nu other than the
#     frozen one);
#   * beta against the arm (kn_d5_check_beta from the row; in a crossing also stage 2's kn_d2_check_beta from the population);
#   * after the fit: the fit's settings hold the arguments given; in a crossing the fit's domain is the one the frames were
#     built for; the hashes of RECORD_SPEC 4.
# An error of fit_sparse_joint() or as_alfak() is the method's outcome: status "error", with the hashes and extra$l2 of what
# was asked. A series design (more than two time points) is "not defined" (status "error", extra$not_defined TRUE, no fit),
# as stage 2's oracle plug-in records it.
#
# Truth. Only a crossing reads the full data set and the population (ctx$dataset_full, ctx$read_population; the record's
# truth_read is TRUE then); the plain L2 variants and the modes variants see the training counts only.

kn_d5_fit_plugin <- function() {
  study <- Sys.getenv("KN_STUDY")
  cal <- file.path(study, KD5$calibration_file)
  list(
    name = "karst", kind = "fit", needs_truth = TRUE, variants = kn_d5_variants(), packages = "karst",
    code_files = c("R/kn_d5_plugins.R", "R/kn_d5_lib.R", "R/kn_d5_fit.R", "R/kn_d5_modes.R", "R/copied/multimode/mm_engine.R",
                   "R/kn_d2_plugins.R", "R/kn_d2_lib.R", "R/kn_d2_oracle.R", "R/kn_d2_fit.R", "R/kn_e2_lib.R", "R/kn_e2_fit.R",
                   "R/kn_run2_truth_lib.R", "R/kn_measures.R",
                   "landscape/code/sim/sim_api.R", "landscape/code/sim/landscape/kn_landscape.R", "landscape/code/sim/landscape/landscape.R",
                   KD5$order, KD5$order_d2, file.path("patches", c("copied/driver_known.patch", "copied/01_common.patch",
                   "copied/02_B4_initial_centring.patch", "copied/03_B7_initial_prior_override.patch", "d2/04_d2_common.patch",
                   "d2/05_d2_OL1.patch", "d2/06_d2_OL3.patch", "d2/07_d2_OL4.patch", "d5/09_d5_common.patch", "d5/10_d5_L2T.patch",
                   "d5/11_d5_L2S.patch")),
                   # the frozen calibration, once it exists (note 7.4): every later record then depends on it
                   if (file.exists(cal)) KD5$calibration_file),
    library_hash = function() kn_d5_identity()$build_sha256,
    run = function(input, ctx) kn_d5_run(input, ctx),
    predict = function(state, karyotypes) kn_e2_predict_karst(state, karyotypes)
  )
}

kn_d5_run <- function(input, ctx) {
  row <- input$row
  v <- kn_d5_parse(row$variant)
  kn_d5_check_purpose(v, row$purpose)
  identity <- kn_d5_identity()
  cal <- kn_d5_calibration_for(v, row$purpose)
  hashes <- list(patch_sha256 = kn_d5_patch_sha256(v, identity), build_sha256 = identity$build_sha256,
                 patch_order_sha256 = identity$order_sha256, patch_order_d2_sha256 = identity$order_d2_sha256,
                 patches = identity$patches, d5_build = identity$build, identity_gate = identity$gate,
                 calibration_sha256 = cal$sha256, d5_version = KD5$version, record_spec = KD5$record_spec)
  n_tp <- ncol(as.matrix(input$train$counts))
  if (n_tp != 2L) {
    return(list(status = "error", extra = c(hashes, list(not_defined = TRUE, l2 = kn_d5_l2_failed(v, cal))),
                message = sprintf("not defined: the L2 variant %s needs two time points (the L2 forms act in the two-time-point template only); this design has %d", v$variant, n_tp)))
  }
  checked <- kn_d5_check_beta(input$beta, row$arm, row$rate_id)
  l2_args <- kn_d5_l2_args(v, cal)
  ct <- kn_e2_counts_times(input$train)
  # a crossing: the stage-2 oracle frame, from the truth (a failure here is a defect of the plug-in or of its inputs)
  oracle <- list(); oracle_args <- list(); built <- NULL
  if (any(v$cross)) {
    ov <- names(v$cross)[v$cross]
    built <- tryCatch({
      full <- ctx$dataset_full()
      pop <- ctx$read_population()
      beta_own <- as.numeric(pop$row$beta)
      own_check <- kn_d2_check_beta(input$beta, row$arm, beta_own)
      truth <- kn_run2_truth_object(full, pop, row)
      first_day <- format(full$days[1L], scientific = FALSE, trim = TRUE)
      b <- kn_d2_oracle(ov, ct$counts, diff(ct$times), input$beta, truth, pop$landscape, row$generator, beta_own,
                        if (ov == "B7b") pop$snapshots[[first_day]] else NULL)
      b$info$beta <- list(given = input$beta, own = beta_own, arm = row$arm, check = own_check)
      b$info$truth <- list(theta = truth$summary$theta, n_nodes = truth$summary$n_nodes, n_large_all = truth$summary$n_large_all,
                           truth_valid = truth$truth_valid, first_day = first_day)
      b
    }, error = function(e) e)
    if (inherits(built, "error")) {
      if (kn_run2_fatal_error(built)) stop(built)
      kn_e2_defect(paste0("oracle frame of ", v$variant, " (", row$row_id, "): ", conditionMessage(built)))
    }
    oracle_args <- built$args
    if (ov == "B7b") hashes$frame_sha256 <- unname(built$frame_sha256[["B7b"]])
    oracle <- list(oracle = built$info, oracle_arguments = names(built$args), oracle_frame_sha256 = built$frame_sha256)
  }
  args <- c(l2_args, oracle_args)
  res <- tryCatch(if (v$modes) kn_d5_run_modes(input, args) else kn_d2_run_karst(input, args, ctx), error = function(e) e)
  if (inherits(res, "error")) {
    if (kn_run2_fatal_error(res)) stop(res)
    return(list(status = "error", message = conditionMessage(res),
                extra = c(hashes, oracle, list(l2 = kn_d5_l2_failed(v, cal), beta_check = checked, l2_arguments = names(args)))))
  }
  fit <- res$state$fit
  # the fit's settings hold the arguments given (the screen adds driver_chromosomes when it moves a chromosome)
  set <- intersect(KD5$arguments, names(fit$settings))
  want <- c(names(args), if (v$form == "S" && length(fit$diagnostics$chromosome_screen$moved)) "driver_chromosomes")
  if (!setequal(set, want)) kn_e2_defect(paste0("the fit's settings do not hold the arguments given (", row$row_id, "): ", paste(set, collapse = ","), " against ", paste(want, collapse = ",")))
  if (!is.null(built)) {
    if (!identical(as.character(fit$summary$karyotype), built$domain$labels) || !identical(as.integer(fit$diagnostics$n_major), as.integer(built$domain$n_major)))
      kn_e2_defect(paste0("the oracle frame of ", v$variant, " was built for another domain than the fit's (", row$row_id, ")"))
    oracle$oracle$major_gap <- kn_d2_major_gap(built$domain, built$rate, fit$summary$log_birth_mean)
  }
  res$extra <- c(res$extra, hashes, oracle,
                 list(l2 = kn_d5_l2_record(v, fit, cal), l2_arguments = names(args), beta_check = checked,
                      rebuild_gradient = res$rebuild_gradient, scales = fit$trend$scales, history = fit$diagnostics$history,
                      option_diagnostics = fit$diagnostics[intersect(c("initial_prior_override"), names(fit$diagnostics))]))
  res$rebuild_gradient <- NULL
  kn_d5_check_hashes(res$extra, v)
  res
}

# A modes task (note 8.2): E2's fit call with the L2 arguments (no as_alfak, no map), then the engine with the 5 L2 starts.
# The engine's seed is the sub-seed "|modes" of the row's seed key (SHA-256; COMMON "Seeds"). The rebuild gradient is taken
# as for every candidate fit.
kn_d5_run_modes <- function(input, args) {
  ct <- kn_e2_counts_times(input$train)
  set.seed(input$seed)
  fit <- do.call(karst::fit_sparse_joint, c(list(ct$counts, dt = diff(ct$times), beta = input$beta), args))
  seed <- kn_e2_subseed(input$seed_key, "modes")
  started <- proc.time()[["elapsed"]]
  engine <- tryCatch(kn_d5_modes_check(fit, input$row$row_id, seed = seed), error = function(e) list(id = input$row$row_id, error = conditionMessage(e)))
  engine$seconds_total <- proc.time()[["elapsed"]] - started
  s <- fit$summary
  dom <- as.character(s$karyotype)
  if (!is.null(s$major)) dom <- c(dom[s$major %in% TRUE], dom[!(s$major %in% TRUE)])
  conv <- fit$diagnostics$convergence
  list(status = "ok", convergence = if (is.numeric(conv) && length(conv) == 1L) as.integer(conv) else NA_integer_,
       minobs = KE2$minobs, minobs_source = "none (a modes task makes no map)", map = NULL,
       no_map_reason = "modes task (design/D5_L2.md 8.2): no alfak-format map is made", domain = dom,
       state = list(method = "karst", fit = fit),
       rebuild_gradient = tryCatch(asNamespace("karst")$sparse_joint_rebuild(fit)$solver$gradient, error = function(e) NA_real_),
       extra = list(build = kn_e2_build_info("karst"), fit_seed = input$seed, modes_seed = seed, modes = engine,
                    n_domain = length(dom), convergence_raw = paste(format(conv), collapse = " ")))
}
