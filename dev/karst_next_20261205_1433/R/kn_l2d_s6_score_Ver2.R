# Ver2 (fix round of L2D_6.3 after audit 6.5, log/L2D_6.5.md; R/kn_l2d_s6_score.R is unchanged). Every changed line is marked `L2D-S6 fix1`; the marks of Ver1 (`L2D-S6 change`) stay. Changes: file names (Ver2 files), M1 (the scorer check against stage 3 judges bases from stage 4's carry table, pair set against pair set), S3 (the displacement in thirds of n_both).
# L2D-S6 change (begin; replaces lines 1-56 of the original)
# kn_l2d_s6_score_Ver2.R -- the measures, the reading rule and the tables of the fits of stage 6 of line L2d (step 6.3, code A).   # L2D-S6 fix1
# A MARKED COPY of R/kn_l2d_s4_score_Ver2.R (stage 4's scorer, sha256 7fd4e068e6a52618cf2b5f2b1f179e0650dad83cb3fda8911e68528757cbfc3d; the version in force, from the list of stage 4's code set in
# design/D2d_U3U4_r2.md 15.1). Every change is marked `L2D-S6 change` (one line, or a block between `L2D-S6 change (begin)` and `L2D-S6 change (end)`); every other line is stage 4's, unchanged
# (the markers of stage 4 that stand in those lines are stage 4's own).
# Specification: design/D2d_U3U4_r2.md (sha256 083f41fe2e9c026d210a9c741d7444028872b622a2863ffdbf9e3ca7a4fdcb27), section 14; PLAN_L2d_AMENDMENT_3_r3.md (sha256
# fc19a493724ab69c3fc07dc2a222681824271f3236ca2a4216ac1ecc93fa9416) section 6. Tao at S-6a (2026-12-20): D1 (i), candidate I; D4 (a) is the rule of record; p = 0.5 and 0.1 (D13); the main reading of
# R and of the displacement is without the fits of kind `saddle`, the other beside (note 8.4).
#
#   Rscript R/kn_l2d_s6_score_Ver2.R units   --s1-dir DIR --run2-root DIR --l2d-root DIR --s3-dir DIR --s4-root DIR --part K --of N [--hng-list FILE] [--out DIR]   # L2D-S6 fix1
#   Rscript R/kn_l2d_s6_score_Ver2.R summary --l2d-root DIR [--s3-dir DIR] [--s4-root DIR] [--s1-dir DIR] [--out DIR] [--failed-dir DIR] [--of N]   # L2D-S6 fix1 (M1)   # L2D-S6 fix1
#     units    One part (data set i of the sorted list of the pilot's data sets goes to part ((i - 1) mod N) + 1) of the per-unit work: for each data set, arm and form (U0 = the stored default fit, U2 =
#              stage 4's record, read only; U3, U4a, U4b = the new records) the units of stage 1 with the fitted steps of that form, the common set of the five forms, the pair set of each form with U0, the levels,
#              the errors, the hinge, the class of D1, M7's rows, package D's measures and one row per planned fit. Reads, through the guard, stage 1's l2d_datasets.tsv, the truth object, the stored default
#              records, the new records and the target record. Writes <out>/parts/*_<K>.tsv.gz.
#     summary  Reads the parts and writes the summary tables of 14.2: l2d_s6_units, _later, _fits, _dscores (the four tables the re-computation reads), _base, _cell, _words, _rows, _evt, _sign, _m6, _m7,
#              _health, _counts, _share, _coupling, _chk_scorer and l2d_s6_checks.txt. Everything in them is a function of the first four. Exit 1 when a reading is `not_readable`.
# Sources stage 1's library (R/kn_l2d_lib_Ver3.R; not edited) and R/kn_l2d_s6_checks_Ver2.R (the share functions and the flags). No table written here has a column named `split` (the guard's own   # L2D-S6 fix1
# column); the split of a cell is the column `split_by`.
# Setup order of rule 1 (PLAN_Ver5 section 5): kn_guard first, packages and sources, kn_split_guard_start() LAST; kn_run2_assert_guard() before every read.

