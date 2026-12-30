process_fork_pilot_data <- function(project, arm_id, timing = FALSE) {
  arms <- read.delim(file.path(project, "Results/02_design/pilot_arms.tsv"))
  arm <- arms[arms$arm_id == arm_id & arms$split == "exploration" & arms$experiment != "X6", ]
  stopifnot(nrow(arm) == 1L)
  experiment <- if (arm$experiment == "X2") "X1" else arm$experiment
  stage <- if (timing) "repair_timing" else experiment
  data <- readRDS(file.path(project, "Results/04_observation", stage, paste0(arm_id, ".rds")))
  stopifnot(data$tissue$tissue == arm$tissue, data$tissue$split == "exploration",
            data$arm$arm_id == arm_id)
  data
}

process_fork_training_counts <- function(data, regime) {
  training <- Filter(function(record) record$role == "train", data$records)
  if (length(training) == 2L) {
    stopifnot(regime == "two")
  } else {
    observation_names <- vapply(training, `[[`, character(1), "name")
    selected <- match(paste0("N", process_schedule$fit_sizes[[regime]]), observation_names)
    stopifnot(!anyNA(selected))
    training <- training[selected]
  }
  days <- vapply(training, `[[`, numeric(1), "day")
  days <- days - days[[1L]]
  stopifnot(length(days) == length(process_schedule$fit_sizes[[regime]]),
            all(is.finite(days)), all(diff(days) > 0))
  samples <- lapply(training, function(record) record$cells$karyotype)
  stopifnot(all(lengths(samples) == process_defaults$sample_cells))
  labels <- sort(unique(unlist(samples, use.names = FALSE)))
  counts <- vapply(samples, function(sample) tabulate(match(sample, labels), length(labels)),
                   integer(length(labels)))
  counts <- matrix(counts, nrow = length(labels),
                   dimnames = list(labels, format(days, digits = 15L, scientific = FALSE, trim = TRUE)))
  stopifnot(all(colSums(counts) == process_defaults$sample_cells))
  counts
}

process_fork_pilot_tasks <- function(project) {
  design <- file.path(project, "Results/02_design")
  arms <- read.delim(file.path(design, "pilot_arms.tsv"))
  arms <- arms[arms$experiment != "X6" & arms$split == "exploration", ]
  rates <- read.delim(file.path(design, "fit_rates.tsv"))
  tasks <- lapply(seq_len(nrow(arms)), function(i) {
    arm <- arms[i, ]
    special <- arm$experiment == "X3" || arm$condition == "X4_early"
    regimes <- if (special) "two" else names(process_schedule$fit_sizes)
    tasks <- expand.grid(regime = regimes, rate_id = c("generating", "fixed_sensitivity"),
                         method = c("karst", "karst_pairwise", "karst_state_space",
                                    "alfak_dev", "alfak_main"), stringsAsFactors = FALSE)
    tasks <- tasks[!(tasks$regime == "two" &
                       tasks$method %in% c("karst_pairwise", "karst_state_space")), ]
    rate <- rates[rates$condition == arm$condition, ]
    stopifnot(nrow(rate) == 2L, setequal(tasks$rate_id, rate$rate_id))
    tasks$fit_beta <- rate$fit_beta[match(tasks$rate_id, rate$rate_id)]
    cbind(arm[rep(1L, nrow(tasks)), c("tissue", "experiment", "condition", "arm_id")], tasks)
  })
  tasks <- do.call(rbind, tasks)
  tasks$task_id <- with(tasks, paste(arm_id, regime, rate_id, method, sep = "__"))
  stopifnot(nrow(arms) == 78L, !anyDuplicated(tasks$task_id))
  rownames(tasks) <- NULL
  tasks
}
