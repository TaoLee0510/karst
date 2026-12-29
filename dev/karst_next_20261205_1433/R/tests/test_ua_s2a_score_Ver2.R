# test_ua_s2a_score_Ver2.R -- Ver2 of the fix round 2A.2F (the _Ver2 files, one code list, the G1 stop of the submission script). The tests of line UA, step 2A.2 part B: the task tables, the units, the words, the guardrails, the ladder, V2's counts, V3, the z sheet, the scorer's refusals and the
# submission scripts (design/D_UA_STAGE2A_r3.md 1.3, 1.4, 6, 7, 8, 9.1). A new file. Made-up data only; no real record is read. Hand values are worked out here, apart from the code under test.
# The part that runs the four R steps end to end is R/tests/test_ua_s2a_e2e_Ver2.R.
#
#   Rscript R/tests/test_ua_s2a_score_Ver2.R          R_LIBS: a karst library and an alfakR. One core.
#   KT_CODE  folder whose part B files are tested (default: the study; a mutation run points it at a changed copy)
# Exit 0 = every test passes.

this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
KT_STUDY <- normalizePath(file.path(dirname(this), "..", ".."))
KT_CODE <- Sys.getenv("KT_CODE", KT_STUDY)
suppressPackageStartupMessages(library(digest))
source(file.path(KT_STUDY, "R", "tests", "kn_ua_s2a_test_lib.R"))
Sys.setenv(KN_STUDY = KT_STUDY)
source(file.path(KT_STUDY, "R", "kn_guard.R"))
source(kt_code_path("R/kn_ua_s2a_b_lib_Ver2.R"))
kub_load(KT_STUDY)
for (f in c("R/kn_ua_s2a_units_Ver2.R", "R/kn_ua_s2a_tables_Ver2.R", "R/kn_ua_s2a_score_Ver2.R", "R/kn_ua_zsheet_Ver2.R")) sys.source(kt_code_path(f), globalenv())

SETS <- c("pilot_own_pool3", "pilot_cpl_old15", "pilot_bg-G", "pilot_bg-MG")
DAYS <- c(11, 26, 70)
# the split guard over made-up design tables: nothing this test writes or reads is a data set of the study
fsg <- kt_fake_study(character(0), fs = file.path(normalizePath(tempdir()), "kt_guard"))
kt_guard(fsg); kn_split_guard_start(tables_dir = file.path(fsg, "design", "tables"))
Sys.setenv(KN_STUDY = KT_STUDY)
irr <- function(i, a = 0.6180339887) (i * a) %% 1                          # irregular values in [0, 1)

# ---- the task tables ------------------------------------------------------------------------------------------------------------------------

kt_block("timing pick and copy number 0", {
  x <- data.frame(dataset_id = c(sprintf("ds_%02d", 1:9), sprintf("cp_%02d", 1:7)), ua_group = c(rep("pool3", 9), rep("stageC_old", 7)), stringsAsFactors = FALSE)
  pick <- kub_timing_pick(x, c(pool3 = 3L, stageC_old = 2L))
  sha <- function(s) { f <- tempfile(); cat(s, file = f); substr(system2("shasum", c("-a", "256", f), stdout = TRUE), 1L, 64L) }
  hand <- function(g, n) { ids <- x$dataset_id[x$ua_group == g]; h <- vapply(ids, function(i) sha(paste0("UA|timing40|", i)), ""); ids[order(h)][seq_len(n)] }
  kt_ok("timing: the first of each group by SHA-256 of UA|timing40|id", identical(pick$dataset_id, c(hand("pool3", 3L), hand("stageC_old", 2L))))
  kt_stops("timing: a group with fewer filled slots than the quota stops", kub_timing_pick(x, c(pool3 = 10L)), "holds 9 filled slots")
  kt_ok("timing: the quotas of the spec", identical(unname(KUB$timing_quota), c(14L, 20L, 3L, 3L)) && identical(names(KUB$timing_quota), c("pool3", "stageC_old", "bg-G", "bg-MG")) && sum(KUB$timing_quota) == 40L)
  keys <- c("2.2.2", "2.0.2", "10.2.2", "0.2.1", "3.2.0", "20.1.1", "1.00.1")
  kt_ok("copy number 0 is found in any place, and 10 and 20 are not 0", identical(kub_zero_copy(keys), c("2.0.2", "0.2.1", "3.2.0", "1.00.1")))
})

kt_block("plan of the runs", {
  p <- kub_plan()
  m <- p[p$batch == "main", ]; tm <- p[p$batch == "timing", ]
  want_main <- c(paste("K0", "det"), paste(c("K0m"), c("abm5", "det")), "F1a-g0 det", as.vector(t(outer(c("F1a-m", "F1b-g0", "F1b-m", "F1c-g0", "F1c-m"), c("abm5", "det"), paste))),
                 paste(c("N", "T", "N-g0", "N-gm"), "det"))
  kt_ok("plan: the new records of the main run", setequal(paste(m$arm, m$engine), want_main) && nrow(m) == length(want_main))
  kt_ok("plan: the timing batch has no F1c and adds 20 runs of K0 and K0m", !any(grepl("F1c", tm$arm)) && setequal(tm$arm[tm$engine == "abm20"], c("K0", "K0m")) &&
          setequal(paste(tm$arm, tm$engine), c(want_main[!grepl("F1c", want_main)], "K0 abm20", "K0m abm20")))
  mm <- kub_members("pilot_own_pool3", TRUE, FALSE)
  kt_ok("members: K0, N, T on the ABM are stored, N-g0 is stage 1's, F1a-g0 the gap experiment's (main sets)",
        identical(mm$source[mm$arm == "K0" & mm$engine == "abm5"], "stored") && identical(mm$source[mm$arm == "T" & mm$engine == "abm5"], "stored") &&
          identical(mm$source[mm$arm == "N-g0" & mm$engine == "abm5"], "s1") && identical(mm$source[mm$arm == "F1a-g0" & mm$engine == "abm5"], "gap") && !any(mm$engine == "abm20"))
  bg <- kub_members("pilot_bg-MG", FALSE, TRUE)
  kt_ok("members: no Kfill on a bg set, no T without a true-landscape run, 20 runs for a timing data set",
        !any(bg$arm == "F1a-g0" & bg$engine == "abm5") && !any(bg$arm == "T") && sum(bg$engine == "abm20") == 2L)
})

# ---- the units --------------------------------------------------------------------------------------------------------------------------------

