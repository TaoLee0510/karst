# Tests of step C.4 (L2d, stage C, code B): the design tables, the population, data-set and truth tasks, the truth-only qualification.
# Ver2 of R/tests/test_kn_l2d_cpl_tasks.R (which is unchanged), fix round L2D_C.6afix of audit L2D_C.6a (changed lines carry `L2D_C.6afix`): the measure kernel is built once and loaded (finding 5), the founder fields (finding 4), the dataset mode without a card (finding 2), scratch under results_local/l2d_cpl_fix/, the other Ver2 file names.   # L2D_C.6afix
# design/D2d_COUPLING_r2.md 4.5, 11.2 to 11.5, 11.7, 12.1, 12.2, 15.3 to 15.6.
#
#   Rscript R/tests/test_kn_l2d_cpl_tasks_Ver2.R        (the patched library is built into results_local/l2d_cpl_dev/ on the first run and reused after)   # L2D_C.6afix
#
# Synthetic tables and calibration seeds (160001, 160002) only. The design tables of the study are NOT read by this file: the guard's lookup is pointed at synthetic tables
# (results_local/l2d_cpl_dev/design_tables, made by this file) through KN_CPL_DESIGN_DIR and the tables_dir argument. Every table with a `split` column that is read here is read through
# kn_split_guard_start(). No real data, no population or fit of the study, no HPC.
# Run it under the line's Mac R lock (mkdir results_local/l2d_mac_r_lock). Scratch: results_local/l2d_cpl_dev/ (removed after by the caller). Exit status 0 only if every check passes.
args <- commandArgs(FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args[grep("^--file=", args)])))
study <- normalizePath(file.path(here, "..", ".."))
Sys.setenv(KN_STUDY = study)
D <- file.path(study, "results_local", "l2d_cpl_fix", "tasks"); dir.create(D, showWarnings = FALSE, recursive = TRUE)   # L2D_C.6afix
targs <- commandArgs(trailingOnly = TRUE)
rscript <- file.path(R.home("bin"), "Rscript")
fails <- 0L
ok <- function(cond, msg) { cat(if (isTRUE(cond)) "PASS " else "FAIL ", msg, "\n", sep = ""); if (!isTRUE(cond)) fails <<- fails + 1L }
err_of <- function(expr) { e <- tryCatch({ expr; NULL }, error = function(e) e); if (is.null(e)) NULL else e }
refuses <- function(expr, pattern) { e <- err_of(expr); !is.null(e) && grepl(pattern, conditionMessage(e), fixed = TRUE) }
t_start <- proc.time()[["elapsed"]]
tick <- function(what) cat(sprintf("   [%5.0f s] %s\n", proc.time()[["elapsed"]] - t_start, what))

# ---- 0. the patched library, the synthetic design tables, the environment ----------------------------------------------------------------------
code_dir <- file.path(D, "lib_l2d_cpl_code"); lib_dir <- file.path(D, "lib_l2d_cpl_rvsim"); design_dir <- file.path(D, "design_tables"); out_dir <- file.path(D, "out")
dir.create(out_dir, showWarnings = FALSE)
if (!dir.exists(lib_dir)) {
  st <- system2(rscript, c(shQuote(file.path(study, "R", "kn_l2d_cpl_build_Ver2.R")), shQuote(code_dir), shQuote(lib_dir)), env = paste0("KN_STUDY=", study), stdout = FALSE, stderr = FALSE)   # L2D_C.6afix
  ok(identical(st, 0L), "code A's build script builds the patched code copy and library (folders named lib_l2d_cpl_code and lib_l2d_cpl_rvsim)")
}
meas_dir <- file.path(D, "lib_l2d_cpl_measure")   # L2D_C.6afix
if (!dir.exists(meas_dir)) {   # L2D_C.6afix
  st <- system2(rscript, c(shQuote(file.path(study, "R", "kn_l2d_cpl_build_Ver2.R")), "--measure", shQuote(meas_dir)), env = paste0("KN_STUDY=", study), stdout = FALSE, stderr = FALSE)   # L2D_C.6afix
  ok(identical(st, 0L) && file.exists(file.path(meas_dir, "BUILD.tsv")), "the build script's --measure mode builds the measure kernel once (finding 5)")   # L2D_C.6afix
}   # L2D_C.6afix
Sys.setenv(KN_OUT = out_dir, RVSIM_LIB = lib_dir, KN_CPL_CODE = code_dir, KN_CPL_DESIGN_DIR = design_dir, KN_CPL_MEASURE_LIB = meas_dir)   # L2D_C.6afix
sub_env <- c(paste0("KN_STUDY=", study), paste0("KN_OUT=", out_dir), paste0("RVSIM_LIB=", lib_dir), paste0("KN_CPL_CODE=", code_dir), paste0("KN_CPL_DESIGN_DIR=", design_dir), paste0("KN_CPL_MEASURE_LIB=", meas_dir),   # L2D_C.6afix
             paste0("KN_L2D_CPL_POPULATIONS=", file.path(out_dir, "populations")), paste0("KN_L2D_CPL_DATASETS=", file.path(out_dir, "datasets")),
             paste0("KN_L2D_CPL_TRUTH=", file.path(out_dir, "truths")), paste0("KN_L2D_CPL_QUAL=", file.path(out_dir, "qual")))
run <- function(script, ...) { o <- suppressWarnings(system2(rscript, c(shQuote(file.path(study, "R", script)), ...), env = sub_env, stdout = TRUE, stderr = TRUE)); attr(o, "status") <- if (is.null(attr(o, "status"))) 0L else attr(o, "status"); o }

source(file.path(study, "R", "kn_l2d_cpl_task_common_Ver2.R"))                     # the guard, the patched code and library, the simulators (as every task of stage C starts)   # L2D_C.6afix
source(file.path(study, "R", "kn_split_guard.R"))
source(file.path(study, "R", "kn_l2d_cpl_landscape.R"))
source(file.path(study, "R", "kn_l2d_cpl_tables_Ver2.R"))   # L2D_C.6afix
source(file.path(study, "R", "kn_run2_lib.R")); source(file.path(study, "R", "kn_run2_truth_lib.R")); source(file.path(study, "R", "kn_measures.R"))
source(file.path(study, "R", "kn_l2d_cpl_truth_task_Ver2.R")); source(file.path(study, "R", "kn_l2d_cpl_population_task_Ver2.R")); source(file.path(study, "R", "kn_l2d_cpl_dataset_task_Ver2.R"))   # L2D_C.6afix
source(file.path(study, "R", "kn_l2d_cpl_qualify_Ver2.R"))   # L2D_C.6afix
kn_l2d_cpl_load_kernel()

# synthetic design tables for the guard's lookup: two development and two sealed ids built on design-range seeds, a bias table; and the plain tables of the designs
mk_design <- function(dir, extra_sealed = NULL) {
  dir.create(dir, showWarnings = FALSE, recursive = TRUE)
  ls_ <- data.frame(landscape_id = c("MG-J3-P4-g__S165001", "MG-J3-P4-g__S165002", "G-w0p8__S165121", "MG-J3-P4-g__S165131", "SEALEDLS-x__S165900", extra_sealed),
                    split = c("development", "development", "development", "sealed", "sealed", rep("sealed", length(extra_sealed))), stringsAsFactors = FALSE)
  pops <- data.frame(population_id = c("abm_karst__MG-J3-P4-g__S165001__lit2", "abm_karst__MG-J3-P4-g__S165002__lit2", "abm_karst__MG-J3-P4-g__S165131__lit2", "abm_alfak__MG-J3-P4-g__S165001__lit2"),
                     generator = c("abm_karst", "abm_karst", "abm_karst", "abm_alfak"), landscape_id = c("MG-J3-P4-g__S165001", "MG-J3-P4-g__S165002", "MG-J3-P4-g__S165131", "MG-J3-P4-g__S165001"),
                     split = c("development", "development", "sealed", "development"), pop_seed = c(111L, 222L, 333L, 444L), stringsAsFactors = FALSE)
  dss <- data.frame(dataset_id = paste0(pops$population_id[1:3], "__T2-i1-d1"), population_id = pops$population_id[1:3], split = c("development", "development", "sealed"), stringsAsFactors = FALSE)
  kt_write_tsv(ls_, file.path(dir, "landscapes.tsv")); kt_write_tsv(pops, file.path(dir, "populations.tsv")); kt_write_tsv(dss, file.path(dir, "datasets.tsv"))
  kt_write_tsv(data.frame(bias_dataset_id = "b__1", split = "development", stringsAsFactors = FALSE), file.path(dir, "datasets_bias.tsv"))
  kt_write_tsv(kt_designs(list(I = c(11, 26, 70), D = c(65, 220, 640), mode = "G", second_source = NULL)), file.path(dir, "observation_designs.tsv"))
  kt_write_tsv(data.frame(day = c(30, 60), step = KT4$active_step), file.path(dir, KT4$active_file))
}
mk_design(design_dir)
design_b <- file.path(D, "design_tables_block_used"); mk_design(design_b, extra_sealed = "MG-J3-P4-g__S169010")
kn_split_guard_start(tables_dir = design_dir)

