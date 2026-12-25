# kn_d5t_tie_check.R -- the pre-submission check of the ledger tie for the D8 tables (fix round 1 of D5-tab, finding A2 of
# log/D5_TAB_A.md; log/D7.md F9; design/D5_L2.md 7.4: no D8 fit before the ledger rows of tau and nu). Run by
# hpc/d5_submit_Ver2.sh before every pilot or array of the three D8 tables (tasks_d5_d8.tsv, tasks_d5_d8_ref.tsv,
# tasks_d5_modes_forms.tsv); seconds, one core (as the code-hash and chunk checks of the submitters).
#
#   Rscript R/kn_d5t_tie_check.R TDIR
#     TDIR  the folder of the D8 task tables and of d5_tables_manifest_d8.tsv (absolute or relative to KN_STUDY)
#
# Exit 0 and "TIE CHECK PASS" only when: the frozen calibration exists; the ledger tie holds (R/kn_d5t_tie_lib.R
# kd5t_tie_problems); and d5_tables_manifest_d8.tsv names R/kn_d5_make_tables_Ver2.R, the tie file with its sha256 now, the
# frozen calibration with its sha256 now, and the three D8 tables as outputs with their sha256 now (kd5t_d8_manifest_problems).
# Else every reason and exit 1. Reads the manifest, the tie, the frozen calibration and the ledger (text; no split column) and
# hashes the three tables (sha256 only; no row is read). KN_D5T_ROOT (tests only; refused inside a Slurm job).
# Setup (rule 1): kn_guard_install first, packages and sources, kn_split_guard_start() LAST; rule 2 before the reads.
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) kn_guard first
suppressPackageStartupMessages(library(digest))                                    # (2) packages and sources
source(file.path(KN_STUDY, "R", "kn_split_guard.R"))
source(file.path(KN_STUDY, "R", "kn_run2_lib.R"))
source(file.path(KN_STUDY, "R", "kn_e2_lib.R"))                                    # kn_e2_defect (kn_d5_frozen)
source(file.path(KN_STUDY, "R", "kn_d2_lib.R"))                                    # kn_d2_file_sha256 (kn_d5_frozen)
source(file.path(KN_STUDY, "R", "kn_d5_lib.R"))                                    # KD5, kn_d5_frozen
source(file.path(KN_STUDY, "R", "kn_d5t_tie_lib.R"))
a <- commandArgs(trailingOnly = TRUE)
if (length(a) != 1L) stop("usage: kn_d5t_tie_check.R TDIR", call. = FALSE)
tdir <- if (grepl("^/", a[[1L]])) a[[1L]] else file.path(KN_STUDY, a[[1L]])
root <- kd5t_root(KN_STUDY)
kn_split_guard_start(); kn_run2_assert_guard()                                     # (3) last setup step (rule 1)
if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)
fail <- function(p) { for (x in p) cat("TIE CHECK REFUSED:", x, "\n"); cat("TIE CHECK FAIL\n"); quit(status = 1L) }
kn_run2_assert_guard()                                                             # rule 2, before the reads
fz <- kn_d5_frozen(study = root)
if (is.null(fz)) fail("no frozen calibration: the D8 tables and fits come after the freeze")
p <- kd5t_tie_problems(root)
if (length(p)) fail(p)
tie_sha <- digest::digest(file = file.path(root, KD5TIE$file), algo = "sha256")
mfile <- file.path(tdir, "d5_tables_manifest_d8.tsv")
if (!file.exists(mfile)) fail(paste("no manifest", mfile))
mf <- utils::read.delim(mfile, stringsAsFactors = FALSE, colClasses = "character", quote = "", comment.char = "")
tabs <- file.path(tdir, c("tasks_d5_d8.tsv", "tasks_d5_d8_ref.tsv", "tasks_d5_modes_forms.tsv"))
if (!all(file.exists(tabs))) fail(paste("missing:", paste(basename(tabs)[!file.exists(tabs)], collapse = ", ")))
p <- kd5t_d8_manifest_problems(mf, tie_sha, fz$sha256, stats::setNames(vapply(tabs, kn_run2_sha256, ""), basename(tabs)))
if (length(p)) fail(p)
cat(sprintf("ledger tie %s (sha256 %s) holds for the frozen calibration (sha256 %s); the D8 tables are the Ver2 maker's under it\n", KD5TIE$file, tie_sha, fz$sha256))
cat("TIE CHECK PASS\n")
quit(status = 0L)
