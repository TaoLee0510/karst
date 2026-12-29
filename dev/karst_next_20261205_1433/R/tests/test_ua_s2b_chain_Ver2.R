# test_ua_s2b_chain_Ver2.R -- made from R/tests/test_ua_s2b_chain.R (sha256 a638e8edf90fb9e03f042960d1c6e64c9b37110acc79daa9508daab20eb44a90) by UA_2B.1f. Changed: the made-up study in kn_ua_s2b_test_lib.R; cases for M-1, M-3, M-4, S-1 to S-3, S-6 to S-9, S-11, S-12.
# test_ua_s2b_chain.R -- line UA, stage 2B: the whole chain on a made-up study under tempdir(), in main mode behind an opening gate of its own: tables, bundles and forecasts of both rates,
# unit records, checks B1 to B4, one scoring; check A6 (a data set with one karyotype); refusals (A4); the comparing programs on a copy of the run. A new file. No real record is read.
#
#   Rscript R/tests/test_ua_s2b_chain.R       R_LIBS: a karst library and alfakR with predict_evo. One core. About a minute. KT_CODE: folder whose stage 2B files are tested (default: the study).

options(warn = 1)          # every warning printed where it happens (UA_2B.1f)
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
for (f in c("R/kn_ua_s2b_tables_Ver2.R", "R/kn_ua_s2b_run_Ver2.R", "R/kn_ua_s2b_score_Ver2.R", "R/kn_ua_s2b_check_run_Ver2.R", "R/kn_ua_s2b_check_chain_Ver2.R", "R/kn_ua_s2b_check_old_Ver2.R")) sys.source(kt_code_path(f), globalenv())
for (p in c("karst", "alfakR")) suppressPackageStartupMessages(loadNamespace(p))
source(file.path(KT_STUDY, "R", "tests", "kn_ua_s2b_test_lib.R"))
kn_split_guard_start(tables_dir = file.path(fs, "design", "tables"))     # the made-up study's tables; this file reads data set ids

unstart <- function() unlink(c(file.path(fs, KUB2B$started), file.path(fs, c(sub("\\.txt$", ".lock", KUB2B$started), sub("\\.txt$", ".lock.restart", KUB2B$started)))), recursive = TRUE)
make <- function(expected = counts_want, mode = "main", r = root, ...) quiet(kua2b_make_tables(fs, r, mode, libs, expected = expected, ...))

kt_block("refusals before the tables (A4)", {
  kt_stops("no gate", make(), "gate .*missing")
  gate(c("FAIL", good_gate[-1L])); kt_stops("a gate that does not start with PASS", make(), "does not start with PASS")
  gate(c("PASS", "0000", good_gate[3:4])); kt_stops("a gate with another sha256", make(), "sha256 of the spec")
  gate(c(good_gate[1:3], "label ua_s2b_20261229")); kt_stops("a gate with another label", make(), "does not name the label")
  gate(c(good_gate, "label ua_s2b_20261229")); kt_stops("a gate with two labels", make(), "no other")
  gate(good_gate)
  f <- file.path(fs, "R", "kn_ua_s2b_score_Ver2.R"); raw <- readLines(f); cat("# changed\n", file = f, append = TRUE)
  kt_stops("a changed file of the code list", make(), "differs from the code list"); writeLines(raw, f)
  kt_stops("main mode under the test label", make(r = file.path(fs, "results_hpc", "ua", KUB2B$test_label)), "test mode only")
  t_root <- file.path(fs, "results_hpc", "ua", KUB2B$test_label); dir.create(t_root, showWarnings = FALSE)
  kt_stops("test mode: a held-out id is refused before any file is opened", make(mode = "test", r = t_root, ids = c("e07", "e02"), pilot_ids = "e07"), "no file opened")
  kt_stops("numbers of data sets other than the spec's stop", make(expected = KUB2B$counts), "differs from the numbers of the spec")
  f <- file.path(fs, KUB2B$split_bases); raw <- readLines(f); x <- raw; x[3L] <- sub("heldout$", "other", x[3L]); writeLines(x, f)
  kt_stops("a base with an unknown half", make(), "unknown half"); writeLines(raw, f)
  kt_ok("nothing was written by the refused runs", !file.exists(file.path(root, "tables")))
})

