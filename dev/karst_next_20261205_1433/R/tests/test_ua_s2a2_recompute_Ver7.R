# test_ua_s2a2_recompute_Ver7.R -- made-up records with answers from the construction or by hand.
# usage (from the study folder): Rscript R/tests/test_ua_s2a2_recompute_Ver7.R PART   (PART = 1, 2 or 3)
Sys.setenv(U2R_NO_MAIN = "1")
suppressPackageStartupMessages(library(digest))
source("R/kn_measures.R"); source("R/kn_forecast_measures.R"); source("R/kn_ua_s2a2_recompute_Ver7.R")
U2R$n_boot <- 400L
part <- commandArgs(trailingOnly = TRUE)[1L]
if (is.na(part)) part <- "1"
n_pass <- 0L; n_fail <- 0L
ok <- function(name, cond) {
  r <- tryCatch(isTRUE(cond), error = function(e) { cat("  error in", name, ":", conditionMessage(e), "\n"); FALSE })
  if (r) n_pass <<- n_pass + 1L else { n_fail <<- n_fail + 1L; cat("FAIL:", name, "\n") }
}
near <- function(a, b, tol = 1e-12) length(a) == length(b) && all(is.finite(a) & is.finite(b)) && all(abs(a - b) <= tol)
days <- c(11, 26, 70)
cells <- u2r_cells_index(data.frame(rate_set = "main", measure = paste0("forecast_h", 1:3), condition_id = "c", design_id = "T2-i2-d1",
                                    generator = "g", label = c("ok", "truth-invalid at this design", "ok")))
sets <- c("pilot_own_pool3", "pilot_cpl_old15", "pilot_bg-G", "pilot_bg-MG")
arms <- c("K0", "K0m", "F1a-m", "F1b-m", "F1c-m", "N", "T")

# shift(arm, set) is added to K0's log score; flip(arm) = TRUE: predicted distances in reverse order
mk_records <- function(shift = list(), sets_ = sets, n_base = 8L, per_base = 3L, n_base_set = list(), arms_ = arms) {
  off <- c(K0 = 0, K0m = 0.2, "F1a-m" = -0.3, "F1b-m" = 0.6, "F1c-m" = 0.6, N = -1, T = 3)
  recs <- list(); id <- 0L
  for (s in sets_) {
    nb <- if (is.null(n_base_set[[s]])) n_base else n_base_set[[s]]
    for (b in seq_len(nb)) for (k in seq_len(per_base)) {
      id <- id + 1L; ds <- sprintf("ds%03d", id); x <- (b - 1) * per_base + k
      mem <- do.call(rbind, lapply(arms_, function(a) do.call(rbind, lapply(c("abm5", "det"), function(e) {
        o <- off[[a]]; if (!is.null(shift[[a]])) o <- o + if (is.list(shift[[a]])) { v <- shift[[a]][[s]]; if (is.null(v)) 0 else v } else shift[[a]]
        data.frame(member = a, arm = a, engine = e, horizon = days, scored = TRUE, status = "ok", log_score = -5 + b / 10 + o,
                   d_base = x, pred0 = if (a == "N") -x else x, w1 = b, per_major = 0.1, start_share = 0.5,
                   lost = if (e == "det") b / 100 else NA_real_, fm_ok = TRUE)
      }))))
      st <- unique(mem[, c("arm", "engine")]); st$completed <- TRUE; st$run_status <- "ok"; st$message <- NA_character_; st$n_map_out <- 1
      recs[[ds]] <- list(dataset_id = ds, pilot_set = s, base_seed = 100 + b, design_id = "T2-i2-d1", condition_id = "c", generator = "g",
                         rate_id = "lit1", timing = "no", n_major = 1, truth_valid = c("11" = TRUE, "26" = TRUE, "70" = TRUE), members = mem, state = st)
    }
  }
  recs
}
prep <- function(recs) u2r_prepare(recs, cells)
setm <- function(recs, i, arm, day, col, value, engine = "abm5") {
  m <- recs[[i]]$members; k <- m$arm == arm & m$engine == engine & m$horizon %in% day; m[[col]][k] <- value; recs[[i]]$members <- m; recs
}

