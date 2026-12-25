# Ver2 (fix round of L2D_4.3 after the audit log/L2D_4.5.md; R/tests/test_kn_l2d_s4.R is unchanged): the whole earlier suite on the Ver2 files (sections 1 to 14) and sections 15 (fix 3), 16 (fix 7), 17 (fix 8, remarks 11 and 14).
# Scratch folder: results_local/l2d_s4_dev/test_scratch_v2 (the folder of the earlier tests is not written).
# Tests of step 4.3 of line L2d (stage 4, code A): R/kn_l2d_s4_tasks.R, R/kn_l2d_s4_checks_Ver2.R, R/kn_l2d_s4_score_Ver2.R and the four marked copies hpc/l2d_s4_*.sh
# (design/D2d_STAGE4_r2.md, sha256 9e2ca13a095b4e0ed446c351e2ed376cd534288fb700350028f664933cda8ab8).
#   Rscript R/tests/test_kn_l2d_s4_Ver2.R            (KN_L2D_S4_SECTIONS=1,2,... runs some sections only)
# SYNTHETIC fixtures only: made-up frames, baseline tables, records, truth objects and library files, written under results_local/l2d_s4_dev/test_scratch_v2. No population, data set, fit, forecast or design
# table of the study is read; the split guard is not started (the tests stub the guard's two functions where a reader is called). The tests need no karst library. One R process at a time.
# Sections: 1 constants, digests, label, KN_SUPERSEDE; 2 the gate (shell and R) and the stage-4 label in the four scripts; 3 the marked copies differ from their originals only where marked; 4 frame, planned rows, counts;
# 5 the identity set; 6 task tables and manifest; 7 the stored table, carry-over, identity, failed share, timing; 8 the reading rule, words, rows, sign words; 9 R_d and the guard of 5.4 (O1); 10 the protocol hash check;
# 11 the units and summary jobs end to end on a synthetic layout (the summary does not depend on the number of parts); 12 the static checks.
args <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args[grep("^--file=", args)])))
study <- normalizePath(file.path(here, "..", ".."))
Sys.setenv(KN_STUDY = study)
suppressPackageStartupMessages(library(digest))
for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_measures.R", "kn_d4_score_lib.R", "kn_d4_table_lib.R", "kn_d4b_score_lib.R", "kn_l1e_lib_Ver3.R", "kn_l2d_lib_Ver3.R", "kn_l2d_form_checks_Ver3.R",
            "kn_l2d_s4_tasks.R", "kn_l2d_s4_checks_Ver2.R", "kn_l2d_s4_score_Ver2.R")) source(file.path(study, "R", f))
# The tests never touch the guard's lookup, which would read the study's design tables (they hold a `split` column): the lookup builders stop, and the two readers the code calls are stubbed.
.ksg_build <- function(...) stop("the tests must not read the design tables (the split guard's lookup)", call. = FALSE); .ksg_lookup <- function(...) stop("the tests must not read the design tables (the split guard's lookup)", call. = FALSE)
kn_dev_rows <- function(t) t[t$split == "development", , drop = FALSE]
scratch <- file.path(study, "results_local", "l2d_s4_dev", "test_scratch_v2"); unlink(scratch, recursive = TRUE); dir.create(scratch, recursive = TRUE)
sections <- as.integer(strsplit(Sys.getenv("KN_L2D_S4_SECTIONS", "1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17"), ",", fixed = TRUE)[[1L]])
fails <- 0L; n_ok <- 0L
ok <- function(cond, msg) { p <- isTRUE(cond); cat(if (p) "PASS " else "FAIL ", msg, "\n", sep = ""); if (p) n_ok <<- n_ok + 1L else fails <<- fails + 1L }
err_msg <- function(expr) tryCatch({ expr; "" }, error = function(e) conditionMessage(e))
wtab <- function(x, f) { dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE); utils::write.table(x, f, sep = "\t", quote = FALSE, row.names = FALSE) }
rl <- function(f) readLines(file.path(study, f), warn = FALSE)

if (1L %in% sections) {
cat("== 1. constants, digests, label, KN_SUPERSEDE ==\n")
ok(kn_l2s4_digest("l2d|s4|identity|r1|iso|ds_a") == "3edda3dcf5e0954c623ecd8a14b74e57e36f026524de8ef0ac90ea44dfaf21bf" && kn_l2s4_digest("l2d|s4|identity|bg|bg-G|lit1|ds_b") == "f02881e3e025c4ca1ced81d8a841208d210cf8978ed5e0e5462e381c1db95840",
   "the two anchor digests (sha256 of karst_next|<key>, written here from shasum; the audit recomputes them)")
k <- c("x", "y", "z"); ok(identical(k[kn_l2s4_order(k)], rev(k)[kn_l2s4_order(rev(k))]) && identical(kn_l2s4_order(k), kn_l2s4_order(k)), "the order is a function of the keys (no random number)")
ok(kn_l2s4_label_ok("l2d_s4_20261219") && !kn_l2s4_label_ok("l2d_s3_20261218") && !kn_l2s4_label_ok("l2d_s4_") && !kn_l2s4_label_ok("l2d_s4_a/b") && !kn_l2s4_label_ok("") && !kn_l2s4_label_ok(NA_character_), "the label must be the stage-4 one (l2d_s4_<date>)")
ok(grepl("refused", err_msg(kn_l2s4_label_of_root("results_hpc/l2d/l2d_s3_20261218"))) && kn_l2s4_label_of_root("results_hpc/l2d/l2d_s4_20261219/") == "l2d_s4_20261219", "a results folder of stage 3 is refused; a stage-4 folder gives its label")
ok(grepl("KN_SUPERSEDE", err_msg(kn_l2s4_refuse_supersede("1"))) && identical(kn_l2s4_refuse_supersede(""), invisible(TRUE)) && grepl("supersede", err_msg(kn_l2s4_refuse_args(c("frame", "--supersede")))), "KN_SUPERSEDE and --supersede are refused (G3)")
for (f in c("R/kn_l2d_s4_tasks.R", "hpc/l2d_s4_submit_Ver2.sh", "hpc/l2d_s4_array_task.sh")) ok(sum(grepl('^(l2d_s4_build_const|  build_sha256) *= *"45c76b1b30e1639b13f38b38d3c89fdbba6b3c9e696990fbcf59c63f73f5a9fe"', rl(f))) == 1L, sprintf("%s holds the build constant of G1 (the full 64 digits, 45c76b1b...) in one marked line", f))
e <- KL2S4$expected
ok(e[["kept"]] == sum(e[paste0("g_", KL2S4$groups)]) && e[["kept"]] == sum(e[paste0("r_", c("lit1", "lit2", "lit3", "r1"))]) && e[["planned_u2"]] == 2L * (e[["r_lit1"]] + e[["r_lit2"]] + e[["r_lit3"]]) + e[["r_r1"]] &&
     e[["carry"]] == e[["carry_oracle"]] + e[["carry_default"]] && e[["main_datasets"]] + e[["bg_lit_datasets"]] == e[["r_lit1"]] + e[["r_lit2"]] + e[["r_lit3"]] && e[["pool3_r1"]] + e[["bg_r1"]] == e[["r_r1"]] &&
     KL2S4$expected_rows[["first"]] == e[["carry"]] + KL2S4$expected_rows[["identity"]] && KL2S4$expected_rows[["fit"]] == KL2S4$expected_rows[["planned"]] - KL2S4$expected_rows[["first"]] && KL2S4$expected_rows[["planned"]] == e[["planned_u2"]],
   "the counts of A 3.1 and 2.2 are consistent: 2,828 = 895 + 669 + 658 + 293 + 313; 4,576 = 2 x 1,748 + 1,080; 616 = 576 + 40; 3,960 = 4,576 - 616")
}

# ---- fixtures for the gate: a temporary study folder with made-up library files, gate files and the four scripts (the constant replaced in the copies) ------------------------------------------
mk_study <- function(name, const = NULL, gate3 = TRUE, gate4_label = NULL, lib_ok = TRUE) {
  d <- file.path(scratch, name); unlink(d, recursive = TRUE); for (s in c("hpc", "log", "lib_l2d_form/karst/R", "lib_l2d_form/karst/libs")) dir.create(file.path(d, s), recursive = TRUE)
  lib <- file.path(d, "lib_l2d_form", "karst")
  set.seed(7L); for (f in c("DESCRIPTION", "R/karst.rdb", "R/karst.rdx", "libs/karst.so")) writeBin(as.raw(sample(0:255, 300L, replace = TRUE)), file.path(lib, f))
  B <- kn_l2s4_build_sha256(lib)
  if (gate3) writeLines(c("PASS", paste0("build_sha256=", B), "2026-12-18"), file.path(d, "log", "gate_l2d_s3_checks.txt"))
  if (!is.null(gate4_label)) writeLines(c("PASS", paste0("build_sha256=", B), paste0("label=", gate4_label), "read the start checks"), file.path(d, "log", "gate_l2d_s4_start.txt"))
  for (s in c("l2d_s4_submit_Ver2.sh", "l2d_s4_array_task.sh", "l2d_s4_job_Ver2.sh", "l2d_s4_job_submit_Ver2.sh")) {
    x <- rl(file.path("hpc", s)); if (!is.null(const)) x <- sub('^l2d_s4_build_const="[0-9a-f]+"', paste0('l2d_s4_build_const="', if (identical(const, "B")) B else const, '"'), x)
    writeLines(x, file.path(d, "hpc", s))
  }
  writeLines(c("KN_DIR=\"$(cd \"$(dirname \"${BASH_SOURCE[0]}\")/..\" && pwd)\"", "kn_load_hpc() { :; }; kn_verify_sif() { :; }", "kn_rscript() { echo \"$@\" >> \"${KN_DIR}/rscript_calls.txt\"; }", "KN_EXCLUDE=none; KN_TIERS=(4G 8G)"), file.path(d, "hpc", "env.sh"))
  list(dir = d, B = B)
}
run_sh <- function(study_dir, script, argv = character(0), env = character(0)) {
  out <- suppressWarnings(system2("bash", c(shQuote(file.path(study_dir, "hpc", script)), argv), stdout = TRUE, stderr = TRUE, env = env))
  list(status = if (is.null(attr(out, "status"))) 0L else attr(out, "status"), out = paste(out, collapse = "\n"))
}
gate_sub <- function(s, table, label = "l2d_s4_20261219", env = character(0)) run_sh(s$dir, "l2d_s4_submit_Ver2.sh", c(table, "--label", label), c("KN_L2D_S4_GATE_ONLY=1", env))
gate_task <- function(s, table, label = "l2d_s4_20261219", env = character(0)) run_sh(s$dir, "l2d_s4_array_task.sh", character(0), c("KN_L2D_S4_GATE_ONLY=1", paste0("KN_TABLE=results_hpc/l2d/", label, "/tables/", table), paste0("KN_L2D_LABEL=", label), env))
tabs3 <- c("tasks_l2d_s4_identity.tsv", "tasks_l2d_s4_first.tsv", "tasks_l2d_s4_fit.tsv")

