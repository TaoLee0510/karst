# L2D_C.F3 (begin; replaces lines 1-21 of the original; header)
# kn_l2d_cpl_fc_units.R -- the unit step of stage C of line L2d, one task per data set (step C.F3; design/D2d_COUPLING_FC_r4.md (sha256 729bae6a1673bcb300721c178d30c513ff9a2138d58ac6e8a445994955907ac2) 5, 6, 7).
# A MARKED COPY of R/kn_l2d_s6_fc_units_Ver4.R (stage 6's, sha256 7d6ab538776af669bd29332cfb026ea4706cff7bdde24dea7906ffa2f2ecfd2d, the version in code_set_s6_v6.txt). Every change is marked `L2D_C.F3`; every other line is the original's.
# What changed against stage 6: option B plans ONE arm (oracle) for every data set, so the arms of a data set are not read from the units table (stage 6's units step took both arms for every data set and wrote an empty comparison
# silently; here the plan is the option's, the arm list has one entry, and a row of the units table that names no form is a defect). Every record lies under the stage-C label folder: the data set under <label>/datasets, the
# forecasts and the reference T under <label>/forecasts, the fits under <label>/fits; no package E folder is read (the references of stage C are the ones the label holds, note 2). No stored scores (no stage-2 score exists for
# these data sets): items S and R are the checks of R/kn_l2d_cpl_fc_score.R on the stored data sets, not of this step.
#   Rscript R/kn_l2d_cpl_fc_units.R TABLE TASK               one row of tasks_l2d_cpl_fc_units.tsv (hpc/l2d_cpl_fc_array_task.sh passes SLURM_ARRAY_TASK_ID + KN_ARRAY_OFFSET)
#   Rscript R/kn_l2d_cpl_fc_units.R --code-hash              the code hash of the unit step (one line), before the split guard starts
# Environment: KN_L2D_CPL_OUT = the label folder (below <study>/results_hpc/l2d/, last part l2d_cpl_<...>; the unit record is written under <label>/fc_units_<KN_L2D_UNITS_TAG>/ only), KN_CODE_HASH, KN_MEM_TIER, KN_SUPERSEDE (refused).
# What it reads, per data set: the data set (counts, scored_forecast: what the DATA SET says about a training day without cells and a horizon whose truth is not valid, note 5.3), the target record and the true-landscape record T,
# the forecasts of the default and of the forms of the option and their fits' files (sha256 and run records; the fit records themselves are NOT opened). What it does: identity (a) to (c) per pair (the T checks of (b) included),
# item D, the unit values of every member (package E's own functions), the map facts, the numbers of 5.6 and the parts of d (checked to add up to d); it writes ONE record
# <label>/fc_units_<TAG>/<rate_id>/<dataset_id>__l2d_cpl_fc_units.rds with its run record (the runner's own begin and complete steps). It runs no engine.
# The same file holds the guarded readers that R/kn_l2d_cpl_fc_score.R uses; sourcing it runs nothing.
# Setup order of rule 1 (PLAN_Ver5 5): kn_boot_guard first, packages and sources, kn_split_guard_start() LAST; kn_run2_assert_guard() before every read. Exit codes: 0 done, 1 a defect, 5 a guard refused a read.   # L2D_C.F3
# Every stage-C scoring job compares today's sha256 of the files it sources with <label>/protocol_fc_sha256.txt at its start (note 6) and stops on a difference.
# L2D_C.F3 (end)
# L2D_C.F4_fix (begin; header of the fix round)
# kn_l2d_cpl_fc_units_Ver3.R: the fix round of step L2D_C.F4_fix on kn_l2d_cpl_fc_units.R (the first version stays). Every changed line carries `L2D_C.F4_fix`. Changed: the files are the Ver2 names; the protocol file is written from ONE fixed   # L2D_C.F4_fix2
# list held in the code (hpc/l2d_cpl_fc_protocol_list_Ver3.txt) and every job and task compares against that list, a missing name refuses (audit 5); kl2f_code_files() has a mode for the task-table script.   # L2D_C.F4_fix2
# L2D_C.F4_fix (end)

# ---- guarded readers -----------------------------------------------------------------------------------------------------------

