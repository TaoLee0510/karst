# kn_d4b_tables.R -- the table step of D4b-tab: the G-B1 cells and verdict (step 1.5 of PLAN_Ver6 11.4, run in 1.10;
# design/D1b_OL1B.md, revision 1 with F2 decided, sha256 4fc848b0..., section 4). Adapted from R/kn_d4_tables.R (stage 2; not edited).
#
#   Rscript R/kn_d4b_tables.R TABLE TRUTH_CELLS --free-check DIR [--label NAME] [--out DIR] [--check-only] [--allow-missing]
#     TABLE        tasks_d4b_score.tsv of R/kn_d4b_make_score_table.R (absolute or relative to KN_STUDY)
#     TRUTH_CELLS  truth_cells.tsv of R/kn_run2_truth_counts.R (consequence 4 of DESIGN 11; as stage 2)
#     --label      name of the output folder (default: the time); --out output root (default <KN_RUN2_OUT>/d4b/tables)
#     --check-only only the completeness check; --allow-missing the missing fits are final (as stage 2, D3-T F2)
#     --free-check the output folder of R/kn_d4b_free_check.R over ALL rows of the O-L1b task table (absolute or relative to
#                  KN_STUDY); required unless --check-only (fix round 1, A3 of log/D4b_A.md: note 5.2's check before the tables).
#                  Its verdict must read PASS (or INCOMPLETE with --allow-missing and no difference), its rows must be exactly
#                  the O-L1b fits of TABLE, and the fits must still have the sha256 it saw (kd4b_check_free_check).
# Fix round 1 (log/D4b_A.md): reading B in force (KD4BT$reading, A1); A3 above; A4 the two acts fields of an O-L1b record must
# agree (kd4b_check_acts_fields); A5 a gate-file override is refused inside a Slurm job (SLURM_JOB_ID set).
# The output folder must not exist (a table or a check is never overwritten).
#
# REFUSES (no pair, no cell; ruling 1 of log/D2b_A.md, second part) unless log/gate_d2b_identity.txt reads PASS and names one
# value of every key, the stage-2 gate it names (stage2_gate_sha256) is log/gate_d2_identity.txt (sha256) and reads PASS for
# the same oracle build; and, once the scores are read, unless every O-L1b, O-L1b+B7b and B7b record names that build
# (extra$build_sha256, library hash, the stage-2 gate's build) and reference library, every default record's library hash is
# the stage-2 gate's reference_library_hash_e2, and every O-L1b record's method hash is the hash of the O-L1b files the gate
# names (KD4BT$method_files). The gate files are taken from KN_STUDY/log/; KN_D4B_GATE_D2B and KN_D4B_GATE_D2 name other
# files for the tests only (hpc/d4b_job.sh unsets both; checks.txt names the files used and their sha256).
#
# From the SCORE RECORDS ONLY (as stage 2: of a fit record only whether its file and completed run record exist, and its run
# record's result_sha256). Writes in <out>/<label>/:
#   gb1_cells.tsv                the 72 cells of note 4.4 (25 columns of level_rule_cells.tsv); `decides` per the reading in force
#   gb1_verdict.tsv              one row per group (patchy, chr, ctx, iso) and "any": readings A and B, `reading`, `passes`
#   gb1_cells_A.tsv, gb1_cells_B.tsv   the same cells with `decides` under each reading (only `decides` differs)
#   gb1_ceiling.tsv              O-L1b against the default and O-L1b+B7b against B7b on every measure of kd4_measures (R-large
#                                by edge set, RMSE, Spearman, coverage at distances 0-2, ...) by rate set x group; beside, table keys
#   gb1_acts.tsv                 states widened and acting share per O-L1b variant x group x rate level (beside)
#   stats.tsv, stats.rds         the statistics table (D1 9.3) with the O-L1b fields; it has a `split` column (rule 3)
#   health.tsv                   fit health (kd4_health) by rate level x arm x method x variant
#   missing.tsv, missing_shares.tsv, rerun_chunks.tsv, checks.txt, manifest.tsv   as stage 2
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
source(file.path(KN_STUDY, "R", "kn_d4_score_lib.R"))
source(file.path(KN_STUDY, "R", "kn_d4_table_lib.R"))
source(file.path(KN_STUDY, "R", "kn_d4b_score_lib.R"))
source(file.path(KN_STUDY, "R", "kn_d4b_table_lib.R"))
a <- commandArgs(trailingOnly = TRUE)
opt <- function(k, d = NULL) if (k %in% a) a[match(k, a) + 1L] else d
label <- opt("--label", format(Sys.time(), "%Y%m%dT%H%M%S")); out_opt <- opt("--out"); fc_opt <- opt("--free-check")
check_only <- "--check-only" %in% a; allow_missing <- "--allow-missing" %in% a
pos <- a[!(a %in% c("--label", "--out", "--check-only", "--allow-missing", "--free-check", label, out_opt, fc_opt))]
if (length(pos) != 2L) stop("usage: kn_d4b_tables.R TABLE TRUTH_CELLS --free-check DIR [--label NAME] [--out DIR] [--check-only] [--allow-missing]", call. = FALSE)
if (is.null(fc_opt) && !check_only) stop("--free-check DIR is required (A3: the free check of note 5.2 runs before the tables)", call. = FALSE)
if (nzchar(Sys.getenv("SLURM_JOB_ID")) && (nzchar(Sys.getenv("KN_D4B_GATE_D2B")) || nzchar(Sys.getenv("KN_D4B_GATE_D2"))))
  stop("a gate-file override (KN_D4B_GATE_*) is for the tests only and is refused inside a Slurm job (A5)", call. = FALSE)