if (2L %in% sections) {
cat("== 2. the gate (3.1) in the shell scripts, against the R reading, and the stage-4 label in the four scripts ==\n")
lab <- "l2d_s4_20261219"; s <- mk_study("gate_ok", const = "B", gate4_label = lab)
ok(identical(s$B, system2("bash", c("-c", shQuote(sprintf("cd %s && shasum -a 256 DESCRIPTION R/karst.rdb R/karst.rdx libs/karst.so | LC_ALL=C sort -k2 | shasum -a 256 | cut -d' ' -f1", file.path(s$dir, "lib_l2d_form", "karst")))), stdout = TRUE)),
   "the build hash of the library by R equals `sha256sum DESCRIPTION R/karst.rdb R/karst.rdx libs/karst.so | LC_ALL=C sort -k2 | sha256sum` in the shell (the note's recipe)")
ok(sum(grepl('^l2d_s4_build_const="[0-9a-f]+"', rl("hpc/l2d_s4_submit_Ver2.sh"))) == 1L && sum(grepl('^l2d_s4_build_const="[0-9a-f]+"', rl("hpc/l2d_s4_array_task.sh"))) == 1L, "the constant of G1 is one line in each script, so a test can replace it in a copy")
# the check text is the same in both scripts
fn_text <- function(f) { x <- rl(f); a <- grep("^# The gate check of stage 4", x)[1L]; b <- which(x == "}" & seq_along(x) > grep("^l2d_s4_gate_check\\(\\) \\{", x)[1L])[1L]; x[a:b] }
ok(length(fn_text("hpc/l2d_s4_submit_Ver2.sh")) > 20L && identical(fn_text("hpc/l2d_s4_submit_Ver2.sh"), fn_text("hpc/l2d_s4_array_task.sh")), "the gate check is one shell function with the same text in both scripts (the audit compares the two texts)")
for (tb in tabs3) {
  a <- gate_sub(s, tb); b <- gate_task(s, tb)
  ok(a$status == 0L && b$status == 0L, sprintf("both parts hold: %s passes in the submit script and in the task script (gate-only mode)", tb))
}
# the table's kind is its file name: any other name is refused, the table is never read
for (tb in c("tasks_l2d_s3_pilot.tsv", "tasks_l2d_s4_other.tsv", "tasks_l2d_s4_fit.tsv.bak", "tasks_l2d_s4_first.txt", "")) { a <- gate_sub(s, tb); b <- gate_task(s, tb); ok(a$status == 1L && b$status == 1L && grepl("refused", a$out) && grepl("refused", b$out), sprintf("a table named '%s' is refused", tb)) }
# the label must be the stage-4 one
for (lb in c("l2d_s3_20261218", "l2d_form_x", "karst", "l2d_s4_")) { a <- gate_sub(s, "tasks_l2d_s4_first.tsv", lb); b <- gate_task(s, "tasks_l2d_s4_first.tsv", lb); ok(a$status == 1L && b$status == 1L && grepl("l2d_s4_<date>", a$out) && grepl("l2d_s4_<date>", b$out), sprintf("the label '%s' is refused by the gate", lb)) }
# G2: a start gate of another label does not release the fit table; identity and first need no start gate
s2 <- mk_study("gate_otherlabel", const = "B", gate4_label = "l2d_s4_20261201")
ok(gate_sub(s2, "tasks_l2d_s4_fit.tsv")$status == 1L && gate_task(s2, "tasks_l2d_s4_fit.tsv")$status == 1L && grepl("label=", gate_sub(s2, "tasks_l2d_s4_fit.tsv")$out), "G2: a start gate written for another label does not release the fit table")
ok(gate_sub(s2, "tasks_l2d_s4_first.tsv")$status == 0L && gate_task(s2, "tasks_l2d_s4_identity.tsv")$status == 0L, "part 2 is checked for the fit table only: identity and first pass without it")
s3 <- mk_study("gate_nostart", const = "B")
ok(gate_sub(s3, "tasks_l2d_s4_fit.tsv")$status == 1L && gate_task(s3, "tasks_l2d_s4_fit.tsv")$status == 1L && gate_sub(s3, "tasks_l2d_s4_first.tsv")$status == 0L, "no start gate: the fit table is refused, the first table passes")
# no gate file, line 1 not PASS, another build on line 2, fewer than two lines, white space
s4 <- mk_study("gate_none", const = "B", gate3 = FALSE, gate4_label = lab)
ok(gate_sub(s4, "tasks_l2d_s4_first.tsv")$status == 1L && gate_task(s4, "tasks_l2d_s4_first.tsv")$status == 1L && grepl("part 1", gate_sub(s4, "tasks_l2d_s4_first.tsv")$out), "no stage-3 gate file: refused (part 1)")
g3 <- file.path(s$dir, "log", "gate_l2d_s3_checks.txt"); keep3 <- readLines(g3)
writeLines(c("FAIL", keep3[-1L]), g3); ok(gate_sub(s, "tasks_l2d_s4_first.tsv")$status == 1L && gate_task(s, "tasks_l2d_s4_first.tsv")$status == 1L && grepl("not PASS", gate_sub(s, "tasks_l2d_s4_first.tsv")$out), "line 1 does not read PASS: refused")
writeLines(c("PASS", paste0("build_sha256=", paste(rep("0", 64L), collapse = ""))), g3); ok(gate_sub(s, "tasks_l2d_s4_first.tsv")$status == 1L && gate_task(s, "tasks_l2d_s4_first.tsv")$status == 1L && grepl("another build|does not name", gate_sub(s, "tasks_l2d_s4_first.tsv")$out), "line 2 names another build: refused")
writeLines("PASS", g3); ok(gate_sub(s, "tasks_l2d_s4_first.tsv")$status == 1L && gate_task(s, "tasks_l2d_s4_first.tsv")$status == 1L && grepl("fewer than two", gate_sub(s, "tasks_l2d_s4_first.tsv")$out), "a gate file of one line: refused (at least two lines)")
writeLines(c("  PASS  \r", paste0("  build_sha256=", s$B, " \r")), g3); ok(gate_sub(s, "tasks_l2d_s4_first.tsv")$status == 0L && gate_task(s, "tasks_l2d_s4_first.tsv")$status == 0L, "white space and a carriage return around lines 1 and 2 are trimmed")
cat("PASS\nbuild_sha256=", s$B, sep = "", file = g3); ok(gate_sub(s, "tasks_l2d_s4_first.tsv")$status == 0L, "a gate file whose second line has no final newline is still two lines")
writeLines(keep3, g3)
g4 <- file.path(s$dir, "log", "gate_l2d_s4_start.txt"); keep4 <- readLines(g4)
writeLines(c("PASS", keep4[2L]), g4); ok(gate_sub(s, "tasks_l2d_s4_fit.tsv")$status == 1L && gate_task(s, "tasks_l2d_s4_fit.tsv")$status == 1L, "the start gate without its label line: refused")
writeLines(c("NO", keep4[-1L]), g4); ok(gate_sub(s, "tasks_l2d_s4_fit.tsv")$status == 1L, "the start gate whose line 1 is not PASS: refused")
writeLines(c("PASS", "build_sha256=abc", keep4[3L]), g4); ok(gate_sub(s, "tasks_l2d_s4_fit.tsv")$status == 1L, "the start gate for another build: refused")
writeLines(keep4, g4); ok(gate_sub(s, "tasks_l2d_s4_fit.tsv")$status == 0L, "the start gate restored: passes again")
# a rebuilt library and a rewritten gate file cannot pass together (G1)
f <- file.path(s$dir, "lib_l2d_form", "karst", "R", "karst.rdb"); cat("x", file = f, append = TRUE)
B2 <- kn_l2s4_build_sha256(file.path(s$dir, "lib_l2d_form", "karst")); writeLines(c("PASS", paste0("build_sha256=", B2)), g3); writeLines(c("PASS", paste0("build_sha256=", B2), paste0("label=", lab)), g4)
ok(B2 != s$B && gate_sub(s, "tasks_l2d_s4_first.tsv")$status == 1L && gate_task(s, "tasks_l2d_s4_first.tsv")$status == 1L && grepl("constant of G1", gate_sub(s, "tasks_l2d_s4_first.tsv")$out), "G1: a library file changed and the gate files rewritten for the new build: still refused (the constant)")
s5 <- mk_study("gate_const", const = paste(rep("a", 64L), collapse = ""), gate4_label = lab); ok(gate_sub(s5, "tasks_l2d_s4_first.tsv")$status == 1L && gate_task(s5, "tasks_l2d_s4_first.tsv")$status == 1L, "G1: the constant changed in the script: refused")
s6 <- mk_study("gate_unfilled", const = NULL, gate4_label = lab); ok(gate_sub(s6, "tasks_l2d_s4_first.tsv")$status == 1L && grepl("not filled in", gate_sub(s6, "tasks_l2d_s4_first.tsv")$out) && gate_task(s6, "tasks_l2d_s4_fit.tsv")$status == 1L, "the scripts as delivered refuse a library whose build hash is not their constant")
s7 <- mk_study("gate_lib", const = "B", gate4_label = lab); file.remove(file.path(s7$dir, "lib_l2d_form", "karst", "libs", "karst.so")); ok(gate_sub(s7, "tasks_l2d_s4_first.tsv")$status == 1L && gate_task(s7, "tasks_l2d_s4_first.tsv")$status == 1L, "a missing library file: refused")
# the R reading agrees with the shell reading on the same folders
sR <- mk_study("gate_r", const = "B", gate4_label = lab)
ok(kn_l2s4_gate_check(sR$dir, lab, "tasks_l2d_s4_fit.tsv", sR$B)$ok && !kn_l2s4_gate_check(sR$dir, "l2d_s4_other", "tasks_l2d_s4_fit.tsv", sR$B)$ok && kn_l2s4_gate_check(sR$dir, "l2d_s4_other", "tasks_l2d_s4_first.tsv", sR$B)$ok &&
     !kn_l2s4_gate_check(sR$dir, lab, "tasks_l2d_s4_fit.tsv", "45c76b1b")$ok && !kn_l2s4_gate_check(sR$dir, "l2d_s3_x", "tasks_l2d_s4_first.tsv", sR$B)$ok && !kn_l2s4_gate_check(sR$dir, lab, "tasks_other.tsv", sR$B)$ok, "the R reading of the gate agrees with the shell reading on the same folders")
# the gate-only switch under Slurm: refused by the submit, task and job scripts; and exported empty in the sbatch calls
for (sc in c("l2d_s4_submit_Ver2.sh", "l2d_s4_array_task.sh", "l2d_s4_job_Ver2.sh")) {
  r <- run_sh(sR$dir, sc, c("tasks_l2d_s4_first.tsv", "--label", lab), c("KN_L2D_S4_GATE_ONLY=1", "SLURM_JOB_ID=1", paste0("KN_TABLE=x/", "tasks_l2d_s4_first.tsv"), paste0("KN_L2D_LABEL=", lab)))
  ok(r$status == 1L && grepl("GATE_ONLY is set under Slurm", r$out), sprintf("%s refuses the gate-only switch when SLURM_JOB_ID is set", sc))
}
ok(any(grepl("KN_SUPERSEDE=,KN_L2D_S4_GATE_ONLY=,", rl("hpc/l2d_s4_submit_Ver2.sh"), fixed = TRUE)) && any(grepl('KN_L2D_S4_GATE_ONLY="" KN_SUPERSEDE=""', rl("hpc/l2d_s4_job_submit_Ver2.sh"), fixed = TRUE)), "the sbatch call of both submit scripts exports KN_L2D_S4_GATE_ONLY and KN_SUPERSEDE empty (so a login-shell value never reaches a task)")
# G3: KN_SUPERSEDE refused in the task script; --supersede refused in the submit script; the stage-3 label refused in all four
tk <- run_sh(sR$dir, "l2d_s4_array_task.sh", character(0), c(paste0("KN_TABLE=results_hpc/l2d/", lab, "/tables/tasks_l2d_s4_first.tsv"), paste0("KN_L2D_LABEL=", lab), "KN_L2D_NODES=nodes", "SLURM_ARRAY_TASK_ID=1", "KN_SUPERSEDE=1"))
ok(tk$status == 1L && grepl("KN_SUPERSEDE is set", tk$out) && !file.exists(file.path(sR$dir, "rscript_calls.txt")), "G3: the task script refuses KN_SUPERSEDE=1 before it runs anything")
dir.create(file.path(sR$dir, "nodes")); dir.create(file.path(sR$dir, "results_hpc", "l2d", lab, "tables"), recursive = TRUE)
tk2 <- run_sh(sR$dir, "l2d_s4_array_task.sh", character(0), c(paste0("KN_TABLE=results_hpc/l2d/", lab, "/tables/tasks_l2d_s4_first.tsv"), paste0("KN_L2D_LABEL=", lab), "KN_L2D_NODES=nodes", "SLURM_ARRAY_TASK_ID=1", "KN_MEM_TIER=4G"))
ok(tk2$status == 0L && file.exists(file.path(sR$dir, "rscript_calls.txt")) && grepl("kn_run2_task.R", paste(readLines(file.path(sR$dir, "rscript_calls.txt")), collapse = "")), "with the gate holding the task script runs the runner (stubbed here) once")
unlink(file.path(sR$dir, "rscript_calls.txt"))
g3r <- file.path(sR$dir, "log", "gate_l2d_s3_checks.txt"); writeLines(c("FAIL", "x"), g3r)
tk3 <- run_sh(sR$dir, "l2d_s4_array_task.sh", character(0), c(paste0("KN_TABLE=results_hpc/l2d/", lab, "/tables/tasks_l2d_s4_first.tsv"), paste0("KN_L2D_LABEL=", lab), "KN_L2D_NODES=nodes", "SLURM_ARRAY_TASK_ID=1"))
ok(tk3$status == 1L && grepl("gate of stage 4 does not hold|part 1", tk3$out) && !file.exists(file.path(sR$dir, "rscript_calls.txt")), "a task whose gate file does not read PASS refuses before kn_rscript (the runner) is called")
sup <- run_sh(sR$dir, "l2d_s4_submit_Ver2.sh", c("tasks_l2d_s4_first.tsv", "--label", lab, "--supersede")); ok(sup$status == 1L && grepl("--supersede is not an option", sup$out), "G3: --supersede is refused by the submit script")
for (sc in list(list("l2d_s4_submit_Ver2.sh", c("tasks_l2d_s4_first.tsv", "--label", "l2d_s3_20261218", "--nodes", "n", "--array", "1", "--mem", "4G")),
                list("l2d_s4_job_submit_Ver2.sh", c("--job", "frame", "--label", "l2d_s3_20261218", "--mem", "4G", "--estimate", "x", "--", "--s1-dir", "a")))) {
  r <- run_sh(sR$dir, sc[[1L]], sc[[2L]]); ok(r$status != 0L && grepl("l2d_s4_<date>", r$out), sprintf("%s refuses a stage-3 label", sc[[1L]]))
}
r <- run_sh(sR$dir, "l2d_s4_job_Ver2.sh", character(0), c("KN_L2D_JOB=frame", "KN_L2D_LABEL=l2d_s3_20261218")); ok(r$status == 1L && grepl("l2d_s4_<date>", r$out), "l2d_s4_job_Ver2.sh refuses a stage-3 label")
r <- run_sh(sR$dir, "l2d_s4_job_Ver2.sh", character(0), c("KN_L2D_JOB=frame", paste0("KN_L2D_LABEL=", lab), "KN_SUPERSEDE=1")); ok(r$status == 1L && grepl("KN_SUPERSEDE", r$out), "l2d_s4_job_Ver2.sh refuses KN_SUPERSEDE")
r <- run_sh(sR$dir, "l2d_s4_job_submit_Ver2.sh", c("--job", "chk_rebuild", "--label", lab, "--mem", "4G", "--estimate", "x", "--")); ok(r$status != 0L && grepl("refused: --job", r$out), "l2d_s4_job_submit_Ver2.sh does not take a stage-3 job name")
# the gate comes before the code hash (submit) and before the runner (task); the test switches stay unset in the container scripts
x <- rl("hpc/l2d_s4_submit_Ver2.sh"); ok(which(grepl('^l2d_s4_gate_check "\\$\\{KN_DIR\\}"', x))[1L] < which(grepl("kn_rscript R/kn_run2_code_hash.R", x))[1L] && which(grepl('^l2d_s4_gate_check "\\$\\{KN_DIR\\}"', x))[1L] < which(grepl("sbatch --parsable", x))[1L], "submit: the gate check comes before the code hash and before sbatch")
x <- rl("hpc/l2d_s4_array_task.sh"); ok(which(grepl('^l2d_s4_gate_check "\\$\\{kn_hpc\\}"', x))[1L] < which(grepl('kn_rscript R/kn_run2_task.R', x))[1L], "task: the gate check comes before the Rscript call")
ok(any(grepl("^unset KN_L2D_TEST KN_L2D_TEST_GATE APPTAINERENV_KN_L2D_TEST APPTAINERENV_KN_L2D_TEST_GATE", rl("hpc/l2d_s4_array_task.sh"))) && any(grepl("^unset KN_L2D_TEST KN_L2D_TEST_GATE APPTAINERENV_KN_L2D_TEST APPTAINERENV_KN_L2D_TEST_GATE", rl("hpc/l2d_s4_job_Ver2.sh"))), "the lines that unset KN_L2D_TEST and KN_L2D_TEST_GATE stay in the task and job scripts")
ok(all(grepl("kn2_l2d_s4_", c(rl("hpc/l2d_s4_submit_Ver2.sh")[grepl('^name=', rl("hpc/l2d_s4_submit_Ver2.sh"))], rl("hpc/l2d_s4_job_submit_Ver2.sh")[grepl('^name=', rl("hpc/l2d_s4_job_submit_Ver2.sh"))]))) && all(grepl("log/L2d_s4", c(rl("hpc/l2d_s4_submit_Ver2.sh")[grepl('^stamp=', rl("hpc/l2d_s4_submit_Ver2.sh"))], rl("hpc/l2d_s4_job_submit_Ver2.sh")[grepl('^stamp=', rl("hpc/l2d_s4_job_submit_Ver2.sh"))]))), "job names kn2_l2d_s4_* and logs under log/L2d_s4/")
allsh <- unlist(lapply(c("hpc/l2d_s4_submit_Ver2.sh", "hpc/l2d_s4_array_task.sh", "hpc/l2d_s4_job_Ver2.sh", "hpc/l2d_s4_job_submit_Ver2.sh"), rl))
code_lines <- allsh[!grepl("^\\s*#", allsh)]
ok(!any(grepl("l1e|hpc_actual|\\blogs\\b|l2d_form_[A-Za-z_0-9]*\\.sh", gsub("R/kn_l2d_form_plugins_Ver2.R|R/kn_l2d_form_checks_Ver[23].R|R/kn_l1e_lib_Ver3.R|hpc/l2d_form_build_Ver2.sh", "", code_lines))), "no executable line of the four scripts names O-L1e, stage 3's scripts, the folder `logs` or the actual-use log (allowed: the plug-in and check files stage 3 built, O-L1e's library file that stage 1's library needs, and the message that names stage 3's build script)")
}

# ---- the marked copies differ from their originals only where marked (3.2, 5.1) --------------------------------------------------------------------------------------------------------------
diff_marked <- function(orig_file, new_file) {
  a <- readLines(file.path(study, orig_file), warn = FALSE); b <- readLines(file.path(study, new_file), warn = FALSE)
  has <- grepl("L2D-S4 (change|fix1)", b)
  depth <- cumsum(grepl("L2D-S4 (change|fix1) \\(begin", b)) - cumsum(grepl("L2D-S4 (change|fix1) \\(end\\)", b)) + grepl("L2D-S4 (change|fix1) \\(end\\)", b)
  marked <- has | depth > 0L
  # the alignment of the two files: a longest common subsequence; among the longest, one that matches the unmarked new lines (so that a closing brace is not read as new)
  n <- length(a); m <- length(b); L <- matrix(0, n + 1L, m + 1L); wj <- 1 + 1e-3 * !marked
  for (i in n:1) for (j in m:1) L[i, j] <- max(if (a[i] == b[j]) L[i + 1L, j + 1L] + wj[j] else 0, L[i + 1L, j], L[i, j + 1L])
  i <- 1L; j <- 1L; matched_b <- logical(m); matched_a <- logical(n)
  while (i <= n && j <= m) { if (a[i] == b[j] && abs(L[i, j] - (L[i + 1L, j + 1L] + wj[j])) < 1e-9) { matched_a[i] <- TRUE; matched_b[j] <- TRUE; i <- i + 1L; j <- j + 1L } else if (L[i + 1L, j] >= L[i, j + 1L]) i <- i + 1L else j <- j + 1L }
  unmarked_new <- which(!matched_b & !marked)
  # a deletion (original lines with no match) needs a marker among the new lines between the neighbouring matched lines
  idx_b <- which(matched_b); pos_b <- integer(n); pos_b[matched_a] <- idx_b
  prev <- 0L; bad_del <- integer(0); i <- 1L
  while (i <= n) {
    if (matched_a[i]) { prev <- pos_b[i]; i <- i + 1L; next }
    k <- i; while (k <= n && !matched_a[k]) k <- k + 1L
    nxt <- if (k <= n) pos_b[k] else m + 1L
    if (!any(marked[seq_len(m) > prev & seq_len(m) < nxt])) bad_del <- c(bad_del, i)
    i <- k
  }
  list(unmarked_new = unmarked_new, bad_del = bad_del, balanced = sum(grepl("L2D-S4 (change|fix1) \\(begin", b)) == sum(grepl("L2D-S4 (change|fix1) \\(end\\)", b)), n_marked_lines = sum(marked), n_new = sum(!matched_b), kept = sum(matched_a))
}
if (3L %in% sections) {
cat("== 3. the marked copies differ from their originals only where marked ==\n")
pairs <- list(c("R/kn_l2d_pilot_score_Ver3.R", "R/kn_l2d_s4_score_Ver2.R"), c("hpc/l2d_form_submit_Ver2.sh", "hpc/l2d_s4_submit_Ver2.sh"), c("hpc/l2d_form_array_task_Ver2.sh", "hpc/l2d_s4_array_task.sh"),
              c("hpc/l2d_form_job_Ver4.sh", "hpc/l2d_s4_job_Ver2.sh"), c("hpc/l2d_form_job_submit_Ver4.sh", "hpc/l2d_s4_job_submit_Ver2.sh"))
for (p in pairs) {
  r <- diff_marked(p[1L], p[2L])
  ok(length(r$unmarked_new) == 0L && length(r$bad_del) == 0L && r$balanced && r$kept > 0.2 * length(readLines(file.path(study, p[1L]))), sprintf("%s: every line that is not the original's is marked `L2D-S4 change` (%d new, %d original lines kept, %d unmarked new, %d unmarked deletions)", p[2L], r$n_new, r$kept, length(r$unmarked_new), length(r$bad_del)))
}
s3sets <- strsplit(readLines(file.path(study, "results_local", "l2d_s3_dev", "stage3_code_set_in_force_v2.txt"), warn = FALSE), "  ", fixed = TRUE)
chk <- vapply(s3sets, function(x) identical(digest::digest(file = file.path(study, x[2L]), algo = "sha256"), x[1L]), NA)
ok(all(chk), sprintf("the 15 files of the stage-3 code set still have the listed sha256 (nothing of stage 3 was edited): %d of %d", sum(chk), length(chk)))
}

# ---- fixtures for the frame and the tasks ----------------------------------------------------------------------------------------------------------------------------------------------------
mk_frame <- function(n_base = 6L, per = 8L) {
  grp <- c("iso", "chr", "ctx", "bg-G", "bg-MG", "iso"); rows <- list()
  for (b in seq_len(n_base)) for (i in seq_len(per)) {
    r <- c("lit1", "lit2", "lit3", "r1")[(i - 1L) %% 4L + 1L]
    rows[[length(rows) + 1L]] <- data.frame(dataset_id = sprintf("d%02d_%02d", b, i), base_id = sprintf("%d", 100L + b), group = grp[(b - 1L) %% 6L + 1L], rate_id = r, stringsAsFactors = FALSE)
  }
  do.call(rbind, rows)
}
mk_base <- function(frame) {
  ds <- data.frame(dataset_id = frame$dataset_id, population_id = paste0("p", frame$dataset_id), base_seed = frame$base_id, condition_id = "MD-G0p8-iso-x2", set = "main", rate_id = frame$rate_id, generator = "abm_karst",
                   design_id = "two_tp", split = "development", cutoff_day = 20, n_tp = 2L, beta_own = unname(c(lit1 = 0.00011, lit2 = 0.00049, lit3 = 0.0022, r1 = 5e-5)[frame$rate_id]), stringsAsFactors = FALSE)
  rows <- list(kn_run2_rows(ds, "fit", "E2", "karst", "default", "default"), kn_run2_rows(ds[ds$rate_id != "r1", ], "fit", "E2", "karst", "oracle", "default"))
  do.call(rbind, rows)
}
kn_run2_assert_guard <- function() invisible(TRUE); kn_assert_dev_path <- function(path) invisible(path)

if (4L %in% sections) {
cat("== 4. frame, planned rows, classes and counts (2.2, 2.3) ==\n")
fr <- mk_frame(); P <- kn_l2s4_planned(fr)
ok(nrow(P) == 2L * sum(fr$rate_id != "r1") + sum(fr$rate_id == "r1") && all(P$arm[P$rate_id == "r1"] == "both") && all(P$arm[P$rate_id != "r1"] %in% c("oracle", "default")), "planned rows: lit1 to lit3 in two arms, r1 once (arm both)")
ok(all(P$fit_id == paste0(P$dataset_id, "__fit__karst__", P$arm, "__L2d-U2")) && all(P$stored_fit_id == paste0(P$dataset_id, "__fit__karst__", P$arm, "__default")) && !anyDuplicated(P$fit_id), "fit ids are <dataset_id>__fit__karst__<arm>__L2d-U2; the comparator is the stored __default id")
ok(grepl("twice", err_msg(kn_l2s4_check_frame(rbind(fr, fr[1, ])))) && grepl("outside lit1", err_msg(kn_l2s4_check_frame(transform(fr, rate_id = "lit4")))) && grepl("not one of the five", err_msg(kn_l2s4_check_frame(transform(fr, group = "xx")))), "the frame is checked: a data set twice, another rate set, another group stop")
carry <- c(P$fit_id[P$rate_id == "lit1" & P$arm == "oracle"][1:3], P$fit_id[P$arm == "default"][1:2]); pil <- unique(P$dataset_id[P$fit_id %in% carry])
pairs <- data.frame(dataset_id = c(fr$dataset_id[fr$rate_id == "r1"][1L], fr$dataset_id[fr$group == "bg-G" & fr$rate_id == "lit2"][1L]), arm = c("both", "oracle"), stringsAsFactors = FALSE)
pairs <- rbind(pairs, data.frame(dataset_id = pairs$dataset_id[2L], arm = "default"))
C <- kn_l2s4_classify(P, pil, carry, pairs)
ok(sum(C$carry) == length(carry) && sum(C$table == "first") == length(carry) + 3L && all(C$table[C$carry] == "first") && all(C$table[C$in_identity_set] == "first") && sum(C$table == "fit") == nrow(P) - length(carry) - 3L && all(C$in_pilot[C$dataset_id %in% pil]), "classes: a carry-over row and the U2 row of an identity pair are in the first table, the rest in the fit table")
exp1 <- c(kept = nrow(fr), stats::setNames(vapply(KL2S4$groups, function(g) sum(fr$group == g), 0L), paste0("g_", KL2S4$groups)), stats::setNames(vapply(c("lit1", "lit2", "lit3", "r1"), function(r) sum(fr$rate_id == r), 0L), paste0("r_", c("lit1", "lit2", "lit3", "r1"))),
          planned_u2 = nrow(P), carry = length(carry), carry_oracle = sum(grepl("__oracle__", carry)), carry_default = sum(grepl("__default__", carry)), in_pilot = length(pil),
          main_datasets = sum(fr$group %in% KL2S4$driver_groups & fr$rate_id != "r1"), main_bases = length(unique(fr$base_id[fr$group %in% KL2S4$driver_groups & fr$rate_id != "r1"])),
          bg_lit_datasets = sum(fr$group %in% KL2S4$bg_groups & fr$rate_id != "r1"), pool3_r1 = sum(fr$group %in% KL2S4$driver_groups & fr$rate_id == "r1"), bg_r1 = sum(fr$group %in% KL2S4$bg_groups & fr$rate_id == "r1"))
fc <- kn_l2s4_frame_counts(C, carry, exp1)
ok(all(fc$totals$match) && sum(fc$table$n_planned_u2) == nrow(P) && all(c("group", "rate_id", "arm", "n_datasets", "n_planned_u2") %in% names(fc$table)), "the frame counts match values computed by hand on the fixture; the table has a row per (group, rate set, arm)")
e2 <- exp1; e2[["main_bases"]] <- e2[["main_bases"]] + 1L; fc2 <- kn_l2s4_frame_counts(C, carry, e2)
ok(!all(fc2$totals$match) && fc2$totals$item[!fc2$totals$match] == "main_bases", "a total that differs from the expected one is flagged (stop S-4a), by name")
ok(!all(kn_l2s4_frame_counts(C, carry)$totals$match), "against the real amendment counts the small fixture does not match (the job would exit 1)")
}

