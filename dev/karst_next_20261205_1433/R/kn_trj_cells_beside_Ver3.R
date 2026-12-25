# kn_trj_cells_beside.R -- step 6.1c of line TRJ: an extract of already scored cells (rows and columns selected only, nothing computed).
#   Rscript R/kn_trj_cells_beside.R OUT      (OUT under trj_local/step6_1/, never overwritten)
# Reads score/full1/trj_cells_all.tsv.gz through the split guard (sha256 against manifest.tsv first); writes trj_cells_beside.tsv: family M, arm default,
# points pooled (analysis 1) or "-" (analysis 2), generator all, the 7 report types x 5 rate levels, every measure that is not in the mirrored main rows.
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
suppressPackageStartupMessages({ library(digest) })
source(file.path(KN_STUDY, "R", "kn_split_guard.R"))
a <- commandArgs(trailingOnly = TRUE)
if (length(a) != 1L) stop("usage: kn_trj_cells_beside.R OUT", call. = FALSE)
odir <- a[[1L]]
if (!grepl("^trj_local/step6_1/", odir)) stop("OUT must lie under trj_local/step6_1/", call. = FALSE)
odir <- file.path(KN_STUDY, odir)
if (dir.exists(odir)) stop("OUT exists (never overwritten): ", odir, call. = FALSE)
kn_split_guard_start()
if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)
dir.create(odir, recursive = TRUE, showWarnings = FALSE)
chk <- character(0); say <- function(...) { s <- paste0(...); chk <<- c(chk, s); cat(s, "\n", sep = "") }
fail <- function(...) { say("FAIL: ", ...); writeLines(chk, file.path(odir, "cells_beside_checks.txt")); stop(..., call. = FALSE) }