abs_path <- function(p) if (grepl("^/", p)) p else file.path(KN_STUDY, p)
table_file <- abs_path(pos[[1L]]); cells_file <- abs_path(pos[[2L]])
gate_d2b_file <- Sys.getenv("KN_D4B_GATE_D2B", file.path(KN_STUDY, "log", "gate_d2b_identity.txt"))
gate_d2_file <- Sys.getenv("KN_D4B_GATE_D2", file.path(KN_STUDY, "log", "gate_d2_identity.txt"))
table_files <- file.path(KN_STUDY, "R", c("kn_d4b_tables.R", "kn_d4b_table_lib.R", "kn_d4b_score_lib.R", "kn_d4_table_lib.R", "kn_d4_score_lib.R",
                                          "kn_measures.R", "kn_run2_lib.R", "kn_split_guard.R", "kn_guard.R", "kn_boot_guard.R"))
code_hash <- kn_run2_sha_text(vapply(table_files, function(f) digest::digest(file = f, algo = "sha256"), ""))
tab <- kn_split_guard_start(table_file); kn_run2_assert_guard()                                             # (3) LAST setup step
if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)   # rule 2
stopifnot(all(c("dataset_id", "fit_id") %in% names(tab)))                          # names the ids: the static check sees a reader
kd4_check_score_table(tab)
if (!all(tab$variant %in% c(KD4B$reused, KD4B$variants))) stop("the score table holds a variant other than default, B7b, O-L1b, O-L1b+B7b", call. = FALSE)
run2_root <- Sys.getenv("KN_RUN2_OUT", file.path(KN_OUT, "run2"))
odir <- file.path(if (is.null(out_opt)) file.path(run2_root, "d4b", "tables") else out_opt, label)
if (dir.exists(odir)) stop("the output folder exists: ", odir, " (a table or a check is never overwritten; give another --label)", call. = FALSE)
checks <- character(0)
note <- function(...) { s <- sprintf(...); checks <<- c(checks, s); cat(s, "\n", sep = "") }
dir.create(odir, recursive = TRUE, showWarnings = FALSE)
refuse <- function(msg) { cat(c(checks, paste("REFUSED:", msg)), sep = "\n", file = file.path(odir, "checks.txt")); stop(msg, call. = FALSE) }

