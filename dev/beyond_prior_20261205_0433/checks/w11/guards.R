# W1.1 check 4 (second half): the combinations and paths that must stop, and
# the pass-through of the options (lib_bp). Light: errors before any fit, and
# a few fits of a 45-state data set.
#
#   Rscript checks/w11/guards.R
#
# A  values that are not valid stop before any fit
# B  every option stops outside the two-time-point template, with
#    initial_state = "auto" and with balance_level = "free"; so do
#    fit_sparse_joint_rates(), alfak_compat(), as_alfak() and the fit of
#    several data sets
# C  combinations that are not meaningful stop
# D  pass-through: fit_karst(); the options in the fit's settings; a fit
#    without options has none of the study's settings
# Writes out/guards.txt.

source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "common.R"))
options(warn = 1)
bp_setup("bp")
source(file.path(bp_study, "checks", "w11", "opt_lib.R"))

id <- "drv_L10_b_A0_d12_d23_main"
dataset <- bp_dataset(id)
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
frame <- bp_override_frame(dataset)
step <- bp_driver_step(dataset)
# One value per option that is not its default.
set <- list(initial_centring = "none", initial_prior_override = frame, history_combine = "average",
            driver_step = step, chromosome_effect = "gain_loss", domain = "two_step", domain_observed = "residual",
            major_residual_scale = "separate")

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
         sprintf("%.2f s: %s", elapsed, substr(outcome, 1L, 130L)))
}

# ---- A: values ---------------------------------------------------------------
for (name in c("initial_centring", "history_combine", "chromosome_effect", "domain", "domain_observed",
               "major_residual_scale")) {
  expect_error("A", sprintf("%s = \"x\"", name), do.call(fit_sparse_joint, do.call(fit_args, stats::setNames(list("x"), name))),
               "should be one of")
}
bad_frames <- list(
  "a list, not a data frame" = list(karyotype = "2.2", mean = 0, sd = 1),
  "no column sd" = frame[c("karyotype", "mean")],
  "no rows" = frame[0, ],
  "a karyotype twice" = rbind(frame[1, ], frame[1, ]),
  "sd 0" = transform(frame, sd = 0),
  "mean NA" = transform(frame, mean = NA_real_),
  "a malformed label" = transform(frame[1, ], karyotype = "2.2.x"))
for (name in names(bad_frames)) {
  expect_error("A", paste("initial_prior_override:", name),
               do.call(fit_sparse_joint, fit_args(initial_prior_override = bad_frames[[name]])),
               if (name == "a malformed label") "Malformed karyotype label" else "initial_prior_override")
}
far <- data.frame(karyotype = paste(rep(8, 22), collapse = "."), mean = 0, sd = 0.1)
expect_error("A", "initial_prior_override: lists no state of the domain",
             do.call(fit_sparse_joint, fit_args(initial_prior_override = far)), "lists no state of the model domain",
             seconds = 5)
bad_steps <- list(
  "no direction" = step[c("chromosome", "reference")],
  "chromosome 23" = list(chromosome = 23, reference = 2, direction = 1),
  "chromosome 0" = list(chromosome = 0, reference = 2, direction = 1),
  "a chromosome twice" = list(chromosome = c(3, 3), reference = c(2, 2), direction = c(1, 1)),
  "direction 2" = list(chromosome = 3, reference = 2, direction = 2),
  "lengths differ" = list(chromosome = c(3, 4), reference = 2, direction = 1),
  "chromosome 1.5" = list(chromosome = 1.5, reference = 2, direction = 1),
  "a number, not a list" = 3)
for (name in names(bad_steps)) {
  expect_error("A", paste("driver_step:", name), do.call(fit_sparse_joint, fit_args(driver_step = bad_steps[[name]])),
               "driver_step")
}

