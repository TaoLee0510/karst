# run_dry.R -- the dry run of package S, step S4: the library and the scoring end to end on the study's own dry-run material (fair and biased).
#   Rscript start/tests/run_dry.R --out DIR [--bias-root ROOT] [--mock-root ROOT]
#     the dry-run populations and fair data sets are read from log/C5b_V4_work/out/dry_v4final/ (kept in the study; lit4, ABM-Karst and ABM-alfak, T0 = 30)
#     --bias-root ROOT  holds dry_v4_datasets_bias/<split>/<generator>/*.rds made by R/kn_dataset_bias_task.R from design/tables/dry_v4/datasets_bias.tsv
#                       (the strength levels; every `miss` row of the dry run is no_candidate: lit4 populations have no karyotype above 1.35% but the modal one)
#     --mock-root ROOT  the same for MADE-UP populations (R/tests/make_mock_population.R), where the level `miss` is built
#     --out DIR         the tables of this run are written here (TSV)
# Run with KN_OUT = the folder that holds --bias-root / --mock-root (the strict guard allows the study, KN_OUT and KN_EXTRA_ALLOWED).
# NO CONCLUSION IS DRAWN FROM THIS RUN: two lit4 populations (one landscape), depths 50/200/500, intervals 5/10/15 days. It shows that the pieces run
# together and that the output is plausible.
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..", "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                      # the strict guard first
study <- Sys.getenv("KN_STUDY")
Sys.setenv(KD_NO_MAIN = "1")
source(file.path(study, "start", "kn_start_lib.R")); source(file.path(study, "start", "kn_start_tables.R")); source(file.path(study, "start", "kn_drec.R"))
a <- commandArgs(TRUE); get <- function(f, d = NULL) { i <- match(f, a); if (is.na(i)) d else a[i + 1L] }
outdir <- get("--out"); bias_root <- get("--bias-root"); mock_root <- get("--mock-root"); stopifnot(!is.null(outdir)); dir.create(outdir, showWarnings = FALSE, recursive = TRUE)
dry <- file.path(study, "log", "C5b_V4_work", "out", "dry_v4final")
tab <- utils::read.delim(file.path(study, "design", "tables", "dry_v4", "datasets.tsv"), stringsAsFactors = FALSE)
tab <- tab[tab$n_tp == 2L, ]
wr <- function(x, name) utils::write.table(x, file.path(outdir, name), sep = "\t", quote = FALSE, row.names = FALSE)
pr <- function(x, ...) print(format(x, digits = 3, ...), row.names = FALSE)
cat("== D_rec of the dry populations (kn_drec.R; cell numbers only)\n")
drec <- kd_table(tab, file.path(dry, "dry_v4_populations")); wr(drec, "drec.tsv"); pr(drec)