# ---- the gates first: no pair without a passed identity test (note 5; ruling 1 of log/D2b_A.md) ----
kn_run2_assert_guard()
if (!file.exists(gate_d2b_file)) refuse(paste0("G-B1 refused: no O-L1b identity gate ", gate_d2b_file, " (hpc/d2b_identity.sh writes it)"))
if (!file.exists(gate_d2_file)) refuse(paste0("G-B1 refused: no stage-2 identity gate ", gate_d2_file))
d2b <- kd4b_parse_gate(readLines(gate_d2b_file, warn = FALSE)); d2 <- kd4b_parse_gate(readLines(gate_d2_file, warn = FALSE))
d2b_sha <- digest::digest(file = gate_d2b_file, algo = "sha256"); d2_sha <- digest::digest(file = gate_d2_file, algo = "sha256")
note("gates: O-L1b %s (sha256 %s, verdict %s); stage 2 %s (sha256 %s, verdict %s)%s", gate_d2b_file, d2b_sha, d2b$verdict, gate_d2_file, d2_sha, d2$verdict,
     if (nzchar(Sys.getenv("KN_D4B_GATE_D2B")) || nzchar(Sys.getenv("KN_D4B_GATE_D2"))) " [gate files named by KN_D4B_GATE_*: test only]" else "")
gates <- tryCatch(kd4b_check_gate_files(d2b, d2, d2_sha), error = function(e) refuse(conditionMessage(e)))
method_hash <- tryCatch(kd4b_expected_method_hash(d2b, KN_STUDY), error = function(e) refuse(conditionMessage(e)))
note("gates: PASS; oracle build %s; reference library (default fits) %s; expected O-L1b method hash %s", gates$B, gates$H, method_hash)

# ---- completeness: one score per planned fit (as stage 2) ----
kn_run2_assert_guard()                                                             # rule 2, before the read loop
score_files <- kd4b_score_file(run2_root, tab)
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
kn_run2_write_tsv(miss, file.path(odir, "missing.tsv"))
rr <- miss[miss$class == "score missing", , drop = FALSE]
rerun <- data.frame(n_chunks = length(unique(rr$chunk)), n_fits = nrow(rr), chunks = kn_run2_compress(rr$chunk),
                    n_died_attempts = sum(rr$score_state == "started"), stringsAsFactors = FALSE)
kn_run2_write_tsv(rerun, file.path(odir, "rerun_chunks.tsv"))
note("planned fits: %d in %d chunks; scored: %d; fit missing (no completed fit record): %d; score missing (fit completed): %d (%d died attempts)",
     nrow(tab), length(unique(tab$chunk)), sum(scored), sum(miss$class == "fit missing"), nrow(rr), rerun$n_died_attempts)
if (nrow(rr)) {
  note(paste0("chunks with a completed fit and no completed score: %s. Read sacct first: exit 5 = stop and tell Tao; exit 1 = a defect; ",
              "TIMEOUT = tell Tao; NODE_FAIL is never resubmitted; only OUT_OF_MEMORY and exit 4 are rerun at the next tier (hpc/d4b_submit.sh TABLE --chunks LIST --mem TIER)"), rerun$chunks)
  if (!check_only) refuse("completed fits without a score: score these chunks first; no table written")
}
planned <- kd4_planned(tab)
msh <- kd4_missing_shares(planned, miss$fit_id[miss$class == "fit missing"])
kn_run2_write_tsv(msh, file.path(odir, "missing_shares.tsv"))
over <- msh[msh$share_missing > KD4T$missing_share, , drop = FALSE]
note("missing fits by rate level x arm x variant: largest share %.4f (%s %s %s: %d of %d); groups above 5%%: %d%s",
     msh$share_missing[1L], msh$rate_level[1L], msh$arm[1L], msh$variant[1L], msh$n_missing[1L], msh$n_planned[1L], nrow(over),
     if (nrow(over) && allow_missing) " (allowed: --allow-missing, the failures are final)" else "")
