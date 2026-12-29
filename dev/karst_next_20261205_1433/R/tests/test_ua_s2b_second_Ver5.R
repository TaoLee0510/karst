# Ver5 (briefs/UA_2B.1e_fix.md): from R/tests/test_ua_s2b_second_Ver4.R (sha256 487b06ce673c63a091c3035b584e40c77a7cea32f6613f140c4f8a54e8b3427f).
# Expectations of Ver4 that used the withdrawn unit rule at the default rate are changed to the ruling.
# Ver4 (briefs/UA_2B.1d_fix.md): from R/tests/test_ua_s2b_second_Ver3.R (sha256 4dbef9e5d5f85ed4b3b71c331b8976c0f7587c43958ea5633eb21eae966090a8).
# One older expectation changed by the ruling: ua_no_distance now holds the +default arms.
# Ver3 (briefs/UA_2B.1c_fix.md): from R/tests/test_ua_s2b_second_Ver2.R (sha256 6f32dee15f0e5c3df549d041b7118847e88ffd930c00792e17b8a7bea36ac6a6).
# Ver2 (rulings of main, briefs/UA_2B.1b_answers.md, point 4): from R/tests/test_ua_s2b_second.R (sha256 fdfb64989e460bc6233eb614b52498d981652911b1eb435b1200442aa98b679e).
# test_ua_s2b_second_Ver2.R -- made-up records only for R/kn_ua_s2b_second_Ver2.R. Every expected value is set by construction or worked out by hand from
# design/D_UA_STAGE2B_r3.md. usage (from the study folder): Rscript R/tests/test_ua_s2b_second_Ver2.R. No real record is read.
suppressPackageStartupMessages(library(digest))
for (f in c("R/kn_run2_lib.R", "R/kn_measures.R", "R/kn_forecast_measures.R")) sys.source(f, envir = globalenv())
sys.source("R/kn_split_guard.R", envir = globalenv())
kn_split_guard_start()
Sys.setenv(U3_NO_MAIN = "1")
PROG <- "R/kn_ua_s2b_second_Ver5.R"
n_pass <- 0L; n_fail <- 0L
ok <- function(x, label) { if (isTRUE(x)) n_pass <<- n_pass + 1L else { n_fail <<- n_fail + 1L; cat("FAIL:", label, "\n") } }
near <- function(a, b, tol = 1e-12) length(a) == length(b) && length(a) > 0L && !anyNA(a) && !anyNA(b) && all(abs(a - b) <= tol)
# the program in an environment of its own; `edits` = list of c(old text, new text): a planted defect
load_prog <- function(edits = list()) {
  s <- paste(readLines(PROG, warn = FALSE), collapse = "\n")
  for (e in edits) { if (!grepl(e[1L], s, fixed = TRUE)) stop("planted defect: text not found: ", e[1L]); s <- gsub(e[1L], e[2L], s, fixed = TRUE) }
  env <- new.env(parent = globalenv())
  eval(parse(text = s), envir = env)
  env$U3$n_boot <- 300L
  env
}

# ---- the made-up study ------------------------------------------------------------------------------------------------------
# log score of an arm = K0 + offset. K0 = -3 + base effect (true rate), -4 + base effect (default rate).
made_meta <- function() {
  own <- expand.grid(k = 1:3, b = 1:9)
  own <- data.frame(dataset_id = sprintf("o%d_%d", own$b, own$k), set = "held_own_pool3", base = 100 + own$b, rate_id = paste0("lit", own$k),
                    group = c("iso", "chr", "ctx")[(own$b - 1) %/% 3 + 1], level = "-", event = "no", half = "heldout")
  cp <- expand.grid(k = 1:4, b = 1:7)
  cp <- data.frame(dataset_id = sprintf("c%d_%d", cp$b, cp$k), set = "held_cpl_old15", base = 200 + cp$b, rate_id = "lit2", group = "cpl",
                   level = c("str", "str", "m0p50", "m0p50")[cp$k], event = c("no", "yes", "no", "yes")[cp$k], half = "heldout")
  ct <- function(set, p, b0) data.frame(dataset_id = sprintf("%s%d_%d", p, rep(1:6, each = 2), 1:2), set = set, base = b0 + rep(1:6, each = 2), rate_id = "lit1",
                   group = "bg", level = "-", event = "no", half = rep(c("heldout", "pilot"), each = 6))
  rbind(own, cp, ct("all_bg-G", "g", 300), ct("all_bg-MG", "m", 400))
}
INVALID <- sprintf("c%d_1", 1:6)          # day 70 has no valid truth; C2 has no score there
made_record <- function(m, i, rate) {
  r <- m[i, ]
  own <- r$set == "held_own_pool3"; cpl <- r$set == "held_cpl_old15"
  k0 <- (if (rate == "true") -3 else -4) + (r$base %% 10) / 10
  off <- if (rate == "true") {
    if (own) c(K0 = 0, N = -.3, T = 1, "K0m" = .2, "F1b-m" = .5) else if (cpl) c(K0 = 0, N = -.3, T = 1, "K0m" = .2, "F1b-m" = if (r$event == "no") .5 else .7) else
      if (r$set == "all_bg-G") c(K0 = 0, N = -.3, T = 1, "K0m" = 0, "F1b-m" = 0) else c(K0 = 0, N = -.3, T = 1, "K0m" = -.01, "F1b-m" = -.01)
  } else c(K0 = 0, N = -.2, "K0m" = -.4, "F1b-m" = .1)
  if (rate == "true" && r$half == "pilot") off[["N"]] <- -.35
  arms <- if (rate == "true") names(off) else paste0(names(off), "+default")
  x <- which(m$dataset_id == r$dataset_id)
  mem <- do.call(rbind, lapply(seq_along(off), function(j) {
    a <- names(off)[j]
    day <- c(11, 26, 70)
    d_true <- x + day / 100
    d_own <- if (a == "N") rep(0.5, 3) else d_true
    pm <- if (a == "K0m" && cpl) .11 else if (a == "F1b-m") .104 else .10
    y <- data.frame(arm = arms[j], engine = "abm5", horizon = day, scored = TRUE, status = "ok", log_score = k0 + off[[j]], per_major = pm, start_share = .5, fm_ok = TRUE,
                    d_true = d_true, d_all = d_own, d_own = d_own, d_still = 0, d_true_own = d_true, d_score = 1 - off[[j]] / 10)
    if (a == "F1b-m" && r$dataset_id %in% INVALID) { y$status[3L] <- "fail"; y$log_score[3L] <- NA }
    y
  }))
  state <- data.frame(arm = arms, engine = "abm5", completed = TRUE, run_status = "ok", message = "", n_map_out = 0L)
  if (rate == "true" && r$dataset_id == "o1_1") { state$run_status[state$arm == "F1b-m"] <- "failed"; state$message[state$arm == "F1b-m"] <- "mean level not positive" }
  kh <- do.call(rbind, lapply(arms, function(a) data.frame(arm = a, horizon = c(11, 26, 70), version = "map", nodes = "all", n_S = 3L, C = .5, Kh = .1, Kh_eq = .2, n_nofinite = 0L)))
  list(dataset_id = r$dataset_id, base_seed = r$base, pilot_set = r$set, design_id = "T2-i2-d1", rate_id = r$rate_id, n_major = 2, land_valid = TRUE,
       generator = "g", condition_id = "c", members = mem, state = state, truth_valid = c("11" = TRUE, "26" = TRUE, "70" = !r$dataset_id %in% INVALID), kh = kh)
}
# alfak: Am = Ad = K0 - 0.1 (true rate), K0 + 0.2 (default rate); no score for o1_2
made_alfak <- function(m) do.call(rbind, lapply(seq_len(nrow(m)), function(i) {
  b <- (m$base[i] %% 10) / 10
  do.call(rbind, lapply(c("true", "default"), function(rt) do.call(rbind, lapply(c("Am", "Ad"), function(mm) {
    s <- if (rt == "true") -3.1 + b else -3.8 + b
    miss <- m$dataset_id[i] == "o1_2"
    data.frame(dataset_id = m$dataset_id[i], rate = rt, member = mm, horizon = c(11, 26, 70), status = if (miss) "fail" else "ok", log_score = if (miss) NA_real_ else s)
  }))))
}))
META <- made_meta()
ALF <- made_alfak(META)
RT <- lapply(seq_len(nrow(META)), function(i) made_record(META, i, "true"))
RD <- lapply(seq_len(nrow(META)), function(i) made_record(META, i, "default"))
run_all <- function(E) {
  cells <- stats::setNames(character(0), character(0))
  Dt <- E$u3_keep_arms(E$u3_prepare(RT, cells), E$U3$arms_true)
  Dd <- E$u3_keep_arms(E$u3_prepare(RD, cells), E$U3$arms_def)
  E$u3_all(Dt, Dd, META[, setdiff(names(META), "base")], ALF)
}
pick <- function(x, ...) { c0 <- list(...); for (n in names(c0)) x <- x[x[[n]] %in% c0[[n]], , drop = FALSE]; x }
item <- function(R, it, set = "-") R$ua_decision$value[R$ua_decision$item == it & R$ua_decision$set == set]
gstate <- function(R, C, id, set) pick(R$ua_guardrails, C = C, id = id, set = set)$state
OWN <- "held_own_pool3"; CPL <- "held_cpl_old15"
ID_FB <- "F-b log score C-K0, lower end"; ID_PM <- "error at frequent karyotypes"; ID_FD <- "F-d records without a score or failing fm_check_run"
ID_DF <- "F-d default rate, C-K0 upper end"; ID_SG <- "4.2 selection signal"

