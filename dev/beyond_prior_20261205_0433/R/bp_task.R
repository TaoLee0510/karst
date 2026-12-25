# Task runner of step 1: one task = one data set x one fit configuration (brief W1.2, part 3).
# Adapted from the driver study's R/dl_task.R (read only there). Changes from it:
#   - one fit type (KARST, library lib_bp); the configuration and its arguments are columns of the
#     task table (R/bp_variants.R builds them); no alfak;
#   - the data set is read from the driver study's folder ("drv", read in place) or from this study's
#     folder ("study": TB-O converted files and G1), by the `source` column, and checked against the
#     SHA-256 of the task table;
#   - the key and its seed are the table's (no path in the key); the runner recomputes the seed and
#     stops if it differs;
#   - the result and its sidecar are written with a no-overwrite link (bp_save_new): a second writer,
#     or a rerun of a finished task, cannot replace a file; an orphan sidecar (sidecar without
#     result, from a killed task) is renamed to `.orphan<time>`, never deleted;
#   - the sidecar adds the options, the peak memory (VmHWM), the host and the CPU model (C1), the
#     SHA-256 of karst.so, and the whole task row;
#   - output layout: results/step1/fits/<array>/<config>/<dataset_id>.rds (+ .prov.rds).
#
# Environment (set by hpc/env.sh; local defaults in brackets):
#   BP_LIB    the library with karst  [STUDY/lib_bp]
#   BP_BUILD_HASH  the stable build identifier "<commit+variants>:<SHA-256 of build/src_bp>" (hpc/env.sh bp_build_record, scripts/bp_src_hash.sh); REQUIRED
#   BP_RUN_CONTEXT  free text on how the run was made ("hpc", "dry run on the Mac"); a separate field, never part of the build hash
#   BP_DRV    the driver study's folder (data sets of TB-D, read only)  [../driver_landscape_20261204_1610]
#   BP_OUT    where results/step1/fits is written  [STUDY]
#   BRC       benchmark_rc (read only)
#   RC_FINAL_MEMORY=1 only at the top memory tier: an out-of-memory error is then recorded as a failed fit.
# Exit conventions (run_task.R): "done"; "skipped" (the output exists and its sidecar records the same
# input and key); otherwise an error.

bp_task_threads <- function() {
  Sys.setenv(OMP_NUM_THREADS = "1", OPENBLAS_NUM_THREADS = "1", MKL_NUM_THREADS = "1")
  invisible(TRUE)
}

bp_task_set_library <- function(study) {
  env <- Sys.getenv("BP_LIB", unset = "")
  lib <- if (nzchar(env)) env else file.path(study, "lib_bp")
  if (!dir.exists(lib)) stop("The library does not exist: ", lib, call. = FALSE)
  .libPaths(c(normalizePath(lib), .libPaths()))
  normalizePath(lib)
}

bp_task_load <- function(study, bench = bp_bench_dir(study)) {
  source(file.path(bench, "Code", "common", "repro.R"), local = FALSE)
  own <- bp_own_dir(bench)
  for (f in c("landscape.R", "config.R", "score.R", "methods.R")) source(file.path(own, f), local = FALSE)
  for (f in c("bp_variants.R", "bp_e1_runner.R", "bp_karst_fit.R")) source(file.path(study, "R", f), local = FALSE)
  invisible(bench)
}

bp_task_assert_seeding <- function() {
  for (f in c("rc_task_init", "rc_set_seed", "rc_task_info")) {
    if (!exists(f, mode = "function", envir = globalenv())) stop("`", f, "` is not defined: repro.R is not loaded.", call. = FALSE)
  }
  if (nzchar(Sys.getenv("RC_TASK_SEED"))) stop("RC_TASK_SEED is set; the study seeds fits by their own key only.", call. = FALSE)
  invisible(TRUE)
}

