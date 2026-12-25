# kn_d5t_tables.R -- the table step of D5-tab (step 2.6a of PLAN_Ver6 11.4; design/D5_L2.md 7.4, 8, 9.2, 9.3). Adapted from
# R/kn_d4b_tables.R (stage 2b; not edited).
#
#   Rscript R/kn_d5t_tables.R STAGE TABLE TRUTH_CELLS [--free-check DIR] [--modes DIR] [--d8 DIR] [--label NAME] [--out DIR]
#                              [--check-only] [--allow-missing]
#     STAGE        nd   the N-d quantities of the calibration pass at every nu and for L2-S-cal: the --nd file of
#                       R/kn_d5_calibration.R freeze (TABLE: tasks_d5t_score_cal.tsv)
#                  d8   the checks of D8 per calibrated form, one verdict file per form (TABLE: tasks_d5t_score_d8.tsv;
#                       --free-check and --modes required)
#                  de8  the development criteria of note 9.2 and the choice of 9.3 (TABLE: tasks_d5t_score_de8.tsv;
#                       --free-check, --modes and --d8 required)
#     TABLE        the score table of the stage (absolute or relative to KN_STUDY), against d5t_score_tables_manifest_<stage>.tsv beside it
#     TRUTH_CELLS  truth_cells.tsv of R/kn_run2_truth_counts.R (consequence 4 of DESIGN 11; as stage 2)
#     --free-check the output folder of R/kn_d5t_check.R over TABLE: its verdict must read PASS (or INCOMPLETE with
#                  --allow-missing and no failure) for this TABLE (sha256), and every fit it compared (free_check.tsv and
#                  t1_check.tsv, rows of TABLE or not) must still have the run-record sha256 it saw (fix round 1, A9)
#     --modes      the output folder of R/kn_d5_modes_analyse.R (d5_modes_verdict.tsv, d5_modes_fits.tsv; not partial)
#     --d8         the output folder of this script's stage d8 (de8 only: a form enters DE8 only if its D8 line reads PASS, 9.3 item 1;
#                  fix round 1, A10: its verdict files must be outputs of its manifest.tsv, made under this calibration and tie)
#     --label      name of the output folder (default: the time); --out output root (default <KN_RUN2_OUT>/d5t/tables_<stage>)
#     --check-only only the completeness check; --allow-missing the missing fits are final (as stage 2, D3-T F2)
# The output folder must not exist (a table or a check is never overwritten).
#
# REFUSES (no cell) unless: log/gate_d5_identity.txt reads PASS and names one reference library, oracle build and L2 build;
# for d8 and de8 the frozen calibration exists, the ledger tie holds (R/kn_d5t_tie_lib.R) and is the tie the score table was
# made under; every record passes kd5t_check_identity (default fits: the gate's reference library; stage 2's B7b and O-L2: the
# oracle build under a stage-2 gate; L2 records: the gate as it is now, its L2 build, the frozen calibration's sha256 or NA
# exactly in the calibration pass and the CAL-T records); every score carries one code hash and still matches its score
# record, fit and truth. The gate, the calibration and the tie are read from KN_STUDY, or from KN_D5T_ROOT in the tests
# (refused inside a Slurm job; hpc/d5t_job.sh unsets it).
#
# From the SCORE RECORDS ONLY (of a fit record only whether its file and completed run record exist, and its run record's
# result_sha256). Writes in <out>/<label>/:
#   nd:  nd_for_freeze.tsv (columns nu, cell, arm, item, value: the --nd file; the three nu only, numeric values: fix round 1,
#        A4), nd_cells.tsv (every N-d cell, deciding and beside, the L2-S-cal cells included)
#   d8:  d8_cells.tsv (N-d and crossed cells of every form), d8_verdict_<form>.tsv (one per form; its last line "D8"),
#        d8_modes.tsv (the modes verdict per form and arm with the short-L2-start counts of log/D7.md F12)
#   de8: de8_cells.tsv, de8_health.tsv (dev-N-c), de8_verdict.tsv (per form; line "eligible"), de8_kept.txt (note 9.3),
#        de9_overshoot_beside.tsv (note 9.3 item 5, read at DE9; decides nothing here)
#   every stage: l2_stats.tsv and l2_events.tsv (beside; note 9.2, 11), health.tsv, stats.tsv and stats.rds (the statistics
#        table; it has a `split` column: rule 3), missing.tsv, missing_shares.tsv, rerun_chunks.tsv, checks.txt, manifest.tsv
# Setup in the order of rule 1: kn_guard_install first, packages and sources, kn_split_guard_start(<score table>) LAST;
# kn_split_guard_active() checked after the setup and before every read loop (rule 2).
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) kn_guard first
suppressPackageStartupMessages(library(digest))                                    # (2) packages and sources
if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))   # bootstrap (same result without)
source(file.path(KN_STUDY, "R", "kn_split_guard.R"))
source(file.path(KN_STUDY, "R", "kn_run2_lib.R"))
source(file.path(KN_STUDY, "R", "kn_measures.R"))
source(file.path(KN_STUDY, "R", "kn_e2_lib.R"))                                    # kn_e2_defect (kn_d5_frozen)
source(file.path(KN_STUDY, "R", "kn_d2_lib.R"))                                    # kn_d2_file_sha256 (kn_d5_frozen)
source(file.path(KN_STUDY, "R", "kn_d5_lib.R"))                                    # KD5, kn_d5_frozen
source(file.path(KN_STUDY, "R", "kn_d4_score_lib.R"))
source(file.path(KN_STUDY, "R", "kn_d4_table_lib.R"))
source(file.path(KN_STUDY, "R", "kn_d4b_score_lib.R"))
source(file.path(KN_STUDY, "R", "kn_d4b_table_lib.R"))
source(file.path(KN_STUDY, "R", "kn_d5_analysis_lib.R"))
source(file.path(KN_STUDY, "R", "kn_d5t_score_lib.R"))
source(file.path(KN_STUDY, "R", "kn_d5t_tie_lib.R"))
source(file.path(KN_STUDY, "R", "kn_d5t_table_lib.R"))
a <- commandArgs(trailingOnly = TRUE)
opt <- function(k, d = NULL) if (k %in% a) a[match(k, a) + 1L] else d
vals <- c("--label", "--out", "--free-check", "--modes", "--d8")
label <- opt("--label", format(Sys.time(), "%Y%m%dT%H%M%S")); out_opt <- opt("--out")
fc_opt <- opt("--free-check"); modes_opt <- opt("--modes"); d8_opt <- opt("--d8")
check_only <- "--check-only" %in% a; allow_missing <- "--allow-missing" %in% a
pos <- a[!(a %in% c(vals, "--check-only", "--allow-missing", label, out_opt, fc_opt, modes_opt, d8_opt))]
usage <- "usage: kn_d5t_tables.R nd|d8|de8 TABLE TRUTH_CELLS [--free-check DIR] [--modes DIR] [--d8 DIR] [--label NAME] [--out DIR] [--check-only] [--allow-missing]"
if (length(pos) != 3L || !(pos[[1L]] %in% c("nd", "d8", "de8"))) stop(usage, call. = FALSE)
stage <- pos[[1L]]
sc_stage <- c(nd = "cal", d8 = "d8", de8 = "de8")[[stage]]
if (!check_only && stage != "nd" && (is.null(fc_opt) || is.null(modes_opt))) stop("stage ", stage, " needs --free-check DIR and --modes DIR", call. = FALSE)
if (!check_only && stage == "de8" && is.null(d8_opt)) stop("stage de8 needs --d8 DIR (note 9.3 item 1)", call. = FALSE)
abs_path <- function(p) if (grepl("^/", p)) p else file.path(KN_STUDY, p)
table_file <- abs_path(pos[[2L]]); cells_file <- abs_path(pos[[3L]])
root <- kd5t_root(KN_STUDY)
gate_file <- file.path(root, KD5$gate)
table_files <- file.path(KN_STUDY, "R", c("kn_d5t_tables.R", "kn_d5t_table_lib.R", "kn_d5t_tie_lib.R", "kn_d5t_score_lib.R", "kn_d5_analysis_lib.R",
                                          "kn_d5_lib.R", "kn_d4b_table_lib.R", "kn_d4b_score_lib.R", "kn_d4_table_lib.R", "kn_d4_score_lib.R",
                                          "kn_measures.R", "kn_run2_lib.R", "kn_split_guard.R", "kn_guard.R", "kn_boot_guard.R"))
