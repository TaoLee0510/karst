# test_kn_start_s5.R -- tests of the runner start/kn_start_s5.R on made-up input (package S, step S4-F: changes C1, C2, C5, C7, C8, C9 at the runner level).
#   Rscript start/tests/test_kn_start_s5.R        (about a minute; runs the method mode on one small made-up data set three times)
# The method's output and the truth are FABRICATED row by row, so every expected value is known by hand. No real data, no simulator library (the `truth` mode, which
# needs it, is not run here; its change C5 is checked through the `score` mode on the files it would write). Exit status 1 if a check fails.
here <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
study <- normalizePath(file.path(dirname(here), "..", ".."))
res <- data.frame(check = character(), ok = logical(), detail = character(), stringsAsFactors = FALSE)
chk <- function(name, ok, detail = "") { res[nrow(res) + 1L, ] <<- list(name, isTRUE(ok), detail); cat(if (isTRUE(ok)) "PASS " else "FAIL ", name, if (nzchar(detail)) paste0("  [", detail, "]") else "", "\n", sep = "") }
near <- function(a, b, tol = 1e-12) isTRUE(length(a) == length(b) && all(abs(a - b) <= tol * pmax(1, abs(b))))
Sys.setenv(KD_NO_MAIN = "1"); source(file.path(study, "start", "kn_start_lib.R"))
tmp <- file.path(tempdir(), "kn_s5_test"); dir.create(tmp, recursive = TRUE)
wt <- function(x, f) utils::write.table(x, f, sep = "\t", quote = FALSE, row.names = FALSE)
rs <- function(args) suppressWarnings(system2(file.path(R.home("bin"), "Rscript"), c("--vanilla", shQuote(file.path(study, "start", "kn_start_s5.R")), args), stdout = TRUE, stderr = TRUE, env = c(paste0("KN_EXTRA_ALLOWED=", tmp), "KD_NO_MAIN=")))
rd <- function(f) utils::read.delim(f, stringsAsFactors = FALSE)

## ---- the score mode: 20 lit1 data sets + 20 r1 controls in the same 20 landscapes, one data set with no karyotype in U (.empty), one with an invalid truth, one with no meta ----
ids_main <- sprintf("m%02d", 1:20); ids_r1 <- sprintf("r%02d", 1:20); id_empty <- "e01"; id_inv <- "i01"; id_nometa <- "n01"
ids <- c(ids_main, ids_r1, id_empty, id_inv, id_nometa)
tab <- data.frame(dataset_task = seq_along(ids), dataset_id = ids, population_id = ids, generator = "abm_karst",
                  condition_id = c(rep(c("MF-K-c1", "G-w0p2"), each = 10), rep("MF-K-c1", 20), "MF-K-c1", "MF-K-c1", "MF-K-c1"), set = "M-F", split = "development",
                  base_seed = c(1:20, 1:20, 21, 22, 23), rate_id = c(rep("lit1", 20), rep("r1", 20), "lit1", "lit1", "lit1"), t0 = 10, n_tp = 2L, interval_days = 11, depth = 220, stringsAsFactors = FALSE)