KSC <- list(
  version = "L2d stage-6 scorer Ver1 (design/D2d_U3U4_r2.md 083f41fe)",
  forms = c("U0", "U2", "U3", "U4a", "U4b"), forms_new = c("U2", "U3", "U4a", "U4b"), forms_row = c("U3", "U4a", "U4b"),
  variant_of = c(U0 = "default", U2 = "L2d-U2", U3 = "L2d-U3", U4a = "L2d-U4a", U4b = "L2d-U4b"),
  # a form against U0 (the primary pairs, on the common set and beside on the form's pair set) and the forms against each other (common set only; the second form is the denominator)
  vs_u0 = c("U2", "U3", "U4a", "U4b"), direct = list(c("U3", "U2"), c("U4a", "U3"), c("U4b", "U4a")),
  t_u = 0.05, t_i = 0.02, fail_share = 0.05, min_bases_row = 10L, min_one_sided = 200L,
  min_sides = 20L, min_ds = 3L, min_base_cell = 5L, base_lt10 = 10L, n_boot = 10000L,
  evt_min_units = 100L, evt_min_units_base_alt = 10L,
  x_bins = c("lt0.05", "0.05-0.25", "ge0.25"),
  rate_sets = list(`lit1-3` = c("lit1", "lit2", "lit3"), lit1 = "lit1", lit2 = "lit2", lit3 = "lit3"), rates = c("lit1", "lit2", "lit3"),
  # stage 3's strata (its selection table): avg = avg_core + avg_ext; the cells are (stratum set, arm, rate set); hng only when the rule of 5.1 drew it
  strata = list(avg = c("avg_core", "avg_ext"), avg_core = "avg_core", evt = "evt", bkg = "bkg", hng = "hng"),
  cells = list(list(set = "avg", arm = "oracle", rate_set = "lit1-3", rates = c("lit1", "lit2", "lit3")), list(set = "avg", arm = "oracle", rate_set = "lit1", rates = "lit1"),
               list(set = "avg", arm = "oracle", rate_set = "lit2", rates = "lit2"), list(set = "avg", arm = "oracle", rate_set = "lit3", rates = "lit3"),
               list(set = "avg_core", arm = "oracle", rate_set = "lit1-3", rates = c("lit1", "lit2", "lit3")), list(set = "avg_core", arm = "default", rate_set = "lit1-3", rates = c("lit1", "lit2", "lit3")),
               list(set = "evt", arm = "oracle", rate_set = "lit1-3", rates = c("lit1", "lit2", "lit3")), list(set = "bkg", arm = "oracle", rate_set = "lit1-3", rates = c("lit1", "lit2", "lit3")),
               list(set = "hng", arm = "oracle", rate_set = "lit1-3", rates = c("lit1", "lit2", "lit3"))),
  split_cell = 1L,                                    # the splits are made on the main cell only (avg, oracle, lit1-3)
  groups = c("iso", "chr", "ctx", "bg-G", "bg-MG"),
  evt_marks = c("none", "informed", "both"), generators = c("abm_alfak", "abm_karst"), hinge_levels = c("at_hinge", "off_hinge"), hinge_major_levels = c("major", "not_major"),
  d1_classes = c("fwd", "back", "both", "none"),
  rd_min_nodes = 20L, rd_min_ds = 3L, pair_loss_flag = 0.05, near_bound = 0.005, ok_tol = 1e-10,
  r_min_ds = 3L, r_min_g0 = 0.1,                      # R: a base has a value with at least 3 data sets and a mean silent-data gap of at least 0.1 (r3 6.4)
  # the readings (each filled in force and strict; only `main` in force is the main reading); the beside readings of r3 6.4
  readings = data.frame(reading = c("main", "default_arm", "core_oracle", "evt", "bkg", "hng", "iso", "chr", "ctx", "lit1", "lit2", "lit3"),
                        set = c("avg", "avg_core", "avg_core", "evt", "bkg", "hng", rep("avg", 6L)),
                        arm = c("oracle", "default", rep("oracle", 10L)),
                        rate_set = c(rep("lit1-3", 9L), "lit1", "lit2", "lit3"),
                        split_by = c(rep("none", 6L), rep("group", 3L), rep("none", 3L)),
                        level = c(rep("all", 6L), "iso", "chr", "ctx", rep("all", 3L)), stringsAsFactors = FALSE),
  n_parts = 20L,
  stage6_purposes = c("L2d-s6-check", "L2d-s6-modes", "L2d-s6-pilot")
)
# L2D-S6 change (end)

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
            "in_avg", "in_avg_core", "in_evt", "in_bkg", "in_hng")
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
  paste("d1|table|l2d_s6|cell", stratum_set, arm, rate_set, unit_set, split, level, form, measure, sep = "|")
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
    cells <- if (ci == KSC$split_cell) kn_l2d_s6_splits(W) else list(list(split = "none", level = "all"))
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
      if (any(Uf$group %in% c("chr", "ctx"))) {
        Uf$arm <- arm
        m6 <- l2d_m6_table(Uf)
        if (!is.null(m6)) m6_rows[[length(m6_rows) + 1L]] <- cbind(stratum_set = gs, arm = arm, rate_set = rs, form = f, m6)
      }
    }
    # Tao's point: the one-sided units whose informed side is an event neighbour; the mark, the units at the reference, the hinge, the base rule of 20 units / 3 data sets or of 10 units
    if (gs %in% c("avg", "evt")) for (mk in c("all", "informed", "both")) for (atr in c("all", "yes")) for (hg in c("all", KSC$hinge_levels)) for (rule in c("20 units, 3 data sets", "10 units")) for (sc in c("raw", "net")) for (f in KSC$forms_new) {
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
                                            main = identical(rd$reading, "main") && identical(rule, "in force") && identical(us, "common") && f %in% KSC$forms_row, stringsAsFactors = FALSE)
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
      if (identical(cd, KSC$cells[[KSC$split_cell]])) {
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

# ---- 6. The per-data-set job (units) ------------------------------------------------------------------------------------------------------------------
# L2D-S6 change (begin; replaces lines 667-674 of the original: the columns of the units table)
KSC_UNIT_COLS <- c("dataset_id", "base_id", "group", "background", "rate_id", "generator", "arm", "form", "fit_id", "dt", "theta", "beta_given", "birth_rate",
  "major", "chrom", "n_major", "major_check", "is_founder", "major_mult", "x", "x_bin", "gain_kary", "loss_kary", "gain_c0", "gain_c1", "loss_c0", "loss_c1", "gain_obs", "loss_obs",
  "gain_info", "loss_info", "gain_is_major", "loss_is_major", "all_base", "gain_mult", "loss_mult", "marked_side", "class_p", "class_s", "evt_unit", "form_reference", "is_form_ref",
  "has_value", "in_pair", "in_common", "pair_reason", "in_pilot", "in_avg", "in_avg_core", "in_evt", "in_bkg", "in_hng", "in_check", "hinge", "informed_is_major", "d1_class", "crossed",
  "t_gain", "t_loss", "off_gain", "off_loss", "p_gain", "p_loss", "g_gain", "g_loss",
  "n_lev_p", "lev_fit_p", "levn_fit_p", "levg_fit_p", "lev_true_p", "n_lev_s", "lev_fit_s", "levn_fit_s", "levg_fit_s", "lev_true_s", "lev_half", "levA_fit", "levB_fit", "levA_true", "levB_true",
  "n_lev", "lev_fit", "levn_fit", "lev_true", "n_lev_pair", "lev_fit_pair", "levn_fit_pair", "lev_true_pair",
  "err_gain", "err_loss", "err_unf", "errn_unf", "err_A0", "err_A0n", "err_A1", "err_A1s", "err_A1n", "low_A0", "high_A0", "low_A1", "high_A1", "low_A0n", "high_A0n", "low_A1n", "high_A1n",
  "inf_side", "m6_case")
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
  data.frame(fit_id = id, dataset_id = ds_flags$dataset_id, base_id = ds_flags$base_id, group = ds_flags$group, background = ds_flags$background, rate_id = ds_flags$rate_id, generator = ds_flags$generator, arm = arm, form = form,
    setting = if (form == "U4") form_key else NA_character_, form_key = form_key,
    variant = variant, purpose = purpose, table = table, carry = carry, in_pilot = ds_flags$in_pilot, in_check = ds_flags$in_check,
    in_avg = ds_flags$in_strata[[arm]][["avg"]], in_avg_core = ds_flags$in_strata[[arm]][["avg_core"]], in_evt = ds_flags$in_strata[[arm]][["evt"]], in_bkg = ds_flags$in_strata[[arm]][["bkg"]], in_hng = ds_flags$in_strata[[arm]][["hng"]],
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
                                                                           in_avg = flags$in_strata[[a]][["avg"]], in_avg_core = flags$in_strata[[a]][["avg_core"]], in_evt = flags$in_strata[[a]][["evt"]], in_bkg = flags$in_strata[[a]][["bkg"]], in_hng = flags$in_strata[[a]][["hng"]], stringsAsFactors = FALSE), lt$rows)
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

