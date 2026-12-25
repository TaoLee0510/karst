# Numbers of the final report (brief W4.1, beyond-prior study). Written by W4.1 (claude-opus-5-5).
#
#   Rscript scripts/w41_numbers.R
#
# Reads tables only (no fit record, no data set):
#   results/step3/dev/analysis/all, results/step3/dev/analysis_84/all, results/step3/dev/analysis/k0c_calibration,
#   results/step3/confirm/frame, results/step3/dev/hpc/actual/*.psv, results/step3/dev/resources*.tsv,
#   report/tables/t18_actual_use.tsv, step3/mcmc/tables, and, for alfak only, the driver study's
#   ../driver_landscape_20261204_1610/results/step1/analysis/main/{m1,m2,fits,favoured_edges}.tsv.
# Writes report/tables_final/*.tsv. Per-landscape values use the analysis' own rule (mean per landscape; pooled cell:
# mean over the effects of the landscape's means). The exact interval is s3_exact_quantile() (R/s3_analyse.R,
# sourced, not edited). Every recomputed median that a table of record also holds is compared with it (f00_checks).

file_arg <- grep("^--file=", commandArgs(FALSE), value = TRUE)
here <- if (length(file_arg)) dirname(normalizePath(sub("^--file=", "", file_arg[1L]))) else getwd()
study <- normalizePath(file.path(here, ".."))
drv <- normalizePath(file.path(study, "..", "driver_landscape_20261204_1610", "results", "step1", "analysis", "main"))
dev <- file.path(study, "results", "step3", "dev")
odir <- file.path(study, "report", "tables_final")
dir.create(odir, recursive = TRUE, showWarnings = FALSE)
suppressMessages({
  source(file.path(study, "R", "bp_measures.R")); source(file.path(study, "R", "bp_analyse.R"))
  source(file.path(study, "R", "s3_analyse.R"))
})
rd <- function(...) {
  x <- utils::read.delim(file.path(...), stringsAsFactors = FALSE, check.names = FALSE, quote = "")
  if ("effect" %in% names(x)) x$effect <- as.character(x$effect)
  x
}
wr <- function(x, name) {
  utils::write.table(x, file.path(odir, paste0(name, ".tsv")), sep = "\t", quote = FALSE, row.names = FALSE, na = "NA")
  cat(sprintf("wrote %-36s %6d rows\n", paste0(name, ".tsv"), nrow(x)))
}
checks <- list()
chk <- function(what, got, want, tol = 1e-9) {
  d <- max(abs(got - want))
  checks[[length(checks) + 1L]] <<- data.frame(check = what, n = length(got), max_abs_difference = d, ok = isTRUE(d <= tol))
}

A <- file.path(dev, "analysis", "all"); B <- file.path(dev, "analysis_84", "all")
crit <- rd(A, "criteria.tsv"); crit0 <- rd(A, "criteria_code0_beside.tsv"); c84 <- rd(B, "criteria_84.tsv")
a0s <- rd(A, "a0s_beside.tsv"); info <- rd(A, "datasets.tsv"); rownames(info) <- info$dataset_id
v1 <- rd(A, "values.tsv"); v2 <- rd(B, "values.tsv")
vals <- rbind(v1, v2[v2$label == "C1@A0", ])
key <- paste(vals$dataset_id, vals$label, vals$measure, sep = "|")
stopifnot(!anyDuplicated(key))
V <- stats::setNames(vals$value, key)
get <- function(ids, label, measure) unname(V[paste(ids, label, measure, sep = "|")])

