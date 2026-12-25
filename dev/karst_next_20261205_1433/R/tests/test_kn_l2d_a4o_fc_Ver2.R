# L2D-A4o fix1: Ver2 of test_kn_l2d_a4o_fc.R (sha256 9885b279b8878dcc425774cb52bddb17c0d5d5ff43dfbb8a4175e5e6268c388f), step L2D_A4_1.2a_fix; changes against it are marked `L2D-A4o fix1`.
# test_kn_l2d_a4o_fc_Ver2.R -- the forecast side of stage 1 of amendment 4 (line L2d, step 1.2 part a) on the synthetic mirror left by test_kn_l2d_a4o_fits_Ver2.R (run that first): the task tables, the forecasts   # L2D-A4o fix1
# of the four forms with the real task script and engine (alfakR of this machine, a small test population), the probe, the per-forecast checks, the comparison with "stored" forecasts, the classification.
# Package E's members are made here on the same made-up data: the default fits and K0 with package E's own plug-ins, T as a hand-made record. Every mode runs in a fresh process.
# The small engine population is a test switch of package E; the test writes the real settings back into each record before the checks read it (check (b) asks for them).
#   Rscript R/tests/test_kn_l2d_a4o_fc_Ver2.R   # L2D-A4o fix1
a_ <- commandArgs(FALSE)
source(file.path(dirname(normalizePath(sub("^--file=", "", a_[grep("^--file=", a_)]))), "kn_l2d_a4o_test_mirror.R"))
Sys.setenv(KN_STUDY = study)
source(file.path(study, "R", "kn_e2_lib.R"))          # KE2$abm (the engine settings of record)

base <- file.path(Sys.getenv("KN_L2D_A4O_TEST_SCRATCH", file.path(study, "results_local", "l2d_a4o_dev")))
src <- file.path(base, "t_fits")
if (!file.exists(file.path(src, "results_hpc", "l2d", LAB, "tables", "tasks_l2d_a4o_rest.tsv"))) { cat("FAIL run R/tests/test_kn_l2d_a4o_fits_Ver2.R first\n"); quit(status = 1L) }   # L2D-A4o fix1
# a fresh copy of that mirror, so that this test can be run again; the R files and the library are taken anew
ms <- file.path(base, "t_fc"); unlink(ms, recursive = TRUE); dir.create(ms); invisible(file.copy(list.files(src, full.names = TRUE), ms, recursive = TRUE)); ms <- normalizePath(ms)
invisible(file.copy(list.files(file.path(study, "R"), pattern = "\\.(R|patch)$", full.names = TRUE), file.path(ms, "R"), overwrite = TRUE))
rel <- function(f) sub(paste0(ms, "/"), "", f, fixed = TRUE)
root <- file.path("results_hpc", "l2d", LAB); aroot <- file.path(ms, root); tabs <- file.path(root, "tables")
run2 <- file.path(ms, "results", "run2"); s6 <- file.path("results_hpc", "l2d", "l2d_s6_20261220")
s1 <- file.path("results_hpc", "l2d", "l2d_20261217b"); missing <- file.path("results_hpc", "a4_cov_missing.tsv")
small <- c("KN_L2D_TEST=1", "KN_L2D_TEST_SMALL=1"); pin <- file.path(ms, "lib_alfak_dev_f93b2d2"); form <- form_lib(ms)
rec_file <- function(r, base) kn_run2_out_file(base, r)
set_run <- function(f, item, value) { x <- read_tsv(paste0(f, ".run.tsv")); x$value[x$item == item] <- value; kn_run2_write_tsv_plain(x, paste0(f, ".run.tsv")) }
run_value <- function(f, item) { x <- read_tsv(paste0(f, ".run.tsv")); x$value[x$item == item][1L] }
edit_rec <- function(f, fn) { x <- fn(readRDS(f)); saveRDS(x, f); set_run(f, "result_sha256", sha(f)); invisible(x) }
# the real engine settings in place of the test population
fix_engine <- function(files) for (f in files) if (file.exists(f) && !is.null(readRDS(f)$engine)) edit_rec(f, function(x) { x$engine$settings <- KE2$abm; x$engine$test_override <- FALSE; x })
# change a record (file and run record), evaluate, restore
with_rec <- function(f, fn = identity, node = NULL, code) {
  keep <- paste0(c(f, paste0(f, ".run.tsv")), ".keep"); invisible(file.copy(c(f, paste0(f, ".run.tsv")), keep, overwrite = TRUE))
  on.exit({ invisible(file.copy(keep, c(f, paste0(f, ".run.tsv")), overwrite = TRUE)); unlink(keep) })
  edit_rec(f, fn); if (!is.null(node)) set_run(f, "node", node)
  code
}
fc_env <- function(method = "karst", out_root = run2, a4o = aroot) c("KN_RUN2_KIND=forecast", paste0("KN_RUN2_METHOD=", method), "KN_RUN2_PLUGINS=R/kn_l2d_a4o_fc_plugins.R", paste0("KN_RUN2_OUT=", out_root),
  paste0("KN_RUN2_DATASETS=", file.path(ms, "results", "datasets")), paste0("KN_L2D_A4O_FC=", a4o), "KN_E2_TEST_ENGINE_POP=2000")
