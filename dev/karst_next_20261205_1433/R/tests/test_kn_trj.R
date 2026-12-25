# Tests of line TRJ step 2.1: R/kn_trj_lib.R and R/kn_trj_make_tasks.R (design/DT_TRJ.md revision 1, sha256 058ab639...).
#   Rscript R/tests/test_kn_trj.R          (from anywhere; one R process, plus one short Rscript child on synthetic tables; about a minute)
# Works on SYNTHETIC records only (made-up ids "trjtest-..."), in memory or under a temporary folder. No population, data set, truth object, fit, forecast, target
# record or results table of the study is read, and no table with a `split` column of the study is read (the maker is run on synthetic tables in a temporary
# folder; the split guard builds its lookup from the design tables, as in every test of the study). Every check of the note has a mutation test: a changed
# input or a mutated function makes the check fail as it should ("MUTATION ... fails as it should").
args <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args[grep("^--file=", args)])))
study <- normalizePath(file.path(here, "..", ".."))
tmp_out <- file.path(tempdir(), "trj_test"); dir.create(tmp_out, recursive = TRUE)
Sys.setenv(KN_STUDY = study, KN_OUT = tmp_out)
source(file.path(study, "R", "kn_boot_guard.R"))
suppressPackageStartupMessages({ library(digest); library(transport) })
if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
source(file.path(study, "R", "kn_split_guard.R"))
source(file.path(study, "R", "kn_run2_lib.R"))
source(file.path(study, "R", "kn_measures.R"))
source(file.path(study, "R", "kn_forecast_measures.R"))
source(file.path(study, "R", "kn_e2_lib.R"))
source(file.path(study, "R", "kn_trj_lib.R"))
kn_split_guard_start()
stopifnot(isTRUE(kn_split_guard_active()))

fails <- 0L; n_ok <- 0L
ok <- function(cond, msg) { p <- isTRUE(cond); cat(if (p) "PASS " else "FAIL ", msg, "\n", sep = ""); if (p) n_ok <<- n_ok + 1L else fails <<- fails + 1L }
finish <- function() { cat(sprintf("\n%d checks passed, %d failed\n", n_ok, fails)); quit(status = if (fails) 1L else 0L) }
near <- function(a, b, tol = 1e-12) isTRUE(is.finite(a) && is.finite(b) && abs(a - b) <= tol * max(1, abs(b)))
is_defect <- function(expr) inherits(tryCatch({ expr; NULL }, error = function(e) e), "ktrj_defect")
stub_seed <- function(key) set.seed(km_seed(key))                               # a stand-in for the writer's kn_set_seed (R/kn_task_common.R, read by step 2.2)

# ---- 0. constants and names ----------------------------------------------------------------------------------------------------------
cat("== 0. constants of the note, names, ids, keys ==\n")
note_file <- file.path(study, "design", "DT_TRJ.md")
ok(identical(digest::digest(file = note_file, algo = "sha256"), KTRJ$note_sha256), "KTRJ$note_sha256 is the sha256 of design/DT_TRJ.md (revision 1)")
ok(KTRJ$min_base == fm_rules$min_base && KTRJ$min_units_rho == fm_rules$min_units_rho && KTRJ$n_boot == fm_rules$n_boot && KTRJ$conf == fm_rules$conf && KTRJ$min_nodes == km_rules$min_nodes && KTRJ$min_pairs == km_rules$min_edges,
   "the smallest numbers, the resamples and the interval are E1's and D1's (6 base landscapes, 20 units, 10,000, 95%, 5 nodes, 5 pairs)")
ok(identical(KTRJ$cases$A$horizons, c(26, 52, 78, 104, 130, 156)) && identical(KTRJ$cases$B$horizons, c(26, 52, 78, 104)) && identical(KTRJ$cases$C$horizons, KTRJ$cases$B$horizons) &&
     identical(KTRJ$cases$A$cols, 1:2) && identical(KTRJ$cases$B$cols, 1:4) && identical(KTRJ$cases$C$cols, c(1L, 4L)) && KTRJ$cases$A$parent == 2L && KTRJ$cases$B$parent == 4L && KTRJ$cases$C$parent == 4L,
   "cases A, B, C: columns, parents (tp2, tp4, tp4) and horizons of N 2.1")
cd <- ktrj_case_days("A", 10); ok(identical(cd$tp, 3:8) && identical(cd$day, 10 + 26 * (2:7)), "case A reports at tp3..tp8 (day = T0 + 26 (k - 1))")
cd <- ktrj_case_days("B", 10); ok(identical(cd$tp, 5:8) && identical(cd$day, 10 + 26 * (4:7)), "case B reports at tp5..tp8")
pkg_e_names <- c("default", "B7b", km_variants, KR2$d4_variants, KR2$d4_chr_variants, fm_rules$variants)
ok(!any(c(KTRJ$fit_variants, KTRJ$fc_variants) %in% pkg_e_names) && !any(startsWith(c(KTRJ$fit_variants, KTRJ$fc_variants), "F-")) && all(startsWith(c(KTRJ$fit_variants, KTRJ$fc_variants), "TRJ-")),
   "no TRJ variant name equals a package E, D1, D4 or stage F (F-...) name; all begin with TRJ-")
ok(!any(c("trj_targets") %in% c("fc_targets")) && all(grepl("trj", c(ktrj_targets_id("d"), ktrj_units_id("p"), ktrj_truth_row_id("d")))), "TRJ extra outputs and ids carry 'trj' (not package E's fc_targets)")
ok(identical(ktrj_fit_id("d1", "karst", "oracle", "TRJ-C"), "d1__fit__karst__oracle__TRJ-C") && identical(ktrj_fc_id("d1", "alfak-dev", "both", "TRJ-B-state_space"), "d1__fc__alfak-dev__both__TRJ-B-state_space") &&
     identical(ktrj_targets_id("d1"), "d1__trj_targets") && identical(ktrj_units_id("p1"), "p1__trj_units") && identical(ktrj_truth_obj_id("d1", "B"), "d1__trjtruth_B") &&
     identical(ktrj_nodes_file("d1", "C"), "d1__trjnodes_C.tsv") && identical(ktrj_arm_key("default", "r1", "karst"), "both") && identical(ktrj_arm_key("oracle", "lit1", "ref_true_landscape"), "both") && identical(ktrj_arm_key("oracle", "lit1", "karst"), "oracle"),
   "ids of fits, forecasts, target records, unit records, truth objects, node files; the arm key is both at r1 and for the true-landscape reference")
ok(all(kn_run2_id_ok(c(ktrj_fit_id("trjtest-x__S4-d2", "alfak-main", "both", "TRJ-B-state_space"), ktrj_targets_id("trjtest-x__S4-d2"), ktrj_units_id("trjtest-x"), ktrj_truth_obj_id("trjtest-x__S4-d2", "B")))), "every TRJ id passes the id rules")
ok(identical(ktrj_fit_seed_key("d", "karst", "TRJ-C"), "fit|d|karst|TRJ-C") && identical(ktrj_fit_seed_key("d", "alfak-dev", "TRJ-B-default"), "fit|d|alfak-dev|default") &&
     identical(ktrj_fit_seed_key("d", "karst", "TRJ-A-default"), "fit|d|karst|default") && identical(ktrj_fit_seed_key("d", "karst", "TRJ-B-pairwise"), "fit|d|karst|TRJ-B-pairwise"),
   "fit seed keys: new fits their own, the refits package E's key (N 10)")
ok(identical(ktrj_node_seed_key("dA", "dB", "A"), "nodes|dA") && identical(ktrj_node_seed_key("dA", "dB", "B"), "nodes|dB|trj|B") && identical(ktrj_node_seed_key("dA", "dB", "C"), "nodes|dB|trj|C") && is_defect(ktrj_node_seed_key("dA", "dB", "Z")),
   "node seed keys: A stored, B and C nodes|<dsB>|trj|<case> (N 7.1)")
ok(identical(ktrj_regen_keys("pop1", 100000)$full, "obs|pop1|100000|640") && identical(ktrj_regen_keys("pop1", 100000)$sub, "obs_sub|pop1|100000|220") && identical(ktrj_day_key(1e5), "100000") && identical(ktrj_day_key(36), "36"),
   "the writer's seed keys of the rebuilt draw; a day is keyed without scientific notation")
ok(identical(ktrj_boot_key(1L, "M-dev", "A", "default", "M-D", "lit1", "pooled", "all", NULL, "change_cor"), "TRJ|boot|1|M-dev|A|default|M-D|lit1|pooled|all|-|change_cor") &&
     identical(ktrj_boot_key(2L, "M-main", "B", "oracle", "M-F", "lit2", "-", "all", "main", "sign_acc_01"), "TRJ|boot|2|M-main|B|oracle|M-F|lit2|-|all|main|sign_acc_01") && !grepl("/", ktrj_boot_key(1L, "M-dev", "A", "default", "M-D", "lit1", "pooled", "all", NULL, "x"), fixed = TRUE),
   "bootstrap key of N 8.2 item 4; no path in it")
mt <- ktrj_member_table()
ok(all(c("K", "A-dev", "A-main", "N", "T") %in% mt$member[mt$case == "A"]) && all(c("K", "K-pw", "K-ss", "A-dev", "A-main", "N", "T") %in% mt$member[mt$case == "B"]) && all(c("K", "A-dev", "A-main", "N", "T") %in% mt$member[mt$case == "C"]) &&
     identical(mt$fc_variant[mt$case == "C" & mt$member %in% c("N", "T")], c("TRJ-BC", "TRJ-BC")) && identical(mt$fc_variant[mt$case == "B" & mt$member == "K-ss"], "TRJ-B-state_space"),
   "members of each case (N 2.3): C's N and T are the TRJ-BC records")
pr <- ktrj_pairs()
ok(identical(pr$first[pr$pair == "M-dev"], "K") && identical(pr$second[pr$pair == "M-dev"], "A-dev") && identical(pr$second[pr$pair == "M-main"], "A-main") && identical(pr$role[pr$family == "M"], c("main", "main")) &&
     all(pr$confounded[grepl("^C-(BA|CA):", pr$pair)]) && !any(pr$confounded[!grepl("^C-(BA|CA):", pr$pair)]) && identical(pr$first[pr$pair == "R-T:K"], "T") && identical(pr$second[pr$pair == "R-T:K"], "K") &&
     identical(pr$second[pr$pair == "R-NC:A-dev"], "NC") && identical(pr$support[pr$pair == "S-pw-main"], "main") && identical(pr$support[pr$pair == "S-pw"], "all") && pr$cases[pr$pair == "S-pw"] == "B",
   "the comparison table (N 2.4): first minus second; only C-BA and C-CA are confounded; headroom is T - m")