# ---- per-landscape values ---------------------------------------------------------------------------------
landscape <- function(rows, x, pooled) {           # rows of info, x aligned with rows
  ok <- is.finite(x); rows <- rows[ok, ]; x <- x[ok]
  if (!length(x)) return(numeric())
  if (!pooled) return(tapply(x, rows$landscape_id, mean))
  m <- tapply(x, list(rows$landscape_id, rows$effect), mean)
  rowMeans(m, na.rm = TRUE)
}
cellrows <- function(timing, effect, test) {
  e <- if (effect == "pooled_1.3_2") c("1.3", "2") else effect
  info[info$set == "TB-D" & info$role == "driver" & info$timing == timing & info$effect %in% e & info$test %in% test, ]
}
stat <- function(lv) {
  q <- s3_exact_quantile(unname(lv), c(0.025, 0.975))
  data.frame(n_landscapes = length(lv), median = stats::median(lv), ci_low = q[[1L]], ci_high = q[[2L]])
}
lvrow <- function(what, with, without, measure, timing, effect, test) {
  r <- cellrows(timing, effect, test)
  x <- get(r$dataset_id, with, measure); if (!is.na(without)) x <- x - get(r$dataset_id, without, measure)
  lv <- landscape(r, x, effect == "pooled_1.3_2")
  data.frame(what = what, label = with, comparator = without, measure = measure, timing = timing, effect = effect,
             test = test, landscape_id = names(lv), value = unname(lv), stringsAsFactors = FALSE)
}
pooled <- "pooled_1.3_2"

# f01: landscape values of the gains (criteria G-c, G-a, G-b, O-2; oracles and A0s beside)
f01 <- rbind(
  do.call(rbind, lapply(c("K0a@A0", "K0b@A0", "K0c@A0", "C1@A0", "A1", "A0s"), function(l) lvrow("G-c cell", l, "A0", "m1_all", "b", "2", "P-A"))),
  do.call(rbind, lapply(c("K1a@A0", "K1a_wide@A0", "C1@A0", "B7b@A0", "A0s"), function(l) lvrow("G-a cell", l, "A0", "major_recovery", "a", pooled, "P-A"))),
  do.call(rbind, lapply(c("a", "b"), function(t) do.call(rbind, lapply(c("K0a@A0", "K0b@A0", "K0c@A0", "K1a@A0", "K1a_wide@A0", "C1@A0"),
    function(l) lvrow("G-b cell", l, "A0", "driver_part_all", t, pooled, "P-A"))))),
  lvrow("O-2 cell", "C1@A0", "K0c@A0", "driver_part_all", "a", pooled, "P-A"),
  lvrow("O-2 cell", "C1@A0", "K1a_wide@A0", "driver_part_all", "a", pooled, "P-A"))
wr(f01, "f01_landscape_gains")
g <- split(f01, paste(f01$what, f01$label, f01$comparator, f01$timing, sep = "|"))
f02 <- do.call(rbind, lapply(g, function(d) cbind(d[1L, c("what", "label", "comparator", "measure", "timing", "effect", "test")],
  stat(d$value), n_above_0 = sum(d$value > 0), n_equal_0 = sum(d$value == 0), n_below_0 = sum(d$value < 0), min = min(d$value), max = max(d$value))))
wr(f02, "f02_gain_summary")
ref <- rbind(crit[crit$criterion %in% c("G-a", "G-b") | (crit$criterion == "G-c" & grepl("^gain", crit$part)), names(crit)],
             c84[c84$label == "C1@A0" & (c84$criterion %in% c("G-a", "G-b", "O-2") | (c84$criterion == "G-c" & grepl("^gain", c84$part))), names(crit)],
             a0s[a0s$label == "A0s" & (a0s$criterion == "G-a" | grepl("^gain b", a0s$part)), names(crit)])
k <- function(d) paste(d$label, d$comparator, d$measure, d$timing, d$effect)
m <- match(k(ref), k(f02)); stopifnot(!anyNA(m))
for (cc in c("median", "ci_low", "ci_high")) chk(paste("f02 against the tables of record,", cc), f02[[cc]][m], ref[[cc]])

