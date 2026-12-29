# kn_ua_s2a_lib.R -- shared setup of line UA, step 2A.2 part A (design/D_UA_STAGE2A_r3.md, sha256 df586068): constants, hash checks of sourced files, the refusal of output places, the
# input check that stops before any record is read, the record paths and the reader of fit records. A new file. It defines functions only; sourced by the scripts after R/kn_boot_guard.R,
# digest and R/kn_ua_s1_io.R (stage 1, sourced and never edited).

KUA2 <- list(
  version = "UA stage 2A-1 part A Ver1 (design/D_UA_STAGE2A_r3.md df586068)",
  spec_file = "design/D_UA_STAGE2A_r3.md",
  spec_sha256 = "df586068e4267932ecd15b15b14e3e08c75cecc41ec060f160d9c8e8ac277fb6",
  s1_list = "results_local/ua/code/code_set_ua_s1_AB_Ver2.txt",
  s1_list_sha256 = "38345599d816727a3012337a4e16eaa997d06ab6084c3741bcf99311917014b5",
  # sourced files that the stage 1 list does not hold, pinned here
  pins = c("R/kn_e2_fit.R" = "86c4cccbc7d394dd640699f21f0f0b8538aa384ea8a0cc7e36a1adb60390f755", "R/kn_run2_truth_lib.R" = "ed8c833bd701dfc1ddc6cbe3160d45319fcd8d0ff423a8aa3504f2bdc1b4b1fd"),
  label_re = "^ua_s2a_[0-9]{8}$",
  format_bundle = "ua_s2a_bundle_v1", format_draws = "ua_s2a_draws_v1", format_fc = "ua_s2a_fc_v1",
  draw_key = "UA|draws|",
  test_key = "UA|test|",
  floor_v = 0.05,
  n_dev = 25L, n_draw = 50L,
  tol_closed = 1e-8,
  tol_beta = 1e-12,
  dt = 0.1, cut = 1e-12, rescale_at = 1e100,
  not_positive = "mean level not positive",
  no_start = "no start cell on the map",
  no_level = "no start cell on K's map (no level)",
  n_seeds = c(abm5 = 5L, abm20 = 20L, det = 5L),
  # arm -> the engines a new record is made on (spec 6). K0 on abm5 is the remake check of the stored record only.
  arms = list(K0 = c("abm5", "abm20", "det"), K0m = c("abm5", "abm20", "det"),
              `F1a-g0` = "det", `F1a-m` = c("abm5", "det"), `F1b-g0` = c("abm5", "det"), `F1b-m` = c("abm5", "det"),
              `F1c-g0` = c("abm5", "det"), `F1c-m` = c("abm5", "det"),
              N = "det", T = "det", `N-g0` = "det", `N-gm` = "det"),
  reference_arms = c("N", "T", "N-g0", "N-gm"),
  # sources of each step, in the order they are sourced (the boot guard comes first, outside this list)
  deps = list(
    base = c("R/kn_split_guard.R", "R/kn_run2_lib.R", "R/kn_run2_truth_lib.R", "R/kn_e2_lib.R", "R/kn_e2_forecast.R", "R/kn_l2d_gap_lib.R", "R/kn_l2d_gap_io.R"),
    fit = "R/kn_e2_fit.R",
    fc = c("R/kn_measures.R", "R/kn_forecast_measures.R"))
)
# Files of stage 1 and of the earlier studies that every script sources before this library (checked against the stage 1 list too).
KUA2_FIRST <- c("R/kn_boot_guard.R", "R/kn_guard.R", "R/kn_ua_s1_io.R")

kua2_defect <- function(msg) stop(structure(class = c("kn_run2_fail", "error", "condition"), list(message = msg, call = NULL, exit = 1L)))
kua2_missing <- function(msg) stop(structure(class = c("kn_run2_input_missing", "kn_run2_fail", "error", "condition"), list(message = msg, call = NULL, exit = 3L)))

