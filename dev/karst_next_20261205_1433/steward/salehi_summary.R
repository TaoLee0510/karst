#!/usr/bin/env Rscript
# salehi_summary.R -- DATA STEWARD script (package A3), version 2, aligned to isolation/RULES.md 6.4-6.12.
# Version 2 (phase 2: run after the A5 audit and re-checks).
#
# Writes only:
#   steward/salehi_timepoint_summary.staging.tsv  (18 columns of RULES.md 6.7; check_summary.R moves it to
#                                       cards/salehi_timepoint_summary.tsv only after it passes)
#   steward/salehi_intervals.tsv        (6.8, pooled; columns unit, bin_lo, bin_hi, count)
#   steward/LOG_reads.md                (6.12)
#
# DATA READ (exact):
#   DIR = /Users/4482173/Documents/GitHub/karst/benchmark/rc_1.1.4/data/paper/processed/salehi/alfak_inputs
#   the 277 *.Rds files in DIR (list x = karyotype-by-passage counts, rownames = 22 integer copy numbers
#   joined by "."; colnames = passage numbers; dt = days per passage). Nothing else is opened.
#   MANIFEST_SHA256 = bb4a9f7c2faccf4137ef6bce78db54957ccd3ea5befd2b1a3cd54c7de97d6dbc
#     (sha256 of the sorted "sha256  filename" lines of the 277 files; verified at run time)
#
# SYSTEM TYPE (6.7: from the paper, with a quote):
SYSTEM_TYPE_QUOTE <- paste(
  "Salehi et al. 2021, Nature, doi 10.1038/s41586-021-03648-3, https://pmc.ncbi.nlm.nih.gov/articles/PMC8396073/ :",
  "Methods: 'The human mammary epithelial cell line 184-hTERT wild type and isogenic 184-hTERT-P53 KO cell line';",
  "'184-hTERT WT p28 (SA039) and p53-/- clone 95.22 (SA906b) passage 61'  => SA039, SA906 = cell_line.",
  "Results: 'one Her2 positive (HER2+SA532) and three TNBC (TNBC-SA609, TNBC-SA1035, TNBC-SA535)'; Methods: 'HER+SA532 and",
  "TNBC-SA609 PDX were passaged upto 10 generations'  => SA532, SA609, SA1035, SA535 = PDX.",
  "SA906 is cell_line on the SA906b sentence (the paper does not state SA906a). any base line not named above is excluded (SA000, SA001), counted and never opened.")
# filename prefix -> system type (used in memory only)
# TIME-POINT IDENTITY (RULES 6.4): the inputs give file prefix (line) and column name (passage), but one
# prefix holds several lineages that reuse passage numbers, so prefix + passage is not an identifier of one
# time point. Identity is therefore identical counts over identical karyotypes (hashed in memory only).
SYSTEM_BY_PREFIX <- c(SA039 = "cell_line", SA906 = "cell_line",
                      SA532 = "PDX", SA609 = "PDX", SA1035 = "PDX", SA535 = "PDX")
# Conversion to days: days = passages x dt, dt = days per passage stored in each input file (source named in LOG_reads.md).

options(stringsAsFactors = FALSE, warn = 1)
STUDY <- "/Users/4482173/Documents/GitHub/karst/dev/karst_next_20261205_1433"
DIR <- Sys.getenv("KN_SALEHI_DIR", "/Users/4482173/Documents/GitHub/karst/benchmark/rc_1.1.4/data/paper/processed/salehi/alfak_inputs")
MANIFEST_SHA256 <- "bb4a9f7c2faccf4137ef6bce78db54957ccd3ea5befd2b1a3cd54c7de97d6dbc"
MIN_CELLS <- 100L
SEED <- 982459981L   # RULES.md 6.7: first 8 hex digits of SHA-256("kn_salehi_summary") = 3a8f264d, mod 2147483647
NCHR <- 22L
CELL_BINS <- data.frame(lo = c(100L, 200L, 500L, 1000L, 2000L, 5000L),
                        hi = c(199L, 499L, 999L, 1999L, 4999L, NA))
