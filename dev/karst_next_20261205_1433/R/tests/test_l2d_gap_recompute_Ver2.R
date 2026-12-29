# test_l2d_gap_recompute_Ver2.R -- Ver2 of test_l2d_gap_recompute.R (which stays). Differs: tests where the count of left-out resamples is given; runs the program file
# itself (run, compare) in child processes. Tests of R/kn_l2d_gap_recompute_Ver2.R on made-up units (no real record is read). Expected values come from the construction or by hand.
#   Rscript R/tests/test_l2d_gap_recompute_Ver2.R
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..", "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_l2d_gap_recompute_Ver2.R"))
kl2g_guard(KN_STUDY); kn_split_guard_start()

n_pass <- 0L; n_fail <- 0L
ok <- function(cond, what) { if (isTRUE(cond)) n_pass <<- n_pass + 1L else { n_fail <<- n_fail + 1L; cat("FAIL:", what, "\n") } }
near <- function(a, b, tol = 1e-9) length(a) == length(b) && all(is.na(a) == is.na(b)) && all(abs(a - b)[!is.na(a)] <= tol)

work <- file.path(KN_OUT, "l2d_gap", "recompute", paste0("test_work_", Sys.getpid()))
if (file.exists(work)) stop("the test folder exists already")
dir.create(work, recursive = TRUE)

sha <- function(f) kn_run2_sha256(f)
save_rec <- function(x, f) {
  dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE); saveRDS(x, f)
  write.table(data.frame(item = c("status", "result_sha256"), value = c("ok", sha(f))), paste0(f, ".run.tsv"), sep = "\t", row.names = FALSE, quote = FALSE)
}
tsv <- function(d, f) { dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE); write.table(d, f, sep = "\t", row.names = FALSE, quote = FALSE) }

# ---- world 1: the statistics --------------------------------------------------------------------------------------------------
# A data set: `v(member, day)` gives its log score; `drop` lists members not completed.
mk <- function(set, i, base, v, rate = "lit1", group = "iso", event = "no", seeds = "old", gen = "abm_karst", tv = c(TRUE, TRUE, TRUE), drop = character(0),
               error = character(0), cond = "cond_a", scored = c(TRUE, TRUE, TRUE)) {
  d <- sprintf("mu_%s_%02d", set, i)
  members <- do.call(rbind, lapply(GR$members, function(mb) data.frame(horizon = c(11, 26, 70), scored = scored, status = "ok",
                     log_score = if (mb %in% drop) NA_real_ else vapply(c(11, 26, 70), function(h) v(mb, h), 0), member = mb, stringsAsFactors = FALSE)))
  state <- data.frame(member = GR$members, completed = !(GR$members %in% drop), run_status = ifelse(GR$members %in% drop, NA, ifelse(GR$members %in% error, "error", "ok")), message = "", stringsAsFactors = FALSE)
  list(dataset_id = d, rate_id = rate, main_set = set, group = group, level = sub("^cpl_", "", set), event = event, seeds = seeds, generator = gen, base_seed = as.character(base),
       condition_id = cond, design_id = "des_a", members = members, state = state, truth_valid = if (set == "own_pool3") NULL else stats::setNames(tv, c("11", "26", "70")))
}
# log scores from K and the parts a (T - Tstart), b (Tstart - Tmap), c (Tmap - K); Kfill = K + kf, Nmap = K + nm, N = K + nn
vals <- function(a, b, c, K = -5, kf = 0.5, nm = 0.05, nn = 0.2) function(mb, h) switch(mb, K = K, Tmap = K + c, Tstart = K + c + b, T = K + c + b + a, Kfill = K + kf, Nmap = K + nm, N = K + nn)
junk <- function(mb, h) if (mb == "T") 1000 else -5

recs <- list()
put <- function(r) recs[[r$dataset_id]] <<- r
# own_pool3: shares 0.2, 0.1, 0.7 in every unit; 8 bases, base 1 holds two data sets
for (i in 1:9) put(mk("own_pool3", i, base = c(1, 1:8)[i], vals(0.2, 0.1, 0.7), rate = c("lit1", "lit2", "lit3")[(i %% 3) + 1],
                      group = c("iso", "chr", "ctx")[(i %% 3) + 1], gen = if (i %% 2) "abm_karst" else "abm_alfak"))
