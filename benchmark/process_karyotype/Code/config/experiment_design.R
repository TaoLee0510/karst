process_defaults <- list(
  width = 1000L, height = 1000L, chromosomes = 22L, founder_copies = 2L, max_cn = 8L,
  birth_per_day = 0.3, death_per_day = 0.1, death_activation_cells = 100L,
  selection = 0.1, sample_cells = 1000L, grf_lambda = 0.8, grf_centres = 100L,
  grf_coordinate_range = c(0, 8), first_seed = 950000L,
  replications_per_split = 15L, pilot_per_condition = 2L, minobs = 10L,
  beta_sensitivity = 5e-5, alfak_bootstraps = 45L,
  fit_n0 = 50000L, fit_nb = 2000000L, score_neighbor_limit = 2000L
)

process_x6_fit <- list(baseline = 5e-5,
                       multipliers = c(0.25, 0.5, 1, 2, 4, 8, 16, 32, 64))

process_builds <- data.frame(
  component = c("CLONES-karyotype", "ProCESS-karyotype", "X6_ProCESS",
                "Karst", "alfak-dev", "alfak-main"),
  revision = c("e0d55f08c3c47e1cfa988ef40fa95819c2a0c6f1",
               "4f65b20530233fe21e2574369ecf5df5f301d48e",
               "ec8cd8c9deff27fcc241369a212aeebb5a690990+whole-fragment-deletion",
               "50e5889", "f93b2d2", "4ad82b0"),
  path = c("Data/software/fork/p2-pinned/CLONES-karyotype.tar.gz",
           "env/lib/process-karyotype-builds/p2-event-tree",
           "env/lib/process-deletion-fix",
           "../rc_1.1.4/Code/env/lib/karst_50e5889",
           "PANcanKFLs Apptainer image",
           "../review_2026_12/env/lib/alfak_main_4ad82b0"),
  sha256 = c(NA, "e8dc52ba09ff27b8fcf26a988f1224ee691844d10ceefec6d4ff1b28ef3217b0",
             "f1860559a0b670b3d2e7fbf4d091f1b5086d5daaf6a53f06a470e276f73b29e1",
             NA, NA, NA),
  stringsAsFactors = FALSE
)

process_conditions <- function() {
  condition <- function(id, experiment, arm, mode = "border", landscape = "grf",
                        beta = 1e-3, selection = 0.1, engine = "fork",
                        cna_target = NA_real_, cna_rate = NA_real_) {
    data.frame(condition = id, experiment, arm, mode, landscape, beta, selection, engine,
               cna_target, cna_rate, stringsAsFactors = FALSE)
  }
  grid <- expand.grid(beta = c(1e-4, 1e-3), mode = c("border", "homogeneous"),
                      landscape = c("grf", "additive"), stringsAsFactors = FALSE)
  replicates <- lapply(seq_len(nrow(grid)), function(index) {
    row <- grid[index, ]
    label <- paste(row$landscape, row$mode, if (row$beta == 1e-4) "b1e-4" else "b1e-3", sep = "_")
    condition(paste0("X1_", label), "X1", "random", row$mode, row$landscape, row$beta)
  })
  do.call(rbind, c(replicates, list(
    condition("X3_marginal", "X3", "marginal"),
    condition("X3_scattered", "X3", "scattered"),
    condition("X4_early", "X4", "early"),
    condition("X4_late", "X4", "late"),
    condition("X5_flat", "X5", "flat", landscape = "flat", selection = 0),
    condition("X5_weak_grf", "X5", "weak_grf", selection = 0.05),
    condition("X6_low", "X6", "low", landscape = "flat", selection = 0, beta = NA_real_,
              engine = "deletion-fix", cna_target = 0.5, cna_rate = 4.42336446448311e-13),
    condition("X6_high", "X6", "high", landscape = "flat", selection = 0, beta = NA_real_,
              engine = "deletion-fix", cna_target = 2, cna_rate = 1.74076957710399e-12),
    condition("X7_epigenetic", "X7", "epigenetic", landscape = "flat", selection = 0)
  )))
}

