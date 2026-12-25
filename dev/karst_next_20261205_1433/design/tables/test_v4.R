# Tests of the version-4.1 code (package C5b-V4, part 2): the rate draw and the tables, the active set and its guard, the validity rule (share_phi_gt1), rule Q4 and
# consequence 4 by rate, the span check on production populations, the resource report by rate.
#   KN_OUT=<results root with dry_v4_populations> RVSIM_LIB=<patched library> Rscript design/tables/test_v4.R      (cwd: the study folder)
# The dry-run results (design/tables/dry_v4, results folder dry_v4_populations) are needed for the last two groups; every other test uses synthetic input.
Sys.setenv(KN_STUDY = normalizePath("."))
source("R/kn_boot_guard.R"); source("R/kn_tables_lib.R"); source("R/kn_tables_v4.R"); source("R/kn_pilot_lib.R"); source("R/kn_rules_v4.R")
npass <- 0L
ok <- function(name, cond) { cat(if (isTRUE(cond)) "PASS " else "FAIL ", name, "\n", sep = ""); if (!isTRUE(cond)) quit(status = 1L); npass <<- npass + 1L }
tab <- file.path(KN_STUDY, "design", "tables")

# ---- the rate draw and the tables ---------------------------------------------------------------------------------------------
bs <- utils::read.delim(file.path(tab, "base_seeds.tsv"), stringsAsFactors = FALSE)
bs$abm_alfak <- bs$slot %in% c(1:5, 16:20)
ref <- utils::read.delim(file.path(KN_STUDY, "design", "seed_check", "out_v4", "rate_draw.tsv"), stringsAsFactors = FALSE)
lv <- kt_rate_draw(bs)
ok("rate draw: the level of all 720 base seeds equals out_v4/rate_draw.tsv", identical(lv, ref$rate_id[match(bs$base_seed, ref$base_seed)]))
ok("rate draw: DESIGN 4.2 example, block G-w0p2: q = 3 4 1 2, development lacks lit3, sealed lacks lit4; development slots 1-15 = 1 4 2 3 | 1 3 4 2 | 3 2 1 4 | 4 2 1",
   identical(kt_perm("rate|G-w0p2|lack", 4L), c(3L, 4L, 1L, 2L)) && identical(kt_rate_half("G-w0p2", "development"), c(1L, 4L, 2L, 3L, 1L, 3L, 4L, 2L, 3L, 2L, 1L, 4L, 4L, 2L, 1L)))
ok("rate draw: seeded by key only (a second call gives the same; the order of calls does not matter)", identical(kt_rate_half("J3P4", "sealed"), { kt_perm("x", 5L); kt_rate_half("J3P4", "sealed") }))
pops <- utils::read.delim(file.path(tab, "populations.tsv"), stringsAsFactors = FALSE)
dsets <- utils::read.delim(file.path(tab, "datasets.tsv"), stringsAsFactors = FALSE)
ok("tables: 3,560 populations (1,600 development), 39,160 data sets (17,600 development), as out_v4/counts_v4.tsv",
   nrow(pops) == 3560L && sum(pops$split == "development") == 1600L && nrow(dsets) == 39160L && sum(dsets$split == "development") == 17600L)
ctl <- pops[pops$rate_id == "r1", ]
mainp <- pops[pops$rate_id != "r1", ]
ok("tables: 2,720 main populations at lit1-lit4 and 840 r1 controls; r4 and r16 do not occur", nrow(mainp) == 2720L && nrow(ctl) == 840L && !any(pops$rate_id %in% c("r4", "r16")))
ok("tables: every r1 control has a main population of the same landscape and generator, with the same T0 and END (paired)",
   all(paste(ctl$landscape_id, ctl$generator) %in% paste(mainp$landscape_id, mainp$generator)) &&
     all(ctl$t0 == mainp$t0[match(paste(ctl$landscape_id, ctl$generator), paste(mainp$landscape_id, mainp$generator))]) &&
     all(ctl$end_day == mainp$end_day[match(paste(ctl$landscape_id, ctl$generator), paste(mainp$landscape_id, mainp$generator))]))
ok("tables: one level per base seed for all its conditions and generators; beta is the level's value",
   all(tapply(mainp$rate_id, mainp$base_seed, function(z) length(unique(z))) == 1L) && all(mainp$beta == kt_beta(mainp$rate_id)) && all(ctl$beta == 5e-5))
ok("tables: T0 is 30 or 60 and END 282 or 312 for every population; every data-set day is a record day of its base seed",
   all(pops$t0 %in% c(30L, 60L)) && all(pops$end_day == ifelse(pops$t0 == 30L, 282, 312)) && {
     rd <- utils::read.delim(file.path(tab, "record_days.tsv"), stringsAsFactors = FALSE)
     all(vapply(seq(1, nrow(dsets), by = 211), function(i) all(c(kt_num(dsets$train_days[i]), kt_num(dsets$target_days[i])) %in% as.numeric(strsplit(rd$record_days[match(paste0("S", dsets$base_seed[i]), rd$days_id)], ";")[[1]])), TRUE)) })
