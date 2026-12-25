# Tests of the shared runner of stage 2 (step RUN-2): unit tests and a dry run with the stub plug-ins.
#   Rscript R/tests/test_kn_run2.R            (from anywhere; about 2 minutes; one R child process at a time)
# Reads: the design tables through the split guard (task-table counts), conditions.tsv (no split column), the code.
# The dry run works on SYNTHETIC data sets and populations that this test writes under a temporary results root:
# real landscapes of calibration base seeds 160001-160003 (never design seeds, DESIGN 6.1) with made-up cell counts.
# No population or data set of the study is read. Child processes are the runners themselves (each installs both guards).
args <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args[grep("^--file=", args)])))
study <- normalizePath(file.path(here, "..", ".."))
tmp_out <- file.path(tempdir(), "run2_dry"); dir.create(tmp_out, recursive = TRUE)
rvsim_v4 <- file.path(study, "build", "lib_rvsim_kn_V4")       # the Mac's current simulator build (lib_rvsim_kn is stale)
Sys.setenv(KN_STUDY = study, KN_OUT = tmp_out, RVSIM_LIB = rvsim_v4)
source(file.path(study, "R", "kn_task_common.R"))                  # kn_guard, simulators, landscape code, kn_guard again
source(file.path(study, "R", "kn_split_guard.R"))
source(file.path(study, "R", "kn_run2_lib.R"))
source(file.path(study, "R", "kn_measures.R"))
source(file.path(study, "R", "kn_forecast_measures.R"))
source(file.path(study, "R", "kn_run2_truth_lib.R"))
kn_split_guard_start()                                             # last setup step: the guard is on for every read below
stopifnot(isTRUE(kn_split_guard_active()))

fails <- 0L; n_ok <- 0L
ok <- function(cond, msg) { p <- isTRUE(cond); cat(if (p) "PASS " else "FAIL ", msg, "\n", sep = ""); if (p) n_ok <<- n_ok + 1L else fails <<- fails + 1L }
err_msg <- function(expr) tryCatch({ expr; "" }, error = function(e) conditionMessage(e))

cat("== 1. helpers ==\n")
ok(identical(kn_run2_seed("fit|x__T2-i1-d1|karst|default"), km_seed("fit|x__T2-i1-d1|karst|default")) &&
   identical(kn_run2_seed("abc"), kn_seed("abc")), "seed formula equals km_seed (D1) and kn_seed (DEFINITION 10)")
ok(grepl("/", err_msg(kn_run2_seed("a/b")), fixed = TRUE) || nzchar(err_msg(kn_run2_seed("a/b"))), "a seed key with a path is refused")
ok(identical(kn_run2_expand(kn_run2_compress(c(5, 1:3, 9, 10))), c(1L, 2L, 3L, 5L, 9L, 10L)), "compress / expand round trip")
p <- kn_run2_cut_arrays(1:141680)
ok(nrow(p) == 2L && all(p$n == c(99999L, 41681L)) && identical(p$offset, c(0L, 99999L)) && identical(p$array, c("1-99999", "1-41681")),
   "141,680 tasks: two arrays, indices at most 99,999, offsets 0 and 99,999")
sc <- seq(1L, 60000L, by = 2L)                                       # 30,000 single tasks: a long list
p2 <- kn_run2_cut_arrays(sc)
ok(all(nchar(p2$array) <= 4000L) && sum(p2$n) == length(sc) && identical(sort(unlist(Map(function(o, a) kn_run2_expand(a) + o, p2$offset, p2$array))), sc) &&
   all(unlist(lapply(p2$array, kn_run2_expand)) <= 99999L), sprintf("30,000 scattered tasks: %d arrays, each list <= 4,000 characters, every task once", nrow(p2)))
p3 <- kn_run2_cut_arrays(c(150000L, 150002L, 250001L))
ok(all(unlist(lapply(p3$array, kn_run2_expand)) <= 99999L) && identical(sort(unlist(Map(function(o, a) kn_run2_expand(a) + o, p3$offset, p3$array))), c(150000L, 150002L, 250001L)),
   "tasks above 100,000 get an offset; indices stay below the limit")
ok(identical(kn_run2_next_tier(c("4G", "64G", "128G", "256G", "512G", "1000G"), "fit"), c("128G", "128G", "256G", "512G", "1000G", NA)),
   "fit ladder: below 128G -> 128G -> 256G -> 512G -> 1000G -> final")
ok(identical(kn_run2_next_tier(c("4G", "8G", "64G", "512G", "1000G"), "forecast"), c("8G", "16G", "128G", "1000G", NA)), "forecast ladder: next tier up to 1000G")
ok(identical(kn_run2_reqmem_tier(c("131072M", "128G", "1000G", "4Gn", "5G", "1T", "junk")), c("128G", "128G", "1000G", "4G", "8G", "1000G", NA)), "sacct ReqMem read as a tier")
ok(identical(kn_run2_arm_key(c("default", "oracle", "default", "default"), c("lit1", "lit2", "r1", "lit3"), c("karst", "karst", "karst", "ref_true_landscape")),
             c("default", "oracle", "both", "both")), "arm key: r1 rows and the true-landscape reference are 'both'")
ok(identical(kn_run2_fit_id("D", "karst", "oracle", "O-L1+B7b"), "D__fit__karst__oracle__O-L1_B7b") && all(kn_run2_id_ok(c("D__fit__karst__oracle__O-L1_B7b", "a.b-c+d"))) &&
   !kn_run2_id_ok("a/b"), "ids: fixed form, '+' as '_', no path")
ok(identical(KR2$fc_runner_fields, fm_run_fields[seq_along(KR2$fc_runner_fields)]) && identical(c(KR2$fc_runner_fields, KR2$fc_plugin_fields), fm_run_fields),
   "the forecast record fields equal E1's fm_run_fields")
