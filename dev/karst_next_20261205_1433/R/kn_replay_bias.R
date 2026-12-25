# kn_replay_bias.R -- the replay of the bias arm, check C12 (BIAS_ARM.md 6.4, 9 point 5, 11 C12). The replay takes DEVELOPMENT rows only.
#
#   Rscript R/kn_replay_bias.R pick TABLE [--n 100] [--split development]     picks rows, writes <KN_OUT>/replay/<stem>_rows.tsv and <stem>_array.txt (a Slurm --array list of bias_task numbers)
#   Rscript R/kn_replay_bias.R compare TABLE [--split development]            compares each replica (<KN_OUT>/<stem>_replay/<split>/...) with production (<KN_OUT>/<stem>/<split>/...), content only
#                                                                              (the timing fields seconds, startup_seconds, seconds_process, peak_memory_mb are left out);
#                                                                              writes <KN_OUT>/replay/<stem>_compare.tsv and _verdict.txt (PASS or FAIL: ...)
# The replicas are made by `kn_dataset_bias_task.R TABLE ROW --replay` (hpc/submit_bias.sh --replay). The pick is seeded from kn_seed("replay_pick|<stem>"), that is
# replay_pick|datasets_bias for the production table. Strata: level x generator x rate. Allocation (the note says "within the strata"): one row of every stratum, the rest of the
# n rows drawn at random from the remaining rows of the split. --split names the dry run's own split ("calibration"); "sealed" is refused here and by the task.
args <- commandArgs(trailingOnly = TRUE)
opt <- function(name, default) { i <- match(name, args); if (is.na(i)) return(default); v <- args[i + 1L]; args <<- args[-c(i, i + 1L)]; v }
n_pick <- as.integer(opt("--n", "100")); split <- opt("--split", "development")
if (length(args) != 2L || !args[[1L]] %in% c("pick", "compare")) stop("usage: kn_replay_bias.R pick|compare TABLE [--n N] [--split SPLIT]", call. = FALSE)
if (identical(split, "sealed")) stop("the replay takes development rows only (BIAS_ARM.md 9, point 5)", call. = FALSE)
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
source(file.path(KN_STUDY, "R", "kn_tables_lib.R"))   # kn_seed needs only digest: no simulator is loaded here
source(file.path(KN_STUDY, "R", "kn_tables_v4.R"))    # kt_dry_prefix
dir.create(KN_OUT, recursive = TRUE, showWarnings = FALSE)
table_file <- file.path(KN_STUDY, args[[2L]])
stem <- paste0(kt_dry_prefix(dirname(table_file)), sub("[.]tsv$", "", basename(table_file)))
tab <- utils::read.delim(table_file, stringsAsFactors = FALSE)
tab <- tab[tab$split == split, ]
stopifnot(nrow(tab) > 0L, !("sealed" %in% tab$split))
rdir <- file.path(KN_OUT, "replay"); dir.create(rdir, recursive = TRUE, showWarnings = FALSE)
compress <- function(x) { x <- sort(x); r <- split(x, cumsum(c(1, diff(x) != 1))); paste(vapply(r, function(v) if (length(v) == 1) as.character(v) else paste0(v[1], "-", v[length(v)]), ""), collapse = ",") }
if (args[[1L]] == "pick") {
  if (file.exists(file.path(rdir, paste0(stem, "_rows.tsv")))) stop("a pick exists already: ", rdir, call. = FALSE)
  n_pick <- min(n_pick, nrow(tab))
  set.seed(kn_seed(paste0("replay_pick|", stem)))
  strata <- split(tab$bias_task, paste(tab$bias_level, tab$generator, tab$rate_id), drop = TRUE)
  first <- vapply(strata, function(ids) ids[sample.int(length(ids), 1L)], 1L)
  pool <- setdiff(tab$bias_task, first)
  more <- if (n_pick > length(first)) pool[sample.int(length(pool), n_pick - length(first))] else integer(0)
  if (length(first) > n_pick) first <- first[sort(sample.int(length(first), n_pick))]
  pick <- sort(unname(c(first, more)))
  stopifnot(length(pick) == n_pick, !anyDuplicated(pick), all(pick %in% tab$bias_task))
  kt_write_tsv(tab[tab$bias_task %in% pick, c("bias_task", "bias_dataset_id", "bias_level", "generator", "rate_id", "split")], file.path(rdir, paste0(stem, "_rows.tsv")))
  writeLines(compress(pick), file.path(rdir, paste0(stem, "_array.txt")))
  cat(sprintf("replay pick: %d of %d %s rows in %d strata (level x generator x rate); array %s\n", length(pick), nrow(tab), split, length(strata), compress(pick)))
} else {
  rows <- utils::read.delim(file.path(rdir, paste0(stem, "_rows.tsv")), stringsAsFactors = FALSE)
  stopifnot(!("sealed" %in% rows$split))
  skip <- c("seconds", "startup_seconds", "seconds_process", "peak_memory_mb")
  res <- do.call(rbind, lapply(seq_len(nrow(rows)), function(i) {
    id <- rows$bias_dataset_id[i]; g <- rows$generator[i]
    fp <- file.path(KN_OUT, stem, rows$split[i], g, paste0(id, ".rds")); fr <- file.path(KN_OUT, paste0(stem, "_replay"), rows$split[i], g, paste0(id, ".rds"))
    if (!file.exists(fp) || !file.exists(fr)) return(data.frame(bias_dataset_id = id, item = "files", equal = FALSE, note = "production or replica missing"))
    a <- readRDS(fp); b <- readRDS(fr)
    nm <- setdiff(union(names(a), names(b)), skip)
    data.frame(bias_dataset_id = id, item = c("fields", nm), equal = c(identical(sort(names(a)), sort(names(b))), vapply(nm, function(f) identical(a[[f]], b[[f]]), TRUE)), note = "")
  }))
  kt_write_tsv(res, file.path(rdir, paste0(stem, "_compare.tsv")))
  ok <- all(res$equal)
  writeLines(if (ok) "PASS" else paste0("FAIL: ", paste(unique(res$bias_dataset_id[!res$equal]), collapse = ", ")), file.path(rdir, paste0(stem, "_verdict.txt")))
  cat(sprintf("replay compare: %d data sets, %s\n", nrow(rows), if (ok) "PASS" else "FAIL"))
  if (!ok) quit(status = 1L)
}
