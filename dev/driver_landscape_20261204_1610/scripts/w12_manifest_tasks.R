# W1.2: the manifest of the step-1 data sets and the task tables.
#   Rscript scripts/w12_manifest_tasks.R
# Reads the unit records of results/step1/datasets/units and datasets_sens1pct/units; writes
#   results/step1/manifest.tsv                 one row per data set (both sets)
#   results/step1/tasks_<fit_type>.tsv         main set; fit types karst_default, karst_known, alfak
#   results/step1/tasks_<fit_type>_sens1pct.tsv
# Rows are ordered so that the largest data sets (most observed karyotypes) come first.
script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
study <- normalizePath(file.path(dirname(script), ".."))
root <- file.path(study, "results", "step1")
read_units <- function(dir) {
  files <- sort(list.files(file.path(root, dir, "units"), pattern = "\\.rds$", full.names = TRUE))
  do.call(rbind, lapply(files, function(f) { x <- readRDS(f); attr(x, "no_sweep_arms") <- NULL; attr(x, "control_runs") <- NULL; x }))
}
manifest <- rbind(read_units("datasets"), read_units("datasets_sens1pct"))
stopifnot(!anyDuplicated(manifest$dataset_id))
manifest$path <- file.path("results", "step1", manifest$file)
stopifnot(all(file.exists(file.path(study, manifest$path))))
manifest <- manifest[order(manifest$set, manifest$landscape, manifest$timing, manifest$arm, manifest$timepoint_label, manifest$depth), ]
out <- manifest[c("dataset_id", "set", "role", "landscape", "wavelength_class", "timing", "arm", "timepoint_label", "depth",
                  "t0_day", "t1_day", "interval", "control_id", "t1_day_was_moved", "observed_karyotypes",
                  "scored_karyotypes", "path", "sha256", "fingerprint")]
names(out)[names(out) == "path"] <- "file"
utils::write.table(out, file.path(root, "manifest.tsv"), sep = "\t", quote = FALSE, row.names = FALSE, na = "NA")
cat("manifest:", nrow(out), "rows\n")
for (set in c("main", "sens1pct")) {
  m <- out[out$set == set, ]
  for (ft in c("karst_default", "karst_known", "alfak")) {
    x <- if (ft == "karst_known") m[m$role == "driver", ] else m
    x <- x[order(-x$observed_karyotypes, x$dataset_id, method = "radix"), ]
    tab <- data.frame(row = seq_len(nrow(x)), dataset_id = x$dataset_id, file = x$file, fit_type = ft,
                      observed = x$observed_karyotypes, sha256 = x$sha256, set = x$set, role = x$role,
                      interval = x$interval, stringsAsFactors = FALSE)
    f <- file.path(root, sprintf("tasks_%s%s.tsv", ft, if (set == "main") "" else "_sens1pct"))
    utils::write.table(tab, f, sep = "\t", quote = FALSE, row.names = FALSE)
    cat(basename(f), ":", nrow(tab), "tasks\n")
  }
}
