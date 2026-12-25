# c8_selftest.R -- tests of the C8 scripts on the dry run (calibration seed 160501, lit4; log/C5b_V4_work/out) and on synthetic caches made from it.
#
#   C8_ALLOW_SPLIT=calibration Rscript scripts/c8/c8_selftest.R [--skip-read]
#
# Part A (reads the dry ABM-Karst population twice, about 150 s): the compact trajectory gives the same kn_qualify_population() rows as the full
#   one; c8_sim_timepoints_obs() equals kn_sim_timepoints_obs(); the cache written by c8_population_task.R carries the same values.
# Part B (synthetic): a complete development-like set of 15 ABM-Karst and 5 ABM-alfak populations made from the two dry caches, with known
#   informative counts, truth-invalid, extinct and speed values; c8_tables.R must give the counts written down here. Uses results/c8_test/.
# No sealed item is read: the test folders are inside this study and hold calibration results only.
source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "c8_common.R"))
suppressWarnings(source(file.path(KN_STUDY, "scripts", "c8", "c8_population_task.R")))   # defines the helpers; sys.nframe() > 0 keeps its main part from running
fails <- 0L
ok <- function(cond, msg) { cat(if (isTRUE(cond)) "PASS " else "FAIL ", msg, "\n", sep = ""); if (!isTRUE(cond)) fails <<- fails + 1L }
T <- file.path(KN_STUDY, "results", "c8_test")
dry_pop <- file.path(KN_STUDY, "log", "C5b_V4_work", "out", "dry_v4f2", "dry_v4_populations")
I <- c(5, 10, 15); D <- c(50, 200, 500)
cached <- file.path(T, "cache", "populations")
stopifnot(file.exists(file.path(cached, "abm_karst__MG-J4-P2-s__S160501__lit4.rds")), file.exists(file.path(cached, "abm_alfak__MG-J4-P2-s__S160501__lit4.rds")))
ck <- readRDS(file.path(cached, "abm_karst__MG-J4-P2-s__S160501__lit4.rds")); ca <- readRDS(file.path(cached, "abm_alfak__MG-J4-P2-s__S160501__lit4.rds"))

if (!c8_flag("--skip-read")) {
  cat("== A. the dry ABM-Karst population\n")
  f <- file.path(dry_pop, "abm_karst", "abm_karst__MG-J4-P2-s__S160501__lit4.rds"); x <- readRDS(f)
  ls <- c8_qual_landscape(x$landscape, x$row$landscape_id, "abm_karst")
  full <- kn_q_traj_from_snapshots(x$snapshots)
  for (k in c("T2-i1-d2", "T2-i2-d2", "S8-d2")) {
    L <- x$row$t0 + c8_designs(file.path(KN_STUDY, "design", "tables", "dry_v4"))$cutoff_offset[match(k, c8_designs(file.path(KN_STUDY, "design", "tables", "dry_v4"))$design_id)]
    a <- kn_qualify_population(ls, full, L, "p"); b <- kn_qualify_population(ls, c8_traj_compact(x$snapshots), L, "p")
    ok(isTRUE(all.equal(a, b, check.attributes = FALSE)), sprintf("compact trajectory = full trajectory, %s (informative %s, first day %s)", k, a$informative, a$first_day_1pct))
    cq <- ck$qual[ck$qual$design_id == k, ]
    ok(identical(cq$informative, a$informative) && identical(cq$first_day_1pct, a$first_day_1pct) && identical(cq$n_R, a$n_R), sprintf("cache equals the direct call, %s", k))
  }
  # a day that is too small to chunk keeps the full rows
  tiny <- list(`30` = c("2.2" = 150, "3.2" = 150, "4.2" = 100), `40` = c("2.2" = 99, "3.2" = 1))
  ok(nrow(c8_traj_compact(tiny)) == 5L, "a day with fewer than 200 cells keeps all its rows")
  # shares are preserved on a made-up day
  pop <- stats::setNames(c(4000, 300, 120, rep(1, 576)), c("a", "b", "c", paste0("s", 1:576))); tj <- c8_traj_compact(list(`30` = pop))
  ok(isTRUE(all.equal(sum(tj$cells), sum(pop))) && all(tj$cells[!grepl("^~rest", tj$karyotype)] %in% c(4000, 300, 120)) && max(tj$cells[grepl("^~rest", tj$karyotype)]) / sum(pop) < 0.01,
     "compact day: total kept, the big karyotypes kept, every remainder chunk below 1%")
  a <- kn_sim_timepoints_obs(f, x$row$t0, I, D, exclude_invalid = TRUE); b <- c8_sim_timepoints_obs(x, x$row$t0, I, D, TRUE)
  ok(identical(as.data.frame(a), as.data.frame(b)) || isTRUE(all.equal(a, b, check.attributes = FALSE)), sprintf("span time points equal kn_sim_timepoints_obs (%d rows)", nrow(a)))
  ok(isTRUE(all.equal(ck$span, a, check.attributes = FALSE)), "cached span rows equal the direct ones")
  ok(identical(ck$row$truth_invalid_by_END, !is.na(x$first_invalid_day) && x$first_invalid_day <= kt_end_day(x$row$t0, I)), "truth_invalid_by_END as in kn_span_production")
}