# ---- 1. new measures with known answers (analysis 1) ---------------------------------------------------------------------------------
cat("== 1. the new measures of analysis 1: change_cor, change_cor_onmap, frequency Pearson and Spearman ==\n")
v3 <- function(a, b, c) c(a = a, b = b, c = c)
p <- v3(.5, .5, 0); q <- v3(.4, .5, .1); y <- v3(.3, .5, .2)
ok(near(ktrj_change_cor(p, q, y), 1), "change_cor: a forecast change parallel to the observed one is 1")
ok(near(ktrj_change_cor(p, q, v3(.7, .3, 0)), -0.5), "change_cor: q - p = (-.1, 0, .1), y - p = (.2, -.2, 0): dot -.02 / sqrt(.02 * .08) = -0.5")
ok(near(ktrj_change_cor(p, v3(.6, .4, 0), y), -0.5), "change_cor: q - p = (.1, -.1, 0), y - p = (-.2, 0, .2): dot -.02 / sqrt(.02 * .08) = -0.5")
ok(is.na(ktrj_change_cor(p, q, p)), "edge: the observed change is zero -> missing")
ok(ktrj_change_cor(p, p, y) == 0, "edge: the forecast change is zero (no change) and the observed is not -> 0")
ok(ktrj_change_cor(p, p, v3(.5 + 1e-12, .5 - 1e-12, 0)) %in% c(NA_real_), "edge: an observed change of length 1e-12 is below the rounding bound (1e-20 on the square) -> missing")
ok(ktrj_change_cor(p, p, v3(.5 + 1e-8, .5 - 1e-8, 0)) == 0, "edge: an observed change of 1e-8 is above it; the forecast has none -> 0")
ok(.ktrj_clamp(1 + 1e-12) == 1 && .ktrj_clamp(-1 - 1e-12) == -1 && is.na(.ktrj_clamp(NA_real_)), "edge: a value outside [-1, 1] by rounding is clamped")
# change_cor_onmap: the off-map parent mass held as no change
pp <- v3(.5, .3, .2); qq <- v3(.6, .4, 0); yy <- v3(.45, .25, .3)
nm <- ktrj_new_measures(pp, qq, yy, N = 3L, map_k = c("a", "b"))
ok(near(nm$start_share, .8), "start_share = the parent mass on the map")
ok(near(nm$change_cor, -1) && near(nm$change_cor_onmap, 0), "change_cor -1 (the dropped parent karyotype adds to the covariance) and change_cor_onmap 0 (it is held as no change): hand-made case of review finding 1")
ok(near(sum(ktrj_qprime(pp, qq, c(TRUE, TRUE, FALSE))), 1) && near(ktrj_qprime(pp, qq, c(TRUE, TRUE, FALSE))[["c"]], .2), "q' sums to 1 and equals p off the map")
ok(near(ktrj_qprime(pp, c(a = .5, b = .3, c = .2), c(TRUE, TRUE, FALSE))[["a"]], .8 * .5 / .8), "q' with mass off the map: that mass is dropped and the rest renormalised")
ncn <- ktrj_new_measures(pp, NULL, yy, N = 3L)
ok(ncn$change_cor == 0 && ncn$change_cor_onmap == 0 && near(ncn$start_share, 1), "NC (q = the parent): change_cor 0 at every unit, start_share 1")
ok(is.na(ktrj_new_measures(pp, qq, pp, N = 3L)$change_cor) && isTRUE(ktrj_new_measures(pp, qq, pp, N = 3L)$obs_change_zero), "an observed change of zero is flagged (counted as n_obs_change_zero) and missing for the unit")
# frequency Pearson and Spearman
q4 <- c(.5, .5, 0, 0); y4 <- c(.5, .5, 0, 0)
ok(near(ktrj_freq_pearson(q4, y4, 4L), 1) && near(ktrj_freq_pearson(q4, c(0, 0, .5, .5), 4L), -1), "freq_pearson: identical vectors 1, disjoint two-point vectors -1 (N = 4)")
set.seed(11); qa <- c(.4, .3, .2, .1, 0, 0); ya <- c(.1, .35, .25, .3, 0, 0)
ok(near(ktrj_freq_pearson(qa, ya, 6L), stats::cor(qa, ya)), "freq_pearson equals the Pearson correlation of the two vectors over S_h (the formula with 1/N)")
ok(near(ktrj_freq_pearson(qa[1:4], ya[1:4], 9L), stats::cor(c(qa[1:4], rep(0, 5)), c(ya[1:4], rep(0, 5)))), "freq_pearson with N > |K|: the padding zeros are part of the correlation")
ok(is.na(ktrj_freq_pearson(rep(.25, 4), ya[1:4], 4L)) && is.na(ktrj_freq_pearson(q4, y4, 2L)) && is.na(ktrj_freq_pearson(qa, rep(1 / 6, 6), 6L)), "edge: a constant vector, or N < 3 -> missing")
x1 <- c(.4, .3, .2, .1); y1 <- c(.1, .35, .25, .3)
ok(near(ktrj_freq_spearman(x1, y1, 4L), stats::cor(x1, y1, method = "spearman")) && near(ktrj_freq_spearman(x1, y1, 9L), stats::cor(c(x1, rep(0, 5)), c(y1, rep(0, 5)), method = "spearman")),
   "freq_spearman equals stats::cor(method = 'spearman') of the vectors of length N (zeros in the padding, ties averaged)")
ok(near(ktrj_freq_spearman(c(.5, .5, 0, 0), c(.5, .5, 0, 0), 6L), 1) && near(ktrj_freq_spearman(c(.5, .3, .2), c(.2, .3, .5), 3L), -1), "freq_spearman: a monotone pair 1, an inverted one -1")
ok(is.na(ktrj_freq_spearman(c(.2, .2, .2), c(.1, .3, .6), 3L)) && is.na(ktrj_freq_spearman(c(.5, .5), c(.5, .5), 2L)), "edge: all ranks equal, or N < 3 -> missing")
set.seed(3); xw <- sample(c(0, 0, .1, .2, .2, .5), 40, TRUE); yw <- sample(c(0, 0, 0, .3, .3, .4), 40, TRUE); ww <- sample(1:4, 40, TRUE)
ok(near(ktrj_spearman_w(xw, yw, ww), stats::cor(rep(xw, ww), rep(yw, ww), method = "spearman")), "the weighted Spearman equals stats::cor of the expanded vectors, with ties")
# against target (iii): exact from the target record, equal to the explicit computation on the whole population
labs <- c("2.2.2", "2.2.3", "2.3.2", "3.2.2", "2.3.3", "3.3.2", "4.2.2", "4.4.4"); U8 <- labs[1:5]
snap <- c(`2.2.2` = 300, `2.2.3` = 200, `2.3.2` = 100, `3.2.2` = 50, `2.3.3` = 20, `3.3.2` = 40, `4.2.2` = 30, `4.4.4` = 10)
dr <- ktrj_regen_draw(snap, "trjtest-pop", 36, stub_seed)
ent <- ktrj_target_entry(snap, U8, dr$draw640, dr$draw220)
ok(ent$truth_cells == 750 && ent$truth_out_cells == 80 && ent$truth_out_karyotypes == 3 && ent$truth_out_sumsq == 40^2 + 30^2 + 10^2 && ent$S_size == 8L && isTRUE(ent$draw_in_truth) &&
     identical(ent$truth_out_hist$count, c(10, 30, 40)) && identical(ent$truth_out_hist$n_karyotypes, c(1L, 1L, 1L)), "the target entry: truth outside U, its histogram and sum of squares, S_size, the draw lies in the truth")
tcen <- colSums(fm_cn(names(snap)) * (snap / sum(snap)))
ok(near(ent$truth_centroid[1], tcen[[1]]) && length(ent$truth_centroid) == 3L, "the centroid of the whole true population")
Pp <- c(`2.2.2` = 150, `2.2.3` = 50, `2.3.2` = 20); Qq <- c(`2.2.2` = .5, `2.2.3` = .3, `2.3.2` = .1, `3.2.2` = .1); mk <- U8[1:4]
tm <- ktrj_true_measures(Pp, Qq, ent, U8, mk)
nmx <- ktrj_new_measures(Pp, Qq, snap, ent$S_size, mk)
ok(near(tm$change_cor_true, nmx$change_cor) && near(tm$change_cor_onmap_true, nmx$change_cor_onmap) && near(tm$freq_pearson_true, nmx$freq_pearson) && near(tm$freq_spearman_true, nmx$freq_spearman),
   "against the whole true population: change_cor, change_cor_onmap, freq_pearson, freq_spearman equal the explicit computation with y = the true population")
Kx <- labs; pf <- fm_on(.ktrj_freq(Pp), Kx); qf <- fm_on(.ktrj_freq(Qq), Kx); yf <- fm_on(.ktrj_freq(snap), Kx)
ok(near(tm$cosine_true, fm_cosine(qf, yf)) && near(tm$overlap_true, fm_overlap(qf, yf)) && near(tm$win_cosine_true * 1, as.numeric(fm_cosine(qf, yf) > fm_cosine(pf, yf))) &&
     near(tm$win_overlap_true * 1, as.numeric(fm_overlap(qf, yf) > fm_overlap(pf, yf))), "cosine_true, overlap_true and their wins equal E1's functions on the whole population")
ref <- fm_unit_measures(Pp, snap, Qq, ent$truth_on_U, ent$truth_out_cells, ent$S_size, w1 = function(cn, a, b) 0)
ok(near(tm$euclidean_true, ref$euclidean_pred) && near(tm$angle_true, ref$angle) && near(tm$overlap_base_true, ref$overlap_base) && near(tm$cosine_base_true, ref$cosine_base) && near(tm$euclidean_base_true, ref$euclidean_base) &&
     identical(tm$win_euclidean_true, ref$win_euclidean), "euclidean_true, angle_true and the base values equal E1's on the whole population (draw = the truth)")
ent2 <- ent; ent2$S_size <- 14L
tm2 <- ktrj_true_measures(Pp, Qq, ent2, U8, mk); nm2 <- ktrj_new_measures(Pp, Qq, snap, 14L, mk)
ok(near(tm2$freq_pearson_true, nm2$freq_pearson) && near(tm2$freq_spearman_true, nm2$freq_spearman), "with S_size larger than U plus the outside karyotypes, the padding (0, 0) pairs are handled exactly")
ok(is_defect(ktrj_true_measures(Pp, Qq, { e3 <- ent; e3$S_size <- 6L; e3 }, U8, mk)) && is_defect(ktrj_true_measures(c(Pp, `9.9.9` = 5), Qq, ent, U8, mk)), "a S_size below U plus the outside karyotypes, or mass outside U, is a defect")
mu <- ktrj_true_measures(Pp, NULL, ent, U8, NULL)
ok(mu$change_cor_true == 0 && near(mu$cosine_true, fm_cosine(pf, yf)), "NC against the whole population: change_cor_true 0")
uv <- ktrj_unit_values(Pp, Qq, ent, U8, mk, w1 = function(cn, a, b) 0)
ok(all(c("log_score", "cosine_pred", "euclidean_pred", "angle", "ratio", "win_cosine", "log_score_220", "cosine_pred_220", "change_cor", "change_cor_onmap", "freq_pearson", "freq_spearman", "change_cor_220",
         "change_cor_true", "freq_spearman_true", "start_share", "S_size") %in% names(uv)) && nrow(uv) == 1L && near(uv$change_cor, ktrj_new_measures(Pp, Qq, ent$draw, 8L, mk)$change_cor) &&
     near(uv$change_cor_220, ktrj_new_measures(Pp, Qq, ent$draw220, 8L, mk)$change_cor) && near(uv$start_share, 1) && uv$S_size == 8L,
   "the unit values: E1's columns against (i), the `_220` columns against (ii), the new ones against (i) and (ii), the `_true` columns, start_share, S_size")
uvr <- ktrj_unit_values(Pp, Qq, ent, U8, mk, w1 = fm_w1)
ok(is.finite(uvr$wasserstein_pred) && is.finite(uvr$wasserstein_pred_220) && !any(grepl("wasserstein.*_true|ratio_true", names(uvr))), "the exact W1 runs against (i) and (ii) and is not computed against (iii) (deviation V1)")
# mutations of the measures
chk_cc <- function(f) near(f(p, q, y), 1) && near(f(p, q, v3(.7, .3, 0)), -0.5)
ok(chk_cc(ktrj_change_cor) && !chk_cc(function(p, q, y) sum((q - p) * (y - p)) / sqrt(sum((q - p)^2) * sum(y^2))), "MUTATION: a change correlation that does not subtract the parent fails the known answers")
chk_on <- function(nmf) { z <- nmf(pp, qq, yy, 3L, c("a", "b")); near(z$change_cor, -1) && near(z$change_cor_onmap, 0) }
ok(chk_on(ktrj_new_measures) && !chk_on(function(P, Q, Y, N, map_k) ktrj_new_measures(P, Q, Y, N, NULL)), "MUTATION: change_cor_onmap without the map equals change_cor and fails the review-finding case")
chk_fp <- function(f) near(f(x1, y1, 4L), stats::cor(x1, y1)) && near(f(qa[1:4], ya[1:4], 9L), stats::cor(c(qa[1:4], rep(0, 5)), c(ya[1:4], rep(0, 5))))
ok(chk_fp(ktrj_freq_pearson) && !chk_fp(function(q, y, N) sum(q * y) / sqrt(sum(q^2) * sum(y^2))), "MUTATION: the cosine in place of the Pearson form (without the 1/N terms) fails the known answers")

# ---- 2. directions and paired differences ----------------------------------------------------------------------------------------------
cat("== 2. direction and flip of every paired difference (one table, used everywhere) ==\n")
ok(length(ktrj_check_orientation()) == 0L, "every hand-made case of the orientation table holds (higher: a - b; lower: b - a; r_large: |R_b - 1| - |R_a - 1|; ratio: |log ratio_b| - |log ratio_a|)")
dirs <- c(change_cor = "higher", change_cor_onmap = "higher", cosine_pred = "higher", log_score = "higher", freq_pearson = "higher", freq_spearman = "higher", overlap_pred = "higher", euclidean_pred = "lower",
          wasserstein_pred = "lower", angle = "lower", ratio = "near1log", start_share = "none", win_overlap = "higher", rmse_d0 = "lower", rmse_rel_zero_d1 = "lower", edge_rmse_rel_zero_d2 = "lower",
          pearson_d0 = "higher", spearman_d1 = "higher", edge_sign_accuracy_d0 = "higher", sign_acc_01 = "higher", sign_acc_01_half = "higher", r_large_all = "near1", r_large_unobs = "near1",
          cosine_true = "higher", euclidean_true = "lower", angle_true = "lower", change_cor_220 = "higher", wasserstein_pred_220 = "lower", freq_spearman_true = "higher", fig2d_rho = "higher")
