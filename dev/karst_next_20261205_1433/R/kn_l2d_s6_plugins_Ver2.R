# Ver2 (fix round of L2D_6.3 after audit 6.5, log/L2D_6.5.md; R/kn_l2d_s6_plugins.R is unchanged). Every changed line is marked `L2D-S6 fix1`; the marks of Ver1 (`L2D-S6 change`) stay. Changes: file names (Ver2 files), S1 (a comment line marked); it sources R/kn_l2d_s6_checks_Ver2.R.
# L2D-S6 change (begin; replaces lines 1-29 of the original)
# kn_l2d_s6_plugins_Ver2.R -- registers the L2d form plug-in of stage 6 (line L2d, step 6.3, code A; design/D2d_U3U4_r2.md (sha256 083f41fe2e9c026d210a9c741d7444028872b622a2863ffdbf9e3ca7a4fdcb27) section 12).   # L2D-S6 fix1
# A MARKED COPY of R/kn_l2d_form_plugins_Ver2.R (stage 3's plug-in, sha256 4025969a16f089e386f838d3ec081311842358162712d139a2e4476c236ccc65; the latest version of the file, and the one the stage-4
# note (14, "stage 3's, used unchanged") lists). Every change is marked `L2D-S6 change` (one line, or a block between `L2D-S6 change (begin)` and `L2D-S6 change (end)`); every other line is the original's.
# This is the file KN_RUN2_PLUGINS names for every L2d fit array of stage 6 (checks, modes, pilot):
#   fit: karst   the 17 variants of KL2DF$variants: L2d-U0, L2d-U2, L2d-U3, L2d-U4a, L2d-U4b and, for the mode check, L2d-<U3|U4a|U4b>-m1 .. -m4
# It sources R/kn_e2_plugins.R as it is (E2's helpers and plug-ins), then R/kn_l2d_s6_checks_Ver2.R, and registers the L2d plug-in under   # L2D-S6 fix1
# the same key "fit|karst", in place of E2's, as R/kn_d5_plugins.R does for the earlier trend stage.
# Library: lib_l2d_form3 (the package at db9893c1 plus R/kn_l2d_form3.patch; DESCRIPTION field KnL2dBuild = form3) first in R_LIBS. The plug-in stops on any other karst, and for a row of purpose
# L2d-s6-pilot, L2d-cpl-fit, L2d-cpl-modes or L2d-cpl-xw unless log/gate_l2d_s6_checks.txt reads PASS for the loaded build.
# Variants: L2d-U4a is trend_form "U4" with trend_share 0.5, L2d-U4b with 0.1 (D13, Tao at S-6a, 2026-12-20: constants of this file).
# Environment of every L2d fit array (hpc/l2d_s6_array_task_Ver2.sh): KN_RUN2_PLUGINS = R/kn_l2d_s6_plugins_Ver2.R, KN_RUN2_METHOD = karst, KN_RUN2_KIND = fit, KN_RUN2_OUT = <results_hpc/l2d/<label>>,   # L2D-S6 fix1
#   KN_RUN2_NODES = stage 2's node folder, KN_RUN2_REQUIRE_NODES = 1, R_LIBS = lib_l2d_form3.
# The call is E2's (R/kn_e2_fit.R kn_e2_run_karst) with `trend_form` (and, for U4, `trend_share`) added and nothing else changed; the seed is the stored default fit's
# (route 1 of note 3.4: the task tables carry the key fit|<data set>|karst|default; the plug-in asserts it).
# Rules (PLAN_Ver5 section 5): this file reads no data set, population or fit; the runner hands them over through `input`. The files
# it hashes are code and library files.
# L2D-S6 change (end)

.kn_l2d_r <- file.path(Sys.getenv("KN_STUDY"), "R")
source(file.path(.kn_l2d_r, "kn_e2_plugins.R"))          # E2: kn_e2_counts_times, kn_e2_Rd, kn_e2_defect, kn_e2_subseed, KE2, kn_e2_build_info, kn_e2_predict_karst
source(file.path(.kn_l2d_r, "kn_l2d_s6_checks_Ver2.R"))       # KL2DC, the checks, the start of a mode variant   # L2D-S6 change   # L2D-S6 fix1

