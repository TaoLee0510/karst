# L2D-S4 change (begin; replaces lines 1-8 of the stage-3 file)
# L2D-S4 fix1 (begin)
# Ver2 (fix round of L2D_4.3 after the audit log/L2D_4.5.md; R/kn_l2d_s4_score.R is unchanged): fix 3 (R_d cells by Cu's rule; every D:, G: and R_d cell reports its data-set count) and fix 7 (the summary stops unless all N = 20 parts exist; --of N,
# and --s1-dir to check the frame). Every fix is marked `L2D-S4 fix1`.
# kn_l2d_s4_score_Ver2.R -- the measures, the reading rule and the tables of the fits of stage 4 of line L2d (step 4.3, code A).
# L2D-S4 fix1 (end)
# A MARKED COPY of R/kn_l2d_pilot_score_Ver3.R (stage 3's scorer, sha256 cfdd0ec42c93227748f47c333bb2bf05386c4ff957744e6ada754ad0208b978d). Every change is marked `L2D-S4 change`
# (one line, or a block between `L2D-S4 change (begin)` and `L2D-S4 change (end)`); every other line is stage 3's, unchanged. The changes are the 14 of design/D2d_STAGE4_r2.md 5.1.
# Specification: design/D2d_STAGE4_r2.md (sha256 9e2ca13a095b4e0ed446c351e2ed376cd534288fb700350028f664933cda8ab8), sections 5, 6 and 7; PLAN_L2d_AMENDMENT_2_r2.md sections 4.1 to 4.6. Tao approved the
# amendment on 2026-12-18 with every default: U2 only; row U with S-3's ruling in force and the strict reading beside every reading; package D beside with sign words and no band (no row L);
# the oracle arm is the main cell; no fits on the 142 failed data sets.
# L2D-S4 change (end)
#
# L2D-S4 change (begin; replaces lines 10-19 of the stage-3 file)
# L2D-S4 fix1 (begin)
#   Rscript R/kn_l2d_s4_score_Ver2.R units   --s1-dir DIR --run2-root DIR --l2d-root DIR --s3-dir DIR --part K --of N [--out DIR]
#   Rscript R/kn_l2d_s4_score_Ver2.R summary --l2d-root DIR [--s3-dir DIR] [--s1-dir DIR] [--out DIR] [--failed-dir DIR] [--of N]
# L2D-S4 fix1 (end)
#     units    One part (data set i of the sorted list of kept data sets goes to part ((i - 1) mod N) + 1) of the per-unit work: for each data set, arm and form (U0 = the stored default fit,
#              U2 = the new L2d-U2 fit) the units of stage 1 with the fitted steps of that form, the pair set, the levels, the errors, M7's rows, package D's measures and one row per planned fit.
#              Reads, through the guard, stage 1's l2d_datasets.tsv, the truth object, the stored default records, the new records and the target record. Writes <out>/parts/*_<K>.tsv.gz.
#     summary  Reads the parts and writes the summary tables of 5.6: l2d_s4_units, _later, _fits, _dscores (the four tables the re-computation reads), _d, _base, _cell, _words, _rows, _evt, _sign,
#              _m6, _m7, _health, _counts, _chk_scorer and l2d_s4_checks.txt. Everything in them is a function of the first four. Exit 1 when a reading is `not_readable`.
# Sources stage 1's library (R/kn_l2d_lib_Ver3.R; not edited), as stage 3 does. No table written here has a column named `split` (the guard's own column); the split of a cell is the column `split_by`.
# L2D-S4 change (end)
# Setup order of rule 1 (PLAN_Ver5 5): kn_guard first, packages and sources, kn_split_guard_start() LAST; kn_run2_assert_guard() before every read.

KSC <- list(
# L2D-S4 change (begin; replaces lines 23-24 of the stage-3 file)
  version = "L2d stage-4 scorer Ver1 (design/D2d_STAGE4_r2.md 9e2ca13a)",
  forms = c("U0", "U2"), forms_new = "U2",
# L2D-S4 change (end)
  t_u = 0.05, t_i = 0.02, fail_share = 0.05, min_bases_row = 10L, min_one_sided = 200L,
  min_sides = 20L, min_ds = 3L, min_base_cell = 5L, base_lt10 = 10L, n_boot = 10000L,
  evt_min_units = 100L, evt_min_units_base_alt = 10L,
  x_bins = c("lt0.05", "0.05-0.25", "ge0.25"),
# L2D-S4 change (begin; replaces lines 29-30 of the stage-3 file)
  rate_sets = list(`lit1-3` = c("lit1", "lit2", "lit3"), lit1 = "lit1", lit2 = "lit2", lit3 = "lit3", r1 = "r1"), rates = c("lit1", "lit2", "lit3"),
  group_sets = list(pool3 = c("iso", "chr", "ctx"), all5 = c("iso", "chr", "ctx", "bg-G", "bg-MG"), iso = "iso", chr = "chr", ctx = "ctx", `bg-G` = "bg-G", `bg-MG` = "bg-MG"),
  arm_rates = list(list(arm = "oracle", rate_set = "lit1-3", rates = c("lit1", "lit2", "lit3")), list(arm = "oracle", rate_set = "lit1", rates = "lit1"),
                   list(arm = "oracle", rate_set = "lit2", rates = "lit2"), list(arm = "oracle", rate_set = "lit3", rates = "lit3"),
                   list(arm = "default", rate_set = "lit1-3", rates = c("lit1", "lit2", "lit3")), list(arm = "default", rate_set = "lit1", rates = "lit1"),
                   list(arm = "default", rate_set = "lit2", rates = "lit2"), list(arm = "default", rate_set = "lit3", rates = "lit3"),
                   list(arm = "both", rate_set = "r1", rates = "r1")),
  split_groups = c("pool3", "all5"), evt_marks = c("none", "informed", "both"), generators = c("abm_alfak", "abm_karst"),
  rd_min_nodes = 20L, rd_min_ds = 3L, pair_loss_flag = 0.05, near_bound = 0.005, ok_tol = 1e-10,
  # the 13 readings of 6.3 (each filled in force and strict; only `main` in force is the row of the stage)
  readings = data.frame(reading = c("main", "default_arm", "r1", "bg-G", "bg-MG", "iso", "chr", "ctx", "lit1", "lit2", "lit3", "pilot_out", "pilot_in"),
                        group_set = c("pool3", "pool3", "pool3", "bg-G", "bg-MG", "iso", "chr", "ctx", "pool3", "pool3", "pool3", "pool3", "pool3"),
                        arm = c("oracle", "default", "both", rep("oracle", 10L)),
                        rate_set = c("lit1-3", "lit1-3", "r1", rep("lit1-3", 5L), "lit1", "lit2", "lit3", "lit1-3", "lit1-3"),
                        split_by = c(rep("none", 11L), "pilot", "pilot"), level = c(rep("all", 11L), "out", "in"), stringsAsFactors = FALSE),
  n_parts = 20L,   # L2D-S4 fix1
  stage4_purposes = c("L2d-s4-identity", "L2d-s4-first", "L2d-s4-fit")
# L2D-S4 change (end)
)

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

# The sets of units of a data set and arm: has a value under each form; common = the pair set (a value under U0 and under U2; P 7.1); pair (under the form and under U0) is the pair set for both forms.   # L2D-S4 change
kn_l2d_unit_sets <- function(u, Fv_by_form) {
  has <- lapply(KSC$forms, function(f) {
    Fv <- Fv_by_form[[f]]
    if (is.null(Fv)) return(rep(FALSE, nrow(u)))
    is.finite(unname(Fv[u$major])) & is.finite(unname(Fv[u$gain_kary])) & is.finite(unname(Fv[u$loss_kary]))
  }); names(has) <- KSC$forms
  common <- Reduce(`&`, has)
# L2D-S4 change (begin; replaces lines 122-122 of the stage-3 file)
  list(has = has, common = common, pair = lapply(stats::setNames(KSC$forms, KSC$forms), function(f) common))
}
# Why a unit is not in the pair set (counted by reason): `has`: kn_l2d_unit_sets()$has; `rec_u2`: the U2 record or NULL; `u2_usable`: the record is ok and has a prediction.
kn_l2d_pair_reason <- function(has, rec_u2, u2_usable) {
  n <- length(has$U0)
  why_u2 <- if (is.null(rec_u2)) "u2_record_missing" else if (!u2_usable) "u2_not_usable" else "u2_value_na"
  ifelse(!has$U0, "no_u0_value", ifelse(!has$U2, why_u2, "in_pair"))
# L2D-S4 change (end)
}

# The units of one data set and arm under the three forms, as one table (9.2). `sk`: l2d_skeleton() of the data set; `Fv`: named list by form; `beta`: named
# list by form; `fit_ids`, `refs`: by form (the fit id; the reference label of U2). Rows are stage 1's units; no unit is dropped (the flags say which count).
kn_l2d_arm_table <- function(sk, row, arm, Fv, beta, fit_ids, refs, dom, lab, th, B = 1) {
  u <- sk$units
  if (!nrow(u)) return(NULL)
  sets <- kn_l2d_unit_sets(u, Fv)
  out <- lapply(KSC$forms, function(f) {
    Fa <- if (is.null(Fv[[f]])) stats::setNames(rep(NA_real_, length(lab)), lab) else Fv[[f]]
    A <- l2d_arm_cols(u, Fa, if (is.null(beta[[f]])) NA_real_ else beta[[f]], B, dom, lab)
    Uf <- kn_l2d_form_units(u, A, sets$has[[f]], list(common = sets$common, pair = sets$pair[[f]]), th)
    Uf$dataset_id <- row$dataset_id; Uf$base_id <- as.character(row$base_id); Uf$group <- row$group; Uf$background <- row$background; Uf$rate_id <- row$rate_id
    Uf$generator <- row$generator; Uf$arm <- arm; Uf$form <- f; Uf$fit_id <- fit_ids[[f]]; Uf$beta_given <- if (is.null(beta[[f]])) NA_real_ else beta[[f]]; Uf$birth_rate <- B
    Uf$dt <- row$dt
    Uf$form_reference <- if (is.null(refs[[f]])) NA_character_ else refs[[f]]
    Uf$is_form_ref <- if (f == "U2" && !is.na(Uf$form_reference[1L])) Uf$major == Uf$form_reference else NA
    Uf$x_bin <- ifelse(is.finite(Uf$x), ifelse(abs(Uf$x) < 0.05, "lt0.05", ifelse(abs(Uf$x) < 0.25, "0.05-0.25", "ge0.25")), NA_character_)
    Uf$evt_unit <- Uf$class_p %in% c("gain_only", "loss_only") & Uf$marked_side %in% c("informed", "both")
    Uf
  })
  do.call(rbind, out)
}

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
# L2D-S4 change (begin; replaces lines 178-179 of the stage-3 file)
kn_l2d_cell_key <- function(group_set, arm, rate_set, unit_set, split, level, form, measure)
  paste("d1|table|l2d_s4|cell", group_set, arm, rate_set, unit_set, split, level, form, measure, sep = "|")
# L2D-S4 change (end)

# L2D-S4 change (begin; replaces lines 181-184 of the stage-3 file)
# ---- 4. The summaries (5.6): one function of the units table, the fits table and the later and D tables ------------------------------------
# `U`: the rows of kn_l2d_arm_table() of every data set, arm and form (U0, U2), with in_pilot and pair_reason; cells are keyed by group set, arm and rate set (5.2).
# L2D-S4 change (end)

