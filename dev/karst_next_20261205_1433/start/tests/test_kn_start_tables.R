# test_kn_start_tables.R -- tests of the scoring functions start/kn_start_tables.R on made-up truth with answers known by hand
# (package S, step S4; note 8).
#   Rscript start/tests/test_kn_start_tables.R        (a few seconds)
# Reads: start/kn_start_lib.R, start/kn_start_tables.R. Writes nothing. The method output is FABRICATED row by row (no method is run), so that every
# expected value below can be checked by hand; the numbers in comments are the hand calculations. Exit status 1 if a check fails.
here <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
study <- normalizePath(file.path(dirname(here), "..", ".."))
source(file.path(study, "start", "kn_start_lib.R")); source(file.path(study, "start", "kn_start_tables.R"))
res <- data.frame(check = character(), ok = logical(), detail = character(), stringsAsFactors = FALSE)
chk <- function(name, ok, detail = "") { res[nrow(res) + 1L, ] <<- list(name, isTRUE(ok), detail); cat(if (isTRUE(ok)) "PASS " else "FAIL ", name, if (nzchar(detail)) paste0("  [", detail, "]") else "", "\n", sep = "") }
near <- function(a, b, tol = 1e-12) isTRUE(length(a) == length(b) && all(abs(a - b) <= tol * pmax(1, abs(b))))
get1 <- function(tab, measure, col = "median") tab[[col]][tab$measure == measure]

## ---- a hand-made case: 4 data sets in 3 base landscapes ---------------------------------------------------------------------
# landscape 1: data sets A1, A2; landscape 2: B1; landscape 3: C1.  One configuration (recorded, cap 1.1, main range). N0 = N1 = 100.
mk <- function(ds, label, y1, L, U, x0, cls, ratio = 0, flag = FALSE, cap = 1.1, scen = "recorded", bh = 0.01, l_star = 0.0335, rate = NA_real_) {
  data.frame(dataset_id = ds, label = label, y1 = y1, N0 = 100, N1 = 100, cap = cap, scenario = scen, beta_hi = bh, x_low = y1 / 200, L = L, U = U, cells0 = L * 100, ratio = ratio, flag = flag,
             class = cls, l_star = l_star, x0 = x0, rate_true = rate, stringsAsFactors = FALSE)
}
rows <- rbind(
  mk("A1", "r1", 1, 0.00, 0.02, 0.010, "1"), mk("A1", "r2", 5, 0.03, 0.02, 0.040, "2b", ratio = 0.6), mk("A1", "r3", 4, 0.01, 0.02, 0.015, "2a", ratio = 0.3),
  mk("A2", "r4", 1, 0.00, 0.02, 0.030, "0"), mk("A2", "r5", 2, 0.00, 0.02, 0.000, "1"),
  mk("B1", "b1", 1, 0.00, 0.02, 0.005, "0"), mk("B1", "b2", 6, 0.012, 0.02, 0.010, "3", ratio = 0.5, flag = TRUE, rate = 0.9),
  mk("C1", "c1", 1, 0.00, 0.02, 0.010, "1"), mk("C1", "c2", 3, 0.00, 0.05, 0.040, "1"))
ds <- data.frame(dataset_id = c("A1", "A2", "B1", "C1"), base_seed = c(1, 1, 2, 3), rate_id = c("lit1", "lit1", "lit2", "lit3"), interval_days = 11, depth = 100, generator = "abm_karst",
                 group = c("driver_free", "driver_free", "driver", "driver_free"), family = "G", scored = c(TRUE, TRUE, TRUE, TRUE), rbar_real = 0.5, stringsAsFactors = FALSE)
truth <- rows[c("dataset_id", "label", "x0", "rate_true")]
out <- rows[setdiff(names(rows), c("x0", "rate_true"))]
sc <- kst_prepare(out, ds, truth)
chk("0 kst_prepare joins the strata and the truth; a karyotype missing from the truth has the start 0", nrow(sc) == 9L && all(c("base_seed", "x0", "rate_true", "rbar_real") %in% names(sc)) &&
    near(kst_prepare(out, ds, truth[-1L, ])$x0[kst_prepare(out, ds, truth[-1L, ])$label == "r1"], 0))
chk("0 kst_scored leaves out data sets whose truth is invalid and counts them", { d2 <- ds; d2$scored[2L] <- FALSE; z <- kst_scored(d2); z$n_left_out == 1L && nrow(z$ds) == 3L && z$n_kept == 3L })