# ---- checks of the chain, by name (each planted defect must break one) -------------------------------------------------------
checks <- list(
  diff = function(R) {
    a <- pick(R$ua_diff, set = OWN, arm = "F1b-m", ref = "K0m"); b <- pick(R$ua_diff, set = CPL, arm = "F1b-m", ref = "K0m")
    near(c(a$D, a$lo, a$hi, a$gamma, b$D), c(.3, .3, .3, .8, 4.5 / 11)) && a$word == "better" && b$word == "better" && a$n_base == 9 && b$n_base == 7 && a$req },
  diff_rows = function(R) { x <- pick(R$ua_diff, set = OWN); sum(x$req) == 14L && all(x$req[x$arm == "F1b-m" & x$ref == "K0m"]) && !any(x$req[x$arm == "N"]) },
  default_words = function(R) {
    a <- pick(R$ua_diff, set = OWN, arm = "F1b-m+default", ref = "K0+default"); b <- pick(R$ua_diff, set = OWN, arm = "K0m+default", ref = "K0+default")
    near(c(a$D, b$D), c(.1, -.4)) && is.na(a$gamma) && a$word == "ahead, size open" && b$word == "behind, size open" && !any(grepl("T", R$ua_diff$ref[grepl("\\+", R$ua_diff$arm)])) },
  guard = function(R) {
    gstate(R, "C1", ID_FB, "all_bg-G") == "holds" && gstate(R, "C1", ID_FB, "all_bg-MG") == "holds" && gstate(R, "C1", ID_PM, CPL) == "broken" &&
      gstate(R, "C1", ID_PM, OWN) == "holds" && gstate(R, "C2", ID_PM, CPL) == "holds" && gstate(R, "C1", ID_DF, OWN) == "broken" && gstate(R, "C2", ID_DF, OWN) == "holds" &&
      gstate(R, "C2", ID_SG, OWN) == "holds" && gstate(R, "C2", ID_SG, CPL) == "holds" && gstate(R, "C2", ID_FD, CPL) == "holds" },
  guard_values = function(R) {
    a <- pick(R$ua_guardrails, C = "C1", id = ID_DF, set = OWN); b <- pick(R$ua_guardrails, C = "C2", id = ID_SG, set = OWN)
    f <- pick(R$ua_guardrails, C = "C1", id = ID_FB, set = "all_bg-G"); g <- pick(R$ua_guardrails, C = "C1", id = ID_FB, set = "all_bg-MG")
    p <- pick(R$ua_guardrails, C = "C1", id = ID_PM, set = CPL); d <- pick(R$ua_guardrails, C = "C2", id = ID_FD, set = CPL)
    near(c(a$value, b$value, f$value, g$value, p$value, p$bound, d$value), c(-.4, 1, 0, -.01, .11, .105, 0)) && f$n_base == 6 && d$n_units == 78 && b$n_units == 81 },
  decision = function(R) {
    item(R, "guardrails C1") == "broken" && item(R, "guardrails C2") == "holds" && item(R, "naming step") == "5" && item(R, "named") == "C2" &&
      item(R, "verdict") == "verified on development data" && item(R, "both words of C2-C1 on the first page") == "no" &&
      item(R, "word C2-C1", OWN) == "better" && item(R, "against neutral, true rate", CPL) == "above" && item(R, "against neutral, default rate", OWN) == "above" &&
      item(R, "F-d default rate of the named") == "holds" && sum(R$ua_decision$item == "F-d default rate of the named") == 1L && item(R, "word C-K0, default rate", CPL) == "ahead, size open" },
  landscape = function(R) {
    x <- pick(R$ua_by_landscape, set = CPL, rate = "true", arm = "F1b-m", ref = "K0m")
    a <- x[x$class == "str:event_no", ]; b <- x[x$class == "str:event_yes", ]
    y <- pick(R$ua_by_landscape, set = OWN, rate = "true", arm = "K0m", ref = "K0")
    nrow(x) == 4L && near(c(a$D, b$D), c(.3, .5)) && a$n_data_sets == 7 && a$n_base == 7 && near(c(a$lo, b$hi), c(.3, .5)) &&
      nrow(y) == 12L && y$n_base[y$class == "iso"] == 3 && is.na(y$lo[y$class == "iso"]) && y$n_base[y$class == "iso:lit1"] == 3 && y$n_data_sets[y$class == "iso"] == 9 &&
      any(pick(R$ua_by_landscape, rate = "default")$arm == "F1b-m+default") },
  halves = function(R) {
    x <- R$ua_controls_by_half
    a <- pick(x, set = "all_bg-G:heldout", arm = "K0m", ref = "K0"); b <- pick(x, set = "all_bg-MG:pilot", arm = "F1b-m", ref = "N")
    g <- pick(x, set = "all_bg-MG:heldout", arm = "F1b-m", ref = "N")
    nrow(x) == 16L && a$n_data_sets == 6 && a$n_base == 3 && is.na(a$lo) && near(c(a$D, b$D, g$D), c(0, .34, .29)) },
  alfak = function(R) {
    a <- pick(R$ua_alfak, set = OWN, arm = "K0m", ref = "Am"); b <- pick(R$ua_alfak, set = OWN, arm = "K0m+default", ref = "Ad")
    k <- pick(R$ua_alfak, set = CPL, arm = "F1b-m", ref = "Am")
    near(c(a$D, b$D), c(.3, -.6)) && a$n_without_alfak == 1 && a$n_data_sets == 26 && a$n_units == 78 && k$n_without_alfak == 0 && k$n_units == 78 },
  counts = function(R) {
    f <- R$ua_failures; x <- f[f$arm == "F1b-m", ]
    x$n_planned == nrow(META) && x$n_failed == 1 && x$n_not_positive == 1 && x$above_5pct == "no" && any(f$arm == "K0+default") &&
      sum(grepl("\\+default$", R$ua_no_distance$arm)) == 48L && sum(grepl("\\+default$", R$ua_close_pairs$arm)) == 48L && sum(pick(R$ua_counts, arm = "K0m+default")$n) == nrow(META) },
  shapes = function(R) {
    sel <- R$ua_sel
    all(pick(R$ua_d_i, units = "C")$req) && !any(pick(R$ua_d_i, units = "X")$req) && setequal(R$ua_guard52$set, c(OWN, CPL)) &&
      nrow(pick(sel, kind = "difference on the units of 5.2")) == 20L && setequal(R$ua_by_rate$set, OWN) && setequal(R$ua_sel_rate$set, OWN) &&
      all(R$ua_by_rate$n_base == 9) && !any(grepl("\\+", c(R$ua_per_major$arm, R$ua_fig2d$arm, R$ua_beside_design$arm, sel$arm))) && setequal(R$ua_beside_design$arm, c("K0m", "F1b-m")) })

