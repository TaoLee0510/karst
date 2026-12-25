# L2D_C.13_fix (begin; the header of Ver3)
# kn_l2d_cpl_score_Ver3.R -- Ver3 of R/kn_l2d_cpl_score_Ver2.R (Ver2 is unchanged, sha256 d48c1db5c0902f78e016b63f820b27aa27a5939e01ffe6f503d8d412358aeec7), the fix of step L2D_C.13_fix (briefs/L2D_C.13_fix.md).
# What is wrong in Ver2: the unit step and the summary of the cross-check (--kind xw) take every kept data set of stage 1 in the groups xw-0p2, xw-0p4, bg-G and xw-1p6. The cross-check's frame is the rates lit1 to lit3 only
# (design/D2d_COUPLING_r2.md 9: "rates lit1 to lit3, oracle arm"; r1 "not in the recommendation"), and its task table plans nothing else. The kept data sets of the group bg-G (the 0.8 control) also hold the r1 data sets
# (stage 1 plans r1 with the one record of the arm `both`); the unit step asked for an oracle and a default record of them, found none, and stopped ("a stored default record is missing or not ok"); the summary would have stopped
# on "kept data set(s) of stage 1 have no fit row".
# Change: for --kind xw, in both modes units and summary, the data sets are the kept ones of stage 1's step WITH A RATE in lit1 to lit3 (and not on the table maker's left-out list); the kept ones left out by the rate rule are counted and
# printed per rate. A two-way check against the cross-check's task table (default <l2d-root>/tables/tasks_l2d_cpl_xw.tsv, or --tasks FILE; read through the guard, development rows): a taken data set that the table does not plan is a stop with its
# name; a planned data set that stage 1 kept and the step does not take is a stop; planned data sets that stage 1 did not keep are counted with stage 1's reason. Kind cpl is as in Ver2 (no line of its path changes).
# Every changed line is marked `L2D_C.13_fix`; the marks of Ver2 and Ver1 stay.
# L2D_C.13_fix (end)
# L2D_C.6bfix (begin; the header of Ver2)
# kn_l2d_cpl_score_Ver2.R -- Ver2 of R/kn_l2d_cpl_score.R (Ver1 is unchanged, sha256 9a7e33ab80829844a8e5fba54d2a2c21c75826a03aa6c6702d2e7ee233ad44ce), the fix round L2D_C.6bfix of audit L2D_C.6b (log/L2D_C.6b.md).
# Changes: finding 1 (reading 5's sentences: R is taken from the main cell only, oracle arm and rate set lit1-3, event-free levels; "do not hold" only where BOTH settings show no trend); finding 2 (the mode check stops, as stage 6's
# does, on a mode or standard fit that is ok with structure_ok not TRUE and on a refused m4 start that has a record: exit 1, the cases listed); finding 5 (the cross-check's units job checks the seed and the build of a stage-C U2 record too);
# finding 6 (the mode check counts the data sets in which the best start ends on another branch than the standard start); finding 7 (saddle_stay is rule M's numbers: T-hat above T2a and |pi-hat - 1/2| at most 0.05, as stage 6's modes mode);
# finding 9 (the summary prints a STOP line and exits 1 on a MISS of the gate of 11.8, and on a gate that could not be made); finding 4 (the cross-check reads --left-out, the list of the table maker: those data sets are skipped, listed and counted).
# Every changed line is marked `L2D_C.6bfix`; the marks of Ver1 stay.
# L2D_C.6bfix (end)
# L2D-CPL change (begin; the header of the copy)
# kn_l2d_cpl_score.R -- the measures, the reading rule and the tables of the fits of stage C of line L2d, and the curve (step C.5, code C; L2D_C.5; design/D2d_COUPLING_r2.md 9, 11.6 to 11.8, 13, 14, 15.6, 15.7).
# A MARKED COPY of R/kn_l2d_s6_score_Ver2.R (stage 6's scorer, sha256 f1a666757bb434d8afca5f149507e17eb912f0840e070365dfd933c4551260c6, the version in force of code_set_s6_v5.txt). Every change is marked `L2D-CPL change` (one line, or a block between
# `L2D-CPL change (begin)` and `L2D-CPL change (end)`); every other line is stage 6's, unchanged (the markers of stage 6 that stand in those lines are stage 6's own). Specification: design/D2d_COUPLING_r2.md (sha256
# 916a25e4fdc5d314021cfbafb3c8ee597ef00eae6e3fdd2024aa6962d32f7f6d) and PLAN_L2d_AMENDMENT_3_r3.md (sha256 fc19a493724ab69c3fc07dc2a222681824271f3236ca2a4216ac1ecc93fa9416) 8.5, 8.6, 13; Tao at S-C0 (2026-12-20): every recommendation, "spans" 0.7, "rises" needs 5 bases.
# What is different: the stratum sets are the levels of the curve (str, m0p50, m0p25, p0p00, p0p25; with the event: <level>_chr; the hinge twin: hng) or, for the cross-check, the wavelengths (w0p2, w0p4, w0p8, w1p6); the level is part of every cell
# key (d1|table|l2d_cpl|cell|<set>|...); U0 is the variant L2d-U0 (the cross-check's: the stored default record); U2 is fitted in the same array (the cross-check reads stage 4's U2 record where it exists); the units job needs no list of stage 3; the
# summary adds the curve (the five readings of 14.2, section 5c), stage 1's M3 on stage 1's unit list after the fits with the gate of 11.8, the predictions of record of 13.2 to 13.4, and a mode `modes` reads the mode check of U4 by rule M (15.7).
#
#   Rscript R/kn_l2d_cpl_score_Ver3.R units   --s1-dir DIR --run2-root DIR --l2d-root DIR --datasets T [--s4-root DIR] [--left-out FILE] [--tasks FILE] [--kind cpl|xw] --part K --of N [--out DIR]   # L2D_C.6bfix   # L2D_C.13_fix
#   Rscript R/kn_l2d_cpl_score_Ver3.R summary --l2d-root DIR [--s1-dir DIR] [--axis FILE] [--prefit-dir DIR] [--left-out FILE] [--tasks FILE] [--kind cpl|xw] [--out DIR] [--failed-dir DIR] [--of N]   # L2D_C.6bfix   # L2D_C.13_fix
#   Rscript R/kn_l2d_cpl_score_Ver3.R modes   --l2d-root DIR --datasets T [--out DIR]   # L2D_C.6bfix   # L2D_C.13_fix
#     units    One part (data set i of the sorted list of the kept data sets of stage 1 goes to part ((i - 1) mod N) + 1) of the per-unit work: for each data set, arm and form (U0 = the L2d-U0 record, or the stored default record for the cross-check; U2, U3,
#              U4a, U4b = the records of the label) the units of stage 1 with the fitted steps of that form, the common set of the five forms, the pair set of each form with U0, the levels, the errors, the hinge, the class of D1, M7's rows, package D's
#              measures and one row per planned fit. Reads, through the guard, stage 1's l2d_datasets.tsv (one folder per group under --s1-dir), the truth object (arranged by `link`), the records. Writes <out>/parts/*_<K>.tsv.gz.
#     summary  Reads the parts and writes the summary tables l2d_cpl_*: units, fits, later, dscores, base, cell, words, rows, evt, sign, m6, m7, health, counts, share, coupling, and, for --kind cpl, the curve (l2d_cpl_curve_*.tsv, the coordinates, M3 after the
#              fits and the gate of 11.8, the predictions of record) and l2d_cpl_checks.txt. Exit 1 when a reading is `not_readable`.
#     modes    The mode check of U4 (note 15.7, r3 8.5): the 90 event-free data sets of the first base seed, the standard fits and the four starts of U4a and U4b; rule M for U4a, r3's rule for U4b, per level (18 data sets); the verdict
#              l2d_cpl_modes_verdict.txt. Exit 1 on a stop.
# Sources stage 1's library as stage C uses it (R/kn_l2d_cpl_lib.R, the marked copy), the pre-fit step (R/kn_l2d_cpl_prefit_Ver2.R: the gate functions and M3 per cell)   # L2D_C.6bfix and R/kn_l2d_s6_checks_Ver2.R (the share functions and the flags). No table written here has a
# column named `split` (the guard's own column); the split of a cell is the column `split_by`.
# Setup order of rule 1 (PLAN_Ver5 section 5): kn_guard first, packages and sources, kn_split_guard_start() LAST; kn_run2_assert_guard() before every read.
# L2D-CPL change (end)


# L2D-CPL change (begin; replaces lines 23-57 of the original: the constants of stage C; the cells, strata and readings depend on the kind of the reading, kn_l2d_cpl_ksc())
KSC_BASE <- list(
  version = "L2d stage-C scorer Ver3 (design/D2d_COUPLING_r2.md 916a25e4)",   # L2D_C.6bfix   # L2D_C.13_fix
  forms = c("U0", "U2", "U3", "U4a", "U4b"), forms_new = c("U2", "U3", "U4a", "U4b"), forms_row = c("U3", "U4a", "U4b"),
  variant_of = c(U0 = "default", U2 = "L2d-U2", U3 = "L2d-U3", U4a = "L2d-U4a", U4b = "L2d-U4b"),
# L2D-CPL change (1 line(s) of the original are left out here: # a form against U0 the primary pairs, on th)
  vs_u0 = c("U2", "U3", "U4a", "U4b"), direct = list(c("U3", "U2"), c("U4a", "U3"), c("U4b", "U4a")),
  t_u = 0.05, t_i = 0.02, fail_share = 0.05, min_bases_row = 10L, min_one_sided = 200L,
  min_sides = 20L, min_ds = 3L, min_base_cell = 5L, base_lt10 = 10L, n_boot = 10000L,
  evt_min_units = 100L, evt_min_units_base_alt = 10L,
  x_bins = c("lt0.05", "0.05-0.25", "ge0.25"),
  rate_sets = list(`lit1-3` = c("lit1", "lit2", "lit3"), lit1 = "lit1", lit2 = "lit2", lit3 = "lit3"), rates = c("lit1", "lit2", "lit3"),
  groups = character(0),                                    # no split by group inside a cell of stage C: a cell holds one group (15.6 G4)
  evt_marks = c("none", "informed", "both"), generators = c("abm_alfak", "abm_karst"), hinge_levels = c("at_hinge", "off_hinge"), hinge_major_levels = c("major", "not_major"),
  d1_classes = c("fwd", "back", "both", "none"),
  rd_min_nodes = 20L, rd_min_ds = 3L, pair_loss_flag = 0.05, near_bound = 0.005, ok_tol = 1e-10,
  r_min_ds = 3L, r_min_g0 = 0.1,                      # R: a base has a value with at least 3 data sets and a mean silent-data gap of at least 0.1 (r3 6.4)
# L2D-CPL change (7 line(s) of the original are left out here: # the readings each filled in force and stri / readings = data.framereading = c"main", "de / set = c"avg", "avg_core", "avg_core", "evt", / arm = c"oracle", "default", rep"oracle", 10 / rate_set = crep"lit1-3", 9L, "lit1", "lit2 / split_by = crep"none", 6L, rep"group", 3L / level = crep"all", 6L, "iso", "chr", "ctx")
  n_parts = 20L,
  cpl_purposes = c("L2d-cpl-fit", "L2d-cpl-modes", "L2d-cpl-xw")
)
# The cells, the strata (set -> the strata of the amendment: here the set itself), the readings and the cells that are split, for the reading `kind`: cpl (the curve: five levels, each with its event condition and the twin) or xw (the four
# wavelengths of the pure-GRF cross-check). A cell is (set, arm, rate set); the splits (hinge, x_bin, ...) are made on the main cell of every level only.
kn_l2d_cpl_ksc <- function(kind = "cpl") {
  K <- KSC_BASE
  mk <- function(set, arm, rate_set) list(set = set, arm = arm, rate_set = rate_set, rates = K$rate_sets[[rate_set]])
  if (identical(kind, "cpl")) {
    lv <- c("str", "m0p50", "m0p25", "p0p00", "p0p25"); sets <- c(lv, paste0(lv, "_chr"), "hng")
    cells <- list(); for (l in lv) cells <- c(cells, list(mk(l, "oracle", "lit1-3"), mk(l, "default", "lit1-3"), mk(paste0(l, "_chr"), "oracle", "lit1-3")))
    cells <- c(cells, list(mk("hng", "oracle", "lit1-3")))
    rd <- rbind(data.frame(reading = paste0("main@", lv), set = lv, arm = "oracle", rate_set = "lit1-3", level_id = lv, stringsAsFactors = FALSE),
                data.frame(reading = paste0("default_arm@", lv), set = lv, arm = "default", rate_set = "lit1-3", level_id = lv, stringsAsFactors = FALSE),
                data.frame(reading = paste0("event@", lv), set = paste0(lv, "_chr"), arm = "oracle", rate_set = "lit1-3", level_id = lv, stringsAsFactors = FALSE),
                data.frame(reading = "hinge_twin", set = "hng", arm = "oracle", rate_set = "lit1-3", level_id = "hng", stringsAsFactors = FALSE))
    main_sets <- lv
  } else {
    w <- c("w0p2", "w0p4", "w0p8", "w1p6"); sets <- w
    cells <- list(); for (x in w) cells <- c(cells, list(mk(x, "oracle", "lit1-3"), mk(x, "oracle", "lit1"), mk(x, "oracle", "lit2"), mk(x, "oracle", "lit3")))
    rd <- do.call(rbind, lapply(w, function(x) data.frame(reading = c(paste0("main@", x), paste0("lit1@", x), paste0("lit2@", x), paste0("lit3@", x)), set = x, arm = "oracle", rate_set = c("lit1-3", "lit1", "lit2", "lit3"), level_id = x, stringsAsFactors = FALSE)))
    main_sets <- w
  }
  rd$split_by <- "none"; rd$level <- "all"
  K$strata <- stats::setNames(as.list(sets), sets); K$cells <- cells; K$readings <- rd[, c("reading", "set", "arm", "rate_set", "split_by", "level", "level_id")]
  K$split_cells <- which(vapply(cells, function(z) z$set %in% main_sets && z$arm == "oracle" && identical(z$rate_set, "lit1-3"), NA)); K$kind <- kind
  K
}
KSC <- kn_l2d_cpl_ksc("cpl")
# L2D-CPL change (end)

# ---- 1. The words and the rows (8.1, 8.2) -----------------------------------------------------------------------------------------------------
# One word for a ratio with median, interval (lo, hi) and tolerance t. A ratio with fewer than 5 bases (or no interval) is `open`.
kn_l2d_word <- function(median, lo, hi, n_base, t) {
  if (!is.finite(n_base) || n_base < KSC$min_base_cell || !all(is.finite(c(median, lo, hi)))) return("open")
  if (median > 1 + t && lo > 1) "cost" else if (median < 1 - t && hi < 1) "help" else if (lo >= 1 - t && hi <= 1 + t) "none" else "open"
}
# L2D-S4 change (begin; replaces lines 39-40 of the stage-3 file)
# The row of 6.2 for one reading, tested from the top (order 0 to 7). Returns list(row, sentence, open_kind). `rule` is "in force" (S-3's ruling: `none` needs Cu `none` and a Ci that is `none`
# or `open`) or "strict" (`none` needs Cu and Ci both `none`). `n_not_complete`: planned fits of the cell that are neither complete nor classified (order 0: no word, row or sentence is issued).
# Rows: not_readable, fail, open (counts: open_kind "counts"), cost, help, mixed, none, open (anything else: open_kind "other").
kn_l2d_row <- function(form, share_error, n_base_Cu, n_base_Ci, n_one_sided, word_Cu, word_Ci, ci_median = NA_real_, ci_lo = NA_real_, ci_hi = NA_real_, rule = "in force", n_not_complete = 0L) {
# L2D-S4 change (end)
  area <- function(w) c(if (identical(word_Cu, w)) "sides without data", if (identical(word_Ci, w)) "sides with data")
  join <- function(a) paste(a, collapse = " and ")
  other <- function(w) { o <- c(Cu = word_Cu, Ci = word_Ci); o <- o[o != w]; if (length(o)) paste(unique(o), collapse = ", ") else "(the same)" }
# L2D-S4 change (begin; added)
  if (is.finite(n_not_complete) && n_not_complete > 0L) {
    return(list(row = "not_readable", open_kind = NA_character_, sentence = sprintf("%d planned fit(s) of %s in this cell are neither complete nor classified as final failures (give --failed-dir with the lists of job missing, or wait): the cell is not read.", n_not_complete, form)))
  }
# L2D-S4 change (end)
  if (is.finite(share_error) && share_error > KSC$fail_share) {
    return(list(row = "fail", open_kind = NA_character_, sentence = sprintf("%s fails to fit in %.1f%% of the data sets where U0 fits. That is a cost of the form or of its plug-in. The accuracy rows are not read.", form, 100 * share_error)))   # L2D-S4 change
  }
  if (!is.finite(n_base_Cu) || !is.finite(n_base_Ci) || n_base_Cu < KSC$min_bases_row || n_base_Ci < KSC$min_bases_row || !is.finite(n_one_sided) || n_one_sided < KSC$min_one_sided) {
    return(list(row = "open", open_kind = "counts", sentence = "Too little to tell."))   # L2D-S4 change
  }
  cost <- c(word_Cu, word_Ci) == "cost"; help <- c(word_Cu, word_Ci) == "help"
# L2D-S4 change (begin; replaces lines 51-58 of the stage-3 file)
  if (any(cost) && !any(help)) return(list(row = "cost", open_kind = NA_character_, sentence = sprintf("%s costs. On these simulations uncoupling has a material price at %s. The other ratio: %s.", form, join(area("cost")), other("cost"))))
  if (any(help) && !any(cost)) return(list(row = "help", open_kind = NA_character_, sentence = sprintf("%s helps at %s on these simulations. The other ratio: %s. The simulator holds no general direction, so this is a property of its landscapes.", form, join(area("help")), other("help"))))
  if (any(cost) && any(help)) return(list(row = "mixed", open_kind = NA_character_, sentence = sprintf("%s costs at %s and helps at %s on these simulations.", form, join(area("cost")), join(area("help")))))
  none_ok <- if (identical(rule, "strict")) identical(word_Cu, "none") && identical(word_Ci, "none") else identical(word_Cu, "none") && word_Ci %in% c("none", "open")
  if (none_ok) {
    if (identical(word_Ci, "none")) return(list(row = "none", open_kind = NA_character_, sentence = sprintf("No material difference. On accuracy U0 stays. %s is within the tolerance at sides without data and at sides with data: it could be taken for another reason at no measured cost.", form)))
    return(list(row = "none", open_kind = NA_character_, sentence = sprintf("No material difference at sides without data: %s is within the tolerance there. Sides with data are within no tolerance band but show no material cost: the ratio is %.4g [%.4g, %.4g]. On accuracy U0 stays. %s could be taken for another reason at no measured cost at sides without data.",
                                                                           form, ci_median, ci_lo, ci_hi, form)))
# L2D-S4 change (end)
  }
  list(row = "open", open_kind = "other", sentence = sprintf("Too little to tell. Stage 4 does not fix the cost of %s within the tolerance.", form))   # L2D-S4 change
}
# Tao's point on `evt` (8.3 item 1): the word for the paired difference to U0 of the share wrongly low.
kn_l2d_evt_word <- function(median, lo, hi, n_base, n_units) {
  if (!is.finite(n_units) || n_units < KSC$evt_min_units || !is.finite(n_base) || n_base < KSC$min_base_cell || !all(is.finite(c(median, lo, hi)))) return("too little to tell")
  if (median < 0 && hi < 0) "lower" else if (median > 0 && lo > 0) "higher" else "no difference shown"
}
# ---- 2. Units of one data set, arm and form (7.1) ---------------------------------------------------------------------------------------------
# `u`: the units of l2d_skeleton() (one row per major and chromosome; arm-free). `Fv`: a named list by form of the prediction (named numeric, NA where not
# finite) or NULL for a form without a usable record. `beta`: by form. Returns list(by_form = list of data frames with every row of `u`, flags = ...).
KSC_LEV <- c("n_lev_p", "lev_fit_p", "levn_fit_p", "levg_fit_p", "lev_true_p", "n_lev_s", "lev_fit_s", "levn_fit_s", "levg_fit_s", "lev_true_s",
             "lev_half", "levA_fit", "levB_fit", "levA_true", "levB_true")
# Levels of the rows `ix` of U (the common or the pair set), written as columns for every row of U: NA outside ix.
kn_l2d_levels_on <- function(U, ix) {
  n <- nrow(U)
  out <- data.frame(n_lev_p = rep(NA_integer_, n), lev_fit_p = NA_real_, levn_fit_p = NA_real_, levg_fit_p = NA_real_, lev_true_p = NA_real_,
                    n_lev_s = NA_integer_, lev_fit_s = NA_real_, levn_fit_s = NA_real_, levg_fit_s = NA_real_, lev_true_s = NA_real_,
                    lev_half = NA_character_, levA_fit = NA_real_, levB_fit = NA_real_, levA_true = NA_real_, levB_true = NA_real_, g_gain = NA_real_, g_loss = NA_real_,
                    stringsAsFactors = FALSE)
  if (!length(ix)) return(out)
  Uc <- U[ix, , drop = FALSE]
  gg <- l2d_gsteps(Uc, 0); Uc$g_gain <- gg$g_gain; Uc$g_loss <- gg$g_loss
  lp <- l2d_levels(Uc, "primary", gg$g_gain, gg$g_loss); ls <- l2d_levels(Uc, "secondary", gg$g_gain, gg$g_loss)
  sp <- l2d_split_levels(Uc)
  for (k in c("n_lev", "lev_fit", "levn_fit", "levg_fit", "lev_true")) { out[[paste0(k, "_p")]][ix] <- lp[[k]]; out[[paste0(k, "_s")]][ix] <- ls[[k]] }
  for (k in c("lev_half", "levA_fit", "levB_fit", "levA_true", "levB_true")) out[[k]][ix] <- sp[[k]]
  out$g_gain[ix] <- gg$g_gain; out$g_loss[ix] <- gg$g_loss
  out
}

# Everything a form adds to the units of a data set and arm. `A`: l2d_arm_cols() of the form; `has`: has a value; `sets`: list(common, pair) logical.
kn_l2d_form_units <- function(u, A, has, sets, th) {
  U <- cbind(u, A, stringsAsFactors = FALSE)
  U$theta <- th
  Lc <- kn_l2d_levels_on(U, which(sets$common))
  Lp <- kn_l2d_levels_on(U, which(sets$pair))
  Uc <- cbind(U, Lc, stringsAsFactors = FALSE)
  ix <- which(sets$common)
  V <- if (length(ix)) l2d_view(Uc[ix, , drop = FALSE], "primary") else NULL
  derive <- function(col) { out <- rep(NA, nrow(U)); if (!is.null(V)) out[ix] <- V[[col]]; out }
  Uc$has_value <- has; Uc$in_common <- sets$common; Uc$in_pair <- sets$pair
  Uc$err_gain <- Uc$p_gain - Uc$t_gain; Uc$err_loss <- Uc$p_loss - Uc$t_loss
  os <- Uc$class_p %in% c("gain_only", "loss_only"); gn <- Uc$class_p == "gain_only"
  p_unf <- ifelse(os, ifelse(gn, Uc$p_loss, Uc$p_gain), NA_real_); t_unf <- ifelse(os, ifelse(gn, Uc$t_loss, Uc$t_gain), NA_real_)
  o_unf <- ifelse(os, ifelse(gn, Uc$off_loss, Uc$off_gain), NA_real_)
  Uc$err_unf <- p_unf - t_unf; Uc$errn_unf <- (p_unf - o_unf) - t_unf
  for (k in c("err_A1", "err_A1s", "err_A1n", "low_A0", "high_A0", "low_A1", "high_A1", "low_A0n", "high_A0n", "low_A1n", "high_A1n", "inf_side", "m6_case")) Uc[[k]] <- derive(k)
  Uc$err_A0 <- derive("err_A0"); Uc$err_A0n <- derive("err_A0n")
  Uc$n_lev <- Uc$n_lev_p; Uc$lev_fit <- Uc$lev_fit_p; Uc$levn_fit <- Uc$levn_fit_p; Uc$lev_true <- Uc$lev_true_p
  Uc$n_lev_pair <- Lp$n_lev_p; Uc$lev_fit_pair <- Lp$lev_fit_p; Uc$levn_fit_pair <- Lp$levn_fit_p; Uc$lev_true_pair <- Lp$lev_true_p
  Uc
}