## T1: contain = L <= x0 <= U.  Landscape 1 (5 rows r1..r5): r1 yes, r2 no (x0 .04 > U), r3 yes, r4 no, r5 yes -> 3/5; landscape 2 (b1 yes, b2 no: L .012 > x0 .010) -> 1/2; landscape 3 -> 2/2.
# landscape 3 (c1, c2): both contained -> 1. Per landscape (0.6, 0.5, 1): median 0.6; 10% point 0.5 + 0.2 (0.6 - 0.5) = 0.52; 90% point 0.6 + 0.8 (1 - 0.6) = 0.92; pooled 6/9.
t1 <- kst_t1(sc)
chk("T1 containment of U: per landscape (0.6, 0.5, 1): median 0.6, p10 0.52, p90 0.92, pooled 6/9", near(c(get1(t1, "contain_U"), get1(t1, "contain_U", "p10"), get1(t1, "contain_U", "p90"), get1(t1, "contain_U", "pooled")), c(0.6, 0.52, 0.92, 6 / 9)) && get1(t1, "contain_U", "n_landscapes") == 3L)
# lower side over U+ (L > 0: r2, r3, b2): r2 L .03 <= x0 .04 yes, r3 yes, b2 .012 <= .010 no. Landscape 1: 2/2 = 1; landscape 2: 0/1 = 0; landscape 3: no U+ (left out). median 0.5, pooled 2/3.
chk("T1 lower side over U+: landscapes (1, 0), the landscape without U+ is left out: median 0.5, n_landscapes 2, pooled 2/3", near(c(get1(t1, "lower_Uplus"), get1(t1, "lower_Uplus", "pooled")), c(0.5, 2 / 3)) && get1(t1, "lower_Uplus", "n_landscapes") == 2L)
# upper side over U (x0 <= U): landscape 1: r1 yes, r2 no, r3 yes, r4 no (.03 > .02), r5 yes -> 0.6; landscape 2: 2/2; landscape 3: 2/2; median 1; pooled 6/9? c2 x0 .04 <= .05 yes -> (3 + 2 + 2)/9
chk("T1 upper side: landscapes (0.6, 1, 1): median 1; pooled 7/9", near(c(get1(t1, "upper_U"), get1(t1, "upper_U", "pooled")), c(1, 7 / 9)))
chk("T1 counts: rows of U per landscape (5, 2, 2): median 2, pooled 9; U+ rows 3 in total", get1(t1, "n_U") == 2 && get1(t1, "n_U", "pooled") == 9 && get1(t1, "n_Uplus", "pooled") == 3)
t1b <- kst_t1(sc, by = "rate_id")
chk("T1 by a stratum column (rate_id): lit1 holds landscape 1 only, pooled 3/5", near(t1b$pooled[t1b$measure == "contain_U" & t1b$rate_id == "lit1"], 0.6) && near(t1b$median[t1b$measure == "contain_U" & t1b$rate_id == "lit2"], 0.5))
# a point exactly on L or on U counts as contained (L <= x0 <= U)
e <- kst_t1(kst_prepare(mk("E1", "e", 3, 0.02, 0.05, 0.02, "2a"), data.frame(dataset_id = "E1", base_seed = 9), data.frame(dataset_id = "E1", label = "e", x0 = 0.02, rate_true = 1)))
chk("T1 the edges count: x0 = L is contained", get1(e, "contain_U") == 1)
e2 <- kst_t1(kst_prepare(mk("E1", "e", 3, 0.02, 0.05, 0.05, "2a"), data.frame(dataset_id = "E1", base_seed = 9), data.frame(dataset_id = "E1", label = "e", x0 = 0.05, rate_true = 1)))
chk("T1 the edges count: x0 = U is contained", get1(e2, "contain_U") == 1)

## T2: classes (U: r1 1, r2 2b, r3 2a, r4 0, r5 1, b1 0, b2 3, c1 1, c2 1 -> pooled: 0: 2/9, 1: 4/9, 2a: 1/9, 2b: 1/9, 3: 1/9); R (y1 >= 3: r2, r3, b2, c2): 2b, 2a, 3, 1 -> 1/4 each
dsum <- kst_dataset_summary(out, ds)
t2 <- kst_t2(sc, dsum)
chk("T2 class shares of U, pooled: 0: 2/9, 1: 4/9, 2a: 1/9, 2b: 1/9, 3: 1/9", near(vapply(KST_CLASSES, function(k) get1(t2$classes, paste0("U_class_", k), "pooled"), 1), c(2, 4, 1, 1, 1) / 9))
chk("T2 class shares of R (y1 >= 3), pooled: 1, 2a, 2b, 3 at 1/4 each, class 0 none", near(vapply(KST_CLASSES, function(k) get1(t2$classes, paste0("R_class_", k), "pooled"), 1), c(0, 1, 1, 1, 1) / 4))
chk("T2 U+ per data set (A1 2, A2 0, B1 1, C1 0): mean 0.75, median 0.5, share with U+ 0.5 (pooled)", near(c(get1(t2$uplus, "n_Uplus_mean", "pooled"), get1(t2$uplus, "n_Uplus_p50", "pooled"), get1(t2$uplus, "share_with_Uplus", "pooled")), c(0.75, 0.5, 0.5)))
chk("T2 width: N0 L over U+ = (3, 1, 1.2): median 1.2; log10(U / L) over class 2a (r3: 0.02 / 0.01) = 0.30103", near(c(get1(t2$widths, "cells0_Uplus_q50", "pooled"), get1(t2$widths, "log10_U_over_L_2a_q50", "pooled")), c(1.2, log10(2))))
chk("T2 classes 2b and 3 are not in the width (their L > U): the 2a count is 1", get1(t2$widths, "n_2a", "pooled") == 1)