ok(all(c("default", KR2$d4_variants, KR2$d4_chr_variants) %in% km_variants) && setequal(c("default", KR2$d4_variants, KR2$d4_chr_variants), km_variants),
   "the variants of the tables are D1's km_variants")
ok(kn_run2_fatal_error(simpleError("cannot allocate vector of size 3 Gb")) && !kn_run2_fatal_error(simpleError("nlminb failed")) &&
   kn_run2_fatal_error(structure(class = c("kn_sealed_split_read", "error", "condition"), list(message = "x", call = NULL))),
   "fatal errors: lack of memory and guard refusals; an ordinary method error is an outcome")

cat("== 2. task tables from the design tables (development rows through the split guard) ==\n")
ds_all <- kn_split_guard_start(file.path(study, "design", "tables", "datasets.tsv"))
pops <- kn_dev_rows(utils::read.delim(file.path(study, "design", "tables", "populations.tsv"), stringsAsFactors = FALSE))
ds_all <- kn_run2_join_rates(ds_all, pops)
fb <- kn_run2_table_fit_baseline(ds_all); d4 <- kn_run2_table_fit_d4(ds_all, km_group_of); fc <- kn_run2_table_forecast_baseline(ds_all); tr <- kn_run2_table_truth(ds_all)
ok(nrow(fb) == 93060L && sum(fb$arm %in% c("default", "both")) == 52800L && sum(fb$arm == "oracle") == 40260L, "baseline fits 52,800 + 40,260 (PLAN 12)")
ok(nrow(kn_run2_table_fit_d4(ds_all, km_group_of, FALSE)) == 107064L && nrow(d4) == 106434L, "D4 at most 107,064; 106,434 with D1's applicability (no O-L1 on N-flat)")
ok(nrow(fc) == 141680L && sum(fc$arm %in% c("default", "both")) == 88000L && sum(fc$arm == "oracle") == 53680L, "forecasts 141,680 = 88,000 + 53,680 (PLAN 12)")
ok(nrow(tr) == 14400L && all(tr$n_tp == 2L), "truth objects: 14,400 two-time-point data sets")
ok(all(kn_run2_attribution_upper(ds_all) == c(14344, 3420, 10924, 92048)), "attribution upper bounds 14,344 fits (3,420 reused) and 92,048 forecasts")
ok(all(vapply(list(fb, d4, fc, tr), function(x) !anyDuplicated(x$row_id) && all(x$split == "development") && identical(x$task, seq_len(nrow(x))) &&
                                    all(startsWith(x$row_id, paste0(x$dataset_id, "__"))), NA)), "every table: unique ids beginning with the data set id, tasks 1..n, development only")
ok(all(fb$beta_fit[fb$arm %in% c("default", "both")] == 5e-5) && all(abs(fb$beta_fit[fb$arm == "oracle"] - KR2$beta_levels[fb$rate_id[fb$arm == "oracle"]]) < 1e-15) &&
   all(fb$beta_fit[fb$rate_id == "r1"] == 5e-5) && !any(fb$rate_id == "r1" & fb$arm != "both"), "beta: default 5e-5, oracle the own level, r1 once at 5e-5")
ok(!any(d4$rate_id == "lit4") && all(d4$arm[d4$rate_id != "r1"] == "oracle") && all(d4$n_tp == 2L) &&
   !any(d4$variant %in% KR2$d4_large_step_variants & d4$condition_id == "N-flat") && all(km_group_of(d4$condition_id[d4$variant %in% KR2$d4_chr_variants]) == "chr"),
   "D4: oracle arm, two time points, no lit4, O-L2 on chr only, no O-L1 on N-flat")
fit_ids <- unlist(strsplit(fc$fit_ids[nzchar(fc$fit_ids)], ";", fixed = TRUE))
ok(all(fit_ids %in% fb$row_id) && sum(!nzchar(fc$fit_ids)) == 17600L + 17600L + 13420L, "every forecast's fit id is a baseline fit row; references have none")
r1b <- d4[d4$variant == "B7b" & d4$rate_id == "r1", ]
ok(all(kn_run2_fit_id_for(r1b$dataset_id, "karst", "default", "B7b", "r1") == r1b$row_id), "E4's B7b fit at r1 (default arm) has the id of D4's B7b fit: reused, not run twice")
ok(all(fc$beta_forecast[fc$method == "ref_true_landscape"] == fc$beta_own[fc$method == "ref_true_landscape"]) &&
   all(fc$beta_forecast[fc$method == "ref_neutral" & fc$arm == "default"] == 5e-5), "references: true landscape at the own rate (once), neutral at the arm's beta")
ok(identical(kn_run2_table_fit_baseline(ds_all[sample(nrow(ds_all)), ])$row_id, fb$row_id), "table order does not depend on the input order")
rm(ds_all, pops, fb, d4, fc, tr); invisible(gc())

cat("== 3. classification, stop rule, reruns, resources (synthetic Slurm records) ==\n")
rows <- data.frame(task = 1:10, row_id = paste0("d", 1:10, "__fit__karst__default__default"), kind = "fit", stringsAsFactors = FALSE)
state <- c("ok", "error", "absent", "started", "started", "absent", "started", "absent", "absent", "started")
sacct <- kn_run2_read_sacct(c("700_1|COMPLETED|8G|0:0", "700_2|COMPLETED|8G|0:0", "700_3|OUT_OF_MEMORY|8G|0:125", "700_4|TIMEOUT|8G|0:0",
                              "700_5|FAILED|8G|1:0", "700_[6-7]|PENDING|8G|0:0", "701_1|OUT_OF_MEMORY|1000G|0:125", "700_9|FAILED|128G|4:0", "700_10|FAILED|8G|5:0",
                              "700_8|NODE_FAIL|8G|0:0"))
