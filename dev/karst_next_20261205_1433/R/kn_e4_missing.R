# kn_e4_missing.R -- COPY of R/kn_run2_missing.R (RUN-2; not edited) for E4's task tables; changes marked "E4 change":
#   1. a forecast's fit is looked for under the method of its own id (item H names the comparator build's fit);
#   2. (fix round 1, F3) a SCORE table (R/kn_e4_make_score_table.R; kind "score") is classified per chunk, since one array task
#      of hpc/e4_submit.sh score is one chunk (one data set): the chunk is ok when every row that can be scored (a completed
#      forecast record, or "no change") has a score record of status ok; "nothing_to_score" when it has no such row (not
#      counted in the stop rule; the table step counts the missing runs); "defect" when one of its records has a defect (final,
#      counted, and the map step stops on it: fix the run, rerun the chunk with --supersede); otherwise its Slurm state decides
#      as for a forecast task (OOM -> the next tier, timeout, crash, missing file, cancelled, input missing = exit 3 of the
#      score task: the target record or its reference run is not there). --tasks then lists chunks; the rerun lists hold chunk
#      numbers (hpc/e4_submit.sh score TABLE --list ...). Group of a chunk: score|<E1 group>|<rate level>.
# Run by hpc/e4_missing_rows.sh, with the jobs of log/e4_jobs.tsv. Original header:
# kn_run2_missing.R -- failed-row lists, tier reruns and the 5% stop rule of one task table (step RUN-2; PLAN_Ver5 12, 13).
#
#   Rscript R/kn_run2_missing.R TABLE STATE_FILE JOBS_FILE [--tasks LIST] [--label NAME]
#     TABLE       the task table (absolute or relative to KN_STUDY)
#     STATE_FILE  sacct -P -n -X --format=JobID,State,ReqMem,ExitCode of the arrays of this table (SLURM_BITSTR_LEN=0),
#                 or "--no-sacct" (local runs: files only)
#     JOBS_FILE   one line per array: <array job id> TAB <offset> TAB <order> (hpc/run2_missing_rows.sh writes it from
#                 log/run2_jobs.tsv); "--no-sacct" with the state file
#     --tasks     only these task numbers (default: every row of the table)
# Prints the stop-rule line, the rerun lists (OOM rows alone at their next tier: fits 128G -> 256G -> 512G -> 1000G,
# forecasts and truth objects the next tier; a fit is failed only at 1000G) and writes, under <KN_RUN2_OUT>/failed/:
#   <table stem>__<label or time>__rows.tsv     every row that is not ok/error, with its class
#   <table stem>__<label or time>__summary.tsv  the stop rule (per fit, PLAN 13; a recorded method error never counts), one row per
#                                               submitted group (kind|method|arm|rate_id) and a pooled row "all"; rows never
#                                               submitted are not in a denominator (E3 F2); STOP when any group is above 5%
#   <table stem>__<label or time>__errors.tsv   recorded method errors by group and message (what the pilot reads, E3 F15)
#   <table stem>__<label or time>__reruns.tsv   the rerun lists
# Reads the run records of the table's rows (development rows only, through the split guard); never a result's content.
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
suppressPackageStartupMessages(library(digest))
source(file.path(KN_STUDY, "R", "kn_split_guard.R"))
source(file.path(KN_STUDY, "R", "kn_run2_lib.R"))
suppressPackageStartupMessages(library(transport))                                 # E4 change 2: the score files' names and groups
source(file.path(KN_STUDY, "R", "kn_measures.R"))
source(file.path(KN_STUDY, "R", "kn_forecast_measures.R"))
source(file.path(KN_STUDY, "R", "kn_e4_lib.R"))
a <- commandArgs(trailingOnly = TRUE)
opt <- function(k) if (k %in% a) a[match(k, a) + 1L] else NULL
tasks_opt <- opt("--tasks"); label <- opt("--label")
pos <- a[!(a %in% c("--tasks", "--label", tasks_opt, label))]
if (length(pos) != 3L) stop("usage: kn_run2_missing.R TABLE STATE_FILE JOBS_FILE [--tasks LIST] [--label NAME]", call. = FALSE)
table_file <- if (grepl("^/", pos[[1L]])) pos[[1L]] else file.path(KN_STUDY, pos[[1L]])
state_lines <- if (pos[[2L]] == "--no-sacct") character(0) else readLines(pos[[2L]])          # Slurm states (no study data)
jobs <- if (pos[[3L]] == "--no-sacct") data.frame(job = character(0), offset = integer(0), order = integer(0)) else
  utils::read.delim(pos[[3L]], header = FALSE, col.names = c("job", "offset", "order"), colClasses = c("character", "integer", "integer"))
