# Build the task tables of the combination stage (8.4): C1 = K0c + K1a_wide @A0 on the 780 development data sets. Mac only; light.   Rscript scripts/s3_make_tasks_84.R
# READS results/step3/dev/tasks.tsv (never writes it or any existing table). WRITES (never over an existing file; a differing existing file stops the script):
#   results/step3/dev/tasks_84.tsv            the C1 rows, the columns of tasks.tsv
#   results/step3/dev/tasks_s3_C1_b1.tsv      the array table (same rows; `row` = index in the table)
# BP_OUT_DEV overrides the output folder (scratch tests).
script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
study <- normalizePath(file.path(dirname(script), ".."))
Sys.setenv(BP_STUDY = study)
for (f in c("bp_common.R", "s3_variants.R", "s3_tasks.R", "s3_tasks_84.R")) source(file.path(study, "R", f))
bp_source_benchmark(study, methods = FALSE)
new <- s3_build_tasks_84(study)
out_dir <- Sys.getenv("BP_OUT_DEV", s3_dev_root(study)); dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
for (name in c("tasks_84.tsv", "tasks_s3_C1_b1.tsv")) {
  path <- file.path(out_dir, name); tmp <- tempfile(fileext = ".tsv")
  utils::write.table(new, tmp, sep = "\t", quote = FALSE, row.names = FALSE, na = "NA")
  if (file.exists(path)) {
    if (!identical(unname(tools::md5sum(tmp)), unname(tools::md5sum(path)))) stop(name, " exists and differs from the table built now; not replaced.", call. = FALSE)
  } else file.copy(tmp, path)
}
cat("C1 tasks:", nrow(new), "\n"); print(table(new$set, new$role))
tasks <- utils::read.delim(file.path(s3_dev_root(study), "tasks.tsv"), stringsAsFactors = FALSE)
cat("seeds distinct from the", nrow(tasks), "other tasks:", !any(new$seed %in% tasks$seed), "; keys:", !any(new$task_key %in% tasks$task_key), "\n")
