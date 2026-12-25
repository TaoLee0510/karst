# Ver2 (fix round L2D_3.3_fix after audit log/L2D_3.4b.md; the audited file R/kn_l2d_form_plugins.R is unchanged): finding 4: the outer gradient is computed for every new fit; sources R/kn_l2d_form_checks_Ver2.R.
# kn_l2d_form_plugins_Ver2.R -- registers the L2d form plug-in (stage 3 of line L2d, step 3.3; design/D2d_PLUGIN_r2.md, sha256
# 6f988ffe8bfd6174328e1e2b18452fab30978295c692141301b667d69a6966b5, section 3).
# This is the file KN_RUN2_PLUGINS names for every L2d fit array (identity, checks, modes, pilot):
#   fit: karst   the 15 variants of KL2DF$variants: L2d-U0, L2d-U1, L2d-U2 and, for the mode check, L2d-<form>-m1 .. -m4
# It sources R/kn_e2_plugins.R as it is (E2's helpers and plug-ins), then R/kn_l2d_form_checks_Ver2.R, and registers the L2d plug-in under
# the same key "fit|karst", in place of E2's, as R/kn_d5_plugins.R does for the earlier trend stage.
# Library: lib_l2d_form (the package at db9893c1 plus R/kn_l2d_form.patch; DESCRIPTION field KnL2dBuild = form1) first in R_LIBS. The plug-in
# stops on any other karst, and for a row of purpose L2d-s3-pilot unless log/gate_l2d_s3_checks.txt reads PASS for the loaded build.
# Environment of every L2d fit array (hpc/l2d_form_array_task_Ver2.sh): KN_RUN2_PLUGINS = R/kn_l2d_form_plugins_Ver2.R, KN_RUN2_METHOD = karst,
#   KN_RUN2_KIND = fit, KN_RUN2_OUT = <results_hpc/l2d/<label>>, KN_RUN2_NODES = stage 2's node folder, KN_RUN2_REQUIRE_NODES = 1.
# The call is E2's (R/kn_e2_fit.R kn_e2_run_karst) with `trend_form` added and nothing else changed; the seed is the stored default fit's
# (route 1 of note 3.4: the task tables carry the key fit|<data set>|karst|default; the plug-in asserts it).
# Rules (PLAN_Ver5 section 5): this file reads no data set, population or fit; the runner hands them over through `input`. The files
# it hashes are code and library files.

.kn_l2d_r <- file.path(Sys.getenv("KN_STUDY"), "R")
source(file.path(.kn_l2d_r, "kn_e2_plugins.R"))          # E2: kn_e2_counts_times, kn_e2_Rd, kn_e2_defect, kn_e2_subseed, KE2, kn_e2_build_info, kn_e2_predict_karst
source(file.path(.kn_l2d_r, "kn_l2d_form_checks_Ver2.R"))     # KL2DC, the checks, the start of a mode variant

KL2DF <- list(
  version = "L2d form plug-in Ver1 (design/D2d_PLUGIN_r2.md 6f988ffe)",
  variants = c("L2d-U0", "L2d-U1", "L2d-U2",
               paste0("L2d-U0-m", 1:4), paste0("L2d-U1-m", 1:4), paste0("L2d-U2-m", 1:4)),
  purposes = c("L2d-s3-check", "L2d-s3-modes", "L2d-s3-pilot"),
  gate_file = file.path("log", "gate_l2d_s3_checks.txt"),
  code_files = c("R/kn_l2d_form_plugins_Ver2.R", "R/kn_l2d_form_checks_Ver2.R", "R/kn_l2d_form.patch", "R/kn_e2_plugins.R", "R/kn_e2_lib.R", "R/kn_e2_fit.R",
                 "R/kn_e2_forecast.R", "R/kn_run2_truth_lib.R")
)
# The patch's hash is taken here, while the file is sourced (before the runner starts the split guard).
.kn_l2d_patch_sha256 <- digest::digest(file = file.path(.kn_l2d_r, "kn_l2d_form.patch"), algo = "sha256")
.kn_l2d_cache <- new.env(parent = emptyenv())

