# R/kn_l2d_a4n_complete.R -- completeness of stage 3, part a, of Amendment 4, line L2d (step L2D_A4_3.1a): the rows of the three tables of a label against its files.
# A new file (no original). PLAN_L2d_AMENDMENT_4_r4.md (e94b7026...), stage 3; the brief's point 6: count, id, seeds, days, landscape hash; it stops when one is missing, doubled or differs.
#
#   Rscript R/kn_l2d_a4n_complete.R LABEL_DIR [--stage main|first]        (LABEL_DIR = results_hpc/l2d/<label>; compute node: hpc/l2d_a4n_job.sh complete)
#   source("R/kn_l2d_a4n_complete.R")                                     (functions only)
#
# Reads: LABEL_DIR/tables/ (the landscape, population, record-day and data-set tables, through the split guard), LABEL_DIR/qual/, populations/, datasets/, truths/.
# Writes: LABEL_DIR/checks/completeness.tsv (expected and found per kind), completeness_problems.tsv, completeness_verdict.txt (line 1 PASS or FAIL). Exit 1 when anything is missing,
# doubled, extra or different. Nothing else is judged here (the qualification gates and the count gate are other jobs).

if (!exists("L2DA4N")) source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_l2d_a4n_settings.R"))

kn_l2d_a4n_dkey <- function(d) format(d, scientific = FALSE, trim = TRUE)
`%||%` <- function(a, b) if (is.null(a)) b else a
# one item of a run record; NA when absent
kn_l2d_a4n_item <- function(rec, item) { v <- rec$value[rec$item == item]; if (length(v) == 1L) as.character(v) else NA_character_ }

