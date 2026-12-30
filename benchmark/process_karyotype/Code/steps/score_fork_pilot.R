args <- commandArgs(trailingOnly = TRUE)
if (!length(args) %in% c(3L, 4L)) {
  stop("Usage: Rscript score_fork_pilot.R PROJECT ARM REGIME [timing]")
}
project <- args[[1L]]
arm_id <- args[[2L]]
regime <- match.arg(args[[3L]], c("two", "three", "four"))
timing <- length(args) == 4L
if (timing) stopifnot(args[[4L]] == "timing")

round_home <- Sys.getenv("ROUND_HOME")
source(file.path(round_home, "lib/methods.R"))
source(file.path(round_home, "lib/scoring.R"))
source(file.path(round_home, "lib/profile.R"))
source(file.path(round_home, "sim/landscape/landscape.R"))
source(file.path(round_home, "wp2_realdata/wp2_lib.R"))
source(file.path(project, "Code/config/experiment_design.R"))
source(file.path(project, "Code/steps/fork_pilot_data.R"))
source(file.path(project, "Code/steps/fork_pilot_truth.R"))

started <- proc.time()[["elapsed"]]
data <- process_fork_pilot_data(project, arm_id, timing)
counts <- process_fork_training_counts(data, regime)
seed <- data$tissue$observation_seed
stt <- rv_stt_env()
nodes <- stt$stt_scoring_nodes(counts, min_cn = 1L, max_cn = process_defaults$max_cn,
                               d1_cap = process_defaults$score_neighbor_limit,
                               d2_cap = process_defaults$score_neighbor_limit, seed = seed)
rates <- process_intrinsic_rates(data, nodes, stt)
realized <- process_realized_rates(data$records)
tasks <- process_fork_pilot_tasks(project)
tasks <- tasks[tasks$arm_id == arm_id & tasks$regime == regime, ]
if (timing) tasks <- tasks[tasks$rate_id == "generating" & tasks$method == "karst", ]
stopifnot(nrow(tasks) == if (timing) 1L else if (regime == "two") 6L else 10L)
destination <- if (timing) "fork_preflight" else "fork"
out <- file.path(project, "Results/07_scores", destination, paste(arm_id, regime, sep = "__"))
dir.create(out, recursive = TRUE, showWarnings = FALSE)

fit_dirs <- file.path(project, "Results/05_fits", destination, tasks$task_id)
fore_dirs <- file.path(project, "Results/06_forecasts", destination, tasks$task_id)
evaluate_landscape <- data$arm$experiment %in% c("X1", "X2", "X3")
evaluate_null <- data$arm$condition %in% c("X5_flat", "X7_epigenetic")
evaluate_forecast <- data$arm$experiment %in% c("X1", "X2", "X3", "X4")

fits <- lapply(seq_len(nrow(tasks)), function(i) {
  fit <- readRDS(file.path(fit_dirs[[i]], "run.Rds"))
  stopifnot(identical(fit$status, "ok"), fit$method == tasks$method[[i]],
            fit$settings$regime == regime, fit$settings$dataset_id == arm_id,
            isTRUE(all.equal(fit$settings$pm, tasks$fit_beta[[i]])))
  fit
})
tables <- list(profile = cbind(arm_id = arm_id, regime = regime, rv_profile(counts, seed = seed)))

if (evaluate_landscape) {
  tables$landscape <- do.call(rbind, lapply(seq_along(fits), function(i) {
    prediction <- readRDS(file.path(fit_dirs[[i]], "predictions.rds"))
    prediction$fitness_sd <- prediction$sd
    scored <- stt$stt_score_predictions(nodes, rates$net, prediction)
    cbind(tasks[i, ], reference_available = scored$reference_available, scored$metrics)
  }))
}
if (evaluate_null) {
  tables$null <- do.call(rbind, lapply(seq_along(fits), function(i) {
    directory <- file.path(fit_dirs[[i]], paste0("minobs_", process_defaults$minobs))
    map <- readRDS(file.path(directory, "landscape.Rds"))
    draws <- as.matrix(readRDS(file.path(directory, "landscape_posterior_samples.Rds")))
    cbind(tasks[i, ], process_null_edges(stt, nodes, map, draws))
  }))
}
if (evaluate_forecast) {
  forecasts <- lapply(fore_dirs, function(directory) readRDS(file.path(directory, "forecast.rds")))
  reference <- forecasts[[1L]]
  targets <- names(reference$days)
  stopifnot(length(targets) > 0L, !anyDuplicated(targets))
  for (forecast in forecasts) {
    stopifnot(identical(forecast$days, reference$days),
              identical(forecast$grid_days, reference$grid_days),
              identical(forecast$start, reference$start),
              identical(rownames(forecast$probabilities), targets))
  }
  all_records <- stats::setNames(data$records, vapply(data$records, `[[`, character(1), "name"))
  actual <- lapply(all_records[targets], function(record) {
    sums <- rowsum(record$truth$counts, chartr(",", ".", record$truth$karyotype))
    stats::setNames(as.numeric(sums), rownames(sums))
  })
  support <- sort(unique(c(nodes$karyotype, names(reference$start),
                           unlist(lapply(actual, names), use.names = FALSE),
                           unlist(lapply(forecasts, function(f) colnames(f$probabilities)),
                                  use.names = FALSE))))
  persistence <- wp2_on(reference$start, support)
  truth <- lapply(actual, wp2_on, ks = support)
  baseline <- vapply(truth, function(y) wp2_loglik(y, persistence, 0.01), numeric(1))
  tables$forecast <- do.call(rbind, lapply(seq_along(forecasts), function(i) {
    forecast <- forecasts[[i]]
    stopifnot(identical(forecast$timing$task, tasks$task_id[[i]]))
    score <- vapply(targets, function(target) {
      prediction <- forecast$probabilities[target, ]
      wp2_loglik(truth[[target]], wp2_on(prediction, support), 0.01)
    }, numeric(1))
    cbind(tasks[i, ], data.frame(target = targets, elapsed_day = unname(reference$days),
                                prediction_day = unname(reference$grid_days),
                                actual_cells = unname(vapply(truth, sum, numeric(1))),
                                support_size = length(support),
                                starting_share = forecast$timing$start_share,
                                prediction = unname(score), persistence = unname(baseline),
                                gain = unname(score - baseline)))
  }))
}

rv_save_atomic(list(intrinsic = rates, realized = realized), file.path(out, "truth.rds"))
tables$timing <- data.frame(arm_id, regime, n_fits = nrow(tasks),
                             seconds = proc.time()[["elapsed"]] - started, peak_mib = rv_peak_mb())
for (name in names(tables)) {
  file <- file.path(out, paste0(name, ".tsv"))
  tmp <- paste0(file, ".", Sys.getpid(), ".part")
  write.table(tables[[name]], tmp, sep = "\t", quote = FALSE, row.names = FALSE, na = "")
  stopifnot(file.rename(tmp, file))
}
print(tables$timing)
