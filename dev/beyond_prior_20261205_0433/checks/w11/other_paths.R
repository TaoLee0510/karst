# W1.1, supplementary to check 2: with every option unset, the code paths that
# the I1 fits do not reach give the same results in lib_bp as in lib_base.
#
#   Rscript checks/w11/other_paths.R bp          the 14 paths with lib_bp
#   Rscript checks/w11/other_paths.R helpers_base | helpers_bp
#                                                the shared helper functions
#   Rscript checks/w11/other_paths.R compare     (loads no karst)
#
# The 14 paths are those of the driver study's checks/w11_other_paths.R, word
# for word and seeded the same way (one small pilot data set, a control with
# 45 states): two time points with "free", "auto", a free balance level and
# the series template; three time points with the anchored, pairwise and
# state-space methods; fit_karst(); fit_sparse_joint_rates(); as_alfak() with
# both targets; predict(). They are compared with the results that script
# saved for lib_base on 2026-12-04 (DRV/checks/out/w11/other_paths/lib_base.rds).
#
# No fit of several data sets is run. Instead, the helper functions that such
# a fit shares with the patched code are called on the same inputs in both
# builds and compared: sparse_joint_domain(), sparse_joint_design(),
# sparse_joint_initial_prior(), sparse_joint_check_coverage(), and the
# problem sparse_joint_problem() builds for each template.

source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "common.R"))
options(warn = 1)
what <- commandArgs(TRUE)[[1L]]
id <- "drv_L10_b_A0_d12_d23_main"

strip <- function(x) {  # drop run times, at any depth
  if (is.list(x) && !is.data.frame(x)) {
    x <- x[setdiff(names(x), "seconds")]
    x[] <- lapply(x, strip)
  }
  x
}

if (what == "compare") {
  bp_setup(NULL)
  base <- readRDS(file.path(bp_drv, "checks", "out", "w11", "other_paths", "lib_base.rds"))
  bp <- bp_read("other_paths", "bp.rds")
  rows <- do.call(rbind, lapply(names(base$results), function(name) {
    b <- base$results[[name]]
    k <- bp$results[[name]]
    data.frame(path = name, kind = if (is.character(b)) "error" else class(b)[[1L]],
               identical = identical(strip(unclass(b)), strip(unclass(k))), stringsAsFactors = FALSE)
  }))
  hb <- bp_read("other_paths", "helpers_base.rds")
  hp <- bp_read("other_paths", "helpers_bp.rds")
  helper_rows <- do.call(rbind, lapply(names(hb), function(name) {
    data.frame(path = paste("helper:", name), kind = class(hb[[name]])[[1L]],
               identical = identical(hb[[name]], hp[[name]]), stringsAsFactors = FALSE)
  }))
  pass <- identical(names(base$results), names(bp$results)) && all(rows$identical) &&
    identical(names(hb), names(hp)) && all(helper_rows$identical)
  all_rows <- rbind(rows, helper_rows)
  lines <- c("W1.1, supplementary to check 2: other code paths with every option unset, lib_bp against lib_base",
             sprintf("Compared at %s; data set %s; lib_base results saved by the driver study at %s", format(Sys.time(), "%Y-%m-%d %H:%M:%S"),
                     base$dataset_id, format(file.mtime(file.path(bp_drv, "checks", "out", "w11", "other_paths", "lib_base.rds")), "%Y-%m-%d %H:%M")),
             "", sprintf("%-58s %-28s %9s", "path", "result", "identical"),
             sprintf("%-58s %-28s %9s", all_rows$path, all_rows$kind, all_rows$identical), "",
             sprintf("%s: identical() in %d of %d paths and %d of %d helper results", if (pass) "PASS" else "FAIL",
                     sum(rows$identical), nrow(rows), sum(helper_rows$identical), nrow(helper_rows)))
  writeLines(lines, file.path(bp_out, "other_paths.txt"))
  cat(lines, sep = "\n")
  quit(save = "no")
}

