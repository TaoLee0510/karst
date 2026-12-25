# W3.2 check 4 (second half): the combinations and paths that must stop, and the pass-through of the
# step-3 options (lib_s3). Light: errors before any fit, and a few fits of a 45-state data set.
#
#   Rscript checks/w32/guards.R
#
# A  values that are not valid stop before any fit
# B  every step-3 option stops outside the two-time-point template, with initial_state = "auto" and
#    with balance_level = "free"; so do fit_sparse_joint_rates(), alfak_compat(), as_alfak() and the
#    fit of several data sets; also in stored settings with another template
# C  combinations that the notes and the main session's rulings forbid stop
# D  pass-through: fit_karst(); a fit without options has none of the step-3 settings or elements
# Writes out/guards.txt.

source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "common.R"))
options(warn = 1)
s3_setup("s3")
source(file.path(s3_study, "checks", "w32", "opt_lib.R"))

id <- "drv_L10_b_A0_d12_d23_main"
dataset <- s3_dataset(id)
counts <- dataset$counts
storage.mode(counts) <- "integer"
dt <- dataset$interval
fit_args <- function(...) {
  arguments <- list(counts, dt = dt, beta = dataset$beta, birth_rate = 1, min_cn = 1L, max_cn = 8L,
                    initial_state = "balance")
  extra <- list(...)
  arguments[names(extra)] <- extra
  arguments
}
quiet <- function(expr) withCallingHandlers(expr, warning = function(w) invokeRestart("muffleWarning"))
frame <- s3_oracle(id, "b7b")
step <- list(chromosome = dataset$driver$chr[[1L]], reference = dataset$driver$ref[[1L]], direction = dataset$driver$dir[[1L]])
# One value per step-3 option that is not its default (two for scale_search and initial_pool).
set <- list(coefficient_prior = list(coefficient_prior = "student"),
            coefficient_scales = list(coefficient_scales = "chromosome"),
            driver_screen = list(driver_screen = list(threshold = Inf)),
            scale_search_two = list(scale_search = "two_starts"),
            scale_search_second = list(scale_search = "second_start"),
            initial_pool_majors = list(initial_pool = "majors"),
            initial_pool_later = list(initial_pool = "later"),
            unseen_range = list(unseen_range = TRUE))
option_of <- function(name) names(set[[name]])[[1L]]

results <- list()
record <- function(section, label, pass, detail) {
  results[[length(results) + 1L]] <<- data.frame(section = section, check = label, pass = isTRUE(pass), detail = detail,
                                                 stringsAsFactors = FALSE)
}
# `expr` must stop with a message that holds `pattern`, within `seconds` (no fit).
expect_error <- function(section, label, expr, pattern, seconds = 2) {
  started <- proc.time()[["elapsed"]]
  outcome <- tryCatch({ force(expr); "no error" }, error = function(e) conditionMessage(e))
  elapsed <- proc.time()[["elapsed"]] - started
  record(section, label, grepl(pattern, outcome, fixed = TRUE) && elapsed <= seconds,
         sprintf("%.2f s: %s", elapsed, substr(outcome, 1L, 150L)))
}

# ---- A: values ------------------------------------------------------------------------------------
for (name in c("coefficient_prior", "coefficient_scales", "scale_search", "initial_pool")) {
  expect_error("A", sprintf("%s = \"x\"", name), do.call(fit_sparse_joint, do.call(fit_args, stats::setNames(list("x"), name))),
               "should be one of")
}
for (value in list(0, -1, NA_real_, c(5, 6), "5", Inf)) {
  expect_error("A", sprintf("coefficient_df = %s with \"student\"", deparse(value)),
               do.call(fit_sparse_joint, fit_args(coefficient_prior = "student", coefficient_df = value)), "`coefficient_df`")
}
bad_screens <- list(
  "a number, not a list" = 3, "an empty list" = list(), "no threshold" = list(candidates = 3L),
  "an unknown element" = list(threshold = 1, foo = 2), "an element twice" = list(threshold = 1, threshold = 2),
  "an unnamed element" = list(1))
