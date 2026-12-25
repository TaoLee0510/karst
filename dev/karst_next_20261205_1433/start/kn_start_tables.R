# kn_start_tables.R -- scoring of the back-projection: tables T1 to T7 and the gate rule (package S, step S4).
# Specification: start/DEFINITION_START.md revision 2, section 8 (tables 8.2, rule 8.3, bias arm 8.4) and section 6.2 (level rule).
#
# TRUTH ENTERS HERE AND NOWHERE ELSE. These functions take the method's output (the table of ks_backproject(), one row
# per karyotype of U, cap level, division scenario and rate range; the library never sees a truth) and, separately, the
# truth of the data sets. Nothing here calls the method.
#
# Base R only. Source start/kn_start_lib.R first (the constants KS_CAPS, KS_BETA_MAIN, ks_lambda_unknown, KS_G_HI are used).
#
# ---- Inputs -------------------------------------------------------------------------------------------------------
# out    method output, rows of U, with a column `dataset_id` added by the caller (ks_backproject() does not know it).
#        columns used: dataset_id, label, y1, N0, N1, cap, scenario, beta_hi, x_low, L, U, cells0, ratio, flag, class, l_star.
# ds     one row per data set (fair or biased, as the call says): dataset_id, base_seed (the base landscape: the unit),
#        rate_id (lit1..lit4, r1), interval_days, depth, generator, group ("driver" / "driver_free"), family, and
#        scored (FALSE where the truth is invalid; those data sets are left out and counted). Also, where the table needs it:
#        lambda_real, rbar_real, max_rate_ovl, max_rate_pp, max_rate_seg (from kn_drec.R: cell numbers only), div_design, mean_rate_t0,
#        mean_rate_t1 (truth, T7 only).
# truth  one row per karyotype of U of a data set: dataset_id, label, x0 (the true start: the share of the karyotype in the stored
#        population on day T0; 0 if it has no cell there; kst_true_start()), rate_true (r(k), per day; kst_true_rate()).
# ---- What is returned ----------------------------------------------------------------------------------------------
# Every statistic is computed per base landscape (pooled over that landscape's data sets in the stratum), then summarised over
# base landscapes by the median with the 10% and 90% points; the value pooled over all rows of the stratum is shown beside
# (note 8.1). Columns of a summary: the `by` columns, `measure`, n_landscapes (landscapes with a defined value), median, p10, p90,
# pooled, n_rows.

KST_CFG <- c("scenario", "cap", "beta_hi")          # one configuration = one scenario of the divisions, cap level and rate range
KST_CLASSES <- c("0", "1", "2a", "2b", "3")

## ---------------------------------------------------------------------------------------------------------------
## Helpers that read a stored truth (used by the scripts that build the `truth` table; not by the method)
## ---------------------------------------------------------------------------------------------------------------
#' True start of karyotypes: their share in a stored population snapshot (named cell counts) on day T0; 0 if absent.
kst_true_start <- function(snapshot, labels) {
  tot <- sum(snapshot)
  x <- snapshot[match(labels, names(snapshot))] / tot
  x[is.na(x)] <- 0
  as.numeric(x)
}
#' True rate r(k) per day from the fitness f (note 2.2; R/kn_population_task.R rate_of): r = ln(1 + dt f b) / dt for f > 0, else 0;
#' b = 1 - beta for ABM-alfak, 1 for ABM-Karst.
kst_true_rate <- function(fitness, beta, generator, dt = 0.1) {
  b <- if (identical(generator, "abm_alfak")) 1 - beta else 1
  ifelse(fitness > 0, log(1 + dt * fitness * b) / dt, 0)
}

## ---------------------------------------------------------------------------------------------------------------
## The unit rule: per base landscape, then median / p10 / p90 over landscapes, pooled beside
## ---------------------------------------------------------------------------------------------------------------
#' kst_summarise(df, stat, by, unit): `stat` takes a data frame (the rows of one landscape in one stratum, or the whole stratum for
#' the pooled value) and returns a named numeric vector. Landscapes whose value is NA or NaN (empty denominator) are left out of the summary.
kst_summarise <- function(df, stat, by = character(), unit = "base_seed") {
  if (!nrow(df)) return(NULL)
  key <- if (length(by)) do.call(paste, c(lapply(by, function(b) as.character(df[[b]])), sep = "\r")) else rep("all", nrow(df))
  rows <- list()
  for (k in unique(key)) {
    sub <- df[key == k, , drop = FALSE]
    pooled <- stat(sub)
    per <- lapply(split(sub, sub[[unit]]), stat)
    mat <- do.call(rbind, per)
    for (m in names(pooled)) {
      v <- mat[, m]; v <- v[is.finite(v)]
      q <- if (length(v)) stats::quantile(v, c(0.5, 0.1, 0.9), names = FALSE, type = 7) else rep(NA_real_, 3L)
      r <- data.frame(measure = m, n_landscapes = length(v), median = q[1L], p10 = q[2L], p90 = q[3L], pooled = unname(pooled[m]), n_rows = nrow(sub), stringsAsFactors = FALSE)
      rows[[length(rows) + 1L]] <- if (length(by)) cbind(sub[1L, by, drop = FALSE], r) else r
    }
  }
  o <- do.call(rbind, rows); rownames(o) <- NULL
  o
}
.kst_mean <- function(x) if (length(x)) mean(x) else NA_real_
.kst_q3 <- function(x) if (length(x)) stats::quantile(x, c(0.1, 0.5, 0.9), names = FALSE, type = 7) else rep(NA_real_, 3L)

