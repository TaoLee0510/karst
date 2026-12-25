# kn_trj_units.R -- the unit step of line TRJ: one task per population (PLAN_TRJ step 2.4; design/DT_TRJ.md revision 1, 3.2, 4.3, 6, 7, 9.2, 11.2).
#   Rscript R/kn_trj_units.R TABLE TASK     TABLE = tasks_trj_units.tsv (R/kn_trj_make_tasks.R); TASK = its `task` number
#   Rscript R/kn_trj_units.R --code-hash    prints the code hash of this step (hpc/trj_prep.sh; reads no data)
# For the population of the task it reads (all read-only; every file by id, its run record and sha256 checked):
#   the truth step's record, package E's truth object of dsA and the TRJ truth objects of cases B and C (extra outputs of the truth step's record, sha256 checked), the target records
#   (TRJ: <dsA>__trj_targets, <dsB>__trj_targets, extra outputs of the true-landscape runs; package E: <ds>__fc_targets, an extra output of package E's true-landscape run), every TRJ forecast record of the three cases and their arms, package E's forecast records of dsA and dsB (item I1), package E's default fits of dsA and
#   dsB and the TRJ fits of cases B and C (analysis 2 and identity (e)).
# It writes ONE record  <KN_TRJ_OUT>/units/<rate_id>/<population_id>__trj_units.rds  (+ .run.tsv, the run protocol of R/kn_run2_lib.R 6): the unit rows of analysis 1 (population x
# case x arm x trajectory day x member), the fit rows of analysis 2, the identity rows (R2, R5 from the truth step, R2 d, the forecast pairs, I1, identity (e)).
# A defect stops the task (exit 1): a forecast record that fails the scorer's checks (including an engine error at a trajectory day, O16), an identity part that fails, a target record
# that is inconsistent, a stored file whose sha256 is not its run record's. An input that is missing is exit 3. A missing forecast or fit RECORD is an outcome (`missing`), not a defect.
# Environment: KN_RUN2_OUT (package E's folder; read only), KN_TRJ_OUT (= <KN_RUN2_OUT>/trj/<label>), KN_CODE_HASH, KN_MEM_TIER; KN_TRJ_TEST=1 (tests only) lets a forecast record made with the
# engine's test population size (engine$test_override TRUE) pass: outside a test such a record is a defect (audit 2.6, finding 16). Setup order of rule 1: kn_boot_guard.R first,
# packages and sources, kn_split_guard_start() LAST; the guard is checked before every read (rule 2). No file is read in another process; no symlink; no setwd().
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) kn_guard_install(strict = TRUE)
suppressPackageStartupMessages({ library(digest); library(transport) })            # (2) packages and sources
if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
source(file.path(KN_STUDY, "R", "kn_split_guard.R"))
source(file.path(KN_STUDY, "R", "kn_run2_lib.R"))
source(file.path(KN_STUDY, "R", "kn_measures.R"))
source(file.path(KN_STUDY, "R", "kn_forecast_measures.R"))
source(file.path(KN_STUDY, "R", "kn_e2_lib.R"))
source(file.path(KN_STUDY, "R", "kn_trj_lib.R"))
source(file.path(KN_STUDY, "R", "kn_trj_score_lib.R"))
unit_files <- file.path(KN_STUDY, "R", c("kn_trj_units.R", "kn_trj_score_lib.R", "kn_trj_lib.R", "kn_forecast_measures.R", "kn_measures.R", "kn_e2_lib.R", "kn_run2_lib.R",
                                         "kn_split_guard.R", "kn_guard.R", "kn_boot_guard.R"))
code_hash <- kn_run2_sha_text(vapply(unit_files, function(f) digest::digest(file = f, algo = "sha256"), ""))
args <- commandArgs(trailingOnly = TRUE)
if (length(args) == 1L && args[[1L]] == "--code-hash") { cat(code_hash, "\n", sep = ""); quit(status = 0L) }
if (length(args) != 2L) stop("usage: kn_trj_units.R TABLE TASK | --code-hash", call. = FALSE)
table_file <- if (grepl("^/", args[[1L]])) args[[1L]] else file.path(KN_STUDY, args[[1L]])
task_no <- as.integer(args[[2L]])
if (is.na(task_no)) stop("TASK must be an integer", call. = FALSE)
tab <- kn_split_guard_start(table_file); kn_run2_assert_guard()                                             # (3) LAST setup step
if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)   # rule 2
run2_root <- Sys.getenv("KN_RUN2_OUT", file.path(KN_OUT, "run2"))
trj_root <- Sys.getenv("KN_TRJ_OUT", "")
trj_base <- file.path(ktrj_norm(run2_root), "trj")
if (!nzchar(trj_root) || !identical(ktrj_norm(dirname(trj_root)), trj_base) || !ktrj_label_ok(basename(trj_root)))
  stop("KN_TRJ_OUT must be set and be exactly <KN_RUN2_OUT>/trj/<label> (a label of letters, digits, _ . -)", call. = FALSE)
