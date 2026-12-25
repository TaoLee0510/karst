# The step-3 development analysis chain of the beyond-prior study (brief W3.4s). Light R; one data set per
# task call. Written by W3.4s (claude-opus-5-5).
#
#   Rscript scripts/s3_analysis.R calibrate
#       K0c's threshold T from the K0c records of the TB-O development core data sets (task rows of set TB-O,
#       variant K0c, base A0, scenario class core; nothing else is read). Writes
#       <analysis_dir>/k0c_calibration/{k0c_G1.tsv, k0c_T.tsv, k0c_T.md}. The main session copies k0c_T.md
#       into the plan log; the file k0c_T.tsv is the frozen T the later steps read.
#   Rscript scripts/s3_analysis.R task <set> <dataset_id>
#       per data set: fit health and every measure of every fit configuration of the task table (K0c path
#       fits and A0s starts as their own labels; K0c only once T is frozen) -> <analysis_dir>/tasks/<set>/
#       <file id>.rds with the MD5 of every file read (and of the T file). A rerun keeps the output when those
#       are unchanged.
#   Rscript scripts/s3_analysis.R collect <name>
#       <name> = "all" (TB-D and TB-O together: the tables of record; the criteria need both) or one set.
#       Checks completeness and the one-platform rule first; then writes the tables to <analysis_dir>/<name>/.
#
# Environment (defaults in brackets):
#   S3_STUDY          the study folder [parent of scripts/]
#   BP_DRV, BP_REPO   the driver study [<study>/../driver_landscape_20261204_1610], the karst repository [<study>/../..]
#   S3_TASKS          W3.4m's task table [<study>/results/step3/dev/tasks.tsv]; columns used: dataset_id, set, variant,
#                     base, level, output, dataset_file, source (as step 1's), optionally array, step1_output
#   S3_OUT            root of the task table's relative `output` paths [<study>]
#   S3_ANALYSIS_DIR   [<study>/results/step3/dev/analysis]
#   S3_K0C_T_FILE     the frozen T [<analysis_dir>/k0c_calibration/k0c_T.tsv], written by `calibrate` with its provenance
#                     (record count, hash of the calibration records); accepted only when that provenance matches
#   S3_SMOKE_T        smoke chains only: a T without a file, marked "SMOKE T, NOT A RESULT"
#   S3_STEP1_TASKS    step 1's task table [<study>/results/step1/tasks.tsv], for the comparators' step-1 records
#   S3_STEP1_OUT      root of step 1's `output` paths [<study>]
#   S3_MCMC_FILE      K0a's MCMC verdict (columns form, status: pass / fail / not runnable) [none: "pending"]
#   S3_ALLOW_INCOMPLETE, S3_ALLOW_PLATFORM_MIX  "1": write the tables anyway, with a banner (smoke tests only)
#   S3_LABEL_NOTE     text written to LABEL.md beside the tables (smoke tests)

file_arg <- grep("^--file=", commandArgs(FALSE), value = TRUE)
here <- if (length(file_arg)) dirname(normalizePath(sub("^--file=", "", file_arg[1L]))) else getwd()
env <- function(name, default) { v <- Sys.getenv(name, ""); if (nzchar(v)) v else default }
study <- normalizePath(env("S3_STUDY", file.path(here, "..")), mustWork = TRUE)
drv <- normalizePath(env("BP_DRV", file.path(study, "..", "driver_landscape_20261204_1610")), mustWork = TRUE)
repo <- normalizePath(env("BP_REPO", file.path(study, "..", "..")), mustWork = TRUE)
tasks_path <- env("S3_TASKS", file.path(study, "results", "step3", "dev", "tasks.tsv"))
fits_root <- normalizePath(env("S3_OUT", study), mustWork = TRUE)
analysis_dir <- env("S3_ANALYSIS_DIR", file.path(study, "results", "step3", "dev", "analysis"))
t_file <- env("S3_K0C_T_FILE", file.path(analysis_dir, "k0c_calibration", "k0c_T.tsv"))
step1_tasks <- env("S3_STEP1_TASKS", file.path(study, "results", "step1", "tasks.tsv"))
step1_root <- env("S3_STEP1_OUT", study)

source(file.path(study, "R", "bp_measures.R"))
source(file.path(study, "R", "bp_analyse.R"))
source(file.path(study, "R", "s3_analyse.R"))
bp_source_drv(drv, repo)

args <- commandArgs(TRUE)
if (!length(args)) stop("usage: s3_analysis.R calibrate | task <set> <dataset_id> | collect <name>", call. = FALSE)
mode <- args[[1L]]

