#!/usr/bin/env Rscript
# check_summary.R -- RULES.md 6.11: refuses (non-zero exit) a summary that fails any of the 8 checks.
STUDY <- "/Users/4482173/Documents/GitHub/karst/dev/karst_next_20261205_1433"
SEED <- 982459981L
COLS <- c("system_type", "cells_lo", "cells_hi", "karyotypes_per_cell", "largest_clone_share",
          "singleton_karyotype_share", "evenness", paste0("step_share_", c(0:4, "ge5")),
          paste0("ploidy_share_", c("lt1.5", "1.5to2.5", "2.5to3.5", "3.5to4.5", "ge4.5")))
BINS <- rbind(c(100, 199), c(200, 499), c(500, 999), c(1000, 1999), c(2000, 4999), c(5000, NA))
PASS <- rbind(c(1, 1), c(2, 2), c(3, 3), c(4, 4), c(5, 9), c(10, NA))
DAYS <- rbind(c(1, 6), c(7, 13), c(14, 29), c(30, 59), c(60, 119), c(120, 239), c(240, NA))
STAGING <- file.path(STUDY, "steward", "salehi_timepoint_summary.staging.tsv")
FINAL <- file.path(STUDY, "cards", "salehi_timepoint_summary.tsv")
bad <- character(0); fail <- function(m) bad <<- c(bad, m)
a <- read.delim(STAGING, check.names = FALSE,
                colClasses = "character", na.strings = character(0))
b <- read.delim(file.path(STUDY, "steward", "salehi_intervals.tsv"), check.names = FALSE,
                colClasses = "character", na.strings = character(0))
# 1 header
if (!identical(names(a), COLS)) fail("1: header differs from the 18 columns")
if (!length(bad)) {
  # 2 text columns
  if (!all(a$system_type %in% c("PDX", "cell_line"))) fail("2: system_type values")
  if (!all(a$cells_hi == "NA" | grepl("^[0-9]+$", a$cells_hi)) || !all(grepl("^[0-9]+$", a$cells_lo))) fail("2: cells columns")
  # 3 labels and identifiers
  vals <- unlist(c(a, b), use.names = FALSE)
  if (any(grepl("^[0-9]+(\\.[0-9]+){5,}$", vals))) fail("3: karyotype-like label")
  if (any(grepl("SA[0-9]|_X[0-9]|_l_[0-9]|\\.Rds|[A-Za-z]{2,}[0-9]{3,}", vals))) fail("3: line, passage or file identifier")
  # 4 cells bins and group size
  lo <- as.numeric(a$cells_lo); hi <- suppressWarnings(as.numeric(a$cells_hi))
  if (any(lo < 100)) fail("4: cells_lo < 100")
  g <- table(paste(a$system_type, a$cells_lo, a$cells_hi))
  if (any(g < 5)) fail("4: a (system_type, cells bin) group has fewer than 5 rows")
  if (!all(lo %in% BINS[, 1])) fail("4: cells_lo not a bin edge")
  if (any(!is.na(hi) & !(hi %in% BINS[, 2] & hi > lo))) fail("4: cells_hi not a bin edge or not above cells_lo")
  for (s_ in unique(a$system_type)) {
    k <- unique(data.frame(lo = lo[a$system_type == s_], hi = hi[a$system_type == s_]))
    k <- k[order(k$lo), ]
    top <- ifelse(is.na(k$hi), Inf, k$hi)
    if (nrow(k) > 1 && any(k$lo[-1] <= top[-nrow(k)])) fail("4: overlapping cells bins")
    if (any(is.na(k$hi) & k$lo != max(k$lo))) fail("4: open bin not the highest")
  }
  # 5 shares in [0,1], two decimals exactly
  sh <- a[, 4:18]
  if (!all(vapply(sh, function(v) all(grepl("^(0\\.[0-9]{2}|1\\.00)$", v)), TRUE))) fail("5: a column from 4 on is not in [0,1] with two decimals")
  if (!length(bad)) {
    m <- sapply(sh, as.numeric)
    # 6 sums and equality
    if (any(abs(rowSums(m[, 5:10]) - 1) > 0.03)) fail("6: step shares do not sum to 1 within 0.03")
    if (any(abs(rowSums(m[, 11:15]) - 1) > 0.03)) fail("6: ploidy shares do not sum to 1 within 0.03")
    if (any(m[, 5] != m[, 2])) fail("6: step_share_0 differs from largest_clone_share")
    # 7 sort then permutation
    d <- a; num <- function(v) suppressWarnings(as.numeric(v))
    for (cn in COLS[-1]) d[[cn]] <- num(d[[cn]])
    o <- do.call(order, c(unname(as.list(d)), list(method = "radix", na.last = TRUE)))
    RNGkind("Mersenne-Twister", "Inversion", "Rejection"); set.seed(SEED)
    perm <- sample.int(nrow(d))
    if (!identical(unname(as.matrix(a[o, ][perm, ])), unname(as.matrix(a)))) fail("7: row order is not sort + fixed permutation")
  }
}
# 8 interval table
if (!identical(names(b), c("unit", "bin_lo", "bin_hi", "count"))) fail("8: interval columns") else {
  want <- rbind(data.frame(unit = "passages", lo = c(PASS[, 1], NA), hi = c(PASS[, 2], NA)),
                data.frame(unit = "days", lo = c(DAYS[, 1], NA), hi = c(DAYS[, 2], NA)))
  w <- paste(want$unit, ifelse(is.na(want$lo), "NA", want$lo), ifelse(is.na(want$hi), "NA", want$hi))
  if (!identical(paste(b$unit, b$bin_lo, b$bin_hi), w)) fail("8: units, rows or bins differ from RULES 6.8")
  if (any(!grepl("^[0-9]+$", b$count))) fail("8: counts")
}
if (length(bad)) { cat("CHECK FAILED:\n", paste(bad, collapse = "\n "), "\n"); quit(status = 1) }
if (!file.rename(STAGING, FINAL)) { cat("move to cards/ failed\n"); quit(status = 1) }
cat("check passed, rows:", nrow(a), "; moved to cards/\n")
