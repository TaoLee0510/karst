# kn_l2d_m1_engine_Ver2.R (fix round L2D_M1.7_fix of kn_l2d_m1_engine.R, unchanged) -- the forecast task of stage M1 of line L2d, a missegregation rate per chromosome (step M1.7; design/D2d_RATE_M1_r2.md,
# sha256 efaa61a24e1906a48a89fdd30aa8bb816521db1933a05700bbee714e0e38568c, sections 3.7 E1 to E8, 3.8, 4.2 F3, 4.3).
# This is the file KN_RUN2_PLUGINS names for the forecast arrays of stage M1 (kind "forecast"; methods karst, ref_true_landscape, ref_neutral):
#   karst               the map of the fit named by the row, propagated by the engine at the ENGINE rule of the row (`engine_rule_id`); the row's `arm` is
#                       "f-<fit rule>_e-<engine rule>", variant "none"; fit and engine rule may differ (a crossing)
#   ref_true_landscape  the true landscape on the reference set, propagated at the population's true rule and own mean rate (E8); writes the target record
#   ref_neutral         the start-weighted true fitness f0 on the reference set, propagated at the true rule (E8)
# The engine: alfakR f93b2d2 plus R/kn_l2d_m1_engine_Ver2.patch (route E-b), built into lib_l2d_engine (hpc/l2d_m1_build_Ver2.sh engine). The patch adds ONE argument,
# `p_chr` of predict_evo / run_abm_simulation (and `beta_chr` of run_karyotype_abm): 22 rates, one per chromosome; with no argument the old path runs, draw for
# draw. `misseg_path` ("scalar" or "chr") is carried on the result of predict_evo as an attribute (E3). The wrapper below is E2's kn_e2_engine (R/kn_e2_forecast.R
# lines 22 to 68, not edited, copied here) with the one call changed:
#   * with a rule: p_chr = kn_l2d_beta_chr(beta, w), w from the frozen weights table by rule id, ALSO under `wuni` (the 22 equal rates); it stops (a defect) when a
#     replicate's misseg_path is not "chr";
#   * without a rule: nothing is passed (today's path); it stops when misseg_path is not "scalar". Used by gate 7.
# Same start, same settings (KE2$abm), same seeds rule, same replicate mean (kn_e2_replicate_mean) and same outcome texts as kn_e2_engine.
# Build check (E7): the loaded alfakR must hold the marker object `kn_l2d_engine_patch` (value below), predict_evo must have `p_chr`, and, outside tests
# (KN_L2D_TEST = 1), it must come from lib_l2d_engine under the study folder. kn_e2_check_engine_build() looks only at two arguments of alfak() and would accept it;
# it is not edited and not used.
# Records (note 4.3): the runner writes a fixed set of top-level fields and a plug-in cannot add one; the three rule names are in `extra$l2d_rate`
# (rate_rule_own, rate_rule_fit (NA for a reference), rate_rule_engine); `engine` carries beta_chr, misseg_path, patch_sha256, build_sha256 as the note asks.
# Rules (PLAN_Ver5 section 5): this file reads no data set, population or fit itself; they come through the runner (ctx, input).

.kn_l2d_eng_r <- file.path(Sys.getenv("KN_STUDY"), "R")
# kn_l2d_rate_plugins_Ver2.R holds the rate function and the frozen weights (W2, W3). Its stop of a wrong file now fires only when that file itself is the one
# KN_RUN2_PLUGINS names for a forecast array (audit finding 4), so it is sourced here as it is: no environment variable is changed, nothing is passed around. (It registers the
# fit plug-in "karst", which no forecast array uses.)
source(file.path(.kn_l2d_eng_r, "kn_l2d_rate_plugins_Ver2.R"))
# the true-landscape references need the simulator code and library, loaded while this file is sourced (before the runner's second guard installation, rule 1);
# kn_e2_plugins.R has already done it for a reference array (it sees KN_RUN2_KIND = forecast now); this call returns at once then
if (identical(Sys.getenv("KN_RUN2_KIND"), "forecast") && Sys.getenv("KN_RUN2_METHOD") %in% KR2$references) kn_e2_load_sim()

