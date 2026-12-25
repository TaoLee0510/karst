# kn_bias_pair_check.R -- check C5: a biased data set and its fair data set have the same second time point and the same targets (BIAS_ARM.md 5.1, 9 point 7, 11 C5).
#
#   Rscript R/kn_bias_pair_check.R TABLE --split SPLIT
#
#   TABLE  design/tables/datasets_bias.tsv (or the dry-run table); SPLIT = development (the pairs are listed in <KN_OUT>/pair_check/<stem>_<split>_pairs.tsv and summarised),
#          sealed (it prints TWO INTEGERS ONLY, "<pairs compared>\t<pairs equal>", and nothing else), or the dry run's own split name (as development).
# A pair is equal when all hold: second_md5 of the bias file equals the digest of the fair file's second column; every entry of targets_md5 equals the digest of the fair file's
# target of that day and depth (entry d<i> of targets[[<day>]] has depth depths[i]; the bias entry is named "<day>|<depth>"); the two sets of entries are the same; and the items
# cmp:population_content_md5 and cmp:designs_md5 of the two run records are equal. A fair file without counts gives the empty set for its second column; a NULL target the empty set.
# Compared: every row of the split with a result file on both sides, whatever its status. Rows are never skipped by status. On any inequality in the sealed split the check stops
# with status 1 after printing the two integers; no sealed file is opened to find the cause (look at development pairs).
args <- commandArgs(trailingOnly = TRUE)
if (!("--split" %in% args) || length(args) != 3L) stop("usage: kn_bias_pair_check.R TABLE --split SPLIT", call. = FALSE)
split <- args[match("--split", args) + 1L]; table_rel <- args[args != "--split" & args != split][1L]
sealed <- identical(split, "sealed")
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
source(file.path(KN_STUDY, "R", "kn_tables_lib.R")); source(file.path(KN_STUDY, "R", "kn_tables_v4.R")); source(file.path(KN_STUDY, "R", "kn_bias_lib.R"))
table_file <- if (startsWith(table_rel, "/")) table_rel else file.path(KN_STUDY, table_rel)   # an absolute path only in tests (KN_EXTRA_ALLOWED)
tab <- utils::read.delim(table_file, stringsAsFactors = FALSE)
pre <- kt_dry_prefix(dirname(table_file)); stem <- paste0(pre, sub("[.]tsv$", "", basename(table_file))); fair_stem <- paste0(pre, "datasets")
tab <- tab[tab$split == split, ]
bias_path <- function(i) file.path(KN_OUT, stem, tab$split[i], tab$generator[i], paste0(tab$bias_dataset_id[i], ".rds"))
fair_path <- function(i) file.path(KN_OUT, fair_stem, tab$generator[i], paste0(tab$fair_dataset_id[i], ".rds"))
rec_items <- function(f) { x <- utils::read.delim(paste0(f, ".run.tsv"), stringsAsFactors = FALSE); stats::setNames(x$value, x$item)[c("cmp:population_content_md5", "cmp:designs_md5")] }
pair <- function(i) {
  b <- readRDS(bias_path(i)); f <- readRDS(fair_path(i))
  second_f <- if (is.null(f$counts)) NULL else stats::setNames(f$counts[, 2L], rownames(f$counts))
  want <- character(0)
  for (d in names(f$targets)) for (j in seq_along(f$depths))
    want[paste0(d, "|", format(f$depths[j], scientific = FALSE, trim = TRUE))] <- kb_cells_md5(f$targets[[d]][[paste0("d", j)]])
  sec <- identical(unname(b$bias$second_md5), kb_cells_md5(second_f))
  tg <- setequal(names(b$bias$targets_md5), names(want)) && all(b$bias$targets_md5[names(want)] == want)
  rc <- identical(unname(rec_items(bias_path(i))), unname(rec_items(fair_path(i)))) && !anyNA(rec_items(bias_path(i)))
  c(second = sec, targets = tg, record = rc)
}
n <- 0L; ok <- 0L; rows <- list()
for (i in seq_len(nrow(tab))) {
  if (!(file.exists(bias_path(i)) && file.exists(paste0(bias_path(i), ".run.tsv")) && file.exists(fair_path(i)) && file.exists(paste0(fair_path(i), ".run.tsv")))) next
  r <- tryCatch(pair(i), error = function(e) c(second = FALSE, targets = FALSE, record = FALSE))
  n <- n + 1L; ok <- ok + as.integer(all(r))
  if (!sealed) rows[[length(rows) + 1L]] <- data.frame(bias_dataset_id = tab$bias_dataset_id[i], second_equal = r[["second"]], targets_equal = r[["targets"]], record_equal = r[["record"]], equal = all(r))
}
if (sealed) {
  cat(sprintf("%d\t%d\n", n, ok))
  if (ok < n) quit(status = 1L)
} else {
  d <- file.path(KN_OUT, "pair_check"); dir.create(d, showWarnings = FALSE, recursive = TRUE)
  if (length(rows)) kt_write_tsv(do.call(rbind, rows), file.path(d, paste0(stem, "_", split, "_pairs.tsv")))
  cat(sprintf("pair check, split %s: %d pairs compared, %d equal (table has %d rows of this split)\n", split, n, ok, nrow(tab)))
  if (length(rows)) { z <- do.call(rbind, rows); if (any(!z$equal)) { cat("not equal:\n"); print(z[!z$equal, ], row.names = FALSE) } }
  if (ok < n || n == 0L) quit(status = 1L)
}
