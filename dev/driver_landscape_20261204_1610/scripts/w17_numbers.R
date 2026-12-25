#!/usr/bin/env Rscript
# W1.7: every number of report/REPORT_step1.md that is not a cell of an
# analysis table is computed here.
#
# Reads only TSV tables of this run:
#   results/step1/manifest.tsv
#   results/step1/analysis/main/*.tsv
#   results/step1/analysis/sens1pct/*.tsv
# Writes only report/tables/*.tsv (one file per block of the report).
#
# Base R only. No fit, no random numbers, no bootstrap: where a block shows
# a pooled value with an interval, the value and interval are copied from an
# analysis table (decision_table.tsv, summaries.tsv, raw_step_cells.tsv).
# Pooled values computed here (per primary test, from per-data-set tables)
# are medians over landscapes of per-landscape means, without an interval,
# and are labelled so in the output.
#
# Usage: Rscript scripts/w17_numbers.R   (from any folder)

args <- commandArgs(trailingOnly = FALSE)
file_arg <- sub("^--file=", "", args[grepl("^--file=", args)])
STUDY <- if (length(file_arg) == 1) {
  normalizePath(file.path(dirname(file_arg), ".."))
} else {
  normalizePath(".")
}
A_MAIN <- file.path(STUDY, "results/step1/analysis/main")
A_SENS <- file.path(STUDY, "results/step1/analysis/sens1pct")
OUT <- file.path(STUDY, "report/tables")
dir.create(OUT, showWarnings = FALSE, recursive = TRUE)

rd <- function(dir, name) {
  read.delim(file.path(dir, name), stringsAsFactors = FALSE,
             na.strings = c("NA", ""), check.names = FALSE, quote = "")
}
wr <- function(x, name) {
  write.table(x, file.path(OUT, name), sep = "\t", quote = FALSE,
              row.names = FALSE, na = "NA")
  cat("wrote", name, nrow(x), "rows\n")
}
f3 <- function(x) ifelse(is.na(x), "NA", sprintf("%.3f", x))
cell_txt <- function(med, lo, hi, n) {
  ifelse(is.na(med), paste0("NA (n ", n, ")"),
         paste0(f3(med), " [", f3(lo), ", ", f3(hi), "] (n ", n, ")"))
}

manifest <- rd(file.path(STUDY, "results/step1"), "manifest.tsv")
ds <- rd(A_MAIN, "datasets.tsv")
fits <- rd(A_MAIN, "fits.tsv")
dec <- rd(A_MAIN, "decision_table.tsv")
decl <- rd(A_MAIN, "decision_landscapes.tsv")
pv <- rd(A_MAIN, "primary_values.tsv")
hist <- rd(A_MAIN, "history_pairs.tsv")
summ <- rd(A_MAIN, "summaries.tsv")
m1 <- rd(A_MAIN, "m1.tsv")
m3c <- rd(A_MAIN, "m3_coefficients.tsv")
m3s <- rd(A_MAIN, "m3_scales.tsv")
m3 <- rd(A_MAIN, "m3.tsv")
cc <- rd(A_MAIN, "cell_counts.tsv")
ds_s <- rd(A_SENS, "datasets.tsv")
fits_s <- rd(A_SENS, "fits.tsv")
dec_s <- rd(A_SENS, "decision_table.tsv")
decl_s <- rd(A_SENS, "decision_landscapes.tsv")
hist_s <- rd(A_SENS, "history_pairs.tsv")

effect_of <- c(A1 = "1.1", A2 = "1.3", A3 = "2", A4 = "1.1", A5 = "1.3",
               A6 = "1.1")
drivers_of <- c(A1 = 1, A2 = 1, A3 = 1, A4 = 3, A5 = 3, A6 = 1)
shape_of <- c(A1 = "step", A2 = "step", A3 = "step", A4 = "step",
              A5 = "step", A6 = "linear")

# ---------------------------------------------------------------------------
# T01 design: data sets per set, role, timing, depth; landscapes per arm
# ---------------------------------------------------------------------------
both <- rbind(ds[, c("dataset_id", "set", "landscape_id", "timing", "arm",
                     "role", "timepoint_label", "depth_label", "interval")],
              ds_s[, c("dataset_id", "set", "landscape_id", "timing", "arm",
                       "role", "timepoint_label", "depth_label", "interval")])
t01a <- aggregate(dataset_id ~ set + role + timing + depth_label, both,
                  length)
names(t01a)[names(t01a) == "dataset_id"] <- "n_datasets"
tot <- aggregate(dataset_id ~ set + role, both, length)
names(tot)[3] <- "n_datasets"
tot$timing <- "all"; tot$depth_label <- "all"
t01a <- rbind(t01a, tot[, names(t01a)])
t01a <- t01a[order(t01a$set, t01a$role, t01a$timing, t01a$depth_label), ]
wr(t01a, "T01a_datasets_by_set_role_timing_depth.tsv")

