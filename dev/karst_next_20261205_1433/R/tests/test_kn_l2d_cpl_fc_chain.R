# test_kn_l2d_cpl_fc_chain.R -- the WHOLE chain of stage C's forecast side (step C.F3 of line L2d) in fresh `Rscript --vanilla` processes, as the jobs call them, on a made-up mirror of the real shape (R/tests/kn_l2d_cpl_fc_mirror.R):
# the task tables (check, references, forms, units), the references T (the PATCHED simulators and real family-C landscapes), the checks C1 to C4, the probe, the forecasts of the five forms (the pinned engine, a small test population),
# the classification of every table, the unit step of every data set and the table step: rows F, both trends, the headroom per level and the numbers of 5.6 printed. Five levels, without and with the event, the hinge twin, both simulators, one arm.
# Special cases (by data set number): 5 no map in any fit, 9 a start cell missing on the map, 14 every fit failed, 20 a truth not valid at the longest horizon. The reference that fails inside the call is a second, small run (the end of this file).
#   Rscript R/tests/test_kn_l2d_cpl_fc_chain.R      (KN_L2D_CHAIN_BASES = the number of bases, default 6; KN_L2D_CPLFC_SCRATCH names the scratch folder)
args_ <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args_[grep("^--file=", args_)])))
study <- normalizePath(file.path(here, "..", ".."))
Sys.setenv(KN_STUDY = study)
SCR <- Sys.getenv("KN_L2D_CPLFC_SCRATCH", file.path(study, "results_local", "l2d_cpl_fc_dev", "chain"))
nb <- as.integer(Sys.getenv("KN_L2D_CHAIN_BASES", "6"))
rscript <- file.path(R.home("bin"), "Rscript")
n_ok <- 0L; fails <- 0L
ok <- function(cond, msg) { p <- isTRUE(cond); cat(if (p) "PASS " else "FAIL ", msg, "\n", sep = ""); if (p) n_ok <<- n_ok + 1L else fails <<- fails + 1L; invisible(p) }
`%||%` <- function(a, b) if (is.null(a)) b else a
suppressPackageStartupMessages(library(digest))
for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_measures.R", "kn_forecast_measures.R", "kn_e4_lib.R", "kn_e2_lib.R", "kn_run2_truth_lib.R", "kn_l2d_cpl_prefit_Ver2.R", "kn_l2d_cpl_fc_lib.R", "kn_l2d_cpl_fc_units.R"))
  source(file.path(study, "R", f))
seed_of <- function(...) strtoi(substr(digest::digest(paste(..., collapse = "|"), algo = "md5"), 1L, 6L), 16L)
source(file.path(here, "kn_l2d_cpl_fc_mirror.R"))
resume <- nzchar(Sys.getenv("KN_L2D_CHAIN_RESUME", ""))            # a rerun of the last steps on the mirror of an earlier run (a test aid)
ms <- file.path(SCR, "ms"); if (!resume) { unlink(SCR, recursive = TRUE); dir.create(SCR, recursive = TRUE) }
n_ds <- nb * 11L
t_start <- Sys.time()
if (!resume) { mirror_study(ms, study, n_ds, 11L)
  W <- mirror_world(study, ms, bases = 160000L + seq_len(nb), special = list(`5` = "nomap", `9` = "nostart", `14` = "failed", `20` = "invalid")) } else W <- list(ds = utils::read.delim(file.path(ms, "design", "tables", "l2d_cpl_datasets.tsv"), stringsAsFactors = FALSE), root = file.path(ms, "results_hpc", "l2d", MIRROR_LABEL))
ok(nrow(W$ds) == n_ds, sprintf("the mirror: %d data sets (%d bases, 11 conditions), %d of the timing stage; built in %.0f s", n_ds, nb, sum(W$ds$stage == "timing"), as.numeric(difftime(Sys.time(), t_start, units = "secs"))))
root <- W$root; L <- MIRROR_LABEL; tabs <- file.path(root, "tables"); run2 <- file.path(ms, "run2"); dir.create(run2, recursive = TRUE, showWarnings = FALSE)
alfak_real <- normalizePath(system.file(package = "alfakR"))
base_env <- c("KN_STUDY=", paste0("KN_RUN2_OUT=", run2), paste0("KN_EXTRA_ALLOWED=", alfak_real, ":", file.path(ms, "lib_alfak_dev_f93b2d2")))
fresh <- function(script, args = character(), env = character()) {
  o <- suppressWarnings(system2(rscript, c("--vanilla", shQuote(file.path(ms, "R", script)), vapply(args, shQuote, "")), stdout = TRUE, stderr = TRUE, env = c(base_env, env)))
  list(out = paste(o, collapse = "\n"), status = as.integer(attr(o, "status") %||% 0L))
}
task_env <- function(method, extra = character()) c(paste0("R_LIBS=", file.path(ms, "lib_alfak_dev_f93b2d2")), "KN_RUN2_KIND=forecast", paste0("KN_RUN2_METHOD=", method), "KN_RUN2_PLUGINS=R/kn_l2d_cpl_fc_plugins.R", paste0("KN_L2D_CPL_OUT=", root),
                                                  "KN_MEM_TIER=8G", paste0("RVSIM_LIB=", file.path(ms, "lib_l2d_cpl_rvsim")), paste0("KN_CPL_CODE=", file.path(ms, "lib_l2d_cpl_code")), extra)
