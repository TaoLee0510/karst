# Tests of step M1.6 of line L2d (stage M1, a missegregation rate per chromosome): the design tables, the population task, the data-set task and the truth task
# (design/D2d_RATE_M1_r2.md, sha256 efaa61a24e1906a48a89fdd30aa8bb816521db1933a05700bbee714e0e38568c, sections 2, 3.5, 3.6, 4, 5, 6 gates 4 to 6, 9).
#   Rscript R/tests/test_kn_l2d_m1_b_Ver2.R          (KN_L2D_M1B_PARTS=A or B or A,B selects parts; default both)
# One R process at a time: part A runs in this process; part B starts one child R process after the other.
#
# Part A (no simulator): the tables are built from the development rows of the design tables, which are read ONLY through kn_split_guard_start(); the test prints
#   names and counts only. The sealed half is tested in memory: a new-form id built on a sealed landscape id is taken from the guard's lookup, lives only in memory
#   and is never printed or written; only TRUE or FALSE and counts are written (note S4). Scratch under results_local/l2d_m1_dev/m1b_scratch/.
# Part B (simulators): a MIRROR of the study (its R files and landscape code, a synthetic SEALED.tsv, SYNTHETIC design tables with made-up base seeds 9000001
#   (development) and 9000002 (sealed)) is made in scratch, because the Mac has no alfakR archive in landscape/code/env/src; the rvsim library is built from the same
#   sources in scratch (the archive made from landscape/code/env/src_public). All populations are made-up (base seed 9000001, 47 days): no study data set is
#   read or made. The scripts are run as children (Rscript) in the mirror, the old R/kn_population_task.R too, and the outputs compared.
# Sections: 1 tables and counts (section 9); 2 ids, seeds, fields; 3 weights and rates from the frozen table only; 4 writing and manifest; 5 guard and static check;
#   6 refusals of a population row (D4) and of a truth object without a rule; 7 the mirror and the rvsim library; 8 the old path equals the old task draw for draw
#   (gate 5); 9 the rule path (D2) and a per-chromosome effect (generator check); 10 data-set task; 11 truth task (gate 6); 12 the guard refuses sealed rows in the scripts.
args <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args[grep("^--file=", args)])))
study <- normalizePath(file.path(here, "..", ".."))
dev <- file.path(study, "results_local", "l2d_m1_dev")
scratch <- file.path(dev, "m1b_scratch"); dir.create(scratch, recursive = TRUE, showWarnings = FALSE)
parts <- strsplit(Sys.getenv("KN_L2D_M1B_PARTS", "A,B"), ",", fixed = TRUE)[[1L]]
Sys.setenv(KN_STUDY = study)
suppressPackageStartupMessages(library(digest))
fails <- 0L; n_ok <- 0L
ok <- function(cond, msg) { p <- isTRUE(cond); cat(if (p) "PASS " else "FAIL ", msg, "\n", sep = ""); if (p) n_ok <<- n_ok + 1L else fails <<- fails + 1L }
err_class <- function(expr) tryCatch({ expr; character(0) }, error = function(e) class(e))
has_err <- function(expr) length(err_class(expr)) > 0L
rscript <- file.path(R.home("bin"), "Rscript")
sha <- function(f) digest::digest(file = f, algo = "sha256")
# the seed formula of the note (SHA-256 of "karst_next|<key>"), written out again here, independent of the study code
kseed <- function(key) { h <- digest::digest(enc2utf8(paste0("karst_next|", key)), algo = "sha256", serialize = FALSE); as.integer((strtoi(substr(h, 1L, 4L), 16L) * 65536 + strtoi(substr(h, 5L, 8L), 16L)) %% 2147483647) }