fc_run <- function(table, task, method = "karst") run_r(ms, "kn_l2d_a4o_fc_task.R", c(table, as.character(task)), fc_env(method), pin)

cat("== 1. package E's members on the made-up data (its own plug-ins)\n")
bt <- read_tsv(file.path(ms, "results_hpc", "baseline_fit.tsv"))
e <- run_table(ms, "kn_run2_task.R", "results_hpc/baseline_fit.tsv", fit_env(ms, run2, "R/kn_e2_plugins.R"), form)
ok(all(vapply(e, `[[`, 0L, "status") == 0L), paste("the default fits:", nrow(bt), "rows exit 0"))
d <- id_rows(); d$group <- FR$group
k0 <- kn_run2_finish(list(kn_run2_rows(d, "forecast", "E2-baseline", "karst", "default", "none"), kn_run2_rows(d[d$rate_id != "r1", ], "forecast", "E2-baseline", "karst", "oracle", "none")))
kn_run2_write_tsv_plain(k0, file.path(ms, "results_hpc", "baseline_fc.tsv"))
e <- run_table(ms, "kn_run2_task.R", "results_hpc/baseline_fc.tsv", c("KN_RUN2_KIND=forecast", "KN_RUN2_METHOD=karst", "KN_RUN2_PLUGINS=R/kn_e2_plugins.R", paste0("KN_RUN2_OUT=", run2), paste0("KN_RUN2_DATASETS=", file.path(ms, "results", "datasets")), "KN_E2_TEST_ENGINE_POP=2000"), character())
st <- vapply(e, `[[`, 0L, "status")
ok(all(st == 0L), paste("K0: the forecasts of the default fits exit 0", if (any(st != 0L)) show_tail(e[[which(st != 0L)[1L]]]) else ""))
fix_engine(vapply(seq_len(nrow(k0)), function(i) rec_file(k0[i, ], run2), ""))
for (i in seq_len(nrow(FR))) {
  dsf <- file.path(ms, "results", "datasets", "syn_gen", paste0(FR$dataset_id[i], ".rds"))
  row <- list(kind = "forecast", method = "ref_true_landscape", rate_id = FR$rate_id[i], row_id = kn_run2_fc_id(FR$dataset_id[i], "ref_true_landscape", "both", "none"))
  f <- kn_run2_out_file(run2, row); dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE); saveRDS(list(hand = TRUE), f)
  writeLines(c("item\tvalue", "status\tok", paste0("result_sha256\t", sha(f)), paste0("cmp:input_sha256:dataset\t", sha(dsf)), "node\tn0"), paste0(f, ".run.tsv"))
}

cat("== 2. the forecast task tables\n")
mk <- function(mode, extra = character(), r = root, env = small, libs = character()) run_r(ms, "kn_l2d_a4o_fc_make_tasks_Ver2.R", c(mode, "--l2d-root", r, extra), env, libs)   # L2D-A4o fix1
r <- mk("fc", c("--s1-dir", s1, "--missing", missing), env = "KN_L2D_TEST=1")
ok(r$status == 1L && grepl("2,304", r$out), "fc without the small-table switch: the counts are asserted")
r <- mk("fc", c("--s1-dir", s1, "--missing", "results_hpc/none.tsv"))
ok(r$status == 1L && grepl("list of missing rows is absent", r$out), "fc: an absent list of missing rows is a stop (an empty list is a file)")
r <- mk("fc", c("--s1-dir", s1, "--missing", missing), r = "results_hpc/l2d/l2d_s6_20261220")
ok(r$status == 1L && grepl("not a label folder", r$out), "fc: a label of another stage is refused")
r <- mk("fc", c("--s1-dir", s1, "--missing", missing))
first <- file.path(tabs, "tasks_l2d_a4o_fc_first.tsv"); rest <- file.path(tabs, "tasks_l2d_a4o_fc_rest.tsv")
ok(r$status == 0L && file.exists(file.path(ms, first)) && file.exists(file.path(ms, rest)) && grepl("list of missing alfak rows is empty", r$out) && !length(list.files(file.path(ms, tabs), "fc_alfak")),
   paste("fc: first and rest written; the empty list of missing rows makes no alfak table and says so", if (r$status) show_tail(r) else ""))
