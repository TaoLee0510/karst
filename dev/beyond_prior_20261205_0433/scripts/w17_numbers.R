# Numbers of the step-1 report (brief W1.7, beyond-prior study). Written by W1.7 (claude-opus-5-5).
#
#   Rscript scripts/w17_numbers.R [tables_dir] [out_dir]
#
# Reads only the TSV tables of this run:
#   <study>/results/step1/analysis/all/*.tsv   (the tables of record; default tables_dir)
#   <study>/results/step1/actual/*_summary.tsv, identity_checks_rows.tsv   (actual use, identity checks)
# and writes TSV tables to <study>/report/tables/ (default out_dir). Every number of REPORT_step1.md that is
# not a cell of a table of results/ is a cell of one of these tables.
#
# Where a per-landscape value or a split not stored in the tables is needed (per-landscape values beside the
# pooled medians; B7 by absent-t1 class), it is recomputed from values.tsv, fits.tsv and datasets.tsv with the
# analysis' own helpers (R/bp_measures.R, R/bp_analyse.R: sourced, not edited), and each recomputed median is
# checked against the table of record where the table has the same statistic (check_*.tsv). Nothing here
# changes a table of results/.

file_arg <- grep("^--file=", commandArgs(FALSE), value = TRUE)
here <- if (length(file_arg)) dirname(normalizePath(sub("^--file=", "", file_arg[1L]))) else getwd()
study <- normalizePath(file.path(here, ".."))
args <- commandArgs(TRUE)
tdir <- if (length(args) >= 1L) args[[1L]] else file.path(study, "results", "step1", "analysis", "all")
odir <- if (length(args) >= 2L) args[[2L]] else file.path(study, "report", "tables")
adir <- file.path(study, "results", "step1", "actual")
dir.create(odir, recursive = TRUE, showWarnings = FALSE)
source(file.path(study, "R", "bp_measures.R"))
source(file.path(study, "R", "bp_analyse.R"))

rd <- function(name, dir = tdir) {
  x <- utils::read.delim(file.path(dir, paste0(name, ".tsv")), stringsAsFactors = FALSE, check.names = FALSE)
  if ("effect" %in% names(x)) x$effect <- as.character(x$effect)
  x
}
wr <- function(x, name) {
  utils::write.table(x, file.path(odir, paste0(name, ".tsv")), sep = "\t", quote = FALSE, row.names = FALSE, na = "NA")
  cat(sprintf("wrote %-34s %6d rows\n", paste0(name, ".tsv"), nrow(x)))
}
f3 <- function(x) ifelse(is.na(x), "NA", formatC(round(x, 3), format = "f", digits = 3))
fci <- function(m, lo, hi) ifelse(is.na(m), "NA", sprintf("%s [%s, %s]", f3(m), f3(lo), f3(hi)))

att <- rd("attribution"); inter <- rd("interaction"); info <- rd("datasets"); fits <- rd("fits")
vals <- rd("values")
cand <- rd("step3_candidates"); ctx <- rd("step3_criterion2"); places <- rd("step3_places"); verdict <- rd("step3_verdict")
candB <- rd("step3_candidates_PB_does_not_decide"); placesB <- rd("step3_places_PB_does_not_decide")
h13 <- rd("h1_h3"); h4 <- rd("h4_scales"); health <- rd("fit_health"); hcls <- rd("fit_health_b7b_by_absent_class")
ident <- rd("fit_health_identity"); platform <- rd("platform"); checks <- rd("checks")
idx <- bp_value_index(vals)
cidx <- bp_conv_index(fits)

# ---- 01 verdict and best candidate per place and timing --------------------------------------
v <- merge(verdict, places, by = "place", all = TRUE)
v$best <- fci(v$best_gain, v$best_ci_low, v$best_ci_high)
wr(v[, c("place", "pass.x", "timings", "outcome", "tests", "timing", "pass.y", "n_candidates", "n_c1", "n_pass",
         "best_label", "best_comparator", "best_measure", "best", "best_c2", "note")], "t01_verdict_places")

# ---- 02 candidates (criteria 1 and 2) ---------------------------------------------------------
c2 <- cand
c2$gain_ci <- fci(c2$gain, c2$ci_low, c2$ci_high)
wr(c2[, c("place", "label", "comparator", "measure", "timing", "test", "n_landscapes", "n_both_effects", "gain_ci",
          "c1_status", "c1_borderline", "c2_status", "pass", "c2_contexts")], "t02_candidates")
# counts per place and timing
cc <- aggregate(cbind(rows = 1, c1_pass = c1_status == "pass", pass = pass %in% TRUE) ~ place + timing, data = cand, FUN = sum)
wr(cc[order(cc$timing, cc$place), ], "t02b_candidate_counts")

# ---- 03 criterion-2 contexts ---------------------------------------------------------------------
x <- ctx
x$gain_ci <- fci(x$median, x$ci_low, x$ci_high)
x$c1_of_candidate <- cand$c1_status[match(paste(x$place, x$label, x$measure, x$timing),
                                          paste(cand$place, cand$label, cand$measure, cand$timing))]
wr(x[, c("place", "label", "measure", "timing", "context", "with", "without", "n_landscapes", "gain_ci", "status",
         "borderline", "c1_of_candidate")], "t03_criterion2")
# contexts of candidates that met criterion 1: counts of statuses
y <- x[x$c1_of_candidate %in% "pass", ]
wr(as.data.frame(table(place = y$place, timing = y$timing, status = y$status), stringsAsFactors = FALSE), "t03b_c2_status_counts_c1_candidates")

# ---- 04 attribution, TB-D, P-A, pooled x1.3 + x2 ----------------------------------------------
pa <- att[att$analysis == "main" & att$set == "TB-D" & att$subset == "all" & att$test %in% "P-A" &
            att$effect %in% "pooled_1.3_2" & att$measure %in% c("major_recovery", "driver_part_all", "m1_all"), ]