kt_block("a missing default-rate record is a stop", {
  f <- kua2_record_file(fs, S$run2, "forecast", "karst", "lit1", "e03__fc__karst__default__none")
  file.rename(f, paste0(f, ".aside"))
  kt_stops("tables: a data set without a default-rate record", make(), "default-rate record")
  file.rename(paste0(f, ".aside"), f)
})

kt_block("the stored start and the classes are checked (S-8, S-9, S-11)", {
  e <- new.env(); sys.source(file.path(KT_STUDY, "R", "kn_l2d_gap_lib.R"), e)
  counts <- counts_one_row()
  kt_ok("S-9: the frozen function loses the name of a one-row count matrix, the replacement keeps it", is.null(names(e$kl2g_parent(counts))) && identical(names(kl2g_parent(counts)), "2.2.2.2"))
  kt_stops("S-11: a stored start without names", kua2b_check_start(list(parent = e$kl2g_parent(counts)), counts, "x"), "no names")
  kt_stops("S-11: a stored start with other numbers", kua2b_check_start(list(parent = c(`2.2.2.2` = 901)), counts, "x"), "not the start")
  tf <- ke4_target_file(abs_(S$run2), list(rate_id = "lit1", dataset_id = "e12")); keep <- readRDS(tf)
  x <- keep; x$parent <- unname(x$parent); saveRDS(x, tf)
  kt_stops("S-11: the table step stops on a stored start without names", make(), "no names")
  saveRDS(keep, tf)
  tabs <- file.path(fs, S$a4cpl, "tables"); f <- file.path(tabs, S$units_table[["cpl"]]); m <- file.path(tabs, S$units_manifest[["cpl"]]); keep <- list(readLines(f), readLines(m))
  x <- utils::read.delim(f, colClasses = "character"); x$event <- "maybe"; kn_run2_write_tsv(x, f)
  kn_run2_write_tsv(data.frame(role = "output", file = basename(f), sha256 = kn_run2_sha256(f)), m)
  kt_stops("S-8: a coupled event other than yes or no", make(), "event that is not yes or no")
  writeLines(keep[[1L]], f); writeLines(keep[[2L]], m)
  kt_ok("nothing was written by the refused runs", !file.exists(file.path(root, "tables")))
})

# ---- the chain ------------------------------------------------------------------------------------------------------------------------------------

