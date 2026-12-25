# test_kn_l2d_a4_score.R -- the scorer of line L2d, amendment 4 (step 1.2 part b, L2D_A4_1.2b): pure rules, and a made-up mirror of the own frame (23 pool3 bases) and of the coupling study (25 bases) from
# unit records to sentences, in fresh `Rscript --vanilla` processes as the job calls the scorer. SYNTHETIC data only.
#   Rscript R/tests/test_kn_l2d_a4_score.R      (KN_L2D_A4_SECTIONS=1,2,3 runs some sections; KN_L2D_A4_SCRATCH names the scratch folder, default <study>/results_local/l2d_a4_score_dev/score_test)
args_ <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args_[grep("^--file=", args_)])))
study <- normalizePath(file.path(here, "..", ".."))
Sys.setenv(KN_STUDY = study)
SCR <- Sys.getenv("KN_L2D_A4_SCRATCH", file.path(study, "results_local", "l2d_a4_score_dev", "score_test"))
sections <- as.integer(strsplit(Sys.getenv("KN_L2D_A4_SECTIONS", "1,2,3"), ",", fixed = TRUE)[[1L]])
n_ok <- 0L; fails <- 0L
ok <- function(cond, msg) { p <- isTRUE(cond); cat(if (p) "PASS " else "FAIL ", msg, "\n", sep = ""); if (p) n_ok <<- n_ok + 1L else fails <<- fails + 1L; invisible(p) }
err_msg <- function(expr) tryCatch({ expr; "" }, error = function(e) conditionMessage(e))

suppressPackageStartupMessages(library(digest))
for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_measures.R", "kn_forecast_measures.R", "kn_e4_lib.R", "kn_e2_lib.R", "kn_l2d_a4_units_lib.R", "kn_l2d_a4_units_own.R", "kn_l2d_a4_score_lib.R")) source(file.path(study, "R", f))
.ksg_build <- function(...) stop("the tests must not read the design tables (the split guard's lookup)", call. = FALSE); .ksg_lookup <- .ksg_build
kn_dev_rows <- function(t) t[t$split == "development", , drop = FALSE]
kn_run2_assert_guard <- function() invisible(TRUE); kn_assert_dev_path <- function(path) invisible(path)
source(file.path(here, "l2d_a4_fixtures.R"))
M_ <- KA4S$members

# A crafted wide frame: `base` per unit; `ls` a named list of log scores by member (NA = no forecast).
mkW <- function(base, ls = list(), set = "own", group = "iso", rate = "lit2", arm = "oracle", seeds = "old", level = NA_character_, truth = TRUE, simulator = "abm_karst", event = "yes", twin = "no", day = 11) {
  n <- length(base)
  UF <- data.frame(landscape_set = set, group = group, level = level, rate = rate, base = as.character(base), seeds = seeds, simulator = simulator, event = event, design = "D1", twin = twin,
                   dataset_id = sprintf("s%03d", seq_len(n)), arm = arm, horizon = day, truth_valid = truth, stringsAsFactors = FALSE)
  LS <- matrix(0, n, length(M_), dimnames = list(NULL, M_))
  for (m in names(ls)) LS[, m] <- ls[[m]]
  OK <- is.finite(LS)
  list(UF = UF, LS = LS, OK = OK, BAD = matrix(FALSE, n, length(M_), dimnames = list(NULL, M_)), HM = matrix(TRUE, n, length(M_), dimnames = list(NULL, M_)),
       ST = matrix("ok", n, length(M_), dimnames = list(NULL, M_)), CA = matrix("", n, length(M_), dimnames = list(NULL, M_)))
}
rd1 <- ka4s_readings("own_pool3")[1L, ]
q1 <- function(W, question, form = "U1", list_name = "main", astar = "Ad", cell = "own_pool3", n_boot = 2000L) {
  ya <- ka4s_build_values(W, rep(astar, nrow(W$UF)))
  ka4s_question(W, ya, cell, rd1, question, form, list_name, ka4s_scope(W$UF, cell, rd1), ka4s_new_cache(), n_boot)
}

