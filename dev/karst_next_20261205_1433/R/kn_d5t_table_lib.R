# kn_d5t_table_lib.R -- the table part of D5-tab (step 2.6a of PLAN_Ver6 11.4): the N-d quantities of the calibration
# pass for the freeze (design/D5_L2.md 7.4, 8.3), the checks of D8 per form (8.1 item 5 read from the free check, 8.2 read
# from the modes analysis, 8.3 null, 8.4 crossed with Tao's reading A) with one verdict per form, the development criteria
# of DE8 (9.2) with the choice of 9.3, the identity of the records against the L2 gate, and the tables beside.
#
# Pure functions on objects already in memory: no read, no write (R/kn_d5t_tables.R and R/kn_d5t_check.R read, behind the
# split guard). D1's machinery is called, never re-implemented: km_pair (pairs, evaluable, reasons), km_cell (base-landscape
# means, median over base landscapes, 10,000 resamples), km_criterion_cell (dev-G-1: the level rule's item-1 cell), km_rules
# (10 base landscapes and 20 data sets for a criterion), km_fit_health (fit health); stage 2b's kd4b_ratio_cell (the median
# paired RMSE ratio of a cell). Needs, sourced by the caller: R/kn_measures.R, R/kn_run2_lib.R, R/kn_d4_score_lib.R,
# R/kn_d4_table_lib.R, R/kn_d4b_score_lib.R, R/kn_d4b_table_lib.R, R/kn_d5t_score_lib.R, R/kn_d5_analysis_lib.R.

KD5TT <- list(
  version = "D5-tab tables Ver1",
  main_rates = c("lit1", "lit2", "lit3", "lit4"),                       # no-loss rows (note 8.3, 9.2: lit1 to lit4, lit4 where evaluable)
  lit13 = c("lit1", "lit2", "lit3"),                                    # gain rows (note 8.4, 9.2)
  arms = c("default", "oracle"),
  # note 8.3 (N-d): the M-G controls together and flat alone; items against the default
  null_cells = list(`ctrl+flat` = c("ctrl", "flat"), flat = "flat"),
  nd_items = data.frame(item = c("edge_rmse_ratio_d1", "share_called_diff"), measure = c("edge_rmse_d1", "det_share_called_base"),
                        kind = c("ratio_max", "diff_max"), threshold = c(1.02, 0.01), stringsAsFactors = FALSE),
  # note 8.4 (crossed; reading A, Tao 2026-12-13 22:5x): g0 > 0; gB >= 0.5 g0; gD >= -0.03; median R-large (all) of form + O-L2 <= 1.15
  g0_min = 0, gB_frac = 0.5, gD_min = -0.03, overshoot_max = 1.15,
  # note 9.2 (DE8)
  dev_gain = 0.10, rmse_ratio = 1.02, spearman_drop = -0.01, coverage_drop = -0.02, sign_drop = -0.01,
  code1_more = 0.05, seconds_factor = 2,
  na_cells = list(`ctrl+flat` = c("ctrl", "flat"), fpure = "fpure", chr = "chr"),
  nb_cells = list(all = NULL, `ctrl+flat` = c("ctrl", "flat"), chr = "chr"),
  nb_interval = 11,
  keep_tol = 0.01,                                                      # note 9.3 item 3: within 0.01, L2-T is kept
  d8_rows = c(null = 8L, crossed = 4L, modes = 2L)                       # deciding rows a D8 verdict must hold (fix round 1, A8)
)

# Rows of one arm and rate set. "lit1-4" and "lit1-3" pool the main rates of the arm; a single rate level is itself; "r1" is
# the r1 rows (filed "both", one run for both arms; beside, never pooled).
kd5t_rows <- function(x, arm, set) {
  if (set == "r1") return(x[x$rate_level %in% "r1", , drop = FALSE])
  lv <- switch(set, `lit1-4` = KD5TT$main_rates, `lit1-3` = KD5TT$lit13, set)
  x[x$arm %in% arm & x$rate_level %in% lv, , drop = FALSE]
}

.kd5t_cols <- c("key", "n_datasets", "n_base", "median", "ci_low", "ci_high", "few", "n_pairs_planned", "n_not_evaluable",
                "n_error", "n_missing", "threshold", "status")