COLS <- c("system_type", "cells_lo", "cells_hi", "karyotypes_per_cell", "largest_clone_share",
          "singleton_karyotype_share", "evenness",
          paste0("step_share_", c(0:4, "ge5")),
          paste0("ploidy_share_", c("lt1.5", "1.5to2.5", "2.5to3.5", "3.5to4.5", "ge4.5")))
PASS_BINS <- data.frame(lo = c(1, 2, 3, 4, 5, 10), hi = c(1, 2, 3, 4, 9, NA))
DAY_BINS  <- data.frame(lo = c(1, 7, 14, 30, 60, 120, 240), hi = c(6, 13, 29, 59, 119, 239, NA))

fmt2 <- function(x) sprintf("%.2f", floor(x * 100 + 0.5) / 100)
format_problem <- function(msg) stop("FORMAT PROBLEM: ", msg, call. = FALSE)


sha256_text <- function(txt) strsplit(system2("shasum", c("-a", "256"), input = txt, stdout = TRUE), " ")[[1]][1]
files <- sort(list.files(DIR, pattern = "\\.Rds$"), method = "radix")
stopifnot(length(files) > 0)
fsha <- vapply(files, function(f) strsplit(system2("shasum", c("-a", "256", shQuote(file.path(DIR, f))), stdout = TRUE), " ")[[1]][1], "")
man_sha <- sha256_text(paste0(fsha, "  ", files))   # system2(input=) ends each line with a newline
if (!identical(man_sha, MANIFEST_SHA256)) stop("input manifest hash differs from the recorded one")
# Lines without a published system type are excluded. Its files are hashed for the
# manifest only and never opened with readRDS.
# General rule (main-session ruling): any base line SA<digits> without a published source for its system type
# (here SA000 and SA001) is excluded, counted and never opened.
if (!all(grepl("^SA[0-9]+", files))) format_problem("a file name that does not start with a line label")
base_of <- sub("^(SA[0-9]+).*$", "\\1", files)
excluded <- !(base_of %in% names(SYSTEM_BY_PREFIX))
n_excluded_files <- sum(excluded)
files_used <- files[!excluded]
read_time <- format(Sys.time(), "%Y-%m-%d %H:%M:%S")

# ---- read every time point once ---------------------------------------------------------------
tps <- list()            # time points with at least one complete cell
tp_key <- character(0)
full_key <- character(0)
pairs <- list()          # list(from_key, to_key, passages, days, system_type)
pair_key <- character(0)
dropped_cells <- 0
for (f in files_used) {
  y <- readRDS(file.path(DIR, f))
  x <- y$x
  if (is.null(x) || is.null(rownames(x)) || is.null(colnames(x))) format_problem("input without x, rownames or colnames")
  if (length(y$dt) != 1 || !is.finite(suppressWarnings(as.numeric(y$dt)))) format_problem("dt not a single number")
  dtd <- as.numeric(y$dt)
  pass <- suppressWarnings(as.numeric(colnames(x)))
  pfx <- sub("^(SA[0-9]+).*$", "\\1", f)   # variants (SA609R2, SA1035T, SA535_CISPLATIN_*, SA906a ...) belong to the base line
  if (!pfx %in% names(SYSTEM_BY_PREFIX)) format_problem("a file prefix without a system type in the paper's text")
  sys <- unname(SYSTEM_BY_PREFIX[pfx])
  parts <- strsplit(rownames(x), ".", fixed = TRUE)
  if (any(lengths(parts) != NCHR)) format_problem("a karyotype label without exactly 22 entries")
  cn <- matrix(suppressWarnings(as.numeric(unlist(parts))), ncol = NCHR, byrow = TRUE)
  complete <- apply(cn, 1, function(r) all(is.finite(r) & r == round(r) & r >= 0))
  if (any(!is.finite(x)) || any(x != round(x), na.rm = TRUE)) format_problem("counts are not integers")
  keys <- rep(NA_character_, ncol(x))
  for (j in seq_len(ncol(x))) {
    v <- x[, j]
    pos <- v > 0
    fk <- sha256_text(paste(c(rbind(rownames(x)[pos][order(rownames(x)[pos], method = "radix")],
                                    v[pos][order(rownames(x)[pos], method = "radix")])), collapse = "|"))
    if (!fk %in% full_key) {
      full_key <- c(full_key, fk)
      dropped_cells <- dropped_cells + sum(v[pos & !complete])
    }
    keep <- v > 0 & complete
    if (!any(keep)) next
    ord <- order(rownames(x)[keep], method = "radix")
    labs <- rownames(x)[keep][ord]; cts <- v[keep][ord]
    keys[j] <- sha256_text(paste(c(rbind(labs, cts)), collapse = "|"))
    if (keys[j] %in% tp_key) next
    tp_key <- c(tp_key, keys[j])
    tps[[length(tps) + 1L]] <- list(cn = cn[keep, , drop = FALSE][ord, , drop = FALSE], n = as.numeric(cts), sys = sys)
  }
  if (ncol(x) > 1) for (j in 2:ncol(x)) {
    if (is.na(keys[j - 1L]) || is.na(keys[j])) next
    pk <- paste(keys[j - 1L], keys[j])
    if (pk %in% pair_key) next
    pair_key <- c(pair_key, pk)
    dp <- pass[j] - pass[j - 1L]
    if (is.finite(dp) && dp != round(dp)) format_problem("a passage difference that is not a whole number")
    pairs[[length(pairs) + 1L]] <- list(sys = sys, passages = dp, days = floor(dp * dtd + 0.5))
  }
}
rm(tp_key, pair_key, full_key)