# The units of a group set, arm and rate set as one row per unit with the errors of the two forms side by side (rows aligned on data set, major, chromosome).   # L2D-S4 change
kn_l2d_wide <- function(Us) {
  key <- function(x) paste(x$dataset_id, x$major, x$chrom, sep = "\r")
  u0 <- Us[Us$form == "U0", , drop = FALSE]; k0 <- key(u0)
# L2D-S4 change (begin; replaces lines 190-191 of the stage-3 file)
  W <- u0[, c("dataset_id", "base_id", "group", "rate_id", "major", "chrom", "class_p", "gain_obs", "loss_obs", "marked_side", "x_bin", "theta", "in_pair", "evt_unit",
              "off_gain", "off_loss", "in_pilot", "generator", "pair_reason"), drop = FALSE]
# L2D-S4 change (end)
  W$gain_obs <- W$gain_obs %in% c(TRUE, "TRUE"); W$loss_obs <- W$loss_obs %in% c(TRUE, "TRUE")
  W$is_form_ref <- NA
  for (f in KSC$forms) {
    uf <- Us[Us$form == f, , drop = FALSE]; m <- match(k0, key(uf))
    for (cn in c("err_gain", "err_loss", "err_unf", "errn_unf")) W[[paste0(cn, "_", f)]] <- uf[[cn]][m]
    W[[paste0("in_pair_", f)]] <- uf$in_pair[m] %in% TRUE
    if (f == "U2") W$is_form_ref <- uf$is_form_ref[m]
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

# Long frame of base values: measure, base_id, value, n_sides/n_units, n_datasets.
kn_l2d_bind <- function(l) { l <- Filter(Negate(is.null), l); if (!length(l)) NULL else do.call(rbind, l) }

# L2D-S4 change (begin; replaces lines 219-219 of the stage-3 file)
# The cells of 5.2: for each group set (7) and (arm, rate set) pair (9) the units of the data sets in it; splits only for pool3 and all5. Cu, Ci (raw and net) and their parts on the pair set,
# M4 and M5 per form, M6, and Tao's point (5.3). Returns list(base, cell, evt, m6).
kn_l2d_s4_summarise <- function(U, fits = NULL, later = NULL, dscores = NULL, progress = NULL) {
# L2D-S4 change (end)
  U$base_id <- as.character(U$base_id)
# L2D-S4 change (begin; replaces lines 221-222 of the stage-3 file)
  base_rows <- list(); cell_rows <- list(); evt_rows <- list(); m6_rows <- list()
  add_cell <- function(gs, arm, rs, us, split, level, form, measure, bv, pooled = NA_real_) {
# L2D-S4 change (end)
    if (is.null(bv) || !nrow(bv)) return(invisible(NULL))
    key <- kn_l2d_cell_key(gs, arm, rs, us, split, level, form, measure)   # L2D-S4 change
    cs <- kn_l2d_cell_stat(bv$base_id, bv$value, key)
    id <- data.frame(group_set = gs, arm = arm, rate_set = rs, unit_set = us, split_by = split, level = level, form = form, measure = measure, stringsAsFactors = FALSE)   # L2D-S4 change
    base_rows[[length(base_rows) + 1L]] <<- cbind(id, base_id = bv$base_id, value = bv$value, n_sides = bv$n_sides, n_units = bv$n_units, n_datasets = bv$n_datasets, stringsAsFactors = FALSE)
    cell_rows[[length(cell_rows) + 1L]] <<- cbind(id, data.frame(n_base = cs$n_base, n_base_lt10 = cs$n_base_lt10, n_units = sum(bv$n_units), n_datasets = sum(bv$n_datasets), median = cs$median, lo = cs$lo, hi = cs$hi,
                                                                  pooled = pooled, status = cs$status, key = cs$key, seed = cs$seed, stringsAsFactors = FALSE))
  }
# L2D-S4 change (begin; replaces lines 231-232 of the stage-3 file)
  pool <- function(ef, e0) { ok <- is.finite(ef) & is.finite(e0); if (any(ok)) sqrt(sum(ef[ok]^2) / sum(e0[ok]^2)) else NA_real_ }
  for (gs in names(KSC$group_sets)) for (ar in KSC$arm_rates) {
    Us <- U[U$arm == ar$arm & U$group %in% KSC$group_sets[[gs]] & U$rate_id %in% ar$rates, , drop = FALSE]
# L2D-S4 change (end)
    if (!nrow(Us)) next
    arm <- ar$arm; rs <- ar$rate_set   # L2D-S4 change
    W <- kn_l2d_wide(Us)
    S <- kn_l2d_sides(W)
    if (!is.null(S)) { S$base_id <- W$base_id[S$idx]; S$dataset_id <- W$dataset_id[S$idx] }
    os <- W$class_p %in% c("gain_only", "loss_only")
    # cells: (split, level) as masks over the rows of W; splits for pool3 and all5 only (5.2)   # L2D-S4 change
    cells <- list(list(split = "none", level = "all", mask = rep(TRUE, nrow(W))))
# L2D-S4 change (begin; replaces lines 242-245 of the stage-3 file)
    if (gs %in% KSC$split_groups) {
      if (any(!is.na(W$is_form_ref))) for (l in c("reference", "other_major")) cells[[length(cells) + 1L]] <- list(split = "reference", level = l, mask = (if (l == "reference") W$is_form_ref %in% TRUE else W$is_form_ref %in% FALSE))
      for (l in KSC$x_bins) cells[[length(cells) + 1L]] <- list(split = "x_bin", level = l, mask = W$x_bin %in% l)
      for (l in KSC$evt_marks) cells[[length(cells) + 1L]] <- list(split = "evt_mark", level = l, mask = os & (if (l == "none") !(W$marked_side %in% c("informed", "both")) else W$marked_side %in% l))
      for (l in c("in", "out")) cells[[length(cells) + 1L]] <- list(split = "pilot", level = l, mask = W$in_pilot %in% (l == "in"))
      for (l in KSC$generators) cells[[length(cells) + 1L]] <- list(split = "generator", level = l, mask = W$generator %in% l)
    }
# L2D-S4 change (end)
    for (cl in cells) {
      m <- cl$mask   # L2D-S4 change
      if (!any(m)) next
      for (f in KSC$forms_new) {
        sets <- if (cl$split == "none") c("pair", "pair_lev") else "pair"   # L2D-S4 change
        for (us in sets) {
          # S_u: the uninformed side of one-sided units; S_i: every informed side
# L2D-S4 change (begin; replaces lines 253-254 of the stage-3 file)
          ru <- which(m & os & W[[paste0("in_pair_", f)]])
          if (us == "pair_lev") ru <- ru[is.finite(Us$lev_fit_p[Us$form == "U0"][ru])]
# L2D-S4 change (end)
          bu <- if (length(ru)) kn_l2d_ratio_bases(W$base_id[ru], W$dataset_id[ru], W[[paste0("err_unf_", f)]][ru], W$err_unf_U0[ru]) else NULL
          bun <- if (length(ru)) kn_l2d_ratio_bases(W$base_id[ru], W$dataset_id[ru], W[[paste0("errn_unf_", f)]][ru], W$errn_unf_U0[ru]) else NULL
          if (!is.null(bu)) { bu$n_units <- bu$n_sides }
          if (!is.null(bun)) { bun$n_units <- bun$n_sides }
# L2D-S4 change (begin; replaces lines 259-263 of the stage-3 file)
          add_cell(gs, arm, rs, us, cl$split, cl$level, f, "Cu", bu, pool(W[[paste0("err_unf_", f)]][ru], W$err_unf_U0[ru]))
          add_cell(gs, arm, rs, us, cl$split, cl$level, f, "Cu_n", bun, pool(W[[paste0("errn_unf_", f)]][ru], W$errn_unf_U0[ru]))
          for (mm in c("E_F", "E_0")) if (!is.null(bu)) add_cell(gs, arm, rs, us, cl$split, cl$level, f, paste0(mm, "_u"), data.frame(base_id = bu$base_id, value = bu[[mm]], n_sides = bu$n_sides, n_units = bu$n_units, n_datasets = bu$n_datasets))
          if (us != "pair_lev" && !is.null(S)) {
            ri <- which(m[S$idx] & W[[paste0("in_pair_", f)]][S$idx])
# L2D-S4 change (end)
            bi <- if (length(ri)) kn_l2d_ratio_bases(S$base_id[ri], S$dataset_id[ri], S[[paste0("e_", f)]][ri], S$e_U0[ri]) else NULL
            bin <- if (length(ri)) kn_l2d_ratio_bases(S$base_id[ri], S$dataset_id[ri], S[[paste0("en_", f)]][ri], S$en_U0[ri]) else NULL
            if (!is.null(bi)) bi$n_units <- bi$n_sides; if (!is.null(bin)) bin$n_units <- bin$n_sides
# L2D-S4 change (begin; replaces lines 267-269 of the stage-3 file)
            add_cell(gs, arm, rs, us, cl$split, cl$level, f, "Ci", bi, pool(S[[paste0("e_", f)]][ri], S$e_U0[ri]))
            add_cell(gs, arm, rs, us, cl$split, cl$level, f, "Ci_n", bin, pool(S[[paste0("en_", f)]][ri], S$en_U0[ri]))
            for (mm in c("E_F", "E_0")) if (!is.null(bi)) add_cell(gs, arm, rs, us, cl$split, cl$level, f, paste0(mm, "_i"), data.frame(base_id = bi$base_id, value = bi[[mm]], n_sides = bi$n_sides, n_units = bi$n_units, n_datasets = bi$n_datasets))
# L2D-S4 change (end)
          }
        }
      }
    }
    # M4 and M5 per form on the pair set (stage 1's views and terms; raw and net forms)   # L2D-S4 change
    for (f in KSC$forms) {
      Uf <- Us[Us$form == f & Us$in_pair, , drop = FALSE]   # L2D-S4 change
      if (!nrow(Uf)) next
      V <- l2d_view(Uf, "primary"); T <- l2d_terms(V)
      bl <- sort(unique(Uf$base_id), method = "radix"); bc <- match(Uf$base_id, bl); dc <- match(Uf$dataset_id, unique(Uf$dataset_id)); nb <- length(bl)
      pos <- match(paste(Uf$dataset_id, Uf$major, Uf$chrom, sep = "\r"), W$.k)
      for (cl in cells) {
        m <- cl$mask   # L2D-S4 change
        ix <- which(m[pos]); if (!length(ix)) next
        for (mname in c(l2d_m4_measures(), grep("^(low|high)_A[01]_(raw|n)$", names(T), value = TRUE))) {
          is_m4 <- grepl("^(A0|A1|ratio|msU|cross)_(raw|s|n)$", mname)
          ck <- if (is_m4) paste0("m4_", sub("^.*_", "", mname)) else mname
          t <- T[[ck]]
          ag <- if (is_m4) l2d_agg(ix, t$e, list(e0sq = t$e0sq, e1sq = t$e1sq, d2 = t$d2, cr = t$cr), bc, dc, nb) else l2d_agg(ix, t$e, list(a = t$a, b = t$b), bc, dc, nb)
          bv <- l2d_base_value(ag, mname, T)
          if (is.null(bv)) next
          add_cell(gs, arm, rs, "pair", cl$split, cl$level, f, mname, data.frame(base_id = bl[bv$base], value = bv$value, n_sides = bv$n_units, n_units = bv$n_units, n_datasets = bv$n_datasets))   # L2D-S4 change
        }
      }
      if (any(Uf$group %in% c("chr", "ctx"))) {   # L2D-S4 change
        Uf$arm <- arm
        m6 <- l2d_m6_table(Uf)
        if (!is.null(m6)) m6_rows[[length(m6_rows) + 1L]] <- cbind(group_set = gs, arm = arm, rate_set = rs, form = f, m6)   # L2D-S4 change
      }
    }
# L2D-S4 change (begin; replaces lines 300-301 of the stage-3 file)
    # Tao's point (5.3): the one-sided units whose informed side is an event neighbour; the mark, the units at U2's reference, the base rule of 20 units / 3 data sets or of 10 units
    for (mk in c("all", "informed", "both")) for (atr in c("all", "yes")) for (rule in c("20 units, 3 data sets", "10 units")) for (sc in c("raw", "net")) for (f in KSC$forms_new) {
# L2D-S4 change (end)
      e_f <- W[[paste0(if (sc == "raw") "err_unf_" else "errn_unf_", f)]]; e_0 <- W[[paste0(if (sc == "raw") "err_unf_" else "errn_unf_", "U0")]]
# L2D-S4 change (begin; replaces lines 303-303 of the stage-3 file)
      mk_mask <- switch(mk, all = W$evt_unit, informed = W$evt_unit & W$marked_side %in% "informed", both = W$evt_unit & W$marked_side %in% "both")
      i <- which(mk_mask & W[[paste0("in_pair_", f)]] & os & is.finite(e_f) & is.finite(e_0) & (atr == "all" | W$is_form_ref %in% TRUE))
# L2D-S4 change (end)
      if (!length(i)) next
      low_f <- e_f[i] <= -W$theta[i]; low_0 <- e_0[i] <= -W$theta[i]
      d <- data.frame(base_id = W$base_id[i], ds = W$dataset_id[i], lf = low_f, l0 = low_0, stringsAsFactors = FALSE)
      thr <- if (rule == "10 units") KSC$evt_min_units_base_alt else KSC$min_sides
      by <- split(d, d$base_id)
      bv <- do.call(rbind, lapply(names(by), function(b) { x <- by[[b]]; if (nrow(x) < thr || length(unique(x$ds)) < KSC$min_ds) return(NULL)
        data.frame(base_id = b, value = mean(x$lf) - mean(x$l0), share_f = mean(x$lf), share_0 = mean(x$l0), n_units = nrow(x), n_datasets = length(unique(x$ds)), stringsAsFactors = FALSE) }))
# L2D-S4 change (begin; replaces lines 311-311 of the stage-3 file)
      lev <- paste(mk, atr, rule, sep = ";")      # km_seed() refuses a "/" in a key
      key <- kn_l2d_cell_key(gs, arm, rs, "evt_units", "evt_mark", lev, f, paste0("low_evt_diff_", sc))
# L2D-S4 change (end)
      cs <- if (is.null(bv)) kn_l2d_cell_stat(character(0), numeric(0), key) else kn_l2d_cell_stat(bv$base_id, bv$value, key)
      n_in <- if (is.null(bv)) 0L else sum(bv$n_units)
      evt_rows[[length(evt_rows) + 1L]] <- data.frame(group_set = gs, arm = arm, rate_set = rs, mark = mk, at_reference = atr, form = f, rule = rule, scale = sc, n_units = n_in, n_units_all = length(i), n_base = cs$n_base, n_base_lt10 = cs$n_base_lt10,   # L2D-S4 change
        median_diff = cs$median, lo = cs$lo, hi = cs$hi, word = kn_l2d_evt_word(cs$median, cs$lo, cs$hi, cs$n_base, n_in), share_form = mean(low_f), share_U0 = mean(low_0),
        low_U0_only = sum(low_0 & !low_f), low_form_only = sum(low_f & !low_0), low_both = sum(low_f & low_0), low_neither = sum(!low_f & !low_0), key = key, stringsAsFactors = FALSE)
      if (!is.null(bv)) base_rows[[length(base_rows) + 1L]] <- data.frame(group_set = gs, arm = arm, rate_set = rs, unit_set = "evt_units", split_by = "evt_mark", level = lev, form = f, measure = paste0("low_evt_diff_", sc),   # L2D-S4 change
                                                                         base_id = bv$base_id, value = bv$value, n_sides = bv$n_units, n_units = bv$n_units, n_datasets = bv$n_datasets, stringsAsFactors = FALSE)
    }
    if (!is.null(progress)) progress(paste(gs, arm, rs))   # L2D-S4 change
  }
  base <- kn_l2d_bind(base_rows); cell <- kn_l2d_bind(cell_rows)
  list(base = base, cell = cell, evt = kn_l2d_bind(evt_rows), m6 = kn_l2d_bind(m6_rows))
}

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
  c1[, c("group_set", "arm", "rate_set", "unit_set", "split_by", "level", "form", "ratio", "scale", "median", "lo", "hi", "t", "n_base", "word", "end_near_bound")]
# L2D-S4 change (end)
}
# L2D-S4 change (begin; replaces lines 335-335 of the stage-3 file)
# The planned U2 fits of a reading: group set, arm, rate set and, for the split `pilot`, the data sets in or out of the pilot.
kn_l2d_reading_fits <- function(fits, rd) {
  fx <- fits[fits$variant == "L2d-U2" & fits$arm == rd$arm & fits$group %in% KSC$group_sets[[rd$group_set]] & fits$rate_id %in% KSC$rate_sets[[rd$rate_set]], , drop = FALSE]
  if (identical(rd$split_by, "pilot")) fx <- fx[fx$in_pilot %in% (rd$level == "in"), , drop = FALSE]
  fx
}
# Row U for the 13 readings of 6.3, each in force and strict (6.2). `cell`: the cell table; `fits`: one row per planned fit with group, rate_id, arm, variant, in_pilot, file_state; `U`: the units table
# (for pair_loss_share, which is read beside the row and never changes it).
kn_l2d_rows_table <- function(cell, fits, U = NULL) {
# L2D-S4 change (end)
  out <- list()
# L2D-S4 change (begin; replaces lines 337-339 of the stage-3 file)
  for (r in seq_len(nrow(KSC$readings))) {
    rd <- KSC$readings[r, ]
    main <- cell[cell$group_set == rd$group_set & cell$arm == rd$arm & cell$rate_set == rd$rate_set & cell$unit_set == "pair" & cell$split_by == rd$split_by & cell$level == rd$level & cell$form == "U2", , drop = FALSE]
    g <- function(me) { x <- main[main$measure == me, , drop = FALSE]; if (nrow(x)) x[1L, ] else NULL }
# L2D-S4 change (end)
    cu <- g("Cu"); ci <- g("Ci")
# L2D-S4 change (begin; replaces lines 341-344 of the stage-3 file)
    wc <- function(x, t) if (is.null(x)) "open" else kn_l2d_word(x$median, x$lo, x$hi, x$n_base, t)
    fx <- kn_l2d_reading_fits(fits, rd)
    n_plan <- nrow(fx); n_err <- sum(fx$file_state == "error"); n_fin <- sum(fx$file_state == "failed_final"); n_nc <- sum(fx$file_state %in% c("started", "absent"))
# L2D-S4 change (end)
    share <- if (n_plan) (n_err + n_fin) / n_plan else NA_real_
    n_os <- if (is.null(cu)) 0L else cu$n_units
# L2D-S4 change (removed lines 347-347 of the stage-3 file)
    ci_m <- if (is.null(ci)) NA_real_ else ci$median; ci_l <- if (is.null(ci)) NA_real_ else ci$lo; ci_h <- if (is.null(ci)) NA_real_ else ci$hi
# L2D-S4 change (begin; replaces lines 349-353 of the stage-3 file)
    pls <- NA_real_
    if (!is.null(U)) {
      u0 <- U[U$form == "U0" & U$arm == rd$arm & U$group %in% KSC$group_sets[[rd$group_set]] & U$rate_id %in% KSC$rate_sets[[rd$rate_set]] & U$has_value %in% TRUE, , drop = FALSE]
      if (identical(rd$split_by, "pilot")) u0 <- u0[u0$in_pilot %in% (rd$level == "in"), , drop = FALSE]
      if (nrow(u0)) pls <- mean(!(u0$in_pair %in% TRUE))
    }
    for (rule in c("in force", "strict")) {
      rw <- kn_l2d_row("U2", share, if (is.null(cu)) NA_integer_ else cu$n_base, if (is.null(ci)) NA_integer_ else ci$n_base, n_os, wc(cu, KSC$t_u), wc(ci, KSC$t_i), ci_m, ci_l, ci_h, rule = rule, n_not_complete = n_nc)
      out[[length(out) + 1L]] <- data.frame(reading = rd$reading, rule = rule, group_set = rd$group_set, arm = rd$arm, rate_set = rd$rate_set, split_by = rd$split_by, level = rd$level,
                                            n_planned = n_plan, n_error_recorded = n_err, n_failed_final = n_fin, n_not_complete = n_nc, share_failed = share,
                                            n_base_Cu = if (is.null(cu)) NA_integer_ else cu$n_base, n_base_Ci = if (is.null(ci)) NA_integer_ else ci$n_base, n_one_sided = n_os,
                                            word_Cu = wc(cu, KSC$t_u), word_Ci = wc(ci, KSC$t_i), row = rw$row, open_kind = rw$open_kind, sentence = rw$sentence,
                                            pair_loss_share = pls, pair_loss_above_5pct = is.finite(pls) && pls > KSC$pair_loss_flag, main = identical(rd$reading, "main") && identical(rule, "in force"), stringsAsFactors = FALSE)
    }
# L2D-S4 change (end)
  }
  do.call(rbind, out)
}

# ---- 5. Health, counts, M7 and package D (7.5, 7.4, 7.7) -----------------------------------------------------------------------------------------
# `fits`: one row per planned fit (5.6). Health of the U2 fits by group set, arm and rate set. T6: the numerator of the share of fits ended in error counts a recorded status `error`   # L2D-S4 change
# and a final failure with no completed record (file_state failed_final); the two are also given apart. Fits not yet complete (started, absent) are counted apart.
kn_l2d_health <- function(fits) {
  rows <- list()
# L2D-S4 change (removed lines 363-363 of the stage-3 file)
  q <- function(x) { x <- x[is.finite(x)]; if (length(x)) stats::quantile(x, c(0.25, 0.5, 0.75), names = FALSE) else rep(NA_real_, 3L) }
# L2D-S4 change (begin; replaces lines 365-366 of the stage-3 file)
  for (gs in names(KSC$group_sets)) for (ar in KSC$arm_rates) {
    x <- fits[fits$variant == "L2d-U2" & fits$group %in% KSC$group_sets[[gs]] & fits$arm == ar$arm & fits$rate_id %in% ar$rates, , drop = FALSE]
# L2D-S4 change (end)
    if (!nrow(x)) next
    ok <- x[x$file_state == "ok", , drop = FALSE]
# L2D-S4 change (begin; replaces lines 369-370 of the stage-3 file)
    qt <- q(log(ok$scale_trend)); qr <- q(log(ok$scale_residual)); qg <- q(ok$outer_gradient_max); qu <- q(log(ok$stored_scale_curvature))
    rows[[length(rows) + 1L]] <- data.frame(group_set = gs, arm = ar$arm, rate_set = ar$rate_set, form = "U2", n_planned = nrow(x), n_ok = sum(x$file_state == "ok"), n_error_recorded = sum(x$file_state == "error"),
# L2D-S4 change (end)
      n_failed_final = sum(x$file_state == "failed_final"), n_not_complete = sum(x$file_state %in% c("started", "absent")),
      share_error = (sum(x$file_state == "error") + sum(x$file_state == "failed_final")) / nrow(x),
      n_conv0 = sum(ok$convergence %in% 0L), n_conv_other = sum(!(ok$convergence %in% 0L)), n_restart = sum(ok$restart %in% TRUE),
      n_post_error = sum(!is.na(ok$post_error) & nzchar(ok$post_error)), n_structure_failed = sum(ok$structure_ok %in% FALSE),
      outer_gradient_max_q25 = qg[1L], outer_gradient_max_median = qg[2L], outer_gradient_max_q75 = qg[3L],
      log_scale_trend_q25 = qt[1L], log_scale_trend_median = qt[2L], log_scale_trend_q75 = qt[3L],
# L2D-S4 change (begin; replaces lines 377-377 of the stage-3 file)
      log_scale_residual_q25 = qr[1L], log_scale_residual_median = qr[2L], log_scale_residual_q75 = qr[3L],
      log_u0_scale_curvature_q25 = qu[1L], log_u0_scale_curvature_median = qu[2L], log_u0_scale_curvature_q75 = qu[3L],
      n_optimiser_messages = length(unique(stats::na.omit(ok$optimiser_message))), optimiser_message_top = if (any(!is.na(ok$optimiser_message))) names(sort(table(ok$optimiser_message), decreasing = TRUE))[1L] else NA_character_,
# L2D-S4 change (end)
      median_t_fit_ratio = stats::median((ok$t_fit / ok$stored_seconds)[is.finite(ok$t_fit / ok$stored_seconds)]),
      median_peak_memory_ratio = stats::median((ok$peak_memory / ok$stored_peak_memory)[is.finite(ok$peak_memory / ok$stored_peak_memory)]), stringsAsFactors = FALSE)
  }
  kn_l2d_bind(rows)
}
# Counts: planned fits by group set, arm and rate set; units by class and set; units not in the pair set, by reason (5.1 change 2).   # L2D-S4 change
kn_l2d_counts <- function(fits, U) {
  rows <- list(); add <- function(...) rows[[length(rows) + 1L]] <<- data.frame(..., stringsAsFactors = FALSE)
# L2D-S4 change (begin; replaces lines 386-398 of the stage-3 file)
  for (gs in names(KSC$group_sets)) for (ar in KSC$arm_rates) {
    if (!is.null(fits)) {
      x <- fits[fits$form == "U2" & fits$arm == ar$arm & fits$variant == "L2d-U2" & fits$group %in% KSC$group_sets[[gs]] & fits$rate_id %in% ar$rates, , drop = FALSE]
      if (nrow(x)) add(item = "planned_fits", group_set = gs, arm = ar$arm, rate_set = ar$rate_set, form = "U2", level = "all", value = nrow(x))
    }
    if (is.null(U)) next
    for (f in KSC$forms) {
      x <- U[U$arm == ar$arm & U$form == f & U$group %in% KSC$group_sets[[gs]] & U$rate_id %in% ar$rates, , drop = FALSE]
      if (!nrow(x)) next
      add(item = "units", group_set = gs, arm = ar$arm, rate_set = ar$rate_set, form = f, level = "all", value = nrow(x))
      add(item = "units_with_value", group_set = gs, arm = ar$arm, rate_set = ar$rate_set, form = f, level = "all", value = sum(x$has_value %in% TRUE))
      add(item = "units_dropped_no_value", group_set = gs, arm = ar$arm, rate_set = ar$rate_set, form = f, level = "all", value = sum(!(x$has_value %in% TRUE)))
      add(item = "units_in_pair", group_set = gs, arm = ar$arm, rate_set = ar$rate_set, form = f, level = "all", value = sum(x$in_pair %in% TRUE))
      for (k in c("both", "gain_only", "loss_only", "none")) add(item = "units_class", group_set = gs, arm = ar$arm, rate_set = ar$rate_set, form = f, level = k, value = sum(x$class_p == k & x$in_pair %in% TRUE))
      if (f == "U0") for (rs in sort(unique(x$pair_reason[!(x$pair_reason %in% "in_pair")]), method = "radix")) add(item = "units_not_in_pair", group_set = gs, arm = ar$arm, rate_set = ar$rate_set, form = f, level = rs, value = sum(x$pair_reason %in% rs))
    }
# L2D-S4 change (end)
  }
  kn_l2d_bind(rows)
}
# M7 by form: the shares wrongly low among karyotypes that appear later (stage 1's candidate rows), by class. `later`: rows of l2d_later() with form, arm and group, rate_id.   # L2D-S4 change
kn_l2d_m7_summary <- function(later) {
  if (is.null(later) || !nrow(later)) return(NULL)
  rows <- list()
# L2D-S4 change (begin; replaces lines 406-407 of the stage-3 file)
  for (gs in names(KSC$group_sets)) for (ar in KSC$arm_rates) for (f in KSC$forms) {
    x <- later[later$arm == ar$arm & later$form == f & later$group %in% KSC$group_sets[[gs]] & later$rate_id %in% ar$rates, , drop = FALSE]
# L2D-S4 change (end)
    if (!nrow(x)) next
    for (k in c("all", "both", "gain_only", "loss_only", "none", "not_unit")) {
      i <- which(k == "all" | x$class == k)
      if (!length(i) && k != "all") next
      sh <- function(col) { v <- x[[col]][i]; v <- v[!is.na(v)]; if (length(v)) mean(v) else NA_real_ }
      rows[[length(rows) + 1L]] <- data.frame(group_set = gs, arm = ar$arm, rate_set = ar$rate_set, form = f, class = k, n = length(i), share_low_A0 = sh("low_A0"), share_low_A1 = sh("low_A1"),   # L2D-S4 change
                                              share_low_A0n = sh("low_A0n"), share_low_A1n = sh("low_A1n"), stringsAsFactors = FALSE)
    }
  }
  kn_l2d_bind(rows)
}
# L2D-S4 change (begin; replaces lines 419-422 of the stage-3 file)
# Package D (5.1 change 11): pairs of U2 against U0 for every score of km_fit_measures, by km_pair(); cells by km_cell(); and R_d (5.4), package D's error as a pooled ratio.
# `ds`: one row per fit with dataset_id, base_id, arm, form, status, truth_valid, group, rate_id and the score columns; `meta`: one row per data set with in_pilot and generator.
KSC_NOT_SCORES <- c("dataset_id", "base_id", "arm", "form", "status", "truth_valid", "theta", "group", "rate_id", "fit_id", "in_pilot", "generator")
# The data-set pool of R_d for d = 0, 1, 2: truth valid, both fits `ok`, rmse_d finite under both forms. n_nodes_d must be equal under the two forms on every data set (a difference is a defect, S-4c).
kn_l2d_rd_datasets <- function(ds) {
  x0 <- ds[ds$form == "U0", , drop = FALSE]; x2 <- ds[ds$form == "U2", , drop = FALSE]
  key <- function(x) paste(x$dataset_id, x$arm, sep = "\r")
  m <- match(key(x2), key(x0)); keep <- !is.na(m)
  x2 <- x2[keep, , drop = FALSE]; x0 <- x0[m[keep], , drop = FALSE]
  if (!nrow(x2)) return(NULL)
  ok <- (x2$truth_valid %in% TRUE) & (x0$truth_valid %in% TRUE) & (x2$status %in% "ok") & (x0$status %in% "ok")
  out <- list()
  for (d in 0:2) {
    n0 <- x0[[paste0("n_nodes_d", d)]]; n2 <- x2[[paste0("n_nodes_d", d)]]; r0 <- x0[[paste0("rmse_d", d)]]; r2 <- x2[[paste0("rmse_d", d)]]
    if (is.null(n0) || is.null(r0)) next
    bad <- is.finite(n0) & is.finite(n2) & n0 != n2
    if (any(bad)) l2d_defect(sprintf("stop S-4c: n_nodes_d%d differs between U0 and U2 on %s (the pooling of R_d is not valid)", d, x2$dataset_id[bad][1L]))
    inp <- ok & is.finite(r0) & is.finite(r2) & is.finite(n2)
    out[[length(out) + 1L]] <- data.frame(dataset_id = x2$dataset_id, arm = x2$arm, base_id = as.character(x2$base_id), group = x2$group, rate_id = x2$rate_id, d = d, in_pool = inp,
                                         n = n2, s2 = n2 * r2^2, s0 = n0 * r0^2, stringsAsFactors = FALSE)
  }
  kn_l2d_bind(out)
}
# The values of R_d by base: sqrt(sum n * rmse(U2)^2 / sum n * rmse(U0)^2) over the data sets of a base. A base has a value with at least 20 karyotypes from at least 3 data sets and a positive denominator
# (this note's choice by analogy with Cu's rule: C10b of the note).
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
# L2D-S4 change (end)
  score_cols <- score_cols[vapply(ds[score_cols], is.numeric, NA)]
  pairs <- list(); cells <- list(); bases <- list()
# L2D-S4 change (begin; replaces lines 425-427 of the stage-3 file)
  rdd <- kn_l2d_rd_datasets(ds)
  for (arm in sort(unique(ds$arm), method = "radix")) {
    x <- ds[ds$arm == arm, , drop = FALSE]
# L2D-S4 change (end)
    st <- data.frame(dataset_id = x$dataset_id, base_id = x$base_id, variant = x$form, status = x$status, truth_valid = x$truth_valid, x[score_cols], stringsAsFactors = FALSE)
# L2D-S4 change (begin; replaces lines 429-433 of the stage-3 file)
    one <- x[x$form == "U2", , drop = FALSE]; one <- one[!duplicated(one$dataset_id), , drop = FALSE]
    info <- data.frame(dataset_id = one$dataset_id, group = one$group, rate_id = one$rate_id, in_pilot = meta$in_pilot[match(one$dataset_id, meta$dataset_id)], generator = meta$generator[match(one$dataset_id, meta$dataset_id)], stringsAsFactors = FALSE)
    P <- list()
    for (sc in score_cols) {
      d <- km_pair(st, "U2", "U0", sc, "difference"); if (!nrow(d)) next
      g <- if (grepl("^(rmse|edge_rmse)_d[0-9]$", sc)) km_pair(st, "U2", "U0", sc, "rmse_gain") else NULL
      p <- data.frame(dataset_id = d$dataset_id, base_id = d$base_id, arm = arm, score = sc, value = d$value_a, value_U0 = d$value_b, diff = d$paired,
# L2D-S4 change (end)
                      gain = if (is.null(g)) NA_real_ else g$paired[match(d$dataset_id, g$dataset_id)], evaluable = d$evaluable, reason = d$reason, stringsAsFactors = FALSE)
      P[[sc]] <- p; pairs[[length(pairs) + 1L]] <- p   # L2D-S4 change
    }
# L2D-S4 change (begin; replaces lines 445-445 of the stage-3 file)
    for (gs in names(KSC$group_sets)) for (ar in KSC$arm_rates[vapply(KSC$arm_rates, function(a) a$arm == arm, NA)]) {
      splits <- list(list(split = "none", level = "all", ok = rep(TRUE, nrow(info))))
      if (gs %in% KSC$split_groups) {
        for (l in c("in", "out")) splits[[length(splits) + 1L]] <- list(split = "pilot", level = l, ok = info$in_pilot %in% (l == "in"))
        for (l in KSC$generators) splits[[length(splits) + 1L]] <- list(split = "generator", level = l, ok = info$generator %in% l)
      }
      for (sp in splits) {
        inset <- info$dataset_id[info$group %in% KSC$group_sets[[gs]] & info$rate_id %in% ar$rates & sp$ok]
        if (!length(inset)) next
        add <- function(measure, bv, rule = "km") {   # L2D-S4 fix1
          key <- kn_l2d_cell_key(gs, arm, ar$rate_set, "datasets", sp$split, sp$level, "U2", measure)
          nd <- if (is.null(bv)) 0L else sum(bv$n_datasets)         # the count of a cell is its data sets (the base values carry theirs), not its bases (fix 3)   # L2D-S4 fix1
          id <- data.frame(group_set = gs, arm = arm, rate_set = ar$rate_set, unit_set = "datasets", split_by = sp$split, level = sp$level, form = "U2", measure = measure, stringsAsFactors = FALSE)
# L2D-S4 fix1 (begin)
          if (identical(rule, "cu")) {                              # R_d: interval and flags as Cu (5.4, note 7 point 8): kn_l2d_cell_stat, exactly five bases give the smallest and the largest value (fix 3)
            cs <- if (is.null(bv)) kn_l2d_cell_stat(character(0), numeric(0), key) else kn_l2d_cell_stat(bv$base_id, bv$value, key)
            row <- data.frame(n_base = cs$n_base, n_base_lt10 = cs$n_base_lt10, n_units = nd, n_datasets = nd, median = cs$median, lo = cs$lo, hi = cs$hi, pooled = NA_real_, status = cs$status, key = cs$key, seed = cs$seed, stringsAsFactors = FALSE)
          } else {
            cl <- if (is.null(bv)) km_cell(character(0), numeric(0), key) else km_cell(bv$base_id, bv$value, key)
            row <- data.frame(n_base = cl$n_base, n_base_lt10 = cl$few & cl$n_base >= 5L, n_units = nd, n_datasets = nd, median = cl$median, lo = cl$ci_low, hi = cl$ci_high,
                              pooled = NA_real_, status = if (cl$n_base >= 5L) "ok" else "insufficient", key = key, seed = km_seed(key), stringsAsFactors = FALSE)
          }
          cells[[length(cells) + 1L]] <<- cbind(id, row)
# L2D-S4 fix1 (end)
          if (!is.null(bv) && nrow(bv)) bases[[length(bases) + 1L]] <<- cbind(id, base_id = bv$base_id, value = bv$value, n_sides = NA_integer_, n_units = bv$n_datasets, n_datasets = bv$n_datasets, stringsAsFactors = FALSE)
        }
        for (sc in names(P)) {
          for (what in if (grepl("^(rmse|edge_rmse)_d[0-9]$", sc)) c("diff", "gain") else "diff") {
            p <- P[[sc]]; sel <- p$dataset_id %in% inset & p$evaluable & is.finite(p[[what]])
            lm <- if (any(sel)) km_landscape_means(p$base_id[sel], p[[what]][sel]) else NULL
            add(if (what == "diff") paste0("D:", sc) else paste0("G:", sc), if (is.null(lm) || !nrow(lm)) NULL else data.frame(base_id = lm$base_id, value = lm$value, n_datasets = lm$n_datasets, stringsAsFactors = FALSE))
          }
        }
        if (!is.null(rdd)) for (d in 0:2) {
          r <- rdd[rdd$arm == arm & rdd$d == d & rdd$in_pool & rdd$dataset_id %in% inset, , drop = FALSE]
          add(paste0("R_d", d), kn_l2d_rd_bases(r$base_id, r$dataset_id, r$n, r$s2, r$s0), "cu")   # L2D-S4 fix1
        }
      }
      if (!is.null(progress)) progress(paste(gs, arm, ar$rate_set))
    }
# L2D-S4 change (end)
  }
  list(pairs = kn_l2d_bind(pairs), cell = kn_l2d_bind(cells), base = kn_l2d_bind(bases))
# L2D-S4 change (begin; added)
}
# Package D's sign words (6.5; no band, no tolerance). R_d: `higher` when lo > 1, `lower` when hi < 1; the paired differences: about 0. Fewer than 5 bases: `too little to tell`.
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
  for (r in seq_len(nrow(KSC$readings))) {
    rd <- KSC$readings[r, ]
    x <- cell[cell$group_set == rd$group_set & cell$arm == rd$arm & cell$rate_set == rd$rate_set & cell$unit_set == "datasets" & cell$split_by == rd$split_by & cell$level == rd$level, , drop = FALSE]
    for (me in c(paste0("R_d", 0:2), paste0("D:", KSC_SIGN_SCORES))) {
      y <- x[x$measure == me, , drop = FALSE]; if (!nrow(y)) next
      sc <- sub("^D:", "", me); about <- if (grepl("^R_d", me)) 1 else 0
      out[[length(out) + 1L]] <- data.frame(reading = rd$reading, group_set = rd$group_set, arm = rd$arm, rate_set = rd$rate_set, split_by = rd$split_by, level = rd$level, score = sc, n_base = y$n_base[1L],
                                            median = y$median[1L], lo = y$lo[1L], hi = y$hi[1L], about = about, word = kn_l2d_sign_word(y$median[1L], y$lo[1L], y$hi[1L], y$n_base[1L], about), better_is = kn_l2d_sign_better(sc), stringsAsFactors = FALSE)
    }
  }
  kn_l2d_bind(out)