tf <- read_tsv(file.path(ms, first)); tr <- read_tsv(file.path(ms, rest)); tb <- rbind(tf, tr)
ff <- read_tsv(file.path(ms, tabs, "tasks_l2d_a4o_first.tsv"))
ok(nrow(tf) == 12L && nrow(tr) == 24L && setequal(tf$fit_ids, ff$row_id), "one forecast per fit, the same split as the fit tables")
ok(all(tb$seed_key == paste0("E1|forecast_abm|", tb$dataset_id)) && all(tb$base_seed[tb$dataset_id == "syn_ds_a"] == "100000") && sum(tb$dataset_id == "syn_ds_c") == 4L && all(tb$arm[tb$dataset_id == "syn_ds_c"] == "both"),
   "seeds of package E's forecasts; base seed as text; one run for both arms at r1")
r <- mk("fc", c("--s1-dir", s1, "--missing", missing))
ok(r$status == 1L && grepl("exists already", r$out), "fc: an existing table is never overwritten")

cat("== 3. the forecast task script: refusals and the code hash\n")
r <- run_r(ms, "kn_l2d_a4o_fc_task.R", c("--code-hash", "forecast", "karst", "R/kn_l2d_a4o_fc_plugins.R"), libs = pin)
lines <- strsplit(r$out, "\n")[[1L]]
ok(r$status == 0L && grepl("^[0-9a-f]{64}$", lines[1L]) && all(paste("code_file", c("R/kn_l2d_a4o_fc_lib.R", "R/kn_l1e_fc_lib.R", "R/kn_e2_forecast.R")) %in% lines), paste("--code-hash: the combined hash and the code files", if (r$status) show_tail(r) else ""))
r <- run_r(ms, "kn_l2d_a4o_fc_task.R", c(first, "1"), fc_env(), character())
ok(r$status == 1L && grepl("lib_alfak_dev_f93b2d2", r$out), "without the pinned engine library: refused")
r <- run_r(ms, "kn_l2d_a4o_fc_task.R", c(first, "1"), fc_env(), c(pin, form))
ok(r$status == 1L && grepl("stage library", r$out), "a stage library on the library path: refused")
r <- run_r(ms, "kn_l2d_a4o_fc_task.R", c(first, "1"), fc_env(a4o = file.path(run2, "l2d_a4own_20261223")), pin)
ok(r$status == 1L && grepl("KN_L2D_A4O_FC", r$out), "a write root outside results_hpc/l2d/ is refused")
r <- run_r(ms, "kn_l2d_a4o_fc_task.R", c(first, "1"), fc_env(a4o = file.path(ms, "results_hpc", "l2d", "l2d_s6_20261220")), pin)
ok(r$status == 1L && grepl("KN_L2D_A4O_FC", r$out), "a label of another stage as write root is refused")
r <- run_r(ms, "kn_l2d_a4o_fc_task.R", c(first, "1"), c(fc_env(), "KN_SUPERSEDE=1"), pin)
ok(r$status != 0L && grepl("KN_SUPERSEDE", r$out), "KN_SUPERSEDE is refused")

cat("== 4. the probe\n")
r <- mk("probe", c("--run2-root", run2), libs = form)
probe <- file.path(tabs, "tasks_l2d_a4o_fc_probe.tsv")
ok(r$status == 0L && file.exists(file.path(ms, probe)), paste("make probe: written", if (r$status) show_tail(r) else ""))
pt <- read_tsv(file.path(ms, probe))
cells <- unique(paste(tb$variant, tb$group, tb$rate_id, tb$arm))
ok(setequal(paste(pt$variant, pt$group, pt$rate_id, pt$arm), cells) && !anyDuplicated(paste(pt$variant, pt$group, pt$rate_id, pt$arm)) && !any(pt$dataset_id == "syn_ds_e") && all(table(pt$variant) == length(cells) / 4),
   "one row per form in every kind of cell, U1 included; the data set without a map is not eligible")
