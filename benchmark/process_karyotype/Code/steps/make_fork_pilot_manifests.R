args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 1L) stop("Usage: Rscript make_fork_pilot_manifests.R PROJECT")
project <- args[[1L]]
source(file.path(project, "Code/config/experiment_design.R"))
source(file.path(project, "Code/steps/fork_pilot_data.R"))
tasks <- process_fork_pilot_tasks(project)
forecasts <- tasks[tasks$experiment %in% c("X1", "X2", "X3", "X4"), ]
scores <- unique(tasks[c("tissue", "experiment", "condition", "arm_id", "regime")])
stopifnot(nrow(tasks) == 1908L, nrow(forecasts) == 1752L, nrow(scores) == 222L)
directory <- file.path(project, "Data/manifests")
tables <- list(fork_pilot_fits = tasks, fork_pilot_forecasts = forecasts, fork_pilot_scores = scores)
for (name in names(tables)) {
  path <- file.path(directory, paste0(name, ".tsv"))
  tmp <- paste0(path, ".", Sys.getpid(), ".part")
  write.table(tables[[name]], tmp, sep = "\t", quote = FALSE, row.names = FALSE)
  stopifnot(file.rename(tmp, path))
  cat(name, nrow(tables[[name]]), "\n")
}