# one data set whose day 26 the cells file calls invalid (junk values that would change every number if used), and its day 11 and 70 lack a member by -Inf / NA
put(mk("own_pool3", 10, base = 2, function(mb, h) if (h == 26) junk(mb, h) else if (h == 11 && mb == "Tmap") -Inf else if (h == 70 && mb == "Nmap") NA_real_ else junk(mb, h), cond = "cond_bad"))
# cpl_str: parts 150 %, -80 %, 30 %
for (i in 1:8) put(mk("cpl_str", i, base = i, vals(1.5, -0.8, 0.3, kf = -0.5, nm = -0.5, nn = 0), event = if (i <= 6) "no" else "yes", seeds = if (i <= 6) "old" else "new"))
# cpl_m0p50: 5 bases
for (i in 1:5) put(mk("cpl_m0p50", i, base = i, vals(0.2, 0.1, 0.7)))
# cpl_m0p25: gaps 2,2,2,-1,-1,-1,-1,-1 (mean 1/8, interval reaches below 0); all of the gap in a
for (i in 1:8) put(mk("cpl_m0p25", i, base = i, vals(if (i <= 3) 2 else -1, 0, 0)))
# cpl_p0p00: Kfill lacking in 2 of 24 units (> 5 %); one data set lost by a missing forecast, one with an `error` run
for (i in 1:8) put(mk("cpl_p0p00", i, base = i, function(mb, h) if (i == 1 && mb == "Kfill" && h < 70) NA_real_ else vals(0.2, 0.1, 0.7)(mb, h)))
put(mk("cpl_p0p00", 9, base = 9, vals(9, 9, 9), drop = "Tstart", error = "Nmap"))
# cpl_p0p25: a + b is 30 % or 70 % of a gap of 1; invalid truth in the record (junk values), a target that keeps no day 70
for (i in 1:8) put(mk("cpl_p0p25", i, base = i, vals(if (i %% 2) 0.3 else 0.7, 0, if (i %% 2) 0.7 else 0.3)))
put(mk("cpl_p0p25", 9, base = 1, junk, tv = c(FALSE, FALSE, FALSE)))
put(mk("cpl_p0p25", 10, base = 2, function(mb, h) if (h == 70) NA_real_ else vals(0.3, 0, 0.7)(mb, h), tv = c(TRUE, TRUE, TRUE), scored = c(TRUE, TRUE, FALSE)))
# (data set 10 sits in base 2, whose data set 2 has a + b = 0.7: the base mean over its 3 + 2 units is (3 * 0.7 + 2 * 0.3) / 5 = 0.54)

label <- file.path(work, "w1")
for (r in recs) save_rec(r, file.path(label, "units_u9", r$rate_id, paste0(r$dataset_id, "__l2d_gap_units.rds")))
tsv(data.frame(dataset_id = names(recs), rate_id = vapply(recs, function(r) r$rate_id, ""), main_set = vapply(recs, function(r) r$main_set, ""), split = "development"),
    file.path(label, "tables", "tasks_l2d_gap_units.tsv"))
cells <- file.path(work, "cells.tsv")
tsv(data.frame(condition_id = c("cond_bad", "cond_a", "cond_a"), design_id = "des_a", generator = "abm_karst", measure = c("forecast_h2", "forecast_h1", "forecast_h1"),
               rate_set = c("main", "other", "main"), label = c("truth-invalid at this design", "truth-invalid at this design", "something else")), cells)
out <- file.path(work, "out1")
invisible(utils::capture.output(res <- gr_run(label, "u9", out, cells = cells, layer = FALSE)))

st <- function(set, q, rd = "main") res$gap_split[res$gap_split$set == set & res$gap_split$reading == rd & res$gap_split$quantity == q, ]
wd <- function(set, q, rd = "main") res$words$word[res$words$set == set & res$words$reading == rd & res$words$quantity == q]
cm <- function(set, nm, q, rd = "main") res$comparisons[res$comparisons$set == set & res$comparisons$reading == rd & res$comparisons$comparison == nm & res$comparisons$quantity == q, ]
tri <- function(d) c(d$value, d$lo, d$hi)
same <- function(d, x) near(tri(d), rep(x, 3L))

