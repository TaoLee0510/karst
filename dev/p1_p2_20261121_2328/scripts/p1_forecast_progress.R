# Progress of the P1 forecasts: status, validity, seconds and memory of every
# finished task (reads RUN_RESULTS/p1/forecasts). Rscript scripts/p1_forecast_progress.R OUT_TSV
source(file.path(Sys.getenv("RUN_CODE", getwd()), "scripts", "common.R"))
fd <- file.path(run_results, "p1", "forecasts")
fs <- list.files(fd, pattern = "^seed_[0-9]+\\.rds$", recursive = TRUE, full.names = TRUE)
rows <- lapply(fs, function(f) { r <- readRDS(f)
  data.frame(tag = basename(dirname(dirname(f))), instance_id = r$task$instance_id, seed = r$task$seed, status = r$status,
             n_days = length(r$days), all_valid = if (is.null(r$valid)) NA else all(r$valid),
             seconds = if (is.null(r$seconds)) NA else r$seconds, peak_mb = r$peak_mb, n_E = if (is.null(r$n_E)) NA else r$n_E,
             support = if (is.null(r$freq)) NA else max(vapply(r$freq, length, integer(1))), stringsAsFactors = FALSE) })
d <- do.call(rbind, rows)
utils::write.table(d, commandArgs(TRUE)[[1]], sep = "\t", quote = FALSE, row.names = FALSE)
print(table(d$tag, d$status)); print(table(d$all_valid, useNA = "ifany"))
print(stats::aggregate(cbind(seconds, peak_mb, support) ~ tag, d, max))