# ---- statistics of RULES.md 6.5 ---------------------------------------------------------------
stat_row <- function(tp) {
  n <- tp$n; N <- sum(n); K <- length(n); p <- n / N
  S <- rowSums(tp$cn)
  modes <- which(n == max(n))                       # ties are averaged (6.4)
  stepshare <- rowMeans(vapply(modes, function(m) {
    d <- rowSums(abs(sweep(tp$cn, 2, tp$cn[m, ])))
    vapply(list(0, 1, 2, 3, 4), function(s) sum(p[d == s]), 0) |> c(sum(p[d >= 5]))
  }, numeric(6)))
  cl <- list(S <= 32, S >= 33 & S <= 54, S >= 55 & S <= 76, S >= 77 & S <= 98, S >= 99)
  plshare <- vapply(cl, function(i) sum(p[i]), 0)
  H <- -sum(p * log(p))
  c(N = N, K = K, kpc = K / N, largest = max(p), single = sum(n == 1) / K,
    evenness = if (K == 1) 1 else H / log(K), stepshare, plshare)
}
tp_sys <- vapply(tps, function(t) t$sys, "")
st <- do.call(rbind, lapply(tps, stat_row))
n_left_out <- sum(st[, "N"] < MIN_CELLS)
use <- st[, "N"] >= MIN_CELLS
st <- st[use, , drop = FALSE]; sysv <- tp_sys[use]

# cells bins with the merge rule of 6.7, within each system type
bin_of <- function(n) findInterval(n, CELL_BINS$lo)
lo <- hi <- integer(nrow(st))
for (s in unique(sysv)) {
  idx <- which(sysv == s)
  if (length(idx) < 5) stop("system type with fewer than 5 rows: no summary written; ask Tao", call. = FALSE)
  b <- bin_of(st[idx, "N"])
  blo <- CELL_BINS$lo; bhi <- CELL_BINS$hi
  # group[k] = bin index (1..6) -> merged-bin id; merging means relabelling to the partner's id
  grp <- 1:6
  repeat {
    cnt <- tapply(rep(1, length(b)), grp[b], sum)
    small <- as.integer(names(cnt)[cnt < 5])
    if (!length(small)) break
    g <- min(small)
    ids <- sort(as.integer(names(cnt)))
    higher <- ids[ids > g]; lower <- ids[ids < g]
    partner <- if (length(higher)) min(higher) else max(lower)
    grp[grp == g] <- partner
  }
  gb <- grp[b]
  for (g in unique(gb)) {
    members <- which(grp == g)
    lo[idx[gb == g]] <- blo[min(members)]
    hi[idx[gb == g]] <- if (any(is.na(bhi[members]))) NA_integer_ else bhi[max(members)]
  }
}