mdir <- file.path(tmp, "method"); tdir <- file.path(tmp, "truth"); dir.create(mdir); dir.create(tdir)
cfg <- expand.grid(scenario = c("recorded", "unknown"), cap = KS_CAPS, beta_range = c("main", "stable"), stringsAsFactors = FALSE); cfg$beta_hi <- ifelse(cfg$beta_range == "main", KS_BETA_MAIN, KS_BETA_STABLE)
mk_method <- function(id, flag) data.frame(dataset_id = id, label = "2.2.2", y1 = 40, N0 = 220, N1 = 220, cfg["scenario"], cap = cfg$cap, beta_hi = cfg$beta_hi, x_low = 0.1, L = 0.05, U = 0.2, cells0 = 11, ratio = 0.3, flag = flag, class = "3", l_star = 0.0335, beta_range = cfg$beta_range, stringsAsFactors = FALSE)
for (id in c(ids_main, ids_r1, id_inv, id_nometa)) wt(mk_method(id, id %in% ids_r1), file.path(mdir, paste0(id, ".tsv")))      # the r1 controls are all flagged
wt(data.frame(dataset_id = id_empty, note = "no karyotype in U"), file.path(mdir, paste0(id_empty, ".empty.tsv")))
for (id in c(ids_main, ids_r1, id_inv)) wt(data.frame(dataset_id = id, label = "2.2.2", x0 = if (id %in% ids_r1) 0.001 else 0.06, rate_true = 0.9), file.path(tdir, paste0("truth_", id, ".tsv")))
for (id in c(ids_main, ids_r1, id_empty, id_inv)) wt(data.frame(dataset_id = id, mean_rate_t0 = 0.4, mean_rate_t1 = 0.5, div_design = 8, scored = id != id_inv, first_invalid_day = NA_real_), file.path(tdir, paste0("meta_", id, ".tsv")))   # .empty: meta, no truth file
wt(data.frame(population_id = ids, t0 = 10, t1 = 21, d_rec = 8, lambda_real = log(2) * 8, rbar_real = log(2) * 8 / 11, max_rate_ovl = 0.5, max_rate_pp = NA_real_, max_rate_seg = 0.4, status = "ok"), file.path(tmp, "drec.tsv"))
wt(tab, file.path(tmp, "datasets.tsv"))
odir <- file.path(tmp, "score")
st <- rs(c("score", "--datasets", shQuote(file.path(tmp, "datasets.tsv")), "--method-dir", shQuote(mdir), "--truth-dir", shQuote(tdir), "--drec", shQuote(file.path(tmp, "drec.tsv")), "--out", shQuote(odir)))
cat(utils::tail(st, 4), sep = "\n")
chk("S5 score mode ran under the strict guard", is.null(attr(st, "status")) && file.exists(file.path(odir, "gate_summary_recorded.tsv")), paste(utils::tail(st, 1), collapse = " "))
if (file.exists(file.path(odir, "gate_summary_recorded.tsv"))) {
  g <- rd(file.path(odir, "gate_summary_recorded.tsv")); g2 <- rd(file.path(odir, "gate_sg2_recorded.tsv")); g2 <- g2[g2$cap == 1.1, ]
  sc <- rd(file.path(odir, "scored_counts.tsv"))
  chk("C1 runner: S-G1b at cap 1.1 is 1 on the 20 main U+ rows (not 0.5 with the r1 controls pooled in)", near(g$sg1b_value[g$cap == 1.1], 1) && g$sg1b_n_uplus[g$cap == 1.1] == 20L)      # not evaluable (20 < 30 rows) is a separate rule
  chk("C1 runner: S-G2 driver_free share 0 (main data sets only), r1 stratum share 1 with 20 data sets", near(g2$share[g2$stratum == "driver_free"], 0) && near(g2$share[g2$stratum == "r1"], 1) && g2$n_datasets[g2$stratum == "r1"] == 20L)
  t1a <- rd(file.path(odir, "T1_main_all.tsv")); t1k <- rd(file.path(odir, "T1_main_population_kind.tsv")); t1r <- rd(file.path(odir, "T1_main_rate_id.tsv"))
  sel <- function(t, ...) t[t$scenario == "recorded" & t$cap == 1.1 & t$measure == "n_U", ]
  chk("C1 runner: the pooled stratum `all` holds the 20 main rows only; population_kind and rate_id show the r1 controls apart (20 rows each)",
      sel(t1a)$pooled == 20 && sel(t1k)$pooled[sel(t1k)$population_kind == "main"] == 20 && sel(t1k)$pooled[sel(t1k)$population_kind == "r1"] == 20 && sel(t1r)$pooled[sel(t1r)$rate_id == "r1"] == 20)
  chk("C5 runner: the data set with no karyotype in U (.empty, meta present) is kept and counts in the denominators: 21 main data sets scored (20 + the empty one), lit1 stratum has 21, driver_free 21",
      sc$n_scored_main == 21L && sc$n_scored_r1 == 20L && g2$n_datasets[g2$stratum == "lit1"] == 21L && g2$n_datasets[g2$stratum == "driver_free"] == 21L)
  chk("C5 runner: left out = 1 with an invalid truth + 1 with no meta file, counted apart", sc$n_left_out == 2L && sc$n_truth_invalid == 1L && sc$n_no_file == 1L)
  t4 <- rd(file.path(odir, "T4_share_main_all.tsv")); t4 <- t4[t4$scenario == "recorded" & t4$cap == 1.1 & t4$measure == "n_datasets", ]
  chk("C5 runner: T4 counts the empty data set among the 21 main data sets", t4$pooled == 21)
  chk("C8 runner: T7_rate_within.tsv has one line per rate id (r1 apart, lit1) with the flags of the two ranges", { z <- rd(file.path(odir, "T7_rate_within.tsv")); identical(z$rate_id, c("r1", "lit1")) && all(z$within_main) && all(z$within_stable) && identical(z$n_datasets, c(20L, 21L)) })
  tb <- rd(file.path(odir, "T7_cap_rate_id.tsv"))
  chk("C3 runner: T7 (b) files carry scenario, cap and beta_hi columns", all(c("scenario", "cap", "beta_hi") %in% names(tb)) && all(c("recorded", "unknown") %in% tb$scenario))
  t7s <- rd(file.path(odir, "T7_divisions_step_family.tsv"))
  chk("C4 runner: T7 (c) files carry share_step_ok_pp and share_step_ok_seg beside share_step_ok", all(c("share_step_ok", "share_step_ok_pp", "share_step_ok_seg") %in% t7s$measure))
  bk <- rd(file.path(odir, "T1_main_block_id.tsv")); bk <- bk[bk$scenario == "recorded" & bk$cap == 1.1 & bk$measure == "n_U", ]
  chk("C9 runner: a stratum by block_id (family constructor of conditions.tsv): MF-K 10 main rows + G-w0p2 10 main rows; the r1 controls (MF-K-c1) are not in it", setequal(bk$block_id, c("MF-K", "G-w0p2")) && all(bk$pooled == 10), paste(bk$block_id, bk$pooled, collapse = " "))
}

