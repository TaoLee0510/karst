# Build the step-3 development task tables. Mac only; light.   Rscript scripts/s3_make_tasks.R
# Writes results/step3/dev/tasks.tsv, tasks_<array>_b1.tsv (one per array; `row` = index in the table), tasks_summary.tsv.
# A table that exists and differs from the one built now stops the script, unless its array is listed in BP_REBUILD_ARRAYS
# (the old table is kept as .superseded<time>): a later change of one form touches only its array's table.
script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
study <- normalizePath(file.path(dirname(script), ".."))
Sys.setenv(BP_STUDY = study)
for (f in c("bp_common.R", "s3_variants.R", "s3_tasks.R")) source(file.path(study, "R", f))
bp_source_benchmark(study, methods = FALSE)
tasks <- s3_build_tasks(study)
out_dir <- s3_dev_root(study); dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
rebuild <- strsplit(Sys.getenv("BP_REBUILD_ARRAYS", ""), ",", fixed = TRUE)[[1L]]
write_new <- function(x, name, array = NULL) {
  path <- file.path(out_dir, name); tmp <- tempfile(fileext = ".tsv")
  utils::write.table(x, tmp, sep = "\t", quote = FALSE, row.names = FALSE, na = "NA")
  if (file.exists(path)) {
    if (identical(unname(tools::md5sum(tmp)), unname(tools::md5sum(path)))) return(invisible(FALSE))
    allowed <- name %in% c("tasks.tsv", "tasks_summary.tsv") || (!is.null(array) && array %in% rebuild)
    if (!allowed) stop(name, " exists and differs from the table built now; not replaced.", call. = FALSE)
    file.rename(path, paste0(path, ".superseded", format(Sys.time(), "%Y%m%dT%H%M%S")))
  }
  file.copy(tmp, path); invisible(TRUE)
}
write_new(tasks, "tasks.tsv")
for (a in unique(tasks$array)) write_new(tasks[tasks$array == a, , drop = FALSE], sprintf("tasks_%s_b1.tsv", a), a)
summary <- stats::aggregate(task_id ~ array + set + config, data = tasks, FUN = length); names(summary)[4] <- "tasks"
summary <- summary[order(match(summary$array, s3_arrays()), summary$config, method = "radix"), ]
write_new(summary, "tasks_summary.tsv")
cat("tasks:", nrow(tasks), "\n"); print(table(tasks$array)); print(table(tasks$config))