# L2D-S6 change (begin; replaces lines 791-809 of the original: the arguments and the protocol check)
kn_l2d_score_args <- function(a) {
  opt <- function(k, d = NULL) if (k %in% a) a[match(k, a) + 1L] else d
  list(mode = a[1L], s1 = opt("--s1-dir"), run2 = opt("--run2-root"), l2d = opt("--l2d-root"), s3 = opt("--s3-dir"), s4 = opt("--s4-root"), out = opt("--out"), part = as.integer(opt("--part", 1L)), of = as.integer(opt("--of", 1L)),
       failed_dir = opt("--failed-dir"), build = opt("--build-sha256"), hng = opt("--hng-list"), of_given = "--of" %in% a, supersede = any(a %in% c("--supersede", "--force")))
}
# The standing stop "a hash that differs" (12): at its start every scoring job compares today's sha256 of every file this scorer sources with the protocol hash file (<root>/protocol_sha256.txt; lines `<sha256>  <path>`, the
# other lines are free text). A sourced file that is not listed is a stop too. `files`: paths relative to the study folder.
KSC_SOURCED <- c("R/kn_boot_guard.R", "R/kn_guard.R", "R/kn_split_guard.R", "R/kn_run2_lib.R", "R/kn_measures.R", "R/kn_d4_score_lib.R", "R/kn_d4_table_lib.R", "R/kn_d4b_score_lib.R", "R/kn_l1e_lib_Ver3.R", "R/kn_l2d_lib_Ver3.R",
                 "R/kn_l2d_s6_checks_Ver2.R", "R/kn_l2d_s6_score_Ver2.R")   # L2D-S6 fix1
kn_l2d_protocol_check <- function(protocol_file, study = Sys.getenv("KN_STUDY"), files = KSC_SOURCED) {
  if (!file.exists(protocol_file)) stop(sprintf("stop: the protocol hash file %s does not exist (a stage-6 scoring job compares the files it sources with it)", protocol_file), call. = FALSE)
  ln <- readLines(protocol_file, warn = FALSE); m <- regmatches(ln, regexec("^([0-9a-f]{64})  +(\\S+)$", ln))
  m <- m[lengths(m) == 3L]; listed <- stats::setNames(vapply(m, `[`, "", 2L), vapply(m, `[`, "", 3L))
  miss <- setdiff(files, names(listed)); if (length(miss)) stop(sprintf("stop: sourced file(s) not listed in the protocol hash file: %s", paste(miss, collapse = ", ")), call. = FALSE)
  today <- vapply(files, function(f) digest::digest(file = file.path(study, f), algo = "sha256"), "")
  bad <- files[today != unname(listed[files])]
  if (length(bad)) stop(sprintf("stop: a hash that differs from the protocol hash file: %s", paste(bad, collapse = ", ")), call. = FALSE)
  invisible(TRUE)
}
# L2D-S6 change (end)
# L2D-S4 fix1 (begin)