# known shares (and the two kinds of invalid truth and the lost units leave them as constructed)
s <- "own_pool3"
ok(st(s, "n_units")$value == 27 && st(s, "n_base")$value == 8, "own counts")
ok(same(st(s, "part_a"), 0.2) && same(st(s, "part_b"), 0.1) && same(st(s, "part_c"), 0.7) && same(st(s, "gap"), 1), "own parts")
ok(same(st(s, "share_a"), 0.2) && same(st(s, "share_b"), 0.1) && same(st(s, "share_c"), 0.7) && same(st(s, "share_ab"), 0.3), "own shares")
ok(same(st(s, "median_a"), 0.2) && same(st(s, "median_b"), 0.1) && same(st(s, "median_c"), 0.7) && same(st(s, "median_gap"), 1), "own medians")
ok(wd(s, "set_word") == "mainly values", "own word")
ok(same(cm(s, "Kfill-K", "D"), 0.5) && same(cm(s, "Kfill-K", "Gamma"), 1) && wd(s, "Kfill-K") == "better", "Kfill-K better")
ok(same(cm(s, "K-Nmap", "D"), -0.05) && wd(s, "K-Nmap") == "no difference", "K-Nmap no difference")
ok(same(cm(s, "Kfill-N", "D"), 0.3) && wd(s, "Kfill-N") == "above", "Kfill-N above")
ok(same(cm(s, "N-Nmap", "D"), 0.15) && same(cm(s, "Tmap-Nmap", "D"), 0.65) && !any(c("N-Nmap", "Tmap-Nmap") %in% res$words$quantity), "beside, no word")
ok(all(vapply(c("day11", "day26", "day70", "sim_abm_karst", "sim_abm_alfak", "lit1", "lit2", "lit3", "iso", "chr", "ctx"), function(r) nrow(st(s, "gap", r)) == 1L, NA)), "own readings")
ok(!any(res$gap_split$set == s & res$gap_split$reading %in% c("old15", "event_free")) && !any(res$gap_split$set == "cpl_str" & res$gap_split$reading %in% c("lit1", "iso")), "readings by kind of set")
ok(st(s, "n_units", "lit1")$value == sum(vapply(recs[1:9], function(r) r$rate_id == "lit1", NA)) * 3, "reading lit1 units")
# above 100 % and below 0; worse, better, below
s <- "cpl_str"
ok(same(st(s, "share_a"), 1.5) && same(st(s, "share_b"), -0.8) && same(st(s, "share_c"), 0.3) && same(st(s, "share_ab"), 0.7), "shares outside [0, 1]")
ok(wd(s, "set_word") == "mainly reach" && wd(s, "Kfill-K") == "worse" && wd(s, "K-Nmap") == "better" && wd(s, "Kfill-N") == "below", "cpl_str words")
ok(st(s, "n_base", "new10")$value == 2 && wd(s, "set_word", "new10") == "not read" && wd(s, "Kfill-K", "event_with") == "not read" && st(s, "n_base", "old15")$value == 6 && wd(s, "set_word", "old15") == "mainly reach", "old, new, event readings")
# 5 bases: not read, no interval, points given
s <- "cpl_m0p50"
ok(wd(s, "set_word") == "not read" && wd(s, "Kfill-K") == "not read" && wd(s, "K-Nmap") == "not read" && wd(s, "Kfill-N") == "not read", "5 bases words")
x <- res$gap_split[res$gap_split$set == s & res$gap_split$reading == "main", ]
ok(all(is.na(x$lo)) && all(is.na(x$hi)) && near(st(s, "share_ab")$value, 0.3) && all(is.na(res$comparisons$lo[res$comparisons$set == s])), "5 bases: no interval, points")
# gap interval reaches 0
s <- "cpl_m0p25"
ok(near(st(s, "gap")$value, 1 / 8) && st(s, "gap")$lo <= 0 && wd(s, "set_word") == "no gap to divide", "no gap to divide")
ok(near(st(s, "share_a")$value, 1) && near(st(s, "share_b")$value, 0) && is.na(st(s, "share_a")$lo) && is.na(st(s, "share_ab")$hi), "shares without intervals")
ok(is.na(st(s, "n_resample_gap_nonpos")$value), "no share interval, no count")
ok(wd(s, "Kfill-K") != "not read" && !is.na(cm(s, "Kfill-K", "D")$lo) && !is.na(st(s, "median_gap")$lo), "comparisons still made")
ok(near(st(s, "median_gap")$value, -1), "median gap")
# fail row, losses, failures
s <- "cpl_p0p00"
ok(wd(s, "Kfill-K") == "fail" && wd(s, "K-Nmap") == "no difference" && st(s, "n_units")$value == 22, "fail row")
ok(wd(s, "Kfill-K", "day70") == "better" && wd(s, "Kfill-K", "day11") == "fail", "fail by reading")
ls <- res$losses; lv <- function(set, cause) ls$n[ls$set == set & ls$cause == cause]
ok(lv(s, "planned") == 27 && lv(s, "counted") == 22 && lv(s, "score_lacking") == 5 && lv(s, "lack:Kfill") == 2 && lv(s, "lack:Tstart") == 3 && lv(s, "first:Kfill") == 2, "losses cpl_p0p00")
ok(lv("own_pool3", "truth_invalid") == 1 && lv("own_pool3", "score_lacking") == 2 && lv("own_pool3", "lack:Tmap") == 1 && lv("own_pool3", "lack:Nmap") == 1 && lv("own_pool3", "counted") == 27, "losses own")
ok(lv("cpl_p0p25", "truth_invalid") == 3 && lv("cpl_p0p25", "not_scored") == 1 && lv("cpl_p0p25", "counted") == 26, "losses record truth and not scored")
fl <- res$failures; fv <- function(set, mb) fl[fl$set == set & fl$member == mb, ]
ok(fv(s, "Tstart")$n_failed == 1 && fv(s, "Nmap")$n_failed == 1 && fv(s, "Kfill")$n_failed == 0 && fv(s, "Tstart")$over_5pct == 1, "failures per set")
ok(fv("all", "Tstart")$n_planned == length(recs) && fv("all", "Tstart")$n_failed == 1 && fv("all", "Tstart")$over_5pct == 0, "failures all")
# both, not separated; base means, not unit means
s <- "cpl_p0p25"
ok(wd(s, "set_word") == "both, not separated", "both")
ok(near(st(s, "part_a")$value, (4 * 0.3 + 3 * 0.7 + 0.54) / 8), "each base once")
# vectorised resampling against a plain loop, same key
base_a <- c(0.3, 0.54, 0.3, 0.7, 0.3, 0.7, 0.3, 0.7)
ix <- fm_boot_indices(as.character(1:8), "L2G|boot|cpl_p0p25|main", 10000L)$idx
ok(near(tri(st(s, "part_a"))[2:3], quantile(apply(ix, 1L, function(i) mean(base_a[i])), c(0.025, 0.975), names = FALSE), 1e-12), "mean interval")
ok(near(tri(st(s, "median_a"))[2:3], quantile(apply(ix, 1L, function(i) median(base_a[i])), c(0.025, 0.975), names = FALSE), 1e-12), "median interval")
M <- matrix(c(5, 1, 4, 2, 9, 9, 1, 3, 3, 8, 2, 7), 4); ok(identical(gr_row_medians(M), apply(M, 1L, median)), "row medians, odd")
ok(identical(gr_row_medians(M[, 1:2]), apply(M[, 1:2], 1L, median)), "row medians, even")
ok(nrow(res$second_draw) == 24L && all(res$second_draw$depends_on_draw[res$second_draw$set == "own_pool3"] == 0L), "second draw table")
di <- gr_own_draw(8L, "own_pool3"); ok(all(dim(di) == c(10000L, 8L)) && all(di >= 1L & di <= 8L) && !identical(di, fm_boot_indices(as.character(1:8), "L2G|boot|own_pool3|main", 10000L)$idx), "own draw differs")

