# s5a_tables.R -- the S5 tables of step S5a on the stored data of the two earlier studies (TB-D 612, TB-O 168).
#
#   Rscript start/s5a/s5a_tables.R [--adapted results/s5a/adapted] [--method results/s5a/method] [--out results/s5a/tables]
#
# Uses the scoring functions of start/kn_start_tables.R (unchanged) on the method's output (start/kn_start_s5.R method) and the
# adapter's truth. Strata of S5a (brief, step 4): cap, interval class, depth, study, driver vs driver-free, and their crossings.
# Only the scenario "divisions unknown" exists here (no passage log; log/S5a.md 1.3); "recorded" is not evaluable.
# Base R. Fits nothing; reads no file outside the study.

this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
study <- normalizePath(file.path(dirname(this), "..", ".."))
Sys.setenv(KN_STUDY = study)
source(file.path(study, "R", "kn_boot_guard.R"))
source(file.path(study, "start", "kn_start_lib.R")); source(file.path(study, "start", "kn_start_tables.R"))
a <- commandArgs(TRUE); get <- function(f, d) { i <- match(f, a); if (is.na(i)) d else a[i + 1L] }
ad <- get("--adapted", file.path(study, "results", "s5a", "adapted")); md <- get("--method", file.path(study, "results", "s5a", "method"))
od <- get("--out", file.path(study, "results", "s5a", "tables")); dir.create(od, recursive = TRUE, showWarnings = FALSE)
wr <- function(x, f) if (!is.null(x) && nrow(x)) utils::write.table(x, file.path(od, f), sep = "\t", quote = FALSE, row.names = FALSE)
rd <- function(f) utils::read.delim(f, stringsAsFactors = FALSE, colClasses = c(label = "character"))

## ---- inputs ------------------------------------------------------------------------------------------------------
ds <- utils::read.delim(file.path(ad, "datasets.tsv"), stringsAsFactors = FALSE)
meta <- do.call(rbind, lapply(ds$dataset_id, function(id) utils::read.delim(file.path(ad, "truth", paste0("meta_", id, ".tsv")), stringsAsFactors = FALSE)))
ds <- merge(ds, meta, by = "dataset_id")
ds$group <- ifelse(ds$set == "M-D", "driver", "driver_free")
ds$study_group <- ifelse(ds$study == "TB-O", "TB-O", ifelse(ds$group == "driver", "TB-D driver", "TB-D control"))
ds$interval_class <- factor(ds$interval_class, levels = c("<=7", "8-14", "15-30", "31-60", "61-90", "91-200", ">200"))
ds$interval_class <- as.character(ds$interval_class)
ds$depth_class <- ifelse(ds$depth_t0 <= 100, "N0<=100", ifelse(ds$depth_t0 <= 500, "N0 200-500", "N0 3000"))
ds$bottleneck_set <- ds$bottleneck > 0
ds$base_seed <- as.character(ds$base_seed)
ds$rbar_real <- NA_real_; ds$lambda_real <- NA_real_                  # no passage log: the realised rate is not known (log 1.3)
stopifnot(all(ds$scored))                                     # every data set is scored (adapter); a left-out one would be counted here
files <- file.path(md, paste0(ds$dataset_id, ".tsv")); empt <- file.path(md, paste0(ds$dataset_id, ".empty.tsv"))
stopifnot(all(file.exists(files) | file.exists(empt)))
out <- do.call(rbind, lapply(files[file.exists(files)], rd))
truth <- do.call(rbind, lapply(ds$dataset_id, function(id) { f <- file.path(ad, "truth", paste0("truth_", id, ".tsv")); if (file.exists(f)) rd(f) else NULL }))
cat(sprintf("data sets %d (no karyotype in U: %d); method rows %d; truth rows %d\n", nrow(ds), sum(file.exists(empt)), nrow(out), nrow(truth)))
stopifnot(all(out$scenario == "unknown"))                     # "recorded" is NA for every data set (no passage log)

counts <- data.frame(study_group = names(table(ds$study_group)), n_datasets = as.integer(table(ds$study_group)),
                     n_landscapes = as.integer(tapply(ds$base_seed, ds$study_group, function(z) length(unique(z)))),
                     n_no_U = as.integer(tapply(!file.exists(file.path(md, paste0(ds$dataset_id, ".tsv"))), ds$study_group, sum)))