code_hash <- kn_run2_sha_text(vapply(table_files, function(f) digest::digest(file = f, algo = "sha256"), ""))
tab <- kn_split_guard_start(table_file); kn_run2_assert_guard()                                             # (3) LAST setup step
if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)   # rule 2
stopifnot(all(c("dataset_id", "fit_id") %in% names(tab)))                          # names the ids: the static check sees a reader
kd4_check_score_table(tab)
if (!all(tab$purpose == KD5S$purpose) || !all(tab$stage == sc_stage)) stop("TABLE is not a D5-tab score table of stage ", sc_stage, call. = FALSE)
run2_root <- Sys.getenv("KN_RUN2_OUT", file.path(KN_OUT, "run2"))
odir <- file.path(if (is.null(out_opt)) file.path(run2_root, "d5t", paste0("tables_", stage)) else out_opt, label)
if (dir.exists(odir)) stop("the output folder exists: ", odir, " (a table or a check is never overwritten; give another --label)", call. = FALSE)
checks <- character(0)
note <- function(...) { s <- sprintf(...); checks <<- c(checks, s); cat(s, "\n", sep = "") }
dir.create(odir, recursive = TRUE, showWarnings = FALSE)
refuse <- function(msg) { cat(c(checks, paste("REFUSED:", msg)), sep = "\n", file = file.path(odir, "checks.txt")); stop(msg, call. = FALSE) }
if (nzchar(Sys.getenv("KN_D5T_ROOT"))) note("root of gate, calibration and tie: %s [KN_D5T_ROOT: test only]", root)