# ---- the hashes of the sourced files -------------------------------------------------------------------------------------------------------

kua2_deps <- function(modes) unique(c(KUA2$deps$base, unlist(KUA2$deps[modes], use.names = FALSE)))

# Every file to be sourced: listed in the stage 1 list (the pinned one) with the same sha256, or pinned above. Stops on a difference. Returns the files.
kua2_check_sources <- function(study, files) {
  pinned <- intersect(files, names(KUA2$pins))
  kus_check_gap(study, setdiff(c(KUA2_FIRST, files), pinned), KUA2$s1_list, KUA2$s1_list_sha256)
  for (f in pinned) {
    if (!identical(digest::digest(file = file.path(study, f), algo = "sha256"), KUA2$pins[[f]])) kua2_defect(paste("a sourced file differs from its pinned sha256:", f))
  }
  if (!identical(digest::digest(file = file.path(study, KUA2$spec_file), algo = "sha256"), KUA2$spec_sha256)) kua2_defect("the spec differs from its frozen sha256")
  invisible(files)
}
kua2_hash_files <- function(study, files) kn_run2_sha_text(vapply(file.path(study, files), function(f) digest::digest(file = f, algo = "sha256"), ""))
# Sources the checked files into the global environment.
kua2_source <- function(study, modes) {
  files <- kua2_deps(modes)
  kua2_check_sources(study, files)
  for (f in files) source(file.path(study, f))
  invisible(files)
}

# ---- output places -------------------------------------------------------------------------------------------------------------------------

# The only output root: <study>/results_hpc/ua/ua_s2a_<date>.
kua2_out_root <- function(study, root) {
  root <- sub("/+$", "", root)
  if (!nzchar(root) || !identical(dirname(root), file.path(study, "results_hpc", "ua")) || !grepl(KUA2$label_re, basename(root)))
    kua2_defect(sprintf("refused: the output root must be <study>/results_hpc/ua/ua_s2a_<date>, not '%s'", root))
  root
}
# `path` must lie below `root`, without ".." and without a symlink inside `root`.
kua2_assert_out <- function(path, root) {
  parts <- strsplit(path, "/", fixed = TRUE)[[1L]]
  if (any(parts %in% c("..", ".")) || !startsWith(path, paste0(root, "/"))) kua2_defect(sprintf("refused: '%s' is outside the output root %s", path, root))
  a <- path
  while (nchar(a) > nchar(root)) {
    link <- Sys.readlink(a)
    if (!is.na(link) && nzchar(link)) kua2_defect(sprintf("refused: '%s' is a symbolic link", a))
    a <- dirname(a)
  }
  link <- Sys.readlink(root)
  if (!is.na(link) && nzchar(link)) kua2_defect(sprintf("refused: the output root is a symbolic link: %s", root))
  invisible(path)
}

# ---- the guards ----------------------------------------------------------------------------------------------------------------------------

# The last setup step of every script that reads: the path guard, then the split guard (R/kn_ua_s1_io.R and R/kn_l2d_gap_io.R, sourced).
kua2_guard_on <- function(study) {
  kl2g_guard(study)
  kn_split_guard_start()
  kus_guard_on()
}

# ---- inputs --------------------------------------------------------------------------------------------------------------------------------

# Stops, naming every absent file, before anything is read. `files`: named character vector (what = path).
kua2_need <- function(files) {
  gone <- files[!file.exists(files)]
  if (length(gone)) kua2_missing(paste0("input files are absent, nothing was read: ", paste(sprintf("%s (%s)", names(gone), gone), collapse = "; ")))
  invisible(TRUE)
}

# The files of the stored records and of the data set that a task-table row names (each record with its run record).
kua2_record_file <- function(study, root, kind, method, rate_id, row_id)
  kn_run2_out_file(kl2g_abs(root, study), list(kind = kind, method = method, rate_id = rate_id, row_id = row_id))
