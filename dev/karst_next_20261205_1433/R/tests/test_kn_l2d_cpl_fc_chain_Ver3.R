# test_kn_l2d_cpl_fc_chain_Ver3.R -- the WHOLE chain of stage C's forecast side (step L2D_C.F4_fix of line L2d) in fresh `Rscript --vanilla` processes, as the jobs call them, on a made-up mirror of the real shape (R/tests/kn_l2d_cpl_fc_mirror_Ver3.R):
# data sets, truth records and fit records come from STAGE C'S OWN BUILDERS (kn_l2d_cpl_dataset_build, kn_l2d_cpl_truth_build; fit records with the fields of R/kn_l2d_s6_plugins_Ver2.R); nine designs on some populations; special cases: no map, no
# start cell, every fit failed, a truth not valid at the longest horizon, a population that dies out. The order of the commands of the log (C.F5 to C.F10): the plan (one job), the axis check and the protocol file from the fixed list, presence and the
# check table, R1, R2 and S, T of slot 1 and C1 to C4 (readings, collect), T of the rest, the probe, the forecasts of the forms, the classification, the unit step, and the table step with the check tables, the refcheck folder, the probe table,
# the kept lists of stage 1 and the set-level axis: rows F, trends and sentences printed.
#   Rscript R/tests/test_kn_l2d_cpl_fc_chain_Ver3.R      (KN_L2D_CHAIN_BASES = the number of bases, default 6; KN_L2D_CPLFC_SCRATCH names the scratch folder; KN_L2D_CHAIN_RESUME=1 reruns the last steps on the mirror of an earlier run)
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
for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_measures.R", "kn_forecast_measures.R", "kn_e4_lib.R", "kn_e2_lib.R", "kn_run2_truth_lib.R", "kn_l2d_cpl_prefit_Ver2.R", "kn_l2d_cpl_fc_lib_Ver3.R", "kn_l2d_cpl_fc_units_Ver3.R", "kn_l2d_cpl_fc_make_tasks_Ver3.R"))
  source(file.path(study, "R", f))
seed_of <- function(...) strtoi(substr(digest::digest(paste(..., collapse = "|"), algo = "md5"), 1L, 6L), 16L)
source(file.path(here, "kn_l2d_cpl_fc_mirror_Ver3.R"))
resume <- nzchar(Sys.getenv("KN_L2D_CHAIN_RESUME", ""))
ms <- file.path(SCR, "ms"); if (!resume) { unlink(SCR, recursive = TRUE); dir.create(SCR, recursive = TRUE) }
# the world: the first base is the timing stage with two designs on every condition and nine on `str` and on `p0p25` with the event; the other bases one design
small <- nzchar(Sys.getenv("KN_L2D_CHAIN_SMALL", ""))      # a smoke run: two designs on every condition of the first base, no nine-design populations
design_fun <- function(bi, cid) if (bi != 1L) 1L else if (!small && cid %in% c("CPL-J3P4g-str", "CPL-J3P4g-p0p25-chr-x2")) 1:9 else 1:2
n_ds <- nb * 11L + 11L + if (small) 0L else 2L * 7L; n_tim <- 11L * 2L + if (small) 0L else 2L * 7L
t_start <- Sys.time()
if (!resume) { mirror_study(ms, study, n_ds, n_tim)
  sp <- if (small) list(`25` = "nomap", `27` = "nostart", `29` = "failed", `31` = "invalid", `33` = "extinct", `35` = "dead") else list(`5` = "nomap", `7` = "nostart", `8` = "failed", `40` = "invalid", `45` = "extinct", `50` = "dead")   # the special cases sit on populations that no probe or check data set needs
  W <- mirror_world(study, ms, bases = 160000L + seq_len(nb), special = sp, designs = design_fun) } else W <- list(ds = utils::read.delim(file.path(ms, "results_hpc", "l2d", MIRROR_LABEL, "tables", "l2d_cpl_datasets.tsv"), stringsAsFactors = FALSE), root = file.path(ms, "results_hpc", "l2d", MIRROR_LABEL))