kt_block("per-major error, majors, first five runs, maps", {
  truth <- c(`2.2.2` = 170, `3.2.2` = 55, `2.1.2` = 25, `4.2.2` = 10); cells <- 300
  q <- c(`2.2.2` = 0.51, `3.2.2` = 0.29, `9.9.9` = 0.2)
  hand <- (abs(0.51 - 170 / 300) + abs(0.29 - 55 / 300) + abs(0 - 25 / 300)) / 3
  kt_ok("per-major error: |share - truth/all cells|, a major off the map has share 0", kt_close(kub_major_error(c("2.2.2", "3.2.2", "2.1.2"), q, truth, cells), hand, 1e-12))
  kt_ok("per-major error: no major or no forecast gives no value", is.na(kub_major_error(character(0), q, truth, cells)) && is.na(kub_major_error("2.2.2", NULL, truth, cells)))
  b <- kt_bundle(); b$nodes$major <- b$nodes$k %in% c("2.2.2", "3.2.2", "2.1.2"); b$nodes$on_p0 <- b$nodes$cells_p0 > 0
  kt_ok("majors: those of the bundle with starting cells", identical(kub_majors(b), c("2.2.2", "2.1.2")))

  keys <- c("a", "b", "c")
  rep_of <- function(i) stats::setNames(lapply(1:3, function(d) { v <- c(a = irr(i * 7 + d), b = irr(i * 11 + d), c = irr(i * 13 + d)) + 0.05; v / sum(v) }), c("11", "26", "70"))
  r20 <- list(replicates = lapply(1:20, rep_of), q = NULL, status = NULL)
  five <- kub_first5(r20)
  hand <- Reduce(`+`, lapply(1:5, function(i) rep_of(i)[["26"]][keys])) / 5
  kt_ok("first five: five runs, q their mean", length(five$replicates) == 5L && identical(five$replicates, r20$replicates[1:5]) && kt_close(unname(five$q[["26"]][keys]), unname(hand), 1e-12))
  kt_stops("first five: another number of runs is refused", kub_first5(list(replicates = lapply(1:5, rep_of))), "does not hold 20 runs")
  m <- data.frame(k = c("a", "b"), mean = c(0.31, -0.2)); m2 <- m; m2$mean[2] <- -0.2 + 1e-8
  kt_ok("same map: equal values pass, a difference of 1e-8 or another order does not", kub_same_map(m, m) && !kub_same_map(m, m2) && !kub_same_map(m, m[2:1, ]))
})

kt_block("K_h per arm", {
  map <- data.frame(k = c("a", "b", "c", "d"), mean = c(0.72, -0.31, 0.44, 0.9), stringsAsFactors = FALSE)
  target <- list(ref_set = data.frame(karyotype = c("a", "b", "c", "d", "e"), fitness = c(0.6, 0.2, 0.5, 0.8, 0.3), stringsAsFactors = FALSE),
                 horizons = list(`11` = list(truth_on_U = c(a = 90, b = 40, c = 51, d = 12, e = 7), truth_cells = 205), `26` = list(truth_on_U = c(a = 11, c = 83, d = 140), truth_cells = 250)))
  scored <- c(`11` = TRUE, `26` = TRUE, `70` = FALSE)
  z <- kub_kh("F1b-m", map, rd = c("a", "b"), target, scored)
  kt_ok("K_h: F1 arms on all, common and added nodes, two versions, scored days only", setequal(z$nodes, c("all", "common", "added")) && setequal(z$version, c("map", "clamp")) && setequal(z$horizon, c(11, 26)) && nrow(z) == 12L)
  kt_ok("K_h: the common nodes are those of K0m's map", z$n_S[z$horizon == 11 & z$nodes == "common" & z$version == "map"] == 2 && z$n_S[z$horizon == 11 & z$nodes == "added" & z$version == "map"] == 2)
  f <- c(a = 0.6, b = 0.2, c = 0.5, d = 0.8, e = 0.3)
  th <- target$horizons[["11"]]
  a <- kus_kh_map(map, th$truth_on_U, th$truth_cells, f, 11); m0 <- map; m0$mean <- pmax(m0$mean, 0); c0 <- kus_kh_map(m0, th$truth_on_U, th$truth_cells, f, 11)
  kt_ok("K_h: version map takes the values, version clamp max(value, 0)", kt_close(z$Kh[z$horizon == 11 & z$nodes == "all" & z$version == "map"], a$Kh, 1e-12) &&
          kt_close(z$Kh[z$horizon == 11 & z$nodes == "all" & z$version == "clamp"], c0$Kh, 1e-12) && abs(a$Kh - c0$Kh) > 1e-6)
  k <- kub_kh("K0m", map, rd = c("a", "b"), target, scored)
  kt_ok("K_h: other arms on all nodes only", identical(unique(k$nodes), "all") && nrow(k) == 4L && is.null(kub_kh("K0m", NULL, "a", target, scored)))
})

# ---- made-up unit frames --------------------------------------------------------------------------------------------------------------------

# One row per data set, arm and day. n_base bases of two data sets; `ls(arm, base, ds, day)` gives the score.
mkW <- function(sets, arms, engine, n_base, ls, d_base = function(i) 0.4 + irr(i, 0.7548776662), pred0 = function(arm, i) 0.3 + irr(i + nchar(arm) * 17, 0.5698402909),
                w1 = function(arm, i) irr(i, 0.3819660113), major = function(arm, i) 0.1 + 0.2 * irr(i, 0.2360679775)) {
  out <- list(); i <- 0L
  for (s in sets) for (b in seq_len(n_base)) for (ds in 1:2) for (h in DAYS) {
    i <- i + 1L
    for (a in arms) out[[length(out) + 1L]] <- data.frame(dataset_id = sprintf("%s_b%d_%d", s, b, ds), set = s, timing = "no", base = sprintf("b%02d", b), design_id = "T2-i2-d1", condition_id = "c1",
        generator = "g", rate_id = "r1", horizon = h, arm = a, engine = engine, scored = TRUE, status = "ok", ls = ls(a, b, ds, h), d_base = d_base(i), pred0 = pred0(a, i), w1 = w1(a, i),
        per_major = major(a, i), start_share = 0.5 + 0.4 * irr(i), lost = if (engine == "det") 0.01 * irr(i) else NA_real_, fm_ok = TRUE, n_major = 3L, truth_valid = TRUE, valid = TRUE, stringsAsFactors = FALSE)
  }
  do.call(rbind, out)
}
# LS of the matched arms: B = K0 has a noisy level, T = K0 + gamma, N = K0 - 0.4; A = K0 + delta(base).
mk_cmp <- function(n_base, delta, gamma = 1.1, engine = "abm5", sets = "pilot_own_pool3", arm = "F1b-m") {
  base_ls <- function(b, ds, h) -5 + 2 * irr(b * 31 + ds * 5 + h)
  mkW(sets, c(arm, "K0", "N", "T"), engine, n_base, function(a, b, ds, h) {
    v <- base_ls(b, ds, h)
    if (a == "K0") v else if (a == "T") v + gamma + 0.05 * irr(b + ds + h) else if (a == "N") v - 0.4 else v + delta(b) + 0.01 * (irr(b * 3 + ds + h) - 0.5)
  })
}
word_of <- function(W, a = "F1b-m", b = "K0") kub_compare(W, "pilot_own_pool3", "abm5", a, b, 2000L)

