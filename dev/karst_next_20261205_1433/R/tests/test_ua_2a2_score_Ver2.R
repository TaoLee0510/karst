# test_ua_2a2_score_Ver2.R -- from R/tests/test_ua_2a2_score.R (sha256 54d4dd5b65a2e34743d4290f196a9ed94fe7b09d4de56e2d05f4671b55b19c78), by step 2A.9f (briefs/UA_2A.9f_fix.md). Changed: the files
# in force are sourced (b_lib, units, score _Ver2, zsheet _Ver2); the 50-draw line takes the numbers of bases (M1); F-d has no "open" state (F1); cases added for M1, M2, M5, S1, S5, R4, F2 and
# for the planted defects the audit (log/UA_2A.9c_audit.md) found uncaught. The original's header follows.
# test_ua_2a2_score.R -- line UA, step 2A.9 part B: the rules of the scorer on made-up tables worked out by hand (every outcome of spec 3.2, 3.3, 4 and 5.2, the unreadable cases, the default-rate
# rule, check 10.6 c), and the F-a rows of the hand example of D_UA_STAGE2A2_r4.md part 10. A new file. Made-up data only; no real record is read.
#
#   Rscript R/tests/test_ua_2a2_score_Ver2.R     R_LIBS: a karst library and an alfakR with predict_evo. One core. Under a minute.
#   KT_CODE  folder whose part B files are tested (default: the study)
# Exit 0 = every test passes.

this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
KT_STUDY <- normalizePath(file.path(dirname(this), "..", ".."))
KT_CODE <- Sys.getenv("KT_CODE", KT_STUDY)
suppressPackageStartupMessages(library(digest))
source(file.path(KT_STUDY, "R", "tests", "kn_ua_2a2_test_lib.R"))
Sys.setenv(KN_STUDY = KT_STUDY)
source(file.path(KT_STUDY, "R", "kn_guard.R"))
if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
source(kt_code_path("R/kn_ua_2a2_b_lib_Ver2.R"))
kub22_source(KT_STUDY)
for (f in c("R/kn_ua_2a2_units_Ver2.R", "R/kn_ua_2a2_score_Ver2.R")) sys.source(kt_code_path(f), globalenv())
ZS <- new.env(parent = globalenv()); sys.source(kt_code_path("R/kn_ua_2a2_zsheet_Ver2.R"), ZS)
NB <- 100L

# ---- a made-up frame ---------------------------------------------------------------------------------------------------------------------------

SETS <- KUB22$sets
frac <- function(x) x %% 1
# The units of one set: `nb` bases, `per` data sets each, the three days. u, v: irregular numbers, the same for every arm (common noise).
units_of <- function(set, nb = 8L, per = 3L) {
  g <- expand.grid(horizon = KUB22$days, j = seq_len(per), b = seq_len(nb))
  g$set <- set; g$base <- sprintf("%s_b%d", set, g$b); g$dataset_id <- sprintf("%s_b%d_d%d", set, g$b, g$j)
  k <- match(g$dataset_id, unique(g$dataset_id)) + 100L * match(set, SETS)
  g$u <- frac(k * 0.6180339887 + g$horizon * 0.0137) - 0.5
  g$v <- frac(k * 0.4142135624 + g$horizon * 0.7320508) + 0.1 * frac(k * 0.2360679)
  g
}
# One arm: `shift` (number or function of the base number) added to the common score; own / all: the distance of the forecast as a function of the true distance v (and the unit); major: per-major
# error; sign of the true-own distance for reading I.
arm_rows <- function(z, engine, arm, shift = 0, own = function(v, z) v, all = function(v, z) v, still = function(v, z) -v, major = 0.10, fit = "true", own_true = function(v, z) v, day_shift = NULL) {
  s <- if (is.function(shift)) shift(z$b) else rep(shift, nrow(z))
  if (!is.null(day_shift)) s <- s + day_shift(z$horizon)
  if (is.function(major)) major <- major(z)
  data.frame(dataset_id = z$dataset_id, set = z$set, base = z$base, design_id = sprintf("T2-i%d-d1", 1L + z$b %% 3L), condition_id = "c1", generator = "made_up",
             rate_id = sprintf("lit%d", 1L + z$b %% 2L), horizon = z$horizon, arm = arm, engine = engine, fit = fit, scored = TRUE, status = "ok", ls = z$u + s,
             per_major = major, start_share = 1, lost = if (engine == "det") 0.001 else NA_real_, n_live = NA_integer_, n_draw = NA_integer_, fm_ok = TRUE,
             d_true = z$v, d_all = all(z$v, z), d_own = own(z$v, z), d_still = still(z$v, z), d_true_own = own_true(z$v, z), d_error = NA_character_, d_score = z$u^2 + s, n_major = 2L, truth_valid = TRUE, valid = TRUE,
             uid = paste(z$dataset_id, z$horizon, sep = "\r"), s_base = z$v, s_pred0 = all(z$v, z), stringsAsFactors = FALSE)
}
# A frame: every set of `sets`, every engine, every arm of `arms` (a named list of argument lists for arm_rows).
frame_of <- function(arms, engines = c("abm5", "det"), sets = SETS, nb = 8L, per = 3L) {
  do.call(rbind, lapply(sets, function(s) {
    z <- units_of(s, nb, per)
    do.call(rbind, lapply(engines, function(e) do.call(rbind, lapply(names(arms), function(a) do.call(arm_rows, c(list(z = z, engine = e, arm = a), arms[[a]]))))))
  }))
}
# T - K0 = gap, so gamma = T - b is positive against K0 when gap > 0.
refs <- function(gap = 1) list(K0 = list(shift = 0), N = list(shift = -0.5), T = list(shift = gap))
noisy <- function(v, z) frac(v * 7.3 + z$b * 0.11)

# ---- the rules of the words --------------------------------------------------------------------------------------------------------------------

kt_block("step-up, trigger words, rung Z, draws arm", {
  kt_ok("step-up: better on one main set and ahead on the other", kub22_step_up(c("better", "ahead")) && kub22_step_up(c("better", "better")) && !kub22_step_up(c("ahead", "ahead")) &&
          !kub22_step_up(c("better", "no difference")) && !kub22_step_up(c("better", "not read")) && !kub22_step_up(c("better", "worse")))
  kt_ok("trigger words: better on one, neither worse nor behind, a set not read does not hold", kub22_trigger_words(c("better", "no difference")) && kub22_trigger_words(c("not decided", "better")) &&
          !kub22_trigger_words(c("better", "worse")) && !kub22_trigger_words(c("better", "behind")) && !kub22_trigger_words(c("better", "not read")) && !kub22_trigger_words(c("ahead", "ahead")))
  a <- kub22_rung_z("K0m", c("better", "ahead"), "holds", TRUE); b <- kub22_rung_z("K0m", c("better", "ahead"), "holds", FALSE); c_ <- kub22_rung_z("K0m", c("ahead", "ahead"), "holds", TRUE)
  d <- kub22_rung_z("F1b-m", c("better", "ahead"), "broken", TRUE); e <- kub22_rung_z("F1b-m", c("better", "ahead"), "unreadable", TRUE)
  kt_ok("rung Z: moves up", a$moved && a$X_star == "K0m-z" && a$why == "moves up")
  kt_ok("rung Z: not read by the sheet", !b$moved && b$X_star == "K0m" && grepl("not read: no effect", b$why))
  kt_ok("rung Z: words do not hold", !c_$moved && grepl("step-up words", c_$why))
  kt_ok("rung Z: a broken guardrail", !d$moved && d$X_star == "F1b-m" && grepl("broken", d$why))
  kt_ok("rung Z: a guardrail that cannot be read", !e$moved && grepl("cannot be read", e$why))
  kt_ok("the draws arm is -p on X and -zp on X-z", kub22_draws_arm("K0m", "K0m") == "K0m-p" && kub22_draws_arm("K0m", "K0m-z") == "K0m-zp" && kub22_draws_arm("F1b-m", "F1b-m-z") == "F1b-m-zp")
})