E <- load_prog(); R <- run_all(E)
for (n in names(checks)) ok(checks[[n]](R), paste("chain:", n))

# ---- keys (spec part 3) -----------------------------------------------------------------------------------------------------
keys_of <- function(E) c(E$u3_k(OWN, "abm5", "F1b-m", "K0m"), E$u3_k(OWN, "abm5", "K0m+default", "K0+default"), E$u3_new(OWN, "abm5", "K0m"))
ok(identical(keys_of(E), c("UA|2B|held_own_pool3|abm5|F1b-m-K0m", "UA|2B|held_own_pool3|abm5|K0m+default-K0+default", "UA|2B|held_own_pool3|abm5|K0m")), "keys new")
E$U3$words <- "old"
ok(identical(keys_of(E), c("UA|2A|held_own_pool3|abm5|F1b-m-K0m", "UA|2A2|held_own_pool3|abm5|K0m+default-K0+default", "UA|2A2|held_own_pool3|abm5|K0m")), "keys old")
E$U3$words <- "new"

# ---- part 5, every step and verdict by hand ----------------------------------------------------------------------------------
B <- "better"; A <- "ahead, size open"; U <- "not decided"; Z <- "not read"; h <- "holds"; x <- "broken"; u <- "cannot be read"
NOTHING <- "nothing is named; Tao decides"
case <- function(cc, c1, c2, g1, g2, step, named, verdict, both = "no", label) {
  j <- E$u3_judge(cc, c1, c2, list(C1 = g1, C2 = g2))
  ok(j$step == step && j$named == named && j$verdict == verdict && j$both == both, paste("part 5:", label))
}
BB <- c(B, B)
case(c(Z, B), BB, BB, h, h, 1L, "nothing", NOTHING, label = "not read on one set, better on the other")
case(c(Z, A), BB, BB, h, x, 1L, "nothing", NOTHING, label = "not read, ahead")
case(c(Z, U), BB, BB, h, h, 1L, "nothing", NOTHING, label = "not read, not decided")
case(c(Z, Z), BB, BB, h, h, 1L, "nothing", NOTHING, label = "not read twice")
case(c(A, A), BB, BB, h, h, 2L, "C1", "verified on development data", label = "ahead twice is not enough")
case(c(B, U), BB, BB, h, h, 2L, "C1", "verified on development data", both = "yes", label = "better and neither")
case(c(U, U), c(B, A), BB, h, h, 2L, "C1", "not verified", label = "C1 only ahead")
case(c(U, U), BB, BB, c(h, x), x, 2L, "C1", "not verified", label = "guardrail of C1 broken; C2's state does not matter")
case(c(U, U), c(B, Z), BB, h, h, 2L, "C1", "not verified, not readable", label = "a word of C1 cannot be read")
case(c(U, U), BB, BB, c(h, u), h, 2L, "C1", "not verified, not readable", label = "a guardrail of C1 cannot be read")
case(c(U, U), c(U, Z), BB, h, h, 2L, "C1", "not verified", label = "unreadable word, but another is not better")
case(c(B, B), BB, BB, h, c(u, x), 3L, "C1", "verified on development data", label = "broken before unreadable")
case(c(B, A), c(B, A), BB, h, c(h, x), 3L, "C1", "not verified", label = "C2 broken, C1 judged and only ahead")
case(c(B, B), BB, BB, h, c(h, u), 4L, "nothing", NOTHING, label = "C2 cannot be read")
case(c(B, A), BB, BB, x, h, 5L, "C2", "verified on development data", label = "C2 named")
case(c(B, B), BB, c(B, A), h, h, 5L, "C2", "not verified", label = "C2 only ahead on one set")
case(c(B, B), BB, c(B, Z), h, h, 5L, "C2", "not verified, not readable", label = "word of C2 not read")
j <- E$u3_judge(BB, BB, c(U, B), list(C1 = h, C2 = h)); ok(length(j$reasons) == 1L, "reasons listed")
# all combinations: exactly one outcome each
w <- c(B, A, U, Z); W2 <- expand.grid(a = w, b = w, stringsAsFactors = FALSE); gs <- list(h, x, u, c(u, x))
n_comb <- 0L; n_bad <- 0L
for (i in 1:16) for (k in 1:16) for (g1 in gs) for (g2 in gs) {
  cc <- unlist(W2[i, ]); wc <- unlist(W2[k, ])
  j <- E$u3_judge(cc, wc, wc, list(C1 = g1, C2 = g2)); n_comb <- n_comb + 1L
  one <- length(j$verdict) == 1L && j$named %in% c("C1", "C2", "nothing") && ((j$named == "nothing") == (j$verdict == NOTHING))
  if (!one || (j$verdict == "verified on development data" && !all(wc == B))) n_bad <- n_bad + 1L
}
ok(n_comb == 4096L && n_bad == 0L, "part 5: all combinations")
ok(E$u3_position(.1, .2) == "above" && E$u3_position(-.2, -.1) == "below" && E$u3_position(-.1, .1) == "not shown to differ", "position against neutral")