jobs <- data.frame(job = c("700", "701"), offset = c(0L, 6L), order = 1:2, stringsAsFactors = FALSE)
cl <- kn_run2_classify(rows, state, sacct, jobs)
ok(identical(cl$class, c("ok", "error", "oom", "failed_timeout", "failed_crash", "active", "failed_oom_top", "active", "oom", "guard_refusal")),
   "classes: ok, recorded error, OOM, timeout, crash, pending, OOM at 1000G, NODE_FAIL left alone, R out of memory (exit 4), guard refusal (exit 5)")
ok(identical(cl$next_tier[c(3, 9)], c("128G", "256G")), "OOM at 8G -> 128G (Tao's ladder for fits); exit 4 at 128G -> 256G")
sr <- kn_run2_stop_rule(cl)[1, ]
ok(sr$n_failed_final == 4L && sr$n_error_recorded == 1L && sr$n_oom_pending == 2L && isTRUE(sr$stop), "stop rule: 4 final failures of 10 (the recorded error does not count); a guard refusal stops by itself")
sr2 <- kn_run2_stop_rule(data.frame(class = c(rep("ok", 96), "error", "error", "failed_crash", "oom"), final = c(rep(FALSE, 98), TRUE, FALSE)))
ok(!sr2$stop[1] && abs(sr2$share_failed[1] - 0.01) < 1e-12, "1 failure in 100 fits: no stop; recorded errors never count")
sr3 <- kn_run2_stop_rule(data.frame(class = c(rep("ok", 94), rep("failed_timeout", 6)), final = c(rep(FALSE, 94), rep(TRUE, 6))))
ok(isTRUE(sr3$stop[1]), "6 failures in 100 fits: above 5%, stop")
# E3 F2: the rule per submitted group; rows never submitted are not in a denominator
cl4 <- data.frame(class = c(rep("ok", 220), rep("failed_crash", 30), rep("ok", 750)), final = c(rep(FALSE, 220), rep(TRUE, 30), rep(FALSE, 750)))
g4 <- rep(c("fit|karst|default|lit1", "fit|karst|default|lit2"), c(250, 750))
sr4 <- kn_run2_stop_rule(cl4, group = g4)
ok(isTRUE(sr4$stop[sr4$group == "all"]) && isTRUE(sr4$stop[sr4$group == "fit|karst|default|lit1"]) && !sr4$stop[sr4$group == "fit|karst|default|lit2"] &&
   abs(sr4$share_failed[sr4$group == "all"] - 0.03) < 1e-12, "F2: 30 crashes in a group of 250 (12%) stop although the table holds 1,000 rows (3%)")
cl5 <- data.frame(class = c(rep("ok", 40), rep("failed_timeout", 3), rep("not_submitted", 957)), final = c(rep(FALSE, 40), rep(TRUE, 3), rep(FALSE, 957)))
sr5 <- kn_run2_stop_rule(cl5, group = rep("g", 1000))
ok(sr5$n_planned[2] == 43L && sr5$n_not_submitted[2] == 957L && isTRUE(sr5$stop[2]), "F2: rows never submitted are out of the denominator (3 of 43 submitted = 7% stops)")
ok(identical(kn_run2_group_of(data.frame(kind = "fit", method = "karst", arm = "both", rate_id = "r1")), "fit|karst|both|r1"), "group label kind|method|arm|rate_id")
# E3 F1: kind truth climbs the ladder like forecasts
clt <- kn_run2_classify(data.frame(task = 1:2, row_id = c("a__truth", "b__truth"), kind = "truth"), c("started", "started"),
                        kn_run2_read_sacct(c("800_1|OUT_OF_MEMORY|16G|0:125", "800_2|FAILED|1000G|4:0")), data.frame(job = "800", offset = 0L, order = 1L))
ok(identical(clt$class, c("oom", "failed_oom_top")) && identical(clt$next_tier, c("32G", NA)) && identical(kn_run2_next_tier("64G", "truth"), "128G"),
   "F1: a truth row out of memory takes the next tier (16G -> 32G); at 1000G it is final")
rr <- kn_run2_rerun_lists(cl)
ok(identical(rr$tier, c("128G", "256G")) && identical(rr$tasks, c("3", "9")), "rerun lists: OOM rows alone, one list per next tier")
im <- kn_run2_classify(rows[3, ], "absent", kn_run2_read_sacct("700_3|FAILED|8G|3:0"), jobs, input_missing = TRUE)
ok(identical(im$class, "input_missing") && !im$final, "a forecast whose fit is missing is 'input_missing', not counted here")
ok(nzchar(err_msg(kn_run2_read_sacct("700_[1-5,7...|PENDING|8G|0:0"))), "an unreadable sacct range stops (never skipped)")
rec <- data.frame(kind = "fit", method = "karst", arm = c("default", "default", "oracle"), rate_id = "lit1", task = 1:3,
                  seconds = c(100, 300, 50), peak_memory_mb = c(900, 3000, 500), status = "ok", stringsAsFactors = FALSE)
full <- data.frame(kind = "fit", method = "karst", arm = rep(c("default", "oracle", "default"), c(10, 10, 5)), rate_id = rep(c("lit1", "lit1", "lit2"), c(10, 10, 5)),
                   task = 1:25, stringsAsFactors = FALSE)
g <- kn_run2_resources(rec, full)
ok(identical(g$mem, c("8G", "4G", NA)) && identical(g$verdict, c("ok", "ok", "no_pilot")) && abs(g$cpu_hours[1] - 10 * 200 / 3600) < 1e-9 && g$time[1] == "12:00:00",
   "resources: tier = 2 x peak rounded up (8G, 4G), CPU-hours = rows x mean seconds, a group without a pilot gets no numbers")
ok(kn_run2_resources(rec, full, policy = "scaled")$time[1] == "01:00:00", "policy scaled: 3 x the longest, rounded up to the hour")