# ---- 1. ids, `group`, conditions (15.3, 15.6) ------------------------------------------------------------------------------------------------
cond <- kn_l2d_cpl_conditions()
ids <- cond$condition_id
ok(nrow(cond) == 11L && sum(cond$event) == 5L && sum(cond$level_id == "hng") == 1L && !cond$event[cond$level_id == "hng"], "11 conditions: five levels, the twin (event-free only), five levels with the event")
ok(all(is.na(km_group_of(ids))), "15.6 test 1: the study's km_group_of() returns NA for each of the 11 new condition ids (pinned: if it ever changes, G1 to G4 are read again)")
g <- kn_l2d_cpl_group(ids)
ok(identical(unname(g), c(rep("cpl", 5), "cpl-hng", rep("cpl-chr", 5))), "15.6 test 2: group is cpl for the 5 level ids, cpl-hng for the twin, cpl-chr for the 5 event ids")
ok(all(vapply(c("MG-J3-P4-g", "MD-J3P4g-chr-x2", "CPL-J3P4g-hng-chr-x2", "CPL-J3P4g-m0p25-chr-x1p3", "CPL-J3P4g-m0p26", "", "chr"), function(i) refuses(kn_l2d_cpl_group(i), "not a condition id of stage C"), NA)),
   "15.6 test 2: an id of the design and a malformed id stop the function")
ok(identical(unname(kn_cpl_landscape_id(ids[3], 169001L)), "CPL-J3P4g-m0p25__S169001") && !any(grepl("[.+, ]", c(ids, kn_cpl_landscape_id(ids[3], 169001L)))), "landscape id <condition>__S<seed>; no separator character of the guard in any id")
ok(identical(kn_l2d_cpl_population_id("abm_karst", "CPL-J3P4g-m0p25__S169001"), "abm_karst__CPL-J3P4g-m0p25__S169001__lit2") && identical(kn_l2d_cpl_population_id("abm_karst", "CPL-J3P4g-m0p25__S169001"), kt_population_id("abm_karst", "CPL-J3P4g-m0p25__S169001", "lit2")),
   "population id <generator>__<landscape id>__lit2")
ok(identical(kn_l2d_cpl_pop_seed(169001L, "abm_karst"), kt_pop_seed(169001L, "abm_karst", "lit2")) && length(unique(kn_l2d_cpl_pop_seed(169001:169004, "abm_karst"))) == 4L && kn_l2d_cpl_pop_seed(169001L, "abm_karst") != kn_l2d_cpl_pop_seed(169001L, "abm_alfak"),
   "population seed = kt_pop_seed(S, generator, lit2): the key pop|S|generator|lit2 holds no condition, so the levels of a base seed share it (4.5)")
ok(identical(kn_l2d_cpl_end_day(30), 180) && identical(kn_l2d_cpl_end_day(60), 210) && identical(kn_l2d_cpl_end_day(31), 180) && identical(kn_l2d_cpl_end_day(41), 210), "the end day is the first multiple of 30 at or after T0 + 140")
ok(KL2DC$rate_id == "lit2" && abs(kt_beta("lit2") - 4.9e-4) < 1e-15, "rate lit2 = 4.9e-4, no rate rule")

# ---- 2. the block, the seed check, the guard's count (12.1, 15.4) --------------------------------------------------------------------------------------
bs <- kn_l2d_cpl_block_seeds(41L)
ok(identical(bs$slots, 169001:169015) && identical(bs$reserves, 169031:169040) && bs$base == 169000L, "block 41: base seeds 169001 to 169015, reserves 169031 to 169040 (S = 165000 + 100 (block - 1) + replicate)")
ok(identical(bs$slots, KN_CPL$slots) && identical(bs$reserves, KN_CPL$reserves), "they are the seeds that code A's constants carry")
t_sc <- proc.time()[["elapsed"]]
ck <- kn_l2d_cpl_seed_check(c(bs$slots, bs$reserves), design_dir)
ok(nrow(ck$per_seed) == 25L && !any(ck$per_seed$hit) && length(ck$hit_seeds) == 0L, sprintf("the seed check of the 25 seeds of block 41 finds no hit (%.0f s; %d keys hashed)", proc.time()[["elapsed"]] - t_sc, ck$summary$value[ck$summary$check == "keys hashed"]))
ok(all(c("register_hist_landscape", "deciding_key_equals_design_building_seed", "duplicate_among_building_and_deciding_keys", "design_table_ids_on_seed") %in% ck$summary$check), "the check runs every comparison of design note 6.3: the register on two bases, the keys against old landscape seeds, duplicates, the design's keys")
ck_bad <- kn_l2d_cpl_seed_check(c(82001L, 165001L, 165131L, 169003L), design_dir)
ok(ck_bad$per_seed$hit[1L] && ck_bad$per_seed$register_hist_landscape[1L] == 1L, "power: a seed of the register (82001) is a hit of the register check")
ok(ck_bad$per_seed$hit[2L] && ck_bad$per_seed$in_design_blocks_1_to_28[2L] == 1L && ck_bad$per_seed$design_table_ids_on_seed[2L] > 0L, "power: a seed of the design range (165001) is a hit, by the block arithmetic and by the guard's count of ids")
ok(ck_bad$per_seed$hit[3L] && ck_bad$per_seed$design_table_ids_on_seed[3L] > 0L && !ck_bad$per_seed$hit[4L], "power: a seed that only a SEALED id names (165131) is a hit, and a free seed (169003) is not")
txt <- paste(capture.output(print(ck_bad$summary), print(ck_bad$per_seed), print(ck_bad$design)), collapse = "\n")
ok(!grepl("S165131|S165900|MG-J3", txt), "the check prints and returns counts only: no id of a design table, sealed or not")
ok(kn_l2d_cpl_design_count(c(165131L, 165900L), design_dir)$ids_on_these_seeds_sealed == 4L && kn_l2d_cpl_design_count(c(165131L), design_dir)$ids_on_these_seeds_development == 0L, "the guard's count tells the halves apart (sealed ids on the seeds are counted, not shown)")
ok(identical(kn_l2d_cpl_choose_block(41L, design_dir), 41L) && identical(kn_l2d_cpl_choose_block(41L, design_b), 42L), "the block is 41 when free; when an id of a design table is built on one of its 50 seeds the next free block upward is taken (42)")
ok(kn_l2d_cpl_choose_block(1L, design_dir) >= 29L, "blocks 1 to 28 (the design's) are never offered")
tick("seed check")

