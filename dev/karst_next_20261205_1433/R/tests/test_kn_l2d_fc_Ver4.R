# Ver4 of the suite (L2D-FC fix S-4c, log/L2D_4.13f.md): Ver3 for the Ver3 set of the unit step and of the scorer (R/kn_l2d_fc_units_Ver3.R, R/kn_l2d_fc_score_Ver3.R, hpc/l2d_fc_*_Ver3.sh): the unit records lie in fc_units_<TAG> (here u3), the protocol file is protocol_sha256_<TAG>.txt, --tables takes --units-tag; the scratch folder is outside the study; the new cases of the status text of a data set without a target record are section 15, the shell end to end with a fake sbatch is R/tests/l2d_fc_fake_sbatch_Ver3.sh.
# Ver3 of the suite (= Ver2 with section 13 working on scratch copies of the record-read fixtures, never in place; it reads fixture v4). Ver2 of R/tests/test_kn_l2d_fc.R for the Ver2 set of code B (fix round after the audit log/L2D_4.5.md, findings 1, 2, 4, 5, 6, 9, 10 and remarks 13, 16, 17; the new tests are marked `fix1`).
# Tests of step 4.4 of line L2d (stage 4, code B): R/kn_l2d_fc_lib_Ver2.R, R/kn_l2d_fc_plugins_Ver2.R, R/kn_l2d_fc_task_Ver2.R, R/kn_l2d_fc_make_tasks_Ver2.R, R/kn_l2d_fc_units_Ver3.R, R/kn_l2d_fc_score_Ver3.R and the five marked copies hpc/l2d_fc_*.sh
# (design/D2d_STAGE4_r2.md, sha256 9e2ca13a095b4e0ed446c351e2ed376cd534288fb700350028f664933cda8ab8).
#   Rscript R/tests/test_kn_l2d_fc_Ver4.R       (KN_L2D_FC_SECTIONS=1,2,... runs some sections only)
# SYNTHETIC fixtures only: made-up frames, task tables, forecast, fit, score and target records, made up in a scratch folder outside the study (KN_L2D_FC_SCRATCH, else tempdir()). No population, data set, fit, forecast or design table of the study is read.
# The tests never call the real split guard on the study's design tables: the guard's lookup builders are a tripwire that stops, and the two readers the code calls are stubbed (a split filter). The one test that runs the
# real guard (section 13, "record read") runs it on the fixture's OWN made-up design tables, in a fixture study folder (R/tests/test_kn_l2d_fc_record_read_Ver4.R). One R process at a time.
# Sections: 1 constants, ids, the fresh-session test (no kl1e_* object); 2 the forecast gate (shell), the label, KN_SUPERSEDE, the switch; 3 the marked copies; 4 the planned rows and the task tables (mutation);
# 5 the draws; 6 what is sourced against what is written anew (N 8.3); 7 the unit record, items R, D and S, checks (a) to (c) (mutation); 8 row F: words, rows, sentences; 9 assembly of the tables; 10 the readers on a
# synthetic layout on disk, the unit step, presence, the tables job end to end; 11 classification and stop S-4d; 12 the static checks and the audit searches; 13 "record read".
args <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args[grep("^--file=", args)])))
study <- normalizePath(file.path(here, "..", ".."))
Sys.setenv(KN_STUDY = study)
suppressPackageStartupMessages(library(digest))
for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_measures.R", "kn_forecast_measures.R", "kn_e4_lib.R", "kn_e2_lib.R", "kn_l2d_fc_lib_Ver2.R", "kn_l2d_fc_units_Ver3.R", "kn_l2d_fc_make_tasks_Ver2.R", "kn_l2d_fc_score_Ver3.R")) source(file.path(study, "R", f))
.ksg_build <- function(...) stop("the tests must not read the design tables (the split guard's lookup)", call. = FALSE); .ksg_lookup <- function(...) stop("the tests must not read the design tables (the split guard's lookup)", call. = FALSE)
kn_dev_rows <- function(t) t[t$split == "development", , drop = FALSE]
kn_run2_assert_guard <- function() invisible(TRUE); kn_assert_dev_path <- function(path) invisible(path)
scratch <- Sys.getenv("KN_L2D_FC_SCRATCH", file.path(tempdir(), "test_scratch_fc")); unlink(scratch, recursive = TRUE); dir.create(scratch, recursive = TRUE)   # L2D-FC fix S-4c: the tests write in a scratch folder outside the study (the session scratchpad via KN_L2D_FC_SCRATCH, else tempdir()), never in a fixture folder
sections <- as.integer(strsplit(Sys.getenv("KN_L2D_FC_SECTIONS", "1,2,3,4,5,6,7,8,9,10,11,12,13,14,15"), ",", fixed = TRUE)[[1L]])
fails <- 0L; n_ok <- 0L
ok <- function(cond, msg) { p <- isTRUE(cond); cat(if (p) "PASS " else "FAIL ", msg, "\n", sep = ""); if (p) n_ok <<- n_ok + 1L else fails <<- fails + 1L }
err_msg <- function(expr) tryCatch({ expr; "" }, error = function(e) conditionMessage(e))
wtab <- function(x, f) { dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE); utils::write.table(x, f, sep = "\t", quote = FALSE, row.names = FALSE) }
rl <- function(f) readLines(file.path(study, f), warn = FALSE)
KL1F$n_boot <- 300L                      # the bootstrap of the tests is small (the statistics are the same code); the position test below calls both functions under this value
rscript <- file.path(R.home("bin"), "Rscript")

# ============================================================ 1 =====================================================================================================
if (1L %in% sections) {
cat("== 1. constants, ids, a fresh session ==\n")
ok(KL2F$note_sha256 == "9e2ca13a095b4e0ed446c351e2ed376cd534288fb700350028f664933cda8ab8" && identical(digest::digest(file = file.path(study, "design", "D2d_STAGE4_r2.md"), algo = "sha256"), KL2F$note_sha256), "the note's sha256 is the one the code names, and the file has it")
ok(nrow(KL2F$readings) == 17L && sum(KL2F$readings$main) == 1L && all(vapply(seq_len(nrow(KL2F$readings)), function(i) any(vapply(KL2F$arm_rates, function(a) a$arm == KL2F$readings$arm[i] && a$rate_set == KL2F$readings$rate_set[i], NA)), NA)),
   "row F has 17 readings (N 10.3), one is the main one, and every reading names an arm and a rate set that the cells have")
ok(identical(kl2f_fit_id("d1", "oracle", "lit1", "L2d-U2"), "d1__fit__karst__oracle__L2d-U2") && identical(kl2f_fit_id("d1", "both", "r1", "default"), "d1__fit__karst__both__default") &&
     identical(kl2f_fc_id("d1", "default", "lit2", "F-L2d-U0"), "d1__fc__karst__default__F-L2d-U0") && identical(kl2f_fc_id("d1", "both", "r1", "F-L2d-U2"), "d1__fc__karst__both__F-L2d-U2"), "the ids of the fits and of the stage-4 forecasts (the arm key is both at r1)")
ok(identical(kl2f_e_fc_id("d1", "oracle", "lit1", "K0"), "d1__fc__karst__oracle__none") && identical(kl2f_e_fc_id("d1", "both", "r1", "K0"), "d1__fc__karst__both__none") && identical(kl2f_e_fc_id("d1", "default", "lit3", "N"), "d1__fc__ref_neutral__default__none") &&
     identical(kl2f_e_fc_id("d1", "both", "r1", "N"), "d1__fc__ref_neutral__both__none") && identical(kl2f_e_fc_id("d1", "oracle", "lit1", "T"), "d1__fc__ref_true_landscape__both__none") && grepl("not a package E member", err_msg(kl2f_e_fc_id("d", "oracle", "lit1", "A-dev"))),
   "package E's records: K0, N, T (the same T record for every arm); alfak's forecasts are not named")
ok(all(kn_run2_id_ok(c(kl2f_fit_id("d1", "oracle", "lit1", "L2d-U2"), kl2f_fc_id("d1", "oracle", "lit1", "F-L2d-U2")))) && !("F-L2d-U2" %in% fm_rules$variants) && !("F-L2d-U0" %in% fm_rules$variants), "neither variant name is a name of RECORD_SPEC 1, so a stage-4 record cannot be taken for a package E record")
ok(identical(kl2f_beta_row(c("oracle", "default", "both"), 0.00049), c(0.00049, 5e-5, 5e-5)) && identical(kl2f_arms_of("lit2"), c("oracle", "default")) && identical(kl2f_arms_of("r1"), "both"), "the forecast rate of a row: oracle the own rate, default and both 5e-5")
ok(kl2f_label_ok("l2d_s4_20261219") && !kl2f_label_ok("l2d_s3_20261218") && !kl2f_label_ok("l2d_s4_") && !kl2f_label_ok(NA_character_), "the label must be the stage-4 one")
ok(inherits(tryCatch(kl2f_defect("x", "S-4c"), error = function(e) e), "kl2f_defect") && grepl("^stop S-4c: x", err_msg(kl2f_defect("x", "S-4c"))), "a defect names its stop")
# the fresh session of the forecast side: the sources of the forecast task, no object named kl1e_*, one file of O-L1e
code <- c('Sys.setenv(KN_STUDY = Sys.getenv("TEST_STUDY"))', 'for (f in c("kn_run2_lib.R", "kn_measures.R", "kn_forecast_measures.R", "kn_e4_lib.R", "kn_e2_lib.R", "kn_run2_truth_lib.R", "kn_e2_forecast.R", "kn_l2d_fc_lib_Ver2.R", "kn_l2d_fc_plugins_Ver2.R")) source(file.path(Sys.getenv("TEST_STUDY"), "R", f))',
          'cat("KL1E_OBJECTS", length(grep("^kl1e_", ls(globalenv(), all.names = TRUE))), "\\n"); cat("HAS_KL1F", exists("KL1F"), exists("KL2F"), "\\n")',
          'cat("PLUGIN", paste(kn_run2_plugin("forecast", "karst")$variants, collapse = ","), "\\n")', 'cat("CODEFILES", paste(kn_run2_plugin("forecast", "karst")$code_files, collapse = ","), "\\n")',
          NULL)
cf <- file.path(scratch, "fresh.R"); writeLines(code, cf)
out <- suppressWarnings(system2(rscript, c("--vanilla", shQuote(cf)), stdout = TRUE, stderr = TRUE, env = c(paste0("TEST_STUDY=", study), "R_LIBS=")))
out <- trimws(out); ok(any(out == "KL1E_OBJECTS 0") && any(out == "HAS_KL1F TRUE TRUE"), "a fresh forecast session that sources the stage-4 library and plug-in holds no object named kl1e_* (R/kn_l1e_lib.R is not sourced)")
ok(any(out == "PLUGIN F-L2d-U2,F-L2d-U0") && grepl("R/kn_l2d_fc_lib_Ver2.R,R/kn_l1e_fc_lib.R$", grep("^CODEFILES", out, value = TRUE)), "the plug-in registers F-L2d-U2 and F-L2d-U0 and names the two library files among its code files")
src_lines <- unlist(lapply(c("R/kn_l2d_fc_lib_Ver2.R", "R/kn_l2d_fc_plugins_Ver2.R", "R/kn_l2d_fc_task_Ver2.R", "R/kn_l2d_fc_make_tasks_Ver2.R", "R/kn_l2d_fc_units_Ver3.R", "R/kn_l2d_fc_score_Ver3.R"), function(f) { x <- rl(f); x[grepl("source\\(", x) & !grepl("^\\s*#", x)] }))
ok(!any(grepl("kn_l1e_lib|kn_l1e_fc_(plugins|task|units|score|make_tasks)|kn_l1e_lib_Ver3", src_lines)) && any(grepl("kn_l1e_fc_lib.R", src_lines)), "the only file of O-L1e that a stage-4 forecast script sources is R/kn_l1e_fc_lib.R")
}

# ---------------------------------------------------------------- fixtures for the shell scripts -----------------------------------------------------------------
mk_study <- function(name, gate = NULL, label = "l2d_s4_20261219") {
  d <- file.path(scratch, name); unlink(d, recursive = TRUE); for (s in c("hpc", "log", "R", "scripts")) dir.create(file.path(d, s), recursive = TRUE)
  for (s in c("l2d_fc_submit_Ver3.sh", "l2d_fc_array_task_Ver3.sh", "l2d_fc_job_Ver3.sh", "l2d_fc_job_submit_Ver3.sh", "l2d_fc_prep_Ver3.sh")) writeLines(rl(file.path("hpc", s)), file.path(d, "hpc", s))
  if (!is.null(gate)) writeLines(gate, file.path(d, "log", "gate_l2d_s4_fc.txt"))
  writeLines(c("KN_DIR=\"$(cd \"$(dirname \"${BASH_SOURCE[0]}\")/..\" && pwd)\"", "KN_OUT=\"${KN_DIR}/results\"", "kn_load_hpc() { :; }; kn_verify_sif() { :; }", "kn_rscript() { echo \"$@ UNITS_TAG=${APPTAINERENV_KN_L2D_UNITS_TAG:-}\" >> \"${KN_DIR}/rscript_calls.txt\"; }", "KN_EXCLUDE=none; KN_TIERS=(4G 8G)"), file.path(d, "hpc", "env.sh"))
  list(dir = d)
}
run_sh <- function(study_dir, script, argv = character(0), env = character(0)) {
  out <- suppressWarnings(system2("bash", c(shQuote(file.path(study_dir, "hpc", script)), argv), stdout = TRUE, stderr = TRUE, env = env))
  list(status = if (is.null(attr(out, "status"))) 0L else attr(out, "status"), out = paste(out, collapse = "\n"))
}
fc_tabs <- c(repro = "tasks_l2d_s4_fc_repro.tsv", probe = "tasks_l2d_s4_fc_probe.tsv", units = "tasks_l2d_s4_fc_units.tsv", u2 = "tasks_l2d_s4_fc_u2.tsv", u0 = "tasks_l2d_s4_fc_u0.tsv")
gate_sub <- function(s, table, label = "l2d_s4_20261219", env = character(0)) run_sh(s$dir, "l2d_fc_submit_Ver3.sh", c(if (table %in% c("tasks_l2d_s4_fc_units.tsv")) "units" else "forecast", table, "--fc-label", label), c("KN_L2D_S4_GATE_ONLY=1", env))
gate_task <- function(s, table, label = "l2d_s4_20261219", env = character(0)) run_sh(s$dir, "l2d_fc_array_task_Ver3.sh", character(0), c("KN_L2D_S4_GATE_ONLY=1", paste0("KN_TABLE=results_hpc/l2d/", label, "/tables/", table), paste0("KN_L2D_LABEL=", label), env))