# L2D-S6 change (begin; replaces lines 150-189 of the original: the sets of units, the hinge, the classes of D1, and the units of one data set and arm under the five forms)
# The sets of units of a data set and arm: has a value under each form; the COMMON set is the units with a value under all five forms (it carries every primary reading: Q19); the PAIR set of a
# form is the units with a value under the form and under U0 (read beside, with the same words).
kn_l2d_unit_sets <- function(u, Fv_by_form) {
  has <- lapply(KSC$forms, function(f) {
    Fv <- Fv_by_form[[f]]
    if (is.null(Fv)) return(rep(FALSE, nrow(u)))
    is.finite(unname(Fv[u$major])) & is.finite(unname(Fv[u$gain_kary])) & is.finite(unname(Fv[u$loss_kary]))
  }); names(has) <- KSC$forms
  list(has = has, common = Reduce(`&`, has), pair = lapply(stats::setNames(KSC$forms, KSC$forms), function(f) has[[f]] & has$U0))
}
# Why a unit is not in the common set (counted by reason): the first form (in the order of KSC$forms) that has no value there. `recs`: the records by form (NULL when absent); `usable`: by form.
kn_l2d_pair_reason <- function(has, recs, usable) {
  why <- rep("in_common", length(has$U0))
  for (f in rev(KSC$forms)) {
    r <- if (is.null(recs[[f]])) "record_missing" else if (!isTRUE(usable[[f]])) "not_usable" else "value_na"
    why[!has[[f]]] <- paste0("no_", tolower(f), "_value:", r)
  }
  why
}
# The copy number of chromosome `chrom` in each label ("2.2.3", 3 -> 3).
kn_l2d_s6_cn_at <- function(labels, chrom) as.integer(mapply(function(l, ch) strsplit(l, ".", fixed = TRUE)[[1L]][ch], as.character(labels), chrom))
# The hinge, whether the informed side is a major, and the class of D1 (note 6.2) of every unit of ONE data set and arm. `u`: l2d_skeleton()$units; `reference`: the label of r (or NA).
# hinge: at_hinge when the major's copy number at the unit's chromosome is the reference's (U2's hinge: n = r_c), else off_hinge. D1 (note 6.2, rules 2 to 9): the missing step is j = n (gain side
# missing: class loss_only) or j = n - 1 (loss side missing: class gain_only); `fwd`: the same copy number has the same side informed at another unit; `back`: the step is the informed side of the
# unit one copy up (loss side informed) or down (gain side informed); `crossed`: two majors of the data set lie on opposite sides of the missing step. The class of the primary status is asserted
# to be the one the two flags give (rule 2): a mismatch is a stop, because the flags would then be another status.
kn_l2d_s6_annotate <- function(u, reference = NA_character_) {
  n <- nrow(u)
  go <- u$gain_obs %in% c(TRUE, "TRUE"); lo <- u$loss_obs %in% c(TRUE, "TRUE")
  cls <- ifelse(go & lo, "both", ifelse(go, "gain_only", ifelse(lo, "loss_only", "none")))
  if (!identical(cls, as.character(u$class_p))) l2d_defect("the class of a unit is not the one its gain_obs and loss_obs give (note 6.2 rule 2): another status is in use")
  cn <- kn_l2d_s6_cn_at(u$major, u$chrom)
  ref_cn <- if (is.na(reference)) rep(NA_integer_, n) else as.integer(strsplit(reference, ".", fixed = TRUE)[[1L]])[u$chrom]
  hinge <- ifelse(is.na(ref_cn), NA_character_, ifelse(cn == ref_cn, "at_hinge", "off_hinge"))
  gm <- u$gain_is_major %in% c(TRUE, "TRUE"); lm <- u$loss_is_major %in% c(TRUE, "TRUE")
  informed_major <- ifelse(cls == "gain_only", gm, ifelse(cls == "loss_only", lm, NA))
  d1 <- rep(NA_character_, n); crossed <- rep(NA, n)
  mj <- unique(data.frame(major = as.character(u$major), stringsAsFactors = FALSE))
  for (ch in sort(unique(u$chrom))) {
    sg <- unique(cn[go & u$chrom == ch]); sl <- unique(cn[lo & u$chrom == ch])          # S_gain(c) and S_loss(c): copy numbers at which a unit has that side informed
    mc <- kn_l2d_s6_cn_at(mj$major, rep(ch, nrow(mj)))
    for (i in which(u$chrom == ch & cls %in% c("gain_only", "loss_only"))) {
      m <- cn[i]
      if (cls[i] == "loss_only") { fwd <- m %in% sg; back <- (m + 1L) %in% sl; crossed[i] <- max(mc) >= m + 1L }    # the gain side has no data: the missing step is m -> m + 1
      else { fwd <- m %in% sl; back <- (m - 1L) %in% sg; crossed[i] <- min(mc) <= m - 1L }                           # the loss side has no data: the missing step is m - 1 -> m, read backwards
      d1[i] <- if (fwd && back) "both" else if (fwd) "fwd" else if (back) "back" else "none"
    }
  }
  data.frame(hinge = hinge, informed_is_major = informed_major, d1_class = d1, crossed = crossed, stringsAsFactors = FALSE)
}
# The units of one data set and arm under the five forms, as one table (9.2). `sk`: l2d_skeleton() of the data set; `Fv`: named list by form; `beta`: named
# list by form; `fit_ids`, `refs`: by form (the fit id; the reference label of U2, U3, U4a, U4b). Rows are stage 1's units; no unit is dropped (the flags say which count).
kn_l2d_arm_table <- function(sk, row, arm, Fv, beta, fit_ids, refs, dom, lab, th, B = 1) {
  u <- sk$units
  if (!nrow(u)) return(NULL)
  sets <- kn_l2d_unit_sets(u, Fv)
  ref0 <- NA_character_; for (f in KSC$forms_new) if (!is.null(refs[[f]]) && !is.na(refs[[f]])) { ref0 <- refs[[f]]; break }
  for (f in KSC$forms_new) if (!is.null(refs[[f]]) && !is.na(refs[[f]]) && !identical(refs[[f]], ref0)) l2d_defect(sprintf("%s: the reference of %s differs from another form's (the dominant state is a property of the data set)", row$dataset_id, f))
  ann <- kn_l2d_s6_annotate(u, ref0)
  out <- lapply(KSC$forms, function(f) {
    Fa <- if (is.null(Fv[[f]])) stats::setNames(rep(NA_real_, length(lab)), lab) else Fv[[f]]
    A <- l2d_arm_cols(u, Fa, if (is.null(beta[[f]])) NA_real_ else beta[[f]], B, dom, lab)
    Uf <- kn_l2d_form_units(u, A, sets$has[[f]], list(common = sets$common, pair = sets$pair[[f]]), th)
    Uf$dataset_id <- row$dataset_id; Uf$base_id <- as.character(row$base_id); Uf$group <- row$group; Uf$background <- row$background; Uf$rate_id <- row$rate_id
    Uf$generator <- row$generator; Uf$arm <- arm; Uf$form <- f; Uf$fit_id <- fit_ids[[f]]; Uf$beta_given <- if (is.null(beta[[f]])) NA_real_ else beta[[f]]; Uf$birth_rate <- B
    Uf$dt <- row$dt
    Uf$form_reference <- if (is.null(refs[[f]])) NA_character_ else refs[[f]]
    Uf$is_form_ref <- if (f != "U0" && !is.na(ref0)) Uf$major == ref0 else NA
    Uf$in_common <- sets$common; Uf$hinge <- ann$hinge; Uf$informed_is_major <- ann$informed_is_major; Uf$d1_class <- ann$d1_class; Uf$crossed <- ann$crossed
    Uf$x_bin <- ifelse(is.finite(Uf$x), ifelse(abs(Uf$x) < 0.05, "lt0.05", ifelse(abs(Uf$x) < 0.25, "0.05-0.25", "ge0.25")), NA_character_)
    Uf$evt_unit <- Uf$class_p %in% c("gain_only", "loss_only") & Uf$marked_side %in% c("informed", "both")
    Uf
  })
  do.call(rbind, out)
}
# L2D-S6 change (end)

# L2D-S6 change (begin; replaces lines 232-262 of the original)
# The units of a cell with the errors of the five forms side by side (rows aligned on data set, major, chromosome).
kn_l2d_wide <- function(Us) {
  key <- function(x) paste(x$dataset_id, x$major, x$chrom, sep = "\r")
  u0 <- Us[Us$form == "U0", , drop = FALSE]; k0 <- key(u0)
  keep <- c("dataset_id", "base_id", "group", "rate_id", "major", "chrom", "class_p", "gain_obs", "loss_obs", "marked_side", "x_bin", "theta", "evt_unit",
            "off_gain", "off_loss", "in_pilot", "generator", "pair_reason", "in_common", "hinge", "informed_is_major", "d1_class", "crossed", "lev_fit_p",
            paste0("in_", names(KSC$strata)))   # L2D-CPL change (the set flags of the reading)
  W <- u0[, intersect(keep, names(u0)), drop = FALSE]
  W$gain_obs <- W$gain_obs %in% c(TRUE, "TRUE"); W$loss_obs <- W$loss_obs %in% c(TRUE, "TRUE"); W$in_common <- W$in_common %in% c(TRUE, "TRUE")
  W$is_form_ref <- NA
  for (f in KSC$forms) {
    uf <- Us[Us$form == f, , drop = FALSE]; m <- match(k0, key(uf))
    for (cn in c("err_gain", "err_loss", "err_unf", "errn_unf")) W[[paste0(cn, "_", f)]] <- uf[[cn]][m]
    W[[paste0("in_pair_", f)]] <- uf$in_pair[m] %in% c(TRUE, "TRUE")
    W[[paste0("has_", f)]] <- uf$has_value[m] %in% c(TRUE, "TRUE")
    if (f != "U0" && all(is.na(W$is_form_ref))) W$is_form_ref <- uf$is_form_ref[m]
  }
  W$.k <- k0
  W
}
# The sides of the units: the gain side where it is observed, the loss side where it is observed. `idx`: the row of W.
kn_l2d_sides <- function(W) {
  one <- function(side) {
    g <- if (side == "gain") which(W$gain_obs) else which(W$loss_obs)
    if (!length(g)) return(NULL)
    off <- if (side == "gain") W$off_gain[g] else W$off_loss[g]
    d <- data.frame(idx = g, side = side, stringsAsFactors = FALSE)
    for (f in KSC$forms) { e <- W[[paste0("err_", side, "_", f)]][g]; d[[paste0("e_", f)]] <- e; d[[paste0("en_", f)]] <- e - off }
    d
  }
  rbind(one("gain"), one("loss"))
}
# L2D-S6 change (end)
# ---- 3. The per-base values of the measures (7.2 to 7.4) ------------------------------------------------------------------------------------------
# A base has a value with at least 20 sides from at least 3 data sets and a positive denominator (stage 1's base rule, profile note 4.0).
kn_l2d_base_rule <- function(n_sides, n_ds, den) n_sides >= KSC$min_sides & n_ds >= KSC$min_ds & is.finite(den) & den > 0

# Per-base sums of squared errors on sides: `base`, `ds` (data set), `e_f`, `e_0` (the error of the form and of U0 at the same side). Returns a data frame
# with one row per base that has a value: Cu-type ratio sqrt(sum e_f^2 / sum e_0^2), E_F, E_0, n sides, n data sets.
kn_l2d_ratio_bases <- function(base, ds, e_f, e_0) {
  ok <- is.finite(e_f) & is.finite(e_0)
  if (!any(ok)) return(NULL)
  base <- base[ok]; ds <- ds[ok]; e_f <- e_f[ok]; e_0 <- e_0[ok]
  S <- rowsum(cbind(f = e_f^2, z = e_0^2, n = 1), base, reorder = TRUE)
  nds <- tapply(ds, base, function(x) length(unique(x)))[rownames(S)]
  keep <- kn_l2d_base_rule(S[, "n"], as.integer(nds), S[, "z"])
  if (!any(keep)) return(NULL)
  b <- rownames(S)[keep]
  data.frame(base_id = b, value = sqrt(S[keep, "f"] / S[keep, "z"]), E_F = sqrt(S[keep, "f"] / S[keep, "n"]), E_0 = sqrt(S[keep, "z"] / S[keep, "n"]),
             n_sides = as.integer(S[keep, "n"]), n_datasets = as.integer(nds[keep]), stringsAsFactors = FALSE)
}
# The cell statistic (stage 1's l2d_cell_stat with this note's key): median over the bases with a value, a 95% interval from 10,000 resamples of whole bases;
# exactly five bases: the smallest and the largest value; fewer than five: no median.
kn_l2d_cell_stat <- function(base_id, value, key) {
  f <- is.finite(value); nb <- sum(f)
  out <- list(n_base = nb, n_base_lt10 = nb >= KSC$min_base_cell && nb < KSC$base_lt10, status = if (nb >= KSC$min_base_cell) "ok" else "insufficient",
              median = NA_real_, lo = NA_real_, hi = NA_real_, key = key, seed = km_seed(key))
  if (nb >= KSC$min_base_cell) {
    b <- km_boot_median(base_id[f], value[f], key, n_boot = KSC$n_boot)
    out$median <- b[["median"]]; out$lo <- b[["ci_low"]]; out$hi <- b[["ci_high"]]
    if (nb == KSC$min_base_cell) { out$lo <- min(value[f]); out$hi <- max(value[f]) }
  }
  out
}
# Long frame of base values: measure, base_id, value, n_sides/n_units, n_datasets.
kn_l2d_bind <- function(l) { l <- Filter(Negate(is.null), l); if (!length(l)) NULL else do.call(rbind, l) }

# L2D-S6 change (begin; replaces lines 222-225 of the original: the key of a cell)
kn_l2d_cell_key <- function(stratum_set, arm, rate_set, unit_set, split, level, form, measure)
  paste("d1|table|l2d_cpl|cell", stratum_set, arm, rate_set, unit_set, split, level, form, measure, sep = "|")   # L2D-CPL change (15.7: the level is in the key, as the set)
# L2D-S6 change (end)

# L2D-S6 change (begin; replaces lines 227-399 of the original: the summaries of 14.1 to 14.3 over the cells of stage 3's strata)
# ---- 4. The summaries: one function of the units table, the fits table and the later and D tables ------------------------------------
# `U`: the rows of kn_l2d_arm_table() of every data set, arm and form (U0, U2, U3, U4a, U4b), with the stratum flags in_avg, in_avg_core, in_evt, in_bkg, in_hng and the pair reasons. A cell is
# (stratum set, arm, rate set) (KSC$cells); the splits are made on the main cell only. Unit sets: `common` (the five forms; carries every primary), `pair` (a form with U0; beside) and the
# `_lev` variants (units whose U0 level is finite). The comparisons: each new form against U0 (common and pair sets) and the forms against each other (common set; the second form in the denominator).
kn_l2d_mask_of <- function(W, split, level) {
  os <- W$class_p %in% c("gain_only", "loss_only")
  switch(split,
         none = rep(TRUE, nrow(W)),
         hinge = W$hinge %in% level,
         hinge_major = W$hinge %in% "off_hinge" & os & (W$informed_is_major %in% (level == "major")) & !is.na(W$informed_is_major),
         reference = if (all(is.na(W$is_form_ref))) rep(FALSE, nrow(W)) else if (level == "reference") W$is_form_ref %in% TRUE else W$is_form_ref %in% FALSE,
         x_bin = W$x_bin %in% level,
         evt_mark = os & (if (level == "none") !(W$marked_side %in% c("informed", "both")) else W$marked_side %in% level),
         group = W$group %in% level,
         rate = W$rate_id %in% level,
         d1_class = os & W$d1_class %in% level,
         d1_crossed = os & paste(W$d1_class, ifelse(W$crossed %in% TRUE, "crossed", "free"), sep = ":") %in% level,
         generator = W$generator %in% level,
         stop("no such split: ", split))
}
kn_l2d_s6_splits <- function(W) {
  s <- list(list(split = "none", level = "all"))
  for (l in KSC$hinge_levels) s[[length(s) + 1L]] <- list(split = "hinge", level = l)
  for (l in KSC$hinge_major_levels) s[[length(s) + 1L]] <- list(split = "hinge_major", level = l)
  if (any(!is.na(W$is_form_ref))) for (l in c("reference", "other_major")) s[[length(s) + 1L]] <- list(split = "reference", level = l)
  for (l in KSC$x_bins) s[[length(s) + 1L]] <- list(split = "x_bin", level = l)
  for (l in KSC$evt_marks) s[[length(s) + 1L]] <- list(split = "evt_mark", level = l)
  for (l in KSC$groups) s[[length(s) + 1L]] <- list(split = "group", level = l)
  for (l in KSC$rates) s[[length(s) + 1L]] <- list(split = "rate", level = l)
  for (l in KSC$d1_classes) s[[length(s) + 1L]] <- list(split = "d1_class", level = l)
  for (l in as.vector(outer(KSC$d1_classes, c("free", "crossed"), paste, sep = ":"))) s[[length(s) + 1L]] <- list(split = "d1_crossed", level = l)
  for (l in KSC$generators) s[[length(s) + 1L]] <- list(split = "generator", level = l)
  s
}
# the comparisons of a cell: list(f, g, key, sets)
kn_l2d_s6_pairs <- function(lev = TRUE) {
  p <- lapply(KSC$vs_u0, function(f) list(f = f, g = "U0", key = f, sets = c("common", "pair", if (lev) c("common_lev", "pair_lev"))))
  c(p, lapply(KSC$direct, function(d) list(f = d[[1L]], g = d[[2L]], key = paste(d, collapse = ":"), sets = "common")))
}
kn_l2d_s6_summarise <- function(U, fits = NULL, later = NULL, dscores = NULL, progress = NULL) {
  U$base_id <- as.character(U$base_id)
  base_rows <- list(); cell_rows <- list(); evt_rows <- list(); m6_rows <- list(); coup_rows <- list()
  add_cell <- function(set, arm, rs, us, split, level, form, measure, bv, pooled = NA_real_) {
    if (is.null(bv) || !nrow(bv)) return(invisible(NULL))
    key <- kn_l2d_cell_key(set, arm, rs, us, split, level, form, measure)
    cs <- kn_l2d_cell_stat(bv$base_id, bv$value, key)
    id <- data.frame(stratum_set = set, arm = arm, rate_set = rs, unit_set = us, split_by = split, level = level, form = form, measure = measure, stringsAsFactors = FALSE)
    base_rows[[length(base_rows) + 1L]] <<- cbind(id, base_id = bv$base_id, value = bv$value, n_sides = bv$n_sides, n_units = bv$n_units, n_datasets = bv$n_datasets, stringsAsFactors = FALSE)
    cell_rows[[length(cell_rows) + 1L]] <<- cbind(id, data.frame(n_base = cs$n_base, n_base_lt10 = cs$n_base_lt10, n_units = sum(bv$n_units), n_datasets = sum(bv$n_datasets), median = cs$median, lo = cs$lo, hi = cs$hi,
                                                                  pooled = pooled, status = cs$status, key = cs$key, seed = cs$seed, stringsAsFactors = FALSE))
  }
  pool <- function(ef, e0) { ok <- is.finite(ef) & is.finite(e0); if (any(ok)) sqrt(sum(ef[ok]^2) / sum(e0[ok]^2)) else NA_real_ }
  m23 <- c("m2_slope", "m2_net", "m2_g", "m2_split", "m3_slope", "m3_split")
  for (ci in seq_along(KSC$cells)) {
    cd <- KSC$cells[[ci]]
    flag <- paste0("in_", cd$set)
    if (!(flag %in% names(U))) next
    Us <- U[U$arm == cd$arm & U[[flag]] %in% c(TRUE, "TRUE") & U$rate_id %in% cd$rates, , drop = FALSE]
    if (!nrow(Us)) next
    arm <- cd$arm; rs <- cd$rate_set; gs <- cd$set
    W <- kn_l2d_wide(Us)
    S <- kn_l2d_sides(W)
    if (!is.null(S)) { S$base_id <- W$base_id[S$idx]; S$dataset_id <- W$dataset_id[S$idx] }
    os <- W$class_p %in% c("gain_only", "loss_only")
    cells <- if (ci %in% KSC$split_cells) kn_l2d_s6_splits(W) else list(list(split = "none", level = "all"))   # L2D-CPL change
    for (cl in cells) {
      m <- kn_l2d_mask_of(W, cl$split, cl$level)
      if (!any(m)) next
      for (pr in kn_l2d_s6_pairs(lev = cl$split == "none")) {
        f <- pr$f; g <- pr$g
        for (us in pr$sets) {
          sm <- switch(sub("_lev$", "", us), common = W$in_common, pair = W[[paste0("in_pair_", f)]])
          lev_ok <- if (grepl("_lev$", us)) is.finite(W$lev_fit_p) else rep(TRUE, nrow(W))
          # S_u: the uninformed side of one-sided units; S_i: every informed side
          ru <- which(m & os & sm & lev_ok)
          bu <- if (length(ru)) kn_l2d_ratio_bases(W$base_id[ru], W$dataset_id[ru], W[[paste0("err_unf_", f)]][ru], W[[paste0("err_unf_", g)]][ru]) else NULL
          bun <- if (length(ru)) kn_l2d_ratio_bases(W$base_id[ru], W$dataset_id[ru], W[[paste0("errn_unf_", f)]][ru], W[[paste0("errn_unf_", g)]][ru]) else NULL
          if (!is.null(bu)) { bu$n_units <- bu$n_sides }
          if (!is.null(bun)) { bun$n_units <- bun$n_sides }
          add_cell(gs, arm, rs, us, cl$split, cl$level, pr$key, "Cu", bu, pool(W[[paste0("err_unf_", f)]][ru], W[[paste0("err_unf_", g)]][ru]))
          add_cell(gs, arm, rs, us, cl$split, cl$level, pr$key, "Cu_n", bun, pool(W[[paste0("errn_unf_", f)]][ru], W[[paste0("errn_unf_", g)]][ru]))
          for (mm in c("E_F", "E_0")) if (!is.null(bu)) add_cell(gs, arm, rs, us, cl$split, cl$level, pr$key, paste0(mm, "_u"), data.frame(base_id = bu$base_id, value = bu[[mm]], n_sides = bu$n_sides, n_units = bu$n_units, n_datasets = bu$n_datasets))
          if (!grepl("_lev$", us) && !is.null(S)) {
            ri <- which(m[S$idx] & sm[S$idx])
            bi <- if (length(ri)) kn_l2d_ratio_bases(S$base_id[ri], S$dataset_id[ri], S[[paste0("e_", f)]][ri], S[[paste0("e_", g)]][ri]) else NULL
            bin <- if (length(ri)) kn_l2d_ratio_bases(S$base_id[ri], S$dataset_id[ri], S[[paste0("en_", f)]][ri], S[[paste0("en_", g)]][ri]) else NULL
            if (!is.null(bi)) bi$n_units <- bi$n_sides; if (!is.null(bin)) bin$n_units <- bin$n_sides
            add_cell(gs, arm, rs, us, cl$split, cl$level, pr$key, "Ci", bi, pool(S[[paste0("e_", f)]][ri], S[[paste0("e_", g)]][ri]))
            add_cell(gs, arm, rs, us, cl$split, cl$level, pr$key, "Ci_n", bin, pool(S[[paste0("en_", f)]][ri], S[[paste0("en_", g)]][ri]))
            for (mm in c("E_F", "E_0")) if (!is.null(bi)) add_cell(gs, arm, rs, us, cl$split, cl$level, pr$key, paste0(mm, "_i"), data.frame(base_id = bi$base_id, value = bi[[mm]], n_sides = bi$n_sides, n_units = bi$n_units, n_datasets = bi$n_datasets))
          }
        }
      }
    }
    # M4 and M5, and M2 and M3 (stage 1's views and terms), per form on the common set
    for (f in KSC$forms) {
      Uf <- Us[Us$form == f & Us$in_common %in% c(TRUE, "TRUE"), , drop = FALSE]
      if (!nrow(Uf)) next
      V <- l2d_view(Uf, "primary"); T <- l2d_terms(V)
      bl <- sort(unique(Uf$base_id), method = "radix"); bc <- match(Uf$base_id, bl); dc <- match(Uf$dataset_id, unique(Uf$dataset_id)); nb <- length(bl)
      pos <- match(paste(Uf$dataset_id, Uf$major, Uf$chrom, sep = "\r"), W$.k)
      for (cl in cells) {
        m <- kn_l2d_mask_of(W, cl$split, cl$level)
        ix <- which(m[pos]); if (!length(ix)) next
        for (mname in c(l2d_m4_measures(), grep("^(low|high)_A[01]_(raw|n)$", names(T), value = TRUE), if (cl$split %in% c("none", "hinge", "d1_class", "d1_crossed")) m23)) {
          is_m4 <- grepl("^(A0|A1|ratio|msU|cross)_(raw|s|n)$", mname)
          ck <- if (is_m4) paste0("m4_", sub("^.*_", "", mname)) else mname
          t <- T[[ck]]
          ag <- if (is_m4) l2d_agg(ix, t$e, list(e0sq = t$e0sq, e1sq = t$e1sq, d2 = t$d2, cr = t$cr), bc, dc, nb) else l2d_agg(ix, t$e, list(a = t$a, b = t$b), bc, dc, nb)
          bv <- l2d_base_value(ag, mname, T)
          if (is.null(bv)) next
          add_cell(gs, arm, rs, "common", cl$split, cl$level, f, mname, data.frame(base_id = bl[bv$base], value = bv$value, n_sides = bv$n_units, n_units = bv$n_units, n_datasets = bv$n_datasets))
        }
        # the correlation beside the slopes (r3 review R3): pooled over the eligible rows, on the log birth scale and with the kernel term out
        if (cl$split %in% c("none", "hinge", "d1_class", "d1_crossed")) {
          k <- ix[V$in_m2[ix] %in% TRUE]
          cr <- function(a, b) { ok <- is.finite(a) & is.finite(b); if (sum(ok) >= 3L) stats::cor(a[ok], b[ok]) else NA_real_ }
          coup_rows[[length(coup_rows) + 1L]] <- data.frame(stratum_set = gs, arm = arm, rate_set = rs, split_by = cl$split, level = cl$level, form = f, n_rows = length(k),
                                                            corr_g = cr(V$Ug_fit[k], V$Ig_fit[k]), corr_net = cr(V$Un_fit[k], V$In_fit[k]), stringsAsFactors = FALSE)
        }
      }
      if (any(Uf$group %in% KL2D$event_groups)) {   # L2D-CPL change (G3: cpl-chr counts as chr for the event part of M6)
        Uf$arm <- arm
        m6 <- l2d_m6_table(Uf)
        if (!is.null(m6)) m6_rows[[length(m6_rows) + 1L]] <- cbind(stratum_set = gs, arm = arm, rate_set = rs, form = f, m6)
      }
    }
    # Tao's point: the one-sided units whose informed side is an event neighbour; the mark, the units at the reference, the hinge, the base rule of 20 units / 3 data sets or of 10 units
    if (grepl("_chr$", gs)) for (mk in c("all", "informed", "both")) for (atr in c("all", "yes")) for (hg in c("all", KSC$hinge_levels)) for (rule in c("20 units, 3 data sets", "10 units")) for (sc in c("raw", "net")) for (f in KSC$forms_new) {   # L2D-CPL change (the sets with the event)
      e_f <- W[[paste0(if (sc == "raw") "err_unf_" else "errn_unf_", f)]]; e_0 <- W[[paste0(if (sc == "raw") "err_unf_" else "errn_unf_", "U0")]]
      mk_mask <- switch(mk, all = W$evt_unit, informed = W$evt_unit & W$marked_side %in% "informed", both = W$evt_unit & W$marked_side %in% "both")
      i <- which(mk_mask & W$in_common & os & is.finite(e_f) & is.finite(e_0) & (atr == "all" | W$is_form_ref %in% TRUE) & (hg == "all" | W$hinge %in% hg))
      if (!length(i)) next
      low_f <- e_f[i] <= -W$theta[i]; low_0 <- e_0[i] <= -W$theta[i]
      d <- data.frame(base_id = W$base_id[i], ds = W$dataset_id[i], lf = low_f, l0 = low_0, stringsAsFactors = FALSE)
      thr <- if (rule == "10 units") KSC$evt_min_units_base_alt else KSC$min_sides
      by <- split(d, d$base_id)
      bv <- do.call(rbind, lapply(names(by), function(b) { x <- by[[b]]; if (nrow(x) < thr || length(unique(x$ds)) < KSC$min_ds) return(NULL)
        data.frame(base_id = b, value = mean(x$lf) - mean(x$l0), share_f = mean(x$lf), share_0 = mean(x$l0), n_units = nrow(x), n_datasets = length(unique(x$ds)), stringsAsFactors = FALSE) }))
      lev <- paste(mk, atr, hg, rule, sep = ";")      # km_seed() refuses a "/" in a key
      key <- kn_l2d_cell_key(gs, arm, rs, "evt_units", "evt_mark", lev, f, paste0("low_evt_diff_", sc))
      cs <- if (is.null(bv)) kn_l2d_cell_stat(character(0), numeric(0), key) else kn_l2d_cell_stat(bv$base_id, bv$value, key)
      n_in <- if (is.null(bv)) 0L else sum(bv$n_units)
      evt_rows[[length(evt_rows) + 1L]] <- data.frame(stratum_set = gs, arm = arm, rate_set = rs, mark = mk, at_reference = atr, hinge = hg, form = f, rule = rule, scale = sc, n_units = n_in, n_units_all = length(i), n_base = cs$n_base, n_base_lt10 = cs$n_base_lt10,
        median_diff = cs$median, lo = cs$lo, hi = cs$hi, word = kn_l2d_evt_word(cs$median, cs$lo, cs$hi, cs$n_base, n_in), share_form = mean(low_f), share_U0 = mean(low_0),
        low_U0_only = sum(low_0 & !low_f), low_form_only = sum(low_f & !low_0), low_both = sum(low_f & low_0), low_neither = sum(!low_f & !low_0), key = key, stringsAsFactors = FALSE)
      if (!is.null(bv)) base_rows[[length(base_rows) + 1L]] <- data.frame(stratum_set = gs, arm = arm, rate_set = rs, unit_set = "evt_units", split_by = "evt_mark", level = lev, form = f, measure = paste0("low_evt_diff_", sc),
                                                                         base_id = bv$base_id, value = bv$value, n_sides = bv$n_units, n_units = bv$n_units, n_datasets = bv$n_datasets, stringsAsFactors = FALSE)
    }
    if (!is.null(progress)) progress(paste(gs, arm, rs))
  }
  base <- kn_l2d_bind(base_rows); cell <- kn_l2d_bind(cell_rows)
  list(base = base, cell = cell, evt = kn_l2d_bind(evt_rows), m6 = kn_l2d_bind(m6_rows), coupling = kn_l2d_bind(coup_rows))
}
# L2D-S6 change (end)
# The words of 6.1 for every Cu and Ci cell (raw and net) with tolerance 0.05 / 0.02. `end_near_bound`: an interval end within 0.005 of a bound of the word (1 - t, 1, 1 + t).   # L2D-S4 change
kn_l2d_words_table <- function(cell) {
  c1 <- cell[cell$measure %in% c("Cu", "Ci", "Cu_n", "Ci_n"), , drop = FALSE]
  if (!nrow(c1)) return(NULL)
  c1$ratio <- sub("_n$", "", c1$measure); c1$scale <- ifelse(grepl("_n$", c1$measure), "net", "raw")   # L2D-S4 change
  t_of <- ifelse(grepl("^Cu", c1$measure), KSC$t_u, KSC$t_i)
  c1$word <- vapply(seq_len(nrow(c1)), function(i) kn_l2d_word(c1$median[i], c1$lo[i], c1$hi[i], c1$n_base[i], t_of[i]), "")
  c1$t <- t_of
# L2D-S4 change (begin; replaces lines 333-333 of the stage-3 file)
  c1$end_near_bound <- vapply(seq_len(nrow(c1)), function(i) { b <- c(1 - t_of[i], 1, 1 + t_of[i]); e <- c(c1$lo[i], c1$hi[i]); isTRUE(any(abs(outer(e, b, "-")) <= KSC$near_bound, na.rm = TRUE)) }, NA)
  c1[, c("stratum_set", "arm", "rate_set", "unit_set", "split_by", "level", "form", "ratio", "scale", "median", "lo", "hi", "t", "n_base", "word", "end_near_bound")]   # L2D-S6 change: the column is stratum_set
# L2D-S4 change (end)
}