key <- unique(pa[, c("label", "label_meaning", "place", "measure", "timing")])
getc <- function(lab, ms, tm, comp, stat) {
  r <- pa[pa$label == lab & pa$measure == ms & pa$timing == tm & pa$statistic == stat &
            (if (is.na(comp)) is.na(pa$comparator) else pa$comparator %in% comp), ]
  if (!nrow(r)) return(c(NA, NA, NA, NA, NA, NA))
  c(r$median[1], r$ci_low[1], r$ci_high[1], r$n_landscapes[1], r$n_both_effects[1], r$status[1])
}
rows <- lapply(seq_len(nrow(key)), function(i) {
  k <- key[i, ]
  l <- getc(k$label, k$measure, k$timing, NA, "level")
  g0 <- getc(k$label, k$measure, k$timing, "A0", "paired_difference")
  g1 <- getc(k$label, k$measure, k$timing, "A1", "paired_difference")
  data.frame(k, level = fci(as.numeric(l[1]), as.numeric(l[2]), as.numeric(l[3])),
             vs_A0 = fci(as.numeric(g0[1]), as.numeric(g0[2]), as.numeric(g0[3])),
             vs_A1 = fci(as.numeric(g1[1]), as.numeric(g1[2]), as.numeric(g1[3])),
             n_landscapes = l[4], n_both_effects = l[5], status = l[6], stringsAsFactors = FALSE)
})
t4 <- do.call(rbind, rows)
ord <- c("A0", "A1", sort(setdiff(unique(t4$label), c("A0", "A1"))))
t4 <- t4[order(t4$measure, t4$timing, match(t4$label, ord)), ]
wr(t4, "t04_attribution_TBD_PA_pooled")

# ---- 05 per-landscape values beside the pooled values (candidates of the rule) -------------------
cell_rows <- function(set, timing, effects, test = "P-A", sub = NULL) {
  r <- info[info$set == set & !is.na(info$test) & info$test == test & info$timing == timing &
              as.character(info$effect) %in% effects, , drop = FALSE]
  if (!is.null(sub)) r <- r[r$absent_t1_class %in% sub, , drop = FALSE]
  r
}
pool_eff <- c("1.3", "2")
land_vals <- function(rows, with, without, measure, code0 = FALSE) {
  x <- bp_paired(idx, cidx, rows$dataset_id, with, without, measure, "diff", code0)
  bp_landscape_values(rows, x, pooled = TRUE)
}
pl <- list(); chk <- list()
for (i in seq_len(nrow(cand))) {
  k <- cand[i, ]
  if (!(k$label %in% names(idx))) next
  rows_c <- cell_rows("TB-D", k$timing, pool_eff)
  lv <- land_vals(rows_c, k$label, k$comparator, k$measure)
  if (!length(lv)) next
  pl[[length(pl) + 1L]] <- data.frame(place = k$place, label = k$label, comparator = k$comparator, measure = k$measure,
                                      timing = k$timing, landscape = names(lv), value = unname(lv), stringsAsFactors = FALSE)
  chk[[length(chk) + 1L]] <- data.frame(place = k$place, label = k$label, measure = k$measure, timing = k$timing,
                                        median_recomputed = stats::median(lv, na.rm = TRUE), median_table = k$gain,
                                        n_recomputed = sum(!is.na(lv)), n_table = k$n_landscapes, stringsAsFactors = FALSE)
}
pl <- do.call(rbind, pl); chk <- do.call(rbind, chk)
chk$equal <- ((is.na(chk$median_recomputed) & is.na(chk$median_table)) |
                (abs(chk$median_recomputed - chk$median_table) < 1e-12)) & chk$n_recomputed == chk$n_table
chk$equal[is.na(chk$equal)] <- FALSE
wr(pl, "t05_per_landscape_candidates")
wr(chk, "check_t05_medians_vs_step3_candidates")
# wide form for the rows the verdict rests on
pick <- list(c("A1", "A0", "driver_part_all"), c("A1", "A0", "m1_all"), c("A1", "A0", "major_recovery"),
             c("B7b@A0", "A0", "major_recovery"), c("B7b@A0", "A0", "driver_part_all"),
             c("B7@A0", "A0", "major_recovery"), c("B4_free@A0", "A0", "major_recovery"))
wide <- list()
for (p in pick) for (tm in c("a", "b")) {
  s <- pl[pl$label == p[1] & pl$comparator == p[2] & pl$measure == p[3] & pl$timing == tm, ]
  if (!nrow(s)) next
  wide[[length(wide) + 1L]] <- data.frame(comparison = paste0(p[1], " - ", p[2]), measure = p[3], timing = tm,
                                          t(stats::setNames(f3(s$value), s$landscape)), check.names = FALSE,
                                          stringsAsFactors = FALSE)
}
allL <- sort(unique(unlist(lapply(wide, names))))
allL <- allL[grepl("^drv_", allL)]
wide <- do.call(rbind, lapply(wide, function(w) { for (l in setdiff(allL, names(w))) w[[l]] <- "-"; w[, c("comparison", "measure", "timing", allL)] }))
names(wide) <- sub("^drv_", "", names(wide))
wr(wide, "t05b_per_landscape_key_rows")
# landscapes below / above thresholds for the key rows
cnt <- aggregate(value ~ label + comparator + measure + timing, data = pl,
                 FUN = function(z) c(n = sum(!is.na(z)), above_0 = sum(z > 0, na.rm = TRUE), at_least_0.10 = sum(z >= 0.10, na.rm = TRUE),
                                     min = min(z, na.rm = TRUE), max = max(z, na.rm = TRUE)))
cnt <- do.call(data.frame, cnt); names(cnt) <- sub("^value\\.", "", names(cnt))
cnt$min <- f3(cnt$min); cnt$max <- f3(cnt$max)
wr(cnt, "t05c_per_landscape_counts")
# per-landscape values of every criterion-2 context that was run, checked against step3_criterion2
plc <- list(); chkc <- list()
for (i in seq_len(nrow(ctx))) {
  k <- ctx[i, ]
  if (k$status == "not run") next
  rows_c <- cell_rows("TB-D", k$timing, pool_eff)
  lv <- land_vals(rows_c, k$with, k$without, k$measure)
  plc[[length(plc) + 1L]] <- data.frame(place = k$place, label = k$label, measure = k$measure, timing = k$timing, context = k$context,
                                        with = k$with, without = k$without, landscape = names(lv), value = unname(lv), stringsAsFactors = FALSE)
  chkc[[length(chkc) + 1L]] <- data.frame(place = k$place, label = k$label, measure = k$measure, timing = k$timing, context = k$context,
                                          median_recomputed = stats::median(lv, na.rm = TRUE), median_table = k$median, stringsAsFactors = FALSE)
}
plc <- do.call(rbind, plc); chkc <- do.call(rbind, chkc)
chkc$equal <- abs(chkc$median_recomputed - chkc$median_table) < 1e-12
wr(plc, "t05d_per_landscape_criterion2_contexts")
wr(chkc, "check_t05d_contexts_vs_step3_criterion2")

