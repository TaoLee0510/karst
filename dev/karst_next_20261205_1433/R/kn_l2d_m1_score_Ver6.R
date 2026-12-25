# L2D-M1 S4_fix (step M1.16, brief L2D_M1.S4_fix): Ver6 of R/kn_l2d_m1_score_Ver5.R (unchanged). The only change (marked `# L2D-M1 S4_fix`): kn_l2d_s_interval_for stops on stage core with interval bootstrap (core note item 4: the exact rule is fixed in code); everything else is Ver5 text.
# L2D-M1 S1 (step M1.16, code step S1, brief L2D_M1.S1; Ver4 is unchanged): Ver5 of kn_l2d_m1_score_Ver4.R for the core of stage M1 of line L2d. The rules are those of design/D2d_RATE_M1_core_decisions.md (sha256
# 2dfc9fb3102aa0d76afa9647325fa9102ce75fd090d82efffea2d34a1a28ed7b, items 4 to 7) on top of the rate note design/D2d_RATE_M1_r2.md (efaa61a2...). Every changed place is marked `# L2D-M1 S1`. What changed:
#  1. Interval switch (option --interval auto|bootstrap|exact; auto = bootstrap for stage timing and pilot, exact for stage core). `bootstrap` is Ver4's code path, unchanged (the pilot stays reproducible: outcome rows byte-equal
#     to Ver4's). `exact`: every outcome statistic that is a median of base-seed values gets the exact distribution-free order-statistic interval [X(r), X(n+1-r)] of the median (note items 4 and 7): r the largest rank with
#     P(B <= r-1) <= 576/32768, B ~ Binomial(n, 1/2), computed in code by integer arithmetic and checked against the note's table for n = 10 to 15 (kn_l2d_s_exact_check, run before every analysis). Words are read against the
#     margins exactly as before (kn_l2d_s_word). Fewer than 10 base seeds: the floor, unchanged; ABM-alfak: "table only", unchanged; more than 15 base seeds: STOP (the note does not cover it).
#     Q2-share keeps the bootstrap in both modes (note item 6; kn_l2d_s_share_core is unchanged). The settings table (bootstrap_settings_<stage>.tsv) names the rule of each row in `status`: `exact_order_statistic`
#     (with exact_rank, exact_n, exact_coverage; seed, n_boot and conf are NA) or `bootstrapped`. In bootstrap mode the settings table is Ver4's, column for column.
#  2. A second results root (option --also-label <pilot label>): the fit, forecast, target, truth and population files that are not found under --label are looked for under the pilot label, read only; a file present under
#     both labels is a STOP (defect). Without --also-label the lookup is Ver4's. The files taken from the second root are listed in also_label_reads_<stage>.tsv.
#  3. New outputs (note item 5; 16r (e)): per ok fit the three fitted scales (dosage, curvature, residual), the fitted intercept, the number of majors and their distance from the founder (the diploid karyotype: the summed
#     absolute copy-number difference from 2 over the 22 autosomes, per major; per fit the median and the maximum), all from extra$l2d_m1 of the stored fit record. Tables: fit_readouts_<stage>.tsv (one row per fit),
#     majors_founder_distance_<stage>.tsv (one row per major of a data set); table C1 gets the medians by cell and fit rule (ABM-alfak cells too). Table C5's CPU hours are read from an optional --sacct TSV exactly as in
#     Ver4 (made by step S2, not here): the hook copies the file to table_c5_cpu_hours_<stage>.tsv; the columns expected from that file (16r (e)): per kind of task the number of tasks, CPU hours, CPU hours per task,
#     longest wall time, MaxRSS and the number failed, monitors apart; the names are set by step S2 and are not checked here.
# L2D-M1 score fix3 (step M1.13d, request of the main session after log/L2D_M1.13e.md; Ver3 is unchanged): ADDS output only, no computation changes. New tables beside the old ones: `forecast_units_<stage>.tsv` (one row per evaluable
# forecast unit: the log score and the pairing keys), `per_base_seed_sb_<stage>.tsv` (the s_b of every outcome row Q1-Q4, in resampling order, with n per base seed and the row number of outcome_rows), `bootstrap_settings_<stage>.tsv`
# (key, seed, resampling call, statistic, quantile type, status per row) and `q34_unit_differences_<stage>.tsv` (the paired differences of every Q3/Q4 row by unit). `kn_l2d_s_outcome` and `kn_l2d_s_share` are the Ver3 functions, renamed `_core`
# (text unchanged) and wrapped to note the bootstrap settings. No `split` column and nothing of a record beyond these fields.
# L2D-M1 score fix2 (begin, step M1.13d, brief L2D_M1.13d; Ver2 is unchanged). Why: the first scoring job (job 25502550) read `truth_valid` and `scored_fit` at the TOP of the truth record; the truth task writes them in `rec$truth`
# (R/kn_run2_truth_lib.R 184-185, R/kn_l2d_m1_truth_task_Ver2.R 92-93), so every flag was NULL, read as FALSE without a message, and no data set was evaluable (every outcome row n_base = 0). What changed (each place is marked `L2D-M1 score fix2`):
#  1. the flags are read from `rec$truth` (kn_l2d_s_truth_read; only status and those two flags are used, nothing else of `rec$truth` is printed or kept); a record with status other than ok or a NULL $truth is "truth not valid" with a reason;
#  2. per cell, the fits with a truth record found / valid / not valid by reason are counted and printed; STOP (non-zero exit) when an ok fit has no truth file, or when a cell with ok fits has no evaluable data set (kn_l2d_s_truth_check);
#  3. first contact with real records: every skip in the pair tables, the level tables and the forecast units is counted with its reason (fits without a map, fits in error, records without read-outs, runs with no start cell, extinct horizons);
#     the cross-check reads the node table from `rec$truth` (Ver2 read it at the top: NULL), the populations are read once and slimmed, and a missing population file is a STOP with its path.
# L2D-M1 score fix2 (end)
# kn_l2d_m1_score_Ver4.R (Ver2 of this file: fix round L2D_M1.7_fix of kn_l2d_m1_score.R, unchanged; audit L2D_M1.8 findings 1, 2, 9, 10 and remarks 14 to 16) -- read-outs, outcome rows and comparison tables of stage M1 of line L2d (step M1.7; design/D2d_RATE_M1_r2.md, sha256
# efaa61a24e1906a48a89fdd30aa8bb816521db1933a05700bbee714e0e38568c, sections 7, 8, 9, 11).
#
#   Rscript R/kn_l2d_m1_score_Ver6.R --fits TABLE --stage pilot|core|timing [--label l2d_m1p_<date>|l2d_m1c_<date>] [--also-label l2d_m1p_<date>] [--interval auto|bootstrap|exact] [--out DIR] [--results DIR] [--populations DIR] [--datasets DIR] [--truths DIR] [--sacct FILE]   # L2D-M1 S1
#   source("R/kn_l2d_m1_score_Ver6.R")      (functions only; KN_STUDY must be set and R/kn_run2_lib.R, R/kn_l2d_rate_plugins_Ver2.R sourced first)
#
# What it reads: the M1 task tables (l2d_m1_fits.tsv, l2d_m1_forecasts.tsv, l2d_m1_datasets.tsv beside --fits; each through kn_split_guard_start), the fit and forecast
# records of the runner (fits/karst/<rate>/..., forecasts/..., the target records), the truth objects and, for the level tables, the populations. Every read follows
# kn_run2_assert_guard(). The weights come only from the frozen table (kn_l2d_rate_weights), the rates only from kn_l2d_beta_chr.
#
# Rules of note 7.1, as code:
#  * Pairing: every statistic is a difference of two fit rules (or engine rules) on the same data set. Unit: the base seed; s_b = the mean of the paired differences over its
#    evaluable data sets (Q1, Q2) or evaluable forecast units, a data set at a horizon (Q3, Q4); the statistic of a cell = the median over base seeds of s_b.
#  * Interval: 95% percentile interval of 10,000 resamples of the base seeds with replacement (a drawn base seed brings all its data sets, designs, conditions,
#    simulators and rates with it); seed key L2d|M1|boot|<stage>|<cell>|<statistic> through the study's seed formula.
#  * Reading rule (S-M0): UP: median above +m and lo above 0; DOWN: median below -m and hi below 0; NONE: lo >= -m and hi <= +m; UNCLEAR: anything else.
#  * Rows from the top: (1) `fail`: more than 5% of the cell's data sets have the fit under ONE rule of the pair ended in error where the fit under the other succeeded;
#    (2) UNCLEAR (counts): fewer than 10 base seeds hold an evaluable unit; (3) the word. The cells of ABM-alfak in the core (5 base seeds) are shown without an outcome row.
#  * Margins: m1 = 0.001 (Q1, Q2-curv, Q2-dos), m2 = 0.10 (Q2-scale), m3 = 0.01 (Q3, Q4). Q2-dos is read net of the efflux term e_c = 2 beta (w_c^A - w_c^B).
#  * C5: majors and domain must be equal across the fit rules of a data set (the plug-in records them): a difference is a STOP here.
#  * B4 (note 3.2): the kernel hash (`kernel_sha256`) must DIFFER between two ok fits of one data set under different rules; an equal hash (a patch that did not act), or a fit
#    without the hash, is a STOP here. Without it a patch that did nothing would read NONE everywhere (note 7.1, "Not by construction", point 2).
#  * One label (audit finding 6): the timing unit (base seed 165201) and the pilot are one round under the pilot label l2d_m1p_<date>; the pilot's tables hold the timing rows
#    (`stage` = timing). `--label l2d_m1p_<date>` (or l2d_m1c_<date>) sets --results, --truths and --populations to results_hpc/l2d/<label>/{run2,truths,populations}.
# Interpretations are listed in log/L2D_M1.7.md.

KL2DS <- list(
  version = "L2d M1 score Ver6 (design/D2d_RATE_M1_core_decisions.md 2dfc9fb3 on design/D2d_RATE_M1_r2.md efaa61a2)",   # L2D-M1 S1
  note_sha256 = "efaa61a24e1906a48a89fdd30aa8bb816521db1933a05700bbee714e0e38568c",
  core_note_sha256 = "2dfc9fb3102aa0d76afa9647325fa9102ce75fd090d82efffea2d34a1a28ed7b",   # L2D-M1 S1
  m1 = 0.001, m2 = 0.10, m3 = 0.01, fail_share = 0.05, floor = 10L, n_boot = 10000L, conf = 0.95, share_ref = 0.5, floor_exempt_generators = "abm_alfak",
  # L2D-M1 S1: the interval rule by stage; the exact rule (core note items 4 and 7): the tail of the n = 15 interval, 576/32768, and the range of n it is defined for; the note's own table (item 7) for the code check
  interval_default = c(timing = "bootstrap", pilot = "bootstrap", core = "exact"), exact_tail_num = 576, exact_tail_den = 32768, exact_n_range = c(10L, 15L),
  exact_note_table = data.frame(n = 10:15, r = c(2L, 2L, 2L, 3L, 3L, 4L), tail_num = c(11, 12, 13, 92, 106, 576), tail_den = c(1024, 2048, 4096, 8192, 16384, 32768), coverage4 = c(0.9785, 0.9883, 0.9937, 0.9775, 0.9871, 0.9648)),
  n_autosomes = 22L, founder_cn = 2L,
  horizons = c(11, 26, 70), dt_true = 0.1, depth_cells = c(`1` = 65, `2` = 220, `3` = 640), interval_days = c(`1` = 11, `2` = 26, `3` = 70),
  rules = c("wuni", "wlin3", "wlen", "wlin3rev", "wlenrev"),
  # pairs of fit rules read in Q1 and Q2 (S-M0 item 9) and pairs shown beside (no row)
  pairs = data.frame(true = c("wuni", "wuni", "wlin3", "wlin3", "wlen", "wlen"), A = c("wlen", "wlin3", "wlin3", "wlin3rev", "wlen", "wlenrev"), B = "wuni",
                     read = c(TRUE, FALSE, TRUE, FALSE, TRUE, FALSE), stringsAsFactors = FALSE),
  sentences = list(
    `Q1-move` = c(UP = "the steps move with the weight, in the derived direction", DOWN = "the steps move against the derived direction", NONE = "no material movement", UNCLEAR = "too little to tell"),
    `Q1-depth` = c(UP = "more movement with deeper draws", DOWN = "more movement with shallow draws", NONE = "no material difference by depth", UNCLEAR = "too little to tell"),
    `Q2-curv` = c(UP = "the curvature coefficients take it, in the derived direction", DOWN = "they move against it", NONE = "no material movement of curvature", UNCLEAR = "too little to tell"),
    `Q2-dos` = c(UP = "dosage rises with the weight beyond the efflux term", DOWN = "dosage falls with the weight beyond the efflux term", NONE = "no material movement of dosage beyond the efflux term", UNCLEAR = "too little to tell"),
    `Q2-scale` = c(UP = "a rule error inflates the scale", DOWN = "a rule error deflates the scale", NONE = "no material change of the scale", UNCLEAR = "too little to tell"),
    `Q3-gain` = c(UP = "the true rule helps", DOWN = "the true rule costs", NONE = "no material difference from W-uni", UNCLEAR = "too little to tell"),
    `Q3-cancel` = c(UP = "errors cancel in part: a uniform fit forecasts better with a uniform engine", DOWN = "no cancelling: the true engine is better also for a uniform fit",
                    NONE = "no material difference between the engines", UNCLEAR = "too little to tell"),
    `Q4-cost` = c(UP = "the wrong rule helps", DOWN = "the wrong rule costs", NONE = "no material difference from W-uni", UNCLEAR = "too little to tell")),
  sentence_fail = "The fit under %s fails in %.1f%% of the data sets where the fit under %s succeeds. That is a cost of the rule or of its plug-in. The accuracy rows of this pair are not read.",
  sentence_floor = "Too little to tell."
)