kt_block("comparisons and words (spec 1.3, 1.4)", {
  delta <- function(b) c(0.21, 0.34, 0.27, 0.18, 0.41, 0.22, 0.3, 0.25)[b]
  W <- mk_cmp(8L, delta)
  r <- word_of(W)
  d <- W[W$arm == "F1b-m", ]$ls - W[W$arm == "K0", ]$ls; g <- W[W$arm == "T", ]$ls - W[W$arm == "K0", ]$ls
  hand_D <- median(tapply(d, W$base[W$arm == "K0"], mean)); hand_g <- median(tapply(g, W$base[W$arm == "K0"], mean))
  kt_ok("compare: D = median over bases of the mean A - B, gamma = that of T - B", kt_close(c(r$D, r$gamma), c(hand_D, hand_g), 1e-12) && r$n_base == 8L && r$n_units == 48L)
  bm <- tapply(d, W$base[W$arm == "K0"], mean)
  idx <- fm_boot_indices(names(bm), "UA|2A|pilot_own_pool3|abm5|F1b-m-K0", 2000L)$idx
  ci <- fm_interval(apply(matrix(as.numeric(bm)[idx], nrow = 2000L), 1L, median), 0.95)
  kt_ok("compare: 95% interval of resamples of whole bases with the key UA|2A|set|engine|A-B", kt_close(c(r$lo, r$hi), ci, 1e-12))
  # the keys actually used (two keys can give the same percentiles, so the call is recorded)
  keys_used <- function(expr) { seen <- character(0); real <- fm_boot_indices
    assign("fm_boot_indices", function(base_id, key, ...) { seen <<- c(seen, key); real(base_id, key, ...) }, globalenv()); on.exit(assign("fm_boot_indices", real, globalenv())); force(expr); unique(seen) }
  kt_ok("compare: the key of the resamples is UA|2A|set|engine|A-B", identical(keys_used(word_of(W)), "UA|2A|pilot_own_pool3|abm5|F1b-m-K0"))
  kt_ok("Fig. 2d: its key has |fig2d behind", "UA|2A|pilot_own_pool3|abm5|F1b-m-K0|fig2d" %in% keys_used(kub_fig2d(mk_cmp(12L, function(b) 0.2 + 0.1 * irr(b)), "pilot_own_pool3", "abm5", "F1b-m", "K0", 50L)))
  kt_ok("word better", r$word == "better")
  kt_ok("word worse", word_of(mk_cmp(8L, function(b) -delta(b)))$word == "worse")
  kt_ok("word no difference", word_of(mk_cmp(8L, function(b) c(0.011, -0.022, 0.013, -0.004, 0.019, -0.012, 0.007, 0.002)[b]))$word == "no difference")
  kt_ok("word ahead: an interval above 0 where T is not above B", word_of(mk_cmp(8L, delta, gamma = -0.6))$word == "ahead")
  kt_ok("word behind", word_of(mk_cmp(8L, function(b) -delta(b), gamma = -0.6))$word == "behind")
  kt_ok("word not decided", word_of(mk_cmp(8L, function(b) c(0.91, -0.84, 0.77, -0.69, 0.53, -0.95, 0.42, -0.37)[b]))$word == "not decided")
  kt_ok("no interval below 6 bases", is.na(word_of(mk_cmp(5L, delta))$lo) && is.na(word_of(mk_cmp(5L, delta))$hi) && is.finite(word_of(mk_cmp(6L, delta))$lo))
  kt_ok("word not read below 6 bases", word_of(mk_cmp(5L, delta))$word == "not read" && word_of(mk_cmp(6L, delta))$word == "better")
  flat <- function(b) 0.12 + 0.002 * irr(b)
  kt_ok("word: the margin is a tenth of gamma: the same difference is better with gamma 1.1 (margin 0.11) and no difference with gamma 2 (margin 0.2)",
        word_of(mk_cmp(8L, flat, gamma = 1.1))$word == "better" && word_of(mk_cmp(8L, flat, gamma = 2))$word == "no difference")
  x <- mk_cmp(8L, delta)
  x$ls[x$arm == "N" & x$dataset_id == "pilot_own_pool3_b1_1" & x$horizon == 11] <- NA
  x$valid[x$dataset_id == "pilot_own_pool3_b2_1" & x$horizon == 26] <- FALSE
  x$ls[x$arm == "T" & x$dataset_id == "pilot_own_pool3_b3_2"] <- NA
  x$ls[x$arm == "F1b-m" & x$dataset_id == "pilot_own_pool3_b4_1" & x$horizon == 70] <- NA
  u <- kub_common(x, "pilot_own_pool3", "abm5", kub_refs_of("F1b-m", "K0"))
  kt_ok("units: valid truth and a finite score of A, B, K0, N and T", word_of(x)$n_units == 48L - 1L - 1L - 3L - 1L && all(vapply(u, nrow, 0L) == 42L) && identical(u$N$uid, u$`F1b-m`$uid))
  y <- x; y$engine <- "det"
  kt_ok("units: the other engine is not mixed in", kub_compare(rbind(x, y), "pilot_own_pool3", "det", "F1b-m", "K0", 200L)$n_units == 42L)
})

kt_block("Fig. 2d, medians and per-major error", {
  # a day enters rho with 20 units or more (fm_rules): 12 bases of two data sets
  W <- mkW("pilot_own_pool3", c("F1b-m", "K0", "N", "T"), "abm5", 12L, function(a, b, ds, h) -4 + irr(b + ds + h + nchar(a)),
           pred0 = function(a, i) if (a == "F1b-m") 0.4 + irr(i, 0.7548776662) + 0.2 * irr(i, 0.1234567) else irr(i + nchar(a) * 29, 0.5698402909))
  f <- kub_fig2d(W, "pilot_own_pool3", "abm5", "F1b-m", "K0", 500L)$row
  one <- function(h) { a <- W[W$arm == "F1b-m" & W$horizon == h, ]; k <- W[W$arm == "K0" & W$horizon == h, ]; cor(a$d_base, a$pred0, method = "spearman") - cor(k$d_base, k$pred0, method = "spearman") }
  kt_ok("Fig. 2d: the mean over days of the difference of the two Spearman correlations", kt_close(f$estimate, mean(vapply(DAYS, one, 0)), 1e-12) && f$status == "ok" && f$ci_low < f$estimate && f$ci_high > f$estimate)
  kt_ok("Fig. 2d: fewer than 6 bases is not evaluable", kub_fig2d(W[W$base < "b06", ], "pilot_own_pool3", "abm5", "F1b-m", "K0", 100L)$row$status == "not evaluable")
  base <- c("x", "x", "y", "y", "y", "z", "z", "u", "v", "w", "w")
  val <- c(1, 2, 10, 11, 30, 4, NA, 7, 100, 3, 9)
  m <- kub_med(base, val, "k", 300L)
  kt_ok("median: of the mean of each base", kt_close(m$value, median(c(1.5, 17, 4, 7, 100, 6)), 1e-12) && m$n_base == 6L && m$n_units == 10L && is.finite(m$lo))
  kt_ok("median: no interval below 6 bases", is.na(kub_med(base[1:8], val[1:8], "k", 300L)$lo))
  P <- mkW("pilot_own_pool3", c("F1b-m", "K0", "N", "T"), "abm5", 7L, function(a, b, ds, h) -4 + irr(b + ds + h), major = function(a, i) if (a == "F1b-m") 0.2 * irr(i) else 0.3 * irr(i, 0.414213))
  P$per_major[P$dataset_id == "pilot_own_pool3_b1_1"] <- NA; P$n_major[P$dataset_id == "pilot_own_pool3_b1_1"] <- 0L
  p <- kub_major_pair(P, "pilot_own_pool3", "abm5", "F1b-m", "K0")
  hand <- function(a) { z <- P[P$arm == a & is.finite(P$per_major), ]; median(tapply(z$per_major, z$base, mean)) }
  kt_ok("per-major: medians over bases of both arms, and the data sets without majors", kt_close(c(p$a, p$b), c(hand("F1b-m"), hand("K0")), 1e-12) && p$n_no_major == 1L && p$n_base == 7L && p$n_units == 39L)
})

# ---- guardrails -------------------------------------------------------------------------------------------------------------------------------

