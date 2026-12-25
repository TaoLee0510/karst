# kn_l2d_rate_plugins_Ver2.R (fix round L2D_M1.7_fix of kn_l2d_rate_plugins.R, which is unchanged: audit L2D_M1.8 finding 4) -- registers the fit plug-in of stage M1 of line L2d, a missegregation rate per chromosome
# (step M1.5; design/D2d_RATE_M1_r2.md, sha256 efaa61a24e1906a48a89fdd30aa8bb816521db1933a05700bbee714e0e38568c, sections 2, 3.1 to 3.4, 4.2, 4.3).
# This is the file KN_RUN2_PLUGINS names for the fit arrays of stage M1:
#   fit: karst   variant "default"; ONE plug-in for all rules. The rule is read from the task row (columns `fit_rule_id` and `arm`; note 3.4 C1).
# It sources R/kn_e2_plugins.R as it is (E2's helpers and plug-ins) and registers the M1 plug-in under the same key "fit|karst", in place of
# E2's, as R/kn_l2d_form_plugins.R does for stage 3. Forecast plug-ins of stage M1 (engine side) are NOT in this file: a forecast array that names
# this file stops at once.
# Library: lib_l2d_rate (the package at db9893c1 plus R/kn_l2d_rate.patch, which adds the marker object `kn_l2d_rate_patch`) first in R_LIBS. The
# plug-in and the guard stop on any other karst (class kn_l2d_rate_mismatch; a runner failure, exit 1).
# The call is E2's (R/kn_e2_fit.R kn_e2_run_karst) with one change: `beta` is the row's mean rate carrying the attribute `kn_rate_w` (the 22 weights of
# the rule, from design/tables/l2d_m1_weights.tsv by rule id; note 3.2). The fit seed is the one of key fit|<data set id>|karst|default, the same
# under every rule (common random numbers; note 4.2); the as_alfak sub-seed is E2's.
# Rules (PLAN_Ver5 section 5): this file reads no data set, population or fit. The two design tables it reads (rule weights, chromosome lengths)
# hold no `split` column and no population id; they are read, and hashed, while this file is sourced (before the runner starts the split guard).

.kn_l2d_rate_r <- file.path(Sys.getenv("KN_STUDY"), "R")
# The stop of a wrong file (audit finding 4): it fires only when THIS file is the one KN_RUN2_PLUGINS names for a forecast array. When another file sources this one for its
# definitions (the engine file, the gates, the scorer), nothing stops and no environment variable is touched.
if (identical(Sys.getenv("KN_RUN2_KIND"), "forecast") && identical(basename(Sys.getenv("KN_RUN2_PLUGINS")), "kn_l2d_rate_plugins_Ver2.R"))
  stop("kn_l2d_rate_plugins_Ver2.R holds the fit plug-in of stage M1 only; the forecast plug-ins of stage M1 are in R/kn_l2d_m1_engine_Ver2.R.", call. = FALSE)
source(file.path(.kn_l2d_rate_r, "kn_e2_plugins.R"))     # E2: kn_e2_counts_times, kn_e2_Rd, kn_e2_defect, kn_e2_subseed, KE2, kn_e2_build_info, kn_e2_predict_karst
source(file.path(.kn_l2d_rate_r, "kn_tables_lib.R"))     # KT, kt_beta (the population's own mean rate by rate id); pure R, reads nothing at source time