# ---- words at the exact borders ------------------------------------------------------------------------------------------------
ok(gr_word_c(FALSE, 6, 1, 0.5, 1, 10, 1) == "no difference", "D at the margin is not better")
ok(gr_word_c(FALSE, 6, 1.25, 0.5, 2, 10, 1) == "better" && gr_word_c(FALSE, 6, -1.25, -2, -0.5, 10, 1) == "worse", "better, worse")
ok(gr_word_c(FALSE, 6, 0, -1, 1, 10, 1) == "no difference" && gr_word_c(FALSE, 6, 0, -1.25, 1, 10, 1) == "not decided", "interval at the margin")
ok(gr_word_c(FALSE, 6, 2, 0.5, 3, 10, 0) == "ahead, size open" && gr_word_c(FALSE, 6, -2, -3, -0.5, 10, -1) == "behind, size open", "no yardstick")
ok(gr_word_c(FALSE, 5, 2, 1, 3, 10, 1) == "not read" && gr_word_c(TRUE, 5, 2, 1, 3, 10, 1) == "fail", "fail before not read")
ok(gr_word_set(6, 1, 0.5, 0.6) == "both, not separated" && gr_word_set(6, 1, 0.4, 0.5) == "both, not separated" && gr_word_set(6, 0, 0.6, 0.7) == "no gap to divide", "set word borders")
ok(gr_word_place(6, 0, 1) == "not shown to differ", "place border")
# exactly 5 % lacking is not `fail`
u <- data.frame(base = as.character(rep(1:20, 1)), valid = TRUE, K = -5, T = -4, Tstart = -4.2, Tmap = -4.3, Nmap = -5, N = -5, Kfill = c(NA, rep(-4.5, 19)))
u$counted <- is.finite(u$Kfill)
idxf <- function(ids) fm_boot_indices(ids, "L2G|boot|test|main", 10000L)$idx
ok(gr_reading(u, idxf)$words$word[2] != "fail", "5 % is not fail")
u$Kfill[2] <- NA; u$counted <- is.finite(u$Kfill)
ok(gr_reading(u, idxf)$words$word[2] == "fail", "10 % is fail")

