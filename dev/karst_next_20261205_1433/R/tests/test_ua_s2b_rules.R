# test_ua_s2b_rules.R -- line UA, stage 2B: check A3 (the hand-made cases of R/tests/ua_s2b_cases.tsv, written from the spec before the code, and every combination of words and states) and the
# scorer's rules on a made-up frame: keys, seeded distances, halves and classes, F-d on valid units, the default rate, controls apart, the naming. A new file. No record is read.
#
#   Rscript R/tests/test_ua_s2b_rules.R        R_LIBS: a karst library and alfakR. About a minute. KT_CODE: folder whose stage 2B files are tested (default: the study).

this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
KT_STUDY <- normalizePath(file.path(dirname(this), "..", ".."))
KT_CODE <- Sys.getenv("KT_CODE", KT_STUDY)
suppressPackageStartupMessages(library(digest))
source(file.path(KT_STUDY, "R", "tests", "kn_ua_s2a_test_lib.R"))
Sys.setenv(KN_STUDY = KT_STUDY)
source(file.path(KT_STUDY, "R", "kn_guard.R"))
if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
source(kt_code_path("R/kn_ua_s2b_lib.R"))
kua2b_load(KT_STUDY)
kn_split_guard_start()                                  # the made-up frames carry data set ids; no table is read
sys.source(kt_code_path("R/kn_ua_s2b_score.R"), globalenv())

# ---- A3: the hand-made cases ---------------------------------------------------------------------------------------------------------------------

cases <- utils::read.delim(file.path(KT_STUDY, "R", "tests", "ua_s2b_cases.tsv"), colClasses = "character", na.strings = "NA")
kt_ok("A3: the case table is the one written before the code (83 cases)", nrow(cases) == 83L && digest(file = file.path(KT_STUDY, "R", "tests", "ua_s2b_cases.tsv"), algo = "sha256") ==
        "bf887d7c4ad42d7ff987e9b91c8566eca9abbe5364d515d186f806f626c4de72")
two <- function(a, b) stats::setNames(c(a, b), KUB2B$main_sets)
part <- function(lo, hi, est, status = "ok") data.frame(estimate = est, lo = lo, hi = hi, status = status)
got <- vapply(seq_len(nrow(cases)), function(i) {
  k <- cases[i, ]; n <- function(x) suppressWarnings(as.numeric(x))
  switch(k$kind,
    name = { r <- kua2b_name(two(k$x1, k$x2), k$x3); paste(r$named, r$both_on_page, sep = "/") },
    judge = kua2b_judge(two(k$x1, k$x2), data.frame(id = "g", set = "s", state = k$x3))$verdict,
    fb = kua2b_st_fb(n(k$x1), n(k$x2)),
    major = kua2b_st_major(n(k$x1), n(k$x2), n(k$x3)),
    fd = kua2b_st_fd(n(k$x1), n(k$x2), k$x3 == "yes", n(k$x4)),
    fdd = kua2b_st_fdd(n(k$x2), n(k$x3)),
    signal = {
      p1 <- part(n(k$x1), n(k$x2), 0.1); p2 <- part(-0.4, n(k$x3), n(k$x4))
      if (k$x5 == "no1") p1 <- part(NA, NA, NA, "not read")
      if (k$x5 == "no2") p2 <- part(NA, NA, NA, "not read")
      s <- kub22_state52(p1, p2); paste(s$state, if (s$hangs == "-") "no" else "yes", sep = "/")
    },
    combine = kua2b_combine(c(k$x1, k$x2, k$x3)))
}, "")
for (kind in unique(cases$kind)) kt_ok(paste("A3 cases of kind", kind), { b <- cases$kind == kind & got != cases$expected; if (any(b)) print(data.frame(cases[b, ], got = got[b])); !any(b) })

words <- c("better", "worse", "no difference", "ahead", "behind", "not decided", "not read")
states <- KUB2B_STATES
g <- expand.grid(w1 = words, w2 = words, s = states, stringsAsFactors = FALSE)
nm <- lapply(seq_len(nrow(g)), function(i) kua2b_name(two(g$w1[i], g$w2[i]), g$s[i]))
kt_ok("A3: every combination of words and state of C2 names exactly one of C1, C2, nothing", all(vapply(nm, function(r) length(r$named) == 1L && r$named %in% c("C1", "C2", "nothing"), NA)))
kt_ok("A3: a word not read on a main set names nothing, whatever the state", all(vapply(nm[g$w1 == "not read" | g$w2 == "not read"], function(r) r$named == "nothing", NA)))
kt_ok("A3: C2 is named only with step-up words and all guardrails held",
      all((vapply(nm, function(r) r$named == "C2", NA)) == (g$s == "holds" & (g$w1 == "better" | g$w2 == "better") & g$w1 %in% c("better", "ahead") & g$w2 %in% c("better", "ahead"))))
