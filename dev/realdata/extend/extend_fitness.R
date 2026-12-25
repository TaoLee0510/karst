#!/usr/bin/env Rscript
# X2 of dev/realdata/extend/PLAN.md: fitness on the extended list E of one
# Salehi trajectory, for one method.
#   alfak: the re-run's krig_stable_mean (landscape_data.Rds, predict()), and
#          its landscape.Rds mean on the original list; report their agreement.
#   karst: as_alfak(fit, minobs = 10, landscape_data_output = TRUE, ...) on the
#          6ae2a24 round's karst_fit.Rds (library karst_6ae2a24), its mean
#          object on E; must equal the round's landscape.Rds mean on the
#          original list (< 1e-8), or the task stops (PLAN).
#   Rscript dev/realdata/extend/extend_fitness.R TASK_FILE ID METHOD
# Output: DEV_RESULTS/realdata/extend/fitness/<method>/<id>.rds
source(file.path(Sys.getenv("DEV_REPO", getwd()), "dev", "R", "common.R"))
source(file.path(dev_repo, "dev", "realdata", "R", "realdata.R"))
args <- commandArgs(TRUE)
task <- dev_task_row(args[[1]], args[[2]])
method <- args[[3]]
version <- rd_load_karst()
out_file <- file.path(dev_results, "realdata", "extend", "fitness", method, paste0(task$id, ".rds"))
if (file.exists(out_file)) quit(save = "no")
lst <- readRDS(file.path(dev_results, "realdata", "extend", "lists", "two_step", paste0(task$id, ".rds")))
E <- lst$E
done <- function(status, ...) {
  dev_save_rds(c(list(id = task$id, method = method, status = status, karst = version), list(...)), out_file)
  cat(task$id, method, status, "\n")
  quit(save = "no")
}
chunked <- function(n, f, size = 20000L) {
  idx <- split(seq_len(n), ceiling(seq_len(n) / size))
  unlist(lapply(idx, f), use.names = FALSE)
}
started <- proc.time()[["elapsed"]]
if (method == "alfak") {
  dir <- file.path(dev_results, "realdata", "extend", "alfak", task$id, "minobs_10")
  run <- file.path(dir, "run.Rds")
  if (!file.exists(run) || !identical(readRDS(run)$status, "ok")) done("no fit")
  ls_orig <- readRDS(file.path(dir, "landscape.Rds"))
  loadNamespace("fields"); loadNamespace("alfakR")   # predict.Krig; alfak's covariance arguments
  krig <- readRDS(file.path(dir, "landscape_data.Rds"))$mean
  if (is.null(krig)) done("no kriging model")
  km <- karst:::parse_karyotypes(E)
  mean_E <- chunked(length(E), function(i) as.numeric(stats::predict(krig, km[i, , drop = FALSE])))
} else if (method == "karst") {
  dir <- file.path(Sys.getenv("KARST_CLONE", "/share/lab_crd/taoli/Project/karst"), "benchmark", "paper",
                   "results_6ae2a24", "fits", "salehi", task$id, "ends", "karst", "minobs_10")
  run <- file.path(dir, "run.Rds")
  if (!file.exists(run) || !identical(readRDS(run)$status, "ok") || !file.exists(file.path(dir, "karst_fit.Rds"))) done("no fit")
  ls_orig <- readRDS(file.path(dir, "landscape.Rds"))
  fit <- readRDS(file.path(dir, "karst_fit.Rds"))
  rr <- readRDS(run)
  setwd(file.path(dev_repo, "benchmark", "paper"))
  Sys.setenv(BENCH_RESULTS = file.path(dev_results, "realdata", "extend", "bench_unused"))
  for (f in list.files("R", full.names = TRUE)) source(f)
  settings <- bench_settings$salehi
  # as fit_karst() in benchmark/paper/R/fit.R: first_time only when the run's
  # frequencies start at time 0 ("time0")
  as_args <- list(fit, minobs = 10, nboot = bench_settings$nboot, n0 = settings$n0, nb = settings$nb,
                  correct_efflux = bench_settings$correct_efflux, xval = FALSE, landscape_data_output = TRUE)
  if (identical(rr$freq_origin, "time0")) {
    yi <- salehi_input(task$id, ends = TRUE, bench_paths())
    as_args$first_time <- input_times(yi)[1]
  }
  set.seed(1L)
  out <- do.call(karst::as_alfak, as_args)
  obj <- out$landscape_data$mean
  mean_E <- chunked(length(E), function(i) as.numeric(stats::predict(obj, E[i])))
} else stop("unknown method ", method)

# agreement on the original list
m <- match(ls_orig$k, E)
if (anyNA(m)) done("original list not inside E", missing = sum(is.na(m)))
diff <- mean_E[m] - ls_orig$mean
agree <- list(n = length(m), max_abs_diff = max(abs(diff)), cor = stats::cor(mean_E[m], ls_orig$mean),
              sd_orig = stats::sd(ls_orig$mean))
if (method == "karst" && agree$max_abs_diff > 1e-8) done("karst check failed", agree = agree)
done("ok", E_mean = mean_E, orig_k = ls_orig$k, orig_mean = ls_orig$mean, agree = agree,
     seconds = proc.time()[["elapsed"]] - started)
