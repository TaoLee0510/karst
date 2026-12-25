# The 8.4 analysis chain of the beyond-prior study (brief W3.6s): C1 = K0c + K1a_wide @A0 against its parts and
# the default. Light R; one data set per task call. Written by W3.6s (claude-opus-5-5).
#
#   Rscript scripts/s3_combine.R task <set> <dataset_id>
#       per data set: s84_dataset_task() on the data set's A0 record (development task table) and its C1 record
#       (tasks_84.tsv) -> <dir84>/tasks/<set>/<file id>.rds with the MD5 of every file read (data set, both
#       records, both sidecars, the T file). A rerun keeps the output when those are unchanged.
#   Rscript scripts/s3_combine.R collect
#       reads every C1 output of <dir84>/tasks and the development per-data-set outputs of the same data sets
#       (<analysis_dir>/tasks, read only), checks them (stale inputs, completeness, one platform, T frozen, path
#       records, A0 and info equal, the parts' G-b against inputs_8_4.tsv) and writes the 8.4 tables to <dir84>/all/.
#
# Environment (defaults in brackets):
#   S3_STUDY, BP_DRV, BP_REPO   as scripts/s3_analysis.R
#   S3_TASKS          the development task table [<study>/results/step3/dev/tasks.tsv] (A0 rows; K0c's calibration rows for T)
#   S3_TASKS_84       C1's task table [<study>/results/step3/dev/tasks_84.tsv]
#   S3_OUT            root of the development table's relative `output` paths [<study>]
#   S3_84_OUT         root of tasks_84.tsv's relative `output` paths [S3_OUT]
#   S3_ANALYSIS_DIR   the development analysis folder, read only [<study>/results/step3/dev/analysis]
#   S3_84_DIR         this chain's output folder [<study>/results/step3/dev/analysis_84]; never inside S3_ANALYSIS_DIR
#   S3_K0C_T_FILE     the frozen T [<analysis_dir>/k0c_calibration/k0c_T.tsv], accepted only with matching provenance
#   S3_ALLOW_INCOMPLETE, S3_ALLOW_PLATFORM_MIX  "1": write the tables anyway, marked SMOKE, NOT A RESULT (smoke chains only)
#   S3_LABEL_NOTE     text written to LABEL.md beside the tables
#   S3_84_IDS         task mode for a smoke chain only: nothing (the ids are given on the command line)

file_arg <- grep("^--file=", commandArgs(FALSE), value = TRUE)
here <- if (length(file_arg)) dirname(normalizePath(sub("^--file=", "", file_arg[1L]))) else getwd()
env <- function(name, default) { v <- Sys.getenv(name, ""); if (nzchar(v)) v else default }
study <- normalizePath(env("S3_STUDY", file.path(here, "..")), mustWork = TRUE)
drv <- normalizePath(env("BP_DRV", file.path(study, "..", "driver_landscape_20261204_1610")), mustWork = TRUE)
repo <- normalizePath(env("BP_REPO", file.path(study, "..", "..")), mustWork = TRUE)
dev_tasks_path <- env("S3_TASKS", file.path(study, "results", "step3", "dev", "tasks.tsv"))
tasks84_path <- env("S3_TASKS_84", file.path(study, "results", "step3", "dev", "tasks_84.tsv"))
dev_root <- normalizePath(env("S3_OUT", study), mustWork = TRUE)
root84 <- normalizePath(env("S3_84_OUT", dev_root), mustWork = TRUE)
analysis_dir <- env("S3_ANALYSIS_DIR", file.path(study, "results", "step3", "dev", "analysis"))
dir84 <- env("S3_84_DIR", file.path(study, "results", "step3", "dev", "analysis_84"))
t_file <- env("S3_K0C_T_FILE", file.path(analysis_dir, "k0c_calibration", "k0c_T.tsv"))
step1_tasks <- file.path(study, "results", "step1", "tasks.tsv")
step1_root <- study

source(file.path(study, "R", "bp_measures.R"))
source(file.path(study, "R", "bp_analyse.R"))
source(file.path(study, "R", "s3_analyse.R"))
source(file.path(study, "R", "s3_combine.R"))
bp_source_drv(drv, repo)

# The helpers of scripts/s3_analysis.R (read_tasks, read_T, cal_rows, file_id, md5, absolute), taken unchanged from
# that file: only its top-level function definitions are evaluated (its mode dispatch is not run). They read the
# globals tasks_path, fits_root, t_file, study, drv set here.
for (ex in parse(file.path(study, "scripts", "s3_analysis.R"))) {
  if (is.call(ex) && identical(ex[[1L]], as.name("<-")) && is.name(ex[[2L]]) && is.call(ex[[3L]]) && identical(ex[[3L]][[1L]], as.name("function")) &&
      as.character(ex[[2L]]) %in% c("absolute", "read_tasks", "file_id", "md5", "cal_rows", "read_T")) eval(ex, globalenv())
}
stopifnot(exists("read_T"), exists("read_tasks"), exists("file_id"), exists("md5"))
tasks_of <- function(path, root) { tasks_path <<- path; fits_root <<- root; read_tasks() }

# Never write into the development analysis folder.
d84 <- normalizePath(dir84, mustWork = FALSE)
dan <- normalizePath(analysis_dir, mustWork = FALSE)
if (identical(d84, dan) || startsWith(paste0(d84, "/"), paste0(dan, "/"))) stop("S3_84_DIR must not be the development analysis folder or inside it.", call. = FALSE)

args <- commandArgs(TRUE)
if (!length(args)) stop("usage: s3_combine.R task <set> <dataset_id> | collect", call. = FALSE)
mode <- args[[1L]]

