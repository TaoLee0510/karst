# kn_d4_tables.R -- the table step of package D (step D4-tab; PLAN_Ver5 8.2, 11.3; D1 7, 8, 9.3).
#
#   Rscript R/kn_d4_tables.R TABLE TRUTH_CELLS [--label NAME] [--out DIR] [--check-only] [--allow-missing]
#     TABLE        tasks_d4_score.tsv of R/kn_d4_make_score_table.R (absolute or relative to KN_STUDY)
#     TRUTH_CELLS  truth_cells.tsv of R/kn_run2_truth_counts.R (consequence 4 of DESIGN 11; ruling M3)
#     --label      name of the output folder (default: the time)
#     --out        output root (default <KN_RUN2_OUT>/d4_tables)
#     --check-only only the completeness check: which fits have no score and which chunks to rerun; no table
#     --allow-missing  the missing fits are final failures: write the tables even when a rate level x arm x variant misses
#                  more than 5% of its fits (D3-T F2; name it in the submission log)
# The output folder must not exist (D3-T F3: a table or a check is never overwritten).
#
# From the SCORE RECORDS ONLY (never a fit's content; of a fit record only whether its file and completed run record exist,
# to tell a missing fit from a missing score). Writes in <out>/<label>/:
#   stats.tsv, stats.rds        the statistics table of D1 9.3: one row per KARST fit (score record), with truth_valid
#                               after the consequence-4 join (truth_valid_object, truth_cell_invalid beside) and acts_level.
#                               It has a `split` column: later looks go through kn_dev_rows (rule 3). fit_message is free
#                               text: read stats.tsv with quote = "", or use stats.rds (D3-T F15)
#   health.tsv                  fit health by rate level x arm x method x variant (D1 7.2; km_fit_health; lit4 included;
#                               "both" as its own arm), with the fits whose truth is not valid, the oracle fits whose options
#                               had nothing to act on, those whose own level option did not act (F7), status-ok fits without
#                               measures, and rebuild_gradient (median, largest, the two flags; D3_D2 F8)
#   ceiling.tsv                 paired gains of every comparison on every measure by arm x rate set x condition group
#                               (judged and beside; lit4 never; r1 beside, never pooled)
#   ceiling_strata.tsv          the level comparisons by patches crossed and by generator; L4 also by n_listed and by the
#                               majors' level gap (D3_D2 F4; beside)
#   missing_shares.tsv          missing fits per rate level x arm x variant (D3-T F2)
#   default_levels.tsv          the default fits' measures by arm x rate level (lit4 included, beside) x group (no gain)
#   evaluable.tsv               evaluable pairs (V13; D1 7.1) of the two rule measures, every reason counted
#   level_rule_cells.tsv, level_rule_verdict.tsv   km_level_rule: the R-large route for L1-L4 and L4's RMSE route (g*, V15)
#   missing.tsv                 planned fits without a score: "fit missing" (counted in health) or "score missing"
#   rerun_chunks.tsv            chunks with a completed fit but no completed score (rerun them with hpc/d4_submit.sh)
#   checks.txt, manifest.tsv    the checks run and their outcome; sha256 of the inputs, the code and the outputs
# Stops when the output folder exists; when a completed fit has no completed score (score the chunks first); when more than
# 5% of a group's fits are missing without --allow-missing (F2); when score records carry more than one code hash; when a
# score no longer matches its record, fit or truth (F4: run records only); when the default and oracle builds are not the
# identity-checked pair (F1); when arm "both" occurs outside r1 (D3 R2); or when a row has no consequence-4 cell.
# Setup in the order of rule 1: kn_guard_install first, packages and sources, kn_split_guard_start(<score table>) LAST;
# kn_split_guard_active() checked after the setup and before the read loop (rule 2).
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) kn_guard first
suppressPackageStartupMessages(library(digest))                                    # (2) packages and sources
if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))   # bootstrap (same result without)
source(file.path(KN_STUDY, "R", "kn_split_guard.R"))
source(file.path(KN_STUDY, "R", "kn_run2_lib.R"))
source(file.path(KN_STUDY, "R", "kn_measures.R"))
source(file.path(KN_STUDY, "R", "kn_d4_score_lib.R"))
source(file.path(KN_STUDY, "R", "kn_d4_table_lib.R"))
a <- commandArgs(trailingOnly = TRUE)
opt <- function(k, d = NULL) if (k %in% a) a[match(k, a) + 1L] else d
label <- opt("--label", format(Sys.time(), "%Y%m%dT%H%M%S")); out_opt <- opt("--out")
check_only <- "--check-only" %in% a; allow_missing <- "--allow-missing" %in% a
pos <- a[!(a %in% c("--label", "--out", "--check-only", "--allow-missing", label, out_opt))]
if (length(pos) != 2L) stop("usage: kn_d4_tables.R TABLE TRUTH_CELLS [--label NAME] [--out DIR] [--check-only] [--allow-missing]", call. = FALSE)
abs_path <- function(p) if (grepl("^/", p)) p else file.path(KN_STUDY, p)
table_file <- abs_path(pos[[1L]]); cells_file <- abs_path(pos[[2L]])
table_files <- file.path(KN_STUDY, "R", c("kn_d4_tables.R", "kn_d4_table_lib.R", "kn_d4_score_lib.R", "kn_measures.R", "kn_run2_lib.R", "kn_split_guard.R", "kn_guard.R", "kn_boot_guard.R"))
code_hash <- kn_run2_sha_text(vapply(table_files, function(f) digest::digest(file = f, algo = "sha256"), ""))
tab <- kn_split_guard_start(table_file); kn_run2_assert_guard()                                             # (3) LAST setup step
if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)   # rule 2
stopifnot(all(c("dataset_id", "fit_id") %in% names(tab)))                          # D3-T F5: names the ids, so the static check sees a reader
kd4_check_score_table(tab)
run2_root <- Sys.getenv("KN_RUN2_OUT", file.path(KN_OUT, "run2"))
odir <- file.path(if (is.null(out_opt)) file.path(run2_root, "d4_tables") else out_opt, label)
if (dir.exists(odir)) stop("the output folder exists: ", odir, " (a table or a check is never overwritten; give another --label)", call. = FALSE)   # D3-T F3
checks <- character(0)
note <- function(...) { s <- sprintf(...); checks <<- c(checks, s); cat(s, "\n", sep = "") }

