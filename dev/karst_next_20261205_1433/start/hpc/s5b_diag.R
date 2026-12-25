# s5b_diag.R -- S5b-R: why do some development bias data sets have neither a method file nor a skip record? (diagnosis, development split only)
#   kn_rscript start/hpc/s5b_diag.R
# Input (written by start/hpc/s5b_score.sh): ${KN_OUT}/start/{expected_bias,have_method_bias,skipped_bias}.txt. The ids with none of the three are looked up in design/tables/datasets_bias.tsv (development rows only,
# the script stops on a sealed row) and each data-set file is opened to read ONLY: whether `counts` exists and has two columns, and the field bias$status (no label, no count, no truth).
# Output: ${KN_OUT}/start/diag_missing_skip.tsv (one row per id) and, for the ids whose file has no usable `counts` (the runner's own skip rule), ${KN_OUT}/start/method_bias/skipped_recovered_diag.tsv
# (dataset_id, reason = "no counts"), the record that the method runner's per-second skip file lost. Ids that have counts are not recorded as skipped (they are reported).
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
study <- Sys.getenv("KN_STUDY"); out <- Sys.getenv("KN_OUT")
source(file.path(study, "R", "kn_boot_guard.R"))
O <- file.path(out, "start")
rd <- function(f) if (file.exists(f)) readLines(f) else character(0)
exp <- rd(file.path(O, "expected_bias.txt")); have <- rd(file.path(O, "have_method_bias.txt")); skp <- rd(file.path(O, "skipped_bias.txt"))
ids <- setdiff(exp, union(have, skp))
tb <- utils::read.delim(file.path(study, "design", "tables", "datasets_bias.tsv"), stringsAsFactors = FALSE)
stopifnot(all(ids %in% tb$bias_dataset_id)); tb <- tb[match(ids, tb$bias_dataset_id), ]
if (any(tb$split != "development")) stop("a sealed row among the ids: stop", call. = FALSE)
cat(sprintf("expected %d, with method file %d, recorded skipped %d, with neither %d\n", length(exp), length(have), length(skp), length(ids)))
res <- do.call(rbind, lapply(seq_len(nrow(tb)), function(i) {
  f <- file.path(out, "datasets_bias", tb$split[i], tb$generator[i], paste0(tb$bias_dataset_id[i], ".rds"))
  if (!file.exists(f)) return(data.frame(dataset_id = tb$bias_dataset_id[i], level = tb$bias_level[i], rate_id = tb$rate_id[i], file = FALSE, has_counts = NA, ncol = NA_integer_, status = NA_character_, stringsAsFactors = FALSE))
  d <- readRDS(f); cn <- d[["counts"]]
  data.frame(dataset_id = tb$bias_dataset_id[i], level = tb$bias_level[i], rate_id = tb$rate_id[i], file = TRUE, has_counts = !is.null(cn), ncol = if (is.null(cn)) NA_integer_ else ncol(cn),
             status = if (is.null(d$bias$status)) NA_character_ else d$bias$status, stringsAsFactors = FALSE)
}))
utils::write.table(res, file.path(O, "diag_missing_skip.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
print(table(level = res$level, status = res$status, useNA = "ifany")); print(table(has_counts = res$has_counts, useNA = "ifany")); print(table(rate = res$rate_id))
nocount <- res$file & (is.na(res$has_counts) | !res$has_counts | is.na(res$ncol) | res$ncol != 2L)
rec <- data.frame(dataset_id = res$dataset_id[nocount], reason = "no counts", stringsAsFactors = FALSE)
if (nrow(rec)) utils::write.table(rec, file.path(O, "method_bias", "skipped_recovered_diag.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
cat(sprintf("no usable counts (recorded as skipped): %d; with counts: %d; no file: %d\n", nrow(rec), sum(res$file & !nocount), sum(!res$file)))