dev_tasks <- tasks_of(dev_tasks_path, dev_root)
kt <- read_T(dev_tasks)                       # T and its provenance, on the whole development table
t84 <- tasks_of(tasks84_path, root84)
if (any(t84$label != s84_label)) stop("tasks_84.tsv has rows that are not ", s84_label, call. = FALSE)

if (mode == "task") {
  set <- args[[2L]]
  id <- args[[3L]]
  r84 <- t84[t84$dataset_id == id & t84$set == set, , drop = FALSE]
  r0 <- dev_tasks[dev_tasks$dataset_id == id & dev_tasks$set == set & dev_tasks$label == "A0", , drop = FALSE]
  if (nrow(r84) != 1L || nrow(r0) != 1L) stop("Need one C1 row and one A0 row for ", id, " in set ", set, call. = FALSE)
  if (!identical(r84$dataset_file, r0$dataset_file)) stop("C1's and A0's data-set files differ for ", id, call. = FALSE)
  if (!identical(kt$state, "frozen") || !is.finite(kt$T)) stop("K0c's T is not frozen: C1's path cannot be read.", call. = FALSE)
  if (isTRUE(kt$smoke)) stop("A smoke T is not accepted here; the 8.4 chain reads the frozen T only.", call. = FALSE)
  out_file <- file.path(dir84, "tasks", set, paste0(file_id(id), ".rds"))
  side <- function(p) sub("[.]rds$", ".prov.rds", p)
  inputs <- data.frame(what = c("dataset", "fit", "sidecar", "fit", "sidecar", "k0c_T"), label = c(NA, "A0", "A0", s84_label, s84_label, NA),
                       path = c(r84$dataset_file, r0$output, side(r0$output), r84$output, side(r84$output), t_file), stringsAsFactors = FALSE)
  inputs$md5 <- md5(inputs$path)
  if (file.exists(out_file)) {
    old <- readRDS(out_file)$inputs
    if (!is.null(old) && identical(old, inputs)) { cat("skipped", id, "\n"); quit(save = "no") }
  }
  ds <- readRDS(r84$dataset_file)
  started <- proc.time()[["elapsed"]]
  res <- s84_dataset_task(ds, set, r0$output, r84$output, k0c_frozen = TRUE)
  res$inputs <- inputs
  res$T <- kt$T
  res$seconds <- proc.time()[["elapsed"]] - started
  dir.create(dirname(out_file), recursive = TRUE, showWarnings = FALSE)
  tmp <- paste0(out_file, ".tmp", Sys.getpid())
  saveRDS(res, tmp)
  if (!file.rename(tmp, out_file)) stop("could not write ", out_file, call. = FALSE)
  cat("computed", id, sprintf("%.1f s", res$seconds), "\n")
} else if (mode == "collect") {
  if (isTRUE(kt$smoke)) stop("A smoke T is not accepted here; the 8.4 chain reads the frozen T only.", call. = FALSE)
  ids <- unique(t84$dataset_id)
  c1_results <- list(); dev_results <- list(); stale <- character()
  for (s in sort(unique(t84$set))) for (f in list.files(file.path(dir84, "tasks", s), pattern = "\\.rds$", full.names = TRUE)) {
    r <- readRDS(f)
    if (!identical(r$config, s84_config)) next
    c1_results[[length(c1_results) + 1L]] <- r
  }
  for (i in seq_along(ids)) {
    f <- file.path(analysis_dir, "tasks", t84$set[match(ids[[i]], t84$dataset_id)], paste0(file_id(ids[[i]]), ".rds"))
    if (file.exists(f)) dev_results[[length(dev_results) + 1L]] <- readRDS(f)
  }
  stale <- c(s84_stale(c1_results), s84_stale(dev_results))
  inputs84_path <- file.path(analysis_dir, "all", "inputs_8_4.tsv")
  if (!file.exists(inputs84_path)) stop("No development inputs_8_4.tsv at ", inputs84_path, call. = FALSE)
  inputs84 <- s84_read_inputs(inputs84_path)
  expected_c1 <- t84[c("dataset_id", "label")]
  expected_dev <- dev_tasks[dev_tasks$dataset_id %in% ids & dev_tasks$label %in% s84_dev_expected, c("dataset_id", "label")]
  if (nrow(expected_dev) != length(s84_dev_expected) * length(ids)) stop("The development task table lacks A0, K0c@A0 or K1a_wide@A0 rows for some C1 data set.", call. = FALSE)
  out <- s84_collect(c1_results, dev_results, expected_c1, expected_dev, inputs84, file.path(dir84, "all"), T = kt$T, k0c_state = kt$state,
                     stale = stale, inputs84_md5 = md5(inputs84_path), allow_incomplete = Sys.getenv("S3_ALLOW_INCOMPLETE") == "1",
                     allow_platform_mix = Sys.getenv("S3_ALLOW_PLATFORM_MIX") == "1", label_note = Sys.getenv("S3_LABEL_NOTE", ""))
  cat("collect 8.4:", if (isTRUE(out$refused)) paste("REFUSED -", out$why) else if (isFALSE(out$platform_ok) && is.null(out$rule)) "PLATFORM CHECK FAILED, no tables" else
        if (isFALSE(out$complete) && is.null(out$rule)) "INCOMPLETE, no tables" else
        paste0(if (isFALSE(out$complete) || isFALSE(out$platform_ok)) "SMOKE, NOT A RESULT; " else "",
               sprintf("O-1 %s, O-2 %s, O-3 %s -> %s", out$summary$status[1], out$summary$status[2], out$summary$status[3],
                       out$rule$configuration)), "\n")
} else stop("mode must be task or collect", call. = FALSE)
