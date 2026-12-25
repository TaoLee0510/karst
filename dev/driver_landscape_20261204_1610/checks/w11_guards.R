# W1.1: the option's guards and pass-through in the patched build (lib_known).
# Supplementary to gates I1-I3; light (a few small fits).
#
#   Rscript checks/w11_guards.R
#
# Needs checks/out/w11/known_set/drv_L01_a_A3_T50_main.rds (from w11_run.sh).
# Writes checks/out/w11/guards.txt.
#
# A  values that are not chromosome indices stop before any fit
# B  every template but the two-time-point one stops; so do
#    fit_sparse_joint_rates(), alfak_compat() and as_alfak()
# C  the option passes through fit_karst() and through the fits that
#    fit_sparse_joint() makes of itself; indices are stored sorted

source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "w11_common.R"))
options(warn = 1)
w11_setup("lib_known")
library(karst)

id <- "drv_L01_a_A3_T50_main"
dataset <- w11_dataset(id)
counts <- dataset$counts
storage.mode(counts) <- "integer"
driver <- dl_driver_chromosomes(dataset)
known <- w11_read("known_set", paste0(id, ".rds"))$wrapper$fit
fit_args <- function(...) c(list(counts, dt = dataset$interval, beta = dataset$beta, birth_rate = 1, min_cn = 1L, max_cn = 8L,
                                 initial_state = "balance"), list(...))
counts3 <- cbind(counts, counts[, 2L])
colnames(counts3) <- c("0", "11", "22")

results <- list()
record <- function(section, label, pass, detail) {
  results[[length(results) + 1L]] <<- data.frame(section = section, check = label, pass = isTRUE(pass), detail = detail,
                                                 stringsAsFactors = FALSE)
}
# `expr` must stop with a message matching `pattern`, within `seconds` (no fit).
expect_error <- function(section, label, expr, pattern, seconds = 2) {
  started <- proc.time()[["elapsed"]]
  outcome <- tryCatch({ force(expr); "no error" }, error = function(e) conditionMessage(e))
  elapsed <- proc.time()[["elapsed"]] - started
  record(section, label, grepl(pattern, outcome, fixed = TRUE) && elapsed <= seconds,
         sprintf("%.2f s: %s", elapsed, substr(outcome, 1L, 110L)))
}

# ---- A: values -------------------------------------------------------------
bad <- list("0" = 0, "23" = 23, "1.5" = 1.5, "NA" = NA_integer_, "c(11, 11)" = c(11, 11), "\"11\"" = "11",
            "integer(0)" = integer(0), "TRUE" = TRUE, "Inf" = Inf, "-1" = -1, "c(3, NA)" = c(3, NA))
for (name in names(bad)) {
  expect_error("A", paste("driver_chromosomes =", name),
               do.call(fit_sparse_joint, fit_args(driver_chromosomes = bad[[name]])),
               "must be NULL or distinct whole numbers between 1 and 22")
}
k <- karst:::parse_karyotypes(known$summary$karyotype)
expect_error("A", "sparse_joint_design(): index 23", karst:::sparse_joint_design(k, known$trend$centre, known$trend$major, 0.85, 23L),
             "Internal error")
expect_error("A", "sparse_joint_design(): not an integer", karst:::sparse_joint_design(k, known$trend$centre, known$trend$major, 0.85, 11),
             "Internal error")

# ---- B: templates and callers ----------------------------------------------
three <- function(...) c(list(counts3, times = c(0, 11, 22), beta = dataset$beta, birth_rate = 1, min_cn = 1L, max_cn = 8L,
                              initial_state = "balance", driver_chromosomes = driver), list(...))
for (series in c("anchored", "pairwise", "state_space")) {
  expect_error("B", paste("three time points, series =", series), do.call(fit_sparse_joint, three(series = series)),
               "implemented for two time points only")
}
options(karst.sparse_joint_template = "series")
expect_error("B", "two time points, option karst.sparse_joint_template = \"series\"",
             do.call(fit_sparse_joint, fit_args(driver_chromosomes = driver)), "implemented for two time points only")
options(karst.sparse_joint_template = NULL)
data3 <- prepare_karst_data(counts3, beta = dataset$beta, times = c(0, 11, 22))
expect_error("B", "sparse_joint_problem(): stored settings with the option, series template",
             karst:::sparse_joint_problem(data3, c(known$settings, list(intermediate = "all"))),
             "two-time-point template only")
expect_error("B", "sparse_joint_problem(): stored settings with the option, pairwise template",
             karst:::sparse_joint_problem(data3, c(known$settings, list(series = "pairwise"))),
             "two-time-point template only")
expect_error("B", "sparse_joint_problem(): stored settings with the option, state-space template",
             karst:::sparse_joint_problem(data3, c(known$settings, list(series = "state_space"))),
             "two-time-point template only")
rate_args <- c(list(counts, dt = dataset$interval, beta = dataset$beta, min_cn = 1L, max_cn = 8L, initial_state = "balance"),
               list(birth_rate_range = c(0.5, 2)))