KL2DR <- list(
  version = "L2d rate plug-in Ver2 (design/D2d_RATE_M1_r2.md efaa61a2)",
  note_sha256 = "efaa61a24e1906a48a89fdd30aa8bb816521db1933a05700bbee714e0e38568c",
  rules = c("wuni", "wlin3", "wlen", "wlin3rev", "wlenrev"),
  n_chr = 22L,
  weights_file = file.path("design", "tables", "l2d_m1_weights.tsv"),
  lengths_file = file.path("design", "tables", "l2d_m1_lengths.tsv"),
  library_dir = "lib_l2d_rate",                      # folder name of the study's rate library (under the study folder)
  marker = "kn_l2d_rate_patch",                      # the object the patch adds to the karst namespace (note 3.1 A1)
  mean_tol = 1e-14,                                  # W4: one tolerance for every check of a mean
  step_cn = c(1L, 8L),                               # note C4: neighbours with a copy number from 1 to 8
  code_files = c("R/kn_l2d_rate_plugins_Ver2.R", "R/kn_l2d_rate.patch", "R/kn_e2_plugins.R", "R/kn_e2_lib.R", "R/kn_e2_fit.R", "R/kn_e2_forecast.R",
                 "R/kn_run2_truth_lib.R", "R/kn_tables_lib.R")
)

# W3: the one place where the 22 rates are computed. (The kernel patch has the same expression inline: it cannot call a study function.)
kn_l2d_beta_chr <- function(beta, w) as.numeric(beta) * w

# ---- 1. The frozen tables (W1, W2) ---------------------------------------------------------------------------------------------------
# Returns list(rules = data.frame(rule_id, rule, r), w = list(<rule id> = 22 doubles), weights_sha256, lengths_sha256).
kn_l2d_rate_load_tables <- function(study = Sys.getenv("KN_STUDY")) {
  wf <- file.path(study, KL2DR$weights_file); lf <- file.path(study, KL2DR$lengths_file)
  if (!file.exists(wf) || !file.exists(lf)) stop("the frozen tables of stage M1 are missing: ", wf, " / ", lf, call. = FALSE)
  x <- utils::read.delim(wf, stringsAsFactors = FALSE, colClasses = "character")
  need <- c("rule_id", "rule", "r", "chr", "length_bp", "u", "w")
  if (!identical(names(x), need)) stop("the weights table must have the columns ", paste(need, collapse = ", "), call. = FALSE)
  if (!setequal(unique(x$rule_id), KL2DR$rules)) stop("the weights table holds other rules than ", paste(KL2DR$rules, collapse = ", "), call. = FALSE)
  w <- lapply(stats::setNames(nm = KL2DR$rules), function(id) {
    z <- x[x$rule_id == id, , drop = FALSE]
    if (nrow(z) != KL2DR$n_chr || !identical(as.integer(z$chr), seq_len(KL2DR$n_chr))) stop("rule ", id, ": not 22 rows in the order of chromosomes 1 to 22", call. = FALSE)
    v <- as.numeric(z$w)
    if (anyNA(v) || any(!is.finite(v)) || any(v <= 0) || abs(mean(v) - 1) >= KL2DR$mean_tol) stop("rule ", id, ": the weights are not 22 finite positive numbers with mean 1", call. = FALSE)
    v
  })
  rules <- unique(x[, c("rule_id", "rule", "r")]); rownames(rules) <- NULL
  list(rules = rules, w = w, weights_sha256 = digest::digest(file = wf, algo = "sha256"), lengths_sha256 = digest::digest(file = lf, algo = "sha256"))
}
KL2DR$tables <- kn_l2d_rate_load_tables()
# The patch's hash is taken here, while the file is sourced.
KL2DR$patch_sha256 <- digest::digest(file = file.path(.kn_l2d_rate_r, "kn_l2d_rate.patch"), algo = "sha256")
.kn_l2d_rate_cache <- new.env(parent = emptyenv())

# The weights of a rule as the table has them. Every consumer takes them here (W2); none computes them again.
kn_l2d_rate_weights <- function(rule_id) {
  rule_id <- as.character(rule_id)
  if (length(rule_id) != 1L || !(rule_id %in% KL2DR$rules)) stop(sprintf("unknown rule id: %s", paste(rule_id, collapse = ",")), call. = FALSE)
  KL2DR$tables$w[[rule_id]]
}

# ---- 2. Library, build hash, guard (note 3.2 B1, B2) ------------------------------------------------------------------------------
kn_l2d_rate_fail <- function(msg, class = "kn_l2d_rate_mismatch")
  stop(structure(class = c(class, "kn_run2_fail", "error", "condition"), list(message = msg, call = NULL, exit = 1L)))