# ---- 3. the records and the tables on calibration seeds (small solves) ------------------------------------------------------------------------------
design <- kn_l2d_cpl_read_design(design_dir)
ok(all(design$I == c(11, 26, 70)) && all(design$D == c(65, 220, 640)) && nrow(design$des) == 9L && all(design$active == c(30L, 60L)), "the nine designs are those of observation_designs.tsv: intervals 11, 26, 70 by depths 65, 220, 640; active days 30, 60")
bad_des <- file.path(D, "design_tables_bad"); mk_design(bad_des); x <- utils::read.delim(file.path(bad_des, "observation_designs.tsv"), stringsAsFactors = FALSE); x$depth[x$depth == 220] <- 221
kt_write_tsv(x, file.path(bad_des, "observation_designs.tsv"))
ok(refuses(kn_l2d_cpl_read_design(bad_des), "not intervals 11, 26, 70"), "a design table with another depth stops the builder (the numbers of the note are checked, not copied)")
seeds <- c(160001L, 160002L)
records <- stats::setNames(lapply(seeds, kn_l2d_cpl_seed_records, n_solve = 400L), as.character(seeds))
sel <- list(final = seeds, alfak = seeds, block = 41L)
tabs <- kn_l2d_cpl_build_tables(records, sel, design, check_counts = FALSE)
ok(identical(sapply(tabs, nrow), c(landscapes = 22L, populations = 44L, record_days = 2L, datasets = 396L)), "two base seeds give 22 landscapes, 44 populations (ABM-alfak on slots 1 to 5), 396 data sets")
l <- tabs$landscapes; p <- tabs$populations; ds <- tabs$datasets
ok(all(c(l$split, p$split, ds$split, tabs$record_days$split) == "development") && all(grepl("^CPL-J3P4g-", c(l$landscape_id, p$landscape_id, ds$landscape_id, tabs$record_days$landscape_id))), "15.4 S2: split = development and a landscape_id of stage C on every row of every table")
ok(identical(l$group, kn_l2d_cpl_group(l$condition_id)) && !anyNA(c(l$group, p$group, ds$group)) && setequal(unique(l$group), c("cpl", "cpl-chr", "cpl-hng")), "group is G1's on every row, never NA")
ok(identical(l$stage[1:11], rep("timing", 11)) && all(l$stage[12:22] == "main") && identical(p$stage[1:22], rep("timing", 22)), "the timing unit (the slot-1 base seed: all conditions, both simulators) comes first")
ok(all(tapply(l$cpl_event[l$group == "cpl-chr"], l$base_seed[l$group == "cpl-chr"], function(v) length(unique(v))) == 1L) && all(l$cpl_event[l$group != "cpl-chr"] == "none"), "pairing 4.5: the event (chromosome, direction) is the same at every level of a base seed; event-free rows say none")
ok(all(tapply(l$t0, l$base_seed, function(v) length(unique(v))) == 1L) && all(tapply(p$pop_seed, paste(p$base_seed, p$generator), function(v) length(unique(v))) == 1L), "pairing 4.5: T0 and the population seed are shared by every level of a base seed (per generator)")
ok(identical(l$t0[l$base_seed == 160001L][1L], kt_t0(160001L, c(30L, 60L), KT$t0_all)), "T0 is the study's rule (kt_t0, key t0|S, active days 30 and 60)")
str_l <- l[l$cpl_level_id == "str" & l$group == "cpl", ]
ok(all(abs(str_l$cpl_level - stats::median(str_l$cpl_axis)) < 1e-15) && all(is.na(l$cpl_level[l$cpl_level_id == "hng"])) && all(is.na(l$cpl_axis[l$cpl_level_id == "hng"])), "14.1: the level value of `str` is the median of the landscapes' measured cpl; the twin has none")
ok(all(!is.na(l$cpl_phi)) && is.character(l$cpl_phi) && all(grepl("^-?0x", l$cpl_phi)) && all(grepl("^-?0x", l$cpl_tau)) && all(grepl("^-?0x", l$cpl_cb)), "phi, tau and c_B are stored as hexadecimal text")
rd <- tabs$record_days
ok(all(vapply(seq_len(nrow(ds)), function(i) { r <- as.numeric(strsplit(rd$record_days[rd$days_id == ds$days_id[i]], ";")[[1L]]); all(c(kt_num(ds$train_days[i]), kt_num(ds$target_days[i])) %in% r) }, NA)) &&
   all(rd$end_day %% 30 == 0) && all(vapply(seq_len(nrow(rd)), function(i) max(as.numeric(strsplit(rd$record_days[i], ";")[[1L]])) == rd$end_day[i], NA)), "every data-set day is a record day; every population runs to a multiple of 30 that is its last record day")
ok(all(vapply(split(ds, ds$population_id), function(d) nrow(d) == 9L && setequal(d$design_id, design$des$design_id), NA)), "nine two-time-point designs on every population")
ok(all(ds$dataset_id == paste0(ds$population_id, "__", ds$design_id)) && !anyDuplicated(ds$dataset_id) && !anyDuplicated(p$population_id), "data-set id = <population id>__<design id>; ids are unique")
ok(!any(p$population_id %in% c("abm_karst__MG-J3-P4-g__S165001__lit2")) && all(kn_run2_id_ok(c(l$landscape_id, p$population_id, ds$dataset_id))) && !kn_run2_id_ok("a/b"), "every id is a plain id of the runner (no path character), and none is an id of the (synthetic) design tables")
# the checks stop on a change (the tabs are fine until they are changed)
chk <- function(tb, ...) refuses(kn_l2d_cpl_check(tb, check_counts = FALSE, path_check = FALSE, ...), "")
t1 <- tabs; t1$landscapes$group[3] <- "cpl-chr"; ok(chk(t1), "the check stops on a group that is not G1's")
t1 <- tabs; t1$populations$split[2] <- "sealed"; ok(chk(t1), "the check stops on a row that is not development")
t1 <- tabs; t1$populations$pop_seed[2] <- t1$populations$pop_seed[2] + 1L; ok(chk(t1), "the check stops on a population seed that is not the seed of its key")
t1 <- tabs; t1$datasets$landscape_id[5] <- "MG-J3-P4-g__S165001"; ok(chk(t1), "the check stops on a landscape id that is not of stage C")
t1 <- tabs; t1$populations$population_id[4] <- sub("lit2", "lit3", t1$populations$population_id[4]); ok(chk(t1), "the check stops on a population id that is not <generator>__<landscape id>__lit2")
t1 <- tabs; t1$landscapes$cpl_event[t1$landscapes$condition_id == "CPL-J3P4g-m0p25-chr-x2"][1] <- "c1:+1"; ok(chk(t1), "the check stops on an event that differs between the levels of a base seed")
t1 <- tabs; t1$landscapes$cpl_founder_dead_share[4] <- 0.6; ok(chk(t1), "the check stops on a founder rule failure (4.7)")
dp <- data.frame(generator = "abm_karst", pop_seed = tabs$populations$pop_seed[1], stringsAsFactors = FALSE)
ok(refuses(kn_l2d_cpl_check(tabs, check_counts = FALSE, path_check = FALSE, design_pops = dp), "equals a development seed"), "the check stops on a new population seed that equals a development seed of populations.tsv")
ok(refuses(kn_l2d_cpl_check(tabs, upto = "main", path_check = FALSE), "differ from note 12.2"), "the counts of note 12.2 are checked (22/44/396 are not 165/220/1,980)")
ok(isTRUE(kn_l2d_cpl_check(tabs, check_counts = FALSE, path_check = TRUE)), "every id passes kn_assert_dev_path in the file-name forms in use (population, data set, truth, nodes, run records)")
sealed_l <- "MG-J3-P4-g__S165131"
ok(inherits(err_of(kn_assert_dev_path(paste0("abm_karst__", sealed_l, "__lit2.rds"))), "kn_sealed_split_read"), "15.4: an id of the new form built on a sealed landscape of the (synthetic) design is refused as a file name (class only; no id printed)")
bad_rows <- data.frame(task = 1L, landscape_id = sealed_l, split = "development", stringsAsFactors = FALSE); tf <- file.path(D, "bad_rows.tsv"); kt_write_tsv(bad_rows, tf)
ok(inherits(err_of(kn_split_guard_start(tf, tables_dir = design_dir)), "error"), "15.4: a row labelled development that names a sealed landscape is refused by kn_split_guard_start")
tick("tables")

# round trip through the guard
wdir <- file.path(D, "tables_small")
man <- kn_l2d_cpl_write(tabs, wdir, "main", extra = list(), design_dir = design_dir)
back <- lapply(c(landscapes = "l2d_cpl_landscapes.tsv", populations = "l2d_cpl_populations.tsv", record_days = "l2d_cpl_record_days.tsv", datasets = "l2d_cpl_datasets.tsv"),
               function(f) kn_split_guard_start(file.path(wdir, f), tables_dir = design_dir))
