# Collect the forecast rows as scored, and preserve status and stage costs.
# Rscript lib/collect_sim_forecasts.R COMPLETE_FORECAST_TASK_TABLE ROOT
suppressPackageStartupMessages(library(data.table))
args <- commandArgs(trailingOnly = TRUE)
stopifnot(length(args) == 2L)
todo <- fread(args[[1L]])
id <- sub("[.]rds$", "", basename(todo$file))
set <- vapply(strsplit(id, "__", fixed = TRUE), `[`, character(1), 2L)
sim <- unique(sub("__.*$", "", id))
stopifnot(length(sim) == 1L, nrow(todo) > 0L, !anyDuplicated(id))
root <- args[[2L]]
path <- file.path(root, set, paste0(id, ".rds"))
if (any(!file.exists(path))) stop(sum(!file.exists(path)), " simulation forecast records missing")
for (s in unique(set)) {
  ids <- which(set == s)
  rows <- lapply(path[ids], readRDS)
  x <- rbindlist(lapply(rows, `[[`, "scores"))
  status <- rbindlist(lapply(seq_along(rows), function(i) data.frame(dataset_id = id[ids[i]], rows = nrow(rows[[i]]$scores),
                                                                     seconds = rows[[i]]$seconds, peak_mb = rows[[i]]$peak_mb)))
  if (nrow(x)) fwrite(x, file.path(root, sprintf("forecasts_%s_%s.tsv", sim, s)), sep = "\t", na = "NA")
  fwrite(status, file.path(root, sprintf("status_%s_%s.tsv", sim, s)), sep = "\t", na = "NA")
}