# L2D_C.F3 (begin; replaces lines 25-31 of the original; the code files of stage C)
# The code files this step sources (relative to the study folder); the protocol check and the code hash both use this list.   # L2D_C.F3
kl2f_code_files <- function(mode = "units") {   # L2D_C.F3
  common <- c("R/kn_l2d_cpl_fc_lib_Ver3.R", "R/kn_l1e_fc_lib.R", "R/kn_run2_lib.R", "R/kn_measures.R", "R/kn_forecast_measures.R", "R/kn_e4_lib.R", "R/kn_e2_lib.R", "R/kn_l2d_cpl_prefit_Ver2.R", "R/kn_split_guard.R", "R/kn_guard.R", "R/kn_boot_guard.R")   # L2D_C.F4_fix   # L2D_C.F4_fix2
  # the list of a script is the list of the files it sources (the test compares it with the script's source() loop), so R/kn_l2d_cpl_fc_make_tasks.R, sourced by the score script for its readers, is in the score list
  switch(mode, units = c("R/kn_l2d_cpl_fc_units_Ver3.R", common), score = c("R/kn_l2d_cpl_fc_score_Ver3.R", "R/kn_l2d_cpl_fc_units_Ver3.R", "R/kn_l2d_cpl_fc_make_tasks_Ver3.R", common),   # L2D_C.F4_fix   # L2D_C.F4_fix2
         refcheck = c("R/kn_l2d_cpl_fc_refcheck_Ver3.R", "R/kn_l2d_cpl_fc_units_Ver3.R", "R/kn_l2d_cpl_fc_make_tasks_Ver3.R", "R/kn_run2_truth_lib.R", common),   # L2D_C.F4_fix   # L2D_C.F4_fix2
         make_tasks = c("R/kn_l2d_cpl_fc_make_tasks_Ver3.R", "R/kn_l2d_cpl_fc_units_Ver3.R", setdiff(common, "R/kn_l2d_cpl_prefit_Ver2.R")), stop("unknown mode ", mode))   # L2D_C.F4_fix: the task-table script sources the units file for the protocol functions   # L2D_C.F4_fix2
}   # L2D_C.F3
# L2D_C.F3 (end)
kl2f_code_hash <- function(study, mode = "units") {
  f <- file.path(study, kl2f_code_files(mode))
  if (!all(file.exists(f))) kl2f_defect(paste("code file(s) missing:", paste(f[!file.exists(f)], collapse = ", ")))
  kn_run2_sha_text(vapply(f, function(x) digest::digest(file = x, algo = "sha256"), ""))
}
# L2D_C.F3 (begin; replaces lines 37-66 of the original; the one protocol file of stage C)
# Note 6: the protocol file <label>/protocol_fc_sha256.txt lists `<sha256>  <path>` (paths relative to the study folder): the note, every code file of the step and every file they source, the landscape table, the data-set table, the
# tables of the references and of the form forecasts, the build record of the patched code, its library, the pinned engine. Today's sha256 of every file this job sources must be listed and equal, and every other file the protocol
# names must exist and equal its listed sha256 (a missing protocol file is a stop as well: nothing was agreed). Returns the number of files compared.
# L2D_C.F4_fix (begin; audit 5: the one fixed list, the writer and the check against the list)
# The fixed list of the protocol file: one path per line (relative to the study folder; `@LABEL@` is the stage-C label; a leading `?` marks a file that is listed only where it exists: the two U4 task tables of an option without
# U4 forms). The file lies in hpc/ and is itself on the list. Returns data frame path, optional.
kl2f_protocol_files <- function(study, label) {
  f <- file.path(study, KL2F$protocol_list)
  if (!file.exists(f)) kl2f_defect(sprintf("the fixed list of the protocol file is missing: %s", KL2F$protocol_list), "S-CF")
  x <- readLines(f, warn = FALSE); x <- trimws(sub("\\s*#.*$", "", x)); x <- x[nzchar(x)]
  opt <- startsWith(x, "?"); p <- gsub("@LABEL@", label, sub("^\\?", "", x), fixed = TRUE)
  if (anyDuplicated(p) || !length(p)) kl2f_defect("the fixed list of the protocol file is empty or names a path twice", "S-CF")
  data.frame(path = p, optional = opt, stringsAsFactors = FALSE)
}
# Writes <label folder>/protocol_fc_sha256.txt from the fixed list: `<sha256>  <path>` for every file of it (an optional one only where it exists); a file of the list that is missing, or an existing protocol file, is a stop.
# The step that writes it is the one mode `protocol` of R/kn_l2d_cpl_fc_make_tasks_Ver3.R. Returns the number of lines.   # L2D_C.F4_fix2
kl2f_protocol_write <- function(root, study, protocol = KL2F$protocol) {
  pf <- file.path(root, protocol)
  if (file.exists(pf)) kl2f_defect(sprintf("%s exists: a protocol file is never overwritten", pf), "S-CF")
  fl <- kl2f_protocol_files(study, basename(sub("/+$", "", root)))
  here <- file.exists(file.path(study, fl$path))
  gone <- fl$path[!here & !fl$optional]
  if (length(gone)) kl2f_defect(sprintf("%d file(s) of the fixed list do not exist (first: %s)", length(gone), gone[1L]), "S-CF")
  p <- fl$path[here]
  writeLines(sprintf("%s  %s", vapply(file.path(study, p), function(x) digest::digest(file = x, algo = "sha256"), ""), p), pf)
  length(p)
}
# L2D_C.F4_fix (end)
kl2f_protocol_check <- function(root, study, mode = "units", protocol = KL2F$protocol) {
  kn_run2_assert_guard()   # L2D_C.F3
  pf <- file.path(root, protocol)   # L2D_C.F3
  if (!file.exists(pf)) kl2f_defect(sprintf("the protocol hash file %s does not exist: a stage-C scoring job does not start without it (note 6)", protocol), "S-CF")
  listed <- kl2f_protocol_parse(readLines(pf, warn = FALSE))   # L2D_C.F3
  # L2D_C.F4_fix (begin; audit 5b: a protocol file with one line passed; now every name of the fixed list must be in it)
  fixed <- kl2f_protocol_files(study, basename(sub("/+$", "", root)))
  need <- fixed$path[!fixed$optional | file.exists(file.path(study, fixed$path))]
  lacks <- setdiff(need, listed$path)
  if (length(lacks)) kl2f_defect(sprintf("the protocol file lacks %d name(s) of the fixed list (first: %s)", length(lacks), lacks[1L]), "S-CF")
  # L2D_C.F4_fix (end)
  rel <- kl2f_code_files(mode)   # L2D_C.F3
  now <- stats::setNames(vapply(file.path(study, rel), function(x) digest::digest(file = x, algo = "sha256"), ""), rel)   # L2D_C.F3
  n <- kl2f_protocol_compare(listed, now)   # L2D_C.F3
  other <- setdiff(listed$path, rel)   # L2D_C.F3
  for (p in other) {   # L2D_C.F3
    f <- if (grepl("^/", p)) p else file.path(study, p)                # a path in the protocol file is relative to the study folder (an absolute one is allowed where the job may read it)
    if (!file.exists(f)) kl2f_defect(sprintf("a file named in %s is missing: %s", protocol, p), "S-CF")
    if (!identical(digest::digest(file = f, algo = "sha256"), listed$sha256[listed$path == p][1L])) kl2f_defect(sprintf("a hash that differs from %s: %s", protocol, p), "S-CF")
  }   # L2D_C.F3
  n + length(other)   # L2D_C.F3
}   # L2D_C.F3
# L2D_C.F3 (end)

