# W1.1 check 2 (I1 local): one fit of one data set with one build, every option
# of the beyond-prior study unset.
#
#   Rscript checks/w11/i1_fit.R <lib> <mode> <dataset_id>
#
#   lib    base | known | bp      (see common.R)
#   mode   unset    the benchmark's default call
#          driver   the same with `driver_chromosomes` = the data set's drivers
#                   (lib known or bp)
#
# The call is the driver study's wrapper dl_karst_fit() (the benchmark's call,
# seeded as the benchmark seeds it), as in the driver study's gate I1, so that
# the result can be compared with the fits that gate saved.
# Saves checks/w11/out/i1/<lib>_<mode>/<dataset_id>.rds: the whole fit,
# predict() on the scored karyotypes with all its columns, the wrapper's
# prediction and task record.

source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "common.R"))
options(warn = 1)
args <- commandArgs(TRUE)
lib <- args[[1L]]; mode <- args[[2L]]; id <- args[[3L]]
if (!mode %in% c("unset", "driver")) stop("unknown mode ", mode)
if (mode == "driver" && lib == "base") stop("lib_base has no `driver_chromosomes`")
bp_setup(lib, wrapper = TRUE)

dataset <- bp_dataset(id)
method <- if (mode == "driver") dl_karst_method(dl_driver_chromosomes(dataset)) else dl_karst_method()
cat("lib:", lib, " mode:", mode, " data set:", id, "\n")
cat("task key:", dl_karst_task_key(dataset, method), "\n")

result <- dl_karst_fit(dataset, method = method, keep_fit = TRUE)
cat("fit:", result$status, round(result$seconds, 1), "s;", result$detail, "\n")
out <- list(lib = lib, mode = mode, dataset_id = id, status = result$status, detail = result$detail,
            prediction = result$prediction, task = result$task, build = result$build, method = result$method,
            fit = result$fit, session = bp_session())
if (identical(result$status, "ok")) {
  out$full_prediction <- stats::predict(result$fit, dataset$nodes$karyotype)
  # The stored mode in the problem rebuilt from the fit's settings: the largest
  # gradient of the joint objective over the latent variables (0 at a mode).
  out$rebuild_gradient <- karst:::sparse_joint_rebuild(result$fit)$solver$gradient
}
bp_save(out, "i1", paste0(lib, "_", mode), paste0(id, ".rds"))
if (!identical(result$status, "ok")) stop("the fit failed: ", result$detail)
cat("saved\n")