# ---- completeness: one score per planned fit ----
kn_run2_assert_guard()                                                             # rule 2, before the read loop
score_files <- kd4_score_file(run2_root, tab)                                     # vectorised over the rows
# a score is complete when its record and its completed run record exist (the status is in the record itself); "started" =
# an attempt that died (a .run.tsv.started, or one of the two files without the other); "absent" otherwise
s_done <- file.exists(score_files) & file.exists(paste0(score_files, ".run.tsv"))
s_any <- file.exists(score_files) | file.exists(paste0(score_files, ".run.tsv")) | file.exists(paste0(score_files, ".run.tsv.started"))
score_state <- ifelse(s_done, "completed", ifelse(s_any, "started", "absent"))
fit_files <- kd4_fit_file(run2_root, tab)
fit_done <- file.exists(fit_files) & file.exists(paste0(fit_files, ".run.tsv"))    # existence only; no fit is opened
scored <- score_state == "completed"
miss <- data.frame(task = tab$task, chunk = tab$chunk, fit_id = tab$fit_id, rate_id = tab$rate_id, arm = tab$arm, variant = tab$variant,
                   score_state = score_state, fit_completed = fit_done, stringsAsFactors = FALSE)
miss <- miss[!scored, , drop = FALSE]
miss$class <- ifelse(miss$fit_completed, "score missing", "fit missing")
dir.create(odir, recursive = TRUE, showWarnings = FALSE)
kn_run2_write_tsv(miss, file.path(odir, "missing.tsv"))
rr <- miss[miss$class == "score missing", , drop = FALSE]
rerun <- data.frame(n_chunks = length(unique(rr$chunk)), n_fits = nrow(rr), chunks = kn_run2_compress(rr$chunk),
                    n_died_attempts = sum(rr$score_state == "started"), stringsAsFactors = FALSE)