## ---------------------------------------------------------------------------------------------------------------
## Scored table: method output + the data set's strata + the truth
## ---------------------------------------------------------------------------------------------------------------
#' Splits `ds` into the data sets that are scored and the count of those left out because the truth is invalid (note 8.1).
#' `scored` is TRUE (truth valid), FALSE (truth invalid) or NA (no meta file of the data set: no truth file written). The two kinds of left-out are counted apart
#' (n_truth_invalid, n_no_file); n_left_out is their sum.
kst_scored <- function(ds) {
  sc <- if ("scored" %in% names(ds)) ds$scored else rep(TRUE, nrow(ds))
  keep <- !is.na(sc) & sc
  list(ds = ds[keep, , drop = FALSE], n_left_out = sum(!keep), n_kept = sum(keep), n_truth_invalid = sum(!is.na(sc) & !sc), n_no_file = sum(is.na(sc)))
}

## ---------------------------------------------------------------------------------------------------------------
## The r1 control populations are never pooled with the main populations (note 8.1, 8.3, 8.4; audit change C1)
## ---------------------------------------------------------------------------------------------------------------
#' TRUE for the rows of the r1 control populations (rate id `r1`). A table without a `rate_id` column has no r1 rows.
kst_is_r1 <- function(x) if ("rate_id" %in% names(x)) !is.na(x$rate_id) & as.character(x$rate_id) == "r1" else rep(FALSE, nrow(x))
#' The rows of the main populations (every rate id but r1) / of the r1 controls.
kst_main_rows <- function(x) x[!kst_is_r1(x), , drop = FALSE]
kst_r1_rows <- function(x) x[kst_is_r1(x), , drop = FALSE]
#' Adds `population_kind` ("main" / "r1"): a stratum column that shows the r1 controls apart.
kst_add_kind <- function(x) { x$population_kind <- ifelse(kst_is_r1(x), "r1", "main"); x }
#' Joins the data set's columns and the truth onto the method output. Rows of data sets that are not in `ds` are dropped.
#' A karyotype missing from `truth` has the true start 0 and no known rate.
kst_prepare <- function(out, ds, truth = NULL) {
  if (!nrow(out)) return(out)
  meta <- ds[, setdiff(names(ds), intersect(names(ds), setdiff(names(out), "dataset_id"))), drop = FALSE]
  sc <- merge(out, meta, by = "dataset_id", all = FALSE, sort = FALSE)
  if (!is.null(truth)) {
    tk <- paste(truth$dataset_id, truth$label, sep = "\r"); sk <- paste(sc$dataset_id, sc$label, sep = "\r")
    sc$x0 <- truth$x0[match(sk, tk)]; sc$x0[is.na(sc$x0)] <- 0
    if ("rate_true" %in% names(truth)) sc$rate_true <- truth$rate_true[match(sk, tk)]
  }
  sc
}

#' One row per data set and configuration, with the counts of the sets of karyotypes (note 8.1): U (rows of `out`), U+ (L > 0),
#' R (y1 >= 3), the number of flagged karyotypes, whether the data set carries a flag, and whether an U+ karyotype has a ratio >= 0.5.
#' Data sets with no row in `out` count as data sets with no karyotype in U (they are in the denominator of every share).
kst_dataset_summary <- function(out, ds, configs = NULL) {
  if (is.null(configs)) configs <- unique(out[KST_CFG])
  cross <- do.call(rbind, lapply(seq_len(nrow(configs)), function(i) cbind(ds, configs[i, , drop = FALSE], row.names = NULL)))
  rownames(cross) <- NULL
  ck <- function(d) paste(d$dataset_id, d$scenario, d$cap, d$beta_hi, sep = "\r")
  agg <- function(v) { s <- tapply(v, ck(out), sum); s[ck(cross)] }
  fill <- function(z) { z[is.na(z)] <- 0; as.integer(z) }
  if (nrow(out)) {
    cross$n_U <- fill(agg(rep(1L, nrow(out))))
    cross$n_Uplus <- fill(agg(as.integer(out$L > 0)))
    cross$n_R <- fill(agg(as.integer(out$y1 >= 3)))
    cross$n_flag <- fill(agg(as.integer(out$flag)))
    cross$n_ratio_ge_half <- fill(agg(as.integer(out$L > 0 & out$ratio >= 0.5)))
  } else cross[c("n_U", "n_Uplus", "n_R", "n_flag", "n_ratio_ge_half")] <- 0L
  cross$flagged <- cross$n_flag > 0
  cross$ratio_ge_half <- cross$n_ratio_ge_half > 0
  cross
}