if (what %in% c("helpers_base", "helpers_bp")) {
  bp_setup(sub("helpers_", "", what))
  out <- list()
  for (data_id in c(id, "drv_L01_a_A3_T50_main")) {
    dataset <- bp_dataset(data_id)
    counts <- dataset$counts
    storage.mode(counts) <- "integer"
    data <- prepare_karst_data(counts, dt = dataset$interval, beta = dataset$beta)
    domain <- karst:::sparse_joint_domain(data$counts, 0.01, 3, 5000, 1L, 8L)
    small <- karst:::sparse_joint_domain(data$counts, 0.01, 3, 60, 1L, 8L)   # max_states binds
    total <- domain$y0 + domain$y1
    centre <- colSums(domain$karyotypes * total) / sum(total)
    out[[paste(data_id, "domain")]] <- domain
    out[[paste(data_id, "domain, max_states 60")]] <- small
    out[[paste(data_id, "major")]] <- karst:::sparse_joint_major(data$counts, 0.01, 3, 5000, 1L, 8L)
    out[[paste(data_id, "design")]] <- karst:::sparse_joint_design(domain$karyotypes, centre, domain$major, 0.85)
    out[[paste(data_id, "initial prior")]] <- karst:::sparse_joint_initial_prior(domain$y0, domain$y1, c(mean = log(1e-5), sd = 3))
    out[[paste(data_id, "initial prior matrix")]] <-
      karst:::sparse_joint_initial_prior_matrix(cbind(domain$y, domain$y1), c(mean = log(1e-5), sd = 3))
    out[[paste(data_id, "coverage")]] <- karst:::sparse_joint_check_coverage(data$counts, 0.01, 3, 5000, 1L, 8L)
    settings <- list(birth_rate = 1, birth_rate_log_sd = 0.05, major_frequency = 0.01, major_count = 3, max_states = 5000,
                     min_cn = 1L, max_cn = 8L, shell_power = 0.85, shell_sd = 0.5,
                     initial_frequency = c(mean = log(1e-5), sd = 3), initial_state = "balance", history = 30,
                     balance_sd = 1, calibration = karst:::sparse_joint_default_calibration,
                     inner_control = list(maxit = 200, tol = 1e-10))
    # The problem of each template. In lib_bp the problem of the two-time-point
    # and series templates has three more elements (the override flags, all 0;
    # `mode` and `scale_names`, both NULL), and for two time points two more
    # data vectors for the template (all 0). They are checked to be that, and
    # taken out before the comparison.
    plain <- function(problem) {
      if (what != "helpers_bp" || problem$template %in% c("pairwise", "state_space")) return(problem)
      stopifnot(all(problem$zeta_override == 0L), is.null(problem$mode), is.null(problem$scale_names),
                all(c("zeta_override", "mode", "scale_names") %in% names(problem)))
      problem[c("zeta_override", "mode", "scale_names")] <- NULL
      if (problem$template == "pair") {
        stopifnot(all(problem$tmb_data$zeta_override == 0L), all(problem$tmb_data$residual_group == 0L),
                  length(problem$tmb_data$zeta_override) == length(problem$tmb_data$y0),
                  length(problem$tmb_data$residual_group) == length(problem$tmb_data$y0))
        problem$tmb_data[c("zeta_override", "residual_group")] <- NULL
      } else {
        stopifnot(!any(c("zeta_override", "residual_group") %in% names(problem$tmb_data)))
      }
      problem
    }
    out[[paste(data_id, "problem, two time points")]] <- plain(karst:::sparse_joint_problem(data, settings))
    out[[paste(data_id, "problem, two time points, free")]] <-
      plain(karst:::sparse_joint_problem(data, utils::modifyList(settings, list(initial_state = "free"))))
    out[[paste(data_id, "problem, series template")]] <-
      plain(karst:::sparse_joint_problem(data, c(settings, list(template = "series"))))
    counts3 <- cbind(counts, counts[, 2L])
    data3 <- prepare_karst_data(counts3, beta = dataset$beta, times = c(0, dataset$interval, 2 * dataset$interval))
    for (extra in list(list(intermediate = "majors", intermediate_weight = 1), list(intermediate = "all"),
                       list(series = "pairwise", pair_history = "age"), list(series = "state_space"))) {
      label <- paste(data_id, "problem, three time points,", paste(names(extra)[[1L]], extra[[1L]]))
      out[[label]] <- plain(karst:::sparse_joint_problem(data3, c(settings, extra)))
    }
  }
  bp_save(out, "other_paths", paste0(what, ".rds"))
  cat(length(out), "helper results saved\n")
  quit(save = "no")
}