# L2D-FC fix S-4c (begin): the unit-folder tag. The records of this step lie in <root>/fc_units_<TAG>/<rate_id>/ (the folder fc_units/ of the first run is never written, moved or read by this step),
# the protocol file is <root>/protocol_sha256_<TAG>.txt (the first run's protocol_sha256.txt is not changed). TAG: u followed by digits (u3 for this rerun).
kl2f_tag_ok <- function(tag) is.character(tag) && length(tag) == 1L && !is.na(tag) && grepl("^u[0-9]+$", tag)
kl2f_units_dir <- function(root, tag) { if (!kl2f_tag_ok(tag)) kl2f_defect("the unit-folder tag must be u followed by digits (KN_L2D_UNITS_TAG, --units-tag)"); file.path(root, paste0("fc_units_", tag)) }
kl2f_units_file_tag <- function(root, rate_id, dataset_id, tag) file.path(kl2f_units_dir(root, tag), rate_id, paste0(kl2f_units_id(dataset_id), ".rds"))
# L2D_C.F3 (begin; replaces lines 73-73 of the original; the protocol file has no tag in its name)
# L2D_C.F3 (end)
# L2D-FC fix S-4c (end)

kl2f_rv <- function(run, item) if (is.null(run)) NA_character_ else kn_run2_record_value(run, item)
# One forecast record as the scripts read it: list(rec, status, result_sha, sha_now, parent_sha, node, forecast_id, run, file). `status` is NA unless the run record is completed;
# a result without a completed run record is not a record (rec NULL). A completed record whose file differs from its run record's sha256 is a defect.
kl2f_info <- function(root, method, rate_id, fc_id) {
  kn_run2_assert_guard()
  f <- kn_run2_out_file(root, list(kind = "forecast", method = method, rate_id = rate_id, row_id = fc_id))
  info <- list(rec = NULL, status = NA_character_, result_sha = NA_character_, sha_now = NA_character_, parent_sha = NA_character_, node = NA_character_, forecast_id = fc_id, run = NULL, file = f)
  if (!file.exists(f)) return(info)
  rf <- paste0(f, ".run.tsv")
  if (file.exists(rf)) {
    run <- kn_run2_read_record(rf); info$run <- run
    info$status <- kl2f_rv(run, "status"); info$result_sha <- kl2f_rv(run, "result_sha256"); info$parent_sha <- kl2f_rv(run, "cmp:input_sha256:dataset"); info$node <- kl2f_rv(run, "node")
  }
  info$sha_now <- kn_run2_sha256(f)
  if (!is.na(info$status)) {
    if (!identical(info$sha_now, info$result_sha)) kl2f_defect(sprintf("the forecast record %s differs from its run record's sha256", basename(f)))
    info$rec <- readRDS(f)
  }
  info
}
# A fit as identity (a) needs it: the file's sha256 now and the run record's: list(id, sha_now, result_sha, status). The fit record itself is not opened.
kl2f_fit_info <- function(root, rate_id, fit_id) {
  kn_run2_assert_guard()
  f <- kn_run2_out_file(root, list(kind = "fit", method = "karst", rate_id = rate_id, row_id = fit_id))
  rf <- paste0(f, ".run.tsv")
  run <- if (file.exists(rf)) kn_run2_read_record(rf) else NULL
  list(id = fit_id, file = f, sha_now = if (file.exists(f)) kn_run2_sha256(f) else NA_character_, result_sha = kl2f_rv(run, "result_sha256"), status = kl2f_rv(run, "status"), run = run,
       completed = file.exists(f) && !is.null(run))
}
# The target record of a data set and the reason when there is none (package E: <run2>/forecasts/ref_true_landscape/<rate_id>/<dataset_id>__fc_targets.rds).
# L2D-FC fix S-4c (begin): a data set without a target record gets package E's own status text, built the way R/kn_e4_score.R lines 58-80 builds it from the true-landscape run record:
#   the target file is absent and the true-landscape run has not completed       -> input missing (exit 3, class kn_run2_input_missing), as package E;
#   the target file is absent and the run completed ok                           -> a defect (exit 1), as package E (F9);
#   the target file is absent and the run completed with another outcome         -> no_target = paste("no target record:", <the run record's message>), sha = paste0("none; reference ", sha256 of the true-landscape record).
# The file paths come from package E's helpers (ke4_target_file, ke4_true_ref_file). A present target file is read as before.
kl2f_fail <- function(msg, code = 1L, class = "kn_run2_fail")
  stop(structure(class = unique(c(class, "kn_run2_fail", "error", "condition")), list(message = msg, call = NULL, exit = code)))