if (part == "1") {
  ok("word better", u2r_word(0.2, 0.15, 0.25, 1, 0.9, 8L) == "better")
  ok("word worse", u2r_word(-0.2, -0.25, -0.15, 1, 0.9, 8L) == "worse")
  ok("word no difference", u2r_word(0.05, 0.01, 0.09, 1, 0.9, 8L) == "no difference")
  ok("word no difference on the margin", u2r_word(0, -0.1, 0.1, 1, 0.9, 8L) == "no difference")
  ok("word ahead", u2r_word(0.2, 0.15, 0.25, 1, 0, 8L) == "ahead, size open")
  ok("word behind", u2r_word(-0.2, -0.25, -0.15, 1, -0.1, 8L) == "behind, size open")
  ok("word not decided", u2r_word(0.2, -0.1, 0.5, 1, 0.9, 8L) == "not decided")
  ok("word not read", u2r_word(0.2, 0.15, 0.25, 1, 0.9, 5L) == "not read")

  D <- prep(mk_records()); W <- u2r_wide(D, sets[1L], "abm5")
  d <- u2r_diff_one(W, sets[1L], "abm5", "K0m", "K0")
  ok("known difference", near(c(d$D, d$lo, d$hi, d$gamma, d$g_lo, d$g_hi), c(0.2, 0.2, 0.2, 3, 3, 3)) && d$word == "no difference" && d$n_units == 72L / 1L && d$n_base == 8L)
  d <- u2r_diff_one(W, sets[1L], "abm5", "F1b-m", "K0m")
  ok("known difference better", near(c(d$D, d$gamma), c(0.4, 2.8)) && d$word == "better")
  v <- u2r_tab_value(W, sets[1L], "abm5", "log_score", "")
  r <- v[v$arm == "K0", ]
  ok("value is the median of base means", near(r$value, -5 + 4.5 / 10) && r$lo <= r$value && r$hi >= r$value && r$lo >= -4.9 && r$hi <= -4.2)
  m <- -5 + (1:8) / 10; idx <- fm_boot_indices(as.character(101:108), "UA|2A|pilot_own_pool3|abm5|K0", 400L)$idx
  q <- unname(quantile(apply(matrix(m[idx], 400L), 1L, median), c(0.025, 0.975)))
  ok("interval from the stated key", near(c(r$lo, r$hi), q))
  x <- matrix(runif(7 * 50), 50); ok("row medians, odd and even", near(u2r_boot_median(as.vector(x), matrix(1:350, 50)), apply(x, 1L, median), 0) &&
    near(u2r_boot_median(as.vector(x[, 1:6]), matrix(1:300, 50)), apply(x[, 1:6], 1L, median), 1e-15))
  tab <- u2r_tab_diff(W, sets[1L], "abm5")
  ok("references: no self, F1 also against K0m", !any(tab$arm == tab$ref) && setequal(tab$ref[tab$arm == "F1a-m"], c("K0", "N", "T", "K0m")) && setequal(tab$ref[tab$arm == "K0m"], c("K0", "N", "T")))

  # a missing arm, -Inf, fm_ok FALSE
  recs <- mk_records(sets_ = sets[1L])
  recs <- lapply(recs, function(z) { z$members <- z$members[z$members$arm != "F1c-m", ]; z })
  recs <- setm(recs, 1L, "K0", 11, "log_score", -Inf)
  recs <- setm(recs, 2L, "F1a-m", 26, "fm_ok", FALSE)
  recs <- setm(recs, 3L, "F1a-m", 70, "status", "no positive population")
  W <- u2r_wide(prep(recs), sets[1L], "abm5")
  ok("missing arm has no rows", !"F1c-m" %in% W$arms && !any(u2r_tab_diff(W, sets[1L], "abm5")$arm == "F1c-m"))
  ok("-Inf of K0 drops the unit everywhere", u2r_diff_one(W, sets[1L], "abm5", "K0m", "K0")$n_units == 71L)
  ok("fm_ok FALSE and bad status drop the unit", u2r_diff_one(W, sets[1L], "abm5", "F1a-m", "K0")$n_units == 69L)
  G <- u2r_guard_rows(W, sets[1L], "F1a-m", "K0")
  r <- G[G$id == "F-d missing units and fm_check_run", ]
  ok("F-d share and fm_check_run", near(r$value, 2 / 72) && r$state == "broken")

  # invalid truth, both ways
  recs <- mk_records(sets_ = sets[1L])
  recs[[1L]]$truth_valid[["26"]] <- FALSE
  recs[[2L]]$truth_valid <- NULL
  D <- prep(recs); W <- u2r_wide(D, sets[1L], "abm5")
  ok("invalid truth by the record and by the cells file", sum(!W$units$valid) == 2L && u2r_diff_one(W, sets[1L], "abm5", "K0m", "K0")$n_units == 70L)
  ok("the unit of the cells file is day 26", W$units$horizon[W$units$dataset_id == "ds002" & !W$units$valid] == 26)

  # 5 bases
  W <- u2r_wide(prep(mk_records(sets_ = sets[1L], n_base = 5L)), sets[1L], "abm5")
  d <- u2r_diff_one(W, sets[1L], "abm5", "K0m", "K0")
  ok("5 bases: values, no interval, not read", near(d$D, 0.2) && is.na(d$lo) && is.na(d$g_hi) && d$word == "not read")
  ok("5 bases: guardrails unreadable", all(u2r_guard_rows(W, sets[1L], "F1a-m", "K0")$state == "unreadable"))

  # a day with 19 units
  recs <- mk_records(sets_ = sets[1L])
  for (i in 1:5) recs <- setm(recs, i, "F1a-m", 70, "log_score", NA_real_)
  W <- u2r_wide(prep(recs), sets[1L], "abm5")
  f <- u2r_fig2d_one(W, sets[1L], "abm5", "F1a-m", "N")
  ok("19 units: the day is left out", f$row$horizons == "11;26" && f$days$n_units[f$days$horizon == 70] == 19L)
  ok("Fig. 2d by construction", near(f$row$estimate, 2) && near(c(f$row$ci_low, f$row$ci_high), c(2, 2)) && f$row$status == "ok" && f$row$n_units == 67L)
  ok("spearman rules", is.na(u2r_spearman(c(1, 1, 1), 1:3)) && u2r_spearman(1:3, c(2, 2, 2)) == 0 && is.na(u2r_spearman(1:2, 1:2)))
  y <- runif(30); z <- round(runif(30), 1); ok("spearman as cor", near(u2r_spearman(y, z), cor(y, z, method = "spearman")))
  ok("bins", identical(u2r_bin(c(11, 26, 70, 70, 11), c(26, 26, 26, 11, 11)), c("below1", "1to3", "1to3", "above3", "1to3")))
  ok("intervals from the design", identical(u2r_interval_of(c("T2-i1-d2", "T2-i3-d1")), c(11, 70)))

  # per-major error, lost, beside
  W <- u2r_wide(prep(mk_records(sets_ = sets[1L])), sets[1L], "det")
  p <- u2r_per_major_one(W, sets[1L], "det", "K0m", "K0")
  ok("per-major table", near(c(p$arm_median, p$ref_median, p$ratio), c(0.1, 0.1, 1)) && p$n_data_sets_without_major == 0L)
  l <- u2r_tab_lost(W, sets[1L])
  ok("lost mass", near(l$value[l$arm == "K0" & l$horizon == 11], 0.045) && all(l$n_units == 24L))
  b <- u2r_tab_beside(W, sets[1L], "det")
  w <- W; w$arms <- c(w$arms, "N-g0"); w$A[["N-g0"]] <- w$A[["K0"]]
  bn <- u2r_tab_beside(w, sets[1L], "det")
  ok("beside against N: N-g0 and N-gm only", identical(unique(bn$design$arm[bn$design$ref == "N"]), "N-g0") && setequal(bn$design$arm[bn$design$ref == "K0"], setdiff(w$arms, "K0")) && all(c("N", "T") %in% bn$bins$arm))
  ok("beside tables", near(b$design$value[b$design$arm == "K0m" & b$design$ref == "K0"], 0.2) && setequal(b$bins$bin, c("below1", "1to3")) && !any(b$bins$arm == "K0"))
}

