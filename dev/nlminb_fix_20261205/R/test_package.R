# The package tests that touch the change, with the record-only build
# (lib_record) or the original (lib_base). Rscript R/test_package.R lib_record
lib <- commandArgs(TRUE)[[1L]]
.libPaths(c(lib, .libPaths()))
library(testthat)
suppressPackageStartupMessages(library(karst))
cat("karst from", find.package("karst"), "\n")
res <- testthat::test_dir("src_record/tests/testthat", package = "karst", load_package = "installed",
                          filter = "sparse-joint-convergence|review-fixes-2", reporter = "summary", stop_on_failure = FALSE)
df <- as.data.frame(res)
print(df[c("file", "test", "nb", "failed", "skipped", "error")], row.names = FALSE)
cat("failed:", sum(df$failed), " errors:", sum(df$error), "\n")