if (5L %in% sections) {
cat("== 5. the identity set (4.2) ==\n")
big <- do.call(rbind, lapply(seq_len(10L), function(b) do.call(rbind, lapply(c("iso", "chr", "ctx", "bg-G", "bg-MG"), function(g) do.call(rbind, lapply(c("lit1", "lit2", "lit3", "r1"), function(r) data.frame(
  dataset_id = sprintf("%s_%s_b%02d_%s", gsub("-", "", g), r, b, c("a", "b", "c", "d", "e", "f")), base_id = sprintf("%s%02d", gsub("-", "", g), b), group = g, rate_id = r, stringsAsFactors = FALSE)))))))
stored <- do.call(rbind, lapply(seq_len(nrow(big)), function(i) data.frame(dataset_id = big$dataset_id[i], arm = if (big$rate_id[i] == "r1") "both" else c("oracle", "default"), convergence = 0L, stringsAsFactors = FALSE)))
gen <- stats::setNames(rep("abm_karst", nrow(big)), big$dataset_id)
pilot_ids <- big$dataset_id[seq(1L, nrow(big), by = 7L)]
res <- kn_l2s4_identity_set(big, stored, pilot_ids, gen); S <- res$set
ok(nrow(S) == 30L && nrow(kn_l2s4_identity_pairs(S)) == 40L && sum(S$part == "r1") == 20L && sum(S$part == "bg") == 10L && all(table(S$group[S$part == "r1"]) == 4L) && all(table(S$group[S$part == "bg"]) == 5L), "40 identity fits: r1: 4 data sets per group in all five groups (20, arm both); backgrounds: 5 data sets each, each in both arms (10 data sets, 20 fits); 30 rows in the table")
ok(all(S$arms[S$part == "r1"] == "both") && all(S$arms[S$part == "bg"] == "oracle,default") && !any(S$dataset_id %in% pilot_ids) && !anyDuplicated(S$dataset_id), "r1 data sets in arm both; background data sets in both arms; none was in the pilot")
cyc <- function(g) table(S$rate_id[S$part == "bg" & S$group == g])
ok(identical(as.integer(cyc("bg-G")[c("lit1", "lit2", "lit3")]), c(2L, 2L, 1L)) && identical(as.integer(cyc("bg-MG")[c("lit1", "lit2", "lit3")]), c(1L, 2L, 2L)), "the rates are visited in a cycle: bg-G lit1, lit2, lit3, lit1, lit2; bg-MG lit2, lit3, lit1, lit2, lit3")
# the order is the digest order among the qualifying data sets
cand <- big[big$group == "iso" & big$rate_id == "r1" & !(big$dataset_id %in% pilot_ids), ]; key <- sprintf("l2d|s4|identity|r1|iso|%s", cand$dataset_id)
ok(identical(S$dataset_id[S$part == "r1" & S$group == "iso"], cand$dataset_id[order(kn_l2s4_digest(key), method = "radix")][1:4]) && all(S$digest16 == substr(kn_l2s4_digest(S$order_key), 1L, 16L)), "the first four qualifying r1 data sets of a group are the first four in the order of sha256(karst_next|key)")
res2 <- kn_l2s4_identity_set(big[sample(nrow(big)), ], stored[sample(nrow(stored)), ], pilot_ids, gen)
ok(identical(res2$set[order(res2$set$dataset_id), "dataset_id"], S[order(S$dataset_id), "dataset_id"]), "the set does not depend on the order of the input rows")
# a data set whose stored fit did not converge (convergence not 0) in either arm is skipped and counted
first_bg <- S$dataset_id[S$part == "bg"][1L]; st2 <- stored; st2$convergence[st2$dataset_id == first_bg & st2$arm == "default"] <- 1L; first_r1 <- S$dataset_id[S$part == "r1"][1L]; st2$convergence[st2$dataset_id == first_r1] <- 1L
res3 <- kn_l2s4_identity_set(big, st2, pilot_ids, gen)
ok(nrow(kn_l2s4_identity_pairs(res3$set)) == 40L && !(first_bg %in% res3$set$dataset_id) && !(first_r1 %in% res3$set$dataset_id) && sum(res3$cells$n_skipped_convergence) >= 2L, "a data set with a stored fit of convergence 1 in one arm is skipped (both arms must be 0) and the next qualifying one is taken; the skip is counted")
# fewer than 40 can be drawn
st3 <- stored; st3$convergence[st3$dataset_id %in% big$dataset_id[big$group == "bg-MG" & big$rate_id == "lit1"]] <- 1L
res4 <- kn_l2s4_identity_set(big, st3, pilot_ids, gen); ok(nrow(kn_l2s4_identity_pairs(res4$set)) == 38L && nrow(res4$set) == 29L, "a rate with no qualifying data set left is skipped: 29 data sets, 38 identity fits, the set is what exists (the job exits 1: stop S-4a)")
ok(all(c("part", "group", "rate_id", "dataset_id", "base_id", "generator", "arms", "rank", "order_key", "digest16") %in% names(S)) && all(c("n_candidates", "n_qualifying", "n_skipped_convergence") %in% names(res$cells)), "the table has the columns of 4.2 and the per-cell counts of candidates, qualifying data sets and skips")
}

if (6L %in% sections) {
cat("== 6. task tables and the manifest (2.2) ==\n")
fr <- mk_frame(8L, 8L); P <- kn_l2s4_planned(fr); base <- mk_base(fr)
carry <- c(P$fit_id[P$arm == "oracle"][1:5], P$fit_id[P$arm == "default"][1:2]); pairs <- data.frame(dataset_id = c(fr$dataset_id[fr$rate_id == "r1"][1:2], fr$dataset_id[fr$rate_id == "lit2"][1:2], fr$dataset_id[fr$rate_id == "lit2"][1:2]), arm = c("both", "both", "oracle", "oracle", "default", "default"), stringsAsFactors = FALSE)
C <- kn_l2s4_classify(P, character(0), carry, pairs); stored <- data.frame(stored_fit_id = P$stored_fit_id, status = "ok", stringsAsFactors = FALSE)
T <- kn_l2s4_task_tables(base, C, pairs, stored, expected = NULL)
n_first <- sum(C$table == "first"); n_fit <- sum(C$table == "fit")
ok(nrow(T$identity) == nrow(pairs) && nrow(T$first) == n_first && nrow(T$fit) == n_fit && nrow(T$first) + nrow(T$fit) == nrow(P) && !anyDuplicated(c(T$identity$row_id, T$first$row_id, T$fit$row_id)), "identity (one row per identity pair), first (carry-over and identity-set U2 rows) and fit tables; every fit id once")
ok(all(T$identity$variant == "L2d-U0") && all(T$first$variant == "L2d-U2") && all(T$fit$variant == "L2d-U2") && all(T$identity$purpose == "L2d-s4-identity") && all(T$first$purpose == "L2d-s4-first") && all(T$fit$purpose == "L2d-s4-fit"), "variants and purposes are the table's own")
ok(all(T$first$row_id %in% P$fit_id) && all(T$fit$row_id %in% P$fit_id) && setequal(c(T$first$row_id, T$fit$row_id), P$fit_id) && all(T$identity$row_id == sub("__L2d-U2$", "__L2d-U0", P$fit_id[match(sub("__L2d-U0$", "__L2d-U2", T$identity$row_id), P$fit_id)])), "the U2 tables hold exactly the planned fit ids; an identity row is the L2d-U0 id of an identity pair")
ok(all(T$first$seed_key == sprintf("fit|%s|karst|default", T$first$dataset_id)) && all(T$fit$seed_key == sprintf("fit|%s|karst|default", T$fit$dataset_id)) && all(T$identity$seed_key == sprintf("fit|%s|karst|default", T$identity$dataset_id)), "every seed_key is fit|<dataset_id>|karst|default (route 1)")
ok(all(T$fit$beta_fit[T$fit$arm == "oracle"] == T$fit$beta_own[T$fit$arm == "oracle"]) && all(T$fit$beta_fit[T$fit$arm != "oracle"] == 5e-5) && all(T$fit$arm[T$fit$rate_id == "r1"] == "both") && all(T$fit$beta_own[T$fit$rate_id == "r1"] == 5e-5), "beta_fit: the population's own rate in the oracle arm, 5e-5 in the default arm and at r1 (arm both)")
ok(identical(T$first$task, seq_len(nrow(T$first))) && identical(T$fit$task, seq_len(nrow(T$fit))) && all(T$first$split == "development"), "task numbers 1..n; development rows only")
ok(grepl("not the same rows", err_msg(kn_l2s4_task_tables(base[base$dataset_id != fr$dataset_id[1L], ], C, pairs, stored, expected = NULL))), "a baseline table that lacks a planned data set stops (S-4a)")
bad <- stored; bad$status[3L] <- "error"; ok(grepl("no stored default record", err_msg(kn_l2s4_task_tables(base, C, pairs, bad, expected = NULL))), "a planned row whose stored default record is not a completed `ok` record stops (S-4a)")
ok(grepl("rows", err_msg(kn_l2s4_task_tables(base, C, pairs, stored, expected = c(identity = 40L, first = 616L, fit = 3960L, planned = 4576L)))), "the counts of 2.2 are asserted (616, 3,960, 4,576 and 40 in the real run): the small fixture stops")
# the manifest
d <- file.path(scratch, "tables6"); dir.create(d); outs <- character(0)
for (nm in c("identity", "first", "fit")) { f <- file.path(d, KL2S4$tables[[nm]]); kn_run2_write_tsv(T[[nm]], f); outs <- c(outs, f) }
inp <- file.path(d, "in.tsv"); writeLines("a", inp); man <- kn_l2s4_manifest(outs, inp, "BUILD", "GATE")
ok(identical(man$role, c("output", "output", "output", "input", "build", "gate")) && all(man$file[1:3] == file.path("tables", KL2S4$tables)) && man$sha256[1L] == digest::digest(file = outs[1L], algo = "sha256") && man$sha256[5L] == "BUILD" && man$sha256[6L] == "GATE", "the manifest: an output row per table (file tables/<name>, its sha256), input rows, the build hash and the gate file's sha256")
}

# ---- fixtures for the checks ------------------------------------------------------------------------------------------------------------------------------------------------------------------------
mk_rec <- function(id = "d1__fit__karst__oracle__default", ds = "d1", status = "ok", conv = 0L, node = "n1", hashes = c(library_hash = "L", method_hash = "M", runner_hash = "R", code_hash = "C"), seed_key = NULL, seed = NULL) {
  key <- if (is.null(seed_key)) sprintf("fit|%s|karst|default", ds) else seed_key
  r <- list(fit_id = id, status = status, convergence = conv, map = data.frame(k = c("2.2", "3.2"), mean = c(0.1, 0.2), stringsAsFactors = FALSE), domain = c("2.2", "3.2"), prediction = data.frame(karyotype = c("2.2", "3.2"), fitness = c(0, 0.1), sd = 0.01),
            minobs = 10L, seed = if (is.null(seed)) kn_run2_seed(key) else seed, seed_key = key, seconds = 10, peak_memory = 100, memory_tier = "4G", node = node,
            extra = list(as_alfak_seed = 7L, rng = list(seed = 7L), build_sha256 = "B", l2d = list(reference = "2.2", build_sha256 = "B", seconds_post = 1, seconds_checks = 0, structure_ok = TRUE)))
  r[names(hashes)] <- as.list(hashes); r
}
mk_run <- function(rec, status = "ok") { x <- c(status = status, stats::setNames(unlist(rec[c("library_hash", "method_hash", "runner_hash", "code_hash")]), paste0("cmp:", c("library_hash", "method_hash", "runner_hash", "code_hash")))); data.frame(item = names(x), value = unname(x), stringsAsFactors = FALSE) }

if (7L %in% sections) {
cat("== 7. the stored table, carry-over, identity, failed share and timing (4.1 to 4.5, 11) ==\n")
fr <- mk_frame(4L, 8L); P <- kn_l2s4_planned(fr)
rows <- lapply(seq_len(nrow(P)), function(i) { r <- mk_rec(P$stored_fit_id[i], P$dataset_id[i]); kn_l2sc_stored_row(P[i, ], r, mk_run(r), 1e5) })
st <- do.call(rbind, rows)
ok(all(c("fit_id", "stored_fit_id", "dataset_id", "group", "rate_id", "arm", "library_hash", "method_hash", "runner_hash", "code_hash", "status", "convergence", "seconds", "peak_memory", "memory_tier", "node", "seed", "seed_key", "record_bytes", "run_record_equal") %in% names(st)) && all(st$run_record_equal), "the stored table has the columns of 4.1; run_record_equal is TRUE when the four hashes equal the run record's cmp: items")
s3ids <- P$stored_fit_id[1:4]; chk <- kn_l2sc_stored_check(st, s3ids); ok(all(chk$pass), "pass: one value of each hash, run_record_equal everywhere, every seed_key and seed as the key says, the stage-3 stored records found")
st2 <- st; st2$runner_hash[5L] <- "R2"; c2 <- kn_l2sc_stored_check(st2, s3ids); ok(!c2$pass[c2$check == "one value of runner_hash"] && all(c2$pass[c2$check == "one value of library_hash"]), "a second value of a hash on one row fails that check")
ht <- kn_l2sc_hash_table(st2); ok(sum(ht$n_rows[ht$field == "runner_hash"]) == nrow(st) && nrow(ht[ht$field == "runner_hash", ]) == 2L, "the hash table lists each distinct value with its number of rows")
r5 <- mk_rec(P$stored_fit_id[5L], P$dataset_id[5L], hashes = c(library_hash = "L", method_hash = "M", runner_hash = "R", code_hash = "C")); run5 <- mk_run(r5); run5$value[run5$item == "cmp:code_hash"] <- "OTHER"
st3 <- st; st3[5L, ] <- kn_l2sc_stored_row(P[5L, ], r5, run5, 1e5); ok(isFALSE(st3$run_record_equal[5L]) && !kn_l2sc_stored_check(st3, s3ids)$pass[kn_l2sc_stored_check(st3, s3ids)$check == "run_record_equal is TRUE for every row"], "a run record whose code hash differs from the record's: run_record_equal FALSE, the check fails")
st4 <- st; st4$seed[2L] <- st4$seed[2L] + 1L; ok(!kn_l2sc_stored_check(st4, s3ids)$pass[grepl("seed_key", kn_l2sc_stored_check(st4, s3ids)$check)], "a seed that is not the key's seed fails")
ok(!all(kn_l2sc_stored_check(st, c(s3ids, "absent__fit__karst__oracle__default"))$pass), "a stage-3 stored record that is not among the rows fails the check (the 30 must be found)")
st5 <- kn_l2sc_stored_row(P[1L, ], NULL, NULL); ok(is.na(st5$status) && !all(kn_l2sc_stored_check(rbind(st[-1L, ], st5), s3ids)$pass), "a planned row with no stored record or no completed run record fails")
# carry-over (4.4)
a <- mk_rec(); b <- a
r0 <- kn_l2sc_carry_rows(a, b, "kA", "kA"); ok(nrow(r0) == 13L && all(r0$identical) && all(r0$pass) && all(r0$field == KL2SC$carry_fields), "carry-over: 13 fields (the ten of the identity, reference and the two build hashes), all identical")
b2 <- a; b2$map$mean[2L] <- b2$map$mean[2L] + 1e-9; b2$prediction$fitness[2L] <- b2$prediction$fitness[2L] + 1e-9
r1 <- kn_l2sc_carry_rows(b2, a, "kA", "kB"); ok(all(r1$pass) && !r1$identical[r1$field == "map"] && grepl("within 1e-8", r1$rule[r1$field == "map"]) && r1$max_abs_diff[r1$field == "map"] <= 1e-8, "another known kind of node: a difference of 1e-9 in map and prediction is listed and passes")
b3 <- a; b3$map$mean[2L] <- b3$map$mean[2L] + 1e-7; r2 <- kn_l2sc_carry_rows(b3, a, "kA", "kB"); ok(!r2$pass[r2$field == "map"] && all(r2$pass[r2$field != "map"]), "another known kind: 1e-7 is more than 1e-8 and fails")
r3 <- kn_l2sc_carry_rows(b2, a, "kA", "kA"); ok(!r3$pass[r3$field == "map"] && grepl("same kind", r3$rule[r3$field == "map"]), "the same known kind: any difference fails (identical is required)")
r4 <- kn_l2sc_carry_rows(b2, a, NA_character_, "kB"); ok(!r4$pass[r4$field == "map"] && grepl("unknown", r4$rule[r4$field == "map"]), "a node of unknown kind: a difference fails (the tight reading)")
b4 <- a; b4$map$k[1L] <- "9.9"; r5 <- kn_l2sc_carry_rows(b4, a, "kA", "kB"); ok(!r5$pass[r5$field == "map"], "another kind but a different label (a non-numeric value): fails even though the numbers agree")
b5 <- a; b5$status <- "error"; b5$convergence <- 1L; r6 <- kn_l2sc_carry_rows(b5, a, "kA", "kB"); ok(!r6$pass[r6$field == "status"] && !r6$pass[r6$field == "convergence"], "status and convergence must be identical whatever the node")
b6 <- a; b6$seed <- b6$seed + 1L; b6$extra$l2d$reference <- "3.2"; b6$extra$build_sha256 <- "B2"; r7 <- kn_l2sc_carry_rows(b6, a, "kA", "kA"); ok(!r7$pass[r7$field == "seed"] && !r7$pass[r7$field == "reference"] && !r7$pass[r7$field == "build_sha256"] && r7$pass[r7$field == "l2d_build_sha256"], "seed, reference and the build hashes must be identical")
kinds <- data.frame(node = c("n1", "n2", "n3"), kind = c("kA", "kA", "unknown"), stringsAsFactors = FALSE)
ok(identical(kn_l2sc_kind("n1", kinds), "kA") && is.na(kn_l2sc_kind("n3", kinds)) && is.na(kn_l2sc_kind("zz", kinds)) && is.na(kn_l2sc_kind("n1", NULL)), "node kinds: a node that Slurm no longer knows, or one that is not listed, is unknown")
# identity rows (the same function as stage 3's)
ir <- kn_l2d_identity_rows(a, a); ok(nrow(ir) == 10L && all(ir$identical), "identity: the function of stage 3 (kn_l2d_identity_rows) gives the ten fields")
sh <- file.path(scratch, "sub.sh"); writeLines(c("#!/bin/bash", "sbatch --parsable --cpus-per-task=1 x"), sh); ok(kn_l2sc_cores(sh) == 1L && is.na(kn_l2sc_cores(file.path(scratch, "none.sh"))), "the stored array's cores per task are read from its submit script (code)")
# failed share (4.5)
Pf <- kn_l2s4_planned(mk_frame(6L, 8L)); Pf$table <- ifelse(seq_len(nrow(Pf)) %% 3L == 0L, "first", "fit"); Pf$file_state <- "ok"
Pf$file_state[1:3] <- c("error", "failed_final", "started"); fsh <- kn_l2sc_failed_share(Pf)
tot <- fsh[fsh$scope == "all" & fsh$arm == "all", ]
ok(tot$n_planned == nrow(Pf) && tot$n_error == 1L && tot$n_failed_final == 1L && tot$n_not_complete == 1L && abs(tot$share_failed - 2 / nrow(Pf)) < 1e-12 && !tot$above_5pct, "the share of failed fits = (recorded errors + final failures) / planned; not-complete rows are counted apart")
Pf$file_state[seq_len(ceiling(0.06 * nrow(Pf)))] <- "error"; fsh2 <- kn_l2sc_failed_share(Pf); ok(fsh2$above_5pct[fsh2$scope == "all" & fsh2$arm == "all"] && any(fsh2$scope == "first") && all(c("group_set", "arm", "rate_set") %in% names(fsh2)), "above 0.05 the flag is set; rows per scope (first, all), group set, arm and rate set")
root <- file.path(scratch, "fits_state"); for (i in 1:3) { id <- sprintf("x%d__fit__karst__oracle__L2d-U2", i); f <- kn_run2_out_file(root, list(kind = "fit", method = "karst", rate_id = "lit1", row_id = id)); dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE); if (i < 3L) { kn_run2_atomic_rds(list(status = "ok"), f); kn_run2_write_tsv(kn_run2_info(status = if (i == 1L) "ok" else "error"), paste0(f, ".run.tsv")) } }
Pg <- data.frame(fit_id = sprintf("x%d__fit__karst__oracle__L2d-U2", 1:4), rate_id = "lit1", stringsAsFactors = FALSE)
stt <- kn_l2sc_states(Pg, root, failed_final_ids = c("x4__fit__karst__oracle__L2d-U2", "x1__fit__karst__oracle__L2d-U2")); ok(identical(stt, c("ok", "error", "absent", "failed_final")), "file states: ok, error, absent; a listed final failure is failed_final only when the row is neither ok nor error")
fd <- file.path(scratch, "failed"); dir.create(fd); wtab(data.frame(row_id = c("a", "b", "c"), final = c(TRUE, FALSE, TRUE)), file.path(fd, "tasks_l2d_s4_fit__20261220__rows.tsv")); wtab(data.frame(row_id = "z", final = TRUE), file.path(fd, "other__rows.tsv"))
ok(identical(sort(kn_l2sc_failed_ids(fd)), c("a", "c")), "the final failures are the rows listed with final TRUE in the __rows.tsv files of job missing")
# timing (11)
tm_rows <- lapply(1:24, function(i) kn_l2sc_timing_row(data.frame(fit_id = paste0("f", i), group = "iso", rate_id = "lit1", arm = "oracle", table = "first", stringsAsFactors = FALSE), mk_rec(paste0("f", i)), data.frame(seconds = 8, peak_memory = 120), 2e5, kinds))
tm <- do.call(rbind, tm_rows); ok(all(abs(tm$t_fit - 9) < 1e-12) && all(abs(tm$ratio - 9 / 8) < 1e-12) && all(tm$node_kind == "kA") && abs(tm$peak_ratio[1L] - 100 / 120) < 1e-12, "T_fit = seconds - seconds_post - seconds_checks (10 - 1 - 0); ratio against the stored seconds; peak memory ratio; node kind")
cells <- kn_l2sc_timing_cells(tm); ok(nrow(cells) == 1L && cells$n_timed == 24L && abs(cells$median_ratio - 9 / 8) < 1e-12 && cells$max_record_bytes == 2e5, "timing cells: timed rows, median ratio, median post-fit seconds, largest peak ratio, record sizes")
main <- data.frame(fit_id = paste0("m", 1:6), group = c("iso", "iso", "iso", "chr", "chr", "chr"), rate_id = "lit1", arm = "oracle", stored_seconds = c(10, 20, 30, 10, 20, 30), stringsAsFactors = FALSE)
est <- kn_l2sc_estimate_main(main, tm, cells); ok(all(est$rows$basis[1:3] == "cell") && all(est$rows$basis[4:6] == "pooled") && abs(est$rows$est_seconds[1L] - (10 * 9 / 8 + 1)) < 1e-12 && abs(est$total_cpu_h - sum(main$stored_seconds * 9 / 8 + 1) / 3600) < 1e-12 && length(est$cells_pooled) == 1L,
   "the estimate of the main array: stored seconds x r + p; a cell with at least 10 timed rows uses its own medians, a cell with fewer uses the pooled medians (named in the output)")
}

