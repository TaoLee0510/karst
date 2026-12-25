# L2D-A4s fix2: Ver3 of R/tests/test_kn_l2d_a4_score_Ver2.R (unchanged on disk): the third version of the scorer and the tests of findings A, B, C of the re-check (marked `finding A` and so on).
# L2D-A4s fix1: Ver2 of R/tests/test_kn_l2d_a4_score.R (unchanged on disk): the second versions, the old tests adapted where a finding changes the rule or the text, and the tests of finding 18 (marked `finding N`).
# test_kn_l2d_a4_score_Ver3.R -- the scorer of line L2d, amendment 4 (step 1.2 part b, L2D_A4_1.2b): pure rules, and a made-up mirror of the own frame (23 pool3 bases) and of the coupling study (25 bases) from
# unit records to sentences, in fresh `Rscript --vanilla` processes as the job calls the scorer. SYNTHETIC data only.
#   Rscript R/tests/test_kn_l2d_a4_score_Ver3.R      (KN_L2D_A4_SECTIONS=1,2,3 runs some sections; KN_L2D_A4_SCRATCH names the scratch folder, default <study>/results_local/l2d_a4_score_dev/score_test)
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
for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_measures.R", "kn_forecast_measures.R", "kn_e4_lib.R", "kn_e2_lib.R", "kn_l2d_a4_units_lib_Ver2.R", "kn_l2d_a4_units_own_Ver2.R", "kn_l2d_a4_score_lib_Ver3.R")) source(file.path(study, "R", f))
.ksg_build <- function(...) stop("the tests must not read the design tables (the split guard's lookup)", call. = FALSE); .ksg_lookup <- .ksg_build
kn_dev_rows <- function(t) t[t$split == "development", , drop = FALSE]
kn_run2_assert_guard <- function() invisible(TRUE); kn_assert_dev_path <- function(path) invisible(path)
source(file.path(here, "l2d_a4_fixtures_Ver3.R"))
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
       ST = matrix("ok", n, length(M_), dimnames = list(NULL, M_)), CA = matrix("", n, length(M_), dimnames = list(NULL, M_)),
       ER = matrix(FALSE, n, length(M_), dimnames = list(NULL, M_)), CF = matrix(FALSE, n, length(M_), dimnames = list(NULL, M_)), OR = matrix(FALSE, n, length(M_), dimnames = list(NULL, M_)))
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
SN <- unname(KA4S$set_names[six])
ok(grepl("In part: better in all 4 sets that could be read.", ans(c(rep("better", 4L), "not read", "fail"))$text, fixed = TRUE) && grepl(paste0("Not read: ", paste(SN[5:6], collapse = "; "), "."), ans(c(rep("better", 4L), "not read", "fail"))$text, fixed = TRUE), "better in all sets that could be read, and the sets not read are named")
ok(grepl("One of six; a single one can be chance.", ans(c("better", rep("no difference", 5L)))$text, fixed = TRUE) && grepl("Six sets of landscapes were looked at, 6 could be read.", ans(rep("better", 6L))$text, fixed = TRUE), "one of six; how many sets were looked at")
d <- ans(c(rep("better", 5L), "worse"), c(rep(FALSE, 5L), TRUE))
ok(d$answer == "It depends on the landscape" && d$answer_without_dagger == "In part" && grepl("Without those sets the answer is: In part.", d$text, fixed = TRUE), "a marked set: the answer without it beside")
s <- ka4s_single(c(U1 = "Yes", U2 = "It depends on the landscape"))
ok(s$answer == "Yes" && s$forms == KA4S$names[["U1"]] && grepl(paste0(KA4S$names[["U2"]], ": It depends"), s$others, fixed = TRUE), "two forms with different answers: the single answer names the best, the other stands beside")
ok(ka4s_single(c(U1 = "In part", U2 = "Not shown", U3 = "In part"))$forms == paste(KA4S$names[c("U1", "U3")], collapse = "; "), "the best answer names all forms that reach it; Yes is never made of different forms")
look <- function(n, K) sprintf("Six sets of landscapes were looked at, %d could be read.", K)
full <- list(
  list(rep("better", 6L), paste("KARST against alfak. Yes: better in all six sets.", look(6L, 6L))),
  list(c("better", "worse", rep("better", 4L)), paste0("KARST against alfak. It depends on the landscape. Better in: ", paste(SN[-2L], collapse = "; "), ". Worse or behind in: ", SN[2L], ". ", look(6L, 6L))),
  list(c("better", rep("no difference", 5L)), paste0("KARST against alfak. In part. Better in: ", SN[1L], ". One of six; a single one can be chance. ", look(6L, 6L))),
  list(c("ahead", rep("no difference", 5L)), paste("KARST against alfak. Not shown: better in none of the sets that could be read.", look(6L, 6L))),
  list(c(rep("no difference", 3L), "worse", "behind", "worse"), paste("KARST against alfak. No: no different, worse or behind in all six sets.", look(6L, 6L))),
  list(rep("not read", 6L), paste0("KARST against alfak. No answer: none of the six sets could be read. ", look(6L, 0L), " Not read: ", paste(SN, collapse = "; "), ".")))