cat("== 4. truth objects on real landscapes (calibration seeds) ==\n")
cond <- utils::read.delim(file.path(study, "design", "tables", "conditions.tsv"), stringsAsFactors = FALSE)
ls_d <- kn_build_landscape(cond[cond$condition_id == "MD-J3P4g-chr-x2", ], 160001L, cond)
K0 <- matrix(2L, 1, 22); founder <- paste(rep(2, 22), collapse = ".")
nb_all <- kn_run2_stt_format_karyotypes(kn_run2_stt_one_step_neighbours(K0, 1, 8))
mult_nb <- rv_landscape_parts(ls_d, kn_run2_stt_parse_karyotypes(nb_all), 0L)$multiplier
pt <- kn_run2_partners(founder, ls_d, 0L, benchmark = founder)
ok(length(pt) >= 1L && setequal(pt, nb_all[mult_nb != 1]), sprintf("partners of the founder = its neighbours across the driver event (%d)", length(pt)))
ok(length(kn_run2_partners(founder, ls_d, 0L, benchmark = c(founder, nb_all))) == 0L, "partners that are already benchmark nodes are not added")
ls_g <- kn_build_landscape(cond[cond$condition_id == "G-w0p8", ], 160003L, cond)
ok(length(kn_run2_partners(founder, ls_g, 0L, founder)) == 0L && is.null(kn_run2_component_class(ls_g)), "no partners and no component class without a driver layer or a softmax gate")
ok(identical(kn_run2_component_class(ls_d), km_component_class(1 / ls_d$background$wavelengths)), "component class of a driver layer is its background's (1 / wavelength)")

cat("== 5. dry run with the stub plug-ins (synthetic data sets, child processes) ==\n")
set.seed(20261212)
mk_pop <- function(gen, cid, S, rate, landscape) {
  nb <- sample(nb_all, 6)
  snaps <- stats::setNames(lapply(c(0, 30, 41, 56, 100), function(d) { x <- c(5e4 - d * 300, round(stats::runif(6, 10, 50 + 40 * d))); stats::setNames(x, c(founder, nb)) }),
                           c("0", "30", "41", "56", "100"))
  pid <- kt_population_id(gen, kt_landscape_id(cid, S), rate)
  list(row = data.frame(population_id = pid, generator = gen, beta = KR2$beta_levels[[rate]], stringsAsFactors = FALSE), landscape = landscape, snapshots = snaps,
       digests = "synthetic")
}
mk_ds <- function(pop, design, days, depth) {
  cols <- lapply(days, function(d) { s <- pop$snapshots[[as.character(d)]]; x <- stats::rmultinom(1, depth, s / sum(s))[, 1]; x[x > 0] })
  labs <- unique(unlist(lapply(cols, names)))
  m <- vapply(cols, function(x) { o <- stats::setNames(numeric(length(labs)), labs); o[names(x)] <- x; o }, numeric(length(labs)))
  m <- matrix(m, nrow = length(labs), dimnames = list(labs, as.character(days - days[1])))
  list(dataset_id = kt_dataset_id(pop$row$population_id, design), counts = m, days = days, days_rel = days - days[1], depth = depth,
       targets = list(`100` = list(d3 = pop$snapshots[["100"]])), scored_fit = TRUE, scored_forecast = c(`100` = TRUE), first_invalid_day = NA_real_,
       cutoff_day = max(days), t0 = days[1], status = data.frame(day = days, status = "ok"))
}
ls_m <- kn_build_landscape(cond[cond$condition_id == "MG-J3-P4-g", ], 160002L, cond)
P <- list(mk_pop("abm_karst", "MD-J3P4g-chr-x2", 160001L, "r1", ls_d), mk_pop("abm_karst", "MG-J3-P4-g", 160002L, "lit2", ls_m), mk_pop("abm_alfak", "G-w0p8", 160003L, "lit1", ls_g))
D <- list(mk_ds(P[[1]], "T2-i1-d2", c(30, 41), 220), mk_ds(P[[2]], "T2-i2-d2", c(30, 56), 220), mk_ds(P[[3]], "S4-d2", c(0, 30, 56, 100), 220))
wr_rec <- function(f) writeLines(c("item\tvalue", "status\tsynthetic"), paste0(f, ".run.tsv"))
for (i in 1:3) {
  g <- P[[i]]$row$generator
  pf <- file.path(tmp_out, "populations", g, paste0(P[[i]]$row$population_id, ".rds")); dir.create(dirname(pf), recursive = TRUE, showWarnings = FALSE); saveRDS(P[[i]], pf); wr_rec(pf)
  df <- file.path(tmp_out, "datasets", g, paste0(D[[i]]$dataset_id, ".rds")); dir.create(dirname(df), recursive = TRUE, showWarnings = FALSE); saveRDS(D[[i]], df); wr_rec(df)
}
dsr <- data.frame(dataset_id = vapply(D, `[[`, "", "dataset_id"), population_id = vapply(P, function(p) p$row$population_id, ""),
                  base_seed = c(160001L, 160002L, 160003L), condition_id = c("MD-J3P4g-chr-x2", "MG-J3-P4-g", "G-w0p8"), set = c("M-D", "M-G patchy", "M-G controls"),
                  rate_id = c("r1", "lit2", "lit1"), generator = c("abm_karst", "abm_karst", "abm_alfak"), design_id = c("T2-i1-d2", "T2-i2-d2", "S4-d2"),
                  split = "development", cutoff_day = c(41, 56, 100), n_tp = c(2L, 2L, 4L), stringsAsFactors = FALSE)
dsr$beta_own <- KR2$beta_levels[dsr$rate_id]
tdir <- file.path(tmp_out, "tables"); dir.create(tdir)
fit_rows <- list(kn_run2_rows(dsr, "fit", "E2", "karst", "default", "default"), kn_run2_rows(dsr[2, ], "fit", "E2", "karst", "oracle", "default"),
                 kn_run2_rows(dsr, "fit", "E2", "alfak-dev", "default", "default"))
