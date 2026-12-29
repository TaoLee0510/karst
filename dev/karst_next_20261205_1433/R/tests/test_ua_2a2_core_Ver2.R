# test_ua_2a2_core_Ver2.R -- from R/tests/test_ua_2a2_core.R (sha256 f4efd7cf2274dbb5adffa87bebeae7d287c2e3b1bf93935634e98b4294833b8f), by step 2A.9f (briefs/UA_2A.9f_fix.md). Changed: one case added (a record of the second branch that
# begins with a part of its starting cells stops, the planted defect P13 of log/UA_2A.9c_audit.md). Part A's code is unchanged. The original's header follows.
# test_ua_2a2_core.R -- the tests of line UA, step 2A.9 part A: every test of part 10 of design/D_UA_STAGE2A2_r4.md that concerns the files of part A (shrinkage, draws, distances, the hand example,
# the arms and roots and gates, the remake of 10.6 (b), the fits at the default rate). A new file. Made-up data only; no real record is read; no score is made.
#
#   Rscript R/tests/test_ua_2a2_core_Ver2.R     R_LIBS: a karst library and an alfakR with predict_evo (f93b2d2 on RED). One core.
#   KT_CODE  folder whose own files are tested (default: the study; a mutation run points it at a changed copy)
#   KT_PART  "pure" leaves out the parts that fit (default: all)
# Exit 0 = every test passes.

this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
KT_STUDY <- normalizePath(file.path(dirname(this), "..", ".."))
KT_CODE <- Sys.getenv("KT_CODE", KT_STUDY)
suppressPackageStartupMessages(library(digest))
source(file.path(KT_STUDY, "R", "tests", "kn_ua_2a2_test_lib.R"))
for (f in c("R/kn_guard.R", "R/kn_ua_s1_io.R", "R/kn_ua_s2a_lib.R", "R/kn_ua_2a2_lib.R")) source(kt_code_path(f))
for (f in unique(c(kua22_deps("fc"), kua22_deps("fit")))) if (endsWith(f, ".R")) source(file.path(KT_STUDY, f))
for (f in c("R/kn_ua_shrink.R", "R/kn_ua_2a2_propagate.R", "R/kn_ua_2a2_fit.R")) source(kt_code_path(f))
for (p in c("karst", "alfakR")) suppressPackageStartupMessages(loadNamespace(p))
pij <- kua2_pij()
part <- Sys.getenv("KT_PART", "all")
HT <- kt22_hand_table()
SETTINGS <- c("z", "c1", "c4", "sm", "tier")
suffix <- function(s) if (s == "z") "X-z" else paste0("X-z.", s)

kt_block("scripts load before their setup", {
  for (f in c("R/kn_ua_shrink.R", "R/kn_ua_2a2_propagate.R", "R/kn_ua_2a2_fit.R", "R/kn_ua_2a2_lib.R"))
    kt_ok(paste(f, "needs nothing when it is read (run as a script, its setup comes last)"), { sys.source(kt_code_path(f), envir = new.env(parent = baseenv())); TRUE })
  kt_ok("shrinkage declares needs_truth = FALSE", isFALSE(KUA22_SHRINK$needs_truth))
})

kt_block("start of the second branch", {
  res <- function(share) list(x0 = c(a = 1), start_share = share)
  kt_stops("an arm of the second branch that begins with 0.9 of its starting cells stops", kua22_check_start("F1b-m-z", res(0.9), list(x0 = c(a = 1)), "x"), "does not begin with every starting cell")
  kt_ok("an arm of the second branch that begins with every starting cell passes", isTRUE(kua22_check_start("F1b-m-z", res(1), list(x0 = c(a = 1)), "x")))
})

# ---- shrinkage: the hand example ----------------------------------------------------------------------------------------------------------------

det_dir <- file.path(normalizePath(tempdir()), "kt_det")
unlink(det_dir, recursive = TRUE)
kua2_det_build(file.path(KT_STUDY, "src", "kn_ua_det.cpp"), det_dir, det_dir)
DL <- kua2_det_load(det_dir, file.path(KT_STUDY, "src", "kn_ua_det.cpp"))

kt_block("hand example: values and weights", {
  for (br in 1:2) {
    b <- kt22_hand_bundle(with_g = br == 1L)
    idx <- kua22_branch_idx(b, br)
    items <- if (br == 1L) c("A", "B", "C", "D", "G") else c("A", "B", "C", "D", "E")
    for (s in SETTINGS) {
      x <- kua22_shrink_bundle(b, idx, s)
      at <- match(unname(KT22_KEYS[items]), x$k)
      arm <- suffix(s)
      for (q in c("delta", "s", "w", "value")) kt_ok(sprintf("branch %d, %s: %s equals the table within 1e-12", br, arm, q), kt_close(x[[q]][at], kt22_rows(HT, br, arm, q, items), 1e-12))
    }
    kt_ok(sprintf("branch %d: m equals the table within 1e-12", br), kt_close(kua22_shrink_bundle(b, idx, "z")$m, HT$value[HT$branch == br & HT$quantity == "m"], 1e-12))
  }
})

kt_block("shrinkage rules", {
  b <- kt22_hand_bundle(with_g = TRUE)
  one <- kua22_branch_idx(b, 1L); two <- kua22_branch_idx(b, 2L)
  kt_ok("branch 1: no node off R_d", all(b$nodes$on_rd[one]) && !any(b$nodes$name[one] == "E"))
  kt_ok("branch 2: every node of the bundle", identical(two, seq_len(nrow(b$nodes))))
  moved <- b; moved$nodes$mean_model[moved$nodes$name == "E"] <- 40; moved$nodes$cells_p0[moved$nodes$name == "E"] <- 9999
  kt_ok("m of branch 1 uses only the cells on its map", identical(kua22_shrink_bundle(moved, one, "z")$m, kua22_shrink_bundle(b, one, "z")$m) &&
          abs(kua22_shrink_bundle(moved, two, "z")$m - kua22_shrink_bundle(b, two, "z")$m) > 1)
  all_rd <- b; all_rd$nodes$cells_p0[all_rd$nodes$name == "E"] <- 0
  kt_ok("with every starting cell on KARST's map the m of both branches is equal", identical(kua22_shrink_bundle(all_rd, one, "z")$m, kua22_shrink_bundle(all_rd, two, "z")$m))
  kt_ok("the cell-weighted mean of the new values minus m is reported and is not 0", {
    x <- kua22_shrink_bundle(b, two, "z"); cells <- b$nodes$cells_p0[two]; kt_close(x$mean_minus_m, sum(cells * x$value) / sum(cells) - x$m, 1e-15) && abs(x$mean_minus_m) > 1e-4 })
  w1 <- b; w1$birth_rate <- 0; w1$nodes$sd_model <- 0
  kt_ok("w forced to 1: X-z = X bit for bit", { x <- kua22_shrink_bundle(w1, two, "z"); identical(x$value, w1$nodes$mean_model[two]) && all(x$w[x$delta != 0] == 1) })
  w0 <- b; w0$nodes$sd_model <- 1e9
  kt_ok("w forced to 0: every value is m", { x <- kua22_shrink_bundle(w0, two, "z"); all(x$w == 0) && identical(x$value, rep(x$m, length(x$value))) })
  kt_ok("a node at delta 0 has w 0 (not NaN)", { x <- kua22_shrink_values(c(1, 2), c(0, 0), 0, c(0, 0), c(0.8, 0.8), c(TRUE, TRUE), 1, "z"); identical(x$w, c(0, 1)) && identical(x$value, c(1, 2)) })
  kt_ok("s uses the floor 0.009 birth_rate (1 + shell) / v", kt_close(kua22_shrink_s(0.1, 2, 3, 0.5), sqrt(0.01 + (0.009 * 2 * 4 / 0.5)^2), 1e-15) && identical(kua22_shrink_s(0.1, 2, 3, 0.5, FALSE), 0.1))
  kt_ok("tier: the limit acts only at nodes without a training cell", {
    x <- kua22_shrink_values(c(0.6, 0.6), rep(sqrt(0.00309375), 2), 1, c(1, 1), c(0.8, 0.8), c(FALSE, TRUE), 1, "tier")
    kt_close(x$value, c(0.88, 1 - 0.955 * 0.4), 1e-12) && kt_close(x$w, c(0.91, 0.955), 1e-12) })
  kt_ok("tier: the limit is max(2 s, 0.05), a small s gives the 0.05", { x <- kua22_shrink_values(0.0, 0, 0, 0, 0.8, FALSE, 1, "tier"); kt_close(x$value, 0.95, 1e-15) })
  for (bad in list(list("sd_model", Inf), list("shell", NA_real_))) {
    q <- b; q$nodes[[bad[[1L]]]][2L] <- bad[[2L]]
    kt_stops(paste("a non-finite", bad[[1L]], "stops the task"), kua22_shrink_bundle(q, two, "z"), bad[[1L]])
    kt_stops(paste("a non-finite", bad[[1L]], "stops the task for sm too"), kua22_shrink_bundle(q, two, "sm"), bad[[1L]])
  }
  q <- b; q$birth_rate <- NA_real_
  kt_stops("a non-finite birth_rate stops the task", kua22_shrink_bundle(q, two, "z"), "birth_rate")
  q <- b; q$nodes$cells_p0[q$nodes$on_rd] <- 0
  kt_ok("no starting cell on the branch's map: no m, no shrunk map", is.null(kua22_shrink_bundle(q, one, "z")))
  kt_stops("an unknown setting is refused", kua22_shrink_bundle(b, two, "c3"), "unknown shrinkage setting")
  kt_ok("trained = a training cell at any time point", identical(kua22_trained(data.frame(cells_t1 = c(0, 1, 0), cells_t2 = c(0, 0, 3))), c(FALSE, TRUE, TRUE)))
  r <- b$nodes$v * b$nodes$mean_model - b$F
  x <- kua22_shrink_bundle(w1, two, "z")
  kt_ok("F-a: the net rate from the shrunk value equals r where w = 1", kt_close(w1$nodes$v * x$value - w1$F, r, 1e-12))
})