kl2f_read_target <- function(run2_root, rate_id, dataset_id) {
  kn_run2_assert_guard()
  row <- list(rate_id = rate_id, dataset_id = dataset_id)
  f <- ke4_target_file(run2_root, row); ref_file <- ke4_true_ref_file(run2_root, row)
  if (file.exists(f)) return(list(target = readRDS(f), no_target = NULL, sha = kn_run2_sha256(f)))
  ref_done <- file.exists(ref_file) && file.exists(paste0(ref_file, ".run.tsv"))
  if (!ref_done) kl2f_fail(paste0("the target record is missing and the true-landscape run has not completed: ", f), KR2$exit_input_missing, "kn_run2_input_missing")
  rr <- kn_run2_read_record(paste0(ref_file, ".run.tsv"))
  if (identical(kn_run2_record_value(rr, "status"), "ok")) kl2f_fail(paste0("the true-landscape run completed ok but its target record is missing: ", f), 1L)
  list(target = NULL, no_target = paste("no target record:", kn_run2_record_value(rr, "message")), sha = paste0("none; reference ", kn_run2_sha256(ref_file)))
}
# L2D-FC fix S-4c (end)
# Package E's stored score units of a member (read, compared, never used), or NULL.
kl2f_read_stored <- function(run2_root, member, rate_id, forecast_id) {
  kn_run2_assert_guard()
  f <- kl2f_score_file(run2_root, member, rate_id, forecast_id)
  if (!file.exists(f)) return(list(units = NULL, sha = NA_character_))
  list(units = readRDS(f)$units, sha = kn_run2_sha256(f))
}