## ---------------------------------------------------------------------------------------------------------------
## T1 containment (note 8.2)
## ---------------------------------------------------------------------------------------------------------------
#' Share of U with L <= x0 <= U; share of U+ with L <= x0 (lower side); share of U with x0 <= U (upper side). `sc` needs x0.
kst_t1 <- function(sc, by = character(), unit = "base_seed") {
  stopifnot("x0" %in% names(sc))
  kst_summarise(sc, function(d) {
    up <- d$L > 0
    c(contain_U = .kst_mean(d$L <= d$x0 & d$x0 <= d$U), lower_Uplus = .kst_mean(d$L[up] <= d$x0[up]), upper_U = .kst_mean(d$x0 <= d$U),
      n_U = nrow(d), n_Uplus = sum(up))
  }, c(KST_CFG, by), unit)
}

## ---------------------------------------------------------------------------------------------------------------
## T2 width and information
## ---------------------------------------------------------------------------------------------------------------
#' List of three: `classes` (shares of U and of R in the classes 0, 1, 2a, 2b, 3), `uplus` (the number of U+ karyotypes per data set:
#' mean and 10/50/90% points over data sets, per stratum), `widths` (over U+: 10/50/90% points of N0 L; over class 2a: of log10(U / L)).
#' `dsum` is kst_dataset_summary(); it holds the strata columns of the data sets.
kst_t2 <- function(sc, dsum, by = character(), unit = "base_seed") {
  classes <- kst_summarise(sc, function(d) {
    r <- d[d$y1 >= 3, , drop = FALSE]
    c(stats::setNames(vapply(KST_CLASSES, function(k) .kst_mean(d$class == k), 1), paste0("U_class_", KST_CLASSES)),
      stats::setNames(vapply(KST_CLASSES, function(k) .kst_mean(r$class == k), 1), paste0("R_class_", KST_CLASSES)), n_U = nrow(d), n_R = nrow(r))
  }, c(KST_CFG, by), unit)
  uplus <- kst_summarise(dsum, function(d) c(n_Uplus_mean = .kst_mean(d$n_Uplus), n_Uplus_p10 = .kst_q3(d$n_Uplus)[1L], n_Uplus_p50 = .kst_q3(d$n_Uplus)[2L],
                                              n_Uplus_p90 = .kst_q3(d$n_Uplus)[3L], share_with_Uplus = .kst_mean(d$n_Uplus > 0), n_datasets = nrow(d)), c(KST_CFG, by), unit)
  widths <- kst_summarise(sc, function(d) {
    u <- d[d$L > 0, , drop = FALSE]; a <- d[d$class == "2a", , drop = FALSE]
    c(stats::setNames(.kst_q3(u$cells0), paste0("cells0_Uplus_q", c(10, 50, 90))), stats::setNames(.kst_q3(log10(a$U / a$L)), paste0("log10_U_over_L_2a_q", c(10, 50, 90))),
      n_Uplus = nrow(u), n_2a = nrow(a))
  }, c(KST_CFG, by), unit)
  list(classes = classes, uplus = uplus, widths = widths)
}

## ---------------------------------------------------------------------------------------------------------------
## T3 the default's centre (S-G4; reported, not a pass rule). By interval.
## ---------------------------------------------------------------------------------------------------------------
#' Majors of U: y1 / N1 >= 0.01 and y1 >= 3 (sparse_joint_major, major_frequency 0.01, major_count 3). The default's centre is
#' y1 N0 / N1 expected cells; "excluded" = y1 / N1 > U or y1 / N1 < L (note 8.2). Needs interval_days in `sc` (add it to `by`).
kst_t3 <- function(sc, by = "interval_days", unit = "base_seed") {
  m <- sc[sc$y1 / sc$N1 >= 0.01 & sc$y1 >= 3, , drop = FALSE]
  kst_summarise(m, function(d) {
    s <- d$y1 / d$N1
    c(excluded = .kst_mean(s > d$U | s < d$L), excluded_above = .kst_mean(s > d$U), excluded_below = .kst_mean(s < d$L), n_majors = nrow(d))
  }, c(KST_CFG, by), unit)
}