if (check_only) { cat(checks, sep = "\n", file = file.path(odir, "checks.txt")); cat("written:", odir, "\n"); quit(status = 0L) }
if (nrow(over) && !allow_missing)
  refuse(sprintf("%d rate level x arm x variant group(s) miss more than 5%% of their fits (largest %s %s %s: %.1f%%); no table written. If the failures are final, rerun with --allow-missing",
                 nrow(over), over$rate_level[1L], over$arm[1L], over$variant[1L], 100 * over$share_missing[1L]))

# ---- the score records ----
kn_run2_assert_guard()                                                             # rule 2, before the read loop
have <- which(scored)
rows <- lapply(have, function(i) {
  s <- readRDS(score_files[i])
  if (!identical(s$score_id, tab$row_id[i]) || !identical(s$fit_id, tab$fit_id[i])) stop("the score record ", score_files[i], " holds another fit", call. = FALSE)
  if (!identical(s[["d4tab_version", exact = TRUE]], KD4B$version)) stop("the score record ", score_files[i], " was not made by ", KD4B$version, call. = FALSE)
  r <- kd4b_stats_row(s)
  r$input_fit_sha256 <- if (is.null(s$input_sha256)) NA_character_ else unname(s$input_sha256["fit"])
  r$input_truth_sha256 <- if (is.null(s$input_sha256)) NA_character_ else unname(s$input_sha256["truth"])
  r
})
st <- kd4_bind_rows(rows); rm(rows)
kd4_check_stats(st)
# every score still matches what it was made from (stage 2's D3-T F4, option b): run records and score files only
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
  refuse(sprintf("%d score(s) no longer match their score record, fit or truth (first: %s); rescore their chunks (hpc/d4b_submit.sh --chunks LIST --supersede)",
                 length(bad), st$fit_id[bad[1L]]))
}
# A3: the free check of note 5.2 over every O-L1b fit, on the fits as they are now (run records only)
kn_run2_assert_guard()
fc_dir <- if (grepl("^/", fc_opt)) fc_opt else file.path(KN_STUDY, fc_opt)
fc_v <- file.path(fc_dir, "free_check_verdict.txt"); fc_t <- file.path(fc_dir, "free_check.tsv")
if (!file.exists(fc_v) || !file.exists(fc_t)) refuse(paste0("G-B1 refused: no free check in ", fc_dir, " (R/kn_d4b_free_check.R over all rows first)"))
fc <- utils::read.delim(fc_t, stringsAsFactors = FALSE, quote = "", comment.char = "", colClasses = "character")
all_now <- stats::setNames(vapply(paste0(fit_files, ".run.tsv"), function(f) if (file.exists(f)) rec_sha(f) else NA_character_, "", USE.NAMES = FALSE), tab$fit_id)
all_now[!fit_done] <- NA_character_
fcr <- tryCatch(kd4b_check_free_check(readLines(fc_v, warn = FALSE), fc, tab$fit_id[tab$variant %in% KD4B$variants], all_now, allow_missing),
                error = function(e) refuse(conditionMessage(e)))
note("free check (note 5.2, A3): %s (sha256 %s): %s over %d O-L1b fits (%d same, %d acting, %d not completed); every completed fit and partner unchanged since",
     fc_v, kn_run2_sha256(fc_v), fcr$verdict, fcr$n, fcr$n_same, fcr$n_acting, fcr$n_missing)
bp <- tab$beta_fit[match(st$fit_id, tab$fit_id)]
note("rate given = rate planned: %d of %d", sum(abs(as.numeric(st$beta_given) - bp) <= 1e-12 * abs(bp), na.rm = TRUE), nrow(st))
# stage 2's identity check (D3-T F1) on the four variants, then the records against the O-L1b gate (ruling 1)
idn <- tryCatch(kd4_check_identity(st), error = function(e) refuse(paste("G-B1 refused:", conditionMessage(e))))
note("identity (D3-T F1): %d default fits, one library hash %s; %d oracle fits (O-L1b, O-L1b+B7b, B7b), every gate PASS with reference %s, library = oracle build %s",
     idn$n_default, idn$H, idn$n_oracle, idn$H, idn$B)