for (v in c("stub-error", "stub-fail", "stub-oom", "stub-guard", "stub-bad", "stub-nomap")) fit_rows[[length(fit_rows) + 1L]] <- kn_run2_rows(dsr[1, ], "fit", "test", "karst", "default", v)
fit_tab <- kn_run2_finish(fit_rows)
fc_rows <- list(kn_run2_rows(dsr, "forecast", "E2", "karst", "default", "none"), kn_run2_rows(dsr[1, ], "forecast", "E2", "ref_true_landscape", "default", "none"),
                kn_run2_rows(dsr[1, ], "forecast", "test", "karst", "default", "none-failfit", fit_variant = "stub-fail"),
                kn_run2_rows(dsr[1, ], "forecast", "test", "karst", "default", "none-nomap", fit_variant = "stub-nomap"),
                kn_run2_rows(dsr[2, ], "forecast", "test", "alfak-main", "default", "none"))
fc_tab <- kn_run2_finish(fc_rows)
truth_tab <- kn_run2_table_truth(dsr)
for (nm in c("fit", "fc", "truth")) kn_run2_write_tsv(get(paste0(nm, "_tab")), file.path(tdir, paste0("dry_run2_", nm, ".tsv")))
child <- function(script, table, task, env = character(0), kind = NULL, method = NULL) {
  e <- c(paste0("KN_STUDY=", study), paste0("KN_OUT=", tmp_out), paste0("RVSIM_LIB=", rvsim_v4), "KN_RUN2_PLUGINS=R/kn_run2_stub.R",
         if (!is.null(kind)) paste0("KN_RUN2_KIND=", kind), if (!is.null(method)) paste0("KN_RUN2_METHOD=", method), env)
  o <- suppressWarnings(system2("Rscript", c(file.path(study, "R", script), file.path(tdir, table), task), stdout = TRUE, stderr = TRUE, env = e))
  list(status = if (is.null(attr(o, "status"))) 0L else attr(o, "status"), out = o)
}
tk <- function(tab, id) tab$task[tab$row_id == id]
out_of <- function(tab, id) kn_run2_out_file(file.path(tmp_out, "run2"), tab[tab$row_id == id, ])
rec_of <- function(tab, id) kn_run2_read_record(paste0(out_of(tab, id), ".run.tsv"))

# truth objects first (the fits of two-time-point data sets read their node files)
for (i in 1:2) {
  r <- child("kn_run2_truth.R", "dry_run2_truth.tsv", truth_tab$task[i])
  ok(r$status == 0L, sprintf("truth task %d: exit 0 (%s)", i, utils::tail(r$out, 1)))
}
tobj <- readRDS(out_of(truth_tab, truth_tab$row_id[truth_tab$dataset_id == dsr$dataset_id[1]]))$truth
ok(is.null(err_msg(km_check_truth(tobj))) || !nzchar(err_msg(km_check_truth(tobj))), "the truth object passes D1's km_check_truth")
ok(nrow(km_edge_truth(tobj)) > 0 && all(c("n_large_all", "ok_all") %in% names(tobj$summary)) && tobj$base_id == 160001L && tobj$rate_level == "r1",
   "the truth object has edges, its large-edge summary and both name sets (base_id/base_seed, rate_level/rate_id)")
nf <- file.path(dirname(out_of(truth_tab, truth_tab$row_id[1])), paste0(truth_tab$dataset_id[1], "__nodes.tsv"))
ok(file.exists(nf) && identical(utils::read.delim(nf, colClasses = "character")$karyotype, sort(readRDS(out_of(truth_tab, truth_tab$row_id[1]))$truth$nodes$karyotype)),
   "the node file holds the node labels only, sorted")
ok(rec_of(truth_tab, truth_tab$row_id[1])$value[rec_of(truth_tab, truth_tab$row_id[1])$item == "summary:n_large_all"] != "", "the truth run record carries the large-edge summary")
tobj2 <- readRDS(out_of(truth_tab, truth_tab$row_id[truth_tab$dataset_id == dsr$dataset_id[2]]))$truth
ok(!is.null(tobj2$component_class) && !all(is.na(tobj2$nodes$dominant)) && is.finite(tobj2$patches_crossed), "a patchy mixture: component classes, dominant components, patches crossed")

# fits
id_k1 <- kn_run2_fit_id(dsr$dataset_id[1], "karst", "both", "default")
r <- child("kn_run2_task.R", "dry_run2_fit.tsv", tk(fit_tab, id_k1), "KN_RUN2_REQUIRE_NODES=1", "fit", "karst")
f1 <- readRDS(out_of(fit_tab, id_k1))
ok(r$status == 0L && f1$status == "ok" && f1$prediction_on == "nodes" && setequal(f1$prediction$karyotype, tobj$nodes$karyotype) && f1$arm == "both" &&
   identical(f1$arms_served, c("default", "oracle")) && is.logical(f1$map$in_domain) && length(f1$domain) > 0 && f1$beta_given == 5e-5 && is.null(f1$state),
   "karst fit at r1: ok, prediction on the node table, map with in_domain, domain, arm 'both', beta 5e-5, state dropped")
ok(identical(f1$record_spec, "design/RECORD_SPEC.md Ver1 + sections 10-12 (2026-12-12)"), "the fit record carries the current RECORD_SPEC stamp (Ver1 + sections 10-12)")
rk <- rec_of(fit_tab, id_k1)
ok(all(c("cmp:code_hash", "cmp:runner_hash", "cmp:method_hash", "cmp:library_hash", "cmp:seed", "cmp:input_sha256:dataset", "cmp:input_sha256:nodes",
         "status", "seconds", "peak_memory_mb", "memory_tier", "result_sha256", "beta_fit", "arm") %in% rk$item) &&
   kn_run2_record_value(rk, "cmp:seed") == as.character(kn_run2_seed(kn_run2_fit_seed_key(dsr$dataset_id[1], "karst", "default"))),
   "run record: seed from the key, status, seconds, peak memory, tier, the three code hashes, inputs, beta and arm")
