# build_check.R -- the karst library in use must be the one its build record names (T01; every fit calls it first). `profile`: baseline, patched-off or research.
ua_acc_build_record <- function(run, profile) { x <- ua_acc_read_tsv(file.path(run, "build", profile, "BUILD.tsv")); stats::setNames(as.character(x$value), x$item) }
ua_acc_check_build <- function(profile, run = Sys.getenv("RUN")) {
  want <- ua_acc_build_record(run, profile); lib <- ua_acc_real(file.path(run, "build", profile, "lib", "karst")); loadNamespace("karst")
  dll <- ua_acc_real(getLoadedDLLs()[["karst"]][["path"]]); here <- ua_acc_real(getNamespaceInfo("karst", "path"))
  if (!identical(here, lib) || !ua_acc_inside(dll, lib)) ua_acc_stop(paste("wrong build: karst was loaded from another library than that of", profile))
  if (!identical(ua_acc_sha256(dll), want[["karst_so_sha256"]])) ua_acc_stop(paste("wrong build: the shared object differs from the record of", profile))
  if (!identical(want[["base"]], Sys.getenv("BASE"))) ua_acc_stop("wrong build: another baseline")
  want
}