# ---- the gate, the freeze, the tie and the table's manifest first ----
kn_run2_assert_guard()
if (!file.exists(gate_file)) refuse(paste0("no L2 identity gate ", gate_file))
gate <- kd4b_parse_gate(readLines(gate_file, warn = FALSE)); gate_sha <- digest::digest(file = gate_file, algo = "sha256")
if (!identical(gate$verdict, "PASS")) refuse("the L2 identity gate does not read PASS (note 8.1 items 1-4; stop rule \"bit identity\")")
note("L2 gate %s: %s (sha256 %s)", gate_file, gate$verdict, gate_sha)
mfile <- file.path(dirname(table_file), sprintf("d5t_score_tables_manifest_%s.tsv", sc_stage))
if (!file.exists(mfile)) refuse(paste0("no manifest ", mfile))
smf <- utils::read.delim(mfile, stringsAsFactors = FALSE, colClasses = "character", quote = "", comment.char = "")
tsha <- kn_run2_sha256(table_file)
if (!identical(smf$sha256[smf$role == "output" & basename(smf$file) == basename(table_file)], tsha)) refuse("the score table is not the output its manifest names (sha256)")
fz <- NULL; tie <- NULL
if (stage != "nd") {
  fz <- kn_d5_frozen(study = root)
  if (is.null(fz)) refuse("no frozen calibration")
  tie <- tryCatch(kd5t_tie_check(root), error = function(e) refuse(conditionMessage(e)))
  if (!identical(smf$sha256[smf$role == "input" & basename(smf$file) == basename(KD5TIE$file)], tie$sha256)) refuse("the score table was made under another ledger tie")
  if (!identical(smf$sha256[smf$role == "input" & basename(smf$file) == basename(KD5$calibration_file)], fz$sha256)) refuse("the score table was made under another frozen calibration")
  note("frozen calibration sha256 %s: tau %s (%s), nu %s (%s); ledger tie holds (sha256 %s), the score table's", fz$sha256, format(fz$tau), fz$tau_status,
       format(fz$nu), fz$nu_status, tie$sha256)
}