trj_root <- file.path(trj_base, basename(trj_root)); run2_root <- ktrj_norm(run2_root)
if (Sys.getenv("KN_SUPERSEDE") == "1") stop("KN_SUPERSEDE=1 is refused: a TRJ label is never overwritten", call. = FALSE)
fail <- function(msg, code, class = "kn_run2_fail") stop(structure(class = unique(c(class, "kn_run2_fail", "error", "condition")), list(message = msg, call = NULL, exit = code)))
missing_input <- function(msg) fail(msg, KR2$exit_input_missing, "kn_run2_input_missing")

# A completed record: its object, run status and sha256 (the file's sha256 must be the run record's `result_sha256`: else a defect). NULL when the file or its run record is absent.
read_done <- function(file, keep = TRUE) {
  kn_run2_assert_guard()
  rf <- paste0(file, ".run.tsv")
  if (!(file.exists(file) && file.exists(rf))) return(NULL)
  info <- kn_run2_read_record(rf)
  sha <- kn_run2_sha256(file)
  want <- kn_run2_record_value(info, "result_sha256")
  if (!identical(sha, want)) fail(sprintf("the file's sha256 is not its run record's result_sha256: %s", basename(file)), 1L)
  list(rec = if (keep) readRDS(file) else NULL, status = kn_run2_record_value(info, "status"), sha = sha, extra = kn_run2_record_value(info, "extra_outputs"))
}
# A file named in the `extra_outputs` of a completed run record (a target record of a true-landscape run, the truth objects of the truth step): its sha256 must be the one the run
# record names. NULL when the file is absent. strict = TRUE (audit 2.6, findings 1 and 2): a file the record names that is absent is a defect, and so is a file whose name the record
# does not list; the caller decides what an unnamed, absent file means.
read_extra <- function(writer, name, strict = FALSE) {
  f <- file.path(dirname(writer$file), name)
  kn_run2_assert_guard()
  named <- if (is.na(writer$extra) || !nzchar(writer$extra)) character(0) else strsplit(writer$extra, ";", fixed = TRUE)[[1L]]
  if (!file.exists(f)) {
    if (strict && any(startsWith(named, paste0(name, "=")))) fail(sprintf("%s: the writing run's record names it in extra_outputs, but the file is missing", name), 1L)
    return(NULL)
  }
  sha <- kn_run2_sha256(f)
  if (!(paste0(name, "=", sha) %in% named)) fail(sprintf("%s: its sha256 is not the one the writing run names in extra_outputs", name), 1L)
  list(rec = readRDS(f), sha = sha)
}