## ---- the bias arm of the score mode: only scored rows (C6), the r1 controls apart (C1) ----------------------------------------------------------------
bid <- c("b1", "b2", "b3", "b4", "k1", "k2")
btab <- data.frame(bias_task = 50001:50006, bias_dataset_id = bid, bias_level = c("s1", "s1", "s1", "s1", "miss", "miss"), bias_kind = c(rep("strength", 4), "miss", "miss"), fair_dataset_id = c("m01", "m02", id_inv, "r01", "m03", "r02"),
                   population_id = c("m01", "m02", id_inv, "r01", "m03", "r02"), design_id = "T2-i1-d2", generator = "abm_karst", condition_id = "G-w0p2", set = "M-F", split = "development", base_seed = c(1, 2, 22, 1, 3, 2),
                   rate_id = c("lit1", "lit1", "lit1", "r1", "lit1", "r1"), t0 = 10, n_tp = 2L, interval_days = 11, depth = 220, stringsAsFactors = FALSE)
bm <- file.path(tmp, "bmethod"); bt <- file.path(tmp, "btruth"); dir.create(bm); dir.create(bt)
for (id in bid) wt(mk_method(id, TRUE), file.path(bm, paste0(id, ".tsv")))
for (id in bid) wt(data.frame(dataset_id = id, label = "2.2.2", x0 = 0.06, rate_true = 0.9, p_t0 = 0.06, q_t0 = 0.01, affected = TRUE, affected_wide = TRUE), file.path(bt, paste0("truth_", id, ".tsv")))
for (id in bid) wt(data.frame(dataset_id = id, mean_rate_t0 = 0.4, mean_rate_t1 = 0.5, div_design = 8, scored = id != "b2", first_invalid_day = NA_real_, status = "built", kstar = if (id %in% c("k1", "k2")) "2.2.2" else NA_character_, bias_level = btab$bias_level[match(id, bid)]), file.path(bt, paste0("meta_", id, ".tsv")))
for (id in bid) wt(data.frame(label = "2.2.2", p_t0 = 0.06, q_t0 = 0.01, affected = TRUE, affected_wide = TRUE), file.path(bt, paste0("affected_", id, ".tsv")))
wt(btab, file.path(tmp, "datasets_bias.tsv"))
odir2 <- file.path(tmp, "score_bias")
st2 <- rs(c("score", "--datasets", shQuote(file.path(tmp, "datasets.tsv")), "--method-dir", shQuote(mdir), "--truth-dir", shQuote(tdir), "--drec", shQuote(file.path(tmp, "drec.tsv")), "--out", shQuote(odir2),
            "--bias-table", shQuote(file.path(tmp, "datasets_bias.tsv")), "--bias-method-dir", shQuote(bm), "--bias-truth-dir", shQuote(bt)))