drv <- ds[ds$role == "driver", ]
t01b <- do.call(rbind, lapply(split(drv, list(drv$timing, drv$arm)),
                              function(d) {
  if (nrow(d) == 0) return(NULL)
  data.frame(timing = d$timing[1], arm = d$arm[1],
             shape = shape_of[[d$arm[1]]],
             n_drivers = drivers_of[[d$arm[1]]],
             effect = effect_of[[d$arm[1]]],
             landscapes_with_datasets = length(unique(d$landscape_id)),
             landscapes_without_sweep = 15 - length(unique(d$landscape_id)),
             n_datasets = nrow(d),
             stringsAsFactors = FALSE)
}))
t01b <- t01b[order(t01b$timing, t01b$arm), ]
wr(t01b, "T01b_landscapes_per_arm.tsv")

# intervals of the driver data sets (days between the two time points)
t01c <- do.call(rbind, lapply(
  split(drv, list(drv$timing, drv$arm, drv$depth_label, drv$timepoint_label)),
  function(d) {
    if (nrow(d) == 0) return(NULL)
    data.frame(timing = d$timing[1], arm = d$arm[1],
               depth_label = d$depth_label[1],
               timepoint_label = d$timepoint_label[1], n_datasets = nrow(d),
               interval_min = min(d$interval),
               interval_median = median(d$interval),
               interval_max = max(d$interval), stringsAsFactors = FALSE)
  }))
t01c <- t01c[order(t01c$timing, t01c$arm, t01c$depth_label,
                   match(t01c$timepoint_label, c("T15", "T50", "T85",
                                                  "Tfin"))), ]
wr(t01c, "T01c_intervals_driver_datasets.tsv")

# ---------------------------------------------------------------------------
# T02 fit health per set x fit type x role: expected, present, failed, code 1
# ---------------------------------------------------------------------------
fit_rows <- function(f, d, set) {
  f$role <- d$role[match(f$dataset_id, d$dataset_id)]
  f$set <- set
  f
}
ff <- rbind(fit_rows(fits, ds, "main"), fit_rows(fits_s, ds_s, "sens1pct"))
exp_rows <- do.call(rbind, lapply(seq_len(nrow(manifest)), function(i) {
  m <- manifest[i, ]
  ft <- c("karst_default", "alfak",
          if (m$role == "driver") "karst_known")
  data.frame(set = m$set, role = m$role, method = ft,
             stringsAsFactors = FALSE)
}))
exp_n <- aggregate(list(expected = rep(1, nrow(exp_rows))),
                   exp_rows[, c("set", "method", "role")], sum)
ff$present <- ff$available %in% TRUE
ff$failed_b <- ff$failed %in% TRUE
ff$code1_b <- ff$code1 %in% TRUE
ff$code0_b <- ff$convergence %in% 0
agg <- aggregate(cbind(present = ff$present, failed = ff$failed_b,
                       code1 = ff$code1_b, code0 = ff$code0_b),
                 ff[, c("set", "method", "role")], sum)
t02 <- merge(exp_n, agg, all = TRUE)
# totals over roles
tot <- aggregate(cbind(expected, present, failed, code1, code0) ~ set + method,
                 t02, sum)
tot$role <- "all"
t02 <- rbind(t02, tot[, names(t02)])
t02$code1[t02$method == "alfak"] <- NA
t02$code0[t02$method == "alfak"] <- NA
t02$code1_share <- t02$code1 / t02$present
t02 <- t02[order(t02$set, t02$method, t02$role), ]
wr(t02, "T02_fit_health.tsv")

# alfak failures by timing x depth x role (main set)
af <- ff[ff$method == "alfak" & ff$set == "main", ]
af$timing <- ds$timing[match(af$dataset_id, ds$dataset_id)]
af$depth_label <- ds$depth_label[match(af$dataset_id, ds$dataset_id)]
t02b <- aggregate(cbind(n = rep(1, nrow(af)), failed = af$failed_b),
                  af[, c("timing", "depth_label", "role")], sum)
t02b$failed_share <- t02b$failed / t02b$n
wr(t02b, "T02b_alfak_failures.tsv")

# ---------------------------------------------------------------------------
# T03 KARST convergence code 1 and the stop rule per primary cell
# (from decision_table.tsv, analysis = main; counts = rate x n)
# ---------------------------------------------------------------------------
dm <- dec[dec$analysis == "main", ]
t03 <- data.frame(
  timing = dm$timing, effect = dm$effect, arm = dm$arm, test = dm$test,
  n_driver_datasets = dm$n_datasets,
  default_code1 = round(dm$code1_rate_default * dm$n_datasets),
  default_code1_rate = dm$code1_rate_default,
  known_code1 = round(dm$code1_rate_known * dm$n_datasets),
  known_code1_rate = dm$code1_rate_known,
  n_controls = dm$n_controls,
  control_default_code1 = round(dm$code1_rate_control_default *
                                  dm$n_controls),
  control_default_code1_rate = dm$code1_rate_control_default,
  karst_fits_expected = dm$karst_fits_expected,
  karst_failed = dm$karst_failed,
  karst_fits_missing = dm$karst_fits_missing,
  karst_failed_fraction = dm$karst_failed_fraction,
  stop_rule = dm$stop_rule, stringsAsFactors = FALSE)