tab <- kn_split_guard_start(table_file); kn_run2_assert_guard()                                             # last setup step (rule 1)
out_root <- Sys.getenv("KN_RUN2_OUT", file.path(KN_OUT, "run2"))
is_score <- nrow(tab) > 0L && all(tab$kind == KE4$kind)                            # E4 change 2
if (is_score) {
  tab$fit_ids[is.na(tab$fit_ids)] <- ""
  ke4_check_score_table(tab)
  srows <- if (is.null(tasks_opt)) tab else tab[tab$chunk %in% kn_run2_expand(tasks_opt), , drop = FALSE]
  kn_run2_assert_guard()                                                           # rule 2, before the read loop
  chunks <- sort(unique(srows$chunk))
  cstate <- vapply(chunks, function(k) {
    rr <- srows[srows$chunk == k, , drop = FALSE]
    st <- vapply(seq_len(nrow(rr)), function(i) kn_run2_row_state(ke4_score_file(out_root, rr[i, ])), "")
    need <- vapply(seq_len(nrow(rr)), function(i) {
      if (rr$method[i] == KE4$no_change) return(TRUE)
      f <- ke4_fc_file(out_root, rr$method[i], rr$rate_id[i], rr$fc_id[i]); file.exists(f) && file.exists(paste0(f, ".run.tsv"))
    }, NA)
    if (any(st == "defect")) "defect" else if (!any(need)) "nothing" else if (all(st[need] == "ok")) "ok" else if (any(st != "absent")) "started" else "absent"
  }, "")
  first <- srows[!duplicated(srows$chunk), , drop = FALSE]; first <- first[match(chunks, first$chunk), , drop = FALSE]
  rows <- data.frame(task = chunks, row_id = first$dataset_id, kind = "forecast", stringsAsFactors = FALSE)   # kind: the forecast ladder
  state <- ifelse(cstate %in% c("defect", "nothing"), "ok", cstate)
  cls <- kn_run2_classify(rows, state, kn_run2_read_sacct(state_lines), jobs, NULL)
  cls$kind <- KE4$kind
  cls$class[cstate == "defect"] <- "defect"; cls$final[cstate == "defect"] <- TRUE
  cls$class[cstate == "nothing"] <- "nothing_to_score"          # no completed forecast record and no "no change" row: not counted
  cls$group <- paste("score", fm_group_of(first$set, first$rate_id), first$rate_id, sep = "|")
  cnt <- cls$class != "nothing_to_score"
  sr <- if (any(cnt)) kn_run2_stop_rule(cls[cnt, , drop = FALSE], group = cls$group[cnt]) else kn_run2_stop_rule(cls[0, , drop = FALSE], group = character(0))
  if (any(!cnt)) cat(sum(!cnt), "chunk(s) have nothing to score yet (no completed forecast record): not counted; the table step counts their missing runs\n")
  errs <- data.frame(group = character(0), message = character(0), n = integer(0))
} else {
rows <- if (is.null(tasks_opt)) tab else tab[tab$task %in% kn_run2_expand(tasks_opt), , drop = FALSE]
kn_run2_assert_guard()                                                             # rule 2, before the read loop
state <- vapply(seq_len(nrow(rows)), function(i) kn_run2_row_state(kn_run2_out_file(out_root, rows[i, ])), "")
input_missing <- vapply(seq_len(nrow(rows)), function(i) {
  r <- rows[i, ]
  if (r$kind != "forecast" || !nzchar(r$fit_ids)) return(FALSE)
  f <- vapply(strsplit(r$fit_ids, ";", fixed = TRUE)[[1L]], function(fid) { p <- strsplit(fid, "__", fixed = TRUE)[[1L]]   # E4 change
    kn_run2_out_file(out_root, list(kind = "fit", method = p[length(p) - 2L], rate_id = r$rate_id, row_id = fid)) }, "")
  !all(file.exists(f) & file.exists(paste0(f, ".run.tsv")))
}, NA)
cls <- kn_run2_classify(rows, state, kn_run2_read_sacct(state_lines), jobs, input_missing)
cls$group <- kn_run2_group_of(rows)
sr <- kn_run2_stop_rule(cls, group = cls$group)
err_rows <- which(state == "error")
errs <- if (length(err_rows)) {
  msg <- vapply(err_rows, function(i) kn_run2_row_message(kn_run2_out_file(out_root, rows[i, ])), "")
  stats::aggregate(list(n = rep(1L, length(err_rows))), list(group = cls$group[err_rows], message = substr(msg, 1L, 200L)), sum)
} else data.frame(group = character(0), message = character(0), n = integer(0))
}
rr <- kn_run2_rerun_lists(cls)
stem <- sub("[.]tsv$", "", basename(table_file)); tag <- if (is.null(label)) format(Sys.time(), "%Y%m%dT%H%M%S") else label
base <- file.path(out_root, "failed", paste0(stem, "__", tag))
kn_run2_write_tsv(cls[!(cls$class %in% c("ok", "error", "nothing_to_score")), , drop = FALSE], paste0(base, "__rows.tsv"))   # E4 change 2
kn_run2_write_tsv(cbind(table = basename(table_file), sr), paste0(base, "__summary.tsv"))
kn_run2_write_tsv(errs, paste0(base, "__errors.tsv"))
kn_run2_write_tsv(rr, paste0(base, "__reruns.tsv"))
print(table(class = cls$class))
for (i in seq_len(nrow(sr))) cat(sprintf("stop rule (PLAN 13, per fit) %s: %d of %d submitted rows failed (%.2f%%); %d OOM pending; %d recorded method errors (not counted); %d never submitted%s\n",
                                       sr$group[i], sr$n_failed_final[i], sr$n_planned[i], 100 * sr$share_failed[i], sr$n_oom_pending[i], sr$n_error_recorded[i],
                                       sr$n_not_submitted[i], if (sr$stop[i]) " -> STOP: report to Tao and wait" else ""))
if (any(cls$class == "defect")) cat("DEFECT in", sum(cls$class == "defect"), "chunk(s) (counted as final; the map step stops on any): fix the run, then rerun with --supersede --list",
                                   kn_run2_compress(cls$task[cls$class == "defect"]), "\n")   # E4 change 2
if (sr$n_guard_refusal[1L] > 0) cat("GUARD REFUSAL in", sr$n_guard_refusal[1L], "row(s): stop rule of PLAN 13 (isolation), report at once\n")
if (nrow(errs)) { cat("recorded method errors by group and message:\n"); print(errs, row.names = FALSE) }
for (i in seq_len(nrow(rr))) cat(sprintf("rerun %s at %s: %d task(s): %s\n", rr$reason[i], rr$tier[i], rr$n[i], rr$tasks[i]))
cat("written:", paste0(base, c("__rows.tsv", "__summary.tsv", "__reruns.tsv", "__errors.tsv")), sep = "\n  ")
