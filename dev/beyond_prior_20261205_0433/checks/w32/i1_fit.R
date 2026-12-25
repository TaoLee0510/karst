# W3.2 check 2 (I1 local): one fit of one data set with one build, every step-3 option unset.
#
#   Rscript checks/w32/i1_fit.R <lib> <mode> <dataset_id>
#
#   lib    bp | s3      (see common.R)
#   mode   unset     the benchmark's default call, through the driver study's wrapper dl_karst_fit()
#                    (the call W1.1's I1 fits of lib_bp were made with; they are the reference)
#          driver    the same with `driver_chromosomes` = the data set's drivers
#          b7b       the default call plus `initial_prior_override` = the data set's B7b frame of step 1
#          defaults  (lib s3 only) the default call with every step-3 argument given at its default
#
# Saves checks/w32/out/i1/<lib>_<mode>/<dataset_id>.rds: the whole fit, predict() on the scored
# karyotypes with all its columns, and the largest gradient of the stored mode in the rebuilt problem.

source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "common.R"))
options(warn = 1)
args <- commandArgs(TRUE)
lib <- args[[1L]]; mode <- args[[2L]]; id <- args[[3L]]
if (!mode %in% c("unset", "driver", "b7b", "defaults")) stop("unknown mode ", mode)
if (mode == "defaults" && lib != "s3") stop("mode defaults needs lib s3")
s3_setup(lib, wrapper = TRUE)
dataset <- s3_dataset(id)
cat("lib:", lib, " mode:", mode, " data set:", id, "\n")
started <- proc.time()[["elapsed"]]
if (mode %in% c("unset", "driver")) {
  method <- if (mode == "driver") dl_karst_method(dl_driver_chromosomes(dataset)) else dl_karst_method()
  result <- dl_karst_fit(dataset, method = method, keep_fit = TRUE)
  fit <- result$fit
  status <- result$status
} else {
  extra <- if (mode == "b7b") list(initial_prior_override = s3_oracle(id, "b7b")) else
    list(coefficient_prior = "normal", coefficient_df = 5, coefficient_scales = "shared", driver_screen = NULL,
         scale_search = "single", initial_pool = "none", unseen_range = FALSE)
  # mode "defaults" is compared with the "unset" fit, so it is seeded with the wrapper's key
  key <- if (mode == "defaults") dl_karst_task_key(dataset, dl_karst_method()) else paste("w32_i1_b7b", id, sep = "|")
  fit <- tryCatch(s3_call(dataset, extra, key = key), error = function(e) e)
  status <- if (inherits(fit, "error")) paste("failed:", conditionMessage(fit)) else "ok"
}
seconds <- proc.time()[["elapsed"]] - started
cat("fit:", status, round(seconds, 1), "s; convergence", if (identical(status, "ok")) fit$diagnostics$convergence, "\n")
out <- list(lib = lib, mode = mode, dataset_id = id, status = status, seconds = seconds, session = s3_session())
if (identical(status, "ok")) {
  out$fit <- fit
  out$full_prediction <- stats::predict(fit, dataset$nodes$karyotype)
  out$rebuild_gradient <- karst:::sparse_joint_rebuild(fit)$solver$gradient
}
s3_save(out, "i1", paste0(lib, "_", mode), paste0(id, ".rds"))
if (!identical(status, "ok")) stop("the fit failed: ", status)
cat("saved\n")