# L2D-S6 change (begin; replaces lines 415-460 of the original: Row U for each new form, on the common set, and the same for U2 beside; the pair set beside)
# The planned fits of a reading and form: the stratum set, the arm, the rate set and, for a split by group, the group.
kn_l2d_reading_fits <- function(fits, rd, f) {
  col <- paste0("in_", rd$set)
  fx <- fits[fits$variant == KSC$variant_of[[f]] & fits$arm == rd$arm & (if (col %in% names(fits)) fits[[col]] %in% TRUE else FALSE) & fits$rate_id %in% KSC$rate_sets[[rd$rate_set]], , drop = FALSE]
  if (identical(rd$split_by, "group")) fx <- fx[fx$group == rd$level, , drop = FALSE]
  fx
}
# Row U for the readings of KSC$readings, per new form (and for U2 beside), each in force and strict (r3 6.4), on the common set and on the form's pair set (beside). `cell`: the cell table; `fits`: one
# row per planned fit with the stratum flags, group, rate_id, arm, variant, file_state; `U`: the units table (for n_lost_other_form and the loss shares, read beside the row and never changing it).
# Row `fail` is counted on the planned fits of the form's own variant, never on the common set. The main row of each new form is the reading `main`, rule `in force`, unit set `common`.
kn_l2d_rows_table <- function(cell, fits, U = NULL) {
  out <- list()
  for (r in seq_len(nrow(KSC$readings))) for (f in c(KSC$forms_row, "U2")) for (us in c("common", "pair")) {
    rd <- KSC$readings[r, ]
    main <- cell[cell$stratum_set == rd$set & cell$arm == rd$arm & cell$rate_set == rd$rate_set & cell$unit_set == us & cell$split_by == rd$split_by & cell$level == rd$level & cell$form == f, , drop = FALSE]
    g <- function(me) { x <- main[main$measure == me, , drop = FALSE]; if (nrow(x)) x[1L, ] else NULL }
    cu <- g("Cu"); ci <- g("Ci")
    wc <- function(x, t) if (is.null(x)) "open" else kn_l2d_word(x$median, x$lo, x$hi, x$n_base, t)
    fx <- kn_l2d_reading_fits(fits, rd, f)
    n_plan <- nrow(fx); n_err <- sum(fx$file_state == "error"); n_fin <- sum(fx$file_state == "failed_final"); n_nc <- sum(fx$file_state %in% c("started", "absent"))
    share <- if (n_plan) (n_err + n_fin) / n_plan else NA_real_
    n_os <- if (is.null(cu)) 0L else cu$n_units
    ci_m <- if (is.null(ci)) NA_real_ else ci$median; ci_l <- if (is.null(ci)) NA_real_ else ci$lo; ci_h <- if (is.null(ci)) NA_real_ else ci$hi
    lost_other <- NA_integer_; pls <- NA_real_; cls <- NA_real_
    if (!is.null(U)) {
      col <- paste0("in_", rd$set)
      ux <- U[U$arm == rd$arm & (if (col %in% names(U)) U[[col]] %in% c(TRUE, "TRUE") else FALSE) & U$rate_id %in% KSC$rate_sets[[rd$rate_set]], , drop = FALSE]
      if (identical(rd$split_by, "group")) ux <- ux[ux$group == rd$level, , drop = FALSE]
      uf <- ux[ux$form == f & ux$has_value %in% c(TRUE, "TRUE"), , drop = FALSE]; u0 <- ux[ux$form == "U0" & ux$has_value %in% c(TRUE, "TRUE"), , drop = FALSE]
      lost_other <- sum(!(uf$in_common %in% c(TRUE, "TRUE")))                                      # units the form has a value at that the common set loses only because another form has none
      if (nrow(uf)) cls <- mean(!(uf$in_common %in% c(TRUE, "TRUE")))
      if (nrow(u0) && f != "U0") { fu0 <- ux[ux$form == f, , drop = FALSE]; pls <- mean(!(fu0$in_pair[match(paste(u0$dataset_id, u0$major, u0$chrom), paste(fu0$dataset_id, fu0$major, fu0$chrom))] %in% c(TRUE, "TRUE"))) }
    }
    for (rule in c("in force", "strict")) {
      rw <- kn_l2d_row(f, share, if (is.null(cu)) NA_integer_ else cu$n_base, if (is.null(ci)) NA_integer_ else ci$n_base, n_os, wc(cu, KSC$t_u), wc(ci, KSC$t_i), ci_m, ci_l, ci_h, rule = rule, n_not_complete = n_nc)
      out[[length(out) + 1L]] <- data.frame(reading = rd$reading, form = f, rule = rule, unit_set = us, stratum_set = rd$set, arm = rd$arm, rate_set = rd$rate_set, split_by = rd$split_by, level = rd$level,
                                            n_planned = n_plan, n_error_recorded = n_err, n_failed_final = n_fin, n_not_complete = n_nc, share_failed = share,
                                            n_base_Cu = if (is.null(cu)) NA_integer_ else cu$n_base, n_base_Ci = if (is.null(ci)) NA_integer_ else ci$n_base, n_one_sided = n_os,
                                            word_Cu = wc(cu, KSC$t_u), word_Ci = wc(ci, KSC$t_i), row = rw$row, open_kind = rw$open_kind, sentence = rw$sentence,
                                            n_lost_other_form = lost_other, common_loss_share = cls, pair_loss_share = pls, pair_loss_above_5pct = is.finite(pls) && pls > KSC$pair_loss_flag,
                                            main = startsWith(rd$reading, "main") && identical(rule, "in force") && identical(us, "common") && f %in% KSC$forms_row, level_id = rd$level_id, stringsAsFactors = FALSE)   # L2D-CPL change
    }
  }
  do.call(rbind, out)
}
# L2D-S6 change (end)

# ---- 5. Health, counts, M7 and package D (7.5, 7.4, 7.7) -----------------------------------------------------------------------------------------
# L2D-S6 change (begin; replaces lines 462-537 of the original)
# `fits`: one row per planned fit (14.2). Health of the fits by cell, form and variant. The share of fits ended in error counts a recorded status `error` and a final failure with no
# completed record (file_state failed_final); the two are also given apart. Fits not yet complete (started, absent) are counted apart.
kn_l2d_health <- function(fits) {
  rows <- list()
  q <- function(x) { x <- x[is.finite(x)]; if (length(x)) stats::quantile(x, c(0.25, 0.5, 0.75), names = FALSE) else rep(NA_real_, 3L) }
  for (cd in KSC$cells) for (f in KSC$forms_new) {
    col <- paste0("in_", cd$set); if (!(col %in% names(fits))) next
    x <- fits[fits$variant == KSC$variant_of[[f]] & fits[[col]] %in% TRUE & fits$arm == cd$arm & fits$rate_id %in% cd$rates, , drop = FALSE]
    if (!nrow(x)) next
    ok <- x[x$file_state == "ok", , drop = FALSE]
    qt <- q(log(ok$scale_trend)); qd <- q(log(ok$scale_dosage)); qs <- q(log(ok$scale_step)); qr <- q(log(ok$scale_residual)); qg <- q(ok$outer_gradient_max); qT <- q(ok$total)
    rows[[length(rows) + 1L]] <- data.frame(stratum_set = cd$set, arm = cd$arm, rate_set = cd$rate_set, form = f, n_planned = nrow(x), n_ok = sum(x$file_state == "ok"), n_error_recorded = sum(x$file_state == "error"),
      n_failed_final = sum(x$file_state == "failed_final"), n_not_complete = sum(x$file_state %in% c("started", "absent")),
      share_error = (sum(x$file_state == "error") + sum(x$file_state == "failed_final")) / nrow(x),
      n_conv0 = sum(ok$convergence %in% 0L), n_conv_other = sum(!(ok$convergence %in% 0L)), n_restart = sum(ok$restart %in% TRUE),
      n_post_error = sum(!is.na(ok$post_error) & nzchar(ok$post_error)), n_structure_failed = sum(ok$structure_ok %in% FALSE),
      outer_gradient_max_q25 = qg[1L], outer_gradient_max_median = qg[2L], outer_gradient_max_q75 = qg[3L],
      log_scale_trend_q25 = qt[1L], log_scale_trend_median = qt[2L], log_scale_trend_q75 = qt[3L],
      log_scale_dosage_median = qd[2L], log_scale_step_median = qs[2L], total_q25 = qT[1L], total_median = qT[2L], total_q75 = qT[3L],
      log_scale_residual_q25 = qr[1L], log_scale_residual_median = qr[2L], log_scale_residual_q75 = qr[3L],
      n_resid_at_bound = sum(ok$resid_at_bound %in% TRUE),
      n_optimiser_messages = length(unique(stats::na.omit(ok$optimiser_message))), optimiser_message_top = if (any(!is.na(ok$optimiser_message))) names(sort(table(ok$optimiser_message), decreasing = TRUE))[1L] else NA_character_,
      median_t_fit_ratio = stats::median((ok$t_fit / ok$stored_seconds)[is.finite(ok$t_fit / ok$stored_seconds)]),
      median_peak_memory_ratio = stats::median((ok$peak_memory / ok$stored_peak_memory)[is.finite(ok$peak_memory / ok$stored_peak_memory)]), stringsAsFactors = FALSE)
  }
  kn_l2d_bind(rows)
}
# Counts: planned fits by cell and form; units by class and set; units not in the common set, by reason (14.1 row 2).
kn_l2d_counts <- function(fits, U) {
  rows <- list(); add <- function(...) rows[[length(rows) + 1L]] <<- data.frame(..., stringsAsFactors = FALSE)
  for (cd in KSC$cells) {
    col <- paste0("in_", cd$set)
    for (f in KSC$forms) {
      if (!is.null(fits) && col %in% names(fits) && f != "U0") {
        x <- fits[fits$variant == KSC$variant_of[[f]] & fits[[col]] %in% TRUE & fits$arm == cd$arm & fits$rate_id %in% cd$rates, , drop = FALSE]
        if (nrow(x)) add(item = "planned_fits", stratum_set = cd$set, arm = cd$arm, rate_set = cd$rate_set, form = f, level = "all", value = nrow(x))
      }
      if (is.null(U) || !(col %in% names(U))) next
      x <- U[U$arm == cd$arm & U$form == f & U[[col]] %in% c(TRUE, "TRUE") & U$rate_id %in% cd$rates, , drop = FALSE]
      if (!nrow(x)) next
      add(item = "units", stratum_set = cd$set, arm = cd$arm, rate_set = cd$rate_set, form = f, level = "all", value = nrow(x))
      add(item = "units_with_value", stratum_set = cd$set, arm = cd$arm, rate_set = cd$rate_set, form = f, level = "all", value = sum(x$has_value %in% c(TRUE, "TRUE")))
      add(item = "units_dropped_no_value", stratum_set = cd$set, arm = cd$arm, rate_set = cd$rate_set, form = f, level = "all", value = sum(!(x$has_value %in% c(TRUE, "TRUE"))))
      add(item = "units_in_common", stratum_set = cd$set, arm = cd$arm, rate_set = cd$rate_set, form = f, level = "all", value = sum(x$in_common %in% c(TRUE, "TRUE")))
      add(item = "units_lost_only_because_another_form_has_none", stratum_set = cd$set, arm = cd$arm, rate_set = cd$rate_set, form = f, level = "all",
          value = sum(x$has_value %in% c(TRUE, "TRUE") & !(x$in_common %in% c(TRUE, "TRUE"))))
      if (f != "U0") add(item = "units_in_pair", stratum_set = cd$set, arm = cd$arm, rate_set = cd$rate_set, form = f, level = "all", value = sum(x$in_pair %in% c(TRUE, "TRUE")))
      for (k in c("both", "gain_only", "loss_only", "none")) add(item = "units_class", stratum_set = cd$set, arm = cd$arm, rate_set = cd$rate_set, form = f, level = k, value = sum(x$class_p == k & x$in_common %in% c(TRUE, "TRUE")))
      if (f == "U0") for (rs in sort(unique(x$pair_reason[!(x$pair_reason %in% "in_common")]), method = "radix")) add(item = "units_not_in_common", stratum_set = cd$set, arm = cd$arm, rate_set = cd$rate_set, form = f, level = rs, value = sum(x$pair_reason %in% rs))
    }
  }
  kn_l2d_bind(rows)
}
# M7 by form: the shares wrongly low among karyotypes that appear later (stage 1's candidate rows), by class. `later`: rows of l2d_later() with form, arm and group, rate_id and the stratum flags.
kn_l2d_m7_summary <- function(later) {
  if (is.null(later) || !nrow(later)) return(NULL)
  rows <- list()
  for (cd in KSC$cells) for (f in KSC$forms) {
    col <- paste0("in_", cd$set); if (!(col %in% names(later))) next
    x <- later[later$arm == cd$arm & later$form == f & later[[col]] %in% c(TRUE, "TRUE") & later$rate_id %in% cd$rates, , drop = FALSE]
    if (!nrow(x)) next
    for (k in c("all", "both", "gain_only", "loss_only", "none", "not_unit")) {
      i <- which(k == "all" | x$class == k)
      if (!length(i) && k != "all") next
      sh <- function(col) { v <- x[[col]][i]; v <- v[!is.na(v)]; if (length(v)) mean(v) else NA_real_ }
      rows[[length(rows) + 1L]] <- data.frame(stratum_set = cd$set, arm = cd$arm, rate_set = cd$rate_set, form = f, class = k, n = length(i), share_low_A0 = sh("low_A0"), share_low_A1 = sh("low_A1"),
                                              share_low_A0n = sh("low_A0n"), share_low_A1n = sh("low_A1n"), stringsAsFactors = FALSE)
    }
  }
  kn_l2d_bind(rows)
}
# L2D-S6 change (end)

# L2D-S6 change (begin; replaces lines 538-664 of the original: package D's measures for each form against U0 and the forms against each other; the sign words)
# Package D: pairs of each form against U0 and of the forms against each other, for every score of km_fit_measures, by km_pair(); cells by km_cell(); and R_d (the pooled error ratio).
# `ds`: one row per fit with dataset_id, base_id, arm, form, status, truth_valid, group, rate_id and the score columns; `meta`: one row per (data set, arm) with the stratum flags and the generator.
KSC_NOT_SCORES <- c("dataset_id", "base_id", "arm", "form", "status", "truth_valid", "theta", "group", "rate_id", "fit_id", "in_pilot", "generator")
KSC_PAIRS_D <- c(lapply(KSC$vs_u0, function(f) c(f, "U0")), KSC$direct)
# The data-set pool of R_d for d = 0, 1, 2 for the pair (f, g): truth valid, both fits `ok`, rmse_d finite under both forms. n_nodes_d must be equal under the two forms on every data set (a difference is a defect, S-6d).
kn_l2d_rd_datasets <- function(ds, f, g) {
  xf <- ds[ds$form == f, , drop = FALSE]; xg <- ds[ds$form == g, , drop = FALSE]
  key <- function(x) paste(x$dataset_id, x$arm, sep = "\r")
  m <- match(key(xf), key(xg)); keep <- !is.na(m)
  xf <- xf[keep, , drop = FALSE]; xg <- xg[m[keep], , drop = FALSE]
  if (!nrow(xf)) return(NULL)
  ok <- (xf$truth_valid %in% TRUE) & (xg$truth_valid %in% TRUE) & (xf$status %in% "ok") & (xg$status %in% "ok")
  out <- list()
  for (d in 0:2) {
    ng <- xg[[paste0("n_nodes_d", d)]]; nf <- xf[[paste0("n_nodes_d", d)]]; rg <- xg[[paste0("rmse_d", d)]]; rf <- xf[[paste0("rmse_d", d)]]
    if (is.null(ng) || is.null(rg)) next
    bad <- is.finite(ng) & is.finite(nf) & ng != nf
    if (any(bad)) l2d_defect(sprintf("stop S-6d: n_nodes_d%d differs between %s and %s on %s (the pooling of R_d is not valid)", d, g, f, xf$dataset_id[bad][1L]))
    inp <- ok & is.finite(rg) & is.finite(rf) & is.finite(nf)
    out[[length(out) + 1L]] <- data.frame(dataset_id = xf$dataset_id, arm = xf$arm, base_id = as.character(xf$base_id), group = xf$group, rate_id = xf$rate_id, d = d, in_pool = inp,
                                         n = nf, s2 = nf * rf^2, s0 = nf * rg^2, stringsAsFactors = FALSE)
  }
  kn_l2d_bind(out)
}
# The values of R_d by base: sqrt(sum n * rmse(f)^2 / sum n * rmse(g)^2) over the data sets of a base. A base has a value with at least 20 karyotypes from at least 3 data sets and a positive denominator.
kn_l2d_rd_bases <- function(base_id, ds, n, s2, s0) {
  if (!length(base_id)) return(NULL)
  S <- rowsum(cbind(n = n, s2 = s2, s0 = s0), base_id, reorder = TRUE)
  nds <- tapply(ds, base_id, function(z) length(unique(z)))[rownames(S)]
  keep <- S[, "n"] >= KSC$rd_min_nodes & as.integer(nds) >= KSC$rd_min_ds & is.finite(S[, "s0"]) & S[, "s0"] > 0
  if (!any(keep)) return(NULL)
  data.frame(base_id = rownames(S)[keep], value = sqrt(S[keep, "s2"] / S[keep, "s0"]), n_sides = as.integer(S[keep, "n"]), n_units = as.integer(S[keep, "n"]), n_datasets = as.integer(nds[keep]), stringsAsFactors = FALSE)
}
kn_l2d_d_tables <- function(ds, meta, progress = NULL) {
  score_cols <- setdiff(names(ds), KSC_NOT_SCORES)
  score_cols <- score_cols[vapply(ds[score_cols], is.numeric, NA)]
  pairs <- list(); cells <- list(); bases <- list()
  for (arm in sort(unique(ds$arm), method = "radix")) {
    x <- ds[ds$arm == arm, , drop = FALSE]
    st <- data.frame(dataset_id = x$dataset_id, base_id = x$base_id, variant = x$form, status = x$status, truth_valid = x$truth_valid, x[score_cols], stringsAsFactors = FALSE)
    one <- x[!duplicated(x$dataset_id), , drop = FALSE]
    mm <- meta[meta$arm == arm, , drop = FALSE]; mi <- match(one$dataset_id, mm$dataset_id)
    info <- data.frame(dataset_id = one$dataset_id, group = one$group, rate_id = one$rate_id, generator = mm$generator[mi], stringsAsFactors = FALSE)
    for (s in names(KSC$strata)) info[[paste0("in_", s)]] <- mm[[paste0("in_", s)]][mi] %in% c(TRUE, "TRUE")
    P <- list()
    for (pr in KSC_PAIRS_D) {
      f <- pr[1L]; g <- pr[2L]; pk <- if (g == "U0") f else paste(f, g, sep = ":")
      for (sc in score_cols) {
        d <- km_pair(st, f, g, sc, "difference"); if (!nrow(d)) next
        gn <- if (grepl("^(rmse|edge_rmse)_d[0-9]$", sc)) km_pair(st, f, g, sc, "rmse_gain") else NULL
        p <- data.frame(dataset_id = d$dataset_id, base_id = d$base_id, arm = arm, form = pk, score = sc, value = d$value_a, value_ref = d$value_b, diff = d$paired,
                        gain = if (is.null(gn)) NA_real_ else gn$paired[match(d$dataset_id, gn$dataset_id)], evaluable = d$evaluable, reason = d$reason, stringsAsFactors = FALSE)
        P[[paste(pk, sc)]] <- p; pairs[[length(pairs) + 1L]] <- p
      }
    }
    rdd <- stats::setNames(lapply(KSC_PAIRS_D, function(pr) kn_l2d_rd_datasets(ds, pr[1L], pr[2L])), vapply(KSC_PAIRS_D, function(pr) if (pr[2L] == "U0") pr[1L] else paste(pr, collapse = ":"), ""))
    for (cd in KSC$cells[vapply(KSC$cells, function(a) a$arm == arm, NA)]) {
      col <- paste0("in_", cd$set); if (!(col %in% names(info))) next
      splits <- list(list(split = "none", level = "all", ok = rep(TRUE, nrow(info))))
      if (any(vapply(KSC$cells[KSC$split_cells], function(z) identical(z, cd), NA))) {   # L2D-CPL change
        for (l in KSC$groups) splits[[length(splits) + 1L]] <- list(split = "group", level = l, ok = info$group %in% l)
        for (l in KSC$generators) splits[[length(splits) + 1L]] <- list(split = "generator", level = l, ok = info$generator %in% l)
      }
      for (sp in splits) {
        inset <- info$dataset_id[info[[col]] & info$rate_id %in% cd$rates & sp$ok]
        if (!length(inset)) next
        add <- function(form, measure, bv, rule = "km") {
          key <- kn_l2d_cell_key(cd$set, arm, cd$rate_set, "datasets", sp$split, sp$level, form, measure)
          nd <- if (is.null(bv)) 0L else sum(bv$n_datasets)         # the count of a cell is its data sets (the base values carry theirs), not its bases
          id <- data.frame(stratum_set = cd$set, arm = arm, rate_set = cd$rate_set, unit_set = "datasets", split_by = sp$split, level = sp$level, form = form, measure = measure, stringsAsFactors = FALSE)
          if (identical(rule, "cu")) {                              # R_d: interval and flags as Cu (kn_l2d_cell_stat); exactly five bases give the smallest and the largest value
            cs <- if (is.null(bv)) kn_l2d_cell_stat(character(0), numeric(0), key) else kn_l2d_cell_stat(bv$base_id, bv$value, key)
            row <- data.frame(n_base = cs$n_base, n_base_lt10 = cs$n_base_lt10, n_units = nd, n_datasets = nd, median = cs$median, lo = cs$lo, hi = cs$hi, pooled = NA_real_, status = cs$status, key = cs$key, seed = cs$seed, stringsAsFactors = FALSE)
          } else {
            cl <- if (is.null(bv)) km_cell(character(0), numeric(0), key) else km_cell(bv$base_id, bv$value, key)
            row <- data.frame(n_base = cl$n_base, n_base_lt10 = cl$few & cl$n_base >= 5L, n_units = nd, n_datasets = nd, median = cl$median, lo = cl$ci_low, hi = cl$ci_high,
                              pooled = NA_real_, status = if (cl$n_base >= 5L) "ok" else "insufficient", key = key, seed = km_seed(key), stringsAsFactors = FALSE)
          }
          cells[[length(cells) + 1L]] <<- cbind(id, row)
          if (!is.null(bv) && nrow(bv)) bases[[length(bases) + 1L]] <<- cbind(id, base_id = bv$base_id, value = bv$value, n_sides = NA_integer_, n_units = bv$n_datasets, n_datasets = bv$n_datasets, stringsAsFactors = FALSE)
        }
        for (nm in names(P)) {
          p <- P[[nm]]; pk <- p$form[1L]; sc <- p$score[1L]
          for (what in if (grepl("^(rmse|edge_rmse)_d[0-9]$", sc)) c("diff", "gain") else "diff") {
            sel <- p$dataset_id %in% inset & p$evaluable & is.finite(p[[what]])
            lm <- if (any(sel)) km_landscape_means(p$base_id[sel], p[[what]][sel]) else NULL
            add(pk, if (what == "diff") paste0("D:", sc) else paste0("G:", sc), if (is.null(lm) || !nrow(lm)) NULL else data.frame(base_id = lm$base_id, value = lm$value, n_datasets = lm$n_datasets, stringsAsFactors = FALSE))
          }
        }
        for (pk in names(rdd)) if (!is.null(rdd[[pk]])) for (d in 0:2) {
          r <- rdd[[pk]][rdd[[pk]]$arm == arm & rdd[[pk]]$d == d & rdd[[pk]]$in_pool & rdd[[pk]]$dataset_id %in% inset, , drop = FALSE]
          add(pk, paste0("R_d", d), kn_l2d_rd_bases(r$base_id, r$dataset_id, r$n, r$s2, r$s0), "cu")
        }
      }
      if (!is.null(progress)) progress(paste(cd$set, arm, cd$rate_set))
    }
  }
  list(pairs = kn_l2d_bind(pairs), cell = kn_l2d_bind(cells), base = kn_l2d_bind(bases))
}
# Package D's sign words (no band, no tolerance). R_d: `higher` when lo > 1, `lower` when hi < 1; the paired differences: about 0. Fewer than 5 bases: `too little to tell`.
KSC_SIGN_SCORES <- c("r_large_all", "r_large_obs", "r_large_unobs", "r_large_event", "r_small", "det_auc", paste0("rmse_d", 0:2), paste0("spearman_d", 0:2), paste0("coverage95_d", 0:2))
kn_l2d_sign_word <- function(median, lo, hi, n_base, about) {
  if (!is.finite(n_base) || n_base < KSC$min_base_cell || !all(is.finite(c(median, lo, hi)))) return("too little to tell")
  if (lo > about) "higher" else if (hi < about) "lower" else "no difference shown"
}
kn_l2d_sign_better <- function(score) {
  if (grepl("^R_d", score)) "lower" else if (grepl("^(r_large_|det_auc|spearman_d)", score)) "higher" else if (grepl("^(r_small|rmse_d)", score)) "lower" else if (grepl("^coverage95_d", score)) "near 0.95" else NA_character_
}
kn_l2d_sign_table <- function(cell) {
  out <- list()
  keys <- c(KSC$vs_u0, vapply(KSC$direct, paste, "", collapse = ":"))
  for (r in seq_len(nrow(KSC$readings))) {
    rd <- KSC$readings[r, ]
    x <- cell[cell$stratum_set == rd$set & cell$arm == rd$arm & cell$rate_set == rd$rate_set & cell$unit_set == "datasets" & cell$split_by == rd$split_by & cell$level == rd$level, , drop = FALSE]
    for (fk in keys) for (me in c(paste0("R_d", 0:2), paste0("D:", KSC_SIGN_SCORES))) {
      y <- x[x$measure == me & x$form == fk, , drop = FALSE]; if (!nrow(y)) next
      sc <- sub("^D:", "", me); about <- if (grepl("^R_d", me)) 1 else 0
      out[[length(out) + 1L]] <- data.frame(reading = rd$reading, form = fk, stratum_set = rd$set, arm = rd$arm, rate_set = rd$rate_set, split_by = rd$split_by, level = rd$level, score = sc, n_base = y$n_base[1L],
                                            median = y$median[1L], lo = y$lo[1L], hi = y$hi[1L], about = about, word = kn_l2d_sign_word(y$median[1L], y$lo[1L], y$hi[1L], y$n_base[1L], about), better_is = kn_l2d_sign_better(sc), stringsAsFactors = FALSE)
    }
  }
  kn_l2d_bind(out)
}
# L2D-S6 change (end)

