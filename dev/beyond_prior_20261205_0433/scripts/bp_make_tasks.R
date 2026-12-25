# Build the task tables of step 1. Mac only; light.   Rscript scripts/bp_make_tasks.R
# Writes results/step1/tasks.tsv (all tasks), results/step1/tasks_<array>_b<batch>.tsv (one per array and batch; the row
# is the array index; batch 2 would hold E2 rows: none since E2 was dropped), results/step1/tasks_summary.tsv. Existing tables are not replaced: a table that
# differs from the one now built stops the script (move the old one aside by hand).
script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
study <- normalizePath(file.path(dirname(script), ".."))
Sys.setenv(BP_STUDY = study)
for (f in c("bp_common.R", "bp_variants.R", "bp_frame.R", "bp_tasks.R")) source(file.path(study, "R", f))
bp_source_benchmark(study, methods = FALSE)
.libPaths(c(file.path(study, "lib_bp"), .libPaths()))     # the B7b frame needs karst's own domain function (lib_bp)
stopifnot("initial_prior_override" %in% names(formals(karst::fit_sparse_joint)))
fd <- file.path(study, "results", "step1", "frame")
read <- function(f) utils::read.delim(file.path(fd, f), stringsAsFactors = FALSE, na.strings = "NA")
frames <- list(tbd = read("tbd.tsv"), tbo = read("tbo.tsv"))
if (file.exists(file.path(fd, "g1.tsv"))) frames$g1 <- read("g1.tsv")
if (!"source" %in% names(frames$tbd)) stop("tbd.tsv has no source column")
tasks <- bp_build_tasks(frames, study)
out_dir <- file.path(study, "results", "step1")
write_new <- function(x, name) {
  path <- file.path(out_dir, name)
  tmp <- tempfile(fileext = ".tsv")
  utils::write.table(x, tmp, sep = "\t", quote = FALSE, row.names = FALSE, na = "NA")
  if (file.exists(path)) {
    if (identical(unname(tools::md5sum(tmp)), unname(tools::md5sum(path)))) return(invisible(FALSE))
    # A table may be replaced only on purpose: BP_REBUILD_ARRAYS=tbd_B7b,tbd_X (a later change of B7b's frame) lets those two tables, tasks.tsv and
    # tasks_summary.tsv change (the old file is kept as <name>.superseded<time>); every other table must come out identical, or this stops.
    rebuild <- strsplit(Sys.getenv("BP_REBUILD_ARRAYS", ""), ",", fixed = TRUE)[[1L]]
    allowed <- name %in% c("tasks.tsv", "tasks_summary.tsv") || sub("^tasks_(.*)_b[0-9]+\\.tsv$", "\\1", name) %in% rebuild
    if (!allowed || !length(rebuild)) stop(name, " exists and differs from the table built now; not replaced (frozen tables are never rebuilt or renumbered).", call. = FALSE)
    file.rename(path, paste0(path, ".superseded", format(Sys.time(), "%Y%m%dT%H%M%S")))
  }
  file.copy(tmp, path); invisible(TRUE)
}
write_new(tasks, "tasks.tsv")
for (tb in unique(tasks$table)) write_new(tasks[tasks$table == tb, , drop = FALSE], tb)
summary <- stats::aggregate(task_id ~ array + batch + set + config, data = tasks, FUN = length)
names(summary)[5] <- "tasks"
summary <- summary[order(match(summary$array, bp_arrays()), summary$config, method = "radix"), ]
utils::write.table(summary, file.path(out_dir, "tasks_summary.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
cat("tasks:", nrow(tasks), "\n"); print(table(tasks$array)); print(table(tasks$set))