for (k in full) ok(identical(ans(k[[1L]])$text, k[[2L]]), paste("finding 6: the full text:", ans(k[[1L]])$answer))
ok(!any(grepl("cpl_|own_|\\bU[0-9]", c(vapply(full, function(k) ans(k[[1L]])$text, ""), s$text, SN, unname(KA4S$names), unname(KA4S$reading_names)))), "finding 6: no code of a set or form in a text")
ok(ka4s_place_sentence("With the form KARST", "not read") == "With the form KARST is not placed against the neutral forecast.", "finding 6: the sentence of a place not read")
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
stopped <- function(W, m, set = "own", ...) { fs <- ka4s_failshare(W, ...); fs$stop_S_A4_6[fs$member == m & fs$landscape_set == set] }
W$CA[1:3, "U1"] <- "outcome: x"; ok(!stopped(W, "U1"), "finding 5: a recorded outcome that is no engine error does not count")
W$CA[1:3, "U1"] <- ""; W$ER[1:3, "U1"] <- TRUE; ok(stopped(W, "U1"), "finding 5: engine errors above 5% where the default has none")
W$ER[1:3, "K0"] <- TRUE; ok(!stopped(W, "U1"), "finding 5: rows where the default has the error too are not in the share")
W <- mkW(sprintf("b%02d", 1:40), list(K0 = 0, T = 1)); W$CA[1:3, "Am"] <- "outcome: fit has no map"; ok(!stopped(W, "Am"), "finding 5: a missing map above 5% without a stop")
W <- mkW(sprintf("b%02d", 1:40), list(K0 = 0, T = 1)); W$CA[1L, "U1"] <- "missing: guard_refusal"; ok(stopped(W, "U1"), "finding 5: one guard refusal is a stop")
W$CA[1L, "U1"] <- ""; fs <- ka4s_failshare(W, 1L); ok(fs$stop_S_A4_6[fs$member == "classification files"] && sum(fs$stop_S_A4_6) == 1L, "finding 5: one guard refusal in the classification files is a stop")
W <- mkW(sprintf("b%02d", 1:40), list(K0 = 0, T = 1)); W$CF[1L, "U2"] <- TRUE; ok(stopped(W, "U2"), "finding 5: one failed check (c) is a stop")
W <- mkW(sprintf("b%02d", 1:40), list(K0 = 0, T = 1)); W$OR[1L, "Am"] <- TRUE; ok(stopped(W, "Am"), "finding 5: one karyotype outside R_d is a stop")
for (m in c("T", "N")) { W <- mkW(sprintf("b%02d", 1:40), list(K0 = 0, T = 1), set = "cpl", level = "str"); W$ER[1L, m] <- TRUE; ok(stopped(W, m, "cpl"), sprintf("finding 15: one engine error of %s in the coupling study is a stop", m))
  W$ER[1L, m] <- FALSE; W$CA[1L, m] <- "missing: failed_crash"; ok(stopped(W, m, "cpl"), sprintf("finding 15: one final failure of %s in the coupling study is a stop", m)) }