# ---- 5b. The share of U4: R, the displacement, the flags per cell (r3 6.4; note 8.4) ---------------------------------------------------------------   # L2D-S6 change (S1)
# L2D-S6 change (begin; added)
# U4a and U4b of one data set and arm side by side. `fits`: the fits table (columns form, setting, file_state, total, share, flag, flag_kind, pi_ref, pi_ref_in, dataset_id, base_id, arm, group, rate_id, in_* flags,
# n_both, n_split_pairs).
kn_l2d_s6_u4_pairs <- function(fits) {
  a <- fits[fits$form %in% "U4" & fits$setting %in% "U4a" & fits$file_state %in% "ok", , drop = FALSE]
  b <- fits[fits$form %in% "U4" & fits$setting %in% "U4b" & fits$file_state %in% "ok", , drop = FALSE]
  if (!nrow(a) || !nrow(b)) return(NULL)
  m <- match(paste(a$dataset_id, a$arm), paste(b$dataset_id, b$arm)); keep <- !is.na(m)
  a <- a[keep, , drop = FALSE]; b <- b[m[keep], , drop = FALSE]
  P <- data.frame(dataset_id = a$dataset_id, base_id = as.character(a$base_id), arm = a$arm, group = a$group, rate_id = a$rate_id, n_both = a$n_both, n_split_pairs = a$n_split_pairs,
                  share_a = a$share, share_b = b$share, flag_a = a$flag, flag_b = b$flag, kind_a = a$flag_kind, kind_b = b$flag_kind, ref_a = a$pi_ref, ref_b = b$pi_ref,
                  ref_in_a = a$pi_ref_in, ref_in_b = b$pi_ref_in, total_a = a$total, total_b = b$total, stringsAsFactors = FALSE)
  for (s in names(KSC$strata)) { col <- paste0("in_", s); P[[col]] <- if (col %in% names(a)) a[[col]] %in% c(TRUE, "TRUE") else FALSE }
  P
}
# R, the share of the silent-data gap that remains (r3 6.4), per base: the sum of g over its data sets divided by the sum of g0, g = pi-hat(U4a) - pi-hat(U4b), g0 = pi0(U4a) - pi0(U4b), each at its own
# fitted total and flag. A base has a value with at least 3 data sets and a mean g0 of at least 0.1. `saddle`: "out" (the main reading) leaves out the fits of kind `saddle`; "in" puts each of them on
# the side of 1/2 (of its saddle for U4b) on which its pi-hat lies (pi_ref_in). Fits flagged `edge` of kind threshold, and `bound`, are left out in both. Returns data.frame(base_id, value, n_datasets, mean_g0)
# or NULL; kn_l2d_s6_R_left_out() gives the counts of the data sets left out by reason.
kn_l2d_s6_R_usable <- function(P, saddle) {
  usable <- function(flag, kind) flag %in% c("one", "upper", "lower") | (saddle == "in" & flag %in% "edge" & kind %in% "saddle")
  ra <- if (saddle == "in") P$ref_in_a else P$ref_a; rb <- if (saddle == "in") P$ref_in_b else P$ref_b
  list(ok = usable(P$flag_a, P$kind_a) & usable(P$flag_b, P$kind_b) & is.finite(ra) & is.finite(rb), ra = ra, rb = rb)
}
# The data sets left out of R, by reason (counts written beside R): `bound`, `edge_threshold`, `saddle_left_out` (the main reading only) and `used`.
kn_l2d_s6_R_left_out <- function(P, saddle = c("out", "in")) {
  saddle <- match.arg(saddle)
  u <- kn_l2d_s6_R_usable(P, saddle)
  c(bound = sum(P$flag_a %in% "bound" | P$flag_b %in% "bound"), edge_threshold = sum((P$flag_a %in% "edge" & P$kind_a %in% "threshold") | (P$flag_b %in% "edge" & P$kind_b %in% "threshold")),
    saddle_left_out = if (saddle == "out") sum((P$flag_a %in% "edge" & P$kind_a %in% "saddle") | (P$flag_b %in% "edge" & P$kind_b %in% "saddle")) else 0L, used = sum(u$ok))
}
kn_l2d_s6_R_bases <- function(P, saddle = c("out", "in")) {
  saddle <- match.arg(saddle)
  if (is.null(P) || !nrow(P)) return(NULL)
  u <- kn_l2d_s6_R_usable(P, saddle); ok <- u$ok
  if (!any(ok)) return(NULL)
  d <- data.frame(base_id = P$base_id[ok], g = (P$share_a - P$share_b)[ok], g0 = (u$ra - u$rb)[ok], ds = P$dataset_id[ok], stringsAsFactors = FALSE)
  by <- split(d, d$base_id)
  out <- do.call(rbind, lapply(names(by), function(b) { x <- by[[b]]
    if (length(unique(x$ds)) < KSC$r_min_ds || !(mean(x$g0) >= KSC$r_min_g0)) return(NULL)
    data.frame(base_id = b, value = sum(x$g) / sum(x$g0), n_datasets = length(unique(x$ds)), mean_g0 = mean(x$g0), stringsAsFactors = FALSE) }))
  out
}
# The table of 14.2 `l2d_s6_share.tsv`: per cell (stratum set, arm, rate set) the counts of fits per flag, kind and setting; R with its interval and `n_base`, and within each flag of U4a; the median
# displacement per setting, in thirds of n_both; r2's plain gap G and G / 0.4; the share of `upper` among the fits on a branch; every R and displacement twice, without (`saddle` = out) and with (in)
# the fits of kind `saddle`. Long format: one row per item.
kn_l2d_s6_share_table <- function(fits) {
  if (is.null(fits) || !any(fits$form %in% "U4")) return(NULL)
  rows <- list(); add <- function(...) rows[[length(rows) + 1L]] <<- data.frame(..., stringsAsFactors = FALSE)
  P <- kn_l2d_s6_u4_pairs(fits)
  for (cd in KSC$cells) {
    col <- paste0("in_", cd$set); if (!(col %in% names(fits))) next
    ids <- list(set = cd$set, arm = cd$arm, rate_set = cd$rate_set)
    fx <- fits[fits$form %in% "U4" & fits$arm == cd$arm & fits[[col]] %in% TRUE & fits$rate_id %in% cd$rates & fits$file_state %in% "ok", , drop = FALSE]
    if (!nrow(fx)) next
    for (st in c("U4a", "U4b")) {
      x <- fx[fx$setting == st, , drop = FALSE]
      for (fl in sort(unique(x$flag))) for (kd in sort(unique(c(NA, x$flag_kind[x$flag == fl])), na.last = TRUE)) {
        n <- sum(x$flag == fl & (if (is.na(kd)) is.na(x$flag_kind) else x$flag_kind %in% kd)); if (n) add(stratum_set = cd$set, arm = cd$arm, rate_set = cd$rate_set, saddle = "all", item = "n_fits", setting = st, level = paste(fl, kd, sep = ":"), value = n, lo = NA_real_, hi = NA_real_, n_base = NA_integer_)
      }
      for (sv in c("out", "in")) {
        dsp <- if (sv == "in") x$displacement_in else x$displacement
        ok <- is.finite(dsp) & (sv == "in" | !(x$flag %in% "edge" & x$flag_kind %in% "saddle"))
        if (any(ok)) {
          bm <- tapply(dsp[ok], as.character(x$base_id)[ok], stats::median); key <- kn_l2d_cell_key(cd$set, cd$arm, cd$rate_set, "datasets", paste0("saddle_", sv), "all", st, "displacement")
          cs <- kn_l2d_cell_stat(names(bm), as.numeric(bm), key)
          add(stratum_set = cd$set, arm = cd$arm, rate_set = cd$rate_set, saddle = sv, item = "displacement_median", setting = st, level = "all", value = cs$median, lo = cs$lo, hi = cs$hi, n_base = cs$n_base)
        }
      }
      # L2D-S6 fix1 (begin; S3 of the audit 6.5: the median displacement per setting in thirds of the data sets by their count of units with both sides informed, as r3 6.4 and note 14.2 ask)
      if (nrow(x) >= 3L) {
        q <- stats::quantile(x$n_both, c(1, 2) / 3, na.rm = TRUE, names = FALSE); th <- ifelse(x$n_both <= q[1L], "low", ifelse(x$n_both <= q[2L], "middle", "high"))
        for (sv in c("out", "in")) for (t in c("low", "middle", "high")) {
          dsp <- if (sv == "in") x$displacement_in else x$displacement
          ok <- is.finite(dsp) & th == t & (sv == "in" | !(x$flag %in% "edge" & x$flag_kind %in% "saddle"))
          if (!any(ok)) next
          bm <- tapply(dsp[ok], as.character(x$base_id)[ok], stats::median); key <- kn_l2d_cell_key(cd$set, cd$arm, cd$rate_set, "datasets", paste0("saddle_", sv), paste0("n_both_", t), st, "displacement")
          cs <- kn_l2d_cell_stat(names(bm), as.numeric(bm), key)
          add(stratum_set = cd$set, arm = cd$arm, rate_set = cd$rate_set, saddle = sv, item = "displacement_median_in_thirds_of_n_both", setting = st, level = t, value = cs$median, lo = cs$lo, hi = cs$hi, n_base = cs$n_base)
        }
      }
      # L2D-S6 fix1 (end)
      onb <- x$flag %in% c("upper", "lower"); if (any(onb)) add(stratum_set = cd$set, arm = cd$arm, rate_set = cd$rate_set, saddle = "all", item = "share_upper_among_branch", setting = st, level = "all", value = mean(x$flag[onb] == "upper"), lo = NA_real_, hi = NA_real_, n_base = NA_integer_)
    }
    if (!is.null(P)) {
      Pc <- P[P$arm == cd$arm & P[[col]] & P$rate_id %in% cd$rates, , drop = FALSE]
      for (sv in c("out", "in")) {
        rb <- kn_l2d_s6_R_bases(Pc, sv)
        key <- kn_l2d_cell_key(cd$set, cd$arm, cd$rate_set, "datasets", paste0("saddle_", sv), "all", "U4", "R")
        cs <- if (is.null(rb)) kn_l2d_cell_stat(character(0), numeric(0), key) else kn_l2d_cell_stat(rb$base_id, rb$value, key)
        lo <- if (nrow(Pc)) kn_l2d_s6_R_left_out(Pc, sv) else NULL
        add(stratum_set = cd$set, arm = cd$arm, rate_set = cd$rate_set, saddle = sv, item = "R", setting = "U4a-U4b", level = "all", value = cs$median, lo = cs$lo, hi = cs$hi, n_base = cs$n_base)
        if (!is.null(lo)) for (nm in names(lo)) add(stratum_set = cd$set, arm = cd$arm, rate_set = cd$rate_set, saddle = sv, item = paste0("datasets_", nm), setting = "U4a-U4b", level = "all", value = lo[[nm]], lo = NA_real_, hi = NA_real_, n_base = NA_integer_)
        for (fl in c("one", "upper", "lower")) {
          Pf <- Pc[Pc$flag_a %in% fl, , drop = FALSE]; rf <- kn_l2d_s6_R_bases(Pf, sv)
          kf <- kn_l2d_cell_key(cd$set, cd$arm, cd$rate_set, "datasets", paste0("saddle_", sv), paste0("U4a_", fl), "U4", "R")
          cf <- if (is.null(rf)) kn_l2d_cell_stat(character(0), numeric(0), kf) else kn_l2d_cell_stat(rf$base_id, rf$value, kf)
          add(stratum_set = cd$set, arm = cd$arm, rate_set = cd$rate_set, saddle = sv, item = "R_within_flag_of_U4a", setting = "U4a-U4b", level = fl, value = cf$median, lo = cf$lo, hi = cf$hi, n_base = cf$n_base)
        }
        if (nrow(Pc) >= 3L) {                                                                  # thirds of the data sets by their count of units with both sides informed
          q <- stats::quantile(Pc$n_both, c(1, 2) / 3, na.rm = TRUE, names = FALSE); th <- ifelse(Pc$n_both <= q[1L], "low", ifelse(Pc$n_both <= q[2L], "middle", "high"))
          for (t in c("low", "middle", "high")) {
            rt <- kn_l2d_s6_R_bases(Pc[th == t, , drop = FALSE], sv); kt <- kn_l2d_cell_key(cd$set, cd$arm, cd$rate_set, "datasets", paste0("saddle_", sv), paste0("n_both_", t), "U4", "R")
            ct <- if (is.null(rt)) kn_l2d_cell_stat(character(0), numeric(0), kt) else kn_l2d_cell_stat(rt$base_id, rt$value, kt)
            add(stratum_set = cd$set, arm = cd$arm, rate_set = cd$rate_set, saddle = sv, item = "R_in_thirds_of_n_both", setting = "U4a-U4b", level = t, value = ct$median, lo = ct$lo, hi = ct$hi, n_base = ct$n_base)
          }
        }
      }
      # r2's plain gap G (the median over bases of the per-base median of pi-hat under U4a minus the same under U4b), for comparison only, and G / 0.4
      if (nrow(Pc)) {
        ga <- tapply(Pc$share_a, Pc$base_id, stats::median); gb <- tapply(Pc$share_b, Pc$base_id, stats::median); G <- stats::median(ga - gb[names(ga)])
        add(stratum_set = cd$set, arm = cd$arm, rate_set = cd$rate_set, saddle = "all", item = "plain_gap_G", setting = "U4a-U4b", level = "all", value = G, lo = NA_real_, hi = NA_real_, n_base = length(ga))
        add(stratum_set = cd$set, arm = cd$arm, rate_set = cd$rate_set, saddle = "all", item = "plain_gap_G_over_0.4", setting = "U4a-U4b", level = "all", value = G / 0.4, lo = NA_real_, hi = NA_real_, n_base = length(ga))
      }
    }
  }
  kn_l2d_bind(rows)
}
# L2D-S6 change (end)

