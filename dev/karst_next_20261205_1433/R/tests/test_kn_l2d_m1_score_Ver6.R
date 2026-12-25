# L2D-M1 S4_fix (step M1.16, brief L2D_M1.S4_fix): the Ver5 set pointed at R/kn_l2d_m1_score_Ver6.R; changed: the interval-switch case (core with bootstrap stops), one new case at the end (S1-b, scorer script and function). Everything else is Ver5.
# L2D-M1 S1 (step M1.16, code step S1, brief L2D_M1.S1): tests of R/kn_l2d_m1_score_Ver6.R, the scorer of stage M1 of line L2d for the core.
#   Rscript R/tests/test_kn_l2d_m1_score_Ver6.R
# What is tested (rules of design/D2d_RATE_M1_core_decisions.md, sha256 2dfc9fb3102aa0d76afa9647325fa9102ce75fd090d82efffea2d34a1a28ed7b, items 4 to 7):
#   1. the exact order-statistic rule on constructed data: the ranks for n = 10 to 15 against the note's table and against an independent calculation with pbinom; n < 10 and n > 15; ties; unsorted input; the check against the note;
#   2. the interval switch: bootstrap mode is Ver4's, exactly; the stage defaults; the words, the floor, `fail` and "table only" in exact mode;
#   3. Q2-share unchanged against Ver4 in both modes, and its row in the settings table;
#   4. the analysis on a constructed round (the fixture of the Ver4 test set): Ver5 in bootstrap mode equals Ver4 on every table; in exact mode the intervals are X(r), X(n+1-r) of the per-base values;
#      n = 12 (rank 2), n = 15 (rank 4), n < 10 (floor), ABM-alfak (table only); the settings table records `exact_order_statistic` or `bootstrapped`;
#   5. the new outputs on constructed fit records: scales, intercept, majors and their distance from the founder, the C1 medians by cell (ABM-alfak too);
#   6. --also-label: the lookup of the fit, forecast, target and truth files under two roots, read only; a file under both roots is a STOP; the collector reads a round split over two roots like the same round under one;
#   7. the script file parses and refuses a call without arguments.
# SYNTHETIC only: made-up records, the frozen weights table, code files. No population, data set, fit, forecast or design table of the study is read; the split guard is not used. Files are written only under tempdir().
args <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args[grep("^--file=", args)])))
study <- normalizePath(file.path(here, "..", ".."))
Sys.setenv(KN_STUDY = study)
suppressPackageStartupMessages(library(digest))
fails <- 0L; n_ok <- 0L
ok <- function(cond, msg) { p <- isTRUE(cond); cat(if (p) "PASS " else "FAIL ", msg, "\n", sep = ""); if (p) n_ok <<- n_ok + 1L else fails <<- fails + 1L }
has_err <- function(expr) inherits(try(expr, silent = TRUE), "try-error")
err_msg <- function(expr) { r <- try(expr, silent = TRUE); if (inherits(r, "try-error")) conditionMessage(attr(r, "condition")) else "" }
for (f in c("kn_run2_lib.R", "kn_measures.R", "kn_forecast_measures.R", "kn_l2d_m1_score_Ver6.R")) source(file.path(study, "R", f))
kn_run2_assert_guard <- function() invisible(TRUE)                                              # the test reads only files of its own under tempdir(); the guard is not started
e4 <- new.env(parent = globalenv()); sys.source(file.path(study, "R", "kn_l2d_m1_score_Ver4.R"), envir = e4)   # Ver4, to compare with
tmp <- file.path(tempdir(), "t_score_v5"); dir.create(tmp, recursive = TRUE)

cat("== 1. the exact order-statistic rule ==\n")
tb <- kn_l2d_s_exact_table(10:15)
ok(identical(tb$r, c(2L, 2L, 2L, 3L, 3L, 4L)) && identical(tb$lo_rank, tb$r) && identical(tb$hi_rank, c(9L, 10L, 11L, 11L, 12L, 12L)), "ranks for n = 10..15: r = 2,2,2,3,3,4 and the upper ranks n+1-r = 9,10,11,11,12,12 (the note's intervals [X(2),X(9)] ... [X(4),X(12)])")
ok(identical(tb$tail_num, c(11, 12, 13, 92, 106, 576)) && identical(tb$tail_den, c(1024, 2048, 4096, 8192, 16384, 32768)), "the sums over 2^n are the note's: 11/1024, 12/2048, 13/4096, 92/8192, 106/16384, 576/32768")
ok(identical(round(tb$coverage, 4), c(0.9785, 0.9883, 0.9937, 0.9775, 0.9871, 0.9648)), "coverage 1 - 2 tail to four decimals is the note's")
ok(abs(tb$tail[6L] - 576 / 32768) < 1e-15 && abs(tb$tail[6L] - 0.0175781) < 1e-6, "n = 15: each tail 576/32768 = 0.0176")
indep <- vapply(10:15, function(n) { r <- which(stats::pbinom(0:(n - 1L), n, 0.5) <= 576 / 32768 + 1e-12); max(r) }, 0L)   # P(B <= r-1) <= 576/32768, by pbinom: independent of the integer arithmetic
ok(identical(as.integer(indep), tb$r), "an independent calculation with pbinom gives the same ranks (largest r with P(B <= r-1) <= 576/32768)")
nxt <- vapply(10:15, function(n) stats::pbinom(indep[n - 9L], n, 0.5), 0)                       # r + 1 is excluded: its tail is above 576/32768
ok(all(nxt > 576 / 32768 + 1e-9), "r + 1 is excluded in every row (its tail is above 576/32768; for n = 10 it is 56/1024 = 0.0547)")
ok(abs(stats::pbinom(2, 10, 0.5) - 56 / 1024) < 1e-15, "the note's remark: n = 10, the next sum is 56/1024")
ok(!has_err(kn_l2d_s_exact_check()), "the check against the note's table passes")
save_tab <- KL2DS$exact_note_table
KL2DS$exact_note_table$r[1L] <- 3L;  ok(grepl("do not reproduce", err_msg(kn_l2d_s_exact_check())), "(control) a changed rank in the note's table makes the check stop"); KL2DS$exact_note_table <- save_tab
KL2DS$exact_note_table$tail_num[4L] <- 91; ok(has_err(kn_l2d_s_exact_check()), "(control) a changed sum in the note's table makes the check stop"); KL2DS$exact_note_table <- save_tab
KL2DS$exact_note_table$coverage4[6L] <- 0.9649; ok(has_err(kn_l2d_s_exact_check()), "(control) a changed coverage in the note's table makes the check stop"); KL2DS$exact_note_table <- save_tab
ok(!has_err(kn_l2d_s_exact_check()), "the note's table is restored after the controls")
ok(grepl("defined for 10 to 15", err_msg(kn_l2d_s_exact_rank(9L))) && grepl("defined for 10 to 15", err_msg(kn_l2d_s_exact_rank(16L))) && has_err(kn_l2d_s_exact_rank(NA)) && has_err(kn_l2d_s_exact_rank(c(10L, 11L))), "n = 9, n = 16, NA and a vector stop with the note's range named")
# the interval of constructed data: n values 1..n in a shuffled order
set.seed(5)
for (n in 10:15) { v <- sample(seq_len(n)); e <- kn_l2d_s_exact_interval(v)
  ok(e$lo == tb$lo_rank[n - 9L] && e$hi == tb$hi_rank[n - 9L], sprintf("n = %d, values 1..%d in a shuffled order: [X(%d), X(%d)] = [%g, %g]", n, n, tb$lo_rank[n - 9L], tb$hi_rank[n - 9L], e$lo, e$hi)) }
