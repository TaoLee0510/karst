# Task runner of step 3 (W3.4m): adapted from R/bp_task.R (step 1; read, not edited). One task = one data set x one fit
# configuration; never overwrites; sidecar first, result last. Changes from step 1:
#   - library lib_s3 (BP_LIB; the build identifier BP_BUILD_HASH is the hash of build/src_s3, scripts/s3_src_hash.sh);
#   - the task row carries `extra_hex` (output options, K1d's unseen_range) that is merged into the fit arguments but is NOT part
#     of the key or seed; a K1d failure is caught inside the fit (patch 07) and recorded, never failing the record;
#   - the library in use must be the one the row names (lib_s3) and have every step-3 argument (audit M1); no fallback;
#   - the record adds result$forms (R/s3_forms.R): K0c's path and stages, A0s's two starts, K1a's level and pool, K1d's table;
#   - tables at results/step3/dev/, output relative to BP_OUT ("fits/<array>/<config>/<id>.rds");
#   - the sidecar's code hash covers the step-3 files too.
# Environment as step 1 (BP_LIB, BP_BUILD_HASH, BP_RUN_CONTEXT, BP_DRV, BP_OUT, BRC, RC_FINAL_MEMORY).

s3_task_load <- function(study, bench = bp_bench_dir(study)) {
  source(file.path(bench, "Code", "common", "repro.R"), local = FALSE)
  own <- bp_own_dir(bench)
  for (f in c("landscape.R", "config.R", "score.R", "methods.R")) source(file.path(own, f), local = FALSE)
  for (f in c("bp_variants.R", "bp_e1_runner.R", "bp_karst_fit.R", "s3_forms.R", "s3_variants.R")) source(file.path(study, "R", f), local = FALSE)
  invisible(bench)
}

s3_code_hash <- function(study, bench) {
  mine <- file.path(study, c("R/bp_common.R", "R/bp_variants.R", "R/bp_e1_runner.R", "R/bp_karst_fit.R", "R/bp_task.R", "R/s3_forms.R", "R/s3_variants.R", "R/s3_task.R", "scripts/s3_run_task.R"))
  theirs <- c(file.path(bench, "Code", "common", "repro.R"), file.path(bp_own_dir(bench), c("methods.R", "config.R", "landscape.R", "score.R")))
  files <- c(mine, theirs)
  key <- c(sub(paste0("^", study, "/"), "study/", mine), sub(paste0("^", bench, "/"), "bench/", theirs))
  ord <- order(key, method = "radix")
  lines <- paste(key[ord], vapply(files[ord], bp_sha256, ""), sep = " ")
  list(hash = rc_sha256(paste(lines, collapse = "\n")), files = lines)
}

s3_fit_once <- function(dataset, task, args_hex, study) {
  t2 <- task; t2$args_hex <- args_hex
  bp_karst_fit(dataset, t2, keep_fit = TRUE, study = study)
}