# One criterion cell (D1 7.1, 8; note 6 numbers): pairs of variant a against b on `measure` among `rows` (already one arm and
# rate set) in the condition groups `groups` (NULL: all), with the planned data sets counted (D3 F8). `kind`:
#   ratio_max  median over base landscapes of the mean paired ratio value_a / value_b <= threshold (kd4b_ratio_cell)
#   diff_max   median paired difference a - b <= threshold
#   diff_min   median paired difference a - b >= threshold
#   diff_gt    median paired difference a - b > threshold
#   gain       km_criterion_cell "item1": median >= 0.10 and interval above 0 (the level rule's item 1)
# "not evaluable" (fewer than 10 base landscapes or 20 data sets with a paired value; or no threshold) is not passed.
kd5t_cell <- function(rows, planned, a, b, measure, kind, threshold, key, groups = NULL, rules = km_rules) {
  if (!is.null(groups)) { rows <- rows[rows$group %in% groups, , drop = FALSE]; planned <- planned[planned$group %in% groups, , drop = FALSE] }
  pl <- planned[planned$variant %in% c(a, b), c("dataset_id", "base_id"), drop = FALSE]
  pl <- pl[!duplicated(pl$dataset_id), , drop = FALSE]
  pairs <- km_pair(rows, a, b, measure, if (kind == "ratio_max") "rmse_gain" else "difference", planned = pl)
  if (kind == "ratio_max") {
    cell <- kd4b_ratio_cell(pairs, key, threshold, rules)$cell
  } else if (kind == "gain") {
    cell <- km_criterion_cell(pairs, "item1", key, rules)
  } else {
    ev <- pairs[pairs$evaluable, , drop = FALSE]
    cell <- km_cell(ev$base_id, ev$paired, key, rules)
    cell$n_pairs_planned <- nrow(pairs)
    cell$n_not_evaluable <- sum(!pairs$evaluable)
    cell$n_error <- sum(pairs$reason %in% c("error_a", "error_b"))
    cell$n_missing <- sum(pairs$reason %in% c("missing_a", "missing_b", "missing_both"))
    cell$threshold <- threshold
    enough <- cell$n_base >= rules$min_base_criterion && cell$n_datasets >= rules$min_datasets_criterion
    m <- cell$median
    ok <- switch(kind, diff_max = isTRUE(m <= threshold), diff_min = isTRUE(m >= threshold), diff_gt = isTRUE(m > threshold),
                 stop("unknown kind ", kind, call. = FALSE))
    cell$status <- if (!enough || !is.finite(threshold)) "not evaluable" else if (ok) "pass" else "fail"
  }
  cell <- cell[, .kd5t_cols]
  cell$variant_a <- a; cell$variant_b <- b; cell$measure <- measure; cell$kind <- kind
  cell
}

# A cell of the values of one variant itself (not paired): note 8.4 reading A item 2, the median over base landscapes of
# R-large (all) of the (form + O-L2) fits (a base landscape's value is the mean over its evaluable data sets: status ok, truth
# valid, finite value) at most `threshold`. Evaluable as a criterion (10 base landscapes, 20 data sets).
kd5t_level_cell <- function(rows, planned, a, measure, threshold, key, groups = NULL, rules = km_rules) {
  if (!is.null(groups)) { rows <- rows[rows$group %in% groups, , drop = FALSE]; planned <- planned[planned$group %in% groups, , drop = FALSE] }
  x <- rows[rows$variant == a, , drop = FALSE]
  v <- suppressWarnings(as.numeric(x[[measure]]))
  ok <- x$status %in% "ok" & x$truth_valid %in% TRUE & is.finite(v)
  cell <- km_cell(x$base_id[ok], v[ok], key, rules)
  np <- sum(planned$variant == a)
  cell$n_pairs_planned <- np
  cell$n_not_evaluable <- np - sum(ok)
  cell$n_error <- sum(!(x$status %in% "ok"))
  cell$n_missing <- np - nrow(x)
  cell$threshold <- threshold
  enough <- cell$n_base >= rules$min_base_criterion && cell$n_datasets >= rules$min_datasets_criterion
  cell$status <- if (!enough) "not evaluable" else if (isTRUE(cell$median <= threshold)) "pass" else "fail"
  cell <- cell[, .kd5t_cols]
  cell$variant_a <- a; cell$variant_b <- NA_character_; cell$measure <- measure; cell$kind <- "level_max"
  cell
}

# The seed key of a cell (D1 8: a key without a path): d5|<stage>|<form>|<criterion>|<item>|<arm>|<rate set>|<cell>.
kd5t_key <- function(stage, form, criterion, item, arm, set, cell) paste("d5", stage, form, criterion, item, arm, set, cell, sep = "|")

.kd5t_row <- function(cell, stage, form, criterion, item, arm, set, cell_name, decides)
  data.frame(stage = stage, form = form, criterion = criterion, item = item, arm = arm, rate_set = set, cell = cell_name,
             decides = decides, cell, stringsAsFactors = FALSE)

# ---- N-d (note 8.3; DE8's dev-N-d) ---------------------------------------------------------------------------------