# ---- 1. Bootstrap and reading rule ---------------------------------------------------------------------------------------------------------------------
# The index matrix of the resamples of `n` base seeds (the study's seed formula; Mersenne-Twister / Inversion / Rejection; the caller's random state is restored).
kn_l2d_s_boot_idx <- function(n, key, n_boot = KL2DS$n_boot) {
  had <- exists(".Random.seed", envir = globalenv(), inherits = FALSE); old <- if (had) get(".Random.seed", envir = globalenv(), inherits = FALSE) else NULL; kind <- RNGkind()
  on.exit({ do.call(RNGkind, as.list(kind)); if (had) assign(".Random.seed", old, envir = globalenv()) else if (exists(".Random.seed", envir = globalenv(), inherits = FALSE)) rm(".Random.seed", envir = globalenv()) }, add = TRUE)
  RNGkind("Mersenne-Twister", "Inversion", "Rejection"); set.seed(kn_run2_seed(key))
  matrix(sample.int(n, n * n_boot, replace = TRUE), nrow = n_boot)
}
kn_l2d_s_row_medians <- function(v, idx) {
  d <- matrix(v[idx], nrow = nrow(idx))
  if (requireNamespace("matrixStats", quietly = TRUE)) matrixStats::rowMedians(d) else apply(d, 1L, stats::median)
}
kn_l2d_s_word <- function(M, lo, hi, m) {
  if (!all(is.finite(c(M, lo, hi)))) return("UNCLEAR")
  if (M > m && lo > 0) "UP" else if (M < -m && hi < 0) "DOWN" else if (lo >= -m && hi <= m) "NONE" else "UNCLEAR"
}
# L2D-M1 S1 (begin): the interval switch and the exact order-statistic interval (core note items 4 and 7).
KL2DS_MODE <- new.env(parent = emptyenv()); KL2DS_MODE$interval <- "bootstrap"                    # the rule the outcome rows use while kn_l2d_s_analyse runs (set there, reset on exit)
# The rule for a stage: `interval` = "auto" gives the stage's default (bootstrap for timing and pilot, exact for core); "bootstrap" or "exact" force it (the reproduction runs on the pilot).
kn_l2d_s_interval_for <- function(stage, interval = "auto") {
  if (!(length(interval) == 1L && interval %in% c("auto", "bootstrap", "exact"))) stop("--interval must be auto, bootstrap or exact", call. = FALSE)
  if (!(length(stage) == 1L && stage %in% names(KL2DS$interval_default))) stop("the stage must be timing, pilot or core", call. = FALSE)
  if (identical(stage, "core") && identical(interval, "bootstrap")) stop("STOP (L2D-M1 S4_fix): stage core does not take --interval bootstrap (core note item 4: the exact interval rule is fixed in code)", call. = FALSE)   # L2D-M1 S4_fix
  if (identical(interval, "auto")) unname(KL2DS$interval_default[stage]) else interval
}
# The rank r of the exact interval [X(r), X(n+1-r)] of the median of n values (n = 10 to 15; item 7): the largest r with P(B <= r-1) <= 576/32768, B ~ Binomial(n, 1/2). The comparison is in integers:
# sum_{j < r} C(n, j) * 32768 <= 576 * 2^n (all below 2^53, so exact). Returns r, the ranks, the tail as a fraction (numerator over 2^n) and the coverage 1 - 2 tail.
kn_l2d_s_exact_rank <- function(n) {
  n <- as.integer(n); rg <- KL2DS$exact_n_range
  if (length(n) != 1L || is.na(n) || n < rg[1L] || n > rg[2L]) stop(sprintf("STOP (L2D-M1 S1): the exact order-statistic interval is defined for %d to %d base seeds (core note item 7); this row has %s", rg[1L], rg[2L], if (length(n) == 1L) as.character(n) else "none"), call. = FALSE)
  cum <- cumsum(choose(n, 0:n))                                                                 # cum[j + 1] = sum_{i <= j} C(n, i)
  allowed <- cum * KL2DS$exact_tail_den <= KL2DS$exact_tail_num * 2^n
  r <- max(which(allowed))                                                                        # the sums grow with r, so the allowed ranks are 1..r
  list(n = n, r = r, lo_rank = r, hi_rank = n + 1L - r, tail_num = cum[r], tail_den = 2^n, tail = cum[r] / 2^n, coverage = 1 - 2 * cum[r] / 2^n)
}
kn_l2d_s_exact_table <- function(ns = KL2DS$exact_n_range[1L]:KL2DS$exact_n_range[2L]) {
  x <- lapply(ns, kn_l2d_s_exact_rank)
  data.frame(n = vapply(x, `[[`, 0L, "n"), r = as.integer(vapply(x, `[[`, 0, "r")), lo_rank = as.integer(vapply(x, `[[`, 0, "lo_rank")), hi_rank = as.integer(vapply(x, `[[`, 0, "hi_rank")),
             tail_num = vapply(x, `[[`, 0, "tail_num"), tail_den = vapply(x, `[[`, 0, "tail_den"), tail = vapply(x, `[[`, 0, "tail"), coverage = vapply(x, `[[`, 0, "coverage"))
}
# The check against the note's table (item 7): the ranks, the sums over 2^n and the coverage to four decimals must be the note's, for n = 10 to 15. A STOP on any difference.
kn_l2d_s_exact_check <- function() {
  got <- kn_l2d_s_exact_table(); nt <- KL2DS$exact_note_table
  same <- identical(got$n, nt$n) && identical(got$r, nt$r) && all(got$tail_num == nt$tail_num) && all(got$tail_den == nt$tail_den) && all(round(got$coverage, 4) == nt$coverage4) &&
    all(got$hi_rank == got$n + 1L - got$r) && all(got$tail <= KL2DS$exact_tail_num / KL2DS$exact_tail_den)
  if (!same) stop("STOP (L2D-M1 S1): the exact order-statistic ranks computed in code do not reproduce the table of core note item 7 (n = 10 to 15)", call. = FALSE)
  invisible(got)
}
# The interval of one row: X(r) and X(n+1-r) of the sorted finite values, with the rank record.
kn_l2d_s_exact_interval <- function(sb) {
  v <- sort(sb[is.finite(sb)]); rk <- kn_l2d_s_exact_rank(length(v))
  list(lo = v[rk$lo_rank], hi = v[rk$hi_rank], rank = rk)
}
# L2D-M1 S1 (end)
# One outcome row. `sb`: named numeric, one value per base seed (NA dropped). `fail`: NULL or list(share, rule, other) of the worst failing rule of the pair.
# Returns a one-row data frame: n_base, median, lo, hi, word, row, sentence.
kn_l2d_s_outcome_core <- function(sb, margin, statistic, key, fail = NULL, floor = KL2DS$floor, n_boot = KL2DS$n_boot, no_row = FALSE, interval = "bootstrap") {   # L2D-M1 score fix3: renamed _core, text unchanged; wrapped below; L2D-M1 S1: interval (the Ver4 text is the bootstrap branch)
  sb <- sb[is.finite(sb)]; n <- length(sb)
  out <- function(M, lo, hi, word, row, sentence) data.frame(n_base = n, median = M, lo = lo, hi = hi, word = word, row = row, sentence = sentence, stringsAsFactors = FALSE)
  if (no_row) return(out(if (n) stats::median(sb) else NA_real_, NA_real_, NA_real_, NA_character_, "table only (no outcome row)", "Shown as a table; the cell has fewer base seeds than the floor by construction."))
  if (!is.null(fail) && is.finite(fail$share) && fail$share > KL2DS$fail_share)
    return(out(NA_real_, NA_real_, NA_real_, NA_character_, "fail", sprintf(KL2DS$sentence_fail, fail$rule, 100 * fail$share, fail$other)))
  if (n < floor) return(out(if (n) stats::median(sb) else NA_real_, NA_real_, NA_real_, "UNCLEAR", "UNCLEAR (counts)", KL2DS$sentence_floor))
  if (identical(interval, "exact")) { e <- kn_l2d_s_exact_interval(sb); M <- stats::median(sb); w <- kn_l2d_s_word(M, e$lo, e$hi, margin); return(out(M, e$lo, e$hi, w, w, KL2DS$sentences[[statistic]][[w]])) }   # L2D-M1 S1: the exact interval; the role of the interval in the word is unchanged
  idx <- kn_l2d_s_boot_idx(n, key, n_boot)
  b <- kn_l2d_s_row_medians(unname(sb), idx)
  a <- (1 - KL2DS$conf) / 2; q <- stats::quantile(b, c(a, 1 - a), names = FALSE)
  M <- stats::median(sb); w <- kn_l2d_s_word(M, q[1L], q[2L], margin)
  out(M, q[1L], q[2L], w, w, KL2DS$sentences[[statistic]][[w]])
}
# Q2-share: the ratio of the median of Aq over the median of A1 (aligned base seeds), with the interval of the ratio (both medians recomputed in each resample);
# the reading rule with the reference 0.5 and no margin. `sb_aq`, `sb_a1`: aligned named vectors.
kn_l2d_s_share_core <- function(sb_aq, sb_a1, key, fail = NULL, floor = KL2DS$floor, n_boot = KL2DS$n_boot) {   # L2D-M1 score fix3: renamed _core, text unchanged; wrapped below
  ok <- is.finite(sb_aq) & is.finite(sb_a1); aq <- unname(sb_aq[ok]); a1 <- unname(sb_a1[ok]); n <- length(aq)
  out <- function(M, lo, hi, row, sentence) data.frame(n_base = n, median = M, lo = lo, hi = hi, word = NA_character_, row = row, sentence = sentence, stringsAsFactors = FALSE)
  if (!is.null(fail) && is.finite(fail$share) && fail$share > KL2DS$fail_share) return(out(NA_real_, NA_real_, NA_real_, "fail", sprintf(KL2DS$sentence_fail, fail$rule, 100 * fail$share, fail$other)))
  if (n < floor) return(out(NA_real_, NA_real_, NA_real_, "UNCLEAR (counts)", KL2DS$sentence_floor))
  idx <- kn_l2d_s_boot_idx(n, key, n_boot)
  r <- kn_l2d_s_row_medians(aq, idx) / kn_l2d_s_row_medians(a1, idx)
  a <- (1 - KL2DS$conf) / 2; q <- stats::quantile(r, c(a, 1 - a), names = FALSE, na.rm = TRUE)
  M <- stats::median(aq) / stats::median(a1)
  w <- if (is.finite(q[1L]) && q[1L] > KL2DS$share_ref) "mostly in curvature" else if (is.finite(q[2L]) && q[2L] < KL2DS$share_ref) "mostly elsewhere (residuals, dosage)" else "too little to tell"
  out(M, q[1L], q[2L], w, w)
}

