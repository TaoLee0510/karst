# L2D-M1 S4_fix (step M1.16, brief L2D_M1.S4_fix): fake-sacct test of hpc/l2d_m1_sacct_table_Ver2.sh (finding S2-a: the label is matched exactly, so l2d_m1c_X does not take the jobs of l2d_m1c_Xb).
#   Rscript R/tests/test_kn_l2d_m1_sacct_table_Ver2.R
# Writes only under tempdir(). A fake `sacct` on PATH records the job ids it is asked for and prints one allocation row and one .batch row per id.
args <- commandArgs(FALSE); this <- sub("^--file=", "", grep("^--file=", args, value = TRUE)[1L]); study <- normalizePath(file.path(dirname(this), "..", ".."))
scratch <- file.path(tempdir(), "test_scratch_sacct_v2"); dir.create(scratch, recursive = TRUE)
n_ok <- 0L; fails <- 0L
ok <- function(cond, msg) { if (isTRUE(cond)) { n_ok <<- n_ok + 1L; cat("PASS", msg, "\n") } else { fails <<- fails + 1L; cat("FAIL", msg, "\n") } }
run_one <- function(script, name, label, extra_args = character(0)) {
  d <- file.path(scratch, name); dir.create(file.path(d, "bin"), recursive = TRUE); dir.create(file.path(d, "log", "L2d_m1"), recursive = TRUE)
  file.copy(file.path(study, "hpc", script), file.path(d, script))
  writeLines(c("#!/bin/bash", "ids=\"\"; while [[ $# -gt 0 ]]; do if [[ \"$1\" == -j ]]; then ids=\"$2\"; shift 2; else shift; fi; done",
               "printf '%s\\n' \"${ids}\" > \"$(dirname \"$0\")/../sacct_ids.txt\"",
               "for id in ${ids//,/ }; do",
               "  case \"${id}\" in 100|200|300) nm=kn2_l2d_m1_score ;; *) nm=submit_hourly_add_hours ;; esac",
               "  echo \"${id}|${nm}|COMPLETED|3600|3600|01:00:00|\"; echo \"${id}.batch|batch|COMPLETED|3600|3600|01:00:00|1048576K\"",
               "done"), file.path(d, "bin", "sacct")); Sys.chmod(file.path(d, "bin", "sacct"), "0755")
  tab <- function(...) paste(c(...), collapse = "\t")
  writeLines(c(tab("100", "2026-12-20T10:00:00", "job", "kn2_l2d_m1_score", "hpc/l2d_m1_score_job_Ver6.sh", "stage core", "label l2d_m1c_X", "mem 64G", "time 06:00:00"),
               tab("101", "2026-12-20T10:00:01", "monitor", "of 100", "time 3-00:00:00"),
               tab("200", "2026-12-20T11:00:00", "job", "kn2_l2d_m1_score", "hpc/l2d_m1_score_job_Ver6.sh", "stage core", "label l2d_m1c_Xb", "mem 64G", "time 06:00:00"),
               tab("201", "2026-12-20T11:00:01", "monitor", "of 200", "time 3-00:00:00"),
               tab("300", "2026-12-20T12:00:00", "job", "kn2_l2d_m1_score", "hpc/l2d_m1_score_job_Ver6.sh", "stage core", "label l2d_m1c_X", "mem 64G", "time 06:00:00")), file.path(d, "log", "L2d_m1", "jobs.tsv"))
  out <- file.path(d, "out.tsv")
  r <- suppressWarnings(system2("bash", c(shQuote(file.path(d, script)), "--label", label, "--out", shQuote(out), "--jobs", shQuote(file.path(d, "log", "L2d_m1", "jobs.tsv")), extra_args), stdout = TRUE, stderr = TRUE,
                                env = c(paste0("PATH=", file.path(d, "bin"), ":", Sys.getenv("PATH")))))
  list(status = if (is.null(attr(r, "status"))) 0L else attr(r, "status"), out = r, ids = if (file.exists(file.path(d, "sacct_ids.txt"))) readLines(file.path(d, "sacct_ids.txt")) else NA_character_,
       tab = if (file.exists(out)) read.delim(out, stringsAsFactors = FALSE) else NULL)
}
sc <- "l2d_m1_sacct_table_Ver2.sh"
ok(system2("bash", c("-n", shQuote(file.path(study, "hpc", sc)))) == 0L, "bash -n: the script is valid")
# the case the audit showed: label X and label Xb
rX <- run_one(sc, "X", "l2d_m1c_X")
ok(rX$status == 0L && identical(rX$ids, "100,101,300"), sprintf("label l2d_m1c_X asks sacct for jobs 100, 101 (its monitor) and 300 only, not for 200/201 of l2d_m1c_Xb (asked: %s)", rX$ids))
ok(!is.null(rX$tab) && rX$tab$tasks[rX$tab$kind == "scoring"] == 2L && rX$tab$tasks[rX$tab$kind == "monitors_add_hours"] == 1L, "the table of l2d_m1c_X: 2 scoring tasks, 1 monitor task")
rXb <- run_one(sc, "Xb", "l2d_m1c_Xb")
ok(rXb$status == 0L && identical(rXb$ids, "200,201"), sprintf("label l2d_m1c_Xb asks for jobs 200 and 201 (asked: %s)", rXb$ids))
ok(!is.null(rXb$tab) && rXb$tab$tasks[rXb$tab$kind == "scoring"] == 1L, "the table of l2d_m1c_Xb: 1 scoring task")
# control: the original script (kept unchanged) shows the defect
rold <- run_one("l2d_m1_sacct_table.sh", "old", "l2d_m1c_X")
ok(rold$status == 0L && grepl("200", rold$ids, fixed = TRUE), sprintf("(control) the unchanged hpc/l2d_m1_sacct_table.sh takes job 200 of l2d_m1c_Xb under l2d_m1c_X (asked: %s)", rold$ids))
# a label with no job of its own is refused (no prefix hit)
rnone <- run_one(sc, "none", "l2d_m1c_")
ok(rnone$status != 0L, "a label that only prefixes others (l2d_m1c_) is refused by the label rule")
rno2 <- run_one(sc, "none2", "l2d_m1c_Y")
ok(rno2$status != 0L && any(grepl("no job of", rno2$out, fixed = TRUE)), "a label with no job of its own (l2d_m1c_Y) is refused: no job of the label")
rl <- readLines(file.path(study, "hpc", sc)); ok(!any(grepl("\\\\\\s*$", rl)) && any(grepl("L2D-M1 S4_fix", rl, fixed = TRUE)), "no line ends in a backslash; the change is marked")
cat(sprintf("\n%d passed, %d failed\n", n_ok, fails))
quit(status = if (fails) 1L else 0L)
