# W3.2 check 3, K0c: the fit K0c returns against a "driver known" fit of lib_bp with the same chromosomes,
# and the rebuild limits of that lib_bp fit (to tell the step-1 build's own rounding from the patch's).
#
#   Rscript checks/w32/k0c_known_bp.R <variant> <dataset_id> [stage]     (lib_bp)
#
# `stage`: "returned" (default) or S1, S2, S3, a fit of the stored path.
# Reads checks/w32/out/opt/<variant>/<dataset_id>.rds (a lib_s3 fit with `driver_screen`); fits lib_bp with
# `driver_chromosomes` = the returned fit's; identical() of the two without K0c's additions and
# `seconds`; s3_rebuild_check() of the lib_bp fit under lib_bp. Saves out/k0c_known_bp/<variant>__<id>.rds.
source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "common.R"))
options(warn = 1)
args <- commandArgs(TRUE)
variant <- args[[1L]]; id <- args[[2L]]
stage <- if (length(args) >= 3L) args[[3L]] else "returned"
s3_setup("bp", wrapper = TRUE)
source(file.path(s3_study, "checks", "w32", "opt_lib.R"))
dataset <- s3_dataset(id)
x <- s3_read("opt", variant, paste0(id, ".rds"))
fit <- x$fit
if (stage != "returned") {
  f <- fit$driver_screen_path[[stage]]
  f$data <- NULL
  fit <- structure(c(list(data = x$fit$data), unclass(f)), class = class(f))
  x$rebuild <- NULL
}
chromosomes <- fit$settings$driver_chromosomes
bp_fit <- withCallingHandlers(s3_call(dataset, list(driver_chromosomes = chromosomes)),
                              warning = function(w) invokeRestart("muffleWarning"))
same <- identical(s3_strip(fit, "driver_screen", "driver_screen", "driver_screen_path"), s3_without_seconds(bp_fit))
# the lib_s3 rebuild numbers of check 3 (the returned fit only; a path fit's are in opt_fit.R's `path_rebuild`)
rebuild_s3 <- if (is.null(x[["rebuild", exact = TRUE]])) list(relative_variance_model = NA_real_) else x[["rebuild", exact = TRUE]]
rebuild_bp <- s3_rebuild_check(bp_fit)
cat(sprintf("%s %s (%s): driver_chromosomes %s; the returned lib_s3 fit identical to the lib_bp \"driver known\" fit: %s\n",
            variant, id, stage, paste(chromosomes, collapse = ","), same))
cat(sprintf("lib_bp fit rebuilt under lib_bp: gradient %.2g, relative_variance_model %.3g, covariance %.3g, log_birth_sd %.3g; lib_s3 (check 3): variance %.3g\n",
            rebuild_bp$gradient, rebuild_bp$relative_variance_model, rebuild_bp$covariance, rebuild_bp$log_birth_sd,
            rebuild_s3$relative_variance_model))
s3_save(list(variant = variant, dataset_id = id, stage = stage, driver_chromosomes = chromosomes, identical = same,
             rebuild_bp = rebuild_bp, rebuild_s3 = rebuild_s3, session = s3_session()),
        "k0c_known_bp", paste0(variant, "__", id, "__", stage, ".rds"))
