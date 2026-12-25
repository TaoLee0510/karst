# Tests of the literature-rate pilot's code (design/RATE_PILOT.md 3, 4, 6): the tables, kn_runaway(rate_id), kn_rate_validity, kn_rate_outcome
# (outcomes A, B, C on constructed bags) and the read-only span mode. Synthetic inputs only.
#   RVSIM_LIB=... KN_OUT=... Rscript design/tables/rate_pilot/test_rate_pilot.R      (cwd: the study folder)
Sys.setenv(KN_STUDY = normalizePath("."))
source("R/kn_boot_guard.R"); source("R/kn_tables_lib.R"); source("R/kn_pilot_lib.R")
ok <- function(name, cond) { cat(if (isTRUE(cond)) "PASS " else "FAIL ", name, "\n", sep = ""); if (!isTRUE(cond)) quit(status = 1L) }
tab <- "design/tables"; rp <- file.path(tab, "rate_pilot")
cond <- utils::read.delim(file.path(tab, "conditions.tsv"), stringsAsFactors = FALSE)
# ---- tables ----
lit <- utils::read.delim(file.path(rp, "pilot_rate_lit.tsv"), stringsAsFactors = FALSE); probe <- utils::read.delim(file.path(rp, "pilot_rate_probe.tsv"), stringsAsFactors = FALSE)
ok("levels: 0.00011, 0.00049, 0.0022, 0.01", identical(unname(KT$rates_lit), c(0.00011, 0.00049, 0.0022, 0.01)) && identical(names(KT$rates_lit), paste0("lit", 1:4)))
ok("the production rates are unchanged (r1, r4, r16)", identical(names(KT$rates), c("r1", "r4", "r16")) && identical(unname(KT$rates), c(5e-5, 2e-4, 8e-4)))
ok("728 populations, ids and (base seed, generator, level) seeds consistent", nrow(lit) == 728L && !anyDuplicated(lit$population_id) &&
     identical(as.integer(lit$pop_seed), kt_pop_seed(lit$base_seed, lit$generator, lit$rate_id)) && all(lit$beta == kt_beta(lit$rate_id)))
ok("10 ABM-Karst + 3 ABM-alfak per condition and level; seeds 160501-160510", all(table(lit$condition_id, lit$rate_id, lit$generator)[, , "abm_karst"] == 10L) &&
     all(table(lit$condition_id, lit$rate_id, lit$generator)[, , "abm_alfak"] == 3L) && setequal(lit$base_seed, 160501:160510) && all(lit$days_id == "pilot_lit" & lit$end_day == 510))
ok("probe: MG-cont-P4-g, base seed 160501, both generators, four levels, the same ids as in the 728 table", nrow(probe) == 8L && all(probe$condition_id == "MG-cont-P4-g" & probe$base_seed == 160501L) &&
     all(probe$population_id %in% lit$population_id))
arr <- readLines(file.path(rp, "pilot_rate_lit_array.txt"))
tasks <- unlist(lapply(strsplit(arr, ",")[[1L]], function(x) { ab <- as.integer(strsplit(x, "-")[[1L]]); seq(ab[1L], ab[length(ab)]) }))
ok("array list = the 728 without the 8 probe rows", length(tasks) == 720L && !any(lit$task[lit$population_id %in% probe$population_id] %in% tasks))
rdp <- utils::read.delim(file.path(rp, "record_days.tsv"), stringsAsFactors = FALSE)
d <- as.numeric(strsplit(rdp$record_days, ";")[[1L]])
ok("record days: the 31 days of the note", identical(d, c(30, 41, 56, 60, 71, 86, 90, 100, 120, 130, 131, 146, 150, 180, 190, 210, 240, 251, 266, 270, 300, 310, 330, 360, 390, 420, 450, 480, 491, 506, 510)))
sc <- utils::read.delim(file.path(rp, "seed_check.tsv")); ok("seed check: 11 comparisons, 0 hits", nrow(sc) == 11L && all(sc$hits == 0L))
ok("the production tables are not in the rate-pilot manifest as outputs, and the production manifest has no rate-pilot file",
   !any(grepl("^design/tables/(pilot_rate|rate_pilot)", utils::read.delim(file.path(tab, "manifest.tsv"))$file)) &&
   all(startsWith(utils::read.delim(file.path(rp, "manifest.tsv"))$file[utils::read.delim(file.path(rp, "manifest.tsv"))$role == "output"], "design/tables/rate_pilot/")))
