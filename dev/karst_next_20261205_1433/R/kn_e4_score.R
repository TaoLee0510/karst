# kn_e4_score.R -- the per-run score step of package E (step E4; E1 2, 6, 10; PLAN_Ver5 11.3).
#
#   Rscript R/kn_e4_score.R TABLE CHUNK          score every run of one data set (one Slurm task)
#   Rscript R/kn_e4_score.R --code-hash          print the code hash of the score step (hpc/e4_submit.sh; reads no data)
#   Rscript R/kn_e4_score.R --check TABLE LIST   "n_chunks", "all <list>", "n_rows"; exit 1 unless every chunk of LIST is one of TABLE
# For the data set of the chunk it reads the target record (E1 10.1, written by the true-landscape reference row) once and,
# for each row, the forecast run record (none for "no change"), and writes ONE score record per run:
#   <KN_RUN2_OUT>/scores/<method>/<rate_id>/<forecast id>__score.rds   (+ .run.tsv: the run protocol of R/kn_run2_lib.R 6)
# The record (R/kn_e4_lib.R ke4_score_record): identity, run status, start share, the variant's numbers, per horizon the
# measures of E1 2 (fm_unit_measures; the Spearman of Fig. 2d is a set statistic, made by R/kn_e4_tables.R from pred0 and base).
# Horizons that the target record does not keep (RECORD_SPEC 12) are "not scored". A run with mass outside U, a q that is not
# the mean of its replicates, or names that differ from the row get a record with the defect text; the task then exits 1 and
# the table step refuses the records (E1 1.1: "the score step stops"). A data set without a target record: if its
# true-landscape run completed with an outcome, every run gets that outcome ("no target record: ..."); if it did not complete,
# the task stops with exit 3 (input missing). A run without a completed record is not scored (missing; counted by the table step).
# Fix round 1: an existing score record with a defect is counted again on every rerun (exit 1 each time; F1); a reference run
# of status ok without its target record stops (exit 1), and a target record whose sha256 is not the one in its reference run's
# extra_outputs stops (exit 1; F9); a target record whose reference run has not completed is input missing (exit 3).
# Environment: KN_RUN2_OUT, KN_CODE_HASH, KN_SUPERSEDE. Setup order of rule 1; exit codes as R/kn_run2_task.R.
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) kn_guard_install(strict = TRUE)
suppressPackageStartupMessages({ library(digest); library(transport) })            # (2) packages and sources
source(file.path(KN_STUDY, "R", "kn_split_guard.R"))
source(file.path(KN_STUDY, "R", "kn_run2_lib.R"))
source(file.path(KN_STUDY, "R", "kn_measures.R"))
source(file.path(KN_STUDY, "R", "kn_forecast_measures.R"))
source(file.path(KN_STUDY, "R", "kn_e4_lib.R"))
score_files <- file.path(KN_STUDY, "R", c("kn_e4_score.R", "kn_e4_lib.R", "kn_forecast_measures.R", "kn_measures.R", "kn_run2_lib.R",
                                          "kn_split_guard.R", "kn_guard.R", "kn_boot_guard.R"))
code_hash <- kn_run2_sha_text(vapply(score_files, function(f) digest::digest(file = f, algo = "sha256"), ""))
args <- commandArgs(trailingOnly = TRUE)
if (length(args) == 1L && args[[1L]] == "--code-hash") { cat(code_hash, "\n", sep = ""); quit(status = 0L) }
check_mode <- length(args) == 3L && args[[1L]] == "--check"
if (check_mode) args <- args[-1L]
if (length(args) != 2L) stop("usage: kn_e4_score.R TABLE CHUNK | --code-hash | --check TABLE LIST", call. = FALSE)
table_file <- if (grepl("^/", args[[1L]])) args[[1L]] else file.path(KN_STUDY, args[[1L]])
tab <- kn_split_guard_start(table_file); kn_run2_assert_guard()                                             # (3) LAST setup step
if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)   # rule 2
tab$fit_ids[is.na(tab$fit_ids)] <- ""
ke4_check_score_table(tab)
if (check_mode) {
  have <- sort(unique(tab$chunk))
  want <- if (args[[2L]] == "all") have else kn_run2_expand(args[[2L]])
  bad <- setdiff(want, have)
  if (length(bad)) { message(length(bad), " chunk(s) are not chunks of ", basename(table_file), " (first: ", bad[1L], ")"); quit(status = 1L) }
  cat("n_chunks ", length(have), "\nall ", kn_run2_compress(want), "\nn_rows ", sum(tab$chunk %in% want), "\n", sep = "")
  quit(status = 0L)
}
chunk_no <- as.integer(args[[2L]])
if (is.na(chunk_no)) stop("CHUNK must be an integer", call. = FALSE)
run2_root <- Sys.getenv("KN_RUN2_OUT", file.path(KN_OUT, "run2"))
fail <- function(msg, code, class = "kn_run2_fail") stop(structure(class = unique(c(class, "kn_run2_fail", "error", "condition")), list(message = msg, call = NULL, exit = code)))