ok(all(vapply(names(dirs), function(m) identical(ktrj_direction(m)$rule, dirs[[m]]), NA)), "the direction of every measure of N 6.5 and 7.5 (and of its `_220`, `_true` versions) is the note's")
ok(identical(ktrj_direction("euclidean_pred")$flip, TRUE) && identical(ktrj_direction("change_cor")$flip, FALSE) && identical(ktrj_direction("r_large_all")$flip, TRUE) && is_defect(ktrj_direction("no_such_measure")), "flip flags; an unknown measure is a defect")
ok(identical(ktrj_base_measure("cosine_true"), "cosine_pred") && identical(ktrj_base_measure("wasserstein_pred_220"), "wasserstein_pred") && identical(ktrj_base_measure("win_cosine_true"), "win_cosine"), "the `_220` and `_true` columns read as the column without the suffix")
ok(isTRUE(ktrj_pair_evaluable("change_cor", .1, .2)) && !ktrj_pair_evaluable("change_cor", NA, .2) && !ktrj_pair_evaluable("ratio", 0, 1) && !ktrj_pair_evaluable("ratio", 1, -2) && ktrj_pair_evaluable("ratio", 1, 2), "a pair is evaluable when both values are finite (ratio: also positive)")
# the mutations: each drops or adds a flip, and the orientation check must fail
mut_noflip <- function(measure, a, b) { r <- ktrj_direction(measure)$rule; if (r == "lower") a - b else ktrj_paired_d(measure, a, b) }
ok(length(ktrj_check_orientation(mut_noflip)) > 0L, "MUTATION: a paired difference that drops the sign flip of a 'lower is better' measure fails the orientation check")
mut_noflip2 <- function(measure, a, b) { r <- ktrj_direction(measure)$rule; if (r %in% c("near1", "near1log")) a - b else ktrj_paired_d(measure, a, b) }
ok(length(ktrj_check_orientation(mut_noflip2)) > 0L, "MUTATION: the plain difference for R-large and the ratio fails (the 'nearer 1' rule)")
mut_flipall <- function(measure, a, b) { r <- ktrj_direction(measure)$rule; if (r == "higher") b - a else ktrj_paired_d(measure, a, b) }
ok(length(ktrj_check_orientation(mut_flipall)) > 0L, "MUTATION: a flip added to a 'higher is better' measure fails")
mut_noflip_rmse <- function(measure, a, b) if (grepl("^rmse", measure)) a - b else ktrj_paired_d(measure, a, b)
ok(length(ktrj_check_orientation(mut_noflip_rmse)) > 0L, "MUTATION: analysis 2's RMSE without its flip fails")
KTRJ_saved <- KTRJ
KTRJ$direction$rule[KTRJ$direction$pattern == "^(euclidean_pred|wasserstein_pred|angle)$"] <- "higher"
ok(length(ktrj_check_orientation()) > 0L, "MUTATION: the direction table with the flip of euclidean_pred, wasserstein_pred and angle removed fails (the table drives every paired difference)")
KTRJ <- KTRJ_saved
KTRJ$direction$rule[KTRJ$direction$pattern == "^(rmse|rmse_rel_zero|edge_rmse_rel_zero)_d[012]$"] <- "higher"
ok(length(ktrj_check_orientation()) > 0L, "MUTATION: the direction table with the flip of the RMSE measures removed fails")
KTRJ <- KTRJ_saved
ok(length(ktrj_check_orientation()) == 0L, "the table is restored")

# ---- 3. the statistic, labels, counts, the combined table ---------------------------------------------------------------------------------
cat("== 3. cells: the statistic, labels, complete-case counts, the combined table ==\n")
bases <- paste0("b", 1:6)
base_id <- c(rep("b1", 4), "b2", "b3", "b4", "b5", "b6"); val <- c(1, 1, 1, 1, 2, 3, 4, 5, 10)
st <- ktrj_cell_stat(base_id, val, "TRJ|boot|test", n_boot = 2000)
ok(st$status == "ok" && near(st$D, 3.5) && st$n_base == 6L && st$n_units == 9L, "a made-up cell: per base landscape the mean (1, 2, 3, 4, 5, 10), the median over base landscapes 3.5 (the unit median would be 2)")
set.seed(km_seed("TRJ|boot|test"), kind = "Mersenne-Twister", normal.kind = "Inversion", sample.kind = "Rejection")
mm <- c(1, 2, 3, 4, 5, 10); bs <- apply(matrix(mm[sample.int(6, 6 * 2000, replace = TRUE)], nrow = 2000), 1L, stats::median)
ok(near(st$D_low, unname(stats::quantile(bs, .025))) && near(st$D_high, unname(stats::quantile(bs, .975))), "the interval: 95% percentile of 2,000 resamples of whole base landscapes with the seed km_seed(key) (an independent recomputation)")
st0 <- ktrj_cell_stat(rep(bases, each = 2), rep(.5, 12), "TRJ|boot|flat"); ok(near(st0$D, .5) && st0$D_low == .5 && st0$D_high == .5 && ktrj_label(st0) == "better", "all values .5: D = .5, a degenerate interval above 0 is 'better'")
ok(ktrj_cell_stat(rep(bases[1:5], each = 2), rep(.5, 10), "k")$status == "not evaluable" && is.na(ktrj_cell_stat(rep(bases[1:5], each = 2), rep(.5, 10), "k")$D), "edge: fewer than 6 base landscapes -> not evaluable")
ok(identical(ktrj_cell_stat(base_id, val, "TRJ|boot|test", 2000)[c("D", "D_low", "D_high")], ktrj_cell_stat(rev(base_id), rev(val), "TRJ|boot|test", 2000)[c("D", "D_low", "D_high")]), "the statistic does not depend on the order of the units")
ok(ktrj_cell_stat(c(base_id, "b7"), c(val, NA), "x", 2000)$n_base == 6L, "a unit without a finite value is not a unit of the cell")
lab <- function(D, lo, hi, status = "ok") list(status = status, D = D, D_low = lo, D_high = hi)
chk_lab <- function(f) f(lab(.2, .1, .3)) == "better" && f(lab(-.2, -.3, -.1)) == "worse" && f(lab(.05, -.1, .2)) == "unclear" && f(lab(0, 0, .2)) == "unclear" && f(lab(0, -.2, 0)) == "unclear" &&
  f(lab(NA, NA, NA, "not evaluable")) == "not evaluable" && f(lab(.2, NA, .3)) == "not evaluable"
ok(chk_lab(ktrj_label), "labels on made-up cells: lower end > 0 better, upper end < 0 worse, otherwise unclear (an end at 0 is unclear), fewer than 6 base landscapes not evaluable")
ok(!chk_lab(function(st) { l <- ktrj_label(st); if (l == "better") "worse" else if (l == "worse") "better" else l }), "MUTATION: better and worse swapped fails")
ok(!chk_lab(function(st) { if (!identical(st$status, "ok")) "not evaluable" else if (st$D_low >= 0) "better" else if (st$D_high <= 0) "worse" else "unclear" }), "MUTATION: an end at 0 counted as a difference fails")
dg <- ktrj_dg(rep(bases, each = 2), rep(1, 12), rep(2, 12), "TRJ|boot|dg", n_boot = 500)
ok(near(dg$D_E, 1) && near(dg$gamma, 2) && near(dg$ratio, .5) && isTRUE(dg$headroom) && dg$n_boot_gamma_nonpos == 0L, "D_E / Gamma on a made-up cell: 1 / 2 = 0.5, headroom, no resample with Gamma* <= 0")
dg0 <- ktrj_dg(rep(bases, each = 2), rep(1, 12), rep(0, 12), "TRJ|boot|dg", n_boot = 500); ok(isFALSE(dg0$headroom) && is.na(dg0$ratio) && dg0$n_boot_gamma_nonpos == 500L, "no headroom when Gamma's interval does not lie above 0: no ratio")
pv <- ktrj_pooled_unit_values(c("u", "u", "u", "v", "w"), c(1, 2, NA, 3, NA))
ok(near(pv$value[pv$unit == "u"], 1.5) && pv$n_points[pv$unit == "u"] == 2L && near(pv$value[pv$unit == "v"], 3) && is.na(pv$value[pv$unit == "w"]) && pv$n_points[pv$unit == "w"] == 0L, "a pooled unit value: the mean of d over the points evaluable for both members, with the number of points")
uu <- data.frame(unit = paste0("u", 1:8), base_id = c("a", "a", "b", "b", "c", "c", "d", "d"), scored = c(TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, FALSE, TRUE), truth_valid = c(TRUE, TRUE, TRUE, TRUE, TRUE, FALSE, TRUE, TRUE),
                 ev_first = c(TRUE, TRUE, FALSE, FALSE, TRUE, TRUE, TRUE, TRUE), ev_second = c(TRUE, FALSE, TRUE, FALSE, TRUE, TRUE, TRUE, TRUE), stringsAsFactors = FALSE)
cc <- ktrj_cell_counts(uu)
ok(cc$n_planned == 8L && cc$n_not_scored == 1L && cc$n_truth_valid == 6L && cc$n_eval == 3L && cc$n_lost_first == 1L && cc$n_lost_second == 1L && cc$n_lost_both == 1L && cc$n_base == 3L,
   "complete-case counts (N 8.3): planned 8, not scored 1, truth valid 6, evaluated 3, lost first 1, second 1, both 1, base landscapes 3")
ok(cc$n_eval + cc$n_lost_first + cc$n_lost_second + cc$n_lost_both == cc$n_truth_valid, "evaluated + lost = truth valid")
pts <- data.frame(unit = rep(c("d1", "d2", "d3"), each = 2), base_id = rep(c("a", "a", "b"), each = 2), scored = c(TRUE, TRUE, TRUE, FALSE, FALSE, FALSE), truth_valid = TRUE,
                  ev_first = c(TRUE, FALSE, TRUE, TRUE, TRUE, TRUE), ev_second = c(TRUE, TRUE, TRUE, TRUE, TRUE, TRUE), stringsAsFactors = FALSE)
cp <- ktrj_cell_counts_pooled(pts)
ok(cp$n_planned == 3L && cp$n_eval == 2L && cp$n_base == 1L && cp$n_points_planned == 6L && cp$n_points_eval == 2L && cp$n_points_lost_first == 1L && cp$n_points_not_scored == 3L && cp$n_not_scored == 1L,
   "a pooled cell: n_eval = the data sets with at least one evaluable point; point counts beside")
# fix round (audit 2.6, finding 6): n_lost_* of a pooled cell are DATA SETS (as n_planned and n_eval), the point counts live in n_points_*
pa <- data.frame(unit = rep(c("p1", "p2", "p3"), each = 4), base_id = rep(c("b1", "b2", "b3"), each = 4), scored = TRUE, truth_valid = TRUE,
                 ev_first = c(TRUE, TRUE, TRUE, TRUE,  FALSE, FALSE, FALSE, FALSE,  TRUE, FALSE, TRUE, TRUE), ev_second = TRUE, stringsAsFactors = FALSE)
chk_pooled_a <- function(f) { ca <- f(pa); ca$n_planned == 3L && ca$n_eval == 2L && ca$n_lost_first == 1L && ca$n_lost_second == 0L && ca$n_lost_both == 0L && ca$n_points_lost_first == 5L && ca$n_points_eval == 7L }
ok(chk_pooled_a(ktrj_cell_counts_pooled), "audit case: 3 data sets, 1 lost to the first member: n_lost_first = 1 (a data set), n_points_lost_first = 5 (points)")
# six data sets: r1 evaluated (one point with both members); r2 lost to first (only the second evaluates); r3 lost to second; r4 lost to both (neither evaluates);
# r5 lost to both (each member evaluates, never at the same point); r6 truth-invalid (not counted as lost)
pb <- data.frame(unit = rep(paste0("r", 1:6), each = 2), base_id = rep(paste0("b", 1:6), each = 2), scored = TRUE, truth_valid = c(rep(TRUE, 10), FALSE, FALSE),
                 ev_first = c(TRUE, FALSE,  FALSE, FALSE,  TRUE, TRUE,  FALSE, FALSE,  TRUE, FALSE,  TRUE, TRUE),
                 ev_second = c(TRUE, TRUE,  TRUE, TRUE,    FALSE, FALSE, FALSE, FALSE, FALSE, TRUE,  TRUE, TRUE), stringsAsFactors = FALSE)
cb <- ktrj_cell_counts_pooled(pb)
ok(cb$n_planned == 6L && cb$n_truth_valid == 5L && cb$n_eval == 1L && cb$n_lost_first == 1L && cb$n_lost_second == 1L && cb$n_lost_both == 2L && cb$n_eval + cb$n_lost_first + cb$n_lost_second + cb$n_lost_both == cb$n_truth_valid,
   "pooled counts of data sets: planned 6, truth valid 5, evaluated 1, lost to first 1, to second 1, to both 2 (neither, or never at the same point); they add up to truth valid")
ok(cb$n_points_planned == 12L && cb$n_points_eval == 1L && cb$n_points_lost_first == 4L && cb$n_points_lost_second == 3L && cb$n_points_lost_both == 2L, "the point counts stay beside, in n_points_*")
mut_pool <- function(pts) { r <- ktrj_cell_counts_pooled(pts); r$n_lost_first <- r$n_points_lost_first; r$n_lost_second <- r$n_points_lost_second; r$n_lost_both <- r$n_points_lost_both; r }
ok(!chk_pooled_a(mut_pool), "MUTATION: n_lost_* that carry the point counts again fail the audit case")
ok(ktrj_summary3(c("better", "better", "unclear")) == "better" && ktrj_summary3(c("better", "not evaluable", "unclear")) == "better" && ktrj_summary3(c("worse", "unclear", "unclear")) == "worse" && ktrj_summary3(c("better", "worse", "unclear")) == "mixed" &&
     ktrj_summary3(c("unclear", "not evaluable", "not evaluable")) == "unclear" && ktrj_summary3(rep("not evaluable", 3)) == "not evaluable" && ktrj_summary3(c("worse", "worse", "better")) == "mixed", "the summary of three primary labels: better, worse, mixed, unclear, not evaluable")