# The loaded karst must hold the marker of the patch and, outside tests (KN_L2D_TEST = 1), come from lib_l2d_rate under the study folder.
kn_l2d_rate_assert_library <- function(study = Sys.getenv("KN_STUDY")) {
  ns <- tryCatch(asNamespace("karst"), error = function(e) NULL)
  if (is.null(ns) || !exists(KL2DR$marker, envir = ns, inherits = FALSE))
    kn_l2d_rate_fail(sprintf("the loaded karst holds no %s: it is not the rate library (put %s first in R_LIBS)", KL2DR$marker, KL2DR$library_dir))
  lib <- dirname(system.file(package = "karst"))
  if (!identical(Sys.getenv("KN_L2D_TEST"), "1")) {
    ok <- identical(basename(lib), KL2DR$library_dir) && nzchar(study) &&
      startsWith(normalizePath(lib, mustWork = FALSE), paste0(normalizePath(study, mustWork = FALSE), "/"))
    if (!ok) kn_l2d_rate_fail(sprintf("karst was loaded from %s, not from %s under the study folder", lib, KL2DR$library_dir))
  }
  invisible(TRUE)
}

# sha256 of the lines "<sha256>  <path>" of DESCRIPTION, R/karst.rdb, R/karst.rdx and libs/karst.so (paths relative to the package folder, sorted in
# the C locale, each line ended by a newline): the recipe of stage 3 (kn_l2d_build_sha256), written again so that this file needs no other stage's file.
kn_l2d_rate_build_sha256 <- function(pkg_dir = dirname(system.file("DESCRIPTION", package = "karst"))) {
  rel <- c("DESCRIPTION", "R/karst.rdb", "R/karst.rdx", "libs/karst.so")
  rel <- rel[order(rel, method = "radix")]
  f <- file.path(pkg_dir, rel)
  if (!all(file.exists(f))) stop("the installed karst lacks: ", paste(rel[!file.exists(f)], collapse = ", "), call. = FALSE)
  lines <- paste0(vapply(f, function(p) digest::digest(file = p, algo = "sha256"), ""), "  ", rel, "\n")
  digest::digest(enc2utf8(paste(lines, collapse = "")), algo = "sha256", serialize = FALSE)
}
kn_l2d_rate_build_info <- function() {
  if (is.null(.kn_l2d_rate_cache$build_sha256)) .kn_l2d_rate_cache$build_sha256 <- kn_l2d_rate_build_sha256()
  list(build_sha256 = .kn_l2d_rate_cache$build_sha256, patch_sha256 = KL2DR$patch_sha256)
}