process_schedule <- list(
  planned_samples = c(50000L, 100000L, 200000L, 300000L),
  fit_sizes = list(two = c(100000L, 300000L), three = c(100000L, 200000L, 300000L),
                   four = c(50000L, 100000L, 200000L, 300000L)),
  target_sizes = c(500000L, 800000L), homogeneous_saturation_cells = 900000L,
  homogeneous_after_saturation_days = c(30, 90),
  x2_geometries = c("random", "central", "peripheral", "four_compass"),
  x3_resection_at = 500000L, x3_residue = 0.01, x3_recurrence = c(100000L, 300000L),
  x4_early_before_switch = 100000L, x4_late_before_switch = 300000L,
  x4_after_switch_days = c(15, 45), x4_death_multiplier = 4,
  x5_driver_at = c(10000L, 50000L), x5_driver_multiplier = cumprod(c(1.5, 1.3)),
  x6_observed_sizes = c(100000L, 300000L),
  x7_epigenetic_switch = 0.01, x7_active_multiplier = 1.3, x7_founder_state = "-"
)

process_tissues <- function(conditions = process_conditions()) {
  n_per <- 2L * process_defaults$replications_per_split
  tissue <- conditions[rep(seq_len(nrow(conditions)), each = n_per), , drop = FALSE]
  index <- rep(seq_len(n_per), times = nrow(conditions))
  tissue$tissue <- paste0(tissue$condition, "_", sprintf("%02d", index))
  tissue$split <- ifelse(index <= process_defaults$replications_per_split, "exploration", "sealed")
  tissue$replicate <- ifelse(tissue$split == "exploration", index,
                             index - process_defaults$replications_per_split)
  tissue$tissue_seed <- process_defaults$first_seed - 1L + seq_len(nrow(tissue))
  tissue$landscape_seed <- tissue$tissue_seed + 10000L
  tissue$intervention_seed <- tissue$tissue_seed + 20000L
  tissue$observation_seed <- tissue$tissue_seed + 30000L
  tissue$passenger_seed <- tissue$tissue_seed + 40000L
  tissue[, c("tissue", "condition", "experiment", "split", "replicate",
              "tissue_seed", "landscape_seed", "intervention_seed",
              "observation_seed", "passenger_seed", "arm", "mode",
              "landscape", "beta", "selection", "engine", "cna_target", "cna_rate")]
}

process_observation_arms <- function(tissues) {
  arms <- lapply(seq_len(nrow(tissues)), function(index) {
    tissue <- tissues[index, ]
    geometry <- if (tissue$experiment == "X1") process_schedule$x2_geometries else tissue$arm
    data.frame(tissue = tissue$tissue, condition = tissue$condition,
               experiment = ifelse(tissue$experiment == "X1" & geometry != "random",
                                   "X2", tissue$experiment),
               split = tissue$split, geometry,
               arm_id = paste(tissue$tissue, geometry, sep = "__"), stringsAsFactors = FALSE)
  })
  do.call(rbind, arms)
}

process_fit_rates <- function(conditions) {
  rates <- lapply(seq_len(nrow(conditions)), function(index) {
    condition <- conditions[index, ]
    if (condition$experiment == "X6") {
      multiplier <- process_x6_fit$multipliers
      rate <- process_x6_fit$baseline * multiplier
      label <- gsub(".", "p", sprintf("%g", multiplier), fixed = TRUE)
      return(data.frame(condition = condition$condition, experiment = condition$experiment,
                        rate_id = paste0("x", label), fit_beta = rate,
                        baseline_beta = process_x6_fit$baseline, multiplier,
                        role = ifelse(multiplier == 1, "reference", "sensitivity")))
    }
    data.frame(condition = condition$condition, experiment = condition$experiment,
               rate_id = c("generating", "fixed_sensitivity"),
               fit_beta = c(condition$beta, process_defaults$beta_sensitivity),
               baseline_beta = condition$beta,
               multiplier = c(1, process_defaults$beta_sensitivity / condition$beta),
               role = c("primary", "sensitivity"))
  })
  do.call(rbind, rates)
}

process_x6_fit_tasks <- function(tissues, rates) {
  x6 <- tissues[tissues$experiment == "X6", c("condition", "tissue", "split", "replicate")]
  rates <- rates[rates$experiment == "X6", c("condition", "rate_id", "fit_beta",
                                             "baseline_beta", "multiplier", "role")]
  tasks <- merge(x6, rates, by = "condition")
  methods <- c("karst", "alfak_dev", "alfak_main")
  tasks <- tasks[rep(seq_len(nrow(tasks)), each = length(methods)), , drop = FALSE]
  tasks$method <- rep(methods, times = nrow(tasks) / length(methods))
  tasks <- tasks[order(tasks$tissue, tasks$multiplier, tasks$method), , drop = FALSE]
  tasks$task_id <- paste(tasks$tissue, tasks$rate_id, tasks$method, sep = "__")
  rownames(tasks) <- NULL
  tasks
}