# "L2d-U2-m3" -> list(form = "U2", k = 3L); "L2d-U1" -> list(form = "U1", k = NA).
kn_l2d_parse_variant <- function(variant) {
  m <- regmatches(variant, regexec("^L2d-(U[012])(?:-m([1-4]))?$", variant, perl = TRUE))[[1L]]
  if (length(m) != 3L) kn_e2_defect(sprintf("the L2d plug-in does not run variant %s", variant))
  list(form = m[[2L]], k = if (nzchar(m[[3L]])) as.integer(m[[3L]]) else NA_integer_)
}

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

# One row: one fit (and, for a row of purpose L2d-s3-check, its gradient and Laplace checks).
kn_l2d_form_run <- function(input, ctx) {
  row <- input$row
  pv <- kn_l2d_parse_variant(row$variant)
  form <- pv$form
  kn_l2d_assert_library()
  binfo <- kn_l2d_build_info()
  purpose <- as.character(row$purpose)
  # The gate file is the study's log/gate_l2d_s3_checks.txt; only the tests (KN_L2D_TEST = 1) may name another.
  gate_file <- if (identical(Sys.getenv("KN_L2D_TEST"), "1") && nzchar(Sys.getenv("KN_L2D_TEST_GATE"))) Sys.getenv("KN_L2D_TEST_GATE") else file.path(Sys.getenv("KN_STUDY"), KL2DF$gate_file)
  if (identical(purpose, "L2d-s3-pilot") && !kn_l2d_gate_ok(gate_file, binfo$build_sha256)) {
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
  p <- length(strsplit(rownames(counts)[[1L]], ".", fixed = TRUE)[[1L]])
  # The start of a mode variant is drawn first, under its own generator; the session's generator is put back before set.seed(seed0).
  start <- if (is.na(pv$k)) NULL else kn_l2d_mode_start(row$dataset_id, pv$k, form, p)
  t_run <- kn_l2d_elapsed()
  set.seed(seed0)
  args <- list(counts, dt = diff(times), beta = input$beta, trend_form = form)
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
  post <- kn_l2d_try(kn_l2d_postfit(fit, form, with_outer_gradient = TRUE))
  seconds_post <- kn_l2d_elapsed() - t_post
  post_error <- NA_character_
  l2d_post <- list(joint_objective = NA_real_, inner_gradient_max = NA_real_, outer_gradient = NA_real_, outer_gradient_max = NA_real_, design_sha256 = NA_character_,
                   group = NA_integer_, prior_mean = NA_real_, free_scale = NA, structure_ok = FALSE, structure = NULL)
  checks <- NULL; seconds_checks <- 0
  if (kn_l2d_caught(post)) post_error <- post$message else {
    for (k in intersect(names(post), names(l2d_post))) l2d_post[[k]] <- post[[k]]
    if (identical(purpose, "L2d-s3-check")) {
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
  l2d <- list(
    form = form, variant = row$variant, stored_fit_id = kn_run2_fit_id(row$dataset_id, "karst", as.character(row$arm), "default"),
    reference = if (form == "U2") paste(fit$trend$form_reference, collapse = ".") else NA_character_,
    dominant = as.character(s$karyotype)[which.max(total)], centre = as.numeric(fit$trend$centre),
    objective = as.numeric(fit$diagnostics$posterior_objective), objective_nlminb = as.numeric(fit$diagnostics$objective),
    joint_objective = l2d_post$joint_objective, inner_gradient_max = l2d_post$inner_gradient_max,
    outer_gradient = l2d_post$outer_gradient, outer_gradient_max = l2d_post$outer_gradient_max,
    optimiser_message = as.character(fit$diagnostics$message), convergence = conv_int,
    restart = !is.null(fit$diagnostics$posterior_restart), history = as.numeric(fit$diagnostics$history), history_profile = fit$diagnostics$history_profile,
    log_scale = ls, free_scale = as.logical(free_scale),
    scale_trend = exp(ls[[1L]]), scale_curvature = if (form == "U0") exp(ls[[2L]]) else NA_real_, scale_residual = exp(ls[[4L]]),
    design_sha256 = l2d_post$design_sha256, group = l2d_post$group, prior_mean = l2d_post$prior_mean,
    structure_ok = isTRUE(l2d_post$structure_ok), structure = l2d_post$structure,
    start = if (is.null(start)) NULL else start$record, checks = checks, post_error = post_error,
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