if (part == "2") {
  run <- function(recs) { D <- prep(recs); Ws <- u2r_Ws(D, "abm5"); G <- u2r_tab_guardrails(Ws); list(D = D, Ws = Ws, G = G, L = u2r_tab_ladder(Ws, G)) }
  x <- run(mk_records()); L <- x$L
  s <- function(opt, L_ = L) L_[L_$option == opt & L_$rung != "S also", ]
  ok("level rung", s("K0m")$current_after == "K0m" && s("K0m")$guard_K0 == "holds" && s("K0m")$guard_K0m == "-" && s("K0m")$step_up == "no" && s("K0m")$rung == "L")
  ok("first option fails", s("F1a-m")$step_up == "no" && s("F1a-m")$current_after == "K0m" && s("F1a-m")$word_pool3 == "worse")
  ok("second option moves up", s("F1b-m")$step_up == "yes" && s("F1b-m")$current_after == "F1b-m" && s("F1b-m")$against == "K0m")
  ok("third is read against the second", s("F1c-m")$against == "F1b-m" && s("F1c-m")$step_up == "no" && s("F1c-m")$word_stageC_old == "no difference")
  V <- u2r_tab_v3(x$Ws, u2r_Ws(x$D, "det", U2R$main), L)
  ok("V3 rows and signs", nrow(V) == 8L && V$result[V$arm == "F1b-m" & V$set == sets[1L]] == "agree" && V$result[V$arm == "F1c-m"][1L] == "interval holds 0")
  ok("guardrail rows: none against K0m", !any(x$G$ref == "K0m") && setequal(x$G$arm, c("K0m", "F1a-m", "F1b-m", "F1c-m")) && nrow(x$G[x$G$arm == "F1b-m", ]) == 2L * 1L + 2L * 3L + 4L)
  ok("options show - against K0m", all(L$guard_K0m == "-"))
  p <- x$G[x$G$id == "F-c per-major error" & x$G$arm == "F1b-m" & x$G$set == sets[1L], ]
  ok("per-major: value is the arm's median, bound 1.05 times the reference's", near(c(p$value, p$bound), c(0.1, 0.105)) && p$state == "holds")
  p <- x$G[x$G$id == "F-b log score" & x$G$arm == "F1b-m", ]
  ok("F-b: lower end and bound", near(p$value, rep(0.6, 2L)) && near(p$bound, rep(-0.02, 2L)))

  x <- run(mk_records(shift = list("F1b-m" = list("pilot_bg-G" = -1.2))))
  L <- x$L[x$L$option == "F1b-m", ]
  ok("broken guardrail: stays, step_up holds the words alone", L$guard_K0[1L] == "broken" && L$step_up[1L] == "yes" && L$current_after[1L] == "K0m")
  ok("broken row", x$G$state[x$G$arm == "F1b-m" & x$G$ref == "K0" & x$G$set == "pilot_bg-G" & x$G$id == "F-b log score"] == "broken")
  ok("third then moves up", x$L$current_after[x$L$option == "F1c-m"][1L] == "F1c-m")

  x <- run(mk_records(shift = list("F1a-m" = 1), n_base_set = list("pilot_bg-G" = 5L)))
  L <- x$L
  ok("unreadable guardrail: nothing moves", all(L$current_after[L$rung == "S"] == "K0m") && L$guard_K0[L$option == "F1a-m"][1L] == "unreadable")
  sh <- L[L$rung == "S also" & L$against == "F1a-m", ]
  ok("remaining options shown against the skipped one", setequal(sh$option, c("F1b-m", "F1c-m")))
  ok("shown rows are not in V3", nrow(u2r_tab_v3(x$Ws, u2r_Ws(x$D, "det", U2R$main), L)) == 2L * sum(L$rung %in% c("L", "S")))

  # a main set not read at a step: nothing moves at that step or later
  recs <- mk_records()
  for (i in which(vapply(recs, function(r) r$pilot_set == "pilot_cpl_old15" && r$base_seed > 105, TRUE))) recs <- setm(recs, i, "F1a-m", days, "log_score", NA_real_)
  x <- run(recs); L <- x$L
  ok("not read at an earlier step: the later option does not move", L$word_stageC_old[L$option == "F1a-m"] == "not read" &&
     L$step_up[L$option == "F1b-m"] == "yes" && all(L$current_after[L$rung == "S"] == "K0m"))

  x <- run(mk_records(shift = list(K0m = -0.7)))
  ok("reversal", all(x$L$current_after == "") && x$L$word_pool3[1L] == "worse" && x$L$word_stageC_old[1L] == "worse")
  # an option that would move up, and one whose guardrail cannot be read
  R_ <- x$L[x$L$rung == "S", ]
  ok("after a reversal nothing moves up: every S row against K0m, step_up the words alone", nrow(R_) == 3L && all(R_$against == "K0m") &&
     all(R_$decision == "shown, not decided") && R_$step_up[R_$option == "F1b-m"] == "yes" && !any(x$L$rung == "S also"))
  y <- run(mk_records(shift = list(K0m = -0.7, "F1a-m" = 1), n_base_set = list("pilot_bg-G" = 5L)))
  ok("after a reversal no S also row", y$L$word_pool3[1L] == "worse" && y$L$guard_K0[y$L$option == "F1a-m"] == "unreadable" && !any(y$L$rung == "S also") && all(y$L$current_after == ""))
  ok("after a reversal rungs L and S still enter V3", nrow(u2r_tab_v3(x$Ws, u2r_Ws(x$D, "det", U2R$main), x$L)) == 8L)

  recs <- mk_records()
  for (i in which(vapply(recs, function(r) r$pilot_set == "pilot_cpl_old15", TRUE))) { m <- recs[[i]]$members; m$per_major[m$arm == "K0m"] <- 0.2; recs[[i]]$members <- m }
  x <- run(recs)
  ok("K0m alone breaks: no option moves", all(x$L$current_after[x$L$rung == "S"] == "K0m") && x$L$guard_K0[1L] == "broken" && x$L$step_up[x$L$option == "F1b-m"] == "yes")
  g <- x$G[x$G$ref == "K0m", ]
  ok("then all guardrails are repeated against K0m", setequal(g$arm, c("F1a-m", "F1b-m", "F1c-m")) && nrow(g) == nrow(x$G[x$G$ref == "K0" & x$G$arm != "K0m", ]))
  ok("and the ladder shows them", all(x$L$guard_K0m[x$L$rung == "S"] != "-") && x$L$guard_K0m[1L] == "-")
  recs <- mk_records(); recs <- setm(recs, 1L, "F1b-m", 11, "fm_ok", FALSE); recs[[1L]]$truth_valid[["11"]] <- FALSE
  x <- run(recs)
  ok("fm_ok FALSE on an invalid unit breaks F-d", x$G$state[x$G$arm == "F1b-m" & x$G$set == sets[1L] & x$G$id == "F-d missing units and fm_check_run"] == "broken")

  # V2, counts, failures
  recs <- mk_records(sets_ = sets[1L], n_base = 2L, arms_ = c("K0", "K0m", "N", "T"))
  recs <- lapply(recs, function(r) {
    r$timing <- "yes"
    m <- r$members[r$members$arm %in% c("K0", "K0m") & r$members$engine == "det", ]
    m$log_score <- -1; m$w1 <- 1
    a <- m; a$engine <- "abm20first5"; a$log_score <- -1 + c(0.3, -0.3, 0.3); a$w1 <- 1.5
    b <- m; b$engine <- "abm20"; b$log_score <- -1 + c(0.2, 0.2, 0.2); b$w1 <- 1.2
    r$members <- rbind(r$members[!(r$members$arm %in% c("K0", "K0m") & r$members$engine == "det"), ], m, a, b); r
  })
  recs[[1L]]$state$run_status[2L] <- "error"; recs[[1L]]$state$message[2L] <- "mean level not positive"
  recs[[2L]]$state$completed[2L] <- FALSE
  D <- prep(recs)
  v <- u2r_tab_v2(D)
  ok("V2 days", v$n_closer[v$map == "K0" & v$quantity == "log score" & v$distance == "days"] == 6L && v$n_complete[1L] == 6L && v$n_data_sets[1L] == 6L)
  ok("V2 mean", v$n_closer[v$map == "K0" & v$quantity == "log score" & v$distance == "mean"] == 0L && v$n_closer[v$map == "K0m" & v$quantity == "W1" & v$distance == "mean"] == 6L)
  f <- u2r_tab_failures(D); r <- f[f$arm == D$state$arm[2L] & f$engine == D$state$engine[2L], ]
  ok("failures", r$n_planned == 6L && r$n_failed == 2L && r$n_not_positive == 1L && r$n_other_failure == 1L && r$above_5pct == "yes")
  D5 <- D; extra <- D$state[D$state$arm == "K0", ]; extra <- extra[extra$engine == "det", ]; extra$engine <- "abm20first5"; D5$state <- rbind(D$state, extra)
  ok("failures: the first five of the 20 runs are no record of their own", identical(u2r_tab_failures(D5), u2r_tab_failures(D)) && any(u2r_tab_counts(D5)$engine == "abm20first5"))
  cn <- u2r_tab_counts(D)
  ok("counts", sum(cn$n) == nrow(D$state) && sum(cn$n_map_out) == nrow(D$state) && any(cn$status == "absent"))
  ok("status texts", identical(u2r_status_of(data.frame(completed = c(TRUE, TRUE, FALSE), run_status = c("ok", NA, "ok"))), c("ok", "no status", "absent")))

  # K_h table: unit with K0 n_S below 2
  recs <- mk_records(sets_ = sets[1L])
  recs <- lapply(recs, function(r) {
    g <- expand.grid(arm = c("K0", "F1a-m"), horizon = days, version = c("map", "clamp"), stringsAsFactors = FALSE); g$nodes <- "all"
    g$n_S <- 5; g$C <- 0.8; g$Kh <- ifelse(g$arm == "K0", 0.3, 0.6); g$Kh_eq <- 0.6; g$n_nofinite <- 0; r$kh <- g
    r$levels <- data.frame(ratio_g0 = 0.5, ratio_m = 2, node_le0_g0 = 0, cell_le0_g0 = 0, cell_gt1_g0 = 0.1, cell_gt1_m = 0.2); r
  })
  recs[[1L]]$kh$n_S[recs[[1L]]$kh$arm == "K0"] <- 1
  D <- prep(recs); k <- u2r_tab_kh(D, sets[1L])
  r <- k[k$arm == "F1a-m" & k$reading == "day11" & k$version == "map", ]
  ok("K_h table", r$n_units == 23L && r$n_units_few == 1L && near(c(r$Kh, r$Kh_eq, r$ratio, r$C), c(0.6, 0.6, 1, 0.8)) && r$n_base == 8L)
  ok("K_h readings", setequal(k$reading, c("day11", "day26", "day70", "bin:below1", "bin:1to3")) && near(k$ratio[k$arm == "K0"], rep(0.5, sum(k$arm == "K0"))))
  lv <- u2r_tab_levels(D, sets[1L])
  ok("levels table", near(lv$value[lv$quantity == "ratio_m"], 2) && lv$n_data_sets[1L] == 24L)
}

