# Test of kt_observation_params() on synthetic DESIGN_RANGES layouts (not real values; the file of B5 does not exist yet).
Sys.setenv(KN_STUDY = normalizePath(".")); source("R/kn_boot_guard.R")
source("R/kn_tables_lib.R")
f <- tempfile(fileext = ".tsv")
mk <- function(n_g) {
  x <- data.frame(quantity = c("interval_divisions_est", "interval_days", "cells_per_timepoint_qc"),
                  subset = c("tier1", "tier1_pdx_organoid_cellline", "tier1"), n = c(n_g, 20, 20),
                  q10 = c(2, 20, 800), q25 = c(5, 30, 1000), q50 = c(10, 60, 2000), q75 = c(20, 120, 5000), q90 = c(40, 200, 9000))
  utils::write.table(x, f, sep = "\t", quote = FALSE, row.names = FALSE); kt_observation_params(f)
}
a <- mk(12); b <- mk(5)
stopifnot(a$mode == "G", identical(a$I, round(c(5, 10, 20) * KT$division_days)), identical(a$D, c(1000, 2000, 5000)),
          b$mode == "D", identical(b$I, c(30, 60, 120)))
# ties: quartiles that round to the same day
x <- data.frame(quantity = c("interval_divisions_est", "interval_days", "cells_per_timepoint_qc"), subset = c("tier1", "tier1_pdx_organoid_cellline", "tier1"),
                n = c(3, 20, 20), q10 = c(10, 20, 800), q25 = c(50, 60, 1000), q50 = c(50, 60, 1000), q75 = c(50, 60, 1000), q90 = c(50, 90, 3000))
utils::write.table(x, f, sep = "\t", quote = FALSE, row.names = FALSE); d <- kt_observation_params(f)
stopifnot(identical(d$I, c(20, 60, 90)), identical(d$D, c(800, 1000, 3000)))
# a missing column is an error, not a default
utils::write.table(x[, -4], f, sep = "\t", quote = FALSE, row.names = FALSE)
stopifnot(inherits(try(kt_observation_params(f), silent = TRUE), "try-error"))
# half up: a card quartile of 10.5 days gives 11 (R's round() would give 10); 61.5 cells gives 62, 2.5 -> 3
stopifnot(kt_round_half_up(c(10.5, 11.5, 0.5)) == c(11, 12, 1), kt_signif_half_up(c(61.5, 575, 224.9)) == c(62, 580, 220))
x2 <- data.frame(quantity = c("interval_divisions_est", "interval_days", "cells_per_timepoint_qc"), subset = c("tier1", "tier1_pdx_organoid_cellline", "tier1"),
                 n = c(3, 20, 20), q10 = c(5, 5, 800), q25 = c(10.5, 10.5, 61.5), q50 = c(26, 26, 220), q75 = c(70, 70, 575), q90 = c(90, 90, 3000))
utils::write.table(x2, f, sep = "\t", quote = FALSE, row.names = FALSE); h <- kt_observation_params(f)
stopifnot(identical(h$I, c(11, 26, 70)), identical(h$D, c(62, 220, 580)))
cat("test_ranges: all pass\n")