# ---- completeness: one score per planned fit (as stage 2) ----
kn_run2_assert_guard()                                                             # rule 2, before the read loop
score_files <- kd5t_score_file(run2_root, tab)
s_done <- file.exists(score_files) & file.exists(paste0(score_files, ".run.tsv"))
s_any <- file.exists(score_files) | file.exists(paste0(score_files, ".run.tsv")) | file.exists(paste0(score_files, ".run.tsv.started"))
score_state <- ifelse(s_done, "completed", ifelse(s_any, "started", "absent"))
fit_files <- kd4_fit_file(run2_root, tab)
fit_done <- file.exists(fit_files) & file.exists(paste0(fit_files, ".run.tsv"))    # existence only; no fit is opened
scored <- score_state == "completed"
miss <- data.frame(task = tab$task, chunk = tab$chunk, fit_id = tab$fit_id, rate_id = tab$rate_id, arm = tab$arm, variant = tab$variant,
                   score_state = score_state, fit_completed = fit_done, stringsAsFactors = FALSE)[!scored, , drop = FALSE]
miss$class <- ifelse(miss$fit_completed, "score missing", "fit missing")
kn_run2_write_tsv(miss, file.path(odir, "missing.tsv"))
rr <- miss[miss$class == "score missing", , drop = FALSE]
kn_run2_write_tsv(data.frame(n_chunks = length(unique(rr$chunk)), n_fits = nrow(rr), chunks = kn_run2_compress(rr$chunk),
                             n_died_attempts = sum(rr$score_state == "started"), stringsAsFactors = FALSE), file.path(odir, "rerun_chunks.tsv"))
note("planned fits: %d in %d chunks; scored: %d; fit missing: %d; score missing (fit completed): %d", nrow(tab), length(unique(tab$chunk)), sum(scored),
     sum(miss$class == "fit missing"), nrow(rr))
if (nrow(rr) && !check_only) refuse("completed fits without a score: score these chunks first (rerun_chunks.tsv); no table written")
planned <- kd4_planned(tab)
planned$group <- km_group_of(planned$condition_id); planned$interval_days <- as.numeric(tab$interval_days)
msh <- kd4_missing_shares(planned, miss$fit_id[miss$class == "fit missing"])
kn_run2_write_tsv(msh, file.path(odir, "missing_shares.tsv"))
over <- msh[msh$share_missing > KD4T$missing_share, , drop = FALSE]
note("missing fits by rate level x arm x variant: largest share %.4f; groups above 5%%: %d%s", msh$share_missing[1L], nrow(over),
     if (nrow(over) && allow_missing) " (allowed: --allow-missing, the failures are final)" else "")
if (check_only) { cat(checks, sep = "\n", file = file.path(odir, "checks.txt")); cat("written:", odir, "\n"); quit(status = 0L) }
if (nrow(over) && !allow_missing) refuse(sprintf("%d rate level x arm x variant group(s) miss more than 5%% of their fits; rerun with --allow-missing if final", nrow(over)))

# ---- the score records ----
kd5t_stats_row <- function(s) {
  r <- kd4b_stats_row(s)
  for (k in KD5S$fit_cols) { v <- s[[k, exact = TRUE]]; r[[k]] <- if (is.null(v) || !length(v)) NA else v[[1L]] }
  c(r, as.list(s$l2))
}
kn_run2_assert_guard()                                                             # rule 2, before the read loop
have <- which(scored)
rows <- lapply(have, function(i) {
  s <- readRDS(score_files[i])
  if (!identical(s$score_id, tab$row_id[i]) || !identical(s$fit_id, tab$fit_id[i])) stop("the score record ", score_files[i], " holds another fit", call. = FALSE)
  if (!identical(s[["d4tab_version", exact = TRUE]], KD5S$version)) stop("the score record ", score_files[i], " was not made by ", KD5S$version, call. = FALSE)
  r <- kd5t_stats_row(s)
  r$input_fit_sha256 <- unname(s$input_sha256["fit"]); r$input_truth_sha256 <- unname(s$input_sha256["truth"])
  r
})
if (!length(rows)) refuse("no score record")
st <- kd4_bind_rows(rows); rm(rows)
kd4_check_stats(st)
kn_run2_assert_guard()
rec_sha <- function(f) { l <- readLines(f, warn = FALSE); v <- sub("^result_sha256\t", "", grep("^result_sha256\t", l, value = TRUE)); if (length(v)) v[length(v)] else NA_character_ }
sf <- score_files[have]
own <- vapply(sf, function(f) identical(kn_run2_sha256(f), rec_sha(paste0(f, ".run.tsv"))), NA, USE.NAMES = FALSE)
fit_now <- vapply(paste0(fit_files[have], ".run.tsv"), function(f) if (file.exists(f)) rec_sha(f) else NA_character_, "", USE.NAMES = FALSE)
tfiles <- paste0(kd4_truth_file(run2_root, tab[have, ]), ".run.tsv"); ut <- unique(tfiles)
tsh <- stats::setNames(vapply(ut, function(f) if (file.exists(f)) rec_sha(f) else NA_character_, "", USE.NAMES = FALSE), ut)
ok_fit <- !is.na(fit_now) & st$input_fit_sha256 == fit_now
ok_truth <- !is.na(tsh[tfiles]) & st$input_truth_sha256 == unname(tsh[tfiles])
note("scores against their inputs (run records only): score = its record %d of %d; fit unchanged %d; truth unchanged %d", sum(own), length(own),
     sum(ok_fit %in% TRUE), sum(ok_truth %in% TRUE))
