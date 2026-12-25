# test_kn_l2d_fc_record_read_Ver4.R -- Ver4: the same assertions as Ver3, only the default fixture is record_read_fixture_v4 (v3 was rewritten by an in-place run of the suite and is superseded; never run the suite on the fixture itself). Ver3 of the test: the same test as Ver2 on the Ver2 set of code B (the fix round after the audit log/L2D_4.5.md: R/kn_l2d_fc_*_Ver2.R). Ver2 of the test (fix: the fixture ships NO forecast record and the read phase removes any <label folder>/forecasts/ before it runs the task, so the assertions read only what the run in this environment wrote; Ver1 shipped a forecast record built on the Mac, whose code and library hashes the RED run refused). The test "record read" of step 4.4 (design/D2d_STAGE4_r2.md 8.2, open item O10): can a U2 fit record, which holds `state = list(method = "karst", fit = <the fit object of the
# patched build>)`, be read by R/kn_l2d_fc_task_Ver2.R in package E's forecast environment (no lib_l2d_form on the library path, the boot guard installed)?
#   Rscript R/tests/test_kn_l2d_fc_record_read_Ver4.R                       build the fixture with the stage-3 study copy's patched library, then read it   (a Mac with that library)
#   Rscript R/tests/test_kn_l2d_fc_record_read_Ver4.R build [FIXTURE]       only the fixture (needs R_LIBS or KN_L2D_LIB: the patched karst library of results_local/l2d_s3_dev/lib)
#   Rscript R/tests/test_kn_l2d_fc_record_read_Ver4.R read FIXTURE          only the read phase: self-contained (the fixture holds copies of the R files it runs and synthetic design tables); this is the form that runs on RED
#                                                                       by sbatch in the forecast image (the main session has a runner sync only this file and the fixture, add-only, and run it before the audit)
# SYNTHETIC fixture only: a made-up data set of 22 karyotypes, a fit made by the L2d plug-in on it, made-up design tables with a sealed row each, a made-up register. No real data, no fit or forecast record of the
# study, no design table of the study is read: the fixture is its own study folder (copies of the R files under test), so the real split guard runs on the fixture's tables, never on the study's.
# What the read phase does: (1) says where it ran (host, R, library paths, whether any `karst` is installed on them, the alfakR build); (2) runs the real task, `Rscript <fixture>/R/kn_l2d_fc_task_Ver2.R TABLE 1`, in a fresh
# R process started as the forecast tasks are started (--vanilla, boot guard first, split guard last); the engine is shrunk by KN_E2_TEST_ENGINE_POP (package E's own test switch) so that it takes seconds;
# (3) asserts: exit 0; the forecast record exists with a completed run record; it names the fit id ending __L2d-U2 with the fit file's sha256; its map[, c(k, mean)] is identical() to the fit record's; no horizon has a status
# that begins `fit failed`, `fit has no map` or `engine error caught and recorded`; (4) reports the namespaces loaded before and after the read of the record (a separate fresh process that makes the same readRDS call under
# the same boot guard) and, if a `karst` namespace was loaded, from which folder. Exit status 0 only when every assertion holds; a failure of the read is a stop before step 4.5 (O10): say so in the report.
args <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args[grep("^--file=", args)])))
study <- normalizePath(file.path(here, "..", ".."))
av <- commandArgs(trailingOnly = TRUE)
phase <- if (length(av) && av[[1L]] %in% c("build", "read")) av[[1L]] else "both"
default_fx <- file.path(study, "results_local", "l2d_s4_dev", "record_read_fixture_v4")
fx <- if (length(av) >= 2L) normalizePath(av[[2L]], mustWork = FALSE) else default_fx
rscript <- file.path(R.home("bin"), "Rscript")
fails <- 0L; n_ok <- 0L
ok <- function(cond, msg) { p <- isTRUE(cond); cat(if (p) "PASS " else "FAIL ", msg, "\n", sep = ""); if (p) n_ok <<- n_ok + 1L else fails <<- fails + 1L }
wtab <- function(x, f) { dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE); utils::write.table(x, f, sep = "\t", quote = FALSE, row.names = FALSE) }