absolute <- function(p) grepl("^/", p)
read_tasks <- function() {
  t <- utils::read.delim(tasks_path, stringsAsFactors = FALSE, colClasses = "character")
  need <- c("dataset_id", "set", "variant", "base", "level", "output")
  miss <- setdiff(need, names(t))
  if (length(miss)) stop("The task table lacks: ", paste(miss, collapse = ", "), call. = FALSE)
  t$base[is.na(t$base)] <- ""
  t$level[is.na(t$level)] <- ""
  t$label <- s3_label(t$variant, t$base, t$level)
  if (!"dataset_file" %in% names(t)) t$dataset_file <- NA_character_
  if (!"source" %in% names(t)) t$source <- ifelse(t$set == "TB-D", "drv", "study")
  none <- is.na(t$dataset_file) | !nzchar(t$dataset_file)
  t$dataset_file[none & t$set == "TB-D"] <- file.path("results", "step1", "datasets", paste0(t$dataset_id[none & t$set == "TB-D"], ".rds"))
  t$source[none & t$set == "TB-D"] <- "drv"
  root <- ifelse(t$source == "drv", drv, ifelse(t$source == "study", study, NA_character_))
  if (anyNA(root[!absolute(t$dataset_file)])) stop("Unknown `source` in the task table.", call. = FALSE)
  t$dataset_file <- ifelse(absolute(t$dataset_file), t$dataset_file, file.path(root, t$dataset_file))
  t$output <- ifelse(absolute(t$output), t$output, file.path(fits_root, t$output))
  dup <- duplicated(paste(t$dataset_id, t$label))
  if (any(dup)) stop("Two task rows with the same data set and label: ", paste(head(unique(paste(t$dataset_id, t$label)[dup]), 10), collapse = ", "),
                     call. = FALSE)
  t
}
# Step-1 records of the comparators (A0, A1, B7b@A0, B7@A0) by data set and label.
step1_paths <- function(t) {
  t$step1_path <- NA_character_
  if ("step1_output" %in% names(t)) {
    ok <- !is.na(t$step1_output) & nzchar(t$step1_output)
    t$step1_path[ok] <- ifelse(absolute(t$step1_output[ok]), t$step1_output[ok], file.path(step1_root, t$step1_output[ok]))
  }
  if (file.exists(step1_tasks)) {
    s1 <- utils::read.delim(step1_tasks, stringsAsFactors = FALSE, colClasses = "character")
    s1$base[is.na(s1$base)] <- ""; s1$level[is.na(s1$level)] <- ""
    s1$label <- bp_label(s1$variant, s1$base, s1$level)
    s1 <- s1[s1$label %in% s3_comparators, , drop = FALSE]
    i <- match(paste(t$dataset_id, t$label), paste(s1$dataset_id, s1$label))
    fill <- is.na(t$step1_path) & !is.na(i) & t$label %in% s3_comparators
    p <- s1$output[i[fill]]
    t$step1_path[fill] <- ifelse(absolute(p), p, file.path(step1_root, p))
  }
  t
}
file_id <- function(id) gsub("|", "__", id, fixed = TRUE)
md5 <- function(paths) vapply(paths, function(p) if (!is.na(p) && file.exists(p)) unname(tools::md5sum(p)) else NA_character_,
                              character(1), USE.NAMES = FALSE)
