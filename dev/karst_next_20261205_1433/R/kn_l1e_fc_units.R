# kn_l1e_fc_units.R -- the unit step of stage F: one task per data set (step F.3; design/D1e_FORECAST.md 3, 5, 6).
#   Rscript R/kn_l1e_fc_units.R TABLE TASK        TABLE = tasks_l1e_fc_units.tsv (R/kn_l1e_fc_make_tasks.R); TASK = its `task` number
#   Rscript R/kn_l1e_fc_units.R --code-hash       prints the code hash of this step (hpc/l1e_fc_submit.sh; reads no data)
# For the data set of the task it reads (all read-only): the default fit and the fits of the stage F variants (status, sha256, `extra`
# facts), package E's forecast records (K0, A-dev, A-main, N, T), stage F's forecast records, the target record and package E's score
# records (item S: compared, never used), and writes ONE record
#   <KN_L1E_FC_OUT>/units/<rate_id>/<dataset_id>__l1e_fc_units.rds (+ .run.tsv, the run protocol of R/kn_run2_lib.R 6):
# the unit measures of every member (E1 2, as package E's scorer: ke4_units_of_run), the pair table rows (identity (a) to (c), the noise-floor
# facts), item D and item S. A data set whose default fit is not ok is not kept: a record that says so. A defect (a record that fails the
# scorer's checks, the O-L1c group against the frozen mapping, an inconsistent target) stops the task (exit 1); a missing input is exit 3.
# Environment: KN_RUN2_OUT (package E's run2 folder), KN_L1E_FC_OUT (<KN_RUN2_OUT>/l1e_fc/<label>), KN_L1E_FC_MAP (the frozen mapping, optional),
# KN_CODE_HASH, KN_MEM_TIER. Setup order of rule 1: kn_boot_guard.R, packages and sources, kn_split_guard_start() LAST; the guard is checked
# before every read (rule 2). No file is read by path built from another process; no symlink.
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) kn_guard_install(strict = TRUE)
suppressPackageStartupMessages({ library(digest); library(transport) })            # (2) packages and sources
if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
source(file.path(KN_STUDY, "R", "kn_split_guard.R"))
source(file.path(KN_STUDY, "R", "kn_run2_lib.R"))
source(file.path(KN_STUDY, "R", "kn_measures.R"))
source(file.path(KN_STUDY, "R", "kn_forecast_measures.R"))
source(file.path(KN_STUDY, "R", "kn_e4_lib.R"))
source(file.path(KN_STUDY, "R", "kn_e2_lib.R"))
source(file.path(KN_STUDY, "R", "kn_l1e_lib.R"))
source(file.path(KN_STUDY, "R", "kn_l1e_fc_lib.R"))
unit_files <- file.path(KN_STUDY, "R", c("kn_l1e_fc_units.R", "kn_l1e_fc_lib.R", "kn_e4_lib.R", "kn_forecast_measures.R", "kn_measures.R", "kn_e2_lib.R", "kn_l1e_lib.R",
                                         "kn_run2_lib.R", "kn_split_guard.R", "kn_guard.R", "kn_boot_guard.R"))
code_hash <- kn_run2_sha_text(vapply(unit_files, function(f) digest::digest(file = f, algo = "sha256"), ""))
args <- commandArgs(trailingOnly = TRUE)
if (length(args) == 1L && args[[1L]] == "--code-hash") { cat(code_hash, "\n", sep = ""); quit(status = 0L) }
if (length(args) != 2L) stop("usage: kn_l1e_fc_units.R TABLE TASK | --code-hash", call. = FALSE)
table_file <- if (grepl("^/", args[[1L]])) args[[1L]] else file.path(KN_STUDY, args[[1L]])
task_no <- as.integer(args[[2L]])
if (is.na(task_no)) stop("TASK must be an integer", call. = FALSE)
map_file <- Sys.getenv("KN_L1E_FC_MAP", "")
if (!nzchar(map_file)) stop("KN_L1E_FC_MAP must name the frozen O-L1c mapping: an iso data set without a mapping row is a defect, so the cross-check cannot be skipped (audit C5)", call. = FALSE)
tab <- kn_split_guard_start(table_file); kn_run2_assert_guard()                                             # (3) LAST setup step
mapping <- kn_split_guard_start(map_file)
if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)   # rule 2
run2_root <- Sys.getenv("KN_RUN2_OUT", file.path(KN_OUT, "run2"))
fc_root <- Sys.getenv("KN_L1E_FC_OUT", "")
fc_base <- file.path(kl1f_norm(run2_root), "l1e_fc")
if (!nzchar(fc_root) || !startsWith(kl1f_norm(fc_root), paste0(fc_base, "/")))
  stop("KN_L1E_FC_OUT must be set and lie below <KN_RUN2_OUT>/l1e_fc/ (the score label folder)", call. = FALSE)
