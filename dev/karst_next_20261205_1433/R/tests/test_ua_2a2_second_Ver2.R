# test_ua_2a2_second_Ver2.R -- made-up records only for R/kn_ua_2a2_second_Ver2.R (original: test_ua_2a2_second.R). Expected values: by construction, or the hand
# table R/tests/ua_2a2_hand_example.tsv. usage: test_ua_2a2_second_Ver2.R 1|2|3 (from the study folder). No real record is read.
part <- as.integer(commandArgs(trailingOnly = TRUE)[1L])
suppressPackageStartupMessages(library(digest))
for (f in c("R/kn_run2_lib.R", "R/kn_measures.R", "R/kn_forecast_measures.R", "R/kn_ua_det_check2.R")) sys.source(f, envir = globalenv())
sys.source("R/kn_split_guard.R", envir = globalenv())
kn_split_guard_start()
Sys.setenv(U3_NO_MAIN = "1")
sys.source("R/kn_ua_2a2_second_Ver2.R", envir = globalenv())
n_pass <- 0L; n_fail <- 0L
ok <- function(x, label) { if (isTRUE(x)) n_pass <<- n_pass + 1L else { n_fail <<- n_fail + 1L; cat("FAIL:", label, "\n") } }
near <- function(a, b, tol = 1e-12) length(a) == length(b) && length(a) > 0L && !anyNA(a) && !anyNA(b) && all(abs(a - b) <= tol)

# ---- the hand example (spec 10, table of main) ------------------------------------------------------------
kar <- c(A = "2.2", B = "3.2", C = "2.1", D = "3.3", E = "4.2", G = "1.1")
hand_bundle <- function(with_g = FALSE) {
  n <- data.frame(k = unname(kar), v = c(.82, .80, .78, .80, .76, .80), mean_model = c(1, 1.2, .7, 1.4, .9, .6),
                  mean_g0 = c(1, 1.2, .7, 1.4, .9, .6) - 0.5, self = 0.9,
                  sd_model = c(.03, sqrt(.01449375), .25, .05, .15, sqrt(.00309375)), sd_cal = .1,
                  shell = c(0, 1, 1, 1, 2, 1), major = c(TRUE, TRUE, FALSE, FALSE, FALSE, FALSE),
                  in_domain = c(TRUE, TRUE, TRUE, TRUE, FALSE, FALSE), dropped = c(FALSE, FALSE, FALSE, FALSE, TRUE, FALSE),
                  on_rd = c(TRUE, TRUE, TRUE, TRUE, FALSE, TRUE), cells_p0 = c(50, 30, 20, 0, 25, 0),
                  cells_t1 = c(40, 10, 30, 0, 20, 0), cells_t2 = c(50, 30, 20, 0, 25, 0), stringsAsFactors = FALSE)
  n$on_p0 <- n$cells_p0 > 0
  if (!with_g) n <- n[1:5, ]
  list(nodes = n, birth_rate = 1, F = 0.8, L = 0.3, observed_level = NULL, trend = NULL)
}
hand_draws <- function() {
  B <- hand_bundle(); n <- B$nodes; pt <- n$mean_model - B$F / n$v
  sm <- c(.03, .12, .25, .05, .15); sc <- c(.06, .30, .40, .20, .35)
  mk <- function(s) matrix(c(pt + s, pt - s), ncol = 2)
  list(model = mk(sm), cal = mk(sc))
}
if (part == 1L) {
  H <- utils::read.delim("R/tests/ua_2a2_hand_example.tsv", stringsAsFactors = FALSE, colClasses = c("character", "character", "character", "character", "numeric"))
  hv <- function(br, arm, q, item = "-") { r <- H$value[H$branch == br & H$arm == arm & H$quantity == q & H$item == item]; if (length(r) == 1L) r else NA_real_ }
  B <- hand_bundle(); Bg <- hand_bundle(TRUE); DR <- hand_draws()
  tn <- data.frame(karyotype = unname(kar[1:5]), distance = c(0, 1, 1, 2, 0), count_t0 = c(40, 10, 30, 0, 20), count_t1 = c(50, 30, 20, 0, 25),
                   in_benchmark = TRUE, rate = c(0, .1, -.15, .25, .05))
  p_true <- stats::setNames(c(.2, .6, .05, .05, .1), unname(kar[1:5]))
  cells <- stats::setNames(c(50, 30, 20, 0, 25), unname(kar[1:5])); x_all <- cells[cells > 0] / sum(cells)
  settings <- c("z", "z.c1", "z.c4", "z.sm", "z.tier")
  for (br in c("1", "2")) {
    base <- unname(U3$bases_arm[br])
    for (s in settings) {
      sh <- u3_shrink(Bg[c("nodes", "birth_rate", "F")], br, s)
      arm <- paste0("X-", s)
      lab <- names(kar)[match(sh$k, kar)]
      if (br == "1") {
        ok(near(sh$m, hv("1", "-", "m")), paste("m", br, s))
        for (q in c("delta", "s", "w", "value")) ok(near(sh[[q]], vapply(lab, function(l) hv(br, arm, q, l), 0)), paste(q, br, s))
      } else {
        sh <- u3_shrink(B, br, s); lab <- names(kar)[match(sh$k, kar)]
        ok(near(sh$m, hv("2", "-", "m")), paste("m", br, s))
        for (q in c("delta", "s", "w", "value")) ok(near(sh[[q]], vapply(lab, function(l) hv(br, arm, q, l), 0)), paste(q, br, s))
      }
    }
    D2 <- list(model = DR$model, cal = DR$cal)
    nodes <- names(u3_map(B, base))
    x0 <- u3_x0(cells[cells > 0], nodes)
    start <- x0[nodes]
    arms <- c("", paste0("-", settings), "-p", "-zp", "-p.cal")
    for (sfx in arms) {
      arm <- paste0(base, sfx); lab <- paste0("X", sfx)
      if (sfx %in% c("-p", "-zp", "-p.cal")) {
        # the hand example has two draws: build the matrix as u3_draw_matrix does, with two columns
        i <- u3_branch_nodes(B, br); n <- B$nodes[i, ]
        X <- (if (sfx == "-p.cal") DR$cal else DR$model)[i, ] + B$F / n$v
        if (sfx == "-zp") { sh <- u3_shrink(B, br, "z"); X <- sh$value + sqrt(sh$w) * (X - n$mean_model) }
        sh_j <- lapply(1:2, function(j) kua_det2(nodes, unname(X[, j]), unname(start), 0, steps = 110)$shares[, 1L])
        q <- u3_mean_shares(sh_j)
      } else q <- kua_det2(nodes, unname(u3_map(B, arm)[nodes]), unname(start), 0, steps = 110)$shares[, 1L]
      want <- vapply(c("A", "B", "C", "D", "E"), function(l) hv(br, lab, "share_day11", l), 0)
      got <- stats::setNames(rep(0, 5), c("A", "B", "C", "D", "E")); got[match(names(q), kar)] <- q
      w5 <- want[!is.na(want)]
      ok(near(unname(got[names(w5)]), unname(w5), 1e-12), paste("shares", br, lab))
      d <- u3_dist(x_all, x0[x0 > 0], q[q > 0], p_true, "hand", 11, arm, "det")
      ok(near(d[["d_all"]], hv(br, lab, "D_all"), 1e-9), paste("D_all", br, lab))
      ok(near(d[["d_own"]], hv(br, lab, "D_own"), 1e-9), paste("D_own", br, lab))
      ok(near(d[["d_score"]], hv(br, lab, "W1_to_truth"), 1e-9), paste("W1", br, lab))
      if (sfx == "") {
        ok(near(d[["d_true"]], hv(br, "-", "D_true"), 1e-9), paste("D_true", br))
        ok(near(d[["d_true_own"]], hv(br, "-", "D_true_own"), 1e-9), paste("D_true_own", br))
        ok(near(d[["d_still"]], hv(br, "-", "D_still"), 1e-9), paste("D_still", br))
      }
    }
    f0 <- u3_map(B, base); v <- stats::setNames(B$nodes$v, B$nodes$k)
    r0 <- u3_fa_rmse(tn, f0, v, B$F, 1L)
    for (s in c("", settings)) {
      lab <- if (nzchar(s)) paste0("X-", s) else "X"
      r <- u3_fa_rmse(tn, u3_map(B, if (nzchar(s)) paste0(base, "-", s) else base), v, B$F, 1L)
      for (d in 0:2) {
        h <- hv(br, lab, "rmse", as.character(d))
        if (!is.na(h)) ok(near(r$rmse[r$distance == d], h, 1e-12), paste("rmse", br, lab, d))
        hr <- hv(br, lab, "ratio", as.character(d))
        if (!is.na(hr)) ok(near(r$rmse[r$distance == d] / r0$rmse[r0$distance == d], hr, 1e-9), paste("ratio", br, lab, d))
      }
    }
  }
  # F-a: a reference karyotype off the map is cut before the weights; 5 nodes are needed by default
  ok(all(u3_fa_rmse(tn, u3_map(B, "K0m"), stats::setNames(B$nodes$v, B$nodes$k), B$F)$n_nodes == c(1, 2, 1)), "E off the map is cut")
  ok(all(is.na(u3_fa_rmse(tn, u3_map(B, "K0m"), stats::setNames(B$nodes$v, B$nodes$k), B$F)$rmse)), "below 5 nodes no value")
  # draw matrix of the arms (20 and 50 columns), shrunk draws
  Dr <- list(model = matrix(rep(DR$model, 25), nrow = 5), cal = matrix(rep(DR$cal, 25), nrow = 5))
  V <- u3_draw_matrix(B, Dr, "F1b-m-p50"); ok(identical(dim(V), c(5L, 50L)), "50 draws")
  ok(near(rowMeans(u3_draw_matrix(B, Dr, "F1b-m-p")), B$nodes$mean_model, 1e-12), "mirrored mean is the point value")
  Z <- u3_draw_matrix(B, Dr, "F1b-m-zp"); sh <- u3_shrink(B, "2", "z")
  ok(near(Z[sh$w == 0, 1L], sh$value[sh$w == 0]), "w = 0 gives the shrunk value")
  ok(identical(nrow(u3_draw_matrix(B, Dr, "K0m-p")), 4L), "branch 1 takes the map rows")
  e <- u3_effective(matrix(c(1, -1, 2, 2), 2, byrow = TRUE), 11)
  ok(near(e, c(log((exp(11) + exp(-11)) / 2) / 11, 2), 1e-12), "effective rate")
  ok(near(u3_effective(matrix(c(1, -1), 1), 11, TRUE), log((exp(11) + 1) / 2) / 11), "acted rate")
  ok(near(u3_share_le0(matrix(c(1, -1, 0, 2), 2, byrow = TRUE), c(1, 3)), (1 * .5 + 3 * .5) / 4), "share at or below 0")
  ok(identical(u3_close(c(1, 1 + 5e-7, 1 + 9e-7, 2)), 3), "close pairs")
  r <- u3_reps(list(list("11" = c(a = 1), "26" = c(a = 1), "70" = c(a = 1)), list("11" = c(b = 1), "26" = c(b = 1), "70" = c(b = 1))))
  ok(near(unname(u3_mean_shares(r[["11"]])), c(.5, .5)), "mean of replicates, list of draws")
  r <- u3_reps(list("11" = matrix(c(1, 0, 0, 1), 2, dimnames = list(c("a", "b"), NULL)), "26" = NULL, "70" = NULL))
  ok(near(unname(u3_mean_shares(r[["11"]])), c(.5, .5)), "mean of replicates, matrix by day")
}

