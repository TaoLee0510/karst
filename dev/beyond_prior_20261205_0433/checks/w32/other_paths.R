# W3.2, supplementary to check 2: with every option unset, the code paths that the I1 fits do not
# reach give the same results in lib_s3 as before.
#
#   Rscript checks/w32/other_paths.R s3            the 14 paths with lib_s3
#   Rscript checks/w32/other_paths.R helpers_bp | helpers_s3
#                                                  the shared helper functions and problems
#   Rscript checks/w32/other_paths.R compare       (loads no karst)
#
# The 14 paths are those of W1.1's checks/w11/other_paths.R (the driver study's checks/w11_other_paths.R),
# word for word and seeded the same way (one control with 45 states): two time points with "free",
# "auto", a free balance level and the series template; three time points with the anchored, pairwise
# and state-space methods; fit_karst(); fit_sparse_joint_rates(); as_alfak() with both targets;
# predict(). They are compared with the results the driver study saved for lib_base on 2026-12-04
# (which W1.1 showed identical for lib_bp: checks/w11/out/other_paths.txt) and with W1.1's lib_bp
# results (checks/w11/out/other_paths/bp.rds).
#
# The helpers that other fits share with the patched code are called on the same inputs in a lib_bp and
# a lib_s3 process and compared: sparse_joint_domain(), sparse_joint_major(), sparse_joint_design(),
# the initial priors, sparse_joint_check_coverage(), and the problem sparse_joint_problem() builds for
# each template. In lib_s3 the problem of two time points has the step-3 data of the template (all 0
# or neutral), the parameter `zeta_level` (mapped off) and the element `initial_pool` (an empty pool);
# the series problem the element `initial_pool` (NULL). They are checked to be that and taken out.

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
  s3_setup(NULL)
  base <- readRDS(file.path(s3_drv, "checks", "out", "w11", "other_paths", "lib_base.rds"))
  bp <- readRDS(file.path(s3_study, "checks", "w11", "out", "other_paths", "bp.rds"))
  s3 <- s3_read("other_paths", "s3.rds")
  rows <- do.call(rbind, lapply(names(base$results), function(name) {
    b <- base$results[[name]]
    k <- s3$results[[name]]
    data.frame(path = name, kind = if (is.character(b)) "error" else class(b)[[1L]],
               identical_lib_base = identical(strip(unclass(b)), strip(unclass(k))),
               identical_lib_bp = identical(strip(unclass(bp$results[[name]])), strip(unclass(k))), stringsAsFactors = FALSE)
  }))
  hb <- s3_read("other_paths", "helpers_bp.rds")
  hs <- s3_read("other_paths", "helpers_s3.rds")
  helper_rows <- do.call(rbind, lapply(names(hb), function(name) {
    data.frame(path = paste("helper:", name), kind = class(hb[[name]])[[1L]],
               identical_lib_base = NA, identical_lib_bp = identical(hb[[name]], hs[[name]]), stringsAsFactors = FALSE)
  }))
  pass <- identical(names(base$results), names(s3$results)) && all(rows$identical_lib_base) && all(rows$identical_lib_bp) &&
    identical(names(hb), names(hs)) && all(helper_rows$identical_lib_bp)
  all_rows <- rbind(rows, helper_rows)
  lines <- c("W3.2, supplementary to check 2: other code paths with every option unset, lib_s3 against lib_base (saved) and lib_bp",
             sprintf("Compared at %s; data set %s", format(Sys.time(), "%Y-%m-%d %H:%M:%S"), base$dataset_id),
             "", sprintf("%-62s %-24s %10s %10s", "path", "result", "= lib_base", "= lib_bp"),
             sprintf("%-62s %-24s %10s %10s", all_rows$path, all_rows$kind, all_rows$identical_lib_base, all_rows$identical_lib_bp), "",
             sprintf("%s: identical() in %d of %d paths (against lib_base and lib_bp) and %d of %d helper results (against lib_bp)",
                     if (pass) "PASS" else "FAIL", sum(rows$identical_lib_base & rows$identical_lib_bp), nrow(rows),
                     sum(helper_rows$identical_lib_bp), nrow(helper_rows)))
  writeLines(lines, file.path(s3_out, "other_paths.txt"))
  cat(lines, sep = "\n")
  quit(save = "no")
}

