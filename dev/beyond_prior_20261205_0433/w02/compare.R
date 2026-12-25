# W0.2: the survey's driver-study numbers against the formal tables. Reads only; writes w02/*.tsv.
# Run from the study folder: Rscript w02/compare.R
STUDY <- "/Users/4482173/Documents/GitHub/karst/dev/beyond_prior_20261205_0433"
DRV   <- "/Users/4482173/Documents/GitHub/karst/dev/driver_landscape_20261204_1610"
MAIN  <- file.path(DRV, "results/step1/analysis/main")
SENS  <- file.path(DRV, "results/step1/analysis/sens1pct")
PRE   <- "/private/tmp/claude-107865/s/229659456413/scratchpad/prelim/analysis/main"   # scratch copy the pilot read
rd <- function(...) read.delim(file.path(...), stringsAsFactors = FALSE)
md5 <- function(p) if (file.exists(p)) unname(tools::md5sum(p)) else NA_character_

## 1. Files: preliminary copies against the formal tables
f <- sort(unique(c(list.files(MAIN), if (dir.exists(PRE)) list.files(PRE))))
files <- data.frame(file = f, md5_formal = sapply(f, function(x) md5(file.path(MAIN, x))),
                    md5_prelim_scratch = sapply(f, function(x) md5(file.path(PRE, x))), stringsAsFactors = FALSE)