kua2_data_file <- function(study, data_root, generator, dataset_id) file.path(kl2g_abs(data_root, study), "datasets", generator, paste0(dataset_id, ".rds"))
kua2_with_run <- function(files) {
  out <- c(files, paste0(files, ".run.tsv"))
  names(out) <- c(names(files), paste(names(files), "run record"))
  out
}

# A stored fit record: completed, unchanged since its run record, of the data set, and of the sha256 that the table names.
kua2_read_fit <- function(study, root, rate_id, fit_id, dataset_id, expect_sha) {
  kn_run2_assert_guard()
  f <- kua2_record_file(study, root, "fit", "karst", rate_id, fit_id)
  run <- kn_run2_read_record(paste0(f, ".run.tsv"))
  sha <- kn_run2_sha256(f)
  if (!identical(sha, kn_run2_record_value(run, "result_sha256"))) kua2_defect(sprintf("the fit record %s differs from the sha256 of its run file", basename(f)))
  if (is.na(expect_sha) || !identical(sha, expect_sha)) kua2_defect(sprintf("the fit record %s differs from the sha256 the table names", basename(f)))
  rec <- readRDS(f)
  if (!identical(as.character(rec$dataset_id), as.character(dataset_id))) kua2_defect(sprintf("the fit record %s holds another data set", basename(f)))
  list(rec = rec, sha = sha, file = f)
}

# A completed record of this step, unchanged since its run record.
kua2_read_done <- function(f) {
  kn_run2_assert_guard()
  run <- kn_run2_read_record(paste0(f, ".run.tsv"))
  sha <- kn_run2_sha256(f)
  if (!identical(sha, kn_run2_record_value(run, "result_sha256"))) kua2_defect(paste("the record differs from its run record:", basename(f)))
  list(rec = readRDS(f), sha = sha, run = run)
}

# ---- names of the files of this step ----------------------------------------------------------------------------------------------------

kua2_bundle_file <- function(root, rate_id, dataset_id) file.path(root, "maps", rate_id, paste0(dataset_id, "__ua__bundle.rds"))
kua2_draws_file <- function(root, rate_id, dataset_id) file.path(root, "draws", rate_id, paste0(dataset_id, "__ua__draws.rds"))
kua2_refit_file <- function(root, rate_id, dataset_id) file.path(root, "fits", rate_id, paste0(dataset_id, "__ua__fit.rds"))
kua2_fc_row_id <- function(dataset_id, arm, engine) paste(dataset_id, "fc", "ua", arm, engine, sep = "__")
kua2_fc_file <- function(root, arm, engine, rate_id, dataset_id)
  file.path(root, if (engine == "det") "det" else "forecasts", arm, rate_id, paste0(kua2_fc_row_id(dataset_id, arm, engine), ".rds"))

kua2_check_arm <- function(arm, engine) {
  if (!(length(arm) == 1L && arm %in% names(KUA2$arms))) kua2_defect(paste("unknown arm:", arm))
  if (!(length(engine) == 1L && engine %in% KUA2$arms[[arm]])) kua2_defect(sprintf("arm %s is not run on engine %s in stage 2A-1", arm, engine))
  invisible(TRUE)
}
kua2_method_of <- function(arm) if (arm == "T") "ref_true_landscape" else if (arm %in% KUA2$reference_arms) "ref_neutral" else "karst"

# The build id of a package installed in `libdir` (as kn_e2_build_id, without loading it).
kua2_build_id_at <- function(libdir, pkg) {
  d <- file.path(libdir, pkg)
  f <- c(file.path(d, "DESCRIPTION"), file.path(d, "R", paste0(pkg, ".rdb")))
  f <- f[file.exists(f)]
  if (!length(f)) return(NA_character_)
  paste(vapply(f, function(x) digest::digest(file = x, algo = "sha256"), ""), collapse = ";")
}