KL2DE <- list(
  version = "L2d M1 engine Ver2 (design/D2d_RATE_M1_r2.md efaa61a2)",
  note_sha256 = "efaa61a24e1906a48a89fdd30aa8bb816521db1933a05700bbee714e0e38568c",
  marker = "kn_l2d_engine_patch", marker_value = "D2d_RATE_M1_r2 engine2",      # the object the patch adds to the alfakR namespace (E7)
  library_dir = "lib_l2d_engine",                                                 # folder name of the engine library under the study folder
  patch_file = file.path("R", "kn_l2d_m1_engine_Ver2.patch"),
  n_chr = 22L, mean_tol = 1e-14,
  code_files = c("R/kn_l2d_m1_engine_Ver2.R", "R/kn_l2d_m1_engine_Ver2.patch", "R/kn_l2d_rate_plugins_Ver2.R", "R/kn_e2_plugins.R", "R/kn_e2_lib.R", "R/kn_e2_fit.R", "R/kn_e2_forecast.R",
                 "R/kn_run2_truth_lib.R", "R/kn_tables_lib.R"),
  ref_code_files = c("landscape/code/sim/sim_api.R", "landscape/code/sim/landscape/kn_landscape.R", "landscape/code/sim/landscape/landscape.R")
)
KL2DE$patch_sha256 <- digest::digest(file = file.path(.kn_l2d_eng_r, "kn_l2d_m1_engine_Ver2.patch"), algo = "sha256")
.kn_l2d_eng_cache <- new.env(parent = emptyenv())

# ---- 1. The build (E7) --------------------------------------------------------------------------------------------------------------------------
kn_l2d_m1_engine_fail <- function(msg) kn_l2d_rate_fail(msg, class = "kn_l2d_engine_mismatch")

# Stops (class kn_l2d_engine_mismatch, a runner defect: exit 1) unless the loaded alfakR is the engine library (marker and value, `p_chr`, folder).
kn_l2d_m1_engine_check_build <- function(study = Sys.getenv("KN_STUDY")) {
  ns <- tryCatch(asNamespace("alfakR"), error = function(e) NULL)
  if (is.null(ns) || !exists(KL2DE$marker, envir = ns, inherits = FALSE))
    kn_l2d_m1_engine_fail(sprintf("the loaded alfakR holds no %s: it is not the engine library (put %s first in R_LIBS)", KL2DE$marker, KL2DE$library_dir))
  if (!identical(get(KL2DE$marker, envir = ns, inherits = FALSE), KL2DE$marker_value))
    kn_l2d_m1_engine_fail(sprintf("the marker %s of the loaded alfakR is not %s", KL2DE$marker, KL2DE$marker_value))
  if (!("p_chr" %in% names(formals(get("predict_evo", envir = ns))))) kn_l2d_m1_engine_fail("predict_evo of the loaded alfakR has no argument p_chr")
  fm <- names(formals(get("alfak", envir = ns)))
  if (!all(c("correct_efflux", "landscape_data_output") %in% fm)) kn_l2d_m1_engine_fail("the engine must be alfak-dev's alfakR (f93b2d2): alfak() lacks correct_efflux or landscape_data_output")
  lib <- dirname(system.file(package = "alfakR"))
  if (!identical(Sys.getenv("KN_L2D_TEST"), "1")) {
    ok <- identical(basename(lib), KL2DE$library_dir) && nzchar(study) &&
      startsWith(normalizePath(lib, mustWork = FALSE), paste0(normalizePath(study, mustWork = FALSE), "/"))
    if (!ok) kn_l2d_m1_engine_fail(sprintf("alfakR was loaded from %s, not from %s under the study folder", lib, KL2DE$library_dir))
  }
  invisible(TRUE)
}

# sha256 of the lines "<sha256>  <path>" of DESCRIPTION, R/alfakR.rdb, R/alfakR.rdx and libs/alfakR.so (sorted in the C locale): the recipe of the rate library's
# build hash (kn_l2d_rate_build_sha256) and of hpc/alfak_build_github.sh's library hash.
kn_l2d_m1_engine_build_sha256 <- function(pkg_dir = dirname(system.file("DESCRIPTION", package = "alfakR"))) {
  rel <- c("DESCRIPTION", "R/alfakR.rdb", "R/alfakR.rdx", "libs/alfakR.so")
  rel <- rel[order(rel, method = "radix")]
  f <- file.path(pkg_dir, rel)
  if (!all(file.exists(f))) stop("the installed alfakR lacks: ", paste(rel[!file.exists(f)], collapse = ", "), call. = FALSE)
  lines <- paste0(vapply(f, function(p) digest::digest(file = p, algo = "sha256"), ""), "  ", rel, "\n")
  digest::digest(enc2utf8(paste(lines, collapse = "")), algo = "sha256", serialize = FALSE)
}
kn_l2d_m1_engine_build_info <- function() {
  if (is.null(.kn_l2d_eng_cache$build_sha256)) .kn_l2d_eng_cache$build_sha256 <- kn_l2d_m1_engine_build_sha256()
  list(build_sha256 = .kn_l2d_eng_cache$build_sha256, patch_sha256 = KL2DE$patch_sha256)
}