# ---- the hand example carried through to shares and distances ------------------------------------------------------------------------------

kt_block("hand example: shares and distances", {
  p <- kt22_truth()
  nodes_of <- list(c("A", "B", "C", "D"), c("A", "B", "C", "D", "E"))
  for (br in 1:2) {
    base <- KUA22$bases[br]
    b <- kt22_hand_bundle(FALSE); d <- kt22_hand_draws(b)
    items <- nodes_of[[br]]; keys <- unname(KT22_KEYS[items])
    arms <- c(X = base, `X-z` = paste0(base, "-z"), `X-z.c1` = paste0(base, "-z.c1"), `X-z.c4` = paste0(base, "-z.c4"), `X-z.sm` = paste0(base, "-z.sm"), `X-z.tier` = paste0(base, "-z.tier"),
              `X-p` = paste0(base, "-p"), `X-zp` = paste0(base, "-zp"), `X-p.cal` = paste0(base, "-p.cal"))
    for (i in seq_along(arms)) {
      a <- kua22_arm(arms[[i]]); name <- names(arms)[i]
      m <- kua22_map(a$arm, b, b$parent)
      D <- if (is.na(a$draws)) matrix(m$map$mean, ncol = 1L) else kua22_draw_values(b, d, a$draws, m$idx, 2L)
      if (!is.na(a$draws) && !is.null(m$shrink)) D <- kua22_shrink_draws(D, m$shrink$f, m$shrink$value, m$shrink$w)
      x0 <- kn_e2_on(b$parent, m$map$k); x0 <- x0 / sum(x0)
      run <- kua22_det_shares(DL, pij, m$map$k, D, x0, 0, 11)
      q <- kua22_mean_shares(run$reps, m$map$k, 11)$q[["11"]]
      kt_ok(sprintf("branch %d, %s: shares at day 11 equal the table within 1e-12", br, name), kt_close(unname(kn_e2_on(q, keys)), kt22_rows(HT, br, name, "share_day11", items), 1e-12))
      dist <- kua22_distances("hand", 11, a$arm, "det", b$parent / sum(b$parent), x0, q, p)
      kt_ok(sprintf("branch %d, %s: distances D_all, D_own, W1_to_truth within 1e-6", br, name),
            kt_close(unname(dist[c("all", "own", "score")]), c(kt22_rows(HT, br, name, "D_all", "-"), kt22_rows(HT, br, name, "D_own", "-"), kt22_rows(HT, br, name, "W1_to_truth", "-")), 1e-6))
      if (name == "X") kt_ok(sprintf("branch %d: distances D_true, D_true_own, D_still within 1e-6", br),
            kt_close(unname(dist[c("true", "true_own", "still")]), c(kt22_rows(HT, br, "-", "D_true", "-"), kt22_rows(HT, br, "-", "D_true_own", "-"), kt22_rows(HT, br, "-", "D_still", "-")), 1e-6))
    }
  }
})

# ---- arms, roots, names, gates, hashes -------------------------------------------------------------------------------------------------------

kt_block("arms and engines", {
  want <- c(outer(c("", "-z", "-z.c1", "-z.c4", "-z.sm", "-z.tier", "-p", "-zp", "-p.cal", "-p50", "-zp50"), KUA22$bases, function(s, b) paste0(b, s)), "K0", "N", "T")
  kt_ok("the arms are those of spec part 1 for both branches, and K0, N, T", setequal(kua22_arms$arm, want) && nrow(kua22_arms) == length(want))
  eng <- function(a) sort(kua22_engines_of(a, "true"))
  kt_ok("engines of the bases and the shrunk arm", identical(eng("K0m"), sort(c("abm5", "det", "abm20", "abm50"))) && identical(eng("F1b-m-z"), eng("K0m")))
  kt_ok("the other shrinkage settings are propagator only", all(vapply(c("K0m-z.c1", "K0m-z.c4", "F1b-m-z.sm", "F1b-m-z.tier"), function(a) identical(eng(a), "det"), TRUE)))
  kt_ok("draws: propagator and 20 runs; the contrast propagator only; 50 draws propagator and 50 runs",
        identical(eng("K0m-p"), sort(c("det", "abm20"))) && identical(eng("F1b-m-zp"), eng("K0m-p")) && identical(eng("K0m-p.cal"), "det") && identical(eng("F1b-m-p50"), sort(c("det", "abm50"))))
  kt_ok("references are new records on 20 and 50 runs only", identical(eng("T"), sort(c("abm20", "abm50"))) && identical(eng("N"), eng("T")) && identical(eng("K0"), eng("T")))
  a <- function(x) kua22_arm(x)
  kt_ok("branch, base, setting and draws of an arm", identical(c(a("K0m-zp")$branch, a("F1b-m-zp50")$branch), c(1L, 2L)) && identical(a("F1b-m-zp50")$base, "F1b-m") &&
          identical(c(a("K0m-zp")$shrink, a("K0m-zp")$draws), c("z", "model")) && identical(a("K0m-zp")$n_draw, 20L) && identical(a("F1b-m-zp50")$n_draw, 50L) && identical(a("K0m-p.cal")$draws, "cal") && is.na(a("K0m-p.cal")$shrink))
  d <- function(x, fit) sort(kua22_engines_of(x, fit))
  kt_ok("default rate: bases and -z on 5 runs and the propagator, draws on the propagator", identical(d("K0m", "default"), c("abm5", "det")) && identical(d("F1b-m-z", "balance_free"), c("abm5", "det")) &&
          identical(d("F1b-m-p", "default"), "det") && identical(d("K0m-zp", "balance_free"), "det"))
  kt_ok("default rate: K0 and N on the propagator of the default fit only; nothing else", identical(d("K0", "default"), "det") && identical(d("N", "default"), "det") && !length(d("K0", "balance_free")) &&
          !length(d("T", "default")) && !length(d("K0m-z.c1", "default")) && !length(d("K0m-p.cal", "default")) && !length(d("K0m-p50", "default")))
  kt_ok("initial_state = free has no forecast", all(vapply(kua22_arms$arm, function(x) length(kua22_engines_of(x, "initial_free")) == 0L, TRUE)))
  kt_stops("an arm on an engine it is not run on is refused", kua22_check_arm("K0m-p", "abm5"), "not run")
  kt_stops("an unknown arm is refused", kua22_check_arm("K0m-q", "det"), "unknown arm")
  kt_stops("an unknown ua_fit is refused", kua22_check_arm("K0m", "det", "x"), "unknown ua_fit")
  kt_ok("a remake is a base on 5 runs or the propagator at the true rate, nothing else", kua22_is_remake("K0m", "abm5", "true") && kua22_is_remake("F1b-m", "det", "true") &&
          !kua22_is_remake("K0m", "abm20", "true") && !kua22_is_remake("K0m-z", "det", "true") && !kua22_is_remake("K0m", "det", "default"))
  kt_ok("runs per engine", identical(KUA22$n_seeds[c("abm5", "det", "abm20", "abm50")], c(abm5 = 5L, det = 5L, abm20 = 20L, abm50 = 50L)))
})

