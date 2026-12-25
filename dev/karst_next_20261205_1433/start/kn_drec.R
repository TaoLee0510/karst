# kn_drec.R -- the recorded divisions D_rec of a population over the intervals a data set uses (package S, step S4).
# Specification: start/DEFINITION_START.md revision 2, section 7.3 ("divisions recorded") and section 12.
#
#   D_rec = [ ln N(T1) - ln N(T0) + sum_p ln(before_p / after_p) ] / ln 2
#
# N(day) = `cells` of the record on that day (after that day's thinning); the sum runs over the passages p with
# T0 < day_p <= T1, each with its cell numbers before and after thinning. DAYS ARE COMPARED AS INTEGER STEPS:
# s0 = round(T0 / 0.1), s1 = round(T1 / 0.1); N(T0), N(T1) are the `cells` of the timeline rows with round(day / 0.1)
# equal to s0 and s1; the passages are the rows with s0 < step <= s1. In both simulators a step's thinning comes before
# that step's record: a thinning at step s1 lies between the two snapshots, one at step s0 does not.
#
# WHAT IS READ. Of the population's result file only `timeline` (columns `day`, `cells`) and `passages` (columns `step`,
# `total_before`, `total_after`). Nothing else: no landscape, no snapshot, no fitness, no rate, no count of a karyotype.
# kd_pick_tables() is the only function that touches the loaded file, and only through those two elements and five
# columns; tests/test_kn_drec.R checks that with an object that logs every access, and checks the source text.
# (readRDS must deserialise the whole file before kd_pick_tables() can select from it; the other elements are never
# accessed, and the object is dropped when the function returns.)
#
# As a script (one new table; no existing file or table is changed):
#   Rscript start/kn_drec.R --datasets TABLE --pop-root DIR --out FILE.tsv [--rows A-B] [--split development] [--dt 0.1]
#     TABLE     a data-set task table of the design (columns population_id, generator, train_days; e.g. design/tables/datasets.tsv or
#               design/tables/dry_v4/datasets.tsv): the intervals are the consecutive pairs of train_days
#     DIR       holds <generator>/<population_id>.rds (the population result files)
#     --rows    the rows (column dataset_task or bias_task) of this task, for an array; the parts are joined by the caller (one header)
#     --split   the rows of this split only (column `split` of TABLE, which must exist); default development. `sealed` is refused with an error: the
#               sealed half's population files are never opened (isolation rules; PLAN_Ver4 17.8). Rows of any other split are not read.
#     FILE.tsv  one row per population and interval: population_id, generator, t0, t1, cells_t0, cells_t1, n_passages, d_rec,
#               lambda_real (= ln 2 x d_rec), rbar_real (= lambda_real / (t1 - t0), per day), max_rate_ovl, max_rate_pp, max_rate_seg, status
# max_rate_ovl, max_rate_pp and max_rate_seg are cell-number quantities for table T7 (c) (the note says only "the realised rate between two successive
# passages, ln(before_{p+1} / after_p) per day"; which passages is not said, so three readings are written; the log of step S4 says why):
#   max_rate_ovl the largest ln(before_{p+1} / after_p) / (days between them) over the pairs of successive passages of the whole file whose segment overlaps
#                the interval (step_p < s1 and step_{p+1} > s0); the literal reading, defined whenever the interval overlaps such a segment (default of T7 (c))
#   max_rate_pp  the same over the pairs that both lie inside (s0, s1]: NA when the interval holds fewer than two passages (most 11-day intervals)
#   max_rate_seg the largest realised rate over the segmentation of [s0, s1] by the passages inside it (the first segment starts at N(T0), the last
#                ends at N(T1)); zero-length segments are skipped
# The script installs the study's strict guard first (R/kn_boot_guard.R).

KD_DT <- 0.1

#' Integer steps of days (the rule of the note: days are compared as steps, never as decimals).
kd_steps <- function(day, dt = KD_DT) as.integer(round(day / dt))

#' The ONLY function that touches a loaded population file. Returns the two small tables.
kd_pick_tables <- function(x) {
  tl <- x[["timeline"]]
  ps <- x[["passages"]]
  list(timeline = data.frame(day = tl[["day"]], cells = tl[["cells"]], stringsAsFactors = FALSE),
       passages = data.frame(step = ps[["step"]], total_before = ps[["total_before"]], total_after = ps[["total_after"]], stringsAsFactors = FALSE))
}

