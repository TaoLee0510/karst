# W3.2 check 3/4, K1d: the fit with `unseen_range = TRUE` against the fit made without it, both lib_s3, with the
# variant's other arguments. K1d's own output is taken out first: `unseen_range`, `settings$unseen_range`,
# `diagnostics$unseen_range` and, with `initial_pool`, the two entries `pooled_left_bound` and
# `pooled_left_new` that it adds to `diagnostics$initial_pool` (ruling Q3). Everything else must be identical().
#
#   Rscript checks/w32/k1d_rest.R <variant> <dataset_id>      (lib_s3; the variant holds K1d)
source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "common.R"))
options(warn = 1)
args <- commandArgs(TRUE)
variant <- args[[1L]]; id <- args[[2L]]
s3_setup("s3", wrapper = TRUE)
source(file.path(s3_study, "checks", "w32", "opt_lib.R"))
dataset <- s3_dataset(id)
x <- s3_read("opt", variant, paste0(id, ".rds"))
extra <- s3_variant_arguments(variant, dataset)
direct <- withCallingHandlers(s3_call(dataset, extra[setdiff(names(extra), "unseen_range")]),
                              warning = function(w) invokeRestart("muffleWarning"))
strip_k1d <- function(fit) {
  fit <- s3_strip(fit, "unseen_range", "unseen_range", "unseen_range")
  pool <- fit$diagnostics$initial_pool
  if (!is.null(pool)) fit$diagnostics$initial_pool <- pool[setdiff(names(pool), c("pooled_left_bound", "pooled_left_new"))]
  # K0c: the screen's time, and the sub-fits' own `unseen_range` (each path fit computed K1d)
  if (!is.null(fit$driver_screen_path)) {
    fit$driver_screen_path <- lapply(fit$driver_screen_path, function(f) if (is.null(f)) NULL else strip_k1d(f))
    fit$diagnostics$driver_screen$stages$seconds <- NULL
    fit$diagnostics$driver_screen$path$seconds <- NULL
  }
  fit
}
same <- identical(strip_k1d(x$fit), strip_k1d(direct))
cat(sprintf("%s %s: the fit with K1d, without K1d's output, identical to the fit made without it: %s\n", variant, id, same))
if (!same) for (n in union(names(x$fit), names(direct))) cat("  ", n, identical(strip_k1d(x$fit)[[n]], strip_k1d(direct)[[n]]), "\n")
s3_save(list(variant = variant, dataset_id = id, identical = same, session = s3_session()), "k1d_rest",
        paste0(variant, "__", id, ".rds"))