fail <- function(msg, code, class = "kn_run2_fail") stop(structure(class = unique(c(class, "kn_run2_fail", "error", "condition")), list(message = msg, call = NULL, exit = code)))

# A completed record: its file and its run record. Returns NULL when either is missing.
read_done <- function(file, with_rec = TRUE) {
  kn_run2_assert_guard()
  rf <- paste0(file, ".run.tsv")
  if (!(file.exists(file) && file.exists(rf))) return(NULL)
  info <- kn_run2_read_record(rf)
  list(rec = if (with_rec) readRDS(file) else NULL, status = kn_run2_record_value(info, "status"), result_sha = kn_run2_record_value(info, "result_sha256"),
       sha_now = kn_run2_sha256(file), parent_sha = kn_run2_record_value(info, "cmp:input_sha256:dataset"), node = kn_run2_record_value(info, "node"), file = file)
}

main <- function() {
  row <- tab[tab$task == task_no, , drop = FALSE]
  if (nrow(row) != 1L) fail(sprintf("task %d is not exactly one development row of %s", task_no, basename(table_file)), 1L)
  d <- row$dataset_id; rate <- row$rate_id
  out <- kl1f_units_file(fc_root, rate, d)
  if (!startsWith(kl1f_norm(dirname(out)), paste0(kl1f_norm(fc_root), "/units/")))
    fail(paste0("the units file lies outside KN_L1E_FC_OUT: ", out), 1L)
  kn_run2_assert_guard()
  # ---- the fits (status and sha256 first: they decide whether the data set is kept) ----
  fit_file <- function(v) kn_run2_out_file(run2_root, list(kind = "fit", method = "karst", rate_id = rate, row_id = kl1f_fit_id(d, rate, v)))
  need_rec <- c("B7b", "O-L1", "O-L1+B7b", "O-L1b", "O-L1b+B7b")
  fits <- list()
  for (v in setdiff(KL1F$fit_variants, c("O-L1c", "O-L1c+B7b"))) {
    x <- read_done(fit_file(v), with_rec = v %in% need_rec)
    if (is.null(x)) next
    r <- x$rec; ex <- if (is.null(r)) NULL else r$extra
    fits[[v]] <- list(id = kl1f_fit_id(d, rate, v), status = x$status, sha_now = x$sha_now, result_sha = x$result_sha,
                      acts = if (is.null(ex)) NULL else ex[["oracle"]][["acts"]], frame_sha = if (is.null(ex)) NULL else ex[["frame_sha256"]],
                      l1b_block = if (v == "O-L1b" && !is.null(ex)) ex[["oracle"]][["O-L1b"]] else NULL)
  }
  ident <- data.frame(split = row$split, dataset_id = d, base_id = as.character(row$base_seed), group = row$group, condition_id = row$condition_id, rate_id = rate,
                      generator = row$generator, design_id = row$design_id, view = unname(KL1F$view_of_rate[rate]), beta_own = row$beta_own, stringsAsFactors = FALSE)
  inputs <- vapply(fits, function(f) f$sha_now, "")
  names(inputs) <- paste0("input_sha256:fit:", names(fits))
  row_md5 <- digest::digest(paste(unlist(row[setdiff(names(row), "task")]), collapse = "|"), algo = "md5", serialize = FALSE)
  # ---- the records ----
  recs <- list(); stored <- list(); target <- NULL; no_target <- NULL; target_sha <- "none"
  kept <- !is.null(fits[["default"]]) && identical(fits[["default"]]$status, "ok")
  if (kept) {
    e_file <- function(m) kn_run2_out_file(run2_root, list(kind = "forecast", method = kl1f_e_method(m), rate_id = rate, row_id = kl1f_e_fc_id(d, rate, m)))
    for (m in c("K0", "A-dev", "A-main", "N", "T")) {
      x <- read_done(e_file(m)); if (is.null(x)) next
      x$forecast_id <- kl1f_e_fc_id(d, rate, m); recs[[m]] <- x
      inputs[[paste0("input_sha256:fc:", m)]] <- x$sha_now
      sf <- kl1f_score_file(run2_root, m, rate, x$forecast_id)                  # item S: compared, never used
      if (file.exists(sf) && file.exists(paste0(sf, ".run.tsv"))) { kn_run2_assert_guard(); s <- readRDS(sf); if (nzchar(s$defect)) fail(paste0("a stored score record holds a defect: ", sf), 1L); stored[[m]] <- s$units }
    }
    for (v in KL1F$fc_variants) {
      fid <- kl1f_fc_id(d, rate, v)
      x <- read_done(kl1f_fc_file(fc_root, rate, fid)); if (is.null(x)) next
      x$forecast_id <- fid; recs[[v]] <- x
      inputs[[paste0("input_sha256:fcF:", v)]] <- x$sha_now
    }
    # the target record, as the scorer finds it (R/kn_e4_score.R)
    tfile <- ke4_target_file(run2_root, list(rate_id = rate, dataset_id = d)); rfile <- ke4_true_ref_file(run2_root, list(rate_id = rate, dataset_id = d))
    ref_done <- file.exists(rfile) && file.exists(paste0(rfile, ".run.tsv"))
    rr <- if (ref_done) kn_run2_read_record(paste0(rfile, ".run.tsv")) else NULL
    if (file.exists(tfile)) {
      if (!ref_done) fail(paste0("the target record exists but its true-landscape run has not completed: ", tfile), KR2$exit_input_missing, "kn_run2_input_missing")
      target_sha <- kn_run2_sha256(tfile)
      ex <- kn_run2_record_value(rr, "extra_outputs")
      if (is.na(ex) || !(paste0(basename(tfile), "=", target_sha) %in% strsplit(ex, ";", fixed = TRUE)[[1L]]))
        fail(paste0("the target record's sha256 is not the one its true-landscape run names in extra_outputs: ", tfile), 1L)
      kn_run2_assert_guard(); target <- readRDS(tfile)
      if (!identical(target$dataset_id, d)) fail("the target record holds another data set", 1L)
    } else {
      if (!ref_done) fail(paste0("the target record is missing and the true-landscape run has not completed: ", tfile), KR2$exit_input_missing, "kn_run2_input_missing")
      if (identical(kn_run2_record_value(rr, "status"), "ok")) fail(paste0("S-F2: the true-landscape run completed ok but its target record is missing: ", tfile), 1L)
      no_target <- paste("no target record:", kn_run2_record_value(rr, "message")); target_sha <- paste0("none; reference ", kn_run2_sha256(rfile))
    }
    inputs[["input_sha256:target"]] <- target_sha
  }
  mg <- NA_character_
  if (!is.null(mapping) && identical(as.character(row$group), "iso")) {
    mm <- mapping[mapping$dataset_id == d & mapping$variant %in% c("O-L1c", "O-L1c+B7b"), , drop = FALSE]
    if (nrow(mm)) { if (length(unique(mm$frame_group)) != 1L) fail(paste0(d, ": two O-L1c groups in the frozen mapping"), 1L); mg <- as.character(mm$frame_group[1L]) }
  }
  cmp <- c(code_hash = code_hash, row_md5 = row_md5, mapping_group = mg, inputs)
  info <- rbind(kn_run2_info(row_id = kl1f_units_id(d), task = task_no, table = basename(table_file), kind = "units", purpose = KL1F$purpose_units, memory_tier = kn_run2_memory_tier(),
                             node = Sys.info()[["nodename"]], R = R.version.string, started = format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z"), slurm_job = Sys.getenv("SLURM_JOB_ID"),
                             slurm_array_job = Sys.getenv("SLURM_ARRAY_JOB_ID"), slurm_array_task = Sys.getenv("SLURM_ARRAY_TASK_ID"), sif_sha256 = Sys.getenv("KN_SIF_SHA256")),
                data.frame(item = paste0("cmp:", names(cmp)), value = kn_run2_clean(cmp), stringsAsFactors = FALSE))
  if (kn_run2_begin(out, info) == "exists") { cat(sprintf("EXISTS, not rerun (record verifies): %s\n", d)); return(invisible(0L)) }
  t0 <- proc.time()[["elapsed"]]
  res <- tryCatch(kl1f_unit_record(ident, recs, fits, target, no_target, stored, mg, mapping_given = !is.null(mapping)), kl1f_defect = function(e) e)
  if (inherits(res, "kl1f_defect")) fail(conditionMessage(res), 1L)
  res$code_hash <- code_hash; res$note_sha256 <- KL1F$note_sha256; res$inputs <- inputs
  res$nodes <- vapply(recs, function(x) as.character(x$node), "")
  secs <- proc.time()[["elapsed"]] - t0
  kn_run2_atomic_rds(res, out)
  kn_run2_complete(out, kn_run2_info(status = if (res$kept) "ok" else "not kept", message = if (res$kept) "" else "the default fit record is not ok", seconds = sprintf("%.3f", secs),
                                     peak_memory_mb = sprintf("%.1f", kn_run2_peak_memory_mb()), result_sha256 = kn_run2_sha256(out), extra_outputs = ""))
  cat(sprintf("%s: %s in %.1f s\n", d, if (res$kept) "ok" else "not kept", secs))
  invisible(0L)
}

r <- tryCatch(main(), error = function(e) e)
if (inherits(r, "error")) {
  code <- if (inherits(r, c("kn_sealed_split_read", "kn_sealed_read", "kn_outside_allowed_read"))) KR2$exit_guard else
          if (grepl(KR2$resource_error, conditionMessage(r), ignore.case = TRUE)) KR2$exit_memory else
          if (!is.null(r$exit)) r$exit else 1L
  message("kn_l1e_fc_units: ", if (code == KR2$exit_guard) "GUARD REFUSAL (stop rule of PLAN 13): " else "", conditionMessage(r))
  quit(status = code)
}