# L2D_C.F3 (begin; replaces lines 133-205 of the original; the data set and its records)
# The data set and the unit records of one data set (note 5.3): what the data set says (no cells; the horizons whose truth is valid), the target record, T, the default and the forms. `row`: a row of the units table. `root`: the label
# folder. Returns list(records, inputs) (inputs: named sha256 of every file read).
kl2f_dsi_of <- function(ds) {
  dkey <- function(d) format(d, scientific = FALSE, trim = TRUE)
  hz <- as.character(KE4$horizons)
  list(no_cells = is.null(ds$counts), counts = ds$counts, cutoff_day = ds$cutoff_day,
       scored = stats::setNames(vapply(KE4$horizons, function(h) isTRUE(unname(ds$scored_forecast[dkey(ds$cutoff_day + h)])), NA), hz))
}   # L2D_C.F3
kl2f_read_dataset <- function(row, root) {
  d <- row$dataset_id; rate <- row$rate_id   # L2D_C.F3
  id <- data.frame(dataset_id = d, base_id = as.character(row$base_seed), group = row$group, condition_id = row$condition_id, set_id = row$set_id, level = row$level, event = row$event %in% c(TRUE, "TRUE"),
                   rate_id = rate, generator = row$generator, design_id = row$design_id, stage = row$stage, beta_own = row$beta_own, stringsAsFactors = FALSE)
  forms <- paste0("F-L2d-", strsplit(as.character(row$forms), ";", fixed = TRUE)[[1L]])
  if (!length(forms) || !all(forms %in% KL2F$fit_members)) kl2f_defect(sprintf("%s: the units table names no form of the option (forms: %s)", d, row$forms))
  arm <- "oracle"
  inputs <- character(0); put <- function(k, v) if (!is.na(v)) inputs[[k]] <<- v   # L2D_C.F3
  ds_file <- file.path(root, "datasets", row$generator, paste0(d, ".rds"))
  kn_run2_assert_guard()   # L2D_C.F3
  if (!(file.exists(ds_file) && file.exists(paste0(ds_file, ".run.tsv")))) kl2f_fail(paste0("the data set is missing or has no completed run record: ", ds_file), KR2$exit_input_missing, "kn_run2_input_missing")
  ds <- readRDS(ds_file); put("dataset", kn_run2_sha256(ds_file))
  if (!identical(ds$dataset_id, d)) kl2f_fail("the data set file holds another data set", 1L)
  dsi <- kl2f_dsi_of(ds)
  tg <- kl2f_read_target(root, rate, d)
  put("target", tg$sha)   # L2D_C.F3
  recs <- list(T = kl2f_info(root, "ref_true_landscape", rate, kn_run2_fc_id(d, "ref_true_landscape", "both", "none")))
  for (m in c(KL2F$default_member, forms)) recs[[m]] <- kl2f_info(root, "karst", rate, kl2f_fc_id(d, arm, rate, m))
  fits <- list()
  for (m in c(KL2F$default_member, forms)) fits[[KL2F$fit_variant_of[[m]]]] <- kl2f_fit_info(root, rate, kl2f_fit_id(d, arm, rate, KL2F$fit_variant_of[[m]]))
  for (nm in names(recs)) put(paste0("record:", nm), recs[[nm]]$sha_now)
  for (nm in names(fits)) put(paste0("fit:", nm), fits[[nm]]$sha_now)
  list(records = list(kl2f_unit_record(id, arm, recs, fits, tg$target, tg$no_target, dsi, forms)), inputs = inputs)
}   # L2D_C.F3
# L2D_C.F3 (end)