# ---- states of part 4 that the chain does not reach --------------------------------------------------------------------------
Dt <- E$u3_keep_arms(E$u3_prepare(Filter(function(r) !r$dataset_id %in% sprintf("g%d_%d", 6, 1:2), RT), character(0)), E$U3$arms_true)
Dd <- E$u3_keep_arms(E$u3_prepare(RD, character(0)), E$U3$arms_def)
G <- E$u3_guardrails(E$u3_Ws(Dt), E$u3_Ws(Dd))
ok(all(G$state[G$set == "all_bg-G"] == "cannot be read"), "5 bases: F-b and F-d records cannot be read")
# two valid units of 78 without a score: 2.6%, holds; five: 6.4%, broken
miss <- function(n) lapply(RT, function(r) { if (r$dataset_id %in% sprintf("o%d_3", seq_len(n))) { k <- r$members$arm == "K0m" & r$members$horizon == 11; r$members$status[k] <- "fail" }; r })
fd <- function(n) { D <- E$u3_keep_arms(E$u3_prepare(miss(n), character(0)), E$U3$arms_true); G <- E$u3_guardrails(E$u3_Ws(D), E$u3_Ws(Dd)); pick(G, C = "C1", id = ID_FD, set = OWN) }
ok(fd(4)$state == "holds" && near(fd(4)$value, 4 / 81) && fd(5)$state == "broken", "F-d 5 percent line")
# a forecast that moves nothing (constant distance) breaks part 1 of 4.2; a constant truth cannot be read
sig <- function(col, arm) {
  rr <- lapply(RT, function(r) { k <- r$members$arm %in% arm; r$members[[col]][k] <- if (col == "d_own") 0.5 else 1; r })
  D <- E$u3_keep_arms(E$u3_prepare(rr, character(0)), E$U3$arms_true)
  pick(E$u3_guardrails(E$u3_Ws(D), E$u3_Ws(Dd)), C = "C2", id = ID_SG, set = OWN)
}
ok(sig("d_own", "F1b-m")$state == "broken", "constant predicted distance breaks part 1")
ok(sig("d_true", E$U3$arms_true)$state == "cannot be read", "constant truth cannot be read")

# by rate with 4 bases: values without interval and word; signal not read
few <- Filter(function(r) !(r$pilot_set == OWN && r$rate_id == "lit1" && r$base_seed > 104), RT)
D <- E$u3_keep_arms(E$u3_prepare(few, character(0)), E$U3$arms_true); W <- E$u3_Ws(D)[[OWN]]
y <- pick(E$u3_tables_set(W, TRUE)$ua_by_rate, rate_id = "lit1", arm = "F1b-m", ref = "K0m")
z <- pick(E$u3_tab_signal(W, TRUE)$ua_sel_rate, rate_id = "lit1", arm = "F1b-m", ref = "K0m")
ok(y$n_base == 4 && near(y$D, .3) && is.na(y$lo) && y$word == "not read" && z$status == "value only" && near(z$estimate, 0) && is.na(z$lo) && is.na(z$hi), "by rate with 4 bases: value only")
# against neutral (signal 0) the point value is 1; a day without a value leaves the row unread
z <- pick(E$u3_tab_signal(W, TRUE)$ua_sel_rate, rate_id = "lit1", arm = "F1b-m", ref = "N")
ok(z$status == "value only" && near(z$estimate, 1), "by rate: point value against neutral")
flat <- lapply(few, function(r) { r$members$d_true[r$members$horizon == 26] <- 1; r })
W2 <- E$u3_Ws(E$u3_keep_arms(E$u3_prepare(flat, character(0)), E$U3$arms_true))[[OWN]]
z <- pick(E$u3_tab_signal(W2, TRUE)$ua_sel_rate, rate_id = "lit1", arm = "F1b-m", ref = "N")
ok(z$status == "not read" && is.na(z$estimate), "by rate: a day without a value")

# ---- validity from the cells file where a record has no truth_valid (spec 8.3) ----------------------------------------------
cl <- data.frame(rate_set = "main", condition_id = "c", design_id = "T2-i2-d1", generator = "g", measure = paste0("forecast_h", 1:3), label = c("", E$U3$cells_label, ""))
ci <- E$u3_cells_index(cl)
r0 <- RT[[1L]]; r0$truth_valid <- NULL
ok(identical(E$u3_truth_valid(r0, ci), c(TRUE, FALSE, TRUE)), "validity: from the cells file")
r0$truth_valid <- c("11" = FALSE, "26" = TRUE, "70" = NA)
ok(identical(E$u3_truth_valid(r0, ci), c(FALSE, TRUE, TRUE)), "validity: the record first, the cells file where NA")