## T3: majors (y1 / N1 >= 0.01 and y1 >= 3): r2 (0.05 > U 0.02), r3 (0.04 > 0.02), b2 (0.06 > 0.02), c2 (0.03 in [0.00, 0.05]) -> excluded 3/4; landscapes: 1: 1, 2: 1, 3: 0 -> median 1.
t3 <- kst_t3(sc)
chk("T3 the default's centre: 3 of 4 majors excluded (all above U); landscapes (1, 1, 0): median 1, pooled 0.75; none excluded from below", near(c(get1(t3, "excluded"), get1(t3, "excluded", "pooled"), get1(t3, "excluded_below", "pooled")), c(1, 0.75, 0)))

## T4: flags. One flagged karyotype (b2 in B1): its true start 0.010 < l* 0.0335; its true rate 0.9 > 1.1 x 0.5 = 0.55
t4 <- kst_t4(sc, dsum)
chk("T4 share of data sets with a flag: 1 of 4 pooled; landscapes (0, 1, 0): median 0", near(c(get1(t4$share, "share_flagged", "pooled"), get1(t4$share, "share_flagged")), c(0.25, 0)))
f <- t4$flagged
chk("T4 the flagged karyotype: start below l* (start_ge_lstar FALSE) and rate above the cap x realised rate (TRUE)", nrow(f) == 1L && f$start_ge_lstar == "FALSE" && f$rate_gt_cap_rbar == "TRUE" && f$n == 1L)

## T6: ratio >= 0.5 over U+: r2 (0.6) yes, r3 (0.3) no, b2 (0.5, equal) yes. Data sets with it: A1, B1 -> 2/4. 2 x 2 over U: (ratio >= .5, flagged): (T, F) 1 (r2), (T, T) 1 (b2), (F, F) 7.
t6 <- kst_t6(sc, dsum)
chk("T6 share of data sets with a ratio of at least 0.5 (U+ only): 2 of 4 pooled", near(get1(t6$share_sets, "share_ratio_ge_half", "pooled"), 0.5))
tb <- t6$table2x2
chk("T6 the 2 x 2 table over U: (ratio >= 0.5, not flagged) 1, (ratio >= 0.5, flagged) 1, (ratio < 0.5, not flagged) 7", tb$n[tb$ratio_ge_half & !tb$flagged] == 1L && tb$n[tb$ratio_ge_half & tb$flagged] == 1L && tb$n[!tb$ratio_ge_half & !tb$flagged] == 7L && sum(tb$n) == 9L)
chk("T6 ratio quantiles over U+ (0.6, 0.3, 0.5): median 0.5", near(get1(t6$ratio, "ratio_q50", "pooled"), 0.5))

## T7: divisions and step (data-set level), the cap (karyotype level)
ds7 <- ds; ds7$lambda_real <- c(5, 10, 9.8, 20); ds7$interval_days <- 11; ds7$div_design <- c(7, 14, 14.3, 40); ds7$max_rate_ovl <- c(0.5, 0.9, 0.95, 1.0); ds7$max_rate_pp <- ds7$max_rate_seg <- NA_real_
# Lambda_hi unknown at 11 days = ln 2 x 1.29737 x 11 = 9.8919: realised (5, 10, 9.8, 20) -> ok for 5 and 9.8 (and not 10, 20): share 0.5.  Design's own ln 2 x (7, 14, 14.3, 40) = 4.85, 9.70, 9.91, 27.7 -> ok 4.85, 9.70: 0.5.
# step bound ln 2 x g_hi = 0.89927 per day: (0.5, 0.9, 0.95, 1.0) -> ok 0.5 and 0.9? 0.9 > 0.89927 no -> only 0.5: 1/4
t7 <- kst_t7_divisions_step(ds7)
chk("T7 (a): realised Lambda at most Lambda_hi (unknown, 11 days = 9.8919): 2 of 4; the design's own number 2 of 4", near(c(get1(t7, "share_lambda_ok", "pooled"), get1(t7, "share_lambda_design_ok", "pooled")), c(0.5, 0.5)))
chk("T7 (c): the realised rate between thinnings (max_rate_ovl, the default) at most ln 2 g_hi = 0.89927 per day: 1 of 4 (0.9 is above); another column can be named", near(get1(t7, "share_step_ok", "pooled"), 0.25) && is.na(get1(kst_t7_divisions_step(ds7, step_col = "max_rate_pp"), "share_step_ok", "pooled")))
chk("T7 (d): the rate id against beta_hi (main 0.01): all five rate ids lie inside; the stable-line range 0.00174 excludes lit3 and lit4", all(kst_t7_rate_within(c("r1", "lit1", "lit2", "lit3", "lit4"))) && identical(unname(kst_t7_rate_within(c("lit2", "lit3", "lit4"), 0.00174)), c(TRUE, FALSE, FALSE)))
ds_x <- ds; ds_x$mean_rate_t0 <- 0.4; ds_x$mean_rate_t1 <- 1.0
# only b2 has a stored rate (0.9): R rows are r2, r3, b2, c2, so without the other rates the share is NA, not 0
c7 <- kst_t7_cap(kst_prepare(out, ds_x, truth))
chk("T7 (b): rows without a stored rate are not counted as 0: R rows r2, r3, b2, c2 and only b2 has a rate, so the share is NA", is.na(get1(c7, "R_exceeds_realised", "pooled")))
rate_of <- c(r1 = 0.2, r2 = 0.9, r3 = 0.3, r4 = 0.6, r5 = 0.1, b1 = 0.2, b2 = 0.9, c1 = 0.2, c2 = 0.7)
truth2 <- truth; truth2$rate_true <- unname(rate_of[truth2$label])
c7 <- kst_t7_cap(kst_prepare(out, ds_x, truth2))
# realised rate 0.5 -> 1.1 x 0.5 = 0.55: R rows r2 (0.9) yes, r3 (0.3) no, b2 (0.9) yes, c2 (0.7) yes -> 3/4; U+ rows r2, r3, b2 -> 2/3
chk("T7 (b): with a rate on every row, R rows above 1.1 x 0.5 = 0.55: 3 of 4 (r2, b2, c2); U+ rows above: 2 of 3 (r2, b2)", near(c(get1(c7, "R_exceeds_realised", "pooled"), get1(c7, "Uplus_exceeds_realised", "pooled")), c(0.75, 2 / 3)))
# mean rate at T0 = 0.4 -> 0.44: R rows r2 (0.9), r3 (0.3 no), b2, c2 -> 3/4; mean rate at T1 = 1.0 -> 1.1: none
chk("T7 (b) beside: against the mean true rate at T0 (0.44) 3 of 4; at T1 (1.1) none", near(get1(c7, "R_exceeds_meanrate_t0", "pooled"), 3 / 4) && near(get1(c7, "R_exceeds_meanrate_t1", "pooled"), 0))