#' Read the two tables from a population file.
kd_read_population <- function(file) {
  x <- readRDS(file)
  out <- kd_pick_tables(x)
  rm(x)
  out
}

#' D_rec of one interval, from the two small tables (nothing else is passed in).
kd_compute <- function(timeline, passages, t0, t1, dt = KD_DT) {
  stopifnot(identical(sort(names(timeline)), c("cells", "day")), identical(sort(names(passages)), c("step", "total_after", "total_before")))
  s0 <- kd_steps(t0, dt); s1 <- kd_steps(t1, dt)
  ts <- kd_steps(timeline$day, dt)
  c0 <- timeline$cells[ts == s0]; c1 <- timeline$cells[ts == s1]
  inw <- passages$step > s0 & passages$step <= s1
  pw <- passages[inw, , drop = FALSE]
  pw <- pw[order(pw$step), , drop = FALSE]
  res <- list(t0 = t0, t1 = t1, cells_t0 = if (length(c0) == 1L) c0 else NA_real_, cells_t1 = if (length(c1) == 1L) c1 else NA_real_,
              n_passages = nrow(pw), d_rec = NA_real_, max_rate_ovl = NA_real_, max_rate_pp = NA_real_, max_rate_seg = NA_real_, status = "ok")
  if (length(c0) != 1L) { res$status <- if (length(c0) == 0L) "no_record_t0" else "several_records_t0"; return(as.data.frame(res, stringsAsFactors = FALSE)) }
  if (length(c1) != 1L) { res$status <- if (length(c1) == 0L) "no_record_t1" else "several_records_t1"; return(as.data.frame(res, stringsAsFactors = FALSE)) }
  if (!(c0 > 0)) { res$status <- "no_cells_t0"; return(as.data.frame(res, stringsAsFactors = FALSE)) }
  if (!(c1 > 0)) { res$status <- "no_cells_t1"; return(as.data.frame(res, stringsAsFactors = FALSE)) }
  if (nrow(pw) && (anyNA(pw) || any(pw$total_before <= 0) || any(pw$total_after <= 0))) { res$status <- "bad_passage"; return(as.data.frame(res, stringsAsFactors = FALSE)) }
  res$d_rec <- (log(c1) - log(c0) + sum(log(pw$total_before / pw$total_after))) / log(2)
  # realised rates between thinnings (cell numbers only), per day
  pa <- passages[order(passages$step), , drop = FALSE]
  if (nrow(pa) >= 2L) {
    k <- seq_len(nrow(pa) - 1L); ok <- pa$step[k] < s1 & pa$step[k + 1L] > s0
    if (any(ok)) res$max_rate_ovl <- max((log(pa$total_before[k + 1L] / pa$total_after[k]) / ((pa$step[k + 1L] - pa$step[k]) * dt))[ok])
  }
  if (nrow(pw) >= 2L)
    res$max_rate_pp <- max(log(pw$total_before[-1L] / pw$total_after[-nrow(pw)]) / ((pw$step[-1L] - pw$step[-nrow(pw)]) * dt))
  st <- c(s0, pw$step); sn <- c(c0, pw$total_after)               # segment starts: the first record, then each thinning's result
  en <- c(pw$step, s1);  en_n <- c(pw$total_before, c1)           # segment ends: each thinning's cells before it, then the last record
  len <- (en - st) * dt
  keep <- len > 0
  if (any(keep)) res$max_rate_seg <- max(log(en_n[keep] / sn[keep]) / len[keep])
  as.data.frame(res, stringsAsFactors = FALSE)
}

#' D_rec for several intervals of one population file.
kd_population_table <- function(file, intervals, dt = KD_DT) {
  tb <- kd_read_population(file)
  do.call(rbind, lapply(seq_len(nrow(intervals)), function(i) kd_compute(tb$timeline, tb$passages, intervals$t0[i], intervals$t1[i], dt)))
}