# A frame of all four sets with arms A, K0, N, T whose guardrails all hold: A = K0 + 0.02, pred0 of A follows the truth as that of K0 does, N is unrelated, per-major of A = that of K0.
mk_guard <- function() {
  follow <- function(i) 0.4 + irr(i, 0.7548776662)
  mkW(SETS, c("F1b-m", "K0", "N", "T"), "abm5", 12L, function(a, b, ds, h) -4 + irr(b * 7 + ds * 3 + h) + switch(a, `F1b-m` = 0.02, K0 = 0, N = -0.4, T = 1),
      d_base = follow, pred0 = function(a, i) if (a == "N") irr(i, 0.3141592) else follow(i) + 0.05 * irr(i, 0.1415926), major = function(a, i) 0.1 + 0.2 * irr(i, 0.2360679))
}
kt_block("guardrails (spec 7)", {
  W <- mk_guard()
  g <- kub_guardrails(W, "F1b-m", "K0", 400L)
  state <- function(g, id, set) g$state[g$id == id & g$set == set]
  kt_ok("guardrails: F-b on the two bg sets, F-c (three) on the two main sets, F-d on all four", nrow(g) == 2L + 6L + 4L && all(g$set[g$id == "F-b log score"] %in% SETS[3:4]) && all(g$set[grepl("F-c", g$id)] %in% SETS[1:2]))
  kt_ok("guardrails: all hold on the made-up frame", all(g$state == "holds"))
  X <- W; X$ls[X$arm == "F1b-m" & X$set == "pilot_bg-G"] <- X$ls[X$arm == "F1b-m" & X$set == "pilot_bg-G"] - 0.035       # A - K0 = -0.015: above the bound
  kt_ok("F-b: a lower end above -0.02 holds", state(kub_guardrails(X, "F1b-m", "K0", 400L), "F-b log score", "pilot_bg-G") == "holds")
  X$ls[X$arm == "F1b-m" & X$set == "pilot_bg-G"] <- X$ls[X$arm == "F1b-m" & X$set == "pilot_bg-G"] - 0.01                # A - K0 = -0.025
  g2 <- kub_guardrails(X, "F1b-m", "K0", 400L)
  kt_ok("F-b: a lower end below -0.02 is broken, on its set only", state(g2, "F-b log score", "pilot_bg-G") == "broken" && state(g2, "F-b log score", "pilot_bg-MG") == "holds")
  X <- W; X$pred0[X$arm == "F1b-m" & X$set == "pilot_cpl_old15"] <- irr(seq_len(sum(X$arm == "F1b-m" & X$set == "pilot_cpl_old15")), 0.9069)
  g3 <- kub_guardrails(X, "F1b-m", "K0", 400L)
  kt_ok("F-c: Fig. 2d far below K0 is broken", state(g3, "F-c Fig. 2d against the reference", "pilot_cpl_old15") == "broken" && state(g3, "F-c Fig. 2d against the reference", "pilot_own_pool3") == "holds")
  X <- W; i <- which(X$arm == "F1b-m" & X$set == "pilot_cpl_old15"); X$pred0[i] <- X$pred0[i] + 0.5 * (irr(seq_along(i), 0.9069) - 0.5)
  g5 <- kub_guardrails(X, "F1b-m", "K0", 400L); v <- g5$value[g5$id == "F-c Fig. 2d against the reference" & g5$set == "pilot_cpl_old15"]
  kt_ok("F-c: Fig. 2d a little more than 0.03 below K0 is broken", v < -0.03 && v > -0.4 && state(g5, "F-c Fig. 2d against the reference", "pilot_cpl_old15") == "broken")
  X <- W; X$pred0[X$arm == "N"] <- X$pred0[X$arm == "F1b-m"]
  kt_ok("F-c: Fig. 2d not above N is broken", state(kub_guardrails(X, "F1b-m", "K0", 400L), "F-c Fig. 2d above N", "pilot_own_pool3") == "broken")
  X <- W; X$per_major[X$arm == "F1b-m"] <- X$per_major[X$arm == "F1b-m"] * 1.04
  kt_ok("F-c: per-major error 4% above K0 holds", state(kub_guardrails(X, "F1b-m", "K0", 400L), "F-c per-major error", "pilot_own_pool3") == "holds")
  X$per_major[X$arm == "F1b-m"] <- X$per_major[X$arm == "F1b-m"] / 1.04 * 1.06
  kt_ok("F-c: per-major error 6% above K0 is broken", state(kub_guardrails(X, "F1b-m", "K0", 400L), "F-c per-major error", "pilot_own_pool3") == "broken")
  X <- W[!(W$set == "pilot_bg-MG" & W$base > "b05"), ]
  g4 <- kub_guardrails(X, "F1b-m", "K0", 400L)
  kt_ok("guardrail on fewer than 6 bases cannot be read", state(g4, "F-b log score", "pilot_bg-MG") == "unreadable")
  X <- W; X$pred0[X$set == "pilot_own_pool3" & X$base > "b05"] <- NA
  kt_ok("Fig. 2d not evaluable cannot be read", state(kub_guardrails(X, "F1b-m", "K0", 400L), "F-c Fig. 2d above N", "pilot_own_pool3") == "unreadable")
  miss <- function(n) { X <- W; i <- which(X$arm == "F1b-m" & X$set == "pilot_bg-G"); X$ls[i[seq_len(n)]] <- NA; kub_guardrails(X, "F1b-m", "K0", 400L) }
  # 72 valid units per set: 5% = 3.6
  kt_ok("F-d: 3 of 72 valid units missing holds, 4 are broken", state(miss(3L), "F-d missing units and fm_check_run", "pilot_bg-G") == "holds" && state(miss(4L), "F-d missing units and fm_check_run", "pilot_bg-G") == "broken")
  X <- W; X$fm_ok[which(X$arm == "F1b-m" & X$set == "pilot_cpl_old15")[1L]] <- FALSE
  kt_ok("F-d: a record that fails fm_check_run() breaks it", state(kub_guardrails(X, "F1b-m", "K0", 400L), "F-d missing units and fm_check_run", "pilot_cpl_old15") == "broken")
  mk <- function(s) data.frame(id = c("p", "q", "r"), set = c("a", "b", "c"), state = s, stringsAsFactors = FALSE)
  kt_ok("guard state: broken before unreadable before holds", kub_guard_state(mk(c("holds", "unreadable", "broken")))$state == "broken" && kub_guard_state(mk(c("holds", "unreadable", "holds")))$state == "unreadable" &&
          kub_guard_state(mk(c("holds", "holds", "holds")))$state == "holds")
})

# ---- the ladder -------------------------------------------------------------------------------------------------------------------------------

# words: named list "arm|against" -> the two words; a missing entry is not decided. guards: "arm|against" -> "holds", "broken" or "unreadable" (holds by default).
lad <- function(words = list(), guards = list(), setting = "next", options = c("F1a-m", "F1b-m", "F1c-m")) {
  wf <- function(a, b) { w <- words[[paste0(a, "|", b)]]; if (is.null(w)) c("not decided", "not decided") else w }
  gf <- function(a, b) { s <- guards[[paste0(a, "|", b)]]; data.frame(id = "F-x", set = "s1", state = if (is.null(s)) "holds" else s, stringsAsFactors = FALSE) }
  kub_ladder(wf, gf, setting, options)
}
dec <- function(l, o, rung = "S") l$table$decision[l$table$option == o & l$table$rung == rung]
up <- c("better", "ahead")

