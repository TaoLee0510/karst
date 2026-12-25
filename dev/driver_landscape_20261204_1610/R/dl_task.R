# Task runner of step 1: one task = one data set x one fit type (brief W1.2, part B).
#
# Fit types:
#   karst_default  karst_sparse_joint_balance, build lib_base, all data sets
#   karst_known    the same call with the driver chromosomes as the fit argument
#                  `driver_chromosomes` (W1.1), build lib_known, driver data sets only
#   alfak          alfak_minobs20 (minobs 20, nboot 45, n0 5e4, nb 2e6, nn_prior
#                  "empirical"), the image's alfakR f93b2d2, all data sets
#
# Seeding (G0, point 3): the benchmark's own key `own_fit|dataset_id|type|minobs|
# beta|arguments`, set by stt_run_method() (alfak) and by dl_karst_fit() (KARST).
# This file never sets RC_TASK_SEED and adds no key of its own. repro.R must be
# loaded: dl_task_assert_seeding() stops otherwise (the fit would run unseeded
# without any error).
#
# Output (never overwritten):
#   <out_root>/results/step1/fits/<fit_type>/<dataset_id>.rds        the result
#   <out_root>/results/step1/fits/<fit_type>/<dataset_id>.prov.rds   the sidecar
# The sidecar is written first and the result renamed into place last, so that a
# result file always has its sidecar.

dl_fit_types <- c("karst_default", "karst_known", "alfak")

# Locations. `bench` is benchmark_rc (REPO/benchmark/benchmark_rc locally, BRC on the HPC).
dl_task_bench_dir <- function(study) {
  env <- Sys.getenv("BRC", "")
  if (nzchar(env)) return(env)
  normalizePath(file.path(study, "..", "..", "benchmark", "benchmark_rc"), mustWork = TRUE)
}

# One thread everywhere.
dl_task_threads <- function() {
  Sys.setenv(OMP_NUM_THREADS = "1", OPENBLAS_NUM_THREADS = "1", MKL_NUM_THREADS = "1")
  invisible(TRUE)
}

# The library of a fit type, first on .libPaths(). DL_LIB (set by hpc/env.sh)
# overrides the local default; the word "image" means: use the image's own
# packages (alfak on the HPC). Returns the library path used, or "image".
dl_task_set_library <- function(fit_type, study) {
  env <- Sys.getenv("DL_LIB", unset = NA_character_)
  lib <- if (!is.na(env) && nzchar(env)) env else
    file.path(study, c(karst_default = "lib_base", karst_known = "lib_known", alfak = "lib_alfak")[[fit_type]])
  if (identical(lib, "image")) return("image")
  if (!dir.exists(lib)) stop("The library does not exist: ", lib, call. = FALSE)
  .libPaths(c(normalizePath(lib), .libPaths()))
  normalizePath(lib)
}

# Source repro.R and the benchmark's own scripts (read only), and the study's KARST wrapper.
dl_task_load <- function(study, bench = dl_task_bench_dir(study)) {
  source(file.path(bench, "Code", "common", "repro.R"), local = FALSE)
  own <- file.path(bench, "Code", "rc", "own", "benchmark", "sparse_two_timepoint")
  for (f in c("landscape.R", "config.R", "score.R", "methods.R")) source(file.path(own, f), local = FALSE)
  source(file.path(study, "R", "dl_karst_fit.R"), local = FALSE)
  source(file.path(study, "R", "dl_forecast.R"), local = FALSE)   # dl_forecast_list() for alfak's M5
  invisible(bench)
}

# Stop unless the seeding functions exist (see the header).
dl_task_assert_seeding <- function() {
  for (f in c("rc_task_init", "rc_set_seed", "rc_task_info", "stt_run_method")) {
    if (!exists(f, mode = "function", envir = globalenv())) {
      stop("`", f, "` is not defined: repro.R (or the benchmark's methods.R) is not loaded, and the fit would ",
           "run unseeded without any error.", call. = FALSE)
    }
  }
  if (nzchar(Sys.getenv("RC_TASK_SEED"))) stop("RC_TASK_SEED is set; the study seeds fits by their own key only.", call. = FALSE)
  invisible(TRUE)
}