ok("tables: the first pilot's and the rate pilot's input tables are byte-identical to version 3.1 (backup log/C5b_V4_backup/tables_v3_1)", {
  bk <- file.path(KN_STUDY, "log", "C5b_V4_backup", "tables_v3_1")
  all(tools::md5sum(file.path(tab, c("conditions.tsv", "blocks.tsv", "base_seeds.tsv", "observation_designs.tsv", "observation_params.tsv", "record_days_pilot.tsv", "pilot_populations.tsv", "pilot_populations_ext.tsv", "t0_active_set.tsv"))) ==
        tools::md5sum(file.path(bk, c("conditions.tsv", "blocks.tsv", "base_seeds.tsv", "observation_designs.tsv", "observation_params.tsv", "record_days_pilot.tsv", "pilot_populations.tsv", "pilot_populations_ext.tsv", "t0_active_set.tsv")))) })
ok("the rate pilot's manifest is still valid (every row's SHA-256 equals its file)", {
  m <- utils::read.delim(file.path(tab, "rate_pilot", "manifest.tsv"), stringsAsFactors = FALSE)
  all(kt_sha256(file.path(KN_STUDY, m$file)) == m$sha256) })
ok("dry prefix: dry -> dry_, dry_v4 -> dry_v4_, production -> none", identical(c(kt_dry_prefix("a/dry"), kt_dry_prefix("a/dry_v4"), kt_dry_prefix("a/tables")), c("dry_", "dry_v4_", "")))

# ---- the active set and its guard --------------------------------------------------------------------------------------------
ok("active set: design/tables/t0_active_set_v4.tsv is days 30 and 60 with the step label 'rate pilot A_lit; Tao 2026-12-06'", identical(sort(kt_active_set_v4_read(tab)), c(30L, 60L)) &&
     all(utils::read.delim(kt_active_set_v4_file(tab))$step == "rate pilot A_lit; Tao 2026-12-06"))
tmp <- tempfile("act"); dir.create(tmp)
ok("guard: without t0_active_set_v4.tsv the old scripts may write", isTRUE(kt_guard_old_active_set(tmp)))
invisible(file.copy(kt_active_set_v4_file(tab), tmp))
ok("guard: with it they stop", inherits(try(kt_guard_old_active_set(tmp), silent = TRUE), "try-error"))
Sys.setenv(KN_ALLOW_OLD_ACTIVE_SET = "1"); ok("guard: KN_ALLOW_OLD_ACTIVE_SET=1 lets them through (on purpose)", isTRUE(kt_guard_old_active_set(tmp))); Sys.unsetenv("KN_ALLOW_OLD_ACTIVE_SET")
x <- utils::read.delim(kt_active_set_v4_file(tmp), stringsAsFactors = FALSE); x$day[2] <- 120L; unlink(kt_active_set_v4_file(tmp)); utils::write.table(x, kt_active_set_v4_file(tmp), sep = "\t", quote = FALSE, row.names = FALSE)
ok("active set: a changed file (day 120) is refused by the reader", inherits(try(kt_active_set_v4_read(tmp), silent = TRUE), "try-error"))
before <- tools::md5sum(file.path(tab, "t0_active_set.tsv"))
st1 <- suppressWarnings(system2("Rscript", c("R/kn_pilot_report.R", "pilot_populations_ext", "--rule"), stdout = FALSE, stderr = FALSE))
st2 <- suppressWarnings(system2("Rscript", c("R/kn_span_precheck.R", "pilot_populations_ext"), stdout = FALSE, stderr = FALSE))
ok("the two scripts of the first pilot (--rule and the widening span check) stop with a non-zero status and leave t0_active_set.tsv as it was", st1 != 0L && st2 != 0L && identical(unname(before), unname(tools::md5sum(file.path(tab, "t0_active_set.tsv")))))