kt_block("ladder (spec 7)", {
  l <- lad(list(`K0m|K0` = c("better", "better"), `F1a-m|K0m` = up, `F1b-m|F1a-m` = c("better", "better"), `F1c-m|F1b-m` = c("ahead", "better")))
  kt_ok("rung L takes K0m; each option is tested against the current configuration; all move up", l$current == "F1c-m" && identical(l$table$against, c("K0", "K0m", "F1a-m", "F1b-m")) && all(l$table$decision[2:4] == "moves up"))
  kt_ok("rung L takes K0m also when it is not better", lad(list(`K0m|K0` = c("behind", "not decided")))$table$decision[1] == "K0m taken")
  r <- lad(list(`K0m|K0` = c("worse", "worse"), `F1a-m|K0m` = up))
  kt_ok("reversal: K0m worse on both main sets stops; nothing is decided", r$reversal && is.na(r$current) && grepl("reversal", r$table$decision[1]) && all(grepl("not decided \\(reversal\\)", r$table$decision[2:4])) && any(grepl("reversal", r$told)))
  kt_ok("no reversal when worse on one set only", !lad(list(`K0m|K0` = c("worse", "behind")))$reversal && !lad(list(`K0m|K0` = c("not decided", "worse")))$reversal)
  step <- function(w) dec(lad(list(`F1a-m|K0m` = w)), "F1a-m")
  kt_ok("step up: better on one and ahead or better on the other, in either order", step(c("better", "ahead")) == "moves up" && step(c("ahead", "better")) == "moves up" && step(c("better", "better")) == "moves up")
  kt_ok("no step up: ahead on both", grepl("words do not hold", step(c("ahead", "ahead"))))
  kt_ok("no step up: better with not decided, behind, no difference or worse", all(vapply(c("not decided", "behind", "no difference", "worse"), function(w) grepl("words do not hold", step(c("better", w))), NA)))
  words <- list(`F1a-m|K0m` = c("not decided", "behind"), `F1b-m|K0m` = up)
  n <- lad(words, setting = "next"); e <- lad(words, setting = "end")
  kt_ok("reading next: a failed option is skipped and the next is tested against the current one", n$current == "F1b-m" && dec(n, "F1b-m") == "moves up")
  kt_ok("reading end: rung S ends at the first failure; the others stand beside", e$current == "K0m" && all(grepl("rung S has ended", c(dec(e, "F1b-m"), dec(e, "F1c-m")))) && e$table$word_pool3[e$table$option == "F1b-m"] == "better")
  b <- lad(list(`F1a-m|K0m` = up, `F1b-m|K0m` = up), guards = list(`F1a-m|K0` = "broken"))
  kt_ok("a broken guardrail keeps the current configuration", grepl("guardrail is broken", dec(b, "F1a-m")) && b$current == "F1b-m" && !any(b$table$rung == "S also"))
  u <- lad(list(`F1a-m|K0m` = up, `F1b-m|K0m` = c("not decided", "ahead"), `F1b-m|F1a-m` = c("behind", "ahead")), guards = list(`F1a-m|K0` = "unreadable"))
  also <- u$table[u$table$rung == "S also", ]
  kt_ok("an unread guardrail does not hold; the next option is tested against the current one", grepl("cannot be read", dec(u, "F1a-m")) && u$current == "K0m")
  kt_ok("stopped only by an unread guardrail: the remaining options are also shown against it, without a decision",
        identical(also$option, c("F1b-m", "F1c-m")) && all(also$against == "F1a-m") && also$word_pool3[1] == "behind" && all(grepl("no decision", also$decision)) && any(grepl("unread guardrail", u$told)))
  u2 <- lad(list(`F1a-m|K0m` = c("behind", "behind")), guards = list(`F1a-m|K0` = "unreadable"))
  kt_ok("an unread guardrail with failing words gives no extra rows", !any(u2$table$rung == "S also"))
  nr <- lad(list(`F1a-m|K0m` = c("not read", "better"), `F1b-m|K0m` = up, `F1c-m|K0m` = up))
  kt_ok("a set not read: nothing moves up, at this step or later, and Tao is told", nr$current == "K0m" && grepl("not read", dec(nr, "F1a-m")) && grepl("not read at an earlier step", dec(nr, "F1b-m")) && any(grepl("not read", nr$told)))
  k <- lad(list(`F1a-m|K0m` = up), guards = list(`K0m|K0` = "broken", `F1a-m|K0m` = "unreadable"))
  kt_ok("K0m breaks a guardrail: no option moves up, each shown against K0 and against K0m", k$k0m_broken && k$current == "K0m" && all(grepl("Tao decides", k$table$decision[2:4])) && grepl("^unreadable", k$table$guard_K0m[2]) && grepl("^holds", k$table$guard_K0[2]) && any(grepl("K0m breaks", k$told)))
  k2 <- lad(list(`F1a-m|K0m` = up), guards = list(`K0m|K0` = "unreadable"))
  kt_ok("a guardrail that cannot be read for K0m does not count as broken", !k2$k0m_broken && dec(k2, "F1a-m") == "moves up" && k2$table$guard_K0m[2] == "-")
  o <- lad(list(`F1b-m|K0m` = up), options = c("F1a-m", "F1b-m"))
  kt_ok("F1c is tested only when it is entered", identical(o$table$option, c("K0m", "F1a-m", "F1b-m")) && o$current == "F1b-m")
  kt_stops("no reading of rung S after a failure: refused", lad(setting = NULL), "end or next")
  kt_stops("another word for the reading: refused", lad(setting = "both"), "end or next")
})

# ---- V2 (log score and W1) and V3 ------------------------------------------------------------------------------------------------------------

kt_block("V2 counts of the log score and W1", {
  row <- function(ds, map, e, h, ls, w1) data.frame(dataset_id = ds, timing = "yes", arm = map, engine = e, horizon = h, ls = ls, w1 = w1, valid = TRUE, stringsAsFactors = FALSE)
  # per data set and day: DET, q5, q20
  d5 <- list(p = c(0.3, -0.3, 0.02), q = c(0.05, 0.04, 0.06), r = c(0.2, 0.2, 0.2))
  d20 <- list(p = c(0.1, 0.1, 0.1), q = c(0.09, 0.09, 0.09), r = c(0.01, -0.02, 0.03))
  W <- do.call(rbind, lapply(names(d5), function(ds) do.call(rbind, lapply(1:3, function(i) { h <- DAYS[i]; det <- -3 - irr(i + nchar(ds))
    rbind(row(ds, "K0", "det", h, det, 1), row(ds, "K0", "abm20first5", h, det + d5[[ds]][i], 1 + d5[[ds]][i]), row(ds, "K0", "abm20", h, det + d20[[ds]][i], 1 + d20[[ds]][i] / 2),
          row(ds, "K0m", "det", h, det, 1), row(ds, "K0m", "abm20first5", h, det + 0.5, 1.5), row(ds, "K0m", "abm20", h, det + 0.4, 1.4)) }))))
  v <- kub_v2_ls_w1(W)
  get <- function(map, q, def) v$n_closer[v$map == map & v$quantity == q & v$distance == def]
  # days: mean|x20 - DET| < mean|x5 - DET|: p 0.1 < 0.207 yes, q 0.09 < 0.05 no, r 0.02 < 0.2 yes. mean: |mean|: p 0.1 < 0.0067 no, q no, r yes
  kt_ok("V2: closer by the mean of the absolute distances over days", get("K0", "log score", "days") == 2L)
  kt_ok("V2: closer by the absolute mean distance", get("K0", "log score", "mean") == 1L)
  kt_ok("V2: W1 counted on its own values", get("K0", "W1", "days") == 3L)
  kt_ok("V2: both maps, all complete", get("K0m", "log score", "days") == 3L && all(v$n_data_sets == 3L) && all(v$n_complete == 3L) && nrow(v) == 8L)
  W$ls[W$dataset_id == "r" & W$engine == "det" & W$arm == "K0"] <- NA
  kt_ok("V2: a data set without a matched day is not complete", kub_v2_ls_w1(W)$n_complete[1] == 2L)
})