# L2D-S4 change (end)
}

# ---- 6. The per-data-set job (units) ------------------------------------------------------------------------------------------------------------------
KSC_UNIT_COLS <- c("dataset_id", "base_id", "group", "background", "rate_id", "generator", "arm", "form", "fit_id", "dt", "theta", "beta_given", "birth_rate",
  "major", "chrom", "n_major", "major_check", "is_founder", "major_mult", "x", "x_bin", "gain_kary", "loss_kary", "gain_c0", "gain_c1", "loss_c0", "loss_c1", "gain_obs", "loss_obs",
  "gain_info", "loss_info", "gain_is_major", "loss_is_major", "all_base", "gain_mult", "loss_mult", "marked_side", "class_p", "class_s", "evt_unit", "form_reference", "is_form_ref",
  "has_value", "in_pair", "pair_reason", "in_pilot", "t_gain", "t_loss", "off_gain", "off_loss", "p_gain", "p_loss", "g_gain", "g_loss",   # L2D-S4 change
  "n_lev_p", "lev_fit_p", "levn_fit_p", "levg_fit_p", "lev_true_p", "n_lev_s", "lev_fit_s", "levn_fit_s", "levg_fit_s", "lev_true_s", "lev_half", "levA_fit", "levB_fit", "levA_true", "levB_true",
  "n_lev", "lev_fit", "levn_fit", "lev_true", "n_lev_pair", "lev_fit_pair", "levn_fit_pair", "lev_true_pair",
  "err_gain", "err_loss", "err_unf", "errn_unf", "err_A0", "err_A0n", "err_A1", "err_A1s", "err_A1n", "low_A0", "high_A0", "low_A1", "high_A1", "low_A0n", "high_A0n", "low_A1n", "high_A1n",
  "inf_side", "m6_case")