man <- NULL
kt_block("tables", {
  make()
  man <<- kub22_manifest(root, "main")
  outs <- man$file[man$role == "output"]
  u <- tab("tasks_ua_s2a2_units.tsv")
  kt_ok("M-1: eleven data sets; e11, with oracle_K0_day TRUE and oracle_K0_unit_day FALSE, is left out", nrow(u) == 11L && !("e11" %in% u$dataset_id) && sum(u$pilot_set == "held_own_pool3") == 5L)
  kt_ok("tables: two arms at two rates, no other", setequal(grep("_fc_", outs, value = TRUE), sprintf("tasks_ua_s2b_fc_%s_%s.tsv", rep(c("true", "default"), each = 2), KUB2B$C)))
  d <- tab("tasks_ua_s2a2_units_default.tsv")
  kt_ok("tables: no true-landscape forecast at the default rate", !any(grepl("T@", d$members)) && all(is.na(d$def_t_sha)) && all(grepl("K0m@abm5@default@new", d$members)))
  kt_stops("tables: a written label is never overwritten", make(), "exist already")
  f <- tab("tasks_ua_s2b_fc_true_K0m.tsv")
  kt_stops("run: a task that is not one row", quiet(kua2b_run_row(fs, file.path(root, "tables", "tasks_ua_s2b_fc_true_K0m.tsv"), 99L)), "exactly one")
  other <- file.path(root, "tables", "other.tsv"); file.copy(file.path(root, "tables", "tasks_ua_s2b_fc_true_K0m.tsv"), other)
  kt_stops("run: a table that is not in the manifest", quiet(kua2b_run_row(fs, other, 1L)), "not in the manifest"); unlink(other)
  x <- readLines(file.path(root, "tables", "ua_s2b_allowed.tsv"))
  kt_stops("run: a changed list of data sets", { writeLines(x[-2L], file.path(root, "tables", "ua_s2b_allowed.tsv")); quiet(kua2b_run_row(fs, file.path(root, "tables", "tasks_ua_s2b_fc_true_K0m.tsv"), 1L)) }, "differs from the manifest")
  writeLines(x, file.path(root, "tables", "ua_s2b_allowed.tsv"))
  # a table and the manifest changed together: the data set list and the split column are still asked
  altered <- function(name, change, use) {
    f <- file.path(root, "tables", name); m <- kub22_manifest_file(root, "main"); keep <- list(readLines(f), readLines(m))
    on.exit({ writeLines(keep[[1L]], f); writeLines(keep[[2L]], m) })
    old <- kn_run2_sha256(f); writeLines(change(keep[[1L]]), f); writeLines(sub(old, kn_run2_sha256(f), keep[[2L]], fixed = TRUE), m)
    use(file.path(root, "tables", "tasks_ua_s2b_fc_true_K0m.tsv"))
  }
  altered("ua_s2b_allowed.tsv", function(l) l[!startsWith(l, "e01\t")], function(tf) kt_stops("run: a data set that is not in the list", quiet(kua2b_run_row(fs, tf, 1L)), "not in the list"))
  altered("tasks_ua_s2b_fc_true_K0m.tsv", function(l) { l[2L] <- sub("development", "sealed", l[2L]); l }, function(tf) kt_stops("run: a sealed row is no task", quiet(kua2b_run_row(fs, tf, 1L)), "exactly one|sealed"))
})

kt_block("bundles, forecasts, units", {
  outs <- man$file[man$role == "output"]
  for (n in grep("_bundle_", outs, value = TRUE)) run_table(n)
  for (n in grep("_fc_", outs, value = TRUE)) run_table(n)
  kt_ok("A6: the data set with one karyotype has a bundle and forecasts at both rates", {
    b <- kua2_read_done(kua22_bundle_file(root, root, "true", "lit1", "e01"))$rec
    all(vapply(c("true", "default"), function(r) all(vapply(KUB2B$C, function(a) !is.null(kua2_read_done(kua22_fc_file(root, a, "abm5", "lit1", "e01", r))$rec$q), NA)), NA)) && length(b$parent) == 1L && names(b$parent) == "2.2.2.2" })
  kt_ok("S-9: the data set of one count row has a named bundle start and forecasts at both rates", {
    b <- kua2_read_done(kua22_bundle_file(root, root, "true", "lit1", "e12"))$rec
    identical(names(b$parent), "2.2.2.2") && all(vapply(c("true", "default"), function(r) all(vapply(KUB2B$C, function(a) !is.null(kua2_read_done(kua22_fc_file(root, a, "abm5", "lit1", "e12", r))$rec$q), NA)), NA)) })
  run_table("tasks_ua_s2a2_units.tsv", "u1")
  run_table("tasks_ua_s2a2_units_default.tsv", "u1")
  r <- readRDS(kub22_units_file(root, "u1", "lit1", "e01", "main"))
  kt_ok("A6: its unit record holds every arm with three days of finite score", all(table(r$members$arm) == 3L) && all(c("K0", "N", "T", "K0m", "F1b-m") %in% r$members$arm) && all(is.finite(r$members$log_score)))
  r <- readRDS(kub22_units_file(root, "u1", "lit1", "e12", "main"))
  kt_ok("S-9: its unit record has finite scores and distances", all(is.finite(r$members$log_score)) && all(is.finite(r$members$d_all)))
  rd <- readRDS(kub22_units_file(root, "u1", "lit1", "e02", "default"))
  kt_ok("M-3: own records hold no truth_valid, coupled ones do", is.null(rd$truth_valid) && !is.null(readRDS(kub22_units_file(root, "u1", "lit1", "e05", "main"))$truth_valid))
  W <- kua2b_frame_of(list(rd), fs)
  kt_ok("M-3: the pinned cells make one unit of e02 invalid (day 70)", all(W$valid[W$horizon != 70]) && !any(W$valid[W$horizon == 70]))
  kt_ok("units: the default record has the default arms and no T", setequal(rd$members$arm, c("K0+default", "N+default", "K0m+default", "F1b-m+default")))
})