kt_block("roots, names and the gate of the 20-run part", {
  st <- file.path(normalizePath(tempdir()), "kt22_ref"); unlink(st, recursive = TRUE)
  out <- file.path(st, "results_hpc", "ua", "ua_s2a2_20261226"); in_ <- file.path(st, "results_hpc", "ua", "ua_s2a_20261225")
  dir.create(out, recursive = TRUE); dir.create(in_, recursive = TRUE); dir.create(file.path(st, "log"))
  kt_ok("write root: the dated ua_s2a2 folder is taken", identical(kua22_out_root(st, paste0(out, "/")), out))
  for (bad in c("", in_, file.path(st, "results_hpc", "ua", "ua_s2a2_x"), file.path(st, "results_local", "ua", "ua_s2a2_20261226"), file.path(out, "sub"), "results_hpc/ua/ua_s2a2_20261226"))
    kt_stops(paste0("write root refused: '", sub(st, "<study>", bad, fixed = TRUE), "'"), kua22_out_root(st, bad), "refused")
  kt_ok("read root: the folder of 2A-1 is taken", identical(kua22_in_root(st, in_), in_))
  for (bad in c("", out, file.path(st, "results_hpc", "ua", "ua_s2a_20261226"))) kt_stops(paste0("read root refused: '", basename(bad), "'"), kua22_in_root(st, bad), "refused")
  kt_stops("a write into the read root is refused", kua2_assert_out(file.path(in_, "a.rds"), out), "outside")
  kt_ok("row ids: as in 2A-1 at the true rate, with the fit at the default rate", identical(kua22_fc_row_id("d", "K0m-z", "det"), "d__fc__ua__K0m-z__det") &&
          identical(kua22_fc_row_id("d", "K0m-z", "det", "default"), "d__fc__ua__K0m-z__det__default") && identical(kua22_bundle_row_id("d", "balance_free"), "d__ua__bundle__balance_free"))
  kt_ok("forecast files: forecasts and det at the true rate, *_default/<fit> at the default rate",
        identical(kua22_fc_file("R", "K0m-z", "abm20", "lit1", "d"), "R/forecasts/K0m-z/lit1/d__fc__ua__K0m-z__abm20.rds") &&
        identical(kua22_fc_file("R", "K0m-p.cal", "det", "lit1", "d"), "R/det/K0m-p.cal/lit1/d__fc__ua__K0m-p.cal__det.rds") &&
        identical(kua22_fc_file("R", "K0m", "det", "lit1", "d", "balance_free"), "R/det_default/balance_free/K0m/lit1/d__fc__ua__K0m__det__balance_free.rds"))
  kt_ok("the bundle and draws of the true rate come from the read root, the others from the write root", identical(kua22_bundle_file("I", "O", "true", "lit1", "d"), "I/maps/lit1/d__ua__bundle.rds") &&
          identical(kua22_bundle_file("I", "O", "default", "lit1", "d"), "O/maps_default/default/lit1/d__ua__bundle.rds") && identical(kua22_draws_file("I", "O", "true", "lit1", "d"), "I/draws/lit1/d__ua__draws.rds") &&
          identical(kua22_draws_file("I", "O", "balance_free", "lit1", "d"), "O/draws_default/balance_free/lit1/d__ua__draws.rds"))
  kt_stops("20 runs are refused without the gate file", kua22_runs20_gate(st, "abm20"), "not released")
  writeLines("FAIL", file.path(st, "log", "gate_ua_s2a2_runs20.txt"))
  kt_stops("50 runs are refused when the gate says FAIL", kua22_runs20_gate(st, "abm50"), "not released")
  writeLines(c("not yet", "PASS"), file.path(st, "log", "gate_ua_s2a2_runs20.txt"))
  kt_stops("the first line decides", kua22_runs20_gate(st, "abm20"), "not released")
  kt_ok("5 runs and the propagator need no gate", isTRUE(kua22_runs20_gate(st, "abm5")) && isTRUE(kua22_runs20_gate(st, "det")))
  writeLines("PASS main 2026", file.path(st, "log", "gate_ua_s2a2_runs20.txt"))
  kt_ok("a first line starting with PASS releases them", isTRUE(kua22_runs20_gate(st, "abm20")) && isTRUE(kua22_runs20_gate(st, "abm50")))
})

FILES <- unique(c(KUA2_FIT_CODE, KUA2_FC_CODE, kua2_deps(c("fit", "fc")), KUA22_FC_CODE, KUA22_FIT_CODE, kua22_deps("fc"), kua22_deps("fit"), KUA2_FIRST, KUA2$spec_file, KUA22$spec_file, KUA22$pinned_list))

kt_block("hashes of the sourced files", {
  h <- kt_fake_study(FILES, file.path(normalizePath(tempdir()), "kt22_hash"))
  kt_ok("the frozen files of 2A-1 and both specs are accepted", { kua22_check_sources(h, kua22_deps("fc")); kua22_check_sources(h, kua22_deps("fit")); TRUE })
  cat("\n# changed\n", file = file.path(h, "R", "kn_ua_propagate_Ver2.R"), append = TRUE)
  kt_stops("a sourced file that differs from the frozen list is a stop", kua22_check_sources(h, kua22_deps("fc")), "differs")
  h <- kt_fake_study(FILES, file.path(normalizePath(tempdir()), "kt22_hash"))
  cat("\n", file = file.path(h, KUA22$spec_file), append = TRUE)
  kt_stops("a changed spec is a stop", kua22_check_sources(h, kua22_deps("fc")), "spec")
  h <- kt_fake_study(FILES, file.path(normalizePath(tempdir()), "kt22_hash"))
  cat("\n", file = file.path(h, KUA22$pinned_list), append = TRUE)
  kt_stops("a changed pinned list is a stop", kua22_check_sources(h, kua22_deps("fc")), "code list")
})

# ---- distances -----------------------------------------------------------------------------------------------------------------------------

kt_block("distances", {
  x_all <- c(`2.2` = 40, `3.2` = 24, `2.1` = 16, `4.2` = 20); p <- kt22_truth()
  x0 <- x_all[1:3]
  got <- kua22_distances("d", 11, "K0m", "det", x_all, x0, x0, p)
  kt_ok("own-start distance is 0 for a forecast equal to its start", identical(unname(got["own"]), 0) && got[["still"]] > 0 && got[["all"]] == got[["still"]])
  full <- kua22_distances("d", 11, "F1b-m", "det", x_all, x_all, x0, p)
  kt_ok("every starting cell in the start: own copied from all, true_own from true, still 0", identical(full[["own"]], full[["all"]]) && identical(full[["true_own"]], full[["true"]]) && identical(full[["still"]], 0))
  kt_ok("a start that leaves out a karyotype is not full", got[["true_own"]] != got[["true"]])
  kt_ok("no forecast: all, own and score are NA, the others stay", { z <- kua22_distances("d", 11, "K0m", "det", x_all, x0, NULL, p); all(is.na(z[c("all", "own", "score")])) && !anyNA(z[c("true", "still", "true_own")]) })
  kt_ok("no truth: true, true_own and score are NA", { z <- kua22_distances("d", 11, "K0m", "det", x_all, x0, x0, NULL); all(is.na(z[c("true", "true_own", "score")])) && !anyNA(z[c("all", "own", "still")]) })
  kt_ok("the key: ids, day, arm, engine, quantity; arm and engine are - for the true distance",
        identical(kua22_w1_key("d", 26, "K0m-z", "abm5", "own"), "UA|w1|d|26|K0m-z|abm5|own") && identical(kua22_w1_key("d", 26, "K0m-z", "abm5", "true"), "UA|w1|d|26|-|-|true"))
  kt_stops("an unknown quantity is refused", kua22_w1_key("d", 11, "K0", "det", "both"), "unknown distance")
  calls <- 0L
  stub <- function(cn, a, b) { calls <<- calls + 1L; calls }
  z <- kua22_distances("d", 11, "F1b-m", "det", x_all, x_all, c(`2.2` = 1), p, w1 = stub)
  kt_ok("a full start: three calls only; own is the all value, true_own the true value, still 0", calls == 3L && identical(z[["own"]], z[["all"]]) && identical(z[["true_own"]], z[["true"]]) && identical(z[["still"]], 0))
  calls <- 0L
  invisible(kua22_distances("d", 11, "K0m", "det", x_all, x0, c(`2.2` = 1), p, w1 = stub))
  kt_ok("a start with cells left out: six calls", calls == 6L)
  seen <- list()
  w1 <- function(cn, a, b) { seen[[length(seen) + 1L]] <<- list(RNGkind(), stats::runif(1)); 1 }
  RNGkind("L'Ecuyer-CMRG", "Inversion", "Rejection")
  invisible(kua22_distances("d", 11, "K0m", "det", x_all, x0, x0, p, w1 = w1))
  want <- vapply(c("true", "all", "own", "still", "true_own", "score"), function(qn) { RNGkind("Mersenne-Twister", "Inversion", "Rejection"); set.seed(kn_run2_seed(kua22_w1_key("d", 11, "K0m", "det", qn))); stats::runif(1) }, 0)
  kt_ok("each call is preceded by the fixed kinds and its own seed", length(seen) == 6L && setequal(vapply(seen, `[[`, 0, 2L), want) && all(vapply(seen, function(z) identical(z[[1L]], KUA22$rng_kind), TRUE)))
  RNGkind("L'Ecuyer-CMRG", "Inversion", "Rejection"); set.seed(7); before <- .Random.seed; kinds <- RNGkind()
  v1 <- kua22_w1_seeded(fm_cn(c("2.2", "3.2")), c(1, 0), c(0, 1), "UA|w1|k", w1 = function(cn, a, b) stats::runif(1))
  kt_ok("generator kinds and state are unchanged after the call", identical(.Random.seed, before) && identical(RNGkind(), kinds))
  v2 <- kua22_w1_seeded(fm_cn(c("2.2", "3.2")), c(1, 0), c(0, 1), "UA|w1|k", w1 = function(cn, a, b) stats::runif(1))
  kt_ok("the same value twice", identical(v1, v2))
  RNGkind("Mersenne-Twister", "Inversion", "Rejection")
  rm(".Random.seed", envir = globalenv())
  invisible(kua22_w1_seeded(fm_cn(c("2.2", "3.2")), c(1, 0), c(0, 1), "UA|w1|k"))
  kt_ok("with no state before, none is left", !exists(".Random.seed", envir = globalenv(), inherits = FALSE))
  set.seed(1)
})