## T5: capture-weight levels
bds <- data.frame(dataset_id = c("b1", "b2", "b3", "b4"), fair_dataset_id = c("f1", "f2", "f3", "f4"), level = "s1", design_id = "T2-i1-d2", rate_id = "lit1", generator = "abm_karst", base_seed = c(1, 1, 2, 3), stringsAsFactors = FALSE)
mkb <- function(ds, label, y1, flag, p, q, aff, wide, l_star = 0.0335) data.frame(dataset_id = ds, label = label, y1 = y1, N0 = 220, N1 = 220, cap = 1.1, scenario = "recorded", beta_hi = 0.01, L = 0.04, U = 0.02, flag = flag, l_star = l_star,
                                                                                    p_t0 = p, q_t0 = q, affected = aff, affected_wide = wide, stringsAsFactors = FALSE)
scb <- rbind(mkb("b1", "k1", 40, TRUE, 0.05, 0.01, TRUE, TRUE), mkb("b2", "k2", 40, TRUE, 0.02, 0.01, FALSE, FALSE), mkb("b3", "k3", 40, TRUE, 0.05, 0.05, FALSE, FALSE), mkb("b4", "k4", 5, FALSE, 0.05, 0.01, TRUE, TRUE))
outf <- rbind(mkb("f1", "k1", 40, TRUE, NA, NA, FALSE, FALSE), mkb("f3", "k3", 40, TRUE, NA, NA, FALSE, FALSE), mkb("f2", "k9", 3, FALSE, NA, NA, FALSE, FALSE))[names(scb)[1:12]]
aff <- data.frame(dataset_id = c("b1", "b4", "b2"), label = c("k1", "k4", "k7"), affected = c(TRUE, TRUE, FALSE), affected_wide = c(TRUE, TRUE, TRUE), stringsAsFactors = FALSE)
chk("T5 the readings: false if p < l* or q >= p; right_affected; right_wide_only; under_captured",
    identical(kst_flag_reading(c(0.05, 0.02, 0.05, 0.05, 0.05), c(0.01, 0.01, 0.05, 0.01, 0.01), 0.0335, c(TRUE, FALSE, FALSE, FALSE, FALSE), c(TRUE, FALSE, FALSE, TRUE, FALSE)),
              c("right_affected", "false", "false", "right_wide_only", "under_captured")))
t5 <- kst_t5(scb, bds, outf, aff)
chk("T5 shares of data sets: flagged 3/4, with a false flag 2/4 (b2: p below l*; b3: q = p), paired fair data sets flagged 2/4 (f1, f3), paired difference 0.25",
    near(c(t5$shares$share_flagged, t5$shares$share_false_flagged, t5$shares$share_fair_flagged, t5$shares$paired_difference), c(0.75, 0.5, 0.5, 0.25)))
rd <- t5$readings
chk("T5 flagged karyotypes by reading: false 2, right_affected 1", rd$n[rd$reading == "false"] == 2L && rd$n[rd$reading == "right_affected"] == 1L && sum(rd$n) == 3L)
sa <- t5$share_affected
chk("T5 affected karyotypes: 2 (k1 flagged, k4 not), the wide set 3 (k7 too; flagged 1); fewer than 30 from 10 landscapes: not evaluable, counts only (share NA)",
    sa$n_affected == 2L && sa$n_affected_flagged == 1L && sa$n_affected_wide == 3L && sa$n_affected_wide_flagged == 1L && !sa$evaluable && is.na(sa$share_affected_flagged))
