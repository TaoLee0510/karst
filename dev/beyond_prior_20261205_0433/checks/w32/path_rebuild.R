# W3.2 check 3, K0c: the rebuild numbers of every stored path fit of the K0c option fits (lib_s3; rebuilds only,
# no fit), with the "driver known" chromosomes of each, to read the fits that miss W1.1's variance limit.
#
#   Rscript checks/w32/path_rebuild.R          (lib_s3)
source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "common.R"))
s3_setup("s3")
source(file.path(s3_study, "checks", "w32", "opt_lib.R"))
files <- list.files(file.path(s3_out, "opt"), pattern = "[.]rds$", recursive = TRUE, full.names = TRUE)
files <- files[grepl("K0c", files)]
rows <- list()
for (path in files) {
  x <- readRDS(path)
  for (stage in names(x$fit$driver_screen_path)) {
    f <- x$fit$driver_screen_path[[stage]]
    if (is.null(f)) next
    f <- s3_attach_data(f, x$fit$data)
    r <- s3_rebuild_check(f)
    rows[[length(rows) + 1L]] <- data.frame(variant = x$variant, dataset_id = x$dataset_id, stage = stage,
      chromosomes = paste(f$settings$driver_chromosomes, collapse = ","), gradient = signif(r$gradient, 3),
      relative_variance_model = signif(r$relative_variance_model, 3), covariance = signif(r$covariance, 3),
      log_birth_sd = signif(r$log_birth_sd, 3), largest_model_variance = signif(max(f$summary$relative_sd_model^2), 3),
      pass = s3_rebuild_pass(r), stringsAsFactors = FALSE)
  }
}
rows <- do.call(rbind, rows)
print(rows, row.names = FALSE)
s3_save(rows, "path_rebuild.rds")