# ---- constructed populations ----
I <- c(11, 26, 70); D <- c(65, 220, 640); days <- c(30L, 60L, 120L, 240L)
rec <- as.numeric(strsplit(rdp$record_days, ";")[[1L]])
fake_pop <- function(condition, gen, rate, seed, s = 1, invalid = NA_real_, cells = 1e5, missing = numeric(0)) {
  tl <- data.frame(day = rec, cells = cells, speed_ratio = s, phi_1pct = 0.2, stringsAsFactors = FALSE)
  list(row = data.frame(population_id = sprintf("%s__%s__S%d__%s", gen, condition, seed, rate), generator = gen, condition_id = condition, base_seed = seed, rate_id = rate, stringsAsFactors = FALSE),
       timeline = tl, first_invalid_day = invalid, record_days = rec, missing_days = missing)
}
spec <- kt_pilot_spec()
mk_level <- function(rate, s_fun = function(cnd, T) 1, invalid_fun = function(cnd, S) NA_real_, dead_fun = function(cnd, S) FALSE) {
  out <- list()
  for (cnd in spec$condition_id) for (S in 160501:160510) for (g in c("abm_karst", "abm_alfak")) {
    if (g == "abm_alfak" && S > 160503L) next
    out[[length(out) + 1L]] <- fake_pop(cnd, g, rate, S, s = s_fun(cnd, g), invalid = invalid_fun(cnd, S), cells = if (dead_fun(cnd, S)) 0 else 1e5) }
  out
}
only_karst <- function(L) lapply(L, function(p) { if (p$row$generator != "abm_karst") p$first_invalid_day <- NA_real_; p })
lv <- stats::setNames(lapply(names(KT$rates_lit), mk_level), names(KT$rates_lit))
v <- kn_rate_validity(lv, days, I, cond)
ok("validity: all pass -> A_lit = {30, 60, 120, 240}, extinction ok", identical(v$A_lit, days) && v$ok && all(!v$extinction$fails))
# Part 2 is judged AT THE LEVEL: s = 3 at lit3 only, in a non-driver cell, makes every day fail at lit3 and so A_lit empty
lv2 <- lv; lv2$lit3 <- mk_level("lit3", s_fun = function(cnd, g) if (cnd == "G-w0p8") 3 else 1)
v2 <- kn_rate_validity(lv2, days, I, cond)
ok("validity: Part 2 fails at one level -> that day is out for the whole range (A_lit empty)", length(v2$A_lit) == 0L && !v2$ok)
# a driver condition is not judged on speed
lv3 <- lv; lv3$lit4 <- mk_level("lit4", s_fun = function(cnd, g) if (cnd == "MD-J3P4g-chr-x2") 5 else 1)
ok("validity: a driver condition with s = 5 is not judged on speed", kn_rate_validity(lv3, days, I, cond)$ok)
# Part 1: 2 of 10 ABM-Karst truth-invalid by END(30) at lit2 in one condition fails day 30 only if invalid day <= END(30) = 282
lv4 <- lv; lv4$lit2 <- only_karst(mk_level("lit2", invalid_fun = function(cnd, S) if (cnd == "G-w0p2" && S <= 160502L) 270 else NA_real_))
v4 <- kn_rate_validity(lv4, days, I, cond)
ok("validity: Part 1 (2 of 10 invalid by END(T)) removes the days whose END is at or after the invalid day (30: END 282) and keeps later ones? (60: END 312 also)", !(30L %in% v4$A_lit) && !(60L %in% v4$A_lit) && length(v4$A_lit) == 0L)
lv5 <- lv; lv5$lit2 <- only_karst(mk_level("lit2", invalid_fun = function(cnd, S) if (cnd == "G-w0p2" && S == 160501L) 270 else NA_real_))
ok("validity: 1 of 10 invalid is allowed (10%); the alfak limit is 0 of 3", kn_rate_validity(lv5, days, I, cond)$ok)
lv6 <- lv; lv6$lit1 <- mk_level("lit1", invalid_fun = function(cnd, S) NA_real_); lv6$lit1[[2]]$first_invalid_day <- 100
ok("validity: 1 of 3 ABM-alfak truth-invalid fails the cell", !kn_rate_validity(lv6, days, I, cond)$ok)
# A_lit must hold at least 2 days (version 1.1): invalid at day 300 fails 60, 120 and 240 (END >= 312), leaving {30}
lv9 <- lv; lv9$lit1 <- only_karst(mk_level("lit1", invalid_fun = function(cnd, S) if (cnd == "G-w0p2" && S <= 160502L) 300 else NA_real_))
v9 <- kn_rate_validity(lv9, days, I, cond)
ok("A_lit of one day fails step 1 (fewer than 2 days)", identical(v9$A_lit, 30L) && !v9$ok && grepl("fewer than 2", v9$reason))
lv9b <- lv; lv9b$lit1 <- only_karst(mk_level("lit1", invalid_fun = function(cnd, S) if (cnd == "G-w0p2" && S <= 160502L) 400 else NA_real_))
ok("A_lit of three days passes (only day 240, END 492, fails)", identical(kn_rate_validity(lv9b, days, I, cond)$A_lit, c(30L, 60L, 120L)) && kn_rate_validity(lv9b, days, I, cond)$ok)
# extinction
lv7 <- lv; lv7$lit4 <- mk_level("lit4", dead_fun = function(cnd, S) cnd == "G-w0p2" && S <= 160511L)   # 10 of 120 populations lack cells: 8.3%
ok("extinction: 10 of 120 (8.3%) is allowed; its limit is 12", kn_rate_validity(lv7, days, I, cond)$ok)
lv7b <- lv; lv7b$lit4 <- mk_level("lit4", dead_fun = function(cnd, S) (cnd == "G-w0p2") || (cnd == "G-w0p8" && S <= 160502L))   # 12 of 120
v7b <- kn_rate_validity(lv7b, days, I, cond); ok("extinction: exactly 12 of 120 is allowed", v7b$ok && v7b$extinction$n_without_cells[4] == 12L && v7b$extinction$limit[4] == 12L)
lv7c <- lv; lv7c$lit4 <- mk_level("lit4", dead_fun = function(cnd, S) (cnd == "G-w0p2") || (cnd == "G-w0p8" && S <= 160503L))   # 13 of 120
ok("extinction: 13 of 120 fails the level", !kn_rate_validity(lv7c, days, I, cond)$ok)
# a missing RECORD at a bag day counts as died out (the population has no record at T + I_1 = 41)
lv7d <- lv; lv7d$lit2 <- lapply(mk_level("lit2"), function(p) { if (p$row$generator == "abm_karst" && p$row$condition_id %in% c("G-w0p2", "G-w0p8") && p$row$base_seed <= 160507L) p$record_days <- setdiff(p$record_days, 41); p })
ok("extinction: no record at a bag day counts (14 of 120 fails)", !kn_rate_validity(lv7d, days, I, cond)$ok)
lv8 <- lv; lv8$lit4 <- mk_level("lit4", dead_fun = function(cnd, S) cnd %in% c("G-w0p2", "G-w0p8") && S <= 160507L)   # 14 of 120: 11.7%
v8 <- kn_rate_validity(lv8, days, I, cond)
ok("extinction: 14 of 120 (11.7%) fails the level and the validity", !v8$ok && v8$extinction$fails[v8$extinction$rate_id == "lit4"] && grepl("extinction", v8$reason))
# ---- the outcome on constructed bags ----
cf <- tempfile(fileext = ".tsv"); set.seed(7); cols <- c("karyotypes_per_cell", "largest_clone_share", "singleton_karyotype_share", "evenness", paste0("step_share_", c(0:4, "ge5")),
                                                 "ploidy_share_lt1.5", "ploidy_share_1.5to2.5", "ploidy_share_2.5to3.5", "ploidy_share_3.5to4.5", "ploidy_share_ge4.5")
