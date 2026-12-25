# Cost of M5 (R/dl_forecast.R) per data set, measured on two pilot data sets
# and extrapolated to the step-1 data sets that exist when it runs.
#
#   Rscript scripts/w13_forecast_cost.R
#
# Measured per pilot data set: building the list, building the step map,
# the time per engine step, and W1 against the true population. The cost of
# one data set is then about
#   list + n_sets x (map + steps x per_step + W1),   n_sets = 5 rate sets
# (truth, equal, KARST default, driver known, alfak), with list size and the
# per-step time growing with the list (the per-step time is the difference of
# a run of 3000 steps and a run of 0 steps). Output:
# results/pilot/analysis/m5_cost.tsv (measurements) and
# results/pilot/analysis/m5_cost_step1.tsv (extrapolation per data set).

study <- normalizePath(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), ".."))
Sys.setenv(DL_STUDY = study)
for (f in c("dl_landscape.R", "dl_design.R", "dl_generate.R", "dl_score.R", "dl_edges.R", "dl_forecast.R")) source(file.path(study, "R", f))
out_dir <- file.path(study, "results", "pilot", "analysis")
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
elapsed <- function(expr) { t0 <- proc.time()[["elapsed"]]; force(expr); proc.time()[["elapsed"]] - t0 }

measure_steps <- 3000L
rows <- lapply(c("drv_L10_a_A3_T50_main", "drv_L01_b_A3_T50_main"), function(id) {
  ds <- readRDS(file.path(study, "results", "pilot", "datasets", paste0(id, ".rds")))
  labels <- NULL
  t_list <- elapsed(labels <- dl_forecast_list(ds))
  rates <- dl_forecast_truth_rates(ds, labels)
  eng <- NULL
  map <- NULL
  t_build <- elapsed(eng <- dl_engine_build(labels))
  t_map <- elapsed(map <- dl_engine_matrix(eng, rates, ds$beta))
  start <- ds$counts[, 2L]
  start <- start[start > 0]
  n0 <- numeric(length(labels))
  n0[match(names(start), labels)] <- start
  fc <- NULL
  t_zero <- elapsed(dl_engine_run(eng, n0, rates, ds$beta, 0L))      # the map alone
  t_steps <- elapsed(fc <- dl_engine_run(eng, n0, rates, ds$beta, measure_steps))
  t_w1 <- elapsed(w <- dl_w1(fc, ds$truth$frequency_forecast))
  data.frame(dataset_id = id, observed_t1 = length(start), n_list = length(labels), nnz = length(map$M@x),
             list_seconds = t_list, engine_build_seconds = t_build, map_seconds = t_map,
             per_step_seconds = (t_steps - t_zero) / measure_steps, measured_steps = measure_steps,
             forecast_support_ge_1e5 = sum(fc >= 1e-5), truth_support = length(ds$truth$frequency_forecast),
             w1_seconds = t_w1, stringsAsFactors = FALSE)
})
cost <- do.call(rbind, rows)
cost$per_step_per_million_list <- cost$per_step_seconds / cost$n_list * 1e6
utils::write.table(cost, file.path(out_dir, "m5_cost.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
print(cost)

# List size per observed karyotype at the second time point, from all 10
# pilot data sets (cheap to count).
pilot <- do.call(rbind, lapply(list.files(file.path(study, "results", "pilot", "datasets"), full.names = TRUE), function(p) {
  ds <- readRDS(p)
  data.frame(observed_t1 = sum(ds$counts[, 2L] > 0), n_list = length(dl_forecast_list(ds)))
}))
ratio <- max(pilot$n_list / pilot$observed_t1)   # upper case: the largest list per observed karyotype
per_step <- max(cost$per_step_per_million_list) / 1e6
build_per <- max((cost$list_seconds + cost$engine_build_seconds) / cost$n_list)
w1 <- max(cost$w1_seconds)
cat(sprintf("list per observed karyotype at t1: %.0f to %.0f (upper case %.0f)\n", min(pilot$n_list / pilot$observed_t1),
            max(pilot$n_list / pilot$observed_t1), ratio))

files <- list.files(file.path(study, "results", "step1", "datasets"), pattern = "\\.rds$", full.names = TRUE)
if (length(files)) {
  step1 <- do.call(rbind, lapply(files, function(p) {
    ds <- readRDS(p)
    data.frame(dataset_id = ds$dataset_id, observed_t1 = sum(ds$counts[, 2L] > 0),
               steps = as.integer(round((ds$truth$forecast_day - ds$t1_day) / 0.1)), stringsAsFactors = FALSE)
  }))
  step1$n_list_est <- step1$observed_t1 * ratio
  n_sets <- 5L
  step1$seconds_est <- step1$n_list_est * build_per + n_sets * (step1$n_list_est * per_step * (step1$steps + 1) + w1)
  utils::write.table(step1, file.path(out_dir, "m5_cost_step1.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
  cat(sprintf("step-1 data sets present: %d; estimated M5 seconds per data set: median %.0f, 90%% %.0f, max %.0f; total %.1f CPU-h\n",
              nrow(step1), stats::median(step1$seconds_est), stats::quantile(step1$seconds_est, 0.9), max(step1$seconds_est),
              sum(step1$seconds_est) / 3600))
}