# The N-d cells of variant `form` against the default: cells ctrl+flat and flat; items 1 (median paired ratio of the edge RMSE
# at distance 1 <= 1.02) and 2 (median paired difference of the share of base edges called large <= 0.01); in each arm at
# lit1-4 (deciding), and beside: each rate level of each arm, and r1 (arm "both"). `criterion`: "N-d" (D8) or "dev-N-d" (DE8).
kd5t_nd_cells <- function(st, planned, form, stage, criterion = "N-d", beside_rates = TRUE) {
  out <- list()
  sets <- c(list(c("default", "lit1-4"), c("oracle", "lit1-4")),
            if (beside_rates) unlist(lapply(KD5TT$arms, function(a) lapply(KD5TT$main_rates, function(r) c(a, r))), recursive = FALSE),
            list(c("both", "r1")))
  for (as in sets) {
    arm <- as[1L]; set <- as[2L]
    rows <- kd5t_rows(st, arm, set); prow <- kd5t_rows(planned, arm, set)
    for (cn in names(KD5TT$null_cells)) for (i in seq_len(nrow(KD5TT$nd_items))) {
      it <- KD5TT$nd_items[i, ]
      key <- kd5t_key(stage, form, criterion, it$item, arm, set, cn)
      cell <- kd5t_cell(rows, prow, form, "default", it$measure, it$kind, it$threshold, key, KD5TT$null_cells[[cn]])
      out[[length(out) + 1L]] <- .kd5t_row(cell, stage, form, criterion, it$item, arm, set, cn, decides = set == "lit1-4" && arm %in% KD5TT$arms)
    }
  }
  r <- do.call(rbind, out); rownames(r) <- NULL
  r
}

# The --nd table of R/kn_d5_calibration.R freeze (columns nu, cell, arm, item, value; a row for every nu of the grid): from the
# N-d cells of each L2-T-nu<nu> (fix round 1, A4: note 7.4 asks for the N-d quantities "at every nu" only; the L2-S-cal cells
# move nothing, equal the default's by the free check of the freeze, and stay in nd_cells.tsv beside). Per cell (ctrl+flat,
# flat; at lit1-4, and r1 as "<cell> r1"), arm and item: the median, the interval and the numbers of base landscapes and data
# sets, numeric only (the status words stay in nd_cells.tsv), so that D6's reader formats them with its own digits.
kd5t_nd_for_freeze <- function(cells) {
  x <- cells[cells$rate_set %in% c("lit1-4", "r1") & grepl("^L2-T-nu", cells$form), , drop = FALSE]
  nu <- as.numeric(sub("^L2-T-nu", "", x$form))
  cell <- ifelse(x$rate_set == "r1", paste(x$cell, "r1"), x$cell)
  one <- function(suffix, value) data.frame(nu = nu, cell = cell, arm = x$arm, item = paste0(x$item, suffix), value = as.numeric(value), stringsAsFactors = FALSE)
  r <- rbind(one("", x$median), one(" ci_low", x$ci_low), one(" ci_high", x$ci_high), one(" n_base", x$n_base), one(" n_datasets", x$n_datasets))
  r <- r[order(r$nu, r$cell, r$arm, r$item, method = "radix"), , drop = FALSE]
  rownames(r) <- NULL
  r
}

# ---- crossed (note 8.4, reading A) -----------------------------------------------------------------------------------

# The crossed cells of a form: chr; g0 = form against the default, gB = form+B7b against B7b alone, gD = form+O-L2 against
# O-L2 alone (R-large (all), paired difference), and the level of R-large (all) of form+O-L2 itself. In the oracle arm at
# lit1-3 (deciding), the default arm at lit1-3 and r1 beside. g0 passes when its median > 0 and it is evaluable; gB when
# median >= 0.5 x g0's median of the same arm and set; gD when median >= -0.03; the level when median <= 1.15.
kd5t_crossed_cells <- function(st, planned, form, stage = "d8") {
  out <- list()
  for (as in list(c("oracle", "lit1-3"), c("default", "lit1-3"), c("both", "r1"))) {
    arm <- as[1L]; set <- as[2L]
    rows <- kd5t_rows(st, arm, set); prow <- kd5t_rows(planned, arm, set)
    dec <- arm == "oracle"
    k <- function(item) kd5t_key(stage, form, "crossed", item, arm, set, "chr")
    g0 <- kd5t_cell(rows, prow, form, "default", "r_large_all", "diff_gt", KD5TT$g0_min, k("g0"), "chr")
    thr_b <- if (is.finite(g0$median)) KD5TT$gB_frac * g0$median else NA_real_
    gB <- kd5t_cell(rows, prow, paste0(form, "+B7b"), "B7b", "r_large_all", "diff_min", thr_b, k("gB"), "chr")
    gD <- kd5t_cell(rows, prow, paste0(form, "+O-L2"), "O-L2", "r_large_all", "diff_min", KD5TT$gD_min, k("gD"), "chr")
    lv <- kd5t_level_cell(rows, prow, paste0(form, "+O-L2"), "r_large_all", KD5TT$overshoot_max, k("overshoot"), "chr")
    for (it in list(list("g0", g0), list("gB", gB), list("gD", gD), list("overshoot", lv)))
      out[[length(out) + 1L]] <- .kd5t_row(it[[2L]], stage, form, "crossed", it[[1L]], arm, set, "chr", decides = dec)
  }
  r <- do.call(rbind, out); rownames(r) <- NULL
  r
}

