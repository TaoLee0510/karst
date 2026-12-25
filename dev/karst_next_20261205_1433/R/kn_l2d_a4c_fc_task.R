# L2D-A4c change (begin; new header; the original's header follows)
# kn_l2d_a4c_fc_task.R -- one forecast row of stage 2 of amendment 4 (line L2d, PLAN_L2d_AMENDMENT_4_r4.md (sha256 e94b702674d092046305d21fe17967eac7b1c42a19e748566e5eefcca1a073b5) 6.3).
# A MARKED COPY of R/kn_l2d_cpl_fc_task_Ver3.R (sha256 a075655d807ba62dc9b93c40bd818d584037a306d0ba817a4b39a48448f77a30). Every changed line or block is marked `L2D-A4c change`; every other line is the original's. Changes:
#   1. it sources R/kn_l2d_a4c_fc_lib.R; plug-in file R/kn_l2d_a4c_fc_plugins.R only; methods karst, alfak-dev, alfak-main, ref_neutral (ref_true_landscape is refused while the settings say make_T = FALSE);
#   2. roots. KN_L2D_A4C_OUT = the label folder (the only write root). KN_L2D_A4C_STAGEC = stage C's label folder (read only). KN_RUN2_OUT = package E's run2 folder (read only).
#      The fit root comes from the ROW (column fit_from: label | stagec | run2 | none) and must be the root its member says; the data root from column data_from (stagec | stage2);
#   3. the forecast is written under <label>/forecasts/ (write_sub main), <label>/check/forecasts/ (check) or <label>/check/rerun/forecasts/ (check_rerun), asserted before the begin step;
#      a write below stage C's folder or run2 is refused;
#   4. the references run with the patched landscape code of stage C, as stage C ran them (the original's).
#   Rscript R/kn_l2d_a4c_fc_task.R TABLE TASK
#   Rscript R/kn_l2d_a4c_fc_task.R --code-hash KIND METHOD PLUGINS
# L2D-A4c change (end)
# L2D_C.F3 (begin; replaces lines 1-20 of the original; header)
# kn_l2d_cpl_fc_task.R -- one forecast row of stage C of line L2d (step C.F3; design/D2d_COUPLING_FC_r4.md (sha256 729bae6a1673bcb300721c178d30c513ff9a2138d58ac6e8a445994955907ac2) 3, 6, 7).
# A MARKED COPY of R/kn_l2d_s6_fc_task.R (stage 6's, sha256 fc1875f4de563e4383c659b0b5776c245d54ab3be7dab970ec11a82d61b1b94e, the version in code_set_s6_v6.txt), itself a marked copy of R/kn_run2_task.R. Every change is marked `L2D_C.F3`;
# every other line is the original's. Changes:
#   1. it sources R/kn_l2d_cpl_fc_lib.R; plug-in file R/kn_l2d_cpl_fc_plugins.R only; kind forecast; methods karst (the forecast of a fit), ref_true_landscape and ref_neutral (the references);
#   2. the roots. KN_RUN2_OUT = package E's run2 folder (read only: the stored default fits of the checks R1 and R2 and, for them, the stored data sets and populations). KN_L2D_CPL_OUT = the label folder
#      <study>/results_hpc/l2d/<label> with a last part matching ^l2d_cpl_; the stage-C data sets lie under <label>/datasets, the populations under <label>/populations, the fits under <label>/fits; the forecast is written under
#      <label>/forecasts (a row of the check set, purpose L2d-cpl-fc-check, under <label>/fc_check/forecasts so that no stored-data id stands among stage C's);
#   3. the fit root comes from the ROW's variant (kl2f_fit_root): F-L2d-U0 to F-L2d-U4b read a fit under the label folder whose id ends in __L2d-U0 ... __L2d-U4b; F-L2d-K0 reads package E's fit whose id ends in __default; references have no fit;
#   4. KN_SUPERSEDE is refused; no stage library (lib_l2d_*) on the library path, and the pinned engine library lib_alfak_dev_f93b2d2 on it; the patched landscape library of a reference is RVSIM_LIB, never R_LIBS;
#   5. the runner hash also covers this file and R/kn_l2d_cpl_fc_lib.R (R/kn_l1e_fc_lib.R enters the method hash through the plug-in's code files); --code-hash mode as the original;
#   6. a reference's record carries `patched`: the name and BUILD.tsv hash of the patched landscape code and the sources.tsv hash of its library; both enter the run record as compared items, so that a rerun with other code is refused;
#   7. the record carries `fit_info` (the fitted set `levels`, the reference, the form and the outside rule of the fit it was made from), as stage 6's.
#   Rscript R/kn_l2d_cpl_fc_task.R TABLE TASK
#   Rscript R/kn_l2d_cpl_fc_task.R --code-hash KIND METHOD PLUGINS
# Everything else (environment, setup order of rule 1, guards, run protocol, exit codes, the engine call) is R/kn_run2_task.R's and package E's, whose header follows.   # L2D_C.F3
# L2D_C.F3 (end)
# L2D_C.F4_fix (begin; header of the fix round)
# kn_l2d_cpl_fc_task_Ver3.R: the fix round of step L2D_C.F4_fix on kn_l2d_cpl_fc_task.R (the first version stays). Every changed line carries `L2D_C.F4_fix`. Changed: the Ver2 names of the library and the plug-in file; the runner hash   # L2D_C.F4_fix2
# covers stage C's library (it named stage 6's, audit 18); a check row can be written under <label>/fc_check/<KN_L2D_CHECK_SUB>/ (a folder of its own, for the rerun of R2 on a node of the stored side's kind, audit 7d).
# L2D_C.F4_fix (end)
# ----------------------------------------------------------------------------------------------------------------------------------------
# kn_run2_task.R -- one row of a stage-2 task table: one fit or one forecast run (step RUN-2; PLAN_Ver5 5, 11.3, 12).
#
#   Rscript R/kn_run2_task.R TABLE TASK
#     TABLE  a task table made by R/kn_run2_make_tables.R (or by E4 with the same columns), absolute or relative to KN_STUDY
#     TASK   its `task` number (hpc/run2_array_task.sh passes SLURM_ARRAY_TASK_ID + KN_ARRAY_OFFSET)
#
# Environment:
#   KN_RUN2_PLUGINS   the R file that registers the method plug-ins (kn_run2_register; R/kn_run2_stub.R for tests)
#   KN_RUN2_METHOD, KN_RUN2_KIND  the method and kind of this array (one array = one method); the row must match
#   KN_RUN2_OUT       results root of stage 2 (default <KN_OUT>/run2)
#   KN_RUN2_DATASETS  folder of the data sets (default <KN_OUT>/datasets; files <generator>/<dataset_id>.rds)
#   KN_RUN2_POPULATIONS  folder of the populations (default <KN_OUT>/populations), read only by needs_truth plug-ins
#   KN_RUN2_NODES     folder of the node files written by R/kn_run2_truth.R (default <KN_RUN2_OUT>/truths/truth; files <rate_id>/<dataset_id>__nodes.tsv);
#                     KN_RUN2_REQUIRE_NODES=1: a two-time-point fit without its node file stops (input missing, exit 3)
#   KN_CODE_HASH      the array's code hash (hpc/run2_submit.sh); KN_MEM_TIER its memory tier; KN_SUPERSEDE=1 see kn_run2_begin
#
# Setup in the order of rule 1 (PLAN_Ver5 5): kn_guard_install (kn_boot_guard.R) first; then every package and every
# source(), the plug-ins' packages included; kn_guard_install again (readers of packages loaded since); then
# kn_split_guard_start(<task table>) as the LAST setup step. kn_split_guard_active() is checked after the setup and
# before every read (rule 2). Exit codes: 0 done (a recorded method error is done), 1 a defect, 3 an input is missing,
# 4 R ran out of memory, 5 a guard refused a read.
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) kn_guard_install(strict = TRUE)
suppressPackageStartupMessages(library(digest))                                    # (2) packages and sources
source(file.path(KN_STUDY, "R", "kn_split_guard.R"))
source(file.path(KN_STUDY, "R", "kn_run2_lib.R"))
source(file.path(KN_STUDY, "R", "kn_l2d_a4c_fc_lib.R"))                                 # KL2A4C, KL2F (and KL1F: the one file of O-L1e that is sourced)   # L2D-A4c change
args <- commandArgs(trailingOnly = TRUE)
code_hash_mode <- length(args) == 4L && args[[1L]] == "--code-hash"                 # L2D-FC change 5
if (code_hash_mode) { Sys.setenv(KN_RUN2_KIND = args[[2L]], KN_RUN2_METHOD = args[[3L]], KN_RUN2_PLUGINS = args[[4L]]); args <- c("-", "0") }
if (length(args) != 2L) stop("usage: kn_l2d_a4c_fc_task.R TABLE TASK | --code-hash KIND METHOD PLUGINS", call. = FALSE)   # L2D-A4c change
table_file <- if (grepl("^/", args[[1L]])) args[[1L]] else file.path(KN_STUDY, args[[1L]])
task_no <- as.integer(args[[2L]])
if (is.na(task_no)) stop("TASK must be an integer", call. = FALSE)
plugins_file <- Sys.getenv("KN_RUN2_PLUGINS", "")
want_method <- Sys.getenv("KN_RUN2_METHOD", ""); want_kind <- Sys.getenv("KN_RUN2_KIND", "")
if (!nzchar(plugins_file) || !nzchar(want_method) || !nzchar(want_kind)) stop("KN_RUN2_PLUGINS, KN_RUN2_METHOD and KN_RUN2_KIND must be set", call. = FALSE)
# L2D-A4c change (begin; the plug-in file and the methods)
if (!identical(basename(plugins_file), "kn_l2d_a4c_fc_plugins.R") || want_kind != "forecast" || !(want_method %in% c("karst", KL2F$alfak_methods, "ref_neutral", "ref_true_landscape")))
  stop("kn_l2d_a4c_fc_task.R runs the plug-in R/kn_l2d_a4c_fc_plugins.R for kind forecast and the methods karst, alfak-dev, alfak-main, ref_neutral and ref_true_landscape only", call. = FALSE)