kt_block("V2 levels and V3 (spec 5.4)", {
  v2 <- function(a, b) data.frame(map = c("K0", "K0m"), outcome = c(a, b), stringsAsFactors = FALSE)
  expl <- "passed once the cause is explained in writing"
  kt_ok("V2 levels: passed per map; explained only with the writing", identical(kub_v2_levels(v2("passed", expl)), c(mean_g0 = TRUE, mean_model = FALSE)) && identical(kub_v2_levels(v2("passed", expl), c("K0", "K0m")), c(mean_g0 = TRUE, mean_model = TRUE)) &&
          identical(kub_v2_levels(v2("not passed: no evidence of an error in the code", "not determined: a data set lacks a value"), c("K0", "K0m")), c(mean_g0 = FALSE, mean_model = FALSE)))
  kt_ok("levels of the arms: K0 and -g0 at mean_g0, K0m, -m, N and T at mean_model", identical(unname(vapply(c("K0", "F1b-g0", "K0m", "F1a-m", "N", "T"), kub_level_of, "")), c("mean_g0", "mean_g0", rep("mean_model", 4))))
  steps <- data.frame(arm = c("K0m", "F1a-m"), ref = c("K0", "K0m"), stringsAsFactors = FALSE)
  run <- function(abm_lo, abm_hi, det_D, levels = c(mean_g0 = TRUE, mean_model = TRUE)) {
    i <- function(s, a) (a == "F1a-m") * 2 + (s == "pilot_cpl_old15") + 1
    kub_v3(steps, function(s, a, b) data.frame(D = (abm_lo[i(s, a)] + abm_hi[i(s, a)]) / 2, lo = abm_lo[i(s, a)], hi = abm_hi[i(s, a)]), function(s, a, b) data.frame(D = det_D[i(s, a)]), levels)
  }
  kt_ok("V3 passed: DET has the sign of every interval that leaves out 0", run(c(0.1, -0.3, -0.1, -0.2), c(0.3, -0.1, 0.2, 0.1), c(0.05, -0.01, -9, 9))$verdict == "passed")
  f <- run(c(0.1, -0.3, -0.1, -0.2), c(0.3, -0.1, 0.2, 0.1), c(0.05, 0.02, 1, 1))
  kt_ok("V3 failed on another sign", f$verdict == "failed" && f$table$result[2] == "other sign")
  kt_ok("V3 not tested where no interval leaves out 0", run(rep(-0.1, 4), rep(0.2, 4), rep(1, 4))$verdict == "not tested")
  g <- run(rep(0.1, 4), rep(0.2, 4), c(-1, -1, 1, 1), c(mean_g0 = FALSE, mean_model = TRUE))
  kt_ok("V3: V2 passed for K0m only: the level comparison is not used, rung S is read", g$verdict == "passed" && all(g$table$result[1:2] == "not used (V2 at a level of the comparison)"))
  kt_ok("V3: not read when V2 did not pass for K0m", grepl("DET stands beside", run(rep(0.1, 4), rep(0.2, 4), rep(1, 4), c(mean_g0 = TRUE, mean_model = FALSE))$verdict))
})

# ---- the z sheet (spec 9.1) --------------------------------------------------------------------------------------------------------------------

kt_block("z weight and strata", {
  kt_ok("weight: max(0, 1 - 2/z^2); 0 at delta 0, 1 at s = 0", kt_close(kub_z_weight(c(0, 1, 2, -3, 0, 0.5, sqrt(2)), c(1, 1, 1, 1, 0, 0, 1)), c(0, 0, 0.5, 1 - 2 / 9, 0, 1, 0), 1e-12))
  n <- data.frame(major = c(TRUE, FALSE, FALSE, FALSE, FALSE, TRUE), in_domain = c(TRUE, TRUE, TRUE, FALSE, FALSE, FALSE), cells_t1 = c(5, 3, 0, 2, 0, 1), cells_t2 = c(1, 0, 0, 0, 0, 0),
                  cells_p0 = c(5, 3, 0, 2, 0, 1))
  kt_ok("strata: majors first, then domain and cells", identical(kub_z_strata(n), c("majors", "domain_with_cells", "domain_without_cells", "dropped", "outside_without_cells", "majors")))
  n$cells_t1[3] <- 0; n$cells_t2[3] <- 4
  kt_ok("strata: training cells of any time point count", kub_z_strata(n)[3] == "domain_with_cells")
})

kt_block("z values of one bundle", {
  k <- c("a", "b", "c", "d")
  nodes <- data.frame(k = k, mean_model = c(1.3, 0.9, 0.4, 1.7), v = c(0.98, 0.95, 0.9, 0.5), shell = c(0, 0, 1, 2), sd_model = c(0.02, 0.07, 0.2, 0.3), sd_cal = c(0.05, 0.1, 0.4, 0.5),
                      major = c(TRUE, TRUE, FALSE, FALSE), in_domain = c(TRUE, TRUE, TRUE, FALSE), cells_p0 = c(70, 20, 10, 0), cells_t1 = c(70, 20, 10, 0), stringsAsFactors = FALSE)
  draws <- list(model = matrix(c(1.2, 0.8, 0.5, 1.4, 1.35, 0.95, 0.2, 2.1, 1.1, 1.0, 0.6, 1.0), 4L, dimnames = list(k, NULL)))
  b <- list(nodes = nodes, F = 0.21, birth_rate = 0.63)
  x <- kub_z_nodes(b, draws)
  m <- (70 * 1.3 + 20 * 0.9 + 10 * 0.4) / 100
  kt_ok("z: delta = value - start-weighted mean", kt_close(x$delta, c(1.3, 0.9, 0.4, 1.7) - m, 1e-12) && kt_close(attr(x, "m"), m, 1e-12))
  kt_ok("z: s_floor = sqrt(s_model^2 + (0.009 birth_rate (1 + shell) / v)^2)", kt_close(x$s_floor, sqrt(nodes$sd_model^2 + (0.009 * 0.63 * (1 + nodes$shell) / nodes$v)^2), 1e-12) && identical(x$s_model, nodes$sd_model) && identical(x$s_cal, nodes$sd_cal))
  Dm <- sapply(1:3, function(j) { v <- draws$model[, j] + 0.21 / nodes$v; v - sum(v * nodes$cells_p0) / 100 })
  kt_ok("z: sd of delta over the draws at draws_model + F/v, each draw with its own mean", kt_close(x$sd_delta, unname(apply(Dm, 1L, sd)), 1e-12))
  kt_stops("z: draws of other nodes are refused", kub_z_nodes(b, list(model = draws$model[4:1, ])), "not of the nodes")
  x$stratum <- c("majors", "majors", "domain_with_cells", "outside_without_cells")
  x$delta <- c(0.5, 0.01, 0.3, 0.05); x$s_floor <- c(0.1, 0.1, 0.19, 0.04)       # z = 5, 0.1, 1.58, 1.25 -> w = 0.92, 0, 0.2, 0
  s <- kub_z_shares(x)
  g <- function(st, col) s[[col]][s$denominator == "s_floor" & s$stratum == st]
  kt_ok("z shares: by starting cells and by node, in three classes", kt_close(c(g("majors", "cells_w0"), g("majors", "cells_mid"), g("majors", "cells_hi")), c(20 / 90, 0, 70 / 90), 1e-12) &&
          kt_close(c(g("majors", "node_w0"), g("majors", "node_hi")), c(0.5, 0.5), 1e-12) && kt_close(c(g("all", "cells_w0"), g("all", "cells_mid"), g("all", "cells_hi")), c(0.2, 0.1, 0.7), 1e-12))
  kt_ok("z shares: a stratum without starting cells has node shares only, an absent one none", is.na(g("outside_without_cells", "cells_w0")) && g("outside_without_cells", "node_w0") == 1 && is.na(g("dropped", "node_w0")) && g("dropped", "n_node") == 0)
})