# ---- rulings of main, point 4: the decision table ----------------------------------------------------------------------------
Wt <- E$u3_Ws(E$u3_keep_arms(E$u3_prepare(RT, character(0)), E$U3$arms_true)); Wd <- E$u3_Ws(E$u3_keep_arms(E$u3_prepare(RD, character(0)), E$U3$arms_def))
G0 <- E$u3_guardrails(Wt, Wd)
dec <- function(G) list(ua_decision = E$u3_tab_decision(Wt, Wd, G))
# C2 with a guardrail that cannot be read and none broken: nothing is named
G <- G0; G$state[G$C == "C2" & G$id == ID_SG & G$set == OWN] <- "cannot be read"; d <- dec(G)
ok(item(d, "named") == "nothing" && item(d, "naming step") == "4" && item(d, "verdict") == NOTHING, "nothing named: the verdict says so")
ok(!any(grepl("against neutral|default rate", d$ua_decision$item)), "nothing named: no rows about a named configuration")
# F-d default rate of the named: one row for both main sets. C1 is named here (a guardrail of C2 is broken), so its states can be any
fdn <- function(own, cpl) {
  G <- G0; G$state[G$C == "C2" & G$id == ID_FB] <- "broken"
  G$state[G$C == "C1" & G$id == ID_DF & G$set == OWN] <- own; G$state[G$C == "C1" & G$id == ID_DF & G$set == CPL] <- cpl
  d <- dec(G); x <- d$ua_decision[d$ua_decision$item == "F-d default rate of the named", ]
  if (item(d, "named") == "C1" && nrow(x) == 1L && x$set == "-") x$value else "wrong shape"
}
ok(fdn("holds", "holds") == "holds" && fdn("holds", "cannot be read") == "cannot be read" && fdn("cannot be read", "broken") == "broken" && fdn("broken", "holds") == "broken",
   "F-d default rate of the named: one row, broken before cannot be read before holds")

# ---- planted defects --------------------------------------------------------------------------------------------------------
defects <- list(
  "C1 and C2 swapped" = list(list('U3$C <- c(C1 = "K0m", C2 = "F1b-m")', 'U3$C <- c(C1 = "F1b-m", C2 = "K0m")'), "guard"),
  "default interval read at the true rate" = list(list('W <- Wd[[set]]; ad <- paste0(a, "+default")', 'W <- Wt[[set]]; ad <- a'), "guard_values",
      list('c(ad, "K0+default") %in% W$arms)) u3_diff_one(W, ad, "K0+default")', 'c(ad, "K0") %in% W$arms)) u3_diff_one(W, ad, "K0")')),
  "T missing at the default rate read as 0" = list(list('else rep(NA_real_, length(i))', 'else 0 - W$A[[b]]$log_score[i]'), "default_words",
      list('if (is.null(T_) && length(i)) list(d) else list(d, g)', 'list(d, g)')),
  "controls pooled over A and B" = list(list('m <- D$mem[D$mem$set %in% set, , drop = FALSE]', 'm <- D$mem[D$mem$set %in% (if (set %in% U3$controls) U3$controls else set), , drop = FALSE]'), "guard_values"),
  "5% rule on all units" = list(list('which(u3_valid_of(W, a)) else integer(0)', 'which(W$A[[a]]$has) else integer(0)'), "guard"),
  "class joined to the wrong data sets" = list(list('%in% cl[[k]]]', '%in% cl[[1L]]]'), "landscape"),
  "half joined to the wrong data sets" = list(list('m$dataset_id[m$half == h]', 'm$dataset_id[m$half == "pilot"]'), "halves"))
for (n in names(defects)) {
  d <- defects[[n]]
  P <- load_prog(c(d[1L], d[-(1:2)]))
  res <- tryCatch(checks[[d[[2L]]]](run_all(P)), error = function(e) conditionMessage(e))
  ok(isFALSE(res), paste("planted defect caught:", n, if (is.character(res)) res else ""))
}
P <- load_prog(list(list('word <- if (U3$words == "new") "2B" else', 'word <- if (U3$words == "new") "2A2" else')))
ok(keys_of(P)[1L] != keys_of(E)[1L], "planted defect caught: key word left at 2A2")
P <- load_prog(list(list('step <- if (any(cc == "not read")) 1L else if (!(any(cc == "better") && all(cc %in% c("better", "ahead")))) 2L else',
                        'step <- if (!(any(cc == "better") && all(cc %in% c("better", "ahead")))) 2L else if (any(cc == "not read")) 1L else')))
ok(P$u3_judge(c(Z, B), BB, BB, list(C1 = h, C2 = h))$step != 1L, "planted defect caught: step 1 after step 2")

# ---- the comparison ---------------------------------------------------------------------------------------------------------
tmp <- tempfile("s2b_cmp"); mine <- file.path(tmp, "mine"); theirs <- file.path(tmp, "theirs")
write_all <- function(res, dir) for (n in names(res)) E$u3_write(res[[n]], if (n == "ua_kh" && dir == theirs) file.path(dir, "kh") else dir, paste0(n, ".tsv"))
write_all(R, mine)
S <- lapply(R, function(x) if (is.null(x)) x else x[, setdiff(names(x), "req"), drop = FALSE])
S$ua_guardrails$C <- unname(E$U3$C[S$ua_guardrails$C]); S$ua_guard52$C[S$ua_guard52$C == "K0m"] <- "C1"
S$ua_decision$value <- sub(", size open$", "", S$ua_decision$value); S$ua_decision <- S$ua_decision[S$ua_decision$item != "reason", ]
S$ua_diff <- S$ua_diff[!(S$ua_diff$arm == "N"), ]                  # rows the spec does not ask
write_all(S, theirs)
r <- E$u3_compare(mine, theirs)
ok(E$u3_agrees(r) && r$not_asked[r$table == "ua_diff"] > 0, "compare: agrees")
again <- function(tab, f) {
  d <- tempfile("s2b_t"); T2 <- S; T2[[tab]] <- f(T2[[tab]]); write_all(T2, d)
  if (!is.null(T2$ua_kh)) E$u3_write(T2$ua_kh, file.path(d, "kh"), "ua_kh.tsv")
  r <- E$u3_compare(mine, d); list(agrees = E$u3_agrees(r), row = r[r$table == tab, ])
}
a <- again("ua_ls", function(z) { z$value[1L] <- z$value[1L] + 1e-9; z }); ok(!a$agrees && a$row$differ == 1L, "compare: a value")
a <- again("ua_ls", function(z) { z$lo[1L] <- z$lo[1L] + 1e-10; z }); ok(a$row$differ == 0L, "compare: an interval end inside 1e-9")
a <- again("ua_guardrails", function(z) { z$state[1L] <- "broken"; z }); ok(a$row$differ == 1L, "compare: a state")
a <- again("ua_diff", function(z) z[!(z$arm == "F1b-m" & z$ref == "K0m" & z$set == OWN), ]); ok(a$row$only_mine == 1L, "compare: a required row missing")
a <- again("ua_decision", function(z) { z$value[z$item == "named"] <- "C1"; z }); ok(a$row$differ == 1L, "compare: the named configuration")