D <- file.path("design", "tables"); mt_args <- function(kind, ...) c(kind, "--l2d-root", root, "--datasets", file.path(ms, D, "l2d_cpl_datasets.tsv"), "--populations", file.path(ms, D, "l2d_cpl_populations.tsv"), ...)
# the protocol file of note 6 (written before the first check or array): every code file the scripts source, the patched build, the data-set table and the task tables, by sha256
write_protocol <- function() {
  rel <- unique(c(kl2f_code_files("units"), kl2f_code_files("score"), kl2f_code_files("refcheck"), "lib_l2d_cpl_code/BUILD.tsv", "lib_l2d_cpl_rvsim/rvsim/sources.tsv", file.path("design", "tables", "l2d_cpl_datasets.tsv"),
                  file.path("results_hpc", "l2d", L, "tables", list.files(tabs, pattern = "^tasks_l2d_cpl_fc_(ref_first|ref_main|fc_first|fc_first_u4|fc_main|fc_main_u4)\\.tsv$"))))
  writeLines(paste0(vapply(file.path(ms, rel), function(f) digest::digest(file = f, algo = "sha256"), ""), "  ", rel), file.path(root, "protocol_fc_sha256.txt"))
}
# the usage files a classification or a probe reads (the Slurm evidence): every task of the table COMPLETED 0:0 in one array
fake_usage <- function(kind, n) {
  dir.create(file.path(root, "usage"), showWarnings = FALSE); stem <- file.path(root, "usage", paste0(sub("\\.tsv$", "", KL2F$tables[[kind]]), "__t1"))
  writeLines(sprintf("9000001_%d|COMPLETED|8Gn|0:0", seq_len(n)), paste0(stem, "__states.txt")); writeLines("9000001\t0\t1", paste0(stem, "__jobs.txt")); c(states = paste0(stem, "__states.txt"), jobs = paste0(stem, "__jobs.txt"))
}
run_rows <- function(kind, method, label) {
  t <- tb(kind); res <- vapply(seq_len(nrow(t)), function(i) { r <- fresh("kn_l2d_cpl_fc_task.R", c(file.path(tabs, KL2F$tables[[kind]]), t$task[i]), task_env(method)); if (r$status != 0L) cat(sprintf("task %s %s: %s\n", kind, t$task[i], r$out)); r$status }, 0L)
  ok(all(res == 0L), sprintf("%s: %d task(s) of %s each exit 0", label, length(res), KL2F$tables[[kind]])); invisible(res)
}
tb <- function(k) utils::read.delim(file.path(tabs, KL2F$tables[[k]]), stringsAsFactors = FALSE, colClasses = "character")
rc_env <- task_env("ref_true_landscape")[-c(2:5)]
rc_args <- function(slot, ...) c("--l2d-root", root, "--units-table", file.path(tabs, KL2F$tables[["units"]]), "--slot", slot, ...)
if (!resume) {
# ---- 1. the task tables (the split guard active, as the job calls it)
st <- vapply(c("ref_first", "ref_main", "fc_first", "fc_first_u4", "fc_main", "fc_main_u4", "units"), function(k) { r <- fresh("kn_l2d_cpl_fc_make_tasks.R", mt_args(k)); if (r$status != 0L) cat(r$out, "\n"); r$status }, 0L)
ok(all(st == 0L), "make-tasks ref_first, ref_main, fc_first, fc_first_u4, fc_main, fc_main_u4 and units each exit 0 (the counts of option B in the mirror's size asserted)")
n_rows <- vapply(names(KL2F$tables)[names(KL2F$tables) != "check" & names(KL2F$tables) != "probe"], function(k) nrow(tb(k)), 0L)
ok(n_rows[["ref_first"]] == 11L && n_rows[["ref_main"]] == n_ds - 11L && n_rows[["fc_first"]] == 33L && n_rows[["fc_first_u4"]] == 22L && n_rows[["units"]] == n_ds, sprintf("the tables: T on %d + %d data sets, forms %d + %d (slot 1), units %d", n_rows[["ref_first"]], n_rows[["ref_main"]], n_rows[["fc_first"]], n_rows[["fc_first_u4"]], n_rows[["units"]]))
write_protocol()
# ---- 2. the references T, one task each (the patched simulators; the pinned engine)
run_rows("ref_first", "ref_true_landscape", "references of slot 1")
rc1 <- fresh("kn_l2d_cpl_fc_refcheck.R", rc_args("first"), rc_env); cat(rc1$out, "\n"); ok(rc1$status == 0L, "the checks C1 to C4 on every T of slot 1 (patched simulators loaded, the protocol file compared): exit 0")
run_rows("ref_main", "ref_true_landscape", "references of the other slots")
rc2 <- fresh("kn_l2d_cpl_fc_refcheck.R", rc_args("all", "--part", "1", "--of", "1"), rc_env); cat(rc2$out, "\n"); ok(rc2$status == 0L, "the checks C1, C3 and C4 on every T (all slots): exit 0")
# ---- 3. the probe (made from the fc tables of slot 1, run, read), then the forecasts of the forms
pm <- fresh("kn_l2d_cpl_fc_make_tasks.R", c("probe", "--l2d-root", root, "--datasets", file.path(ms, D, "l2d_cpl_datasets.tsv"), "--populations", file.path(ms, D, "l2d_cpl_populations.tsv")))
cat(pm$out, "\n"); ok(pm$status == 0L && file.exists(file.path(tabs, KL2F$tables[["probe"]])), "make-tasks probe: exit 0 (two data sets per level, one with the event, one of the twin: every form)")
pr <- tb("probe"); run_rows("probe", "karst", "the probe's tasks")
u <- fake_usage("probe", nrow(pr)); pg <- fresh("kn_l2d_cpl_fc_score.R", c("--probe", "--l2d-root", root, "--tasks", file.path(tabs, KL2F$tables[["probe"]]), "--states", u[["states"]], "--jobs", u[["jobs"]]), task_env("karst")[1L])
cat(pg$out, "\n"); ok(pg$status == 0L, sprintf("the probe is read (%d rows): record, map unchanged, identity (a), (b) and (c): exit 0", nrow(pr)))
for (k in c("fc_first", "fc_first_u4", "fc_main", "fc_main_u4")) run_rows(k, "karst", paste("forecasts", k))
# ---- 4. the classification of every table
for (k in c("ref_first", "ref_main", "fc_first", "fc_first_u4", "fc_main", "fc_main_u4", "probe")) {
  u <- fake_usage(k, nrow(tb(k))); r <- fresh("kn_l2d_cpl_fc_score.R", c("--classify", k, "--l2d-root", root, "--tasks", file.path(tabs, KL2F$tables[[k]]), "--states", u[["states"]], "--jobs", u[["jobs"]]), task_env("karst")[1L])
  if (r$status != 0L) cat(r$out, "\n"); ok(r$status == 0L, sprintf("--classify %s: exit 0 (%s)", k, sub("^.*classification of [^:]*: ", "", grep("classification of", strsplit(r$out, "\n")[[1L]], value = TRUE)[1L])))
}
}
if (resume) { write_protocol(); for (k in c("ref_first", "ref_main", "fc_first", "fc_first_u4", "fc_main", "fc_main_u4", "probe")) fake_usage(k, nrow(tb(k))) }
# ---- 5. the unit step, one task per data set, and the table step
ut <- file.path(tabs, KL2F$tables[["units"]]); un <- tb("units")
ures <- vapply(seq_len(nrow(un)), function(i) { r <- fresh("kn_l2d_cpl_fc_units.R", c(ut, un$task[i]), c(paste0("KN_L2D_CPL_OUT=", root), "KN_L2D_UNITS_TAG=u1", "KN_MEM_TIER=8G")); if (r$status != 0L) cat(sprintf("units %s: %s\n", un$task[i], r$out)); r$status }, 0L)
ok(all(ures == 0L), sprintf("the unit step: %d task(s) each exit 0 (the protocol file compared at the start of each)", length(ures)))
chk <- rbind(utils::read.delim(list.files(tabs, pattern = "refcheck_first_1_of_1\\.tsv$", full.names = TRUE)[1L], stringsAsFactors = FALSE), utils::read.delim(list.files(tabs, pattern = "refcheck_all_1_of_1\\.tsv$", full.names = TRUE)[1L], stringsAsFactors = FALSE))
utils::write.table(data.frame(item = c(chk$item, "probe"), pass = c(chk$pass, TRUE)), file.path(tabs, "checks_all.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
tbl <- fresh("kn_l2d_cpl_fc_score.R", c("--tables", "--l2d-root", root, "--units-table", ut, "--units-tag", "u1", "--score-label", "chain1", "--classes-file", file.path(tabs, "l2d_cpl_fc_classes.tsv"), "--failed-share-file", file.path(tabs, "l2d_cpl_fc_failed_share.tsv"),
                                      "--checks-file", file.path(tabs, "checks_all.tsv")), task_env("karst")[1L])
cat(substr(tbl$out, 1L, 6000L), "\n"); ok(tbl$status == 0L, "--tables: exit 0, the tables of notes 5.1 to 5.8 written")
sd <- file.path(root, "fc_score", "chain1")
if (tbl$status == 0L) {
  rd <- function(n) utils::read.delim(file.path(sd, paste0("l2d_cpl_fc_", n, ".tsv")), stringsAsFactors = FALSE)
  RF <- rd("rowF"); cat("\nrow F, main reading (form, level, axis, bases, D, Gamma, word, row):\n"); print(RF[RF$main %in% TRUE, c("form", "set", "axis", "n_base", "D", "gamma", "word", "row")], row.names = FALSE, digits = 3)
  TR <- rd("trend"); cat("\ntrends:\n"); print(TR[, c("form", "group", "trend", "n", "slope", "low", "high", "word")], row.names = FALSE, digits = 3)
  SN <- rd("sentences"); cat("\nsentences:\n"); for (t in SN$text[SN$kind == "trend"]) cat(" -", t, "\n")
  MS <- rd("missing"); cat("\nthe numbers of 5.6, level m0p25, horizons pooled (member, group, quantity, median):\n"); print(MS[MS$set == "m0p25" & MS$split_by == "none" & MS$group %in% c("good", "all") & MS$quantity %in% c("little", "much", "total", "p"), c("member", "group", "quantity", "n_base", "median")], row.names = FALSE, digits = 3)
  CN <- rd("counts"); cat("\nclasses of 5.3 (all forms; class, units):\n"); print(stats::aggregate(n ~ class, CN, sum), row.names = FALSE)
  ok(nrow(RF) > 0L && nrow(TR) > 0L && any(RF$row[RF$main %in% TRUE] != "not_readable") && all(c("none_both", "truth_invalid", "unit") %in% CN$class), "rows F, trends, the headroom, the numbers of 5.6 and the classes are printed; the special cases fall into their classes (none_both, truth_invalid)")
  ok(file.exists(file.path(sd, "l2d_cpl_fc_first_lines.txt")) && grepl("-0.593", readLines(file.path(sd, "l2d_cpl_fc_first_lines.txt"))[1L]) && file.exists(file.path(sd, "manifest.tsv")), "the first lines of the report and the manifest are written")
  tb2 <- fresh("kn_l2d_cpl_fc_score.R", c("--tables", "--l2d-root", root, "--units-table", ut, "--units-tag", "u1", "--score-label", "chain1", "--classes-file", file.path(tabs, "l2d_cpl_fc_classes.tsv")), task_env("karst")[1L])
  ok(tb2$status != 0L && grepl("never overwritten", tb2$out), "a score label is never overwritten: the second --tables run is refused")
  tbl2 <- fresh("kn_l2d_cpl_fc_score.R", c("--tables", "--l2d-root", root, "--units-table", ut, "--units-tag", "u1", "--score-label", "chain2", "--classes-file", file.path(tabs, "l2d_cpl_fc_classes.tsv"), "--failed-share-file", file.path(tabs, "l2d_cpl_fc_failed_share.tsv"),
                                         "--checks-file", file.path(tabs, "checks_all.tsv")), task_env("karst")[1L])
  cmp <- fresh("kn_l2d_cpl_fc_score.R", c("--compare", sd, file.path(root, "fc_score", "chain2")), task_env("karst")[1L]); cat(cmp$out, "\n")
  ok(tbl2$status == 0L && cmp$status == 0L, "the same tables made again agree: --compare of two score folders exits 0 (seeds are fixed by the keys)")
}
cat(sprintf("\nchain: %d passed, %d failed, %.0f s\n", n_ok, fails, as.numeric(difftime(Sys.time(), t_start, units = "secs"))))
quit(status = if (fails) 1L else 0L)