# ---- the count of left-out resamples: given exactly where the share intervals are given ------------------------------------------
given <- function(z) !is.na(z$lo[z$quantity == "share_ab"])
for (k in unique(paste(res$gap_split$set, res$gap_split$reading))) {
  z <- res$gap_split[paste(res$gap_split$set, res$gap_split$reading) == k, ]
  ok(given(z) == !is.na(z$value[z$quantity == "n_resample_gap_nonpos"]), paste("count given with the share intervals:", k))
}
# gaps 0,0,0,0,1,1,1,1: the gap interval is above 0, and the resamples that draw only the four bases without a gap are left out
u <- data.frame(base = as.character(1:8), valid = TRUE, K = -5, Nmap = -5, N = -5, Kfill = -5, T = -5 + rep(0:1, each = 4))
u$Tstart <- -5; u$Tmap <- -5; u$counted <- TRUE
z <- gr_reading(u, idxf)$split; zq <- function(q) z[z$quantity == q, ]
left <- sum(apply(idxf(as.character(1:8)), 1L, function(i) all(i <= 4L)))
ok(zq("gap")$lo > 0 && left > 0 && zq("n_resample_gap_nonpos")$value == left, "left-out resamples counted where the intervals are given")
ok(near(tri(zq("share_a")), c(1, 1, 1)), "share intervals without the left-out resamples")
# 5 bases, gap above 0: no interval, no count
z <- gr_reading(u[4:8, ], idxf)$split
ok(is.na(z$value[z$quantity == "n_resample_gap_nonpos"]) && is.na(z$lo[z$quantity == "share_ab"]), "no count with 5 bases")

# ---- log score by hand ----------------------------------------------------------------------------------------------------------
hand <- (3 * log(0.99 * 0.5 + 0.0025) + 1 * log(0.0025) + 1 * log(0.0025)) / 5
ok(near(gr_log_score(c(A = 3, C = 1), c(B = 2, A = 2), 4, 1), hand, 1e-15), "log score")
ok(is.na(gr_log_score(c(A = 3), c(A = 0), 4, 1)), "no mass")