# ---- truth validity: share_phi_gt1 and the first invalid day (DESIGN 11, Part 1) ------------------------------------------------
source("R/kn_task_common.R", local = TRUE)   # kn_validity_columns, kn_first_invalid_day (strict guard, library)
lab <- function(i) sprintf("L%04d", i)
fit_tab <- function(labels, fast = character(0), fast_f = 12) ifelse(labels %in% fast, fast_f, 0.45)      # dt x f = 1.2 for the fast clones, 0.045 otherwise
mk <- function(n_small, each, big = 6000, n_fast = n_small) {            # one big slow clone and n_small small clones, `each` cells each; the first n_fast of them are fast
  stats::setNames(c(big, rep(each, n_small)), c(lab(0), lab(seq_len(n_small))))
}
# A: 300 small fast clones of 20 cells in a population of 12,000 cells (0.17% each, 50% of the cells together); none holds 1%; the big clone is slow
A <- mk(300, 20); fastA <- lab(1:300)
vA <- kn_validity_columns(list("30" = A), function(l) fit_tab(l, fastA))
ok("validity A: many small clones above the bound, none holds 1% -> phi_1pct is the big slow clone's (0.045, not above 1); share_phi_gt1 = 0.5", abs(vA$phi_1pct - 0.045) < 1e-12 && abs(vA$share_phi_gt1 - 6000 / 12000) < 1e-12 && abs(vA$phi_all - 1.2) < 1e-12)
# B: the big clone itself is small, no clone holds 1%: 1,200 clones of 10 cells (0.083%); 400 of them fast (33%); phi_1pct is NA (nothing reached)
B <- stats::setNames(rep(10, 1200), lab(1:1200)); fastB <- lab(1:400)
vB <- kn_validity_columns(list("30" = B), function(l) fit_tab(l, fastB))
ok("validity B: no karyotype ever holds 1% -> phi_1pct NA (the first condition cannot fire), share_phi_gt1 = 1/3", is.na(vB$phi_1pct) && abs(vB$share_phi_gt1 - 1 / 3) < 1e-12)
# timelines. Fast clones: L0001-L0025 and BIG (dt x f = 1.2); every other clone is slow (0.045). The big slow founder holds most cells on every day.
#   day 30: founder 10,000 + L1-L10 of 5 cells: 50 fast cells of 10,050 = 0.50%  -> valid
#   day 60: founder 10,000 + L1-L30 of 10 cells: 250 fast cells of 10,300 = 2.4%, no clone but the founder holds 1% -> invalid by the share alone
#   day 90: founder 10,000 + BIG 600 (5.5%, fast) + L1-L25 of 10 cells -> invalid by both conditions
fit_fun <- function(l) { n <- suppressWarnings(as.integer(sub("L", "", l))); ifelse(l == "BIG" | (!is.na(n) & n >= 1L & n <= 25L), 12, 0.45) }
snaps <- list("30" = stats::setNames(c(10000, rep(5, 10)), c(lab(0), lab(1:10))),
              "60" = stats::setNames(c(10000, rep(10, 30)), c(lab(0), lab(1:30))),
              "90" = stats::setNames(c(10000, 600, rep(10, 25)), c(lab(0), "BIG", lab(1:25))))
tl <- data.frame(day = as.numeric(names(snaps)), kn_validity_columns(snaps, fit_fun))
ok("validity timeline: share_phi_gt1 = 50/10,050, 250/10,300 and 850/10,850 on the three days", abs(tl$share_phi_gt1[1] - 50 / 10050) < 1e-12 && abs(tl$share_phi_gt1[2] - 250 / 10300) < 1e-12 && abs(tl$share_phi_gt1[3] - 850 / 10850) < 1e-12)
ok("validity timeline: on day 60 no karyotype but the founder holds 1% (phi_1pct = 0.045, not above 1): the old rule would not fire, the new one does", abs(tl$phi_1pct[2] - 0.045) < 1e-12 && tl$share_phi_gt1[2] >= 0.01 && tl$share_phi_gt1[1] < 0.01)
ok("first invalid day = 60 by the share alone (the first condition alone would give day 90, where BIG holds 5.5% and is fast)", identical(kn_first_invalid_day(tl), 60) &&
     identical({ t2 <- tl; t2$share_phi_gt1 <- 0; kn_first_invalid_day(t2) }, 90))
ok("first invalid day: NA when no day is invalid; a day without cells (NA) never fires", is.na(kn_first_invalid_day(data.frame(day = 1:3, phi_1pct = c(0.4, NA, 0.9), share_phi_gt1 = c(0, NA, 0.0099)))) &&
     identical(kn_first_invalid_day(data.frame(day = 1:3, phi_1pct = c(0.4, NA, 0.9), share_phi_gt1 = c(0, NA, 0.01))), 3L))
ok("validity: an empty day gives NA columns and does not stop the reached set", { z <- kn_validity_columns(list("1" = A, "2" = stats::setNames(numeric(0), character(0)), "3" = A), function(l) fit_tab(l, fastA)); is.na(z$share_phi_gt1[2]) && !is.na(z$phi_1pct[3]) })

# ---- rule Q4 and consequence 4 by rate -----------------------------------------------------------------------------------------
mkq <- function(cond, gen, n, k, rate = "lit1", levels = NULL) {
  lv <- if (is.null(levels)) rep(rate, n) else rep(levels, length.out = n)
  data.frame(condition_id = cond, generator = gen, landscape_id = sprintf("%s__S%d", cond, seq_len(n)), rate_id = lv, informative = seq_len(n) <= k, stringsAsFactors = FALSE)
}
q <- kn_q4_v4(rbind(mkq("c1", "abm_karst", 15, 8, levels = paste0("lit", 1:4)), mkq("c2", "abm_karst", 15, 7, levels = paste0("lit", 1:4)), mkq("c1", "abm_alfak", 5, 3, levels = paste0("lit", 1:4)),
                    mkq("c2", "abm_alfak", 5, 2, levels = paste0("lit", 1:4)), mkq("c1", "abm_karst", 15, 14, rate = "r1"), mkq("c3", "abm_karst", 14, 14, levels = paste0("lit", 1:4))))