# The calibration rows: the s3_cal array (W3.4m's `array` column), else TB-O K0c@A0 rows of core scenarios.
cal_rows <- function(tasks) {
  if ("array" %in% names(tasks) && any(tasks$array == "s3_cal")) return(tasks[tasks$array == "s3_cal", , drop = FALSE])
  rows <- tasks[tasks$set == "TB-O" & tasks$variant == "K0c" & tasks$base == "A0", , drop = FALSE]
  cls <- vapply(rows$dataset_file, function(f) { d <- readRDS(f); as.character(d$scenario_class %||% d$scenario_role %||% NA) }, character(1))
  rows[cls %in% "core", , drop = FALSE]
}
# K0c's state for the analysis (W3.3b m1, N9): list(T, state) with state "frozen", "not calibratable" or "T not
# frozen". The T file is accepted only with its provenance: the number of calibration records and the hash of
# their files must equal those of the records on disk now. S3_SMOKE_T (smoke chains only) gives a T without a
# file and is marked as such.
read_T <- function(tasks = NULL) {
  smoke <- Sys.getenv("S3_SMOKE_T", "")
  if (nzchar(smoke)) {
    # A smoke T only together with the smoke-test switch (W3.3b R1).
    if (Sys.getenv("S3_ALLOW_INCOMPLETE") != "1") stop("S3_SMOKE_T is for smoke chains only: set S3_ALLOW_INCOMPLETE=1 as well.", call. = FALSE)
    return(list(T = as.numeric(smoke), state = "frozen", smoke = TRUE))
  }
  if (!file.exists(t_file)) return(list(T = NA_real_, state = "T not frozen", smoke = FALSE))
  x <- utils::read.delim(t_file, stringsAsFactors = FALSE, colClasses = "character")
  need <- c("status", "T", "n_records", "records_md5")
  if (!all(need %in% names(x))) stop("The T file ", t_file, " has no provenance (", paste(setdiff(need, names(x)), collapse = ", "),
                                     "): write it with `calibrate`.", call. = FALSE)
  if (is.null(tasks)) tasks <- read_tasks()
  r <- cal_rows(tasks)
  pv <- s3_records_provenance(r$dataset_id, r$output)
  if (!identical(as.integer(x$n_records[[1L]]), pv$n_records) || !identical(x$records_md5[[1L]], pv$records_md5))
    stop("The T file's provenance (", x$n_records[[1L]], " records, ", x$records_md5[[1L]], ") does not match the calibration records on disk (",
         pv$n_records, ", ", pv$records_md5, ").", call. = FALSE)
  st <- as.character(x$status[[1L]])
  if (identical(st, "calibrated")) return(list(T = as.numeric(x$T[[1L]]), state = "frozen", smoke = FALSE))
  if (identical(st, "not calibratable")) return(list(T = NA_real_, state = "not calibratable", smoke = FALSE))
  stop("The T file has status ", st, ".", call. = FALSE)
}