# ---- summary table ----------------------------------------------------------------------------
tab <- data.frame(system_type = sysv, cells_lo = lo, cells_hi = hi,
                  karyotypes_per_cell = floor(st[, "kpc"] * 100 + 0.5) / 100,
                  largest_clone_share = floor(st[, "largest"] * 100 + 0.5) / 100,
                  singleton_karyotype_share = floor(st[, "single"] * 100 + 0.5) / 100,
                  evenness = floor(st[, "evenness"] * 100 + 0.5) / 100,
                  stringsAsFactors = FALSE)
rest <- floor(st[, 7:ncol(st), drop = FALSE] * 100 + 0.5) / 100
colnames(rest) <- COLS[8:18]
tab <- cbind(tab, rest)
stopifnot(identical(names(tab), COLS))
# sort by all columns as written, ascending, C locale for text, NA last; then one fixed permutation
o <- do.call(order, c(unname(as.list(tab)), list(method = "radix", na.last = TRUE)))
tab <- tab[o, , drop = FALSE]
RNGkind("Mersenne-Twister", "Inversion", "Rejection")
set.seed(SEED)
tab <- tab[sample.int(nrow(tab)), , drop = FALSE]
out <- tab
for (cn in COLS[4:18]) out[[cn]] <- fmt2(tab[[cn]])
write.table(out, file.path(STUDY, "steward", "salehi_timepoint_summary.staging.tsv"), sep = "\t", quote = FALSE,
            row.names = FALSE, na = "NA")

# ---- interval table (6.8): all time points, before the cell filter ----------------------------
mk <- function(vals, bins, unit) {
  v <- vals[!is.na(vals) & vals >= 1]
  cnt <- vapply(seq_len(nrow(bins)), function(i) sum(v >= bins$lo[i] & (is.na(bins$hi[i]) | v <= bins$hi[i])), 0L)
  d <- data.frame(unit = unit, bin_lo = bins$lo, bin_hi = bins$hi, count = cnt)
  d <- rbind(d, data.frame(unit = unit, bin_lo = NA, bin_hi = NA, count = sum(is.na(vals) | vals < 1)))
  d
}
pp <- vapply(pairs, function(q) q$passages, 0); pd <- vapply(pairs, function(q) q$days, 0)
ps <- vapply(pairs, function(q) q$sys, "")
iv <- rbind(mk(pp, PASS_BINS, "passages"), mk(pd, DAY_BINS, "days"))
write.table(iv, file.path(STUDY, "steward", "salehi_intervals.tsv"), sep = "\t", quote = FALSE,
            row.names = FALSE, na = "NA")

# ---- log of reads (6.12) ----------------------------------------------------------------------
writeLines(c("# Steward reads (generated by salehi_summary.R)", "",
  sprintf("Directory: %s", DIR), sprintf("Time of reading: %s", read_time),
  sprintf("Files opened with readRDS: %d; files hashed for the manifest but excluded (base line without a published system type, never opened): %d", length(files_used), n_excluded_files),
  sprintf("Manifest SHA-256 (verified): %s", man_sha), "",
  sprintf("Rows written: %d", nrow(tab)),
  sprintf("Time points left out for n < %d: %d", MIN_CELLS, n_left_out),
  sprintf("Cells left out for a missing or non-integer copy number: %d", dropped_cells),
  "Format problems: none (the script stops on any).",
  "Interval table: pooled (RULES 6.8).",
  sprintf("System types from: %s", SYSTEM_TYPE_QUOTE),
  "Conversion to days: passages x dt, with dt (days per passage) stored in each input file."),
  file.path(STUDY, "steward", "LOG_reads.md"))
cat("written\n")