j <- lapply(seq_len(nrow(g)), function(i) kua2b_judge(two(g$w1[i], g$w2[i]), data.frame(id = "g", set = "s", state = g$s[i])))
v <- vapply(j, function(r) r$verdict, "")
kt_ok("A3: every combination has exactly one verdict", all(v %in% c("verified on development data", "not verified", "not verified, not readable")))
kt_ok("A3: verified only when better on both and no guardrail broken or unreadable", all((v == "verified on development data") == (g$w1 == "better" & g$w2 == "better" & g$s == "holds")))
kt_ok("A3: every case that is not verified lists a reason", all(vapply(j[v != "verified on development data"], function(r) length(r$reasons) >= 1L, NA)))

# ---- a made-up frame ------------------------------------------------------------------------------------------------------------------------------

days <- c(11, 26, 70)
noise <- function(i, k) ((i * 0.6180339887 + k * 0.4142135623) %% 1) - 0.5
# 7 bases a set, 3 data sets a base. `shift`: named vector of what a configuration adds to K0 at the true rate and at the default rate.
make_recs <- function(shift = list(true = c(K0m = 0.15, `F1b-m` = 0.6), default = c(K0m = 0.15, `F1b-m` = 0.6)), drop_score = function(set, i, arm, fit) character(0)) {
  recs <- list(); i <- 0L
  for (set in c(KUB2B$main_sets, KUB2B$bg_sets)) for (b in 1:7) for (r in 1:3) {
    i <- i + 1L
    truth <- stats::setNames(c(1 + noise(i, 1), 2 + noise(i, 2), 3 + noise(i, 3)), days)
    mem <- do.call(rbind, lapply(c("true", "default"), function(fit) {
      arms <- if (fit == "true") c("K0", "N", "T", "K0m", "F1b-m") else paste0(c("K0", "N", "K0m", "F1b-m"), "+default")
      do.call(rbind, lapply(seq_along(arms), function(a) {
        base <- sub("\\+default$", "", arms[a])
        k0 <- -3 + 0.1 * b + 0.05 * noise(i, 7) + (if (fit == "default") -0.02 else 0)
        add <- switch(base, K0 = 0, N = -0.3, T = 1, shift[[fit]][[base]] + 0.02 * noise(i + a, 5))
        good <- base %in% c("K0m", "F1b-m")
        m <- data.frame(horizon = days, arm = arms[a], engine = "abm5", fit = fit, scored = TRUE, status = "ok", log_score = k0 + add, per_major = 0.02 + 0.001 * r, start_share = 0.5,
                        lost = NA_real_, n_live = NA_integer_, n_draw = NA_integer_, fm_ok = TRUE, d_true = unname(truth), stringsAsFactors = FALSE)
        m$d_own <- unname(truth) * (if (good) 1 else 0) + 0.3 * c(noise(i, a + 11), noise(i, a + 13), noise(i, a + 17)) + (if (good) 0 else c(noise(i, a + 23), noise(i, a + 29), noise(i, a + 31)))
        m$d_all <- m$d_own; m$d_still <- m$d_true; m$d_true_own <- m$d_true; m$d_score <- 0.5 + 0.01 * a
        m$log_score[m$horizon %in% drop_score(set, i, arms[a], fit)] <- NA_real_
        m$d_error <- NA_character_
        m
      }))
    }))
    state <- unique(mem[, c("arm", "engine", "fit")]); state$completed <- TRUE; state$run_status <- "ok"; state$message <- NA_character_; state$n_map_out <- 0
    recs[[i]] <- list(dataset_id = sprintf("d%03d", i), pilot_set = set, base_seed = paste0(set, "_b", b), design_id = "T2-i1-d1", condition_id = "c1", generator = "made_up",
                      rate_id = paste0("lit", r), members = mem, state = state, n_major = 1, truth_valid = stats::setNames(rep(TRUE, 3L), days), kh = NULL)
  }
  recs
}
info_of <- function(recs) do.call(rbind, lapply(seq_along(recs), function(i) {
  r <- recs[[i]]; s <- r$pilot_set; own <- s != "held_cpl_old15"; k <- (i - 1L) %% 3L
  data.frame(dataset_id = r$dataset_id, set = s, ua_half = if (grepl("^all_bg", s) && i %% 3L == 0L) "heldout" else if (grepl("^all_bg", s)) "pilot" else "heldout",
             coupled = if (own) "no" else "yes", group = if (own) c("iso", "chr", "ctx")[k + 1L] else "cpl", rate_id = r$rate_id, level = if (own) NA else c("str", "m0p50")[1L + ((i %/% 2L) %% 2L)],
             event = if (i %% 2L) "yes" else "no", stringsAsFactors = FALSE)
}))
frame <- function(recs) kub22_frame(recs, NULL)
NB <- 200L
score <- function(recs, info = info_of(recs)) kua2b_score_core(frame(recs), NULL, recs, info, NB)
of <- function(t, ...) { a <- list(...); k <- rep(TRUE, nrow(t)); for (n in names(a)) k <- k & t[[n]] %in% a[[n]]; t[k, , drop = FALSE] }
dec <- function(F, item, set = NULL) { x <- F$ua_decision; x <- x[x$item == item & (if (is.null(set)) TRUE else x$set == set), ]; x$value }