# ---- 06 fit health: counts per set and label ------------------------------------------------------
fp <- fits[fits$kind != "e1", ]
fp$set <- info$set[match(fp$dataset_id, info$dataset_id)]
fp$role <- info$role[match(fp$dataset_id, info$dataset_id)]
fp$timing <- info$timing[match(fp$dataset_id, info$dataset_id)]
tot <- data.frame(what = c("fit records expected (tasks)", "fit records available", "failed fits", "scored fits",
                           "code-1 fits (scored)", "code-1 share (scored)", "fits with tied candidate histories",
                           "sum of fit seconds (hours)", "E1 prediction records (extra labels, no fit)",
                           "data sets TB-D", "data sets TB-D drivers", "data sets TB-D controls",
                           "data sets TB-D drivers in P-A", "data sets TB-D drivers in P-B", "data sets TB-O", "data sets G1",
                           "landscapes TB-D timing a", "landscapes TB-D timing b", "landscapes TB-O"),
                  value = c(nrow(fp), sum(fp$available), sum(fp$failed), sum(fp$available & !fp$failed),
                            sum(fp$code1 %in% TRUE & !fp$failed), mean(fp$code1[!fp$failed] %in% TRUE),
                            sum(fp$history_tied %in% TRUE), sum(fp$seconds, na.rm = TRUE) / 3600,
                            sum(fits$kind == "e1"),
                            sum(info$set == "TB-D"), sum(info$set == "TB-D" & info$role == "driver"),
                            sum(info$set == "TB-D" & info$role == "control"),
                            sum(info$set == "TB-D" & info$test %in% "P-A"), sum(info$set == "TB-D" & info$test %in% "P-B"),
                            sum(info$set == "TB-O"), sum(info$set == "G1"),
                            length(unique(info$landscape_id[info$set == "TB-D" & info$timing %in% "a"])),
                            length(unique(info$landscape_id[info$set == "TB-D" & info$timing %in% "b"])),
                            length(unique(info$landscape_id[info$set == "TB-O"]))))
wr(tot, "t06_fit_totals")
per <- aggregate(cbind(fits = 1, failed = failed, code1 = code1 %in% TRUE & !failed, tied = history_tied %in% TRUE) ~ set + label,
                 data = fp, FUN = sum)
per$code1_share <- round(per$code1 / (per$fits - per$failed), 4)
med <- aggregate(seconds ~ set + label, data = fp, FUN = stats::median)
per$median_seconds <- round(med$seconds[match(paste(per$set, per$label), paste(med$set, med$label))], 1)
wr(per[order(per$set, per$label), ], "t06b_fit_health_by_set_label")
fl <- fp[fp$failed, c("dataset_id", "label", "fail_reason", "convergence", "seconds", "set", "timing")]
fl$cell <- paste(info$timing, info$effect, info$test)[match(fl$dataset_id, info$dataset_id)]
wr(fl, "t06c_failed_fits")
# code-1 share per set and role, A0 and A1 (by timing)
cr <- aggregate(cbind(fits = 1, code1 = code1 %in% TRUE & !failed) ~ set + role + timing + label,
                data = fp[fp$label %in% c("A0", "A1"), ], FUN = sum)
cr$code1_share <- round(cr$code1 / cr$fits, 4)
wr(cr, "t06d_code1_A0_A1_by_role_timing")
# history switches against the base label (TB-D), per label
hs <- health[health$set == "TB-D", ]
hs2 <- aggregate(cbind(history_pairs, switches = round(history_switch_share * history_pairs), history_tied_left_out) ~ label,
                 data = transform(hs, history_switch_share = ifelse(is.na(history_switch_share), 0, history_switch_share)), FUN = sum)
hs2$switch_share <- round(hs2$switches / hs2$history_pairs, 4)
wr(hs2, "t06e_history_switches_TBD")

# ---- 07 B7b and X1-X3 by absent-t1 class ----------------------------------------------------------
hc <- hcls[hcls$set == "TB-D", ]
hc$n_code1 <- round(hc$code1_share * (hc$n_fits - hc$n_failed))
hc$code1_share <- round(hc$code1_share, 4)
wr(hc, "t07_fit_health_by_absent_class_TBD")
dc <- as.data.frame(table(role = info$role[info$set == "TB-D"], timing = info$timing[info$set == "TB-D"],
                          absent_t1_class = info$absent_t1_class[info$set == "TB-D"]), stringsAsFactors = FALSE)
wr(dc, "t07b_TBD_datasets_by_absent_class")
dcp <- as.data.frame(table(timing = info$timing[info$set == "TB-D" & info$test %in% "P-A"],
                           absent_t1_class = info$absent_t1_class[info$set == "TB-D" & info$test %in% "P-A"]), stringsAsFactors = FALSE)
wr(dcp, "t07c_TBD_PA_datasets_by_absent_class")
dct <- aggregate(Freq ~ absent_t1_class + timing, data = dc, FUN = sum)
dct <- rbind(dct, transform(aggregate(Freq ~ absent_t1_class, data = dc, FUN = sum), timing = "all")[, c("absent_t1_class", "timing", "Freq")])
dct <- rbind(dct, transform(aggregate(Freq ~ absent_t1_class + role, data = dc, FUN = sum), timing = paste("all,", role))[, c("absent_t1_class", "timing", "Freq")])
wr(dct, "t07d_TBD_datasets_by_absent_class_totals")

