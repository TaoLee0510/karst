# test_ua_s2a_fix_a.R -- line UA, fix round 2A.2F, the findings of audit A (log/UA_2A.3_audit_A.md): S1 (an engine error of a K0 remake or of DET is a defect), R1 (V2 and the builds), S3 and S4
# (the test job), S5 (the comparisons of a bundle with an own refit and one refusal per check that no test saw). A new file. Made-up data only; no real record is read; no score is made. The
# six comparisons of the bundle are taken from the auditor's results_local/ua/audit_s2a/a2_bundle.R.
#
#   Rscript R/tests/test_ua_s2a_fix_a.R          R_LIBS: a karst library and an alfakR with predict_evo. One core.
#   KT_CODE  folder whose own files are tested (default: the study; a mutation run points it at a changed copy)
# Exit 0 = every test passes.

this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
KT_STUDY <- normalizePath(file.path(dirname(this), "..", ".."))
KT_CODE <- Sys.getenv("KT_CODE", KT_STUDY)
suppressPackageStartupMessages(library(digest))
source(file.path(KT_STUDY, "R", "tests", "kn_ua_s2a_test_lib.R"))
for (f in c("R/kn_guard.R", "R/kn_ua_s1_io.R", "R/kn_ua_s2a_lib.R")) source(kt_code_path(f))
for (f in kua2_deps(c("fit", "fc"))) source(file.path(KT_STUDY, f))
for (f in c("R/kn_ua_f1c.R", "R/kn_ua_det.R", "R/kn_ua_fit.R", "R/kn_ua_propagate_Ver2.R", "R/kn_ua_det_checks_Ver2.R")) source(kt_code_path(f))
for (p in c("karst", "alfakR")) suppressPackageStartupMessages(loadNamespace(p))
Sys.setenv(KN_E2_TEST_ENGINE_POP = "4000")
quiet <- function(x) invisible(utils::capture.output(suppressWarnings(suppressMessages(x))))
with_stub <- function(name, value, expr) {
  real <- get(name, envir = globalenv()); assign(name, value, envir = globalenv()); on.exit(assign(name, real, envir = globalenv()))
  expr
}
text <- function(f) paste(readLines(kt_code_path(f), warn = FALSE), collapse = "\n")

# ---- S3 and S4: the test job --------------------------------------------------------------------------------------------------------------------

kt_block("S3, S4: the test job and its settings", {
  d <- file.path(normalizePath(tempdir()), "kt_v1"); dir.create(d, showWarnings = FALSE)
  passed <- function(rows) {
    f <- file.path(d, "v1.tsv"); writeLines(c("toy\tpass\tdet_lib_sha256", rows), f)
    system2("bash", c("-c", shQuote(sprintf("source %s; ua_s2a_v1_passed %s", kt_code_path("hpc/ua_s2a_settings_Ver2.sh"), f)))) == 0L
  }
  kt_ok("S3: a V1 summary with every row TRUE passes", passed(c("a\tTRUE\tx", "b\tTRUE\tx")))
  kt_ok("S3: one row that is not TRUE, or no row, does not pass", !passed(c("a\tTRUE\tx", "b\tFALSE\tx")) && !passed(character(0)))
  j <- text("hpc/ua_s2a_test_job_Ver2.sh")
  has <- function(x) grepl(x, j, fixed = TRUE)
  kt_ok("S3: a written V1 is read by the job and sets its state", has("ua_s2a_v1_passed \"${v1}\" ||") && has("st=1"))
  kt_ok("S4: the header's line has the excluded nodes and the monitor", has("--exclude=\"${KN_EXCLUDE}\"") && has("submit_hourly_add_hours.sh \"${job}\" 3") && has("--qos=small --time=3-00:00:00"))
  kt_ok("S4: the job drops KN_SUPERSEDE and KN_CODE_HASH and names the memory tier", has("unset KN_SUPERSEDE KN_CODE_HASH APPTAINERENV_KN_SUPERSEDE APPTAINERENV_KN_CODE_HASH") && has("export APPTAINERENV_KN_MEM_TIER=32G"))
  kt_ok("S2: the test job takes a label of its own and refuses a run's", has("ua_s2a_<another date") && has("ua_s2a_manifest.tsv\" ]] ||") && has("the test job takes a label of its own"))
})