# ---- the propagator and the draws, on the hand bundle ----------------------------------------------------------------------------------------

kt_block("draws on the propagator", {
  b <- kt22_hand_bundle(FALSE); d <- kt22_hand_draws(b)
  m <- kua22_map("F1b-m", b, b$parent)
  keys <- m$map$k
  D <- kua22_draw_values(b, d, "model", m$idx, 2L)
  kt_ok("draw value = column of the draws file plus F / v", kt_close(D[, 1L], b$nodes$mean_model + c(0.03, 0.12, 0.25, 0.05, 0.15), 1e-12) && kt_close(D[, 2L], b$nodes$mean_model - c(0.03, 0.12, 0.25, 0.05, 0.15), 1e-12))
  kt_ok("branch 1 takes the rows of its map only", identical(rownames(kua22_draw_values(b, d, "model", kua22_map("K0m", b, b$parent)$idx, 2L)), keys[1:4]))
  kt_stops("fewer columns than the draws of the arm is refused", kua22_draw_values(b, d, "model", m$idx, 20L), "fewer than 20")
  other <- d; other$nodes <- rev(other$nodes)
  kt_stops("draws of other nodes are refused", kua22_draw_values(b, other, "model", m$idx, 2L), "not those")
  beta <- 0.002; h <- c(11, 26, 70); parent <- b$parent
  res <- kua22_det_draws(DL, pij, m$map, D, parent, beta, h)
  eng <- kua2_det_engine(DL, pij)
  each <- lapply(seq_len(ncol(D)), function(j) { mm <- m$map; mm$mean <- D[, j]; eng(mm, parent, beta, h, 1:5, letters[1:5]) })
  kt_ok("each draw is propagated once from the branch's start: its shares are those of the propagator bit for bit",
        all(vapply(seq_len(ncol(D)), function(j) identical(res$replicates[[j]], each[[j]]$q), TRUE)) && identical(res$x0, each[[1L]]$x0) && identical(res$start_share, each[[1L]]$start_share))
  mean_shares <- lapply(c("11", "26", "70"), function(hh) rowMeans(vapply(each, function(e) kn_e2_on(e$q[[hh]], keys), numeric(length(keys)))))
  kt_ok("the forecast is the plain mean of the share vectors (not of cell numbers)", all(vapply(1:3, function(i) kt_close(unname(kn_e2_on(res$q[[i]], keys)), unname(mean_shares[[i]]), 1e-12), TRUE)) && all(res$status == "ok"))
  run_sum <- Reduce(`+`, lapply(seq_len(ncol(D)), function(j) kua2_det_steps(DL, kua2_det_kernel(DL, keys, beta, pij), D[, j], res$x0, 700L)$x[, 1L]))
  kt_ok("the mean of the cell numbers would be another forecast", max(abs(run_sum / sum(run_sum) - kn_e2_on(res$q[["70"]], keys))) > 1e-4)
  kt_ok("lost mass: mean over the draws, per day", kt_close(unname(res$extra$lost), unname(rowMeans(vapply(each, function(e) e$extra$lost, numeric(3)))), 1e-14) && identical(dim(res$extra$lost_draws), c(2L, 3L)))
  orig <- kua2_det_kernel; count <- 0L
  assign("kua2_det_kernel", function(...) { count <<- count + 1L; orig(...) }, envir = globalenv())
  invisible(kua22_det_draws(DL, pij, m$map, D, parent, beta, h))
  assign("kua2_det_kernel", orig, envir = globalenv())
  kt_ok("the kernel is built once per map and rate", count == 1L)
  eq <- matrix(m$map$mean, length(keys), 20L)
  same <- kua22_det_draws(DL, pij, m$map, eq, parent, beta, h)
  point <- eng(m$map, parent, beta, h, 1:5, letters[1:5])
  kt_ok("all draws equal to the point values: the forecast is the point forecast within 1e-12", all(vapply(1:3, function(i) kt_close(unname(kn_e2_on(same$q[[i]], keys)), unname(kn_e2_on(point$q[[i]], keys)), 1e-12), TRUE)))
  kt_ok("equal draws give the shares bit for bit", identical(same$q, point$q))
  kt_ok("a value of 0 or less is kept (the engine's clamp acts, nothing is cut off)", { dn <- D; dn[3L, 1L] <- -0.4; r <- kua22_det_draws(DL, pij, m$map, dn, parent, beta, h); all(r$status == "ok") && !identical(r$q, res$q) })
  kt_ok("a draw without a population is left out of the mean and counted", {
    x <- kua22_mean_shares(list(list(`11` = c(a = 1)), list(`11` = NULL), list(`11` = c(b = 1))), c("a", "b"), 11)
    identical(x$q[["11"]], c(a = 0.5, b = 0.5)) && identical(unname(x$n_live), 2L) })
  kt_ok("no draw with a population: no forecast", is.null(kua22_mean_shares(list(list(`11` = NULL)), "a", 11)$q[["11"]]))
  kt_stops("a forecast needs a positive beta", kua22_det_draws(DL, pij, m$map, D, parent, 0, h), "beta")
  kt_ok("no starting cell on the map is a recorded outcome", identical(unname(kua22_det_draws(DL, pij, m$map, D, c(`9.9` = 3), beta, h)$status[1L]), "no start cell on the map"))
  S <- kua22_shrink_draws(D, m$map$mean, m$map$mean, rep(1, 5L))
  kt_ok("shrunk draws with w = 1 are the draws, bit for bit", identical(S, D))
  S <- kua22_shrink_draws(D, m$map$mean, rep(0.97, 5L), rep(0, 5L))
  kt_ok("shrunk draws with w = 0 are the shrunk value, bit for bit", identical(as.numeric(S), rep(0.97, 10L)))
  S <- kua22_shrink_draws(D, m$map$mean, m$map$mean + 0.1, rep(0.25, 5L))
  kt_ok("shrunk draws: value + sqrt(w) (draw - f)", kt_close(as.numeric(S), as.numeric(m$map$mean + 0.1 + 0.5 * (D - m$map$mean)), 1e-15))
  V <- rbind(c(0.2, -0.1), c(0, 0.4), c(0.3, 0.5))
  kt_ok("share of draws at 0 or less, weighted by starting cells", kt_close(kua22_share_le0(V, c(10, 30, 60)), (10 * 0.5 + 30 * 0.5 + 60 * 0) / 100, 1e-15) && is.na(kua22_share_le0(V, c(0, 0, 0))))
  e <- kua22_effective(c("a", "b", "c"), V, c(11, 70))
  kt_ok("effective rate (1/h) log mean exp(h f), with the values and with max(f, 0)",
        kt_close(e$eff11, log(rowMeans(exp(11 * V))) / 11, 1e-12) && kt_close(e$acted70, log(rowMeans(exp(70 * pmax(V, 0)))) / 70, 1e-12) && identical(e$k, c("a", "b", "c")))
  kt_ok("the effective rate does not overflow", all(is.finite(kua22_effective("a", matrix(c(40, 60), 1L), 70)$eff70)))
})

# ---- the made-up study -------------------------------------------------------------------------------------------------------------------------

if (part == "pure") quit(status = if (kt_done()) 1L else 0L)

Sys.setenv(KN_E2_TEST_ENGINE_POP = "4000")
fs <- own <- cpl <- NULL
kt_block("made-up study", {
  fs <<- kt_fake_study(FILES)
  dir.create(file.path(fs, "log"), showWarnings = FALSE)
  kt_guard(fs); kn_split_guard_start(tables_dir = file.path(fs, "design", "tables"))
  own <<- kt22_dataset(fs, "kt_own", "popA", kt_counts_off(), coupled = FALSE)
  cpl <<- kt22_dataset(fs, "kt_cpl", "popB", kt_counts_in(), coupled = TRUE)
  kt_ok("made-up study: stored records of both rates are written", !is.null(own$default$k_sha) && !is.null(cpl$true$fit_sha))
})
in_root <- file.path(fs, "results_hpc", "ua", "ua_s2a_20261225")
out_root <- file.path(fs, "results_hpc", "ua", "ua_s2a2_20261226")
BU <- list(); DR <- list(); ORIG <- list()