ok(ktrj_agree("better", "better") == "both better" && ktrj_agree("worse", "worse") == "both worse" && ktrj_agree("better", "worse") == "opposite" && ktrj_agree("worse", "better") == "opposite" && ktrj_agree("mixed", "better") == "other" &&
     ktrj_agree("better", "unclear") == "other" && ktrj_agree("not evaluable", "not evaluable") == "other", "agree: both better, both worse, opposite, other")
chk_sum <- function(f) f(c("worse", "better", "unclear")) == "mixed" && f(c("better", "better", "unclear")) == "better" && f(c("worse", "unclear", "unclear")) == "worse" && f(c("unclear", "unclear", "not evaluable")) == "unclear"
ok(chk_sum(ktrj_summary3) && !chk_sum(function(l) if (any(l == "better")) "better" else if (any(l == "worse")) "worse" else ktrj_summary3(l)), "MUTATION: a summary that ignores a `worse` next to a `better` fails (a mixed row must not be called better)")
mkcell <- function(analysis, pair, case, type, rate, measure, label, points = "pooled", generator = "all", support = NA_character_, D = 0.1, extra = NULL) {
  x <- data.frame(analysis = analysis, pair = pair, case = case, arm = "default", type = type, rate_set = rate, points = if (analysis == 1L) points else NA_character_, generator = if (analysis == 1L) generator else NA_character_,
                  support = support, measure = measure, label = label, D = D, D_low = D - .05, D_high = D + .05, stringsAsFactors = FALSE)
  x$label_onmap <- NA_character_; x$d_start_share <- NA_real_; x$support_share_d0 <- NA_real_; x$support_share_d1 <- NA_real_
  if (!is.null(extra)) for (nm in names(extra)) x[[nm]] <- extra[[nm]]
  x
}
cells <- rbind(
  mkcell(1L, "M-dev", "A", "M-D", "lit1", "change_cor", "better", extra = list(label_onmap = "unclear", d_start_share = -.02)), mkcell(1L, "M-dev", "A", "M-D", "lit1", "cosine_pred", "better"), mkcell(1L, "M-dev", "A", "M-D", "lit1", "log_score", "unclear"),
  mkcell(2L, "M-dev", "A", "M-D", "lit1", "rmse_rel_zero_d0", "worse", support = "dev", extra = list(support_share_d0 = .9, support_share_d1 = .8)), mkcell(2L, "M-dev", "A", "M-D", "lit1", "rmse_rel_zero_d1", "worse", support = "dev"),
  mkcell(2L, "M-dev", "A", "M-D", "lit1", "sign_acc_01", "unclear", support = "dev"),
  mkcell(1L, "M-main", "A", "M-D", "lit1", "change_cor", "better"), mkcell(1L, "M-main", "A", "M-D", "lit1", "cosine_pred", "better"), mkcell(1L, "M-main", "A", "M-D", "lit1", "log_score", "better"),
  mkcell(2L, "M-main", "A", "M-D", "lit1", "rmse_rel_zero_d0", "better", support = "main"), mkcell(2L, "M-main", "A", "M-D", "lit1", "sign_acc_01", "better", support = "main"),
  mkcell(1L, "M-dev", "A", "N-flat", "lit1", "change_cor", "not evaluable"),
  mkcell(1L, "M-dev", "A", "M-D", "lit1", "change_cor", "worse", points = "tp5", D = -1))
cb <- ktrj_combined(cells, "default")
dv <- cb[cb$build == "dev" & cb$type == "M-D" & cb$case == "A", ]; mn <- cb[cb$build == "main" & cb$type == "M-D" & cb$case == "A", ]
ok(nrow(cb) == 4L && dv$summary_1 == "better" && dv$summary_2 == "worse" && dv$agree == "opposite" && mn$summary_1 == "better" && mn$summary_2 == "better" && mn$agree == "both better",
   "the combined table: one row per type x rate x case x build; the summary of each analysis; `agree`; a cell of another points level does not enter the main reading")
ok(dv$label_onmap_change_cor == "unclear" && near(dv$d_start_share_change_cor, -.02) && near(dv$support_share_d0, .9) && near(dv$support_share_d1, .8) && near(dv$D_change_cor, .1), "beside the labels: label_onmap, d_start_share, support_share_d0 and d1")
nf <- cb[cb$type == "N-flat" & cb$build == "dev", ]; ok(nf$summary_2 == "not evaluable" && nf$agree == "other", "N-flat: analysis 2 has no cell, its summary is not evaluable")
tj <- ktrj_trajectory("A", 10, 150, TRUE, stats::setNames(c(TRUE, TRUE, TRUE, FALSE, TRUE, TRUE), ktrj_day_key(10 + 26 * (2:7))))
ok(identical(tj$tp, 3:8) && identical(tj$scored, c(TRUE, TRUE, TRUE, FALSE, FALSE, FALSE)) && identical(tj$day_status, c("ok", "ok", "ok", "extinct", "ok", "ok")) && all(nzchar(tj$reason[!tj$scored])) && all(!nzchar(tj$reason[tj$scored])),
   "the trajectory table of a target record: days after the first truth-invalid day (150) and a day without cells are not scored, the latter with its own status")
i1 <- ktrj_i1_compare(c(a = .6, b = .4), c(a = .6, b = .4), c(a = 3, b = 1), 0, 2L); i2 <- ktrj_i1_compare(c(a = .6, b = .4), c(a = .5, b = .4, c = .1), c(a = 3, b = 1), 0, 3L)
ok(i1$identical && i1$max_abs == 0 && near(i1$d_log_score, 0) && !i2$identical && near(i2$max_abs, .1) && i2$d_log_score != 0 && is.na(ktrj_i1_compare(NULL, c(a = 1))$max_abs) && ktrj_i1_compare(NULL, NULL)$max_abs == 0, "I1: identical or not, the largest absolute difference, the difference of the log score")
ckeys <- list(analysis = 1L, family = "M", pair = "M-dev", case = "A", arm = "default", type = "M-D", rate_set = "lit1", points = "pooled", generator = "all", support = NULL, role = "main", confounded = FALSE)
stk <- ktrj_cell_stat(base_id, val, "TRJ|boot|1|M-dev|A|default|M-D|lit1|pooled|all|-|euclidean_pred", 2000)
crow <- ktrj_cell_row(ckeys, "euclidean_pred", stk, cc)
ok(nrow(crow) == 1L && crow$direction == "lower" && crow$flip && crow$label == ktrj_label(stk) && crow$key == "TRJ|boot|1|M-dev|A|default|M-D|lit1|pooled|all|-|euclidean_pred" && crow$seed == km_seed(crow$key) && crow$n_eval == cc$n_eval && crow$rule_version == KTRJ$rule_version,
   "a row of trj_cells.tsv: the key, direction and flip, the counts, the statistic, the label, the bootstrap key and its seed")
ok(is_defect(ktrj_cell_row(ckeys, "euclidean_pred", st, cc)), "MUTATION: a statistic made with another bootstrap key than the cell's is a defect (the seed would not be the cell's)")
ac <- ktrj_agree_counts(cb); ok(sum(ac$n) == nrow(cb) && ac$n[ac$build == "dev" & ac$case == "A" & ac$agree == "opposite"] == 1L, "below the table, per build and case, the number of rows of each `agree` value")

# ---- 4. analysis 2: landscape --------------------------------------------------------------------------------------------------------------
cat("== 4. analysis 2: own values, supports, the copy of D1's first part, sign accuracy, Pearson ==\n")
G4 <- as.matrix(expand.grid(1:3, 1:3, 1:3, 1:3)); K81 <- apply(G4, 1L, paste, collapse = "."); l1 <- rowSums(abs(G4 - 2))
dist_of <- ifelse(l1 <= 1, 0L, ifelse(l1 == 2, 1L, 2L))
set.seed(5); fitt <- 1 + 0.4 * cos(G4[, 1] * 1.3) * sin(G4[, 2] * 0.9) + 0.1 * G4[, 3] - 0.07 * l1 + stats::rnorm(81, 0, 0.02)
nodes <- data.frame(karyotype = K81, distance = dist_of, count_t0 = ifelse(dist_of == 0L, 8, 0), count_t1 = ifelse(dist_of == 0L, 4, 0), in_benchmark = TRUE, partner = FALSE,
                    fitness = fitt, rate = fitt - 1, multiplier = 1, dominant = NA_character_, stringsAsFactors = FALSE)
truth <- list(dataset_id = "trjtest-ds", base_id = "b", condition_id = "c", rate_level = "lit1", generator = "abm_karst", design_id = "S4-d2", truth_valid = TRUE, component_class = NA_character_, patches_crossed = 0L, nodes = nodes)
km_check_truth(truth)
set.seed(8); pred_good <- data.frame(karyotype = K81, fitness = 0.9 * nodes$fitness + stats::rnorm(81, 0, 0.05), sd = NA_real_, stringsAsFactors = FALSE)
w <- km_whole_landscape(nodes, pred_good); ex <- ktrj_landscape_extra(nodes, pred_good)
cmp <- function(a, b) isTRUE(all.equal(a, b, tolerance = 1e-12))
ok(cmp(ex$per_distance$rmse, w$rmse) && cmp(ex$per_distance$rmse_rel_zero, w$rmse_rel_zero) && cmp(ex$per_distance$spearman, w$spearman) && cmp(ex$per_distance$edge_sign_accuracy, w$edge_sign_accuracy),
   "the marked copy equals km_whole_landscape in RMSE, relative RMSE, Spearman and sign accuracy per distance (the tie to the audited code)")
n_d <- ex$per_distance$n_sign; ea <- w$edge_sign_accuracy
ok(near(ex$sign01$sign_acc_01, (n_d[1] * ea[1] + n_d[2] * ea[2]) / (n_d[1] + n_d[2])) && ex$sign01$n_sign_01 == n_d[1] + n_d[2] && is.finite(ea[1]) && is.finite(ea[2]), "sign_acc_01 = (n0 * D1's d0 + n1 * D1's d1) / (n0 + n1): the same pairs, the same rule")
ok(near(ex$per_distance$pearson[1], stats::cor({ t <- nodes$rate - sum(km_reference_weights(nodes) * nodes$rate); t[nodes$distance == 0L] }, { pf <- pred_good$fitness; pf <- pf - sum(km_reference_weights(nodes) * pf); pf[nodes$distance == 0L] })),
   "pearson_d0 = the Pearson correlation of the centred prediction and truth over the nodes at distance 0")
pf_flat <- data.frame(karyotype = K81, fitness = 1, sd = NA_real_, stringsAsFactors = FALSE); exf <- ktrj_landscape_extra(nodes, pf_flat)
ok(exf$sign01$sign_acc_01 == 0 && exf$sign01$zero_share_01 == 1 && near(exf$sign01$sign_acc_01_half, .5) && all(exf$per_distance$pearson == 0, na.rm = TRUE), "a flat prediction: sign_acc_01 0 (a zero difference is a wrong sign), zero_share_01 1, sign_acc_01_half 0.5, Pearson 0")
pf_perf <- data.frame(karyotype = K81, fitness = 2 * nodes$fitness + 1, sd = NA_real_, stringsAsFactors = FALSE); exp_ <- ktrj_landscape_extra(nodes, pf_perf)
ok(near(exp_$sign01$sign_acc_01, 1) && exp_$sign01$zero_share_01 == 0 && near(exp_$sign01$sign_acc_01_half, 1) && all(abs(exp_$per_distance$pearson - 1) < 1e-12), "a linear transform of the truth: sign_acc_01 1, zero_share_01 0, half 1, Pearson 1")
nodes_const <- nodes; nodes_const$rate <- 0.1; nodes_const$fitness <- 1.1; exc <- ktrj_landscape_extra(nodes_const, pred_good)
ok(all(is.na(exc$per_distance$pearson)) && is.na(exc$sign01$sign_acc_01) && exc$sign01$n_sign_01 == 0L, "N-flat (all true rates equal): Pearson missing, no informative pair, sign accuracy missing")
pf_tie <- pred_good; pf_tie$fitness[G4[, 1] == 1] <- 1.0; ext <- ktrj_landscape_extra(nodes, pf_tie)
ok(ext$sign01$zero_share_01 > 0 && near(ext$sign01$sign_acc_01_half, ext$sign01$sign_acc_01 + 0.5 * ext$sign01$zero_share_01), "a method with ties: a zero predicted difference is never correct, so half = D1's rule + zero_share / 2 exactly")
chk_sign01 <- function(fn) { z <- fn(nodes, pred_good); near(z$sign01$sign_acc_01, (n_d[1] * ea[1] + n_d[2] * ea[2]) / (n_d[1] + n_d[2])) }
ok(chk_sign01(ktrj_landscape_extra), "the identity of sign_acc_01 is a check function")
ok(!chk_sign01(function(nodes, prediction) { z <- ktrj_landscape_extra(nodes, prediction); z$sign01$sign_acc_01 <- ea[1]; z }), "MUTATION: sign accuracy at distance 0 only fails the identity with D1's per-distance values")
ok(!chk_sign01(function(nodes, prediction) { z <- ktrj_landscape_extra(nodes, prediction); z$sign01$sign_acc_01 <- mean(c(ea[1], ea[2])); z }) || near(n_d[1], n_d[2]), "MUTATION: the unweighted mean of the two distances fails where the pair counts differ")
# own values and supports
mk_pred <- function(src, fit = nodes$fitness) data.frame(karyotype = K81, fitness = fit, sd = NA_real_, source = src, stringsAsFactors = FALSE)
src_dev <- ifelse(seq_len(81) %% 3 == 0, "kriging", ifelse(seq_len(81) %% 5 == 0, "table", "other")); src_main <- ifelse(seq_len(81) %% 3 == 0, "kriging_reconstructed", ifelse(seq_len(81) %% 5 == 0, "table", "kriging_reconstructed"))
pdv <- mk_pred(src_dev); pmn <- mk_pred(src_main)
ok(identical(unname(ktrj_own_value(pdv, "alfak-dev")), src_dev %in% c("table", "kriging")) && identical(unname(ktrj_own_value(pmn, "alfak-main")), src_main == "table") && all(ktrj_own_value(pmn, "alfak-dev") == (src_main %in% c("table", "kriging"))) &&
     all(ktrj_own_value(data.frame(karyotype = K81, fitness = nodes$fitness, sd = NA_real_), "karst")), "own values (N 7.2): alfak-dev table or kriging; alfak-main table only (a reconstruction is not own); karst every finite value")