# ---- S1 ------------------------------------------------------------------------------------------------------------------------------------------

kt_block("S1: maps of K0 and runners", {
  res <- list(x0 = NULL, status = c(`11` = "engine failed"))
  K <- list(x0 = c(a = 1), engine = list())
  for (arm in c("K0", "K0m")) kt_stops(paste("S1: a remake of", arm, "without a forecast where the stored K0 has one stops"), kua2_check_against_k0(arm, "abm5", res, K, "x"), "gave no forecast")
  kt_ok("S1: another arm records the outcome", is.null(kua2_check_against_k0("F1a-m", "abm5", res, K, "x")) && is.null(kua2_check_against_k0("K0", "abm5", res, list(x0 = NULL), "x")))
  map <- data.frame(k = c("2.2.2", "3.2.2"), mean = c(0.5, 0.6), stringsAsFactors = FALSE)
  m <- list(map = map, outcome = NULL, extra = list())
  bad <- function(...) stop("made-up engine failure")
  got <- kua2_run_map(m, c(`2.2.2` = 5), 5e-5, c(11, 26, 70), 1:5, letters[1:5], bad)
  kt_ok("S1: an engine error of an ABM arm stays a recorded outcome", all(got$status != "ok"))
  kt_stops("S1: an error of DET's own code is not caught", kua2_run_map(m, c(`2.2.2` = 5), 5e-5, c(11, 26, 70), 1:5, letters[1:5], structure(bad, ua_det = TRUE)), "made-up engine failure")
})

# ---- the made-up study -------------------------------------------------------------------------------------------------------------------------------

cc <- kt_counts(list(`2.2.2.2` = c(702, 344), `3.2.2.2` = c(151, 377), `2.1.2.2` = c(97, 71), `2.2.3.2` = c(39, 163), `2.2.2.3` = c(28, 9), `3.3.2.2` = c(4, 31), `2.2.1.2` = c(0, 14),
                     `7.2.2.2` = c(3, 5), `2.6.3.2` = c(1, 6), `2.2.6.1` = c(0, 3), `1.4.4.2` = c(2, 2), `5.2.2.2` = c(3, 4), `4.3.2.2` = c(2, 3), `2.2.2.6` = c(5, 1), `2.3.3.4` = c(0, 2)))
beta <- 2e-3
own <- fs <- root <- det_dir <- B <- NULL
kt_block("made-up study", {
  fs <<- kt_fake_study(c(KUA2_FIT_CODE, KUA2_FC_CODE, kua2_deps(c("fit", "fc")), KUA2_FIRST, KUA2$spec_file, KUA2$s1_list, "R/kn_split_guard.R", "R/kn_ua_fit.R"), fs = file.path(normalizePath(tempdir()), "kt_fixa"))
  kt_guard(fs); kn_split_guard_start(tables_dir = file.path(fs, "design", "tables"))
  root <<- file.path(fs, "results_hpc", "ua", "ua_s2a_20261225")
  det_dir <<- file.path(normalizePath(tempdir()), "kt_fixa_det"); kua2_det_build(kt_code_path("src/kn_ua_det.cpp"), det_dir, det_dir)
  own <<- kt_dataset(fs, "kt_own", "popA", cc, coupled = FALSE, beta = beta)
  quiet(kua2_fit_task(fs, root, kt_table(fs, "b.tsv", list(c(list(task = 1L, row_id = "kt_own__ua__bundle", kind = "bundle"), own))), 1L))
  B <<- kua2_read_done(kua2_bundle_file(root, "r1", "kt_own"))$rec
  kt_ok("made-up study: a bundle", !is.null(B$nodes))
})
rec_file <- function(method, id) kua2_record_file(fs, "stored", "forecast", method, "r1", id)
fit_file <- function() kua2_record_file(fs, "stored", "fit", "karst", "r1", own$fit_id)