# ---- world 2: the layer below the unit records -----------------------------------------------------------------------------------
label <- file.path(work, "w2"); src <- file.path(work, "src"); data_root <- file.path(work, "data")
Kmap <- data.frame(k = c("a", "b", "z"), mean = c(0.1, 0.3, 0.2), in_domain = TRUE)
Tmap_full <- data.frame(k = c("a", "b", "c"), mean = c(1, 2, 3), in_domain = TRUE)
Nmap_full <- data.frame(k = c("a", "b", "c", "z"), mean = 0, in_domain = TRUE)
parent <- c(a = 2, b = 6, c = 2)          # counts of the last column; off K's map: c
norm <- function(x) x / sum(x)
kon <- norm(parent[c("a", "b")])
fill <- (2 * 0.1 + 6 * 0.3) / 8
maps <- list(K = list(Kmap, kon), T = list(Tmap_full, norm(parent)), N = list(Nmap_full, norm(parent)),
             Tstart = list(Tmap_full, kon), Tmap = list(Tmap_full[1:2, ], kon), Nmap = list(Nmap_full[c(1, 2, 4), ], kon),
             Kfill = list(rbind(Kmap, data.frame(k = "c", mean = fill, in_domain = NA)), norm(parent)))
q <- list(`11` = c(a = 0.5, b = 0.5), `26` = c(a = 0.25, c = 0.75), `70` = c(b = 1))
truth <- c(a = 3, c = 1)
# expected log score by hand: S = 4, one truth cell outside U
el <- function(pa, pc) (3 * log(0.99 * pa + 0.0025) + 1 * log(0.99 * pc + 0.0025) + 1 * log(0.0025)) / 5
expect <- c(el(0.5, 0), el(0.25, 0.75), el(0, 0))
rows <- list(); urec <- list()
for (i in 1:2) {
  d <- sprintf("mu_layer_%02d", i)
  row <- data.frame(dataset_id = d, rate_id = "lit1", main_set = "own_pool3", split = "development", generator = "abm_karst", data_root = data_root, target_root = src)
  for (r in c("K", "T", "N")) {
    f <- file.path(src, "forecasts", c(K = "karst", T = "ref_true_landscape", N = "ref_neutral")[[r]], "lit1", paste0(d, "__", r, ".rds"))
    save_rec(list(dataset_id = d, map = maps[[r]][[1]], x0 = maps[[r]][[2]], q = q, status = c(`11` = "ok", `26` = "ok", `70` = "ok")), f)
    row[[paste0(tolower(r), "_root")]] <- src; row[[paste0(tolower(r), "_id")]] <- paste0(d, "__", r); row[[paste0(tolower(r), "_sha")]] <- sha(f)
  }
  for (mb in GR$new) {
    m <- maps[[mb]]
    if (i == 2 && mb == "Nmap") m[[1]] <- Nmap_full       # planted wrong map
    if (i == 2 && mb == "Tmap") m[[2]] <- norm(parent)    # planted wrong start
    save_rec(list(dataset_id = d, map = m[[1]], x0 = m[[2]], q = q, status = c(`11` = "ok", `26` = "ok", `70` = "ok")),
             kn_run2_out_file(label, list(kind = "forecast", method = mb, rate_id = "lit1", row_id = kl2g_row_id(d, mb))))
  }
  tg <- list(dataset_id = d, parent = parent, U = c("a", "b", "c", "d"), unscored_horizons = character(0),
             horizons = stats::setNames(lapply(1:3, function(j) list(scored_forecast = TRUE, truth_on_U = truth, truth_out_cells = 1, S_size = 4L, truth_cells = 5)), c("11", "26", "70")))
  tf <- file.path(src, "forecasts", "ref_true_landscape", "lit1", paste0(d, "__fc_targets.rds")); dir.create(dirname(tf), recursive = TRUE, showWarnings = FALSE); saveRDS(tg, tf)
  counts <- cbind(t0 = c(a = 9, b = 0, c = 1, d = 0), t1 = c(parent, d = 0))
  dd <- file.path(data_root, "datasets", "abm_karst"); dir.create(dd, recursive = TRUE, showWarnings = FALSE)
  saveRDS(list(dataset_id = d, counts = counts), file.path(dd, paste0(d, ".rds"))); writeLines("x", file.path(dd, paste0(d, ".rds.run.tsv")))
  members <- do.call(rbind, lapply(GR$members, function(mb) data.frame(member = mb, horizon = c(11, 26, 70), scored = TRUE, log_score = expect + if (i == 2 && mb == "Kfill") c(1e-6, 0, 0) else 0)))
  urec[[d]] <- list(members = members)
  rows[[i]] <- row
}
tab <- do.call(rbind, rows)
L <- gr_layer(tab, urec, label, KN_STUDY)
z <- gr_layer_summary(L); zv <- function(i) z$value[z$item == i]
ok(zv("datasets") == 2 && zv("scores") == 42 && zv("missing_one_side") == 0 && zv("both_missing") == 0, "layer counts")
ok(zv("scores_over_1e9") == 1 && abs(zv("max_score_diff") - 1e-6) < 1e-12, "layer finds the planted score")
ok(zv("new_records") == 8 && zv("maps_wrong") == 1 && zv("starts_wrong") == 1, "layer finds the planted map and start")
ok(all(L$layer_maps$map_ok[L$layer_maps$dataset_id == "mu_layer_01"] == 1L) && all(L$layer_maps$start_ok[L$layer_maps$dataset_id == "mu_layer_01"] == 1L), "right maps pass")
ok(nrow(gr_layer_pick(data.frame(dataset_id = sprintf("mu_p%02d", 1:30), main_set = rep(c("s1", "s2"), 15)))) == 20L, "10 per set")
pk <- gr_layer_pick(data.frame(dataset_id = sprintf("mu_p%02d", 1:15), main_set = "s1"))
h <- vapply(sprintf("mu_p%02d", 1:15), function(d) digest::digest(paste0("L2G|recompute|", d), algo = "sha256", serialize = FALSE), "")
ok(setequal(pk$dataset_id, names(sort(h, method = "radix"))[1:10]), "hash order")