# ---- 08 B7 vs B7b by absent-t1 class (B7 is not split in the tables: recomputed) ------------------
cls <- c("0%", "1-9%", "10-39%", ">=40%")
b7 <- list(); b7chk <- list()
for (tm in c("a", "b")) for (cl in cls) for (ms in c("major_recovery", "driver_part_all")) {
  rows_c <- cell_rows("TB-D", tm, pool_eff, sub = cl)
  if (!nrow(rows_c)) next
  cell <- list(rows = rows_c, pooled = TRUE)
  for (cmp in list(c("B7@A0", "A0"), c("B7b@A0", "A0"), c("B7@A1", "A1"), c("B7b@A1", "A1"), c("X1", "A1"))) {
    x <- bp_paired(idx, cidx, rows_c$dataset_id, cmp[1], cmp[2], ms, "diff")
    st <- bp_cell_stat(cell, x)
    b7[[length(b7) + 1L]] <- data.frame(timing = tm, absent_t1_class = cl, measure = ms, label = cmp[1], comparator = cmp[2],
                                        n_datasets = nrow(rows_c), n_landscapes = st$n_landscapes, gain_ci = fci(st$median, st$ci_low, st$ci_high),
                                        median = st$median, status = ifelse(st$enough, "ok", "not enough data"), stringsAsFactors = FALSE)
    if (cmp[1] %in% c("B7b@A0", "B7b@A1", "X1")) {
      r <- att[att$analysis == "main" & att$set == "TB-D" & att$subset == paste0("absent_t1_", cl) & att$label == cmp[1] &
                 att$comparator %in% cmp[2] & att$measure == ms & att$timing == tm & att$effect == "pooled_1.3_2" & att$test == "P-A", ]
      b7chk[[length(b7chk) + 1L]] <- data.frame(timing = tm, cls = cl, measure = ms, label = cmp[1],
                                                recomputed = st$median, lo = st$ci_low, hi = st$ci_high,
                                                table = if (nrow(r)) r$median[1] else NA, table_lo = if (nrow(r)) r$ci_low[1] else NA,
                                                table_hi = if (nrow(r)) r$ci_high[1] else NA, stringsAsFactors = FALSE)
    }
  }
}
b7 <- do.call(rbind, b7); b7chk <- do.call(rbind, b7chk)
b7chk$equal <- mapply(function(a, b) isTRUE(all.equal(a, b, tolerance = 1e-12)) || (is.na(a) && is.na(b)), b7chk$recomputed, b7chk$table) &
  mapply(function(a, b) isTRUE(all.equal(a, b, tolerance = 1e-12)) || (is.na(a) && is.na(b)), b7chk$lo, b7chk$table_lo)
wr(b7, "t08_B7_vs_B7b_by_absent_class")
wr(b7chk, "check_t08_B7b_class_vs_attribution")

# ---- 09 interaction (P1 and the other keys), TB-D, P-A, pooled ------------------------------------
it <- inter[inter$analysis == "main" & inter$set == "TB-D" & inter$test %in% "P-A" & inter$effect %in% "pooled_1.3_2" &
              inter$measure %in% c("major_recovery", "driver_part_all"), ]
it$interaction <- fci(it$median, it$ci_low, it$ci_high)
it$gain_A0 <- fci(it$gain_on_A0, it$gain_on_A0_ci_low, it$gain_on_A0_ci_high)
it$gain_A1 <- fci(it$gain_on_A1, it$gain_on_A1_ci_low, it$gain_on_A1_ci_high)
wr(it[, c("key", "place", "in_plan_table", "measure", "timing", "n_landscapes", "n_both_effects", "gain_A0", "gain_A1", "interaction", "status")],
   "t09_interaction_TBD_PA_pooled")

# ---- 10 inflation ------------------------------------------------------------------------------
infl_ms <- c("inflation_primary", "inflation_fav_majors", "inflation_risers", "inflation_risers_favoured")
il <- att[att$analysis == "main" & att$set == "TB-D" & att$subset == "all" & att$test %in% "P-A" & att$measure %in% infl_ms, ]
il$value_ci <- fci(il$median, il$ci_low, il$ci_high)
wr(il[il$statistic == "level", c("label", "measure", "timing", "effect", "n_landscapes", "value_ci", "status")], "t10_inflation_levels_TBD_PA")
wr(il[il$statistic == "paired_difference", c("label", "comparator", "measure", "timing", "effect", "n_landscapes", "value_ci", "status")],
   "t10b_inflation_paired_TBD_PA")
# data sets with inflation above 0 (per data set values; driver data sets of P-A)
dd <- info[info$set == "TB-D" & info$test %in% "P-A", ]
ic <- list()
for (lab in c("A0", "A1", "B7@A0", "B7b@A0", "B7@A1", "B7b@A1", "B4_free@A0", "B4_free@A1")) for (ms in infl_ms) for (tm in c("a", "b")) for (ef in c("1.1", "1.3", "2")) {
  r <- dd[dd$timing == tm & as.character(dd$effect) == ef, ]
  z <- bp_get(idx, r$dataset_id, lab, ms)
  ic[[length(ic) + 1L]] <- data.frame(label = lab, measure = ms, timing = tm, effect = ef, n_datasets = nrow(r),
                                      n_with_value = sum(is.finite(z)), n_above_0 = sum(z > 0, na.rm = TRUE),
                                      median_over_datasets = stats::median(z, na.rm = TRUE), stringsAsFactors = FALSE)
}
ic <- do.call(rbind, ic)
wr(ic, "t10c_inflation_datasets_above_0")
ict <- aggregate(cbind(n_datasets, n_with_value, n_above_0) ~ label + measure + timing, data = ic, FUN = sum)
wr(ict[order(ict$measure, ict$timing, ict$label), ], "t10d_inflation_datasets_above_0_by_timing")

# ---- 11 controls and TB-O ------------------------------------------------------------------------
sm <- c("rmse_d0", "rmse_d1", "rmse_d2", "spearman_d0", "edge_sign_accuracy_d1", "coverage95_d0")
ct <- att[att$analysis == "main" & att$subset == "all" &
            ((att$set == "TB-D controls" & att$timing %in% c("a", "b", "all")) |
               (att$set == "TB-O" & att$test %in% c("pooled_core", "pooled_stress", "short_500_700_30d", "short_500_700_60d"))) &
            att$comparator %in% "A0" & att$measure %in% sm & att$statistic %in% c("ratio", "paired_difference"), ]