# finding 5: an engine error at a later day only, from records
ids <- sprintf("e%02d", 1:23); ql5 <- c(K0 = 0.5, U1 = 0.8, U2 = 0.8, U3 = 0.8, U4a = 0.8, U4b = 0.8, Am = 0.3, Ad = 0.3, N = 0.1, T = 1)
rr5 <- lapply(seq_along(ids), function(i) mk_record(mk_id(ids[i], 100L + i, "own", "iso", "lit2", "abm_karst", "yes"), "oracle", mk_target(ids[i]), ql5, list(engine26 = "U1")))
U5 <- ka4s_unit_table(rr5, mk_cells()); W5 <- ka4s_wide(U5); fs <- ka4s_failshare(W5)
ok(all(U5$status[U5$member == "U1" & U5$horizon == 11] == "ok") && all(U5$engine_error[U5$member == "U1"]) && fs$stop_S_A4_6[fs$member == "U1"] && fs$n_engine_error[fs$member == "U1"] == 23L, "finding 5: an engine error at day 26 only is counted")
# finding 1: item S with nothing, or less than planned, compared
rs <- mk_record(mk_id("syn_s", 101L, "own", "iso", "lit2", "abm_karst", "yes"), "oracle", mk_target("syn_s"), ql5); Us <- ka4s_unit_table(list(rs), mk_cells())
x <- ka4s_item_checks(list(rs), Us); ok(x$s_ok && all(x$table$n_units_planned == 3L) && all(x$table$n_units_compared == 3L) && setequal(x$table$member, c("K0", "U2", "Am", "Ad", "N", "T")), "finding 1, 2: every stored member, U2 among them, three horizons each")
bad <- rs; bad$item_s$compared <- FALSE; ok(!ka4s_item_checks(list(bad), Us)$s_ok, "finding 1: nothing compared is a FAIL")
bad <- rs; bad$item_s <- NULL; ok(!ka4s_item_checks(list(bad), Us)$s_ok, "finding 1: no item S rows at all is a FAIL")
bad <- rs; bad$item_s <- bad$item_s[!(bad$item_s$member == "Am" & bad$item_s$horizon == 26), ]; ok(!ka4s_item_checks(list(bad), Us)$s_ok, "finding 1: one horizon of three compared is a FAIL")
bad <- rs; bad$item_s <- bad$item_s[bad$item_s$member != "U2", ]; ok(!ka4s_item_checks(list(bad), Us)$s_ok, "finding 2: U2 not compared is a FAIL")
r0 <- mk_record(mk_id("syn_s", 101L, "own", "iso", "lit2", "abm_karst", "yes"), "oracle", mk_target("syn_s"), ql5, due = character(0))
ok(!ka4s_item_checks(list(r0), ka4s_unit_table(list(r0), mk_cells()))$s_ok, "finding 1: records whose stored score is not asked for do not pass")
rc <- mk_record(mk_id("syn_s", 101L, "cpl", "cpl", "lit2", "abm_karst", "no", "str"), "oracle", mk_target("syn_s"), ql5); rc$members$truth_valid <- TRUE
x <- ka4s_item_checks(list(rc), ka4s_unit_table(list(rc))); ok(x$s_ok && setequal(x$table$member, c("K0", "U2", "U3", "U4a", "U4b", "T")) && all(x$table$n_units_compared == 3L), "the coupling study: its own stored members are compared, U3 and U4 among them")
# finding A: the coupling study's stored scores by arm
cpl_rec <- function(d, arm, seeds = "old", ...) { x <- mk_record(mk_id(d, 101L, "cpl", "cpl", "lit2", "abm_karst", "no", "str", seeds), arm, mk_target(d), ql5, ...); x$members$truth_valid <- TRUE; x }
iS <- function(r) ka4s_item_checks(r, ka4s_unit_table(r))
two <- list(cpl_rec("syn_s", "oracle"), cpl_rec("syn_s", "default"))
x <- iS(two); tb <- x$table
ok(x$s_ok && setequal(two[[2L]]$item_s$member, "T") && all(tb$n_units_planned[tb$member %in% c("K0", "U2", "U3", "U4a", "U4b")] == 3L) && tb$n_units_planned[tb$member == "T"] == 6L && setequal(tb$member, c("K0", "U2", "U3", "U4a", "U4b", "T")),
   "finding A: a default arm without stored scores passes; T is compared in both arms")
bad <- two; bad[[1L]]$item_s <- bad[[1L]]$item_s[bad[[1L]]$item_s$member != "U3", ]; x <- iS(bad); ok(!x$s_ok && grepl("cpl U3: fewer or more compared than planned", x$lines[1L]), "finding A: an oracle arm with one stored score missing fails")
bad <- two; bad[[1L]] <- cpl_rec("syn_s", "oracle", due = character(0)); ok(!iS(bad)$s_ok, "finding A: an oracle arm whose unit record asks for none fails all the same")
bad <- two; bad[[2L]]$item_s <- NULL; x <- iS(bad); ok(!x$s_ok && grepl("cpl T: fewer or more compared than planned", x$lines[1L]), "finding A: T missing in the default arm fails")
x <- iS(c(two, list(cpl_rec("syn_t", "oracle", "new"), cpl_rec("syn_t", "default", "new")))); ok(x$s_ok && x$table$n_units_planned[x$table$member == "T"] == 6L && x$table$n_units_planned[x$table$member == "U2"] == 3L, "finding A: nothing is asked of the new seeds")
bad <- two; bad[[2L]] <- cpl_rec("syn_s", "default", due = c("T", "U2")); ok(iS(bad)$s_ok, "finding A: a comparison that was not asked for and agrees is no failure")
bad[[2L]]$item_s$abs_diff[bad[[2L]]$item_s$member == "U2" & bad[[2L]]$item_s$column == "log_score"] <- 1e-3; x <- iS(bad); ok(!x$s_ok && grepl("cpl U2: a comparison that was not asked for differs", x$lines[1L]), "finding A: one that differs still fails")
ok(identical(ka4s_item_checks(list(rs), Us)$table$n_units_planned, rep(3L, 6L)), "finding A: the own landscapes are as before")
bad <- rs; bad$item_d$n_compared <- 0; bad$item_d$n_equal <- 0; ok(any(grepl("item D .*not tested; pairs 0", ka4s_item_checks(list(bad), Us)$lines)), "finding 12: item D with no pair says `not tested`")
# finding 3: a check that was not made leaves it open
ro <- mk_record(mk_id("syn_s", 101L, "own", "iso", "lit2", "abm_karst", "yes"), "oracle", mk_target("syn_s"), ql5, list(absent = c("U1", "U2", "U3", "U4a", "U4b", "Am", "Ad", "N", "T")))
Wo <- ka4s_wide(ka4s_unit_table(list(ro), mk_cells())); ok(all(Wo$BAD[, "K0"]), "finding 3: a completed forecast whose check was not made is open")
# finding 4: the build choice with the other build open (23 bases, 16 records of one build pending)
b23 <- sprintf("%d", 101:123); v <- stats::qnorm(stats::ppoints(23L))
W <- mkW(b23, list(K0 = 0, U1 = 0.4 + v / 10, Am = -1 + v / 10, Ad = 0, T = 2, N = -1, P = -3))   # the build with no open record is the chosen one
W$BAD[1:16, "Am"] <- TRUE; W$OK[1:16, "Am"] <- FALSE
bd <- ka4s_builds(W); ya <- ka4s_build_values(W, ka4s_astar(W, bd), ka4s_aopen(W, bd)); sc <- ka4s_scope(W$UF, "own_pool3", rd1)
a4 <- ka4s_question(W, ya, "own_pool3", rd1, "A", "K0", "main", sc, ka4s_new_cache(), 2000L); b4 <- ka4s_question(W, ya, "own_pool3", rd1, "B", "U1", "main", sc, ka4s_new_cache(), 2000L)
ok(all(bd$table$build == "Ad") && all(bd$table$open_check) && a4$word == "not read" && a4$not_read_why == "check" && b4$word == "not read" && b4$not_read_why == "check", "finding 4: A and B on the chosen build are not read where either build has an open check")
ok(q1(W, "B", "U1", astar = "Ad")$word != "not read", "finding 4: the reading against one fixed build keeps its own rule")
# finding 10: places with an open check
W <- mkW(b23, list(K0 = 1 + v / 100, Am = 0, Ad = 0, T = 2, N = 0, P = -1)); W$BAD[1L, "K0"] <- TRUE
pl <- ka4s_place(W, ka4s_build_values(W, rep("Ad", 23L)), "own_pool3", rd1, ka4s_scope(W$UF, "own_pool3", rd1), ka4s_new_cache(), 500L)
ok(all(pl$place[pl$member == "K0"] == "not read") && all(pl$check_open[pl$member == "K0"]) && all(pl$place[pl$member == "U1" & pl$against == "P"] != "not read"), "finding 10: a place with an open check is not read")
# finding 11
rr1 <- ka4s_readings("own_r1"); ok(all(c("event_free", "event_with") %in% rr1$reading) && !("new10" %in% rr1$reading), "finding 11: r1 has the data with and without an event apart")
# finding 9: the largest advantage still allowed
cl <- data.frame(main_cell = TRUE, reading = "main", list = "main", cell = "own_pool3", question = c("A", "B", "B"), form = c("K0", "U1", "U2"), word = c("behind", "behind", "not read"), D = c(-0.2, -0.2, -0.2), D_low = -0.3, D_high = -0.05,
                 gamma = 1, gamma_low = 0.5, not_read_why = c("", "", "check"), depends_on_draw = FALSE, word_200k = NA_character_, n_valid_units = 10L, n_units = 10L, share_lost = 0)