# L2D-S4 change (begin; replaces lines 460-461 of the stage-3 file)
# The fields of one planned fit (5.6) from its record (NULL when the file is absent). `stored`: the stored default record of the same data set and arm. `table`: identity, first or fit; `carry`: a row stage 3 fitted.
kn_l2d_fit_row <- function(id, rec, state, stored, size, ds_flags, variant, purpose, form, arm, k, table = NA_character_, carry = FALSE) {
# L2D-S4 change (end)
  l2d <- if (is.null(rec)) NULL else rec$extra$l2d
  g <- function(x, d = NA) if (is.null(x) || !length(x)) d else x[[1L]]
# L2D-S4 change (begin; replaces lines 464-466 of the stage-3 file)
  cl <- function(x) gsub("[\t\r\n]+", " ", as.character(x))        # free text goes into a tab-separated table
  data.frame(fit_id = id, dataset_id = ds_flags$dataset_id, base_id = ds_flags$base_id, group = ds_flags$group, background = ds_flags$background, rate_id = ds_flags$rate_id, generator = ds_flags$generator, arm = arm, form = form,
    variant = variant, purpose = purpose, table = table, carry = carry, in_pilot = ds_flags$in_pilot, in_identity_set = ds_flags$in_identity_set, start_k = k,
    stored_fit_id = g(l2d$stored_fit_id, NA_character_), file_state = state, status = g(rec$status, NA_character_), message = cl(g(rec$message, NA_character_)), optimiser_message = cl(g(l2d$optimiser_message, NA_character_)), convergence = g(rec$convergence, NA_integer_),
# L2D-S4 change (end)
    objective = g(l2d$objective, NA_real_), objective_nlminb = g(l2d$objective_nlminb, NA_real_), outer_gradient_max = g(l2d$outer_gradient_max, NA_real_), restart = g(l2d$restart, NA),
    history = g(l2d$history, NA_real_), scale_trend = g(l2d$scale_trend, NA_real_), scale_curvature = g(l2d$scale_curvature, NA_real_), scale_residual = g(l2d$scale_residual, NA_real_),
    stored_scale_curvature = if (is.null(stored)) NA_real_ else unname(l2d_scales_vec(stored)[["curvature"]]),   # L2D-S4 change
    reference = g(l2d$reference, NA_character_), dominant = g(l2d$dominant, NA_character_), n_domain = g(rec$extra$n_domain, NA_integer_),
    domain_equal_stored = if (is.null(rec) || is.null(stored)) NA else identical(as.character(unlist(rec$domain)), as.character(unlist(stored$domain))),
    seconds = g(rec$seconds, NA_real_), seconds_fit = g(l2d$seconds_fit, NA_real_), seconds_post = g(l2d$seconds_post, NA_real_), seconds_checks = g(l2d$seconds_checks, NA_real_),
    t_fit = if (is.null(rec)) NA_real_ else g(rec$seconds) - g(l2d$seconds_post, 0) - g(l2d$seconds_checks, 0),
    stored_seconds = g(stored$seconds, NA_real_), peak_memory = g(rec$peak_memory, NA_real_), stored_peak_memory = g(stored$peak_memory, NA_real_),
    memory_tier = g(rec$memory_tier, NA_character_), node = g(rec$node, NA_character_), seed = g(rec$seed, NA_integer_), seed_key = g(rec$seed_key, NA_character_),
    seed_equal_stored = if (is.null(rec) || is.null(stored)) NA else identical(rec$seed, stored$seed) && identical(rec$seed_key, stored$seed_key) && identical(rec$extra$as_alfak_seed, stored$extra$as_alfak_seed),
    beta_equal_stored = if (is.null(rec) || is.null(stored)) NA else isTRUE(all.equal(as.numeric(rec$beta_given), as.numeric(stored$beta_given), tolerance = 0)),   # L2D-S4 change
    structure_ok = g(l2d$structure_ok, NA), stored_convergence = g(stored$convergence, NA_integer_), joint_objective = g(l2d$joint_objective, NA_real_),
    inner_gradient_max = g(l2d$inner_gradient_max, NA_real_), post_error = cl(g(l2d$post_error, NA_character_)), record_bytes = size,   # L2D-S4 change
    library_hash = g(rec$library_hash, NA_character_), patch_sha256 = g(rec$extra$patch_sha256, NA_character_), build_sha256 = g(rec$extra$build_sha256, NA_character_), stringsAsFactors = FALSE)
}
# L2D-S4 change (begin; added)
# <B>, the build hash of the library the new records must carry (4.1 of the note: the four files of lib_l2d_form/karst, as the plug-in computes it).
kn_l2d_s4_build_sha256 <- function(pkg_dir = file.path(Sys.getenv("KN_STUDY"), "lib_l2d_form", "karst")) {
  rel <- c("DESCRIPTION", "R/karst.rdb", "R/karst.rdx", "libs/karst.so"); rel <- rel[order(rel, method = "radix")]
  f <- file.path(pkg_dir, rel)
  if (!all(file.exists(f))) stop("the library lacks: ", paste(rel[!file.exists(f)], collapse = ", "), call. = FALSE)
  kn_assert_dev_path(f)
  digest::digest(enc2utf8(paste(paste0(vapply(f, function(p) digest::digest(file = p, algo = "sha256"), ""), "  ", rel, "\n"), collapse = "")), algo = "sha256", serialize = FALSE)
}
# L2D-S4 change (end)

