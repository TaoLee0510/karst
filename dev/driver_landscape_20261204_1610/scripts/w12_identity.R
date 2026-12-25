# W1.2 part B4, identity with the pilot.  Rscript scripts/w12_identity.R prepare | compare
# The pilot's fits were made by the benchmark's stt_run_method() (seed key own_fit|<id>|...). The runner's
# KARST fit (dl_karst_fit through scripts/run_task.R) must give the identical prediction on the same data
# set, hence with the same key and the same seed. prepare: checks that the step-1 file of the data set is
# the pilot's (identical object) and writes one-row task tables into results/step1/identity/.
# compare: compares the runner's prediction with the pilot's with identical().
script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
study <- normalizePath(file.path(dirname(script), ".."))
mode <- commandArgs(TRUE)[1L]
id <- "drv_L01_a_A3_T50_main"
dir <- file.path(study, "results", "step1", "identity")
manifest <- utils::read.delim(file.path(study, "results", "step1", "manifest.tsv"), stringsAsFactors = FALSE)
m <- manifest[manifest$dataset_id == id, ]
if (mode == "prepare") {
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  a <- readRDS(file.path(study, "results", "pilot", "datasets", paste0(id, ".rds")))
  b <- readRDS(file.path(study, m$file))
  cat("step-1 data set identical() to the pilot's:", identical(a, b), "\n")
  stopifnot(identical(a, b))
  for (ft in c("karst_default", "alfak")) {
    tab <- data.frame(row = 1L, dataset_id = id, file = m$file, fit_type = ft, observed = m$observed_karyotypes, sha256 = m$sha256,
                      set = m$set, role = m$role, interval = m$interval, stringsAsFactors = FALSE)
    utils::write.table(tab, file.path(dir, sprintf("tasks_%s.tsv", ft)), sep = "\t", quote = FALSE, row.names = FALSE)
  }
} else if (mode == "compare") {
  pilot_name <- c(karst_default = "karst_sparse_joint_balance", alfak = "alfak_minobs20")
  for (ft in names(pilot_name)) {
    p <- readRDS(file.path(study, "results", "pilot", "fits", sprintf("%s__%s.rds", id, pilot_name[[ft]])))
    r <- readRDS(file.path(dir, "results", "step1", "fits", ft, paste0(id, ".rds")))
    cat(sprintf("%-14s status %s / %s; prediction identical(): %s; detail identical(): %s; same row order: %s\n", ft, p$status, r$status,
                identical(p$prediction, r$prediction), identical(p$detail, r$detail), identical(p$prediction$karyotype, r$prediction$karyotype)))
    if (!identical(p$prediction, r$prediction)) {
      d <- abs(p$prediction$fitness - r$prediction$fitness); cat("  max |fitness difference|:", max(d, na.rm = TRUE), "\n")
    }
    if (!is.null(r$prediction_forecast)) cat("  prediction_forecast rows:", nrow(r$prediction_forecast), "; extra karyotypes:", r$n_forecast_extra,
                                              "; no NA fitness in the forecast table:", !anyNA(r$prediction_forecast$fitness), "; seconds pilot / runner:", round(p$seconds, 1), "/", round(r$seconds, 1), "\n")
    prov <- readRDS(file.path(dir, "results", "step1", "fits", ft, paste0(id, ".prov.rds")))
    cat("  task key:", prov$task_info$task_key, "\n  task seed:", prov$task_info$task_seed, " stages:", paste(names(prov$task_info$stages), prov$task_info$stages, collapse = ", "), "\n")
  }
}