for (name in names(bad_screens)) {
  expect_error("A", paste("driver_screen:", name), do.call(fit_sparse_joint, fit_args(driver_screen = bad_screens[[name]])),
               "`driver_screen` must be NULL or a list")
}
bad_screen_parts <- list(
  "threshold NA" = list(list(threshold = NA_real_), "`driver_screen$threshold`"),
  "threshold text" = list(list(threshold = "a"), "`driver_screen$threshold`"),
  "threshold of length 2" = list(list(threshold = c(1, 2)), "`driver_screen$threshold`"),
  "candidates 0" = list(list(threshold = 1, candidates = 0), "`driver_screen$candidates`"),
  "candidates 23" = list(list(threshold = 1, candidates = 23), "`driver_screen$candidates`"),
  "candidates 1.5" = list(list(threshold = 1, candidates = 1.5), "`driver_screen$candidates`"),
  "max 0" = list(list(threshold = 1, max = 0), "`driver_screen$max`"),
  "keep_path NA" = list(list(threshold = 1, keep_path = NA), "`driver_screen$keep_path`"),
  "keep_path text" = list(list(threshold = 1, keep_path = "yes"), "`driver_screen$keep_path`"))
for (name in names(bad_screen_parts)) {
  expect_error("A", paste("driver_screen:", name),
               do.call(fit_sparse_joint, fit_args(driver_screen = bad_screen_parts[[name]][[1L]])), bad_screen_parts[[name]][[2L]])
}
for (value in list(NA, "yes", c(TRUE, TRUE), 1)) {
  expect_error("A", sprintf("unseen_range = %s", deparse(value)), do.call(fit_sparse_joint, fit_args(unseen_range = value)),
               "`unseen_range` must be TRUE or FALSE")
}

# ---- B: templates and callers -----------------------------------------------------------------------
counts3 <- cbind(counts, counts[, 2L])
colnames(counts3) <- c("0", as.character(dt), as.character(2 * dt))
three <- function(...) c(list(counts3, times = c(0, dt, 2 * dt), beta = dataset$beta, birth_rate = 1, min_cn = 1L,
                              max_cn = 8L, initial_state = "balance"), list(...))
rate_args <- list(counts, dt = dt, beta = dataset$beta, min_cn = 1L, max_cn = 8L, initial_state = "balance",
                  birth_rate_range = c(0.5, 2))
yi <- list(x = counts, dt = 1)
colnames(yi$x) <- c("0", as.character(dt))
default_fit <- quiet(do.call(fit_sparse_joint, fit_args()))
data3 <- prepare_karst_data(counts3, beta = dataset$beta, times = c(0, dt, 2 * dt))
for (name in names(set)) {
  one <- set[[name]]
  option <- option_of(name)
  for (series in c("anchored", "pairwise", "state_space")) {
    expect_error("B", sprintf("%s, three time points, series = %s", name, series),
                 do.call(fit_sparse_joint, c(three(series = series), one)), "implemented for two time points only")
  }
  options(karst.sparse_joint_template = "series")
  expect_error("B", sprintf("%s, two time points, the internal series template", name),
               do.call(fit_sparse_joint, do.call(fit_args, one)), "implemented for two time points only")
  options(karst.sparse_joint_template = NULL)
  expect_error("B", sprintf("%s with initial_state = \"auto\"", name),
               do.call(fit_sparse_joint, do.call(fit_args, c(one, list(initial_state = "auto")))),
               "not available with `initial_state = \"auto\"`")
  expect_error("B", sprintf("%s with balance_level = \"free\"", name),
               do.call(fit_sparse_joint, do.call(fit_args, c(one, list(balance_level = "free")))),
               "not available with `initial_state = \"auto\"` or `balance_level = \"free\"`")
  stored <- c(default_fit$settings, one)
  for (template in list(list(intermediate = "all"), list(series = "pairwise"), list(series = "state_space"))) {
    expect_error("B", sprintf("%s in stored settings, sparse_joint_problem() with %s = %s", name, names(template),
                              template[[1L]]),
                 karst:::sparse_joint_problem(data3, c(stored, template)), "two-time-point template only")
  }
  expect_error("B", sprintf("fit_sparse_joint_rates(%s = )", option), do.call(fit_sparse_joint_rates, c(rate_args, one)),
               sprintf("does not take `%s`", option))
  expect_error("B", sprintf("alfak_compat(%s = )", option),
               do.call(alfak_compat, c(list(yi, file.path(tempdir(), "alfak_compat"), pm = dataset$beta, birth_rate = 1,
                                            min_cn = 1L, max_cn = 8L), one)),
               sprintf("does not take `%s`", option))
  with_setting <- default_fit
  with_setting$settings[[option]] <- one[[1L]]
  expect_error("B", sprintf("as_alfak() of a fit with %s in its settings", option), as_alfak(with_setting, minobs = 2),
               sprintf("not available for a fit with `%s`", option))
  expect_error("B", sprintf("the fit of several data sets with %s: no such argument", option),
               do.call(fit_sparse_joint_cohort, c(list(list(a = counts, b = counts), dt = dt), one)), "unused argument")
}
expect_error("B", "fit_sparse_joint_rates(coefficient_df = 5)", do.call(fit_sparse_joint_rates, c(rate_args, list(coefficient_df = 5))),
             "does not take `coefficient_df`")