# ---- 5c. The curve of stage C: the five readings of note 14.2 (r3 8.6), M3 after the fits, the predictions of record (13), the mode check of U4 (15.7) ---------------------------------   # L2D-CPL change
# L2D-CPL change (begin; added: everything in this section is new)
# Every function below is a pure function of tables in memory (the base table, the cell table, the words table, the fits table, the axis table); none reads a file. The axis table has columns base_id, level_id, axis (note 14.1: the
# set level, and for `str` the landscape's measured coupling), and optionally pi_add. A base has a slope with a value at 3 or more levels; fewer than 5 bases with a slope: "too little to tell" (r3 8.6 item 2).
KSCC <- list(
  levels = c("str", "m0p50", "m0p25", "p0p00", "p0p25"), twin = "hng",
  label = c(str = "str", m0p50 = "-0.5", m0p25 = "-0.25", p0p00 = "0", p0p25 = "+0.25", hng = "hinge twin"),
  u4_levels = c("str", "m0p50", "m0p25", "p0p00"),                                   # r3 8.6 item 4: the levels at or below 0
  min_bases = 5L, min_levels = 3L, min_ds_level = 3L,
  pred_T = list(oracle = c(0.035, 0.05), default = c(0.02, 0.03)),                    # note 13.2 prediction 2
  pred_levels_needed = 4L,                                                            # note 13.2 prediction 3: met at 4 or more of the 5 levels
  mode = list(n_ds = 18L, stop_lower = 6L, min_reading = 15L)                          # note 15.7: 6 of 18 and 15 of 18 (r3 8.5's shares of 5 of 15 and 12 of 15)
)
# The stratum set of a level: `lv` (event-free), `<lv>_chr` (the event), `hng` (the twin).
kn_l2d_cpl_set_of <- function(level_id, event = FALSE) ifelse(level_id == KSCC$twin, KSCC$twin, paste0(level_id, ifelse(event, "_chr", "")))
# The level id of a stage-C condition id (CPL-J3P4g-<lv>[-chr-x2]); NA for any other id.
kn_l2d_cpl_level_of_condition <- function(condition_id) {
  c <- as.character(condition_id); out <- rep(NA_character_, length(c))
  m <- regmatches(c, regexec("^CPL-J3P4g-(str|m0p50|m0p25|p0p00|p0p25|hng)(-chr-x2)?$", c))
  for (i in seq_along(c)) if (length(m[[i]]) == 3L) out[i] <- m[[i]][2L]
  out
}
# The values of one measure of one form on the main reading of every level: rows (base_id, level_id, value). `sets`: named character (names = level ids, values = stratum sets).
kn_l2d_cpl_vals <- function(base, form, measure, arm, sets, unit_set = "common") {
  x <- base[base$form == form & base$measure == measure & base$arm == arm & base$unit_set == unit_set & base$split_by == "none" & base$level == "all" & base$rate_set == "lit1-3" & base$stratum_set %in% sets, , drop = FALSE]
  data.frame(base_id = as.character(x$base_id), level_id = names(sets)[match(x$stratum_set, sets)], value = x$value, stringsAsFactors = FALSE)
}
# The word of a slope cell (r3 8.6 items 2 and 3): `down` and `up` are the words for an interval wholly below and wholly above 0.
kn_l2d_cpl_slope_word <- function(cs, down = "falls with weaker coupling", up = "rises") {
  if (!is.finite(cs$n_base) || cs$n_base < KSCC$min_bases || !all(is.finite(c(cs$median, cs$lo, cs$hi)))) return("too little to tell")
  if (cs$hi < 0) down else if (cs$lo > 0) up else "no trend shown"
}
# One slope reading: per base the least-squares slope of the (log) values on the axis value, over the levels `levels` at which the base has a value (3 or more); the median over bases with its interval from
# resamples of whole bases (the scorer's own cell statistic, with `key`). Returns a one-row data frame.
kn_l2d_cpl_slope <- function(vals, axis, key, log = FALSE, levels = KSCC$levels, down = "falls with weaker coupling", up = "rises") {
  v <- vals[vals$level_id %in% levels & is.finite(vals$value) & (!log | vals$value > 0), , drop = FALSE]
  if (log) v$value <- log(v$value)
  sl <- kn_cpl_base_slopes(v, axis, KSCC$min_levels)
  cs <- if (nrow(sl)) kn_l2d_cell_stat(sl$base_id, sl$slope, key) else kn_l2d_cell_stat(character(0), numeric(0), key)
  data.frame(n_base = cs$n_base, n_base_lt10 = cs$n_base_lt10, median_slope = cs$median, lo = cs$lo, hi = cs$hi, word = kn_l2d_cpl_slope_word(cs, down, up), key = key, seed = cs$seed, stringsAsFactors = FALSE)
}
# Reading 1 (r3 8.6 item 1): the words along the curve. `w`: data frame with level_id and word (one row per level present); `order`: the levels from the most negative upwards. "Uncoupling pays from level x" only when the
# word is `help` at x and at every level above x; "costs up to level y" only when `cost` at y and at every level below y; the sign of a ratio changes between a and b only when the sign word is `higher` at a and at every
# level below a and `lower` at b and at every level above b. Levels with no word count as `open`.
kn_l2d_cpl_words_along <- function(w, what = "word", order = KSCC$levels) {
  v <- w[[what]][match(order, w$level_id)]; v[is.na(v)] <- "open"
  first_run <- function(target) { k <- which(v != target); if (!length(k)) length(v) else k[1L] - 1L }       # length of the leading run of `target`
  last_run <- function(target) { k <- which(v != target); if (!length(k)) length(v) else length(v) - k[length(k)] }   # length of the trailing run of `target`
  if (what == "word") {
    pays <- if (last_run("help") >= 1L) order[length(v) - last_run("help") + 1L] else NA_character_
    costs <- if (first_run("cost") >= 1L) order[first_run("cost")] else NA_character_
    list(pays_from = pays, costs_up_to = costs)
  } else {
    a <- first_run("higher"); b <- last_run("lower")
    list(change_between = if (a >= 1L && b >= 1L && a + b <= length(v)) c(order[a], order[length(v) - b + 1L]) else NULL)
  }
}
# The sentences of reading 1 for one form and ratio. `form_text`: "uncoupling" for U3 and U2, "the form" for U4a and U4b.
kn_l2d_cpl_sentences <- function(w, ratio, form_text = "uncoupling") {
  wa <- kn_l2d_cpl_words_along(w, "word"); sa <- kn_l2d_cpl_words_along(w, "sign_word")
  lab <- function(l) KSCC$label[[l]]
  s <- character(0)
  s <- c(s, if (!is.na(wa$pays_from)) sprintf("%s pays from level %s (%s: the word is `help` there and at every level above).", tools::toTitleCase(form_text), lab(wa$pays_from), ratio) else sprintf("No level from which %s pays (%s).", form_text, ratio))
  s <- c(s, if (!is.na(wa$costs_up_to)) sprintf("%s costs up to level %s (%s: the word is `cost` there and at every level below).", tools::toTitleCase(form_text), lab(wa$costs_up_to), ratio) else sprintf("No level up to which %s costs (%s).", form_text, ratio))
  s <- c(s, if (!is.null(sa$change_between)) sprintf("The sign of %s changes between level %s and level %s.", ratio, lab(sa$change_between[1L]), lab(sa$change_between[2L])) else sprintf("No change of the sign of %s is shown between two levels.", ratio))
  s
}
# The words of the main reading of every level for forms F, ratios Cu and Ci (scale raw), with the sign word (higher when the interval lies above 1, lower below 1, else no difference shown). `words`: kn_l2d_words_table().
kn_l2d_cpl_curve_words <- function(words, sets, arm = "oracle", forms = c(KSC$vs_u0, vapply(KSC$direct, paste, "", collapse = ":")), unit_set = "common") {
  x <- words[words$arm == arm & words$unit_set == unit_set & words$split_by == "none" & words$level == "all" & words$rate_set == "lit1-3" & words$scale == "raw" & words$stratum_set %in% sets & words$form %in% forms, , drop = FALSE]
  if (!nrow(x)) return(NULL)
  x$level_id <- names(sets)[match(x$stratum_set, sets)]
  x$sign_word <- vapply(seq_len(nrow(x)), function(i) kn_l2d_sign_word(x$median[i], x$lo[i], x$hi[i], x$n_base[i], 1), "")
  x$axis_label <- unname(KSCC$label[x$level_id])
  x[order(x$form, x$ratio, match(x$level_id, c(KSCC$levels, KSCC$twin)), method = "radix"), c("form", "ratio", "level_id", "axis_label", "arm", "stratum_set", "n_base", "median", "lo", "hi", "word", "sign_word", "t", "end_near_bound")]
}
# Reading 1's sentences for every form and ratio of a words table made by kn_l2d_cpl_curve_words().
kn_l2d_cpl_curve_sentences <- function(cw) {
  if (is.null(cw)) return(NULL)
  out <- list()
  for (f in unique(cw$form)) for (r in c("Cu", "Ci")) {
    w <- cw[cw$form == f & cw$ratio == r & cw$level_id %in% KSCC$levels, , drop = FALSE]; if (!nrow(w)) next
    ft <- if (grepl("^U4", sub(":.*$", "", f))) "the form" else "uncoupling"
    out[[length(out) + 1L]] <- data.frame(form = f, ratio = r, sentence = kn_l2d_cpl_sentences(w, r, ft), stringsAsFactors = FALSE)
  }
  kn_l2d_bind(out)
}
# Reading 2 (item 2): the trend within base of log Cu and log Ci on the axis value, per form, arm and condition (`cond`: cpl, cpl-chr). Key d1|table|l2d_cpl|slope|<form>|<measure>|<arm>|<condition> (note 14.2). Also,
# beside, the same against the realised coupling at the majors: x is each base's own M3 at the level (`m3_after`: rows base_id, level_id, axis = the base's M3 value).
kn_l2d_cpl_trends <- function(base, axis, arm = "oracle", cond = "cpl", forms = c(KSC$vs_u0, vapply(KSC$direct, paste, "", collapse = ":")), realised = NULL) {
  sets <- stats::setNames(kn_l2d_cpl_set_of(KSCC$levels, cond == "cpl-chr"), KSCC$levels)
  out <- list()
  for (f in forms) for (m in c("Cu", "Ci")) {
    v <- kn_l2d_cpl_vals(base, f, m, arm, sets)
    key <- paste("d1|table|l2d_cpl|slope", f, m, arm, cond, sep = "|")
    out[[length(out) + 1L]] <- cbind(data.frame(form = f, measure = m, x = "axis", arm = arm, condition = cond, stringsAsFactors = FALSE), kn_l2d_cpl_slope(v, axis, key, log = TRUE))
    if (!is.null(realised)) out[[length(out) + 1L]] <- cbind(data.frame(form = f, measure = m, x = "realised", arm = arm, condition = cond, stringsAsFactors = FALSE), kn_l2d_cpl_slope(v, realised, paste(key, "realised", sep = "|"), log = TRUE))
  }
  kn_l2d_bind(out)
}
# Reading 3 (item 3): U0's own adaptation: the per-base slope of m2_split of U0 on the axis value; "U0's fitted coupling follows the truth" only when the interval lies wholly above 0. The realised true coupling (m3_split)
# of the same cells is set beside by the caller.
kn_l2d_cpl_u0_adapt <- function(base, axis, arm = "oracle", cond = "cpl") {
  sets <- stats::setNames(kn_l2d_cpl_set_of(KSCC$levels, cond == "cpl-chr"), KSCC$levels)
  v <- kn_l2d_cpl_vals(base, "U0", "m2_split", arm, sets)
  r <- kn_l2d_cpl_slope(v, axis, paste("d1|table|l2d_cpl|slope", "U0", "m2_split", arm, cond, sep = "|"), log = FALSE, up = "follows the truth")
  r$word <- if (identical(r$word, "follows the truth")) "U0's fitted coupling follows the truth" else if (identical(r$word, "too little to tell")) "too little to tell" else "no trend shown"
  cbind(data.frame(form = "U0", measure = "m2_split", arm = arm, condition = cond, stringsAsFactors = FALSE), r)
}
# Reading 4 (item 4): U4 per level and setting. `fits`: the fits table (columns form, setting, file_state, arm, base_id, dataset_id, level_id, cond_group, total, share, flag, flag_kind, pi_ref, displacement, branch).
# (a) per level and setting: n fits, the counts per flag, the medians over bases of the per-base medians of pi-hat, T-hat and the displacement, with intervals (keys d1|table|l2d_cpl|u4|...). (b) the two words: the displacement on
# the fits flagged `one` and the branch on the fits above the band, per base slope on the axis value over the levels at or below 0; a base needs a median from 3 or more data sets at 3 or more levels. (c) beside, no word:
# the slope of the plain pi-hat and of pi0(T-hat) on the axis value, and the same on pi_add where `axis` carries it. The main reading leaves out the fits of kind `saddle` (Tao at S-6a); `saddle_in` puts them back.
kn_l2d_cpl_u4 <- function(fits, axis, arm = "oracle", cond = "cpl") {
  f <- fits[fits$form %in% "U4" & fits$arm == arm & fits$file_state %in% "ok" & fits$cond_group == cond, , drop = FALSE]
  if (!nrow(f)) return(NULL)
  rows <- list(); wrd <- list(); beside <- list()
  per_base <- function(x, col, min_n = KSCC$min_ds_level) {                          # per-base medians of `col` (a base with fewer than `min_n` values has none)
    x <- x[is.finite(x[[col]]), , drop = FALSE]; if (!nrow(x)) return(NULL)
    s <- split(x[[col]], as.character(x$base_id)); n <- vapply(s, length, 0L); s <- s[n >= min_n]
    if (!length(s)) return(NULL)
    data.frame(base_id = names(s), value = vapply(s, stats::median, 0), stringsAsFactors = FALSE)
  }
  for (st in c("U4a", "U4b")) {
    x <- f[f$setting == st, , drop = FALSE]
    for (lv in KSCC$levels) {
      d <- x[x$level_id == lv, , drop = FALSE]; if (!nrow(d)) next
      fl <- table(factor(d$flag, levels = c("one", "upper", "lower", "edge", "bound")))
      for (stat in c("share", "total", "displacement")) {
        dd <- if (stat == "displacement") d[d$flag %in% "one", , drop = FALSE] else d[!(d$flag %in% "bound"), , drop = FALSE]
        if (stat != "displacement") dd <- dd[!(dd$flag %in% "edge" & dd$flag_kind %in% "saddle"), , drop = FALSE]
        pb <- per_base(dd, stat, 1L)
        key <- paste("d1|table|l2d_cpl|u4", st, arm, cond, lv, stat, sep = "|")
        cs <- if (is.null(pb)) kn_l2d_cell_stat(character(0), numeric(0), key) else kn_l2d_cell_stat(pb$base_id, pb$value, key)
        rows[[length(rows) + 1L]] <- data.frame(setting = st, arm = arm, condition = cond, level_id = lv, stat = stat, n_fits = nrow(dd), n_one = fl[["one"]], n_upper = fl[["upper"]], n_lower = fl[["lower"]], n_edge = fl[["edge"]], n_bound = fl[["bound"]],
                                               n_base = cs$n_base, median = cs$median, lo = cs$lo, hi = cs$hi, key = key, stringsAsFactors = FALSE)
      }
    }
    # the two words
    disp <- do.call(rbind, lapply(KSCC$levels, function(lv) { d <- x[x$level_id == lv & x$flag %in% "one", , drop = FALSE]; p <- per_base(d, "displacement"); if (is.null(p)) NULL else cbind(p, level_id = lv) }))
    br <- do.call(rbind, lapply(KSCC$levels, function(lv) {
      d <- x[x$level_id == lv & x$flag %in% c("upper", "lower"), , drop = FALSE]; if (!nrow(d)) return(NULL)
      s <- split(as.numeric(d$flag == "upper"), as.character(d$base_id)); s <- s[vapply(s, length, 0L) >= KSCC$min_ds_level]
      if (!length(s)) NULL else data.frame(base_id = names(s), value = vapply(s, mean, 0), level_id = lv, stringsAsFactors = FALSE) }))
    mk <- function(v, what, down, up) if (is.null(v)) data.frame(n_base = 0L, n_base_lt10 = FALSE, median_slope = NA_real_, lo = NA_real_, hi = NA_real_, word = "too little to tell", key = paste("d1|table|l2d_cpl|slope", st, what, arm, cond, sep = "|"), seed = NA_integer_, stringsAsFactors = FALSE)
                           else kn_l2d_cpl_slope(v, axis, paste("d1|table|l2d_cpl|slope", st, what, arm, cond, sep = "|"), log = FALSE, levels = KSCC$u4_levels, down = down, up = up)
    wrd[[length(wrd) + 1L]] <- cbind(data.frame(setting = st, arm = arm, condition = cond, reading = "displacement", stringsAsFactors = FALSE), mk(disp, "displacement", "follows", "goes the other way"))
    wrd[[length(wrd) + 1L]] <- cbind(data.frame(setting = st, arm = arm, condition = cond, reading = "branch", stringsAsFactors = FALSE), mk(br, "branch", "the branch follows", "goes the other way"))
    # beside, no word: pi-hat, pi0(T-hat), and the same on pi_add where it is known
    for (what in c("share", "pi_ref")) {
      xs <- x[!(x$flag %in% c("bound")) & !(x$flag %in% "edge" & x$flag_kind %in% "saddle"), , drop = FALSE]
      v <- do.call(rbind, lapply(KSCC$levels, function(lv) { p <- per_base(xs[xs$level_id == lv, , drop = FALSE], what); if (is.null(p)) NULL else cbind(p, level_id = lv) }))
      if (!is.null(v)) {
        r <- kn_l2d_cpl_slope(v, axis, paste("d1|table|l2d_cpl|slope", st, what, arm, cond, sep = "|"), log = FALSE, levels = KSCC$u4_levels); r$word <- NA_character_
        beside[[length(beside) + 1L]] <- cbind(data.frame(setting = st, arm = arm, condition = cond, reading = what, x = "axis", stringsAsFactors = FALSE), r)
        if ("pi_add" %in% names(axis) && any(is.finite(axis$pi_add))) {
          ax2 <- data.frame(base_id = axis$base_id, level_id = axis$level_id, axis = axis$pi_add, stringsAsFactors = FALSE)
          r2 <- kn_l2d_cpl_slope(v, ax2, paste("d1|table|l2d_cpl|slope", st, what, arm, cond, "pi_add", sep = "|"), log = FALSE, levels = KSCC$u4_levels); r2$word <- NA_character_
          beside[[length(beside) + 1L]] <- cbind(data.frame(setting = st, arm = arm, condition = cond, reading = what, x = "pi_add", stringsAsFactors = FALSE), r2)
        }
      }
    }
  }
  list(levels = kn_l2d_bind(rows), words = kn_l2d_bind(wrd), beside = kn_l2d_bind(beside))
}
# L2D_C.6bfix (begin; finding 1: reading 5's summary sentence as r3 8.6 item 5 words it)
# Reading 5 (item 5) and the summary sentence. `share`: kn_l2d_s6_share_table() rows (item R, saddle out); `u4w`: the words of kn_l2d_cpl_u4() of the main cell; `level_sets`: named character (level id -> stratum set).
# R is read from the MAIN cell only: the oracle arm, the rate set lit1-3, the event-free sets of the levels at or below 0 (the default arm and the event condition are rows beside and never enter the sentence).
# "U4 reads the data" is said for a setting only where a word of item 4 of that setting is "follows" or "the branch follows" and R's interval lies wholly below 1 at every such level with a value (at least one);
# "Data of this kind do not hold the answer" only where NO word of item 4 shows a trend for EITHER setting (every word of both settings is "no trend shown") and R's interval includes 1 at every such level. Anything else: reading by
# reading, no summary sentence.
kn_l2d_cpl_R_sentences <- function(share, u4w, level_sets, arm = "oracle", rate_set = "lit1-3") {
  r <- share[share$item == "R" & share$saddle == "out" & share$arm == arm & share$rate_set == rate_set & share$stratum_set %in% level_sets, , drop = FALSE]
  r$level_id <- names(level_sets)[match(r$stratum_set, level_sets)]
  r <- r[r$level_id %in% KSCC$u4_levels & is.finite(r$lo) & is.finite(r$hi), , drop = FALSE]
  below <- nrow(r) > 0L && all(r$hi < 1); incl <- nrow(r) > 0L && all(r$lo <= 1 & r$hi >= 1)
  words <- function(st) if (is.null(u4w)) character(0) else u4w$word[u4w$setting == st]
  no_trend <- function(st) { w <- words(st); length(w) > 0L && all(w %in% "no trend shown") }
  none_both <- no_trend("U4a") && no_trend("U4b")
  out <- list()
  for (st in c("U4a", "U4b")) {
    w <- words(st)
    follows <- any(w %in% c("follows", "the branch follows"))
    s <- if (follows && below) sprintf("%s reads the data: a word of reading 4 is \"follows\" or \"the branch follows\" and R's interval lies wholly below 1 at every level at or below 0 with a value.", st)
         else if (none_both && incl) "Data of this kind do not hold the answer: no word of reading 4 shows a trend for U4a or for U4b and R's interval includes 1 at every level at or below 0 with a value."
         else sprintf("%s: no summary sentence; the readings are reported one by one.", st)
    out[[length(out) + 1L]] <- data.frame(setting = st, sentence = s, follows = follows, R_below_1 = below, R_includes_1 = incl, no_trend_either_setting = none_both, stringsAsFactors = FALSE)
  }
  kn_l2d_bind(out)
}
# L2D_C.6bfix (end)
# The predictions of record of note 13.2 and 13.3 with the observed values beside. `fits`: the fits table. Returns a table (item, setting, arm, level, prediction, observed, held), held in TRUE / FALSE / NA (not decided).
kn_l2d_cpl_predictions <- function(fits, axis, cond = "cpl") {
  f <- fits[fits$form %in% "U4" & fits$cond_group == cond & fits$file_state %in% "ok", , drop = FALSE]
  rows <- list(); add <- function(...) rows[[length(rows) + 1L]] <<- data.frame(..., stringsAsFactors = FALSE)
  med_pb <- function(x, col) { x <- x[is.finite(x[[col]]), , drop = FALSE]; if (!nrow(x)) return(NULL); tapply(x[[col]], as.character(x$base_id), stats::median) }
  for (arm in c("oracle", "default")) for (st in c("U4a", "U4b")) {
    x <- f[f$arm == arm & f$setting == st, , drop = FALSE]; if (!nrow(x)) next
    # 1. T-hat does not move with the level: per base the slope of the base's median log T-hat on the axis value; the interval of the median slope holds 0
    v <- do.call(rbind, lapply(KSCC$levels, function(lv) { p <- med_pb(x[x$level_id == lv & is.finite(x$total) & x$total > 0, , drop = FALSE], "total"); if (is.null(p)) NULL else data.frame(base_id = names(p), level_id = lv, value = as.numeric(p), stringsAsFactors = FALSE) }))
    s <- if (is.null(v)) kn_l2d_cpl_slope(data.frame(base_id = character(0), level_id = character(0), value = numeric(0)), axis, "d1|table|l2d_cpl|pred|that|none", log = TRUE)
         else kn_l2d_cpl_slope(v, axis, paste("d1|table|l2d_cpl|pred|that", st, arm, sep = "|"), log = TRUE)
    add(item = "13.2-1 T-hat does not move with the level", setting = st, arm = arm, level_id = "all", prediction = "the interval of the median per-base slope of log T-hat on the axis value holds 0", observed = sprintf("slope %.4g [%.4g, %.4g], %d bases", s$median_slope, s$lo, s$hi, s$n_base),
        held = if (s$n_base < KSCC$min_bases) NA else (s$lo <= 0 && s$hi >= 0))
    # 2. T-hat larger than on the study's landscapes: the cell's median of the per-base medians lies in the stated range
    rg <- KSCC$pred_T[[arm]]
    for (lv in KSCC$levels) {
      p <- med_pb(x[x$level_id == lv, , drop = FALSE], "total"); m <- if (is.null(p)) NA_real_ else stats::median(p)
      add(item = "13.2-2 T-hat in the stated range", setting = st, arm = arm, level_id = lv, prediction = sprintf("median of per-base medians in [%g, %g]", rg[1L], rg[2L]), observed = sprintf("%.4g (%d bases)", m, length(p)), held = if (!is.finite(m)) NA else (m >= rg[1L] && m <= rg[2L]))
    }
    # 3. flags, the same at every level; each line holds if met at 4 or more of the 5 levels
    sh <- function(lv, cond_fn) { d <- x[x$level_id == lv, , drop = FALSE]; if (!nrow(d)) NA_real_ else mean(cond_fn(d)) }
    above <- function(d) d$flag %in% c("upper", "lower") | (d$flag %in% "edge" & d$flag_kind %in% "saddle")
    line <- if (st == "U4a" && arm == "oracle") list(text = "more than 50% above the band (upper, lower or edge of kind saddle) and fewer than 33% `one`", fn = function(d) mean(above(d)) > 0.5 && mean(d$flag %in% "one") < 0.33)
            else if (st == "U4a") list(text = "`one` and `edge` together more than 50%", fn = function(d) mean(d$flag %in% c("one", "edge")) > 0.5)
            else if (arm == "oracle") list(text = "`one` more than 50% and 33% or more with T-hat at or above 0.0528", fn = function(d) mean(d$flag %in% "one") > 0.5 && mean(is.finite(d$total) & d$total >= KL2DC$flags$Tb) >= 0.33)
            else list(text = "`one` in at least two thirds", fn = function(d) mean(d$flag %in% "one") >= 2 / 3)
    met <- vapply(KSCC$levels, function(lv) { d <- x[x$level_id == lv, , drop = FALSE]; if (!nrow(d)) NA else isTRUE(line$fn(d)) }, NA)
    add(item = "13.2-3 flags", setting = st, arm = arm, level_id = "all", prediction = paste(line$text, "at 4 or more of the 5 levels"), observed = sprintf("met at %d of %d levels with fits", sum(met, na.rm = TRUE), sum(!is.na(met))), held = if (sum(!is.na(met)) < KSCC$pred_levels_needed) NA else sum(met, na.rm = TRUE) >= KSCC$pred_levels_needed)
    # 4. the slope of pi0(T-hat) on the level: no trend (the interval of the median per-base slope holds 0)
    v4 <- do.call(rbind, lapply(KSCC$levels, function(lv) { p <- med_pb(x[x$level_id == lv & x$flag %in% c("one", "upper", "lower"), , drop = FALSE], "pi_ref"); if (is.null(p)) NULL else data.frame(base_id = names(p), level_id = lv, value = as.numeric(p), stringsAsFactors = FALSE) }))
    s4 <- if (is.null(v4)) NULL else kn_l2d_cpl_slope(v4, axis, paste("d1|table|l2d_cpl|pred|piref", st, arm, sep = "|"), log = FALSE)
    add(item = "13.2-4 slope of pi0(T-hat) on the level", setting = st, arm = arm, level_id = "all", prediction = "no trend: the interval of the median per-base slope holds 0 (no word of the reading rule)", observed = if (is.null(s4)) "no fits" else sprintf("slope %.4g [%.4g, %.4g], %d bases", s4$median_slope, s4$lo, s4$hi, s4$n_base),
        held = if (is.null(s4) || s4$n_base < KSCC$min_bases) NA else (s4$lo <= 0 && s4$hi >= 0))
  }
  kn_l2d_bind(rows)
}
# The predictions of note 13.4 (the forms note 10.3 at this note's levels): the word of Cu of U3 against U0 at each level. `words`: the table of kn_l2d_cpl_curve_words(); `u0_follows`: the word of reading 3.
kn_l2d_cpl_cu_predictions <- function(cw, u0_follows = NA) {
  if (is.null(cw)) return(NULL)
  w <- cw[cw$form == "U3" & cw$ratio == "Cu" & cw$level_id %in% KSCC$levels, , drop = FALSE]
  want <- c(str = "cost", m0p50 = "none", m0p25 = "none", p0p00 = if (isTRUE(u0_follows)) "none" else "help", p0p25 = if (isTRUE(u0_follows)) "none" else "help")
  data.frame(item = "13.4 Cu of U3", level_id = KSCC$levels, predicted = unname(want), observed = w$word[match(KSCC$levels, w$level_id)],
             held = unname(want) == w$word[match(KSCC$levels, w$level_id)], note = "at 0 and +0.25: `help` if U0 does not adapt (reading 3), `none` if it does", stringsAsFactors = FALSE)
}
# The mode check of U4 (r3 8.5; note 15.7: rule M for U4a, r3's rule for U4b), per level and setting on the 18 data sets of the level (2 simulators x 9 designs). `tab`: one row per (data set, setting, start k) with dataset_id, level_id,
# form (U4a/U4b), k (0 = the standard start), J (the final objective), refused_start; `standard`: one row per data set with saddle_stay (the standard-start U4a fit has T-hat above T2a and pi-hat within 0.05 of 1/2).
# A start is lower when J(standard) - J(start) > 0.01. U4b: stop S-C2 with 6 or more of 18 data sets with a lower start, or fewer than 15 readings. U4a: stop if (i) 6 or more of 18 have a lower start outside `saddle_stay`; or (ii) fewer than 15
# of 18 give a reading; or (iii) `saddle_stay` holds in 6 or more of 18 (the question to Tao is the forms note's). A lower start in a `saddle_stay` data set is counted apart ("by the prior's shape").
kn_l2d_cpl_modes_reading <- function(tab, standard = NULL, lower_gap = KL2DC$lower_gap, md = KSCC$mode) {
  per <- do.call(rbind, lapply(split(tab, list(tab$dataset_id, tab$form), drop = TRUE), function(d) {
    J0 <- d$J[d$k == 0L]; J0 <- if (length(J0)) J0[[1L]] else NA_real_
    ex <- d[d$k > 0L, , drop = FALSE]; reading <- is.finite(J0)
    lower <- reading & is.finite(ex$J) & (J0 - ex$J > lower_gap)
    nref <- if ("refused_start" %in% names(ex)) sum(ex$refused_start %in% TRUE) else 0L
    # L2D_C.6bfix (begin; finding 6: the best start is the one with the lowest J, the standard start unless another is strictly lower; its branch against the standard start's)
    br <- if ("branch" %in% names(d)) as.character(d$branch) else rep(NA_character_, nrow(d))
    best_k <- 0L; if (reading && any(is.finite(ex$J) & ex$J < J0)) best_k <- ex$k[is.finite(ex$J)][which.min(ex$J[is.finite(ex$J)])]
    b_std <- br[d$k == 0L][1L]; b_best <- br[d$k == best_k][1L]
    changed <- reading && best_k > 0L && !is.na(b_std) && !is.na(b_best) && !identical(b_std, b_best)
    # L2D_C.6bfix (end)
    data.frame(dataset_id = d$dataset_id[[1L]], level_id = d$level_id[[1L]], form = d$form[[1L]], J_standard = J0, reading = reading, n_starts = nrow(ex) - nref, n_lower = sum(lower), any_lower = reading && any(lower),
               n_failed = sum(!is.finite(ex$J)) - nref, n_refused = nref, best_k = best_k, branch_standard = b_std, branch_best = b_best, branch_changed = changed, stringsAsFactors = FALSE)   # L2D_C.6bfix
  }))
  rownames(per) <- NULL
  per$saddle_stay <- FALSE
  if (!is.null(standard)) { m <- match(per$dataset_id, standard$dataset_id); per$saddle_stay <- per$form == "U4a" & (standard$saddle_stay[m] %in% TRUE) }
  keys <- unique(per[, c("level_id", "form")]); keys <- keys[order(match(keys$level_id, KSCC$levels), keys$form), , drop = FALSE]
  counts <- do.call(rbind, lapply(seq_len(nrow(keys)), function(i) {
    p <- per[per$level_id == keys$level_id[i] & per$form == keys$form[i], , drop = FALSE]; a <- keys$form[i] == "U4a"
    c_out <- sum(p$any_lower & !p$saddle_stay); c_F <- sum(p$any_lower); n_saddle <- sum(p$saddle_stay); n_read <- sum(p$reading)
    stop_lower <- if (a) c_out >= md$stop_lower else c_F >= md$stop_lower
    data.frame(level_id = keys$level_id[i], form = keys$form[i], n_datasets = nrow(p), n_reading = n_read, c_F = c_F, c_outside_saddle = c_out, c_by_prior_shape = sum(p$any_lower & p$saddle_stay), n_saddle_stay = n_saddle,
               n_refused_starts = sum(p$n_refused), c_branch_changed = sum(p$branch_changed), stop_lower = stop_lower, stop_few_readings = n_read < md$min_reading, stop_saddle = a && n_saddle >= md$stop_lower, stringsAsFactors = FALSE)   # L2D_C.6bfix
  }))
  stop_any <- any(counts$stop_lower | counts$stop_few_readings)
  saddle_q <- any(counts$stop_saddle)
  msg <- if (any(counts$stop_few_readings)) sprintf("stop S-C2: fewer than %d of %d data sets give a reading at %s", md$min_reading, md$n_ds, paste(unique(paste(counts$form, counts$level_id)[counts$stop_few_readings]), collapse = ", "))
         else if (any(counts$stop_lower)) sprintf("stop S-C2: %d or more of %d data sets have a lower start (U4a: outside saddle_stay) at %s", md$stop_lower, md$n_ds, paste(unique(paste(counts$form, counts$level_id)[counts$stop_lower]), collapse = ", "))
         else if (saddle_q) sprintf("stop S-C2, question to Tao: \"The standard fit of U4a sits on the saddle of its own prior in %d or more of 18 data sets at %s. Is U4a read as it is, with those fits flagged; or are its readings of pi-hat dropped and its rows kept; or does the start change, in a revised note?\"", md$stop_lower, paste(counts$level_id[counts$stop_saddle], collapse = ", "))
         else "no stop"
  list(per = per, counts = counts, stop = stop_any || saddle_q, stop_lower_or_readings = stop_any, saddle_question = saddle_q, message = msg)
}
# The realised coupling at the majors after the fits (note 11.8): stage 1's m3_split and m3_slope on stage 1's unit list (the oracle-arm units of the profile step, whose rule 4 comes from the U0 fits of stage C), per level, with the keys of 15.7
# (d1|table|l2d_cpl|m3|<level>|<measure>), and the gate of 11.6 again with the keys of 11.8. `U`: stage 1's units table (the columns of l2d_units_cols), all kept data sets of the event-free groups; `level_of`: the level id of each data
# set (named by dataset_id); `axis`: the axis table. Returns list(cell, base, gate).
kn_l2d_cpl_m3_after <- function(U, level_of, axis, arm = "oracle") {
  U <- U[U$arm == arm & U$group %in% "cpl", , drop = FALSE]
  if (!nrow(U)) return(NULL)
  U$base_id <- as.character(U$base_id)
  V <- l2d_view(U, "primary")
  cn <- km_parse_karyotypes(U$major)[cbind(seq_len(nrow(U)), U$chrom)]
  UV <- cbind(data.frame(dataset_id = U$dataset_id, base_id = U$base_id, group = U$group, level_id = unname(level_of[U$dataset_id]), generator = U$generator, major = U$major, chrom = U$chrom, at_hinge = NA, n_major = U$n_major, stringsAsFactors = FALSE), V)
  cells <- list(); bases <- list()
  for (lv in KSCC$levels) {
    u <- UV[UV$level_id %in% lv, , drop = FALSE]; if (!nrow(u)) next
    m <- kn_cpl_m3_cell(u, lv, KL2DP$key_cell_after)
    cells[[length(cells) + 1L]] <- cbind(data.frame(level_id = lv, stringsAsFactors = FALSE), m$cell)
    if (!is.null(m$base)) bases[[length(bases) + 1L]] <- cbind(data.frame(level_id = lv, stringsAsFactors = FALSE), m$base)
  }
  base <- kn_l2d_bind(bases)
  gate <- if (is.null(base)) NULL else kn_cpl_gate_m3(base[base$measure == "m3_split", c("base_id", "level_id", "value"), drop = FALSE], axis, after = TRUE)
  list(cell = kn_l2d_bind(cells), base = base, gate = gate)
}
# L2D-CPL change (end)