v15 <- c(0.5, -3, 2.5, 7, 1, 1.5, -0.2, 9, 4, 3, 6, 0.1, 8, 5, -1); e15 <- kn_l2d_s_exact_interval(v15); s15 <- sort(v15)
ok(e15$lo == s15[4L] && e15$hi == s15[12L] && e15$lo == 0.1 && e15$hi == 6, "n = 15, real values: lo = X(4) = 0.1 and hi = X(12) = 6 of the sorted vector")
ok(identical(kn_l2d_s_exact_interval(v15[c(15:1)])$lo, e15$lo) && identical(kn_l2d_s_exact_interval(v15[c(15:1)])$hi, e15$hi), "the interval does not depend on the order of the input")
ok(kn_l2d_s_exact_interval(c(v15, NA, Inf))$lo == e15$lo && kn_l2d_s_exact_interval(c(v15, NA, Inf))$rank$n == 15L, "values that are not finite are dropped before n is counted")
t12 <- c(rep(1, 6), rep(2, 6)); et <- kn_l2d_s_exact_interval(t12)
ok(et$lo == 1 && et$hi == 2 && et$rank$r == 2L, "ties, n = 12 (six 1 and six 2): X(2) = 1, X(11) = 2")
tc <- kn_l2d_s_exact_interval(rep(5, 15)); ok(tc$lo == 5 && tc$hi == 5, "all values equal: the interval is the point")
t14 <- c(rep(0, 5), rep(1, 4), rep(3, 5)); e14 <- kn_l2d_s_exact_interval(t14); ok(e14$lo == 0 && e14$hi == 3 && e14$rank$r == 3L, "ties, n = 14: X(3) = 0, X(12) = 3")
ok(has_err(kn_l2d_s_exact_interval(1:9 / 10)) && has_err(kn_l2d_s_exact_interval(1:16 / 10)), "an interval for 9 or 16 values stops (the floor applies before; more than 15 is not covered by the note)")

cat("== 2. the interval switch ==\n")
ok(identical(kn_l2d_s_interval_for("timing"), "bootstrap") && identical(kn_l2d_s_interval_for("pilot"), "bootstrap") && identical(kn_l2d_s_interval_for("core"), "exact"), "auto: bootstrap for timing and pilot, exact for core")
# L2D-M1 S4_fix: stage core with bootstrap now stops (S1-b)
ok(identical(kn_l2d_s_interval_for("pilot", "exact"), "exact") && identical(kn_l2d_s_interval_for("core", "exact"), "exact") && has_err(kn_l2d_s_interval_for("core", "bootstrap")) && identical(kn_l2d_s_interval_for("timing", "bootstrap"), "bootstrap") && has_err(kn_l2d_s_interval_for("core", "mc")) && has_err(kn_l2d_s_interval_for("later")), "an explicit rule overrides the stage; an unknown rule or stage stops")
ok(identical(KL2DS_MODE$interval, "bootstrap"), "the default rule outside an analysis is the bootstrap")
rows_equal <- function(a, b) identical(a, b)
set.seed(21)
vecs <- list(a15 = stats::setNames(rnorm(15, 0.012, 0.01), 165201:165215), a12 = stats::setNames(rnorm(12, -0.003, 0.002), 1:12), a10 = stats::setNames(rnorm(10, 0.2, 0.1), 1:10), a9 = stats::setNames(rnorm(9), 1:9), a5 = stats::setNames(rnorm(5), 1:5))
same <- vapply(names(vecs), function(nm) { k <- paste0("L2d|M1|boot|pilot|cellx|Q1-move|", nm)
  identical(kn_l2d_s_outcome(vecs[[nm]], 0.001, "Q1-move", k), e4$kn_l2d_s_outcome(vecs[[nm]], 0.001, "Q1-move", k)) }, NA)