if (what != "bp") stop("unknown mode ", what)
bp_setup("bp", wrapper = TRUE)
dataset <- bp_dataset(id)
counts <- dataset$counts
storage.mode(counts) <- "integer"
counts3 <- cbind(counts, counts[, 2L])
colnames(counts3) <- c("0", as.character(dataset$interval), as.character(2 * dataset$interval))
times3 <- c(0, dataset$interval, 2 * dataset$interval)
two <- function(...) c(list(counts, dt = dataset$interval, beta = dataset$beta, birth_rate = 1, min_cn = 1L, max_cn = 8L), list(...))
three <- function(...) c(list(counts3, times = times3, beta = dataset$beta, birth_rate = 1, min_cn = 1L, max_cn = 8L), list(...))
quiet <- function(expr) withCallingHandlers(expr, warning = function(w) invokeRestart("muffleWarning"))

# From here to the loop: the driver study's checks/w11_other_paths.R, word for word.
paths <- list(
  two_balance = function() do.call(fit_sparse_joint, two(initial_state = "balance")),
  two_free = function() do.call(fit_sparse_joint, two(initial_state = "free")),
  two_auto = function() do.call(fit_sparse_joint, two(initial_state = "auto")),
  two_balance_level_free = function() do.call(fit_sparse_joint, two(initial_state = "balance", balance_level = "free")),
  two_series_template = function() {
    options(karst.sparse_joint_template = "series")
    on.exit(options(karst.sparse_joint_template = NULL))
    do.call(fit_sparse_joint, two(initial_state = "balance"))
  },
  three_anchored_majors = function() do.call(fit_sparse_joint, three(initial_state = "balance")),
  three_anchored_all = function() do.call(fit_sparse_joint, three(initial_state = "balance", intermediate = "all")),
  three_pairwise = function() do.call(fit_sparse_joint, three(initial_state = "balance", series = "pairwise")),
  three_state_space = function() do.call(fit_sparse_joint, three(initial_state = "balance", series = "state_space")),
  fit_karst = function() fit_karst(counts, dt = dataset$interval, beta = dataset$beta,
                                   sparse_joint_control = list(birth_rate = 1, min_cn = 1L, max_cn = 8L)),
  rates = function() {
    fit <- fit_sparse_joint_rates(counts, dt = dataset$interval, beta = dataset$beta, min_cn = 1L, max_cn = 8L,
                                  initial_state = "balance", birth_rate_range = c(0.5, 2))
    list(fit = fit, prediction = stats::predict(fit, dataset$nodes$karyotype[1:300]))
  },
  as_alfak_model = function() as_alfak(do.call(fit_sparse_joint, two(initial_state = "balance")), minobs = 2, seed = 1L),
  as_alfak_own = function() as_alfak(do.call(fit_sparse_joint, two(initial_state = "balance")), minobs = 2, seed = 1L,
                                     xval_target = "own"),
  predict_two_balance = function() stats::predict(do.call(fit_sparse_joint, two(initial_state = "balance")),
                                                  dataset$nodes$karyotype)
)
results <- list()
seconds <- numeric(0)
for (name in names(paths)) {
  rc_task_init(paste("w11_other_paths", id, name, sep = "|"))
  started <- proc.time()[["elapsed"]]
  results[[name]] <- tryCatch(quiet(paths[[name]]()), error = function(e) paste("error:", conditionMessage(e)))
  seconds[[name]] <- proc.time()[["elapsed"]] - started
  cat(sprintf("%-28s %6.1f s  %s\n", name, seconds[[name]],
              if (is.character(results[[name]])) results[[name]] else class(results[[name]])[[1L]]))
}
bp_save(list(lib = what, dataset_id = id, results = results, seconds = seconds, karst = find.package("karst")),
        "other_paths", "bp.rds")