wr(counts, "counts.tsv")

## ---- scored tables ---------------------------------------------------------------------------------------------
STR <- list(all = character(), study = "study", study_group = "study_group", interval_class = "interval_class", depth_class = "depth_class",
            study_interval = c("study", "interval_class"), group_interval = c("study_group", "interval_class"), study_depth = c("study", "depth", "interval_class"),
            block = "block_id", bottleneck = c("study", "bottleneck_set"))
for (br in c("main", "stable")) {
  ob <- out[out$beta_range == br, ]; ob$beta_range <- NULL
  sc <- kst_prepare(ob, ds, truth); dsum <- kst_dataset_summary(ob, ds, unique(ob[KST_CFG]))
  # sanity of the method output (note 3, 4): L <= x_low; a flagged karyotype has L > 0 and L >= L*; the class order
  stopifnot(all(sc$L <= sc$x_low + 1e-15), all(!sc$flag | (sc$L > 0 & sc$L >= sc$L_star - 1e-15)))
  for (nm in names(STR)) {
    by <- STR[[nm]]; sfx <- sprintf("%s_%s.tsv", br, nm)
    wr(kst_t1(sc, by), paste0("T1_", sfx))
    wr(kst_t4(sc, dsum, by)$share, paste0("T4_share_", sfx))
    if (br == "main") {
      t2 <- kst_t2(sc, dsum, by); wr(t2$classes, paste0("T2_classes_", sfx)); wr(t2$uplus, paste0("T2_uplus_", sfx)); wr(t2$widths, paste0("T2_widths_", sfx))
      t6 <- kst_t6(sc, dsum, by); wr(t6$ratio, paste0("T6_ratio_", sfx)); wr(t6$share_sets, paste0("T6_share_", sfx)); wr(t6$table2x2, paste0("T6_2x2_", sfx))
      if (nm %in% c("study_group", "all", "interval_class", "study_interval")) {
        sc7 <- sc; sc7$rbar_real <- NA_real_
        wr(kst_t7_cap(sc7, by), paste0("T7_cap_", sfx))
      }
    }
  }
  if (br == "main") {
    wr(kst_t3(sc, c("study", "interval_class")), "T3_study_interval.tsv"); wr(kst_t3(sc, "interval_class"), "T3_interval.tsv")
    # T4 detail: every flagged karyotype, with its truth (start against l*, rate against c x the mean true rate at t0 and t1)
    f <- sc[sc$flag, c("dataset_id", "study_group", "base_seed", "interval_days", "depth", "block_id", "cap", "label", "y1", "N0", "N1", "x_low", "L", "L_star", "l_star", "U",
                       "x0", "rate_true", "mean_rate_t0", "mean_rate_t1")]
    if (nrow(f)) {
      f$start_ge_lstar <- f$x0 >= f$l_star; f$start_ge_L <- f$x0 >= f$L
      f$rate_gt_cap_mean_t0 <- f$rate_true > f$cap * f$mean_rate_t0; f$rate_gt_cap_mean_t1 <- f$rate_true > f$cap * f$mean_rate_t1
      f$pop_rate_gt_ghi <- pmax(f$mean_rate_t0, f$mean_rate_t1) > log(2) * KS_G_HI
    }
    wr(f, "T4_flagged_karyotypes.tsv")
    # T1 misses of the lower end: every karyotype of U+ with x0 < L (main range), with the same truth columns
    mi <- sc[sc$L > 0 & sc$x0 < sc$L, c("dataset_id", "study_group", "base_seed", "interval_days", "depth", "block_id", "cap", "label", "y1", "N1", "x_low", "L", "U", "class",
                                        "x0", "rate_true", "mean_rate_t0", "mean_rate_t1")]
    if (nrow(mi)) {
      mi$rate_gt_cap_mean_t0 <- mi$rate_true > mi$cap * mi$mean_rate_t0; mi$rate_gt_cap_mean_t1 <- mi$rate_true > mi$cap * mi$mean_rate_t1
      mi$pop_rate_gt_ghi <- pmax(mi$mean_rate_t0, mi$mean_rate_t1) > log(2) * KS_G_HI; mi$x0_over_L <- mi$x0 / mi$L
    }
    wr(mi, "T1_lower_misses.tsv")
    wr(sc[sc$L > 0, c("dataset_id", "study_group", "base_seed", "interval_days", "cap", "label", "y1", "N0", "N1", "L", "U", "class", "flag", "x0")], "T1_uplus_points.tsv")
    sc_main <- sc; dsum_main <- dsum
  }
}