# ---- 2. The engine (E6) -------------------------------------------------------------------------------------------------------------------------
# `map` data frame k, mean (+ extra columns kept in the record's map); `parent` named counts; `beta` the population's own MEAN rate (the 22 rates are beta * w);
# `rule_id` NULL (today's path) or a rule of the frozen table. Returns the plug-in result of kn_e2_engine, with the new fields in `engine`.
kn_l2d_m1_engine <- function(map, parent, beta, horizons, seeds, seed_keys, rule_id = NULL, extra = list()) {
  hz <- as.character(horizons)
  base <- function(status, ...) {
    res <- list(map = map, x0 = NULL, start_share = NA_real_, engine = NULL, replicates = NULL, q = NULL,
                status = stats::setNames(rep(status, length(hz)), hz), extra = extra)
    given <- list(...)
    res[names(given)] <- given
    res
  }
  kn_l2d_m1_engine_check_build()                                                       # E7
  if (!is.finite(beta) || beta <= 0) kn_e2_defect("the forecast needs a positive beta_forecast")
  p_chr <- NULL
  if (!is.null(rule_id)) {                                                              # E6: the rates only from kn_l2d_beta_chr, the weights only from the frozen table
    w <- kn_l2d_rate_weights(rule_id)
    p_chr <- kn_l2d_beta_chr(beta, w)
    if (length(p_chr) != KL2DE$n_chr || !all(is.finite(p_chr)) || any(p_chr <= 0) || any(p_chr >= 1)) kn_e2_defect("the 22 engine rates are not finite values in (0, 1)")
    if (abs(mean(p_chr) - beta) > KL2DE$mean_tol * beta) kn_e2_defect("the mean of the 22 engine rates is not beta")
  }
  if (is.null(map) || !nrow(map) || any(!is.finite(map$mean)) || anyDuplicated(map$k)) return(base("map empty or not finite"))
  x0 <- kn_e2_on(parent, as.character(map$k))
  start_share <- sum(x0) / sum(parent)
  if (sum(x0) <= 0) return(base("no start cell on the map", start_share = start_share))
  x0 <- x0 / sum(x0)
  fs <- KE2$abm
  test_pop <- suppressWarnings(as.numeric(Sys.getenv("KN_E2_TEST_ENGINE_POP", "")))   # tests only; the HPC wrapper runs with --cleanenv
  if (is.finite(test_pop) && test_pop > 0) { fs$abm_pop_size <- test_pop; fs$abm_max_pop <- 10 * test_pop }
  abm_seeds <- as.integer(seeds %% 2147483646L + 1L)                                  # [L2] abm_seeds
  mp <- data.frame(k = as.character(map$k), mean = as.numeric(map$mean), stringsAsFactors = FALSE)
  want_path <- if (is.null(p_chr)) "scalar" else "chr"
  reps <- lapply(seq_along(abm_seeds), function(i) {
    args <- list(mp, beta, c(0, horizons), x0, prediction_type = "ABM",
                 abm_pop_size = fs$abm_pop_size, abm_max_pop = fs$abm_max_pop, abm_delta_t = fs$abm_delta_t,
                 abm_culling_survival = fs$abm_culling_survival, abm_record_interval = fs$abm_record_interval, abm_seed = abm_seeds[i])
    if (!is.null(p_chr)) args$p_chr <- p_chr                                          # without a rule nothing is passed: today's code path
    z <- suppressMessages(do.call(alfakR::predict_evo, args))
    got <- attr(z, "misseg_path", exact = TRUE)                                       # E3, E6: the sampler that ran
    if (!identical(got, want_path)) kn_e2_defect(sprintf("the engine ran the %s sampler, expected %s (replicate %d)", paste(got, collapse = ","), want_path, i))
    t <- match(horizons, z$time)
    if (anyNA(t)) stop("forecast omitted a requested day")
    k <- match(mp$k, names(z))
    r <- matrix(0, nrow = length(horizons), ncol = nrow(mp), dimnames = list(hz, mp$k))
    r[, !is.na(k)] <- as.matrix(z[t, k[!is.na(k)], drop = FALSE])
    out <- stats::setNames(vector("list", length(hz)), hz)
    for (j in seq_along(hz)) {
      v <- r[j, ]; s <- sum(v)
      if (is.finite(s) && s > 0) { v <- v / s; out[[j]] <- v[v > 0] }               # extinct: the entry stays NULL
    }
    out
  })
  q <- stats::setNames(vector("list", length(hz)), hz)
  for (h in hz) q[h] <- list(kn_e2_replicate_mean(lapply(reps, function(r) r[[h]])))
  status <- vapply(hz, function(h) if (is.null(q[[h]])) sprintf("no positive population at %s (every replicate extinct)", h) else "ok", "")
  binfo <- kn_l2d_m1_engine_build_info()
  list(map = map, x0 = x0, start_share = start_share,
       engine = list(name = "alfakR::predict_evo ABM", beta = beta, settings = fs, replicates = length(abm_seeds), abm_seeds = abm_seeds,
                     replicate_seeds = seeds, replicate_seed_keys = seed_keys, test_override = is.finite(test_pop) && test_pop > 0,
                     build = kn_e2_build_info("alfakR"),
                     rule_id = if (is.null(rule_id)) NA_character_ else as.character(rule_id), beta_chr = p_chr, misseg_path = want_path,
                     patch_sha256 = binfo$patch_sha256, build_sha256 = binfo$build_sha256),
       replicates = reps, q = q, status = stats::setNames(status, hz), extra = extra)
}