chk("C6 bias score mode ran", is.null(attr(st2, "status")) && file.exists(file.path(odir2, "bias_scored_bias_kind_bias_level_design_id.tsv")), paste(utils::tail(st2, 1), collapse = " "))
if (file.exists(file.path(odir2, "bias_scored_bias_kind_bias_level_design_id.tsv"))) {
  bs <- rd(file.path(odir2, "bias_scored_bias_kind_bias_level_design_id.tsv")); s1 <- bs[bs$bias_level == "s1", ]; mi <- bs[bs$bias_level == "miss", ]
  chk("C6 per stratum: s1 has 4 built, 2 used (b1, b4), 1 left out for its own truth (b2), 1 for the fair pair (b3: fair data set not scored); miss has 2 built, 2 used",
      s1$n_built == 4L && s1$n_used == 2L && s1$n_left_out_bias_not_scored == 1L && s1$n_left_out_fair_not_scored == 1L && mi$n_built == 2L && mi$n_used == 2L)
  t5c <- rd(file.path(odir2, "T5_shares_level_design_id.tsv")); t5f <- rd(file.path(odir2, "T5_shares_level_design_id_rate_id_generator.tsv"))
  chk("C1 T5: the pooled level x design table holds the main populations only (b1: 1 data set); the finer table shows r1 apart (lit1: 1, r1: 1)", all(t5c$n_sets == 1L) && setequal(t5f$rate_id, c("lit1", "r1")) && all(t5f$n_sets == 1L))
  mf <- rd(file.path(odir2, "miss_flags.tsv"))
  g3 <- rd(file.path(odir2, "gate_sg3_recorded.tsv"))
  chk("C1 S-G3: both miss data sets are in miss_flags.tsv (with rate_id), the r1 one is not counted in the gate (n_built 1, not evaluable)", nrow(mf[mf$cap == 1.1 & mf$scenario == "recorded", ]) == 2L && "rate_id" %in% names(mf) && g3$n_built[g3$cap == 1.1] == 1L)
}

## ---- S4-F3: a bias arm in which no data set has an affected karyotype (truth mode writes no affected_<id>.tsv) ------------------------------------------------
bt0 <- file.path(tmp, "btruth0"); dir.create(bt0)
for (id in bid) { wt(data.frame(dataset_id = id, label = "2.2.2", x0 = 0.06, rate_true = 0.9, p_t0 = 0.06, q_t0 = 0.06, affected = FALSE, affected_wide = FALSE), file.path(bt0, paste0("truth_", id, ".tsv")))
  file.copy(file.path(bt, paste0("meta_", id, ".tsv")), file.path(bt0, paste0("meta_", id, ".tsv"))) }
odir3 <- file.path(tmp, "score_bias0")
st3 <- rs(c("score", "--datasets", shQuote(file.path(tmp, "datasets.tsv")), "--method-dir", shQuote(mdir), "--truth-dir", shQuote(tdir), "--drec", shQuote(file.path(tmp, "drec.tsv")), "--out", shQuote(odir3),
            "--bias-table", shQuote(file.path(tmp, "datasets_bias.tsv")), "--bias-method-dir", shQuote(bm), "--bias-truth-dir", shQuote(bt0)))
chk("S4-F3 score with a bias arm and no affected_<id>.tsv at all runs to the end (no error)", is.null(attr(st3, "status")) && any(grepl("score done", st3)) && length(list.files(bt0, pattern = "^affected_")) == 0L, paste(utils::tail(st3, 2), collapse = " | "))
fair_files <- setdiff(list.files(odir, pattern = "^(T[1-4]|T6|T7|scored_counts|gate_sg2|level_rule)"), character(0))
same <- vapply(fair_files, function(f) file.exists(file.path(odir3, f)) && identical(readLines(file.path(odir, f)), readLines(file.path(odir3, f))), TRUE)
chk("S4-F3 the fair tables (T1 to T4, T6, T7, scored_counts, gate S-G2, level rule) are identical to the run without the bias options", length(fair_files) > 30L && all(same), sprintf("%d files, %d different: %s", length(fair_files), sum(!same), paste(utils::head(fair_files[!same], 3), collapse = " ")))
if (file.exists(file.path(odir3, "T5_affected_level_design_id.tsv"))) {
  t5a <- rd(file.path(odir3, "T5_affected_level_design_id.tsv"))
  chk("S4-F3 T5 share_affected has 0 affected karyotypes and is not evaluable (no share)", all(t5a$n_affected == 0L) && all(!t5a$evaluable) && all(is.na(t5a$share_affected_flagged)))
} else chk("S4-F3 T5 share_affected file written", FALSE)