kt_block("the records of 2A-1 (made with the code of 2A-1)", {
  rows <- list(c(list(task = 1L, row_id = "kt_own__ua__bundle", kind = "bundle"), own$true), c(list(task = 2L, row_id = "kt_cpl__ua__bundle", kind = "bundle"), cpl$true))
  tf <- kt_table(fs, "b1.tsv", rows)
  for (i in 1:2) invisible(utils::capture.output(kua2_fit_task(fs, in_root, tf, i)))
  mk <- list(c("K0m", "abm5"), c("K0m", "det"), c("F1b-m", "abm5"), c("F1b-m", "det"), c("K0", "det"))
  rows <- list(); i <- 0L
  for (ds in list(own$true, cpl$true)) for (m in mk) { i <- i + 1L; rows[[i]] <- c(list(task = i, row_id = kua2_fc_row_id(ds$dataset_id, m[1L], m[2L]), kind = "forecast", ua_arm = m[1L], ua_engine = m[2L]), ds) }
  tf <- kt_table(fs, "f1.tsv", rows)
  for (j in seq_len(i)) invisible(utils::capture.output(kua2_fc_task(fs, in_root, tf, j, det_dir)))
  for (ds in c("kt_own", "kt_cpl")) {
    BU[[ds]] <- kua2_read_done(kua2_bundle_file(in_root, "r1", ds))
    DR[[ds]] <- readRDS(kua2_draws_file(in_root, "r1", ds))
    for (m in mk) ORIG[[paste(ds, m[1L], m[2L])]] <- kua2_read_done(kua2_fc_file(in_root, m[1L], m[2L], "r1", ds))
  }
  kt_ok("2A-1 bundles, draws and stored forecasts exist", length(ORIG) == 10L && !is.null(BU$kt_own$rec$nodes))
})

listing <- function(dir) sort(vapply(list.files(dir, recursive = TRUE, full.names = TRUE), function(f) digest::digest(file = f, algo = "sha256"), ""))
BEFORE <- listing(in_root)

# A forecast row of the made-up study with the sha256 the table step would record.
row_of <- function(ds, task, arm, engine, ...) {
  x <- kt22_fc_row(ds, task, arm, engine, bundle_sha = BU[[ds$dataset_id]]$sha, draws_sha = BU[[ds$dataset_id]]$rec$draws_sha256, ...)
  if (kua22_is_remake(arm, engine, "true")) x$o_sha <- ORIG[[paste(ds$dataset_id, arm, engine)]]$sha
  x
}
run_rows <- function(name, rows, root = out_root) {
  tf <- kt_table(fs, name, rows)
  for (j in seq_along(rows)) invisible(utils::capture.output(kua22_fc_task(fs, in_root, root, tf, j, det_dir)))
  tf
}
rec_of <- function(ds, arm, engine, fit = "true") kua2_read_done(kua22_fc_file(out_root, arm, engine, "r1", ds, fit))$rec

kt_block("the remakes of 10.6 (b)", {
  rows <- list(); i <- 0L
  for (ds in list(own$true, cpl$true)) for (arm in KUA22$bases) for (e in c("abm5", "det")) { i <- i + 1L; rows[[i]] <- row_of(ds, i, arm, e) }
  tf <<- run_rows("remake.tsv", rows)
  r <- rec_of("kt_own", "F1b-m", "abm5"); o <- ORIG[["kt_own F1b-m abm5"]]$rec
  kt_ok("K0m and F1b-m are made again on both engines, bit for bit", all(vapply(c("K0m", "F1b-m"), function(a) all(vapply(c("abm5", "det"), function(e) all(unlist(rec_of("kt_own", a, e)$extra$remake)), TRUE)), TRUE)))
  kt_ok("the remade record equals the stored one in map, start, runs and forecast", identical(r$map, o$map) && identical(r$replicates, o$replicates) && identical(r$q, o$q) && identical(r$x0, o$x0))
  kt_ok("the record carries arm, engine, fit, rate, branch", identical(c(r$ua_arm, r$ua_engine, r$ua_fit, r$ua_rate, r$method, r$variant, r$arm, r$format), c("F1b-m", "abm5", "true", "true", "karst", "none", "oracle", "ua_s2a2_fc_v1")) && identical(r$ua_branch, 2L))
  kt_ok("a row that exists is verified and not run again", any(grepl("EXISTS", utils::capture.output(kua22_fc_task(fs, in_root, out_root, tf, 1L, det_dir)))))
  res <- list(map = o$map, x0 = o$x0, start_share = o$start_share, q = o$q, status = o$status, replicates = o$replicates, extra = list())
  kt_ok("the comparison accepts the stored record itself", all(unlist(kua22_compare_remake(res, o, "abm5", "x"))))
  moved <- o; moved$replicates[[1L]][[1L]][1L] <- moved$replicates[[1L]][[1L]][1L] * (1 + 1e-12)
  kt_stops("one share moved by 1e-12 is a stop", kua22_compare_remake(res, moved, "abm5", "x"), "does not equal")
  od <- ORIG[["kt_own F1b-m det"]]$rec; res <- list(map = od$map, x0 = od$x0, start_share = od$start_share, q = od$q, status = od$status, engine = od$engine, extra = od$extra)
  moved <- od; moved$extra$lost[1L] <- moved$extra$lost[1L] + 1e-9
  kt_stops("on the propagator the lost mass is compared too", kua22_compare_remake(res, moved, "det", "x"), "lost")
  moved <- od; moved$engine$build$det_lib_sha256 <- "x"
  kt_stops("and the library of the propagator", kua22_compare_remake(res, moved, "det", "x"), "det_lib")
  bad <- row_of(own$true, 1L, "K0m", "det"); bad$o_sha <- "0"
  kt_stops("a stored record other than the table's is refused", { unlink(kua22_fc_file(file.path(fs, "results_hpc", "ua", "ua_s2a2_20261227"), "K0m", "det", "r1", "kt_own"))
    kua22_fc_task(fs, in_root, file.path(fs, "results_hpc", "ua", "ua_s2a2_20261227"), kt_table(fs, "bad.tsv", list(bad)), 1L, det_dir) }, "sha256 that the table names")
  r3 <- file.path(fs, "results_hpc", "ua", "ua_s2a2_20261227")
  for (col in c("o_sha", "bundle_sha")) { x <- row_of(own$true, 1L, "K0m", "det"); x[[col]] <- NA_character_
    kt_stops(paste("a remake row without", col, "is refused"), kua22_fc_task(fs, in_root, r3, kt_table(fs, "bad.tsv", list(x)), 1L, det_dir), col) }
  x <- row_of(own$true, 1L, "K0m-p", "det"); x$draws_sha <- NA_character_
  kt_stops("a draw row without draws_sha is refused", kua22_fc_task(fs, in_root, r3, kt_table(fs, "bad.tsv", list(x)), 1L, det_dir), "draws_sha")
  x <- row_of(own$true, 1L, "K0m-z", "det"); x$bundle_sha <- "0"
  kt_stops("a bundle other than the table's is refused", kua22_fc_task(fs, in_root, r3, kt_table(fs, "bad.tsv", list(x)), 1L, det_dir), "bundle differs")
  x <- row_of(own$true, 1L, "K0m-p", "det"); x$draws_sha <- "0"
  kt_stops("draws other than the table's are refused", kua22_fc_task(fs, in_root, r3, kt_table(fs, "bad.tsv", list(x)), 1L, det_dir), "draws file")
  kt_ok("a changed draws file is refused", { f <- kua2_draws_file(in_root, "r1", "kt_own"); keep <- readBin(f, "raw", file.size(f)); z <- readRDS(f); z$model[1L, 1L] <- z$model[1L, 1L] + 1; saveRDS(z, f)
    e <- tryCatch(kua22_read_draws(f, BU$kt_own$rec, "kt_own"), error = function(e) conditionMessage(e)); writeBin(keep, f); is.character(e) && grepl("differs", e) })
})

