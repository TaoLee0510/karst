# Stage 0: record the environment the run uses (package path, DLL, versions,
# sessionInfo, hashes of the installed DLL and of the sources it was built from).
#   Rscript scripts/s0_env_check.R OUT_FILE
source(file.path(Sys.getenv("RUN_CODE", getwd()), "scripts", "common.R"))
out <- commandArgs(TRUE)[[1]]
load_paper_helpers()
pk <- function(p) tryCatch(list(version = as.character(utils::packageVersion(p)), path = find.package(p),
                                sha = utils::packageDescription(p)$RemoteSha %||% NA_character_),
                           error = function(e) list(version = NA, path = NA, sha = NA))
`%||%` <- function(a, b) if (is.null(a)) b else a
dll <- getLoadedDLLs()[["karst"]][["path"]]
info <- list(
  time = format(Sys.time(), tz = "America/New_York", usetz = TRUE),
  host = Sys.info()[["nodename"]],
  karst = pk("karst"), karst_dll = dll, karst_dll_md5 = unname(tools::md5sum(dll)),
  TMB = pk("TMB"), alfakR = pk("alfakR"), fields = pk("fields"), Rcpp = pk("Rcpp"),
  libPaths = .libPaths(),
  snapshot_sparse_joint_md5 = unname(tools::md5sum(file.path(snap, "pkg", "R", "sparse-joint.R"))),
  as_alfak_formals = names(formals(karst::as_alfak)),
  fit_sparse_joint_defaults = formals(karst::fit_sparse_joint)[c("birth_rate", "initial_state", "min_cn", "beta", "dt")],
  alfakR_record_interval = if (requireNamespace("alfakR", quietly = TRUE))
    deparse(alfakR:::resolve_abm_record_interval) else NA,
  session = utils::capture.output(utils::sessionInfo())
)
save_rds_atomic(info, out)
str(info[c("time", "host", "karst", "karst_dll", "TMB", "alfakR")])
cat(info$alfakR_record_interval, sep = "\n")
print(info$fit_sparse_joint_defaults)
cat(info$as_alfak_formals, "\n")
