# Ver3 (fix round L2D_3.3_fix2; design/D2d_PLUGIN_r3.md, sha256 6b0fd873e6917cf07480df8a9e3ad8e39b9c36919a282ff369ba898a8de68e01, 8.2, "(r3, Tao at S-3)"): row `none` needs Cu `none` and a Ci that is neither `cost` nor
# `help` (Ci none or open); the sentence for Ci open gives Ci's median and interval; the last row `open` holds Cu open with Ci none or open. The order of the rows and every other rule are as in
# R/kn_l2d_pilot_score_Ver2.R (the Ver2 file, unchanged).
# Ver2 (fix round L2D_3.3_fix after audit log/L2D_3.4b.md; the audited file R/kn_l2d_pilot_score.R is unchanged): finding 1 (units stops, after writing its part, on any new record whose structure_ok is not TRUE),
# finding 2 (row `fail` and planned_fits count only the L2d-U1 and L2d-U2 pilot and check fits, never the mode-check fits), finding 5 (a seed, seed key or as_alfak seed unequal to the stored record's is a stop),
# finding 8 (summary: row `not_readable` while a planned fit of the main cell is neither complete nor classified; exit 1), remark 16 (errors of km_edge_truth / km_fit_measures are written and counted).
# kn_l2d_pilot_score_Ver3.R -- the measures, the reading rule and the tables of the pilot of stage 3 of line L2d
# (design/D2d_PLUGIN_r2.md, sha256 6f988ffe8bfd6174328e1e2b18452fab30978295c692141301b667d69a6966b5, sections 7, 8 and 9; PLAN_L2d_AMENDMENT_1_r2 section 3.5, 3.6).
#
#   Rscript R/kn_l2d_pilot_score_Ver3.R units   --s1-dir DIR --run2-root DIR --l2d-root DIR --select-dir DIR --part K --of N [--out DIR]
#   Rscript R/kn_l2d_pilot_score_Ver3.R summary --l2d-root DIR [--select-dir DIR] [--out DIR] [--failed-final FILE]
#     units    One part (every N-th data set of the lists, from K) of the per-unit work: for each data set, arm and form (U0 = the stored default fit, U1 and
#              U2 = the new L2d fits) the units of stage 1 with the fitted steps of that form, the common set, the levels, the errors, M7's rows, package D's
#              measures and one row per planned fit. Reads, through the guard, stage 1's l2d_datasets.tsv, the truth object, the stored default records, the
#              new records and the target record. Writes <out>/parts/*_<K>.tsv.gz.
#     summary  Reads the parts and writes the summary tables of 9.3: bases, cells, words, rows, evt, M6, M7, health, counts, D. Everything in them is a
#              function of l2d_s3_units.tsv, l2d_s3_later.tsv, l2d_s3_fits.tsv and l2d_s3_dscores.tsv (step 3.11 recomputes it from these alone).
# Sources stage 1's library (R/kn_l2d_lib_Ver3.R; not edited): units, steps, levels, views and terms are stage 1's functions with a form's prediction in
# place of the default's. No table written here has a column named `split` (the guard's own column: development or sealed); the split of a cell (none, reference, x_bin, group, rate) is the column `split_by`. Every row comes from development rows through the guard.
# Setup order of rule 1 (PLAN_Ver5 5): kn_guard first, packages and sources, kn_split_guard_start() LAST; kn_run2_assert_guard() before every read.

KSC <- list(
  version = "L2d pilot scorer Ver1 (design/D2d_PLUGIN_r2.md 6f988ffe)",
  forms = c("U0", "U1", "U2"), forms_new = c("U1", "U2"),
  t_u = 0.05, t_i = 0.02, fail_share = 0.05, min_bases_row = 10L, min_one_sided = 200L,
  min_sides = 20L, min_ds = 3L, min_base_cell = 5L, base_lt10 = 10L, n_boot = 10000L,
  evt_min_units = 100L, evt_min_units_base_alt = 10L,
  x_bins = c("lt0.05", "0.05-0.25", "ge0.25"),
  rate_sets = list(`lit1-3` = c("lit1", "lit2", "lit3")), rates = c("lit1", "lit2", "lit3"),
  stratum_sets = c("avg", "avg_core", "evt", "bkg")
)