# evaluable: 40 affected karyotypes in 40 data sets of 12 landscapes, 24 flagged
nb <- 40L; bds2 <- data.frame(dataset_id = paste0("g", 1:nb), fair_dataset_id = paste0("h", 1:nb), level = "s2", design_id = "T2-i2-d2", rate_id = "lit2", generator = "abm_alfak", base_seed = rep(1:12, length.out = nb), stringsAsFactors = FALSE)
aff2 <- data.frame(dataset_id = bds2$dataset_id, label = "k", affected = TRUE, affected_wide = TRUE, stringsAsFactors = FALSE)
scb2 <- do.call(rbind, lapply(1:24, function(i) mkb(bds2$dataset_id[i], "k", 40, TRUE, 0.05, 0.01, TRUE, TRUE)))
t52 <- kst_t5(scb2, bds2, scb2[0, ], aff2)
chk("T5 evaluable at 40 affected from 12 landscapes: share flagged 24/40 = 0.6 (all affected karyotypes in the denominator)", t52$share_affected$evaluable && near(t52$share_affected$share_affected_flagged, 0.6) && t52$share_affected$n_landscapes == 12L)

## ---- the gate, on a fabricated set of 22 landscapes x 5 data sets -------------------------------------------------------------
nl <- 22L
dsg <- do.call(rbind, lapply(seq_len(nl), function(l) data.frame(dataset_id = sprintf("L%02d_%d", l, 1:5), base_seed = l, rate_id = c("lit1", "lit2", "lit3", "lit4", "r1"), interval_days = 11, depth = 220,
                                                                 generator = "abm_karst", group = if (l %% 2L == 0L) "driver" else "driver_free", family = "G", scored = TRUE, stringsAsFactors = FALSE)))
mkg <- function(cap, u_plus_ok = rep(TRUE, nrow(dsg)), flagged = character(0), u_up = 0.02, x0_in = TRUE, n_zero = 30L) {
  rows <- lapply(seq_len(nrow(dsg)), function(i) {
    id <- dsg$dataset_id[i]
    a <- mk(id, "up", 5, if (u_plus_ok[i]) 0.01 else 0.03, u_up, 0.015, if (id %in% flagged) "3" else "2a", flag = id %in% flagged, cap = cap)       # a U+ row; L <= x0 = 0.015 when u_plus_ok
    b <- do.call(rbind, lapply(seq_len(n_zero), function(k) mk(id, paste0("zero", k), 1, 0, u_up, if (x0_in) 0.01 else 0.5, "1", cap = cap)))      # L = 0 rows: easy to contain
    rbind(a, b)
  })
  do.call(rbind, rows)
}
og <- rbind(mkg(1.1, flagged = "L01_1"), mkg(1.3, u_plus_ok = !(dsg$base_seed %in% 1:12)), { z <- mkg(2); z$L <- 0; z$flag <- FALSE; z$class <- "0"; z }, mkg(4, u_up = 0.005))
tg <- og[c("dataset_id", "label", "x0")]; og$x0 <- NULL; og$rate_true <- NULL
scg <- kst_prepare(og, dsg, tg); dsg_sum <- kst_dataset_summary(og, dsg)
# fabricated miss data: 40 built data sets from 12 landscapes; flagged share 0.6 at cap 1.1 (24 of 40); the others do not matter
mkm <- function(n_flag, n = 40L, nl2 = 12L) data.frame(dataset_id = paste0("m", 1:n), base_seed = rep(1:nl2, length.out = n), kstar = "ks", stringsAsFactors = FALSE)[seq_len(n), ]
miss_ds <- mkm(24); og_m <- do.call(rbind, lapply(1:24, function(i) mk(miss_ds$dataset_id[i], "ks", 30, 0.04, 0.02, 0, "3", flag = TRUE, cap = 1.1))); og_m <- rbind(og_m, mk("m30", "other", 30, 0.04, 0.02, 0, "3", flag = TRUE, cap = 1.1))
mf <- kst_miss_flags(og_m, miss_ds, unique(rbind(og[KST_CFG], og_m[KST_CFG])))
chk("S-G3 inputs: kst_miss_flags marks k* flagged where it has a flagged row; a built data set without a row for k* counts as not flagged (24 of 40 at cap 1.1; none at the other caps)",
    sum(mf$flagged[mf$cap == 1.1]) == 24L && sum(mf$flagged[mf$cap != 1.1]) == 0L && nrow(mf[mf$cap == 1.1, ]) == 40L)
gt <- kst_gate(scg, dsg_sum, mf)
s <- gt$summary
chk("S-G1: caps 1.1 and 2 contain the true start in every landscape; cap 1.3 at 30/31 = 0.968 in the 12 landscapes whose U+ row misses (median 0.968, passes: S-G1 alone is met although no U+ row is right); cap 4 (U = 0.005 below every true start) at 0 fails",
    identical(s$sg1_pass, c(TRUE, TRUE, TRUE, FALSE)) && near(s$sg1_value, c(1, 30 / 31, 1, 0)), paste(s$sg1_value, collapse = " "))