# ---- made-up unit records ---------------------------------------------------------------------------------
ARMS <- list(abm5 = c("K0", "N", "T", "K0m", "F1a-m", "F1b-m", "F1c-m", "K0m-z", "F1b-m-z"))
ARMS$det <- c("K0", "N", "T", "K0m", "F1b-m", paste0("K0m-", c(U3$shr, U3$draw_sfx)), paste0("F1b-m-", c(U3$shr, U3$draw_sfx)))
set_info <- list("pilot_own_pool3" = c(12, 2), "pilot_cpl_old15" = c(6, 4), "pilot_bg-G" = c(6, 4), "pilot_bg-MG" = c(6, 4))
# off: named list arm -> log score offset against K0 (all sets) ; q: quality of the own-start distance (NA: constant)
mk_records <- function(off = list(), q = list(), edit = NULL, info = set_info) {
  set.seed(5)
  recs <- list()
  for (s in names(info)) for (b in seq_len(info[[s]][1L])) for (j in seq_len(info[[s]][2L])) {
    ds <- paste0("d_", s, "_", b, "_", j)
    truth <- stats::runif(3); noise <- stats::runif(3); ls0 <- stats::rnorm(3)
    m <- list(); st <- list()
    for (e in names(ARMS)) for (a in ARMS[[e]]) {
      o <- if (is.null(off[[a]])) 0 else off[[a]]
      if (a == "T") o <- 1
      qq <- if (is.null(q[[a]])) 0.8 else q[[a]]
      h <- (sum(utf8ToInt(a)) + sum(utf8ToInt(ds))) %% 17 / 17
      own <- if (is.na(qq)) rep(0.3, 3) else qq * truth + (1 - qq) * (noise + h) %% 1
      m[[length(m) + 1L]] <- data.frame(arm = a, engine = e, horizon = U3$days, scored = TRUE, status = "ok", log_score = ls0 + o,
        per_major = 0.1 + 0.01 * noise, start_share = 1, lost = if (e == "det") noise else NA_real_, fm_ok = TRUE, d_true = truth, d_all = own, d_own = own,
        d_still = 0, d_true_own = truth, d_score = noise + h, stringsAsFactors = FALSE)
      st[[length(st) + 1L]] <- data.frame(arm = a, engine = e, completed = TRUE, run_status = "ok", message = NA_character_, n_map_out = 0,
        share_le0 = if (u3_is_draw(a)) 0.1 else NA_real_, stringsAsFactors = FALSE)
    }
    fa <- expand.grid(arm = c(paste0(rep(c("K0m", "F1b-m"), each = 6), c("", paste0("-", U3$shr)))), distance = 0:2, nodes = "all", stringsAsFactors = FALSE)
    fa$branch <- ifelse(startsWith(fa$arm, "K0m"), "1", "2"); fa$n_nodes <- 8; fa$rmse <- 0.1
    kh <- do.call(rbind, lapply(c("K0", "K0m"), function(a) data.frame(arm = a, horizon = U3$days, version = "map", nodes = "all", n_S = 3,
      C = .5, Kh = noise, Kh_eq = noise + .1, n_nofinite = 0, stringsAsFactors = FALSE)))
    r <- list(dataset_id = ds, rate_id = "lit2", pilot_set = s, base_seed = paste0(s, "_b", b), design_id = paste0("T2-i", 1 + (j - 1) %% 3, "-d1"),
              n_major = 1, land_valid = TRUE, truth_valid = c("11" = TRUE, "26" = TRUE, "70" = TRUE), members = do.call(rbind, m),
              state = do.call(rbind, st), fa = fa, kh = kh)
    if (!is.null(edit)) r <- edit(r, s, b, j)
    recs[[ds]] <- r
  }
  recs
}
mk_D <- function(...) {
  D <- u3_prepare(mk_records(...), stats::setNames(character(0), character(0)))
  D$old <- D$mem[D$mem$arm %in% U3$old_arms, c("dataset_id", "arm", "engine", "horizon")]
  D$old$d_base <- D$mem$d_true[D$mem$arm %in% U3$old_arms]; D$old$pred0 <- D$mem$d_all[D$mem$arm %in% U3$old_arms]
  D
}
Wset <- function(D, s = "pilot_own_pool3", e = "abm5") u3_wide(D, s, e)

