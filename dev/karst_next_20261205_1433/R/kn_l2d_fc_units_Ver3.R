# L2D-FC fix S-4c (Ver3 of R/kn_l2d_fc_units_Ver2.R, which is unchanged; log/L2D_4.13f.md): (1) kl2f_read_target gives a data set without a target record the status text package E's scorer gives (R/kn_e4_score.R lines 58-80): "no target record: <message of the true-landscape run record>", with package E's two failure cases (the true-landscape run has not completed: exit 3, input missing; it completed ok without a target: exit 1), and records the sha256 of the true-landscape record the way package E's target_sha does;
#   (2) the unit records go to <root>/fc_units_<TAG>/ (TAG from KN_L2D_UNITS_TAG, required, e.g. u3), never to <root>/fc_units/, and the protocol file is <root>/protocol_sha256_<TAG>.txt; (3) every file name in the comments, the code-file lists and the source loop points at the Ver3 files. Every other line is the Ver2 line.
# kn_l2d_fc_units_Ver3.R -- Ver2 of R/kn_l2d_fc_units.R after the audit log/L2D_4.5.md (fixes marked `L2D-FC fix1`: finding 1 the default member of 4.10 comes from the units table; finding 6 the protocol list of the score job holds every sourced file). The unit step of stage 4 of line L2d, one task per data set (step 4.4, code B; design/D2d_STAGE4_r2.md 8.2, 9.4, 9.5).
#   Rscript R/kn_l2d_fc_units_Ver3.R TABLE TASK               one row of tasks_l2d_s4_fc_units.tsv (hpc/l2d_fc_array_task_Ver3.sh passes SLURM_ARRAY_TASK_ID + KN_ARRAY_OFFSET)
#   Rscript R/kn_l2d_fc_units_Ver3.R --code-hash              the code hash of the unit step (one line), before the split guard starts
# Environment: KN_L2D_S4_OUT = <root> (below <study>/results_hpc/l2d/, last part l2d_s4_<...>; the unit record is written under <root>/fc_units_<KN_L2D_UNITS_TAG>/ only; L2D-FC fix S-4c),
#   KN_RUN2_OUT = package E's run2 folder (read only: K0, N, T, the target record, the stored scores and the stored default fit), KN_CODE_HASH, KN_MEM_TIER, KN_SUPERSEDE (refused).
# What it reads, per data set and arm (oracle and default at lit1 to lit3, both at r1): K0 (d__fc__karst__<arm>__none), N, T and the target record under package E's folder; F-L2d-U2 and, when it exists,
# F-L2d-U0 under <root>/forecasts/karst/<rate_id>/; the stored default fit and the U2 fit (their files' sha256 and run records; the fit records themselves are NOT opened here); package E's stored score
# records of K0, N and T (read, compared, never used). What it does: identity (a) to (c), item D, item S, the unit values of every member (package E's own functions), the map facts; it writes ONE record
# <root>/fc_units_<TAG>/<rate_id>/<dataset_id>__l2d_s4_fc_units.rds (L2D-FC fix S-4c) with its run record (the runner's own begin and complete steps). It runs no engine.
# The same file holds the guarded readers that R/kn_l2d_fc_score_Ver3.R uses; sourcing it runs nothing.
# Setup order of rule 1 (PLAN_Ver5 5): kn_boot_guard first, packages and sources, kn_split_guard_start() LAST; kn_run2_assert_guard() before every read. Exit codes: 0 done, 1 a defect, 5 a guard refused a read.
# Every stage-4 scoring job compares today's sha256 of the files it sources with <root>/protocol_sha256.txt at its start (N 12) and stops on a difference.

# ---- guarded readers -----------------------------------------------------------------------------------------------------------