## ---------------------------------------------------------------------------------------------------------------
## T4 flags on fair data (S-G2)
## ---------------------------------------------------------------------------------------------------------------
#' List: `share` (the share of data sets that carry a flag, per stratum) and `flagged` (the flagged karyotypes: counts by whether the
#' true start is at least l* and whether the true rate exceeds c times the realised rate of the population, rbar_real).
kst_t4 <- function(sc, dsum, by = character(), unit = "base_seed") {
  share <- kst_summarise(dsum, function(d) c(share_flagged = .kst_mean(d$flagged), n_flagged_sets = sum(d$flagged), n_datasets = nrow(d)), c(KST_CFG, by), unit)
  f <- sc[sc$flag, , drop = FALSE]
  flagged <- NULL
  if (nrow(f)) {
    f$start_ge_lstar <- f$x0 >= f$l_star
    f$rate_gt_cap_rbar <- f$rate_true > f$cap * f$rbar_real
    f$rate_gt_cap_rbar <- ifelse(is.na(f$rate_gt_cap_rbar), "unknown", as.character(f$rate_gt_cap_rbar))   # a rate that is not stored is "unknown", not dropped
    f$start_ge_lstar <- ifelse(is.na(f$start_ge_lstar), "unknown", as.character(f$start_ge_lstar))
    flagged <- stats::aggregate(list(n = rep(1L, nrow(f))), f[c(KST_CFG, by, "start_ge_lstar", "rate_gt_cap_rbar")], sum)     # the two flags are "TRUE", "FALSE" or "unknown"
  }
  list(share = share, flagged = flagged)
}

## ---------------------------------------------------------------------------------------------------------------
## T6 the ratio
## ---------------------------------------------------------------------------------------------------------------
#' Over U+: 10/50/90% points of the ratio; the share of data sets with a ratio of at least 0.5; over U: the 2 x 2 counts of
#' (ratio >= 0.5) by (flagged). Returns a list: `ratio`, `share_sets`, `table2x2`.
kst_t6 <- function(sc, dsum, by = character(), unit = "base_seed") {
  ratio <- kst_summarise(sc, function(d) { u <- d[d$L > 0, , drop = FALSE]; c(stats::setNames(.kst_q3(u$ratio), paste0("ratio_q", c(10, 50, 90))), n_Uplus = nrow(u)) }, c(KST_CFG, by), unit)
  share_sets <- kst_summarise(dsum, function(d) c(share_ratio_ge_half = .kst_mean(d$ratio_ge_half), n_datasets = nrow(d)), c(KST_CFG, by), unit)
  r <- sc$ratio >= 0.5
  t2 <- stats::aggregate(list(n = rep(1L, nrow(sc))), c(sc[c(KST_CFG, by)], list(ratio_ge_half = r, flagged = sc$flag)), sum)
  list(ratio = ratio, share_sets = share_sets, table2x2 = t2)
}