chk("S-G1b (the tightening): cap 1.1 passes (U+ rows all with L <= x0; 22 landscapes, 88 rows: the r1 controls are not pooled in; was 110 before change C1); cap 1.3 fails (12 of 22 landscapes have L above x0: median 0) although S-G1 held; cap 2 has no U+ row: not evaluable, counts as not passed; cap 4: its U+ rows have L <= x0, so S-G1b alone would pass, but S-G1 fails",
    identical(s$sg1b_pass, c(TRUE, FALSE, FALSE, TRUE)) && s$sg1b_n_uplus[1L] == 88L && !s$sg1b_evaluable[3L] && near(s$sg1b_value[2L], 0), paste(s$sg1b_value, collapse = " "))
sg2 <- gt$sg2
chk("S-G2: at cap 1.1 one flagged data set (L01_1: lit1, driver_free) -> lit1 1/22 = 0.045, driver_free 1/44 (main populations only; was 1/55 with the r1 controls pooled in); all seven strata at most 0.05: passes; the seven strata are driver_free, driver, lit1..lit4, r1 (22, 44, ... data sets)",
    s$sg2_pass[1L] && nrow(sg2[sg2$cap == 1.1, ]) == 7L && near(sg2$share[sg2$cap == 1.1 & sg2$stratum == "lit1"], 1 / 22) && sg2$n_datasets[sg2$cap == 1.1 & sg2$stratum == "driver_free"] == 44L && sg2$n_datasets[sg2$cap == 1.1 & sg2$stratum == "r1"] == 22L)
chk("S-G3: pooled 24/40 = 0.6 and the median of the per-landscape shares at least 0.5, with 40 built data sets from 12 landscapes: passes at cap 1.1", gt$sg3$pass[gt$sg3$cap == 1.1] && near(gt$sg3$pooled_share[gt$sg3$cap == 1.1], 0.6))
chk("S-G3: the other caps have no flagged k*: pooled 0, fails", !any(gt$sg3$pass[gt$sg3$cap != 1.1]))
lr <- kst_level_rule(s)
chk("level rule: C1 = {1.1} (cap 1.3 fails S-G1b, 2 is not evaluable, 4 fails S-G1); C12 = {1.1}; S-G3 holds at c_flag 1.1: working level 1.1 for the range and the flag", identical(lr$C1, 1.1) && identical(lr$C12, 1.1) && lr$c_flag == 1.1 && lr$working_level == 1.1 && lr$flag_kept, lr$status)
# S-G3 fails: only 6 of 40 flagged
mf_low <- mf; mf_low$flagged[mf_low$cap == 1.1][7:24] <- FALSE
gt2 <- kst_gate(scg, dsg_sum, mf_low); lr2 <- kst_level_rule(gt2$summary)
chk("level rule: S-G3 fails at c_flag (pooled 6/40): the flag is dropped, the working level is the smallest level of C1 (1.1), range only", !gt2$sg3$pass[gt2$sg3$cap == 1.1] && !lr2$flag_kept && lr2$working_level == 1.1 && grepl("S-G3", lr2$status), lr2$status)
# S-G3 not evaluable: 29 built data sets
gt3 <- kst_gate(scg, dsg_sum, mf[mf$dataset_id %in% miss_ds$dataset_id[1:29] | mf$cap != 1.1, ]);
chk("S-G3 is not evaluable with 29 built data sets (at least 30 needed): counts as not passed, although every k* is flagged", !gt3$sg3$evaluable[gt3$sg3$cap == 1.1] && !gt3$sg3$pass[gt3$sg3$cap == 1.1])
mf9 <- mf; mf9$base_seed <- rep(1:9, length.out = nrow(mf9)); gt4 <- kst_gate(scg, dsg_sum, mf9)
chk("S-G3 is not evaluable with 9 base landscapes (at least 10 needed)", !gt4$sg3$evaluable[gt4$sg3$cap == 1.1] && !gt4$sg3$pass[gt4$sg3$cap == 1.1])
# S-G2 fails: a second flagged data set in lit1 (2/22 = 0.09)
og2 <- og; i2 <- which(og2$dataset_id == "L03_1" & og2$cap == 1.1 & og2$label == "up"); og2$flag[i2] <- TRUE; og2$class[i2] <- "3"
gt5 <- kst_gate(kst_prepare(og2, dsg, tg), kst_dataset_summary(og2, dsg), mf); lr5 <- kst_level_rule(gt5$summary)
chk("S-G2 fails when a second data set in the lit1 stratum is flagged (2/22 = 0.091 > 0.05): C12 is empty, the flag is dropped, range only at the smallest level of C1", !gt5$summary$sg2_pass[1L] && length(lr5$C12) == 0L && lr5$working_level == 1.1 && !lr5$flag_kept && grepl("C12", lr5$status), lr5$status)
# S-G2 not evaluable: an empty stratum
gt6 <- kst_gate(scg[scg$rate_id != "r1", ], kst_dataset_summary(og[!grepl("_5$", og$dataset_id), ], dsg[dsg$rate_id != "r1", ]), mf)
chk("S-G2 with an empty stratum (no r1 data sets) does not pass", !gt6$summary$sg2_pass[1L] && gt6$sg2$n_datasets[gt6$sg2$cap == 1.1 & gt6$sg2$stratum == "r1"] == 0L)
# package S closes: C1 empty
og3 <- og; og3$x0 <- NULL; tg3 <- tg; tg3$x0[tg3$dataset_id %in% dsg$dataset_id] <- 0.5
gt7 <- kst_gate(kst_prepare(og3, dsg, tg3), dsg_sum, mf); lr7 <- kst_level_rule(gt7$summary)
chk("level rule: C1 empty (S-G1 fails at every cap): package S closes, no working level", lr7$status == "package S closes" && is.na(lr7$working_level) && length(lr7$C1) == 0L, lr7$status)