bp_task_build <- function(lib) {
  so <- file.path(find.package("karst"), "libs", "karst.so")
  desc <- tryCatch(utils::packageDescription("karst")$Description, error = function(e) NA_character_)
  list(package = "karst", version = as.character(utils::packageVersion("karst")), path = find.package("karst"), library = lib,
       source_commit = Sys.getenv("BP_BUILD_HASH"), build_hash = Sys.getenv("BP_BUILD_HASH"),
       so_sha256 = if (file.exists(so)) bp_sha256(so) else NA_character_,
       description_tail = if (is.na(desc)) NA_character_ else substr(desc, max(1L, nchar(desc) - 200L), nchar(desc)))
}

bp_task_platform <- function() {
  info <- Sys.info()
  list(os = paste(info[["sysname"]], info[["release"]], info[["machine"]]), r_platform = R.version$platform,
       r_version = R.version.string, node = info[["nodename"]], cpu = bp_host_cpu_model())
}

bp_task_loaded <- function() {
  pk <- c("karst", "TMB", "Matrix", "RcppEigen")
  list(libPaths = .libPaths(),
       packages = do.call(rbind, lapply(pk, function(p) {
         where <- system.file(package = p)
         data.frame(package = p, version = if (nzchar(where)) as.character(utils::packageDescription(p)$Version) else NA_character_,
                    path = if (nzchar(where)) where else NA_character_, loaded = p %in% loadedNamespaces(), stringsAsFactors = FALSE)
       })))
}

# SHA-256 over the study's code the runner uses and the benchmark's scripts as read.
bp_task_code_hash <- function(study, bench) {
  mine <- file.path(study, c("R/bp_common.R", "R/bp_variants.R", "R/bp_e1_runner.R", "R/bp_karst_fit.R", "R/bp_task.R", "scripts/run_task.R"))
  theirs <- c(file.path(bench, "Code", "common", "repro.R"),
              file.path(bp_own_dir(bench), c("methods.R", "config.R", "landscape.R", "score.R")))
  files <- c(mine, theirs)
  key <- c(sub(paste0("^", study, "/"), "study/", mine), sub(paste0("^", bench, "/"), "bench/", theirs))
  ord <- order(key, method = "radix")
  lines <- paste(key[ord], vapply(files[ord], bp_sha256, ""), sep = " ")
  list(hash = rc_sha256(paste(lines, collapse = "\n")), files = lines)
}

# Where a task's data set lives.
bp_task_input <- function(task, study) {
  base <- switch(task$source, drv = bp_drv_dir(study), study = study, stop("Unknown data set source: ", task$source, call. = FALSE))
  file.path(base, task$file)
}