## ---- the method mode: --y-hi ------------------------------------------------------------------------------------------------------------------
mt <- file.path(tmp, "m"); dir.create(file.path(mt, "data", "abm_karst"), recursive = TRUE)
cn <- cbind(t0 = c(200, 10, 5, 0, 0), t1 = c(100, 10, 5, 100, 5)); rownames(cn) <- c("2.2.2", "3.2.2", "2.3.2", "2.2.3", "1.2.2")
saveRDS(list(counts = cn), file.path(mt, "data", "abm_karst", "x1.rds"))
wt(data.frame(dataset_task = 1L, dataset_id = "x1", population_id = "px", generator = "abm_karst", condition_id = "G-w0p2", set = "M-G controls", split = "development", base_seed = 1L, rate_id = "lit1", t0 = 10, n_tp = 2L, interval_days = 11, depth = 220), file.path(mt, "datasets.tsv"))
wt(data.frame(population_id = "px", t0 = 10, t1 = 21, d_rec = 8, status = "ok"), file.path(mt, "drec.tsv"))
run_m <- function(sub, extra = character(0)) { o <- file.path(mt, sub); st <- rs(c("method", "--datasets", shQuote(file.path(mt, "datasets.tsv")), "--data-root", shQuote(file.path(mt, "data")), "--drec", shQuote(file.path(mt, "drec.tsv")), "--out", shQuote(o), extra)); list(st = st, f = file.path(o, "x1.tsv")) }
a <- run_m("a"); b <- run_m("b", c("--y-hi", format(ks_step_bound(KS_G_HI), digits = 17))); cc <- run_m("c", c("--y-hi", "0.2")); d <- run_m("d", c("--y-hi", "-1"))
chk("C7 method mode ran with and without --y-hi", file.exists(a$f) && file.exists(b$f) && file.exists(cc$f), paste(utils::tail(a$st, 1), collapse = " "))
if (file.exists(a$f) && file.exists(b$f) && file.exists(cc$f)) {
  ra <- rd(a$f); rb <- rd(b$f); rc <- rd(cc$f)
  chk("C7 the default y_hi (0.1 ln 2 g_hi = 0.0899266, the note's 0.089927 at 0.1 day) gives exactly the output of passing it: identical files", identical(ra, rb) && nrow(ra) > 0L)
  chk("C7 a longer step (--y-hi 0.2) changes the output and never raises a lower end", !identical(ra, rc) && all(rc$L <= ra$L + 1e-15) && any(rc$L < ra$L - 1e-12), sprintf("max change %.3g", max(abs(ra$L - rc$L))))
}
## ---- the method mode on a run with an empty data set in the middle (S4-F2, bug 1): no karyotype in U must give <id>.empty.tsv, not a crash -------------------------------
cn2 <- cbind(t0 = c(200, 10, 5, 3, 0), t1 = c(100, 10, 5, 0, 0)); rownames(cn2) <- rownames(cn)           # y0 = 0 and y1 >= 1 holds for no karyotype: U is empty
saveRDS(list(counts = cn2), file.path(mt, "data", "abm_karst", "x2.rds")); invisible(file.copy(file.path(mt, "data", "abm_karst", "x1.rds"), file.path(mt, "data", "abm_karst", "x3.rds")))
wt(data.frame(dataset_task = 1:3, dataset_id = c("x1", "x2", "x3"), population_id = "px", generator = "abm_karst", condition_id = "G-w0p2", set = "M-G controls", split = "development", base_seed = 1L, rate_id = "lit1", t0 = 10, n_tp = 2L, interval_days = 11, depth = 220), file.path(mt, "datasets3.tsv"))
run_3 <- function(sub, rows) { o <- file.path(mt, sub); st <- rs(c("method", "--datasets", shQuote(file.path(mt, "datasets3.tsv")), "--data-root", shQuote(file.path(mt, "data")), "--drec", shQuote(file.path(mt, "drec.tsv")), "--out", shQuote(o), "--rows", rows)); list(st = st, o = o) }
e3 <- run_3("e3", "1-3"); e1 <- run_3("e1", "1-1"); e13 <- run_3("e13", "3-3")
chk("S4-F2 method mode runs through a data set with no karyotype in U in the middle of the rows (no crash)", is.null(attr(e3$st, "status")) && any(grepl("method done", e3$st)), paste(utils::tail(e3$st, 1), collapse = " "))
ef <- file.path(e3$o, "x2.empty.tsv")
chk("S4-F2 the empty data set gets x2.empty.tsv in the workaround's format (dataset_id, note = 'no karyotype in U') and no x2.tsv",
    file.exists(ef) && identical(readLines(ef), c("dataset_id\tnote", "x2\tno karyotype in U")) && !file.exists(file.path(e3$o, "x2.tsv")))
