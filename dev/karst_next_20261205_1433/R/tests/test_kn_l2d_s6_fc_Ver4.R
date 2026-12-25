# Tests of step 6.6c of line L2d (stage 6, code B): Ver4 of R/tests/test_kn_l2d_s6_fc_Ver3.R (unchanged) for the launcher R/kn_l2d_s6_xb_dscores_Ver2.R (the fix of its --out check) and the scripts
# hpc/l2d_s6_xb_dscores_{submit,job}_Ver3.sh that call it, with the Ver3 files of step 6.6b otherwise. Every earlier test is run against the files in force. New in this version: section 12 (the launcher) is in the default sections and passes with the default
# macOS tempdir; section 14 (the launcher's --out check: trailing slash, double slash, symlinked parent, a folder not yet existing, another folder refused; Ver1 -> Ver2 and the Ver2 -> Ver3 scripts differ only in marked lines).
#   Rscript R/tests/test_kn_l2d_s6_fc_Ver4.R       (KN_L2D_S6FC_SECTIONS=1,2,... runs some sections only; KN_L2D_S6FC_SCRATCH names the scratch folder, else tempdir())
# The default sections are 1 to 14. Earlier text of the Ver3 header follows (its file names read as in Ver3):
# Tests of step 6.6b of line L2d (stage 6, code B): Ver3 of R/tests/test_kn_l2d_s6_fc_Ver2.R (unchanged) for the Ver3 scripts hpc/l2d_s6_fc_{submit,array_task,job,job_submit}_Ver3.sh (the build constant of G1 filled in, the names of the Ver3 files),
# hpc/l2d_s6_xb_dscores_{submit,job}_Ver2.sh (the build constant filled in), and the unchanged Ver2 files R/kn_l2d_s6_fc_make_tasks_Ver2.R, R/kn_l2d_s6_fc_units_Ver2.R, R/kn_l2d_s6_fc_score_Ver2.R, hpc/l2d_s6_fc_prep_Ver2.sh, the launcher
# R/kn_l2d_s6_xb_dscores.R, with the Ver1 files of the library, the plug-in and the task (unchanged). Every earlier test is run against the Ver3 files. New in this version: section 13 (the constant of G1 is the 64 digits of
# results_hpc/l2d/l2d_s6_build/L2D_BUILD.tsv in every script and in code A's task file; the gates accept it and refuse any other 64-digit hash, each shown to fail once; the Ver2 files are unchanged; Ver2 -> Ver3 changes only marked lines).
#   Rscript R/tests/test_kn_l2d_s6_fc_Ver3.R       (KN_L2D_S6FC_SECTIONS=1,2,... runs some sections only; KN_L2D_S6FC_SCRATCH names the scratch folder, else tempdir())
# The default sections are those of Ver2 (1 to 11) and 13; section 12 (the launcher) is not in the default of Ver2 either and, run alone, fails 16 of 19 checks on this Mac for Ver2 and Ver3 alike (the unchanged launcher
# compares normalizePath() of an --out with a trailing slash that does not exist yet): not touched in step 6.6b, reported in log/L2D_6.6b.md.
# SYNTHETIC fixtures only: made-up frames, task tables, forecast, fit, score and target records, and made-up parts of the scorer, in a scratch folder outside the study. No population, data set, fit or forecast of the study is read.
# One R process at a time (the launcher's tests start one child at a time); the shell end to end against a fake sbatch is R/tests/l2d_s6_fc_fake_sbatch_Ver4.sh (section 11 runs it). The real library lib_l2d_form3 is on RED only: where a gate must accept,
# a made-up library stands in and the constant of the script copy is the made-up library's hash (the real constant has no preimage here).
args <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args[grep("^--file=", args)])))
study <- normalizePath(file.path(here, "..", ".."))
Sys.setenv(KN_STUDY = study)
suppressPackageStartupMessages(library(digest))
for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_measures.R", "kn_forecast_measures.R", "kn_e4_lib.R", "kn_e2_lib.R", "kn_l2d_s6_fc_lib.R", "kn_l2d_s6_fc_units_Ver2.R", "kn_l2d_s6_fc_make_tasks_Ver2.R", "kn_l2d_s6_fc_score_Ver2.R")) source(file.path(study, "R", f))
.ksg_build <- function(...) stop("the tests must not read the design tables (the split guard's lookup)", call. = FALSE); .ksg_lookup <- function(...) stop("the tests must not read the design tables (the split guard's lookup)", call. = FALSE)
kn_dev_rows <- function(t) t[t$split == "development", , drop = FALSE]
kn_run2_assert_guard <- function() invisible(TRUE); kn_assert_dev_path <- function(path) invisible(path)
scratch <- Sys.getenv("KN_L2D_S6FC_SCRATCH", file.path(tempdir(), "test_scratch_s6fc")); unlink(scratch, recursive = TRUE); dir.create(scratch, recursive = TRUE)
sections <- as.integer(strsplit(Sys.getenv("KN_L2D_S6FC_SECTIONS", "1,2,3,4,5,6,7,8,9,10,11,12,13,14"), ",", fixed = TRUE)[[1L]])
fails <- 0L; n_ok <- 0L
ok <- function(cond, msg) { p <- isTRUE(cond); cat(if (p) "PASS " else "FAIL ", msg, "\n", sep = ""); if (p) n_ok <<- n_ok + 1L else fails <<- fails + 1L }
err_msg <- function(expr) tryCatch({ expr; "" }, error = function(e) conditionMessage(e))
wtab <- function(x, f) { dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE); utils::write.table(x, f, sep = "\t", quote = FALSE, row.names = FALSE) }
rl <- function(f) readLines(file.path(study, f), warn = FALSE)
KL1F$n_boot <- 300L                      # the bootstrap of the tests is small (the statistics are the same code)
rscript <- file.path(R.home("bin"), "Rscript")
lab <- "l2d_s6_20261221"
BUILD_CONST <- "c6a5380954188a7b814b8c174779086cce6fff0c9372de6c282060d0d8e2f938"            # build_sha256 of lib_l2d_form3 (step 6.6, job 25565512), as the brief of step 6.6b gives it
BUILD_TSV <- file.path(study, "results_hpc", "l2d", "l2d_s6_build", "L2D_BUILD.tsv"); BUILD_TSV_SHA <- "9d282e8ec3f4b8f204386c62ae620784ef97ea91f0202a2da71a9976224c4a4b"

# ============================================================ 1 =====================================================================================================
if (1L %in% sections) {
cat("== 1. constants, ids, a fresh session ==\n")
ok(KL2F$note_sha256 == "083f41fe2e9c026d210a9c741d7444028872b622a2863ffdbf9e3ca7a4fdcb27" && identical(digest::digest(file = file.path(study, "design", "D2d_U3U4_r2.md"), algo = "sha256"), KL2F$note_sha256), "the note's sha256 is the one the code names, and the file has it")
ok(nrow(KL2F$readings) == 15L && sum(KL2F$readings$main) == 1L && nrow(KL2F$cells) == 15L && identical(KL2F$readings[, c("set", "arm", "rate_set", "split_by", "level")], KL2F$cells[, c("set", "arm", "rate_set", "split_by", "level")]),
   "row F has 15 readings, one is the main one (avg, oracle, lit1-3, horizons pooled), and every reading is a cell")
ok(identical(kl2f_fit_id("d1", "oracle", "lit1", "L2d-U3-xb"), "d1__fit__karst__oracle__L2d-U3-xb") && identical(kl2f_fc_id("d1", "default", "lit2", "F-L2d-U4a-xb"), "d1__fc__karst__default__F-L2d-U4a-xb") &&
     identical(kl2f_fc_id("d1", "both", "r1", "F-L2d-U0"), "d1__fc__karst__both__F-L2d-U0"), "the ids of the fits (the export records included) and of the stage-6 forecasts (the arm key is both at r1)")
ok(all(kn_run2_id_ok(c(kl2f_fit_id("d1", "oracle", "lit1", "L2d-U3-xb"), kl2f_fc_id("d1", "oracle", "lit1", "F-L2d-U3-xb")))) && !any(KL2F$fc_variants %in% fm_rules$variants), "no stage-6 variant name is a name of RECORD_SPEC 1, so a stage-6 record cannot be taken for a package E record")
ok(identical(KL2F$fit_variant_of[["F-L2d-U4b-xb"]], "L2d-U4b-xb") && identical(KL2F$fit_id_end[["F-L2d-U3"]], "__L2d-U3") && !endsWith("d__fit__karst__oracle__L2d-U3-xb", KL2F$fit_id_end[["F-L2d-U3"]]) && endsWith("d__fit__karst__oracle__L2d-U3-xb", KL2F$fit_id_end[["F-L2d-U3-xb"]]),
   "the fit id ends are unambiguous: a U3 fit id does not end like an export id")
ok(identical(kl2f_token(c("default", "F-L2d-U3", "F-L2d-U4a-xb", "F-L2d-U2")), c("U0", "U3", "U4axb", "U2")), "the short names of the members, for the keys and the tables")
ok(identical(kl2f_fit_root("F-L2d-U3", "/s6", "/e"), "/s6") && identical(kl2f_fit_root("F-L2d-U4b-xb", "/s6", "/e"), "/s6") && identical(kl2f_fit_root("F-L2d-U0", "/s6", "/e"), "/e") && grepl("no fit root", err_msg(kl2f_fit_root("F-L2d-U2", "/s6", "/e"))),
   "the fit-root rule: the new forms and the -xb records under the stage-6 root, F-L2d-U0 under package E's, anything else stops")
ok(kl2f_label_ok("l2d_s6_20261221") && !kl2f_label_ok("l2d_s4_20261219") && !kl2f_label_ok("l2d_s6_") && !kl2f_label_ok(NA_character_), "the label must be the stage-6 one")
ok(inherits(tryCatch(kl2f_defect("x", "S-6d"), error = function(e) e), "kl2f_defect") && grepl("^stop S-6d: x", err_msg(kl2f_defect("x", "S-6d"))), "a defect names its stop")
ok(identical(kl2f_boot_key("U3-U0", "avg", "oracle", "lit1-3", "none", "all", "log_score"), "L2F|boot|U3-U0|l2d_s6|avg|oracle|lit1-3|none|all|log_score"), "the bootstrap key of a cell: L2F|boot|<F>-U0|l2d_s6|<set>|<arm>|<rate set>|<split>|<level>|<measure>")
ok(identical(KL2F$pairs$kind, c(rep("vs_default", 7L), rep("direct", 6L))) && all(KL2F$pairs$first %in% KL2F$members) && all(KL2F$pairs$baseline %in% KL2F$members), "the pairs: three forms, U2 and three -xb members against the default; three direct comparisons and (b) - (a) per form")
code <- c('Sys.setenv(KN_STUDY = Sys.getenv("TEST_STUDY"))', 'for (f in c("kn_run2_lib.R", "kn_measures.R", "kn_forecast_measures.R", "kn_e4_lib.R", "kn_e2_lib.R", "kn_run2_truth_lib.R", "kn_e2_forecast.R", "kn_l2d_s6_fc_lib.R", "kn_l2d_s6_fc_plugins.R")) source(file.path(Sys.getenv("TEST_STUDY"), "R", f))',
          'cat("KL1E_OBJECTS", length(grep("^kl1e_", ls(globalenv(), all.names = TRUE))), "\\n"); cat("HAS_KL1F", exists("KL1F"), exists("KL2F"), "\\n")',
          'cat("PLUGIN", paste(kn_run2_plugin("forecast", "karst")$variants, collapse = ","), "\\n")', 'cat("CODEFILES", paste(kn_run2_plugin("forecast", "karst")$code_files, collapse = ","), "\\n")')
cf <- file.path(scratch, "fresh.R"); writeLines(code, cf)
out <- trimws(suppressWarnings(system2(rscript, c("--vanilla", shQuote(cf)), stdout = TRUE, stderr = TRUE, env = c(paste0("TEST_STUDY=", study), "R_LIBS="))))
ok(any(out == "KL1E_OBJECTS 0") && any(out == "HAS_KL1F TRUE TRUE"), "a fresh forecast session that sources the stage-6 library and plug-in holds no object named kl1e_* (R/kn_l1e_lib.R is not sourced)")
ok(any(out == paste("PLUGIN", paste(KL2F$fc_variants, collapse = ","))) && grepl("R/kn_l2d_s6_fc_lib.R,R/kn_l1e_fc_lib.R$", grep("^CODEFILES", out, value = TRUE)), "the plug-in registers the seven stage-6 variants and names the two library files among its code files")
src_lines <- unlist(lapply(c("R/kn_l2d_s6_fc_lib.R", "R/kn_l2d_s6_fc_plugins.R", "R/kn_l2d_s6_fc_task.R", "R/kn_l2d_s6_fc_make_tasks_Ver2.R", "R/kn_l2d_s6_fc_units_Ver2.R", "R/kn_l2d_s6_fc_score_Ver2.R"), function(f) { x <- rl(f); x[grepl("source\\(", x) & !grepl("^\\s*#", x)] }))
ok(!any(grepl("kn_l1e_lib|kn_l1e_fc_(plugins|task|units|score|make_tasks)|kn_l1e_lib_Ver3|kn_l2d_lib_Ver3", src_lines)) && any(grepl("kn_l1e_fc_lib.R", src_lines)), "the only file of O-L1e that a stage-6 forecast script sources is R/kn_l1e_fc_lib.R (stage 1's library is not sourced)")
}