expect_error("B", "fit_sparse_joint_rates(driver_chromosomes = )",
             do.call(fit_sparse_joint_rates, c(rate_args, list(driver_chromosomes = driver))), "does not take `driver_chromosomes`")
expect_error("B", "fit_sparse_joint_rates(driver = ), a partial name",
             do.call(fit_sparse_joint_rates, c(rate_args, list(driver = driver))), "does not take `driver_chromosomes`")
yi <- list(x = counts, dt = 1)
colnames(yi$x) <- c("0", as.character(dataset$interval))
expect_error("B", "alfak_compat(driver_chromosomes = )",
             alfak_compat(yi, file.path(tempdir(), "alfak_compat"), pm = dataset$beta, birth_rate = 1, min_cn = 1L, max_cn = 8L,
                          driver_chromosomes = driver), "does not take `driver_chromosomes`")
expect_error("B", "as_alfak() of a fit with the option", as_alfak(known), "not available for a fit with `driver_chromosomes`")
# The cohort function has no such argument: R itself refuses it, before any fit.
expect_error("B", "fit_sparse_joint_cohort(driver_chromosomes = ): no such argument",
             fit_sparse_joint_cohort(list(a = counts, b = counts), dt = dataset$interval, driver_chromosomes = driver),
             "unused argument")
# A new formal that starts with "d": the abbreviation `d =` no longer means `dt`.
expect_error("B", "fit_sparse_joint(d = ): the abbreviation of dt is now ambiguous (an error, not another fit)",
             fit_sparse_joint(counts, d = dataset$interval, beta = dataset$beta), "matches multiple formal arguments")

# ---- C: pass-through ---------------------------------------------------------
quiet <- function(expr) withCallingHandlers(expr, karst_convergence_warning = function(w) invokeRestart("muffleWarning"))
same_fit <- function(a, b) {
  a$diagnostics$seconds <- b$diagnostics$seconds <- NULL
  identical(a, b)
}
via_karst <- quiet(fit_karst(counts, dt = dataset$interval, beta = dataset$beta,
                             sparse_joint_control = list(birth_rate = 1, min_cn = 1L, max_cn = 8L, initial_state = "balance",
                                                         driver_chromosomes = as.numeric(driver))))
record("C", "fit_karst(sparse_joint_control = list(driver_chromosomes = )) gives the wrapper's \"driver known\" fit",
       same_fit(via_karst, known), sprintf("identical() without seconds: %s", same_fit(via_karst, known)))
unsorted <- quiet(do.call(fit_sparse_joint, fit_args(driver_chromosomes = c(17, 2, driver))))
expected_three <- sort(as.integer(c(17, 2, driver)))
group <- karst:::sparse_joint_rebuild(unsorted)$problem$tmb_data$coef_group
record("C", "driver_chromosomes = c(17, 2, driver), unsorted doubles: stored sorted, six columns in group 3",
       identical(unsorted$settings$driver_chromosomes, expected_three) &&
         identical(which(group == 3L), c(1L + expected_three, 23L + expected_three)) && sum(group == 3L) == 6L,
       sprintf("settings: %s; group 3 at columns %s; convergence %d", paste(unsorted$settings$driver_chromosomes, collapse = ","),
               paste(which(group == 3L), collapse = ","), unsorted$diagnostics$convergence))
for (state in c("free", "auto")) {
  arguments <- fit_args(driver_chromosomes = driver)
  arguments$initial_state <- state
  fit <- quiet(do.call(fit_sparse_joint, arguments))
  rebuilt <- karst:::sparse_joint_rebuild(fit)
  record("C", sprintf("initial_state = \"%s\" with the option (same template): runs, settings kept, stored mode stationary", state),
         identical(fit$settings$driver_chromosomes, driver) && sum(rebuilt$problem$tmb_data$coef_group == 3L) == 2L &&
           fit$trend$scales[["interaction"]] == 1 && rebuilt$solver$gradient < 1e-6,
         sprintf("fitted state %s; gradient at the stored mode %.2e; convergence %d", fit$diagnostics$initial_state,
                 rebuilt$solver$gradient, fit$diagnostics$convergence))
}
# predict() of the stored fit, again: the wrapper's predictions.
saved <- w11_read("known_set", paste0(id, ".rds"))
again <- stats::predict(known, dataset$nodes$karyotype)
record("C", "predict() of the saved \"driver known\" fit reproduces the wrapper's predictions",
       identical(again$relative_fitness, saved$wrapper$prediction$fitness) && identical(again, saved$full_prediction),
       sprintf("%d scored karyotypes", nrow(again)))

results <- do.call(rbind, results)
lines <- c("W1.1: guards and pass-through of `driver_chromosomes` (lib_known)",
           sprintf("Run at %s; karst from %s", format(Sys.time(), "%Y-%m-%d %H:%M:%S"), find.package("karst")), "",
           sprintf("%-4s %-1s  %s\n        %s", ifelse(results$pass, "ok", "FAIL"), results$section, results$check, results$detail),
           "", sprintf("%d of %d checks pass", sum(results$pass), nrow(results)))
writeLines(lines, file.path(w11_out, "guards.txt"))
cat(lines, sep = "\n")