wr(t03, "T03_code1_and_stop_rule_primary_cells.tsv")

# ---------------------------------------------------------------------------
# T04 the two flagged KARST fits: what they are, which tables they enter
# ---------------------------------------------------------------------------
flag_ids <- c("drv_L08_a_A6_Tfin_main", "drv_L07_b_A5_Tfin_main",
              "drv_L11_a_A2_T85_main")
t04 <- do.call(rbind, lapply(flag_ids, function(id) {
  d <- ds[ds$dataset_id == id, ]
  f <- fits[fits$dataset_id == id, ]
  do.call(rbind, lapply(c("karst_default", "karst_known"), function(mt) {
    fr <- f[f$method == mt, ]
    g <- function(v) {
      x <- m1$value[m1$dataset_id == id & m1$method == mt & m1$version == v]
      if (length(x)) x else NA
    }
    sc <- m3s[m3s$dataset_id == id & m3s$method == mt, ]
    data.frame(dataset_id = id, timing = d$timing, arm = d$arm,
               timepoint_label = d$timepoint_label,
               depth_label = d$depth_label, method = mt,
               convergence = fr$convergence, failed_Q1B = fr$failed,
               M1_all = g("all"), M1_obs = g("obs"), M1_unobs = g("unobs"),
               scale_dosage = sc$value[sc$scale == "dosage"],
               scale_curvature = sc$value[sc$scale == "curvature"],
               scale_interaction = sc$value[sc$scale == "interaction"],
               scale_residual = sc$value[sc$scale == "residual"],
               in_primary_test = d$arm %in% c("A1", "A2", "A3") &&
                 ((d$depth_label == "main" &&
                   d$timepoint_label %in% c("T15", "T50", "T85")) ||
                  (d$depth_label == "sparse" && d$timepoint_label == "T50")),
               stringsAsFactors = FALSE)
  }))
}))
wr(t04, "T04_flagged_fits.tsv")

# KARST fits whose three free scales (dosage, curvature, residual) all equal
# 0.01, the value at which the optimiser starts (main and sens1pct)
m3s_s <- rd(A_SENS, "m3_scales.tsv")
start_scales <- function(s, set) {
  s <- s[s$scale %in% c("dosage", "curvature", "residual"), ]
  at <- tapply(abs(s$value - 0.01) < 1e-12, paste(s$dataset_id, s$method),
               all)
  ids <- names(at)[at]
  data.frame(set = rep(set, length(ids)),
             dataset_id = sub(" .*$", "", ids),
             method = sub("^.* ", "", ids), stringsAsFactors = FALSE)
}
t04b <- rbind(start_scales(m3s, "main"), start_scales(m3s_s, "sens1pct"))
wr(t04b, "T04b_fits_at_start_scales.tsv")

# ---------------------------------------------------------------------------
# T05 classes: counts per analysis; which conditions could be evaluated
# ---------------------------------------------------------------------------
t05a <- as.data.frame(table(analysis = dec$analysis, class = dec$class),
                      stringsAsFactors = FALSE)
t05a <- t05a[t05a$Freq > 0, ]
names(t05a)[3] <- "n_tests"
wr(t05a, "T05a_class_counts.tsv")

t05b <- data.frame(
  analysis = dec$analysis, timing = dec$timing, effect = dec$effect,
  test = dec$test, def_all_n = dec$def_all_n, known_all_n = dec$known_all_n,
  diff_all_n = dec$diff_all_n, def_obs_n = dec$def_obs_n,
  def_unobs_n = dec$def_unobs_n,
  enough_data = dec$def_all_n >= 10,
  credited_to_residuals_evaluable = !is.na(dec$cond_credited_to_residuals),
  shrinkage_deficit_evaluable = !is.na(dec$cond_shrinkage_deficit),
  class = dec$class, stringsAsFactors = FALSE)
wr(t05b, "T05b_condition_evaluability.tsv")
t05c <- aggregate(cbind(enough_data, credited_to_residuals_evaluable,
                        shrinkage_deficit_evaluable) ~ analysis, t05b, sum)
t05c$n_tests <- as.vector(table(t05b$analysis)[t05c$analysis])
wr(t05c, "T05c_condition_evaluability_counts.tsv")

# parts of the conditions, counted over the tests with enough data
de <- dec[dec$def_all_n >= 10, ]
t05d <- do.call(rbind, lapply(split(de, de$analysis), function(d) {
  data.frame(
    analysis = d$analysis[1], n_tests_enough_data = nrow(d),
    def_all_below_0.70_ci_below_1 = sum(d$def_all_median < 0.70 &
                                          d$def_all_ci_high < 1),
    known_all_ge_0.85 = sum(d$known_all_median >= 0.85, na.rm = TRUE),
    known_all_below_0.70_ci_below_1 = sum(d$known_all_median < 0.70 &
                                            d$known_all_ci_high < 1,
                                          na.rm = TRUE),
    diff_all_median_positive = sum(d$diff_all_median > 0, na.rm = TRUE),
    diff_all_ci_above_0 = sum(d$diff_all_ci_low > 0, na.rm = TRUE),
    def_all_median_min = min(d$def_all_median),
    def_all_median_max = max(d$def_all_median),
    known_all_median_min = min(d$known_all_median, na.rm = TRUE),
    known_all_median_max = max(d$known_all_median, na.rm = TRUE),
    diff_all_median_min = min(d$diff_all_median, na.rm = TRUE),
    diff_all_median_max = max(d$diff_all_median, na.rm = TRUE),
    stringsAsFactors = FALSE)
}))
wr(t05d, "T05d_condition_parts_counts.tsv")