## ---- the method on the fair data sets --------------------------------------------------------------------------------------------
y_hi <- KS_Y_HI
run_method <- function(counts, interval_days, d_rec, beta_hi) {
  lam <- c(unknown = ks_lambda_unknown(interval_days), recorded = ks_lambda_recorded(d_rec))
  ks_backproject(counts, caps = KS_CAPS, lambda_hi = lam, beta_hi = beta_hi, y_hi = y_hi)
}
outs <- list(); ds_rows <- list(); truth_rows <- list(); pop_cache <- list()
t_start <- proc.time()[["elapsed"]]
for (i in seq_len(nrow(tab))) {
  f <- file.path(dry, "dry_v4_datasets", tab$generator[i], paste0(tab$dataset_id[i], ".rds")); d <- readRDS(f)
  cn <- d$counts                                             # the method's input: counts, two columns
  dr <- drec[drec$population_id == tab$population_id[i] & drec$t0 == tab$t0[i] & drec$t1 == tab$t0[i] + tab$interval_days[i], ]
  stopifnot(nrow(dr) == 1L, dr$status == "ok")
  for (bh in c(KS_BETA_MAIN, KS_BETA_STABLE)) {
    o <- run_method(cn, tab$interval_days[i], dr$d_rec, bh); o$dataset_id <- tab$dataset_id[i]; o$beta_range <- if (bh == KS_BETA_MAIN) "main" else "stable"
    outs[[length(outs) + 1L]] <- o
  }
  # truth (scoring side only): the share of each karyotype in the stored population on day T0
  pf <- file.path(dry, "dry_v4_populations", tab$generator[i], paste0(tab$population_id[i], ".rds"))
  if (is.null(pop_cache[[pf]])) { p <- readRDS(pf); pop_cache[[pf]] <- list(snap = p$snapshots, timeline = p$timeline); rm(p) }
  snap <- pop_cache[[pf]]$snap[[format(tab$t0[i], scientific = FALSE, trim = TRUE)]]
  lab <- rownames(cn)[cn[, 1L] == 0 & cn[, 2L] >= 1]
  truth_rows[[i]] <- data.frame(dataset_id = tab$dataset_id[i], label = lab, x0 = kst_true_start(snap, lab), stringsAsFactors = FALSE)
  ds_rows[[i]] <- data.frame(dataset_id = tab$dataset_id[i], base_seed = tab$base_seed[i], rate_id = tab$rate_id[i], interval_days = tab$interval_days[i], depth = tab$depth[i], generator = tab$generator[i],
                             group = "dry", family = "M-G", scored = TRUE, lambda_real = dr$lambda_real, rbar_real = dr$rbar_real, max_rate_pp = dr$max_rate_pp, max_rate_seg = dr$max_rate_seg,
                             div_design = d$divisions[1L], stringsAsFactors = FALSE)
}
cat(sprintf("\nmethod run on %d fair dry data sets (2 rate ranges x 2 scenarios x 4 caps each) in %.0f s\n", nrow(tab), proc.time()[["elapsed"]] - t_start))
out_all <- do.call(rbind, outs); truth <- do.call(rbind, truth_rows); ds <- do.call(rbind, ds_rows)
wr(ds, "datasets_meta.tsv"); wr(truth, "truth_x0.tsv")
cat("\n== rows of the method output (karyotypes of U x configurations):", nrow(out_all), "\n")
cat("\n== one data set, T2-i2-d3 of ABM-Karst (500 cells; 10 days), recorded, main range: the largest lower ends\n")
one <- out_all[out_all$dataset_id == tab$dataset_id[tab$design_id == "T2-i2-d3" & tab$generator == "abm_karst"] & out_all$scenario == "recorded" & out_all$beta_range == "main", ]
pr(one[order(-one$L, -one$y1), ][1:8, c("label", "y1", "cap", "x_low", "ceiling_cells", "L", "U", "cells0", "flag", "class")][, -1L])
main <- out_all[out_all$beta_range == "main", ]; main$beta_range <- NULL
stab <- out_all[out_all$beta_range == "stable", ]; stab$beta_range <- NULL
wr(main[, setdiff(names(main), "label")], "method_output_main_nolabel.tsv")