kt_block("V3, the 50-draw line, the trigger, F-d at the default rate", {
  ab <- function(lo, hi) data.frame(set = KUB22$main_sets, D = (lo + hi) / 2, lo = lo, hi = hi)
  dt <- function(D) data.frame(set = KUB22$main_sets, D = D, lo = D - 1, hi = D + 1)
  kt_ok("V3: same sign where the ABM interval leaves 0 out", kub22_v3(ab(c(0.1, -0.1), c(0.3, 0.1)), dt(c(0.2, -5)))$verdict == "passed")
  kt_ok("V3: the other sign fails", kub22_v3(ab(c(0.1, -0.1), c(0.3, 0.1)), dt(c(-0.2, 0)))$verdict == "failed" && kub22_v3(ab(c(-0.3, 0.1), c(-0.1, 0.3)), dt(c(-0.2, -0.1)))$verdict == "failed")
  kt_ok("V3: no DET value is not read", kub22_v3(ab(c(0.1, 0.1), c(0.3, 0.3)), dt(c(NA, 0.2)))$verdict == "not read")
  kt_ok("V3 (M2): no interval on a main set is not read, though the other set agrees", kub22_v3(ab(c(NA, 0.1), c(NA, 0.3)), dt(c(1, 0.2)))$verdict == "not read" && kub22_v3(ab(c(0.1, NA), c(0.3, NA)), dt(c(0.2, 1)))$verdict == "not read")
  kt_ok("V3 (M2): the other sign keeps precedence over no interval", kub22_v3(ab(c(NA, 0.1), c(NA, 0.3)), dt(c(1, -0.2)))$verdict == "failed")
  kt_ok("V3: every interval holds 0, the earlier V3 stands", grepl("stands", kub22_v3(ab(c(-0.1, -0.1), c(0.1, 0.1)), dt(c(-1, 1)))$verdict))
  six <- c(6L, 6L)
  kt_ok("50-draw line: at most 0.005 on each main set", kub22_line50(c(0.005, -0.005), six) == "holds" && kub22_line50(c(0.0050001, 0), six) == "fails" && kub22_line50(c(0, -0.006), six) == "fails")
  kt_ok("50-draw line (M1): without a value or under 6 bases on a main set it is not read", kub22_line50(c(0, NA), six) == "not read" && kub22_line50(c(0, 0), c(8L, 5L)) == "not read" &&
          kub22_line50(c(0.02, 0), c(5L, 8L)) == "not read" && kub22_line50(c(0, 0), c(8L, 0L)) == "not read")
  kt_ok("trigger (M1): a line that cannot be read", kub22_trigger("not read", "passed", c("better", "no difference")) == "not read: the 50-draw line cannot be read (Tao decides)" &&
          kub22_trigger("not read", "failed", c("better", "no difference")) == "not read: V3 (Tao decides)")
  w <- c("better", "no difference")
  kt_ok("trigger: yes", kub22_trigger("holds", "passed", w) == "yes")
  kt_ok("trigger: no", kub22_trigger("holds", "passed", c("ahead", "ahead")) == "no" && kub22_trigger("holds", "no interval leaves out 0: V3 of 2A-1 stands", w) == "yes")
  kt_ok("trigger: not read, the 50-draw line fails", kub22_trigger("fails", "passed", w) == "not read: the 50-draw line fails")
  kt_ok("trigger: not read, V3", kub22_trigger("holds", "failed", w) == "not read: V3 (Tao decides)" && kub22_trigger("holds", "not read", w) == "not read: V3 (Tao decides)")
  r <- function(word, gamma, hi = 1) data.frame(word = word, gamma = gamma, hi = hi)
  kt_ok("F-d: neither worse nor behind holds", kub22_fd_default(rbind(r("ahead", 1), r("no difference", 1))) == "holds" && kub22_fd_default(rbind(r("not decided", 1), r("better", 1))) == "holds")
  kt_ok("F-d: worse or behind is broken", kub22_fd_default(rbind(r("better", 1), r("behind", 1))) == "broken" && kub22_fd_default(rbind(r("worse", 1), r("ahead", 1))) == "broken")
  kt_ok("F-d: not read is unreadable", kub22_fd_default(rbind(r("not read", 1), r("ahead", 1))) == "unreadable")
  kt_ok("F-d without a true-landscape forecast: broken only if the interval is wholly below 0", kub22_fd_default(rbind(r("behind", NA, -0.1), r("ahead", NA, 0.5))) == "broken" &&
          kub22_fd_default(rbind(r("behind", NA, 0.001), r("not decided", NA, 0.5))) == "holds" && kub22_fd_default(rbind(r("not read", NA, NA), r("ahead", NA, 0.5))) == "unreadable")
})

kt_block("5.2: every state", {
  p <- function(est, lo, hi, status = "ok") data.frame(estimate = est, lo = lo, hi = hi, status = status)
  s <- function(a, b) kub22_state52(a, b)
  x <- s(p(0.4, 0.1, 0.7), p(0.0, -0.2, 0.2)); kt_ok("5.2: holds", x$state == "holds" && x$part1 == "met" && x$part2 == "not broken" && x$hangs == "-")
  x <- s(p(0.1, -0.05, 0.3), p(0.0, -0.2, 0.2)); kt_ok("5.2: part 1 not met is broken", x$state == "broken" && x$part1 == "not met")
  x <- s(p(0.4, 0.1, 0.7), p(-0.2, -0.4, -0.02)); kt_ok("5.2: part 2 broken: upper end below 0 and point below -0.03", x$state == "broken" && x$part2 == "broken")
  kt_ok("5.2: part 2 is not broken by the point alone, nor by the interval alone", s(p(0.4, 0.1, 0.7), p(-0.2, -0.4, 0.02))$state == "holds" && s(p(0.4, 0.1, 0.7), p(-0.02, -0.03, -0.015))$state == "holds")
  x <- s(p(NA, NA, NA, "not read"), p(0.0, -0.2, 0.2)); kt_ok("5.2: cannot be read, not called broken", x$state == "cannot be read" && x$part1 == "cannot be read")
  kt_ok("5.2: part 2 unreadable alone", s(p(0.4, 0.1, 0.7), p(NA, NA, NA, "not read"))$state == "cannot be read")
  kt_ok("5.2: an interval end within 0.01 of 0 is marked", s(p(0.2, 0.01, 0.4), p(0, -0.2, 0.2))$hangs == "hangs on the resampling" && s(p(0.4, 0.1, 0.7), p(-0.1, -0.2, -0.005))$hangs == "hangs on the resampling" &&
          s(p(0.4, 0.011, 0.7), p(0, -0.2, 0.2))$hangs == "-")
})

# ---- comparisons on the log score ---------------------------------------------------------------------------------------------------------------