# L2D-M1 score fix3 (begin): trace of the outcome rows. ADDS output only; no computation changes. `kn_l2d_s_outcome` and `kn_l2d_s_share` are the Ver3 functions renamed `_core` (their text is unchanged) wrapped by functions
# of the same name that call them and note the bootstrap's key, the number of base seeds and the row; the call sites of the row makers then register the per-base-seed values behind the row (kn_l2d_s_trace_row).
KL2DS_TRACE <- new.env(parent = emptyenv())
kn_l2d_s_trace_reset <- function() { KL2DS_TRACE$last <- NULL; KL2DS_TRACE$per_base <- list(); KL2DS_TRACE$boot <- list(); KL2DS_TRACE$units <- list(); invisible(NULL) }
kn_l2d_s_trace_reset()
kn_l2d_s_outcome <- function(sb, margin, statistic, key, fail = NULL, floor = KL2DS$floor, n_boot = KL2DS$n_boot, no_row = FALSE, interval = KL2DS_MODE$interval) {   # L2D-M1 S1: interval (the rule of the running analysis)
  o <- kn_l2d_s_outcome_core(sb, margin, statistic, key, fail = fail, floor = floor, n_boot = n_boot, no_row = no_row, interval = interval)   # L2D-M1 S1
  ex <- if (identical(interval, "exact") && o$row %in% c("UP", "DOWN", "NONE", "UNCLEAR")) kn_l2d_s_exact_rank(sum(is.finite(sb))) else NULL   # L2D-M1 S1: the rank record of a row that got an exact interval
  KL2DS_TRACE$last <- list(key = key, kind = "outcome", margin = margin, n_base = sum(is.finite(sb)), floor = floor, n_boot = n_boot, row = o$row, interval = interval, exact = ex)   # L2D-M1 S1: interval, exact
  o
}
kn_l2d_s_share <- function(sb_aq, sb_a1, key, fail = NULL, floor = KL2DS$floor, n_boot = KL2DS$n_boot) {
  o <- kn_l2d_s_share_core(sb_aq, sb_a1, key, fail = fail, floor = floor, n_boot = n_boot)
  KL2DS_TRACE$last <- list(key = key, kind = "share", margin = NA_real_, n_base = sum(is.finite(sb_aq) & is.finite(sb_a1)), floor = floor, n_boot = n_boot, row = o$row)
  o
}
# Number of finite values per base seed (the n behind each s_b), same grouping as kn_l2d_s_by_base.
kn_l2d_s_n_by_base <- function(base_seed, value) { ok <- is.finite(value); v <- tapply(value[ok], base_seed[ok], length); stats::setNames(as.integer(v), names(v)) }
# Registers, right after an outcome call, the s_b values of that row (the order is the resampling order: position i is index i of `sample.int`) and its bootstrap settings.
kn_l2d_s_trace_row <- function(cell, pair, statistic, sb, nb = NULL, kind = NULL) {
  L <- KL2DS_TRACE$last; if (is.null(L)) return(invisible(NULL))
  if (is.null(names(sb))) names(sb) <- seq_along(sb)
  f <- is.finite(sb); nm <- names(sb)[f]
  if (any(f)) KL2DS_TRACE$per_base[[length(KL2DS_TRACE$per_base) + 1L]] <- data.frame(cell = cell, pair = pair, statistic = if (is.null(kind)) statistic else kind, key = L$key, position = seq_len(sum(f)), base_seed = nm, s_b = unname(sb[f]),
                                                                                  n_units = if (is.null(nb)) NA_integer_ else as.integer(nb[nm]), stringsAsFactors = FALSE)
  if (is.null(kind)) KL2DS_TRACE$boot[[length(KL2DS_TRACE$boot) + 1L]] <- kn_l2d_s_trace_boot(cell, pair, statistic, L)
  invisible(NULL)
}
kn_l2d_s_trace_boot <- function(cell, pair, statistic, L) {
  st <- if (L$row %in% c("fail", "UNCLEAR (counts)") || grepl("^table only", L$row)) L$row else "bootstrapped"
  share <- identical(L$kind, "share")
  if (!is.null(L[["exact"]])) st <- "exact_order_statistic"                                      # L2D-M1 S1: the row got the exact interval
  d <- data.frame(cell = cell, pair = pair, statistic = statistic, key = L$key, seed = kn_run2_seed(L$key), status = st, n_base = L$n_base, margin = L$margin, floor = L$floor, n_boot = L$n_boot, conf = KL2DS$conf,
             rng = "RNGkind(Mersenne-Twister, Inversion, Rejection); the caller's random state is restored",
             resample_call = "set.seed(seed); idx <- matrix(sample.int(n_base, n_base * n_boot, replace = TRUE), nrow = n_boot); n_base = the finite s_b of the row, in `position` order",
             statistic_call = if (share) "ratio of the row medians: rowMedians(matrix(aq[idx], nrow = n_boot)) / rowMedians(matrix(a1[idx], nrow = n_boot)); aq and a1 = rows Q2-share:Aq and Q2-share:A1 of the per-base table" else "rowMedians(matrix(s_b[idx], nrow = n_boot)) (matrixStats::rowMedians if installed, else apply(., 1, median))",
             quantile_call = paste0("stats::quantile(boot, c(0.025, 0.975), names = FALSE", if (share) ", na.rm = TRUE" else "", ") (type 7, the default)"),
             point = if (share) "median(aq) / median(a1)" else "median(s_b)", reading = if (share) "lo > 0.5 mostly in curvature; hi < 0.5 mostly elsewhere; else too little to tell" else "UP: M > +m and lo > 0; DOWN: M < -m and hi < 0; NONE: lo >= -m and hi <= +m; else UNCLEAR", stringsAsFactors = FALSE)
  if (identical(KL2DS_MODE$interval, "exact")) {                                                  # L2D-M1 S1: in exact mode the table has three more columns (bootstrap mode: Ver4's columns)
    ex <- L[["exact"]]
    d$exact_rank <- if (is.null(ex)) NA_integer_ else as.integer(ex$r); d$exact_n <- if (is.null(ex)) NA_integer_ else as.integer(ex$n); d$exact_coverage <- if (is.null(ex)) NA_real_ else ex$coverage
    if (!is.null(ex)) {
      d$seed <- NA_integer_; d$n_boot <- NA_integer_; d$conf <- NA_real_; d$rng <- "none (no random numbers)"
      d$resample_call <- "none (no resampling: the exact distribution-free order-statistic interval of the median)"
      d$statistic_call <- "v <- sort(s_b); lo = v[exact_rank]; hi = v[exact_n + 1 - exact_rank]; the rank rule is item 7 of design/D2d_RATE_M1_core_decisions.md (largest r with P(Binomial(n, 1/2) <= r - 1) <= 576/32768)"
      d$quantile_call <- "none (order statistics, no quantile)"
    }
  }
  d
}
kn_l2d_s_trace_share <- function(cell, pair, aq, a1, n_aq, n_a1) {
  L <- KL2DS_TRACE$last
  kn_l2d_s_trace_row(cell, pair, "Q2-share", aq, n_aq, kind = "Q2-share:Aq"); kn_l2d_s_trace_row(cell, pair, "Q2-share", a1, n_a1, kind = "Q2-share:A1")
  if (!is.null(L)) KL2DS_TRACE$boot[[length(KL2DS_TRACE$boot) + 1L]] <- kn_l2d_s_trace_boot(cell, pair, "Q2-share", L)
  invisible(NULL)
}
# The paired differences of one Q3 / Q4 row, one line per forecast unit (data set at a horizon): LS(run A) - LS(run B); their per-base-seed mean is s_b.
kn_l2d_s_trace_units <- function(cell, pair, statistic, p) {
  if (nrow(p)) KL2DS_TRACE$units[[length(KL2DS_TRACE$units) + 1L]] <- data.frame(cell = cell, pair = pair, statistic = statistic, unit = p$unit, dataset_id = sub(" [0-9.]+$", "", p$unit), horizon = as.numeric(sub("^.* ", "", p$unit)),
                                                                                  base_seed = p$base_seed, diff = unname(p$diff), stringsAsFactors = FALSE)
  invisible(NULL)
}
# The tables of the trace, with the number of the row of `outcomes` they belong to (NA when the row has no entry).
kn_l2d_s_trace_tables <- function(outcomes) {
  bind <- function(x) if (length(x)) { r <- do.call(rbind, x); rownames(r) <- NULL; r } else NULL
  rk <- paste(outcomes$cell, outcomes$pair, outcomes$statistic, sep = "\r")
  addrow <- function(d) if (is.null(d)) NULL else cbind(outcome_row = match(paste(d$cell, d$pair, sub("^(Q2-share):.*$", "\\1", d$statistic), sep = "\r"), rk), d)
  list(per_base = addrow(bind(KL2DS_TRACE$per_base)), boot = addrow(bind(KL2DS_TRACE$boot)), units = addrow(bind(KL2DS_TRACE$units)))
}
# One row per evaluable forecast unit (run x data set x horizon, and "no change"): the log score and the keys of the pairing; `unit` is the key used in the paired differences ("<data set> <horizon>").
kn_l2d_s_unit_table <- function(col) {
  keep <- c("dataset_id", "base_seed", "true_rule", "rate_id", "generator", "condition_id", "design_id", "method", "kind", "fit_rule", "engine_rule", "horizon", "ls")
  f <- col$fcs[col$fcs$evaluable, , drop = FALSE]; f <- f[, keep, drop = FALSE]
  if (!is.null(col$nochange) && nrow(col$nochange)) {
    n <- col$nochange[col$nochange$evaluable, , drop = FALSE]
    if (nrow(n)) { n$kind <- "no_change"; n$fit_rule <- NA_character_; n$engine_rule <- NA_character_; f <- rbind(f, n[, keep, drop = FALSE]) }
  }
  if (!nrow(f)) return(f)
  f$unit <- paste(f$dataset_id, f$horizon); f$cell <- paste(f$true_rule, f$rate_id, f$generator, f$condition_id, sep = "|"); rownames(f) <- NULL
  f[, c("cell", "unit", setdiff(names(f), c("cell", "unit")))]
}
# L2D-M1 score fix3 (end)

# ---- 2. Paired read-outs of two fits of one data set (note 7.2, 7.3) -----------------------------------------------------------------------------------------
kn_l2d_s_xt <- function(wA, wB) { x <- log(wA) - log(wB); x - mean(x) }                    # x~_c = ln w_c(A) - ln w_c(B), centred over the 22 chromosomes
kn_l2d_s_slope <- function(y, xt) sum(xt * y) / sum(xt^2)                                      # least-squares slope on a centred x
# sigma_{p,c} = (step of the gain + step of the loss) / 2, per (major, chromosome); NA unless both neighbours are in the step table with finite fitness.
kn_l2d_s_sigma <- function(steps) {
  st <- steps; st$step <- st$relative_fitness_neighbour - st$relative_fitness_major
  key <- paste(st$major, st$chr, sep = "|")
  s <- vapply(split(seq_len(nrow(st)), key), function(ix) if (length(ix) == 2L && setequal(st$direction[ix], c(-1L, 1L)) && all(is.finite(st$step[ix]))) mean(st$step[ix]) else NA_real_, 0)
  data.frame(key = names(s), chr = as.integer(sub("^.*\\|", "", names(s))), sigma = as.numeric(s), stringsAsFactors = FALSE)
}
kn_l2d_s_coef <- function(d, prefix) { co <- d$coefficients; v <- co$estimate[match(paste0(prefix, seq_len(22)), co$name)]; if (anyNA(v)) stop("a fit lacks a coefficient of group ", prefix, call. = FALSE); v }
# dA, dB: the readouts of the two fits (extra$l2d_m1); wA, wB: their weights; beta: the population's mean rate. Returns a list of the per-data-set statistics.
kn_l2d_s_pair_stats <- function(dA, dB, wA, wB, beta) {
  xt <- kn_l2d_s_xt(wA, wB)
  sA <- kn_l2d_s_sigma(dA$steps); sB <- kn_l2d_s_sigma(dB$steps)
  m <- merge(sA, sB, by = c("key", "chr"), suffixes = c("_A", "_B")); m <- m[is.finite(m$sigma_A) & is.finite(m$sigma_B), , drop = FALSE]
  n_p <- length(dA$majors)
  a1 <- if (nrow(m) && n_p > 0L) -sum(xt[m$chr] * (m$sigma_A - m$sigma_B)) / (n_p * sum(xt^2)) else NA_real_
  qd <- kn_l2d_s_coef(dA, "curvature_c") - kn_l2d_s_coef(dB, "curvature_c")
  bd <- kn_l2d_s_coef(dA, "dosage_c") - kn_l2d_s_coef(dB, "dosage_c")
  e <- 2 * beta * (wA - wB)                                                                        # the efflux term of note 7.3
  sc <- function(d, nm) unname(d$scales[nm])
  list(A1 = a1, Aq = -kn_l2d_s_slope(qd, xt), dos_raw = kn_l2d_s_slope(bd, xt), dos_net = kn_l2d_s_slope(bd - e, xt), efflux_slope = kn_l2d_s_slope(e, xt),
       dlog_scale_curvature = log(sc(dA, "curvature")) - log(sc(dB, "curvature")), dlog_scale_residual = log(sc(dA, "residual")) - log(sc(dB, "residual")),
       dlog_scale_dosage = log(sc(dA, "dosage")) - log(sc(dB, "dosage")), n_pairs = nrow(m))
}

# ---- 3. The level tables (note 7.2): fitted minus true step on the true net rate ------------------------------------------------------------------------------
# True net rate of karyotype k = log(1 + dt f g) / dt, g = 2 P_kk - 1 (ABM-Karst), 2 P_kk - 1 - mean(beta_c) (ABM-alfak), P_kk = prod_c karst_pij(k_c, k_c, beta_c) at the
# population's true rates. `f`: true fitness (NA when not viable); `kmat`: copy numbers (rows = karyotypes). NA when f <= 0 or not finite or g <= 0 (no net growth to take a log of).
kn_l2d_s_true_net_rate <- function(f, kmat, beta_chr, generator, dt = KL2DS$dt_true, pij = get("karst_pij_cpp", envir = asNamespace("karst"))) {
  logP <- numeric(nrow(kmat))
  for (c in seq_len(ncol(kmat))) {
    st <- vapply(0:max(kmat), function(cn) pij(cn, cn, beta_chr[c]), 0)
    logP <- logP + log(st[kmat[, c] + 1L])
  }
  g <- 2 * exp(logP) - 1 - if (generator == "abm_alfak") mean(beta_chr) else 0
  arg <- 1 + dt * f * g
  ifelse(is.finite(f) & f > 0 & is.finite(arg) & arg > 0, log(arg) / dt, NA_real_)
}
# e = fitted step - true step per row of the step table. `true_rate`: named numeric by karyotype label (NA = none). Returns list(rms, rms_sym, rms_anti, n_rows, n_no_true,
# sym_by_chr (the mean over majors of the symmetric part of e, per chromosome)).
kn_l2d_s_level <- function(steps, true_rate) {
  st <- steps; st$fit_step <- st$relative_fitness_neighbour - st$relative_fitness_major
  st$true_step <- unname(true_rate[st$neighbour]) - unname(true_rate[st$major]); st$e <- st$fit_step - st$true_step
  ok <- is.finite(st$e); n_no <- sum(!ok)
  rms <- if (any(ok)) sqrt(mean(st$e[ok]^2)) else NA_real_
  key <- paste(st$major, st$chr, sep = "|")
  both <- vapply(split(seq_len(nrow(st)), key), function(ix) if (length(ix) == 2L && all(ok[ix]) && setequal(st$direction[ix], c(-1L, 1L))) {
    g <- ix[st$direction[ix] == 1L]; l <- ix[st$direction[ix] == -1L]; c(sym = (st$e[g] + st$e[l]) / 2, anti = (st$e[g] - st$e[l]) / 2, chr = st$chr[g]) } else c(sym = NA_real_, anti = NA_real_, chr = NA_real_), c(sym = 0, anti = 0, chr = 0))
  both <- t(both)
  list(rms = rms, rms_sym = if (any(is.finite(both[, "sym"]))) sqrt(mean(both[is.finite(both[, "sym"]), "sym"]^2)) else NA_real_,
       rms_anti = if (any(is.finite(both[, "anti"]))) sqrt(mean(both[is.finite(both[, "anti"]), "anti"]^2)) else NA_real_,
       n_rows = nrow(st), n_no_true = n_no,
       sym_by_chr = tapply(both[is.finite(both[, "sym"]), "sym"], both[is.finite(both[, "sym"]), "chr"], mean))
}

# ---- 4. Log score of a forecast run (note 7.4): E1's own function ---------------------------------------------------------------------------------------------
# The compact form of R/kn_forecast_measures.R fm_log_score (counts of the truth on U, the truth's cells outside U, the support size and the forecast q).
kn_l2d_s_ls <- function(target_h, q) {
  if (is.null(q)) return(NA_real_)
  fm_log_score(target_h$truth_on_U, q, target_h$S_size, target_h$truth_out_cells)
}