if (want_method == "ref_true_landscape" && !isTRUE(KL2A4C$make_T) && !(identical(Sys.getenv("KN_L2D_TEST"), "1") && identical(Sys.getenv("KN_L2D_TEST_SMALL"), "1")))
  stop("refused: the true-landscape forecast is not made in this stage (settings: make_T = FALSE)", call. = FALSE)
# L2D-A4c change (end)
source(kn_run2_abs(plugins_file, KN_STUDY))
plugin <- kn_run2_plugin(want_kind, want_method)
for (p in plugin$packages) suppressPackageStartupMessages(loadNamespace(p))
hashes <- kn_run2_code_hashes(plugin, plugins_file, KN_STUDY)                     # code files only (no data)
hashes$runner <- kn_run2_sha_text(c(hashes$runner, digest::digest(file = file.path(KN_STUDY, "R", "kn_l2d_a4c_fc_task.R"), algo = "sha256"), digest::digest(file = file.path(KN_STUDY, "R", "kn_l2d_a4c_fc_lib.R"), algo = "sha256")))   # L2D-A4c change
hashes$combined <- kn_run2_sha_text(c(hashes$runner, hashes$method, hashes$library))
if (code_hash_mode) {                                                               # L2D-FC change 5: as R/kn_run2_code_hash.R prints it
  cat(hashes$combined, "\n", "runner ", hashes$runner, "\n", "method ", hashes$method, "\n", "library ", hashes$library, "\n", sep = "")
  cf <- unique(sub(paste0("^", KN_STUDY, "/"), "", normalizePath(kn_run2_abs(plugin$code_files, KN_STUDY), mustWork = TRUE)))
  if (length(cf)) cat(paste0("code_file ", cf, "\n"), sep = "")
  quit(status = 0L)
}
kn_guard_install(sealed = file.path(KN_STUDY, "isolation", "SEALED.tsv"), allowed = KN_ALLOWED, strict = TRUE)   # readers of the packages loaded above
tab <- kn_split_guard_start(table_file); kn_run2_assert_guard()                                             # (3) kn_split_guard_start(): LAST setup step
if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)   # rule 2

