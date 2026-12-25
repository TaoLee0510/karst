# kn_boot_guard.R -- first lines of EVERY launch script of this study (GUARD_USAGE.md rule 2): the strict guard.
#   source(file.path(<study>/R/kn_boot_guard.R))   (the script finds <study> from KN_STUDY, its own --file= path, or the cwd)
# Installs kn_guard_install(strict = TRUE) with the allowed roots: the study, KN_OUT, RVSIM_LIB, /proc/self and
# KN_EXTRA_ALLOWED (':'-separated; used by the K1 pick and the K1 compare on the HPC). Sets the generator kind.
# Nothing is created here. kn_task_common.R (the runners) calls this first, then loads the simulators.
local({
  study <- Sys.getenv("KN_STUDY", "")
  if (!nzchar(study)) {
    here <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
    cand <- if (!is.na(here) && nzchar(here)) normalizePath(file.path(dirname(here), ".."), mustWork = FALSE) else ""
    study <- if (nzchar(cand) && file.exists(file.path(cand, "R", "kn_guard.R"))) cand else normalizePath(".")
  }
  study <- normalizePath(study, mustWork = TRUE)
  if (!file.exists(file.path(study, "R", "kn_guard.R"))) stop("not the study folder: ", study, call. = FALSE)
  out <- Sys.getenv("KN_OUT", file.path(study, "results_local"))
  lib <- Sys.getenv("RVSIM_LIB", file.path(study, "build", "lib_rvsim_kn"))
  assign("KN_STUDY", study, envir = globalenv())
  assign("KN_OUT", if (dir.exists(out)) normalizePath(out) else out, envir = globalenv())
  Sys.setenv(KN_STUDY = study, KN_OUT = get("KN_OUT", globalenv()), RVSIM_LIB = lib)
  source(file.path(study, "R", "kn_guard.R"))
  extra <- strsplit(Sys.getenv("KN_EXTRA_ALLOWED", ""), ":", fixed = TRUE)[[1L]]
  assign("KN_ALLOWED", c(study, get("KN_OUT", globalenv()), lib, "/proc/self", extra[nzchar(extra)]), envir = globalenv())
  kn_guard_install(sealed = file.path(study, "isolation", "SEALED.tsv"), allowed = get("KN_ALLOWED", globalenv()), strict = TRUE)
})
suppressWarnings(RNGkind("Mersenne-Twister", "Inversion", "Rejection"))