# ---------------------------------------------------------------------------
# T06 per-landscape values of the primary tests (main analysis), and how
# many landscapes have a positive paired gain
# ---------------------------------------------------------------------------
dlm <- decl[decl$analysis == "main", ]
dlm$effect <- effect_of[dlm$arm]
t06a <- dlm[, c("timing", "effect", "arm", "test", "landscape_id", "def_all",
                "known_all", "diff_all", "def_obs", "def_unobs",
                "n_datasets")]
t06a$wavelength_class <- ds$wavelength_class[match(t06a$landscape_id,
                                                   ds$landscape_id)]
t06a <- t06a[order(t06a$timing, t06a$arm, t06a$test, t06a$landscape_id), ]
wr(t06a, "T06a_primary_landscape_values_main.tsv")

t06b <- do.call(rbind, lapply(split(dlm, list(dlm$timing, dlm$arm, dlm$test)),
                              function(d) {
  if (nrow(d) == 0) return(NULL)
  x <- d$diff_all[!is.na(d$diff_all)]
  y <- d$def_all[!is.na(d$def_all)]
  z <- d$known_all[!is.na(d$known_all)]
  data.frame(timing = d$timing[1], effect = d$effect[1], arm = d$arm[1],
             test = d$test[1], n_landscapes_diff = length(x),
             n_diff_positive = sum(x > 0),
             def_all_min = min(y), def_all_max = max(y),
             n_def_all_ge_0.85 = sum(y >= 0.85),
             known_all_min = min(z), known_all_max = max(z),
             n_known_all_ge_0.85 = sum(z >= 0.85),
             stringsAsFactors = FALSE)
}))
t06b <- t06b[order(t06b$timing, t06b$arm, t06b$test), ]
wr(t06b, "T06b_primary_landscape_spread.tsv")

# selection check: data sets of P-A / P-B rebuilt from primary_values
pm <- pv[pv$analysis == "main" & pv$arm %in% c("A1", "A2", "A3"), ]
pa <- pm[pm$depth_label == "main" &
           pm$timepoint_label %in% c("T15", "T50", "T85") &
           pm$visibility_c1 == "visible", ]
pa$test <- "P-A"
pb <- pm[pm$depth_label == "sparse" & pm$timepoint_label == "T50", ]
pb$test <- "P-B"
sel <- rbind(pa, pb)
selcount <- aggregate(dataset_id ~ timing + arm + test, sel, length)
selcount$n_datasets_used_decision_table <-
  dm$n_datasets_used[match(paste(selcount$timing, selcount$arm,
                                 selcount$test),
                           paste(dm$timing, dm$arm, dm$test))]
names(selcount)[4] <- "n_datasets_selected_here"
wr(selcount, "T06c_selection_check.tsv")

# ---------------------------------------------------------------------------
# T07 balance-prior history pairs
# ---------------------------------------------------------------------------
hs <- function(h, set) {
  ok <- !is.na(h$same_history)
  data.frame(set = set, pairs_with_both = sum(ok),
             differ = sum(!h$same_history[ok]),
             share = sum(!h$same_history[ok]) / sum(ok))
}
t07a <- rbind(hs(hist, "main"), hs(hist_s, "sens1pct"))
wr(t07a, "T07a_history_pairs_overall.tsv")
t07b <- data.frame(timing = dm$timing, effect = dm$effect, test = dm$test,
                   history_pairs = dm$history_pairs,
                   history_differ = dm$history_differ,
                   share = dm$history_differ / dm$history_pairs)
wr(t07b, "T07b_history_pairs_primary_cells.tsv")
# per-landscape gain where history is the same vs different (primary data
# sets, main analysis): descriptive only
sel$same_history <- hist$same_history[match(sel$dataset_id, hist$dataset_id)]
t07c <- aggregate(diff_all ~ timing + arm + test + same_history, sel,
                  function(x) c(n = length(x), median = median(x)))
t07c <- do.call(data.frame, t07c)
names(t07c) <- c("timing", "arm", "test", "same_history",
                 "n_datasets", "median_diff_all_over_datasets")
wr(t07c, "T07c_gain_by_history_choice.tsv")