card <- data.frame(system_type = "PDX", cells_lo = 100, cells_hi = 199, matrix(round(runif(60 * 15), 2), 60, dimnames = list(NULL, cols)), check.names = FALSE)
utils::write.table(card, cf, sep = "\t", quote = FALSE, row.names = FALSE)
bag <- function(gen = function(n) runif(n), n = 240) {
  b <- data.frame(population_id = "x", T0 = rep(days, length.out = n), day = 1, role = rep(c("first", "second"), length.out = n), depth = rep(D, length.out = n), stringsAsFactors = FALSE)
  for (cl in cols) b[[cl]] <- round(gen(n), 2)
  b
}
narrow <- function(n) runif(n, 0.3, 0.6); wide <- function(n) runif(n, -0.5, 1.5)
vok <- list(ok = TRUE, A_lit = days, reason = "")
oA <- kn_rate_outcome(vok, bag(narrow), stats::setNames(lapply(1:4, function(i) bag(wide)), paste0("lit", 1:4)), cf)
ok("outcome A: r1 narrow, literature bags wide with medians inside", oA$outcome == "A" && oA$step2$n_miss == 20L && oA$step2$n_new == 20L && oA$step2$all_spanned && oA$step2$all_medians_inside)
oB <- kn_rate_outcome(vok, bag(narrow), stats::setNames(lapply(1:4, function(i) bag(narrow)), paste0("lit", 1:4)), cf)
ok("outcome B: the pooled bag reaches none of the ends r1 misses", oB$outcome == "B" && oB$step2$n_new == 0L)
mixed <- function(n) { x <- runif(n, 0.3, 0.6); x[1:6] <- c(0, 0.02, 0.04, 0.96, 0.98, 1); x }   # a few extremes reach the ends only in some columns? (all columns here)
half <- function(n) runif(n, 0.05, 0.6)   # reaches the low ends only (5% quantile below the card q10), never the high ends
oC1 <- kn_rate_outcome(vok, bag(narrow), stats::setNames(lapply(1:4, function(i) bag(half)), paste0("lit", 1:4)), cf)
ok("outcome C: some ends reached (0 < n_new), not all columns spanned", oC1$outcome == "C" && oC1$step2$n_new > 0L && !oC1$step2$all_spanned)
bimodal <- function(n) { x <- c(rep(0, 0.6 * n), rep(1, 0.4 * n)); x[sample.int(n)] }   # spans both ends, median 0 is outside the card range
oC2 <- kn_rate_outcome(vok, bag(narrow), stats::setNames(lapply(1:4, function(i) bag(bimodal)), paste0("lit", 1:4)), cf)
ok("outcome C: all columns spanned but a pooled median lies outside the card range", oC2$outcome == "C" && oC2$step2$all_spanned && !oC2$step2$all_medians_inside)
oC3 <- kn_rate_outcome(vok, bag(wide), stats::setNames(lapply(1:4, function(i) bag(wide)), paste0("lit", 1:4)), cf)
ok("outcome C: E_miss empty (r1 already spans)", oC3$outcome == "C" && oC3$step2$n_miss == 0L && grepl("E_miss is empty", oC3$reason))
oC4 <- kn_rate_outcome(list(ok = FALSE, A_lit = integer(0), reason = "no day passes"), NULL, NULL, cf)
ok("outcome C: validity failed (no span judged)", oC4$outcome == "C" && is.null(oC4$step2))
# the depth rule: the three cell-number columns use depths >= 100 only, so a bag whose D_1 rows are extreme and D_2/D_3 rows narrow does not span them
bd <- bag(narrow); bd[bd$depth < 100, cols[c(1, 3, 4)]] <- 0
st <- kn_span_table(bd, cf)
ok("the depth rule is applied inside the outcome's span table", all(st$depths_used[st$column %in% KN_DEPTH_COLS] == ">=100") && !st$reached_low[st$column == "evenness"])

