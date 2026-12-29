# test_ua_s2a_fix_b.R -- line UA, fix round 2A.2F, the findings of audit B (log/UA_2A.3_audit_B.md) that are read on made-up tables alone: M1 (the K_h table), S1 (the lists and counts), S4,
# S5 (the levels), S6, and the two ties of the z sheet and the gates (S7). M2, S2, S3 and the steps that read records are in R/tests/test_ua_s2a_e2e_Ver2.R. A new file. Made-up data only.
# Hand values are worked out here, apart from the code under test.
#
#   Rscript R/tests/test_ua_s2a_fix_b.R          R_LIBS: a karst library and an alfakR. One core.
#   KT_CODE  folder whose part B files are tested (default: the study; a mutation run points it at a changed copy)
# Exit 0 = every test passes.

this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
KT_STUDY <- normalizePath(file.path(dirname(this), "..", ".."))
KT_CODE <- Sys.getenv("KT_CODE", KT_STUDY)
suppressPackageStartupMessages(library(digest))
source(file.path(KT_STUDY, "R", "tests", "kn_ua_s2a_test_lib.R"))
Sys.setenv(KN_STUDY = KT_STUDY)
source(file.path(KT_STUDY, "R", "kn_guard.R"))
source(kt_code_path("R/kn_ua_s2a_b_lib_Ver2.R"))
kub_load(KT_STUDY)
for (f in c("R/kn_ua_s2a_units_Ver2.R", "R/kn_ua_s2a_score_Ver2.R", "R/kn_ua_zsheet_Ver2.R")) sys.source(kt_code_path(f), globalenv())

SET <- "pilot_own_pool3"

kt_block("M1: the K_h table takes the units of the log score table", {
  ids <- paste0("d", 1:7); arms <- c("K0", "N", "T", "F1b-m")
  W <- expand.grid(dataset_id = ids, horizon = c(11, 26), arm = arms, stringsAsFactors = FALSE)
  W$set <- SET; W$engine <- "abm5"; W$base <- paste0("b", match(W$dataset_id, ids)); W$ls <- -1; W$valid <- !(W$dataset_id == "d1" & W$horizon == 26)
  kh_of <- function(i) {
    x <- expand.grid(arm = arms, horizon = c(11, 26), version = "map", nodes = c("all", "added"), stringsAsFactors = FALSE)
    x <- x[x$nodes == "all" | x$arm == "F1b-m", ]
    x$n_S <- 9; x$C <- 4; x$Kh <- i / 10 + x$horizon / 1000; x$Kh_eq <- 0.5; x$n_nofinite <- 0
    if (i == 2L) x$n_S[x$nodes == "added"] <- 1                                        # a part with one karyotype
    if (i == 3L) x$n_S[x$arm == "K0" & x$horizon == 11] <- 1                            # K0's map has one karyotype there: no K_h for any arm
    x
  }
  recs <- lapply(1:7, function(i) list(dataset_id = ids[i], pilot_set = SET, base_seed = paste0("b", i), design_id = "T2-i1-d1", kh = kh_of(i)))
  t <- kub_kh_table(recs, W, 200L)
  row <- function(a, reading, nodes = "all") t[t$arm == a & t$reading == reading & t$nodes == nodes & t$version == "map", ]
  x <- row("K0", "day26")
  kt_ok("M1: a unit with invalid truth is left out", x$n_units == 6L && kt_close(x$Kh, median((2:7) / 10 + 0.026), 1e-12))
  for (a in c("K0", "F1b-m", "N")) { x <- row(a, "day11")
    kt_ok(paste("M1: fewer than 2 karyotypes on K0's map: no K_h for", a, "but counted, C kept"), x$n_units == 6L && x$n_units_few == 1L && x$C == 4 && kt_close(x$Kh, median(c(1, 2, 4:7) / 10 + 0.011), 1e-12)) }
  x <- row("F1b-m", "day11", "added")
  kt_ok("M1: a part with fewer than 2 karyotypes has no K_h of its own", x$n_units == 5L && x$n_units_few == 2L && kt_close(x$Kh, median(c(1, 4:7) / 10 + 0.011), 1e-12))
  x <- row("K0", "day11")
  kt_ok("M1: the interval, K_h with equal values, the ratio and the bins", is.finite(x$Kh_lo) && x$Kh_lo <= x$Kh && x$Kh_hi >= x$Kh && kt_close(x$Kh_eq, 0.5, 1e-12) &&
          kt_close(x$ratio, median((c(1, 2, 4:7) / 10 + 0.011) / 0.5), 1e-12) && any(startsWith(t$reading, "bin:")) && x$Kh != x$Kh_eq)
})

kt_block("S4: K0m against K0 not read is told", {
  g <- function(a, b) data.frame(arm = a, ref = b, set = SET, id = "x", value = 0, bound = 0, n_base = 6, n_units = 6, state = "holds", stringsAsFactors = FALSE)
  w <- function(a, b) if (a == "K0m") c("not read", "better") else c("behind", "behind")
  l <- kub_ladder(w, g, "next", KUB$ladder_s)
  kt_ok("S4: the reversal cannot be judged, said in the told list", any(grepl("the reversal cannot be judged", l$told)))
  l <- kub_ladder(function(a, b) c("better", "better"), g, "next", KUB$ladder_s)
  kt_ok("S4: not said when both sets are read", !any(grepl("cannot be judged", l$told)))
})