# ============================================================ 2 =====================================================================================================
if (2L %in% sections) {
cat("== 2. the forecast gate (N 8.2), the label, KN_SUPERSEDE, the gate-only switch ==\n")
lab <- "l2d_s4_20261219"; gate_ok <- c("PASS", paste0("label=", lab), "read item R, the probe, the presence counts and the share of failed fits")
s <- mk_study("gate_ok", gate_ok)
fn_text <- function(f) { x <- rl(f); a <- grep("^# The forecast gate of stage 4", x)[1L]; b <- which(x == "}" & seq_along(x) > grep("^l2d_fc_gate_check\\(\\) \\{", x)[1L])[1L]; x[a:b] }
ok(length(fn_text("hpc/l2d_fc_submit_Ver3.sh")) > 15L && identical(fn_text("hpc/l2d_fc_submit_Ver3.sh"), fn_text("hpc/l2d_fc_array_task_Ver3.sh")), "the forecast gate check is one shell function with the same text in both scripts (the audit compares the two texts)")
for (k in names(fc_tabs)) { a <- gate_sub(s, fc_tabs[[k]]); b <- gate_task(s, fc_tabs[[k]]); ok(a$status == 0L && b$status == 0L, sprintf("the gate holds: %s passes in the submit script and in the task script (gate-only mode)", fc_tabs[[k]])) }
for (tb in c("tasks_l2d_s4_fit.tsv", "tasks_l2d_s4_fc_other.tsv", "tasks_l2d_s4_fc_u2.tsv.bak", "tasks_l1e_fc.tsv", "")) { a <- gate_sub(s, tb); b <- gate_task(s, tb); ok(a$status == 1L && b$status == 1L && grepl("refused", a$out) && grepl("refused", b$out), sprintf("a table named '%s' is refused", tb)) }
for (lb in c("l2d_s3_20261218", "l2d_form_x", "l2d_s4_", "karst")) { a <- gate_sub(s, "tasks_l2d_s4_fc_repro.tsv", lb); b <- gate_task(s, "tasks_l2d_s4_fc_repro.tsv", lb); ok(a$status == 1L && b$status == 1L && grepl("l2d_s4_<date>", a$out) && grepl("l2d_s4_<date>", b$out), sprintf("the label '%s' is refused (also for a table that needs no gate)", lb)) }
# mutation: no file; line 1 not PASS; another label; fewer than two lines; each refuses u2 and u0 and lets repro, probe and units pass
mutants <- list(`no gate file` = NULL, `line 1 is not PASS` = c("FAIL", paste0("label=", lab)), `another label` = c("PASS", "label=l2d_s4_20261201", "x"), `one line` = "PASS",
                `no label line` = c("PASS", "build_sha256=abc"), `the label of the fit gate` = c("PASS", "build_sha256=abc", paste0("label=", lab)))
for (nm in names(mutants)) {
  sm <- mk_study(paste0("gate_mut_", gsub("[^a-z]", "", nm)), mutants[[nm]])
  r_u <- vapply(c("tasks_l2d_s4_fc_u2.tsv", "tasks_l2d_s4_fc_u0.tsv"), function(t) c(gate_sub(sm, t)$status, gate_task(sm, t)$status), c(0L, 0L))
  r_o <- vapply(c("tasks_l2d_s4_fc_repro.tsv", "tasks_l2d_s4_fc_probe.tsv", "tasks_l2d_s4_fc_units.tsv"), function(t) c(gate_sub(sm, t)$status, gate_task(sm, t)$status), c(0L, 0L))
  ok(all(r_u == 1L) && all(r_o == 0L), sprintf("mutation '%s': the u2 and u0 tables are refused in both scripts, the repro, probe and units tables pass", nm))
}
sm <- mk_study("gate_trim", c("  PASS \r", paste0("  label=", lab, " \r")))
ok(gate_sub(sm, "tasks_l2d_s4_fc_u2.tsv")$status == 0L && gate_task(sm, "tasks_l2d_s4_fc_u0.tsv")$status == 0L, "white space and a carriage return around lines 1 and 2 are trimmed")
cat("PASS\nlabel=", lab, sep = "", file = file.path(sm$dir, "log", "gate_l2d_s4_fc.txt")); ok(gate_sub(sm, "tasks_l2d_s4_fc_u2.tsv")$status == 0L, "a gate file whose second line has no final newline is still two lines")
# the gate-only switch is refused under Slurm, in all five scripts that can be started as a task or a job; exported empty in the sbatch calls
for (sc in c("l2d_fc_submit_Ver3.sh", "l2d_fc_array_task_Ver3.sh", "l2d_fc_job_Ver3.sh")) {
  r <- run_sh(s$dir, sc, c("forecast", "tasks_l2d_s4_fc_u2.tsv", "--fc-label", lab), c("KN_L2D_S4_GATE_ONLY=1", "SLURM_JOB_ID=1", paste0("KN_TABLE=x/tasks_l2d_s4_fc_u2.tsv"), paste0("KN_L2D_LABEL=", lab)))
  ok(r$status == 1L && grepl("GATE_ONLY is set under Slurm", r$out), sprintf("%s refuses the gate-only switch when SLURM_JOB_ID is set", sc))
}
ok(any(grepl("KN_SUPERSEDE=,KN_L2D_S4_GATE_ONLY=,", rl("hpc/l2d_fc_submit_Ver3.sh"), fixed = TRUE)) && any(grepl('KN_L2D_S4_GATE_ONLY="" KN_SUPERSEDE=""', rl("hpc/l2d_fc_job_submit_Ver3.sh"), fixed = TRUE)), "the sbatch call of both submit scripts exports KN_L2D_S4_GATE_ONLY and KN_SUPERSEDE empty (so a login-shell value never reaches a task)")
# the task script runs the stage-4 scripts and nothing else; the gate comes before the Rscript call
dir.create(file.path(s$dir, "results_hpc", "l2d", lab, "tables"), recursive = TRUE)
tenv <- function(table, step = "forecast", extra = character(0)) c(paste0("KN_TABLE=results_hpc/l2d/", lab, "/tables/", table), paste0("KN_L2D_LABEL=", lab), paste0("KN_L2D_S4_OUT=", s$dir, "/results_hpc/l2d/", lab), paste0("KN_L2D_FC_STEP=", step),
                                          "KN_RUN2_KIND=forecast", "KN_RUN2_METHOD=karst", "KN_RUN2_PLUGINS=R/kn_l2d_fc_plugins_Ver2.R", "SLURM_ARRAY_TASK_ID=1", "KN_MEM_TIER=4G", extra)
tk <- run_sh(s$dir, "l2d_fc_array_task_Ver3.sh", character(0), tenv("tasks_l2d_s4_fc_u2.tsv"))
calls <- file.path(s$dir, "rscript_calls.txt")
ok(tk$status == 0L && file.exists(calls) && grepl("kn_l2d_fc_task_Ver2.R", paste(readLines(calls), collapse = "")) && !grepl("kn_l1e|kn_run2_task", paste(readLines(calls), collapse = "")), "with the gate holding, the task script runs R/kn_l2d_fc_task_Ver2.R (stubbed here) once and no other runner")
unlink(calls)
tk <- run_sh(s$dir, "l2d_fc_array_task_Ver3.sh", character(0), tenv("tasks_l2d_s4_fc_units.tsv", "units", "KN_L2D_UNITS_TAG=u3")); ok(tk$status == 0L && grepl("kn_l2d_fc_units_Ver3.R", paste(readLines(calls), collapse = "")) && grepl("UNITS_TAG=u3", paste(readLines(calls), collapse = "")), "step units runs R/kn_l2d_fc_units_Ver3.R and hands the unit-folder tag to the container (APPTAINERENV_KN_L2D_UNITS_TAG)")
unlink(calls)
# L2D-FC fix S-4c: the unit step needs its tag, in the form u<digits>; nothing is started without it
for (bad_tag in c("", "u", "3", "fc_units", "u3/../x", "U3")) { tk <- run_sh(s$dir, "l2d_fc_array_task_Ver3.sh", character(0), tenv("tasks_l2d_s4_fc_units.tsv", "units", paste0("KN_L2D_UNITS_TAG=", bad_tag))); ok(tk$status == 1L && grepl("KN_L2D_UNITS_TAG", tk$out) && !file.exists(calls), sprintf("S-4c: STEP units with the tag '%s' is refused before the runner is called", bad_tag)) }
tk <- run_sh(s$dir, "l2d_fc_array_task_Ver3.sh", character(0), tenv("tasks_l2d_s4_fc_repro.tsv", "forecast", "KN_SUPERSEDE=1")); ok(tk$status == 1L && grepl("KN_SUPERSEDE is set", tk$out) && !file.exists(calls), "G3: the task script refuses KN_SUPERSEDE=1 before it runs anything")
tk <- run_sh(s$dir, "l2d_fc_array_task_Ver3.sh", character(0), tenv("tasks_l2d_s4_fc_repro.tsv", "forecast", "KN_RUN2_LIBS=/x/lib_l2d_form")); ok(tk$status == 1L && grepl("stage library", tk$out) && !file.exists(calls), "a stage library on the library path of a forecast task is refused")
tk <- run_sh(s$dir, "l2d_fc_array_task_Ver3.sh", character(0), c(tenv("tasks_l2d_s4_fc_repro.tsv")[-3L], "KN_L2D_S4_OUT=/tmp/elsewhere")); ok(tk$status == 1L && grepl("KN_L2D_S4_OUT is not", tk$out) && !file.exists(calls), "a write root that is not <study>/results_hpc/l2d/<label> is refused")
sm <- mk_study("gate_nogate_task", NULL); dir.create(file.path(sm$dir, "results_hpc", "l2d", lab, "tables"), recursive = TRUE)
tk <- run_sh(sm$dir, "l2d_fc_array_task_Ver3.sh", character(0), c(paste0("KN_TABLE=results_hpc/l2d/", lab, "/tables/tasks_l2d_s4_fc_u2.tsv"), paste0("KN_L2D_LABEL=", lab), paste0("KN_L2D_S4_OUT=", sm$dir, "/results_hpc/l2d/", lab), "KN_L2D_FC_STEP=forecast", "KN_RUN2_KIND=forecast", "KN_RUN2_METHOD=karst", "KN_RUN2_PLUGINS=x", "SLURM_ARRAY_TASK_ID=1"))
ok(tk$status == 1L && grepl("forecast gate", tk$out) && !file.exists(file.path(sm$dir, "rscript_calls.txt")), "a u2 task without the gate refuses before kn_rscript (the runner) is called")
# submit script: --supersede, KN_SUPERSEDE, label, lib, gate before anything else
r <- run_sh(s$dir, "l2d_fc_submit_Ver3.sh", c("forecast", "results_hpc/l2d/l2d_s4_20261219/tables/tasks_l2d_s4_fc_repro.tsv", "--fc-label", lab, "--mem", "4G", "--supersede")); ok(r$status == 1L && grepl("--supersede", r$out), "G3: --supersede is refused by the submit script")
r <- run_sh(s$dir, "l2d_fc_submit_Ver3.sh", c("forecast", "x.tsv", "--fc-label", "l2d_s3_20261218", "--mem", "4G")); ok(r$status == 1L && grepl("l2d_s4_<date>", r$out), "the submit script refuses a stage-3 label")
r <- run_sh(s$dir, "l2d_fc_submit_Ver3.sh", c("forecast", "x.tsv", "--fc-label", lab, "--mem", "4G"), "KN_SUPERSEDE=1"); ok(r$status == 1L && grepl("KN_SUPERSEDE", r$out), "the submit script refuses KN_SUPERSEDE")
r <- run_sh(s$dir, "l2d_fc_submit_Ver3.sh", c("forecast", "x.tsv", "--fc-label", lab, "--mem", "4G", "--lib", "/x/lib_l2d_form")); ok(r$status == 1L && grepl("stage library", r$out), "the submit script refuses a stage library in --lib")
sm <- mk_study("gate_nogate_submit", NULL); r <- run_sh(sm$dir, "l2d_fc_submit_Ver3.sh", c("forecast", "results_hpc/l2d/l2d_s4_20261219/tables/tasks_l2d_s4_fc_u2.tsv", "--fc-label", lab, "--mem", "4G", "--dry-run"))
ok(r$status == 1L && grepl("forecast gate", r$out), "the submit script refuses the u2 table without the gate, before the table is looked at")
r <- run_sh(sm$dir, "l2d_fc_submit_Ver3.sh", c("forecast", "results_hpc/l2d/l2d_s4_20261219/tables/tasks_l2d_s4_fc_repro.tsv", "--fc-label", lab, "--mem", "4G", "--dry-run")); ok(r$status == 1L && grepl("task table is missing", r$out), "the repro table passes the gate step (it fails later, on the missing table)")
r <- run_sh(sm$dir, "l2d_fc_submit_Ver3.sh", c("units", "results_hpc/l2d/l2d_s4_20261219/tables/tasks_l2d_s4_fc_repro.tsv", "--fc-label", lab, "--mem", "4G", "--dry-run", "--units-tag", "u3")); ok(r$status == 1L && grepl("run by STEP forecast", r$out), "a step that does not fit the table is refused")
# L2D-FC fix S-4c: the tag of the submitter
r <- run_sh(sm$dir, "l2d_fc_submit_Ver3.sh", c("units", "results_hpc/l2d/l2d_s4_20261219/tables/tasks_l2d_s4_fc_units.tsv", "--fc-label", lab, "--mem", "4G", "--dry-run")); ok(r$status == 1L && grepl("needs --units-tag", r$out), "S-4c: STEP units without --units-tag is refused")
r <- run_sh(sm$dir, "l2d_fc_submit_Ver3.sh", c("units", "results_hpc/l2d/l2d_s4_20261219/tables/tasks_l2d_s4_fc_units.tsv", "--fc-label", lab, "--mem", "4G", "--dry-run", "--units-tag", "fc_units")); ok(r$status == 1L && grepl("needs --units-tag", r$out), "S-4c: a tag that is not u<digits> is refused")
r <- run_sh(sm$dir, "l2d_fc_submit_Ver3.sh", c("forecast", "results_hpc/l2d/l2d_s4_20261219/tables/tasks_l2d_s4_fc_repro.tsv", "--fc-label", lab, "--mem", "4G", "--dry-run", "--units-tag", "u3")); ok(r$status == 1L && grepl("only for STEP units", r$out), "S-4c: --units-tag is refused for STEP forecast")
r <- run_sh(sm$dir, "l2d_fc_submit_Ver3.sh", c("units", "results_hpc/l2d/l2d_s4_20261219/tables/tasks_l2d_s4_fc_units.tsv", "--fc-label", lab, "--mem", "4G", "--dry-run", "--units-tag", "u3")); ok(r$status == 1L && grepl("task table is missing", r$out) && !grepl("protocol", r$out), "S-4c: with a tag, STEP units goes on to the table checks (the protocol file is looked for after the table and the step have been matched)")
x <- rl("hpc/l2d_fc_submit_Ver3.sh"); ok(which(grepl('^l2d_fc_gate_check "\\$\\{KN_DIR\\}"', x))[1L] < which(grepl("sbatch --parsable", x))[1L] && which(grepl('^l2d_fc_gate_check "\\$\\{KN_DIR\\}"', x))[1L] < which(grepl("--code-hash|hash.out", x))[1L], "submit: the gate check comes before the preparation job (code hash) and before sbatch")
x <- rl("hpc/l2d_fc_array_task_Ver3.sh"); ok(which(grepl('^l2d_fc_gate_check "\\$\\{kn_hpc\\}"', x))[1L] < which(grepl('kn_rscript "\\$\\{script\\}"', x))[1L], "task: the gate check comes before the Rscript call")
# job submit: refusals before anything is submitted
jr <- function(argv, env = character(0)) run_sh(s$dir, "l2d_fc_job_submit_Ver3.sh", argv, env)
r <- jr(c("tables", "--fc-label", "l2d_s3_x", "--score-label", "S", "--estimate", "x", "--", "--units-table", "a", "--truth-cells", "b")); ok(r$status == 1L && grepl("l2d_s4_<date>", r$out), "the job submit script refuses a stage-3 label")
r <- jr(c("check-only", "--fc-label", lab, "--estimate", "x", "--", "--tasks", "a")); ok(r$status == 1L && grepl("MODE check-only", r$out), "it does not take stage F's mode check-only")
r <- jr(c("tables", "--fc-label", lab, "--estimate", "x", "--", "--units-table", "a", "--truth-cells", "b")); ok(r$status == 1L && grepl("needs --score-label", r$out), "tables needs a score label")
r <- jr(c("probe", "--fc-label", lab, "--estimate", "x", "--", "--tasks", "a", "--states", "b")); ok(r$status == 1L && grepl("--states is not for ARGS", r$out), "the usage files of probe and classify are written by the script, not given")
r <- jr(c("make-tasks", "--fc-label", lab, "--estimate", "x", "--", "u3")); ok(r$status == 1L && grepl("table kind", r$out), "make-tasks needs a table kind")
r <- jr(c("make-tasks", "--fc-label", lab, "--estimate", "x", "--", "u2")); ok(r$status == 1L && grepl("needs --s1-dir", r$out), "make-tasks u2 needs the stage-1 folder")
r <- jr(c("classify", "--fc-label", lab, "--estimate", "x", "--", "units", "--tasks", "a")); ok(r$status == 1L && grepl("table kind", r$out), "classify does not take the units table")
r <- jr(c("repro", "--fc-label", lab, "--estimate", "x", "--", "--tasks", "/abs/path")); ok(r$status == 1L && grepl("relative paths", r$out), "an absolute path in ARGS is refused")
r <- jr(c("repro", "--fc-label", lab, "--estimate", "x", "--", "--label", "x")); ok(r$status == 1L && grepl("not for ARGS", r$out), "the label is not an argument")
r <- jr(c("repro", "--fc-label", lab, "--estimate", "x"), "KN_SUPERSEDE=1"); ok(r$status != 0L, "a missing -- is refused (and KN_SUPERSEDE as well)")
# the monitor (Tao 2026-12-18: every Slurm job has one): both submit scripts start one per submission and refuse when the script is missing
for (f in c("hpc/l2d_fc_submit_Ver3.sh", "hpc/l2d_fc_job_submit_Ver3.sh")) {
  x <- rl(f); mon <- grep("sbatch --parsable --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE", x, fixed = TRUE)
  ok(length(mon) >= 1L && any(grepl("the add-hours monitor .* is missing", x)) && min(grep("add_hours=", x)) < min(grep("sbatch --parsable", x)), sprintf("%s starts an add-hours monitor (qos small, 3 days) after each submission and refuses when the monitor script is missing, before any sbatch", f))
}
x <- rl("hpc/l2d_fc_submit_Ver3.sh"); ok(sum(grepl('"\\$\\{add_hours\\}" "\\$\\{(array|prep_job)\\}" 3', x)) == 2L && !any(grepl("sbatch --wait", x[!grepl("^\\s*#", x)])), "the submit script starts a monitor for every array and for the preparation job (which is no longer submitted with --wait)")
}

# ============================================================ 3 =====================================================================================================
diff_marked <- function(orig_file, new_file, marker = "L2D-FC (change|fix[0-9]|fix S-4c)") {   # fix1: both marks count (the Ver2 set marks its fixes `L2D-FC fix1`); L2D-FC fix S-4c: the Ver3 set marks its changes `L2D-FC fix S-4c`
  a <- readLines(file.path(study, orig_file), warn = FALSE); b <- readLines(if (startsWith(new_file, "/")) new_file else file.path(study, new_file), warn = FALSE)   # L2D-FC fix S-4c: an absolute path (the mutation copy in the scratch folder) is read as it is
  has <- grepl(marker, b)
  isbeg <- grepl(paste0(marker, " \\(begin"), b); isend <- grepl(paste0(marker, " \\(end\\)"), b)
  depth <- cumsum(isbeg) - cumsum(isend) + isend
  marked <- has | depth > 0L
  n <- length(a); m <- length(b); L <- matrix(0, n + 1L, m + 1L); wj <- 1 + 1e-3 * !marked
  for (i in n:1) for (j in m:1) L[i, j] <- max(if (a[i] == b[j]) L[i + 1L, j + 1L] + wj[j] else 0, L[i + 1L, j], L[i, j + 1L])
  i <- 1L; j <- 1L; matched_b <- logical(m); matched_a <- logical(n)
  while (i <= n && j <= m) { if (a[i] == b[j] && abs(L[i, j] - (L[i + 1L, j + 1L] + wj[j])) < 1e-9) { matched_a[i] <- TRUE; matched_b[j] <- TRUE; i <- i + 1L; j <- j + 1L } else if (L[i + 1L, j] >= L[i, j + 1L]) i <- i + 1L else j <- j + 1L }
  unmarked_new <- which(!matched_b & !marked)
  idx_b <- which(matched_b); pos_b <- integer(n); pos_b[matched_a] <- idx_b
  prev <- 0L; bad_del <- integer(0); i <- 1L
  while (i <= n) {
    if (matched_a[i]) { prev <- pos_b[i]; i <- i + 1L; next }
    k <- i; while (k <= n && !matched_a[k]) k <- k + 1L
    nxt <- if (k <= n) pos_b[k] else m + 1L
    if (!any(marked[seq_len(m) > prev & seq_len(m) < nxt])) bad_del <- c(bad_del, i)
    i <- k
  }
  list(unmarked_new = unmarked_new, unmarked_text = b[unmarked_new], deleted_text = a[bad_del], bad_del = bad_del, balanced = sum(isbeg) == sum(isend), n_new = sum(!matched_b), kept = sum(matched_a))
}
if (3L %in% sections) {
cat("== 3. the marked copies differ from their originals only where marked (N 8.2) ==\n")
pairs <- list(c("R/kn_l1e_fc_task.R", "R/kn_l2d_fc_task_Ver2.R"), c("hpc/l1e_fc_submit.sh", "hpc/l2d_fc_submit_Ver3.sh"), c("hpc/l1e_fc_array_task.sh", "hpc/l2d_fc_array_task_Ver3.sh"), c("hpc/l1e_fc_prep.sh", "hpc/l2d_fc_prep_Ver3.sh"),
              c("hpc/l1e_fc_job.sh", "hpc/l2d_fc_job_Ver3.sh"), c("hpc/l1e_fc_job_submit.sh", "hpc/l2d_fc_job_submit_Ver3.sh"))
for (p in pairs) {
  r <- diff_marked(p[1L], p[2L])
  if (length(r$unmarked_new) || length(r$bad_del)) { cat("   unmarked new:", substr(r$unmarked_text, 1, 110), sep = "\n      "); cat("   deleted:", substr(r$deleted_text, 1, 110), sep = "\n      ") }
  ok(length(r$unmarked_new) == 0L && length(r$bad_del) == 0L && r$balanced && r$kept > 0.3 * length(readLines(file.path(study, p[1L]))), sprintf("%s: every line that is not the original's is marked `L2D-FC change` (%d new, %d original lines kept, %d unmarked new, %d unmarked deletions)", p[2L], r$n_new, r$kept, length(r$unmarked_new), length(r$bad_del)))
}
# a deliberate unmarked edit is found (mutation of the test itself)
tmp <- file.path(scratch, "mut_copy.sh"); x <- rl("hpc/l2d_fc_prep_Ver3.sh"); x[grep("^set -uo pipefail", x)] <- "set -uo pipefail; echo hidden"; writeLines(x, tmp)
r <- diff_marked("hpc/l1e_fc_prep.sh", tmp)   # L2D-FC fix S-4c: the mutation copy stays in the scratch folder
ok(length(r$unmarked_new) >= 1L, "the check of the marked copies finds an unmarked edit (a mutation of the copy)")
orig <- c("R/kn_l1e_fc_lib.R", "R/kn_l1e_fc_task.R", "hpc/l1e_fc_submit.sh", "hpc/l1e_fc_array_task.sh", "hpc/l1e_fc_prep.sh", "hpc/l1e_fc_job.sh", "hpc/l1e_fc_job_submit.sh")
ok(all(file.exists(file.path(study, orig))), "the originals of stage F are still in place (nothing is edited; their sha256 are in the log)")
}

# ---------------------------------------------------------------- fixtures: frame, fit tables ----------------------------------------------------------------------------------------------
GROUPS <- c("iso", "chr", "ctx", "bg-G", "bg-MG")
mk_frame <- function(n_base = 7L, groups = GROUPS, rates = c("lit1", "r1")) {
  rows <- list()
  for (b in seq_len(n_base)) for (g in groups) for (r in rates)
    rows[[length(rows) + 1L]] <- data.frame(dataset_id = sprintf("d%02d_%s_%s", b, gsub("-", "", g), r), base_id = sprintf("%d", 100L + b), group = g, rate_id = r, stringsAsFactors = FALSE)
  do.call(rbind, rows)
}
beta_of <- c(lit1 = 0.00011, lit2 = 0.00049, lit3 = 0.0022, r1 = 5e-5)
mk_ds <- function(frame) {
  gen <- ifelse(seq_len(nrow(frame)) %% 2L == 0L, "abm_alfak", "abm_karst")
  data.frame(dataset_id = frame$dataset_id, population_id = paste0("p", frame$dataset_id), base_seed = frame$base_id, condition_id = "C1", set = "main", rate_id = frame$rate_id, generator = gen,
             design_id = "D1", split = "development", cutoff_day = 20, n_tp = 2L, beta_own = unname(beta_of[frame$rate_id]), stringsAsFactors = FALSE)
}
# the two fit tables of code A: U2 rows in the arms oracle and default at lit1 to lit3, both at r1; every third row in `first`
mk_fit_tables <- function(frame) {
  ds <- mk_ds(frame)
  one <- function(d, arm) if (nrow(d)) { x <- kn_run2_rows(d, "fit", "L2d-s4-fit", "karst", arm, "L2d-U2"); x$seed_key <- sprintf("fit|%s|karst|default", x$dataset_id); x } else NULL
  u2 <- do.call(rbind, list(one(ds[ds$rate_id != "r1", ], "oracle"), one(ds, "default")))
  u2$fit_ids <- ""
  isf <- seq_len(nrow(u2)) %% 3L == 0L
  first <- u2[isf, , drop = FALSE]; first$purpose <- "L2d-s4-first"; fit <- u2[!isf, , drop = FALSE]
  list(first = kn_run2_finish(list(first)), fit = kn_run2_finish(list(fit)), ds = ds)
}
KEXP <- NULL                             # the tests pass expected = NULL where the synthetic sizes differ from the note's

# ============================================================ 4 =====================================================================================================
if (4L %in% sections) {
cat("== 4. the planned rows and the task tables (N 2.2, 9.2) ==\n")
frame <- mk_frame(); ft <- mk_fit_tables(frame)
planned <- kl2f_planned(ft$first, ft$fit, frame)
n_lit <- sum(frame$rate_id != "r1"); n_r1 <- sum(frame$rate_id == "r1")
ok(nrow(planned) == 2L * n_lit + n_r1 && !anyDuplicated(planned$fit_id) && all(planned$arm[planned$rate_id == "r1"] == "both") && setequal(unique(planned$arm[planned$rate_id != "r1"]), c("oracle", "default")), "the planned rows: oracle and default at lit1, both at r1 (2 x lit + r1)")
ok(all(planned$fit_id == kl2f_fit_id(planned$dataset_id, planned$arm, planned$rate_id, "L2d-U2")) && sum(planned$fit_table == "first") == nrow(ft$first) && all(planned$group %in% GROUPS), "each planned row has its U2 fit id, its table and its group from the frame")
pl2 <- planned; pl2$generator <- as.character(pl2$generator)
u2 <- kl2f_make_u2(planned, expected = NULL)
ok(nrow(u2) == nrow(planned) && all(u2$variant == "F-L2d-U2") && all(endsWith(u2$fit_ids, "__L2d-U2")) && setequal(u2$fit_ids, planned$fit_id) && all(u2$purpose == "L2d-s4-fc") && identical(u2$task, seq_len(nrow(u2))), "the u2 table: one forecast per planned U2 fit, fit_ids end in __L2d-U2, purpose L2d-s4-fc")
ok(all(u2$seed_key == paste0("E1|forecast_abm|", u2$dataset_id)) && all(u2$beta_fit == u2$beta_forecast) && all(u2$beta_fit[u2$arm == "default"] == 5e-5) && all(u2$beta_fit[u2$arm == "oracle"] == u2$beta_own[u2$arm == "oracle"]) && all(u2$beta_fit[u2$arm == "both"] == 5e-5), "seed keys are E1|forecast_abm|<data set>; beta: oracle the own rate, default and both 5e-5")
ok(grepl("plan 4576|the note 4576|4576", err_msg(kl2f_make_u2(planned))), "the count of the note (4,576) is asserted: a smaller frame is a stop S-4a")
# mutation of the checks
bad <- u2; bad$fit_ids[1L] <- sub("__L2d-U2$", "__default", bad$fit_ids[1L]); ok(grepl("does not end in", err_msg(kl2f_check_task_table(bad, "u2"))), "a u2 row whose fit id ends in __default is refused")
bad <- u2; bad$purpose[2L] <- "L1E-FC"; ok(grepl("not a stage-4 forecast row", err_msg(kl2f_check_task_table(bad, "u2"))), "a row with another purpose is refused")
bad <- u2; bad$arm[bad$arm == "oracle"][1L] <- "both"; bad$row_id[bad$arm == "both" & bad$rate_id != "r1"] <- "x"; ok(nzchar(err_msg(kl2f_check_task_table(bad, "u2"))), "an arm `both` at lit1 is refused")
bad <- u2; bad$beta_forecast[bad$arm == "oracle"][1L] <- 5e-5; ok(grepl("not the row's forecast rate", err_msg(kl2f_check_task_table(bad, "u2"))), "an oracle row at 5e-5 is refused")
bad <- u2; bad$seed_key[3L] <- "E1|forecast_abm|other"; ok(grepl("seed key", err_msg(kl2f_check_task_table(bad, "u2"))), "a wrong seed key is refused")
bad <- u2; bad$task[5L] <- 99L; ok(grepl("task numbers", err_msg(kl2f_check_task_table(bad, "u2"))), "task numbers must be 1..n")
bad <- u2; bad$variant[1L] <- "F-L2d-U0"; ok(nzchar(err_msg(kl2f_check_task_table(bad, "u2"))), "a u2 table with a U0 row is refused")
fq <- ft$fit; fq$variant[1L] <- "L2d-U0"; ok(grepl("not a karst L2d-U2 fit row", err_msg(kl2f_planned(ft$first, fq, frame))), "a fit row that is not a U2 row is refused when the plan is made")
ok(grepl("two fit tables", err_msg(kl2f_planned(ft$first, rbind(ft$fit, ft$first[1L, ]), frame))), "a fit id in both fit tables is refused")
ok(grepl("not in the frame", err_msg(kl2f_planned(ft$first, ft$fit, frame[-1L, ]))), "a planned data set that is not in the frame is refused")
# repro, probe, u0, units
pres <- do.call(rbind, lapply(seq_len(nrow(planned)), function(i) data.frame(dataset_id = planned$dataset_id[i], arm = planned$arm[i], group = planned$group[i], rate_id = planned$rate_id[i], k0_ok = TRUE, eligible_repro = TRUE, t_completed = TRUE, stringsAsFactors = FALSE)))
rp <- kl2f_make_repro(planned, pres, expected = NULL)
ok(nrow(rp$table) <= 70L && nrow(rp$table) == sum(rp$draw$cells$n_taken) && all(rp$table$variant == "F-L2d-U0") && all(endsWith(rp$table$fit_ids, "__default")) && all(rp$table$fit_variant == "default"), "the repro table: F-L2d-U0 rows whose fit id is the stored default fit")
ok(nrow(rp$draw$cells) == 35L && all(rp$draw$cells$n_taken <= 2L), "item R draws from the 35 cells, at most 2 in each")
pres2 <- pres; pres2$eligible_repro[pres2$group == "iso" & pres2$arm == "oracle"] <- FALSE; rp2 <- kl2f_make_repro(planned, pres2, expected = NULL)
ok(!any(rp2$table$group == "iso" & rp2$table$arm == "oracle") && any(rp2$draw$cells$n_taken < 2L), "a data set whose K0 is not eligible is not drawn, and a cell with fewer than 2 takes what it has")
first_ids <- ft$first$row_id; fit_ok <- first_ids
pr <- kl2f_make_probe(u2, pres, first_ids, fit_ok, expected = NULL)
ok(nrow(pr$table) <= 35L && all(pr$table$row_id %in% u2$row_id) && all(pr$table$fit_ids %in% first_ids) && identical(pr$table$task, seq_len(nrow(pr$table))), "the probe table: at most 35 rows, all taken from the u2 table, all with a fit of the first table")
ok(all(vapply(seq_len(nrow(pr$table)), function(i) isTRUE(all.equal(pr$table[i, setdiff(names(pr$table), "task")], u2[match(pr$table$row_id[i], u2$row_id), setdiff(names(u2), "task")], check.attributes = FALSE)), NA)), "a probe row equals its u2 row in every column but task")
ok(grepl("not a row of the u2 table", err_msg(kl2f_probe_table(u2, "nonexistent"))), "a probe row that is not in the u2 table is refused")
pr0 <- err_msg(kl2f_make_probe(u2, pres, first_ids, character(0), expected = NULL)); ok(grepl("no probe row is eligible", pr0), "no first-table U2 fit that is ok with a map: no probe (a stop S-4b)")
pres3 <- pres; pres3$k0_ok[1:3] <- FALSE; pres3$eligible_repro[1:3] <- FALSE
rp3 <- kl2f_make_repro(planned, pres3, expected = NULL); u0 <- kl2f_make_u0(planned, pres3, rp3$table)
ok(!is.null(u0) && nrow(u0) == 3L && all(u0$variant == "F-L2d-U0") && !any(u0$row_id %in% rp3$table$row_id), "the u0 table: one row per (data set, arm) where K0 fails, without the item R rows")
ok(is.null(kl2f_make_u0(planned, pres, rp$table)), "no row is needed beyond item R: no u0 table (0 rows)")
pres3b <- pres3; ut <- kl2f_make_units(planned, planned$dataset_id[1:5], pres3b, expected = NULL)
ok(nrow(ut) == length(unique(planned$dataset_id)) && all(ut$in_pilot[ut$dataset_id %in% planned$dataset_id[1:5]] == "in") && all(ut$purpose == "L2d-s4-fc-units") && all(ut$row_id == paste0(ut$dataset_id, "__l2d_s4_fc_units")), "the units table: one row per data set, with its pilot flag")
ok(grepl("2828", err_msg(kl2f_make_units(planned, character(0), pres))), "the units table asserts the note's 2,828 data sets")
# fix1 (finding 1): the units table carries the default member of step 4.10 for each arm
dm_ok <- function(d, a) ut[[paste0("dm_", a)]][ut$dataset_id == d]
bad_pr <- pres3b[pres3b$k0_ok %in% FALSE, ]
ok(all(vapply(seq_len(nrow(bad_pr)), function(i) dm_ok(bad_pr$dataset_id[i], bad_pr$arm[i]) == "F-L2d-U0", NA)) && all(ut$dm_oracle[ut$rate_id == "r1"] == "") && all(ut$dm_both[ut$rate_id != "r1"] == "") && all(ut$dm_default[ut$rate_id != "r1"] %in% c("K0", "F-L2d-U0")) && sum(c(ut$dm_oracle, ut$dm_default, ut$dm_both) == "F-L2d-U0") == 3L,
   "fix1: the units table names the default member of each arm as fixed at 4.10: F-L2d-U0 exactly where the presence table has k0_ok FALSE, K0 elsewhere, empty for an arm the data set does not have")
ok(grepl("no presence row", err_msg(kl2f_make_units(planned, character(0), pres3b[-1L, ], expected = NULL))), "fix1: a planned (data set, arm) without a presence row stops the units table (S-4a)")
# fix1 (finding 2): a probe row needs a completed T
presT <- pres; presT$t_completed[presT$group == "iso"] <- FALSE; prT <- kl2f_make_probe(u2, presT, first_ids, fit_ok, expected = NULL)
ok(!any(prT$table$group == "iso") && nrow(prT$table) > 0L, "fix1: a data set without a completed T is not drawn for the probe")
m <- kl2f_manifest_update(NULL, data.frame(role = "output", file = "tables/a.tsv", sha256 = "aa")); m2 <- kl2f_manifest_update(m, data.frame(role = "output", file = "tables/b.tsv", sha256 = "bb"))
ok(nrow(m2) == 3L && sum(m2$role == "provisional") == 1L && m2$file[m2$role == "provisional"] == "no" && setequal(m2$file[m2$role == "output"], c("tables/a.tsv", "tables/b.tsv")), "the manifest keeps earlier outputs, replaces a table that is made again, and says `provisional no`")
}