out_root <- Sys.getenv("KN_RUN2_OUT", file.path(KN_OUT, "run2"))                   # fits are read from here
# L2D-A4c change (begin; the roots and the refusals)
# Two read roots (package E's run2, stage C's label folder) and one write root (the label folder of this stage).
fc_root <- sub("/+$", "", Sys.getenv("KN_L2D_A4C_OUT", ""))
stagec_root <- sub("/+$", "", Sys.getenv("KN_L2D_A4C_STAGEC", ""))
fc_base <- file.path(kl1f_norm(KN_STUDY), "results_hpc", "l2d")
if (!nzchar(fc_root) || !startsWith(kl1f_norm(fc_root), paste0(fc_base, "/")) || !kl2f_label_ok(basename(fc_root)))
  stop("KN_L2D_A4C_OUT must be set, lie below <study>/results_hpc/l2d/ and end in a label l2d_a4cpl_<date>", call. = FALSE)
if (!nzchar(stagec_root) || basename(stagec_root) != KL2A4C$data_label || !dir.exists(stagec_root))
  stop("KN_L2D_A4C_STAGEC must be set to stage C's label folder ", KL2A4C$data_label, call. = FALSE)
for (ro in c(out_root, stagec_root)) if (startsWith(paste0(kl1f_norm(fc_root), "/"), paste0(kl1f_norm(ro), "/")) || startsWith(paste0(kl1f_norm(ro), "/"), paste0(kl1f_norm(fc_root), "/")))
  stop("the label folder and a read root (run2, stage C) must not lie below one another", call. = FALSE)