ok(all(vapply(names(back), function(nm) nrow(back[[nm]]) == nrow(tabs[[nm]]) && identical(as.character(back[[nm]]$landscape_id), as.character(tabs[[nm]]$landscape_id)), NA)), "the four tables are written and read back through kn_split_guard_start (rows and ids)")
ok(all(man$sha256 == vapply(file.path(wdir, man$table), digest::digest, "", algo = "sha256", file = TRUE)) && !("split" %in% names(man)) && file.exists(file.path(wdir, "observation_designs.tsv")), "the manifest holds the sha256 of every table and of the copied design table, and no `split` column")
ok(identical(as.character(back$landscapes$cpl_phi), as.character(back$landscapes$cpl_phi)) && all(kn_cpl_unhex(back$landscapes$cpl_phi) == kn_cpl_unhex(tabs$landscapes$cpl_phi)) && all(kn_cpl_unhex(back$landscapes$cpl_tau) == kn_cpl_unhex(tabs$landscapes$cpl_tau)), "phi and tau come back exactly from the table (hexadecimal text)")
tick("write and read back")

# ---- 4. a landscape from its row is the landscape the constructor made (15.2, 4.4) -------------------------------------------------------------------------
Xt <- kn_cpl_region(2000L, 16L, "cpl|test|fromrow")
all_same <- TRUE; tab_same <- TRUE
for (lv in list(-0.5, -0.25, 0, 0.25, "str", "hng")) {
  x_ct <- if (is.numeric(lv)) kn_cpl_landscape(160001L, lv, n_solve = 400L) else kn_cpl_landscape(160001L, lv, n_solve = 400L)
  id <- if (is.numeric(lv)) kn_cpl_level_id(lv) else lv
  r <- back$landscapes[back$landscapes$base_seed == 160001L & back$landscapes$cpl_level_id == id & back$landscapes$group != "cpl-chr", ]
  x_row <- kn_l2d_cpl_landscape_from_row(r)
  tab_same <- tab_same && identical(x_row$cpl_table, x_ct$cpl_table) && identical(x_row$table_sha256, x_ct$table_sha256)
  all_same <- all_same && identical(rv_fitness(x_row, Xt, 0L), rv_fitness(x_ct, Xt, 0L)) && identical(rv_fitness(x_row, Xt, 1L), rv_fitness(x_ct, Xt, 1L)) && identical(rv_landscape_parts(x_row, Xt, 0L), rv_landscape_parts(x_ct, Xt, 0L))
}
ok(tab_same, "the layer's table rebuilt from the stored phi, tau and c_B equals the constructor's bit for bit, for the four levels, `str` and the twin")
ok(all_same, "its fitness (both GRF styles) and its parts are identical() to the constructor's landscape on 2,000 karyotypes of Omega_16")
r_ev <- back$landscapes[back$landscapes$base_seed == 160001L & back$landscapes$condition_id == "CPL-J3P4g-m0p25-chr-x2", ]
x_ev <- kn_l2d_cpl_landscape_from_row(r_ev); x_ct <- kn_cpl_landscape(160001L, -0.25, n_solve = 400L); d_ct <- kn_cpl_driver(x_ct, 160001L)
ok(identical(x_ev$family, "V") && identical(x_ev$cpl_event, d_ct$cpl_event) && identical(rv_fitness(x_ev, Xt, 0L), rv_fitness(d_ct, Xt, 0L)), "a condition with the event: the study's driver layer on the rebuilt landscape equals the constructor's (same event, same fitness)")
r_bad <- r_ev; r_bad$cpl_event <- "c1:+1"; ok(refuses(kn_l2d_cpl_landscape_from_row(r_bad), "the row says c1:+1"), "an event text that is not the driver's stops the rebuild")
r_bad <- r_ev; r_bad$cpl_phi <- sprintf("%a", kn_cpl_unhex(r_bad$cpl_phi) + 1e-9); ok(refuses(kn_l2d_cpl_landscape_from_row(r_bad), "table_sha256"), "a phi changed by 1e-9 stops the rebuild (the table's sha256 is not the stored one)")
r_bad <- r_ev; r_bad$cpl_cb <- sprintf("%a", 0.5); ok(refuses(kn_l2d_cpl_landscape_from_row(r_bad), "c_B"), "a c_B that is not sqrt(1 - share) stops the rebuild")
tick("from row")

# ---- 5. the whole build with stand-ins for the solves: replacement, the cap, the tables at full size (12.1, 12.2) -----------------------------------------------
rec_of <- function(S, share, n_solve) records[[as.character(seeds[(S %% 2L) + 1L])]]
ev_ok <- function(fail) function(S, share, n_solve) list(S = S, pass = !(S %in% fail), reasons = if (S %in% fail) "unreachable" else character(0), bg_cpl = -0.5)
w1 <- file.path(D, "tables_full")
res <- kn_l2d_cpl_run(w1, evaluate = ev_ok(169002L), records_of = rec_of, design_dir = design_dir, path_check = FALSE)
selt <- kn_split_guard_start(file.path(w1, "l2d_cpl_landscapes.tsv"), tables_dir = design_dir)
ok(is.data.frame(res) && identical(sort(unique(selt$base_seed)), sort(c(169001L, 169031L, 169003:169015))), "a truth-only failure of the seed in slot 2 (169002) takes the first reserve (169031), which keeps the slot; the other slots keep their seeds")
ok(identical(selt$base_seed[selt$condition_id == "CPL-J3P4g-m0p25" & selt$slot == 2L], 169031L) && all(selt$alfak == (selt$slot <= 5L)), "slot 2 is occupied by 169031 and ABM-alfak runs the occupants of slots 1 to 5")
mt <- utils::read.delim(file.path(w1, "l2d_cpl_manifest.tsv"), stringsAsFactors = FALSE)
ok(all(mt$rows[match(c("l2d_cpl_landscapes.tsv", "l2d_cpl_populations.tsv", "l2d_cpl_record_days.tsv", "l2d_cpl_datasets.tsv"), mt$table)] == c(165L, 220L, 15L, 1980L)), "the counts of 12.2 hold: 165 landscapes, 220 populations, 15 base seeds, 1,980 data sets and truth objects")
sel_t <- utils::read.delim(file.path(w1, "l2d_cpl_selection.tsv"), stringsAsFactors = FALSE); sc_t <- utils::read.delim(file.path(w1, "l2d_cpl_seed_check.tsv"), stringsAsFactors = FALSE)
ok(nrow(sel_t) == 16L && sel_t$kind[sel_t$seed == 169002L] == "truth" && nrow(sc_t) == 25L && !any(sc_t$hit) && all(c("slot", "reserve") %in% sc_t$in_use), "the selection and the seed-check tables are written (16 seeds tried; the failed seed with its reason; 25 seeds checked)")
ok(refuses(kn_l2d_cpl_run(file.path(D, "tables_stop"), evaluate = ev_ok(169001:169004), records_of = rec_of, design_dir = design_dir, path_check = FALSE), "STOP S-C2") && file.exists(file.path(D, "tables_stop", "l2d_cpl_selection.tsv")) && !file.exists(file.path(D, "tables_stop", "l2d_cpl_populations.tsv")),
   "four slots lost for a truth-only reason: stop S-C2 before any population table is written; the selection table is written")