# ---- modes (note 8.2), read from R/kn_d5_modes_analyse.R ---------------------------------------------------------------

# The modes rows of a form: the verdict of the modes analysis per arm (d5_modes_verdict.tsv; form "S" or "T"), with, as
# columns (log/D7.md F12), the number of fits that lack an L2 start: no "wide" start at all, or an error of the L2 starts
# (fix round 1, A14 e: note 8.2 allows fewer than 4 "wide_j", so a count below 5 is not a lack) for the form and for the
# default in that arm (d5_modes_fits.tsv; r1's "both" records serve both arms). Stops when the
# analysis was partial or the form's modes variant is not the frozen one.
kd5t_modes_rows <- function(verdict, fits, form) {
  if (any(verdict$partial %in% c(TRUE, "TRUE"))) stop("the modes analysis is partial (records missing): no D8 verdict on it", call. = FALSE)
  fk <- if (startsWith(form, "L2-T")) "T" else "S"
  mm <- paste0(KD5$modes_prefix, form)
  if (!any(fits$variant == mm)) stop(sprintf("the modes analysis holds no record of %s (the frozen form)", mm), call. = FALSE)
  other <- setdiff(unique(fits$variant[fits$form == fk]), mm)
  if (length(other)) stop(sprintf("the modes analysis holds %s beside %s: not the frozen form alone", paste(other, collapse = ", "), mm), call. = FALSE)
  short <- function(v, arm) {
    f <- fits[fits$variant == v & fits$arm_key %in% c(arm, "both") & !(fits$failed %in% c(TRUE, "TRUE")), , drop = FALSE]
    sum(suppressWarnings(as.numeric(f$l2_starts)) < 1 | !is.na(f$l2_error) & nzchar(f$l2_error) & f$l2_error != "NA", na.rm = TRUE)
  }
  do.call(rbind, lapply(KD5TT$arms, function(arm) {
    v <- verdict[verdict$arm == arm & verdict$form == fk, , drop = FALSE]
    if (nrow(v) != 1L) stop(sprintf("the modes verdict has %d rows for arm %s, form %s", nrow(v), arm, fk), call. = FALSE)
    data.frame(form = form, arm = arm, data_sets = as.numeric(v$data_sets), failed_either = as.numeric(v$failed_either),
               compared = as.numeric(v$compared), peaks_difference = as.numeric(v$peaks_difference),
               flat_difference = as.numeric(v$flat_difference), verdict = v$verdict,
               n_short_l2_starts_form = short(mm, arm), n_short_l2_starts_default = short(paste0(KD5$modes_prefix, "default"), arm),
               stringsAsFactors = FALSE)
  }))
}

# ---- identity of the records (note 8.1; RECORD_SPEC 11, 14) ------------------------------------------------------------