main <- function() {
  rows <- tab[tab$chunk == chunk_no, , drop = FALSE]
  if (!nrow(rows)) fail(sprintf("chunk %d has no development row in %s", chunk_no, basename(table_file)), 1L)
  if (length(unique(rows$dataset_id)) != 1L) fail(sprintf("chunk %d holds more than one data set", chunk_no), 1L)
  r0 <- rows[1L, ]
  target_file <- ke4_target_file(run2_root, r0); ref_file <- ke4_true_ref_file(run2_root, r0)
  kn_run2_assert_guard()                                                          # rule 2, before the reads
  no_target <- NULL; target <- NULL; target_sha <- "none"
  ref_done <- file.exists(ref_file) && file.exists(paste0(ref_file, ".run.tsv"))
  rr <- if (ref_done) kn_run2_read_record(paste0(ref_file, ".run.tsv")) else NULL
  if (file.exists(target_file)) {
    # F9: the target must be the one its completed true-landscape run wrote (RECORD_SPEC 5: extra_outputs <file>=<sha256>)
    if (!ref_done) fail(paste0("the target record exists but its true-landscape run has not completed (an earlier attempt?): ", target_file),
                        KR2$exit_input_missing, "kn_run2_input_missing")
    target_sha <- kn_run2_sha256(target_file)
    ex <- kn_run2_record_value(rr, "extra_outputs")
    if (is.na(ex) || !(paste0(basename(target_file), "=", target_sha) %in% strsplit(ex, ";", fixed = TRUE)[[1L]]))
      fail(paste0("the target record's sha256 is not the one its true-landscape run record names in extra_outputs: ", target_file), 1L)
  } else {
    if (!ref_done)
      fail(paste0("the target record is missing and the true-landscape run has not completed: ", target_file), KR2$exit_input_missing, "kn_run2_input_missing")
    if (identical(kn_run2_record_value(rr, "status"), "ok"))      # F9: an ok reference always writes its target
      fail(paste0("the true-landscape run completed ok but its target record is missing: ", target_file), 1L)
    no_target <- paste("no target record:", kn_run2_record_value(rr, "message"))
    target_sha <- paste0("none; reference ", kn_run2_sha256(ref_file))
  }
  n <- c(scored = 0L, exists = 0L, run_missing = 0L, defect = 0L)
  for (i in seq_len(nrow(rows))) {
    row <- rows[i, ]
    out <- ke4_score_file(run2_root, row)
    is_nc <- row$method == KE4$no_change
    fc_file <- if (is_nc) NA_character_ else ke4_fc_file(run2_root, row$method, row$rate_id, row$fc_id)
    kn_run2_assert_guard()
    if (!is_nc && !(file.exists(fc_file) && file.exists(paste0(fc_file, ".run.tsv")))) {
      n[["run_missing"]] <- n[["run_missing"]] + 1L
      cat(sprintf("forecast record missing or not completed, not scored: %s\n", row$fc_id)); next
    }
    fc_sha <- if (is_nc) "none (no change)" else kn_run2_sha256(fc_file)
    row_md5 <- digest::digest(paste(unlist(row[setdiff(names(row), c("task", "chunk"))]), collapse = "|"), algo = "md5", serialize = FALSE)
    cmp <- c(code_hash = code_hash, row_md5 = row_md5, `input_sha256:forecast` = fc_sha, `input_sha256:target` = target_sha)
    info <- rbind(kn_run2_info(row_id = row$row_id, task = row$task, chunk = chunk_no, table = basename(table_file), kind = KE4$kind,
                               purpose = KE4$purpose_score, method = row$method, arm = row$arm, variant = row$variant, fc_id = row$fc_id,
                               memory_tier = kn_run2_memory_tier(), node = Sys.info()[["nodename"]], R = R.version.string,
                               started = format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z"), slurm_job = Sys.getenv("SLURM_JOB_ID"),
                               slurm_array_job = Sys.getenv("SLURM_ARRAY_JOB_ID"), slurm_array_task = Sys.getenv("SLURM_ARRAY_TASK_ID"),
                               sif_sha256 = Sys.getenv("KN_SIF_SHA256")),
                  data.frame(item = paste0("cmp:", names(cmp)), value = kn_run2_clean(cmp), stringsAsFactors = FALSE))
    if (kn_run2_begin(out, info) == "exists") {
      n[["exists"]] <- n[["exists"]] + 1L
      old <- kn_run2_read_record(paste0(out, ".run.tsv"))                           # F1: an existing defect record still counts
      if (identical(kn_run2_record_value(old, "status"), "defect")) {
        n[["defect"]] <- n[["defect"]] + 1L
        cat(sprintf("DEFECT (existing score record) %s: %s\n", row$fc_id, kn_run2_record_value(old, "message")))
      }
      next
    }
    t0 <- proc.time()[["elapsed"]]
    if (is.null(target) && is.null(no_target)) {                                  # the target, once per data set
      kn_run2_assert_guard()
      target <- readRDS(target_file)
      if (!identical(target$dataset_id, row$dataset_id)) fail("the target record holds another data set", 1L)
    }
    run <- NULL
    if (!is_nc) { kn_run2_assert_guard(); run <- readRDS(fc_file) }
    s <- ke4_score_record(row, run, target, code_hash, c(forecast = fc_sha, target = target_sha), no_target = no_target)
    rm(run)
    s$seconds_score <- proc.time()[["elapsed"]] - t0
    kn_run2_atomic_rds(s, out)
    kn_run2_complete(out, kn_run2_info(status = if (nzchar(s$defect)) "defect" else "ok", message = s$defect,
                                       seconds = sprintf("%.3f", s$seconds_score), peak_memory_mb = sprintf("%.1f", kn_run2_peak_memory_mb()),
                                       result_sha256 = kn_run2_sha256(out), extra_outputs = ""))
    n[["scored"]] <- n[["scored"]] + 1L
    if (nzchar(s$defect)) { n[["defect"]] <- n[["defect"]] + 1L; cat(sprintf("DEFECT %s: %s\n", row$fc_id, s$defect)) }
  }
  cat(sprintf("chunk %d (%s): %d row(s): %d scored, %d existed (verified, not rerun), %d run record(s) missing, %d defect(s)\n",
              chunk_no, r0$dataset_id, nrow(rows), n[["scored"]], n[["exists"]], n[["run_missing"]], n[["defect"]]))
  if (n[["defect"]] > 0L) fail(sprintf("%d run(s) of chunk %d have a defect (E1 1.1: the score step stops); see the score records", n[["defect"]], chunk_no), 1L)
  invisible(0L)
}

r <- tryCatch(main(), error = function(e) e)
if (inherits(r, "error")) {
  code <- if (inherits(r, c("kn_sealed_split_read", "kn_sealed_read", "kn_outside_allowed_read"))) KR2$exit_guard else
          if (grepl(KR2$resource_error, conditionMessage(r), ignore.case = TRUE)) KR2$exit_memory else
          if (!is.null(r$exit)) r$exit else 1L
  message("kn_e4_score: ", if (code == KR2$exit_guard) "GUARD REFUSAL (stop rule of PLAN 13): " else "", conditionMessage(r))
  quit(status = code)
}