# a seed-check hit is replaced and does not count towards the cap; truth-only failures up to three are allowed
orig_sc <- kn_l2d_cpl_seed_check
kn_l2d_cpl_seed_check <- function(seeds, tables_dir = NULL, verbose = FALSE) { r <- orig_sc(seeds, tables_dir); r$per_seed$hit[r$per_seed$base_seed == 169003L] <- TRUE; r$hit_seeds <- seeds[r$per_seed$hit]; r }
w2 <- file.path(D, "tables_hit")
res2 <- kn_l2d_cpl_run(w2, evaluate = ev_ok(c(169002L, 169004L, 169005L)), records_of = rec_of, design_dir = design_dir, path_check = FALSE)
kn_l2d_cpl_seed_check <- orig_sc
sel_h <- utils::read.delim(file.path(w2, "l2d_cpl_selection.tsv"), stringsAsFactors = FALSE)
l_h <- kn_split_guard_start(file.path(w2, "l2d_cpl_landscapes.tsv"), tables_dir = design_dir)
ok(is.data.frame(res2) && identical(sort(unique(l_h$base_seed[l_h$condition_id == "CPL-J3P4g-m0p25"])), sort(c(169001L, 169031:169034, 169006:169015))), "a seed-check hit (169003) and three truth-only failures (169002, 169004, 169005) take the reserves 169031 to 169034 in ascending order; the hit does not count towards the cap (3 allowed)")
ok(identical(sel_h$kind[sel_h$seed == 169003L], "seed_check") && identical(l_h$base_seed[l_h$condition_id == "CPL-J3P4g-m0p25" & l_h$slot %in% 2:5], c(169031L, 169032L, 169033L, 169034L)), "each reserve keeps the slot of the seed it replaces (slots 2 to 5)")
# a used block is skipped
w3 <- file.path(D, "tables_block42")
res3 <- kn_l2d_cpl_run(w3, evaluate = ev_ok(integer(0)), records_of = rec_of, design_dir = design_b, path_check = FALSE)
l_3 <- kn_split_guard_start(file.path(w3, "l2d_cpl_landscapes.tsv"), tables_dir = design_b)
ok(is.data.frame(res3) && identical(sort(unique(l_3$base_seed)), 169101:169115), "a used block is skipped: when an id of a design table is built on a seed of block 41, the build runs on block 42 (169101 to 169115)")
w4 <- file.path(D, "tables_seeds"); r4 <- kn_l2d_cpl_run(w4, seeds_only = TRUE, design_dir = design_dir)
ok(file.exists(file.path(w4, "l2d_cpl_seed_check.tsv")) && !file.exists(file.path(w4, "l2d_cpl_landscapes.tsv")) && is.list(r4) && !any(r4$check$per_seed$hit), "--seeds-only writes the seed-check table of the 25 seeds and no other table")
tick("full-size tables with stand-ins")

# ---- 6. the tasks, as scripts (15.5) ------------------------------------------------------------------------------------------------------------------------
tdir <- file.path(D, "tables_small")       # the two-seed tables of section 3; the real flow runs them
pt <- kn_split_guard_start(file.path(tdir, "l2d_cpl_populations.tsv"), tables_dir = design_dir)
pick <- function(cond_id, gen, seed = 160001L) pt$task[pt$condition_id == cond_id & pt$generator == gen & pt$base_seed == seed]
tasks <- c(free = pick("CPL-J3P4g-m0p25", "abm_karst"), event = pick("CPL-J3P4g-m0p25-chr-x2", "abm_karst"), twin = pick("CPL-J3P4g-hng", "abm_alfak"))
for (nm in names(tasks)) {
  o <- run("kn_l2d_cpl_population_task_Ver2.R", shQuote(file.path(tdir, "l2d_cpl_populations.tsv")), tasks[[nm]])   # L2D_C.6afix
  ok(attr(o, "status") == 0L && any(grepl("^abm_", o)), sprintf("population task (%s): runs, exit %d: %s", nm, attr(o, "status"), if (attr(o, "status") != 0L) paste(utils::tail(o, 3), collapse = " | ") else substr(utils::tail(o, 1), 1, 90)))
}
o <- run("kn_l2d_cpl_population_task_Ver2.R", shQuote(file.path(tdir, "l2d_cpl_populations.tsv")), tasks[["free"]])   # L2D_C.6afix
ok(attr(o, "status") == 0L && any(grepl("EXISTS", o)), "a second run of a finished task is not rerun (the record matches)")
prow <- pt[pt$task == tasks[["free"]], ]
pf <- file.path(out_dir, "populations", prow$generator, paste0(prow$population_id, ".rds")); pop <- readRDS(pf)
ok(file.exists(paste0(pf, ".run.tsv")) && identical(pop$row$population_id, prow$population_id) && identical(pop$group, "cpl") && pop$cpl_level_id == "m0p25" && identical(pop$landscape$family, "C"), "the population file holds its row, the landscape of family C, the group, the level; its run record is complete")
ok(identical(pop$settings$seed, as.integer(prow$pop_seed)) && is.null(pop$settings$beta_chr) && abs(pop$settings$beta - 4.9e-4) < 1e-15 && max(as.numeric(names(pop$snapshots))) == prow$end_day, "the simulator ran with the population's seed, beta 4.9e-4, no per-chromosome rates, to the end day")
ok(!anyNA(pop$timeline$dominant_components[pop$timeline$cells > 0 & pop$timeline$n_ge1pct > 0]), "the statistics per record day read the dominant component of the inner mixture (family C)")
# the same population again through the library functions: identical snapshots (the simulator's stream is the seed's)
lr <- back$landscapes[back$landscapes$landscape_id == prow$landscape_id, ]
run2 <- rv_sim_run(prow$generator, kn_l2d_cpl_landscape_from_row(lr), stats::setNames(5e4, paste(rep(2L, 22), collapse = ".")), beta = prow$beta, seed = prow$pop_seed, record_days = pop$record_days, passages_until = 0, end_day = max(pop$record_days))
ok(identical(run2$snapshots, pop$snapshots), "the stored population is reproduced identically by the library call (landscape from its row, the row's seed)")
pev <- readRDS(file.path(out_dir, "populations", "abm_karst", paste0(pt$population_id[pt$task == tasks[["event"]]], ".rds")))
ok(identical(pev$landscape$family, "V") && pev$cpl_event != "none" && identical(pev$cpl_event, pop$cpl_event) == FALSE && pev$group == "cpl-chr", "the population with the event runs on the driver layer over the family-C landscape")
# refusals of the task
bad_t <- pt[pt$task == tasks[["free"]], ]; bad_t$pop_seed <- bad_t$pop_seed + 1L; bt <- file.path(tdir, "bad_populations_row.tsv")
ok(refuses(kn_l2d_cpl_pop_row(bad_t), "population seed"), "the task refuses a row whose seed is not the seed of its key")
bad_t <- pt[pt$task == tasks[["free"]], ]; bad_t$beta <- 5e-5; ok(refuses(kn_l2d_cpl_pop_row(bad_t), "beta"), "the task refuses a row whose beta is not lit2's")
bad_t <- pt[pt$task == tasks[["free"]], ]; bad_t$group <- "chr"; ok(refuses(kn_l2d_cpl_pop_row(bad_t), "group"), "the task refuses a row whose group is not G1's")
tick("population tasks")

dt <- kn_split_guard_start(file.path(tdir, "l2d_cpl_datasets.tsv"), tables_dir = design_dir)
dpick <- function(cond_id, gen, design, seed = 160001L) dt$dataset_task[dt$condition_id == cond_id & dt$generator == gen & dt$design_id == design & dt$base_seed == seed]
dtasks <- c(free_a = dpick("CPL-J3P4g-m0p25", "abm_karst", "T2-i2-d2"), free_b = dpick("CPL-J3P4g-m0p25", "abm_karst", "T2-i1-d1"), event = dpick("CPL-J3P4g-m0p25-chr-x2", "abm_karst", "T2-i2-d2"), twin = dpick("CPL-J3P4g-hng", "abm_alfak", "T2-i2-d2"))
for (nm in names(dtasks)) {
  o <- run("kn_l2d_cpl_dataset_task_Ver2.R", shQuote(file.path(tdir, "l2d_cpl_datasets.tsv")), dtasks[[nm]])   # L2D_C.6afix
  ok(attr(o, "status") == 0L && any(grepl("time points", o)), sprintf("data-set task (%s): runs, exit %d: %s", nm, attr(o, "status"), if (attr(o, "status") != 0L) paste(utils::tail(o, 3), collapse = " | ") else substr(utils::tail(o, 1), 1, 100)))
}
drow <- dt[dt$dataset_task == dtasks[["free_a"]], ]
dsf <- file.path(out_dir, "datasets", drow$generator, paste0(drow$dataset_id, ".rds")); dso <- readRDS(dsf)
ok(identical(dso$dataset_id, drow$dataset_id) && ncol(dso$counts) == 2L && identical(dso$days, kt_num(drow$train_days)) && dso$group == "cpl" && dso$cpl_level_id == "m0p25" && dso$landscape_id == drow$landscape_id, "the data set holds two time points on the row's days, its group, level and landscape id")
ok(max(colSums(dso$counts)) <= drow$depth && all(colSums(dso$counts) == drow$depth), "two time points at the design's depth")
ok(is.character(dso$reasons) && is.logical(dso$scored_fit) && "first_invalid_day" %in% names(dso), "the data set keeps its reasons, its scored flag and the population's first truth-invalid day")
tick("data-set tasks")

