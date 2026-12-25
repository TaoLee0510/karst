# kn_l2d_m1_score_Ver2.R (fix round L2D_M1.7_fix of kn_l2d_m1_score.R, unchanged; audit L2D_M1.8 findings 1, 2, 9, 10 and remarks 14 to 16) -- read-outs, outcome rows and comparison tables of stage M1 of line L2d (step M1.7; design/D2d_RATE_M1_r2.md, sha256
# efaa61a24e1906a48a89fdd30aa8bb816521db1933a05700bbee714e0e38568c, sections 7, 8, 9, 11).
#
#   Rscript R/kn_l2d_m1_score_Ver2.R --fits TABLE --stage pilot|core|timing [--label l2d_m1p_<date>|l2d_m1c_<date>] [--out DIR] [--results DIR] [--populations DIR] [--datasets DIR] [--truths DIR] [--sacct FILE]
#   source("R/kn_l2d_m1_score_Ver2.R")      (functions only; KN_STUDY must be set and R/kn_run2_lib.R, R/kn_l2d_rate_plugins_Ver2.R sourced first)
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
  version = "L2d M1 score Ver2 (design/D2d_RATE_M1_r2.md efaa61a2)",
  note_sha256 = "efaa61a24e1906a48a89fdd30aa8bb816521db1933a05700bbee714e0e38568c",
  m1 = 0.001, m2 = 0.10, m3 = 0.01, fail_share = 0.05, floor = 10L, n_boot = 10000L, conf = 0.95, share_ref = 0.5, floor_exempt_generators = "abm_alfak",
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
# One outcome row. `sb`: named numeric, one value per base seed (NA dropped). `fail`: NULL or list(share, rule, other) of the worst failing rule of the pair.
# Returns a one-row data frame: n_base, median, lo, hi, word, row, sentence.
kn_l2d_s_outcome <- function(sb, margin, statistic, key, fail = NULL, floor = KL2DS$floor, n_boot = KL2DS$n_boot, no_row = FALSE) {
  sb <- sb[is.finite(sb)]; n <- length(sb)
  out <- function(M, lo, hi, word, row, sentence) data.frame(n_base = n, median = M, lo = lo, hi = hi, word = word, row = row, sentence = sentence, stringsAsFactors = FALSE)
  if (no_row) return(out(if (n) stats::median(sb) else NA_real_, NA_real_, NA_real_, NA_character_, "table only (no outcome row)", "Shown as a table; the cell has fewer base seeds than the floor by construction."))
  if (!is.null(fail) && is.finite(fail$share) && fail$share > KL2DS$fail_share)
    return(out(NA_real_, NA_real_, NA_real_, NA_character_, "fail", sprintf(KL2DS$sentence_fail, fail$rule, 100 * fail$share, fail$other)))
  if (n < floor) return(out(if (n) stats::median(sb) else NA_real_, NA_real_, NA_real_, "UNCLEAR", "UNCLEAR (counts)", KL2DS$sentence_floor))
  idx <- kn_l2d_s_boot_idx(n, key, n_boot)
  b <- kn_l2d_s_row_medians(unname(sb), idx)
  a <- (1 - KL2DS$conf) / 2; q <- stats::quantile(b, c(a, 1 - a), names = FALSE)
  M <- stats::median(sb); w <- kn_l2d_s_word(M, q[1L], q[2L], margin)
  out(M, q[1L], q[2L], w, w, KL2DS$sentences[[statistic]][[w]])
}
# Q2-share: the ratio of the median of Aq over the median of A1 (aligned base seeds), with the interval of the ratio (both medians recomputed in each resample);
# the reading rule with the reference 0.5 and no margin. `sb_aq`, `sb_a1`: aligned named vectors.
kn_l2d_s_share <- function(sb_aq, sb_a1, key, fail = NULL, floor = KL2DS$floor, n_boot = KL2DS$n_boot) {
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
  if (!io$has(f) || !io$has(paste0(f, ".run.tsv"))) return(list(status = "missing"))
  r <- io$read(f)
  if (!identical(r$status, "ok")) return(list(status = "error", message = r$message))
  l <- r$extra$l2d_m1
  list(status = "ok", no_map = is.null(r$map), domain = sort(as.character(r$domain)), majors = sort(as.character(l$majors)), readouts = l, rule = r$extra$l2d_rate$rule_id,
       kernel_sha256 = as.character(r$extra$l2d_rate$kernel_sha256),
       arm = r$arm, beta_chr = r$extra$l2d_rate$beta_chr, seconds = r$seconds)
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
# Reads every fit and forecast of the tables. Returns list(fits (a data frame, one row per fit row), details (the fit objects by "<data set>|<rule>"), fcs (one row per
# forecast row and horizon), targets_ok, outcomes (counts of every recorded outcome)).
kn_l2d_s_collect <- function(tabs, io, true_rate_fn = NULL) {
  ds <- tabs$datasets; ft <- tabs$fits; fc <- tabs$forecasts
  truth <- lapply(stats::setNames(ds$dataset_id, ds$dataset_id), function(id) { r <- ds[ds$dataset_id == id, , drop = FALSE]; f <- io$truth_file(r); if (io$has(f)) io$read(f)[c("truth_valid", "scored_fit")] else NULL })
  fits <- list(); details <- list()
  for (i in seq_len(nrow(ft))) {
    r <- ft[i, , drop = FALSE]; x <- kn_l2d_s_fit_read(io, r)
    details[[paste(r$dataset_id, r$fit_rule_id, sep = "|")]] <- x
    fits[[i]] <- data.frame(dataset_id = r$dataset_id, population_id = r$population_id, base_seed = r$base_seed, true_rule = r$true_rule_id, fit_rule = r$fit_rule_id, rate_id = r$rate_id, generator = r$generator,
                            condition_id = r$condition_id, design_id = r$design_id, status = x$status, no_map = isTRUE(x$no_map), row_id = r$row_id, stringsAsFactors = FALSE)
  }
  fits <- do.call(rbind, fits)
  for (id in unique(fits$dataset_id)) kn_l2d_s_c5(details[paste(id, fits$fit_rule[fits$dataset_id == id], sep = "|")] |> stats::setNames(fits$fit_rule[fits$dataset_id == id]), id)
  fits$truth_valid <- vapply(fits$dataset_id, function(id) { t <- truth[[id]]; !is.null(t) && isTRUE(t$truth_valid) }, NA)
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
        st <- if (is.null(rec)) "missing" else as.character(rec$status[[h]])
        th <- if (is.null(tg)) NULL else tg$horizons[[h]]
        ls <- if (!is.null(rec) && identical(st, "ok") && !is.null(th)) kn_l2d_s_ls(th, rec$q[[h]]) else NA_real_
        fcs[[length(fcs) + 1L]] <- data.frame(dataset_id = id, base_seed = r$base_seed, true_rule = r$true_rule_id, fit_rule = r$fit_rule_id, engine_rule = r$engine_rule_id, method = r$method,
                                              kind = r$forecast_kind, rate_id = r$rate_id, generator = r$generator, condition_id = r$condition_id, design_id = r$design_id, horizon = as.numeric(h),
                                              status = st, scored = !is.null(th) && isTRUE(th$scored_forecast), ls = ls, row_id = r$row_id, stringsAsFactors = FALSE)
      }
    }
  }
  fcs <- do.call(rbind, fcs)
  fcs$truth_valid <- fits$truth_valid[match(fcs$dataset_id, fits$dataset_id)]
  fcs$evaluable <- fcs$status == "ok" & fcs$scored & fcs$truth_valid & is.finite(fcs$ls)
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
  list(fits = fits, details = details, fcs = fcs, nochange = nochange, targets_ok = unlist(targets), outcomes = table(fcs$status))
}
kn_l2d_s_depth <- function(design_id) as.integer(sub("^T2-i[0-9]+-d([0-9]+)$", "\\1", design_id))
kn_l2d_s_interval <- function(design_id) as.integer(sub("^T2-i([0-9]+)-d[0-9]+$", "\\1", design_id))

