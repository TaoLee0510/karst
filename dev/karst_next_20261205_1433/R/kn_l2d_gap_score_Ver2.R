# kn_l2d_gap_score_Ver2.R -- Ver2 of R/kn_l2d_gap_score.R (which stays). Differs: it refuses a unit record made by another unit code or from other stored records than the units table names (audit M1); it prints
# and tables the failed share of each new member (gap_failures.tsv) and refuses above 5% over all planned data sets unless --tao-decision FILE is given (S1); it checks the code list against its sha256 and writes
# the plan's, the list's and the task tables' sha256 into the score sheet (S5); the split table is that of R/kn_l2d_gap_score_lib_Ver2.R (R1).
#
# The scorer of plan L2d-GAP. It runs once: it refuses if the label has a score folder, and it refuses while a planned record is neither completed nor recorded as an outcome.
#   Rscript R/kn_l2d_gap_score_Ver2.R --root ROOT --tag uN [--outcomes FILE] [--cells FILE] [--tables DIR] [--tao-decision FILE]
#     --tao-decision  a text file with Tao's decision to score although a new member has more than 5% failures; its sha256 goes into the score sheet
#     ROOT     the label folder; the unit records are ROOT/units_<tag>, the output ROOT/score_<tag>
#     --tables the folder of the task tables (default ROOT/tables): the planned data sets are those of tasks_l2d_gap_units.tsv
#     --outcomes a table dataset_id, member, class (class: a final class of a task that did not complete, KA4S$classes_final): a planned record recorded as an outcome
#     --cells  package E's cells file (default results/qualification/truth_invalid_cells.tsv); its sha256 must be the one Amendment 4's scorer used
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
suppressPackageStartupMessages(library(digest))
if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
# the last lines of the audited score lib rename a function of the units script of Amendment 4 (its code list), which is not sourced here: an empty stand-in, never used by this scorer
ka4u_code_files <- function(mode = "units") character(0)
for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_measures.R", "kn_forecast_measures.R", "kn_e4_lib.R", "kn_e2_lib.R", "kn_l2d_a4_units_lib_Ver2.R", "kn_l2d_a4_score_lib_Ver3.R",
            "kn_l2d_gap_lib.R", "kn_l2d_gap_io.R", "kn_l2d_gap_check_lib.R", "kn_l2d_gap_score_lib_Ver2.R")) source(file.path(KN_STUDY, "R", f))
args <- commandArgs(trailingOnly = TRUE)
opt <- function(k, default = NULL) { i <- match(k, args); if (is.na(i)) return(default); if (i == length(args)) stop("missing value of ", k, call. = FALSE); args[[i + 1L]] }
code_hash <- kl2gc_hash_files(KN_STUDY, kl2gc_code_files("score"))
if (identical(args, "--code-hash")) { cat(code_hash, "\n", sep = ""); quit(status = 0L) }
if (nzchar(Sys.getenv("KN_SUPERSEDE"))) stop("KN_SUPERSEDE is set: a label is never overwritten", call. = FALSE)
root <- sub("/+$", "", kl2g_abs(opt("--root", stop("usage: kn_l2d_gap_score_Ver2.R --root ROOT --tag uN ...", call. = FALSE)), KN_STUDY))
tag <- opt("--tag", "")
if (!grepl("^u[0-9]+$", tag)) stop("--tag must be u followed by digits", call. = FALSE)
if (!kl2g_label_ok(basename(root))) stop("ROOT must be a label folder l2d_gap_<date>", call. = FALSE)
tables <- kl2g_abs(opt("--tables", file.path(root, "tables")), KN_STUDY)