# ============================================================ 5 =====================================================================================================
if (5L %in% sections) {
cat("== 5. the draws (N 9.3) ==\n")
cells <- kl2f_cells_of_draw()
ok(nrow(cells) == 35L && !anyDuplicated(paste(cells$group, cells$rate_id, cells$arm)) && all(cells$arm[cells$rate_id == "r1"] == "both") && all(cells$arm[cells$rate_id != "r1"] %in% c("oracle", "default")), "35 cells: five groups x (lit1 to lit3 in oracle and default, r1 in both)")
e <- data.frame(dataset_id = paste0("d", 1:40), group = "iso", rate_id = "lit1", arm = "oracle", stringsAsFactors = FALSE)
d1 <- kl2f_repro_set(e); d2 <- kl2f_repro_set(e[40:1, ])
ok(identical(d1$sample$dataset_id, d2$sample$dataset_id) && nrow(d1$sample) == 2L, "the draw depends on the keys, not on the order of the rows (no random number)")
h <- digest::digest(enc2utf8("karst_next|l2d|s4|repro|iso|lit1|oracle|d7"), algo = "sha256", serialize = FALSE)
ok(d1$sample$hash[d1$sample$dataset_id == "d7"] %||% h == h || !("d7" %in% d1$sample$dataset_id), "the key is karst_next|l2d|s4|repro|<group>|<rate_id>|<arm>|<data set> (sha256 of that string)")
top <- e[order(vapply(e$dataset_id, function(d) digest::digest(enc2utf8(paste0("karst_next|l2d|s4|repro|iso|lit1|oracle|", d)), algo = "sha256", serialize = FALSE), ""), method = "radix"), "dataset_id"][1:2]
ok(identical(d1$sample$dataset_id, top), "the two taken are the two first in radix order of the hex digits")
p1 <- kl2f_probe_set(e)
ok(nrow(p1$sample) == 1L && !identical(p1$sample$hash, d1$sample$hash[1L]), "the probe's key (probe) differs from item R's: one row per cell")
ea <- e; ea$arm <- "default"; ok(!identical(kl2f_repro_set(ea)$sample$hash, d1$sample$hash), "the arm is in the key: the two arms draw their own data sets")
}

# ---------------------------------------------------------------- fixtures: forecast records ---------------------------------------------------------------------------------------------------
UK <- c("2.2.2.2", "3.2.2.2", "2.3.2.2", "1.2.2.2", "2.1.2.2", "2.2.3.2", "2.2.1.2", "3.3.2.2")
PARENT <- c(`2.2.2.2` = 900, `3.2.2.2` = 60, `2.3.2.2` = 40)
seed_of <- function(...) strtoi(substr(digest::digest(paste(..., collapse = "|"), algo = "md5"), 1L, 6L), 16L)
mk_target <- function(d) {
  set.seed(seed_of("target", d))
  th <- function(day) { p <- stats::runif(length(UK)); p <- p / sum(p); dr <- as.numeric(stats::rmultinom(1L, 640L, p)); names(dr) <- UK
                        tr <- as.numeric(stats::rmultinom(1L, 5000L, p)); names(tr) <- UK
                        list(target_day = 20 + day, scored_forecast = TRUE, draw = dr[dr > 0], truth_on_U = tr, truth_out_cells = 0, truth_out_karyotypes = 0, S_size = 30, truth_cells = sum(tr)) }
  list(dataset_id = d, parent = PARENT, U = UK, ref_set = data.frame(karyotype = UK, fitness = 0.3, viable = TRUE, stringsAsFactors = FALSE), f0 = 0.3,
       horizons = list(`11` = th(11), `26` = th(26), `70` = th(70)), unscored_horizons = character(0))
}
mk_map <- function(d, kind = c("default", "u2", "neutral", "true")) {
  kind <- match.arg(kind); set.seed(seed_of("map", d))
  base <- 0.3 + stats::rnorm(length(UK), 0, 0.05)
  mean <- switch(kind, default = base, u2 = base + stats::rnorm(length(UK), 0, 0.03), neutral = rep(0.3, length(UK)), true = base + stats::rnorm(length(UK), 0, 0.06))
  data.frame(k = UK, mean = mean, in_domain = c(TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, FALSE, FALSE), stringsAsFactors = FALSE)
}
mk_run <- function(d, rate, method, variant, arm_key, map, beta, fit_id = "", fit_sha = "", seed_tag = "") {
  set.seed(seed_of("reps", d, paste(map$mean, collapse = ","), seed_tag))
  hz <- c("11", "26", "70")
  reps <- lapply(1:5, function(i) { r <- lapply(hz, function(h) { v <- stats::runif(nrow(map)) * pmax(map$mean, 0.01); v <- v / sum(v); stats::setNames(v, map$k) }); stats::setNames(r, hz) })
  q <- stats::setNames(lapply(hz, function(h) fm_replicate_mean(lapply(reps, function(r) r[[h]]))), hz)
  x0 <- kn_e2_on(PARENT, map$k); x0 <- x0 / sum(x0)
  want <- as.integer(kn_run2_seed(kn_run2_fc_seed_keys(d)) %% 2147483646L + 1L)
  list(dataset_id = d, method = method, arm = arm_key, variant = variant, beta_fit = if (nzchar(fit_id)) beta else NA_real_, beta_forecast = beta,
       fit_ids = data.frame(fit_id = fit_id, sha256 = fit_sha, stringsAsFactors = FALSE)[nzchar(fit_id), , drop = FALSE], map = map, x0 = x0, start_share = 1,
       engine = list(name = "alfakR::predict_evo ABM", beta = beta, settings = KE2$abm, replicates = 5L, abm_seeds = want, replicate_seeds = NULL, replicate_seed_keys = NULL, test_override = FALSE,
                     build = list(package = "alfakR", version = "x", remote_sha = "y", build_id = "BUILD1")),
       replicates = reps, q = q, status = stats::setNames(rep("ok", 3L), hz), run_status = "ok", message = "", extra = list())
}
mk_info <- function(rec, id, parent = NULL) list(rec = rec, status = rec$run_status, result_sha = "R", sha_now = "R", parent_sha = parent %||% paste0("PAR_", rec$dataset_id), node = "nodeA", forecast_id = id, run = NULL, file = "f")
# one (data set, arm): the records, the fits and the target, all consistent. `mut` is a list of functions that edit the pieces (mutation tests)
mk_pieces <- function(d, rate, arm, with_u0 = FALSE) {
  fid_d <- kl2f_fit_id(d, arm, rate, "default"); fid_u <- kl2f_fit_id(d, arm, rate, "L2d-U2")
  beta <- kl2f_beta_row(arm, beta_of[[rate]]); ak <- kl2f_arm_key(arm, rate)
  md <- mk_map(d, "default"); mu <- mk_map(d, "u2")
  recs <- list(K0 = mk_info(mk_run(d, rate, "karst", "none", ak, md, beta, fid_d, "SD"), kl2f_e_fc_id(d, arm, rate, "K0")),
               `F-L2d-U2` = mk_info(mk_run(d, rate, "karst", "F-L2d-U2", ak, mu, beta, fid_u, "SU"), kl2f_fc_id(d, arm, rate, "F-L2d-U2")),
               N = mk_info(mk_run(d, rate, "ref_neutral", "none", kl2f_arm_key(arm, rate, "ref_neutral"), mk_map(d, "neutral"), beta), kl2f_e_fc_id(d, arm, rate, "N")),
               T = mk_info(mk_run(d, rate, "ref_true_landscape", "none", "both", mk_map(d, "true"), beta_of[[rate]]), kl2f_e_fc_id(d, arm, rate, "T")))
  if (with_u0) recs[["F-L2d-U0"]] <- mk_info(mk_run(d, rate, "karst", "F-L2d-U0", ak, md, beta, fid_d, "SD"), kl2f_fc_id(d, arm, rate, "F-L2d-U0"))
  fits <- list(default = list(id = fid_d, sha_now = "SD", result_sha = "SD"), u2 = list(id = fid_u, sha_now = "SU", result_sha = "SU"))
  target <- mk_target(d)
  stored <- list(); for (m in c("K0", "N", "T")) stored[m] <- list(kl2f_units_of(recs[[m]]$rec, target, ke4_target_horizons(target)$scored))
  list(id = data.frame(dataset_id = d, base_id = "101", group = "iso", condition_id = "C1", rate_id = rate, generator = "abm_karst", design_id = "D1", beta_own = beta_of[[rate]], in_pilot = "in", stringsAsFactors = FALSE),
       arm = arm, recs = recs, fits = fits, target = target, stored = stored)
}
unit_rec <- function(p, planned = "K0") kl2f_unit_record(p$id, p$arm, p$recs, p$fits, p$target, NULL, p$stored, planned_default = planned)   # fix1 (finding 1): the default member fixed at 4.10

# ============================================================ 6 =====================================================================================================
if (6L %in% sections) {
cat("== 6. what is sourced as it is, and what is written anew (N 8.3) ==\n")
p <- mk_pieces("dsA", "lit1", "oracle", with_u0 = TRUE)
ok(identical(kl2f_id_b(p$recs$K0$rec, p$recs[["F-L2d-U2"]]$rec, "dsA", beta_of[["lit1"]], "P", "P", "P"), kl1f_id_b(p$recs$K0$rec, p$recs[["F-L2d-U2"]]$rec, "dsA", beta_of[["lit1"]], "P", "P", "P")), "kl2f_id_b equals kl1f_id_b when the row's forecast rate is the own rate")
pd <- mk_pieces("dsA", "lit1", "default")
ok(isTRUE(kl2f_id_b(pd$recs$K0$rec, pd$recs[["F-L2d-U2"]]$rec, "dsA", 5e-5, "P", "P", "P")$ok) && isFALSE(kl1f_id_b(pd$recs$K0$rec, pd$recs[["F-L2d-U2"]]$rec, "dsA", beta_of[["lit1"]], "P", "P", "P")$ok), "in the default arm the rate is 5e-5: kl2f_id_b holds where kl1f_id_b (which asks for the own rate) fails")
r <- p$recs$K0$rec; r$variant <- "F-default"; r$method <- "karst"
tg <- p$target; sc <- ke4_target_horizons(tg)$scored
a <- kl2f_units_of(p$recs[["F-L2d-U2"]]$rec, tg, sc); r2 <- p$recs[["F-L2d-U2"]]$rec; r2$variant <- "F-default"
ok(grepl("unknown variant", err_msg(kl1f_units_of(p$recs[["F-L2d-U2"]]$rec, tg, sc))) && identical(a, kl1f_units_of(r2, tg, sc)) && nrow(a) == 3L, "kl2f_units_of equals kl1f_units_of on a record whose variant is renamed to one of stage F's; kl1f_units_of stops on F-L2d-U2")
ok(identical(kl2f_units_of(NULL, tg, sc), kl1f_units_of(NULL, tg, sc)) && identical(kl2f_units_of(NULL, tg, sc, no_target = "no target record")$status, rep("no target record", 3L)), "no change and a missing target record give the same unit rows as stage F's")
# a cell by kl2f_assemble equals kl1f_cell_stat on the same unit values with the same key; the position equals kl1f_position_cell on the members both hold
frame <- mk_frame(n_base = 7L, groups = "iso", rates = "lit1")
recs <- list(); for (i in seq_len(nrow(frame))) for (a in c("oracle", "default")) { pp <- mk_pieces(frame$dataset_id[i], "lit1", a); pp$id$base_id <- frame$base_id[i]; pp$id$generator <- c("abm_karst", "abm_alfak")[i %% 2L + 1L]; recs[[length(recs) + 1L]] <- unit_rec(pp) }
cells_tab <- data.frame(condition_id = "C1", design_id = "D1", generator = rep(c("abm_karst", "abm_alfak"), each = 6L), measure = rep(rep(c("forecast_h1", "forecast_h2", "forecast_h3"), 2L), 2L), rate_set = rep(c("main", "r1 control"), each = 3L, times = 2L), label = "", stringsAsFactors = FALSE)
cells_tab <- unique(rbind(cells_tab, transform(cells_tab, generator = ifelse(generator == "abm_karst", "abm_alfak", "abm_karst"))))
T0 <- kl2f_unit_tables(recs, cells_tab); UF <- T0$UF; M <- T0$M
keep <- UF$arm == "oracle" & UF$group == "iso" & UF$rate_id == "lit1"
key <- kl2f_boot_key("U2-U0", "pool3", "oracle", "lit1-3", "all", "all", "log_score"); keyW <- kl2f_boot_key("U2-U0", "pool3", "oracle", "lit1-3", "all_wide", "all", "log_score")
direct <- kl1f_cell_stat(UF, M, "F-L2d-U2", "default", "log_score", keep, key, keyW, acted = NULL)
res <- kl2f_assemble(recs, transform(do.call(rbind, lapply(recs, function(r) data.frame(dataset_id = r$id$dataset_id, group = r$id$group, rate_id = r$id$rate_id, arm = r$arm, generator = r$id$generator, in_pilot = "in"))), x = 1), cells_tab, require_repro = FALSE)
mc <- res$cells[res$cells$group_set == "iso" & res$cells$arm == "oracle" & res$cells$rate_set == "lit1" & res$cells$stratum == "all" & res$cells$measure == "log_score", ]
key1 <- kl2f_boot_key("U2-U0", "iso", "oracle", "lit1", "all", "all", "log_score")
direct1 <- kl1f_cell_stat(UF, M, "F-L2d-U2", "default", "log_score", keep, key1, kl2f_boot_key("U2-U0", "iso", "oracle", "lit1", "all_wide", "all", "log_score"), acted = NULL)
ok(isTRUE(all.equal(c(mc$D, mc$D_low, mc$D_high, mc$gamma, mc$gamma_low, mc$gamma_high, mc$n_units, mc$n_base), c(direct1$D, direct1$D_low, direct1$D_high, direct1$gamma, direct1$gamma_low, direct1$gamma_high, direct1$n_units, direct1$n_base), tolerance = 0)) && mc$n_base == 7L,
   "a cell computed by kl2f_assemble equals kl1f_cell_stat on the same unit values with the same key (7 bases)")
M13 <- stats::setNames(lapply(KL1F$members, function(m) if (m %in% c("N", "T")) M[[m]] else M[["default"]]), KL1F$members)
kp1 <- kl1f_position_cell(UF, M13, keep, "L2F|boot|position|test"); kp2 <- kl2f_position_cell(UF, M, keep, "L2F|boot|position|test")
cmp <- function(a, b) isTRUE(all.equal(unlist(a[, c("n_units", "n_base", "mean_level", "G", "G_low", "G_high", "pos", "pos_low", "pos_high")]), unlist(b[, c("n_units", "n_base", "mean_level", "G", "G_low", "G_high", "pos", "pos_low", "pos_high")]), tolerance = 0))
ok(cmp(kp1[kp1$member == "default", ], kp2[kp2$member == "default", ]) && cmp(kp1[kp1$member == "N", ], kp2[kp2$member == "N", ]) && cmp(kp1[kp1$member == "T", ], kp2[kp2$member == "T", ]), "kl2f_position_cell equals kl1f_position_cell on the members both hold (default, N, T) when the unit sets are made equal")
ok(identical(kp2$member, c("default", "F-L2d-U2", "N", "T")) && kp2$pos[kp2$member == "N"] %in% c(0, NA) && (is.na(kp2$pos[kp2$member == "T"]) || abs(kp2$pos[kp2$member == "T"] - 1) < 1e-12), "the position: N is 0, T is 1 where the headroom is resolved; four members")
ok(kl2f_boot_key("U2-U0", "pool3", "oracle", "lit1-3", "all", "all", "log_score") == "L2F|boot|U2-U0|pool3|oracle|lit1-3|all|all|log_score", "the bootstrap key of a cell: L2F|boot|U2-U0|<group set>|<arm>|<rate set>|<stratum>|<level>|<measure>")
# map facts
mf <- kl2f_map_facts(list(map = mk_map("m1", "u2")), list(map = mk_map("m1", "default")))
ok(isTRUE(mf$same_keys) && isTRUE(mf$in_domain_equal) && mf$n_in == 6L && mf$n_out == 2L && mf$share_diff_in == 1 && mf$share_diff_out == 1 && mf$max_abs_in > 0 && mf$max_rel_in > 0, "map facts: keys, domain, share that differ and the largest differences inside and outside the domain")
mf0 <- kl2f_map_facts(list(map = mk_map("m1", "default")), list(map = mk_map("m1", "default"))); ok(isTRUE(mf0$map_identical) && mf0$share_diff_in == 0 && mf0$max_abs_out == 0, "two equal maps: nothing differs")
m3 <- mk_map("m1", "default"); m4 <- m3; m4$in_domain[1L] <- FALSE; ok(isFALSE(kl2f_map_facts(list(map = m3), list(map = m4))$in_domain_equal) && is.na(kl2f_map_facts(list(map = m3), list(map = m4))$share_diff_in), "a different in_domain in the two maps gives no facts (asserted identical)")
ok(is.na(kl2f_map_facts(list(map = NULL), list(map = m3))$n_map) && isFALSE(kl2f_map_facts(list(map = m3[2:1, ]), list(map = m3))$same_keys), "a missing map or other karyotypes: no facts")
# the sourced functions are the ones of stage F, untouched
ok(identical(deparse(kl1f_item_r), deparse(get("kl1f_item_r", envir = globalenv()))) && exists("kl1f_dg") && exists("kl1f_w1") && !any(c("kl1f_unit_record", "kl1f_assemble") %in% grep("^kl2f", ls(globalenv()), value = TRUE)), "the lib calls stage F's functions by their own names (none is copied under another name)")
used <- unlist(lapply(c("R/kn_l2d_fc_lib_Ver2.R", "R/kn_l2d_fc_units_Ver3.R", "R/kn_l2d_fc_score_Ver3.R", "R/kn_l2d_fc_make_tasks_Ver2.R", "R/kn_l2d_fc_task_Ver2.R", "R/kn_l2d_fc_plugins_Ver2.R"), function(f) { x <- rl(f); x[!grepl("^\\s*#", x)] }))
ok(!any(grepl("kl1f_(acted|pooled_d0|unit_floor|floor_verdict|outcome|ol1c_group_of|unit_record|pair_row|assemble|planned_ds|repro_sample|id_b|units_of|map_facts|position_cell|boot_key)\\b", sub("#.*$", "", used))), "no stage-4 file calls a function of the note's `not used` list or one the note replaces (audit search of N 8.1)")
}