pna <- pdv; pna$fitness[1:3] <- NA; ok(!any(ktrj_own_value(pna, "alfak-dev")[1:3]), "a missing fitness is never an own value")
ok(is_defect(ktrj_own_value(data.frame(karyotype = K81, fitness = 1, sd = NA_real_), "alfak-main")), "an alfak prediction without `source` is a defect")
kp <- data.frame(karyotype = K81, fitness = nodes$fitness, sd = NA_real_)
sup_dev <- ktrj_support(nodes, list(list(prediction = kp, method = "karst"), list(prediction = pdv, method = "alfak-dev")))
sup_main <- ktrj_support(nodes, list(list(prediction = kp, method = "karst"), list(prediction = pmn, method = "alfak-main")))
ok(setequal(sup_dev, K81[src_dev %in% c("table", "kriging")]) && setequal(sup_main, K81[src_main == "table"]), "the support of a comparison: the nodes where every member has an own value")
ss <- ktrj_support_share(nodes, sup_dev); ok(all(is.finite(ss)) && near(ss[["support_share_d0"]], mean(K81[dist_of == 0L] %in% sup_dev)) && names(ss)[1] == "support_share_d0", "the support share per distance (N 7.3)")
fos <- ktrj_fit_on_support(truth, pred_good, K81)
fm0 <- km_fit_measures(truth, pred_good)
ok(cmp(fos$rmse_d0, fm0$rmse_d0) && cmp(fos$spearman_d1, fm0$spearman_d1) && cmp(fos$edge_sign_accuracy_d0, fm0$edge_sign_accuracy_d0) && cmp(fos$rmse_rel_zero_d1, fm0$rmse_rel_zero_d1) &&
     cmp(fos$r_large_all, fm0$r_large_all) && cmp(fos$edge_rmse_rel_zero_d0, fm0$edge_rmse_rel_zero_d0) && fos$n_support == 81L, "on the whole node table the support version equals D1's km_fit_measures (RMSE, Spearman, sign accuracy, R-large)")
sub <- K81[1:50]; fo2 <- ktrj_fit_on_support(truth, pred_good, sub); wl2 <- km_whole_landscape(nodes[nodes$karyotype %in% sub, ], pred_good)
ok(cmp(fo2$rmse_d1, wl2$rmse[2]) && cmp(fo2$n_nodes_d0, wl2$n_nodes[1]) && fo2$n_support == 50L, "on a support D1's function runs on the nodes of the support only")
sup_ok <- K81[c(1:70)]; pp_s <- pred_good; pp_s$fitness[!(pp_s$karyotype %in% sup_ok)] <- NA
ok(cmp(ktrj_fit_on_support(truth, pred_good, sup_ok)$r_large_all, km_r_large(km_edge_truth(truth), km_edge_dp(km_edge_truth(truth), pp_s))$value[1]), "R-large on a support: the edges of the whole truth (theta does not depend on the support), the prediction missing outside it")
nd <- list(A = nodes, B = nodes, C = nodes); nd$B$count_t0 <- nd$A$count_t0; nd$C <- nd$A[nd$A$karyotype %in% K81[1:60], ]
ct <- ktrj_common_table(nd)
ok(nrow(ct) == 60L && all(ct$count_t1 == 0) && all(ct$count_t0 == nodes$count_t0[match(ct$karyotype, nodes$karyotype)]), "the common table (N 7.3): the benchmark nodes at the same distance in every case; count_t0 = the count at tp1, count_t1 = 0")
nd2 <- nd; nd2$B$distance[nd2$B$karyotype == K81[1]] <- 1L
ok(!(K81[1] %in% ktrj_common_table(nd2)$karyotype), "a node at another distance in one case is not common")
nd3 <- nd; nd3$B$count_t0[1] <- 99; ok(is_defect(ktrj_common_table(nd3)), "a different count at tp1 in two node tables is a defect")

# ---- 5. the view, the rebuilt draw, identity items ----------------------------------------------------------------------------------------
cat("== 5. the view of case C, the rebuilt draw (R5), R2, identity (e), R1 to R4 ==\n")
cm <- matrix(c(5, 0, 3, 0, 2, 0, 0, 7, 0, 1, 0, 0, 4, 0, 6, 0, 0, 0, 0, 9), nrow = 5, dimnames = list(c("1.1", "1.2", "1.3", "1.4", "1.5"), c("0", "26", "52", "78")))
cm[] <- 0; cm["1.1", ] <- c(5, 0, 2, 0); cm["1.2", ] <- c(0, 0, 0, 4); cm["1.3", ] <- c(3, 1, 0, 6); cm["1.4", ] <- c(0, 2, 0, 0)
tr <- list(counts = cm, days = c(10, 36, 62, 88), days_rel = c(0, 26, 52, 78), depth = 220, cutoff_day = 88, t0 = 10)
vC <- ktrj_view(tr, c(1L, 4L))
ok(identical(colnames(vC$counts), c("0", "78")) && identical(rownames(vC$counts), c("1.1", "1.2", "1.3")) && identical(vC$days, c(10, 88)) && identical(vC$days_rel, c(0, 78)) && vC$depth == 220 && vC$cutoff_day == 88 && vC$t0 == 10,
   "the view of case C: columns 1 and 4 (times 0 and 78), the rows that are 0 in both dropped (the row order kept), days cut, the rest unchanged")
ok(identical(ktrj_view(tr, NULL), tr), "for any other variant the view is the data set itself, untouched")
snaps <- stats::setNames(lapply(0:7, function(k) { s <- snap * (1 + 0.1 * k * (seq_along(snap) %% 3)); s[names(snap)] }), ktrj_day_key(ktrj_tp_days(10)))
dr2 <- ktrj_regen_draw(snaps[["62"]], "trjtest-pop", 62, stub_seed)
ok(identical(names(dr2$draw640), names(dr2$draw640)[order(names(dr2$draw640))]) && sum(dr2$draw640) == 640 && sum(dr2$draw220) == 220 && all(dr2$draw220 <= dr2$draw640[names(dr2$draw220)]) && all(dr2$draw640 > 0),
   "the rebuilt draw: 640 cells in name order, the 220-cell subsample nested in it")