#' The intervals of a data-set task table: consecutive pairs of train_days, one row per population and interval.
kd_intervals <- function(tab) {
  rows <- lapply(seq_len(nrow(tab)), function(i) {
    d <- as.numeric(strsplit(as.character(tab$train_days[i]), ";", fixed = TRUE)[[1L]])
    if (length(d) < 2L) return(NULL)
    data.frame(population_id = tab$population_id[i], generator = tab$generator[i], t0 = d[-length(d)], t1 = d[-1L], stringsAsFactors = FALSE)
  })
  u <- do.call(rbind, rows)
  u[!duplicated(u[c("population_id", "t0", "t1")]), , drop = FALSE]
}

#' Keeps the rows of one split of a task table. `sealed` is refused (stop): the sealed half is never read before confirmation. The table must have a `split` column.
kd_filter_split <- function(tab, split = "development") {
  if (length(split) != 1L || is.na(split) || !nzchar(split)) stop("kn_drec: --split needs one value", call. = FALSE)
  if (identical(split, "sealed")) stop("kn_drec: the sealed half is never read by this script (--split sealed is refused)", call. = FALSE)
  if (!("split" %in% names(tab))) stop("kn_drec: the table has no `split` column; the rows of one split cannot be chosen (the sealed half must never be read)", call. = FALSE)
  tab[!is.na(tab$split) & tab$split == split, , drop = FALSE]
}

#' The whole table.
kd_table <- function(tab, pop_root, dt = KD_DT) {
  iv <- kd_intervals(tab)
  out <- lapply(split(iv, iv$population_id), function(g) {
    f <- file.path(pop_root, g$generator[1L], paste0(g$population_id[1L], ".rds"))
    r <- if (file.exists(f)) kd_population_table(f, g, dt) else cbind(g[c("t0", "t1")], cells_t0 = NA_real_, cells_t1 = NA_real_, n_passages = NA_integer_,
                                                                      d_rec = NA_real_, max_rate_ovl = NA_real_, max_rate_pp = NA_real_, max_rate_seg = NA_real_, status = "no_population_file")
    cbind(population_id = g$population_id[1L], generator = g$generator[1L], r)
  })
  o <- do.call(rbind, out)
  rownames(o) <- NULL
  o$lambda_real <- log(2) * o$d_rec
  o$rbar_real <- o$lambda_real / (o$t1 - o$t0)
  o[c("population_id", "generator", "t0", "t1", "cells_t0", "cells_t1", "n_passages", "d_rec", "lambda_real", "rbar_real", "max_rate_ovl", "max_rate_pp", "max_rate_seg", "status")]
}

.kd_is_main <- function() {
  f <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  !is.na(f) && grepl("kn_drec[.]R$", f)
}
if (.kd_is_main() && !nzchar(Sys.getenv("KD_NO_MAIN"))) {
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
  source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
  a <- commandArgs(TRUE)
  get <- function(flag, default = NULL) { i <- match(flag, a); if (is.na(i)) default else a[i + 1L] }
  tabf <- get("--datasets"); root <- get("--pop-root"); outf <- get("--out"); dt <- as.numeric(get("--dt", KD_DT))
  if (is.null(tabf) || is.null(root) || is.null(outf)) stop("usage: kn_drec.R --datasets TABLE --pop-root DIR --out FILE.tsv [--rows A-B] [--split development] [--dt 0.1]", call. = FALSE)
  split_want <- get("--split", "development")
  tab <- kd_filter_split(utils::read.delim(tabf, stringsAsFactors = FALSE), split_want)      # the split is cut first: no row of another split can reach the reader
  rows <- get("--rows")                                                              # A-B: the rows of the table (column dataset_task or bias_task) of this task
  if (!is.null(rows)) { r <- as.integer(strsplit(rows, "-", fixed = TRUE)[[1L]]); tc <- if ("dataset_task" %in% names(tab)) tab$dataset_task else tab$bias_task; tab <- tab[tc >= r[1L] & tc <= r[length(r)], , drop = FALSE] }
  o <- kd_table(tab, root, dt)
  utils::write.table(o, outf, sep = "\t", quote = FALSE, row.names = FALSE)
  cat(sprintf("kn_drec: %d rows (%d populations), %d not ok; written to %s\n", nrow(o), length(unique(o$population_id)), sum(o$status != "ok"), outf))
}