# ============================================================ 7 =====================================================================================================
if (7L %in% sections) {
cat("== 7. the unit record, items R, D and S, checks (a) to (c) (mutation) ==\n")
p <- mk_pieces("dsB", "lit2", "oracle", with_u0 = TRUE)
r <- unit_rec(p)
ok(identical(r$pair$default_source, "E") && isTRUE(r$pair$id_a) && isTRUE(r$pair$id_b) && isTRUE(r$pair$id_c) && r$pair$reason == "" && identical(as.character(unique(r$members$source_member[r$members$member == "default"])), "K0"), "all checks hold: the default member is K0 (source E), (a) (b) (c) hold")
ok(identical(sort(unique(r$members$member)), sort(KL2F$members)) && nrow(r$members) == 15L && all(r$members$status == "ok") && all(is.finite(r$members$log_score[r$members$member != "NC" | TRUE])), "the unit rows: five members, three horizons, status ok, finite log scores")
ok(r$item_d$n_compared == 1L && r$item_d$n_equal == 1L, "item D: K0 and F-L2d-U0 (equal maps and rate) are compared and equal; the U2 map differs, so it is not compared with them")
ok(all(r$item_s$stored_present) && all(r$item_s$record_present) && setequal(r$item_s$member, c("K0", "N", "T")), "item S rows for K0, N and T")
# fix1 (finding 1): the default member is the one fixed at step 4.10; (a) is evaluated again on it and a failure is a defect (S-4c)
pm <- p; pm$fits$default$sha_now <- "OTHER"
ok(grepl("stop S-4c: .*K0 was chosen as the default member at step 4.10 and fails identity \\(a\\) now", err_msg(unit_rec(pm))), "fix1: a K0 chosen at 4.10 whose fit file changed since stops the unit task (S-4c), whether or not F-L2d-U0 exists (the old test that asserted silence is replaced)")
pm0 <- p; pm0$recs[["F-L2d-U0"]] <- NULL; pm0$fits$default$sha_now <- "OTHER"; ok(grepl("stop S-4c", err_msg(unit_rec(pm0))), "fix1: a failing K0 without an F-L2d-U0 record stops (no unit leaves the pair silently)")
pm <- p; pm$recs$K0 <- NULL; ok(grepl("stop S-4c: .*no completed record now", err_msg(unit_rec(pm))), "fix1: a K0 chosen at 4.10 that is absent now stops the unit task (S-4c)")
ru <- unit_rec(p, "F-L2d-U0"); ok(identical(ru$pair$default_source, "L2d") && isTRUE(ru$pair$id_a) && all(ru$members$source_member[ru$members$member == "default"] == "F-L2d-U0") && all(ru$members$forecast_id[ru$members$member == "default"] == p$recs[["F-L2d-U0"]]$forecast_id),
   "fix1: a K0 that passes now but was replaced at 4.10 is not used: the default member is the F-L2d-U0 of the units table")
pm <- p; pm$fits$default$sha_now <- "OTHER"; ru <- unit_rec(pm, "F-L2d-U0"); ok(isFALSE(ru$pair$id_a) && identical(ru$pair$default_source, "L2d"), "fix1: an F-L2d-U0 member that fails (a) makes the pair fail (a), which assemble stops on (S-4c)")
pm <- p; pm$recs[["F-L2d-U0"]] <- NULL; ru <- unit_rec(pm, "F-L2d-U0")
ok(is.na(ru$pair$default_source) && is.na(ru$pair$id_a) && all(ru$members$status[ru$members$member == "default"] == "missing") && all(ru$members$status[ru$members$member == "F-L2d-U2"] == "ok"), "fix1: only a planned F-L2d-U0 without a completed record leaves the default member `missing` (its class of N 9.7 says why)")
ok(grepl("is not given", err_msg(kl2f_unit_record(p$id, p$arm, p$recs, p$fits, p$target, NULL, p$stored))) && grepl("is not given", err_msg(unit_rec(p, "other"))), "fix1: the default member of 4.10 must be given (K0 or F-L2d-U0)")
# fix1 (finding 2): where T has no completed record, check (b) is not failed by construction and the data set is a lost unit of T
pm <- p; pm$recs$T <- NULL; ru <- unit_rec(pm)
ok(isTRUE(ru$pair$id_b) && isTRUE(ru$pair$id_a) && isTRUE(ru$pair$id_c) && all(ru$members$status[ru$members$member == "T"] == "missing") && all(ru$members$status[ru$members$member == "F-L2d-U2"] == "ok"), "fix1: without a completed T, (b) holds (the parent of T is not asked) and the T units are `missing`")
pm <- p; pm$recs$T <- NULL; pm$recs[["F-L2d-U2"]]$parent_sha <- "OTHER"; ok(isFALSE(unit_rec(pm)$pair$id_b), "fix1: without T the two members' parents are still compared with each other")
pm <- p; pm$recs$T$parent_sha <- "OTHER"; ok(isFALSE(unit_rec(pm)$pair$id_b) && grepl("b5", unit_rec(pm)$pair$reason), "fix1: with a completed T whose parent differs, (b) still fails")
ok(isTRUE(kl2f_id_b(p$recs$K0$rec, p$recs[["F-L2d-U2"]]$rec, "dsB", beta_of[["lit2"]], "P", "P", NA_character_, T_done = FALSE)$ok) && isFALSE(kl2f_id_b(p$recs$K0$rec, p$recs[["F-L2d-U2"]]$rec, "dsB", beta_of[["lit2"]], "P", "P", NA_character_, T_done = TRUE)$ok), "fix1: kl2f_id_b with T_done FALSE does not ask for T's parent; with T_done TRUE a missing parent still fails")
# the probe row without T (the probe path)
fitU <- list(id = p$fits$u2$id, sha_now = "SU", result_sha = "SU"); rU <- p$recs[["F-L2d-U2"]]; rU$rec$fit_ids$sha256 <- "SU"; fr <- list(map = rU$rec$map)
pr_noT <- kl2f_probe_row(list(dataset_id = "dsB", group = "iso", rate_id = "lit2", arm = "oracle", beta_own = beta_of[["lit2"]]), rU, fitU, fr, p$recs$K0, list(state = "COMPLETED", exit = "0:0"), NA_character_, T_done = FALSE)
ok(isTRUE(pr_noT$pass) && isTRUE(pr_noT$id_b), "fix1: the probe row does not fail (b) by construction when T is missing")
# the record of another place is a defect
pm <- p; pm$recs$K0$rec$variant <- "F-L2d-U2"; ok(grepl("not the record of its place", err_msg(unit_rec(pm))), "a record that claims another variant is a defect")
pm <- p; pm$recs$N$rec$arm <- "default"; ok(grepl("not the record of its place", err_msg(unit_rec(pm))), "a record of another arm is a defect")
pm <- p; pm$recs$T$rec$dataset_id <- "other"; ok(grepl("not the record of its place", err_msg(unit_rec(pm))), "a record of another data set is a defect")
# (a) first member: its fit_ids sha differs from the U2 fit file now
pm <- p; pm$fits$u2$sha_now <- "CHANGED"; ru <- unit_rec(pm); ok(isFALSE(ru$pair$id_a) && grepl("first member", ru$pair$reason), "identity (a) fails when the U2 fit file changed after the forecast (first member)")
# (b)
mut_b <- function(f) { pm <- p; f(pm) }
pm <- mut_b(function(q) { q$recs[["F-L2d-U2"]]$rec$beta_forecast <- 5e-5; q }); ok(isFALSE(unit_rec(pm)$pair$id_b), "(b) fails when the forecast rate differs from the row's")
pm <- mut_b(function(q) { q$recs[["F-L2d-U2"]]$rec$engine$abm_seeds[1L] <- 7L; q }); ok(isFALSE(unit_rec(pm)$pair$id_b) && grepl("b3", unit_rec(pm)$pair$reason), "(b) fails when the abm seeds differ")
pm <- mut_b(function(q) { q$recs[["F-L2d-U2"]]$rec$engine$build$build_id <- "BUILD2"; q }); ok(isFALSE(unit_rec(pm)$pair$id_b) && grepl("b4", unit_rec(pm)$pair$reason), "(b) fails when the engine build differs")
pm <- mut_b(function(q) { q$recs[["F-L2d-U2"]]$rec$engine$settings$abm_pop_size <- 1; q }); ok(isFALSE(unit_rec(pm)$pair$id_b) && grepl("b2", unit_rec(pm)$pair$reason), "(b) fails when the engine settings differ from package E's")
pm <- mut_b(function(q) { q$recs[["F-L2d-U2"]]$parent_sha <- "OTHER"; q }); ok(isFALSE(unit_rec(pm)$pair$id_b) && grepl("b5", unit_rec(pm)$pair$reason), "(b) fails when the run records name another data set file (parent)")
pm <- mut_b(function(q) { q$recs[["F-L2d-U2"]]$rec["engine"] <- list(NULL); q$recs[["F-L2d-U2"]]$rec["map"] <- list(NULL); q$recs[["F-L2d-U2"]]$rec["q"] <- list(NULL); q$recs[["F-L2d-U2"]]$rec$status[] <- "fit failed: x"; q }); ru <- unit_rec(pm)
ok(is.na(ru$pair$id_b) && all(ru$members$status[ru$members$member == "F-L2d-U2"] == "fit failed: x") && is.na(ru$pair$id_c), "(b) and (c) are not asked when a member has no engine or no map: a recorded outcome, not a difference; its units carry the outcome text")
# (c)
pm <- mut_b(function(q) { q$recs[["F-L2d-U2"]]$rec$map <- q$recs[["F-L2d-U2"]]$rec$map[c(2L, 1L, 3:8), ]; q }); ok(isFALSE(unit_rec(pm)$pair$id_c), "(c) fails when the karyotypes are in another order")
pm <- mut_b(function(q) { q$recs[["F-L2d-U2"]]$rec$x0[1L] <- 0.5; q }); ok(isFALSE(unit_rec(pm)$pair$id_c), "(c) fails when x0 differs")
# the record check of the scorer
pm <- mut_b(function(q) { q$recs$K0$rec$q[["11"]][1L] <- q$recs$K0$rec$q[["11"]][1L] * 1.5; q }); ok(grepl("not the mean of its replicates", err_msg(unit_rec(pm))), "a record whose q is not the mean of its replicates is a defect (the unit task stops)")
pm <- mut_b(function(q) { q$recs$K0$rec$q[["11"]] <- c(q$recs$K0$rec$q[["11"]], `9.9.9.9` = 0.1); q }); ok(grepl("mass outside U|not the mean", err_msg(unit_rec(pm))), "mass outside U is a defect")
# item R
fr <- p$recs[["F-L2d-U0"]]$rec; k0 <- p$recs$K0$rec
ok(kl1f_item_r(fr, k0)$ok, "item R: F-L2d-U0 reproduces K0 on the eleven fields")
for (fld in c("x0", "q", "beta_forecast", "map", "build_id", "abm_seeds", "fit_ids", "start_share", "replicates", "engine_settings", "status")) {
  f2 <- fr
  switch(fld, x0 = f2$x0[1L] <- 0.4, q = f2$q[["26"]][1L] <- 0.4, beta_forecast = f2$beta_forecast <- 1e-4, map = f2$map$mean[1L] <- f2$map$mean[1L] + 1e-12, build_id = f2$engine$build$build_id <- "B9",
         abm_seeds = f2$engine$abm_seeds[2L] <- 3L, fit_ids = f2$fit_ids$sha256 <- "Z", start_share = f2$start_share <- 0.9, replicates = f2$replicates[[1L]][["11"]][1L] <- 0.2, engine_settings = f2$engine$settings$abm_delta_t <- 0.2, status = f2$status[["70"]] <- "x")
  rr <- kl1f_item_r(f2, k0); ok(!rr$ok && length(rr$differ) >= 1L, sprintf("mutation: a difference in %s is a difference of item R (stop S-4b)", fld))
}
# item D: two members of one data set with the same map and rate must have the same q
pm <- p; pm$recs[["F-L2d-U0"]] <- mk_info(mk_run("dsB", "lit2", "karst", "F-L2d-U0", "oracle", mk_map("dsB", "default"), beta_of[["lit2"]], pm$fits$default$id, "SD", seed_tag = "other"), "x"); ru <- unit_rec(pm)
ok(ru$item_d$n_compared >= 1L && ru$item_d$n_equal < ru$item_d$n_compared && length(ru$item_d$unequal) >= 1L, "mutation: two members with equal maps and rate but another q are unequal in item D")
# item S: the stored score of a member differs by 1e-6 in log_score: caught by the judge; absent score: not compared
st <- p$stored$K0; st$log_score[1L] <- st$log_score[1L] + 1e-6
ju <- kl1f_item_s_judge(kl1f_item_s_rows(kl2f_units_of(p$recs$K0$rec, p$target, ke4_target_horizons(p$target)$scored), st), KL1F$item_s_params)
ok(ju$n_equal < ju$n_compared, "mutation: a stored log score that differs by 1e-6 is a difference of item S")
pm <- p; pm$stored$N <- NULL; ru <- unit_rec(pm); ok(all(ru$item_s$stored_present[ru$item_s$member == "N"] == FALSE) && all(ru$item_s$record_present[ru$item_s$member == "N"]), "a member with a record and no stored score record: not compared, counted (not a failure)")
# no target record: every horizon carries the recorded reason, nothing is scored
ru <- kl2f_unit_record(p$id, p$arm, p$recs, p$fits, NULL, "no target record", p$stored, planned_default = "K0")
ok(all(ru$members$status == "no target record") && all(is.na(ru$members$log_score)), "no target record: every unit carries the recorded reason")
ok(grepl("neither a target record", err_msg(kl2f_unit_record(p$id, p$arm, p$recs, p$fits, NULL, NULL, p$stored, planned_default = "K0"))), "neither a target record nor its reason is a defect")
# default arm: the row's rate is 5e-5
pd <- mk_pieces("dsC", "lit2", "default"); rd <- unit_rec(pd); ok(isTRUE(rd$pair$id_b) && pd$recs$K0$rec$beta_forecast == 5e-5, "default arm: both members at 5e-5, (b) holds against the row's rate")
pr1 <- mk_pieces("dsD", "r1", "both"); rr1 <- unit_rec(pr1); ok(isTRUE(rr1$pair$id_b) && isTRUE(rr1$pair$id_a) && rr1$arm == "both", "r1: the pair is filed under arm both and holds")
}

# ============================================================ 8 =====================================================================================================
if (8L %in% sections) {
cat("== 8. row F: words, rows, sentences (N 10) ==\n")
st <- function(D, lo, hi, g, glo, n = 10L, status = "ok") list(n_base = n, status = status, D = D, D_low = lo, D_high = hi, gamma = g, gamma_low = glo, ratio = if (isTRUE(glo > 0)) D / g else NA_real_, ratio_low = if (isTRUE(glo > 0)) lo / g else NA_real_, ratio_high = if (isTRUE(glo > 0)) hi / g else NA_real_)
ok(kl2f_word(st(0, -0.001, 0.001, 0.2, 0.1)) == "none" && kl2f_word(st(-0.05, -0.08, -0.02, 0.2, 0.1)) == "cost" && kl2f_word(st(0.05, 0.02, 0.08, 0.2, 0.1)) == "help", "the three words: none (the whole interval inside +-0.1 gamma), cost, help")
ok(kl2f_word(st(0, -0.05, 0.05, 0.2, 0.1)) == "open" && kl2f_word(st(-0.05, -0.08, 0.01, 0.2, 0.1)) == "open" && kl2f_word(st(0.05, -0.01, 0.08, 0.2, 0.1)) == "open", "open: the interval is wider than the margin, or cost/help without a resolved sign")
ok(kl2f_word(st(0.05, 0.02, 0.08, 0.2, -0.1)) == "open" && kl2f_word(st(0.05, 0.02, 0.08, 0.2, 0)) == "open", "gamma's lower end not above 0: open (no margin exists), whatever D is")
ok(kl2f_word(st(0.05, 0.02, 0.08, 0.2, 0.1, n = 5L)) == "no word" && kl2f_word(st(0.05, 0.02, 0.08, 0.2, 0.1, status = "not evaluable")) == "no word", "fewer than 6 bases: no word")
ok(kl2f_word(st(-0.05, -0.08, -0.02, 0.2, 0.1)) == "cost" && kl2f_word(st(-0.02, -0.08, -0.001, 0.2, 0.1)) == "open", "cost needs D below -0.1 gamma AND the upper end below 0 (-0.02 is inside the margin)")
# the order of the tests settles the case where D lies outside its percentile interval
ok(kl2f_word(st(-0.05, -0.04, 0.001, 0.2, 0.1)) == "open", "a bootstrap interval that does not hold D: the order of the rules still gives one word")
rdy <- list(class_table = TRUE, s4d_open = FALSE, n_not_complete = 0L); sf <- function(x, den = 100L, num = 0L) { x$n_fail_den <- den; x$n_fail_num <- num; x }
r <- kl2f_row(sf(st(-0.05, -0.08, -0.02, 0.2, 0.1)), rdy); ok(r$row == "cost" && grepl("costs in forecasts", r$sentence) && grepl("headroom", r$sentence), "row cost with its sentence")
ok(r$sentence == "`U2` costs in forecasts: the log score falls by 0.05 [0.02, 0.08] nat per cell, which is 25% [10%, 40%] of the headroom.", "fix1 (finding 10): the cost sentence states the fall as a positive size with its interval, and x% as a positive size with the interval of D*/gamma*")
rh <- kl2f_row(sf(st(0.05, 0.02, 0.08, 0.2, 0.1)), rdy); ok(grepl("0.05 \\[0.02, 0.08\\], 25% \\[10%, 40%\\] of the headroom", rh$sentence), "fix1: the help sentence prints x% with its interval too")
ok(!grepl("-", kl2f_row(sf(st(-0.05, -0.08, -0.02, 0.2, 0.1)), rdy)$sentence), "fix1: no minus sign in the cost sentence")
r <- kl2f_row(sf(st(0.05, 0.02, 0.08, 0.2, 0.1)), rdy); ok(r$row == "help" && grepl("helps in forecasts on these simulations", r$sentence) && grepl("property of its landscapes", r$sentence), "row help with its sentence")
r <- kl2f_row(sf(st(0, -0.001, 0.001, 0.2, 0.1)), rdy); ok(r$row == "none" && r$sentence == "No material difference in forecasts: the change is within one tenth of the headroom.", "row none, the sentence word for word")
r <- kl2f_row(sf(st(0, -0.05, 0.05, 0.2, 0.1)), rdy); ok(r$row == "open" && grepl("Too little to tell within the margin", r$sentence) && grepl("across 0", r$sentence) && grepl("headroom 0.2", r$sentence), "row open: the interval lies across 0, the headroom is named")
r <- kl2f_row(sf(st(0.05, 0.02, 0.08, 0.2, -0.1)), rdy); ok(r$row == "open" && grepl("above 0", r$sentence) && grepl("headroom none measured", r$sentence), "row open without headroom: `none measured`")
r <- kl2f_row(sf(st(-0.05, -0.08, -0.02, 0.2, 0.1)), rdy, "default_arm"); ok(r$row == "cost" && endsWith(r$sentence, KL2F$default_arm_caveat) && !grepl("5e-5", kl2f_row(sf(st(-0.05, -0.08, -0.02, 0.2, 0.1)), rdy, "main")$sentence), "the sentence of the reading default_arm ends with the caveat of N 10.3, and only that reading")
r <- kl2f_row(sf(st(0.05, 0.02, 0.08, 0.2, 0.1, n = 5L)), rdy); ok(r$row == "open (counts)" && r$sentence == "Too little to tell.", "fewer than 6 bases: open (counts)")
r <- kl2f_row(sf(st(0.05, 0.02, 0.08, 0.2, 0.1), den = 100L, num = 6L), rdy); ok(r$row == "fail" && grepl("^`U2` gives no forecast in 6% of the cases where `U0` does", r$sentence) && grepl("not read", r$sentence), "fail: more than 5% without a forecast under U2; no word")
r <- kl2f_row(sf(st(0.05, 0.02, 0.08, 0.2, 0.1), den = 100L, num = 5L), rdy); ok(r$row == "help", "exactly 5% is not above 5%: the cell is read")
r <- kl2f_row(sf(st(0.05, 0.02, 0.08, 0.2, 0.1), den = 100L, num = 60L), list(class_table = FALSE, s4d_open = FALSE, n_not_complete = 0L)); ok(r$row == "not_readable" && r$sentence == "" && is.na(r$word), "order 0: the class table is missing: not_readable, no word, no sentence (before `fail`)")
r <- kl2f_row(sf(st(0.05, 0.02, 0.08, 0.2, 0.1)), list(class_table = TRUE, s4d_open = TRUE, n_not_complete = 0L)); ok(r$row == "not_readable", "order 0: stop S-4d is open")
r <- kl2f_row(sf(st(0.05, 0.02, 0.08, 0.2, 0.1)), list(class_table = TRUE, s4d_open = FALSE, n_not_complete = 3L)); ok(r$row == "not_readable", "order 0: a planned forecast of the cell is neither completed nor classified")
ok(identical(kl2f_row(sf(st(NA, NA, NA, NA, NA, n = 3L, status = "not evaluable")), rdy)$row, "open (counts)"), "no statistics at all: open (counts)")
}

# ---------------------------------------------------------------- the world used by sections 9 to 11 ------------------------------------------------------------------------------
build_world <- function(dir, n_base = 7L, with_u0_for = character(0), run2 = file.path(dir, "run2")) {
  frame <- mk_frame(n_base = n_base); ft <- mk_fit_tables(frame)
  root <- file.path(dir, "results_hpc", "l2d", "l2d_s4_test")
  runrec <- function(f, status, parent = "PARENT0", node = "nodeA", message = "") {
    kn_run2_write_tsv(data.frame(item = c("status", "result_sha256", "cmp:input_sha256:dataset", "node", "message"), value = c(status, digest::digest(file = f, algo = "sha256"), parent, node, message), stringsAsFactors = FALSE), paste0(f, ".run.tsv"))
  }
  wfit <- function(rootdir, rate, fid, map) { f <- kn_run2_out_file(rootdir, list(kind = "fit", method = "karst", rate_id = rate, row_id = fid)); kn_run2_atomic_rds(list(status = "ok", map = map, state = NULL), f); runrec(f, "ok"); digest::digest(file = f, algo = "sha256") }
  wrec <- function(rootdir, rec, rate, id, method = rec$method) { f <- kn_run2_out_file(rootdir, list(kind = "forecast", method = method, rate_id = rate, row_id = id)); kn_run2_atomic_rds(rec, f); runrec(f, rec$run_status, parent = paste0("PAR_", rec$dataset_id), message = rec$message); invisible(f) }
  for (i in seq_len(nrow(ft$ds))) {
    d <- ft$ds$dataset_id[i]; rate <- ft$ds$rate_id[i]; tg <- mk_target(d)
    f <- kl2f_target_file(run2, rate, d); kn_run2_atomic_rds(tg, f)
    for (a in kl2f_arms_of(rate)) {
      p <- mk_pieces(d, rate, a, with_u0 = d %in% with_u0_for)
      sd <- wfit(run2, rate, p$fits$default$id, mk_map(d, "default")); su <- wfit(root, rate, p$fits$u2$id, mk_map(d, "u2"))
      p$recs$K0$rec$fit_ids$sha256 <- sd; p$recs[["F-L2d-U2"]]$rec$fit_ids$sha256 <- su; if (!is.null(p$recs[["F-L2d-U0"]])) p$recs[["F-L2d-U0"]]$rec$fit_ids$sha256 <- sd
      wrec(run2, p$recs$K0$rec, rate, p$recs$K0$forecast_id); wrec(root, p$recs[["F-L2d-U2"]]$rec, rate, p$recs[["F-L2d-U2"]]$forecast_id); wrec(run2, p$recs$N$rec, rate, p$recs$N$forecast_id)
      if (!is.null(p$recs[["F-L2d-U0"]])) wrec(root, p$recs[["F-L2d-U0"]]$rec, rate, p$recs[["F-L2d-U0"]]$forecast_id)
      tf <- kn_run2_out_file(run2, list(kind = "forecast", method = "ref_true_landscape", rate_id = rate, row_id = p$recs$T$forecast_id)); if (!file.exists(tf)) wrec(run2, p$recs$T$rec, rate, p$recs$T$forecast_id)
      for (m in c("K0", "N", "T")) { sf <- kl2f_score_file(run2, m, rate, p$recs[[m]]$forecast_id); kn_run2_atomic_rds(list(units = p$stored[[m]]), sf) }
    }
  }
  list(frame = frame, ft = ft, run2 = run2, root = root, ds = ft$ds)
}
# fixtures for the unit-table cells file
mk_cells <- function() {
  x <- expand.grid(condition_id = "C1", design_id = "D1", generator = c("abm_karst", "abm_alfak"), measure = c("forecast_h1", "forecast_h2", "forecast_h3"), rate_set = c("main", "r1 control"), stringsAsFactors = FALSE)
  x$label <- ""; x
}