cat("== A2. informative populations (old dry r1 results, small files: R is not empty, patches crossed, rug, division probability)\n")
for (g in c("abm_karst", "abm_alfak")) for (f in list.files(file.path(KN_STUDY, "results_local", "dry_populations", g), pattern = "rds$", full.names = TRUE)) {
  x <- readRDS(f); ls <- c8_qual_landscape(x$landscape, x$row$landscape_id, g)
  for (l in c(120, 210)) {
    a <- kn_qualify_population(ls, kn_q_traj_from_snapshots(x$snapshots), l, "p"); b <- kn_qualify_population(ls, c8_traj_compact(x$snapshots), l, "p")
    ok(isTRUE(all.equal(a, b, check.attributes = FALSE)) && a$n_R > 0, sprintf("compact = full, %s, last day %d (n_R %d, patches crossed %s)", basename(f), l, a$n_R, a$patches_crossed))
  }
}

cat("== B. synthetic complete set\n")
fk <- file.path(T, "fake"); unlink(fk, recursive = TRUE); dir.create(file.path(fk, "cache", "populations"), recursive = TRUE); dir.create(file.path(fk, "cache", "dataset_flags"))
fl0 <- utils::read.delim(file.path(T, "cache", "dataset_flags", "flags_1_22.tsv"), stringsAsFactors = FALSE)
lev <- c("lit1", "lit2", "lit3", "lit4")
mk <- function(gen, i, rate, base) {
  src <- if (gen == "abm_karst") ck else ca
  lid <- sprintf("MG-J4-P2-s__S%d", base + i); pid <- sprintf("%s__%s__%s", gen, lid, rate)
  z <- src; z$row$population_id <- pid; z$row$landscape_id <- lid; z$row$rate_id <- rate; z$row$rate_set <- kn_rate_set(rate); z$row$base_seed <- base + i
  z$qual$population_id <- pid; z$qual$landscape_id <- lid; z$span$population_id <- pid
  list(z = z, pid = pid, lid = lid)
}
base <- 170000L; ptab <- list(); flg <- list()
spec <- rbind(data.frame(gen = "abm_karst", i = 1:15, rate = rep(lev, length.out = 15), stringsAsFactors = FALSE),
              data.frame(gen = "abm_alfak", i = 1:5, rate = rep(lev, length.out = 5), stringsAsFactors = FALSE),
              data.frame(gen = "abm_karst", i = 1:15, rate = "r1", stringsAsFactors = FALSE))