ct$cell <- ifelse(ct$set == "TB-O", ct$test, paste("controls", ct$timing))
ct$value_ci <- fci(ct$median, ct$ci_low, ct$ci_high)
wr(ct[, c("set", "cell", "label", "measure", "statistic", "n_landscapes", "value_ci", "status")], "t11_controls_TBO_vs_A0")
# levels of A0 on controls and TB-O
cl0 <- att[att$analysis == "main" & att$subset == "all" & att$label == "A0" & att$statistic == "level" &
             ((att$set == "TB-D controls") | (att$set == "TB-O" & att$test %in% c("pooled_core", "pooled_stress"))) &
             att$measure %in% c("rmse_rel_zero_d0", "rmse_rel_zero_d1", "rmse_rel_zero_d2", "spearman_d0", "edge_sign_accuracy_d1", "coverage95_d0"), ]
cl0$value_ci <- fci(cl0$median, cl0$ci_low, cl0$ci_high)
wr(cl0[, c("set", "timing", "test", "measure", "n_landscapes", "value_ci")], "t11b_A0_levels_controls_TBO")
# summary: worst RMSE ratio per variant and cell
rr <- ct[ct$statistic == "ratio", ]
ws <- aggregate(median ~ set + cell + label, data = rr, FUN = max)
names(ws)[4] <- "max_median_rmse_ratio_d0_d2"
ws$max_median_rmse_ratio_d0_d2 <- f3(ws$max_median_rmse_ratio_d0_d2)
wr(ws, "t11c_max_rmse_ratio")

# ---- 12 per cell (x1.1, x1.3, x2), outside the rule ----------------------------------------------
labs_rule <- unique(cand$label)
pc <- att[att$analysis == "main" & att$set == "TB-D" & att$subset == "all" & att$test %in% "P-A" &
            att$effect %in% c("1.1", "1.3", "2", "pooled_1.3_2") & att$statistic == "paired_difference" &
            att$measure %in% c("major_recovery", "driver_part_all", "m1_all") &
            paste(att$label, att$comparator) %in% unique(paste(cand$label, cand$comparator)), ]
pc$gain_ci <- fci(pc$median, pc$ci_low, pc$ci_high)
pcw <- stats::reshape(pc[, c("label", "comparator", "measure", "timing", "effect", "gain_ci")], idvar = c("label", "comparator", "measure", "timing"),
                      timevar = "effect", direction = "wide")
pcw <- pcw[!(pcw$measure == "m1_all" & pcw$label != "A1"), ]
wr(pcw[order(pcw$measure, pcw$timing, pcw$label), ], "t12_per_cell_candidates")
# levels of A0 and A1 per cell
lv <- att[att$analysis == "main" & att$set == "TB-D" & att$subset == "all" & att$test %in% c("P-A", "P-B") & att$statistic == "level" &
            att$label %in% c("A0", "A1", "B7b@A0", "X3") & att$measure %in% c("major_recovery", "driver_part_all", "m1_all"), ]
lv$value_ci <- fci(lv$median, lv$ci_low, lv$ci_high)
wr(lv[, c("label", "measure", "timing", "effect", "test", "n_landscapes", "value_ci", "status")], "t12b_levels_per_cell")

# ---- 13 P-B beside the rule ---------------------------------------------------------------------
pb <- placesB; pb$best <- fci(pb$best_gain, pb$best_ci_low, pb$best_ci_high)
wr(pb[, c("place", "timing", "n_candidates", "n_c1", "n_pass", "pass", "best_label", "best_measure", "best", "note", "decides")], "t13_places_PB")

# ---- 14 code-0 sensitivity of the candidates ------------------------------------------------------
c0 <- att[att$analysis == "code0" & att$set == "TB-D" & att$subset == "all" & att$test %in% "P-A" & att$effect %in% "pooled_1.3_2" &
            att$statistic == "paired_difference" & att$measure %in% c("major_recovery", "driver_part_all", "m1_all") &
            paste(att$label, att$comparator) %in% unique(paste(cand$label, cand$comparator)), ]
c0$code0 <- fci(c0$median, c0$ci_low, c0$ci_high)
c0$all_fits <- c2$gain_ci[match(paste(c0$label, c0$measure, c0$timing), paste(c2$label, c2$measure, c2$timing))]
c0$c1_all_fits <- c2$c1_status[match(paste(c0$label, c0$measure, c0$timing), paste(c2$label, c2$measure, c2$timing))]
c0$code0_meets_0.10_and_ci <- ifelse(is.na(c0$median), NA, c0$median >= 0.10 - 1e-9 & c0$ci_low > 0 & c0$n_landscapes >= 10)
c0 <- c0[!(c0$measure == "m1_all" & c0$label != "A1"), ]
wr(c0[, c("label", "comparator", "measure", "timing", "n_landscapes", "n_pairs", "all_fits", "c1_all_fits", "code0", "code0_meets_0.10_and_ci", "status", "note")],
   "t14_code0_candidates")
# criterion-2 contexts on code-0 pairs for the passing candidates (recomputed with the same helpers)
pass_c <- cand[cand$pass %in% TRUE, ]
c0ctx <- list()
for (i in seq_len(nrow(pass_c))) {
  k <- pass_c[i, ]
  cx <- ctx[ctx$place == k$place & ctx$label == k$label & ctx$measure == k$measure & ctx$timing == k$timing & ctx$status != "not run", ]
  rows_c <- cell_rows("TB-D", k$timing, pool_eff)
  cell <- list(rows = rows_c, pooled = TRUE)
  for (j in seq_len(nrow(cx))) {
    x <- bp_paired(idx, cidx, rows_c$dataset_id, cx$with[j], cx$without[j], k$measure, "diff", code0 = TRUE)
    st <- bp_cell_stat(cell, x)
    xa <- bp_paired(idx, cidx, rows_c$dataset_id, cx$with[j], cx$without[j], k$measure, "diff", code0 = FALSE)
    sa <- bp_cell_stat(cell, xa)
    sel <- any(grepl("B7b|^X", c(cx$with[j], cx$without[j])))
    c0ctx[[length(c0ctx) + 1L]] <- data.frame(place = k$place, label = k$label, measure = k$measure, timing = k$timing, context = cx$context[j],
                                              all_fits_recomputed = fci(sa$median, sa$ci_low, sa$ci_high), all_fits_table = fci(cx$median[j], cx$ci_low[j], cx$ci_high[j]),
                                              code0 = fci(st$median, st$ci_low, st$ci_high), code0_n = st$n_landscapes,
                                              code0_status = ifelse(!st$enough, "not enough data", ifelse(st$median < 0.05 - 1e-9 | st$ci_low <= 0, "explained away", "holds")),
                                              note = ifelse(sel, "selected subset (drops absent-riser data sets)", ""), stringsAsFactors = FALSE)
  }
}
c0ctx <- do.call(rbind, c0ctx)
c0ctx$recomputed_equals_table <- c0ctx$all_fits_recomputed == c0ctx$all_fits_table
# code-0 values against the attribution table's own code-0 rows, where it has the same comparison
c0ctx$with <- ctx$with[match(paste(c0ctx$place, c0ctx$label, c0ctx$measure, c0ctx$timing, c0ctx$context), paste(ctx$place, ctx$label, ctx$measure, ctx$timing, ctx$context))]
c0ctx$without <- ctx$without[match(paste(c0ctx$place, c0ctx$label, c0ctx$measure, c0ctx$timing, c0ctx$context), paste(ctx$place, ctx$label, ctx$measure, ctx$timing, ctx$context))]
a0 <- att[att$analysis == "code0" & att$set == "TB-D" & att$subset == "all" & att$test %in% "P-A" & att$effect %in% "pooled_1.3_2" &
            att$statistic == "paired_difference", ]