# ---- 3. The plug-ins (F3, E8) ---------------------------------------------------------------------------------------------------------------------
# What every M1 forecast row must say about its rules; stops (a defect, exit 1) on any difference.
kn_l2d_m1_fc_row_check <- function(row, kind) {
  rid <- as.character(row$row_id)
  true <- as.character(row$true_rule_id); eng <- as.character(row$engine_rule_id); fit <- as.character(row$fit_rule_id)
  if (length(true) != 1L || !(true %in% KL2DR$rules)) kn_e2_defect(sprintf("row %s: true_rule_id %s is not a rule of the weights table", rid, paste(true, collapse = ",")))
  if (length(eng) != 1L || !(eng %in% KL2DR$rules)) kn_e2_defect(sprintf("row %s: engine_rule_id %s is not a rule of the weights table", rid, paste(eng, collapse = ",")))
  if (!identical(as.character(row$variant), "none")) kn_e2_defect(sprintf("row %s: the M1 forecast plug-ins run variant none only", rid))
  if (kind == "karst") {
    if (length(fit) != 1L || is.na(fit) || !(fit %in% KL2DR$rules)) kn_e2_defect(sprintf("row %s: fit_rule_id %s is not a rule of the weights table", rid, paste(fit, collapse = ",")))
    if (!identical(as.character(row$arm), sprintf("f-%s_e-%s", fit, eng))) kn_e2_defect(sprintf("row %s: arm %s is not f-%s_e-%s", rid, row$arm, fit, eng))
  } else {
    if (!identical(eng, true)) kn_e2_defect(sprintf("row %s: a reference runs at the true rule (E8): engine rule %s, true rule %s", rid, eng, true))
    if (!identical(as.character(row$arm), sprintf("e-%s", true))) kn_e2_defect(sprintf("row %s: arm %s is not e-%s", rid, row$arm, true))
  }
  own <- kt_beta(as.character(row$rate_id))
  if (length(own) != 1L || is.na(own) || !isTRUE(all.equal(as.numeric(row$beta_forecast), own, tolerance = 1e-12)) ||
      !isTRUE(all.equal(as.numeric(row$beta_own), own, tolerance = 1e-12)))
    kn_e2_defect(sprintf("row %s: beta_forecast (%s) or beta_own (%s) is not the population's own mean rate %s", rid, format(row$beta_forecast), format(row$beta_own), format(own)))
  invisible(own)
}

kn_l2d_m1_rate_extra <- function(row, kind) {
  list(l2d_rate = list(rate_rule_own = as.character(row$true_rule_id), rate_rule_fit = if (kind == "karst") as.character(row$fit_rule_id) else NA_character_,
                       rate_rule_engine = as.character(row$engine_rule_id), forecast_kind = as.character(row$forecast_kind),
                       weights_sha256 = KL2DR$tables$weights_sha256, lengths_sha256 = KL2DR$tables$lengths_sha256))
}