partial <- list(coefficient_p = "student", coefficient_s = "chromosome", coefficient_d = 5, driver_sc = list(threshold = 1),
                scale_s = "two_starts", initial_po = "majors", unseen = TRUE)
for (name in names(partial)) {
  expect_error("B", sprintf("fit_sparse_joint_rates(%s = ), a partial name", name),
               do.call(fit_sparse_joint_rates, c(rate_args, partial[name])), "does not take")
}
# as_alfak() of real fits made with an option (not only a setting written in)
for (name in c("coefficient_prior", "initial_pool_later", "unseen_range")) {
  real <- quiet(do.call(fit_sparse_joint, do.call(fit_args, set[[name]])))
  expect_error("B", sprintf("as_alfak() of a fit made with %s", name), as_alfak(real, minobs = 2),
               sprintf("not available for a fit with `%s`", option_of(name)))
}

# ---- C: combinations that stop ----------------------------------------------------------------------
expect_error("C", "K0a with K0b", do.call(fit_sparse_joint, fit_args(coefficient_prior = "student", coefficient_scales = "chromosome")),
             "cannot be combined with `coefficient_prior")
for (p0 in c("coefficient_prior", "coefficient_scales", "driver_screen")) {
  one <- set[[p0]]
  expect_error("C", sprintf("%s with driver_step", p0), do.call(fit_sparse_joint, do.call(fit_args, c(one, list(driver_step = step)))),
               "cannot be combined with `driver_step`")
  expect_error("C", sprintf("%s with chromosome_effect = \"gain_loss\"", p0),
               do.call(fit_sparse_joint, do.call(fit_args, c(one, list(chromosome_effect = "gain_loss")))),
               "`chromosome_effect = \"gain_loss\"`")
}
expect_error("C", "K0b with major_residual_scale = \"separate\" (F7)",
             do.call(fit_sparse_joint, fit_args(coefficient_scales = "chromosome", major_residual_scale = "separate")),
             "cannot be combined with `major_residual_scale")
expect_error("C", "K0c with driver_chromosomes given by the caller",
             do.call(fit_sparse_joint, fit_args(driver_screen = list(threshold = Inf), driver_chromosomes = 3L)),
             "cannot be combined with `driver_chromosomes`")
others <- list(coefficient_prior = "student", coefficient_scales = "chromosome", driver_screen = list(threshold = Inf),
               initial_pool = "majors", unseen_range = TRUE, initial_prior_override = frame, initial_centring = "none",
               history_combine = "average", major_residual_scale = "separate", driver_chromosomes = 3L)