# ---- 5. Collecting the records -------------------------------------------------------------------------------------------------------------------------------
# `tabs`: list(fits, forecasts, datasets) (task tables, development rows). `io`: list(fit_file(row), fc_file(row), target_file(row), truth_file(row), pop_file(row), read(path), has(path)).
# The paths come from the caller (the script passes the runner's layout; the test passes its own); every read goes through io$read, which asserts the guard.
kn_l2d_s_fit_read <- function(io, row) {
  f <- io$fit_file(row)
  if (!io$has(f) || !io$has(paste0(f, ".run.tsv"))) return(list(status = "missing", note = "no completed record"))
  r <- io$read(f)
  note1 <- function(x) { x <- as.character(x); if (length(x) && !is.na(x[1L])) substr(x[1L], 1L, 120L) else "" }                       # L2D-M1 score fix2: the record's own message, kept as a short note
  if (!identical(r$status, "ok")) return(list(status = "error", message = r$message, note = note1(r$message)))
  l <- r$extra$l2d_m1
  list(status = "ok", no_map = is.null(r$map), domain = sort(as.character(r$domain)), majors = sort(as.character(l$majors)), readouts = l, rule = r$extra$l2d_rate$rule_id,
       kernel_sha256 = as.character(r$extra$l2d_rate$kernel_sha256),
       arm = r$arm, beta_chr = r$extra$l2d_rate$beta_chr, seconds = r$seconds, note = if (is.null(r$map)) paste("no map:", note1(r$no_map_reason)) else "")   # L2D-M1 score fix2: note
}
# Stops (C5) when the majors or the domain of the ok fits of one data set differ between rules.
kn_l2d_s_c5 <- function(fits_of_dataset, dataset_id) {
  ok <- Filter(function(f) identical(f$status, "ok"), fits_of_dataset)
  if (length(ok) < 2L) return(invisible(TRUE))
  m <- lapply(ok, function(f) f$majors); d <- lapply(ok, function(f) f$domain)
  if (!all(vapply(m[-1L], identical, NA, m[[1L]]))) stop(sprintf("C5: the majors of the fits of data set %s differ between the rules (%s)", dataset_id, paste(names(ok), collapse = ", ")), call. = FALSE)
  if (!all(vapply(d[-1L], identical, NA, d[[1L]]))) stop(sprintf("C5: the domain of the fits of data set %s differs between the rules (%s)", dataset_id, paste(names(ok), collapse = ", ")), call. = FALSE)
  kn_l2d_s_b4(ok, dataset_id)
  invisible(TRUE)
}
# B4 (note 3.2): the kernel hashes of the ok fits of one data set under different rules are all different. A fit without a hash, or two equal hashes, is a STOP.
kn_l2d_s_b4 <- function(ok_fits, dataset_id) {
  h <- vapply(ok_fits, function(f) if (length(f$kernel_sha256) == 1L && !is.na(f$kernel_sha256) && nzchar(f$kernel_sha256)) f$kernel_sha256 else NA_character_, "")
  if (anyNA(h)) stop(sprintf("B4: the fit(s) %s of data set %s carry no kernel_sha256", paste(names(h)[is.na(h)], collapse = ", "), dataset_id), call. = FALSE)
  if (anyDuplicated(h)) stop(sprintf("B4: two fits of data set %s under different rules (%s) have the same kernel_sha256: the rule did not reach the kernel", dataset_id, paste(names(h)[h %in% h[duplicated(h)]], collapse = ", ")), call. = FALSE)
  invisible(TRUE)
}
# L2D-M1 score fix2 (begin): helpers of the truth records, the read-out check and the outcome classes (new in Ver3; Ver2 had none of them).
# ONE truth record -> list(found, valid, reason, truth_valid, scored_fit). Only `status`, `message` (for a reason text) of the record and the two flags `truth_valid` and `scored_fit` of `rec$truth` are used;
# nothing else of `rec$truth` is printed or kept. The two flags sit in `rec$truth` (R/kn_run2_truth_lib.R, kn_run2_truth_object), not at the top of the record (Ver2 read the top level: every flag was NULL).
# A truth is valid when both flags are TRUE (the writer sets them equal; the second is a guard). Exact `[[` access: `$` would match `truth_valid_scope` when `truth_valid` is absent.
kn_l2d_s_truth_read <- function(io, row) {
  res <- function(found, valid, reason, tv = NA, sf = NA) list(found = found, valid = valid, reason = reason, truth_valid = tv, scored_fit = sf)
  f <- io$truth_file(row)
  if (!io$has(f)) return(res(FALSE, FALSE, "truth file missing"))
  rec <- io$read(f)
  if (!is.list(rec)) return(res(TRUE, FALSE, "truth record is not a list"))
  st <- rec[["status"]]
  if (!(is.character(st) && length(st) == 1L && identical(st, "ok"))) {
    msg <- rec[["message"]]; msg <- if (is.character(msg) && length(msg) == 1L && !is.na(msg) && nzchar(msg)) substr(msg, 1L, 80L) else "no message"
    return(res(TRUE, FALSE, sprintf("record status %s (%s)", if (is.character(st) && length(st) == 1L && !is.na(st)) st else "missing", msg)))
  }
  tr <- rec[["truth"]]
  if (is.null(tr)) return(res(TRUE, FALSE, "record status ok but its truth object is NULL"))
  if (!is.list(tr)) return(res(TRUE, FALSE, "the truth object is not a list"))
  tv <- tr[["truth_valid"]]; sf <- tr[["scored_fit"]]
  flag <- function(x) is.logical(x) && length(x) == 1L && !is.na(x)
  if (!flag(tv) || !flag(sf)) return(res(TRUE, FALSE, sprintf("flag missing or not TRUE/FALSE (truth_valid %s, scored_fit %s)", if (flag(tv)) "ok" else "bad", if (flag(sf)) "ok" else "bad")))
  if (tv && sf) return(res(TRUE, TRUE, "", tv, sf))
  res(TRUE, FALSE, paste0(c(if (!tv) "truth_valid FALSE", if (!sf) "scored_fit FALSE"), collapse = " and "), tv, sf)
}
# Puts the three truth columns on the fit table: truth_valid (used downstream, never NA), truth_found, truth_scored_fit, truth_reason ("" when valid).
kn_l2d_s_truth_apply <- function(fits, info) {
  m <- match(fits$dataset_id, names(info))
  get <- function(field, default, type) vapply(m, function(i) if (is.na(i)) default else info[[i]][[field]], type)
  fits$truth_valid <- get("valid", FALSE, NA); fits$truth_found <- get("found", FALSE, NA); fits$truth_scored_fit <- get("scored_fit", NA, NA)
  fits$truth_reason <- get("reason", "data set not in the data-set table", "")
  fits
}
# Per cell: fits with a truth record found / valid / not valid by reason, and the data sets that are evaluable (an ok fit and a valid truth). Long form.
kn_l2d_s_truth_table <- function(fits) {
  cell <- paste(fits$true_rule, fits$rate_id, fits$generator, fits$condition_id, sep = "|"); ok <- fits$status == "ok"; rows <- list()
  for (cl in unique(cell)) {
    s <- cell == cl
    add <- function(measure, sel) rows[[length(rows) + 1L]] <<- data.frame(cell = cl, measure = measure, n_fits = sum(s & sel), n_fits_ok = sum(s & sel & ok), n_data_sets = NA_integer_, stringsAsFactors = FALSE)
    add("fits", rep(TRUE, nrow(fits))); add("truth record found", fits$truth_found); add("truth valid", fits$truth_valid)
    for (r in sort(unique(fits$truth_reason[s & !fits$truth_valid]))) add(paste0("truth not valid: ", r), !fits$truth_valid & fits$truth_reason == r)
    rows[[length(rows) + 1L]] <- data.frame(cell = cl, measure = "data sets evaluable (an ok fit and a valid truth)", n_fits = NA_integer_, n_fits_ok = NA_integer_,
                                            n_data_sets = length(unique(fits$dataset_id[s & ok & fits$truth_valid])), stringsAsFactors = FALSE)
  }
  do.call(rbind, rows)
}
# The STOPs (non-zero exit of the script): (1) a data set with an ok fit has no truth file; (2) a cell with ok fits has no evaluable data set. The counts are printed before the STOP.
kn_l2d_s_truth_check <- function(fits) {
  ok <- fits$status == "ok"
  miss <- unique(fits$dataset_id[ok & !fits$truth_found])
  if (length(miss)) stop(sprintf("STOP (L2D-M1 score fix2): %d data set(s) with an ok fit have no truth file or are not in the data-set table (a truth record is planned for each): first %s. Finish the truth tasks before scoring.",
                                 length(miss), paste(utils::head(miss, 3L), collapse = ", ")), call. = FALSE)
  cell <- paste(fits$true_rule, fits$rate_id, fits$generator, fits$condition_id, sep = "|"); zero <- character(0)
  for (cl in unique(cell[ok])) if (!any(cell == cl & ok & fits$truth_valid)) zero <- c(zero, cl)
  if (length(zero)) {
    why <- table(fits$truth_reason[cell %in% zero & ok & !fits$truth_valid])
    stop(sprintf("STOP (L2D-M1 score fix2): %d cell(s) hold ok fits but no evaluable data set (no ok fit with a valid truth): %s. Reasons (fits): %s.", length(zero), paste(zero, collapse = "; "),
                 if (length(why)) paste(sprintf("%s x%d", names(why), as.integer(why)), collapse = "; ") else "none recorded"), call. = FALSE)
  }
  invisible(TRUE)
}
# Read-out check of one ok fit (extra$l2d_m1): "" when usable, else the reason (a record without read-outs, an empty step table, a missing coefficient or scale). A fit without a MAP still holds read-outs:
# the plug-in makes them before as_alfak (R/kn_l2d_rate_plugins_Ver2.R, kn_l2d_rate_run); a record that lacks them is skipped and counted, never a stop.
kn_l2d_s_readout_problem <- function(d) {
  if (!is.list(d)) return("no read-outs in the record")
  st <- d[["steps"]]
  if (!is.data.frame(st) || !all(c("major", "chr", "direction", "neighbour", "relative_fitness_neighbour", "relative_fitness_major") %in% names(st))) return("no step table")
  if (!nrow(st)) return("empty step table")
  co <- d[["coefficients"]]
  if (!is.data.frame(co) || !all(c("name", "estimate") %in% names(co))) return("no coefficient table")
  if (!all(c(paste0("curvature_c", 1:22), paste0("dosage_c", 1:22)) %in% co$name)) return("a chromosome has no coefficient")
  sc <- d[["scales"]]
  if (!is.numeric(sc) || !all(c("dosage", "curvature", "residual") %in% names(sc))) return("scales missing")
  if (!length(d[["majors"]])) return("no majors")
  ""
}
# The recorded outcome of a forecast run, put in classes (note 7.1: every recorded outcome is counted and shown; the free text of C5 stays beside).
kn_l2d_s_status_class <- function(s) {
  s <- as.character(s)
  ifelse(s == "ok", "ok", ifelse(s == "missing", "no completed record", ifelse(grepl("^fit failed", s), "fit ended in error", ifelse(grepl("^fit has no map", s), "fit has no map",
  ifelse(grepl("^no start cell", s), "no start cell on the map", ifelse(grepl("^no positive population", s), "extinct at the horizon", ifelse(grepl("^data set unusable", s), "data set unusable",
  ifelse(grepl("^engine error", s), "engine error recorded", ifelse(grepl("^missing horizon", s), "no entry for the horizon", "other")))))))))
}
# The status of one horizon of a forecast record; a record that has no entry for the horizon is counted, not an error.
kn_l2d_s_fc_status <- function(status, h) if (!is.null(names(status)) && h %in% names(status)) as.character(status[[h]]) else "missing horizon in the record"
# L2D-M1 score fix2 (end)
# Reads every fit and forecast of the tables. Returns list(fits (a data frame, one row per fit row), details (the fit objects by "<data set>|<rule>"), fcs (one row per
# forecast row and horizon), nochange, targets_ok, outcomes (counts of every recorded outcome), truth_counts, unit_reasons).
# L2D-M1 score fix2 (begin): the truth flags come from rec$truth through kn_l2d_s_truth_read; a missing file, a record without truth and a missing flag each carry a reason (Ver2 turned all three into a silent FALSE);
# the per-cell truth counts are printed (`verbose`) and the two STOPs of kn_l2d_s_truth_check apply; the horizon status is read without a subscript error; the units are counted by the reason they are or are not evaluable.
kn_l2d_s_collect <- function(tabs, io, true_rate_fn = NULL, verbose = TRUE) {
  ds <- tabs$datasets; ft <- tabs$fits; fc <- tabs$forecasts
  say <- function(...) if (verbose) message(...)
  info <- lapply(stats::setNames(ds$dataset_id, ds$dataset_id), function(id) kn_l2d_s_truth_read(io, ds[ds$dataset_id == id, , drop = FALSE]))      # L2D-M1 score fix2
  fits <- list(); details <- list()
  for (i in seq_len(nrow(ft))) {
    r <- ft[i, , drop = FALSE]; x <- kn_l2d_s_fit_read(io, r)
    details[[paste(r$dataset_id, r$fit_rule_id, sep = "|")]] <- x
    fits[[i]] <- data.frame(dataset_id = r$dataset_id, population_id = r$population_id, base_seed = r$base_seed, true_rule = r$true_rule_id, fit_rule = r$fit_rule_id, rate_id = r$rate_id, generator = r$generator,
                            condition_id = r$condition_id, design_id = r$design_id, status = x$status, no_map = isTRUE(x$no_map), row_id = r$row_id, note = if (is.null(x$note)) "" else x$note, stringsAsFactors = FALSE)   # L2D-M1 score fix2: note
  }
  fits <- do.call(rbind, fits)
  for (id in unique(fits$dataset_id)) kn_l2d_s_c5(details[paste(id, fits$fit_rule[fits$dataset_id == id], sep = "|")] |> stats::setNames(fits$fit_rule[fits$dataset_id == id]), id)
  fits <- kn_l2d_s_truth_apply(fits, info)                                                      # L2D-M1 score fix2: truth_valid (never NA), truth_found, truth_scored_fit, truth_reason
  tt <- kn_l2d_s_truth_table(fits)
  say("kn_l2d_m1_score: truth records per cell (fits with a truth record found / valid / not valid by reason; data sets evaluable):\n", paste(utils::capture.output(print(tt, row.names = FALSE, right = FALSE)), collapse = "\n"))
  kn_l2d_s_truth_check(fits)                                                                    # L2D-M1 score fix2: the two STOPs
  # forecasts: one row per run and horizon
  targets <- list(); fcs <- list(); nochange_targets <- list()
  for (id in unique(fc$dataset_id)) {
    rr <- fc[fc$dataset_id == id, , drop = FALSE]
    tr <- rr[rr$method == "ref_true_landscape", , drop = FALSE]
    tf <- if (nrow(tr)) io$target_file(tr[1L, , drop = FALSE]) else NA_character_
    tg <- if (!is.na(tf) && io$has(tf)) io$read(tf) else NULL
    targets[[id]] <- !is.null(tg); if (!is.null(tg)) nochange_targets[[id]] <- tg
    for (j in seq_len(nrow(rr))) {
      r <- rr[j, , drop = FALSE]; f <- io$fc_file(r)
      rec <- if (io$has(f) && io$has(paste0(f, ".run.tsv"))) io$read(f) else NULL
      for (h in as.character(KL2DS$horizons)) {
        st <- if (is.null(rec)) "missing" else kn_l2d_s_fc_status(rec$status, h)                  # L2D-M1 score fix2: no subscript error on a record without the horizon
        th <- if (is.null(tg)) NULL else tg$horizons[[h]]
        ls <- if (!is.null(rec) && identical(st, "ok") && !is.null(th)) kn_l2d_s_ls(th, rec$q[[h]]) else NA_real_
        fcs[[length(fcs) + 1L]] <- data.frame(dataset_id = id, base_seed = r$base_seed, true_rule = r$true_rule_id, fit_rule = r$fit_rule_id, engine_rule = r$engine_rule_id, method = r$method,
                                              kind = r$forecast_kind, rate_id = r$rate_id, generator = r$generator, condition_id = r$condition_id, design_id = r$design_id, horizon = as.numeric(h),
                                              status = st, scored = !is.null(th) && isTRUE(th$scored_forecast), ls = ls, row_id = r$row_id, stringsAsFactors = FALSE)
      }
    }
  }
  if (!length(fcs)) stop("kn_l2d_m1_score: the forecast table has no rows to read", call. = FALSE)   # L2D-M1 score fix2
  fcs <- do.call(rbind, fcs)
  tv <- fits$truth_valid[match(fcs$dataset_id, fits$dataset_id)]; tv[is.na(tv)] <- FALSE          # L2D-M1 score fix2: a data set without a fit row is not evaluable (NA would put NA rows into every subset)
  fcs$truth_valid <- tv
  fcs$evaluable <- fcs$status == "ok" & fcs$scored & fcs$truth_valid & is.finite(fcs$ls)
  fcs$unit_reason <- ifelse(fcs$status != "ok", paste0("run not ok: ", kn_l2d_s_status_class(fcs$status)), ifelse(!fcs$scored, "target not scored or no target record", ifelse(!fcs$truth_valid, "truth not valid",
                     ifelse(!is.finite(fcs$ls), "log score not finite", "evaluable"))))                                                                            # L2D-M1 score fix2
  ur <- as.data.frame(table(true_rule = fcs$true_rule, method = fcs$method, reason = fcs$unit_reason), responseName = "n", stringsAsFactors = FALSE); ur <- ur[ur$n > 0L, , drop = FALSE]; rownames(ur) <- NULL
  say("kn_l2d_m1_score: forecast units (run x horizon) by true rule, method and the reason they are or are not evaluable:\n", paste(utils::capture.output(print(ur, row.names = FALSE, right = FALSE)), collapse = "\n"))
  say(sprintf("kn_l2d_m1_score: target records found for %d of %d data sets with forecast rows", sum(unlist(targets)), length(targets)))
  # "No change" (note 8, C4): no run; the forecast is the parent itself (E1 2.1: q = P). Its LS is E1's log score on the target record, from the target's own `parent`.
  nochange <- do.call(rbind, lapply(names(nochange_targets), function(id) {
    tg <- nochange_targets[[id]]; r <- fc[fc$dataset_id == id, , drop = FALSE][1L, ]; P <- tg$parent[tg$parent > 0]; P <- P / sum(P)
    do.call(rbind, lapply(as.character(KL2DS$horizons), function(h) {
      th <- tg$horizons[[h]]
      data.frame(dataset_id = id, base_seed = r$base_seed, true_rule = r$true_rule_id, rate_id = r$rate_id, generator = r$generator, condition_id = r$condition_id, design_id = r$design_id,
                 horizon = as.numeric(h), method = "no_change", scored = !is.null(th) && isTRUE(th$scored_forecast), ls = if (is.null(th)) NA_real_ else kn_l2d_s_ls(th, P),
                 truth_valid = isTRUE(fits$truth_valid[match(id, fits$dataset_id)]), stringsAsFactors = FALSE)
    }))
  }))
  if (!is.null(nochange)) nochange$evaluable <- nochange$scored & nochange$truth_valid & is.finite(nochange$ls)
  list(fits = fits, details = details, fcs = fcs, nochange = nochange, targets_ok = unlist(targets), outcomes = table(fcs$status), truth_counts = tt, unit_reasons = ur)
}
# L2D-M1 score fix2 (end)
kn_l2d_s_depth <- function(design_id) as.integer(sub("^T2-i[0-9]+-d([0-9]+)$", "\\1", design_id))
kn_l2d_s_interval <- function(design_id) as.integer(sub("^T2-i([0-9]+)-d[0-9]+$", "\\1", design_id))

