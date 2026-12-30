#!/usr/bin/env Rscript
# benchmark_rc: seed records of beta_salehi.R's alfak-format outputs (C5;
# DECISIONS.md 2026-12-04 12:52, Code/common/regen_alfak.R). beta_salehi.R
# called as_alfak() without seeding it: for each rate it ran set.seed(seed)
# (seed = beta_seed(id)), fitted (no random numbers), then beta_criteria(),
# whose fold draw is set.seed(seed) followed by
# sample(rep(1:5, length.out = n_minor)) when the fit has at least 5 non-major
# states. The random state at as_alfak() is therefore that state, which this
# script makes again from karst_fit.Rds and passes to as_alfak() of karst
# 1.1.4-rc2 (seed NULL: the draws continue it, and `rng$state` records it).
# The outputs are compared with the kept files; when they agree,
# karst_rng.Rds is added to the folder and nothing else changes.
#   Rscript dev/realdata/beta/regen_alfak_salehi.R TASK_FILE ID [MULTIPLES, e.g. 128:256]
# Rows go to Results/00_provenance/regen_alfak/c5/<id>[_<multiples>].tsv.
source(file.path(Sys.getenv("DEV_REPO", getwd()), "dev", "R", "common.R"))
source(file.path(dev_repo, "dev", "realdata", "R", "realdata.R"))
args <- commandArgs(TRUE)
task <- dev_task_row(args[[1]], args[[2]])
version <- rd_load_karst()
if (!"seed" %in% names(formals(karst::as_alfak))) stop("this karst build has no as_alfak(seed =)")
source(file.path(dev_repo, "dev", "realdata", "beta", "R", "beta.R"))
source(file.path(Sys.getenv("RC_HOME"), "Code", "common", "regen_alfak.R"))
if (length(args) >= 3L) beta_grid <- as.numeric(unlist(strsplit(args[-(1:2)], "[,:]")))
out_rows <- file.path(Sys.getenv("RC_HOME"), "Results", "00_provenance", "regen_alfak", "c5",
                      paste0(task$id, if (length(args) >= 3L) paste0("_", gsub("[,:]", "-", args[[3]])) else "", ".tsv"))
alfak_root <- file.path(beta_results, "salehi", "fits")
setwd(file.path(dev_repo, "benchmark", "paper"))
Sys.setenv(BENCH_RESULTS = file.path(beta_results, "salehi", "bench_unused"))
for (f in list.files("R", full.names = TRUE)) source(f)
paths <- bench_paths()
settings <- bench_settings$salehi
yi <- salehi_input(task$id, ends = TRUE, paths)
times <- input_times(yi)
seed <- beta_seed(task$id)
rows <- list()
if (task$horizon == 1) for (m in beta_grid) {
  label <- beta_label(m)
  dir <- file.path(alfak_root, task$id, "ends", label, "minobs_10")
  stage <- "beta_salehi: set.seed(beta_seed(id)) and beta_criteria()'s fold draw, then as_alfak()"
  run_file <- file.path(dir, "run.Rds")
  if (!file.exists(run_file)) { rows[[length(rows) + 1L]] <- regen_row(dir, "karst", stage, result = "no run.Rds"); next }
  if (!identical(readRDS(run_file)$status, "ok")) {
    rows[[length(rows) + 1L]] <- regen_row(dir, "karst", stage, result = "fit not ok"); next
  }
  if (file.exists(file.path(dir, "karst_rng.Rds"))) {
    rows[[length(rows) + 1L]] <- regen_row(dir, "karst", stage, result = "recorded before"); next
  }
  fit <- readRDS(file.path(dir, "karst_fit.Rds"))
  n_minor <- sum(!fit$summary$major)
  RNGkind(regen_kind[[1]], regen_kind[[2]], regen_kind[[3]])
  set.seed(seed)
  if (n_minor >= 5L) invisible(sample(rep(seq_len(5L), length.out = n_minor)))
  a <- list(minobs = 10, nboot = bench_settings$nboot, n0 = settings$n0, nb = settings$nb,
            correct_efflux = bench_settings$correct_efflux, first_time = times[1])
  out <- do.call(karst::as_alfak, c(list(fit), a))
  scratch <- file.path(tempdir(), "regen_alfak", label)
  unlink(scratch, recursive = TRUE)
  karst::write_alfak_outputs(out, scratch)
  checks <- vapply(regen_files, function(f) regen_compare(file.path(dir, f), file.path(scratch, f)), character(2))
  results <- checks["result", ]
  verdict <- if (all(results == "identical")) "identical" else if (all(results %in% c("identical", "equal"))) "equal" else
    "differs"
  if (verdict != "differs") {
    regen_save(c(out$rng, list(benchmark = list(
      stage = stage, beta_seed = seed, n_minor = n_minor, fold_draw = n_minor >= 5L, args = a,
      compared = stats::setNames(results, regen_files), regenerated_with = regen_karst_build(),
      regenerated = format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z"),
      note = paste("as_alfak() with .Random.seed = state (made by RNGkind(kind); set.seed(beta_seed);",
                   "sample(rep(1:5, length.out = n_minor)) when n_minor >= 5) reproduces the files of this folder")))),
      file.path(dir, "karst_rng.Rds"))
  }
  unlink(scratch, recursive = TRUE)
  rows[[length(rows) + 1L]] <- regen_row(dir, "karst", stage, seed, verdict,
    paste(sprintf("%s: %s %s", colnames(checks), results, checks["detail", ])[results != "identical"], collapse = " | "))
}
regen_write_rows(rows, out_rows)