kt_block("log score: every word, the units, the keys", {
  shifts <- c(better = 0.3, small = 0.05, zero = 0, worse = -0.3)
  W <- frame_of(c(refs(1), lapply(stats::setNames(shifts, paste0("A_", names(shifts))), function(s) list(shift = s))), engines = "abm5", sets = SETS[1L])
  g <- function(a, W_ = W) kub22_compare(W_, SETS[1L], "abm5", a, "K0", NB)
  x <- g("A_better")
  kt_ok("compare: D is the median over bases, the interval the same for a constant shift, gamma = T - K0", kt_close(c(x$D, x$lo, x$hi, x$gamma), c(0.3, 0.3, 0.3, 1), 1e-12) && x$n_base == 8L && x$n_units == 72L)
  kt_ok("compare: better, no difference, worse", x$word == "better" && g("A_small")$word == "no difference" && g("A_worse")$word == "worse" && g("A_zero")$word == "no difference")
  W0 <- frame_of(c(refs(0), lapply(stats::setNames(shifts, paste0("A_", names(shifts))), function(s) list(shift = s))), engines = "abm5", sets = SETS[1L])
  kt_ok("compare: ahead, behind, not decided where the reference gap is not above 0", g("A_small", W0)$word == "ahead" && g("A_worse", W0)$word == "behind" && g("A_zero", W0)$word == "not decided")
  Wf <- frame_of(c(refs(1), list(A = list(shift = 0.3))), engines = "abm5", sets = SETS[1L], nb = 5L)
  x <- kub22_compare(Wf, SETS[1L], "abm5", "A", "K0", NB)
  kt_ok("compare: 5 bases are not read and have no interval", x$word == "not read" && x$n_base == 5L && is.na(x$lo) && is.na(x$hi))
  # hand: the base shift is b / 10, so D = median(1..8)/10 = 0.45
  Wb <- frame_of(c(refs(1), list(A = list(shift = function(b) b / 10))), engines = "abm5", sets = SETS[1L])
  x <- kub22_compare(Wb, SETS[1L], "abm5", "A", "K0", NB)
  kt_ok("compare: median of the base means", kt_close(x$D, 0.45, 1e-12) && x$lo < x$D && x$hi > x$D)
  # one unit without a score of N, one with an invalid truth, one without a finite score of A: left out of both sides
  Wm <- Wb
  k <- which(Wm$arm == "N" & Wm$b_marker %||% TRUE)[1L]
  k1 <- which(Wm$arm == "N")[1L]; Wm$ls[k1] <- NA
  k2 <- which(Wm$arm == "A")[5L]; Wm$ls[k2] <- NA
  Wm$valid[Wm$uid == Wm$uid[10L]] <- FALSE
  y <- kub22_common(Wm, SETS[1L], "abm5", c("A", "K0", "N", "T"))
  kt_ok("units of a comparison: valid truth and a finite score of A, B, K0, N, T", nrow(y$A) == 69L && all(vapply(y, function(t) identical(t$uid, y$A$uid), NA)))
  kt_ok("compare: a unit of the two arms that N lacks is left out", kub22_compare(Wm, SETS[1L], "abm5", "A", "K0", NB)$n_units == 69L)
  kt_ok("keys: 2A-1's numbers keep the old key, the others the new one", kub22_key("s", "abm5", "K0m", "K0") == "UA|2A|s|abm5|K0m-K0" && kub22_key("s", "det", "K0m-z", "K0m") == "UA|2A2|s|det|K0m-z-K0m" &&
          kub22_key("s", "abm20", "K0m", "K0") == "UA|2A2|s|abm20|K0m-K0" && kub22_new_key("s", "abm5", "K0m", "K0") == "UA|2A2|s|abm5|K0m-K0")
  x <- kub22_compare(W, SETS[1L], "abm5", "A_better", "K0", NB, keep = function(t) t$horizon == 11, tag = "|day11")
  kt_ok("compare: a day", x$n_units == 24L && x$n_base == 8L && kt_close(x$D, 0.3, 1e-12))
  m <- kub22_med(rep(c("a", "b", "c", "d", "e"), 2L), c(1:5, 3:7) / 1, "k", NB)
  kt_ok("median over bases: 5 bases have no interval", m$value == 4 && m$n_base == 5L && is.na(m$lo))
})

# ---- the signals ------------------------------------------------------------------------------------------------------------------------------

kt_block("the selection signal", {
  W <- frame_of(c(refs(1), list(A = list(own = function(v, z) v, all = function(v, z) v), B = list(own = function(v, z) -v, all = function(v, z) -v),
                                C = list(own = function(v, z) rep(0.5, length(v))))), engines = "abm5", sets = SETS[1L])
  s <- SETS[1L]
  o <- kub22_own_diff(W, s, "abm5", "A", "B", NB)
  kt_ok("own start: rho 1 minus rho -1 is 2, with the interval", kt_close(c(o$estimate, o$lo, o$hi), c(2, 2, 2), 1e-12) && o$status == "ok" && o$n_base == 8L && o$n_units == 72L)
  o <- kub22_own_diff(W, s, "abm5", "C", "B", NB)
  kt_ok("own start: a constant predicted distance has signal 0", kt_close(o$estimate, 1, 1e-12) && o$status == "ok")
  Wc <- W; Wc$d_true <- 0.3
  kt_ok("own start: a constant true distance cannot be read", kub22_own_diff(Wc, s, "abm5", "A", "B", NB)$status == "not read")
  Wf <- frame_of(c(refs(1), list(A = list(), B = list())), engines = "abm5", sets = s, nb = 8L, per = 2L)
  kt_ok("own start: fewer than 20 units on a day cannot be read", kub22_own_diff(Wf, s, "abm5", "A", "B", NB)$status == "not read")
  Wf <- frame_of(c(refs(1), list(A = list(), B = list())), engines = "abm5", sets = s, nb = 5L, per = 5L)
  kt_ok("own start: fewer than 6 bases cannot be read", kub22_own_diff(Wf, s, "abm5", "A", "B", NB)$status == "not read")
  f <- kub22_fig2d(W, s, "abm5", "A", "B", NB, stored = FALSE)$row
  kt_ok("from all starting cells: the statistic of fm_stat_rho", f$status == "ok" && kt_close(c(f$estimate, f$ci_low, f$ci_high), c(2, 2, 2), 1e-12) && f$n_base == 8L)
  W2 <- W; W2$s_base <- -W$d_true; W2$s_pred0 <- W$d_all                 # a stored base that differs from d_true: it is the one that counts
  f <- kub22_fig2d(W2, s, "abm5", "A", "B", NB, stored = TRUE)$row
  kt_ok("from all starting cells on the stored distances", kt_close(f$estimate, -2, 1e-12) && f$distances == "stored")
  # D and I of an arm: d_all = v (rho 1), d_still = -v (rho -1) gives D = 2; N has d_all = -v, the arm from its own start d_own = v gives I = 2
  Wd <- frame_of(list(K0 = list(), N = list(all = function(v, z) -v), T = list(), A = list()), engines = "abm5", sets = s)
  x <- kub22_d_i(Wd, s, "abm5", "A", c("K0", "N", "T"), NB)
  kt_ok("D and I", nrow(x) == 2L && kt_close(x$estimate, c(2, 2), 1e-12) && all(x$lo > 0) && all(x$status == "ok"))
  Wd <- frame_of(list(K0 = list(), N = list(), T = list(), A = list(own = function(v, z) -v)), engines = "abm5", sets = s)
  x <- kub22_d_i(Wd, s, "abm5", "A", c("K0", "N", "T"), NB)
  kt_ok("I below 0 does not hold", x$estimate[x$reading == "I"] < 0 && x$hi[x$reading == "I"] < 0)
  # 5.2 on the frame: a forecast as good as the truth holds, one that is noise is broken against neutral of the truth
  W52 <- frame_of(list(K0 = list(), N = list(own = noisy), T = list(), C1 = list(), C2 = list(own = function(v, z) -v)), engines = "abm5", sets = s)
  x <- kub22_rule52(W52, s, "abm5", c("C1", "C2"), NB)
  kt_ok("5.2: a configuration that holds and one that is broken", x$state[x$C == "C1"] == "holds" && x$state[x$C == "C2"] == "broken" && all(x$n_units == 72L) && x$minus_K0[x$C == "C1"] == 0)
  x <- kub22_rule52(W52[W52$arm != "C2", ], s, "abm5", c("C1", "C2"), NB)
  kt_ok("5.2: one configuration alone", nrow(x) == 1L && x$C == "C1" && x$state == "holds")
})