dr3 <- ktrj_regen_draw(snaps[["62"]], "trjtest-pop", 62, stub_seed); ok(identical(dr2, dr3), "the rebuild is deterministic")
rec <- character(0); ktrj_regen_draw(snaps[["62"]], "trjtest-pop", 62, function(k) { rec <<- c(rec, k); set.seed(1) })
ok(identical(rec, c("obs|trjtest-pop|62|640", "obs_sub|trjtest-pop|62|220")), "the draw uses the writer's two seed keys, in this order")
ok(identical(ktrj_regen_draw(NULL, "p", 10, stub_seed)$status, "extinct") && identical(ktrj_regen_draw(c(a = 0), "p", 10, stub_seed)$status, "extinct") && is.null(ktrj_regen_draw(numeric(0), "p", 10, stub_seed)$draw640), "a missing or empty snapshot gives status extinct and no draw")
ok(!identical(ktrj_regen_draw(snaps[["62"]], "trjtest-pop2", 62, stub_seed)$draw640, dr2$draw640), "another population gives another draw (the key holds the id)")
ok(!exists("kn_set_seed") && is_defect(ktrj_regen_draw(snaps[["62"]], "trjtest-pop", 62, NULL)), "without the writer's kn_set_seed and without a stub the function stops")
# a made-up population with all eight days; ds8 and the smaller data sets derived from the rebuilt draws
build_world <- function(pop_id = "trjtest-pop", T0 = 10) {
  days <- ktrj_tp_days(T0); ks <- sort(unique(unlist(lapply(snaps, names))), method = "radix")
  reb <- lapply(seq_along(days), function(k) ktrj_regen_draw(snaps[[ktrj_day_key(days[k])]], pop_id, days[k], stub_seed))
  mat <- function(n) { m <- matrix(0, length(ks), n, dimnames = list(ks, as.character(days[1:n] - days[1]))); for (k in 1:n) m[names(reb[[k]]$draw220), k] <- reb[[k]]$draw220; m[rowSums(m) > 0, , drop = FALSE] }
  list(days = days, reb = reb, E = list(counts = mat(8), days = days), B = list(counts = mat(4), days = days[1:4]), A = list(counts = mat(2), days = days[1:2]),
       stored = list(A = list(draw640 = reb[[3]]$draw640, draw220 = reb[[3]]$draw220), B = list(draw640 = reb[[5]]$draw640, draw220 = reb[[5]]$draw220)))
}
W <- build_world()
r5 <- ktrj_r5(snaps, "trjtest-pop", 10, W$E, W$A, W$B, W$stored, stub_seed)
ok(ktrj_checks_pass(r5$checks) && sum(r5$checks$ok %in% TRUE) == 8L + 2L + 2L && !anyNA(r5$checks$ok), "item R5 passes on a consistent world: parts a (8 days), b (tp3, tp5), c (dsA, dsB)")
W2 <- W; W2$E$counts[1, 4] <- W2$E$counts[1, 4] + 1
r5b <- ktrj_r5(snaps, "trjtest-pop", 10, W2$E, W$A, W$B, W$stored, stub_seed); ok(!ktrj_checks_pass(r5b$checks) && identical(r5b$checks$part[r5b$checks$ok %in% FALSE], "R5a_tp4"), "MUTATION: one cell changed in column 4 of ds8 fails part a at tp4 only")
W3 <- W; W3$stored$B$draw640[1] <- W3$stored$B$draw640[1] - 1
ok(identical(ktrj_r5(snaps, "trjtest-pop", 10, W$E, W$A, W$B, W3$stored, stub_seed)$checks$part[ktrj_r5(snaps, "trjtest-pop", 10, W$E, W$A, W$B, W3$stored, stub_seed)$checks$ok %in% FALSE], "R5b_B_tp5"), "MUTATION: a changed stored 640-cell draw at tp5 fails part b")
W4 <- W; W4$A$counts[1, 2] <- W4$A$counts[1, 2] + 1; ok(!ktrj_checks_pass(ktrj_r5(snaps, "trjtest-pop", 10, W$E, W4$A, W$B, W$stored, stub_seed)$checks), "MUTATION: a changed column of dsA fails part c")
ok(!ktrj_checks_pass(ktrj_r5(snaps, "trjtest-other", 10, W$E, W$A, W$B, W$stored, stub_seed)$checks), "MUTATION: another population id in the seed key fails part a")
ok(!ktrj_checks_pass(ktrj_r5(snaps, "trjtest-pop", 10, W$E, W$A, W$B, W$stored, function(key) set.seed(km_seed(paste0(key, "x"))))$checks), "MUTATION: another seed rule (the writer's function differs) fails part a")
r5n <- ktrj_r5(snaps, "trjtest-pop", 10, list(counts = NULL, days = W$days), W$A, W$B, W$stored, stub_seed)
ok(all(is.na(r5n$checks$ok[grepl("^R5a", r5n$checks$part)])) && ktrj_checks_pass(r5n$checks), "where ds8 has no counts part a is not applicable (NA), the rest still runs")
# fix round (audit 2.6, finding 12): a stored draw while the rebuilt day is extinct is a failure, not "not applicable"
snaps_x <- snaps[setdiff(names(snaps), ktrj_day_key(W$days[3]))]
r5x <- ktrj_r5(snaps_x, "trjtest-pop", 10, W$E, W$A, W$B, W$stored, stub_seed)
ok(identical(r5x$checks$ok[r5x$checks$part == "R5b_A_tp3"], FALSE) && !ktrj_checks_pass(r5x$checks) && isTRUE(r5x$checks$ok[r5x$checks$part == "R5b_B_tp5"]), "R5 b: a stored draw at tp3 while the rebuilt tp3 is extinct is a failure (FALSE, not NA); tp5 still passes")
r5y <- ktrj_r5(snaps_x, "trjtest-pop", 10, W$E, W$A, W$B, list(A = NULL, B = W$stored$B), stub_seed)
ok(is.na(r5y$checks$ok[r5y$checks$part == "R5b_A_tp3"]), "R5 b: no stored draw and an extinct rebuilt day stays not applicable (NA)")
# R2
r2a <- ktrj_r2_a(W$A, W$B, W$E, 10); ok(ktrj_checks_pass(r2a) && !anyNA(r2a$ok), "R2 a passes: days, 220 cells per column, dsA in dsB, dsB in ds8")
Wm <- W; Wm$B$counts[1, 1] <- Wm$B$counts[1, 1] + 1; ok(!ktrj_checks_pass(ktrj_r2_a(W$A, Wm$B, W$E, 10)), "MUTATION: a column of dsB that differs from dsA and ds8 fails R2 a")
Wd <- W; Wd$E$days[3] <- 99; ok(!ktrj_checks_pass(ktrj_r2_a(W$A, W$B, Wd$E, 10)), "MUTATION: a wrong day in ds8 fails R2 a")
vCw <- ktrj_view(list(counts = W$B$counts, days = W$B$days, days_rel = W$B$days - W$B$days[1], depth = 220, cutoff_day = 88, t0 = 10), c(1L, 4L))
r2b <- ktrj_r2_b(W$A, W$B, W$E, vCw); ok(ktrj_checks_pass(r2b) && sum(r2b$ok %in% TRUE) == 3L && grepl("all-zero rows", r2b$detail[r2b$part == "b_zero_rows"]), "R2 b passes: the view equals the columns without the zero rows; the parents equal the columns of ds8; the zero rows are recorded")
vCm <- vCw; vCm$counts[1, 1] <- vCm$counts[1, 1] + 1; ok(!ktrj_checks_pass(ktrj_r2_b(W$A, W$B, W$E, vCm)), "MUTATION: a view that differs from columns 1, 4 of dsB fails R2 b")
Wp <- W; Wp$E$counts[, 4] <- rev(Wp$E$counts[, 4]); ok(!ktrj_checks_pass(ktrj_r2_b(W$A, W$B, Wp$E, vCw)), "MUTATION: another parent in ds8 fails R2 b")
ok(ktrj_checks_pass(ktrj_r2_c(W$reb[[5]]$draw640, W$reb[[5]]$draw220)) && !ktrj_checks_pass(ktrj_r2_c(W$reb[[5]]$draw640, W$reb[[5]]$draw640[1:3] * 100)) && is.na(ktrj_r2_c(NULL, NULL)$ok), "R2 c: nesting holds for the rebuilt draws; a 220-cell count above the 640-cell one fails; no draw is NA")
eh <- list(parent = Pp, U = U8, ref_set = NULL, f0 = .1); ee <- ent[KTRJ$r2_d_entry_fields]
ok(ktrj_checks_pass(ktrj_r2_d(ee, ee, eh, eh)) && is.na(ktrj_r2_d(ee, NULL, eh, eh)$ok), "R2 d: the TRJ entry equals package E's; where package E keeps none it is skipped (NA)")
ee2 <- ee; ee2$S_size <- ee2$S_size + 1L; ok(!ktrj_checks_pass(ktrj_r2_d(ee2, ee, eh, eh)), "MUTATION: a different S_size fails R2 d")
eh2 <- eh; eh2$f0 <- .2; ok(!ktrj_checks_pass(ktrj_r2_d(ee, ee, eh2, eh)), "MUTATION: a different f0 in the header fails R2 d")
dsx <- function(fi = NA, sf = TRUE, sc = c(`62` = TRUE)) list(first_invalid_day = fi, scored_fit = sf, scored_forecast = sc, train_days = c(10, 36), train_has_cells = c(TRUE, TRUE))
r2e <- ktrj_r2_e(dsx(), dsx(), dsx(), NA, list(A = c(`62` = TRUE), B = c(`62` = TRUE))); ok(ktrj_checks_pass(r2e) && !anyNA(r2e$ok), "R2 e passes: first_invalid_day equal, scored_fit equals the writer's rule, the scored flag equals scored_forecast")
ok(!ktrj_checks_pass(ktrj_r2_e(dsx(), dsx(fi = 100), dsx(), NA, list(A = c(`62` = TRUE), B = c(`62` = TRUE)))), "MUTATION: a different first_invalid_day in dsB fails R2 e")
# fix round (audit 2.6, finding 13): a first_invalid_day that is NULL (or of another length) in one object does not drop out of the comparison
dsn <- dsx(); dsn["first_invalid_day"] <- list(NULL)
ok(identical(dsn$first_invalid_day, NULL) && "first_invalid_day" %in% names(dsn), "(test input) a data set whose first_invalid_day is NULL")
ok(!ktrj_checks_pass(ktrj_r2_e(dsn, dsx(fi = 160), dsx(fi = 160), 160, list(A = c(`62` = TRUE), B = c(`62` = TRUE)))), "R2 e: first_invalid_day NULL in dsA and 160 elsewhere fails")
ok(!ktrj_checks_pass(ktrj_r2_e(dsn, dsx(), dsx(), NA, list(A = c(`62` = TRUE), B = c(`62` = TRUE)))), "R2 e: NULL in dsA against NA elsewhere fails (a missing field is not an NA)")
ok(!ktrj_checks_pass(ktrj_r2_e(dsx(fi = 160), dsx(fi = 160), dsx(fi = 160), c(160, 200), list(A = c(`62` = TRUE), B = c(`62` = TRUE)))), "R2 e: a first_invalid_day of length 2 in the population fails")
ok(ktrj_checks_pass(ktrj_r2_e(dsx(fi = 160), dsx(fi = 160), dsx(fi = 160), 160, list(A = c(`62` = TRUE), B = c(`62` = TRUE)))) && ktrj_checks_pass(ktrj_r2_e(dsn, dsn, dsn, NULL, list(A = c(`62` = TRUE), B = c(`62` = TRUE)))), "R2 e: equal values (160 everywhere; NULL everywhere) still pass")
ok(!ktrj_checks_pass(ktrj_r2_e(dsx(), dsx(), dsx(), NA, list(A = c(`62` = FALSE), B = c(`62` = TRUE)))), "MUTATION: a scored flag that differs from scored_forecast fails R2 e")
ok(!ktrj_checks_pass(ktrj_r2_e(dsx(sf = FALSE), dsx(), dsx(), NA, list(A = c(`62` = TRUE), B = c(`62` = TRUE)))), "MUTATION: scored_fit that differs from the writer's rule fails R2 e")
# the scored rule (F18) and the TRJ rule of N 5.3
ok(ktrj_scored_fit(c(TRUE, TRUE), c(10, 36), NA) && ktrj_scored_fit(c(TRUE, TRUE), c(10, 36), 50) && !ktrj_scored_fit(c(TRUE, TRUE), c(10, 36), 36) && !ktrj_scored_fit(c(TRUE, FALSE), c(10, 36), NA), "scored_fit (F18): every training day has cells and is before the first truth-invalid day")
ok(ktrj_scored_forecast(62, TRUE, TRUE, NA) && !ktrj_scored_forecast(62, TRUE, TRUE, 62) && !ktrj_scored_forecast(62, FALSE, TRUE, NA) && !ktrj_scored_forecast(62, TRUE, FALSE, NA) && ktrj_scored_forecast(62, TRUE, TRUE, 63), "scored_forecast (F18)")
d1 <- ktrj_day_scored(62, NA, TRUE, TRUE); d2 <- ktrj_day_scored(62, 62, TRUE, TRUE); d3 <- ktrj_day_scored(62, NA, TRUE, FALSE); d4 <- ktrj_day_scored(62, NA, FALSE, TRUE)
ok(d1$scored && d1$day_status == "ok" && !d2$scored && d2$day_status == "ok" && !d3$scored && d3$day_status == "extinct" && !d4$scored && nzchar(d4$reason), "a trajectory day: scored, or not (first invalid day, an extinct day with its own status, scored_fit FALSE)")
ok(identical(ktrj_day_scored(62, NA, TRUE, TRUE)$scored, ktrj_scored_forecast(62, TRUE, TRUE, NA)) && identical(ktrj_day_scored(70, 62, TRUE, TRUE)$scored, ktrj_scored_forecast(70, TRUE, TRUE, 62)), "the TRJ rule agrees with the writer's wherever both are defined (R2 e)")
# target entry checks
tgt <- list(U = U8, horizons = list(`26` = ent)); ok(isTRUE(ktrj_check_target(tgt)), "the target record check passes on a consistent entry")
bad_t <- function(f) { t <- tgt; t$horizons[["26"]] <- f(ent); is_defect(ktrj_check_target(t)) }
ok(bad_t(function(e) { e$draw[1] <- e$draw[1] + 1; e }) && bad_t(function(e) { e$draw220[1] <- e$draw220[1] + 1; e }) && bad_t(function(e) { e$truth_out_sumsq <- e$truth_out_sumsq + 5; e }) &&
     bad_t(function(e) { e$truth_out_cells <- e$truth_out_cells + 1; e }) && bad_t(function(e) { names(e$truth_on_U)[1] <- "9.9.9"; e }) && bad_t(function(e) { e$draw_source <- "stored"; e }) && bad_t(function(e) { e$truth_centroid <- NULL; e }),
   "MUTATION: a draw that is not 640 cells, a 220-cell draw of another size, a histogram that disagrees, a broken sum, truth outside U, a draw not rebuilt, a missing field: each is a defect")
# identity (e) of a refit and the 5% stop
mk_fit <- function(mu, k = c("a", "b", "c"), status = "ok") list(status = status, map = data.frame(k = k, mean = mu, stringsAsFactors = FALSE))
fs <- mk_fit(c(.1, .2, .3)); ie <- ktrj_identity_e(mk_fit(c(.1, .2, .3)), fs)
ok(ie$ok && ie$bit_identical && ie$max_rel == 0, "identity (e): equal maps pass (bit identical)")
ie2 <- ktrj_identity_e(mk_fit(c(.1, .2, .3 + 1e-12)), fs); ok(ie2$ok && !ie2$bit_identical && ie2$max_rel < 1e-9, "identity (e): a relative difference of 3e-12 passes within 1e-9, not bit identical (counted beside)")
ok(!ktrj_identity_e(mk_fit(c(.1, .2, .3 + 1e-6)), fs)$ok && !ktrj_identity_e(mk_fit(c(.1, .2, .3), k = c("a", "c", "b")), fs)$ok && !ktrj_identity_e(mk_fit(c(.1, .2, .3), status = "error"), fs)$ok &&
     !ktrj_identity_e(list(status = "ok", map = NULL), fs)$ok && ktrj_identity_e(list(status = "error", map = NULL), list(status = "error", map = NULL))$ok, "MUTATION: a difference of 3e-7, another map$k, another status, one fit without a map: each fails; two fits without a map are equal")
rg <- ktrj_refit_groups(data.frame(method = "karst", arm = "default", rate_id = rep(c("lit1", "lit2"), each = 20), refit_differs = c(rep(FALSE, 19), TRUE, rep(FALSE, 18), TRUE, TRUE)))
ok(identical(rg$stop, c(FALSE, TRUE)) && near(rg$share[2], .1) && rg$n_differs[1] == 1L, "stop S-T2: more than 5% refit_differs in a method x arm x rate group (1 of 20 = 5% is not more; 2 of 20 is)")
# R1 to R4
rc <- list(status = "ok", convergence = 0L, map = data.frame(k = "a", mean = .1), domain = "d", prediction = data.frame(k = "a", f = 1), minobs = 10L, beta_given = 5e-5, seed = 7L, extra = list(as_alfak_seed = 9L, series_e2_literal = "anchored"))
ok(ktrj_item_r1a(rc, rc)$ok && identical(ktrj_item_r1a({ z <- rc; z$extra$as_alfak_seed <- 8L; z }, rc)$differ, "as_alfak_seed") && identical(ktrj_item_r1a({ z <- rc; z$prediction$f <- 2; z }, rc)$differ, "prediction"), "R1 a: identical() on the nine fields; a different field is named")
fc <- list(x0 = c(a = 1), replicates = list(1), q = list(`26` = c(a = 1)), status = c(`26` = "ok"), start_share = 1, beta_forecast = 5e-5, map = data.frame(k = "a", mean = .1, extra = 1), fit_ids = data.frame(fit_id = "f", sha256 = "s"),
           engine = list(settings = KE2$abm, abm_seeds = 1:5, build = list(build_id = "b")))