ps <- lapply(as.integer(pt$task), function(t) fc_run(probe, t))
st <- vapply(ps, `[[`, 0L, "status")
ok(all(st == 0L), paste("the probe's forecasts exit 0", if (any(st != 0L)) show_tail(ps[[which(st != 0L)[1L]]]) else ""))
pfiles <- vapply(seq_len(nrow(pt)), function(i) rec_file(pt[i, ], aroot), "")
fix_engine(pfiles)
jobs <- file.path(tabs, "jobs.txt"); states <- file.path(tabs, "states.txt")
write_slurm <- function(n, state = rep("COMPLETED", n), exit = rep("0:0", n)) { writeLines(sprintf("700_%d|%s|8G|%s", seq_len(n), state, exit), file.path(ms, states)); writeLines("700\t0\t1", file.path(ms, jobs)) }
chk <- function(mode, extra = character(), libs = form) run_r(ms, "kn_l2d_a4o_fc_checks_Ver2.R", c(mode, "--l2d-root", root, "--run2-root", run2, extra), env = small, libs = libs)   # L2D-A4o fix1
probe_out <- file.path(ms, tabs, "l2d_a4o_fc_probe.tsv")
pchk <- function() { unlink(probe_out); chk("probe", c("--tasks", probe, "--states", states, "--jobs", jobs)) }
write_slurm(nrow(pt))
r <- pchk()
ok(r$status == 0L && file.exists(probe_out) && all(read_tsv(probe_out)$pass == "TRUE"), paste("probe: every row passes (identity (a), the fit's map, (b), (c) against K0)", if (r$status) show_tail(r, 900L) else ""))
px <- read_tsv(probe_out)
ok(all(is.na(px$rule_ok[pt$variant == "F-L2d-U1"])) && all(px$rule_ok[pt$variant == "F-L2d-U3"] == "TRUE") && all(px$id_c == "TRUE") && all(px$id_b == "TRUE"), "the outside rule is asked of U3 and U4 only; (b) and (c) evaluated on every row")
s <- rep("COMPLETED", nrow(pt)); x <- rep("0:0", nrow(pt)); s[2L] <- "FAILED"; x[2L] <- "1:0"; write_slurm(nrow(pt), s, x); r <- pchk()
ok(r$status == 1L && grepl("STOP S-A4-2", r$out), "a probe task that did not complete stops"); write_slurm(nrow(pt))
r <- with_rec(pfiles[1L], function(z) { z$map$k[1L] <- "9.9.9.9.9"; z }, code = pchk())
ok(r$status == 1L && grepl("STOP S-A4-6", r$out), "a probe map with other karyotypes than the default's is S-A4-6")
r <- pchk(); ok(r$status == 0L, "restored: the probe passes again (its table is the one the arrays wait for)")

cat("== 5. the arrays; outcomes that are recorded\n")
fr <- run_table(ms, "kn_l2d_a4o_fc_task.R", first, fc_env(), pin)
ok(all(vapply(fr, `[[`, 0L, "status") == 0L) && any(vapply(fr, function(z) grepl("EXISTS, not rerun", z$out), NA)), "the first array: exit 0; a row already made by the probe is verified and not run again")
ffiles <- vapply(seq_len(nrow(tf)), function(i) rec_file(tf[i, ], aroot), ""); fix_engine(ffiles)
# three recorded outcomes on single rows of the rest table: a fit with a recorded error, a fit without a map, a map with no start cell
pick <- function(ds, v, arm) which(tr$dataset_id == ds & tr$variant == v & tr$arm == arm)
fit_of <- function(i) kn_run2_out_file(aroot, list(kind = "fit", method = "karst", rate_id = tr$rate_id[i], row_id = tr$fit_ids[i]))
once <- function(i, fn) with_rec(fit_of(i), fn, code = { f <- rec_file(tr[i, ], aroot); unlink(c(f, paste0(f, ".run.tsv"))); r <- fc_run(rest, tr$task[i]); z <- if (r$status == 0L) readRDS(f) else NULL; unlink(c(f, paste0(f, ".run.tsv"))); list(r = r, rec = z) })
k <- pick("syn_ds_d", "F-L2d-U3", "oracle"); g <- rec_file(tr[k, ], aroot)
if (file.exists(g)) { before <- sha(g); r <- with_rec(fit_of(k), function(z) { z$message <- "changed"; z }, code = fc_run(rest, tr$task[k]))
  ok(r$status == 1L && grepl("does not match the current task", r$out) && identical(sha(g), before), "a forecast record whose fit has changed since is neither kept silently nor overwritten") } else ok(FALSE, "the probe's record of that row is missing")