for (nm in names(dtasks)) {
  o <- run("kn_l2d_cpl_truth_task_Ver2.R", shQuote(file.path(tdir, "l2d_cpl_datasets.tsv")), dtasks[[nm]])   # L2D_C.6afix
  ok(attr(o, "status") == 0L && any(grepl("ok in", o)), sprintf("truth task (%s): runs, exit %d: %s", nm, attr(o, "status"), if (attr(o, "status") != 0L) paste(utils::tail(o, 3), collapse = " | ") else substr(utils::tail(o, 1), 1, 100)))
}
tf <- file.path(out_dir, "truths", drow$generator, paste0(drow$dataset_id, "__truth.rds")); tr <- readRDS(tf)$truth
ok(file.exists(paste0(tf, ".run.tsv")) && file.exists(file.path(out_dir, "truths", drow$generator, paste0(drow$dataset_id, "__nodes.tsv"))), "the truth object, its run record and its node file exist")
ok(identical(tr$group, "cpl") && identical(tr$group_source, "kn_l2d_cpl_group") && !is.na(tr$group) && is.na(km_group_of(tr$condition_id)), "15.6 test 3: the truth object's group is G1's (cpl), never NA, though the study's function gives NA")
ev_tr <- readRDS(file.path(out_dir, "truths", "abm_karst", paste0(dt$dataset_id[dt$dataset_task == dtasks[["event"]]], "__truth.rds")))$truth
tw_tr <- readRDS(file.path(out_dir, "truths", "abm_alfak", paste0(dt$dataset_id[dt$dataset_task == dtasks[["twin"]]], "__truth.rds")))$truth
ok(identical(ev_tr$group, "cpl-chr") && identical(tw_tr$group, "cpl-hng") && ev_tr$cpl_event != "none" && tw_tr$cpl_family == "fam-H", "the truth objects of the condition with the event and of the twin carry cpl-chr and cpl-hng, the event, the family")
nd <- tr$nodes
ok(all(c("layer", "mixture", "dominant", "fitness", "rate", "multiplier") %in% names(nd)) && !anyNA(nd$layer) && !anyNA(nd$dominant) && !is.null(tr$component_class), "the node table gains `layer` and `mixture`; `dominant` and `component_class` are the inner mixture's (15.3)")
v <- !is.na(nd$fitness)
ok(isTRUE(all.equal(nd$fitness[v], (nd$layer + nd$mixture)[v] * nd$multiplier[v], tolerance = 1e-12)) && all(nd$multiplier == 1), "fitness = (layer + mixture) x multiplier on every viable node; the event-free truth has multiplier 1")
ok(ev_tr$n_partners > 0L && any(ev_tr$nodes$multiplier != 1) && all(ev_tr$nodes$multiplier %in% c(1, 2)), "the condition with the event has event partners and nodes with the multiplier 2 (the chromosome event), no other multiplier")
ok(all(c("cpl_family", "cpl_level_id", "cpl_level", "cpl_share", "cpl_measured", "cpl_event", "landscape_id", "table_sha256") %in% names(tr)) && abs(tr$cpl_share - 0.6) < 1e-15 && !is.na(tr$cpl_measured), "the truth object carries the fields of 15.3")
ok(tr$truth_valid == isTRUE(dso$scored_fit) && identical(tr$dataset_id, drow$dataset_id), "the truth object is the data set's")
ok(tryCatch({ km_check_truth(tr); TRUE }, error = function(e) FALSE) && is.finite(tr$summary$theta), "km_check_truth() passes on it and its summary is made (edges, large edges)")
ok(refuses(kn_l2d_cpl_truth_build(dso, pop, transform(drow, group = "chr")), "group"), "the truth task stops on a data-set row whose group is not G1's")
# a second run of a finished truth task is skipped
o <- run("kn_l2d_cpl_truth_task_Ver2.R", shQuote(file.path(tdir, "l2d_cpl_datasets.tsv")), dtasks[["free_a"]]); ok(attr(o, "status") == 0L && any(grepl("EXISTS", o)), "a second run of a finished truth task is skipped (the record verifies)")   # L2D_C.6afix
# finding 7 (audit L2D_C.6a): dominant, component_class and patches_crossed of a family-C truth object equal what the study's own truth function gives for the inner mixture as a family-M landscape on the same population and nodes   # L2D_C.6afix
pin <- function(nm) {   # L2D_C.6afix
  r <- dt[dt$dataset_task == dtasks[[nm]], ]   # L2D_C.6afix
  ds_ <- readRDS(file.path(out_dir, "datasets", r$generator, paste0(r$dataset_id, ".rds")))   # L2D_C.6afix
  pop_ <- readRDS(file.path(out_dir, "populations", r$generator, paste0(r$population_id, ".rds")))   # L2D_C.6afix
  tr_c <- readRDS(file.path(out_dir, "truths", r$generator, paste0(r$dataset_id, "__truth.rds")))$truth   # L2D_C.6afix
  pop_m <- pop_; pop_m$landscape <- kn_l2d_cpl_inner_mixture(pop_$landscape)   # L2D_C.6afix
  tr_m <- kn_run2_truth_object(ds_, pop_m, r)    # the study's truth function, unchanged, on the inner mixture as a family-M landscape   # L2D_C.6afix
  i <- match(tr_m$nodes$karyotype, tr_c$nodes$karyotype)   # L2D_C.6afix
  c(family = identical(pop_m$landscape$family, "M"), nodes = !anyNA(i), dominant = !anyNA(i) && identical(as.integer(tr_c$nodes$dominant[i]), as.integer(tr_m$nodes$dominant)) && !anyNA(tr_m$nodes$dominant),   # L2D_C.6afix
    class = !is.null(tr_m$component_class) && identical(tr_c$component_class, tr_m$component_class), patches = !is.na(tr_m$patches_crossed) && identical(tr_c$patches_crossed, tr_m$patches_crossed), n = length(i))   # L2D_C.6afix
}   # L2D_C.6afix
for (nm in c("free_a", "event", "twin")) { pn <- pin(nm); ok(all(pn[1:5] == 1), sprintf("finding 7: (%s) dominant, component_class and patches_crossed equal the study's truth function on the inner mixture as a family-M landscape (%d nodes)", nm, pn[["n"]])) }   # L2D_C.6afix
tick("truth tasks")