# f03: 8.3 conditions 2 and 3, wide (one column per form); f03c: B7 beside
fm <- function(m, lo, hi) sprintf("%.3f [%.3f, %.3f]", m, lo, hi)
forms <- c("K0a", "K0b", "K0c", "K1a", "K1a_wide")
wide <- function(d, rows) {
  d$rk <- do.call(paste, c(d[rows], sep = "|")); u <- unique(d$rk)
  out <- d[match(u, d$rk), rows]
  for (f in intersect(forms, d$form)) { x <- d[d$form == f, ]; x <- x[match(u, x$rk), ]
    out[[f]] <- fm(x$median, x$ci_low, x$ci_high); out[[paste0(f, "_share_above_1.5")]] <- round(x[["share_above_1.5"]], 3) }
  out
}
rk <- c("measure", "timing", "effect", "cell")
wr(wide(crit[crit$criterion == "8.3-2", ], rk), "f03a_condition2")
wr(wide(crit[crit$criterion == "8.3-3", ], rk), "f03b_condition3")
wr(wide(crit[crit$criterion == "8.3-2 under B7 (beside)", ], rk), "f03c_condition2_B7_beside")
wr(wide(crit[crit$criterion == "8.3-3 under B7 (beside)", ], rk), "f03d_condition3_B7_beside")
ex <- crit[grepl("^8.3", crit$criterion), ]
f03e <- do.call(rbind, lapply(split(ex, list(ex$form, ex$criterion, ex$decides), drop = TRUE), function(d) data.frame(form = d$form[1], criterion = d$criterion[1],
  decides = d$decides[1], n_rows = nrow(d), n_pass = sum(d$pass), lowest_median = min(d$median), highest_median = max(d$median), highest_share_above_1.5 = max(d[["share_above_1.5"]]))))
wr(f03e, "f03e_condition_extremes")

# f03f: landscape values under the oracle of the other place (condition 2: difference to the oracle alone; condition 3: level)
orc <- c(K0a = "B7b", K0b = "B7b", K0c = "B7b", K1a = "A1", K1a_wide = "A1"); alone <- c(B7b = "B7b@A0", A1 = "A1")
cls <- expand.grid(measure = c("major_recovery", "driver_part_all"), test = c("P-A", "P-B"), effect = c("1.1", "1.3", "2"), timing = c("a", "b"), stringsAsFactors = FALSE)
f03f <- do.call(rbind, lapply(forms, function(f) { l <- paste0(f, "@", orc[[f]]); rbind(
  do.call(rbind, lapply(c("a", "b"), function(t) do.call(rbind, lapply(c("major_recovery", "driver_part_all"), function(me) lvrow("condition 2", l, alone[[orc[[f]]]], me, t, pooled, "P-A"))))),
  do.call(rbind, lapply(seq_len(nrow(cls)), function(i) lvrow("condition 3", l, NA, cls$measure[i], cls$timing[i], cls$effect[i], cls$test[i])))) }))
wr(f03f, "f03f_landscape_conditions")
s3f <- do.call(rbind, lapply(split(f03f, paste(f03f$what, f03f$label, f03f$measure, f03f$timing, f03f$effect, f03f$test)), function(d) cbind(d[1L, c("what", "label", "measure", "timing", "effect", "test")], stat(d$value))))
rr <- crit[crit$criterion %in% c("8.3-2", "8.3-3") & crit$decides, ]
m <- match(paste(sub("8.3-", "condition ", rr$criterion), rr$label, rr$measure, rr$timing, rr$effect, rr$cell), paste(s3f$what, s3f$label, s3f$measure, s3f$timing, s3f$effect, s3f$test)); stopifnot(!anyNA(m))
for (cc in c("median", "ci_low", "ci_high")) chk(paste("f03f against conditions 2 and 3,", cc), s3f[[cc]][m], rr[[cc]])
wr(s3f, "f03g_condition_summary")

# f04: N-a to N-d per form and for C1 (values as the tables have them)
nn <- rbind(crit[grepl("^N-", crit$criterion), names(crit)], c84[c84$form == "C1" & grepl("^N-", c84$criterion), names(crit)])
wr(nn[, c("criterion", "form", "part", "measure", "n_landscapes", "n_pairs", "median", "ci_low", "ci_high", "comparator_value", "threshold", "status", "decides")], "f04_no_loss")
wr(do.call(rbind, lapply(split(nn, list(nn$form, nn$criterion), drop = TRUE), function(d) data.frame(form = d$form[1], criterion = d$criterion[1], deciding_rows = sum(d$decides),
  failing_rows = sum(d$decides & !d$pass), failing = paste(paste(d$part, d$measure)[d$decides & !d$pass], collapse = "; ")))), "f04b_no_loss_summary")

