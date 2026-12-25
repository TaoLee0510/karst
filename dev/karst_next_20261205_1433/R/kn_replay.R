# kn_replay.R -- the replay gate of C7 (PLAN.md 7.4): at least 2% of the populations regenerated and compared.
#
#   Rscript R/kn_replay.R pick TABLE          picks rows of TABLE (default stratum: set x generator x rate), writes
#                                             <KN_OUT>/replay/<stem>_rows.tsv and <stem>_array.txt (a Slurm --array list)
#   Rscript R/kn_replay.R compare TABLE       compares each replica (<KN_OUT>/<stem>_replay/) with production
#                                             (<KN_OUT>/<stem>/), writes <KN_OUT>/replay/<stem>_compare.tsv, _verdict.txt
# The replicas are made by `kn_population_task.R TABLE ROW --replay` (hpc/submit.sh replay). The pick is seeded from
# kn_seed("replay_pick|<stem>"): max(1, ceiling(2% of the stratum)) per stratum. Compare: snapshots, passages,
# missing days, record days, digests identical; timeline within abs 1e-10 or rel 1e-8; same code hash (it covers the simulators' sources, the R helpers and the task script).
# An absent replica or production file is a failure. PASS only if every row passes.
args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 2L || !args[[1L]] %in% c("pick", "compare")) stop("usage: kn_replay.R pick|compare TABLE", call. = FALSE)
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
source(file.path(KN_STUDY, "R", "kn_tables_lib.R"))   # kn_seed needs only digest: no simulator is loaded here
dir.create(KN_OUT, recursive = TRUE, showWarnings = FALSE)
table_file <- file.path(KN_STUDY, args[[2L]])
source(file.path(KN_STUDY, "R", "kn_tables_v4.R"))   # kt_dry_prefix
stem <- paste0(kt_dry_prefix(dirname(table_file)), sub("[.]tsv$", "", basename(table_file)))
tab <- utils::read.delim(table_file, stringsAsFactors = FALSE)
rdir <- file.path(KN_OUT, "replay"); dir.create(rdir, recursive = TRUE, showWarnings = FALSE)
compress <- function(x) { x <- sort(x); r <- split(x, cumsum(c(1, diff(x) != 1))); paste(vapply(r, function(v) if (length(v) == 1) as.character(v) else paste0(v[1], "-", v[length(v)]), ""), collapse = ",") }
if (args[[1L]] == "pick") {
  if (file.exists(file.path(rdir, paste0(stem, "_rows.tsv")))) stop("a pick exists already: ", rdir, call. = FALSE)
  set.seed(kn_seed(paste0("replay_pick|", stem)))
  strata <- split(tab$task, c(list(tab$set, tab$generator), if ("rate_id" %in% names(tab)) list(tab$rate_id)), drop = TRUE)   # set x generator x rate (version 4.1: every literature level and the r1 control is replayed)
  pick <- unlist(lapply(strata, function(ids) sort(ids[sample.int(length(ids), max(1L, ceiling(0.02 * length(ids))))])), use.names = FALSE)   # sample.int: a stratum of one id is not read as 1:id
  stopifnot(length(pick) >= ceiling(0.02 * nrow(tab)), !anyDuplicated(pick), all(unique(tab$generator) %in% tab$generator[tab$task %in% pick]))
  kt_write_tsv(tab[tab$task %in% pick, c("task", "population_id", "set", "generator", "split")], file.path(rdir, paste0(stem, "_rows.tsv")))
  writeLines(compress(pick), file.path(rdir, paste0(stem, "_array.txt")))
  cat(sprintf("replay pick: %d of %d populations (%.2f%%); array %s\n", length(pick), nrow(tab), 100 * length(pick) / nrow(tab), compress(pick)))
} else {
  rows <- utils::read.delim(file.path(rdir, paste0(stem, "_rows.tsv")), stringsAsFactors = FALSE)
  close <- function(a, b) {
    if (!identical(dim(a), dim(b)) || !identical(names(a), names(b))) return(FALSE)
    for (v in names(a)) {
      x <- a[[v]]; y <- b[[v]]
      if (is.character(x)) { if (!identical(x, y)) return(FALSE); next }
      if (!identical(is.na(x), is.na(y))) return(FALSE)
      ok <- !is.na(x); d <- abs(x[ok] - y[ok])
      if (any(d > 1e-10 & d > 1e-8 * pmax(abs(x[ok]), abs(y[ok])))) return(FALSE)
    }
    TRUE
  }
  res <- do.call(rbind, lapply(seq_len(nrow(rows)), function(i) {
    id <- rows$population_id[i]; g <- rows$generator[i]
    fp <- file.path(KN_OUT, stem, g, paste0(id, ".rds")); fr <- file.path(KN_OUT, paste0(stem, "_replay"), g, paste0(id, ".rds"))
    if (!file.exists(fp) || !file.exists(fr)) return(data.frame(population_id = id, item = "files", equal = FALSE, note = "production or replica missing"))
    a <- readRDS(fp); b <- readRDS(fr)
    it <- list(snapshots = identical(a$snapshots, b$snapshots), passages = identical(a$passages, b$passages),
               missing_days = identical(a$missing_days, b$missing_days), record_days = identical(a$record_days, b$record_days),
               digests = identical(a$digests, b$digests), timeline = close(a$timeline, b$timeline),
               landscape = identical(a$landscape, b$landscape), code_hash = identical(a$code_hash, b$code_hash))
    data.frame(population_id = id, item = names(it), equal = unlist(it), note = "")
  }))
  kt_write_tsv(res, file.path(rdir, paste0(stem, "_compare.tsv")))
  ok <- all(res$equal)
  writeLines(if (ok) "PASS" else paste0("FAIL: ", paste(unique(res$population_id[!res$equal]), collapse = ", ")), file.path(rdir, paste0(stem, "_verdict.txt")))
  cat(sprintf("replay compare: %d populations, %s\n", nrow(rows), if (ok) "PASS" else "FAIL"))
  if (!ok) quit(status = 1L)
}
