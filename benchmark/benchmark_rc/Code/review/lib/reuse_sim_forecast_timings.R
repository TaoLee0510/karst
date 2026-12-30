# Reuse finished forecaster pilot records made by the same script and
# complete fit roster. The full task table remains the collector's registry.
# Rscript lib/reuse_sim_forecast_timings.R TASK_FILE PILOT_PLAN AUDIT_TSV PILOT_ROOT...
suppressPackageStartupMessages(library(data.table))
args <- commandArgs(trailingOnly = TRUE)
stopifnot(length(args) >= 4L)
home <- Sys.getenv("ROUND_HOME")
tasks <- fread(args[[1L]])
plan <- fread(args[[2L]])
roots <- args[-seq_len(3L)]
index <- plan$index
stopifnot(!anyNA(index), !anyDuplicated(index), all(index >= 0L & index < nrow(tasks)),
          !anyDuplicated(tasks$file), length(unique(tasks$roster)) == 1L)
fit <- fread(unique(tasks$roster))
task <- tasks[index + 1L]
id <- sub("[.]rds$", "", basename(task$file))
set <- vapply(strsplit(id, "__", fixed = TRUE), `[`, character(1L), 2L)
stopifnot(all(set %in% c("U0", "U1")))
relative <- file.path(set, paste0(id, ".rds"))
paths <- lapply(roots, function(root) file.path(root, relative))
hits <- do.call(cbind, lapply(paths, file.exists))
stopifnot(all(rowSums(hits) == 1L))
source <- vapply(seq_along(relative), function(i) paths[[which(hits[i, ])]][i], character(1L))
dest <- file.path(home, "scores", "sim", "forecasts", relative)
records <- lapply(seq_along(source), function(i) {
  row <- readRDS(source[i])
  roster <- fit[dataset_id == id[i]]
  run <- file.path(roster$out_root, roster$set,
                   sprintf("%s__b%s", roster$method, vapply(roster$beta, format, character(1L), scientific = TRUE)),
                   roster$dataset_id, "run.Rds")
  stopifnot(nrow(roster) >= 3L, all(file.exists(run)), identical(row$fit_methods, roster$method),
            is.finite(row$seconds), row$seconds > 0, is.finite(row$peak_mb))
  if (nrow(row$scores)) {
    stopifnot(all(row$scores$dataset_id == id[i]), all(row$scores$set == set[i]),
              all(c("method", "target", "days", "message", "log_score", "w1", "angle", "overlap") %in% names(row$scores)),
              "no_change" %in% row$scores$method,
              !anyDuplicated(as.data.frame(row$scores)[c("method", "target", "days")]))
  } else {
    stopifnot(grepl("__O-long_", id[i], fixed = TRUE))
  }
  data.table(dataset_id = id[i], rows = nrow(row$scores), seconds = row$seconds, peak_mb = row$peak_mb)
})
checksum <- tools::md5sum(source)
for (i in seq_along(dest)) {
  if (file.exists(dest[i])) {
    stopifnot(unname(tools::md5sum(dest[i])) == unname(checksum[i]))
    next
  }
  dir.create(dirname(dest[i]), showWarnings = FALSE, recursive = TRUE)
  tmp <- tempfile(pattern = ".forecast_", tmpdir = dirname(dest[i]))
  stopifnot(file.copy(source[i], tmp), file.rename(tmp, dest[i]))
}
stopifnot(identical(unname(checksum), unname(tools::md5sum(dest))))
audit <- rbindlist(records)
audit[, `:=`(source = source, destination = dest, md5 = unname(checksum))]
fwrite(audit, args[[3L]], sep = "\t")
cat(nrow(audit), "verified pilot results, previously took", round(sum(audit$seconds) / 3600, 2), "CPU-hours\n")
