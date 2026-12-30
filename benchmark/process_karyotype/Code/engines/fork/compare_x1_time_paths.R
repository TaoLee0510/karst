args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 2L) stop("Usage: Rscript compare_x1_time_paths.R PROJECT TISSUE")
project <- args[[1L]]
id <- args[[2L]]
source(file.path(project, "Code/config/experiment_design.R"))
pilot <- read.delim(file.path(project, "Results/02_design/pilot.tsv"))
stopifnot(sum(pilot$tissue == id & pilot$experiment == "X1" & pilot$mode == "homogeneous" &
              pilot$split == "exploration") == 1L, Sys.getenv("PROCESS_BUILD") == "karyotype")
library(ProCESS)
stopifnot(identical(normalizePath(find.package("ProCESS")),
                    normalizePath(file.path(Sys.getenv("PROCESS_LIBRARY"), "ProCESS"))))

simulation_dir <- file.path(project, "Results/03_tissue_simulation/X1", id)
trace_dir <- file.path(simulation_dir, "diagnostics", Sys.getenv("NATIVE_JOB_ID", "manual"))
dir.create(trace_dir, recursive = TRUE, showWarnings = FALSE)
baseline <- recover_simulation(file.path(simulation_dir, "first_observation_checkpoint"))
population <- function(sim) sum(sim$get_karyotype_counts()$counts)
s <- process_schedule
d <- process_defaults
stopifnot(!baseline$border_growth_model, population(baseline) == s$planned_samples[[1L]])
for (size in s$planned_samples) {
  if (population(baseline) < size) baseline$run_karyotypes_to_size(size, Inf)
  stopifnot(population(baseline) == size)
  invisible(baseline$get_species_event_counts(TRUE))
  sample <- baseline$sample_karyotypes(paste0("N", size), NULL, NULL, d$sample_cells)
  stopifnot(nrow(sample) == d$sample_cells)
}
for (size in s$target_sizes) {
  baseline$run_karyotypes_to_size(size, Inf)
  stopifnot(population(baseline) == size)
  invisible(baseline$get_species_event_counts(TRUE))
}
baseline$run_karyotypes_to_size(s$homogeneous_saturation_cells, Inf)
stopifnot(population(baseline) == s$homogeneous_saturation_cells)

# Keep both stopping rules active and check that elapsed biological time is
# the branch that actually stops execution in every diagnostic call.
guard_size <- d$width * d$height - 1L
advance_without_indicator <- function(sim, target_day) {
  sim$run_karyotypes_to_size(guard_size, target_day)
  stopifnot(sim$get_clock() >= target_day, population(sim) < guard_size)
}
advance_without_indicator(baseline, baseline$get_clock() + 5)
message("Prepared the dense checkpoint at ", population(baseline), " cells")
dense <- file.path(trace_dir, "dense_checkpoint")
baseline$checkpoint_karyotypes(dense)
rm(baseline)
invisible(gc())

run <- function(path) {
  sim <- recover_simulation(dense)
  start_day <- sim$get_clock()
  target_day <- start_day + 0.25
  start_cells <- population(sim)
  started <- proc.time()[["elapsed"]]
  if (path == "run_up_to_time_quiet") {
    sim$run_up_to_time(target_day, TRUE)
  } else {
    advance_without_indicator(sim, target_day)
  }
  seconds <- proc.time()[["elapsed"]] - started
  stopifnot(sim$get_clock() >= target_day)
  counts <- sim$get_karyotype_counts()
  events <- sim$get_species_event_counts(FALSE)
  list(summary = data.frame(path, start_day, target_day, end_day = sim$get_clock(),
                            start_cells, end_cells = sum(counts$counts),
                            registered_species = nrow(events), seconds),
       counts = counts, events = events, cells = sim$get_cells())
}
quiet <- run("run_up_to_time_quiet")
no_indicator <- run("size_with_time_limit")
stopifnot(quiet$summary$end_day == no_indicator$summary$end_day,
          identical(quiet$counts, no_indicator$counts),
          identical(quiet$events, no_indicator$events),
          identical(quiet$cells, no_indicator$cells))
results <- rbind(quiet$summary, no_indicator$summary)
results$verified_cell_rows <- nrow(quiet$cells)
results$verified_species_event_rows <- nrow(quiet$events)
out <- file.path(trace_dir, "time_path_comparison.tsv")
write.table(results, out, sep = "\t", quote = FALSE, row.names = FALSE)
print(results)