main <- function() {
  row <- tab[tab$task == task_no, , drop = FALSE]
  if (nrow(row) != 1L || row$kind != "units" || row$purpose != KTRJ$purpose || !identical(row$row_id, ktrj_units_id(row$population_id)))
    fail(sprintf("task %d is not exactly one TRJ unit row of %s", task_no, basename(table_file)), 1L)
  rate <- row$rate_id; pid <- row$population_id
  out <- ktrj_units_file(trj_root, rate, pid)
  if (!startsWith(ktrj_norm(out), paste0(trj_root, "/units/"))) fail(paste0("the unit record lies outside KN_TRJ_OUT/units: ", out), 1L)
  inputs <- character(0); fit_sha <- character(0)
  note_input <- function(key, sha) inputs[[paste0("input_sha256:", key)]] <<- sha
  # ---- the truth step, the truth objects, the target records -------------------------------------------------------------
  ts_file <- file.path(trj_root, "truths", "trj", rate, paste0(ktrj_truth_row_id(row$ds_s4), ".rds"))
  ts <- read_done(ts_file); if (is.null(ts)) missing_input(paste0("the truth step's record is missing or not completed: ", ts_file))
  note_input("truth_step", ts$sha)
  if (identical(ts$status, "defect")) fail("the truth step's record says defect (an identity check failed; stop S-T2)", 1L)
  tre <- read_done(kn_run2_out_file(run2_root, list(kind = "truth", method = "truth", rate_id = rate, row_id = paste0(row$ds_t2, "__truth"))))
  truths <- list(A = if (is.null(tre)) NULL else tre$rec$truth)
  if (!is.null(tre)) note_input("truth_A", tre$sha)
  ts$file <- ts_file
  for (case in c("B", "C")) {                                                      # extra outputs of the truth step's record (it gives them no run record of their own)
    x <- read_extra(ts, basename(ktrj_truth_file(trj_root, rate, row$ds_s4, case)), strict = TRUE)
    if (is.null(x) && identical(ts$status, "ok")) fail(sprintf("the truth step says ok but the truth object of case %s cannot be read from its extra outputs", case), 1L)
    if (!is.null(x) && !(identical(x$rec$dataset_id, row$ds_s4) && identical(x$rec$trj_case, case) && is.list(x$rec$truth))) fail(sprintf("the truth object of case %s does not match its data set or case", case), 1L)
    truths[case] <- list(if (is.null(x)) NULL else x$rec$truth)
    if (!is.null(x)) note_input(paste0("truth_", case), x$sha)
  }
  targets <- list(A = NULL, BC = NULL); no_target <- list(); e_targets <- list(A = NULL, B = NULL)
  for (nm in c("A", "BC")) {
    ds <- if (nm == "A") row$ds_t2 else row$ds_s4
    wr <- read_done(kn_run2_out_file(trj_root, list(kind = "forecast", method = "ref_true_landscape", rate_id = rate,
                                                    row_id = ktrj_fc_id(ds, "ref_true_landscape", "both", if (nm == "A") "TRJ-A" else "TRJ-BC"))), keep = FALSE)
    if (is.null(wr)) missing_input(sprintf("the true-landscape run of case %s has no completed record", nm))
    wr$file <- kn_run2_out_file(trj_root, list(kind = "forecast", method = "ref_true_landscape", rate_id = rate, row_id = ktrj_fc_id(ds, "ref_true_landscape", "both", if (nm == "A") "TRJ-A" else "TRJ-BC")))
    tg <- read_extra(wr, paste0(ktrj_targets_id(ds), ".rds"))
    if (is.null(tg)) {
      if (wr$status %in% c("ok", "partial")) fail(sprintf("S-T2: the true-landscape run of case %s completed %s but its target record is missing", nm, wr$status), 1L)
      no_target[[nm]] <- paste("no target record:", wr$status)
    } else { if (!identical(tg$rec$dataset_id, ds)) fail("the target record holds another data set", 1L); targets[[nm]] <- tg$rec; note_input(paste0("target_", nm), tg$sha) }
  }
  for (nm in c("A", "B")) {                                                       # package E's target records (R2 d): extra outputs of its true-landscape run (as R/kn_e4_score.R reads them)
    ds <- if (nm == "A") row$ds_t2 else row$ds_s4
    ref <- kn_run2_out_file(run2_root, list(kind = "forecast", method = "ref_true_landscape", rate_id = rate, row_id = ktrj_fc_id(ds, "ref_true_landscape", "both", "none")))
    tf <- file.path(dirname(ref), paste0(ds, "__fc_targets.rds"))
    wr <- read_done(ref, keep = FALSE)
    if (is.null(wr)) {                                                            # no completed true-landscape run of package E: no entry (RS 12), unless the file is there without its run
      if (file.exists(tf)) missing_input(sprintf("package E's target record exists but its true-landscape run has no completed record: %s", basename(tf)))
      next
    }
    wr$file <- ref
    x <- read_extra(wr, basename(tf), strict = TRUE)
    e_targets[nm] <- list(if (is.null(x)) NULL else x$rec); if (!is.null(x)) note_input(paste0("e_target_", nm), x$sha)
  }
  # ---- forecast records ------------------------------------------------------------------------------------------------------
  fc <- list(); e_fc <- list()
  for (arm in ktrj_pop_arms(rate)) for (case in c("A", "B", "C")) {
    mem <- ktrj_members_of_case(case); mem <- mem[!is.na(mem$method), , drop = FALSE]
    for (j in seq_len(nrow(mem))) {
      id <- ktrj_member_fc_id(row, case, arm, mem$method[j], mem$fc_variant[j])
      if (!is.null(fc[[id]])) next
      x <- read_done(kn_run2_out_file(trj_root, list(kind = "forecast", method = mem$method[j], rate_id = rate, row_id = id)))
      if (!is.null(x)) { fc[[id]] <- x$rec; note_input(paste0("fc:", id), x$sha) }
    }
  }
  for (arm in ktrj_pop_arms(rate)) for (case in c("A", "B")) for (m in c(KR2$fit_methods, "ref_neutral")) {                  # item I1: package E's forecasts at h = 26
    ds <- ktrj_base_ds(row, case); id <- ktrj_fc_id(ds, m, ktrj_armkey(arm, rate, m), "none")
    if (!is.null(e_fc[[id]])) next
    x <- read_done(kn_run2_out_file(run2_root, list(kind = "forecast", method = m, rate_id = rate, row_id = id)))
    if (!is.null(x)) { e_fc[[id]] <- x$rec; note_input(paste0("e_fc:", id), x$sha) }
  }
  # ---- fit records -----------------------------------------------------------------------------------------------------------
  fits <- list(); e_fits <- list()
  for (arm in ktrj_pop_arms(rate)) for (case in c("A", "B", "C")) for (m in KTRJS$fit_members[[case]]) {
    method <- KTRJS$method_of_member[[m]]; ak <- ktrj_armkey(arm, rate, method)
    id <- ktrj_fit_id(ktrj_base_ds(row, case), method, ak, ktrj_fit_variant_of(case, m))
    if (!is.null(fits[[id]])) next
    root <- if (identical(case, "A")) run2_root else trj_root
    x <- read_done(kn_run2_out_file(root, list(kind = "fit", method = method, rate_id = rate, row_id = id)))
    if (!is.null(x)) { fits[[id]] <- x$rec; fit_sha[[id]] <- x$sha; note_input(paste0("fit:", id), x$sha) }
    if (identical(case, "B") && m %in% c("K", "A-dev", "A-main")) {            # package E's stored default fit of dsB: identity (e) and the reused fit of TRJ-B
      sid <- ktrj_fit_id(row$ds_s4, method, ak, "default")
      s <- read_done(kn_run2_out_file(run2_root, list(kind = "fit", method = method, rate_id = rate, row_id = sid)))
      if (!is.null(s)) { e_fits[[sid]] <- s$rec; fit_sha[[sid]] <- s$sha; note_input(paste0("fit:", sid), s$sha) }
    }
  }
  inp <- list(allow_test_override = identical(Sys.getenv("KN_TRJ_TEST"), "1"), truth_step = ts$rec, targets = targets, no_target = no_target, e_targets = e_targets, fc = fc, e_fc = e_fc, fit_sha = fit_sha, fits = fits, e_fits = e_fits, truths = truths)
  row_md5 <- digest::digest(paste(unlist(row[setdiff(names(row), "task")]), collapse = "|"), algo = "md5", serialize = FALSE)
  cmp <- c(code_hash = code_hash, row_md5 = row_md5, note_sha256 = KTRJ$note_sha256, inputs)
  info <- rbind(kn_run2_info(row_id = row$row_id, task = task_no, table = basename(table_file), kind = "units", purpose = KTRJ$purpose, trj_label = basename(trj_root), trj_note_sha256 = KTRJ$note_sha256,
                             memory_tier = kn_run2_memory_tier(), node = Sys.info()[["nodename"]], R = R.version.string, started = format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z"),
                             slurm_job = Sys.getenv("SLURM_JOB_ID"), slurm_array_job = Sys.getenv("SLURM_ARRAY_JOB_ID"), slurm_array_task = Sys.getenv("SLURM_ARRAY_TASK_ID"), sif_sha256 = Sys.getenv("KN_SIF_SHA256")),
                data.frame(item = paste0("cmp:", names(cmp)), value = kn_run2_clean(cmp), stringsAsFactors = FALSE))
  if (!startsWith(ktrj_norm(out), paste0(trj_root, "/"))) fail(paste0("a write outside KN_TRJ_OUT is refused: ", out), 1L)
  if (kn_run2_begin(out, info) == "exists") { cat(sprintf("EXISTS, not rerun (record verifies): %s\n", pid)); return(invisible(0L)) }
  t0 <- proc.time()[["elapsed"]]
  res <- tryCatch(ktrj_unit_population(row, inp), ktrj_defect = function(e) e)
  if (inherits(res, "ktrj_defect")) fail(conditionMessage(res), 1L)               # a defect of the code or the inputs: exit 1, no record (the begin step leaves the .started file)
  res$code_hash <- code_hash; res$inputs <- inputs; res$row <- row
  secs <- proc.time()[["elapsed"]] - t0
  kn_run2_atomic_rds(res, out)
  kn_run2_complete(out, kn_run2_info(status = "ok", message = "", seconds = sprintf("%.3f", secs), peak_memory_mb = sprintf("%.1f", kn_run2_peak_memory_mb()), result_sha256 = kn_run2_sha256(out),
                                     extra_outputs = "", n_unit_rows = nrow(res$units), n_fit_rows = nrow(res$fits), n_identity_rows = nrow(res$identity)))
  cat(sprintf("%s: ok in %.1f s (%d unit rows, %d fit rows, %d identity rows)\n", pid, secs, nrow(res$units), nrow(res$fits), nrow(res$identity)))
  invisible(0L)
}

r <- tryCatch(main(), error = function(e) e)
if (inherits(r, "error")) {
  code <- if (inherits(r, c("kn_sealed_split_read", "kn_sealed_read", "kn_outside_allowed_read"))) KR2$exit_guard else
          if (grepl(KR2$resource_error, conditionMessage(r), ignore.case = TRUE)) KR2$exit_memory else
          if (!is.null(r$exit)) r$exit else 1L
  message("kn_trj_units: ", if (code == KR2$exit_guard) "GUARD REFUSAL (stop rule of PLAN 13): " else "", conditionMessage(r))
  quit(status = code)
}
quit(status = as.integer(r))