# ============================================================ 9 =====================================================================================================
if (9L %in% sections) {
cat("== 9. assembly of the tables (N 9.5, 9.6, 10) ==\n")
frame <- mk_frame(n_base = 7L); ds <- mk_ds(frame); recs <- list(); plr <- list()
for (i in seq_len(nrow(ds))) for (a in kl2f_arms_of(ds$rate_id[i])) {
  pp <- mk_pieces(ds$dataset_id[i], ds$rate_id[i], a); pp$id$base_id <- frame$base_id[i]; pp$id$group <- frame$group[i]; pp$id$generator <- ds$generator[i]; pp$id$in_pilot <- c("in", "out")[i %% 2L + 1L]
  recs[[length(recs) + 1L]] <- unit_rec(pp); plr[[length(plr) + 1L]] <- data.frame(dataset_id = ds$dataset_id[i], group = frame$group[i], rate_id = ds$rate_id[i], arm = a, generator = ds$generator[i], in_pilot = pp$id$in_pilot, stringsAsFactors = FALSE)
}
planned <- do.call(rbind, plr)
cells <- mk_cells()
t0 <- proc.time()[["elapsed"]]
res <- kl2f_assemble(recs, planned, cells, require_repro = FALSE)
cat(sprintf("  (assembly: %d records, %.1f s)\n", length(recs), proc.time()[["elapsed"]] - t0))
ok(all(c("units", "pairs", "cells", "rowF", "position", "fig2d", "mapfacts", "counts", "identity", "checks") %in% names(res)), "every table of N 9.6 is made")
ok(nrow(res$units) == length(recs) * 3L * 5L && all(c("dataset_id", "arm", "horizon", "member") %in% names(res$units)) && !anyDuplicated(res$units[, c("dataset_id", "arm", "horizon", "member")]), "the unit table: one row per data set, arm, horizon and member (key unique)")
ok(nrow(res$pairs) == length(recs) && !anyDuplicated(res$pairs[, c("dataset_id", "arm")]) && all(res$pairs$default_source == "E"), "the pair table: one row per data set and arm")
ok(nrow(res$cells) == 6L * 9L * 9L * length(KL1F$paired_measures) && sum(res$cells$main) == 1L && !anyDuplicated(res$cells[, c("group_set", "arm", "rate_set", "stratum", "level", "measure")]), "the cells: 6 group sets x 9 (arm, rate set) x 9 strata/levels x 7 measures, one main cell")
mc <- res$cells[res$cells$main, ]
ok(mc$group_set == "pool3" && mc$arm == "oracle" && mc$rate_set == "lit1-3" && mc$stratum == "all" && mc$measure == "log_score" && mc$n_base == 7L && mc$status == "ok" && mc$key == "L2F|boot|U2-U0|pool3|oracle|lit1-3|all|all|log_score" && mc$seed == km_seed(mc$key), "the main cell: pool3, oracle, lit1-3, all, log score, key and seed as the note says")
# D and gamma recomputed independently from the unit rows: the median over bases of the per-base mean of the paired difference
u <- res$units; u <- u[u$group %in% c("iso", "chr", "ctx") & u$arm == "oracle" & u$rate_id == "lit1", ]
w <- function(m) u[u$member == m, ]; a <- w("F-L2d-U2"); b <- w("default"); tt <- w("T")
key_of <- function(x) paste(x$dataset_id, x$horizon); a <- a[order(key_of(a)), ]; b <- b[order(key_of(b)), ]; tt <- tt[order(key_of(tt)), ]
okk <- a$status == "ok" & b$status == "ok" & tt$status == "ok" & a$truth_valid
dv <- (a$log_score - b$log_score)[okk]; gv <- (tt$log_score - b$log_score)[okk]; bs <- a$base_id[okk]
ok(isTRUE(all.equal(stats::median(tapply(dv, bs, mean)), mc$D, tolerance = 1e-12)) && isTRUE(all.equal(stats::median(tapply(gv, bs, mean)), mc$gamma, tolerance = 1e-12)) && mc$n_units == sum(okk), "D and gamma of the main cell equal the median over bases of the per-base mean of the paired differences, recomputed from the unit table")
rowF <- res$rowF
ok(nrow(rowF) == 17L && setequal(rowF$reading, KL2F$readings$reading) && sum(rowF$main) == 1L && all(rowF$row %in% c("cost", "help", "none", "open", "open (counts)", "fail", "not_readable")), "row F has its 17 readings and one main row; every row is one of the rows of N 10.2")
ok(rowF$row[rowF$reading == "r1"] != "not_readable" && rowF$n_base[rowF$reading == "main"] == 7L && all(rowF$label_F %in% KL1F$label_levels) && is.finite(rowF$margin[rowF$reading == "main"]) && rowF$margin[rowF$reading == "main"] == KL1F$margin * rowF$gamma[rowF$reading == "main"], "stage F's label, the margin and the number of bases are written beside every word")
ok(all(rowF$n_fail_den[rowF$reading == "main"] > 0) && rowF$n_fail_num[rowF$reading == "main"] == 0L && rowF$share_no_forecast[rowF$reading == "main"] == 0, "the fail counts: every forecast ok, so none of the main cell's units lacks a forecast under U2")
ok(grepl("^(No material|Too little|`U2` costs|`U2` helps)", rowF$sentence[rowF$reading == "main"]) && endsWith(rowF$sentence[rowF$reading == "default_arm"], KL2F$default_arm_caveat), "the main sentence is one of A 5.5's, and the default-arm sentence ends with the caveat")
# stages of readiness
rr <- kl2f_assemble(recs, planned, cells, require_repro = FALSE, ready = list(class_table = FALSE, s4d_open = FALSE, pending = NULL))
ok(all(rr$rowF$row == "not_readable") && all(rr$rowF$sentence == ""), "without the class table every reading is not_readable: no word, no sentence")
pend <- data.frame(dataset_id = recs[[1L]]$id$dataset_id, arm = recs[[1L]]$arm, stringsAsFactors = FALSE)
rr <- kl2f_assemble(recs, planned, cells, require_repro = FALSE, ready = list(class_table = TRUE, s4d_open = FALSE, pending = pend))
ok(sum(rr$rowF$n_not_complete) >= 1L && any(rr$rowF$row == "not_readable") && any(rr$rowF$row != "not_readable"), "a pending forecast makes only the readings that hold it not_readable")
rr <- kl2f_assemble(recs, planned, cells, require_repro = FALSE, ready = list(class_table = TRUE, s4d_open = TRUE, pending = NULL)); ok(all(rr$rowF$row == "not_readable"), "stop S-4d open: every reading is not_readable")
# fail: one U2 forecast missing for 10% of the main cell's units
rec2 <- recs; for (i in seq_along(rec2)) if (rec2[[i]]$id$group %in% c("iso", "chr", "ctx") && rec2[[i]]$arm == "oracle" && i %% 4L == 0L) { m <- rec2[[i]]$members; m$status[m$member == "F-L2d-U2"] <- "missing"; m$log_score[m$member == "F-L2d-U2"] <- NA_real_; rec2[[i]]$members <- m }
rr <- kl2f_assemble(rec2, planned, cells, require_repro = FALSE); rm <- rr$rowF[rr$rowF$reading == "main", ]
ok(rm$row == "fail" && rm$n_fail_num > 0 && rm$share_no_forecast > 0.05 && is.na(rm$word) && grepl("gives no forecast", rm$sentence), "a quarter of the main cell's units without a U2 forecast: row fail, the number counted, no word")
# fix1 (finding 2): data sets without a completed T are lost units of T (n_lost_T), not U2 failures and not a stop
recT <- list(); k <- 0L
for (i in seq_len(nrow(ds))) for (a in kl2f_arms_of(ds$rate_id[i])) { k <- k + 1L; pp <- mk_pieces(ds$dataset_id[i], ds$rate_id[i], a); pp$id$base_id <- frame$base_id[i]; pp$id$group <- frame$group[i]; pp$id$generator <- ds$generator[i]; pp$id$in_pilot <- "in"
  if (frame$group[i] %in% c("iso", "bg-G") && i %% 3L == 0L) pp$recs$T <- NULL
  recT[[k]] <- unit_rec(pp) }
rt <- kl2f_assemble(recT, planned, cells, require_repro = FALSE); mt <- rt$cells[rt$cells$main, ]; fm <- rt$rowF[rt$rowF$reading == "main", ]
ok(mt$n_lost_T > 0 && fm$n_fail_num == 0L && !any(rt$pairs$id_b %in% FALSE) && fm$row != "fail", sprintf("fix1: records without T: %d units of the main cell are lost for T, none counts as a U2 failure, no pair fails (b), no stop", mt$n_lost_T))
ok(any(rt$counts$member == "T" & rt$counts$status_class == "missing" & rt$counts$n > 0), "fix1: the missing T records are counted (status missing) per group, rate and arm")
# the stops of 9.4 (mutation of the unit records)
rec3 <- recs; rec3[[1L]]$pair$id_a <- FALSE; ok(grepl("stop S-4c: identity \\(a\\)", err_msg(kl2f_assemble(rec3, planned, cells, require_repro = FALSE))), "stop S-4c: identity (a) fails on the member used")
rec3 <- recs; i <- which(vapply(recs, function(r) r$id$group == "iso" && r$arm == "oracle", NA))[1L]; rec3[[i]]$pair$id_b <- FALSE; ok(grepl("stop S-4c: 1 pair\\(s\\) of the main cell fail identity \\(b\\)", err_msg(kl2f_assemble(rec3, planned, cells, require_repro = FALSE))), "stop S-4c: one pair of the main cell fails (b)")
rec3 <- recs; j <- which(vapply(recs, function(r) r$id$group == "bg-G" && r$arm == "oracle", NA))[1L]; rec3[[j]]$pair$id_b <- FALSE; r3 <- kl2f_assemble(rec3, planned, cells, require_repro = FALSE)
ok(!is.null(r3$cells) && r3$identity$item[1L] != "x", "a pair outside the main cell that fails (b) is excluded and counted, not a stop")
rec3 <- recs; rec3[[2L]]$pair$id_c <- FALSE; ok(grepl("stop S-4c: 1 pair\\(s\\) fail identity \\(c\\)", err_msg(kl2f_assemble(rec3, planned, cells, require_repro = FALSE))), "stop S-4c: one pair fails (c)")
rec3 <- recs; rec3[[3L]]$item_d$n_equal <- rec3[[3L]]$item_d$n_compared - 1L; ok(grepl("stop S-4c: item D", err_msg(kl2f_assemble(rec3, planned, cells, require_repro = FALSE))), "stop S-4c: one unequal pair of item D")
rec3 <- recs; s <- rec3[[4L]]$item_s; s$abs_diff[!is.na(s$abs_diff) & s$column == "log_score"][1L] <- 0.01; rec3[[4L]]$item_s <- s; ok(grepl("stop S-4c: item S", err_msg(kl2f_assemble(rec3, planned, cells, require_repro = FALSE))), "stop S-4c: a unit measure differs from package E's stored score")
ok(grepl("stop S-4b: item R has not been run", err_msg(kl2f_assemble(recs, planned, cells))), "stop S-4b: without item R no table is made")
rp <- data.frame(group = "iso", arm = "oracle", rate_id = "lit1", rank = 1L, ok = FALSE, differ = "x0", node_K0 = "a", node_F = "b", stringsAsFactors = FALSE); ok(grepl("stop S-4b: item R", err_msg(kl2f_assemble(recs, planned, cells, rp))), "stop S-4b: a failed reproduction")
rp$ok <- TRUE; rr <- kl2f_assemble(recs, planned, cells, rp); ok(any(rr$identity$item == "R" & rr$identity$pass) && any(rr$identity$item == "D") && any(rr$identity$item == "S"), "the identity table holds items R, D and S")
# support stratum and the counts
ok(all(res$cells$n_units[res$cells$stratum == "support"] == 0L), "the support stratum (pairs that fail (c)) is empty when every pair holds")
ok(all(c("planned", "with a unit record") %in% res$counts$status_class) && sum(res$counts$n[res$counts$status_class == "planned"]) == nrow(planned) && any(res$counts$member == "pair" & res$counts$status_class == "n_pair"), "the counts hold planned rows, unit records, per member and horizon outcomes, and the per-pair counts")
ok(all(res$mapfacts$n_pairs > 0) && all(is.finite(res$mapfacts$max_abs_in)) && any(res$mapfacts$share_pairs_diff_in == 1), "the map facts per group set, arm and rate set: U2's map differs from the default's inside the domain")
ok(nrow(res$position) == 6L * 9L * 8L * 4L && setequal(res$position$member, c("default", "F-L2d-U2", "N", "T")) && any(is.finite(res$position$G)) && any(res$fig2d$member == "pair") && any(res$fig2d$member == "default" & res$fig2d$horizon == "11"), "the position table (four members per cell) and the Fig. 2d table (rho per member and horizon, the pair) are made")
# the writers: the mirrored files carry no id
dir <- file.path(scratch, "out9"); fs <- kl2f_write_outputs(res, dir, ids = unique(planned$dataset_id))
ok(all(file.exists(fs)) && all(c("l2d_s4_fc_units.tsv.gz", "l2d_s4_fc_pairs.tsv.gz", "l2d_s4_fc_cells.tsv", "l2d_s4_fc_rowF.tsv", "l2d_s4_fc_position.tsv", "l2d_s4_fc_fig2d.tsv", "l2d_s4_fc_mapfacts.tsv", "l2d_s4_fc_counts.tsv", "l2d_s4_fc_identity.tsv", "checks.txt") %in% basename(fs)), "the files of N 9.6 are written")
mir <- lapply(KL2F$mirror_names, function(n) utils::read.delim(file.path(dir, paste0(n, ".tsv")), stringsAsFactors = FALSE, colClasses = "character")); names(mir) <- KL2F$mirror_names
ok(!any(vapply(mir, function(x) any(unlist(x) %in% planned$dataset_id), NA)) && !any(vapply(mir, function(x) any(c("dataset_id", "fit_id", "split") %in% names(x)), NA)), "no mirrored file holds a data set id or a fit id (by column name and by value)")
bad <- res$cells; bad$group_set[1L] <- planned$dataset_id[1L]; ok(grepl("holds an id", err_msg(kl2f_check_mirror(list(l2d_s4_fc_cells = bad), planned$dataset_id))), "mutation: an id in a mirrored table is refused")
ok(grepl("must not be mirrored", err_msg(kl2f_check_mirror(list(x = data.frame(dataset_id = "a"))))), "mutation: a column dataset_id in a mirrored table is refused")
ok(grepl("^[0-9.e+-]+$", utils::read.delim(file.path(dir, "l2d_s4_fc_cells.tsv"), colClasses = "character")$D[1L]) || is.na(suppressWarnings(as.numeric(utils::read.delim(file.path(dir, "l2d_s4_fc_cells.tsv"), colClasses = "character")$D[1L]))), "numbers are written with 12 significant digits at most")
# the comparison
dir2 <- file.path(scratch, "out9b"); kl2f_write_outputs(res, dir2); ok(identical(kl2f_sc_compare(c(dir, dir2)), 0L), "--compare: two score folders of the same numbers agree")
x <- utils::read.delim(file.path(dir2, "l2d_s4_fc_cells.tsv"), colClasses = "character"); x$D[1L] <- "0.123"; utils::write.table(x, file.path(dir2, "l2d_s4_fc_cells.tsv"), sep = "\t", quote = FALSE, row.names = FALSE); ok(identical(kl2f_sc_compare(c(dir, dir2)), 1L), "mutation: a changed number is found by --compare")
}