# ============================================================ 1: pure rules ===============================================================================================
if (1L %in% sections) {
cat("== 1. words, lines, overall answers, build choice, lists, statistics ==\n")
g <- 1
w <- function(D, lo, hi, g_lo = 0.5, n = 20L, open = FALSE, mb = 8L) ka4s_word(n, D, lo, hi, g, g_lo, mb, open)$word
ok(w(0.2, 0.05, 0.3) == "better" && w(0.1, 0.05, 0.3) == "ahead" && w(0.2, 0, 0.3) == "not decided", "better reached; D = m gives ahead; D's interval at 0 is not better")
ok(w(-0.2, -0.3, -0.05) == "worse" && w(-0.1, -0.3, -0.05) == "behind" && w(-0.2, -0.3, 0) == "not decided", "worse reached; D = -m gives behind; interval at 0 is not worse")
ok(w(0, -0.1, 0.1) == "no difference" && w(0, -0.1000001, 0.1) == "not decided" && w(0, -0.1, 0.1000001) == "not decided", "no difference reached at exactly the margin and just missed on either side")
ok(w(0.05, 1e-9, 0.3) == "ahead" && w(-0.05, -0.3, -1e-9) == "behind" && w(0.05, -1e-9, 0.3) == "not decided", "ahead, behind and not decided")
ok(w(0.05, 0.01, 0.09) == "no difference", "the order of 2.1: no difference comes before ahead")
ok(w(0.5, 0.3, 0.7, g_lo = 0) == "ahead" && w(0, -0.05, 0.05, g_lo = 0) == "not decided" && w(-0.5, -0.7, -0.3, g_lo = 0) == "behind", "Gamma's interval touching 0: only ahead, behind, not decided")
ok(w(0.5, 0.3, 0.7, g_lo = -0.1) == "ahead" && w(0, -0.05, 0.05, g_lo = -0.1) == "not decided", "Gamma's interval below 0: the same")
ok(w(0.5, 0.3, 0.7, n = 7L) == "not read" && w(0.5, 0.3, 0.7, n = 8L) == "better" && w(0.5, 0.3, 0.7, n = 5L, mb = 6L) == "not read" && w(0.5, 0.3, 0.7, n = 6L, mb = 6L) == "better", "minimum bases 8 and 6")
ok(ka4s_word(20, 1, 1, 1, 1, 1, 8, open = TRUE)$why == "check" && ka4s_word(7, 1, 1, 1, 1, 1, 8)$why == "bases", "not read says why")
ok(ka4s_word_c(20, 1, 0.5, 2, 1, 0.5, TRUE, 0)$word == "not_readable" && ka4s_word_c(20, 1, 0.5, 2, 1, 0.5, FALSE, 0.0501)$word == "fail" && ka4s_word_c(20, 1, 0.5, 2, 1, 0.5, FALSE, 0.05)$word == "better" &&
   ka4s_word_c(5, 1, 0.5, 2, 1, 0.5, FALSE, 0)$word == "not read" && ka4s_word_c(20, 1, 0.5, 2, 1, 0.5, TRUE, 0.5)$word == "not_readable", "question C: not_readable before fail before the word; 5% exactly is not fail")

# 5 to 10 bases through ka4s_question: word, n_base, the flag "fewer than 10 bases"
res <- lapply(5:10, function(n) { b <- rep(sprintf("b%02d", 1:n), each = 2L); s <- rep(1 + (1:n) / 1000, each = 2L); W <- mkW(b, list(U1 = s, K0 = 0, Am = 0, Ad = 0, T = 2, N = -1, P = -1)); list(B = q1(W, "B"), C = q1(W, "C")) })
ok(identical(vapply(res, function(r) r$B$word, ""), c("not read", "not read", "not read", "better", "better", "better")) && identical(vapply(res, function(r) r$C$word, ""), c("not read", "better", "better", "better", "better", "better")), "5 to 10 bases: A and B read from 8, C from 6")
ok(identical(vapply(res, function(r) r$B$fewer_than_10_bases, NA), c(FALSE, FALSE, FALSE, TRUE, TRUE, FALSE)) && identical(vapply(res, function(r) r$C$fewer_than_10_bases, NA), c(FALSE, TRUE, TRUE, TRUE, TRUE, FALSE)), "`fewer than 10 bases` at 8 and 9 (A, B) and 6 to 9 (C)")
ok(res[[3L]]$B$word95 == "better" && res[[2L]]$B$word95 == "better" && res[[1L]]$B$word95 == "not read", "the 95% column of A and B reads from 6 bases")

# the word under the margin T - K0 stands beside
W <- mkW(sprintf("b%02d", 1:10), list(U1 = 0.5, K0 = 9, Am = 0, Ad = 0, T = 10))
r <- q1(W, "B"); ok(r$word == "no difference" && r$word_margin_T_minus_K0 == "better" && r$gamma == 10 && r$gamma_T_minus_K0 == 1, "the margin T - alfak gives the word; the margin T - K0 stands beside")
ok(is.na(q1(W, "C")$word_margin_T_minus_K0), "question C's margin is T - K0 already")

# a base with two simulators is one base
W <- mkW(rep(sprintf("b%02d", 1:8), each = 4L), list(U1 = 1, K0 = 0, Am = 0, Ad = 0, T = 2)); W$UF$simulator <- rep(c("abm_karst", "abm_alfak"), 16L)
ok(q1(W, "B")$n_base == 8L && q1(W, "B")$n_units == 32L, "a base with two simulators is one base landscape")

# a word that differs between 99% and 95%
b <- sprintf("b%02d", 1:23); v <- stats::qnorm(stats::ppoints(23L))
found <- NULL
for (sh in seq(0, 1.5, by = 0.005)) { W <- mkW(b, list(U1 = v + sh, K0 = 0, Am = 0, Ad = 0, T = 1)); r <- q1(W, "B", n_boot = 10000L); if (r$D_low <= 0 && r$D_low95 > 0) { found <- r; break } }
ok(!is.null(found) && found$word == "not decided" && found$word95 != found$word, sprintf("a word that differs at 99%% and 95%% (99%%: %s, 95%%: %s)", found$word, found$word95))

# a word that differs between 10,000 and 200,000 resamples: a shift of the values that puts 0 between the two lower ends
cache <- ka4s_new_cache(); draw <- NULL
for (n in 8:60) {
  b <- sprintf("b%02d", seq_len(n)); v <- seq_len(n) / 10
  s1 <- ka4s_stat(b, v, v, "L2A|boot|own_pool3|main", 10000L, 0.99, cache); s2 <- ka4s_stat(b, v, v, "L2A|boot|own_pool3|main|200k", 200000L, 0.99, cache)
  if (abs(s1$lo - s2$lo) > 1e-6) { draw <- list(n = n, b = b, v = v - (s1$lo + s2$lo) / 2); break }
}
if (!is.null(draw)) {
  W <- mkW(draw$b, list(U1 = draw$v, K0 = 0, Am = 0, Ad = 0, T = 0)); ya <- ka4s_build_values(W, rep("Ad", nrow(W$UF))); sc <- ka4s_scope(W$UF, "own_pool3", rd1)
  r <- ka4s_question(W, ya, "own_pool3", rd1, "B", "U1", "main", sc, cache, 10000L)
  w2 <- ka4s_second_look(W, ya, "own_pool3", rd1, "B", "U1", sc, cache, 200000L, r)
  ok(!identical(r$word, w2), sprintf("a word that differs at 10,000 and 200,000 resamples (%d bases: %s, then %s)", draw$n, r$word, w2))
} else ok(FALSE, "a case with two different lower ends at 10,000 and 200,000 was not found")
ok(grepl("depends on the draw", ka4s_line("the form", list(word = "better"), list(word = "ahead"), list(word = "better"), draws = "B")$text), "the line says that a word depends on the draw")

# lines: every combination gives exactly one line
wa <- KA4S$words; wc <- c(KA4S$words, "fail", "not_readable"); combos <- expand.grid(a = wa, b = wa, c = wc, stringsAsFactors = FALSE)
ln <- lapply(seq_len(nrow(combos)), function(i) ka4s_line("the form", list(word = combos$a[i], why = "bases", n_base = 4L), list(word = combos$b[i], why = "bases", n_base = 4L),
                                                          list(word = combos$c[i], why = "bases", n_base = 4L, share = 0.08), place_form = "above", place_k0 = "below"))
ok(nrow(combos) == 441L && all(vapply(ln, function(l) length(l$text) == 1L && nzchar(l$text), NA)), "441 combinations of the words of A, B and C give one line each")
rr <- vapply(ln, function(l) l$reason_row, 0L)
ok(all((rr > 0L) == (combos$b == "better")), "a reason exactly where B is better")
ok(all(rr[combos$b == "better" & combos$a %in% c("better", "ahead")] == 1L) && all(rr[combos$b == "better" & combos$a %in% c("no difference", "worse", "behind") & combos$c == "better"] == 2L) &&
   all(rr[combos$b == "better" & combos$a %in% c("not decided", "not read") & combos$c == "better"] == 3L) && all(rr[combos$b == "better" & !(combos$a %in% c("better", "ahead")) & combos$c != "better"] == 4L), "the four reason rows of 2.3")
txt <- vapply(ln, function(l) l$text, "")
ok(!any(grepl("because of U", txt, ignore.case = TRUE)) && all(grepl("makes the difference", txt) == (rr == 2L)) && all(grepl("shown to make the difference", txt) == (rr == 4L)), "no other text names a cause")
ok(all(txt[combos$b == "not read"] == "With the form KARST is not read against alfak: too few base landscapes (4).") , "B not read: the line is that sentence alone")
ok(ka4s_line("the form", list(word = "better"), list(word = "not read", why = "check"), list(word = "better"))$text == "With the form KARST is not read against alfak: a check is open.", "not read because a check is open")
ok(grepl("Sizes: x$", ka4s_line("the form", list(word = "better"), list(word = "not read", why = "bases", n_base = 3L), list(word = "better"), sizes = "Sizes: x")$text), "not read for lack of bases: the sizes follow")
plain <- function(t) gsub(" (to within 10% of the possible gain)", "", t, fixed = TRUE)
cases <- list(
  list("better", "better", "better", NA, "With the form KARST forecasts better than alfak. The default forecasts better than alfak. The form forecasts better than the default. The advantage is not the form's alone: the default has one too."),
  list("no difference", "better", "no difference", NA, "With the form KARST forecasts better than alfak. The default forecasts no differently from alfak. The form forecasts no differently from the default. The form is not shown to make the difference."),
  list("not decided", "better", "better", NA, "With the form KARST forecasts better than alfak. The default is not decided against alfak. The form forecasts better than the default. The form adds to the forecast; how much of the lead over alfak is the default's own is not known."),
  list("behind", "better", "better", NA, "With the form KARST forecasts better than alfak. The default is behind alfak, size open. The form forecasts better than the default. The form makes the difference."),
  list("no difference", "better", "fail", 0.08, "With the form KARST forecasts better than alfak. The default forecasts no differently from alfak. The form has no forecast on 8% of the data where the default has one, so the two are not compared. The form is not shown to make the difference."))
ok(all(vapply(cases, function(k) startsWith(plain(ka4s_line("the form", list(word = k[[1L]]), list(word = k[[2L]]), list(word = k[[3L]], share = k[[4L]]), place_form = "above", place_k0 = "above")$text), k[[5L]]), NA)), "the worked cases of 2.3, word for word")
x <- ka4s_line("the form", list(word = "better"), list(word = "better"), list(word = "better"), place_form = "above", place_k0 = "below")$text
ok(grepl("With the form KARST is above the neutral forecast. The default is worse than assuming equal fitness.", x, fixed = TRUE), "a line with B or A better ends with the places")
ok(grepl("not shown to be better than assuming equal fitness", ka4s_line("the form", list(word = "behind"), list(word = "ahead"), list(word = "better"), place_form = "not shown to differ")$text), "place not shown to differ")
ok(grepl("not shown to be below the true-landscape forecast", ka4s_line("the form", list(word = "ahead"), list(word = "ahead"), list(word = "better"), yard = TRUE)$text), "the yardstick note")
ok(grepl("may depend on where it starts here", ka4s_line("the form", list(word = "better"), list(word = "better"), list(word = "better"), dagger = TRUE)$text), "the mark of the start (2.9)")

# overall answers
six <- ka4s_cells()$cell[ka4s_cells()$main]
ans <- function(words, dagger = rep(FALSE, 6L)) ka4s_overall(words, six, dagger)
ok(ans(rep("better", 6L))$answer == "Yes" && ans(c("better", "worse", rep("better", 4L)))$answer == "It depends on the landscape" && ans(c("better", "behind", rep("ahead", 4L)))$answer == "It depends on the landscape" &&
   ans(c("better", rep("no difference", 5L)))$answer == "In part" && ans(c("ahead", rep("no difference", 5L)))$answer == "Not shown" && ans(c(rep("no difference", 3L), "worse", "behind", "worse"))$answer == "No" && ans(rep("not read", 6L))$answer == "No answer", "every row of the overall table")
k <- vapply(0:6, function(K) { x <- ans(c(rep("better", K), rep("not read", 6L - K))); paste(x$K, x$answer) }, "")
ok(identical(k, c("0 No answer", "1 In part", "2 In part", "3 In part", "4 In part", "5 In part", "6 Yes")), "K from 0 to 6")
ok(all(vapply(1:5, function(K) ans(c(rep("no difference", K), rep("not read", 6L - K)))$answer == "Not shown", NA)), "no better and K below 6: Not shown")
ok(grepl("In part: better in all 4 sets that could be read.", ans(c(rep("better", 4L), "not read", "fail"))$text, fixed = TRUE) && grepl("Not read: cpl_p0p00, cpl_p0p25", ans(c(rep("better", 4L), "not read", "fail"))$text), "better in all sets that could be read, and the sets not read are named")
ok(grepl("One of six; a single one can be chance.", ans(c("better", rep("no difference", 5L)))$text, fixed = TRUE) && grepl("Six sets were looked at, 6 could be read.", ans(rep("better", 6L))$text, fixed = TRUE), "one of six; how many sets were looked at")
d <- ans(c(rep("better", 5L), "worse"), c(rep(FALSE, 5L), TRUE))
ok(d$answer == "It depends on the landscape" && d$answer_without_dagger == "In part" && grepl("Without those sets: In part", d$text), "a marked set: the answer without it beside")
s <- ka4s_single(c(U1 = "Yes", U2 = "It depends on the landscape"))
ok(s$answer == "Yes" && s$forms == "U1" && grepl("U2: It depends", s$others), "two forms with different answers: the single answer names the best, the other stands beside")
ok(ka4s_single(c(U1 = "In part", U2 = "Not shown", U3 = "In part"))$forms == "U1, U3", "the best answer names all forms that reach it; Yes is never made of different forms")
ok(ka4s_place_word(10L, 0.1, 0.2) == "above" && ka4s_place_word(10L, -0.2, -0.1) == "below" && ka4s_place_word(10L, -0.1, 0.1) == "not shown to differ" && ka4s_place_word(5L, 1, 2) == "not read", "the places against neutral")
ok(ka4s_sign_word(10L, 0.1, 0.2) == "higher" && ka4s_sign_word(10L, -0.2, -0.1) == "lower" && ka4s_sign_word(10L, 0, 0.2) == "no difference shown", "the sign words of the pairs")

# build choice (3.14)
bases <- sprintf("%d", 101:106); fold <- ka4s_folds(bases, rep("old", 6L), "pool3")
ok(sum(fold == 1L) == 3L && sum(fold == 2L) == 3L, "six bases give two folds of three")
h <- vapply(bases, function(b) digest::digest(enc2utf8(paste0("L2A|fold|pool3|", b)), algo = "sha256", serialize = FALSE), "")
ok(identical(unname(fold[names(sort(h))]), c(1L, 2L, 1L, 2L, 1L, 2L)), "the folds: order by sha256 of L2A|fold|<group>|<base>, alternating")
am <- ad <- stats::setNames(numeric(6L), bases)
for (j in 1:2) { i <- bases[fold == j]; am[i] <- c(0, 1, 2); ad[i] <- c(0.5, 1.5, -10) }           # median(Ad) < median(Am), median(Ad - Am) > 0
W <- mkW(bases, list(Am = am, Ad = ad, K0 = 0, T = 3))
ok(all(ka4s_builds(W)$table$build == "Ad"), "the choice is by the median of the differences, not the difference of the medians (which would take Am)")
W <- mkW(bases, list(Am = 0, Ad = ifelse(fold == 1L, -1, 1), K0 = 0, T = 3)); tb <- ka4s_builds(W)$table
ok(identical(tb$build[tb$fold == 1L], "Ad") && identical(tb$build[tb$fold == 2L], "Am"), "each fold takes the choice made on the OTHER fold")
W <- mkW(bases, list(Am = 0, Ad = 0, K0 = 0, T = 3)); ok(all(ka4s_builds(W)$table$build == "Ad"), "a tie gives alfak-dev")
W <- mkW(bases[1:4], list(Am = 1, Ad = 0, K0 = 0, T = 3)); ok(all(ka4s_builds(W)$table$build == "Ad") && all(ka4s_builds(W)$table$other_fold_bases == 2L), "two bases in the other fold: alfak-dev, whatever the median")
W <- mkW(sprintf("%d", 1:8), list(Am = 1, Ad = 0, K0 = 0, T = 3), set = "cpl", level = "str", seeds = rep(c("old", "new"), each = 4L))
ok(all(table(ka4s_folds(as.character(1:8), rep(c("old", "new"), each = 4L), "cpl"), rep(c("old", "new"), each = 4L)) == 2L), "the coupling study: folds within old and new seeds")

# the unit lists (2.6)
b <- sprintf("b%02d", 1:10)
W <- mkW(b, list(K0 = 0, U1 = 1, U2 = 1, U3 = 1, U4a = 1, U4b = 1, Am = 0.5, Ad = 0, T = 2, N = -1, P = -3))
W$LS[1L, "Am"] <- NA; W$LS[2L, "Ad"] <- NA; W$LS[3L, c("K0", "Ad")] <- NA; W$LS[4L, "U3"] <- NA; W$LS[5L, "T"] <- NA; W$OK <- is.finite(W$LS)
ya <- ka4s_build_values(W, rep("Ad", 10L)); sc <- ka4s_scope(W$UF, "own_pool3", rd1)
L <- ka4s_list(W, sc, ya, "main")
ok(identical(which(!L), 2:5), "main list: a unit missing for the build not chosen stays, for the chosen one leaves; K0, a form or T missing leaves")
ok(all(ka4s_list(W, sc, ya, "second")), "the second version keeps every unit with valid truth")
v <- .ka4s_vals(W, ya, "K0", ka4s_list(W, sc, ya, "second"), TRUE) - .ka4s_vals(W, ya, "Astar", ka4s_list(W, sc, ya, "second"), TRUE)
ok(v[3L] == 0 && v[2L] == 3, "second version: both sides missing give 0; the missing build is scored as no change")
ok(.ka4s_vals(W, ya, "T", ka4s_list(W, sc, ya, "second"), TRUE)[5L] == -3, "second version: a missing T takes no change too")
ok(sum(ka4s_list(W, sc, ya, "fc53", form = "U1")) == 8L, "question C's own list: the form, K0 and T")

# missing records: pending (check open) or classified
d <- "syn_p1"; tg <- mk_target(d); ql <- c(K0 = 0.5, U1 = 0.8, U2 = 0.8, U3 = 0.8, U4a = 0.8, U4b = 0.8, Am = 0.3, Ad = 0.3, N = 0.1, T = 1)
r <- mk_record(mk_id(d, 101L, "own", "iso", "lit2", "abm_karst", "yes"), "oracle", tg, ql, list(absent = "U3"))
U <- ka4s_unit_table(list(r), mk_cells())
ok(all(U$cause[U$member == "U3"] == "missing: not classified") && all(U$pending[U$member == "U3"]) && all(U$planned), "a planned record neither completed nor classified is pending")
W <- ka4s_wide(U); ok(all(W$BAD[, "U3"]), "and leaves the check of its member open")
ok(q1(W, "C", "U3")$word == "not_readable" && q1(W, "B", "U3")$word == "not read" && q1(W, "B", "U3")$not_read_why == "check", "which gives not_readable for C and not read for B")
rows <- data.frame(dataset_id = d, arm = "oracle", method = "karst", variant = "F-L2d-U3", class = "failed_oom_top", stringsAsFactors = FALSE)
U <- ka4s_unit_table(list(r), mk_cells(), rows)
ok(all(U$cause[U$member == "U3"] == "missing: failed_oom_top") && !any(U$pending) && !any(ka4s_wide(U)$BAD[, "U3"]), "a classified record is settled: no open check")
ok(identical(names(U)[seq_along(KA4S$contract)], KA4S$contract), "the unit table starts with the contract columns")
ok(!anyDuplicated(names(U)) && all(KE4$unit_values[KE4$unit_values != "base"] %in% names(U)) && all(U$base == "101") && isTRUE(all.equal(U$w1_base[U$member == "K0"], r$members$base[r$members$member == "K0"])) && all(is.finite(U$w1_base[U$member == "K0"])),
   "every other measure is kept: package E's `base` stands as w1_base, beside the base landscape")
r2 <- mk_record(mk_id(d, 101L, "own", "iso", "lit2", "abm_karst", "yes"), "oracle", tg, ql, list(nostart = "Am", nomap = "U2"))
U <- ka4s_unit_table(list(r2), mk_cells())
ok(all(U$cause[U$member == "Am"] == "outcome: no start cell on the map") && all(startsWith(U$cause[U$member == "U2"], "outcome: fit has no map")) && all(U$status[U$member == "K0"] == "ok"), "no start cell for one method only, and a missing map, are recorded outcomes")
r3 <- mk_record(mk_id(d, 101L, "own", "iso", "lit2", "abm_karst", "yes"), "oracle", tg, ql); r3$checks$map_outside_Rd[r3$checks$member == "U1"] <- 2L
ok(all(ka4s_wide(ka4s_unit_table(list(r3), mk_cells()))$BAD[, "U1"]), "map_outside_Rd above 0 leaves the check open")

# the 5% stop
W <- mkW(sprintf("b%02d", 1:40), list(K0 = 0, T = 1))
W$CA[1:3, "U1"] <- "missing: failed_crash"; fs <- ka4s_failshare(W); ok(fs$stop_S_A4_6[fs$member == "U1"], "3 of 40 final failures of one member: stop")
W$CA[1:3, "U1"] <- ""; W$CA[1:2, "U1"] <- "missing: failed_crash"; fs <- ka4s_failshare(W); ok(!any(fs$stop_S_A4_6), "2 of 40 (5%) is not above 5%")
W$CA[1:3, "U1"] <- "outcome: x"; ok(ka4s_failshare(W)$stop_S_A4_6[ka4s_failshare(W)$member == "U1"], "recorded errors where the default has none count too")
ok(err_msg(ka4s_bind(list(data.frame(a = 1), data.frame(b = 1)))) != "", "tables with different columns are not bound")
}