# ---- 6. The per-data-set job (units) ------------------------------------------------------------------------------------------------------------------
# L2D-S6 change (begin; replaces lines 667-674 of the original: the columns of the units table)
KSC_UNIT_COLS_BASE <- c("dataset_id", "base_id", "group", "background", "rate_id", "generator", "arm", "form", "fit_id", "dt", "theta", "beta_given", "birth_rate",   # L2D-CPL change
  "major", "chrom", "n_major", "major_check", "is_founder", "major_mult", "x", "x_bin", "gain_kary", "loss_kary", "gain_c0", "gain_c1", "loss_c0", "loss_c1", "gain_obs", "loss_obs",
  "gain_info", "loss_info", "gain_is_major", "loss_is_major", "all_base", "gain_mult", "loss_mult", "marked_side", "class_p", "class_s", "evt_unit", "form_reference", "is_form_ref",
  "has_value", "in_pair", "in_common", "pair_reason", "in_pilot", "in_check", "hinge", "informed_is_major", "d1_class", "crossed",   # L2D-CPL change
  "t_gain", "t_loss", "off_gain", "off_loss", "p_gain", "p_loss", "g_gain", "g_loss",
  "n_lev_p", "lev_fit_p", "levn_fit_p", "levg_fit_p", "lev_true_p", "n_lev_s", "lev_fit_s", "levn_fit_s", "levg_fit_s", "lev_true_s", "lev_half", "levA_fit", "levB_fit", "levA_true", "levB_true",
  "n_lev", "lev_fit", "levn_fit", "lev_true", "n_lev_pair", "lev_fit_pair", "levn_fit_pair", "lev_true_pair",
  "err_gain", "err_loss", "err_unf", "errn_unf", "err_A0", "err_A0n", "err_A1", "err_A1s", "err_A1n", "low_A0", "high_A0", "low_A1", "high_A1", "low_A0n", "high_A0n", "low_A1n", "high_A1n",
  "inf_side", "m6_case")
KSC_UNIT_COLS <- function() c(KSC_UNIT_COLS_BASE, paste0("in_", names(KSC$strata)))   # L2D-CPL change (the set flags of the reading)
# L2D-S6 change (end)

# L2D-S6 change (begin; added): the counts of the split of the trend scale per data set and arm (note 8.1): which chromosomes hold two or more different steps, seen at a unit's side or crossed between majors
kn_l2d_s6_split_counts <- function(u) {
  go <- u$gain_obs %in% c(TRUE, "TRUE"); lo <- u$loss_obs %in% c(TRUE, "TRUE"); gm <- u$gain_is_major %in% c(TRUE, "TRUE"); lm <- u$loss_is_major %in% c(TRUE, "TRUE")
  cn <- kn_l2d_s6_cn_at(u$major, u$chrom); cls <- ifelse(go & lo, "both", ifelse(go, "gain_only", ifelse(lo, "loss_only", "none")))
  mj <- unique(as.character(u$major))
  n_u <- 0L; n_a <- 0L; pairs <- 0L; cases <- c(span = 0L, between = 0L, unit = 0L, apart = 0L)
  for (ch in sort(unique(u$chrom))) {
    k <- u$chrom == ch
    I <- unique(c(cn[k & go], cn[k & lo] - 1L))                                              # steps seen at a unit's side (the step j goes from j to j + 1)
    M <- kn_l2d_s6_cn_at(mj, rep(ch, length(mj)))
    X <- if (length(M) && max(M) > min(M)) seq.int(min(M), max(M) - 1L) else integer(0)       # steps crossed between majors
    A <- union(I, X)
    if (length(I) >= 2L) n_u <- n_u + 1L
    if (length(A) >= 2L) {
      n_a <- n_a + 1L; pairs <- pairs + choose(length(A), 2L)
      kind <- if (max(M) - min(M) >= 2L) "span" else if (any(k & ((go & gm) | (lo & lm)))) "between" else if (any(k & cls == "both")) "unit" else "apart"
      cases[[kind]] <- cases[[kind]] + 1L
    }
  }
  list(n_split_chrom_units = n_u, n_split_chrom = n_a, n_split_pairs = as.integer(pairs), n_case_span = cases[["span"]], n_case_between = cases[["between"]], n_case_unit = cases[["unit"]], n_case_apart = cases[["apart"]])
}
# L2D-S6 change (end)

# L2D-S6 change (begin; replaces lines 676-702 of the original: the fields of one planned fit, the five forms and the share of U4)
# The fields of one planned fit (14.2) from its record (NULL when the file is absent). `stored`: the stored default record of the same data set and arm. `table`: check, modes or pilot; `carry`: stage 4's record of U2.
kn_l2d_fit_row <- function(id, rec, state, stored, size, ds_flags, variant, purpose, form_key, arm, k, table = NA_character_, carry = FALSE, split = NULL, n_both = NA_integer_) {
  l2d <- if (is.null(rec)) NULL else rec$extra$l2d
  g <- function(x, d = NA) if (is.null(x) || !length(x)) d else x[[1L]]
  cl <- function(x) gsub("[\t\r\n]+", " ", as.character(x))        # free text goes into a tab-separated table
  form <- KL2DC$form_of[[form_key]]
  fl <- if (form == "U4" && !is.null(l2d) && is.finite(g(l2d$scale_dosage, NA_real_)) && is.finite(g(l2d$scale_step, NA_real_))) kn_l2d_u4_flag(form_key, l2d$scale_dosage, l2d$scale_step) else NULL
  fv <- function(col, d = NA) if (is.null(fl)) d else fl[[col]][[1L]]
  stored_curv <- if (is.null(stored)) NA_real_ else unname(l2d_scales_vec(stored)[["curvature"]])
  first_step <- switch(form, U0 = sqrt(unname(l2d_scales_vec(rec))[[1L]]^2 + unname(l2d_scales_vec(rec))[[2L]]^2), U2 = , U3 = g(l2d$scale_trend, NA_real_), U4 = fv("total", NA_real_))
  resid_bound <- is.finite(g(l2d$scale_residual, NA_real_)) && any(abs(log(g(l2d$scale_residual, NA_real_)) - log(KL2DC$scale_box)) <= KL2DC$flags$near_bound)
  out <- data.frame(fit_id = id, dataset_id = ds_flags$dataset_id, base_id = ds_flags$base_id, group = ds_flags$group, background = ds_flags$background, rate_id = ds_flags$rate_id, generator = ds_flags$generator, arm = arm, form = form,   # L2D-CPL change
    setting = if (form == "U4") form_key else NA_character_, form_key = form_key,
    variant = variant, purpose = purpose, table = table, carry = carry, in_pilot = ds_flags$in_pilot, in_check = ds_flags$in_check,
    level_id = ds_flags$level_id, cond_group = ds_flags$group, stage = ds_flags$stage,   # L2D-CPL change (the set flags are added below)
    start_k = k, stored_fit_id = g(l2d$stored_fit_id, NA_character_), file_state = state, status = g(rec$status, NA_character_), message = cl(g(rec$message, NA_character_)), optimiser_message = cl(g(l2d$optimiser_message, NA_character_)), convergence = g(rec$convergence, NA_integer_),
    objective = g(l2d$objective, NA_real_), objective_nlminb = g(l2d$objective_nlminb, NA_real_), outer_gradient_max = g(l2d$outer_gradient_max, NA_real_), restart = g(l2d$restart, NA),
    history = g(l2d$history, NA_real_), scale_trend = g(l2d$scale_trend, NA_real_), scale_dosage = g(l2d$scale_dosage, NA_real_), scale_step = g(l2d$scale_step, NA_real_), scale_curvature = g(l2d$scale_curvature, NA_real_), scale_residual = g(l2d$scale_residual, NA_real_),
    resid_at_bound = if (is.null(l2d)) NA else resid_bound, first_step_sd = if (is.null(l2d)) NA_real_ else first_step,
    share_preset = g(l2d$share_preset, NA_real_), total = fv("total", NA_real_), share = fv("share", NA_real_), flag = fv("flag", NA_character_), flag_kind = fv("kind", NA_character_), pi_ref = fv("pi_ref", NA_real_), displacement = fv("displacement", NA_real_),
    pi_ref_in = fv("pi_ref_in", NA_real_), displacement_in = fv("displacement_in", NA_real_), branch = fv("branch", NA_character_),
    saddle_stay = if (form_key == "U4a" && !is.null(fl)) (identical(fv("flag", NA_character_), "edge") && identical(fv("kind", NA_character_), "saddle")) else NA,   # L2D-S6 fix1 (R3 of the audit 6.5): note 14.2 lists it in the fits table (U4a: T-hat above T2a and pi-hat within 0.05 of 1/2)
    n_both = n_both, n_split_pairs = if (is.null(split)) NA_integer_ else split$n_split_pairs, n_split_chrom_units = if (is.null(split)) NA_integer_ else split$n_split_chrom_units, n_split_chrom = if (is.null(split)) NA_integer_ else split$n_split_chrom,
    n_case_span = if (is.null(split)) NA_integer_ else split$n_case_span, n_case_between = if (is.null(split)) NA_integer_ else split$n_case_between, n_case_unit = if (is.null(split)) NA_integer_ else split$n_case_unit, n_case_apart = if (is.null(split)) NA_integer_ else split$n_case_apart,
    n_steps = g(l2d$n_steps, NA_integer_), n_trend = g(l2d$n_trend, NA_integer_), n_major = g(l2d$n_major, NA_integer_), one_major_is_r = g(l2d$one_major_is_r, NA), r_is_major = g(l2d$r_is_major, NA), outside_rule = g(l2d$outside_rule, NA_character_),
    reference = g(l2d$reference, NA_character_), dominant = g(l2d$dominant, NA_character_), n_domain = g(rec$extra$n_domain, NA_integer_),
    domain_equal_stored = if (is.null(rec) || is.null(stored)) NA else identical(as.character(unlist(rec$domain)), as.character(unlist(stored$domain))),
    seconds = g(rec$seconds, NA_real_), seconds_fit = g(l2d$seconds_fit, NA_real_), seconds_post = g(l2d$seconds_post, NA_real_), seconds_checks = g(l2d$seconds_checks, NA_real_),
    t_fit = if (is.null(rec)) NA_real_ else g(rec$seconds) - g(l2d$seconds_post, 0) - g(l2d$seconds_checks, 0),
    stored_seconds = g(stored$seconds, NA_real_), peak_memory = g(rec$peak_memory, NA_real_), stored_peak_memory = g(stored$peak_memory, NA_real_), stored_scale_curvature = stored_curv,
    memory_tier = g(rec$memory_tier, NA_character_), node = g(rec$node, NA_character_), seed = g(rec$seed, NA_integer_), seed_key = g(rec$seed_key, NA_character_),
    seed_equal_stored = if (is.null(rec) || is.null(stored)) NA else identical(rec$seed, stored$seed) && identical(rec$seed_key, stored$seed_key) && identical(rec$extra$as_alfak_seed, stored$extra$as_alfak_seed),
    beta_equal_stored = if (is.null(rec) || is.null(stored)) NA else isTRUE(all.equal(as.numeric(rec$beta_given), as.numeric(stored$beta_given), tolerance = 0)),
    structure_ok = g(l2d$structure_ok, NA), stored_convergence = g(stored$convergence, NA_integer_), joint_objective = g(l2d$joint_objective, NA_real_),
    inner_gradient_max = g(l2d$inner_gradient_max, NA_real_), post_error = cl(g(l2d$post_error, NA_character_)), record_bytes = size,
    library_hash = g(rec$library_hash, NA_character_), patch_sha256 = g(rec$extra$patch_sha256, NA_character_), build_sha256 = g(rec$extra$build_sha256, NA_character_), stringsAsFactors = FALSE)
  for (s in names(KSC$strata)) out[[paste0("in_", s)]] <- ds_flags$in_strata[[arm]][[s]]   # L2D-CPL change
  out   # L2D-CPL change
}
# <B>, the build hash of the library the new records must carry (the four files of lib_l2d_form3/karst, as the plug-in computes it).
kn_l2d_s6_build_sha256 <- function(pkg_dir = file.path(Sys.getenv("KN_STUDY"), "lib_l2d_form3", "karst")) {
  rel <- c("DESCRIPTION", "R/karst.rdb", "R/karst.rdx", "libs/karst.so"); rel <- rel[order(rel, method = "radix")]
  f <- file.path(pkg_dir, rel)
  if (!all(file.exists(f))) stop("the library lacks: ", paste(rel[!file.exists(f)], collapse = ", "), call. = FALSE)
  kn_assert_dev_path(f)
  digest::digest(enc2utf8(paste(paste0(vapply(f, function(p) digest::digest(file = p, algo = "sha256"), ""), "  ", rel, "\n"), collapse = "")), algo = "sha256", serialize = FALSE)
}
# L2D-S6 change (end)

# L2D-S6 change (begin; replaces lines 714-774 of the original)
# One data set. `x`: l2d_load_dataset() result (truth, stored fits by arm, target). `new`: list by arm of list by form (U2, U3, U4a, U4b) of records or NULL. `flags`: the data set's flags (in_pilot, in_check, in_strata by arm).
# `arms`: oracle, default. Returns list(units, later, d, centre, derr, split); stops (l2d_defect) when a record contradicts the stored one.
kn_l2d_score_dataset <- function(row, flags, arms, x, new) {
  truth <- x$truth$truth
  chk <- function(cond, msg) if (!isTRUE(cond)) l2d_defect(sprintf("%s: %s", row$dataset_id, msg))
  chk(!is.null(truth) && !is.null(truth$nodes), "no truth object")
  fo <- x$fits$oracle; fd <- x$fits$default
  chk(!is.null(fo) && !is.null(fd) && l2d_rec_status(fo) == "ok" && l2d_rec_status(fd) == "ok", "a stored default record is missing or not ok (stage 1 kept this data set)")
  dom <- as.character(unlist(fo$domain)); chk(identical(dom, as.character(unlist(fd$domain))), "the two stored default records hold different domains")
  nodes <- truth$nodes; lab <- as.character(nodes$karyotype)
  th <- as.numeric(l2d_get(truth$summary, "theta")); if (!length(th)) th <- NA_real_
  has_rec <- as.character(row$major_check) %in% c("equal", "record_subset", "differ")
  maj <- l2d_majors(dom, if (has_rec) as.integer(row$n_major) else NA_integer_, nodes)
  Fv0 <- list(oracle = l2d_pred_vec(fo), default = l2d_pred_vec(fd))
  sk <- l2d_skeleton(truth, dom, maj, Fv0, as.numeric(row$dt))
  chk(nrow(sk$units) == as.integer(row$n_units), sprintf("the unit list has %d units, stage 1's table says %d", nrow(sk$units), as.integer(row$n_units)))
  derr <- list()
  edges <- tryCatch(km_edge_truth(truth), error = function(e) { derr[[length(derr) + 1L]] <<- data.frame(dataset_id = row$dataset_id, arm = "all", form = "all", where = "km_edge_truth", message = conditionMessage(e), stringsAsFactors = FALSE); NULL })
  units <- list(); later <- list(); dsc <- list(); centre <- list(); split <- list(); ann_arm <- list()
  for (a in arms) {
    rec <- c(list(U0 = x$fits[[a]]), lapply(stats::setNames(KSC$forms_new, KSC$forms_new), function(f) new[[a]][[f]]))
    ok <- vapply(rec, function(r) !is.null(r) && l2d_rec_status(r) == "ok" && l2d_has_prediction(r), NA)
    for (f in KSC$forms_new) if (ok[[f]]) {
      chk(identical(as.character(unlist(rec[[f]]$domain)), dom), sprintf("the %s record of the %s arm holds a domain that differs from the stored record's", f, a))
      chk(isTRUE(all.equal(as.numeric(rec[[f]]$beta_given), as.numeric(rec$U0$beta_given), tolerance = 0)), sprintf("the %s record's beta_given differs from the stored record's", f))
    }
    Fv <- lapply(stats::setNames(KSC$forms, KSC$forms), function(f) if (ok[[f]]) l2d_pred_vec(rec[[f]]) else NULL)
    beta <- lapply(stats::setNames(KSC$forms, KSC$forms), function(f) if (ok[[f]]) as.numeric(rec[[f]]$beta_given) else NULL)
    fit_ids <- lapply(stats::setNames(KSC$forms, KSC$forms), function(f) if (is.null(rec[[f]])) NA_character_ else as.character(rec[[f]]$fit_id))
    refs <- lapply(stats::setNames(KSC$forms, KSC$forms), function(f) if (f != "U0" && ok[[f]]) rec[[f]]$extra$l2d$reference else NULL)
    # the centre of each new fit against the centre stage 1's x uses (7.6): a difference above 1e-9 is flagged per data set
    for (f in KSC$forms_new) if (!is.null(rec[[f]])) {
      cr <- as.numeric(rec[[f]]$extra$l2d$centre)
      centre[[length(centre) + 1L]] <- data.frame(fit_id = fit_ids[[f]], centre_diff = if (length(cr) == length(sk$centre)) max(abs(cr - sk$centre)) else NA_real_, stringsAsFactors = FALSE)
    }
    tb <- kn_l2d_arm_table(sk, row, a, Fv, beta, fit_ids, refs, dom, lab, th)
    if (is.null(tb)) next
    tb$in_pilot <- flags$in_pilot; tb$in_check <- flags$in_check
    for (s in names(KSC$strata)) tb[[paste0("in_", s)]] <- flags$in_strata[[a]][[s]]
    sets <- kn_l2d_unit_sets(sk$units, Fv)
    tb$pair_reason <- rep(kn_l2d_pair_reason(sets$has, rec, ok), times = length(KSC$forms))
    units[[length(units) + 1L]] <- tb
    ann_arm[[a]] <- tb[tb$form == "U0", c("hinge", "informed_is_major", "d1_class", "crossed")]
    split[[a]] <- kn_l2d_s6_split_counts(sk$units)
    for (f in KSC$forms) if (ok[[f]]) {
      Uf <- tb[tb$form == f & tb$in_common, , drop = FALSE]
      lt <- l2d_later(sk, Uf, Fv[[f]], beta[[f]], 1, x$target, nodes, dom, th)
      if (!is.null(lt$rows)) later[[length(later) + 1L]] <- cbind(data.frame(dataset_id = row$dataset_id, base_id = as.character(row$base_id), group = row$group, rate_id = row$rate_id, arm = a, form = f,
                                                                           stringsAsFactors = FALSE), as.data.frame(stats::setNames(as.list(flags$in_strata[[a]]), paste0("in_", names(flags$in_strata[[a]])))), lt$rows)   # L2D-CPL change (the set flags of the reading)
      if (!is.null(edges)) {
        m <- tryCatch(km_fit_measures(truth, rec[[f]]$prediction, edges), error = function(e) { derr[[length(derr) + 1L]] <<- data.frame(dataset_id = row$dataset_id, arm = a, form = f, where = "km_fit_measures", message = conditionMessage(e), stringsAsFactors = FALSE); NULL })
        if (!is.null(m)) dsc[[length(dsc) + 1L]] <- cbind(data.frame(dataset_id = row$dataset_id, base_id = as.character(row$base_id), arm = a, form = f, fit_id = fit_ids[[f]], status = rec[[f]]$status, truth_valid = TRUE,
                                                                     group = row$group, rate_id = row$rate_id, stringsAsFactors = FALSE),
                                                          m[, setdiff(names(m), "dataset_id"), drop = FALSE])
      }
    }
  }
  if (length(ann_arm) == 2L) chk(identical(ann_arm[[1L]], ann_arm[[2L]]), "the hinge or the class of D1 of a unit differs between the two arms of the data set (note 6.2 rule 3: status and unit list do not depend on the arm)")
  list(units = kn_l2d_bind(units), later = kn_l2d_bind(later), d = kn_l2d_bind(dsc), centre = kn_l2d_bind(centre), derr = kn_l2d_bind(derr), split = split)
}
# L2D-S6 change (end)

# The check of the scorer against stage 1 (7.4): for U0, err_unf equals stage 1's err_A0 of the same unit to 1e-12 for every unit where stage 1 has one; err_A1 equals stage 1's
# where the common set drops no unit of that data set and arm. `u`: the units table rows of U0; `s1`: stage 1's rows (dataset_id, arm, major, chrom, err_A0, err_A1).
kn_l2d_scorer_check <- function(u, s1, tol = 1e-12) {
  u <- u[u$form == "U0", , drop = FALSE]
  key <- function(x) paste(x$dataset_id, x$arm, x$major, x$chrom, sep = "\r")
  m <- match(key(u), key(s1))
  e0 <- s1$err_A0[m]; e1 <- s1$err_A1[m]
  ok0 <- is.finite(e0) & is.finite(u$err_unf)
  d0 <- if (any(ok0)) max(abs(u$err_unf[ok0] - e0[ok0])) else 0
  whole <- stats::ave(as.numeric(u$in_common), paste(u$dataset_id, u$arm), FUN = min) == 1
  ok1 <- is.finite(e1) & is.finite(u$err_A1) & whole
  d1 <- if (any(ok1)) max(abs(u$err_A1[ok1] - e1[ok1])) else 0
  data.frame(n_units = nrow(u), n_unmatched = sum(is.na(m)), n_A0 = sum(ok0), max_diff_A0 = d0, n_A1 = sum(ok1), max_diff_A1 = d1, pass = d0 <= tol && d1 <= tol, stringsAsFactors = FALSE)
}