# ---- B: templates and callers ----------------------------------------------------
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
  one <- set[name]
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
               if (name == "history_combine") "needs the balance prior" else "not available with `initial_state = \"auto\"`")
  expect_error("B", sprintf("%s with balance_level = \"free\"", name),
               do.call(fit_sparse_joint, do.call(fit_args, c(one, list(balance_level = "free")))),
               "not available with `initial_state = \"auto\"` or `balance_level = \"free\"`")
  stored <- c(default_fit$settings, one)
  for (template in list(list(intermediate = "all"), list(series = "pairwise"), list(series = "state_space"))) {
    expect_error("B", sprintf("%s in stored settings, sparse_joint_problem() with %s = %s", name, names(template),
                              template[[1L]]),
                 karst:::sparse_joint_problem(data3, c(stored, template)), "two-time-point template only")
  }
  expect_error("B", sprintf("fit_sparse_joint_rates(%s = )", name), do.call(fit_sparse_joint_rates, c(rate_args, one)),
               sprintf("does not take `%s`", name))
  expect_error("B", sprintf("alfak_compat(%s = )", name),
               do.call(alfak_compat, c(list(yi, file.path(tempdir(), "alfak_compat"), pm = dataset$beta, birth_rate = 1,
                                            min_cn = 1L, max_cn = 8L), one)),
               sprintf("does not take `%s`", name))
  with_setting <- default_fit
  with_setting$settings[[name]] <- set[[name]]
  expect_error("B", sprintf("as_alfak() of a fit with %s in its settings", name), as_alfak(with_setting, minobs = 2),
               sprintf("not available for a fit with `%s`", name))
  expect_error("B", sprintf("the fit of several data sets with %s: no such argument", name),
               do.call(fit_sparse_joint_cohort, c(list(list(a = counts, b = counts), dt = dt), one)), "unused argument")
}
# Partial names, as R would match them.
partial <- list(initial_c = "none", initial_p = frame, history_c = "average", driver_s = step, chromosome = "gain_loss",
                domain_o = "residual", major_r = "separate")
for (name in names(partial)) {
  expect_error("B", sprintf("fit_sparse_joint_rates(%s = ), a partial name", name),
               do.call(fit_sparse_joint_rates, c(rate_args, partial[name])), "does not take")
}
# Exact names of other arguments that start an option's name are not refused
# as options: `history` (of history_combine) and `domain` (itself an option).
record("B", "sparse_joint_bp_given(): `history = 5` is not an option; `domain = \"two_step\"` is",
       identical(karst:::sparse_joint_bp_given(list(history = 5)), character(0)) &&
         identical(karst:::sparse_joint_bp_given(list(domain = "two_step")), "domain") &&
         identical(karst:::sparse_joint_bp_given(list(5, dt = 1, initial_state = "free")), character(0)) &&
         identical(karst:::sparse_joint_bp_given(list(domain = NULL)), character(0)),
       "by the helper")

# ---- C: combinations that are not meaningful -------------------------------------
expect_error("C", "driver_step with chromosome_effect = \"gain_loss\" (C1 with C2)",
             do.call(fit_sparse_joint, fit_args(driver_step = step, chromosome_effect = "gain_loss")),
             "cannot be combined")
expect_error("C", "history_combine = \"average\" with initial_state = \"free\" (B8 without the balance prior)",
             do.call(fit_sparse_joint, fit_args(history_combine = "average", initial_state = "free")),
             "needs the balance prior")
expect_error("C", "history_combine = \"average\" with one history (B8 with B1 or B2)",
             do.call(fit_sparse_joint, fit_args(history_combine = "average", history = dt)),
             "needs the balance prior")
expect_error("C", "predict(history_combine = \"average\") of a fit made with \"choose\"",
             stats::predict(default_fit, dataset$nodes$karyotype[1:5], history_combine = "average"),
             "holds no candidate histories")