kn_run2_write_tsv(rerun, file.path(odir, "rerun_chunks.tsv"))
note("planned KARST fits: %d in %d chunks; scored: %d; fit missing (no completed fit record): %d; score missing (fit completed): %d (%d died attempts)",
     nrow(tab), length(unique(tab$chunk)), sum(scored), sum(miss$class == "fit missing"), nrow(rr), rerun$n_died_attempts)
if (nrow(rr)) {
  note(paste0("chunks with a completed fit and no completed score: %s. Read this only after every task of the score array has a final ",
              "Slurm state, and read sacct first: exit 5 (guard refusal) = stop and tell Tao; exit 1 = a defect, read the .err, no rerun ",
              "before the cause is known; TIMEOUT = tell Tao; NODE_FAIL is never resubmitted (Slurm requeues it); only OUT_OF_MEMORY and ",
              "exit 4 are rerun, at the next tier (hpc/d4_submit.sh TABLE --chunks LIST --mem TIER)"), rerun$chunks)
  if (!check_only) { cat(checks, sep = "\n", file = file.path(odir, "checks.txt")); stop("completed fits without a score: score these chunks first; no table written", call. = FALSE) }
}
# D3-T F2: missing fits per rate level x arm x variant; above 5% the table step stops unless --allow-missing says the failures
# are final (PLAN 12, 13)
planned <- kd4_planned(tab)
msh <- kd4_missing_shares(planned, miss$fit_id[miss$class == "fit missing"])
kn_run2_write_tsv(msh, file.path(odir, "missing_shares.tsv"))
over <- msh[msh$share_missing > KD4T$missing_share, , drop = FALSE]
note("missing fits by rate level x arm x variant: largest share %.4f (%s %s %s: %d of %d); groups above 5%%: %d%s",
     msh$share_missing[1L], msh$rate_level[1L], msh$arm[1L], msh$variant[1L], msh$n_missing[1L], msh$n_planned[1L], nrow(over),
     if (nrow(over) && allow_missing) " (allowed: --allow-missing, the failures are final)" else "")
if (check_only) { cat(checks, sep = "\n", file = file.path(odir, "checks.txt")); cat("written:", odir, "\n"); quit(status = 0L) }
if (nrow(over) && !allow_missing) {
  cat(checks, sep = "\n", file = file.path(odir, "checks.txt"))
  stop(sprintf("%d rate level x arm x variant group(s) miss more than 5%% of their fits (largest %s %s %s: %.1f%%); no table written. If the failures are final, rerun with --allow-missing",
               nrow(over), over$rate_level[1L], over$arm[1L], over$variant[1L], 100 * over$share_missing[1L]), call. = FALSE)
}

# ---- the score records ----
kn_run2_assert_guard()                                                             # rule 2, before the read loop
have <- which(scored)
rows <- lapply(have, function(i) {
  s <- readRDS(score_files[i])
  if (!identical(s$score_id, tab$row_id[i]) || !identical(s$fit_id, tab$fit_id[i])) stop("the score record ", score_files[i], " holds another fit", call. = FALSE)
  r <- kd4_stats_row(s)
  r$input_fit_sha256 <- if (is.null(s$input_sha256)) NA_character_ else unname(s$input_sha256["fit"])
  r$input_truth_sha256 <- if (is.null(s$input_sha256)) NA_character_ else unname(s$input_sha256["truth"])
  r
})
st <- kd4_bind_rows(rows); rm(rows)
kd4_check_stats(st)
# D3-T F4 (option b): every score still matches what it was made from: the score file's sha256 = its run record's
# result_sha256, its fit's sha256 = the result_sha256 of the fit's completed run record, its truth's sha256 = the truth run
# record's. Run records and the score files only; no fit and no truth object is opened.
kn_run2_assert_guard()
rec_sha <- function(f) { l <- readLines(f, warn = FALSE); v <- sub("^result_sha256\t", "", grep("^result_sha256\t", l, value = TRUE)); if (length(v)) v[length(v)] else NA_character_ }
sf <- score_files[have]
own <- vapply(sf, function(f) identical(kn_run2_sha256(f), rec_sha(paste0(f, ".run.tsv"))), NA, USE.NAMES = FALSE)
fit_now <- vapply(paste0(fit_files[have], ".run.tsv"), function(f) if (file.exists(f)) rec_sha(f) else NA_character_, "", USE.NAMES = FALSE)
tfiles <- paste0(kd4_truth_file(run2_root, tab[have, ]), ".run.tsv"); ut <- unique(tfiles)
tsha <- stats::setNames(vapply(ut, function(f) if (file.exists(f)) rec_sha(f) else NA_character_, "", USE.NAMES = FALSE), ut)
truth_now <- unname(tsha[tfiles])
ok_fit <- !is.na(fit_now) & st$input_fit_sha256 == fit_now
ok_truth <- !is.na(truth_now) & st$input_truth_sha256 == truth_now
note("scores against their inputs (run records only): score file = its record %d of %d; fit unchanged %d of %d; truth unchanged %d of %d",
     sum(own), length(own), sum(ok_fit %in% TRUE), length(own), sum(ok_truth %in% TRUE), length(own))