# tabs: list(landscapes, populations, record_days, datasets) read through the guard; root: the label's folder. Returns list(counts, problems).
kn_l2d_a4n_completeness <- function(tabs, root, stage = "main") {
  want <- L2DA4N$counts[[stage]]
  if (is.null(want)) stop("unknown stage ", stage, call. = FALSE)
  l <- tabs$landscapes; p <- tabs$populations; ds <- tabs$datasets; rd <- tabs$record_days
  if (identical(stage, L2DA4N$stages[1L])) { l <- l[l$stage == stage, , drop = FALSE]; p <- p[p$stage == stage, , drop = FALSE]; ds <- ds[ds$stage == stage, , drop = FALSE] }
  prob <- list()
  bad <- function(kind, id, what) prob[[length(prob) + 1L]] <<- data.frame(kind = kind, id = id, problem = what, stringsAsFactors = FALSE)
  same <- function(kind, id, name, a, b) if (length(a) != length(b) || !length(a) || anyNA(a) || anyNA(b) || any(as.character(a) != as.character(b))) bad(kind, id, paste("differs:", name))
  counts <- list()
  tally <- function(kind, expected, table_rows, found) counts[[length(counts) + 1L]] <<- data.frame(kind = kind, expected = expected, table_rows = table_rows, found = found, stringsAsFactors = FALSE)
  # ids are unique and the row counts are the stage's
  for (z in list(list("landscape", l$landscape_id, want[["landscapes"]]), list("population", p$population_id, want[["populations"]]), list("dataset", ds$dataset_id, want[["datasets"]]))) {
    for (id in unique(z[[2L]][duplicated(z[[2L]])])) bad(z[[1L]], id, "doubled row")
    if (length(z[[2L]]) != z[[3L]]) bad(z[[1L]], "-", sprintf("%d rows in the table, %d expected", length(z[[2L]]), z[[3L]]))
  }
  if (anyDuplicated(rd$days_id)) bad("record_days", "-", "doubled row")
  lands <- function(id) l[l$landscape_id == id, , drop = FALSE]
  run_rec <- function(f) if (!file.exists(paste0(f, ".run.tsv"))) NULL else utils::read.delim(paste0(f, ".run.tsv"), stringsAsFactors = FALSE)
  seen <- list()
  need <- function(kind, id, f) {          # the result and its completed record; returns the record or NULL
    seen[[kind]] <<- c(seen[[kind]], f)
    if (!file.exists(f)) { bad(kind, id, "file missing"); return(NULL) }
    r <- run_rec(f)
    if (is.null(r)) { bad(kind, id, "no completed run record"); return(NULL) }
    r
  }
  # landscapes: their qualification results
  for (i in seq_len(nrow(l))) {
    x <- l[i, , drop = FALSE]; id <- x$landscape_id
    f <- file.path(root, "qual", paste0(id, "__qual.rds")); r <- need("qual", id, f)
    if (is.null(r)) next
    q <- readRDS(f)
    same("landscape", id, "id", q$landscape_id, id); same("landscape", id, "base seed", q$base_seed, x$base_seed)
    same("landscape", id, "landscape hash", kn_l2d_a4n_item(r, "cmp:table_sha256"), x$table_sha256)
  }
  # populations
  for (i in seq_len(nrow(p))) {
    x <- p[i, , drop = FALSE]; id <- x$population_id; lr <- lands(x$landscape_id)
    f <- file.path(root, "populations", x$generator, paste0(id, ".rds"))
    if (nrow(lr) != 1L) { bad("population", id, "its landscape is not one row of the landscape table"); seen$population <- c(seen$population, f); next }
    same("population", id, "base seed against the landscape table", x$base_seed, lr$base_seed)
    if (is.null(need("population", id, f))) next
    o <- readRDS(f); day <- rd[rd$days_id == x$days_id, , drop = FALSE]
    same("population", id, "id", o$row$population_id, id)
    same("population", id, "base seed", o$row$base_seed, x$base_seed)
    same("population", id, "population seed", o$settings$seed, x$pop_seed)
    same("population", id, "record days", kn_l2d_a4n_dkey(o$record_days), if (nrow(day) == 1L) kn_l2d_a4n_dkey(as.numeric(strsplit(day$record_days, ";", fixed = TRUE)[[1L]])) else NA)
    same("population", id, "end day", max(o$record_days), x$end_day)
    same("population", id, "landscape hash", o$table_sha256, lr$table_sha256)
    same("population", id, "landscape hash of the stored object", o$landscape$table_sha256 %||% o$landscape$background$table_sha256, lr$table_sha256)
  }
  # data sets and truth objects
  for (i in seq_len(nrow(ds))) {
    x <- ds[i, , drop = FALSE]; id <- x$dataset_id; pr <- p[p$population_id == x$population_id, , drop = FALSE]; lr <- lands(x$landscape_id)
    f <- file.path(root, "datasets", x$generator, paste0(id, ".rds")); ft <- file.path(root, "truths", x$generator, paste0(id, "__truth.rds"))
    if (nrow(pr) != 1L || nrow(lr) != 1L) { bad("dataset", id, "its population or landscape is not one row of its table"); seen$dataset <- c(seen$dataset, f); seen$truth <- c(seen$truth, ft); next }
    same("dataset", id, "base seed against the population table", x$base_seed, pr$base_seed)
    d <- NULL
    if (!is.null(need("dataset", id, f))) {
      d <- readRDS(f)
      same("dataset", id, "id", d$dataset_id, id); same("dataset", id, "base seed", d$row$base_seed, x$base_seed); same("dataset", id, "population", d$row$population_id, x$population_id)
      same("dataset", id, "landscape", d$landscape_id, x$landscape_id)
      same("dataset", id, "training days", kn_l2d_a4n_dkey(d$days), kn_l2d_a4n_dkey(kt_num(x$train_days)))
      same("dataset", id, "target days", names(d$targets), kn_l2d_a4n_dkey(kt_num(x$target_days)))
      same("dataset", id, "cutoff day", d$cutoff_day, x$cutoff_day)
    }
    r <- need("truth", id, ft)
    if (is.null(r)) next
    tr <- readRDS(ft)
    same("truth", id, "id", tr$dataset_id, id)
    same("truth", id, "result sha256", kn_run2_sha256(ft), kn_l2d_a4n_item(r, "result_sha256"))
    if (is.null(tr$truth)) {
      if (!identical(tr$status, "error") || (!is.null(d) && !is.null(d$counts))) bad("truth", id, "no truth object though the data set has counts")
    } else {
      same("truth", id, "status", tr$status, "ok")
      same("truth", id, "base seed", tr$truth$base_seed, x$base_seed); same("truth", id, "landscape", tr$truth$landscape_id, x$landscape_id)
      same("truth", id, "landscape hash", tr$truth$table_sha256, lr$table_sha256)
      if (!file.exists(file.path(dirname(ft), paste0(id, "__nodes.tsv")))) bad("truth", id, "node file missing")
    }
  }
  # files without a row (a stage-first check looks at its own rows only, so it skips this)
  if (identical(stage, L2DA4N$stages[length(L2DA4N$stages)])) for (k in list(list("qual", "qual"), list("population", "populations"), list("dataset", "datasets"), list("truth", "truths"))) {
    have <- list.files(file.path(root, k[[2L]]), pattern = "[.]rds$", recursive = TRUE)
    exp <- sub(paste0("^", file.path(root, k[[2L]]), "/"), "", seen[[k[[1L]]]] %||% character(0))
    for (f in setdiff(have, exp)) bad(k[[1L]], f, "a result file without a table row")
  }
  found <- function(kind) sum(file.exists(unique(seen[[kind]] %||% character(0))))
  tally("landscape qualification", want[["landscapes"]], nrow(l), found("qual"))
  tally("population", want[["populations"]], nrow(p), found("population"))
  tally("data set", want[["datasets"]], nrow(ds), found("dataset"))
  tally("truth object", want[["datasets"]], nrow(ds), found("truth"))
  cn <- do.call(rbind, counts)
  list(counts = cn, problems = if (length(prob)) do.call(rbind, prob) else data.frame(kind = character(0), id = character(0), problem = character(0), stringsAsFactors = FALSE))
}