# ============================================================ 2: the mirror, from records to sentences ====================================================================
MS <- file.path(SCR, "mirror")
lab_own <- "l2d_a4own_20261224"; lab_cpl <- "l2d_a4cpl_20261224"
quality <- function(set, level) {
  q <- c(K0 = 0.55, U1 = 0.85, U2 = 0.85, U3 = 0.85, U4a = 0.85, U4b = 0.85, Am = 0.30, Ad = 0.35, N = 0.05, T = 1)
  if (identical(level, "m0p25")) q[c("U2", "U3", "U4a", "U4b")] <- 0.10
  if (identical(level, "p0p25")) q[["K0"]] <- 0.35
  q
}
if (2L %in% sections) {
cat("== 2. the mirror of the own frame and of the coupling study ==\n")
unlink(MS, recursive = TRUE); mk_mirror(MS, study)
frame <- list()
add <- function(set, d, base, group, rate, gen, event, level = NA_character_, seeds = "old", twin = "no", arms)
  frame[[length(frame) + 1L]] <<- list(id = mk_id(d, base, set, group, rate, gen, event, level, seeds, twin, beta_own = c(lit1 = 0.00011, lit2 = 0.00049, lit3 = 0.0022, r1 = 5e-5)[[rate]]), arms = arms)
for (b in 1:23) {
  g <- c("iso", "chr", "ctx")[b %% 3L + 1L]
  for (rt in c("lit1", "lit2", "lit3")) add("own", sprintf("o%02d_%s", b, rt), 100L + b, g, rt, if (rt == "lit2") "abm_alfak" else "abm_karst", "yes", arms = c("oracle", "default"))
  add("own", sprintf("o%02d_r1", b), 100L + b, g, "r1", "abm_karst", "yes", arms = "both")
}
for (b in 1:9) add("own", sprintf("g%02d", b), 200L + b, "bg-G", "lit2", "abm_karst", "no", arms = c("oracle", "default"))
for (b in 1:12) add("own", sprintf("m%02d", b), 300L + b, "bg-MG", "lit2", "abm_karst", "no", arms = c("oracle", "default"))
lv <- c(KA4S$levels, KA4S$twin)
for (b in 1:25) for (i in seq_along(lv)) {
  seeds <- if (b <= 15L) "old" else "new"
  add("cpl", sprintf("c%02d_%s", b, lv[i]), 400L + b, "cpl", "lit2", if (i %% 2L) "abm_karst" else "abm_alfak", "no", lv[i], seeds, if (lv[i] == "hng") "yes" else "no", arms = if (lv[i] == "str") c("oracle", "default") else "oracle")
  if (lv[i] == "str") add("cpl", sprintf("c%02d_%sE", b, lv[i]), 400L + b, "cpl", "lit2", "abm_alfak", "yes", lv[i], seeds, arms = "oracle")
}
special <- list(o01_lit1 = list(nomap = "U2"), o02_lit2 = list(nostart = "Am"), o04_lit2 = list(nostart = "Ad"), o05_lit1 = list(absent = "U3"), o03_lit3 = list(nomap = c("K0", "Am")))
recs <- list(own = list(), cpl = list()); targets <- new.env()
for (x in frame) {
  id <- x$id; d <- id$dataset_id; set <- id$landscape_set
  tg <- mk_target(d)
  arm_recs <- lapply(x$arms, function(a) {
    r <- mk_record(id, a, tg, quality(set, id$level), if (is.null(special[[d]]) || set != "own") list() else special[[d]])
    if (set == "cpl") r$members$truth_valid <- TRUE                          # the coupling study's records carry their own truth validity
    r
  })
  recs[[set]][[d]] <- list(id = id, arms = arm_recs)
}
write_set <- function(set, lab, tamper = NULL) {
  root <- file.path(MS, "results_hpc", "l2d", lab); rows <- list()
  for (i in seq_along(recs[[set]])) {
    z <- recs[[set]][[i]]; d <- z$id$dataset_id; uid <- ka4u_units_id(d)
    r <- z$arms
    if (identical(d, tamper)) r[[1L]]$item_s$abs_diff[r[[1L]]$item_s$compared & r[[1L]]$item_s$column == "log_score"] <- 1e-3
    wrec(ka4u_units_file(root, "u1", z$id$rate_id, uid), list(format = KA4U$format, unit_id = uid, dataset_id = d, rate_id = z$id$rate_id, records = r, inputs = character(0), code_hash = "unitcode", version = KA4U$version))
    rows[[i]] <- data.frame(task = i, row_id = uid, rate_id = z$id$rate_id, kind = "units", purpose = KA4U$purpose, dataset_id = d, split = "development", stringsAsFactors = FALSE)
  }
  wtab(do.call(rbind, rows), file.path(root, "tables", "tasks_l2d_a4o_units.tsv"))
}
write_set("own", lab_own); write_set("cpl", lab_cpl)
wtab(mk_cells(), file.path(MS, "inputs", "cells.tsv"))
wtab(data.frame(dataset_id = "o05_lit1", arm = c("oracle", "default"), method = "karst", variant = "F-L2d-U3", class = "failed_oom_top"), file.path(MS, "inputs", "rows.tsv"))
wtab(data.frame(form = "U4a", level = "m0p50", seeds = "old"), file.path(MS, "inputs", "dagger.tsv"))
# stage C's stored table, made with stage C's own functions (kl1f_cell_stat, kl2f_row, kl2f_boot_key) on the same records
cpl_env <- new.env(); sys.source(file.path(study, "R", "kn_l2d_cpl_fc_lib_Ver3.R"), envir = cpl_env)
Uc <- ka4s_unit_table(unlist(lapply(recs$cpl, function(z) z$arms), recursive = FALSE))
Uc <- Uc[Uc$arm == "oracle", ]
one <- Uc[Uc$member == "K0", ]; one <- one[order(one$dataset_id, one$horizon), ]
UF <- data.frame(dataset_id = one$dataset_id, base_key = one$base, truth_valid = one$truth_valid, level = one$level, event = one$event, seeds = one$seeds, stringsAsFactors = FALSE)
M <- lapply(stats::setNames(nm = c("K0", "U2", "U3", "U4a", "U4b", "T")), function(m) { z <- Uc[Uc$member == m, ]; z <- z[order(z$dataset_id, z$horizon), ]; data.frame(status = z$status, log_score = z$log_score, ratio = z$ratio, w1_failed = z$w1_failed, stringsAsFactors = FALSE) })
stored <- do.call(rbind, lapply(KA4S$levels, function(l) do.call(rbind, lapply(c("U2", "U3", "U4a", "U4b"), function(f) {
  keep <- UF$level == l & UF$seeds == "old" & UF$event == "no"
  st <- cpl_env$kl1f_cell_stat
  if (is.null(st)) st <- kl1f_cell_stat
  cs <- st(UF, M, f, "K0", "log_score", keep, cpl_env$kl2f_boot_key(paste0(f, "-U0"), l, "oracle", "none", "all", "log_score"), "unused_wide_key")
  den <- keep & UF$truth_valid & M$K0$status == "ok"; cs$n_fail_den <- sum(den); cs$n_fail_num <- sum(den & M[[f]]$status != "ok")
  rw <- cpl_env$kl2f_row(cs, list(class_table = TRUE, s6d_open = FALSE, n_not_complete = 0L), form = f)
  data.frame(form = f, set = l, n_base = cs$n_base, fewer_than_10_bases = isTRUE(cs$n_base < 10L && cs$n_base >= 6L), D = cs$D, D_low = cs$D_low, D_high = cs$D_high, gamma = cs$gamma, gamma_low = cs$gamma_low,
             gamma_high = cs$gamma_high, margin = 0.1 * cs$gamma, ratio = cs$ratio, word = rw$word, row = rw$row, stringsAsFactors = FALSE)
}))))
kl1f_write_tsv(stored, file.path(MS, "inputs", "l2d_cpl_fc_levels.tsv"))
prot <- file.path(MS, "protocol_a4s.txt")
writeLines(paste0(vapply(file.path(MS, ka4u_code_files("score")), function(z) digest::digest(file = z, algo = "sha256"), ""), "  ", ka4u_code_files("score")), prot)
spec <- function(lab) sprintf("results_hpc/l2d/%s,u1,results_hpc/l2d/%s/tables/tasks_l2d_a4o_units.tsv", lab, lab)
args_of <- function(out, stage = "inputs/l2d_cpl_fc_levels.tsv") c("--out", out, "--units", spec(lab_own), "--units", spec(lab_cpl), "--protocol", "protocol_a4s.txt", "--truth-cells", "inputs/cells.tsv",
                                                                   "--rows-file", "inputs/rows.tsv", "--dagger", "inputs/dagger.tsv", "--stagec-table", stage)
run <- function(args, env = "KN_L2D_TEST=1") fresh(MS, "kn_l2d_a4_score.R", args, env)
t0 <- Sys.time()
r <- run(args_of("out1"))
cat(sprintf("(scorer on the mirror: %.0f s)\n", as.numeric(difftime(Sys.time(), t0, units = "secs"))))
ok(r$status == 0L, "the scorer in a fresh process on the mirror of both studies: exit 0"); if (r$status != 0L) cat(r$out, "\n")
rd <- function(f) utils::read.delim(file.path(MS, "out1", f), stringsAsFactors = FALSE, quote = "", comment.char = "")
want <- c(paste0("a4_", c("cells", "lines", "overall", "single", "firstlines", "place", "pairs", "builds", "build_bases", "units_per_base", "missing", "alfak_nomap", "failshare", "items", "stagec_rows", "stagec_again", "manifest"), ".tsv"),
          "a4_unit_table.tsv.gz", "a4_unit_records.tsv.gz", "checks.txt")
ok(all(file.exists(file.path(MS, "out1", want))), "every output table, checks.txt and the manifest are written")
if (r$status == 0L) {
  ck <- readLines(file.path(MS, "out1", "checks.txt"))
  ok(any(grepl("item S .*PASS", ck)) && any(grepl("item D .*PASS", ck)) && any(grepl("stage C rows again .*PASS; 20 rows, 0 differing", ck)), "item S, item D and stage C's 20 rows pass (the stored table made with stage C's own functions)")
  C <- rd("a4_cells.tsv"); Ln <- rd("a4_lines.tsv"); Ov <- rd("a4_overall.tsv"); Sg <- rd("a4_single.tsv"); Fl <- rd("a4_firstlines.tsv"); Pl <- rd("a4_place.tsv"); Pr <- rd("a4_pairs.tsv"); Bd <- rd("a4_builds.tsv"); Mi <- rd("a4_missing.tsv")
  Nm <- rd("a4_alfak_nomap.tsv"); Upb <- rd("a4_units_per_base.tsv")
  mc <- C[C$main_cell & C$reading == "main" & C$list == "main", ]
  ok(nrow(Ln) == 30L && nrow(mc) == 6L * 11L && all(nzchar(Ln$line)), "30 lines (6 main cells x 5 forms)")
  ok(all(Bd$build == "Ad"), "alfak-dev is chosen in every fold (it is the better build in the made-up data)")
  ok(Ov$answer[Ov$question == "B" & Ov$form == "U1"] == "Yes" && Ov$answer[Ov$question == "B" & Ov$form == "U2"] == "It depends on the landscape" && Sg$answer == "Yes" && Sg$forms == "U1", "U1: Yes; U2: it depends; the single answer names U1")
  g <- function(cell, q, f) mc[mc$cell == cell & mc$question == q & mc$form == f, ]
  ok(g("cpl_m0p25", "C", "U2")$word == "worse" && g("cpl_m0p25", "B", "U2")$word == "worse" && g("cpl_p0p25", "A", "K0")$word == "no difference" && g("cpl_p0p25", "B", "U1")$word == "better" &&
     Ln$reason_row[Ln$cell == "cpl_p0p25" & Ln$form == "U1"] == 2L && Ln$reason_row[Ln$cell == "own_pool3" & Ln$form == "U1"] == 1L, "the made-up words come out: worse at -0.25 for U2; no difference for A at +0.25, where the form makes the difference")
  ok(grepl("may depend on where it starts here", Ln$line[Ln$cell == "cpl_m0p50" & Ln$form == "U4a"]) && sum(grepl("may depend on where it starts", Ln$line)) == 1L && grepl("Without those sets", Ov$text[Ov$question == "B" & Ov$form == "U4a"]), "the marked cell is said in its line and in the overall answer")
  p3 <- mc[mc$cell == "own_pool3" & mc$question == "A", ]
  ok(p3$n_valid_units == 207L && p3$n_units == 195L && p3$n_base == 23L, sprintf("own pool3: 207 units with valid truth, 195 on the main list (%d), 23 bases", p3$n_units))
  sec <- C[C$cell == "own_pool3" & C$list == "second" & C$question == "A", ]
  ok(sec$n_units == 207L, "the second version keeps all 207")
  ok(sum(Mi$n_units[Mi$landscape_set == "own" & Mi$arm == "oracle" & Mi$category == "only Am" & Mi$rate == "lit2"]) == 3L && any(Mi$category == "KARST and Am" & Mi$cause != "") && any(grepl("missing: failed_oom_top", Mi$cause)), "the counts by side and cause")
  ok(sum(Nm$n_without[Nm$build == "Am" & Nm$landscape_set == "own"]) == 2L, "alfak without a landscape is counted per group and rate (one data set, two arms)")
  ok(all(Pl$place[Pl$cell == "own_pool3" & Pl$reading == "main" & Pl$against == "N" & Pl$member %in% c("K0", "Astar", "U1")] == "above"), "the places against neutral")
  ok(nrow(Pr[Pr$cell == "own_pool3" & Pr$reading == "main", ]) == 10L && all(c("new10", "old15", "day11") %in% Pr$reading) && all(Pr$sign %in% c("higher", "lower", "no difference shown", "not read")), "ten pairs of forms, on 25, 10 and 15 bases and by day")
  ok(all(C$n_base[C$cell == "cpl_str" & C$reading == "new10" & C$question == "A"] == 10L) && all(C$n_base[C$cell == "cpl_str" & C$reading == "old15" & C$question == "A"] == 15L), "the readings on 10 and 15 bases")
  ok(all(C$n_base[C$cell == "own_r1" & C$reading == "main" & C$question == "A"] == 23L) && any(C$cell == "own_r1" & C$reading == "default_arm"), "r1: one run serves both arms")
  ok(nrow(C[C$cell == "cpl_hng" & C$reading == "main" & C$list == "main", ]) == 11L && !any(C$main_cell[C$cell == "cpl_hng"]) && !any(Ln$cell == "cpl_hng"), "the hinge twin stands beside: no main cell, no line")
  ok(all(C$main_cell == (C$cell %in% c("own_pool3", paste0("cpl_", KA4S$levels)))) && all(!is.na(mc$word_200k[!(mc$word %in% c("fail", "not_readable"))])), "six main cells; every main word has its second look")
  ok(any(Fl$kind == "left_out") && sum(Fl$kind == "share_lost") == 6L, "the first lines: the left-out data sets and the share of lost data per main cell")
  ok(!any(vapply(list(C, Ln, Ov, Fl, Pl, Pr, Upb, Mi, Nm), function(x) any(unlist(x) %in% unlist(lapply(frame, function(z) z$id$dataset_id))), NA)), "no mirrored table holds a data set id")
  man <- rd("a4_manifest.tsv"); ok(all(c("units table", "truth cells", "rows file", "dagger marks", "stored stage C table", "protocol", "code hash", "output") %in% man$role) && all(nchar(man$sha256) == 64L), "the manifest holds a sha256 for every input and output, and the code hash")

  # one cell again, by a short second calculation that does not use the scorer's functions
  U <- utils::read.delim(gzfile(file.path(MS, "out1", "a4_unit_table.tsv.gz")), stringsAsFactors = FALSE, quote = "")
  U <- U[U$landscape_set == "own" & U$group %in% c("iso", "chr", "ctx") & U$rate %in% c("lit1", "lit2", "lit3") & U$arm == "oracle" & U$truth_valid, ]
  U$key <- paste(U$dataset_id, U$horizon)
  wide <- function(m) { z <- U[U$member == m, ]; stats::setNames(ifelse(z$status == "ok", z$log_score, NA), z$key) }
  V <- lapply(stats::setNames(nm = c("K0", "U1", "U2", "U3", "U4a", "U4b", "Ad", "T")), wide); keys <- names(V$K0)
  have <- Reduce(`&`, lapply(V, function(v) is.finite(v[keys])))
  base <- U$base[U$member == "K0"][have]
  s <- tapply((V$U1[keys] - V$Ad[keys])[have], base, mean); gm <- tapply((V$T[keys] - V$Ad[keys])[have], base, mean)
  h <- digest::digest("karst_next|L2A|boot|own_pool3|main", algo = "sha256", serialize = FALSE)
  seed <- as.integer((strtoi(substr(h, 1L, 4L), 16L) * 65536 + strtoi(substr(h, 5L, 8L), 16L)) %% 2147483647)
  RNGkind("Mersenne-Twister", "Inversion", "Rejection"); set.seed(seed)
  n <- length(s); idx <- matrix(sample.int(n, n * 10000L, replace = TRUE), nrow = 10000L)
  boot <- function(x) apply(matrix(x[idx], nrow = 10000L), 1L, stats::median)
  mine <- c(stats::median(s), stats::quantile(boot(as.numeric(s)), c(0.005, 0.995)), stats::median(gm), stats::quantile(boot(as.numeric(gm)), c(0.005, 0.995)))
  theirs <- unlist(g("own_pool3", "B", "U1")[, c("D", "D_low", "D_high", "gamma", "gamma_low", "gamma_high")])
  ok(max(abs(mine - theirs)) < 1e-9 && names(s)[1L] == "101", sprintf("D, Gamma and both intervals of own pool3, U1 against the chosen build, by a second calculation (largest difference %.2g)", max(abs(mine - theirs))))
}
# refusals and stops in fresh processes
r2 <- run(args_of("out1")); ok(r2$status == 1L && grepl("never overwritten", r2$out), "a second run into the same folder is refused")
bad <- stored; bad$D[3L] <- bad$D[3L] + 1e-6; kl1f_write_tsv(bad, file.path(MS, "inputs", "levels_bad.tsv"))
r3 <- run(c(args_of("out2", "inputs/levels_bad.tsv"), "--n-boot", "10000", "--n-boot2", "1000"))
ok(r3$status == 1L && file.exists(file.path(MS, "out2", "a4_stagec_again.tsv")) && !file.exists(file.path(MS, "out2", "a4_cells.tsv")) && !file.exists(file.path(MS, "out2", "a4_lines.tsv")) && any(grepl("no number is told", readLines(file.path(MS, "out2", "checks.txt")))),
   "one stored stage C number that differs: exit 1, the difference written, no result table")
write_set("own", lab_own, tamper = "o07_lit2")
r4 <- run(args_of("out3")); ok(r4$status == 1L && any(grepl("item S .*FAIL", r4$out)) && !file.exists(file.path(MS, "out3", "a4_cells.tsv")), "a stored score that does not come out again: exit 1, no result table")
write_set("own", lab_own)
file.copy(prot, paste0(prot, ".keep")); x <- readLines(prot); x[1L] <- sub("^.{4}", "0000", x[1L]); writeLines(x, prot)
r5 <- run(args_of("out4")); ok(r5$status == 1L && grepl("differs from the protocol file", r5$out) && !dir.exists(file.path(MS, "out4")), "a code file that differs from the protocol file: nothing starts")
file.copy(paste0(prot, ".keep"), prot, overwrite = TRUE)
r6 <- run(args_of("out5")[!(args_of("out5") %in% c("--protocol", "protocol_a4s.txt"))], "KN_L2D_TEST=0"); ok(r6$status == 1L && grepl("--protocol is required", r6$out), "outside tests the protocol file is required")
r7 <- run(args_of("out6"), c("KN_L2D_TEST=1", "KN_SUPERSEDE=1")); ok(r7$status == 1L && grepl("KN_SUPERSEDE", r7$out), "KN_SUPERSEDE is refused")
tb <- file.path(MS, "results_hpc", "l2d", lab_own, "tables", "tasks_l2d_a4o_units.tsv"); file.copy(tb, paste0(tb, ".keep"))
x <- utils::read.delim(tb, colClasses = "character"); x$dataset_id[1L] <- "syn_sealed_dataset_id"; wtab(x, tb)
r8 <- run(args_of("out7")); ok(r8$status == 5L && !dir.exists(file.path(MS, "out7")), "a row that names a sealed id: the guard refuses (exit 5) and nothing is written"); if (r8$status != 5L) cat(r8$out, "\n")
file.copy(paste0(tb, ".keep"), tb, overwrite = TRUE)
# the own landscapes alone: the coupling cells are named as not read
r9 <- run(c("--out", "out8", "--units", spec(lab_own), "--truth-cells", "inputs/cells.tsv", "--rows-file", "inputs/rows.tsv", "--n-boot2", "1000"))
ok(r9$status == 0L && { o <- utils::read.delim(file.path(MS, "out8", "a4_overall.tsv"), quote = ""); all(o$K == 1L) && all(grepl("cpl_str, cpl_m0p50, cpl_m0p25, cpl_p0p00, cpl_p0p25", o$not_read, fixed = TRUE)) }, "the own landscapes alone: overall answers name the five cells not read")
if (r9$status != 0L) cat(r9$out, "\n")
r10 <- run(c("--out", "out9", "--units", spec(lab_cpl), "--without-stagec", "--n-boot2", "1000"))
ok(r10$status == 0L && any(grepl("not run \\(--without-stagec\\)", readLines(file.path(MS, "out9", "checks.txt")))), "the coupling study alone runs, and says that stage C's rows were not compared")
if (r10$status != 0L) cat(r10$out, "\n")
r11 <- run(c("--out", "out10", "--units", spec(lab_cpl), "--n-boot2", "1000")); ok(r11$status == 1L && grepl("--stagec-table", r11$out), "the coupling study's old seeds without the stored stage C table: refused")
# a planned record that is neither completed nor classified: not_readable and not read
r12 <- run(c("--out", "out11", "--units", spec(lab_own), "--truth-cells", "inputs/cells.tsv", "--n-boot2", "1000"))
ok(r12$status == 0L && { z <- utils::read.delim(file.path(MS, "out11", "a4_cells.tsv"), quote = ""); z <- z[z$cell == "own_pool3" & z$reading == "main" & z$list == "main", ]
   z$word[z$question == "C" & z$form == "U3"] == "not_readable" && z$word[z$question == "B" & z$form == "U3"] == "not read" && z$word[z$question == "B" & z$form == "U1"] == "better" }, "a planned record neither completed nor classified: C not_readable and B not read for that form only")
}