files$same <- files$md5_formal == files$md5_prelim_scratch
pil <- c(prelim_decision_table.tsv = "decision_table.tsv", raw_step.tsv = "raw_step.tsv")
files$md5_pilot_copy <- NA_character_
for (n in names(pil)) files$md5_pilot_copy[files$file == pil[[n]]] <- md5(file.path(STUDY, "pilot/out", n))
write.table(files, file.path(STUDY, "w02/files_prelim_vs_formal.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
cat("== files\n"); print(files[, c("file", "same")], row.names = FALSE)
cat("pilot copy = formal:", all(files$md5_pilot_copy[!is.na(files$md5_pilot_copy)] == files$md5_formal[!is.na(files$md5_pilot_copy)]), "\n")

## 2. prelim_m1_all.tsv against m1.tsv (version all)
pm <- rd(STUDY, "pilot/out/prelim_m1_all.tsv"); m1 <- rd(MAIN, "m1.tsv"); m1a <- m1[m1$version == "all", ]
# the pilot's copy holds the two KARST fits only; the formal table also has alfak
cat("methods in the pilot copy:", paste(names(table(pm$method)), table(pm$method)), "| formal, version all:", paste(names(table(m1a$method)), table(m1a$method)), "\n")
m1k <- m1a[m1a$method %in% unique(pm$method), ]
x <- merge(pm, m1k[, c("dataset_id", "method", "value", "n_edges")], by = c("dataset_id", "method"), all = TRUE, suffixes = c("_prelim", "_formal"))
m1cmp <- data.frame(rows_prelim = nrow(pm), rows_formal_all_karst = nrow(m1k), rows_merged = nrow(x),
  only_one_side = sum(is.na(x$n_edges_prelim) != is.na(x$n_edges_formal)),
  na_pattern_differs = sum(is.na(x$value_prelim) != is.na(x$value_formal)),
  max_abs_diff = max(abs(x$value_prelim - x$value_formal), na.rm = TRUE),
  n_edges_differ = sum(x$n_edges_prelim != x$n_edges_formal, na.rm = TRUE))
write.table(m1cmp, file.path(STUDY, "w02/m1_prelim_vs_formal.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
cat("== m1\n"); print(m1cmp, row.names = FALSE)

## 3. Decision table, raw-count ratio, fit counts
dt <- rd(MAIN, "decision_table.tsv"); dm <- dt[dt$analysis == "main", ]
cat("== known_all_median, timing a\n"); print(dm[dm$timing == "a", c("timing", "effect", "arm", "test", "known_all_median")], row.names = FALSE)
cat("range:", range(dm$known_all_median[dm$timing == "a"]), "\n")
rc <- rd(MAIN, "raw_step_cells.tsv"); rr <- rc[rc$statistic == "raw_ratio", ]
cat("== raw_ratio: n", nrow(rr), "range", range(rr$median), "\n")
t20 <- rd(DRV, "report/tables/T20_ranges_in_prose.tsv"); print(t20[1, ], row.names = FALSE)
fm <- rd(MAIN, "fits.tsv"); fs <- rd(SENS, "fits.tsv")
cnt <- function(d, set) { a <- aggregate(cbind(n = 1, available = d$available, ok = d$status == "ok", extract = d$has_extract) ~ method, d, sum); a$set <- set; a }
fc <- rbind(cnt(fm, "main"), cnt(fs, "sens1pct"))
write.table(fc, file.path(STUDY, "w02/fit_counts_formal.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
cat("== fits\n"); print(fc, row.names = FALSE)
cat("default main+sens:", sum(fc$available[fc$method == "karst_default"]), " known main+sens:", sum(fc$available[fc$method == "karst_known"]), "\n")
print(rd(DRV, "report/tables/T02_fit_health.tsv")[, 1:5], row.names = FALSE)

## 4. History choices: the pilot's stored-fit histories against history_pairs.tsv; intervals against datasets.tsv
cl <- rd(STUDY, "pilot/out/class_level.tsv"); hp <- rd(MAIN, "history_pairs.tsv"); ds <- rd(MAIN, "datasets.tsv")
h <- merge(cl[, c("dataset_id", "fit", "timing", "arm", "tp", "depth", "interval", "history", "conv", "delta_d", "true_delta_major")],
           hp[, c("dataset_id", "history_default", "history_known", "history_status")], by = "dataset_id", all.x = TRUE)
h$history_formal <- ifelse(h$fit == "karst_default", h$history_default, h$history_known)
h <- merge(h, ds[, c("dataset_id", "interval", "visibility_c1")], by = "dataset_id", all.x = TRUE, suffixes = c("", "_formal"))
fmc <- fm[, c("dataset_id", "method", "convergence")]; names(fmc) <- c("dataset_id", "fit", "convergence_formal")
h <- merge(h, fmc, by = c("dataset_id", "fit"), all.x = TRUE)
cat("== history: rows", nrow(h), " no formal row", sum(is.na(h$history_formal)), " history differs", sum(h$history != h$history_formal, na.rm = TRUE),
    " interval differs", sum(h$interval != h$interval_formal, na.rm = TRUE), " convergence differs", sum(h$conv != h$convergence_formal, na.rm = TRUE), "\n")
# the pilot's subset for T3 / T3c (definition from pilot/code/class_level.R; not recomputing its measures, only the subset)
h$rec_major <- h$delta_d / h$true_delta_major
p <- h[h$depth == "main" & h$tp %in% c("T15", "T50", "T85") & h$visibility_c1 == "visible" & is.finite(h$rec_major) & h$true_delta_major > 0, ]
p$longer <- p$history_formal > p$interval_formal + 1e-9
hs <- aggregate(cbind(n = 1, longer = p$longer) ~ fit + timing, p, sum); hs$share <- hs$longer / hs$n
write.table(hs, file.path(STUDY, "w02/history_longer_formal.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
cat("== share of history longer than the interval, formal histories and intervals, pilot subset\n"); print(hs, row.names = FALSE)
# all driver data sets A1-A3, main set, formal table alone
a <- merge(hp, ds[, c("dataset_id", "interval")], by = "dataset_id")
a <- a[a$arm %in% c("A1", "A2", "A3"), ]
cat("all A1-A3 driver data sets, default, by timing:\n"); print(aggregate(cbind(n = 1, longer = a$history_default > a$interval + 1e-9) ~ timing, a, sum), row.names = FALSE)

## 5. The refitted data sets named in the survey: stored history, convergence, interval
sr <- rd(STUDY, "pilot/out/stored_rows.tsv")
sr$fit <- ifelse(sr$variant == "stored_default", "karst_default", "karst_known")
s <- merge(sr[, c("id", "fit", "history", "conv", "interval")], hp[, c("dataset_id", "history_default", "history_known")], by.x = "id", by.y = "dataset_id", all.x = TRUE)
s$history_formal <- ifelse(s$fit == "karst_default", s$history_default, s$history_known)
s <- merge(s, ds[, c("dataset_id", "interval", "timing", "m", "arm")], by.x = "id", by.y = "dataset_id", suffixes = c("", "_formal"))
s <- merge(s, fmc, by.x = c("id", "fit"), by.y = c("dataset_id", "fit"))
s <- s[, c("id", "fit", "timing", "arm", "m", "history", "history_formal", "interval", "interval_formal", "conv", "convergence_formal")]
write.table(s, file.path(STUDY, "w02/refit_datasets_stored_vs_formal.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
cat("== stored rows\n"); print(s, row.names = FALSE)
ctl <- ds[ds$dataset_id %in% c("drv_L10_a_A0_d1440_d1445_main", "drv_L01_b_A0_d19_d33_main"), c("dataset_id", "timing", "arm", "role", "t0_day", "t1_day", "interval", "depth_label")]
cat("== controls\n"); print(ctl, row.names = FALSE)

## 6. Design facts
cat("== arms and effects\n"); print(unique(ds[ds$role == "driver", c("arm", "shape", "m", "n_drivers")]), row.names = FALSE)
cat("== main depth, T15-T85, visible, A1-A3, by timing x arm (formal datasets.tsv)\n")
v <- ds[ds$role == "driver" & ds$arm %in% c("A1", "A2", "A3") & ds$depth_label == "main" & ds$timepoint_label %in% c("T15", "T50", "T85") & ds$visibility_c1 == "visible", ]
print(as.data.frame(table(timing = v$timing, arm = v$arm), responseName = "n_datasets"), row.names = FALSE)

## 7. Cross-check only (another quantity): the truth's mean rate over the start sample in M5, against "about 0.9 and 0.45 per day"
m5 <- rd(MAIN, "m5.tsv")
cat("== m5 rates:\n"); print(table(m5$rates, m5$variant, useNA = "ifany"))
tr <- m5[m5$rates == "truth", ]
print(aggregate(mean_rate_start ~ timing + role, tr, function(v) round(c(n = length(v), median = median(v), min = min(v), max = max(v)), 3)), row.names = FALSE)
