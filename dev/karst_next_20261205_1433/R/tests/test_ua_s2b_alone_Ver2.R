# test_ua_s2b_alone_Ver2.R -- line UA, stage 2B (UA_2B.1f, M-2 and S-12): every script started once alone with Rscript in the made-up study, with its real options, exit code checked; then the
# success path of test mode under the test label (tables, draw, forecasts, units, scoring, checks A1 and A2). A new file. No real record is read.
#
#   Rscript R/tests/test_ua_s2b_alone_Ver2.R      R_LIBS: a karst library and alfakR with predict_evo. One core. KT_CODE: folder whose stage 2B files are tested (default: the study).

options(warn = 1)
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
KT_STUDY <- normalizePath(file.path(dirname(this), "..", ".."))
KT_CODE <- Sys.getenv("KT_CODE", KT_STUDY)
suppressPackageStartupMessages(library(digest))
source(file.path(KT_STUDY, "R", "tests", "kn_ua_s2a_test_lib.R"))
Sys.setenv(KN_STUDY = KT_STUDY, KN_E2_TEST_ENGINE_POP = "2000")
source(file.path(KT_STUDY, "R", "kn_guard.R"))
if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
source(kt_code_path("R/kn_ua_s2b_lib_Ver2.R"))
kua2b_load(KT_STUDY)
for (f in c("R/kn_ua_s2b_tables_Ver2.R", "R/kn_ua_s2b_run_Ver2.R", "R/kn_ua_s2b_score_Ver2.R")) sys.source(kt_code_path(f), globalenv())
for (p in c("karst", "alfakR")) suppressPackageStartupMessages(loadNamespace(p))
T_PILOT <- sprintf("e%02d", c(1:10, 12L))
source(file.path(KT_STUDY, "R", "tests", "kn_ua_s2b_test_lib.R"))

# one script of the made-up study, started alone; returns the exit code and keeps what it printed
last <- character(0)
alone <- function(script, ...) {
  keep <- Sys.getenv(c("KN_E2_TEST_ENGINE_POP", "KN_STUDY")); Sys.unsetenv(c("KN_E2_TEST_ENGINE_POP", "KN_STUDY"))
  old <- setwd(fs); on.exit({ setwd(old); do.call(Sys.setenv, as.list(keep)) })
  out <- suppressWarnings(system2(file.path(R.home("bin"), "Rscript"), c(shQuote(file.path("R", script)), shQuote(c(...))), stdout = TRUE, stderr = TRUE))
  last <<- out
  status <- attr(out, "status")
  if (is.null(status)) 0L else status
}
ok0 <- function(what, code) { if (code != 0L) print(utils::tail(last, 15L)); kt_ok(what, code == 0L) }
said <- function(x) any(grepl(x, last))
label <- "results_hpc/ua/ua_s2b_20261228"
rel <- function(p) substring(p, nchar(fs) + 2L)

kt_block("main mode, each script alone", {
  gate(good_gate)
  ok0("tables main", alone("kn_ua_s2b_tables_Ver2.R", "main", "--root", label))
  run_all()
  tf <- file.path(label, "tables", "tasks_ua_s2b_fc_true_K0m.tsv")
  ok0("run: a forecast row (exists already)", alone("kn_ua_s2b_run_Ver2.R", tf, "1"))
  ok0("run: a units row with a new tag", alone("kn_ua_s2b_run_Ver2.R", file.path(label, "tables", "tasks_ua_s2a2_units.tsv"), "1", "u9"))
  st <- stand_ins()
  ok0("check_run", alone("kn_ua_s2b_check_run_Ver2.R", "--root", label, "--tag", "u1", "--s2a-root", rel(st$s2a), "--s2a2-root", rel(st$s2a2)))
  kt_ok("check_run: B1 to B4 pass", sum(grepl("^B[1-4]: PASS", last)) == 4L)
  ok0("score", alone("kn_ua_s2b_score_Ver2.R", "--root", label, "--tag", "u1"))
  kt_ok("score: the tables and the start are written", file.exists(file.path(root, "score_s2b", "ua_manifest.tsv")) && file.exists(file.path(fs, KUB2B$started)))
  kt_ok("score: an unknown option is refused", alone("kn_ua_s2b_score_Ver2.R", "--root", label, "--tag", "u1", "--other") != 0L && said("usage"))
})

kt_block("test mode, the success path (S-12)", {
  # in the made-up study every base is of the pilot half from here on
  f <- file.path(fs, KUB2B$split_bases); x <- utils::read.delim(f, colClasses = "character"); x$ua_half <- "pilot"; kn_run2_write_tsv(x, f)
  t_label <- file.path("results_hpc", "ua", KUB2B$test_label); t_root <- file.path(fs, t_label); dir.create(t_root, showWarnings = FALSE)
  gate(c(good_gate[1:3], paste("label", KUB2B$test_label)))
  s2 <- pilot_folder(); idf <- file.path(t_root, "ids.txt"); writeLines(T_PILOT, idf)
  ok0("check_chain draw", alone("kn_ua_s2b_check_chain_Ver2.R", "draw", "--s2a2-root", rel(s2), "--out", file.path(t_label, "chain_ids.txt")))
  drawn <- readLines(file.path(t_root, "chain_ids.txt"))
  kt_ok("check_chain draw: the drawn data sets are of the pilot list", length(drawn) > 0L && all(drawn %in% T_PILOT))
  ok0("tables test", alone("kn_ua_s2b_tables_Ver2.R", "test", "--root", t_label, "--s2a2-root", rel(s2), "--ids", rel(idf)))
  run_all(t_root)
  kt_ok("forecasts and unit records of the test label", nrow(tab("tasks_ua_s2a2_units.tsv", t_root)) == length(T_PILOT) && file.exists(kub22_units_file(t_root, "u1", "lit1", "e08", "main")))
  ok0("score under the test label", alone("kn_ua_s2b_score_Ver2.R", "--root", t_label, "--tag", "u1"))
  kt_ok("score under the test label: the tables are written", file.exists(file.path(t_root, "score_s2b", "ua_manifest.tsv")))
  s2a <- file.path(fs, "results_hpc", "ua", "stand_t_s2a"); s2a2 <- file.path(fs, "results_hpc", "ua", "stand_t_s2a2")
  for (s in c(s2a, s2a2)) { dir.create(s); file.copy(list.files(t_root, full.names = TRUE), s, recursive = TRUE) }
  ok0("check_chain compare", alone("kn_ua_s2b_check_chain_Ver2.R", "compare", "--root", t_label, "--tag", "u1", "--s2a-root", rel(s2a), "--s2a2-root", rel(s2a2), "--s2a2-tag", "u1"))
  kt_ok("check_chain compare: A1 holds", said("A1 holds"))
  a2_prepare(s2a, s2a2, t_root)
  old <- function(keys, out) alone("kn_ua_s2b_check_old_Ver2.R", "--s2a-root", rel(s2a), "--s2a2-root", rel(s2a2), "--tag", "u1", "--keys", keys, "--out", file.path(t_label, out))
  ok0("check_old, keys old", old("old", "a2_first"))
  a2_fill(file.path(t_root, "a2_first"), s2a2)
  ok0("check_old, keys old, on the stand-in tables", old("old", "a2_same"))
  kt_ok("check_old: A2 holds", said("A2 holds"))
  ok0("check_old, keys new (A5)", old("new", "a5_new"))
})

quit(status = if (kt_done() == 0L) 0L else 1L)