kt_block("reading I from the own start of the truth; D and I on their units", {
  s <- SETS[1L]
  # d_true_own = -v (unlike d_true = v), d_own of A = v, N from all starting cells = -v: I = rho(-v, v) - rho(v, -v) = -1 + 1 = 0
  W <- frame_of(list(K0 = list(), N = list(all = function(v, z) -v), T = list(), A = list(own = function(v, z) v, own_true = function(v, z) -v)), engines = "abm5", sets = s)
  x <- kub22_d_i(W, s, "abm5", "A", c("K0", "N", "T"), NB)
  kt_ok("I uses the truth seen from the own start", kt_close(x$estimate[x$reading == "I"], 0, 1e-12) && x$status[x$reading == "I"] == "ok")
  # M5: a unit that only a configuration lacks stays in the rows of X; a unit that one X lacks leaves both
  W <- frame_of(c(refs(1), list(K0m = list(), `F1b-m` = list(), `K0m-z` = list())), engines = "abm5", sets = s)
  W$ls[which(W$arm == "K0m-z")[1L]] <- NA
  R <- kub22_readings(W, "K0m-z", NB)
  d <- R$di[R$di$reading == "D", ]
  kt_ok("M5: D and I of X on the units of both X, of a configuration on the units of 5.2", identical(d$arm, c("K0m-z", "K0m", "F1b-m")) && identical(d$units, c("C", "X", "X")) && identical(d$n_units, c(71L, 72L, 72L)))
  W$ls[which(W$arm == "F1b-m")[2L]] <- NA
  R <- kub22_readings(W, c("K0m-z", "F1b-m"), NB)
  d <- R$di[R$di$reading == "I", ]
  kt_ok("M5: an X that is a configuration has a row on each", identical(paste(d$arm, d$units), c("K0m-z C", "F1b-m C", "K0m X", "F1b-m X")) && identical(d$n_units, c(70L, 70L, 71L, 71L)))
  kt_ok("F2: the table of the rule of 5.2 says it is a proposal", nrow(R$guard52) > 0L && all(R$guard52$note == "proposal for G2A2, rules nothing in stage 2A-2"))
})

kt_block("the signal: resamples of whole bases and the least data", {
  u <- units_of(SETS[1L])
  u <- data.frame(base_id = u$base, horizon = u$horizon, b1 = u$v, p1 = noisy(u$v, u), stringsAsFactors = FALSE)
  r <- kub22_rho(u, "test|interval", 200L)
  # the same resamples, worked out here: a base drawn twice gives its units twice
  bi <- fm_boot_indices(u$base_id, "test|interval", 200L)
  by_day <- function(i) mean(vapply(KUB22$days, function(h) { j <- i[u$horizon[i] == h]; stats::cor(u$b1[j], u$p1[j], method = "spearman") }, 0))
  boot <- vapply(seq_len(200L), function(k) by_day(unlist(lapply(bi$base[bi$idx[k, ]], function(b) which(u$base_id == b)))), 0)
  kt_ok("signal: the interval is the one of the resamples with repeated bases", kt_close(c(r$lo, r$hi), unname(stats::quantile(boot, c(0.025, 0.975))), 1e-12) && kt_close(r$estimate, by_day(seq_len(nrow(u))), 1e-12) && r$hi > r$lo)
  v <- u[-which(u$horizon == KUB22$days[1L])[1:5], ]
  kt_ok("signal: 19 units on one day and 24 on the others is not read", sum(v$horizon == KUB22$days[1L]) == 19L && length(unique(v$base_id)) == 8L && kub22_rho(v, "k", NB)$status == "not read")
  v <- u[-which(u$horizon == KUB22$days[1L])[1:4], ]
  kt_ok("signal: 20 units on that day is read", kub22_rho(v, "k", NB)$status == "ok")
})

kt_block("per-major error, days, scatter of the 50 draws", {
  s <- SETS[1L]
  W <- frame_of(c(refs(1), list(A = list(major = function(z) ifelse(z$b == 1L, 10, 0.1)))), engines = "abm5", sets = s)
  pm <- kub22_major_pair(W, s, "abm5", "A", "K0")
  kt_ok("per-major error: median over the bases, one base far off does not move it", kt_close(c(pm$a, pm$b), c(0.1, 0.1), 1e-12) && pm$n_base == 8L)
  W <- frame_of(c(refs(1), list(A = list(day_shift = function(h) h / 1000))), engines = "abm5", sets = s)
  x <- kub22_tables_of(W, NB, ka4s_new_cache())$ua_diff_by_day
  x <- x[x$arm == "A" & x$ref == "K0", ]
  kt_ok("by day: each row holds the units of its day alone", identical(as.numeric(x$horizon), as.numeric(KUB22$days)) && kt_close(x$D, KUB22$days / 1000, 1e-12) && all(x$n_units == 24L))
  W <- frame_of(c(refs(1), list(`K0m-p` = list(), `K0m-p50` = list(shift = function(b) b / 1000))), engines = "det", sets = s, per = 1L)
  recs <- list(list(dataset_id = "d", pilot_set = s, base_seed = "b", state = data.frame(arm = "K0m-p", engine = "det", share_le0 = NA_real_)))
  x <- kub22_draws_table(W, recs, NB, ka4s_new_cache())
  kt_ok("50 against 20 draws: the middle and the 90% point of the absolute differences over data sets", x$n_data_sets == 8L && kt_close(c(x$abs_median, x$abs_p90), c(0.0045, 0.0073), 1e-12))
})

kt_block("K_h: the key of 2A-1, the units, the rule of 2 karyotypes", {
  s <- SETS[1L]
  W <- frame_of(c(refs(1), list(K0m = list())), engines = c("abm5", "det"), sets = s)
  # one unit that K0m lacks on abm5 and has on det
  out1 <- which(W$arm == "K0m" & W$engine == "abm5")[1L]; W$ls[out1] <- NA
  ids <- unique(W$dataset_id)
  mk <- function(one = NULL) lapply(ids, function(d) {
    y <- W[W$dataset_id == d & W$arm == "K0m" & W$engine == "det", ]
    kh <- do.call(rbind, lapply(c("K0", "K0m"), function(a) data.frame(arm = a, horizon = y$horizon, version = "map", nodes = "all", n_S = 10, C = 1, Kh = y$horizon + as.numeric(y$base == y$base[1L]) + seq_along(y$horizon) / 7,
                                                                       Kh_eq = 1, n_nofinite = 0, stringsAsFactors = FALSE)))
    kh$Kh <- kh$Kh + match(d, ids) %% 5L / 3
    if (!is.null(one) && d == ids[2L]) kh$n_S[kh$arm == one & kh$horizon == KUB22$days[1L]] <- 1
    list(dataset_id = d, pilot_set = s, base_seed = W$base[W$dataset_id == d][1L], design_id = W$design_id[W$dataset_id == d][1L], kh = kh)
  })
  recs <- mk()
  x <- kub22_kh_table(recs, W, NB)
  a <- x[x$arm == "K0m" & x$reading == paste0("day", KUB22$days[1L]), ]
  kt_ok("K_h: the units of the arm's comparison with K0 on abm5, not of every engine", a$n_units == 23L && x$n_units[x$arm == "K0m" & x$reading == paste0("day", KUB22$days[2L])] == 24L)
  y <- do.call(rbind, lapply(recs, function(r) cbind(dataset_id = r$dataset_id, base = as.character(r$base_seed), r$kh)))
  y <- y[y$arm == "K0m" & y$horizon == KUB22$days[1L] & paste(y$dataset_id, y$horizon) != paste(W$dataset_id[out1], W$horizon[out1]), ]
  w <- kub22_med(y$base, y$Kh, paste("UA|2A|Kh", s, "K0m", paste0("day", KUB22$days[1L]), "map", "all", sep = "|"), NB)
  kt_ok("K_h: an arm of 2A-1 keeps its key", kt_close(c(a$Kh, a$Kh_lo, a$Kh_hi), c(w$value, w$lo, w$hi), 1e-12) && w$hi > w$lo)
  x <- kub22_kh_table(mk("K0m"), W, NB)
  d1 <- paste0("day", KUB22$days[1L])
  kt_ok("K_h: a unit with 1 karyotype is left out and counted", x$n_units_few[x$arm == "K0m" & x$reading == d1] == 1L && x$n_units_few[x$arm == "K0" & x$reading == d1] == 0L)
  x <- kub22_kh_table(mk("K0"), W, NB)
  kt_ok("K_h: 1 karyotype in K0's row takes the unit from every arm", x$n_units_few[x$arm == "K0m" & x$reading == d1] == 1L && x$n_units_few[x$arm == "K0" & x$reading == d1] == 1L)
})

# ---- F-a ---------------------------------------------------------------------------------------------------------------------------------------