## ---- Change C1: the r1 control populations are never pooled with the main populations --------------------------------------------
# The auditor's small input (log/S4_audit_work/audit_r1_demo.R): 20 lit1 data sets (U+ row contained: L 0.05 <= x0 0.06, not flagged) and 20 r1 data sets
# (L 0.05 > x0 0.001, flagged), the same 20 landscapes.
ds_r <- data.frame(dataset_id = paste0("d", 1:40), base_seed = rep(1:20, 2), rate_id = rep(c("lit1", "r1"), each = 20), group = "driver_free", scored = TRUE, stringsAsFactors = FALSE)
out_r <- data.frame(dataset_id = paste0("d", 1:40), label = "2.2", y1 = 40, N0 = 220, N1 = 220, cap = 1.1, scenario = "recorded", beta_hi = KS_BETA_MAIN, x_low = 0.1, L = 0.05, U = 0.2,
                    cells0 = 11, ratio = 0.3, flag = rep(c(FALSE, TRUE), each = 20), class = "3", l_star = 0.0335, stringsAsFactors = FALSE)
truth_r <- data.frame(dataset_id = out_r$dataset_id, label = "2.2", x0 = rep(c(0.06, 0.001), each = 20), stringsAsFactors = FALSE)
sc_r <- kst_prepare(out_r, ds_r, truth_r); dsum_r <- kst_dataset_summary(out_r, ds_r)
g_r <- kst_gate(sc_r, dsum_r, scenario = "recorded", caps = 1.1)
chk("C1 S-G1b on main populations only: 1 (20 U+ rows, all contained), not 0.5 (r1 pooled in); S-G1 1 (the 20 main rows are contained)", near(g_r$summary$sg1b_value, 1) && g_r$summary$sg1b_n_uplus == 20L && near(g_r$summary$sg1_value, 1),
    sprintf("sg1b %.3f n_uplus %d", g_r$summary$sg1b_value, g_r$summary$sg1b_n_uplus))
chk("C1 S-G2: driver_free share 0 (20 main data sets, none flagged), lit1 0, r1 stratum 1 (the 20 r1 controls, all flagged), apart", near(g_r$sg2$share[g_r$sg2$stratum == "driver_free"], 0) && g_r$sg2$n_datasets[g_r$sg2$stratum == "driver_free"] == 20L &&
    near(g_r$sg2$share[g_r$sg2$stratum == "r1"], 1) && g_r$sg2$n_datasets[g_r$sg2$stratum == "r1"] == 20L && !g_r$sg2$pass[g_r$sg2$stratum == "r1"])
# S-G3: miss rows of r1 data sets are not counted (40 main rows flagged, 20 r1 rows not flagged: main pooled share 1, not 2/3)
mfr <- data.frame(dataset_id = paste0("m", 1:60), base_seed = rep(1:12, length.out = 60), rate_id = rep(c("lit2", "r1"), c(40, 20)), kstar = "ks", scenario = "recorded", cap = 1.1, beta_hi = KS_BETA_MAIN,
                  flagged = rep(c(TRUE, FALSE), c(40, 20)), stringsAsFactors = FALSE)
g3r <- kst_gate(sc_r, dsum_r, mfr, scenario = "recorded", caps = 1.1)$sg3
chk("C1 S-G3: the miss rows of the r1 controls are left out: 40 built, pooled share 1 (not 40/60)", g3r$n_built == 40L && near(g3r$pooled_share, 1) && g3r$pass)
chk("C1 helpers: kst_main_rows / kst_r1_rows / kst_add_kind cut and label by rate id r1; a table without rate_id is all main", nrow(kst_main_rows(ds_r)) == 20L && nrow(kst_r1_rows(ds_r)) == 20L && identical(table(kst_add_kind(ds_r)$population_kind)[["r1"]], 20L) &&
    nrow(kst_main_rows(data.frame(a = 1:3))) == 3L)