id_k2o <- kn_run2_fit_id(dsr$dataset_id[2], "karst", "oracle", "default")
r <- child("kn_run2_task.R", "dry_run2_fit.tsv", tk(fit_tab, id_k2o), "KN_RUN2_REQUIRE_NODES=1", "fit", "karst")
ok(r$status == 0L && readRDS(out_of(fit_tab, id_k2o))$beta_given == 0.00049 && readRDS(out_of(fit_tab, id_k2o))$extra$beta_seen == 0.00049, "oracle-arm fit gets the own level (lit2 0.00049)")
id_a3 <- kn_run2_fit_id(dsr$dataset_id[3], "alfak-dev", "default", "default")
r <- child("kn_run2_task.R", "dry_run2_fit.tsv", tk(fit_tab, id_a3), "KN_RUN2_REQUIRE_NODES=1", "fit", "alfak-dev")
f3 <- readRDS(out_of(fit_tab, id_a3))
ok(r$status == 0L && f3$status == "ok" && is.null(f3$prediction) && f3$prediction_on == "none" && all(c("fq", "nn") %in% names(f3$map)),
   "alfak-dev on a series design: no node table, no prediction, the map with fq and nn")
r <- child("kn_run2_task.R", "dry_run2_fit.tsv", tk(fit_tab, id_a3), character(0), "fit", "karst")
ok(r$status == 1L && any(grepl("is fit/alfak-dev, the array is fit/karst", r$out, fixed = TRUE)), "a row of another method than the array's is refused")
expect <- c(`stub-error` = 0L, `stub-fail` = 0L, `stub-oom` = 4L, `stub-guard` = 5L, `stub-bad` = 1L)
for (v in names(expect)) {
  id <- kn_run2_fit_id(dsr$dataset_id[1], "karst", "both", v)
  r <- child("kn_run2_task.R", "dry_run2_fit.tsv", tk(fit_tab, id), character(0), "fit", "karst")
  st <- kn_run2_row_state(out_of(fit_tab, id))
  ok(r$status == expect[[v]] && (if (expect[[v]] == 0L) st == "error" else st == "started"),
     sprintf("%s: exit %d, row state %s%s", v, r$status, st, if (v == "stub-guard") " (the split guard refused inside the plug-in; nothing was opened)" else ""))
}
ok(any(grepl("GUARD REFUSAL", child("kn_run2_task.R", "dry_run2_fit.tsv", tk(fit_tab, kn_run2_fit_id(dsr$dataset_id[1], "karst", "both", "stub-guard")), character(0), "fit", "karst")$out)),
   "a guard refusal is printed as a stop-rule event")
ok(nzchar(err_msg(kn_run2_check_fit_result(list(status = "ok", map = data.frame(k = "a", mean = 1, in_domain = TRUE), domain = "a", extra = list(patch_sha256 = "p")), "karst", "O-L1+B7b"))) &&
   !nzchar(err_msg(kn_run2_check_fit_result(list(status = "ok", map = data.frame(k = "a", mean = 1, in_domain = TRUE), domain = "a",
                                                 extra = list(patch_sha256 = "p", build_sha256 = "b", frame_sha256 = "f")), "karst", "O-L1+B7b"))),
   "an oracle + B7b fit without its build and frame hashes is a defect; with them it passes")
# skip, verify, mismatch, supersede, died attempt, code hash
r <- child("kn_run2_task.R", "dry_run2_fit.tsv", tk(fit_tab, id_k1), "KN_RUN2_REQUIRE_NODES=1", "fit", "karst")
ok(r$status == 0L && any(grepl("EXISTS, not rerun", r$out)), "a row whose result exists and verifies is skipped")
x <- readRDS(out_of(fit_tab, id_k1)); x$message <- "tampered"; saveRDS(x, out_of(fit_tab, id_k1))
r <- child("kn_run2_task.R", "dry_run2_fit.tsv", tk(fit_tab, id_k1), "KN_RUN2_REQUIRE_NODES=1", "fit", "karst")
ok(r$status == 1L && any(grepl("result_sha256", r$out)), "a result that does not match its record stops the task (never kept silently)")
r <- child("kn_run2_task.R", "dry_run2_fit.tsv", tk(fit_tab, id_k1), c("KN_RUN2_REQUIRE_NODES=1", "KN_SUPERSEDE=1"), "fit", "karst")
ok(r$status == 0L && length(Sys.glob(paste0(out_of(fit_tab, id_k1), ".superseded.*"))) == 1L && kn_run2_row_state(out_of(fit_tab, id_k1)) == "ok", "KN_SUPERSEDE=1 renames the old result and reruns")
id_a1 <- kn_run2_fit_id(dsr$dataset_id[1], "alfak-dev", "both", "default")
dir.create(dirname(out_of(fit_tab, id_a1)), recursive = TRUE, showWarnings = FALSE)
writeLines(c("item\tvalue", "row_id\tx"), paste0(out_of(fit_tab, id_a1), ".run.tsv.started"))
r <- child("kn_run2_task.R", "dry_run2_fit.tsv", tk(fit_tab, id_a1), "KN_RUN2_REQUIRE_NODES=1", "fit", "alfak-dev")
ok(r$status == 0L && length(Sys.glob(paste0(out_of(fit_tab, id_a1), ".run.tsv.started.died.*"))) == 1L && kn_run2_row_state(out_of(fit_tab, id_a1)) == "ok",
   "an attempt that died is moved aside and the row runs again")
