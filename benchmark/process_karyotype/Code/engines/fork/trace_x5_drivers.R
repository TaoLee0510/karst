args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 1L) stop("Usage: Rscript trace_x5_drivers.R PROJECT")
project <- args[[1L]]
source(file.path(project, "Code/config/experiment_design.R"))
d <- process_defaults
s <- process_schedule
roster <- read.delim(file.path(project, "Results/02_design/pilot.tsv"))
roster <- roster[roster$experiment == "X5" & roster$split == "exploration", ]
stopifnot(nrow(roster) == 4L, Sys.getenv("PROCESS_BUILD") == "karyotype")
library(ProCESS)
stopifnot(identical(normalizePath(find.package("ProCESS")),
                    normalizePath(file.path(Sys.getenv("PROCESS_LIBRARY"), "ProCESS"))))

trace_tissue <- function(tissue) {
  set.seed(tissue$landscape_seed)
  landscape <- if (tissue$landscape == "flat") list(family = 4L) else {
    list(family = 0L, lambda = d$grf_lambda,
         centroids = matrix(runif(d$grf_centres * d$chromosomes,
                                  min = d$grf_coordinate_range[[1L]],
                                  max = d$grf_coordinate_range[[2L]]), nrow = d$grf_centres))
  }
  sim <- TissueSimulation(width = d$width, height = d$height, seed = tissue$tissue_seed)
  sim$border_growth_model <- TRUE
  sim$death_activation_level <- d$death_activation_cells
  sim$enable_karyotypes(d$chromosomes, tissue$beta, NULL, d$max_cn, landscape,
                       d$birth_per_day, d$death_per_day, tissue$selection)
  sim$place_karyotype_cell(rep(d$founder_copies, d$chromosomes), d$width %/% 2L,
                           d$height %/% 2L, "founder", "")

  report <- function(stage) {
    truth <- sim$get_karyotype_counts()
    events <- sim$get_species_event_counts(FALSE)
    data.frame(tissue = tissue$tissue, stage, day = sim$get_clock(), live = sum(truth$counts),
               d1_live = sum(truth$counts[truth$driver == "D1"]),
               d2_live = sum(truth$counts[truth$driver == "D2"]),
               d1_divisions = sum(events$divisions[events$driver == "D1"]),
               d1_deaths = sum(events$deaths[events$driver == "D1"]))
  }
  introduce <- function(index, name, parent) {
    sim$add_karyotype_driver(name, s$x5_driver_multiplier[[index]])
    cells <- sim$get_cells()
    available <- which(startsWith(as.character(cells$mutant), paste0(parent, "|")))
    if (!length(available)) return(FALSE)
    set.seed(tissue$intervention_seed + index)
    cell <- cells[available[sample.int(length(available), 1L)], , drop = FALSE]
    sim$mutate_progeny(as.integer(cell$position_x), as.integer(cell$position_y), name)
    TRUE
  }
  sim$run_karyotypes_to_size(s$x5_driver_at[[1L]], Inf)
  first_before <- report("before_D1")
  stopifnot(introduce(1L, "D1", "founder"))
  first_after <- report("after_D1")
  sim$run_karyotypes_to_size(s$x5_driver_at[[2L]], Inf)
  second_before <- report("before_D2")
  second_after <- if (introduce(2L, "D2", "D1")) report("after_D2") else report("no_D1_for_D2")
  rbind(first_before, first_after, second_before, second_after)
}

results <- do.call(rbind, lapply(seq_len(nrow(roster)), function(index) trace_tissue(roster[index, ])))
directory <- file.path(project, "Results/03_tissue_simulation/p4_border_diagnostics",
                       Sys.getenv("NATIVE_JOB_ID", "manual"))
dir.create(directory, recursive = TRUE, showWarnings = FALSE)
write.table(results, file.path(directory, "x5_driver_trace.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
print(results)
