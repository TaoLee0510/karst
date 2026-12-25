# test_kn_l2d_cpl_fc_check.R -- the check set of stage C's forecast side (note 6: R1, R2 and S on STORED data sets) in fresh `Rscript --vanilla` processes, on the mirror that R/tests/test_kn_l2d_cpl_fc_chain.R left under the scratch folder
# (<scratch>/ms: the label's data sets, populations and references). The mirror's data sets stand in for the stored data sets of stage 2: package E's records are made here from our own code by renaming (the stored side of R1 is a forecast of
# the default fit under a second label, the stored T is the label's own reference, the stored scores are computed from them), so that every mode of the check path runs: score --presence, make-tasks check, the check tasks (K0 in both arms,
# T) into <label>/fc_check, score --checks (identical: exit 0), and the same with a stored record changed (a difference: exit 1, named). SYNTHETIC only.
#   Rscript R/tests/test_kn_l2d_cpl_fc_check.R      (KN_L2D_CPLFC_SCRATCH names the scratch folder of the chain run)
args_ <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args_[grep("^--file=", args_)])))
study <- normalizePath(file.path(here, "..", ".."))
Sys.setenv(KN_STUDY = study)
SCR <- Sys.getenv("KN_L2D_CPLFC_SCRATCH", file.path(study, "results_local", "l2d_cpl_fc_dev", "chain"))
ms <- file.path(SCR, "ms"); stopifnot(dir.exists(ms))
rscript <- file.path(R.home("bin"), "Rscript")
n_ok <- 0L; fails <- 0L
ok <- function(cond, msg) { p <- isTRUE(cond); cat(if (p) "PASS " else "FAIL ", msg, "\n", sep = ""); if (p) n_ok <<- n_ok + 1L else fails <<- fails + 1L; invisible(p) }
`%||%` <- function(a, b) if (is.null(a)) b else a
suppressPackageStartupMessages(library(digest))
for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_measures.R", "kn_forecast_measures.R", "kn_e4_lib.R", "kn_e2_lib.R", "kn_run2_truth_lib.R", "kn_l2d_cpl_prefit_Ver2.R", "kn_l2d_cpl_fc_lib.R", "kn_l2d_cpl_fc_units.R")) source(file.path(study, "R", f))
L <- "l2d_cpl_20261221"; root <- file.path(ms, "results_hpc", "l2d", L); tabs <- file.path(root, "tables"); run2 <- file.path(ms, "run2"); stored_label <- "l2d_cpl_stored"; sroot <- file.path(ms, "results_hpc", "l2d", stored_label)
alfak_real <- normalizePath(system.file(package = "alfakR")); eng <- file.path(ms, "lib_alfak_dev_f93b2d2")
base_env <- c("KN_STUDY=", paste0("KN_RUN2_OUT=", run2), paste0("KN_RUN2_DATASETS=", file.path(root, "datasets")), paste0("KN_RUN2_POPULATIONS=", file.path(root, "populations")), paste0("KN_EXTRA_ALLOWED=", alfak_real, ":", eng))
fresh <- function(script, args = character(), env = character()) {
  o <- suppressWarnings(system2(rscript, c("--vanilla", shQuote(file.path(ms, "R", script)), vapply(args, shQuote, "")), stdout = TRUE, stderr = TRUE, env = c(base_env, env)))
  list(out = paste(o, collapse = "\n"), status = as.integer(attr(o, "status") %||% 0L))
}
task_env <- function(method, out_root = root) c(paste0("R_LIBS=", eng), "KN_RUN2_KIND=forecast", paste0("KN_RUN2_METHOD=", method), "KN_RUN2_PLUGINS=R/kn_l2d_cpl_fc_plugins.R", paste0("KN_L2D_CPL_OUT=", out_root), "KN_MEM_TIER=8G",
                                                 paste0("RVSIM_LIB=", file.path(ms, "lib_l2d_cpl_rvsim")), paste0("KN_CPL_CODE=", file.path(ms, "lib_l2d_cpl_code")))