for (k in seq_len(nrow(spec))) {
  m <- mk(spec$gen[k], spec$i[k], spec$rate[k], base)
  q <- m$z$qual
  # Q4: the first 9 ABM-Karst main landscapes are informative at the reference design; ABM-alfak: 3 of 5; r1: 2 of 15
  inf <- if (spec$rate[k] == "r1") spec$i[k] <= 2 else if (spec$gen[k] == "abm_karst") spec$i[k] <= 9 else spec$i[k] <= 3
  q$informative <- inf; q$patches_crossed <- ifelse(spec$i[k] <= 6, 2L, 1L)   # Q5: 6 of 15 cross two patches
  # speed at every last day: 2.5 for the first 8 landscapes (median over 15 = 1.2 -> not fast), 2.5 for 12 (fast) set below by design
  q$speed_ratio_L <- ifelse(q$design_id == "T2-i3-d2", ifelse(spec$i[k] <= 12, 2.5, 1.2), 1.1)
  m$z$qual <- q
  # truth-invalid: landscapes 1-4 of the main ABM-Karst set are invalid for every design (4 of 15 -> label); landscapes 5-7 only for forecasts h3
  # extinct data sets: landscapes 8-11 at lit1/lit2 (4 of 15 for the fit of design T2-i1-d1 only; no label, n_extinct 4)
  m$z$row$truth_invalid_by_END <- spec$gen[k] == "abm_karst" && spec$rate[k] != "r1" && spec$i[k] <= 4
  saveRDS(m$z, file.path(fk, "cache", "populations", paste0(m$pid, ".rds")))
  r <- m$z$row
  ptab[[k]] <- data.frame(c8_task = k, task = k, population_id = m$pid, generator = r$generator, landscape_id = m$lid, condition_id = "MG-J4-P2-s", set = "M-G patchy", block_id = "J4P2", slot = spec$i[k], replicate = spec$i[k],
                          split = "calibration", base_seed = r$base_seed, rate_id = spec$rate[k], beta = NA_real_, pop_seed = 1L, t0 = r$t0, end_day = r$end_day, days_id = "S", rate_set = kn_rate_set(spec$rate[k]), stringsAsFactors = FALSE)
  f <- fl0[fl0$population_id == sub("__lit4$", "__lit4", ca$row$population_id) | fl0$generator == spec$gen[k], ]; f <- fl0[fl0$generator == spec$gen[k], ]
  f$dataset_id <- sub(f$population_id[1L], m$pid, f$dataset_id, fixed = TRUE); f$population_id <- m$pid; f$landscape_id <- m$lid; f$rate_id <- spec$rate[k]
  f$scored <- TRUE; f$extinct <- FALSE
  if (spec$gen[k] == "abm_karst" && spec$rate[k] != "r1") {
    if (spec$i[k] <= 4) { f$scored <- FALSE; f$first_invalid_day <- 35 }
    if (spec$i[k] %in% 5:7) f$scored[f$measure == "forecast_h3"] <- FALSE
    if (spec$i[k] %in% 8:11) f$extinct[f$design_id == "T2-i1-d1" & f$measure == "fit"] <- TRUE
    if (spec$i[k] %in% 8:11) f$scored[f$design_id == "T2-i1-d1" & f$measure == "fit"] <- FALSE
  }
  flg[[k]] <- f
}
utils::write.table(do.call(rbind, ptab), file.path(fk, "tasks_populations.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
fa <- do.call(rbind, flg); utils::write.table(fa, file.path(fk, "cache", "dataset_flags", "flags_1_999.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
utils::write.table(data.frame(c8_task = seq_len(nrow(fa) / 4), x = 1), file.path(fk, "tasks_datasets.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
r <- system2("Rscript", c(file.path(KN_STUDY, "scripts", "c8", "c8_tables.R"), "--out", fk), env = "C8_ALLOW_SPLIT=calibration", stdout = TRUE, stderr = TRUE)
cat(utils::tail(r, 6), sep = "\n")
rd <- function(n) utils::read.delim(file.path(fk, n), stringsAsFactors = FALSE)
q4 <- rd("q4.tsv"); k4 <- q4[q4$generator == "abm_karst" & q4$rate_set == "main", ]
ok(k4$n_informative == 9L && k4$label == "informative" && k4$decides, "Q4 ABM-Karst main: 9 of 15 informative -> informative (needs 8)")
ok(nchar(k4$lit1) > 0 && grepl("/", k4$lit1), sprintf("Q4 pass count by level beside (lit1 %s, lit2 %s, lit3 %s, lit4 %s)", k4$lit1, k4$lit2, k4$lit3, k4$lit4))
a4 <- q4[q4$generator == "abm_alfak", ]; ok(a4$n_informative == 3L && a4$label == "informative" && !a4$decides, "Q4 ABM-alfak main: 3 of 5 -> informative, does not decide")
r4 <- q4[q4$rate_set == "r1 control" & q4$generator == "abm_karst", ]; ok(r4$n_informative == 2L && r4$label == "selection-poor" && !r4$decides, "Q4 r1 control: 2 of 15 -> selection-poor, apart")
q5 <- rd("q5.tsv"); k5 <- q5[q5$generator == "abm_karst" & q5$rate_set == "main", ]
ok(k5$n_crossing_2 == 6L && abs(k5$share - 0.4) < 1e-12 && k5$label == "mixed within data sets", "Q5: 6 of 15 cross two patches -> 0.40, mixed within data sets")
ti <- rd("truth_invalid_cells.tsv"); tk <- ti[ti$generator == "abm_karst" & ti$rate_set == "main" & ti$design_id == "T2-i2-d2", ]
ok(tk$n_lost[tk$measure == "fit"] == 4L && tk$label[tk$measure == "fit"] == "truth-invalid at this design", "truth-invalid: 4 of 15 lost -> labelled")
ok(tk$n_lost[tk$measure == "forecast_h3"] == 7L && tk$label[tk$measure == "forecast_h3"] == "truth-invalid at this design", "forecast h3: 4 + 3 lost = 7 -> labelled")
ok(tk$n_lost[tk$measure == "forecast_h1"] == 4L, "forecast h1: 4 lost")
te <- ti[ti$generator == "abm_karst" & ti$rate_set == "main" & ti$design_id == "T2-i1-d1" & ti$measure == "fit", ]
ok(te$n_extinct == 4L && te$n_lost == 4L && te$label == "truth-invalid at this design", "extinct counted apart: n_extinct 4 beside n_lost 4 (the 4 invalid)")
bl <- rd("truth_invalid_by_level.tsv"); ok(all(c("n_lost", "n_extinct", "n_present", "level_lost") %in% names(bl)) && sum(bl$n_present[bl$generator == "abm_karst" & bl$rate_set == "main" & bl$design_id == "T2-i2-d2" & bl$measure == "fit"]) == 15L, "by-level table present, 15 landscapes in four levels")
ok(all(ti$n_present[ti$generator == "abm_karst" & ti$rate_set == "main"] == 15L) && all(ti$n_present[ti$rate_set == "r1 control"] == 15L), "main and r1 control counted apart (15 each)")
fs <- rd("fast.tsv"); fk3 <- fs[fs$generator == "abm_karst" & fs$rate_set == "main", ]
ok(fk3$fast[fk3$design_id == "T2-i3-d2"] && !any(fk3$fast[fk3$design_id != "T2-i3-d2"]), "fast: median s 2.5 at T2-i3 (12 of 15 at 2.5) -> fast; other designs at 1.1 -> not")
ok(fk3$decides[1L] && !any(fs$decides[fs$generator == "abm_alfak"]), "fast decides on ABM-Karst main only")
ex <- rd("extinct.tsv"); ok(sum(ex$n_extinct[ex$generator == "abm_karst" & ex$rate_id %in% lev & ex$design_id == "T2-i1-d1" & ex$measure == "fit"]) == 4L, "extinct.tsv: 4 extinct fits of T2-i1-d1 at ABM-Karst main")
sp <- rd("t0_span.tsv"); ok(nrow(sp) == 15L && all(sp$n_timepoints > 0), "span table: 15 columns")
ok(file.exists(file.path(fk, "t0_span_r1_karst.tsv")) && file.exists(file.path(fk, "t0_span_abm_alfak_main.tsv")), "span beside r1 and ABM-alfak")
# incomplete set must stop
unlink(file.path(fk, "cache", "populations", list.files(file.path(fk, "cache", "populations"), pattern = "^abm_alfak")[1L]))
r2 <- suppressWarnings(system2("Rscript", c(file.path(KN_STUDY, "scripts", "c8", "c8_tables.R"), "--out", fk), env = "C8_ALLOW_SPLIT=calibration", stdout = TRUE, stderr = TRUE))
ok(any(grepl("have no cache file", r2)), "a missing population stops the table run (no label by guess)")
cat(sprintf("\n%d failure(s)\n", fails)); quit(status = as.integer(fails > 0L))