# Stops unless: the default fits carry the reference library hash H of the L2 gate (reference_library_hash_e2); stage 2's
# references (B7b, O-L2) ran under a stage-2 gate of verdict PASS with reference H, and their library is the oracle build B
# the L2 gate names; every L2 record ran under the L2 gate as it is now (verdict PASS, gate sha256 = `gate_sha`), names the L2
# build L of the gate (extra$build_sha256, its library hash, its gate's l2_build_sha256) and reference H; its calibration
# sha256 is NA in the calibration pass and in the CAL-T records (note 8.3: D8's null records of L2-T) and the frozen file's
# everywhere else. `gate`: kd4b_parse_gate() of log/gate_d5_identity.txt. Returns counts for checks.txt.
kd5t_check_identity <- function(st, gate, gate_sha, cal_sha, stage) {
  H <- .kd4b_one(gate, "reference_library_hash_e2"); B <- .kd4b_one(gate, "oracle_build_sha256"); L <- .kd4b_one(gate, "l2_build_sha256")
  if (!identical(gate$verdict, "PASS") || anyNA(c(H, B, L))) stop("identity: the L2 gate does not read PASS with one reference, oracle and L2 build", call. = FALSE)
  stopf <- function(b, what) if (any(b)) stop(sprintf("identity: %d record(s) %s (first: %s)", sum(b), what, st$fit_id[b][1L]), call. = FALSE)
  def <- st$variant == "default"; ref <- st$variant %in% KD5S$refs; l2 <- kd5t_is_l2(st$variant)
  stopf(!(def | ref | l2), "of a variant that is neither default, B7b, O-L2 nor an L2 variant")
  stopf(def & !(st$fit_library_hash %in% H), "of the default fits whose library hash is not the L2 gate's reference_library_hash_e2")
  stopf(ref & !(st$gate_verdict %in% "PASS"), "of the references without a stage-2 gate of verdict PASS")
  stopf(ref & !(st$gate_reference_library_hash_e2 %in% H), "of the references whose gate names another reference library")
  stopf(ref & !(st$fit_library_hash %in% B), "of the references whose library is not the oracle build the L2 gate names")
  stopf(ref & !(st$gate_oracle_build_sha256 %in% B), "of the references that ran under a gate of another oracle build")
  stopf(l2 & !(st$gate_verdict %in% "PASS"), "of the L2 variants without the L2 gate's PASS")
  stopf(l2 & !(st$gate_sha256 %in% gate_sha), "of the L2 variants that ran under another L2 gate file than log/gate_d5_identity.txt now")
  stopf(l2 & !(st$gate_l2_build_sha256 %in% L), "of the L2 variants whose gate names another L2 build")
  stopf(l2 & !(st$fit_build_sha256 %in% L), "of the L2 variants whose extra$build_sha256 is not the gate's L2 build")
  stopf(l2 & !(st$fit_library_hash %in% L), "of the L2 variants whose library hash is not the gate's L2 build")
  stopf(l2 & !(st$gate_reference_library_hash_e2 %in% H), "of the L2 variants whose gate names another reference library")
  na_ok <- if (stage == "cal") l2 else l2 & st$fit_purpose %in% "CAL-T"
  stopf(na_ok & !is.na(st$fit_calibration_sha256), "of the calibration pass (or CAL-T) that name a calibration sha256 (NA expected)")
  if (stage != "cal") stopf(l2 & !na_ok & !(st$fit_calibration_sha256 %in% cal_sha), "of the L2 variants whose calibration sha256 is not the frozen file's")
  list(H = H, B = B, L = L, n_default = sum(def), n_ref = sum(ref), n_l2 = sum(l2), n_cal_na = sum(na_ok))
}

# ---- beside (note 9.2, 11) -----------------------------------------------------------------------------------------

# Moves (L2-S: n_moved > 0) and releases (L2-T: n_released > 0) among the "ok" records of the L2 variants, by variant x arm x
# one column (group, rate level, interval); in chr also the moved or released chromosomes that are true event chromosomes.
kd5t_events <- function(st) {
  x <- st[kd5t_is_l2(st$variant) & st$status %in% "ok", , drop = FALSE]
  if (!nrow(x)) return(data.frame())
  ev <- ifelse(x$l2_form %in% "S", x$l2_n_moved > 0, x$l2_n_released > 0)
  n_chr <- ifelse(x$l2_form %in% "S", x$l2_n_moved, x$l2_n_released)
  n_true <- ifelse(x$l2_form %in% "S", x$l2_n_moved_true, x$l2_n_released_true)
  out <- list()
  for (by in c("group", "rate_level", "interval_days")) {
    k <- paste(x$variant, x$arm, x[[by]], sep = "\r")
    for (kk in sort(unique(k))) {
      i <- k == kk; p <- strsplit(kk, "\r", fixed = TRUE)[[1L]]
      out[[length(out) + 1L]] <- data.frame(variant = p[1L], arm = p[2L], by = by, level = p[3L], n = sum(i), n_event = sum(ev[i] %in% TRUE),
                                            share = mean(ev[i] %in% TRUE), n_chromosomes = sum(n_chr[i], na.rm = TRUE),
                                            n_true_driver = sum(n_true[i], na.rm = TRUE), stringsAsFactors = FALSE)
    }
  }
  r <- do.call(rbind, out); rownames(r) <- NULL
  r
}

# The statistics table of note 11 (F-06): per L2 variant x arm x rate level, the records, their status, the medians of T1 and
# r_max, the records with a move or a release, the test fits and refits that failed, and the true-driver counts.
kd5t_l2_stats <- function(st) {
  x <- st[kd5t_is_l2(st$variant), , drop = FALSE]
  if (!nrow(x)) return(data.frame())
  k <- paste(x$variant, x$arm, x$rate_level, sep = "\r")
  md <- function(v) { v <- v[is.finite(v)]; if (length(v)) stats::median(v) else NA_real_ }
  r <- do.call(rbind, lapply(sort(unique(k)), function(kk) {
    i <- k == kk; y <- x[i, , drop = FALSE]; p <- strsplit(kk, "\r", fixed = TRUE)[[1L]]; ok <- y$status %in% "ok"
    data.frame(variant = p[1L], arm = p[2L], rate_level = p[3L], n = nrow(y), n_ok = sum(ok), n_error = sum(y$status %in% "error"),
               n_moved_any = sum(y$l2_n_moved[ok] > 0, na.rm = TRUE), median_T1 = md(y$l2_T1[ok]), max_T1 = suppressWarnings(max(y$l2_T1[ok], na.rm = TRUE)),
               n_released_any = sum(y$l2_n_released[ok] > 0, na.rm = TRUE), median_r_max = md(y$l2_r_max[ok]),
               n_test_error = sum(y$l2_n_test_error[ok], na.rm = TRUE), n_refit_error = sum(y$l2_n_refit_error[ok], na.rm = TRUE),
               n_moved_true = sum(y$l2_n_moved_true[ok], na.rm = TRUE), n_released_true = sum(y$l2_n_released_true[ok], na.rm = TRUE),
               stringsAsFactors = FALSE)
  }))
  r$max_T1[!is.finite(r$max_T1)] <- NA_real_
  rownames(r) <- NULL
  r
}

