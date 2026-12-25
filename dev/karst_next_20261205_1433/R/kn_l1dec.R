# kn_l1dec.R -- L1-DEC (briefs/L1_DEC.md): decomposition of O-L1b's distance-0 loss from existing fit, score and truth records.
# No fit. Exploratory: G-B1 stays FAIL; the output only names the case (level shift / own states / scatter).
#
#   Rscript R/kn_l1dec.R OL1B_TABLE SCORE_TABLE TRUTH_CELLS [--label NAME] [--out DIR] [--gb1-cells FILE] [--check-only]
#     OL1B_TABLE   tasks_d4b_fit_ol1b.tsv of R/kn_d4b_make_tasks.R (the planned O-L1b fits; absolute or relative to KN_STUDY)
#     SCORE_TABLE  tasks_d4b_score.tsv of R/kn_d4b_make_score_table.R (the default fit and the score record of each data set)
#     TRUTH_CELLS  truth_cells.tsv of R/kn_run2_truth_counts.R (consequence 4 of DESIGN 11, joined as G-B1 did)
#     --label      output folder name (default: the time); --out output root (default <KN_RUN2_OUT>/l1dec)
#     --gb1-cells  gb1_cells.tsv of G-B1 (R/kn_d4b_tables.R): the iso, lit1-3 total-ratio cell must equal its item-3 cell
#                  (median and interval, tolerance 1e-9), and its acting-pairs cell G-B1's item3_act cell; a mismatch stops the
#                  run (exit 1, no table). Fix rounds 1 and 2, S8 rulings. hpc/l1dec_job_submit.sh refuses a job without it.
#     --check-only read the three tables, plan the rows, write nothing, read no record
# Fix round 1 (2026-12-14, before any run; rulings of S8 on log/L1_DEC.md): reading rule Ver2 (R/kn_l1dec_lib.R kl1d_reading:
# "level shift" read on centred_xref, the plain centred ratio beside) and the G-B1 check above.
# Fix round 2 (2026-12-14, before any run; rulings of S8 on log/L1_DEC_A.md): reading rule Ver3 ("own states" read on the
# centred not-widened RMSE; F2), acts read as G-B1 reads it and the item3_act check (F1), a clear stop for a group x rate set
# with no record read (F4), pairs and base landscapes per ratio beside the reading (F7).
#
# Rows: every data set of OL1B_TABLE with variant O-L1b, group chr, ctx or iso, rate lit1-3 or r1 (oracle arm; r1 "both").
# Per data set it reads the truth record once, the fit records of O-L1b and of the default fit, and their D4b score records
# (<KN_RUN2_OUT>/scores_d4b/karst/<rate>/<fit id>__score.rds); R/kn_l1dec_lib.R splits rmse_d0 of each fit and checks it
# against km_whole_landscape and against the stored score (tolerance 1e-10; a failure stops the run, exit 1, no table).
# Writes in <out>/<label>/ (the folder must not exist):
#   l1dec_rows.tsv      one row per data set read (it has a `split` column: read it through kn_dev_rows, rule 3)
#   l1dec_missing.tsv   planned data sets with a record missing (also has `split`)
#   l1dec_cells.tsv     item-3 style cells: group x rate set x ratio (total, centred, notwide) x pairs (all, acting)
#   l1dec_summary.tsv   group x rate set x effect size x reference widened (evaluable pairs)
#   l1dec_reading.tsv   the reading rule of the brief (iso named; chr and ctx beside)
#   checks.txt, manifest.tsv
# Setup in the order of rule 1 (PLAN_Ver6 5): kn_guard_install first (kn_boot_guard.R), packages and sources, then
# kn_split_guard_start() on the two task tables LAST; kn_split_guard_active() after the setup and before every read (rule 2).
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) kn_guard first
suppressPackageStartupMessages(library(digest))                                    # (2) packages and sources
if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
source(file.path(KN_STUDY, "R", "kn_split_guard.R"))
source(file.path(KN_STUDY, "R", "kn_run2_lib.R"))
source(file.path(KN_STUDY, "R", "kn_measures.R"))
source(file.path(KN_STUDY, "R", "kn_d4_score_lib.R"))
source(file.path(KN_STUDY, "R", "kn_d4_table_lib.R"))
source(file.path(KN_STUDY, "R", "kn_d4b_score_lib.R"))
source(file.path(KN_STUDY, "R", "kn_l1dec_lib.R"))
a <- commandArgs(trailingOnly = TRUE)
opt <- function(k, d = NULL) if (k %in% a) a[match(k, a) + 1L] else d
label <- opt("--label", format(Sys.time(), "%Y%m%dT%H%M%S")); out_opt <- opt("--out"); gb1_opt <- opt("--gb1-cells")
check_only <- "--check-only" %in% a
pos <- a[!(a %in% c("--label", "--out", "--gb1-cells", "--check-only", label, out_opt, gb1_opt))]
if (length(pos) != 3L) stop("usage: kn_l1dec.R OL1B_TABLE SCORE_TABLE TRUTH_CELLS [--label NAME] [--out DIR] [--gb1-cells FILE] [--check-only]", call. = FALSE)
if (!grepl("^[A-Za-z0-9_.-]+$", label)) stop("--label: letters, digits, _ . - only", call. = FALSE)
abs_path <- function(p) if (grepl("^/", p)) p else file.path(KN_STUDY, p)
ol1b_file <- abs_path(pos[[1L]]); score_file <- abs_path(pos[[2L]]); cells_file <- abs_path(pos[[3L]])
gb1_file <- if (is.null(gb1_opt)) NULL else abs_path(gb1_opt)
if (!is.null(gb1_file) && !file.exists(gb1_file)) stop("--gb1-cells: no file ", gb1_file, call. = FALSE)
code_files <- file.path(KN_STUDY, "R", c("kn_l1dec.R", "kn_l1dec_lib.R", "kn_measures.R", "kn_d4_score_lib.R", "kn_d4_table_lib.R",
                                         "kn_d4b_score_lib.R", "kn_run2_lib.R", "kn_split_guard.R", "kn_guard.R", "kn_boot_guard.R"))