sc <- kst_prepare(main, ds, truth)
dsum <- kst_dataset_summary(main, ds)
cat("\n== U, U+ and flags per data set (recorded, main range)\n"); pr(dsum[dsum$scenario == "recorded", c("dataset_id", "cap", "n_U", "n_Uplus", "n_R", "n_flag")][order(dsum$dataset_id[dsum$scenario == "recorded"], dsum$cap[dsum$scenario == "recorded"]), ][1:24, ])
cat("\n== T1 containment (by cap, scenario; one base landscape, so the median is that landscape's value)\n"); t1 <- kst_t1(sc); pr(t1[t1$measure %in% c("contain_U", "lower_Uplus", "upper_U", "n_U", "n_Uplus") & t1$scenario == "recorded", c("cap", "measure", "n_landscapes", "median", "pooled")])
wr(t1, "T1.tsv")
cat("\n== T2 classes of U (pooled), recorded\n"); t2 <- kst_t2(sc, dsum); cl <- t2$classes[grepl("^U_class|n_U", t2$classes$measure) & t2$classes$scenario == "recorded", c("cap", "measure", "pooled")]; pr(reshape(cl, idvar = "cap", timevar = "measure", direction = "wide"))
wr(t2$classes, "T2_classes.tsv"); wr(t2$uplus, "T2_uplus.tsv"); wr(t2$widths, "T2_widths.tsv")
cat("\n== T3 the default's centre, by interval (recorded)\n"); t3 <- kst_t3(sc); if (is.null(t3)) cat("no karyotype of U is a major (y1 / N1 >= 0.01 and y1 >= 3): the dry lit4 populations have none\n") else { pr(t3[t3$scenario == "recorded" & t3$measure %in% c("excluded", "n_majors") & t3$cap == 1.1, c("interval_days", "measure", "pooled")]); wr(t3, "T3.tsv") }
cat("\n== T4 data sets with a flag (recorded, main range), by cap\n"); t4 <- kst_t4(sc, dsum); pr(t4$share[t4$share$scenario == "recorded" & t4$share$measure %in% c("share_flagged", "n_flagged_sets", "n_datasets"), c("cap", "measure", "pooled")]); wr(t4$share, "T4_share.tsv")
cat("flagged karyotypes by whether their true start is at least l*:\n"); if (!is.null(t4$flagged)) pr(t4$flagged[t4$flagged$scenario == "recorded", c("cap", "start_ge_lstar", "n")]) else cat("none\n")
cat("\n== T6 the ratio, share of data sets with a ratio >= 0.5 (recorded)\n"); t6 <- kst_t6(sc, dsum); pr(t6$share_sets[t6$share_sets$scenario == "recorded" & t6$share_sets$measure == "share_ratio_ge_half", c("cap", "pooled")])
cat("\n== T7 (a) and (c): divisions and step (truth-free cell numbers and the design's own number)\n"); t7 <- kst_t7_divisions_step(ds); pr(t7[, c("measure", "n_landscapes", "pooled")]); wr(t7, "T7_divisions_step.tsv")
cat("\n== the gate (recorded, main range) on the dry data: strata are empty or too small, so it must say not evaluable\n")
gt <- kst_gate(sc, dsum); pr(gt$summary); cat("level rule:\n"); lr <- kst_level_rule(gt$summary); print(lr)
wr(gt$summary, "gate_summary.tsv"); wr(gt$sg2, "gate_sg2.tsv")
cat("\n== stable-line range beside (T1 and T4)\n")
sc_s <- kst_prepare(stab, ds, truth); t1s <- kst_t1(sc_s); pr(t1s[t1s$measure == "contain_U" & t1s$scenario == "recorded", c("cap", "median", "pooled")])
# plausibility checks printed, not asserted: the lower end is at most the later share; L <= U or the class says so; flagged karyotypes have L > 0
cat("\n== plausibility\n")
cat(sprintf("rows %d; L <= x_low everywhere: %s; L = 0 or class in {2a,2b,3}: %s; flagged rows with L > 0: %s; classes: %s\n", nrow(main), all(main$L <= main$x_low + 1e-15),
            all(main$L > 0 | main$class %in% c("0", "1")), all(main$L[main$flag] > 0), paste(names(table(main$class)), table(main$class), collapse = ", ")))
cat(sprintf("fraction of U+ rows whose lower end is at most the true start (T1 lower side, all caps and scenarios): %.3f\n", mean(sc$L[sc$L > 0] <= sc$x0[sc$L > 0])))

## ---- the biased dry data sets (strength levels; `miss` on made-up populations) ----------------------------------------------------------
read_bias <- function(root, tb) {
  do.call(rbind, lapply(seq_len(nrow(tb)), function(i) {
    f <- file.path(root, "dry_v4_datasets_bias", tb$split[i], tb$generator[i], paste0(tb$bias_dataset_id[i], ".rds")); if (!file.exists(f)) return(NULL)
    b <- readRDS(f); list(row = tb[i, ], b = b) })) }