# ---- the D8 verdict of a form (note 8, 9.3 item 1) -------------------------------------------------------------------

# One verdict table per form: identity (8.1 items 1-4: the gate; item 5: the free check), the T1 reproduction (8.3, L2-S),
# modes (8.2, both arms), null (8.3, both arms: every deciding cell), crossed (8.4, oracle arm: g0, gB, gD, overshoot), and
# the line "D8" (all pass). `free`: list(verdict, counts) of the free check; `modes`: kd5t_modes_rows(); `cells`: the form's
# N-d and crossed cells.
kd5t_d8_verdict <- function(form, cells, modes, free) {
  row <- function(check, item, arm, value, threshold, status, decides, note = "")
    data.frame(form = form, check = check, item = item, arm = arm, value = as.character(value), threshold = as.character(threshold),
               status = status, decides = decides, note = note, stringsAsFactors = FALSE)
  out <- list(row("identity", "8.1 items 1-4 (log/gate_d5_identity.txt; every record under it)", "both", "PASS", "PASS", "pass", TRUE),
              row("identity", "8.1 item 5 (free check)", "both", free$verdict, "PASS", if (identical(free$verdict, "PASS")) "pass" else "fail", TRUE, free$note))
  if (form == "L2-S") out[[length(out) + 1L]] <- row("identity", "8.3 T1 of L2-S (D8-null) = T1 of L2-S-cal", "both", free$t1, "PASS",
                                                     if (identical(free$t1, "PASS")) "pass" else "fail", TRUE, free$t1_note)
  for (i in seq_len(nrow(modes))) {
    m <- modes[i, ]
    out[[length(out) + 1L]] <- row("modes", "8.2 peaks <= 0.03 and flat <= 0.05", m$arm, sprintf("peaks %s, flat %s", format(m$peaks_difference, digits = 4), format(m$flat_difference, digits = 4)),
                                   "0.03; 0.05", if (identical(m$verdict, "pass")) "pass" else "fail", TRUE,
                                   sprintf("modes verdict %s; short L2 starts: form %d, default %d (F12)", m$verdict, m$n_short_l2_starts_form, m$n_short_l2_starts_default))
  }
  nd <- cells[cells$criterion == "N-d" & cells$decides, , drop = FALSE]
  for (i in seq_len(nrow(nd))) out[[length(out) + 1L]] <- row("null", paste("8.3", nd$item[i], nd$cell[i], nd$rate_set[i]), nd$arm[i],
                                                               format(nd$median[i], digits = 6), nd$threshold[i], nd$status[i], TRUE)
  cr <- cells[cells$criterion == "crossed", , drop = FALSE]
  for (i in seq_len(nrow(cr))) out[[length(out) + 1L]] <- row("crossed", paste("8.4", cr$item[i], cr$rate_set[i]), cr$arm[i], format(cr$median[i], digits = 6),
                                                               format(cr$threshold[i], digits = 6), cr$status[i], cr$decides[i],
                                                               if (cr$decides[i]) "" else "beside")
  n_null <- sum(nd$decides); n_cr <- sum(cr$decides)
  if (n_null != KD5TT$d8_rows[["null"]] || n_cr != KD5TT$d8_rows[["crossed"]] || nrow(modes) != KD5TT$d8_rows[["modes"]])
    stop(sprintf("the D8 verdict of %s holds %d deciding null rows, %d deciding crossed rows and %d modes rows (8, 4 and 2 needed; A8)", form, n_null, n_cr, nrow(modes)), call. = FALSE)
  out[[length(out) + 1L]] <- row("memory", "8.5 starting tiers", "both", "", "", "not judged here", FALSE, "a run rule (hpc/d5_floor.sh), not a table item")
  v <- do.call(rbind, out)
  pass <- all(v$status[v$decides] == "pass")
  rbind(v, row("D8", "all deciding items pass (note 9.3 item 1)", "both", if (pass) "PASS" else "FAIL", "", if (pass) "pass" else "fail", TRUE))
}

# ---- DE8 (note 9.2) ------------------------------------------------------------------------------------------------

