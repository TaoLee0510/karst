# Makes the timing table of the resource report from finished results (R/kn_resources.R reads it).
#   Rscript R/kn_timing.R population|dataset RESULTS_FOLDER OUT.tsv      (RESULTS_FOLDER under KN_OUT, e.g. pilot_populations)
# population: the pilot populations' seconds and peak memory (also written by kn_pilot_report.R as pilot/<stem>/timing.tsv);
# dataset: the data sets' seconds and peak memory. The timing of the first pilot's estimate may rest on the dry run on the Mac: say so in CORES_SOURCE.
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
source(file.path(KN_STUDY, "R", "kn_tables_lib.R")); source(file.path(KN_STUDY, "R", "kn_resources.R"))
a <- commandArgs(TRUE); if (length(a) != 3L || !a[1L] %in% c("population", "dataset")) stop("usage: kn_timing.R population|dataset RESULTS_FOLDER OUT.tsv", call. = FALSE)
x <- if (a[1L] == "population") kn_pilot_timing(file.path(KN_OUT, a[2L])) else kn_dataset_timing(file.path(KN_OUT, a[2L]))
kt_write_tsv(x, if (grepl("^/", a[3L])) a[3L] else file.path(KN_OUT, a[3L])); cat(sprintf("timing: %d rows\n", nrow(x)))