if (!all(own) || !all(ok_fit %in% TRUE) || !all(ok_truth %in% TRUE)) refuse("scores no longer match their score record, fit or truth; rescore their chunks (--supersede)")
hashes <- sort(unique(st$score_code_hash))
if (length(hashes) != 1L) refuse(sprintf("score records carry %d code hashes: rescore with one code before the tables", length(hashes)))
note("score code hash %s; measures %s; statistics table %d rows, %d columns", hashes, paste(unique(st$measures_version), collapse = ", "), nrow(st), ncol(st))
bp <- tab$beta_fit[match(st$fit_id, tab$fit_id)]
note("rate given = rate planned: %d of %d", sum(abs(as.numeric(st$beta_given) - bp) <= 1e-12 * abs(bp), na.rm = TRUE), nrow(st))
idn <- tryCatch(kd5t_check_identity(st, gate, gate_sha, if (is.null(fz)) NA_character_ else fz$sha256, sc_stage), error = function(e) refuse(conditionMessage(e)))
note("identity (note 8.1): %d default fits on reference %s; %d references on oracle build %s; %d L2 records on L2 build %s under the gate now (%d with calibration NA: %s)",
     idn$n_default, idn$H, idn$n_ref, idn$B, idn$n_l2, idn$L, idn$n_cal_na, if (sc_stage == "cal") "the calibration pass" else "the CAL-T records")
mh <- unique(st[kd5t_is_l2(st$variant), c("variant", "fit_purpose", "fit_code_hash")])
note("fit code hashes of the L2 records by variant and purpose (recorded, not a condition; log/D6.md F7): %s",
     paste(sprintf("%s/%s %s", mh$variant, mh$fit_purpose, substr(mh$fit_code_hash, 1L, 12L)), collapse = "; "))