# f05: landscape values of the RMSE and edge-RMSE ratios of N-a, N-b, N-d
cells <- list("TB-O core" = info$set == "TB-O" & info$scenario_class == "core",
              "TB-D controls, interval <= 14 d" = info$set == "TB-D" & info$role == "control" & info$interval <= 14,
              "short_500_700_30d" = info$scenario %in% "short_500_700_30d", "short_500_700_60d" = info$scenario %in% "short_500_700_60d",
              "TB-D controls" = info$set == "TB-D" & info$role == "control")
labs <- c(paste0(forms, "@A0"), "C1@A0")
f05 <- do.call(rbind, lapply(names(cells), function(cn) do.call(rbind, lapply(labs, function(l) {
  ms <- if (cn == "TB-D controls") "edge_rmse_rel_zero_d1" else c(paste0("rmse_d", 0:2), if (cn == "TB-O core") "edge_rmse_rel_zero_d1")
  do.call(rbind, lapply(ms, function(me) { r <- info[which(cells[[cn]]), ]
    lv <- landscape(r, get(r$dataset_id, l, me) / get(r$dataset_id, "A0", me), FALSE)
    data.frame(cell = cn, label = l, measure = me, landscape_id = names(lv), ratio = unname(lv)) })) }))))
wr(f05, "f05_landscape_ratios")
s5 <- do.call(rbind, lapply(split(f05, list(f05$cell, f05$label, f05$measure), drop = TRUE), function(d) cbind(d[1, 1:3], stat(d$ratio), n_above_1.02 = sum(d$ratio > 1.02), mean = mean(d$ratio), max = max(d$ratio))))
wr(s5, "f05b_ratio_summary")
rr <- nn[nn$criterion != "N-c" & grepl("rmse", nn$measure), ]
rr$cell2 <- ifelse(rr$part == "pooled_core", "TB-O core", rr$part)
m <- match(paste(rr$cell2, rr$label, rr$measure), paste(s5$cell, s5$label, s5$measure))
use <- !(rr$label %in% c("K1a@A0", "K1a_wide@A0") & rr$criterion == "N-d"); stopifnot(!anyNA(m[use]))
for (cc in c("median", "ci_low", "ci_high")) chk(paste("f05b against the N rows,", cc), s5[[cc]][m[use]], rr[[cc]][use])

# f06: K0c and C1, moves with counts
mv <- rd(A, "k0c_readings.tsv"); mv <- mv[mv$label == "K0c@A0", ]
mc <- rd(B, "c1_readings.tsv")
movetab <- function(r, who) {
  i <- info[r$dataset_id, ]
  grp <- ifelse(i$set == "TB-O", paste("TB-O", i$scenario_class), ifelse(i$role == "control", paste("TB-D controls", i$timing),
                paste("TB-D driver", i$timing, i$effect, i$test)))
  one <- function(s, name) data.frame(form = who, group = name, n = sum(s), n_landscapes = length(unique(i$landscape_id[s])), moved = sum(r$n_moved[s] > 0), moved_driver = sum(r$moved_driver[s] %in% TRUE),
                                      moved_other = sum(r$moved_other[s] %in% TRUE), moved_2_or_more = sum(r$n_moved[s] >= 2))
  ct <- i$set == "TB-D" & i$role == "control"
  out <- rbind(do.call(rbind, lapply(sort(unique(grp)), function(gn) one(grp == gn, gn))), one(ct, "TB-D controls, all"), one(ct & i$interval <= 14, "TB-D controls, interval <= 14 d"),
               one(ct & i$interval <= 14 & i$timing == "a", "TB-D controls, interval <= 14 d, a"), one(ct & i$interval <= 14 & i$timing == "b", "TB-D controls, interval <= 14 d, b"),
               one(ct & i$interval > 14, "TB-D controls, interval > 14 d"))
  out$share_moved <- out$moved / out$n; out$share_driver <- out$moved_driver / out$n; out$share_other <- out$moved_other / out$n
  out
}
f06 <- rbind(movetab(mv, "K0c"), movetab(mc, "C1")); wr(f06, "f06_moves")
mm <- rd(A, "k0c_moves.tsv"); mm <- mm[mm$label == "K0c@A0", ]
kk <- f06[f06$form == "K0c", ]; chk("f06 against k0c_moves.tsv, share moved", kk$share_moved[match(mm$group, kk$group)], mm$share_moved)

