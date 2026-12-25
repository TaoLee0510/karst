# Shared set-up of the W1.1 gate scripts (I1, I2, I3). Sourced first by each.
#
#   w11_setup(lib)   puts STUDY/<lib> first on the library path (lib_base or
#                    lib_known; NULL loads no karst), sources benchmark_rc's
#                    repro.R and the study's KARST wrapper.
# Each process loads one build only; the two builds never meet in a process.

w11_script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
w11_study <- normalizePath(file.path(dirname(w11_script), ".."))
w11_bench <- normalizePath(file.path(w11_study, "..", "..", "benchmark", "benchmark_rc", "Code"))
w11_out <- file.path(w11_study, "checks", "out", "w11")

w11_setup <- function(lib = NULL, benchmark_methods = FALSE) {
  if (!is.null(lib)) {
    if (!lib %in% c("lib_base", "lib_known")) stop("lib must be lib_base or lib_known")
    .libPaths(c(file.path(w11_study, lib), .libPaths()))
    path <- find.package("karst")
    if (!identical(normalizePath(path), normalizePath(file.path(w11_study, lib, "karst")))) {
      stop("karst is not loaded from ", lib, ": ", path)
    }
    cat("lib:", path, "\n")
  }
  source(file.path(w11_bench, "common", "repro.R"), local = globalenv())
  source(file.path(w11_study, "R", "dl_karst_fit.R"), local = globalenv())
  if (benchmark_methods) {
    dir <- file.path(w11_bench, "rc", "own", "benchmark", "sparse_two_timepoint")
    for (f in c("landscape.R", "config.R", "score.R", "methods.R")) source(file.path(dir, f), local = globalenv())
  }
  invisible(NULL)
}

w11_dataset <- function(id) readRDS(file.path(w11_study, "results", "pilot", "datasets", paste0(id, ".rds")))
w11_ids <- function() readLines(file.path(w11_study, "results", "pilot", "datasets.txt"))
w11_driver_ids <- function() Filter(function(id) identical(w11_dataset(id)$role, "driver"), w11_ids())

w11_save <- function(object, ...) {
  path <- file.path(w11_out, ...)
  dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
  saveRDS(object, path)
  invisible(path)
}
w11_read <- function(...) readRDS(file.path(w11_out, ...))

# Largest absolute difference between two numeric objects of the same shape
# (NA if the shapes or the non-finite patterns differ).
w11_max_abs <- function(a, b) {
  a <- as.numeric(unlist(a)); b <- as.numeric(unlist(b))
  if (length(a) != length(b) || any(is.finite(a) != is.finite(b))) return(NA_real_)
  if (!any(is.finite(a))) return(0)
  max(abs(a[is.finite(a)] - b[is.finite(b)]))
}
