args <- commandArgs(trailingOnly = TRUE)
if (!(length(args) %in% c(2L, 3L))) {
  stop("Usage: Rscript run_fork_tissue.R PROJECT TISSUE [preflight|timing]")
}
project <- args[[1L]]
tissue_id <- args[[2L]]
run_type <- if (length(args) == 3L) args[[3L]] else "full"
stopifnot(run_type %in% c("full", "preflight", "timing"))
source(file.path(project, "Code/config/experiment_design.R"))
d <- process_defaults
s <- process_schedule
design <- file.path(project, "Results/02_design")
roster <- read.delim(file.path(design, "exploration.tsv"))
t <- roster[roster$tissue == tissue_id & roster$engine == "fork", , drop = FALSE]
stopifnot(nrow(t) == 1L, t$split == "exploration", Sys.getenv("PROCESS_BUILD") == "karyotype")
if (run_type != "full") stopifnot(t$experiment == "X1")
library(ProCESS)
stopifnot(identical(normalizePath(find.package("ProCESS")),
                    normalizePath(file.path(Sys.getenv("PROCESS_LIBRARY"), "ProCESS"))))

arm_table <- read.delim(file.path(design, "exploration_arms.tsv"))
arms <- arm_table[arm_table$tissue == tissue_id, , drop = FALSE]
stopifnot(nrow(arms) == if (t$experiment == "X1") 4L else 1L)
if (run_type == "timing") {
  arms <- arms[arms$geometry == "random", , drop = FALSE]
  stopifnot(nrow(arms) == 1L)
}
stage <- switch(run_type, full = t$experiment, preflight = "preflight", timing = "repair_timing")
simulation_dir <- file.path(project, "Results/03_tissue_simulation", stage, tissue_id)
observation_dir <- file.path(project, "Results/04_observation", stage)
dir.create(simulation_dir, recursive = TRUE, showWarnings = FALSE)
dir.create(observation_dir, recursive = TRUE, showWarnings = FALSE)
timing_path <- file.path(simulation_dir, "timing.tsv")
paths <- file.path(observation_dir, paste0(arms$arm_id, ".rds"))
if (file.exists(timing_path) && all(file.exists(paths))) quit(status = 0L)
started <- proc.time()[["elapsed"]]

diploid <- rep(d$founder_copies, d$chromosomes)
set.seed(t$landscape_seed)
landscape <- switch(t$landscape,
  grf = list(family = 0L, lambda = d$grf_lambda,
             centroids = matrix(runif(d$grf_centres * d$chromosomes,
                                      min = d$grf_coordinate_range[[1L]],
                                      max = d$grf_coordinate_range[[2L]]),
                                nrow = d$grf_centres)),
  additive = {
    optimum <- diploid
    chrom <- sample.int(d$chromosomes, 3L)
    optimum[chrom] <- optimum[chrom] + sample(c(-1L, 1L), 3L, replace = TRUE)
    list(family = 1L, optimum = optimum, weight = rep(1, d$chromosomes), scale = 1)
  },
  flat = list(family = 4L)
)
sim <- TissueSimulation(width = d$width, height = d$height, seed = t$tissue_seed)
sim$border_growth_model <- identical(t$mode, "border")
sim$death_activation_level <- d$death_activation_cells
sim$enable_karyotypes(d$chromosomes, t$beta, NULL, d$max_cn, landscape,
                      d$birth_per_day, d$death_per_day, t$selection)
if (t$experiment == "X7") {
  sim$set_karyotype_epigenetics(s$x7_epigenetic_switch, s$x7_active_multiplier)
}
sim$place_karyotype_cell(diploid, d$width %/% 2L, d$height %/% 2L, "founder",
                         if (t$experiment == "X7") s$x7_founder_state else "")

population <- function(sim) sum(sim$get_karyotype_counts()$counts)
grow_to_size <- function(sim, target) {
  if (population(sim) < target) sim$run_karyotypes_to_size(target, Inf)
  stopifnot(population(sim) == target)
}

take_box <- function(sim, name, cells, center, n) {
  stopifnot(nrow(cells) >= n)
  x <- cells$position_x
  y <- cells$position_y
  radius <- sort.int(pmax(abs(x - center[[1L]]), abs(y - center[[2L]])), partial = n)[[n]]
  lower <- as.integer(pmax(0L, center - radius))
  upper <- as.integer(pmin(c(d$width - 1L, d$height - 1L), center + radius))
  sim$sample_karyotypes(name, lower, upper, n)
}