## ---- Change C3: T7 (b) per scenario and rate range; C4: the other two step readings beside; C8: T7 (d) as a table --------------------------------------
sc_s <- rbind(transform(sc_r[sc_r$dataset_id %in% paste0("d", 1:20), ], rbar_real = 0.5, mean_rate_t0 = 0.4, mean_rate_t1 = 1.0, rate_true = 0.9),
              transform(sc_r[sc_r$dataset_id %in% paste0("d", 1:20), ], scenario = "unknown", rbar_real = 0.5, mean_rate_t0 = 0.4, mean_rate_t1 = 1.0, rate_true = 0.3))
c7s <- kst_t7_cap(sc_s)
chk("C3 T7 (b) is per scenario: recorded 'U+ exceeds' 1 (0.9 > 0.55), unknown 0 (0.3 <= 0.55); the two are not pooled (n_U+ 20 each)",
    all(c("scenario", "cap", "beta_hi") %in% names(c7s)) && near(c7s$pooled[c7s$measure == "Uplus_exceeds_realised" & c7s$scenario == "recorded"], 1) && near(c7s$pooled[c7s$measure == "Uplus_exceeds_realised" & c7s$scenario == "unknown"], 0) &&
    all(c7s$pooled[c7s$measure == "n_Uplus"] == 20))
ds7b <- ds7; ds7b$max_rate_pp <- c(0.5, 0.95, NA, 0.2); ds7b$max_rate_seg <- c(0.1, 0.2, 0.3, 0.95)
t7b <- kst_t7_divisions_step(ds7b)
chk("C4 T7 (c): share_step_ok (max_rate_ovl, judged) 1/4; share_step_ok_pp beside (0.5, 0.95, NA, 0.2 against 0.89927: NA because one row is NA); share_step_ok_seg beside 3/4",
    near(get1(t7b, "share_step_ok", "pooled"), 0.25) && is.na(get1(t7b, "share_step_ok_pp", "pooled")) && near(get1(t7b, "share_step_ok_seg", "pooled"), 0.75))
rt <- kst_t7_rate_table(c("lit2", "r1", "lit1", "lit2", "lit4"))
chk("C8 T7 (d) table: one line per rate id (r1, lit1, lit2, lit4 in the design order), beta 5e-5 / 1.1e-4 / 4.9e-4 / 0.01, inside the main range (0.01) all four, inside the stable range (0.00174) all but lit4; counts 1, 1, 2, 1",
    identical(rt$rate_id, c("r1", "lit1", "lit2", "lit4")) && all(rt$within_main) && identical(rt$within_stable, c(TRUE, TRUE, TRUE, FALSE)) && identical(rt$n_datasets, c(1L, 1L, 2L, 1L)) && near(rt$beta_rate, c(5e-5, 0.00011, 0.00049, 0.01)))

## ---- Change C5 (the counts): truth-invalid and no-file data sets are counted apart --------------------------------------------------------------
d_sc <- ds; d_sc$scored <- c(TRUE, FALSE, NA, TRUE); z <- kst_scored(d_sc)
chk("C5 kst_scored counts the data sets left out apart: 1 with an invalid truth, 1 with no meta file, 2 kept", z$n_left_out == 2L && z$n_truth_invalid == 1L && z$n_no_file == 1L && z$n_kept == 2L)

## ---- Change C6: bias-arm rows are filtered to scored rows ------------------------------------------------------------------------------------
bt6 <- data.frame(dataset_id = paste0("b", 1:6), fair_dataset_id = paste0("f", 1:6), bias_kind = "strength", bias_level = c("s1", "s1", "s1", "s1", "s2", "s2"), design_id = "T2-i1-d2", stringsAsFactors = FALSE)
mm6 <- data.frame(dataset_id = paste0("b", 1:5), status = c("built", "built", "built", "no_candidate", "built"), scored = c(TRUE, FALSE, TRUE, TRUE, TRUE), stringsAsFactors = FALSE)   # b6 has no meta file
bs6 <- kst_bias_scored(bt6, mm6, c("f1", "f2", "f4", "f5", "f6"))
cn6 <- bs6$counts
chk("C6 used rows: built, own truth valid, fair pair scored: b1 and b5 only (b2 own truth invalid; b3 fair pair f3 not scored; b4 not built; b6 no meta)", identical(bs6$ok_ids, c("b1", "b5")))
chk("C6 left-out counts per stratum: s1 has 3 built, 1 used, 1 left out for the biased truth (b2), 1 for the fair pair (b3); s2 has 1 built, 1 used",
    cn6$n_built[cn6$bias_level == "s1"] == 3L && cn6$n_used[cn6$bias_level == "s1"] == 1L && cn6$n_left_out_bias_not_scored[cn6$bias_level == "s1"] == 1L && cn6$n_left_out_fair_not_scored[cn6$bias_level == "s1"] == 1L &&
    cn6$n_built[cn6$bias_level == "s2"] == 1L && cn6$n_used[cn6$bias_level == "s2"] == 1L)
chk("C6 no meta table at all: no row used, no error", length(kst_bias_scored(bt6, NULL, "f1")$ok_ids) == 0L)
nf <- sum(!res$ok); cat(sprintf("\n%d of %d checks pass\n", nrow(res) - nf, nrow(res))); if (nf) quit(status = 1L)