# The code files this step sources (relative to the study folder); the protocol check and the code hash both use this list.
kl2f_code_files <- function(mode = "units") {
  common <- c("R/kn_l2d_fc_lib_Ver2.R", "R/kn_l1e_fc_lib.R", "R/kn_run2_lib.R", "R/kn_measures.R", "R/kn_forecast_measures.R", "R/kn_e4_lib.R", "R/kn_e2_lib.R", "R/kn_split_guard.R", "R/kn_guard.R", "R/kn_boot_guard.R")
  # L2D-FC fix1 (finding 6): the list of a script is the list of the files it sources (the test compares it with the script's source() loop), so R/kn_l2d_fc_make_tasks_Ver2.R, sourced by the score script for its readers, is in the score list
  # L2D-FC fix S-4c: the file names of the two lists are the Ver3 files
  switch(mode, units = c("R/kn_l2d_fc_units_Ver3.R", common), score = c("R/kn_l2d_fc_score_Ver3.R", "R/kn_l2d_fc_units_Ver3.R", "R/kn_l2d_fc_make_tasks_Ver2.R", common), stop("unknown mode ", mode))
}
kl2f_code_hash <- function(study, mode = "units") {
  f <- file.path(study, kl2f_code_files(mode))
  if (!all(file.exists(f))) kl2f_defect(paste("code file(s) missing:", paste(f[!file.exists(f)], collapse = ", ")))
  kn_run2_sha_text(vapply(f, function(x) digest::digest(file = x, algo = "sha256"), ""))
}
# N 12: the file's sha256 today against <root>/protocol_sha256.txt (`<sha256>  <path>` lines). A missing protocol file is a stop as well (nothing was agreed).
kl2f_protocol_check <- function(root, study, mode = "units", protocol = "protocol_sha256.txt") {
  kn_run2_assert_guard()
  pf <- file.path(root, protocol)
  if (!file.exists(pf)) kl2f_defect(sprintf("the protocol hash file %s does not exist: a stage-4 scoring job does not start without it (N 12)", protocol))
  listed <- kl2f_protocol_parse(readLines(pf, warn = FALSE))
  rel <- kl2f_code_files(mode)
  now <- stats::setNames(vapply(file.path(study, rel), function(x) digest::digest(file = x, algo = "sha256"), ""), rel)
  # the protocol file lists the files by path; the ones this job sources must each be listed and equal
  kl2f_protocol_compare(listed, now)
}

# L2D-FC fix S-4c (begin): the unit-folder tag. The records of this step lie in <root>/fc_units_<TAG>/<rate_id>/ (the folder fc_units/ of the first run is never written, moved or read by this step),
# the protocol file is <root>/protocol_sha256_<TAG>.txt (the first run's protocol_sha256.txt is not changed). TAG: u followed by digits (u3 for this rerun).
kl2f_tag_ok <- function(tag) is.character(tag) && length(tag) == 1L && !is.na(tag) && grepl("^u[0-9]+$", tag)
kl2f_units_dir <- function(root, tag) { if (!kl2f_tag_ok(tag)) kl2f_defect("the unit-folder tag must be u followed by digits (KN_L2D_UNITS_TAG, --units-tag)"); file.path(root, paste0("fc_units_", tag)) }
kl2f_units_file_tag <- function(root, rate_id, dataset_id, tag) file.path(kl2f_units_dir(root, tag), rate_id, paste0(kl2f_units_id(dataset_id), ".rds"))
kl2f_protocol_name <- function(tag) { if (!kl2f_tag_ok(tag)) kl2f_defect("the unit-folder tag must be u followed by digits"); paste0("protocol_sha256_", tag, ".txt") }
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