# ---- the free check (d8, de8) over this TABLE, on the fits as they are now ----
free <- list(verdict = "none", note = "", t1 = "none", t1_note = "")
if (stage != "nd") {
  kn_run2_assert_guard()
  fcd <- abs_path(fc_opt)
  fv <- file.path(fcd, "free_check_verdict.txt"); ft <- file.path(fcd, "free_check.tsv"); f1 <- file.path(fcd, "t1_check.tsv")
  if (!all(file.exists(c(fv, ft, f1)))) refuse(paste0("no free check in ", fcd, " (R/kn_d5t_check.R over TABLE first)"))
  vl <- readLines(fv, warn = FALSE); kv <- kd4b_parse_gate(vl)
  if (!identical(.kd4b_one(kv, "table_sha256"), tsha)) refuse("the free check was made on another score table")
  zero <- function(k) identical(.kd4b_one(kv, k), "0")
  fc_ok <- identical(vl[[1L]], "PASS") || (identical(vl[[1L]], "INCOMPLETE") && allow_missing && zero("mismatch") && zero("t1_differ") && zero("t1_conflict"))
  if (!fc_ok) refuse(sprintf("the free check reads %s; the tables need PASS (stop rule \"bit identity\" on a FAIL)", vl[[1L]]))
  fct <- utils::read.delim(ft, stringsAsFactors = FALSE, colClasses = "character", quote = "", comment.char = "")
  t1t <- utils::read.delim(f1, stringsAsFactors = FALSE, colClasses = "character", quote = "", comment.char = "")
  # fix round 1, A9: every fit the check compared, rows of TABLE or not (the L2-S-cal records of the T1 check; in de8 the O-L2
  # records), must still have the run-record sha256 the check saw
  now <- stats::setNames(fit_now, st$fit_id)
  sha_now <- function(id, rate) vapply(seq_along(id), function(i) {
    if (id[i] %in% names(now)) return(unname(now[[id[i]]]))
    f <- paste0(kn_run2_out_file(run2_root, list(kind = "fit", method = "karst", rate_id = rate[i], row_id = id[i])), ".run.tsv")
    if (file.exists(f)) rec_sha(f) else NA_character_
  }, "")
  kn_run2_assert_guard()
  seen <- rbind(data.frame(id = fct$fit_id, rate = fct$rate_id, sha = fct$fit_sha256, stringsAsFactors = FALSE),
                data.frame(id = fct$counterpart_id, rate = fct$rate_id, sha = fct$counterpart_sha256, stringsAsFactors = FALSE),
                if (nrow(t1t)) data.frame(id = c(t1t$fit_id, t1t$cal_id), rate = c(t1t$rate_id, t1t$rate_id), sha = c(t1t$fit_sha256, t1t$cal_sha256), stringsAsFactors = FALSE))
  seen <- seen[!is.na(seen$sha) & !is.na(seen$id) & nzchar(seen$id), , drop = FALSE]
  seen <- seen[!duplicated(paste(seen$id, seen$sha)), , drop = FALSE]
  changed <- seen$sha != sha_now(seen$id, seen$rate)
  if (any(changed %in% c(TRUE, NA))) refuse(sprintf("%d fit(s) changed after the free check (first: %s): run it again", sum(changed %in% c(TRUE, NA)), seen$id[changed %in% c(TRUE, NA)][1L]))
  free <- list(verdict = vl[[1L]], note = paste(vl[-1L][grepl("^(same|mismatch|not_comparable|missing|beside_mismatch)=", vl[-1L])], collapse = ", "),
               t1 = .kd4b_one(kv, "t1"), t1_note = paste(vl[-1L][grepl("^t1_", vl[-1L])], collapse = ", "))
  note("free check %s (sha256 %s): %s (%s); T1 reproduction %s (%s); all %d fits it compared unchanged since", fv, kn_run2_sha256(fv), free$verdict, free$note, free$t1, free$t1_note, nrow(seen))
}

kn_run2_assert_guard()
cells_tc <- utils::read.delim(cells_file, stringsAsFactors = FALSE, quote = "", comment.char = "", colClasses = "character")
st <- kd4_join_truth_cells(st, cells_tc)
st$base_id <- as.character(st$base_id); st$group <- km_group_of(st$condition_id); st$interval_days <- as.numeric(st$interval_days)
note("consequence 4 joined (%s): %d rows in a truth-invalid cell; truth valid %d of %d", basename(cells_file), sum(st$truth_cell_invalid), sum(st$truth_valid), nrow(st))

# ---- the modes analysis (d8, de8) ----
read_modes <- function() {
  md <- abs_path(modes_opt)
  fv <- file.path(md, "d5_modes_verdict.tsv"); ff <- file.path(md, "d5_modes_fits.tsv")
  if (!all(file.exists(c(fv, ff)))) refuse(paste0("no modes analysis in ", md))
  kn_run2_assert_guard()
  v <- utils::read.delim(fv, stringsAsFactors = FALSE, quote = "", comment.char = "", colClasses = "character")   # A1: no logical "T"
  f <- utils::read.delim(ff, stringsAsFactors = FALSE, quote = "", comment.char = "", colClasses = "character")
  note("modes analysis %s: verdict sha256 %s, fits sha256 %s", md, kn_run2_sha256(fv), kn_run2_sha256(ff))
  list(verdict = v, fits = f, files = c(fv, ff))
}

