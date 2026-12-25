# The step-1 analysis chain, as separate tasks per data set and one collect
# step (R/dl_analyse.R). Light; one data set per call.
#
#   Rscript scripts/w13_analysis.R task <set> <dataset_id> [--no-m5]
#       per data set: M1-M4, the secondary outputs and M5 ->
#       <tasks_dir>/<set>/<dataset_id>.rds, with the SHA-256 of every file
#       read (data set, control, every expected fit). A rerun keeps the
#       output when those are unchanged and recomputes it when a file changed
#       or a missing fit now exists (step-1 audit S2).
#   Rscript scripts/w13_analysis.R collect <set>
#       checks completeness first (ruling S1): every expected fit of the set
#       (KARST default and alfak for every data set of the manifest's set,
#       driver known for driver data sets) must be present or recorded as
#       failed, every task output current and from the set. Only then the TSV
#       tables, decision table and verdict are written to <analysis_dir>/<set>/;
#       otherwise only INCOMPLETE.md and incomplete.tsv.
#
# <set> is "main" or "sens1pct" (never pooled, Tao's Q2 = C), or "pilot".
# Folders and lists (environment variables override them):
#   DL_DATASETS_DIR  default results/step1/datasets (main) or
#                    results/step1/datasets_sens1pct (sens1pct)
#   DL_FITS_DIR      default results/step1/fits, for both sets (W1.2's
#                    R/dl_task.R writes <fits>/<fit_type>/<dataset_id>.rds;
#                    sens1pct ids are distinct, so they share the folder)
#   DL_FIT_LAYOUT    "step1" (default) or "pilot" (W0.5's file names)
#   DL_TASKS_DIR     default results/step1/analysis_tasks
#   DL_ANALYSIS_DIR  default results/step1/analysis
#   DL_MANIFEST      default results/step1/manifest.tsv (columns dataset_id,
#                    set, role): the expected data sets of the set
#   DL_EXPECTED      optional TSV (dataset_id, fit_type) that replaces the
#                    manifest's expected fits (the pilot; a partial check)
# A driver data set's task also reads its control (control_id) and the
# control's fits.

study <- normalizePath(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), ".."))
Sys.setenv(DL_STUDY = study)
.libPaths(c(file.path(study, "lib_base"), .libPaths()))  # karst namespace for M5's check of KARST rates
for (f in c("dl_landscape.R", "dl_design.R", "dl_generate.R", "dl_score.R", "dl_edges.R", "dl_forecast.R", "dl_analyse.R")) {
  source(file.path(study, "R", f))
}
args <- commandArgs(TRUE)
mode <- args[[1L]]
set <- args[[2L]]
if (!set %in% c("main", "sens1pct", "pilot")) stop("set must be main, sens1pct or pilot", call. = FALSE)
env_dir <- function(name, default) {
  v <- Sys.getenv(name, "")
  if (nzchar(v)) v else file.path(study, default)
}
suffix <- if (set == "sens1pct") "_sens1pct" else ""
datasets_dir <- env_dir("DL_DATASETS_DIR", file.path("results", "step1", paste0("datasets", suffix)))
fits_dir <- env_dir("DL_FITS_DIR", file.path("results", "step1", "fits"))
tasks_dir <- file.path(env_dir("DL_TASKS_DIR", file.path("results", "step1", "analysis_tasks")), set)
analysis_dir <- file.path(env_dir("DL_ANALYSIS_DIR", file.path("results", "step1", "analysis")), set)
fit_index <- function() {
  idx <- if (identical(Sys.getenv("DL_FIT_LAYOUT", "step1"), "pilot")) dl_fit_index_pilot(fits_dir) else dl_fit_index_step1(fits_dir)
  if (is.null(idx)) idx <- data.frame(dataset_id = character(), fit_type = character(), path = character())
  idx
}

if (mode == "task") {
  id <- args[[3L]]
  out_file <- file.path(tasks_dir, paste0(id, ".rds"))
  started <- proc.time()[["elapsed"]]
  action <- dl_analysis_task(file.path(datasets_dir, paste0(id, ".rds")), datasets_dir, fit_index(), out_file, set,
                             m5 = !"--no-m5" %in% args)
  cat(sprintf("%s: %s (%.1f s) %s\n", id, action, proc.time()[["elapsed"]] - started, out_file))
} else if (mode == "collect") {
  expected_file <- Sys.getenv("DL_EXPECTED", "")
  expected <- if (nzchar(expected_file)) {
    utils::read.delim(expected_file, stringsAsFactors = FALSE)[c("dataset_id", "fit_type")]
  } else {
    manifest <- utils::read.delim(env_dir("DL_MANIFEST", file.path("results", "step1", "manifest.tsv")), stringsAsFactors = FALSE)
    rows <- manifest[manifest$set == set, c("dataset_id", "role")]
    if (!nrow(rows)) stop("the manifest has no data set of set ", set, call. = FALSE)
    dl_expected_fits(rows)
  }
  files <- sort(list.files(tasks_dir, pattern = "\\.rds$", full.names = TRUE))
  tasks <- lapply(files, readRDS)
  results <- lapply(tasks, `[[`, "metrics")
  stale <- dl_stale_tasks(tasks)
  m5 <- dl_rbind_fill(lapply(tasks, `[[`, "m5"))
  res <- dl_analyse(results, m5, analysis_dir, set = set, expected = expected, stale = stale)
  if (isTRUE(res$complete)) print(res$verdict) else {
    cat("INCOMPLETE:", nrow(res$problems), "problems; no decision table and no verdict written\n")
    print(table(res$problems$problem))
  }
  cat("written", analysis_dir, "\n")
} else stop("mode must be task or collect", call. = FALSE)