r <- child("kn_run2_task.R", "dry_run2_fit.tsv", tk(fit_tab, id_k2o), c("KN_CODE_HASH=0000", "KN_RUN2_REQUIRE_NODES=1"), "fit", "karst")
ok(r$status == 1L && any(grepl("differs from the array", r$out)), "a task whose code hash differs from the array's stops")
id_a2 <- kn_run2_fit_id(dsr$dataset_id[2], "alfak-dev", "default", "default")
invisible(file.rename(file.path(dirname(nf), "..", "lit2", paste0(dsr$dataset_id[2], "__nodes.tsv")), file.path(tmp_out, "moved_nodes.tsv")))
r <- child("kn_run2_task.R", "dry_run2_fit.tsv", tk(fit_tab, id_a2), "KN_RUN2_REQUIRE_NODES=1", "fit", "alfak-dev")
ok(r$status == 3L, "a two-time-point fit without its node file stops with exit 3 (input missing) when nodes are required")
invisible(file.rename(file.path(tmp_out, "moved_nodes.tsv"), file.path(dirname(nf), "..", "lit2", paste0(dsr$dataset_id[2], "__nodes.tsv"))))

# forecasts
id_fc1 <- kn_run2_fc_id(dsr$dataset_id[1], "karst", "both", "none")
r <- child("kn_run2_task.R", "dry_run2_fc.tsv", tk(fc_tab, id_fc1), character(0), "forecast", "karst")
q1 <- readRDS(out_of(fc_tab, id_fc1))
ok(r$status == 0L && is.null(err_msg(fm_check_run(q1, q1$map$k))) || (r$status == 0L && !nzchar(err_msg(fm_check_run(q1, q1$map$k)))), "karst forecast: exit 0; the record passes E1's fm_check_run")
ok(identical(q1$fit_ids$fit_id, id_k1) && identical(q1$fit_ids$sha256, kn_run2_sha256(out_of(fit_tab, id_k1))) && identical(q1$seeds, kn_run2_seed(kn_run2_fc_seed_keys(dsr$dataset_id[1]))) &&
   identical(names(q1$status), c("11", "26", "70")), "forecast record: its fit with sha256, the 5 replicate seeds of E1, one status per horizon")
# Tao 2026-12-12 (E3 F4): a fit without an alfak-format map is a scored fit; its forecast gets "fit has no map"
id_nm <- kn_run2_fit_id(dsr$dataset_id[1], "karst", "both", "stub-nomap")
r <- child("kn_run2_task.R", "dry_run2_fit.tsv", tk(fit_tab, id_nm), "KN_RUN2_REQUIRE_NODES=1", "fit", "karst")
fnm <- readRDS(out_of(fit_tab, id_nm))
ok(r$status == 0L && fnm$status == "ok" && is.null(fnm$map) && fnm$map_status == "none" && grepl("10 cells", fnm$no_map_reason) && fnm$prediction_on == "nodes" &&
   setequal(fnm$prediction$karyotype, tobj$nodes$karyotype) && kn_run2_row_state(out_of(fit_tab, id_nm)) == "ok",
   "F4: a fit without a map: status ok, node predictions kept, map NULL with map_status 'none' and its reason")
ok(nzchar(err_msg(kn_run2_check_fit_result(list(status = "ok", map = NULL), "karst"))), "F4: a status-ok fit with no map and no reason is a defect")
id_fnm <- kn_run2_fc_id(dsr$dataset_id[1], "karst", "both", "none-nomap")
r <- child("kn_run2_task.R", "dry_run2_fc.tsv", tk(fc_tab, id_fnm), character(0), "forecast", "karst")
ok(r$status == 0L && all(grepl("^fit has no map: stub: no karyotype with 10 cells", readRDS(out_of(fc_tab, id_fnm))$status)) &&
   kn_run2_record_value(rec_of(fc_tab, id_fnm), "status") == "error", "F4: its forecast is the recorded outcome 'fit has no map'")
id_ft <- kn_run2_fc_id(dsr$dataset_id[1], "karst", "both", "none-failfit")
r <- child("kn_run2_task.R", "dry_run2_fc.tsv", tk(fc_tab, id_ft), character(0), "forecast", "karst")
ok(r$status == 0L && all(grepl("^fit failed: stub: the method gave no landscape", readRDS(out_of(fc_tab, id_ft))$status)), "a forecast of a failed fit is the recorded outcome 'fit failed'")
id_am <- kn_run2_fc_id(dsr$dataset_id[2], "alfak-main", "default", "none")
r <- child("kn_run2_task.R", "dry_run2_fc.tsv", tk(fc_tab, id_am), character(0), "forecast", "alfak-main")
ok(r$status == 3L, "a forecast whose fit does not exist stops with exit 3 (input missing)")
id_rt <- kn_run2_fc_id(dsr$dataset_id[1], "ref_true_landscape", "both", "none")
r <- child("kn_run2_task.R", "dry_run2_fc.tsv", tk(fc_tab, id_rt), character(0), "forecast", "ref_true_landscape")
qt <- readRDS(out_of(fc_tab, id_rt)); xt <- file.path(dirname(out_of(fc_tab, id_rt)), paste0(dsr$dataset_id[1], "__fc_targets.rds"))
ok(r$status == 0L && isTRUE(qt$truth_read) && qt$beta_forecast == 5e-5 && file.exists(xt) && grepl("__fc_targets.rds=", kn_run2_record_value(rec_of(fc_tab, id_rt), "extra_outputs")),
   "true-landscape reference: reads the truth (recorded), writes its extra output named by the data set id")
saveRDS(list(changed = TRUE), xt)
r <- child("kn_run2_task.R", "dry_run2_fc.tsv", tk(fc_tab, id_rt), character(0), "forecast", "ref_true_landscape")
ok(r$status == 1L && any(grepl("extra_output", r$out)), "a changed extra output fails the verification of the skip")

