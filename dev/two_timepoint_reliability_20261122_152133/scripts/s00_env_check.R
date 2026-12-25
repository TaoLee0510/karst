# Step 00: record the environment (package path, DLL, versions, threads, OS,
# container, sessionInfo). Adapted from the OLD run's s0_env_check.R.
#   Rscript scripts/s00_env_check.R OUT_FILE
source(file.path(Sys.getenv("RUN_CODE", getwd()), "scripts", "common.R"))
out <- commandArgs(TRUE)[[1]]
load_paper_helpers()
`%||%` <- function(a, b) if (is.null(a)) b else a
pk <- function(p) tryCatch(list(version = as.character(utils::packageVersion(p)), path = find.package(p)),
                           error = function(e) list(version = NA, path = NA))
dll <- getLoadedDLLs()[["karst"]][["path"]]
info <- list(
  time = format(Sys.time(), tz = "America/New_York", usetz = TRUE),
  host = Sys.info()[["nodename"]], os = utils::sessionInfo()$running, R = R.version.string,
  container = Sys.getenv("APPTAINER_CONTAINER", Sys.getenv("SINGULARITY_CONTAINER", "none")),
  threads = Sys.getenv(c("OMP_NUM_THREADS", "OPENBLAS_NUM_THREADS", "MKL_NUM_THREADS")),
  karst = pk("karst"), karst_dll = dll, karst_dll_md5 = unname(tools::md5sum(dll)),
  TMB = pk("TMB"), alfakR = pk("alfakR"), fields = pk("fields"), Rcpp = pk("Rcpp"),
  libPaths = .libPaths(),
  snapshot_sparse_joint_md5 = unname(tools::md5sum(file.path(snap, "pkg", "R", "sparse-joint.R"))),
  session = utils::capture.output(utils::sessionInfo()))
save_rds_atomic(info, out)
cat("time:", info$time, "\nhost:", info$host, "\nos:", info$os, "\nR:", info$R, "\ncontainer:", info$container,
    "\nthreads:", paste(names(info$threads), info$threads, sep = "=", collapse = " "),
    "\nkarst:", info$karst$version, info$karst$path, "\nkarst DLL:", info$karst_dll, info$karst_dll_md5,
    "\nTMB:", info$TMB$version, info$TMB$path, "\nalfakR:", info$alfakR$version, info$alfakR$path,
    "\nfields:", info$fields$version, "\nRcpp:", info$Rcpp$version, "\n")