if (part == 2L) {
  U3$n_boot <- 200L
  D <- mk_D(off = list("K0m" = 0.25, "K0m-z" = 0.75), q = list("N" = NA))
  W <- Wset(D)
  x <- u3_diff_one(W, "K0m-z", "K0m")
  ok(near(x$D, 0.5) && near(x$lo, 0.5) && near(x$hi, 0.5) && near(x$gamma, 0.75) && x$word == "better" && x$n_base == 12 && x$n_units == 72, "known difference")
  ok(u3_diff_one(W, "K0m", "K0")$word == "better", "0.25 of a gain 1")
  P <- u3_pairs(W)
  ok(all(c("K0m") %in% P$ref[P$arm == "F1b-m-z"]) && "F1b-m" %in% P$ref[P$arm == "F1b-m-z"], "pairs of F1b-m-z")
  Pd <- u3_pairs(Wset(D, e = "det"))
  ok(setequal(Pd$ref[Pd$arm == "K0m-zp50"], c("K0", "N", "T", "K0m-zp")), "pairs zp50")
  ok(setequal(Pd$ref[Pd$arm == "K0m-zp"], c("K0", "N", "T", "K0m", "K0m-z")), "pairs zp")
  ok(u3_k("s", "abm5", "K0m", "K0") == "UA|2A|s|abm5|K0m-K0" && u3_k("s", "abm5", "K0m-z", "K0m") == "UA|2A2|s|abm5|K0m-z-K0m" &&
     u3_new("s", "abm5", "K0m", "K0") == "UA|2A2|s|abm5|K0m-K0", "keys")
  t1 <- u3_tables_set(W)
  ok(all(c("ua_ls", "ua_diff", "ua_diff_by_day", "ua_by_rate", "ua_w1_diff", "ua_per_major", "ua_beside_bins") %in% names(t1)), "tables made")
  ok(!any(t1$ua_beside_design$arm %in% c("K0", "N", "T")) && !any(t1$ua_beside_bins$arm %in% c("K0", "N", "T")) && nrow(t1$ua_beside_bins) > 0, "3.4 beside tables without references")
  ok(nrow(t1$ua_diff_by_day) == 3 * nrow(t1$ua_diff), "by day")
  # 5 bases: no interval, not read
  D5 <- mk_D(info = list("pilot_own_pool3" = c(5, 6)))
  y <- u3_diff_one(Wset(D5), "K0m", "K0"); ok(y$word == "not read" && is.na(y$lo) && y$why == "5 bases", "5 bases")
  ok(u3_own(Wset(D5), "K0m", "K0", key = "x")$status == "not read", "signal 5 bases")
  # a day with 19 units: the new rule does not read, Fig. 2d keeps the other days
  D19 <- mk_D(edit = function(r, s, b, j) { if (s == "pilot_own_pool3" && (b - 1) * 2 + j <= 5) r$members$scored[r$members$horizon == 70] <- FALSE; r })
  W19 <- Wset(D19)
  ok(sum(W19$units$valid & W19$units$horizon == 70) == 19, "19 units")
  ok(u3_own(W19, "K0m", "K0", key = "x")$status == "not read", "signal 19 units")
  f <- u3_fig2d_one(W19, "K0m", "K0")$row
  ok(f$status == "ok" && f$horizons == "11;26" && f$distances == "stored", "fig2d two days")
  ok(u3_fig2d_one(W19, "K0m-z", "K0m")$row$distances == "seeded", "seeded")
  # signals: constant prediction 0; difference of an arm with itself 0; known value
  s <- u3_own(W, "N", key = "x"); ok(s$status == "ok" && near(s$estimate, 0), "constant prediction has signal 0")
  Dq <- mk_D(q = list("K0m" = 1, "N" = NA))
  s <- u3_own(Wset(Dq), "K0m", "N", key = "x"); ok(near(s$estimate, 1) && near(s$lo, 1), "signal difference 1")
  # distances missing in 4% and 6% of the units
  miss <- function(k) function(r, s, b, j) { n <- (b - 1) * 2 + j; if (s == "pilot_own_pool3" && n <= k) r$members$d_own[r$members$arm == "K0m" & r$members$horizon == 11] <- NA; r }
  info25 <- list("pilot_own_pool3" = c(25, 2))
  ok(!"K0m" %in% u3_bad_arms(Wset(mk_D(edit = miss(2), info = info25))), "4 percent")
  W6 <- Wset(mk_D(edit = miss(3), info = info25))
  ok("K0m" %in% u3_bad_arms(W6), "6 percent")
  di <- u3_tab_d_i(W6, c("K0m", "F1b-m"), "X")
  ok(all(di$status[di$arm == "K0m"] == "not read") && all(di$status[di$arm == "F1b-m"] == "ok"), "D and I not read for that arm")
  nd <- u3_tab_no_distance(W6); r <- nd[nd$arm == "K0m" & nd$horizon == 11, ]
  ok(r$n_score_no_distance == 3 && r$above_5pct == "yes" && r$n_valid == 50, "no distance table")
  # X rows of D and I with a missing score: the unit leaves both rows
  Dm <- mk_D(edit = function(r, s, b, j) { if (s == "pilot_own_pool3" && b == 1) r$members$status[r$members$arm == "F1b-m" & r$members$engine == "abm5"] <- "failed"; r })
  di <- u3_tab_d_i(Wset(Dm), c("K0m", "F1b-m"), "X")
  ok(all(di$n_base == 11) && all(di$n_units == 66), "missing score leaves both X")
  # a missing arm: no units without the true landscape
  Dn <- mk_D(edit = function(r, s, b, j) { r$members <- r$members[r$members$arm != "T", ]; r })
  y <- u3_diff_one(Wset(Dn), "K0m", "K0"); ok(y$n_units == 0 && y$word == "not read", "missing arm")
  # guardrails: holds, broken, unreadable
  fa <- lapply(stats::setNames(nm = U3$main), function(s) u3_tab_fa(D, s))
  ok(near(fa[[1]]$ratio, rep(1, nrow(fa[[1]]))), "fa ratios 1")
  Ws <- u3_Ws(D, "abm5")
  g <- u3_guard_rows(Ws, fa, "K0m-z", "K0m", "own", "Z", "abm5")
  ok(u3_state_of(g[g$id == "F-b log score", ]) == "holds" && u3_state_of(g[startsWith(g$id, "F-a"), ]) == "holds", "F-a, F-b hold")
  ok(u3_state_of(g[startsWith(g$id, "F-d"), ]) == "holds", "F-d holds")
  Db <- mk_D(off = list("K0m-z" = -0.5))
  g <- u3_guard_rows(u3_Ws(Db, "abm5"), fa, "K0m-z", "K0m", "own", "Z", "abm5")
  ok(u3_state_of(g[g$id == "F-b log score", ]) == "broken", "F-b broken")
  Du <- mk_D(info = list("pilot_own_pool3" = c(12, 2), "pilot_cpl_old15" = c(5, 5), "pilot_bg-G" = c(5, 4), "pilot_bg-MG" = c(6, 4)))
  g <- u3_guard_rows(u3_Ws(Du, "abm5"), fa, "K0m-z", "K0m", "r3", "Z", "abm5")
  ok(u3_state_of(g[g$id == "F-b log score", ]) == "unreadable", "F-b unreadable")
  ok(u3_state_of(data.frame(state = c("unreadable", "broken"))) == "broken", "broken before unreadable")
  # the rule of 5.2
  Dg <- mk_D(q = list("N" = NA, "K0" = 0.8, "K0m" = 1, "F1b-m" = NA))
  t2 <- u3_tab_c(u3_Ws(Dg, "abm5", U3$main), c("K0m", "F1b-m"))
  a <- t2$ua_guard52[t2$ua_guard52$set == "pilot_own_pool3", ]
  ok(a$state[a$C == "K0m"] == "holds" && a$part1[a$C == "K0m"] == "met", "5.2 holds")
  ok(a$part1[a$C == "F1b-m"] == "not met" && a$part2[a$C == "F1b-m"] == "broken" && a$state[a$C == "F1b-m"] == "broken", "5.2 broken")
  t3 <- u3_tab_c(u3_Ws(D5 <- mk_D(info = list("pilot_own_pool3" = c(5, 6))), "abm5", "pilot_own_pool3"), c("K0m", "F1b-m"))
  ok(all(t3$ua_guard52$state == "cannot be read"), "5.2 cannot be read")
  ok(nrow(t2$ua_sel52) == 10 && nrow(t2$ua_d_i_C) == 8 && sum(t2$ua_sel52$arm == "K0" & t2$ua_sel52$ref == "N") == 2, "rows of 5.2 and D, I")
  s <- u3_tab_signal(Wset(D))
  ok(all(c("ua_fig2d", "ua_sel", "ua_sel_by_day", "ua_sel_rate", "ua_forms") %in% names(s)) && !any(s$ua_fig2d$ref == "T") && any(s$ua_fig2d$arm == "T"), "signal tables")
  ok(nrow(s$ua_forms) == 12, "forms")
  ok(near(u3_interval_of("T2-i2-d3"), 26) && u3_bin(11, 26) == "below1" && u3_bin(70, 11) == "above3", "bins")
  # 3.1: the copies of ua_fig2d, also where its status is not ok (the value stays)
  s5 <- u3_tab_signal(Wset(D5 <- mk_D(info = list("pilot_own_pool3" = c(5, 6)))))
  f <- s5$ua_fig2d[s5$ua_fig2d$arm == "K0m" & s5$ua_fig2d$ref == "K0", ]
  g <- s5$ua_sel[s5$ua_sel$arm == "K0m" & s5$ua_sel$ref == "K0" & s5$ua_sel$kind == "difference from all starting cells", ]
  ok(f$status == "not evaluable" && is.finite(f$estimate) && identical(g$estimate, f$estimate) && identical(g$status, f$status) && is.na(g$lo), "3.1 ua_sel copies fig2d")
  r <- s5$ua_forms[s5$ua_forms$arm == "F1a-m" & s5$ua_forms$ref == "F1b-m" & s5$ua_forms$reading == "signal from all starting cells", ]
  ok(is.finite(r$value) && is.na(r$lo), "3.1 fourth row of ua_forms copies fig2d")
  # 3.2, 3.3: the rule of 5.2
  keep_own <- u3_own
  iv <- function(lo, hi, est = (lo + hi) / 2, status = "ok") list(n_units = 72L, n_base = 12L, estimate = est, lo = lo, hi = hi, status = status)
  g52 <- function(n, k, bad = character(0)) { u3_own <<- function(W, a, b, i, key, draw) if (b == "N") n else k; u3_guard52_one(Wset(D), "K0m", 1:72, bad) }
  x <- g52(iv(-0.5, -0.4), iv(0.2, 0.3), bad = "K0")
  ok(x$part1 == "not met" && x$part2 == "cannot be read" && x$state == "cannot be read", "3.2 one part unreadable")
  x <- g52(iv(0.2, 0.3, status = "not read"), iv(-0.5, -0.4))
  ok(x$part2 == "broken" && x$state == "cannot be read", "3.2 broken part with an unreadable one")
  ok(g52(iv(0.2, 0.3), iv(-0.5, -0.4))$state == "broken", "3.2 broken")
  ok(g52(iv(0.2, 0.3), iv(0.2, 0.3))$hangs == "", "3.3 no end near 0")
  ok(all(vapply(list(list(iv(0.01, 0.3), iv(0.2, 0.3)), list(iv(-0.3, -0.01), iv(0.2, 0.3)), list(iv(0.2, 0.3), iv(0.005, 0.3)),
                     list(iv(0.2, 0.3), iv(-0.3, -0.005))), function(p) g52(p[[1]], p[[2]])$hangs != "", TRUE)), "3.3 each of the four ends, bound included")
  u3_own <<- keep_own
  # 3.5: rows are always written; F-d needs one valid unit only
  faD <- lapply(stats::setNames(nm = U3$main), function(s) u3_tab_fa(D, s))
  Da <- mk_D(off = list("K0m-z" = 0.5), edit = function(r, s, b, j) { if (s != "pilot_own_pool3") r$members <- r$members[r$members$arm != "K0m-z", ]; r })
  g <- u3_guard_rows(u3_Ws(Da, "abm5"), faD, "K0m-z", "K0m", "own", "Z", "abm5")
  gh <- u3_guard_rows(u3_Ws(D, "abm5"), faD, "K0m-z", "K0m", "own", "Z", "abm5")
  ok(nrow(g) == nrow(gh) && all(g$state[g$set != "pilot_own_pool3" & !startsWith(g$id, "F-a")] == "unreadable"), "3.5 rows without data are unreadable")
  g3 <- u3_guard_rows(u3_Ws(Da, "abm5"), faD, "K0m-z", "K0", "r3", "Z", "abm5")
  ok(sum(g3$set == "pilot_bg-G") == 2 && all(g3$state[g3$set == "pilot_bg-G"] == "unreadable"), "3.5 r3 rows without data")
  D1b <- mk_D(info = list("pilot_own_pool3" = c(1, 3)))
  g <- u3_guard_rows(u3_Ws(D1b, "abm5", "pilot_own_pool3"), list(), "K0m-z", "K0m", "own", "P", "abm5")
  fd <- g[startsWith(g$id, "F-d"), ]
  ok(fd$state == "holds" && fd$n_base == 1, "3.5 F-d with one base")
  # 3.11: valid units of an arm are those with a row in members
  D11 <- mk_D(edit = function(r, s, b, j) { if (j > 1) r$members <- r$members[r$members$arm != "K0m-p50", ]; r })
  W11 <- Wset(D11, e = "det")
  nd <- u3_tab_no_distance(W11)
  ok(all(nd$n_valid[nd$arm == "K0m-p50"] == 12) && all(nd$n_valid[nd$arm == "K0m-p"] == 24), "3.11 no distance table")
  g <- u3_guard_rows(list("pilot_own_pool3" = W11), list(), "K0m-p50", "K0m-p", "own", "P", "det")
  fd <- g[startsWith(g$id, "F-d"), ]
  ok(fd$n_units == 36 && near(fd$value, 0) && fd$state == "holds", "3.11 F-d")
  W0 <- W11; W0$A[["K0m-p50"]]$has <- FALSE
  ok(!any(u3_tab_no_distance(W0)$arm == "K0m-p50") && !any(u3_tab_close(W0)$arm == "K0m-p50"), "3.11 no row without a valid unit")
  # 3.12: close pairs over the valid units, with or without a score
  D12 <- mk_D(edit = function(r, s, b, j) { r$members$d_all <- 1; r$members$d_own <- 2; if (b == 1) r$members$status[r$members$arm == "K0m"] <- "failed"; r })
  cl <- u3_tab_close(Wset(D12)); r <- cl[cl$arm == "K0m" & cl$horizon == 11, ]
  ok(r$n_data_sets == 24 && r$pairs_all == choose(24, 2) && r$pairs_own == choose(24, 2), "3.12 close pairs")
  # 3.13: the sheet of branch 1
  B <- hand_bundle(); DR <- hand_draws(); DR <- list(model = matrix(rep(DR$model, 25), 5), cal = matrix(rep(DR$cal, 25), 5))
  B0 <- B; B0$nodes$cells_p0[B0$nodes$on_rd] <- 0
  ok(is.null(u3_z_one(B0, DR)), "3.13 no starting cell on the map: left out")
  z <- u3_z_one(B, DR)
  item <- function(set, b) list(dataset_id = paste(set, b), base = paste0(set, b), set = set, share = z$share, sd = z$sd)
  items <- c(lapply(1:6, item, set = "pilot_own_pool3"), list(NULL), lapply(1:5, item, set = "pilot_cpl_old15"))
  t <- u3_z_tables(items)
  ok(nrow(t$ua_z_shares) == 4 * 3 * 6 && nrow(t$ua_z_sd) == 4 * 5, "3.13 every row")
  r <- t$ua_z_shares[t$ua_z_shares$set == "pilot_bg-G" & t$ua_z_shares$stratum == "dropped" & t$ua_z_shares$denominator == "s_floor", ]
  ok(r$n_data_sets_node == 0 && r$n_base_cells == 0 && is.na(r$node_w0) && r$read_nodes == "not read", "3.13 a stratum that no data set has")
  ok(all(t$ua_z_shares$read_nodes %in% c("yes", "not read")), "3.13 read_nodes words")
  ru <- t$ua_z_rules
  ok(all(ru$stageC_old[ru$rule == "stratum at neutral"] == "no"), "3.13 not read is not at neutral")
  ne <- ru[ru$rule == "no effect" & ru$denominator == "s_floor", ]
  ok(ne$stageC_old == "" && ne$both == "" && t$ua_z_verdict$no_effect[1] == "not given" && t$ua_z_verdict$rung_Z_b1[1] == "read", "3.13 no answer")
  # 3.14: the vectors as they stand, so that the seeded distance is the same to the last bit
  set.seed(3); ks <- paste(rep(1:4, each = 4), rep(1:4, 4), sep = ".")
  a <- stats::setNames(sample(1:50, 16), ks); b <- stats::setNames(stats::runif(16), ks); b <- b / sum(b)
  direct <- function(x, y, key) { u <- sort(union(names(x), names(y)), method = "radix"); set.seed(kn_run2_seed(key), "Mersenne-Twister", "Inversion", "Rejection")
    fm_w1(fm_cn(u), fm_on(x, u), fm_on(y, u)) }
  d <- u3_dist(a, b[1:8], b, a, "x", 11, "K0m+default", "det")
  ok(identical(d[["d_all"]], direct(a, b, "UA|w1|x|11|K0m|det|all")) && identical(d[["d_true"]], direct(a, a, "UA|w1|x|11|-|-|true")) &&
     identical(d[["d_own"]], direct(b[1:8], b, "UA|w1|x|11|K0m|det|own")) && identical(d[["d_still"]], direct(a, b[1:8], "UA|w1|x|11|K0m|det|still")), "3.14 distances")
  l <- u3_layer_sum(u3_check("d_all", c(1, 1, 1), c(1, 1 + 1e-8, 1.1), 1e-9))
  ok(l$n_over == 2 && l$n_le_1e6 == 1, "3.14 differences up to 1e-6 counted apart")
  # 1.4: the records of the scoring default in their own folder
  dd <- tempfile("u3r_"); dir.create(file.path(dd, "lab", "units_u1_default", "lit2"), recursive = TRUE); dir.create(file.path(dd, "lab", "units_u1", "lit2"), recursive = TRUE)
  saveRDS(list(dataset_id = "x", tag = "default"), file.path(dd, "lab", "units_u1_default", "lit2", "x__ua_s2a2_units.rds"))
  saveRDS(list(dataset_id = "x", tag = "main"), file.path(dd, "lab", "units_u1", "lit2", "x__ua_s2a2_units.rds"))
  ok(u3_load_records(dd, "lab", "ua_s2a2_units", "units_u1_default")[["x"]]$tag == "default" && u3_load_records(dd, "lab", "ua_s2a2_units")[["x"]]$tag == "main", "1.4 folders")
  # resample indices: the main draw is fm_boot_indices, the other one differs
  U3$n_boot <- 10000L
  ok(identical(u3_idx_main(letters[1:6], "k"), fm_boot_indices(letters[1:6], "k", 10000L)$idx), "main indices")
  ok(!identical(u3_idx_other(letters[1:6], "k"), u3_idx_main(letters[1:6], "k")), "other indices")
}