KL2DF <- list(
  version = "L2d stage-6 plug-in Ver1 (design/D2d_U3U4_r2.md 083f41fe)",   # L2D-S6 change
  # L2D-S6 change (begin)
  variants = c("L2d-U0", "L2d-U2", "L2d-U3", "L2d-U4a", "L2d-U4b",
               paste0("L2d-U3-m", 1:4), paste0("L2d-U4a-m", 1:4), paste0("L2d-U4b-m", 1:4)),
  purposes = c("L2d-s6-check", "L2d-s6-modes", "L2d-s6-pilot", "L2d-cpl-fit", "L2d-cpl-modes", "L2d-cpl-xw"),
  gated_purposes = c("L2d-s6-pilot", "L2d-cpl-fit", "L2d-cpl-modes", "L2d-cpl-xw"),
  gate_file = file.path("log", "gate_l2d_s6_checks.txt"),
  share = c(U4a = 0.5, U4b = 0.1),                                                          # D13 (Tao at S-6a, 2026-12-20): constants of the plug-in
  # L2D-S6 change (end)
  code_files = c("R/kn_l2d_s6_plugins_Ver2.R", "R/kn_l2d_s6_checks_Ver2.R", "R/kn_l2d_form3.patch", "R/kn_e2_plugins.R", "R/kn_e2_lib.R", "R/kn_e2_fit.R",   # L2D-S6 change   # L2D-S6 fix1
                 "R/kn_e2_forecast.R", "R/kn_run2_truth_lib.R")
)
# The patch's hash is taken here, while the file is sourced (before the runner starts the split guard).
.kn_l2d_patch_sha256 <- digest::digest(file = file.path(.kn_l2d_r, "kn_l2d_form3.patch"), algo = "sha256")   # L2D-S6 change
.kn_l2d_cache <- new.env(parent = emptyenv())

# L2D-S6 change (begin; replaces lines 34-39 of the original)
# "L2d-U4a-m3" -> list(variant_form = "U4a", form = "U4", share = 0.5, k = 3L); "L2d-U3" -> list(variant_form = "U3", form = "U3", share = NA, k = NA).
kn_l2d_parse_variant <- function(variant) {
  m <- regmatches(variant, regexec("^L2d-(U0|U2|U3|U4a|U4b)(?:-m([1-4]))?$", variant, perl = TRUE))[[1L]]
  if (length(m) != 3L || !(variant %in% KL2DF$variants)) kn_e2_defect(sprintf("the L2d plug-in does not run variant %s", variant))
  vf <- m[[2L]]
  list(variant_form = vf, form = KL2DC$form_of[[vf]], share = if (vf %in% names(KL2DF$share)) KL2DF$share[[vf]] else NA_real_, k = if (nzchar(m[[3L]])) as.integer(m[[3L]]) else NA_integer_)
}
# L2D-S6 change (end)

kn_l2d_build_info <- function() {
  if (is.null(.kn_l2d_cache$build_sha256)) .kn_l2d_cache$build_sha256 <- kn_l2d_build_sha256()
  list(build_sha256 = .kn_l2d_cache$build_sha256, patch_sha256 = .kn_l2d_patch_sha256)
}

kn_l2d_form_plugin <- function() {
  list(
    name = "karst", kind = "fit", needs_truth = FALSE, variants = KL2DF$variants, packages = "karst", keep_state = TRUE,
    code_files = KL2DF$code_files,
    run = function(input, ctx) kn_l2d_form_run(input, ctx),
    predict = function(state, karyotypes) kn_e2_predict_karst(state, karyotypes)
  )
}

