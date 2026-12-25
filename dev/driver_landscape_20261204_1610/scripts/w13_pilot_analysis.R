# W1.3 end to end on the pilot: the 10 pilot data sets and their W0.5 fits
# (KARST default, alfak; no "driver known" fit exists, so it is missing)
# through every step of the analysis chain, to show that the chain runs.
# The pilot has far too few landscapes for a verdict; that is expected.
#
#   Rscript scripts/w13_pilot_analysis.R [--no-m5]
#
# The W0.5 fit files hold no KARST fit extract. Where W1.1's gate run saved
# the same fit through dl_karst_fit() (checks/out/w11/base_unset/<id>.rds,
# read only) and its predictions are identical() to the pilot's, its extract
# is used, so that M3 and KARST's M5 can be shown; pilot_extracts.tsv lists
# which. Output: results/pilot/analysis/ (TSV tables, index.tsv) and
# results/pilot/analysis/run_log.tsv (timings, including M5's cost).

study <- normalizePath(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), ".."))
Sys.setenv(DL_STUDY = study)
.libPaths(c(file.path(study, "lib_base"), .libPaths()))  # karst namespace, for M5's check of KARST rates
for (f in c("dl_landscape.R", "dl_design.R", "dl_generate.R", "dl_score.R", "dl_edges.R", "dl_forecast.R", "dl_analyse.R")) {
  source(file.path(study, "R", f))
}
run_m5 <- !"--no-m5" %in% commandArgs(TRUE)
out_dir <- file.path(study, "results", "pilot", "analysis")
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

dataset_dir <- file.path(study, "results", "pilot", "datasets")
fit_index <- dl_fit_index_pilot(file.path(study, "results", "pilot", "fits"))
w11_dir <- file.path(study, "checks", "out", "w11", "base_unset")
extract_log <- data.frame(dataset_id = character(), extract = character(), stringsAsFactors = FALSE)
override <- list(karst_default = function(id, raw) {
  path <- file.path(w11_dir, paste0(id, ".rds"))
  if (!file.exists(path)) {
    extract_log[nrow(extract_log) + 1L, ] <<- list(id, "none: no W1.1 run of this data set")
    return(NULL)
  }
  w <- readRDS(path)$wrapper
  if (!identical(w$prediction, raw$prediction)) {
    extract_log[nrow(extract_log) + 1L, ] <<- list(id, "none: W1.1 predictions differ from the pilot's")
    return(NULL)
  }
  extract_log[nrow(extract_log) + 1L, ] <<- list(id, "W1.1 gate run (identical predictions)")
  w$extract
})

files <- sort(list.files(dataset_dir, pattern = "\\.rds$", full.names = TRUE))
load_dataset <- function(id) readRDS(file.path(dataset_dir, paste0(id, ".rds")))
results <- list()
m5 <- list()
timing <- list()
for (path in files) {
  ds <- readRDS(path)
  id <- ds$dataset_id
  t0 <- proc.time()[["elapsed"]]
  fits <- dl_load_fits(id, fit_index, methods = dl_methods_for(ds), extract_override = override)
  control <- NULL
  control_fits <- NULL
  if (identical(ds$role, "driver")) {
    control <- load_dataset(ds$control_id)
    control_fits <- dl_load_fits(ds$control_id, fit_index, methods = c("karst_default", "alfak"), extract_override = override)
  }
  results[[id]] <- dl_dataset_metrics(ds, fits, control, control_fits, set = "pilot")
  t1 <- proc.time()[["elapsed"]]
  row <- data.frame(dataset_id = id, metrics_seconds = t1 - t0, m5_seconds = NA_real_, m5_build_seconds = NA_real_,
                    n_list = NA_integer_, steps = NA_integer_, stringsAsFactors = FALSE)
  if (run_m5) {
    f <- dl_forecast_task(ds, fits)
    m5[[id]] <- f
    row$m5_seconds <- proc.time()[["elapsed"]] - t1
    row$m5_build_seconds <- attr(f, "build_seconds")
    row$n_list <- f$n_list[1]
    row$steps <- f$steps[1]
  }
  timing[[id]] <- row
  cat(sprintf("%s: metrics %.1f s, M5 %s s\n", id, row$metrics_seconds, format(round(row$m5_seconds, 1))))
}
m5_table <- if (run_m5) dl_rbind_fill(m5) else NULL
# The pilot's own expected list (ruling S1): KARST default and alfak for each
# of the 10 data sets; there is no "driver known" pilot fit.
pilot_rows <- do.call(rbind, lapply(results, function(r) r$info[c("dataset_id", "role")]))
expected <- dl_expected_fits(pilot_rows, fit_types = c("karst_default", "alfak"))
res <- dl_analyse(results, m5_table, out_dir, set = "pilot", expected = expected)
if (!isTRUE(res$complete)) stop("the pilot is incomplete: see ", file.path(out_dir, "INCOMPLETE.md"), call. = FALSE)
utils::write.table(do.call(rbind, timing), file.path(out_dir, "run_log.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
utils::write.table(unique(extract_log), file.path(out_dir, "pilot_extracts.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
print(res$verdict)
print(res$decision[res$decision$analysis == "main", c("timing", "effect", "test", "n_datasets_used", "def_all_n", "def_all_median", "class")])
cat("written", out_dir, "\n")