ok(ktrj_item_r1b(fc, fc)$ok && identical(ktrj_item_r1b({ z <- fc; z$engine$abm_seeds <- 2:6; z }, fc)$differ, "abm_seeds") && identical(ktrj_item_r1b({ z <- fc; z$map$extra <- 5; z }, fc)$ok, TRUE) && identical(ktrj_item_r1b({ z <- fc; z$map$mean <- .2; z }, fc)$differ, "map"),
   "R1 b: the eleven forecast fields; the map is compared on k and mean only")
tg1 <- list(parent = Pp, U = U8, ref_set = NULL, f0 = .1, unscored_horizons = character(0), horizons = list(`26` = c(list(target_day = 62), ee))); tg2 <- tg1
ok(ktrj_item_r1c(tg1, tg2)$ok && grepl("h26", ktrj_item_r1c({ z <- tg1; z$horizons[["26"]]$S_size <- 99L; z }, tg2)$differ), "R1 c: header and per-horizon fields; a difference names the horizon")
ok(ktrj_item_r3(rc, rc, "fit")$ok && !ktrj_item_r3(rc, { z <- rc; z$status <- "error"; z }, "fit")$ok && ktrj_item_r3(rc, { z <- rc; z$seed <- 1L; z }, "fit")$ok && ktrj_item_r3(fc, fc, "forecast")$ok && !ktrj_item_r3(fc, { z <- fc; z$q[["26"]] <- c(a = .9); z }, "forecast")$ok &&
     ktrj_item_r3(tg1, tg2, "target")$ok && !ktrj_item_r3(tg1, { z <- tg1; z$f0 <- 5; z }, "target")$ok, "R3: map, prediction, status of a fit; x0, replicates, q, status of a forecast; every field of a target record")
ok(ktrj_item_r4(rc, rc)$ok && !ktrj_item_r4({ z <- rc; z$extra$series_e2_literal <- "pairwise"; z }, rc)$ok && !ktrj_item_r4({ z <- rc; z$domain <- "e"; z }, rc)$ok, "R4: status, convergence, map, domain, and the literal 'anchored'")

# ---- 6. samples, task tables, counts --------------------------------------------------------------------------------------------------------
cat("== 6. the samples, the task tables on a synthetic design, the counts of N 11.3 ==\n")
mk_pop <- function(rate, i, set, cond) {
  pid <- sprintf("trjtest-%s-%s-%d", rate, sub(" ", "_", set), i)
  do.call(rbind, lapply(unname(KTRJ$designs), function(des) data.frame(dataset_id = paste0(pid, "__", des), population_id = pid, base_seed = 100 + i, condition_id = cond, set = set, rate_id = rate, generator = "abm_karst",
         design_id = des, split = "development", cutoff_day = 10, n_tp = c(`T2-i2-d2` = 2L, `S4-d2` = 4L, `S8-d2` = 8L)[[des]], beta_own = KR2$beta_levels[[rate]], stringsAsFactors = FALSE)))
}
nmain <- c(lit1 = 3L, lit2 = 2L, lit3 = 4L, lit4 = 1L); nr1 <- 3L
ds0 <- NULL
for (rt in names(nmain)) for (i in seq_len(nmain[[rt]])) ds0 <- rbind(ds0, mk_pop(rt, i, c("M-G controls", "M-D", "M-F")[i %% 3 + 1L], "cond"))
for (i in seq_len(nr1)) ds0 <- rbind(ds0, mk_pop("r1", i, c("M-G controls", "M-D", "M-F")[i %% 3 + 1L], "cond"))
pops0 <- ktrj_population_table(ds0)
ok(nrow(pops0) == 13L && all(grepl("__T2-i2-d2$", pops0$ds_t2)) && all(grepl("__S4-d2$", pops0$ds_s4)) && all(grepl("__S8-d2$", pops0$ds_s8)) && all(startsWith(pops0$ds_s8, pops0$population_id)), "the population table: one row per population with its three data sets")
ok(is_defect(ktrj_population_table(ds0[-1L, ])) && is_defect(ktrj_population_table(rbind(ds0, ds0[1L, ]))), "MUTATION: a population that lacks one of its three data sets, or has two, is a defect")
smp <- ktrj_samples(pops0[, c("population_id", "set", "rate_id")], NULL)
cells0 <- unique(paste(pops0$set, pops0$rate_id, sep = "|"))
ok(length(smp$r) == length(cells0) && all(smp$r %in% pops0$population_id) && length(smp$pilot) >= length(smp$r) && all(smp$r %in% smp$pilot) && !anyDuplicated(smp$pilot), "the samples: one population per cell for item R; the pilot holds them and the next of each cell")
oneh <- pops0[paste(pops0$set, pops0$rate_id, sep = "|") == names(which.max(table(paste(pops0$set, pops0$rate_id, sep = "|")))), ]
hh <- vapply(oneh$population_id, function(d) digest::digest(enc2utf8(paste0("karst_next|trj|repro|", d)), "sha256", serialize = FALSE), ""); first <- oneh$population_id[order(hh, method = "radix")][1L]
ok(first %in% smp$r && identical(ktrj_sample_hash("x"), digest::digest(enc2utf8("karst_next|trj|repro|x"), "sha256", serialize = FALSE)), "the first of a cell is the first in radix order of sha256('karst_next|trj|repro|<population_id>')")
ok(identical(ktrj_samples(pops0[rev(seq_len(nrow(pops0))), c("population_id", "set", "rate_id")], NULL)$r, smp$r) && !identical(ktrj_sample_hash("x"), digest::digest(enc2utf8("karst_next|trj|x"), "sha256", serialize = FALSE)), "the sample does not depend on the input order; the study's prefix matters")
sm2 <- ktrj_samples(pops0[, c("population_id", "set", "rate_id")], setdiff(pops0$population_id, first))
ok(!(first %in% sm2$r) && length(sm2$r) == length(smp$r) && first %in% sm2$pilot, "an ineligible first population is skipped for item R and kept in the pilot")
sm3 <- ktrj_samples(pops0[, c("population_id", "set", "rate_id")], character(0)); ok(length(sm3$r) == 0L && sum(sm3$cells$n_eligible) == 0L && all(sm3$cells$in_pilot <= 1L), "a cell with no eligible population is reported; the pilot takes what it has")
tt <- ktrj_task_tables(ds0, smp$r, smp$pilot)
cc0 <- ktrj_check_counts(tt, nmain, nr1)
ok(all(cc0$ok) && nrow(cc0) == 11L + 4L, "the counts of the task tables on a synthetic design equal the formulas of N 11.3 (every item)")
ex0 <- ktrj_expected_counts(nmain, nr1); P0 <- 13L; M0 <- 10L
ok(ex0$forecast_total == 15L * P0 + 13L * M0 && ex0$new_fits_total == 5L * (P0 + M0) && ex0$refits_total == 3L * (P0 + M0) && ex0$reused_total == 6L * (P0 + M0) && ex0$truth_tasks == P0 && ex0$target_records == 2L * P0 && ex0$unit_tasks == P0 &&
     ex0$trajectory_units == 14L * (2L * M0 + nr1) && ex0$unit_rows_planned == 92L * (2L * M0 + nr1) && ex0$fits_scored == 11L * (2L * M0 + nr1), "the expected counts are the formulas of N 11.3 (per population: 15 and 13 forecasts, 8 fits, 14 trajectory units, 92 unit rows, 11 scored fits)")
full <- ktrj_expected_counts(c(lit1 = 327L, lit2 = 295L, lit3 = 302L, lit4 = 296L), 380L)
ok(full$populations == 1600L && full$reused_default == 9600L && full$reused_oracle == 7320L && full$reused_total == 16920L && full$new_fits_default == 8000L && full$new_fits_oracle == 6100L && full$new_fits_total == 14100L && full$refits_default == 4800L &&
     full$refits_oracle == 3660L && full$refits_total == 8460L && full$truth_tasks == 1600L && full$forecast_default == 24000L && full$forecast_oracle == 15860L && full$forecast_total == 39860L && full$forecast_beta_5e5 == 21560L &&
     identical(unname(full$forecast_beta_level), c(4905L, 4425L, 4530L, 4440L)) && full$target_records == 3200L && full$unit_tasks == 1600L && full$population_arms == 2820L && full$trajectory_units == 39480L && full$unit_rows_planned == 259440L && full$fits_scored == 31020L,
   "the formulas give every number of N 11.3 for the full design (1,600; 16,920; 14,100; 8,460; 39,860; 24,000 + 15,860; 21,560; 3,200; 2,820; 39,480; 259,440; 31,020)")
ok(all(tt$fit$arm[tt$fit$rate_id == "r1"] == "both") && !any(tt$fit$arm == "oracle" & tt$fit$rate_id == "r1") && !any(tt$forecast$arm == "oracle" & tt$forecast$rate_id == "r1") && all(tt$forecast$arm[tt$forecast$method == "ref_true_landscape"] == "both"), "r1 rows and the true-landscape reference are filed `both`; an r1 population has no oracle row")
ok(all(tt$forecast$seed_key == paste0("E1|forecast_abm|", tt$forecast$dataset_id)) && all(tt$fit$seed_key[tt$fit$variant == "TRJ-B-default"] == sprintf("fit|%s|%s|default", tt$fit$dataset_id[tt$fit$variant == "TRJ-B-default"], tt$fit$method[tt$fit$variant == "TRJ-B-default"])), "forecast seeds are the base data set's; the prediction refits carry package E's seed key")
fc_c <- tt$forecast[tt$forecast$variant == "TRJ-C", ]; fc_a <- tt$forecast[tt$forecast$variant == "TRJ-A", ]
ok(all(fc_c$fit_root == "TRJ") && all(fc_c$fit_ids %in% tt$fit$row_id) && all(fc_a$fit_root[fc_a$method %in% KR2$fit_methods] == "E") && all(grepl("__default$", fc_a$fit_ids[fc_a$method %in% KR2$fit_methods])) && all(fc_a$horizons == "26;52;78;104;130;156") &&
     all(tt$forecast$horizons[tt$forecast$variant %in% c("TRJ-B", "TRJ-C", "TRJ-BC")] == "26;52;78;104") && all(tt$forecast$horizons[tt$forecast$variant == "TRJ-A-repro"] == "11;26;70"), "forecast rows: case C reads the TRJ-C fits, A and B read package E's default fits; horizons by case; item R at 11, 26, 70")