# ---------------------------------------------------------------------------
# helper: summaries.tsv rows, arms given, wide over the five time points
# ---------------------------------------------------------------------------
tp_cols <- c("main T15", "main T50", "main T85", "main Tfin", "sparse T50")
wide_summ <- function(q, arms = c("A1", "A2", "A3"), keep = NULL) {
  s <- summ[summ$quantity %in% q & summ$arm %in% arms, ]
  if (!is.null(keep)) s <- s[keep(s), ]
  s$tp <- paste(s$depth_label, s$timepoint_label)
  s$txt <- cell_txt(s$median, s$ci_low, s$ci_high, s$n_landscapes)
  key <- c("quantity", "timing", "arm", "method", "version", "stratum",
           "subset", "pair", "rates")
  s$key <- do.call(paste, c(s[key], sep = "|"))
  out <- unique(s[, key])
  out$effect <- effect_of[out$arm]
  out$key <- do.call(paste, c(out[key], sep = "|"))
  for (tp in tp_cols) {
    out[[tp]] <- s$txt[match(paste(out$key, tp), paste(s$key, s$tp))]
  }
  out$key <- NULL
  out[order(out$quantity, out$method, out$version, out$stratum, out$pair,
            out$rates, out$timing, out$arm), ]
}
long_summ <- function(q, arms = c("A1", "A2", "A3")) {
  s <- summ[summ$quantity %in% q & summ$arm %in% arms, ]
  s$effect <- effect_of[s$arm]
  s
}

# T08 M1 obs and unobs per cell (KARST default, driver known, alfak)
wr(wide_summ("M1, visible c1 only"), "T08_M1_visible_by_cell.tsv")
wr(wide_summ("M1, all visibility classes", arms = c("A1", "A2", "A3", "A4",
                                                     "A5", "A6")),
   "T08b_M1_all_visibility_by_cell_all_arms.tsv")

# T09 driver-part recovery (Q3 = B) and the background part
wr(wide_summ(c("secondary: paired driver-part recovery",
               "secondary: m1_background_only",
               "secondary: share_dr_negative")),
   "T09_driver_part_recovery.tsv")

# T10 M3 parts
wr(wide_summ(c("M3 m1_domain", "M3 m3_trend", "M3 m3_residual")),
   "T10_M3_parts.tsv")

# T11 M3 coefficients and scales, primary selection, per test.
# Per landscape: mean over the test's data sets; then median over
# landscapes. No interval (computed here, not in an analysis table).
cf <- m3c[m3c$driver == "c1", ]
cf <- merge(sel[, c("dataset_id", "test")], cf, by = "dataset_id")
cf$dir_dosage <- cf$dir * cf$dosage
cf$rank1 <- cf$rank_dosage_signed == 1
lmean <- function(d, v) tapply(d[[v]], d$landscape_id, mean, na.rm = TRUE)
t11 <- do.call(rbind, lapply(split(cf, list(cf$timing, cf$arm, cf$test,
                                            cf$method)), function(d) {
  if (nrow(d) == 0) return(NULL)
  data.frame(timing = d$timing[1], effect = effect_of[[d$arm[1]]],
             arm = d$arm[1], test = d$test[1], method = d$method[1],
             n_datasets = nrow(d),
             n_landscapes = length(unique(d$landscape_id)),
             median_dir_dosage = median(lmean(d, "dir_dosage")),
             median_dosage_se = median(lmean(d, "dosage_se")),
             median_dir_curvature = median(tapply(d$dir * d$curvature,
                                                  d$landscape_id, mean)),
             datasets_rank1_signed = sum(d$rank1, na.rm = TRUE),
             median_rank_signed = median(d$rank_dosage_signed, na.rm = TRUE),
             stringsAsFactors = FALSE)
}))
t11 <- t11[order(t11$timing, t11$arm, t11$test, t11$method), ]
wr(t11, "T11_M3_driver_coefficients_primary.tsv")

sc <- merge(sel[, c("dataset_id", "test")], m3s, by = "dataset_id")
t11b <- do.call(rbind, lapply(split(sc, list(sc$timing, sc$arm, sc$test,
                                             sc$method, sc$scale)),
                              function(d) {
  if (nrow(d) == 0) return(NULL)
  data.frame(timing = d$timing[1], effect = effect_of[[d$arm[1]]],
             arm = d$arm[1], test = d$test[1], method = d$method[1],
             scale = d$scale[1], n_landscapes = length(unique(d$landscape_id)),
             median_over_landscapes = median(tapply(d$value, d$landscape_id,
                                                    mean)),
             stringsAsFactors = FALSE)
}))
t11b <- t11b[order(t11b$scale, t11b$method, t11b$timing, t11b$arm,
                   t11b$test), ]
wr(t11b, "T11b_M3_scales_primary.tsv")

# T12 M2 against the paired control, and alfak - KARST default
wr(wide_summ(c("M2 rmse_rel_zero: driver data set - control",
               "M2 spearman: driver data set - control",
               "M2 edge_rmse_rel_zero: driver data set - control",
               "M2 edge_sign_accuracy: driver data set - control",
               "M2 coverage95: driver data set - control")),
   "T12_M2_driver_minus_control.tsv")
wr(wide_summ(c("M2 rmse_rel_zero: alfak - KARST default",
               "M2 spearman: alfak - KARST default",
               "M2 edge_rmse_rel_zero: alfak - KARST default",
               "M2 edge_sign_accuracy: alfak - KARST default")),
   "T12b_M2_alfak_minus_default.tsv")