rc <- tryCatch(kd4b_check_records(st, gates, method_hash), error = function(e) refuse(conditionMessage(e)))
note("identity against the O-L1b gate (ruling 1): %d oracle records name build %s; %d default records name reference %s; %d O-L1b records carry method hash %s (plug-in %s)",
     rc$n_oracle, gates$B, rc$n_default, gates$H, rc$n_ol1b, method_hash, rc$d2b_version)
gs <- st$gate_sha256[st$variant != "default"]
note("stage-2 gate sha256 named by the oracle records: %d of %d equal the stage-2 gate file (recorded, not a condition)", sum(gs %in% d2_sha), length(gs))
n_acts <- tryCatch(kd4b_check_acts_fields(st), error = function(e) refuse(conditionMessage(e)))
note("O-L1b records: oracle$acts[[O-L1b]] = oracle$O-L1b$acts on all %d records with the block (A4)", n_acts)
n_agree <- tryCatch(kd4b_check_pair_agreement(st), error = function(e) refuse(conditionMessage(e)))
note("O-L1b and O-L1b+B7b of one data set: acts, n_wide and the frame hash agree in all %d data sets with both blocks (note 4.2)", n_agree)
st$acts_level <- kd4b_acts_level(st)
hashes <- sort(unique(st$score_code_hash))
if (length(hashes) != 1L) refuse(sprintf("score records carry %d code hashes (%s): rescore with one code (KN_SUPERSEDE=1) before the tables", length(hashes), paste(substr(hashes, 1L, 12L), collapse = ", ")))
note("score code hash: %s (every record); measures rule version: %s; note: %s; statistics table %d rows, %d columns",
     hashes, paste(unique(st$measures_version), collapse = ", "), paste(unique(st$measures_note), collapse = ", "), nrow(st), ncol(st))
kn_run2_assert_guard()
cells_tc <- utils::read.delim(cells_file, stringsAsFactors = FALSE, quote = "", comment.char = "", colClasses = "character")
st <- kd4_join_truth_cells(st, cells_tc)
note("consequence 4 joined (%s): %d of %d rows in a cell labelled '%s'; truth valid after the join: %d (object flag alone: %d)",
     basename(cells_file), sum(st$truth_cell_invalid), nrow(st), KD4T$cell_label, sum(st$truth_valid), sum(st$truth_valid_object))
st$base_id <- as.character(st$base_id)

# ---- tables ----
health <- kd4_health(st, planned)
cells_A <- kd4b_gb1_cells(st, planned, "A")
cells_B <- cells_A; cells_B$decides <- (cells_B$item %in% c("item1", "item2", "item3") & cells_B$rate_set == "lit1-3") | cells_B$item == "item3_act"
cells <- if (KD4BT$reading == "A") cells_A else cells_B
gch <- attr(cells_A, "g_check")
note("G-B1 cells: %d (note 4.4: 72); deciding under the reading in force (%s): %d", nrow(cells), KD4BT$reading, sum(cells$decides))
mx <- suppressWarnings(max(gch$g_check, na.rm = TRUE))
note("check beside item 3 (note 4.3): |1 - median(g) - median(ratio)| at most %s over %d cells with a median (tolerance %g)",
     format(if (is.finite(mx)) mx else NA), sum(is.finite(gch$g_check)), KD4BT$check_tol)