ok(nrow(W$ds) == n_ds, sprintf("the mirror: %d data sets (%d bases, 11 conditions, nine designs on two conditions of the first base), %d of the timing stage, built by stage C's own builders in %.0f s", n_ds, nb, sum(W$ds$stage == "timing"), as.numeric(difftime(Sys.time(), t_start, units = "secs"))))
root <- W$root; L <- MIRROR_LABEL; tabs <- file.path(root, "tables"); run2 <- file.path(ms, "run2"); dir.create(run2, recursive = TRUE, showWarnings = FALSE)
alfak_real <- normalizePath(system.file(package = "alfakR"))
base_env <- c("KN_STUDY=", paste0("KN_RUN2_OUT=", run2), paste0("KN_RUN2_DATASETS=", file.path(root, "datasets")), paste0("KN_RUN2_POPULATIONS=", file.path(root, "populations")), paste0("KN_EXTRA_ALLOWED=", alfak_real, ":", file.path(ms, "lib_alfak_dev_f93b2d2")))   # the stored data sets of the check rows are read from these folders
fresh <- function(script, args = character(), env = character()) {
  o <- suppressWarnings(system2(rscript, c("--vanilla", shQuote(file.path(ms, "R", script)), vapply(args, shQuote, "")), stdout = TRUE, stderr = TRUE, env = c(base_env, env)))
  list(out = paste(o, collapse = "\n"), status = as.integer(attr(o, "status") %||% 0L))
}
task_env <- function(method, out_root = root, extra = character()) c(paste0("R_LIBS=", file.path(ms, "lib_alfak_dev_f93b2d2")), "KN_RUN2_KIND=forecast", paste0("KN_RUN2_METHOD=", method), "KN_RUN2_PLUGINS=R/kn_l2d_cpl_fc_plugins_Ver3.R", paste0("KN_L2D_CPL_OUT=", out_root),
                                                  "KN_MEM_TIER=8G", paste0("RVSIM_LIB=", file.path(ms, "lib_l2d_cpl_rvsim")), paste0("KN_CPL_CODE=", file.path(ms, "lib_l2d_cpl_code")), extra)
