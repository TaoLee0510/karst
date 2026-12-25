# L2D-A4o fix1: Ver2 of kn_l2d_a4o_plugins.R (sha256 f4f4ee9d7e57d4eec5153e289d97ff1834e6108a3074d038d960327d2581a7c8), step L2D_A4_1.2a_fix after the audit log/L2D_A4_1.3a.md; every change against it is marked `L2D-A4o fix1` (one line, or a block).
# L2D-A4o change (begin; replaces lines 1-23 of the original)
# kn_l2d_a4o_plugins_Ver2.R -- registers the fit plug-in of forms U1, U3, U4a and U4b on the study's own landscapes (line L2d, PLAN_L2d_AMENDMENT_4_r4.md (sha256 e94b702674d092046305d21fe17967eac7b1c42a19e748566e5eefcca1a073b5), step 1.2 part a).   # L2D-A4o fix1
# A MARKED COPY of R/kn_l2d_s6_plugins_Ver2.R (sha256 8404e74f795df77f60fed8846f951bd69ece3806b34b9cd51f2111288953843e).
# Every change is marked `L2D-A4o change` (one line, or a block between `L2D-A4o change (begin ...)` and `L2D-A4o change (end)`); every other line is the original's.
# This is the file KN_RUN2_PLUGINS names for the two karst fit arrays of stage 1 of amendment 4: fit karst, variants L2d-U1, L2d-U3, L2d-U4a, L2d-U4b; purposes L2d-a4o-first (the pilot rows of stages 3 and 6)
# and L2d-a4o-rest (the other rows; needs log/gate_l2d_a4_own_fits.txt). Library: lib_l2d_form3 (KnL2dBuild = form3) first in R_LIBS, for U1 too.
# U1 is added from R/kn_l2d_form_plugins_Ver2.R (stage 3's plug-in, sha256 4025969a16f089e386f838d3ec081311842358162712d139a2e4476c236ccc65). Its settings are stage 3's: the call is
# fit_sparse_joint(counts, dt, beta, trend_form = "U1") with no share, the as_alfak call and the seed route are stage 3's (E2's), and in R/kn_l2d_form3.patch U1 has the design, groups, free scales and prior
# means of R/kn_l2d_form.patch (design 1, dx, dx^2, shell; groups 0, 1 (2p times), 4; free TRUE FALSE FALSE TRUE; prior means log(0.01) four times). The structure check of every record asserts these values.
# Rules (PLAN_Ver5 section 5): this file reads no data set, population or fit; the runner hands them over through `input`. The files it hashes are code and library files.

.kn_l2d_r <- file.path(Sys.getenv("KN_STUDY"), "R")
source(file.path(.kn_l2d_r, "kn_e2_plugins.R"))          # E2: kn_e2_counts_times, kn_e2_Rd, kn_e2_defect, kn_e2_subseed, KE2, kn_e2_build_info, kn_e2_predict_karst
source(file.path(.kn_l2d_r, "kn_l2d_a4o_checks_Ver2.R"))      # KL2DC, the structure check, the post-fit values   # L2D-A4o fix1
# L2D-A4o change (end)

# L2D-A4o change (begin; replaces lines 25-37 of the original)
KL2DF <- list(
  version = "L2d a4 own fit plug-in Ver1 (PLAN_L2d_AMENDMENT_4_r4 e94b7026)",
  variants = c("L2d-U1", "L2d-U3", "L2d-U4a", "L2d-U4b"),
  purposes = c("L2d-a4o-first", "L2d-a4o-rest"),
  gated_purposes = c("L2d-a4o-rest"),
  gate_file = file.path("log", "gate_l2d_a4_own_fits.txt"),
  share = c(U4a = 0.5, U4b = 0.1),                                                          # as stage 6: constants of the plug-in
  code_files = c("R/kn_l2d_a4o_plugins_Ver2.R", "R/kn_l2d_a4o_checks_Ver2.R", "R/kn_l2d_form3.patch", "R/kn_e2_plugins.R", "R/kn_e2_lib.R", "R/kn_e2_fit.R",   # L2D-A4o fix1
                 "R/kn_e2_forecast.R", "R/kn_run2_truth_lib.R")
)
# L2D-A4o change (end)
# The patch's hash is taken here, while the file is sourced (before the runner starts the split guard).
.kn_l2d_patch_sha256 <- digest::digest(file = file.path(.kn_l2d_r, "kn_l2d_form3.patch"), algo = "sha256")   # L2D-S6 change
.kn_l2d_cache <- new.env(parent = emptyenv())

# L2D-A4o change (begin; replaces lines 42-50 of the original)
# "L2d-U4a" -> list(variant_form = "U4a", form = "U4", share = 0.5, k = NA); no mode variant here.
kn_l2d_parse_variant <- function(variant) {
  m <- regmatches(variant, regexec("^L2d-(U1|U3|U4a|U4b)$", variant))[[1L]]
  if (length(m) != 2L || !(variant %in% KL2DF$variants)) kn_e2_defect(sprintf("the L2d plug-in does not run variant %s", variant))
  vf <- m[[2L]]
  list(variant_form = vf, form = KL2DC$form_of[[vf]], share = if (vf %in% names(KL2DF$share)) KL2DF$share[[vf]] else NA_real_, k = NA_integer_)
}
# L2D-A4o change (end)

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
# L2D-A4o change (begin; replaces lines 74-79 of the original)
  if (!(purpose %in% KL2DF$purposes)) kn_e2_defect(sprintf("the purpose %s is not one of the purposes of stage 1 of amendment 4", purpose))
  # The gate file is the study's log/gate_l2d_a4_own_fits.txt; only the tests (KN_L2D_TEST = 1) may name another.
  gate_file <- if (identical(Sys.getenv("KN_L2D_TEST"), "1") && nzchar(Sys.getenv("KN_L2D_TEST_GATE"))) Sys.getenv("KN_L2D_TEST_GATE") else file.path(Sys.getenv("KN_STUDY"), KL2DF$gate_file)
  if (purpose %in% KL2DF$gated_purposes && !kn_l2d_gate_ok(gate_file, binfo$build_sha256)) {
    kn_e2_defect(sprintf("%s is not PASS for build %s: no fit of the second array before the carry-over was read (amendment 4, step 1.4)", KL2DF$gate_file, binfo$build_sha256))
  }
# L2D-A4o change (end)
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
# L2D-A4o change (begin; replaces lines 94-95 of the original)
  start <- NULL   # no mode starts in stage 1
# L2D-A4o change (end)
  t_run <- kn_l2d_elapsed()
  set.seed(seed0)
  args <- list(counts, dt = diff(times), beta = input$beta, trend_form = form)
  if (form == "U4") args$trend_share <- pv$share   # L2D-S6 change
# L2D-A4o change: lines 100-100 of the original left out (the start of a mode variant)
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
# L2D-A4o change: lines 134-141 of the original left out (the gradient and Laplace checks of the check set)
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
  n_trend <- switch(form, U0 = , U1 = , U2 = 2L * p, U3 = n_steps, U4 = p + n_steps)   # L2D-A4o change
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