# ---- the units of one data set from made-up records --------------------------------------------------------------------------
E$ke4_run_defect <- function(run, U) ""
kar <- c("2.2", "3.2", "2.1")
bundle <- list(nodes = data.frame(k = kar, mean_g0 = c(1, 1.2, .7), mean_model = c(1.1, 1.3, .8), on_rd = c(TRUE, TRUE, FALSE), major = c(TRUE, FALSE, FALSE), cells_p0 = c(6, 2, 2)))
parent <- c("2.2" = 6, "3.2" = 2, "2.1" = 2)
th <- function() list(scored_forecast = TRUE, truth_on_U = c("2.2" = 6, "3.2" = 4), truth_cells = 10, truth_out_cells = 0, S_size = 5, draw = c("2.2" = .6, "3.2" = .4))
TG <- list(parent = parent, U = kar, horizons = list("11" = th(), "26" = th(), "70" = th()), ref_set = data.frame(karyotype = kar, fitness = c(1, 1.1, .9)))
q <- c("2.2" = .5, "3.2" = .5)
rec <- function(a) {
  m <- E$u3_map(bundle, a); m <- if (is.null(m)) stats::setNames(c(1, 1, 1), kar) else m
  list(map = data.frame(k = names(m), mean = unname(m)), x0 = E$u3_x0(parent, names(m)), q = list("11" = q, "26" = q, "70" = q), status = c("11" = "ok", "26" = "ok", "70" = "ok"), run_status = "ok")
}
# by hand: (6 log(0.99*0.5 + 0.002) + 4 log(0.99*0.5 + 0.002)) / 10 = log(0.497); majors = 2.2 only: |0.5 - 0.6| = 0.1
mem <- do.call(rbind, lapply(E$U3$arms_true, function(a) {
  m <- rec(a); x0 <- m$x0
  do.call(rbind, lapply(c(11, 26, 70), function(h) {
    d <- E$u3_dist(parent, x0, q, th()$draw, "ds", as.character(h), a, "abm5")
    cbind(data.frame(arm = a, engine = "abm5", horizon = h, scored = TRUE, status = "ok", log_score = log(0.497), per_major = 0.1,
                     start_share = sum(parent[names(x0)]) / 10), t(d))
  }))
}))
UR <- list(dataset_id = "ds", members = mem, n_major = 1L, state = data.frame(arm = E$U3$arms_true, engine = "abm5", completed = TRUE, run_status = "ok", n_map_out = 0L), kh = NULL, truth_valid = c("11" = TRUE, "26" = TRUE, "70" = TRUE))
tv <- c(TRUE, TRUE, TRUE)
s <- E$u3_layer_sum(E$u3_layer_one(bundle, TG, UR, rec, tv, tv))
ok(sum(s$n_over, s$one_side) == 0 && s$n[s$quantity == "log_score"] == 15L, "units: agree")
bad <- UR; bad$members$log_score[1L] <- bad$members$log_score[1L] + 1e-8
s <- E$u3_layer_sum(E$u3_layer_one(bundle, TG, bad, rec, tv, tv)); ok(s$n_over[s$quantity == "log_score"] == 1L, "units: a changed log score is found")
s <- E$u3_layer_sum(E$u3_layer_one(bundle, TG, UR, rec, tv, c(TRUE, FALSE, TRUE))); ok(s$n_over[s$quantity == "truth_valid"] == 1L, "units: another validity is found")
ids <- E$u3_layer_sample(data.frame(dataset_id = sprintf("d%03d", 1:200), set = rep(E$U3$sets, each = 50)))
ok(length(ids) == 60L && !anyDuplicated(ids) && sum(ids <= "d050") == 20L, "units: 20 per main set, 10 per control")

# ---- the program as it is run, on a made-up study folder (readers of the study replaced by plain ones) ------------------------
M <- load_prog(); st <- tempfile("s2b_study"); lab <- "ua_s2b_20261228"; L <- file.path(st, "results_hpc/ua", lab)
dir.create(file.path(st, "log"), recursive = TRUE); writeLines(c("PASS", M$U3$spec_sha, lab), file.path(st, "log/gate_ua_s2b_open.txt"))
M$u3_setup <- function(study) invisible(TRUE)
M$u3_set_names <- local({ f <- M$u3_set_names; environment(f) <- M; f })
M$u3_cells <- function(study) M$u3_cells_index(cl)
M$kl2g_read_table <- function(f) utils::read.delim(f, stringsAsFactors = FALSE)
M$kn_run2_read_record <- function(f) readRDS(f); M$kn_run2_record_value <- function(r, n) r[[n]]
M$KL2G <- list(src = list(units_tag = "u1"))
TK <- META; names(TK)[names(TK) == "set"] <- "pilot_set"; names(TK)[names(TK) == "half"] <- "ua_half"; names(TK)[names(TK) == "base"] <- "base_seed"
TK$unit_label <- "l2d"; TK$unit_row_id <- TK$dataset_id; TK$condition_id <- "c"; TK$design_id <- "T2-i2-d1"; TK$generator <- "g"; TK$target_root <- "x"; TK$unit_sha <- ""
for (i in seq_len(nrow(META))) {
  d <- META$dataset_id[i]; rt <- META$rate_id[i]
  f <- file.path(st, "l2d/a4_units_u1", rt, paste0(d, ".rds")); dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE)
  one <- function(arm) list(arm = arm, members = data.frame(member = rep(c("K0", "Am", "Ad"), each = 3), horizon = c(11, 26, 70), status = "ok", log_score = -3, truth_valid = NA))
  saveRDS(list(dataset_id = d, records = list(one("oracle"), one("default"))), f)
  sha <- kn_run2_sha256(f); saveRDS(list(result_sha256 = sha), paste0(f, ".run.tsv")); TK$unit_sha[i] <- sha
  for (z in list(list("units_u1", RT), list("units_u1_default", RD))) {
    g <- file.path(L, z[[1L]], rt, paste0(d, "__ua_s2a2_units.rds")); dir.create(dirname(g), recursive = TRUE, showWarnings = FALSE); saveRDS(z[[2L]][[i]], g)
  }
  for (dir in c("maps", "maps_default/default")) { g <- file.path(L, dir, rt, paste0(d, "__ua__bundle.rds")); dir.create(dirname(g), recursive = TRUE, showWarnings = FALSE); saveRDS(bundle, g) }
}
dir.create(file.path(L, "tables"))
for (n in c("tasks_ua_s2a2_units.tsv", "tasks_ua_s2a2_units_default.tsv")) utils::write.table(TK, file.path(L, "tables", n), sep = "\t", row.names = FALSE, quote = FALSE)
M$kus_read_target <- function(...) list(target = TG); M$ke4_run_defect <- function(run, U) ""
M$u3_record_of <- function(study, row, roots) rec
M$u3_dist <- function(...) stats::setNames(rep(0, 6), M$U3$dist)
old <- setwd(st)
run <- function(...) tryCatch(utils::capture.output(M$u3_main(c(...))), error = function(e) paste("ERROR", conditionMessage(e)))
o1 <- run("tables", "--label", lab); o2 <- run("units", "--label", lab)
out <- file.path(L, "second"); score <- file.path(L, "score_s2b")
dir.create(file.path(score, "kh"), recursive = TRUE)
invisible(file.copy(list.files(out, "^ua_.*\\.tsv$", full.names = TRUE), score)); invisible(file.copy(file.path(out, "kh/ua_kh.tsv"), file.path(score, "kh")))
o3 <- run("compare", "--label", lab)
setwd(old)
ok(any(grepl("tables written", o1)) && !any(grepl("^ERROR", o1)), paste("run: tables", grep("ERROR", o1, value = TRUE)))
ok(any(grepl("counts as in spec part 2: NO", o1)) && any(grepl("data sets by set: held_own_pool3=27", o1)), "run: counts told")
ok(sum(grepl("^unit records", o2)) == 2L && !any(grepl("^ERROR", o2)), paste("run: units", grep("ERROR", o2, value = TRUE)))
ok(any(grepl("layer.tsv", o3)) && any(grepl("does not agree", o3)) && !any(grepl("^ERROR", o3)), paste("run: compare", grep("ERROR", o3, value = TRUE)))
ok(E$u3_agrees(E$u3_compare(out, score)), "run: the written tables agree with their copy")