# ============================================================ 3: static checks ============================================================================================
if (3L %in% sections) {
cat("== 3. static checks of the R files ==\n")
files <- file.path(study, c("R/kn_l2d_a4_units_lib.R", "R/kn_l2d_a4_units_own.R", "R/kn_l2d_a4_score_lib.R", "R/kn_l2d_a4_score.R"))
ok(all(vapply(files, function(f) !inherits(try(parse(f), silent = TRUE), "try-error"), NA)), "the four R files parse")
o <- suppressWarnings(system2(file.path(R.home("bin"), "Rscript"), c("--vanilla", shQuote(file.path(study, "R", "kn_split_guard_check.R")), shQuote(files)), stdout = TRUE, stderr = TRUE))
ok(is.null(attr(o, "status")) && any(grepl("0 do not", o)), sprintf("kn_split_guard_check.R: %s", utils::tail(o, 1L)))
o <- suppressWarnings(system2("bash", c(shQuote(file.path(study, "scripts", "kn_static_check.sh")), shQuote(c(files, file.path(study, "R", "tests", c("test_kn_l2d_a4_units.R", "test_kn_l2d_a4_score.R", "l2d_a4_fixtures.R"))))), stdout = TRUE, stderr = TRUE))
ok(is.null(attr(o, "status")), "scripts/kn_static_check.sh on the R files and tests: exit 0"); if (!is.null(attr(o, "status"))) cat(o, sep = "\n")
# codetools: every global used by a function of the new files exists once the files the scripts source are loaded
env <- new.env(parent = globalenv())
for (f in c("kn_l2d_a4_score.R", "kn_l2d_a4_units_own.R", "kn_l2d_a4_units_lib.R", "kn_l2d_a4_score_lib.R")) sys.source(file.path(study, "R", f), envir = env)
extra <- new.env(); sys.source(file.path(study, "R", "kn_guard.R"), envir = extra)
have <- function(n) exists(n, envir = env) || exists(n, envir = extra) || n %in% c("KN_ALLOWED", "KN_OUT", "KN_STUDY")
missing <- unlist(lapply(ls(env, all.names = TRUE), function(n) { fn <- get(n, envir = env); if (!is.function(fn)) return(NULL); g <- codetools::findGlobals(fn); g <- g[!vapply(g, have, NA)]; if (length(g)) paste0(n, ": ", g) }))
ok(!length(missing), paste("codetools::findGlobals: no unknown global", paste(missing, collapse = "; ")))
}
cat(sprintf("\n%d passed, %d failed\n", n_ok, fails))
quit(status = if (fails) 1L else 0L)