# The level tables (note 7.2) over all ok fits: per fit, the RMS of fitted minus true step (all, symmetric part, antisymmetric part) and, for a fit under a rule other than the
# truth, the slope of the symmetric part of e on ln(w_fit / w_true) over the chromosomes. `pop_fn(row)` returns the population (landscape, beta_chr); `true_rate_fn(pop,
# labels, generator)` the true net rate by label (NA where none); `nodes_fn(dataset_id)` (optional) the truth object's node table for the cross-check of the true fitness
# (the largest difference between the scorer's f and the node's field fitness: the caller reports a value above 1e-12 to the main session).
kn_l2d_s_level_table <- function(col, pop_fn, true_rate_fn, weights = kn_l2d_s_weights()) {
  f <- col$fits[col$fits$status == "ok" & !col$fits$no_map & col$fits$truth_valid, , drop = FALSE]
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
  if (!length(rows)) return(data.frame()); do.call(rbind, rows)
}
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
kn_l2d_s_pair_table <- function(col, cell, ruleA, ruleB, weights, beta) {
  f <- col$fits; f <- f[f$true_rule == cell$true_rule & f$rate_id == cell$rate_id & f$generator == cell$generator & f$condition_id == cell$condition_id, ]
  ids <- unique(f$dataset_id); rows <- list()
  for (id in ids) {
    a <- f[f$dataset_id == id & f$fit_rule == ruleA, ]; b <- f[f$dataset_id == id & f$fit_rule == ruleB, ]
    if (nrow(a) != 1L || nrow(b) != 1L || a$status != "ok" || b$status != "ok" || !a$truth_valid) next
    dA <- col$details[[paste(id, ruleA, sep = "|")]]$readouts; dB <- col$details[[paste(id, ruleB, sep = "|")]]$readouts
    s <- kn_l2d_s_pair_stats(dA, dB, weights[[ruleA]], weights[[ruleB]], beta)
    rows[[length(rows) + 1L]] <- data.frame(dataset_id = id, base_seed = a$base_seed, design_id = a$design_id, depth = kn_l2d_s_depth(a$design_id), interval = kn_l2d_s_interval(a$design_id), as.data.frame(s), stringsAsFactors = FALSE)
  }
  if (!length(rows)) return(data.frame()); do.call(rbind, rows)
}
kn_l2d_s_by_base <- function(base_seed, value) { ok <- is.finite(value); v <- tapply(value[ok], base_seed[ok], mean); stats::setNames(as.numeric(v), names(v)) }
# Q1 and Q2 rows of one cell (a true rule, a rate, a simulator, a condition) and one pair of fit rules.
kn_l2d_s_rows_q12 <- function(col, cell, pair, weights, beta, stage, read = TRUE) {
  name <- kn_l2d_s_cell_name(cell); tab <- kn_l2d_s_pair_table(col, cell, pair$A, pair$B, weights, beta)
  fits_cell <- col$fits[col$fits$true_rule == cell$true_rule & col$fits$rate_id == cell$rate_id & col$fits$generator == cell$generator & col$fits$condition_id == cell$condition_id, ]
  fail <- kn_l2d_s_fail(fits_cell, pair$A, pair$B); no_row <- cell$generator %in% KL2DS$floor_exempt_generators || !read
  rows <- list(); pn <- sprintf("%s vs %s", pair$A, pair$B)
  add <- function(statistic, sb, margin, key_stat) {
    o <- kn_l2d_s_outcome(sb, margin, statistic, sprintf("L2d|M1|boot|%s|%s|%s", stage, name, key_stat), fail = fail, no_row = no_row)
    rows[[length(rows) + 1L]] <<- cbind(cell = name, pair = pn, statistic = statistic, o)
  }
  if (!nrow(tab)) tab <- data.frame(base_seed = integer(0), A1 = numeric(0), Aq = numeric(0), dos_net = numeric(0), depth = integer(0), interval = integer(0), dlog_scale_curvature = numeric(0), dlog_scale_residual = numeric(0))
  b <- function(col_name) kn_l2d_s_by_base(tab$base_seed, tab[[col_name]])
  add("Q1-move", b("A1"), KL2DS$m1, paste0("Q1-move|", pn))
  q1_row <- rows[[1L]]$row                                                      # the Q1-move row as written: Q2-share is read from THIS row, never from a re-run (audit finding 2)
  # Q1-depth: A1 at 640 cells minus A1 at 65 cells, paired within base seed and interval
  dd <- merge(tab[tab$depth == 3L, c("base_seed", "interval", "A1")], tab[tab$depth == 1L, c("base_seed", "interval", "A1")], by = c("base_seed", "interval"), suffixes = c("_640", "_65"))
  add("Q1-depth", kn_l2d_s_by_base(dd$base_seed, dd$A1_640 - dd$A1_65), KL2DS$m1, paste0("Q1-depth|", pn))
  add("Q2-curv", b("Aq"), KL2DS$m1, paste0("Q2-curv|", pn))
  add("Q2-dos", b("dos_net"), KL2DS$m1, paste0("Q2-dos|", pn))
  if (!no_row && q1_row %in% c("UP", "DOWN")) {
    ba <- b("Aq"); b1 <- b("A1"); nm <- intersect(names(ba), names(b1))
    s <- kn_l2d_s_share(ba[nm], b1[nm], sprintf("L2d|M1|boot|%s|%s|Q2-share|%s", stage, name, pn), fail = fail)
  } else {
    s <- data.frame(n_base = NA_integer_, median = NA_real_, lo = NA_real_, hi = NA_real_, word = NA_character_, row = if (no_row) "table only (no outcome row)" else "not defined (no movement to place)",
                    sentence = "Q2-share is read only where Q1-move is UP or DOWN in that cell.", stringsAsFactors = FALSE)
  }
  rows[[length(rows) + 1L]] <- cbind(cell = name, pair = pn, statistic = "Q2-share", s)
  if (nrow(tab)) tab <- cbind(cell = name, pair = pn, true_rule = cell$true_rule, rate_id = cell$rate_id, generator = cell$generator, condition_id = cell$condition_id, tab, stringsAsFactors = FALSE)
  list(rows = do.call(rbind, rows), table = tab, fail = fail)
}
# Q2-scale rows: ln(scale of the fit under a rule other than the truth) - ln(scale under the true rule); curvature and residual.
kn_l2d_s_rows_scale <- function(col, cell, weights, beta, stage) {
  name <- kn_l2d_s_cell_name(cell); tr <- cell$true_rule
  pairs <- if (tr == "wuni") list(c("wlen", "wuni"), c("wlin3", "wuni")) else list(c("wuni", tr), c(if (tr == "wlin3") "wlin3rev" else "wlenrev", tr))
  fits_cell <- col$fits[col$fits$true_rule == cell$true_rule & col$fits$rate_id == cell$rate_id & col$fits$generator == cell$generator & col$fits$condition_id == cell$condition_id, ]
  rows <- list(); no_row <- cell$generator %in% KL2DS$floor_exempt_generators
  for (p in pairs) {
    tab <- kn_l2d_s_pair_table(col, cell, p[1L], p[2L], weights, beta); fail <- kn_l2d_s_fail(fits_cell, p[1L], p[2L]); pn <- sprintf("%s vs %s", p[1L], p[2L])
    for (sc in c("curvature", "residual")) {
      v <- if (nrow(tab)) kn_l2d_s_by_base(tab$base_seed, tab[[paste0("dlog_scale_", sc)]]) else numeric(0)
      o <- kn_l2d_s_outcome(v, KL2DS$m2, "Q2-scale", sprintf("L2d|M1|boot|%s|%s|Q2-scale-%s|%s", stage, name, sc, pn), fail = fail, no_row = no_row)
      rows[[length(rows) + 1L]] <- cbind(cell = name, pair = pn, statistic = paste0("Q2-scale (", sc, ")"), o)
    }
  }
  do.call(rbind, rows)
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
    o <- kn_l2d_s_outcome(kn_l2d_s_by_base(p$base_seed, p$diff), KL2DS$m3, statistic, sprintf("L2d|M1|boot|%s|%s|%s|%s", stage, name, statistic, pn), fail = fail, no_row = no_row)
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
# Returns list(outcomes (all rows), pair_tables, c1, c2, c3, c4, c5).
kn_l2d_s_analyse <- function(col, stage, weights = kn_l2d_s_weights(), beta_of_rate = kt_beta) {
  cells <- kn_l2d_s_cells(col$fits); out <- list(); ptabs <- list()
  for (i in seq_len(nrow(cells))) {
    cell <- cells[i, , drop = FALSE]; beta <- beta_of_rate(cell$rate_id)
    pr <- KL2DS$pairs[KL2DS$pairs$true == cell$true_rule, , drop = FALSE]
    for (k in seq_len(nrow(pr))) {
      r <- kn_l2d_s_rows_q12(col, cell, pr[k, ], weights, beta, stage, read = pr$read[k])
      out[[length(out) + 1L]] <- r$rows; ptabs[[paste(kn_l2d_s_cell_name(cell), pr$A[k], pr$B[k])]] <- r$table
    }
    out[[length(out) + 1L]] <- kn_l2d_s_rows_scale(col, cell, weights, beta, stage)
    q <- kn_l2d_s_rows_q34(col, cell, stage); if (!is.null(q)) out[[length(out) + 1L]] <- q
  }
  outcomes <- do.call(rbind, out); rownames(outcomes) <- NULL
  pair_flat <- do.call(rbind, ptabs[vapply(ptabs, function(x) is.data.frame(x) && nrow(x) > 0L, NA)]); rownames(pair_flat) <- NULL
  list(outcomes = outcomes, pair_tables = ptabs, pair_flat = pair_flat, c1 = kn_l2d_s_c1(col, cells), c2 = kn_l2d_s_c2(col, cells), c3 = kn_l2d_s_c3(col, cells), c4 = kn_l2d_s_c4(col, cells), c5 = kn_l2d_s_c5_table(col))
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
kn_l2d_s_c5_table <- function(col) {
  rbind(data.frame(kind = "fit", outcome = names(table(col$fits$status)), n = as.integer(table(col$fits$status)), stringsAsFactors = FALSE),
        data.frame(kind = "forecast (run x horizon)", outcome = names(table(col$fcs$status)), n = as.integer(table(col$fcs$status)), stringsAsFactors = FALSE))
}

# ---- 8. The script ---------------------------------------------------------------------------------------------------------------------------------------------------
if (sys.nframe() == 0L) {
  a <- commandArgs(trailingOnly = TRUE)
  o <- list(); i <- 1L; while (i <= length(a)) { o[[sub("^--", "", a[i])]] <- a[i + 1L]; i <- i + 2L }
  if (is.null(o$fits) || is.null(o$stage) || !(o$stage %in% c("timing", "pilot", "core"))) stop("usage: kn_l2d_m1_score_Ver2.R --fits TABLE --stage timing|pilot|core [--label l2d_m1p_<date>|l2d_m1c_<date>] [--out DIR] [--results DIR] [--populations DIR] [--datasets DIR] [--truths DIR] [--sacct FILE]", call. = FALSE)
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
  res <- if (!is.null(o$results)) o$results else file.path(KN_OUT, "l2d", "results")
  io <- list(fit_file = function(r) kn_run2_out_file(res, list(kind = "fit", method = "karst", rate_id = r$rate_id, row_id = r$row_id)),
             fc_file = function(r) kn_run2_out_file(res, list(kind = "forecast", method = r$method, rate_id = r$rate_id, row_id = r$row_id)),
             target_file = function(r) file.path(dirname(kn_run2_out_file(res, list(kind = "forecast", method = "ref_true_landscape", rate_id = r$rate_id, row_id = r$row_id))), paste0(r$dataset_id, "__fc_targets.rds")),
             truth_file = function(r) file.path(if (!is.null(o$truths)) o$truths else file.path(KN_OUT, "l2d_m1_truths"), r$generator, paste0(r$dataset_id, "__truth.rds")),
             has = function(f) file.exists(f), read = function(f) { kn_run2_assert_guard(); readRDS(f) })
  col <- kn_l2d_s_collect(tabs, io)
  if (any(col$fits$status == "missing")) message(sprintf("kn_l2d_m1_score: WARNING: %d fit(s) have no completed record; each counts as ended in error in the `fail` row. Score only after the last memory tier.", sum(col$fits$status == "missing")))
  an <- kn_l2d_s_analyse(col, o$stage)
  pop_root <- if (!is.null(o$populations)) o$populations else file.path(KN_OUT, "l2d_m1_populations")
  an$level <- kn_l2d_s_level_table(col, function(r) io$read(file.path(pop_root, r$generator, paste0(r$population_id, ".rds"))), function(pop, labels, generator) {
    K <- kn_run2_stt_parse_karyotypes(labels); storage.mode(K) <- "integer"
    ff <- as.numeric(rv_landscape_parts(pop$landscape, K, rv_grf_style(generator))$fitness); ff[!kn_run2_viable(K, pop$landscape, generator)] <- NA_real_
    kn_l2d_s_true_net_rate(ff, K, as.numeric(pop$beta_chr), generator)
  })
  # the cross-check of the true fitness (note 7.2): the scorer's f at the truth object's nodes against the node field `fitness`; above 1e-12 it is told to the main session
  cross <- vapply(unique(col$fits$dataset_id[col$fits$truth_valid]), function(id) {
    r <- col$fits[col$fits$dataset_id == id, , drop = FALSE][1L, ]; tr <- io$read(io$truth_file(r)); pop <- io$read(file.path(pop_root, r$generator, paste0(r$population_id, ".rds")))
    K <- kn_run2_stt_parse_karyotypes(as.character(tr$nodes$karyotype)); storage.mode(K) <- "integer"
    ff <- as.numeric(rv_landscape_parts(pop$landscape, K, rv_grf_style(r$generator))$fitness); ff[!kn_run2_viable(K, pop$landscape, r$generator)] <- NA_real_
    kn_l2d_s_crosscheck(stats::setNames(ff, as.character(tr$nodes$karyotype)), tr$nodes) }, 0)
  an$c1 <- kn_l2d_s_c1_with_level(an$c1, an$level)
  an$crosscheck <- data.frame(dataset_id = names(cross), max_abs_difference = as.numeric(cross), stringsAsFactors = FALSE)
  if (any(cross > 1e-12, na.rm = TRUE)) message("kn_l2d_m1_score: CROSS-CHECK: the true fitness differs from the node field fitness by more than 1e-12 (largest ", format(max(cross, na.rm = TRUE)), "): tell the main session before the other units run")
  out <- if (!is.null(o$out)) o$out else file.path(KN_OUT, "l2d", paste0("score_", o$stage)); dir.create(out, recursive = TRUE, showWarnings = FALSE)
  utils::write.table(an$crosscheck, file.path(out, sprintf("crosscheck_true_fitness_%s.tsv", o$stage)), sep = "\t", quote = FALSE, row.names = FALSE)
  if (!is.null(o$sacct)) utils::write.table(utils::read.delim(o$sacct, stringsAsFactors = FALSE), file.path(out, sprintf("table_c5_cpu_hours_%s.tsv", o$stage)), sep = "\t", quote = FALSE, row.names = FALSE)   # CPU hours by kind of task (from hpc/l2d_m1_sacct.sh lines, made into a table by the caller)
  for (nm in c("outcomes", "c1", "c2", "c3", "c4", "c5", "level", "pair_flat")) utils::write.table(an[[nm]], file.path(out, sprintf("%s_%s.tsv", if (nm == "outcomes") "outcome_rows" else if (nm == "level") "level_by_fit" else if (nm == "pair_flat") "pair_tables_by_data_set" else paste0("table_", nm), o$stage)), sep = "\t", quote = FALSE, row.names = FALSE)
  utils::write.table(col$fits, file.path(out, sprintf("fit_status_%s.tsv", o$stage)), sep = "\t", quote = FALSE, row.names = FALSE)
  cat(sprintf("kn_l2d_m1_score: stage %s: %d fits, %d forecast units, %d outcome rows; written to %s\n", o$stage, nrow(col$fits), nrow(col$fcs), nrow(an$outcomes), out))
}