# the pilot mode takes the place of the stored unit record from the units table of 2A-1
pt <- data.frame(dataset_id = c("a", "b"), pilot_set = "pilot_bg-G", rate_id = "lit1", group = "bg-G", level = "-", event = "no")
s1 <- data.frame(dataset_id = c("z", "b", "a"), unit_root = "l2d", unit_row_id = c("rz", "rb", "ra"), unit_sha = c("sz", "sb", "sa"))
P1 <- load_prog(); P1$u3_set_names(TRUE); mt <- P1$u3_meta(pt, TRUE, s1)
ok(identical(mt$unit_row_id, c("ra", "rb")) && identical(mt$unit_label, c("l2d", "l2d")) && identical(mt$half, c("pilot", "pilot")), "pilot: the place of the stored unit record")

# ---- refusals ----------------------------------------------------------------------------------------------------------------
fails <- function(e) inherits(tryCatch(e, error = function(x) x), "error")
ok(fails(E$u3_args(c("tables", "--words", "old"))), "old key words without --pilot")
ok(fails(E$u3_gate(tmp, "ua_s2b_20261228")), "no gate")
dir.create(file.path(tmp, "log"), recursive = TRUE, showWarnings = FALSE)
writeLines(c("PASS", E$U3$spec_sha, "ua_s2b_20261228"), file.path(tmp, "log", "gate_ua_s2b_open.txt"))
ok(isTRUE(E$u3_gate(tmp, "ua_s2b_20261228")) && fails(E$u3_gate(tmp, "ua_s2b_20261229")) && fails(E$u3_gate(tmp, "ua_s2a2_20261226")), "gate: label")
# ---- UA_2B.1c: references at the default rate, --rate, compare without a layer file -----------------------------------------
V <- load_prog()
V$kl2g_read_record <- function(root, study, method, rate_id, row_id, dataset_id, expect_sha = NA_character_)
  list(rec = paste(root, method, row_id, expect_sha, sep = "|"))
rw <- data.frame(dataset_id = "d", rate_id = "lit1",
  k_root = "rk", k_id = "d__fc__karst__oracle__none", k_sha = "sk", n_root = "rn", n_id = "d__fc__ref_neutral__oracle__none", n_sha = "sn",
  t_root = "rt", t_id = "d__fc__ref_true_landscape__both__none", t_sha = "st",
  def_k_root = "Rk", def_k_id = "d__fc__karst__default__F-L2d-U0", def_k_sha = "Sk",
  def_n_root = "Rn", def_n_id = "d__fc__ref_neutral__default__none", def_n_sha = "Sn", stringsAsFactors = FALSE)
get_rec <- function(row, arm) V$u3_record_of("s", row, "r")(arm)
ok(identical(get_rec(rw, "K0+default"), "Rk|karst|d__fc__karst__default__F-L2d-U0|Sk"), "K0+default: the def_k record")
ok(identical(get_rec(rw, "N+default"), "Rn|ref_neutral|d__fc__ref_neutral__default__none|Sn"), "N+default: the def_n record")
ok(identical(get_rec(rw, "K0"), "rk|karst|d__fc__karst__oracle__none|sk") && identical(get_rec(rw, "N"), "rn|ref_neutral|d__fc__ref_neutral__oracle__none|sn") &&
   identical(get_rec(rw, "T"), "rt|ref_true_landscape|d__fc__ref_true_landscape__both__none|st"), "true rate: the k_, n_, t_ records")
stops <- function(row, arm, text) { m <- tryCatch({ get_rec(row, arm); "" }, error = function(e) conditionMessage(e)); grepl(text, m, fixed = TRUE) }
for (rc in c("k", "n")) {
  arm <- c(k = "K0+default", n = "N+default")[[rc]]
  for (f in c("root", "id", "sha")) {
    cn <- paste("def", rc, f, sep = "_")
    ok(stops(rw[, setdiff(names(rw), cn)], arm, paste("column absent in the task table:", cn)), paste("absent", cn))
    for (bad in list("", NA_character_)) { x <- rw; x[[cn]] <- bad; ok(stops(x, arm, paste("column empty in the task table:", cn)), paste("empty", cn)) }
  }
  x <- rw; x[[paste0("def_", rc, "_id")]] <- x[[paste0(rc, "_id")]]
  ok(stops(x, arm, "does not fit the rate"), paste("a true-rate id at the default rate,", rc))
  x <- rw; x[[paste0(rc, "_id")]] <- x[[paste0("def_", rc, "_id")]]
  ok(stops(x, c(k = "K0", n = "N")[[rc]], "does not fit the rate"), paste("a default-rate id at the true rate,", rc))
}
ok(stops(rw, "T+default", "no true-landscape record at the default rate"), "T+default stops")

