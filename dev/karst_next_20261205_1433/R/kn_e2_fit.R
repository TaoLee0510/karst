# kn_e2_fit.R -- the fit plug-ins of stage 2: karst, alfak-dev, alfak-main (kind "fit", variant "default"; step E2).
#
# Interface: R/kn_run2_lib.R section 5 and design/RECORD_SPEC.md 4. run(input, ctx) fits and returns the map on R_d at the
# absolute level; predict(state, karyotypes) is called by the runner afterwards with the node labels only (D1 3.0).
# This file reads no data set, population or fit; the only files it reads are the ones the alfak builds write into the
# runner's own temporary folder (ctx$tmp), through kn_e2_read_alfak() of R/kn_e2_lib.R.
#
# Call forms are those of the rc round (see R/kn_e2_lib.R [L1]):
#   karst        karst::fit_sparse_joint(counts, dt = diff(times), beta = <row's beta>[, series = "anchored" with more than two
#                time points]) then karst::as_alfak(fit, minobs = 10, nboot = 500, n0 = 5e4, nb = 2e6, correct_efflux = TRUE,
#                first_time = times[1], xval = FALSE[, seed = <sub-seed>]); the map is as_alfak()'s `landscape` (k, mean).
#                xval = FALSE: the cross-validation does not enter the landscape.
#   alfak-dev    alfakR::alfak(yi, dir, passage_times = NULL, minobs = 10, nboot = 45, n0, nb, pm = <beta>, correct_efflux = TRUE,
#                landscape_data_output = TRUE)  (alfakR f93b2d2 in the image)
#   alfak-main   alfakR::alfak(yi, dir, times, minobs = 10, nboot = 45, n0, nb, pm = <beta>)  (alfakR 4ad82b0, the paper's call S02)
# Seeds: the runner gives one seed from the key fit|<data set id>|<method>|<variant>; it seeds the fit (set.seed before the
# fit); a sub-seed (key + "|as_alfak" or "|krig") seeds as_alfak(seed =) or alfak-main's kriging bootstrap. Both are recorded.
# Libraries: R_LIBS decides which build is loaded (alfak-main: the 4ad82b0 library first). The plug-in checks the signature of
# alfakR::alfak against the build it should be and stops (a defect) if it is the other one.

kn_e2_fit_plugin <- function(method) {
  stopifnot(method %in% c("karst", "alfak-dev", "alfak-main"))
  list(
    name = method, kind = "fit", needs_truth = FALSE, variants = "default",
    packages = switch(method, karst = "karst", `alfak-dev` = "alfakR", `alfak-main` = c("alfakR", "fields")),
    code_files = c("R/kn_e2_plugins.R", "R/kn_e2_lib.R", "R/kn_e2_fit.R", "R/kn_run2_truth_lib.R"),
    run = function(input, ctx) if (method == "karst") kn_e2_run_karst(input, ctx) else kn_e2_run_alfak(method, input, ctx),
    predict = function(state, karyotypes) if (state$method == "karst") kn_e2_predict_karst(state, karyotypes) else kn_e2_predict_alfak(state, karyotypes)
  )
}

kn_e2_counts_times <- function(train) {
  counts <- as.matrix(train$counts)
  storage.mode(counts) <- "double"
  list(counts = counts, times = as.numeric(colnames(counts)))
}

