# kn_d5t_score.R -- the per-fit score step of D5-tab (step 2.6a of PLAN_Ver6 11.4; design/D5_L2.md 7 to 11; D1 9.3).
# An adapted copy of R/kn_d4b_score.R (stage 2b; not edited). Changes: it sources R/kn_d5t_score_lib.R after the stage-2 and
# stage-2b score libraries and calls kd5t_score_fit (the L2 fields of RECORD_SPEC 14, the true event chromosomes from the truth
# object, the fields of the D5-tab identity checks); score records go to <KN_RUN2_OUT>/scores_d5/... (kd5t_score_file), never
# to stage 2's or stage 2b's score folders; the run record compares the fit's identity only (kd5t_row_md5), so a fit scored for
# one stage is not rescored for the next; the code hash adds R/kn_d5t_score.R and R/kn_d5t_score_lib.R.
#
#   Rscript R/kn_d5t_score.R TABLE CHUNK          score every fit of one data set (one Slurm task)
#   Rscript R/kn_d5t_score.R --code-hash          print the code hash of the score step (hpc/d5t_submit.sh; reads no data)
#   Rscript R/kn_d5t_score.R --check TABLE LIST   the chunks LIST ("all" or "1-10,12") against TABLE (hpc/d5t_submit.sh)
#     TABLE  tasks_d5t_score_<stage>.tsv of R/kn_d5t_make_score_table.R (absolute or relative to KN_STUDY)
#     CHUNK  its `chunk` number (hpc/d5t_array_task.sh passes SLURM_ARRAY_TASK_ID + KN_ARRAY_OFFSET)
#
# For the data set of the chunk it reads the truth record of R/kn_run2_truth.R once and, for each fit row, the fit record of
# RUN-2, calls km_fit_measures() of R/kn_measures.R (through kd4_score_fit) and writes ONE score record per fit:
#   <KN_RUN2_OUT>/scores_d5/karst/<rate_id>/<fit id>__score.rds     (the name begins with the fit id; rule 5)
#   <...>__score.rds.run.tsv                                          (run record; the protocol of R/kn_run2_lib.R 6)
# Skip, missing fits, exit codes and the setup order (rule 1: kn_guard_install first, packages and sources,
# kn_split_guard_start(<task table>) LAST; rule 2: kn_split_guard_active() after the setup and before every read) exactly as
# R/kn_d4b_score.R. Environment: KN_RUN2_OUT (default <KN_OUT>/run2), KN_CODE_HASH, KN_SUPERSEDE.
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) kn_guard_install(strict = TRUE)
suppressPackageStartupMessages(library(digest))                                    # (2) packages and sources
source(file.path(KN_STUDY, "R", "kn_split_guard.R"))
source(file.path(KN_STUDY, "R", "kn_run2_lib.R"))
source(file.path(KN_STUDY, "R", "kn_measures.R"))
source(file.path(KN_STUDY, "R", "kn_d4_score_lib.R"))
source(file.path(KN_STUDY, "R", "kn_d4b_score_lib.R"))
source(file.path(KN_STUDY, "R", "kn_d5t_score_lib.R"))
# the code hash: the files whose content decides a score (code files only; hashed directly, they are not data). The table
# functions (R/kn_d4_table_lib.R) are not in it (D3-T F11).
score_files <- file.path(KN_STUDY, "R", c("kn_d5t_score.R", "kn_d5t_score_lib.R", "kn_d4b_score_lib.R", "kn_d4_score_lib.R", "kn_measures.R", "kn_run2_lib.R", "kn_split_guard.R", "kn_guard.R", "kn_boot_guard.R"))
code_hash <- kn_run2_sha_text(vapply(score_files, function(f) digest::digest(file = f, algo = "sha256"), ""))
args <- commandArgs(trailingOnly = TRUE)
if (length(args) == 1L && args[[1L]] == "--code-hash") { cat(code_hash, "\n", sep = ""); quit(status = 0L) }
check_mode <- length(args) == 3L && args[[1L]] == "--check"
if (check_mode) args <- args[-1L]
if (length(args) != 2L) stop("usage: kn_d5t_score.R TABLE CHUNK | --code-hash | --check TABLE LIST", call. = FALSE)
table_file <- if (grepl("^/", args[[1L]])) args[[1L]] else file.path(KN_STUDY, args[[1L]])
tab <- kn_split_guard_start(table_file); kn_run2_assert_guard()                                             # (3) LAST setup step
if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)   # rule 2
kd4_check_score_table(tab)
if (!all(tab$purpose == KD5S$purpose) || !all(c("fit_purpose", "interval_days", "depth", "stage") %in% names(tab))) stop("not a D5-tab score table (R/kn_d5t_make_score_table.R)", call. = FALSE)

