# Step 00 (run p1_fixed_propagation): what this process actually loads. karst (path, version, DLL and its
# sha256, the snapshot DESCRIPTION), alfakR (path, version, RemoteSha, DLL and
# sha256, hashes of the ABM and Kriging functions the run calls), TMB, fields,
# Rcpp, R and the platform. Also the image file hash when run on RED.
#   Rscript scripts/s00_env_check.R OUT.tsv
source(file.path(Sys.getenv("RUN_CODE", getwd()), "scripts", "common.R"))
out <- commandArgs(TRUE)[[1]]
suppressPackageStartupMessages({ library(alfakR) })
sha <- function(f) if (length(f) == 1 && file.exists(f)) unname(digest_file(f)) else NA_character_
digest_file <- function(f) {
  r <- tryCatch(system2("sha256sum", f, stdout = TRUE), error = function(e) character(0), warning = function(w) character(0))
  if (!length(r)) r <- tryCatch(system2("shasum", c("-a", "256", f), stdout = TRUE), error = function(e) NA_character_)
  sub(" .*$", "", r[[1]])
}
fn_hash <- function(ns, f) obj_hash(paste(deparse(get(f, envir = asNamespace(ns))), collapse = "\n"))
dll_path <- function(p) { d <- getLoadedDLLs()[[p]]; if (is.null(d)) NA_character_ else d[["path"]] }
pd <- function(p, f) { v <- utils::packageDescription(p)[[f]]; if (is.null(v)) NA_character_ else as.character(v) }
rows <- list(
  c("R", R.version.string), c("platform", R.version$platform), c("host", Sys.info()[["nodename"]]),
  c("karst_path", normalizePath(find.package("karst"))), c("karst_version", as.character(packageVersion("karst"))),
  c("karst_dll", dll_path("karst")), c("karst_dll_sha256", sha(dll_path("karst"))),
  c("karst_description_sha256", sha(file.path(find.package("karst"), "DESCRIPTION"))),
  c("alfakR_path", normalizePath(find.package("alfakR"))), c("alfakR_version", as.character(packageVersion("alfakR"))),
  c("alfakR_RemoteSha", pd("alfakR", "RemoteSha")), c("alfakR_GithubSHA1", pd("alfakR", "GithubSHA1")),
  c("alfakR_Packaged", pd("alfakR", "Packaged")), c("alfakR_Built", pd("alfakR", "Built")),
  c("alfakR_dll", dll_path("alfakR")), c("alfakR_dll_sha256", sha(dll_path("alfakR"))),
  c("alfakR_alfak_formals", paste(names(formals(alfakR::alfak)), collapse = ",")),
  c("alfakR_landscape_data_output_default", deparse(formals(alfakR::alfak)$landscape_data_output)),
  c("alfakR_fn_run_karyotype_abm", fn_hash("alfakR", "run_karyotype_abm")),
  c("alfakR_fn_prepare_abm_initial_population", fn_hash("alfakR", "prepare_abm_initial_population")),
  c("alfakR_fn_abm_times_to_steps", fn_hash("alfakR", "abm_times_to_steps")),
  c("alfakR_fn_resolve_abm_record_interval", fn_hash("alfakR", "resolve_abm_record_interval")),
  c("alfakR_fn_fitKrig", fn_hash("alfakR", "fitKrig")),
  c("alfakR_fn_krig_covariance_args", fn_hash("alfakR", "krig_covariance_args")),
  c("alfakR_ALFAK_KRIG_NSTEP_CV", as.character(get("ALFAK_KRIG_NSTEP_CV", envir = asNamespace("alfakR")))),
  c("alfakR_fn_alfak", fn_hash("alfakR", "alfak")),
  c("fields_version", as.character(packageVersion("fields"))), c("fields_path", find.package("fields")),
  c("TMB_version", as.character(packageVersion("TMB"))), c("Rcpp_version", as.character(packageVersion("Rcpp"))),
  c("image", Sys.getenv("SINGULARITY_CONTAINER", Sys.getenv("APPTAINER_CONTAINER", NA_character_))),
  c("libPaths", paste(.libPaths(), collapse = ":")),
  c("CXX17", paste(system2(file.path(R.home("bin"), "R"), c("CMD", "config", "CXX17"), stdout = TRUE), collapse = " ")),
  c("CXX17FLAGS", paste(system2(file.path(R.home("bin"), "R"), c("CMD", "config", "CXX17FLAGS"), stdout = TRUE), collapse = " ")),
  c("cxx_version", paste(system2(strsplit(system2(file.path(R.home("bin"), "R"), c("CMD", "config", "CXX17"), stdout = TRUE), " ")[[1]][1], "--version", stdout = TRUE)[1], collapse = " ")),
  c("fp_abm.cpp_sha256", sha(file.path(run_code, "scripts", "fp_abm.cpp"))), c("fp_det.cpp_sha256", sha(file.path(run_code, "scripts", "fp_det.cpp")))
)
df <- data.frame(item = vapply(rows, `[`, "", 1), value = vapply(rows, `[`, "", 2), stringsAsFactors = FALSE)
dir.create(dirname(out), recursive = TRUE, showWarnings = FALSE)
utils::write.table(df, out, sep = "\t", quote = FALSE, row.names = FALSE)
print(df, right = FALSE)