# One row: one fit (and, for a row of purpose L2d-s6-check, its gradient and Laplace checks).   # L2D-S6 change (S1)
kn_l2d_form_run <- function(input, ctx) {
  row <- input$row
  pv <- kn_l2d_parse_variant(row$variant)
  form <- pv$form
  kn_l2d_assert_library()
  binfo <- kn_l2d_build_info()
  purpose <- as.character(row$purpose)
  if (!(purpose %in% KL2DF$purposes)) kn_e2_defect(sprintf("the purpose %s is not one of the stage-6 purposes", purpose))   # L2D-S6 change
  # The gate file is the study's log/gate_l2d_s6_checks.txt; only the tests (KN_L2D_TEST = 1) may name another.   # L2D-S6 change (S1)
  gate_file <- if (identical(Sys.getenv("KN_L2D_TEST"), "1") && nzchar(Sys.getenv("KN_L2D_TEST_GATE"))) Sys.getenv("KN_L2D_TEST_GATE") else file.path(Sys.getenv("KN_STUDY"), KL2DF$gate_file)
  if (purpose %in% KL2DF$gated_purposes && !kn_l2d_gate_ok(gate_file, binfo$build_sha256)) {   # L2D-S6 change
    kn_e2_defect(sprintf("%s is not PASS for build %s: no pilot fit before the checks were read (note 3.1, T7)", KL2DF$gate_file, binfo$build_sha256))
  }
  # Seed route 1 (note 3.4): the seed of a new fit is the stored default fit's, whatever the form.
  key0 <- sprintf("fit|%s|karst|default", row$dataset_id)
  seed0 <- kn_run2_seed(key0)
  if (!identical(as.character(input$seed_key), key0) || !identical(as.integer(input$seed), seed0)) {
    kn_e2_defect(sprintf("the seed key of row %s is %s and its seed %s; the L2d task tables carry key0 = %s (seed %d)", row$row_id,
                         paste(input$seed_key, collapse = ","), paste(input$seed, collapse = ","), key0, seed0))
  }
  sub0 <- kn_e2_subseed(key0, "as_alfak")
  ct <- kn_e2_counts_times(input$train)
  counts <- ct$counts; times <- ct$times
  if (ncol(counts) != 2L) kn_e2_defect("the L2d plug-in runs two-time-point data sets only")
  if (!("seed" %in% names(formals(karst::as_alfak)))) kn_e2_defect("the loaded karst has no as_alfak(seed =)")
  if (!all(c("trend_share", "trend_outside") %in% names(formals(karst::fit_sparse_joint)))) kn_e2_defect("the loaded karst has no fit_sparse_joint(trend_share =, trend_outside =)")   # L2D-S6 change
  p <- length(strsplit(rownames(counts)[[1L]], ".", fixed = TRUE)[[1L]])
  # The start of a mode variant is a function of the number of trend coefficients; its draws are made under their own generator inside the fit's problem and the session's generator is put back.   # L2D-S6 change (S1)
  start <- if (is.na(pv$k)) NULL else kn_l2d_mode_start(row$dataset_id, pv$k, pv$variant_form, kn_l2d_mode_stage(purpose))   # L2D-S6 change
  t_run <- kn_l2d_elapsed()
  set.seed(seed0)
  args <- list(counts, dt = diff(times), beta = input$beta, trend_form = form)
  if (form == "U4") args$trend_share <- pv$share   # L2D-S6 change
  if (!is.null(start)) args$trend_start <- start$trend_start
  fit <- do.call(karst::fit_sparse_joint, args)
  call_info <- list(minobs = KE2$minobs, nboot = KE2$nboot_karst, n0 = KE2$n0, nb = KE2$nb, first_time = times[1L], seed = sub0)
  aa <- list(fit, minobs = call_info$minobs, nboot = call_info$nboot, n0 = call_info$n0, nb = call_info$nb, correct_efflux = TRUE,
             first_time = call_info$first_time, xval = FALSE, seed = sub0)
  out <- tryCatch(do.call(karst::as_alfak, aa), error = function(e) e)
  s <- fit$summary
  dom <- as.character(s$karyotype)
  if (!is.null(s$major)) dom <- c(dom[s$major %in% TRUE], dom[!(s$major %in% TRUE)])      # majors first
  conv <- fit$diagnostics$convergence
  conv_int <- if (is.numeric(conv) && length(conv) == 1L) as.integer(conv) else NA_integer_
  no_map <- inherits(out, "error")
  if (no_map && !grepl("no frequent karyotypes", conditionMessage(out), fixed = TRUE)) stop(out)
  map <- NULL; n_outside <- NA_integer_
  if (!no_map) {
    land <- out$landscape
    pr <- stats::predict(fit, as.character(land$k))
    map <- data.frame(k = as.character(land$k), mean = as.numeric(land$mean), in_domain = as.logical(pr$in_domain)[match(land$k, pr$karyotype)], stringsAsFactors = FALSE)
    Rd <- kn_e2_Rd(counts)
    n_outside <- sum(!(map$k %in% Rd))
    if (n_outside > 0L) kn_e2_defect(sprintf("the karst map has %d karyotype(s) outside R_d", n_outside))
  }
  seconds_fit <- kn_l2d_elapsed() - t_run

  # ---- the post-fit work: its errors are recorded in `post_error`, never turned into a recorded fit error (note 3.5) ----
  t_post <- kn_l2d_elapsed()
  post <- kn_l2d_try(kn_l2d_postfit(fit, form, with_outer_gradient = TRUE, share = pv$share))   # L2D-S6 change
  seconds_post <- kn_l2d_elapsed() - t_post
  post_error <- NA_character_
  l2d_post <- list(joint_objective = NA_real_, inner_gradient_max = NA_real_, outer_gradient = NA_real_, outer_gradient_max = NA_real_, design_sha256 = NA_character_,
                   group = NA_integer_, prior_mean = NA_real_, free_scale = NA, structure_ok = FALSE, structure = NULL)
  checks <- NULL; seconds_checks <- 0
  if (kn_l2d_caught(post)) post_error <- post$message else {
    for (k in intersect(names(post), names(l2d_post))) l2d_post[[k]] <- post[[k]]
    if (identical(purpose, "L2d-s6-check")) {   # L2D-S6 change
      gr <- kn_l2d_try(kn_l2d_gradient_check(fit, post$obj))
      lp <- kn_l2d_try(kn_l2d_laplace_check(fit, l2d_post$inner_gradient_max, post$obj))
      checks <- list(gradient = if (kn_l2d_caught(gr)) list(table = NULL, pass = FALSE, error = gr$message, seconds = 0) else gr,
                     laplace = if (kn_l2d_caught(lp)) NULL else lp)
      if (kn_l2d_caught(lp)) checks$laplace_error <- lp$message
      seconds_checks <- (if (kn_l2d_caught(gr)) 0 else gr$seconds) + (if (kn_l2d_caught(lp)) 0 else lp$seconds[[1L]])
    }
  }
  free_scale <- if (!is.null(post$free_scale)) post$free_scale else KL2DC$free_scale[[form]]
  ls <- as.numeric(fit$posterior$log_scale)
  count_cols <- grep("^count_", names(s), value = TRUE)
  total <- rowSums(as.matrix(s[count_cols]))
  # L2D-S6 change (begin): what the structure of the form and of the data set says (note 12; the counts that step 6.0 and the scorer need)
  tr <- fit$trend
  n_major <- as.integer(fit$diagnostics$n_major)
  lev <- if (form %in% c("U3", "U4")) matrix(as.integer(tr$form_levels), ncol = 2L) else NULL
  n_steps <- if (is.null(lev)) NA_integer_ else as.integer(sum(lev[, 2L] - lev[, 1L]))
  n_trend <- switch(form, U0 = , U2 = 2L * p, U3 = n_steps, U4 = p + n_steps)
  ref_i <- if (form %in% c("U2", "U3", "U4")) as.integer(tr$form_reference) else NULL
  maj <- if (is.null(ref_i)) NULL else as.matrix(tr$major)
  r_is_major <- if (is.null(ref_i)) NA else any(apply(maj, 1L, function(m) all(as.integer(m) == ref_i)))
  one_major_is_r <- if (is.null(ref_i)) NA else n_major == 1L && isTRUE(r_is_major)
  sd_d <- if (form == "U4") exp(ls[[1L]]) else NA_real_; sd_s <- if (form == "U4") exp(ls[[2L]]) else NA_real_
  # L2D-S6 change (end)
  l2d <- list(
    form = form, variant = row$variant, stored_fit_id = kn_run2_fit_id(row$dataset_id, "karst", as.character(row$arm), "default"),
    reference = if (!is.null(ref_i)) paste(ref_i, collapse = ".") else NA_character_,   # L2D-S6 change
    dominant = as.character(s$karyotype)[which.max(total)], centre = as.numeric(fit$trend$centre),
    objective = as.numeric(fit$diagnostics$posterior_objective), objective_nlminb = as.numeric(fit$diagnostics$objective),
    joint_objective = l2d_post$joint_objective, inner_gradient_max = l2d_post$inner_gradient_max,
    outer_gradient = l2d_post$outer_gradient, outer_gradient_max = l2d_post$outer_gradient_max,
    optimiser_message = as.character(fit$diagnostics$message), convergence = conv_int,
    restart = !is.null(fit$diagnostics$posterior_restart), history = as.numeric(fit$diagnostics$history), history_profile = fit$diagnostics$history_profile,
    log_scale = ls, free_scale = as.logical(free_scale),
    # L2D-S6 change (begin): the fields of note 12
    setting = if (form == "U4") pv$variant_form else NA_character_, share_preset = pv$share,
    prior_median_dosage = if (form == "U4") exp(kn_l2d_prior_mean("U4", pv$share)[[1L]]) else NA_real_,
    prior_median_step = if (form == "U4") exp(kn_l2d_prior_mean("U4", pv$share)[[2L]]) else NA_real_,
    scale_trend = if (form == "U4") NA_real_ else exp(ls[[1L]]), scale_dosage = sd_d, scale_step = sd_s,
    total = if (form == "U4") sqrt(sd_d^2 + sd_s^2) else NA_real_, share = if (form == "U4") sd_d^2 / (sd_d^2 + sd_s^2) else NA_real_,
    scale_curvature = if (form == "U0") exp(ls[[2L]]) else NA_real_, scale_residual = exp(ls[[4L]]),
    levels = lev, n_steps = n_steps, n_trend = as.integer(n_trend), n_major = n_major, r_is_major = r_is_major, one_major_is_r = one_major_is_r,
    outside_rule = if (form %in% c("U3", "U4")) tr$form_outside else NA_character_,
    levels_sha256 = if (is.null(lev)) NA_character_ else digest::digest(lev, algo = "sha256"),
    # L2D-S6 change (end)
    design_sha256 = l2d_post$design_sha256, group = l2d_post$group, prior_mean = l2d_post$prior_mean,
    structure_ok = isTRUE(l2d_post$structure_ok), structure = l2d_post$structure,
    start = if (is.null(start)) NULL else c(start$record, list(coef = as.numeric(fit$settings$trend_start$coef))), checks = checks, post_error = post_error,   # L2D-S6 change
    seconds_fit = seconds_fit, seconds_post = seconds_post, seconds_checks = seconds_checks, call = call_info,
    patch_sha256 = binfo$patch_sha256, build_sha256 = binfo$build_sha256
  )
  extra <- list(build = kn_e2_build_info("karst"), as_alfak_seed = sub0, as_alfak_seed_arg = TRUE, fit_seed = seed0,
                rng = if (no_map || is.null(out$rng)) NULL else out$rng[intersect(names(out$rng), c("seed", "kind", "xval_seed"))],
                nboot = KE2$nboot_karst, n0 = KE2$n0, nb = KE2$nb, series = NA_character_,
                map_outside_Rd = n_outside, n_map = if (no_map) 0L else nrow(map), n_domain = length(dom),
                convergence_raw = paste(format(conv), collapse = " "), patch_sha256 = binfo$patch_sha256, build_sha256 = binfo$build_sha256, l2d = l2d)
  if (no_map) {
    # as E2: the fit succeeded; with no karyotype of minobs cells there is no alfak-format map (RECORD_SPEC 10)
    extra$no_map <- TRUE
    return(list(status = "ok", convergence = conv_int, minobs = KE2$minobs,
                minobs_source = sprintf("fixed %d (as_alfak minobs; no karyotype reached it: no map)", KE2$minobs),
                map = NULL, no_map_reason = conditionMessage(out), domain = dom, state = list(method = "karst", fit = fit), extra = extra))
  }
  list(status = "ok", convergence = conv_int, minobs = KE2$minobs, minobs_source = sprintf("fixed %d (as_alfak minobs; one value for map and prediction)", KE2$minobs),
       map = map, domain = dom, state = list(method = "karst", fit = fit), extra = extra)
}

kn_run2_register(kn_l2d_form_plugin())