if (8L %in% sections) {
cat("== 8. the reading rule, words, rows and sign words (6) ==\n")
w <- kn_l2d_word; r <- kn_l2d_row
ok(w(1.0501, 1.01, 1.1, 10, 0.05) == "cost" && w(1.05, 1.01, 1.1, 10, 0.05) != "cost" && w(0.94, 0.9, 0.99, 10, 0.05) == "help" && w(1, 0.95, 1.05, 10, 0.05) == "none" && w(1, 0.98, 1.02, 10, 0.02) == "none" && w(1, 0.99, 1.01, 4, 0.05) == "open", "the words of 6.1 (unchanged from stage 3): cost, help, none, open; tolerances 0.05 and 0.02; fewer than five bases is open")
rr <- function(...) r("U2", ...)
ok(rr(0.05, 12, 12, 300, "none", "none")$row == "none" && rr(0.0501, 12, 12, 300, "none", "none")$row == "fail" && rr(0, 12, 12, 300, "cost", "none")$row == "cost" && rr(0, 12, 12, 300, "none", "help")$row == "help" && rr(0, 12, 12, 300, "cost", "help")$row == "mixed", "rows: fail above 0.05 of the cell's planned fits (0.05 itself is not fail), cost, help, mixed")
ok(rr(0, 9, 12, 300, "cost", "cost")$row == "open" && rr(0, 9, 12, 300, "cost", "cost")$open_kind == "counts" && rr(0, 12, 12, 199, "cost", "cost")$open_kind == "counts" && rr(0, 12, 12, 200, "cost", "cost")$row == "cost" && rr(0, 12, 9, 300, "cost", "cost")$row == "open", "row `open` (counts): fewer than 10 bases for Cu or Ci, or fewer than 200 one-sided units; 10 bases and 200 units are enough")
ok(rr(0.2, 3, 3, 10, "cost", "help")$row == "fail" && rr(0, 12, 12, 300, "open", "none")$row == "open" && rr(0, 12, 12, 300, "open", "none")$open_kind == "other" && grepl("Stage 4 does not fix the cost of U2 within the tolerance", rr(0, 12, 12, 300, "open", "none")$sentence, fixed = TRUE), "fail is tested before the counts; the last row is `open` (other) with the stage-4 sentence (5.1 change 10)")
# S-3's ruling in force, and the strict reading
cases <- list(c("none", "none", "none", "none"), c("none", "open", "none", "open"), c("none", "cost", "cost", "cost"), c("none", "help", "help", "help"), c("open", "none", "open", "open"), c("open", "open", "open", "open"),
              c("cost", "none", "cost", "cost"), c("cost", "open", "cost", "cost"), c("help", "none", "help", "help"), c("help", "open", "help", "help"), c("cost", "help", "mixed", "mixed"), c("help", "cost", "mixed", "mixed"))
for (cs in cases) ok(rr(0, 12, 12, 300, cs[1L], cs[2L], 1.004, 0.985, 1.031)$row == cs[3L] && rr(0, 12, 12, 300, cs[1L], cs[2L], 1.004, 0.985, 1.031, rule = "strict")$row == cs[4L], sprintf("(Cu %s, Ci %s): row %s in force, %s strict", cs[1L], cs[2L], cs[3L], cs[4L]))
ok(grepl("1.004 [0.985, 1.031]", rr(0, 12, 12, 300, "none", "open", 1.004, 0.985, 1.031)$sentence, fixed = TRUE) && !grepl("1.004", rr(0, 12, 12, 300, "none", "none", 1.004, 0.985, 1.031)$sentence, fixed = TRUE), "in force with Ci open the sentence gives Ci's median and interval; with Ci none it does not")
nr <- rr(0, 12, 12, 300, "none", "none", n_not_complete = 2L); ok(nr$row == "not_readable" && grepl("2 planned fit", nr$sentence) && rr(0.2, 12, 12, 300, "cost", "none", n_not_complete = 1L)$row == "not_readable", "order 0: a planned fit that is neither complete nor classified makes the cell `not_readable`, before `fail`; no sentence of a row is issued")
# the rows table over the 13 readings
mk_cell <- function(gs, arm, rs, split = "none", level = "all", cu = c(1, 0.98, 1.03), ci = c(1, 0.95, 1.06), nb = 23L, nu = 5000L) data.frame(group_set = gs, arm = arm, rate_set = rs, unit_set = "pair", split_by = split, level = level, form = "U2", measure = c("Cu", "Ci"),
                                                                                                                                    median = c(cu[1L], ci[1L]), lo = c(cu[2L], ci[2L]), hi = c(cu[3L], ci[3L]), n_base = nb, n_units = nu, stringsAsFactors = FALSE)
RD <- KSC$readings; cellall <- do.call(rbind, lapply(seq_len(nrow(RD)), function(i) mk_cell(RD$group_set[i], RD$arm[i], RD$rate_set[i], RD$split_by[i], RD$level[i])))
# the planned fits: four fits (two in the pilot) in each of the 5 groups x (oracle at lit1, lit2, lit3; default at lit1, lit2, lit3; both at r1)
fits_t <- do.call(rbind, lapply(KL2S4$groups, function(g) do.call(rbind, lapply(KSC$arm_rates[-c(1L, 5L)], function(ar) do.call(rbind, lapply(ar$rates, function(r)
  data.frame(fit_id = sprintf("%s_%s_%s_%d", g, ar$arm, r, 1:4), form = "U2", variant = "L2d-U2", group = g, arm = ar$arm, rate_id = r, in_pilot = c(TRUE, TRUE, FALSE, FALSE), file_state = "ok", stringsAsFactors = FALSE)))))))
rt <- kn_l2d_rows_table(cellall, fits_t)
ok(nrow(rt) == 26L && setequal(rt$reading, c("main", "default_arm", "r1", "bg-G", "bg-MG", "iso", "chr", "ctx", "lit1", "lit2", "lit3", "pilot_out", "pilot_in")) && sum(rt$main) == 1L && rt$rule[rt$main] == "in force" && rt$reading[rt$main] == "main", "13 readings, each in force and strict (26 rows); only `main` in force is the row of the stage")
want <- c(main = 36L, default_arm = 36L, r1 = 12L, `bg-G` = 12L, `bg-MG` = 12L, iso = 12L, chr = 12L, ctx = 12L, lit1 = 12L, lit2 = 12L, lit3 = 12L, pilot_out = 18L, pilot_in = 18L)
ok(identical(rt$n_planned[rt$rule == "in force"], unname(want[rt$reading[rt$rule == "in force"]])), "the planned fits of a reading are those of its cell: main 36, r1 12, one group 12, one rate 12, the pilot split 18 each")
ok(all(rt$word_Cu == "none") && all(rt$word_Ci == "open") && all(rt$row[rt$rule == "in force"] == "none") && all(rt$row[rt$rule == "strict"] == "open"), "Cu none and Ci open: row none in force and row open strict, for every reading")
fits_na <- fits_t; fits_na$file_state[fits_na$fit_id == "iso_oracle_lit2_1"] <- "absent"
rt2 <- kn_l2d_rows_table(cellall, fits_na); nr2 <- rt2$reading[rt2$rule == "in force" & rt2$row == "not_readable"]
ok(setequal(nr2, c("main", "iso", "lit2", "pilot_in")), "an absent planned fit makes `not_readable` exactly the readings that hold it (main, iso, lit2, and the pilot split it is in)")
fits_ff <- fits_na; fits_ff$file_state[fits_ff$file_state == "absent"] <- "failed_final"; rt3 <- kn_l2d_rows_table(cellall, fits_ff); ok(rt3$n_failed_final[rt3$reading == "iso" & rt3$rule == "in force"] == 1L && !any(rt3$row == "not_readable"), "a classified final failure is counted and the cell is read again")
fits_f <- fits_t; fits_f$file_state[fits_f$fit_id %in% c("iso_oracle_lit1_1", "iso_oracle_lit1_2")] <- "error"; rt4 <- kn_l2d_rows_table(cellall, fits_f)
ok(rt4$row[rt4$reading == "main" & rt4$rule == "in force"] == "fail" && abs(rt4$share_failed[rt4$reading == "main"][1L] - 2 / 36) < 1e-12 && rt4$row[rt4$reading == "default_arm" & rt4$rule == "in force"] == "none", "recorded errors count in row fail: 2 of 36 = 0.0556 > 0.05 in the main cell; the default arm is not touched")
Ut <- data.frame(form = rep(c("U0", "U2"), each = 10L), arm = "oracle", group = "iso", rate_id = "lit1", has_value = TRUE, in_pair = c(rep(TRUE, 8L), FALSE, FALSE, rep(TRUE, 10L)), in_pilot = TRUE, stringsAsFactors = FALSE)
rt5 <- kn_l2d_rows_table(cellall, fits_t, Ut); ok(abs(rt5$pair_loss_share[rt5$reading == "iso"][1L] - 0.2) < 1e-12 && rt5$pair_loss_above_5pct[rt5$reading == "iso"][1L] && all(rt5$row == rt$row), "pair_loss_share: among the units with a value under U0 the share without one under U2 (0.2 here); it is read beside the row and changes none")
# the words table and the near-bound flag
wt <- kn_l2d_words_table(rbind(cellall[cellall$reading == "x", ], mk_cell("pool3", "oracle", "lit1-3", cu = c(1, 0.951, 1.049)), mk_cell("pool3", "oracle", "lit1-3", split = "pilot", level = "in", cu = c(1.0, 0.9, 1.2))))
ok(all(c("ratio", "scale", "word", "end_near_bound", "t") %in% names(wt)) && wt$word[wt$ratio == "Cu"][1L] == "none" && wt$end_near_bound[wt$ratio == "Cu"][1L] && !wt$end_near_bound[wt$ratio == "Cu"][2L], "the words table: ratio, raw or net, the word and the flag for an interval end within 0.005 of a bound")
# sign words (6.5)
sw <- kn_l2d_sign_word
ok(sw(1.02, 1.01, 1.03, 10, 1) == "higher" && sw(0.9, 0.85, 0.99, 10, 1) == "lower" && sw(1, 0.9, 1.1, 10, 1) == "no difference shown" && sw(0.01, 0.001, 0.02, 10, 0) == "higher" && sw(-0.01, -0.02, -0.001, 10, 0) == "lower" && sw(0, -1, 1, 4, 0) == "too little to tell" && sw(NA, NA, NA, 10, 0) == "too little to tell", "sign words: about 1 for R_d, about 0 for the differences; fewer than five bases or no interval: too little to tell")
ok(kn_l2d_sign_better("R_d1") == "lower" && kn_l2d_sign_better("r_large_all") == "higher" && kn_l2d_sign_better("det_auc") == "higher" && kn_l2d_sign_better("spearman_d2") == "higher" && kn_l2d_sign_better("r_small") == "lower" && kn_l2d_sign_better("rmse_d0") == "lower" && kn_l2d_sign_better("coverage95_d1") == "near 0.95", "better_is: higher for r_large_*, det_auc, spearman_d; lower for r_small, rmse_d, R_d; near 0.95 for coverage95_d")
dcell <- do.call(rbind, lapply(c("D:r_small", "D:rmse_d1", "R_d0", "D:n_edges"), function(me) data.frame(group_set = "pool3", arm = "oracle", rate_set = "lit1-3", unit_set = "datasets", split_by = "none", level = "all", form = "U2", measure = me, n_base = 12L, median = if (me == "R_d0") 1.02 else 0.01, lo = if (me == "R_d0") 1.01 else 0.001, hi = if (me == "R_d0") 1.04 else 0.02, stringsAsFactors = FALSE)))
sg <- kn_l2d_sign_table(dcell); ok(nrow(sg) == 3L && all(sg$reading == "main") && sg$word[sg$score == "R_d0"] == "higher" && sg$about[sg$score == "R_d0"] == 1 && sg$word[sg$score == "r_small"] == "higher" && sg$better_is[sg$score == "rmse_d1"] == "lower" && !("n_edges" %in% sg$score), "the sign table: R_d and the named scores in the cells of the readings (no other score), with the better direction")
}