# f07: data sets K0c moved and did not move on data without a driver: ratio to the default
w <- do.call(rbind, lapply(c("TB-O core", "TB-D controls, interval <= 14 d", "TB-D controls"), function(cn) {
  ids <- info$dataset_id[which(cells[[cn]])]; mo <- mv$n_moved[match(ids, mv$dataset_id)] > 0
  do.call(rbind, lapply(c(paste0("rmse_d", 0:2), "edge_rmse_rel_zero_d1"), function(me) { x <- get(ids, "K0c@A0", me) / get(ids, "A0", me)
    data.frame(cell = cn, measure = me, n_moved = sum(mo), n_unmoved = sum(!mo), unmoved_ratio_not_1 = sum(x[!mo] != 1), median_ratio_moved = stats::median(x[mo]),
               min_ratio_moved = min(x[mo]), max_ratio_moved = max(x[mo]), moved_ratio_above_1 = sum(x[mo] > 1), mean_ratio_all = mean(x)) })) }))
wr(w, "f07_k0c_ratio_by_move")

# f08: TB-O stress scenarios shift and turned, RMSE ratio to A0 (secondary)
st <- sort(unique(info$scenario[grepl("shift|turned", info$scenario)]))
f08 <- do.call(rbind, lapply(st, function(s) do.call(rbind, lapply(labs, function(l) do.call(rbind, lapply(paste0("rmse_d", 0:2), function(me) {
  r <- info[info$scenario %in% s, ]; lv <- landscape(r, get(r$dataset_id, l, me) / get(r$dataset_id, "A0", me), FALSE)
  cbind(scenario = s, label = l, measure = me, stat(lv)) }))))))
wr(f08, "f08_stress_ratios")

# f09: alfak beside KARST on TB-D (driver study's tables; failed alfak fits have no value)
al1 <- rd(drv, "m1.tsv"); al1 <- al1[al1$version == "all", ]
fe <- rd(drv, "favoured_edges.tsv")
ok <- function(p) is.finite(p) & is.finite(fe$dr_driver)
dpart <- function(p) { s <- ok(p); tapply((p * fe$dr_driver)[s], fe$dataset_id[s], sum) / tapply((fe$dr_driver^2)[s], fe$dataset_id[s], sum) }
m2 <- rd(drv, "m2.tsv"); m2 <- m2[m2$subset == "all", ]
fa <- rd(drv, "fits.tsv"); fa <- fa[fa$method == "alfak" & fa$dataset_id %in% info$dataset_id, ]
ext <- function(method, measure) {            # named by data set
  if (measure == "m1_all") { d <- al1[al1$method == method, ]; return(stats::setNames(d$value, d$dataset_id)) }
  if (measure == "driver_part_all") return(dpart(fe[[paste0("dp_", method)]]))
  s <- sub(".*_", "", measure); col <- sub("_d[0-2]$", "", measure); d <- m2[m2$method == method & m2$stratum == s, ]
  stats::setNames(d[[col]], d$dataset_id)
}
drvids <- info$dataset_id[info$set == "TB-D" & info$role == "driver"]; ctl <- info$dataset_id[info$set == "TB-D" & info$role == "control"]
same <- do.call(rbind, lapply(list(c("m1_all", "d"), c("driver_part_all", "d"), c("rmse_d0", "c"), c("rmse_d1", "c"), c("rmse_d2", "c"), c("edge_rmse_rel_zero_d1", "c"), c("edge_sign_accuracy_d1", "c")), function(z) {
  ids <- if (z[2] == "d") drvids else ctl; x <- ext("karst_default", z[1])[ids]; y <- get(ids, "A0", z[1]); s <- is.finite(x) & is.finite(y)
  data.frame(measure = z[1], data_sets = length(ids), compared = sum(s), one_side_missing = sum(is.finite(x) != is.finite(y)), n_equal_1e9 = sum(abs(x[s] - y[s]) <= 1e-9), max_abs_difference = max(abs(x[s] - y[s]))) }))