kt_block("S6: V3 names a missing interval and a missing DET value", {
  steps <- data.frame(arm = c("K0m", "F1a-m"), ref = c("K0", "K0m"), stringsAsFactors = FALSE)
  run <- function(lo, D) {
    i <- function(a) match(a, steps$arm)
    abm <- function(s, a, b) data.frame(D = lo[i(a)] + 0.1, lo = lo[i(a)], hi = lo[i(a)] + 0.2)
    det <- function(s, a, b) data.frame(D = D[i(a)])
    kub_v3(steps, abm, det, c(mean_g0 = TRUE, mean_model = TRUE))
  }
  r <- run(c(NA, 0.5), c(1, 1))
  kt_ok("S6: no interval is not 'holds 0'", all(r$table$result[r$table$arm == "K0m"] == "no interval") && r$verdict == "passed")
  r <- run(c(0.5, 0.5), c(NA, 1))
  kt_ok("S6: a DET value that is missing is not the other sign, and the verdict is not read", all(r$table$result[r$table$arm == "K0m"] == "no DET value") && r$verdict == "not read: a comparison has no DET value")
  r <- run(c(0.5, 0.5), c(NA, -1))
  kt_ok("S6: another sign fails whatever is missing", r$verdict == "failed")
  r <- run(c(-0.05, 0.5), c(NA, 1))
  kt_ok("S6: an interval holding 0 needs no DET value", all(r$table$result[r$table$arm == "K0m"] == "interval holds 0") && r$verdict == "passed")
})

kt_block("S5: the levels of a data set", {
  b <- list(nodes = data.frame(k = c("a", "b", "c", "d"), on_rd = c(TRUE, TRUE, TRUE, FALSE), cells_p0 = c(6, 3, 1, 50), mean_g0 = c(1.5, -0.2, 0, -9), mean_model = c(0.4, 2, 0.6, 9),
                               stringsAsFactors = FALSE))
  l <- kub_levels(b, data.frame(k = c("a", "b"), mean = 0.5, stringsAsFactors = FALSE))
  kt_ok("S5: the two levels over f0, weighted by the starting cells on the map", kt_close(l$ratio_g0, (6 * 1.5 - 3 * 0.2) / 10 / 0.5, 1e-12) && kt_close(l$ratio_m, (6 * 0.4 + 3 * 2 + 0.6) / 10 / 0.5, 1e-12))
  kt_ok("S5: the shares of nodes and cells at 0 or less and above 1", kt_close(c(l$node_le0_g0, l$cell_le0_g0, l$cell_gt1_g0, l$cell_gt1_m), c(2 / 3, 0.4, 0.6, 0.3), 1e-12))
  kt_ok("S5: without a map or a node the values are NA", all(is.na(unlist(kub_levels(list(nodes = NULL), NULL)))) && is.na(kub_levels(b, NULL)$ratio_g0))
  rec <- function(i, base, v) list(pilot_set = SET, base_seed = base, design_id = "g", levels = data.frame(ratio_g0 = v))
  t <- kub_levels_table(list(rec(1, "a", 1), rec(2, "a", 3), rec(3, "b", 5), rec(4, "c", 11), rec(5, "d", NA_real_)))
  kt_ok("S5: by set and design, the median over bases of the mean of a base", t$value == 5 && t$n_base == 3L && t$n_data_sets == 4L)
})

kt_block("S1: the counts and the list of maps outside U", {
  st <- data.frame(dataset_id = c("x", "y", "x", "y"), set = SET, arm = c("N-gm", "N-gm", "K0", "K0"), engine = "det", completed = TRUE, run_status = c("ok", "error", "ok", "ok"),
                   message = c("", "mean level not positive", "", ""), n_map_out = c(2L, NA, 0L, 0L), stringsAsFactors = FALSE)
  c1 <- kub_counts(st)
  kt_ok("S1, S5: counts carry the message and the sum of nodes outside U", sum(c1$n) == 4L && sum(c1$n_map_out) == 2L && any(c1$message == "mean level not positive" & c1$status == "error"))
  kt_ok("S1: the sheet names each arm's data sets with a node outside U", identical(unname(kub_map_out_lines(st)), "N-gm: 1 data set(s): x") && identical(kub_map_out_lines(st[3:4, ]), "none"))
})

kt_block("S7: ties of the z sheet and the gates", {
  per <- data.frame(set = "s", base = c("a", "a", "a", "a", "b", "c", "d", "e"), denominator = "s_floor", stratum = "majors", n_node = 3, n_cells = 5, cells_w0 = 0.2, cells_mid = 0.8, cells_hi = 0,
                    node_w0 = 0.2, node_mid = 0.8, node_hi = 0, stringsAsFactors = FALSE)
  s <- kub_z_summary(per)
  kt_ok("S7: 8 data sets of 5 bases are not read", s$n_data_sets_node == 8L && s$n_base_node == 5L && s$read_nodes == "not read")
  d <- file.path(normalizePath(tempdir()), "kt_g"); dir.create(d, showWarnings = FALSE)
  writeLines(c("FAIL", "PASS"), file.path(d, "g.txt"))
  kt_stops("S7: PASS on the second line does not pass a gate", kub_gate(d, "g.txt"), "does not start with PASS")
})

quit(status = if (kt_done()) 1L else 0L)
