# Time selected zero-based rows of a task table using the production task
# script, with a fresh R process per row. Pass an optional scratch argument
# (after the TSV fields) to keep pilot outputs separate from production.
# Rscript hpc/time_rows.R SCRIPT TASK_FILE 0+10+20 OUTPUT_TSV [SCRATCH_ARG]
args <- commandArgs(trailingOnly = TRUE)
stopifnot(length(args) %in% c(4L, 5L))
home <- Sys.getenv("ROUND_HOME")
script <- file.path(home, args[[1L]])
tasks <- utils::read.delim(args[[2L]], colClasses = "character", check.names = FALSE)
idx <- as.integer(strsplit(args[[3L]], "+", fixed = TRUE)[[1L]])
output <- args[[4L]]
extra <- args[-seq_len(4L)]
stopifnot(length(idx) > 0L, !anyNA(idx), !anyDuplicated(idx), all(idx >= 0L & idx < nrow(tasks)))
dir.create(dirname(output), recursive = TRUE, showWarnings = FALSE)
interpreter <- file.path(R.home("bin"), "Rscript")
timings <- list()
for (i in idx) {
  row <- unname(unlist(tasks[i + 1L, , drop = FALSE], use.names = FALSE))
  row[is.na(row)] <- "NA"
  started <- proc.time()[["elapsed"]]
  status <- system2(interpreter, shQuote(c(rc_child_options, script, row, extra)), env = rc_child_env(c(script, row, extra)))
  seconds <- proc.time()[["elapsed"]] - started
  timings[[length(timings) + 1L]] <- data.frame(index = i, status = status, seconds = seconds)
  utils::write.table(do.call(rbind, timings), output, sep = "\t", quote = FALSE, row.names = FALSE)
  cat(sprintf("TIMING row %d status %d elapsed %.2f s\n", i, status, seconds))
  if (status != 0L) stop("pilot task failed: row ", i)
}