# Stop unless the alfakR in use is the image's f93b2d2. Order of evidence:
#  1. a RemoteSha / GithubSHA1 in the package's DESCRIPTION, if present, must start with `commit`;
#  2. otherwise the image must be the verified one: hpc/env.sh exports DL_SIF_SHA256 after checking the
#     image's recorded SHA-256 and DL_SIF_SHA256_EXPECTED is the freeze's value;
#  3. locally the build from `git archive f93b2d2` is in lib_alfak (the library path must be that one).
dl_task_assert_alfak <- function(lib, study, commit = "f93b2d2") {
  if (!requireNamespace("alfakR", quietly = TRUE)) stop("alfakR is not installed.", call. = FALSE)
  desc <- utils::packageDescription("alfakR")
  sha <- desc$RemoteSha %||% desc$GithubSHA1
  where <- find.package("alfakR")
  home <- Sys.getenv("HOME")
  if (nzchar(home) && startsWith(normalizePath(where), normalizePath(home)) && !startsWith(normalizePath(where), normalizePath(study))) {
    stop("alfakR is loaded from the home folder (", where, "), not from the image.", call. = FALSE)
  }
  if (!is.null(sha)) {
    if (!startsWith(sha, commit)) stop("alfakR is at ", sha, ", not ", commit, ".", call. = FALSE)
    return(list(how = "DESCRIPTION", sha = sha, path = where))
  }
  if (identical(lib, "image")) {
    seen <- Sys.getenv("DL_SIF_SHA256"); want <- Sys.getenv("DL_SIF_SHA256_EXPECTED")
    if (!nzchar(want) || !identical(seen, want)) {
      stop("alfakR has no commit record and the image's SHA-256 was not verified (DL_SIF_SHA256 = '", seen, "').", call. = FALSE)
    }
    return(list(how = "image sha256", sha = seen, path = where))
  }
  if (!startsWith(normalizePath(where), normalizePath(file.path(study, "lib_alfak")))) {
    stop("alfakR is not the study's lib_alfak (f93b2d2): ", where, call. = FALSE)
  }
  list(how = "lib_alfak (git archive f93b2d2)", sha = commit, path = where)
}

# The build record of the sidecar: package version, the source commit given by
# hpc/env.sh (DL_BUILD_<fit type>), and the library.
dl_task_build <- function(fit_type, lib, study) {
  pkg <- if (identical(fit_type, "alfak")) "alfakR" else "karst"
  list(package = pkg, version = as.character(utils::packageVersion(pkg)), path = find.package(pkg), library = lib,
       source_commit = Sys.getenv(paste0("DL_BUILD_", fit_type), unset = c(
         karst_default = "db9893c1", karst_known = "db9893c1+driver_known.patch", alfak = "f93b2d2")[[fit_type]]))
}

# SHA-256 of a file: digest if installed, else openssl, else the system's sha256sum / shasum.
dl_task_sha256 <- function(path) {
  if (requireNamespace("digest", quietly = TRUE)) return(digest::digest(path, algo = "sha256", file = TRUE))
  if (requireNamespace("openssl", quietly = TRUE)) return(as.character(openssl::sha256(file(path))))
  tool <- if (nzchar(Sys.which("sha256sum"))) c("sha256sum", character()) else c("shasum", "-a", "256")
  out <- system2(tool[[1L]], c(tool[-1L], shQuote(path)), stdout = TRUE)
  sub(" .*", "", out[[1L]])
}

# The platform of the run (the data set carries its own fingerprint).
dl_task_platform <- function() {
  info <- Sys.info()
  list(os = paste(info[["sysname"]], info[["release"]], info[["machine"]]), r_platform = R.version$platform,
       r_version = R.version.string, node = info[["nodename"]])
}

# Versions and paths of what the fit used: .libPaths() and the packages that matter.
dl_task_loaded <- function() {
  pk <- c("karst", "alfakR", "TMB", "Matrix", "RcppEigen")
  list(libPaths = .libPaths(),
       packages = do.call(rbind, lapply(pk, function(p) {
         where <- system.file(package = p)   # the first library on the path that has it; loads nothing
         data.frame(package = p, version = if (nzchar(where)) as.character(utils::packageDescription(p)$Version) else NA_character_,
                    path = if (nzchar(where)) where else NA_character_, loaded = p %in% loadedNamespaces(), stringsAsFactors = FALSE)
       })))
}