# L2D-CPL change (begin; replaces lines 1071-1248 of the original: the arguments, the sources of the protocol check, and the main function of stage C)
# The frame of stage C: the kept data sets of stage 1's unit step (the profile of R/kn_l2d_cpl_profile.R, one folder per group under --s1-dir), the data-set table of step C.4 for the stage of each data set (`first` for the timing stage,
# `main` for the rest), and the label folder --l2d-root, which holds the fit records of the new array (U0 is the variant L2d-U0; U2, U3, U4a and U4b are fitted there too) and, arranged by `link`, the truth objects.
# The set of a data set (the flag columns in_<set>): cpl: its level (event-free), <level>_chr (with the event), hng (the twin); cross-check: the wavelength w0p2, w0p4, w0p8 (stage 1's `bg-G`), w1p6.
kn_l2d_cpl_sets_of <- function(group, level_id, kind = KSC$kind) {
  s <- stats::setNames(rep(FALSE, length(KSC$strata)), names(KSC$strata))
  nm <- if (identical(kind, "xw")) c(`xw-0p2` = "w0p2", `xw-0p4` = "w0p4", `bg-G` = "w0p8", `xw-1p6` = "w1p6")[[group]] else if (identical(group, "cpl-hng")) "hng" else if (identical(group, "cpl-chr")) paste0(level_id, "_chr") else level_id
  if (is.null(nm) || is.na(nm) || !(nm %in% names(s))) stop(sprintf("the group %s / level %s belongs to no set of the %s reading", group, level_id, kind), call. = FALSE)
  s[[nm]] <- TRUE
  s
}
kn_l2d_score_args <- function(a) {
  opt <- function(k, d = NULL) if (k %in% a) a[match(k, a) + 1L] else d
  list(mode = a[1L], s1 = opt("--s1-dir"), run2 = opt("--run2-root"), l2d = opt("--l2d-root"), s4 = opt("--s4-root"), out = opt("--out"), part = as.integer(opt("--part", 1L)), of = as.integer(opt("--of", 1L)),
       failed_dir = opt("--failed-dir"), build = opt("--build-sha256"), datasets = opt("--datasets"), kind = opt("--kind", "cpl"), axis = opt("--axis"), prefit = opt("--prefit-dir"), of_given = "--of" %in% a, left_out = opt("--left-out"), tasks = opt("--tasks"),   # L2D_C.6bfix   # L2D_C.13_fix
       supersede = any(a %in% c("--supersede", "--force")))
}
# The standing stop "a hash that differs" (12): at its start every scoring job compares today's sha256 of every file this scorer sources with the protocol hash file (<root>/protocol_sha256.txt; lines `<sha256>  <path>`, the
# other lines are free text). A sourced file that is not listed is a stop too (the lesson of stage 6: the file must list every file a scoring job sources, the script itself included). `files`: paths relative to the study folder.
KSC_SOURCED <- c("R/kn_boot_guard.R", "R/kn_guard.R", "R/kn_split_guard.R", "R/kn_run2_lib.R", "R/kn_measures.R", "R/kn_d4_score_lib.R", "R/kn_d4_table_lib.R", "R/kn_d4b_score_lib.R", "R/kn_l1e_lib_Ver3.R",
                 "R/kn_l2d_cpl_lib.R", "R/kn_l2d_s6_checks_Ver2.R", "R/kn_l2d_cpl_prefit_Ver2.R", "R/kn_l2d_cpl_score_Ver3.R")   # L2D_C.6bfix   # L2D_C.13_fix
kn_l2d_protocol_check <- function(protocol_file, study = Sys.getenv("KN_STUDY"), files = KSC_SOURCED) {
  if (!file.exists(protocol_file)) stop(sprintf("stop: the protocol hash file %s does not exist (a stage-C scoring job compares the files it sources with it)", protocol_file), call. = FALSE)
  ln <- readLines(protocol_file, warn = FALSE); m <- regmatches(ln, regexec("^([0-9a-f]{64})  +(\\S+)$", ln))
  m <- m[lengths(m) == 3L]; listed <- stats::setNames(vapply(m, `[`, "", 2L), vapply(m, `[`, "", 3L))
  miss <- setdiff(files, names(listed)); if (length(miss)) stop(sprintf("stop: sourced file(s) not listed in the protocol hash file: %s", paste(miss, collapse = ", ")), call. = FALSE)
  today <- vapply(files, function(f) digest::digest(file = file.path(study, f), algo = "sha256"), "")
  bad <- files[today != unname(listed[files])]
  if (length(bad)) stop(sprintf("stop: a hash that differs from the protocol hash file: %s", paste(bad, collapse = ", ")), call. = FALSE)
  invisible(TRUE)
}
# L2D-CPL change (4 line(s) of the original are left out here: # L2D-S6 change end / # L2D-S4 fix1 begin /  / # Fix 7: the summary needs every part of the )
kn_l2d_parts_missing <- function(parts_dir, n) {
  want <- c(sprintf("fits_%03d.tsv.gz", seq_len(n)), sprintf("units_%03d.tsv.gz", seq_len(n)))
  want[!file.exists(file.path(parts_dir, want))]
}
# L2D-CPL change (1 line(s) of the original are left out here: # With --s1-dir: every kept data set of stage)
kn_l2d_frame_missing <- function(fits, kept_ids) setdiff(kept_ids, fits$dataset_id)
# L2D-CPL change (1 line(s) of the original are left out here: # L2D-S4 fix1 end)
kn_l2d_sc_read <- function(f) { kn_run2_assert_guard(); con <- if (grepl("\\.gz$", f)) gzfile(f, "rt") else file(f, "rt"); on.exit(close(con)); utils::read.delim(con, stringsAsFactors = FALSE, quote = "", comment.char = "", na.strings = "NA") }
# the records of the mode check of U4 (note 15.7) of one data set: the standard-start fit and the four starts of each setting; J = the final objective of the record's extra$l2d (NA when absent or not ok).
kn_l2d_cpl_modes_table <- function(root, ds, level_of, state_fn = kn_run2_row_state) {
  rows <- list(); std <- list()
  for (i in seq_len(nrow(ds))) {
    g <- ds[i, , drop = FALSE]
    for (fm in c("U4a", "U4b")) for (k in 0:4) {
      variant <- if (k == 0L) paste0("L2d-", fm) else sprintf("L2d-%s-m%d", fm, k)
      f <- kn_l2d_record_file(root, g$rate_id, kn_l2d_fit_id(g$dataset_id, "oracle", variant))
      refused <- k == 4L && kn_l2d_mode_refused_start(g$dataset_id, fm, "cpl")
      r <- if (file.exists(f) && file.exists(paste0(f, ".run.tsv"))) kn_l2d_read_rds(f) else NULL
      J <- if (is.null(r) || !identical(r$status, "ok")) NA_real_ else as.numeric(kn_l2d_get(r, "extra", "l2d", "objective"))
      if (length(J) != 1L || !is.finite(J)) J <- NA_real_
      fl <- if (!is.null(r) && identical(r$status, "ok")) kn_l2d_u4_flag(fm, as.numeric(kn_l2d_get(r, "extra", "l2d", "scale_dosage")), as.numeric(kn_l2d_get(r, "extra", "l2d", "scale_step"))) else NULL
      rows[[length(rows) + 1L]] <- data.frame(dataset_id = g$dataset_id, level_id = unname(level_of[g$dataset_id]), form = fm, k = k, variant = variant, J = J,
                                              status = if (!is.null(r) && refused) "refused_start_with_record" else if (refused) "refused_start" else if (is.null(r)) "absent" else r$status, refused_start = refused,
                                              structure_ok = if (is.null(r) || !identical(r$status, "ok")) NA else isTRUE(kn_l2d_get(r, "extra", "l2d", "structure_ok")),   # L2D_C.6bfix (finding 2: as stage 6's modes mode)
                                              total = if (is.null(fl)) NA_real_ else fl$total, share = if (is.null(fl)) NA_real_ else fl$share, flag = if (is.null(fl)) NA_character_ else fl$flag, kind = if (is.null(fl)) NA_character_ else fl$kind,
                                              branch = if (is.null(fl)) NA_character_ else fl$branch, stringsAsFactors = FALSE)
      if (k == 0L && fm == "U4a") std[[length(std) + 1L]] <- data.frame(dataset_id = g$dataset_id, saddle_stay = !is.null(fl) && isTRUE(fl$total > KL2DC$flags$T2a && abs(fl$share - 0.5) <= KL2DC$flags$delta), stringsAsFactors = FALSE)   # L2D_C.6bfix (finding 7: rule M's numbers, as R/kn_l2d_s6_checks_Ver2.R modes mode)
    }
  }
  list(tab = kn_l2d_bind(rows), standard = kn_l2d_bind(std))
}
# L2D-CPL change (1 line(s) of the original are left out here: # L2D-S6 change end)

# L2D_C.6bfix (begin; finding 4: the list of the data sets the cross-check's table maker left out)
# The data set ids of --left-out (the table maker's l2d_cpl_xw_left_out.tsv); only for the cross-check; character(0) when the option is not given.
kn_l2d_cpl_left_out <- function(A) {
  if (is.null(A$left_out)) return(character(0))
  if (!identical(A$kind, "xw")) stop("refused: --left-out is an option of the cross-check (--kind xw)", call. = FALSE)
  x <- kn_l2d_sc_read(if (grepl("^/", A$left_out)) A$left_out else file.path(Sys.getenv("KN_STUDY"), A$left_out))
  if (!("dataset_id" %in% names(x))) stop("stop: the left-out list has no column dataset_id", call. = FALSE)
  as.character(x$dataset_id)
}
# L2D_C.6bfix (end)
# L2D_C.13_fix (begin; the frame of the cross-check: the data sets of the rates lit1 to lit3 that its task table plans)
# The data set ids that the cross-check's task table plans (development rows, read through the guard). The table is --tasks FILE, or <l2d-root>/tables/tasks_l2d_cpl_xw.tsv (<l2d-root> = <label>/xw); it must exist.
kn_l2d_cpl_xw_planned <- function(A) {
  f <- if (!is.null(A$tasks)) (if (grepl("^/", A$tasks)) A$tasks else file.path(Sys.getenv("KN_STUDY"), A$tasks)) else file.path(A$l2d, "tables", "tasks_l2d_cpl_xw.tsv")
  if (!file.exists(f)) stop(sprintf("stop: the cross-check's task table %s does not exist (the frame of the unit step is the data sets it plans: give --tasks FILE)", f), call. = FALSE)
  x <- l2d_read_dev_tsv(f)
  if (!("dataset_id" %in% names(x)) || !nrow(x)) stop(sprintf("stop: the cross-check's task table %s has no column dataset_id or no development row", f), call. = FALSE)
  unique(as.character(x$dataset_id))
}
# The frame of the cross-check. `s1_rows`: the rows of stage 1's l2d_datasets.tsv of the four groups (development rows; kept or not); `planned`: ids of the task table; `left_ids`: the table maker's left-out list; `rates`: lit1 to lit3.
# Returns list(taken = the kept rows with a rate in `rates`, not left out; lines = what to print; table = data.frame(item, key, n); stop = the stop messages (character(0) when there is none)).
kn_l2d_cpl_xw_frame <- function(s1_rows, planned, left_ids = character(0), rates = KSC_BASE$rates) {
  kept <- s1_rows$kept %in% c(TRUE, "TRUE"); K <- s1_rows[kept, , drop = FALSE]
  in_rate <- K$rate_id %in% rates; K_in <- K[in_rate, , drop = FALSE]; K_out <- K[!in_rate, , drop = FALSE]
  taken <- K_in[!(K_in$dataset_id %in% left_ids), , drop = FALSE]
  planned <- unique(as.character(planned)); ids_t <- unique(taken$dataset_id); ids_k <- unique(K$dataset_id)
  stops <- character(0); nm <- function(x) paste(utils::head(sort(x, method = "radix"), 6L), collapse = ", ")
  extra <- setdiff(ids_t, planned)                              # taken, not planned: a stop
  if (length(extra)) stops <- c(stops, sprintf("stop: %d data set(s) the unit step would take are not in the cross-check's task table (frame: kept by stage 1, rate lit1 to lit3, not left out): %s", length(extra), nm(extra)))
  miss <- setdiff(intersect(planned, ids_k), ids_t)             # planned and kept by stage 1, not taken: a stop
  if (length(miss)) stops <- c(stops, sprintf("stop: %d planned data set(s) that stage 1 kept are not taken by the unit step (a rate outside lit1 to lit3, or on the left-out list): %s", length(miss), nm(miss)))
  nk <- setdiff(planned, ids_k)                                 # planned, not kept by stage 1: counted with stage 1's reason
  why <- if (length(nk)) { r <- if ("drop_reason" %in% names(s1_rows)) as.character(s1_rows$drop_reason[match(nk, s1_rows$dataset_id)]) else rep(NA_character_, length(nk)); r[is.na(r) | !nzchar(r)] <- "not in stage 1's table"; r } else character(0)
  by_rate <- if (nrow(K_out)) table(K_out$rate_id) else integer(0); by_why <- if (length(why)) table(why) else integer(0)
  lines <- c(sprintf("cross-check frame: %d data set(s) kept by stage 1 in the four groups; %d with a rate in %s; %d of them on the table maker's left-out list; %d taken", length(ids_k), length(unique(K_in$dataset_id)), paste(rates, collapse = ", "), length(unique(K_in$dataset_id)) - length(ids_t), length(ids_t)),
             sprintf("cross-check frame: %d kept data set(s) with another rate are NOT taken (by rate: %s)", length(unique(K_out$dataset_id)), if (length(by_rate)) paste(sprintf("%s %d", names(by_rate), as.integer(by_rate)), collapse = ", ") else "none"),
             sprintf("cross-check frame: the task table plans %d data set(s); %d taken; %d planned but not kept by stage 1 (by reason: %s)", length(planned), length(intersect(planned, ids_t)), length(nk), if (length(by_why)) paste(sprintf("%s %d", names(by_why), as.integer(by_why)), collapse = ", ") else "none"))
  tab <- data.frame(item = c("kept_stage1", "kept_rate_lit1_3", "left_out", "taken", "planned", "planned_taken", "planned_not_kept", rep("kept_not_taken_by_rate", length(by_rate)), rep("planned_not_kept_by_reason", length(by_why))),
                    key = c(rep("all", 7L), names(by_rate), names(by_why)),
                    n = c(length(ids_k), length(unique(K_in$dataset_id)), length(unique(K_in$dataset_id)) - length(ids_t), length(ids_t), length(planned), length(intersect(planned, ids_t)), length(nk), as.integer(by_rate), as.integer(by_why)), stringsAsFactors = FALSE)
  list(taken = taken, lines = lines, table = tab, stop = stops)
}
# L2D_C.13_fix (end)
# L2D_C.6bfix (begin; finding 9: the gate of 11.8 as a stop)
# `m3a`: kn_l2d_cpl_m3_after() or NULL. A miss of the gate (counts or coupling), or a gate that could not be made (no unit list of the group cpl, no base with a value), is stop S-C2 (r3 8.4 and 12): the line to print and TRUE.
kn_l2d_cpl_gate_after_stop <- function(m3a) {
  if (is.null(m3a) || is.null(m3a$gate)) return(list(stop = TRUE, line = "STOP S-C2: the gate of 11.8 (the realised coupling after the fits) could not be made: no stage-1 unit list of the group cpl under --s1-dir, or no base with a value"))
  if (!identical(m3a$gate$verdict, "PASS")) return(list(stop = TRUE, line = sprintf("STOP S-C2: the gate of 11.8 is a %s: no word, row or curve of this folder is to be issued before the main session has read it", m3a$gate$verdict)))
  list(stop = FALSE, line = NA_character_)
}
# L2D_C.6bfix (end)
# L2D_C.6bfix (begin; finding 2: the two stops of stage 6's mode check, carried over)
# `tab`: kn_l2d_cpl_modes_table()$tab. Stage 6's modes mode exits 1 (a) on a mode or standard fit whose status is ok and whose structure_ok is not TRUE (Tao's ruling: the structure check stops on every new fit; U3U4 13 item 4), and (b) on a
# refused m4 start that has a record (the table of tasks was not the note's). Returns list(stop, lines, table): the lines to print and write, and one row per stop item with its count and cases.
kn_l2d_cpl_modes_stops <- function(tab) {
  bad_struct <- which(tab$structure_ok %in% FALSE); ref_rec <- which(tab$status %in% "refused_start_with_record")
  cases <- function(ix) paste(utils::head(paste(tab$dataset_id, tab$variant)[ix], 6L), collapse = "; ")
  lines <- character(0)
  if (length(ref_rec)) lines <- c(lines, sprintf("STOP S-C2: %d refused start(s) have a record: the table of tasks was not the one of the note: %s", length(ref_rec), cases(ref_rec)))
  if (length(bad_struct)) lines <- c(lines, sprintf("STOP S-C2: %d fit(s) failed the structure check: %s", length(bad_struct), cases(bad_struct)))
  list(stop = length(lines) > 0L, lines = lines,
       table = data.frame(item = c("structure_not_ok", "refused_start_with_record"), n = c(length(bad_struct), length(ref_rec)), cases = c(cases(bad_struct), cases(ref_rec)), stringsAsFactors = FALSE))
}
# L2D_C.6bfix (end)