if (nzchar(Sys.getenv("KN_SUPERSEDE"))) stop("KN_SUPERSEDE is set: a label is never overwritten", call. = FALSE)
.kl2f_libs <- strsplit(Sys.getenv("R_LIBS", ""), ":", fixed = TRUE)[[1L]]
if (any(grepl("^lib_l2d", basename(.kl2f_libs)))) stop("a stage library (lib_l2d_*) is on the library path of a forecast task (the patched simulators are RVSIM_LIB, not R_LIBS)", call. = FALSE)
if (!("lib_alfak_dev_f93b2d2" %in% basename(.kl2f_libs))) stop("every forecast task uses the pinned engine library lib_alfak_dev_f93b2d2: it is not on R_LIBS", call. = FALSE)
# the data sets and populations of the check rows (package E's folders); the other rows read stage C's own
ds_root_std <- Sys.getenv("KN_RUN2_DATASETS", file.path(KN_OUT, "datasets"))
pop_root_std <- Sys.getenv("KN_RUN2_POPULATIONS", file.path(KN_OUT, "populations"))
node_root <- Sys.getenv("KN_RUN2_NODES", file.path(out_root, "truths", "truth"))
# L2D-A4c change (end)

# A condition that ends the task with a given exit code.
fail <- function(msg, code, class = "kn_run2_fail") stop(structure(class = unique(c(class, "kn_run2_fail", "error", "condition")), list(message = msg, call = NULL, exit = code)))