# SHA-256 over the study's code that the runner uses (R/ and scripts/ files, sorted by path) and the
# benchmark's methods.R and repro.R as read.
dl_task_code_hash <- function(study, bench) {
  files <- c(file.path(study, c("R/dl_task.R", "R/dl_karst_fit.R", "R/dl_forecast.R", "scripts/run_task.R")),
             file.path(bench, "Code", "common", "repro.R"),
             file.path(bench, "Code", "rc", "own", "benchmark", "sparse_two_timepoint", c("methods.R", "config.R", "landscape.R", "score.R")))
  key <- c(sub(paste0("^", study, "/"), "study/", files[1:4]), sub(paste0("^", bench, "/"), "bench/", files[-(1:4)]))
  ord <- order(key, method = "radix")
  lines <- paste(key[ord], vapply(files[ord], dl_task_sha256, ""), sep = " ")
  list(hash = rc_sha256(paste(lines, collapse = "\n")), files = lines)
}

# Run one fit. Returns the result list (status, detail, prediction, seconds, and for KARST the
# extract, extract_error, task, build, method).
dl_task_fit <- function(dataset, fit_type, work_dir) {
  nodes <- dataset$nodes
  switch(fit_type,
    karst_default = dl_karst_fit(dataset, nodes, dl_karst_method()),
    karst_known = dl_karst_fit(dataset, nodes, dl_karst_method(dl_driver_chromosomes(dataset))),
    alfak = {
      config <- stt_config()
      # One fit; the nodes are the scored ones first, unchanged, then the forecast-list karyotypes that
      # are not scored (counts 0, distance 99). The benchmark's wrapper discards alfak's landscape, so
      # M5's list is predicted in the same call. `prediction` keeps the scored rows only. `detail`
      # (frequent, kriging_only) counts all rows, the extra ones included.
      forecast <- dl_forecast_list(dataset)
      extra <- setdiff(forecast, nodes$karyotype)
      ext <- nodes
      if (length(extra)) {
        add <- nodes[rep(1L, length(extra)), , drop = FALSE]
        for (nm in names(add)) {
          add[[nm]] <- if (nm == "karyotype") extra else if (nm == "distance") 99L else if (is.logical(add[[nm]])) FALSE else
            if (is.numeric(add[[nm]])) (if (nm == "truth_rate") NA_real_ else 0) else add[[nm]]
        }
        ext <- rbind(nodes, add)
      }
      res <- stt_run_method(config$methods[["alfak_minobs20"]], dataset, ext, work_dir)
      if (identical(res$status, "ok")) {
        all_pred <- res$prediction
        stopifnot(identical(all_pred$karyotype, ext$karyotype))
        res$prediction_forecast <- all_pred[match(forecast, all_pred$karyotype), , drop = FALSE]
        rownames(res$prediction_forecast) <- NULL
        res$prediction <- all_pred[seq_len(nrow(nodes)), , drop = FALSE]
        rownames(res$prediction) <- NULL
        res$n_forecast_extra <- length(extra)
      }
      res
    },
    stop("Unknown fit type: ", fit_type, call. = FALSE))
}

