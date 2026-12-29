# kn_ua_s2b_trial_old.R -- a trial of check A2 of stage 2B by main, before the code is fixed: loads the scorer, which R/kn_ua_s2b_check_old.R (first copy) forgets, and calls its function. Pilot records only,
# read only. Its result does not count as A2: the check is made again with the final code. Prints counts and states only.
#   Rscript R/kn_ua_s2b_trial_old.R S2A_ROOT S2A2_ROOT TAG KEYS OUT
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
suppressPackageStartupMessages(library(digest))
if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
source(file.path(KN_STUDY, "R", "kn_ua_s2b_lib.R"))
kua2b_load(KN_STUDY)
for (f in c("kn_ua_s2b_score.R", "kn_ua_s2b_check_old.R")) sys.source(file.path(KN_STUDY, "R", f), globalenv())
a <- commandArgs(trailingOnly = TRUE)
stopifnot(length(a) == 5L)
kua2b_code_check(KN_STUDY); kub22_guard_on(KN_STUDY); kn_split_guard_start()
kua2b_check_old(KN_STUDY, kl2g_abs(a[1L], KN_STUDY), kl2g_abs(a[2L], KN_STUDY), a[3L], a[4L], kl2g_abs(a[5L], KN_STUDY))