if (9L %in% sections) {
cat("== 9. R_d: pooled ratio, the guard of 5.4 (O1), the base rule ==\n")
# a made-up truth of 27 three-chromosome karyotypes, distances 0 to 2; two predictions, one without a value at some karyotypes
labs <- as.vector(outer(outer(1:3, 1:3, paste, sep = "."), 1:3, paste, sep = ".")); set.seed(5L)
d_of <- c(rep(0L, 6L), rep(1L, 9L), rep(2L, length(labs) - 15L)); nodes <- data.frame(karyotype = labs, distance = d_of, count_t0 = c(rep(40, 6L), rep(2, length(labs) - 6L)), count_t1 = c(rep(60, 6L), rep(3, length(labs) - 6L)), in_benchmark = TRUE,
                                                                                         rate = stats::rnorm(length(labs), 0.5, 0.05), stringsAsFactors = FALSE)
pa <- data.frame(karyotype = labs, fitness = nodes$rate + stats::rnorm(length(labs), 0, 0.03), sd = 0.02, stringsAsFactors = FALSE); pb <- pa[-c(8L, 12L, 20L, 25L), ]; pb$fitness <- pb$fitness + 0.01
wa <- km_whole_landscape(nodes, pa); wb <- km_whole_landscape(nodes, pb)
ok(identical(wa$n_nodes, wb$n_nodes) && all(wa$n_nodes > 0L), "5.4 (i): n_nodes_d is the same under two predictions, one of them without a value at four karyotypes")
w0 <- km_reference_weights(nodes); tr <- nodes$rate - sum(w0 * nodes$rate)
sse <- function(p) { m <- match(nodes$karyotype, p$karyotype); fit <- p$fitness[m]; avail <- is.finite(fit); pr <- fit - sum((w0 * fit)[w0 > 0]); pr[!avail] <- 0; vapply(0:2, function(d) sum((pr[nodes$distance == d] - tr[nodes$distance == d])^2), 0) }
rel <- function(x, y) abs(x - y) / max(abs(y), 1e-300)
ok(all(mapply(rel, wa$n_nodes * wa$rmse^2, sse(pa)) < 1e-12) && all(mapply(rel, wb$n_nodes * wb$rmse^2, sse(pb)) < 1e-12), "5.4 (ii): n_nodes_d x rmse_d^2 equals the sum of squared centred errors computed here from the truth, the prediction and km_reference_weights(), to 1e-12 relative, also with a missing prediction scored 0")
# the pooled ratio over data sets, R_d datasets and the base rule
mk_ds <- function(id, base, f, n, r, st = "ok") data.frame(dataset_id = id, base_id = base, arm = "oracle", form = f, status = st, truth_valid = TRUE, group = "iso", rate_id = "lit1", n_nodes_d0 = n[1L], n_nodes_d1 = n[2L], n_nodes_d2 = n[3L], rmse_d0 = r[1L], rmse_d1 = r[2L], rmse_d2 = r[3L], stringsAsFactors = FALSE)
dsx <- do.call(rbind, lapply(1:6, function(i) rbind(mk_ds(paste0("q", i), "b1", "U0", c(10, 30, 40), c(0.1, 0.2, 0.3)), mk_ds(paste0("q", i), "b1", "U2", c(10, 30, 40), c(0.11, 0.2, 0.27)))))
rd <- kn_l2d_rd_datasets(dsx); b <- kn_l2d_rd_bases(rd$base_id[rd$d == 0L], rd$dataset_id[rd$d == 0L], rd$n[rd$d == 0L], rd$s2[rd$d == 0L], rd$s0[rd$d == 0L])
ok(nrow(b) == 1L && abs(b$value - sqrt(sum(10 * 0.11^2 * 6) / sum(10 * 0.1^2 * 6))) < 1e-12 && b$n_datasets == 6L && b$n_sides == 60L, "R_d of a base = sqrt(sum n_nodes x rmse(U2)^2 / sum n_nodes x rmse(U0)^2) over the data sets of the base (a ratio of pooled sums, not a mean of ratios)")
ok(abs(kn_l2d_rd_bases(rd$base_id[rd$d == 2L], rd$dataset_id[rd$d == 2L], rd$n[rd$d == 2L], rd$s2[rd$d == 2L], rd$s0[rd$d == 2L])$value - 0.9) < 1e-12, "R_d2 below 1 when U2's error is smaller")
ok(is.null(kn_l2d_rd_bases(rd$base_id[rd$d == 0L][1:2], rd$dataset_id[rd$d == 0L][1:2], rd$n[rd$d == 0L][1:2], rd$s2[rd$d == 0L][1:2], rd$s0[rd$d == 0L][1:2])) && is.null(kn_l2d_rd_bases(rep("b", 6L), paste0("q", 1:6), rep(3, 6L), rep(0.1, 6L), rep(0.1, 6L))) &&
     is.null(kn_l2d_rd_bases(rep("b", 6L), paste0("q", 1:6), rep(10, 6L), rep(0.1, 6L), rep(0, 6L))), "the base rule: at least 3 data sets, at least 20 karyotypes in all (6 x 3 = 18 is too few) and a positive denominator")
dsy <- dsx; dsy$n_nodes_d1[dsy$form == "U2" & dsy$dataset_id == "q3"] <- 29; ok(grepl("S-4c", err_msg(kn_l2d_rd_datasets(dsy))) && grepl("n_nodes_d1", err_msg(kn_l2d_rd_datasets(dsy))), "n_nodes_d differs between the two forms on a data set: a defect stop (S-4c)")
dsz <- dsx; dsz$status[dsz$form == "U2" & dsz$dataset_id == "q2"] <- "error"; dsz$rmse_d0[dsz$form == "U0" & dsz$dataset_id == "q4"] <- NA_real_; rz <- kn_l2d_rd_datasets(dsz)
ok(!rz$in_pool[rz$dataset_id == "q2" & rz$d == 0L] && !rz$in_pool[rz$dataset_id == "q4" & rz$d == 0L] && rz$in_pool[rz$dataset_id == "q4" & rz$d == 1L] && sum(rz$in_pool[rz$d == 0L]) == 4L, "a data set is in the pool when truth is valid, both fits are ok and rmse_d is finite under both forms (per d)")
meta <- data.frame(dataset_id = paste0("q", 1:6), in_pilot = rep(c(TRUE, FALSE), 3L), generator = rep(c("abm_alfak", "abm_karst"), each = 3L), stringsAsFactors = FALSE)
dsx$base_id <- rep(c("b1", "b2"), each = 6L); dt <- kn_l2d_d_tables(dsx, meta)
ok(is.null(dt$pairs) == FALSE && any(dt$cell$measure == "R_d0") && any(dt$cell$measure == "D:rmse_d0") && any(dt$cell$measure == "G:rmse_d0") && all(dt$cell$unit_set == "datasets") && !("split" %in% names(dt$cell)), "package D tables: pairs, cells for the differences (D:), the rmse gains (G:) and R_d, no column named split")
ok(any(dt$cell$split_by == "pilot" & dt$cell$group_set == "pool3") && any(dt$cell$split_by == "generator") && !any(dt$cell$split_by != "none" & !(dt$cell$group_set %in% c("pool3", "all5"))), "splits (pilot, generator) are computed for the group sets pool3 and all5 only")
cl <- dt$cell[dt$cell$measure == "R_d0" & dt$cell$group_set == "pool3" & dt$cell$split_by == "none" & dt$cell$arm == "oracle" & dt$cell$rate_set == "lit1-3", ]
ok(nrow(cl) == 1L && cl$n_base == 2L && cl$status == "insufficient" && is.na(cl$median), "a cell with fewer than five bases has no median and no interval")
}

if (10L %in% sections) {
cat("== 10. the protocol hash check at the start of a scoring job (12) ==\n")
sd <- file.path(scratch, "proto_study"); unlink(sd, recursive = TRUE); dir.create(file.path(sd, "R"), recursive = TRUE); fs <- c("R/a.R", "R/b.R"); for (f in fs) writeLines(f, file.path(sd, f))
h <- vapply(fs, function(f) digest::digest(file = file.path(sd, f), algo = "sha256"), ""); pf <- file.path(sd, "protocol_sha256.txt")
writeLines(c("free text line", paste0(h, "  ", fs), "label l2d_s4_x"), pf); ok(isTRUE(kn_l2d_protocol_check(pf, sd, fs)), "every sourced file listed with today's sha256: passes (free text lines are ignored)")
writeLines("changed", file.path(sd, "R/b.R")); ok(grepl("differs", err_msg(kn_l2d_protocol_check(pf, sd, fs))) && grepl("R/b.R", err_msg(kn_l2d_protocol_check(pf, sd, fs))), "a sourced file that changed: the standing stop `a hash that differs`")
writeLines(fs[2L], file.path(sd, "R/b.R")); writeLines(paste0(h[1L], "  ", fs[1L]), pf); ok(grepl("not listed", err_msg(kn_l2d_protocol_check(pf, sd, fs))), "a sourced file that is not listed in the protocol file: stop")
ok(grepl("does not exist", err_msg(kn_l2d_protocol_check(file.path(sd, "nope.txt"), sd, fs))), "no protocol file: stop")
ok(all(c("R/kn_l1e_lib_Ver3.R", "R/kn_l2d_lib_Ver3.R", "R/kn_measures.R", "R/kn_run2_lib.R", "R/kn_split_guard.R", "R/kn_d4_score_lib.R", "R/kn_d4_table_lib.R", "R/kn_d4b_score_lib.R", "R/kn_l2d_s4_score_Ver2.R") %in% KSC_SOURCED), "the scorer's list of sourced files holds O-L1e's file through stage 1's library and every file the scorer sources")
}