# ---- S5: the bundle against an own refit -----------------------------------------------------------------------------------------------------------

kt_block("S5: the bundle against an own refit", {
  n <- B$nodes; key <- "fit|kt_own|karst|default"; set.seed(kn_run2_seed(key))
  fit <- karst::fit_sparse_joint(cc, dt = 11, beta = beta)
  pr <- stats::predict(fit, n$k)
  major <- as.character(fit$summary$karyotype)[fit$summary$major]
  kt_ok("S5: the flag major is the fit's frequent karyotypes", identical(n$major, n$k %in% major) && any(!n$major & n$in_domain))
  kt_ok("S5: the flag in_domain is the fit's domain", identical(n$in_domain, n$k %in% fit$summary$karyotype) && any(n$in_domain & !n$on_rd | !n$in_domain & n$on_rd))
  kt_ok("S5: the shell is predict()'s", identical(n$shell, pr$shell) && any(n$shell != 0))
  kt_ok("S5: F is the trend's reference fitness, not L", identical(B$F, fit$trend$reference$fitness) && abs(B$F - B$L) > 1e-9)
  kt_ok("S5: observed_level is the fit's", identical(B$observed_level, fit$trend$observed_level) && !is.null(B$observed_level))
  kt_ok("S5: the trend's coefficients and centre are the fit's", identical(B$trend$coefficients, as.numeric(fit$trend$coefficients)) && identical(B$trend$centre, as.numeric(fit$trend$centre)) &&
          !isTRUE(all(B$trend$centre == rev(B$trend$centre))))
  kt_ok("S5: D holds two or more karyotypes, so F1c moves values", length(kua2_f1c_offsets(B)$D) >= 2L && max(abs(kua2_method_map("F1c-m", B, B$parent)$map$mean - kua2_method_map("F1b-m", B, B$parent)$map$mean)) > 1e-6)
})

# ---- S5: the refusals of the bundle step ---------------------------------------------------------------------------------------------------------------

kt_block("S5: refusals of the bundle step", {
  other_root <- file.path(fs, "results_hpc", "ua", "ua_s2a_20261226")
  one <- function(x) kua2_fit_task(fs, other_root, kt_table(fs, "one.tsv", list(c(list(task = 1L, row_id = "x", kind = "bundle"), x))), 1L)
  df <- file.path(fs, "data", "datasets", "made_up", "kt_own.rds"); keep <- readBin(df, "raw", file.size(df))
  saveRDS(list(dataset_id = "kt_own", counts = cc + 1), df)
  kt_stops("refusal: another data set than K0's", quiet(one(own)), "not the one that the K0 record was made from")
  writeBin(keep, df)
  with_fit <- function(change, pattern, name) kt_altered(fit_file(), change, function(sha) {
    x <- own; x$fit_sha <- sha
    kt_altered(rec_file("karst", own$k_id), function(r) { r$fit_ids$sha256 <- sha; r }, function(ksha) { x$k_sha <- ksha; kt_stops(name, quiet(one(x)), pattern) })
  })
  with_fit(function(r) { r$extra$as_alfak_seed <- r$extra$as_alfak_seed + 1L; r }, "as_alfak sub-seed", "refusal: an as_alfak sub-seed that is not the seed key's")
  with_fit(function(r) { r$extra$nboot <- r$extra$nboot + 1; r }, "another nboot", "refusal: a fit made with another nboot")
  env <- c(KN_STUDY = fs, KN_UA_S2A_OUT = other_root, KN_SUPERSEDE = "1")
  do.call(Sys.setenv, as.list(env))
  out <- suppressWarnings(system2(file.path(R.home("bin"), "Rscript"), c("--vanilla", file.path(fs, "R", "kn_ua_fit.R"), file.path(fs, "one.tsv"), "1"), stdout = TRUE, stderr = TRUE))
  Sys.unsetenv(c("KN_SUPERSEDE", "KN_UA_S2A_OUT")); Sys.setenv(KN_STUDY = fs)
  kt_ok("refusal: the fit script with KN_SUPERSEDE set", identical(attr(out, "status"), 1L) && any(grepl("KN_SUPERSEDE is set", out)))
})