# Fix 7: the summary needs every part of the units job. A part with no data set writes nothing, so N must not exceed the number of data sets; fits_NNN and units_NNN must exist for 1..N.
kn_l2d_parts_missing <- function(parts_dir, n) {
  want <- c(sprintf("fits_%03d.tsv.gz", seq_len(n)), sprintf("units_%03d.tsv.gz", seq_len(n)))
  want[!file.exists(file.path(parts_dir, want))]
}
# With --s1-dir: every kept data set of stage 1 must have its planned fits in the fits table (the second way of the audit to see a lost part).
kn_l2d_frame_missing <- function(fits, kept_ids) setdiff(kept_ids, fits$dataset_id)
# L2D-S4 fix1 (end)
kn_l2d_sc_read <- function(f) { kn_run2_assert_guard(); con <- if (grepl("\\.gz$", f)) gzfile(f, "rt") else file(f, "rt"); on.exit(close(con)); utils::read.delim(con, stringsAsFactors = FALSE, quote = "", comment.char = "", na.strings = "NA") }

# L2D-S6 change (begin; replaces lines 820-851 of the original: the scorer against stage 3's U2 numbers, kept (14.1 row 11))
# L2D-S6 fix1 (begin; M1 of the audit 6.5)
# The per-base Cu, Ci, Cu_n, Ci_n of U2 on `avg` (oracle arm, lit1 to lit3, PAIR set of U2 with U0, no split) against stage 3's (`l2d_s3_base.tsv`), to 1e-10, on the bases judged. The pair set of U2 does not depend on the
# other forms, so no unit is lost to them. A base is judged when every one of its `avg` data sets has a U2 prediction identical to stage 3's: the ids come from STAGE 4's carry-over table (`l2d_s4_chk_carry.tsv`, 576 fits,
# one row per fit and field; the U2 records the scorer reads are stage 4's), as stage 4's scorer took them from its own. `identical_ids`: the data sets whose oracle `prediction` row is identical. None judged: the check did not
# run (a reservation, never a pass).
kn_l2d_s6_carry_identical_ids <- function(carry) {
  p <- carry[carry$field == "prediction" & grepl("__oracle__", carry$fit_id, fixed = TRUE), , drop = FALSE]
  sub("__fit__karst__oracle__L2d-U2$", "", p$fit_id[p$identical %in% c(TRUE, "TRUE")])
}
kn_l2d_s6_judged_bases <- function(U, avg_ids, identical_ids) {
  Uo <- U[U$arm == "oracle" & U$dataset_id %in% avg_ids & U$form == "U2", , drop = FALSE]
  if (!nrow(Uo)) return(character(0))
  ds <- unique(Uo[, c("dataset_id", "base_id")]); ds$ok <- ds$dataset_id %in% identical_ids
  b <- tapply(ds$ok, as.character(ds$base_id), all)
  names(b)[b]
}
# L2D-S6 fix1 (end)
kn_l2d_s6_check_vs_s3 <- function(base, s3_base, judged_bases, tol = KSC$ok_tol) {
  ours <- base[base$stratum_set == "avg" & base$arm == "oracle" & base$rate_set == "lit1-3" & base$unit_set == "pair" & base$split_by == "none" & base$form == "U2", , drop = FALSE]
  rows <- list()
  for (me in c("Cu", "Ci", "Cu_n", "Ci_n")) {
    s3 <- s3_base[s3_base$stratum_set == "avg" & s3_base$arm == "oracle" & s3_base$unit_set == "pair" & s3_base$split_by == "none" & s3_base$form == "U2" & s3_base$measure == me, , drop = FALSE]
    o <- ours[ours$measure == me, , drop = FALSE]; ids <- sort(unique(c(as.character(s3$base_id), as.character(o$base_id), judged_bases)), method = "radix")
    v3 <- s3$value[match(ids, as.character(s3$base_id))]; v6 <- o$value[match(ids, as.character(o$base_id))]
    j <- ids %in% judged_bases
    rows[[length(rows) + 1L]] <- data.frame(measure = me, base_id = ids, judged = j, value_stage3 = v3, value_stage6 = v6, diff = abs(v3 - v6), same_presence = is.finite(v3) == is.finite(v6),
                                            pass = ifelse(j, is.finite(v3) == is.finite(v6) & (!is.finite(v3) | abs(v3 - v6) <= tol), NA), stringsAsFactors = FALSE)
  }
  tab <- do.call(rbind, rows)
  ran <- any(tab$judged)
  list(table = tab, ran = ran, pass = ran && all(tab$pass[tab$judged]))
}
# L2D-S6 change (end)