if (part == "3") {
  # maps by hand
  nodes <- data.frame(k = c("2.2", "2.3", "3.2", "1.2"), r = 0, self = c(0.9, 0.9, 0.9, 0.9), v = 0.8, mean_g0 = c(0.4, 0.8, 0.1, 0.2),
                      mean_model = c(0.5, 0.9, 0.2, 0.3), sd_model = 0.1, sd_cal = 0.2, shell = 0, major = c(TRUE, FALSE, FALSE, FALSE),
                      in_domain = c(TRUE, TRUE, FALSE, FALSE), dropped = c(FALSE, FALSE, TRUE, TRUE), on_rd = c(TRUE, TRUE, FALSE, FALSE),
                      on_p0 = TRUE, floor_hit = FALSE, cells_p0 = c(30, 10, 30, 10), cells_t1 = 1, cells_t2 = 0, stringsAsFactors = FALSE)
  B <- list(nodes = nodes, parent = c("2.2" = 30, "2.3" = 10, "3.2" = 30, "1.2" = 10), F = 0.2, L = 0.1, observed_level = c(log_birth = -1, sd = 0.3),
            trend = list(coefficients = c(9, 0.5, 0, 0.1, 0, 7), centre = c(2, 2)), birth_rate = 0)
  ok("F1a constant", near(u2r_map(B, "F1a-g0")$constant, 0.5) && near(u2r_map(B, "F1a-g0")$map$mean, c(0.4, 0.8, 0.5, 0.5)))
  ok("F1b", near(u2r_map(B, "F1b-m")$map$mean, c(0.5, 0.9, 0.2, 0.3)))
  ok("K0 and K0m on R_d", identical(u2r_map(B, "K0m")$map$k, c("2.2", "2.3")) && near(u2r_map(B, "K0")$map$mean, c(0.4, 0.8)))
  ok("N-g0 and N-gm values", near(u2r_map(B, "N-g0")$constant, 0.5) && near(u2r_map(B, "N-gm")$constant, 0.6))
  # eta(3.2) = 0.6, eta(1.2) = -0.4, weighted mean (30 * 0.6 - 10 * 0.4) / 40 = 0.35, offsets 0.25 and -0.75
  bb <- exp(-1 + c(0.25, -0.75))
  ok("F1c offset at g0", near(u2r_map(B, "F1c-g0")$map$mean, c(0.4, 0.8, (0.8 * bb - 0.2 + 0.1) / 0.8)))
  ok("F1c offset at model", near(u2r_map(B, "F1c-m")$map$mean, c(0.5, 0.9, 0.8 * bb / 0.8)))
  B1 <- B; B1$nodes$dropped[4L] <- FALSE
  ok("one dropped karyotype: F1c = F1b", identical(u2r_map(B1, "F1c-m")$map, u2r_map(B1, "F1b-m")$map))
  B2 <- B; B2$observed_level <- NULL
  ok("no observed level: F1c = F1b", identical(u2r_map(B2, "F1c-g0")$map, u2r_map(B2, "F1b-g0")$map))
  B4 <- B; B4$observed_level <- c(log_birth = NA_real_, sd = NA_real_)
  ok("observed level NA: F1c = F1b", identical(u2r_map(B4, "F1c-g0")$map, u2r_map(B4, "F1b-g0")$map))
  ok("the level is log_birth, not sd", u2r_obs(c(sd = 5, log_birth = -2)) == -2 && inherits(try(u2r_obs(c(a = 1, b = 2)), silent = TRUE), "try-error"))
  B3 <- B; B3$nodes$mean_g0 <- c(-0.1, -0.1, 0.1, 0.2)
  ok("level not positive", u2r_map(B3, "F1a-g0")$outcome == "mean level not positive" && u2r_map(B3, "N-g0")$outcome == "mean level not positive")
  ok("x0", near(u2r_x0(B$parent, c("2.2", "2.3", "4.4")), c(0.75, 0.25, 0)))

  # K_h, log score, per-major by hand
  ref <- data.frame(karyotype = c("2.2", "2.3", "3.2", "1.2"), fitness = c(0.4, 0.6, NA, 0.5), viable = TRUE)
  z <- u2r_kh(c("2.2" = 0.5, "2.3" = 0.5), ref, c("2.2" = 40, "2.3" = 40), 100, 10)
  ok("K_h by hand", near(z$Kh, log(cosh(1))) && near(z$C, 0.8) && z$n_S == 2L && near(z$Kh_eq, log(cosh(1))) && z$n_nofinite == 0L)
  ok("K_h shift invariant and 0 for the truth", near(u2r_kh(c("2.2" = 1.5, "2.3" = 1.5), ref, c("2.2" = 40, "2.3" = 40), 100, 10)$Kh, z$Kh, 1e-10) &&
     near(u2r_kh(c("2.2" = 0.4, "2.3" = 0.6), ref, c("2.2" = 70, "2.3" = 30), 100, 26)$Kh, 0))
  ok("K_h without a finite truth", u2r_kh(c("3.2" = 1, "2.2" = 1), ref, c("3.2" = 5, "2.2" = 5), 10, 1)$n_nofinite == 1L)
  tr <- c("2.2" = 3, "9.9" = 1)
  ls <- u2r_log_score(tr, c("2.2" = 1, "2.3" = 1), 100, 1)
  ok("log score by hand", near(ls, (3 * log(0.99 * 0.5 + 1e-4) + log(1e-4) + log(1e-4)) / 5))
  ok("log score as fm_log_score", near(ls, fm_log_score(tr, c("2.2" = 1, "2.3" = 1), 100, 1)))
  ok("per-major by hand", near(u2r_per_major_value(c("2.2", "3.2"), c("2.2" = 3, "2.3" = 1), c("2.2" = 5, "3.2" = 2), 10), (0.25 + 0.2) / 2))

  # one data set of the layer, built from the same definitions
  parent <- B$parent
  th <- list(scored_forecast = TRUE, draw = c("2.2" = 400, "3.2" = 240), truth_on_U = c("2.2" = 40, "2.3" = 40, "3.2" = 20), truth_out_cells = 0, S_size = 50, truth_cells = 100)
  TG <- list(parent = parent, ref_set = ref, horizons = list("11" = th, "26" = th, "70" = th))
  q <- c("2.2" = 0.5, "2.3" = 0.2, "3.2" = 0.3)
  rec_of <- function(arm, engine) {
    mp <- u2r_map(B, arm)$map
    list(map = mp, x0 = u2r_x0(parent, mp$k), status = c("11" = "ok", "26" = "ok", "70" = "ok"), q = list("11" = q, "26" = q, "70" = q),
         extra = list(lost = list("11" = 0.1, "26" = 0.2, "70" = 0.3)))
  }
  um <- fm_unit_measures(parent, th$draw, q, th$truth_on_U, 0, 50)
  mem <- do.call(rbind, lapply(c("K0", "F1a-m"), function(a) data.frame(arm = a, engine = "det", horizon = days, status = "ok",
    log_score = fm_log_score(th$truth_on_U, q, 50), w1 = um$wasserstein_pred, pred0 = um$pred0, d_base = um$base, per_major = abs(0.5 - 0.4),
    start_share = if (a == "K0") 0.5 else 1, lost = c(0.1, 0.2, 0.3))))
  kh <- do.call(rbind, lapply(c("K0", "F1a-m"), function(a) do.call(rbind, lapply(days, function(d) {
    mp <- u2r_map(B, a)$map; z <- u2r_kh(setNames(mp$mean, mp$k), ref, th$truth_on_U, 100, d)
    data.frame(arm = a, horizon = d, version = "map", nodes = "all", n_S = z$n_S, C = z$C, Kh = z$Kh, Kh_eq = z$Kh_eq, n_nofinite = z$n_nofinite)
  }))))
  f0 <- (30 * 0.4 + 10 * 0.6 + 10 * 0.5) / 50
  UR <- list(members = mem, n_major = 1, kh = kh, levels = data.frame(ratio_g0 = 0.5 / f0, ratio_m = 0.6 / f0, node_le0_g0 = 0, cell_le0_g0 = 0, cell_gt1_g0 = 0, cell_gt1_m = 0))
  r <- u2r_layer_one(B, TG, UR, rec_of); s <- u2r_layer_sum(r)
  ok("layer agrees on its own construction", sum(s$n_over, s$one_side) == 0L && sum(s$n) > 50L)
  if (sum(s$n_over, s$one_side) > 0L) print(s)
  UR2 <- UR; UR2$members$log_score[1L] <- UR2$members$log_score[1L] + 1e-6
  rec2 <- function(a, e) { r <- rec_of(a, e); if (a == "F1a-m") r$map$mean[3L] <- r$map$mean[3L] + 1e-6; r }
  s <- u2r_layer_sum(u2r_layer_one(B, TG, UR2, rec2))
  ok("layer counts a planted score and map error", s$n_over[s$quantity == "log_score"] == 1L && s$n_over[s$quantity == "map:F1a-m"] == 1L)
  Bn <- B; Bn["nodes"] <- list(NULL)
  ok("bundle without nodes", !inherits(try(u2r_layer_one(Bn, TG, list(members = mem[0, ]), rec_of), silent = TRUE), "try-error"))

  # a level that is not positive: no score, although the stored record holds a forecast
  Bn0 <- B; Bn0$nodes$mean_g0 <- c(-0.1, -0.1, 0.1, 0.2)
  stored <- function(a, e) { z <- rec_of("F1a-m", e); z$map$mean <- z$map$mean; z }
  none <- data.frame(arm = "F1a-g0", engine = "det", horizon = days, status = "mean level not positive", log_score = NA_real_, w1 = NA_real_,
                     pred0 = NA_real_, d_base = NA_real_, per_major = NA_real_, start_share = 1, lost = NA_real_)
  s <- u2r_layer_sum(u2r_layer_one(Bn0, TG, list(members = none, n_major = 1), stored))
  ok("level not positive: no score and no one-sided value", !any(s$quantity %in% c("log_score", "w1", "per_major")) && sum(s$one_side) == 0L)
  have <- none; have$status <- "ok"; have$log_score <- -1
  s <- u2r_layer_sum(u2r_layer_one(Bn0, TG, list(members = have, n_major = 1), stored))
  ok("level not positive: a score of the unit record is counted", s$one_side[s$quantity == "scored_only_in_unit_record"] == 3L)
  # the sheet: f = m + delta; birth_rate 0, so s_floor = s_model
  bundle <- function(b) {
    n <- data.frame(k = paste0(1:6, ".2"), v = 1, shell = 0, major = c(TRUE, TRUE, FALSE, FALSE, FALSE, FALSE),
                    in_domain = c(TRUE, TRUE, TRUE, TRUE, TRUE, TRUE), on_rd = TRUE,
                    mean_model = c(2, 0, 1, 1, 1, 1), sd_model = c(0.1, 0.5, 1, 1, 0.01, 0.01), sd_cal = 1,
                    cells_p0 = c(50, 50, 0, 0, 0, 0), cells_t1 = c(1, 1, 1, 1, 0, 0), cells_t2 = 0, stringsAsFactors = FALSE)
    list(nodes = n, birth_rate = 0, F = 0.5)
  }
  # m = 1; majors: z = 10 (w = 0.98) and z = 2 (w = 0.5); domain nodes with and without cells: delta = 0, w = 0
  dr <- list(model = matrix(rep(c(2, 0, 1, 1, 1, 1) - 0.5, 50), 6L))
  one <- u2r_z_one(bundle(1), dr)
  sh <- one$share[one$share$denominator == "s_floor", ]
  ok("sheet shares of one data set", near(unlist(sh[sh$stratum == "majors", c("cells_w0", "cells_mid", "cells_hi", "node_hi")], use.names = FALSE), c(0, 0.5, 0.5, 0.5)) &&
     near(sh$node_w0[sh$stratum == "domain_without_cells"], 1) && is.na(sh$cells_w0[sh$stratum == "domain_without_cells"]))
  ok("sd of delta with equal draws is 0", all(near(one$sd$sd_delta, rep(0, 3))) && near(one$sd$s_model[one$sd$stratum == "majors"], 0.3))
  items <- function(nb) unlist(lapply(U2R$main, function(s) lapply(seq_len(nb), function(b) { z <- u2r_z_one(bundle(b), dr); list(dataset_id = paste(s, b), base = as.character(b), set = s, share = z$share, sd = z$sd) })), recursive = FALSE)
  t8 <- u2r_z_tables(items(8L)); R <- t8$ua_z_rules; R <- R[R$denominator == "s_floor", ]
  ok("stratum at neutral", R$both[R$rule == "stratum at neutral" & R$stratum == "domain_without_cells"] == "yes" && R$both[R$rule == "stratum at neutral" & R$stratum == "majors"] == "no")
  ok("a stratum that does not exist is not read", R$pool3[R$rule == "stratum at neutral" & R$stratum == "dropped"] == "not read")
  ok("no effect does not hold, rung Z runs", R$both[R$rule == "no effect"] == "no" && R$stratum[R$rule == "no effect"] == "-" && u2r_rung_z(t8$ua_z_rules)[["both"]] == "runs")
  ok("no row for rung Z, two denominators", setequal(t8$ua_z_rules$rule, c("stratum at neutral", "no effect")) && setequal(t8$ua_z_rules$denominator, c("s_floor", "s_model")))
  t5 <- u2r_z_tables(items(5L))
  ok("5 bases: not read", all(t5$ua_z_shares$read_nodes == "no") && all(t5$ua_z_rules$pool3[t5$ua_z_rules$rule == "stratum at neutral"] == "not read"))
  sh2 <- t8$ua_z_shares; sh2$cells_hi <- 1; sh2$node_hi <- 1; sh2$node_w0 <- 0
  R0 <- u2r_z_rules(sh2); R <- R0[R0$denominator == "s_floor", ]
  ok("no effect holds: rung Z skipped", R$both[R$rule == "no effect"] == "yes" && u2r_rung_z(R0)[["both"]] == "skipped")
  za <- R0; za$stratum[za$rule == "no effect"] <- "- (unread: dropped)"
  r <- u2r_compare_table("ua_z_rules", R0, za)
  ok("compare: no effect joins on the rule alone", r$rows == nrow(R0) && sum(r$only_mine, r$only_theirs, r$words_differ) == 0)
  mp <- u2r_maps_one(B, function(a, e) if (a %in% c("K0", "F1a-m")) rec_of(a, e))
  ok("maps part agrees on its construction", sum(mp$n_over, mp$one_side) == 0L && sum(mp$n) > 10L)
  mp <- u2r_maps_one(B, function(a, e) if (a == "F1b-m") { r <- rec_of(a, e); r$map$mean[3L] <- 9; r })
  ok("maps part counts a planted error", sum(mp$n_over) == 2L)

  # comparison
  a <- data.frame(set = "s", engine = "abm5", arm = c("K0m", "F1a-m"), ref = "K0", n_units = 3, n_base = 3, D = c(0.1, 0.2), lo = c(0, 0.1),
                  hi = 1, gamma = 1, g_lo = NA, g_hi = NA, word = c("not read", "ahead, size open"), why = "x")
  d <- tempfile(); dir.create(d); u2r_write(a, d, "ua_diff__s.tsv"); mine <- u2r_mine(d, "ua_diff")
  b <- mine; b$word[2L] <- "ahead"; b$why <- "other"
  r <- u2r_compare_table("ua_diff", mine, b)
  ok("compare: equal", r$rows == 2L && sum(r$n_value_over, r$words_differ, r$only_mine, r$only_theirs, r$columns_missing) == 0)
  b$D[1L] <- "0.10001"; b$word[1L] <- "better"; b$lo[2L] <- sprintf("%.17g", 0.1 + 1e-10); b <- rbind(b, transform(b[1L, ], arm = "N"))
  r <- u2r_compare_table("ua_diff", mine, b)
  ok("compare: planted differences", r$n_value_over == 1L && r$words_differ == 1L && r$only_theirs == 1L && r$max_interval > 0)
  ok("compare: guard words and result classes", u2r_norm_word("guard_K0", "broken: F-b") == "broken" &&
     identical(u2r_norm_word("result", c("agree", "disagree", "interval holds 0")), c("agree", "disagree", "zero")))
  g1 <- data.frame(arm = c("a", "b", "c", "a"), ref = "K0", set = "s", id = c("F-b log score", "F-b log score", "F-c Fig. 2d above N", "F-c per-major error"), state = "holds")
  g2 <- g1[c(3L, 1L, 4L), ]; g2$state <- c("broken", "holds", "broken"); g2 <- rbind(g2, transform(g1[1L, ], ref = "K0m"))
  dg <- u2r_draw_guardrails(g1, g2)
  ok("another draw: joined on the keys", dg$n_compared == 2L && dg$n_one_side == 2L && nrow(dg$differs) == 1L && dg$differs$arm == "c" && dg$differs$other == "broken")
  ok("another draw: none differs", nrow(u2r_draw_guardrails(g1, g1)$differs) == 0L)
  ok("layer sample", { m <- data.frame(dataset_id = paste0("d", 1:200), set = rep(U2R$sets, each = 50)); p <- u2r_layer_sample(m); length(p) == 60L && !anyDuplicated(p) })
  ok("other draw differs and repeats", { a <- u2r_idx_other(as.character(1:8), "k"); identical(a, u2r_idx_other(as.character(1:8), "k")) && !identical(a, u2r_idx_main(as.character(1:8), "k")) && all(a >= 1 & a <= 8) })
}
cat(sprintf("part %s: %d passed, %d failed\n", part, n_pass, n_fail))
if (n_fail > 0L) quit(status = 1L)