# The DE8 cells of a form: dev-G-1 (chr, oracle arm lit1-3: the level rule's item-1 cell; default arm and r1 beside), dev-N-a
# (ctrl+flat, fpure, chr; each arm at lit1-4: RMSE ratio <= 1.02 at distances 0-2, Spearman at 0 not lower by more than 0.01,
# coverage at 0-2 not lower by more than 0.02; fmix and r1 beside), dev-N-b (the 11-day designs: all groups, ctrl+flat, chr;
# RMSE ratio at 0-2, edge sign accuracy at 1 not lower by more than 0.01; r1 beside), dev-N-d (as 8.3).
kd5t_de8_cells <- function(st, planned, form) {
  out <- list()
  add <- function(cell, criterion, item, arm, set, cn, decides) out[[length(out) + 1L]] <<- .kd5t_row(cell, "de8", form, criterion, item, arm, set, cn, decides)
  for (as in list(c("oracle", "lit1-3"), c("default", "lit1-3"), c("both", "r1"))) {
    rows <- kd5t_rows(st, as[1L], as[2L]); prow <- kd5t_rows(planned, as[1L], as[2L])
    add(kd5t_cell(rows, prow, form, "default", "r_large_all", "gain", KD5TT$dev_gain, kd5t_key("de8", form, "dev-G-1", "r_large_all", as[1L], as[2L], "chr"), "chr"),
        "dev-G-1", "r_large_all", as[1L], as[2L], "chr", as[1L] == "oracle")
  }
  na_items <- data.frame(item = c(paste0("rmse_ratio_d", 0:2), "spearman_d0", paste0("coverage_d", 0:2)),
                         measure = c(paste0("rmse_d", 0:2), "spearman_d0", paste0("coverage95_d", 0:2)),
                         kind = c(rep("ratio_max", 3L), rep("diff_min", 4L)),
                         threshold = c(rep(KD5TT$rmse_ratio, 3L), KD5TT$spearman_drop, rep(KD5TT$coverage_drop, 3L)), stringsAsFactors = FALSE)
  nb_items <- data.frame(item = c(paste0("rmse_ratio_d", 0:2), "edge_sign_accuracy_d1"), measure = c(paste0("rmse_d", 0:2), "edge_sign_accuracy_d1"),
                         kind = c(rep("ratio_max", 3L), "diff_min"), threshold = c(rep(KD5TT$rmse_ratio, 3L), KD5TT$sign_drop), stringsAsFactors = FALSE)
  for (as in list(c("default", "lit1-4"), c("oracle", "lit1-4"), c("both", "r1"))) {
    arm <- as[1L]; set <- as[2L]; dec <- set == "lit1-4"
    rows <- kd5t_rows(st, arm, set); prow <- kd5t_rows(planned, arm, set)
    cells_a <- c(KD5TT$na_cells, list(fmix = "fmix"))
    for (cn in names(cells_a)) for (i in seq_len(nrow(na_items))) {
      it <- na_items[i, ]
      add(kd5t_cell(rows, prow, form, "default", it$measure, it$kind, it$threshold, kd5t_key("de8", form, "dev-N-a", it$item, arm, set, cn), cells_a[[cn]]),
          if (cn == "fmix") "dev-N-f beside" else "dev-N-a", it$item, arm, set, cn, dec && cn != "fmix")
    }
    r11 <- rows[rows$interval_days %in% KD5TT$nb_interval, , drop = FALSE]; p11 <- prow[prow$interval_days %in% KD5TT$nb_interval, , drop = FALSE]
    for (cn in names(KD5TT$nb_cells)) for (i in seq_len(nrow(nb_items))) {
      it <- nb_items[i, ]
      add(kd5t_cell(r11, p11, form, "default", it$measure, it$kind, it$threshold, kd5t_key("de8", form, "dev-N-b", it$item, arm, set, cn), KD5TT$nb_cells[[cn]]),
          "dev-N-b", it$item, arm, set, paste0(cn, " 11d"), dec)
    }
  }
  r <- do.call(rbind, out); rownames(r) <- NULL
  rbind(r, kd5t_nd_cells(st, planned, form, "de8", criterion = "dev-N-d", beside_rates = FALSE))
}