# T13 M4
wr(wide_summ(c("M4 edge_rmse_rel_zero: driver data set - control",
               "M4 spearman_d1: driver data set - control",
               "M4 edge_rmse_rel_zero: karst_known - KARST default (driver data sets)",
               "M4 spearman_d1: karst_known - KARST default (driver data sets)",
               "M4 edge_rmse_rel_zero: alfak - KARST default (driver data sets)",
               "M4 spearman_d1: alfak - KARST default (driver data sets)")),
   "T13_M4.tsv")

# T14 M5
wr(wide_summ(c("M5 w1", "M5 angle", "M5 abs_fav_error_c1",
               "M5 mean_rate_start", "M5 share_rate_le0")),
   "T14_M5_by_rates.tsv")
m5d <- grep("^M5 .*: alfak - KARST default", unique(summ$quantity),
            value = TRUE)
wr(wide_summ(m5d), "T14b_M5_alfak_minus_default.tsv")

# T15 arms A4-A6 and Tfin: M1_all and the paired gain
wr(wide_summ(c("M1, all visibility classes",
               "M1 paired difference driver known - KARST default",
               "M1 paired difference alfak - KARST default"),
             arms = c("A4", "A5", "A6"),
             keep = function(s) s$version %in% "all"),
   "T15_arms_A4_A6_M1.tsv")
tf <- drv[drv$timepoint_label == "Tfin", ]
t15b <- as.data.frame.matrix(table(paste(tf$timing, tf$arm),
                                   tf$visibility_c1))
t15b <- data.frame(timing = sub(" .*$", "", rownames(t15b)),
                   arm = sub("^.* ", "", rownames(t15b)), t15b,
                   check.names = FALSE, stringsAsFactors = FALSE)
t15b$n_tfin_moved <- cc$n_tfin_moved[match(
  paste(t15b$timing, t15b$arm, "Tfin"),
  paste(cc$timing, cc$arm, cc$timepoint_label))]
wr(t15b, "T15b_Tfin_visibility.tsv")

# T15c M1_all of c1 alone in the three-driver arms A4 and A5 (check finding
# F1): from favoured_edges.tsv, driver_index 1, edges with at least one
# observed end; M1 = sum(dp dr) / sum(dr^2) over finite pairs, missing below
# 5 edges (as dl_recovery); per landscape the mean, then the median over
# landscapes, no interval. Beside it the all-driver value of m1.tsv,
# aggregated the same way.
fe <- read.delim(file.path(A_MAIN, "favoured_edges.tsv"),
                 stringsAsFactors = FALSE, na.strings = c("NA", ""),
                 check.names = FALSE, quote = "",
                 colClasses = c(lo = "character", hi = "character"))
fe <- fe[fe$favoured %in% TRUE & fe$n_observed >= 1, ]
fe$arm <- ds$arm[match(fe$dataset_id, ds$dataset_id)]
fe <- fe[fe$arm %in% c("A4", "A5") & fe$driver_index %in% 1, ]
m1_of <- function(dp, dr) {
  ok <- is.finite(dp) & is.finite(dr)
  den <- sum(dr[ok]^2)
  if (sum(ok) >= 5 && den > 0) sum(dp[ok] * dr[ok]) / den else NA_real_
}
c1v <- do.call(rbind, lapply(split(fe, fe$dataset_id), function(d) {
  data.frame(dataset_id = d$dataset_id[1],
             karst_default = m1_of(d$dp_karst_default, d$dr),
             karst_known = m1_of(d$dp_karst_known, d$dr),
             n_edges_c1 = nrow(d), stringsAsFactors = FALSE)
}))
m1all <- m1[m1$version == "all" & m1$method %in% c("karst_default",
                                                     "karst_known"), ]
c1v$all_default <- m1all$value[match(paste(c1v$dataset_id, "karst_default"),
                                     paste(m1all$dataset_id, m1all$method))]
c1v$all_known <- m1all$value[match(paste(c1v$dataset_id, "karst_known"),
                                   paste(m1all$dataset_id, m1all$method))]
key <- ds[match(c1v$dataset_id, ds$dataset_id),
          c("landscape_id", "timing", "arm", "depth_label", "timepoint_label")]
c1v <- cbind(key, c1v)
cellmed <- function(d, v) {
  lm <- tapply(d[[v]], d$landscape_id, mean, na.rm = TRUE)
  lm <- lm[is.finite(lm)]
  c(median = if (length(lm)) median(lm) else NA_real_, n = length(lm))
}
t15c <- do.call(rbind, lapply(split(c1v, list(c1v$timing, c1v$arm,
                                              c1v$depth_label,
                                              c1v$timepoint_label)),
                              function(d) {
  if (nrow(d) == 0) return(NULL)
  a <- cellmed(d, "karst_default"); b <- cellmed(d, "all_default")
  k <- cellmed(d, "karst_known"); l <- cellmed(d, "all_known")
  data.frame(timing = d$timing[1], arm = d$arm[1],
             depth_label = d$depth_label[1],
             timepoint_label = d$timepoint_label[1],
             c1_only_default = a[["median"]], n_c1_default = a[["n"]],
             all_drivers_default = b[["median"]], n_all_default = b[["n"]],
             c1_only_known = k[["median"]], n_c1_known = k[["n"]],
             all_drivers_known = l[["median"]], n_all_known = l[["n"]],
             stringsAsFactors = FALSE)
}))
t15c <- t15c[order(t15c$timing, t15c$arm,
                   match(paste(t15c$depth_label, t15c$timepoint_label),
                         tp_cols)), ]
