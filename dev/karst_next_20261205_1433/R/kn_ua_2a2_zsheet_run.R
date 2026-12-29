# kn_ua_2a2_zsheet_run.R -- starts the check sheet of branch 1 (stage 2A-2, spec design/D_UA_STAGE2A2_r4.md 2.2) from the frozen functions of code_set_ua_2a2_AB_Ver2.txt. Written by main, 2026-12-26.
# Why: R/kn_ua_2a2_zsheet_Ver2.R as a script does not source the file that defines kub22_reused_sha() (R/kn_ua_2a2_tables_Ver2.R), so job 25962407 stopped before it read a bundle. Nothing is
# computed here. The two frozen files are checked against the code list and sourced; their own script parts do not run, because this file has another name. The rest is the script part of
# R/kn_ua_2a2_zsheet_Ver2.R, word for word but for its name.
#
#   Rscript R/kn_ua_2a2_zsheet_run.R --root ROOT       ROOT = <study>/results_hpc/ua/ua_s2a2_<date>
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
suppressPackageStartupMessages(library(digest))
source(file.path(KN_STUDY, "R", "kn_ua_2a2_b_lib_Ver2.R"))
kub22_load(KN_STUDY, "zsheet")
if (!identical(kub22_sha(file.path(KN_STUDY, KUB22$zsheet_file)), KUB22$zsheet_sha256)) stop("a sourced file differs from its pinned sha256: ", KUB22$zsheet_file, call. = FALSE)
source(file.path(KN_STUDY, KUB22$zsheet_file))
kn_run_files <- c("R/kn_ua_2a2_tables_Ver2.R", "R/kn_ua_2a2_zsheet_Ver2.R")
kub22_check_list(KN_STUDY, kn_run_files)
for (f in kn_run_files) source(file.path(KN_STUDY, f))
args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 2L || args[[1L]] != "--root") stop("usage: kn_ua_2a2_zsheet_run.R --root ROOT", call. = FALSE)
r <- tryCatch({
  root <- kub22_root(KN_STUDY, args[[2L]])
  kub22_guard_on(KN_STUDY)
  kn_split_guard_start()                                   # the split guard is on before the first record is read
  kub22_zsheet(KN_STUDY, root)
}, error = function(e) e)
if (inherits(r, "error")) {
  code <- if (inherits(r, c("kn_sealed_split_read", "kn_sealed_read", "kn_outside_allowed_read"))) KR2$exit_guard else if (!is.null(r$exit)) r$exit else 1L
  message("kn_ua_2a2_zsheet_run: ", if (code == KR2$exit_guard) "GUARD REFUSAL (stop rule of PLAN 13): " else "", conditionMessage(r))
  quit(status = code)
}
