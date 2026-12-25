# The step-1 analysis chain of the beyond-prior study (brief W1.3). Light R;
# one data set per task call. Written by W1.3 (claude-opus-5-5).
#
#   Rscript scripts/bp_analysis.R task <set> <dataset_id>
#       per data set: fit health and every measure of every fit configuration
#       of the task table -> <analysis_dir>/tasks/<set>/<file id>.rds, with the
#       MD5 of every file read. A rerun keeps the output when those are
#       unchanged.
#   Rscript scripts/bp_analysis.R collect <name>
#       <name> = "all" (TB-D, TB-O and G1 together: the tables of record) or
#       one set. Checks completeness first (every task-table fit present or
#       recorded as failed); only then writes the tables to
#       <analysis_dir>/<name>/. Otherwise INCOMPLETE.md and incomplete.tsv.
#
# <set>: TB-D, TB-O or G1. File id: the dataset_id with "|" replaced by "__".
# Environment (defaults in brackets):
#   BP_STUDY         the study folder [parent of scripts/]
#   BP_DRV           the driver study [<study>/../driver_landscape_20261204_1610]
#   BP_REPO          the karst repository [<study>/../..]
#   BP_TASKS         the task table [<study>/results/step1/tasks.tsv], W1.2's as it
#                    is (AU-6): columns dataset_id, set, variant, base, level,
#                    source, dataset_file, output. dataset_file is relative to
#                    the root named by `source` ("drv" -> BP_DRV, "study" ->
#                    BP_STUDY); output is relative to BP_OUT. Absolute
#                    paths are kept.
#   BP_OUT (or BP_FITS_ROOT) root of the task table's `output` paths [<study>]; the
#                    HPC results folder, or results/step1/dryrun/out for the
#                    dry run
#   BP_ANALYSIS_DIR  [<study>/results/step1/analysis]
#   BP_ALLOW_INCOMPLETE  "1" writes the tables of an incomplete collect, with
#                    an INCOMPLETE banner (smoke tests only; NOT A RESULT)
#   BP_ALLOW_PLATFORM_MIX "1" writes the tables when the one-platform,
#                    one-build check fails (smoke tests only; NOT A RESULT)
#   BP_LABEL_NOTE    text written to LABEL.md beside the tables (smoke tests)

file_arg <- grep("^--file=", commandArgs(FALSE), value = TRUE)
here <- if (length(file_arg)) dirname(normalizePath(sub("^--file=", "", file_arg[1L]))) else getwd()
env <- function(name, default) { v <- Sys.getenv(name, ""); if (nzchar(v)) v else default }
study <- normalizePath(env("BP_STUDY", file.path(here, "..")), mustWork = TRUE)
drv <- normalizePath(env("BP_DRV", file.path(study, "..", "driver_landscape_20261204_1610")), mustWork = TRUE)
repo <- normalizePath(env("BP_REPO", file.path(study, "..", "..")), mustWork = TRUE)
tasks_path <- env("BP_TASKS", file.path(study, "results", "step1", "tasks.tsv"))
fits_root <- normalizePath(env("BP_OUT", env("BP_FITS_ROOT", study)), mustWork = TRUE)   # W1.2 names it BP_OUT
analysis_dir <- env("BP_ANALYSIS_DIR", file.path(study, "results", "step1", "analysis"))

source(file.path(study, "R", "bp_measures.R"))
source(file.path(study, "R", "bp_analyse.R"))
bp_source_drv(drv, repo)

args <- commandArgs(TRUE)
if (length(args) < 2L) stop("usage: bp_analysis.R task <set> <dataset_id> | collect <name>", call. = FALSE)
mode <- args[[1L]]

read_tasks <- function() {
  t <- utils::read.delim(tasks_path, stringsAsFactors = FALSE, colClasses = "character")
  need <- c("dataset_id", "set", "variant", "base", "level", "output")
  miss <- setdiff(need, names(t))
  if (length(miss)) stop("The task table lacks: ", paste(miss, collapse = ", "), call. = FALSE)
  t$base[is.na(t$base)] <- ""
  t$level[is.na(t$level)] <- ""
  t$label <- bp_label(t$variant, t$base, t$level)
  if (!"dataset_file" %in% names(t)) t$dataset_file <- NA_character_
  if (!"source" %in% names(t)) t$source <- ifelse(t$set == "TB-D", "drv", "study")
  absolute <- function(p) grepl("^/", p)
  # TB-D without a file: the driver study's data set.
  none <- is.na(t$dataset_file) | !nzchar(t$dataset_file)
  t$dataset_file[none & t$set == "TB-D"] <- file.path("results", "step1", "datasets", paste0(t$dataset_id[none & t$set == "TB-D"], ".rds"))
  t$source[none & t$set == "TB-D"] <- "drv"
  root <- ifelse(t$source == "drv", drv, ifelse(t$source == "study", study, NA_character_))
  if (anyNA(root[!absolute(t$dataset_file)])) stop("Unknown `source` in the task table: ",
                                                   paste(unique(t$source[is.na(root)]), collapse = ", "), call. = FALSE)
  t$dataset_file <- ifelse(absolute(t$dataset_file), t$dataset_file, file.path(root, t$dataset_file))
  t$output <- ifelse(absolute(t$output), t$output, file.path(fits_root, t$output))
  dup <- duplicated(paste(t$dataset_id, t$label))
  if (any(dup)) stop("Two task rows with the same data set and label: ", paste(unique(paste(t$dataset_id, t$label)[dup]), collapse = ", "),
                     call. = FALSE)
  t
}
file_id <- function(id) gsub("|", "__", id, fixed = TRUE)
md5 <- function(paths) vapply(paths, function(p) if (!is.na(p) && file.exists(p)) unname(tools::md5sum(p)) else NA_character_,
                              character(1), USE.NAMES = FALSE)