code_hash <- kn_run2_sha_text(vapply(code_files, function(f) digest::digest(file = f, algo = "sha256"), ""))
sc <- kn_split_guard_start(score_file)                                             # (3) the task tables, through the guard,
ol <- kn_split_guard_start(ol1b_file); kn_run2_assert_guard()                      #     LAST setup step
if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)   # rule 2
stopifnot(all(c("dataset_id", "fit_id", "variant", "rate_id", "chunk") %in% names(sc)),
          all(c("dataset_id", "row_id", "variant", "rate_id", "condition_id", "base_seed") %in% names(ol)))
kd4_check_score_table(sc)

checks <- character(0)
note <- function(...) { s <- sprintf(...); checks <<- c(checks, s); cat(s, "\n", sep = "") }
note("L1-DEC %s, code hash %s, %s", KL1D$version, code_hash, format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z"))
note("%s: iso, lit1-3, all pairs: 'level shift' if the centred_xref ratio <= %.2f; else 'own states' if the centred not-widened ratio <= %.2f; else 'scatter' (total, plain centred and plain not-widened ratios beside, deciding nothing)",
     KL1D$reading_rule, KL1D$read_limit, KL1D$read_limit)

# ---- the planned rows ----
pl <- ol[ol$kind == "fit" & ol$method == "karst" & ol$variant == "O-L1b" & ol$n_tp == 2L, , drop = FALSE]
pl$group <- km_group_of(pl$condition_id)
n_all <- nrow(pl)
pl <- pl[pl$group %in% KL1D$groups & pl$rate_id %in% KL1D$rates, , drop = FALSE]
if (!nrow(pl)) stop("no planned O-L1b row (chr, ctx, iso; lit1-3, r1)", call. = FALSE)
if (anyDuplicated(pl$dataset_id)) stop("a data set has two O-L1b rows in the task table", call. = FALSE)
if (!all(pl$arm %in% c("oracle", "both"))) stop("an O-L1b row outside the oracle arm", call. = FALSE)
kd4_assert_arms(data.frame(arm = pl$arm, rate_level = pl$rate_id, row_id = pl$row_id))
pl$base_id <- as.character(pl$base_seed)
note("planned: %d O-L1b rows in %s; %d in chr, ctx, iso at lit1-3 and r1 (by group: %s; by rate: %s)", n_all, basename(ol1b_file), nrow(pl),
     paste(names(table(pl$group)), table(pl$group), sep = "=", collapse = " "), paste(names(table(pl$rate_id)), table(pl$rate_id), sep = "=", collapse = " "))
pick <- function(v) {
  x <- sc[sc$variant == v & sc$dataset_id %in% pl$dataset_id, , drop = FALSE]
  if (anyDuplicated(x$dataset_id)) stop(sprintf("the score table has two %s rows for one data set", v), call. = FALSE)
  x[match(pl$dataset_id, x$dataset_id), , drop = FALSE]
}
s_l1b <- pick("O-L1b"); s_def <- pick("default")
if (anyNA(s_l1b$dataset_id) || anyNA(s_def$dataset_id)) stop("a planned data set lacks its O-L1b or default row in the score table", call. = FALSE)
if (!all(s_l1b$fit_id == pl$row_id)) stop("the O-L1b fit ids of the two tables differ", call. = FALSE)
if (!all(s_def$arm %in% c("oracle", "both"))) stop("a default row of the score table is not of the oracle arm", call. = FALSE)
note("score table %s: every planned data set has one O-L1b row (same fit id) and one default row of the oracle arm", basename(score_file))

cells_tc <- utils::read.delim(cells_file, stringsAsFactors = FALSE, quote = "", comment.char = "", colClasses = "character")
if ("split" %in% names(cells_tc)) cells_tc <- kn_dev_rows(cells_tc)
note("truth cells %s: %d rows", basename(cells_file), nrow(cells_tc))
gb1 <- NULL
if (!is.null(gb1_file)) {
  gb1 <- utils::read.delim(gb1_file, stringsAsFactors = FALSE, quote = "", comment.char = "")
  if ("split" %in% names(gb1)) gb1 <- kn_dev_rows(gb1)
  note("G-B1 cells %s: %d rows (sha256 %s)", basename(gb1_file), nrow(gb1), digest::digest(file = gb1_file, algo = "sha256"))
} else note("G-B1 cells: not given (no G-B1 check)")
if (check_only) { note("check only: nothing read, nothing written"); quit(status = 0L) }

run2_root <- Sys.getenv("KN_RUN2_OUT", file.path(KN_OUT, "run2"))
odir <- file.path(if (is.null(out_opt)) file.path(run2_root, "l1dec") else out_opt, label)
if (dir.exists(odir)) stop("the output folder exists: ", odir, " (never overwritten; give another --label)", call. = FALSE)
dir.create(odir, recursive = TRUE, showWarnings = FALSE)
refuse <- function(msg) { cat(c(checks, paste("REFUSED:", msg)), sep = "\n", file = file.path(odir, "checks.txt")); stop(msg, call. = FALSE) }

# ---- the reads, one data set at a time ----
exists2 <- function(f) file.exists(f) && file.exists(paste0(f, ".run.tsv"))
rows <- list(); miss <- list(); repro_fail <- character(0); n_read <- 0L
t0 <- proc.time()[["elapsed"]]
kn_run2_assert_guard()                                                             # rule 2, before the read loop
for (i in seq_len(nrow(pl))) {
  row <- pl[i, ]
  tf <- kd4_truth_file(run2_root, s_def[i, ])
  fd <- kd4_fit_file(run2_root, s_def[i, ]); fl <- kd4_fit_file(run2_root, s_l1b[i, ])
  sd_f <- kd4b_score_file(run2_root, s_def[i, ]); sl_f <- kd4b_score_file(run2_root, s_l1b[i, ])
  have <- c(truth = exists2(tf), fit_default = exists2(fd), fit_ol1b = exists2(fl), score_default = exists2(sd_f), score_ol1b = exists2(sl_f))
  if (!all(have)) { miss[[length(miss) + 1L]] <- kl1d_missing_row(row, paste(names(have)[!have], collapse = "+")); next }
  kn_run2_assert_guard()
  trec <- readRDS(tf); f_def <- readRDS(fd); f_l1b <- readRDS(fl); r_def <- readRDS(sd_f); r_l1b <- readRDS(sl_f)
  n_read <- n_read + 1L
  r <- tryCatch(kl1d_dataset_row(row, trec, f_def, f_l1b, r_def, r_l1b), kl1d_reproduction = function(e) e)
  rm(trec, f_def, f_l1b, r_def, r_l1b)
  if (inherits(r, "kl1d_reproduction")) { repro_fail <- c(repro_fail, conditionMessage(r)); next }
  rows[[length(rows) + 1L]] <- r
  if (i %% 250L == 0L) cat(sprintf("  %d of %d data sets (%.0f s)\n", i, nrow(pl), proc.time()[["elapsed"]] - t0))
}
note("read: %d of %d planned data sets (%.0f s); missing a record: %d", n_read, nrow(pl), proc.time()[["elapsed"]] - t0, length(miss))
if (length(repro_fail)) {
  note("reproduction assertion (tolerance %g): FAILED for %d data set(s); first: %s", KL1D$tol, length(repro_fail), repro_fail[1L])
  refuse(sprintf("rmse_d0 not reproduced for %d data set(s): no table is written", length(repro_fail)))
}
note("reproduction assertion (tolerance %g): PASS for all %d data sets read (per-state errors = km_whole_landscape = stored score, both fits)", KL1D$tol, n_read)
rows <- if (length(rows)) do.call(rbind, rows) else refuse("no data set could be read")
miss <- if (length(miss)) do.call(rbind, miss) else NULL

# ---- consequence 4, as G-B1 (kd4_join_truth_cells) ----
j <- kd4_join_truth_cells(data.frame(condition_id = rows$condition_id, design_id = rows$design_id, generator = rows$generator,
                                     rate_level = rows$rate_id, truth_valid = rows$truth_valid, stringsAsFactors = FALSE), cells_tc)
rows$truth_valid_object <- j$truth_valid_object; rows$truth_cell_invalid <- j$truth_cell_invalid; rows$truth_valid <- j$truth_valid
note("consequence 4 joined: %d of %d rows in a labelled cell; truth valid %d", sum(rows$truth_cell_invalid), nrow(rows), sum(rows$truth_valid))
note("states: median distance-0 states %g, median widened among them %g; reference state widened in %d, in the distance-0 set in %d of %d rows",
     stats::median(rows$n_d0), stats::median(rows$n_wide_d0), sum(rows$reference_wide %in% TRUE), sum(rows$reference_in_d0 %in% TRUE), nrow(rows))

planned <- data.frame(dataset_id = pl$dataset_id, base_id = pl$base_id, group = pl$group, rate_id = pl$rate_id, stringsAsFactors = FALSE)
cells <- kl1d_cells(rows, planned)
summ <- kl1d_summary(rows, planned)
if (!is.null(gb1)) {
  r_g <- tryCatch(kl1d_check_gb1(cells, gb1), kl1d_gb1_mismatch = function(e) e)
  if (inherits(r_g, "kl1d_gb1_mismatch")) refuse(paste("G-B1 check FAILED:", conditionMessage(r_g)))
  for (x in r_g) note("%s", x)
}
reading <- kl1d_reading(cells)
for (k in seq_len(nrow(reading))) note("reading %s (%s; %s): centred_xref %.4f (%d pairs, %d base), centred not widened %.4f (%d pairs, %d base); beside: total %.4f, centred %.4f, not widened %.4f -> %s",
                                       reading$group[k], reading$role[k], reading$reading_rule[k],
                                       reading$median_centred_xref[k], reading$n_pairs_centred_xref[k], reading$n_base_centred_xref[k],
                                       reading$median_centred_notwide[k], reading$n_pairs_centred_notwide[k], reading$n_base_centred_notwide[k],
                                       reading$median_total_beside[k], reading$median_centred_beside[k], reading$median_notwide_beside[k], reading$reading[k])

kn_run2_write_tsv(rows, file.path(odir, "l1dec_rows.tsv"))
if (!is.null(miss)) kn_run2_write_tsv(miss, file.path(odir, "l1dec_missing.tsv"))
kn_run2_write_tsv(cells, file.path(odir, "l1dec_cells.tsv"))
kn_run2_write_tsv(summ, file.path(odir, "l1dec_summary.tsv"))
kn_run2_write_tsv(reading, file.path(odir, "l1dec_reading.tsv"))
cat(checks, sep = "\n", file = file.path(odir, "checks.txt"))
outs <- file.path(odir, c("l1dec_rows.tsv", if (!is.null(miss)) "l1dec_missing.tsv", "l1dec_cells.tsv", "l1dec_summary.tsv", "l1dec_reading.tsv", "checks.txt"))
ins <- c(ol1b_file, score_file, cells_file, gb1_file, code_files)
man <- data.frame(role = c(rep("input", length(ins)), rep("output", length(outs))), file = c(ins, outs),
                  sha256 = vapply(c(ins, outs), function(f) digest::digest(file = f, algo = "sha256"), ""), stringsAsFactors = FALSE)
kn_run2_write_tsv(man, file.path(odir, "manifest.tsv"))
cat(sprintf("L1-DEC done: %s\n", odir))