# dev-N-c (note 9.2; D1 7.2): per rate level x arm, the form's fit health against the default's (km_fit_health through
# kd4_health): recorded errors and missing records not more than the default's; the share of convergence code 1 at most 0.05
# above the default's; the median seconds at most twice the default's. lit1-lit4 decide; r1 ("both") beside. A rate level x
# arm with no planned fit of either variant has no row; one with the default and not the form is "not evaluable".
kd5t_dev_nc <- function(health, form) {
  out <- list()
  for (rate in c(KD5TT$main_rates, "r1")) for (arm in if (rate == "r1") "both" else KD5TT$arms) {
    f <- health[health$rate_level == rate & health$arm == arm & health$variant == form, , drop = FALSE]
    d <- health[health$rate_level == rate & health$arm == arm & health$variant == "default", , drop = FALSE]
    dec <- rate != "r1"
    if (!nrow(f) && !nrow(d)) next                                                 # no planned fit of either at this rate and arm
    if (nrow(f) != 1L || nrow(d) != 1L) {
      out[[length(out) + 1L]] <- data.frame(form = form, criterion = "dev-N-c", item = "health", rate_level = rate, arm = arm, value_form = NA_real_,
                                            value_default = NA_real_, threshold = NA_character_, status = "not evaluable", decides = dec, stringsAsFactors = FALSE)
      next
    }
    nn <- function(x) sum(c(x$n_error, x$n_missing), na.rm = TRUE)
    items <- list(c("errors_and_missing", nn(f), nn(d), "form <= default", nn(f) <= nn(d)),
                  c("share_code1", f$share_code1, d$share_code1, "form - default <= 0.05",
                    isTRUE(f$share_code1 - d$share_code1 <= KD5TT$code1_more + 1e-12) || (is.na(f$share_code1) && is.na(d$share_code1))),
                  c("median_seconds", f$median_seconds, d$median_seconds, "form <= 2 x default", isTRUE(f$median_seconds <= KD5TT$seconds_factor * d$median_seconds)))
    for (it in items) out[[length(out) + 1L]] <- data.frame(form = form, criterion = "dev-N-c", item = it[[1L]], rate_level = rate, arm = arm,
                                                           value_form = as.numeric(it[[2L]]), value_default = as.numeric(it[[3L]]), threshold = it[[4L]],
                                                           status = if (identical(it[[5L]], "TRUE")) "pass" else "fail", decides = dec, stringsAsFactors = FALSE)
  }
  do.call(rbind, out)
}

# The DE8 verdict of a form (note 9.3 item 2): eligible when every deciding item of dev-N-a to dev-N-e passes in both arms and
# dev-G-1 passes. Returns one row per criterion and the line "eligible".
kd5t_de8_verdict <- function(form, cells, nc, modes) {
  row <- function(criterion, n_items, n_pass, status, value = NA_real_)
    data.frame(form = form, criterion = criterion, n_deciding = n_items, n_pass = n_pass, status = status, value = value, stringsAsFactors = FALSE)
  out <- list()
  g1 <- cells[cells$criterion == "dev-G-1" & cells$decides, , drop = FALSE]
  out[[1L]] <- row("dev-G-1", nrow(g1), sum(g1$status == "pass"), if (nrow(g1) == 1L && g1$status == "pass") "pass" else "fail", if (nrow(g1)) g1$median else NA_real_)
  for (cr in c("dev-N-a", "dev-N-b", "dev-N-d")) {
    x <- cells[cells$criterion == cr & cells$decides, , drop = FALSE]
    out[[length(out) + 1L]] <- row(cr, nrow(x), sum(x$status == "pass"), if (nrow(x) && all(x$status == "pass")) "pass" else "fail")
  }
  x <- nc[nc$decides, , drop = FALSE]
  out[[length(out) + 1L]] <- row("dev-N-c", nrow(x), sum(x$status == "pass"), if (nrow(x) && all(x$status == "pass")) "pass" else "fail")
  out[[length(out) + 1L]] <- row("dev-N-e", nrow(modes), sum(modes$verdict == "pass"), if (nrow(modes) == 2L && all(modes$verdict == "pass")) "pass" else "fail")
  v <- do.call(rbind, out)
  rbind(v, row("eligible", nrow(v), sum(v$status == "pass"), if (all(v$status == "pass")) "pass" else "fail", v$value[v$criterion == "dev-G-1"]))
}

# Note 9.3 items 2 to 4: of the eligible forms the one with the larger dev-G-1 median; within 0.01, L2-T. `verdicts`: rbind of
# kd5t_de8_verdict() of each form. Returns list(kept, reason).
kd5t_keep <- function(verdicts) {
  e <- verdicts[verdicts$criterion == "eligible" & verdicts$status == "pass", , drop = FALSE]
  if (!nrow(e)) return(list(kept = NA_character_, reason = "no eligible form: no L2 form is sent on (note 9.3 item 4); G-C reports, Tao decides"))
  if (nrow(e) == 1L) return(list(kept = e$form, reason = "the only eligible form"))
  t <- e[startsWith(e$form, "L2-T"), , drop = FALSE]; s <- e[e$form == "L2-S", , drop = FALSE]
  if (nrow(t) != 1L || nrow(s) != 1L) stop("two eligible forms must be one L2-T and L2-S", call. = FALSE)
  if (abs(t$value - s$value) <= KD5TT$keep_tol) return(list(kept = t$form, reason = sprintf("dev-G-1 medians within %s: L2-T (note 9.3 item 3)", KD5TT$keep_tol)))
  if (t$value > s$value) list(kept = t$form, reason = "larger dev-G-1 median") else list(kept = s$form, reason = "larger dev-G-1 median")
}