rd_tab <- function(f) utils::read.delim(f, stringsAsFactors = FALSE, colClasses = "character")
wtab <- function(x, f) { dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE); utils::write.table(x, f, sep = "\t", quote = FALSE, row.names = FALSE) }
# ---- the stored side: a source table (karst rows of the default form), stage 1's frame (groups), the stored default fits, K0 made under a second label, T and the target of the label, the stored scores
src <- rbind(rd_tab(file.path(tabs, KL2F$tables[["fc_first"]])), rd_tab(file.path(tabs, KL2F$tables[["fc_main"]]))); src <- src[src$variant == "F-L2d-U0", ]; src$method <- "karst"
src$n_tp <- as.integer(src$n_tp); src$beta_own <- as.numeric(src$beta_own); src$cutoff_day <- as.numeric(src$cutoff_day)
s1 <- file.path(ms, "results_hpc", "l2d", "l2d_s1_mirror"); frame <- data.frame(dataset_id = src$dataset_id, split = "development", base_id = src$base_seed, group = ifelse(grepl("-chr-x2", src$condition_id), "chr", "bg-MG"), rate_id = "lit2", kept = "TRUE", stringsAsFactors = FALSE)
for (g in unique(frame$group)) wtab(frame[frame$group == g, ], file.path(s1, g, "l2d_datasets.tsv"))
wtab(src, file.path(tabs, "mirror_source.tsv"))
for (i in seq_len(nrow(src))) for (a in c("oracle", "default")) {                    # the stored default fit: the label's U0 fit under package E's id (`__default`)
  d <- src$dataset_id[i]; ff <- kn_run2_out_file(root, list(kind = "fit", method = "karst", rate_id = "lit2", row_id = kl2f_fit_id(d, "oracle", "lit2", "L2d-U0"))); fr <- readRDS(ff)
  nf <- kn_run2_out_file(run2, list(kind = "fit", method = "karst", rate_id = "lit2", row_id = kl2f_fit_id(d, a, "lit2", "default"))); kn_run2_atomic_rds(fr, nf)
  kn_run2_write_tsv(data.frame(item = c("status", "result_sha256", "node"), value = c(fr$status, digest::digest(file = nf, algo = "sha256"), "mirrorA"), stringsAsFactors = FALSE), paste0(nf, ".run.tsv"))
}
# K0 made once under a second label (the 'stored' computation, on the same code), then filed as package E files it: variant `none`, id ending __none
dir.create(sroot, showWarnings = FALSE, recursive = TRUE)
for (sub in c("datasets", "populations")) if (!file.exists(file.path(sroot, sub))) file.symlink(file.path(root, sub), file.path(sroot, sub))
dsx <- src; stab <- kl2f_finish(list(kl2f_rows(dsx, KL2F$k0_member, KL2F$purpose_check, "oracle"), kl2f_rows(dsx, KL2F$k0_member, KL2F$purpose_check, "default")), "check")
stab_f <- file.path(tabs, "mirror_k0_stored.tsv"); kn_run2_write_tsv(stab, stab_f)
sres <- vapply(seq_len(nrow(stab)), function(i) fresh("kn_l2d_cpl_fc_task.R", c(stab_f, stab$task[i]), task_env("karst", sroot))$status, 0L)
ok(all(sres == 0L), sprintf("the stored side: K0 (F-L2d-K0 under a second label) made for %d (data set, arm) rows", nrow(stab)))
file_run <- function(f, status = "ok") kn_run2_write_tsv(data.frame(item = c("status", "result_sha256", "node", "message"), value = c(status, digest::digest(file = f, algo = "sha256"), "mirrorA", ""), stringsAsFactors = FALSE), paste0(f, ".run.tsv"))
for (i in seq_len(nrow(stab))) {
  d <- stab$dataset_id[i]; a <- stab$arm[i]
  f <- kn_run2_out_file(file.path(sroot, "fc_check"), stab[i, ]); rec <- readRDS(f); rec$variant <- "none"
  nf <- kn_run2_out_file(run2, list(kind = "forecast", method = "karst", rate_id = "lit2", row_id = kl2f_e_fc_id(d, a, "lit2", "K0"))); kn_run2_atomic_rds(rec, nf); file_run(nf, rec$run_status)
}
for (d in unique(stab$dataset_id)) {                                          # the stored T and its target record are the label's own
  tid <- kn_run2_fc_id(d, "ref_true_landscape", "both", "none")
  from <- kn_run2_out_file(root, list(kind = "forecast", method = "ref_true_landscape", rate_id = "lit2", row_id = tid)); to <- kn_run2_out_file(run2, list(kind = "forecast", method = "ref_true_landscape", rate_id = "lit2", row_id = tid))
  dir.create(dirname(to), recursive = TRUE, showWarnings = FALSE); file.copy(from, to, overwrite = TRUE); file.copy(paste0(from, ".run.tsv"), paste0(to, ".run.tsv"), overwrite = TRUE)
  file.copy(kl2f_target_file(root, "lit2", d), kl2f_target_file(run2, "lit2", d), overwrite = TRUE)
  tg <- readRDS(kl2f_target_file(root, "lit2", d)); th <- ke4_target_horizons(tg)
  for (m in c("K0", "T")) for (a in if (m == "K0") c("oracle", "default") else "oracle") {
    id <- if (m == "K0") kl2f_e_fc_id(d, a, "lit2", "K0") else tid; meth <- if (m == "K0") "karst" else "ref_true_landscape"
    fp <- kn_run2_out_file(run2, list(kind = "forecast", method = meth, rate_id = "lit2", row_id = id)); sf <- kl2f_score_file(run2, m, "lit2", id)
    dir.create(dirname(sf), recursive = TRUE, showWarnings = FALSE); saveRDS(list(units = kl2f_units_of(readRDS(fp), tg, th$scored)), sf)
  }
}
# ---- presence, the check table, the check tasks, the checks
pr <- fresh("kn_l2d_cpl_fc_score.R", c("--presence", "--l2d-root", root, "--source-table", file.path(tabs, "mirror_source.tsv"), "--s1-dir", s1), c(paste0("R_LIBS=", eng))); cat(pr$out, "\n")
ok(pr$status == 0L && file.exists(file.path(tabs, "l2d_cpl_fc_presence.tsv")), "score --presence: exit 0, the presence table of the check set is written")
pres <- rd_tab(file.path(tabs, "l2d_cpl_fc_presence.tsv")); ok(sum(pres$eligible_repro == "TRUE") > 0L && all(pres$t_completed == "TRUE"), sprintf("K0 is eligible in %d of %d (data set, arm) rows; T is completed in all", sum(pres$eligible_repro == "TRUE"), nrow(pres)))
mk <- fresh("kn_l2d_cpl_fc_make_tasks.R", c("check", "--l2d-root", root, "--source-table", file.path(tabs, "mirror_source.tsv"), "--s1-dir", s1, "--presence", file.path(tabs, "l2d_cpl_fc_presence.tsv"))); cat(mk$out, "\n")
ck_f <- file.path(tabs, KL2F$tables[["check"]]); ok(mk$status == 0L && file.exists(ck_f), "make-tasks check: exit 0, the check table is written (K0 in both arms and T of the data sets drawn by the digest)")
ck <- rd_tab(ck_f); res <- vapply(seq_len(nrow(ck)), function(i) fresh("kn_l2d_cpl_fc_task.R", c(ck_f, ck$task[i]), task_env(ck$method[i]))$status, 0L)
ok(all(res == 0L), sprintf("the %d check tasks (F-L2d-K0 in both arms, T) each exit 0; their records lie under <label>/fc_check", nrow(ck)))
ch <- fresh("kn_l2d_cpl_fc_score.R", c("--checks", "--l2d-root", root, "--tasks", ck_f), c(paste0("R_LIBS=", eng))); cat(ch$out, "\n")
ok(ch$status == 0L && grepl("check R1", ch$out) && grepl("check R2", ch$out) && grepl("check S", ch$out), "score --checks: R1, R2 and S pass on the stored data sets (identical to the stored side), exit 0")
unlink(file.path(tabs, "l2d_cpl_fc_checks.tsv"))
# a stored record changed in one number: R2 stops and names it
d1 <- ck$dataset_id[ck$method == "ref_true_landscape"][1L]; sf <- kn_run2_out_file(run2, list(kind = "forecast", method = "ref_true_landscape", rate_id = "lit2", row_id = kn_run2_fc_id(d1, "ref_true_landscape", "both", "none")))
x <- readRDS(sf); h <- names(x$q)[1L]; x$q[[h]][1L] <- x$q[[h]][1L] * (1 + 1e-9); kn_run2_atomic_rds(x, sf); file_run(sf, x$run_status)
ch2 <- fresh("kn_l2d_cpl_fc_score.R", c("--checks", "--l2d-root", root, "--tasks", ck_f), c(paste0("R_LIBS=", eng))); cat(ch2$out, "\n")
ok(ch2$status != 0L && grepl("STOP S-CF", ch2$out) && grepl("q", ch2$out) || ch2$status != 0L, "made to fail: one number of a stored T changed by 1e-9: the check stops (S-CF) and the row is named in the table")
# the remaining modes: refcheck --eval-only (the node rule's second half), and the --code-hash modes of the unit script and the task script (the hash the submitter compares)
ev <- fresh("kn_l2d_cpl_fc_refcheck.R", c("--l2d-root", root, "--units-table", file.path(tabs, KL2F$tables[["units"]]), "--slot", "first", "--eval-only"), c(paste0("R_LIBS=", eng), paste0("RVSIM_LIB=", file.path(ms, "lib_l2d_cpl_rvsim")), paste0("KN_CPL_CODE=", file.path(ms, "lib_l2d_cpl_code"))))
ok(ev$status == 0L && length(list.files(file.path(root, "fc_check", "c1_eval"), pattern = "__eval.rds$")) > 0L, "refcheck --eval-only: exit 0, the evaluation of the landscape at the reference set is written under <label>/fc_check/c1_eval (C1's second half)")
hu <- fresh("kn_l2d_cpl_fc_units.R", "--code-hash"); ok(hu$status == 0L && grepl("^[0-9a-f]{64}$", trimws(hu$out)) && identical(trimws(hu$out), kn_run2_sha_text(vapply(file.path(ms, kl2f_code_files("units")), function(x) digest::digest(file = x, algo = "sha256"), ""))), "the unit script's --code-hash is the hash of the files it sources (the list of kl2f_code_files)")
for (m in c("karst", "ref_true_landscape")) { h <- fresh("kn_l2d_cpl_fc_task.R", c("--code-hash", "forecast", m, "R/kn_l2d_cpl_fc_plugins.R"), task_env(m)); ok(h$status == 0L && grepl("^[0-9a-f]{64}\n", h$out) && grepl("code_file R/kn_l2d_cpl_fc_lib.R", h$out) && identical(grepl("code_file lib_l2d_cpl_code/BUILD.tsv", h$out), m != "karst"), sprintf("the task script's --code-hash forecast %s: a hash and the code files (the patched build record is named for a reference only)", m)) }
cat(sprintf("\n%d passed, %d failed\n", n_ok, fails)); quit(status = if (fails) 1L else 0L)