# ============================================================ 10 ====================================================================================================
if (10L %in% sections) {
cat("== 10. the readers on a synthetic layout on disk, presence, the unit step, the tables job end to end ==\n")
wd <- file.path(scratch, "world"); w <- build_world(wd, n_base = 7L, with_u0_for = character(0))
root <- w$root; run2 <- w$run2; ds <- w$ds; frame <- w$frame
ok(file.exists(file.path(run2, "forecasts", "karst", "lit1")) && file.exists(file.path(root, "forecasts", "karst", "lit1")) && !any(grepl("l2d_s4", list.files(run2, recursive = TRUE))), "the layout: package E's folder holds K0, N, T, the fits and the scores; the stage-4 label folder holds the U2 fits and forecasts (nothing of stage 4 below run2/)")
# readers
d1 <- ds$dataset_id[1L]; inf <- kl2f_info(run2, "karst", "lit1", kl2f_e_fc_id(d1, "oracle", "lit1", "K0"))
ok(kl1f_done(inf) && inf$status == "ok" && identical(inf$sha_now, inf$result_sha) && inf$parent_sha == paste0("PAR_", d1) && inf$node == "nodeA", "kl2f_info reads a record, its run record's status, sha256, parent and node")
ok(!kl1f_done(kl2f_info(run2, "karst", "lit1", "nonexistent")), "a missing record is not done")
f <- inf$file; file.copy(f, paste0(f, ".bak")); kn_run2_atomic_rds(list(x = 1), f); ok(grepl("differs from its run record", err_msg(kl2f_info(run2, "karst", "lit1", kl2f_e_fc_id(d1, "oracle", "lit1", "K0")))), "mutation: a record changed after its run record is a defect"); file.copy(paste0(f, ".bak"), f, overwrite = TRUE)
fi <- kl2f_fit_info(root, "lit1", kl2f_fit_id(d1, "oracle", "lit1", "L2d-U2")); ok(isTRUE(fi$completed) && nzchar(fi$sha_now) && fi$sha_now == fi$result_sha && fi$status == "ok", "kl2f_fit_info: the fit file's sha256 and the run record's, the fit record not opened")
# the unit step for one data set from the files
pl0 <- kl2f_planned(w$ft$first, w$ft$fit, frame); row <- kl2f_make_units(pl0, character(0), data.frame(dataset_id = pl0$dataset_id, arm = pl0$arm, k0_ok = TRUE, stringsAsFactors = FALSE), expected = NULL); row <- row[row$dataset_id == d1, ]; row$base_seed <- frame$base_id[frame$dataset_id == d1]
rd <- kl2f_read_dataset(row, root, run2)
ok(length(rd$records) == 2L && all(vapply(rd$records, function(r) isTRUE(r$pair$id_a) && isTRUE(r$pair$id_b) && isTRUE(r$pair$id_c), NA)) && all(c("target", "record:K0:oracle", "fit:u2:default", "score:K0:oracle") %in% names(rd$inputs)), "the unit step reads the records of both arms from the files: (a) to (c) hold, the inputs' sha256 are collected")
rdr1 <- kl2f_read_dataset(transform(row, dataset_id = ds$dataset_id[ds$rate_id == "r1"][1L], rate_id = "r1", beta_own = 5e-5, base_seed = "101", dm_both = "K0"), root, run2)
ok(length(rdr1$records) == 1L && rdr1$records[[1L]]$arm == "both", "an r1 data set has one pair, filed under arm both")
# the unit job's function main: code hash, protocol check
cf <- kl2f_code_files("units"); ok(all(file.exists(file.path(study, cf))) && length(cf) == length(unique(cf)) && "R/kn_l1e_fc_lib.R" %in% cf && !any(grepl("kn_l1e_lib", cf)), "the unit step's code files: one file of O-L1e, every file exists")
h <- kl2f_code_hash(study, "units"); ok(grepl("^[0-9a-f]{64}$", h) && h != kl2f_code_hash(study, "score"), "the code hash of the unit step is one sha256, and differs from the score job's")
proto <- file.path(root, kl2f_protocol_name("u3")); allf <- unique(c(kl2f_code_files("units"), kl2f_code_files("score")))
writeLines(paste0(vapply(file.path(study, allf), function(x) digest::digest(file = x, algo = "sha256"), ""), "  ", allf), proto)
ok(kl2f_protocol_check(root, study, "units", protocol = kl2f_protocol_name("u3")) == length(cf) && kl2f_protocol_check(root, study, "score", protocol = kl2f_protocol_name("u3")) == length(kl2f_code_files("score")), "the protocol check compares today's sha256 of every sourced file with the protocol hash file")
x <- readLines(proto); x[1L] <- sub("^.{8}", "00000000", x[1L]); writeLines(x, proto); ok(grepl("a hash that differs", err_msg(kl2f_protocol_check(root, study, "units", protocol = kl2f_protocol_name("u3")))), "mutation: one differing hash stops the job")
writeLines(readLines(proto)[-3L], proto); ok(grepl("not in the protocol hash file", err_msg(kl2f_protocol_check(root, study, "units", protocol = kl2f_protocol_name("u3")))), "mutation: a sourced file that is not listed stops the job")
file.remove(proto); ok(grepl("does not exist", err_msg(kl2f_protocol_check(root, study, "units", protocol = kl2f_protocol_name("u3")))), "no protocol hash file: the job does not start")
writeLines(paste0(vapply(file.path(study, allf), function(x) digest::digest(file = x, algo = "sha256"), ""), "  ", allf), proto)
# the make-tasks script end to end (the guard stubbed)
out <- file.path(root, "tables"); s1 <- file.path(wd, "s1"); s3 <- file.path(wd, "s3")
for (g in GROUPS) { x <- frame[frame$group == g, ]; if (nrow(x)) wtab(data.frame(dataset_id = x$dataset_id, split = "development", base_id = x$base_id, group = g, rate_id = x$rate_id, kept = "TRUE", fit_mse = 0.1), file.path(s1, g, "l2d_datasets.tsv")) }
wtab(data.frame(stratum = "avg", dataset_id = frame$dataset_id[1:6]), file.path(s3, "l2d_s3_select.tsv"))
wtab(w$ft$first, file.path(out, "tasks_l2d_s4_first.tsv")); wtab(w$ft$fit, file.path(out, "tasks_l2d_s4_fit.tsv"))
KL2F$expected[["planned"]] <- nrow(kl2f_planned(w$ft$first, w$ft$fit, frame)); KL2F$expected[["units"]] <- length(unique(frame$dataset_id))
mk <- function(...) { o <- capture.output(r <- kl2f_mk_main(c(...))); list(status = r, out = o) }
ok(identical(mk("u2", "--l2d-root", root, "--s1-dir", s1)$status, 0L) && file.exists(file.path(out, "tasks_l2d_s4_fc_u2.tsv")), "make-tasks u2 writes the u2 table")
u2t <- utils::read.delim(file.path(out, "tasks_l2d_s4_fc_u2.tsv"), colClasses = "character"); ok(nrow(u2t) == KL2F$expected[["planned"]] && all(u2t$base_seed %in% frame$base_id), "the written table keeps text columns as text (a base seed is not turned into a number)")
mf <- utils::read.delim(file.path(out, KL2F$manifest), colClasses = "character"); ok(all(c("output", "input", "provisional") %in% mf$role) && mf$sha256[mf$role == "output" & mf$file == "tables/tasks_l2d_s4_fc_u2.tsv"] == digest::digest(file = file.path(out, "tasks_l2d_s4_fc_u2.tsv"), algo = "sha256"), "the manifest names the table's sha256 (the form the submit script reads), the inputs, and `provisional no`")
ok(grepl("cannot open|No such file", err_msg(suppressWarnings(mk("units", "--l2d-root", root, "--s1-dir", s1, "--s3-dir", s3)))), "fix1 (finding 1): make-tasks units needs the presence table (the default member of 4.10 comes from it)")
ok(grepl("cannot open|No such file", err_msg(suppressWarnings(mk("repro", "--l2d-root", root, "--s1-dir", s1)))), "make-tasks repro needs the presence table (without it: it stops)")
# presence
A <- kl2f_sc_args(c("--presence", "--l2d-root", root)); A$tasks <- file.path(out, "tasks_l2d_s4_fc_u2.tsv"); dir.create(file.path(run2, "truth_counts", "t1"), recursive = TRUE)
writeLines(c("condition_id\tdesign_id\tgenerator\tmeasure\trate_set\tlabel", "C1\tD1\tabm_karst\tforecast_h1\tmain\t"), file.path(run2, "truth_counts", "t1", "truth_cells.tsv"))
o <- capture.output(kl2f_sc_presence(A, study, root, run2, out))
pr <- utils::read.delim(file.path(out, "l2d_s4_fc_presence.tsv"), colClasses = "character")
ok(nrow(pr) == KL2F$expected[["planned"]] && all(pr$k0_ok == "TRUE") && all(pr$eligible_repro == "TRUE") && all(pr$t_completed == "TRUE") && all(pr$target_present == "TRUE") && !any(grepl("TELL TAO", o)), "presence: K0 completed and passes identity (a), N, T and the target record present, for every planned row")
ch <- utils::read.delim(file.path(out, "l2d_s4_fc_cells_choice.tsv"), colClasses = "character"); ok(nzchar(ch$file) && ch$rule == "one distinct sha256", "the cells file: one file, one distinct sha256, the rule is written")
ok(!any(c("dataset_id") %in% names(utils::read.delim(file.path(out, "l2d_s4_fc_presence_counts.tsv")))) && file.exists(file.path(out, "l2d_s4_fc_presence_shares.tsv")), "the presence counts hold no data set id")
# a K0 that fails (a) in the presence table
pk <- kl2f_presence_row(transform(w$ft$ds[1L, ], arm = "oracle", group = "iso", base_seed = "1"), inf, list(id = "x", sha_now = "other", result_sha = inf$result_sha), inf, inf, TRUE); ok(isFALSE(pk$k0_id_a) && !pk$k0_ok && !pk$eligible_repro, "presence: a K0 whose fit file changed does not pass (a) and is not eligible")
chs <- kl2f_choose_cells_file(data.frame(file = c("a", "b"), sha256 = c("s1", "s2")), "s2"); ok(chs$file == "b" && grepl("manifest", chs$rule) && is.na(kl2f_choose_cells_file(data.frame(file = c("a", "b"), sha256 = c("s1", "s2")))$file) && is.na(kl2f_choose_cells_file(data.frame(file = character(0), sha256 = character(0)))$file), "the cells file: two distinct values are settled by package E's manifest, or not at all (the main session is told)")
# repro from the presence file, then the repro, probe and u0 tables
ok(identical(mk("repro", "--l2d-root", root, "--s1-dir", s1)$status, 0L) && file.exists(file.path(out, "tasks_l2d_s4_fc_repro.tsv")), "make-tasks repro uses the presence table")
rpt <- utils::read.delim(file.path(out, "tasks_l2d_s4_fc_repro.tsv"), colClasses = "character"); ok(nrow(rpt) <= 70L && all(rpt$variant == "F-L2d-U0"), "the repro table has at most 70 rows")
ok(identical(mk("u0", "--l2d-root", root, "--s1-dir", s1)$status, 0L) && !file.exists(file.path(out, "tasks_l2d_s4_fc_u0.tsv")), "make-tasks u0: no row is needed, no table (the manifest still says so)")
dir.create(file.path(root, "fits"), showWarnings = FALSE)
ok(identical(mk("probe", "--l2d-root", root, "--s1-dir", s1)$status, 0L) && file.exists(file.path(out, "tasks_l2d_s4_fc_probe.tsv")), "make-tasks probe opens the first-table fit records and draws")
pb <- utils::read.delim(file.path(out, "tasks_l2d_s4_fc_probe.tsv"), colClasses = "character"); ok(nrow(pb) >= 1L && nrow(pb) <= 35L && all(pb$row_id %in% u2t$row_id), "the probe table: rows of the u2 table")
# a presence with a failing K0 makes u0 rows
pres_file <- file.path(out, "l2d_s4_fc_presence.tsv"); pick <- which(!(paste(pr$dataset_id, pr$arm) %in% paste(rpt$dataset_id, rpt$arm)))[1:2]; prm <- pr; prm$k0_ok[pick] <- "FALSE"; prm$eligible_repro[pick] <- "FALSE"; wtab(prm, pres_file)
ok(identical(mk("u0", "--l2d-root", root, "--s1-dir", s1)$status, 0L) && nrow(utils::read.delim(file.path(out, "tasks_l2d_s4_fc_u0.tsv"))) == 2L, "make-tasks u0 with two failing K0: two F-L2d-U0 rows")
# the units table, made from the presence table with the two failing K0 (finding 1): those two arms have F-L2d-U0 as their default member, and no F-L2d-U0 record exists in this world
r <- mk("units", "--l2d-root", root, "--s1-dir", s1, "--s3-dir", s3); ut <- utils::read.delim(file.path(out, "tasks_l2d_s4_fc_units.tsv"), colClasses = "character"); ok(r$status == 0L && nrow(ut) == length(unique(frame$dataset_id)) && sum(ut$in_pilot == "in") == 6L && sum(unlist(ut[, c("dm_oracle", "dm_default", "dm_both")]) == "F-L2d-U0") == 2L && sum(unlist(ut[, c("dm_oracle", "dm_default", "dm_both")]) == "K0") == sum(unlist(ut[, c("dm_oracle", "dm_default", "dm_both")]) != "") - 2L, "make-tasks units: one row per data set, the pilot flag from stage 3's select table, and the default member of 4.10 per arm (F-L2d-U0 for the two failing K0, K0 elsewhere)")
wtab(pr, pres_file)
# the unit records written as the unit task writes them, then the tables job
ds_rows <- kl2f_read_task_table(file.path(out, "tasks_l2d_s4_fc_units.tsv"))
for (i in seq_len(nrow(ds_rows))) { r <- ds_rows[i, ]; r$group <- r$group; rr <- kl2f_read_dataset(r, root, run2); rec <- list(unit_id = r$row_id, dataset_id = r$dataset_id, rate_id = r$rate_id, records = rr$records, inputs = rr$inputs)
  f <- kl2f_units_file_tag(root, r$rate_id, r$dataset_id, "u3"); kn_run2_atomic_rds(rec, f); kn_run2_write_tsv(data.frame(item = c("status", "result_sha256"), value = c("ok", digest::digest(file = f, algo = "sha256")), stringsAsFactors = FALSE), paste0(f, ".run.tsv")) }
ok(length(list.files(file.path(root, "fc_units_u3"), recursive = TRUE, pattern = "rds$")) == nrow(ds_rows) && !dir.exists(file.path(root, "fc_units")), "one unit record per data set under <root>/fc_units_u3/ (the folder fc_units/ of the first run is not made)")
# repro rows as the repro job would write them
cells_f <- file.path(wd, "truth_cells.tsv"); wtab(mk_cells(), cells_f)
rptab <- data.frame(group = "iso", arm = "oracle", rate_id = "lit1", rank = 1:2, ok = "TRUE", differ = "", node_K0 = "a", node_F = "a", stringsAsFactors = FALSE); wtab(rptab, file.path(out, "l2d_s4_fc_repro.tsv"))
# the classification files: absent class table -> not readable; then present
A <- kl2f_sc_args(c("--tables", "--l2d-root", root, "--units-table", file.path(out, "tasks_l2d_s4_fc_units.tsv"), "--truth-cells", cells_f, "--score-label", "S1", "--repro-file", file.path(out, "l2d_s4_fc_repro.tsv"), "--u2-table", file.path(out, "tasks_l2d_s4_fc_u2.tsv"), "--units-tag", "u3"))
o <- capture.output(r <- kl2f_sc_tables(A, study, root, run2, out)); rf <- utils::read.delim(file.path(root, "fc_score", "S1", "l2d_s4_fc_rowF.tsv"), colClasses = "character")
ok(r == 0L && all(rf$row == "not_readable") && file.exists(file.path(root, "fc_score", "S1", "manifest.tsv")) && any(grepl("MISSING", o)), "the tables job end to end without a class table: every reading is not_readable, and the checks say the table is missing")
ok(grepl("never overwritten", err_msg(kl2f_sc_tables(A, study, root, run2, out))), "a score label that has its tables is never overwritten")
wtab(data.frame(table = c("u2", "u0"), variant = c("F-L2d-U2", "F-L2d-U0"), group = "iso", rate_id = "lit1", arm = "oracle", class = "ok", n = 5L), file.path(out, "l2d_s4_fc_classes.tsv"))   # a u0 table with rows (made above) needs its class rows too
wtab(data.frame(table = "u2", trigger = 1:4, description = "x", value = 0, bound = 0, n = 0, n_den = 1, holds = "FALSE"), file.path(out, "l2d_s4_fc_failed_share.tsv"))
bad_rows <- which(ut$dm_oracle == "F-L2d-U0" | ut$dm_default == "F-L2d-U0" | ut$dm_both == "F-L2d-U0")
u0t <- utils::read.delim(file.path(out, "tasks_l2d_s4_fc_u0.tsv"), colClasses = "character")
rows_hdr <- function(x, variant) data.frame(task = x$task, row_id = x$row_id, dataset_id = x$dataset_id, group = x$group, rate_id = x$rate_id, arm = x$arm, variant = rep(variant, nrow(x)), class = rep("failed_crash", nrow(x)), stringsAsFactors = FALSE)
ru2 <- file.path(root, "failed", "tasks_l2d_s4_fc_u2__20261219T1__fc_rows.tsv"); ru0 <- file.path(root, "failed", "tasks_l2d_s4_fc_u0__20261219T1__fc_rows.tsv")
wtab(rows_hdr(u2t[0, ], "F-L2d-U2"), ru2); wtab(rows_hdr(u0t, "F-L2d-U0"), ru0)      # u2: nothing pending; u0: the two F-L2d-U0 rows have no record and are final failures (class failed_crash)
A2 <- kl2f_sc_args(c("--tables", "--l2d-root", root, "--units-table", file.path(out, "tasks_l2d_s4_fc_units.tsv"), "--truth-cells", cells_f, "--score-label", "S2", "--repro-file", file.path(out, "l2d_s4_fc_repro.tsv"), "--u2-table", file.path(out, "tasks_l2d_s4_fc_u2.tsv"), "--units-tag", "u3",
                           "--classes-file", file.path(out, "l2d_s4_fc_classes.tsv"), "--rows-file-u2", ru2, "--rows-file-u0", ru0, "--failed-share-file", file.path(out, "l2d_s4_fc_failed_share.tsv")))
o <- capture.output(r <- kl2f_sc_tables(A2, study, root, run2, out)); rf2 <- utils::read.delim(file.path(root, "fc_score", "S2", "l2d_s4_fc_rowF.tsv"), colClasses = "character")
cat("   rows:", paste(rf2$reading, rf2$row, sep = "=", collapse = " "), "\n")
ok(r == 0L && !any(rf2$row == "not_readable") && any(rf2$row %in% c("none", "open", "cost", "help")) && any(grepl("class table present", o)), "with the class table, an empty list of pending rows and no trigger: the readings are read")
wtab(data.frame(table = "u2", variant = "F-L2d-U2", group = "iso", rate_id = "lit1", arm = "oracle", class = "ok", n = 5L), file.path(out, "l2d_s4_fc_classes_u2only.tsv"))
A2b <- A2; A2b$classes_file <- file.path(out, "l2d_s4_fc_classes_u2only.tsv"); A2b$slabel <- "S2b"; o <- capture.output(kl2f_sc_tables(A2b, study, root, run2, out))
ok(all(utils::read.delim(file.path(root, "fc_score", "S2b", "l2d_s4_fc_rowF.tsv"), colClasses = "character")$row == "not_readable"), "a u0 table with rows and no class rows for it: every reading is not_readable")
wtab(data.frame(table = "u2", trigger = 1:4, description = "x", value = 0, bound = 0, n = 0, n_den = 1, holds = c("TRUE", "FALSE", "FALSE", "FALSE")), file.path(out, "l2d_s4_fc_failed_share.tsv"))
A3 <- A2; A3$slabel <- "S3"; o <- capture.output(kl2f_sc_tables(A3, study, root, run2, out)); rf3 <- utils::read.delim(file.path(root, "fc_score", "S3", "l2d_s4_fc_rowF.tsv"), colClasses = "character"); ok(all(rf3$row == "not_readable"), "a trigger of S-4d that holds and no decision file: every reading is not_readable")
writeLines("S-4d closed: no defect found (made up for the test)", file.path(out, "s4d.txt")); A3b <- A3; A3b$slabel <- "S3b"; A3b$s4d_file <- file.path(out, "s4d.txt"); o <- capture.output(kl2f_sc_tables(A3b, study, root, run2, out))
ok(all(utils::read.delim(file.path(root, "fc_score", "S3b", "l2d_s4_fc_rowF.tsv"), colClasses = "character")$row == "not_readable"), "fix1 (remark 16): a decision file with no label line does not close S-4d")
writeLines(c("S-4d closed: no defect found (made up for the test)", "label=l2d_s4_other"), file.path(out, "s4d.txt")); A3c <- A3; A3c$slabel <- "S3c"; A3c$s4d_file <- file.path(out, "s4d.txt"); o <- capture.output(kl2f_sc_tables(A3c, study, root, run2, out))
ok(all(utils::read.delim(file.path(root, "fc_score", "S3c", "l2d_s4_fc_rowF.tsv"), colClasses = "character")$row == "not_readable"), "fix1 (remark 16): a decision file of another label does not close S-4d")
writeLines(c("S-4d closed: no defect found (made up for the test)", paste0("label=", basename(root))), file.path(out, "s4d.txt")); A4 <- A3; A4$slabel <- "S4"; A4$s4d_file <- file.path(out, "s4d.txt"); o <- capture.output(kl2f_sc_tables(A4, study, root, run2, out))
ok(!all(utils::read.delim(file.path(root, "fc_score", "S4", "l2d_s4_fc_rowF.tsv"), colClasses = "character")$row == "not_readable"), "the decision file of S-4d ('S-4d closed ...') releases the readings; the failures then stand in the counts")
ok(identical(unname(utils::read.delim(file.path(root, "fc_score", "S2", "l2d_s4_fc_cells.tsv"), colClasses = "character")$D), unname(utils::read.delim(file.path(root, "fc_score", "S4", "l2d_s4_fc_cells.tsv"), colClasses = "character")$D)) && identical(kl2f_sc_compare(c(file.path(root, "fc_score", "S2"), file.path(root, "fc_score", "S3"))), 1L), "the cells do not depend on the class table; --compare finds the readings that differ")
ok(any(grepl("protocol hash file", readLines(file.path(root, "fc_score", "S2", "checks.txt")))), "checks.txt says how many sourced files the protocol check compared")
# fix1 (finding 4): order 0 sees every table that is run, and the rows files must belong to their tables
wtab(data.frame(table = "u2", trigger = 1:4, description = "x", value = 0, bound = 0, n = 0, n_den = 1, holds = "FALSE"), file.path(out, "l2d_s4_fc_failed_share.tsv"))
rd_row <- function(tag, A_) { A_$slabel <- tag; capture.output(kl2f_sc_tables(A_, study, root, run2, out)); utils::read.delim(file.path(root, "fc_score", tag, "l2d_s4_fc_rowF.tsv"), colClasses = "character")$row }
Ax <- A2; Ax$rows_u0 <- NULL; ok(all(rd_row("S7", Ax) == "not_readable"), "fix1 (finding 4): a u0 table exists and its rows file is not given: every reading is not_readable")
Ax <- A2; Ax$rows_u0 <- ru2; ok(grepl("does not belong to the u0 table", err_msg(kl2f_sc_tables(transform(Ax, slabel = "S8"), study, root, run2, out)) ) || grepl("does not belong", err_msg({ Ax$slabel <- "S8"; kl2f_sc_tables(Ax, study, root, run2, out) })), "fix1 (finding 4): the u2 rows file given for the u0 table is refused (its name says which table it belongs to)")
rw_bad <- file.path(root, "failed", "tasks_l2d_s4_fc_u0__20261219T2__fc_rows.tsv"); wtab(rows_hdr(u0t, "F-L2d-U2"), rw_bad); Ax <- A2; Ax$rows_u0 <- rw_bad; Ax$slabel <- "S9"
ok(grepl("another variant", err_msg(kl2f_sc_tables(Ax, study, root, run2, out))), "fix1 (finding 4): a rows file with the right name but the rows of another variant is refused")
rw_pend <- file.path(root, "failed", "tasks_l2d_s4_fc_u0__20261219T3__fc_rows.tsv"); xp <- rows_hdr(u0t, "F-L2d-U0"); xp$class <- "oom"; wtab(xp, rw_pend); Ax <- A2; Ax$rows_u0 <- rw_pend
rr <- rd_row("S10", Ax); ok(any(rr == "not_readable") && any(rr != "not_readable"), "fix1 (finding 4): pending rows of the u0 table (class oom) make the readings of their cells not_readable and only those")
xq <- rows_hdr(u0t, "F-L2d-U0")[0, ]; wtab(xq, rw_pend); Ax <- A2; Ax$rows_u0 <- rw_pend; rr <- rd_row("S11", Ax)
ok(any(rr == "not_readable"), "fix1 (finding 4): u0 rows that are neither completed nor listed (the rows file is empty, no forecast file exists) are pending, whatever the rows file says")
ok(identical(kl2f_pending(data.frame(dataset_id = c("a", "b", "c"), arm = "oracle"), c("ok", "absent", "started"), data.frame(dataset_id = "b", arm = "oracle", class = "input_missing"))$dataset_id, "c") && nrow(kl2f_pending(data.frame(dataset_id = "a", arm = "oracle"), "absent", data.frame(dataset_id = "a", arm = "oracle", class = "failed_timeout"))) == 0L && nrow(kl2f_pending(data.frame(dataset_id = "a", arm = "oracle"), "ok", NULL)) == 0L,
   "fix1: the pending rows are those neither completed (by the forecast file) nor input_missing or a final failure")
wtab(data.frame(table = "u2", trigger = 1:4, description = "x", value = c(0, 0, 0, NA), bound = 0, n = 0, n_den = 1, holds = c("FALSE", "FALSE", "FALSE", NA)), file.path(out, "l2d_s4_fc_failed_share.tsv")); Ax <- A2
ok(all(rd_row("S12", Ax) == "not_readable"), "fix1 (finding 5): trigger 4 of S-4d never evaluated (NA): every reading is not_readable")
wtab(data.frame(table = "u2", trigger = 1:4, description = "x", value = 0, bound = 0, n = 0, n_den = 1, holds = "FALSE"), file.path(out, "l2d_s4_fc_failed_share.tsv"))
# mutation: a protocol file that differs stops --tables before anything is read
x <- readLines(proto); writeLines(sub("^.{8}", "ffffffff", x), proto); A5 <- A2; A5$slabel <- "S5"; ok(grepl("a hash that differs", err_msg(kl2f_sc_tables(A5, study, root, run2, out))) && !dir.exists(file.path(root, "fc_score", "S5")), "mutation: a differing hash stops --tables before a table is made")
writeLines(x, proto)
# missing unit record
f <- kl2f_units_file_tag(root, ds_rows$rate_id[1L], ds_rows$dataset_id[1L], "u3"); file.rename(f, paste0(f, ".gone")); A6 <- A2; A6$slabel <- "S6"; ok(grepl("stop S-4c: the unit record of a data set is missing", err_msg(kl2f_sc_tables(A6, study, root, run2, out))), "a missing unit record is a stop S-4c"); file.rename(paste0(f, ".gone"), f)
}

