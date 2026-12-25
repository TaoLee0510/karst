# The whole package test suite with the record-only build. Rscript R/test_all.R
.libPaths(c("lib_record", .libPaths()))
library(testthat)
suppressPackageStartupMessages(library(karst))
cat("karst from", find.package("karst"), "\n")
res <- testthat::test_dir("src_record/tests/testthat", package = "karst", load_package = "installed",
                          reporter = "summary", stop_on_failure = FALSE)
df <- as.data.frame(res)
cat("tests:", nrow(df), " expectations:", sum(df$nb), " failed:", sum(df$failed), " errors:", sum(df$error),
    " skipped:", sum(df$skipped), "\n")
if (any(df$failed > 0 | df$error)) print(df[df$failed > 0 | df$error, c("file", "test")], row.names = FALSE)