# ---- tables ----
health <- kd4_health(st, planned)
outs <- list(health = health, stats = st, l2_stats = kd5t_l2_stats(st), l2_events = kd5t_events(st))
extra_in <- character(0)
if (stage == "nd") {
  forms <- KD5S$cal_variants
  cells <- do.call(rbind, lapply(forms, function(f) kd5t_nd_cells(st, planned, f, "cal")))
  nd <- kd5t_nd_for_freeze(cells)
  if (!all(KD5$nu_grid %in% suppressWarnings(as.numeric(nd$nu)))) refuse("the N-d table lacks a nu of the grid")
  if (!identical(names(nd), c("nu", "cell", "arm", "item", "value"))) refuse("the N-d table does not have the columns nu, cell, arm, item, value")
  d <- cells[cells$decides, , drop = FALSE]
  for (f in forms) note("N-d of %s (beside the freeze, deciding nothing): %d of %d cells pass 8.3 (%s)", f, sum(d$status[d$form == f] == "pass"), sum(d$form == f),
                        paste(sprintf("%s/%s/%s %s", d$arm[d$form == f], d$cell[d$form == f], d$item[d$form == f], d$status[d$form == f]), collapse = "; "))
  outs$nd_cells <- cells; outs$nd_for_freeze <- nd
} else if (stage == "d8") {
  forms <- kd5t_forms(fz)
  mo <- read_modes(); extra_in <- mo$files
  cells <- list(); mrows <- list()
  for (f in forms) {
    cf <- rbind(kd5t_nd_cells(st, planned, f, "d8"), kd5t_crossed_cells(st, planned, f, "d8"))
    md <- tryCatch(kd5t_modes_rows(mo$verdict, mo$fits, f), error = function(e) refuse(conditionMessage(e)))
    v <- kd5t_d8_verdict(f, cf, md, free)
    outs[[paste0("d8_verdict_", kn_run2_vtag(f))]] <- v
    cells[[f]] <- cf; mrows[[f]] <- md
    note("D8 of %s: %s (%d of %d deciding items pass; failing: %s)", f, v$value[v$check == "D8"], sum(v$status[v$decides] == "pass"), sum(v$decides),
         paste(utils::head(paste(v$check, v$item, v$arm)[v$decides & v$status != "pass"], 8L), collapse = "; "))
  }
  outs$d8_cells <- do.call(rbind, cells); outs$d8_modes <- do.call(rbind, mrows)
} else {
  forms_fz <- kd5t_forms(fz)
  forms <- intersect(forms_fz, unique(st$variant))
  d8d <- abs_path(d8_opt)
  # fix round 1, A10: the D8 folder's verdicts are the outputs of its manifest, made under this frozen calibration and this tie
  kn_run2_assert_guard()
  d8m_file <- file.path(d8d, "manifest.tsv")
  if (!file.exists(d8m_file)) refuse(paste0("no manifest.tsv in the D8 folder ", d8d))
  d8m <- utils::read.delim(d8m_file, stringsAsFactors = FALSE, colClasses = "character", quote = "", comment.char = "")
  insha <- function(b) d8m$sha256[d8m$role == "input" & basename(d8m$file) == b]
  if (!identical(insha(basename(KD5$calibration_file)), fz$sha256) || !identical(insha(basename(KD5TIE$file)), tie$sha256))
    refuse("the D8 folder was made under another frozen calibration or another ledger tie (A10)")
  extra_in <- c(extra_in, d8m_file)
  passed <- vapply(forms, function(f) {
    vf <- file.path(d8d, paste0("d8_verdict_", kn_run2_vtag(f), ".tsv"))
    if (!file.exists(vf)) return(FALSE)
    if (!identical(d8m$sha256[d8m$role == "output" & basename(d8m$file) == basename(vf)], kn_run2_sha256(vf)))
      refuse(sprintf("%s is not the output its folder's manifest names (A10)", basename(vf)))
    v <- utils::read.delim(vf, stringsAsFactors = FALSE, quote = "", comment.char = "", colClasses = "character")
    extra_in <<- c(extra_in, vf)
    any(v$check == "D8" & v$value == "PASS")
  }, NA)
  note("forms in the DE8 table: %s; passed D8 (%s): %s", paste(forms, collapse = ", "), d8d, paste(forms[passed], collapse = ", "))
  if (!any(passed)) refuse("no form of the DE8 table passed D8 (note 9.3 item 1)")
  forms <- forms[passed]
  mo <- read_modes(); extra_in <- c(extra_in, mo$files)
  cells <- list(); ncs <- list(); vs <- list(); ov <- list()
  for (f in forms) {
    cf <- kd5t_de8_cells(st, planned, f)
    nc <- kd5t_dev_nc(health, f)
    md <- tryCatch(kd5t_modes_rows(mo$verdict, mo$fits, f), error = function(e) refuse(conditionMessage(e)))
    vs[[f]] <- kd5t_de8_verdict(f, cf, nc, md)
    cells[[f]] <- cf; ncs[[f]] <- nc
    for (as in list(c("oracle", "lit1-3"), c("default", "lit1-3")))
      ov[[length(ov) + 1L]] <- .kd5t_row(kd5t_level_cell(kd5t_rows(st, as[1L], as[2L]), kd5t_rows(planned, as[1L], as[2L]), f, "r_large_all", KD5TT$overshoot_max,
                                                          kd5t_key("de8", f, "overshoot", "r_large_all", as[1L], as[2L], "chr"), "chr"),
                                         "de8", f, "DE9 overshoot (9.3 item 5; beside)", "r_large_all", as[1L], as[2L], "chr", FALSE)
    note("DE8 of %s: eligible %s (%s)", f, vs[[f]]$status[vs[[f]]$criterion == "eligible"],
         paste(sprintf("%s %s", vs[[f]]$criterion, vs[[f]]$status), collapse = ", "))
  }
  verd <- do.call(rbind, vs)
  kept <- kd5t_keep(verd)
  note("kept form (note 9.3): %s (%s)", if (is.na(kept$kept)) "none" else kept$kept, kept$reason)
  outs$de8_cells <- do.call(rbind, cells); outs$de8_health <- do.call(rbind, ncs); outs$de8_verdict <- verd
  outs$de9_overshoot_beside <- do.call(rbind, ov)
  writeLines(c(if (is.na(kept$kept)) "none" else kept$kept, kept$reason), file.path(odir, "de8_kept.txt"))
}