if ("A" %in% parts) {
source(file.path(study, "R", "kn_l2d_m1_tables_Ver2.R"))
source(file.path(study, "R", "kn_l2d_m1_population_task_Ver2.R"))      # library mode: functions only (sys.nframe() > 0)
source(file.path(study, "R", "kn_l2d_m1_dataset_task_Ver2.R"))
source(file.path(study, "R", "kn_l2d_m1_truth_task_Ver2.R"))
source(file.path(study, "R", "kn_split_guard_check.R"))
tabs_dir <- file.path(study, "design", "tables")

# ---- 1. tables and counts (section 9) -----------------------------------------------------------------------------------------------------
cat("== 1. tables and counts ==\n")
d <- kn_l2d_m1_read_design()
ok(all(vapply(d[c("landscapes", "populations", "datasets")], function(x) all(x$split == "development"), NA)), "the design tables come as development rows only")
cat(sprintf("   development rows read through the guard: landscapes %d, populations %d, data sets %d\n", nrow(d$landscapes), nrow(d$populations), nrow(d$datasets)))
t1 <- Sys.time()
tim <- kn_l2d_m1_build("timing", d)
pil <- kn_l2d_m1_build("pilot", d)
core <- kn_l2d_m1_build("core", d, path_check = FALSE)
cat(sprintf("   built timing, pilot, core in %.0f s\n", as.numeric(difftime(Sys.time(), t1, units = "secs"))))
nr <- function(x) vapply(x[c("populations", "datasets", "fits", "forecasts")], nrow, 1L)
ok(identical(unname(nr(tim)), c(3L, 27L, 81L, 171L)), "timing unit: 3 populations, 27 data sets, 81 fits, 171 forecast runs")
ok(identical(unname(nr(pil)), c(45L, 405L, 1215L, 2565L)), "pilot: 45 populations, 405 data sets, 1,215 fits, 2,565 forecast runs")
ok(identical(unname(nr(core)), c(240L, 2160L, 6480L, 13680L)), "core: 240 populations, 2,160 data sets, 6,480 fits, 13,680 forecast runs")
cr <- function(x) vapply(x[c("populations", "datasets", "fits", "forecasts")], function(z) sum(z$stage == "core"), 1L)
ok(identical(unname(cr(core)), c(195L, 1755L, 5265L, 11115L)), "core: what remains after the pilot is 195 / 1,755 / 5,265 / 11,115")
po <- function(x) vapply(x[c("populations", "datasets", "fits", "forecasts")], function(z) sum(z$stage != "core"), 1L)
ok(identical(unname(po(core)), unname(nr(pil))), "the pilot is the first part of the core (same counts)")
ok(identical(unname(nr(pil) - nr(tim)), c(42L, 378L, 1134L, 2394L)), "the other 14 base seeds: 42 / 378 / 1,134 / 2,394")
fk <- table(tim$forecasts$forecast_kind)
ok(identical(c(fk[["own"]], fk[["crossing"]], fk[["ref_true_landscape"]] + fk[["ref_neutral"]]), c(81L, 36L, 54L)), "timing unit forecasts: 81 own engine, 36 crossings, 54 references")
byrule <- tapply(pil$forecasts$row_id, pil$forecasts$true_rule_id, length)
ok(identical(as.integer(byrule[c("wuni", "wlin3", "wlen")]), c(675L, 945L, 945L)), "pilot forecast runs by true rule: 675, 945, 945")
ok(all(table(pil$populations$generator) == c(abm_karst = 45L)) && all(pil$populations$rate_id == "lit2") && all(pil$populations$condition_id == "G-w0p8"), "pilot: ABM-Karst, lit2, G-w0p8 only")
ok(identical(sort(unique(pil$populations$base_seed)), 165201:165215), "pilot: the 15 base seeds 165201 to 165215")
ok(identical(table(core$populations$generator)[["abm_alfak"]], 60L) && identical(sort(unique(core$populations$base_seed[core$populations$generator == "abm_alfak"])), 165201:165205), "core: ABM-alfak on the base seeds 165201 to 165205 (60 populations)")
ok(identical(sort(unique(core$populations$rate_id)), c("lit2", "r1")) && length(unique(core$populations$condition_id)) == 2L, "core: two conditions, two mean rates")
pref <- function(a, b, col) identical(a[[col]], head(b[[col]], nrow(a)))
ok(pref(pil$populations, core$populations, "population_id") && pref(pil$datasets, core$datasets, "dataset_id") && pref(pil$fits, core$fits, "row_id") && pref(pil$forecasts, core$forecasts, "row_id"),
   "the core's tables begin with the pilot's rows (task numbers are kept)")
ok(identical(pil$populations$task, seq_len(45L)) && identical(pil$datasets$dataset_task, seq_len(405L)) && identical(pil$forecasts$task, seq_len(2565L)), "task numbers are 1..n")
ok(identical(tim$populations$stage, rep("timing", 3L)) && all(pil$populations$stage[4:45] == "pilot"), "stage labels: timing for base seed 165201, pilot for the other 14")
ok(identical(pil, kn_l2d_m1_build("pilot", d, path_check = FALSE)), "the build is deterministic (a second build is identical)")
fr <- table(pil$fits$true_rule_id, pil$fits$fit_rule_id)
ok(all(fr["wuni", c("wuni", "wlin3", "wlen")] == 135L) && all(fr["wuni", c("wlin3rev", "wlenrev")] == 0L), "truth wuni: fits under wuni, wlin3, wlen (135 each), none under the reversed rules")
ok(all(fr["wlin3", c("wlin3", "wuni", "wlin3rev")] == 135L) && all(fr["wlin3", c("wlen", "wlenrev")] == 0L), "truth wlin3: fits under wlin3, wuni, wlin3rev")
ok(all(fr["wlen", c("wlen", "wuni", "wlenrev")] == 135L) && all(fr["wlen", c("wlin3", "wlin3rev")] == 0L), "truth wlen: fits under wlen, wuni, wlenrev")
cx <- pil$forecasts[pil$forecasts$forecast_kind == "crossing", ]
ok(nrow(cx) == 540L && all(cx$true_rule_id != "wuni") && all((cx$fit_rule_id == "wuni" & cx$engine_rule_id == cx$true_rule_id) | (cx$fit_rule_id == cx$true_rule_id & cx$engine_rule_id == "wuni")),
   "540 crossings, on the two non-uniform truths: uniform fit with the true engine, true fit with the uniform engine")
rf <- pil$forecasts[grepl("^ref_", pil$forecasts$method), ]
ok(nrow(rf) == 810L && all(rf$engine_rule_id == rf$true_rule_id) && all(is.na(rf$fit_rule_id)) && all(rf$arm == paste0("e-", rf$true_rule_id)), "810 references, at the true rule")

# ---- 2. ids, seeds, fields (section 4) -----------------------------------------------------------------------------------------------------------
cat("== 2. ids, seeds, fields ==\n")
ex_pop <- "abm_karst__G-w0p8__S165201__lit2__wlen"
ok(ex_pop %in% pil$populations$population_id, "the example population id of the note (abm_karst__G-w0p8__S165201__lit2__wlen) is in the pilot")
ok(all(vapply(seq_len(nrow(pil$populations)), function(i) with(pil$populations[i, ], identical(pop_seed, kseed(sprintf("pop|%d|%s|%s|%s", base_seed, generator, rate_id, rule_id)))), NA)), "population seeds: kn_seed of pop|base seed|generator|rate id|rule id (independent SHA-256)")
ok(!anyDuplicated(pil$populations$pop_seed) && !any(pil$populations$pop_seed %in% d$populations$pop_seed), "the 45 new seeds are different from each other and from every development seed of populations.tsv")
ok(identical(pil$populations$days_id[1L], "M1S165201") && identical(pil$populations$end_day[pil$populations$t0 == 30L][1L], 180) && identical(pil$populations$end_day[pil$populations$t0 == 60L][1L], 210), "end day: 180 for T0 = 30, 210 for T0 = 60 (the first multiple of 30 at or after T0 + 140)")
ok(identical(sort(unique(pil$record_days$end_day)), c(180, 210)) && all(pil$record_days$split == "development") && all(pil$record_days$landscape_id == paste0("G-w0p8__S", pil$record_days$base_seed)), "record days: one row per base seed, end day 180 or 210, split and landscape id")
ok(all(vapply(seq_len(nrow(pil$record_days)), function(i) { v <- as.numeric(strsplit(pil$record_days$record_days[i], ";", fixed = TRUE)[[1L]]); max(v) == pil$record_days$end_day[i] && length(v) == pil$record_days$n_days[i] }, NA)), "record days end at E and are counted")
ds1 <- pil$datasets[pil$datasets$population_id == ex_pop, ]
ok(nrow(ds1) == 9L && all(ds1$dataset_id == paste0(ex_pop, "__", ds1$design_id)) && all(grepl("^T2-i[123]-d[123]$", ds1$design_id)) && all(ds1$n_tp == 2L), "the nine two-time-point designs, data-set id = <population id>__<design id>")
ok(all(ds1$landscape_id == "G-w0p8__S165201") && all(ds1$split == "development") && setequal(ds1$depth, c(65, 220, 640)) && all(ds1$depth_max == 640), "data-set rows: landscape id, split, depths 65 / 220 / 640, depth_max 640")
dd <- d$datasets[d$datasets$population_id %in% d$populations$population_id[d$populations$landscape_id == "G-w0p8__S165201" & d$populations$generator == "abm_karst"] & d$datasets$n_tp == 2L, ]
ok(all(vapply(seq_len(nrow(ds1)), function(i) { j <- dd$design_id == ds1$design_id[i]; sum(j) >= 1L && any(dd$train_days[j] == ds1$train_days[i] & dd$target_days[j] == ds1$target_days[i] & dd$cutoff_day[j] == ds1$cutoff_day[i] & dd$depth[j] == ds1$depth[i]) }, NA)),
   "the data-set days, depths and cutoffs are those of the stored development data sets of the base seed")
f1 <- pil$fits[pil$fits$dataset_id == ds1$dataset_id[1L], ]
ok(identical(f1$row_id, paste0(ds1$dataset_id[1L], "__fit__karst__", f1$fit_rule_id, "__default")) && all(f1$seed_key == paste0("fit|", ds1$dataset_id[1L], "|karst|default")) && all(f1$arm == f1$fit_rule_id) && all(f1$method == "karst"),
   "fit ids <data set>__fit__karst__<fit rule>__default; one seed key for the three fits of a data set (no rule in it)")
dsw <- pil$datasets$dataset_id[pil$datasets$rule_id == "wlen"][1L]
fcw <- pil$forecasts[pil$forecasts$dataset_id == dsw, ]
ok(all(paste0(dsw, c("__fc__karst__f-wlen_e-wlen__none", "__fc__karst__f-wuni_e-wlen__none", "__fc__karst__f-wlen_e-wuni__none", "__fc__karst__f-wlenrev_e-wlenrev__none",
                      "__fc__ref_true_landscape__e-wlen__none", "__fc__ref_neutral__e-wlen__none")) %in% fcw$row_id), "forecast ids: karst f-<fit rule>_e-<engine rule>, references e-<true rule>")
ok(nrow(fcw) == 7L && all(fcw$seed_key == paste0("E1|forecast_abm|", dsw)) && all(fcw$beta_own == 0.00049) && all(fcw$beta_forecast == 0.00049), "a wlen data set has 7 forecast runs (3 own, 2 crossings, 2 references); seed key E1|forecast_abm|<data set>; mean rate 0.00049")
need <- c("task", "row_id", "kind", "purpose", KR2$id_fields, "n_tp", "method", "arm", "variant", "beta_own", "beta_fit", "beta_forecast", "fit_ids", "seed_key", "landscape_id", "stage", "true_rule_id", "fit_rule_id", "engine_rule_id")
ok(all(need %in% names(pil$fits)) && all(need %in% names(pil$forecasts)), "fit and forecast tables hold the runner's columns and landscape_id, stage, true_rule_id, fit_rule_id, engine_rule_id (F2)")
ok(all(pil$forecasts$fit_ids[pil$forecasts$method == "karst"] %in% pil$fits$row_id), "every forecast of a fit names an existing fit row")
ok(all(c("rule_id", "rate_rule", "rate_rule_r", "rate_w", "beta_chr", "weights_sha256", "lengths_sha256", "split", "landscape_id", "beta") %in% names(pil$populations)), "population rows hold the new fields of note 4.3")

# ---- 3. weights and rates only from the frozen table (W2, W3) ---------------------------------------------------------------------------
cat("== 3. weights and rates ==\n")
chk <- readLines(file.path(tabs_dir, "l2d_m1_weights_checks.txt"))
exp_w <- sub("^weights_sha256 ", "", chk[grepl("^weights_sha256 ", chk)]); exp_l <- sub("^lengths_sha256 ", "", chk[grepl("^lengths_sha256 ", chk)])
wt <- utils::read.delim(file.path(tabs_dir, "l2d_m1_weights.tsv"), stringsAsFactors = FALSE)
ok(all(pil$populations$weights_sha256 == exp_w) && all(pil$populations$lengths_sha256 == exp_l) && nzchar(exp_w) && nzchar(exp_l), "every population row records both table hashes, equal to the checks file")
ok(all(vapply(seq_len(nrow(core$populations)), function(i) { p <- core$populations[i, ]; w <- wt$w[wt$rule_id == p$rule_id]; length(w) == 22L && all(abs(kn_l2d_m1_unjoin(p$rate_w) - w) <= 1e-15 * w) }, NA)), "rate_w of all 240 core rows = the frozen table's weights of the rule (re-read here)")
ok(all(vapply(seq_len(nrow(core$populations)), function(i) { p <- core$populations[i, ]; w <- wt$w[wt$rule_id == p$rule_id]; all(abs(kn_l2d_m1_unjoin(p$beta_chr) - p$beta * w) <= 1e-15 * p$beta * w) && abs(mean(kn_l2d_m1_unjoin(p$beta_chr)) / p$beta - 1) < 1e-14 }, NA)),
   "beta_chr of all 240 core rows = beta * w; its mean is beta to 1e-14 (D4)")
ok(identical(kn_l2d_m1_unjoin(kn_l2d_m1_join(kn_l2d_rate_weights("wuni"))), rep(1, 22)), "wuni: 22 equal rates (the per-chromosome path runs under W-uni too, D2)")
ok(all(abs(core$populations$beta[core$populations$rate_id == "lit2"] - 0.00049) < 1e-15) && all(abs(core$populations$beta[core$populations$rate_id == "r1"] - 5e-5) < 1e-15), "beta is the mean rate: 0.00049 (lit2) and 5e-5 (r1)")
files4 <- file.path(study, "R", c("kn_l2d_m1_tables_Ver2.R", "kn_l2d_m1_population_task_Ver2.R", "kn_l2d_m1_dataset_task_Ver2.R", "kn_l2d_m1_truth_task_Ver2.R"))
code_of <- function(f) paste(.ksgc_strip(readLines(f, warn = FALSE)), collapse = "\n")
ok(!any(vapply(files4, function(f) grepl("l2d_m1_weights\\.tsv|l2d_m1_lengths\\.tsv|length_bp|L_c|\\bu_c\\b", code_of(f)), NA)), "no new file names or reads the weights or lengths table, or computes a weight (only kn_l2d_rate_weights)")
ok(!any(vapply(files4, function(f) grepl("kn_l2d_beta_chr\\s*<-|function\\s*\\(\\s*beta\\s*,\\s*w\\s*\\)", code_of(f)), NA)) && grepl("kn_l2d_beta_chr\\(", code_of(files4[2L])) && grepl("kn_l2d_beta_chr\\(", code_of(files4[1L])),
   "no new file defines the rate function again; the table builder, the population task and the truth task call kn_l2d_beta_chr")
ok(grepl("beta_chr = chk\\$beta_chr", code_of(files4[2L])), "the population task gives the simulator beta_chr (and beta = the mean rate)")

# ---- 4. writing and the manifest -------------------------------------------------------------------------------------------------------------
cat("== 4. writing and manifest ==\n")
out1 <- file.path(scratch, "tables_pilot"); unlink(out1, recursive = TRUE)
man <- kn_l2d_m1_write(pil, out1, "pilot")
ok(identical(sort(list.files(out1)), sort(unname(KL2DM1$files))), "six files written: five tables and the manifest")
ok(identical(man$rows, c(45L, 15L, 405L, 1215L, 2565L)) && identical(man$table, unname(KL2DM1$files[1:5])), "manifest: 5 rows with the row counts 45, 15, 405, 1,215, 2,565")
ok(all(man$sha256 == vapply(file.path(out1, man$table), sha, "")) && all(man$builder_sha256 == sha(file.path(study, "R", "kn_l2d_m1_tables_Ver2.R"))) && all(man$weights_sha256 == exp_w) && all(man$lengths_sha256 == exp_l), "manifest hashes equal the files' sha256, the builder's, the two frozen tables'")
rb <- kn_split_guard_start(file.path(out1, "l2d_m1_populations.tsv"))
ok(nrow(rb) == 45L && identical(rb$population_id, pil$populations$population_id) && all(vapply(seq_len(nrow(rb)), function(i) kn_l2d_m1_same(kn_l2d_m1_unjoin(rb$beta_chr[i]), kn_l2d_m1_unjoin(pil$populations$beta_chr[i])), NA)),
   "the written population table is read back through the guard with the same ids and rates")
out2 <- file.path(scratch, "tables_pilot_2"); unlink(out2, recursive = TRUE); man2 <- kn_l2d_m1_write(kn_l2d_m1_build("pilot", d, path_check = FALSE), out2, "pilot")
ok(identical(man$sha256, man2$sha256), "writing twice gives the same bytes")
ok(all(vapply(file.path(out1, KL2DM1$files[1:5]), function(f) { x <- kn_split_guard_start(f); all(x$split == "development") && "landscape_id" %in% names(x) }, NA)), "every written table has split (development) and landscape_id and reads through kn_split_guard_start")

# ---- 5. split guard: new ids, sealed ids, static check (S1 to S5) ---------------------------------------------------------------------------
cat("== 5. split guard ==\n")
ok(startsWith(sha(file.path(study, "R", "kn_split_guard.R")), "5920eea7"), "the guard file is the one of the note (sha256 5920eea7...): not edited")
forms <- c(".rds", ".rds.run.tsv", ".rds.run.tsv.started", "__truth.rds", "__nodes.tsv", ".rds.died.123")
okp <- function(ids) all(vapply(ids, function(id) !has_err(kn_assert_dev_path(paste0(id, forms))), NA))
set.seed(1); samp <- function(x) x[unique(c(1L, sort(sample.int(length(x), min(60L, length(x)))), length(x)))]
ok(okp(pil$populations$population_id) && okp(pil$datasets$dataset_id) && okp(samp(core$fits$row_id)) && okp(samp(core$forecasts$row_id)) && okp(samp(core$datasets$dataset_id)),
   "every new population id and data-set id (all of the pilot) and a sample of the core's fit and forecast ids pass kn_assert_dev_path in every file-name form")
ok(!has_err(kn_dev_rows(pil$populations)) && !has_err(kn_dev_rows(pil$datasets)) && !has_err(kn_dev_rows(core$fits)) && !has_err(kn_dev_rows(core$forecasts)), "kn_dev_rows accepts the new tables (columns population_id, dataset_id, landscape_id are checked against the lookup)")
s4 <- tryCatch({
  sealed <- get(".ksg", envir = globalenv())$lookup$sealed_ids                       # lower case; lives in memory only, never printed or written
  cand <- sealed[grepl("^g-w0p8__s[0-9]+$", sealed)]
  ok(length(cand) > 0L, "the guard's lookup holds sealed landscape ids of G-w0p8 (count only)")
  id <- sprintf("abm_karst__%s__lit2__wlen", cand[1L])
  r1 <- inherits(tryCatch(kn_assert_dev_path(paste0(id, ".rds")), error = function(e) e), "kn_sealed_split_read")
  r2 <- all(vapply(forms, function(f) inherits(tryCatch(kn_assert_dev_path(file.path("some", "folder", paste0(id, f))), error = function(e) e), "kn_sealed_split_read"), NA))
  r3 <- has_err(kn_dev_rows(data.frame(population_id = id, landscape_id = cand[1L], split = "development", stringsAsFactors = FALSE)))
  limit <- !has_err(kn_dev_rows(data.frame(population_id = id, split = "development", stringsAsFactors = FALSE)))   # the guard knows ids only from its four tables: a row with the new id and no landscape_id passes (note section 5, "Limit")
  cat(sprintf("   INFO (limit of note section 5): a row that holds only the new id, with no landscape_id column, is not refused by kn_dev_rows: %s\n", limit))
  r4 <- has_err(kn_dev_rows(data.frame(dataset_id = paste0(id, "__T2-i2-d3"), landscape_id = cand[1L], split = "development", stringsAsFactors = FALSE)))
  r5 <- has_err(kn_dev_rows(data.frame(population_id = "x", landscape_id = cand[1L], split = "development", stringsAsFactors = FALSE)))
  r6 <- nrow(kn_dev_rows(data.frame(population_id = id, split = "sealed", stringsAsFactors = FALSE))) == 0L
  ok(r1, "S4: a new-form id built on a sealed landscape id is refused as a file name (class kn_sealed_split_read)")
  ok(r2, "S4: ... in every file-name form in use, also inside a folder path")
  ok(r3, "S4: ... and a row (new population id plus landscape_id, labelled development) is refused by kn_dev_rows")
  ok(r4 && r5, "S4: a row labelled development with a sealed landscape_id is refused by kn_dev_rows")
  ok(r6, "S4: a row labelled sealed is dropped, not read")
  TRUE
}, error = function(e) { ok(FALSE, "S4 block raised an error (its message is not printed: it may hold an id)"); FALSE })
rm(list = intersect(c("cand", "sealed", "id"), ls()))
sc <- kn_split_guard_static_check(c(files4, file.path(study, "R", "tests", "test_kn_l2d_m1_b_Ver2.R")))
ok(sc$scanned == 5L && length(sc$unguarded) == 0L && sc$guarded >= 4L, sprintf("static guard check on the four new scripts and this test: scanned %d, read populations or data sets %d, unguarded %d", sc$scanned, sc$readers, length(sc$unguarded)))

# ---- 6. refusals of a population row (D4) and of a truth object without a rule -------------------------------------------------------------------
cat("== 6. refusals ==\n")
row1 <- pil$populations[pil$populations$population_id == ex_pop, ]
chk1 <- kn_l2d_m1_pop_row(row1)
ok(!chk1$old_path && identical(chk1$beta_chr, kn_l2d_beta_chr(0.00049, kn_l2d_rate_weights("wlen"))) && identical(chk1$w, kn_l2d_rate_weights("wlen")), "a valid row: the 22 rates are kn_l2d_beta_chr(beta, w) of the frozen table's rule")
mod <- function(...) { r <- row1; v <- list(...); for (n in names(v)) r[[n]] <- v[[n]]; r }
swap <- function(s) { x <- strsplit(s, ";", fixed = TRUE)[[1L]]; paste(x[c(2L, 1L, 3:22)], collapse = ";") }
ok(has_err(kn_l2d_m1_pop_row(mod(beta = 0.00049 * 1.001))), "D4: a beta that is not the value of the rate id is refused")
ok(has_err(kn_l2d_m1_pop_row(mod(rate_w = swap(row1$rate_w)))), "D4: weights that are not the frozen table's are refused")
ok(has_err(kn_l2d_m1_pop_row(mod(beta_chr = swap(row1$beta_chr)))), "D4: a beta_chr that is not beta * w is refused")
ok(has_err(kn_l2d_m1_pop_row(mod(weights_sha256 = strrep("0", 64L)))) && has_err(kn_l2d_m1_pop_row(mod(lengths_sha256 = strrep("0", 64L)))), "D4: other table hashes are refused")
ok(has_err(kn_l2d_m1_pop_row(mod(population_id = sub("__wlen$", "__wuni", row1$population_id)))), "a population id with another rule is refused")
ok(has_err(kn_l2d_m1_pop_row(mod(pop_seed = row1$pop_seed + 1L))), "a population seed that is not the seed of the key is refused")
ok(has_err(kn_l2d_m1_pop_row(mod(rule_id = "wxyz"))), "an unknown rule id is refused")
ok(has_err(kn_l2d_m1_pop_row(mod(split = "sealed"))), "a row that is not development is refused")
old_row <- row1[, c("task", "population_id", "generator", "landscape_id", "condition_id", "set", "block_id", "slot", "replicate", "split", "base_seed", "rate_id", "beta", "pop_seed", "t0", "end_day", "days_id")]
old_row$rate_id <- "r1"; old_row$beta <- kt_beta("r1"); old_row$population_id <- kt_population_id("abm_karst", old_row$landscape_id, "r1"); old_row$pop_seed <- kt_pop_seed(old_row$base_seed, "abm_karst", "r1")
co <- kn_l2d_m1_pop_row(old_row)
ok(co$old_path && is.null(co$beta_chr) && identical(co$beta, kt_beta("r1")), "a row without a rule is the old path: no rates per chromosome, beta as the old task")
ok(has_err(kn_l2d_m1_pop_row({ r <- old_row; r$pop_seed <- r$pop_seed + 1L; r })), "the old path still checks id and seed")
ok(grepl("without a rule", tryCatch(kn_l2d_m1_truth_build(list(), list(rule_id = NA_character_), list()), error = function(e) conditionMessage(e))), "a truth object from a population made without a rule is refused")
ok(grepl("rule", tryCatch(kn_l2d_m1_truth_build(list(), list(rule_id = "wlen", beta_chr = rep(1e-4, 22L)), list(rule_id = "wuni")), error = function(e) conditionMessage(e))), "a truth object whose population rule differs from the data-set row's rule is refused")
}   # end of part A

