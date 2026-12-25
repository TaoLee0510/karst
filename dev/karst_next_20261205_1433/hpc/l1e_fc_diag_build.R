# Diagnostic of stop S-F2 (brief OL1E_F_5_diag): which half of engine$build$build_id differs, and why.
# No karst source, no data table. Reads only the `engine$build` element of two pairs of forecast records.
# Run by hpc/l1e_fc_diag_build.sh on a compute node.
cat("host:", Sys.info()[["nodename"]], " R:", R.version.string, "\n")
cat("R_LIBS env:", Sys.getenv("R_LIBS"), "| R_LIBS_USER:", Sys.getenv("R_LIBS_USER"), "| R_LIBS_SITE:", Sys.getenv("R_LIBS_SITE"), "\n")
show_pkg <- function(tag) {
  cat("==== ", tag, "\n.libPaths():\n"); print(.libPaths())
  fp <- find.package("alfakR", quiet = TRUE); cat("find.package('alfakR'):", fp, "\n")
  if (!length(fp)) return(invisible())
  d <- packageDescription("alfakR")
  for (k in c("Version", "RemoteSha", "GithubSHA1", "Built", "Packaged")) cat(k, "=", if (is.null(d[[k]])) "NULL" else d[[k]], "\n")
  f1 <- system.file("DESCRIPTION", package = "alfakR"); f2 <- system.file("R", "alfakR.rdb", package = "alfakR")
  cat("DESCRIPTION", f1, digest::digest(file = f1, algo = "sha256"), "\n")
  cat("R/alfakR.rdb", f2, digest::digest(file = f2, algo = "sha256"), "\n")
  cat("kn_e2_build_id form (joined):", paste(vapply(c(f1, f2), function(x) digest::digest(file = x, algo = "sha256"), ""), collapse = ";"), "\n")
}
show_pkg("default libPaths")
root <- Sys.getenv("KN_OUT"); fc <- file.path(root, "run2", "l1e_fc", "l1e_fc_20261217", "forecasts", "karst")
run2 <- file.path(root, "run2", "forecasts", "karst")
for (rate in c("lit1", "lit2")) {
  fs <- sort(list.files(file.path(fc, rate), pattern = "__F-default\\.rds$"))
  if (!length(fs)) { cat("no F-default record in", rate, "\n"); next }
  f <- fs[1]
  k0 <- file.path(run2, rate, sub("__F-default\\.rds$", "__none.rds", f))
  cat("\n==== pair", rate, ": K0 file exists:", file.exists(k0), "\n")
  for (p in c(k0, file.path(fc, rate, f))) {
    if (!file.exists(p)) { cat("-- missing record\n"); next }
    x <- readRDS(p)
    cat("-- ", if (p == k0) "package E K0" else "item R F-default", " (node:", if (is.null(x$engine$node)) "see .run.tsv" else x$engine$node, ")\n")
    str(x$engine$build, nchar.max = 400); cat("build_id full:", x$engine$build$build_id, "\n")
  }
}