tsv_safe <- function(x) { for (k in names(x)) if (is.character(x[[k]])) x[[k]] <- ifelse(is.na(x[[k]]), NA_character_, kn_run2_clean(x[[k]])); x }
for (k in names(outs)) kn_run2_write_tsv(tsv_safe(outs[[k]]), file.path(odir, paste0(k, ".tsv")))
kn_run2_atomic_rds(st, file.path(odir, "stats.rds"))
cat(checks, sep = "\n", file = file.path(odir, "checks.txt"))
rel <- function(p) sub(paste0("^", KN_STUDY, "/"), "", p)
ins <- c(table_file, cells_file, gate_file, if (!is.null(fz)) c(file.path(root, KD5$calibration_file), tie$file),
         if (stage != "nd") file.path(abs_path(fc_opt), c("free_check_verdict.txt", "free_check.tsv", "t1_check.tsv")), extra_in, table_files)
of <- file.path(odir, c(paste0(names(outs), ".tsv"), "stats.rds", "checks.txt", "missing.tsv", "missing_shares.tsv", "rerun_chunks.tsv",
                        if (stage == "de8") "de8_kept.txt"))
mf <- data.frame(role = c(rep("input", length(ins)), rep("output", length(of)), "score_code_hash", "table_code_hash"),
                 file = c(rel(ins), rel(of), "(every score record)", "(this run)"),
                 sha256 = c(vapply(ins, function(f) digest::digest(file = f, algo = "sha256"), ""), vapply(of, kn_run2_sha256, ""), hashes, code_hash),
                 stringsAsFactors = FALSE)
kn_run2_write_tsv(mf, file.path(odir, "manifest.tsv"))
cat("written:", odir, "\n")