box_center <- function(cells, direction) {
  xy <- as.matrix(cells[, c("position_x", "position_y")])
  centre <- as.integer(round(colMeans(xy)))
  if (direction == 0L) return(centre)
  axis <- if (direction <= 2L) 1L else 2L
  outward <- if (direction %in% c(1L, 3L)) 1 else -1
  project <- outward * xy[, axis]
  candidates <- which(project >= quantile(project, 0.9, names = FALSE))
  score <- abs(xy[candidates, 3L - axis] - centre[[3L - axis]]) -
    project[candidates] / (2 * max(d$width, d$height))
  as.integer(xy[candidates[which.min(score)], ])
}

set.seed(t$observation_seed)
edge <- sample.int(4L, 1L)
biopsy <- function(sim, name, geometry) {
  if (geometry == "random") return(sim$sample_karyotypes(name, NULL, NULL, d$sample_cells))
  if (geometry == "central" || geometry == "peripheral") {
    cells <- sim$get_cells()
    centre <- box_center(cells, if (geometry == "central") 0L else edge)
    return(take_box(sim, name, cells, centre, d$sample_cells))
  }
  stopifnot(geometry == "four_compass", d$sample_cells %% 4L == 0L)
  centres <- lapply(seq_len(4L), function(direction) box_center(sim$get_cells(), direction))
  do.call(rbind, lapply(seq_len(4L), function(direction) {
    cells <- sim$get_cells()
    take_box(sim, paste0(name, "_", direction), cells, centres[[direction]], d$sample_cells %/% 4L)
  }))
}

record <- function(sim, name, role, geometry = "random", biopsy_now = TRUE) {
  truth <- sim$get_karyotype_counts()
  counts <- sum(truth$counts)
  interval <- sim$get_species_event_counts(TRUE)
  sampled <- if (biopsy_now && counts > 0L) {
    if (counts < d$sample_cells && role == "target") {
      sim$sample_karyotypes(name, NULL, NULL, as.integer(counts))
    } else {
      sample <- biopsy(sim, name, geometry)
      stopifnot(nrow(sample) == d$sample_cells, !anyDuplicated(sample$cell_id))
      sample
    }
  }
  if (!is.null(sampled)) sampled$karyotype <- gsub(",", ".", sampled$karyotype, fixed = TRUE)
  list(name = name, role = role, day = sim$get_clock(), population = counts,
       cells = sampled, truth = truth, event_counts = interval)
}

sample_sizes <- function(sim, sizes, geometry = "random", role = "train", prefix = "N") {
  lapply(sizes, function(target) {
    grow_to_size(sim, target)
    record(sim, paste0(prefix, target), role, geometry, biopsy_now = role == "train")
  })
}

growth_targets <- function(sim) {
  result <- sample_sizes(sim, s$target_sizes, role = "target")
  if (t$mode == "homogeneous") {
    grow_to_size(sim, s$homogeneous_saturation_cells)
    saturated <- sim$get_clock()
    message("Reached ", s$homogeneous_saturation_cells, " cells at day ", saturated)
    result <- c(result, lapply(s$homogeneous_after_saturation_days, function(day) {
      sim$run_up_to_time(saturated + day, TRUE)
      message("Reached post-saturation day ", day, " at day ", sim$get_clock(),
              " (", round(proc.time()[["elapsed"]] - started, 3L), " wall seconds)")
      record(sim, paste0("sat_day", day), "target", biopsy_now = FALSE)
    }))
  }
  result
}

mutate_driver <- function(sim, parent_driver, new_driver, multiplier, event_seed) {
  sim$add_karyotype_driver(new_driver, multiplier)
  cells <- sim$get_cells()
  valid <- which(startsWith(as.character(cells$mutant), paste0(parent_driver, "|")))
  if (!length(valid)) stop("No cell from driver ", parent_driver, " at the introduction trigger")
  set.seed(event_seed)
  cell <- cells[valid[sample.int(length(valid), 1L)], , drop = FALSE]
  sim$mutate_progeny(as.integer(cell$position_x), as.integer(cell$position_y), new_driver)
}

save_arm <- function(index, records, intervention = NULL) {
  arm <- arms[index, ]
  object <- list(tissue = t, arm = arm, landscape = landscape,
                 intervention = intervention, records = records)
  tmp <- paste0(paths[[index]], ".", Sys.getpid(), ".part")
  saveRDS(object, tmp)
  stopifnot(file.rename(tmp, paths[[index]]))
}

