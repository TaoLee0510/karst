# Shared helpers of run two_timepoint_reliability_20261122_152133 (adapted from the OLD run p1_p2_20261121_2328). Sourced by every script of the run.
# Paths: RUN_CODE (this run's code folder; locally the run folder itself),
# RUN_RESULTS (where results go), RUN_LIB (the private karst build).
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
# The paper benchmark's helpers, from the snapshot. bench_paths() needs
# BENCH_RESULTS; it points at a folder this run never writes.
if (!nzchar(Sys.getenv("BENCH_RESULTS"))) Sys.setenv(BENCH_RESULTS = file.path(run_results, "bench_unused"))
Sys.unsetenv("ALIGN")
# benchmark/paper/R/fit.R has its own save_rds_atomic() (no dir.create);
# this run's version is put back after the helpers are sourced.
load_paper_helpers <- function() {
  for (f in c("config.R", "fit.R", "salehi.R", "align.R"))
    sys.source(file.path(snap, "benchmark", "paper", "R", f), envir = globalenv())
  assign("save_rds_atomic", run_save_rds, envir = globalenv())
}
load_stt_helpers <- function() {
  for (f in c("config.R", "landscape.R", "generate.R", "score.R", "methods.R"))
    sys.source(file.path(snap, "benchmark", "sparse_two_timepoint", f), envir = globalenv())
}

run_save_rds <- function(object, path) {
  dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
  tmp <- file.path(dirname(path), paste0(".", basename(path), ".", Sys.getpid(), ".tmp"))
  saveRDS(object, tmp)
  if (!file.rename(tmp, path)) { unlink(tmp); stop("could not rename ", tmp) }
  invisible(path)
}
save_rds_atomic <- run_save_rds
task_row <- function(task_file, id) {
  tasks <- utils::read.delim(task_file, stringsAsFactors = FALSE, colClasses = "character")
  tasks[as.integer(id), , drop = FALSE]
}
canon <- function(v) karst:::format_karyotypes(karst:::parse_karyotypes(v))
# md5 of a character representation (identity checks only)
obj_hash <- function(x) {
  f <- tempfile(); on.exit(unlink(f))
  writeLines(as.character(x), f, useBytes = TRUE)
  unname(tools::md5sum(f))
}
# named count vector, canonical labels, same labels summed, zeros dropped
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
# The OLD run's results (read only): on HPC OLD_RO/results, locally the OLD
# run folder (its local copies of p1/, p2/).
old_root <- Sys.getenv("OLD_RO", normalizePath(file.path(run_code, "..", "p1_p2_20261121_2328"), mustWork = FALSE))
old_results <- if (dir.exists(file.path(old_root, "results"))) file.path(old_root, "results") else old_root
# Labels in the package's canonical form, in the order given.
canon_keep <- function(v) karst:::format_karyotypes(karst:::parse_karyotypes(v))