lab_of <- function(cond, gen, set) q$label[q$condition_id == cond & q$generator == gen & q$rate_set == set]
ok("Q4: ABM-Karst 8 of 15 informative, 7 of 15 selection-poor; ABM-alfak 3 of 5 informative, 2 of 5 selection-poor", identical(c(lab_of("c1", "abm_karst", "main"), lab_of("c2", "abm_karst", "main"), lab_of("c1", "abm_alfak", "main"), lab_of("c2", "abm_alfak", "main")),
     c("informative", "selection-poor", "informative", "selection-poor")))
ok("Q4: the r1 controls are a separate row and do not clash with the main populations; only ABM-Karst main rows decide", lab_of("c1", "abm_karst", "r1 control") == "informative" && sum(q$decides) == 3L && all(q$rate_set[q$decides] == "main" & q$generator[q$decides] == "abm_karst"))
ok("Q4: a group without 15 (5) base landscapes is 'not evaluable'; the pass count is shown by level", lab_of("c3", "abm_karst", "main") == "not evaluable" && q$lit1[q$condition_id == "c1" & q$generator == "abm_karst" & q$rate_set == "main"] %in% c("2/4", "3/4", "1/4", "4/4", "0/4"))
ok("Q4: two populations of one base landscape in a group stop the rule", inherits(try(kn_q4_v4(rbind(mkq("c1", "abm_karst", 15, 8, rate = "lit1"), mkq("c1", "abm_karst", 15, 8, rate = "lit1"))), silent = TRUE), "try-error"))
# consequence 4: one condition x design x generator x measure per call
mkc <- function(gen, n, lost_by_level, cond = "c1") {   # n landscapes; levels lit1..lit4 in turn; lost_by_level: how many of each level's landscapes are lost (from the first)
  lv <- rep(paste0("lit", 1:4), length.out = n); sc <- rep(TRUE, n)
  for (l in names(lost_by_level)) { i <- which(lv == l); sc[head(i, lost_by_level[[l]])] <- FALSE }
  data.frame(condition_id = cond, design_id = "T2-i2-d2", generator = gen, rate_id = lv, landscape_id = sprintf("%s__%s__S%d", cond, gen, seq_len(n)), measure = "fit", scored = sc, stringsAsFactors = FALSE)
}
cell <- function(x, gen, set) { r <- kn_truth_invalid_cells(x)$cells; r[r$generator == gen & r$rate_set == set, ] }
ok("consequence 4: ABM-Karst 3 of 15 lost -> no label; 4 of 15 -> label (more than 20%)", cell(mkc("abm_karst", 15, c(lit1 = 3)), "abm_karst", "main")$label == "" && cell(mkc("abm_karst", 15, c(lit1 = 2, lit2 = 2)), "abm_karst", "main")$label == "truth-invalid at this design")
ok("consequence 4: ABM-alfak 1 of 5 lost -> no label; 2 of 5 -> label", cell(mkc("abm_alfak", 5, c(lit1 = 1)), "abm_alfak", "main")$label == "" && cell(mkc("abm_alfak", 5, c(lit1 = 1, lit2 = 1)), "abm_alfak", "main")$label == "truth-invalid at this design")
x4 <- mkc("abm_karst", 15, c(lit4 = 3))              # lit4 has 3 landscapes (positions 4, 8, 12): all 3 lost = exactly 20%
r4 <- kn_truth_invalid_cells(x4); lvl <- r4$by_level
ok("consequence 4: all 3 of a level's landscapes lost is exactly 20%: no label, but the level is marked 'level lost' and the number lost and present are shown by level",
   cell(x4, "abm_karst", "main")$label == "" && lvl$level_lost[lvl$rate_id == "lit4"] && lvl$n_lost[lvl$rate_id == "lit4"] == 3L && lvl$n_present[lvl$rate_id == "lit4"] == 3L && !any(lvl$level_lost[lvl$rate_id != "lit4"]))
xr <- rbind(mkc("abm_karst", 15, c(lit1 = 4)), transform(mkc("abm_karst", 15, c()), rate_id = "r1"))
rr <- kn_truth_invalid_cells(xr)
ok("consequence 4: the main set is labelled, the r1 set is not; the paired comparison leaves the cell out; the r1 controls are counted apart (15 present)", rr$paired$paired_excluded && cell(xr, "abm_karst", "r1 control")$n_present == 15L &&
     cell(xr, "abm_karst", "r1 control")$label == "" && cell(xr, "abm_karst", "main")$label != "")