m <- match(paste(c0ctx$with, c0ctx$without, c0ctx$measure, c0ctx$timing), paste(a0$label, a0$comparator, a0$measure, a0$timing))
c0ctx$code0_attribution_table <- ifelse(is.na(m), "no such row", fci(a0$median[m], a0$ci_low[m], a0$ci_high[m]))
c0ctx$code0_equals_attribution <- ifelse(is.na(m), NA, c0ctx$code0 == c0ctx$code0_attribution_table)
wr(c0ctx, "t14b_code0_criterion2_contexts_exploratory")

# ---- 15 G1 against its TB-D source ----------------------------------------------------------------
g <- att[att$analysis == "main" & att$set %in% c("G1 - TB-D source", "G1", "TB-D") & att$subset == "all" & att$test %in% "P-A" &
           att$effect %in% "pooled_1.3_2" & att$measure %in% c("major_recovery", "driver_part_all", "inflation_primary") &
           ((att$set == "G1 - TB-D source") | (att$statistic == "level" & att$label %in% c("A0", "A1", "G1:A0", "G1:A1"))), ]
g$value_ci <- fci(g$median, g$ci_low, g$ci_high)
wr(g[, c("set", "label", "comparator", "statistic", "measure", "timing", "n_landscapes", "value_ci", "status")], "t15_G1_vs_source")
gc <- att[att$analysis == "main" & att$set %in% c("G1 - TB-D source, controls") & att$subset == "all", ]
gc$value_ci <- fci(gc$median, gc$ci_low, gc$ci_high)
wr(gc[, c("set", "label", "comparator", "statistic", "measure", "timing", "n_landscapes", "value_ci", "status")], "t15b_G1_vs_source_controls")

# ---- 16 H1-H4 ------------------------------------------------------------------------------------
hh <- aggregate(cbind(rows = 1, default_within_0.02 = default_within_0.02 %in% TRUE) ~ family + I(sub(" .*", "", group)), data = h13, FUN = sum)
names(hh)[2] <- "set"
wr(hh, "t16_H1_H3_within_002_counts")
wr(h13[!(h13$default_within_0.02 %in% TRUE), ], "t16b_H1_H3_default_not_within_002")
h4a <- h4[h4$scale == "any", ]
h4a$n_at_bound <- round(h4a$share_at_bound * h4a$n_fits)
wr(h4a[, c("set", "label", "n_fits", "n_at_bound", "share_at_bound")], "t16c_H4_any_scale_at_bound")
h4s <- h4[h4$scale != "any" & h4$label %in% c("A0", "A1") & h4$share_at_bound > 0, ]
wr(h4s, "t16d_H4_A0_A1_by_scale_nonzero")

# ---- 17 E1, subsets of B4b and F1 ----------------------------------------------------------------
sb <- att[att$analysis == "main" & att$set == "TB-D" & att$test %in% "P-A" & att$effect %in% "pooled_1.3_2" & att$statistic == "paired_difference" &
            att$measure %in% c("major_recovery", "driver_part_all") &
            ((att$label %in% c("B4_balance@A0", "B4_balance@A1", "F1@A0", "F1@A1") & att$comparator == sub("^.*@", "", att$label)) |
               (att$label %in% c("E1@A0", "E1@A1", "E3@A0", "E3@A1") & att$comparator == sub("^.*@", "", att$label))), ]
sb$gain_ci <- fci(sb$median, sb$ci_low, sb$ci_high)
wr(sb[order(sb$label, sb$measure, sb$timing, sb$subset), c("label", "comparator", "subset", "measure", "timing", "n_landscapes", "gain_ci", "status")],
   "t17_subsets_B4b_F1_E")
dsub <- data.frame(what = c("TB-D data sets with a major unseen at t0 (A0 fit)", "TB-D data sets without", "TB-D data sets with one major (A0 fit)",
                            "TB-D data sets with two or more majors", "TB-O data sets with a major unseen at t0",
                            "TB-D driver data sets with one major", "TB-D control data sets with one major"),
                   n = c(sum(info$set == "TB-D" & info$major_unseen_t0 %in% TRUE), sum(info$set == "TB-D" & info$major_unseen_t0 %in% FALSE),
                         sum(info$set == "TB-D" & info$n_major == 1), sum(info$set == "TB-D" & info$n_major >= 2),
                         sum(info$set == "TB-O" & info$major_unseen_t0 %in% TRUE),
                         sum(info$set == "TB-D" & info$n_major == 1 & info$role == "driver"),
                         sum(info$set == "TB-D" & info$n_major == 1 & info$role == "control")))
wr(dsub, "t17b_subset_sizes")
f1c <- att[att$analysis == "main" & att$set == "TB-D controls" & att$label == "F1@A0" & att$comparator %in% "A0" & att$timing == "all" &
             att$measure %in% c("rmse_d0", "rmse_d1", "rmse_d2"), ]
