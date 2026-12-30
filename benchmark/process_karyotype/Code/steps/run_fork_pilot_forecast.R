args <- commandArgs(trailingOnly = TRUE)
if (!length(args) %in% c(5L, 6L)) {
  stop("Usage: Rscript run_fork_pilot_forecast.R PROJECT ARM REGIME RATE METHOD [timing]")
}
project <- args[[1L]]
arm_id <- args[[2L]]
regime <- args[[3L]]
rate_id <- args[[4L]]
method <- args[[5L]]
timing <- length(args) == 6L
if (timing) stopifnot(args[[6L]] == "timing")
stopifnot(Sys.getenv("ALFAK") == "dev")

round_home <- Sys.getenv("ROUND_HOME")
source(file.path(round_home, "lib/methods.R"))
source(file.path(round_home, "wp2_realdata/wp2_lib.R"))
wp2_source_paper()
source(file.path(project, "Code/config/experiment_design.R"))
design <- file.path(project, "Results/02_design")
pilot <- read.delim(file.path(design, "pilot_arms.tsv"))
arm <- pilot[pilot$arm_id == arm_id & pilot$split == "exploration", ]
stopifnot(nrow(arm) == 1L, arm$experiment %in% c("X1", "X2", "X3", "X4"),
          regime %in% c("two", "three", "four"), method %in% rv_methods,
          rate_id %in% c("generating", "fixed_sensitivity"))
experiment <- if (arm$experiment == "X2") "X1" else arm$experiment
stage <- if (timing) "repair_timing" else experiment
data <- readRDS(file.path(project, "Results/04_observation", stage, paste0(arm_id, ".rds")))
stopifnot(data$arm$arm_id == arm_id, data$tissue$split == "exploration", data$tissue$beta > 0)

task <- paste(arm_id, regime, rate_id, method, sep = "__")
destination <- if (timing) "fork_preflight" else "fork"
fit_dir <- file.path(project, "Results/05_fits", destination, task)
fit <- readRDS(file.path(fit_dir, "run.Rds"))
stopifnot(identical(fit$status, "ok"), fit$method == method, fit$settings$regime == regime,
          fit$settings$dataset_id == arm_id)
map <- readRDS(file.path(fit_dir, paste0("minobs_", process_defaults$minobs), "landscape.Rds"))
map <- map[c("k", "mean")]
map$k <- as.character(map$k)
stopifnot(nrow(map) > 0L, all(is.finite(map$mean)), !anyDuplicated(map$k))

training <- Filter(function(record) record$role == "train", data$records)
cutoff <- tail(training, 1L)[[1L]]
targets <- Filter(function(record) record$role == "target" && record$day > cutoff$day, data$records)
target_names <- vapply(targets, `[[`, character(1), "name")
days <- vapply(targets, `[[`, numeric(1), "day") - cutoff$day
start <- table(cutoff$cells$karyotype)
initial <- wp2_on(start, map$k)
start_share <- sum(initial) / sum(start)
stopifnot(length(days) > 0L, all(days > 0), !anyDuplicated(days), !anyDuplicated(target_names),
          sum(start) == process_defaults$sample_cells, start_share > 0)
initial <- initial / sum(initial)
settings <- bench_settings$forecast_abm
# ProCESS event times are continuous. The pinned ABM returns only whole
# steps, so use the nearest step and keep the original target day for scoring.
grid_days <- round(days / settings$abm_delta_t) * settings$abm_delta_t
stopifnot(all(abs(grid_days - days) <= settings$abm_delta_t / 2 + 1e-10))
output <- file.path(project, "Results/06_forecasts", destination, task)
started <- proc.time()[["elapsed"]]

replicates <- lapply(seq_len(settings$reps), function(seed) {
  replica <- file.path(output, sprintf("rep_%02d.rds", seed))
  if (file.exists(replica)) return(readRDS(replica))
  prediction <- suppressMessages(alfakR::predict_evo(
    map, data$tissue$beta, unique(c(0, grid_days)), initial, prediction_type = "ABM",
    abm_pop_size = settings$abm_pop_size, abm_max_pop = settings$abm_max_pop,
    abm_delta_t = settings$abm_delta_t, abm_culling_survival = settings$abm_culling_survival,
    abm_record_interval = settings$abm_record_interval, abm_seed = seed
  ))
  index <- match(grid_days, prediction$time)
  stopifnot(!anyNA(index))
  keep <- intersect(map$k, names(prediction))
  values <- matrix(0, nrow = length(days), ncol = nrow(map),
                   dimnames = list(target_names, map$k))
  values[, keep] <- as.matrix(prediction[index, keep, drop = FALSE])
  stopifnot(all(is.finite(values)), all(values >= 0))
  rv_save_atomic(values, replica)
  values
})
values <- Reduce(`+`, replicates) / length(replicates)
totals <- rowSums(values)
probabilities <- values / ifelse(totals > 0, totals, NA_real_)
timing_row <- data.frame(task, arm_id, regime, rate_id, method, forecast_beta = data$tissue$beta,
                         fit_beta = fit$settings$pm, start_share, n_targets = length(targets),
                         n_nonempty = sum(totals > 0), replicates = length(replicates),
                         max_grid_offset_days = max(abs(grid_days - days)),
                         seconds = proc.time()[["elapsed"]] - started, peak_mib = rv_peak_mb())
rv_save_atomic(list(probabilities = probabilities, start = start, cutoff_day = cutoff$day,
                    days = stats::setNames(days, target_names),
                    grid_days = stats::setNames(grid_days, target_names), timing = timing_row),
               file.path(output, "forecast.rds"))
write.table(timing_row, file.path(output, "timing.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
print(timing_row)