# The level tables (note 7.2) over all ok fits: per fit, the RMS of fitted minus true step (all, symmetric part, antisymmetric part) and, for a fit under a rule other than the
# truth, the slope of the symmetric part of e on ln(w_fit / w_true) over the chromosomes. `pop_fn(row)` returns the population (landscape, beta_chr); `true_rate_fn(pop,
# labels, generator)` the true net rate by label (NA where none); `nodes_fn(dataset_id)` (optional) the truth object's node table for the cross-check of the true fitness
# (the largest difference between the scorer's f and the node's field fitness: the caller reports a value above 1e-12 to the main session).
# L2D-M1 score fix2 (begin): the fits that are left out are counted by reason (attribute "level_counts": reason, n). Ver2 left out every fit without a map (`!no_map`) although the table is "over all ok fits" and the
# plug-in makes the read-outs of a no-map fit before as_alfak; a fit is now used when it is ok, its truth is valid and its read-outs are usable (kn_l2d_s_readout_problem), like the pair tables.
kn_l2d_s_level_table <- function(col, pop_fn, true_rate_fn, weights = kn_l2d_s_weights()) {
  af <- col$fits
  why <- vapply(seq_len(nrow(af)), function(i) {
    if (af$status[i] != "ok") return("skipped: fit not ok")
    if (!isTRUE(af$truth_valid[i])) return("skipped: truth not valid")
    pb <- kn_l2d_s_readout_problem(col$details[[paste(af$dataset_id[i], af$fit_rule[i], sep = "|")]]$readouts)
    if (nzchar(pb)) return(paste0("skipped: no usable read-outs (", pb, ")"))
    if (isTRUE(af$no_map[i])) "used (a fit without a map; its read-outs are intact)" else "used"
  }, "")
  f <- af[startsWith(why, "used"), , drop = FALSE]
  lc <- if (length(why)) { t <- table(why); data.frame(reason = names(t), n = as.integer(t), stringsAsFactors = FALSE) } else NULL
  pops <- new.env(parent = emptyenv()); rows <- list()
  for (i in seq_len(nrow(f))) {
    r <- f[i, , drop = FALSE]; d <- col$details[[paste(r$dataset_id, r$fit_rule, sep = "|")]]$readouts
    if (is.null(pops[[r$population_id]])) pops[[r$population_id]] <- pop_fn(r)
    pop <- pops[[r$population_id]]
    labs <- unique(c(d$steps$major, d$steps$neighbour))
    tr <- true_rate_fn(pop, labs, r$generator); names(tr) <- labs
    lv <- kn_l2d_s_level(d$steps, tr)
    slope <- NA_real_
    if (r$fit_rule != r$true_rule && length(lv$sym_by_chr) >= 3L) {
      x <- log(weights[[r$fit_rule]] / weights[[r$true_rule]])[as.integer(names(lv$sym_by_chr))]; y <- as.numeric(lv$sym_by_chr)
      slope <- sum((x - mean(x)) * (y - mean(y))) / sum((x - mean(x))^2)
    }
    rows[[i]] <- data.frame(dataset_id = r$dataset_id, base_seed = r$base_seed, true_rule = r$true_rule, fit_rule = r$fit_rule, rate_id = r$rate_id, generator = r$generator,
                            condition_id = r$condition_id, rms = lv$rms, rms_sym = lv$rms_sym, rms_anti = lv$rms_anti, n_rows = lv$n_rows, n_no_true = lv$n_no_true, slope_sym_on_log_w = slope, stringsAsFactors = FALSE)
  }
  res <- if (!length(rows)) data.frame() else do.call(rbind, rows)
  attr(res, "level_counts") <- lc
  res
}
# L2D-M1 score fix2 (end)
# The cross-check of the true fitness (note 7.2): `f_scorer` named by label, `nodes` the truth object's node table. Returns the largest absolute difference (NA when no label is shared).
kn_l2d_s_crosscheck <- function(f_scorer, nodes) {
  k <- intersect(names(f_scorer), as.character(nodes$karyotype)); k <- k[is.finite(f_scorer[k]) & is.finite(nodes$fitness[match(k, nodes$karyotype)])]
  if (!length(k)) return(NA_real_)
  max(abs(f_scorer[k] - nodes$fitness[match(k, nodes$karyotype)]))
}