f1c$value_ci <- fci(f1c$median, f1c$ci_low, f1c$ci_high)
wr(f1c[, c("set", "label", "subset", "measure", "statistic", "n_landscapes", "value_ci", "status")], "t17d_F1_controls_by_majors")
e1o <- att[att$analysis == "main" & att$label == "E1@A0" & att$comparator %in% "A0" & att$subset == "all" &
             ((att$set == "TB-D controls" & att$timing == "all") | (att$set == "TB-O" & att$test %in% c("pooled_core", "pooled_stress"))) &
             att$measure %in% c("rmse_d0", "rmse_d1", "rmse_d2", "spearman_d0", "coverage95_d0"), ]
e1o$value_ci <- fci(e1o$median, e1o$ci_low, e1o$ci_high)
wr(e1o[, c("set", "timing", "test", "measure", "statistic", "n_landscapes", "value_ci")], "t17c_E1_controls_TBO")

# ---- 17e B4 under "free" against B3 (W1.4a A11: B4_free against A0 mixes two changes) -------
b4 <- list()
for (tm in c("a", "b")) for (ms in c("major_recovery", "driver_part_all")) for (bs in c("A0", "A1")) {
  rows_c <- cell_rows("TB-D", tm, pool_eff)
  x <- bp_paired(idx, cidx, rows_c$dataset_id, paste0("B4_free@", bs), paste0("B3@", bs), ms, "diff")
  st <- bp_cell_stat(list(rows = rows_c, pooled = TRUE), x)
  b4[[length(b4) + 1L]] <- data.frame(comparison = paste0("B4_free@", bs, " - B3@", bs), measure = ms, timing = tm,
                                      n_landscapes = st$n_landscapes, gain_ci = fci(st$median, st$ci_low, st$ci_high), stringsAsFactors = FALSE)
}
wr(do.call(rbind, b4), "t17e_B4free_vs_B3_exploratory")

# ---- 19 dependence of the lower bounds on the draws (timing b, 15 landscapes; added 21:5x after W1.8 K1) ---
# With n landscapes all valued and n odd, a bootstrap draw's median is its ((n+1)/2)-th order statistic, so
# P(draw median <= x_(k)) = P(Binomial(n, k/n) >= (n+1)/2) (values taken as distinct). The exact 2.5% point is
# the smallest x_(k) with that probability >= 0.025. A row whose landscape values are all > 0 has a lower bound
# > 0 under any draws. Rows: every candidate (t05) and criterion-2 context (t05d) of timing b.
exact_rows <- function(d, key_cols, table_lo) {
  out <- list()
  for (g in split(d, d[, key_cols], drop = TRUE)) {
    v <- sort(g$value[is.finite(g$value)]); n <- length(v); nall <- nrow(g)
    if (!n) next
    pk <- if (n == nall && n %% 2 == 1) vapply(seq_len(n), function(k) stats::pbinom((n - 1) / 2, n, k / n, lower.tail = FALSE), numeric(1)) else rep(NA_real_, n)
    kstar <- if (all(is.na(pk))) NA_integer_ else which(pk >= 0.025)[1]
    r <- g[1, key_cols, drop = FALSE]
    r$n_landscapes <- n; r$median <- f3(stats::median(v))
    r$lowest_4th <- if (n >= 4) f3(v[4]) else NA; r$lowest_5th <- if (n >= 5) f3(v[5]) else NA
    r$p_median_le_4th <- if (!is.na(pk[4])) round(pk[4], 5) else NA
    r$exact_2.5pct_point <- if (is.na(kstar)) NA else f3(v[kstar])
    r$exact_order <- kstar
    r$all_values_above_0 <- all(v > 0)
    out[[length(out) + 1L]] <- r
  }
  x <- do.call(rbind, out)
  x
}
e1 <- exact_rows(pl[pl$timing == "b", ], c("place", "label", "comparator", "measure", "timing"))
e1 <- merge(e1, cand[cand$timing == "b", c("place", "label", "measure", "gain", "ci_low", "c1_status", "pass")], by = c("place", "label", "measure"))
e1$table_ci_low <- f3(e1$ci_low); e1$ci_low <- NULL; e1$gain <- NULL
e1$c1_with_exact_point <- ifelse(is.na(e1$exact_2.5pct_point), NA,
                                 as.numeric(e1$median) >= 0.10 - 1e-9 & as.numeric(e1$exact_2.5pct_point) > 0 & e1$n_landscapes >= 10)
wr(e1, "t19_timing_b_candidates_exact_bound")
e2 <- exact_rows(plc[plc$timing == "b", ], c("place", "label", "measure", "timing", "context"))
e2 <- merge(e2, ctx[ctx$timing == "b", c("place", "label", "measure", "context", "ci_low", "status")], by = c("place", "label", "measure", "context"))
e2$table_ci_low <- f3(e2$ci_low); e2$ci_low <- NULL
e2$status_with_exact_point <- ifelse(is.na(e2$exact_2.5pct_point), NA,
                                     ifelse(as.numeric(e2$median) < 0.05 - 1e-9 | as.numeric(e2$exact_2.5pct_point) <= 0, "explained away", "holds"))
wr(e2, "t19b_timing_b_contexts_exact_bound")

# ---- 20 code-0 pairs kept and why pairs are dropped (pooled P-A cell; added after W1.8 K3) ---------------
conv <- stats::setNames(fits$convergence, paste(fits$dataset_id, fits$label))
k0 <- list()
for (cmp in list(c("B7b@A0", "A0"), c("B7@A0", "A0"), c("A1", "A0"), c("B4_free@A0", "A0"), c("B7b@A1", "A1"), c("B4_free@A1", "A1"))) {
  for (tm in c("a", "b")) for (sub in list(NULL, ">=40%")) {
    rows_c <- cell_rows("TB-D", tm, pool_eff, sub = sub)
    ids <- rows_c$dataset_id
    va <- bp_get(idx, ids, cmp[1], "major_recovery"); vb <- bp_get(idx, ids, cmp[2], "major_recovery")
    ca <- conv[paste(ids, cmp[1])]; cb <- conv[paste(ids, cmp[2])]
    both <- is.finite(va) & is.finite(vb)
    k0[[length(k0) + 1L]] <- data.frame(variant = cmp[1], base = cmp[2], timing = tm, subset = if (is.null(sub)) "all" else sub,
                                        datasets = length(ids), pairs_all_fits = sum(both),
                                        kept_code0 = sum(both & ca %in% 0 & cb %in% 0),
                                        dropped_only_variant_code1 = sum(both & !(ca %in% 0) & cb %in% 0),
                                        dropped_only_base_code1 = sum(both & ca %in% 0 & !(cb %in% 0)),
                                        dropped_both_code1 = sum(both & !(ca %in% 0) & !(cb %in% 0)), stringsAsFactors = FALSE)
  }
}
wr(do.call(rbind, k0), "t20_code0_pairs_kept_PA_pooled")