recs <- make_recs(); info <- info_of(recs)
seen <- new.env(); seen$keys <- character(0)
orig_stat <- ka4s_stat; orig_rho <- fm_boot_indices
assign("ka4s_stat", function(base, s, g, key, ...) { seen$keys <- c(seen$keys, key); orig_stat(base, s, g, key, ...) }, globalenv())
assign("fm_boot_indices", function(base, key, ...) { seen$keys <- c(seen$keys, key); orig_rho(base, key, ...) }, globalenv())
F <- score(recs, info)
assign("ka4s_stat", orig_stat, globalenv()); assign("fm_boot_indices", orig_rho, globalenv())

kt_block("keys", {
  k <- unique(seen$keys)
  kt_ok("keys: every resample key of the scoring starts with UA|2B| (Wasserstein seeds are not here)", length(k) > 50L && all(startsWith(k, "UA|2B|")))
  kt_ok("keys: the key of a comparison", kub22_key("s", "abm5", "a", "b") == "UA|2B|s|abm5|a-b" && kub22_new_key("s", "abm5", "a") == "UA|2B|s|abm5|a")
  body_text <- paste(unlist(lapply(c("kub22_d_i", "kub22_tables_of", "kub22_readings", "kub22_kh_table"), function(n) deparse(body(get(n, globalenv()))))), collapse = "\n")
  kt_ok("keys: no UA|2A or UA|2A2 is left in the frozen functions that write keys", !grepl("UA\\|2A", body_text) && grepl("UA\\|2B", body_text))
})

kt_block("stored distances and the old keys", {
  kt_ok("main scoring: every signal from all starting cells is on seeded distances", nrow(F$ua_fig2d) > 0L && all(F$ua_fig2d$distances == "seeded"))
  kt_stops("the old key words are refused in main mode", kua2b_keys("old", "main"), "never in main mode")
  kua2b_keys("old", "test"); a <- kub22_key("s", "abm5", "K0", "N"); kua2b_keys("2B")
  kt_ok("check A2 (test mode): the old key word of 2A-1 numbers, and back", a == "UA|2A|s|abm5|K0-N" && startsWith(kub22_key("s", "abm5", "K0", "N"), "UA|2B|"))
})

kt_block("naming on the made-up frame", {
  kt_ok("C2 far better than C1 and all guardrails held: C2 is named, on both main sets", dec(F, "named") == "C2" && all(dec(F, "word C2-C1", KUB2B$main_sets[1L]) == "better") &&
          dec(F, "word C2-C1", KUB2B$main_sets[2L]) == "better")
  g <- F$ua_guardrails
  kt_ok("guardrails: every row of part 4 for both configurations", nrow(g) == 2L * (2L + 2L + 4L + 2L + 2L) && all(g$state == "holds"))
  kt_ok("verdict: verified on development data, the named route above neutral", dec(F, "verdict") == "verified on development data" && all(dec(F, "against neutral, true rate") == "above"))
  swapped <- score(make_recs(list(true = c(K0m = 0.6, `F1b-m` = 0.15), default = c(K0m = 0.6, `F1b-m` = 0.15))))
  kt_ok("C1 better than C2: C1 is named", dec(swapped, "named") == "C1")
  kt_ok("C2 - C1 of the swapped frame has the other sign", all(of(swapped$ua_diff, arm = "F1b-m", ref = "K0m")$D < 0) && all(of(F$ua_diff, arm = "F1b-m", ref = "K0m")$D[of(F$ua_diff, arm = "F1b-m", ref = "K0m")$set %in% KUB2B$main_sets] > 0))
})