# ---- 6. Analysis: outcome rows ---------------------------------------------------------------------------------------------------------------------------------
kn_l2d_s_cells <- function(fits) unique(fits[, c("true_rule", "rate_id", "generator", "condition_id")])
kn_l2d_s_cell_name <- function(cell) paste(cell$true_rule, cell$rate_id, cell$generator, cell$condition_id, sep = "|")
# The worst failing rule of a pair in a cell: the share of the cell's data sets where the fit under one rule ended in error and the fit under the other succeeded.
kn_l2d_s_fail <- function(fits_cell, ruleA, ruleB) {
  a <- fits_cell[fits_cell$fit_rule == ruleA, ]; b <- fits_cell[fits_cell$fit_rule == ruleB, ]
  ids <- intersect(a$dataset_id, b$dataset_id); if (!length(ids)) return(list(share = NA_real_, rule = NA_character_, other = NA_character_))
  ea <- a$status[match(ids, a$dataset_id)] != "ok"; eb <- b$status[match(ids, b$dataset_id)] != "ok"
  sa <- sum(ea & !eb) / length(ids); sb <- sum(eb & !ea) / length(ids)
  if (sa >= sb) list(share = sa, rule = ruleA, other = ruleB) else list(share = sb, rule = ruleB, other = ruleA)
}
# Per-data-set paired statistics for one pair in one cell: a data frame (dataset_id, base_seed, depth, interval, stat columns); only data sets with both fits ok and a valid truth.
# L2D-M1 score fix2 (begin): every data set of the cell is counted once, as used or skipped with its reason (attribute "pair_counts": reason, n): a fit row missing or duplicated, a fit not ok, a truth not valid,
# read-outs not usable (kn_l2d_s_readout_problem: no step table, empty step table, a missing coefficient or scale). A fit without a map is ok and its read-outs are intact: it is used, and counted as such.
# Ver2 tested `a$truth_valid` with `!`, which is an error on NA; it is isTRUE now (the flag is never NA).
kn_l2d_s_pair_table <- function(col, cell, ruleA, ruleB, weights, beta) {
  f <- col$fits; f <- f[f$true_rule == cell$true_rule & f$rate_id == cell$rate_id & f$generator == cell$generator & f$condition_id == cell$condition_id, ]
  ids <- unique(f$dataset_id); rows <- list(); why <- character(0)
  for (id in ids) {
    a <- f[f$dataset_id == id & f$fit_rule == ruleA, ]; b <- f[f$dataset_id == id & f$fit_rule == ruleB, ]
    if (nrow(a) != 1L || nrow(b) != 1L) { why <- c(why, "skipped: a fit row of the pair is missing or duplicated"); next }
    if (a$status != "ok" || b$status != "ok") { why <- c(why, "skipped: a fit of the pair is not ok (error or no completed record)"); next }
    if (!isTRUE(a$truth_valid)) { why <- c(why, "skipped: truth not valid"); next }
    dA <- col$details[[paste(id, ruleA, sep = "|")]]$readouts; dB <- col$details[[paste(id, ruleB, sep = "|")]]$readouts
    pb <- c(kn_l2d_s_readout_problem(dA), kn_l2d_s_readout_problem(dB)); pb <- pb[nzchar(pb)]
    if (length(pb)) { why <- c(why, paste0("skipped: no usable read-outs (", pb[1L], ")")); next }
    why <- c(why, if (isTRUE(a$no_map) || isTRUE(b$no_map)) "used (a fit without a map; its read-outs are intact)" else "used")
    s <- kn_l2d_s_pair_stats(dA, dB, weights[[ruleA]], weights[[ruleB]], beta)
    rows[[length(rows) + 1L]] <- data.frame(dataset_id = id, base_seed = a$base_seed, design_id = a$design_id, depth = kn_l2d_s_depth(a$design_id), interval = kn_l2d_s_interval(a$design_id), as.data.frame(s), stringsAsFactors = FALSE)
  }
  res <- if (!length(rows)) data.frame() else do.call(rbind, rows)
  attr(res, "pair_counts") <- if (length(why)) { t <- table(why); data.frame(reason = names(t), n = as.integer(t), stringsAsFactors = FALSE) } else NULL
  res
}
# L2D-M1 score fix2 (end)
kn_l2d_s_by_base <- function(base_seed, value) { ok <- is.finite(value); v <- tapply(value[ok], base_seed[ok], mean); stats::setNames(as.numeric(v), names(v)) }
# Q1 and Q2 rows of one cell (a true rule, a rate, a simulator, a condition) and one pair of fit rules.
kn_l2d_s_rows_q12 <- function(col, cell, pair, weights, beta, stage, read = TRUE) {
  name <- kn_l2d_s_cell_name(cell); tab <- kn_l2d_s_pair_table(col, cell, pair$A, pair$B, weights, beta); cn <- attr(tab, "pair_counts")   # L2D-M1 score fix2: the counts of used and skipped data sets
  fits_cell <- col$fits[col$fits$true_rule == cell$true_rule & col$fits$rate_id == cell$rate_id & col$fits$generator == cell$generator & col$fits$condition_id == cell$condition_id, ]
  fail <- kn_l2d_s_fail(fits_cell, pair$A, pair$B); no_row <- cell$generator %in% KL2DS$floor_exempt_generators || !read
  rows <- list(); pn <- sprintf("%s vs %s", pair$A, pair$B)
  add <- function(statistic, sb, margin, key_stat, nb = NULL) {   # L2D-M1 score fix3: nb
    o <- kn_l2d_s_outcome(sb, margin, statistic, sprintf("L2d|M1|boot|%s|%s|%s", stage, name, key_stat), fail = fail, no_row = no_row); kn_l2d_s_trace_row(name, pn, statistic, sb, nb)   # L2D-M1 score fix3
    rows[[length(rows) + 1L]] <<- cbind(cell = name, pair = pn, statistic = statistic, o)
  }
  if (!nrow(tab)) tab <- data.frame(base_seed = integer(0), A1 = numeric(0), Aq = numeric(0), dos_net = numeric(0), depth = integer(0), interval = integer(0), dlog_scale_curvature = numeric(0), dlog_scale_residual = numeric(0))
  b <- function(col_name) kn_l2d_s_by_base(tab$base_seed, tab[[col_name]]); bn <- function(col_name) kn_l2d_s_n_by_base(tab$base_seed, tab[[col_name]])   # L2D-M1 score fix3: bn
  add("Q1-move", b("A1"), KL2DS$m1, paste0("Q1-move|", pn), bn("A1"))
  q1_row <- rows[[1L]]$row                                                      # the Q1-move row as written: Q2-share is read from THIS row, never from a re-run (audit finding 2)
  # Q1-depth: A1 at 640 cells minus A1 at 65 cells, paired within base seed and interval
  dd <- merge(tab[tab$depth == 3L, c("base_seed", "interval", "A1")], tab[tab$depth == 1L, c("base_seed", "interval", "A1")], by = c("base_seed", "interval"), suffixes = c("_640", "_65"))
  add("Q1-depth", kn_l2d_s_by_base(dd$base_seed, dd$A1_640 - dd$A1_65), KL2DS$m1, paste0("Q1-depth|", pn), kn_l2d_s_n_by_base(dd$base_seed, dd$A1_640 - dd$A1_65))
  add("Q2-curv", b("Aq"), KL2DS$m1, paste0("Q2-curv|", pn), bn("Aq"))
  add("Q2-dos", b("dos_net"), KL2DS$m1, paste0("Q2-dos|", pn), bn("dos_net"))
  if (!no_row && q1_row %in% c("UP", "DOWN")) {
    ba <- b("Aq"); b1 <- b("A1"); nm <- intersect(names(ba), names(b1))
    s <- kn_l2d_s_share(ba[nm], b1[nm], sprintf("L2d|M1|boot|%s|%s|Q2-share|%s", stage, name, pn), fail = fail)
    kn_l2d_s_trace_share(name, pn, ba[nm], b1[nm], bn("Aq"), bn("A1"))                                    # L2D-M1 score fix3
  } else {
    s <- data.frame(n_base = NA_integer_, median = NA_real_, lo = NA_real_, hi = NA_real_, word = NA_character_, row = if (no_row) "table only (no outcome row)" else "not defined (no movement to place)",
                    sentence = "Q2-share is read only where Q1-move is UP or DOWN in that cell.", stringsAsFactors = FALSE)
  }
  rows[[length(rows) + 1L]] <- cbind(cell = name, pair = pn, statistic = "Q2-share", s)
  if (nrow(tab)) tab <- cbind(cell = name, pair = pn, true_rule = cell$true_rule, rate_id = cell$rate_id, generator = cell$generator, condition_id = cell$condition_id, tab, stringsAsFactors = FALSE)
  list(rows = do.call(rbind, rows), table = tab, fail = fail, counts = cn)   # L2D-M1 score fix2: counts
}
# Q2-scale rows: ln(scale of the fit under a rule other than the truth) - ln(scale under the true rule); curvature and residual.
kn_l2d_s_rows_scale <- function(col, cell, weights, beta, stage) {
  name <- kn_l2d_s_cell_name(cell); tr <- cell$true_rule
  pairs <- if (tr == "wuni") list(c("wlen", "wuni"), c("wlin3", "wuni")) else list(c("wuni", tr), c(if (tr == "wlin3") "wlin3rev" else "wlenrev", tr))
  fits_cell <- col$fits[col$fits$true_rule == cell$true_rule & col$fits$rate_id == cell$rate_id & col$fits$generator == cell$generator & col$fits$condition_id == cell$condition_id, ]
  rows <- list(); no_row <- cell$generator %in% KL2DS$floor_exempt_generators; cnts <- list()   # L2D-M1 score fix2: cnts
  for (p in pairs) {
    tab <- kn_l2d_s_pair_table(col, cell, p[1L], p[2L], weights, beta); fail <- kn_l2d_s_fail(fits_cell, p[1L], p[2L]); pn <- sprintf("%s vs %s", p[1L], p[2L])
    if (!is.null(attr(tab, "pair_counts"))) cnts[[length(cnts) + 1L]] <- data.frame(pair = pn, attr(tab, "pair_counts"), stringsAsFactors = FALSE)   # L2D-M1 score fix2
    for (sc in c("curvature", "residual")) {
      v <- if (nrow(tab)) kn_l2d_s_by_base(tab$base_seed, tab[[paste0("dlog_scale_", sc)]]) else numeric(0)
      o <- kn_l2d_s_outcome(v, KL2DS$m2, "Q2-scale", sprintf("L2d|M1|boot|%s|%s|Q2-scale-%s|%s", stage, name, sc, pn), fail = fail, no_row = no_row)
      kn_l2d_s_trace_row(name, pn, paste0("Q2-scale (", sc, ")"), v, if (nrow(tab)) kn_l2d_s_n_by_base(tab$base_seed, tab[[paste0("dlog_scale_", sc)]]) else NULL)   # L2D-M1 score fix3
      rows[[length(rows) + 1L]] <- cbind(cell = name, pair = pn, statistic = paste0("Q2-scale (", sc, ")"), o)
    }
  }
  res <- do.call(rbind, rows); if (length(cnts)) attr(res, "pair_counts") <- do.call(rbind, cnts)   # L2D-M1 score fix2: the counts of the pairs read, for kn_l2d_s_analyse
  res
}
# Q3 and Q4 rows from the forecast runs. A run is named by (fit rule, engine rule).
kn_l2d_s_ls_pair <- function(fcs_cell, a, b) {
  pick <- function(r) { x <- fcs_cell[fcs_cell$method == "karst" & fcs_cell$fit_rule == r[1L] & fcs_cell$engine_rule == r[2L] & fcs_cell$evaluable, ]; stats::setNames(x$ls, paste(x$dataset_id, x$horizon)) }
  xa <- pick(a); xb <- pick(b); k <- intersect(names(xa), names(xb))
  if (!length(k)) return(data.frame(unit = character(0), base_seed = integer(0), diff = numeric(0)))
  ds <- sub(" [0-9.]+$", "", k); bs <- fcs_cell$base_seed[match(ds, fcs_cell$dataset_id)]
  data.frame(unit = k, base_seed = bs, diff = xa[k] - xb[k], stringsAsFactors = FALSE)
}
kn_l2d_s_rows_q34 <- function(col, cell, stage) {
  name <- kn_l2d_s_cell_name(cell); tr <- cell$true_rule
  fc <- col$fcs[col$fcs$true_rule == tr & col$fcs$rate_id == cell$rate_id & col$fcs$generator == cell$generator & col$fcs$condition_id == cell$condition_id, ]
  fits_cell <- col$fits[col$fits$true_rule == tr & col$fits$rate_id == cell$rate_id & col$fits$generator == cell$generator & col$fits$condition_id == cell$condition_id, ]
  no_row <- cell$generator %in% KL2DS$floor_exempt_generators; rows <- list()
  add <- function(statistic, pn, a, b, ruleA, ruleB) {
    p <- kn_l2d_s_ls_pair(fc, a, b); fail <- kn_l2d_s_fail(fits_cell, ruleA, ruleB)
    sbv <- kn_l2d_s_by_base(p$base_seed, p$diff)
    o <- kn_l2d_s_outcome(sbv, KL2DS$m3, statistic, sprintf("L2d|M1|boot|%s|%s|%s|%s", stage, name, statistic, pn), fail = fail, no_row = no_row)
    kn_l2d_s_trace_row(name, pn, statistic, sbv, kn_l2d_s_n_by_base(p$base_seed, p$diff)); kn_l2d_s_trace_units(name, pn, statistic, p)   # L2D-M1 score fix3
    rows[[length(rows) + 1L]] <<- cbind(cell = name, pair = pn, statistic = statistic, o)
  }
  if (tr != "wuni") {                                  # Q3 is read on the non-uniform truths only (note 7.1, "Not by construction", point 1)
    add("Q3-gain", sprintf("LS(%s,%s) - LS(wuni,wuni)", tr, tr), c(tr, tr), c("wuni", "wuni"), tr, "wuni")
    add("Q3-cancel", sprintf("LS(wuni,wuni) - LS(wuni,%s)", tr), c("wuni", "wuni"), c("wuni", tr), "wuni", "wuni")
  }
  wrong <- switch(tr, wuni = c("wlin3", "wlen"), wlin3 = "wlin3rev", wlen = "wlenrev")
  for (w in wrong) add("Q4-cost", sprintf("LS(%s,%s) - LS(wuni,wuni)", w, w), c(w, w), c("wuni", "wuni"), w, "wuni")
  do.call(rbind, rows)
}