wr(same, "f09a_same_measure_check"); print(same)
wr(do.call(rbind, lapply(c("driver", "control"), function(ro) { d <- fa[info[fa$dataset_id, "role"] == ro, ]; data.frame(role = ro, data_sets = nrow(d), alfak_failed = sum(d$failed)) })), "f09b_alfak_coverage")
alv <- function(cellname, rows, measure, pooledcell) {
  ids <- rows$dataset_id; a <- unname(ext("alfak", measure)[ids])
  series <- list("alfak" = a, "KARST default (A0)" = get(ids, "A0", measure), "K0c" = get(ids, "K0c@A0", measure), "K1a_wide" = get(ids, "K1a_wide@A0", measure), "C1" = get(ids, "C1@A0", measure))
  common <- is.finite(a) & is.finite(series[[2L]])
  do.call(rbind, lapply(names(series), function(nm) do.call(rbind, lapply(c("level", "minus alfak"), function(ty) {
    x <- ifelse(common, series[[nm]] - if (ty == "level") 0 else a, NA); if (ty != "level" && nm == "alfak") return(NULL)
    lv <- landscape(rows, x, pooledcell); if (!length(lv)) return(NULL)
    data.frame(cell = cellname, measure = measure, method = nm, type = ty, n_data_sets = sum(common), n_data_sets_cell = length(ids), landscape_id = names(lv), value = unname(lv)) })))) }
tests <- expand.grid(test = c("P-A", "P-B"), effect = c("1.1", "1.3", "2", pooled), timing = c("a", "b"), stringsAsFactors = FALSE)
f09 <- rbind(do.call(rbind, lapply(seq_len(nrow(tests)), function(i) { t <- tests[i, ]; r <- cellrows(t$timing, t$effect, t$test); nm <- paste(t$timing, t$effect, t$test)
  rbind(alv(nm, r, "m1_all", t$effect == pooled), alv(nm, r, "driver_part_all", t$effect == pooled)) })),
  do.call(rbind, lapply(c("TB-D controls", "TB-D controls, interval <= 14 d"), function(cn) do.call(rbind, lapply(c("rmse_rel_zero_d0", "rmse_rel_zero_d1", "rmse_rel_zero_d2", "edge_rmse_rel_zero_d1", "edge_sign_accuracy_d1"),
    function(me) alv(cn, info[which(cells[[cn]]), ], me, FALSE))))))
wr(f09, "f09c_alfak_landscapes")
f09d <- do.call(rbind, lapply(split(f09, list(f09$cell, f09$measure, f09$method, f09$type), drop = TRUE), function(d) cbind(d[1, 1:6], stat(d$value), enough = nrow(d) >= 10)))
wr(f09d[order(f09d$measure, f09d$cell, f09d$type, f09d$method), ], "f09d_alfak_summary")

# f10: actual use (allocated CPU time of the job rows, not their steps)
act <- function(f) { x <- utils::read.delim(file.path(dev, "hpc", "actual", f), sep = "|", stringsAsFactors = FALSE); x <- x[!grepl("[.]", x$JobID), ]
  data.frame(tasks = nrow(x), completed = sum(x$State == "COMPLETED"), cpu_hours_allocated = sum(x$CPUTimeRAW) / 3600, longest_task_hours = max(x$ElapsedRaw) / 3600) }
