# SL4: every finished ORIGINAL ABM-alfak lit4 result (old folder, read only) against its fast copy (SIDE/pilot_rate_lit): identical() only.
SIDE <- Sys.getenv("SL_SIDE"); OLD <- Sys.getenv("SL_OLD")
fast_dir <- file.path(SIDE, "pilot_rate_lit", "abm_alfak")
orig <- c(Sys.glob(file.path(OLD, "results", "pilot_rate_lit", "abm_alfak", "*__lit4.rds")), Sys.glob(file.path(OLD, "results", "pilot_rate_probe", "abm_alfak", "*__lit4.rds")))
orig <- orig[file.exists(paste0(orig, ".run.tsv"))]
cat("finished original lit4 results:", length(orig), "\n")
for (o in orig) {
  f <- file.path(fast_dir, basename(o))
  if (!file.exists(paste0(f, ".run.tsv"))) { cat(basename(o), "\tfast copy not finished\n"); next }
  a <- readRDS(o); b <- readRDS(f)
  cat(sprintf("%s\tsnapshots=%s\tpassages=%s\tmissing_days=%s\tALL=%s\n", sub("[.]rds$", "", basename(o)), identical(a$snapshots, b$snapshots), identical(a$passages, b$passages),
              identical(a$missing_days, b$missing_days), identical(a$snapshots, b$snapshots) && identical(a$passages, b$passages) && identical(a$missing_days, b$missing_days)))
}