if (t$experiment == "X1") {
  grow_to_size(sim, s$planned_samples[[1L]])
  checkpoint <- file.path(simulation_dir, "first_observation_checkpoint")
  if (!file.exists(checkpoint)) sim$checkpoint_karyotypes(checkpoint)
  for (index in seq_len(nrow(arms))) {
    branch <- recover_simulation(checkpoint)
    geometry <- arms$geometry[[index]]
    sizes <- if (run_type == "preflight") head(s$planned_samples, 2L) else s$planned_samples
    records <- sample_sizes(branch, sizes, geometry)
    if (run_type != "preflight") records <- c(records, growth_targets(branch))
    save_arm(index, records)
    message(arms$arm_id[[index]], " complete")
  }
} else if (t$experiment == "X3") {
  grow_to_size(sim, s$x3_resection_at)
  first <- record(sim, "resection", "train", biopsy_now = FALSE)
  if (t$arm == "marginal") {
    cells <- sim$get_cells()
    by_x <- tabulate(cells$position_x + 1L, nbins = d$width)
    residue <- cumsum(by_x)
    threshold <- which.min(abs(residue - first$population * s$x3_residue))
    removed <- sim$sample_karyotypes("resection", c(threshold, 0L),
                                    c(d$width - 1L, d$height - 1L), NULL)
  } else {
    n_remove <- as.integer(round(first$population * (1 - s$x3_residue)))
    removed <- sim$sample_karyotypes("resection", NULL, NULL, n_remove)
  }
  stopifnot(nrow(removed) >= d$sample_cells, population(sim) > 0)
  set.seed(t$observation_seed)
  first$cells <- removed[sample.int(nrow(removed), d$sample_cells), , drop = FALSE]
  first$cells$karyotype <- gsub(",", ".", first$cells$karyotype, fixed = TRUE)
  intervention <- list(removed = nrow(removed), residue = population(sim),
                       day = first$day, type = t$arm)
  rm(removed)
  records <- c(list(first),
    sample_sizes(sim, s$x3_recurrence[[1L]], prefix = "R"),
    sample_sizes(sim, s$x3_recurrence[[2L]], role = "target", prefix = "R"),
    growth_targets(sim)
  )
  save_arm(1L, records, intervention)
} else if (t$experiment == "X4") {
  sizes <- if (t$arm == "early") s$x4_early_before_switch else s$planned_samples
  records <- sample_sizes(sim, sizes)
  set.seed(t$intervention_seed)
  resistance <- sample.int(d$chromosomes, 2L, replace = FALSE)
  overlay <- list(death_multiplier = s$x4_death_multiplier,
                  resistant_gain = resistance[[1L]], resistant_loss = resistance[[2L]])
  sim$switch_landscape(overlay)
  onset <- sim$get_clock()
  for (index in seq_along(s$x4_after_switch_days)) {
    day <- s$x4_after_switch_days[[index]]
    if (population(sim) > 0) sim$run_up_to_time(onset + day, TRUE)
    role <- if (t$arm == "early" && index == 1L) "train" else "target"
    records[[length(records) + 1L]] <-
      record(sim, paste0("post_day", day), role, biopsy_now = role == "train")
  }
  save_arm(1L, records, c(overlay, list(day = onset, type = t$arm)))
} else {
  if (t$experiment == "X5") {
    for (index in seq_along(s$x5_driver_at)) {
      grow_to_size(sim, s$x5_driver_at[[index]])
      mutate_driver(sim, c("founder", "D1")[[index]], paste0("D", index),
                    s$x5_driver_multiplier[[index]], t$intervention_seed + index)
    }
  }
  records <- c(sample_sizes(sim, s$planned_samples), growth_targets(sim))
  save_arm(1L, records)
}
peak <- grep("^VmHWM:", readLines("/proc/self/status"), value = TRUE)
timing <- data.frame(tissue = tissue_id, experiment = t$experiment, mode = t$mode, arms = nrow(arms),
                     seconds = proc.time()[["elapsed"]] - started,
                     peak_mib = as.numeric(gsub("[^0-9]", "", peak)) / 1024,
                     build = basename(Sys.getenv("PROCESS_LIBRARY")))
write.table(timing, timing_path, row.names = FALSE, quote = FALSE, sep = "\t")
print(timing)