# ---- the comparison step ---------------------------------------------------------------------------------------------------------
theirs <- file.path(work, "theirs")
a <- gr_read_tsv(file.path(out, "gap_split.tsv")); a <- a[a$quantity %in% c("part_a", "share_ab"), ]
w <- gr_read_tsv(file.path(out, "words.tsv")); w <- w[w$quantity == "set_word", ]
b <- data.frame(SET = a$set, rd = ifelse(a$reading == "main", "all", a$reading), what = ifelse(a$quantity == "part_a", "A", "AB"), est = a$value, low = a$lo)
b$est[1] <- sprintf("%.17g", as.numeric(b$est[1]) + 1e-3); b <- b[-nrow(b), ]
tsv(b, file.path(theirs, "s.tsv"))
v <- data.frame(SET = w$set, rd = ifelse(w$reading == "main", "all", w$reading), w = ifelse(w$word == "mainly values", "values", w$word))
v$w[v$w == "mainly reach"][1] <- "values"
tsv(rbind(v, data.frame(SET = "extra", rd = "all", w = "x")), file.path(theirs, "w.tsv"))
nf <- file.path(work, "names.tsv")
nt <- function(table, f, keys, col, type, tf, tfi, tk, tc) data.frame(table = table, mine_filter = f, mine_keys = keys, mine_col = col, type = type, their_file = tf, their_filter = tfi, their_keys = tk, their_col = tc)
tsv(rbind(nt("gap_split", "quantity=part_a", "set,reading", "value", "number", "s.tsv", "what=A", "SET,rd", "est"),
          nt("gap_split", "quantity=share_ab", "set,reading", "value", "number", "s.tsv", "what=AB", "SET,rd", "est"),
          nt("gap_split", "quantity=part_a", "set,reading", "lo", "number", "s.tsv", "what=A", "SET,rd", "low"),
          nt("words", "quantity=set_word", "set,reading", "word", "word", "w.tsv", "", "SET,rd", "w"),
          nt("@key", "", "", "main", "", "", "", "reading", "all"),
          nt("@word", "", "", "mainly values", "", "", "", "", "values")), nf)
txt <- utils::capture.output(cp <- gr_compare(out, theirs, nf))
g <- cp[cp$table == "gap_split", ]; wr <- cp[cp$table == "words", ]
ok(abs(g$largest_abs_diff - 1e-3) < 1e-12 && g$only_mine == 1 && g$only_theirs == 0 && g$words_differ == 0, "compare numbers")
ok(wr$words_differ == 1 && wr$only_theirs == 1 && wr$only_mine == 0 && wr$compared == nrow(v), "compare words")
ok(length(txt) == 2L, "compare prints one line per table")