kt_block("B1 to B4", {
  st <- stand_ins(); s2a <- st$s2a; s2a2 <- st$s2a2
  out <- utils::capture.output(ok <- kua2b_check_run(fs, root, "u1", s2a, s2a2, expected = counts_want, n_controls = 2L))
  kt_ok("B1 to B4 pass on the made-up run, records without truth_valid included", isTRUE(ok) && sum(grepl("^B[1-4]: PASS", out)) == 4L)
  kt_ok("B1 to B4: the expected and found numbers are printed", any(grepl("22 of 22 bundles", out)) && any(grepl("8 of 8 forecasts", out)) && any(grepl("165 of 165 unit rows", out)) && any(grepl("of 11 failed|0 of 11", out)))
  kt_ok("B1 to B4: no score on the screen", !any(grepl("-[0-9]\\.[0-9]{3}", out)))
  f <- kua22_fc_file(s2a2, "K0m", "abm5", "lit1", "e08", "default")
  kt_altered(f, function(r) { r$q[["11"]] <- r$q[["11"]] * 0.5; r }, function(sha) kt_ok("B2: a control forecast that differs fails", { quiet(x <- kua2b_check_run(fs, root, "u1", s2a, s2a2, expected = counts_want, n_controls = 2L)); !x }))
  g <- file.path(s2a2, "tables", "tasks_ua_s2a2_units.tsv"); keep <- readLines(g); x <- utils::read.delim(g, colClasses = "character"); x$ua_group <- "pool3"; kn_run2_write_tsv(x, g)
  out <- utils::capture.output(ok <- kua2b_check_run(fs, root, "u1", s2a, s2a2, expected = counts_want, n_controls = 2L))
  kt_ok("S-3: B2 that compares nothing fails", !ok && any(grepl("^B2: FAIL", out)))
  writeLines(keep, g)
})

res <- NULL
kt_block("the scoring", {
  score <- function(...) quiet(res <<- kua2b_score(fs, root, "u1", n_boot = 100L, ...))
  uf <- kub22_units_file(root, "u1", "lit1", "e02", "default"); file.rename(uf, paste0(uf, ".aside"))
  kt_stops("scorer: a unit record short stops before any is read", score(), "1 of 11 unit records are absent")
  kt_ok("S-6: a stop of the checks does not take the start", !file.exists(file.path(fs, KUB2B$started)))
  file.rename(paste0(uf, ".aside"), uf)
  kt_stops("scorer: --restart without an earlier start is refused", score(restart = TRUE), "without an earlier start")
  lock <- file.path(fs, sub("\\.txt$", ".lock", KUB2B$started)); dir.create(lock, recursive = TRUE)
  kt_stops("S-7: a start taken by another (the lock alone) is refused", score(), "started before")
  unlink(lock, recursive = TRUE)
  # a crash after the start: the start file is there, no table is
  quiet(kua2b_started(fs, root, list_sha, FALSE))
  kt_stops("scorer: a second start without --restart is refused", score(), "started before")
  score(restart = TRUE)
  kt_ok("scorer: one restart of a scoring without a complete manifest writes the tables", file.exists(file.path(root, "score_s2b", "ua_manifest.tsv")))
  d <- res$files$ua_decision
  kt_ok("scorer: too few bases, so no word is read and nothing is named", all(d$value[d$item == "word C2-C1"] == "not read") && d$value[d$item == "named"] == "nothing")
  kt_ok("scorer: the guardrails that cannot be read say so", all(res$files$ua_guardrails$state %in% c("holds", "cannot be read")))
  a <- res$files$ua_alfak
  x <- a[a$set == "held_cpl_old15" & a$arm == "K0m" & a$ref == "Am", ]
  kt_ok("scorer: the missing alfak forecast is counted, its data set left out of that row", nrow(x) == 1L && x$n_without_alfak == 1L && x$n_data_sets == 1L)
  kt_stops("scorer: a second scoring is refused", score(), "score folder")
  kt_stops("scorer: a restart after a complete scoring is refused", score(restart = TRUE), "score folder|complete manifest|once")
  unlink(file.path(root, "score_s2b"), recursive = TRUE)
  kt_stops("scorer: a second scoring is refused without the score folder too", score(), "started before")
  r2 <- file.path(fs, "results_hpc", "ua", "ua_s2b_20261229"); gate(c(good_gate[1:3], "label ua_s2b_20261229")); dir.create(r2)
  file.copy(list.files(root, full.names = TRUE), r2, recursive = TRUE)
  kt_stops("scorer: a second scoring under another date label is refused", quiet(kua2b_score(fs, r2, "u1", n_boot = 100L)), "started before|another label folder")
  gate(good_gate)
})