if (mode == "calibrate") {
  tasks <- read_tasks()
  rows <- cal_rows(tasks)
  recs <- stats::setNames(lapply(rows$output, function(p) if (file.exists(p)) readRDS(p) else NULL), rows$dataset_id)
  recs <- recs[!vapply(recs, is.null, TRUE)]
  cal <- s3_k0c_calibrate(recs, rows$dataset_id)
  out <- file.path(analysis_dir, "k0c_calibration")
  dir.create(out, recursive = TRUE, showWarnings = FALSE)
  stamp <- format(Sys.time(), "%Y-%m-%d %H:%M %Z")
  utils::write.table(cal$table, file.path(out, "k0c_G1.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
  pv <- s3_records_provenance(rows$dataset_id, rows$output)
  tt <- data.frame(status = cal$status, T = cal$T, n = nrow(cal$table), allowed = if (!is.null(cal$threshold)) cal$threshold$allowed else NA,
                   n_records = pv$n_records, records_md5 = pv$records_md5, computed = stamp, tasks_md5 = md5(tasks_path), stringsAsFactors = FALSE)
  # Written for "calibrated" and for "not calibratable" (W3.3b m1), with its provenance (N9); only once: a later run
  # with another status or T stops.
  if (file.exists(t_file) && cal$status %in% c("calibrated", "not calibratable")) {
    old <- utils::read.delim(t_file, stringsAsFactors = FALSE)
    if (!identical(as.character(old$status[[1L]]), cal$status) || !isTRUE(all.equal(as.numeric(old$T[[1L]]), cal$T)))
      stop("A frozen T file exists (", old$status[[1L]], ", T = ", old$T[[1L]], ") and differs from this run (", cal$status, ", T = ", cal$T, ").", call. = FALSE)
  }
  if (cal$status %in% c("calibrated", "not calibratable")) utils::write.table(tt, t_file, sep = "\t", quote = FALSE, row.names = FALSE)
  g <- cal$table$G1
  md <- c(sprintf("K0c calibration of T (W3.4s code, %s): status **%s**.", stamp, cal$status),
          if (length(cal$problems)) paste("- Refused:", paste(cal$problems, collapse = "; ")),
          if (!is.null(cal$threshold)) c(sprintf("- %d TB-O development core data sets; at most %d may have G1 > T.", cal$threshold$n, cal$threshold$allowed),
                                         sprintf("- Data sets with G1 > T on the grid: %s.", paste(sprintf("T=%g: %d", cal$threshold$grid$T, cal$threshold$grid$n_above), collapse = ", ")),
                                         sprintf("- **T = %s.**", if (is.finite(cal$T)) format(cal$T) else "none (not calibratable)")),
          sprintf("- The %d values of G1 present (sorted; -Inf = no eligible candidate; Inf = failed task, counted as a move): %s.", sum(!is.na(g)), paste(sprintf("%.3f", sort(g)), collapse = ", ")))
  writeLines(md, file.path(out, "k0c_T.md"))
  cat(md, sep = "\n")
} else if (mode == "task") {
  set <- args[[2L]]
  id <- args[[3L]]
  tasks <- read_tasks()
  rows <- tasks[tasks$dataset_id == id & tasks$set == set, , drop = FALSE]
  if (!nrow(rows)) stop("No task rows for ", id, " in set ", set, call. = FALSE)
  rows <- step1_paths(rows)
  ds_file <- unique(rows$dataset_file)
  if (length(ds_file) != 1L) stop("Several data-set files for ", id, call. = FALSE)
  kt <- read_T(tasks)
  frozen <- identical(kt$state, "frozen")
  out_file <- file.path(analysis_dir, "tasks", set, paste0(file_id(id), ".rds"))
  sidecars <- sub("[.]rds$", ".prov.rds", rows$output)
  inputs <- data.frame(what = c("dataset", rep("fit", nrow(rows)), rep("sidecar", nrow(rows)), rep("step1", nrow(rows)), "k0c_T"),
                       label = c(NA, rows$label, rows$label, rows$label, NA),
                       path = c(ds_file, rows$output, sidecars, rows$step1_path, t_file), stringsAsFactors = FALSE)
  inputs$md5 <- md5(inputs$path)
  if (file.exists(out_file)) {
    old <- readRDS(out_file)$inputs
    if (!is.null(old) && identical(old, inputs)) { cat("skipped", id, "\n"); quit(save = "no") }
  }
  ds <- readRDS(ds_file)
  started <- proc.time()[["elapsed"]]
  res <- s3_dataset_task(ds, set, data.frame(label = rows$label, variant = rows$variant, base = rows$base, path = rows$output,
                                             step1_path = rows$step1_path, stringsAsFactors = FALSE), k0c_frozen = frozen)
  res$inputs <- inputs
  res$seconds <- proc.time()[["elapsed"]] - started
  dir.create(dirname(out_file), recursive = TRUE, showWarnings = FALSE)
  tmp <- paste0(out_file, ".tmp", Sys.getpid())
  saveRDS(res, tmp)
  if (!file.rename(tmp, out_file)) stop("could not write ", out_file, call. = FALSE)
  cat("computed", id, sprintf("%.1f s", res$seconds), if (length(res$skipped)) paste("(K0c skipped: T not frozen)") else "", "\n")
} else if (mode == "collect") {
  name <- args[[2L]]
  tasks <- read_tasks()
  kt <- read_T(tasks)          # on the whole task table, before the cut to one set (W3.3b R2)
  sets <- if (name == "all") sort(unique(tasks$set)) else name
  tasks <- tasks[tasks$set %in% sets, , drop = FALSE]
  T <- kt$T
  results <- list()
  stale <- character()
  for (s in sets) for (f in list.files(file.path(analysis_dir, "tasks", s), pattern = "\\.rds$", full.names = TRUE)) {
    r <- readRDS(f)
    if (!identical(md5(r$inputs$path), r$inputs$md5)) stale <- c(stale, r$info$dataset_id)
    results[[length(results) + 1L]] <- r
  }
  if (length(stale)) stop("Stale task outputs (inputs changed since the task ran): ", paste(head(stale, 20), collapse = ", "), call. = FALSE)
  expected <- tasks[c("dataset_id", "label")]
  if (!is.finite(T)) expected <- expected[!grepl("^K0c@", expected$label), , drop = FALSE]
  mf <- Sys.getenv("S3_MCMC_FILE", "")
  mcmc <- if (nzchar(mf) && file.exists(mf)) utils::read.delim(mf, stringsAsFactors = FALSE) else NULL
  out <- s3_collect(results, expected, file.path(analysis_dir, name), T = T, mcmc = mcmc, k0c_state = kt$state,
                    allow_incomplete = Sys.getenv("S3_ALLOW_INCOMPLETE") == "1", allow_platform_mix = Sys.getenv("S3_ALLOW_PLATFORM_MIX") == "1",
                    label_note = Sys.getenv("S3_LABEL_NOTE", ""), smoke_T = isTRUE(kt$smoke))
  cat("collect", name, if (isTRUE(out$complete)) "complete" else "INCOMPLETE", if (isFALSE(out$platform_ok)) "PLATFORM CHECK FAILED" else "",
      if (is.finite(T)) sprintf("K0c at T = %g%s", T, if (isTRUE(kt$smoke)) " (SMOKE T, NOT A RESULT)" else "") else paste("K0c:", kt$state), "\n")
} else stop("mode must be calibrate, task or collect", call. = FALSE)
