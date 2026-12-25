# L2D-M1 S1 (step M1.16, brief L2D_M1.S1): the comparison of the two reproduction runs of the Ver5 scorer on the pilot (design/D2d_RATE_M1_core_decisions.md items 4 and 7). A small base-R script (one process, a few seconds); it reads
# summary tables of score folders (outcome rows, per-base values); no table has a `split` column (the script stops if one does).
#   Rscript R/kn_l2d_m1_score_Ver5_compare.R --boot DIR_V5_BOOTSTRAP --v4 DIR_SCORE_PILOT_V4                                  (bootstrap mode: every common table byte-equal to Ver4's)
#   Rscript R/kn_l2d_m1_score_Ver5_compare.R --exact DIR_V5_EXACT --v4 DIR_SCORE_PILOT_V4 --fu results_local/l2d_m1_recompute/fu_exact_limit_words.tsv   (exact mode on the pilot against the words of fu_exact_limit_words.tsv)
# Both may be given in one call. DIR_* are folders such as results_hpc/l2d/l2d_m1p_20261218/score_pilot_v5boot (copied from RED to the Mac, summary tables only).
# Bootstrap check: for every file of the Ver4 folder that the Ver5 folder also holds, the bytes must be equal (md5), except table_c1_pilot.tsv, which has the new read-out columns: its Ver4 columns must be equal as values. The two new
#   files (fit_readouts_pilot.tsv, majors_founder_distance_pilot.tsv) are listed. outcome_rows_pilot.tsv must be byte-equal (the brief's criterion).
# Exact check: the rows of fu_exact_limit_words.tsv (row number, statistic, pair) are the pilot's outcome rows that have an interval; for each, the exact run's lo, hi and word must equal fu's exact_lo, exact_hi, exact_word (1e-12; fu holds
#   15 significant digits) and its median fu's M; every other row (floor, fail, table only, Q2-share) must equal Ver4's row in all columns. The rows whose word differs from Ver4's are listed (expected: 12 and 31, UNCLEAR).
a <- commandArgs(trailingOnly = TRUE); o <- list(); i <- 1L; while (i <= length(a)) { o[[sub("^--", "", a[i])]] <- a[i + 1L]; i <- i + 2L }
if (is.null(o$v4) || (is.null(o$boot) && is.null(o$exact))) stop("usage: kn_l2d_m1_score_Ver5_compare.R [--boot DIR] [--exact DIR --fu FILE] --v4 DIR", call. = FALSE)
fails <- 0L; say <- function(ok, msg) { cat(if (ok) "PASS " else "FAIL ", msg, "\n", sep = ""); if (!ok) fails <<- fails + 1L; invisible(ok) }
rd <- function(f) { x <- utils::read.delim(f, stringsAsFactors = FALSE, check.names = FALSE, quote = "", colClasses = "character"); if ("split" %in% names(x)) stop("STOP: ", f, " has a column named split", call. = FALSE); x }
if (!is.null(o$boot)) {
  cat("== bootstrap mode on the pilot against Ver4 ==\n")
  f4 <- list.files(o$v4); f5 <- list.files(o$boot); common <- intersect(f4, f5)
  say(setequal(setdiff(f4, f5), character(0)), sprintf("every Ver4 table is in the Ver5 folder (%d tables)", length(f4)))
  say(file.exists(file.path(o$boot, "outcome_rows_pilot.tsv")) && identical(unname(tools::md5sum(file.path(o$v4, "outcome_rows_pilot.tsv"))), unname(tools::md5sum(file.path(o$boot, "outcome_rows_pilot.tsv")))), "outcome_rows_pilot.tsv is byte-equal")
  for (f in setdiff(common, c("table_c1_pilot.tsv", "outcome_rows_pilot.tsv"))) say(identical(unname(tools::md5sum(file.path(o$v4, f))), unname(tools::md5sum(file.path(o$boot, f)))), sprintf("%s is byte-equal", f))
  if ("table_c1_pilot.tsv" %in% common) { c4 <- rd(file.path(o$v4, "table_c1_pilot.tsv")); c5 <- rd(file.path(o$boot, "table_c1_pilot.tsv")); say(all(names(c4) %in% names(c5)) && identical(c5[, names(c4)], c4), sprintf("table_c1_pilot.tsv: the Ver4 columns are equal; new columns: %s", paste(setdiff(names(c5), names(c4)), collapse = ", "))) }
  cat("new files in the Ver5 folder:", paste(setdiff(f5, f4), collapse = ", "), "\n")
}
if (!is.null(o$exact)) {
  cat("== exact mode on the pilot against fu_exact_limit_words.tsv ==\n")
  if (is.null(o$fu)) stop("--exact needs --fu FILE", call. = FALSE)
  x <- rd(file.path(o$exact, "outcome_rows_pilot.tsv")); v <- rd(file.path(o$v4, "outcome_rows_pilot.tsv")); fu <- rd(o$fu); fu$row <- as.integer(fu$row)
  say(nrow(x) == nrow(v) && identical(x[, c("cell", "pair", "statistic")], v[, c("cell", "pair", "statistic")]), sprintf("the exact run has the same %d rows in the same order as Ver4's", nrow(v)))
  say(all(fu$row %in% seq_len(nrow(x))) && identical(x$statistic[fu$row], fu$statistic) && identical(x$pair[fu$row], fu$pair), sprintf("the %d rows of fu_exact_limit_words.tsv are rows of the outcome table with the same statistic and pair", nrow(fu)))
  num <- function(z) suppressWarnings(as.numeric(z))
  say(all(abs(num(x$lo[fu$row]) - num(fu$exact_lo)) <= 1e-12) && all(abs(num(x$hi[fu$row]) - num(fu$exact_hi)) <= 1e-12), "lo and hi of those rows are fu's exact_lo and exact_hi (1e-12)")
  say(all(abs(num(x$median[fu$row]) - num(fu$M)) <= 1e-12), "the medians are fu's M")
  say(identical(x$word[fu$row], fu$exact_word) && identical(x$row[fu$row], fu$exact_word), "the words are fu's exact_word")
  rest <- setdiff(seq_len(nrow(x)), fu$row); say(identical(x[rest, ], v[rest, ]), sprintf("the other %d rows (floor, fail, table only, Q2-share) equal Ver4's in every column", length(rest)))
  ch <- which(x$row != v$row); cat("rows whose reading differs from Ver4's bootstrap reading:", if (length(ch)) paste(sprintf("%d (%s, %s: %s -> %s)", ch, x$statistic[ch], x$pair[ch], v$row[ch], x$row[ch]), collapse = "; ") else "none", "\n")
  say(identical(sort(ch), c(12L, 31L)) || !is.null(o$any_change), "the rows that changed are 12 and 31 (the two words of the pilot report, section 3)")
}
cat(if (fails == 0L) "REPRODUCED\n" else sprintf("NOT REPRODUCED (%d check(s) failed)\n", fails))
quit(status = if (fails) 1L else 0L)