# ---- 1. The words and the rows (8.1, 8.2) -----------------------------------------------------------------------------------------------------
# One word for a ratio with median, interval (lo, hi) and tolerance t. A ratio with fewer than 5 bases (or no interval) is `open`.
kn_l2d_word <- function(median, lo, hi, n_base, t) {
  if (!is.finite(n_base) || n_base < KSC$min_base_cell || !all(is.finite(c(median, lo, hi)))) return("open")
  if (median > 1 + t && lo > 1) "cost" else if (median < 1 - t && hi < 1) "help" else if (lo >= 1 - t && hi <= 1 + t) "none" else "open"
}
# The row of 8.2 for one form, tested from the top. Returns list(row, sentence). `row` is one of fail, open_counts, cost, help, mixed, none, open.
kn_l2d_row <- function(form, share_error, n_base_Cu, n_base_Ci, n_one_sided, word_Cu, word_Ci, ci_median = NA_real_, ci_lo = NA_real_, ci_hi = NA_real_) {
  area <- function(w) c(if (identical(word_Cu, w)) "sides without data", if (identical(word_Ci, w)) "sides with data")
  join <- function(a) paste(a, collapse = " and ")
  other <- function(w) { o <- c(Cu = word_Cu, Ci = word_Ci); o <- o[o != w]; if (length(o)) paste(unique(o), collapse = ", ") else "(the same)" }
  if (is.finite(share_error) && share_error > KSC$fail_share) {
    return(list(row = "fail", sentence = sprintf("%s fails to fit in %.1f%% of the data sets where U0 fits. That is a cost of the form or of its plug-in. The accuracy rows are not read.", form, 100 * share_error)))
  }
  if (!is.finite(n_base_Cu) || !is.finite(n_base_Ci) || n_base_Cu < KSC$min_bases_row || n_base_Ci < KSC$min_bases_row || !is.finite(n_one_sided) || n_one_sided < KSC$min_one_sided) {
    return(list(row = "open_counts", sentence = "Too little to tell."))
  }
  cost <- c(word_Cu, word_Ci) == "cost"; help <- c(word_Cu, word_Ci) == "help"
  if (any(cost) && !any(help)) return(list(row = "cost", sentence = sprintf("%s costs. On these simulations uncoupling has a material price at %s. The other ratio: %s.", form, join(area("cost")), other("cost"))))
  if (any(help) && !any(cost)) return(list(row = "help", sentence = sprintf("%s helps at %s on these simulations. The other ratio: %s. The simulator holds no general direction, so this is a property of its landscapes.", form, join(area("help")), other("help"))))
  if (any(cost) && any(help)) return(list(row = "mixed", sentence = sprintf("%s costs at %s and helps at %s on these simulations.", form, join(area("cost")), join(area("help")))))
  # r3, Tao at S-3: Cu is none and Ci is neither cost nor help (here: none or open; cost and help were caught above)
  if (identical(word_Cu, "none") && word_Ci %in% c("none", "open")) {
    if (identical(word_Ci, "none")) return(list(row = "none", sentence = sprintf("No material difference. On accuracy U0 stays. %s is within the tolerance at sides without data and at sides with data: it could be taken for another reason at no measured cost.", form)))
    return(list(row = "none", sentence = sprintf("No material difference at sides without data: %s is within the tolerance there. Sides with data are within no tolerance band but show no material cost: the ratio is %.4g [%.4g, %.4g]. On accuracy U0 stays. %s could be taken for another reason at no measured cost at sides without data.",
                                                 form, ci_median, ci_lo, ci_hi, form)))
  }
  list(row = "open", sentence = sprintf("Too little to tell. The pilot does not fix the cost of %s within the tolerance.", form))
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

# The three sets of units of a data set and arm: has a value under each form; common (all three); pair (under the form and under U0).
kn_l2d_unit_sets <- function(u, Fv_by_form) {
  has <- lapply(KSC$forms, function(f) {
    Fv <- Fv_by_form[[f]]
    if (is.null(Fv)) return(rep(FALSE, nrow(u)))
    is.finite(unname(Fv[u$major])) & is.finite(unname(Fv[u$gain_kary])) & is.finite(unname(Fv[u$loss_kary]))
  }); names(has) <- KSC$forms
  common <- Reduce(`&`, has)
  list(has = has, common = common, pair = lapply(stats::setNames(KSC$forms, KSC$forms), function(f) has[[f]] & has$U0))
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
kn_l2d_cell_key <- function(stratum_set, arm, rate_set, unit_set, split, level, form, measure)
  paste("d1|table|l2d_s3|cell", stratum_set, arm, rate_set, unit_set, split, level, form, measure, sep = "|")

# ---- 4. The summaries (9.3): one function of the units table, the fits table and the later and D tables ------------------------------------
# `U`: the rows of kn_l2d_arm_table() of every data set, arm and form, with the strata flags in_avg_core, in_avg_ext, in_evt, in_bkg, in_check.
KSC_STRATA <- list(avg = function(U) U$in_avg_core | U$in_avg_ext, avg_core = function(U) U$in_avg_core, evt = function(U) U$in_evt, bkg = function(U) U$in_bkg)
kn_l2d_arms_of <- function(ss) if (ss == "avg_core") c("oracle", "default") else "oracle"

# The units of a stratum and arm as one row per unit with the errors of the three forms side by side (rows aligned on data set, major, chromosome).
kn_l2d_wide <- function(Us) {
  key <- function(x) paste(x$dataset_id, x$major, x$chrom, sep = "\r")
  u0 <- Us[Us$form == "U0", , drop = FALSE]; k0 <- key(u0)
  W <- u0[, c("dataset_id", "base_id", "group", "rate_id", "major", "chrom", "class_p", "gain_obs", "loss_obs", "marked_side", "x_bin", "theta", "in_common", "evt_unit",
              "off_gain", "off_loss"), drop = FALSE]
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

kn_l2d_s3_summarise <- function(U, fits = NULL, later = NULL, dscores = NULL, progress = NULL) {
  U$base_id <- as.character(U$base_id)
  base_rows <- list(); cell_rows <- list(); word_rows <- list(); evt_rows <- list(); m6_rows <- list()
  add_cell <- function(ss, arm, rs, us, split, level, form, measure, bv, pooled = NA_real_) {
    if (is.null(bv) || !nrow(bv)) return(invisible(NULL))
    key <- kn_l2d_cell_key(ss, arm, rs, us, split, level, form, measure)
    cs <- kn_l2d_cell_stat(bv$base_id, bv$value, key)
    id <- data.frame(stratum_set = ss, arm = arm, rate_set = rs, unit_set = us, split_by = split, level = level, form = form, measure = measure, stringsAsFactors = FALSE)
    base_rows[[length(base_rows) + 1L]] <<- cbind(id, base_id = bv$base_id, value = bv$value, n_sides = bv$n_sides, n_units = bv$n_units, n_datasets = bv$n_datasets, stringsAsFactors = FALSE)
    cell_rows[[length(cell_rows) + 1L]] <<- cbind(id, data.frame(n_base = cs$n_base, n_base_lt10 = cs$n_base_lt10, n_units = sum(bv$n_units), n_datasets = sum(bv$n_datasets), median = cs$median, lo = cs$lo, hi = cs$hi,
                                                                  pooled = pooled, status = cs$status, key = cs$key, seed = cs$seed, stringsAsFactors = FALSE))
  }
  for (ss in KSC$stratum_sets) for (arm in kn_l2d_arms_of(ss)) {
    Us <- U[U$arm == arm & KSC_STRATA[[ss]](U), , drop = FALSE]
    if (!nrow(Us)) next
    W <- kn_l2d_wide(Us)
    S <- kn_l2d_sides(W)
    if (!is.null(S)) { S$base_id <- W$base_id[S$idx]; S$dataset_id <- W$dataset_id[S$idx] }
    os <- W$class_p %in% c("gain_only", "loss_only")
    pool <- function(ef, e0) { ok <- is.finite(ef) & is.finite(e0); if (any(ok)) sqrt(sum(ef[ok]^2) / sum(e0[ok]^2)) else NA_real_ }
    # cells: (rate set, split, level) as masks over the rows of W
    rs_all <- "lit1-3"
    cells <- list(list(split = "none", level = "all", mask = rep(TRUE, nrow(W))))
    if (any(!is.na(W$is_form_ref))) for (l in c("reference", "other_major")) cells[[length(cells) + 1L]] <- list(split = "reference", level = l, mask = (if (l == "reference") W$is_form_ref %in% TRUE else W$is_form_ref %in% FALSE))
    for (l in KSC$x_bins) cells[[length(cells) + 1L]] <- list(split = "x_bin", level = l, mask = W$x_bin %in% l)
    for (l in sort(unique(W$group), method = "radix")) cells[[length(cells) + 1L]] <- list(split = "group", level = l, mask = W$group == l)
    for (l in KSC$rates) cells[[length(cells) + 1L]] <- list(split = "rate", level = l, mask = W$rate_id == l)
    for (cl in cells) {
      m <- cl$mask & W$rate_id %in% KSC$rate_sets[[rs_all]]
      if (!any(m)) next
      for (f in KSC$forms_new) {
        sets <- if (cl$split == "none") c("common", "pair", "common_lev") else "common"
        for (us in sets) {
          # S_u: the uninformed side of one-sided units; S_i: every informed side
          ru <- which(m & os & switch(us, common = W$in_common, pair = W[[paste0("in_pair_", f)]], common_lev = W$in_common))
          if (us == "common_lev") ru <- ru[is.finite(Us$lev_fit_p[Us$form == "U0"][ru])]
          bu <- if (length(ru)) kn_l2d_ratio_bases(W$base_id[ru], W$dataset_id[ru], W[[paste0("err_unf_", f)]][ru], W$err_unf_U0[ru]) else NULL
          bun <- if (length(ru)) kn_l2d_ratio_bases(W$base_id[ru], W$dataset_id[ru], W[[paste0("errn_unf_", f)]][ru], W$errn_unf_U0[ru]) else NULL
          if (!is.null(bu)) { bu$n_units <- bu$n_sides }
          if (!is.null(bun)) { bun$n_units <- bun$n_sides }
          add_cell(ss, arm, rs_all, us, cl$split, cl$level, f, "Cu", bu, pool(W[[paste0("err_unf_", f)]][ru], W$err_unf_U0[ru]))
          add_cell(ss, arm, rs_all, us, cl$split, cl$level, f, "Cu_n", bun, pool(W[[paste0("errn_unf_", f)]][ru], W$errn_unf_U0[ru]))
          for (mm in c("E_F", "E_0")) if (!is.null(bu)) add_cell(ss, arm, rs_all, us, cl$split, cl$level, f, paste0(mm, "_u"), data.frame(base_id = bu$base_id, value = bu[[mm]], n_sides = bu$n_sides, n_units = bu$n_units, n_datasets = bu$n_datasets))
          if (us != "common_lev" && !is.null(S)) {
            ri <- which(m[S$idx] & switch(us, common = W$in_common[S$idx], pair = W[[paste0("in_pair_", f)]][S$idx]))
            bi <- if (length(ri)) kn_l2d_ratio_bases(S$base_id[ri], S$dataset_id[ri], S[[paste0("e_", f)]][ri], S$e_U0[ri]) else NULL
            bin <- if (length(ri)) kn_l2d_ratio_bases(S$base_id[ri], S$dataset_id[ri], S[[paste0("en_", f)]][ri], S$en_U0[ri]) else NULL
            if (!is.null(bi)) bi$n_units <- bi$n_sides; if (!is.null(bin)) bin$n_units <- bin$n_sides
            add_cell(ss, arm, rs_all, us, cl$split, cl$level, f, "Ci", bi, pool(S[[paste0("e_", f)]][ri], S$e_U0[ri]))
            add_cell(ss, arm, rs_all, us, cl$split, cl$level, f, "Ci_n", bin, pool(S[[paste0("en_", f)]][ri], S$en_U0[ri]))
            for (mm in c("E_F", "E_0")) if (!is.null(bi)) add_cell(ss, arm, rs_all, us, cl$split, cl$level, f, paste0(mm, "_i"), data.frame(base_id = bi$base_id, value = bi[[mm]], n_sides = bi$n_sides, n_units = bi$n_units, n_datasets = bi$n_datasets))
          }
        }
      }
    }
    # M4 and M5 per form on the common set (stage 1's views and terms; raw and net forms)
    for (f in KSC$forms) {
      Uf <- Us[Us$form == f & Us$in_common, , drop = FALSE]
      if (!nrow(Uf)) next
      V <- l2d_view(Uf, "primary"); T <- l2d_terms(V)
      bl <- sort(unique(Uf$base_id), method = "radix"); bc <- match(Uf$base_id, bl); dc <- match(Uf$dataset_id, unique(Uf$dataset_id)); nb <- length(bl)
      pos <- match(paste(Uf$dataset_id, Uf$major, Uf$chrom, sep = "\r"), W$.k)
      for (cl in cells) {
        m <- cl$mask & W$rate_id %in% KSC$rate_sets[[rs_all]]
        ix <- which(m[pos]); if (!length(ix)) next
        for (mname in c(l2d_m4_measures(), grep("^(low|high)_A[01]_(raw|n)$", names(T), value = TRUE))) {
          is_m4 <- grepl("^(A0|A1|ratio|msU|cross)_(raw|s|n)$", mname)
          ck <- if (is_m4) paste0("m4_", sub("^.*_", "", mname)) else mname
          t <- T[[ck]]
          ag <- if (is_m4) l2d_agg(ix, t$e, list(e0sq = t$e0sq, e1sq = t$e1sq, d2 = t$d2, cr = t$cr), bc, dc, nb) else l2d_agg(ix, t$e, list(a = t$a, b = t$b), bc, dc, nb)
          bv <- l2d_base_value(ag, mname, T)
          if (is.null(bv)) next
          add_cell(ss, arm, rs_all, "common", cl$split, cl$level, f, mname, data.frame(base_id = bl[bv$base], value = bv$value, n_sides = bv$n_units, n_units = bv$n_units, n_datasets = bv$n_datasets))
        }
      }
      if (cl_has_m6 <- (ss == "avg" || ss == "avg_core") && any(Uf$group %in% c("chr", "ctx"))) {
        Uf$arm <- arm
        m6 <- l2d_m6_table(Uf)
        if (!is.null(m6)) m6_rows[[length(m6_rows) + 1L]] <- cbind(stratum_set = ss, form = f, m6)
      }
    }
    # Tao's point: the one-sided units whose informed side is an event neighbour (stratum evt, oracle arm)
    if (ss == "evt") for (rule in c("20 units, 3 data sets", "10 units")) for (sc in c("raw", "net")) for (f in KSC$forms_new) {
      e_f <- W[[paste0(if (sc == "raw") "err_unf_" else "errn_unf_", f)]]; e_0 <- W[[paste0(if (sc == "raw") "err_unf_" else "errn_unf_", "U0")]]
      i <- which(W$evt_unit & W$in_common & os & W$rate_id %in% KSC$rate_sets[[rs_all]] & is.finite(e_f) & is.finite(e_0))
      if (!length(i)) next
      low_f <- e_f[i] <= -W$theta[i]; low_0 <- e_0[i] <= -W$theta[i]
      d <- data.frame(base_id = W$base_id[i], ds = W$dataset_id[i], lf = low_f, l0 = low_0, stringsAsFactors = FALSE)
      thr <- if (rule == "10 units") KSC$evt_min_units_base_alt else KSC$min_sides
      by <- split(d, d$base_id)
      bv <- do.call(rbind, lapply(names(by), function(b) { x <- by[[b]]; if (nrow(x) < thr || length(unique(x$ds)) < KSC$min_ds) return(NULL)
        data.frame(base_id = b, value = mean(x$lf) - mean(x$l0), share_f = mean(x$lf), share_0 = mean(x$l0), n_units = nrow(x), n_datasets = length(unique(x$ds)), stringsAsFactors = FALSE) }))
      key <- kn_l2d_cell_key("evt", arm, rs_all, "evt_units", "none", rule, f, paste0("low_evt_diff_", sc))
      cs <- if (is.null(bv)) kn_l2d_cell_stat(character(0), numeric(0), key) else kn_l2d_cell_stat(bv$base_id, bv$value, key)
      n_in <- if (is.null(bv)) 0L else sum(bv$n_units)
      evt_rows[[length(evt_rows) + 1L]] <- data.frame(form = f, rule = rule, scale = sc, n_units = n_in, n_units_all = length(i), n_base = cs$n_base, n_base_lt10 = cs$n_base_lt10,
        median_diff = cs$median, lo = cs$lo, hi = cs$hi, word = kn_l2d_evt_word(cs$median, cs$lo, cs$hi, cs$n_base, n_in), share_form = mean(low_f), share_U0 = mean(low_0),
        low_U0_only = sum(low_0 & !low_f), low_form_only = sum(low_f & !low_0), low_both = sum(low_f & low_0), low_neither = sum(!low_f & !low_0), key = key, stringsAsFactors = FALSE)
      if (!is.null(bv)) base_rows[[length(base_rows) + 1L]] <- data.frame(stratum_set = "evt", arm = arm, rate_set = rs_all, unit_set = "evt_units", split_by = "none", level = rule, form = f, measure = paste0("low_evt_diff_", sc),
                                                                         base_id = bv$base_id, value = bv$value, n_sides = bv$n_units, n_units = bv$n_units, n_datasets = bv$n_datasets, stringsAsFactors = FALSE)
    }
    if (!is.null(progress)) progress(paste(ss, arm))
  }
  base <- kn_l2d_bind(base_rows); cell <- kn_l2d_bind(cell_rows)
  list(base = base, cell = cell, evt = kn_l2d_bind(evt_rows), m6 = kn_l2d_bind(m6_rows))
}

# The words of 8.1 for every Cu and Ci cell with tolerance 0.05 / 0.02, and the rows of 8.2 for the main cell (stratum avg, oracle arm, lit1-3, common set).
kn_l2d_words_table <- function(cell) {
  c1 <- cell[cell$measure %in% c("Cu", "Ci", "Cu_n", "Ci_n"), , drop = FALSE]
  if (!nrow(c1)) return(NULL)
  t_of <- ifelse(grepl("^Cu", c1$measure), KSC$t_u, KSC$t_i)
  c1$word <- vapply(seq_len(nrow(c1)), function(i) kn_l2d_word(c1$median[i], c1$lo[i], c1$hi[i], c1$n_base[i], t_of[i]), "")
  c1$t <- t_of
  c1[, c("stratum_set", "arm", "rate_set", "unit_set", "split_by", "level", "form", "measure", "median", "lo", "hi", "t", "n_base", "word")]
}
kn_l2d_rows_table <- function(cell, fits) {
  out <- list()
  main <- cell[cell$stratum_set == "avg" & cell$arm == "oracle" & cell$unit_set == "common" & cell$split_by == "none", , drop = FALSE]
  for (f in KSC$forms_new) {
    g <- function(me) { r <- main[main$form == f & main$measure == me, , drop = FALSE]; if (nrow(r)) r[1L, ] else NULL }
    cu <- g("Cu"); ci <- g("Ci")
    wc <- function(r, t) if (is.null(r)) "open" else kn_l2d_word(r$median, r$lo, r$hi, r$n_base, t)
    fx <- fits[fits$form == f & fits$arm == "oracle" & fits$variant == paste0("L2d-", f) & fits$purpose %in% c("L2d-s3-pilot", "L2d-s3-check") & (fits$in_avg_core | fits$in_avg_ext), , drop = FALSE]
    n_plan <- nrow(fx)
    n_err <- sum(fx$file_state == "error"); n_fin <- sum(fx$file_state == "failed_final")
    share <- if (n_plan) (n_err + n_fin) / n_plan else NA_real_
    n_os <- if (is.null(cu)) 0L else cu$n_units
    n_nc <- sum(fx$file_state %in% c("started", "absent"))
    ci_m <- if (is.null(ci)) NA_real_ else ci$median; ci_l <- if (is.null(ci)) NA_real_ else ci$lo; ci_h <- if (is.null(ci)) NA_real_ else ci$hi
    rw <- if (n_nc > 0L) list(row = "not_readable", sentence = sprintf("%d planned fit(s) of %s in the main cell are neither complete nor classified as final failures (give --failed-final with their ids, or wait): the rows are not read.", n_nc, f)) else
      kn_l2d_row(f, share, if (is.null(cu)) NA_integer_ else cu$n_base, if (is.null(ci)) NA_integer_ else ci$n_base, n_os, wc(cu, KSC$t_u), wc(ci, KSC$t_i), ci_m, ci_l, ci_h)
    out[[length(out) + 1L]] <- data.frame(form = f, n_planned = n_plan, n_error_recorded = n_err, n_failed_final = n_fin, n_not_complete = sum(fx$file_state %in% c("started", "absent")), share_error = share,
                                          n_base_Cu = if (is.null(cu)) NA_integer_ else cu$n_base, n_base_Ci = if (is.null(ci)) NA_integer_ else ci$n_base, n_one_sided = n_os,
                                          word_Cu = wc(cu, KSC$t_u), word_Ci = wc(ci, KSC$t_i), row = rw$row, sentence = rw$sentence, stringsAsFactors = FALSE)
  }
  do.call(rbind, out)
}

# ---- 5. Health, counts, M7 and package D (7.5, 7.4, 7.7) -----------------------------------------------------------------------------------------
# `fits`: one row per planned fit (9.1). Health by form, stratum set and arm. T6: the numerator of the share of fits ended in error counts a recorded status `error`
# and a final failure with no completed record (file_state failed_final); the two are also given apart. Fits not yet complete (started, absent) are counted apart.
kn_l2d_health <- function(fits) {
  rows <- list()
  flag <- list(avg = fits$in_avg_core | fits$in_avg_ext, avg_core = fits$in_avg_core, evt = fits$in_evt, bkg = fits$in_bkg)
  q <- function(x) { x <- x[is.finite(x)]; if (length(x)) stats::quantile(x, c(0.25, 0.5, 0.75), names = FALSE) else rep(NA_real_, 3L) }
  for (ss in names(flag)) for (arm in kn_l2d_arms_of(ss)) for (f in KSC$forms_new) {
    x <- fits[flag[[ss]] & fits$arm == arm & fits$form == f & fits$purpose %in% c("L2d-s3-pilot", "L2d-s3-check"), , drop = FALSE]
    if (!nrow(x)) next
    ok <- x[x$file_state == "ok", , drop = FALSE]
    qt <- q(log(ok$scale_trend)); qr <- q(log(ok$scale_residual)); qc <- q(log(ok$scale_curvature)); qg <- q(ok$outer_gradient_max)
    rows[[length(rows) + 1L]] <- data.frame(stratum_set = ss, arm = arm, form = f, n_planned = nrow(x), n_ok = sum(x$file_state == "ok"), n_error_recorded = sum(x$file_state == "error"),
      n_failed_final = sum(x$file_state == "failed_final"), n_not_complete = sum(x$file_state %in% c("started", "absent")),
      share_error = (sum(x$file_state == "error") + sum(x$file_state == "failed_final")) / nrow(x),
      n_conv0 = sum(ok$convergence %in% 0L), n_conv_other = sum(!(ok$convergence %in% 0L)), n_restart = sum(ok$restart %in% TRUE),
      n_post_error = sum(!is.na(ok$post_error) & nzchar(ok$post_error)), n_structure_failed = sum(ok$structure_ok %in% FALSE),
      outer_gradient_max_q25 = qg[1L], outer_gradient_max_median = qg[2L], outer_gradient_max_q75 = qg[3L],
      log_scale_trend_q25 = qt[1L], log_scale_trend_median = qt[2L], log_scale_trend_q75 = qt[3L],
      log_scale_curvature_median = qc[2L], log_scale_residual_q25 = qr[1L], log_scale_residual_median = qr[2L], log_scale_residual_q75 = qr[3L],
      median_t_fit_ratio = stats::median((ok$t_fit / ok$stored_seconds)[is.finite(ok$t_fit / ok$stored_seconds)]),
      median_peak_memory_ratio = stats::median((ok$peak_memory / ok$stored_peak_memory)[is.finite(ok$peak_memory / ok$stored_peak_memory)]), stringsAsFactors = FALSE)
  }
  kn_l2d_bind(rows)
}
# Counts: planned fits by form and stratum; units by class and set; units dropped by form (no value under the form).
kn_l2d_counts <- function(fits, U) {
  rows <- list(); add <- function(...) rows[[length(rows) + 1L]] <<- data.frame(..., stringsAsFactors = FALSE)
  if (!is.null(fits)) for (f in KSC$forms_new) for (arm in c("oracle", "default")) {
    x <- fits[fits$form == f & fits$arm == arm & fits$variant == paste0("L2d-", f) & fits$purpose %in% c("L2d-s3-pilot", "L2d-s3-check"), , drop = FALSE]
    for (ss in names(KSC_STRATA)) { xs <- x[KSC_STRATA[[ss]](x), , drop = FALSE]; if (nrow(xs)) add(item = "planned_fits", stratum_set = ss, arm = arm, form = f, level = "all", value = nrow(xs)) }
  }
  if (!is.null(U)) for (ss in names(KSC_STRATA)) for (arm in kn_l2d_arms_of(ss)) for (f in KSC$forms) {
    x <- U[U$arm == arm & U$form == f & KSC_STRATA[[ss]](U), , drop = FALSE]
    if (!nrow(x)) next
    add(item = "units", stratum_set = ss, arm = arm, form = f, level = "all", value = nrow(x))
    add(item = "units_with_value", stratum_set = ss, arm = arm, form = f, level = "all", value = sum(x$has_value %in% TRUE))
    add(item = "units_dropped_no_value", stratum_set = ss, arm = arm, form = f, level = "all", value = sum(!(x$has_value %in% TRUE)))
    add(item = "units_in_common", stratum_set = ss, arm = arm, form = f, level = "all", value = sum(x$in_common %in% TRUE))
    add(item = "units_in_pair", stratum_set = ss, arm = arm, form = f, level = "all", value = sum(x$in_pair %in% TRUE))
    for (k in c("both", "gain_only", "loss_only", "none")) add(item = "units_class", stratum_set = ss, arm = arm, form = f, level = k, value = sum(x$class_p == k & x$in_common %in% TRUE))
  }
  kn_l2d_bind(rows)
}
# M7 by form: the shares wrongly low among karyotypes that appear later (stage 1's candidate rows), by class. `later`: rows of l2d_later() with form, arm, strata flags.
kn_l2d_m7_summary <- function(later) {
  if (is.null(later) || !nrow(later)) return(NULL)
  rows <- list()
  for (ss in names(KSC_STRATA)) for (arm in kn_l2d_arms_of(ss)) for (f in KSC$forms) {
    x <- later[later$arm == arm & later$form == f & KSC_STRATA[[ss]](later), , drop = FALSE]
    if (!nrow(x)) next
    for (k in c("all", "both", "gain_only", "loss_only", "none", "not_unit")) {
      i <- which(k == "all" | x$class == k)
      if (!length(i) && k != "all") next
      sh <- function(col) { v <- x[[col]][i]; v <- v[!is.na(v)]; if (length(v)) mean(v) else NA_real_ }
      rows[[length(rows) + 1L]] <- data.frame(stratum_set = ss, arm = arm, form = f, class = k, n = length(i), share_low_A0 = sh("low_A0"), share_low_A1 = sh("low_A1"),
                                              share_low_A0n = sh("low_A0n"), share_low_A1n = sh("low_A1n"), stringsAsFactors = FALSE)
    }
  }
  kn_l2d_bind(rows)
}
# Package D: pairs of each form against U0 for every score of km_fit_measures, by km_pair(); cells by km_cell(). `ds`: one row per fit with dataset_id, base_id,
# arm, form, status, truth_valid, the strata flags and the score columns.
kn_l2d_d_tables <- function(ds, progress = NULL) {
  score_cols <- setdiff(names(ds), c("dataset_id", "base_id", "arm", "form", "status", "truth_valid", "theta", "in_avg_core", "in_avg_ext", "in_evt", "in_bkg", "in_check", "fit_id"))
  score_cols <- score_cols[vapply(ds[score_cols], is.numeric, NA)]
  pairs <- list(); cells <- list(); bases <- list()
  for (ss in names(KSC_STRATA)) for (arm in kn_l2d_arms_of(ss)) {
    x <- ds[ds$arm == arm & KSC_STRATA[[ss]](ds), , drop = FALSE]
    if (!nrow(x)) next
    st <- data.frame(dataset_id = x$dataset_id, base_id = x$base_id, variant = x$form, status = x$status, truth_valid = x$truth_valid, x[score_cols], stringsAsFactors = FALSE)
    for (f in KSC$forms_new) for (sc in score_cols) {
      d <- km_pair(st, f, "U0", sc, "difference")
      if (!nrow(d)) next
      g <- if (grepl("^(rmse|edge_rmse)_d[0-9]$", sc)) km_pair(st, f, "U0", sc, "rmse_gain") else NULL
      p <- data.frame(stratum_set = ss, dataset_id = d$dataset_id, base_id = d$base_id, arm = arm, form = f, score = sc, value = d$value_a, value_U0 = d$value_b, diff = d$paired,
                      gain = if (is.null(g)) NA_real_ else g$paired[match(d$dataset_id, g$dataset_id)], evaluable = d$evaluable, reason = d$reason, stringsAsFactors = FALSE)
      pairs[[length(pairs) + 1L]] <- p
      key <- paste("d1|table|l2d_s3|cell", ss, arm, "lit1-3", "datasets", "none", "all", f, paste0("D:", sc), sep = "|")
      cl <- km_cell(d$base_id[d$evaluable], d$paired[d$evaluable], key)
      lm <- km_landscape_means(d$base_id[d$evaluable], d$paired[d$evaluable])
      cells[[length(cells) + 1L]] <- data.frame(stratum_set = ss, arm = arm, rate_set = "lit1-3", unit_set = "datasets", split_by = "none", level = "all", form = f, measure = paste0("D:", sc),
                                                n_base = cl$n_base, n_base_lt10 = cl$few & cl$n_base >= 5L, n_units = cl$n_datasets, n_datasets = cl$n_datasets, median = cl$median, lo = cl$ci_low, hi = cl$ci_high,
                                                pooled = NA_real_, status = if (cl$n_base >= 5L) "ok" else "insufficient", key = key, seed = km_seed(key), stringsAsFactors = FALSE)
      if (nrow(lm)) bases[[length(bases) + 1L]] <- data.frame(stratum_set = ss, arm = arm, rate_set = "lit1-3", unit_set = "datasets", split_by = "none", level = "all", form = f, measure = paste0("D:", sc),
                                                              base_id = lm$base_id, value = lm$value, n_sides = NA_integer_, n_units = lm$n_datasets, n_datasets = lm$n_datasets, stringsAsFactors = FALSE)
    }
    if (!is.null(progress)) progress(paste(ss, arm))
  }
  list(pairs = kn_l2d_bind(pairs), cell = kn_l2d_bind(cells), base = kn_l2d_bind(bases))
}

# ---- 6. The per-data-set job (units) ------------------------------------------------------------------------------------------------------------------
KSC_UNIT_COLS <- c("dataset_id", "base_id", "group", "background", "rate_id", "generator", "arm", "form", "fit_id", "dt", "theta", "beta_given", "birth_rate",
  "major", "chrom", "n_major", "major_check", "is_founder", "major_mult", "x", "x_bin", "gain_kary", "loss_kary", "gain_c0", "gain_c1", "loss_c0", "loss_c1", "gain_obs", "loss_obs",
  "gain_info", "loss_info", "gain_is_major", "loss_is_major", "all_base", "gain_mult", "loss_mult", "marked_side", "class_p", "class_s", "evt_unit", "form_reference", "is_form_ref",
  "has_value", "in_common", "in_pair", "t_gain", "t_loss", "off_gain", "off_loss", "p_gain", "p_loss", "g_gain", "g_loss",
  "n_lev_p", "lev_fit_p", "levn_fit_p", "levg_fit_p", "lev_true_p", "n_lev_s", "lev_fit_s", "levn_fit_s", "levg_fit_s", "lev_true_s", "lev_half", "levA_fit", "levB_fit", "levA_true", "levB_true",
  "n_lev", "lev_fit", "levn_fit", "lev_true", "n_lev_pair", "lev_fit_pair", "levn_fit_pair", "lev_true_pair",
  "err_gain", "err_loss", "err_unf", "errn_unf", "err_A0", "err_A0n", "err_A1", "err_A1s", "err_A1n", "low_A0", "high_A0", "low_A1", "high_A1", "low_A0n", "high_A0n", "low_A1n", "high_A1n",
  "inf_side", "m6_case")

# The fields of one planned fit (9.1) from its record (NULL when the file is absent). `stored`: the stored default record of the same data set and arm.
kn_l2d_fit_row <- function(id, rec, state, stored, size, ds_flags, variant, purpose, form, arm, k) {
  l2d <- if (is.null(rec)) NULL else rec$extra$l2d
  g <- function(x, d = NA) if (is.null(x) || !length(x)) d else x[[1L]]
  data.frame(fit_id = id, dataset_id = ds_flags$dataset_id, base_id = ds_flags$base_id, group = ds_flags$group, background = ds_flags$background, rate_id = ds_flags$rate_id, arm = arm, form = form,
    variant = variant, purpose = purpose, start_k = k, in_avg_core = ds_flags$in_avg_core, in_avg_ext = ds_flags$in_avg_ext, in_evt = ds_flags$in_evt, in_bkg = ds_flags$in_bkg, in_check = ds_flags$in_check,
    stored_fit_id = g(l2d$stored_fit_id, NA_character_), file_state = state, status = g(rec$status, NA_character_), message = g(rec$message, NA_character_), convergence = g(rec$convergence, NA_integer_),
    objective = g(l2d$objective, NA_real_), objective_nlminb = g(l2d$objective_nlminb, NA_real_), outer_gradient_max = g(l2d$outer_gradient_max, NA_real_), restart = g(l2d$restart, NA),
    history = g(l2d$history, NA_real_), scale_trend = g(l2d$scale_trend, NA_real_), scale_curvature = g(l2d$scale_curvature, NA_real_), scale_residual = g(l2d$scale_residual, NA_real_),
    reference = g(l2d$reference, NA_character_), dominant = g(l2d$dominant, NA_character_), n_domain = g(rec$extra$n_domain, NA_integer_),
    domain_equal_stored = if (is.null(rec) || is.null(stored)) NA else identical(as.character(unlist(rec$domain)), as.character(unlist(stored$domain))),
    seconds = g(rec$seconds, NA_real_), seconds_fit = g(l2d$seconds_fit, NA_real_), seconds_post = g(l2d$seconds_post, NA_real_), seconds_checks = g(l2d$seconds_checks, NA_real_),
    t_fit = if (is.null(rec)) NA_real_ else g(rec$seconds) - g(l2d$seconds_post, 0) - g(l2d$seconds_checks, 0),
    stored_seconds = g(stored$seconds, NA_real_), peak_memory = g(rec$peak_memory, NA_real_), stored_peak_memory = g(stored$peak_memory, NA_real_),
    memory_tier = g(rec$memory_tier, NA_character_), node = g(rec$node, NA_character_), seed = g(rec$seed, NA_integer_), seed_key = g(rec$seed_key, NA_character_),
    seed_equal_stored = if (is.null(rec) || is.null(stored)) NA else identical(rec$seed, stored$seed) && identical(rec$seed_key, stored$seed_key) && identical(rec$extra$as_alfak_seed, stored$extra$as_alfak_seed),
    structure_ok = g(l2d$structure_ok, NA), stored_convergence = g(stored$convergence, NA_integer_), joint_objective = g(l2d$joint_objective, NA_real_),
    inner_gradient_max = g(l2d$inner_gradient_max, NA_real_), post_error = g(l2d$post_error, NA_character_), record_bytes = size,
    library_hash = g(rec$library_hash, NA_character_), patch_sha256 = g(rec$extra$patch_sha256, NA_character_), build_sha256 = g(rec$extra$build_sha256, NA_character_), stringsAsFactors = FALSE)
}

# One data set. `x`: l2d_load_dataset() result (truth, stored fits by arm, target). `new`: list by arm of list by form (U1, U2) of records or NULL. `flags`: the strata flags.
# Returns list(units, later, d, fits_pairs) -- the rows of the data set; stops (l2d_defect) when a record contradicts the stored one.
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
    rec <- list(U0 = x$fits[[a]], U1 = new[[a]]$U1, U2 = new[[a]]$U2)
    ok <- vapply(rec, function(r) !is.null(r) && l2d_rec_status(r) == "ok" && l2d_has_prediction(r), NA)
    for (f in KSC$forms_new) if (ok[[f]]) {
      chk(identical(as.character(unlist(rec[[f]]$domain)), dom), sprintf("the %s record of the %s arm holds a domain that differs from the stored record's", f, a))
      chk(isTRUE(all.equal(as.numeric(rec[[f]]$beta_given), as.numeric(rec$U0$beta_given), tolerance = 0)), sprintf("the %s record's beta_given differs from the stored record's", f))
    }
    Fv <- lapply(stats::setNames(KSC$forms, KSC$forms), function(f) if (ok[[f]]) l2d_pred_vec(rec[[f]]) else NULL)
    beta <- lapply(stats::setNames(KSC$forms, KSC$forms), function(f) if (ok[[f]]) as.numeric(rec[[f]]$beta_given) else NULL)
    fit_ids <- lapply(stats::setNames(KSC$forms, KSC$forms), function(f) if (is.null(rec[[f]])) NA_character_ else as.character(rec[[f]]$fit_id))
    refs <- list(U0 = NULL, U1 = NULL, U2 = if (ok[["U2"]]) rec$U2$extra$l2d$reference else NULL)
    # the centre of each new fit against the centre stage 1's x uses (7.6): a difference above 1e-9 is flagged per data set
    for (f in KSC$forms_new) if (!is.null(rec[[f]])) {
      cr <- as.numeric(rec[[f]]$extra$l2d$centre)
      centre[[length(centre) + 1L]] <- data.frame(fit_id = fit_ids[[f]], centre_diff = if (length(cr) == length(sk$centre)) max(abs(cr - sk$centre)) else NA_real_, stringsAsFactors = FALSE)
    }
    tb <- kn_l2d_arm_table(sk, row, a, Fv, beta, fit_ids, refs, dom, lab, th)
    if (is.null(tb)) next
    for (k in c("in_avg_core", "in_avg_ext", "in_evt", "in_bkg", "in_check")) tb[[k]] <- flags[[k]]
    units[[length(units) + 1L]] <- tb
    for (f in KSC$forms) if (ok[[f]]) {
      Uf <- tb[tb$form == f & tb$in_common, , drop = FALSE]
      lt <- l2d_later(sk, Uf, Fv[[f]], beta[[f]], 1, x$target, nodes, dom, th)
      if (!is.null(lt$rows)) later[[length(later) + 1L]] <- cbind(data.frame(dataset_id = row$dataset_id, base_id = as.character(row$base_id), group = row$group, rate_id = row$rate_id, arm = a, form = f,
                                                                             in_avg_core = flags$in_avg_core, in_avg_ext = flags$in_avg_ext, in_evt = flags$in_evt, in_bkg = flags$in_bkg, stringsAsFactors = FALSE), lt$rows)
      if (!is.null(edges)) {
        m <- tryCatch(km_fit_measures(truth, rec[[f]]$prediction, edges), error = function(e) { derr[[length(derr) + 1L]] <<- data.frame(dataset_id = row$dataset_id, arm = a, form = f, where = "km_fit_measures", message = conditionMessage(e), stringsAsFactors = FALSE); NULL })
        if (!is.null(m)) dsc[[length(dsc) + 1L]] <- cbind(data.frame(dataset_id = row$dataset_id, base_id = as.character(row$base_id), arm = a, form = f, fit_id = fit_ids[[f]], status = rec[[f]]$status, truth_valid = TRUE,
                                                                     in_avg_core = flags$in_avg_core, in_avg_ext = flags$in_avg_ext, in_evt = flags$in_evt, in_bkg = flags$in_bkg, in_check = flags$in_check, stringsAsFactors = FALSE),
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
  list(mode = a[1L], s1 = opt("--s1-dir"), run2 = opt("--run2-root"), l2d = opt("--l2d-root"), sel = opt("--select-dir"), out = opt("--out"), part = as.integer(opt("--part", 1L)), of = as.integer(opt("--of", 1L)),
       failed_final = opt("--failed-final"))
}
kn_l2d_sc_read <- function(f) { kn_run2_assert_guard(); con <- if (grepl("\\.gz$", f)) gzfile(f, "rt") else file(f, "rt"); on.exit(close(con)); utils::read.delim(con, stringsAsFactors = FALSE, quote = "", comment.char = "", na.strings = "NA") }

kn_l2d_score_main <- function(argv) {
  A <- kn_l2d_score_args(argv)
  say <- function(...) cat(sprintf(...), "\n", sep = "")
  if (is.null(A$l2d)) stop("--l2d-root is required", call. = FALSE)
  A$sel <- if (is.null(A$sel)) file.path(A$l2d, "tables") else A$sel
  A$out <- if (is.null(A$out)) file.path(A$l2d, "tables") else A$out
  kn_run2_assert_guard()
  if (A$mode == "units") {
    if (is.null(A$s1) || is.null(A$run2)) stop("--s1-dir and --run2-root are required for units", call. = FALSE)
    sel <- kn_l2d_sc_read(file.path(A$sel, "l2d_s3_select.tsv"))
    ids <- sort(unique(sel$dataset_id), method = "radix"); mine <- ids[seq(A$part, length(ids), by = A$of)]
    s1 <- do.call(rbind, lapply(KL2D$groups, function(g) { f <- file.path(A$s1, g, "l2d_datasets.tsv"); if (file.exists(f)) l2d_read_dev_tsv(f) else NULL }))
    say("score units part %d of %d: %d of %d data sets", A$part, A$of, length(mine), length(ids))
    U <- list(); L <- list(); D <- list(); F <- list(); SC <- list(); DE <- list(); bad_structure <- character(0); bad_seed <- character(0)
    s1_units <- do.call(rbind, lapply(KL2D$groups, function(g) {
      f <- file.path(A$s1, g, "l2d_units.tsv.gz"); if (!file.exists(f)) return(NULL)
      hd <- l2d_header(f); keep <- c("dataset_id", "split", "arm", "major", "chrom", "err_A0", "err_A1")
      cc <- rep("NULL", length(hd)); names(cc) <- hd; cc[intersect(keep, hd)] <- NA_character_; cc[intersect(keep, intersect(hd, KL2D$text_cols))] <- "character"
      u <- l2d_read_dev_tsv(f, cc); u[u$dataset_id %in% mine, , drop = FALSE]
    }))
    for (id in mine) {
      kn_run2_assert_guard()
      row <- s1[s1$dataset_id == id, , drop = FALSE]
      if (nrow(row) != 1L || !(row$kept %in% c(TRUE, "TRUE"))) l2d_defect(sprintf("%s is not a kept data set of stage 1", id))
      s <- sel[sel$dataset_id == id, , drop = FALSE]
      flags <- list(dataset_id = id, base_id = as.character(row$base_id), group = row$group, background = row$background, rate_id = row$rate_id, in_avg_core = "avg_core" %in% s$stratum, in_avg_ext = "avg_ext" %in% s$stratum,
                    in_evt = "evt" %in% s$stratum, in_bkg = "bkg" %in% s$stratum, in_check = "check" %in% s$stratum)
      arms <- unique(unlist(strsplit(s$arms, ",", fixed = TRUE)))
      pr <- data.frame(dataset_id = id, view = c("oracle", "default"), variant = "default", row_id = kn_run2_fit_id(id, "karst", c("oracle", "default"), "default"), method = "karst", rate_id = row$rate_id, stringsAsFactors = FALSE)
      x <- l2d_load_dataset(row, pr, A$run2, TRUE)
      rd_new <- function(a, v) { fid <- kn_run2_fit_id(id, "karst", a, v); f <- kn_run2_out_file(A$l2d, list(kind = "fit", method = "karst", rate_id = row$rate_id, row_id = fid))
        list(id = fid, file = f, state = kn_run2_row_state(f), rec = if (l2d_exists2(f)) readRDS(f) else NULL, size = if (file.exists(f)) file.info(f)$size else NA_real_) }
      new <- list(); frows <- list()
      for (a in arms) {
        new[[a]] <- list()
        for (f in KSC$forms_new) {
          r <- rd_new(a, paste0("L2d-", f)); new[[a]][[f]] <- r$rec
          frows[[length(frows) + 1L]] <- kn_l2d_fit_row(r$id, r$rec, r$state, x$fits[[a]], r$size, flags, paste0("L2d-", f), if (flags$in_check) "L2d-s3-check" else "L2d-s3-pilot", f, a, NA_integer_)
        }
      }
      if (flags$in_check) {
        for (a in c("oracle", "default")) { r <- rd_new(a, "L2d-U0"); frows[[length(frows) + 1L]] <- kn_l2d_fit_row(r$id, r$rec, r$state, x$fits[[a]], r$size, flags, "L2d-U0", "L2d-s3-check", "U0", a, NA_integer_) }
        for (f in KSC$forms) for (k in 1:4) { r <- rd_new("oracle", sprintf("L2d-%s-m%d", f, k)); frows[[length(frows) + 1L]] <- kn_l2d_fit_row(r$id, r$rec, r$state, x$fits$oracle, r$size, flags, sprintf("L2d-%s-m%d", f, k), "L2d-s3-modes", f, "oracle", k) }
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
      if (!is.null(res$units)) U[[length(U) + 1L]] <- res$units[, c(intersect(KSC_UNIT_COLS, names(res$units)), "in_avg_core", "in_avg_ext", "in_evt", "in_bkg", "in_check")]
      if (!is.null(res$later)) L[[length(L) + 1L]] <- res$later
      if (!is.null(res$d)) D[[length(D) + 1L]] <- res$d
      F[[length(F) + 1L]] <- kn_l2d_bind(frows)
      fb <- F[[length(F)]]
      bad_structure <- c(bad_structure, fb$fit_id[fb$status %in% "ok" & !(fb$structure_ok %in% TRUE)])          # the structure check stops on every new fit (note 4.3, T3)
      bad_seed <- c(bad_seed, fb$fit_id[fb$seed_equal_stored %in% FALSE])                                       # note 3.4: a seed, key or as_alfak seed unequal to the stored one is a stop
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
    return(invisible(0L))
  }
  if (A$mode == "summary") {
    fs <- function(pat) sort(list.files(file.path(A$out, "parts"), pattern = pat, full.names = TRUE))
    rd_all <- function(pat) { l <- lapply(fs(pat), kn_l2d_sc_read); l <- Filter(function(z) nrow(z) > 0L, l); if (length(l)) do.call(rbind, l) else NULL }
    U <- rd_all("^units_"); later <- rd_all("^later_"); dsc <- rd_all("^dscores_"); fits <- rd_all("^fits_")
    if (is.null(U) || is.null(fits)) stop("no parts found under ", file.path(A$out, "parts"), call. = FALSE)
    for (cn in c("in_avg_core", "in_avg_ext", "in_evt", "in_bkg", "in_check")) { U[[cn]] <- U[[cn]] %in% c(TRUE, "TRUE"); fits[[cn]] <- fits[[cn]] %in% c(TRUE, "TRUE"); if (!is.null(later) && cn %in% names(later)) later[[cn]] <- later[[cn]] %in% c(TRUE, "TRUE") }
    if (!is.null(dsc)) for (cn in c("in_avg_core", "in_avg_ext", "in_evt", "in_bkg", "in_check")) dsc[[cn]] <- dsc[[cn]] %in% c(TRUE, "TRUE")
    for (cn in c("has_value", "in_common", "in_pair", "gain_obs", "loss_obs", "gain_info", "loss_info", "gain_is_major", "loss_is_major", "is_founder", "evt_unit")) U[[cn]] <- U[[cn]] %in% c(TRUE, "TRUE")
    U$is_form_ref <- ifelse(is.na(U$is_form_ref), NA, U$is_form_ref %in% c(TRUE, "TRUE"))
    if (!is.null(A$failed_final)) { ff <- kn_l2d_sc_read(A$failed_final); fits$file_state[fits$fit_id %in% ff$fit_id & !(fits$file_state %in% c("ok", "error"))] <- "failed_final" }
    say("summary: %d unit rows, %d fits, %d later rows", nrow(U), nrow(fits), if (is.null(later)) 0L else nrow(later))
    S <- kn_l2d_s3_summarise(U, fits, later, dsc, progress = function(p) say("  %s done", p))
    Dt <- if (!is.null(dsc)) kn_l2d_d_tables(dsc) else NULL
    cell <- kn_l2d_bind(list(S$cell, if (!is.null(Dt)) Dt$cell)); base <- kn_l2d_bind(list(S$base, if (!is.null(Dt)) Dt$base))
    words <- kn_l2d_words_table(cell); rows <- kn_l2d_rows_table(cell, fits)
    out <- A$out
    l2d_write_tsv(U, file.path(out, "l2d_s3_units.tsv.gz")); l2d_write_tsv(fits, file.path(out, "l2d_s3_fits.tsv")); if (!is.null(later)) l2d_write_tsv(later, file.path(out, "l2d_s3_later.tsv.gz"))
    if (!is.null(dsc)) l2d_write_tsv(dsc, file.path(out, "l2d_s3_dscores.tsv.gz"))
    l2d_write_tsv(base, file.path(out, "l2d_s3_base.tsv.gz")); l2d_write_tsv(cell, file.path(out, "l2d_s3_cell.tsv")); if (!is.null(words)) l2d_write_tsv(words, file.path(out, "l2d_s3_words.tsv"))
    l2d_write_tsv(rows, file.path(out, "l2d_s3_rows.tsv")); de <- rd_all("^d_errors_"); if (!is.null(de)) l2d_write_tsv(de, file.path(out, "l2d_s3_d_errors.tsv")); if (!is.null(S$evt)) l2d_write_tsv(S$evt, file.path(out, "l2d_s3_evt.tsv")); if (!is.null(S$m6)) l2d_write_tsv(S$m6, file.path(out, "l2d_s3_m6.tsv"))
    m7 <- kn_l2d_m7_summary(later); if (!is.null(m7)) l2d_write_tsv(m7, file.path(out, "l2d_s3_m7.tsv"))
    hl <- kn_l2d_health(fits); if (!is.null(hl)) l2d_write_tsv(hl, file.path(out, "l2d_s3_health.tsv"))
    ct <- kn_l2d_counts(fits, U); if (!is.null(ct)) l2d_write_tsv(ct, file.path(out, "l2d_s3_counts.tsv"))
    if (!is.null(Dt) && !is.null(Dt$pairs)) l2d_write_tsv(Dt$pairs, file.path(out, "l2d_s3_d.tsv.gz"))
    print(rows[, c("form", "n_planned", "share_error", "n_base_Cu", "n_base_Ci", "word_Cu", "word_Ci", "row")])
    for (i in seq_len(nrow(rows))) say("%s", rows$sentence[i])
    if (!is.null(de)) say("package D: %d error(s) of km_edge_truth / km_fit_measures dropped a form's scores (l2d_s3_d_errors.tsv)", nrow(de))
    return(invisible(if (any(rows$row == "not_readable")) 1L else 0L))
  }
  stop("usage: kn_l2d_pilot_score_Ver3.R units|summary ...", call. = FALSE)
}

local({
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  if (!is.na(this) && identical(basename(this), "kn_l2d_pilot_score_Ver3.R")) {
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