if (part == 3L) {
  U3$n_boot <- 200L
  fa_of <- function(D) lapply(stats::setNames(nm = U3$main), function(s) u3_tab_fa(D, s))
  dec <- function(D, setting, sheet = "read") u3_decide(u3_Ws(D, "abm5"), u3_Ws(D, "det"), fa_of(D), u3_tab_draws(D, u3_Ws(D, "det")), sheet, setting)
  # Z better, all guardrails: moves up; the draws arm then is zp
  D <- mk_D(off = list("K0m-z" = 0.5, "K0m-zp" = 0.9, "K0m-zp50" = 0.9))
  r <- dec(D, "own")
  s1 <- r$ua_steps[r$ua_steps$branch == "1" & r$ua_steps$rung == "Z", ]
  ok(s1$decision == "moves up" && s1$current_after == "K0m-z" && r$C[1] == "K0m-z" && r$C[2] == "F1b-m", "Z moves up")
  tr <- r$ua_trigger[r$ua_trigger$branch == "1", ]
  ok(tr$draws_arm == "K0m-zp" && tr$line50 == "holds" && tr$trigger == "yes", "trigger yes")
  ok(r$ua_trigger$trigger[r$ua_trigger$branch == "2"] == "no", "trigger no")
  ok(r$ua_v3$verdict[r$ua_v3$branch == "1"][1] == "passed", "V3 passed")
  ok(r$ua_v3$verdict[r$ua_v3$branch == "2"][1] == "V3 of 2A-1 stands", "V3 of 2A-1 stands")
  ok(dec(D, "own", "not read")$C[1] == "K0m", "branch 1 rung Z not read")
  # a step that moves up in one reading and not in the other: signal from all cells below K0 but not below the current
  Dr <- mk_D(off = list("K0m-z" = 0.5), q = list("K0" = 1, "K0m" = 0.3, "K0m-z" = 0.3, "N" = NA))
  Dr$mem$d_own[Dr$mem$arm == "K0m-z"] <- Dr$mem$d_own[Dr$mem$arm == "K0m"]; Dr$mem$d_all[Dr$mem$arm == "K0m-z"] <- Dr$mem$d_all[Dr$mem$arm == "K0m"]
  Dr$old$pred0[Dr$old$arm == "K0"] <- Dr$old$d_base[Dr$old$arm == "K0"]
  a <- dec(Dr, "own"); b <- dec(Dr, "r3")
  ok(a$C[1] == "K0m-z" && b$C[1] == "K0m", "own moves up, r3 does not")
  ok(a$ua_steps$guard_r3[1] == "broken" && a$ua_steps$guard_own[1] == "holds", "guard words")
  # V3 failed and not read
  Df <- mk_D(off = list("K0m-z" = 0.5))
  i <- Df$mem$arm == "K0m-z" & Df$mem$engine == "det"; Df$mem$log_score[i] <- Df$mem$log_score[i] - 1
  r <- dec(Df, "own")
  ok(r$ua_v3$verdict[1] == "failed" && r$ua_trigger$trigger[1] == "not read: V3", "V3 failed")
  Dn <- mk_D(info = list("pilot_own_pool3" = c(12, 2), "pilot_cpl_old15" = c(5, 5), "pilot_bg-G" = c(6, 4), "pilot_bg-MG" = c(6, 4)))
  v <- u3_v3(u3_Ws(Dn, "abm5"), u3_Ws(Dn, "det"), "1")
  ok(v$verdict[1] == "not read" && v$result[2] == "no interval", "3.9 no interval")
  Dv <- mk_D(off = list("K0m-z" = 0.5)); Dv$mem$status[Dv$mem$arm == "K0m-z" & Dv$mem$engine == "det" & Dv$mem$set == "pilot_cpl_old15"] <- "failed"
  Dv$mem$cnt <- u3_counts_score(Dv$mem$status, Dv$mem$log_score, Dv$mem$fm_ok)
  v <- u3_v3(u3_Ws(Dv, "abm5"), u3_Ws(Dv, "det"), "1")
  ok(v$result[2] == "no DET value" && v$verdict[1] == "not read", "3.9 no DET value")
  i <- Dv$mem$arm == "K0m-z" & Dv$mem$engine == "det" & Dv$mem$set == "pilot_own_pool3"; Dv$mem$log_score[i] <- Dv$mem$log_score[i] - 1
  ok(u3_v3(u3_Ws(Dv, "abm5"), u3_Ws(Dv, "det"), "1")$verdict[1] == "failed", "3.9 the other sign gives failed")
  # 3.6: the 50-draw line
  dr <- function(v1, v2, nb = c(6, 6)) data.frame(set = U3$main, arm = "K0m-p50", reading = "50 against 20", value = c(v1, v2), n_base = nb)
  ok(u3_line50(dr(0.004, -0.005), "K0m-p50") == "holds" && u3_line50(dr(0.004, -0.0051), "K0m-p50") == "fails" &&
     u3_line50(dr(0.001, 0.001, c(5, 5)), "K0m-p50") == "not read" && u3_line50(NULL, "K0m-p50") == "not read", "line of 0.005")
  ok(u3_line50(dr(0.2, 0.001, c(6, 5)), "K0m-p50") == "not read" && u3_line50(dr(0.2, NA), "K0m-p50") == "not read", "3.6 one set unreadable: not read")
  # 3.7: the trigger
  w <- c("better", "not decided")
  ok(u3_trigger_of("holds", "passed", w) == "yes" && u3_trigger_of("holds", "V3 of 2A-1 stands", w) == "yes" &&
     u3_trigger_of("holds", "passed", c("better", "behind, size open")) == "no" && u3_trigger_of("holds", "passed", c("better", "not read")) == "no", "trigger rule")
  ok(u3_trigger_of("holds", "not read", w) == "not read: V3" && u3_trigger_of("holds", "failed", w) == "not read: V3" &&
     u3_trigger_of("fails", "not read", w) == "not read: V3" && u3_trigger_of("fails", "passed", w) == "not read: line fails" &&
     u3_trigger_of("not read", "passed", w) == "not read: line not read", "3.7 causes")
  # 3.8: the row of rung P
  p <- dec(D, "own")$ua_steps; p <- p[p$rung == "P", ]
  ok(all(p$step_up_words == "-") && all(p$decides == "-") && all(startsWith(p$guard_own, "beside: ")) && all(startsWith(p$guard_r3, "beside: ")) &&
     identical(p$decision, c("trigger: yes", "trigger: no")) && identical(p$current_after, c("K0m-z", "F1b-m")), "3.8 rung P")
  # 3.5: a missing arm never lets a step move up
  Dm5 <- mk_D(off = list("K0m-z" = 0.5), edit = function(r, s, b, j) { if (s == "pilot_bg-G") r$members <- r$members[r$members$arm != "K0m-z", ]; r })
  r <- dec(Dm5, "own")
  ok(r$ua_steps$decision[1] == "stays" && r$ua_steps$guard_own[1] == "unreadable" && r$C[1] == "K0m", "3.5 missing arm: stays")
  # 3.10: the units of 5.2 in all four sets
  Dall <- mk_D()
  cc <- u3_tab_c(c(u3_Ws(Dall, "abm5"), u3_Ws(Dall, "det")), c("K0m", "F1b-m"))
  ok(setequal(cc$ua_sel52$set, U3$sets) && setequal(cc$ua_d_i_C$set, U3$sets) && setequal(cc$ua_guard52$set, U3$main) &&
     nrow(cc$ua_sel52) == 4 * 2 * 5 && nrow(cc$ua_guard52) == 2 * 2 * 2, "3.10 sets")

  # the comparison itself: a scorer's folder written by hand with the words of 3.7 to 3.9
  Dh <- mk_D(off = list("K0m-z" = 0.5, "F1b-m-z" = 0.25), q = stats::setNames(as.list(rep(1, length(unique(unlist(ARMS))))), unique(unlist(ARMS))),
             info = list("pilot_own_pool3" = c(12, 2), "pilot_cpl_old15" = c(5, 5), "pilot_bg-G" = c(6, 4), "pilot_bg-MG" = c(6, 4)))
  Dh$mem$status[Dh$mem$arm == "F1b-m-z" & Dh$mem$engine == "det"] <- "failed"
  Dh$mem$cnt <- u3_counts_score(Dh$mem$status, Dh$mem$log_score, Dh$mem$fm_ok)
  r <- dec(Dh, "own")
  hd <- tempfile("u3h_"); mine <- file.path(hd, "mine"); root <- file.path(hd, "root")
  for (n in c("ua_steps", "ua_trigger", "ua_v3", "ua_config")) u3_write(r[[n]], file.path(mine, "own"), paste0(n, ".tsv"))
  dir.create(file.path(root, "score_main"), recursive = TRUE)
  wl <- function(name, ...) writeLines(gsub(" *[|] *", "\t", c(...)), file.path(root, "score_main", paste0(name, ".tsv")))
  steps <- c("branch|rung|new|ref|engine|word_pool3|word_stageC_old|step_up_words|guard_own|guard_r3|decides|decision|current_after",
    "1|Z|K0m-z|K0m|abm5|better|not read|no|unreadable: fewer than 6 bases|broken|own|stays|K0m",
    "1|P|K0m-p|K0m|det|no difference|not read|-|beside: unreadable|beside: broken|-|trigger: not read (V3 is not read)|K0m",
    "2|Z|F1b-m-z|F1b-m|abm5|better|not read|no|unreadable|broken|own|stays|F1b-m",
    "2|P|F1b-m-p|F1b-m|det|no difference|not read|-|beside: unreadable|beside: broken|-|trigger: not read (V3 is not read)|F1b-m")
  wl("ua_steps", steps)
  wl("ua_v3", "branch|set|abm_D|abm_lo|abm_hi|det_D|result|verdict",
     "1|pilot_own_pool3|0.5|0.5|0.5|0.5|agree|not read", "1|pilot_cpl_old15|0.5|NA|NA|0.5|no interval|not read",
     "2|pilot_own_pool3|0.25|0.25|0.25|NA|no DET value|not read", "2|pilot_cpl_old15|0.25|NA|NA|NA|no interval|not read")
  wl("ua_trigger", "branch|base|X_star|draws_arm|line50|v3|word_pool3|word_stageC_old|trigger",
     "1|K0m|K0m|K0m-p|not read|not read|no difference|not read|not read (V3)",
     "2|F1b-m|F1b-m|F1b-m-p|not read|not read|no difference|not read|not read (V3)")
  three <- function() { x <- u3_compare(mine, root, "main"); t <- x$table[x$table$table %in% c("ua_steps", "ua_v3", "ua_trigger"), ]; list(setting = x$setting, t = t) }
  bad <- function(t) sum(t$n_value_over, t$words_differ, t$only_mine, t$only_theirs, abs(t$columns_missing))
  x <- three()
  if (bad(x$t) > 0) print(x$t)
  ok(x$setting == "own" && all(x$t$rows == c(2, 4, 4)[match(x$t$table, c("ua_trigger", "ua_steps", "ua_v3"))]) && bad(x$t) == 0, "comparison: hand-written folder agrees")
  wl("ua_steps", sub("trigger: not read (V3 is not read)|K0m", "trigger: no|K0m", steps, fixed = TRUE))
  x <- three()
  ok(bad(x$t) == 1 && x$t$words_differ[x$t$table == "ua_steps"] == 1, "comparison: one planted change does not agree")
  dd <- u3_tab_draws(mk_D(off = list("K0m-p50" = 0.001)), u3_Ws(D, "det"))
  ok(all(c("50 against 20", "share at 0 or less") %in% dd$reading) && near(dd$value[dd$reading == "share at 0 or less"], rep(0.1, sum(dd$reading == "share at 0 or less"))), "draws table")
  # scoring default: C against K0 at the default rate without a true landscape
  Dd <- mk_D()
  dmem <- Dd$mem[Dd$mem$arm %in% c("K0", "N", "K0m", "F1b-m"), ]
  dmem$arm <- paste0(dmem$arm, "+default"); dmem$log_score[dmem$arm == "K0m+default"] <- dmem$log_score[dmem$arm == "K0m+default"] - 1
  Dd$mem <- dmem
  x <- u3_tab_default(u3_Ws(Dd, "abm5"), c("K0m", "F1b-m"))
  ok(x$ua_fd$state[1] == "broken" && x$ua_fd$state[2] == "holds" && all(is.na(x$ua_default$gamma)) && x$ua_default$word[x$ua_default$arm == "K0m+default"][1] == "behind, size open", "F-d")
  Dm <- list(map_acc = data.frame(set = "pilot_own_pool3", land_valid = TRUE, base = rep(paste0("b", 1:6), 2), dataset_id = rep(paste0("d", 1:6), 2),
                                  fit = rep(c("default", "balance_free"), each = 6), quantity = "rmse_d0", value = rep(c(1, 1.5), each = 6)))
  m <- u3_tab_map(Dm, "pilot_own_pool3"); ok(near(m$value[m$kind == "minus default"], 0.5), "map accuracy")
  # the whole program on made-up records: the parts, then compare against a copy of its own tables
  tmp <- tempfile("u3_"); study <- file.path(tmp, "study"); out <- file.path(tmp, "out"); dir.create(study, recursive = TRUE)
  B <- hand_bundle(); DRs <- hand_draws(); DRs <- list(model = matrix(rep(DRs$model, 25), 5), cal = matrix(rep(DRs$cal, 25), 5), nodes = B$nodes)
  saveRDS(B, file.path(tmp, "b.rds")); saveRDS(DRs, file.path(tmp, "d.rds"))
  D <- mk_D(off = list("K0m-z" = 0.5))
  u3_setup <- function(study) invisible(TRUE)
  u3_data <- function(study, scoring = "main", records = FALSE) D
  u3_tasks <- function(study) data.frame(dataset_id = D$meta$dataset_id, rate_id = "lit2", base_seed = D$meta$base, pilot_set = D$meta$set)
  u3_bundle_file <- function(study, what, rate_id, ds) file.path(tmp, if (what == "maps") "b.rds" else "d.rds")
  u3_read_rec <- function(f, need_run = TRUE) if (file.exists(f)) readRDS(f) else NULL
  run <- function(...) invisible(utils::capture.output(u3_main(c(..., "--out", out))))
  run("sheet")
  for (s in U3$sets) for (e in U3$engines) { run("tables", "--set", s, "--engine", e); run("signal", "--set", s, "--engine", e) }
  run("cross"); run("draw")
  ok(file.exists(file.path(out, "draw_depends.tsv")), "draw part")
  root <- file.path(study, U3$label)
  conf <- u3_mine(file.path(out, "own"), "ua_config")
  n_tab <- 0L
  for (name in setdiff(names(u3_keys), u3_default_only)) {
    x <- u3_rbind(list(u3_mine(file.path(out, "common"), name), u3_mine(file.path(out, "own"), name)))
    if (name == "ua_sel") x <- u3_rbind(list(x, u3_mine(file.path(out, "own"), "ua_sel52")))
    if (name == "ua_d_i") x <- u3_rbind(list(x, u3_mine(file.path(out, "own"), "ua_d_i_C")))
    if (name == "ua_guardrails") x <- u3_mine(file.path(out, "own"), name)
    if (is.null(x)) { cat("no table:", name, "\n"); next }
    f <- u3_scorer_file(root, "main", name); dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE)
    utils::write.table(x, f, sep = "\t", row.names = FALSE, quote = FALSE, na = "NA"); n_tab <- n_tab + 1L
  }
  ok(n_tab == length(setdiff(names(u3_keys), u3_default_only)), "all tables exist")
  r <- u3_compare(out, root, "main")
  bad <- r$table[is.na(r$table$rows) | r$table$n_value_over + r$table$words_differ + r$table$only_mine + r$table$only_theirs + abs(r$table$columns_missing) > 0, ]
  if (nrow(bad)) print(bad)
  ok(r$setting == "own" && nrow(bad) == 0L, "compare: its own tables agree")
  f <- u3_scorer_file(root, "main", "ua_diff"); x <- u3_read_tsv(f); x$D[1] <- as.numeric(x$D[1]) + 1e-6; x$word[2] <- "other"; x <- x[-3, ]
  utils::write.table(x, f, sep = "\t", row.names = FALSE, quote = FALSE, na = "NA")
  y <- u3_compare(out, root, "main")$table; y <- y[y$table == "ua_diff", ]
  ok(y$n_value_over == 1 && y$words_differ == 1 && y$only_mine == 1 && y$only_theirs == 0, "compare sees differences")
  # scoring default through the program
  Dd <- D; dmem <- D$mem; dmem$arm <- paste0(dmem$arm, "+default"); Dd$mem <- dmem[dmem$arm != "T+default", ]
  Dd$state$arm <- paste0(Dd$state$arm, "+default"); Dd$kh$arm <- paste0(Dd$kh$arm, "+default")
  Dd$map_acc <- data.frame(set = "pilot_own_pool3", land_valid = TRUE, base = "b1", dataset_id = "d1", fit = "default", quantity = "rmse_d0", value = 1)
  u3_data <- function(study, scoring = "main", records = FALSE) Dd
  U3$label <- "lab"; dir.create(file.path(study, "lab", "second_u1", "own"), recursive = TRUE); dir.create(file.path(study, "lab", "second_u1", "r3"), recursive = TRUE)
  for (s in c("own", "r3")) utils::write.table(conf, file.path(study, "lab", "second_u1", s, "ua_config.tsv"), sep = "\t", row.names = FALSE, quote = FALSE)
  old <- setwd(study)
  out2 <- file.path(tmp, "out_default")
  invisible(utils::capture.output({
    u3_main(c("tables", "--set", "pilot_own_pool3", "--engine", "abm5", "--scoring", "default", "--out", out2))
    u3_main(c("cross", "--scoring", "default", "--out", out2))
  }))
  setwd(old)
  ok(all(file.exists(file.path(out2, c("own/ua_default.tsv", "own/ua_fd.tsv", "common/ua_map_accuracy.tsv", "common/ua_ls__pilot_own_pool3_abm5.tsv")))), "default parts write")
  x <- u3_mine(file.path(out2, "common"), "ua_sel"); y <- u3_mine(file.path(out2, "common"), "ua_sel_by_day")
  ok(all(x$ref == "-") && all(x$kind == "signal from the own start") && "K0m+default" %in% x$arm && all(y$ref == "-") && nrow(y) == 3 * nrow(x), "3.15 default signal of one arm")
  # the layer on the hand bundle: records built with the same functions, so that the code path runs and finds a planted error
  TG <- list(parent = stats::setNames(c(50, 30, 20, 25), unname(kar[c(1, 2, 3, 5)])), ref_set = data.frame(karyotype = unname(kar[1:5]), fitness = c(1, 1, 1, 1, 1)),
             horizons = lapply(stats::setNames(nm = c("11", "26", "70")), function(h) list(scored_forecast = TRUE, draw = stats::setNames(c(1, 3), unname(kar[1:2])),
               truth_on_U = stats::setNames(c(2, 6, 1), unname(kar[1:3])), truth_out_cells = 1, S_size = 10, truth_cells = 10)))
  tn <- data.frame(karyotype = unname(kar[1:5]), distance = c(0, 1, 1, 2, 0), count_t0 = 1:5, count_t1 = 5:9, in_benchmark = TRUE, rate = (1:5) / 10)
  DRl <- hand_draws(); DRl <- list(model = matrix(rep(DRl$model, 25), 5), cal = matrix(rep(DRl$cal, 25), 5))
  x_all <- TG$parent / sum(TG$parent)
  recs <- list(); members <- list(); kh <- list()
  for (a in c("K0m", "K0m-z", "K0m-p", "K0m-zp")) {
    f <- u3_map(B, a); x0 <- u3_x0(TG$parent, names(f))
    rec <- list(map = data.frame(k = names(f), mean = unname(f)), x0 = x0, status = c("11" = "ok", "26" = "ok", "70" = "ok"), beta_forecast = 1e-3)
    if (u3_is_draw(a)) {
      V <- u3_draw_matrix(B, DRl, a)
      z <- lapply(1:20, function(j) kua_det2(rownames(V), unname(V[, j]), unname(x0[rownames(V)]), 1e-3)$shares)
      rec$replicates <- lapply(1:20, function(j) stats::setNames(lapply(1:3, function(h) z[[j]][, h]), c("11", "26", "70")))
      rec$q <- stats::setNames(lapply(1:3, function(h) Reduce(`+`, lapply(z, function(m) m[, h])) / 20), c("11", "26", "70"))
      eff <- data.frame(k = rownames(V))
      for (h in U3$days) { eff[[paste0("eff", h)]] <- u3_effective(V, h); eff[[paste0("acted", h)]] <- u3_effective(V, h, TRUE) }
      rec$extra <- list(effective = eff, draws = list(share_le0 = u3_share_le0(V, B$nodes$cells_p0[1:4])))
    } else {
      z <- kua_det2(names(f), unname(f), unname(x0), 1e-3)$shares
      rec$q <- stats::setNames(lapply(1:3, function(h) z[, h]), c("11", "26", "70"))
    }
    recs[[a]] <- rec
    mm <- lapply(c("11", "26", "70"), function(h) {
      q <- rec$q[[h]]; q <- q[q > 0] / sum(q[q > 0]); th <- TG$horizons[[h]]
      d <- u3_dist(x_all, x0[x0 > 0], q, th$draw / sum(th$draw), "hand", h, a, "det")
      cbind(data.frame(arm = a, engine = "det", horizon = as.numeric(h), status = "ok", log_score = u3_log_score(th$truth_on_U, q, 10, 1),
                       per_major = u3_per_major_value(unname(kar[1:2]), q, th$truth_on_U, 10), start_share = sum(TG$parent[intersect(names(TG$parent), names(f))]) / sum(TG$parent)), t(d))
    })
    members[[a]] <- do.call(rbind, mm)
    v <- if (u3_is_draw(a)) u3_effective(u3_draw_matrix(B, DRl, a), 11) else f
    z <- u3_kh(v, TG$ref_set, TG$horizons[["11"]]$truth_on_U, 10, 11)
    kh[[a]] <- data.frame(arm = a, horizon = 11, version = "map", nodes = "all", n_S = z$n_S, C = z$C, Kh = z$Kh, Kh_eq = z$Kh_eq, n_nofinite = 0)
  }
  fa <- u3_fa_rmse(tn, u3_map(B, "K0m"), stats::setNames(B$nodes$v, B$nodes$k), B$F)
  UR <- list(dataset_id = "hand", n_major = 2, members = do.call(rbind, members), kh = do.call(rbind, kh),
             fa = data.frame(branch = "1", arm = "K0m", nodes = "all", distance = fa$distance, n_nodes = fa$n_nodes, rmse = fa$rmse),
             state = data.frame(arm = names(recs), engine = "det", share_le0 = vapply(names(recs), function(a) if (u3_is_draw(a)) recs[[a]]$extra$draws$share_le0 else NA_real_, 0)))
  l <- u3_layer_sum(u3_layer_one(B, DRl, TG, UR, tn, function(a, e) recs[[a]], TRUE))
  if (sum(l$n_over, l$one_side) > 0) print(l)
  ok(sum(l$n_over, l$one_side) == 0 && all(c("draws:second_propagator", "d_true_own", "fa:n_nodes", "kh_Kh", "draws:effective") %in% l$quantity), "layer agrees with itself")
  UR$members$log_score[1] <- UR$members$log_score[1] + 1e-6
  l <- u3_layer_sum(u3_layer_one(B, DRl, TG, UR, tn, function(a, e) recs[[a]], FALSE))
  ok(l$n_over[l$quantity == "log_score"] == 1, "layer finds a planted error")
}
cat("part", part, ":", n_pass, "passed,", n_fail, "failed\n")
if (n_fail > 0L) quit(status = 1L)