# ---- 7. Analysis: everything ---------------------------------------------------------------------------------------------------------------------------------------
kn_l2d_s_weights <- function() stats::setNames(lapply(KL2DS$rules, kn_l2d_rate_weights), KL2DS$rules)
# Returns list(outcomes (all rows), pair_tables, pair_flat, c1, c2, c3, c4, c5, pair_counts (L2D-M1 score fix2: per cell and pair, the data sets used or skipped, by reason)).
kn_l2d_s_analyse <- function(col, stage, weights = kn_l2d_s_weights(), beta_of_rate = kt_beta, interval = "auto") {   # L2D-M1 S1: interval = auto (stage default) | bootstrap | exact
  mode <- kn_l2d_s_interval_for(stage, interval); kn_l2d_s_exact_check(); KL2DS_MODE$interval <- mode; on.exit(KL2DS_MODE$interval <- "bootstrap", add = TRUE)   # L2D-M1 S1: the rule for every row of this analysis; the code's ranks are checked against the note first
  kn_l2d_s_trace_reset(); cells <- kn_l2d_s_cells(col$fits); out <- list(); ptabs <- list(); cnts <- list()   # L2D-M1 score fix3: reset of the trace                         # L2D-M1 score fix2: cnts
  add_counts <- function(cell, pn, cn) if (!is.null(cn) && nrow(cn)) cnts[[length(cnts) + 1L]] <<- data.frame(cell = kn_l2d_s_cell_name(cell), pair = pn, cn, stringsAsFactors = FALSE)   # L2D-M1 score fix2
  for (i in seq_len(nrow(cells))) {
    cell <- cells[i, , drop = FALSE]; beta <- beta_of_rate(cell$rate_id)
    pr <- KL2DS$pairs[KL2DS$pairs$true == cell$true_rule, , drop = FALSE]
    for (k in seq_len(nrow(pr))) {
      r <- kn_l2d_s_rows_q12(col, cell, pr[k, ], weights, beta, stage, read = pr$read[k])
      out[[length(out) + 1L]] <- r$rows; ptabs[[paste(kn_l2d_s_cell_name(cell), pr$A[k], pr$B[k])]] <- r$table
      add_counts(cell, sprintf("%s vs %s", pr$A[k], pr$B[k]), r$counts)                                      # L2D-M1 score fix2
    }
    sc <- kn_l2d_s_rows_scale(col, cell, weights, beta, stage); out[[length(out) + 1L]] <- sc
    sc_cn <- attr(sc, "pair_counts"); if (!is.null(sc_cn)) for (pn in unique(sc_cn$pair)) add_counts(cell, pn, sc_cn[sc_cn$pair == pn, c("reason", "n"), drop = FALSE])   # L2D-M1 score fix2
    q <- kn_l2d_s_rows_q34(col, cell, stage); if (!is.null(q)) out[[length(out) + 1L]] <- q
  }
  outcomes <- do.call(rbind, out); rownames(outcomes) <- NULL
  pair_flat <- do.call(rbind, ptabs[vapply(ptabs, function(x) is.data.frame(x) && nrow(x) > 0L, NA)]); if (!is.null(pair_flat)) rownames(pair_flat) <- NULL
  pc <- if (length(cnts)) unique(do.call(rbind, cnts)) else NULL; if (!is.null(pc)) rownames(pc) <- NULL      # L2D-M1 score fix2: the scale pairs repeat pairs of Q1/Q2; one line each
  trc <- kn_l2d_s_trace_tables(outcomes)                                                                   # L2D-M1 score fix3
  ro <- kn_l2d_s_readout_table(col)                                                                         # L2D-M1 S1
  list(outcomes = outcomes, pair_tables = ptabs, pair_flat = pair_flat, pair_counts = pc, forecast_units = kn_l2d_s_unit_table(col), per_base = trc$per_base, boot_settings = trc$boot, q34_units = trc$units, c1 = kn_l2d_s_c1_with_readouts(kn_l2d_s_c1(col, cells), ro$by_fit), c2 = kn_l2d_s_c2(col, cells), c3 = kn_l2d_s_c3(col, cells), c4 = kn_l2d_s_c4(col, cells), c5 = kn_l2d_s_c5_table(col),
       readouts = ro$by_fit, majors_distance = ro$by_major, interval = mode)   # L2D-M1 S1: C1 with the read-out medians, the two new tables, the rule used
}
# Table C1: per cell and fit rule: counts (attempted, ok, no map, error, missing), the share of data sets where this rule failed and the best other succeeded, LS with its own engine.
kn_l2d_s_c1 <- function(col, cells) {
  do.call(rbind, lapply(seq_len(nrow(cells)), function(i) {
    cell <- cells[i, , drop = FALSE]
    f <- col$fits[col$fits$true_rule == cell$true_rule & col$fits$rate_id == cell$rate_id & col$fits$generator == cell$generator & col$fits$condition_id == cell$condition_id, ]
    fc <- col$fcs[col$fcs$true_rule == cell$true_rule & col$fcs$rate_id == cell$rate_id & col$fcs$generator == cell$generator & col$fcs$condition_id == cell$condition_id & col$fcs$method == "karst" & col$fcs$kind == "own", ]
    do.call(rbind, lapply(unique(f$fit_rule), function(fr) {
      x <- f[f$fit_rule == fr, ]; others <- setdiff(unique(f$fit_rule), fr)
      share <- if (length(others)) max(vapply(others, function(o) { y <- f[f$fit_rule == o, ]; ids <- intersect(x$dataset_id, y$dataset_id); mean(x$status[match(ids, x$dataset_id)] != "ok" & y$status[match(ids, y$dataset_id)] == "ok") }, 0)) else NA_real_
      u <- fc[fc$fit_rule == fr & fc$engine_rule == fr & fc$evaluable, ]
      data.frame(cell = kn_l2d_s_cell_name(cell), fit_rule = fr, attempted = nrow(x), ok = sum(x$status == "ok"), no_map = sum(x$no_map), error = sum(x$status == "error"), missing = sum(x$status == "missing"),
                 share_error_where_other_ok = share, n_forecast_units = nrow(u), ls_own_engine = if (nrow(u)) mean(u$ls) else NA_real_, stringsAsFactors = FALSE)
    }))
  }))
}
# Table C2 (note 8): C1 by design (interval x depth), no rows.
kn_l2d_s_c2 <- function(col, cells) {
  do.call(rbind, lapply(sort(unique(col$fits$design_id)), function(d) {
    sub <- col; sub$fits <- col$fits[col$fits$design_id == d, , drop = FALSE]; sub$fcs <- col$fcs[col$fcs$design_id == d, , drop = FALSE]
    x <- kn_l2d_s_c1(sub, cells); if (is.null(x) || !nrow(x)) return(NULL); cbind(design_id = d, x)
  }))
}
# The level table's medians joined to C1 (note 8 lists the RMS columns in C1).
kn_l2d_s_c1_with_level <- function(c1, level) {
  if (is.null(level) || !nrow(level) || is.null(c1) || !nrow(c1)) return(c1)
  level$cell <- paste(level$true_rule, level$rate_id, level$generator, level$condition_id, sep = "|")
  a <- stats::aggregate(cbind(rms, rms_sym, rms_anti) ~ cell + fit_rule, data = level, FUN = stats::median)
  names(a)[3:5] <- c("median_rms_step", "median_rms_sym", "median_rms_anti")
  merge(c1, a, by = c("cell", "fit_rule"), all.x = TRUE, sort = FALSE)
}
# L2D-M1 S1 (begin): the fitted scales, the intercept, the number of majors and their distance from the founder, from extra$l2d_m1 of the ok fits (core note item 5; 16r (e)).
# The distance of a major from the founder: the summed absolute copy-number difference from the diploid karyotype (2 on each chromosome) over the 22 autosomes. A label that does not parse to 22 integers gets NA.
kn_l2d_s_founder_distance <- function(labels) {
  vapply(as.character(labels), function(l) { p <- suppressWarnings(as.integer(strsplit(l, ".", fixed = TRUE)[[1L]])); if (length(p) != KL2DS$n_autosomes || anyNA(p)) NA_real_ else sum(abs(p - KL2DS$founder_cn)) }, 0, USE.NAMES = FALSE)
}
# Per ok fit with usable scales, intercept and majors: one row (the fit keys, the three scales, the intercept, n_majors, median and maximum distance of its majors, the number of unparsed labels). A fit without a MAP
# keeps its read-outs and is included (no_map is a column). Also one row per major of a data set (taken from the first ok fit of the data set; the majors are equal across the rules, check C5).
# Returns list(by_fit, by_major); attribute "n_skipped" of by_fit: ok fits left out for lack of read-outs.
kn_l2d_s_readout_table <- function(col) {
  af <- col$fits; rows <- list(); mrows <- list(); done <- new.env(parent = emptyenv()); n_skip <- 0L
  for (i in seq_len(nrow(af))) {
    if (af$status[i] != "ok") next
    d <- col$details[[paste(af$dataset_id[i], af$fit_rule[i], sep = "|")]]$readouts
    sc <- if (is.list(d)) d[["scales"]] else NULL; co <- if (is.list(d)) d[["coefficients"]] else NULL; mj <- if (is.list(d)) as.character(d[["majors"]]) else character(0)
    if (!is.numeric(sc) || !all(c("dosage", "curvature", "residual") %in% names(sc)) || !is.data.frame(co) || !all(c("name", "estimate") %in% names(co)) || !("intercept" %in% co$name) || !length(mj)) { n_skip <- n_skip + 1L; next }
    dist <- kn_l2d_s_founder_distance(mj); fin <- dist[is.finite(dist)]
    rows[[length(rows) + 1L]] <- data.frame(dataset_id = af$dataset_id[i], population_id = af$population_id[i], base_seed = af$base_seed[i], true_rule = af$true_rule[i], fit_rule = af$fit_rule[i], rate_id = af$rate_id[i],
                                            generator = af$generator[i], condition_id = af$condition_id[i], design_id = af$design_id[i], no_map = isTRUE(af$no_map[i]),
                                            scale_dosage = unname(sc["dosage"]), scale_curvature = unname(sc["curvature"]), scale_residual = unname(sc["residual"]), intercept = co$estimate[match("intercept", co$name)],
                                            n_majors = length(mj), founder_distance_median = if (length(fin)) stats::median(fin) else NA_real_, founder_distance_max = if (length(fin)) max(fin) else NA_real_,
                                            n_majors_unparsed = sum(!is.finite(dist)), stringsAsFactors = FALSE)
    if (is.null(done[[af$dataset_id[i]]])) {
      done[[af$dataset_id[i]]] <- TRUE
      mrows[[length(mrows) + 1L]] <- data.frame(dataset_id = af$dataset_id[i], base_seed = af$base_seed[i], true_rule = af$true_rule[i], rate_id = af$rate_id[i], generator = af$generator[i], condition_id = af$condition_id[i],
                                               design_id = af$design_id[i], major = mj, founder_distance = dist, stringsAsFactors = FALSE)
    }
  }
  bind <- function(x) if (length(x)) { r <- do.call(rbind, x); rownames(r) <- NULL; r } else NULL
  by_fit <- bind(rows); if (!is.null(by_fit)) attr(by_fit, "n_skipped") <- n_skip
  list(by_fit = by_fit, by_major = bind(mrows))
}
# The medians of table C1 by cell and fit rule (across the data sets of the cell): the three scales, the intercept, the number of majors, the median and the maximum distance from the founder (median over data sets of
# the per-data-set median; median and largest of the per-data-set maximum). The rows and columns of C1 stay as they are; NA where a cell has no usable fit. ABM-alfak cells get the same columns.
kn_l2d_s_c1_with_readouts <- function(c1, ro) {
  if (is.null(c1) || !nrow(c1)) return(c1)
  spec <- list(median_scale_dosage = c("scale_dosage", stats::median), median_scale_curvature = c("scale_curvature", stats::median), median_scale_residual = c("scale_residual", stats::median),
               median_intercept = c("intercept", stats::median), median_n_majors = c("n_majors", stats::median), median_founder_distance_median = c("founder_distance_median", stats::median),
               median_founder_distance_max = c("founder_distance_max", stats::median), max_founder_distance_max = c("founder_distance_max", max))
  key_c <- paste(c1$cell, c1$fit_rule, sep = "\r")
  key_r <- if (is.null(ro) || !nrow(ro)) character(0) else paste(paste(ro$true_rule, ro$rate_id, ro$generator, ro$condition_id, sep = "|"), ro$fit_rule, sep = "\r")
  for (nm in names(spec)) {
    v <- if (length(key_r)) ro[[spec[[nm]][[1L]]]] else numeric(0); f <- spec[[nm]][[2L]]
    c1[[nm]] <- vapply(key_c, function(z) { x <- v[key_r == z]; x <- x[is.finite(x)]; if (length(x)) f(x) else NA_real_ }, 0, USE.NAMES = FALSE)
  }
  c1
}
# L2D-M1 S1 (end)
# Table C3: fit rule x engine rule on the non-uniform truths: mean LS over the evaluable units.
kn_l2d_s_c3 <- function(col, cells) {
  fc <- col$fcs[col$fcs$method == "karst" & col$fcs$true_rule != "wuni" & col$fcs$evaluable, ]
  if (!nrow(fc)) return(data.frame())
  a <- stats::aggregate(ls ~ true_rule + rate_id + generator + condition_id + fit_rule + engine_rule + kind, data = fc, FUN = function(v) c(n = length(v), mean = mean(v)))
  cbind(a[, setdiff(names(a), "ls")], n_units = a$ls[, "n"], ls_mean = a$ls[, "mean"])
}
# Table C4: the references at the true rule and "no change" beside the fits. ("No change" has no run: the score step makes it from the parent; it needs the parent and
# the draws, which only the target record holds, so its LS is computed by the caller through kn_l2d_s_no_change when targets are at hand.)
kn_l2d_s_c4 <- function(col, cells) {
  fc <- col$fcs[col$fcs$method %in% c("ref_true_landscape", "ref_neutral") & col$fcs$evaluable, c("true_rule", "rate_id", "generator", "condition_id", "method", "ls")]
  if (!is.null(col$nochange)) { nc <- col$nochange[col$nochange$evaluable, c("true_rule", "rate_id", "generator", "condition_id", "method", "ls")]; fc <- rbind(fc, nc) }
  if (!nrow(fc)) return(data.frame())
  a <- stats::aggregate(ls ~ true_rule + rate_id + generator + condition_id + method, data = fc, FUN = function(v) c(n = length(v), mean = mean(v)))
  cbind(a[, setdiff(names(a), "ls")], n_units = a$ls[, "n"], ls_mean = a$ls[, "mean"])
}
# Table C5 (gate part is the summary of the gates; here): every recorded outcome of the forecast runs and of the fits.
# L2D-M1 score fix2: a `class` column (kn_l2d_s_status_class) beside the free text, so that "fit has no map", "no start cell on the map", "fit ended in error" and "extinct at the horizon" are named in the table (the first three columns are as in Ver2).
kn_l2d_s_c5_table <- function(col) {
  rbind(data.frame(kind = "fit", outcome = names(table(col$fits$status)), n = as.integer(table(col$fits$status)), class = ifelse(names(table(col$fits$status)) == "ok", "ok", ifelse(names(table(col$fits$status)) == "error", "fit ended in error", "no completed record")), stringsAsFactors = FALSE),
        data.frame(kind = "forecast (run x horizon)", outcome = names(table(col$fcs$status)), n = as.integer(table(col$fcs$status)), class = kn_l2d_s_status_class(names(table(col$fcs$status))), stringsAsFactors = FALSE))
}

# L2D-M1 score fix2 (begin): the cross-check of the true fitness over the data sets with a valid truth, as a function. `io$read(io$truth_file(row))[["truth"]][["nodes"]]` is the node table (Ver2 read `$nodes` at the top of the
# record: NULL, so the cross-check could not have run); it is used here and not kept. `pop_get(generator, population_id)` the (slim) population; `fitness_of(pop, K, generator)` the scorer's true fitness; `parse_fn` the label parser.
kn_l2d_s_cross_all <- function(col, io, pop_get, fitness_of, parse_fn) {
  vapply(unique(col$fits$dataset_id[col$fits$truth_valid]), function(id) {
    r <- col$fits[col$fits$dataset_id == id, , drop = FALSE][1L, ]; nodes <- io$read(io$truth_file(r))[["truth"]][["nodes"]]; pop <- pop_get(r$generator, r$population_id)
    if (!is.data.frame(nodes) || !all(c("karyotype", "fitness") %in% names(nodes))) stop(sprintf("STOP (L2D-M1 score fix2): the truth object of data set %s has no node table with karyotype and fitness", id), call. = FALSE)
    K <- parse_fn(as.character(nodes$karyotype)); storage.mode(K) <- "integer"
    kn_l2d_s_crosscheck(stats::setNames(fitness_of(pop, K, r$generator), as.character(nodes$karyotype)), nodes) }, 0)
}
# L2D-M1 score fix2 (end)

# L2D-M1 S1 (begin): the lookup of a file under two results roots. `p1` under the first root (--label), `p2` under the second (--also-label); `companion` also counts p's ".run.tsv" (a fit or forecast record is a pair of files).
# A file present under only one root is taken from there; present under neither: p1 (the caller counts it as missing under the first root); present under BOTH: a STOP (defect). Read only: it only asks whether files exist.
kn_l2d_s_resolve_path <- function(p1, p2, companion = FALSE, exists = file.exists) {
  here <- function(p) isTRUE(exists(p)) || (companion && isTRUE(exists(paste0(p, ".run.tsv"))))
  a <- here(p1); b <- here(p2)
  if (a && b) stop(sprintf("STOP (L2D-M1 S1): the file is present under both labels (a defect): %s and %s", p1, p2), call. = FALSE)
  if (b) p2 else p1
}
# The io list of the scorer (the paths of the records) over one results root or two. `res`, `truth_root`: the first root (--label); `res_alt`, `truths_alt`: the second (--also-label), or NULL; `seen`: an environment that
# collects the paths taken from the second root (path -> kind). Without a second root every path is Ver4's. `pick(kind, p1, p2, companion)` is also used for the populations (kind "population").
kn_l2d_s_make_io <- function(res, truth_root, res_alt = NULL, truths_alt = NULL, seen = new.env(parent = emptyenv())) {
  pick <- function(kind, p1, p2, companion = FALSE) { if (is.null(p2)) return(p1); r <- kn_l2d_s_resolve_path(p1, p2, companion); if (identical(r, p2)) seen[[p2]] <- kind; r }
  fit_path <- function(root, r) kn_run2_out_file(root, list(kind = "fit", method = "karst", rate_id = r$rate_id, row_id = r$row_id))
  fc_path <- function(root, r) kn_run2_out_file(root, list(kind = "forecast", method = r$method, rate_id = r$rate_id, row_id = r$row_id))
  target_path <- function(root, r) file.path(dirname(kn_run2_out_file(root, list(kind = "forecast", method = "ref_true_landscape", rate_id = r$rate_id, row_id = r$row_id))), paste0(r$dataset_id, "__fc_targets.rds"))
  truth_path <- function(root, r) file.path(root, r$generator, paste0(r$dataset_id, "__truth.rds"))
  list(pick = pick, io = list(fit_file = function(r) pick("fit", fit_path(res, r), if (!is.null(res_alt)) fit_path(res_alt, r), TRUE),
                              fc_file = function(r) pick("forecast", fc_path(res, r), if (!is.null(res_alt)) fc_path(res_alt, r), TRUE),
                              target_file = function(r) pick("target", target_path(res, r), if (!is.null(res_alt)) target_path(res_alt, r)),
                              truth_file = function(r) pick("truth", truth_path(truth_root, r), if (!is.null(truths_alt)) truth_path(truths_alt, r)),
                              has = function(f) file.exists(f), read = function(f) { kn_run2_assert_guard(); readRDS(f) }))
}
# L2D-M1 S1 (end)