# L2D-S6 change (begin; replaces lines 854-1017 of the original: the main function)
kn_l2d_score_main <- function(argv) {
  A <- kn_l2d_score_args(argv)
  say <- function(...) cat(sprintf(...), "\n", sep = "")
  if (is.null(A$l2d)) stop("--l2d-root is required", call. = FALSE)
  if (!grepl("^l2d_s6_[A-Za-z0-9_.-]+$", basename(sub("/+$", "", A$l2d)))) stop(sprintf("refused: %s is not a stage-6 label folder (l2d_s6_<date>)", A$l2d), call. = FALSE)
  if (isTRUE(A$supersede) || nzchar(Sys.getenv("KN_SUPERSEDE", ""))) stop("refused: --supersede, --force and KN_SUPERSEDE are not accepted: a stage-6 label is never overwritten", call. = FALSE)
  A$out <- if (is.null(A$out)) file.path(A$l2d, "tables") else A$out
  kn_run2_assert_guard()
  kn_l2d_protocol_check(file.path(A$l2d, "protocol_sha256.txt"))                  # the standing stop "a hash that differs" (12), at the start of every scoring job
  if (A$mode == "units") {
    if (is.null(A$s1) || is.null(A$run2) || is.null(A$s3) || is.null(A$s4)) stop("--s1-dir, --run2-root, --s3-dir and --s4-root are required for units", call. = FALSE)
    sel <- kn_l2d_sc_read(file.path(A$s3, "l2d_s3_select.tsv"))
    hng <- if (!is.null(A$hng)) kn_l2d_sc_read(A$hng) else NULL
    s1 <- do.call(rbind, lapply(KL2D$groups, function(g) { f <- file.path(A$s1, g, "l2d_datasets.tsv"); if (file.exists(f)) l2d_read_dev_tsv(f) else NULL }))
    s1 <- s1[s1$kept %in% c(TRUE, "TRUE"), , drop = FALSE]
    pilot_ids <- sort(unique(c(sel$dataset_id, if (!is.null(hng)) hng$dataset_id)), method = "radix")
    miss <- setdiff(pilot_ids, s1$dataset_id); if (length(miss)) stop(sprintf("stop: %d data set(s) of stage 3's lists (or of the hng list) are not kept data sets of stage 1 (e.g. %s)", length(miss), miss[1L]), call. = FALSE)
    ids <- pilot_ids; mine <- ids[((seq_along(ids) - 1L) %% A$of) + 1L == A$part]
    say("score units part %d of %d: %d of %d data sets", A$part, A$of, length(mine), length(ids))
    B <- if (is.null(A$build)) kn_l2d_s6_build_sha256() else A$build
    U <- list(); L <- list(); D <- list(); F <- list(); SC <- list(); DE <- list(); bad_structure <- character(0); bad_seed <- character(0); bad_build <- character(0)
    s1_units <- do.call(rbind, lapply(KL2D$groups, function(g) {
      f <- file.path(A$s1, g, "l2d_units.tsv.gz"); if (!file.exists(f)) return(NULL)
      hd <- l2d_header(f); keep <- c("dataset_id", "split", "arm", "major", "chrom", "err_A0", "err_A1")
      cc <- rep("NULL", length(hd)); names(cc) <- hd; cc[intersect(keep, hd)] <- NA_character_; cc[intersect(keep, intersect(hd, KL2D$text_cols))] <- "character"
      u <- l2d_read_dev_tsv(f, cc); u[u$dataset_id %in% mine, , drop = FALSE]
    }))
    arms_of <- function(id) {
      a <- unique(unlist(strsplit(sel$arms[sel$dataset_id == id], ",", fixed = TRUE)))
      if (!is.null(hng) && id %in% hng$dataset_id) a <- union(a, "oracle")
      intersect(c("oracle", "default"), a)
    }
    strata_of <- function(id, a) {
      sr <- sel[sel$dataset_id == id & vapply(strsplit(sel$arms, ",", fixed = TRUE), function(z) a %in% z, NA), , drop = FALSE]
      v <- vapply(names(KSC$strata), function(s) any(sr$stratum %in% KSC$strata[[s]]), NA)
      if (!is.null(hng) && a == "oracle" && id %in% hng$dataset_id) v[["hng"]] <- TRUE
      v
    }
    check_ids <- unique(sel$dataset_id[sel$stratum == "check"])
    for (id in mine) {
      kn_run2_assert_guard()
      row <- s1[s1$dataset_id == id, , drop = FALSE]
      if (nrow(row) != 1L) l2d_defect(sprintf("%s is not one kept data set of stage 1", id))
      arms <- arms_of(id)
      flags <- list(dataset_id = id, base_id = as.character(row$base_id), group = row$group, background = row$background, rate_id = row$rate_id, generator = row$generator,
                    in_pilot = TRUE, in_check = id %in% check_ids, in_strata = stats::setNames(lapply(arms, function(a) strata_of(id, a)), arms))
      pr <- data.frame(dataset_id = id, view = c("oracle", "default"), variant = "default", row_id = kn_run2_fit_id(id, "karst", c("oracle", "default"), "default"), method = "karst", rate_id = row$rate_id, stringsAsFactors = FALSE)
      x <- l2d_load_dataset(row, pr, A$run2, TRUE)
      rd_new <- function(root, a, v) { fid <- kn_run2_fit_id(id, "karst", a, v); f <- kn_run2_out_file(root, list(kind = "fit", method = "karst", rate_id = row$rate_id, row_id = fid))
        list(id = fid, file = f, state = kn_run2_row_state(f), rec = if (l2d_exists2(f)) readRDS(f) else NULL, size = if (file.exists(f)) file.info(f)$size else NA_real_) }
      new <- list(); frows <- list()
      for (a in arms) {
        new[[a]] <- list()
        for (f in KSC$forms_new) {
          r <- rd_new(if (f == "U2") A$s4 else A$l2d, a, KSC$variant_of[[f]])         # U2 is stage 4's record, read only; the new forms are stage 6's
          new[[a]][[f]] <- r$rec
          tbl <- if (f == "U2") "stage4" else if (isTRUE(flags$in_check)) "check" else "pilot"
          purp <- if (f == "U2") "L2d-s4" else if (isTRUE(flags$in_check)) "L2d-s6-check" else "L2d-s6-pilot"
          frows[[length(frows) + 1L]] <- list(f = f, r = r, tbl = tbl, purp = purp, arm = a)
        }
      }
      res <- tryCatch(kn_l2d_score_dataset(row, flags, arms, x, new), l2d_defect = function(e) e)
      if (inherits(res, "l2d_defect")) stop(conditionMessage(res), call. = FALSE)
      fr <- lapply(frows, function(z) {
        n_both <- if (is.null(res$units)) NA_integer_ else sum(res$units$class_p[res$units$form == "U0" & res$units$arm == z$arm] == "both")
        kn_l2d_fit_row(z$r$id, z$r$rec, z$r$state, x$fits[[z$arm]], z$r$size, flags, KSC$variant_of[[z$f]], z$purp, z$f, z$arm, NA_integer_, table = z$tbl, carry = z$f == "U2", split = res$split[[z$arm]], n_both = n_both)
      })
      if (!is.null(res$units)) {
        s1u <- s1_units[s1_units$dataset_id == id, , drop = FALSE]
        sc <- kn_l2d_scorer_check(res$units, s1u)
        SC[[length(SC) + 1L]] <- cbind(data.frame(dataset_id = id, stringsAsFactors = FALSE), sc)
        if (!isTRUE(sc$pass)) stop(sprintf("%s: the scorer's U0 errors differ from stage 1's (A0 %.3g, A1 %.3g): a defect stop", id, sc$max_diff_A0, sc$max_diff_A1), call. = FALSE)
      }
      fb <- kn_l2d_bind(fr)
      if (!is.null(res$centre) && nrow(fb)) { fb$centre_diff <- res$centre$centre_diff[match(fb$fit_id, res$centre$fit_id)]; fb$centre_flag <- fb$centre_diff > 1e-9 }
      if (!is.null(res$units)) U[[length(U) + 1L]] <- res$units[, c(intersect(KSC_UNIT_COLS, names(res$units)))]
      if (!is.null(res$later)) L[[length(L) + 1L]] <- res$later
      if (!is.null(res$d)) D[[length(D) + 1L]] <- res$d
      F[[length(F) + 1L]] <- fb
      new_forms <- fb$form_key %in% c("U3", "U4a", "U4b")
      bad_structure <- c(bad_structure, fb$fit_id[new_forms & fb$status %in% "ok" & !(fb$structure_ok %in% TRUE)])    # the structure check stops on every new fit (R9)
      bad_seed <- c(bad_seed, fb$fit_id[new_forms & fb$seed_equal_stored %in% FALSE])                                  # a seed, key or as_alfak seed unequal to the stored one is a stop (note 3.4)
      bad_build <- c(bad_build, fb$fit_id[new_forms & fb$status %in% "ok" & !(fb$build_sha256 %in% B)])                 # a record whose build_sha256 is not <B> is a stop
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
    if (length(bad_seed)) stop(sprintf("STOP: %d new record(s) carry another seed, seed key or as_alfak seed than the stored default record (note 3.4), e.g. %s", length(bad_seed), paste(utils::head(bad_seed, 3L), collapse = "; ")), call. = FALSE)
    if (length(bad_build)) stop(sprintf("STOP: %d new record(s) carry another build_sha256 than the library's, e.g. %s", length(bad_build), paste(utils::head(bad_build, 3L), collapse = "; ")), call. = FALSE)
    return(invisible(0L))
  }
  if (A$mode == "summary") {
    n_parts <- if (isTRUE(A$of_given)) A$of else KSC$n_parts
    miss <- kn_l2d_parts_missing(file.path(A$out, "parts"), n_parts)
    if (length(miss)) stop(sprintf("stop: the summary needs all %d parts of job units and %d file(s) are missing (%s%s): run those parts again, or give --of N if the units job ran with N parts", n_parts, length(miss), paste(utils::head(miss, 6L), collapse = ", "), if (length(miss) > 6L) ", ..." else ""), call. = FALSE)
    fs <- function(pat) sort(list.files(file.path(A$out, "parts"), pattern = pat, full.names = TRUE))
    rd_all <- function(pat) { l <- lapply(fs(pat), kn_l2d_sc_read); l <- Filter(function(z) nrow(z) > 0L, l); if (length(l)) do.call(rbind, l) else NULL }
    U <- rd_all("^units_"); later <- rd_all("^later_"); dsc <- rd_all("^dscores_"); fits <- rd_all("^fits_")
    if (is.null(U) || is.null(fits)) stop("no parts found under ", file.path(A$out, "parts"), call. = FALSE)
    if (!is.null(A$s1)) {                                           # every pilot data set of stage 1 has its fits in the table
      s1k <- do.call(rbind, lapply(KL2D$groups, function(g) { f <- file.path(A$s1, g, "l2d_datasets.tsv"); if (file.exists(f)) l2d_read_dev_tsv(f) else NULL }))
      sel0 <- kn_l2d_sc_read(file.path(A$s3, "l2d_s3_select.tsv"))
      lost <- kn_l2d_frame_missing(fits, intersect(unique(s1k$dataset_id[s1k$kept %in% c(TRUE, "TRUE")]), sel0$dataset_id))
      if (length(lost)) stop(sprintf("stop: %d pilot data set(s) of stage 3's lists have no fit row in the parts (e.g. %s)", length(lost), paste(utils::head(lost, 3L), collapse = ", ")), call. = FALSE)
    }
    for (cn in c("in_pilot", "in_check", "carry", paste0("in_", names(KSC$strata)))) fits[[cn]] <- fits[[cn]] %in% c(TRUE, "TRUE")
    for (cn in paste0("in_", names(KSC$strata))) { U[[cn]] <- U[[cn]] %in% c(TRUE, "TRUE"); if (!is.null(later)) later[[cn]] <- later[[cn]] %in% c(TRUE, "TRUE") }
    U$in_pilot <- U$in_pilot %in% c(TRUE, "TRUE"); if (!is.null(later)) later$arm <- as.character(later$arm)
    for (cn in c("has_value", "in_pair", "in_common", "gain_obs", "loss_obs", "gain_info", "loss_info", "gain_is_major", "loss_is_major", "is_founder", "evt_unit")) U[[cn]] <- U[[cn]] %in% c(TRUE, "TRUE")
    U$is_form_ref <- ifelse(is.na(U$is_form_ref), NA, U$is_form_ref %in% c(TRUE, "TRUE"))
    ff <- if (is.null(A$failed_dir) || !dir.exists(A$failed_dir)) character(0) else unlist(lapply(list.files(A$failed_dir, pattern = "^tasks_l2d_s6_.*__rows\\.tsv$", full.names = TRUE), function(f) { x <- kn_l2d_sc_read(f); as.character(x$row_id[x$final %in% c(TRUE, "TRUE")]) }))
    fits$file_state[fits$fit_id %in% ff & !(fits$file_state %in% c("ok", "error"))] <- "failed_final"
    say("summary: %d unit rows, %d fits, %d later rows", nrow(U), nrow(fits), if (is.null(later)) 0L else nrow(later))
    S <- kn_l2d_s6_summarise(U, fits, later, dsc, progress = function(p) say("  %s done", p))
    meta <- unique(fits[, c("dataset_id", "arm", "generator", paste0("in_", names(KSC$strata))), drop = FALSE])
    Dt <- if (!is.null(dsc)) kn_l2d_d_tables(dsc, meta) else NULL
    cell <- kn_l2d_bind(list(S$cell, if (!is.null(Dt)) Dt$cell)); base <- kn_l2d_bind(list(S$base, if (!is.null(Dt)) Dt$base))
    words <- kn_l2d_words_table(cell); rows <- kn_l2d_rows_table(cell, fits, U); sign <- kn_l2d_sign_table(cell); share <- kn_l2d_s6_share_table(fits)
    out <- A$out
    l2d_write_tsv(U, file.path(out, "l2d_s6_units.tsv.gz")); l2d_write_tsv(fits, file.path(out, "l2d_s6_fits.tsv")); if (!is.null(later)) l2d_write_tsv(later, file.path(out, "l2d_s6_later.tsv.gz"))
    if (!is.null(dsc)) l2d_write_tsv(dsc, file.path(out, "l2d_s6_dscores.tsv.gz"))
    l2d_write_tsv(base, file.path(out, "l2d_s6_base.tsv.gz")); l2d_write_tsv(cell, file.path(out, "l2d_s6_cell.tsv")); if (!is.null(words)) l2d_write_tsv(words, file.path(out, "l2d_s6_words.tsv"))
    l2d_write_tsv(rows, file.path(out, "l2d_s6_rows.tsv")); de <- rd_all("^d_errors_"); if (!is.null(de)) l2d_write_tsv(de, file.path(out, "l2d_s6_d_errors.tsv")); if (!is.null(S$evt)) l2d_write_tsv(S$evt, file.path(out, "l2d_s6_evt.tsv")); if (!is.null(S$m6)) l2d_write_tsv(S$m6, file.path(out, "l2d_s6_m6.tsv"))
    if (!is.null(sign)) l2d_write_tsv(sign, file.path(out, "l2d_s6_sign.tsv"))
    if (!is.null(share)) l2d_write_tsv(share, file.path(out, "l2d_s6_share.tsv"))
    if (!is.null(S$coupling)) l2d_write_tsv(cbind(S$coupling[, c("stratum_set", "arm", "rate_set", "split_by", "level", "form", "n_rows", "corr_g", "corr_net")]), file.path(out, "l2d_s6_coupling_corr.tsv"))
    cp <- cell[grepl("^m[23]_(slope|net|g|split)$", cell$measure), , drop = FALSE]; if (nrow(cp)) l2d_write_tsv(cp, file.path(out, "l2d_s6_coupling.tsv"))
    m7 <- kn_l2d_m7_summary(later); if (!is.null(m7)) l2d_write_tsv(m7, file.path(out, "l2d_s6_m7.tsv"))
    hl <- kn_l2d_health(fits); if (!is.null(hl)) l2d_write_tsv(hl, file.path(out, "l2d_s6_health.tsv"))
    ct <- kn_l2d_counts(fits, U); if (!is.null(ct)) l2d_write_tsv(ct, file.path(out, "l2d_s6_counts.tsv"))
    if (!is.null(Dt) && !is.null(Dt$pairs)) l2d_write_tsv(Dt$pairs, file.path(out, "l2d_s6_d.tsv.gz"))
    # the checks of the scorer: U0 against stage 1 (the units job stopped on any difference); the scorer against stage 3's numbers when stage 3's tables are given
    chk <- rd_all("^chk_scorer_"); lines <- character(0)
    if (!is.null(chk)) lines <- c(lines, sprintf("U0 against stage 1: %d data set(s) checked, %d failed (err_unf = err_A0 to 1e-12)", nrow(chk), sum(!(chk$pass %in% c(TRUE, "TRUE")))))
    s3b <- if (!is.null(A$s3)) file.path(A$s3, "l2d_s3_base.tsv.gz") else NULL; ctl <- if (!is.null(A$s4)) file.path(A$s4, "tables", "l2d_s4_chk_carry.tsv") else NULL   # L2D-S6 fix1 (M1): stage 4's carry-over table
    if (!is.null(s3b) && file.exists(s3b) && file.exists(file.path(A$s3, "l2d_s3_select.tsv")) && !is.null(ctl) && file.exists(ctl)) {
      s3sel <- kn_l2d_sc_read(file.path(A$s3, "l2d_s3_select.tsv")); avg_ids <- unique(s3sel$dataset_id[s3sel$stratum %in% c("avg_core", "avg_ext")])
      same <- kn_l2d_s6_carry_identical_ids(kn_l2d_sc_read(ctl))   # L2D-S6 fix1 (M1)
      cv <- kn_l2d_s6_check_vs_s3(base, kn_l2d_sc_read(s3b), kn_l2d_s6_judged_bases(U, avg_ids, same))
      l2d_write_tsv(cv$table, file.path(out, "l2d_s6_chk_scorer.tsv"))
      lines <- c(lines, if (!cv$ran) "scorer against stage 3: the check did not run (no base is judged: every `avg` data set of a base must have a U2 prediction identical to stage 3's in stage 4's carry-over table): a reservation, not a pass" else
        sprintf("scorer against stage 3: %d judged base value(s), %s", sum(cv$table$judged), if (cv$pass) "all within 1e-10 with the same bases" else "A DIFFERENCE: stop S-6d"))
    } else lines <- c(lines, "scorer against stage 3: not run (needs --s3-dir with l2d_s3_base.tsv.gz and l2d_s3_select.tsv, and --s4-root with tables/l2d_s4_chk_carry.tsv)")   # L2D-S6 fix1 (M1)
    lines <- c(lines, sprintf("new records: %d fit(s) checked by the units jobs (domain, seed, seed key, as_alfak seed, structure, build and beta_given: a difference stops the job)", sum(fits$status %in% "ok" & fits$form_key %in% c("U3", "U4a", "U4b"))),
               "R_d: n_nodes_d equal under the two forms of every pair on every data set (a difference stops the summary)")
    writeLines(lines, file.path(out, "l2d_s6_checks.txt")); for (l in lines) say("%s", l)
    mr <- rows[rows$main, , drop = FALSE]
    say("share table (R, displacement): the main reading is `saddle` = out (the fits of kind saddle left out); `in` is read beside (Tao at S-6a, 2026-12-20)")   # L2D-S6 fix1 (R3 of the audit 6.5)
    print(mr[, c("form", "n_planned", "share_failed", "n_base_Cu", "n_base_Ci", "word_Cu", "word_Ci", "row")])
    for (s in mr$sentence) say("%s", s)
    if (!is.null(de)) say("package D: %d error(s) of km_edge_truth / km_fit_measures dropped a form's scores (l2d_s6_d_errors.tsv)", nrow(de))
    return(invisible(if (any(mr$row == "not_readable")) 1L else 0L))
  }
  stop("usage: kn_l2d_s6_score_Ver2.R units|summary ...", call. = FALSE)   # L2D-S6 fix1
}

local({
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  if (!is.na(this) && identical(basename(this), "kn_l2d_s6_score_Ver2.R")) {   # L2D-S6 fix1
    Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
    source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) kn_guard first
    suppressPackageStartupMessages(library(digest))                                   # (2) packages and sources
    if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
    for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_measures.R", "kn_d4_score_lib.R", "kn_d4_table_lib.R", "kn_d4b_score_lib.R", "kn_l1e_lib_Ver3.R", "kn_l2d_lib_Ver3.R", "kn_l2d_s6_checks_Ver2.R"))   # L2D-S6 fix1
      source(file.path(Sys.getenv("KN_STUDY"), "R", f))
    kn_split_guard_start()                                                             # (3) the guard, LAST
    if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)
    quit(status = kn_l2d_score_main(commandArgs(trailingOnly = TRUE)))
  }
})
# L2D-S6 change (end)