## ---------------------------------------------------------------------------------------------------------------
## T7 did the bounds hold (truth only)
## ---------------------------------------------------------------------------------------------------------------
KST_BETA_OF_RATE <- c(r1 = 5e-5, lit1 = 0.00011, lit2 = 0.00049, lit3 = 0.0022, lit4 = 0.01)   # note 7.2, Table N; design rate ids
#' (a) divisions: the share of data sets whose realised Lambda (lambda_real) is at most Lambda_hi of "divisions unknown"
#'     (ks_lambda_unknown(interval_days)); the design's own realised divisions (div_design) beside (ln 2 x div_design).
#' (c) step: the share of data sets whose realised rate between thinnings (column `step_col`, default max_rate_ovl; the others are max_rate_pp and max_rate_seg
#'     of kn_drec.R: the note does not say which passages) never exceeds ln 2 x g_hi.
#' `ds` is the data-set table (fair data sets that are scored); `by` as in the note: family, group, rate_id, generator.
kst_t7_divisions_step <- function(ds, by = character(), unit = "base_seed", g_hi = KS_G_HI, step_col = "max_rate_ovl") {
  lam_hi <- ks_lambda_unknown(ds$interval_days, g_hi)
  d <- cbind(ds, lam_hi = lam_hi)
  kst_summarise(d, function(z) c(share_lambda_ok = .kst_mean(z$lambda_real <= z$lam_hi),
                                 share_lambda_design_ok = if ("div_design" %in% names(z)) .kst_mean(log(2) * z$div_design <= z$lam_hi) else NA_real_,
                                 share_step_ok = .kst_mean(z[[step_col]] <= log(2) * g_hi),
                                 share_step_ok_pp = if ("max_rate_pp" %in% names(z)) .kst_mean(z$max_rate_pp <= log(2) * g_hi) else NA_real_,      # the other two readings beside (ruling on item 1; change C4)
                                 share_step_ok_seg = if ("max_rate_seg" %in% names(z)) .kst_mean(z$max_rate_seg <= log(2) * g_hi) else NA_real_,
                                 n_datasets = nrow(z)), by, unit)
}
#' (b) cap: the share of the karyotypes of R, and of U+, whose true rate exceeds c x rbar_real (the realised rate of the population over
#' the interval, from cell numbers). Beside: against the mean true rate on day T0 and on the day of the second time point.
#' `sc` needs rate_true and the data set's rbar_real, mean_rate_t0, mean_rate_t1.
kst_t7_cap <- function(sc, by = character(), unit = "base_seed") {
  kst_summarise(sc, function(d) {
    u <- d[d$L > 0, , drop = FALSE]; r <- d[d$y1 >= 3, , drop = FALSE]
    c(R_exceeds_realised = .kst_mean(r$rate_true > r$cap * r$rbar_real), Uplus_exceeds_realised = .kst_mean(u$rate_true > u$cap * u$rbar_real),
      R_exceeds_meanrate_t0 = .kst_mean(r$rate_true > r$cap * r$mean_rate_t0), Uplus_exceeds_meanrate_t0 = .kst_mean(u$rate_true > u$cap * u$mean_rate_t0),
      R_exceeds_meanrate_t1 = .kst_mean(r$rate_true > r$cap * r$mean_rate_t1), Uplus_exceeds_meanrate_t1 = .kst_mean(u$rate_true > u$cap * u$mean_rate_t1),
      n_R = nrow(r), n_Uplus = nrow(u))
  }, c(KST_CFG, by), unit)       # per scenario, cap and rate range (note 8.1); audit change C3
}
#' (d) the true rate against beta_hi is known from the rate id: TRUE where the rate id's beta is at most beta_hi.
kst_t7_rate_within <- function(rate_ids, beta_hi = KS_BETA_MAIN) KST_BETA_OF_RATE[as.character(rate_ids)] <= beta_hi
#' (d) as a table, one line per rate id: its beta, and whether it lies inside the main range and inside the stable-line range (audit change C8).
#' `rate_ids`: the rate ids of the data sets (any vector; each distinct id gets one line; n_datasets counts them).
kst_t7_rate_table <- function(rate_ids, beta_main = KS_BETA_MAIN, beta_stable = KS_BETA_STABLE) {
  r <- as.character(rate_ids); u <- unique(r[!is.na(r)]); u <- u[order(match(u, names(KST_BETA_OF_RATE)))]
  data.frame(rate_id = u, beta_rate = unname(KST_BETA_OF_RATE[u]), beta_hi_main = beta_main, within_main = unname(kst_t7_rate_within(u, beta_main)),
             beta_hi_stable = beta_stable, within_stable = unname(kst_t7_rate_within(u, beta_stable)), n_datasets = as.integer(table(factor(r, levels = u))), stringsAsFactors = FALSE)
}

## ---------------------------------------------------------------------------------------------------------------
## Bias arm: only scored rows (audit change C6)
## ---------------------------------------------------------------------------------------------------------------
#' Which built biased data sets are used. A built biased data set is used only if its own truth is valid (meta `scored` TRUE) and its paired fair data set is
#' among the scored fair data sets (`fair_ids`); otherwise it would count as "the fair pair is not flagged". Returns list(ok_ids, counts): `counts` has, per
#' stratum (the `by` columns of `btab`, e.g. bias_kind, bias_level, design_id), n_built, n_used, n_left_out_bias_not_scored (own truth invalid or no meta) and
#' n_left_out_fair_not_scored. `btab`: dataset_id, fair_dataset_id and the `by` columns; `mmeta`: dataset_id, status, scored (the bias meta files).
kst_bias_scored <- function(btab, mmeta, fair_ids, by = c("bias_kind", "bias_level", "design_id")) {
  if (is.null(mmeta) || !nrow(mmeta)) return(list(ok_ids = character(0), counts = NULL))
  m <- mmeta[match(btab$dataset_id, mmeta$dataset_id), , drop = FALSE]
  built <- !is.na(m$status) & m$status == "built"
  own_ok <- !is.na(m$scored) & m$scored
  fair_ok <- btab$fair_dataset_id %in% fair_ids
  ok <- built & own_ok & fair_ok
  z <- btab[built, by, drop = FALSE]
  if (!nrow(z)) return(list(ok_ids = character(0), counts = NULL))
  z$n_built <- 1L; z$n_used <- as.integer(ok[built]); z$n_left_out_bias_not_scored <- as.integer(!own_ok[built]); z$n_left_out_fair_not_scored <- as.integer(own_ok[built] & !fair_ok[built])
  list(ok_ids = btab$dataset_id[ok], counts = stats::aggregate(z[c("n_built", "n_used", "n_left_out_bias_not_scored", "n_left_out_fair_not_scored")], z[by], sum))
}

