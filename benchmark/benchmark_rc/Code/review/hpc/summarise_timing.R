# Combine one array's stratified pilot batches. For a copied timing table,
# INDEX_MODE is "ordered"; otherwise use the task ids recorded by the plan.
# Rscript hpc/summarise_timing.R PLAN TIMING_DIR BATCH_PREFIX [INDEX_MODE]
args <- commandArgs(trailingOnly = TRUE)
stopifnot(length(args) %in% c(3L, 4L))
plan <- utils::read.delim(args[[1L]])
files <- list.files(args[[2L]], full.names = TRUE)
files <- files[startsWith(basename(files), paste0(args[[3L]], "-")) & grepl("[.]tsv$", files)]
idx <- if (length(args) == 4L && args[[4L]] == "ordered") seq_len(nrow(plan)) - 1L else plan$index
stopifnot(length(idx) == nrow(plan), !anyDuplicated(idx), length(unique(plan$array_tasks)) == 1L)
records <- if (length(files)) do.call(rbind, lapply(files, utils::read.delim)) else data.frame(index = integer(), status = integer(), seconds = numeric())
stopifnot(!anyDuplicated(records$index), all(records$index %in% idx))
at <- match(idx, records$index)
elapsed <- records$seconds[at]
failed <- sum(records$status != 0L)
missing <- sum(!is.finite(elapsed))
available <- unique(plan$array_tasks)
without_frozen_fit <- if (is.null(plan$no_frozen_fit)) 0L else unique(plan$no_frozen_fit)
stopifnot(abs(sum(plan$represented) + without_frozen_fit - available) < 1e-6)
status <- if (failed) "failed" else if (missing) "incomplete" else "ready"
expected_hours <- if (status == "ready") (sum(elapsed * plan$represented) + 0.5 * without_frozen_fit) / 3600 else NA_real_
max_hours <- if (status == "ready") (max(elapsed) * sum(plan$represented) + 0.5 * without_frozen_fit) / 3600 else NA_real_
fmt <- data.frame(status = status, array_tasks = available, pilot_planned = nrow(plan), pilot_completed = sum(is.finite(elapsed)),
                  pilot_failed = failed, min_seconds = if (length(files)) min(elapsed, na.rm = TRUE) else NA_real_,
                  max_seconds = if (length(files)) max(elapsed, na.rm = TRUE) else NA_real_,
                  estimated_cpu_hours = expected_hours, all_at_max_cpu_hours = max_hours)
utils::write.table(fmt, stdout(), row.names = FALSE, quote = FALSE, sep = "\t")