if (sys.nframe() == 0L) {
  args <- commandArgs(trailingOnly = TRUE)
  opt <- function(name, default) { i <- match(paste0("--", name), args); if (is.na(i) || i == length(args)) default else args[i + 1L] }
  if (length(args) < 1L || startsWith(args[[1L]], "--")) stop("usage: kn_l2d_a4n_complete.R LABEL_DIR [--stage main|first]", call. = FALSE)
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
  source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                          # (1) the guard
  suppressPackageStartupMessages(library(digest))
  source(file.path(KN_STUDY, "R", "kn_split_guard.R"))                                      # (2) sources
  source(file.path(KN_STUDY, "R", "kn_tables_lib.R"))
  source(file.path(KN_STUDY, "R", "kn_run2_lib.R"))
  source(file.path(KN_STUDY, "R", "kn_l2d_a4n_tables.R"))                                  # the names of the tables (KL2DC$files)
  root <- args[[1L]]; if (!grepl("^/", root)) root <- file.path(KN_STUDY, root)
  kn_l2d_a4n_assert_out(root)
  outd <- file.path(root, "checks"); vf <- file.path(outd, "completeness_verdict.txt")
  if (file.exists(vf)) stop("an existing output is never overwritten: ", vf, call. = FALSE)
  design_tabs <- Sys.getenv("KN_CPL_DESIGN_DIR", ""); tdir <- if (nzchar(design_tabs)) design_tabs else NULL   # tests point the guard's lookup at synthetic design tables
  kn_split_guard_start(tables_dir = tdir)                                                   # (3) LAST setup step
  tabs <- lapply(KL2DC$files[c("landscapes", "populations", "record_days", "datasets")], function(f) {
    path <- file.path(root, "tables", f)
    if (!file.exists(path)) stop("no table ", path, call. = FALSE)
    kn_split_guard_start(path, tables_dir = tdir)
  })
  res <- kn_l2d_a4n_completeness(tabs, root, opt("stage", L2DA4N$stages[length(L2DA4N$stages)]))
  dir.create(outd, recursive = TRUE, showWarnings = FALSE)
  kt_write_tsv(res$counts, file.path(outd, "completeness.tsv"))
  kt_write_tsv(res$problems, file.path(outd, "completeness_problems.tsv"))
  ok <- !nrow(res$problems)
  lines <- c(if (ok) "PASS" else "FAIL", sprintf("%s: expected %d, table rows %d, found %d", res$counts$kind, res$counts$expected, res$counts$table_rows, res$counts$found),
             sprintf("problems %d", nrow(res$problems)))
  writeLines(lines, vf); cat(lines, sep = "\n")
  if (!ok) { print(utils::head(res$problems, 20L), row.names = FALSE); quit(status = 1L) }
}