kt_block("a failed forecast", {
  unstart()
  uf <- kub22_units_file(root, "u1", "lit1", "e03", "main")
  kt_altered(uf, function(r) { j <- r$state$arm == "F1b-m"; r$state$run_status[j] <- "error"; r$members$status[r$members$arm == "F1b-m"] <- "error"; r }, function(sha) {
    quiet(res <<- kua2b_score(fs, root, "u1", n_boot = 100L))
    f <- res$files$ua_failures
    kt_ok("a failed forecast is counted and above 5% marked", f$n_failed[f$arm == "F1b-m"] == 1L && f$above_5pct[f$arm == "F1b-m"] == "yes")
    g <- res$files$ua_guardrails
    kt_ok("F-d of the set of the failed forecast: more than 5% of the valid units without a score", g$value[g$C == "F1b-m" & startsWith(g$id, "F-d records") & g$set == "held_own_pool3"] > 0.05)
  })
})

kt_block("a forecast that is absent for good (S-6, S-12)", {
  unlink(file.path(root, "score_s2b"), recursive = TRUE); unstart()
  f <- kua22_fc_file(root, "F1b-m", "abm5", "lit1", "e04", "true"); file.rename(f, paste0(f, ".aside"))
  run_table("tasks_ua_s2a2_units.tsv", "u2"); run_table("tasks_ua_s2a2_units_default.tsv", "u2")
  kt_stops("scorer: an absent record that is not declared stops before the start", quiet(kua2b_score(fs, root, "u2", n_boot = 100L)), "planned records are absent")
  kt_ok("S-6: the start is not taken", !file.exists(file.path(fs, KUB2B$started)))
  st <- stand_ins()
  out <- utils::capture.output(ok <- kua2b_check_run(fs, root, "u2", st$s2a, st$s2a2, expected = counts_want, n_controls = 2L))
  of <- file.path(root, "check_run", "ua_outcomes_u2.tsv")
  kt_ok("check_run writes the outcomes file of the absent forecast", file.exists(of) && identical(kl2g_read_plain(of)$dataset_id, "e04") && any(grepl("1 forecasts are absent", out)))
  quiet(res <<- kua2b_score(fs, root, "u2", outcomes = of, n_boot = 100L))
  kt_ok("--outcomes with a record that is really absent: scored, the failure counted", res$files$ua_failures$n_failed[res$files$ua_failures$arm == "F1b-m"] == 1L)
  file.rename(paste0(f, ".aside"), f)
})