kn_l2d_m1_fc_fit_plugin <- function() {
  list(name = "karst", kind = "forecast", needs_truth = FALSE, packages = "alfakR", variants = "none",
       code_files = KL2DE$code_files, library_hash = function() kn_l2d_m1_engine_build_sha256(),
       run = function(input, ctx) {
         row <- input$row
         own <- kn_l2d_m1_fc_row_check(row, "karst")
         f <- input$fits[[1L]]
         # the fit named by the row was made under the rule the row says (the record's arm is the fit rule: note 4.2)
         if (!identical(as.character(f$arm), as.character(row$fit_rule_id)) || !identical(as.character(f$extra$l2d_rate$rule_id), as.character(row$fit_rule_id)))
           kn_e2_defect(sprintf("row %s: the fit record %s was made under rule %s / %s, the row says %s", row$row_id, f$fit_id, paste(f$arm, collapse = ","),
                                paste(f$extra$l2d_rate$rule_id, collapse = ","), row$fit_rule_id))
         cols <- intersect(c("k", "mean", "in_domain"), names(f$map))
         kn_l2d_m1_engine(f$map[, cols, drop = FALSE], input$parent, own, input$horizons, input$replicate_seeds, input$replicate_seed_keys,
                          rule_id = as.character(row$engine_rule_id),
                          extra = c(list(fit_minobs = f$minobs, fit_method = f$method, fit_variant = f$variant), kn_l2d_m1_rate_extra(row, "karst")))
       })
}

kn_l2d_m1_fc_ref_plugin <- function(method) {
  list(name = method, kind = "forecast", needs_truth = TRUE, packages = "alfakR", variants = "none",
       code_files = c(KL2DE$code_files, KL2DE$ref_code_files), library_hash = function() kn_l2d_m1_engine_build_sha256(),
       run = function(input, ctx) {
         row <- input$row
         own <- kn_l2d_m1_fc_row_check(row, "ref")
         ref <- kn_e2_true_reference(input, ctx)                                          # E2's: reads the data set and the population through ctx
         pop_rule <- as.character(ref$pop$rule_id)
         if (!identical(pop_rule, as.character(row$true_rule_id))) kn_e2_defect(sprintf("row %s: the population was made under rule %s, the row says %s", row$row_id, paste(pop_rule, collapse = ","), row$true_rule_id))
         if (!isTRUE(all.equal(as.numeric(ref$beta_own), own, tolerance = 1e-12))) kn_e2_defect(sprintf("row %s: the population's mean rate %s is not %s", row$row_id, format(ref$beta_own), format(own)))
         rs <- ref$ref_set; ok <- is.finite(rs$fitness) & rs$viable %in% TRUE
         P <- input$parent
         x <- kn_e2_on(P, rs$karyotype[ok])
         f0 <- if (sum(x) > 0) sum(x * rs$fitness[ok]) / sum(x) else NA_real_
         extra <- c(list(f0 = f0, n_reference_set = nrow(rs), beta_own = ref$beta_own), kn_l2d_m1_rate_extra(row, "ref"))
         if (method == "ref_neutral") {
           if (!is.finite(f0) || f0 <= 0) {
             hz <- as.character(input$horizons)
             return(list(map = NULL, x0 = NULL, start_share = NA_real_, engine = NULL, replicates = NULL, q = NULL,
                         status = stats::setNames(rep("start mean fitness not positive", length(hz)), hz), extra = list(f0 = f0)))
           }
           map <- data.frame(k = rs$karyotype[ok], mean = f0, stringsAsFactors = FALSE)
         } else {
           map <- data.frame(k = rs$karyotype[ok], mean = rs$fitness[ok], stringsAsFactors = FALSE)
         }
         extra$n_map <- nrow(map)
         res <- kn_l2d_m1_engine(map, P, own, input$horizons, input$replicate_seeds, input$replicate_seed_keys, rule_id = as.character(row$engine_rule_id), extra = extra)
         if (method == "ref_true_landscape") {
           tr <- kn_e2_target_record(input, ref, "written by the true-landscape reference row (E1 10.1)")
           tr$f0 <- if (is.finite(f0) && f0 > 0) f0 else if (is.finite(f0)) "start mean fitness not positive" else "no start cell on the reference set"
           res$extra_outputs <- list(fc_targets = tr)
         }
         res
       })
}

# Registered over E2's plug-ins of the same names (kn_e2_plugins.R registered them while it was sourced above).
kn_run2_register(kn_l2d_m1_fc_fit_plugin())
for (m in KR2$references) kn_run2_register(kn_l2d_m1_fc_ref_plugin(m))
