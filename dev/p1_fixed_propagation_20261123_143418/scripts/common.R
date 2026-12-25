# Shared helpers of run p1_fixed_propagation_20261123_143418. Sourced by every R script.
# RUN_CODE: this run's code folder (locally the run folder); RUN_RESULTS: results
# (locally results_local/ unless set); RUN_LIB: private karst build of the snapshot.
# Read-only roots: OLD_RO (p1_p2_20261121_2328), TTR_RO (two_timepoint_reliability_20261122_152133),
# FD_RO (forecast_diag_20261123_101435); locally the dev/ run folders.
run_code <- normalizePath(Sys.getenv("RUN_CODE", getwd()))
run_results <- Sys.getenv("RUN_RESULTS", file.path(run_code, "results_local"))
run_lib <- Sys.getenv("RUN_LIB", file.path(run_code, "lib"))
.libPaths(unique(c(normalizePath(run_lib, mustWork = FALSE), .libPaths())))
suppressPackageStartupMessages(library(karst))
local({
  got <- normalizePath(find.package("karst")); want <- normalizePath(file.path(run_lib, "karst"))
  if (!identical(got, want)) stop("karst loaded from ", got, ", not ", want)
})
snap <- file.path(run_code, "snapshot")
dev_root <- normalizePath(file.path(run_code, ".."), mustWork = FALSE)
ro <- function(env, local) { r <- Sys.getenv(env, file.path(dev_root, local)); if (dir.exists(file.path(r, "results"))) file.path(r, "results") else r }
old_results <- ro("OLD_RO", "p1_p2_20261121_2328")
ttr_results <- ro("TTR_RO", "two_timepoint_reliability_20261122_152133")
fd_results <- ro("FD_RO", "forecast_diag_20261123_101435")
fd_code <- if (nzchar(Sys.getenv("FD_RO"))) file.path(Sys.getenv("FD_RO"), "code") else file.path(dev_root, "forecast_diag_20261123_101435")
run_save_rds <- function(object, path) {
  dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
  tmp <- file.path(dirname(path), paste0(".", basename(path), ".", Sys.getpid(), ".tmp"))
  saveRDS(object, tmp)
  if (!file.rename(tmp, path)) { unlink(tmp); stop("could not rename ", tmp) }
  invisible(path)
}
task_row <- function(task_file, id) {
  tasks <- utils::read.delim(task_file, stringsAsFactors = FALSE, colClasses = "character")
  tasks[as.integer(id), , drop = FALSE]
}
obj_hash <- function(x) { f <- tempfile(); on.exit(unlink(f)); writeLines(as.character(x), f, useBytes = TRUE); unname(tools::md5sum(f)) }
canon <- function(v) karst:::format_karyotypes(karst:::parse_karyotypes(v))
canon_counts <- function(v, labels) {
  v <- as.numeric(v); lab <- canon(labels); keep <- v > 0
  out <- tapply(v[keep], lab[keep], sum); stats::setNames(as.numeric(out), names(out))[order(names(out))]
}
counts_hash <- function(v) obj_hash(paste(names(v), v, sep = "\t"))
peak_rss_mb <- function() {
  s <- tryCatch(readLines("/proc/self/status"), error = function(e) character(0))
  h <- grep("^VmHWM:", s, value = TRUE); if (length(h)) as.numeric(gsub("[^0-9]", "", h)) / 1024 else NA_real_
}
# Compile this run's kernels once per process (cache in the task's TMPDIR).
load_kernels <- function() {
  cache <- file.path(tempdir(), "fp_cpp"); dir.create(cache, showWarnings = FALSE, recursive = TRUE)
  if (!exists("fp_run_abm", mode = "function")) Rcpp::sourceCpp(file.path(run_code, "scripts", "fp_abm.cpp"), cacheDir = cache, env = globalenv())
  if (!exists("fp_det_run", mode = "function")) Rcpp::sourceCpp(file.path(run_code, "scripts", "fp_det.cpp"), cacheDir = cache, env = globalenv())
  invisible(TRUE)
}