# Run row `row` of `table_file`. `out_root`: where results/step1/fits is written.
bp_task_run <- function(row, table_file, study, out_root = study) {
  bp_task_threads()
  tasks <- utils::read.delim(table_file, stringsAsFactors = FALSE, check.names = FALSE, na.strings = "NA")
  task <- tasks[tasks$row == row, , drop = FALSE]
  if (nrow(task) != 1L) stop("Row ", row, " is not in ", table_file, call. = FALSE)
  input <- bp_task_input(task, study)
  if (!file.exists(input)) stop("The data set is missing: ", input, call. = FALSE)
  input_sha <- bp_sha256(input)
  if (!identical(input_sha, task$sha256)) {
    stop("The data set ", task$dataset_id, " does not have the SHA-256 of the task table (", input_sha, " against ", task$sha256, ").", call. = FALSE)
  }
  out <- file.path(out_root, task$output)
  prov_file <- paste0(sub("\\.rds$", "", out), ".prov.rds")
  if (file.exists(out)) {
    if (!file.exists(prov_file)) stop("The output exists without its sidecar: ", out, call. = FALSE)
    prov <- readRDS(prov_file)
    if (identical(prov$input_sha256, input_sha) && identical(prov$task_key, task$task_key)) {
      cat("skipped:", out, "exists with the same input hash and key\n")
      return("skipped")
    }
    stop("The output exists and its sidecar records another input or key: ", out, call. = FALSE)
  }
  if (file.exists(prov_file)) {   # a sidecar without a result: a task that was killed; keep it aside
    aside <- paste0(prov_file, ".orphan", format(Sys.time(), "%Y%m%dT%H%M%S"), Sys.getpid())
    if (!file.rename(prov_file, aside)) stop("Could not move the orphan sidecar: ", prov_file, call. = FALSE)
    cat("orphan sidecar moved to", aside, "\n")
  }
  if (!nzchar(Sys.getenv("BP_BUILD_HASH"))) stop("BP_BUILD_HASH is not set: the build identifier is required (hpc/env.sh, scripts/bp_dry_run.sh).", call. = FALSE)
  lib <- bp_task_set_library(study)
  bench <- bp_task_load(study)
  bp_task_assert_seeding()
  if (!startsWith(find.package("karst"), lib)) stop("karst is not from ", lib, ": ", find.package("karst"), call. = FALSE)
  seed <- bp_task_seed(task$task_key)
  if (!identical(as.integer(seed), as.integer(task$seed))) stop("The seed of the key differs from the task table's.", call. = FALSE)
  loaded <- bp_task_loaded()
  cat(".libPaths():", loaded$libPaths, sep = "\n  ")
  print(loaded$packages)
  dataset <- readRDS(input)
  if (!identical(dataset$dataset_id, task$dataset_id)) stop("The file holds ", dataset$dataset_id, ", not ", task$dataset_id, call. = FALSE)
  cat("task", row, task$dataset_id, task$config, "lib:", lib, "\n")
  result <- bp_karst_fit(dataset, task, study = study)
  result$dataset_id <- dataset$dataset_id
  result$config <- task$config
  result$source_id <- if (is.null(task$source_id) || is.na(task$source_id)) dataset$dataset_id else task$source_id
  result$array <- task$array
  result$observed_karyotypes <- nrow(dataset$counts)
  cat(task$dataset_id, task$config, result$status, round(result$seconds, 1), "s;", result$detail, "\n")
  memory <- bp_peak_memory()
  info <- suppressWarnings(rc_task_info())
  prov <- list(task = task, task_key = task$task_key, task_info = info, input_sha256 = input_sha, input_file = input,
               dataset_id = dataset$dataset_id, config = task$config, options = task$args, oracle = task$oracle,
               build = bp_task_build(lib), library = lib, dataset_fingerprint = dataset$fingerprint,
               platform = bp_task_platform(), host = Sys.info()[["nodename"]], cpu_model = bp_host_cpu_model(),
               seconds = result$seconds, peak_memory_mb = memory$mb, peak_memory_kind = memory$kind,
               build_hash = Sys.getenv("BP_BUILD_HASH"), run_context = Sys.getenv("BP_RUN_CONTEXT"), so_hash = bp_task_build(lib)$so_sha256, image = Sys.getenv("DL_SIF_SHA256"),
               status = result$status, convergence = if (!is.null(result$extract)) result$extract$convergence else NA_integer_,
               history = if (!is.null(result$extract)) result$extract$history else NA_real_,
               loaded = bp_task_loaded(), code = bp_task_code_hash(study, bench),
               slurm = Sys.getenv(c("SLURM_JOB_ID", "SLURM_ARRAY_JOB_ID", "SLURM_ARRAY_TASK_ID")),
               image_sha256 = Sys.getenv("DL_SIF_SHA256"), table = basename(table_file), row = row,
               written = format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z"))
  # The sidecar first, the result last: a result file always has its sidecar. Neither overwrites.
  if (!bp_save_new(prov, prov_file)) stop("The sidecar appeared while the fit ran: ", prov_file, call. = FALSE)
  result$sidecar <- prov          # the same fields as the sidecar file, so that the result alone carries cpu_model, host, build and image
  if (!bp_save_new(result, out)) stop("The output appeared while the fit ran: ", out, call. = FALSE)
  "done"
}