# ---- 7. the qualification (11.2 to 11.5, 11.7) -----------------------------------------------------------------------------------------------------------------
small <- list(M = 20L, radii = 2L)
q_rows <- lapply(list(c("CPL-J3P4g-m0p25", 1), c("CPL-J3P4g-m0p50", 1), c("CPL-J3P4g-str", 1), c("CPL-J3P4g-hng", 1), c("CPL-J3P4g-m0p25-chr-x2", 1)), function(z) back$landscapes[back$landscapes$condition_id == z[1L] & back$landscapes$base_seed == 160001L, ])
q <- lapply(q_rows, kn_l2d_cpl_qualify_landscape, n_qual = 400L, own = TRUE, own_args = small)
ok(all(abs(vapply(q[1:2], function(z) z$cpl_indep - z$set_level, 1)) < 0.06), "11.2: the coupling of a solved level on an independent sample is near its set level (400 karyotypes here: the production tolerance 0.03 is at 4,000)")
ok(!is.null(q[[1]]$coupling_check) && all(c("a_stored", "a_set", "b", "c") %in% q[[1]]$coupling_check$part) && is.null(q[[3]]$coupling_check) && is.null(q[[4]]$coupling_check) && is.null(q[[5]]$coupling_check), "11.2 gates exist for the solved levels without the event; `str`, the twin and the event condition are reported, not gated")
ok(abs(q[[1]]$coupling_check$diff[q[[1]]$coupling_check$part == "a_stored"]) < 1e-9, "11.2 (a): the measure recomputed by the compiled evaluator equals the constructor's stored value to 1e-9")
ok(all(abs(vapply(q[1:3], function(z) z$share_solve, 1) - 0.6) < 1e-9) && all(abs(vapply(q[1:3], function(z) z$share_indep, 1) - 0.6) < 0.06), "11.4: the layer's share equals 0.6 on the solve sample (the code, to 1e-9) and is near it on an independent sample")
ok(is.finite(q[[1]]$step_sd_region) && is.finite(q[[1]]$step_sd_founder) && q[[1]]$step_sd_region > 0, "11.3: the one-step SD of fitness over the region and at the founder")
ok(is.finite(q[[1]]$additive_share_near) && q[[1]]$additive_share_near > 0.3 && q[[1]]$additive_share_near < 1 && is.finite(q[[1]]$pi_add_near), sprintf("7: the additive share near the founder %.2f (the note's family: about 0.7) and pi_add are reported", q[[1]]$additive_share_near))
ok(is.finite(q[[3]]$pi_add_near) && q[[3]]$pi_add_near > 0.3, sprintf("7: pi_add of the straight-line level `str` is high (%.2f; the note: about 0.8)", q[[3]]$pi_add_near))
ok(q[[1]]$max_fitness < 10 && all(vapply(q, function(z) is.finite(z$founder_dead_share), NA)), "11.5: the largest fitness is below 10 per day and the founder rule's share is recorded")
ok(all(vapply(q, function(z) all(is.finite(c(z$founder_dead_share_stored, z$founder_dead_share_C, z$founder_dead_share_V))) && abs(z$founder_dead_share_C - z$founder_dead_share_stored) <= 1e-12 && z$founder_dead_share == max(z$founder_dead_share_C, z$founder_dead_share_V), NA)), "11.5 (finding 4): the founder share is recomputed on the rebuilt family-C object and on the V object, equals the stored value, and the gate value is the larger of the two")   # L2D_C.6afix
dr <- q_rows[[1]]; dr$cpl_founder_dead_share <- 0.9; qd <- kn_l2d_cpl_qualify_landscape(dr, n_qual = 400L, own = FALSE)   # L2D_C.6afix
ok(abs(qd$founder_dead_share_stored - 0.9) < 1e-12 && qd$founder_dead_share_C == q[[1]]$founder_dead_share_C && qd$founder_dead_share == q[[1]]$founder_dead_share && qd$founder_dead_share < 0.5, "11.5 (finding 4): a row that carries a wrong stored founder share (0.9) does not move the gate value: it is the recomputed one, and the stored one is reported beside it")   # L2D_C.6afix
ok(is.finite(q[[5]]$founder_dead_share_V) && identical(q[[5]]$founder_dead_share, max(q[[5]]$founder_dead_share_C, q[[5]]$founder_dead_share_V)), "11.5 (finding 4): for the condition with the event the founder share is recomputed on the V object too, and the gate acts on the larger value")   # L2D_C.6afix
ok(!is.null(q[[1]]$own) && nrow(q[[1]]$own) == 2L && all(c("effect_sd", "share_f_le0_1", "viable_1") %in% names(q[[1]]$own)) || all(c("effect_sd", "vb_r2") %in% names(q[[1]]$own)), "11.5: the study's own measures (landscape definition 9) are computed for both generators on the family-C landscape")
ok(identical(q[[5]]$cpl_event, q_rows[[5]]$cpl_event) && q[[5]]$cpl_event != "none", "the condition with the event is qualified on the landscape with the driver layer")
qrow <- do.call(rbind, lapply(q, kn_l2d_cpl_qual_row))
ok(nrow(qrow) == 5L && all(c("diff_a_stored", "diff_b", "pass_c", "share_indep", "step_sd_region") %in% names(qrow)), "one scalar row per landscape for the summary")
# gates on fabricated rows (every gate passes, then each is broken in turn)
fab <- function() {
  lv <- c("m0p50", "m0p25", "p0p00", "p0p25", "str"); b <- rep(c(1L, 2L, 3L), each = 5L)
  d <- data.frame(landscape_id = paste0(rep(lv, 3L), "_", b), base_seed = b, group = ifelse(rep(lv, 3L) == "str", "cpl", "cpl"), cpl_level_id = rep(lv, 3L), cpl_event = "none", cpl_family = "fam-S",
                  step_sd_region = 0.1, step_sd_founder = 0.1, share_indep = 0.6, share_target = 0.6, share_solve = 0.6, founder_dead_share = 0.1, max_fitness = 3, stringsAsFactors = FALSE)
  for (p in c("a_stored", "a_set", "b", "c")) { d[[paste0("diff_", p)]] <- 0; d[[paste0("pass_", p)]] <- TRUE }
  d$pass_a_stored[d$cpl_level_id == "str"] <- NA
  d
}
f0 <- kn_l2d_cpl_qual_gates(fab()); ok(!f0$stop && all(f0$gates$pass), "the gates pass on rows that meet every tolerance")
f <- fab(); f$pass_b[2] <- FALSE; f$diff_b[2] <- 0.05; ok(kn_l2d_cpl_qual_gates(f)$stop, "11.2 (b): a level that misses is stop S-C2")
f <- fab(); f$pass_a_stored[3] <- FALSE; ok(kn_l2d_cpl_qual_gates(f)$stop, "11.2 (a): a miss is stop S-C2 (Tao, S-C0)")
f <- fab(); f$pass_c[4] <- FALSE; ok(kn_l2d_cpl_qual_gates(f)$stop, "11.2 (c): a miss is stop S-C2 (Tao, S-C0)")
f <- fab(); f$step_sd_region[f$cpl_level_id == "p0p25"] <- 0.11; ok(kn_l2d_cpl_qual_gates(f)$stop, "11.3: a level whose median step-size ratio is 1.10 is outside 0.95 to 1.05")
f <- fab(); f$step_sd_region[f$cpl_level_id == "p0p25" & f$base_seed == 2L] <- 0.12; ok(any(!kn_l2d_cpl_qual_gates(f)$gates$pass), "11.3: a single base at 1.2 misses the per-base band (0.85 to 1.18)")
f <- fab(); f$step_sd_founder[f$cpl_level_id == "str"] <- 0.2; ok(kn_l2d_cpl_qual_gates(f)$stop, "11.3: the founder ratio's median is held too (0.95 to 1.05)")
f <- fab(); f$share_indep[5] <- 0.64; ok(kn_l2d_cpl_qual_gates(f)$stop, "11.4: a share 0.04 off w on the independent sample is stop S-C2")
f <- fab(); f$share_solve[5] <- 0.6 + 1e-7; ok(kn_l2d_cpl_qual_gates(f)$stop, "11.4: a share 1e-7 off w on the solve sample misses the code gate (1e-9)")
f <- fab(); f$founder_dead_share[7] <- 0.6; ok(kn_l2d_cpl_qual_gates(f)$stop, "11.5: the founder rule (more than one half) is a stop")
f <- fab(); f$founder_dead_share_stored <- f$founder_dead_share; f$founder_dead_share_C <- f$founder_dead_share; ok(!kn_l2d_cpl_qual_gates(f)$stop, "11.5 (finding 4): stored equal to recomputed passes")   # L2D_C.6afix
f <- fab(); f$founder_dead_share_stored <- f$founder_dead_share; f$founder_dead_share_C <- f$founder_dead_share; f$founder_dead_share_stored[2] <- 0.3; ok(kn_l2d_cpl_qual_gates(f)$stop, "11.5 (finding 4): a stored value that is not what the rebuilt landscape gives is a stop")   # L2D_C.6afix
f <- fab(); f$founder_dead_share_stored <- 0.1; f$founder_dead_share_C <- 0.6; f$founder_dead_share <- 0.6; ok(kn_l2d_cpl_qual_gates(f)$stop, "11.5 (finding 4): a recomputed share above one half is a stop although the stored one says 0.1")   # L2D_C.6afix
f <- fab(); f$max_fitness[8] <- 10.5; ok(kn_l2d_cpl_qual_gates(f)$stop, "11.5: a fitness of 10 per day or more is a stop")
cg <- kn_l2d_cpl_count_gate(data.frame(level_id = c("str", "m0p50", "m0p25", "p0p00", "p0p25", "hng"), n_bases_cu = c(12, 10, 9, 15, 11, 7), n_onesided = c(500, 200, 400, 150, 900, 100)))
ok(identical(cg$outcome, c("ok", "ok", "stop S-C2", "stop S-C2", "ok", "open (counts)")), "11.7: a level with fewer than 10 bases or fewer than 200 one-sided units is stop S-C2; the twin only `open (counts)`; 10 and 200 pass")
# informativeness of a population (9.7)
inf <- kn_l2d_cpl_pop_informative(pop)
ok(is.data.frame(inf) && is.logical(inf$informative) && identical(inf$group, "cpl") && is.logical(inf$extinct_by_last_training_day), sprintf("11.7: informativeness of a population at the reference design (informative: %s)", inf$informative))
fake <- pop; fake$snapshots <- lapply(pop$snapshots, function(s) stats::setNames(c(1000, 0), c(paste(rep(2L, 22), collapse = "."), paste(c(3L, rep(2L, 21)), collapse = "."))))
ok(!kn_l2d_cpl_pop_informative(fake)$informative, "a population that never leaves the founder is not informative")
fake$snapshots <- lapply(pop$snapshots, function(s) stats::setNames(c(900, 100), c(paste(rep(2L, 22), collapse = "."), paste(c(3L, rep(2L, 21)), collapse = "."))))
ok(kn_l2d_cpl_pop_informative(fake)$informative, "a population with a second karyotype at 10% is informative")
tick("qualification functions")