# ---- the task (a script) --------------------------------------------------------------------------------------------------------

# L2D_C.F3 (begin; replaces lines 209-261 of the original; the unit task of stage C)
kl2f_units_main <- function() {   # L2D_C.F3
  args <- commandArgs(trailingOnly = TRUE)   # L2D_C.F3
  study <- Sys.getenv("KN_STUDY")   # L2D_C.F3
  if (identical(args, "--code-hash")) { cat(kl2f_code_hash(study, "units"), "\n", sep = ""); return(invisible(0L)) }   # L2D_C.F3
  if (length(args) != 2L) stop("usage: kn_l2d_cpl_fc_units_Ver3.R TABLE TASK | --code-hash", call. = FALSE)   # L2D_C.F4_fix   # L2D_C.F4_fix2
  table_file <- if (grepl("^/", args[[1L]])) args[[1L]] else file.path(study, args[[1L]])   # L2D_C.F3
  task_no <- as.integer(args[[2L]])   # L2D_C.F3
  if (is.na(task_no)) stop("TASK must be an integer", call. = FALSE)   # L2D_C.F3
  if (nzchar(Sys.getenv("KN_SUPERSEDE"))) stop("KN_SUPERSEDE is set: a stage-C label is never overwritten", call. = FALSE)
  kn_guard_install(sealed = file.path(study, "isolation", "SEALED.tsv"), allowed = KN_ALLOWED, strict = TRUE)   # L2D_C.F3
  tab <- kn_split_guard_start(table_file); kn_run2_assert_guard()                                  # the LAST setup step   # L2D_C.F3
  if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)   # L2D_C.F3
  root <- Sys.getenv("KN_L2D_CPL_OUT", "")
  base <- file.path(kl1f_norm(study), "results_hpc", "l2d")   # L2D_C.F3
  if (!nzchar(root) || !startsWith(kl1f_norm(root), paste0(base, "/")) || !kl2f_label_ok(basename(sub("/+$", "", root))))   # L2D_C.F3
    stop("KN_L2D_CPL_OUT must be set, lie below <study>/results_hpc/l2d/ and end in a label l2d_cpl_<...>", call. = FALSE)
  fail <- function(msg, code = 1L) stop(structure(class = c("kn_run2_fail", "error", "condition"), list(message = msg, call = NULL, exit = code)))   # L2D_C.F3
  row <- tab[tab$task == task_no, , drop = FALSE]   # L2D_C.F3
  if (nrow(row) != 1L) fail(sprintf("task %d is not exactly one development row of %s", task_no, basename(table_file)))   # L2D_C.F3
  if (row$kind != "units" || row$purpose != KL2F$purpose_units) fail(sprintf("row %s is not a stage-C units row", row$row_id))
  tag <- Sys.getenv("KN_L2D_UNITS_TAG", "")
  if (!kl2f_tag_ok(tag)) fail("KN_L2D_UNITS_TAG must be set to a unit-folder tag (u followed by digits, e.g. u1)")
  n_prot <- kl2f_protocol_check(root, study, "units")
  code_hash <- kl2f_code_hash(study, "units")   # L2D_C.F3
  want <- Sys.getenv("KN_CODE_HASH", "")   # L2D_C.F3
  if (nzchar(want) && !identical(want, code_hash)) fail(sprintf("the task's code hash %s differs from the array's %s (a file changed during the array)", code_hash, want))   # L2D_C.F3
  out <- kl2f_units_file_tag(root, row$rate_id, row$dataset_id, tag)
  if (!startsWith(kl1f_norm(dirname(out)), paste0(kl1f_norm(root), "/fc_units_", tag, "/"))) fail(paste0("the unit record lies outside KN_L2D_CPL_OUT/fc_units_", tag, ": ", out))
  kn_run2_assert_guard()   # L2D_C.F3
  res <- kl2f_read_dataset(row, root)
  row_md5 <- digest::digest(paste(unlist(row[setdiff(names(row), "task")]), collapse = "|"), algo = "md5", serialize = FALSE)   # L2D_C.F3
  cmp <- c(code_hash = code_hash, row_md5 = row_md5, stats::setNames(res$inputs, paste0("input_sha256:", names(res$inputs))))   # L2D_C.F3
  info <- rbind(kn_run2_info(row_id = row$row_id, task = task_no, table = basename(table_file), kind = row$kind, purpose = row$purpose, memory_tier = kn_run2_memory_tier(),   # L2D_C.F3
                             node = Sys.info()[["nodename"]], R = R.version.string, started = format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z"), slurm_job = Sys.getenv("SLURM_JOB_ID"), protocol_files_checked = n_prot),
                data.frame(item = paste0("cmp:", names(cmp)), value = kn_run2_clean(cmp), stringsAsFactors = FALSE))   # L2D_C.F3
  if (kn_run2_begin(out, info) == "exists") { cat(sprintf("EXISTS, not rerun (record verifies): %s\n", row$row_id)); return(invisible(0L)) }   # L2D_C.F3
  t0 <- proc.time()[["elapsed"]]   # L2D_C.F3
  rec <- list(unit_id = row$row_id, dataset_id = row$dataset_id, rate_id = row$rate_id, records = res$records, inputs = res$inputs, code_hash = code_hash, note_sha256 = KL2F$note_sha256, version = KL2F$version)   # L2D_C.F3
  kn_run2_atomic_rds(rec, out)   # L2D_C.F3
  secs <- proc.time()[["elapsed"]] - t0   # L2D_C.F3
  kn_run2_complete(out, kn_run2_info(status = "ok", message = "", seconds = sprintf("%.3f", secs), peak_memory_mb = sprintf("%.1f", kn_run2_peak_memory_mb()), result_sha256 = kn_run2_sha256(out)))   # L2D_C.F3
  cat(sprintf("%s: ok in %.1f s (%d arm record(s))\n", row$row_id, secs, length(res$records)))   # L2D_C.F3
  invisible(0L)   # L2D_C.F3
}   # L2D_C.F3
# L2D_C.F3 (end)