ok(all(same), "bootstrap mode: the outcome row is identical to Ver4's for n = 15, 12, 10, 9 and 5 (words, medians, intervals to the last digit)")
ok(identical(kn_l2d_s_outcome(vecs$a15, 0.001, "Q1-move", "k1", interval = "bootstrap"), e4$kn_l2d_s_outcome(vecs$a15, 0.001, "Q1-move", "k1")), "an explicit interval = \"bootstrap\" is the same")
ex15 <- kn_l2d_s_outcome(vecs$a15, 0.001, "Q1-move", "k1", interval = "exact"); s <- sort(unname(vecs$a15))
ok(ex15$lo == s[4L] && ex15$hi == s[12L] && ex15$median == stats::median(vecs$a15) && ex15$n_base == 15L, "exact mode, n = 15: lo = X(4), hi = X(12), median = the median of the values")
ex12 <- kn_l2d_s_outcome(vecs$a12, 0.001, "Q1-move", "k2", interval = "exact"); s <- sort(unname(vecs$a12))
ok(ex12$lo == s[2L] && ex12$hi == s[11L], "exact mode, n = 12: lo = X(2), hi = X(11)")
ex10 <- kn_l2d_s_outcome(vecs$a10, 0.001, "Q1-move", "k3", interval = "exact"); s <- sort(unname(vecs$a10))
ok(ex10$lo == s[2L] && ex10$hi == s[9L], "exact mode, n = 10: lo = X(2), hi = X(9)")
# the words are read as the frozen rule reads an interval: constructed intervals around the margin
mk15 <- function(lo_vals, mid, hi_vals) { x <- c(lo_vals, rep(mid, 15L - length(lo_vals) - length(hi_vals)), hi_vals); stats::setNames(x, seq_along(x)) }
w <- function(v, m = 0.01) kn_l2d_s_outcome(v, m, "Q3-gain", "kw", interval = "exact")
up <- w(mk15(rep(0.02, 3), 0.05, rep(0.08, 3)));   ok(up$word == "UP" && up$row == "UP" && up$lo > 0 && up$median > 0.01, "UP: median above +m and lo above 0 (X(4) of this vector is above 0)")
dn <- w(mk15(rep(-0.08, 3), -0.05, rep(-0.02, 3))); ok(dn$word == "DOWN" && dn$hi < 0, "DOWN: median below -m and hi below 0")
nn <- w(mk15(rep(-0.005, 3), 0.001, rep(0.005, 3))); ok(nn$word == "NONE" && nn$lo >= -0.01 && nn$hi <= 0.01, "NONE: lo >= -m and hi <= +m")
uc <- w(mk15(rep(-0.05, 4), 0.001, rep(0.05, 4))); ok(uc$word == "UNCLEAR" && uc$sentence == KL2DS$sentences[["Q3-gain"]][["UNCLEAR"]], "UNCLEAR: anything else; the sentence is the statistic's")
ve <- mk15(c(-0.002, -0.001, 0), 0.001, c(0.004, 0.0101, 0.02)); edge <- w(ve); ok(edge$hi == sort(ve)[12L] && edge$hi == 0.001 && edge$lo == sort(ve)[4L], "the upper end is X(12), the 12th smallest (not X(11) or X(13)), the lower end X(4)")
x15 <- c(rep(0, 11), 0.0099, 0.0101, 0.5, 0.9); x15 <- stats::setNames(x15, seq_along(x15))
ok(sort(x15)[12L] == 0.0099 && w(x15)$hi == 0.0099 && w(x15)$word == "NONE", "X(12) = 0.0099 is within +m = 0.01, so NONE although the 13th value is above (the pilot's row 31 situation)")
x15b <- stats::setNames(c(rep(0, 11), 0.0104, 0.0104, 0.5, 0.9), 1:15); ok(w(x15b)$hi == 0.0104 && w(x15b)$word == "UNCLEAR", "X(12) = 0.0104 is above +m: UNCLEAR")
# what stays: floor, fail, table only
f9 <- kn_l2d_s_outcome(vecs$a9, 0.001, "Q1-move", "kf", interval = "exact"); ok(f9$row == "UNCLEAR (counts)" && is.na(f9$lo) && is.na(f9$hi) && f9$word == "UNCLEAR" && f9$n_base == 9L, "exact mode, 9 base seeds: the floor, UNCLEAR (counts), no interval")
f9b <- kn_l2d_s_outcome(vecs$a9, 0.001, "Q1-move", "kf", interval = "bootstrap"); ok(identical(f9, f9b), "the floor row is the same in both modes")
fl <- kn_l2d_s_outcome(vecs$a15, 0.001, "Q1-move", "kf", fail = list(share = 0.2, rule = "wlen", other = "wuni"), interval = "exact"); ok(fl$row == "fail" && is.na(fl$median) && grepl("fails in 20.0%", fl$sentence), "exact mode: the fail row (more than 5% failures of one rule) comes before the interval and is unchanged")
to <- kn_l2d_s_outcome(vecs$a5, 0.001, "Q1-move", "kt", no_row = TRUE, interval = "exact"); ok(grepl("^table only", to$row) && is.na(to$lo) && is.na(to$word) && to$n_base == 5L, "exact mode, ABM-alfak with 5 base seeds: table only, no interval, no word")
ok(identical(kn_l2d_s_outcome(vecs$a5, 0.001, "Q1-move", "kt", no_row = TRUE, interval = "exact"), kn_l2d_s_outcome(vecs$a5, 0.001, "Q1-move", "kt", no_row = TRUE, interval = "bootstrap")), "the table-only row is the same in both modes")
ok(has_err(kn_l2d_s_outcome(stats::setNames(rnorm(16), 1:16), 0.001, "Q1-move", "kbig", interval = "exact")), "exact mode with 16 base seeds stops (the note covers 10 to 15)")
e1 <- kn_l2d_s_outcome(vecs$a15, 0.001, "Q1-move", "k1", interval = "exact"); ok(identical(KL2DS_TRACE$last$exact$r, 4L) && KL2DS_TRACE$last$exact$n == 15L, "the trace of an exact row holds the rank record (r = 4 for n = 15)")
kn_l2d_s_outcome(vecs$a15, 0.001, "Q1-move", "k1", interval = "bootstrap"); ok(is.null(KL2DS_TRACE$last$exact), "the trace of a bootstrap row holds none")

cat("== 3. Q2-share is unchanged ==\n")
set.seed(8); aq <- stats::setNames(abs(rnorm(15, 0.01, 0.002)), 1:15); a1 <- stats::setNames(abs(rnorm(15, 0.011, 0.002)), 1:15)
k_sh <- "L2d|M1|boot|core|cellx|Q2-share|wlen vs wuni"
sh4 <- e4$kn_l2d_s_share(aq, a1, k_sh)
ok(identical(kn_l2d_s_share(aq, a1, k_sh), sh4), "bootstrap mode: the share row is Ver4's, identical")
KL2DS_MODE$interval <- "exact"; sh5 <- kn_l2d_s_share(aq, a1, k_sh); KL2DS_MODE$interval <- "bootstrap"
ok(identical(sh5, sh4), "exact mode, n = 15: the share row is Ver4's, identical (the bootstrap, 10,000 resamples, the key and the seed unchanged)")
KL2DS_MODE$interval <- "exact"; sh12 <- kn_l2d_s_share(aq[1:12], a1[1:12], k_sh); KL2DS_MODE$interval <- "bootstrap"
ok(identical(sh12, e4$kn_l2d_s_share(aq[1:12], a1[1:12], k_sh)), "exact mode, n = 12: the share row is Ver4's, identical (no exact rule for a ratio of two medians)")
ok(identical(kn_l2d_s_share(aq[1:9], a1[1:9], k_sh), e4$kn_l2d_s_share(aq[1:9], a1[1:9], k_sh)) && identical(deparse(kn_l2d_s_share_core), deparse(e4$kn_l2d_s_share_core)), "the floor row of the share and the text of kn_l2d_s_share_core are Ver4's")
ok(identical(deparse(kn_l2d_s_boot_idx), deparse(e4$kn_l2d_s_boot_idx)) && identical(deparse(kn_l2d_s_row_medians), deparse(e4$kn_l2d_s_row_medians)) && identical(deparse(kn_l2d_s_word), deparse(e4$kn_l2d_s_word)), "the resampling index, the row medians and the reading rule have Ver4's text")
KL2DS_MODE$interval <- "exact"; sx <- kn_l2d_s_share(aq, a1, k_sh); bsh <- kn_l2d_s_trace_boot("c", "p", "Q2-share", KL2DS_TRACE$last); KL2DS_MODE$interval <- "bootstrap"
ok(bsh$status == "bootstrapped" && is.na(bsh$exact_rank) && is.na(bsh$exact_coverage) && bsh$n_boot == 10000L && bsh$seed == kn_run2_seed(k_sh) && bsh$conf == 0.95, "the settings row of a share row in exact mode: bootstrapped, seed from the key, 10,000 resamples, conf 0.95, no exact rank")