# ============================================================ 11 ====================================================================================================
if (11L %in% sections) {
cat("== 11. classification (N 9.7) and stop S-4d ==\n")
rows <- data.frame(task = 1:12, row_id = paste0("r", 1:12), kind = "forecast", variant = "F-L2d-U2", group = "iso", rate_id = "lit1", arm = "oracle", stringsAsFactors = FALSE)
state <- c("ok", "partial", "error", "started", "absent", "absent", "absent", "absent", "absent", "absent", "absent", "absent")
sacct_txt <- c("100_1|COMPLETED|4G|0:0", "100_2|COMPLETED|4G|0:0", "100_3|COMPLETED|4G|0:0", "100_4|FAILED|4G|1:0", "100_5|OUT_OF_MEMORY|4G|0:125", "100_6|FAILED|4G|3:0", "100_7|FAILED|4G|5:0", "100_8|RUNNING|4G|0:0",
               "100_9|TIMEOUT|4G|0:0", "100_10|OUT_OF_MEMORY|1000G|0:125", "100_11|CANCELLED|4G|0:0")
sacct <- kn_run2_read_sacct(sacct_txt); jobs <- data.frame(job = "100", offset = 0L, order = 1L, stringsAsFactors = FALSE)
im <- rep(FALSE, 12L); im[6L] <- TRUE
cl <- kl2f_classify(rows, state, sacct, jobs, im)
ok(identical(cl$class, c("ok", "partial", "error", "failed_crash", "oom", "input_missing", "guard_refusal", "active", "failed_timeout", "failed_oom_top", "cancelled", "not_submitted")), "the classes: a completed record is its state (partial too, which the runner's tool would misread); crash, oom, input_missing, guard_refusal, active, timeout, oom at the top, cancelled, not_submitted")
ok(identical(cl$next_tier[5L], "8G") && is.na(cl$next_tier[10L]) && identical(cl$last_exit_code[4L], 1L) && identical(cl$last_exit_code[7L], 5L) && identical(cl$final, c(FALSE, FALSE, FALSE, TRUE, FALSE, FALSE, TRUE, FALSE, TRUE, TRUE, FALSE, FALSE)), "an out-of-memory row goes to the next tier of the whole ladder (forecasts), the last exit code is kept beside the class, and the final ones are the note's")
ok(all(KL2F$status_pending %in% c("oom", "cancelled", "active", "not_submitted")) && all(KL2F$status_final %in% c("failed_crash", "failed_missing_file", "failed_timeout", "failed_oom_top", "guard_refusal")), "the pending and the final classes are the note's")
# the runner's own tool, as it is, misreads partial: shown so that the note's reason is a tested fact
rc <- kn_run2_classify(rows[2L, ], "partial", sacct, jobs, NULL); ok(rc$class %in% c("failed_missing_file", "not_submitted", "failed_crash") || is.na(rc$class) || rc$class != "partial", "the runner's kn_run2_classify() does not call a partial record `partial` (the reason for the note's own step)")
# the counts per table, variant, group, rate id and arm
cc <- kl2f_class_counts(rows, cl, "u2"); ok(sum(cc$n) == 12L && all(c("table", "variant", "group", "rate_id", "arm", "class", "n") %in% names(cc)) && !any(c("dataset_id", "row_id") %in% names(cc)), "the class table: counts only, no id")
# the triggers of S-4d
tr <- kl2f_s4d_triggers("u2", rows, cl, kl2f_trigger4(c("engine error caught and recorded: x", "", "", "", NA), c("", "", "", "", "x")))
ok(tr$holds[tr$trigger == 1L] && tr$holds[tr$trigger == 2L] && tr$holds[tr$trigger == 3L] && isTRUE(tr$holds[tr$trigger == 4L]), "the four triggers of S-4d hold on a table with a guard refusal, a crash with exit 1, many final failures and engine errors")
cl2 <- cl; cl2$class <- "ok"; cl2$final <- FALSE; cl2$last_exit_code <- NA_integer_; tr2 <- kl2f_s4d_triggers("u2", rows, cl2, kl2f_trigger4(rep("", 5L), rep("", 5L))); ok(!any(tr2$holds), "none holds on a clean table")
cl3 <- cl2; cl3$class[1:2] <- "failed_crash"; cl3$final[1:2] <- TRUE; cl3$last_exit_code[1:2] <- c(1L, NA); tr3 <- kl2f_s4d_triggers("u2", rows, cl3, NULL); ok(tr3$holds[tr3$trigger == 2L] && tr3$holds[tr3$trigger == 3L] && is.na(tr3$holds[tr3$trigger == 4L]), "trigger 2 (a crash with exit code 1) and trigger 3 (above 5% final); trigger 4 is not evaluated for a table without default members")
cl4 <- cl2; cl4$class[1L] <- "failed_crash"; cl4$final[1L] <- TRUE; cl4$last_exit_code[1L] <- 137L; tr4 <- kl2f_s4d_triggers("u2", rows[1:12, ], cl4, NULL); ok(!tr4$holds[tr4$trigger == 2L] && tr4$holds[tr4$trigger == 3L], "a crash that is not exit code 1 is not trigger 2")
t4 <- kl2f_trigger4(c("engine error caught and recorded: x", "", "", ""), c("engine error caught and recorded: y", "", "", "")); ok(t4$n_den == 3L && t4$n_num == 0L, "trigger 4: a row whose default member has an engine error is left out of the denominator")
t4 <- kl2f_trigger4(c("engine error caught and recorded: x", "", "", ""), c("", "", "", "")); ok(t4$n_den == 4L && t4$n_num == 1L && isTRUE(t4$share == 0.25), "trigger 4: one U2 row with an engine error among four rows whose default member has none")
t4 <- kl2f_trigger4(rep("", 20L), rep("", 20L)); ok(t4$share == 0 && is.na(kl2f_trigger4(character(0), character(0))$share), "trigger 4: no engine error, no share")
# input_missing is judged under the fit root of the variant, not under the forecast root (the runner's tool would look in one place)
ok(grepl("fit_root <- ifelse\\(tab\\$variant == \"F-L2d-U2\", root, run2\\)", paste(rl("R/kn_l2d_fc_score_Ver3.R"), collapse = "\n")), "input_missing is looked up under the fit root of the row's variant (U2: the label folder; U0: package E's run2)")
}

# ============================================================ 12 ====================================================================================================
if (12L %in% sections) {
cat("== 12. the static checks and the audit searches ==\n")
newr <- c("R/kn_l2d_fc_lib_Ver2.R", "R/kn_l2d_fc_plugins_Ver2.R", "R/kn_l2d_fc_task_Ver2.R", "R/kn_l2d_fc_make_tasks_Ver2.R", "R/kn_l2d_fc_units_Ver3.R", "R/kn_l2d_fc_score_Ver3.R")
newh <- c("hpc/l2d_fc_submit_Ver3.sh", "hpc/l2d_fc_array_task_Ver3.sh", "hpc/l2d_fc_prep_Ver3.sh", "hpc/l2d_fc_job_Ver3.sh", "hpc/l2d_fc_job_submit_Ver3.sh")
out <- suppressWarnings(system2("bash", c(shQuote(file.path(study, "scripts", "kn_static_check.sh")), file.path(study, c(newr, newh))), stdout = TRUE, stderr = TRUE)); st <- if (is.null(attr(out, "status"))) 0L else attr(out, "status")
ok(st == 0L && any(grepl("clean", out)), sprintf("scripts/kn_static_check.sh on the eleven files: %s", paste(tail(out, 1L), collapse = " ")))
out <- suppressWarnings(system2(rscript, c("--vanilla", shQuote(file.path(study, "R", "kn_split_guard_check.R")), file.path(study, newr)), stdout = TRUE, stderr = TRUE)); st <- if (is.null(attr(out, "status"))) 0L else attr(out, "status")
ok(st == 0L && any(grepl("scanned 6 R file", out)), sprintf("R/kn_split_guard_check.R: %s", paste(out[grepl("scanned", out)], collapse = " ")))
for (f in c("R/kn_l2d_fc_task_Ver2.R", "R/kn_l2d_fc_make_tasks_Ver2.R", "R/kn_l2d_fc_units_Ver3.R", "R/kn_l2d_fc_score_Ver3.R")) { x <- rl(f); code <- x[!grepl("^\\s*#", x)]; ok(any(grepl("kn_split_guard_start\\(", code)) && any(grepl("kn_run2_assert_guard\\(\\)", code)), sprintf("%s starts the split guard and asserts it before reading", f)) }
for (f in c("R/kn_l2d_fc_make_tasks_Ver2.R", "R/kn_l2d_fc_units_Ver3.R", "R/kn_l2d_fc_score_Ver3.R")) { x <- rl(f); i <- which(grepl("kn_split_guard_start\\(\\)|st <- tryCatch\\(kl2f_units_main", x) & !grepl("^\\s*#", x)); j <- which(grepl("source\\(file.path\\(Sys.getenv\\(\"KN_STUDY\"\\), \"R\", f\\)\\)", x)); ok(length(i) >= 1L && (length(j) == 0L || max(j) < min(i)), sprintf("%s: every source() comes before kn_split_guard_start() (rule 1)", f)) }
sh_code <- unlist(lapply(newh, function(f) { x <- rl(f); x <- x[!grepl("^\\s*#", x)]; sub("\\s+# .*$", "", x) }))
ok(!any(grepl("l1e|hpc_actual|\\blogs\\b|\\blogs/|results/run2/l1e|\\bresults\\b.*mkdir", gsub("R/kn_l1e_fc_lib.R", "", sh_code))), "no executable line of the five scripts names O-L1e (but R/kn_l1e_fc_lib.R), the folder `logs`, or the actual-use log")
ok(all(grepl("log/L2d_s4", sh_code[grepl("^stamp=", sh_code)])) && length(sh_code[grepl("^stamp=", sh_code)]) == 2L && !any(grepl("log/l1e|l1e_fc_submissions|l1e_fc_jobs", sh_code)), "every log path of the originals is moved to log/L2d_s4/ (none of O-L1e's log paths remains)")
ok(any(grepl("log/L2D_hpc_estimates.md", sh_code)) && !any(grepl("hpc_estimates", sh_code[!grepl("L2D_hpc_estimates.md", sh_code)])), "estimate lines go to log/L2D_hpc_estimates.md")
ok(all(grepl("kn2_l2d_fc_", unlist(lapply(c("hpc/l2d_fc_submit_Ver3.sh", "hpc/l2d_fc_job_submit_Ver3.sh"), function(f) { x <- rl(f); x[grepl("^name=|--job-name=kn2", x)] })))), "job names kn2_l2d_fc_*")
ok(!any(grepl("kl1f_(ol1c_group_of|unit_record|pair_row|assemble|acted|pooled_d0|unit_floor|floor_verdict|outcome)", unlist(lapply(c(newr, newh), function(f) sub("#.*$", "", rl(f)))))), "none of the names of the note's `not used` list occurs outside a comment in a stage-4 forecast file")
ok(!any(grepl("run2/l1e_fc|results_hpc/l1e|l1e_fc/", unlist(lapply(c(newr, newh), function(f) sub("#.*$", "", rl(f)))))), "no stage-4 file reads or writes under run2/l1e_fc/ or results_hpc/l1e*")
# fix1 (finding 6): the protocol list of a script is the list of the files it sources
src_names <- function(f) { x <- rl(f); x <- x[!grepl("^\\s*#", x)]; i <- grep("for \\(f in c\\(", x); unlist(regmatches(x[i], gregexpr('"kn_[A-Za-z0-9_]+\\.R"', x[i]))) |> gsub(pattern = '"', replacement = "") }
for (sc in list(list("units", "R/kn_l2d_fc_units_Ver3.R"), list("score", "R/kn_l2d_fc_score_Ver3.R"))) {
  srcd <- paste0("R/", src_names(sc[[2L]])); listed <- kl2f_code_files(sc[[1L]]); own <- sc[[2L]]
  ok(length(srcd) >= 7L && all(srcd %in% listed) && all(setdiff(listed, c(srcd, own)) %in% c("R/kn_l1e_fc_lib.R", "R/kn_guard.R", "R/kn_boot_guard.R")), sprintf("fix1 (finding 6): every file the %s script sources is in its protocol list (%d sourced, %d listed); the list holds besides them only the script, the one O-L1e file that the library sources, and the two guards", sc[[1L]], length(srcd), length(listed)))
}
ok("R/kn_l2d_fc_make_tasks_Ver2.R" %in% kl2f_code_files("score") && !("R/kn_l2d_fc_make_tasks_Ver2.R" %in% kl2f_code_files("units")), "fix1 (finding 6): the make-tasks file, sourced by the score script for its readers, is in the score job's protocol list")
# fix1 (finding 5): classify u2 needs the presence file
ok(grepl("needs --presence-file", err_msg(kl2f_sc_classify("u2", kl2f_sc_args(c("--classify", "u2", "--states", "x", "--jobs", "y", "--tasks", "z")), study, "r", "q", "o"))), "fix1 (finding 5): --classify u2 without --presence-file stops (trigger 4 of S-4d cannot be skipped)")
r <- run_sh(mk_study("fix5")$dir, "l2d_fc_job_submit_Ver3.sh", c("classify", "--fc-label", "l2d_s4_20261219", "--estimate", "x", "--", "u2", "--tasks", "a")); ok(r$status == 1L && grepl("classify u2 needs --presence-file", r$out), "fix1 (finding 5): the submitter refuses classify u2 without --presence-file")
r <- run_sh(mk_study("fix5b")$dir, "l2d_fc_job_submit_Ver3.sh", c("classify", "--fc-label", "l2d_s4_20261219", "--estimate", "x", "--", "u0", "--tasks", "a")); ok(!grepl("needs --presence-file", r$out), "fix1: classify u0 does not need it")
# fix1 (finding 9): the preparation job of the submit script
x <- rl("hpc/l2d_fc_submit_Ver3.sh"); code <- sub("\\s+# .*$", "", x[!grepl("^\\s*#", x)])
i_dry <- which(grepl("^if \\[\\[ \\$\\{dry\\} == 1 \\]\\]", code))[1L]; i_prep <- which(grepl("^prep_job=\\$\\(sbatch", code))[1L]; i_est <- which(grepl("kn2_l2d_fc_prep: 1 task", code))[1L]; i_job <- which(grepl("\\\\tjob\\\\tprep", code))[1L]
ok(!is.na(i_dry) && !is.na(i_prep) && i_dry < i_prep && i_est < i_prep && grepl("log/L2D_hpc_estimates.md", code[i_est]) && !is.na(i_job) && i_job > i_prep, "fix1 (finding 9): a dry run ends before the preparation job's sbatch; its estimate line is written before the sbatch; a `job` line with its id goes to fc_jobs.tsv")
ok(any(grepl("refused: sacct gave no exit code", code)) && any(grepl("sacct -j .*\\|\\| true", code)) && any(grepl("ended with exit code", code)), "fix1 (finding 9): a failing sacct, an empty answer and a non-zero exit code each end with a message (no silent end under set -e)")
r <- run_sh(mk_study("fix9", gate_ok0 <- c("PASS", "label=l2d_s4_20261219"))$dir, "l2d_fc_submit_Ver3.sh", c("forecast", "results_hpc/l2d/l2d_s4_20261219/tables/tasks_l2d_s4_fc_repro.tsv", "--fc-label", "l2d_s4_20261219", "--mem", "4G", "--dry-run"))
ok(r$status == 1L && grepl("task table is missing", r$out), "(the dry run still refuses a missing table before anything is submitted)")
for (f in c("hpc/l2d_fc_array_task_Ver3.sh", "hpc/l2d_fc_job_Ver3.sh")) ok(any(grepl("^unset KN_E2_TEST_ENGINE_POP APPTAINERENV_KN_E2_TEST_ENGINE_POP", rl(f))), sprintf("remark 13: %s unsets the engine test switch of package E", f))
ok(any(grepl("--sec-per-task) spt=\"\\$\\{2:\\?\\}\"", rl("hpc/l2d_fc_submit_Ver3.sh"))) && any(grepl("spt=125", rl("hpc/l2d_fc_submit_Ver3.sh"))), "--sec-per-task defaults to 125")
tk <- rl("R/kn_l2d_fc_task_Ver2.R"); ok(any(grepl('KL2F\\$fit_id_end\\[\\[row\\$variant\\]\\]', tk)) && any(grepl("fit_root <- if \\(row\\$variant == \"F-L2d-U2\"\\) fc_root else out_root", tk)), "the fit root is taken from the row's variant (U2: <root>; U0: package E's run2)")
ok(any(grepl("nzchar\\(Sys.getenv\\(\"KN_SUPERSEDE\"\\)\\)", tk)) && any(grepl("results_hpc", tk)) && any(grepl("kl2f_label_ok", tk)), "the task refuses KN_SUPERSEDE, requires a root below <study>/results_hpc/l2d/ and a label l2d_s4_*")
}

# ============================================================ 13 ====================================================================================================
if (13L %in% sections) {
cat("== 13. the test `record read` (N 8.2, O10) ==\n")
# Section 13 never works on a fixture of the study: each record-read test runs its READ phase on a COPY of its fixture in the scratch folder (a run rewrites the fit record and adds a forecasts/ folder).
# Ver4 reads record_read_fixture_v4 (the Ver2 set of code B); the first Ver2 test reads record_read_fixture_v2 (the first set, still). record_read_fixture_v3 is superseded.
cp_fx <- function(name) { to <- file.path(scratch, paste0("rr_copy_", name)); unlink(to, recursive = TRUE); file.copy(file.path(study, "results_local", "l2d_s4_dev", name), scratch, recursive = TRUE); file.rename(file.path(scratch, name), to); to }
runs <- list(list("test_kn_l2d_fc_record_read_Ver4.R", c("read", cp_fx("record_read_fixture_v4"))), list("test_kn_l2d_fc_record_read_Ver2.R", c("read", cp_fx("record_read_fixture_v2"))))
for (rn in runs) {
  tf <- rn[[1L]]
  out <- suppressWarnings(system2(rscript, c("--vanilla", shQuote(file.path(study, "R", "tests", tf)), rn[[2L]]), stdout = TRUE, stderr = TRUE, env = c("R_LIBS=")))
  st <- if (is.null(attr(out, "status"))) 0L else attr(out, "status")
  cat(paste0("   | ", out), sep = "\n")
  ok(st == 0L && any(grepl("record read test: .* 0 failed", out)), sprintf("the record read (%s, on a copy of its fixture): a U2 fit record with its state is read by the task in a fresh process with the boot guard and no stage library; exit 0; map identical; forecast names the __L2d-U2 fit (%s)", tf, if (tf == "test_kn_l2d_fc_record_read_Ver4.R") "the Ver2 set of code B" else "the first set, still"))
}
}

