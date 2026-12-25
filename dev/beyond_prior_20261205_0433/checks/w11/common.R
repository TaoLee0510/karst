# Shared set-up of the W1.1 check scripts of the beyond-prior study.
# Sourced first by each. Each R process loads one build only.
#
#   bp_setup(lib)   puts one library first on the library path and checks that
#                   karst is loaded from it:
#                     "base"   DRV/lib_base   karst db9893c
#                     "known"  DRV/lib_known  db9893c + driver_known.patch
#                     "bp"     STUDY/lib_bp   db9893c + driver_known.patch +
#                                             this study's patches
#                     NULL     no karst
#   bp_dataset(id)  a data set of the driver study (read only)
#   bp_call(...)    the benchmark's KARST call with further arguments

bp_script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
bp_study <- normalizePath(file.path(dirname(bp_script), "..", ".."))
bp_drv <- normalizePath(file.path(bp_study, "..", "driver_landscape_20261204_1610"))
bp_bench <- normalizePath(file.path(bp_study, "..", "..", "benchmark", "benchmark_rc", "Code"))
bp_out <- file.path(bp_study, "checks", "w11", "out")
bp_libs <- c(base = file.path(bp_drv, "lib_base"), known = file.path(bp_drv, "lib_known"),
             bp = file.path(bp_study, "lib_bp"))

bp_setup <- function(lib = NULL, wrapper = FALSE) {
  if (!is.null(lib)) {
    if (!lib %in% names(bp_libs)) stop("lib must be base, known or bp")
    .libPaths(c(bp_libs[[lib]], .libPaths()))
    path <- find.package("karst")
    if (!identical(normalizePath(path), normalizePath(file.path(bp_libs[[lib]], "karst")))) {
      stop("karst is not loaded from ", bp_libs[[lib]], ": ", path)
    }
    suppressPackageStartupMessages(library(karst))
    cat("lib:", path, "\n")
  }
  # The driver study's wrapper of the benchmark's KARST call (seeded as the
  # benchmark seeds it), read only.
  if (wrapper) {
    source(file.path(bp_bench, "common", "repro.R"), local = globalenv())
    source(file.path(bp_drv, "R", "dl_karst_fit.R"), local = globalenv())
  }
  invisible(NULL)
}

bp_dataset <- function(id) readRDS(file.path(bp_drv, "results", "step1", "datasets", paste0(id, ".rds")))

# The benchmark's KARST call (stt_method_karst_sparse_joint() of benchmark_rc):
# integer counts, dt, beta, birth_rate 1, copy numbers 1 to 8, then the
# method's arguments. `extra` replaces or adds arguments.
bp_arguments <- function(dataset, extra = list()) {
  counts <- dataset$counts
  storage.mode(counts) <- "integer"
  arguments <- list(counts, dt = dataset$interval, beta = dataset$beta, birth_rate = 1, min_cn = 1L, max_cn = 8L,
                    initial_state = "balance")
  arguments[names(extra)] <- extra
  arguments
}
bp_call <- function(dataset, extra = list()) do.call(karst::fit_sparse_joint, bp_arguments(dataset, extra))

bp_save <- function(object, ...) {
  path <- file.path(bp_out, ...)
  dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
  saveRDS(object, path)
  invisible(path)
}
bp_read <- function(...) readRDS(file.path(bp_out, ...))
bp_have <- function(...) file.exists(file.path(bp_out, ...))

# Largest absolute difference between two numeric objects of the same shape
# (NA if the shapes or the non-finite patterns differ).
bp_max_abs <- function(a, b) {
  a <- as.numeric(unlist(a)); b <- as.numeric(unlist(b))
  if (length(a) != length(b) || any(is.finite(a) != is.finite(b))) return(NA_real_)
  if (!any(is.finite(a))) return(0)
  max(abs(a[is.finite(a)] - b[is.finite(b)]))
}
bp_without_seconds <- function(fit) {
  fit$diagnostics$seconds <- NULL
  fit
}
# What ran: R, TMB, the karst used and the MD5 sums of its compiled code and
# of its R code as installed (they name the build).
bp_session <- function() {
  path <- tryCatch(find.package("karst"), error = function(e) NA_character_)
  md5 <- function(...) if (is.na(path)) NA_character_ else unname(tools::md5sum(file.path(path, ...)))
  list(r = R.version.string, tmb = as.character(utils::packageVersion("TMB")), karst = path,
       karst_so_md5 = md5("libs", "karst.so"), karst_r_md5 = md5("R", "karst.rdb"),
       time = format(Sys.time(), "%Y-%m-%d %H:%M:%S"))
}