kt_block("z summary and rules", {
  per <- function(set, den, st, base, w0, hi, cells_hi = hi) data.frame(set = set, base = base, denominator = den, stratum = st, n_node = 3, n_cells = 5, cells_w0 = w0, cells_mid = 1 - w0 - cells_hi, cells_hi = cells_hi,
                                                                     node_w0 = w0, node_mid = 1 - w0 - hi, node_hi = hi, stringsAsFactors = FALSE)
  s <- kub_z_summary(per("s", "s_floor", "majors", c("a", "a", "b", "c", "d", "e", "f", "f"), c(0.1, 0.3, 0.9, 0.5, 0.6, 0.0, 0.2, 1), rep(0, 8)))
  kt_ok("z summary: median over bases of the mean over data sets", kt_close(s$node_w0, median(c(0.2, 0.9, 0.5, 0.6, 0.0, 0.6)), 1e-12) && s$n_base_node == 6L && s$n_data_sets_node == 8L && s$read_nodes == "yes")
  kt_ok("z summary: below 6 bases not read", kub_z_summary(per("s", "s_floor", "majors", c("a", "b", "c", "d", "e"), rep(0.1, 5), rep(0, 5)))$read_nodes == "not read")
  # a frame of the two main sets; `v(set, stratum)` gives c(node_w0, node_hi), `cells` the share of all starting cells with w >= 0.9
  frame <- function(v, cells = c(0.5, 0.5), bases = c(majors = 7, domain_with_cells = 7, domain_without_cells = 7, dropped = 7, outside_without_cells = 7)) {
    do.call(rbind, lapply(1:2, function(i) { set <- KUB$main_sets[i]
      do.call(rbind, lapply(KUB_Z$rule_denominators, function(den) do.call(rbind, lapply(c(KUB_Z$strata, "all"), function(st) {
        x <- if (st == "all") c(0, 0) else v(set, st)
        data.frame(set = set, denominator = den, stratum = st, node_w0 = x[1], node_hi = x[2], cells_hi = if (st == "all") cells[i] else x[2], read_nodes = if (st == "all" || bases[[st]] >= 6) "yes" else "not read", stringsAsFactors = FALSE)
      })))) }))
  }
  r <- kub_z_rules(frame(function(set, st) if (st == "dropped") c(0.95, 0) else c(0.9, 0)))
  kt_ok("z rules: a stratum at neutral in both main sets is set to m, at 95%", identical(r$verdict$s_floor$neutral, "dropped") && r$verdict$s_floor$weight_of_others == "w" && r$verdict$s_floor$rung_Z == "run" && !length(r$verdict$s_floor$differ))
  r <- kub_z_rules(frame(function(set, st) if (st == "dropped" && set == KUB$main_sets[1]) c(0.97, 0) else c(0.9, 0)))
  kt_ok("z rules: in one set only it is not set to m, and the sets are said to differ", !length(r$verdict$s_floor$neutral) && any(grepl("dropped", r$verdict$s_floor$differ)))
  hi <- function(set, st) c(0, 0.96)
  r <- kub_z_rules(frame(hi, c(0.96, 0.951)))
  kt_ok("z rules: no effect: 95% of the starting cells and of the nodes of the strata without cells", isTRUE(r$verdict$s_floor$no_effect) && r$verdict$s_floor$weight_of_others == "1 (no z)" && r$verdict$s_floor$rung_Z == "skipped")
  kt_ok("z rules: no effect fails below 95% of cells in one set", !isTRUE(kub_z_rules(frame(hi, c(0.96, 0.94)))$verdict$s_floor$no_effect))
  r <- kub_z_rules(frame(function(set, st) if (st == "domain_without_cells") c(0, 0.9) else c(0, 0.96), c(0.96, 0.96)))
  kt_ok("z rules: no effect fails on a stratum without cells", !isTRUE(r$verdict$s_floor$no_effect))
  b <- c(majors = 7, domain_with_cells = 7, domain_without_cells = 5, dropped = 7, outside_without_cells = 7)
  r <- kub_z_rules(frame(function(set, st) if (st == "domain_without_cells") c(0, 0.2) else c(0, 0.96), c(0.96, 0.96), b))
  kt_ok("z rules: an unread stratum without cells is left out and named", isTRUE(r$verdict$s_floor$no_effect) && any(grepl("unread: pilot_own_pool3 domain_without_cells, pilot_cpl_old15 domain_without_cells", r$table$stratum)))
  b[["outside_without_cells"]] <- 4
  r <- kub_z_rules(frame(hi, c(0.96, 0.96), b))
  kt_ok("z rules: both strata without cells unread: no effect is not given", is.na(r$verdict$s_floor$no_effect) && r$verdict$s_floor$rung_Z == "run")
  r <- kub_z_rules(frame(function(set, st) if (st == "dropped") c(0.96, 0.96) else c(0, 0.96), c(0.96, 0.96)))
  kt_ok("z rules: rung Z is not skipped when a stratum is at neutral", r$verdict$s_floor$rung_Z == "run")
  kt_ok("z rules: the sheet is by construction without truth", identical(KUB_Z$needs_truth, FALSE) && !any(grepl("kus_read_target|ke4_target_file|population|ref_set", deparse(body(kub_zsheet)))))
})

# ---- refusals of the scorer and of the submission script ---------------------------------------------------------------------------------------

kt_block("scorer refusals before anything is read", {
  root <- file.path(KT_STUDY, "results_hpc", "ua", "ua_s2a_19990101")
  kt_stops("no reading of rung S: refused", kub_score(KT_STUDY, root, "u1", NULL, "yes"), "rung-s-after-failure next is required")
  kt_stops("another reading of rung S: refused", kub_score(KT_STUDY, root, "u1", "first", "yes"), "is required")
  kt_stops("no word on F1c: refused", kub_score(KT_STUDY, root, "u1", "next", NULL), "--f1c yes\\|no is required")
  kt_stops("a root outside results_hpc/ua/ua_s2a_<date>: refused", kub_score(KT_STUDY, file.path(KT_STUDY, "results_hpc", "ua", "ua_s1_19990101"), "u1", "next", "yes"), "refused: the output root")
  kt_stops("a tag that is not uN: refused", kub_score(KT_STUDY, root, "x1", "next", "yes"), "u followed by digits")
})