cat("== 4. the analysis on a constructed round ==\n")
wt <- utils::read.delim(file.path(study, "design", "tables", "l2d_m1_weights.tsv"), colClasses = c(rule_id = "character"))
W <- lapply(stats::setNames(nm = KL2DS$rules), function(r) wt$w[wt$rule_id == r]); beta <- 0.00049
mk_ro <- function(wA, kappa, scale_curv = 0, noise = 0, majors = "m1", scale_dos = 0.5, intercept = 0) {
  xt <- kn_l2d_s_xt(wA, W$wuni); sig <- -kappa * xt + noise
  steps <- do.call(rbind, lapply(1:22, function(c) data.frame(major = majors[1L], chr = c, direction = c(-1L, 1L), neighbour = paste0("n", c, c(-1, 1)), neighbour_cn = c(1L, 3L), in_domain = TRUE,
                                                               relative_fitness_neighbour = sig[c] + c(-0.01, 0.01), relative_fitness_major = 0, residual_neighbour = 0, stringsAsFactors = FALSE)))
  co <- data.frame(name = c("intercept", paste0("dosage_c", 1:22), paste0("curvature_c", 1:22), "shell"), group = c(0, rep(1, 22), rep(2, 22), 4), estimate = c(intercept, 0.1 + 0 * xt, 0.2 - 0.8 * kappa * xt, 0), stringsAsFactors = FALSE)
  list(majors = majors, coefficients = co, scales = c(dosage = scale_dos, curvature = 0.4 * exp(scale_curv), interaction = 1, residual = 0.3), steps = steps)
}
RULES <- c("wlen", "wuni", "wlenrev"); DESIGNS <- c("T2-i1-d1", "T2-i2-d2", "T2-i3-d3")
Q <- list(`wlen|wlen` = c(a = 0.7, b = 0.3), `wuni|wuni` = c(a = 0.5, b = 0.5), `wuni|wlen` = c(a = 0.5, b = 0.5), `wlenrev|wlenrev` = c(a = 0.3, b = 0.7))
HZ <- c("11", "26", "70")
# The round of the Ver4 test set (part 10), as a function of the number of base seeds, the generator, the majors and a map of the planted scales; the stub `store` is keyed "fit/<row id>" etc.
mk_round <- function(n_base = 15L, generator = "abm_karst", majors = "m1", special = FALSE, scale_by_base = FALSE) {
  set.seed(11); store <- new.env(); ds <- list(); ft <- list(); fc <- list()
  SP <- list(err = c(1L, 1L), bad = c(2L, 1L), nomap = c(3L, 1L), noro = c(4L, 2L), nostart = c(5L, 3L))
  for (b in seq_len(n_base)) for (d in 1:3) {
    id <- sprintf("%s__G-w0p8__S%d__lit2__wlen__%s", generator, 165200L + b, DESIGNS[d]); is_sp <- function(k) special && identical(c(b, d), SP[[k]])
    ds[[id]] <- data.frame(dataset_id = id, generator = generator, stringsAsFactors = FALSE)
    nodes <- data.frame(karyotype = c("a", "b"), fitness = c(0.4, 0.5), stringsAsFactors = FALSE)
    tru <- list(dataset_id = id, truth_valid = !is_sp("bad"), truth_valid_scope = "data set", scored_fit = !is_sp("bad"), nodes = nodes)
    store[[paste0("truth/", id)]] <- list(dataset_id = id, row_id = paste0(id, "__truth"), status = "ok", message = "", truth = tru)
    for (fr in RULES) {
      rid <- paste0(id, "__fit__karst__", fr, "__default")
      ft[[rid]] <- data.frame(dataset_id = id, population_id = paste0("pop", b), base_seed = b, true_rule_id = "wlen", fit_rule_id = fr, rate_id = "lit2", generator = generator, condition_id = "G-w0p8", design_id = DESIGNS[d], row_id = rid, stringsAsFactors = FALSE)
      k <- switch(fr, wlen = 0.003, wlenrev = -0.003, wuni = 0)
      sd <- if (scale_by_base) 0.1 * b + (if (fr == "wlen") 0.01 else 0) else 0.5                 # planted: the dosage scale of a fit is 0.1 * (base seed) (+0.01 under wlen) when scale_by_base
      ro <- if (is_sp("noro")) NULL else mk_ro(W[[fr]], k, if (fr == "wlen") 0 else 0.2, 1e-5 * stats::rnorm(22), majors = majors, scale_dos = sd, intercept = 0.01 * b)
      ex <- list(l2d_m1 = ro, l2d_rate = list(rule_id = fr, kernel_sha256 = paste0("hash_", fr), beta_chr = rep(beta, 22)))
      store[[paste0("fit/", rid)]] <- if (is_sp("err")) list(status = "error", message = "A timepoint has no cell inside the model domain", map = NULL, domain = NULL, extra = NULL)
        else if (is_sp("nomap")) list(status = "ok", message = "", map = NULL, no_map_reason = "no frequent karyotypes detected for minobs = 10", domain = c("m1", "x"), arm = fr, seconds = 1, extra = c(ex, list(no_map = TRUE)))
        else list(status = "ok", message = "", map = data.frame(k = c("a", "b"), mean = 0.5, in_domain = TRUE), domain = c("m1", "x"), arm = fr, seconds = 1, extra = ex)
    }
    tg <- list(parent = c(a = 50, b = 50), horizons = stats::setNames(lapply(HZ, function(h) list(scored_forecast = TRUE, truth_on_U = c(a = 7, b = 3), truth_out_cells = 0, S_size = 10)), HZ))
    store[[paste0("target/", id)]] <- tg
    runs <- list(c("wlen", "wlen"), c("wuni", "wuni"), c("wuni", "wlen"), c("wlenrev", "wlenrev"))
    for (j in seq_along(runs)) {
      rid <- sprintf("%s__fc__karst__f-%s_e-%s__none", id, runs[[j]][1L], runs[[j]][2L])
      fc[[rid]] <- data.frame(dataset_id = id, base_seed = b, true_rule_id = "wlen", fit_rule_id = runs[[j]][1L], engine_rule_id = runs[[j]][2L], method = "karst", forecast_kind = "own", rate_id = "lit2", generator = generator, condition_id = "G-w0p8", design_id = DESIGNS[d], row_id = rid, stringsAsFactors = FALSE)
      msg <- if (is_sp("err")) "fit failed: A timepoint has no cell inside the model domain" else if (is_sp("nomap")) "fit has no map: no frequent karyotypes detected for minobs = 10" else if (is_sp("nostart")) "no start cell on the map" else NA_character_
      store[[paste0("fc/", rid)]] <- if (!is.na(msg)) list(status = stats::setNames(rep(msg, 3L), HZ), q = NULL, run_status = "error", message = msg)
        else list(status = stats::setNames(rep("ok", 3L), HZ), q = stats::setNames(rep(list(Q[[paste(runs[[j]], collapse = "|")]]), 3L), HZ), run_status = "ok", message = "")
    }
    rid <- paste0(id, "__fc__ref_true_landscape__e-wlen__none")
    fc[[rid]] <- data.frame(dataset_id = id, base_seed = b, true_rule_id = "wlen", fit_rule_id = NA_character_, engine_rule_id = "wlen", method = "ref_true_landscape", forecast_kind = "ref_true_landscape", rate_id = "lit2", generator = generator, condition_id = "G-w0p8", design_id = DESIGNS[d], row_id = rid, stringsAsFactors = FALSE)
    store[[paste0("fc/", rid)]] <- list(status = stats::setNames(rep("ok", 3L), HZ), q = stats::setNames(rep(list(c(a = 0.7, b = 0.3)), 3L), HZ), run_status = "ok", message = "")
  }
  io <- list(fit_file = function(r) paste0("fit/", r$row_id), fc_file = function(r) paste0("fc/", r$row_id), target_file = function(r) paste0("target/", r$dataset_id), truth_file = function(r) paste0("truth/", r$dataset_id),
             has = function(f) !is.null(store[[f]]) || grepl("\\.run\\.tsv$", f) && !is.null(store[[sub("\\.run\\.tsv$", "", f)]]), read = function(f) store[[f]])
  list(tabs = list(datasets = do.call(rbind, ds), fits = do.call(rbind, ft), forecasts = do.call(rbind, fc)), io = io, store = store)
}
collect <- function(rd) kn_l2d_s_collect(rd$tabs, rd$io, verbose = FALSE)
rd15 <- mk_round(15L, special = TRUE); col15 <- collect(rd15)
an4_pilot <- e4$kn_l2d_s_analyse(col15, "pilot", weights = W, beta_of_rate = function(r) beta)
an5_pilot <- kn_l2d_s_analyse(col15, "pilot", weights = W, beta_of_rate = function(r) beta)
ok(identical(an5_pilot$interval, "bootstrap") && identical(KL2DS_MODE$interval, "bootstrap"), "stage pilot: the rule is the bootstrap (auto); the mode is reset after the analysis")
for (nm in c("outcomes", "pair_tables", "pair_flat", "pair_counts", "forecast_units", "per_base", "boot_settings", "q34_units", "c2", "c3", "c4", "c5"))
  ok(identical(an5_pilot[[nm]], an4_pilot[[nm]]), sprintf("stage pilot: %s is identical to Ver4's (outcome rows, settings table and the other tables, byte for byte)", nm))