# ---- resources by rate (synthetic table and timing) ----------------------------------------------------------------------------
source("R/kn_resources.R")
cd <- utils::read.delim(file.path(tab, "conditions.tsv"), stringsAsFactors = FALSE)
tb <- data.frame(task = 1:10, population_id = paste0("p", 1:10), generator = rep(c("abm_karst", "abm_alfak"), 5), condition_id = "G-w0p8", rate_id = rep(c("lit1", "lit4", "lit4", "r1", "lit1"), 2), end_day = 300, stringsAsFactors = FALSE)
tbf <- tempfile(fileext = ".tsv"); utils::write.table(tb, tbf, sep = "\t", quote = FALSE, row.names = FALSE)
tmf <- tempfile(fileext = ".tsv"); tm <- expand.grid(generator = c("abm_karst", "abm_alfak"), rate_id = c("lit1", "lit4", "r1"), stringsAsFactors = FALSE)
tm$condition_id <- "G-w0p8"; tm$end_day <- 510; tm$seconds <- c(10, 20, 3000, 6000, 5, 8) ; tm$peak_memory_mb <- c(100, 100, 7700, 6500, 90, 90); utils::write.table(tm, tmf, sep = "\t", quote = FALSE, row.names = FALSE)
all_r <- kn_resource_report("population", tbf, tmf, 100, "test", conditions_file = file.path(tab, "conditions.tsv"), now = as.POSIXct("2026-12-06 12:00:00"), upper_bound = "abm_alfak:lit1")
l1 <- kn_resource_report("population", tbf, tmf, 100, "test", conditions_file = file.path(tab, "conditions.tsv"), now = as.POSIXct("2026-12-06 12:00:00"), rate = "lit1", upper_bound = "abm_alfak:lit1")
l4 <- kn_resource_report("population", tbf, tmf, 100, "test", conditions_file = file.path(tab, "conditions.tsv"), now = as.POSIXct("2026-12-06 12:00:00"), rate = "lit4", upper_bound = "abm_alfak:lit1")
ok("resources: lit1 needs a smaller tier than lit4 (4G against 16G); the single report takes the largest", attr(l1, "env")[["KN_MEM"]] == "4G" && attr(l4, "env")[["KN_MEM"]] == "16G" && attr(all_r, "env")[["KN_MEM"]] == "16G")
ok("resources: the rate report carries the task numbers of its rate (KN_ARRAY) and the rates together cover the table",
   attr(l1, "env")[["KN_ARRAY"]] == "1,5-6,10" && attr(l4, "env")[["KN_ARRAY"]] == "2-3,7-8" && !("KN_ARRAY" %in% names(attr(all_r, "env"))))
ok("resources: the upper-bound cell (ABM-alfak lit1) marks the lit1 group and the whole table, not lit4; the report names it", attr(l1, "env")[["KN_UPPER_BOUND"]] == "yes" && attr(l4, "env")[["KN_UPPER_BOUND"]] == "no" &&
     l1$value[l1$item == "upper_bound_cells"] == "abm_alfak:lit1")