kt_block("shrunk and draw forecasts of the tables", {
  rows <- list(); i <- 0L
  arms <- list(c("K0m-z", "abm5"), c("K0m-z", "det"), c("F1b-m-z", "abm5"), c("F1b-m-z", "det"), c("K0m-z.c1", "det"), c("F1b-m-z.tier", "det"), c("K0m-z.sm", "det"), c("F1b-m-z.c4", "det"),
              c("K0m-p", "det"), c("F1b-m-p", "det"), c("K0m-zp", "det"), c("F1b-m-zp", "det"), c("K0m-p.cal", "det"), c("F1b-m-p50", "det"), c("F1b-m-zp50", "det"))
  for (a in arms) { i <- i + 1L; rows[[i]] <- row_of(own$true, i, a[1L], a[2L]) }
  run_rows("new.tsv", rows)
  b <- BU$kt_own$rec; n <- b$nodes
  sh <- function(idx, s) kua22_shrink_bundle(b, idx, s)
  rd <- which(n$on_rd); all_n <- seq_len(nrow(n))
  r <- rec_of("kt_own", "K0m-z", "det"); want <- sh(rd, "z")
  kt_ok("K0m-z is the shrunk values on R_d, not moving the start", identical(r$map$k, n$k[rd]) && identical(r$map$mean, want$value) && max(abs(want$value - n$mean_model[rd])) > 1e-6 && identical(r$x0, rec_of("kt_own", "K0m", "det")$x0))
  r2 <- rec_of("kt_own", "F1b-m-z", "abm5"); want2 <- sh(all_n, "z")
  kt_ok("F1b-m-z is the shrunk values on every node, with every starting cell", identical(r2$map$mean, want2$value) && isTRUE(all.equal(r2$start_share, 1)) && length(r2$replicates) == 5L)
  kt_ok("the shrinkage is logged: m, mean minus m, the counts", kt_close(r$extra$shrink$m, want$m, 1e-15) && identical(r$extra$shrink$mean_minus_m, want$mean_minus_m) && r$extra$shrink$n_w0 == sum(want$w == 0))
  kt_ok("the settings reach their records", identical(rec_of("kt_own", "K0m-z.c1", "det")$map$mean, sh(rd, "c1")$value) && identical(rec_of("kt_own", "F1b-m-z.tier", "det")$map$mean, sh(all_n, "tier")$value) &&
          identical(rec_of("kt_own", "K0m-z.sm", "det")$map$mean, sh(rd, "sm")$value) && identical(rec_of("kt_own", "F1b-m-z.c4", "det")$map$mean, sh(all_n, "c4")$value))
  kt_ok("the shrunk runs differ from the stored base", !identical(r2$q, rec_of("kt_own", "F1b-m", "abm5")$q))
  D <- DR$kt_own
  point <- n$mean_model
  kt_ok("mean over the first 20 columns = the point value within 1e-10", kt_close(rowMeans(kua22_draw_values(b, D, "model", all_n, 20L)), point, 1e-10) && kt_close(rowMeans(kua22_draw_values(b, D, "cal", all_n, 20L)), point, 1e-10) &&
          kt_close(rowMeans(kua22_draw_values(b, D, "model", all_n, 50L)), point, 1e-10))
  eng <- kua2_det_engine(DL, pij)
  mean_of <- function(idx, V, keys) { x0 <- rec_of("kt_own", "F1b-m", "det")
    ds <- lapply(seq_len(ncol(V)), function(j) eng(data.frame(k = keys, mean = V[, j], stringsAsFactors = FALSE), b$parent, x0$beta_forecast, KR2$horizons, 1:5, letters[1:5])$q)
    lapply(c("11", "26", "70"), function(h) rowMeans(vapply(ds, function(z) kn_e2_on(z[[h]], keys), numeric(length(keys))))) }
  p <- rec_of("kt_own", "F1b-m-p", "det")
  want_p <- mean_of(all_n, kua22_draw_values(b, D, "model", all_n, 20L), n$k)
  kt_ok("X-p is the plain mean over the first 20 draws of the model set", all(vapply(1:3, function(i) kt_close(unname(kn_e2_on(p$q[[i]], n$k)), unname(want_p[[i]]), 1e-12), TRUE)) && length(p$replicates) == 20L)
  zp <- rec_of("kt_own", "K0m-zp", "det")
  V <- kua22_shrink_draws(kua22_draw_values(b, D, "model", rd, 20L), sh(rd, "z")$f, sh(rd, "z")$value, sh(rd, "z")$w)
  want_zp <- mean_of(rd, V, n$k[rd])
  kt_ok("X-zp is the mean over the shrunk draws, around the shrunk values", all(vapply(1:3, function(i) kt_close(unname(kn_e2_on(zp$q[[i]], n$k[rd])), unname(want_zp[[i]]), 1e-12), TRUE)) && identical(zp$map$mean, sh(rd, "z")$value))
  cal <- rec_of("kt_own", "K0m-p.cal", "det"); pk <- rec_of("kt_own", "K0m-p", "det")
  want_cal <- mean_of(rd, kua22_draw_values(b, D, "cal", rd, 20L), n$k[rd])
  kt_ok("X-p.cal uses the calibrated set, without shrinkage", all(vapply(1:3, function(i) kt_close(unname(kn_e2_on(cal$q[[i]], n$k[rd])), unname(want_cal[[i]]), 1e-12), TRUE)) && !identical(cal$q, pk$q) && identical(cal$map$mean, n$mean_model[rd]))
  p50 <- rec_of("kt_own", "F1b-m-p50", "det")
  first20 <- kua22_mean_shares(p50$replicates[1:20], n$k, KR2$horizons)$q
  kt_ok("X-p50 built from its first 20 draws = X-p, bit for bit", length(p50$replicates) == 50L && identical(first20, p$q) && !identical(p50$q, p$q))
  kt_ok("X-zp50 holds 50 shrunk draws", length(rec_of("kt_own", "F1b-m-zp50", "det")$replicates) == 50L && identical(rec_of("kt_own", "F1b-m-zp50", "det")$extra$draws$n, 50L))
  cells <- n$cells_p0
  V <- kua22_draw_values(b, D, "model", all_n, 20L)
  kt_ok("a record with draws keeps the share at 0 or less and the effective rates", identical(p$extra$draws$share_le0, kua22_share_le0(V, cells)) && identical(p$extra$effective, kua22_effective(n$k, V, KR2$horizons)) && identical(p$extra$draws$set, "model"))
  kt_ok("the records pass the record check and name their sources", { x <- rec_of("kt_own", "F1b-m-zp", "det"); setequal(x$sources$role, c("bundle", "K0", "draws")) && identical(x$sources$sha256[x$sources$role == "bundle"], BU$kt_own$sha) })
  cr <- row_of(cpl$true, 1L, "F1b-m-z", "det"); run_rows("cpl.tsv", list(cr))
  cb <- BU$kt_cpl$rec
  kt_ok("start inside R_d: the two branches have the same m", identical(rec_of("kt_cpl", "F1b-m-z", "det")$extra$shrink$m, kua22_shrink_bundle(cb, which(cb$nodes$on_rd), "z")$m))
})

# A bundle of 2A-1 with a change: a new record folder is made so that the stored one stays.
altered_draws_arm <- function(change_bundle, change_draws, arm) {
  b <- change_bundle(BU$kt_own$rec); D <- change_draws(DR$kt_own, b)
  m <- kua22_map(arm, b, b$parent)
  V <- kua22_draw_matrix(arm, b, D, m)
  list(b = b, m = m, res = kua22_det_draws(DL, pij, m$map, V, b$parent, 0.0005, KR2$horizons))
}
kt_block("the draw rules on the made-up bundle", {
  n <- BU$kt_own$rec$nodes
  zero <- function(d, b) { for (s in c("model", "cal")) d[[s]] <- matrix(n$mean_model - b$F / n$v, nrow(n), 50L, dimnames = list(n$k, NULL)); d }
  for (base in KUA22$bases) {
    a <- altered_draws_arm(identity, zero, paste0(base, "-p"))
    pt <- kua2_det_engine(DL, pij)(a$m$map, a$b$parent, 0.0005, KR2$horizons, 1:5, letters[1:5])
    kt_ok(paste(base, ": all sd = 0 gives X-p = X on the propagator within 1e-12"), all(vapply(1:3, function(i) kt_close(unname(kn_e2_on(a$res$q[[i]], a$m$map$k)), unname(kn_e2_on(pt$q[[i]], a$m$map$k)), 1e-12), TRUE)))
    one <- function(b) { b$birth_rate <- 0; b$nodes$sd_model <- 0; b }
    a <- altered_draws_arm(one, function(d, b) d, paste0(base, "-zp")); p <- altered_draws_arm(one, function(d, b) d, paste0(base, "-p"))
    kt_ok(paste(base, ": X-zp with w = 1 is X-p, bit for bit"), identical(a$res$q, p$res$q) && identical(a$res$replicates, p$res$replicates))
    nil <- function(b) { b$nodes$sd_model <- 1e9; b }
    a <- altered_draws_arm(nil, function(d, b) d, paste0(base, "-zp"))
    z <- kua22_map(paste0(base, "-z"), a$b, a$b$parent)
    pz <- kua2_det_engine(DL, pij)(z$map, a$b$parent, 0.0005, KR2$horizons, 1:5, letters[1:5])
    kt_ok(paste(base, ": X-zp with w = 0 is X-z (values and shares bit for bit)"), identical(z$map$mean, a$m$map$mean) && identical(a$res$q, pz$q))
  }
})