o <- once(pick("syn_ds_d", "F-L2d-U3", "oracle"), function(z) { z$status <- "error"; z$message <- "made-up fit error"; z$map <- NULL; z })
ok(o$r$status == 0L && all(grepl("^fit failed: made-up fit error", o$rec$status)), "a fit with a recorded error: a recorded outcome of the forecast")
o <- once(pick("syn_ds_d", "F-L2d-U3", "oracle"), function(z) { z$map$k <- paste0("9.9.9.9.", seq_along(z$map$k)); z })
ok(o$r$status == 0L && all(o$rec$status == "no start cell on the map"), "a map with no start cell: a recorded outcome")
rr <- run_table(ms, "kn_l2d_a4o_fc_task.R", rest, fc_env(), pin)
ok(all(vapply(rr, `[[`, 0L, "status") == 0L), "the rest array: exit 0")
rfiles <- vapply(seq_len(nrow(tr)), function(i) rec_file(tr[i, ], aroot), ""); fix_engine(rfiles)
low <- tr$dataset_id == "syn_ds_e"
ok(all(vapply(rfiles[low], function(f) all(grepl("^fit has no map", readRDS(f)$status)), NA)), "a fit without a map: `fit has no map` recorded")

cat("== 6. the per-forecast checks\n")
pc <- function() { unlink(file.path(ms, tabs, "l2d_a4o_fc_perfc.tsv")); chk("perfc") }
r <- pc()
x <- if (r$status == 0L) read_tsv(file.path(ms, tabs, "l2d_a4o_fc_perfc.tsv")) else NULL
ok(r$status == 0L && nrow(x) == 36L, paste("perfc: (a), (b), (c) and map_outside_Rd hold on every row", if (r$status) show_tail(r, 900L) else ""))
ok(!is.null(x) && sum(x$id_c %in% "TRUE") >= 28L && all(x$map_outside_Rd[x$dataset_id != "syn_ds_e"] == "0"), "(c) is evaluated on the rows with a map; map_outside_Rd 0 read from the fits")
i <- which(tr$dataset_id == "syn_ds_b")[1L]
r <- with_rec(rfiles[i], function(z) { z$map$k[1L] <- "9.9.9.9.9"; z }, code = pc())
ok(r$status == 1L && grepl("STOP S-A4-6", r$out), "other karyotypes than the default's: S-A4-6")
g <- fit_of(i); keep <- readRDS(g)
r <- with_rec(rfiles[i], function(z) z, code = { edit_rec(g, function(z) { z$extra$map_outside_Rd <- 2L; z }); z <- pc(); saveRDS(keep, g); set_run(g, "result_sha256", sha(g)); z })
ok(r$status == 1L && grepl("STOP S-A4-6", r$out), "a fit with a karyotype outside R_d: S-A4-6")
r <- with_rec(rfiles[i], function(z) { z$beta_forecast <- z$beta_forecast * 2; z }, code = pc())
ok(r$status == 1L && grepl("STOP S-A4-2", r$out) && grepl("b1", r$out), "another forecast rate: check (b) fails, S-A4-2")
r <- pc(); ok(r$status == 0L, "restored: the per-forecast checks pass")

