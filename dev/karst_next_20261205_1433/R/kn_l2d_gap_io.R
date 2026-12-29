# kn_l2d_gap_io.R -- the guarded readers and the setup of plan L2d-GAP. A new file. Every reader needs the split guard: kl2g_guard() is the LAST setup step of a script (rule 1) and
# kn_run2_assert_guard() (through the readers) stops without it. Nothing here scores and no reader touches a truth object: the data set reader returns the counts only.
# Needs, sourced by the caller: R/kn_boot_guard.R (first), R/kn_split_guard.R, R/kn_run2_lib.R, R/kn_l2d_gap_lib.R.

kl2g_guard <- function(study) {
  kn_guard_install(sealed = file.path(study, "isolation", "SEALED.tsv"), allowed = KN_ALLOWED, strict = TRUE)   # readers of the packages loaded above
  kn_split_guard_start()                                                                                         # the LAST setup step
  if (!isTRUE(kn_split_guard_active())) kl2g_defect("the split guard is not active after the setup")
  invisible(TRUE)
}

kl2g_abs <- function(p, study) if (grepl("^/", p)) p else file.path(study, p)
kl2g_missing <- function(msg) stop(structure(class = c("kn_run2_input_missing", "kn_run2_fail", "error", "condition"), list(message = msg, call = NULL, exit = KR2$exit_input_missing)))

# A table with a `split` column: read as text, the development rows only (kn_dev_rows), numbers converted.
kl2g_read_table <- function(f) {
  kn_run2_assert_guard()
  x <- utils::read.delim(f, stringsAsFactors = FALSE, quote = "", comment.char = "", colClasses = "character", na.strings = "NA")
  x <- kn_dev_rows(x)
  for (cn in intersect(c("task", "n_tp"), names(x))) x[[cn]] <- as.integer(x[[cn]])
  for (cn in intersect(c("beta_own", "cutoff_day"), names(x))) x[[cn]] <- as.numeric(x[[cn]])
  x
}
# A table without a `split` column (manifests, node lists, outcome files).
kl2g_read_plain <- function(f) {
  kn_run2_assert_guard()
  hd <- strsplit(readLines(f, n = 1L, warn = FALSE), "\t", fixed = TRUE)[[1L]]
  if ("split" %in% hd) kl2g_defect(sprintf("%s has a `split` column: it must be read through the guard", basename(f)))
  utils::read.delim(f, stringsAsFactors = FALSE, quote = "", comment.char = "", colClasses = "character", na.strings = "NA")
}

# One stored forecast record: the file and its completed run record; the file's sha256 must be its run record's (and `expect_sha`, the sha the stored unit record read, when given).
kl2g_read_record <- function(root, study, method, rate_id, row_id, dataset_id, expect_sha = NA_character_) {
  kn_run2_assert_guard()
  f <- kn_run2_out_file(kl2g_abs(root, study), list(kind = "forecast", method = method, rate_id = rate_id, row_id = row_id))
  rf <- paste0(f, ".run.tsv")
  if (!file.exists(f) || !file.exists(rf)) kl2g_missing(paste0("the stored forecast record is missing or not completed: ", f))
  run <- kn_run2_read_record(rf)
  if (is.na(kn_run2_record_value(run, "status"))) kl2g_missing(paste0("the stored forecast record has no status: ", f))
  sha <- kn_run2_sha256(f)
  if (!identical(sha, kn_run2_record_value(run, "result_sha256"))) kl2g_defect(sprintf("the stored record %s differs from the sha256 of its run file", basename(f)))
  if (!is.na(expect_sha) && !identical(sha, expect_sha)) kl2g_defect(sprintf("the stored record %s differs from the sha256 that the stored unit record read", basename(f)))
  rec <- readRDS(f)
  if (!identical(as.character(rec$dataset_id), dataset_id)) kl2g_defect(sprintf("the record %s holds another data set", basename(f)))
  list(rec = rec, run = run, sha = sha, file = f, node = kn_run2_record_value(run, "node"), data_sha = kn_run2_record_value(run, "cmp:input_sha256:dataset"))
}

# The counts of a data set and nothing else (the data set file also holds targets and truth flags: they are not returned).
kl2g_read_counts <- function(data_root, study, generator, dataset_id) {
  kn_run2_assert_guard()
  f <- file.path(kl2g_abs(data_root, study), "datasets", generator, paste0(dataset_id, ".rds"))
  if (!(file.exists(f) && file.exists(paste0(f, ".run.tsv")))) kl2g_missing(paste0("the data set is missing or has no completed run record: ", f))
  ds <- readRDS(f)
  if (!identical(ds$dataset_id, dataset_id)) kl2g_defect("the data set file holds another data set")
  list(counts = ds$counts, sha = kn_run2_sha256(f))
}

# The stored records that a row reads: K always; T and N for every member but Kfill (Kfill's code path opens neither). `roles`: subset of c("K","T","N").
kl2g_read_sources <- function(row, roles, study) {
  spec <- list(K = list(root = row$k_root, method = "karst", id = row$k_id, sha = row$k_sha),
               T = list(root = row$t_root, method = "ref_true_landscape", id = row$t_id, sha = row$t_sha),
               N = list(root = row$n_root, method = "ref_neutral", id = row$n_id, sha = row$n_sha))
  lapply(stats::setNames(roles, roles), function(r) kl2g_read_record(spec[[r]]$root, study, spec[[r]]$method, row$rate_id, spec[[r]]$id, row$dataset_id, spec[[r]]$sha))
}
# The `sources` table of a result: the three stored records, whether each was opened here, and the sha256 (of a record not opened: the one the stored unit record read).
kl2g_sources_table <- function(row, read) {
  data.frame(role = c("K", "T", "N"), row_id = c(row$k_id, row$t_id, row$n_id),
             sha256 = c(row$k_sha, row$t_sha, row$n_sha), opened = c("K", "T", "N") %in% names(read), stringsAsFactors = FALSE)
}