local({
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  if (!is.na(this) && identical(basename(this), "kn_l2d_cpl_fc_units_Ver3.R")) {   # L2D_C.F4_fix: the Ver2 name   # L2D-FC fix S-4c   # L2D-S6 change   # L2D-S6 fix1   # L2D-S6 fix3   # L2D_6.13fix   # L2D_C.F3   # L2D_C.F4_fix2
    Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
    source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) kn_guard first
    suppressPackageStartupMessages(library(digest))                                   # (2) packages and sources
    if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
    for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_measures.R", "kn_forecast_measures.R", "kn_e4_lib.R", "kn_e2_lib.R", "kn_l2d_cpl_prefit_Ver2.R", "kn_l2d_cpl_fc_lib_Ver3.R"))   # L2D_C.F4_fix: the Ver2 library   # L2D-FC fix S-4c: the loop sources the same files as Ver2   # L2D-S6 change   # L2D_C.F3   # L2D_C.F4_fix2
      source(file.path(Sys.getenv("KN_STUDY"), "R", f))
    # (3) the split guard starts inside kl2f_units_main(), as the last setup step before the first read
    st <- tryCatch(kl2f_units_main(), error = function(e) e)
    if (inherits(st, "error")) {
      code <- if (inherits(st, c("kn_sealed_split_read", "kn_sealed_read", "kn_outside_allowed_read"))) KR2$exit_guard else if (!is.null(st$exit)) st$exit else 1L
      message("kn_l2d_cpl_fc_units: ", if (code == KR2$exit_guard) "GUARD REFUSAL (stop rule of PLAN 13): " else "", conditionMessage(st))   # L2D-S6 change   # L2D_C.F3
      quit(status = code)
    }
    quit(status = st)
  }
})