# recorded outcomes of a new record: no start cell on K's map; an engine error without a map
no <- c(`11` = "x", `26` = "x", `70` = "x")
Ks <- list(map = Kmap, x0 = NULL); Ts <- list(map = Tmap_full); Ns <- list(map = Nmap_full)
ck <- function(mb, rec, p = parent) gr_check_new(mb, rec, p, list(map = Kmap, x0 = NULL), Ts, Ns)
ok(ck("Tstart", list(map = NULL, x0 = NULL, status = no), c(c = 1))$map_ok == 1L && ck("Kfill", list(map = NULL, x0 = NULL, status = no), c(c = 1))$map_ok == 1L, "no start cell")
ok(is.na(ck("Tstart", list(map = NULL, x0 = NULL, status = no))$map_ok), "outcome without a map is not checkable")
ok(ck("Tstart", list(map = NULL, x0 = NULL, status = c(`11` = "ok", `26` = "ok", `70` = "ok")))$map_ok == 0L, "a forecast without a map is wrong")

# ---- the whole run through the command words, with the layer check and the plan's own cells file ----------------------------------
for (d in names(urec)) {
  r <- list(dataset_id = d, rate_id = "lit1", main_set = "own_pool3", group = "iso", level = "own", event = "no", seeds = "old", generator = "abm_karst", base_seed = substr(d, nchar(d), nchar(d)),
            condition_id = "cond_made_up", design_id = "des_made_up", members = transform(urec[[d]]$members, status = "ok"),
            state = data.frame(member = GR$members, completed = TRUE, run_status = "ok", message = ""), truth_valid = NULL)
  save_rec(r, file.path(label, "units_u9", "lit1", paste0(d, "__l2d_gap_units.rds")))
}
tsv(tab, file.path(label, "tables", "tasks_l2d_gap_units.tsv"))
out2 <- file.path(work, "out2")
txt <- utils::capture.output(gr_main(c("run", "--label", label, "--tag", "u9", "--out", out2)))
z2 <- gr_read_tsv(file.path(out2, "layer_summary.tsv")); ok(z2$value[z2$item == "scores_over_1e9"] == "1" && z2$value[z2$item == "maps_wrong"] == "1", "run: layer through the command words")
ok(all(file.exists(file.path(out2, paste0(c("gap_split", "comparisons", "words", "second_draw", "losses", "failures", "layer_scores", "layer_maps"), ".tsv")))), "run: every table written")
ok(!any(grepl("mainly|better|worse|share", txt)), "run prints no result")
ok(inherits(tryCatch(utils::capture.output(gr_main(c("run", "--label", label, "--tag", "u9", "--out", out2))), error = function(e) e), "error"), "a second run does not overwrite")
ok(length(utils::capture.output(gr_main(c("compare", "--mine", out, "--theirs", theirs, "--names", nf)))) == 2L, "compare through the command words")

# ---- the program file itself, as the job calls it: run, then compare, in child processes on the made-up label folder ------------------
program <- file.path(KN_STUDY, "R", "kn_l2d_gap_recompute_Ver2.R")
child <- function(...) { x <- suppressWarnings(system2(file.path(R.home("bin"), "Rscript"), c("--vanilla", shQuote(c(program, ...))), stdout = TRUE, stderr = TRUE)); list(out = x, status = attr(x, "status") %||% 0L) }
out3 <- file.path(work, "out3")
r3 <- child("run", "--label", label, "--tag", "u9", "--out", out3)
ok(r3$status == 0L && file.exists(file.path(out3, "layer_summary.tsv")) && any(grepl("maps_wrong: 1", r3$out, fixed = TRUE)), "program file: run")
self <- file.path(work, "self_names.tsv")
tsv(rbind(nt("gap_split", "", "set,reading,quantity", "value", "number", "gap_split.tsv", "", "set,reading,quantity", "value"),
          nt("words", "", "set,reading,quantity", "word", "word", "words.tsv", "", "set,reading,quantity", "word")), self)
r4 <- child("compare", "--mine", out3, "--theirs", out2, "--names", self)
lines <- grep("values compared", r4$out, value = TRUE)
ok(r4$status == 0L && length(lines) == 2L && all(grepl("largest absolute difference 0; words differing 0; rows only mine 0; rows only theirs 0", lines, fixed = TRUE)), "program file: compare")

# the folder was made by this test (it did not exist before): removed
unlink(work, recursive = TRUE)
cat(sprintf("test_l2d_gap_recompute_Ver2: %d passed, %d failed\n", n_pass, n_fail))
quit(status = if (n_fail) 1L else 0L)