# ---- 18 resources, identity, platform -----------------------------------------------------------
sf <- list.files(adir, pattern = "_summary\\.tsv$", full.names = TRUE)
rs <- do.call(rbind, lapply(sf, function(p) utils::read.delim(p, stringsAsFactors = FALSE)))
rs <- rs[, c("name", "tasks", "completed", "failed", "timeouts", "node_fail", "out_of_memory", "cpu_hours_total_cpu", "cpu_hours_allocated",
             "wall_hours", "longest_task_hours", "max_rss_mb", "rows_without_result", "over_5pct")]
tot_r <- data.frame(name = "TOTAL", tasks = sum(rs$tasks), completed = sum(rs$completed), failed = sum(rs$failed), timeouts = sum(rs$timeouts),
                    node_fail = sum(rs$node_fail), out_of_memory = sum(rs$out_of_memory), cpu_hours_total_cpu = sum(rs$cpu_hours_total_cpu),
                    cpu_hours_allocated = sum(rs$cpu_hours_allocated), wall_hours = NA, longest_task_hours = max(rs$longest_task_hours),
                    max_rss_mb = max(rs$max_rss_mb), rows_without_result = sum(rs$rows_without_result), over_5pct = any(rs$over_5pct))
rs <- rbind(rs, tot_r)
est <- utils::read.delim(file.path(study, "results", "step1", "resources_by_batch.tsv"), stringsAsFactors = FALSE)
rs$estimate_cpu_h_central <- round(c(est$cpu_h_central[match(rs$name[-nrow(rs)], est$array)], sum(est$cpu_h_central)), 1)
rs$estimate_cpu_h_upper <- round(c(est$cpu_h_upper[match(rs$name[-nrow(rs)], est$array)], sum(est$cpu_h_upper)), 1)
rs$cpu_hours_total_cpu <- round(rs$cpu_hours_total_cpu, 1); rs$cpu_hours_allocated <- round(rs$cpu_hours_allocated, 1)
wr(rs, "t18_actual_use")
ir <- utils::read.delim(file.path(adir, "identity_checks_rows.tsv"), stringsAsFactors = FALSE)
is <- aggregate(cbind(pairs = 1, eligible = eligible %in% TRUE, pred_identical = pred %in% TRUE & eligible %in% TRUE,
                      states_compared = !is.na(states) & eligible %in% TRUE,
                      states_identical = states %in% TRUE & eligible %in% TRUE) ~ check, data = ir, FUN = sum, na.action = na.pass)
wr(is, "t18b_identity_checks_actual")
wr(ident, "t18c_identity_analysis")
wr(platform, "t18d_platform")
# 2% replay after the arrays, and the HPC identity check I1 before them (TSV outputs of the compare scripts)
rp <- do.call(rbind, lapply(list.files(file.path(study, "replay", "post"), pattern = "^compare_post\\.tsv$", recursive = TRUE, full.names = TRUE),
                            function(p) { z <- utils::read.delim(p, stringsAsFactors = FALSE); z$array <- basename(dirname(p)); z }))
rps <- aggregate(cbind(fits = 1, identical = verdict == "identical", code1_ref = code_ref %in% 1, same_cpu = same_cpu %in% TRUE) ~ array, data = rp, FUN = sum)
rps <- rbind(rps, data.frame(array = "TOTAL", fits = sum(rps$fits), identical = sum(rps$identical), code1_ref = sum(rps$code1_ref), same_cpu = sum(rps$same_cpu)))
wr(rps, "t18f_replay_2pct")
i1 <- utils::read.delim(file.path(study, "replay", "pre", "i1", "compare_i1.tsv"), stringsAsFactors = FALSE)
i1t <- utils::read.delim(file.path(study, "replay", "pre", "i1_trend", "trend_check.tsv"), stringsAsFactors = FALSE)
wr(data.frame(what = c("I1 fits compared", "I1 strict verdict identical", "I1 differing only in states (trend, residual)", "I1 reference fits with code 1",
                       "trend recomputed with one formula identical", "residual recomputed identical", "predictions identical",
                       "coefficient estimates identical", "all 25 extract fields identical", "largest |stored trend difference|"),
              value = c(nrow(i1), sum(i1$verdict == "identical"), sum(i1$differs == "states(common columns)"), sum(i1$code_ref %in% 1),
                        sum(i1t$trend_drvformula_vs_ref), sum(i1t$residual_drvformula_vs_ref), sum(i1t$prediction_identical),
                        sum(i1t$coef_estimate_identical), sum(i1t$extract_fields_identical == i1t$n_extract_fields),
                        max(i1t$max_abs_trend_new_stored_vs_ref))), "t18g_identity_I1")
wr(checks, "t18e_checks")

cat("checks:\n")
cat(" t05d context medians equal step3_criterion2:", all(chkc$equal), "(", sum(chkc$equal), "of", nrow(chkc), ")\n")
cat(" t05 medians equal step3_candidates:", all(chk$equal), "(", sum(chk$equal), "of", nrow(chk), ")\n")
cat(" t08 B7b/X1 by class equal attribution:", all(b7chk$equal), "(", sum(b7chk$equal), "of", nrow(b7chk), ")\n")
cat(" t14b all-fit contexts equal step3_criterion2:", all(c0ctx$recomputed_equals_table), "(", sum(c0ctx$recomputed_equals_table), "of", nrow(c0ctx), ")\n")
cat(" t14b code-0 contexts equal the attribution table's code0 rows where it has them:", all(c0ctx$code0_equals_attribution, na.rm = TRUE),
    "(", sum(c0ctx$code0_equals_attribution, na.rm = TRUE), "of", sum(!is.na(c0ctx$code0_equals_attribution)), ")\n")
cat("done", format(Sys.time()), "\n")