ok(all(tt$forecast$dataset_id[tt$forecast$variant %in% c("TRJ-B", "TRJ-C", "TRJ-BC", "TRJ-B-pairwise", "TRJ-B-state_space")] %in% pops0$ds_s4) && all(tt$forecast$dataset_id[tt$forecast$variant %in% c("TRJ-A", "TRJ-A-repro")] %in% pops0$ds_t2), "cases B and C stand on dsB; case A on dsA")
ok(sum(tt$forecast$variant == "TRJ-BC" & tt$forecast$method == "ref_neutral") == 13L + M0 && sum(tt$forecast$variant == "TRJ-BC" & tt$forecast$method == "ref_true_landscape") == 13L, "B and C share one pair of reference runs per population (TRJ-BC): neutral in both arms, true landscape once")
ok(sum(tt$targets$trj_case == "A") == 13L && sum(tt$targets$trj_case == "BC") == 13L && all(tt$targets$written_by %in% tt$forecast$row_id) && all(startsWith(tt$targets$row_id, tt$targets$dataset_id)), "the target records: one per population for case A and for cases B and C, each beside its true-landscape forecast")
ok(nrow(tt$truth) == 13L && all(tt$truth$dataset_id == tt$truth$ds_s4) && all(tt$truth$node_seed_key_B == paste0("nodes|", tt$truth$ds_s4, "|trj|B")) && all(tt$truth$node_seed_key_C == paste0("nodes|", tt$truth$ds_s4, "|trj|C")), "the truth step: one task per population, two node seed keys")
ok(sum(tt$fit$item == "repro") == length(smp$r) && sum(tt$forecast$item == "repro") == 5L * length(smp$r) && all(tt$fit$r_sample[tt$fit$item == "repro"]) && all(tt$forecast$pilot[tt$forecast$population_id %in% smp$pilot]), "item R rows: one TRJ-A-default fit and five TRJ-A-repro forecasts per sampled population; the pilot flag marks every row of its populations")
ok(all(tt$fit$arm[tt$fit$item == "repro"] %in% c("default", "both")) && all(tt$forecast$arm[tt$forecast$item == "repro"] %in% c("default", "both")), "item R runs in the default arm (both at r1)")
tts <- ktrj_task_tables(ds0, smp$r, smp$pilot); ok(identical(tts$forecast$row_id, tt$forecast$row_id) && identical(tts$fit$row_id, tt$fit$row_id), "the tables are deterministic")
# mutations of the tables
mtab <- function(f) is_defect(ktrj_check_task_tables(f(tt)))
ok(mtab(function(x) { x$forecast$row_id[2] <- x$forecast$row_id[1]; x }), "MUTATION: a duplicate forecast id is a defect")
ok(mtab(function(x) { x$fit$seed_key[1] <- "fit|other|karst|TRJ-C"; x }), "MUTATION: a fit seed key that is not the note's is a defect")
ok(mtab(function(x) { x$forecast$seed_key[1] <- "E1|forecast_abm|other"; x }), "MUTATION: a forecast seed key that is not the base data set's is a defect")
ok(mtab(function(x) { i <- which(x$fit$rate_id == "r1")[1]; x$fit$arm[i] <- "oracle"; x }), "MUTATION: an r1 fit in the oracle arm is a defect")
ok(mtab(function(x) { i <- which(x$forecast$rate_id == "r1" & x$forecast$method == "karst")[1]; x$forecast$arm[i] <- "default"; x }), "MUTATION: an r1 forecast filed default is a defect")
ok(mtab(function(x) { x$forecast$split[1] <- "sealed"; x }), "MUTATION: a row that is not development is a defect")
ok(mtab(function(x) { x$forecast$variant[1] <- "none"; x }), "MUTATION: a variant outside the TRJ names is a defect")
ok(mtab(function(x) { i <- which(x$forecast$fit_root == "TRJ")[1]; x$fit <- x$fit[x$fit$row_id != x$forecast$fit_ids[i], ]; x$fit$task <- seq_len(nrow(x$fit)); x }), "MUTATION: a forecast that names a TRJ fit missing from the fit table is a defect")
ok(mtab(function(x) { i <- which(x$forecast$fit_root == "E")[1]; x$forecast$fit_ids[i] <- sub("__default$", "__TRJ-C", x$forecast$fit_ids[i]); x }), "MUTATION: a package E reference that is not the default fit is a defect")
ok(mtab(function(x) { x$units$row_id[1] <- paste0("x", x$units$row_id[1]); x }), "MUTATION: a unit id that does not begin with its population id is a defect")
ok(mtab(function(x) { x$targets$written_by[1] <- "nothing"; x }), "MUTATION: a target record without its writing forecast row is a defect")
ok(is_defect(ktrj_task_tables(transform(ds0, split = ifelse(seq_len(nrow(ds0)) == 1L, "sealed", split)))), "MUTATION: a data-set row that is not development stops the table maker")
bad_counts <- function(f) !all(ktrj_check_counts(f(tt), nmain, nr1)$ok)
ok(bad_counts(function(x) { x$forecast <- x$forecast[-5, ]; x }) && bad_counts(function(x) { x$fit <- x$fit[x$fit$variant != "TRJ-C" | seq_len(nrow(x$fit)) != which(x$fit$variant == "TRJ-C")[1], ]; x }) &&
     bad_counts(function(x) { x$truth <- x$truth[-1, ]; x }) && bad_counts(function(x) { x$targets <- x$targets[-1, ]; x }) && bad_counts(function(x) { x$forecast$beta_forecast[which(x$forecast$method == "ref_true_landscape" & x$forecast$rate_id == "lit1")[1]] <- KR2$beta_default; x }),
   "MUTATION: a missing forecast row, fit row, truth task or target record, or a changed beta of a run, makes the counts differ from N 11.3")

# ---- 7. writers --------------------------------------------------------------------------------------------------------------------------
cat("== 7. writers and recomputation ==\n")
tf <- data.frame(a = c(1 / 3, NA, 1e-7), b = c("x\ty", NA, "z"), n = c(1L, 2L, NA), stringsAsFactors = FALSE)
ktrj_write_tsv(tf, file.path(tmp_out, "w", "t.tsv")); rd <- utils::read.delim(file.path(tmp_out, "w", "t.tsv"), stringsAsFactors = FALSE, na.strings = "NA")
ok(identical(rd$a[1], 0.333333333333) && is.na(rd$a[2]) && rd$b[1] == "x y" && is.na(rd$b[2]) && is.na(rd$n[3]), "numbers are written with 12 significant digits, NA as NA, no tab or newline inside a string")
ktrj_write_tsv(tf, file.path(tmp_out, "w", "t.tsv.gz"), gz = TRUE); ok(nrow(utils::read.delim(file.path(tmp_out, "w", "t.tsv.gz"))) == 3L, "a gz table is written")
ok(isTRUE(ktrj_check_mirror(list(a = data.frame(x = 1)))) && is_defect(ktrj_check_mirror(list(a = data.frame(population_id = "p")))) && is_defect(ktrj_check_mirror(list(a = data.frame(y = "idX")), ids = "idX")) &&
     is_defect(ktrj_check_mirror(list(a = data.frame(split = "development")))), "MUTATION: a mirrored table with a population id, a split column or a value that is an id is refused")
ok(ktrj_compare_tables(data.frame(v = c("1", "a")), data.frame(v = c("1.0000000001", "a")))$equal && !ktrj_compare_tables(data.frame(v = c("1", "a")), data.frame(v = c("1", "b")))$equal && !ktrj_compare_tables(data.frame(v = "1"), data.frame(v = "1.1"))$equal,
   "recomputation: numbers agree within 1e-9 * max(1, |value|); every label and count is identical")

# ---- 8. the maker script on synthetic tables ------------------------------------------------------------------------------------------------
cat("== 8. R/kn_trj_make_tasks.R on synthetic tables (a child Rscript; the guard order, the checks, the manifest) ==\n")
syn <- file.path(tmp_out, "syn"); dir.create(file.path(syn, "run2", "tables"), recursive = TRUE)
pops_syn <- unique(ds0[, c("population_id", "base_seed", "condition_id", "set", "rate_id", "generator", "split")]); pops_syn$beta <- KR2$beta_levels[pops_syn$rate_id]
pops_syn$task <- seq_len(nrow(pops_syn))
utils::write.table(pops_syn, file.path(syn, "populations.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
utils::write.table(ds0[, setdiff(names(ds0), "beta_own")], file.path(syn, "datasets.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
dsall <- ds0; wr <- function(x, nm) utils::write.table(x, file.path(syn, "run2", "tables", nm), sep = "\t", quote = FALSE, row.names = FALSE)
wr(kn_run2_table_fit_baseline(dsall), "tasks_run2_fit_baseline.tsv"); wr(kn_run2_table_forecast_baseline(dsall), "tasks_run2_forecast_baseline.tsv")
wr(kn_run2_table_truth(dsall[dsall$n_tp == 2L, ]), "tasks_run2_truth.tsv")
rs <- file.path(study, "R", "kn_trj_make_tasks.R")
run_maker <- function(extra) system2("Rscript", c(shQuote(rs), "--label", "syn1", "--out", shQuote(file.path(tmp_out, "syn_out")), "--datasets", shQuote(file.path(syn, "datasets.tsv")), "--populations", shQuote(file.path(syn, "populations.tsv")),
                                                 "--fit-baseline", shQuote(file.path(syn, "run2", "tables", "tasks_run2_fit_baseline.tsv")), "--forecast-baseline", shQuote(file.path(syn, "run2", "tables", "tasks_run2_forecast_baseline.tsv")),
                                                 "--e-truth", shQuote(file.path(syn, "run2", "tables", "tasks_run2_truth.tsv")), extra), stdout = TRUE, stderr = TRUE, env = c(paste0("KN_OUT=", tmp_out), paste0("KN_RUN2_OUT=", file.path(tmp_out, "run2"))))
dir.create(file.path(tmp_out, "run2"), showWarnings = FALSE)
res <- tryCatch(run_maker(character(0)), error = function(e) paste("ERROR", conditionMessage(e)), warning = function(w) paste("WARN", conditionMessage(w)))
st_ <- attr(res, "status"); odir <- file.path(tmp_out, "syn_out", "syn1", "tables")
ok(is.null(st_) && file.exists(file.path(odir, "tasks_trj_fit.tsv")) && file.exists(file.path(odir, "tasks_trj_manifest.tsv")), "the maker runs on synthetic tables and writes its tables and the manifest")
if (file.exists(file.path(odir, "tasks_trj_fit.tsv"))) {
  rf <- utils::read.delim(file.path(odir, "tasks_trj_fit.tsv"), stringsAsFactors = FALSE); rc_ <- utils::read.delim(file.path(odir, "tasks_trj_forecast.tsv"), stringsAsFactors = FALSE)
  mf <- utils::read.delim(file.path(odir, "tasks_trj_manifest.tsv"), stringsAsFactors = FALSE); ck <- readLines(file.path(odir, "tasks_trj_checks.txt"))
  ok(sum(rf$item == "main") == ex0$new_fits_total + ex0$refits_total && sum(rc_$item == "main") == ex0$forecast_total && identical(rf$row_id, tt$fit$row_id) && identical(rc_$row_id, tt$forecast$row_id), "the maker's tables equal the in-memory tables and the counts of N 11.3 for the synthetic design")
  ok(mf$path[mf$kind == "provisional"] == "yes" && mf$sha256[mf$kind == "note"] == KTRJ$note_sha256 && sum(mf$kind == "input") == 5L && sum(mf$kind == "output") == 8L && all(nchar(mf$sha256[mf$kind %in% c("input", "output")]) == 64L) && any(grepl("PROVISIONAL", ck)),
     "the manifest: the note's sha256, the code hash, provisional = yes without a presence table, five inputs and eight outputs with their sha256")
  ok(identical(mf$sha256[mf$kind == "output" & mf$path == "tasks_trj_fit.tsv"], digest::digest(file = file.path(odir, "tasks_trj_fit.tsv"), algo = "sha256")), "the manifest's sha256 of an output is the file's")
}
res2 <- suppressWarnings(run_maker(character(0))); ok(!is.null(attr(res2, "status")) && any(grepl("never overwritten", res2)), "a second run with the same label stops: an existing table is never overwritten")
pres <- data.frame(population_id = pops0$population_id, split = "development", eligible = pops0$population_id != first, stringsAsFactors = FALSE)
utils::write.table(pres, file.path(syn, "pres.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
res3 <- suppressWarnings(system2("Rscript", c(shQuote(rs), "--label", "syn2", "--out", shQuote(file.path(tmp_out, "syn_out")), "--datasets", shQuote(file.path(syn, "datasets.tsv")), "--populations", shQuote(file.path(syn, "populations.tsv")),
  "--fit-baseline", shQuote(file.path(syn, "run2", "tables", "tasks_run2_fit_baseline.tsv")), "--forecast-baseline", shQuote(file.path(syn, "run2", "tables", "tasks_run2_forecast_baseline.tsv")), "--e-truth", shQuote(file.path(syn, "run2", "tables", "tasks_run2_truth.tsv")),
  "--presence", shQuote(file.path(syn, "pres.tsv"))), stdout = TRUE, stderr = TRUE, env = c(paste0("KN_OUT=", tmp_out), paste0("KN_RUN2_OUT=", file.path(tmp_out, "run2")))))
mf3 <- utils::read.delim(file.path(tmp_out, "syn_out", "syn2", "tables", "tasks_trj_manifest.tsv"), stringsAsFactors = FALSE); rc3 <- utils::read.delim(file.path(tmp_out, "syn_out", "syn2", "tables", "tasks_trj_forecast.tsv"), stringsAsFactors = FALSE)
ok(is.null(attr(res3, "status")) && mf3$path[mf3$kind == "provisional"] == "no" && !(first %in% rc3$population_id[rc3$item == "repro"]), "with a presence table the tables are not provisional and the ineligible population is not in the item R sample")
# a package E table that lacks a reused fit stops the maker (S-T2)
fb <- kn_run2_table_fit_baseline(dsall); fb <- fb[-which(fb$dataset_id %in% pops0$ds_s4 & fb$method == "karst" & fb$arm == "default")[1L], ]
wr(fb, "tasks_run2_fit_baseline.tsv")
res4 <- suppressWarnings(run_maker(character(0)) ); res4 <- suppressWarnings(system2("Rscript", c(shQuote(rs), "--label", "syn3", "--out", shQuote(file.path(tmp_out, "syn_out")), "--datasets", shQuote(file.path(syn, "datasets.tsv")), "--populations", shQuote(file.path(syn, "populations.tsv")),
  "--fit-baseline", shQuote(file.path(syn, "run2", "tables", "tasks_run2_fit_baseline.tsv")), "--forecast-baseline", shQuote(file.path(syn, "run2", "tables", "tasks_run2_forecast_baseline.tsv")), "--e-truth", shQuote(file.path(syn, "run2", "tables", "tasks_run2_truth.tsv"))),
  stdout = TRUE, stderr = TRUE, env = c(paste0("KN_OUT=", tmp_out), paste0("KN_RUN2_OUT=", file.path(tmp_out, "run2")))))
ok(!is.null(attr(res4, "status")) && any(grepl("S-T2", res4)) && !file.exists(file.path(tmp_out, "syn_out", "syn3", "tables", "tasks_trj_fit.tsv")), "MUTATION: a reused fit row missing from package E's fit table stops the maker (S-T2) before it writes")

finish()