cat("== 7. the comparison with stored forecasts\n")
cmp_i <- which(tf$variant != "F-L2d-U1")
for (i in cmp_i) { a <- ffiles[i]; b <- rec_file(tf[i, ], file.path(ms, s6)); dir.create(dirname(b), recursive = TRUE, showWarnings = FALSE); invisible(file.copy(c(a, paste0(a, ".run.tsv")), c(b, paste0(b, ".run.tsv")), overwrite = TRUE)) }
here_node <- run_value(ffiles[1L], "node")
kinds <- file.path(tabs, "kinds_fc.tsv")
kn_run2_write_tsv_plain(data.frame(node = c(here_node, "nodeOther", "nodeUnknown"), kind = c("K1", "K2", "unknown")), file.path(ms, kinds))
cmpf <- file.path(ms, tabs, "l2d_a4o_fc_compare.tsv")
cmp <- function() { unlink(c(cmpf, file.path(ms, tabs, "l2d_a4o_fc_rerun_rows.tsv"))); chk("compare", c("--s6-root", s6, "--node-kinds", kinds)) }
r <- chk("nodes", c("--s6-root", s6))
ok(r$status == 0L && nrow(read_tsv(file.path(ms, tabs, "l2d_a4o_fc_compare_nodes.tsv"))) == 18L, paste("nodes: new and stored node of the nine rows of U3, U4a, U4b", if (r$status) show_tail(r) else ""))
r <- cmp()
y <- if (file.exists(cmpf)) read_tsv(cmpf) else NULL
ok(r$status == 0L && !is.null(y) && nrow(y) == 9L && all(y$outcome == "equal") && all(y$maps == "identical") && !any(y$variant == "F-L2d-U1"), paste("maps identical and forecasts equal; U1 is not compared", if (r$status) show_tail(r) else ""))
r <- run_r(ms, "kn_l2d_a4o_fc_checks_Ver2.R", c("compare", "--l2d-root", root, "--s6-root", "results_hpc/l2d/l2d_s3_20261218", "--node-kinds", kinds), libs = form)   # L2D-A4o fix1
ok(r$status == 1L && grepl("l2d_s6_20261220", r$out), "another stored folder than stage 6's is refused")
j <- cmp_i[1L]; sfile <- rec_file(tf[j, ], file.path(ms, s6))
bumpq <- function(z) { z$start_share <- z$start_share + 1e-12; z }
r <- with_rec(ffiles[j], bumpq, code = cmp())
ok(r$status == 1L && grepl("STOP S-A4-2", r$out) && read_tsv(cmpf)$outcome[1L] == "differ_same_kind", "a forecast that differs on the same kind of node fails")
r <- with_rec(ffiles[j], bumpq, "nodeUnknown", cmp())
ok(r$status == 1L && any(read_tsv(cmpf)$outcome == "differ_unknown_kind"), "a difference with an unknown kind fails")
sfit <- kn_run2_out_file(file.path(ms, s6), list(kind = "fit", method = "karst", rate_id = tf$rate_id[j], row_id = tf$fit_ids[j]))
r <- with_rec(sfit, function(z) { z$map$mean[1L] <- z$map$mean[1L] + 1e-9; z }, code = cmp())
ok(r$status == 0L && sum(read_tsv(cmpf)$outcome == "maps_within_not_compared") == 1L, "fit maps within 1e-8: the row is counted, not compared")
r <- with_rec(sfit, function(z) { z$map$mean[1L] <- z$map$mean[1L] + 1e-3; z }, code = cmp())
ok(r$status == 1L && any(read_tsv(cmpf)$outcome == "fit_maps_differ"), "fit maps that differ fail")
# two kinds of node: one more run on the stored kind
keep <- paste0(c(ffiles[j], paste0(ffiles[j], ".run.tsv"), sfile, paste0(sfile, ".run.tsv")), ".keep")
invisible(file.copy(c(ffiles[j], paste0(ffiles[j], ".run.tsv"), sfile, paste0(sfile, ".run.tsv")), keep, overwrite = TRUE))
set_run(sfile, "node", "nodeOther"); edit_rec(ffiles[j], bumpq)
r <- cmp()
ok(r$status == 1L && grepl("PENDING", r$out) && !grepl("STOP", r$out) && nrow(read_tsv(file.path(ms, tabs, "l2d_a4o_fc_rerun_rows.tsv"))) == 1L, "a difference between two kinds waits for one more run")
r <- mk("rerun")
rerun <- file.path(tabs, "tasks_l2d_a4o_fc_rerun.tsv")
ok(r$status == 0L && file.exists(file.path(ms, rerun)) && identical(read_tsv(file.path(ms, rerun))$write_sub, "rerun"), paste("make rerun: one row, written under rerun/", if (r$status) show_tail(r) else ""))
r <- fc_run(rerun, 1L)
g <- rec_file(tf[j, ], file.path(aroot, "rerun"))
ok(r$status == 0L && file.exists(g) && !grepl("EXISTS", r$out), "the one more run writes its own record under <label>/rerun/")
fix_engine(g); set_run(g, "node", "nodeOther")
unlink(file.path(ms, tabs, c("l2d_a4o_fc_compare_after_rerun.tsv", "l2d_a4o_fc_rerun_rows_after_rerun.tsv")))
r <- chk("compare", c("--s6-root", s6, "--node-kinds", kinds))
after <- file.path(ms, tabs, "l2d_a4o_fc_compare_after_rerun.tsv")
ok(r$status == 0L && file.exists(after) && sum(read_tsv(after)$outcome == "equal_after_rerun") == 1L && file.exists(cmpf), paste("after the one more run: equal on the stored kind; the first tables are kept", if (r$status) show_tail(r) else ""))
r <- with_rec(g, bumpq, "nodeOther", { unlink(after); chk("compare", c("--s6-root", s6, "--node-kinds", kinds)) })
ok(r$status == 1L && any(read_tsv(after)$outcome == "rerun_differs"), "a one-more-run that differs fails")
invisible(file.copy(keep, c(ffiles[j], paste0(ffiles[j], ".run.tsv"), sfile, paste0(sfile, ".run.tsv")), overwrite = TRUE)); unlink(keep)

