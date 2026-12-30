args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 3L) {
  stop("Usage: Rscript check_quiet_time_repair.R PROJECT TISSUE reference|candidate")
}
project <- args[[1L]]
tissue <- args[[2L]]
stage <- match.arg(args[[3L]], c("reference", "candidate"))
library(ProCESS)
library_dir <- normalizePath(Sys.getenv("PROCESS_LIBRARY"))
expected_build <- if (stage == "reference") "p2-event-tree" else "p4-quiet-time"
stopifnot(basename(library_dir) == expected_build,
          identical(normalizePath(find.package("ProCESS")), file.path(library_dir, "ProCESS")))

x1 <- file.path(project, "Results/03_tissue_simulation/X1", tissue)
dense <- file.path(x1, "diagnostics/22744004/dense_checkpoint")
initial <- file.path(x1, "first_observation_checkpoint")
output <- file.path(project, "Results/01_engine_qualification/fork/p4-quiet-time")
reference_path <- file.path(output, "time_repair_reference.rds")

advance <- function(checkpoint, quiet, delta = NULL, target = NULL) {
  sim <- recover_simulation(checkpoint)
  if (is.null(target)) target <- sim$get_clock() + delta
  start <- proc.time()[["elapsed"]]
  sim$run_up_to_time(target, quiet)
  seconds <- proc.time()[["elapsed"]] - start
  stopifnot(sim$get_clock() > target)
  list(seconds = seconds, state = list(clock = sim$get_clock(),
                                      cells = sim$get_cells(),
                                      counts = sim$get_karyotype_counts(),
                                      history = sim$get_count_history(),
                                      events = sim$get_species_event_counts(FALSE)))
}

dense_quiet <- advance(dense, TRUE, delta = 0.25)
if (stage == "reference") {
  boundary <- advance(initial, TRUE, delta = 0.001)$state$clock
  boundary_quiet <- advance(initial, TRUE, target = boundary)
  tmp <- paste0(reference_path, ".", Sys.getpid(), ".part")
  saveRDS(list(dense = dense_quiet, boundary = boundary_quiet$state, target = boundary), tmp)
  stopifnot(file.rename(tmp, reference_path))
  cat("Captured reference trajectories with", nrow(dense_quiet$state$cells), "dense cell records\n")
  quit(status = 0L)
}

reference <- readRDS(reference_path)
dense_visible <- advance(dense, FALSE, delta = 0.25)
boundary_quiet <- advance(initial, TRUE, target = reference$target)
stopifnot(identical(reference$dense$state, dense_quiet$state),
          identical(reference$dense$state, dense_visible$state),
          identical(reference$boundary, boundary_quiet$state))
result <- data.frame(
  check = c("dense_quiet", "dense_visible", "exact_event_time_boundary"),
  cells = c(nrow(dense_quiet$state$cells), nrow(dense_visible$state$cells),
            nrow(boundary_quiet$state$cells)),
  species_counter_rows = c(nrow(dense_quiet$state$events), nrow(dense_visible$state$events),
                           nrow(boundary_quiet$state$events)),
  baseline_seconds = c(reference$dense$seconds, NA_real_, NA_real_),
  candidate_seconds = c(dense_quiet$seconds, dense_visible$seconds, boundary_quiet$seconds),
  exact_clock = TRUE, exact_cells = TRUE, exact_count_history = TRUE, exact_counters = TRUE
)
write.table(result, file.path(output, "time_repair_checks.tsv"), sep = "\t", quote = FALSE,
            row.names = FALSE, na = "")
print(result)