kn_l2d_score_main <- function(argv, tab = NULL) {
  A <- kn_l2d_score_args(argv)
  say <- function(...) cat(sprintf(...), "\n", sep = "")
  if (is.null(A$l2d)) stop("--l2d-root is required", call. = FALSE)
  if (is.na(A$mode) || !(A$mode %in% c("units", "summary", "modes"))) stop("usage: kn_l2d_cpl_score_Ver3.R units|summary|modes ...", call. = FALSE)   # L2D_C.6bfix   # L2D_C.13_fix
  if (!(A$kind %in% c("cpl", "xw"))) stop("--kind must be cpl or xw", call. = FALSE)
  KSC <<- kn_l2d_cpl_ksc(A$kind)
  if (identical(A$kind, "xw") && !identical(basename(sub("/+$", "", A$l2d)), "xw")) stop("refused: the cross-check's root is <label>/xw", call. = FALSE)
  root_label <- if (identical(A$kind, "xw")) dirname(sub("/+$", "", A$l2d)) else sub("/+$", "", A$l2d)
  if (!grepl("^l2d_cpl_[A-Za-z0-9_.-]+$", basename(root_label))) stop(sprintf("refused: %s is not a stage-C label folder (l2d_cpl_<date>)", A$l2d), call. = FALSE)
  if (isTRUE(A$supersede) || nzchar(Sys.getenv("KN_SUPERSEDE", ""))) stop("refused: --supersede, --force and KN_SUPERSEDE are not accepted: a stage-C label is never overwritten", call. = FALSE)
  A$out <- if (is.null(A$out)) file.path(A$l2d, "tables") else A$out
  kn_run2_assert_guard()
  kn_l2d_protocol_check(file.path(A$l2d, "protocol_sha256.txt"))                  # the standing stop "a hash that differs" (12), at the start of every scoring job
  s1_groups <- if (identical(A$kind, "xw")) c("xw-0p2", "xw-0p4", "bg-G", "xw-1p6") else KL2D$cpl_groups
  forms_checked <- c("U2", "U3", "U4a", "U4b")      # the new records the units job checks (seed, build); the cross-check's U2 may be stage 4's (carry: exempt by chk_f); a stage-C U2 record under <label>/xw is checked   # L2D_C.6bfix (finding 5)
  if (A$mode == "units") {
    if (is.null(A$s1) || is.null(A$run2)) stop("--s1-dir and --run2-root are required for units", call. = FALSE)
    s1 <- do.call(rbind, lapply(s1_groups, function(g) { f <- file.path(A$s1, g, "l2d_datasets.tsv"); if (file.exists(f)) l2d_read_dev_tsv(f) else NULL }))
    if (is.null(s1)) stop("stop: no stage-1 data-set table found under --s1-dir (the profile step of R/kn_l2d_cpl_profile.R has not run)", call. = FALSE)
    s1_rows <- s1   # L2D_C.13_fix
    s1 <- s1[s1$kept %in% c(TRUE, "TRUE"), , drop = FALSE]
    # L2D_C.6bfix (begin; finding 4: the data sets the table maker left out of the cross-check have no fits and are skipped)
    left_ids <- kn_l2d_cpl_left_out(A)
    if (length(left_ids)) { say("cross-check: %d data set(s) of the table maker's left-out list skipped", sum(unique(s1$dataset_id) %in% left_ids)); s1 <- s1[!(s1$dataset_id %in% left_ids), , drop = FALSE] }
    # L2D_C.6bfix (end)
    # L2D_C.13_fix (begin; the cross-check takes the data sets of lit1 to lit3 that its task table plans, in the unit step as in the summary)
    if (identical(A$kind, "xw")) {
      fr <- kn_l2d_cpl_xw_frame(s1_rows, kn_l2d_cpl_xw_planned(A), left_ids)
      for (l in fr$lines) say("%s", l)
      if (length(fr$stop)) stop(paste(fr$stop, collapse = "\n"), call. = FALSE)
      s1 <- fr$taken
    }
    # L2D_C.13_fix (end)
    ids <- sort(unique(s1$dataset_id), method = "radix"); mine <- ids[((seq_along(ids) - 1L) %% A$of) + 1L == A$part]
    say("score units part %d of %d: %d of %d data sets", A$part, A$of, length(mine), length(ids))
    B <- if (is.null(A$build)) kn_l2d_s6_build_sha256() else A$build
    U <- list(); L <- list(); D <- list(); F <- list(); SC <- list(); DE <- list(); bad_structure <- character(0); bad_seed <- character(0); bad_build <- character(0)
    s1_units <- do.call(rbind, lapply(s1_groups, function(g) {
      f <- file.path(A$s1, g, "l2d_units.tsv.gz"); if (!file.exists(f)) return(NULL)
      hd <- l2d_header(f); keep <- c("dataset_id", "split", "arm", "major", "chrom", "err_A0", "err_A1")
      cc <- rep("NULL", length(hd)); names(cc) <- hd; cc[intersect(keep, hd)] <- NA_character_; cc[intersect(keep, intersect(hd, KL2D$text_cols))] <- "character"
      u <- l2d_read_dev_tsv(f, cc); u[u$dataset_id %in% mine, , drop = FALSE]
    }))
    arms <- if (identical(A$kind, "xw")) "oracle" else c("oracle", "default")
    stage_of <- if (!is.null(tab) && "stage" %in% names(tab)) stats::setNames(as.character(tab$stage), tab$dataset_id) else character(0)
    for (id in mine) {
      kn_run2_assert_guard()
      row <- s1[s1$dataset_id == id, , drop = FALSE]
      if (nrow(row) != 1L) l2d_defect(sprintf("%s is not one kept data set of stage 1", id))
      lvl <- kn_l2d_cpl_level_of_condition(row$condition_id)
      stg <- if (id %in% names(stage_of)) stage_of[[id]] else NA_character_
      flags <- list(dataset_id = id, base_id = as.character(row$base_id), group = row$group, background = row$background, rate_id = row$rate_id, generator = row$generator, level_id = if (identical(A$kind, "xw")) NA_character_ else lvl,
                    stage = stg, table = if (identical(stg, "timing")) "first" else if (identical(A$kind, "xw")) "xw" else "main", in_pilot = TRUE, in_check = FALSE,
                    in_strata = stats::setNames(lapply(arms, function(a) kn_l2d_cpl_sets_of(row$group, lvl, A$kind)), arms))
      pr <- data.frame(dataset_id = id, view = c("oracle", "default"), variant = "default",
                       row_id = if (identical(A$kind, "xw")) kn_run2_fit_id(id, "karst", c("oracle", "default"), "default") else kn_run2_fit_id(id, "karst", c("oracle", "default"), "L2d-U0"), method = "karst", rate_id = row$rate_id, stringsAsFactors = FALSE)
      x <- l2d_load_dataset(row, pr, A$run2, FALSE)
      rd_new <- function(root, a, v) { fid <- kn_run2_fit_id(id, "karst", a, v); f <- kn_run2_out_file(root, list(kind = "fit", method = "karst", rate_id = row$rate_id, row_id = fid))
        list(id = fid, file = f, state = kn_run2_row_state(f), rec = if (l2d_exists2(f)) readRDS(f) else NULL, size = if (file.exists(f)) file.info(f)$size else NA_real_) }
      new <- list(); frows <- list()
      for (a in arms) {
        new[[a]] <- list()
        for (f in KSC$forms_new) {
          r <- rd_new(A$l2d, a, KSC$variant_of[[f]])
          carry <- FALSE
          if (f == "U2" && identical(A$kind, "xw") && !is.null(A$s4)) { r4 <- rd_new(A$s4, a, KSC$variant_of[[f]]); if (!is.null(r4$rec)) { r <- r4; carry <- TRUE } }   # the cross-check reads stage 4's U2 record where it exists (r3 8.5, review S10)
          new[[a]][[f]] <- r$rec
          frows[[length(frows) + 1L]] <- list(f = f, r = r, tbl = if (carry) "stage4" else flags$table, purp = if (carry) "L2d-s4" else if (identical(A$kind, "xw")) "L2d-cpl-xw" else "L2d-cpl-fit", arm = a, carry = carry)
        }
      }
      res <- tryCatch(kn_l2d_score_dataset(row, flags, arms, x, new), l2d_defect = function(e) e)
      if (inherits(res, "l2d_defect")) stop(conditionMessage(res), call. = FALSE)
      fr <- lapply(frows, function(z) {
        n_both <- if (is.null(res$units)) NA_integer_ else sum(res$units$class_p[res$units$form == "U0" & res$units$arm == z$arm] == "both")
        kn_l2d_fit_row(z$r$id, z$r$rec, z$r$state, x$fits[[z$arm]], z$r$size, flags, KSC$variant_of[[z$f]], z$purp, z$f, z$arm, NA_integer_, table = z$tbl, carry = z$carry, split = res$split[[z$arm]], n_both = n_both)
      })
      if (!is.null(res$units)) {
        s1u <- s1_units[s1_units$dataset_id == id, , drop = FALSE]
        sc <- kn_l2d_scorer_check(res$units, s1u)
        SC[[length(SC) + 1L]] <- cbind(data.frame(dataset_id = id, stringsAsFactors = FALSE), sc)
        if (!isTRUE(sc$pass)) stop(sprintf("%s: the scorer's U0 errors differ from stage 1's (A0 %.3g, A1 %.3g): a defect stop", id, sc$max_diff_A0, sc$max_diff_A1), call. = FALSE)
      }
      fb <- kn_l2d_bind(fr)
      if (!is.null(res$centre) && nrow(fb)) { fb$centre_diff <- res$centre$centre_diff[match(fb$fit_id, res$centre$fit_id)]; fb$centre_flag <- fb$centre_diff > 1e-9 }
      if (!is.null(res$units)) U[[length(U) + 1L]] <- res$units[, c(intersect(KSC_UNIT_COLS(), names(res$units)))]
      if (!is.null(res$later)) L[[length(L) + 1L]] <- res$later
      if (!is.null(res$d)) D[[length(D) + 1L]] <- res$d
      F[[length(F) + 1L]] <- fb
      chk_f <- fb$form_key %in% forms_checked & !(fb$carry %in% TRUE)
      bad_structure <- c(bad_structure, fb$fit_id[fb$form_key %in% c("U3", "U4a", "U4b") & fb$status %in% "ok" & !(fb$structure_ok %in% TRUE)])    # the structure check stops on every new fit (R9)
      bad_seed <- c(bad_seed, fb$fit_id[chk_f & fb$seed_equal_stored %in% FALSE])                                                                       # a seed, key or as_alfak seed unequal to U0's is a stop (note 3.4)
      bad_build <- c(bad_build, fb$fit_id[chk_f & fb$status %in% "ok" & !(fb$build_sha256 %in% B)])                                                      # a record whose build_sha256 is not <B> is a stop
      if (!is.null(res$derr)) DE[[length(DE) + 1L]] <- res$derr
      rm(x, new); invisible(gc(verbose = FALSE))
    }
    p <- file.path(A$out, "parts"); wr_part <- function(x, f) if (!is.null(x)) l2d_write_tsv(x, f)       # an empty part is not written (the summary reads the parts that exist)
    wr_part(kn_l2d_bind(U), file.path(p, sprintf("units_%03d.tsv.gz", A$part))); wr_part(kn_l2d_bind(L), file.path(p, sprintf("later_%03d.tsv.gz", A$part)))
    wr_part(kn_l2d_bind(D), file.path(p, sprintf("dscores_%03d.tsv.gz", A$part))); wr_part(kn_l2d_bind(F), file.path(p, sprintf("fits_%03d.tsv.gz", A$part)))
    wr_part(kn_l2d_bind(SC), file.path(p, sprintf("chk_scorer_%03d.tsv", A$part)))
    wr_part(kn_l2d_bind(DE), file.path(p, sprintf("d_errors_%03d.tsv", A$part)))
    say("part %d written", A$part)
    if (length(bad_structure)) stop(sprintf("STOP: %d new record(s) failed the structure check or lack its result (a post-fit error included), e.g. %s", length(bad_structure), paste(utils::head(bad_structure, 3L), collapse = "; ")), call. = FALSE)
    if (length(bad_seed)) stop(sprintf("STOP: %d new record(s) carry another seed, seed key or as_alfak seed than the U0 record (note 3.4), e.g. %s", length(bad_seed), paste(utils::head(bad_seed, 3L), collapse = "; ")), call. = FALSE)
    if (length(bad_build)) stop(sprintf("STOP: %d new record(s) carry another build_sha256 than the library's, e.g. %s", length(bad_build), paste(utils::head(bad_build, 3L), collapse = "; ")), call. = FALSE)
    return(invisible(0L))
  }
  if (A$mode == "modes") {
    if (is.null(tab)) stop("--datasets (the data-set table of step C.4, through the guard) is required for modes", call. = FALSE)
    ds <- tab[tab$stage == "timing" & tab$group == "cpl", , drop = FALSE]
    level_of <- stats::setNames(ds$cpl_level_id, ds$dataset_id)
    mt <- kn_l2d_cpl_modes_table(A$l2d, ds, level_of)
    rd <- kn_l2d_cpl_modes_reading(mt$tab, mt$standard)
    mstop <- kn_l2d_cpl_modes_stops(mt$tab)   # L2D_C.6bfix (finding 2)
    out <- A$out
    l2d_write_tsv(mt$tab, file.path(out, "l2d_cpl_modes_tab.tsv")); l2d_write_tsv(rd$per, file.path(out, "l2d_cpl_modes_per.tsv")); l2d_write_tsv(rd$counts, file.path(out, "l2d_cpl_modes_counts.tsv"))
    med <- stats::aggregate(cbind(total, share) ~ level_id + form, data = mt$tab[mt$tab$k == 0L & is.finite(mt$tab$total), ], FUN = stats::median)
    fl <- as.data.frame(table(level_id = mt$tab$level_id[mt$tab$k == 0L], form = mt$tab$form[mt$tab$k == 0L], flag = mt$tab$flag[mt$tab$k == 0L], useNA = "ifany"), stringsAsFactors = FALSE)
    l2d_write_tsv(med, file.path(out, "l2d_cpl_modes_standard_medians.tsv")); l2d_write_tsv(fl, file.path(out, "l2d_cpl_modes_standard_flags.tsv"))
    # L2D_C.6bfix (begin; finding 2: the stops are in the verdict and the exit)
    l2d_write_tsv(mstop$table, file.path(out, "l2d_cpl_modes_stops.tsv"))
    writeLines(c(rd$message, mstop$lines), file.path(out, "l2d_cpl_modes_verdict.txt")); say("%s", rd$message); for (l in mstop$lines) say("%s", l); print(rd$counts)
    return(invisible(if (isTRUE(rd$stop) || isTRUE(mstop$stop)) 1L else 0L))
    # L2D_C.6bfix (end)
  }
  # ---- summary ----
  n_parts <- if (isTRUE(A$of_given)) A$of else KSC$n_parts
  miss <- kn_l2d_parts_missing(file.path(A$out, "parts"), n_parts)
  if (length(miss)) stop(sprintf("stop: the summary needs all %d parts of job units and %d file(s) are missing (%s%s): run those parts again, or give --of N if the units job ran with N parts", n_parts, length(miss), paste(utils::head(miss, 6L), collapse = ", "), if (length(miss) > 6L) ", ..." else ""), call. = FALSE)
  fs <- function(pat) sort(list.files(file.path(A$out, "parts"), pattern = pat, full.names = TRUE))
  rd_all <- function(pat) { l <- lapply(fs(pat), kn_l2d_sc_read); l <- Filter(function(z) nrow(z) > 0L, l); if (length(l)) do.call(rbind, l) else NULL }
  U <- rd_all("^units_"); later <- rd_all("^later_"); dsc <- rd_all("^dscores_"); fits <- rd_all("^fits_")
  if (is.null(U) || is.null(fits)) stop("no parts found under ", file.path(A$out, "parts"), call. = FALSE)
  s1k <- NULL; xw_fr <- NULL   # L2D_C.13_fix
  if (!is.null(A$s1)) {                                           # every kept data set of stage 1 has its fits in the table
    s1k <- do.call(rbind, lapply(s1_groups, function(g) { f <- file.path(A$s1, g, "l2d_datasets.tsv"); if (file.exists(f)) l2d_read_dev_tsv(f) else NULL }))
    left_ids <- kn_l2d_cpl_left_out(A)   # L2D_C.6bfix (finding 4)
    kept_ids <- setdiff(unique(s1k$dataset_id[s1k$kept %in% c(TRUE, "TRUE")]), left_ids)   # L2D_C.13_fix
    # L2D_C.13_fix (begin; the cross-check's frame: kept by stage 1, rate lit1 to lit3, not left out, planned by the task table; the fits table holds no other data set)
    if (identical(A$kind, "xw")) {
      xw_fr <- kn_l2d_cpl_xw_frame(s1k, kn_l2d_cpl_xw_planned(A), left_ids)
      for (l in xw_fr$lines) say("%s", l)
      if (length(xw_fr$stop)) stop(paste(xw_fr$stop, collapse = "\n"), call. = FALSE)
      kept_ids <- unique(xw_fr$taken$dataset_id)
      extra_fit <- setdiff(unique(fits$dataset_id), kept_ids)
      if (length(extra_fit)) stop(sprintf("stop: the parts hold fit rows of %d data set(s) outside the cross-check's frame (e.g. %s): the parts come from another frame", length(extra_fit), paste(utils::head(sort(extra_fit, method = "radix"), 3L), collapse = ", ")), call. = FALSE)
    }
    # L2D_C.13_fix (end)
    lost <- kn_l2d_frame_missing(fits, kept_ids)   # L2D_C.6bfix (finding 4: the left-out data sets have no fits by design)   # L2D_C.13_fix
    if (length(lost)) stop(sprintf("stop: %d kept data set(s) of stage 1 have no fit row in the parts (e.g. %s)", length(lost), paste(utils::head(lost, 3L), collapse = ", ")), call. = FALSE)
  }
  for (cn in c("in_pilot", "in_check", "carry", paste0("in_", names(KSC$strata)))) fits[[cn]] <- fits[[cn]] %in% c(TRUE, "TRUE")
  for (cn in paste0("in_", names(KSC$strata))) { U[[cn]] <- U[[cn]] %in% c(TRUE, "TRUE"); if (!is.null(later)) later[[cn]] <- later[[cn]] %in% c(TRUE, "TRUE") }
  U$in_pilot <- U$in_pilot %in% c(TRUE, "TRUE"); if (!is.null(later)) later$arm <- as.character(later$arm)
  for (cn in c("has_value", "in_pair", "in_common", "gain_obs", "loss_obs", "gain_info", "loss_info", "gain_is_major", "loss_is_major", "is_founder", "evt_unit")) U[[cn]] <- U[[cn]] %in% c(TRUE, "TRUE")
  U$is_form_ref <- ifelse(is.na(U$is_form_ref), NA, U$is_form_ref %in% c(TRUE, "TRUE"))
  ff <- if (is.null(A$failed_dir) || !dir.exists(A$failed_dir)) character(0) else unlist(lapply(list.files(A$failed_dir, pattern = "^tasks_l2d_cpl_.*__rows\\.tsv$", full.names = TRUE), function(f) { x <- kn_l2d_sc_read(f); as.character(x$row_id[x$final %in% c(TRUE, "TRUE")]) }))
  fits$file_state[fits$fit_id %in% ff & !(fits$file_state %in% c("ok", "error"))] <- "failed_final"
  say("summary (%s): %d unit rows, %d fits, %d later rows", A$kind, nrow(U), nrow(fits), if (is.null(later)) 0L else nrow(later))
  S <- kn_l2d_s6_summarise(U, fits, later, dsc, progress = function(p) say("  %s done", p))
  meta <- unique(fits[, c("dataset_id", "arm", "generator", paste0("in_", names(KSC$strata)))])
  Dt <- if (!is.null(dsc)) kn_l2d_d_tables(dsc, meta) else NULL
  cell <- kn_l2d_bind(list(S$cell, if (!is.null(Dt)) Dt$cell)); base <- kn_l2d_bind(list(S$base, if (!is.null(Dt)) Dt$base))
  if (is.null(cell) || !nrow(cell)) stop("stop: no cell of the reading has a base value (no base has 20 sides from 3 data sets): there is nothing to read", call. = FALSE)   # L2D-CPL change
  words <- kn_l2d_words_table(cell); rows <- kn_l2d_rows_table(cell, fits, U); sign <- kn_l2d_sign_table(cell); share <- kn_l2d_s6_share_table(fits)
  out <- A$out
  l2d_write_tsv(U, file.path(out, "l2d_cpl_units.tsv.gz")); l2d_write_tsv(fits, file.path(out, "l2d_cpl_fits.tsv")); if (!is.null(later)) l2d_write_tsv(later, file.path(out, "l2d_cpl_later.tsv.gz"))
  if (!is.null(dsc)) l2d_write_tsv(dsc, file.path(out, "l2d_cpl_dscores.tsv.gz"))
  l2d_write_tsv(base, file.path(out, "l2d_cpl_base.tsv.gz")); l2d_write_tsv(cell, file.path(out, "l2d_cpl_cell.tsv")); if (!is.null(words)) l2d_write_tsv(words, file.path(out, "l2d_cpl_words.tsv"))
  l2d_write_tsv(rows, file.path(out, "l2d_cpl_rows.tsv")); de <- rd_all("^d_errors_"); if (!is.null(de)) l2d_write_tsv(de, file.path(out, "l2d_cpl_d_errors.tsv")); if (!is.null(S$evt)) l2d_write_tsv(S$evt, file.path(out, "l2d_cpl_evt.tsv")); if (!is.null(S$m6)) l2d_write_tsv(S$m6, file.path(out, "l2d_cpl_m6.tsv"))
  if (!is.null(sign)) l2d_write_tsv(sign, file.path(out, "l2d_cpl_sign.tsv"))
  if (!is.null(share)) l2d_write_tsv(share, file.path(out, "l2d_cpl_share.tsv"))
  if (!is.null(S$coupling)) l2d_write_tsv(cbind(S$coupling[, c("stratum_set", "arm", "rate_set", "split_by", "level", "form", "n_rows", "corr_g", "corr_net")]), file.path(out, "l2d_cpl_coupling_corr.tsv"))
  cp <- cell[grepl("^m[23]_(slope|net|g|split)$", cell$measure), , drop = FALSE]; if (nrow(cp)) l2d_write_tsv(cp, file.path(out, "l2d_cpl_coupling.tsv"))
  m7 <- kn_l2d_m7_summary(later); if (!is.null(m7)) l2d_write_tsv(m7, file.path(out, "l2d_cpl_m7.tsv"))
  hl <- kn_l2d_health(fits); if (!is.null(hl)) l2d_write_tsv(hl, file.path(out, "l2d_cpl_health.tsv"))
  ct <- kn_l2d_counts(fits, U); if (!is.null(ct)) l2d_write_tsv(ct, file.path(out, "l2d_cpl_counts.tsv"))
  if (!is.null(Dt) && !is.null(Dt$pairs)) l2d_write_tsv(Dt$pairs, file.path(out, "l2d_cpl_d.tsv.gz"))
  chk <- rd_all("^chk_scorer_"); lines <- character(0)
  if (!is.null(chk)) lines <- c(lines, sprintf("U0 against stage 1: %d data set(s) checked, %d failed (err_unf = err_A0 to 1e-12)", nrow(chk), sum(!(chk$pass %in% c(TRUE, "TRUE")))))
  lines <- c(lines, "scorer against stage 3: not applicable in stage C (stage 3's numbers belong to the study's landscapes)",
             sprintf("new records: %d fit(s) checked by the units jobs (domain, seed, seed key, as_alfak seed, structure, build and beta_given: a difference stops the job)", sum(fits$status %in% "ok" & fits$form_key %in% c("U2", "U3", "U4a", "U4b"))),
             "R_d: n_nodes_d equal under the two forms of every pair on every data set (a difference stops the summary)")
  gate_stop <- FALSE   # L2D_C.6bfix (finding 9)
  if (identical(A$kind, "xw")) {
    writeLines("The wavelength changes ruggedness and coupling together.", file.path(out, "l2d_cpl_xw_note.txt"))
    lines <- c(lines, "cross-check: read by wavelength, never pooled with a level and never part of the curve; the wavelength changes ruggedness and coupling together.")
    # L2D_C.13_fix (begin; the frame of the cross-check beside the checks)
    if (!is.null(xw_fr)) { lines <- c(lines, xw_fr$lines); l2d_write_tsv(xw_fr$table, file.path(out, "l2d_cpl_xw_frame.tsv")) } else lines <- c(lines, "cross-check frame: not checked against the task table (no --s1-dir)")
    # L2D_C.13_fix (end)
    mr <- rows[rows$main, , drop = FALSE]
  } else {
    # the curve (note 14.2), the realised coupling after the fits (11.8) and the predictions of record (13)
    ax <- if (!is.null(A$axis)) kn_l2d_sc_read(A$axis) else NULL
    if (is.null(ax)) { lines <- c(lines, "the curve: not made (--axis, the axis table of the pre-fit step, is not given)") }
    else {
      ax$base_id <- as.character(ax$base_id)
      lvl_sets <- stats::setNames(KSCC$levels, KSCC$levels)
      lev_of <- if (!is.null(s1k)) stats::setNames(kn_l2d_cpl_level_of_condition(s1k$condition_id), s1k$dataset_id) else stats::setNames(fits$level_id[!duplicated(fits$dataset_id)], fits$dataset_id[!duplicated(fits$dataset_id)])
      s1u <- NULL
      if (!is.null(A$s1)) s1u <- do.call(rbind, lapply("cpl", function(g) { f <- file.path(A$s1, g, "l2d_units.tsv.gz"); if (file.exists(f)) l2d_read_dev_tsv(f) else NULL }))
      m3a <- if (is.null(s1u)) NULL else kn_l2d_cpl_m3_after(s1u, lev_of, ax)
      if (!is.null(m3a)) { l2d_write_tsv(m3a$cell, file.path(out, "l2d_cpl_m3_after_cell.tsv")); if (!is.null(m3a$base)) l2d_write_tsv(m3a$base, file.path(out, "l2d_cpl_m3_after_base.tsv"))
        if (!is.null(m3a$gate)) { writeLines(m3a$gate$text, file.path(out, "l2d_cpl_gate_after.txt")); lines <- c(lines, paste("realised coupling after the fits (11.8):", m3a$gate$text)) } }
      # L2D_C.6bfix (begin; finding 9: a miss of the gate of 11.8, or a gate that could not be made, is stop S-C2)
      gs <- kn_l2d_cpl_gate_after_stop(m3a); if (gs$stop) { gate_stop <- TRUE; lines <- c(lines, gs$line) }
      # L2D_C.6bfix (end)
      realised <- if (!is.null(m3a) && !is.null(m3a$base)) { b <- m3a$base[m3a$base$measure == "m3_split", , drop = FALSE]; data.frame(base_id = as.character(b$base_id), level_id = b$level_id, axis = b$value, stringsAsFactors = FALSE) } else NULL
      sets_main <- stats::setNames(kn_l2d_cpl_set_of(KSCC$levels, FALSE), KSCC$levels)
      cw <- kn_l2d_cpl_curve_words(words, sets_main, "oracle"); l2d_write_tsv(cw, file.path(out, "l2d_cpl_curve_words.tsv"))
      sen <- kn_l2d_cpl_curve_sentences(cw); if (!is.null(sen)) l2d_write_tsv(sen, file.path(out, "l2d_cpl_curve_sentences.tsv"))
      cwd <- kn_l2d_cpl_curve_words(words, sets_main, "default"); if (!is.null(cwd)) l2d_write_tsv(cwd, file.path(out, "l2d_cpl_curve_words_default_arm.tsv"))
      cwe <- kn_l2d_cpl_curve_words(words, stats::setNames(kn_l2d_cpl_set_of(KSCC$levels, TRUE), KSCC$levels), "oracle"); if (!is.null(cwe)) l2d_write_tsv(cwe, file.path(out, "l2d_cpl_curve_words_event.tsv"))
      tr <- kn_l2d_bind(list(kn_l2d_cpl_trends(base, ax, "oracle", "cpl", realised = realised), kn_l2d_cpl_trends(base, ax, "default", "cpl"), kn_l2d_cpl_trends(base, ax, "oracle", "cpl-chr"))); if (!is.null(tr)) l2d_write_tsv(tr, file.path(out, "l2d_cpl_curve_trends.tsv"))
      u0a <- kn_l2d_bind(list(kn_l2d_cpl_u0_adapt(base, ax, "oracle", "cpl"), kn_l2d_cpl_u0_adapt(base, ax, "default", "cpl"))); l2d_write_tsv(u0a, file.path(out, "l2d_cpl_curve_u0.tsv"))
      u4 <- lapply(list(c("oracle", "cpl"), c("default", "cpl"), c("oracle", "cpl-chr")), function(z) kn_l2d_cpl_u4(fits, ax, z[1L], z[2L]))
      u4l <- kn_l2d_bind(lapply(u4, function(z) z$levels)); u4w <- kn_l2d_bind(lapply(u4, function(z) z$words)); u4b <- kn_l2d_bind(lapply(u4, function(z) z$beside))
      if (!is.null(u4l)) l2d_write_tsv(u4l, file.path(out, "l2d_cpl_curve_u4_levels.tsv")); if (!is.null(u4w)) l2d_write_tsv(u4w, file.path(out, "l2d_cpl_curve_u4_words.tsv")); if (!is.null(u4b)) l2d_write_tsv(u4b, file.path(out, "l2d_cpl_curve_u4_beside.tsv"))
      u4main <- if (is.null(u4w)) NULL else u4w[u4w$arm == "oracle" & u4w$condition == "cpl", , drop = FALSE]
      rs <- if (is.null(share)) NULL else kn_l2d_cpl_R_sentences(share, u4main, lvl_sets); if (!is.null(rs)) { l2d_write_tsv(rs, file.path(out, "l2d_cpl_curve_R.tsv")); lines <- c(lines, unique(rs$sentence)) }   # L2D_C.6bfix (finding 1: one line per distinct sentence)
      pr <- kn_l2d_cpl_predictions(fits, ax); if (!is.null(pr)) l2d_write_tsv(pr, file.path(out, "l2d_cpl_predictions.tsv"))
      adapt <- u0a$word[u0a$arm == "oracle"][1L] == "U0's fitted coupling follows the truth"
      pc <- kn_l2d_cpl_cu_predictions(cw, adapt); if (!is.null(pc)) l2d_write_tsv(pc, file.path(out, "l2d_cpl_predictions_cu.tsv"))
      # the coordinates beside every level: the axis value (median over bases), M3pre, M3 after the fits, and the words
      mp <- if (!is.null(A$prefit) && file.exists(file.path(A$prefit, "prefit_cell.tsv"))) kn_l2d_sc_read(file.path(A$prefit, "prefit_cell.tsv")) else NULL
      co <- data.frame(level_id = KSCC$levels, axis_median = vapply(KSCC$levels, function(l) stats::median(ax$axis[ax$level_id == l]), 0), stringsAsFactors = FALSE)
      co$m3pre_split <- if (is.null(mp)) NA_real_ else mp$median[match(paste("cpl", co$level_id, "m3_split"), paste(mp$group, mp$level_id, mp$measure))]
      co$m3_split_after <- if (is.null(m3a)) NA_real_ else m3a$cell$median[match(paste(co$level_id, "m3_split"), paste(m3a$cell$level_id, m3a$cell$measure))]
      l2d_write_tsv(co, file.path(out, "l2d_cpl_coordinates.tsv"))
      lines <- c(lines, sprintf("the curve: %d levels, axis table of %d base-level rows; every reading is a table l2d_cpl_curve_*.tsv", length(KSCC$levels), nrow(ax)))
    }
    mr <- rows[rows$main, , drop = FALSE]
  }
  if (length(left_ids_s <- kn_l2d_cpl_left_out(A))) lines <- c(lines, sprintf("cross-check: %d data set(s) left out by the table maker (no usable stored default record in both arms): %s", length(left_ids_s), paste(utils::head(left_ids_s, 6L), collapse = ", ")))   # L2D_C.6bfix (finding 4)
  writeLines(lines, file.path(out, "l2d_cpl_checks.txt")); for (l in lines) say("%s", l)
  say("share table (R, displacement): the main reading is `saddle` = out (the fits of kind saddle left out); `in` is read beside (Tao at S-6a, 2026-12-20)")
  print(mr[, intersect(c("level_id", "reading", "form", "n_planned", "share_failed", "n_base_Cu", "n_base_Ci", "word_Cu", "word_Ci", "row"), names(mr))])
  for (s in mr$sentence) say("%s", s)
  if (!is.null(de)) say("package D: %d error(s) of km_edge_truth / km_fit_measures dropped a form's scores (l2d_cpl_d_errors.tsv)", nrow(de))
  invisible(if (any(rows$row[rows$main] == "not_readable") || gate_stop) 1L else 0L)   # L2D_C.6bfix (finding 9)
}

local({
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  if (!is.na(this) && identical(basename(this), "kn_l2d_cpl_score_Ver3.R")) {   # L2D_C.6bfix   # L2D_C.13_fix
    Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
    source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) kn_guard first
    suppressPackageStartupMessages(library(digest))                                   # (2) packages and sources
    if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
    for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_measures.R", "kn_d4_score_lib.R", "kn_d4_table_lib.R", "kn_d4b_score_lib.R", "kn_l1e_lib_Ver3.R", "kn_l2d_cpl_lib.R", "kn_l2d_s6_checks_Ver2.R", "kn_l2d_cpl_prefit_Ver2.R"))   # L2D_C.6bfix
      source(file.path(Sys.getenv("KN_STUDY"), "R", f))
    argv <- commandArgs(trailingOnly = TRUE)
    f_ds <- if ("--datasets" %in% argv) { p <- argv[match("--datasets", argv) + 1L]; if (grepl("^/", p)) p else file.path(Sys.getenv("KN_STUDY"), p) } else NULL
    tab <- if (!is.null(f_ds)) kn_split_guard_start(f_ds) else NULL                       # (3) the guard, LAST: the data-set table through it
    if (is.null(tab)) kn_split_guard_start()
    if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)
    quit(status = kn_l2d_score_main(argv, tab))
  }
})
# L2D-CPL change (end)