cl <- rbind(cl, transform(cl[2L, ], form = "U3", word = "ahead", D = 0.2, D_low = 0.05, D_high = 0.3), transform(cl[2L, ], form = "U4a", word = "not decided", D = 0, D_low = -0.2, D_high = 0.2))
fl <- ka4s_first_lines(cl, 3L); t9 <- fl$text[fl$kind == "do_not_decide_cell"]
ok(grepl("0 (none) for KARST, 30% of the possible gain for alfak", t9[1L], fixed = TRUE) && !any(grepl("-[0-9.]+% of", t9)) && length(t9) == 3L, "finding 9: never a negative share; a cell with an open check gets no row")
ok(any(fl$text == "not final: 3 planned records are pending") && !any(ka4s_first_lines(cl)$kind == "not_final"), "remark 19: `not final` while a planned record is pending")
# finding B: the start marks
nm <- function(n) { f <- ka4s_first_lines(cl, 0L, NULL, n); f$text[f$kind == "no_marks"] }
ok(identical(nm(0L), KA4S$no_marks_text) && !length(nm(3L)) && !length(nm(NULL)), "finding B: the first lines say when no start marks were given")
# finding 8: the frame
spec_own <- function(arms_tab, arms_rec) list(name = "x/units.tsv", tab = data.frame(dataset_id = "d1", rate_id = "lit2", arms = arms_tab, group = "iso"),
                                              by_row = list(lapply(arms_rec, function(a) list(arm = a, id = data.frame(landscape_set = "own", dataset_id = "d1", rate_id = "lit2", group = "iso")))))