build_fixture <- function() {
  lib <- Sys.getenv("KN_L2D_LIB", file.path(study, "results_local", "l2d_s3_dev", "lib"))
  if (!dir.exists(file.path(lib, "karst"))) stop("no patched karst library at ", lib, " (set KN_L2D_LIB)", call. = FALSE)
  unlink(fx, recursive = TRUE); dir.create(fx, recursive = TRUE)
  fx <<- normalizePath(fx)
  # the R files under test, copied (the read phase runs the copies)
  for (f in c("kn_boot_guard.R", "kn_guard.R", "kn_split_guard.R", "kn_run2_lib.R", "kn_run2_task.R", "kn_l2d_fc_lib_Ver2.R", "kn_l2d_fc_plugins_Ver2.R", "kn_l2d_fc_task_Ver2.R", "kn_l1e_fc_lib.R", "kn_e2_lib.R", "kn_e2_plugins.R", "kn_e2_forecast.R", "kn_run2_truth_lib.R")) {
    dir.create(file.path(fx, "R"), showWarnings = FALSE); file.copy(file.path(study, "R", f), file.path(fx, "R", f))
  }
  wtab(data.frame(root = "/nonexistent_sealed_root_of_the_fixture", mode = "sealed", description = "made up", kind = "sealed"), file.path(fx, "isolation", "SEALED.tsv"))
  tb <- file.path(fx, "design", "tables")
  wtab(data.frame(population_id = c("pop_toy_1", "pop_sealed_1"), split = c("development", "sealed")), file.path(tb, "populations.tsv"))
  wtab(data.frame(dataset_id = c("ds_toy_1", "ds_sealed_1"), split = c("development", "sealed")), file.path(tb, "datasets.tsv"))
  wtab(data.frame(bias_dataset_id = c("bds_toy_1", "bds_sealed_1"), split = c("development", "sealed")), file.path(tb, "datasets_bias.tsv"))
  wtab(data.frame(landscape_id = c("ls_toy_1", "ls_sealed_1"), split = c("development", "sealed")), file.path(tb, "landscapes.tsv"))
  # the child that makes the fit with the patched library (the parent stays free of karst)
  child <- file.path(fx, "build_child.R")
  writeLines(c(
    sprintf('study <- "%s"; fx <- "%s"', study, fx),
    'Sys.setenv(KN_STUDY = study, KN_L2D_TEST = "1")',
    'suppressPackageStartupMessages({library(digest); requireNamespace("karst"); requireNamespace("TMB")})',
    'source(file.path(study, "R", "kn_run2_lib.R")); source(file.path(study, "R", "kn_l2d_form_plugins_Ver2.R"))',
    'cnt <- readRDS(file.path(study, "results_local", "l2d_s3_dev", "fit_patched.rds"))$cnt; colnames(cnt) <- c("0", "11")',
    'ds <- "ds_toy_1"; key0 <- sprintf("fit|%s|karst|default", ds); fid <- paste0(ds, "__fit__karst__oracle__L2d-U2")',
    'inp <- list(row = list(dataset_id = ds, variant = "L2d-U2", purpose = "L2d-s4-first", arm = "oracle", row_id = fid), train = list(counts = cnt), beta = 5e-5, seed = kn_run2_seed(key0), seed_key = key0)',
    'pl <- kn_run2_plugin("fit", "karst"); res <- pl$run(inp, list(tmp = tempdir()))',
    'stopifnot(identical(res$status, "ok"), !is.null(res$map), isTRUE(pl$keep_state)); kn_run2_check_fit_result(res, "karst", "L2d-U2")',
    'cat("fit made with karst", as.character(utils::packageVersion("karst")), "from", dirname(system.file(package = "karst")), "\\n")',
    'dsrow <- data.frame(dataset_id = ds, population_id = "pop_toy_1", base_seed = "7", condition_id = "C1", set = "main", rate_id = "lit1", generator = "abm_karst", design_id = "D1", split = "development", cutoff_day = 20, n_tp = 2L, beta_own = 0.00011, stringsAsFactors = FALSE)',
    'wsha <- function(f) digest::digest(file = f, algo = "sha256")',
    'atomic <- function(x, f) { dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE); saveRDS(x, f) }',
    'runrec <- function(f, items) utils::write.table(data.frame(item = names(items), value = unlist(items), stringsAsFactors = FALSE), paste0(f, ".run.tsv"), sep = "\\t", quote = FALSE, row.names = FALSE)',
    'dsf <- file.path(fx, "results", "datasets", "abm_karst", paste0(ds, ".rds"))',
    'atomic(list(dataset_id = ds, counts = cnt, days = c(0, 11), days_rel = c(0, 11), depth = c(1e4, 1e4), cutoff_day = 20, t0 = 0, scored_fit = TRUE), dsf); runrec(dsf, list(status = "ok", result_sha256 = wsha(dsf)))',
    'root <- file.path(fx, "results_hpc", "l2d", "l2d_s4_test"); ff <- file.path(root, "fits", "karst", "lit1", paste0(fid, ".rds"))',
    'rec <- c(as.list(dsrow[c("dataset_id", "population_id", "base_seed", "condition_id", "set", "rate_id", "generator", "design_id", "split", "cutoff_day")]), list(fit_id = fid, status = "ok", message = "", convergence = res$convergence, minobs = res$minobs, map = res$map, domain = res$domain, map_status = "ok", state = res$state, extra = res$extra))',
    'atomic(rec, ff); runrec(ff, list(status = "ok", result_sha256 = wsha(ff)))',
    'rows <- kn_run2_rows(dsrow, "forecast", "L2d-s4-fc", "karst", "oracle", "F-L2d-U2", fit_variant = "L2d-U2"); rows$fit_variant <- "L2d-U2"; rows$group <- "iso"; rows$task <- 1L',
    'stopifnot(endsWith(rows$fit_ids, "__L2d-U2"), identical(rows$fit_ids, fid))',
    'dir.create(file.path(root, "tables"), recursive = TRUE, showWarnings = FALSE); dir.create(file.path(fx, "results", "run2"), recursive = TRUE, showWarnings = FALSE)',
    'utils::write.table(rows, file.path(root, "tables", "tasks_l2d_s4_fc_probe.tsv"), sep = "\\t", quote = FALSE, row.names = FALSE)',
    'cat("fixture written under", fx, ", fit file", round(file.size(ff) / 1024, 1), "KB\\n")'), child)
  out <- suppressWarnings(system2(rscript, c("--vanilla", shQuote(child)), stdout = TRUE, stderr = TRUE, env = c(paste0("R_LIBS=", lib), "KN_L2D_TEST=1")))
  cat(out, sep = "\n")
  if (!is.null(attr(out, "status")) && attr(out, "status") != 0L) stop("the fixture could not be built", call. = FALSE)
  invisible(fx)
}