if (what %in% c("helpers_bp", "helpers_s3")) {
  s3_setup(sub("helpers_", "", what))
  out <- list()
  for (data_id in c(id, "drv_L01_a_A3_T50_main")) {
    dataset <- s3_dataset(data_id)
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
    plain <- function(problem) {
      if (what != "helpers_s3" || problem$template %in% c("pairwise", "state_space")) return(problem)
      stopifnot("initial_pool" %in% names(problem))
      if (problem$template == "pair") {
        td <- problem$tmb_data
        n <- length(td$y0)
        group <- td$coef_group
        stopifnot(!any(problem$initial_pool$pool),
                  identical(td$coef_student, rep(0L, length(group))), identical(td$coef_df, 0),
                  identical(td$coef_information, 0L), identical(td$coef_weight, rep(1, length(group))),
                  identical(td$coef_scale, as.integer(ifelse(group %in% 1:3, group - 1L, 0L))),
                  identical(td$zeta_pool, rep(0L, n)), identical(td$pool_level, 0L), identical(td$pool_sd, 1),
                  identical(td$pool_mean, log(sum(td$y0)) + log(1e-5)), identical(td$pool_mean_sd, 3),
                  identical(problem$parameters$zeta_level, td$pool_mean), is.na(problem$map$zeta_level),
                  !"zeta_level" %in% problem$random)
        problem$tmb_data[c("coef_student", "coef_df", "coef_information", "coef_weight", "coef_scale", "zeta_pool",
                           "pool_level", "pool_sd", "pool_mean", "pool_mean_sd")] <- NULL
        problem$parameters$zeta_level <- NULL
        problem$map$zeta_level <- NULL
      } else {
        stopifnot(is.null(problem$initial_pool),
                  !any(c("coef_student", "coef_scale", "zeta_pool") %in% names(problem$tmb_data)),
                  is.null(problem$parameters$zeta_level))
      }
      problem["initial_pool"] <- NULL
      problem
    }
    out[[paste(data_id, "problem, two time points")]] <- plain(karst:::sparse_joint_problem(data, settings))
    out[[paste(data_id, "problem, two time points, free")]] <-
      plain(karst:::sparse_joint_problem(data, utils::modifyList(settings, list(initial_state = "free"))))
    out[[paste(data_id, "problem, two time points, driver_chromosomes 3")]] <-
      plain(karst:::sparse_joint_problem(data, c(settings, list(driver_chromosomes = 3L))))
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
  s3_save(out, "other_paths", paste0(what, ".rds"))
  cat(length(out), "helper results saved\n")
  quit(save = "no")
}

if (what != "s3") stop("unknown mode ", what)
s3_setup("s3", wrapper = TRUE)
dataset <- s3_dataset(id)
counts <- dataset$counts
storage.mode(counts) <- "integer"
counts3 <- cbind(counts, counts[, 2L])
colnames(counts3) <- c("0", as.character(dataset$interval), as.character(2 * dataset$interval))
times3 <- c(0, dataset$interval, 2 * dataset$interval)
two <- function(...) c(list(counts, dt = dataset$interval, beta = dataset$beta, birth_rate = 1, min_cn = 1L, max_cn = 8L), list(...))
three <- function(...) c(list(counts3, times = times3, beta = dataset$beta, birth_rate = 1, min_cn = 1L, max_cn = 8L), list(...))
quiet <- function(expr) withCallingHandlers(expr, warning = function(w) invokeRestart("muffleWarning"))

# From here to the loop: W1.1's checks/w11/other_paths.R (the driver study's checks/w11_other_paths.R), word for word.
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
s3_save(list(lib = what, dataset_id = id, results = results, seconds = seconds, karst = find.package("karst")),
        "other_paths", "s3.rds")