main <- function() {
  row <- tab[tab$task == task_no, , drop = FALSE]
  if (nrow(row) != 1L) fail(sprintf("task %d is not exactly one development row of %s", task_no, basename(table_file)), 1L)
  if (row$kind != want_kind || row$method != want_method) fail(sprintf("row %s is %s/%s, the array is %s/%s", row$row_id, row$kind, row$method, want_kind, want_method), 1L)
  if (!(row$variant %in% plugin$variants)) fail(sprintf("the plug-in %s does not run variant %s", plugin$name, row$variant), 1L)
# L2D-A4c change (begin; the rows of stage 2: member, roots, the write folder)
  if (is.na(row$fit_ids)) row$fit_ids <- ""                         # a neutral table holds no fit id at all: the reader gives NA for a column that is empty in every row
  is_ref <- row$method %in% c("ref_true_landscape", "ref_neutral")
  is_check <- identical(as.character(row$data_from), "stage2")
  if (row$purpose != KL2F$purpose || row$kind != "forecast" || !(row$variant %in% (if (row$method == "karst") KL2F$fc_variants else "none")))
    fail(sprintf("row %s is not a forecast row of stage 2 of amendment 4 (purpose %s, method %s, variant %s)", row$row_id, row$purpose, row$method, row$variant), 1L)
  if (!(as.character(row$data_from) %in% c("stagec", "stage2")) || !identical(is_check, as.character(row$write_sub) %in% c("check", "check_rerun")))
    fail(sprintf("row %s: data_from (%s) and write_sub (%s) do not belong together", row$row_id, row$data_from, row$write_sub), 1L)
  # the fit root comes from the row and must be the member's; the fit id must end as the variant says; a reference has no fit
  want_from <- if (row$method == "ref_true_landscape") "none" else kn_a4c_fit_from(row$method, row$variant, is_check)
  if (!identical(as.character(row$fit_from), want_from)) fail(sprintf("row %s: fit_from is %s, its member reads from %s", row$row_id, row$fit_from, want_from), 1L)
  if (is_ref) {
    if (nzchar(row$fit_ids)) fail(sprintf("row %s: a reference row names a fit (%s)", row$row_id, row$fit_ids), 1L)
    fit_root <- NA_character_
  } else {
    if (!nzchar(row$fit_ids) || !all(endsWith(strsplit(row$fit_ids, ";", fixed = TRUE)[[1L]], KL2F$fit_id_end[[row$variant]])))
      fail(sprintf("row %s: fit_ids (%s) does not end in %s, as variant %s requires", row$row_id, row$fit_ids, KL2F$fit_id_end[[row$variant]], row$variant), 1L)
    fit_root <- kn_a4c_fit_root(row$fit_from, fc_root, stagec_root, out_root)
  }
  w_root <- kn_a4c_fc_write_root(fc_root, row$write_sub)
  ds_root <- if (is_check) ds_root_std else file.path(stagec_root, "datasets")
  pop_root <- if (is_check) pop_root_std else file.path(stagec_root, "populations")
  out <- kn_run2_out_file(w_root, row)                                            # the write root
  if (!startsWith(kl1f_norm(dirname(out)), paste0(kl1f_norm(w_root), "/forecasts/")) || !startsWith(kl1f_norm(dirname(out)), paste0(kl1f_norm(fc_root), "/")))
    fail(paste0("the forecast file lies outside KN_L2D_A4C_OUT: ", out), 1L)
  patched_info <- if (is_ref) {
    code <- Sys.getenv("KN_CPL_CODE", file.path(KN_STUDY, "lib_l2d_cpl_code"))
    list(code = basename(code), build_sha256 = kn_run2_sha256(file.path(code, "BUILD.tsv")), library = basename(Sys.getenv("RVSIM_LIB")),
         library_sources_sha256 = kn_run2_sha256(file.path(Sys.getenv("RVSIM_LIB"), "rvsim", "sources.tsv")), has_family_c = exists("rv_cpl_parts_cpp", mode = "function"))
  } else NULL
  if (is_ref && !isTRUE(patched_info$has_family_c)) fail("a reference task without the patched landscape code (no rv_cpl_parts_cpp): the unpatched evaluator does not know family C", 1L)
# L2D-A4c change (end)
  ds_file <- file.path(ds_root, row$generator, paste0(row$dataset_id, ".rds"))

  kn_run2_assert_guard()                                                          # rule 2, before the reads
  if (!file.exists(ds_file) || !file.exists(paste0(ds_file, ".run.tsv"))) fail(paste0("the data set is missing or has no completed run record: ", ds_file), KR2$exit_input_missing, "kn_run2_input_missing")
  inputs <- c(dataset = kn_run2_sha256(ds_file))
  node_file <- file.path(node_root, row$rate_id, paste0(row$dataset_id, "__nodes.tsv"))
  use_nodes <- row$kind == "fit" && row$n_tp == 2L && file.exists(node_file)
  if (row$kind == "fit" && row$n_tp == 2L && !use_nodes && Sys.getenv("KN_RUN2_REQUIRE_NODES") == "1")
    fail(paste0("the node file of a two-time-point data set is missing (run R/kn_run2_truth.R first): ", node_file), KR2$exit_input_missing, "kn_run2_input_missing")
  if (use_nodes) inputs <- c(inputs, nodes = kn_run2_sha256(node_file))
  fit_ids <- if (row$kind == "forecast" && nzchar(row$fit_ids)) strsplit(row$fit_ids, ";", fixed = TRUE)[[1L]] else character(0)
  fit_files <- vapply(fit_ids, function(fid) kn_run2_out_file(fit_root, list(kind = "fit", method = row$method, rate_id = row$rate_id, row_id = fid)), "")   # L2D-FC change 2: the fit root of the row's variant
  for (f in fit_files) if (!(file.exists(f) && file.exists(paste0(f, ".run.tsv")))) fail(paste0("the fit record is missing or not completed: ", f), KR2$exit_input_missing, "kn_run2_input_missing")
  if (length(fit_files)) inputs <- c(inputs, stats::setNames(vapply(fit_files, kn_run2_sha256, ""), paste0("fit:", fit_ids)))

  seed_keys <- if (row$kind == "fit") row$seed_key else kn_run2_fc_seed_keys(row$dataset_id)
  seeds <- kn_run2_seed(seed_keys)
  row_md5 <- digest::digest(paste(unlist(row[setdiff(names(row), "task")]), collapse = "|"), algo = "md5", serialize = FALSE)
  cmp <- c(code_hash = hashes$combined, runner_hash = hashes$runner, method_hash = hashes$method, library_hash = hashes$library,
           row_md5 = row_md5, seed = paste(seeds, collapse = ","), stats::setNames(inputs, paste0("input_sha256:", names(inputs))))
# L2D_C.F3 (begin; inserted before line 136 of the original; change 6)
  if (!is.null(patched_info)) cmp <- c(cmp, patched_build_sha256 = patched_info$build_sha256, patched_library_sources_sha256 = patched_info$library_sources_sha256)   # a rerun with other patched code is refused (change 6)
# L2D_C.F3 (end)
  info <- rbind(do.call(kn_run2_info, c(list(row_id = row$row_id, task = task_no, table = basename(table_file), kind = row$kind, purpose = row$purpose,
                                             method = row$method, arm = row$arm, variant = row$variant, beta_fit = row$beta_fit, beta_forecast = row$beta_forecast,
                                             seed_key = seed_keys, plugins = plugins_file, plugin = plugin$name, memory_tier = kn_run2_memory_tier(),
                                             node = Sys.info()[["nodename"]], R = R.version.string, started = format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z"),
                                             slurm_job = Sys.getenv("SLURM_JOB_ID"), slurm_array_job = Sys.getenv("SLURM_ARRAY_JOB_ID"),
                                             slurm_array_task = Sys.getenv("SLURM_ARRAY_TASK_ID"), sif_sha256 = Sys.getenv("KN_SIF_SHA256")))),
                data.frame(item = paste0("cmp:", names(cmp)), value = kn_run2_clean(cmp), stringsAsFactors = FALSE))
  if (kn_run2_begin(out, info) == "exists") { cat(sprintf("EXISTS, not rerun (record verifies): %s\n", row$row_id)); return(invisible(0L)) }

  t_start <- proc.time()[["elapsed"]]
  kn_run2_assert_guard()
  ds <- readRDS(ds_file)
  if (!identical(ds$dataset_id, row$dataset_id)) fail("the data set file holds another data set", 1L)
  # what a method sees: the training counts only (no targets, no divisions, no truth flags)
  train <- list(dataset_id = ds$dataset_id, counts = ds$counts, days = ds$days, days_rel = ds$days_rel, depth = ds$depth,
                cutoff_day = ds$cutoff_day, t0 = ds$t0)
  truth_read <- FALSE
  ctx <- list(tmp = tempfile("kn_run2_"), memory_tier = kn_run2_memory_tier(), log = function(msg) message(row$row_id, ": ", msg))
  dir.create(ctx$tmp)
  if (isTRUE(plugin$needs_truth)) {
    ctx$dataset_full <- function() { truth_read <<- TRUE; ds }
    ctx$read_population <- function() {
      kn_run2_assert_guard(); truth_read <<- TRUE
      f <- file.path(pop_root, row$generator, paste0(row$population_id, ".rds"))
      if (!file.exists(f)) fail(paste0("the population is missing: ", f), KR2$exit_input_missing, "kn_run2_input_missing")
      readRDS(f)
    }
  }
  common <- c(as.list(row[KR2$id_fields]), list(base_id = row$base_seed, rate_level = row$rate_id, n_tp = row$n_tp, row_id = row$row_id,
              method = row$method, arm = row$arm, arms_served = if (row$arm == "both") c("default", "oracle") else row$arm, variant = row$variant,
              plugin = plugin$name, record_spec = KR2$record_spec, runner_version = KR2$version))
  warns <- character(0)
  call_plugin <- function(expr) withCallingHandlers(tryCatch(expr, error = function(e) e),
                                                    warning = function(w) { warns <<- c(warns, conditionMessage(w)); invokeRestart("muffleWarning") })
  extra_outputs <- list()
  if (row$kind == "fit") {
    res <- if (is.null(train$counts)) list(status = "error", message = "data set unusable: a training day has no cells") else
      call_plugin(plugin$run(list(row = row, train = train, beta = row$beta_fit, seed = seeds, seed_key = seed_keys), ctx))
    if (inherits(res, "error")) { if (kn_run2_fatal_error(res)) stop(res); res <- list(status = "error", message = conditionMessage(res)) }
    kn_run2_check_fit_result(res, row$method, row$variant)
    status <- if (is.null(res$status)) "ok" else res$status
    prediction <- NULL; prediction_on <- "none"
    if (status == "ok" && use_nodes) {
      kn_run2_assert_guard()
      nodes <- sort(utils::read.delim(node_file, stringsAsFactors = FALSE, colClasses = "character")$karyotype)
      if (!is.function(plugin$predict)) fail("a node file exists but the plug-in has no predict()", 1L)
      pr <- call_plugin(plugin$predict(res$state, nodes))
      if (inherits(pr, "error")) { if (kn_run2_fatal_error(pr)) stop(pr); status <- "error"; res$message <- paste("predict failed:", conditionMessage(pr)) }
      else { kn_run2_check_prediction(pr, nodes); prediction <- pr; prediction_on <- "nodes" }
    }
    rec <- c(common, list(fit_id = row$row_id, beta_given = row$beta_fit, status = status, message = if (is.null(res$message)) "" else res$message,
                          convergence = if (is.null(res$convergence)) NA_integer_ else res$convergence,
                          minobs = if (is.null(res$minobs)) NA_integer_ else res$minobs, minobs_source = if (is.null(res$minobs_source)) NA_character_ else res$minobs_source,
                          map = if (status == "ok") res$map else NULL, domain = if (status == "ok") res$domain else NULL,
                          map_status = if (status != "ok") "none (fit error)" else if (is.null(res$map)) "none" else "ok",
                          no_map_reason = if (status == "ok" && is.null(res$map)) res$no_map_reason else NA_character_,
                          prediction = prediction, prediction_on = prediction_on, extra = res$extra,
                          state = if (isTRUE(plugin$keep_state)) res$state else NULL,
                          seed = seeds, seed_key = seed_keys, scored_fit = ds$scored_fit))
  } else {
    parent <- if (is.null(train$counts)) NULL else { x <- train$counts[, ncol(train$counts)]; x[x > 0] }
    fits <- list(); fit_sha <- character(0)
    for (i in seq_along(fit_ids)) { kn_run2_assert_guard(); fits[[fit_ids[i]]] <- readRDS(fit_files[i]); fit_sha[fit_ids[i]] <- inputs[[paste0("fit:", fit_ids[i])]] }
    bad_fit <- Filter(function(f) !identical(f$status, "ok"), fits)
    no_map <- Filter(function(f) identical(f$status, "ok") && is.null(f$map), fits)      # RECORD_SPEC 10 (Tao 2026-12-12, E3 F4)
    hz <- as.character(KR2$horizons)
    if (is.null(parent)) {
      res <- list(map = NULL, x0 = NULL, start_share = NA_real_, engine = NULL, replicates = NULL, q = NULL,
                  status = stats::setNames(rep("data set unusable: a training day has no cells", length(hz)), hz))
    } else if (length(bad_fit)) {
      msg <- paste0("fit failed: ", bad_fit[[1L]]$message)
      res <- list(map = NULL, x0 = NULL, start_share = NA_real_, engine = NULL, replicates = NULL, q = NULL, status = stats::setNames(rep(msg, length(hz)), hz))
    } else if (length(no_map)) {
      msg <- paste0("fit has no map: ", no_map[[1L]]$no_map_reason)
      res <- list(map = NULL, x0 = NULL, start_share = NA_real_, engine = NULL, replicates = NULL, q = NULL, status = stats::setNames(rep(msg, length(hz)), hz))
    } else {
      res <- call_plugin(plugin$run(list(row = row, train = train, beta_fit = row$beta_fit, beta_forecast = row$beta_forecast, parent = parent,
                                         horizons = KR2$horizons, replicate_seeds = seeds, replicate_seed_keys = seed_keys, fits = fits), ctx))
      if (inherits(res, "error")) {
        if (kn_run2_fatal_error(res)) stop(res)
        res <- list(map = NULL, x0 = NULL, start_share = NA_real_, engine = NULL, replicates = NULL, q = NULL,
                    status = stats::setNames(rep(paste("engine error caught and recorded:", conditionMessage(res)), length(hz)), hz))
      }
    }
    kn_run2_check_fc_result(res)
    if (!is.null(res$extra_outputs)) extra_outputs <- res$extra_outputs
    status <- if (all(res$status == "ok")) "ok" else if (any(res$status == "ok")) "partial" else "error"
    fit_info <- if (length(fits) == 1L && !is.null(fits[[1L]]$extra$l2d)) list(levels = fits[[1L]]$extra$l2d$levels, reference = fits[[1L]]$extra$l2d$reference, form = fits[[1L]]$extra$l2d$form, outside_rule = fits[[1L]]$extra$l2d$outside_rule) else NULL   # L2D-S6 change 7
    rec <- c(common, list(beta_fit = row$beta_fit, beta_forecast = row$beta_forecast,
                          fit_ids = data.frame(fit_id = fit_ids, sha256 = unname(fit_sha[fit_ids]), stringsAsFactors = FALSE),
                          map = res$map, x0 = res$x0, start_share = res$start_share, engine = res$engine, replicates = res$replicates,
                          q = res$q, status = res$status, run_status = status, message = paste(unique(res$status[res$status != "ok"]), collapse = "; "),
                          extra = res$extra, seeds = seeds, seed_keys = seed_keys, fit_info = fit_info))   # L2D-S6 change
  }
  secs <- proc.time()[["elapsed"]] - t_start
  peak <- kn_run2_peak_memory_mb()
  rec <- c(rec, list(seconds = secs, peak_memory = peak, memory_tier = kn_run2_memory_tier(), code_hash = hashes$combined,
                     runner_hash = hashes$runner, method_hash = hashes$method, library_hash = hashes$library, node = Sys.info()[["nodename"]],
                     truth_read = truth_read, patched = patched_info, warnings = utils::head(unique(warns), 20L)))   # L2D_C.F3
  # extra outputs (for example E1's target record): <data set id>__<suffix>.rds beside the result
  ex_items <- character(0)
  for (nm in names(extra_outputs)) {
    if (!grepl("^[A-Za-z0-9_.-]+$", nm)) fail(paste0("bad extra output name: ", nm), 1L)
    f <- file.path(dirname(out), paste0(row$dataset_id, "__", nm, ".rds"))
    kn_run2_atomic_rds(extra_outputs[[nm]], f)
    ex_items <- c(ex_items, paste0(basename(f), "=", kn_run2_sha256(f)))
  }
  kn_run2_atomic_rds(rec, out)
  run_status <- if (row$kind == "fit") rec$status else rec$run_status
  kn_run2_complete(out, kn_run2_info(status = run_status, message = rec$message, seconds = sprintf("%.3f", secs), peak_memory_mb = sprintf("%.1f", peak),
                                     result_sha256 = kn_run2_sha256(out), extra_outputs = paste(ex_items, collapse = ";"), truth_read = truth_read))
  cat(sprintf("%s: %s in %.1f s%s\n", row$row_id, run_status, secs, if (nzchar(rec$message)) paste0(" (", rec$message, ")") else ""))
  invisible(0L)
}

r <- tryCatch(main(), error = function(e) e)
if (inherits(r, "error")) {
  code <- if (inherits(r, c("kn_sealed_split_read", "kn_sealed_read", "kn_outside_allowed_read"))) KR2$exit_guard else
          if (grepl(KR2$resource_error, conditionMessage(r), ignore.case = TRUE)) KR2$exit_memory else
          if (!is.null(r$exit)) r$exit else 1L
  message("kn_l2d_a4c_fc_task: ", if (code == KR2$exit_guard) "GUARD REFUSAL (stop rule of PLAN 13): " else "", conditionMessage(r))   # L2D-FC change   # L2D-S6 change   # L2D_C.F3   # L2D-A4c change
  quit(status = code)
}   # L2D-A4c change (the script name in the message above)
