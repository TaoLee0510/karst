# kn_split_guard_check.R -- static check for the split guard (package A4-G, condition C3 of G-A).
#
# Finds every R script under the given folders that reads populations or data sets and does not call the
# split guard, and reports them. A script "reads populations or data sets" when, after comments and string-free
# comment tails are removed, it
#   (a) names one of the design or task tables (populations.tsv, datasets.tsv, datasets_bias.tsv,
#       tasks_populations*, tasks_datasets*), or
#   (b) uses an id vocabulary (population_id, dataset_id, bias_dataset_id, fair_dataset_id, pop_file, pop_root,
#       pop_stem, dataset_file) together with a reader (readRDS, read_rds, readLines, read.delim, read.table,
#       read.csv, fread, scan, load()).
# A script "calls the guard" when it calls kn_split_guard_start( or kn_split_guard_install( (the run-time hook).
# kn_dev_rows( alone does not count: it cuts a table but does not stop a read of an id file.
# Scripts that only define the guard (kn_split_guard.R, this file, tests) are skipped by exact name.
#
# Usage:
#   Rscript R/kn_split_guard_check.R <folder-or-file> [<folder-or-file> ...] [--exclude PATH]...
#   Exit 0 = every reading script calls the guard; 1 = at least one does not; 2 = usage error.
# From R:
#   source("R/kn_split_guard_check.R"); r <- kn_split_guard_static_check("R"); r$unguarded
# Limits: text match only (a script that reads through a path built in another file is not seen; the run-time
# guard is the second layer). Only *.R and *.r files are scanned.

.KSG_CHECK_SKIP <- c("kn_split_guard.R", "kn_split_guard_check.R", "test_kn_split_guard.R")

# Removes comments: from an unquoted # to the end of the line.
.ksgc_strip <- function(lines) {
  vapply(lines, function(l) {
    ch <- strsplit(l, "", fixed = TRUE)[[1L]]
    q <- ""; esc <- FALSE
    for (i in seq_along(ch)) {
      c1 <- ch[i]
      if (nzchar(q)) {
        if (esc) esc <- FALSE else if (c1 == "\\") esc <- TRUE else if (c1 == q) q <- ""
      } else if (c1 == "\"" || c1 == "'" || c1 == "`") q <- c1
      else if (c1 == "#") return(paste(ch[seq_len(i - 1L)], collapse = ""))
    }
    l
  }, "", USE.NAMES = FALSE)
}

.KSGC_TABLE_RE <- "(populations|datasets|datasets_bias)\\.tsv|tasks_populations|tasks_datasets"
.KSGC_ID_RE <- "\\b(population_id|dataset_id|bias_dataset_id|fair_dataset_id|pop_file|pop_root|pop_stem|dataset_file)\\b"
.KSGC_READER_RE <- "\\b(readRDS|read_rds|readLines|read\\.delim2?|read\\.table|read\\.csv2?|fread|scan)\\s*\\(|\\bload\\s*\\("
.KSGC_GUARD_RE <- "\\bkn_split_guard_(start|install)\\s*\\("

# Returns a data frame: file, reads (TRUE/FALSE), reason, guarded (TRUE/FALSE).
kn_split_guard_scan_file <- function(path) {
  lines <- tryCatch(readLines(path, warn = FALSE), error = function(e) character(0))
  txt <- paste(.ksgc_strip(lines), collapse = "\n")
  by_table <- grepl(.KSGC_TABLE_RE, txt, perl = TRUE)
  by_id <- grepl(.KSGC_ID_RE, txt, perl = TRUE) && grepl(.KSGC_READER_RE, txt, perl = TRUE)
  data.frame(file = path, reads = by_table || by_id,
             reason = if (by_table) "names a population/data-set table" else if (by_id) "id vocabulary with a reader" else "",
             guarded = grepl(.KSGC_GUARD_RE, txt, perl = TRUE), stringsAsFactors = FALSE)
}

kn_split_guard_static_check <- function(paths, exclude = character(0)) {
  files <- unlist(lapply(paths, function(p) {
    if (dir.exists(p)) list.files(p, pattern = "\\.[Rr]$", recursive = TRUE, full.names = TRUE) else if (file.exists(p)) p else character(0)
  }))
  files <- files[!(basename(files) %in% .KSG_CHECK_SKIP)]
  if (length(exclude)) files <- files[!(normalizePath(files, mustWork = FALSE) %in% normalizePath(exclude, mustWork = FALSE))]
  files <- sort(unique(files))
  res <- if (length(files)) do.call(rbind, lapply(files, kn_split_guard_scan_file))
         else data.frame(file = character(0), reads = logical(0), reason = character(0), guarded = logical(0))
  list(scanned = nrow(res), readers = sum(res$reads), guarded = sum(res$reads & res$guarded),
       unguarded = res$file[res$reads & !res$guarded], table = res)
}

.ksgc_main <- function(argv) {
  ex <- character(0); paths <- character(0); i <- 1L
  while (i <= length(argv)) {
    if (argv[i] == "--exclude") { if (i == length(argv)) { cat("usage: --exclude needs a path\n"); return(2L) }; ex <- c(ex, argv[i + 1L]); i <- i + 2L }
    else { paths <- c(paths, argv[i]); i <- i + 1L }
  }
  if (!length(paths)) { cat("usage: Rscript kn_split_guard_check.R <folder-or-file>... [--exclude PATH]...\n"); return(2L) }
  r <- kn_split_guard_static_check(paths, ex)
  cat(sprintf("kn_split_guard_check: scanned %d R file(s); %d read populations or data sets; %d call the guard; %d do not\n",
              r$scanned, r$readers, r$guarded, length(r$unguarded)))
  for (f in r$unguarded) cat("  NO GUARD: ", f, " (", r$table$reason[r$table$file == f], ")\n", sep = "")
  if (length(r$unguarded)) 1L else 0L
}

.ksgc_args <- commandArgs(trailingOnly = FALSE)
.ksgc_self <- sub("^--file=", "", .ksgc_args[grep("^--file=", .ksgc_args)])
if (!interactive() && length(.ksgc_self) == 1L && basename(.ksgc_self) == "kn_split_guard_check.R") {
  quit(status = .ksgc_main(commandArgs(trailingOnly = TRUE)))
}