kt_block("submission script", {
  fs <- file.path(normalizePath(tempdir()), "kt_submit")
  unlink(fs, recursive = TRUE)
  for (f in c("hpc/env.sh", "hpc/study_path.sh", "hpc/ua_s2a_settings_Ver2.sh", "hpc/ua_s2a_submit_Ver2.sh", "hpc/ua_s2a_array_task_Ver2.sh", "hpc/ua_s2a_job_Ver2.sh")) { dir.create(dirname(file.path(fs, f)), recursive = TRUE, showWarnings = FALSE); file.copy(kt_code_path(f), file.path(fs, f)) }
  for (f in c("hpc/ua_s2a_settings_Ver2.sh", "hpc/ua_s2a_submit_Ver2.sh", "hpc/ua_s2a_array_task_Ver2.sh", "hpc/ua_s2a_job_Ver2.sh", "hpc/ua_s2a_test_job_Ver2.sh"))
    kt_ok(paste(f, "parses"), system2("bash", c("-n", kt_code_path(f))) == 0L)
  w <- function(x, f) { dir.create(dirname(file.path(fs, f)), recursive = TRUE, showWarnings = FALSE); writeLines(x, file.path(fs, f)) }
  sha <- function(f) digest::digest(file = file.path(fs, f), algo = "sha256")
  al <- KUB$list; sl <- sub("\\.txt$", ".sha256", al)
  w(paste0(sha("hpc/ua_s2a_submit_Ver2.sh"), "  hpc/ua_s2a_submit_Ver2.sh"), al)
  w(paste0(sha(al), "  ", al), sl)
  dir.create(file.path(fs, "lib_alfak_dev_f93b2d2", "alfakR"), recursive = TRUE); w("Package: karst", "lib_k/karst/DESCRIPTION"); w("x", "log/UA_hpc_estimates.md")
  tabs <- "results_hpc/ua/ua_s2a_20261225/tables"
  w(c("task\trow_id", "1\ta", "2\tb", "3\tc"), file.path(tabs, "tasks_ua_s2a_bundle_timing_lib1.tsv"))
  w(c("task\trow_id", "1\ta"), file.path(tabs, "tasks_ua_s2a_fc_F1a-m_det.tsv"))
  man <- function(lib = file.path(fs, "lib_k"), tsha = sha(file.path(tabs, "tasks_ua_s2a_bundle_timing_lib1.tsv")))
    w(c("role\tfile\tsha256", paste0("output\ttasks_ua_s2a_bundle_timing_lib1.tsv\t", tsha), paste0("output\ttasks_ua_s2a_fc_F1a-m_det.tsv\t", sha(file.path(tabs, "tasks_ua_s2a_fc_F1a-m_det.tsv"))),
        "rows\ttasks_ua_s2a_bundle_timing_lib1.tsv\t3", "rows\ttasks_ua_s2a_fc_F1a-m_det.tsv\t1", paste0("lib\ttasks_ua_s2a_bundle_timing_lib1.tsv\t", lib), paste0("det_lib\t", lib, "\tNA")), file.path(tabs, "ua_s2a_manifest.tsv"))
  man()
  bin <- file.path(fs, "bin"); dir.create(bin)
  w(c("#!/bin/sh", "cat \"$(dirname \"$0\")/queue\" 2>/dev/null; exit 0"), "bin/squeue"); w(c("#!/bin/sh", "echo MaxArraySize = 1001"), "bin/scontrol"); Sys.chmod(file.path(bin, c("squeue", "scontrol")), "755")
  run <- function(args) {
    out <- suppressWarnings(system2("env", c(paste0("PATH=", bin, ":", Sys.getenv("PATH")), paste0("KN_DIR=", fs), "bash", file.path(fs, "hpc/ua_s2a_submit_Ver2.sh"), args), stdout = TRUE, stderr = TRUE))
    list(status = attr(out, "status") %||% 0L, out = paste(out, collapse = "\n"))
  }
  ok_args <- c("bundle", "tasks_ua_s2a_bundle_timing_lib1.tsv", "--label", "ua_s2a_20261225", "--mem", "32G", "--estimate", "est", "--dry-run")
  r <- run(ok_args)
  kt_ok("submit: dry run prints the estimate line and the array, submits nothing", r$status == 0L && grepl("dry run, nothing submitted", r$out) && grepl("kn2_ua_s2a_bundle_timing_lib1: 3 task\\(s\\)", r$out) && grepl("--array=1-3", r$out) && !file.exists(file.path(fs, "log/UA_s2a")))
  with <- function(i, v) { a <- ok_args; a[i] <- v; run(a) }
  refused <- function(r, pattern) r$status != 0L && grepl(pattern, r$out)
  kt_ok("submit: the job's qos, time, memory, one CPU and excluded nodes", grepl("sbatch options: --qos=xxlarge --time=12:00:00 --mem=32G --cpus-per-task=1 --exclude=hpctpa3pc0013,[a-z0-9,]+", r$out))
  # stop G1: without log/gate_ua_s2a_g1.txt only the timing batch is submitted
  w(c("task\trow_id", "1\ta"), file.path(tabs, "tasks_ua_s2a_bundle_lib1.tsv"))
  w(c("task\trow_id", "1\ta"), file.path(tabs, "tasks_ua_s2a_units.tsv"))
  g1_args <- list(units = c("units", "--tag", "u1", ok_args[3:9]), zsheet = c("job", "zsheet", ok_args[3:9]), score = c("job", "score", ok_args[3:9]),
                  bundle = c("bundle", "tasks_ua_s2a_bundle_lib1.tsv", ok_args[3:9]), fc = c("fc", "tasks_ua_s2a_fc_F1a-m_det.tsv", ok_args[3:9]))
  for (n in names(g1_args)) kt_ok(paste("submit: before G1", n, "is refused"), { x <- run(g1_args[[n]]); x$status != 0L && grepl("stop G1", x$out) })
  kt_ok("submit: before G1 the other jobs run", all(vapply(c("tables", "v2", "det2"), function(m) run(c("job", m, ok_args[3:9]))$status == 0L, NA)))
  w(c("FAIL", "PASS"), "log/gate_ua_s2a_g1.txt")
  kt_ok("submit: a G1 gate that does not start with PASS refuses", { x <- run(g1_args$zsheet); x$status != 0L && grepl("stop G1", x$out) })
  w(c("PASS", "f1c=yes"), "log/gate_ua_s2a_g1.txt")
  kt_ok("submit: after G1 the job modes of the main run pass", run(g1_args$zsheet)$status == 0L && run(g1_args$score)$status == 0L)
  kt_ok("submit: another label is refused", refused(with(4, "ua_s1_20261225"), "--label must be"))
  kt_ok("submit: another memory tier is refused", refused(with(6, "33G"), "--mem must be one of"))
  kt_ok("submit: no estimate is refused", refused(run(ok_args[-(7:8)]), "--estimate TEXT is required"))
  kt_ok("submit: a wall time above 12 h is refused", refused(run(c(ok_args, "--time", "12:00:01")), "at most 12:00:00"))
  kt_ok("submit: a list past the table is refused", refused(run(c(ok_args, "--list", "2-4")), "goes past"))
  kt_ok("submit: a table that does not exist is refused", refused(with(2, "tasks_ua_s2a_bundle_timing_lib9.tsv"), "no bundle table"))
  kt_ok("submit: a table of another kind is refused", refused(with(1, "fc"), "no fc table"))
  man(tsha = paste(rep("0", 64), collapse = ""))
  kt_ok("submit: a table that differs from the manifest is refused", refused(run(ok_args), "not the manifest"))
  man(lib = file.path(fs, "lib_none"))
  kt_ok("submit: a karst library without karst is refused", refused(run(ok_args), "no usable karst library"))
  man()
  kt_ok("submit: DET without the built library is refused", refused(run(c("fc", "tasks_ua_s2a_fc_F1a-m_det.tsv", ok_args[3:9])), "DET library is not built"))
  w("x", "build/ua_det/det_manifest.tsv")
  kt_ok("submit: DET with the built library passes", run(c("fc", "tasks_ua_s2a_fc_F1a-m_det.tsv", ok_args[3:9]))$status == 0L)
  w("12345_1 PENDING", "bin/queue")
  kt_ok("submit: refused while a job of the name is in the queue", refused(run(ok_args), "is in the queue"))
  unlink(file.path(bin, "queue"))
  kt_ok("submit: job modes are a fixed list", refused(run(c("job", "remove", ok_args[3:9])), "unknown mode") && run(c("job", "score", ok_args[3:9], "--", "--tag", "u1"))$status == 0L)
  file.copy(kt_code_path("hpc/ua_s2a_submit_Ver2.sh"), file.path(fs, "hpc/ua_s2a_submit_Ver2.sh"), overwrite = TRUE)
  cat("# changed\n", file = file.path(fs, "hpc/ua_s2a_submit_Ver2.sh"), append = TRUE)
  kt_ok("submit: code that differs from the list is refused", refused(run(ok_args), "the code differs"))
})

quit(status = if (kt_done()) 1L else 0L)