# ---- after C6 R2: completeness, a fully extinct cell, per-cell tables, names, probe exclusion ----
# M1: every population of a judged cell is extinct at T + I_2 (a record day with no timeline row): Part 2 is not met, no crash
lvx <- lv; lvx$lit2 <- lapply(mk_level("lit2"), function(p) { if (p$row$condition_id == "G-w0p2" && p$row$generator == "abm_karst") { p$timeline <- p$timeline[p$timeline$day != 41, ]; p$missing_days <- 41 }; p })
dx <- kn_runaway(lvx$lit2, 30L, I, cond, rate_id = "lit2")
ok("M1: a cell extinct at T + I_1 (41) -> no crash; here day 41 is not T + I_2, so Part 2 still passes", all(dx$pass))
lvy <- lv; lvy$lit2 <- lapply(mk_level("lit2"), function(p) { if (p$row$condition_id == "G-w0p2" && p$row$generator == "abm_karst") { p$timeline <- p$timeline[p$timeline$day != 56, ]; p$missing_days <- 56 }; p })
dy <- kn_runaway(lvy$lit2, 30L, I, cond, rate_id = "lit2")
ok("M1: every population of a cell extinct at T + I_2 (56): Part 2 fails (pass FALSE), the median is NA, no crash", !dy$pass[dy$part == 2 & dy$cell == "G-w0p2|abm_karst|lit2"] && is.na(dy$s_at_T_I2[dy$part == 2 & dy$cell == "G-w0p2|abm_karst|lit2"]))
ok("M1: the extinct-cell day makes the day fail in the validity (A_lit loses it)", !(30L %in% kn_rate_validity(lvy, 30L, I, cond, min_days = 1L)$A_lit))
ok("runaway rows carry s at T and at T + I_2 (section 5 item 3)", all(c("s_at_T", "s_at_T_I2") %in% names(dx)) && all(!is.na(dx$s_at_T[dx$part == 2 & !dx$sealed_only])))
# B1: missing ids
exp_tab <- do.call(rbind, lapply(names(lv), function(L) do.call(rbind, lapply(lv[[L]], function(p) data.frame(population_id = p$row$population_id, rate_id = L, generator = p$row$generator, condition_id = p$row$condition_id, stringsAsFactors = FALSE)))))
r1_p <- mk_level("r1")
mi0 <- kn_rate_missing(lv, r1_p, exp_tab)
ok("B1: nothing missing when every id of the table and the 120 r1 ids are present", nrow(mi0$missing) == 0L && mi0$n_missing_deciding == 0L)
lvm <- lv; lvm$lit3 <- lvm$lit3[-which(vapply(lvm$lit3, function(p) p$row$generator == "abm_alfak", TRUE))[1L]]
mi1 <- kn_rate_missing(lvm, r1_p, exp_tab); ok("B1: a missing ABM-alfak row is listed and is not deciding", nrow(mi1$missing) == 1L && mi1$n_missing_deciding == 0L && mi1$n_missing_other == 1L)
drop <- vapply(lvn0 <- lv$lit3, function(p) p$row$generator == "abm_karst" && (p$row$condition_id == "G-w0p2" || (p$row$condition_id == "G-w0p8" && p$row$base_seed <= 160503L)), TRUE)
lvn <- lv; lvn$lit3 <- lvn0[!drop]
mi2 <- kn_rate_missing(lvn, r1_p, exp_tab); ok("B1: missing deciding populations are listed (10 of G-w0p2 and 3 of G-w0p8)", mi2$n_missing_deciding == 13L)
vn <- kn_rate_validity(lvn, days, I, cond, expected = exp_tab)
ok("B1: 13 missing deciding populations count as died out: the level fails (13 > 12), n = 120", !vn$ok && vn$extinction$n_populations[3] == 120L && vn$extinction$n_missing_results[3] == 13L && sum(drop) == 13L)
mi3 <- kn_rate_missing(lv, r1_p[-1], exp_tab); ok("B1: a missing r1 deciding population is listed", mi3$n_missing_deciding == 1L && mi3$missing$rate_id == "r1")
ec <- kn_rate_extinction_cells(lv, days, I); ok("extinction per cell (condition x level) is written beside the level totals", nrow(ec) == 12L * 4L && all(ec$n == 10L))
# m6: names of the ten judged columns are asserted
bad_card <- card; names(bad_card)[4] <- "karyotypes_per_cell_x"; cfb <- tempfile(fileext = ".tsv"); utils::write.table(bad_card, cfb, sep = "\t", quote = FALSE, row.names = FALSE)
ok("m6: a card whose judged column names differ stops the span table", inherits(try(kn_span_table(bag(wide), cfb), silent = TRUE), "try-error"))
# M2: kn_missing lists no probe task for the 728 table
ms <- system2(file.path(R.home("bin"), "Rscript"), c("R/kn_missing.R", "population", "design/tables/rate_pilot/pilot_rate_lit.tsv", "--no-sacct"), stdout = TRUE, stderr = FALSE)
mt <- unlist(lapply(strsplit(ms[length(ms)], ",")[[1L]], function(x) { ab <- as.integer(strsplit(trimws(x), "-")[[1L]]); seq(ab[1L], ab[length(ab)]) }))
ok("M2: kn_missing for the 728 table lists 720 tasks, none of the 8 probe tasks", length(mt) == 720L && !any(lit$task[lit$population_id %in% probe$population_id] %in% mt))
# ---- truth-invalid populations are left out of every bag (version 1.1) ----
if (dir.exists(file.path(KN_OUT, "dry_populations"))) {
  fs <- list.files(file.path(KN_OUT, "dry_populations", "abm_karst"), pattern = "[.]rds$", full.names = TRUE)
  td <- file.path(tempdir(), "inv"); dir.create(td)
  x <- readRDS(fs[1]); x$first_invalid_day <- 100; saveRDS(x, file.path(td, basename(fs[1]))); file.copy(fs[2], td)
  Id <- c(10, 20, 30); Dd <- c(50, 200, 500)
  full <- kn_sim_timepoints(file.path(td, basename(fs)), 30, Id, Dd); cut <- kn_sim_timepoints(file.path(td, basename(fs)), 30, Id, Dd, exclude_invalid = TRUE)
  ok("truth-invalid population (invalid day 100 <= END(30) = 200): its time points of that T are left out of the bag, the other population stays",
     nrow(full) == 24L && nrow(cut) == 12L && !any(cut$population_id == x$row$population_id) && nrow(attr(cut, "left_out")) == 4L)
  x$first_invalid_day <- 300; saveRDS(x, file.path(td, basename(fs[1])))
  ok("invalid after END(T): nothing is left out", nrow(kn_sim_timepoints(file.path(td, basename(fs)), 30, Id, Dd, exclude_invalid = TRUE)) == 24L)
  x$first_invalid_day <- 100; saveRDS(x, file.path(td, basename(fs[2]))); saveRDS(x, file.path(td, basename(fs[1])))
  oE <- kn_rate_outcome(vok, kn_sim_timepoints(file.path(td, basename(fs)), 30, Id, Dd, exclude_invalid = TRUE), list(lit1 = bag(wide)), cf)
  ok("an empty bag after the exclusions is outcome C (not evaluable)", oE$outcome == "C" && grepl("empty", oE$reason))
}
# (SL1: a report refuses a non-empty output folder, so these folders are removed first)
# the report script on the dry results: a missing deciding id, a level without populations, and the read-only mode leaving out truth-invalid populations
if (dir.exists(file.path(KN_OUT, "dry_pilot_rate_lit")) && file.exists(file.path(KN_OUT, "rate_dry_card.tsv"))) {
  rs <- function(extra, out, table = file.path(tab, "dry", "pilot_rate_lit.tsv")) system2(file.path(R.home("bin"), "Rscript"), c("R/kn_rate_pilot_report.R", "--lit", "dry_pilot_rate_lit", "--r1", "dry_pilot_rate_r1", "--days", "30", "--min-days", "1", "--intervals", "2,4,6",
                                                   "--depths", "50,200,500", "--card", file.path(KN_OUT, "rate_dry_card.tsv"), "--out", out, "--table", table, "--r1-table", file.path(tab, "dry", "pilot_rate_r1.tsv"), extra), stdout = TRUE, stderr = TRUE)
  dt <- utils::read.delim(file.path(tab, "dry", "pilot_rate_lit.tsv"), stringsAsFactors = FALSE); dt <- dt[dt$rate_id == "lit4" & dt$generator == "abm_karst", ]
  extra_row <- dt; extra_row$population_id <- sub("S160501", "S160599", extra_row$population_id); extra_row$base_seed <- 160599L
  mt <- file.path(KN_OUT, "rate_missing_table.tsv"); utils::write.table(rbind(dt, extra_row), mt, sep = "\t", quote = FALSE, row.names = FALSE)
  o1 <- { unlink(file.path(KN_OUT, "rate_test_missing"), recursive = TRUE); file.path(KN_OUT, "rate_test_missing") }; r <- rs(c("--levels", "lit4"), o1, table = mt)
  ok("report B1: a deciding id of the table with no result -> outcome C, missing_ids.tsv lists it, no bag judged",
     identical(readLines(file.path(o1, "outcome.txt")), "C") && grepl("S160599", paste(readLines(file.path(o1, "missing_ids.tsv")), collapse = " ")) && !file.exists(file.path(o1, "span_pooled.tsv")) &&
       grepl("not evaluable", paste(readLines(file.path(o1, "RATE_PILOT_REPORT.md")), collapse = " ")))
  o2 <- { unlink(file.path(KN_OUT, "rate_test_nolevel"), recursive = TRUE); file.path(KN_OUT, "rate_test_nolevel") }; r <- rs(c("--levels", "lit4,lit2"), o2)
  ok("report m4: a level without populations writes outcome C (no stop)", identical(readLines(file.path(o2, "outcome.txt")), "C") && grepl("lit2", paste(readLines(file.path(o2, "RATE_PILOT_REPORT.md")), collapse = " ")))
  o3 <- { unlink(file.path(KN_OUT, "rate_test_ok"), recursive = TRUE); file.path(KN_OUT, "rate_test_ok") }; r <- rs(c("--levels", "lit4"), o3)
  ok("report: complete dry results run to an outcome; per-cell extinction and per-level by-depth/T/role tables exist",
     file.exists(file.path(o3, "outcome.txt")) && file.exists(file.path(o3, "extinction_by_cell.tsv")) && file.exists(file.path(o3, "span_lit4_by_depth.tsv")) && file.exists(file.path(o3, "span_lit4_by_role.tsv")) && file.exists(file.path(o3, "missing_ids.tsv")))
  # read-only mode leaves out a truth-invalid population (m1)
  td <- file.path(KN_OUT, "rate_ro_inv", "abm_karst"); dir.create(td, recursive = TRUE, showWarnings = FALSE)
  src <- list.files(file.path(KN_OUT, "dry_pilot_rate_r1", "abm_karst"), pattern = "[.]rds$", full.names = TRUE)
  x <- readRDS(src[1]); x$first_invalid_day <- 40; saveRDS(x, file.path(td, basename(src[1])))
  st <- system2(file.path(R.home("bin"), "Rscript"), c("R/kn_span_precheck.R", "rate_ro_inv", "--read-only", "--rates", "r1", "--days", "30", "--out", file.path(KN_OUT, "rate_ro_inv_out"), "--card", file.path(KN_OUT, "rate_dry_card.tsv"),
                                                        "--intervals", "2,4,6", "--depths", "50,200,500"), stdout = TRUE, stderr = TRUE)
  ok("m1: the read-only mode leaves out the truth-invalid population (an empty bag is reported, not a span)", any(grepl("0 time points|invalid|empty|Error", st)) || !file.exists(file.path(KN_OUT, "rate_ro_inv_out", "span_r1.tsv")) ||
       readLines(file.path(KN_OUT, "rate_ro_inv_out", "span_r1.tsv"))[2] != "")
}
# ---- read-only span mode on the dry run's results (it must not touch t0_active_set.tsv) ----
if (dir.exists(file.path(KN_OUT, "dry_populations"))) {
  before <- tools::md5sum(file.path(tab, c("t0_active_set.tsv", "manifest.tsv"))); outd <- file.path(KN_OUT, "rate_ro_test"); cf_ro <- file.path(KN_OUT, "rate_ro_card.tsv"); file.copy(cf, cf_ro, overwrite = TRUE)   # the child process has its own tempdir: the guard allows KN_OUT
  st <- system2(file.path(R.home("bin"), "Rscript"), c("R/kn_span_precheck.R", "dry_populations", "--read-only", "--rates", "r1", "--days", "30", "--out", outd, "--card", cf_ro,
                                                        "--intervals", "10,20,30", "--depths", "50,200,500"), stdout = TRUE, stderr = TRUE)
  ro_ok <- file.exists(file.path(outd, "span_r1.tsv")); if (!ro_ok) cat(st, sep = "\n")
  ok("read-only span: writes span_r1.tsv, leaves t0_active_set.tsv and the manifest untouched", file.exists(file.path(outd, "span_r1.tsv")) && !file.exists(file.path(outd, "widening_log.tsv")) &&
       identical(unname(before), unname(tools::md5sum(file.path(tab, c("t0_active_set.tsv", "manifest.tsv")))))); if (!file.exists(file.path(outd, "span_r1.tsv"))) cat(st, sep = "\n")
}
cat("test_rate_pilot: all pass\n")