ok(identical(names(an5_pilot$boot_settings), names(an4_pilot$boot_settings)) && !any(grepl("^exact_", names(an5_pilot$boot_settings))), "stage pilot: the settings table has Ver4's columns (no exact_* column)")
ok(identical(an5_pilot$c1[, names(an4_pilot$c1)], an4_pilot$c1) && all(c("median_scale_dosage", "median_scale_curvature", "median_scale_residual", "median_intercept", "median_n_majors", "median_founder_distance_median", "median_founder_distance_max", "max_founder_distance_max") %in% names(an5_pilot$c1)),
   "stage pilot: C1 keeps Ver4's rows and columns and gains the read-out medians")
tf <- tempfile(); utils::write.table(an5_pilot$outcomes, tf, sep = "\t", quote = FALSE, row.names = FALSE); tf4 <- tempfile(); utils::write.table(an4_pilot$outcomes, tf4, sep = "\t", quote = FALSE, row.names = FALSE)
ok(identical(unname(tools::md5sum(tf)), unname(tools::md5sum(tf4))), "stage pilot: the written outcome_rows file is byte-equal to Ver4's (same md5)")
# forced exact on the pilot's records
an5_pe <- kn_l2d_s_analyse(col15, "pilot", weights = W, beta_of_rate = function(r) beta, interval = "exact")
oc <- an5_pe$outcomes; oc4 <- an4_pilot$outcomes
ok(identical(an5_pe$interval, "exact") && nrow(oc) == nrow(oc4) && identical(oc[, c("cell", "pair", "statistic")], oc4[, c("cell", "pair", "statistic")]), "pilot stage, --interval exact: the same rows in the same order")
shr <- oc$statistic == "Q2-share"; ok(identical(oc[shr, ], oc4[shr, ]), "pilot stage, exact: every Q2-share row (also the ones that are not defined) equals Ver4's")
wrd <- oc$row %in% c("UP", "DOWN", "NONE", "UNCLEAR") & !shr
ok(sum(wrd) >= 8L && all(oc$n_base[wrd] == 15L), sprintf("pilot stage, exact: %d word rows, each on 15 base seeds", sum(wrd)))
pb <- an5_pe$per_base
chk <- vapply(which(wrd), function(i) { v <- sort(pb$s_b[pb$outcome_row == i & !grepl("^Q2-share", pb$statistic)]); isTRUE(all.equal(c(oc$lo[i], oc$hi[i]), c(v[4L], v[12L]), tolerance = 0, check.attributes = FALSE)) }, NA)
ok(all(chk), "every word row's lo and hi are X(4) and X(12) of its per-base values (from the per-base table, sorted independently)")
same_med <- vapply(which(wrd), function(i) identical(oc$median[i], oc4$median[i]), NA); ok(all(same_med), "the medians are Ver4's (only the interval changes)")
nb <- oc$row[!wrd & !shr]; ok(identical(oc[!wrd & !shr, ], oc4[!wrd & !shr, ]), "rows that are not words (floor, fail, table only) equal Ver4's")
bs <- an5_pe$boot_settings
st_of <- function(i) bs$status[bs$outcome_row == i]
ok(all(vapply(which(wrd), function(i) identical(st_of(i), "exact_order_statistic"), NA)), "the settings table says exact_order_statistic for every word row")
ok(all(bs$exact_rank[bs$status == "exact_order_statistic"] == 4L) && all(bs$exact_n[bs$status == "exact_order_statistic"] == 15L) && all(abs(bs$exact_coverage[bs$status == "exact_order_statistic"] - 0.9648438) < 1e-6), "the exact rows carry r = 4, n = 15 and coverage 0.9648")
ok(all(is.na(bs$seed[bs$status == "exact_order_statistic"])) && all(is.na(bs$n_boot[bs$status == "exact_order_statistic"])) && all(grepl("^none", bs$resample_call[bs$status == "exact_order_statistic"])), "the exact rows have no seed, no n_boot and no resampling call")
ok(all(bs$status[bs$statistic == "Q2-share"] == "bootstrapped") && all(!is.na(bs$seed[bs$status == "bootstrapped"])), "the share rows and every other row that used the bootstrap say bootstrapped and keep their seed")
# stage core: exact by default, the keys carry the stage
an5_core <- kn_l2d_s_analyse(col15, "core", weights = W, beta_of_rate = function(r) beta)
an4_core <- e4$kn_l2d_s_analyse(col15, "core", weights = W, beta_of_rate = function(r) beta)
ok(identical(an5_core$interval, "exact") && identical(an5_core$outcomes[an5_core$outcomes$statistic == "Q2-share", ], an4_core$outcomes[an4_core$outcomes$statistic == "Q2-share", ]), "stage core: exact by default; the share rows equal Ver4's core run (the key holds the stage)")
ok(identical(an5_core$outcomes[an5_core$outcomes$statistic != "Q2-share", ], an5_pe$outcomes[an5_pe$outcomes$statistic != "Q2-share", ]), "stage core gives the same non-share rows as the pilot stage forced to exact (the exact interval needs no seed or key)")
# 12 base seeds (rank 2) and the floor (8 base seeds)
col12 <- collect(mk_round(12L, special = TRUE)); an12 <- kn_l2d_s_analyse(col12, "core", weights = W, beta_of_rate = function(r) beta)
w12 <- an12$outcomes$row %in% c("UP", "DOWN", "NONE", "UNCLEAR") & an12$outcomes$statistic != "Q2-share"; b12 <- an12$boot_settings
ok(any(w12) && all(an12$outcomes$n_base[w12] == 12L) && all(b12$exact_rank[b12$status == "exact_order_statistic"] == 2L), "12 base seeds: every word row has n = 12 and rank r = 2")
ok(all(vapply(which(w12), function(i) { v <- sort(an12$per_base$s_b[an12$per_base$outcome_row == i & !grepl("^Q2-share", an12$per_base$statistic)]); isTRUE(all.equal(c(an12$outcomes$lo[i], an12$outcomes$hi[i]), c(v[2L], v[11L]), tolerance = 0, check.attributes = FALSE)) }, NA)), "12 base seeds: lo = X(2), hi = X(11)")
col8 <- collect(mk_round(8L)); an8 <- kn_l2d_s_analyse(col8, "core", weights = W, beta_of_rate = function(r) beta)
o8 <- an8$outcomes; r8 <- o8$statistic != "Q2-share" & !grepl("^table only", o8$row)
ok(sum(r8) >= 8L && all(o8$row[r8] == "UNCLEAR (counts)") && all(is.na(o8$lo[r8])) && all(an8$boot_settings$status[an8$boot_settings$outcome_row %in% which(r8)] == "UNCLEAR (counts)"), "8 base seeds, exact mode: every row that has an outcome row is the floor, UNCLEAR (counts), no interval; the settings table says so (the rows of pairs not read stay 'table only')")
# ABM-alfak, 5 base seeds: table only, in the core stage
colA <- collect(mk_round(5L, generator = "abm_alfak")); anA <- kn_l2d_s_analyse(colA, "core", weights = W, beta_of_rate = function(r) beta)
oA <- anA$outcomes; ok(all(grepl("^table only", oA$row)) && all(is.na(oA$lo)) && all(is.na(oA$word)), "ABM-alfak cells (5 base seeds), stage core: every outcome row is 'table only', no interval, no word")
ok(any(is.finite(oA$median)) && all(oA$n_base[oA$statistic %in% c("Q1-move", "Q2-curv")] == 5L), "the ABM-alfak medians are shown (n_base = 5)")
ok(identical(anA$boot_settings$status[anA$boot_settings$statistic != "Q2-share"], rep("table only (no outcome row)", sum(anA$boot_settings$statistic != "Q2-share"))), "the settings table of ABM-alfak rows says 'table only (no outcome row)'")
ok(identical(kn_l2d_s_analyse(col15, "core", weights = W, beta_of_rate = function(r) beta)$outcomes, an5_core$outcomes), "a second analysis gives the same rows (no state left from the first)")

