# kn_d4b_make_tasks.R -- the task table of the O-L1b fit array (step 1.9) and the pilot list (step 1.8) of PLAN_Ver6 11.4
# (design/D1b_OL1B.md 5; ruling 2 of log/D2b_A.md). Written in step 1.5, audited in 1.6, run in 1.7 (on the HPC by
# hpc/d4b_job_submit.sh tasks, a compute-node job).
#
#   Rscript R/kn_d4b_make_tasks.R [--out DIR] [--check-only]
#
# Reads design/tables/datasets.tsv through kn_split_guard_start() (development rows only, rule 3) and
# design/tables/populations.tsv through kn_dev_rows() (the generating rate, kn_run2_join_rates). Nothing else.
# Writes, in DIR (default <KN_OUT>/run2/tables, beside RUN-2's tables; other names), only when every check passes:
#   tasks_d4b_fit_ol1b.tsv      O-L1b and O-L1b+B7b, oracle arm (r1 "both"), on the 2,340 two-time-point development data sets
#                               of chr, ctx, iso at lit1-3 and r1: 4,680 rows in RUN-2's row format (R/kn_run2_task.R reads it)
#   d4b_pilot_tasks.tsv         the pilot's rows (task numbers of the table above; kd4b_pilot: 2 data sets per group x rate x
#                               generator, both variants = 96 fits) and d4b_pilot_cells.tsv (the cells, their sizes, seed keys)
#   d4b_pilot_list.txt          the pilot's task numbers, compressed (hpc/run2_submit.sh --pilot --array LIST)
#   d4b_tasks_counts.tsv        counts by kind, purpose, method, arm, variant, rate
#   d4b_tasks_check.tsv         every count of note 5 and the row-format checks (PASS / FAIL)
#   d4b_tasks_manifest.tsv      sha256 of the inputs, the code and the outputs (hpc/run2_submit.sh --manifest compares the table)
# Exit 1 (nothing written but the check) when a check fails: the table must have exactly 4,680 rows (note 5).
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) kn_guard first
suppressPackageStartupMessages(library(digest))                                    # (2) packages and sources
source(file.path(KN_STUDY, "R", "kn_split_guard.R"))
source(file.path(KN_STUDY, "R", "kn_run2_lib.R"))
source(file.path(KN_STUDY, "R", "kn_measures.R"))                                  # km_group_of (D1 4)
source(file.path(KN_STUDY, "R", "kn_d4b_tasks_lib.R"))
a <- commandArgs(trailingOnly = TRUE)
out_dir <- if ("--out" %in% a) a[match("--out", a) + 1L] else file.path(KN_OUT, "run2", "tables")
check_only <- "--check-only" %in% a
tdir <- file.path(KN_STUDY, "design", "tables")
ds <- kn_split_guard_start(file.path(tdir, "datasets.tsv")); kn_run2_assert_guard()                         # (3) LAST setup step
if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)   # rule 2
kn_run2_assert_guard()
pops <- kn_dev_rows(utils::read.delim(file.path(tdir, "populations.tsv"), stringsAsFactors = FALSE))        # rule 3
ds <- kn_run2_join_rates(ds, pops)

tab <- kd4b_task_table(ds)
chk <- kd4b_task_check(tab)
pilot <- kd4b_pilot(tab)
pcells <- attr(pilot, "cells"); attr(pilot, "cells") <- NULL
chk <- rbind(chk, data.frame(item = c("pilot fits (both variants of 2 data sets per group x rate x generator)", "pilot rows that are rows of the table"),
                             plan = c(2L * KD4BK$pilot_per_cell * nrow(pcells), nrow(pilot)),
                             table = c(nrow(pilot), sum(pilot$row_id %in% tab$row_id & pilot$task %in% tab$task)), status = NA_character_,
                             stringsAsFactors = FALSE))
chk$status[is.na(chk$status)] <- ifelse(chk$plan[is.na(chk$status)] == chk$table[is.na(chk$status)], "PASS", "FAIL")
print(chk, row.names = FALSE)
fail <- any(chk$status == "FAIL")
if (!check_only) {
  dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
  f_chk <- file.path(out_dir, "d4b_tasks_check.tsv")
  kn_run2_write_tsv(chk, f_chk)
  if (fail) { cat("FAIL: a count of design/D1b_OL1B.md 5 or a row-format check is not met; no task table written\n"); quit(status = 1L) }
  outs <- c(table = "tasks_d4b_fit_ol1b.tsv", pilot = "d4b_pilot_tasks.tsv", pcells = "d4b_pilot_cells.tsv", counts = "d4b_tasks_counts.tsv")
  kn_run2_write_tsv(tab, file.path(out_dir, outs[["table"]]))
  kn_run2_write_tsv(pilot[, c("task", "row_id", "dataset_id", "condition_id", "rate_id", "generator", "variant", "split")], file.path(out_dir, outs[["pilot"]]))
  kn_run2_write_tsv(pcells, file.path(out_dir, outs[["pcells"]]))
  kn_run2_write_tsv(kn_run2_counts(tab), file.path(out_dir, outs[["counts"]]))
  writeLines(kn_run2_compress(pilot$task), file.path(out_dir, "d4b_pilot_list.txt"))
  ins <- c(file.path(tdir, c("datasets.tsv", "populations.tsv")),
           file.path(KN_STUDY, "R", c("kn_d4b_make_tasks.R", "kn_d4b_tasks_lib.R", "kn_run2_lib.R", "kn_measures.R", "kn_split_guard.R")))
  of <- file.path(out_dir, c(outs, "d4b_pilot_list.txt", "d4b_tasks_check.tsv"))
  mf <- data.frame(role = c(rep("input", length(ins)), rep("output", length(of))),
                   file = sub(paste0("^", KN_STUDY, "/"), "", c(ins, of)),
                   sha256 = vapply(c(ins, of), kn_run2_sha256, ""), stringsAsFactors = FALSE)
  kn_run2_write_tsv(mf, file.path(out_dir, "d4b_tasks_manifest.tsv"))
  print(mf, row.names = FALSE)
}
if (fail) { cat("FAIL: a count of design/D1b_OL1B.md 5 or a row-format check is not met\n"); quit(status = 1L) }
cat(sprintf("O-L1b task table: %d fits (%d main, %d r1) on %d data sets; pilot %d fits, tasks %s\n", nrow(tab), sum(tab$rate_id != "r1"),
            sum(tab$rate_id == "r1"), length(unique(tab$dataset_id)), nrow(pilot), kn_run2_compress(pilot$task)))