kt_block("tables and the default rate", {
  d <- of(F$ua_diff, arm = "K0m+default", ref = "K0+default")
  kt_ok("default rate: C - K0 on the four sets, no T, no gamma, words from ahead, behind, not decided", nrow(d) == 4L && all(is.na(d$gamma)) && all(d$word %in% c("ahead", "behind", "not decided")))
  kt_ok("default rate: no arm T+default and no pair that mixes the two rates", !any(grepl("^T\\+", c(F$ua_diff$arm, F$ua_diff$ref))) && all(grepl("+default", F$ua_diff$arm, fixed = TRUE) == grepl("+default", F$ua_diff$ref, fixed = TRUE)))
  kt_ok("default rate: values without a T are not read as a score of 0 (difference of the two arms)", {
    W <- frame(recs); x <- kub22_common(W, KUB2B$main_sets[1L], "abm5", c("K0m+default", "K0+default", "N+default"))
    s <- tapply(x[[1L]]$ls - x[[2L]]$ls, x[[1L]]$base, mean)
    abs(of(d, set = KUB2B$main_sets[1L])$D - stats::median(s)) < 1e-12 })
  kt_ok("tables of part 6 are there", all(c("ua_diff", "ua_diff_by_day", "ua_guardrails", "ua_guard52", "ua_decision", "ua_sel", "ua_sel_by_day", "ua_d_i", "ua_per_major", "ua_w1", "ua_w1_diff",
                                            "ua_start_share", "ua_ls", "ua_fig2d", "ua_fig2d_by_day", "ua_by_rate", "ua_by_landscape", "ua_beside_design", "ua_controls_by_half", "ua_counts", "ua_failures",
                                            "ua_no_distance", "ua_close_pairs") %in% names(F)))
  kt_ok("by rate: the own main set only", all(F$ua_by_rate$set == KUB2B$main_sets[1L]))
})

kt_block("F-d is read at the default rate at the default rate", {
  r2 <- make_recs(list(true = c(K0m = 0.15, `F1b-m` = 0.6), default = c(K0m = -0.5, `F1b-m` = -0.5)))
  G <- score(r2)
  x <- G$ua_guardrails[startsWith(G$ua_guardrails$id, "F-d default"), ]
  kt_ok("F-d default: an interval wholly below 0 at the default rate is broken although the true rate is above", all(x$state == "broken") && nrow(x) == 4L)
  kt_ok("F-d default broken: C2 is not named, C1 is", dec(G, "named") == "C1" && dec(G, "verdict") == "not verified")
})

kt_block("F-d counts valid units only", {
  # days of the invalid truth carry no score: 1 of 3 days of every data set of one set is invalid and without a score
  r3 <- lapply(make_recs(), function(r) { if (r$pilot_set == KUB2B$main_sets[1L]) { r$truth_valid[["70"]] <- FALSE; r$members$log_score[r$members$horizon == 70] <- NA_real_ }; r })
  W <- frame(r3); n <- kua2b_fd_counts(W, KUB2B$main_sets[1L], "K0m")
  kt_ok("F-d: invalid units are not missing units", n$valid == 42L && n$missing == 0L)
  # 6 of 63 valid units without a score: broken
  r4 <- make_recs(drop_score = function(set, i, arm, fit) if (set == KUB2B$main_sets[1L] && arm == "K0m" && i %in% 1:4) c(11, 26) else numeric(0))
  n <- kua2b_fd_counts(frame(r4), KUB2B$main_sets[1L], "K0m")
  kt_ok("F-d: more than 5% of the valid units without a score is broken", n$missing == 8L && kua2b_st_fd(n$valid, n$missing, n$bad, n$n_base) == "broken")
})