# ---- 8. The script ---------------------------------------------------------------------------------------------------------------------------------------------------
if (sys.nframe() == 0L) {
  a <- commandArgs(trailingOnly = TRUE)
  o <- list(); i <- 1L; while (i <= length(a)) { o[[sub("^--", "", a[i])]] <- a[i + 1L]; i <- i + 2L }
  if (is.null(o$fits) || is.null(o$stage) || !(o$stage %in% c("timing", "pilot", "core"))) stop("usage: kn_l2d_m1_score_Ver6.R --fits TABLE --stage timing|pilot|core [--label l2d_m1p_<date>|l2d_m1c_<date>] [--also-label l2d_m1p_<date>] [--interval auto|bootstrap|exact] [--out DIR] [--results DIR] [--populations DIR] [--datasets DIR] [--truths DIR] [--sacct FILE]", call. = FALSE)   # L2D-M1 S1
  if (identical(o$stage, "core") && identical(o$interval, "bootstrap")) stop("STOP (L2D-M1 S4_fix): stage core does not take --interval bootstrap (core note item 4: the exact interval rule is fixed in code)", call. = FALSE)   # L2D-M1 S4_fix: before any setup
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
  source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_task_common.R"))                           # (1) kn_guard, simulators (the level tables need the landscapes), kn_guard again
  suppressPackageStartupMessages(library(digest)); loadNamespace("karst")
  source(file.path(KN_STUDY, "R", "kn_split_guard.R")); source(file.path(KN_STUDY, "R", "kn_run2_lib.R"))
  source(file.path(KN_STUDY, "R", "kn_measures.R")); source(file.path(KN_STUDY, "R", "kn_forecast_measures.R"))
  source(file.path(KN_STUDY, "R", "kn_l2d_rate_plugins_Ver2.R"))
  kn_guard_install(sealed = file.path(KN_STUDY, "isolation", "SEALED.tsv"), allowed = KN_ALLOWED, strict = TRUE)
  fits_file <- if (grepl("^/", o$fits)) o$fits else file.path(KN_STUDY, o$fits); tdir <- dirname(fits_file)
  tabs <- list(datasets = kn_split_guard_start(file.path(tdir, "l2d_m1_datasets.tsv")), forecasts = kn_split_guard_start(file.path(tdir, "l2d_m1_forecasts.tsv")))
  tabs$fits <- kn_split_guard_start(fits_file); kn_run2_assert_guard()                              # (3) the LAST setup step
  rank <- match(o$stage, KL2DM1_stages <- c("timing", "pilot", "core"))
  for (nm in names(tabs)) tabs[[nm]] <- tabs[[nm]][match(tabs[[nm]]$stage, KL2DM1_stages) <= rank, , drop = FALSE]
  lab_root <- if (!is.null(o$label)) { if (!grepl("^l2d_m1[pc]_[A-Za-z0-9_.-]+$", o$label)) stop("--label must be l2d_m1p_<date> (the pilot, timing unit included) or l2d_m1c_<date>", call. = FALSE); file.path(KN_STUDY, "results_hpc", "l2d", o$label) } else NULL
  if (!is.null(lab_root)) { if (is.null(o$results)) o$results <- file.path(lab_root, "run2"); if (is.null(o$truths)) o$truths <- file.path(lab_root, "truths"); if (is.null(o$populations)) o$populations <- file.path(lab_root, "populations") }
  # L2D-M1 S1 (begin): the interval rule and the second results root.
  interval <- kn_l2d_s_interval_for(o$stage, if (is.null(o$interval)) "auto" else o$interval)
  also <- o[["also-label"]]; also_root <- NULL
  if (!is.null(also)) {
    if (is.null(o$label)) stop("--also-label needs --label", call. = FALSE)
    if (!grepl("^l2d_m1p_[A-Za-z0-9_.-]+$", also)) stop("--also-label must be a pilot label l2d_m1p_<date>", call. = FALSE)
    if (identical(also, o$label)) stop("--also-label must differ from --label", call. = FALSE)
    also_root <- file.path(KN_STUDY, "results_hpc", "l2d", also)
    if (!dir.exists(also_root)) stop(sprintf("--also-label: the folder %s does not exist", also_root), call. = FALSE)
  }
  res_alt <- if (!is.null(also_root)) file.path(also_root, "run2"); truths_alt <- if (!is.null(also_root)) file.path(also_root, "truths"); pop_alt <- if (!is.null(also_root)) file.path(also_root, "populations")
  also_seen <- new.env(parent = emptyenv())                                                       # the files taken from the second root: path -> kind
  # L2D-M1 S1 (end)
  res <- if (!is.null(o$results)) o$results else file.path(KN_OUT, "l2d", "results")
  # L2D-M1 S1: the file lookup (one root, or two with --also-label) is kn_l2d_s_make_io; without --also-label its paths are Ver4's
  mk_io <- kn_l2d_s_make_io(res, if (!is.null(o$truths)) o$truths else file.path(KN_OUT, "l2d_m1_truths"), res_alt, truths_alt, also_seen); io <- mk_io$io; pick <- mk_io$pick
  say <- function(title, x) message("kn_l2d_m1_score: ", title, "\n", paste(utils::capture.output(print(x, row.names = FALSE, right = FALSE)), collapse = "\n"))   # L2D-M1 score fix2
  col <- kn_l2d_s_collect(tabs, io)                                                              # L2D-M1 score fix2: prints the truth counts per cell and the unit reasons; STOPs on a missing truth file or a cell with no evaluable data set
  if (any(col$fits$status == "missing")) message(sprintf("kn_l2d_m1_score: WARNING: %d fit(s) have no completed record; each counts as ended in error in the `fail` row. Score only after the last memory tier.", sum(col$fits$status == "missing")))
  an <- kn_l2d_s_analyse(col, o$stage, interval = interval)                                      # L2D-M1 S1: interval
  message("kn_l2d_m1_score: interval rule for the outcome rows: ", interval, if (identical(interval, "exact")) "; the exact ranks by number of base seeds (core note item 7):\n" else "\n", if (identical(interval, "exact")) paste(utils::capture.output(print(kn_l2d_s_exact_table(), row.names = FALSE, right = FALSE)), collapse = "\n") else "")   # L2D-M1 S1
  say("data sets used or skipped in the pair tables, by cell, pair and reason (a skip is counted, never silent)", an$pair_counts)   # L2D-M1 score fix2
  pop_root <- if (!is.null(o$populations)) o$populations else file.path(KN_OUT, "l2d_m1_populations")
  # L2D-M1 score fix2: one cache of the populations, slimmed to what the level tables and the cross-check use (the landscape and the 22 rates); a missing population file is a STOP with its path, not a readRDS error
  pops <- new.env(parent = emptyenv())
  pop_get <- function(generator, population_id) {
    key <- paste(generator, population_id, sep = "/")
    if (is.null(pops[[key]])) {
      pf <- pick("population", file.path(pop_root, generator, paste0(population_id, ".rds")), if (!is.null(pop_alt)) file.path(pop_alt, generator, paste0(population_id, ".rds")))   # L2D-M1 S1: second root
      if (!io$has(pf)) stop(sprintf("STOP (L2D-M1 score fix2): the population file %s is missing (the level tables and the cross-check need it)", pf), call. = FALSE)
      p <- io$read(pf); pops[[key]] <- list(landscape = p$landscape, beta_chr = p$beta_chr); rm(p)
    }
    pops[[key]]
  }
  # L2D-M1 score fix2: the true fitness only where the karyotype is viable for its generator and the landscape's rule (kn_run2_viable); Ver2 asked the simulator for every label and set the non-viable ones to NA afterwards (same values; no call outside the rule)
  fitness_of <- function(pop, K, generator) { ff <- rep(NA_real_, nrow(K)); vi <- kn_run2_viable(K, pop$landscape, generator); if (any(vi)) ff[vi] <- as.numeric(rv_landscape_parts(pop$landscape, K[vi, , drop = FALSE], rv_grf_style(generator))$fitness); ff }
  an$level <- kn_l2d_s_level_table(col, function(r) pop_get(r$generator, r$population_id), function(pop, labels, generator) {
    K <- kn_run2_stt_parse_karyotypes(labels); storage.mode(K) <- "integer"
    kn_l2d_s_true_net_rate(fitness_of(pop, K, generator), K, as.numeric(pop$beta_chr), generator)
  })
  an$level_counts <- attr(an$level, "level_counts"); say("fits used or skipped in the level tables, by reason", an$level_counts)   # L2D-M1 score fix2
  # the cross-check of the true fitness (note 7.2): the scorer's f at the truth object's nodes against the node field `fitness`; above 1e-12 it is told to the main session
  cross <- kn_l2d_s_cross_all(col, io, pop_get, fitness_of, kn_run2_stt_parse_karyotypes)        # L2D-M1 score fix2: as a function (tested on stubs)
  an$c1 <- kn_l2d_s_c1_with_level(an$c1, an$level)
  an$crosscheck <- data.frame(dataset_id = names(cross), max_abs_difference = as.numeric(cross), stringsAsFactors = FALSE)
  if (any(cross > 1e-12, na.rm = TRUE)) message("kn_l2d_m1_score: CROSS-CHECK: the true fitness differs from the node field fitness by more than 1e-12 (largest ", format(max(cross, na.rm = TRUE)), "): tell the main session before the other units run")
  out <- if (!is.null(o$out)) o$out else file.path(KN_OUT, "l2d", paste0("score_", o$stage)); dir.create(out, recursive = TRUE, showWarnings = FALSE)
  utils::write.table(an$crosscheck, file.path(out, sprintf("crosscheck_true_fitness_%s.tsv", o$stage)), sep = "\t", quote = FALSE, row.names = FALSE)
  # L2D-M1 S1: the new tables (the read-outs by fit, the founder distance by major, the files taken from the second root)
  for (nm in c("readouts", "majors_distance")) if (!is.null(an[[nm]])) utils::write.table(an[[nm]], file.path(out, sprintf("%s_%s.tsv", if (nm == "readouts") "fit_readouts" else "majors_founder_distance", o$stage)), sep = "\t", quote = FALSE, row.names = FALSE)
  if (!is.null(also_root)) {
    ap <- sort(ls(also_seen)); ak <- if (length(ap)) unlist(mget(ap, envir = also_seen), use.names = FALSE) else character(0); at <- table(ak)
    utils::write.table(data.frame(kind = ak, path = ap, stringsAsFactors = FALSE), file.path(out, sprintf("also_label_reads_%s.tsv", o$stage)), sep = "\t", quote = FALSE, row.names = FALSE)
    message(sprintf("kn_l2d_m1_score: %d file(s) were read from the second root %s (by kind: %s)", length(ap), also, if (length(at)) paste(sprintf("%s %d", names(at), as.integer(at)), collapse = ", ") else "none"))
  }
  if (!is.null(o$sacct)) utils::write.table(utils::read.delim(o$sacct, stringsAsFactors = FALSE), file.path(out, sprintf("table_c5_cpu_hours_%s.tsv", o$stage)), sep = "\t", quote = FALSE, row.names = FALSE)   # CPU hours by kind of task (from hpc/l2d_m1_sacct.sh lines, made into a table by the caller)
  for (nm in c("outcomes", "c1", "c2", "c3", "c4", "c5", "level", "pair_flat")) utils::write.table(an[[nm]], file.path(out, sprintf("%s_%s.tsv", if (nm == "outcomes") "outcome_rows" else if (nm == "level") "level_by_fit" else if (nm == "pair_flat") "pair_tables_by_data_set" else paste0("table_", nm), o$stage)), sep = "\t", quote = FALSE, row.names = FALSE)
  utils::write.table(col$fits, file.path(out, sprintf("fit_status_%s.tsv", o$stage)), sep = "\t", quote = FALSE, row.names = FALSE)
  # L2D-M1 score fix2: the counts as tables (one more file each; the files of Ver2 are written as before)
  for (nm in c("truth_counts", "unit_reasons")) if (!is.null(col[[nm]])) utils::write.table(col[[nm]], file.path(out, sprintf("%s_%s.tsv", nm, o$stage)), sep = "\t", quote = FALSE, row.names = FALSE)
  # L2D-M1 score fix3: the per-unit and per-base-seed tables and the bootstrap settings (output only)
  for (nm in c("forecast_units", "per_base", "boot_settings", "q34_units")) if (!is.null(an[[nm]])) utils::write.table(an[[nm]], file.path(out, sprintf("%s_%s.tsv", switch(nm, forecast_units = "forecast_units", per_base = "per_base_seed_sb", boot_settings = "bootstrap_settings", q34_units = "q34_unit_differences"), o$stage)), sep = "\t", quote = FALSE, row.names = FALSE)
  for (nm in c("pair_counts", "level_counts")) if (!is.null(an[[nm]])) utils::write.table(an[[nm]], file.path(out, sprintf("%s_%s.tsv", nm, o$stage)), sep = "\t", quote = FALSE, row.names = FALSE)
  cat(sprintf("kn_l2d_m1_score: stage %s: %d fits, %d forecast units, %d outcome rows (interval rule %s); written to %s\n", o$stage, nrow(col$fits), nrow(col$fcs), nrow(an$outcomes), interval, out))   # L2D-M1 S1: interval
}
