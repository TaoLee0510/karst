# Shared helpers of run forecast_diag_20261123_101435 (adapted from TTR
# scripts/common.R). Sourced by every R script of the run.
# Paths: RUN_CODE (this run's code folder; locally the run folder), RUN_RESULTS
# (where results go; locally results_local/ unless set), RUN_LIB (the private
# karst build of the start snapshot). Read-only roots: OLD_RO (OLD run),
# TTR_RO (TTR run); locally the run folders themselves.
run_code <- normalizePath(Sys.getenv("RUN_CODE", getwd()))
run_results <- Sys.getenv("RUN_RESULTS", file.path(run_code, "results_local"))
run_lib <- Sys.getenv("RUN_LIB", file.path(run_code, "lib"))
.libPaths(unique(c(normalizePath(run_lib), .libPaths())))
suppressPackageStartupMessages(library(karst))
local({
  got <- normalizePath(find.package("karst"))
  want <- normalizePath(file.path(run_lib, "karst"))
  if (!identical(got, want)) stop("karst loaded from ", got, ", not ", want)
  dll <- getLoadedDLLs()[["karst"]][["path"]]
  if (!startsWith(normalizePath(dll), want)) stop("karst DLL from ", dll)
})
snap <- file.path(run_code, "snapshot")
on_hpc <- nzchar(Sys.getenv("RUN_ROOT"))
dev_root <- normalizePath(file.path(run_code, ".."), mustWork = FALSE)
old_root <- Sys.getenv("OLD_RO", file.path(dev_root, "p1_p2_20261121_2328"))
old_results <- if (dir.exists(file.path(old_root, "results"))) file.path(old_root, "results") else old_root
ttr_root <- Sys.getenv("TTR_RO", file.path(dev_root, "two_timepoint_reliability_20261122_152133"))
ttr_results <- if (dir.exists(file.path(ttr_root, "results"))) file.path(ttr_root, "results") else ttr_root
if (!nzchar(Sys.getenv("BENCH_RESULTS"))) Sys.setenv(BENCH_RESULTS = file.path(run_results, "bench_unused"))
Sys.unsetenv("ALIGN")

run_save_rds <- function(object, path) {
  dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
  tmp <- file.path(dirname(path), paste0(".", basename(path), ".", Sys.getpid(), ".tmp"))
  saveRDS(object, tmp)
  if (!file.rename(tmp, path)) { unlink(tmp); stop("could not rename ", tmp) }
  invisible(path)
}
save_rds_atomic <- run_save_rds
# The paper benchmark's helpers from the snapshot; this run's save_rds_atomic
# is put back afterwards (fit.R has its own without dir.create).
load_paper_helpers <- function() {
  for (f in c("config.R", "fit.R", "salehi.R", "align.R"))
    sys.source(file.path(snap, "benchmark", "paper", "R", f), envir = globalenv())
  assign("save_rds_atomic", run_save_rds, envir = globalenv())
}
# The own benchmark's simulator from the snapshot. The Rcpp cache goes to the
# task's TMPDIR (one per process).
load_stt_helpers <- function(compile = TRUE) {
  for (f in c("config.R", "landscape.R", "generate.R", "score.R", "methods.R"))
    sys.source(file.path(snap, "benchmark", "sparse_two_timepoint", f), envir = globalenv())
  if (compile && !exists("stt_abm_cpp", mode = "function")) {
    cache <- file.path(tempdir(), "fd_cpp_cache")
    dir.create(cache, recursive = TRUE, showWarnings = FALSE)
    Rcpp::sourceCpp(file.path(snap, "benchmark", "sparse_two_timepoint", "abm.cpp"), cacheDir = cache, env = globalenv())
  }
  invisible(TRUE)
}
task_row <- function(task_file, id) {
  tasks <- utils::read.delim(task_file, stringsAsFactors = FALSE, colClasses = "character")
  tasks[as.integer(id), , drop = FALSE]
}
canon <- function(v) karst:::format_karyotypes(karst:::parse_karyotypes(v))
obj_hash <- function(x) {
  f <- tempfile(); on.exit(unlink(f))
  writeLines(as.character(x), f, useBytes = TRUE)
  unname(tools::md5sum(f))
}
# named count vector: canonical labels, same labels summed, zeros dropped, sorted by label
canon_counts <- function(v, labels) {
  v <- as.numeric(v); lab <- canon(labels)
  keep <- v > 0
  out <- tapply(v[keep], lab[keep], sum)
  stats::setNames(as.numeric(out), names(out))[order(names(out))]
}
counts_hash <- function(v) obj_hash(paste(names(v), v, sep = "\t"))
peak_rss_mb <- function() {
  s <- tryCatch(readLines("/proc/self/status"), error = function(e) character(0))
  h <- grep("^VmHWM:", s, value = TRUE)
  if (length(h)) as.numeric(gsub("[^0-9]", "", h)) / 1024 else NA_real_
}
tv <- function(p, q) {  # total variation of two named nonnegative vectors (missing = 0)
  k <- union(names(p), names(q)); a <- p[k]; b <- q[k]; a[is.na(a)] <- 0; b[is.na(b)] <- 0
  sum(abs(a - b)) / 2
}