ok(length(ka4s_frame(list(spec_own("default;oracle", c("default", "oracle"))), small = TRUE)) == 1L, "finding 8: a complete small frame")
ok(grepl("its table row plans", err_msg(ka4s_frame(list(spec_own("default;oracle", "oracle")), small = TRUE))), "finding 8: an arm missing from a unit record")
ok(grepl("2828|the plan has", err_msg(ka4s_frame(list(spec_own("oracle", "oracle"))))), "finding 8: the own landscapes' counts")
spec_cpl <- function(nb, seeds_new = TRUE, twin = 15L, drop_event = "") {
  one <- function(l, ev, n, new) data.frame(dataset_id = sprintf("%s_%s_%02d", l, ev, seq_len(n)), rate_id = "lit2", arms = "oracle", base_seed = as.character(seq_len(n)), level = l, event = ev,
                                            seeds = if (new) rep(c("old", "new"), length.out = n) else rep("old", n))
  g <- expand.grid(l = KA4S$levels, ev = c("no", "yes"), stringsAsFactors = FALSE); g <- g[paste(g$l, g$ev) != drop_event, ]
  x <- do.call(rbind, c(lapply(seq_len(nrow(g)), function(i) one(g$l[i], g$ev[i], nb, seeds_new)), if (twin) list(one("hng", "no", twin, FALSE))))
  list(name = "y/units.tsv", tab = x, by_row = lapply(seq_len(nrow(x)), function(i) list(list(arm = "oracle", id = data.frame(landscape_set = "cpl", dataset_id = x$dataset_id[i], rate_id = "lit2", base_id = x$base_seed[i], level = x$level[i], event = x$event[i], seeds = x$seeds[i])))))
}
ok(length(ka4s_frame(list(spec_cpl(25L)))) == 12L, "finding 8: 25 base landscapes per level and event condition, and the twin's 15")
ok("frame, coupling data sets: old seeds 145 (of them the hinge twin 15), new seeds 120" %in% ka4s_frame(list(spec_cpl(25L))), "finding C: the data sets of the coupling frame, old and new apart")
ok(grepl("coupling level p0p00, event yes: 0 base landscapes, 25 planned", err_msg(ka4s_frame(list(spec_cpl(25L, drop_event = "p0p00 yes"))))), "finding 8: a level without its data with an event is refused")
ok(grepl("hinge twin: 0 old base landscapes", err_msg(ka4s_frame(list(spec_cpl(25L, twin = 0L))))), "finding 8: the twin left out is refused")
ok(length(ka4s_frame(list(spec_cpl(25L, twin = 0L)), data.frame(landscape_set = "cpl", level = "hng", planned_bases = "0", reason = "made-up: the twin was cut"))) == 12L, "finding 8: a twin that was cut, with the ruling")
ok(!grepl("cpl_", ka4s_first_lines(cl, 0L, data.frame(landscape_set = "cpl", level = "hng", planned_bases = "0", reason = "x"))$text[1L]) && !any(grepl("cpl_", ka4s_first_lines(cl, 0L, data.frame(landscape_set = "cpl", level = "hng", planned_bases = "0", reason = "x"))$text)), "finding 6: the twin has a plain name too")
ok(grepl("15 base landscapes, 25 planned", err_msg(ka4s_frame(list(spec_cpl(15L))))), "finding 8: 15 bases in place of 25 are refused")
ok(grepl("both the old and the new seeds", err_msg(ka4s_frame(list(spec_cpl(15L, FALSE))))), "finding 8: the old seeds alone are refused")
rul <- data.frame(landscape_set = "cpl", level = KA4S$levels, planned_bases = "15", reason = "made-up ruling")
ok(length(ka4s_frame(list(spec_cpl(15L, FALSE)), rul)) == 12L, "finding 8: a smaller plan with the main session's ruling")
ok(grepl("plan ruling", err_msg(ka4s_frame(list(spec_cpl(15L)), transform(rul, reason = "")))), "finding 8: a ruling without a reason is refused")
ok(any(ka4s_first_lines(cl, 0L, rul[1L, ])$kind == "plan_ruling"), "finding 8: the first lines say that a smaller plan was ruled")
ok(err_msg(ka4s_bind(list(data.frame(a = 1), data.frame(b = 1)))) != "", "tables with different columns are not bound")
# finding 14: input_missing
d14 <- "syn_s"; rm3 <- mk_record(mk_id(d14, 101L, "own", "iso", "lit2", "abm_karst", "yes"), "oracle", mk_target(d14), ql5, list(absent = "U3"))
rows14 <- data.frame(dataset_id = d14, arm = "oracle", method = "karst", variant = "F-L2d-U3", class = "input_missing")
u3 <- function(fit_class = NULL) { fr <- if (is.null(fit_class)) NULL else data.frame(dataset_id = d14, arm = kn_run2_arm_key("oracle", "lit2", "karst"), method = "karst", variant = "L2d-U3", class = fit_class)
  U <- ka4s_unit_table(list(rm3), mk_cells(), rows14, fr); U[U$member == "U3", ] }