# The unit records of one data set (one per arm) from the files. `row`: a row of the units table. Returns list(records, inputs) (inputs: named sha256 of every file read).
kl2f_read_dataset <- function(row, root, run2_root) {
  d <- row$dataset_id; rate <- row$rate_id
  id <- data.frame(dataset_id = d, base_id = as.character(row$base_seed), group = row$group, condition_id = row$condition_id, rate_id = rate, generator = row$generator,
                   design_id = row$design_id, beta_own = row$beta_own, in_pilot = row$in_pilot, stringsAsFactors = FALSE)
  tg <- kl2f_read_target(run2_root, rate, d)
  inputs <- character(0); put <- function(k, v) if (!is.na(v)) inputs[[k]] <<- v
  put("target", tg$sha)
  recs <- list()
  for (a in kl2f_arms_of(rate)) {
    k0 <- kl2f_info(run2_root, "karst", rate, kl2f_e_fc_id(d, a, rate, "K0"))
    nn <- kl2f_info(run2_root, "ref_neutral", rate, kl2f_e_fc_id(d, a, rate, "N"))
    tt <- kl2f_info(run2_root, "ref_true_landscape", rate, kl2f_e_fc_id(d, a, rate, "T"))
    f0 <- kl2f_info(root, "karst", rate, kl2f_fc_id(d, a, rate, "F-L2d-U0"))
    f2 <- kl2f_info(root, "karst", rate, kl2f_fc_id(d, a, rate, "F-L2d-U2"))
    fits <- list(default = kl2f_fit_info(run2_root, rate, kl2f_fit_id(d, a, rate, "default")), u2 = kl2f_fit_info(root, rate, kl2f_fit_id(d, a, rate, "L2d-U2")))
    stored <- list();
    for (m in c("K0", "N", "T")) { info <- list(K0 = k0, N = nn, T = tt)[[m]]; if (kl1f_done(info)) { s <- kl2f_read_stored(run2_root, m, rate, info$forecast_id); stored[m] <- list(s$units); put(paste0("score:", m, ":", a), s$sha) } }
    for (nm in c("K0", "F-L2d-U0", "F-L2d-U2", "N", "T")) { info <- list(K0 = k0, `F-L2d-U0` = f0, `F-L2d-U2` = f2, N = nn, T = tt)[[nm]]; put(paste0("record:", nm, ":", a), info$sha_now) }
    for (nm in c("default", "u2")) put(paste0("fit:", nm, ":", a), fits[[nm]]$sha_now)
    # L2D-FC fix1 (begin; finding 1): the default member of this arm is the one the units table carries (fixed at step 4.10)
    dm <- as.character(row[[paste0("dm_", a)]])
    if (length(dm) != 1L || is.na(dm) || !(dm %in% KL2F$default_members)) kl2f_defect(sprintf("%s: the units table names no default member (K0 or F-L2d-U0) for arm %s", d, a))
    recs[[a]] <- kl2f_unit_record(id, a, list(K0 = k0, `F-L2d-U0` = f0, `F-L2d-U2` = f2, N = nn, T = tt), fits, tg$target, tg$no_target, stored, planned_default = dm)
    # L2D-FC fix1 (end)
  }
  list(records = unname(recs), inputs = inputs)
}

# ---- the task (a script) --------------------------------------------------------------------------------------------------------