# ---- the synthetic layout of sections 11 and 13 ----------------------------------------------------------------------------------------------------------------------------------------
lab <- "l2d_s4_20261219"; B0 <- "BUILD0"
lab_of <- function(m) paste(m, collapse = ".")
toy_truth <- function(seed) {
  set.seed(seed); p <- 6L
  maj <- rbind(rep(2, p), c(3, rep(2, p - 1L)), c(2, 3, rep(2, p - 2L))); nb <- list()
  for (i in 1:3) for (cc in 1:p) for (d in c(-1, 1)) { x <- maj[i, ]; x[cc] <- x[cc] + d; nb[[length(nb) + 1L]] <- x }
  nb <- do.call(rbind, nb); nb <- nb[!duplicated(apply(nb, 1L, lab_of)), , drop = FALSE]; nb <- nb[!(apply(nb, 1L, lab_of) %in% apply(maj, 1L, lab_of)), , drop = FALSE]
  K <- rbind(maj, nb); labs <- apply(K, 1L, lab_of)
  c0 <- c(800, 500, 300, stats::rpois(nrow(nb), 0.12)); c1 <- c(700, 600, 350, stats::rpois(nrow(nb), 0.12))
  nodes <- data.frame(karyotype = labs, count_t0 = c0, count_t1 = c1, rate = 1 + stats::rnorm(length(labs), 0, 0.02), multiplier = 1, in_benchmark = TRUE, stringsAsFactors = FALSE)
  list(nodes = nodes, summary = list(theta = 0.03), domain = labs)
}
# The layout: stage 1's tables (group iso: 6 bases x 6 data sets at lit1, 6 bases x 3 data sets at r1), stage 2's truth objects and stored default records, stage 3's lists, stage 4's new records.
build_layout <- function(name, absent = character(0), bad_structure = character(0), bad_seed = character(0), bad_build = character(0)) {
  root <- file.path(scratch, name); unlink(root, recursive = TRUE); s1 <- file.path(root, "s1"); run2 <- file.path(root, "run2"); l2dr <- file.path(root, lab); tabs <- file.path(l2dr, "tables"); s3d <- file.path(root, "s3")
  for (d in c(file.path(s1, "iso"), tabs, s3d)) dir.create(d, recursive = TRUE)
  put <- function(rec, root_, rate, id) { f <- kn_run2_out_file(root_, list(kind = "fit", method = "karst", rate_id = rate, row_id = id)); kn_run2_atomic_rds(rec, f)
    cmp <- if (is.null(rec$method_hash)) NULL else kn_run2_info(`cmp:library_hash` = rec$library_hash, `cmp:method_hash` = rec$method_hash, `cmp:runner_hash` = rec$runner_hash, `cmp:code_hash` = rec$code_hash)
    kn_run2_write_tsv(rbind(kn_run2_info(status = rec$status), cmp), paste0(f, ".run.tsv")) }
  rows <- list(); s1u <- list(); sel <- list(); s3fits <- list()
  ds_list <- c(unlist(lapply(1:6, function(b) sprintf("l%02d_%d", b, 1:6))), unlist(lapply(1:6, function(b) sprintf("r%02d_%d", b, 1:3))))
  for (id in ds_list) {
    b <- as.integer(substr(id, 2L, 3L)); i <- as.integer(substr(id, 5L, 5L)); r1 <- substr(id, 1L, 1L) == "r"; rate <- if (r1) "r1" else "lit1"; arms <- if (r1) "both" else c("oracle", "default")
    tr <- toy_truth(100L * b + i + (if (r1) 7L else 0L)); dom <- tr$domain; lab_all <- tr$nodes$karyotype
    F <- lapply(c(U0 = 0.01, U2 = 0.012), function(sd) stats::setNames(tr$nodes$rate + stats::rnorm(length(lab_all), 0, sd), lab_all))
    maj <- l2d_majors(dom, 3L, tr$nodes); sk <- l2d_skeleton(tr, dom, maj, list(oracle = F$U0, default = F$U0), 11)
    row <- data.frame(dataset_id = id, split = "development", base_id = sprintf("b%02d", b + (if (r1) 10L else 0L)), group = "iso", background = "G", rate_id = rate, generator = if (i %% 2L == 0L) "abm_karst" else "abm_alfak", dt = 11,
                      condition_id = "MD-G0p8-iso-x2", kept = TRUE, n_major = 3L, major_check = "equal", n_units = nrow(sk$units), stringsAsFactors = FALSE)
    rows[[length(rows) + 1L]] <- row
    tf <- kd4_truth_file(run2, list(rate_id = rate, dataset_id = id)); kn_run2_atomic_rds(list(truth = tr), tf); kn_run2_write_tsv(kn_run2_info(status = "ok"), paste0(tf, ".run.tsv"))
    key0 <- sprintf("fit|%s|karst|default", id)
    mk <- function(Fv, fid, structure_ok = TRUE, seed = NULL, build = B0) list(status = "ok", message = "", prediction_on = "nodes", prediction = data.frame(karyotype = names(Fv), fitness = unname(Fv), sd = 0.01, stringsAsFactors = FALSE), domain = dom, beta_given = 5e-5, fit_id = fid,
         convergence = 0L, seed = if (is.null(seed)) kn_run2_seed(key0) else seed, seed_key = key0, seconds = 5, peak_memory = 50, memory_tier = "4G", node = "n1", library_hash = "h", method_hash = "M", runner_hash = "R", code_hash = "C",
         extra = list(n_domain = length(dom), as_alfak_seed = 1L, patch_sha256 = "p", build_sha256 = build, l2d = list(reference = "2.2.2.2.2.2", structure_ok = structure_ok, post_error = NA, objective = 1, scale_trend = 0.01, scale_residual = 0.02, outer_gradient_max = 1e-6,
                                                                                                                          seconds_post = 1, seconds_checks = 0, centre = sk$centre, stored_fit_id = "x")))
    for (a in arms) {
      sid <- kn_run2_fit_id(id, "karst", a, "default"); nid <- kn_run2_fit_id(id, "karst", a, "L2d-U2")
      put(mk(F$U0, sid), run2, rate, sid)
      if (!(nid %in% absent)) put(mk(F$U2, nid, structure_ok = !(nid %in% bad_structure), seed = if (nid %in% bad_seed) 99L else NULL, build = if (nid %in% bad_build) "OTHER" else B0), l2dr, rate, nid)
      u0 <- kn_l2d_arm_table(sk, row, a, list(U0 = F$U0, U2 = F$U2), list(U0 = 5e-5, U2 = 5e-5), list(U0 = "a", U2 = "b"), list(U2 = "2.2.2.2.2.2"), dom, lab_all, 0.03)
      u0 <- u0[u0$form == "U0", c("major", "chrom", "err_A0", "err_A1")]; s1u[[length(s1u) + 1L]] <- data.frame(dataset_id = id, split = "development", arm = a, u0, stringsAsFactors = FALSE)
      if (i <= 2L && b <= 2L && !r1) s3fits[[length(s3fits) + 1L]] <- data.frame(fit_id = nid, dataset_id = id, arm = a, variant = "L2d-U2", stringsAsFactors = FALSE)
    }
    if (b <= 2L && !r1 && i <= 3L) sel[[length(sel) + 1L]] <- data.frame(stratum = "avg_core", dataset_id = id, arms = "oracle,default", stringsAsFactors = FALSE)
  }
  utils::write.table(do.call(rbind, rows), file.path(s1, "iso", "l2d_datasets.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
  con <- gzfile(file.path(s1, "iso", "l2d_units.tsv.gz"), "w"); utils::write.table(do.call(rbind, s1u), con, sep = "\t", quote = FALSE, row.names = FALSE); close(con)
  sel[[length(sel) + 1L]] <- data.frame(stratum = "check", dataset_id = c("l01_1", "l01_2"), arms = "oracle,default", stringsAsFactors = FALSE)
  wtab(do.call(rbind, sel), file.path(s3d, "l2d_s3_select.tsv")); wtab(do.call(rbind, s3fits), file.path(s3d, "l2d_s3_fits.tsv"))
  # the identity set: one lit1 data set in both arms and one r1 data set (arm both); their L2d-U0 records are the stored ones renamed
  wtab(data.frame(part = c("bg", "r1"), group = "iso", rate_id = c("lit1", "r1"), dataset_id = c("l03_1", "r01_1"), arms = c("oracle,default", "both"), stringsAsFactors = FALSE), file.path(tabs, "l2d_s4_identity_set.tsv"))
  for (pr in list(c("l03_1", "lit1", "oracle"), c("l03_1", "lit1", "default"), c("r01_1", "r1", "both"))) {
    sid <- kn_run2_fit_id(pr[1L], "karst", pr[3L], "default"); rec <- readRDS(kn_run2_out_file(run2, list(kind = "fit", method = "karst", rate_id = pr[2L], row_id = sid))); nid <- kn_run2_fit_id(pr[1L], "karst", pr[3L], "L2d-U0")
    rec$fit_id <- nid; rec$extra$build_sha256 <- B0; put(rec, l2dr, pr[2L], nid)
  }
  hs <- vapply(KSC_SOURCED, function(f) digest::digest(file = file.path(study, f), algo = "sha256"), ""); writeLines(c("protocol hash file of the synthetic layout", paste0(hs, "  ", KSC_SOURCED)), file.path(l2dr, "protocol_sha256.txt"))
  list(root = root, s1 = s1, run2 = run2, l2d = l2dr, tabs = tabs, s3 = s3d)
}
run_job <- function(L, mode, extra = character(0), out = L$tabs) tryCatch({ if (mode == "summary" && !("--of" %in% extra)) extra <- c(extra, "--of", "1"); st <- kn_l2d_score_main(c(mode, "--s1-dir", L$s1, "--run2-root", L$run2, "--l2d-root", L$l2d, "--s3-dir", L$s3, "--out", out, "--build-sha256", B0, extra)); list(msg = "ok", status = st) }, error = function(e) list(msg = conditionMessage(e), status = NA))

if (11L %in% sections) {
cat("== 11. the units and summary jobs end to end on a synthetic layout ==\n")
suppressMessages(invisible(utils::capture.output(L <- build_layout("integ"))))
quiet_job <- function(...) { out <- NULL; res <- NULL; out <- utils::capture.output(res <- run_job(...)); res$out <- out; res }
r1 <- quiet_job(L, "units", c("--part", "1", "--of", "1"))
ok(identical(r1$msg, "ok") && file.exists(file.path(L$tabs, "parts", "units_001.tsv.gz")) && file.exists(file.path(L$tabs, "parts", "fits_001.tsv.gz")), "units job: runs end to end on a synthetic layout (54 data sets, two arms at lit1 and arm both at r1)")
U <- utils::read.delim(gzfile(file.path(L$tabs, "parts", "units_001.tsv.gz")), stringsAsFactors = FALSE); fp <- utils::read.delim(gzfile(file.path(L$tabs, "parts", "fits_001.tsv.gz")), stringsAsFactors = FALSE)
ok(setequal(unique(U$form), c("U0", "U2")) && setequal(unique(U$arm), c("oracle", "default", "both")) && all(c("in_pair", "pair_reason", "in_pilot", "generator") %in% names(U)) && !("in_common" %in% names(U)) && !("split" %in% names(U)) && !any(grepl("^in_(avg|evt|bkg|check)", names(U))), "the units table: forms U0 and U2, arms oracle, default and both, the pair set and the reason columns, no common set, no stratum flag, no column named split")
u2 <- fp[fp$variant == "L2d-U2", ]
ok(nrow(u2) == 36L * 2L + 18L && all(u2$table %in% c("first", "fit")) && sum(u2$carry %in% c(TRUE, "TRUE")) == 8L && all(u2$table[u2$carry %in% c(TRUE, "TRUE")] == "first") && all(u2$purpose[u2$table == "first"] == "L2d-s4-first") && all(u2$purpose[u2$table == "fit"] == "L2d-s4-fit") && any(u2$in_identity_set %in% c(TRUE, "TRUE")), "the fits table: a row per planned U2 fit (90), carry-over rows (stage 3's 8) and the identity-set pairs in the first table, the purposes of stage 4")
uid <- fp[fp$variant == "L2d-U0", ]; ok(nrow(uid) == 3L && all(uid$table == "identity") && all(uid$purpose == "L2d-s4-identity") && all(uid$file_state == "ok"), "three identity fits (one data set in two arms, one at r1) are listed with table identity")
ok(all(u2$seed_equal_stored %in% c(TRUE, "TRUE")) && all(u2$structure_ok %in% c(TRUE, "TRUE")) && all(u2$beta_equal_stored %in% c(TRUE, "TRUE")) && all(!is.na(u2$stored_scale_curvature) | TRUE), "seeds, beta and the structure check of every new record equal the stored ones")
r2 <- quiet_job(L, "summary", c("--s3-dir", L$s3)); S <- L$tabs
ok(identical(r2$msg, "ok") && file.exists(file.path(S, "l2d_s4_rows.tsv")) && file.exists(file.path(S, "l2d_s4_cell.tsv")) && file.exists(file.path(S, "l2d_s4_checks.txt")) && file.exists(file.path(S, "l2d_s4_units.tsv.gz")) && file.exists(file.path(S, "l2d_s4_fits.tsv")), "summary job: writes the tables of 5.6 (rows, cells, units, fits, checks)")
for (f in c("l2d_s4_rows.tsv", "l2d_s4_cell.tsv", "l2d_s4_base.tsv.gz", "l2d_s4_words.tsv", "l2d_s4_fits.tsv", "l2d_s4_health.tsv", "l2d_s4_counts.tsv")) { x <- utils::read.delim(if (grepl("gz$", f)) gzfile(file.path(S, f)) else file.path(S, f), stringsAsFactors = FALSE, nrows = 3L); ok(!("split" %in% names(x)), sprintf("%s has no column named split", f)) }
rw <- utils::read.delim(file.path(S, "l2d_s4_rows.tsv"), stringsAsFactors = FALSE); cl <- utils::read.delim(file.path(S, "l2d_s4_cell.tsv"), stringsAsFactors = FALSE)
ok(nrow(rw) == 26L && rw$n_planned[rw$reading == "main" & rw$rule == "in force"] == 36L && rw$n_planned[rw$reading == "default_arm" & rw$rule == "in force"] == 36L && rw$n_planned[rw$reading == "r1" & rw$rule == "in force"] == 18L && all(rw$n_not_complete == 0L), "the rows table: 26 rows; main reads the 36 oracle fits, default_arm the 36 default fits, r1 the 18 fits of arm both; none is incomplete")
mc <- cl[cl$group_set == "pool3" & cl$arm == "oracle" & cl$rate_set == "lit1-3" & cl$unit_set == "pair" & cl$split_by == "none" & cl$measure == "Cu", ]
ok(nrow(mc) == 1L && mc$n_base == 6L && is.finite(mc$median) && is.finite(mc$pooled) && mc$n_units > 0L && grepl("^d1\\|table\\|l2d_s4\\|cell\\|pool3\\|oracle\\|lit1-3\\|pair\\|none\\|all\\|U2\\|Cu$", mc$key), "the main cell Cu has six bases, a median, a pooled ratio and the key of 5.1 change 8 (d1|table|l2d_s4|cell|<group set>|<arm>|<rate set>|<unit set>|<split>|<level>|U2|<measure>)")
ok(any(cl$arm == "both" & cl$rate_set == "r1") && any(cl$split_by == "pilot" & cl$group_set == "pool3") && any(cl$split_by == "generator") && any(cl$split_by == "evt_mark") && any(cl$split_by == "reference") && any(cl$split_by == "x_bin") && !any(cl$split_by != "none" & !(cl$group_set %in% c("pool3", "all5"))) && any(cl$unit_set == "pair_lev"), "cells exist for r1 (arm both), the splits pilot, generator, evt_mark, reference and x_bin for pool3 and all5 only, and Cu on pair_lev")
ok(any(grepl("^ratio_raw", cl$measure)) && any(cl$form == "U0" & grepl("^low_A0", cl$measure)) && any(cl$measure == "Ci_n") && any(cl$measure == "E_F_u"), "M4 and M5 cells per form on the pair set, Ci net and the parts of Cu are written")
Ue <- utils::read.delim(gzfile(file.path(S, "l2d_s4_units.tsv.gz")), stringsAsFactors = FALSE)
for (cn in c("has_value", "in_pair", "gain_obs", "loss_obs", "gain_info", "loss_info", "gain_is_major", "loss_is_major", "is_founder", "evt_unit", "in_pilot")) Ue[[cn]] <- Ue[[cn]] %in% c(TRUE, "TRUE")
Ue$is_form_ref <- ifelse(is.na(Ue$is_form_ref), NA, Ue$is_form_ref %in% c(TRUE, "TRUE"))
os <- Ue$class_p %in% c("gain_only", "loss_only"); Ue$marked_side[os] <- c("informed", "both")[1L + (seq_len(sum(os)) %% 3L == 0L)]; Ue$evt_unit <- os
Se <- kn_l2d_s4_summarise(Ue); ev <- Se$evt
ok(!is.null(ev) && all(c("mark", "at_reference", "rule", "scale", "word", "low_U0_only", "low_form_only", "low_both", "low_neither", "share_U0", "share_form") %in% names(ev)) && setequal(unique(ev$mark), c("all", "informed", "both")) && setequal(unique(ev$at_reference), c("all", "yes")) && setequal(unique(ev$scale), c("raw", "net")) && setequal(unique(ev$rule), c("20 units, 3 data sets", "10 units")),
   "Tao's point (units given an event mark): cells for the mark (all, informed, both), the units at U2's reference, both base rules and both scales, with the four pooled counts")
e1 <- ev[ev$group_set == "pool3" & ev$arm == "oracle" & ev$rate_set == "lit1-3" & ev$mark == "all" & ev$at_reference == "all" & ev$scale == "raw" & ev$rule == "10 units", ]
ok(nrow(e1) == 1L && e1$low_U0_only + e1$low_form_only + e1$low_both + e1$low_neither == e1$n_units_all && abs(e1$share_U0 - (e1$low_U0_only + e1$low_both) / e1$n_units_all) < 1e-12 && abs(e1$share_form - (e1$low_form_only + e1$low_both) / e1$n_units_all) < 1e-12, "the four pooled counts add up to the units and give the two pooled shares")
ct <- utils::read.delim(file.path(S, "l2d_s4_counts.tsv"), stringsAsFactors = FALSE); ok(all(ct$value[ct$item == "units_not_in_pair"] == 0L) || !any(ct$item == "units_not_in_pair"), "no unit leaves the pair set when every record is complete")
chk <- readLines(file.path(S, "l2d_s4_checks.txt")); ok(any(grepl("U0 against stage 1: .* 0 failed", chk)) && any(grepl("scorer against stage 3: not run", chk)), "the checks file: U0 against stage 1 passed; the scorer-against-stage-3 check says it was not run when stage 3's base table is not given (a reservation, never a pass)")
# the summary does not depend on the number of parts
SB <- file.path(L$root, "tables_b"); dir.create(SB); for (k in 1:3) invisible(quiet_job(L, "units", c("--part", as.character(k), "--of", "3"), out = SB)); file.copy(file.path(L$tabs, "l2d_s4_identity_set.tsv"), SB)
r3 <- quiet_job(L, "summary", c("--s3-dir", L$s3, "--of", "3"), out = SB)
rd <- function(d, f) utils::read.delim(if (grepl("gz$", f)) gzfile(file.path(d, f)) else file.path(d, f), stringsAsFactors = FALSE)
ok(identical(r3$msg, "ok") && length(list.files(file.path(SB, "parts"), pattern = "^units_")) == 3L && isTRUE(all.equal(rd(S, "l2d_s4_cell.tsv"), rd(SB, "l2d_s4_cell.tsv"))) && isTRUE(all.equal(rd(S, "l2d_s4_rows.tsv"), rd(SB, "l2d_s4_rows.tsv"))) && isTRUE(all.equal(rd(S, "l2d_s4_words.tsv"), rd(SB, "l2d_s4_words.tsv"))) && isTRUE(all.equal(rd(S, "l2d_s4_health.tsv"), rd(SB, "l2d_s4_health.tsv"))) && isTRUE(all.equal(rd(S, "l2d_s4_counts.tsv"), rd(SB, "l2d_s4_counts.tsv"))), "the summary of three parts equals the summary of one part (the parts are a split of the work only)")
# a planned fit without a record: pair_reason, row not_readable, exit 1; classified as a final failure: read again
miss_id <- kn_run2_fit_id("l01_3", "karst", "oracle", "L2d-U2"); L2 <- NULL; invisible(utils::capture.output(L2 <- build_layout("integ_absent", absent = miss_id)))
invisible(quiet_job(L2, "units", c("--part", "1", "--of", "1"))); r4 <- quiet_job(L2, "summary", c("--s3-dir", L2$s3)); rw2 <- rd(L2$tabs, "l2d_s4_rows.tsv"); ct2 <- rd(L2$tabs, "l2d_s4_counts.tsv")
ok(r4$status == 1L && rw2$row[rw2$reading == "main" & rw2$rule == "in force"] == "not_readable" && rw2$n_not_complete[rw2$reading == "main" & rw2$rule == "in force"] == 1L && rw2$row[rw2$reading == "default_arm" & rw2$rule == "in force"] != "not_readable" && any(ct2$item == "units_not_in_pair" & ct2$level == "u2_record_missing" & ct2$value > 0L), "an absent U2 record: its units leave the pair set (reason u2_record_missing), the readings that hold the fit are not_readable and the summary exits 1")
fd <- file.path(L2$root, "failed"); dir.create(fd); wtab(data.frame(task = 1L, row_id = miss_id, kind = "fit", file_state = "absent", last_job = "1", last_state = "FAILED", tier = "1000G", class = "failed_oom_top", final = TRUE, next_tier = NA), file.path(fd, "tasks_l2d_s4_fit__20261220__rows.tsv"))
r5 <- quiet_job(L2, "summary", c("--s3-dir", L2$s3, "--failed-dir", fd)); rw3 <- rd(L2$tabs, "l2d_s4_rows.tsv")
ok(r5$status == 0L && rw3$n_failed_final[rw3$reading == "main" & rw3$rule == "in force"] == 1L && rw3$row[rw3$reading == "main" & rw3$rule == "in force"] != "not_readable" && abs(rw3$share_failed[rw3$reading == "main" & rw3$rule == "in force"] - 1 / 36) < 1e-12, "the same fit listed as a final failure by job missing: counted (1 of 36), the cell is read again, exit 0")
# the stops of the units job
for (cs in list(list("structure", bad_structure = kn_run2_fit_id("l02_2", "karst", "oracle", "L2d-U2"), pat = "failed the structure check"), list("seed", bad_seed = kn_run2_fit_id("l02_2", "karst", "default", "L2d-U2"), pat = "another seed"),
                list("build", bad_build = kn_run2_fit_id("r02_1", "karst", "both", "L2d-U2"), pat = "another build_sha256"))) {
  args_l <- c(list("integ_stop"), cs[names(cs) %in% c("bad_structure", "bad_seed", "bad_build")]); Lb <- NULL; invisible(utils::capture.output(Lb <- do.call(build_layout, args_l)))
  rb <- quiet_job(Lb, "units", c("--part", "1", "--of", "1")); ok(grepl(cs$pat, rb$msg) && file.exists(file.path(Lb$tabs, "parts", "units_001.tsv.gz")), sprintf("a new record with %s stops the units job (after its part is written)", cs[[1L]]))
}
bad_root <- list(root = L$root, s1 = L$s1, run2 = L$run2, l2d = file.path(L$root, "l2d_s3_20261218"), tabs = L$tabs, s3 = L$s3)
ok(grepl("not a stage-4 label", run_job(bad_root, "units", c("--part", "1", "--of", "1"))$msg), "the scorer refuses a stage-3 label folder")
Sys.setenv(KN_SUPERSEDE = "1"); ok(grepl("KN_SUPERSEDE", run_job(L, "units", c("--part", "1", "--of", "1"))$msg), "the scorer refuses KN_SUPERSEDE"); Sys.unsetenv("KN_SUPERSEDE")
pf <- file.path(L$l2d, "protocol_sha256.txt"); pk <- readLines(pf); writeLines(sub("^[0-9a-f]{64}(  R/kn_measures.R)$", paste0(strrep("0", 64L), "\\1"), pk), pf)
ok(grepl("a hash that differs", run_job(L, "units", c("--part", "1", "--of", "1"))$msg) && grepl("a hash that differs", run_job(L, "summary", c("--s3-dir", L$s3))$msg), "a sourced file whose sha256 is not the protocol file's: units and summary stop at their start (the standing stop)")
file.remove(pf); ok(grepl("does not exist", run_job(L, "units", c("--part", "1", "--of", "1"))$msg), "no protocol hash file: the scoring job stops"); writeLines(pk, pf)
# the scorer check against stage 3's numbers: a base is judged only when every carry-over prediction is identical
cu <- kn_l2d_s4_cu_ci_bases(U[U$arm == "oracle" & U$rate_id == "lit1", ] |> transform(in_pilot = in_pilot %in% c(TRUE, "TRUE"), gain_obs = gain_obs %in% c(TRUE, "TRUE"), loss_obs = loss_obs %in% c(TRUE, "TRUE"), in_pair = in_pair %in% c(TRUE, "TRUE"), evt_unit = evt_unit %in% c(TRUE, "TRUE")))
s3b <- do.call(rbind, lapply(c("Cu", "Ci", "Cu_n", "Ci_n"), function(me) { x <- cu[[me]]; if (is.null(x)) NULL else data.frame(stratum_set = "avg", arm = "oracle", unit_set = "pair", split_by = "none", form = "U2", measure = me, base_id = x$base_id, value = x$value, stringsAsFactors = FALSE) }))
Uo <- U; Uo$in_pair <- Uo$in_pair %in% c(TRUE, "TRUE"); Uo$gain_obs <- Uo$gain_obs %in% c(TRUE, "TRUE"); Uo$loss_obs <- Uo$loss_obs %in% c(TRUE, "TRUE"); Uo$evt_unit <- Uo$evt_unit %in% c(TRUE, "TRUE")
all_ids <- unique(Uo$dataset_id[Uo$arm == "oracle" & Uo$rate_id == "lit1"])
c0 <- kn_l2d_s4_check_vs_s3(Uo, s3b, all_ids, all_ids)
ok(c0$ran && c0$pass && sum(c0$table$judged) > 0L, "the scorer check against stage 3: on the same numbers every judged base agrees within 1e-10 and has the same bases")
s3c <- s3b; s3c$value[2L] <- s3c$value[2L] + 1e-6; c1 <- kn_l2d_s4_check_vs_s3(Uo, s3c, all_ids, all_ids); ok(c1$ran && !c1$pass, "a difference of 1e-6 in one judged base fails it")
c2 <- kn_l2d_s4_check_vs_s3(Uo, s3c, all_ids, character(0)); ok(!c2$ran && !c2$pass, "no judged base (no carry-over prediction identical): the check did not run, which is a reservation and never a pass")
c3 <- kn_l2d_s4_check_vs_s3(Uo, s3b[-1L, ], all_ids, all_ids); ok(c3$ran && !c3$pass, "a base that has a value in one table and not in the other fails it")
}

if (13L %in% sections) {
cat("== 13. the task and check jobs end to end: frame, identity set, tasks, stored, identity, carry, timing, health ==\n")
L <- NULL; invisible(utils::capture.output(L <- build_layout("integ13")))
kn_dev_rows_orig <- kn_dev_rows; kn_split_guard_start_orig <- kn_split_guard_start
kn_dev_rows <- function(t) t[t$split == "development", , drop = FALSE]
kn_split_guard_start <- function(table = NULL, tables_dir = NULL) { if (is.null(table)) return(invisible(NULL)); if (is.character(table)) table <- utils::read.delim(table, stringsAsFactors = FALSE, quote = "", comment.char = ""); kn_dev_rows(table) }
dsrows <- utils::read.delim(file.path(L$s1, "iso", "l2d_datasets.tsv"), stringsAsFactors = FALSE)
dsb <- data.frame(dataset_id = dsrows$dataset_id, population_id = paste0("p_", dsrows$dataset_id), base_seed = dsrows$base_id, condition_id = dsrows$condition_id, set = "main", rate_id = dsrows$rate_id, generator = dsrows$generator, design_id = "two_tp", split = "development",
                  cutoff_day = 20, n_tp = 2L, beta_own = unname(c(lit1 = 0.00011, r1 = 5e-5)[dsrows$rate_id]), stringsAsFactors = FALSE)
base_f <- file.path(L$root, "baseline.tsv"); kn_run2_write_tsv(kn_run2_table_fit_baseline(dsb), base_f)
qrun <- function(expr) { v <- NULL; o <- utils::capture.output(v <- tryCatch(expr, error = function(e) structure(conditionMessage(e), class = "err"))); list(v = v, out = o) }
KL2S4_keep <- KL2S4
KL2S4$expected <- c(kept = 54L, g_iso = 54L, g_chr = 0L, g_ctx = 0L, `g_bg-G` = 0L, `g_bg-MG` = 0L, r_lit1 = 36L, r_lit2 = 0L, r_lit3 = 0L, r_r1 = 18L, planned_u2 = 90L, carry = 8L, carry_oracle = 4L, carry_default = 4L, in_pilot = 6L, main_datasets = 36L, main_bases = 6L, bg_lit_datasets = 0L, pool3_r1 = 18L, bg_r1 = 0L)
KL2S4$expected_rows <- c(identity = 3L, first = 11L, fit = 79L, planned = 90L)
a_frame <- qrun(kn_l2s4_main(c("frame", "--l2d-root", L$l2d, "--s1-dir", L$s1, "--s3-dir", L$s3)))
ok(identical(a_frame$v, 0L) && file.exists(file.path(L$tabs, "l2d_s4_frame_counts.tsv")) && all(utils::read.delim(file.path(L$tabs, "l2d_s4_frame_totals.tsv"))$match), "frame job: the counts of the fixture match, the frame counts table is written, exit 0")
KL2S4$expected[["main_bases"]] <- 7L; a_f2 <- qrun(kn_l2s4_main(c("frame", "--l2d-root", L$l2d, "--s1-dir", L$s1, "--s3-dir", L$s3)))
ok(identical(a_f2$v, 1L) && any(grepl("STOP S-4a", a_f2$out)) && any(grepl("main_bases", a_f2$out)), "frame job: a total that differs from the expected one exits 1 (stop S-4a) and names it"); KL2S4$expected[["main_bases"]] <- 6L
a_bad <- qrun(kn_l2s4_main(c("frame", "--l2d-root", file.path(L$root, "l2d_s3_20261218"), "--s1-dir", L$s1, "--s3-dir", L$s3)))
ok(inherits(a_bad$v, "err") && grepl("not a stage-4 label", a_bad$v), "the task job refuses a stage-3 results folder")
# stored
a_st <- qrun(kn_l2sc_main(c("stored", "--l2d-root", L$l2d, "--run2-root", L$run2, "--s1-dir", L$s1, "--s3-dir", L$s3)))
st <- utils::read.delim(file.path(L$tabs, "l2d_s4_stored.tsv"), stringsAsFactors = FALSE)
ok(identical(a_st$v, 0L) && nrow(st) == 90L && all(st$status == "ok") && all(st$run_record_equal) && file.exists(file.path(L$tabs, "l2d_s4_stored_hashes.tsv")) && !file.exists(file.path(L$tabs, "l2d_s4_stored_hash_files.tsv")), "stored job: the stored table has the 90 planned rows, one value of each hash, run records equal; exit 0")
# identity set (fewer than 40 can be drawn here: exit 1, the files are written)
dir.create(file.path(L$root, "ids_out")); a_id <- qrun(kn_l2s4_main(c("identity_set", "--l2d-root", L$l2d, "--s1-dir", L$s1, "--s3-dir", L$s3, "--baseline", base_f, "--out", file.path(L$root, "ids_out"), "--stored", file.path(L$tabs, "l2d_s4_stored.tsv"))))
ids <- utils::read.delim(file.path(L$root, "ids_out", "l2d_s4_identity_set.tsv"), stringsAsFactors = FALSE)
ok(identical(a_id$v, 1L) && any(grepl("STOP S-4a", a_id$out)) && nrow(ids) > 0L && !any(ids$dataset_id %in% utils::read.delim(file.path(L$s3, "l2d_s3_select.tsv"))$dataset_id) && all(ids$generator %in% c("abm_karst", "abm_alfak")) && file.exists(file.path(L$root, "ids_out", "l2d_s4_identity_cells.tsv")), "identity_set job: fewer than 40 identity fits can be drawn from the fixture: exit 1 and the table is written; no data set of the pilot is in it; generators come from the baseline table")
# tasks, with a gate in a temporary study folder (the real one is not read)
sd <- mk_study("gate13", const = "B", gate4_label = lab); KL2S4$build_sha256 <- sd$B; Sys.setenv(KN_STUDY = sd$dir)
a_tk <- qrun(kn_l2s4_main(c("tasks", "--l2d-root", L$l2d, "--s1-dir", L$s1, "--s3-dir", L$s3, "--baseline", base_f)))
mf <- utils::read.delim(file.path(L$tabs, "run2_tables_manifest.tsv"), stringsAsFactors = FALSE)
ok(identical(a_tk$v, 0L) && all(file.exists(file.path(L$tabs, KL2S4$tables))) && identical(mf$role[1:3], rep("output", 3L)) && mf$sha256[mf$role == "build"] == sd$B && mf$sha256[mf$role == "gate"] == digest::digest(file = file.path(sd$dir, "log", "gate_l2d_s3_checks.txt"), algo = "sha256") &&
     all(mf$sha256[mf$role == "output"] == vapply(file.path(L$tabs, KL2S4$tables), function(f) digest::digest(file = f, algo = "sha256"), "")), "tasks job: the three tables (3, 11 and 79 rows) and the manifest with the output hashes, the build hash and the gate file's hash; exit 0")
t_first <- utils::read.delim(file.path(L$tabs, "tasks_l2d_s4_first.tsv"), stringsAsFactors = FALSE); t_fit <- utils::read.delim(file.path(L$tabs, "tasks_l2d_s4_fit.tsv"), stringsAsFactors = FALSE); t_id <- utils::read.delim(file.path(L$tabs, "tasks_l2d_s4_identity.tsv"), stringsAsFactors = FALSE)
ok(nrow(t_id) == 3L && nrow(t_first) == 11L && nrow(t_fit) == 79L && all(t_id$purpose == "L2d-s4-identity") && all(t_first$purpose == "L2d-s4-first") && all(t_fit$purpose == "L2d-s4-fit") && all(c("l03_1__fit__karst__oracle__L2d-U2", "l03_1__fit__karst__default__L2d-U2", "r01_1__fit__karst__both__L2d-U2") %in% t_first$row_id), "tasks job: identity 3, first 11 (8 carry-over + 3 identity pairs), fit 79; purposes and ids as in 2.2")
file.rename(file.path(sd$dir, "log", "gate_l2d_s3_checks.txt"), file.path(sd$dir, "log", "gate_off.txt")); a_tk2 <- qrun(kn_l2s4_main(c("tasks", "--l2d-root", L$l2d, "--s1-dir", L$s1, "--s3-dir", L$s3, "--baseline", base_f)))
ok(inherits(a_tk2$v, "err") && grepl("gate does not hold", a_tk2$v), "tasks job: without the gate file no task table is written (stop S-4a)"); file.rename(file.path(sd$dir, "log", "gate_off.txt"), file.path(sd$dir, "log", "gate_l2d_s3_checks.txt"))
Sys.setenv(KN_STUDY = study); KL2S4 <- KL2S4_keep
# identity (4.3)
kf <- file.path(L$root, "kinds.tsv"); wtab(data.frame(node = c("n1", "n2"), kind = c("kA", "kB")), kf); sub_f <- file.path(L$root, "run2_submit.sh"); writeLines("sbatch --cpus-per-task=1 x", sub_f)
a_i <- qrun(kn_l2sc_main(c("identity", "--l2d-root", L$l2d, "--run2-root", L$run2, "--node-kinds", kf, "--stored-submit", sub_f)))
ok(identical(a_i$v, 0L) && nrow(utils::read.delim(file.path(L$tabs, "l2d_s4_chk_identity.tsv"))) == 30L && all(utils::read.delim(file.path(L$tabs, "l2d_s4_chk_identity_nodes.tsv"))$kind_equal), "identity job: 3 fits x 10 fields identical, same kind of node, one core per task, structure check TRUE: exit 0")
wtab(data.frame(node = "n1", kind = "unknown"), kf); a_i2 <- qrun(kn_l2sc_main(c("identity", "--l2d-root", L$l2d, "--run2-root", L$run2, "--node-kinds", kf, "--stored-submit", sub_f)))
ok(identical(a_i2$v, 1L) && any(grepl("STOP S-4a: .* another kind", a_i2$out)), "identity job: a node of unknown kind is a stop (exit 1)")
writeLines("sbatch --cpus-per-task=4 x", sub_f); wtab(data.frame(node = "n1", kind = "kA"), kf); a_i3 <- qrun(kn_l2sc_main(c("identity", "--l2d-root", L$l2d, "--run2-root", L$run2, "--node-kinds", kf, "--stored-submit", sub_f)))
ok(identical(a_i3$v, 1L) && any(grepl("cores per task is 4", a_i3$out)), "identity job: a stored array with another core count than 1 is a stop")
# carry-over (4.4): stage 3's records are copies of the carry-over records
s3root <- file.path(L$root, "s3_root"); cf <- utils::read.delim(file.path(L$s3, "l2d_s3_fits.tsv"), stringsAsFactors = FALSE)
for (i in seq_len(nrow(cf))) { src <- kn_run2_out_file(L$l2d, list(kind = "fit", method = "karst", rate_id = "lit1", row_id = cf$fit_id[i])); dst <- kn_run2_out_file(s3root, list(kind = "fit", method = "karst", rate_id = "lit1", row_id = cf$fit_id[i])); dir.create(dirname(dst), recursive = TRUE, showWarnings = FALSE); file.copy(src, dst); file.copy(paste0(src, ".run.tsv"), paste0(dst, ".run.tsv")) }
a_c <- qrun(kn_l2sc_main(c("carry", "--l2d-root", L$l2d, "--run2-root", L$run2, "--s1-dir", L$s1, "--s3-dir", L$s3, "--s3-root", s3root, "--node-kinds", kf)))
cc <- utils::read.delim(file.path(L$tabs, "l2d_s4_chk_carry.tsv"), stringsAsFactors = FALSE)
ok(identical(a_c$v, 0L) && nrow(cc) == 8L * 13L && all(cc$pass) && all(cc$identical) && all(c("fit_id", "field", "identical", "n_diff", "max_abs_diff", "stored_kind", "new_kind", "rule", "pass") %in% names(cc)) && identical(utils::read.delim(file.path(L$tabs, "l2d_s4_chk_carry_nodes.tsv"))$node, "n1"), "carry-over job: 8 fits x 13 fields identical; the table has the columns of 4.4; the distinct nodes are written for the node-kind query")
f0 <- kn_run2_out_file(s3root, list(kind = "fit", method = "karst", rate_id = "lit1", row_id = cf$fit_id[1L])); r0 <- readRDS(f0); r0$node <- "n2"; r0$prediction$fitness[1L] <- r0$prediction$fitness[1L] + 1e-9; saveRDS(r0, f0)
wtab(data.frame(node = c("n1", "n2"), kind = c("kA", "kB")), kf); a_c2 <- qrun(kn_l2sc_main(c("carry", "--l2d-root", L$l2d, "--run2-root", L$run2, "--s1-dir", L$s1, "--s3-dir", L$s3, "--s3-root", s3root, "--node-kinds", kf))); cc2 <- utils::read.delim(file.path(L$tabs, "l2d_s4_chk_carry.tsv"), stringsAsFactors = FALSE)
ok(identical(a_c2$v, 0L) && all(cc2$pass) && sum(!cc2$identical) == 1L && grepl("within 1e-8", cc2$rule[!cc2$identical]), "carry-over job: the same fit on another known kind of node with a difference of 1e-9 in the prediction is listed and passes")
r0$prediction$fitness[1L] <- r0$prediction$fitness[1L] + 1e-7; saveRDS(r0, f0); a_c3 <- qrun(kn_l2sc_main(c("carry", "--l2d-root", L$l2d, "--run2-root", L$run2, "--s1-dir", L$s1, "--s3-dir", L$s3, "--s3-root", s3root, "--node-kinds", kf)))
ok(identical(a_c3$v, 1L) && any(grepl("STOP S-4a", a_c3$out)), "carry-over job: a difference above 1e-8 on another kind of node is a stop")
# timing (11)
a_t <- qrun(kn_l2sc_main(c("timing", "--l2d-root", L$l2d, "--run2-root", L$run2)))
tm <- utils::read.delim(file.path(L$tabs, "l2d_s4_timing.tsv"), stringsAsFactors = FALSE); em <- utils::read.delim(file.path(L$tabs, "l2d_s4_estimate_main.tsv"), stringsAsFactors = FALSE)
ok(identical(a_t$v, 0L) && nrow(tm) == 90L && nrow(em) == 79L && all(abs(tm$ratio - 0.8) < 1e-12) && file.exists(file.path(L$tabs, "l2d_s4_timing_cells.tsv")) && any(grepl("estimate of the main array: 79 rows", a_t$out)), "timing job: 90 timed fits, the estimate of the 79 main rows, the cells table")
# health (4.5)
a_h <- qrun(kn_l2sc_main(c("health", "--l2d-root", L$l2d, "--run2-root", L$run2))); fs <- utils::read.delim(file.path(L$tabs, "l2d_s4_failed_share.tsv"), stringsAsFactors = FALSE)
ok(identical(a_h$v, 0L) && fs$n_planned[fs$scope == "first" & fs$arm == "all"] == 11L && fs$n_planned[fs$scope == "all" & fs$arm == "all"] == 90L && all(fs$n_ok[fs$arm == "all"] == fs$n_planned[fs$arm == "all"]), "health job: 11 planned in the first table, 90 in all, every fit ok, exit 0")
for (id in t_first$row_id[1:2]) { f <- kn_run2_out_file(L$l2d, list(kind = "fit", method = "karst", rate_id = if (grepl("^r", id)) "r1" else "lit1", row_id = id)); kn_run2_write_tsv(kn_run2_info(status = "error"), paste0(f, ".run.tsv")) }
a_h2 <- qrun(kn_l2sc_main(c("health", "--l2d-root", L$l2d, "--run2-root", L$run2))); fs2 <- utils::read.delim(file.path(L$tabs, "l2d_s4_failed_share.tsv"), stringsAsFactors = FALSE)
ok(identical(a_h2$v, 1L) && any(grepl("STOP S-4a", a_h2$out)) && fs2$n_error[fs2$scope == "first" & fs2$arm == "all"] == 2L && !any(grepl("STOP S-4b", a_h2$out)), "health job: 2 recorded errors in the 11 first-table fits (0.18 > 0.05) is stop S-4a; the share of all 90 (0.022) is below S-4b's bound")
kn_dev_rows <- kn_dev_rows_orig; kn_split_guard_start <- kn_split_guard_start_orig
}

if (14L %in% sections) {
cat("== 14. hpc/l2d_s4_job_submit_Ver2.sh: the job list, --array, and the usage files of job `missing` (dry run, stubbed Slurm) ==\n")
sd <- mk_study("jobsub", const = "B", gate4_label = lab); lab14 <- "l2d_s4_20261219"
dir.create(file.path(sd$dir, "scripts")); writeLines("exit 0", file.path(sd$dir, "scripts", "kn_static_check.sh")); dir.create(file.path(sd$dir, "R")); writeLines("# stub", file.path(sd$dir, "R", "kn_split_guard_check.R"))
cat('kn_rscript() { if [[ "$1" == R/kn_split_guard_check.R ]]; then echo "kn_split_guard_check: scanned $(( $# - 1 )) R file(s); 0 read populations or data sets; 0 call the guard; 0 do not"; fi; }\n', file = file.path(sd$dir, "hpc", "env.sh"), append = TRUE)
bin <- file.path(sd$dir, "bin"); dir.create(bin); writeLines(c("#!/bin/bash", "echo \"$@\" >> \"$(dirname \"$0\")/sacct_args.txt\"", "echo '1111_1|COMPLETED|4G|0:0'", "echo '1111_2|OUT_OF_MEMORY|4G|0:125'", "echo '2222_1|COMPLETED|8G|0:0'"), file.path(bin, "sacct")); Sys.chmod(file.path(bin, "sacct"), "0755")
dir.create(file.path(sd$dir, "log", "L2d_s4"), recursive = TRUE)
tbl <- sprintf("results_hpc/l2d/%s/tables/tasks_l2d_s4_fit.tsv", lab14); other <- sprintf("results_hpc/l2d/%s/tables/tasks_l2d_s4_first.tsv", lab14)
writeLines(c(paste("1111", "2026-12-19T10:00:00", "array", tbl, "0", "1-3", "3", "mem 4G", sep = "\t"), paste("1112", "2026-12-19T10:00:00", "monitor", tbl, "of 1111", sep = "\t"), paste("9999", "2026-12-19T10:01:00", "array", other, "0", "1-2", "2", "mem 4G", sep = "\t"), paste("2222", "2026-12-19T11:00:00", "array", tbl, "4", "5-6", "2", "mem 8G", sep = "\t")), file.path(sd$dir, "log", "L2d_s4", "jobs.tsv"))
env14 <- c(paste0("PATH=", bin, ":", Sys.getenv("PATH")), "HOME=/nonexistent")
js <- function(argv) run_sh(sd$dir, "l2d_s4_job_submit_Ver2.sh", argv, env14)
r <- js(c("--job", "missing", "--label", lab14, "--mem", "4G", "--estimate", "x", "--dry-run", "--", tbl))
ujobs <- list.files(file.path(sd$dir, "results_hpc", "l2d", lab14, "usage"), pattern = "__jobs.txt$", full.names = TRUE); ustate <- list.files(file.path(sd$dir, "results_hpc", "l2d", lab14, "usage"), pattern = "__states.txt$", full.names = TRUE)
ok(r$status == 0L && length(ujobs) == 1L && identical(readLines(ujobs), c("1111\t0\t1", "2222\t4\t2")) && length(ustate) == 1L && length(readLines(ustate)) == 3L && grepl("-j 1111,2222", paste(readLines(file.path(sd$dir, "bin", "sacct_args.txt")), collapse = " "), fixed = TRUE), "job missing: the jobs file lists one line per array of the table (<array job id> TAB <offset> TAB <order>, in the order of jobs.tsv, other tables left out); sacct is asked for those arrays; the states file is written")
ok(grepl("kn2_l2d_s4_missing", r$out) && grepl("usage/tasks_l2d_s4_fit__", r$out), "job missing: the log names the job (kn2_l2d_s4_missing) and passes the usage files as arguments")
r2 <- js(c("--job", "missing", "--label", lab14, "--mem", "4G", "--estimate", "x", "--dry-run", "--", "results_hpc/l2d/l2d_s4_x/tables/tasks_l2d_s4_identity.tsv")); ok(r2$status == 1L && grepl("job missing needs the task table", r2$out), "job missing takes the first or the fit table only")
r3 <- js(c("--job", "units", "--label", lab14, "--mem", "4G", "--estimate", "x", "--dry-run", "--", "--of", "20")); ok(r3$status == 1L && grepl("--array LIST is required", r3$out), "job units needs --array")
r4 <- js(c("--job", "frame", "--label", lab14, "--mem", "4G", "--estimate", "x", "--array", "1-3", "--dry-run", "--")); ok(r4$status == 1L && grepl("only for units", r4$out), "--array is for units only")
r5 <- js(c("--job", "units", "--label", lab14, "--mem", "4G", "--estimate", "x", "--array", "1-20%5", "--dry-run", "--", "--of", "20")); ok(r5$status == 1L && grepl("throttle", r5$out), "a % throttle is refused")
r6 <- js(c("--job", "units", "--label", lab14, "--mem", "4G", "--estimate", "x", "--array", "1-20", "--dry-run", "--", "--of", "20", "--s1-dir", "tables/s1", "--part", "3")); ok(r6$status == 1L && grepl("fixed by the job script", r6$out), "an option the job script fixes (--part) is refused in ARGS")
r7 <- js(c("--job", "units", "--label", lab14, "--mem", "4G", "--estimate", "x", "--array", "1-20", "--dry-run", "--", "--of", "20", "--s1-dir", "tables/s1")); ok(r7$status == 0L && grepl("20 task", r7$out) && grepl("dry run", r7$out), "a units dry run: 20 tasks")
for (j in c("frame", "stored", "identity_set", "tasks", "chk_identity", "chk_carry", "timing", "health", "summary", "recompute")) { rj <- js(c("--job", j, "--label", lab14, "--mem", "4G", "--estimate", "x", "--dry-run", "--", "--s1-dir", "tables/s1")); ok(rj$status == 0L && grepl(sprintf("kn2_l2d_s4_%s", j), rj$out), sprintf("job %s is accepted (dry run) and named kn2_l2d_s4_%s", j, j)) }
}

if (12L %in% sections) {
cat("== 12. the static checks of the new code ==\n")
newf <- c("R/kn_l2d_s4_tasks.R", "R/kn_l2d_s4_checks_Ver2.R", "R/kn_l2d_s4_score_Ver2.R", "hpc/l2d_s4_submit_Ver2.sh", "hpc/l2d_s4_array_task.sh", "hpc/l2d_s4_job_Ver2.sh", "hpc/l2d_s4_job_submit_Ver2.sh")
st <- suppressWarnings(system2("bash", c(file.path(study, "scripts", "kn_static_check.sh"), file.path(study, newf)), stdout = TRUE, stderr = TRUE))
ok(is.null(attr(st, "status")) && any(grepl("clean", st)), sprintf("scripts/kn_static_check.sh: %s", paste(st, collapse = " ")))
gc <- suppressWarnings(system2(file.path(R.home("bin"), "Rscript"), c(file.path(study, "R", "kn_split_guard_check.R"), file.path(study, newf[1:3])), stdout = TRUE, stderr = TRUE))
ok(is.null(attr(gc, "status")) && any(grepl("scanned 3 R file\\(s\\); 3 read populations or data sets; 3 call the guard; 0 do not", gc)), sprintf("R/kn_split_guard_check.R: %s", paste(gc, collapse = " ")))
for (f in newf[1:3]) { x <- rl(f); code <- x[!grepl("^\\s*#", x)]; ok(any(grepl("kn_split_guard_start\\(", code)) && any(grepl("kn_run2_assert_guard\\(\\)", code)), sprintf("%s starts the split guard and asserts it before reading", f)) }
for (f in newf[1:3]) { x <- rl(f); ok(!any(grepl(paste0("/", c("Users", "share", "mnt", "home"), "/", collapse = "|"), x)), sprintf("%s holds no absolute path", f)) }
}

if (15L %in% sections) {
cat("== 15. fix 3: R_d cells by Cu's rule; every D, G and R_d cell reports its data-set count ==\n")
mk_ds <- function(id, base, f, n, r, st = "ok") data.frame(dataset_id = id, base_id = base, arm = "oracle", form = f, status = st, truth_valid = TRUE, group = "iso", rate_id = "lit1", n_nodes_d0 = n[1L], n_nodes_d1 = n[2L], n_nodes_d2 = n[3L], rmse_d0 = r[1L], rmse_d1 = r[2L], rmse_d2 = r[3L], stringsAsFactors = FALSE)
mk_many <- function(n_base, per) { set.seed(3L); do.call(rbind, lapply(seq_len(n_base * per), function(i) { b <- paste0("b", (i - 1L) %/% per + 1L); rbind(mk_ds(paste0("q", i), b, "U0", c(10, 30, 40), c(0.1, 0.2, 0.3)), mk_ds(paste0("q", i), b, "U2", c(10, 30, 40), c(0.1, 0.2, 0.3) * stats::runif(3L, 0.9, 1.2))) })) }
cellof <- function(dt, me, split = "none", level = "all") dt$cell[dt$cell$measure == me & dt$cell$group_set == "pool3" & dt$cell$arm == "oracle" & dt$cell$rate_set == "lit1-3" & dt$cell$split_by == split & dt$cell$level == level, ]
for (nb in c(4L, 5L, 6L, 12L)) {
  ds <- mk_many(nb, 3L); meta <- data.frame(dataset_id = unique(ds$dataset_id), in_pilot = TRUE, generator = "abm_karst", stringsAsFactors = FALSE); dt <- kn_l2d_d_tables(ds, meta)
  rd <- kn_l2d_rd_datasets(ds); r0 <- rd[rd$d == 0L & rd$in_pool, ]; bv <- kn_l2d_rd_bases(r0$base_id, r0$dataset_id, r0$n, r0$s2, r0$s0)
  key <- kn_l2d_cell_key("pool3", "oracle", "lit1-3", "datasets", "none", "all", "U2", "R_d0"); want <- kn_l2d_cell_stat(bv$base_id, bv$value, key); got <- cellof(dt, "R_d0")
  ok(nrow(got) == 1L && got$n_base == nb && identical(got$status, want$status) && isTRUE(all.equal(c(got$median, got$lo, got$hi), c(want$median, want$lo, want$hi))) && got$seed == want$seed && got$key == key && identical(got$n_base_lt10, want$n_base_lt10),
     sprintf("R_d0 with %d bases: the cell is Cu's rule (kn_l2d_cell_stat: median, interval, status, flag, seed of the key)", nb))
  if (nb == 5L) ok(got$lo == min(bv$value) && got$hi == max(bv$value) && got$n_base_lt10, "exactly five bases: the interval is the smallest and the largest base value, and the cell is flagged (fewer than 10 bases)")
  if (nb == 4L) ok(is.na(got$median) && got$status == "insufficient", "four bases: no median and no interval")
  ok(got$n_datasets == 3L * nb && got$n_units == 3L * nb, sprintf("R_d0 with %d bases: the cell reports its %d data sets, not its %d bases", nb, 3L * nb, nb))
}
ds <- mk_many(6L, 3L); meta <- data.frame(dataset_id = unique(ds$dataset_id), in_pilot = rep(c(TRUE, FALSE), length.out = 18L), generator = rep(c("abm_alfak", "abm_karst"), each = 9L), stringsAsFactors = FALSE); dt <- kn_l2d_d_tables(ds, meta)
d1 <- cellof(dt, "D:rmse_d1"); g1 <- cellof(dt, "G:rmse_d1"); rd2 <- cellof(dt, "R_d2")
ok(nrow(d1) == 1L && d1$n_base == 6L && d1$n_datasets == 18L && d1$n_units == 18L && g1$n_datasets == 18L && rd2$n_datasets == 18L, "D:, G: and R_d cells of 6 bases and 18 data sets report 18 data sets (the audit's finding: they reported 6)")
bt <- dt$base[dt$base$measure == "D:rmse_d1" & dt$base$group_set == "pool3" & dt$base$arm == "oracle" & dt$base$rate_set == "lit1-3" & dt$base$split_by == "none", ]
ok(nrow(bt) == 6L && all(bt$n_datasets == 3L) && all(bt$n_units == 3L), "the base table keeps the data sets of each base (3 each)")
P <- kn_l2d_d_tables(ds, meta); km <- km_cell(bt$base_id, bt$value, d1$key)
ok(isTRUE(all.equal(c(d1$median, d1$lo, d1$hi), c(km$median, km$ci_low, km$ci_high))) && d1$seed == km_seed(d1$key), "the median and interval of a D: cell are unchanged (km_cell on the base means)")
dp <- cellof(dt, "D:rmse_d1", "pilot", "in"); dg <- cellof(dt, "D:rmse_d1", "generator", "abm_karst"); ok(dp$n_datasets == 9L && dg$n_datasets == 9L, "a split cell counts the data sets of its split (9 in the pilot, 9 of one generator)")
}

if (16L %in% sections) {
cat("== 16. fix 7: the fit summary needs every part of the units job ==\n")
quiet_job <- function(...) { out <- NULL; res <- NULL; out <- utils::capture.output(res <- run_job(...)); res$out <- out; res }
L <- NULL; invisible(utils::capture.output(L <- build_layout("integ16")))
SB <- file.path(L$root, "tables_c"); dir.create(SB); file.copy(file.path(L$tabs, c("l2d_s4_identity_set.tsv")), SB); file.copy(file.path(L$l2d, "protocol_sha256.txt"), file.path(L$l2d, "protocol_sha256.txt"))
for (k in 1:3) invisible(quiet_job(L, "units", c("--part", as.character(k), "--of", "3"), out = SB))
raw_sum <- function(extra) tryCatch({ o <- utils::capture.output(st <- kn_l2d_score_main(c("summary", "--l2d-root", L$l2d, "--out", SB, extra))); list(msg = "ok", status = st) }, error = function(e) list(msg = conditionMessage(e), status = NA))
rs <- raw_sum(c("--s3-dir", L$s3))
ok(grepl("all 20 parts", rs$msg) && grepl("17 file\\(s\\) are missing|34 file\\(s\\) are missing|missing", rs$msg) && !file.exists(file.path(SB, "l2d_s4_rows.tsv")), "without --of the summary expects the 20 parts of the units job: it stops with a clear message and writes no table")
ok(identical(quiet_job(L, "summary", c("--s3-dir", L$s3, "--of", "3"), out = SB)$msg, "ok") && file.exists(file.path(SB, "l2d_s4_rows.tsv")), "with all 3 parts present (--of 3) it runs")
u2 <- file.path(SB, "parts", "units_002.tsv.gz"); file.rename(u2, paste0(u2, ".off")); unlink(file.path(SB, "l2d_s4_rows.tsv"))
r2 <- quiet_job(L, "summary", c("--s3-dir", L$s3, "--of", "3"), out = SB); ok(grepl("units_002.tsv.gz", r2$msg) && grepl("1 file", r2$msg) && !file.exists(file.path(SB, "l2d_s4_rows.tsv")), "a missing units part stops the summary and names the file")
file.rename(paste0(u2, ".off"), u2); f1 <- file.path(SB, "parts", "fits_001.tsv.gz"); file.rename(f1, paste0(f1, ".off"))
r3 <- quiet_job(L, "summary", c("--s3-dir", L$s3, "--of", "3"), out = SB); ok(grepl("fits_001.tsv.gz", r3$msg), "a missing fits part stops the summary too"); file.rename(paste0(f1, ".off"), f1)
ok(identical(kn_l2d_parts_missing(file.path(SB, "parts"), 3L), character(0)) && length(kn_l2d_parts_missing(file.path(SB, "parts"), 20L)) == 34L, "kn_l2d_parts_missing: none missing of 3, 34 files missing of 20")
# the second way: stage 1 lists a kept data set that no part holds
s1b <- file.path(L$root, "s1_extra"); dir.create(file.path(s1b, "iso"), recursive = TRUE); dsr <- utils::read.delim(file.path(L$s1, "iso", "l2d_datasets.tsv"), stringsAsFactors = FALSE); extra <- dsr[1L, ]; extra$dataset_id <- "zz_lost_1"; wtab(rbind(dsr, extra), file.path(s1b, "iso", "l2d_datasets.tsv"))
r4 <- raw_sum(c("--s3-dir", L$s3, "--of", "3", "--s1-dir", s1b)); ok(grepl("no fit row in the parts", r4$msg) && grepl("zz_lost_1", r4$msg), "with --s1-dir a kept data set of stage 1 that has no fit row in the parts stops the summary")
r5 <- raw_sum(c("--s3-dir", L$s3, "--of", "3", "--s1-dir", L$s1)); ok(identical(r5$msg, "ok"), "with the real frame (all data sets present) it runs")
ok(identical(kn_l2d_frame_missing(data.frame(dataset_id = c("a", "b")), c("a", "b", "c")), "c"), "kn_l2d_frame_missing lists the kept data sets without a fit row")
}

if (17L %in% sections) {
cat("== 17. fix 8: job health with unclassified rows; remarks 11 and 14 ==\n")
L <- NULL; invisible(utils::capture.output(L <- build_layout("integ17")))
dsrows <- utils::read.delim(file.path(L$s1, "iso", "l2d_datasets.tsv"), stringsAsFactors = FALSE)
dsb <- data.frame(dataset_id = dsrows$dataset_id, population_id = paste0("p_", dsrows$dataset_id), base_seed = dsrows$base_id, condition_id = dsrows$condition_id, set = "main", rate_id = dsrows$rate_id, generator = dsrows$generator, design_id = "two_tp", split = "development", cutoff_day = 20, n_tp = 2L, beta_own = unname(c(lit1 = 0.00011, r1 = 5e-5)[dsrows$rate_id]), stringsAsFactors = FALSE)
base_f <- file.path(L$root, "baseline.tsv"); kn_run2_write_tsv(kn_run2_table_fit_baseline(dsb), base_f)
kn_split_guard_start_orig <- kn_split_guard_start; kn_split_guard_start <- function(table = NULL, tables_dir = NULL) { if (is.null(table)) return(invisible(NULL)); if (is.character(table)) table <- utils::read.delim(table, stringsAsFactors = FALSE, quote = "", comment.char = ""); kn_dev_rows(table) }
qrun <- function(expr) { v <- NULL; o <- utils::capture.output(v <- tryCatch(expr, error = function(e) structure(conditionMessage(e), class = "err"))); list(v = v, out = o) }
KL2S4_keep <- KL2S4; sd <- mk_study("gate17", const = "B", gate4_label = lab); KL2S4$build_sha256 <- sd$B; Sys.setenv(KN_STUDY = sd$dir)
KL2S4$expected <- c(kept = 54L, g_iso = 54L, g_chr = 0L, g_ctx = 0L, `g_bg-G` = 0L, `g_bg-MG` = 0L, r_lit1 = 36L, r_lit2 = 0L, r_lit3 = 0L, r_r1 = 18L, planned_u2 = 90L, carry = 8L, carry_oracle = 4L, carry_default = 4L, in_pilot = 6L, main_datasets = 36L, main_bases = 6L, bg_lit_datasets = 0L, pool3_r1 = 18L, bg_r1 = 0L)
KL2S4$expected_rows <- c(identity = 3L, first = 11L, fit = 79L, planned = 90L)
invisible(qrun(kn_l2sc_main(c("stored", "--l2d-root", L$l2d, "--run2-root", L$run2, "--s1-dir", L$s1, "--s3-dir", L$s3)))); a_tk <- qrun(kn_l2s4_main(c("tasks", "--l2d-root", L$l2d, "--s1-dir", L$s1, "--s3-dir", L$s3, "--baseline", base_f)))
Sys.setenv(KN_STUDY = study); KL2S4 <- KL2S4_keep
ok(identical(a_tk$v, 0L), "(the task tables of the layout are made)")
h0 <- qrun(kn_l2sc_main(c("health", "--l2d-root", L$l2d, "--run2-root", L$run2))); ok(identical(h0$v, 0L) && !any(grepl("NOT READABLE", h0$out)), "every planned fit complete: health exits 0")
t_fit <- utils::read.delim(file.path(L$tabs, "tasks_l2d_s4_fit.tsv"), stringsAsFactors = FALSE); t_first <- utils::read.delim(file.path(L$tabs, "tasks_l2d_s4_first.tsv"), stringsAsFactors = FALSE)
rec_of <- function(id) kn_run2_out_file(L$l2d, list(kind = "fit", method = "karst", rate_id = if (grepl("^r", id)) "r1" else "lit1", row_id = id))
fid <- t_fit$row_id[1L]; f <- rec_of(fid); for (x in c(f, paste0(f, ".run.tsv"))) file.rename(x, paste0(x, ".off"))
h1 <- qrun(kn_l2sc_main(c("health", "--l2d-root", L$l2d, "--run2-root", L$run2))); ok(identical(h1$v, 1L) && any(grepl("NOT READABLE: 1 planned fit\\(s\\) of the all set", h1$out)), "a planned fit of the fit table that is absent and not classified: health (scope all) exits 1 and says not readable")
h2 <- qrun(kn_l2sc_main(c("health", "--l2d-root", L$l2d, "--run2-root", L$run2, "--scope", "first"))); ok(identical(h2$v, 0L), "--scope first judges the first table only (after the first array): the same state exits 0")
fid2 <- t_first$row_id[1L]; f2 <- rec_of(fid2); for (x in c(f2, paste0(f2, ".run.tsv"))) file.rename(x, paste0(x, ".off"))
h3 <- qrun(kn_l2sc_main(c("health", "--l2d-root", L$l2d, "--run2-root", L$run2, "--scope", "first"))); ok(identical(h3$v, 1L) && any(grepl("NOT READABLE: 1 planned fit\\(s\\) of the first set", h3$out)), "an absent fit of the first table: --scope first exits 1")
fd <- file.path(L$root, "failed"); dir.create(fd); wtab(data.frame(task = 1:2, row_id = c(fid, fid2), kind = "fit", final = TRUE), file.path(fd, "tasks_l2d_s4_fit__20261220__rows.tsv"))
h4 <- qrun(kn_l2sc_main(c("health", "--l2d-root", L$l2d, "--run2-root", L$run2, "--failed-dir", fd))); fs4 <- utils::read.delim(file.path(L$tabs, "l2d_s4_failed_share.tsv"), stringsAsFactors = FALSE)
ok(!any(grepl("NOT READABLE", h4$out)) && fs4$n_failed_final[fs4$scope == "all" & fs4$arm == "all"] == 2L && fs4$n_not_complete[fs4$scope == "all" & fs4$arm == "all"] == 0L, "both rows classified as final failures by job missing: nothing is pending (2 of 90 final failures = 0.022); the exit code is then decided by the shares only")
ok(identical(h4$v, 1L) && any(grepl("STOP S-4a", h4$out)), "(and 1 of the 11 first-table fits failed: 0.09 > 0.05 is stop S-4a)")
h5 <- qrun(kn_l2sc_main(c("health", "--l2d-root", L$l2d, "--run2-root", L$run2, "--scope", "middle"))); ok(inherits(h5$v, "err") && grepl("first or all", h5$v), "an unknown scope is refused")
# remark 11
kf <- file.path(L$root, "kinds_none.tsv"); wtab(data.frame(node = "other", kind = "kA"), kf); sub_f <- file.path(L$root, "run2_submit.sh"); writeLines("sbatch --cpus-per-task=1 x", sub_f)
for (x in c(f, paste0(f, ".off"), f2, paste0(f2, ".off"))) NULL
i1 <- qrun(kn_l2sc_main(c("identity", "--l2d-root", L$l2d, "--run2-root", L$run2, "--node-kinds", kf, "--stored-submit", sub_f))); nl <- utils::read.delim(file.path(L$tabs, "l2d_s4_chk_identity_nodelist.tsv"), stringsAsFactors = FALSE)
ok(identical(i1$v, 1L) && identical(nl$node, "n1"), "remark 11: the identity job writes the `node` list (stored and new nodes, one per line) even when the kinds file does not know the nodes (it then stops S-4a): the main session can ask Slurm for the kinds of exactly these nodes")
# remark 14
x <- rl("R/kn_l2d_s4_checks_Ver2.R"); code <- x[!grepl("^\\s*#", x)]; ln <- grep("source\\(.*kn_e2_plugins.R", code)
ok(length(ln) == 1L && grepl("^    if \\(length\\(commandArgs", code[ln]) && ln < grep("^    kn_split_guard_start\\(\\)", code), "remark 14: R/kn_e2_plugins.R is sourced in the setup (mode stored only), before kn_split_guard_start(), and nowhere else")
st2 <- utils::read.delim(file.path(L$tabs, "l2d_s4_stored.tsv"), stringsAsFactors = FALSE); st2$runner_hash[2L] <- "R2"; wtab(st2, file.path(L$root, "stored_second.tsv"))
rec2 <- readRDS(kn_run2_out_file(L$run2, list(kind = "fit", method = "karst", rate_id = "lit1", row_id = st2$stored_fit_id[2L]))); rec2$runner_hash <- "R2"; saveRDS(rec2, kn_run2_out_file(L$run2, list(kind = "fit", method = "karst", rate_id = "lit1", row_id = st2$stored_fit_id[2L])))
s2 <- qrun(kn_l2sc_main(c("stored", "--l2d-root", L$l2d, "--run2-root", L$run2, "--s1-dir", L$s1, "--s3-dir", L$s3, "--out", file.path(L$root, "out_second"))))
ok(inherits(s2$v, "err") && grepl("plug-in registry is not loaded", s2$v), "a second value of a hash needs the plug-in registry, which the setup loads: without it the job stops with a clear message instead of sourcing a file after the guard")
kn_split_guard_start <- kn_split_guard_start_orig
}

cat(sprintf("\n%d passed, %d failed\n", n_ok, fails))
quit(status = if (fails) 1L else 0L)