## ---------------------------------------------------------------------------------------------------------------
## T5 bias arm (note 8.4)
## ---------------------------------------------------------------------------------------------------------------
#' Reading of a flagged karyotype at the capture-weight levels (note 8.4), from the stored truth of the biased data set:
#'   p = p_t0 (true share at the first time point), q = q_t0 (expected share under the biased draw), l* = the flag's own threshold.
#'   false           p < l*  or  q >= p
#'   right_affected  p >= l*, q < p, and the stored label `affected`
#'   right_wide_only p >= l*, q < p, `affected_wide` and not `affected`
#'   under_captured  p >= l*, q < p, neither label
kst_flag_reading <- function(p, q, l_star, affected, affected_wide) {
  false <- p < l_star | q >= p
  ifelse(false, "false", ifelse(affected, "right_affected", ifelse(affected_wide, "right_wide_only", "under_captured")))
}
#' kst_t5(): the reports of note 8.4 for the capture-weight levels.
#'   scb      method output of the BIASED data sets (rows of U) with p_t0, q_t0, affected, affected_wide joined on (dataset_id, label)
#'            (kst_attach_bias_truth) and the data set's strata
#'   bds      the biased data sets: dataset_id, fair_dataset_id, level, design_id, rate_id, generator, base_seed
#'   outf     method output of the paired FAIR data sets (dataset_id = fair_dataset_id); on a fair data set q = p, so every flag is false
#'   aff      all affected karyotypes of the biased data sets: dataset_id, label, affected, affected_wide (bias$labels)
#' Returns list(shares, readings, share_affected). `by` are strata columns of `bds` (e.g. c("level", "design_id", "rate_id", "generator")).
kst_t5 <- function(scb, bds, outf, aff, by = c("level", "design_id"), min_aff = 30L, min_aff_landscapes = 10L) {
  cfgs <- unique(scb[KST_CFG])
  cfgs <- if (nrow(cfgs)) cfgs else unique(outf[KST_CFG])
  scb$reading <- kst_flag_reading(scb$p_t0, scb$q_t0, scb$l_star, scb$affected, scb$affected_wide)
  shares <- list(); readings <- list(); saff <- list()
  for (i in seq_len(nrow(cfgs))) {
    cf <- cfgs[i, , drop = FALSE]
    pick <- function(d) d[d$scenario == cf$scenario & d$cap == cf$cap & d$beta_hi == cf$beta_hi, , drop = FALSE]
    sb <- pick(scb); sf <- pick(outf)
    fb <- sb[sb$flag, , drop = FALSE]
    bds$flagged <- bds$dataset_id %in% fb$dataset_id
    bds$false_flagged <- bds$dataset_id %in% fb$dataset_id[fb$reading == "false"]
    bds$fair_flagged <- bds$fair_dataset_id %in% sf$dataset_id[sf$flag]          # every flag on a fair data set is false (q = p)
    bds$n_flagged_k <- as.integer(table(factor(fb$dataset_id, levels = bds$dataset_id)))
    g <- stats::aggregate(list(n_sets = rep(1L, nrow(bds)), n_flagged = as.integer(bds$flagged), n_false_flagged = as.integer(bds$false_flagged),
                               n_fair_flagged = as.integer(bds$fair_flagged), n_both = as.integer(bds$flagged & bds$fair_flagged),
                               n_biased_only = as.integer(bds$flagged & !bds$fair_flagged), n_fair_only = as.integer(!bds$flagged & bds$fair_flagged)),
                          bds[by], sum)
    g$share_flagged <- g$n_flagged / g$n_sets; g$share_false_flagged <- g$n_false_flagged / g$n_sets
    g$share_fair_flagged <- g$n_fair_flagged / g$n_sets; g$paired_difference <- g$share_flagged - g$share_fair_flagged
    shares[[i]] <- cbind(cf, g, row.names = NULL)
    if (nrow(fb)) {
      fb <- merge(fb, bds[c("dataset_id", setdiff(by, names(fb)))], by = "dataset_id")
      rd <- stats::aggregate(list(n = rep(1L, nrow(fb))), c(fb[by], list(reading = fb$reading)), sum)
      readings[[i]] <- cbind(cf, rd, row.names = NULL)
    }
    a <- merge(aff, bds[c("dataset_id", "base_seed", by)], by = "dataset_id")
    a$hit <- paste(a$dataset_id, a$label, sep = "\r") %in% paste(sb$dataset_id, sb$label, sep = "\r")[sb$flag]
    keyof <- function(d) if (nrow(d)) do.call(paste, c(lapply(by, function(b) as.character(d[[b]])), sep = "\r")) else character(0)
    bkeys <- keyof(bds); akeys <- keyof(a)
    sa <- lapply(unique(bkeys), function(k) {
      z <- a[akeys == k, , drop = FALSE]; aw <- z[z$affected_wide | z$affected, , drop = FALSE]; ok <- sum(z$affected) >= min_aff && length(unique(z$base_seed[z$affected])) >= min_aff_landscapes
      data.frame(bds[bkeys == k, by, drop = FALSE][1L, , drop = FALSE], n_affected = sum(z$affected), n_affected_flagged = sum(z$affected & z$hit), n_affected_wide = nrow(aw),
                 n_affected_wide_flagged = sum(aw$hit), n_landscapes = length(unique(z$base_seed[z$affected])), evaluable = ok,
                 share_affected_flagged = if (ok) sum(z$affected & z$hit) / sum(z$affected) else NA_real_,
                 share_affected_wide_flagged = if (ok) sum(aw$hit) / nrow(aw) else NA_real_, row.names = NULL)
    })
    saff[[i]] <- cbind(cf, do.call(rbind, sa), row.names = NULL)
  }
  list(shares = do.call(rbind, shares), readings = do.call(rbind, readings), share_affected = do.call(rbind, saff))
}
#' Joins p_t0, q_t0, affected, affected_wide (bias$labels of the biased data sets) onto method output by (dataset_id, label).
kst_attach_bias_truth <- function(out, bias_lab) {
  k <- paste(bias_lab$dataset_id, bias_lab$label, sep = "\r"); i <- match(paste(out$dataset_id, out$label, sep = "\r"), k)
  for (cn in c("p_t0", "q_t0")) out[[cn]] <- bias_lab[[cn]][i]
  for (cn in c("affected", "affected_wide")) { out[[cn]] <- bias_lab[[cn]][i]; out[[cn]][is.na(out[[cn]])] <- FALSE }
  out
}

