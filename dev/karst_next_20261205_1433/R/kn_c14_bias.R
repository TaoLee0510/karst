# kn_c14_bias.R -- check C14, the environment (BIAS_ARM.md 11): 20 fair data-set tasks of the development half are run again by the bias array's script and environment into a
# FRESH results root and must give files identical in content to the fair array's.
#
#   Rscript R/kn_c14_bias.R pick FRESH_ROOT      writes <FRESH_ROOT>/c14_rows.tsv and c14_array.txt (the 20 `dataset_task` numbers of design/tables/datasets.tsv). Nothing is written into the main
#                                                results root: the fresh root (made by hpc/c14_bias.sh prepare, inside the study folder) holds them.
#   Rscript R/kn_c14_bias.R compare FRESH_ROOT   compares <FRESH_ROOT>/datasets/<generator>/<id>.rds with <KN_OUT>/datasets/... (content; timing fields left out); writes <FRESH_ROOT>/c14_verdict.txt
# The 20 rows: development rows of the two designs of the arm (T2-i1-d2, T2-i2-d2), evenly spaced in the order of the table (no random number is drawn, so no new key). The fresh root
# links the population folder; its KN_EXTRA_ALLOWED holds the main results root (read only), as for the replay gate (hpc/c14_bias.sh, hpc/submit_bias.sh --c14).
args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 2L || !(args[[1L]] %in% c("pick", "compare"))) stop("usage: kn_c14_bias.R pick FRESH_ROOT | compare FRESH_ROOT", call. = FALSE)
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
source(file.path(KN_STUDY, "R", "kn_tables_lib.R")); source(file.path(KN_STUDY, "R", "kn_bias_lib.R"))
tab <- utils::read.delim(file.path(KN_STUDY, "design", "tables", "datasets.tsv"), stringsAsFactors = FALSE)
root <- normalizePath(args[[2L]], mustWork = TRUE)
if (args[[1L]] == "pick") {
  d <- tab[tab$split == "development" & tab$design_id %in% KB$designs, ]
  pick <- d[unique(round(seq(1, nrow(d), length.out = 20))), c("dataset_task", "dataset_id", "generator", "rate_id", "design_id")]
  stopifnot(nrow(pick) == 20L)
  stopifnot(!identical(root, normalizePath(KN_OUT)))
  kt_write_tsv(pick, file.path(root, "c14_rows.tsv")); writeLines(paste(sort(pick$dataset_task), collapse = ","), file.path(root, "c14_array.txt"))
  cat("C14 pick: 20 fair development rows; array", paste(sort(pick$dataset_task), collapse = ","), "\n")
} else {
  rows <- utils::read.delim(file.path(root, "c14_rows.tsv"), stringsAsFactors = FALSE)
  skip <- c("seconds", "startup_seconds", "seconds_process", "peak_memory_mb")
  res <- do.call(rbind, lapply(seq_len(nrow(rows)), function(i) {
    f1 <- file.path(KN_OUT, "datasets", rows$generator[i], paste0(rows$dataset_id[i], ".rds")); f2 <- file.path(root, "datasets", rows$generator[i], paste0(rows$dataset_id[i], ".rds"))
    if (!file.exists(f1) || !file.exists(f2)) return(data.frame(dataset_id = rows$dataset_id[i], equal = FALSE, note = "fair or fresh file missing"))
    a <- readRDS(f1); b <- readRDS(f2); nm <- setdiff(union(names(a), names(b)), skip)
    data.frame(dataset_id = rows$dataset_id[i], equal = all(vapply(nm, function(f) identical(a[[f]], b[[f]]), TRUE)), note = "")
  }))
  kt_write_tsv(res, file.path(root, "c14_compare.tsv"))
  ok <- all(res$equal) && nrow(res) == 20L
  writeLines(if (ok) "PASS" else paste0("FAIL: ", paste(res$dataset_id[!res$equal], collapse = ", ")), file.path(root, "c14_verdict.txt"))
  cat(sprintf("C14 compare: %d data sets, %s\n", nrow(res), if (ok) "PASS" else "FAIL")); if (!ok) quit(status = 1L)
}