# L2D-S4 change (begin; replaces lines 481-482 of the stage-3 file)
# One data set. `x`: l2d_load_dataset() result (truth, stored fits by arm, target). `new`: list by arm of list by form (U2) of records or NULL. `flags`: in_pilot and in_identity_set of the data set.
# `arms`: oracle and default, or both (r1; its one stored record is under both names of x$fits). Returns list(units, later, d, centre, derr); stops (l2d_defect) when a record contradicts the stored one.
# L2D-S4 change (end)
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
  units <- list(); later <- list(); dsc <- list(); centre <- list()
  for (a in arms) {
# L2D-S4 change (begin; replaces lines 501-501 of the stage-3 file)
    stored_arm <- if (identical(a, "both")) "oracle" else a
    rec <- list(U0 = x$fits[[stored_arm]], U2 = new[[a]]$U2)
# L2D-S4 change (end)
    ok <- vapply(rec, function(r) !is.null(r) && l2d_rec_status(r) == "ok" && l2d_has_prediction(r), NA)
    for (f in KSC$forms_new) if (ok[[f]]) {
      chk(identical(as.character(unlist(rec[[f]]$domain)), dom), sprintf("the %s record of the %s arm holds a domain that differs from the stored record's", f, a))
      chk(isTRUE(all.equal(as.numeric(rec[[f]]$beta_given), as.numeric(rec$U0$beta_given), tolerance = 0)), sprintf("the %s record's beta_given differs from the stored record's", f))
    }
    Fv <- lapply(stats::setNames(KSC$forms, KSC$forms), function(f) if (ok[[f]]) l2d_pred_vec(rec[[f]]) else NULL)
    beta <- lapply(stats::setNames(KSC$forms, KSC$forms), function(f) if (ok[[f]]) as.numeric(rec[[f]]$beta_given) else NULL)
    fit_ids <- lapply(stats::setNames(KSC$forms, KSC$forms), function(f) if (is.null(rec[[f]])) NA_character_ else as.character(rec[[f]]$fit_id))
    refs <- list(U0 = NULL, U2 = if (ok[["U2"]]) rec$U2$extra$l2d$reference else NULL)   # L2D-S4 change
    # the centre of each new fit against the centre stage 1's x uses (7.6): a difference above 1e-9 is flagged per data set
    for (f in KSC$forms_new) if (!is.null(rec[[f]])) {
      cr <- as.numeric(rec[[f]]$extra$l2d$centre)
      centre[[length(centre) + 1L]] <- data.frame(fit_id = fit_ids[[f]], centre_diff = if (length(cr) == length(sk$centre)) max(abs(cr - sk$centre)) else NA_real_, stringsAsFactors = FALSE)
    }
    tb <- kn_l2d_arm_table(sk, row, a, Fv, beta, fit_ids, refs, dom, lab, th)
    if (is.null(tb)) next
# L2D-S4 change (begin; replaces lines 518-518 of the stage-3 file)
    tb$in_pilot <- flags$in_pilot
    tb$pair_reason <- rep(kn_l2d_pair_reason(kn_l2d_unit_sets(sk$units, Fv)$has, rec$U2, ok[["U2"]]), times = length(KSC$forms))
# L2D-S4 change (end)
    units[[length(units) + 1L]] <- tb
    for (f in KSC$forms) if (ok[[f]]) {
      Uf <- tb[tb$form == f & tb$in_pair, , drop = FALSE]   # L2D-S4 change
      lt <- l2d_later(sk, Uf, Fv[[f]], beta[[f]], 1, x$target, nodes, dom, th)
      if (!is.null(lt$rows)) later[[length(later) + 1L]] <- cbind(data.frame(dataset_id = row$dataset_id, base_id = as.character(row$base_id), group = row$group, rate_id = row$rate_id, arm = a, form = f, stringsAsFactors = FALSE), lt$rows)   # L2D-S4 change
      if (!is.null(edges)) {
        m <- tryCatch(km_fit_measures(truth, rec[[f]]$prediction, edges), error = function(e) { derr[[length(derr) + 1L]] <<- data.frame(dataset_id = row$dataset_id, arm = a, form = f, where = "km_fit_measures", message = conditionMessage(e), stringsAsFactors = FALSE); NULL })
        if (!is.null(m)) dsc[[length(dsc) + 1L]] <- cbind(data.frame(dataset_id = row$dataset_id, base_id = as.character(row$base_id), arm = a, form = f, fit_id = fit_ids[[f]], status = rec[[f]]$status, truth_valid = TRUE,
                                                                     group = row$group, rate_id = row$rate_id, stringsAsFactors = FALSE),   # L2D-S4 change
                                                          m[, setdiff(names(m), "dataset_id"), drop = FALSE])
      }
    }
  }
  list(units = kn_l2d_bind(units), later = kn_l2d_bind(later), d = kn_l2d_bind(dsc), centre = kn_l2d_bind(centre), derr = kn_l2d_bind(derr))
}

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