cat("== 5. the new outputs on constructed fit records ==\n")
ok(identical(kn_l2d_s_founder_distance(paste(rep(2L, 22), collapse = ".")), 0) && identical(kn_l2d_s_founder_distance(paste(c(2, 2, 3, rep(2, 19)), collapse = ".")), 1), "distance from the founder: the diploid karyotype is 0; one extra copy on one chromosome is 1")
lab4 <- paste(c(4, 2, 2, 2, 1, rep(2, 16), 3), collapse = "."); ok(identical(kn_l2d_s_founder_distance(lab4), 2 + 1 + 1), "distance 4: |4-2| + |1-2| + |3-2| over 22 chromosomes")
ok(is.na(kn_l2d_s_founder_distance("2.2.2")) && is.na(kn_l2d_s_founder_distance("m1")) && is.na(kn_l2d_s_founder_distance(paste(c(rep(2, 21), "x"), collapse = "."))) && length(kn_l2d_s_founder_distance(c(lab4, "m1"))) == 2L, "a label that does not parse to 22 integers gets NA (not an error)")
dip <- paste(rep(2L, 22), collapse = "."); m2 <- paste(c(2, 2, 3, rep(2, 19)), collapse = ".")
majors3 <- c(dip, m2, lab4)
rdN <- mk_round(15L, majors = majors3, scale_by_base = TRUE); colN <- collect(rdN)
ro <- kn_l2d_s_readout_table(colN)
ok(nrow(ro$by_fit) == 15L * 3L * 3L && nrow(ro$by_major) == 15L * 3L * 3L && attr(ro$by_fit, "n_skipped") == 0L, "one row per ok fit (15 base seeds x 3 designs x 3 rules = 135) and one row per major of a data set (45 data sets x 3 majors)")
ok(all(ro$by_fit$n_majors == 3L) && all(ro$by_fit$founder_distance_median == 1) && all(ro$by_fit$founder_distance_max == 4) && all(ro$by_fit$n_majors_unparsed == 0L), "per fit: 3 majors, median distance 1 (distances 0, 1, 4), maximum 4")
ok(identical(sort(unique(ro$by_major$founder_distance)), c(0, 1, 4)) && all(table(ro$by_major$dataset_id) == 3L), "per major: the distances 0, 1 and 4, three rows per data set")
b3 <- ro$by_fit[ro$by_fit$base_seed == 3L & ro$by_fit$fit_rule == "wlen", ]; ok(all(abs(b3$scale_dosage - 0.31) < 1e-12) && all(abs(b3$intercept - 0.03) < 1e-12), "the planted dosage scale and intercept come back (base seed 3, rule wlen: 0.31 and 0.03)")
ok(all(abs(ro$by_fit$scale_curvature[ro$by_fit$fit_rule == "wlen"] - 0.4) < 1e-12) && all(abs(ro$by_fit$scale_residual - 0.3) < 1e-12), "the curvature and residual scales are read by name (wlen: 0.4 * exp(0); residual 0.3), not by position")
c1 <- an <- kn_l2d_s_analyse(colN, "core", weights = W, beta_of_rate = function(r) beta)$c1
rw <- c1[c1$fit_rule == "wlen", ]
ok(nrow(rw) == 1L && abs(rw$median_scale_dosage - (0.1 * 8 + 0.01)) < 1e-12 && abs(rw$median_intercept - 0.08) < 1e-12 && rw$median_n_majors == 3 && rw$median_founder_distance_median == 1 && rw$median_founder_distance_max == 4 && rw$max_founder_distance_max == 4,
   "C1, cell by fit rule: the median dosage scale is that of base seed 8 (the median of 15), the median intercept 0.08, 3 majors, distances 1 and 4")
ok(abs(c1$median_scale_dosage[c1$fit_rule == "wuni"] - 0.8) < 1e-12 && abs(c1$median_scale_curvature[c1$fit_rule == "wuni"] - 0.4 * exp(0.2)) < 1e-12, "C1: the rows of the other rules carry their own medians (wuni: 0.8; curvature 0.4 exp(0.2))")
colAN <- collect(mk_round(5L, generator = "abm_alfak", majors = majors3, scale_by_base = TRUE)); c1A <- kn_l2d_s_analyse(colAN, "core", weights = W, beta_of_rate = function(r) beta)$c1
ok(all(is.finite(c1A$median_scale_dosage)) && all(c1A$median_n_majors == 3) && abs(c1A$median_scale_dosage[c1A$fit_rule == "wlen"] - (0.1 * 3 + 0.01)) < 1e-12 && all(grepl("abm_alfak", c1A$cell)), "ABM-alfak cells get the same columns in C1 (median over 5 base seeds x 3 designs: 0.31)")
rdS <- mk_round(15L, majors = majors3, special = TRUE); colS <- collect(rdS); roS <- kn_l2d_s_readout_table(colS)
ok(attr(roS$by_fit, "n_skipped") == 3L && nrow(roS$by_fit) == 15L * 3L * 3L - 3L - 3L, "special fits: the 3 fits of the data set in error are not rows; the 3 ok fits without read-outs are counted as skipped (n_skipped = 3)")
ok(any(roS$by_fit$no_map) && all(is.finite(roS$by_fit$scale_dosage[roS$by_fit$no_map])), "a fit without a map keeps its read-outs and is a row (no_map TRUE)")
roM <- kn_l2d_s_readout_table(collect(mk_round(15L, majors = "m1")))$by_fit; ok(all(is.na(roM$founder_distance_median)) && all(roM$n_majors_unparsed == 1L) && all(roM$n_majors == 1L), "majors that do not parse (the fixture's 'm1'): NA distances, counted in n_majors_unparsed")
ok(is.null(kn_l2d_s_readout_table(list(fits = data.frame(status = "error", dataset_id = "x", fit_rule = "wuni"), details = list()))$by_fit), "a round without usable fits gives no table, not an error")
cx <- kn_l2d_s_c1_with_readouts(data.frame(cell = "c", fit_rule = "wuni", stringsAsFactors = FALSE), NULL); ok(is.na(cx$median_scale_dosage) && nrow(cx) == 1L, "C1 with no read-out table: the new columns are NA")