# ---- D: pass-through ---------------------------------------------------------------
study_options <- names(set)
record("D", "a fit without options has none of the study's settings, and predict() takes history_combine = \"choose\"",
       !length(intersect(names(default_fit$settings), study_options)) && is.null(default_fit$history_average) &&
         is.null(default_fit$trend$columns) && is.null(default_fit$trend$mode) &&
         identical(names(default_fit$trend$scales), c("dosage", "curvature", "interaction", "residual")) &&
         identical(stats::predict(default_fit, dataset$nodes$karyotype[1:50], history_combine = "choose"),
                   stats::predict(default_fit, dataset$nodes$karyotype[1:50])),
       sprintf("settings: %s", paste(names(default_fit$settings), collapse = ", ")))
same_fit <- function(a, b) identical(bp_without_seconds(a), bp_without_seconds(b))
direct <- quiet(do.call(fit_sparse_joint, fit_args(initial_centring = "none", major_residual_scale = "separate")))
via_karst <- quiet(fit_karst(counts, dt = dt, beta = dataset$beta,
                             sparse_joint_control = list(birth_rate = 1, min_cn = 1L, max_cn = 8L, initial_state = "balance",
                                                         initial_centring = "none", major_residual_scale = "separate")))
record("D", "fit_karst(sparse_joint_control = list(<options>)) gives the direct fit",
       same_fit(direct, via_karst) && identical(sort(intersect(names(direct$settings), study_options)),
                                                c("initial_centring", "major_residual_scale")),
       sprintf("identical() without seconds: %s; settings %s", same_fit(direct, via_karst),
               paste(intersect(names(direct$settings), study_options), collapse = ", ")))
# Explicit defaults are the fit without them.
explicit <- quiet(do.call(fit_sparse_joint, fit_args(
  initial_centring = "later", initial_prior_override = NULL, history_combine = "choose", driver_step = NULL,
  chromosome_effect = "dosage_curvature", domain = "neighbours", domain_observed = "drop",
  major_residual_scale = "shared")))
record("D", "every option given at its default: the fit without them", same_fit(explicit, default_fit),
       sprintf("identical() without seconds: %s", same_fit(explicit, default_fit)))
# driver_step given unsorted and as doubles is stored sorted, as integers.
unsorted <- quiet(do.call(fit_sparse_joint, fit_args(driver_step = list(chromosome = c(17, 2), reference = c(2, 2),
                                                                         direction = c(-1, 1)))))
record("D", "driver_step = (17, 2) as doubles: stored by chromosome, as integers; 44 columns",
       identical(unsorted$settings$driver_step, list(chromosome = c(2L, 17L), reference = c(2L, 2L), direction = c(1L, -1L))) &&
         length(unsorted$trend$coefficients) == 44L &&
         identical(unsorted$trend$columns$name[c(3L, 18L)], c("step_chr2", "step_chr17")),
       sprintf("stored: chromosome %s, direction %s; %d coefficients; columns 3 and 18: %s",
               paste(unsorted$settings$driver_step$chromosome, collapse = ","),
               paste(unsorted$settings$driver_step$direction, collapse = ","), length(unsorted$trend$coefficients),
               paste(unsorted$trend$columns$name[c(3L, 18L)], collapse = ", ")))
# New formals make some abbreviations ambiguous (errors, not other fits).
expect_error("D", "fit_sparse_joint(driver = ): the abbreviation is now ambiguous (driver_chromosomes, driver_step)",
             do.call(fit_sparse_joint, fit_args(driver = 3)), "matches multiple formal arguments")

results <- do.call(rbind, results)
lines <- c("W1.1: guards and pass-through of the beyond-prior options (lib_bp)",
           sprintf("Run at %s; karst from %s; data set %s", format(Sys.time(), "%Y-%m-%d %H:%M:%S"), find.package("karst"), id),
           "",
           sprintf("%-4s %-1s  %s\n        %s", ifelse(results$pass, "ok", "FAIL"), results$section, results$check, results$detail),
           "", sprintf("%d of %d checks pass", sum(results$pass), nrow(results)))
writeLines(lines, file.path(bp_out, "guards.txt"))
cat(lines, sep = "\n")