if (mode == "task") {
  set <- args[[2L]]
  id <- args[[3L]]
  tasks <- read_tasks()
  rows <- tasks[tasks$dataset_id == id & tasks$set == set, , drop = FALSE]
  if (!nrow(rows)) stop("No task rows for ", id, " in set ", set, call. = FALSE)
  ds_file <- unique(rows$dataset_file)
  if (length(ds_file) != 1L) stop("Several data-set files for ", id, call. = FALSE)
  out_file <- file.path(analysis_dir, "tasks", set, paste0(file_id(id), ".rds"))
  sidecars <- sub("[.]rds$", ".prov.rds", rows$output)
  inputs <- data.frame(what = c("dataset", rep("fit", nrow(rows)), rep("sidecar", nrow(rows))),
                       label = c(NA, rows$label, rows$label),
                       path = c(ds_file, rows$output, sidecars), stringsAsFactors = FALSE)
  inputs$md5 <- md5(inputs$path)
  if (file.exists(out_file)) {
    old <- readRDS(out_file)$inputs
    if (!is.null(old) && identical(old, inputs)) { cat("skipped", id, "\n"); quit(save = "no") }
  }
  ds <- readRDS(ds_file)
  started <- proc.time()[["elapsed"]]
  res <- bp_dataset_task(ds, set, data.frame(label = rows$label, path = rows$output, stringsAsFactors = FALSE))
  res$inputs <- inputs
  res$seconds <- proc.time()[["elapsed"]] - started
  dir.create(dirname(out_file), recursive = TRUE, showWarnings = FALSE)
  tmp <- paste0(out_file, ".tmp", Sys.getpid())
  saveRDS(res, tmp)
  if (!file.rename(tmp, out_file)) stop("could not write ", out_file, call. = FALSE)
  cat("computed", id, sprintf("%.1f s", res$seconds), "\n")
} else if (mode == "collect") {
  name <- args[[2L]]
  tasks <- read_tasks()
  sets <- if (name == "all") sort(unique(tasks$set)) else name
  tasks <- tasks[tasks$set %in% sets, , drop = FALSE]
  results <- list()
  stale <- character()
  for (s in sets) {
    files <- list.files(file.path(analysis_dir, "tasks", s), pattern = "\\.rds$", full.names = TRUE)
    for (f in files) {
      r <- readRDS(f)
      now <- md5(r$inputs$path)
      if (!identical(now, r$inputs$md5)) stale <- c(stale, r$info$dataset_id)
      results[[length(results) + 1L]] <- r
    }
  }
  if (length(stale)) stop("Stale task outputs (inputs changed since the task ran): ", paste(head(stale, 20), collapse = ", "),
                          call. = FALSE)
  expected <- tasks[c("dataset_id", "label")]
  out <- bp_analyse(results, expected, file.path(analysis_dir, name), allow_incomplete = Sys.getenv("BP_ALLOW_INCOMPLETE") == "1",
                    allow_platform_mix = Sys.getenv("BP_ALLOW_PLATFORM_MIX") == "1", label_note = Sys.getenv("BP_LABEL_NOTE", ""))
  # The scorer sourced (via the driver study) must be the benchmark_rc scorer named in the brief.
  sc <- file.path(repo, c("benchmark/sparse_two_timepoint/score.R",
                          "benchmark/benchmark_rc/Code/rc/own/benchmark/sparse_two_timepoint/score.R"))
  ck <- file.path(analysis_dir, name, "checks.tsv")
  if (file.exists(ck)) {
    x <- utils::read.delim(ck, stringsAsFactors = FALSE, colClasses = "character")
    x <- rbind(x, data.frame(check = "scorer_md5_sourced_equals_benchmark_rc", value = as.character(identical(md5(sc[1]), md5(sc[2])))))
    utils::write.table(x, ck, sep = "\t", quote = FALSE, row.names = FALSE)
  }
  cat("collect", name, if (isTRUE(out$complete)) "complete" else "INCOMPLETE",
      if (isFALSE(out$platform_ok)) "PLATFORM CHECK FAILED" else "", "\n")
} else stop("mode must be task or collect", call. = FALSE)