fa_rows <- function(set, arm, f, branch = 1L, nb = 8L, per = 2L, distances = 0:2) {
  g <- expand.grid(distance = distances, j = seq_len(per), b = seq_len(nb))
  data.frame(dataset_id = sprintf("%s_b%d_d%d", set, g$b, g$j), set = set, base = sprintf("%s_b%d", set, g$b), branch = branch, arm = arm, nodes = "all", distance = g$distance,
             rmse = f(g), stringsAsFactors = FALSE)
}
kt_block("F-a: the ratio of the errors", {
  s <- SETS[1L]
  # the two data sets of a base differ: the ratio of the means per base (1 + 0.01 b 5/3), not the mean of the data sets' ratios (1 + 0.015 b)
  fa <- rbind(fa_rows(s, "K0m", function(g) 0.1 * g$b * g$j), fa_rows(s, "K0m-z", function(g) 0.1 * g$b * g$j * (1 + 0.01 * g$b * g$j)))
  r <- kub22_fa_ratio(fa, s, "K0m-z", "K0m", 1L)
  kt_ok("F-a ratio: mean per base, median over bases", kt_close(r$ratio, 1.075, 1e-12) && r$n_base == 8L && r$n_data_sets == 16L && r$n_left == 0L)
  fa$rmse[fa$arm == "K0m-z" & fa$dataset_id == sprintf("%s_b1_d1", s)] <- NA
  r <- kub22_fa_ratio(fa, s, "K0m-z", "K0m", 1L)
  kt_ok("F-a: a data set without a value leaves both sides and is counted", r$n_data_sets == 15L && r$n_left == 1L)
})

kt_block("F-a: the hand example", {
  tab <- kt22_hand_table()
  b <- kt22_hand_bundle()
  tr <- data.frame(karyotype = unname(KT22_KEYS[c("A", "B", "C", "D", "E")]), distance = c(0L, 1L, 1L, 2L, 0L), count_t0 = c(40, 10, 30, 0, 20), count_t1 = c(50, 30, 20, 0, 25),
                   in_benchmark = TRUE, rate = c(0, 0.10, -0.15, 0.25, 0.05), stringsAsFactors = FALSE)
  rules <- km_rules; rules$min_nodes <- 1L
  r <- kub22_fa(b, tr, rules)
  ok <- TRUE; n <- 0L
  for (br in 1:2) for (a in c("X", "X-z", "X-z.c1", "X-z.c4", "X-z.sm", "X-z.tier")) {
    base <- names(KUA22$branch_of)[KUA22$branch_of == br]
    arm <- paste0(base, sub("^X", "", a))
    want <- kt22_rows(tab, br, a, "rmse", as.character(0:2)); got <- r$rmse[r$branch == br & r$arm == arm & r$nodes == "all"]
    ok <- ok && kt_close(got, want, 1e-12); n <- n + 3L
    if (a != "X") {
      rat <- kt22_rows(tab, br, a, "ratio", as.character(0:2)); x <- r$rmse[r$branch == br & r$arm == base & r$nodes == "all"]
      has <- !is.na(rat)
      ok <- ok && any(has) && kt_close((got / x)[has], rat[has], 1e-12) && all(x[!has] == 0)
    }
  }
  kt_ok("F-a: the errors and ratios of both branches and every setting are the hand example's", ok && n == 36L)
  kt_ok("F-a: branch 1 does not count the karyotype off its map", r$n_nodes[r$branch == 1L & r$arm == "K0m" & r$distance == 0L] == 1L && r$n_nodes[r$branch == 2L & r$arm == "F1b-m" & r$distance == 0L & r$nodes == "all"] == 2L)
  kt_ok("F-a: branch 2 shows the added node apart", r$n_nodes[r$branch == 2L & r$arm == "F1b-m" & r$distance == 0L & r$nodes == "added"] == 1L && !any(r$nodes == "added" & r$branch == 1L))
  z <- b; z$nodes$mean_model <- 1; z$nodes$v <- 0.8
  kt_stops("F-a: X-z equal to the all-zero prediction stops", kub22_fa(z, tr, rules), "all-zero prediction")
  r5 <- kub22_fa(b, tr)
  kt_ok("F-a: a distance with fewer than 5 nodes has no value", all(is.na(r5$rmse)) && any(r5$n_nodes > 0))
})

# ---- guardrails --------------------------------------------------------------------------------------------------------------------------------