if ("B" %in% parts) {
if (!("A" %in% parts)) { source(file.path(study, "R", "kn_l2d_m1_tables_Ver2.R")); pil <- kn_l2d_m1_build("pilot", kn_l2d_m1_read_design(), path_check = FALSE) }
cat("== 7. the mirror and the rvsim library ==\n")
mirror <- file.path(scratch, "mirror"); unlink(mirror, recursive = TRUE)
out_dir <- file.path(scratch, "out"); unlink(out_dir, recursive = TRUE); dir.create(out_dir, recursive = TRUE)
lib_rvsim <- Sys.getenv("KN_L2D_M1B_RVSIM_LIB", file.path(dev, "lib_rvsim"))
if (!file.exists(file.path(lib_rvsim, "rvsim", "sources.tsv"))) {      # build the simulators from the study's sources; the archive of alfakR 4ad82b0's abm_core.cpp is made from env/src_public
  home <- file.path(dev, "rvhome"); unlink(home, recursive = TRUE); dir.create(file.path(home, "env", "src"), recursive = TRUE)
  file.copy(file.path(study, "landscape", "code", "sim"), home, recursive = TRUE)
  tmp <- file.path(scratch, "tar_tmp"); unlink(tmp, recursive = TRUE); dir.create(file.path(tmp, "src"), recursive = TRUE)
  file.copy(file.path(study, "landscape", "code", "env", "src_public", "abm_core.cpp"), file.path(tmp, "src"))
  owd <- setwd(tmp); utils::tar(file.path(home, "env", "src", "alfakR_4ad82b0.tar.gz"), "src", compression = "gzip", tar = "internal"); setwd(owd)
  system2(rscript, c(shQuote(file.path(study, "landscape", "code", "build_lib.R")), shQuote(lib_rvsim), shQuote(home)), env = paste0("KN_STUDY=", study), stdout = FALSE, stderr = FALSE)
}
ok(file.exists(file.path(lib_rvsim, "rvsim", "sources.tsv")), "the rvsim library (built from the study's simulator sources) is there")
arc <- file.path(dev, "rvhome", "env", "src", "alfakR_4ad82b0.tar.gz")
ok(file.exists(arc), "the archive of abm_core.cpp (from env/src_public) used for the local build is there")
dir.create(file.path(mirror, "R"), recursive = TRUE); dir.create(file.path(mirror, "design", "tables"), recursive = TRUE); dir.create(file.path(mirror, "isolation"))
f <- list.files(file.path(study, "R"), full.names = TRUE); f <- f[!dir.exists(f)]
invisible(file.copy(f, file.path(mirror, "R")))
dir.create(file.path(mirror, "landscape"), recursive = TRUE)
file.copy(file.path(study, "landscape", "code"), file.path(mirror, "landscape"), recursive = TRUE)
unlink(file.path(mirror, "landscape", "code", "orig"), recursive = TRUE)
dir.create(file.path(mirror, "landscape", "code", "env", "src"), recursive = TRUE)
file.copy(arc, file.path(mirror, "landscape", "code", "env", "src"))
for (x in c("conditions.tsv", "observation_designs.tsv", "l2d_m1_weights.tsv", "l2d_m1_lengths.tsv")) file.copy(file.path(study, "design", "tables", x), file.path(mirror, "design", "tables"))
writeLines(c("root\tmachine\tdata_set\tkind\tseen_before\tsource_of_entry\tverified\texception", "/nonexistent_sealed_root_for_tests\tmac\tnone\tcell-level\tno\ttest\tyes\t"), file.path(mirror, "isolation", "SEALED.tsv"))
ok(all(vapply(c("kn_l2d_m1_tables_Ver2.R", "kn_l2d_m1_population_task_Ver2.R", "kn_l2d_m1_dataset_task_Ver2.R", "kn_l2d_m1_truth_task_Ver2.R"), function(x) identical(sha(file.path(mirror, "R", x)), sha(file.path(study, "R", x))), NA)), "the four new scripts in the mirror are the study's files")
tdir <- file.path(mirror, "design", "tables")
wtab <- function(x, f) utils::write.table(x, file.path(tdir, f), sep = "\t", quote = FALSE, row.names = FALSE, na = "NA")
# SYNTHETIC design tables for the guard's lookup: made-up base seeds 9000001 (development) and 9000002 (sealed)
dv <- 9000001L; sl <- 9000002L
wtab(data.frame(landscape_id = paste0("G-w0p8__S", c(dv, sl)), condition_id = "G-w0p8", set = "M-G controls", block_id = "G-w0p8", slot = 1L, replicate = 1L, split = c("development", "sealed"), base_seed = c(dv, sl), t0 = 10L, alfak = TRUE, rate_id = "lit2"), "landscapes.tsv")
wtab(data.frame(task = 1:2, population_id = paste0("abm_karst__G-w0p8__S", c(dv, sl), "__lit2"), generator = "abm_karst", landscape_id = paste0("G-w0p8__S", c(dv, sl)), split = c("development", "sealed")), "populations.tsv")
wtab(data.frame(dataset_task = 1:2, dataset_id = paste0("abm_karst__G-w0p8__S", c(dv, sl), "__lit2__T2-i1-d1"), population_id = paste0("abm_karst__G-w0p8__S", c(dv, sl), "__lit2"), split = c("development", "sealed")), "datasets.tsv")
wtab(data.frame(bias_dataset_id = paste0("bias__S", c(dv, sl)), fair_dataset_id = paste0("fair__S", c(dv, sl)), split = c("development", "sealed")), "datasets_bias.tsv")
# made-up task tables: the rows have the columns of the builder's tables (template: a pilot row)
lid <- kt_landscape_id("G-w0p8", dv)
syn_pop <- function(task, generator, rate, rule, seed = dv, landscape = kt_landscape_id("G-w0p8", seed)) {
  p <- pil$populations[1L, , drop = FALSE]; w <- kn_l2d_rate_weights(rule); beta <- kt_beta(rate); ru <- KL2DR$tables$rules[KL2DR$tables$rules$rule_id == rule, ]
  p$task <- task; p$population_id <- kn_l2d_m1_population_id(generator, landscape, rate, rule); p$generator <- generator; p$landscape_id <- landscape; p$condition_id <- "G-w0p8"
  p$base_seed <- seed; p$rate_id <- rate; p$beta <- beta; p$pop_seed <- kn_l2d_m1_pop_seed(seed, generator, rate, rule); p$t0 <- 10L; p$end_day <- 47; p$days_id <- kn_l2d_m1_days_id(seed)
  p$rule_id <- rule; p$rate_rule <- ru$rule; p$rate_rule_r <- as.numeric(ru$r); p$rate_w <- kn_l2d_m1_join(w); p$beta_chr <- kn_l2d_m1_join(kn_l2d_beta_chr(beta, w)); p
}
pops <- do.call(rbind, list(syn_pop(1L, "abm_karst", "lit2", "wlen"), syn_pop(2L, "abm_karst", "lit2", "wuni"), syn_pop(3L, "abm_alfak", "lit2", "wlen"), syn_pop(4L, "abm_karst", "lit2", "wlen", sl)))
pops$landscape_id[4L] <- paste0("G-w0p8__S", sl); pops$split[4L] <- "development"       # a row that is labelled development but names a sealed (synthetic) landscape
ok(identical(names(pops), names(pil$populations)), "the made-up population rows have exactly the builder's columns")
rdm <- data.frame(days_id = kn_l2d_m1_days_id(dv), base_seed = dv, t0 = 10L, end_day = 47, n_days = 5L, record_days = "10;21;30;32;47", split = "development", landscape_id = lid, stringsAsFactors = FALSE)
ok(identical(names(rdm), names(pil$record_days)), "the made-up record-day row has exactly the builder's columns")
wtab(pops[1:3, ], "l2d_m1_populations.tsv"); wtab(rdm, "l2d_m1_record_days.tsv"); wtab(pops[4L, , drop = FALSE], "l2d_m1_sealed_populations.tsv")
# the old task's tables (gate 5): rows without a rule, stored-style record days
oldp <- do.call(rbind, lapply(1:2, function(i) { g <- c("abm_karst", "abm_alfak")[i]; r <- pops[i, names(pops)[1:17]]; r$task <- i; r$generator <- g; r$rate_id <- "r1"; r$beta <- kt_beta("r1")
  r$population_id <- kt_population_id(g, lid, "r1"); r$pop_seed <- kt_pop_seed(dv, g, "r1"); r$days_id <- paste0("S", dv); r }))
wtab(oldp, "gate5_populations.tsv")
wtab(data.frame(days_id = paste0("S", dv), base_seed = dv, t0 = 10L, end_day = 47, n_days = 5L, record_days = "10;21;30;32;47", stringsAsFactors = FALSE), "record_days.tsv")
syn_ds <- function(task, pop_row, design_id, depth) {
  x <- pil$datasets[1L, , drop = FALSE]
  x$dataset_task <- task; x$population_id <- pop_row$population_id; x$population_task <- pop_row$task; x$design_id <- design_id; x$dataset_id <- kt_dataset_id(pop_row$population_id, design_id)
  x$generator <- pop_row$generator; x$condition_id <- "G-w0p8"; x$base_seed <- dv; x$rate_id <- pop_row$rate_id; x$t0 <- 10L; x$n_tp <- 2L; x$interval_days <- 11; x$depth <- depth; x$depth_max <- 640
  x$cutoff_day <- 21; x$train_days <- "10;21"; x$target_days <- "32;47"; x$landscape_id <- pop_row$landscape_id; x$rule_id <- pop_row$rule_id; x$days_id <- pop_row$days_id; x$beta <- pop_row$beta; x
}
dss <- do.call(rbind, list(syn_ds(1L, pops[1, ], "T2-i1-d1", 65), syn_ds(2L, pops[1, ], "T2-i1-d3", 640), syn_ds(3L, pops[2, ], "T2-i1-d1", 65), syn_ds(4L, pops[3, ], "T2-i1-d1", 65)))
ok(identical(names(dss), names(pil$datasets)), "the made-up data-set rows have exactly the builder's columns")
wtab(dss, "l2d_m1_datasets.tsv")
dsx <- syn_ds(1L, pops[4, ], "T2-i1-d1", 65); dsx$split <- "development"; wtab(dsx, "l2d_m1_sealed_datasets.tsv")
rt <- function(script, a, env_extra = character(0)) {
  env <- c(paste0("KN_OUT=", out_dir), paste0("RVSIM_LIB=", lib_rvsim), paste0("R_LIBS=", paste(.libPaths(), collapse = ":")),
           paste0("KN_L2D_M1_POPULATIONS=", file.path(out_dir, "pops")), paste0("KN_L2D_M1_DATASETS=", file.path(out_dir, "dsets")), paste0("KN_L2D_M1_TRUTH=", file.path(out_dir, "truths")), env_extra)
  o <- suppressWarnings(system2(rscript, c(shQuote(file.path(mirror, "R", script)), a), stdout = TRUE, stderr = TRUE, env = env))
  list(status = if (is.null(attr(o, "status"))) 0L else attr(o, "status"), out = o)
}
tb <- function(f) file.path("design", "tables", f)

cat("== 8. gate 5: the old path equals the old task, draw for draw ==\n")
res_old <- lapply(1:2, function(i) rt("kn_population_task.R", c(tb("gate5_populations.tsv"), i)))
ok(all(vapply(res_old, function(r) r$status == 0L, NA)), "the old R/kn_population_task.R runs on the made-up stored-style rows (ABM-Karst and ABM-alfak)")
res_new_old <- lapply(1:2, function(i) rt("kn_l2d_m1_population_task_Ver2.R", c(tb("gate5_populations.tsv"), i), paste0("KN_L2D_M1_POPULATIONS=", file.path(out_dir, "pops_old_path"))))
ok(all(vapply(res_new_old, function(r) r$status == 0L, NA)), "the new task runs on the same rows without a rule")
if (!all(vapply(c(res_old, res_new_old), function(r) r$status == 0L, NA))) for (r in c(res_old, res_new_old)) if (r$status != 0L) cat(paste(utils::tail(r$out, 6L), collapse = "\n"), "\n")
for (i in 1:2) {
  g <- c("abm_karst", "abm_alfak")[i]; id <- oldp$population_id[i]
  a <- tryCatch(readRDS(file.path(out_dir, "gate5_populations", g, paste0(id, ".rds"))), error = function(e) NULL)
  b <- tryCatch(readRDS(file.path(out_dir, "pops_old_path", g, paste0(id, ".rds"))), error = function(e) NULL)
  ok(!is.null(a) && !is.null(b) && identical(a$snapshots, b$snapshots) && identical(a$passages, b$passages) && identical(a$missing_days, b$missing_days) && identical(a$digests, b$digests), sprintf("%s, rule off: snapshots, passages and digests of the new task equal the old task's", g))
  ok(!is.null(a) && !is.null(b) && identical(a$timeline, b$timeline) && identical(a$first_invalid_day, b$first_invalid_day) && identical(a$record_days, b$record_days) && identical(a$settings, b$settings), sprintf("%s, rule off: timeline, first invalid day, record days and settings equal the old task's", g))
  ok(!is.null(b) && is.na(b$rule_id) && is.null(b$beta_chr) && is.null(b$settings$beta_chr), sprintf("%s, rule off: no rates per chromosome in the file or in the simulator call", g))
}

cat("== 9. the rule path (D2) and a per-chromosome effect ==\n")
pr <- list(rt("kn_l2d_m1_population_task_Ver2.R", c(tb("l2d_m1_populations.tsv"), 1)), rt("kn_l2d_m1_population_task_Ver2.R", c(tb("l2d_m1_populations.tsv"), 2)), rt("kn_l2d_m1_population_task_Ver2.R", c(tb("l2d_m1_populations.tsv"), 3)))
ok(all(vapply(pr, function(r) r$status == 0L, NA)), "the new task runs on three rule rows: wlen and wuni on ABM-Karst, wlen on ABM-alfak")
if (!all(vapply(pr, function(r) r$status == 0L, NA))) for (r in pr) if (r$status != 0L) cat(paste(utils::tail(r$out, 6L), collapse = "\n"), "\n")
pf <- function(i) file.path(out_dir, "pops", pops$generator[i], paste0(pops$population_id[i], ".rds"))
pp <- lapply(1:3, function(i) tryCatch(readRDS(pf(i)), error = function(e) NULL))
ok(all(vapply(pp, function(x) !is.null(x), NA)), "the three population files exist")
if (all(vapply(pp, function(x) !is.null(x), NA))) {
  ok(all(vapply(1:3, function(i) { w <- kn_l2d_rate_weights(pops$rule_id[i]); identical(pp[[i]]$beta_chr, kn_l2d_beta_chr(kt_beta("lit2"), w)) && identical(pp[[i]]$settings$beta_chr, pp[[i]]$beta_chr) && identical(pp[[i]]$rate_w, w) }, NA)), "the file's beta_chr (as given to the simulator) is kn_l2d_beta_chr(beta, w) of the frozen table's rule")
  ok(all(vapply(1:3, function(i) identical(pp[[i]]$rule_id, pops$rule_id[i]) && pp[[i]]$weights_sha256 == KL2DR$tables$weights_sha256 && pp[[i]]$lengths_sha256 == KL2DR$tables$lengths_sha256 && abs(mean(pp[[i]]$beta_chr) - 0.00049) < 1e-14 * 0.00049 && abs(pp[[i]]$row$beta - 0.00049) < 1e-15, NA)),
     "the file holds the rule, both table hashes; beta (column and settings) is the mean of the 22 rates (T-2)")
  ok(identical(pp[[2L]]$beta_chr, rep(0.00049, 22L)), "under wuni the simulator is given 22 equal rates")
  # the reference child: direct simulator calls, an effect test of one rate on one chromosome, and the stats function against the old task's own lines
  ref_in <- list(pops = pops[1:3, ], dv = dv, w = lapply(c("wlen", "wuni"), kn_l2d_rate_weights))
  saveRDS(ref_in, file.path(out_dir, "ref_in.rds"))
  rl <- readLines(file.path(study, "R", "kn_population_task.R"))
  a0 <- grep("^fit_of <- function", rl); a1 <- grep("^first_invalid <- kn_first_invalid_day", rl); a2 <- grep("^digest_of <- function", rl)
  ok(length(a0) == 1L && length(a1) == 1L && length(a2) == 1L, "the old task's statistics block is found in R/kn_population_task.R")
  writeLines(rl[c(a0:a1, a2)], file.path(mirror, "old_stats_block.R"))
  writeLines(c(
    'Sys.setenv(KN_STUDY = commandArgs(TRUE)[1L], KN_OUT = commandArgs(TRUE)[2L], RVSIM_LIB = commandArgs(TRUE)[3L])',
    'source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_task_common.R"))',
    'inp <- readRDS(commandArgs(TRUE)[4L]); outf <- commandArgs(TRUE)[5L]',
    'cond <- utils::read.delim(file.path(KN_STUDY, "design", "tables", "conditions.tsv"), stringsAsFactors = FALSE, colClasses = c(scale_value = "character"))',
    'crow <- cond[cond$condition_id == "G-w0p8", ]; landscape <- kn_build_landscape(crow, inp$dv, cond)',
    'founder <- stats::setNames(5e4, paste(rep(2L, 22), collapse = "."))',
    'days <- c(10, 21, 30, 32, 47); res <- list()',
    'for (i in 1:3) { t <- inp$pops[i, ]; w <- if (t$rule_id == "wlen") inp$w[[1L]] else inp$w[[2L]]; b <- t$beta',
    '  run <- rv_sim_run(t$generator, landscape, founder, beta = b, seed = t$pop_seed, record_days = days, passages_until = 0, end_day = 47, beta_chr = b * w)',
    '  style <- rv_grf_style(t$generator)',
    '  env <- new.env(); env$t <- t; env$landscape <- landscape; env$founder <- founder; env$run <- run; env$style <- style',
    '  eval(parse(file.path(KN_STUDY, "old_stats_block.R")), envir = env)',
    '  res[[i]] <- list(run = run, timeline = env$timeline, first_invalid = env$first_invalid, digests = data.frame(day = as.numeric(names(env$snaps)), md5 = vapply(env$snaps, env$digest_of, ""), stringsAsFactors = FALSE)) }',
    '# a per-chromosome effect: rate on chromosome 1 only (0.03 per copy and division), 25 days',
    'eff <- list()',
    'for (g in c("abm_karst", "abm_alfak")) { bc <- c(0.03, rep(1e-9, 21L)); r <- rv_sim_run(g, landscape, founder, beta = mean(bc), seed = 5L, record_days = 25, passages_until = 0, end_day = 25, beta_chr = bc)',
    '  p <- r$snapshots[[1L]]; cn <- rv_parse_karyotypes(names(p)); eff[[g]] <- c(chr1 = sum(p[cn[, 1L] != 2L]) / sum(p), chr2 = sum(p[cn[, 2L] != 2L]) / sum(p), n = sum(p)) }',
    'saveRDS(list(res = res, eff = eff), outf)'), file.path(scratch, "ref_child.R"))
  o <- suppressWarnings(system2(rscript, c(shQuote(file.path(scratch, "ref_child.R")), shQuote(mirror), shQuote(out_dir), shQuote(lib_rvsim), shQuote(file.path(out_dir, "ref_in.rds")), shQuote(file.path(out_dir, "ref_out.rds"))),
                                stdout = TRUE, stderr = TRUE, env = paste0("R_LIBS=", paste(.libPaths(), collapse = ":"))))
  ref <- tryCatch(readRDS(file.path(out_dir, "ref_out.rds")), error = function(e) { cat(paste(utils::tail(o, 8L), collapse = "\n"), "\n"); NULL })
  ok(!is.null(ref), "the reference child (direct simulator calls and the old task's own statistics lines) ran")
  if (!is.null(ref)) {
    ok(all(vapply(1:3, function(i) identical(pp[[i]]$snapshots, ref$res[[i]]$run$snapshots) && identical(pp[[i]]$passages, ref$res[[i]]$run$passages), NA)), "D2: the task's snapshots equal a direct rv_sim_run(beta = mean, beta_chr = beta * w) call (ABM-Karst wlen, wuni; ABM-alfak wlen)")
    ok(all(vapply(1:3, function(i) identical(pp[[i]]$timeline, ref$res[[i]]$timeline) && identical(pp[[i]]$first_invalid_day, ref$res[[i]]$first_invalid) && identical(pp[[i]]$digests, ref$res[[i]]$digests), NA)), "the statistics function gives what the old task's own lines give (timeline, first invalid day, digests: identical)")
    ok(!identical(pp[[1L]]$snapshots, pp[[2L]]$snapshots), "another rule gives another population (wlen against wuni, same base seed)")
    e1 <- ref$eff$abm_karst; e2 <- ref$eff$abm_alfak
    ok(e1[["chr1"]] > 10 * max(e1[["chr2"]], 1e-4) && e2[["chr1"]] > 10 * max(e2[["chr2"]], 1e-4), sprintf("a rate on chromosome 1 only changes chromosome 1 and not chromosome 2, in both simulators (ABM-Karst %.3f against %.4f, ABM-alfak %.3f against %.4f)", e1[["chr1"]], e1[["chr2"]], e2[["chr1"]], e2[["chr2"]]))
  }
  again <- rt("kn_l2d_m1_population_task_Ver2.R", c(tb("l2d_m1_populations.tsv"), 1))
  ok(again$status == 0L && any(grepl("EXISTS", again$out)), "a second run of a finished row is not rerun (record matches)")
  ok(file.exists(paste0(pf(1), ".run.tsv")) && !file.exists(paste0(pf(1), ".run.tsv.started")), "the run record is complete")
}

cat("== 10. data-set task ==\n")
dr <- lapply(1:4, function(i) rt("kn_l2d_m1_dataset_task_Ver2.R", c(tb("l2d_m1_datasets.tsv"), i)))
ok(all(vapply(dr, function(r) r$status == 0L, NA)), "the data-set task runs on four made-up data sets (two designs on wlen, one on wuni, one on ABM-alfak)")
if (!all(vapply(dr, function(r) r$status == 0L, NA))) for (r in dr) if (r$status != 0L) cat(paste(utils::tail(r$out, 6L), collapse = "\n"), "\n")
df <- function(i) file.path(out_dir, "dsets", dss$generator[i], paste0(dss$dataset_id[i], ".rds"))
dd2 <- lapply(1:4, function(i) tryCatch(readRDS(df(i)), error = function(e) NULL))
if (all(vapply(dd2, function(x) !is.null(x), NA))) {
  ok(all(vapply(1:4, function(i) identical(dd2[[i]]$dataset_id, dss$dataset_id[i]) && identical(dd2[[i]]$rule_id, dss$rule_id[i]) && identical(dd2[[i]]$days, c(10, 21)), NA)), "data-set files carry their id, rule and days")
  # an independent draw (the keys of the note, written out here): full draw at 640 cells, nested subsample down to the depth
  kn_s <- function(key) { RNGkind("Mersenne-Twister", "Inversion", "Rejection"); set.seed(kseed(key)) }
  draw <- function(pop, pid, day, depth) {
    p <- pop$snapshots[[format(day, scientific = FALSE, trim = TRUE)]]
    kn_s(sprintf("obs|%s|%s|%d", pid, format(day, scientific = FALSE, trim = TRUE), 640L)); x <- rmultinom(1L, 640L, p / sum(p))[, 1L]; names(x) <- names(p); x <- x[x > 0]; x <- x[order(names(x))]
    for (dp in c(220L, 65L)) if (depth <= dp) { kn_s(sprintf("obs_sub|%s|%s|%d", pid, format(day, scientific = FALSE, trim = TRUE), dp)); cells <- sample(rep(names(x), x), dp); tt <- table(cells); x <- stats::setNames(as.numeric(tt), names(tt))[order(names(tt))] }
    x
  }
  ok(all(vapply(1:4, function(i) { pop <- pp[[match(dss$population_id[i], pops$population_id)]]; c10 <- draw(pop, dss$population_id[i], 10, dss$depth[i]); c21 <- draw(pop, dss$population_id[i], 21, dss$depth[i]); m <- dd2[[i]]$counts
                                   identical(sort(rownames(m)), sort(unique(c(names(c10), names(c21))))) && all(m[names(c10), "0"] == c10) && all(m[names(c21), "11"] == c21) && sum(m[, "0"]) == dss$depth[i] && sum(m[, "11"]) == dss$depth[i] }, NA)),
     "counts equal an independent draw with the note's keys (obs|<population id>|<day>|640, nested obs_sub|...), also at depth 640 and 65")
  ok(all(vapply(1:4, function(i) { pop <- pp[[match(dss$population_id[i], pops$population_id)]]; t32 <- dd2[[i]]$targets[["32"]]; identical(t32$d3, draw(pop, dss$population_id[i], 32, 640)) && identical(t32$d1, draw(pop, dss$population_id[i], 32, 65)) }, NA)), "targets at the three depths equal the independent draw")
  ok(!identical(dd2[[1L]]$dataset_id, dd2[[3L]]$dataset_id) && !identical(dd2[[1L]]$counts, dd2[[3L]]$counts), "two rules at one base seed give two data sets (two population ids, two seed keys)")
  ok(all(vapply(1:4, function(i) dd2[[i]]$scored_fit %in% c(TRUE, FALSE) && length(dd2[[i]]$divisions) == 1L, NA)), "scored_fit and divisions are set")
}
ok(any(grepl("EXISTS", rt("kn_l2d_m1_dataset_task_Ver2.R", c(tb("l2d_m1_datasets.tsv"), 1))$out)), "a second run of a finished data set is not rerun")

cat("== 11. truth task (gate 6) ==\n")
tr <- lapply(1:4, function(i) rt("kn_l2d_m1_truth_task_Ver2.R", c(tb("l2d_m1_datasets.tsv"), i)))
ok(all(vapply(tr, function(r) r$status == 0L, NA)), "the truth task runs on the four data sets")
if (!all(vapply(tr, function(r) r$status == 0L, NA))) for (r in tr) if (r$status != 0L) cat(paste(utils::tail(r$out, 6L), collapse = "\n"), "\n")
tf <- function(i) file.path(out_dir, "truths", dss$generator[i], paste0(dss$dataset_id[i], "__truth.rds"))
tt <- lapply(1:4, function(i) tryCatch(readRDS(tf(i))$truth, error = function(e) NULL))
if (all(vapply(tt, function(x) !is.null(x), NA))) {
  ok(all(vapply(1:4, function(i) { p <- pops[match(dss$population_id[i], pops$population_id), ]; identical(tt[[i]]$beta_own, 0.00049) && identical(tt[[i]]$beta_own_chr, kn_l2d_beta_chr(0.00049, kn_l2d_rate_weights(p$rule_id))) && identical(tt[[i]]$rate_rule_own, p$rule_id) &&
                                   tt[[i]]$weights_sha256 == KL2DR$tables$weights_sha256 && tt[[i]]$lengths_sha256 == KL2DR$tables$lengths_sha256 && abs(mean(tt[[i]]$beta_own_chr) - tt[[i]]$beta_own) <= 1e-14 * tt[[i]]$beta_own }, NA)),
     "gate 6: beta_own is the mean rate; beta_own_chr is identical to beta * w of the rule; rule and both hashes recorded")
  saveRDS(list(truth_files = vapply(1:4, tf, ""), dv = dv, gens = dss$generator), file.path(out_dir, "truth_in.rds"))
  writeLines(c(
    'Sys.setenv(KN_STUDY = commandArgs(TRUE)[1L], KN_OUT = commandArgs(TRUE)[2L], RVSIM_LIB = commandArgs(TRUE)[3L])',
    'source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_task_common.R"))',
    'inp <- readRDS(commandArgs(TRUE)[4L])',
    'cond <- utils::read.delim(file.path(KN_STUDY, "design", "tables", "conditions.tsv"), stringsAsFactors = FALSE, colClasses = c(scale_value = "character"))',
    'crow <- cond[cond$condition_id == "G-w0p8", ]; landscape <- kn_build_landscape(crow, inp$dv, cond)',
    'out <- list()',
    'for (i in seq_along(inp$truth_files)) { nd <- readRDS(inp$truth_files[i])$truth$nodes; g <- inp$gens[i]',
    '  f <- rv_fitness(landscape, nd$karyotype, rv_grf_style(g)); cn <- rv_parse_karyotypes(nd$karyotype)',
    '  via <- if (g == "abm_karst") rowSums(cn < 1 | cn > 8) == 0L else rowSums(cn < 1) == 0L',
    '  b <- if (g == "abm_alfak") 1 - 0.00049 else 1',
    '  out[[i]] <- list(f = f, viable = via, expect = ifelse(via & f > 0, log(1 + 0.1 * f * b) / 0.1, NA_real_)) }',
    'saveRDS(out, commandArgs(TRUE)[5L])'), file.path(scratch, "truth_child.R"))
  o <- suppressWarnings(system2(rscript, c(shQuote(file.path(scratch, "truth_child.R")), shQuote(mirror), shQuote(out_dir), shQuote(lib_rvsim), shQuote(file.path(out_dir, "truth_in.rds")), shQuote(file.path(out_dir, "truth_out.rds"))),
                                stdout = TRUE, stderr = TRUE, env = paste0("R_LIBS=", paste(.libPaths(), collapse = ":"))))
  tx <- tryCatch(readRDS(file.path(out_dir, "truth_out.rds")), error = function(e) { cat(paste(utils::tail(o, 8L), collapse = "\n"), "\n"); NULL })
  ok(!is.null(tx), "the child that computes the fitness of every node by another function (rv_fitness) ran")
  if (!is.null(tx)) {
    ok(all(vapply(1:4, function(i) { r <- tt[[i]]$nodes$rate; e <- tx[[i]]$expect; identical(unname(is.finite(r)), unname(is.finite(e))) && all(abs(unname(r[is.finite(r)]) - unname(e[is.finite(e)])) <= 1e-12) }, NA)),
       "gate 6: the field `rate` of every node = log(1 + dt f b) / dt with b = 1 (ABM-Karst) or b = 1 - mean rate (ABM-alfak), within 1e-12 (the formula holds no rate per copy), on four data sets")
    ok(all(vapply(1:4, function(i) sum(is.finite(tt[[i]]$nodes$rate)) > 50L, NA)), "each truth object has more than 50 nodes with a finite rate")
  }
  ok(all(vapply(1:4, function(i) { rec <- readRDS(tf(i)); identical(rec$status, "ok") && file.exists(paste0(tf(i), ".run.tsv")) && file.exists(file.path(dirname(tf(i)), paste0(dss$dataset_id[i], "__nodes.tsv"))) }, NA)), "truth files, run records and node lists are written")
}
ok(any(grepl("EXISTS", rt("kn_l2d_m1_truth_task_Ver2.R", c(tb("l2d_m1_datasets.tsv"), 1))$out)), "a second run of a finished truth task is not rerun (record verifies)")

cat("== 12. the scripts refuse sealed rows ==\n")
rp <- rt("kn_l2d_m1_population_task_Ver2.R", c(tb("l2d_m1_sealed_populations.tsv"), 4))
ok(rp$status != 0L && !any(grepl("^PASS", rp$out)) && !file.exists(file.path(out_dir, "pops", "abm_karst", pops$population_id[4L])), "population task: a row labelled development that names a sealed (made-up) landscape is refused, exit != 0")
rd2 <- rt("kn_l2d_m1_dataset_task_Ver2.R", c(tb("l2d_m1_sealed_datasets.tsv"), 1))
ok(rd2$status != 0L, "data-set task: the same for a data set")
rn <- rt("kn_l2d_m1_population_task_Ver2.R", c(tb("l2d_m1_populations.tsv"), 99))
ok(rn$status != 0L, "a task number that is not in the table is refused")
}   # end of part B
cat(sprintf("\n%d passed, %d failed\n", n_ok, fails))
if (fails > 0L) quit(status = 1L)