cat("== 8. the classification of a forecast table\n")
cls <- function(tab) { Sys.sleep(1.1); chk("classify", c("--tasks", tab, "--states", states, "--jobs", jobs), libs = character()) }
write_slurm(nrow(tr))
r <- cls(rest)
ok(r$status == 0L && grepl("24 planned|classification of", r$out), paste("classify rest: completed and recorded outcomes pass", if (r$status) show_tail(r, 900L) else ""))
i <- which(tr$variant == "F-L2d-U4a" & tr$dataset_id != "syn_ds_e")[1L]; f <- rfiles[i]
invisible(file.copy(c(f, paste0(f, ".run.tsv")), paste0(c(f, paste0(f, ".run.tsv")), ".keep"), overwrite = TRUE)); unlink(c(f, paste0(f, ".run.tsv")))
s <- rep("COMPLETED", nrow(tr)); x <- rep("0:0", nrow(tr)); s[as.integer(tr$task[i])] <- "FAILED"; x[as.integer(tr$task[i])] <- "1:0"; write_slurm(nrow(tr), s, x); r <- cls(rest)
ok(r$status == 1L && grepl("STOP S-A4-6", r$out) && grepl("F-L2d-U4a", r$out), "more than 5% final failures of one member")
invisible(file.copy(paste0(c(f, paste0(f, ".run.tsv")), ".keep"), c(f, paste0(f, ".run.tsv")), overwrite = TRUE)); unlink(paste0(c(f, paste0(f, ".run.tsv")), ".keep")); write_slurm(nrow(tr))
r <- with_rec(f, function(z) z, code = { set_run(f, "message", "engine error caught and recorded: made up"); cls(rest) })
ok(r$status == 1L && grepl("STOP S-A4-6", r$out), "more than 5% recorded engine errors where the default has none")