# B1: stops (class kn_l2d_rate_mismatch) unless (i) the loaded karst is the rate library (marker, path), (ii) the weights stored with the fit
# (fit$data$beta, and fit$input$beta where the fit keeps an input) are identical to the table's weights of `rule_id`, (iii) the rule written in the
# fit's record (`recorded`; in the plug-in the row's `arm`) is `rule_id`. Returns list(passed, time) for the record.
kn_l2d_rate_guard <- function(fit, rule_id, recorded = rule_id) {
  kn_l2d_rate_assert_library()
  w <- kn_l2d_rate_weights(rule_id)
  same <- function(beta) { g <- attr(beta, "kn_rate_w", exact = TRUE); !is.null(g) && identical(unname(as.numeric(g)), unname(w)) }
  if (!same(fit$data$beta)) kn_l2d_rate_fail(sprintf("the weights stored in the fit are not those of rule %s", rule_id))
  if (!is.null(fit$input) && !same(fit$input$beta)) kn_l2d_rate_fail(sprintf("the weights stored in the fit's input are not those of rule %s", rule_id))
  if (!identical(as.character(recorded), as.character(rule_id))) kn_l2d_rate_fail(sprintf("the rule written in the record is %s, the rule asked for %s", paste(recorded, collapse = ","), rule_id))
  list(passed = TRUE, time = format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z"))
}

# ---- 3. What the read-outs of note section 7 need (C4), computed from the fit and nothing else -----------------------------------------
# The kernel hash (B4): sha256 of the problem's edge log probabilities and log self probabilities (the two vectors the fit's likelihood uses).
kn_l2d_rate_kernel_sha256 <- function(fit) {
  td <- asNamespace("karst")$sparse_joint_problem(fit$data, fit$settings)$tmb_data
  digest::digest(list(log_prob = as.numeric(td$edge_log_prob), log_self = as.numeric(td$log_self)), algo = "sha256")
}

kn_l2d_rate_readouts <- function(fit) {
  ns <- asNamespace("karst")
  s <- fit$summary; tr <- fit$trend
  majors <- as.character(s$karyotype[s$major %in% TRUE])
  mm <- ns$parse_karyotypes(majors)
  p <- ncol(mm)
  coef_names <- c("intercept", paste0("dosage_c", seq_len(p)), paste0("curvature_c", seq_len(p)), "shell")
  grp <- ns$sparse_joint_design(mm[1L, , drop = FALSE], tr$centre, tr$major, tr$shell_power)$group
  if (length(coef_names) != length(tr$coefficients) || length(grp) != length(coef_names)) stop("the trend has an unexpected number of coefficients", call. = FALSE)
  coefficients <- data.frame(name = coef_names, group = as.integer(grp), estimate = as.numeric(tr$coefficients), stringsAsFactors = FALSE)
  scales <- as.numeric(tr$scales); names(scales) <- names(tr$scales)
  # step table: every major, every chromosome, both directions, neighbour copy number within 1..8
  g <- expand.grid(major = seq_len(nrow(mm)), chr = seq_len(p), direction = c(-1L, 1L))
  nb <- mm[g$major, , drop = FALSE]
  nb[cbind(seq_len(nrow(g)), g$chr)] <- nb[cbind(seq_len(nrow(g)), g$chr)] + g$direction
  nb_cn <- nb[cbind(seq_len(nrow(g)), g$chr)]
  keep <- nb_cn >= KL2DR$step_cn[[1L]] & nb_cn <= KL2DR$step_cn[[2L]]
  g <- g[keep, , drop = FALSE]; nb <- nb[keep, , drop = FALSE]; nb_cn <- nb_cn[keep]
  nb_label <- ns$format_karyotypes(nb)
  pr <- stats::predict(fit, unique(c(majors, nb_label)))
  in_dom <- !is.na(match(nb_label, s$karyotype))
  resid <- rep(NA_real_, nrow(g))
  if (any(in_dom)) {
    des <- ns$sparse_joint_design(nb[in_dom, , drop = FALSE], tr$centre, tr$major, tr$shell_power)$design
    resid[in_dom] <- s$log_birth_mean[match(nb_label[in_dom], s$karyotype)] - as.numeric(des %*% tr$coefficients)
  }
  steps <- data.frame(major = majors[g$major], chr = as.integer(g$chr), direction = as.integer(g$direction), neighbour = nb_label,
                      neighbour_cn = as.integer(nb_cn), in_domain = in_dom,
                      relative_fitness_neighbour = pr$relative_fitness[match(nb_label, pr$karyotype)],
                      relative_fitness_major = pr$relative_fitness[match(majors[g$major], pr$karyotype)],
                      residual_neighbour = resid, stringsAsFactors = FALSE)
  list(majors = majors, coefficients = coefficients, scales = scales,
       scale_fitted = c(dosage = TRUE, curvature = TRUE, interaction = FALSE, residual = TRUE),   # sparse-joint.R line 612: the interaction scale is not free
       history = as.numeric(fit$diagnostics$history), centre = as.numeric(tr$centre), steps = steps)
}

# ---- 4. The plug-in ----------------------------------------------------------------------------------------------------------------------
kn_l2d_rate_plugin <- function() {
  list(
    name = "karst", kind = "fit", needs_truth = FALSE, variants = "default", packages = "karst", keep_state = TRUE,
    code_files = KL2DR$code_files,
    run = function(input, ctx) kn_l2d_rate_run(input, ctx),
    predict = function(state, karyotypes) {
      kn_l2d_rate_guard(state$fit, state$rule_id)                                            # B2: before every predict
      kn_e2_predict_karst(state, karyotypes)
    }
  )
}

# One row: one fit under the rule of the row.
kn_l2d_rate_run <- function(input, ctx) {
  row <- input$row
  rule <- as.character(row$fit_rule_id)
  # C1: the plug-in stops unless the fit rule equals the row's arm, and the row's id says the same rule.
  if (length(rule) != 1L || !(rule %in% KL2DR$rules)) kn_e2_defect(sprintf("row %s: fit_rule_id %s is not a rule of the weights table", row$row_id, paste(rule, collapse = ",")))
  if (!identical(rule, as.character(row$arm))) kn_e2_defect(sprintf("row %s: fit_rule_id %s differs from arm %s", row$row_id, rule, row$arm))
  if (!identical(as.character(row$variant), "default")) kn_e2_defect(sprintf("row %s: the M1 plug-in runs variant default only", row$row_id))
  kn_l2d_rate_assert_library()
  binfo <- kn_l2d_rate_build_info()
  # Seed route 1 (note 4.2): the key is fit|<data set id>|karst|default, with no rule in it; the row id is <data set id>__fit__karst__<rule>__default.
  rid <- as.character(row$row_id)
  suffix <- paste0("__fit__karst__", rule, "__default")
  if (!endsWith(rid, suffix)) kn_e2_defect(sprintf("the row id %s does not end in %s", rid, suffix))
  key0 <- sprintf("fit|%s|karst|default", substr(rid, 1L, nchar(rid) - nchar(suffix)))
  seed0 <- kn_run2_seed(key0)
  if (!identical(as.character(input$seed_key), key0) || !identical(as.integer(input$seed), as.integer(seed0)))
    kn_e2_defect(sprintf("the seed key of row %s is %s and its seed %s; the M1 task tables carry key %s (seed %d)", rid, paste(input$seed_key, collapse = ","),
                         paste(input$seed, collapse = ","), key0, seed0))
  # C2: the fit is given the population's own mean rate.
  own <- kt_beta(as.character(row$rate_id))
  if (length(own) != 1L || is.na(own) || !isTRUE(all.equal(as.numeric(input$beta), own, tolerance = 1e-12)) ||
      !isTRUE(all.equal(as.numeric(row$beta_own), own, tolerance = 1e-12)))
    kn_e2_defect(sprintf("row %s: the mean rate given to the fit (%s) or beta_own (%s) is not the population's own mean rate %s", rid, format(input$beta), format(row$beta_own), format(own)))
  w <- kn_l2d_rate_weights(rule)
  beta_given <- structure(as.numeric(input$beta), kn_rate_w = w)                           # note 3.2: the attribute
  if (!("seed" %in% names(formals(karst::as_alfak)))) kn_e2_defect("the loaded karst has no as_alfak(seed =)")

  ct <- kn_e2_counts_times(input$train)
  counts <- ct$counts; times <- ct$times
  if (ncol(counts) != 2L) kn_e2_defect("the M1 plug-in runs two-time-point data sets only")
  sub <- kn_e2_subseed(key0, "as_alfak")
  t_run <- proc.time()[["elapsed"]]
  set.seed(seed0)
  fit <- do.call(karst::fit_sparse_joint, list(counts, dt = diff(times), beta = beta_given))
  seconds_fit <- proc.time()[["elapsed"]] - t_run
  guard <- kn_l2d_rate_guard(fit, rule, recorded = row$arm)                                # B2: before as_alfak
  readouts <- kn_l2d_rate_readouts(fit)
  kernel_sha256 <- kn_l2d_rate_kernel_sha256(fit)
  tab <- KL2DR$tables$rules[KL2DR$tables$rules$rule_id == rule, , drop = FALSE]
  l2d_rate <- list(rule_id = rule, rule = tab$rule[[1L]], r = as.numeric(tab$r[[1L]]), w = w, w_given = NA, weights_sha256 = KL2DR$tables$weights_sha256,
                   lengths_sha256 = KL2DR$tables$lengths_sha256, kernel_sha256 = kernel_sha256, patch_sha256 = binfo$patch_sha256,
                   build_sha256 = binfo$build_sha256, guard = guard,
                   # the three one-number fields of the fit record stay the plain mean; these name the rules (note 4.3)
                   rate_rule_own = as.character(row$true_rule_id), rate_rule_fit = rule, arm_rate = "own", beta_chr = kn_l2d_beta_chr(input$beta, w),
                   seconds_fit = seconds_fit)

  aa <- list(fit, minobs = KE2$minobs, nboot = KE2$nboot_karst, n0 = KE2$n0, nb = KE2$nb, correct_efflux = TRUE, first_time = times[1L], xval = FALSE, seed = sub)
  out <- tryCatch(do.call(karst::as_alfak, aa), error = function(e) e)
  s <- fit$summary
  dom <- as.character(s$karyotype)
  if (!is.null(s$major)) dom <- c(dom[s$major %in% TRUE], dom[!(s$major %in% TRUE)])      # majors first
  conv <- fit$diagnostics$convergence
  conv_int <- if (is.numeric(conv) && length(conv) == 1L) as.integer(conv) else NA_integer_
  no_map <- inherits(out, "error")
  if (no_map && !grepl("no frequent karyotypes", conditionMessage(out), fixed = TRUE)) stop(out)
  state <- list(method = "karst", fit = fit, rule_id = rule)
  extra <- list(build = kn_e2_build_info("karst"), as_alfak_seed = sub, as_alfak_seed_arg = TRUE, fit_seed = seed0,
                nboot = KE2$nboot_karst, n0 = KE2$n0, nb = KE2$nb, series = NA_character_, n_domain = length(dom),
                convergence_raw = paste(format(conv), collapse = " "), patch_sha256 = binfo$patch_sha256, build_sha256 = binfo$build_sha256,
                l2d_rate = l2d_rate, l2d_m1 = readouts)
  if (no_map) {
    # as E2: the fit succeeded; with no karyotype of minobs cells there is no alfak-format map (RECORD_SPEC 10)
    extra$no_map <- TRUE; extra$n_map <- 0L; extra$map_outside_Rd <- NA_integer_
    return(list(status = "ok", convergence = conv_int, minobs = KE2$minobs,
                minobs_source = sprintf("fixed %d (as_alfak minobs; no karyotype reached it: no map)", KE2$minobs),
                map = NULL, no_map_reason = conditionMessage(out), domain = dom, state = state, extra = extra))
  }
  land <- out$landscape
  pr <- stats::predict(fit, as.character(land$k))
  map <- data.frame(k = as.character(land$k), mean = as.numeric(land$mean), in_domain = as.logical(pr$in_domain)[match(land$k, pr$karyotype)], stringsAsFactors = FALSE)
  Rd <- kn_e2_Rd(counts)
  if (any(!(map$k %in% Rd))) kn_e2_defect(sprintf("the karst map has %d karyotype(s) outside R_d (E1 1.1; the target record's U would miss them)", sum(!(map$k %in% Rd))))
  extra$rng <- if (is.null(out$rng)) NULL else out$rng[intersect(names(out$rng), c("seed", "kind", "xval_seed"))]
  extra$map_outside_Rd <- sum(!(map$k %in% Rd)); extra$n_map <- nrow(map)
  list(status = "ok", convergence = conv_int, minobs = KE2$minobs, minobs_source = sprintf("fixed %d (as_alfak minobs; one value for map and prediction)", KE2$minobs),
       map = map, domain = dom, state = state, extra = extra)
}

kn_run2_register(kn_l2d_rate_plugin())