chk("S4-F2 the two data sets around it have the output of running each alone (the blocks of the S5a workaround): identical files",
    file.exists(file.path(e3$o, "x1.tsv")) && file.exists(file.path(e3$o, "x3.tsv")) && identical(rd(file.path(e3$o, "x1.tsv")), rd(file.path(e1$o, "x1.tsv"))) && identical(rd(file.path(e3$o, "x3.tsv")), rd(file.path(e13$o, "x3.tsv"))) &&
      identical(rd(file.path(e3$o, "x1.tsv"))[names(rd(file.path(e3$o, "x1.tsv"))) != "dataset_id"], rd(file.path(e3$o, "x3.tsv"))[names(rd(file.path(e3$o, "x3.tsv"))) != "dataset_id"]) && !any(grepl("^skipped_", list.files(e3$o))))
chk("S4-F2 the output of the data set with U carries both rate ranges (main, stable) as before", { z <- rd(file.path(e3$o, "x1.tsv")); setequal(z$beta_range, c("main", "stable")) && nrow(z) > 0L })

## ---- S4-F2 bug 2 against the S5a record: the seven long_1080d data sets (Lambda_hi = 971.2, unknown) give the S5a patched output -------------------------------------------
s5a <- file.path(study, "results", "s5a")
if (dir.exists(file.path(s5a, "method_fixed")) && dir.exists(file.path(s5a, "adapted", "data", "TB-O"))) {
  ids7 <- unique(rd(file.path(s5a, "method_fixed", "overflow_rows.tsv"))$dataset_id)
  chk("S4-F2 S5a: the overflow list holds the seven long_1080d data sets", length(ids7) == 7L && all(grepl("_long_500_700_1080d$", ids7)))
  n_na <- 0L; n_row <- 0L; ok_l <- TRUE; ok_cols <- TRUE; ok_fc <- TRUE; ok_oth <- TRUE; maxd <- 0
  for (id in ids7) {
    cn7 <- readRDS(file.path(s5a, "adapted", "data", "TB-O", paste0(id, ".rds")))$counts
    fx <- utils::read.delim(file.path(s5a, "method_fixed", paste0(id, ".tsv")), stringsAsFactors = FALSE, colClasses = c(label = "character", class = "character"))
    og <- utils::read.delim(file.path(s5a, "method", paste0(id, ".tsv")), stringsAsFactors = FALSE, colClasses = c(label = "character", class = "character"))
    lam7 <- unique(fx$lambda_hi[fx$scenario == "unknown"])
    out <- do.call(rbind, lapply(c(main = KS_BETA_MAIN, stable = KS_BETA_STABLE), function(bh) { z <- ks_backproject(cn7, KS_CAPS, c(unknown = lam7), bh, ks_step_bound()); z$beta_range <- rep(if (bh == KS_BETA_MAIN) "main" else "stable", nrow(z)); z }))
    k <- paste(out$label, out$cap, out$beta_range, out$scenario); kf <- paste(fx$label, fx$cap, fx$beta_range, fx$scenario)
    fo <- fx[match(k, kf), ]; oo <- og[match(k, kf), ]; isna <- is.na(oo$L)
    n_na <- n_na + sum(isna); n_row <- n_row + nrow(out)
    ok_l <- ok_l && setequal(k, kf) && !anyNA(out$L) && !anyNA(out$class)
    for (cn_ in c("L", "cells0", "D", "ratio", "L_star")) { dd <- abs(out[[cn_]][isna] - fo[[cn_]][isna]); maxd <- max(maxd, dd); ok_cols <- ok_cols && all(dd <= 1e-30) }     # patched: 0; the library's own value is below 1e-30 (ceiling 1.2e-40 cells)
    ok_fc <- ok_fc && all(out$flag[isna] == fo$flag[isna]) && all(out$class[isna] == fo$class[isna])
    ok_oth <- ok_oth && all(abs(out$L[!isna] - fo$L[!isna]) <= 1e-12 * pmax(1e-300, abs(fo$L[!isna]))) && all(out$class[!isna] == fo$class[!isna]) && all(out$flag[!isna] == fo$flag[!isna])
  }
  chk("S4-F2 S5a: the library now returns every row (no NA in L or class) for the seven data sets", ok_l, sprintf("%d rows", n_row))
  chk("S4-F2 S5a: the 2,576 rows that were NA give L, cells0, D, ratio, L* equal to the patched values (0) to 1e-30", n_na == 2576L && ok_cols, sprintf("%d rows were NA, largest difference %.3g", n_na, maxd))
  chk("S4-F2 S5a: flag and class of those rows equal the patched output (flag FALSE, class 0)", ok_fc)
  chk("S4-F2 S5a: the other rows of the seven data sets equal the S5a output (the library's own values) to 1e-12", ok_oth)
} else cat("SKIP S4-F2 S5a comparison: results/s5a is not on this machine\n")