fa_good <- function(arms = c("K0m", "K0m-z")) do.call(rbind, lapply(KUB22$main_sets, function(s) do.call(rbind, lapply(arms, function(a) fa_rows(s, a, function(g) rep(0.1, nrow(g)))))))
gframe <- function(new = list(), ref = list(), sets = SETS, nb = 8L, engines = "abm5") {
  frame_of(c(list(K0 = list(), N = list(shift = -0.5, own = noisy, all = noisy), T = list(shift = 1), K0m = ref, `K0m-z` = new)), engines = engines, sets = sets, nb = nb)
}
kt_block("guardrails of a step, both readings", {
  run <- function(W, fa = fa_good(), reading = "own", new = "K0m-z", ref = "K0m", rung = "Z")
    kub22_guardrails(list(W = W, fa = fa, n_boot = NB, cache = ka4s_new_cache()), new, ref, "abm5", reading, rung, "K0m")
  G <- run(gframe(new = list(shift = 0.3)))
  kt_ok("guardrails: all hold", all(G$state == "holds") && kub22_guard_state(G)$state == "holds")
  kt_ok("guardrails own: F-a 6, F-b 2, F-c 3 per main set, F-d 4", sum(grepl("^F-a", G$id)) == 6L && sum(G$id == "F-b log score") == 2L && sum(grepl("^F-c", G$id)) == 6L && sum(grepl("^F-d", G$id)) == 4L &&
          setequal(G$set[G$id == "F-b log score"], KUB22$bg_sets) && setequal(G$set[grepl("^F-c", G$id)], KUB22$main_sets))
  one <- function(G) { b <- G[G$state == "broken", ]; unique(paste(b$id, b$set)) }
  fa <- fa_good(); fa$rmse[fa$set == SETS[2L] & fa$arm == "K0m-z" & fa$distance == 2L] <- 0.103
  G <- run(gframe(), fa)
  kt_ok("F-a: broken above 1.02 on one set and distance", identical(one(G), paste("F-a error of the map, distance 2", SETS[2L])))
  fa$rmse[fa$set == SETS[2L] & fa$arm == "K0m-z" & fa$distance == 2L] <- 0.102
  kt_ok("F-a: 1.02 holds", all(run(gframe(), fa)$state == "holds"))
  G <- run(gframe(new = list(shift = -0.03)))
  kt_ok("F-b: the lower end below -0.02 on both control sets", setequal(one(G), paste("F-b log score", KUB22$bg_sets)) && all(abs(G$value[G$id == "F-b log score"] + 0.03) < 1e-12))
  kt_ok("F-b: -0.019 holds", all(run(gframe(new = list(shift = -0.019)))$state == "holds"))
  G <- run(gframe(new = list(own = function(v, z) -v)))
  kt_ok("F-c: the signal from the own start falls", setequal(one(G), paste("F-c signal from the own start", KUB22$main_sets)))
  G <- run(gframe(new = list(all = function(v, z) -v)))
  kt_ok("F-c: the signal from all starting cells falls", setequal(one(G), paste("F-c signal from all starting cells", KUB22$main_sets)))
  G <- run(gframe(new = list(major = 0.106)))
  kt_ok("F-c: per-major error above 1.05 times the current", setequal(one(G), paste("F-c per-major error", KUB22$main_sets)))
  kt_ok("F-c: 1.049 holds", all(run(gframe(new = list(major = 0.1049)))$state == "holds"))
  W <- gframe(); k <- which(W$arm == "K0m-z" & W$set == SETS[3L]); W$ls[k[1:4]] <- NA
  G <- run(W)
  kt_ok("F-d: more than 5% of the valid units missing", identical(one(G), paste("F-d missing units and fm_check_run", SETS[3L])))
  W <- gframe(); k <- which(W$arm == "K0m-z" & W$set == SETS[4L]); W$fm_ok[k[1L]] <- FALSE
  kt_ok("F-d: a record that fails fm_check_run", identical(one(run(W)), paste("F-d missing units and fm_check_run", SETS[4L])))
  W <- gframe(nb = 5L); G <- run(W, do.call(rbind, lapply(KUB22$main_sets, function(s) rbind(fa_rows(s, "K0m", function(g) rep(0.1, nrow(g)), nb = 5L), fa_rows(s, "K0m-z", function(g) rep(0.1, nrow(g)), nb = 5L)))))
  kt_ok("guardrails: under 6 bases F-a, F-b, F-c cannot be read", all(G$state[!grepl("^F-d", G$id)] == "unreadable") && kub22_guard_state(G)$state == "unreadable" && all(G$state[grepl("^F-d", G$id)] == "holds"))
  G <- run(gframe(new = list(shift = 0.3)), reading = "r3", rung = "Z")
  kt_ok("guardrails r3: against K0, above neutral, from all starting cells", all(G$ref[!grepl("^F-a", G$id)] == "K0") && all(G$ref[grepl("^F-a", G$id)] == "K0m") && sum(G$id == "F-c Fig. 2d above N") == 2L && sum(G$id == "F-c Fig. 2d against K0") == 2L && !any(grepl("own start", G$id)) && all(G$state == "holds"))
  kt_ok("guardrails r3: compared with K0, not with the current arm", all(run(gframe(new = list(shift = 0.3), ref = list(shift = 5)), reading = "r3")$state == "holds") &&
          any(run(gframe(new = list(shift = 0.3), ref = list(shift = 5)), reading = "own")$state == "broken"))
  G <- run(gframe(new = list(all = function(v, z) noisy(v, z))), reading = "r3")
  kt_ok("r3: a signal not above neutral is broken", "F-c Fig. 2d above N" %in% G$id[G$state == "broken"])
  five <- function(v, z) ifelse(z$b <= 5L, v, -v)
  W <- frame_of(list(K0 = list(), N = list(shift = -0.5, all = function(v, z) -five(v, z)), T = list(shift = 1), K0m = list(), `K0m-z` = list(all = five)), engines = "abm5")
  a <- kub22_fig2d(W, SETS[1L], "abm5", "K0m-z", "N", NB)$row
  G <- run(W, reading = "r3")
  kt_ok("r3: above neutral is read by the lower end, not by the point", a$estimate > 0 && a$ci_low < 0 && all(G$state[G$id == "F-c Fig. 2d above N"] == "broken") && kt_close(G$value[G$id == "F-c Fig. 2d above N" & G$set == SETS[1L]], a$ci_low, 1e-12))
  # S1: valid units with a score but without a distance
  W <- gframe(); k <- which(W$arm == "K0m-z" & W$set == SETS[1L] & W$horizon == KUB22$days[1L])
  W$d_own[k[1:4]] <- NA; W$d_error <- NA_character_; W$d_error[k[1:4]] <- "no mass"
  G <- run(W)
  sig <- grepl("^F-c signal", G$id) & G$set == SETS[1L]
  kt_ok("S1: above 5% without a distance on a day the signal guardrails cannot be read", all(G$state[sig] == "unreadable") && sum(sig) == 2L && all(G$state[!sig] == "holds") && kub22_guard_state(G)$state == "unreadable")
  G <- run(W, reading = "r3")
  sig <- grepl("Fig. 2d", G$id) & G$set == SETS[1L]
  kt_ok("S1: the same in the reading r3", all(G$state[sig] == "unreadable") && sum(sig) == 2L && all(G$state[!sig] == "holds"))
  nd <- kub22_no_distance(W); y <- nd[nd$n_score_no_distance > 0, ]
  kt_ok("S1: the table counts them and keeps the message", nrow(y) == 1L && y$n_score_no_distance == 4L && y$n_valid == 24L && y$above_5pct == "yes" && y$message == "no mass" && grepl("cannot be read", kub22_no_distance_lines(nd)))
  r <- kub22_rule52(W, SETS[1L], "abm5", "K0m-z", NB)
  di <- kub22_d_i(W, SETS[1L], "abm5", "K0m-z", c("K0m-z", "K0", "N", "T"), NB)
  R <- kub22_readings(W, "K0m-z", NB)
  kt_ok("S1: 5.2, D and I of the arm are not read", r$state == "cannot be read" && all(di$status == "not read") && all(is.na(di$estimate)) &&
          all(R$sel$status[R$sel$set == SETS[1L] & R$sel$arm == "K0m-z"] == "not read") && all(R$sel$status[R$sel$set == SETS[2L]] == "ok"))
  W$d_own[k[2:4]] <- W$d_true[k[2:4]]
  kt_ok("S1: at most 5% (1 of 24) leaves the readings", all(run(W)$state == "holds") && kub22_no_distance(W)$above_5pct[kub22_no_distance(W)$n_score_no_distance > 0] == "no" &&
          kub22_rule52(W, SETS[1L], "abm5", "K0m-z", NB)$state != "cannot be read")
  G <- run(gframe(new = list(shift = 0.3)), rung = "P")
  kt_ok("rung P: no F-a row", !any(grepl("^F-a", G$id)) && nrow(G) == 12L)
})

# ---- the steps of the main scoring, the second scoring and the 20-run part --------------------------------------------------------------------------

ARMS_Z <- c("K0m", "K0m-z", "F1b-m", "F1b-m-z")
# Every arm of the main scoring that the steps read. `shift`: named numbers added to an arm's score; `det`: the same for the propagator only.
steps_frame <- function(shift = c(), det = c(), engines = c("abm5", "det"), extra = list()) {
  arms <- c("K0m", "K0m-z", "K0m-p", "K0m-zp", "K0m-p50", "K0m-zp50", "F1b-m", "F1b-m-z", "F1b-m-p", "F1b-m-zp", "F1b-m-p50", "F1b-m-zp50")
  mk <- function(e, sh) frame_of(c(refs(1), stats::setNames(lapply(arms, function(a) list(shift = if (a %in% names(sh)) sh[[a]] else 0, own = function(v, z) v, all = function(v, z) v)), arms), extra), engines = e)
  do.call(rbind, lapply(engines, function(e) {
    sh <- shift; if (e == "det") sh[names(det)] <- det
    sh <- sh[!duplicated(names(sh), fromLast = TRUE)]
    mk(e, sh)
  }))
}
fa_steps <- do.call(rbind, lapply(c("K0m", "K0m-z"), function(a) fa_good(a)))
fa_steps <- rbind(fa_steps, do.call(rbind, lapply(c("F1b-m", "F1b-m-z"), function(a) { x <- fa_good(a); x$branch <- 2L; x })))
main_steps <- function(W, z_read = TRUE, g = "own", fa = fa_steps) kub22_main_steps(list(W = W, fa = fa, n_boot = NB, cache = ka4s_new_cache(), step_guardrails = g, z_read_b1 = z_read))
base_shift <- c(`K0m-z` = 0.3, `F1b-m-z` = 0.3, `K0m-zp` = 0.6, `F1b-m-zp` = 0.6, `K0m-zp50` = 0.6, `F1b-m-zp50` = 0.6, `K0m-p` = 0.3, `F1b-m-p` = 0.3, `K0m-p50` = 0.3, `F1b-m-p50` = 0.3)