if (check_mode) {                                                                  # hpc/d5t_submit.sh: chunks of the table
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
  truth_file <- kd4_truth_file(run2_root, rows[1L, ])
  kn_run2_assert_guard()                                                          # rule 2, before the reads
  if (!file.exists(truth_file) || !file.exists(paste0(truth_file, ".run.tsv")))
    fail(paste0("the truth record is missing or not completed (run R/kn_run2_truth.R first): ", truth_file), KR2$exit_input_missing, "kn_run2_input_missing")
  truth_sha <- kn_run2_sha256(truth_file)
  trec <- NULL; edges <- NULL
  n <- c(scored = 0L, exists = 0L, fit_missing = 0L)
  for (i in seq_len(nrow(rows))) {
    row <- rows[i, ]
    out <- kd5t_score_file(run2_root, row)
    fit_file <- kd4_fit_file(run2_root, row)
    kn_run2_assert_guard()
    if (!file.exists(fit_file) || !file.exists(paste0(fit_file, ".run.tsv"))) {
      n[["fit_missing"]] <- n[["fit_missing"]] + 1L
      cat(sprintf("fit record missing or not completed, not scored: %s\n", row$fit_id))
      next
    }
    fit_sha <- kn_run2_sha256(fit_file)
    row_md5 <- kd5t_row_md5(row)
    cmp <- c(code_hash = code_hash, row_md5 = row_md5, `input_sha256:fit` = fit_sha, `input_sha256:truth` = truth_sha)
    info <- rbind(kn_run2_info(row_id = row$row_id, task = row$task, chunk = chunk_no, table = basename(table_file), kind = KD4$kind,
                               purpose = KD5S$purpose, stage = row$stage, method = row$method, arm = row$arm, variant = row$variant, fit_id = row$fit_id,
                               memory_tier = kn_run2_memory_tier(), node = Sys.info()[["nodename"]], R = R.version.string,
                               started = format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z"), slurm_job = Sys.getenv("SLURM_JOB_ID"),
                               slurm_array_job = Sys.getenv("SLURM_ARRAY_JOB_ID"), slurm_array_task = Sys.getenv("SLURM_ARRAY_TASK_ID"),
                               sif_sha256 = Sys.getenv("KN_SIF_SHA256")),
                  data.frame(item = paste0("cmp:", names(cmp)), value = kn_run2_clean(cmp), stringsAsFactors = FALSE))
    if (kn_run2_begin(out, info) == "exists") { n[["exists"]] <- n[["exists"]] + 1L; next }
    t0 <- proc.time()[["elapsed"]]
    if (is.null(trec)) {                                                         # the truth, once per data set
      kn_run2_assert_guard()
      trec <- readRDS(truth_file)
      if (!identical(trec$dataset_id, row$dataset_id)) fail("the truth record holds another data set", 1L)
      if (!is.null(trec$truth)) {
        km_check_truth(trec$truth)
        edges <- km_edge_truth(trec$truth)
      }
    }
    kn_run2_assert_guard()
    fit <- readRDS(fit_file)
    s <- kd5t_score_fit(fit, trec, edges, row, code_hash, c(fit = fit_sha, truth = truth_sha))
    rm(fit)
    s$seconds_score <- proc.time()[["elapsed"]] - t0
    kn_run2_atomic_rds(s, out)
    kn_run2_complete(out, kn_run2_info(status = if (is.na(s$status)) "NA" else s$status, message = s$score_note,
                                       seconds = sprintf("%.3f", s$seconds_score), peak_memory_mb = sprintf("%.1f", kn_run2_peak_memory_mb()),
                                       result_sha256 = kn_run2_sha256(out), extra_outputs = "", truth_valid = s$truth_valid))
    n[["scored"]] <- n[["scored"]] + 1L
  }
  cat(sprintf("chunk %d (%s): %d fit row(s): %d scored, %d existed (verified, not rerun), %d fit record(s) missing\n",
              chunk_no, rows$dataset_id[1L], nrow(rows), n[["scored"]], n[["exists"]], n[["fit_missing"]]))
  invisible(0L)
}

r <- tryCatch(main(), error = function(e) e)
if (inherits(r, "error")) {
  code <- if (inherits(r, c("kn_sealed_split_read", "kn_sealed_read", "kn_outside_allowed_read"))) KR2$exit_guard else
          if (grepl(KR2$resource_error, conditionMessage(r), ignore.case = TRUE)) KR2$exit_memory else
          if (!is.null(r$exit)) r$exit else 1L
  message("kn_d5t_score: ", if (code == KR2$exit_guard) "GUARD REFUSAL (stop rule of PLAN 13): " else "", conditionMessage(r))
  quit(status = code)
}
