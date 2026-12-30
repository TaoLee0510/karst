args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 1L) stop("Usage: Rscript collect_fork_pilot.R PROJECT")
project <- args[[1L]]
source(file.path(Sys.getenv("ROUND_HOME"), "lib/profile.R"))
source(file.path(project, "Code/config/experiment_design.R"))
source(file.path(project, "Code/steps/fork_pilot_data.R"))
tasks <- process_fork_pilot_tasks(project)
forecasts <- tasks[tasks$experiment %in% c("X1", "X2", "X3", "X4"), ]
units <- unique(tasks[c("tissue", "experiment", "condition", "arm_id", "regime")])
key <- with(units, paste(arm_id, regime, sep = "__"))
result <- file.path(project, "Results")
score_dirs <- file.path(result, "07_scores/fork", key)

read_timings <- function(root, ids) {
  rows <- lapply(file.path(root, ids, "timing.tsv"), read.delim)
  stopifnot(all(vapply(rows, nrow, integer(1)) == 1L))
  do.call(rbind, rows)
}
fit_timing <- read_timings(file.path(result, "05_fits/fork"), tasks$task_id)
forecast_timing <- read_timings(file.path(result, "06_forecasts/fork"), forecasts$task_id)
score_timing <- read_timings(file.path(result, "07_scores/fork"), key)
stopifnot(identical(fit_timing$task, tasks$task_id), identical(forecast_timing$task, forecasts$task_id),
          identical(score_timing$arm_id, units$arm_id), identical(score_timing$regime, units$regime),
          isTRUE(all.equal(fit_timing$beta, tasks$fit_beta)),
          isTRUE(all.equal(forecast_timing$fit_beta, forecasts$fit_beta)))
read_scores <- function(name, use) {
  files <- file.path(score_dirs[use], paste0(name, ".tsv"))
  do.call(rbind, lapply(files, read.delim))
}
landscape <- read_scores("landscape", units$experiment %in% c("X1", "X2", "X3"))
null <- read_scores("null", units$condition %in% c("X5_flat", "X7_epigenetic"))
forecast <- read_scores("forecast", units$experiment %in% c("X1", "X2", "X3", "X4"))
profiles <- read_scores("profile", rep(TRUE, nrow(units)))
stopifnot(identical(profiles$arm_id, units$arm_id), identical(profiles$regime, units$regime))
x6_roster <- read.delim(file.path(project, "Results/02_design/pilot.tsv"))
x6_ids <- x6_roster$tissue[x6_roster$experiment == "X6" & x6_roster$split == "exploration"]
x6 <- lapply(x6_ids, function(tissue) {
  d <- readRDS(file.path(result, "04_observation/X6", paste0(tissue, ".rds")))
  stopifnot(d$set == "exploration", d$dataset_id == tissue)
  cbind(arm_id = tissue, regime = "two", rv_profile(d$counts))
})
profiles <- rbind(profiles, do.call(rbind, x6))

pair_geometry <- function(rows, extra_keys, metrics) {
  key <- c("tissue", "regime", "rate_id", "method", extra_keys)
  random <- rows[rows$experiment == "X1", c(key, metrics)]
  geometry <- rows[rows$experiment == "X2", ]
  stopifnot(!anyDuplicated(random[key]))
  random$matched_random <- TRUE
  paired <- merge(geometry, random, by = key, all.x = TRUE, sort = FALSE,
                  suffixes = c("", "_random"))
  stopifnot(nrow(paired) == nrow(geometry))
  paired$matched_random <- !is.na(paired$matched_random)
  for (metric in metrics) {
    paired[[paste0(metric, "_difference")]] <- paired[[metric]] - paired[[paste0(metric, "_random")]]
  }
  paired[c(key, "arm_id", "matched_random", metrics,
           paste0(metrics, "_random"), paste0(metrics, "_difference"))]
}

tables <- list(fit_timings = fit_timing, forecast_timings = forecast_timing, score_timings = score_timing,
               profiles = profiles, qe1 = landscape, qe2 = null, qe3 = forecast,
               qe4_landscape = pair_geometry(landscape, "stratum", c("spearman", "edge_sign_accuracy")),
               qe4_forecast = pair_geometry(forecast, "target", "gain"))
output <- file.path(result, "07_scores/p4_fork")
dir.create(output, recursive = TRUE, showWarnings = FALSE)
for (name in names(tables)) {
  file <- file.path(output, paste0(name, ".tsv"))
  tmp <- paste0(file, ".", Sys.getpid(), ".part")
  write.table(tables[[name]], tmp, sep = "\t", quote = FALSE, row.names = FALSE, na = "")
  stopifnot(file.rename(tmp, file))
  cat(name, nrow(tables[[name]]), "\n")
}