ok("resources: the end and the verdict come from the whole table (the arrays share the cores): the same in every rate report", attr(l1, "env")[["KN_EXPECTED_END"]] == attr(l4, "env")[["KN_EXPECTED_END"]] && attr(l1, "env")[["KN_VERDICT"]] == attr(l4, "env")[["KN_VERDICT"]])
tb2 <- tb; tb2$condition_id <- "MG-J2-P2-g"; tbf2 <- tempfile(fileext = ".tsv"); utils::write.table(tb2, tbf2, sep = "\t", quote = FALSE, row.names = FALSE)
f4 <- kn_resource_report("population", tbf2, tmf, 100, "test", conditions_file = file.path(tab, "conditions.tsv"), now = as.POSIXct("2026-12-06 12:00:00"), rate = "lit1")
ok("resources: a class without a pilot cell takes the slowest cell of the same generator at the SAME rate (lit1 stays at 4G, not at the lit4 peak)", attr(f4, "env")[["KN_MEM"]] == "4G" && grepl("abm_karst mix_J2 lit1", f4$value[f4$item == "fallback_cells"], fixed = TRUE))
ok("resources (F1): every report has the time limit 12:00:00: the lit1 and lit4 groups and the whole table", all(c(attr(l1, "env")[["KN_TIME"]], attr(l4, "env")[["KN_TIME"]], attr(all_r, "env")[["KN_TIME"]], attr(f4, "env")[["KN_TIME"]]) == "12:00:00"))
# F3: kn_missing.R on a state file with a task range cut by sacct ("...") stops; a whole list is read; plain records are as before
dir.create(file.path(KN_OUT, "usage"), showWarnings = FALSE, recursive = TRUE); st_ok <- file.path(KN_OUT, "usage", "state_ok_test.txt"); st_cut <- file.path(KN_OUT, "usage", "state_cut_test.txt"); writeLines(c("900_[1-3,5]|PENDING", "901_1|COMPLETED"), st_ok); writeLines("900_[1-3,5,7-9,12,14,16-18,20-22,24,26-28,30,32,34,36-38,40,4...|PENDING", st_cut)
run_missing <- function(st) suppressWarnings(system2("Rscript", c("R/kn_missing.R", "population", "design/tables/dry_v4/populations.tsv", st), stdout = TRUE, stderr = TRUE))
r_ok <- run_missing(st_ok); r_cut <- run_missing(st_cut)
ok("missing rows (F3): a whole task range is read; a range cut by sacct stops the script with a status and a message, and lists nothing", is.null(attr(r_ok, "status")) && !is.null(attr(r_cut, "status")) && any(grepl("cannot read the task range", r_cut)))
# F7 (audit C6-V4b): an incomplete set stops; extinct data sets are counted apart from truth-invalid ones
ok("consequence 4 (F7): an incomplete set (14 of 15 landscapes) stops, naming the group; no label is given by guess", { xi <- mkc("abm_karst", 15, c(lit1 = 4))[-1L, ]; r <- try(kn_truth_invalid_cells(xi), silent = TRUE); inherits(r, "try-error") && grepl("incomplete set", conditionMessage(attr(r, "condition"))) })
xe <- mkc("abm_karst", 15, c()); xe$extinct <- FALSE; xe$extinct[1:4] <- TRUE; xe$scored[1:4] <- FALSE        # 4 extinct data sets, none truth-invalid
re <- kn_truth_invalid_cells(xe); ce <- re$cells[re$cells$rate_set == "main", ]
ok("consequence 4 (F7): 4 extinct data sets are counted apart (n_extinct 4, n_lost 0), give no label and no paired exclusion", ce$n_extinct == 4L && ce$n_lost == 0L && ce$label == "" && !any(re$paired$paired_excluded))
xe$scored[5:8] <- FALSE                                                                                                  # 4 more, truth-invalid
re2 <- kn_truth_invalid_cells(xe); ce2 <- re2$cells[re2$cells$rate_set == "main", ]
ok("consequence 4 (F7): with 4 truth-invalid ones beside the 4 extinct: n_lost 4 -> label; extinct stay 4", ce2$n_lost == 4L && ce2$n_extinct == 4L && ce2$label == "truth-invalid at this design")
ok("consequence 4 (F7): a data set both scored and extinct is refused", inherits(try(kn_truth_invalid_cells(transform(mkc("abm_karst", 15, c()), extinct = TRUE)), silent = TRUE), "try-error"))
mkres <- function(st, fi, scored_fit, scored_fc) list(status = data.frame(day = c(30, 40, 50, 60, 70), role = c("train", "train", "target", "target", "target"), status = st, stringsAsFactors = FALSE), first_invalid_day = fi,
                                                    days = c(30, 40), scored_fit = scored_fit, scored_forecast = stats::setNames(scored_fc, c("50", "60", "70")))
fl <- kn_dataset_flags(mkres(c("ok", "ok", "ok", "extinct", "extinct"), NA_real_, TRUE, c(TRUE, FALSE, FALSE)))
ok("data-set flags (F7): a target day without cells is extinct for that forecast only; the fit is scored", identical(fl$measure, c("fit", "forecast_h1", "forecast_h2", "forecast_h3")) && identical(fl$scored, c(TRUE, TRUE, FALSE, FALSE)) && identical(fl$extinct, c(FALSE, FALSE, TRUE, TRUE)))
fl2 <- kn_dataset_flags(mkres(rep("ok", 5), 55, TRUE, c(TRUE, FALSE, FALSE)))
ok("data-set flags (F7): a population invalid from day 55: forecasts to days 60 and 70 are truth-invalid (not extinct); the day-50 forecast is scored", identical(fl2$scored, c(TRUE, TRUE, FALSE, FALSE)) && !any(fl2$extinct))
fl3 <- kn_dataset_flags(mkres(c("extinct", "ok", "ok", "ok", "ok"), 35, FALSE, c(FALSE, FALSE, FALSE)))
ok("data-set flags (F7): truth-invalid wins when both hold (day 35 invalid, a training day empty)", !any(fl3$extinct) && !any(fl3$scored[1L]))
# F6 (audit C6-V4b): lists within Slurm's 4,096 characters, every row exactly once
scat <- sort(sample(1:39160, 9000)); set.seed(2); scat <- sort(sample(1:39160, 9000)); pcs <- kn_split_list(scat)
ok("array lists (F6): a scattered list of 9,000 rows (about 40,000 characters) is cut into pieces of at most 4,000 characters, together exactly the rows, none twice", length(pcs) > 1L && all(nchar(pcs) <= 4000L) && identical(sort(unlist(lapply(pcs, kn_expand_ints))), scat) &&
     identical(kn_split_list(1:39160), "1-39160") && length(kn_split_list(integer(0))) == 0L)