if (!all(own) || !all(ok_fit %in% TRUE) || !all(ok_truth %in% TRUE)) {
  bad <- which(!(own & ok_fit %in% TRUE & ok_truth %in% TRUE))
  cat(checks, sep = "\n", file = file.path(odir, "checks.txt"))
  stop(sprintf("%d score(s) no longer match their score record, fit or truth (first: %s); rescore their chunks (hpc/d4_submit.sh --chunks LIST --supersede)",
               length(bad), st$fit_id[bad[1L]]), call. = FALSE)
}
# D3-T F10: the rate given = the rate planned (checked per fit by the score step; counted here)
bp <- tab$beta_fit[match(st$fit_id, tab$fit_id)]
note("rate given = rate planned: %d of %d", sum(abs(as.numeric(st$beta_given) - bp) <= 1e-12 * abs(bp), na.rm = TRUE), nrow(st))
# D3-T F1: bit identity of the two builds behind every pair
idn <- kd4_check_identity(st)
note("identity (D3-T F1): %d default fits, one library hash %s; %d oracle fits, every gate PASS with reference_library_hash_e2 = %s, library hash = oracle build %s",
     idn$n_default, idn$H, idn$n_oracle, idn$H, idn$B)
st$acts_level <- kd4_acts_level(st)                                                # D3-T F7
note("statistics table: %d rows, %d columns; KARST only; one row per fit id; arm 'both' exactly at r1 (D3 R2): checked", nrow(st), ncol(st))
hashes <- sort(unique(st$score_code_hash))
if (length(hashes) != 1L) stop("score records carry ", length(hashes), " code hashes (", paste(substr(hashes, 1L, 12L), collapse = ", "),
                               "): rescore with one code (KN_SUPERSEDE=1) before the tables", call. = FALSE)
note("score code hash: %s (every record); measures code rule version: %s; note in force: %s", hashes, paste(unique(st$measures_version), collapse = ", "),
     paste(unique(st$measures_note), collapse = ", "))
kn_run2_assert_guard()
cells <- utils::read.delim(cells_file, stringsAsFactors = FALSE, quote = "", comment.char = "", colClasses = "character")
st <- kd4_join_truth_cells(st, cells)
note("consequence 4 joined (%s): %d of %d rows in a cell labelled '%s'; truth valid after the join: %d (object flag alone: %d)",
     basename(cells_file), sum(st$truth_cell_invalid), nrow(st), KD4T$cell_label, sum(st$truth_valid), sum(st$truth_valid_object))
st$base_id <- as.character(st$base_id)

