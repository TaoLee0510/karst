# First lines of every C2 launch script: the study folder, ROUND_HOME (landscape/code), the guard.
# Location-independent: the study folder is KN_STUDY (environment variable) if set, otherwise two
# levels above the folder of this file (study/landscape/code/kn_launch.R). Scripts that source this
# file by a path must set KN_STUDY first or source it by a path under the study.
local({
  study <- Sys.getenv("KN_STUDY", "")
  if (!nzchar(study)) {
    of <- NULL
    for (f in sys.frames()) if (!is.null(f$ofile)) of <- f$ofile   # the file being source()d
    if (is.null(of)) stop("Set KN_STUDY to the study folder (the folder that holds landscape/ and isolation/).", call. = FALSE)
    study <- dirname(dirname(dirname(normalizePath(of, mustWork = TRUE))))
  }
  study <- normalizePath(study, mustWork = TRUE)
  assign("KN_STUDY", study, envir = globalenv())
  assign("KN_CODE", file.path(study, "landscape", "code"), envir = globalenv())
  Sys.setenv(ROUND_HOME = file.path(study, "landscape", "code"), KN_STUDY = study)
  source(file.path(study, "R", "kn_guard.R"))
  extra <- strsplit(Sys.getenv("KN_ALLOW", ""), ":", fixed = TRUE)[[1L]]   # more allowed roots (for example a library folder outside the study)
  repo_code <- file.path(dirname(dirname(study)), "benchmark", "benchmark_rc", "Code")   # only if the study sits in dev/ of the repository
  kn_guard_install(sealed = file.path(study, "isolation", "SEALED.tsv"),
                   allowed = c(study, if (dir.exists(repo_code)) repo_code, extra))
})
