# W3.2: the rebuild limits of "driver known" fits in the step-1 build (lib_bp), to read the rebuild of step-3 fits
# with the wide-scale group (K0c's returned and path fits, K1a + A1). W1.1's saved lib_bp fits with
# `driver_chromosomes` (checks/w11/out/i1/bp_driver), rebuilt under lib_bp: no fit.
#
#   Rscript checks/w32/a1_rebuild_bp.R          (lib_bp)
source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "common.R"))
s3_setup("bp")
source(file.path(s3_study, "checks", "w32", "opt_lib.R"))
dir <- file.path(s3_study, "checks", "w11", "out", "i1", "bp_driver")
rows <- do.call(rbind, lapply(list.files(dir, pattern = "[.]rds$", full.names = TRUE), function(path) {
  fit <- readRDS(path)$fit
  r <- s3_rebuild_check(fit)
  data.frame(dataset_id = sub("[.]rds$", "", basename(path)), drivers = paste(fit$settings$driver_chromosomes, collapse = ","),
             gradient = signif(r$gradient, 3), relative_variance_model = signif(r$relative_variance_model, 3),
             covariance = signif(r$covariance, 3), log_birth_sd = signif(r$log_birth_sd, 3),
             largest_model_variance = signif(max(fit$summary$relative_sd_model^2), 3), pass = s3_rebuild_pass(r))
}))
print(rows, row.names = FALSE)
s3_save(rows, "a1_rebuild_bp.rds")