kt_block("check A1 compare on copies", {
  unlink(file.path(root, "score_s2b"), recursive = TRUE); unstart()
  quiet(kua2b_score(fs, root, "u1", n_boot = 100L))
  st <- stand_ins(); s2a <- st$s2a; s2a2 <- st$s2a2
  kn_run2_write_tsv(tab("tasks_ua_s2a2_units.tsv"), file.path(s2a2, "tables", "tasks_ua_s2a2_units.tsv"))
  n <- NULL; out <- utils::capture.output(n <- kua2b_compare_chain(fs, root, "u1", s2a, s2a2, "u1"))
  kt_ok("A1: a copy of the run compares equal, and the scorer counts the units of the records", n == 0L && any(grepl("A1 holds", out)))
  f <- kua22_fc_file(s2a2, "F1b-m", "abm5", "lit1", "e04", "default")
  kt_altered(f, function(r) { r$map$mean[1L] <- r$map$mean[1L] + 1e-9; r }, function(sha) kt_ok("A1: a changed stored forecast is found", { quiet(n <- kua2b_compare_chain(fs, root, "u1", s2a, s2a2, "u1")); n == 1L }))
  g <- kub22_units_file(s2a2, "u1", "lit1", "e05", "main")
  kt_altered(g, function(r) { r$truth_valid[1L] <- FALSE; r }, function(sha) kt_ok("S-1: another truth_valid in the record of 2A-2 is found", { out <- utils::capture.output(n <- kua2b_compare_chain(fs, root, "u1", s2a, s2a2, "u1")); n >= 1L && any(grepl("A1 FAILS", out)) }))
})

kt_block("pinned folder of test mode, changed code list, restart, A1 on nothing (S-3, S-4, S-5, R-1)", {
  pf <- pilot_folder(); uf <- file.path(pf, "tables", "tasks_ua_s2a2_units.tsv")
  kt_ok("S-4: the pinned folder gives the pilot data sets", identical(kua2b_pilot_ids(pf), T_PILOT))
  other <- file.path(dirname(pf), "ua_s2a2_other"); dir.create(other); file.copy(file.path(pf, "tables"), other, recursive = TRUE)
  kt_stops("S-4: another folder of 2A-2 is refused", kua2b_pilot_ids(other), "and no other")
  keep <- readLines(uf); writeLines(c(keep, keep[2L]), uf)
  kt_stops("S-4: a units table that differs from its manifest is refused", kua2b_pilot_ids(pf), "differs from its manifest")
  kn_run2_write_tsv(data.frame(role = "output", file = basename(uf), sha256 = kn_run2_sha256(uf)), file.path(pf, "tables", "ua_s2a2_manifest_main.tsv"))
  kt_stops("S-4: a units table of another length is refused", kua2b_pilot_ids(pf), "rows, not")
  unlink(pf, recursive = TRUE)

  lf <- file.path(fs, KUB2B$list); sf <- sub("\\.txt$", ".sha256", lf); tf <- file.path(fs, "R", "kn_ua_s2b_score_Ver2.R"); keep <- lapply(list(lf, sf, tf), readLines)
  cat("# another code\n", file = tf, append = TRUE)
  writeLines(vapply(sort(code, method = "radix"), sha_line, ""), lf); writeLines(sha_line(KUB2B$list), sf)
  kt_stops("S-5: tables made with another code list are refused at a later step", kua2b_allowed(root), "another code list")
  for (i in 1:3) writeLines(keep[[i]], list(lf, sf, tf)[[i]])
  kt_ok("S-5: with the list of the tables the step goes on", !is.null(kua2b_allowed(root)$ids))

  unlink(file.path(root, "score_s2b"), recursive = TRUE); unstart()
  quiet(kua2b_started(fs, root, list_sha, FALSE))
  dir.create(file.path(root, "score_s2b.partial")); writeLines("x", file.path(root, "score_s2b.partial", "ua_manifest.tsv"))
  kt_stops("R-1: a complete manifest in .partial is a complete scoring, no restart", quiet(kua2b_started(fs, root, list_sha, TRUE)), "without a complete manifest")
  unlink(file.path(root, "score_s2b.partial"), recursive = TRUE); unstart()

  quiet(kua2b_score(fs, root, "u1", n_boot = 100L))
  st <- stand_ins(); orig <- kub22_table
  assign("kub22_table", function(r, n) { x <- orig(r, n); if (identical(n, kub22_units_table("main"))) x[0L, , drop = FALSE] else x }, globalenv())
  out <- utils::capture.output(n <- kua2b_compare_chain(fs, root, "u1", st$s2a, st$s2a2, "u1"))
  assign("kub22_table", orig, globalenv())
  kt_ok("S-3: A1 that compares nothing fails", n > 0L && any(grepl("A1 FAILS", out)))
})