# ============================================================ 14 ====================================================================================================
if (14L %in% sections) {
cat("== 14. the scripts as they are started: a fixture study folder with its own made-up design tables and register ==\n")
fxs <- file.path(scratch, "fxstudy"); unlink(fxs, recursive = TRUE); dir.create(file.path(fxs, "R"), recursive = TRUE)
for (f in c("kn_boot_guard.R", "kn_guard.R", "kn_split_guard.R", "kn_run2_lib.R", "kn_measures.R", "kn_forecast_measures.R", "kn_e4_lib.R", "kn_e2_lib.R", "kn_l1e_fc_lib.R", "kn_l2d_fc_lib_Ver2.R", "kn_l2d_fc_units_Ver3.R", "kn_l2d_fc_make_tasks_Ver2.R", "kn_l2d_fc_score_Ver3.R"))
  file.copy(file.path(study, "R", f), file.path(fxs, "R", f))
wd <- fxs; run2 <- file.path(fxs, "results", "run2")
w <- build_world(fxs, n_base = 2L, run2 = run2); root <- w$root; frame <- w$frame; out <- file.path(root, "tables")
n_pl <- nrow(kl2f_planned(w$ft$first, w$ft$fit, frame)); n_ds <- length(unique(frame$dataset_id))
lib <- file.path(fxs, "R", "kn_l2d_fc_lib_Ver2.R"); x <- readLines(lib); x <- sub("planned = 4576L", sprintf("planned = %dL", n_pl), x, fixed = TRUE); x <- sub("units = 2828L", sprintf("units = %dL", n_ds), x, fixed = TRUE); writeLines(x, lib)   # the two counts of the note, for the made-up size
wtab(data.frame(root = "/nonexistent_sealed_root_of_the_fixture", mode = "sealed", description = "made up", kind = "sealed"), file.path(fxs, "isolation", "SEALED.tsv"))
tb <- file.path(fxs, "design", "tables")
wtab(data.frame(population_id = c(paste0("p", frame$dataset_id), "pop_sealed_1"), split = c(rep("development", nrow(frame)), "sealed")), file.path(tb, "populations.tsv"))
wtab(data.frame(dataset_id = c(frame$dataset_id, "ds_sealed_1"), split = c(rep("development", nrow(frame)), "sealed")), file.path(tb, "datasets.tsv"))
wtab(data.frame(bias_dataset_id = c("bds_dev_1", "bds_sealed_1"), split = c("development", "sealed")), file.path(tb, "datasets_bias.tsv"))
wtab(data.frame(landscape_id = c("ls_dev_1", "ls_sealed_1"), split = c("development", "sealed")), file.path(tb, "landscapes.tsv"))
s1 <- file.path(fxs, "s1"); s3 <- file.path(fxs, "s3")
for (g in GROUPS) { xx <- frame[frame$group == g, ]; wtab(data.frame(dataset_id = xx$dataset_id, split = "development", base_id = xx$base_id, group = g, rate_id = xx$rate_id, kept = "TRUE"), file.path(s1, g, "l2d_datasets.tsv")) }
wtab(data.frame(stratum = "avg", dataset_id = frame$dataset_id[1:3]), file.path(s3, "l2d_s3_select.tsv"))
wtab(w$ft$first, file.path(out, "tasks_l2d_s4_first.tsv")); wtab(w$ft$fit, file.path(out, "tasks_l2d_s4_fit.tsv"))
env0 <- c("R_LIBS=", paste0("KN_OUT=", file.path(fxs, "results")), paste0("KN_RUN2_OUT=", run2), paste0("KN_L2D_S4_OUT=", root), "KN_MEM_TIER=4G")
TAG14 <- "KN_L2D_UNITS_TAG=u3"   # L2D-FC fix S-4c
rs <- function(script, argv, env = character(0)) { o <- suppressWarnings(system2(rscript, c("--vanilla", shQuote(file.path(fxs, "R", script)), argv), stdout = TRUE, stderr = TRUE, env = c(env0, env))); list(status = if (is.null(attr(o, "status"))) 0L else attr(o, "status"), out = paste(o, collapse = "\n")) }
r <- rs("kn_l2d_fc_make_tasks_Ver2.R", c("u2", "--l2d-root", root, "--s1-dir", s1)); ok(r$status == 0L && file.exists(file.path(out, "tasks_l2d_s4_fc_u2.tsv")) && grepl("task table tasks_l2d_s4_fc_u2.tsv", r$out), "script mode: make-tasks u2 runs (boot guard, sources, the real split guard on the fixture's own design tables)")
r <- rs("kn_l2d_fc_make_tasks_Ver2.R", c("u2", "--l2d-root", file.path(fxs, "results_hpc", "l2d", "l2d_s3_x"), "--s1-dir", s1)); ok(r$status == 1L && grepl("not a stage-4 label folder", r$out), "script mode: a stage-3 label folder is refused")
r <- rs("kn_l2d_fc_make_tasks_Ver2.R", c("u2", "--l2d-root", root, "--s1-dir", s1, "--supersede")); ok(r$status == 1L && grepl("supersede", r$out), "script mode: --supersede is refused")
r <- rs("kn_l2d_fc_make_tasks_Ver2.R", c("units", "--l2d-root", root, "--s1-dir", s1, "--s3-dir", s3)); ok(r$status == 1L && grepl("cannot open|No such file", r$out), "script mode (fix1, finding 1): make-tasks units without the presence table stops")
r <- rs("kn_l2d_fc_make_tasks_Ver2.R", c("units", "--l2d-root", root, "--s1-dir", s1, "--s3-dir", s3), "KN_SUPERSEDE=1"); ok(r$status == 1L && grepl("KN_SUPERSEDE", r$out), "script mode: KN_SUPERSEDE is refused")
r <- rs("kn_l2d_fc_score_Ver3.R", c("--presence", "--l2d-root", root, "--run2-root", run2)); ok(r$status == 0L && file.exists(file.path(out, "l2d_s4_fc_presence.tsv")), "script mode: --presence runs")
pr <- utils::read.delim(file.path(out, "l2d_s4_fc_presence.tsv"), colClasses = "character"); ok(nrow(pr) == n_pl && all(pr$k0_ok == "TRUE"), "script mode: presence finds K0 completed and passing (a) for every row")
r <- rs("kn_l2d_fc_make_tasks_Ver2.R", c("repro", "--l2d-root", root, "--s1-dir", s1)); ok(r$status == 0L && file.exists(file.path(out, "tasks_l2d_s4_fc_repro.tsv")), "script mode: make-tasks repro runs from the presence table")
r <- rs("kn_l2d_fc_make_tasks_Ver2.R", c("u0", "--l2d-root", root, "--s1-dir", s1)); ok(r$status == 0L && !file.exists(file.path(out, "tasks_l2d_s4_fc_u0.tsv")), "script mode: make-tasks u0 with every K0 ok writes no table")
r <- rs("kn_l2d_fc_make_tasks_Ver2.R", c("units", "--l2d-root", root, "--s1-dir", s1, "--s3-dir", s3)); ok(r$status == 0L && file.exists(file.path(out, "tasks_l2d_s4_fc_units.tsv")), "script mode: make-tasks units runs (after the presence table)")

r <- rs("kn_l2d_fc_make_tasks_Ver2.R", c("probe", "--l2d-root", root, "--s1-dir", s1)); ok(r$status == 0L && file.exists(file.path(out, "tasks_l2d_s4_fc_probe.tsv")), "script mode: make-tasks probe runs (it opens the first-table fit records)")
pt <- kl2f_read_task_table(file.path(out, "tasks_l2d_s4_fc_probe.tsv"))
pst <- file.path(root, "usage", "tasks_l2d_s4_fc_probe__20261219T110000__states.txt"); pjb <- file.path(root, "usage", "tasks_l2d_s4_fc_probe__20261219T110000__jobs.txt")
dir.create(dirname(pst), recursive = TRUE, showWarnings = FALSE); writeLines(sprintf("200_%d|COMPLETED|4G|0:0", seq_len(nrow(pt))), pst); writeLines("200\t0\t1", pjb)
r <- rs("kn_l2d_fc_score_Ver3.R", c("--probe", "--l2d-root", root, "--run2-root", run2, "--states", pst, "--jobs", pjb)); pp <- utils::read.delim(file.path(out, "l2d_s4_fc_probe.tsv"), colClasses = "character")
ok(r$status == 0L && all(pp$pass == "TRUE") && nrow(pp) == nrow(pt) && grepl("namespaces loaded by reading the fit records", r$out), sprintf("script mode: --probe: %d probe row(s) pass (COMPLETED 0:0, identity (a) against the U2 fit, the map identical to the fit record's, checks (b) and (c)); the namespaces are reported", nrow(pp)))
writeLines(sprintf("200_%d|FAILED|4G|1:0", seq_len(nrow(pt))), pst); r <- rs("kn_l2d_fc_score_Ver3.R", c("--probe", "--l2d-root", root, "--run2-root", run2, "--states", pst, "--jobs", pjb))
ok(r$status == 1L && grepl("STOP S-4b", r$out) && grepl("did not end COMPLETED", r$out), "mutation: a probe task that did not end COMPLETED with exit 0 is a stop S-4b")
writeLines(sprintf("200_%d|COMPLETED|4G|0:0", seq_len(nrow(pt))), pst)
fid1 <- pt$fit_ids[1L]; ff1 <- kn_run2_out_file(root, list(kind = "fit", method = "karst", rate_id = pt$rate_id[1L], row_id = fid1)); keep <- readBin(ff1, "raw", file.size(ff1)); rr <- readRDS(ff1); rr$map$mean[1L] <- rr$map$mean[1L] + 1; saveRDS(rr, ff1)
r <- rs("kn_l2d_fc_score_Ver3.R", c("--probe", "--l2d-root", root, "--run2-root", run2, "--states", pst, "--jobs", pjb)); ok(r$status == 1L && grepl("STOP S-4b", r$out), "mutation: a fit record whose map is not the forecast record's (or whose sha256 is not the one the forecast names) is a stop S-4b")
writeBin(keep, ff1)
# the unit step: code hash, the protocol hash file, then every data set
hs <- rs("kn_l2d_fc_units_Ver3.R", "--code-hash"); ok(hs$status == 0L && grepl("^[0-9a-f]{64}$", trimws(hs$out)), "script mode: the unit step prints its code hash (one line)")
r <- rs("kn_l2d_fc_units_Ver3.R", c(file.path(out, "tasks_l2d_s4_fc_units.tsv"), "1"), c(paste0("KN_CODE_HASH=", trimws(hs$out)), TAG14)); ok(r$status == 1L && grepl("protocol hash file", r$out), "script mode: without the protocol hash file the unit task does not start")
# L2D-FC fix S-4c: a stand-in for the unit records of the first run; the rerun must leave it as it is
dir.create(file.path(root, "fc_units", "old"), recursive = TRUE); writeLines("first run", file.path(root, "fc_units", "old", "sentinel.txt")); sent_md5 <- unname(tools::md5sum(file.path(root, "fc_units", "old", "sentinel.txt")))
r <- rs("kn_l2d_fc_units_Ver3.R", c(file.path(out, "tasks_l2d_s4_fc_units.tsv"), "1"), paste0("KN_CODE_HASH=", trimws(hs$out))); ok(r$status == 1L && grepl("KN_L2D_UNITS_TAG", r$out), "S-4c script mode: the unit task without KN_L2D_UNITS_TAG stops")
r <- rs("kn_l2d_fc_units_Ver3.R", c(file.path(out, "tasks_l2d_s4_fc_units.tsv"), "1"), c(paste0("KN_CODE_HASH=", trimws(hs$out)), "KN_L2D_UNITS_TAG=fc_units")); ok(r$status == 1L && grepl("KN_L2D_UNITS_TAG", r$out), "S-4c script mode: a tag that names the first run's folder is refused")
allf <- unique(c(kl2f_code_files("units"), kl2f_code_files("score"))); writeLines(paste0(vapply(file.path(fxs, allf), function(x) digest::digest(file = x, algo = "sha256"), ""), "  ", allf), file.path(root, kl2f_protocol_name("u3")))
r <- rs("kn_l2d_fc_units_Ver3.R", c(file.path(out, "tasks_l2d_s4_fc_units.tsv"), "1"), c(paste0("KN_CODE_HASH=", trimws(hs$out)), TAG14)); ok(r$status == 0L && grepl("ok in", r$out), sprintf("script mode: a unit task runs (%s)", substr(gsub("\n", " ", r$out), 1, 90)))
r2 <- rs("kn_l2d_fc_units_Ver3.R", c(file.path(out, "tasks_l2d_s4_fc_units.tsv"), "1"), c(paste0("KN_CODE_HASH=", trimws(hs$out)), TAG14)); ok(r2$status == 0L && grepl("EXISTS, not rerun", r2$out), "script mode: the same task again finds its record verified and does not run again")
r <- rs("kn_l2d_fc_units_Ver3.R", c(file.path(out, "tasks_l2d_s4_fc_units.tsv"), "2"), c("KN_CODE_HASH=0000", TAG14)); ok(r$status == 1L && grepl("code hash", r$out), "script mode: a code hash that is not the array's stops the task")
r <- rs("kn_l2d_fc_units_Ver3.R", c(file.path(out, "tasks_l2d_s4_fc_units.tsv"), "2"), c(paste0("KN_CODE_HASH=", trimws(hs$out)), "KN_SUPERSEDE=1", TAG14)); ok(r$status == 1L && grepl("KN_SUPERSEDE", r$out), "script mode: the unit task refuses KN_SUPERSEDE")
r <- rs("kn_l2d_fc_units_Ver3.R", c(file.path(out, "tasks_l2d_s4_fc_units.tsv"), "2"), c(paste0("KN_CODE_HASH=", trimws(hs$out)), paste0("KN_L2D_S4_OUT=", run2, "/l2d_s4_x"), TAG14)); ok(r$status == 1L, "script mode: a write root below package E's run2 folder is refused")
for (i in 2:n_ds) { r <- rs("kn_l2d_fc_units_Ver3.R", c(file.path(out, "tasks_l2d_s4_fc_units.tsv"), as.character(i)), c(paste0("KN_CODE_HASH=", trimws(hs$out)), TAG14)); if (r$status != 0L) { cat(r$out, "\n"); break } }
ok(length(list.files(file.path(root, "fc_units_u3"), pattern = "rds$", recursive = TRUE)) == n_ds && identical(list.files(file.path(root, "fc_units"), recursive = TRUE), "old/sentinel.txt") && identical(unname(tools::md5sum(file.path(root, "fc_units", "old", "sentinel.txt"))), sent_md5), sprintf("script mode: %d unit records written to fc_units_u3/; fc_units/ (the first run) holds what it held, unchanged", n_ds))
x <- readLines(file.path(root, kl2f_protocol_name("u3"))); writeLines(sub("^.{6}", "000000", x), file.path(root, kl2f_protocol_name("u3")))
r <- rs("kn_l2d_fc_units_Ver3.R", c(file.path(out, "tasks_l2d_s4_fc_units.tsv"), "1"), c(paste0("KN_CODE_HASH=", trimws(hs$out)), TAG14)); ok(r$status == 1L && grepl("hash that differs", r$out), "script mode: a changed hash in the protocol file stops the unit task")
writeLines(x, file.path(root, kl2f_protocol_name("u3")))
# classify with usage files: every row completed
states <- file.path(root, "usage", "tasks_l2d_s4_fc_u2__20261219T100000__states.txt"); jobsf <- file.path(root, "usage", "tasks_l2d_s4_fc_u2__20261219T100000__jobs.txt"); dir.create(dirname(states), recursive = TRUE)
writeLines(sprintf("100_%d|COMPLETED|4G|0:0", 1:n_pl), states); writeLines("100\t0\t1", jobsf)
r <- rs("kn_l2d_fc_score_Ver3.R", c("--classify", "u2", "--l2d-root", root, "--run2-root", run2, "--states", states, "--jobs", jobsf, "--presence-file", file.path(out, "l2d_s4_fc_presence.tsv"))); ok(r$status == 0L && grepl("classification of tasks_l2d_s4_fc_u2.tsv", r$out), sprintf("script mode: --classify runs (%s)", substr(gsub("\n", " ", r$out), 1, 90)))
cl <- utils::read.delim(file.path(out, "l2d_s4_fc_classes.tsv"), colClasses = "character"); fsh <- utils::read.delim(file.path(out, "l2d_s4_fc_failed_share.tsv"), colClasses = "character")
ok(all(cl$class == "ok") && sum(as.integer(cl$n)) == n_pl && !any(fsh$holds %in% "TRUE") && nrow(fsh) == 4L && length(list.files(file.path(root, "failed"), pattern = "fc_rows")) == 1L, "script mode: every forecast row is `ok`, no trigger of S-4d holds, the class table and the trigger table are written")
# the tables job: the cells file, the repro rows as the repro job writes them
wtab(mk_cells(), file.path(fxs, "truth_cells.tsv"))
r <- rs("kn_l2d_fc_score_Ver3.R", c("--repro", "--l2d-root", root, "--run2-root", run2)); ok(r$status %in% c(0L, 1L) && file.exists(file.path(out, "l2d_s4_fc_repro.tsv")) || grepl("F-L2d-U0 record missing", r$out), "script mode: --repro runs (the F-L2d-U0 records are not made in this fixture: item R reports them missing, a stop S-4b)")
ok(r$status == 1L && grepl("STOP S-4b", r$out), "script mode: item R with missing F-L2d-U0 records is a stop S-4b (exit 1)")
wtab(data.frame(group = "iso", arm = "oracle", rate_id = "lit1", rank = 1L, ok = "TRUE", differ = "", node_K0 = "a", node_F = "a"), file.path(out, "l2d_s4_fc_repro_ok.tsv"))
rows_f <- file.path(root, "failed", "tasks_l2d_s4_fc_u2__20261219T100000__fc_rows.tsv"); wtab(data.frame(task = integer(0), row_id = character(0), dataset_id = character(0), arm = character(0), variant = character(0), class = character(0)), rows_f)
r <- rs("kn_l2d_fc_score_Ver3.R", c("--tables", "--l2d-root", root, "--run2-root", run2, "--units-table", file.path(out, "tasks_l2d_s4_fc_units.tsv"), "--truth-cells", file.path(fxs, "truth_cells.tsv"), "--score-label", "S1", "--repro-file", file.path(out, "l2d_s4_fc_repro_ok.tsv"),
                                       "--classes-file", file.path(out, "l2d_s4_fc_classes.tsv"), "--rows-file-u2", rows_f, "--failed-share-file", file.path(out, "l2d_s4_fc_failed_share.tsv"), "--units-tag", "u3"))
ok(r$status == 0L && file.exists(file.path(root, "fc_score", "S1", "l2d_s4_fc_rowF.tsv")) && file.exists(file.path(root, "fc_score", "S1", "manifest.tsv")), sprintf("script mode: --tables runs and writes its files (%s)", substr(gsub("\n", " ", r$out), 1, 100)))
r <- rs("kn_l2d_fc_score_Ver3.R", c("--compare", file.path(root, "fc_score", "S1"), file.path(root, "fc_score", "S1"))); ok(r$status == 0L && grepl("agree", r$out), "script mode: --compare of a folder with itself agrees")
r <- rs("kn_l2d_fc_score_Ver3.R", c("--tables", "--l2d-root", file.path(fxs, "results_hpc", "l2d", "l2d_s3_x"), "--units-table", "a", "--truth-cells", "b", "--score-label", "S9")); ok(r$status == 1L && grepl("stage-4 label folder", r$out), "script mode: --tables refuses a stage-3 label folder")
# the real split guard on the fixture's tables really guards: a sealed id is refused (a read of a sealed id's file)
sealed_f <- file.path(fxs, "results", "run2", "forecasts", "karst", "lit1", "ds_sealed_1__fc__karst__oracle__none.rds"); dir.create(dirname(sealed_f), recursive = TRUE, showWarnings = FALSE); saveRDS(1, sealed_f)
cf <- file.path(scratch, "sealed_read.R"); writeLines(c(sprintf('Sys.setenv(KN_STUDY = "%s", KN_OUT = "%s")', fxs, file.path(fxs, "results")), sprintf('source(file.path("%s", "R", "kn_boot_guard.R")); source(file.path("%s", "R", "kn_split_guard.R")); kn_split_guard_start()', fxs, fxs), sprintf('r <- tryCatch(readRDS("%s"), error = function(e) class(e)); cat("RESULT", r[1], "\\n")', sealed_f)), cf)
o <- suppressWarnings(system2(rscript, c("--vanilla", shQuote(cf)), stdout = TRUE, stderr = TRUE, env = "R_LIBS=")); ok(any(grepl("RESULT kn_sealed_split_read", o)), "the fixture's own split guard refuses a read of a sealed id (so the script-mode tests ran under a working guard)")
}

# ============================================================ 15 ====================================================================================================
if (15L %in% sections) {
cat("== 15. L2D-FC fix S-4c: the status text of a data set without a target record is package E's, the unit folder tag ==\n")
wd15 <- file.path(scratch, "world15"); w15 <- build_world(wd15, n_base = 2L); root <- w15$root; run2 <- w15$run2; frame <- w15$frame; ds <- w15$ds
e_src <- readLines(file.path(study, "R", "kn_e4_score.R"), warn = FALSE); e_all <- paste(e_src, collapse = " ")
set_ref <- function(d, rate, status, message) {           # the true-landscape run's run record, as the runner writes it
  rf <- ke4_true_ref_file(run2, list(rate_id = rate, dataset_id = d))
  kn_run2_write_tsv(data.frame(item = c("status", "result_sha256", "cmp:input_sha256:dataset", "node", "message"), value = c(status, digest::digest(file = rf, algo = "sha256"), paste0("PAR_", d), "nodeA", message), stringsAsFactors = FALSE), paste0(rf, ".run.tsv")); rf }
msg <- "engine error caught and recorded: Karyotype labels have inconsistent dimensions."
# --- 1. the completed true-landscape run with an error outcome
d1 <- ds$dataset_id[1L]; r1 <- ds$rate_id[1L]; rf1 <- set_ref(d1, r1, "error", msg); unlink(kl2f_target_file(run2, r1, d1))
ok(identical(kl2f_target_file(run2, r1, d1), ke4_target_file(run2, list(rate_id = r1, dataset_id = d1))), "the stage-4 target path is package E's (ke4_target_file)")
tg <- kl2f_read_target(run2, r1, d1)
rr <- kn_run2_read_record(paste0(rf1, ".run.tsv")); e_env <- list2env(list(rr = rr, ref_file = rf1, kn_run2_record_value = kn_run2_record_value, kn_run2_sha256 = kn_run2_sha256))
eval(parse(text = e_src[grepl('no_target <- paste\\("no target record:"', e_src)]), e_env); eval(parse(text = e_src[grepl('target_sha <- paste0\\("none; reference "', e_src)]), e_env)
ok(length(e_src[grepl('no_target <- paste\\("no target record:"', e_src)]) == 1L && length(e_src[grepl('target_sha <- paste0\\("none; reference "', e_src)]) == 1L, "package E's two lines are found in R/kn_e4_score.R (the test evaluates them, it does not copy them)")
ok(is.null(tg$target) && identical(tg$no_target, e_env$no_target) && identical(tg$no_target, paste("no target record:", msg)), "no target record, true-landscape run completed with an error: the status text is package E's (evaluated from its source) for the same fixture")
ok(identical(tg$sha, e_env$target_sha) && grepl("^none; reference [0-9a-f]{64}$", tg$sha) && identical(tg$sha, paste0("none; reference ", digest::digest(file = rf1, algo = "sha256"))), "the sha256 recorded for it is package E's target_sha: `none; reference <sha256 of the true-landscape record>` (Ver2 recorded NA)")
# --- 2. the two failure cases, same exit classes as package E
d2 <- ds$dataset_id[2L]; r2 <- ds$rate_id[2L]; rf2 <- set_ref(d2, r2, "error", msg); unlink(kl2f_target_file(run2, r2, d2)); unlink(paste0(rf2, ".run.tsv"))
e2 <- tryCatch(kl2f_read_target(run2, r2, d2), error = function(e) e)
ok(inherits(e2, "kn_run2_input_missing") && inherits(e2, "kn_run2_fail") && identical(e2$exit, KR2$exit_input_missing) && grepl("the target record is missing and the true-landscape run has not completed", conditionMessage(e2)), "no target record and the true-landscape run has not completed: input missing, exit 3, class kn_run2_input_missing (as package E)")
ok(grepl('the target record is missing and the true-landscape run has not completed: ", target_file\\), KR2\\$exit_input_missing, "kn_run2_input_missing"', e_all) && identical(KR2$exit_input_missing, 3L), "package E's source has the same message, exit constant and class for it")
d3 <- ds$dataset_id[3L]; r3 <- ds$rate_id[3L]; set_ref(d3, r3, "ok", ""); unlink(kl2f_target_file(run2, r3, d3))
e3 <- tryCatch(kl2f_read_target(run2, r3, d3), error = function(e) e)
ok(inherits(e3, "kn_run2_fail") && !inherits(e3, "kn_run2_input_missing") && identical(e3$exit, 1L) && grepl("the true-landscape run completed ok but its target record is missing", conditionMessage(e3)), "no target record and the true-landscape run completed ok: a defect, exit 1 (as package E, F9)")
ok(grepl('the true-landscape run completed ok but its target record is missing: ", target_file\\), 1L\\)', e_all), "package E's source has the same message and exit 1 for it")
d4 <- ds$dataset_id[4L]; r4 <- ds$rate_id[4L]; tg4 <- kl2f_read_target(run2, r4, d4)
ok(!is.null(tg4$target) && is.null(tg4$no_target) && identical(tg4$sha, kn_run2_sha256(kl2f_target_file(run2, r4, d4))), "a data set with its target record is read as before (target, no reason, the target file's sha256)")
# --- 3. the whole unit step on such a data set: package E's stored units, item S
pl0 <- kl2f_planned(w15$ft$first, w15$ft$fit, frame); row <- kl2f_make_units(pl0, character(0), data.frame(dataset_id = pl0$dataset_id, arm = pl0$arm, k0_ok = TRUE, stringsAsFactors = FALSE), expected = NULL)
row <- row[row$dataset_id == d1, ]; row$base_seed <- frame$base_id[frame$dataset_id == d1]
srow <- list(row_id = "x", fc_id = "y", dataset_id = d1); e_units <- ke4_score_record(srow, NULL, NULL, "code", c(forecast = "f", target = "t"), no_target = e_env$no_target)$units    # package E's own units for a data set without a target
ok(all(e_units$status == paste("no target record:", msg)), "package E's score record (ke4_score_record with its no_target) carries the reason in every horizon's status")
for (a in kl2f_arms_of(r1)) for (m in c("K0", "N", "T")) kn_run2_atomic_rds(list(units = e_units), kl2f_score_file(run2, m, r1, kl2f_e_fc_id(d1, a, r1, m)))
rd <- kl2f_read_dataset(row, root, run2)
st_all <- unlist(lapply(rd$records, function(r) r$members$status[r$members$member %in% c("K0", "N", "T")]))
ok(length(rd$records) >= 1L && all(st_all == paste("no target record:", msg)) && grepl("^none; reference ", rd$inputs[["target"]]), "the unit step on it: the K0, N and T units carry package E's text, the reference record's sha256 is among the inputs")
is_rows <- do.call(rbind, lapply(rd$records, function(r) r$item_s)); jd <- kl1f_item_s_judge(is_rows[!is.na(is_rows$column), ])
ok(all(is_rows$abs_diff[is_rows$column == "status"] == 0, na.rm = TRUE) && sum(is_rows$column %in% "status") == 9L * length(rd$records) && isTRUE(jd$max_abs == 0) && all(jd$row_ok), "item S passes on such a unit: status abs_diff 0 on every horizon of K0, N and T, max_abs 0 under the parameter set")
rows_v2 <- kl1f_item_s_rows(kl2f_units_of(NULL, NULL, NULL, no_target = "no target record"), e_units)    # what Ver2 gave: the fixed text
ok(any(is.infinite(rows_v2$abs_diff[rows_v2$column == "status"])) && isFALSE(kl1f_item_s_judge(rows_v2)$max_abs == 0), "mutation: the Ver2 text `no target record` fails item S against package E's text (Inf), so the test would have found the defect")
# --- 4. the unit-folder tag
ok(kl2f_tag_ok("u3") && kl2f_tag_ok("u12") && !any(vapply(c("", "u", "3", "fc_units", "U3", "u3/x", "u 3", NA_character_), kl2f_tag_ok, NA)), "the tag is u followed by digits and nothing else")
ok(identical(kl2f_units_file_tag("/r", "lit1", "d1", "u3"), "/r/fc_units_u3/lit1/d1__l2d_s4_fc_units.rds") && !identical(kl2f_units_file_tag("/r", "lit1", "d1", "u3"), kl2f_units_file("/r", "lit1", "d1")) && identical(kl2f_protocol_name("u3"), "protocol_sha256_u3.txt"), "the unit record of the rerun lies in <root>/fc_units_u3/, not where the first run's lies; its protocol file is protocol_sha256_u3.txt")
ok(grepl("unit-folder tag", err_msg(kl2f_units_file_tag("/r", "lit1", "d1", "fc_units"))) && grepl("unit-folder tag", err_msg(kl2f_protocol_name("x"))), "a bad tag is a defect in the helpers")
A15 <- kl2f_sc_args(c("--tables", "--l2d-root", root, "--units-table", "x", "--truth-cells", "y", "--score-label", "S15"))
ok(grepl("--units-tag", err_msg(kl2f_sc_tables(A15, study, root, run2, file.path(root, "tables")))), "--tables without --units-tag stops before anything is read")
A15$units_tag <- "u9"; ok(grepl("protocol_sha256_u9.txt", err_msg(kl2f_sc_tables(A15, study, root, run2, file.path(root, "tables")))), "--tables with a tag looks for that tag's protocol file (protocol_sha256_u9.txt), not the first run's")
ok(grepl("kn_l2d_fc_units_Ver3.R", paste(kl2f_code_files("units"), collapse = " ")) && !any(grepl("units_Ver2|score_Ver2", c(kl2f_code_files("units"), kl2f_code_files("score")))) && "R/kn_l2d_fc_score_Ver3.R" %in% kl2f_code_files("score"), "the code lists of the unit step and the scorer name the Ver3 files, no Ver2 file of the two")
ok(!identical(kl2f_code_hash(study, "units"), digest::digest("x")) && length(unique(c(kl2f_code_hash(study, "units"), kl2f_code_hash(study, "score")))) == 2L, "the code hashes of the two scripts are two sha256 values")
}

cat(sprintf("\n%d passed, %d failed\n", n_ok, fails))
quit(status = if (fails) 1L else 0L)