kt_block("controls are read apart, classes and halves are joined to the right data sets", {
  r5 <- make_recs()
  for (i in seq_along(r5)) if (r5[[i]]$pilot_set == "all_bg-G") r5[[i]]$members$log_score[r5[[i]]$members$arm %in% c("K0m", "F1b-m")] <- r5[[i]]$members$log_score[r5[[i]]$members$arm %in% c("K0m", "F1b-m")] - 2
  G <- score(r5)
  fb <- G$ua_guardrails[startsWith(G$ua_guardrails$id, "F-b") & G$ua_guardrails$C == "K0m", ]
  kt_ok("F-b: control A broken, control B holds (not pooled)", fb$state[fb$set == "all_bg-G"] == "broken" && fb$state[fb$set == "all_bg-MG"] == "holds")
  W <- frame(recs)
  val <- function(set, ids) { x <- kub22_common(W, set, "abm5", c("K0m", "K0", "N", "T")); k <- x$K0m$dataset_id %in% ids; stats::median(tapply((x$K0m$ls - x$K0$ls)[k], x$K0m$base[k], mean)) }
  s <- KUB2B$main_sets[1L]
  iso <- info$dataset_id[info$set == s & info$group == "iso"]
  b <- of(F$ua_by_landscape, set = s, class = "iso", arm = "K0m", ref = "K0", rate = "true")
  kt_ok("by landscape: the class iso is the data sets of that class", nrow(b) == 1L && b$n_data_sets == length(iso) && abs(b$D - val(s, iso)) < 1e-12)
  s2 <- KUB2B$main_sets[2L]
  cl <- info$dataset_id[info$set == s2 & info$level == "str" & info$event == "yes"]
  b <- of(F$ua_by_landscape, set = s2, class = "str:event_yes", arm = "K0m", ref = "K0", rate = "true")
  kt_ok("by landscape: coupled class by level and event", nrow(b) == 1L && b$n_data_sets == length(cl) && abs(b$D - val(s2, cl)) < 1e-12)
  h <- info$dataset_id[info$set == "all_bg-G" & info$ua_half == "heldout"]
  c1 <- of(F$ua_controls_by_half, set = "all_bg-G:heldout", arm = "K0m", ref = "K0")
  c2 <- of(F$ua_controls_by_half, set = "all_bg-G:pilot", arm = "K0m", ref = "K0")
  kt_ok("controls by half: held-out and pilot data sets apart", c1$n_data_sets == length(h) && c2$n_data_sets == sum(info$set == "all_bg-G") - length(h) && abs(c1$D - val("all_bg-G", h)) < 1e-12)
})

kt_block("alfak", {
  W <- frame(recs)
  members_of <- function(d, rate) do.call(rbind, lapply(KUB2B$alfak, function(m) data.frame(member = m, horizon = days, status = if (d == "d001") "no forecast" else "ok", log_score = -5)))
  Walf <- rbind(W, kua2b_alfak_rows(W, members_of))
  t <- kua2b_alfak_table(Walf, NB, ka4s_new_cache())
  x <- of(t, set = KUB2B$main_sets[1L], arm = "K0m", ref = "Am")
  kt_ok("alfak: C1 - alfak main, units with a score of both sides, the data sets without an alfak forecast counted", nrow(x) == 1L && x$n_without_alfak == 1L && x$n_data_sets == 20L && x$D > 0)
  kt_ok("alfak: both builds and both rates, three arms", setequal(paste(t$arm, t$ref), c(paste(rep(c("K0m", "F1b-m", "K0"), each = 2), c("Am", "Ad")), paste0(rep(c("K0m", "F1b-m", "K0"), each = 2), "+default ", c("Am", "Ad"), "+default"))))
})

kt_block("refusals that need no record (A4)", {
  kt_stops("old-key switch in main mode", kua2b_keys("old", "main"), "main mode")
  kt_stops("a path of 2A-1", kua2b_no_old("x/results_hpc/ua/ua_s2a_20261225/maps"), "stage 2A-1 or 2A-2")
  kt_stops("a path of 2A-2", kua2b_no_old(list(a = "results_hpc/ua/ua_s2a2_20261226")), "stage 2A-1 or 2A-2")
  kt_ok("a path of 2B passes", isTRUE(kua2b_no_old("results_hpc/ua/ua_s2b_20260101")))
  kt_stops("test mode: a held-out id is refused before any file", kua2b_refuse_ids(c("a", "h"), "a"), "no file opened")
  kt_stops("a label of another form", kua2b_root(KT_STUDY, "results_hpc/ua/ua_s2a_20261225"), ".")
})

quit(status = if (kt_done() == 0L) 0L else 1L)