kt_block("check A2 on stand-ins", {
  s2a <- file.path(fs, "results_hpc", "ua", "stand_s2a"); s2a2 <- file.path(fs, "results_hpc", "ua", "stand_s2a2")
  a2_prepare(s2a, s2a2)
  t_root <- file.path(fs, "results_hpc", "ua", KUB2B$test_label)
  old <- function(out) { quiet(r <- kua2b_check_old(fs, s2a, s2a2, "u1", "old", file.path(t_root, out), n_boot = 100L)); r }
  old("a2_first")
  first <- file.path(t_root, "a2_first")
  a2_fill(first, s2a2)
  out <- utils::capture.output(r <- kua2b_check_old(fs, s2a, s2a2, "u1", "old", file.path(t_root, "a2_same"), n_boot = 100L))
  kt_ok("A2, M-4: with the note of 2A-2 the tables compare equal, every table is printed and the time", any(grepl("A2 holds", out)) && sum(r$rows_compared) > 100L && any(grepl("seconds", out)) && sum(r$listed) >= 30L)
  g <- file.path(s2a2, "score_main", "ua_w1.tsv"); keep <- readLines(g); unlink(g)
  out <- utils::capture.output(kua2b_check_old(fs, s2a, s2a2, "u1", "old", file.path(t_root, "a2_absent"), n_boot = 100L))
  kt_ok("S-2: a listed table that 2A-2 lacks fails", any(grepl("A2 FAILS", out)) && any(grepl("FAIL absent", out)))
  writeLines(keep, g)
  x <- kl2g_read_plain(g); x2 <- x; x2$set <- "other"; kn_run2_write_tsv(x2, g)
  out <- utils::capture.output(kua2b_check_old(fs, s2a, s2a2, "u1", "old", file.path(t_root, "a2_none"), n_boot = 100L))
  kt_ok("S-2: a listed table with rows of part 1 on the side of 2A-2 only fails", any(grepl("A2 FAILS", out)) && any(grepl("FAIL rows of 2A-2 only", out)))
  writeLines(keep, g)
  f <- file.path(s2a2, "score_main", "ua_diff.tsv"); x <- kl2g_read_plain(f); x$D[1L] <- as.numeric(x$D[1L]) + 1e-9; kn_run2_write_tsv(x, f)
  out <- utils::capture.output(kua2b_check_old(fs, s2a, s2a2, "u1", "old", file.path(t_root, "a2_differ"), n_boot = 100L))
  kt_ok("A2: one value off by 1e-9 fails", any(grepl("A2 FAILS", out)))
  quiet(kua2b_check_old(fs, s2a, s2a2, "u1", "new", file.path(t_root, "a5_new"), n_boot = 100L))
  y <- kl2g_read_plain(file.path(t_root, "a5_new", "ua_fig2d.tsv"))
  kt_ok("A5 run (new keys): seeded distances only, no T at the default rate, and the keys are back afterwards", all(y$distances == "seeded") && !any(grepl("^T\\+", kl2g_read_plain(file.path(t_root, "a5_new", "ua_diff.tsv"))$arm)) &&
          startsWith(kub22_key("s", "abm5", "K0", "N"), "UA|2B|"))
  # the side that is compared with 2A-2 is built as 2A-2 built it (the stand-in tables above come from the same code, so this is asked for itself)
  z <- kl2g_read_plain(file.path(first, "ua_sel_rate.tsv")); y <- kl2g_read_plain(file.path(t_root, "a5_new", "ua_sel_rate.tsv"))
  kt_ok("A2 keeps the frozen form of ua_sel_rate (compared before the change of S-10); new keys give the value only", nrow(z) > 0L && !any(z$status == "value only") && all(y$status == "value only"))
  kt_stops("check A2: an output folder outside the test label is refused", kua2b_check_old(fs, s2a, s2a2, "u1", "old", file.path(root, "a2")), "test label")
})

quit(status = if (kt_done() == 0L) 0L else 1L)