kt_block("20 and 50 runs", {
  r20 <- file.path(fs, "results_hpc", "ua", "ua_s2a2_20261228")
  rows <- list(row_of(own$true, 1L, "K0m-p", "abm20"), row_of(own$true, 2L, "K0", "abm20"), row_of(own$true, 3L, "N", "abm20"), row_of(own$true, 4L, "T", "abm20"), row_of(own$true, 5L, "K0m", "abm20"),
               row_of(own$true, 6L, "F1b-m-z", "abm20"), row_of(own$true, 7L, "F1b-m-zp", "abm20"))
  tf <- kt_table(fs, "r20.tsv", rows)
  kt_stops("without the gate file a 20-run row is refused", kua22_fc_task(fs, in_root, r20, tf, 1L, det_dir), "not released")
  writeLines("PASS made up", file.path(fs, "log", "gate_ua_s2a2_runs20.txt"))
  for (j in seq_along(rows)) invisible(utils::capture.output(kua22_fc_task(fs, in_root, r20, tf, j, det_dir)))
  get20 <- function(a) kua2_read_done(kua22_fc_file(r20, a, "abm20", "r1", "kt_own"))$rec
  b <- BU$kt_own$rec; n <- b$nodes; rd <- which(n$on_rd)
  p <- get20("K0m-p")
  seeds <- kn_run2_seed(kn_run2_fc_seed_keys("kt_own", 20L)); keys <- kn_run2_fc_seed_keys("kt_own", 20L)
  V <- kua22_draw_values(b, DR$kt_own, "model", rd, 20L)
  each <- lapply(1:20, function(j) kn_e2_engine(data.frame(k = n$k[rd], mean = V[, j], stringsAsFactors = FALSE), b$parent, p$beta_forecast, KR2$horizons, seeds[j], keys[j])$replicates[[1L]])
  kt_ok("20 runs with draws: draw j is run once with seed j", identical(p$replicates, each) && identical(p$seeds, seeds) && identical(p$engine$replicates, 20L))
  kt_ok("and the forecast is their mean", identical(p$q[["70"]], kn_e2_replicate_mean(lapply(each, function(r) r[["70"]]))))
  K0 <- readRDS(kua2_record_file(fs, "stored", "forecast", "karst", "r1", own$true$k_id))
  kt_ok("K0 on 20 runs: the first five are the stored five", identical(get20("K0")$replicates[1:5], K0$replicates) && length(get20("K0")$replicates) == 20L && all(unlist(get20("K0")$extra$remake)))
  kt_ok("N and T on 20 runs are made with the stored maps, the first five equal", isTRUE(get20("N")$extra$first_runs_equal) && isTRUE(get20("T")$extra$first_runs_equal) && identical(get20("T")$method, "ref_true_landscape") && isTRUE(get20("T")$truth_read))
  kt_ok("K0m on 20 runs holds its 5 runs first", identical(get20("K0m")$replicates[1:5], ORIG[["kt_own K0m abm5"]]$rec$replicates))
  w0 <- V; w0[] <- n$mean_model[rd]
  a <- kua22_abm_draws(kn_e2_engine, data.frame(k = n$k[rd], mean = n$mean_model[rd], stringsAsFactors = FALSE), w0, b$parent, p$beta_forecast, KR2$horizons, seeds, keys)
  kt_ok("sd = 0: 20 runs with draws = 20 runs of the point values, bit for bit", identical(a$q, get20("K0m")$q) && identical(a$replicates, get20("K0m")$replicates))
  kt_ok("shrunk on 20 runs has 20 runs", length(get20("F1b-m-z")$replicates) == 20L && length(get20("F1b-m-zp")$replicates) == 20L)
  r50 <- file.path(fs, "results_hpc", "ua", "ua_s2a2_20261229")
  tf <- kt_table(fs, "r50.tsv", list(row_of(own$true, 1L, "K0m-p50", "abm50")))
  invisible(utils::capture.output(kua22_fc_task(fs, in_root, r50, tf, 1L, det_dir)))
  kt_ok("50 runs with 50 draws", length(kua2_read_done(kua22_fc_file(r50, "K0m-p50", "abm50", "r1", "kt_own"))$rec$replicates) == 50L)
  unlink(file.path(fs, "log", "gate_ua_s2a2_runs20.txt"))
})

kt_block("the read root is not written", {
  kt_ok("every file of 2A-1 is unchanged and none was added", identical(listing(in_root), BEFORE))
})

# ---- fits at the default rate -----------------------------------------------------------------------------------------------------------------

d_out <- out_root
bundle_row <- function(ds, task, fit, ...) { x <- c(list(task = task, row_id = kua22_bundle_row_id(ds$dataset_id, fit), kind = "bundle", ua_fit = fit), ds); g <- list(...); x[names(g)] <- g; x }
DB <- function(ds, fit) kua2_read_done(kua22_bundle_file(in_root, d_out, fit, "r1", ds))$rec

kt_block("which checks run for which fit", {
  kt_ok("default: (a) bit for bit, (b) to (d), dropped, beta, latent draws", identical(kua22_checks_of("default"), c("a_map_bit_for_bit", "b_closed_formula", "c_library_build", "d_engine_build", "dropped_as_the_fit", "beta_of_fit_is_the_forecast_beta", "draws_share_latent")))
  kt_ok("free settings: the names of (a) only, the others as before", identical(kua22_checks_of("balance_free"), c("a_map_names", kua22_checks_of("default")[-1L])) && identical(kua22_checks_of("initial_free"), kua22_checks_of("balance_free")))
  kt_stops("the true rate has no fit at the default rate", kua22_checks_of("true"), "not a fit")
  seen <- NULL
  spy <- function(counts, dt, beta, balance_level = "fixed", initial_state = "balance", series = "anchored") { seen <<- list(beta = beta, balance_level = balance_level, initial_state = initial_state, series = if (missing(series)) NA else series, dt = dt); list() }
  invisible(kua22_refit(kt_counts_in(), 3L, 5e-5, KUA22$fit_args$balance_free, fit_fun = spy))
  kt_ok("balance_free passes balance_level = free and the default rate", identical(seen$balance_level, "free") && identical(seen$initial_state, "balance") && identical(seen$beta, 5e-5) && is.na(seen$series) && identical(seen$dt, 11))
  invisible(kua22_refit(kt_counts_in(), 3L, 5e-5, KUA22$fit_args$initial_free, fit_fun = spy))
  kt_ok("initial_free passes initial_state = free", identical(seen$initial_state, "free") && identical(seen$balance_level, "fixed"))
  kt_stops("a library without the argument is refused", kua22_refit(kt_counts_in(), 3L, 5e-5, list(balance_level = "free"), fit_fun = function(counts, dt, beta) 1), "no argument")
  set.seed(1); a <- kua22_refit(kt_counts_off(), 17L, 5e-5)
  b <- kn_e2_run_karst(list(train = list(counts = kt_counts_off()), seed = 17L, seed_key = "fit|x|karst|default", beta = 5e-5), list())$state$fit
  kt_ok("the refit with no extra argument makes the fit of the stored record", identical(a$summary, b$summary) && identical(a$relative$mean, b$relative$mean))
})