# --rate and the two layer files
ok(identical(V$u3_args(c("units"))$rate, "both") && identical(V$u3_args(c("units", "--rate", "default"))$rate, "default"), "--rate: default both")
refuses <- function(a) inherits(tryCatch(V$u3_args(a), error = function(x) x), "error")
ok(refuses(c("units", "--rate", "x")) && refuses(c("tables", "--rate", "true")) && refuses(c("compare", "--rate", "default")), "--rate: refusals")
setwd(st)
da <- file.path(tmp, "rate_true"); db <- file.path(tmp, "rate_default")
a1 <- run("units", "--label", lab, "--rate", "true", "--out", da); b1 <- run("units", "--label", lab, "--rate", "default", "--out", db)
ok(identical(list.files(da), "layer.tsv") && sum(grepl("^unit records", a1)) == 1L && any(grepl("^unit records, true", a1)), "--rate true: layer.tsv only")
ok(identical(list.files(db), "layer_default.tsv") && sum(grepl("^unit records", b1)) == 1L && any(grepl("^unit records, default", b1)), "--rate default: layer_default.tsv only")
ok(any(grepl("output is there already", run("units", "--label", lab, "--rate", "true", "--out", da))), "units: stops on its own output")
ok(identical(list.files(da), "layer.tsv"), "units: nothing added by the refused run")
ok(any(grepl("output is there already", run("tables", "--label", lab))), "tables: stops on its own output")
good <- data.frame(quantity = "x", n = 1L, n_over = 0L, n_le_1e6 = 0L, max_abs = 0, one_side = 0L)
for (mode in c("main", "pilot")) {
  d <- file.path(tmp, paste0("cmp_", mode))
  dir.create(file.path(d, "kh"), recursive = TRUE)
  invisible(file.copy(list.files(score, "\\.tsv$", full.names = TRUE), d)); invisible(file.copy(file.path(score, "kh/ua_kh.tsv"), file.path(d, "kh")))
  cmp <- function() if (mode == "main") run("compare", "--label", lab, "--out", d, "--score", score) else run("compare", "--pilot", "--out", d, "--score", score)
  z0 <- cmp(); utils::write.table(good, file.path(d, "layer.tsv"), sep = "\t", row.names = FALSE, quote = FALSE)
  z1 <- cmp(); utils::write.table(good, file.path(d, "layer_default.tsv"), sep = "\t", row.names = FALSE, quote = FALSE)
  z2 <- cmp()
  ok(any(z0 == "does not agree") && any(grepl("missing: layer.tsv, layer_default.tsv", z0)), paste(mode, "compare: no layer file"))
  ok(any(z1 == "does not agree") && any(grepl("^missing: layer_default.tsv", z1)), paste(mode, "compare: one layer file"))
  ok(any(z2 == "agrees") && !any(grepl("^missing", z2)), paste(mode, "compare: both layer files", grep("ERROR", z2, value = TRUE)))
}
setwd(old)
# ---- UA_2B.1d: ua_no_distance and ua_close_pairs at the default rate -------------------------------------------------------
N4 <- load_prog(); R4 <- run_all(N4)
dflt <- paste0(c("K0", "N", "K0m", "F1b-m"), "+default")
for (tab in c("ua_no_distance", "ua_close_pairs")) {
  x <- R4[[tab]]; y <- x[grepl("\\+default$", x$arm), ]
  ok(setequal(y$arm, dflt) && nrow(y) == 4L * 4L * 3L && !anyDuplicated(y[, c("set", "arm", "horizon")]), paste(tab, "default arms, keys"))
  ok(setequal(x$arm[!grepl("\\+", x$arm)], c("K0", "N", "T", "K0m", "F1b-m")) && !any(x$arm == "T+default"), paste(tab, "true arms stay"))
}
# counts: 27 own data sets; six coupled data sets have no valid truth on day 70
num <- function(R, tab, arm, h, col, set = OWN) { x <- R[[tab]]; x[x$set == set & x$arm == arm & x$horizon == h, col] }
ok(num(R4, "ua_no_distance", "K0+default", 26, "n_valid") == 27 && num(R4, "ua_close_pairs", "K0+default", 26, "n_data_sets") == 27, "default: 27 data sets on day 26")
n_cpl <- sum(META$set == CPL)
ok(num(R4, "ua_no_distance", "K0+default", 70, "n_valid", CPL) == n_cpl - 6L && num(R4, "ua_close_pairs", "N+default", 70, "n_data_sets", CPL) == n_cpl - 6L, "default: invalid truth is out")
# one scored unit without a distance, and one without a score of N+default
keep <- RD; i <- which(META$set == OWN)[1L]; m <- RD[[i]]$members
m$d_all[m$arm == "K0+default" & m$horizon == 26] <- NA
m$log_score[m$arm == "N+default" & m$horizon == 11] <- NA; m$status[m$arm == "N+default" & m$horizon == 11] <- "fail"
m$log_score[m$arm == "F1b-m+default" & m$horizon == 70] <- NA; m$status[m$arm == "F1b-m+default" & m$horizon == 70] <- "fail"
RD[[i]]$members <- m; R5 <- run_all(N4); RD <- keep
ok(num(R5, "ua_no_distance", "K0+default", 26, "n_score_no_distance") == 1 && near(num(R5, "ua_no_distance", "K0+default", 26, "share"), 1 / 27), "default: a score without distance")
for (z in list(c("N+default", "11"), c("F1b-m+default", "70"))) {
  h <- as.numeric(z[2L])
  ok(num(R5, "ua_no_distance", z[1L], h, "n_valid") == 27 && num(R5, "ua_close_pairs", z[1L], h, "n_data_sets") == 27 &&
     num(R5, "ua_no_distance", z[1L], h, "n_score_no_distance") == 0, paste("default: a valid unit without a score counts,", z[1L]))
}
ok(num(R5, "ua_no_distance", "K0m+default", 11, "n_valid") == 27, "default: a missing score of another arm cuts nothing")
cat("passed", n_pass, "failed", n_fail, "\n")
if (n_fail) quit(status = 1L)