tbp <- utils::read.delim(file.path(tab, "populations.tsv"), stringsAsFactors = FALSE)
lens <- vapply(unique(tbp$rate_id), function(r) nchar(kn_compress_ints(tbp$task[tbp$rate_id == r])), 1L)
ok("array lists (F6): the five population lists of the production table fit (the longest is below 4,096 characters) and together hold all 3,560 rows once", max(lens) <= 4096L && sum(vapply(unique(tbp$rate_id), function(r) length(kn_expand_ints(kn_compress_ints(tbp$task[tbp$rate_id == r]))), 1L)) == 3560L)
rp <- kn_resource_report("population", tbf, tmf, 100, "test", conditions_file = file.path(tab, "conditions.tsv"), now = as.POSIXct("2026-12-06 12:00:00"), rate = "lit4", tasks = c(2L, 3L))
ok("array lists (F6): a report for a piece of a rate's list carries that piece and counts only its tasks", attr(rp, "env")[["KN_ARRAY"]] == "2-3" && attr(rp, "env")[["KN_TASKS"]] == "2")
tmd <- file.path(KN_OUT, "res_f6_timing.tsv"); utils::write.table(data.frame(generator = "dataset", condition_id = "MG-J4-P2-s", rate_id = "lit4", end_day = NA_real_, seconds = 5, peak_memory_mb = 900), tmd, sep = "\t", quote = FALSE, row.names = FALSE)
dsr <- suppressWarnings(system2("Rscript", c("R/kn_resources.R", "dataset", "design/tables/dry_v4/datasets.tsv", tmd, "10", "test", "6", "--by-rate"), stdout = TRUE, stderr = TRUE, env = c(paste0("KN_OUT=", file.path(KN_OUT, "res_f6")))))
ok("array lists (F6): --by-rate is not applied to data sets (the message; one whole-table report, no per-rate report)", is.null(attr(dsr, "status")) && any(grepl("not applied to data sets", dsr)) && length(list.files(file.path(KN_OUT, "res_f6", "resources"), pattern = "_lit4[.]env$")) == 0L)
ok("resources: a comma list of timing files is joined", nrow(kn_read_timing(paste(tmf, tmf, sep = ","))) == 2L * nrow(tm))