# ---- tables ----
health <- kd4_health(st, planned)
ceiling <- kd4_ceiling(st, planned)
note("ceiling cells: %d (rate sets %s; lit4 in none)", nrow(ceiling), paste(unique(ceiling$rate_set), collapse = ", "))
if (any(ceiling$rate_set == "lit4")) stop("lit4 in a gain statistic", call. = FALSE)
strata <- kd4_ceiling_strata(st)
deflev <- kd4_default_levels(st)
evaluable <- kd4_evaluable(ceiling)
lr <- kd4_level_rule(st, planned)
# the cells shared with the level rule give the same numbers in both tables
sh <- ceiling[ceiling$in_level_rule, , drop = FALSE]
lrk <- lr$cells$key
m <- match(sh$key, lrk)
same <- !is.na(m) & mapply(function(i, j) isTRUE(all.equal(c(sh$median[i], sh$ci_low[i], sh$ci_high[i], sh$n_base[i]),
                                                           c(lr$cells$median[j], lr$cells$ci_low[j], lr$cells$ci_high[j], lr$cells$n_base[j]))),
                            seq_len(nrow(sh)), m)
note("ceiling cells shared with the level rule: %d, equal in both tables: %d", nrow(sh), sum(same))
if (!all(same)) stop("a ceiling cell differs from the level rule's cell with the same key", call. = FALSE)
note("level rule: %s", paste(sprintf("%s %s (R-large: %s%s)", lr$verdict$level, ifelse(lr$verdict$goes_on, "goes on", "closes"),
                                     ifelse(nzchar(lr$verdict$rlarge_groups_passed), lr$verdict$rlarge_groups_passed, "none"),
                                     ifelse(is.na(lr$verdict$rmse_groups_passed), "", paste0("; RMSE: ", ifelse(nzchar(lr$verdict$rmse_groups_passed), lr$verdict$rmse_groups_passed, "none")))),
                             collapse = "; "))
note("rows of other methods left out by the level rule: %d", lr$n_rows_other_methods)
mk <- match(lr$cells$key, ceiling$key)                                              # D3-T F7: same pairs as the shared ceiling cell
lr$cells$n_a_not_acting <- ifelse(is.na(mk), 0L, ceiling$n_a_not_acting[mk])
lr$verdict$largest_missing_share <- msh$share_missing[1L]                           # D3-T F2
lr$verdict$largest_missing_group <- paste(msh$rate_level[1L], msh$arm[1L], msh$variant[1L])
lr$verdict$allow_missing <- allow_missing

outs <- c(stats = "stats.tsv", health = "health.tsv", ceiling = "ceiling.tsv", strata = "ceiling_strata.tsv", deflev = "default_levels.tsv",
          evaluable = "evaluable.tsv", lr_cells = "level_rule_cells.tsv", lr_verdict = "level_rule_verdict.tsv")
objs <- list(stats = st, health = health, ceiling = ceiling, strata = strata, deflev = deflev, evaluable = evaluable, lr_cells = lr$cells, lr_verdict = lr$verdict)
tsv_safe <- function(x) { for (k in names(x)) if (is.character(x[[k]])) x[[k]] <- ifelse(is.na(x[[k]]), NA_character_, kn_run2_clean(x[[k]])); x }   # no tab or newline inside a field
for (k in names(outs)) kn_run2_write_tsv(tsv_safe(objs[[k]]), file.path(odir, outs[[k]]))
kn_run2_atomic_rds(st, file.path(odir, "stats.rds"))
cat(checks, sep = "\n", file = file.path(odir, "checks.txt"))
rel <- function(p) sub(paste0("^", KN_STUDY, "/"), "", p)
ins <- c(table_file, cells_file, table_files)
of <- file.path(odir, c(outs, "stats.rds", "checks.txt", "missing.tsv", "missing_shares.tsv", "rerun_chunks.tsv"))
mf <- data.frame(role = c(rep("input", length(ins)), rep("output", length(of)), "score_code_hash", "table_code_hash"),
                 file = c(rel(ins), rel(of), "(every score record)", "(this run)"),
                 sha256 = c(vapply(c(ins, of), kn_run2_sha256, ""), hashes, code_hash), stringsAsFactors = FALSE)
kn_run2_write_tsv(mf, file.path(odir, "manifest.tsv"))
cat("written:", odir, "\n")
