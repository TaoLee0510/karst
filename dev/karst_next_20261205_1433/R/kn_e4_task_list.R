# kn_e4_task_list.R -- the task numbers of an E4 attribution forecast table, counted through the split guard (step E4; fix
# round 1, F2: rule 3 and COMMON's addition of 2026-12-12 00:44, no plain count of a table with a `split` column).
#   Rscript R/kn_e4_task_list.R TABLE     prints "n_rows <n>" and "all <task list>" of the table's development rows
# hpc/e4_submit.sh forecast uses it when no --list is given. Reads the table only (kn_split_guard_start, rule 1 last setup step).
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) kn_guard first
suppressPackageStartupMessages(library(digest))                                    # (2) packages and sources
source(file.path(KN_STUDY, "R", "kn_split_guard.R"))
source(file.path(KN_STUDY, "R", "kn_run2_lib.R"))
a <- commandArgs(trailingOnly = TRUE)
if (length(a) != 1L) stop("usage: kn_e4_task_list.R TABLE", call. = FALSE)
table_file <- if (grepl("^/", a[[1L]])) a[[1L]] else file.path(KN_STUDY, a[[1L]])
tab <- kn_split_guard_start(table_file); kn_run2_assert_guard()                   # (3) LAST setup step
if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)
if (!nrow(tab)) { message("no development row in ", basename(table_file)); quit(status = 1L) }
if (anyNA(tab$task) || anyDuplicated(tab$task)) { message("the task numbers of ", basename(table_file), " are missing or repeated"); quit(status = 1L) }
cat("n_rows ", nrow(tab), "\nall ", kn_run2_compress(sort(as.integer(tab$task))), "\n", sep = "")