# ============================================================ 2 =====================================================================================================
diff_marked <- function(orig_file, new_file, marker = "L2D-S6 change") {
  a <- readLines(file.path(study, orig_file), warn = FALSE); b <- readLines(if (startsWith(new_file, "/")) new_file else file.path(study, new_file), warn = FALSE)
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
ver1_sha <- c(`R/kn_l2d_s6_fc_lib.R` = "1e3e47a6c33fa2d12e263fd728bc37fdd9c3badaa4e708eb501137de86f9d911", `R/kn_l2d_s6_fc_plugins.R` = "ca5ccf88ef069fc6278c482483daca5c060d5c4203c01a4a7f0089ba1ef08baa",
              `R/kn_l2d_s6_fc_task.R` = "fc1875f4de563e4383c659b0b5776c245d54ab3be7dab970ec11a82d61b1b94e", `R/kn_l2d_s6_fc_make_tasks.R` = "e58bed08fbe45ddc2aed1b307f41f44bc14233b28dfb62380b25c2f2aa221f9a",
              `R/kn_l2d_s6_fc_units.R` = "4cca20d2ec74b2ad78adbc1ec04111ffed05ca1c8c30bdede9000eb60d0ba73d", `R/kn_l2d_s6_fc_score.R` = "8e48f705159c758315969b816f68ba518e3ab8df6f2cfe98b7a886a43d538894",
              `hpc/l2d_s6_fc_submit.sh` = "9bd40b58ec6d699c08ae02b78d345969dba57a292420b3c9d4a0001b210df51e", `hpc/l2d_s6_fc_array_task.sh` = "ffd7ae1c62bddad0aeb42cb8b2de4448e1b21239bd5cada77fc04f05f75abfb0",
              `hpc/l2d_s6_fc_prep.sh` = "a0268ab1e10d43de901cdb8a2de6e2223d2d5934b0616c74bd32a8e034b22b50", `hpc/l2d_s6_fc_job.sh` = "37dc58b95b4c352de6f854c17738f3e0893189af0391e3f81ada22a082f4bc66",
              `hpc/l2d_s6_fc_job_submit.sh` = "bd43a1292cd85de29f435321f03b8ae0ea3663026b53df9b493c49a56938bad3")
if (2L %in% sections) {
cat("== 2. the Ver1 files are unchanged; the Ver2 and Ver3 copies differ from them only where marked (`L2D-S6 fix1`, `L2D-S6 names`, `L2D-S6 build constant filled`) ==\n")
ok(all(vapply(names(ver1_sha), function(f) identical(digest::digest(file = file.path(study, f), algo = "sha256"), unname(ver1_sha[[f]])), NA)), "the eleven Ver1 files of code B have the sha256 of log/L2D_6.4.md (none is edited)")
pairs <- list(c("R/kn_l2d_s6_fc_make_tasks.R", "R/kn_l2d_s6_fc_make_tasks_Ver2.R"), c("R/kn_l2d_s6_fc_units.R", "R/kn_l2d_s6_fc_units_Ver2.R"), c("R/kn_l2d_s6_fc_score.R", "R/kn_l2d_s6_fc_score_Ver2.R"),
              c("hpc/l2d_s6_fc_submit.sh", "hpc/l2d_s6_fc_submit_Ver3.sh"), c("hpc/l2d_s6_fc_array_task.sh", "hpc/l2d_s6_fc_array_task_Ver3.sh"), c("hpc/l2d_s6_fc_prep.sh", "hpc/l2d_s6_fc_prep_Ver2.sh"),
              c("hpc/l2d_s6_fc_job.sh", "hpc/l2d_s6_fc_job_Ver3.sh"), c("hpc/l2d_s6_fc_job_submit.sh", "hpc/l2d_s6_fc_job_submit_Ver3.sh"))
for (p in pairs) {
  r <- diff_marked(p[1L], p[2L], "L2D-S6 (fix1|names|build constant filled)")
  if (length(r$unmarked_new) || length(r$bad_del)) { cat("   unmarked new:", substr(r$unmarked_text, 1, 110), sep = "\n      "); cat("   deleted:", substr(r$deleted_text, 1, 110), sep = "\n      ") }
  ok(length(r$unmarked_new) == 0L && length(r$bad_del) == 0L && r$balanced && r$kept > 0.5 * length(readLines(file.path(study, p[1L]))), sprintf("%s: every line that is not Ver1's is marked (fix1, names or build constant filled) (%d new, %d Ver1 lines kept, %d unmarked new, %d unmarked deletions)", p[2L], r$n_new, r$kept, length(r$unmarked_new), length(r$bad_del)))
}
tmp <- file.path(scratch, "mut_copy.sh"); x <- rl("hpc/l2d_s6_fc_prep_Ver2.sh"); x[grep("^set -uo pipefail", x)] <- "set -uo pipefail; echo hidden"; writeLines(x, tmp)
ok(length(diff_marked("hpc/l2d_s6_fc_prep.sh", tmp, "L2D-S6 fix1")$unmarked_new) >= 1L, "made to fail: the check of the marked copies finds an unmarked edit (a mutation of the copy)")
tmp <- file.path(scratch, "mut_copy2.R"); x <- rl("R/kn_l2d_s6_fc_units_Ver2.R"); x <- x[-grep("^kl2f_tag_ok <- ", x)]; writeLines(x, tmp)
ok(length(diff_marked("R/kn_l2d_s6_fc_units.R", tmp, "L2D-S6 fix1")$bad_del) >= 1L, "made to fail: the check finds an unmarked deletion (a mutation of the copy)")
ok(all(vapply(c("R/kn_l1e_fc_lib.R", "R/kn_l2d_s6_export_Ver2.R", "R/kn_l2d_s6_tasks_Ver3.R", "R/kn_l2d_s6_plugins_Ver2.R", "R/kn_l2d_s6_score_Ver2.R", "R/kn_l2d_s6_checks_Ver2.R"), function(f) file.exists(file.path(study, f)), NA)), "code A's Ver2 files and the O-L1e library file that the copies source are in place (none is edited here)")
}

# ---------------------------------------------------------------- fixtures for the shell scripts -----------------------------------------------------------------
fc_tabs <- c(repro = "tasks_l2d_s6_fc_repro.tsv", probe = "tasks_l2d_s6_fc_probe.tsv", xbprobe = "tasks_l2d_s6_fc_xbprobe.tsv", units = "tasks_l2d_s6_fc_units.tsv", fc = "tasks_l2d_s6_fc_fc.tsv", u0 = "tasks_l2d_s6_fc_u0.tsv", xb = "tasks_l2d_s6_fc_xb.tsv")
lib_hash <- function(libk) {                     # the build hash of a library folder: sha256 of the four lines `<sha256>  <path>` sorted by path in the C locale, each with its newline
  rel <- c("DESCRIPTION", "R/karst.rdb", "R/karst.rdx", "libs/karst.so"); rel <- rel[order(rel, method = "radix")]
  digest::digest(enc2utf8(paste0(paste0(vapply(file.path(libk, rel), function(f) digest::digest(file = f, algo = "sha256"), ""), "  ", rel, "\n"), collapse = "")), algo = "sha256", serialize = FALSE)
}
mk_study6 <- function(name, fill = TRUE, fc = NULL, checks = NULL, xb = NULL, label = lab) {
  d <- file.path(scratch, name); unlink(d, recursive = TRUE); for (s in c("hpc", "log", "R", "scripts")) dir.create(file.path(d, s), recursive = TRUE)
  libk <- file.path(d, "lib_l2d_form3", "karst"); dir.create(file.path(libk, "R"), recursive = TRUE); dir.create(file.path(libk, "libs"), recursive = TRUE)
  writeLines("Package: karst", file.path(libk, "DESCRIPTION")); writeLines("rdb", file.path(libk, "R", "karst.rdb")); writeLines("rdx", file.path(libk, "R", "karst.rdx")); writeLines("so", file.path(libk, "libs", "karst.so"))
  B <- lib_hash(libk)
  for (s in c("l2d_s6_fc_submit_Ver3.sh", "l2d_s6_fc_array_task_Ver3.sh", "l2d_s6_fc_job_Ver3.sh", "l2d_s6_fc_job_submit_Ver3.sh", "l2d_s6_fc_prep_Ver2.sh")) {
    x <- rl(file.path("hpc", s))
    if (fill) x[grepl("^l2d_s6_build_const=", x)] <- sprintf('l2d_s6_build_const="%s"', B)
    writeLines(x, file.path(d, "hpc", s))
  }
  gate <- function(f, lines) if (!is.null(lines)) writeLines(lines, file.path(d, "log", f))
  gate("gate_l2d_s6_fc.txt", fc); gate("gate_l2d_s6_checks.txt", checks); gate("gate_l2d_s6_xb.txt", xb)
  writeLines(c("KN_DIR=\"$(cd \"$(dirname \"${BASH_SOURCE[0]}\")/..\" && pwd)\"", "KN_OUT=\"${KN_DIR}/results\"", "kn_load_hpc() { :; }; kn_verify_sif() { :; }", "kn_rscript() { echo \"$@ UNITS_TAG=${APPTAINERENV_KN_L2D_UNITS_TAG:-} LIBS=${APPTAINERENV_R_LIBS:-}\" >> \"${KN_DIR}/rscript_calls.txt\"; }", "KN_EXCLUDE=none"), file.path(d, "hpc", "env.sh"))
  list(dir = d, B = B)
}
run_sh <- function(study_dir, script, argv = character(0), env = character(0)) {
  out <- suppressWarnings(system2("bash", c(shQuote(file.path(study_dir, "hpc", script)), argv), stdout = TRUE, stderr = TRUE, env = env))
  list(status = if (is.null(attr(out, "status"))) 0L else attr(out, "status"), out = paste(out, collapse = "\n"))
}
gates_of <- function(B, label = lab) c("PASS", paste0("build_sha256=", B), paste0("label=", label))
gate_sub <- function(s, table, label = lab, env = character(0)) run_sh(s$dir, "l2d_s6_fc_submit_Ver3.sh", c(if (table == fc_tabs[["units"]]) "units" else "forecast", table, "--fc-label", label), c("KN_L2D_S6_GATE_ONLY=1", env))
gate_task <- function(s, table, label = lab, env = character(0)) run_sh(s$dir, "l2d_s6_fc_array_task_Ver3.sh", character(0), c("KN_L2D_S6_GATE_ONLY=1", paste0("KN_TABLE=results_hpc/l2d/", label, "/tables/", table), paste0("KN_L2D_LABEL=", label), env))
both_status <- function(s, table, label = lab) c(gate_sub(s, table, label)$status, gate_task(s, table, label)$status)

# ============================================================ 3 =====================================================================================================
if (3L %in% sections) {
cat("== 3. the forecast gate, the build constant, the pinned library, the switches (shell) ==\n")
s0 <- mk_study6("g_unfilled", fill = FALSE, fc = gates_of("x"), checks = gates_of("x"), xb = gates_of("x"))
fn_text <- function(f) { x <- rl(f); a <- grep("^# The forecast gate of stage 6", x)[1L]; b <- which(x == "}" & seq_along(x) > grep("^l2d_s6_fc_gate_check\\(\\) \\{", x)[1L])[1L]; x[a:b] }
ok(length(fn_text("hpc/l2d_s6_fc_submit_Ver3.sh")) > 25L && identical(fn_text("hpc/l2d_s6_fc_submit_Ver3.sh"), fn_text("hpc/l2d_s6_fc_array_task_Ver3.sh")), "the forecast gate is one block of shell functions with the same text in the submit script and the task script (the audit compares the two texts)")
ok(sum(grepl(paste0("^l2d_s6_build_const=\"", BUILD_CONST, "\"   # L2D-S6 build constant \\(G1\\).*   # L2D-S6 build constant filled$"), unlist(lapply(c("submit", "array_task", "job"), function(z) rl(paste0("hpc/l2d_s6_fc_", z, "_Ver3.sh")))))) == 3L &&
     identical(sub("^l2d_s6_build_const=", "", grep("^l2d_s6_build_const=", rl("hpc/l2d_s6_submit_Ver3.sh"), value = TRUE)), sub("^l2d_s6_build_const=", "", grep("^l2d_s6_build_const=", rl("hpc/l2d_s6_fc_submit_Ver3.sh"), value = TRUE))),
   "the build constant of G1 is one marked line, filled in with the 64 digits, the same text as code A's, in the three forecast scripts that have it")
r <- vapply(fc_tabs, function(t) both_status(s0, t), c(0L, 0L))
ok(all(r == 1L), "the filled-in constant is not the hash of the made-up library (s0 keeps the scripts as they are): every kind of table is refused, in both scripts, whatever the gate files say")
ok(grepl("constant", gate_sub(s0, fc_tabs[["repro"]])$out) && grepl("constant", gate_task(s0, fc_tabs[["units"]])$out), "the refusal names the constant")
s1 <- mk_study6("g_filled"); B <- s1$B
r <- vapply(fc_tabs, function(t) both_status(s1, t), c(0L, 0L))
ok(all(r[, c("repro", "probe", "xbprobe", "units")] == 0L) && all(r[, c("fc", "u0", "xb")] == 1L), "the library's hash equals the constant: repro, probe, xbprobe and units pass with no gate file; fc, u0 and xb are refused without theirs")
s2 <- mk_study6("g_fc", fc = gates_of(B)); r <- vapply(fc_tabs, function(t) both_status(s2, t), c(0L, 0L))
ok(all(r[, c("repro", "probe", "xbprobe", "units", "fc", "u0")] == 0L) && all(r[, "xb"] == 1L), "the forecast gate (PASS, the build, the label) lets fc and u0 pass; xb needs the checks gate and the export gate beside it")
s3 <- mk_study6("g_xb", checks = gates_of(B), xb = gates_of(B)); r <- vapply(fc_tabs, function(t) both_status(s3, t), c(0L, 0L))
ok(all(r[, c("repro", "probe", "xbprobe", "units")] == 0L) && all(r[, c("fc", "u0", "xb")] == 1L), "S5 (made to fail: Ver1 passed it): the checks gate and the export gate no longer open the xb table without the forecast gate")
s3b <- mk_study6("g_xb3", fc = gates_of(B), checks = gates_of(B), xb = gates_of(B)); r <- vapply(fc_tabs, function(t) both_status(s3b, t), c(0L, 0L))
ok(all(r == 0L), "S5: with the forecast gate, the checks gate and the export gate every kind passes, in both scripts")
for (nm in c("fc", "checks", "xb")) { s <- mk_study6(paste0("g_xb_miss_", nm), fc = if (nm == "fc") NULL else gates_of(B), checks = if (nm == "checks") NULL else gates_of(B), xb = if (nm == "xb") NULL else gates_of(B)); ok(all(both_status(s, fc_tabs[["xb"]]) == 1L), sprintf("xb needs all three gates: without the %s gate it is refused", nm)) }
mut <- list(`line 1 is not PASS` = c("FAIL", paste0("build_sha256=", B), paste0("label=", lab)), `another build` = c("PASS", "build_sha256=abc", paste0("label=", lab)), `another label` = c("PASS", paste0("build_sha256=", B), "label=l2d_s6_20260101"),
            `two lines` = c("PASS", paste0("build_sha256=", B)), `no build line` = c("PASS", paste0("label=", lab), "x"), `one line` = "PASS", `the stage-4 gate` = c("PASS", paste0("label=", lab), "free text"))
for (nm in names(mut)) {
  sm <- mk_study6(paste0("g_mut_", gsub("[^a-z0-9]", "", nm)), fc = mut[[nm]], checks = mut[[nm]], xb = mut[[nm]])
  ok(all(both_status(sm, fc_tabs[["fc"]]) == 1L) && all(both_status(sm, fc_tabs[["u0"]]) == 1L) && all(both_status(sm, fc_tabs[["xb"]]) == 1L) && all(both_status(sm, fc_tabs[["repro"]]) == 0L), sprintf("mutation '%s': fc, u0 and xb are refused in both scripts, repro passes", nm))
}
sm <- mk_study6("g_trim", fc = c("  PASS \r", paste0("  build_sha256=", B, " \r"), paste0("  label=", lab, " \r")))
ok(all(both_status(sm, fc_tabs[["fc"]]) == 0L), "white space and a carriage return around lines 1 to 3 are trimmed")
sx <- mk_study6("g_libchanged", fc = gates_of(B)); writeLines("changed", file.path(sx$dir, "lib_l2d_form3", "karst", "libs", "karst.so"))
ok(all(both_status(sx, fc_tabs[["repro"]]) == 1L) && all(both_status(sx, fc_tabs[["fc"]]) == 1L), "a changed library file: its hash is no longer the constant, every kind is refused even with the gate files")
sy <- mk_study6("g_nolib", fc = gates_of(B)); unlink(file.path(sy$dir, "lib_l2d_form3"), recursive = TRUE)
ok(all(both_status(sy, fc_tabs[["repro"]]) == 1L) && grepl("library file", gate_sub(sy, fc_tabs[["repro"]])$out), "no library folder: refused")
for (tb in c("tasks_l2d_s6_fit.tsv", "tasks_l2d_s6_fc_other.tsv", "tasks_l2d_s6_fc_fc.tsv.bak", "tasks_l2d_s4_fc_u2.tsv", "tasks_l2d_s6_check.tsv", "")) { r <- both_status(s2, tb); ok(all(r == 1L), sprintf("a table named '%s' is refused", tb)) }
for (lb in c("l2d_s4_20261219", "l2d_s3_20261218", "l2d_form_x", "l2d_s6_", "karst")) { r <- both_status(s2, fc_tabs[["repro"]], lb); ok(all(r == 1L) && grepl("l2d_s6_<date>", gate_sub(s2, fc_tabs[["repro"]], lb)$out), sprintf("the label '%s' is refused", lb)) }
# the gate-only switch under Slurm; the empty export in the sbatch calls
for (sc in c("l2d_s6_fc_submit_Ver3.sh", "l2d_s6_fc_array_task_Ver3.sh", "l2d_s6_fc_job_Ver3.sh")) {
  r <- run_sh(s2$dir, sc, c("forecast", fc_tabs[["fc"]], "--fc-label", lab), c("KN_L2D_S6_GATE_ONLY=1", "SLURM_JOB_ID=1", paste0("KN_TABLE=x/", fc_tabs[["fc"]]), paste0("KN_L2D_LABEL=", lab)))
  ok(r$status == 1L && grepl("GATE_ONLY is set under Slurm", r$out), sprintf("%s refuses the gate-only switch when SLURM_JOB_ID is set", sc))
}
ok(any(grepl("KN_SUPERSEDE=,KN_L2D_S6_GATE_ONLY=,", rl("hpc/l2d_s6_fc_submit_Ver3.sh"), fixed = TRUE)) && any(grepl('KN_L2D_S6_GATE_ONLY="" KN_SUPERSEDE=""', rl("hpc/l2d_s6_fc_job_submit_Ver3.sh"), fixed = TRUE)), "the sbatch call of both submit scripts exports the gate-only switch and KN_SUPERSEDE empty (so a login-shell value never reaches a task)")
# the task script: the gate comes before the Rscript call, the stage-6 scripts only, the library rules
dir.create(file.path(s2$dir, "results_hpc", "l2d", lab, "tables"), recursive = TRUE)
tenv <- function(table, step = "forecast", extra = character(0), libs = "/x/lib_alfak_dev_f93b2d2", dir = s2$dir)
  c(paste0("KN_TABLE=results_hpc/l2d/", lab, "/tables/", table), paste0("KN_L2D_LABEL=", lab), paste0("KN_L2D_S6_OUT=", dir, "/results_hpc/l2d/", lab), paste0("KN_L2D_FC_STEP=", step),
    "KN_RUN2_KIND=forecast", "KN_RUN2_METHOD=karst", "KN_RUN2_PLUGINS=R/kn_l2d_s6_fc_plugins.R", "SLURM_ARRAY_TASK_ID=1", "KN_MEM_TIER=4G", paste0("KN_RUN2_LIBS=", libs), extra)
calls <- file.path(s2$dir, "rscript_calls.txt")
tk <- run_sh(s2$dir, "l2d_s6_fc_array_task_Ver3.sh", character(0), tenv(fc_tabs[["fc"]]))
ok(tk$status == 0L && file.exists(calls) && grepl("R/kn_l2d_s6_fc_task.R", paste(readLines(calls), collapse = "")) && grepl("LIBS=/x/lib_alfak_dev_f93b2d2", paste(readLines(calls), collapse = "")) && !grepl("kn_l1e|kn_run2_task|kn_l2d_fc_task", paste(readLines(calls), collapse = "")),
   "with the gate holding and the pinned library, the task script runs R/kn_l2d_s6_fc_task.R (stubbed here) once, with the pinned library on the path, and no other runner")
unlink(calls)
tk <- run_sh(s2$dir, "l2d_s6_fc_array_task_Ver3.sh", character(0), tenv(fc_tabs[["units"]], "units", "KN_L2D_UNITS_TAG=u1", libs = "")); ok(tk$status == 0L && grepl("R/kn_l2d_s6_fc_units_Ver2.R", paste(readLines(calls), collapse = "")) && grepl("UNITS_TAG=u1", paste(readLines(calls), collapse = "")), "step units runs R/kn_l2d_s6_fc_units_Ver2.R and hands the unit-folder tag to the container; it needs no engine library")
unlink(calls)
for (bad_tag in c("", "u", "3", "fc_units", "u1/../x", "U1")) { tk <- run_sh(s2$dir, "l2d_s6_fc_array_task_Ver3.sh", character(0), tenv(fc_tabs[["units"]], "units", paste0("KN_L2D_UNITS_TAG=", bad_tag), libs = "")); ok(tk$status == 1L && grepl("KN_L2D_UNITS_TAG", tk$out) && !file.exists(calls), sprintf("STEP units with the tag '%s' is refused before the runner is called", bad_tag)) }
tk <- run_sh(s2$dir, "l2d_s6_fc_array_task_Ver3.sh", character(0), tenv(fc_tabs[["fc"]], "forecast", "KN_SUPERSEDE=1")); ok(tk$status == 1L && grepl("KN_SUPERSEDE is set", tk$out) && !file.exists(calls), "the task script refuses KN_SUPERSEDE=1 before it runs anything")
for (lb in c("", "/x/lib_l2d_form3", "/x/lib_alfak_dev_f93b2d2:/x/lib_l2d_form3", "/x/lib_other", "/x/lib_alfak_dev_f93b2d2_x")) {
  tk <- run_sh(s2$dir, "l2d_s6_fc_array_task_Ver3.sh", character(0), tenv(fc_tabs[["fc"]], "forecast", libs = lb))
  ok(tk$status == 1L && grepl("stage library|pinned engine library", tk$out) && !file.exists(calls), sprintf("a forecast task with the library path '%s' is refused (no stage library; the pinned engine library must be on it)", lb))
}
tk <- run_sh(s2$dir, "l2d_s6_fc_array_task_Ver3.sh", character(0), tenv(fc_tabs[["fc"]], "forecast", dir = "/tmp/elsewhere")); ok(tk$status == 1L && grepl("KN_L2D_S6_OUT is not", tk$out) && !file.exists(calls), "a write root that is not <study>/results_hpc/l2d/<label> is refused")
lnk <- file.path(scratch, "link_to_s2"); file.symlink(s2$dir, lnk)
tk <- run_sh(s2$dir, "l2d_s6_fc_array_task_Ver3.sh", character(0), tenv(fc_tabs[["fc"]], "forecast", dir = lnk)); ok(tk$status == 0L && file.exists(calls), "the write root named through a link, or with a double slash, is the same folder: the guard compares physical paths (macOS: /var is a link to /private/var)")
unlink(calls)
tk <- run_sh(s2$dir, "l2d_s6_fc_array_task_Ver3.sh", character(0), tenv(fc_tabs[["fc"]], "forecast", dir = paste0(dirname(s2$dir), "//", basename(s2$dir)))); ok(tk$status == 0L && file.exists(calls), "a double slash in the write root passes (made to fail: Ver1's string comparison refused it, as the audit's 15 failures with tempdir())")
unlink(calls)
dir.create(file.path(scratch, "other", "results_hpc", "l2d", lab), recursive = TRUE); tk <- run_sh(s2$dir, "l2d_s6_fc_array_task_Ver3.sh", character(0), tenv(fc_tabs[["fc"]], "forecast", dir = file.path(scratch, "other")))
ok(tk$status == 1L && grepl("KN_L2D_S6_OUT is not", tk$out) && !file.exists(calls), "another existing folder is still refused")
sn <- mk_study6("g_nogate_task", fill = TRUE); dir.create(file.path(sn$dir, "results_hpc", "l2d", lab, "tables"), recursive = TRUE)
tk <- run_sh(sn$dir, "l2d_s6_fc_array_task_Ver3.sh", character(0), tenv(fc_tabs[["fc"]], dir = sn$dir)); ok(tk$status == 1L && grepl("forecast gate|fc.txt", tk$out) && !file.exists(file.path(sn$dir, "rscript_calls.txt")), "an fc task without the gate refuses before kn_rscript (the runner) is called")
tk <- run_sh(sn$dir, "l2d_s6_fc_array_task_Ver3.sh", character(0), tenv(fc_tabs[["xb"]], dir = sn$dir)); ok(tk$status == 1L && !file.exists(file.path(sn$dir, "rscript_calls.txt")), "an xb task without the checks gate and the export gate refuses before kn_rscript is called")
# submit script: --supersede, KN_SUPERSEDE, label, library rules, the pinned library, gate before anything else
sub6 <- function(argv, env = character(0), s = s2) run_sh(s$dir, "l2d_s6_fc_submit_Ver3.sh", argv, env)
tb_r <- paste0("results_hpc/l2d/", lab, "/tables/", fc_tabs[["repro"]])
r <- sub6(c("forecast", tb_r, "--fc-label", lab, "--mem", "4G", "--lib", "/x/lib_alfak_dev_f93b2d2", "--supersede")); ok(r$status == 1L && grepl("--supersede", r$out), "--supersede is refused by the submit script")
r <- sub6(c("forecast", "x.tsv", "--fc-label", "l2d_s4_20261219", "--mem", "4G", "--lib", "/x/lib_alfak_dev_f93b2d2")); ok(r$status == 1L && grepl("l2d_s6_<date>", r$out), "the submit script refuses a stage-4 label")
r <- sub6(c("forecast", "x.tsv", "--fc-label", lab, "--mem", "4G", "--lib", "/x/lib_alfak_dev_f93b2d2"), "KN_SUPERSEDE=1"); ok(r$status == 1L && grepl("KN_SUPERSEDE", r$out), "the submit script refuses KN_SUPERSEDE")
r <- sub6(c("forecast", "x.tsv", "--fc-label", lab, "--mem", "4G", "--lib", "/x/lib_l2d_form3")); ok(r$status == 1L && grepl("stage library", r$out), "the submit script refuses a stage library in --lib")
r <- sub6(c("forecast", "x.tsv", "--fc-label", lab, "--mem", "4G")); ok(r$status == 1L && grepl("pinned engine library", r$out), "a forecast step without --lib is refused: every forecast task uses the pinned engine library")
r <- sub6(c("forecast", "x.tsv", "--fc-label", lab, "--mem", "4G", "--lib", "/x/lib_alfak_dev_f93b2d2_other")); ok(r$status == 1L && grepl("pinned engine library", r$out), "a library that is not lib_alfak_dev_f93b2d2 is refused")
dir.create(file.path(s2$dir, "lib_alfak_dev_f93b2d2"))
r <- sub6(c("forecast", tb_r, "--fc-label", lab, "--mem", "4G", "--lib", file.path(s2$dir, "lib_alfak_dev_f93b2d2"), "--dry-run")); ok(r$status == 1L && grepl("task table is missing", r$out), "with the pinned library the repro table passes the gate step (it fails later, on the missing table)")
r <- sub6(c("units", paste0("results_hpc/l2d/", lab, "/tables/", fc_tabs[["units"]]), "--fc-label", lab, "--mem", "4G", "--dry-run", "--lib", "/x/lib_alfak_dev_f93b2d2", "--units-tag", "u1")); ok(r$status == 1L && grepl("--lib only for step forecast", r$out), "STEP units takes no library")
r <- sub6(c("units", paste0("results_hpc/l2d/", lab, "/tables/", fc_tabs[["units"]]), "--fc-label", lab, "--mem", "4G", "--dry-run")); ok(r$status == 1L && grepl("needs --units-tag", r$out), "STEP units without --units-tag is refused")
r <- sub6(c("forecast", paste0("results_hpc/l2d/", lab, "/tables/", fc_tabs[["units"]]), "--fc-label", lab, "--mem", "4G", "--dry-run", "--lib", "/x/lib_alfak_dev_f93b2d2")); ok(r$status == 1L && grepl("run by STEP units", r$out), "the units table is run by STEP units only")
r <- sub6(c("forecast", paste0("results_hpc/l2d/", lab, "/tables/", fc_tabs[["fc"]]), "--fc-label", lab, "--mem", "4G", "--dry-run", "--lib", "/x/lib_alfak_dev_f93b2d2"), s = s1); ok(r$status == 1L && grepl("forecast gate", r$out), "the fc table without the forecast gate is refused before the table is looked at")
x <- rl("hpc/l2d_s6_fc_submit_Ver3.sh"); ok(which(grepl('^l2d_s6_fc_gate_check "\\$\\{KN_DIR\\}"', x))[1L] < which(grepl("sbatch --parsable", x))[1L] && which(grepl('^l2d_s6_fc_gate_check "\\$\\{KN_DIR\\}"', x))[1L] < which(grepl("--code-hash|hash.out", x))[1L], "submit: the gate check comes before the preparation job (code hash) and before sbatch")
x <- rl("hpc/l2d_s6_fc_array_task_Ver3.sh"); ok(which(grepl('^l2d_s6_fc_gate_check "\\$\\{kn_hpc\\}"', x))[1L] < which(grepl('kn_rscript "\\$\\{script\\}"', x))[1L], "task: the gate check comes before the Rscript call")
# job submit: refusals before anything is submitted
jr <- function(argv, env = character(0)) run_sh(s2$dir, "l2d_s6_fc_job_submit_Ver3.sh", argv, env)
r <- jr(c("tables", "--fc-label", "l2d_s4_x", "--score-label", "S", "--estimate", "x", "--", "--units-table", "a", "--truth-cells", "b")); ok(r$status == 1L && grepl("l2d_s6_<date>", r$out), "the job submit script refuses a stage-4 label")
r <- jr(c("check-only", "--fc-label", lab, "--estimate", "x", "--", "--tasks", "a")); ok(r$status == 1L && grepl("MODE check-only", r$out), "it does not take stage F's mode check-only")
r <- jr(c("tables", "--fc-label", lab, "--estimate", "x", "--", "--units-table", "a", "--truth-cells", "b")); ok(r$status == 1L && grepl("needs --score-label", r$out), "tables needs a score label")
r <- jr(c("dscores", "--fc-label", lab, "--estimate", "x", "--", "--fit-dir", "a", "--xb-dir", "b", "--units-tag", "u1")); ok(r$status == 1L && grepl("needs --score-label", r$out), "dscores needs a score label")
r <- jr(c("xbprobe", "--fc-label", lab, "--estimate", "x", "--", "--tasks", "a", "--states", "b")); ok(r$status == 1L && grepl("--states is not for ARGS", r$out), "the usage files of the probes and classify are written by the script, not given")
r <- jr(c("make-tasks", "--fc-label", lab, "--estimate", "x", "--", "u2")); ok(r$status == 1L && grepl("table kind", r$out), "make-tasks needs a table kind (u2 is no kind of stage 6)")
r <- jr(c("make-tasks", "--fc-label", lab, "--estimate", "x", "--", "fc")); ok(r$status == 1L && grepl("needs --s1-dir", r$out), "make-tasks fc needs the stage-1 folder")
r <- jr(c("make-tasks", "--fc-label", lab, "--estimate", "x", "--", "xb")); ok(r$status == 1L && grepl("needs --s1-dir", r$out), "make-tasks xb needs the stage-1 folder")
r <- jr(c("classify", "--fc-label", lab, "--estimate", "x", "--", "units", "--tasks", "a")); ok(r$status == 1L && grepl("table kind", r$out), "classify does not take the units table")
r <- jr(c("classify", "--fc-label", lab, "--estimate", "x", "--", "xb", "--tasks", "a")); ok(r$status == 1L && grepl("needs --presence-file", r$out), "classify xb needs the presence file: trigger 4 must be evaluated")
r <- jr(c("classify", "--fc-label", lab, "--estimate", "x", "--", "fc", "--tasks", "a")); ok(r$status == 1L && grepl("needs --presence-file", r$out), "classify fc needs the presence file")
r <- jr(c("repro", "--fc-label", lab, "--estimate", "x", "--", "--tasks", "/abs/path")); ok(r$status == 1L && grepl("relative paths", r$out), "an absolute path in ARGS is refused")
r <- jr(c("repro", "--fc-label", lab, "--estimate", "x", "--", "--label", "x")); ok(r$status == 1L && grepl("not for ARGS", r$out), "the label is not an argument")
r <- jr(c("repro", "--fc-label", lab, "--estimate", "x"), "KN_SUPERSEDE=1"); ok(r$status != 0L, "a missing -- is refused (and KN_SUPERSEDE as well)")
for (f in c("hpc/l2d_s6_fc_submit_Ver3.sh", "hpc/l2d_s6_fc_job_submit_Ver3.sh")) {
  x <- rl(f); mon <- grep("sbatch --parsable --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE", x, fixed = TRUE)
  ok(length(mon) >= 1L && any(grepl("the add-hours monitor .* is missing", x)) && min(grep("add_hours=", x)) < min(grep("sbatch --parsable", x)), sprintf("%s starts an add-hours monitor (qos small, 3 days) after each submission and refuses when the monitor script is missing, before any sbatch", f))
}
x <- rl("hpc/l2d_s6_fc_submit_Ver3.sh"); ok(sum(grepl('"\\$\\{add_hours\\}" "\\$\\{(array|prep_job)\\}" 3', x)) == 2L && !any(grepl("sbatch --wait", x[!grepl("^\\s*#", x)])), "the submit script starts a monitor for every array and for the preparation job")
ok(all(vapply(c("submit", "array_task", "job", "job_submit", "prep"), function(z) { x <- rl(paste0("hpc/l2d_s6_fc_", z, if (z == "prep") "_Ver2.sh" else "_Ver3.sh")); !any(grepl("lib_l2d_form\\b|lib_l2d_form[^3]|l2d_s4_|kn_l2d_fc_|L2d_s4", x[!grepl("^\\s*#", x)])) }, NA)), "no stage-6 forecast script runs a stage-3 library, a stage-4 label or a stage-4 script (outside its comments)")
ok(all(grepl("--qos=xxlarge", rl("hpc/l2d_s6_fc_job_submit_Ver3.sh")[grep("^job=\\$\\(sbatch", rl("hpc/l2d_s6_fc_job_submit_Ver3.sh"))])) && any(grepl("--qos=xxlarge --time=\"\\$\\{tl\\}\"", rl("hpc/l2d_s6_fc_submit_Ver3.sh"))) && all(grepl("kn2_l2d_s6_fc_", c(grep("^name=", rl("hpc/l2d_s6_fc_submit_Ver3.sh"), value = TRUE), grep("^name=", rl("hpc/l2d_s6_fc_job_submit_Ver3.sh"), value = TRUE)))),
   "qos xxlarge, one task per run and the job names kn2_l2d_s6_fc_*")
}

# ---------------------------------------------------------------- fixtures: frame, fit tables --------------------------------------------------------------------------------------------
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
# the two fit tables of code A that hold the new forms: the check table (the check set, five variants) and the pilot table (the other rows, three variants); every fourth data set is in the check set
mk_fit_tables6 <- function(frame) {
  ds <- mk_ds(frame)
  one <- function(d, arm, variant, purpose) if (nrow(d)) { x <- kn_run2_rows(d, "fit", purpose, "karst", arm, variant); x$seed_key <- sprintf("fit|%s|karst|default", x$dataset_id); x } else NULL
  chk <- ds$dataset_id[seq(1L, nrow(ds), by = 4L)]
  d_o <- ds[ds$rate_id != "r1", ]; d_d <- ds
  mk <- function(sel, variants, purpose) do.call(rbind, c(lapply(variants, function(v) one(d_o[d_o$dataset_id %in% sel, ], "oracle", v, purpose)), lapply(variants, function(v) one(d_d[d_d$dataset_id %in% sel, ], "default", v, purpose))))
  check <- mk(chk, c("default", "L2d-U2", "L2d-U3", "L2d-U4a", "L2d-U4b"), "L2d-s6-check")
  pilot <- mk(setdiff(ds$dataset_id, chk), c("L2d-U3", "L2d-U4a", "L2d-U4b"), "L2d-s6-pilot")
  list(check = kn_run2_finish(list(check)), pilot = kn_run2_finish(list(pilot)), ds = ds, check_ids = chk)
}
KEXP <- NULL

# ============================================================ 4 =====================================================================================================
if (4L %in% sections) {
cat("== 4. the planned rows and the task tables (U 15.2, 15.3) ==\n")
frame <- mk_frame(); ft <- mk_fit_tables6(frame)
planned <- kl2f_planned(ft$check, ft$pilot, frame)
n_lit <- sum(frame$rate_id != "r1"); n_r1 <- sum(frame$rate_id == "r1")
ok(nrow(planned) == 2L * n_lit + n_r1 && !anyDuplicated(planned$fit_id) && all(planned$arm[planned$rate_id == "r1"] == "both") && setequal(unique(planned$arm[planned$rate_id != "r1"]), c("oracle", "default")), "the planned rows: oracle and default at lit1, both at r1 (2 x lit + r1), one per (data set, arm), from the L2d-U3 rows")
ok(all(planned$fit_id == kl2f_fit_id(planned$dataset_id, planned$arm, planned$rate_id, "L2d-U3")) && setequal(planned$dataset_id[planned$in_check], ft$check_ids) && all(planned$fit_table[planned$in_check] == "check") && all(planned$fit_table[!planned$in_check] == "pilot"), "each planned row has its U3 fit id, its table (check or pilot) and its group from the frame; the check set is the check table's data sets")
fc <- kl2f_make_fc(planned, expected = KEXP)
ok(nrow(fc) == 3L * nrow(planned) && setequal(unique(fc$variant), KL2F$fit_members) && all(endsWith(fc$fit_ids, unname(KL2F$fit_id_end[fc$variant]))) && !any(grepl("-xb$", fc$fit_ids)) && all(fc$purpose == "L2d-s6-fc") && identical(fc$task, seq_len(nrow(fc))), "the fc table: three forecasts per planned row, fit_ids end in __L2d-U3, __L2d-U4a or __L2d-U4b, purpose L2d-s6-fc")
xb <- kl2f_make_xb(planned, expected = KEXP)
ok(nrow(xb) == 3L * nrow(planned) && setequal(unique(xb$variant), KL2F$xb_members) && all(endsWith(xb$fit_ids, unname(KL2F$fit_id_end[xb$variant]))) && all(grepl("-xb$", xb$fit_ids)) && all(xb$purpose == "L2d-s6-fc-xb") && all(xb$fit_variant == paste0(sub("^F-", "", sub("-xb$", "", xb$variant)), "-xb")),
   "the xb table: the same rows with the -xb variants, fit_ids that end in the export ids, purpose L2d-s6-fc-xb")
ok(all(fc$seed_key == paste0("E1|forecast_abm|", fc$dataset_id)) && all(fc$beta_fit == fc$beta_forecast) && all(fc$beta_fit[fc$arm == "default"] == 5e-5) && all(fc$beta_fit[fc$arm == "oracle"] == fc$beta_own[fc$arm == "oracle"]) && all(fc$beta_fit[fc$arm == "both"] == 5e-5), "seed keys are E1|forecast_abm|<data set>; beta: oracle the own rate, default and both 5e-5")
ok(grepl("S-6b", err_msg(kl2f_make_fc(planned))) && grepl("S-6b", err_msg(kl2f_make_xb(planned))) && !nzchar(err_msg(kl2f_make_fc(planned, n_hng = 0L, expected = c(planned = nrow(planned), repro = 30L, probe_form = 30L, units = 1L)))), "the count of the plan (576 planned rows, and the hng rows) is asserted: a smaller frame is a stop S-6b")
bad <- fc; bad$fit_ids[1L] <- sub("__L2d-U[34][ab]*$", "__default", bad$fit_ids[1L]); ok(grepl("does not end", err_msg(kl2f_check_task_table(bad, "fc"))), "an fc row whose fit id ends in __default is refused")
bad <- fc; bad$fit_ids[bad$variant == "F-L2d-U3"][1L] <- paste0(bad$fit_ids[bad$variant == "F-L2d-U3"][1L], "-xb"); ok(nzchar(err_msg(kl2f_check_task_table(bad, "fc"))), "an fc row whose fit id is an export id is refused")
bad <- xb; bad$fit_ids[1L] <- sub("-xb$", "", bad$fit_ids[1L]); ok(grepl("does not end", err_msg(kl2f_check_task_table(bad, "xb"))), "an xb row whose fit id is the stored fit's id is refused (the fit-root rule's ids)")
bad <- xb; bad$purpose[2L] <- "L2d-s6-fc"; ok(grepl("not a stage-6 forecast row", err_msg(kl2f_check_task_table(bad, "xb"))), "an xb row with the purpose of the fc table is refused")
bad <- fc; bad$purpose[2L] <- "L2d-s6-fc-xb"; ok(grepl("not a stage-6 forecast row", err_msg(kl2f_check_task_table(bad, "fc"))), "an fc row with the purpose of the xb table is refused")
bad <- fc; bad$purpose[2L] <- "L1E-FC"; ok(grepl("not a stage-6 forecast row", err_msg(kl2f_check_task_table(bad, "fc"))), "a row with another purpose is refused")
bad <- fc; bad$variant[1L] <- "F-L2d-U0"; ok(nzchar(err_msg(kl2f_check_task_table(bad, "fc"))), "an fc table with a U0 row is refused")
bad <- fc; bad$variant[bad$variant == "F-L2d-U3"][1L] <- "F-L2d-U2"; ok(nzchar(err_msg(kl2f_check_task_table(bad, "fc"))), "stage 4's U2 variant is no forecast row of stage 6")
bad <- fc; bad$beta_forecast[bad$arm == "oracle"][1L] <- 5e-5; ok(grepl("not the row's forecast rate", err_msg(kl2f_check_task_table(bad, "fc"))), "an oracle row at 5e-5 is refused")
bad <- fc; bad$seed_key[3L] <- "E1|forecast_abm|other"; ok(grepl("seed key", err_msg(kl2f_check_task_table(bad, "fc"))), "a wrong seed key is refused")
bad <- fc; bad$task[5L] <- 99L; ok(grepl("task numbers", err_msg(kl2f_check_task_table(bad, "fc"))), "task numbers must be 1..n")
fq <- ft$pilot; fq$variant[fq$variant == "L2d-U4a"][1L] <- "L2d-U4b"; ok(grepl("U4", err_msg(kl2f_planned(ft$check, fq, frame))) || grepl("duplicate|two fit tables", err_msg(kl2f_planned(ft$check, fq, frame))), "a pilot row of a form that its partner rows lack is refused when the plan is made")
fq <- ft$pilot[!(ft$pilot$variant == "L2d-U4b" & ft$pilot$dataset_id == ft$pilot$dataset_id[ft$pilot$variant == "L2d-U4b"][1L]), ]; ok(grepl("no L2d-U4b row", err_msg(kl2f_planned(ft$check, fq, frame))), "a planned (data set, arm) without its U4b row is a stop S-6b")
ok(grepl("two fit tables", err_msg(kl2f_planned(ft$check, rbind(ft$pilot, ft$check[ft$check$variant == "L2d-U3", ][1L, ]), frame))), "a fit id in both fit tables is refused")
ok(grepl("not in the frame", err_msg(kl2f_planned(ft$check, ft$pilot, frame[-1L, ]))), "a planned data set that is not in the frame is refused")
# repro, probe, xbprobe, u0, units
pres <- do.call(rbind, lapply(seq_len(nrow(planned)), function(i) data.frame(dataset_id = planned$dataset_id[i], arm = planned$arm[i], group = planned$group[i], rate_id = planned$rate_id[i], k0_ok = TRUE, eligible_repro = TRUE, t_completed = TRUE, stringsAsFactors = FALSE)))
rp <- kl2f_make_repro(planned, pres, expected = KEXP)
ok(all(rp$table$variant == "F-L2d-U0") && all(endsWith(rp$table$fit_ids, "__default")) && all(rp$table$fit_variant == "default") && nrow(rp$table) == sum(planned$in_check) && rp$n_check == sum(planned$in_check) && all(paste(rp$table$dataset_id, rp$table$arm) %in% paste(planned$dataset_id, planned$arm)[planned$in_check]),
   "the repro table: F-L2d-U0 rows on the check set in both arms, whose fit id is the stored default fit (no draw)")
pres2 <- pres; pres2$eligible_repro[pres2$arm == "oracle"] <- FALSE; rp2 <- kl2f_make_repro(planned, pres2, expected = KEXP)
ok(!any(rp2$table$arm == "oracle") && nrow(rp2$table) < nrow(rp$table), "a (data set, arm) whose K0 is not eligible is not in item R")
ok(grepl("S-6c", err_msg(kl2f_make_repro(planned, transform(pres, eligible_repro = FALSE)))) && grepl("S-6b", err_msg(kl2f_make_repro(planned, pres, expected = c(planned = 1L, repro = 1L, probe_form = 1L, units = 1L)))), "no eligible check-set row is a stop S-6c; more rows than the plan's 30 a stop S-6b")
pr <- kl2f_make_probe(fc, pres, planned[planned$in_check, ], fc$fit_ids, expected = KEXP)
ok(all(paste(pr$table$dataset_id, pr$table$arm) %in% paste(planned$dataset_id, planned$arm)[planned$in_check]) && all(pr$table$row_id %in% fc$row_id) && identical(pr$table$task, seq_len(nrow(pr$table))) && setequal(pr$table$variant, KL2F$fit_members) && nrow(pr$table) == 3L * sum(planned$in_check),
   "the probe table: the check set's rows of the fc table, all three forms, task numbers 1..n")
ok(all(vapply(seq_len(nrow(pr$table)), function(i) isTRUE(all.equal(pr$table[i, setdiff(names(pr$table), "task")], fc[match(pr$table$row_id[i], fc$row_id), setdiff(names(fc), "task")], check.attributes = FALSE)), NA)), "a probe row equals its fc row in every column but task")
pxb <- kl2f_make_probe(xb, pres, planned[planned$in_check, ], xb$fit_ids, expected = KEXP, kind = "xbprobe")
ok(setequal(pxb$table$variant, KL2F$xb_members) && all(pxb$table$purpose == "L2d-s6-fc-xb") && all(endsWith(pxb$table$fit_ids, "-xb")) && all(pxb$table$row_id %in% xb$row_id), "the xbprobe table: the check set's rows of the xb table, the -xb variants only")
ok(grepl("not a row of the fc table", err_msg(kl2f_probe_table(fc, "nonexistent"))) && grepl("not a row of the xb table", err_msg(kl2f_probe_table(xb, "nonexistent", "xbprobe"))), "a probe row that is not in its parent table is refused")
ok(grepl("S-6c", err_msg(kl2f_make_probe(fc, pres, planned[planned$in_check, ], character(0), expected = KEXP))), "no check-set fit that is ok with a map: no probe (a stop S-6c)")
only_u3 <- fc$fit_ids[fc$variant == "F-L2d-U3"]
ok(grepl("S-6c", err_msg(kl2f_make_probe(fc, pres, planned[planned$in_check, ], only_u3, expected = KEXP))) && grepl("F-L2d-U4a, F-L2d-U4b", err_msg(kl2f_make_probe(fc, pres, planned[planned$in_check, ], only_u3, expected = KEXP))), "S6: a form with no probe row (here U4a and U4b) is a stop S-6c that names the forms")
ok(grepl("F-L2d-U3-xb", err_msg(kl2f_make_probe(xb, pres, planned[planned$in_check, ], xb$fit_ids[xb$variant != "F-L2d-U3-xb"], expected = KEXP, kind = "xbprobe"))), "S6: the same for the xb probe")
ver1_f <- local({ ex <- parse(file.path(study, "R", "kn_l2d_s6_fc_make_tasks.R")); e <- new.env(parent = globalenv()); for (x in ex) if (is.call(x) && identical(as.character(x[[2L]]), "kl2f_make_probe")) eval(x, e); e$kl2f_make_probe })
ok(setequal(ver1_f(fc, pres, planned[planned$in_check, ], only_u3, expected = KEXP)$table$variant, "F-L2d-U3"), "made to fail: Ver1's function took the same input without a stop (the form with no row went untested)")
fewer <- fc$fit_ids[!(fc$dataset_id == planned$dataset_id[planned$in_check][1L] & fc$arm == planned$arm[planned$in_check][1L])]
pf <- kl2f_make_probe(fc, pres, planned[planned$in_check, ], fewer, expected = KEXP); ok(nrow(pf$table) == 3L * (sum(planned$in_check) - 1L) && all(pf$n_by_variant == sum(planned$in_check) - 1L), "S6: fewer than 30 probe rows with at least one per form is not a stop")
presT <- pres; presT$t_completed[presT$arm == "default"] <- FALSE; ok(!any(kl2f_make_probe(fc, presT, planned[planned$in_check, ], fc$fit_ids, expected = KEXP)$table$arm == "default"), "a data set without a completed T is not in the probe")
ok(grepl("S-6b", err_msg(kl2f_make_probe(fc, pres, planned[planned$in_check, ], fc$fit_ids, expected = c(planned = 1L, repro = 1L, probe_form = 1L, units = 1L)))), "more than 30 probe rows of a form is a stop S-6b")
pres3 <- pres; pres3$k0_ok[1:3] <- FALSE; pres3$eligible_repro[1:3] <- FALSE
rp3 <- kl2f_make_repro(planned, pres3, expected = KEXP); u0 <- kl2f_make_u0(planned, pres3, rp3$table)
ok(!is.null(u0) && nrow(u0) + sum(paste(pres3$dataset_id, pres3$arm)[1:3] %in% paste(rp3$table$dataset_id, rp3$table$arm)) == 3L && all(u0$variant == "F-L2d-U0") && !any(u0$row_id %in% rp3$table$row_id), "the u0 table: one row per (data set, arm) where K0 fails, without the item R rows")
ok(is.null(kl2f_make_u0(planned, pres, rp$table)), "no row is needed beyond item R: no u0 table (0 rows)")
sel <- data.frame(dataset_id = c(planned$dataset_id, planned$dataset_id[planned$arm == "oracle"][1:3]), stratum = c(rep("avg_core", nrow(planned)), rep("evt", 3L)), arms = "oracle,default", stringsAsFactors = FALSE)
sel$arms[sel$dataset_id %in% planned$dataset_id[planned$rate_id == "r1"]] <- "oracle,default"
ut <- kl2f_make_units(planned, sel, pres3, expected = KEXP)
ok(nrow(ut) == length(unique(planned$dataset_id)) && all(ut$in_pilot == "in") && all(ut$purpose == "L2d-s6-fc-units") && all(ut$row_id == paste0(ut$dataset_id, "__l2d_s6_fc_units")), "the units table: one row per data set, purpose L2d-s6-fc-units")
dm_ok <- function(d, a) ut[[paste0("dm_", a)]][ut$dataset_id == d]
bad_pr <- pres3[pres3$k0_ok %in% FALSE, ]
ok(all(vapply(seq_len(nrow(bad_pr)), function(i) dm_ok(bad_pr$dataset_id[i], bad_pr$arm[i]) == "F-L2d-U0", NA)) && sum(c(ut$dm_oracle, ut$dm_default, ut$dm_both) == "F-L2d-U0") == 3L && all(ut$dm_oracle[ut$rate_id == "r1"] == "") && all(ut$dm_both[ut$rate_id != "r1"] == ""),
   "the units table names the default member of each arm as fixed at 6.12: F-L2d-U0 exactly where the presence table has k0_ok FALSE, K0 elsewhere, empty for an arm the data set does not have")
ok(all(c("strata_oracle", "strata_default", "strata_both") %in% names(ut)) && all(grepl("avg_core", ut$strata_oracle[ut$rate_id != "r1"])) && any(grepl("evt;avg_core|avg_core;evt", ut$strata_oracle)) && all(ut$strata_both[ut$rate_id != "r1"] == "") && all(ut$strata_default[ut$rate_id == "r1"] == ""), "the units table carries the strata of each arm from stage 3's selection table")
ok(grepl("S-6b", err_msg(kl2f_make_units(planned, sel, pres3))) && grepl("no presence row", err_msg(kl2f_make_units(planned, sel, pres3[-1L, ], expected = KEXP))), "the units table asserts the plan's data sets and needs the presence table")
ds_a <- planned$dataset_id[planned$arm == "oracle"][5L]; ds_b <- planned$dataset_id[planned$arm == "oracle"][1L]
ok(identical(kl2f_strata_of(sel, ds_a, "oracle"), "avg_core") && identical(kl2f_strata_of(sel, ds_b, "oracle", data.frame(dataset_id = ds_b)), "avg_core;evt;hng") && identical(kl2f_strata_of(sel, ds_a, "default", data.frame(dataset_id = ds_a)), "avg_core") &&
     identical(kl2f_strata_of(data.frame(dataset_id = "a", stratum = "avg_ext", arms = "default"), "a", "oracle"), ""), "the strata of a (data set, arm): sorted names joined by `;`, hng from the hng list on the oracle arm, only the arms of the selection row")
ok(all(.kl2f_set_has(c("avg_core", "avg_ext;evt", "evt", NA), "avg") == c(TRUE, TRUE, FALSE, FALSE)) && all(.kl2f_set_has(c("avg_core;hng", "hng"), "hng")) && identical(.kl2f_set_has("avg_ext", "avg_core"), FALSE), "a stratum set: avg is avg_core or avg_ext")
m <- kl2f_manifest_update(NULL, data.frame(role = "output", file = "tables/a.tsv", sha256 = "aa")); m2 <- kl2f_manifest_update(m, data.frame(role = "output", file = "tables/b.tsv", sha256 = "bb"))
ok(nrow(m2) == 3L && sum(m2$role == "provisional") == 1L && m2$file[m2$role == "provisional"] == "no" && setequal(m2$file[m2$role == "output"], c("tables/a.tsv", "tables/b.tsv")), "the manifest keeps earlier outputs, replaces a table that is made again, and says `provisional no`")
}

# ---------------------------------------------------------------- fixtures: forecast records of the seven members of stage 6 -----------------------------------------------------------------
UK <- c("2.2.2.2", "3.2.2.2", "2.3.2.2", "1.2.2.2", "2.1.2.2", "2.2.3.2", "2.2.1.2", "3.3.2.2")
IN_DOMAIN <- c(TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, FALSE, FALSE)
LEV <- matrix(c(2L, 2L, 2L, 2L, 3L, 3L, 3L, 2L), ncol = 2L)       # the fitted set: per chromosome the lowest and the highest copy number; 2.2.1.2 is outside it, 3.3.2.2 inside it (both outside the domain)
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
mk_map6 <- function(d, kind) {
  set.seed(seed_of("map", d)); base <- 0.3 + stats::rnorm(length(UK), 0, 0.05)
  set.seed(seed_of("map", d, kind)); noise <- stats::rnorm(length(UK), 0, 0.03)
  mean <- switch(kind, default = base, U3 = base + noise, U4a = base + noise, U4b = base + noise, U2 = base + noise, neutral = rep(0.3, length(UK)), true = base + 2 * noise, stop("kind"))
  data.frame(k = UK, mean = mean, in_domain = IN_DOMAIN, stringsAsFactors = FALSE)
}
xbmap <- function(m) { m$mean[7L] <- m$mean[7L] + 0.05; m }      # the export's map differs from the fit's only at the karyotype outside the fitted set (2.2.1.2)
mk_run6 <- function(d, rate, method, variant, arm_key, map, beta, fit_id = "", fit_sha = "", seed_tag = "", fit_info = NULL) {
  set.seed(seed_of("reps", d, paste(map$mean, collapse = ","), seed_tag))
  hz <- c("11", "26", "70")
  reps <- lapply(1:5, function(i) { r <- lapply(hz, function(h) { v <- stats::runif(nrow(map)) * pmax(map$mean, 0.01); v <- v / sum(v); stats::setNames(v, map$k) }); stats::setNames(r, hz) })
  q <- stats::setNames(lapply(hz, function(h) fm_replicate_mean(lapply(reps, function(r) r[[h]]))), hz)
  x0 <- kn_e2_on(PARENT, map$k); x0 <- x0 / sum(x0)
  want <- as.integer(kn_run2_seed(kn_run2_fc_seed_keys(d)) %% 2147483646L + 1L)
  rec <- list(dataset_id = d, method = method, arm = arm_key, variant = variant, beta_fit = if (nzchar(fit_id)) beta else NA_real_, beta_forecast = beta,
       fit_ids = data.frame(fit_id = fit_id, sha256 = fit_sha, stringsAsFactors = FALSE)[nzchar(fit_id), , drop = FALSE], map = map, x0 = x0, start_share = 1,
       engine = list(name = "alfakR::predict_evo ABM", beta = beta, settings = KE2$abm, replicates = 5L, abm_seeds = want, replicate_seeds = NULL, replicate_seed_keys = NULL, test_override = FALSE,
                     build = list(package = "alfakR", version = "x", remote_sha = "y", build_id = "BUILD1")),
       replicates = reps, q = q, status = stats::setNames(rep("ok", 3L), hz), run_status = "ok", message = "", extra = list())
  if (!is.null(fit_info)) rec$fit_info <- fit_info
  rec
}
mk_info <- function(rec, id, parent = NULL) list(rec = rec, status = rec$run_status, result_sha = "R", sha_now = "R", parent_sha = parent %||% paste0("PAR_", rec$dataset_id), node = "nodeA", forecast_id = id, run = NULL, file = "f")
# one (data set, arm): the records of all members, the fits (default, the new forms, the export records, U2), the target. `xb = FALSE`: no export records
mk_pieces6 <- function(d, rate, arm, with_u0 = FALSE, xb = TRUE) {
  ak <- kl2f_arm_key(arm, rate); beta <- kl2f_beta_row(arm, beta_of[[rate]])
  fid <- function(v) kl2f_fit_id(d, arm, rate, v); sha <- function(v) paste0("S_", v)
  md <- mk_map6(d, "default")
  recs <- list(K0 = mk_info(mk_run6(d, rate, "karst", "none", ak, md, beta, fid("default"), sha("default")), kl2f_e_fc_id(d, arm, rate, "K0")))
  for (f in KL2F$forms) {
    m <- mk_map6(d, f); v <- paste0("F-L2d-", f); fv <- paste0("L2d-", f)
    fi <- list(levels = LEV, reference = "2.2.2.2", form = sub("[ab]$", "", f), outside_rule = "continue")
    recs[[v]] <- mk_info(mk_run6(d, rate, "karst", v, ak, m, beta, fid(fv), sha(fv), fit_info = fi), kl2f_fc_id(d, arm, rate, v))
    if (xb) { vx <- paste0(v, "-xb"); fix <- fi; fix$outside_rule <- "flat"; recs[[vx]] <- mk_info(mk_run6(d, rate, "karst", vx, ak, xbmap(m), beta, fid(paste0(fv, "-xb")), sha(paste0(fv, "-xb")), fit_info = fix), kl2f_fc_id(d, arm, rate, vx)) }
  }
  recs[["F-L2d-U2"]] <- mk_info(mk_run6(d, rate, "karst", "F-L2d-U2", ak, mk_map6(d, "U2"), beta, fid("L2d-U2"), sha("L2d-U2")), kl2f_fc_id(d, arm, rate, "F-L2d-U2"))
  recs$N <- mk_info(mk_run6(d, rate, "ref_neutral", "none", kl2f_arm_key(arm, rate, "ref_neutral"), mk_map6(d, "neutral"), beta), kl2f_e_fc_id(d, arm, rate, "N"))
  recs$T <- mk_info(mk_run6(d, rate, "ref_true_landscape", "none", "both", mk_map6(d, "true"), beta_of[[rate]]), kl2f_e_fc_id(d, arm, rate, "T"))
  if (with_u0) recs[["F-L2d-U0"]] <- mk_info(mk_run6(d, rate, "karst", "F-L2d-U0", ak, md, beta, fid("default"), sha("default")), kl2f_fc_id(d, arm, rate, "F-L2d-U0"))
  fv_all <- c("default", paste0("L2d-", KL2F$forms), paste0("L2d-", KL2F$forms, "-xb"), "L2d-U2")
  fits <- stats::setNames(lapply(fv_all, function(v) list(id = fid(v), sha_now = sha(v), result_sha = sha(v))), fv_all)
  target <- mk_target(d)
  stored <- list(); for (m in c("K0", "N", "T")) stored[m] <- list(kl2f_units_of(recs[[m]]$rec, target, ke4_target_horizons(target)$scored))
  list(id = data.frame(dataset_id = d, base_id = "101", group = "iso", condition_id = "C1", rate_id = rate, generator = "abm_karst", design_id = "D1", beta_own = beta_of[[rate]], in_pilot = "in", strata = "avg_core;evt", stringsAsFactors = FALSE),
       arm = arm, recs = recs, fits = fits, target = target, stored = stored)
}
unit_rec6 <- function(p, planned = "K0") kl2f_unit_record(p$id, p$arm, p$recs, p$fits, p$target, NULL, p$stored, planned_default = planned)

# ============================================================ 5 =====================================================================================================
if (5L %in% sections) {
cat("== 5. the unit record: members, pairs, identity (a) to (c), the map facts of T-f ==\n")
p <- mk_pieces6("dsB", "lit2", "oracle", with_u0 = TRUE); r <- unit_rec6(p)
xm <- c(KL2F$fit_members, KL2F$xb_members, KL2F$u2_member)
ok(nrow(r$pair) == 7L && setequal(r$pair$member, xm) && all(r$pair$id_a %in% TRUE) && all(r$pair$id_b %in% TRUE) && all(r$pair$id_c %in% TRUE) && all(r$pair$reason == "") && all(r$pair$default_source == "E"), "all checks hold for the seven pairs (the three forms, their -xb members and U2, each against K0): (a) (b) (c) hold, the default member is K0")
ok(setequal(unique(r$members$member), KL2F$members) && nrow(r$members) == 3L * length(KL2F$members) && all(r$members$status == "ok") && length(KL2F$members) == 11L, "the unit rows: eleven members, three horizons, status ok")
ok(r$item_d$n_compared == 1L && r$item_d$n_equal == 1L, "item D: K0 and F-L2d-U0 (equal maps and rate) are compared and equal; the other members' maps differ")
ok(all(r$item_s$stored_present) && setequal(r$item_s$member, c("K0", "N", "T")), "item S rows for K0, N and T")
f <- r$facts
ok(nrow(f) == 6L && setequal(paste(f$member, f$versus), c(paste(KL2F$fit_members, "U2"), paste(KL2F$xb_members, "fit"))), "the facts beside the pair: each new form against U2, each -xb member against its fit's member")
fx <- f[f$versus == "fit", ]
ok(all(fx$n_in == 6L) && all(fx$n_out_in == 1L) && all(fx$n_out_out == 1L) && all(fx$n_out == 2L) && all(fx$share_diff_in == 0) && all(fx$share_diff_out_in == 0) && all(fx$share_diff_out_out == 1) && all(abs(fx$max_abs_out_out - 0.05) < 1e-12) && all(fx$max_abs_out == fx$max_abs_out_out),
   "T-f: an -xb map differs from its fit's only outside the fitted set: nothing inside the domain, nothing outside the domain within the fitted set, everything outside the fitted set (by 0.05)")
pm <- r$pair[r$pair$member == "F-L2d-U3", ]
ok(pm$n_in == 6L && pm$n_out_in == 1L && pm$n_out_out == 1L && pm$n_out == 2L && pm$share_diff_in == 1 && pm$share_diff_out_in == 1 && pm$share_diff_out_out == 1 && pm$n_map == 8L, "the pair's map facts have the three classes: 6 karyotypes inside the domain, 1 outside it within the fitted set, 1 outside the fitted set")
pu <- r$pair[r$pair$member == "F-L2d-U2", ]; ok(is.na(pu$n_out_in) && is.na(pu$share_diff_out_out) && pu$n_out == 2L && !is.na(pu$share_diff_out), "U2's record carries no fit_info: its facts have the outside-domain total but not the split")
mf0 <- kl2f_map_facts(list(map = mk_map6("m1", "default")), list(map = mk_map6("m1", "default")), LEV); ok(isTRUE(mf0$map_identical) && mf0$share_diff_in == 0 && mf0$max_abs_out_out == 0, "two equal maps: nothing differs")
m3 <- mk_map6("m1", "default"); m4 <- m3; m4$in_domain[1L] <- FALSE; ok(isFALSE(kl2f_map_facts(list(map = m3), list(map = m4), LEV)$in_domain_equal) && is.na(kl2f_map_facts(list(map = m3), list(map = m4), LEV)$share_diff_in), "a different in_domain in the two maps gives no facts (asserted identical)")
ok(is.na(kl2f_map_facts(list(map = NULL), list(map = m3))$n_map) && isFALSE(kl2f_map_facts(list(map = m3[2:1, ]), list(map = m3))$same_keys), "a missing map or other karyotypes: no facts")
ok(identical(kl2f_in_set(c("2.2.2.2", "3.3.2.2", "2.2.1.2", "4.2.2.2", "2.2.2"), LEV), c(TRUE, TRUE, FALSE, FALSE, FALSE)) && all(is.na(kl2f_in_set("2.2.2.2", NULL))), "the fitted set: every copy number inside the lowest and highest of its chromosome")
# one member's (a) fails: its pair only
pm <- p; pm$fits[["L2d-U4a"]]$sha_now <- "CHANGED"; ru <- unit_rec6(pm)
ok(identical(ru$pair$id_a[ru$pair$member == "F-L2d-U4a"], FALSE) && all(ru$pair$id_a[ru$pair$member != "F-L2d-U4a"] %in% TRUE) && grepl("first member", ru$pair$reason[ru$pair$member == "F-L2d-U4a"]), "identity (a) fails for the member whose fit changed after the forecast, and only for that member")
pm <- p; pm$fits[["L2d-U3-xb"]]$sha_now <- "CHANGED"; ru <- unit_rec6(pm); ok(identical(ru$pair$id_a[ru$pair$member == "F-L2d-U3-xb"], FALSE) && all(ru$pair$id_a[ru$pair$member != "F-L2d-U3-xb"] %in% TRUE), "the same for an export record that changed after its forecast")
pm <- p; pm$recs[["F-L2d-U3-xb"]]$rec$fit_ids$fit_id <- p$fits[["L2d-U3"]]$id; ru <- unit_rec6(pm); ok(identical(ru$pair$id_a[ru$pair$member == "F-L2d-U3-xb"], FALSE), "an -xb forecast that names the stored fit instead of the export record fails identity (a) (the fit-root rule's ids)")
pm <- p; pm$recs[["F-L2d-U3-xb"]] <- NULL; ru <- unit_rec6(pm)
ok(is.na(ru$pair$id_a[ru$pair$member == "F-L2d-U3-xb"]) && all(ru$members$status[ru$members$member == "F-L2d-U3-xb"] == "missing") && all(ru$members$status[ru$members$member == "F-L2d-U3"] == "ok") && nrow(ru$facts) == 5L, "a member without a record is missing, its pair is not asked, the others are not touched")
pm <- p; pm$recs[["F-L2d-U3-xb"]]$rec$variant <- "F-L2d-U3"; ok(grepl("not the record of its place", err_msg(unit_rec6(pm))), "an -xb record that claims the variant of the fit is a defect")
pm <- p; pm$recs[["F-L2d-U3"]]$rec$arm <- "default"; ok(grepl("not the record of its place", err_msg(unit_rec6(pm))), "a record of another arm is a defect")
pm <- p; pm$recs$N$rec$dataset_id <- "other"; ok(grepl("not the record of its place", err_msg(unit_rec6(pm))), "a record of another data set is a defect")
# the default member of 6.12
pm <- p; pm$fits$default$sha_now <- "OTHER"
ok(grepl("stop S-6d: .*K0 was chosen as the default member at step 6.12 and fails identity \\(a\\) now", err_msg(unit_rec6(pm))), "a K0 chosen at 6.12 whose fit file changed since stops the unit task (S-6d)")
pm <- p; pm$recs$K0 <- NULL; ok(grepl("stop S-6d: .*no completed record now", err_msg(unit_rec6(pm))), "a K0 chosen at 6.12 that is absent now stops the unit task (S-6d)")
ru <- unit_rec6(p, "F-L2d-U0"); ok(all(ru$pair$default_source == "L2d") && all(ru$pair$id_a %in% TRUE) && all(ru$members$source_member[ru$members$member == "default"] == "F-L2d-U0"), "a K0 that passes now but was replaced at 6.12 is not used: the default member is the F-L2d-U0 of the units table")
pm <- p; pm$recs[["F-L2d-U0"]] <- NULL; ru <- unit_rec6(pm, "F-L2d-U0"); ok(all(is.na(ru$pair$default_source)) && all(is.na(ru$pair$id_a)) && all(ru$members$status[ru$members$member == "default"] == "missing") && all(ru$members$status[ru$members$member == "F-L2d-U3"] == "ok"), "only a planned F-L2d-U0 without a completed record leaves the default member `missing`")
ok(grepl("is not given", err_msg(kl2f_unit_record(p$id, p$arm, p$recs, p$fits, p$target, NULL, p$stored))) && grepl("is not given", err_msg(unit_rec6(p, "other"))), "the default member of 6.12 must be given (K0 or F-L2d-U0)")
pm <- p; pm$recs$T <- NULL; ru <- unit_rec6(pm); ok(all(ru$pair$id_b %in% TRUE) && all(ru$members$status[ru$members$member == "T"] == "missing"), "without a completed T, (b) holds (the parent of T is not asked) and the T units are `missing`")
pm <- p; pm$recs[["F-L2d-U3"]]$rec$engine$abm_seeds[1L] <- 7L; ru <- unit_rec6(pm); ok(identical(ru$pair$id_b[ru$pair$member == "F-L2d-U3"], FALSE) && grepl("b3", ru$pair$reason[ru$pair$member == "F-L2d-U3"]) && all(ru$pair$id_b[ru$pair$member != "F-L2d-U3"] %in% TRUE), "(b) fails for the member whose abm seeds differ, and only for it")
pm <- p; pm$recs[["F-L2d-U4b-xb"]]$rec$map <- pm$recs[["F-L2d-U4b-xb"]]$rec$map[c(2L, 1L, 3:8), ]; ru <- unit_rec6(pm); ok(identical(ru$pair$id_c[ru$pair$member == "F-L2d-U4b-xb"], FALSE), "(c) fails when an -xb map holds the karyotypes in another order")
pm <- p; pm$recs$K0$rec$q[["11"]][1L] <- pm$recs$K0$rec$q[["11"]][1L] * 1.5; ok(grepl("not the mean of its replicates", err_msg(unit_rec6(pm))), "a record whose q is not the mean of its replicates is a defect (the unit task stops)")
pd <- mk_pieces6("dsC", "lit2", "default"); rd <- unit_rec6(pd); ok(all(rd$pair$id_b %in% TRUE) && pd$recs$K0$rec$beta_forecast == 5e-5, "default arm: all members at 5e-5, (b) holds against the row's rate")
pr1 <- mk_pieces6("dsD", "r1", "both"); rr1 <- unit_rec6(pr1); ok(all(rr1$pair$id_b %in% TRUE) && rr1$arm == "both" && all(rr1$pair$arm == "both"), "r1: the pairs are filed under arm both and hold")
ok(grepl("not a record", err_msg(stop("not a record"))) && is.null(kl2f_facts_rows(p$id, "oracle", list(`F-L2d-U3` = list(info = NULL), `F-L2d-U2` = list(info = NULL)))), "no facts rows when no member holds a record")
}

# ---------------------------------------------------------------- the world of sections 6 to 8 ------------------------------------------------------------------------------
mk_cells <- function() { x <- expand.grid(condition_id = "C1", design_id = "D1", generator = c("abm_karst", "abm_alfak"), measure = c("forecast_h1", "forecast_h2", "forecast_h3"), rate_set = c("main", "r1 control"), stringsAsFactors = FALSE); x$label <- ""; x }
# seven bases, one data set each, both arms: the records, and the planned rows with their strata
build_world6 <- function(n_base = 7L, edit = function(pp, i, a) pp) {
  frame <- mk_frame(n_base = n_base, groups = "iso", rates = "lit1"); ds <- mk_ds(frame); recs <- list(); plr <- list()
  for (i in seq_len(nrow(ds))) for (a in kl2f_arms_of(ds$rate_id[i])) {
    pp <- mk_pieces6(ds$dataset_id[i], ds$rate_id[i], a); pp$id$base_id <- frame$base_id[i]; pp$id$generator <- ds$generator[i]; pp$id$strata <- if (a == "oracle") "avg_core;evt" else "avg_core"
    pp <- edit(pp, i, a)
    recs[[length(recs) + 1L]] <- unit_rec6(pp); plr[[length(plr) + 1L]] <- data.frame(dataset_id = ds$dataset_id[i], group = "iso", rate_id = ds$rate_id[i], arm = a, generator = ds$generator[i], in_pilot = "in", strata = pp$id$strata, stringsAsFactors = FALSE)
  }
  list(recs = recs, planned = do.call(rbind, plr), cells = mk_cells(), frame = frame, ds = ds)
}

# ============================================================ 6 =====================================================================================================
if (6L %in% sections) {
cat("== 6. row F per form, beside U2 and the -xb members, the paired differences, the assembly of the tables (U 14.4, 15.3) ==\n")
st <- function(D, lo, hi, g, glo, n = 10L, status = "ok") list(n_base = n, status = status, D = D, D_low = lo, D_high = hi, gamma = g, gamma_low = glo, ratio = if (isTRUE(glo > 0)) D / g else NA_real_, ratio_low = if (isTRUE(glo > 0)) lo / g else NA_real_, ratio_high = if (isTRUE(glo > 0)) hi / g else NA_real_)
rdy <- list(class_table = TRUE, s6d_open = FALSE, n_not_complete = 0L); sf <- function(x, den = 100L, num = 0L) { x$n_fail_den <- den; x$n_fail_num <- num; x }
ok(kl2f_word(st(0, -0.001, 0.001, 0.2, 0.1)) == "none" && kl2f_word(st(-0.05, -0.08, -0.02, 0.2, 0.1)) == "cost" && kl2f_word(st(0.05, 0.02, 0.08, 0.2, 0.1)) == "help" && kl2f_word(st(0, -0.05, 0.05, 0.2, 0.1)) == "open", "the words of the rule (unchanged): none, cost, help, open")
r <- kl2f_row(sf(st(-0.05, -0.08, -0.02, 0.2, 0.1)), rdy, "main", form = "U4a"); ok(r$row == "cost" && r$sentence == "`U4a` costs in forecasts: the log score falls by 0.05 [0.02, 0.08] nat per cell, which is 25% [10%, 40%] of the headroom.", "the cost sentence names the form (U6.5: `U3` in the place of `U2`)")
r <- kl2f_row(sf(st(0.05, 0.02, 0.08, 0.2, 0.1)), rdy, "main", form = "U3-xb"); ok(r$row == "help" && grepl("^`U3-xb` helps in forecasts on these simulations: 0.05 \\[0.02, 0.08\\], 25% \\[10%, 40%\\] of the headroom", r$sentence), "the help sentence names the form, the -xb member by its own name")
r <- kl2f_row(sf(st(0.05, 0.02, 0.08, 0.2, 0.1), den = 100L, num = 6L), rdy, "main", form = "U4b"); ok(r$row == "fail" && grepl("^`U4b` gives no forecast in 6% of the cases where `U0` does", r$sentence), "fail: more than 5% without a forecast under the form")
ok(kl2f_row(sf(st(0.05, 0.02, 0.08, 0.2, 0.1)), list(class_table = FALSE, s6d_open = FALSE, n_not_complete = 0L))$row == "not_readable" && kl2f_row(sf(st(0.05, 0.02, 0.08, 0.2, 0.1)), list(class_table = TRUE, s6d_open = TRUE, n_not_complete = 0L))$row == "not_readable" &&
     kl2f_row(sf(st(0.05, 0.02, 0.08, 0.2, 0.1)), list(class_table = TRUE, s6d_open = FALSE, n_not_complete = 3L))$row == "not_readable", "order 0: no class table, stop S-6d open, or a planned forecast neither completed nor classified: not_readable")
w <- build_world6(); recs <- w$recs; planned <- w$planned; cells <- w$cells
t0 <- proc.time()[["elapsed"]]; res <- kl2f_assemble(recs, planned, cells, require_repro = FALSE); cat(sprintf("  (assembly: %d records, %.1f s)\n", length(recs), proc.time()[["elapsed"]] - t0))
ok(all(c("units", "pairs", "facts", "cells", "diff", "rowF", "position", "fig2d", "mapfacts", "counts", "identity", "checks") %in% names(res)), "every table is made")
ok(nrow(res$units) == length(recs) * 3L * length(KL2F$members) && !anyDuplicated(res$units[, c("dataset_id", "arm", "horizon", "member")]) && "strata" %in% names(res$units), "the unit table: one row per data set, arm, horizon and member (eleven members), with the strata")
ok(nrow(res$pairs) == length(recs) * 7L && !anyDuplicated(res$pairs[, c("dataset_id", "arm", "member")]) && all(res$pairs$id_a %in% TRUE), "the pair table: one row per data set, arm and member against the default")
ok(nrow(res$cells) == 7L * 7L * 15L && nrow(res$diff) == 6L * 15L && all(res$cells$kind == "vs_default") && all(res$diff$kind == "direct") && all(res$diff$measure == "log_score") && !anyDuplicated(res$cells[, c("pair", "set", "arm", "rate_set", "split_by", "level", "measure")]),
   "the cells: seven members x seven measures x 15 cells; the direct comparisons: six pairs x 15 cells, log score only, no word")
ok(sum(res$cells$main) == 3L && setequal(res$cells$member[res$cells$main], KL2F$fit_members) && all(res$cells$record[res$cells$main]) && !any(res$cells$record[res$cells$member %in% c(KL2F$xb_members, KL2F$u2_member)]) && all(grepl("^L2F\\|boot\\|U[34]a?b?-U0\\|l2d_s6\\|avg\\|oracle\\|lit1-3\\|none\\|all\\|log_score$", res$cells$key[res$cells$main])),
   "one main cell per form of record; U2 and the -xb members are beside (record FALSE); the key is L2F|boot|<F>-U0|l2d_s6|avg|oracle|lit1-3|none|all|log_score")
ok(all(res$cells$seed == vapply(res$cells$key, km_seed, 0L)) && all(res$diff$pair %in% c("U3-U2", "U4a-U3", "U4b-U4a", "U3xb-U3", "U4axb-U4a", "U4bxb-U4b")) && all(grepl("^L2F\\|boot\\|U(3|4a|4b)(xb)?-U(2|3|4a|4b)\\|l2d_s6\\|", res$diff$key)), "every cell has its seed from its key; the direct pairs are U3 - U2, U4a - U3, U4b - U4a and (b) - (a) per form")
u <- res$units; u <- u[u$arm == "oracle" & u$rate_id == "lit1", ]
mem <- function(m) { x <- u[u$member == m, ]; x[order(paste(x$dataset_id, x$horizon)), ] }
dd <- function(m1, m0) { a <- mem(m1); b <- mem(m0); tt <- mem("T"); okk <- a$status == "ok" & b$status == "ok" & tt$status == "ok" & a$truth_valid; list(d = (a$log_score - b$log_score)[okk], g = (tt$log_score - b$log_score)[okk], bs = a$base_id[okk], n = sum(okk)) }
for (m in KL2F$fit_members) {
  z <- dd(m, "default"); mc <- res$cells[res$cells$main & res$cells$member == m, ]
  ok(isTRUE(all.equal(stats::median(tapply(z$d, z$bs, mean)), mc$D, tolerance = 1e-12)) && isTRUE(all.equal(stats::median(tapply(z$g, z$bs, mean)), mc$gamma, tolerance = 1e-12)) && mc$n_units == z$n && mc$n_base == 7L && mc$n_ds_planned == 7L && mc$n_units_planned == 21L,
     sprintf("D and gamma of the main cell of %s equal the median over bases of the per-base mean of the paired differences, recomputed from the unit table", m))
}
z <- dd("F-L2d-U3-xb", "F-L2d-U3"); dx <- res$diff[res$diff$pair == "U3xb-U3" & res$diff$set == "avg" & res$diff$arm == "oracle" & res$diff$rate_set == "lit1-3" & res$diff$split_by == "none", ]
ok(nrow(dx) == 1L && isTRUE(all.equal(stats::median(tapply(z$d, z$bs, mean)), dx$D, tolerance = 1e-12)) && dx$n_units == z$n, "the paired difference (b) - (a) of U3 is the median over bases of the per-base mean of the log scores of the -xb member minus the form's, recomputed from the unit table")
z <- dd("F-L2d-U3", "F-L2d-U2"); dx <- res$diff[res$diff$pair == "U3-U2" & res$diff$set == "avg" & res$diff$arm == "oracle" & res$diff$rate_set == "lit1-3" & res$diff$split_by == "none", ]
ok(isTRUE(all.equal(stats::median(tapply(z$d, z$bs, mean)), dx$D, tolerance = 1e-12)), "the paired difference U3 - U2 is recomputed the same way (the second form in the denominator)")
rowF <- res$rowF
ok(nrow(rowF) == 7L * 15L && setequal(rowF$reading, KL2F$readings$reading) && sum(rowF$main) == 7L && sum(rowF$record) == 3L * 15L && setequal(rowF$form[rowF$record], KL2F$forms) && all(rowF$row %in% c("cost", "help", "none", "open", "open (counts)", "fail", "not_readable")),
   "row F: 15 readings for each of seven members; the three forms are the rows of record, U2 and the -xb members are beside; every row is one of the rows of N 10.2")
ok(all(rowF$n_fail_den[rowF$main] > 0) && all(rowF$n_fail_num[rowF$main] == 0L) && all(rowF$margin[rowF$main] == KL1F$margin * rowF$gamma[rowF$main]) && all(rowF$label_F %in% KL1F$label_levels), "the fail counts, the margin and stage F's label are written beside every word")
ok(all(rowF$row[rowF$reading == "default_arm" & rowF$form == "U3"] != "not_readable") && rowF$n_base[rowF$reading == "evt" & rowF$form == "U3"] == 7L && rowF$row[rowF$reading == "hng" & rowF$form == "U3"] == "open (counts)", "the readings of stratum sets: evt has its bases, hng (no data set) has none: open (counts)")
# readiness: the xb class table is the xb members' only
rr <- kl2f_assemble(recs, planned, cells, require_repro = FALSE, ready = list(class_table = TRUE, class_table_xb = FALSE, s6d_open = FALSE, pending = NULL))
ok(all(rr$rowF$row[rr$rowF$member %in% KL2F$xb_members] == "not_readable") && all(rr$rowF$row[rr$rowF$member %in% KL2F$fit_members] != "not_readable"), "without the xb class table only the -xb members' readings are not_readable; the forms of record are read")
rr <- kl2f_assemble(recs, planned, cells, require_repro = FALSE, ready = list(class_table = FALSE, class_table_xb = TRUE, s6d_open = FALSE, pending = NULL))
ok(all(rr$rowF$row[rr$rowF$member %in% KL2F$fit_members] == "not_readable") && all(rr$rowF$row[rr$rowF$member %in% KL2F$xb_members] != "not_readable") && all(rr$rowF$sentence[rr$rowF$member %in% KL2F$fit_members] == ""), "without the fc class table the forms of record are not_readable: no word, no sentence")
pend <- data.frame(dataset_id = recs[[1L]]$id$dataset_id, arm = recs[[1L]]$arm, variant = "F-L2d-U4a", stringsAsFactors = FALSE)
rr <- kl2f_assemble(recs, planned, cells, require_repro = FALSE, ready = list(class_table = TRUE, s6d_open = FALSE, pending = pend))
ok(any(rr$rowF$n_not_complete[rr$rowF$member == "F-L2d-U4a"] >= 1L) && all(rr$rowF$n_not_complete[rr$rowF$member == "F-L2d-U3"] == 0L) && any(rr$rowF$row[rr$rowF$member == "F-L2d-U4a"] == "not_readable") && all(rr$rowF$row[rr$rowF$member == "F-L2d-U3"] != "not_readable"), "a pending forecast of one form makes only that form's readings that hold it not_readable")
rr <- kl2f_assemble(recs, planned, cells, require_repro = FALSE, ready = list(class_table = TRUE, s6d_open = TRUE, pending = NULL)); ok(all(rr$rowF$row == "not_readable"), "stop S-6d open: every reading is not_readable")
# fail: one form's forecast missing for a quarter of the oracle records
rw2 <- build_world6(edit = function(pp, i, a) { if (a == "oracle" && i %% 4L == 0L) pp$recs[["F-L2d-U3"]] <- NULL; pp })
rr <- kl2f_assemble(rw2$recs, rw2$planned, rw2$cells, require_repro = FALSE); rm3 <- rr$rowF[rr$rowF$reading == "main" & rr$rowF$member == "F-L2d-U3", ]; rm4 <- rr$rowF[rr$rowF$reading == "main" & rr$rowF$member == "F-L2d-U4a", ]
ok(rm3$row == "fail" && rm3$n_fail_num > 0 && rm3$share_no_forecast > 0.05 && is.na(rm3$word) && grepl("^`U3` gives no forecast", rm3$sentence) && rm4$row != "fail" && rm4$n_fail_num == 0L, "a form without forecasts in a quarter of the cell's units: row fail for that form, none for the others")
# the stops of 9.4 (mutation of the unit records)
rec3 <- recs; i <- which(vapply(recs, function(r) r$arm == "oracle", NA))[1L]; rec3[[i]]$pair$id_a[rec3[[i]]$pair$member == "F-L2d-U3-xb"] <- FALSE
ok(grepl("stop S-6d: identity \\(a\\)", err_msg(kl2f_assemble(rec3, planned, cells, require_repro = FALSE))), "stop S-6d: identity (a) fails for an -xb pair")
rec3 <- recs; rec3[[i]]$pair$id_b[rec3[[i]]$pair$member == "F-L2d-U3"] <- FALSE; ok(grepl("stop S-6d: 1 pair\\(s\\) of the main cell fail identity \\(b\\)", err_msg(kl2f_assemble(rec3, planned, cells, require_repro = FALSE))), "stop S-6d: a pair of a form of record in the main cell fails (b)")
rec3 <- recs; rec3[[i]]$pair$id_b[rec3[[i]]$pair$member == "F-L2d-U3-xb"] <- FALSE; r3 <- kl2f_assemble(rec3, planned, cells, require_repro = FALSE)
n_xb <- function(r) r$cells$n_units[r$cells$member == "F-L2d-U3-xb" & r$cells$set == "avg" & r$cells$arm == "oracle" & r$cells$rate_set == "lit1-3" & r$cells$split_by == "none" & r$cells$measure == "log_score"]
ok(n_xb(r3) == n_xb(res) - 3L && all(r3$cells$n_units[r3$cells$member == "F-L2d-U3" & r3$cells$main] == res$cells$n_units[res$cells$member == "F-L2d-U3" & res$cells$main]), "a beside pair that fails (b) is left out (its three units), counted, not a stop; the forms of record are not touched")
rec3 <- recs; rec3[[2L]]$pair$id_c[1L] <- FALSE; ok(grepl("stop S-6d: 1 pair\\(s\\) fail identity \\(c\\)", err_msg(kl2f_assemble(rec3, planned, cells, require_repro = FALSE))), "stop S-6d: one pair fails (c)")
rec3 <- recs; rec3[[3L]]$item_d$n_equal <- rec3[[3L]]$item_d$n_compared - 1L; ok(grepl("stop S-6d: item D", err_msg(kl2f_assemble(rec3, planned, cells, require_repro = FALSE))), "stop S-6d: one unequal pair of item D")
rec3 <- recs; s <- rec3[[4L]]$item_s; s$abs_diff[!is.na(s$abs_diff) & s$column == "log_score"][1L] <- 0.01; rec3[[4L]]$item_s <- s; ok(grepl("stop S-6d: item S", err_msg(kl2f_assemble(rec3, planned, cells, require_repro = FALSE))), "stop S-6d: a unit measure differs from package E's stored score")
ok(grepl("stop S-6c: item R has not been run", err_msg(kl2f_assemble(recs, planned, cells))), "stop S-6c: without item R no table is made")
rp <- data.frame(group = "iso", arm = "oracle", rate_id = "lit1", rank = 1L, ok = FALSE, differ = "x0", node_K0 = "a", node_F = "b", stringsAsFactors = FALSE); ok(grepl("stop S-6c: item R", err_msg(kl2f_assemble(recs, planned, cells, rp))), "stop S-6c: a failed reproduction")
rp$ok <- TRUE; rr <- kl2f_assemble(recs, planned, cells, rp); ok(any(rr$identity$item == "R" & rr$identity$pass) && any(rr$identity$item == "D") && any(rr$identity$item == "S"), "the identity table holds items R, D and S")
# position, rho, map facts, counts
ok(nrow(res$position) == 7L * 15L * 4L && all(vapply(split(res$position$member, paste(res$position$form, res$position$set, res$position$arm, res$position$rate_set, res$position$split_by, res$position$level)), function(z) identical(z[-c(2L)], c("default", "N", "T")), NA)) &&
     setequal(res$position$form, c("U3", "U4a", "U4b", "U2", "U3xb", "U4axb", "U4bxb")) && any(is.finite(res$position$G)), "the position table: four members per form and cell (the default, the member, N, T)")
ok(any(res$fig2d$member == "pair") && any(res$fig2d$member == "default" & res$fig2d$horizon == "11") && setequal(unique(res$fig2d$form), c("U3", "U4a", "U4b", "U2", "U3xb", "U4axb", "U4bxb")), "the Fig. 2d table (rho per member and horizon, the pair) per form")
mfx <- res$mapfacts[res$mapfacts$member == "F-L2d-U3-xb" & res$mapfacts$versus == "fit" & res$mapfacts$set == "avg" & res$mapfacts$arm == "oracle" & res$mapfacts$rate_set == "lit1-3", ]
ok(nrow(mfx) == 1L && mfx$n_pairs == 7L && mfx$n_out_out == 7 && mfx$n_out_in == 7 && mfx$share_pairs_diff_out_out == 1 && mfx$share_pairs_diff_in == 0 && mfx$share_pairs_diff_out_in == 0 && abs(mfx$max_abs_out_out - 0.05) < 1e-12, "the map facts table: (b) against (a) differs only outside the fitted set, in every pair; inside the domain and outside it within the fitted set nothing differs")
ok(setequal(unique(paste(res$mapfacts$member, res$mapfacts$versus)), c(paste(c(KL2F$fit_members, KL2F$xb_members, KL2F$u2_member), "default"), paste(KL2F$fit_members, "U2"), paste(KL2F$xb_members, "fit"))), "the map facts table: each member against the default member, each form against U2, each -xb member against its fit")
ok(all(c("planned", "with a unit record") %in% res$counts$status_class) && any(res$counts$member == "pair:F-L2d-U3-xb" & res$counts$status_class == "n_pair") && sum(res$counts$n[res$counts$status_class == "planned"]) == nrow(planned), "the counts hold the planned rows, the unit records, per member and horizon outcomes, and the per-pair counts of every member")
# the writers: the mirrored files carry no id
dir <- file.path(scratch, "out6"); fs <- kl2f_write_outputs(res, dir, ids = unique(planned$dataset_id))
ok(all(file.exists(fs)) && all(c("l2d_s6_fc_units.tsv.gz", "l2d_s6_fc_pairs.tsv.gz", "l2d_s6_fc_facts.tsv.gz", "l2d_s6_fc_cells.tsv", "l2d_s6_fc_rowF.tsv", "l2d_s6_fc_position.tsv", "l2d_s6_fc_fig2d.tsv", "l2d_s6_fc_mapfacts.tsv", "l2d_s6_fc_counts.tsv", "l2d_s6_fc_identity.tsv", "l2d_s6_fc_diff.tsv", "checks.txt") %in% basename(fs)), "the files are written")
mir <- lapply(KL2F$mirror_names, function(n) utils::read.delim(file.path(dir, paste0(n, ".tsv")), stringsAsFactors = FALSE, colClasses = "character")); names(mir) <- KL2F$mirror_names
ok(!any(vapply(mir, function(x) any(unlist(x) %in% planned$dataset_id), NA)) && !any(vapply(mir, function(x) any(c("dataset_id", "fit_id", "split", "strata") %in% names(x)), NA)), "no mirrored file holds a data set id, a fit id or a strata column (by column name and by value)")
bad <- res$cells; bad$set[1L] <- planned$dataset_id[1L]; ok(grepl("holds an id", err_msg(kl2f_check_mirror(list(l2d_s6_fc_cells = bad), planned$dataset_id))), "mutation: an id in a mirrored table is refused")
dir2 <- file.path(scratch, "out6b"); kl2f_write_outputs(res, dir2); ok(identical(kl2f_sc_compare(c(dir, dir2)), 0L), "--compare: two score folders of the same numbers agree")
x <- utils::read.delim(file.path(dir2, "l2d_s6_fc_diff.tsv"), colClasses = "character"); x$D[1L] <- "0.123"; utils::write.table(x, file.path(dir2, "l2d_s6_fc_diff.tsv"), sep = "\t", quote = FALSE, row.names = FALSE); ok(identical(kl2f_sc_compare(c(dir, dir2)), 1L), "mutation: a changed number of the paired differences is found by --compare")
}

# ---------------------------------------------------------------- a synthetic layout on disk -----------------------------------------------------------------------------------
build_disk <- function(dir, n_base = 6L) {
  frame <- mk_frame(n_base = n_base, groups = "iso", rates = c("lit1", "r1")); ft <- mk_fit_tables6(frame)
  run2 <- file.path(dir, "run2"); root <- file.path(dir, "results_hpc", "l2d", lab); root4 <- file.path(dir, "results_hpc", "l2d", "l2d_s4_20261219")
  runrec <- function(f, status, parent = "PARENT0", node = "nodeA", message = "") kn_run2_write_tsv(data.frame(item = c("status", "result_sha256", "cmp:input_sha256:dataset", "node", "message"), value = c(status, digest::digest(file = f, algo = "sha256"), parent, node, message), stringsAsFactors = FALSE), paste0(f, ".run.tsv"))
  wfit <- function(rootdir, rate, fid, map, extra = NULL) { f <- kn_run2_out_file(rootdir, list(kind = "fit", method = "karst", rate_id = rate, row_id = fid)); kn_run2_atomic_rds(c(list(status = "ok", map = map, state = NULL), extra), f); runrec(f, "ok"); digest::digest(file = f, algo = "sha256") }
  wrec <- function(rootdir, rec, rate, id) { f <- kn_run2_out_file(rootdir, list(kind = "forecast", method = rec$method, rate_id = rate, row_id = id)); kn_run2_atomic_rds(rec, f); runrec(f, rec$run_status, parent = paste0("PAR_", rec$dataset_id), message = rec$message); invisible(f) }
  for (i in seq_len(nrow(ft$ds))) {
    d <- ft$ds$dataset_id[i]; rate <- ft$ds$rate_id[i]; tg <- mk_target(d)
    kn_run2_atomic_rds(tg, kl2f_target_file(run2, rate, d))
    for (a in kl2f_arms_of(rate)) {
      p <- mk_pieces6(d, rate, a, with_u0 = d %in% ft$check_ids); R <- p$recs
      sd <- wfit(run2, rate, p$fits$default$id, R$K0$rec$map); R$K0$rec$fit_ids$sha256 <- sd
      for (m in c(KL2F$fit_members, KL2F$xb_members)) {
        fv <- KL2F$fit_variant_of[[m]]; isx <- endsWith(m, "-xb")
        sx <- wfit(root, rate, p$fits[[fv]]$id, R[[m]]$rec$map, list(variant = fv, export_of = if (isx) sub("-xb$", "", p$fits[[fv]]$id) else NULL, extra = list(l2d = list(levels = LEV, outside_rule = if (isx) "flat" else "continue"))))
        R[[m]]$rec$fit_ids$sha256 <- sx; wrec(root, R[[m]]$rec, rate, R[[m]]$forecast_id)
      }
      su <- wfit(root4, rate, p$fits[["L2d-U2"]]$id, R[["F-L2d-U2"]]$rec$map); R[["F-L2d-U2"]]$rec$fit_ids$sha256 <- su; wrec(root4, R[["F-L2d-U2"]]$rec, rate, R[["F-L2d-U2"]]$forecast_id)
      if (!is.null(R[["F-L2d-U0"]])) { R[["F-L2d-U0"]]$rec$fit_ids$sha256 <- sd; wrec(root, R[["F-L2d-U0"]]$rec, rate, R[["F-L2d-U0"]]$forecast_id) }
      wrec(run2, R$K0$rec, rate, R$K0$forecast_id); wrec(run2, R$N$rec, rate, R$N$forecast_id)
      tf <- kn_run2_out_file(run2, list(kind = "forecast", method = "ref_true_landscape", rate_id = rate, row_id = R$T$forecast_id)); if (!file.exists(tf)) wrec(run2, R$T$rec, rate, R$T$forecast_id)
      for (m in c("K0", "N", "T")) kn_run2_atomic_rds(list(units = p$stored[[m]]), kl2f_score_file(run2, m, rate, R[[m]]$forecast_id))
    }
  }
  list(frame = frame, ft = ft, run2 = run2, root = root, root4 = root4, ds = ft$ds)
}

# ============================================================ 7 =====================================================================================================
if (7L %in% sections) {
cat("== 7. the readers on a synthetic layout on disk, the fit-root rule, the unit step, the task tables end to end, the protocol hash files ==\n")
wd <- file.path(scratch, "world"); w <- build_disk(wd); root <- w$root; run2 <- w$run2; root4 <- w$root4; frame <- w$frame
ok(file.exists(file.path(root, "forecasts", "karst", "lit1")) && file.exists(file.path(root4, "forecasts", "karst", "lit1")) && !any(grepl("l2d_s6", list.files(run2, recursive = TRUE))) && !any(grepl("F-L2d-U2", list.files(root, recursive = TRUE))) && !any(grepl("-xb", list.files(root4, recursive = TRUE))),
   "the layout: the stage-6 label folder holds the new forms' fits, the export records and the six forecasts; stage 4's folder only U2's; nothing of stage 6 below run2/")
d1 <- w$ds$dataset_id[w$ds$rate_id == "lit1"][1L]
inf <- kl2f_info(root, "karst", "lit1", kl2f_fc_id(d1, "oracle", "lit1", "F-L2d-U3-xb"))
ok(kl1f_done(inf) && inf$status == "ok" && identical(inf$sha_now, inf$result_sha) && identical(inf$rec$fit_ids$fit_id, kl2f_fit_id(d1, "oracle", "lit1", "L2d-U3-xb")) && identical(inf$rec$fit_info$outside_rule, "flat"), "kl2f_info reads an -xb forecast: its fit id is the export record's, its fit_info says flat")
fi <- kl2f_fit_info(root, "lit1", kl2f_fit_id(d1, "oracle", "lit1", "L2d-U3-xb")); ok(isTRUE(fi$completed) && fi$sha_now == fi$result_sha && fi$status == "ok" && identical(fi$sha_now, inf$rec$fit_ids$sha256), "kl2f_fit_info reads the export record the way the fit-root rule says (under the stage-6 root), without opening it")
pl0 <- kl2f_planned(w$ft$check, w$ft$pilot, frame); pres0 <- data.frame(dataset_id = pl0$dataset_id, arm = pl0$arm, k0_ok = TRUE, stringsAsFactors = FALSE)
sel0 <- data.frame(dataset_id = pl0$dataset_id, stratum = "avg_core", arms = "oracle,default", stringsAsFactors = FALSE)
ut <- kl2f_make_units(pl0, sel0, pres0, expected = NULL); row <- ut[ut$dataset_id == d1, ]
rd <- kl2f_read_dataset(row, root, run2, root4)
ok(length(rd$records) == 2L && all(vapply(rd$records, function(r) all(r$pair$id_a %in% TRUE) && all(r$pair$id_b %in% TRUE) && all(r$pair$id_c %in% TRUE) && nrow(r$pair) == 7L, NA)) && all(c("target", "record:F-L2d-U3-xb:oracle", "record:F-L2d-U2:oracle", "fit:L2d-U3-xb:oracle", "fit:L2d-U2:oracle", "fit:L2d-U4b:default", "score:K0:oracle") %in% names(rd$inputs)),
   "the unit step reads the records of both arms from the files: the seven pairs hold (a) to (c) (an -xb forecast against its export record, U2 against stage 4's fit), the inputs' sha256 are collected")
ok(all(vapply(rd$records, function(r) identical(r$id$strata, "avg_core"), NA)) && all(vapply(rd$records, function(r) all(r$facts$n_out_out == 1L) , NA)) && all(rd$records[[1L]]$pair$n_out_out[rd$records[[1L]]$pair$member %in% KL2F$fit_members] == 1L), "the strata of the units table reach the unit record, and the facts use the fitted set the forecast task copied")
d2 <- w$ds$dataset_id[w$ds$rate_id == "r1"][1L]; rdr1 <- kl2f_read_dataset(transform(ut[ut$dataset_id == d2, ]), root, run2, root4)
ok(length(rdr1$records) == 1L && rdr1$records[[1L]]$arm == "both" && all(rdr1$records[[1L]]$pair$id_a %in% TRUE), "an r1 data set has one pair set, filed under arm both")
f <- file.path(root, "fits", "karst", "lit1", paste0(kl2f_fit_id(d1, "oracle", "lit1", "L2d-U3-xb"), ".rds")); file.copy(f, paste0(f, ".bak")); kn_run2_atomic_rds(list(x = 1), f)
rdm <- kl2f_read_dataset(row, root, run2, root4); ok(identical(rdm$records[[1L]]$pair$id_a[rdm$records[[1L]]$pair$member == "F-L2d-U3-xb"], FALSE) && all(rdm$records[[1L]]$pair$id_a[rdm$records[[1L]]$pair$member != "F-L2d-U3-xb"] %in% TRUE), "mutation: an export record rewritten after its forecast fails (a) for its member only"); file.copy(paste0(f, ".bak"), f, overwrite = TRUE)
# the fit-root rule in the task's file check: the row's fit id is looked up under the root the variant names
fx_ids <- kl2f_make_xb(pl0, expected = NULL); r1 <- fx_ids[fx_ids$dataset_id == d1 & fx_ids$arm == "oracle" & fx_ids$variant == "F-L2d-U3-xb", ]
fr <- kl2f_fit_root(r1$variant, root, run2); ff <- kn_run2_out_file(fr, list(kind = "fit", method = "karst", rate_id = r1$rate_id, row_id = r1$fit_ids))
ok(file.exists(ff) && file.exists(paste0(ff, ".run.tsv")) && !file.exists(kn_run2_out_file(run2, list(kind = "fit", method = "karst", rate_id = r1$rate_id, row_id = r1$fit_ids))), "the fit-root rule: the row of an -xb variant finds its record under the stage-6 root and not under package E's")
# code files, code hash, protocol hash files
cf <- kl2f_code_files("units"); cs <- kl2f_code_files("score")
ok(all(file.exists(file.path(study, c(cf, cs)))) && length(cf) == length(unique(cf)) && "R/kn_l1e_fc_lib.R" %in% cf && !any(grepl("kn_l1e_lib|kn_l2d_fc_", c(cf, cs))) && all(c("R/kn_l2d_s6_fc_units_Ver2.R", "R/kn_l2d_s6_fc_lib.R") %in% cf) && "R/kn_l2d_s6_fc_make_tasks_Ver2.R" %in% cs, "the code files of the unit step and of the score job are stage 6's, one file of O-L1e, every file exists")
h <- kl2f_code_hash(study, "units"); ok(grepl("^[0-9a-f]{64}$", h) && h != kl2f_code_hash(study, "score"), "the code hash of the unit step is one sha256, and differs from the score job's")
proto <- file.path(root, kl2f_protocol_name("u1")); protoxb <- file.path(root, "protocol_xb_sha256.txt"); allf <- unique(c(cf, cs))
sh <- function(x) vapply(file.path(study, x), function(z) digest::digest(file = z, algo = "sha256"), "")
writeLines(paste0(sh(allf), "  ", allf), proto)
extra_f <- c("design/D2d_U3U4_r2.md", "R/kn_l2d_s6_export.R"); tabs_f <- file.path("results_hpc", "l2d", lab, "tables", c("tasks_l2d_s6_fc_xb.tsv", "tasks_l2d_s6_fc_xbprobe.tsv")); all_xb <- c(allf, extra_f)
ok(kl2f_protocol_check(root, study, "units", protocol = kl2f_protocol_name("u1")) == length(cf) && kl2f_protocol_check(root, study, "score", protocol = kl2f_protocol_name("u1")) == length(cs), "the protocol check compares today's sha256 of every sourced file with the protocol hash file of the tag")
ok(grepl("does not exist", err_msg(kl2f_protocol_xb_check(root, study, "units"))) , "no third protocol hash file: a job that reads the -xb members does not start (S-6d)")
fxs <- file.path(scratch, "fxstudy"); unlink(fxs, recursive = TRUE); dir.create(file.path(fxs, "R"), recursive = TRUE); dir.create(file.path(fxs, "design")); dir.create(file.path(fxs, "results_hpc", "l2d", lab, "tables"), recursive = TRUE)
for (z in unique(c(allf, extra_f))) { dir.create(dirname(file.path(fxs, z)), recursive = TRUE, showWarnings = FALSE); file.copy(file.path(study, z), file.path(fxs, z)) }
for (z in tabs_f) writeLines("table", file.path(fxs, z))
shf <- function(x) vapply(file.path(fxs, x), function(z) digest::digest(file = z, algo = "sha256"), "")
wxf <- function() writeLines(c(paste0(shf(all_xb), "  ", all_xb), paste0(shf(tabs_f), "  ", tabs_f)), protoxb)
rootf <- file.path(fxs, "results_hpc", "l2d", lab); protoxb <- file.path(rootf, "protocol_xb_sha256.txt"); wxf()
ok(kl2f_protocol_xb_check(rootf, fxs, "units") == length(unique(c(allf, extra_f, tabs_f))) && kl2f_protocol_xb_check(rootf, fxs, "score") == length(unique(c(allf, extra_f, tabs_f))), "the third protocol hash file: the sourced files listed and equal, and the note, the export script and the task tables of the xb forecasts equal too")
writeLines("changed", file.path(fxs, tabs_f[2L])); ok(grepl("a hash that differs from protocol_xb_sha256.txt", err_msg(kl2f_protocol_xb_check(rootf, fxs, "units"))), "mutation: a changed xb task table stops the job"); writeLines("table", file.path(fxs, tabs_f[2L]))
x <- readLines(protoxb); writeLines(x[!grepl("kn_l2d_s6_fc_lib.R", x)], protoxb); ok(grepl("not in the protocol hash file", err_msg(kl2f_protocol_xb_check(rootf, fxs, "units"))), "mutation: a sourced file that is not listed stops the job"); wxf()
file.remove(file.path(fxs, tabs_f[1L])); ok(grepl("is missing", err_msg(kl2f_protocol_xb_check(rootf, fxs, "units"))), "mutation: a file the protocol file names that is missing stops the job"); writeLines("table", file.path(fxs, tabs_f[1L]))
x <- readLines(protoxb); x[1L] <- sub("^.{8}", "00000000", x[1L]); writeLines(x, protoxb); ok(grepl("a hash that differs", err_msg(kl2f_protocol_xb_check(rootf, fxs, "units"))), "mutation: one differing hash of a sourced file stops the job"); wxf()
# the make-tasks modes end to end (the guard stubbed)
out <- file.path(root, "tables"); s1 <- file.path(wd, "s1"); s3 <- file.path(wd, "s3")
for (g in "iso") { x <- frame[frame$group == g, ]; wtab(data.frame(dataset_id = x$dataset_id, split = "development", base_id = x$base_id, group = g, rate_id = x$rate_id, kept = "TRUE", fit_mse = 0.1), file.path(s1, g, "l2d_datasets.tsv")) }
wtab(rbind(data.frame(dataset_id = frame$dataset_id, stratum = "avg_core", rate_id = frame$rate_id, arms = "oracle,default", stringsAsFactors = FALSE), data.frame(dataset_id = w$ft$check_ids, stratum = "check", rate_id = frame$rate_id[match(w$ft$check_ids, frame$dataset_id)], arms = "oracle,default", stringsAsFactors = FALSE)), file.path(s3, "l2d_s3_select.tsv"))
wtab(w$ft$check, file.path(out, "tasks_l2d_s6_check.tsv")); wtab(w$ft$pilot, file.path(out, "tasks_l2d_s6_pilot.tsv"))
exp0 <- KL2F$expected; KL2F$expected[["planned"]] <- nrow(pl0); KL2F$expected[["units"]] <- length(unique(pl0$dataset_id))
mk <- function(...) { o <- capture.output(r <- kl2f_mk_main(c(...))); list(status = r, out = o) }
ok(identical(mk("fc", "--l2d-root", root, "--s1-dir", s1)$status, 0L) && identical(mk("xb", "--l2d-root", root, "--s1-dir", s1)$status, 0L) && all(file.exists(file.path(out, c("tasks_l2d_s6_fc_fc.tsv", "tasks_l2d_s6_fc_xb.tsv")))), "make-tasks fc and xb write the fc table and the xb table")
fct <- utils::read.delim(file.path(out, "tasks_l2d_s6_fc_fc.tsv"), colClasses = "character"); xbt <- utils::read.delim(file.path(out, "tasks_l2d_s6_fc_xb.tsv"), colClasses = "character")
ok(nrow(fct) == 3L * nrow(pl0) && nrow(xbt) == nrow(fct) && all(fct$base_seed %in% frame$base_id) && identical(sub("-xb$", "", xbt$fit_ids[order(xbt$row_id)]), sub("-xb$", "", xbt$fit_ids[order(xbt$row_id)])) && !any(grepl("-xb", fct$fit_ids)) && all(grepl("-xb$", xbt$fit_ids)), "the written tables keep text columns as text; the fc table names the stored fits, the xb table the export records")
mf <- utils::read.delim(file.path(out, KL2F$manifest), colClasses = "character"); ok(all(c("output", "input", "provisional") %in% mf$role) && mf$sha256[mf$role == "output" & mf$file == "tables/tasks_l2d_s6_fc_xb.tsv"] == digest::digest(file = file.path(out, "tasks_l2d_s6_fc_xb.tsv"), algo = "sha256"), "the manifest names the table's sha256 (the form the submit script reads), the inputs, and `provisional no`")
ok(grepl("cannot open|No such file", err_msg(suppressWarnings(mk("units", "--l2d-root", root, "--s1-dir", s1, "--s3-dir", s3)))) && grepl("cannot open|No such file", err_msg(suppressWarnings(mk("repro", "--l2d-root", root, "--s1-dir", s1)))), "make-tasks units and repro need the presence table (the default member of 6.12 comes from it)")
A <- kl2f_sc_args(c("--presence", "--l2d-root", root)); A$tasks <- file.path(out, "tasks_l2d_s6_fc_fc.tsv"); dir.create(file.path(run2, "truth_counts", "t1"), recursive = TRUE)
writeLines(c("condition_id\tdesign_id\tgenerator\tmeasure\trate_set\tlabel", "C1\tD1\tabm_karst\tforecast_h1\tmain\t"), file.path(run2, "truth_counts", "t1", "truth_cells.tsv"))
o <- capture.output(kl2f_sc_presence(A, study, root, run2, out)); pr <- utils::read.delim(file.path(out, "l2d_s6_fc_presence.tsv"), colClasses = "character")
ok(nrow(pr) == nrow(pl0) && all(pr$k0_ok == "TRUE") && all(pr$eligible_repro == "TRUE") && all(pr$t_completed == "TRUE") && all(pr$target_present == "TRUE") && !any(grepl("TELL TAO", o)) && !anyDuplicated(paste(pr$dataset_id, pr$arm)), "presence: one row per (data set, arm) (not per form): K0 completed and passes identity (a), N, T and the target record present")
ok(identical(mk("repro", "--l2d-root", root, "--s1-dir", s1)$status, 0L) && nrow(utils::read.delim(file.path(out, "tasks_l2d_s6_fc_repro.tsv"))) == sum(pl0$in_check), "make-tasks repro: the check set in both arms")
ok(identical(mk("probe", "--l2d-root", root, "--s1-dir", s1)$status, 0L) && identical(mk("xbprobe", "--l2d-root", root, "--s1-dir", s1)$status, 0L), "make-tasks probe and xbprobe open the fit and the export records of the check set")
pb <- utils::read.delim(file.path(out, "tasks_l2d_s6_fc_probe.tsv"), colClasses = "character"); pxb <- utils::read.delim(file.path(out, "tasks_l2d_s6_fc_xbprobe.tsv"), colClasses = "character")
ok(nrow(pb) == 3L * sum(pl0$in_check) && all(pb$row_id %in% fct$row_id) && nrow(pxb) == 3L * sum(pl0$in_check) && all(pxb$row_id %in% xbt$row_id) && all(grepl("-xb$", pxb$fit_ids)) && all(paste(pb$dataset_id, pb$arm) %in% paste(pl0$dataset_id, pl0$arm)[pl0$in_check]), "the probe tables: rows of the check set, taken from the fc and xb tables")
fxb <- file.path(root, "fits", "karst", pxb$rate_id[1L], paste0(pxb$fit_ids[1L], ".rds")); file.rename(fxb, paste0(fxb, ".gone")); unlink(file.path(out, "tasks_l2d_s6_fc_xbprobe.tsv"))
ok(identical(mk("xbprobe", "--l2d-root", root, "--s1-dir", s1)$status, 0L) && nrow(utils::read.delim(file.path(out, "tasks_l2d_s6_fc_xbprobe.tsv"))) == nrow(pxb) - 1L, "an export record that is missing is not probed (the row is dropped, and said so)"); file.rename(paste0(fxb, ".gone"), fxb)
ok(identical(mk("u0", "--l2d-root", root, "--s1-dir", s1)$status, 0L) && !file.exists(file.path(out, "tasks_l2d_s6_fc_u0.tsv")), "make-tasks u0: no row is needed, no table (the manifest still says so)")
hng <- data.frame(dataset_id = "x", rate_id = "lit1"); wtab(hng, file.path(wd, "hng.tsv"))
ok(grepl("S-6b", err_msg(mk("fc", "--l2d-root", root, "--s1-dir", s1, "--hng-list", file.path(wd, "hng.tsv")))), "a hng list adds one planned row each: the count of the plan then differs (a stop S-6b)")
pres_file <- file.path(out, "l2d_s6_fc_presence.tsv"); prm <- pr; prm$k0_ok[1:2] <- "FALSE"; prm$eligible_repro[1:2] <- "FALSE"; wtab(prm, pres_file); unlink(file.path(out, "tasks_l2d_s6_fc_repro.tsv"))
mk("repro", "--l2d-root", root, "--s1-dir", s1); r0 <- utils::read.delim(file.path(out, "tasks_l2d_s6_fc_repro.tsv"), colClasses = "character")
ok(identical(mk("u0", "--l2d-root", root, "--s1-dir", s1)$status, 0L) && nrow(utils::read.delim(file.path(out, "tasks_l2d_s6_fc_u0.tsv"))) == 2L - sum(paste(prm$dataset_id, prm$arm)[1:2] %in% paste(r0$dataset_id, r0$arm)), "make-tasks u0 with two failing K0: F-L2d-U0 rows for them (without the item R rows)")
wtab(pr, pres_file)
ok(identical(mk("units", "--l2d-root", root, "--s1-dir", s1, "--s3-dir", s3)$status, 0L) && nrow(utils::read.delim(file.path(out, "tasks_l2d_s6_fc_units.tsv"))) == KL2F$expected[["units"]], "make-tasks units: one row per data set, with the strata of stage 3's selection table")
ut2 <- utils::read.delim(file.path(out, "tasks_l2d_s6_fc_units.tsv"), colClasses = "character"); ok(all(grepl("avg_core", ut2$strata_oracle[ut2$rate_id != "r1"])) && any(grepl("check", ut2$strata_oracle)) && all(c("dm_oracle", "dm_default", "dm_both", "strata_both") %in% names(ut2)), "the units table written holds the strata, including stage 3's check stratum")
# the table step end to end: item R, the unit records from the files, the classification files, --tables
unlink(file.path(out, "tasks_l2d_s6_fc_repro.tsv")); unlink(file.path(out, "tasks_l2d_s6_fc_u0.tsv")); mk("repro", "--l2d-root", root, "--s1-dir", s1)
Ar <- kl2f_sc_args(c("--repro", "--l2d-root", root)); Ar$tasks <- file.path(out, "tasks_l2d_s6_fc_repro.tsv"); o <- capture.output(st_r <- kl2f_sc_repro(Ar, study, root, run2, out))
ok(identical(st_r, 0L) && file.exists(file.path(out, "l2d_s6_fc_repro.tsv")) && all(utils::read.delim(file.path(out, "l2d_s6_fc_repro.tsv"))$ok), "item R on the check set: F-L2d-U0 reproduces K0 on the eleven fields")
ut_full <- kl2f_read_task_table(file.path(out, "tasks_l2d_s6_fc_units.tsv"))
for (i in seq_len(nrow(ut_full))) { r <- kl2f_read_dataset(ut_full[i, ], root, run2, root4); f <- kl2f_units_file_tag(root, ut_full$rate_id[i], ut_full$dataset_id[i], "u1")
  kn_run2_atomic_rds(list(unit_id = ut_full$row_id[i], dataset_id = ut_full$dataset_id[i], rate_id = ut_full$rate_id[i], records = r$records, inputs = r$inputs, code_hash = "x", note_sha256 = KL2F$note_sha256, version = KL2F$version), f)
  kn_run2_write_tsv(data.frame(item = c("status", "result_sha256"), value = c("ok", digest::digest(file = f, algo = "sha256"))), paste0(f, ".run.tsv")) }
writeLines(paste0(sh(unique(c(allf, extra_f))), "  ", unique(c(allf, extra_f))), file.path(root, "protocol_xb_sha256.txt"))
cells_f <- file.path(wd, "truth_cells_full.tsv"); wtab(mk_cells(), cells_f)
wtab(data.frame(table = c("fc", "xb")), file.path(out, "l2d_s6_fc_classes.tsv"))
rows_hdr <- data.frame(dataset_id = character(0), arm = character(0), class = character(0), variant = character(0))
wtab(rows_hdr, file.path(out, "tasks_l2d_s6_fc_fc__t1__fc_rows.tsv")); wtab(rows_hdr, file.path(out, "tasks_l2d_s6_fc_xb__t1__fc_rows.tsv"))
wtab(data.frame(table = rep(c("fc", "xb"), each = 4L), trigger = rep(c("1", "2", "3", "4"), 2L), holds = "FALSE"), file.path(out, "l2d_s6_fc_failed_share.tsv"))
targs <- function(label, rows_xb = TRUE) c("--tables", "--l2d-root", root, "--units-table", file.path(out, "tasks_l2d_s6_fc_units.tsv"), "--truth-cells", cells_f, "--score-label", label, "--units-tag", "u1", "--repro-file", file.path(out, "l2d_s6_fc_repro.tsv"),
                                                    "--classes-file", file.path(out, "l2d_s6_fc_classes.tsv"), "--rows-file-fc", file.path(out, "tasks_l2d_s6_fc_fc__t1__fc_rows.tsv"), "--failed-share-file", file.path(out, "l2d_s6_fc_failed_share.tsv"), if (rows_xb) c("--rows-file-xb", file.path(out, "tasks_l2d_s6_fc_xb__t1__fc_rows.tsv")))
o <- capture.output(st_t <- kl2f_sc_tables(kl2f_sc_args(targs("S1")), study, root, run2, out))
sd1 <- file.path(root, "fc_score", "S1"); rf1 <- utils::read.delim(file.path(sd1, "l2d_s6_fc_rowF.tsv"), stringsAsFactors = FALSE)
ok(identical(st_t, 0L) && file.exists(file.path(sd1, "l2d_s6_fc_cells.tsv")) && file.exists(file.path(sd1, "l2d_s6_fc_diff.tsv")) && file.exists(file.path(sd1, "manifest.tsv")) && any(grepl("protocol_xb_sha256.txt: [0-9]+ file", o)) && any(grepl("xb class table present", o)), "--tables end to end: the unit records read from the files, both protocol hash files compared, the classification files read, every table written")
ok(nrow(rf1) == 7L * 15L && all(rf1$row[rf1$main] != "not_readable") && all(rf1$row != "not_readable") && setequal(rf1$member[rf1$record], KL2F$fit_members), "with the class tables, the rows files and the failed-share file the readings are read (none is not_readable)")
ok(grepl("never overwritten", err_msg(kl2f_sc_tables(kl2f_sc_args(targs("S1")), study, root, run2, out))), "a score label that has its tables is refused")
o <- capture.output(kl2f_sc_tables(kl2f_sc_args(targs("S2", rows_xb = FALSE)), study, root, run2, out)); rf2 <- utils::read.delim(file.path(root, "fc_score", "S2", "l2d_s6_fc_rowF.tsv"), stringsAsFactors = FALSE)
ok(all(rf2$row[rf2$member %in% KL2F$xb_members] == "not_readable") && all(rf2$row[rf2$member %in% KL2F$fit_members] != "not_readable"), "without the xb rows file only the -xb readings are not_readable")
KL2F$expected <- exp0
# the probe row of the scorer (fit_info and the export record)
pp <- mk_pieces6("dsP", "lit1", "oracle"); fv <- "L2d-U3-xb"; mxb <- pp$recs[["F-L2d-U3-xb"]]; fit_rec <- list(map = mxb$rec$map, variant = fv, export_of = sub("-xb$", "", pp$fits[[fv]]$id), extra = list(l2d = list(levels = LEV, outside_rule = "flat")))
rowp <- list(dataset_id = "dsP", group = "iso", rate_id = "lit1", arm = "oracle", beta_own = beta_of[["lit1"]])
probe <- function(rec = mxb, fr = fit_rec, slurm = list(state = "COMPLETED", exit = "0:0"), v = fv) kl2f_probe_row(rowp, rec, pp$fits[[fv]], fr, pp$recs$K0, slurm, pp$recs$T$parent_sha, T_done = TRUE, variant = v)
mxb$rec$fit_ids$sha256 <- pp$fits[[fv]]$sha_now
r <- probe(); ok(isTRUE(r$pass) && isTRUE(r$map_identical) && isTRUE(r$fit_info_ok) && isTRUE(r$rule_ok) && isTRUE(r$id_a), "the probe row of an -xb forecast passes: identity (a), the map equal to the export record's, its fit_info and the outside rule flat")
fr2 <- fit_rec; fr2$extra$l2d$outside_rule <- "continue"; ok(!probe(fr = fr2)$pass && isFALSE(probe(fr = fr2)$rule_ok), "an export record whose outside rule is continue fails the probe")
fr2 <- fit_rec; fr2$extra$l2d$levels <- LEV + 1L; ok(!probe(fr = fr2)$pass && isFALSE(probe(fr = fr2)$fit_info_ok), "a forecast record whose fit_info is not the fit record's fitted set fails the probe")
fr2 <- fit_rec; fr2$export_of <- "other"; ok(!probe(fr = fr2)$pass && grepl("export of its parent", probe(fr = fr2)$reason), "an export record that does not name its parent fails the probe")
fr2 <- fit_rec; fr2$variant <- "L2d-U3"; ok(!probe(fr = fr2)$pass, "an export record of another variant fails the probe")
fr2 <- fit_rec; fr2$map$mean[1L] <- 1; ok(!probe(fr = fr2)$pass && isFALSE(probe(fr = fr2)$map_identical), "an export record whose map is not the forecast's fails the probe")
ok(!probe(slurm = list(state = "FAILED", exit = "1:0"))$pass && !probe(slurm = NULL)$pass, "a Slurm task that did not end COMPLETED with exit 0 fails the probe")
pf <- pp$recs[["F-L2d-U4a"]]; fit_f <- list(map = pf$rec$map, variant = "L2d-U4a", extra = list(l2d = list(levels = LEV, outside_rule = "continue"))); pf$rec$fit_ids$sha256 <- pp$fits[["L2d-U4a"]]$sha_now
rf <- kl2f_probe_row(rowp, pf, pp$fits[["L2d-U4a"]], fit_f, pp$recs$K0, list(state = "COMPLETED", exit = "0:0"), pp$recs$T$parent_sha, T_done = TRUE, variant = "L2d-U4a"); ok(isTRUE(rf$pass) && isTRUE(rf$rule_ok), "the probe row of a form (rule (a)) passes with the outside rule continue")
}

# ============================================================ 8 =====================================================================================================
if (8L %in% sections) {
cat("== 8. the classification and the rows files (U 15.2; N 9.7) ==\n")
tab <- data.frame(dataset_id = c("a", "a", "b", "b"), arm = "oracle", variant = c("F-L2d-U3", "F-L2d-U4a", "F-L2d-U3", "F-L2d-U4a"), row_id = paste0(c("a", "a", "b", "b"), "__fc__karst__oracle__", c("F-L2d-U3", "F-L2d-U4a", "F-L2d-U3", "F-L2d-U4a")), stringsAsFactors = FALSE)
rows <- data.frame(dataset_id = c("a", "b"), arm = "oracle", variant = c("F-L2d-U3", "F-L2d-U4a"), class = c("failed_crash", "input_missing"), stringsAsFactors = FALSE)
pd <- kl2f_pending(tab, c("absent", "ok", "absent", "absent"), rows)
ok(nrow(pd) == 1L && pd$dataset_id == "b" && pd$variant == "F-L2d-U3" && identical(names(pd), c("dataset_id", "arm", "variant")), "a pending row is a (data set, arm, variant): a final failure or input_missing of one variant does not settle another's")
tmpf <- file.path(scratch, "tasks_l2d_s6_fc_fc__x__fc_rows.tsv"); wtab(rows, tmpf)
tmpx <- file.path(scratch, "tasks_l2d_s6_fc_xb__x__fc_rows.tsv"); wtab(rows, tmpx)
ok(nrow(kl2f_read_rows_file(tmpf, "fc")) == 2L && grepl("holds rows of another variant", err_msg(kl2f_read_rows_file(tmpx, "xb"))) && grepl("does not belong", err_msg(kl2f_read_rows_file(tmpf, "xb"))) && grepl("does not belong", err_msg(kl2f_read_rows_file(tmpf, "u0"))), "a rows file is read only for the table its name and its rows say it belongs to (fc: the three forms; xb: the -xb variants)")
cls <- data.frame(task = 1:4, row_id = tab$row_id, class = c("ok", "failed_crash", "guard_refusal", "not_submitted"), final = c(FALSE, TRUE, TRUE, FALSE), last_exit_code = c(0L, 1L, 5L, NA), stringsAsFactors = FALSE)
tr <- kl2f_s4d_triggers("fc", tab, cls, kl2f_trigger4(c("engine error caught and recorded: x", NA, NA, NA), c(NA, NA, "x", NA)))
ok(nrow(tr) == 4L && tr$holds[tr$trigger == 1L] && tr$holds[tr$trigger == 2L] && !is.na(tr$bound[tr$trigger == 3L]) && tr$bound[tr$trigger == 3L] == KL2F$s6d_share && grepl("the table's forecast rows", tr$description[tr$trigger == 4L]), "the four triggers of stop S-6d per table, with the stage-6 share")
ok(is.na(kl2f_trigger4(character(0), character(0))$share) && kl2f_trigger4(c("engine error caught and recorded", "ok"), c("ok", "ok"))$share == 0.5, "trigger 4: the share of rows with an engine error among those whose default member has none")
}

# ============================================================ 9 =====================================================================================================
if (9L %in% sections) {
cat("== 9. package D at distance 2: the -xb prediction beside the fit's (U 15.3) ==\n")
set.seed(11); n <- 8L; bases <- sprintf("%d", 200L + seq_len(n)); ids <- sprintf("e%02d", seq_len(n))
mkds <- function(shift) { x <- do.call(rbind, lapply(KL2F$forms, function(f) data.frame(dataset_id = ids, base_id = bases, arm = "oracle", form = f, status = "ok", truth_valid = TRUE, rate_id = "lit1", rmse_d2 = 0.5 + stats::runif(n, 0, 0.1) + shift, spearman_d2 = 0.3 + stats::runif(n, 0, 0.1), coverage95_d2 = 0.9 - shift, stringsAsFactors = FALSE))); x }
fit_ds <- mkds(0); xb_ds <- fit_ds; xb_ds$rmse_d2 <- xb_ds$rmse_d2 + 0.02; xb_ds$spearman_d2 <- xb_ds$spearman_d2 - 0.01; xb_ds$coverage95_d2 <- xb_ds$coverage95_d2 + 0.03
flags <- data.frame(dataset_id = ids, arm = "oracle", rate_id = "lit1", in_avg = TRUE, in_avg_core = TRUE, in_evt = c(TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, FALSE, FALSE), in_bkg = FALSE, in_hng = FALSE, stringsAsFactors = FALSE)
dsx <- kl2f_dscores_xb(fit_ds, xb_ds, flags)
ok(all(c("form", "arm", "set", "rate_set", "score", "n_datasets", "n_base", "median", "lo", "hi", "status", "key", "seed") %in% names(dsx)) && setequal(dsx$form, KL2F$forms) && setequal(dsx$score, KL2F$dscores) && !any(c("dataset_id", "base_id") %in% names(dsx)), "package D at distance 2: per form, arm, cell and score, with the interval; no data set id")
m1 <- dsx[dsx$form == "U3" & dsx$set == "avg" & dsx$rate_set == "lit1-3" & dsx$score == "rmse_d2", ]
ok(nrow(m1) == 1L && abs(m1$median - 0.02) < 1e-12 && m1$n_datasets == n && m1$n_base == n && m1$status == "ok" && grepl("^L2F\\|boot\\|dscores-xb\\|U3\\|avg\\|oracle\\|lit1-3\\|rmse_d2$", m1$key) && m1$seed == km_seed(m1$key), "the paired difference xb minus fit of rmse_d2 on the main cell is the median over bases of the per-base mean (here 0.02), with its key and seed")
ok(abs(dsx$median[dsx$form == "U4a" & dsx$set == "avg" & dsx$rate_set == "lit1-3" & dsx$score == "coverage95_d2"] - 0.03) < 1e-12 && abs(dsx$median[dsx$form == "U4b" & dsx$set == "avg" & dsx$rate_set == "lit1-3" & dsx$score == "spearman_d2"] + 0.01) < 1e-12, "the other scores and forms")
ok(dsx$n_datasets[dsx$form == "U3" & dsx$set == "evt" & dsx$score == "rmse_d2"] == 6L && dsx$status[dsx$form == "U3" & dsx$set == "evt" & dsx$score == "rmse_d2"] == "ok" && dsx$status[dsx$form == "U3" & dsx$set == "hng"][1L] == "insufficient", "a cell holds the data sets of its stratum set; a cell with fewer than 5 bases is insufficient")
xb_bad <- xb_ds; xb_bad$status[xb_bad$dataset_id == ids[1L]] <- "error"; dd <- kl2f_dscores_xb(fit_ds, xb_bad, flags)
ok(dd$n_datasets[dd$form == "U3" & dd$set == "avg" & dd$rate_set == "lit1-3" & dd$score == "rmse_d2"] == n - 1L, "a data set whose -xb fit is not ok is not evaluable in the pair")
ok(nrow(kl2f_dscores_xb(fit_ds, xb_ds[xb_ds$form != "U4b", ], flags)) < nrow(dsx) && !("U4b" %in% kl2f_dscores_xb(fit_ds, xb_ds[xb_ds$form != "U4b", ], flags)$form), "a form without -xb rows is left out")
ok(grepl("holds an id", err_msg(kl2f_check_mirror(list(l2d_s6_fc_dscores_xb = transform(dsx, set = ifelse(seq_len(nrow(dsx)) == 1L, ids[1L], set))), ids))) && nzchar(err_msg(kl2f_check_mirror(list(l2d_s6_fc_dscores_xb = cbind(dsx, dataset_id = "x"))))), "mutation: an id in the table is refused")
}

# ============================================================ 10 ====================================================================================================
if (10L %in% sections) {
cat("== 10. the static checks and the audit searches ==\n")
rf <- c(file.path("R", c("kn_l2d_s6_fc_lib.R", "kn_l2d_s6_fc_plugins.R", "kn_l2d_s6_fc_task.R", "kn_l2d_s6_fc_make_tasks_Ver2.R", "kn_l2d_s6_fc_units_Ver2.R", "kn_l2d_s6_fc_score_Ver2.R", "kn_l2d_s6_xb_dscores_Ver2.R")))
shf <- file.path("hpc", paste0("l2d_s6_fc_", c("submit", "prep", "array_task", "job_submit", "job"), c("_Ver3.sh", "_Ver2.sh", "_Ver3.sh", "_Ver3.sh", "_Ver3.sh"))); shf <- c(shf, file.path("hpc", c("l2d_s6_xb_dscores_submit_Ver3.sh", "l2d_s6_xb_dscores_job_Ver3.sh")))
old <- setwd(study)
o1 <- suppressWarnings(system2("bash", c("scripts/kn_static_check.sh", rf, shf), stdout = TRUE, stderr = TRUE)); s1 <- attr(o1, "status") %||% 0L
ok(identical(as.integer(s1), 0L) && any(grepl("kn_static_check: clean \\(14 file\\(s\\) scanned", o1)), "scripts/kn_static_check.sh is clean on the seven R files and the seven shell scripts (no sealed root, no absolute path outside the allowed roots)")
o2 <- suppressWarnings(system2(rscript, c("R/kn_split_guard_check.R", rf), stdout = TRUE, stderr = TRUE)); s2 <- attr(o2, "status") %||% 0L
ok(identical(as.integer(s2), 0L) && any(grepl("scanned 7 R file\\(s\\); [0-9]+ read populations or data sets; [0-9]+ call the guard; 0 do not", o2)) && { m <- regmatches(o2, regexec("; ([0-9]+) read populations or data sets; ([0-9]+) call the guard", o2)); m <- m[lengths(m) == 3L][[1L]]; m[2L] == m[3L] }, "the split-guard check scans the seven R files: those that read populations or data sets all call the guard (the launcher included)")
o3 <- suppressWarnings(system2(rscript, c("R/kn_split_guard_check.R", "R/tests/test_kn_l2d_s6_fc_Ver3.R"), stdout = TRUE, stderr = TRUE)); s3 <- attr(o3, "status") %||% 0L
ok(identical(as.integer(s3), 1L) && any(grepl("NO GUARD: R/tests/test_kn_l2d_s6_fc_Ver3.R", o3)), "the test file is flagged by the split-guard check (it names fixture tables; it reads no data set, population, fit or forecast of the study): the exclusion by exact path is the main session's ruling of 2026-12-20")
o4 <- suppressWarnings(system2(rscript, c("R/kn_split_guard_check.R", "R/tests/test_kn_l2d_s6_fc_Ver3.R", "--exclude", "R/tests/test_kn_l2d_s6_fc_Ver3.R"), stdout = TRUE, stderr = TRUE)); s4 <- attr(o4, "status") %||% 0L
ok(identical(as.integer(s4), 0L), "with the exact-path exclusion the check passes")
o5 <- suppressWarnings(system2("bash", c("scripts/kn_static_check.sh", "R/tests/test_kn_l2d_s6_fc_Ver3.R", "R/tests/l2d_s6_fc_fake_sbatch_Ver4.sh"), stdout = TRUE, stderr = TRUE)); s5 <- attr(o5, "status") %||% 0L
ok(identical(as.integer(s5), 0L), "scripts/kn_static_check.sh is clean on the two test files")
setwd(old)
code_lines <- unlist(lapply(rf, function(f) { x <- rl(f); sub("#.*$", "", x[!grepl("^\\s*#", x)]) }))
ok(!any(grepl("kl1f_(acted|pooled_d0|unit_floor|floor_verdict|outcome|ol1c_group_of|unit_record|pair_row|assemble|planned_ds|repro_sample|id_b|units_of|map_facts|position_cell|boot_key)\\b", code_lines)), "no stage-6 file calls a function of the note's `not used` list or one the note replaces (audit search of N 8.1)")
ok(!any(grepl("KN_SUPERSEDE", code_lines[grepl("Sys.setenv|<- *\"1\"", code_lines)])) && all(vapply(c("R/kn_l2d_s6_fc_task.R", "R/kn_l2d_s6_fc_units_Ver2.R", "R/kn_l2d_s6_fc_make_tasks_Ver2.R", "R/kn_l2d_s6_fc_score_Ver2.R", "R/kn_l2d_s6_xb_dscores_Ver2.R"), function(f) any(grepl("KN_SUPERSEDE", rl(f))), NA)), "every script of stage 6 that writes refuses KN_SUPERSEDE (the task, the unit step, the task tables, the score job)")
ok(!any(grepl("lib_l2d_form\\b", code_lines)) && !any(grepl("lib_l2d_form3", code_lines[!grepl("^\\s*#", code_lines)])), "no stage library is named in the code of the forecast tasks, the unit step or the scorer")
ok(!any(grepl("results_hpc/l2d/l2d_s[34]_[0-9]|l2d_s4_2026", unlist(lapply(shf, rl))[!grepl("^\\s*#", unlist(lapply(shf, rl)))])) && any(grepl("l2d_s4_20261219", rl("R/kn_l2d_s6_fc_lib.R"))), "stage 4's label folder is named in one place only, the library's constant (the U2 forecasts are read from it, never written)")
ok(!any(grepl("readRDS|read\\.delim|read\\.table|readLines\\(|read\\.csv|scan\\(|\\bload\\(", sub("#.*$", "", rl("R/kn_l2d_s6_fc_lib.R")))), "the library reads no file and runs no engine (its writers are the original's: the mirrored summaries and checks.txt)")
}

# ============================================================ 11 ====================================================================================================
if (11L %in% sections) {
cat("== 11. the shell end to end against a fake sbatch (R/tests/l2d_s6_fc_fake_sbatch_Ver4.sh) ==\n")
bash5 <- "/opt/homebrew/bin/bash"
if (!file.exists(bash5)) cat("SKIP no bash 4 or later at /opt/homebrew/bin/bash: the end-to-end script is not run here\n") else {
  fxd <- file.path(scratch, "fake_e2e"); o <- suppressWarnings(system2(bash5, c(shQuote(file.path(study, "R", "tests", "l2d_s6_fc_fake_sbatch_Ver4.sh")), shQuote(fxd)), stdout = TRUE, stderr = TRUE)); st <- attr(o, "status") %||% 0L
  fl <- grep("^FAIL", o, value = TRUE); if (length(fl)) cat(fl, sep = "\n")
  ok(identical(as.integer(st), 0L) && any(grepl("^[0-9]+ passed, 0 failed", o)), sprintf("the shell end to end: %s", tail(o, 1L)))
}
}


# ============================================================ 12 ====================================================================================================
if (12L %in% sections) {
cat("== 12. the launcher of package D for the -xb records (M2): the switch, the parts, the collect, the comparison ==\n")
xroot <- file.path(scratch, "xbroot", "results_hpc", "l2d", lab); dir.create(file.path(xroot, "tables"), recursive = TRUE); xroot_n <- normalizePath(xroot)
set.seed(21); n <- 8L; ids <- sprintf("e%02d", seq_len(n)); bases <- sprintf("%d", 300L + seq_len(n))
mkd <- function(shift) do.call(rbind, lapply(KL2F$forms, function(f) data.frame(dataset_id = ids, base_id = bases, arm = "oracle", form = f, status = "ok", truth_valid = TRUE, rate_id = "lit1", rmse_d2 = 0.5 + shift, spearman_d2 = 0.3 - shift, coverage95_d2 = 0.9 + shift, stringsAsFactors = FALSE)))
fit_ds <- mkd(0); xb_ds <- mkd(0.02); fit_ds$rmse_d2 <- fit_ds$rmse_d2 + stats::runif(nrow(fit_ds), 0, 0.1); xb_ds$rmse_d2 <- fit_ds$rmse_d2 + 0.02
flags <- data.frame(dataset_id = ids, arm = "oracle", rate_id = "lit1", in_avg = TRUE, in_avg_core = TRUE, in_evt = FALSE, in_bkg = FALSE, in_hng = FALSE, stringsAsFactors = FALSE)
saveRDS(list(xb_ds = xb_ds), file.path(scratch, "inputs12.rds"))
sh12 <- function(x) vapply(file.path(study, x), function(z) digest::digest(file = z, algo = "sha256"), "")
launcher <- "R/kn_l2d_s6_xb_dscores_Ver2.R"
writeLines(paste0(sh12(launcher), "  ", launcher), file.path(xroot, "protocol_xb_sha256.txt"))
xroot2 <- file.path(scratch, "xbroot2", "results_hpc", "l2d", lab); dir.create(xroot2, recursive = TRUE); xroot3 <- file.path(scratch, "xbroot3", "results_hpc", "l2d", lab); dir.create(xroot3, recursive = TRUE)
writeLines(paste0(sh12(launcher), "  ", launcher), file.path(xroot3, "protocol_xb_sha256.txt")); x3 <- readLines(file.path(xroot3, "protocol_xb_sha256.txt")); writeLines(sub("^.{6}", "000000", x3), file.path(xroot3, "protocol_xb_sha256.txt"))
xroot4 <- file.path(scratch, "xbroot4", "results_hpc", "l2d", lab); dir.create(xroot4, recursive = TRUE); writeLines("0000000000000000000000000000000000000000000000000000000000000000  R/other.R", file.path(xroot4, "protocol_xb_sha256.txt"))
child <- c(
 'study <- Sys.getenv("TEST_STUDY"); Sys.setenv(KN_STUDY = study); suppressPackageStartupMessages(library(digest))',
 'for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_measures.R", "kn_d4_score_lib.R", "kn_d4_table_lib.R", "kn_d4b_score_lib.R", "kn_l1e_lib_Ver3.R", "kn_l2d_lib_Ver3.R", "kn_l2d_s6_checks_Ver2.R", "kn_l2d_s6_score_Ver2.R", "kn_l2d_s6_xb_dscores_Ver2.R")) source(file.path(study, "R", f))',
 'kn_run2_assert_guard <- function() invisible(TRUE)',
 'res <- function(name, v) cat("RESULT", name, isTRUE(v), "\n")',
 'err <- function(expr) tryCatch({ expr; "" }, error = function(e) conditionMessage(e))',
 'root <- Sys.getenv("TEST_ROOT"); root2 <- Sys.getenv("TEST_ROOT2"); root3 <- Sys.getenv("TEST_ROOT3"); root4 <- Sys.getenv("TEST_ROOT4"); xb_ds <- readRDS(Sys.getenv("TEST_INPUTS"))$xb_ds',
 '# 1. the switch',
 'res("before", identical(KSC$variant_of[["U3"]], "L2d-U3") && identical(KSC$variant_of[["U4a"]], "L2d-U4a"))',
 'kn_l2xd_prepare()',
 'res("switched", identical(unname(KSC$variant_of[c("U3", "U4a", "U4b")]), c("L2d-U3-xb", "L2d-U4a-xb", "L2d-U4b-xb")) && identical(KSC$variant_of[["U0"]], "default") && identical(KSC$variant_of[["U2"]], "L2d-U2") && "L2d-s6-xb" %in% KSC$stage6_purposes)',
 'KSC$variant_of[c("U3", "U4a", "U4b")] <- c("L2d-U3", "L2d-U4a", "L2d-U4b")',
 '# 2. the main function with the scorer stubbed',
 'captured <- NULL; kn_l2d_score_main <- function(argv) { captured <<- list(argv = argv, v = unname(KSC$variant_of[c("U3", "U4a", "U4b")])); 0L }',
 'r <- kn_l2xd_main(c("units", "--s1-dir", "a", "--part", "2", "--of", "3", "--l2d-root", root))',
 'res("units_dispatch", identical(r, 0L) && identical(captured$argv[1L], "units") && identical(captured$argv[(length(captured$argv) - 1L):length(captured$argv)], c("--out", file.path(sub("/+$", "", root), "xb_dscores"))) && identical(captured$v, c("L2d-U3-xb", "L2d-U4a-xb", "L2d-U4b-xb")) && all(c("--s1-dir", "--part", "--of") %in% captured$argv))',
 'captured <- NULL; kn_l2xd_main(c("units", "--l2d-root", root, "--out", paste0(root, "/xb_dscores/"))); res("out_same_folder", !is.null(captured))',
 'res("out_other_refused", grepl("--out must be", err(kn_l2xd_main(c("units", "--l2d-root", root, "--out", file.path(root, "tables"))))))',
 'res("supersede_refused", grepl("--supersede", err(kn_l2xd_main(c("units", "--l2d-root", root, "--supersede")))))',
 'Sys.setenv(KN_SUPERSEDE = "1"); res("env_supersede_refused", grepl("KN_SUPERSEDE", err(kn_l2xd_main(c("units", "--l2d-root", root))))); Sys.setenv(KN_SUPERSEDE = "")',
 'Sys.setenv(KN_L2D_TEST = "1"); res("test_switch_refused", grepl("test switch", err(kn_l2xd_main(c("units", "--l2d-root", root))))); Sys.setenv(KN_L2D_TEST = "")',
 'res("label_refused", grepl("stage-6 label", err(kn_l2xd_main(c("units", "--l2d-root", sub("l2d_s6_", "l2d_s4_", root))))))',
 'res("mode_refused", grepl("usage", err(kn_l2xd_main(c("export", "--l2d-root", root)))))',
 'res("no_protocol_refused", grepl("does not exist", err(kn_l2xd_main(c("units", "--l2d-root", root2)))))',
 'res("wrong_hash_refused", grepl("a hash that differs", err(kn_l2xd_main(c("units", "--l2d-root", root3)))))',
 'res("not_listed_refused", grepl("is not listed", err(kn_l2xd_main(c("units", "--l2d-root", root4)))))',
 '# 3. the scorer accepts an export record: one fit row',
 'rec <- list(status = "ok", seed = 1L, seed_key = "k", beta_given = 5e-5, domain = "2.2", convergence = 0L, message = "", seconds = 1, extra = list(n_domain = 1L, build_sha256 = "B", patch_sha256 = "P", as_alfak_seed = 5L, l2d = list(structure_ok = TRUE, outside_rule = "flat", reference = "2.2", scale_trend = 0.01, scale_residual = 0.02, n_steps = 3L, n_trend = 3L, n_major = 1L, stored_fit_id = "x", optimiser_message = "ok")))',
 'flags <- list(dataset_id = "d", base_id = "b", group = "iso", background = "bg", rate_id = "lit1", generator = "g", in_pilot = TRUE, in_check = FALSE, in_strata = list(oracle = list(avg = TRUE, avg_core = TRUE, evt = FALSE, bkg = FALSE, hng = FALSE)))',
 'fr <- kn_l2d_fit_row("d__fit__karst__oracle__L2d-U3-xb", rec, "ok", NULL, 100, flags, "L2d-U3-xb", "L2d-s6-xb", "U3", "oracle", NA_integer_, table = "xb")',
 'res("fit_row_xb", identical(fr$variant, "L2d-U3-xb") && identical(fr$form_key, "U3") && identical(fr$purpose, "L2d-s6-xb") && identical(fr$outside_rule, "flat") && identical(fr$status, "ok") && identical(fr$build_sha256, "B"))',
 '# 3b. the --out check (step 6.6c): the folder need not exist yet; trailing and double slashes; a symlinked parent; another folder refused',
 'e1 <- new.env(); sys.source(file.path(study, "R", "kn_l2d_s6_xb_dscores.R"), envir = e1)',
 'res("ver1_rejects_slash", grepl("--out must be", err(e1$kn_l2xd_out(root, paste0(root, "/xb_dscores/")))))',
 'res("out_slash_new_folder", identical(kn_l2xd_out(root, paste0(root, "/xb_dscores/")), file.path(root, "xb_dscores")))',
 'res("out_double_slash", identical(basename(kn_l2xd_out(root, sub("/l2d/", "//l2d//", paste0(root, "//xb_dscores//"), fixed = TRUE))), "xb_dscores"))',
 'lnk <- file.path(dirname(root), "lnk_l2d"); file.symlink(root, lnk); res("out_symlinked_parent", identical(basename(kn_l2xd_out(root, file.path(lnk, "xb_dscores"))), "xb_dscores"))',
 'res("out_other_new_folder_refused", grepl("--out must be", err(kn_l2xd_out(root, file.path(root, "xb_dscores2/")))))',
 'res("out_parent_refused", grepl("--out must be", err(kn_l2xd_out(root, root))))',
 'res("out_none_default", identical(kn_l2xd_out(root, NULL), file.path(root, "xb_dscores")))',
 '# 4. the parts and the collect',
 'mk_fits <- function(d, xbv) { f <- unique(d[, c("dataset_id", "arm", "form")]); data.frame(dataset_id = f$dataset_id, arm = f$arm, form_key = f$form, variant = if (xbv) paste0("L2d-", f$form, "-xb") else paste0("L2d-", f$form), purpose = "L2d-s6-pilot", table = "pilot", stringsAsFactors = FALSE) }',
 'mkparts <- function(dir, of = 2L, xbv = TRUE, skip = integer(0)) { unlink(dir, recursive = TRUE); dir.create(file.path(dir, "parts"), recursive = TRUE); u <- sort(unique(xb_ds$dataset_id)); for (k in seq_len(of)) { if (k %in% skip) next; d <- xb_ds[xb_ds$dataset_id %in% u[((seq_along(u) - 1L) %% of) + 1L == k], ]; l2d_write_tsv(mk_fits(d, xbv), file.path(dir, "parts", sprintf("fits_%03d.tsv.gz", k))); l2d_write_tsv(d, file.path(dir, "parts", sprintf("dscores_%03d.tsv.gz", k))); l2d_write_tsv(data.frame(x = 1), file.path(dir, "parts", sprintf("units_%03d.tsv.gz", k))) } }',
 'outd <- file.path(root, "xb_dscores"); mkparts(outd, 2L, TRUE)',
 'r <- kn_l2xd_main(c("collect", "--l2d-root", root, "--of", "2")); ft <- kn_l2d_sc_read(file.path(outd, "l2d_s6_fits.tsv")); dt <- kn_l2d_sc_read(file.path(outd, "l2d_s6_dscores.tsv.gz"))',
 'res("collect_ok", identical(r, 0L) && nrow(dt) == nrow(xb_ds) && all(ft$purpose == "L2d-s6-xb") && all(ft$table == "xb") && all(grepl("-xb$", ft$variant)) && setequal(dt$dataset_id, unique(xb_ds$dataset_id)))',
 'd2 <- file.path(root2, "xb_dscores_plain"); mkparts(d2, 2L, FALSE); res("collect_not_switched_stops", grepl("did not take effect", err(kn_l2xd_collect(d2, 2L))))',
 'd3 <- file.path(root2, "xb_dscores_miss"); mkparts(d3, 2L, TRUE, skip = 2L); res("collect_missing_part_stops", grepl("missing", err(kn_l2xd_collect(d3, 2L))))',
 'd4 <- file.path(root2, "xb_dscores_mixed"); mkparts(d4, 2L, TRUE); f1 <- file.path(d4, "parts", "fits_001.tsv.gz"); x <- kn_l2d_sc_read(f1); x$variant[1L] <- sub("-xb$", "", x$variant[1L]); l2d_write_tsv(x, f1); res("collect_mixed_stops", grepl("did not take effect", err(kn_l2xd_collect(d4, 2L))))',
 'd5 <- file.path(root2, "xb_dscores_nofit"); mkparts(d5, 2L, TRUE); unlink(file.path(d5, "parts", "dscores_001.tsv.gz")); unlink(file.path(d5, "parts", "dscores_002.tsv.gz")); res("collect_no_dscores_stops", nzchar(err(kn_l2xd_collect(d5, 2L))))'
)
cf12 <- file.path(scratch, "child12.R"); writeLines(child, cf12)
out12 <- suppressWarnings(system2(rscript, c("--vanilla", shQuote(cf12)), stdout = TRUE, stderr = TRUE, env = c(paste0("TEST_STUDY=", study), paste0("TEST_ROOT=", xroot), paste0("TEST_ROOT2=", xroot2), paste0("TEST_ROOT3=", xroot3), paste0("TEST_ROOT4=", xroot4), paste0("TEST_INPUTS=", file.path(scratch, "inputs12.rds")), "R_LIBS=")))
rs <- regmatches(out12, regexec("^RESULT (\\S+) (TRUE|FALSE)", out12)); rs <- rs[lengths(rs) == 3L]; got <- stats::setNames(vapply(rs, `[`, "", 3L) == "TRUE", vapply(rs, `[`, "", 2L))
if (!length(got)) cat(utils::head(out12, 12L), sep = "\n")
want <- c(before = "the scorer starts with the stage-6 fit variants", switched = "the launcher switches U3, U4a, U4b to the -xb variants and admits the purpose L2d-s6-xb; U0 and U2 stay",
          units_dispatch = "units mode: code A's main function is called with `units`, the rest of the arguments and --out <l2d-root>/xb_dscores, with the variants switched at that moment", out_same_folder = "--out equal to the folder (a trailing slash too) is accepted",
          out_other_refused = "made to fail: --out of the fit run's tables folder is refused (a folder of its own)", supersede_refused = "--supersede is refused", env_supersede_refused = "KN_SUPERSEDE is refused", test_switch_refused = "a test switch is refused",
          label_refused = "a stage-4 label folder is refused", mode_refused = "an unknown mode is refused", no_protocol_refused = "without protocol_xb_sha256.txt the launcher stops", wrong_hash_refused = "a launcher whose hash differs from protocol_xb_sha256.txt stops",
          not_listed_refused = "a protocol file that does not list the launcher stops", fit_row_xb = "code A's own kn_l2d_fit_row writes the row of an export record (variant L2d-U3-xb, form U3, purpose L2d-s6-xb, outside rule flat)",
          collect_ok = "collect joins the parts into the two tables, the purpose of the new forms' rows is L2d-s6-xb, the table xb", collect_not_switched_stops = "made to fail: parts of the plain fits (the switch did not take effect) are refused by collect",
          collect_missing_part_stops = "made to fail: a missing part is refused", collect_mixed_stops = "made to fail: one new-form row with a plain variant among the -xb rows is refused", collect_no_dscores_stops = "made to fail: parts without the dscores table are refused",
          ver1_rejects_slash = "made to fail: the Ver1 launcher refuses --out with a trailing slash while the folder does not exist yet (the finding of step 6.6b)", out_slash_new_folder = "--out with a trailing slash, the folder not existing yet, is accepted (Ver2)", out_double_slash = "--out with doubled slashes is accepted",
          out_symlinked_parent = "--out through a symlinked parent folder is accepted (physical paths compared)", out_other_new_folder_refused = "another folder that does not exist yet (with a trailing slash) is refused", out_parent_refused = "the label folder itself is refused", out_none_default = "no --out gives <l2d-root>/xb_dscores")
for (nm in names(want)) ok(isTRUE(got[nm]), sprintf("launcher: %s", want[[nm]]))
# the comparison reads the collected tables: package D at distance 2, the -xb prediction beside the fit's, end to end through the scorer's mode
xdir <- file.path(xroot, "xb_dscores"); tdir <- file.path(xroot, "tables")
gz <- gzfile(file.path(tdir, "l2d_s6_dscores.tsv.gz"), "wt"); utils::write.table(fit_ds, gz, sep = "\t", quote = FALSE, row.names = FALSE); close(gz)
fl2 <- cbind(flags, data.frame(in_check = FALSE)); wtab(fl2, file.path(tdir, "l2d_s6_fits.tsv"))
allf12 <- unique(c(kl2f_code_files("units"), kl2f_code_files("score"))); writeLines(paste0(vapply(file.path(study, allf12), function(z) digest::digest(file = z, algo = "sha256"), ""), "  ", allf12), file.path(xroot, kl2f_protocol_name("u1")))
writeLines(paste0(vapply(file.path(study, c(allf12, launcher)), function(z) digest::digest(file = z, algo = "sha256"), ""), "  ", c(allf12, launcher)), file.path(xroot, "protocol_xb_sha256.txt"))
Ad <- kl2f_sc_args(c("--dscores-xb", "--l2d-root", xroot, "--fit-dir", tdir, "--xb-dir", xdir, "--score-label", "SD", "--units-tag", "u1")); o <- capture.output(sd_r <- kl2f_sc_dscores(Ad, study, xroot, file.path(scratch, "run2none"), tdir))
dsf <- utils::read.delim(file.path(xroot, "fc_score", "SD", "l2d_s6_fc_dscores_xb.tsv"), stringsAsFactors = FALSE)
m1 <- dsf[dsf$form == "U3" & dsf$set == "avg" & dsf$rate_set == "lit1-3" & dsf$score == "rmse_d2", ]
ok(identical(sd_r, 0L) && nrow(m1) == 1L && abs(m1$median - 0.02) < 1e-9 && abs(dsf$median[dsf$form == "U4a" & dsf$set == "avg" & dsf$rate_set == "lit1-3" & dsf$score == "spearman_d2"] + 0.02) < 1e-9 && m1$n_base == n, "the collected tables of the xb run and the fit run's tables give package D's difference at distance 2 through --dscores-xb (the rmse_d2 difference 0.02, the spearman_d2 difference -0.02)")
ok(grepl("never overwritten|exists", err_msg(kl2f_sc_dscores(Ad, study, xroot, file.path(scratch, "run2none"), tdir))), "a second run into the same score label is refused")
}

# ============================================================ 13 ====================================================================================================
if (13L %in% sections) {
cat("== 13. step 6.6b: the build constant of G1 is filled in; the gates accept it and refuse any other 64-digit hash ==\n")
flip_hex <- function(h) paste0(substr(h, 1L, 63L), if (substring(h, 64L) == "0") "1" else "0")
const_of <- function(f) { x <- grep("^l2d_s6_build_const=", rl(f), value = TRUE); if (length(x) != 1L) NA_character_ else sub('^l2d_s6_build_const="([^"]*)".*$', "\\1", x) }
b3 <- c("hpc/l2d_s6_fc_submit_Ver3.sh", "hpc/l2d_s6_fc_array_task_Ver3.sh", "hpc/l2d_s6_fc_job_Ver3.sh", "hpc/l2d_s6_xb_dscores_submit_Ver3.sh", "hpc/l2d_s6_xb_dscores_job_Ver3.sh")
if (file.exists(BUILD_TSV)) {
  tsv <- utils::read.delim(BUILD_TSV, stringsAsFactors = FALSE)
  ok(identical(digest::digest(file = BUILD_TSV, algo = "sha256"), BUILD_TSV_SHA) && identical(tsv$value[tsv$item == "build_sha256"], BUILD_CONST) && grepl("^[0-9a-f]{64}$", BUILD_CONST), "the constant of this test is build_sha256 of results_hpc/l2d/l2d_s6_build/L2D_BUILD.tsv (the file has the sha256 of the brief of step 6.6b)")
} else cat("SKIP results_hpc/l2d/l2d_s6_build/L2D_BUILD.tsv is not in this copy of the study: the constant is checked against the brief's value only\n")
ok(all(vapply(b3, function(f) identical(const_of(f), BUILD_CONST), NA)), "the five code-B scripts that hold the constant (forecast submit, array task, job; xb dscores submit and job) hold the 64 digits of build_sha256, on one line")
ok(all(vapply(b3, function(f) { x <- grep("^l2d_s6_build_const=", rl(f), value = TRUE); grepl("# L2D-S6 build constant \\(G1\\)", x) && grepl("# L2D-S6 build constant filled$", x) }, NA)), "that line is marked `L2D-S6 build constant filled` (and keeps the mark of G1)")
ok(!any(vapply(c(b3, "hpc/l2d_s6_fc_job_submit_Ver3.sh", "hpc/l2d_s6_fc_prep_Ver2.sh"), function(f) any(grepl("NOT FILLED IN", rl(f))), NA)), "no code-B script holds the placeholder any more")
ok(!identical(const_of("hpc/l2d_s6_fc_submit_Ver2.sh"), BUILD_CONST) && grepl("NOT FILLED IN", const_of("hpc/l2d_s6_fc_submit_Ver2.sh")), "made to fail: the check of the constant fails on the Ver2 script (the placeholder)")
tmpc <- file.path(scratch, "const_flip.sh"); x <- rl("hpc/l2d_s6_fc_submit_Ver3.sh"); x[grep("^l2d_s6_build_const=", x)] <- sub(BUILD_CONST, flip_hex(BUILD_CONST), x[grep("^l2d_s6_build_const=", x)], fixed = TRUE); writeLines(x, tmpc)
ok(!identical(sub('^l2d_s6_build_const="([^"]*)".*$', "\\1", grep("^l2d_s6_build_const=", readLines(tmpc), value = TRUE)), BUILD_CONST), "made to fail: a script with one digit of the constant changed is not equal to the constant")
# the gates with a made-up library whose hash is the constant of the script copy: accepted; any other 64-digit hash (also the real constant): refused
set_const <- function(s, value) for (z in c("l2d_s6_fc_submit_Ver3.sh", "l2d_s6_fc_array_task_Ver3.sh", "l2d_s6_fc_job_Ver3.sh", "l2d_s6_fc_job_submit_Ver3.sh", "l2d_s6_fc_prep_Ver2.sh")) {
  f <- file.path(s$dir, "hpc", z); x <- readLines(f); x[grepl("^l2d_s6_build_const=", x)] <- sprintf('l2d_s6_build_const="%s"', value); writeLines(x, f) }
sg <- mk_study6("g13_ok", fc = NULL); Bg <- sg$B
ok(all(vapply(fc_tabs[c("repro", "probe", "xbprobe", "units")], function(tb) all(both_status(sg, tb) == 0L), NA)), "a made-up library whose hash is the constant: the gates accept (tables repro, probe, xbprobe, units), in the submit script and the array task")
for (nm in c("one digit changed", "the real constant of lib_l2d_form3", "64 zeros", "64 f")) {
  v <- switch(nm, `one digit changed` = flip_hex(Bg), `the real constant of lib_l2d_form3` = BUILD_CONST, `64 zeros` = strrep("0", 64L), `64 f` = strrep("f", 64L))
  sb <- mk_study6(paste0("g13_", gsub("[^a-z]", "", nm)), fc = gates_of(Bg), checks = gates_of(Bg), xb = gates_of(Bg)); set_const(sb, v)
  ok(all(vapply(fc_tabs, function(tb) all(both_status(sb, tb) == 1L), NA)), sprintf("the constant is another 64-digit hash (%s): every kind of table is refused in the submit script and the array task, gate files or not", nm))
}
# made to fail: a gate that does not compare the constant would accept them
sm <- mk_study6("g13_mut", fc = gates_of(Bg)); set_const(sm, flip_hex(Bg))
for (z in c("l2d_s6_fc_submit_Ver3.sh", "l2d_s6_fc_array_task_Ver3.sh")) { f <- file.path(sm$dir, "hpc", z); x <- readLines(f); k <- grep('"${b}" == "${l2d_s6_build_const}"', x, fixed = TRUE); x[k] <- sub('"${b}" == "${l2d_s6_build_const}"', '-n "${b}"', x[k], fixed = TRUE); writeLines(x, f) }
ok(length(grep("-n", readLines(file.path(sm$dir, "hpc", "l2d_s6_fc_submit_Ver3.sh")), fixed = TRUE)) >= 1L && all(both_status(sm, fc_tabs[["repro"]]) == 0L), "made to fail: with the comparison taken out of the gate, a wrong constant is accepted (so the refusals above test something)")
# the Ver2 files are unchanged; Ver2 -> Ver3 changes only the constant, the names and one header line, each marked
v2_sha <- c(`hpc/l2d_s6_fc_submit_Ver2.sh` = "d7ed1bb6bafcfbfaa9731dc50cb04924408413264bfa71c01c7deb1c84d51c76", `hpc/l2d_s6_fc_array_task_Ver2.sh` = "d4a8ea6e71a32ba310ee6a2953d70b6875089380ff70167e016c6f13319b9d1b",
            `hpc/l2d_s6_fc_job_Ver2.sh` = "c1717356344dc07921ecf5b22b203f23462941d4ba0c120aaf8395f620aafb4f", `hpc/l2d_s6_fc_job_submit_Ver2.sh` = "bd9259a53c54f7240e987017573b2b97cbb723b8a5218c6376badb7bced83a7e",
            `hpc/l2d_s6_fc_prep_Ver2.sh` = "28d84bd9e5fb909fe7c7e9914554e9036eaf6da157071adf07fb560bf10cc7dc", `hpc/l2d_s6_xb_dscores_job.sh` = "25fa0faf207c425331ea83312234ea9e0001035f92b368bac57a7cf37f709765",
            `hpc/l2d_s6_xb_dscores_submit.sh` = "6e3f3367da15e1800df5ab5b90e547a39d71e17f6db3781c9eb9dfc2a3723c7f", `R/kn_l2d_s6_fc_make_tasks_Ver2.R` = "9e576459ef6a2d7c85473a6cc53d3b47b94e487a7f66dcec950938b41580dbab",
            `R/kn_l2d_s6_fc_units_Ver2.R` = "c4639961783e624020914fdbf3893ea7a077a4b7b3e05e8654cff3548ae0e33a", `R/kn_l2d_s6_fc_score_Ver2.R` = "0c9f9a3da7285c938fd5499f520144d8bcbc4b9ee0ffc1a00cddaade723b3731",
            `R/kn_l2d_s6_xb_dscores.R` = "f579ea2ad65273ca122b9e7efbf8c7064e272db25523891e035842c581726fc7", `R/tests/test_kn_l2d_s6_fc_Ver2.R` = "976d006c795af3eb200ff94511a3fb9bafa2e24666327c808c50f6c0952db44d",
            `R/tests/l2d_s6_fc_fake_sbatch_Ver2.sh` = "ed8b1ff11a997992ecad9cc9ef5235b694f76b117bc4d3168dff617aef3b2dbe")
ok(all(vapply(names(v2_sha), function(f) identical(digest::digest(file = file.path(study, f), algo = "sha256"), unname(v2_sha[[f]])), NA)), "every earlier version of code B (Ver2 and the unversioned xb scripts, the Ver2 tests) has the sha256 of log/L2D_6.4.md (none is edited)")
name_map <- function(x) {
  x <- gsub("(?<![A-Za-z0-9_])(l2d_s6_fc_array_task|l2d_s6_fc_job_submit|l2d_s6_fc_job|l2d_s6_fc_submit)_Ver2(?![0-9A-Za-z])", "\\1_Ver3", x, perl = TRUE)
  x <- gsub("(?<![A-Za-z0-9_])(l2d_s6_xb_dscores_(?:job|submit))\\.sh", "\\1_Ver2.sh", x, perl = TRUE)
  x <- gsub("(?<![A-Za-z0-9_])(kn_l2d_s6_tasks|l2d_s6_array_task|l2d_s6_job_submit|l2d_s6_job|l2d_s6_submit)_Ver2(?![0-9A-Za-z])", "\\1_Ver3", x, perl = TRUE)
  sub("code A, hpc/l2d_s6_submit.sh", "code A, hpc/l2d_s6_submit_Ver3.sh", x, fixed = TRUE)
}
strip_marks <- function(x) sub("(   # L2D-S6 (names|build constant filled))+$", "", x)
v23 <- list(c("hpc/l2d_s6_fc_submit_Ver2.sh", "hpc/l2d_s6_fc_submit_Ver3.sh"), c("hpc/l2d_s6_fc_array_task_Ver2.sh", "hpc/l2d_s6_fc_array_task_Ver3.sh"), c("hpc/l2d_s6_fc_job_Ver2.sh", "hpc/l2d_s6_fc_job_Ver3.sh"),
            c("hpc/l2d_s6_fc_job_submit_Ver2.sh", "hpc/l2d_s6_fc_job_submit_Ver3.sh"), c("hpc/l2d_s6_xb_dscores_job.sh", "hpc/l2d_s6_xb_dscores_job_Ver2.sh"), c("hpc/l2d_s6_xb_dscores_submit.sh", "hpc/l2d_s6_xb_dscores_submit_Ver2.sh"))
diff23 <- function(a_file, b_file) {
  a <- rl(a_file); b <- rl(b_file); h <- grep("step 6.6b \\(L2D_6.6b", b); if (length(h) != 1L || length(b) != length(a) + 1L) return(list(ok = FALSE, why = "header line"))
  b <- b[-h]; exp <- name_map(a); k <- grepl("^l2d_s6_build_const=", exp); exp[k] <- sub('^(l2d_s6_build_const=)"[^"]*"', paste0('\\1"', BUILD_CONST, '"'), exp[k])
  chg <- which(b != a); bs <- strip_marks(b)
  list(ok = identical(bs, exp) && all(grepl("L2D-S6 (names|build constant filled)$", b[chg])), n_changed = length(chg), why = paste(chg[bs[chg] != exp[chg]], collapse = ","))
}
for (p in v23) { r <- diff23(p[1L], p[2L]); ok(isTRUE(r$ok), sprintf("%s differs from %s only in the names of the files, the constant and one header line, every changed line marked (%d changed lines)", p[2L], p[1L], r$n_changed %||% NA_integer_)) }
tmp13 <- file.path(scratch, "v3_mut.sh"); x <- rl("hpc/l2d_s6_fc_job_Ver3.sh"); k <- grep("^set -", x)[1L]; x[k] <- paste(x[k], "# extra"); writeLines(x, tmp13)
ok({ a <- rl("hpc/l2d_s6_fc_job_Ver2.sh"); b <- readLines(tmp13); h <- grep("step 6.6b \\(L2D_6.6b", b); b <- b[-h]; !identical(strip_marks(b), { e <- name_map(a); k2 <- grepl("^l2d_s6_build_const=", e); e[k2] <- sub('^(l2d_s6_build_const=)"[^"]*"', paste0('\\1"', BUILD_CONST, '"'), e[k2]); e }) }, "made to fail: an extra edit of a Ver3 script is found by the Ver2 -> Ver3 comparison")
# no reference to a renamed file by its earlier name in the Ver3 files (outside the header line that says what they are the version of)
old_names <- "(l2d_s6_fc_(array_task|job_submit|job|submit)|kn_l2d_s6_tasks|l2d_s6_(array_task|job_submit|job|submit))_Ver2(?![0-9A-Za-z])|l2d_s6_xb_dscores_(job|submit)\\.sh"
ok(all(vapply(vapply(v23, function(p) p[2L], ""), function(f) { x <- rl(f); x <- x[!grepl("step 6.6b \\(L2D_6.6b", x)]; !any(grepl(old_names, x[!grepl("^#.*(Ver2 of |is unchanged)", x)], perl = TRUE)) }, NA)), "no Ver3 script (and no xb script) names a renamed file by its earlier name (the header lines that say what a file is the version of excepted)")
}

# ============================================================ 14 ====================================================================================================
if (14L %in% sections) {
cat("== 14. step 6.6c: the launcher R/kn_l2d_s6_xb_dscores_Ver2.R and the scripts hpc/l2d_s6_xb_dscores_{submit,job}_Ver3.sh differ from their earlier versions only in marked lines ==\n")
sha_of <- function(f) digest::digest(file = file.path(study, f), algo = "sha256")
ok(identical(sha_of("R/kn_l2d_s6_xb_dscores.R"), "f579ea2ad65273ca122b9e7efbf8c7064e272db25523891e035842c581726fc7") && identical(sha_of("hpc/l2d_s6_xb_dscores_job_Ver2.sh"), "c934ed714956b0723cbfb799fd1f13827152e48742566f0c2d740bcdbd8e090b") && identical(sha_of("hpc/l2d_s6_xb_dscores_submit_Ver2.sh"), "918af14e42f3852f3db4778ab7650370ee60ea85598acc1e488bc216ab7a582c"), "the launcher Ver1 and the two xb scripts of Ver2 are unchanged (sha256 of log/L2D_6.4.md and log/L2D_6.6b.md)")
for (p in list(c("R/kn_l2d_s6_xb_dscores.R", "R/kn_l2d_s6_xb_dscores_Ver2.R"), c("hpc/l2d_s6_xb_dscores_job_Ver2.sh", "hpc/l2d_s6_xb_dscores_job_Ver3.sh"), c("hpc/l2d_s6_xb_dscores_submit_Ver2.sh", "hpc/l2d_s6_xb_dscores_submit_Ver3.sh"))) {
  r <- diff_marked(p[1L], p[2L], "L2D-S6 fix2")
  ok(length(r$unmarked_new) == 0L && length(r$bad_del) == 0L && r$balanced && r$kept > 0.5 * length(readLines(file.path(study, p[1L]))), sprintf("%s: every line that is not the earlier version's is marked `L2D-S6 fix2` (%d new, %d kept, %d unmarked new, %d unmarked deletions)", p[2L], r$n_new, r$kept, length(r$unmarked_new), length(r$bad_del)))
}
tmp14 <- file.path(scratch, "mut_launcher.R"); x <- rl("R/kn_l2d_s6_xb_dscores_Ver2.R"); x[grep("^kn_l2xd_prepare <- ", x)] <- "kn_l2xd_prepare <- function(...) NULL"; writeLines(x, tmp14)
ok(length(diff_marked("R/kn_l2d_s6_xb_dscores.R", tmp14, "L2D-S6 fix2")$unmarked_new) >= 1L, "made to fail: an unmarked edit of the launcher is found")
ok(!any(grepl("normalizePath(out", rl("R/kn_l2d_s6_xb_dscores_Ver2.R"), fixed = TRUE)) && any(grepl("normalizePath(out", rl("R/kn_l2d_s6_xb_dscores.R"), fixed = TRUE)), "the Ver2 launcher no longer compares normalizePath() of --out (Ver1 does)")
ok(all(vapply(c("R/kn_l2d_s6_xb_dscores_Ver2.R", "hpc/l2d_s6_xb_dscores_job_Ver3.sh", "hpc/l2d_s6_xb_dscores_submit_Ver3.sh"), function(f) !any(grepl("kn_l2d_s6_xb_dscores\\.R|l2d_s6_xb_dscores_(job|submit)_Ver2\\.sh", rl(f)[!grepl("^#.*(Ver[23] of |launcher is|step 6\\.6[bc])", rl(f))])), NA)), "the new files name no earlier version of the launcher or of the xb scripts (the header lines that say what a file is the version of excepted)")
for (f in c("hpc/l2d_s6_xb_dscores_job_Ver3.sh", "hpc/l2d_s6_xb_dscores_submit_Ver3.sh")) ok(identical(as.integer(system2("bash", c("-n", shQuote(file.path(study, f))))), 0L) && identical(const_of(f), BUILD_CONST), sprintf("%s parses and holds the build constant of step 6.6b", f))
}

cat(sprintf("\n%d passed, %d failed\n", n_ok, fails))
quit(status = if (fails > 0L) 1L else 0L)