btab <- utils::read.delim(file.path(study, "design", "tables", "dry_v4", "datasets_bias.tsv"), stringsAsFactors = FALSE)
proc_bias <- function(root, label) {
  items <- lapply(seq_len(nrow(btab)), function(i) { f <- file.path(root, "dry_v4_datasets_bias", btab$split[i], btab$generator[i], paste0(btab$bias_dataset_id[i], ".rds")); if (file.exists(f)) list(row = btab[i, ], b = readRDS(f)) else NULL })
  items <- Filter(Negate(is.null), items)
  cat(sprintf("\n== biased dry data sets (%s): %d files; statuses: %s\n", label, length(items), paste(names(table(vapply(items, function(z) z$b$bias$status, ""))), table(vapply(items, function(z) z$b$bias$status, ""))[names(table(vapply(items, function(z) z$b$bias$status, "")))], collapse = ", ")))
  items <- Filter(function(z) z$b$bias$status == "built", items)
  if (!length(items)) return(invisible(NULL))
  outb <- list(); labs <- list(); bds <- list(); miss <- list()
  for (z in items) {
    id <- z$row$bias_dataset_id; fid <- z$row$fair_dataset_id; ti <- tab[tab$dataset_id == fid, ]; dr <- drec[drec$population_id == ti$population_id & drec$t0 == ti$t0 & drec$t1 == ti$t0 + ti$interval_days, ]
    o <- run_method(z$b$counts, ti$interval_days, dr$d_rec, KS_BETA_MAIN); o$dataset_id <- id; outb[[length(outb) + 1L]] <- o
    bl <- z$b$bias$labels; bl$dataset_id <- id; labs[[length(labs) + 1L]] <- bl[c("dataset_id", "label", "p_t0", "q_t0", "affected", "affected_wide")]
    bds[[length(bds) + 1L]] <- data.frame(dataset_id = id, fair_dataset_id = fid, level = z$row$bias_level, design_id = ti$design_id, rate_id = ti$rate_id, generator = ti$generator, base_seed = ti$base_seed, stringsAsFactors = FALSE)
    if (z$row$bias_level == "miss") miss[[length(miss) + 1L]] <- data.frame(dataset_id = id, base_seed = ti$base_seed, kstar = z$b$bias$missed$label, stringsAsFactors = FALSE)
  }
  ob <- do.call(rbind, outb); lab <- do.call(rbind, labs); bd <- do.call(rbind, bds)
  fair_out <- main[main$dataset_id %in% bd$fair_dataset_id, ]
  strength <- bd[bd$level != "miss", ]
  if (nrow(strength)) {
    scb <- kst_attach_bias_truth(ob[ob$dataset_id %in% strength$dataset_id, ], lab)
    cat(sprintf("T5 capture-weight levels (%s): flags on biased and on the paired fair data sets, recorded, main range\n", label))
    t5 <- kst_t5(scb, strength, fair_out, lab[lab$dataset_id %in% strength$dataset_id & (lab$affected | lab$affected_wide), ], by = c("level", "design_id"))
    pr(t5$shares[t5$shares$scenario == "recorded", c("cap", "level", "design_id", "n_sets", "n_flagged", "n_false_flagged", "n_fair_flagged", "paired_difference")])
    if (!is.null(t5$readings)) { cat("flagged karyotypes by reading:\n"); pr(t5$readings[t5$readings$scenario == "recorded", c("cap", "level", "reading", "n")]) }
    cat("affected karyotypes (evaluable needs 30 from 10 landscapes):\n"); pr(t5$share_affected[t5$share_affected$scenario == "recorded", c("cap", "level", "n_affected", "n_affected_flagged", "evaluable")])
    wr(t5$shares, sprintf("T5_shares_%s.tsv", label))
  }
  if (length(miss)) {
    md <- do.call(rbind, miss); mf <- kst_miss_flags(ob, md)
    cat(sprintf("the method's rows for the missed karyotype k* of each built `miss` data set (%s), recorded, main range:\n", label))
    ks_rows <- do.call(rbind, lapply(seq_len(nrow(md)), function(i) { z <- ob[ob$dataset_id == md$dataset_id[i] & ob$label == md$kstar[i] & ob$scenario == "recorded", c("dataset_id", "y1", "cap", "x_low", "L", "U", "cells0", "flag", "class")]; z$dataset_id <- sub("^.*lit4__", "", z$dataset_id); z }))
    pr(ks_rows)
    cat(sprintf("S-G3 inputs on the built `miss` data sets (%s): k* flagged?\n", label)); pr(cbind(mf[mf$scenario == "recorded", c("dataset_id", "cap", "flagged")]))
    g3 <- do.call(rbind, lapply(KS_CAPS, function(cp) cbind(cap = cp, kst_sg3(mf[mf$scenario == "recorded" & mf$cap == cp, ])))); cat("S-G3 (not evaluable: too few built data sets):\n"); pr(g3)
    wr(mf, sprintf("miss_flags_%s.tsv", label))
  }
  invisible(NULL)
}
if (!is.null(bias_root)) proc_bias(bias_root, "dry lit4 populations")
if (!is.null(mock_root)) proc_bias(mock_root, "made-up populations")
cat("\ndry run done\n")