s3_task_run <- function(row, table_file, study, out_root) {
  bp_task_threads()
  tasks <- utils::read.delim(table_file, stringsAsFactors = FALSE, check.names = FALSE, na.strings = "NA",
                             colClasses = c(args_hex = "character", extra_hex = "character", oracle = "character", oracle_file = "character", oracle_sha256 = "character", base = "character", variant = "character"))
  task <- tasks[tasks$row == row, , drop = FALSE]
  if (nrow(task) != 1L) stop("Row ", row, " is not in ", table_file, call. = FALSE)
  input <- bp_task_input(task, study)
  if (!file.exists(input)) stop("The data set is missing: ", input, call. = FALSE)
  input_sha <- bp_sha256(input)
  if (!identical(input_sha, task$sha256)) stop("The data set ", task$dataset_id, " does not have the SHA-256 of the task table.", call. = FALSE)
  out <- file.path(out_root, task$output)
  prov_file <- paste0(sub("\\.rds$", "", out), ".prov.rds")
  if (file.exists(out)) {
    if (!file.exists(prov_file)) stop("The output exists without its sidecar: ", out, call. = FALSE)
    prov <- readRDS(prov_file)
    if (identical(prov$input_sha256, input_sha) && identical(prov$task_key, task$task_key)) { cat("skipped:", out, "exists with the same input hash and key\n"); return("skipped") }
    stop("The output exists and its sidecar records another input or key: ", out, call. = FALSE)
  }
  if (file.exists(prov_file)) {
    aside <- paste0(prov_file, ".orphan", format(Sys.time(), "%Y%m%dT%H%M%S"), Sys.getpid())
    if (!file.rename(prov_file, aside)) stop("Could not move the orphan sidecar: ", prov_file, call. = FALSE)
    cat("orphan sidecar moved to", aside, "\n")
  }
  if (!nzchar(Sys.getenv("BP_BUILD_HASH"))) stop("BP_BUILD_HASH is not set.", call. = FALSE)
  lib <- bp_task_set_library(study)
  bench <- s3_task_load(study)
  bp_task_assert_seeding()
  if (!startsWith(find.package("karst"), lib)) stop("karst is not from ", lib, ": ", find.package("karst"), call. = FALSE)
  # the library in use must be the task's (lib_s3) and must have every step-3 argument, for every row (comparators too): a run with lib_bp stops (audit M1)
  if (!identical(basename(lib), task$lib)) stop("The library in use is ", basename(lib), " but the task row names ", task$lib, " (BP_LIB=", lib, ").", call. = FALSE)
  lacking <- setdiff(s3_required_arguments(), names(formals(karst::fit_sparse_joint)))
  if (length(lacking)) stop("fit_sparse_joint() of ", lib, " lacks the step-3 argument(s) ", paste(lacking, collapse = ", "), ": this is not the step-3 build lib_s3.", call. = FALSE)
  seed <- bp_task_seed(task$task_key)
  if (!identical(as.integer(seed), as.integer(task$seed))) stop("The seed of the key differs from the task table's.", call. = FALSE)
  loaded <- bp_task_loaded()
  cat(".libPaths():", loaded$libPaths, sep = "\n  "); print(loaded$packages)
  dataset <- readRDS(input)
  if (!identical(dataset$dataset_id, task$dataset_id)) stop("The file holds ", dataset$dataset_id, ", not ", task$dataset_id, call. = FALSE)
  cat("task", row, task$dataset_id, task$config, "lib:", lib, "\n")
  base_args <- bp_args_unpack(task$args_hex)
  extra <- if (is.na(task$extra_hex) || !nzchar(task$extra_hex)) list() else bp_args_unpack(task$extra_hex)
  merged <- bp_args_pack(c(base_args, extra))
  result <- s3_fit_once(dataset, task, merged, study)      # K1d failures are caught inside the fit (patch 07) and recorded in diagnostics$unseen_range$error
  fit <- result$fit; result$fit <- NULL
  result$forms <- if (identical(result$status, "ok") && !is.null(fit)) {
    f <- tryCatch(s3_forms_extract(fit, c(base_args, extra), dataset$nodes$karyotype), error = function(e) list(field_errors = paste("forms extraction failed:", conditionMessage(e))))
    f
  } else list(k1d_status = if (length(extra)) "not run (fit failed)" else "not requested", field_errors = "fit failed: no forms")
  rm(fit); invisible(gc())
  result$dataset_id <- dataset$dataset_id; result$config <- task$config; result$array <- task$array
  result$source_id <- if (is.null(task$source_id) || is.na(task$source_id)) dataset$dataset_id else task$source_id
  result$observed_karyotypes <- nrow(dataset$counts)
  cat(task$dataset_id, task$config, result$status, round(result$seconds, 1), "s;", result$detail, "\n")
  memory <- bp_peak_memory()
  info <- suppressWarnings(rc_task_info())
  build <- bp_task_build(lib)
  prov <- list(task = task, task_key = task$task_key, task_info = info, input_sha256 = input_sha, input_file = input,
               dataset_id = dataset$dataset_id, config = task$config, options = task$args, extra_options = if (length(extra)) names(extra) else NULL,
               oracle = task$oracle, build = build, library = lib, dataset_fingerprint = dataset$fingerprint,
               platform = bp_task_platform(), host = Sys.info()[["nodename"]], cpu_model = bp_host_cpu_model(),
               seconds = result$seconds, peak_memory_mb = memory$mb, peak_memory_kind = memory$kind,
               build_hash = Sys.getenv("BP_BUILD_HASH"), run_context = Sys.getenv("BP_RUN_CONTEXT"), so_hash = build$so_sha256, image = Sys.getenv("DL_SIF_SHA256"),
               status = result$status, convergence = if (!is.null(result$extract)) result$extract$convergence else NA_integer_,
               history = if (!is.null(result$extract)) result$extract$history else NA_real_,
               loaded = bp_task_loaded(), code = s3_code_hash(study, bench),
               slurm = Sys.getenv(c("SLURM_JOB_ID", "SLURM_ARRAY_JOB_ID", "SLURM_ARRAY_TASK_ID")),
               image_sha256 = Sys.getenv("DL_SIF_SHA256"), table = basename(table_file), row = row, step = "step3",
               written = format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z"))
  if (!bp_save_new(prov, prov_file)) stop("The sidecar appeared while the fit ran: ", prov_file, call. = FALSE)
  result$sidecar <- prov
  if (!bp_save_new(result, out)) stop("The output appeared while the fit ran: ", out, call. = FALSE)
  "done"
}