wr(t15c, "T15c_M1_c1_only_A4_A5.tsv")

# T16 alfak: M1 per primary test (computed here: median over landscapes of
# per-landscape means; no interval), and per-cell paired differences
am <- m1[m1$method %in% c("alfak", "karst_default") & m1$version == "all",
         c("dataset_id", "method", "value")]
aw <- reshape(am, idvar = "dataset_id", timevar = "method",
              direction = "wide")
names(aw) <- sub("^value\\.", "", names(aw))
s2 <- merge(sel[, c("dataset_id", "landscape_id", "timing", "arm", "test")],
            aw, by = "dataset_id")
s2$alfak_minus_default <- s2$alfak - s2$karst_default
t16 <- do.call(rbind, lapply(split(s2, list(s2$timing, s2$arm, s2$test)),
                             function(d) {
  if (nrow(d) == 0) return(NULL)
  la <- tapply(d$alfak, d$landscape_id, mean, na.rm = TRUE)
  ld <- tapply(d$alfak_minus_default, d$landscape_id, mean, na.rm = TRUE)
  data.frame(timing = d$timing[1], effect = effect_of[[d$arm[1]]],
             arm = d$arm[1], test = d$test[1],
             n_datasets = nrow(d), alfak_datasets_scored = sum(!is.na(d$alfak)),
             n_landscapes_alfak = sum(is.finite(la)),
             alfak_M1_all_median = median(la[is.finite(la)]),
             n_landscapes_diff = sum(is.finite(ld)),
             alfak_minus_default_median = median(ld[is.finite(ld)]),
             n_landscapes_alfak_below_default = sum(ld[is.finite(ld)] < 0),
             stringsAsFactors = FALSE)
}))
t16 <- t16[order(t16$timing, t16$arm, t16$test), ]
wr(t16, "T16_alfak_M1_primary.tsv")
wr(wide_summ(c("M1 paired difference alfak - KARST default",
               "alfak M1 by prediction source")),
   "T16b_alfak_M1_by_cell.tsv")

# T17 sens1pct beside the main set for the same landscapes (L07, L08, L10)
dls <- decl_s[decl_s$analysis == "main", ]
dlm3 <- dlm[dlm$landscape_id %in% unique(dls$landscape_id) &
              dlm$timing %in% unique(dls$timing), ]
k <- c("timing", "arm", "test", "landscape_id")
t17 <- merge(dlm3[, c(k, "def_all", "known_all", "diff_all")],
             dls[, c(k, "def_all", "known_all", "diff_all")],
             by = k, all = TRUE, suffixes = c("_main", "_sens1pct"))
t17$effect <- effect_of[t17$arm]
t17 <- t17[order(t17$timing, t17$arm, t17$test, t17$landscape_id), ]
wr(t17, "T17_sens1pct_vs_main_landscapes.tsv")
ds_m <- dec_s[dec_s$analysis == "main", c("timing", "effect", "test",
                                           "def_all_n", "def_all_median",
                                           "known_all_median",
                                           "diff_all_median", "class")]
wr(ds_m, "T17b_sens1pct_decision_main_analysis.tsv")

# T18 data sets with a moved second time point; P-B outside visible
t18 <- ds[ds$t1_day_was_moved %in% TRUE,
          c("dataset_id", "timing", "arm", "timepoint_label",
            "t1_day_moved_by")]
wr(t18, "T18_moved_second_time_point.tsv")

# T19 code-0 sensitivity: per test, landscapes and class beside main
d0 <- dec[dec$analysis == "code0_sensitivity", ]
t19 <- data.frame(timing = dm$timing, effect = dm$effect, test = dm$test,
                  class_main = dm$class,
                  def_all_n_code0 = d0$def_all_n,
                  def_all_median_code0 = d0$def_all_median,
                  known_all_n_code0 = d0$known_all_n,
                  known_all_median_code0 = d0$known_all_median,
                  diff_all_n_code0 = d0$diff_all_n,
                  diff_all_median_code0 = d0$diff_all_median,
                  diff_all_ci_low_code0 = d0$diff_all_ci_low,
                  class_code0 = d0$class)
wr(t19, "T19_code0_sensitivity.tsv")

# T20 ranges quoted in the report's prose
dpr <- summ[summ$quantity == "secondary: paired driver-part recovery" &
              summ$arm %in% c("A1", "A2", "A3") &
              summ$pair %in% "karst_default vs control karst_default", ]
m5t50 <- summ[summ$quantity == "M5 abs_fav_error_c1" &
                summ$arm %in% c("A1", "A2", "A3") &
                summ$depth_label == "main" & summ$timepoint_label == "T50", ]