## ---- S4-F4: the skip file of a method call has a name of its own (two calls in the same second must not overwrite each other) ------------------------------------------
sk <- file.path(tmp, "sk"); dir.create(file.path(sk, "data", "abm_karst"), recursive = TRUE); invisible(file.copy(file.path(mt, "data", "abm_karst", "x1.rds"), file.path(sk, "data", "abm_karst", "y1.rds")))
wt(data.frame(dataset_task = 1:4, dataset_id = c("y1", "y2", "y3", "y4"), population_id = "px", generator = "abm_karst", condition_id = "G-w0p2", set = "M-G controls", split = "development", base_seed = 1L, rate_id = "lit1", t0 = 10, n_tp = 2L, interval_days = 11, depth = 220), file.path(sk, "datasets.tsv"))   # y2 to y4 have no data-set file: three skip records
skr <- function(rows, out = "sksame", extra = character(0)) rs(c("method", "--datasets", shQuote(file.path(sk, "datasets.tsv")), "--data-root", shQuote(file.path(sk, "data")), "--drec", shQuote(file.path(mt, "drec.tsv")), "--out", shQuote(file.path(sk, out)), "--rows", rows, extra))
t_a <- Sys.time(); r1 <- skr("2-3"); r2 <- skr("4-4"); same_sec <- format(t_a, "%H%M%S") == format(Sys.time(), "%H%M%S")      # (the two calls usually share a second only if the machine is fast; the names do not depend on it)
sf <- list.files(file.path(sk, "sksame"), pattern = "^skipped_")
chk("S4-F4 two method calls over different rows into one folder keep both skip files, named by their rows (skipped_rows2-3.tsv, skipped_rows4-4.tsv)", setequal(sf, c("skipped_rows2-3.tsv", "skipped_rows4-4.tsv")), paste(sf, collapse = " "))
if (length(sf) == 2L) {
  s23 <- rd(file.path(sk, "sksame", "skipped_rows2-3.tsv")); s44 <- rd(file.path(sk, "sksame", "skipped_rows4-4.tsv"))
  chk("S4-F4 the records are the ones of each call (y2, y3 in the first; y4 in the second): none lost", setequal(s23$dataset_id, c("y2", "y3")) && setequal(s44$dataset_id, "y4"))
}
r3 <- rs(c("method", "--datasets", shQuote(file.path(sk, "datasets.tsv")), "--data-root", shQuote(file.path(sk, "data")), "--drec", shQuote(file.path(mt, "drec.tsv")), "--out", shQuote(file.path(sk, "sknorows"))))
sf3 <- list.files(file.path(sk, "sknorows"), pattern = "^skipped_")
chk("S4-F4 without --rows the name carries the Slurm array task id (or none) and the process id; a skip file is written once", length(sf3) == 1L && grepl("^skipped_task[0-9A-Za-z]+_pid[0-9]+[.]tsv$", sf3) && nrow(rd(file.path(sk, "sknorows", sf3))) == 3L, paste(sf3, collapse = " "))

chk("C7 a non-positive --y-hi is refused", !is.null(attr(d$st, "status")) && any(grepl("y-hi", d$st)))
unlink(tmp, recursive = TRUE)
nf <- sum(!res$ok); cat(sprintf("\n%d of %d checks pass\n", nrow(res) - nf, nrow(res))); if (nf) quit(status = 1L)
