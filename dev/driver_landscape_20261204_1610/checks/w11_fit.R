# W1.1 gates: one fit of one pilot data set with one build.
#
#   Rscript checks/w11_fit.R <mode> <dataset_id>
#
#   base_unset   lib_base,  option unset: the study wrapper dl_karst_fit() in a
#                fresh process (I1, base side; I3, wrapper side), then the
#                benchmark's own stt_run_method() in the same process (I3)
#   known_unset  lib_known, option unset: dl_karst_fit() (I1, patched side)
#   known_set    lib_known, option set to the data set's drivers:
#                dl_karst_fit() (I2, full fit)
#
# Saves checks/out/w11/<mode>/<dataset_id>.rds: the wrapper's result with the
# whole fit, predict() on the scored karyotypes with all its columns, the
# model's own report of the trend at the stored mode (to check the extract),
# and for base_unset the benchmark wrapper's result and task record.

source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "w11_common.R"))
options(warn = 1)
args <- commandArgs(TRUE)
mode <- args[[1L]]
id <- args[[2L]]
if (!mode %in% c("base_unset", "known_unset", "known_set")) stop("unknown mode ", mode)
w11_setup(if (mode == "base_unset") "lib_base" else "lib_known", benchmark_methods = mode == "base_unset")

dataset <- w11_dataset(id)
method <- if (mode == "known_set") dl_karst_method(dl_driver_chromosomes(dataset)) else dl_karst_method()
cat("mode:", mode, " data set:", id, "\n")
cat("task key:", dl_karst_task_key(dataset, method), "\n")

out <- list(mode = mode, dataset_id = id)
out$wrapper <- dl_karst_fit(dataset, method = method, keep_fit = TRUE)
cat("wrapper:", out$wrapper$status, round(out$wrapper$seconds, 1), "s;", out$wrapper$detail, "\n")
if (!identical(out$wrapper$status, "ok")) {
  w11_save(out, mode, paste0(id, ".rds"))
  stop("the fit failed: ", out$wrapper$detail)
}
fit <- out$wrapper$fit

# predict() with all its columns, for I1.
out$full_prediction <- stats::predict(fit, dataset$nodes$karyotype)

# The fit's own problem rebuilt from its stored settings and mode
# (sparse_joint_rebuild(), as as_alfak() does): the coefficient groups, the
# fixed and fitted log scales, the trend the template reports at the stored
# mode, and the largest gradient of the joint objective over the latent
# variables there (near 0 only if the rebuilt problem is the fitted one).
rebuilt <- karst:::sparse_joint_rebuild(fit)
report <- rebuilt$objective$report(rebuilt$objective$env$par)
out$rebuild <- list(coef_group = rebuilt$problem$tmb_data$coef_group,
                    problem_log_scale = rebuilt$problem$parameters$log_scale,
                    trend = as.numeric(report$trend),
                    gradient = rebuilt$solver$gradient,
                    joint_at_mode = as.numeric(rebuilt$objective$env$f(rebuilt$objective$env$par, order = 0)))
# Negative control for a "driver known" fit: the same stored mode in the
# problem without the option. The stored mode is then not a stationary point.
if (mode == "known_set") {
  without <- fit
  without$settings$driver_chromosomes <- NULL
  control <- karst:::sparse_joint_rebuild(without)
  out$rebuild$gradient_without_option <- control$solver$gradient
}

if (mode == "base_unset") {
  config <- stt_config()
  bench_method <- config$methods$karst_sparse_joint_balance
  out$method_identical <- identical(method, bench_method)
  work_dir <- file.path(tempdir(), id)
  dir.create(work_dir, recursive = TRUE)
  out$bench <- stt_run_method(bench_method, dataset, dataset$nodes, work_dir)
  out$bench_task <- suppressWarnings(rc_task_info())[c("task_key", "task_seed", "stages")]
  cat("benchmark:", out$bench$status, round(out$bench$seconds, 1), "s;", out$bench$detail, "\n")
}
out$session <- list(r = R.version.string, tmb = as.character(utils::packageVersion("TMB")),
                    karst = out$wrapper$build, time = format(Sys.time(), "%Y-%m-%d %H:%M:%S"))
w11_save(out, mode, paste0(id, ".rds"))
cat("saved", file.path(mode, paste0(id, ".rds")), "\n")