res <- rd(dev, "resources.tsv"); r84 <- rd(dev, "resources_84.tsv")
arr <- c("s3_comp", "s3_cal", "s3_K0a", "s3_K0b", "s3_K0c", "s3_A0s", "s3_K1a", "s3_K1a_wide", "s3_C1")
f10 <- do.call(rbind, lapply(c(arr, "replay_post", "replay_C1"), function(a) cbind(array = a, act(paste0(a, ".psv")))))
f10$estimate_central <- c(res$cpu_h_central[match(arr[1:8], res$array)], r84$cpu_h_central_allocated[[1L]], NA, NA)
f10$estimate_upper <- c(res$cpu_h_upper[match(arr[1:8], res$array)], r84$cpu_h_upper_allocated[[1L]], NA, NA)
f10 <- rbind(f10, data.frame(array = "sum of the eight development arrays", tasks = sum(f10$tasks[1:8]), completed = sum(f10$completed[1:8]), cpu_hours_allocated = sum(f10$cpu_hours_allocated[1:8]),
  longest_task_hours = max(f10$longest_task_hours[1:8]), estimate_central = sum(f10$estimate_central[1:8]), estimate_upper = sum(f10$estimate_upper[1:8])))
wr(f10, "f10_actual_use_step3"); print(f10)

# f11: fit health of the returned fits, all 780 development data sets: task seconds against fit seconds
ft <- rbind(rd(A, "fits.tsv"), { x <- rd(B, "fits.tsv"); x[x$label == "C1@A0", ] })
f11 <- do.call(rbind, lapply(c("A0", labs, "A0s"), function(l) { d <- ft[ft$label == l, ]; data.frame(label = l, n = nrow(d), failed = sum(d$failed), code1 = sum(d$code1), code1_share = mean(d$code1), median_task_seconds = stats::median(d$seconds), median_fit_seconds = stats::median(d$fit_seconds)) }))
wr(f11, "f11_fit_health"); print(f11)

# f12: MCMC check part 1 (descriptive), medians over all quantities of the seven data sets
q <- rd(study, "step3", "mcmc", "tables", "part1_quantities.tsv")
f12 <- do.call(rbind, lapply(split(q, list(q$model, q$kind), drop = TRUE), function(d) data.frame(model = d$model[1], kind = d$kind[1], n = nrow(d), median_d = stats::median(d$d),
  median_r = stats::median(d$r), share_r_below_1 = mean(d$r < 1), min_r = min(d$r), max_r = max(d$r))))
wr(f12, "f12_mcmc_part1"); print(f12)

# f13: K1d, the checks that decide and the widths
kd <- rd(A, "k1d_check.tsv")
wr(kd[kd$check %in% c("C1 order", "C2 bracket", "C2 bare bracket (beside)", "C4 median width / true difference", "K1d usable (C1 and C2)") & (kd$n > 0), ], "f13_k1d")

# f14: code-0 sensitivity (secondary): number of deciding-type rows per criterion that pass, fail or are not evaluable
c0 <- crit0[crit$decides, ]; stopifnot(identical(crit0$part, crit$part), identical(crit0$label, crit$label))
wr(do.call(rbind, lapply(split(c0, list(c0$form, c0$criterion), drop = TRUE), function(d) data.frame(form = d$form[1], criterion = d$criterion[1], rows = nrow(d), pass = sum(d$status == "pass"), fail = sum(d$status == "fail"),
  not_evaluable = sum(d$status == "not evaluable"), failing = paste(paste(d$part, d$measure)[d$status == "fail"], collapse = "; ")))), "f14_code0_by_criterion")

# f15: the twelve tests of G-c (paired gain in M1_all) for the P0 forms and C1
gg <- rbind(crit[crit$criterion == "G-c" & crit$part == "no loss", names(crit)], c84[c84$criterion == "G-c" & c84$part == "no loss", names(crit)])
wr(gg[, c("form", "timing", "effect", "cell", "n_landscapes", "n_pairs", "median", "ci_low", "ci_high", "status", "decides")], "f15_gc_twelve_tests")
ck <- do.call(rbind, checks); wr(ck, "f00_checks"); print(ck)