kn_e2_run_karst <- function(input, ctx) {
  ct <- kn_e2_counts_times(input$train)
  counts <- ct$counts; times <- ct$times
  seed <- input$seed; sub <- kn_e2_subseed(input$seed_key, "as_alfak")
  set.seed(seed)
  args <- list(counts, dt = diff(times), beta = input$beta)
  if (ncol(counts) > 2L) args$series <- "anchored"                                 # the default of the rc round
  fit <- do.call(karst::fit_sparse_joint, args)
  has_seed <- "seed" %in% names(formals(karst::as_alfak))                           # db9893c (1.1.4 rc2) has it, 50e5889 not
  aa <- list(fit, minobs = KE2$minobs, nboot = KE2$nboot_karst, n0 = KE2$n0, nb = KE2$nb, correct_efflux = TRUE,
             first_time = times[1L], xval = FALSE)
  if (has_seed) aa$seed <- sub else set.seed(sub)
  out <- tryCatch(do.call(karst::as_alfak, aa), error = function(e) e)
  if (inherits(out, "error")) {
    # Tao 2026-12-12 (E3 F4, RECORD_SPEC 10): the fit succeeded; with no karyotype of minobs cells there is no alfak-format map.
    # A scored fit: status ok, map NULL, the reason, and the state predict() needs.
    if (!grepl("no frequent karyotypes", conditionMessage(out), fixed = TRUE)) stop(out)
    dom0 <- as.character(fit$summary$karyotype)
    if (!is.null(fit$summary$major)) dom0 <- c(dom0[fit$summary$major %in% TRUE], dom0[!(fit$summary$major %in% TRUE)])
    conv0 <- fit$diagnostics$convergence
    return(list(status = "ok", convergence = if (is.numeric(conv0) && length(conv0) == 1L) as.integer(conv0) else NA_integer_,
                minobs = KE2$minobs, minobs_source = sprintf("fixed %d (as_alfak minobs; no karyotype reached it: no map)", KE2$minobs),
                map = NULL, no_map_reason = conditionMessage(out), domain = dom0, state = list(method = "karst", fit = fit),
                extra = list(build = kn_e2_build_info("karst"), as_alfak_seed = sub, as_alfak_seed_arg = has_seed, fit_seed = seed,
                             nboot = KE2$nboot_karst, n0 = KE2$n0, nb = KE2$nb, series = if (ncol(counts) > 2L) "anchored" else NA_character_,
                             n_domain = length(dom0), no_map = TRUE)))
  }
  land <- out$landscape
  pr <- stats::predict(fit, as.character(land$k))
  map <- data.frame(k = as.character(land$k), mean = as.numeric(land$mean), in_domain = as.logical(pr$in_domain)[match(land$k, pr$karyotype)],
                    stringsAsFactors = FALSE)
  s <- fit$summary
  dom <- as.character(s$karyotype)
  if (!is.null(s$major)) dom <- c(dom[s$major %in% TRUE], dom[!(s$major %in% TRUE)])   # majors first
  conv <- fit$diagnostics$convergence
  Rd <- kn_e2_Rd(counts)
  if (any(!(map$k %in% Rd))) kn_e2_defect(sprintf("the karst map has %d karyotype(s) outside R_d (E1 1.1; the target record's U would miss them)", sum(!(map$k %in% Rd))))
  list(status = "ok", convergence = if (is.numeric(conv) && length(conv) == 1L) as.integer(conv) else NA_integer_,
       minobs = KE2$minobs, minobs_source = sprintf("fixed %d (as_alfak minobs; one value for map and prediction)", KE2$minobs),
       map = map, domain = dom, state = list(method = "karst", fit = fit),
       extra = list(build = kn_e2_build_info("karst"), as_alfak_seed = sub, as_alfak_seed_arg = has_seed, fit_seed = seed,
                    rng = if (is.null(out$rng)) NULL else out$rng[intersect(names(out$rng), c("seed", "kind", "xval_seed"))],
                    nboot = KE2$nboot_karst, n0 = KE2$n0, nb = KE2$nb, series = if (ncol(counts) > 2L) "anchored" else NA_character_,
                    map_outside_Rd = sum(!(map$k %in% Rd)), n_map = nrow(map), n_domain = length(dom),
                    convergence_raw = paste(format(conv), collapse = " ")))
}

kn_e2_predict_karst <- function(state, karyotypes) {
  p <- stats::predict(state$fit, karyotypes)
  data.frame(karyotype = p$karyotype, fitness = p$relative_fitness, sd = p$relative_sd, sd_model = p$relative_sd_model,
             in_domain = as.logical(p$in_domain), stringsAsFactors = FALSE)
}