main <- function() {
  list_sha <- kl2gc_list_sha(KN_STUDY)
  units_hash <- kl2gc_hash_files(KN_STUDY, kl2gc_code_files("units"))
  decision_sha <- NULL
  df <- opt("--tao-decision")
  if (!is.null(df)) {
    df <- kl2g_abs(df, KN_STUDY)
    if (!file.exists(df) || !isTRUE(file.size(df) > 0)) kl2g_defect("the decision file is missing or empty")
    decision_sha <- kn_run2_sha256(df)
  }
  prior <- list.files(root, pattern = "^score_")
  if (length(prior)) kl2g_defect(paste("refused: the scorer runs once; this label has", paste(prior, collapse = ", ")))
  out <- file.path(root, paste0("score_", tag))
  man <- kl2g_read_plain(file.path(tables, "l2d_gap_manifest.tsv"))
  tf <- file.path(tables, "tasks_l2d_gap_units.tsv")
  k <- which(man$role == "output" & man$file == "tasks_l2d_gap_units.tsv")
  if (length(k) != 1L || !identical(kn_run2_sha256(tf), man$sha256[k])) kl2g_defect("the units table differs from the manifest of the tables")
  plan <- kl2g_read_table(tf)
  task_tables <- man[man$role == "output" & startsWith(man$file, "tasks_"), c("file", "sha256")]
  for (i in seq_len(nrow(task_tables))) {
    f <- file.path(tables, task_tables$file[i])
    if (!file.exists(f) || !identical(kn_run2_sha256(f), task_tables$sha256[i])) kl2g_defect(paste(task_tables$file[i], "differs from the manifest of the tables"))
  }

  outcomes <- data.frame(dataset_id = character(0), member = character(0), class = character(0), stringsAsFactors = FALSE)
  of <- opt("--outcomes")
  if (!is.null(of)) {
    outcomes <- kl2g_read_plain(kl2g_abs(of, KN_STUDY))
    if (!all(c("dataset_id", "member", "class") %in% names(outcomes))) kl2g_defect("the outcomes table needs dataset_id, member, class")
    if (!all(outcomes$class %in% KA4S$classes_final) || !all(outcomes$member %in% KL2G$members)) kl2g_defect("the outcomes table holds a class that is not final, or an unknown member")
    if (any(!(outcomes$dataset_id %in% plan$dataset_id))) kl2g_defect("the outcomes table names a data set that is not planned")
  }
  # every planned record: completed, or recorded as an outcome; every unit record present and made after its forecasts
  problems <- character(0); recs <- vector("list", nrow(plan))
  for (i in seq_len(nrow(plan))) {
    row <- as.list(plan[i, ])
    f <- file.path(root, paste0("units_", tag), row$rate_id, paste0(row$row_id, ".rds"))
    if (!(file.exists(f) && file.exists(paste0(f, ".run.tsv")))) { problems <- c(problems, "unit record missing"); next }
    run <- kn_run2_read_record(paste0(f, ".run.tsv"))
    if (!identical(kn_run2_record_value(run, "status"), "ok") || !identical(kn_run2_sha256(f), kn_run2_record_value(run, "result_sha256"))) { problems <- c(problems, "unit record not completed or changed"); next }
    r <- readRDS(f)
    if (!identical(r$dataset_id, row$dataset_id) || r$format != KL2G$format_units) kl2g_defect(paste("not the unit record of its place:", basename(f)))
    for (p in kl2gc_unit_problems(r, row, units_hash)) problems <- c(problems, paste("unit record of another code version or other sources, field:", p))
    for (j in which(!r$state$completed)) {
      m <- r$state$member[j]
      fc <- kn_run2_out_file(root, list(kind = "forecast", method = m, rate_id = row$rate_id, row_id = kl2g_row_id(row$dataset_id, m)))
      if (file.exists(paste0(fc, ".run.tsv"))) { problems <- c(problems, paste("forecast completed after the unit record:", m)); next }
      if (!any(outcomes$dataset_id == row$dataset_id & outcomes$member == m)) problems <- c(problems, paste("planned record neither completed nor recorded as an outcome:", m))
    }
    for (j in which(r$state$completed & r$state$member %in% KL2G$members)) {
      if (any(outcomes$dataset_id == row$dataset_id & outcomes$member == r$state$member[j])) kl2g_defect("an outcome is recorded for a record that completed")
    }
    recs[[i]] <- r
  }
  if (length(problems)) {
    cat("refused: the scorer does not run.\n"); t <- table(problems); for (n in names(t)) cat(sprintf("  %s: %d\n", n, t[[n]]))
    kl2g_defect(sprintf("refused: %d problem(s): a planned record is neither completed nor recorded as an outcome, or a unit record is missing, of another code version or from other sources", length(problems)))
  }
  # the failed share of each new member (S1)
  fx <- do.call(rbind, lapply(seq_along(recs), function(i) {
    s <- recs[[i]]$state
    do.call(rbind, lapply(KL2G$members, function(m) {
      j <- which(s$member == m)
      if (length(j) != 1L) kl2g_defect(paste("a unit record has no single state row of", m))
      data.frame(member = m, main_set = recs[[i]]$main_set, failed = !(isTRUE(s$completed[j]) && s$run_status[j] %in% c("ok", "partial")), stringsAsFactors = FALSE)
    }))
  }))
  failures <- kl2gc_failures(fx)
  kl2gc_print_failures(failures)
  over <- failures$member[failures$set == "all" & failures$above_5pct == "yes"]
  if (length(over) && is.null(decision_sha))
    kl2g_defect(sprintf("refused: more than 5%% failures over all planned data sets of: %s (PLAN_L2d_GAP section 6, point 3); a decision of Tao is needed (--tao-decision FILE)", paste(over, collapse = ", ")))
  cf <- kl2g_abs(opt("--cells", KL2G$truth_cells), KN_STUDY)
  if (!identical(kn_run2_sha256(cf), KL2G$truth_cells_sha256)) kl2g_defect("the cells file is not the one of Amendment 4's scorer (sha256)")
  cells <- kl2g_read_plain(cf)
  res <- kl2g_score(kl2g_wide(recs, cells))
  res$failures <- failures
  tmp <- paste0(out, ".partial")
  if (file.exists(tmp)) kl2g_defect(paste("refused:", tmp, "exists (an earlier score did not finish): look at it and move it aside"))
  dir.create(tmp)
  for (n in names(res)) kn_run2_write_tsv(res[[n]], file.path(tmp, paste0("gap_", n, ".tsv")))
  sheet <- c(sprintf("L2d-GAP score, %s", format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z")), sprintf("code hash %s", code_hash), sprintf("units table sha256 %s", man$sha256[k]),
             sprintf("cells file sha256 %s", KL2G$truth_cells_sha256), sprintf("data sets %d; units %d; counted units %d", nrow(plan), nrow(plan) * length(KL2GS$horizons), nrow(res$units)),
             sprintf("resamples of whole base landscapes %d, intervals %.0f%%; key L2G|boot|<set>|<reading>", KL2GS$n_boot, 100 * KL2GS$conf),
             sprintf("plan sha256 %s", KL2G$plan_sha256), sprintf("code list %s sha256 %s", KL2GC$list_file, list_sha), sprintf("unit code hash %s", units_hash),
             sprintf("task table %s sha256 %s", task_tables$file, task_tables$sha256),
             if (!is.null(decision_sha)) sprintf("Tao's decision file sha256 %s", decision_sha),
             sprintf("new member %s %s: %d of %d planned data sets failed, above 5%%: %s", failures$member, failures$set, failures$n_failed, failures$n_planned, failures$above_5pct),
             "No overall verdict and no count of wins is made.")
  writeLines(sheet, file.path(tmp, "gap_sheet.txt"))
  files <- list.files(tmp)
  kn_run2_write_tsv(data.frame(file = files, sha256 = vapply(file.path(tmp, files), kn_run2_sha256, ""), stringsAsFactors = FALSE), file.path(tmp, "gap_manifest.tsv"))
  if (!file.rename(tmp, out)) kl2g_defect("could not move the score folder into place")
  cat("score written to", out, "\n")
}

r <- tryCatch({ kl2g_guard(KN_STUDY); kn_split_guard_start(); main() }, error = function(e) e)
if (inherits(r, "error")) {
  code <- if (inherits(r, c("kn_sealed_split_read", "kn_sealed_read", "kn_outside_allowed_read"))) KR2$exit_guard else if (!is.null(r$exit)) r$exit else 1L
  message("kn_l2d_gap_score_Ver2: ", if (code == KR2$exit_guard) "GUARD REFUSAL (stop rule of PLAN 13): " else "", conditionMessage(r))
  quit(status = code)
}