sc_env <- paste0("R_LIBS=", file.path(ms, "lib_alfak_dev_f93b2d2"))
tb <- function(k) utils::read.delim(file.path(tabs, KL2F$tables[[k]]), stringsAsFactors = FALSE, colClasses = "character")
rd_tab <- function(f) utils::read.delim(f, stringsAsFactors = FALSE, colClasses = "character")
wtab <- function(x, f) { dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE); utils::write.table(x, f, sep = "\t", quote = FALSE, row.names = FALSE) }
dsf <- file.path(tabs, "l2d_cpl_datasets.tsv"); psf <- file.path(tabs, "l2d_cpl_populations.tsv")
mt_args <- function(kind, ...) c(kind, "--l2d-root", root, "--datasets", dsf, "--populations", psf, ...)
fake_usage <- function(kind, n) {                  # the Slurm evidence a classification or a probe reads: every task of the table COMPLETED 0:0 in one array
  dir.create(file.path(root, "usage"), showWarnings = FALSE); stem <- file.path(root, "usage", paste0(sub("\\.tsv$", "", KL2F$tables[[kind]]), "__t1"))
  writeLines(sprintf("9000001_%d|COMPLETED|8Gn|0:0", seq_len(n)), paste0(stem, "__states.txt")); writeLines("9000001\t0\t1", paste0(stem, "__jobs.txt")); c(states = paste0(stem, "__states.txt"), jobs = paste0(stem, "__jobs.txt"))
}
run_rows <- function(kind, method, label, tabname = kind, out_root = root, env_extra = character()) {
  t <- tb(tabname); res <- vapply(seq_len(nrow(t)), function(i) { r <- fresh("kn_l2d_cpl_fc_task_Ver3.R", c(file.path(tabs, KL2F$tables[[kind]]), t$task[i]), task_env(method, out_root, env_extra)); if (r$status != 0L) cat(sprintf("task %s %s: %s\n", kind, t$task[i], r$out)); r$status }, 0L)
  ok(all(res == 0L), sprintf("%s: %d task(s) of %s each exit 0", label, length(res), KL2F$tables[[kind]])); invisible(res)
}
ut <- file.path(tabs, KL2F$tables[["units"]])
rc_env <- task_env("ref_true_landscape")[-c(2:5)]
rc_args <- function(slot, ...) c("--l2d-root", root, "--units-table", ut, "--slot", slot, ...)
sc <- function(args, env = sc_env) fresh("kn_l2d_cpl_fc_score_Ver3.R", args, env)
if (resume) use <- function(v) file.copy(file.path(root, sprintf("protocol_%s.txt", v)), file.path(root, "protocol_fc_sha256.txt"), overwrite = TRUE)   # L2D_C.F4_fix2
if (!resume) {
# ---- C.F5: the plan in ONE job, the axis check and the protocol file from the fixed list
pl <- fresh("kn_l2d_cpl_fc_make_tasks_Ver3.R", mt_args("plan")); if (pl$status != 0L) cat(pl$out, "\n")
ok(pl$status == 0L && all(file.exists(file.path(tabs, KL2F$tables[c("ref_first", "ref_main", "fc_first", "fc_first_u4", "fc_main", "fc_main_u4", "units")]))), "make-tasks plan: one job writes the seven tables of the plan one after the other (the counts of option B in the mirror's size asserted)")
n_rows <- vapply(c("ref_first", "ref_main", "fc_first", "fc_first_u4", "fc_main", "fc_main_u4", "units"), function(k) nrow(tb(k)), 0L)
ok(n_rows[["ref_first"]] == n_tim && n_rows[["ref_main"]] == n_ds - n_tim && n_rows[["fc_first"]] == 3L * n_tim && n_rows[["fc_first_u4"]] == 2L * n_tim && n_rows[["units"]] == n_ds, sprintf("the tables: T on %d + %d data sets, forms %d + %d (slot 1), units %d", n_rows[["ref_first"]], n_rows[["ref_main"]], n_rows[["fc_first"]], n_rows[["fc_first_u4"]], n_rows[["units"]]))
mirror_prefit(root)
ax <- fresh("kn_l2d_cpl_fc_make_tasks_Ver3.R", c("axis", "--l2d-root", root)); ok(ax$status == 0L, "the axis check against the stored pre-fit table: exit 0 (the five values, the event condition's medians and the two spans within 0.0005)")
mirror_prefit(root, shift = 0.01); ax2 <- fresh("kn_l2d_cpl_fc_make_tasks_Ver3.R", c("axis", "--l2d-root", root)); pr0 <- fresh("kn_l2d_cpl_fc_make_tasks_Ver3.R", c("protocol", "--l2d-root", root)); mirror_prefit(root)
ok(ax2$status != 0L && grepl("BEYOND ROUNDING", ax2$out) && pr0$status != 0L && !file.exists(file.path(root, "protocol_fc_sha256.txt")), "made to fail: one axis value 0.01 off the stored table: the axis check exits non-zero and the protocol file is NOT written")
# L2D_C.F4_fix2 (begin): each version lists its own files, so each has its own protocol file; Ver2's is written first and kept beside, for the cases that show a defect of Ver2 on this world (S3, R5)
pw2 <- fresh("kn_l2d_cpl_fc_make_tasks_Ver2.R", c("protocol", "--l2d-root", root)); ok(pw2$status == 0L && file.exists(file.path(root, "protocol_fc_sha256.txt")), "Ver2: its protocol file is written from its fixed list (kept beside as protocol_Ver2.txt)"); file.rename(file.path(root, "protocol_fc_sha256.txt"), file.path(root, "protocol_Ver2.txt"))
use <- function(v) file.copy(file.path(root, sprintf("protocol_%s.txt", v)), file.path(root, "protocol_fc_sha256.txt"), overwrite = TRUE)
# L2D_C.F4_fix2 (end)
pw <- fresh("kn_l2d_cpl_fc_make_tasks_Ver3.R", c("protocol", "--l2d-root", root)); cat(pw$out, "\n"); ok(pw$status == 0L && file.exists(file.path(root, "protocol_fc_sha256.txt")), "the protocol file is written from the fixed list after the axis check"); file.copy(file.path(root, "protocol_fc_sha256.txt"), file.path(root, "protocol_Ver3.txt"))   # L2D_C.F4_fix2
# the stored side of R1, R2 and S: a few stored data sets of the label stand in for package E's (see R/tests/test_kn_l2d_cpl_fc_check_Ver2.R); the forecasts of the stored side come first
# ---- C.F5/C.F6: T of slot 1, then C1 to C4 in readings and the collect step
run_rows("ref_first", "ref_true_landscape", "references of slot 1")
rc1 <- fresh("kn_l2d_cpl_fc_refcheck_Ver3.R", rc_args("first"), rc_env); cat(rc1$out, "\n"); ok(rc1$status == 0L, "the checks C1 to C4 on every T of slot 1 (patched simulators loaded, the protocol file compared against the fixed list): exit 0")
rc1b <- fresh("kn_l2d_cpl_fc_refcheck_Ver3.R", rc_args("first"), rc_env); ok(rc1b$status != 0L && grepl("never overwritten", rc1b$out), "a reading of the references' checks is never overwritten (its first differences would be lost)")
co1 <- sc(c("--refcheck-collect", "--l2d-root", root, "--units-table", ut, "--slot", "first")); cat(co1$out, "\n"); ok(co1$status == 0L, "--refcheck-collect, slot 1: every data set of the slot has its C4 row, every usable one its C1 and C3 rows, C2 the 22 cells, all passed, the node rule's bound held")
# ---- C.F7: T of the other slots, C1 to C4 in two parts, the collect step
run_rows("ref_main", "ref_true_landscape", "references of the other slots")
for (k in 1:2) { r <- fresh("kn_l2d_cpl_fc_refcheck_Ver3.R", rc_args("all", "--part", as.character(k), "--of", "2"), rc_env); cat(r$out, "\n"); ok(r$status == 0L, sprintf("the checks C1 to C4 on every T, part %d of 2: exit 0", k)) }
co2 <- sc(c("--refcheck-collect", "--l2d-root", root, "--units-table", ut, "--slot", "all")); cat(co2$out, "\n"); ok(co2$status == 0L, "--refcheck-collect, all slots (two parts): every data set, all passed")
x <- rbind(rd_tab(file.path(tabs, "l2d_cpl_fc_refcheck_all_1_of_2.tsv")), rd_tab(file.path(tabs, "l2d_cpl_fc_refcheck_all_2_of_2.tsv"))); ok(any(x$item == "C4" & x$usable == "FALSE" & x$pass == "TRUE") && any(x$item == "C1" & x$verdict == "ok"), "the data set whose population dies out before a training day has no cells: its C4 row is `not usable` and passes; C1 and C3 are not asked of it (audit 14)")
# ---- C.F8a: the probe (made from the fc tables of slot 1, run, read), then the forecasts of the forms
pm <- fresh("kn_l2d_cpl_fc_make_tasks_Ver3.R", mt_args("probe")); cat(pm$out, "\n"); ok(pm$status == 0L && file.exists(file.path(tabs, KL2F$tables[["probe"]])), "make-tasks probe: exit 0 (the protocol file compared; two data sets per level, one with the event, one of the twin: every form; exactly 12 data sets)")
pr <- tb("probe"); ok(length(unique(pr$dataset_id)) == 12L && nrow(pr) == 60L, sprintf("the probe table: %d data sets, %d rows", length(unique(pr$dataset_id)), nrow(pr)))
run_rows("probe", "karst", "the probe's tasks")
u <- fake_usage("probe", nrow(pr)); pg <- sc(c("--probe", "--l2d-root", root, "--tasks", file.path(tabs, KL2F$tables[["probe"]]), "--states", u[["states"]], "--jobs", u[["jobs"]]), task_env("karst")[1L])
cat(pg$out, "\n"); ok(pg$status == 0L && grepl("60 row\\(s\\), 60 pass", pg$out), sprintf("the probe is read (%d rows): record, map unchanged, identity (a), (b) and (c), the rule of record by variant (NA for U0 and U2, continue for U3 and U4): exit 0, 60 of 60", nrow(pr)))
# ---- C.F8b/C.F9: the forecasts of the forms
for (k in c("fc_first", "fc_first_u4", "fc_main", "fc_main_u4")) run_rows(k, "karst", paste("forecasts", k))
sx <- sc(c("--seconds", "--l2d-root", root, "--tasks", file.path(tabs, KL2F$tables[["fc_first"]]))); cat(sx$out, "\n")
ok(sx$status == 0L && grepl("F-L2d-U3 +cpl-chr", sx$out) && grepl("F-L2d-U0 +cpl ", sx$out) && file.exists(file.path(tabs, "l2d_cpl_fc_seconds_fc_first.tsv")), "score --seconds: the table of CPU seconds per form, event-free (cpl) and event apart (cpl-chr), right after slot 1's forms (remark 26)")
# ---- the classification of every table
for (k in c("ref_first", "ref_main", "fc_first", "fc_first_u4", "fc_main", "fc_main_u4", "probe")) {
  u <- fake_usage(k, nrow(tb(k))); r <- sc(c("--classify", k, "--l2d-root", root, "--tasks", file.path(tabs, KL2F$tables[[k]]), "--states", u[["states"]], "--jobs", u[["jobs"]]), task_env("karst")[1L])
  if (r$status != 0L) cat(r$out, "\n"); ok(r$status == 0L, sprintf("--classify %s: exit 0 (%s)", k, sub("^.*classification of [^:]*: ", "", grep("classification of", strsplit(r$out, "\n")[[1L]], value = TRUE)[1L])))
}
} else for (k in c("ref_first", "ref_main", "fc_first", "fc_first_u4", "fc_main", "fc_main_u4", "probe")) fake_usage(k, nrow(tb(k)))
# ---- R1, R2 and S on stored data sets (the check set): the stored side is made from the label's own records (a resumed run does these steps again: they come after the long ones)
{
src <- tb("fc_main"); src <- src[src$variant == "F-L2d-U0" & as.numeric(src$base_seed) >= 160002, ]; src$method <- "karst"; src$n_tp <- as.integer(src$n_tp); for (cn in c("beta_own", "beta_fit", "beta_forecast", "cutoff_day")) src[[cn]] <- as.numeric(src[[cn]])   # bases from the second on carry no special case
src$grp <- ifelse(grepl("-chr-x2", src$condition_id), "chr", "bg-MG"); src <- do.call(rbind, lapply(split(src, paste(src$grp, src$generator)), function(z) z[seq_len(min(3L, nrow(z))), , drop = FALSE])); src$grp <- NULL
s1 <- file.path(ms, "results_hpc", "l2d", "l2d_s1_mirror"); frame <- data.frame(dataset_id = src$dataset_id, split = "development", base_id = src$base_seed, group = ifelse(grepl("-chr-x2", src$condition_id), "chr", "bg-MG"), rate_id = "lit2", kept = "TRUE", stringsAsFactors = FALSE)
for (g in unique(frame$group)) wtab(frame[frame$group == g, ], file.path(s1, g, "l2d_datasets.tsv")); wtab(src, file.path(tabs, "mirror_source.tsv"))
sroot <- file.path(ms, "results_hpc", "l2d", "l2d_cpl_stored"); dir.create(sroot, showWarnings = FALSE, recursive = TRUE)
for (sub in c("datasets", "populations")) if (!file.exists(file.path(sroot, sub))) file.symlink(file.path(root, sub), file.path(sroot, sub))
for (i in seq_len(nrow(src))) for (a in c("oracle", "default")) {
  d <- src$dataset_id[i]; ff <- kn_run2_out_file(root, list(kind = "fit", method = "karst", rate_id = "lit2", row_id = kl2f_fit_id(d, "oracle", "lit2", "L2d-U0"))); fr <- readRDS(ff)
  nf <- kn_run2_out_file(run2, list(kind = "fit", method = "karst", rate_id = "lit2", row_id = kl2f_fit_id(d, a, "lit2", "default"))); kn_run2_atomic_rds(fr, nf)
  kn_run2_write_tsv(data.frame(item = c("status", "result_sha256", "node"), value = c(fr$status, digest::digest(file = nf, algo = "sha256"), "mirrorA"), stringsAsFactors = FALSE), paste0(nf, ".run.tsv"))
}
stab <- kl2f_finish(list(kl2f_rows(src, KL2F$k0_member, KL2F$purpose_check, "oracle"), kl2f_rows(src, KL2F$k0_member, KL2F$purpose_check, "default")), "check"); stab_f <- file.path(tabs, "mirror_k0_stored.tsv"); kn_run2_write_tsv(stab, stab_f)
sres <- vapply(seq_len(nrow(stab)), function(i) fresh("kn_l2d_cpl_fc_task_Ver3.R", c(stab_f, stab$task[i]), task_env("karst", sroot))$status, 0L)
ok(all(sres == 0L), sprintf("the stored side: K0 (F-L2d-K0 under a second label) made for %d (data set, arm) rows", nrow(stab)))
file_run <- function(f, status = "ok") kn_run2_write_tsv(data.frame(item = c("status", "result_sha256", "node", "message"), value = c(status, digest::digest(file = f, algo = "sha256"), "mirrorA", ""), stringsAsFactors = FALSE), paste0(f, ".run.tsv"))
for (i in seq_len(nrow(stab))) { d <- stab$dataset_id[i]; a <- stab$arm[i]; f <- kn_run2_out_file(file.path(sroot, "fc_check"), stab[i, ]); rec <- readRDS(f); rec$variant <- "none"
  nf <- kn_run2_out_file(run2, list(kind = "forecast", method = "karst", rate_id = "lit2", row_id = kl2f_e_fc_id(d, a, "lit2", "K0"))); kn_run2_atomic_rds(rec, nf); file_run(nf, rec$run_status) }
for (d in unique(stab$dataset_id)) {
  tid <- kn_run2_fc_id(d, "ref_true_landscape", "both", "none")
  from <- kn_run2_out_file(root, list(kind = "forecast", method = "ref_true_landscape", rate_id = "lit2", row_id = tid)); to <- kn_run2_out_file(run2, list(kind = "forecast", method = "ref_true_landscape", rate_id = "lit2", row_id = tid))
  dir.create(dirname(to), recursive = TRUE, showWarnings = FALSE); file.copy(from, to, overwrite = TRUE); file.copy(paste0(from, ".run.tsv"), paste0(to, ".run.tsv"), overwrite = TRUE); file.copy(kl2f_target_file(root, "lit2", d), kl2f_target_file(run2, "lit2", d), overwrite = TRUE)
  if (!file.exists(kl2f_target_file(run2, "lit2", d))) next
  tg <- readRDS(kl2f_target_file(root, "lit2", d)); th <- ke4_target_horizons(tg)
  for (m in c("K0", "T")) for (a in if (m == "K0") c("oracle", "default") else "oracle") { id <- if (m == "K0") kl2f_e_fc_id(d, a, "lit2", "K0") else tid; meth <- if (m == "K0") "karst" else "ref_true_landscape"
    fp <- kn_run2_out_file(run2, list(kind = "forecast", method = meth, rate_id = "lit2", row_id = id)); sf <- kl2f_score_file(run2, m, "lit2", id); dir.create(dirname(sf), recursive = TRUE, showWarnings = FALSE); saveRDS(list(units = kl2f_units_of(readRDS(fp), tg, th$scored)), sf) }
}
pr1 <- sc(c("--presence", "--l2d-root", root, "--source-table", file.path(tabs, "mirror_source.tsv"), "--s1-dir", s1)); cat(pr1$out, "\n"); ok(pr1$status == 0L && file.exists(file.path(tabs, "l2d_cpl_fc_presence.tsv")), "score --presence: exit 0 (it runs before the protocol file and compares none)")
mk <- fresh("kn_l2d_cpl_fc_make_tasks_Ver3.R", c("check", "--l2d-root", root, "--source-table", file.path(tabs, "mirror_source.tsv"), "--s1-dir", s1, "--presence", file.path(tabs, "l2d_cpl_fc_presence.tsv"))); cat(mk$out, "\n")
ck_f <- file.path(tabs, KL2F$tables[["check"]]); ok(mk$status == 0L && file.exists(ck_f) && nrow(rd_tab(ck_f)) == 24L, "make-tasks check: exit 0, 8 stored data sets (2 in each of 4 cells), K0 in both arms and T: 24 rows")
ck <- rd_tab(ck_f); for (i in seq_len(nrow(ck))) fresh("kn_l2d_cpl_fc_task_Ver3.R", c(ck_f, ck$task[i]), task_env(ck$method[i]))
ch <- sc(c("--checks", "--l2d-root", root, "--tasks", ck_f)); cat(ch$out, "\n"); ok(ch$status == 0L && grepl("check R1: 16 row\\(s\\), 16 identical", ch$out) && grepl("check R2: 8 row\\(s\\), 8 identical", ch$out) && grepl("check S: 24 row\\(s\\), 24 identical", ch$out), "score --checks: R1 (16), R2 (8) and S (24) identical to the stored side, exit 0")
}
# ---- C.F10: the unit step, one task per data set, and the table step with everything the note asks for
if (resume) { }
un <- tb("units")
ures <- vapply(seq_len(nrow(un)), function(i) { r <- fresh("kn_l2d_cpl_fc_units_Ver3.R", c(ut, un$task[i]), c(paste0("KN_L2D_CPL_OUT=", root), "KN_L2D_UNITS_TAG=u1", "KN_MEM_TIER=8G")); if (r$status != 0L) cat(sprintf("units %s: %s\n", un$task[i], r$out)); r$status }, 0L)
ok(all(ures == 0L), sprintf("the unit step: %d task(s) each exit 0 (the protocol file compared against the fixed list at the start of each)", length(ures)))
# the kept lists of stage 1 (three groups, a `split` column) and the set-level axis table (base_id, level_id, axis; for str one value per base)
kdir <- file.path(ms, "results_hpc", "l2d", "l2d_s1_mirror", "u0"); for (g in KL2F$groups) { z <- W$ds[W$ds$group == g, c("dataset_id", "split")]; z$kept <- !(seq_len(nrow(z)) %% 7L == 0L); wtab(z, file.path(kdir, g, "l2d_datasets.tsv")) }
bs <- sort(unique(W$ds$base_seed)); axf <- file.path(root, "prefit", "prefit_axis.tsv")
wtab(do.call(rbind, lapply(bs, function(b) data.frame(base_id = b, level_id = KL2F$levels, axis = if (TRUE) c(-0.59 + 0.01 * (b %% 7), -0.5, -0.25, 0, 0.25) else NA, stringsAsFactors = FALSE))), axf)
targs <- c("--tables", "--l2d-root", root, "--units-table", ut, "--units-tag", "u1", "--classes-file", file.path(tabs, "l2d_cpl_fc_classes.tsv"), "--failed-share-file", file.path(tabs, "l2d_cpl_fc_failed_share.tsv"),
           "--kept-dir", kdir, "--set-axis-file", axf)