# ---- S5: refusals of the forecast step, DET and records -----------------------------------------------------------------------------------------------

kt_block("S5: refusals of the forecast step", {
  other <- paste(strrep("0", 64L), strrep("1", 64L), sep = ";")
  fc <- function(x, arm, engine) kua2_fc_task(fs, root, kt_table(fs, "f.tsv", list(kt_fc_row(x, 1L, arm, engine))), 1L, det_dir)
  kf <- rec_file("karst", own$k_id)
  kt_altered(kf, function(r) { r$engine$build$build_id <- other; r }, function(sha) { x <- own; x$k_sha <- sha
    b <- kua2_bundle_file(root, "r1", "kt_own")
    kt_altered(b, function(z) { z$sources$sha256[z$sources$role == "K0"] <- sha; z }, function(bs) kt_stops("refusal: check (d), another engine build than K0's", quiet(fc(x, "K0m", "abm5")), "check \\(d\\) fails")) })
  nf <- rec_file("ref_neutral", own$n_id)
  kt_altered(nf, function(r) { r$seeds <- r$seeds + 1L; r }, function(sha) { x <- own; x$n_sha <- sha
    kt_stops("refusal: a reference record of other seeds", quiet(fc(x, "N-g0", "det")), "seeds are not the data set's") })
  keep <- readLines(paste0(nf, ".run.tsv"))
  writeLines(sub("^(cmp:input_sha256:dataset\t).*$", paste0("\\1", strrep("0", 64L)), keep), paste0(nf, ".run.tsv"))
  kt_stops("refusal: a reference record of another data set", quiet(fc(own, "N-gm", "det")), "another data set than the K0 record")
  writeLines(keep, paste0(nf, ".run.tsv"))
  K <- readRDS(kf)
  five <- K$replicates
  res <- list(x0 = K$x0, replicates = c(five, five, five, five), status = c(`11` = "ok"))
  kt_ok("20 runs: the same first five are taken", !is.null(kua2_check_against_k0("K0", "abm20", res, K, "x")))
  res$replicates[[2L]] <- list()
  kt_stops("refusal: 20 runs whose first five are not the stored ones", kua2_check_against_k0("K0", "abm20", res, K, "x"), "does not come out again")
  x0 <- K$x0; x0[1:2] <- x0[1:2] + c(0.01, -0.01)
  kt_stops("refusal: a start other than the stored K0's", kua2_check_against_k0("K0m", "det", list(x0 = x0, status = "ok"), K, "x"), ".")
  det <- kua2_det_load(det_dir, kt_code_path("src/kn_ua_det.cpp"))
  eng <- kua2_det_engine(det, kua2_pij())
  map <- data.frame(k = c("2.2.2.2", "3.2.2.2", "2.2.2.2"), mean = c(0.5, 0.6, 0.7), stringsAsFactors = FALSE)
  got <- eng(map, c(`2.2.2.2` = 5), 5e-5, c(11, 26, 70), 1:5, letters[1:5])
  kt_ok("refusal: a map with a karyotype twice gives no DET forecast", identical(unname(got$status[1L]), "map empty or not finite"))
  kt_stops("refusal: a forecast day off the step grid", kua2_det_day_steps(c(11.05, 26, 70)), "whole number of steps")
  f <- kua2_bundle_file(root, "r1", "kt_own"); keep <- readBin(f, "raw", file.size(f))
  writeBin(c(keep, as.raw(0L)), f)
  kt_stops("refusal: a record that differs from its run record", kua2_read_done(f), "differs from its run record")
  writeBin(keep, f)
  p <- names(KUA2$pins)[1L]
  cat("# changed\n", file = file.path(fs, p), append = TRUE)
  kt_stops("refusal: a pinned source that differs", kua2_check_sources(fs, kua2_deps("fit")), "pinned sha256")
  file.copy(file.path(KT_STUDY, p), file.path(fs, p), overwrite = TRUE)
})