cat("== 6. --also-label: two results roots, read only ==\n")
A <- file.path(tmp, "A_core"); B <- file.path(tmp, "B_pilot"); TA <- file.path(tmp, "A_truths"); TB <- file.path(tmp, "B_truths")
rd <- list(rate_id = "lit2", row_id = "ds1__fit__karst__wuni__default", dataset_id = "ds1", generator = "abm_karst", method = "karst")
touch <- function(p, companion = FALSE) { dir.create(dirname(p), recursive = TRUE, showWarnings = FALSE); saveRDS(list(from = p), p); if (companion) writeLines("x", paste0(p, ".run.tsv")) }
one <- kn_l2d_s_make_io(A, TA); fitA <- kn_run2_out_file(A, list(kind = "fit", method = "karst", rate_id = "lit2", row_id = rd$row_id))
ok(identical(one$io$fit_file(rd), fitA) && identical(one$io$truth_file(rd), file.path(TA, "abm_karst", "ds1__truth.rds")), "no second root: the fit and truth paths are the first root's, as in Ver4")
ok(identical(one$io$fc_file(list(rate_id = "lit2", row_id = "r", method = "ref_neutral")), kn_run2_out_file(A, list(kind = "forecast", method = "ref_neutral", rate_id = "lit2", row_id = "r"))) &&
     identical(one$io$target_file(rd), file.path(dirname(kn_run2_out_file(A, list(kind = "forecast", method = "ref_true_landscape", rate_id = "lit2", row_id = rd$row_id))), "ds1__fc_targets.rds")), "no second root: the forecast and target paths are Ver4's")
seen <- new.env(parent = emptyenv()); two <- kn_l2d_s_make_io(A, TA, B, TB, seen); fitB <- kn_run2_out_file(B, list(kind = "fit", method = "karst", rate_id = "lit2", row_id = rd$row_id))
ok(identical(two$io$fit_file(rd), fitA) && length(ls(seen)) == 0L, "a file under neither root: the first root's path (the caller counts it missing), nothing noted as taken from the second")
touch(fitB, TRUE); ok(identical(two$io$fit_file(rd), fitB) && identical(seen[[fitB]], "fit") && two$io$has(fitB) && two$io$has(paste0(fitB, ".run.tsv")), "a fit under the second root only: its path is returned, its .run.tsv is found, the read is noted")
touch(fitA, TRUE); st <- err_msg(two$io$fit_file(rd)); ok(grepl("present under both labels", st) && grepl("defect", st), "a fit under both roots: STOP (a defect), the message names both paths")
unlink(fitB); unlink(paste0(fitB, ".run.tsv")); ok(identical(two$io$fit_file(rd), fitA), "after the second root's copy is removed, the first root's file is used")
unlink(fitA); unlink(paste0(fitA, ".run.tsv")); touch(fitA, FALSE); writeLines("x", paste0(fitB, ".run.tsv")); ok(has_err(two$io$fit_file(rd)), "the .rds under the first root and only the .run.tsv under the second: counted as both (defect)")
unlink(c(fitA, paste0(fitB, ".run.tsv")))
fcr <- list(rate_id = "lit2", row_id = "ds1__fc__karst__f-wuni_e-wuni__none", method = "karst"); fcA <- kn_run2_out_file(A, list(kind = "forecast", method = "karst", rate_id = "lit2", row_id = fcr$row_id)); fcB <- kn_run2_out_file(B, list(kind = "forecast", method = "karst", rate_id = "lit2", row_id = fcr$row_id))
touch(fcB, TRUE); ok(identical(two$io$fc_file(fcr), fcB), "a forecast record under the second root only: found there"); touch(fcA, TRUE); ok(has_err(two$io$fc_file(fcr)), "a forecast record under both roots: STOP")
tgA <- two$io$target_file(rd); tgB <- file.path(dirname(kn_run2_out_file(B, list(kind = "forecast", method = "ref_true_landscape", rate_id = "lit2", row_id = rd$row_id))), "ds1__fc_targets.rds")
touch(tgB); ok(identical(two$io$target_file(rd), tgB), "a target record under the second root only: found there"); touch(tgA); ok(has_err(two$io$target_file(rd)), "a target record under both roots: STOP")
trA <- file.path(TA, "abm_karst", "ds1__truth.rds"); trB <- file.path(TB, "abm_karst", "ds1__truth.rds")
touch(trB); ok(identical(two$io$truth_file(rd), trB), "a truth object under the second root only: found there"); touch(trA); ok(has_err(two$io$truth_file(rd)), "a truth object under both roots: STOP")
pp <- two$pick("population", file.path(tmp, "pA", "g", "p1.rds"), file.path(tmp, "pB", "g", "p1.rds")); ok(identical(pp, file.path(tmp, "pA", "g", "p1.rds")), "a population file under neither root: the first root's path")
touch(file.path(tmp, "pB", "g", "p1.rds")); ok(identical(two$pick("population", file.path(tmp, "pA", "g", "p1.rds"), file.path(tmp, "pB", "g", "p1.rds")), file.path(tmp, "pB", "g", "p1.rds")), "a population file under the second root only: found there")
ok(identical(kn_l2d_s_resolve_path("a", "b", exists = function(p) FALSE), "a") && identical(kn_l2d_s_resolve_path("a", "b", exists = function(p) p == "b"), "b") && identical(kn_l2d_s_resolve_path("a", "b", exists = function(p) p == "a"), "a") && has_err(kn_l2d_s_resolve_path("a", "b", exists = function(p) TRUE)), "the resolver on stub existence checks: neither, second only, first only, both")
# the fixture round written to disk, split over two roots, collected like the same round under one root
rdD <- mk_round(6L, special = TRUE, majors = majors3); inmem <- collect(rdD)
Dc <- file.path(tmp, "D_core"); Dp <- file.path(tmp, "D_pilot"); DTc <- file.path(tmp, "D_core_truths"); DTp <- file.path(tmp, "D_pilot_truths")
bs_of <- function(tab_row) as.integer(tab_row$base_seed)
write_round <- function(rd, root_for, truth_root_for) {
  tb <- rd$tabs
  for (i in seq_len(nrow(tb$fits))) { r <- tb$fits[i, ]; touch_obj(kn_run2_out_file(root_for(r$base_seed), list(kind = "fit", method = "karst", rate_id = r$rate_id, row_id = r$row_id)), rd$store[[paste0("fit/", r$row_id)]]) }
  for (i in seq_len(nrow(tb$forecasts))) { r <- tb$forecasts[i, ]; touch_obj(kn_run2_out_file(root_for(r$base_seed), list(kind = "forecast", method = r$method, rate_id = r$rate_id, row_id = r$row_id)), rd$store[[paste0("fc/", r$row_id)]]) }
  for (id in unique(tb$forecasts$dataset_id)) { r <- tb$forecasts[tb$forecasts$dataset_id == id & tb$forecasts$method == "ref_true_landscape", ][1L, ]
    root <- root_for(r$base_seed); tf <- file.path(dirname(kn_run2_out_file(root, list(kind = "forecast", method = "ref_true_landscape", rate_id = r$rate_id, row_id = r$row_id))), paste0(id, "__fc_targets.rds")); dir.create(dirname(tf), recursive = TRUE, showWarnings = FALSE); saveRDS(rd$store[[paste0("target/", id)]], tf) }
  for (i in seq_len(nrow(tb$datasets))) { r <- tb$datasets[i, ]; bsd <- as.integer(sub("^.*__S([0-9]+)__.*$", "\\1", r$dataset_id)) - 165200L; tf <- file.path(truth_root_for(bsd), r$generator, paste0(r$dataset_id, "__truth.rds")); dir.create(dirname(tf), recursive = TRUE, showWarnings = FALSE); saveRDS(rd$store[[paste0("truth/", r$dataset_id)]], tf) }
}
touch_obj <- function(p, obj) { dir.create(dirname(p), recursive = TRUE, showWarnings = FALSE); saveRDS(obj, p); writeLines("x", paste0(p, ".run.tsv")) }
write_round(rdD, function(b) if (b <= 2L) Dp else Dc, function(b) if (b <= 2L) DTp else DTc)
seenD <- new.env(parent = emptyenv()); ioD <- kn_l2d_s_make_io(Dc, DTc, Dp, DTp, seenD)$io
colD <- kn_l2d_s_collect(rdD$tabs, ioD, verbose = FALSE)
ok(identical(colD$fits, inmem$fits) && identical(colD$fcs, inmem$fcs) && identical(colD$truth_counts, inmem$truth_counts), "a round whose base seeds 1-2 lie under the pilot root and 3-6 under the core root is collected exactly like the same round in one place (fits, forecast units, truth counts)")
ok(identical(colD$details[names(inmem$details)], inmem$details), "the fit read-outs read through two roots equal the one-root read")
kinds <- table(unlist(mget(ls(seenD), envir = seenD))); ok(kinds[["fit"]] == 2L * 3L * 3L && kinds[["truth"]] == 2L * 3L && kinds[["target"]] == 2L * 3L && kinds[["forecast"]] == 2L * 3L * 5L, sprintf("the second root served 18 fits, 6 truths, 6 targets and 30 forecast records (%s)", paste(names(kinds), as.integer(kinds), collapse = ", ")))
only_core <- kn_l2d_s_collect(rdD$tabs, kn_l2d_s_make_io(Dc, DTc)$io, verbose = FALSE)$fits
ok(sum(only_core$status == "missing") == 18L, "(control) the same round read from the core root only: the 18 fits of base seeds 1-2 are missing")
vf <- rdD$tabs$fits[1L, ]; file.copy(kn_run2_out_file(Dp, list(kind = "fit", method = "karst", rate_id = vf$rate_id, row_id = vf$row_id)), { p <- kn_run2_out_file(Dc, list(kind = "fit", method = "karst", rate_id = vf$rate_id, row_id = vf$row_id)); dir.create(dirname(p), recursive = TRUE, showWarnings = FALSE); p })
ok(grepl("present under both labels", err_msg(kn_l2d_s_collect(rdD$tabs, kn_l2d_s_make_io(Dc, DTc, Dp, DTp)$io, verbose = FALSE))), "(control) one fit file copied into the core root as well: the collector stops with the defect")
ok(all(file.exists(list.files(Dp, recursive = TRUE, full.names = TRUE))) && length(list.files(Dp, recursive = TRUE)) > 0L, "the second root was only read (its files are all still there)")