kn_l2d_score_args <- function(a) {
  opt <- function(k, d = NULL) if (k %in% a) a[match(k, a) + 1L] else d
# L2D-S4 change (begin; replaces lines 553-554 of the stage-3 file)
  list(mode = a[1L], s1 = opt("--s1-dir"), run2 = opt("--run2-root"), l2d = opt("--l2d-root"), s3 = opt("--s3-dir"), out = opt("--out"), part = as.integer(opt("--part", 1L)), of = as.integer(opt("--of", 1L)),
       failed_dir = opt("--failed-dir"), build = opt("--build-sha256"), of_given = "--of" %in% a)   # L2D-S4 fix1
}
# The standing stop "a hash that differs" (12): at its start every scoring job compares today's sha256 of every file this scorer sources with the protocol hash file (<root>/protocol_sha256.txt; lines `<sha256>  <path>`, the
# other lines are free text). A sourced file that is not listed is a stop too. `files`: paths relative to the study folder.
KSC_SOURCED <- c("R/kn_boot_guard.R", "R/kn_guard.R", "R/kn_split_guard.R", "R/kn_run2_lib.R", "R/kn_measures.R", "R/kn_d4_score_lib.R", "R/kn_d4_table_lib.R", "R/kn_d4b_score_lib.R", "R/kn_l1e_lib_Ver3.R", "R/kn_l2d_lib_Ver3.R", "R/kn_l2d_s4_score_Ver2.R")   # L2D-S4 fix1
kn_l2d_protocol_check <- function(protocol_file, study = Sys.getenv("KN_STUDY"), files = KSC_SOURCED) {
  if (!file.exists(protocol_file)) stop(sprintf("stop: the protocol hash file %s does not exist (a stage-4 scoring job compares the files it sources with it)", protocol_file), call. = FALSE)
  ln <- readLines(protocol_file, warn = FALSE); m <- regmatches(ln, regexec("^([0-9a-f]{64})  +(\\S+)$", ln))
  m <- m[lengths(m) == 3L]; listed <- stats::setNames(vapply(m, `[`, "", 2L), vapply(m, `[`, "", 3L))
  miss <- setdiff(files, names(listed)); if (length(miss)) stop(sprintf("stop: sourced file(s) not listed in the protocol hash file: %s", paste(miss, collapse = ", ")), call. = FALSE)
  today <- vapply(files, function(f) digest::digest(file = file.path(study, f), algo = "sha256"), "")
  bad <- files[today != unname(listed[files])]
  if (length(bad)) stop(sprintf("stop: a hash that differs from the protocol hash file: %s", paste(bad, collapse = ", ")), call. = FALSE)
  invisible(TRUE)
}
# L2D-S4 fix1 (begin)