# ---- R1, S1 end to end and S5 of V1 and V2 -------------------------------------------------------------------------------------------------------------

kt_block("S1 end to end, V1, V2", {
  tf <- kt_table(fs, "fc.tsv", list(kt_fc_row(own, 1L, "K0", "det"), kt_fc_row(own, 2L, "K0", "abm20"), kt_fc_row(own, 3L, "K0m", "det"), kt_fc_row(own, 4L, "K0m", "abm20"), kt_fc_row(own, 5L, "K0", "abm5"), kt_fc_row(own, 6L, "F1a-m", "det")))
  with_stub("kn_e2_engine", function(...) stop("made-up failure"), kt_stops("S1: K0 on the ABM with an engine that fails stops, no record", quiet(kua2_fc_task(fs, root, tf, 5L, det_dir)), "gave no forecast"))
  kt_ok("S1: nothing was written for it", !file.exists(kua2_fc_file(root, "K0", "abm5", "r1", "kt_own")))
  with_stub("kua2_det_steps", function(...) stop("the expected cell numbers overflowed"),
            kt_stops("S1: a DET run that stops on its own error stops the task", quiet(kua2_fc_task(fs, root, tf, 6L, det_dir)), "overflowed"))
  for (j in 1:4) quiet(kua2_fc_task(fs, root, tf, j, det_dir))
  tv <- kt_table(fs, "v2.tsv", list(own))
  v1f <- file.path(root, "det_checks", "V1", "v1_summary.tsv"); dir.create(dirname(v1f), recursive = TRUE, showWarnings = FALSE)
  lib <- kua2_det_manifest(det_dir)[["lib"]]
  v1 <- function(x) utils::write.table(x, v1f, sep = "\t", quote = FALSE, row.names = FALSE)
  v2 <- function() quiet(kua2_v2_task(fs, root, tv, n_need = 1L, line = 1L))
  v1(data.frame(toy = "t", pass = TRUE))
  kt_stops("R1: a V1 summary without a DET library", v2(), "names no single DET library")
  v1(data.frame(toy = "t", pass = TRUE, det_lib_sha256 = strrep("0", 64L)))
  kt_stops("R1: DET records of another library than V1's", v2(), "that V1 judged")
  v1(data.frame(toy = "t", pass = TRUE, det_lib_sha256 = lib))
  a <- kua2_fc_file(root, "K0m", "abm20", "r1", "kt_own")
  kt_altered(a, function(r) { r$engine$build$build_id <- "another"; r }, function(sha) kt_stops("R1: ABM records of two engine builds", v2(), "more than one engine build"))
  k <- kua2_fc_file(root, "K0", "abm20", "r1", "kt_own")
  kt_altered(k, function(r) { r$replicates[[2L]] <- r$replicates[[3L]]; r }, function(sha) kt_stops("refusal: V2, the first five of K0's 20 runs", v2(), "first five of the 20 runs of K0"))
  kt_altered(k, function(r) { r$q[["26"]] <- rev(r$q[["26"]]); r }, function(sha) kt_stops("refusal: V2, a q that is not the mean of the 20 runs", v2(), "not the mean of its 20 runs"))
  r1 <- file.path(fs, "results_hpc", "ua", "ua_s2a_20261227")
  value <- with_stub("kua2_v1_run", function(...) list(counts = data.frame(a = 1), summary = data.frame(toy = "t", pass = FALSE)), {
    v <- NULL; quiet(v <- kua2_v1_task(fs, r1, det_dir)); v })
  kt_ok("refusal: V1 that fails says so to its caller", isFALSE(value))
})

quit(status = if (kt_done()) 1L else 0L)