## ---- T7 (a), exploratory: does the population divide within g_hi? (truth: the mean true rate on the two days; no passage log, so the realised
## Lambda of the note is not available; the mean true rate over-states the realised rate when daughters die at birth) ---------------------
lim <- log(2) * KS_G_HI
t7a <- function(d) c(share_t0_le = mean(d$mean_rate_t0 <= lim), share_t1_le = mean(d$mean_rate_t1 <= lim), share_both_le = mean(d$mean_rate_t0 <= lim & d$mean_rate_t1 <= lim),
                     share_trapezoid_le = mean((d$mean_rate_t0 + d$mean_rate_t1) / 2 <= lim), median_rate_t0 = stats::median(d$mean_rate_t0),
                     median_rate_t1 = stats::median(d$mean_rate_t1), n_datasets = nrow(d))
for (nm in c("all", "study_group", "block", "study_interval")) wr(kst_summarise(ds, t7a, STR[[nm]]), sprintf("T7_divisions_exploratory_%s.tsv", nm))

## ---- the gate rules of 17.4 / note 8.3 on these data (evidence for G-A, not the gate) -------------------------------------------------
gate_rows <- list(); sg2_rows <- list()
for (sub in c("all", "TB-D", "TB-O", "TB-D driver", "TB-D control")) {
  pick <- if (sub == "all") rep(TRUE, nrow(ds)) else if (sub %in% c("TB-D", "TB-O")) ds$study == sub else ds$study_group == sub
  ids <- ds$dataset_id[pick]
  g <- kst_gate(sc_main[sc_main$dataset_id %in% ids, ], dsum_main[dsum_main$dataset_id %in% ids, ], NULL, scenario = "unknown")
  gate_rows[[sub]] <- cbind(subset = sub, scenario = "unknown", g$summary[c("cap", "sg1_value", "sg1_n_landscapes", "sg1_pass", "sg1b_value", "sg1b_n_landscapes", "sg1b_n_uplus",
                                                                           "sg1b_evaluable", "sg1b_pass")])
}
gate <- do.call(rbind, gate_rows)
# S-G2 on these data: the strata that exist here (all data are at beta = 5e-5; lit1-lit4 and the r1 controls of this study do not exist here)
d <- dsum_main
for (cap in KS_CAPS) for (st in c("driver_free", "driver", "all_5e-5")) {
  z <- d[d$cap == cap & d$scenario == "unknown" & d$beta_hi == KS_BETA_MAIN & (st == "all_5e-5" | d$group == st), ]
  sg2_rows[[length(sg2_rows) + 1L]] <- data.frame(cap = cap, stratum = st, n_datasets = nrow(z), n_flagged_sets = sum(z$flagged), share = mean(z$flagged),
                                                  pass = nrow(z) > 0 && mean(z$flagged) <= 0.05)
}
sg2 <- do.call(rbind, sg2_rows)
gate$sg2_pass_here <- sg2$pass[sg2$stratum == "all_5e-5"][match(gate$cap, sg2$cap[sg2$stratum == "all_5e-5"])] &
  sg2$pass[sg2$stratum == "driver_free"][match(gate$cap, sg2$cap[sg2$stratum == "driver_free"])] & sg2$pass[sg2$stratum == "driver"][match(gate$cap, sg2$cap[sg2$stratum == "driver"])]
gate$sg2_note <- "strata lit1-lit4 and r1 of the rule do not exist here; judged on driver-free, driver and all (5e-5)"
gate$sg3 <- "not evaluable (no bias arm in these studies)"
gate$recorded <- "not evaluable (no passage log)"
wr(gate, "gate_unknown.tsv"); wr(sg2, "gate_sg2_unknown.tsv")
print(gate[gate$subset == "all", ], row.names = FALSE); print(sg2, row.names = FALSE)
cat("tables done\n")