# Fix 7: the summary needs every part of the units job. A part with no data set writes nothing, so N must not exceed the number of data sets; fits_NNN and units_NNN must exist for 1..N.
kn_l2d_parts_missing <- function(parts_dir, n) {
  want <- c(sprintf("fits_%03d.tsv.gz", seq_len(n)), sprintf("units_%03d.tsv.gz", seq_len(n)))
  want[!file.exists(file.path(parts_dir, want))]
}
# With --s1-dir: every kept data set of stage 1 must have its planned fits in the fits table (the second way of the audit to see a lost part).
kn_l2d_frame_missing <- function(fits, kept_ids) setdiff(kept_ids, fits$dataset_id)
# L2D-S4 fix1 (end)
# 7, first row: the scorer run again on stage 3's `avg` data sets (oracle arm, lit1 to lit3) against stage 3's per-base Cu, Ci, Cu_n, Ci_n (pair set, form U2, no split). A base is judged when the
# `prediction` of every one of its carry-over fits is identical to stage 3's (`judged_ids`: the data sets whose oracle carry-over fit has an identical prediction). Pass: every judged base within 1e-10 and the same bases
# have a value. No judged base: the check did not run (reported, never a pass).
kn_l2d_s4_cu_ci_bases <- function(U, f = "U2") {
  W <- kn_l2d_wide(U); S <- kn_l2d_sides(W)
  if (!is.null(S)) { S$base_id <- W$base_id[S$idx]; S$dataset_id <- W$dataset_id[S$idx] }
  os <- W$class_p %in% c("gain_only", "loss_only"); ru <- which(os & W[[paste0("in_pair_", f)]])
  ri <- if (is.null(S)) integer(0) else which(W[[paste0("in_pair_", f)]][S$idx])
  list(Cu = if (length(ru)) kn_l2d_ratio_bases(W$base_id[ru], W$dataset_id[ru], W[[paste0("err_unf_", f)]][ru], W$err_unf_U0[ru]),
       Cu_n = if (length(ru)) kn_l2d_ratio_bases(W$base_id[ru], W$dataset_id[ru], W[[paste0("errn_unf_", f)]][ru], W$errn_unf_U0[ru]),
       Ci = if (length(ri)) kn_l2d_ratio_bases(S$base_id[ri], S$dataset_id[ri], S[[paste0("e_", f)]][ri], S$e_U0[ri]),
       Ci_n = if (length(ri)) kn_l2d_ratio_bases(S$base_id[ri], S$dataset_id[ri], S[[paste0("en_", f)]][ri], S$en_U0[ri]))
}
kn_l2d_s4_check_vs_s3 <- function(U, s3_base, avg_ids, judged_ids, tol = KSC$ok_tol) {
  Us <- U[U$arm == "oracle" & U$rate_id %in% KSC$rates & U$dataset_id %in% avg_ids, , drop = FALSE]
  base_of <- Us$base_id[match(avg_ids, Us$dataset_id)]; names(base_of) <- avg_ids
  judged_base <- vapply(split(avg_ids %in% judged_ids, base_of), all, NA)
  ours <- if (nrow(Us)) kn_l2d_s4_cu_ci_bases(Us) else list()
  rows <- list()
  for (me in c("Cu", "Ci", "Cu_n", "Ci_n")) {
    s3 <- s3_base[s3_base$stratum_set == "avg" & s3_base$arm == "oracle" & s3_base$unit_set == "pair" & s3_base$split_by == "none" & s3_base$form == "U2" & s3_base$measure == me, , drop = FALSE]
    o <- ours[[me]]; ids <- sort(unique(c(as.character(s3$base_id), if (!is.null(o)) o$base_id, names(judged_base))), method = "radix")
    v3 <- s3$value[match(ids, as.character(s3$base_id))]; v4 <- if (is.null(o)) rep(NA_real_, length(ids)) else o$value[match(ids, o$base_id)]
    j <- unname(judged_base[ids]); j[is.na(j)] <- FALSE
    rows[[length(rows) + 1L]] <- data.frame(measure = me, base_id = ids, judged = j, value_stage3 = v3, value_stage4 = v4, diff = abs(v3 - v4), same_presence = is.finite(v3) == is.finite(v4),
                                            pass = ifelse(j, is.finite(v3) == is.finite(v4) & (!is.finite(v3) | abs(v3 - v4) <= tol), NA), stringsAsFactors = FALSE)
  }
  tab <- do.call(rbind, rows)
  ran <- any(tab$judged)
  list(table = tab, ran = ran, pass = ran && all(tab$pass[tab$judged]))
# L2D-S4 change (end)
}
kn_l2d_sc_read <- function(f) { kn_run2_assert_guard(); con <- if (grepl("\\.gz$", f)) gzfile(f, "rt") else file(f, "rt"); on.exit(close(con)); utils::read.delim(con, stringsAsFactors = FALSE, quote = "", comment.char = "", na.strings = "NA") }