tbl <- sc(c(targs, "--score-label", "chain1")); cat(substr(tbl$out, 1L, 7000L), "\n"); ok(tbl$status == 0L, "--tables: exit 0, the tables of notes 5.1 to 5.8 written (check tables, refcheck folder, probe table, kept lists and set-level axis read)")
sd <- file.path(root, "fc_score", "chain1")
if (tbl$status == 0L) {
  rd <- function(n) utils::read.delim(file.path(sd, paste0("l2d_cpl_fc_", n, ".tsv")), stringsAsFactors = FALSE)
  RF <- rd("rowF"); cat("\nrow F, main reading (form, level, axis, bases, D, Gamma, word, row):\n"); print(RF[RF$main %in% TRUE, c("form", "set", "axis", "n_base", "D", "gamma", "word", "row")], row.names = FALSE, digits = 3)
  TR <- rd("trend"); cat("\ntrends:\n"); print(TR[, c("form", "group", "trend", "axis_label", "n", "slope", "low", "high", "word")], row.names = FALSE, digits = 3)
  SN <- rd("sentences"); cat("\nsentences (trends):\n"); for (t in SN$text[SN$kind == "trend"]) cat(" -", t, "\n")
  cat("\nsentences (curve):\n"); for (t in SN$text[SN$kind == "curve"]) cat(" -", t, "\n"); cat("\nsentences (5.6, first three):\n"); for (t in utils::head(SN$text[grepl("^missing_sides", SN$kind)], 3L)) cat(" -", t, "\n")
  MS <- rd("missing"); cat("\nthe numbers of 5.6, level m0p25, horizons pooled (member, group, quantity, median):\n"); print(MS[MS$set == "m0p25" & MS$split_by == "none" & MS$group %in% c("good", "all") & MS$quantity %in% c("little", "much", "total", "p"), c("member", "group", "quantity", "n_base", "median")], row.names = FALSE, digits = 3)
  MC <- rd("missing_counts"); cat("\nmissing sides counted (per set and simulator):\n"); print(utils::head(MC, 6L), row.names = FALSE); F0 <- rd("f0_left_out"); cat("\nunits left out for a start mean at or below 0, per set:\n"); print(utils::head(F0, 4L), row.names = FALSE)
  CN <- rd("counts"); cat("\nclasses of 5.3 (all forms; class, units):\n"); print(stats::aggregate(n ~ class, CN, sum), row.names = FALSE)
  ok(nrow(RF) > 0L && nrow(TR) > 0L && any(RF$row[RF$main %in% TRUE] != "not_readable") && all(c("none_both", "truth_invalid", "unit") %in% CN$class), "rows F, trends, the headroom, the numbers of 5.6 and the classes are printed; the special cases fall into their classes (none_both, truth_invalid)")
  ok(any(RF$split_by == "kept") && any(RF$n_fail_den[RF$split_by == "kept"] > 0L), "the kept split has its list: `fail`'s denominator is not 0 (audit 13)")
  ok(all(c("axis_label", "axis_own_event") %in% names(RF)) && any(grepl("measured without events", RF$axis_label)) && any(grepl("measured without events", SN$text[SN$kind == "trend"])) && any(TR$trend == "trend1_set_level"), "the label of the event readings, the event condition's own medians and trend 1 against the set level (one value per base) are in the tables (audit 9, 15)")
  ok(any(grepl("^missing_sides", SN$kind)) && all(grepl("Good karyotypes without data beside a frequent one hold", SN$text[grepl("^missing_sides", SN$kind)])), "the sentences of 5.6 are made by the code, per level and form, word for word (audit 21)")
  ok(file.exists(file.path(sd, "l2d_cpl_fc_missing_counts.tsv")) && file.exists(file.path(sd, "l2d_cpl_fc_f0_left_out.tsv")) && any(MC$n_missing_outside > 0L) && any(MC$n_without_map > 0L), "the missing sides outside the support, with and without a map value, and the units left out for a start mean at or below 0 are in tables of their own (audit 10, remark 31)")
  ok(file.exists(file.path(sd, "l2d_cpl_fc_first_lines.txt")) && grepl("-0.593", readLines(file.path(sd, "l2d_cpl_fc_first_lines.txt"))[1L]) && file.exists(file.path(sd, "manifest.tsv")) && any(grepl("l2d_datasets.tsv", rd_tab(file.path(sd, "manifest.tsv"))$file)) && any(grepl("prefit_axis", rd_tab(file.path(sd, "manifest.tsv"))$file)), "the first lines of the report and the manifest are written; the manifest has the sha256 of the kept lists and of the axis table")
  tb2 <- sc(c(targs, "--score-label", "chain1")); ok(tb2$status != 0L && grepl("never overwritten", tb2$out), "a score label is never overwritten: the second --tables run is refused")
  tbl2 <- sc(c(targs, "--score-label", "chain2")); cmp <- sc(c("--compare", sd, file.path(root, "fc_score", "chain2"))); cat(cmp$out, "\n")
  ok(tbl2$status == 0L && cmp$status == 0L, "the same tables made again agree: --compare of two score folders exits 0 (seeds are fixed by the keys)")
  # a hand-made checks file is no longer accepted; a refcheck folder with a part missing and a checks table with one row are not readable
  tb3 <- sc(c(targs, "--checks-file", file.path(tabs, "checks_all.tsv"), "--score-label", "chain3")); ok(tb3$status != 0L, "a checks file put together by hand (--checks-file) is no longer an argument: refused")
  chk_orig <- readLines(file.path(tabs, "l2d_cpl_fc_checks.tsv")); chk_ok <- chk_orig; writeLines(chk_orig[c(1L, 2L)], file.path(tabs, "l2d_cpl_fc_checks.tsv"))
  tb4 <- sc(c(targs, "--score-label", "chain4")); rf4 <- if (file.exists(file.path(root, "fc_score", "chain4", "l2d_cpl_fc_rowF.tsv"))) rd_tab(file.path(root, "fc_score", "chain4", "l2d_cpl_fc_rowF.tsv")) else NULL   # L2D_C.F4_fix2: the tables are written before the non-zero exit
  ok(tb4$status == KL2F$exit_incomplete && !is.null(rf4) && all(rf4$row[rf4$main %in% TRUE] == "not_readable") && grepl("OPEN or incomplete", tb4$out) && { ln <- grep("STOP S-CF: the tables are written under", strsplit(tb4$out, "\n")[[1L]], value = TRUE); length(ln) == 1L && grepl("Missing: ", ln) && grepl("R1: ", ln) && grepl("R2: ", ln) && grepl("S: ", ln) }, "R5, Ver3, made to fail: a checks table with ONE row: every row F is `not_readable`, the tables are written, and the job exits 12 with a line that names what is missing (R1, R2, S rows)");   # L2D_C.F4_fix2
  use("Ver2"); tb4v <- fresh("kn_l2d_cpl_fc_score_Ver2.R", c(targs, "--score-label", "chain4v2"), sc_env); use("Ver3")
  ok(tb4v$status == 0L && !grepl("Missing:", tb4v$out), "R5, Ver2 on the same world: the tables are written with `not_readable` and the job exits 0 without a word (the defect)"); writeLines(chk_ok, file.path(tabs, "l2d_cpl_fc_checks.tsv"))   # L2D_C.F4_fix2
  file.rename(file.path(tabs, "l2d_cpl_fc_refcheck_all_2_of_2.tsv"), file.path(tabs, "hold_part2.tsv")); tb5 <- sc(c(targs, "--score-label", "chain5")); rf5 <- if (file.exists(file.path(root, "fc_score", "chain5", "l2d_cpl_fc_rowF.tsv"))) rd_tab(file.path(root, "fc_score", "chain5", "l2d_cpl_fc_rowF.tsv")) else NULL   # L2D_C.F4_fix2
  ok(tb5$status == KL2F$exit_incomplete && !is.null(rf5) && all(rf5$row[rf5$main %in% TRUE] == "not_readable") && grepl("Missing: .*C1 to C4", tb5$out), "R5, made to fail: part 2 of 2 of the references' checks missing: every row F is `not_readable`, exit 12, the line names `C1 to C4`"); file.rename(file.path(tabs, "hold_part2.tsv"), file.path(tabs, "l2d_cpl_fc_refcheck_all_2_of_2.tsv"))   # L2D_C.F4_fix2
  un2 <- rd_tab(ut); wtab(un2[-1L, ], file.path(tabs, "units_short.tsv")); tb6 <- sc(c(sub(ut, file.path(tabs, "units_short.tsv"), targs, fixed = TRUE), "--score-label", "chain6")); ok(tb6$status != 0L && grepl("option B plans", tb6$out), "made to fail: a units table with one data set fewer than the option plans: --tables stops (audit 17)")
  # L2D_C.F4_fix2 (begin): S3, the kept lists and the set-level axis table are asked for unless the call says that they are left out; Ver2 left both out silently
  targs0 <- setdiff(targs, c("--kept-dir", kdir, "--set-axis-file", axf)); targs0 <- targs0[seq_len(which(targs0 == "--failed-share-file") + 1L)]
  s3a <- sc(c(targs0, "--score-label", "chain_s3a")); ok(s3a$status != 0L && grepl("--tables needs --kept-dir", s3a$out) && !dir.exists(file.path(root, "fc_score", "chain_s3a")), "S3, Ver3, made to fail: --tables without --kept-dir and --set-axis-file stops and names --without-kept (no tables written)")
  s3b <- sc(c(targs0, "--kept-dir", kdir, "--score-label", "chain_s3b")); ok(s3b$status != 0L && grepl("--tables needs --set-axis-file", s3b$out), "S3, Ver3: --kept-dir without --set-axis-file stops and names --without-set-axis")
  s3c <- sc(c(targs0, "--without-kept", "--without-set-axis", "--score-label", "chain_s3c")); rf_c <- if (s3c$status == 0L) rd_tab(file.path(root, "fc_score", "chain_s3c", "l2d_cpl_fc_rowF.tsv")) else NULL
  ok(s3c$status == 0L && !any(rf_c$split_by == "kept") && grepl("LEFT OUT: the call said --without-kept", s3c$out) && grepl("LEFT OUT: the call said --without-set-axis", s3c$out), "S3, Ver3: --without-kept --without-set-axis in the call: the tables are written without the kept split and without trend 1 against the set level, and say so (LEFT OUT)")
  use("Ver2"); s3v <- fresh("kn_l2d_cpl_fc_score_Ver2.R", c(targs0, "--score-label", "chain_s3v2"), sc_env); use("Ver3")
  ok(s3v$status == 0L && !grepl("LEFT OUT", s3v$out), "S3, Ver2 on the same world: --tables without the kept lists and the axis table runs with exit 0 and leaves the kept split and trend 1 against the set level out silently (the defect)")
  # L2D_C.F4_fix2 (end)
}
cat(sprintf("\nchain: %d passed, %d failed, %.0f s\n", n_ok, fails, as.numeric(difftime(Sys.time(), t_start, units = "secs"))))
quit(status = if (fails) 1L else 0L)