cat("== 9. the alfak rows: one forecast of each kind through the task script\n")
ds_tab <- id_rows(); ds_tab$group <- FR$group
dsr <- rbind(cbind(ds_tab[ds_tab$dataset_id == "syn_ds_a", ], arm = "oracle"), cbind(ds_tab[ds_tab$dataset_id == "syn_ds_b", ], arm = "default"))
kl <- new.env(); Sys.setenv(KN_STUDY = study); for (z in c("kn_l2d_a4o_fc_lib.R")) sys.source(file.path(study, "R", z), envir = globalenv())
sys.source(file.path(study, "R", "kn_l2d_a4o_fc_make_tasks_Ver2.R"), envir = kl); environment(kl$kl2f_make_alfak) <- kl   # L2D-A4o fix1
miss <- data.frame(dataset_id = c("syn_ds_a", "syn_ds_b"), arm = c("oracle", "default"), method = c("alfak-dev", "alfak-main"), need_fit = c(TRUE, FALSE), need_forecast = TRUE, stringsAsFactors = FALSE)
at <- list(`alfak-dev` = kl$kl2f_make_alfak(miss, dsr, "alfak-dev"), `alfak-main` = kl$kl2f_make_alfak(miss, dsr, "alfak-main"))
ok(identical(at[[1L]]$fit_from, "label") && identical(at[[2L]]$fit_from, "run2") && identical(at[[1L]]$variant, "none"), "a row that needed a fit reads the new label's fit, else package E's")
# the two fit records are copies of the default fit of the same row, under the alfak method's folder and id
for (m in names(at)) {
  p <- at[[m]]; from <- kn_run2_out_file(run2, list(kind = "fit", method = "karst", rate_id = p$rate_id, row_id = kn_run2_fit_id(p$dataset_id, "karst", p$arm, "default")))
  to <- kn_run2_out_file(if (p$fit_from == "label") aroot else run2, list(kind = "fit", method = m, rate_id = p$rate_id, row_id = p$fit_ids))
  dir.create(dirname(to), recursive = TRUE, showWarnings = FALSE); invisible(file.copy(c(from, paste0(from, ".run.tsv")), c(to, paste0(to, ".run.tsv")), overwrite = TRUE))
  tf_m <- file.path(tabs, basename(c(`alfak-dev` = "tasks_l2d_a4o_fc_alfak_dev.tsv", `alfak-main` = "tasks_l2d_a4o_fc_alfak_main.tsv")[[m]])); kn_run2_write_tsv_plain(p, file.path(ms, tf_m))
  r <- fc_run(tf_m, 1L, m)
  h <- rec_file(p, aroot)
  ok(r$status == 0L && file.exists(h) && all(readRDS(h)$status == "ok") && identical(readRDS(h)$fit_ids$fit_id, p$fit_ids), paste(m, "forecast from the", p$fit_from, "fit", if (r$status) show_tail(r) else ""))
}
r <- fc_run(file.path(tabs, "tasks_l2d_a4o_fc_alfak_dev.tsv"), 1L, "karst")
ok(r$status == 1L, "a row of another method than the array's is refused")

cat("== 10. the whole fc mode with missing rows (the mirror of the bigger frame)\n")
ms2 <- file.path(base, "t_alfak")
if (file.exists(file.path(ms2, "results_hpc", "a4_cov_missing.tsv"))) {
  invisible(file.copy(list.files(file.path(study, "R"), pattern = "\\.(R|patch)$", full.names = TRUE), file.path(ms2, "R"), overwrite = TRUE))
  lab2 <- "results_hpc/l2d/l2d_a4own_20261225"
  unlink(file.path(ms2, lab2), recursive = TRUE)                                     # this block can be run again
  r <- run_r(ms2, "kn_l2d_a4o_tasks.R", c("tasks", "--l2d-root", lab2, "--s1-dir", s1, "--s3-dir", "results_hpc/l2d/l2d_s3_20261218/tables", "--baseline", "results_hpc/baseline_fit.tsv"), small)
  writeLines(c("dataset_id\tgroup\trate_id\tarm\tmethod\tneed_fit\tneed_forecast", "syn_big_01\tiso\tlit1\toracle\talfak-dev\tTRUE\tTRUE", "syn_big_04\tchr\tr1\tboth\talfak-dev\tFALSE\tTRUE",
               "syn_big_02\tchr\tlit2\tdefault\talfak-main\tTRUE\tTRUE"), file.path(ms2, missing))
  r <- run_r(ms2, "kn_l2d_a4o_fc_make_tasks_Ver2.R", c("fc", "--l2d-root", lab2, "--s1-dir", s1, "--missing", missing), small)   # L2D-A4o fix1
  fa <- file.path(ms2, lab2, "tables", c("tasks_l2d_a4o_fc_alfak_dev.tsv", "tasks_l2d_a4o_fc_alfak_main.tsv"))
  ok(r$status == 0L && all(file.exists(fa)) && nrow(read_tsv(fa[1L])) == 2L && nrow(read_tsv(fa[2L])) == 1L, paste("fc with missing rows: the two alfak forecast tables", if (r$status) show_tail(r) else ""))
  m <- read_tsv(file.path(ms2, lab2, "tables", "tasks_l2d_a4o_fc_manifest.tsv"))
  ok(sum(m$role == "output") == 4L && any(m$role == "provisional" & m$file == "no"), "the manifest holds the four tables and `provisional no`")
} else ok(FALSE, "the mirror t_alfak of test_kn_l2d_a4o_fits_Ver2.R is missing")   # L2D-A4o fix1
done_tests()