rs <- rd(A_MAIN, "raw_step_cells.tsv")
rr <- rs[rs$statistic == "raw_ratio", ]
m3r <- summ[summ$quantity == "M3 m3_residual" &
              summ$arm %in% c("A1", "A2", "A3"), ]
m3t <- summ[summ$quantity == "M3 m3_trend" &
              summ$arm %in% c("A1", "A2", "A3"), ]
rng <- function(what, source, x) {
  data.frame(what = what, source = source, n = sum(!is.na(x)),
             min = min(x, na.rm = TRUE), max = max(x, na.rm = TRUE),
             stringsAsFactors = FALSE)
}
t20 <- rbind(
  rng("raw-count ratio, median per primary test (12 tests)",
      "raw_step_cells.tsv statistic raw_ratio", rr$median),
  rng("code 1 rate, KARST default, driver data sets, primary cells",
      "decision_table.tsv main code1_rate_default", dm$code1_rate_default),
  rng("code 1 rate, KARST driver known, primary cells",
      "decision_table.tsv main code1_rate_known", dm$code1_rate_known),
  rng("code 1 rate, KARST default, controls of primary cells",
      "decision_table.tsv main code1_rate_control_default",
      dm$code1_rate_control_default),
  rng("history differ count per primary cell",
      "decision_table.tsv main history_differ", dm$history_differ),
  rng("M3 residual part, median per cell, KARST default, A1-A3, 5 time points",
      "summaries.tsv M3 m3_residual karst_default",
      m3r$median[m3r$method == "karst_default"]),
  rng("M3 residual part, median per cell, driver known, A1-A3, 5 time points",
      "summaries.tsv M3 m3_residual karst_known",
      m3r$median[m3r$method == "karst_known"]),
  rng("M3 trend part, median per cell, KARST default, A1-A3, 5 time points",
      "summaries.tsv M3 m3_trend karst_default",
      m3t$median[m3t$method == "karst_default"]),
  rng("alfak M1_all, median over landscapes per primary test (T16)",
      "T16 (computed here)", t16$alfak_M1_all_median),
  rng("alfak failed fits per primary cell",
      "decision_table.tsv main alfak_failed", dm$alfak_failed),
  rng("driver-part recovery, KARST default vs control, timing b, A2-A3, main T50/T85/Tfin",
      "summaries.tsv secondary: paired driver-part recovery",
      dpr$median[dpr$timing == "b" & dpr$arm %in% c("A2", "A3") &
                   dpr$depth_label == "main" &
                   dpr$timepoint_label %in% c("T50", "T85", "Tfin")]),
  rng("driver-part recovery, KARST default vs control, timing a, A1-A3, all 5 columns",
      "summaries.tsv secondary: paired driver-part recovery",
      dpr$median[dpr$timing == "a"]),
  rng("M5 abs_fav_error_c1 at main T50, KARST default, A1-A3",
      "summaries.tsv M5 abs_fav_error_c1 rates karst_default",
      m5t50$median[m5t50$rates %in% "karst_default"]),
  rng("M5 abs_fav_error_c1 at main T50, equal rates, A1-A3",
      "summaries.tsv M5 abs_fav_error_c1 rates equal",
      m5t50$median[m5t50$rates %in% "equal"]),
  rng("M5 abs_fav_error_c1 at main T50, truth, A1-A3",
      "summaries.tsv M5 abs_fav_error_c1 rates truth",
      m5t50$median[m5t50$rates %in% "truth"]),
  rng("sens1pct KARST default M1_all median, timing a tests",
      "sens1pct/decision_table.tsv main def_all_median",
      ds_m$def_all_median[ds_m$timing == "a"])
)
# counts of signs quoted in the prose
sgn <- function(what, source, x) {
  data.frame(what = what, source = source, n_cells = sum(!is.na(x)),
             n_negative = sum(x < 0, na.rm = TRUE),
             n_positive = sum(x > 0, na.rm = TRUE), stringsAsFactors = FALSE)
}
q <- function(quant, extra = NULL) {
  x <- summ[summ$quantity == quant & summ$arm %in% c("A1", "A2", "A3"), ]
  if (!is.null(extra)) x <- x[extra(x), ]
  x$median
}
t20b <- rbind(
  sgn("M2 edge_sign_accuracy alfak - KARST default, d1, A1-A3, 30 cells",
      "summaries.tsv",
      q("M2 edge_sign_accuracy: alfak - KARST default",
        function(x) x$stratum %in% "d1")),
  sgn("M4 edge_rmse_rel_zero alfak - KARST default, A1-A3, 30 cells",
      "summaries.tsv",
      q("M4 edge_rmse_rel_zero: alfak - KARST default (driver data sets)")),
  sgn("M4 spearman_d1 alfak - KARST default, A1-A3, 30 cells",
      "summaries.tsv",
      q("M4 spearman_d1: alfak - KARST default (driver data sets)")),
  sgn("M1_all driver known - default, A1-A3, 30 cells",
      "summaries.tsv",
      q("M1 paired difference driver known - KARST default",
        function(x) x$version %in% "all"))
)
wr(t20b, "T20b_sign_counts_in_prose.tsv")
wr(t20, "T20_ranges_in_prose.tsv")

cat("done\n")