kn_e2_run_alfak <- function(method, input, ctx) {
  ct <- kn_e2_counts_times(input$train)
  counts <- ct$counts; times <- ct$times
  fm <- names(formals(alfakR::alfak))
  # the build must be the one the plug-in's name says (alfak-main 4ad82b0 has no correct_efflux and no kriging output)
  if (method == "alfak-dev" && !all(c("correct_efflux", "landscape_data_output") %in% fm)) kn_e2_defect("alfak-dev needs alfakR f93b2d2 (correct_efflux, landscape_data_output); the loaded alfakR lacks them")
  if (method == "alfak-main" && any(c("correct_efflux", "landscape_data_output") %in% fm)) kn_e2_defect("alfak-main needs alfakR 4ad82b0; the loaded alfakR is a newer build (put the alfak-main library first in R_LIBS)")
  seed <- input$seed
  dir <- file.path(ctx$tmp, "alfak")
  yi <- list(x = data.frame(counts, check.names = FALSE), dt = 1)
  set.seed(seed)
  if (method == "alfak-dev") {
    alfakR::alfak(yi, dir, passage_times = NULL, minobs = KE2$minobs, nboot = KE2$nboot_alfak, n0 = KE2$n0, nb = KE2$nb, pm = input$beta,
                  correct_efflux = TRUE, landscape_data_output = TRUE)
  } else {
    alfakR::alfak(yi, dir, times, minobs = KE2$minobs, nboot = KE2$nboot_alfak, n0 = KE2$n0, nb = KE2$nb, pm = input$beta)
  }
  rd <- kn_e2_read_alfak(dir, method)
  ls <- rd$landscape
  map <- data.frame(k = as.character(ls$k), mean = as.numeric(ls$mean), fq = as.logical(ls$fq), nn = as.logical(ls$nn), source = "table",
                    stringsAsFactors = FALSE)
  Rd <- kn_e2_Rd(counts)
  if (any(!(map$k %in% Rd))) kn_e2_defect(sprintf("the %s map has %d karyotype(s) outside R_d (E1 1.1; the target record's U would miss them)", method, sum(!(map$k %in% Rd))))
  list(status = "ok", convergence = NA_integer_, minobs = KE2$minobs,
       minobs_source = sprintf("fixed %d (alfak minobs; the table and the kriging come from this one fit)", KE2$minobs),
       map = map, domain = NULL,
       state = list(method = method, landscape = ls, krig = rd$krig, fq_boot = rd$fq_boot, krig_seed = kn_e2_subseed(input$seed_key, "krig")),
       extra = list(build = kn_e2_build_info("alfakR"), fit_seed = seed, krig_seed = if (method == "alfak-main") kn_e2_subseed(input$seed_key, "krig") else NA_integer_,
                    nboot = KE2$nboot_alfak, n0 = KE2$n0, nb = KE2$nb,
                    kriging = if (method == "alfak-dev") "the build's own kriging object (landscape_data_output = TRUE)" else
                      "reconstructed from bootstrap_res.Rds with the body of fitKrig() (alfakR 4ad82b0 keeps no kriging object)",
                    map_outside_Rd = sum(!(map$k %in% Rd)), n_map = nrow(map), n_fq = sum(map$fq), n_nn = sum(map$nn)))
}

# Value at each node: the landscape table where it has a finite mean, else the kriging (source "kriging" for alfak-dev's own object,
# "kriging_reconstructed" for alfak-main's reconstruction), else none (NA, source NA).
# `sd` is the table's sd; a kriged value has none (NA).
kn_e2_predict_alfak <- function(state, karyotypes) {
  ls <- state$landscape
  idx <- match(karyotypes, as.character(ls$k))
  fit <- as.numeric(ls$mean)[idx]; sd <- as.numeric(ls$sd)[idx]
  source <- ifelse(is.finite(fit), "table", NA_character_)
  miss <- which(!is.finite(fit))
  if (length(miss)) {
    kmat <- do.call(rbind, lapply(strsplit(karyotypes[miss], ".", fixed = TRUE), as.numeric))
    kv <- if (state$method == "alfak-dev") {
      if (is.null(state$krig)) rep(NA_real_, length(miss)) else as.numeric(stats::predict(state$krig, kmat))
    } else kn_e2_krig_main_predict(state$fq_boot, kmat, KE2$nboot_alfak, state$krig_seed)
    ok <- is.finite(kv)
    fit[miss] <- ifelse(ok, kv, NA_real_); sd[miss] <- NA_real_
    # alfak-dev's own kriging object is "kriging"; alfak-main keeps none and its values are a reconstruction (E3 F6):
    # "kriging_reconstructed", used in no deciding statistic of stage 2 (Tao, E3 Q3); maps hold table rows only.
    source[miss] <- ifelse(ok, if (state$method == "alfak-dev") "kriging" else "kriging_reconstructed", NA_character_)
  }
  data.frame(karyotype = karyotypes, fitness = fit, sd = sd, sd_model = NA_real_, source = source, minobs = KE2$minobs, stringsAsFactors = FALSE)
}