# One task: row `row` of the task table `table_file` (columns row, dataset_id, file,
# fit_type, observed, sha256, set). `study` is the study folder (code and data sets);
# `out_root` is where results/step1/fits is written (the study folder, or HPC_DIR).
# Exit conventions (for run_task.R): returns "done", "skipped" (the output exists and its
# sidecar records the same input hash) or stops with an error.
dl_task_run <- function(row, table_file, study, out_root = study) {
  dl_task_threads()
  tasks <- utils::read.delim(table_file, stringsAsFactors = FALSE, check.names = FALSE)
  task <- tasks[tasks$row == row, , drop = FALSE]
  if (nrow(task) != 1L) stop("Row ", row, " is not in ", table_file, call. = FALSE)
  fit_type <- task$fit_type
  if (!(fit_type %in% dl_fit_types)) stop("Unknown fit type: ", fit_type, call. = FALSE)
  input <- file.path(study, task$file)
  if (!file.exists(input)) stop("The data set is missing: ", input, call. = FALSE)
  input_sha <- dl_task_sha256(input)
  if (!identical(input_sha, task$sha256)) {
    stop("The data set ", task$dataset_id, " does not have the SHA-256 of the task table (", input_sha, " against ",
         task$sha256, ").", call. = FALSE)
  }
  out_dir <- file.path(out_root, "results", "step1", "fits", fit_type)
  out <- file.path(out_dir, paste0(task$dataset_id, ".rds"))
  prov_file <- paste0(sub("\\.rds$", "", out), ".prov.rds")
  if (file.exists(out)) {
    if (!file.exists(prov_file)) stop("The output exists without its sidecar: ", out, call. = FALSE)
    prov <- readRDS(prov_file)
    if (identical(prov$input_sha256, input_sha)) {
      cat("skipped:", out, "exists with the same input hash\n")
      return("skipped")
    }
    stop("The output exists and its sidecar records another input (", prov$input_sha256, " against ", input_sha,
         "): ", out, call. = FALSE)
  }
  lib <- dl_task_set_library(fit_type, study)
  dl_task_load(study)
  dl_task_assert_seeding()
  alfak_record <- NULL
  if (identical(fit_type, "alfak")) alfak_record <- dl_task_assert_alfak(lib, study)
  if (!identical(fit_type, "alfak") && !identical(lib, "image")) {
    if (!startsWith(find.package("karst"), lib)) stop("karst is not from ", lib, ": ", find.package("karst"), call. = FALSE)
  }
  loaded <- dl_task_loaded()
  cat(".libPaths():", loaded$libPaths, sep = "\n  ")
  print(loaded$packages)
  dataset <- readRDS(input)
  if (!identical(dataset$dataset_id, task$dataset_id)) stop("The file holds ", dataset$dataset_id, ", not ", task$dataset_id, call. = FALSE)
  if (identical(fit_type, "karst_known") && !identical(dataset$role, "driver")) stop("karst_known runs on driver data sets only.", call. = FALSE)
  work_dir <- file.path(tempdir(), paste0(task$dataset_id, "__", fit_type))
  dir.create(work_dir, recursive = TRUE, showWarnings = FALSE)
  cat("task", row, task$dataset_id, fit_type, "lib:", lib, "\n")
  result <- dl_task_fit(dataset, fit_type, work_dir)
  result$dataset_id <- dataset$dataset_id
  result$fit_type <- fit_type
  result$observed_karyotypes <- nrow(dataset$counts)
  cat(task$dataset_id, fit_type, result$status, round(result$seconds, 1), "s;", result$detail, "\n")
  info <- suppressWarnings(rc_task_info())   # reads /proc/cpuinfo, which a Mac does not have
  prov <- list(task_info = info, input_sha256 = input_sha, input_file = task$file, dataset_id = dataset$dataset_id,
               fit_type = fit_type, build = dl_task_build(fit_type, lib, study), alfak = alfak_record,
               library = lib, dataset_fingerprint = dataset$fingerprint, platform = dl_task_platform(),
               seconds = result$seconds,
               loaded = dl_task_loaded(), code = dl_task_code_hash(study, dl_task_bench_dir(study)),
               slurm = Sys.getenv(c("SLURM_JOB_ID", "SLURM_ARRAY_JOB_ID", "SLURM_ARRAY_TASK_ID")),
               image_sha256 = Sys.getenv("DL_SIF_SHA256"), table = basename(table_file), row = row,
               written = format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z"))
  dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
  tmp_prov <- paste0(prov_file, ".tmp", Sys.getpid()); tmp <- paste0(out, ".tmp", Sys.getpid())
  saveRDS(prov, tmp_prov)
  if (!file.rename(tmp_prov, prov_file)) stop("Could not write ", prov_file, call. = FALSE)
  saveRDS(result, tmp)
  if (file.exists(out)) { unlink(tmp); stop("The output appeared while the fit ran: ", out, call. = FALSE) }
  if (!file.rename(tmp, out)) stop("Could not write ", out, call. = FALSE)
  "done"
}