# a task table that lies about a sealed id is refused by the guard at the start
lk <- get(".ksg", envir = globalenv())$lookup
bad <- fit_tab[1, ]; bad$dataset_id <- lk$sealed_ids[1L]; bad$row_id <- paste0(bad$dataset_id, "__fit__karst__default__default")
kn_run2_write_tsv(bad, file.path(tdir, "dry_run2_lie.tsv"))
r <- child("kn_run2_task.R", "dry_run2_lie.tsv", 1L, character(0), "fit", "karst")
ok(r$status == 1L && any(grepl("contradicts the design tables", r$out)), "a task table whose 'development' row names a sealed id is refused at the start (nothing read)")

cat("== 6. failed-row lists and resources on the dry run (child processes) ==\n")
sfile <- file.path(tmp_out, "sacct.txt"); jfile <- file.path(tmp_out, "jobs.txt")
st_lines <- sprintf("900_%d|%s|8G|%s", fit_tab$task, ifelse(grepl("stub-oom", fit_tab$row_id), "FAILED", ifelse(grepl("stub-guard", fit_tab$row_id), "FAILED", ifelse(grepl("stub-bad", fit_tab$row_id), "FAILED", "COMPLETED"))),
                    ifelse(grepl("stub-oom", fit_tab$row_id), "4:0", ifelse(grepl("stub-guard", fit_tab$row_id), "5:0", ifelse(grepl("stub-bad", fit_tab$row_id), "1:0", "0:0"))))
writeLines(st_lines, sfile); writeLines("900\t0\t1", jfile)
o <- suppressWarnings(system2("Rscript", c(file.path(study, "R", "kn_run2_missing.R"), file.path(tdir, "dry_run2_fit.tsv"), sfile, jfile, "--label", "dry"), stdout = TRUE, stderr = TRUE,
                              env = c(paste0("KN_STUDY=", study), paste0("KN_OUT=", tmp_out))))
sm <- utils::read.delim(file.path(tmp_out, "run2", "failed", "dry_run2_fit__dry__summary.tsv"))
sm <- sm[sm$group == "all", ]
ok(is.null(attr(o, "status")) && sm$n_planned == nrow(fit_tab) && sm$n_guard_refusal == 1L && isTRUE(sm$stop) && sm$n_oom_pending == 1L && sm$n_error_recorded == 2L &&
   file.exists(file.path(tmp_out, "run2", "failed", "dry_run2_fit__dry__errors.tsv")),
   sprintf("kn_run2_missing.R on the dry fit table: %d rows, 2 recorded errors, 1 OOM pending (exit 4 -> 128G), 1 guard refusal -> STOP", nrow(fit_tab)))
cat(paste0("   | ", utils::tail(o, 6)), sep = "\n")
o <- suppressWarnings(system2("Rscript", c(file.path(study, "R", "kn_run2_resources.R"), file.path(tdir, "dry_run2_fit.tsv"), "--label", "dry"), stdout = TRUE, stderr = TRUE,
                              env = c(paste0("KN_STUDY=", study), paste0("KN_OUT=", tmp_out))))
gr <- utils::read.delim(file.path(tmp_out, "run2", "resources", "dry_run2_fit__dry", "groups.tsv"))
envs <- list.files(file.path(tmp_out, "run2", "resources", "dry_run2_fit__dry"), pattern = "[.]env$")
ok(is.null(attr(o, "status")) && nrow(gr) >= 4L && length(envs) == nrow(gr) && all(gr$mem[gr$verdict == "ok"] %in% KR2$tiers), sprintf("kn_run2_resources.R: %d groups, one .env each", nrow(gr)))

o <- suppressWarnings(system2("Rscript", c(file.path(study, "R", "kn_run2_truth_counts.R"), file.path(tdir, "dry_run2_truth.tsv"), "--label", "dry"), stdout = TRUE, stderr = TRUE,
                              env = c(paste0("KN_STUDY=", study), paste0("KN_OUT=", tmp_out))))
tg <- utils::read.delim(file.path(tmp_out, "run2", "truth_counts", "dry", "groups.tsv")); pd <- utils::read.delim(file.path(tmp_out, "run2", "truth_counts", "dry", "per_dataset.tsv"))
ok(is.null(attr(o, "status")) && nrow(pd) == 2L && all(pd$n_large_all == c(tobj$summary$n_large_all, tobj2$summary$n_large_all)[match(pd$dataset_id, dsr$dataset_id[1:2])]) &&
   any(grepl("STOP (PLAN 13, ill-posed)", o, fixed = TRUE)) && any(grepl("consequence 4 (fit): not computed", o, fixed = TRUE)),
   "kn_run2_truth_counts.R: large-edge counts from the run records equal the truth objects; 2 data sets cannot reach 10/20 (STOP printed); consequence 4 refused on an incomplete set")
syn <- data.frame(base_seed = rep(1:12, each = 2), condition_id = "MD-G0p8-chr-x2", rate_id = rep(c("lit1", "lit3"), 12), truth_valid = TRUE,
                  ok_all = rep(c(TRUE, TRUE, TRUE, FALSE), 6), ok_obs = FALSE, ok_unobs = TRUE, stringsAsFactors = FALSE)
tc <- kn_run2_truth_counts(syn, km_level_groups)
c13 <- tc[tc$group == "chr" & tc$rate_set == "lit1-3" & tc$edge_set == "all", ]
ok(c13$n_datasets_usable == 18L && c13$n_base_usable == 12L && !c13$reachable && c13$judged && c13$levels_judged_here == "L1,L2,L4" &&
   tc$reachable[tc$group == "chr" & tc$rate_set == "lit1-3" & tc$edge_set == "unobs"] && !tc$reachable[tc$group == "chr" & tc$rate_set == "lit1-3" & tc$edge_set == "obs"],
   "count rule: 12 base landscapes but 18 data sets is not reachable (20 needed); 24 and 12 is; the chr cell is judged for L1, L2 and L4")

cat(sprintf("\n%d passed, %d failed\n", n_ok, fails))
if (fails) quit(status = 1L)
