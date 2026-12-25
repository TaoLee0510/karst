# Builds the study's own rvsim library (new code) into LIBRARY (default: <study>/build/lib_rvsim_kn).
#   Rscript landscape/code/build_lib.R [LIBRARY] [HOME]
# HOME = the folder with sim/ and env/src (default landscape/code; landscape/code/orig builds the
# review round's unmodified code for check K1). Never touches benchmark_rc's library.
# Location-independent: the folder of this script is found from --file; the study folder is
# KN_STUDY if set, else two levels above landscape/code. Works on the Mac and on the HPC.
local({
  file_arg <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  here <- dirname(normalizePath(file_arg, mustWork = TRUE))                    # .../landscape/code
  if (!nzchar(Sys.getenv("KN_STUDY", ""))) Sys.setenv(KN_STUDY = dirname(dirname(here)))
  assign("KN_HERE", here, envir = globalenv())
})
args <- commandArgs(trailingOnly = TRUE)
lib <- if (length(args) >= 1L) args[[1L]] else file.path(Sys.getenv("KN_STUDY"), "build", "lib_rvsim_kn")
dir.create(lib, recursive = TRUE, showWarnings = FALSE)
Sys.setenv(KN_ALLOW = paste(c(Sys.getenv("KN_ALLOW", ""), normalizePath(lib)), collapse = ":"))   # the library may lie outside the study
source(file.path(KN_HERE, "kn_launch.R"))
if (length(args) >= 2L) Sys.setenv(ROUND_HOME = args[[2L]])
# build_rvsim.R reads commandArgs(trailingOnly = TRUE)[[1]] as the library
commandArgs <- function(trailingOnly = FALSE) if (trailingOnly) lib else base::commandArgs(trailingOnly)
source(file.path(Sys.getenv("ROUND_HOME"), "sim", "build_rvsim.R"))