# ---- the dry run of version 4.1 (needs design/tables/dry_v4 and its results) ------------------------------------------------------
dryp <- file.path(KN_OUT, "dry_v4_populations")
if (dir.exists(dryp)) {
  pf <- list.files(dryp, pattern = "[.]rds$", recursive = TRUE, full.names = TRUE)
  p <- lapply(pf, readRDS); names(p) <- vapply(p, function(z) z$row$generator, "")
  ok("dry run: one ABM-Karst and one ABM-alfak population at lit4", identical(sort(names(p)), c("abm_alfak", "abm_karst")) && all(vapply(p, function(z) z$row$rate_id == "lit4" && z$row$beta == 0.01, TRUE)))
  ok("dry run: the timeline has share_phi_gt1 (between 0 and 1) beside phi_1pct and phi_all; first_invalid_day is the rule's day", all(vapply(p, function(z) all(c("phi_1pct", "phi_all", "share_phi_gt1") %in% names(z$timeline)) &&
       all(z$timeline$share_phi_gt1 >= 0 & z$timeline$share_phi_gt1 <= 1, na.rm = TRUE) && identical(z$first_invalid_day, kn_first_invalid_day(z$timeline)), TRUE)))
  ok("dry run: phi_1pct (all days) and phi_all (the three days with the fewest clones, for time) equal the earlier inline computation (largest dt x f among clones that held 1% on this or an earlier day; among clones present)", all(vapply(p, function(z) {
       fo <- function(l) rv_fitness(z$landscape, l, rv_grf_style(z$row$generator)); reached <- character(0); a <- numeric(0)
       for (s in z$snapshots) { pp <- s / sum(s); reached <- union(reached, names(s)[pp >= 0.01]); a <- c(a, if (length(reached)) KT$dt * max(fo(reached)) else NA_real_) }
       small <- order(lengths(z$snapshots))[1:3]
       b <- vapply(small, function(i) KT$dt * max(fo(names(z$snapshots[[i]]))), 1)
       isTRUE(all.equal(a, z$timeline$phi_1pct)) && isTRUE(all.equal(b, z$timeline$phi_all[small])) }, TRUE)))
  # F2 (audit C6-V4b): the population task calls rv_fitness() directly. identical() with the earlier cached path on a real lit4 snapshot, four landscape kinds, both generators' styles
  old_fit <- function(landscape, style) { fc <- new.env(hash = TRUE); function(labels) { new <- labels[!vapply(labels, exists, TRUE, envir = fc, inherits = FALSE)]
    if (length(new)) { f <- rv_fitness(landscape, new, style); for (i in seq_along(new)) assign(new[i], f[i], envir = fc) }; unlist(mget(labels, envir = fc), use.names = FALSE) } }
  conds <- utils::read.delim(file.path(tab, "conditions.tsv"), stringsAsFactors = FALSE, colClasses = c(scale_value = "character"))
  kinds <- c(plain = "G-w0p8", mixture = "MG-J4-P2-s", driver = "MD-G0p8-iso-x2", flat = "N-flat")
  same <- TRUE; ncmp <- 0L
  for (g in names(p)) { snap <- p[[g]]$snapshots[[order(lengths(p[[g]]$snapshots))[1L]]]; labs <- names(snap)[seq_len(min(length(snap), 5000L))]
    for (k in names(kinds)) { ls_k <- kn_build_landscape(conds[conds$condition_id == kinds[[k]], ], 160501L, conds)
      for (style in c(0L, 1L)) { a <- rv_fitness(ls_k, labs, style); b <- old_fit(ls_k, style)(labs); same <- same && identical(a, b); ncmp <- ncmp + 1L } } }
  ok(sprintf("fitness: direct rv_fitness() is identical() to the earlier cached path (%d comparisons: 4 landscape kinds x 2 styles x 2 lit4 snapshots)", ncmp), same && ncmp == 16L)
  ok("fitness: empty input gives numeric(0) through the task's fit_of, and an empty day gives NA columns", { ls_e <- kn_build_landscape(conds[conds$condition_id == "N-flat", ], 160501L, conds); style_e <- 1L
    fo <- function(labels) if (!length(labels)) numeric(0) else rv_fitness(ls_e, labels, style_e); identical(fo(character(0)), numeric(0)) &&
      is.na(kn_validity_columns(list("1" = stats::setNames(numeric(0), character(0))), fo)$share_phi_gt1) })
  cf <- tempfile(fileext = ".tsv"); set.seed(1)
  mkc2 <- function(lo, hi) { m <- matrix(round(runif(60 * 15, lo, hi), 2), 60); colnames(m) <- c("karyotypes_per_cell", "largest_clone_share", "singleton_karyotype_share", "evenness",
    paste0("step_share_", c(0:4, "ge5")), "ploidy_share_lt1.5", "ploidy_share_1.5to2.5", "ploidy_share_2.5to3.5", "ploidy_share_3.5to4.5", "ploidy_share_ge4.5")
    data.frame(system_type = "PDX", cells_lo = 100, cells_hi = 199, m, check.names = FALSE) }
  utils::write.table(mkc2(0, 1), cf, sep = "\t", quote = FALSE, row.names = FALSE)
  sp <- kn_span_production(pf[grepl("abm_karst", pf)], c(5, 10, 15), c(50, 200, 500), cf)
  ok("span check on production populations: each population at its own T0 (30), 12 time points, the level's table and the pooled table are made; r1 has none",
     nrow(sim <- sp$sim) == 12L && all(sim$T0 == 30L) && all(sim$rate_id == "lit4") && !is.null(sp$pooled) && !is.null(sp$by_level$lit4) && is.null(sp$by_level$lit1) && is.null(sp$r1) && nrow(sp$left_out) == 1L)
  # F5 (audit C6-V4b): the span check draws the cells of the data sets (keys obs / obs_sub): its statistics equal those of the cells in the stored data sets of the dry run
  dsd <- file.path(KN_OUT, "dry_v4_datasets", "abm_karst")
  if (dir.exists(dsd)) {
    chk_one <- function(design, depth) { x <- readRDS(file.path(dsd, sprintf("abm_karst__MG-J4-P2-s__S160501__lit4__%s.rds", design)))
      ids <- sapply(seq_along(x$days), function(i) { st <- kn_timepoint_stats(stats::setNames(x$counts[, i], rownames(x$counts))[x$counts[, i] > 0])
        r <- sim[sim$day == x$days[i] & sim$depth == depth, ]; nrow(r) == 1L && isTRUE(all.equal(unlist(r[, names(st)]), st, check.attributes = FALSE, tolerance = 0)) }); all(ids) }
    ok("span check (F5): the time points at T0 and T0 + I_2 at the three depths equal the statistics of the cells in the dry data sets T2-i2-d1, -d2, -d3 (the data sets' own draws)",
       chk_one("T2-i2-d1", 50) && chk_one("T2-i2-d2", 200) && chk_one("T2-i2-d3", 500))
  } else cat("SKIP the F5 comparison: no ", dsd, "\n", sep = "")
  ok("span check (F5): the keys are obs and obs_sub, not pilot_obs (a different draw from the pilot's)", !identical(kn_obs_depths(p$abm_karst$snapshots[["30"]], "x", 30, c(50, 200, 500))[[3]], {
       kn_set_seed("pilot_obs|x|30|500"); pop <- p$abm_karst$snapshots[["30"]]; f <- stats::rmultinom(1L, 500L, pop / sum(pop))[, 1L]; names(f) <- names(pop); f[f > 0][order(names(f[f > 0]))] }))
  ok("span check: ABM-alfak is refused (DESIGN 8.2 is made on ABM-Karst)", inherits(try(kn_span_production(pf[grepl("abm_alfak", pf)], c(5, 10, 15), c(50, 200, 500), cf), silent = TRUE), "try-error"))
} else cat("SKIP the dry-run tests: no ", dryp, "\n", sep = "")
cat(sprintf("\n%d tests pass\n", npass))