kt_block("default-rate bundles", {
  rows <- list(); i <- 0L
  for (ds in list(own$default, cpl$default)) for (fit in c("default", "balance_free", "initial_free")) { i <- i + 1L; rows[[i]] <- bundle_row(ds, i, fit) }
  tf <- kt_table(fs, "bdef.tsv", rows)
  for (j in seq_len(i)) invisible(utils::capture.output(kua22_fit_task(fs, d_out, tf, j)))
  b <- DB("kt_own", "default"); bc <- DB("kt_cpl", "default")
  kt_ok("default settings: every check of 2A-1 passes, on the stored default-rate records", all(b$checks$pass) && all(bc$checks$pass) && setequal(b$checks$check, kua22_checks_of("default")))
  kt_ok("an own data set without a stored object is refit, a coupled one uses its stored object", identical(b$fit_source, "refit") && file.exists(kua22_fit_file(d_out, "default", "r1", "kt_own")) &&
          identical(bc$fit_source, "stored") && !file.exists(kua22_fit_file(d_out, "default", "r1", "kt_cpl")))
  K <- readRDS(kua2_record_file(fs, "stored", "forecast", "karst", "r1", own$default$k_id))
  kt_ok("the default bundle's map is the stored default map", identical(b$nodes$mean_g0[b$nodes$on_rd], K$map$mean) && identical(b$nodes$k[b$nodes$on_rd], K$map$k) && identical(b$beta, 5e-5))
  f <- DB("kt_own", "balance_free"); n <- DB("kt_own", "initial_free")
  kt_ok("balance_free: names only, the other checks, its own map", all(f$checks$pass) && setequal(f$checks$check, kua22_checks_of("balance_free")) && !identical(f$nodes$mean_model, b$nodes$mean_model) && identical(f$nodes$k, b$nodes$k) && identical(f$ua_fit, "balance_free") && identical(f$fit_source, "refit"))
  fo <- readRDS(kua22_fit_file(d_out, "balance_free", "r1", "kt_own")); io <- readRDS(kua22_fit_file(d_out, "initial_free", "r1", "kt_own"))
  kt_ok("balance_free: the fit was made with a free balance level", identical(fo$settings$balance_level, "free"))
  kt_ok("initial_free: the fit was made with a free initial state", identical(io$diagnostics$initial_state, "free") || identical(io$settings$initial_state, "free"))
  kt_ok("free settings: draws, format and the rate", all(n$checks$pass) && identical(n$format, "ua_s2a2_bundle_v1") && identical(n$ua_rate, "default") && file.exists(kua22_draws_file(in_root, d_out, "initial_free", "r1", "kt_own")))
  # a default-rate record with another map: (a) fails for default, not for the free settings; another name fails for both
  Kf <- kua2_record_file(fs, "stored", "forecast", "karst", "r1", own$default$k_id)
  again <- function(change, fit, ds = own$default, root = file.path(fs, "results_hpc", "ua", "ua_s2a2_20261230")) {
    kt_altered(Kf, change, function(sha) { x <- ds; x$k_sha <- sha; unlink(root, recursive = TRUE)
      utils::capture.output(kua22_fit_task(fs, root, kt_table(fs, "one.tsv", list(bundle_row(x, 1L, fit))), 1L)); invisible(TRUE) })
  }
  moved <- function(r) { r$map$mean[2L] <- r$map$mean[2L] + 1e-9; r }
  kt_stops("default: a stored map that differs fails check (a)", again(moved, "default"), "a_map_bit_for_bit")
  kt_ok("free: a stored map with other values passes (names only)", { again(moved, "balance_free"); TRUE })
  renamed <- function(r) { r$map <- r$map[rev(seq_len(nrow(r$map))), ]; rownames(r$map) <- NULL; r }
  kt_stops("free: the same names in another order fail the names check", again(renamed, "balance_free"), "a_map_names")
  other <- paste(strrep("0", 64L), strrep("1", 64L), sep = ";")
  kt_stops("free: check (d) with the build of the default-rate K0 record", again(function(r) { r$engine$build$build_id <- other; r }, "initial_free"), "check \\(d\\)")
  Ff <- kua2_record_file(fs, "stored", "fit", "karst", "r1", own$default$fit_id)
  fit_changed <- function(change, fit) kt_altered(Ff, change, function(fsha) kt_altered(Kf, function(r) { r$fit_ids$sha256 <- fsha; r }, function(ksha) {
    x <- own$default; x$fit_sha <- fsha; x$k_sha <- ksha; root <- file.path(fs, "results_hpc", "ua", "ua_s2a2_20261231"); unlink(root, recursive = TRUE)
    utils::capture.output(kua22_fit_task(fs, root, kt_table(fs, "one.tsv", list(bundle_row(x, 1L, fit))), 1L)) }))
  kt_stops("free: check (c) with the build of the default-rate fit record", fit_changed(function(r) { r$extra$build$build_id <- other; r }, "balance_free"), "check \\(c\\)")
  kt_stops("a K0 record of another rate is refused", again(function(r) { r$beta_forecast <- 5e-4; r }, "default"), "beta_forecast")
  kt_stops("a K0 record fitted at another rate is refused", again(function(r) { r$beta_fit <- 5e-4; r }, "default"), "default rate")
  kt_stops("a fit record of another rate is refused", fit_changed(function(r) { r$beta_given <- 5e-4; r }, "default"), "default rate")
  kt_ok("a K0 record without a map is a recorded outcome for every fit", all(vapply(c("default", "balance_free", "initial_free"), function(fit) {
    again(function(r) { r$map <- NULL; r$status <- c(`11` = "no frequent karyotypes", `26` = "no frequent karyotypes", `70` = "no frequent karyotypes"); r }, fit)
    x <- readRDS(kua22_bundle_file(NA_character_, file.path(fs, "results_hpc", "ua", "ua_s2a2_20261230"), fit, "r1", "kt_own")); is.null(x$nodes) && grepl("no map", x$outcome) }, TRUE)))
  kt_stops("an absent fit record stops before any record is read", kua22_fit_task(fs, d_out, kt_table(fs, "one.tsv", list(bundle_row(own$default, 1L, "default", fit_id = "absent"))), 1L), "nothing was read", "kn_run2_input_missing")
  kt_stops("a row id of another fit is refused", kua22_fit_task(fs, d_out, kt_table(fs, "one.tsv", list(bundle_row(own$default, 1L, "default", row_id = "kt_own__ua__bundle__balance_free"))), 1L), "row id")
})

kt_block("default-rate forecasts", {
  def_row <- function(ds, task, arm, engine, fit, ...) kt22_fc_row(ds, task, arm, engine, fit, ...)
  rows <- list(def_row(own$default, 1L, "K0m", "abm5", "default"), def_row(own$default, 2L, "K0m-z", "abm5", "default"), def_row(own$default, 3L, "F1b-m-z", "det", "default"),
               def_row(own$default, 4L, "K0m", "abm5", "balance_free"), def_row(own$default, 5L, "K0", "det", "default"), def_row(own$default, 6L, "N", "det", "default"),
               def_row(own$default, 7L, "F1b-m-p", "det", "default"), def_row(own$default, 8L, "K0m-zp", "det", "balance_free"))
  tf <- kt_table(fs, "fdef.tsv", rows)
  for (j in seq_along(rows)) invisible(utils::capture.output(kua22_fc_task(fs, in_root, d_out, tf, j, det_dir)))
  r <- rec_of("kt_own", "K0m", "abm5", "default"); b <- DB("kt_own", "default")
  Kd <- readRDS(kua2_record_file(fs, "stored", "forecast", "karst", "r1", own$default$k_id))
  kt_ok("at the default rate the forecast gets 5e-5 and the arm is default", identical(r$beta_forecast, 5e-5) && identical(c(r$arm, r$ua_rate, r$ua_fit), c("default", "default", "default")) && identical(r$x0, Kd$x0) && identical(r$map$mean, b$nodes$mean_model[b$nodes$on_rd]))
  kt_ok("shrunk and free-balance forecasts use their own bundles", identical(rec_of("kt_own", "K0m-z", "abm5", "default")$map$mean, kua22_shrink_bundle(b, which(b$nodes$on_rd), "z")$value) &&
          identical(rec_of("kt_own", "K0m", "abm5", "balance_free")$map$mean, DB("kt_own", "balance_free")$nodes$mean_model[b$nodes$on_rd]))
  k0 <- rec_of("kt_own", "K0", "det", "default"); nn <- rec_of("kt_own", "N", "det", "default")
  kt_ok("K0 and N on the propagator at the default rate", identical(k0$map$mean, Kd$map$mean) && all(k0$status == "ok") && identical(nn$method, "ref_neutral") && isTRUE(nn$truth_read) && identical(nn$beta_forecast, 5e-5))
  p <- rec_of("kt_own", "F1b-m-p", "det", "default")
  kt_ok("draws at the default rate come from the draws of the default bundle", length(p$replicates) == 20L && identical(p$extra$draws$share_le0, kua22_share_le0(kua22_draw_values(b, readRDS(kua22_draws_file(in_root, d_out, "default", "r1", "kt_own")), "model", seq_len(nrow(b$nodes)), 20L), b$nodes$cells_p0)))
  x <- def_row(own$default, 1L, "K0m", "abm5", "default"); x$k_id <- own$true$k_id; x$k_sha <- own$true$k_sha
  kt_stops("a true-rate K0 record is refused at the default rate", kua22_fc_task(fs, in_root, file.path(fs, "results_hpc", "ua", "ua_s2a2_20261230"), kt_table(fs, "bad.tsv", list(x)), 1L, det_dir), "")
  kt_stops("a bundle of another fit than the row's is refused", { bad <- kua22_bundle_file(in_root, file.path(fs, "results_hpc", "ua", "ua_s2a2_20261230"), "balance_free", "r1", "kt_own")
    dir.create(dirname(bad), recursive = TRUE, showWarnings = FALSE); src <- kua22_bundle_file(in_root, d_out, "default", "r1", "kt_own"); file.copy(src, bad, overwrite = TRUE); file.copy(paste0(src, ".run.tsv"), paste0(bad, ".run.tsv"), overwrite = TRUE)
    kua22_fc_task(fs, in_root, file.path(fs, "results_hpc", "ua", "ua_s2a2_20261230"), kt_table(fs, "bad.tsv", list(def_row(own$default, 1L, "K0m", "abm5", "balance_free"))), 1L, det_dir) }, "another fit")
  kt_ok("the read root is still unchanged", identical(listing(in_root), BEFORE))
})

quit(status = if (kt_done()) 1L else 0L)