kt_block("steps: rungs Z and P", {
  S <- main_steps(steps_frame(base_shift))
  z <- S$ua_steps[S$ua_steps$rung == "Z", ]; p <- S$ua_steps[S$ua_steps$rung == "P", ]
  kt_ok("rung Z moves up in both branches", all(z$decision == "moves up") && identical(z$current_after, c("K0m-z", "F1b-m-z")))
  kt_ok("the trigger of each branch is read on -zp against X-z", identical(S$ua_trigger$draws_arm, c("K0m-zp", "F1b-m-zp")) && identical(S$ua_trigger$X_star, c("K0m-z", "F1b-m-z")) && all(S$ua_trigger$trigger == "yes") && all(p$decision == "trigger: yes"))
  kt_ok("a trigger waits for the 20-run part", all(grepl("waits for the 20-run", S$ua_config$state)) && identical(S$ua_config$C, c("K0m-z", "F1b-m-z")))
  kt_ok("both guardrail readings stand in ua_steps", all(c("guard_own", "guard_r3") %in% names(z)) && all(grepl("^holds", z$guard_own)) && all(z$decides == "own") && all(main_steps(steps_frame(base_shift), g = "r3")$ua_steps$decides[1:2] != "own"))
  kt_ok("rung P with a moved Z: the guardrails also against X", any(S$ua_guardrails$rung == "P" & S$ua_guardrails$arm == "K0m-zp" & S$ua_guardrails$ref == "K0m" & S$ua_guardrails$reading == "own"))
  kt_ok("V3 of the Z step: passed", all(S$ua_v3$verdict == "passed"))
  S <- main_steps(steps_frame(base_shift), z_read = FALSE)
  kt_ok("the sheet of branch 1: rung Z not read, branch 2 goes on", S$ua_config$C[1L] == "K0m" && S$ua_config$C[2L] == "F1b-m-z" && grepl("not read", S$ua_steps$decision[1L]) && S$ua_trigger$draws_arm[1L] == "K0m-p")
  S <- main_steps(steps_frame(c(`K0m-p` = 0.3, `K0m-p50` = 0.3)))
  kt_ok("no gain on rung Z: X stays; a branch with a gain on draws triggers, the other not", S$ua_config$C[1L] == "K0m" && S$ua_trigger$trigger[1L] == "yes" && S$ua_trigger$trigger[2L] == "no" && S$ua_config$state[2L] == "final: draws stay out")
  S <- main_steps(steps_frame(c(base_shift, `K0m-zp50` = 0.7)))
  kt_ok("the 50-draw line fails: the trigger is not read", S$ua_trigger$line50[1L] == "fails" && grepl("50-draw line fails", S$ua_trigger$trigger[1L]) && S$ua_trigger$line50[2L] == "holds")
  S <- main_steps(steps_frame(base_shift, det = c(`K0m-z` = -0.3, `K0m-zp` = 0.0, `K0m-zp50` = 0.0)))
  kt_ok("V3 failed: the trigger of that branch is not read", S$ua_trigger$v3[1L] == "failed" && grepl("V3", S$ua_trigger$trigger[1L]) && S$ua_trigger$trigger[2L] == "yes")
  fa <- fa_steps; fa$rmse[fa$arm == "K0m-z"] <- 0.2
  S <- main_steps(steps_frame(base_shift), fa = fa)
  kt_ok("a broken guardrail on rung Z: X stays", S$ua_config$C[1L] == "K0m" && grepl("broken", S$ua_steps$decision[1L]) && S$ua_config$C[2L] == "F1b-m-z")
  W <- steps_frame(base_shift)
  W <- W[!(W$arm == "K0m-zp50" & W$set == KUB22$main_sets[2L]), ]
  S <- main_steps(W)
  kt_ok("M1: no 50-draw forecast on a main set: the line and the trigger are not read", S$ua_trigger$line50[1L] == "not read" && grepl("cannot be read", S$ua_trigger$trigger[1L]) && grepl("^rung P not read", S$ua_config$state[1L]) && S$ua_trigger$line50[2L] == "holds")
  T2 <- kub22_draws50_steps(list(W = W, n_boot = NB, cache = ka4s_new_cache()), S$ua_trigger)
  kt_ok("M1: nothing is scored a second time for it", NROW(T2$ua_steps) == 0L && T2$ua_trigger$trigger[1L] == S$ua_trigger$trigger[1L])
  W <- steps_frame(base_shift)
  W <- W[!(W$arm == "K0m-zp50" & W$set == KUB22$main_sets[1L] & sub("^.*_b", "", W$base) %in% c("6", "7", "8")), ]
  S <- main_steps(W)
  kt_ok("M1: 5 bases on a main set: the line is not read", S$ua_trigger$line50[1L] == "not read" && grepl("cannot be read", S$ua_trigger$trigger[1L]))
  # step 2A.12t: the branch whose line failed is read once on the 50 draws
  W <- steps_frame(c(base_shift, `K0m-zp50` = 0.7))
  S <- main_steps(W)
  T2 <- kub22_draws50_steps(list(W = W, n_boot = NB, cache = ka4s_new_cache()), S$ua_trigger)
  kt_ok("second scoring: only the branch whose line failed is read, on the 50 draws", nrow(T2$ua_steps) == 1L && T2$ua_steps$new == "K0m-zp50" && T2$ua_trigger$trigger[1L] == "yes" && T2$ua_trigger$trigger[2L] == S$ua_trigger$trigger[2L])
  p <- S$ua_trigger; p$v3[1L] <- "failed"
  T2 <- kub22_draws50_steps(list(W = W, n_boot = NB, cache = ka4s_new_cache()), p)
  kt_ok("second scoring: a failed V3 keeps the trigger unread", T2$ua_trigger$trigger[1L] == "not read: V3 (Tao decides)" && grepl("V3", T2$ua_config$state[1L]))
})

kt_block("steps: the 20-run part", {
  prev <- data.frame(branch = 1:2, base = KUB22$bases, X_star = c("K0m-z", "F1b-m"), draws_arm = c("K0m-zp", "F1b-m-p"), line50 = c("holds", "fails"), v3 = "passed", trigger = c("yes", "yes"), stringsAsFactors = FALSE)
  W <- rbind(steps_frame(c(`K0m-zp` = 0.3), engines = "abm20"), steps_frame(c(`F1b-m-p50` = 0.3), engines = "abm50"))
  run <- function(prev, W) kub22_runs20_steps(list(W = W, fa = fa_steps, n_boot = NB, cache = ka4s_new_cache(), step_guardrails = "own"), prev)
  S <- run(prev, W)
  kt_ok("20 runs: draws move up; 50 runs where the line failed", identical(S$ua_steps$engine, c("abm20", "abm50")) && identical(S$ua_steps$new, c("K0m-zp", "F1b-m-p50")) && identical(S$ua_config$C, c("K0m-zp", "F1b-m-p50")))
  kt_ok("20 runs: guardrails against X* and, after a moved Z, against X", any(S$ua_guardrails$arm == "K0m-zp" & S$ua_guardrails$ref == "K0m" & S$ua_guardrails$reading == "own"))
  Sr <- kub22_runs20_steps(list(W = W, fa = fa_steps, n_boot = NB, cache = ka4s_new_cache(), step_guardrails = "r3"), prev)
  kt_ok("20 runs: the reading that decides is the one given (r3 broken where own holds)", grepl("^holds", Sr$ua_steps$guard_own[1L]) && grepl("^broken", Sr$ua_steps$guard_r3[1L]) && Sr$ua_steps$decides[1L] == "r3" &&
          Sr$ua_steps$decision[1L] == "stays: a guardrail is broken" && Sr$ua_config$C[1L] == "K0m-z")
  S <- run(prev, rbind(steps_frame(engines = "abm20"), steps_frame(engines = "abm50")))
  kt_ok("20 runs: no gain stays", identical(S$ua_config$C, c("K0m-z", "F1b-m")) && all(grepl("step-up words", S$ua_steps$decision)))
  p2 <- prev; p2$trigger[2L] <- "no"
  S <- run(p2, W)
  kt_ok("20 runs: a branch without a trigger is not read", nrow(S$ua_steps) == 1L && grepl("no 20-run part", S$ua_config$state[2L]) && S$ua_config$C[2L] == "F1b-m")
})

# ---- the default rate, the reproduction check, counts --------------------------------------------------------------------------------------------

