#!/usr/bin/env Rscript
# X0 of dev/realdata/extend/PLAN.md: alfak on one Salehi trajectory (first and
# last passage), the paper benchmark's settings (fit_alfak() in
# benchmark/paper/R/fit.R: minobs 10, nboot 500, n0 1e5, nb 1e7, pm 5e-5,
# correct_efflux TRUE), plus landscape_data_output = TRUE (the kriging models),
# with a seed from the trajectory's name.
#   Rscript dev/realdata/extend/alfak_fit.R TASK_FILE ID   (column: id)
# Output: DEV_RESULTS/realdata/extend/alfak/<id>/minobs_10/ (alfak's files, run.Rds)
source(file.path(Sys.getenv("DEV_REPO", getwd()), "dev", "R", "common.R"))
source(file.path(dev_repo, "dev", "realdata", "R", "realdata.R"))
args <- commandArgs(TRUE)
task <- dev_task_row(args[[1]], args[[2]])
out_root <- file.path(dev_results, "realdata", "extend", "alfak", task$id)
setwd(file.path(dev_repo, "benchmark", "paper"))
Sys.setenv(BENCH_RESULTS = file.path(dev_results, "realdata", "extend", "bench_unused"))
for (f in list.files("R", full.names = TRUE)) source(f)
paths <- bench_paths()
settings <- bench_settings$salehi
minobs <- 10L
dir <- file.path(out_root, paste0("minobs_", minobs))
if (file.exists(file.path(dir, "run.Rds"))) quit(save = "no")
Sys.setenv(OMP_NUM_THREADS = "1")
yi <- salehi_input(task$id, ends = TRUE, paths)
seed <- sum(utf8ToInt(task$id) * seq_along(utf8ToInt(task$id))) %% 100000L   # as beta_seed() in ../beta/R/beta.R
set.seed(seed)
start <- proc.time()[["elapsed"]]
result <- tryCatch({
  alfakR::alfak(yi, dir, passage_times = NULL, minobs = minobs, nboot = bench_settings$nboot, n0 = settings$n0,
                nb = settings$nb, pm = settings$pm, correct_efflux = bench_settings$correct_efflux,
                landscape_data_output = TRUE)
  NULL
}, error = function(e) conditionMessage(e))
write_run(dir, if (is.null(result)) "ok" else "failed", proc.time()[["elapsed"]] - start,
          if (is.null(result)) NA_character_ else result,
          list(package = find.package("alfakR"), seed = seed, landscape_data_output = TRUE))
