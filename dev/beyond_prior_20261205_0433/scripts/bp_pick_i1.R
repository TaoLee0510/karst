# The 10 data sets of the identity check I1 on the HPC (condition C3): at least 3 whose stored driver-study fit
# (HPC production) has convergence code 1, named ones among them, both timings, driver and control, sparse and
# main depth. A0 rows for all 10, A1 rows for the driver ones. Reads the driver study's stored fits (fetched HPC
# fits, read only) and this study's task tables. Writes results/step1/identity/i1_datasets.tsv and i1_rows.tsv.
#   Rscript scripts/bp_pick_i1.R
script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
study <- normalizePath(file.path(dirname(script), ".."))
drv <- normalizePath(file.path(study, "..", "driver_landscape_20261204_1610"))
tasks <- utils::read.delim(file.path(study, "results", "step1", "tasks_tbd_base_b1.tsv"), stringsAsFactors = FALSE)
code_of <- function(id, fit_type) {
  f <- file.path(drv, "results", "step1", "fits", fit_type, paste0(id, ".rds"))
  if (!file.exists(f)) return(NA_integer_)
  x <- readRDS(f)
  if (is.null(x$extract)) NA_integer_ else as.integer(x$extract$convergence)
}
seconds_of <- function(id, fit_type) {
  f <- file.path(drv, "results", "step1", "fits", fit_type, paste0(id, ".rds"))
  if (!file.exists(f)) NA_real_ else readRDS(f)$seconds
}
ids <- unique(tasks$dataset_id)
info <- do.call(rbind, lapply(ids, function(id) {
  r <- tasks[tasks$dataset_id == id & tasks$config == "A0", ][1L, ]
  data.frame(dataset_id = id, role = r$role, timing = r$timing, landscape = r$landscape,
             code_default = code_of(id, "karst_default"),
             code_known = if (r$role == "driver") code_of(id, "karst_known") else NA_integer_,
             seconds = seconds_of(id, "karst_default"), stringsAsFactors = FALSE)
}))
info$any_code1 <- (info$code_default %in% 1L) | (info$code_known %in% 1L)
named <- c("drv_L10_a_A3_T50_main", "drv_L01_b_A0_d19_d33_main", "drv_L01_a_A1_T50_main")
stopifnot(all(named %in% info$dataset_id))
set.seed(20261205)
cheap <- info[is.finite(info$seconds) & info$seconds < 200, ]     # keep the replay short
pick <- named
pick <- c(pick, sample(setdiff(cheap$dataset_id[cheap$any_code1], pick), 2L))                         # two more with code 1
pick <- c(pick, sample(cheap$dataset_id[!cheap$any_code1 & cheap$role == "driver" & cheap$timing == "a"], 2L))
pick <- c(pick, sample(cheap$dataset_id[!cheap$any_code1 & cheap$role == "driver" & cheap$timing == "b"], 2L))
pick <- c(pick, sample(cheap$dataset_id[!cheap$any_code1 & cheap$role == "control"], 10L - length(pick)))
sel <- info[match(pick, info$dataset_id), ]
stopifnot(nrow(sel) == 10L, anyDuplicated(sel$dataset_id) == 0L, sum(sel$any_code1) >= 3L)
dir.create(file.path(study, "results", "step1", "identity"), showWarnings = FALSE)
utils::write.table(sel, file.path(study, "results", "step1", "identity", "i1_datasets.tsv"), sep = "\t", quote = FALSE, row.names = FALSE, na = "NA")
rows <- tasks[tasks$dataset_id %in% sel$dataset_id & tasks$config %in% c("A0", "A1"), c("row", "dataset_id", "config", "array", "task_id")]
rows <- rows[order(rows$row), ]
utils::write.table(rows, file.path(study, "results", "step1", "identity", "i1_rows.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
cat("I1:", nrow(sel), "data sets,", sum(sel$any_code1), "with code 1;", nrow(rows), "fits (rows of tasks_tbd_base_b1.tsv):", paste(rows$row, collapse = ","), "\n")