if (is.finite(mx) && mx > KD4BT$check_tol) refuse("the ratio of item 3 does not match 1 - g (note 4.3)")
verdict <- kd4b_gb1_verdict(cells, KD4BT$reading, msh)
vA <- kd4b_gb1_verdict(cells_A, "A", msh); vB <- kd4b_gb1_verdict(cells_B, "B", msh)
if (!identical(vA$passes_A, verdict$passes_A) || !identical(vB$passes_B, verdict$passes_B)) refuse("the verdicts of the two readings disagree with the verdict file")
note("G-B1 (reading in force %s): %s; groups passing reading A: %s; reading B: %s; not evaluable: %d", KD4BT$reading,
     if (isTRUE(verdict$passes[verdict$group == "any"])) "PASSES" else "does not pass",
     ifelse(nzchar(verdict$groups_passed_A[verdict$group == "any"]), verdict$groups_passed_A[verdict$group == "any"], "none"),
     ifelse(nzchar(verdict$groups_passed_B[verdict$group == "any"]), verdict$groups_passed_B[verdict$group == "any"], "none"),
     verdict$n_groups_not_evaluable[verdict$group == "any"])
ceiling <- kd4_ceiling(st, planned, comparisons = kd4b_comparisons)
sh <- ceiling[ceiling$measure == "r_large_all", , drop = FALSE]
km <- match(paste(sh$group, sh$comparison, sh$rate_set), paste(cells$group, cells$item, cells$rate_set))
same <- !is.na(km) & mapply(function(i, j) isTRUE(all.equal(c(sh$median[i], sh$n_base[i], sh$n_datasets[i]), c(cells$median[j], cells$n_base[j], cells$n_datasets[j]))),
                            seq_len(nrow(sh)), km)
note("gb1_ceiling: %d cells; its R-large (all) cells against the G-B1 items 1 and 2: %d of %d with the same median, base landscapes and data sets (intervals: other keys)",
     nrow(ceiling), sum(same), sum(!is.na(km)))
if (!all(same[!is.na(km)])) refuse("a gb1_ceiling cell differs from the G-B1 cell of the same pairs")
acts <- kd4b_acts_summary(st)

outs <- c(cells = "gb1_cells.tsv", cells_A = "gb1_cells_A.tsv", cells_B = "gb1_cells_B.tsv", verdict = "gb1_verdict.tsv", ceiling = "gb1_ceiling.tsv",
          acts = "gb1_acts.tsv", stats = "stats.tsv", health = "health.tsv")
objs <- list(cells = cells, cells_A = cells_A, cells_B = cells_B, verdict = verdict, ceiling = ceiling, acts = acts, stats = st, health = health)
tsv_safe <- function(x) { for (k in names(x)) if (is.character(x[[k]])) x[[k]] <- ifelse(is.na(x[[k]]), NA_character_, kn_run2_clean(x[[k]])); x }
for (k in names(outs)) { o <- objs[[k]]; attr(o, "g_check") <- NULL; kn_run2_write_tsv(tsv_safe(o), file.path(odir, outs[[k]])) }
kn_run2_atomic_rds(st, file.path(odir, "stats.rds"))
cat(checks, sep = "\n", file = file.path(odir, "checks.txt"))
rel <- function(p) sub(paste0("^", KN_STUDY, "/"), "", p)
ins <- c(table_file, cells_file, gate_d2b_file, gate_d2_file, table_files, fc_v, fc_t)
of <- file.path(odir, c(outs, "stats.rds", "checks.txt", "missing.tsv", "missing_shares.tsv", "rerun_chunks.tsv"))
mf <- data.frame(role = c(rep("input", length(ins)), rep("output", length(of)), "score_code_hash", "table_code_hash", "reading"),
                 file = c(rel(ins), rel(of), "(every score record)", "(this run)", KD4BT$reading),
                 sha256 = c(vapply(c(table_file, cells_file), kn_run2_sha256, ""), d2b_sha, d2_sha,
                            vapply(table_files, function(f) digest::digest(file = f, algo = "sha256"), ""), kn_run2_sha256(fc_v), kn_run2_sha256(fc_t),
                            vapply(of, kn_run2_sha256, ""), hashes, code_hash, ""), stringsAsFactors = FALSE)
kn_run2_write_tsv(mf, file.path(odir, "manifest.tsv"))
cat("written:", odir, "\n")