# the qualification as scripts, on a table of the two rows of one base seed (small size: the summary refuses the verdict unless --small-ok)
mini <- tabs$landscapes[tabs$landscapes$base_seed == 160001L, ]; mini$task <- seq_len(nrow(mini)); mt_file <- file.path(tdir, "mini_landscapes.tsv"); kt_write_tsv(mini, mt_file)
for (i in 1:2) { o <- run("kn_l2d_cpl_qualify_Ver2.R", "task", shQuote(mt_file), i, "--n-qual", 400, "--no-own"); ok(attr(o, "status") == 0L && any(grepl("qualified in", o)), sprintf("qualify task %d: exit %d %s", i, attr(o, "status"), if (attr(o, "status")) paste(utils::tail(o, 2), collapse = " | ") else "")) }   # L2D_C.6afix
sm <- file.path(D, "qual_summary")
o <- run("kn_l2d_cpl_qualify_Ver2.R", "summary", shQuote(mt_file), "--root", shQuote(file.path(out_dir, "qual")), "--out", shQuote(sm))   # L2D_C.6afix
ok(attr(o, "status") == 1L && any(grepl("results missing", o)), "the summary refuses a verdict while landscapes have no result")
mini2 <- mini[1:2, ]; mt2 <- file.path(tdir, "mini2_landscapes.tsv"); kt_write_tsv(mini2, mt2)
o <- run("kn_l2d_cpl_qualify_Ver2.R", "summary", shQuote(mt2), "--root", shQuote(file.path(out_dir, "qual")), "--out", shQuote(sm))   # L2D_C.6afix
ok(attr(o, "status") == 1L && any(grepl("not production size", o)), "the summary refuses a verdict on results that are not of production size")
o <- run("kn_l2d_cpl_qualify_Ver2.R", "summary", shQuote(mt2), "--root", shQuote(file.path(out_dir, "qual")), "--out", shQuote(sm), "--small-ok")   # L2D_C.6afix
ok(file.exists(file.path(sm, "qual_gates.tsv")) && file.exists(file.path(sm, "qual_landscapes.tsv")) && any(grepl("^(PASS|FAIL)", o)), "with --small-ok the summary writes its gate table, its landscape table and a verdict (first line PASS or FAIL)")
o <- run("kn_l2d_cpl_qualify_Ver2.R", "dataset", shQuote(file.path(tdir, "l2d_cpl_datasets.tsv")), "--populations", shQuote(file.path(out_dir, "populations")), "--out", shQuote(file.path(D, "qual_dataset")))   # L2D_C.6afix
ok(attr(o, "status") == 0L && file.exists(file.path(D, "qual_dataset", "qual_populations.tsv")) && any(grepl("span check: not part of this line", o)), sprintf("dataset mode: informativeness written for the populations that exist; the span check is not part of this line (exit %d)", attr(o, "status")))   # L2D_C.6afix
q4 <- utils::read.delim(file.path(D, "qual_dataset", "qual_informative_counts.tsv"), stringsAsFactors = FALSE)
dd <- file.path(D, "dup_tables"); unlink(dd, recursive = TRUE); dir.create(dd); invisible(file.copy(setdiff(list.files(tdir, full.names = TRUE), file.path(tdir, "l2d_cpl_populations.tsv")), dd))   # L2D_C.6afix
pt_dup <- kn_split_guard_start(file.path(tdir, "l2d_cpl_populations.tsv"), tables_dir = design_dir); kt_write_tsv(rbind(pt_dup, pt_dup[pt_dup$population_id == prow$population_id, ]), file.path(dd, "l2d_cpl_populations.tsv"))   # L2D_C.6afix
o <- run("kn_l2d_cpl_qualify_Ver2.R", "dataset", shQuote(file.path(dd, "l2d_cpl_datasets.tsv")), "--populations", shQuote(file.path(out_dir, "populations")), "--out", shQuote(file.path(D, "qual_dataset_dup")))   # L2D_C.6afix
ok(attr(o, "status") == 1L && any(grepl("FAIL: the informativeness count kn_q4_v4\\(\\) failed", o)) && file.exists(file.path(D, "qual_dataset_dup", "qual_informative_counts.tsv")), sprintf("finding 6: a failed kn_q4_v4() (two populations of one base landscape) makes the data-set qualification fail: exit %d, and its error table is kept", attr(o, "status")))   # L2D_C.6afix
for (md in list(c("task", file.path(tdir, "mini_landscapes.tsv"), "1"), c("summary", file.path(tdir, "mini_landscapes.tsv")), c("dataset", file.path(tdir, "l2d_cpl_datasets.tsv")))) {   # L2D_C.6afix
  o <- run("kn_l2d_cpl_qualify_Ver2.R", md[1], shQuote(md[2]), md[-(1:2)], "--card", "x.tsv")   # L2D_C.6afix
  ok(attr(o, "status") != 0L && any(grepl("--card is refused", o)), sprintf("finding 2: `--card` is refused in mode %s (exit %d)", md[1], attr(o, "status")))   # L2D_C.6afix
}   # L2D_C.6afix
ok(!any(grepl("opt\\(\"card\"\\)|kn_span_production", readLines(file.path(study, "R", "kn_l2d_cpl_qualify_Ver2.R")))), "finding 2: the qualification script has no card branch and no span production")   # L2D_C.6afix
ok(nrow(q4) >= 1L && all(q4$label == "not evaluable"), "the study's kn_q4_v4 counts informative landscapes per condition and generator; with 2 of 15 base seeds it says `not evaluable`, as it must")
tick("qualification scripts")

# ---- 8. the static checks ------------------------------------------------------------------------------------------------------------------------------------
own <- c("R/kn_l2d_cpl_task_common_Ver2.R", "R/kn_l2d_cpl_tables_Ver2.R", "R/kn_l2d_cpl_population_task_Ver2.R", "R/kn_l2d_cpl_dataset_task_Ver2.R", "R/kn_l2d_cpl_truth_task_Ver2.R", "R/kn_l2d_cpl_qualify_Ver2.R", "R/tests/test_kn_l2d_cpl_tasks_Ver2.R")   # L2D_C.6afix
sc <- suppressWarnings(system2("bash", c(shQuote(file.path(study, "scripts", "kn_static_check.sh")), shQuote(file.path(study, own))), stdout = TRUE, stderr = TRUE))
ok(identical(attr(sc, "status"), NULL) && any(grepl("kn_static_check: clean", sc)), paste("scripts/kn_static_check.sh on the code and test files:", utils::tail(sc, 1)))
source(file.path(study, "R", "kn_split_guard_check.R"))
gc_ <- kn_split_guard_static_check(file.path(study, own[1:6]))
ok(length(gc_$unguarded) == 0L, sprintf("R/kn_split_guard_check.R: %d of the code files read populations or data sets and call the guard; none does not (%d scanned)", gc_$readers, gc_$scanned))
ok(all(vapply(file.path(study, own[2:6]), function(f) any(grepl("kn_split_guard_start\\(", readLines(f))), NA)), "every script of stage C that names a table or reads by id calls kn_split_guard_start( itself (15.4 S3)")

cat(sprintf("\n%d check(s) failed (%.0f s)\n", fails, proc.time()[["elapsed"]] - t_start))
quit(status = if (fails == 0L) 0L else 1L)