## ---------------------------------------------------------------------------------------------------------------
## The gate rule S-G1 to S-G3 and the level rule (note 8.3, 8.4, 6.2)
## ---------------------------------------------------------------------------------------------------------------
KST_SG2_STRATA <- list(driver_free = c("group", "driver_free"), driver = c("group", "driver"), lit1 = c("rate_id", "lit1"), lit2 = c("rate_id", "lit2"),
                       lit3 = c("rate_id", "lit3"), lit4 = c("rate_id", "lit4"), r1 = c("rate_id", "r1"))
#' The miss flags: for every biased data set of the level `miss` (built) and every configuration of `configs`, whether the missed karyotype
#' k* is flagged. `miss_ds`: dataset_id, base_seed, kstar (label). A k* with no cell at the second time point has no row in `out` and counts as not flagged.
kst_miss_flags <- function(out, miss_ds, configs = unique(out[KST_CFG])) {
  do.call(rbind, lapply(seq_len(nrow(configs)), function(i) {
    cf <- configs[i, , drop = FALSE]
    o <- out[out$scenario == cf$scenario & out$cap == cf$cap & out$beta_hi == cf$beta_hi & out$flag, , drop = FALSE]
    hit <- paste(miss_ds$dataset_id, miss_ds$kstar, sep = "\r") %in% paste(o$dataset_id, o$label, sep = "\r")
    cbind(miss_ds, cf, flagged = hit, row.names = NULL)
  }))
}
#' Rule S-G3 at one configuration: the pooled share (flagged over built) at least 0.5 AND the median over base landscapes of the per-landscape
#' share at least 0.5; evaluable only with at least 30 built data sets from at least 10 base landscapes (not evaluable counts as not passed).
kst_sg3 <- function(miss_flags, min_sets = 30L, min_landscapes = 10L) {
  n <- nrow(miss_flags); nl <- length(unique(miss_flags$base_seed))
  per <- tapply(miss_flags$flagged, miss_flags$base_seed, mean)
  pooled <- if (n) mean(miss_flags$flagged) else NA_real_
  med <- if (length(per)) stats::median(per) else NA_real_
  ev <- n >= min_sets && nl >= min_landscapes
  data.frame(n_built = n, n_landscapes = nl, pooled_share = pooled, median_landscape_share = med, evaluable = ev,
             pass = isTRUE(ev && pooled >= 0.5 && med >= 0.5), stringsAsFactors = FALSE)
}
#' The gate at every cap level, under one scenario and one rate range (the gate is judged on "recorded", main range; note 7.4).
#'   sc      scored method output of the FAIR data sets (with x0)
#'   dsum    kst_dataset_summary() of the fair data sets that are scored (strata columns group, rate_id)
#'   miss    optional: kst_miss_flags() output
#' Returns list(summary, sg2, sg3). `summary` has one row per cap: sg1_value, sg1_pass, sg1b_value, sg1b_evaluable, sg1b_pass, sg2_pass,
#' sg3_pass. Anything not evaluable is FALSE in a *_pass column.
kst_gate <- function(sc, dsum, miss = NULL, scenario = "recorded", beta_hi = KS_BETA_MAIN, caps = KS_CAPS,
                     unit = "base_seed", min_uplus = 30L, min_uplus_landscapes = 10L) {
  rows <- list(); sg2 <- list(); sg3 <- list()
  # The r1 controls are never pooled with the main populations (note 8.1, 8.3, 8.4): S-G1, S-G1b, the driver / driver-free strata of S-G2 and the miss rows of
  # S-G3 use the main populations only; the r1 stratum of S-G2 uses the r1 controls only. A `miss` table with a rate_id column is cut the same way.
  for (cap in caps) {
    s_all <- sc[sc$scenario == scenario & sc$cap == cap & sc$beta_hi == beta_hi, , drop = FALSE]
    d_all <- dsum[dsum$scenario == scenario & dsum$cap == cap & dsum$beta_hi == beta_hi, , drop = FALSE]
    s <- kst_main_rows(s_all); d <- kst_main_rows(d_all); d_r1 <- kst_r1_rows(d_all)
    # S-G1: per landscape the share of U whose range contains the true start; the median over landscapes
    per1 <- vapply(split(s, s[[unit]]), function(z) .kst_mean(z$L <= z$x0 & z$x0 <= z$U), 1)
    per1 <- per1[is.finite(per1)]
    v1 <- if (length(per1)) stats::median(per1) else NA_real_
    # S-G1b: per landscape the share of U+ with L <= x0; median over the landscapes that have a U+ karyotype
    up <- s[s$L > 0, , drop = FALSE]
    per1b <- vapply(split(up, up[[unit]]), function(z) .kst_mean(z$L <= z$x0), 1)
    per1b <- per1b[is.finite(per1b)]
    v1b <- if (length(per1b)) stats::median(per1b) else NA_real_
    ev1b <- length(per1b) >= min_uplus_landscapes && nrow(up) >= min_uplus
    # S-G2: the share of fair data sets that carry a flag, at most 0.05 in each of seven strata (pooled over the rest)
    st <- do.call(rbind, lapply(names(KST_SG2_STRATA), function(nm) {
      cl <- KST_SG2_STRATA[[nm]]; base <- if (identical(cl, c("rate_id", "r1"))) d_r1 else d
      z <- base[as.character(base[[cl[1L]]]) == cl[2L], , drop = FALSE]
      data.frame(cap = cap, stratum = nm, n_datasets = nrow(z), n_flagged_sets = sum(z$flagged), share = if (nrow(z)) mean(z$flagged) else NA_real_,
                 pass = nrow(z) > 0 && mean(z$flagged) <= 0.05, stringsAsFactors = FALSE)
    }))
    sg2[[length(sg2) + 1L]] <- st
    # S-G3
    g3 <- if (is.null(miss)) data.frame(n_built = 0L, n_landscapes = 0L, pooled_share = NA_real_, median_landscape_share = NA_real_, evaluable = FALSE, pass = FALSE)
          else kst_sg3(kst_main_rows(miss[miss$scenario == scenario & miss$cap == cap & miss$beta_hi == beta_hi, , drop = FALSE]))
    sg3[[length(sg3) + 1L]] <- cbind(cap = cap, g3)
    rows[[length(rows) + 1L]] <- data.frame(cap = cap, sg1_value = v1, sg1_n_landscapes = length(per1), sg1_pass = isTRUE(v1 >= 0.95),
                                            sg1b_value = v1b, sg1b_n_landscapes = length(per1b), sg1b_n_uplus = nrow(up), sg1b_evaluable = ev1b,
                                            sg1b_pass = isTRUE(ev1b && v1b >= 0.95), sg2_pass = all(st$pass), sg3_pass = g3$pass, stringsAsFactors = FALSE)
  }
  list(summary = do.call(rbind, rows), sg2 = do.call(rbind, sg2), sg3 = do.call(rbind, sg3))
}
#' The level rule (note 6.2). C1 = levels where S-G1 and S-G1b hold; empty -> package S closes. C12 = levels of C1 where S-G2 holds; if not
#' empty, c_flag = its smallest level and S-G3 is judged at c_flag; if it holds, the working level is c_flag for the range and for the flag.
#' Otherwise the flag (and form S-b) are dropped and the working level, for the range alone, is the smallest level of C1.
kst_level_rule <- function(gate_summary) {
  g <- gate_summary[order(gate_summary$cap), ]
  c1 <- g$cap[g$sg1_pass & g$sg1b_pass]
  if (!length(c1)) return(list(status = "package S closes", C1 = c1, C12 = numeric(0), c_flag = NA_real_, working_level = NA_real_, flag_kept = FALSE))
  c12 <- g$cap[g$cap %in% c1 & g$sg2_pass]
  if (length(c12)) {
    cf <- min(c12)
    if (isTRUE(g$sg3_pass[g$cap == cf])) return(list(status = "range and flag", C1 = c1, C12 = c12, c_flag = cf, working_level = cf, flag_kept = TRUE))
    return(list(status = "range only (S-G3 fails at c_flag)", C1 = c1, C12 = c12, c_flag = cf, working_level = min(c1), flag_kept = FALSE))
  }
  list(status = "range only (C12 empty)", C1 = c1, C12 = c12, c_flag = NA_real_, working_level = min(c1), flag_kept = FALSE)
}
