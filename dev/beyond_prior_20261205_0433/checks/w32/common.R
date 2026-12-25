# Shared set-up of the W3.2 check scripts (step-3 patches) of the beyond-prior
# study. Sourced first by each. Each R process loads one build only.
#
#   s3_setup(lib)    puts one library first on the library path and checks
#                    that karst is loaded from it:
#                      "bp"     STUDY/lib_bp   the step-1 build
#                      "s3"     STUDY/lib_s3   the step-1 build + the step-3 patches
#                      "probe"  STUDY/step3/design/probes/lib   W3.1's scratch build (read only)
#                      NULL     no karst
#   s3_dataset(id)   a data set of the driver study (read only)
#   s3_call(...)     the benchmark's KARST call with further arguments, seeded
#                    as the benchmark seeds it (task key given)

s3_script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
s3_study <- normalizePath(file.path(dirname(s3_script), "..", ".."))
s3_drv <- normalizePath(file.path(s3_study, "..", "driver_landscape_20261204_1610"))
s3_bench <- normalizePath(file.path(s3_study, "..", "..", "benchmark", "benchmark_rc", "Code"))
s3_out <- file.path(s3_study, "checks", "w32", "out")
s3_libs <- c(bp = file.path(s3_study, "lib_bp"), s3 = file.path(s3_study, "lib_s3"),
             probe = file.path(s3_study, "step3", "design", "probes", "lib"))

s3_setup <- function(lib = NULL, wrapper = FALSE) {
  if (!is.null(lib)) {
    if (!lib %in% names(s3_libs)) stop("lib must be bp, s3 or probe")
    .libPaths(c(s3_libs[[lib]], .libPaths()))
    path <- find.package("karst")
    if (!identical(normalizePath(path), normalizePath(file.path(s3_libs[[lib]], "karst")))) {
      stop("karst is not loaded from ", s3_libs[[lib]], ": ", path)
    }
    suppressPackageStartupMessages(library(karst))
    cat("lib:", path, "\n")
  }
  # benchmark_rc's seeding (rc_task_init, rc_set_seed) and the driver study's
  # wrapper of the benchmark's KARST call, read only.
  if (wrapper) {
    source(file.path(s3_bench, "common", "repro.R"), local = globalenv())
    source(file.path(s3_drv, "R", "dl_karst_fit.R"), local = globalenv())
  }
  invisible(NULL)
}

s3_dataset <- function(id) readRDS(file.path(s3_drv, "results", "step1", "datasets", paste0(id, ".rds")))

# The B7 / B7b oracle frame of a data set, as the step-1 tasks read it (written on the Mac by W1.2).
s3_oracle <- function(id, kind = "b7b") readRDS(file.path(s3_study, "results", "step1", "frame", "oracle",
                                                          paste0(id, "__", kind, ".rds")))

# The benchmark's KARST call (stt_method_karst_sparse_joint() of benchmark_rc): integer counts, dt,
# beta, birth_rate 1, copy numbers 1 to 8, balance; `extra` replaces or adds arguments.
s3_arguments <- function(dataset, extra = list()) {
  counts <- dataset$counts
  storage.mode(counts) <- "integer"
  arguments <- list(counts, dt = dataset$interval, beta = dataset$beta, birth_rate = 1, min_cn = 1L, max_cn = 8L,
                    initial_state = "balance")
  arguments[names(extra)] <- extra
  arguments
}
# Seeded as the benchmark seeds a fit (needs wrapper = TRUE in s3_setup()); the fit itself draws no
# random numbers, the seed is set so that every call is made the same way.
s3_call <- function(dataset, extra = list(), key = paste("w32", dataset$dataset_id, sep = "|")) {
  rc_task_init(key)
  rc_set_seed("fit_sparse_joint")
  do.call(karst::fit_sparse_joint, s3_arguments(dataset, extra))
}

s3_save <- function(object, ...) {
  path <- file.path(s3_out, ...)
  dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
  saveRDS(object, path)
  invisible(path)
}
s3_read <- function(...) readRDS(file.path(s3_out, ...))
s3_have <- function(...) file.exists(file.path(s3_out, ...))

# Largest absolute difference between two numeric objects of the same shape
# (NA if the shapes or the non-finite patterns differ).
s3_max_abs <- function(a, b) {
  a <- as.numeric(unlist(a)); b <- as.numeric(unlist(b))
  if (length(a) != length(b) || any(is.finite(a) != is.finite(b))) return(NA_real_)
  if (!any(is.finite(a))) return(0)
  max(abs(a[is.finite(a)] - b[is.finite(b)]))
}
s3_without_seconds <- function(fit) {
  fit$diagnostics$seconds <- NULL
  # K1d's scenario times (only with `unseen_range`)
  if (!is.null(fit$diagnostics$unseen_range$scenarios)) fit$diagnostics$unseen_range$scenarios$seconds <- NULL
  fit
}
# What ran: R, TMB, the karst used and the MD5 sums of its compiled code and of its R code.
s3_session <- function() {
  path <- tryCatch(find.package("karst"), error = function(e) NA_character_)
  md5 <- function(...) if (is.na(path)) NA_character_ else unname(tools::md5sum(file.path(path, ...)))
  list(r = R.version.string, tmb = as.character(utils::packageVersion("TMB")), karst = path,
       karst_so_md5 = md5("libs", "karst.so"), karst_r_md5 = md5("R", "karst.rdb"),
       time = format(Sys.time(), "%Y-%m-%d %H:%M:%S"))
}