kt_block("default rate", {
  cfg <- data.frame(branch = 1:2, base = KUB22$bases, C = c("K0m-z", "F1b-m-p"), stringsAsFactors = FALSE)
  mk <- function(shift) do.call(rbind, lapply(c("abm5", "det"), function(e) {
    x <- frame_of(list(`K0+default` = list(), `N+default` = list(shift = -0.5), `K0m-z+default` = list(shift = shift[1L]), `K0m-z+balance_free` = list(), `F1b-m-p+default` = list(shift = shift[2L]), `F1b-m-p+balance_free` = list()), engines = e)
    if (e == "abm5") x <- rbind(x, frame_of(list(`T+default` = list(shift = 1)), engines = e))
    x
  }))
  acc <- lapply(1:16, function(i) list(dataset_id = paste0("d", i), pilot_set = SETS[1L], base_seed = paste0("b", (i + 1L) %/% 2L),
                                       map_acc = data.frame(fit = c("default", "balance_free"), quantity = "rmse_d0", value = c(i^2 / 100, i^2 / 100 + 0.5), stringsAsFactors = FALSE)))
  D <- kub22_default_scoring(mk(c(0, 0)), acc, cfg, NB, ka4s_new_cache())
  kt_ok("F-d: no loss holds", identical(D$ua_fd$state, c("holds", "holds")) && identical(D$ua_fd$engine, c("abm5", "det")) && !any(D$ua_fd$no_margin_reading == "broken"))
  D <- kub22_default_scoring(mk(c(-0.3, -0.3)), acc, cfg, NB, ka4s_new_cache())
  kt_ok("F-d: a loss is broken", D$ua_fd$state[1L] == "broken" && D$ua_fd$state[2L] == "broken")
  D <- kub22_default_scoring(mk(c(0, -0.05)), acc, cfg, NB, ka4s_new_cache())
  kt_ok("F1: F-d on the propagator is the reading without a margin; the reading with the margin of abm5 stands beside", D$ua_fd$state[2L] == "broken" && D$ua_fd$no_margin_reading[2L] == "broken" && D$ua_fd$abm5_margin_reading[2L] == "holds" && !any(grepl("open", D$ua_fd$state)))
  a <- D$ua_map_accuracy
  m <- a[a$kind == "minus default", ]
  kt_ok("map accuracy: value per setting and free minus default, paired by data set", nrow(a) == 3L && kt_close(c(m$value, m$lo, m$hi), c(0.5, 0.5, 0.5), 1e-12) && m$n_data_sets == 16L)
})

kt_block("check 10.6 c", {
  W <- frame_of(c(refs(1), list(K0m = list(shift = 0.1), `F1b-m` = list(shift = 0.2))), engines = c("abm5", "det"))
  cache <- ka4s_new_cache()
  pairs <- expand.grid(set = SETS, engine = c("abm5", "det"), k = 1:2, stringsAsFactors = FALSE)
  arms <- list(c("K0m", "K0"), c("F1b-m", "K0m"))
  ls_old <- do.call(rbind, lapply(seq_len(nrow(pairs)), function(i) { a <- arms[[pairs$k[i]]]; kub22_compare(W, pairs$set[i], pairs$engine[i], a[1L], a[2L], NB) }))
  fig_old <- do.call(rbind, lapply(seq_len(nrow(pairs)), function(i) { a <- arms[[pairs$k[i]]]; kub22_fig2d(W, pairs$set[i], pairs$engine[i], a[1L], a[2L], NB, stored = TRUE)$row }))
  r <- kub22_repro(W, ls_old, fig_old, NB, cache)
  kt_ok("repro: the rows of 2A-1 are given again", nrow(r) == 16L && all(r$D == r$D_2a1) && all(c("signal_stored", "signal_seeded", "difference") %in% names(r)))
  x <- ls_old; x$D[3L] <- x$D[3L] + 1e-11
  kt_stops("repro: a log score row off by 1e-11 stops", kub22_repro(W, x, fig_old, NB, cache), "check 10.6 \\(c\\) fails")
  x <- fig_old; x$estimate[2L] <- x$estimate[2L] + 1e-11
  kt_stops("repro: a signal row on the stored distances off stops", kub22_repro(W, ls_old, x, NB, cache), "signal on the stored distances")
  x <- ls_old; x$word[1L] <- "behind"
  kt_stops("repro: another word stops", kub22_repro(W, x, fig_old, NB, cache), "log score")
  kt_stops("repro: a missing row of 2A-1 stops", kub22_repro(W, ls_old[-1L, ], fig_old, NB, cache), "no log score row")
})

kt_block("close pairs, counts, the frame", {
  W <- frame_of(list(A = list()), engines = "abm5", sets = SETS[1L], nb = 2L, per = 2L)
  W$d_all <- W$horizon + seq_len(nrow(W)); W$d_own <- W$d_all
  i <- which(W$horizon == 11); W$d_all[i[2L]] <- W$d_all[i[1L]] + 5e-7; W$d_own[i[3L]] <- W$d_own[i[1L]] + 2e-6
  p <- kub22_close(W)
  kt_ok("close pairs: predicted distances under 1e-6 apart are counted", p$pairs_all[p$horizon == 11] == 1L && p$pairs_own[p$horizon == 11] == 0L && sum(p$pairs_all) == 1L)
  st <- data.frame(set = "s", arm = "A", engine = "det", completed = c(TRUE, TRUE, FALSE), run_status = c("ok", "error", NA), message = c("", "boom", NA), n_map_out = c(1L, 0L, NA), stringsAsFactors = FALSE)
  co <- kub22_counts(st)
  kt_ok("counts: status and message", nrow(co) == 3L && setequal(co$status, c("ok", "error", "absent")) && sum(co$n) == 3L && sum(co$n_map_out) == 1L)
  one <- function(set, ok = TRUE, fm = TRUE, tv = NULL) {
    m <- data.frame(horizon = c(11, 26, 70), arm = "A", engine = "det", fit = "true", scored = TRUE, status = c("ok", if (ok) "ok" else "missing", "ok"), log_score = c(1, 2, 3), per_major = 0, start_share = 1, lost = 0,
                    n_live = NA, n_draw = NA, fm_ok = c(TRUE, TRUE, fm), d_true = 1, d_all = 1, d_own = 1, d_still = 1, d_true_own = 1, d_score = 1, stringsAsFactors = FALSE)
    list(dataset_id = "d", pilot_set = set, base_seed = 1, design_id = "T2-i1-d1", condition_id = "c1", generator = "g", rate_id = "lit1", members = m, n_major = 1L, truth_valid = tv %||% c(`11` = TRUE, `26` = TRUE, `70` = FALSE))
  }
  F <- kub22_frame(list(one("s", ok = FALSE, fm = FALSE)))
  kt_ok("frame: no score where the status is not ok or the record fails, invalid truth is not valid", identical(is.na(F$ls), c(FALSE, TRUE, TRUE)) && identical(F$valid, c(TRUE, TRUE, FALSE)) && F$base[1L] == "1")
  kt_stops("frame: without a truth_valid the cells file is needed", { x <- one("s"); x["truth_valid"] <- list(NULL); kub22_frame(list(x)) }, "cells file")
})

kt_block("R4: a sheet without an answer", {
  v <- data.frame(denominator = c("s_floor", "s_model"), no_effect = c("not given", "no"), rung_Z_b1 = "read")
  kt_ok("R4: a sheet without an answer says so", identical(ZS$kub22_z_line(v), "rung Z of branch 1 is read (the sheet gives no answer)"))
  v$no_effect[1L] <- "yes"; v$rung_Z_b1[1L] <- "not read"
  kt_ok("R4: with an answer the verdict", identical(ZS$kub22_z_line(v), "rung Z of branch 1 (read on s_floor): not read"))
})

kt_block("scorer: refused before anything is read", {
  root <- file.path(KT_STUDY, "results_hpc", "ua", "ua_s2a2_20991231")
  kt_stops("no reading of the guardrails: refused (no default)", kub22_score(KT_STUDY, root, "u1", "main", NULL), "step-guardrails own\\|r3 is required")
  kt_stops("an unknown reading: refused", kub22_score(KT_STUDY, root, "u1", "main", "both"), "step-guardrails")
  kt_stops("an unknown set: refused", kub22_score(KT_STUDY, root, "u1", "all", "own"), "--set")
  kt_stops("an empty file given: refused", kub22_score(KT_STUDY, root, "u1", "main", "own", tao = "/nowhere/x"), "absent or holds no text")
})

quit(status = if (kt_done() == 0L) 0L else 1L)