read_phase <- function() {
  cat("== where this ran ==\n")
  cat(sprintf("host %s; %s; platform %s\n", Sys.info()[["nodename"]], R.version.string, R.version$platform))
  cat("library paths:", paste(.libPaths(), collapse = " : "), "\n")
  ok(!any(grepl("lib_l2d", .libPaths())), "no stage library (lib_l2d_*) is on the library path of this process")
  ip <- rownames(utils::installed.packages())
  cat("alfakR installed:", "alfakR" %in% ip, if ("alfakR" %in% ip) paste0(" (RemoteSha ", utils::packageDescription("alfakR")$RemoteSha, ")") else "", "\n")
  cat("karst installed on the library paths:", if ("karst" %in% ip) system.file(package = "karst") else "no", "\n")
  fx <<- normalizePath(fx)
  root <- file.path(fx, "results_hpc", "l2d", "l2d_s4_test")
  fid <- "ds_toy_1__fit__karst__oracle__L2d-U2"; ff <- file.path(root, "fits", "karst", "lit1", paste0(fid, ".rds"))
  stopifnot(file.exists(ff))
  # --- the namespaces before and after the read of the record, in a fresh process under the same boot guard
  probe <- file.path(fx, "read_probe.R")
  writeLines(c(sprintf('Sys.setenv(KN_STUDY = "%s", KN_OUT = "%s")', fx, file.path(fx, "results")),
               'source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))',
               sprintf('n0 <- loadedNamespaces(); x <- readRDS("%s"); n1 <- loadedNamespaces()', ff),
               'cat("READ_OK", class(x$state$fit)[1L], "\\n"); cat("NS_BEFORE", length(n0), "\\n"); cat("NS_ADDED", setdiff(n1, n0), "\\n")',
               'cat("KARST_LOADED", "karst" %in% n1, if ("karst" %in% n1) dirname(system.file(package = "karst")) else "", "\\n")'), probe)
  out <- suppressWarnings(system2(rscript, c("--vanilla", shQuote(probe)), stdout = TRUE, stderr = TRUE, env = c("R_LIBS=")))
  cat("== the record read in a fresh process under the boot guard ==\n"); cat(out, sep = "\n")
  ok(any(grepl("^READ_OK", out)) && is.null(attr(out, "status")), "the fit record with its state is read (readRDS under the boot guard, no stage library)")
  cat("namespaces loaded by the read:", sub("^NS_ADDED ?", "", grep("^NS_ADDED", out, value = TRUE)), "\n")
  ok(any(grepl("^KARST_LOADED FALSE", out)), "no karst namespace is loaded by the read (otherwise: see the report line above for its folder)")
  # --- the real task, started as the forecast tasks are started. Ver2: no forecast record exists before it runs (a record from another environment would fail the run protocol's hash check)
  unlink(file.path(root, "forecasts"), recursive = TRUE)
  ok(!dir.exists(file.path(root, "forecasts")), "no forecast record exists before the task runs (the assertions below read only what this run wrote)")
  table <- file.path("results_hpc", "l2d", "l2d_s4_test", "tables", "tasks_l2d_s4_fc_probe.tsv")
  env <- c("R_LIBS=", paste0("KN_RUN2_PLUGINS=R/kn_l2d_fc_plugins_Ver2.R"), "KN_RUN2_KIND=forecast", "KN_RUN2_METHOD=karst", paste0("KN_RUN2_OUT=", file.path(fx, "results", "run2")),
           paste0("KN_L2D_S4_OUT=", root), paste0("KN_OUT=", file.path(fx, "results")), "KN_E2_TEST_ENGINE_POP=100", "KN_MEM_TIER=4G", "KN_SUPERSEDE=")
  t0 <- proc.time()[["elapsed"]]
  out <- suppressWarnings(system2(rscript, c("--vanilla", shQuote(file.path(fx, "R", "kn_l2d_fc_task_Ver2.R")), shQuote(file.path(fx, table)), "1"), stdout = TRUE, stderr = TRUE, env = env))
  st <- if (is.null(attr(out, "status"))) 0L else attr(out, "status")
  cat("== the task ==\n"); cat(tail(out, 12L), sep = "\n"); cat(sprintf("exit status %d in %.1f s\n", st, proc.time()[["elapsed"]] - t0))
  ok(st == 0L, "the task reads the record and ends with exit 0")
  fcf <- file.path(root, "forecasts", "karst", "lit1", "ds_toy_1__fc__karst__oracle__F-L2d-U2.rds")
  ok(file.exists(fcf) && file.exists(paste0(fcf, ".run.tsv")), "the forecast record and its completed run record exist under the label folder")
  if (file.exists(fcf)) {
    fc <- readRDS(fcf)
    ok(is.data.frame(fc$fit_ids) && nrow(fc$fit_ids) == 1L && identical(fc$fit_ids$fit_id, fid) && endsWith(fc$fit_ids$fit_id, "__L2d-U2"), "the forecast record names the __L2d-U2 fit id")
    ok(identical(fc$fit_ids$sha256, digest::digest(file = ff, algo = "sha256")), "it records the fit file's sha256")
    fr <- readRDS(ff)
    ok(identical(fc$map[, c("k", "mean")], fr$map[, c("k", "mean")]), "the map handed to the plug-in is identical() to the fit record's map[, c(k, mean)]")
    ok(!any(grepl("^(fit failed|fit has no map|engine error caught and recorded)", fc$status)), sprintf("no horizon has a status that shows the record read wrongly (statuses: %s)", paste(unique(fc$status), collapse = " | ")))
    cat("forecast record status:", fc$run_status, "\n")
  }
  if (st != 0L) cat("A FAILED READ IS A STOP BEFORE STEP 4.5 (O10): the forecast environment of the note has to change and the note is revised first.\n")
}

if (phase %in% c("build", "both")) build_fixture()
if (phase %in% c("read", "both")) read_phase()
cat(sprintf("\nrecord read test: %d passed, %d failed (%s; host %s)\n", n_ok, fails, if (phase == "build") "build only" else "read phase ran", Sys.info()[["nodename"]]))
quit(status = if (fails) 1L else 0L)