kl2f_units_main <- function() {
  args <- commandArgs(trailingOnly = TRUE)
  study <- Sys.getenv("KN_STUDY")
  if (identical(args, "--code-hash")) { cat(kl2f_code_hash(study, "units"), "\n", sep = ""); return(invisible(0L)) }
  if (length(args) != 2L) stop("usage: kn_l2d_fc_units_Ver3.R TABLE TASK | --code-hash", call. = FALSE)   # L2D-FC fix S-4c
  table_file <- if (grepl("^/", args[[1L]])) args[[1L]] else file.path(study, args[[1L]])
  task_no <- as.integer(args[[2L]])
  if (is.na(task_no)) stop("TASK must be an integer", call. = FALSE)
  if (nzchar(Sys.getenv("KN_SUPERSEDE"))) stop("KN_SUPERSEDE is set: a stage-4 label is never overwritten", call. = FALSE)
  kn_guard_install(sealed = file.path(study, "isolation", "SEALED.tsv"), allowed = KN_ALLOWED, strict = TRUE)
  tab <- kn_split_guard_start(table_file); kn_run2_assert_guard()                                  # the LAST setup step
  if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)
  run2_root <- Sys.getenv("KN_RUN2_OUT", file.path(KN_OUT, "run2"))
  root <- Sys.getenv("KN_L2D_S4_OUT", "")
  base <- file.path(kl1f_norm(study), "results_hpc", "l2d")
  if (!nzchar(root) || !startsWith(kl1f_norm(root), paste0(base, "/")) || !kl2f_label_ok(basename(sub("/+$", "", root))))
    stop("KN_L2D_S4_OUT must be set, lie below <study>/results_hpc/l2d/ and end in a label l2d_s4_<...>", call. = FALSE)
  if (startsWith(kl1f_norm(root), paste0(kl1f_norm(run2_root), "/"))) stop("KN_L2D_S4_OUT must not lie below KN_RUN2_OUT", call. = FALSE)
  fail <- function(msg, code = 1L) stop(structure(class = c("kn_run2_fail", "error", "condition"), list(message = msg, call = NULL, exit = code)))
  row <- tab[tab$task == task_no, , drop = FALSE]
  if (nrow(row) != 1L) fail(sprintf("task %d is not exactly one development row of %s", task_no, basename(table_file)))
  if (row$kind != "units" || row$purpose != KL2F$purpose_units) fail(sprintf("row %s is not a stage-4 units row", row$row_id))
  tag <- Sys.getenv("KN_L2D_UNITS_TAG", "")   # L2D-FC fix S-4c: the unit-folder tag is required
  if (!kl2f_tag_ok(tag)) fail("KN_L2D_UNITS_TAG must be set to a unit-folder tag (u followed by digits, e.g. u3)")   # L2D-FC fix S-4c
  n_prot <- kl2f_protocol_check(root, study, "units", protocol = kl2f_protocol_name(tag))   # L2D-FC fix S-4c: the protocol file of this tag
  code_hash <- kl2f_code_hash(study, "units")
  want <- Sys.getenv("KN_CODE_HASH", "")
  if (nzchar(want) && !identical(want, code_hash)) fail(sprintf("the task's code hash %s differs from the array's %s (a file changed during the array)", code_hash, want))
  out <- kl2f_units_file_tag(root, row$rate_id, row$dataset_id, tag)   # L2D-FC fix S-4c: <root>/fc_units_<tag>/
  if (!startsWith(kl1f_norm(dirname(out)), paste0(kl1f_norm(root), "/fc_units_", tag, "/"))) fail(paste0("the unit record lies outside KN_L2D_S4_OUT/fc_units_", tag, ": ", out))   # L2D-FC fix S-4c
  kn_run2_assert_guard()
  res <- kl2f_read_dataset(row, root, run2_root)
  row_md5 <- digest::digest(paste(unlist(row[setdiff(names(row), "task")]), collapse = "|"), algo = "md5", serialize = FALSE)
  cmp <- c(code_hash = code_hash, row_md5 = row_md5, stats::setNames(res$inputs, paste0("input_sha256:", names(res$inputs))))
  info <- rbind(kn_run2_info(row_id = row$row_id, task = task_no, table = basename(table_file), kind = row$kind, purpose = row$purpose, memory_tier = kn_run2_memory_tier(),
                             node = Sys.info()[["nodename"]], R = R.version.string, started = format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z"), slurm_job = Sys.getenv("SLURM_JOB_ID"),
                             protocol_files_checked = n_prot),
                data.frame(item = paste0("cmp:", names(cmp)), value = kn_run2_clean(cmp), stringsAsFactors = FALSE))
  if (kn_run2_begin(out, info) == "exists") { cat(sprintf("EXISTS, not rerun (record verifies): %s\n", row$row_id)); return(invisible(0L)) }
  t0 <- proc.time()[["elapsed"]]
  rec <- list(unit_id = row$row_id, dataset_id = row$dataset_id, rate_id = row$rate_id, records = res$records, inputs = res$inputs, code_hash = code_hash, note_sha256 = KL2F$note_sha256, version = KL2F$version)
  kn_run2_atomic_rds(rec, out)
  secs <- proc.time()[["elapsed"]] - t0
  kn_run2_complete(out, kn_run2_info(status = "ok", message = "", seconds = sprintf("%.3f", secs), peak_memory_mb = sprintf("%.1f", kn_run2_peak_memory_mb()), result_sha256 = kn_run2_sha256(out)))
  cat(sprintf("%s: ok in %.1f s (%d arm record(s))\n", row$row_id, secs, length(res$records)))
  invisible(0L)
}

local({
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  if (!is.na(this) && identical(basename(this), "kn_l2d_fc_units_Ver3.R")) {   # L2D-FC fix S-4c
    Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
    source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) kn_guard first
    suppressPackageStartupMessages(library(digest))                                   # (2) packages and sources
    if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
    for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_measures.R", "kn_forecast_measures.R", "kn_e4_lib.R", "kn_e2_lib.R", "kn_l2d_fc_lib_Ver2.R"))   # L2D-FC fix S-4c: the loop sources the same files as Ver2
      source(file.path(Sys.getenv("KN_STUDY"), "R", f))
    # (3) the split guard starts inside kl2f_units_main(), as the last setup step before the first read
    st <- tryCatch(kl2f_units_main(), error = function(e) e)
    if (inherits(st, "error")) {
      code <- if (inherits(st, c("kn_sealed_split_read", "kn_sealed_read", "kn_outside_allowed_read"))) KR2$exit_guard else if (!is.null(st$exit)) st$exit else 1L
      message("kn_l2d_fc_units: ", if (code == KR2$exit_guard) "GUARD REFUSAL (stop rule of PLAN 13): " else "", conditionMessage(st))
      quit(status = code)
    }
    quit(status = st)
  }
})
