args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 2L) stop("Usage: Rscript trace_x1_growth.R PROJECT TISSUE")
project <- args[[1L]]
id <- args[[2L]]
source(file.path(project, "Code/config/experiment_design.R"))
roster <- read.delim(file.path(project, "Results/02_design/pilot.tsv"))
tissue <- roster[roster$tissue == id & roster$experiment == "X1" &
                   roster$mode == "homogeneous" & roster$split == "exploration", ]
stopifnot(nrow(tissue) == 1L, Sys.getenv("PROCESS_BUILD") == "karyotype")
library(ProCESS)
stopifnot(identical(normalizePath(find.package("ProCESS")),
                    normalizePath(file.path(Sys.getenv("PROCESS_LIBRARY"), "ProCESS"))))

simulation_dir <- file.path(project, "Results/03_tissue_simulation/X1", id)
checkpoint <- file.path(simulation_dir, "first_observation_checkpoint")
trace_dir <- file.path(simulation_dir, "diagnostics", Sys.getenv("NATIVE_JOB_ID", "manual"))
dir.create(trace_dir, recursive = TRUE, showWarnings = FALSE)
trace <- file.path(trace_dir, "growth_trace.tsv")
stopifnot(!file.exists(trace))
sim <- recover_simulation(checkpoint)
stopifnot(identical(sim$border_growth_model, FALSE))
schedule <- process_schedule
started <- proc.time()[["elapsed"]]
elapsed <- function() proc.time()[["elapsed"]] - started
live <- function() sum(sim$get_karyotype_counts()$counts)

log_stage <- function(stage, target, state) {
  counts <- sim$get_karyotype_counts()
  events <- sim$get_species_event_counts(FALSE)
  row <- data.frame(tissue = id, stage, target, state, day = sim$get_clock(),
                    cells = sum(counts$counts), active_species = nrow(counts),
                    registered_species = nrow(events), divisions = sum(events$divisions),
                    deaths = sum(events$deaths), wall_seconds = elapsed())
  exists <- file.exists(trace)
  write.table(row, trace, sep = "\t", quote = FALSE, row.names = FALSE,
              col.names = !exists, append = exists)
  cat(stage, target, state, "day", round(row$day, 4L), "cells", row$cells,
      "active", row$active_species, "wall_s", round(row$wall_seconds, 3L), "\n")
  flush.console()
}

check_wall_budget <- function(stage, target) {
  if (elapsed() < 45 * 60) return(invisible())
  log_stage(stage, target, "trace_wall_budget")
  quit(status = 0L)
}

advance_to_size <- function(stage, size) {
  log_stage(stage, size, "start")
  while (live() < size) {
    check_wall_budget(stage, size)
    interval <- if (size >= 800000L) 1 else 5
    sim$run_karyotypes_to_size(size, sim$get_clock() + interval)
    if (live() < size) log_stage(stage, size, "progress")
  }
  stopifnot(live() == size)
  log_stage(stage, size, "reached")
}

stopifnot(live() == schedule$planned_samples[[1L]])
for (size in schedule$planned_samples) {
  advance_to_size("training_size", size)
  invisible(sim$get_species_event_counts(TRUE))
  biopsy <- sim$sample_karyotypes(paste0("N", size), NULL, NULL, process_defaults$sample_cells)
  stopifnot(nrow(biopsy) == process_defaults$sample_cells, !anyDuplicated(biopsy$cell_id),
            live() == size - process_defaults$sample_cells)
  log_stage("biopsy", size, "complete")
}
for (size in schedule$target_sizes) {
  advance_to_size("forecast_size", size)
  invisible(sim$get_species_event_counts(TRUE))
}
advance_to_size("saturation_size", schedule$homogeneous_saturation_cells)
saturated <- sim$get_clock()
for (delta in schedule$homogeneous_after_saturation_days) {
  log_stage("post_saturation_days", delta, "start")
  target_day <- saturated + delta
  while (sim$get_clock() < target_day) {
    check_wall_budget("post_saturation_days", delta)
    sim$run_up_to_time(min(target_day, sim$get_clock() + 0.5), TRUE)
    if (sim$get_clock() < target_day) log_stage("post_saturation_days", delta, "progress")
  }
  log_stage("post_saturation_days", delta, "reached")
  invisible(sim$get_species_event_counts(TRUE))
}