cat("== 7. the script file ==\n")
f5 <- file.path(study, "R", "kn_l2d_m1_score_Ver6.R")
ok(is.expression(parse(f5)), "R/kn_l2d_m1_score_Ver6.R parses")
sc <- readLines(f5)
ok(any(grepl("--also-label", sc, fixed = TRUE)) && any(grepl("--interval", sc, fixed = TRUE)) && any(grepl("kn_l2d_s_analyse(col, o$stage, interval = interval)", sc, fixed = TRUE)), "the script takes --also-label and --interval and passes the rule to the analysis")
r0 <- suppressWarnings(system2(file.path(R.home("bin"), "Rscript"), c("--vanilla", shQuote(f5)), stdout = TRUE, stderr = TRUE)); st0 <- attr(r0, "status")
ok(!is.null(st0) && st0 != 0L && any(grepl("usage: kn_l2d_m1_score_Ver6.R --fits TABLE", r0, fixed = TRUE)), "the script without arguments stops with its usage line (Ver5, with --also-label and --interval)")
r1 <- suppressWarnings(system2(file.path(R.home("bin"), "Rscript"), c("--vanilla", shQuote(f5), "--fits", "x.tsv", "--stage", "all"), stdout = TRUE, stderr = TRUE)); ok(!is.null(attr(r1, "status")) && any(grepl("usage:", r1, fixed = TRUE)), "an unknown stage stops with the usage line")
ok(all(!grepl("\\\\\\s*$", sc[grepl("L2D-M1 S1", sc)])), "no line marked L2D-M1 S1 ends in a backslash")
ok(sum(grepl("L2D-M1 S1", sc)) >= 20L, sprintf("the changed places are marked (# L2D-M1 S1): %d lines", sum(grepl("L2D-M1 S1", sc))))

# L2D-M1 S4_fix (S1-b): the scorer script itself refuses stage core with --interval bootstrap, and still accepts the other pairs at the interval step
r2 <- suppressWarnings(system2(file.path(R.home("bin"), "Rscript"), c("--vanilla", shQuote(f5), "--fits", "x.tsv", "--stage", "core", "--interval", "bootstrap", "--label", "l2d_m1c_x"), stdout = TRUE, stderr = TRUE))
ok(!is.null(attr(r2, "status")) && any(grepl("STOP (L2D-M1 S4_fix): stage core does not take --interval bootstrap", r2, fixed = TRUE)), "the script: --stage core --interval bootstrap stops with the S4_fix message")
r3 <- suppressWarnings(system2(file.path(R.home("bin"), "Rscript"), c("--vanilla", shQuote(f5), "--fits", "x.tsv", "--stage", "pilot", "--interval", "bootstrap", "--label", "l2d_m1p_x"), stdout = TRUE, stderr = TRUE))
ok(!any(grepl("S4_fix", r3, fixed = TRUE)), "(control) the script: --stage pilot --interval bootstrap is not refused by the S4_fix rule")
ok(sum(grepl("L2D-M1 S4_fix", sc)) >= 1L && all(!grepl("\\\\\\s*$", sc[grepl("L2D-M1 S4_fix", sc)])), "the changed line is marked and does not end in a backslash")

cat(sprintf("\n%d passed, %d failed\n", n_ok, fails))
quit(status = if (fails) 1L else 0L)