kn_l2d_score_main <- function(argv) {
  A <- kn_l2d_score_args(argv)
  say <- function(...) cat(sprintf(...), "\n", sep = "")
  if (is.null(A$l2d)) stop("--l2d-root is required", call. = FALSE)
# L2D-S4 change (begin; replaces lines 562-562 of the stage-3 file)
  if (!grepl("^l2d_s4_[A-Za-z0-9_.-]+$", basename(sub("/+$", "", A$l2d)))) stop(sprintf("refused: %s is not a stage-4 label folder (l2d_s4_<date>)", A$l2d), call. = FALSE)
  if (nzchar(Sys.getenv("KN_SUPERSEDE", ""))) stop("refused: KN_SUPERSEDE is set; a stage-4 label is never overwritten", call. = FALSE)
# L2D-S4 change (end)
  A$out <- if (is.null(A$out)) file.path(A$l2d, "tables") else A$out
  kn_run2_assert_guard()
  kn_l2d_protocol_check(file.path(A$l2d, "protocol_sha256.txt"))                  # the standing stop "a hash that differs" (12), at the start of every scoring job   # L2D-S4 change
  if (A$mode == "units") {
# L2D-S4 change (begin; replaces lines 566-568 of the stage-3 file)
    if (is.null(A$s1) || is.null(A$run2) || is.null(A$s3)) stop("--s1-dir, --run2-root and --s3-dir are required for units", call. = FALSE)
    sel <- kn_l2d_sc_read(file.path(A$s3, "l2d_s3_select.tsv"))
    s3f <- kn_l2d_sc_read(file.path(A$s3, "l2d_s3_fits.tsv")); carry_ids <- s3f$fit_id[s3f$variant == "L2d-U2"]
    idf <- file.path(A$out, "l2d_s4_identity_set.tsv"); id_set <- if (file.exists(idf)) kn_l2d_sc_read(idf) else NULL
    id_arms <- if (is.null(id_set)) list() else stats::setNames(strsplit(id_set$arms, ",", fixed = TRUE), id_set$dataset_id)
# L2D-S4 change (end)
    s1 <- do.call(rbind, lapply(KL2D$groups, function(g) { f <- file.path(A$s1, g, "l2d_datasets.tsv"); if (file.exists(f)) l2d_read_dev_tsv(f) else NULL }))
# L2D-S4 change (begin; added)
    s1 <- s1[s1$kept %in% c(TRUE, "TRUE"), , drop = FALSE]
    ids <- sort(unique(s1$dataset_id), method = "radix"); mine <- ids[((seq_along(ids) - 1L) %% A$of) + 1L == A$part]
# L2D-S4 change (end)
    say("score units part %d of %d: %d of %d data sets", A$part, A$of, length(mine), length(ids))
# L2D-S4 change (begin; replaces lines 571-571 of the stage-3 file)
    B <- if (is.null(A$build)) kn_l2d_s4_build_sha256() else A$build
    U <- list(); L <- list(); D <- list(); F <- list(); SC <- list(); DE <- list(); bad_structure <- character(0); bad_seed <- character(0); bad_build <- character(0)
# L2D-S4 change (end)
    s1_units <- do.call(rbind, lapply(KL2D$groups, function(g) {
      f <- file.path(A$s1, g, "l2d_units.tsv.gz"); if (!file.exists(f)) return(NULL)
      hd <- l2d_header(f); keep <- c("dataset_id", "split", "arm", "major", "chrom", "err_A0", "err_A1")
      cc <- rep("NULL", length(hd)); names(cc) <- hd; cc[intersect(keep, hd)] <- NA_character_; cc[intersect(keep, intersect(hd, KL2D$text_cols))] <- "character"
      u <- l2d_read_dev_tsv(f, cc); u[u$dataset_id %in% mine, , drop = FALSE]
    }))
    for (id in mine) {
      kn_run2_assert_guard()
      row <- s1[s1$dataset_id == id, , drop = FALSE]
# L2D-S4 change (begin; replaces lines 581-586 of the stage-3 file)
      if (nrow(row) != 1L) l2d_defect(sprintf("%s is not one kept data set of stage 1", id))
      flags <- list(dataset_id = id, base_id = as.character(row$base_id), group = row$group, background = row$background, rate_id = row$rate_id, generator = row$generator,
                    in_pilot = id %in% sel$dataset_id, in_identity_set = id %in% names(id_arms))
      arms <- if (identical(as.character(row$rate_id), "r1")) "both" else c("oracle", "default")
      pr <- data.frame(dataset_id = id, view = if (identical(arms, "both")) "both" else c("oracle", "default"), variant = "default", row_id = kn_run2_fit_id(id, "karst", arms, "default"), method = "karst", rate_id = row$rate_id, stringsAsFactors = FALSE)
# L2D-S4 change (end)
      x <- l2d_load_dataset(row, pr, A$run2, TRUE)
      rd_new <- function(a, v) { fid <- kn_run2_fit_id(id, "karst", a, v); f <- kn_run2_out_file(A$l2d, list(kind = "fit", method = "karst", rate_id = row$rate_id, row_id = fid))
        list(id = fid, file = f, state = kn_run2_row_state(f), rec = if (l2d_exists2(f)) readRDS(f) else NULL, size = if (file.exists(f)) file.info(f)$size else NA_real_) }
      new <- list(); frows <- list()
      for (a in arms) {
# L2D-S4 change (begin; replaces lines 592-600 of the stage-3 file)
        new[[a]] <- list(); stored_arm <- if (identical(a, "both")) "oracle" else a
        r <- rd_new(a, "L2d-U2"); new[[a]]$U2 <- r$rec
        tbl <- if (r$id %in% carry_ids || a %in% id_arms[[id]]) "first" else "fit"
        frows[[length(frows) + 1L]] <- kn_l2d_fit_row(r$id, r$rec, r$state, x$fits[[stored_arm]], r$size, flags, "L2d-U2", if (tbl == "first") "L2d-s4-first" else "L2d-s4-fit", "U2", a, NA_integer_, table = tbl, carry = r$id %in% carry_ids)
        if (a %in% id_arms[[id]]) { r0 <- rd_new(a, "L2d-U0"); frows[[length(frows) + 1L]] <- kn_l2d_fit_row(r0$id, r0$rec, r0$state, x$fits[[stored_arm]], r0$size, flags, "L2d-U0", "L2d-s4-identity", "U0", a, NA_integer_, table = "identity", carry = FALSE) }
# L2D-S4 change (end)
      }
      res <- tryCatch(kn_l2d_score_dataset(row, flags, arms, x, new), l2d_defect = function(e) e)
      if (inherits(res, "l2d_defect")) stop(conditionMessage(res), call. = FALSE)
      if (!is.null(res$units)) {
        s1u <- s1_units[s1_units$dataset_id == id, , drop = FALSE]
        sc <- kn_l2d_scorer_check(res$units, s1u)
        SC[[length(SC) + 1L]] <- cbind(data.frame(dataset_id = id, stringsAsFactors = FALSE), sc)
        if (!isTRUE(sc$pass)) stop(sprintf("%s: the scorer's U0 errors differ from stage 1's (A0 %.3g, A1 %.3g): a defect stop", id, sc$max_diff_A0, sc$max_diff_A1), call. = FALSE)
      }
      if (!is.null(res$centre) && length(frows)) { fb <- kn_l2d_bind(frows); fb$centre_diff <- res$centre$centre_diff[match(fb$fit_id, res$centre$fit_id)]; fb$centre_flag <- fb$centre_diff > 1e-9; frows <- list(fb) }
      if (!is.null(res$units)) U[[length(U) + 1L]] <- res$units[, c(intersect(KSC_UNIT_COLS, names(res$units)))]   # L2D-S4 change
      if (!is.null(res$later)) L[[length(L) + 1L]] <- res$later
      if (!is.null(res$d)) D[[length(D) + 1L]] <- res$d
      F[[length(F) + 1L]] <- kn_l2d_bind(frows)
      fb <- F[[length(F)]]
# L2D-S4 change (begin; replaces lines 616-617 of the stage-3 file)
      bad_structure <- c(bad_structure, fb$fit_id[fb$status %in% "ok" & !(fb$structure_ok %in% TRUE)])          # the structure check stops on every new fit
      bad_seed <- c(bad_seed, fb$fit_id[fb$seed_equal_stored %in% FALSE])                                       # a seed, key or as_alfak seed unequal to the stored one is a stop (note 3.4)
      bad_build <- c(bad_build, fb$fit_id[fb$status %in% "ok" & !(fb$build_sha256 %in% B)])                    # a record whose build_sha256 is not <B> is a stop (5.1)
# L2D-S4 change (end)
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
    if (length(bad_build)) stop(sprintf("STOP: %d new record(s) carry another build_sha256 than the library's (5.1), e.g. %s", length(bad_build), paste(utils::head(bad_build, 3L), collapse = "; ")), call. = FALSE)   # L2D-S4 change
    return(invisible(0L))
  }
  if (A$mode == "summary") {
# L2D-S4 fix1 (begin)
# L2D-S4 change (begin; added)
    n_parts <- if (isTRUE(A$of_given)) A$of else KSC$n_parts
    miss <- kn_l2d_parts_missing(file.path(A$out, "parts"), n_parts)
    if (length(miss)) stop(sprintf("stop: the summary needs all %d parts of job units and %d file(s) are missing (%s%s): run those parts again, or give --of N if the units job ran with N parts", n_parts, length(miss), paste(utils::head(miss, 6L), collapse = ", "), if (length(miss) > 6L) ", ..." else ""), call. = FALSE)
# L2D-S4 change (end)
# L2D-S4 fix1 (end)
    fs <- function(pat) sort(list.files(file.path(A$out, "parts"), pattern = pat, full.names = TRUE))
    rd_all <- function(pat) { l <- lapply(fs(pat), kn_l2d_sc_read); l <- Filter(function(z) nrow(z) > 0L, l); if (length(l)) do.call(rbind, l) else NULL }
    U <- rd_all("^units_"); later <- rd_all("^later_"); dsc <- rd_all("^dscores_"); fits <- rd_all("^fits_")
    if (is.null(U) || is.null(fits)) stop("no parts found under ", file.path(A$out, "parts"), call. = FALSE)
# L2D-S4 change (begin; replaces lines 636-638 of the stage-3 file)
# L2D-S4 fix1 (begin)
    if (!is.null(A$s1)) {                                           # fix 7, second way: every kept data set of stage 1 has its fits in the table
      s1k <- do.call(rbind, lapply(KL2D$groups, function(g) { f <- file.path(A$s1, g, "l2d_datasets.tsv"); if (file.exists(f)) l2d_read_dev_tsv(f) else NULL }))
      lost <- kn_l2d_frame_missing(fits, unique(s1k$dataset_id[s1k$kept %in% c(TRUE, "TRUE")]))
      if (length(lost)) stop(sprintf("stop: %d kept data set(s) of stage 1 have no fit row in the parts (e.g. %s)", length(lost), paste(utils::head(lost, 3L), collapse = ", ")), call. = FALSE)
    }
# L2D-S4 fix1 (end)
    for (cn in c("in_pilot", "in_identity_set", "carry")) fits[[cn]] <- fits[[cn]] %in% c(TRUE, "TRUE")
    U$in_pilot <- U$in_pilot %in% c(TRUE, "TRUE"); if (!is.null(later)) later$arm <- as.character(later$arm)
    for (cn in c("has_value", "in_pair", "gain_obs", "loss_obs", "gain_info", "loss_info", "gain_is_major", "loss_is_major", "is_founder", "evt_unit")) U[[cn]] <- U[[cn]] %in% c(TRUE, "TRUE")
# L2D-S4 change (end)
    U$is_form_ref <- ifelse(is.na(U$is_form_ref), NA, U$is_form_ref %in% c(TRUE, "TRUE"))
# L2D-S4 change (begin; replaces lines 640-640 of the stage-3 file)
    ff <- if (is.null(A$failed_dir) || !dir.exists(A$failed_dir)) character(0) else unlist(lapply(list.files(A$failed_dir, pattern = "^tasks_l2d_s4_.*__rows\\.tsv$", full.names = TRUE), function(f) { x <- kn_l2d_sc_read(f); as.character(x$row_id[x$final %in% c(TRUE, "TRUE")]) }))
    fits$file_state[fits$fit_id %in% ff & !(fits$file_state %in% c("ok", "error"))] <- "failed_final"
# L2D-S4 change (end)
    say("summary: %d unit rows, %d fits, %d later rows", nrow(U), nrow(fits), if (is.null(later)) 0L else nrow(later))
# L2D-S4 change (begin; replaces lines 642-643 of the stage-3 file)
    S <- kn_l2d_s4_summarise(U, fits, later, dsc, progress = function(p) say("  %s done", p))
    meta <- fits[!duplicated(fits$dataset_id), c("dataset_id", "in_pilot", "generator"), drop = FALSE]
    Dt <- if (!is.null(dsc)) kn_l2d_d_tables(dsc, meta) else NULL
# L2D-S4 change (end)
    cell <- kn_l2d_bind(list(S$cell, if (!is.null(Dt)) Dt$cell)); base <- kn_l2d_bind(list(S$base, if (!is.null(Dt)) Dt$base))
    words <- kn_l2d_words_table(cell); rows <- kn_l2d_rows_table(cell, fits, U); sign <- kn_l2d_sign_table(cell)   # L2D-S4 change
    out <- A$out
# L2D-S4 change (begin; replaces lines 647-657 of the stage-3 file)
    l2d_write_tsv(U, file.path(out, "l2d_s4_units.tsv.gz")); l2d_write_tsv(fits, file.path(out, "l2d_s4_fits.tsv")); if (!is.null(later)) l2d_write_tsv(later, file.path(out, "l2d_s4_later.tsv.gz"))
    if (!is.null(dsc)) l2d_write_tsv(dsc, file.path(out, "l2d_s4_dscores.tsv.gz"))
    l2d_write_tsv(base, file.path(out, "l2d_s4_base.tsv.gz")); l2d_write_tsv(cell, file.path(out, "l2d_s4_cell.tsv")); if (!is.null(words)) l2d_write_tsv(words, file.path(out, "l2d_s4_words.tsv"))
    l2d_write_tsv(rows, file.path(out, "l2d_s4_rows.tsv")); de <- rd_all("^d_errors_"); if (!is.null(de)) l2d_write_tsv(de, file.path(out, "l2d_s4_d_errors.tsv")); if (!is.null(S$evt)) l2d_write_tsv(S$evt, file.path(out, "l2d_s4_evt.tsv")); if (!is.null(S$m6)) l2d_write_tsv(S$m6, file.path(out, "l2d_s4_m6.tsv"))
    if (!is.null(sign)) l2d_write_tsv(sign, file.path(out, "l2d_s4_sign.tsv"))
    m7 <- kn_l2d_m7_summary(later); if (!is.null(m7)) l2d_write_tsv(m7, file.path(out, "l2d_s4_m7.tsv"))
    hl <- kn_l2d_health(fits); if (!is.null(hl)) l2d_write_tsv(hl, file.path(out, "l2d_s4_health.tsv"))
    ct <- kn_l2d_counts(fits, U); if (!is.null(ct)) l2d_write_tsv(ct, file.path(out, "l2d_s4_counts.tsv"))
    if (!is.null(Dt) && !is.null(Dt$pairs)) l2d_write_tsv(Dt$pairs, file.path(out, "l2d_s4_d.tsv.gz"))
    # 7: the checks of the scorer. U0 against stage 1 (the units job stopped on any difference); the scorer against stage 3's numbers when stage 3's tables are given
    chk <- rd_all("^chk_scorer_"); lines <- character(0)
    if (!is.null(chk)) lines <- c(lines, sprintf("U0 against stage 1: %d data set(s) checked, %d failed (err_unf = err_A0 to 1e-12)", nrow(chk), sum(!(chk$pass %in% c(TRUE, "TRUE")))))
    s3b <- if (!is.null(A$s3)) file.path(A$s3, "l2d_s3_base.tsv.gz") else NULL
    if (!is.null(s3b) && file.exists(s3b) && file.exists(file.path(A$s3, "l2d_s3_select.tsv")) && file.exists(file.path(out, "l2d_s4_chk_carry.tsv"))) {
      s3sel <- kn_l2d_sc_read(file.path(A$s3, "l2d_s3_select.tsv")); avg_ids <- unique(s3sel$dataset_id[s3sel$stratum %in% c("avg_core", "avg_ext")])
      cc <- kn_l2d_sc_read(file.path(out, "l2d_s4_chk_carry.tsv")); cp <- cc[cc$field == "prediction" & grepl("__oracle__", cc$fit_id, fixed = TRUE), , drop = FALSE]
      judged <- sub("__fit__karst__oracle__L2d-U2$", "", cp$fit_id[cp$identical %in% c(TRUE, "TRUE")])
      cv <- kn_l2d_s4_check_vs_s3(U, kn_l2d_sc_read(s3b), avg_ids, judged)
      l2d_write_tsv(cv$table, file.path(out, "l2d_s4_chk_scorer.tsv"))
      lines <- c(lines, if (!cv$ran) "scorer against stage 3: the check did not run (no base has all its carry-over predictions identical): a reservation, not a pass" else
        sprintf("scorer against stage 3: %d judged base value(s), %s", sum(cv$table$judged), if (cv$pass) "all within 1e-10 with the same bases" else "A DIFFERENCE: stop S-4c"))
    } else lines <- c(lines, "scorer against stage 3: not run (needs --s3-dir with l2d_s3_base.tsv.gz and l2d_s3_select.tsv, and l2d_s4_chk_carry.tsv)")
    lines <- c(lines, sprintf("new records: %d fit(s) checked by the units jobs (domain, seed, seed key, as_alfak seed, structure, build and beta_given: a difference stops the job)", sum(fits$status %in% "ok")),
               "R_d: n_nodes_d equal under U0 and U2 on every data set (a difference stops the summary)")
    writeLines(lines, file.path(out, "l2d_s4_checks.txt")); for (l in lines) say("%s", l)
    mr <- rows[rows$main, , drop = FALSE]
    print(rows[rows$rule == "in force", c("reading", "n_planned", "share_failed", "n_base_Cu", "n_base_Ci", "word_Cu", "word_Ci", "row")])
    say("%s", mr$sentence[1L])
    if (!is.null(de)) say("package D: %d error(s) of km_edge_truth / km_fit_measures dropped a form's scores (l2d_s4_d_errors.tsv)", nrow(de))
# L2D-S4 change (end)
    return(invisible(if (any(rows$row == "not_readable")) 1L else 0L))
  }
  stop("usage: kn_l2d_s4_score_Ver2.R units|summary ...", call. = FALSE)   # L2D-S4 change   # L2D-S4 fix1
}

local({
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  if (!is.na(this) && identical(basename(this), "kn_l2d_s4_score_Ver2.R")) {   # L2D-S4 change   # L2D-S4 fix1
    Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
    source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) kn_guard first
    suppressPackageStartupMessages(library(digest))                                   # (2) packages and sources
    if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
    for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_measures.R", "kn_d4_score_lib.R", "kn_d4_table_lib.R", "kn_d4b_score_lib.R", "kn_l1e_lib_Ver3.R", "kn_l2d_lib_Ver3.R"))
      source(file.path(Sys.getenv("KN_STUDY"), "R", f))
    kn_split_guard_start()                                                             # (3) the guard, LAST
    if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)
    quit(status = kn_l2d_score_main(commandArgs(trailingOnly = TRUE)))
  }
})