for (value in c("two_starts", "second_start")) for (name in names(others)) {
  expect_error("C", sprintf("scale_search = \"%s\" with %s (A0s only alone)", value, name),
               do.call(fit_sparse_joint, do.call(fit_args, c(list(scale_search = value), others[name]))),
               "runs only alone")
}
for (value in c("majors", "later")) {
  expect_error("C", sprintf("initial_pool = \"%s\" with initial_state = \"free\"", value),
               do.call(fit_sparse_joint, fit_args(initial_pool = value, initial_state = "free")), "needs the balance prior")
  expect_error("C", sprintf("initial_pool = \"%s\" with initial_prior_override (B7, B7b)", value),
               do.call(fit_sparse_joint, fit_args(initial_pool = value, initial_prior_override = frame)), "cannot be combined")
  expect_error("C", sprintf("initial_pool = \"%s\" with initial_centring = \"none\" (B4)", value),
               do.call(fit_sparse_joint, fit_args(initial_pool = value, initial_centring = "none")), "cannot be combined")
}

# ---- D: pass-through ----------------------------------------------------------------------------------
step3 <- c("coefficient_prior", "coefficient_df", "coefficient_scales", "driver_screen", "scale_search", "initial_pool",
           "unseen_range")
record("D", "a fit without options has none of the step-3 settings or elements",
       !length(intersect(names(default_fit$settings), step3)) &&
         !any(c("unseen_range", "driver_screen_path", "scale_search_fits") %in% names(default_fit)) &&
         !any(c("driver_screen", "scale_search", "initial_pool", "initial_pool_states", "unseen_range") %in% names(default_fit$diagnostics)) &&
         is.null(default_fit$posterior$zeta_level) &&
         identical(names(default_fit$trend$scales), c("dosage", "curvature", "interaction", "residual")),
       sprintf("settings: %s; posterior: %s", paste(names(default_fit$settings), collapse = ", "),
               paste(names(default_fit$posterior), collapse = ", ")))
same_fit <- function(a, b) identical(s3_without_seconds(a), s3_without_seconds(b))
direct <- quiet(do.call(fit_sparse_joint, fit_args(coefficient_prior = "student", initial_pool = "later", unseen_range = TRUE)))
via_karst <- quiet(fit_karst(counts, dt = dt, beta = dataset$beta,
                             sparse_joint_control = list(birth_rate = 1, min_cn = 1L, max_cn = 8L, initial_state = "balance",
                                                         coefficient_prior = "student", initial_pool = "later",
                                                         unseen_range = TRUE)))
record("D", "fit_karst(sparse_joint_control = list(<step-3 options>)) gives the direct fit",
       same_fit(direct, via_karst) && identical(sort(intersect(names(direct$settings), step3)),
                                                c("coefficient_df", "coefficient_prior", "initial_pool", "unseen_range")),
       sprintf("identical() without seconds: %s; settings %s", same_fit(direct, via_karst),
               paste(intersect(names(direct$settings), step3), collapse = ", ")))
explicit <- quiet(do.call(fit_sparse_joint, fit_args(coefficient_prior = "normal", coefficient_df = 7, coefficient_scales = "shared",
                                                     driver_screen = NULL, scale_search = "single", initial_pool = "none",
                                                     unseen_range = FALSE)))
record("D", "every step-3 option given at its default (coefficient_df 7, not read): the fit without them",
       same_fit(explicit, default_fit), sprintf("identical() without seconds: %s", same_fit(explicit, default_fit)))
record("D", "coefficient_df is stored only with \"student\"",
       is.null(explicit$settings$coefficient_df) && identical(direct$settings$coefficient_df, 5),
       sprintf("default: %s; student: %s", format(explicit$settings$coefficient_df), format(direct$settings$coefficient_df)))
expect_error("D", "fit_sparse_joint(initial_p = ): the abbreviation is now ambiguous (initial_prior_override, initial_pool)",
             do.call(fit_sparse_joint, fit_args(initial_p = "majors")), "matches multiple formal arguments")

results <- do.call(rbind, results)
lines <- c("W3.2: guards and pass-through of the step-3 options (lib_s3)",
           sprintf("Run at %s; karst from %s; data set %s", format(Sys.time(), "%Y-%m-%d %H:%M:%S"), find.package("karst"), id),
           "",
           sprintf("%-4s %-1s  %s\n        %s", ifelse(results$pass, "ok", "FAIL"), results$section, results$check, results$detail),
           "", sprintf("%d of %d checks pass", sum(results$pass), nrow(results)))
writeLines(lines, file.path(s3_out, "guards.txt"))
cat(lines, sep = "\n")
