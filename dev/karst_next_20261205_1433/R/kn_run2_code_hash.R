# kn_run2_code_hash.R -- prints the code hash of one array (step RUN-2): runner, method plug-in and library (R/kn_run2_lib.R 8b).
#   Rscript R/kn_run2_code_hash.R KIND METHOD PLUGINS      (KIND fit | forecast; KIND truth: METHOD and PLUGINS are "-")
# Line 1: the combined hash that hpc/run2_submit.sh exports as KN_CODE_HASH; lines 2-4: runner, method and library hashes;
# then one line "code_file <path relative to the study>" per code file of the plug-in (E3 F3: hpc/run2_submit.sh puts them
# into both static checks). The library hash is taken under the R_LIBS the caller sets (hpc/run2_submit.sh passes the
# --lib paths, as the tasks get them), so that it is the library the tasks load (D2 log 7).
# For KIND truth the hash is the one R/kn_run2_truth.R computes (simulators, landscape code, guards, truth code).
# Hashes code files only; reads no population, data set, fit or forecast.
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
a <- commandArgs(trailingOnly = TRUE)
if (length(a) != 3L) stop("usage: kn_run2_code_hash.R KIND METHOD PLUGINS", call. = FALSE)
if (a[[1L]] == "truth") {
  source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_task_common.R"))
  source(file.path(KN_STUDY, "R", "kn_run2_lib.R"))
  tf <- file.path(KN_STUDY, "R", c("kn_run2_truth.R", "kn_run2_truth_lib.R", "kn_run2_lib.R", "kn_measures.R", "kn_split_guard.R"))
  h <- kn_run2_sha_text(c(kn_code_hash(file.path(KN_STUDY, "R", "kn_run2_truth.R")), vapply(tf, function(f) digest::digest(file = f, algo = "sha256"), "")))
  cat(h, "\n", sep = "")
} else {
  source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
  suppressPackageStartupMessages(library(digest))
  source(file.path(KN_STUDY, "R", "kn_run2_lib.R"))
  Sys.setenv(KN_RUN2_KIND = a[[1L]], KN_RUN2_METHOD = a[[2L]])                   # as in the task (a plug-in file may read them)
  source(kn_run2_abs(a[[3L]], KN_STUDY))
  pl <- kn_run2_plugin(a[[1L]], a[[2L]])
  h <- kn_run2_code_hashes(pl, a[[3L]], KN_STUDY)
  cat(h$combined, "\n", "runner ", h$runner, "\n", "method ", h$method, "\n", "library ", h$library, "\n", sep = "")
  cf <- unique(sub(paste0("^", KN_STUDY, "/"), "", normalizePath(kn_run2_abs(pl$code_files, KN_STUDY), mustWork = TRUE)))
  if (length(cf)) cat(paste0("code_file ", cf, "\n"), sep = "")
}