sdir <- file.path(KN_OUT, "run2", "trj", "trj_20261219_main", "score", "full1")
man <- utils::read.delim(file.path(sdir, "manifest.tsv"), stringsAsFactors = FALSE, quote = "", comment.char = "")
sh <- digest::digest(file = file.path(sdir, "trj_cells_all.tsv.gz"), algo = "sha256")
if (length(which(apply(man, 1L, function(r) any(trimws(r) == sh)))) != 1L) fail("sha256 of trj_cells_all.tsv.gz not found once in manifest.tsv")
say("input trj_cells_all.tsv.gz sha256 ", sh, " matches manifest.tsv (", nrow(man), " rows)")
MIRSHA <- "a8c7475e698a5ac566bfe13f3fe9bf208016166477181a0b720ea8623125d82f"      # trj_cells.tsv, from results_hpc/trj/trj_20261219_main/mirror.sha256
shm <- digest::digest(file = file.path(sdir, "trj_cells.tsv"), algo = "sha256")
if (!identical(shm, MIRSHA)) fail("trj_cells.tsv on RED has sha256 ", shm, ", not the mirrored ", MIRSHA)
say("mirrored trj_cells.tsv on RED has the sha256 of mirror.sha256: ", MIRSHA)
if (!isTRUE(kn_split_guard_active())) fail("guard not active")
Aall <- utils::read.delim(file.path(sdir, "trj_cells_all.tsv.gz"), stringsAsFactors = FALSE, quote = "", comment.char = "", na.strings = "NA")    # a cell table: no split column, no id (kn_dev_rows refuses a table without one); the guard is active
if (any(c("split", "population_id", "dataset_id") %in% names(Aall))) fail("trj_cells_all.tsv.gz holds a split or id column: it must go through kn_dev_rows")
say("trj_cells_all rows read: ", nrow(Aall), "; columns: ", paste(names(Aall), collapse = ","))
M <- utils::read.delim(file.path(sdir, "trj_cells.tsv"), stringsAsFactors = FALSE, quote = "", comment.char = "", na.strings = "NA")    # mirrored table: no split column
need <- c("analysis", "family", "pair", "case", "arm", "type", "rate_set", "points", "generator", "support", "measure", "role", "direction", "flip", "n_eval", "n_base", "n_lost_first", "n_lost_second", "n_lost_both", "D", "D_low", "D_high", "label", "key")
if (!all(need %in% names(Aall))) fail("missing columns: ", paste(setdiff(need, names(Aall)), collapse = ","))
TYPES <- c("M-G controls", "N-flat", "M-G global", "M-G patchy", "M-G variants", "M-F", "M-D"); RATES <- c("lit1", "lit2", "lit3", "lit4", "r1")
sel <- Aall$family == "M" & Aall$arm == "default" & Aall$generator == "all" & Aall$type %in% TYPES & Aall$rate_set %in% RATES & ((Aall$analysis == 1 & Aall$points == "pooled") | (Aall$analysis == 2 & Aall$points == "-"))
X <- Aall[sel, , drop = FALSE]
say("selected cells (family M, arm default, points pooled or -, generator all, 7 types x 5 rates): ", nrow(X))
# check 1: the main rows of this file equal the mirrored rows
mn <- X[X$role == "main", ]; km <- match(mn$key, M$key)
if (anyNA(km)) fail("main rows of the file not found in the mirrored table")
same <- function(x, y) (is.na(x) & is.na(y)) | (!is.na(x) & !is.na(y) & abs(x - y) <= 1e-12 * pmax(1, abs(y)))
ok <- same(mn$D, M$D[km]) & same(mn$D_low, M$D_low[km]) & same(mn$D_high, M$D_high[km]) & mn$label == M$label[km]
say("check 1: main rows in the file ", nrow(mn), ", found in the mirrored trj_cells.tsv ", sum(!is.na(km)), "; D, interval and label identical: ", sum(ok), " of ", nrow(mn))
mm <- M[M$role == "main", ]; say("check 1: mirrored main rows ", nrow(mm), ", all present in the file's main rows: ", all(mm$key %in% mn$key))
if (!all(ok) || !all(mm$key %in% mn$key)) fail("main rows differ from the mirrored table")
prim <- unique(mn$measure)
B <- X[!(X$measure %in% prim), , drop = FALSE]
say("measures in the mirrored main rows (left out): ", paste(prim, collapse = ", "))
say("rows of the extract: ", nrow(B), "; measures ", length(unique(B$measure)))
# check 2: no duplicated key; check 3: rows per measure and case; check 4: label agrees with the interval's sign
if (anyDuplicated(B$key)) fail("duplicated cell key in the extract: ", sum(duplicated(B$key)))
say("check 2: no duplicated cell key (", nrow(B), " unique)")
tb <- table(B$measure, B$case); say("check 3: rows per measure and case"); for (l in capture.output(print(tb))) say(l)
exp_lab <- ifelse(is.na(B$D) | is.na(B$D_low) | is.na(B$D_high) | B$n_base < 6, "not evaluable", ifelse(B$D_low > 0, "better", ifelse(B$D_high < 0, "worse", "unclear")))
nolab <- B$measure == "start_share"                  # N 6.5: `start_share` is shown as it is, no label
say("check 4a: start_share rows ", sum(nolab), "; with a label: ", sum(nolab & !(is.na(B$label) | B$label %in% c("", "NA"))), "; without a D: ", sum(nolab & is.na(B$D)))
bad <- !nolab & exp_lab != B$label
say("check 4: label agrees with the interval's sign (better: low > 0; worse: high < 0; else unclear; not evaluable: no interval or fewer than 6 base landscapes), rows with a label ", sum(!nolab), ": disagreements ", sum(bad))
if (any(bad)) { for (l in capture.output(print(table(B$measure[bad], B$label[bad], exp_lab[bad])))) say(l); fail("labels disagree with the interval") }
out <- B[order(B$analysis, B$measure, B$pair, B$case, match(B$type, TYPES), match(B$rate_set, RATES), B$support), c("analysis", "family", "pair", "case", "arm", "type", "rate_set", "points", "generator", "support", "measure", "key", "direction", "flip", "n_eval", "n_base", "n_lost_first", "n_lost_second", "n_lost_both", "D", "D_low", "D_high", "label")]
if (any(c("population_id", "dataset_id", "split") %in% names(out))) fail("id or split column in the output")
fmt <- function(x) if (is.numeric(x) && !is.integer(x)) ifelse(is.na(x), NA_character_, formatC(x, digits = 12, format = "g")) else x
o2 <- as.data.frame(lapply(out, fmt), stringsAsFactors = FALSE)
utils::write.table(o2, file.path(odir, "trj_cells_beside.tsv"), sep = "\t", quote = FALSE, row.names = FALSE, na = "NA")
say("trj_cells_beside.tsv bytes ", file.info(file.path(odir, "trj_cells_beside.tsv"))$size, "; measures: ", paste(sort(unique(out$measure)), collapse = ", "))
writeLines(chk, file.path(odir, "cells_beside_checks.txt")); cat("done\n")