ok(all(u3()$pending) && all(u3("oom")$pending), "finding 14: input_missing is pending without the fit's class, and while the fit's class is pending")
ok(!any(u3("failed_oom_top")$pending) && all(u3("failed_oom_top")$cause == "missing: failed_oom_top"), "finding 14: it is settled when the fit's class is final")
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
  if (lv[i] != "hng") add("cpl", sprintf("c%02d_%sE", b, lv[i]), 400L + b, "cpl", "lit2", "abm_alfak", "yes", lv[i], seeds, arms = "oracle")
  if (lv[i] == "hng" && b > 15L) frame[[length(frame)]] <- NULL                  # the twin has no new seeds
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
OWN_HASH <- ka4u_code_hash(MS, "units"); CPL_HASH <- strrep("c", 64L)
write_set <- function(set, lab, tamper = NULL) {
  root <- file.path(MS, "results_hpc", "l2d", lab); rows <- list()
  for (i in seq_along(recs[[set]])) {
    z <- recs[[set]][[i]]; d <- z$id$dataset_id; uid <- ka4u_units_id(d)
    r <- z$arms
    if (identical(d, tamper)) r[[1L]]$item_s$abs_diff[r[[1L]]$item_s$compared & r[[1L]]$item_s$column == "log_score"] <- 1e-3
    wrec(ka4u_units_file(root, "u1", z$id$rate_id, uid), list(format = KA4U$format, unit_id = uid, dataset_id = d, rate_id = z$id$rate_id, records = r, inputs = character(0), code_hash = if (set == "own") OWN_HASH else CPL_HASH, version = KA4U$version))
    rows[[i]] <- data.frame(task = i, row_id = uid, rate_id = z$id$rate_id, kind = "units", purpose = KA4U$purpose, dataset_id = d, split = "development", arms = paste(sort(vapply(z$arms, function(q) q$arm, "")), collapse = ";"),
                            group = z$id$group, base_seed = z$id$base_id, level = z$id$level, event = z$id$event, seeds = z$id$seeds, stringsAsFactors = FALSE)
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
ok(identical(ka4u_code_files("units"), ka4u_code_files_v2("units")) && all(c("R/kn_l2d_a4_score_Ver3.R", "R/kn_l2d_a4_score_lib_Ver3.R") %in% ka4u_code_files("score")) && !any(grepl("score(_lib)?_Ver2", ka4u_code_files("score"))), "the list of the unit step is unchanged; the list of the score names the third version")
h2 <- fresh(MS, "kn_l2d_a4_units_own_Ver2.R", "--code-hash"); ok(h2$status == 0L && identical(trimws(h2$out), OWN_HASH), "the units code hash the scorer asks for is the one the unit step writes")
prot <- file.path(MS, "protocol_a4s.txt")
writeLines(paste0(vapply(file.path(MS, ka4u_code_files("score")), function(z) digest::digest(file = z, algo = "sha256"), ""), "  ", ka4u_code_files("score")), prot)
spec <- function(lab) sprintf("results_hpc/l2d/%s,u1,results_hpc/l2d/%s/tables/tasks_l2d_a4o_units.tsv", lab, lab)
args_of <- function(out, stage = "inputs/l2d_cpl_fc_levels.tsv") c("--out", out, "--units", spec(lab_own), "--units", spec(lab_cpl), "--protocol", "protocol_a4s.txt", "--truth-cells", "inputs/cells.tsv",
                                                                   "--rows-file", "inputs/rows.tsv", "--dagger", "inputs/dagger.tsv", "--stagec-table", stage, "--units-code-hash", CPL_HASH)
no_dagger <- function(x) { i <- match("--dagger", x); x[-c(i, i + 1L)] }
run <- function(args, env = c("KN_L2D_TEST=1", "KN_L2D_TEST_SMALL=1")) fresh(MS, "kn_l2d_a4_score_Ver3.R", args, env)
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
  ok(any(grepl("item S .*PASS", ck)) && any(grepl("item D .*not tested; pairs 0", ck)) && any(grepl("stage C rows again .*PASS; 20 rows, 0 differing", ck)), "item S and stage C's 20 rows pass, item D has no pair here (finding 12) (the stored table made with stage C's own functions)")
  C <- rd("a4_cells.tsv"); Ln <- rd("a4_lines.tsv"); Ov <- rd("a4_overall.tsv"); Sg <- rd("a4_single.tsv"); Fl <- rd("a4_firstlines.tsv"); Pl <- rd("a4_place.tsv"); Pr <- rd("a4_pairs.tsv"); Bd <- rd("a4_builds.tsv"); Mi <- rd("a4_missing.tsv")
  Nm <- rd("a4_alfak_nomap.tsv"); Upb <- rd("a4_units_per_base.tsv")
  mc <- C[C$main_cell & C$reading == "main" & C$list == "main", ]
  ok(nrow(Ln) == 30L && nrow(mc) == 6L * 11L && all(nzchar(Ln$line)), "30 lines (6 main cells x 5 forms)")
  ok(all(Bd$build == "Ad"), "alfak-dev is chosen in every fold (it is the better build in the made-up data)")
  ok(Ov$answer[Ov$question == "B" & Ov$form == "U1"] == "Yes" && Ov$answer[Ov$question == "B" & Ov$form == "U2"] == "It depends on the landscape" && Sg$answer == "Yes" && Sg$forms == KA4S$names[["U1"]], "U1: Yes; U2: it depends; the single answer names U1")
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
  ok(!any(grepl("cpl_|own_|\\bU[0-9]|F-L2d", c(Ov$text, Sg$text, Ln$line, Fl$text))), "finding 6: no code of a set or form in any sentence")
  ok(any(grepl("frame, coupling level p0p25, event yes: 25 base landscapes of 25 planned", ck)) && any(grepl("frame, coupling hinge twin: 15 base landscapes of 15 planned", ck)) && any(grepl("completed forecasts with a check that was not made \\(check open\\): 0", ck)) && !any(grepl("^not final", ck)), "finding 8: the frame is printed; no check is left unmade; nothing pending")
  n_cpl <- function(s, lv = NULL) sum(vapply(frame, function(z) z$id$landscape_set == "cpl" && z$id$seeds == s && (is.null(lv) || z$id$level == lv), NA))
  ok(sprintf("frame, coupling data sets: old seeds %d (of them the hinge twin %d), new seeds %d", n_cpl("old"), n_cpl("old", "hng"), n_cpl("new")) %in% ck && n_cpl("old", "hng") == 15L, "finding C: checks.txt prints the data sets of the coupling frame")
  ok(any(grepl("^start marks \\(2.9\\): 1 marks given$", ck)) && !any(Fl$kind == "no_marks"), "finding B: the marks given are counted")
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
r7 <- run(args_of("out6"), c("KN_L2D_TEST=1", "KN_L2D_TEST_SMALL=1", "KN_SUPERSEDE=1")); ok(r7$status == 1L && grepl("KN_SUPERSEDE", r7$out), "KN_SUPERSEDE is refused")
tb <- file.path(MS, "results_hpc", "l2d", lab_own, "tables", "tasks_l2d_a4o_units.tsv"); file.copy(tb, paste0(tb, ".keep"))
x <- utils::read.delim(tb, colClasses = "character"); x$dataset_id[1L] <- "syn_sealed_dataset_id"; wtab(x, tb)
r8 <- run(args_of("out7")); ok(r8$status == 5L && !dir.exists(file.path(MS, "out7")), "a row that names a sealed id: the guard refuses (exit 5) and nothing is written"); if (r8$status != 5L) cat(r8$out, "\n")
file.copy(paste0(tb, ".keep"), tb, overwrite = TRUE)
# the own landscapes alone: the coupling cells are named as not read
r9 <- run(c("--out", "out8", "--units", spec(lab_own), "--truth-cells", "inputs/cells.tsv", "--rows-file", "inputs/rows.tsv", "--n-boot2", "1000"))
ok(r9$status == 0L && { o <- utils::read.delim(file.path(MS, "out8", "a4_overall.tsv"), quote = ""); all(o$K == 1L) && all(grepl(paste(KA4S$set_names[2:6], collapse = "; "), o$not_read, fixed = TRUE)) }, "the own landscapes alone: overall answers name the five sets not read")
if (r9$status != 0L) cat(r9$out, "\n")
cpl_args <- function(out, more = c("--stagec-table", "inputs/l2d_cpl_fc_levels.tsv"), hash = CPL_HASH, dagger = "inputs/dagger.tsv") c("--out", out, "--units", spec(lab_cpl), "--n-boot2", "1000", more, if (nzchar(hash)) c("--units-code-hash", hash), if (nzchar(dagger)) c("--dagger", dagger))
r10 <- run(cpl_args("out9"))
ok(r10$status == 0L && any(grepl("stage C rows again .*PASS; 20 rows", readLines(file.path(MS, "out9", "checks.txt")))), "the coupling study alone runs, with stage C's rows")
if (r10$status != 0L) cat(r10$out, "\n")
r10b <- run(cpl_args("out9b", "--without-stagec")); ok(r10b$status == 1L && grepl("unknown or incomplete argument: --without-stagec", r10b$out) && !dir.exists(file.path(MS, "out9b")), "finding 7: --without-stagec is refused")
r11 <- run(cpl_args("out10", character(0))); ok(r11$status == 1L && grepl("--stagec-table", r11$out), "finding 7: the coupling study's old seeds without the stored stage C table: refused")
r13 <- run(cpl_args("out10b", hash = strrep("d", 64L))); ok(r13$status == 1L && grepl("not written by the audited unit code", r13$out), "finding 13: another units code hash is refused")
r14 <- run(cpl_args("out10c", hash = "")); ok(r14$status == 1L && grepl("--units-code-hash", r14$out), "finding 13: the coupling study's units without the audited hash are refused")
# finding B: the marks file
r18 <- run(no_dagger(args_of("out15"))); ok(r18$status == 1L && grepl("give --dagger", r18$out) && !file.exists(file.path(MS, "out15", "a4_cells.tsv")), "finding B: both studies without --dagger: refused, no result table")
r19 <- run(cpl_args("out16", dagger = "")); ok(r19$status == 1L && grepl("give --dagger", r19$out), "finding B: the coupling study alone without --dagger: refused")
writeLines("form\tlevel\tseeds", file.path(MS, "inputs", "dagger_none.tsv"))
r20 <- run(cpl_args("out17", dagger = "inputs/dagger_none.tsv"))
ok(r20$status == 0L && any(grepl("^start marks \\(2.9\\): the file holds its header only: no marks were given$", readLines(file.path(MS, "out17", "checks.txt")))) &&
   any(utils::read.delim(file.path(MS, "out17", "a4_firstlines.tsv"), quote = "")$kind == "no_marks") && !any(utils::read.delim(file.path(MS, "out17", "a4_cells.tsv"), quote = "")$dagger), "finding B: a file with its header only: no marks, and checks.txt and the first lines say so")
if (r20$status != 0L) cat(r20$out, "\n")
# a planned record that is neither completed nor classified: not_readable and not read
r12 <- run(c("--out", "out11", "--units", spec(lab_own), "--truth-cells", "inputs/cells.tsv", "--n-boot2", "1000"))
ok(r12$status == 0L && { z <- utils::read.delim(file.path(MS, "out11", "a4_cells.tsv"), quote = ""); z <- z[z$cell == "own_pool3" & z$reading == "main" & z$list == "main", ]
   z$word[z$question == "C" & z$form == "U3"] == "not_readable" && z$word[z$question == "B" & z$form == "U3"] == "not read" && z$word[z$question == "B" & z$form == "U1"] == "better" }, "a planned record neither completed nor classified: C not_readable and B not read for that form only")
ok(r12$status == 0L && any(grepl("^not final: [0-9]+ planned records are pending", readLines(file.path(MS, "out11", "checks.txt")))) && any(utils::read.delim(file.path(MS, "out11", "a4_firstlines.tsv"), quote = "")$kind == "not_final"), "remark 19: checks.txt and the first lines say `not final`")
# finding 17: the same record classified in two rows files
r15 <- run(c("--out", "out12", "--units", spec(lab_own), "--truth-cells", "inputs/cells.tsv", "--rows-file", "inputs/rows.tsv", "--rows-file", "inputs/rows.tsv"))
ok(r15$status == 1L && grepl("LAST file of each table only", r15$out), "finding 17: a record in two rows files is refused")
# finding 8: a data set of the coupling study whose record lost an arm; the new seeds left out
fa <- ka4u_units_file(file.path(MS, "results_hpc", "l2d", lab_cpl), "u1", "lit2", ka4u_units_id("c01_str")); file.copy(c(fa, paste0(fa, ".run.tsv")), paste0(c(fa, paste0(fa, ".run.tsv")), ".keep"))
y <- readRDS(fa); y$records <- y$records[1L]; wrec(fa, y)
r16 <- run(cpl_args("out13")); ok(r16$status == 1L && grepl("its table row plans", r16$out) && !file.exists(file.path(MS, "out13", "a4_cells.tsv")), "finding 8: an arm missing from a unit record")
file.copy(paste0(c(fa, paste0(fa, ".run.tsv")), ".keep"), c(fa, paste0(fa, ".run.tsv")), overwrite = TRUE)
tc <- file.path(MS, "results_hpc", "l2d", lab_cpl, "tables", "tasks_l2d_a4o_units.tsv"); file.copy(tc, paste0(tc, ".keep"))
x <- utils::read.delim(tc, colClasses = "character"); wtab(x[x$seeds == "old", ], tc)
r17 <- run(cpl_args("out14")); ok(r17$status == 1L && grepl("frame is not complete", r17$out) && !file.exists(file.path(MS, "out14", "a4_cells.tsv")), "finding 8: the new seeds left out: refused")
file.copy(paste0(tc, ".keep"), tc, overwrite = TRUE)
}

# ============================================================ 3: static checks ============================================================================================
if (3L %in% sections) {
cat("== 3. static checks of the R files ==\n")
files <- file.path(study, c("R/kn_l2d_a4_units_lib_Ver2.R", "R/kn_l2d_a4_units_own_Ver2.R", "R/kn_l2d_a4_score_lib_Ver3.R", "R/kn_l2d_a4_score_Ver3.R"))
ok(all(vapply(files, function(f) !inherits(try(parse(f), silent = TRUE), "try-error"), NA)), "the four R files parse")
o <- suppressWarnings(system2(file.path(R.home("bin"), "Rscript"), c("--vanilla", shQuote(file.path(study, "R", "kn_split_guard_check.R")), shQuote(files)), stdout = TRUE, stderr = TRUE))
ok(is.null(attr(o, "status")) && any(grepl("0 do not", o)), sprintf("kn_split_guard_check.R: %s", utils::tail(o, 1L)))
o <- suppressWarnings(system2("bash", c(shQuote(file.path(study, "scripts", "kn_static_check.sh")), shQuote(c(files, file.path(study, "R", "tests", c("test_kn_l2d_a4_units_Ver3.R", "test_kn_l2d_a4_score_Ver3.R", "l2d_a4_fixtures_Ver3.R"))))), stdout = TRUE, stderr = TRUE))
ok(is.null(attr(o, "status")), "scripts/kn_static_check.sh on the R files and tests: exit 0"); if (!is.null(attr(o, "status"))) cat(o, sep = "\n")
# codetools: every global used by a function of the new files exists once the files the scripts source are loaded
env <- new.env(parent = globalenv())
for (f in c("kn_l2d_a4_score_Ver3.R", "kn_l2d_a4_units_own_Ver2.R", "kn_l2d_a4_units_lib_Ver2.R", "kn_l2d_a4_score_lib_Ver3.R")) sys.source(file.path(study, "R", f), envir = env)
extra <- new.env(); sys.source(file.path(study, "R", "kn_guard.R"), envir = extra)
have <- function(n) exists(n, envir = env) || exists(n, envir = extra) || n %in% c("KN_ALLOWED", "KN_OUT", "KN_STUDY")
missing <- unlist(lapply(ls(env, all.names = TRUE), function(n) { fn <- get(n, envir = env); if (!is.function(fn)) return(NULL); g <- codetools::findGlobals(fn); g <- g[!vapply(g, have, NA)]; if (length(g)) paste0(n, ": ", g) }))
ok(!length(missing), paste("codetools::findGlobals: no unknown global", paste(missing, collapse = "; ")))
}
cat(sprintf("\n%d passed, %d failed\n", n_ok, fails))
quit(status = if (fails) 1L else 0L)
