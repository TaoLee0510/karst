# L2D-A4n fix1: R/kn_l2d_a4n_complete_Ver2.R is a new version of R/kn_l2d_a4n_complete.R (sha256 dfd9c9f160f819aaa85969c85b2b6d55ac1aa8553d2f1a2609ab26de2648dc99), which is unchanged. Changed and new lines carry `L2D-A4n fix1`.
# L2D-A4n fix1: one folder per attempt (M1), links of part b (M1), content hashes (S1), exit 20 for a FAIL (remark 4), the PASS asks for the planned counts.
# R/kn_l2d_a4n_complete.R -- completeness of stage 3, part a, of Amendment 4, line L2d (step L2D_A4_3.1a): the rows of the three tables of a label against its files.
# A new file (no original). PLAN_L2d_AMENDMENT_4_r4.md (e94b7026...), stage 3; the brief's point 6: count, id, seeds, days, landscape hash; it stops when one is missing, doubled or differs.
#
#   Rscript R/kn_l2d_a4n_complete_Ver2.R LABEL_DIR [--stage main|first]   (LABEL_DIR = results_hpc/l2d/<label>; compute node: hpc/l2d_a4n_job_Ver2.sh complete)   # L2D-A4n fix1
#   source("R/kn_l2d_a4n_complete_Ver2.R")                                (functions only)   # L2D-A4n fix1
# RUN ORDER: after the landscape qualifications, the populations and all truth objects, and BEFORE part b's link step (links below truths/truth/). It may be repeated:   # L2D-A4n fix1
# every run claims its own folder LABEL_DIR/checks/attempt_NNN and overwrites nothing; a repeat after the link step accepts a link that ends at a truth file of the table.   # L2D-A4n fix1
#
# Reads: LABEL_DIR/tables/ (the landscape, population, record-day and data-set tables, through the split guard), LABEL_DIR/qual/, populations/, datasets/, truths/.
# Writes: LABEL_DIR/checks/attempt_NNN/completeness.tsv (expected and found per kind), completeness_problems.tsv, completeness_verdict.txt (line 1 PASS or FAIL, line 2 `stage <stage>`).   # L2D-A4n fix1
# Exit 20 (a missed gate) when anything is missing, doubled, extra or different; exit 1 on a crash or refusal. Nothing else is judged here (the qualification gates and the count gate are other jobs).   # L2D-A4n fix1
# Content: each truth's run record against the sha256 of its data-set file; each data-set record's population content hash against the population, whose snapshots are hashed again.   # L2D-A4n fix1

if (!exists("L2DA4N2")) source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_l2d_a4n_settings_Ver2.R"))   # L2D-A4n fix1

kn_l2d_a4n_dkey <- function(d) format(d, scientific = FALSE, trim = TRUE)
`%||%` <- function(a, b) if (is.null(a)) b else a
# one item of a run record; NA when absent
kn_l2d_a4n_item <- function(rec, item) { v <- rec$value[rec$item == item]; if (length(v) == 1L) as.character(v) else NA_character_ }

# The content hash of every snapshot of a population: the line `digest_of` of kn_l2d_cpl_population_stats (R/kn_l2d_a4n_population_task.R), by itself.   # L2D-A4n fix1
kn_l2d_a4n_digests <- function(snaps) vapply(snaps, function(pop) if (!length(pop)) "empty" else { o <- order(names(pop)); digest::digest(paste(names(pop)[o], format(unname(pop)[o], scientific = FALSE, trim = TRUE), collapse = "\n"), algo = "md5", serialize = FALSE) }, "")   # L2D-A4n fix1
# TRUE for the paths below truth_root that go through a link and end at one of truth_files (the links part b makes after the first completeness check).   # L2D-A4n fix1
kn_l2d_a4n_truth_link <- function(truth_root, rel, truth_files) {   # L2D-A4n fix1
  real <- normalizePath(truth_files[file.exists(truth_files)], mustWork = TRUE)   # L2D-A4n fix1
  p <- file.path(truth_root, rel)   # L2D-A4n fix1
  to <- normalizePath(p, mustWork = FALSE)   # L2D-A4n fix1
  file.exists(p) & to != file.path(normalizePath(truth_root), rel) & to %in% real   # L2D-A4n fix1
}   # L2D-A4n fix1
# tabs: list(landscapes, populations, record_days, datasets) read through the guard; root: the label's folder. Returns list(counts, problems, ok).   # L2D-A4n fix1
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
  pop_md5 <- list(); n_pop_hash <- 0L; n_ds_hash <- 0L   # L2D-A4n fix1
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
    same("population", id, "content: the days of the stored content hashes", as.numeric(names(o$snapshots)), o$digests$day)   # L2D-A4n fix1
    same("population", id, "content: the snapshots against the stored content hashes", kn_l2d_a4n_digests(o$snapshots), o$digests$md5)   # L2D-A4n fix1
    pop_md5[[id]] <- digest::digest(o$digests, algo = "md5")   # L2D-A4n fix1
  }
  # data sets and truth objects
  for (i in seq_len(nrow(ds))) {
    x <- ds[i, , drop = FALSE]; id <- x$dataset_id; pr <- p[p$population_id == x$population_id, , drop = FALSE]; lr <- lands(x$landscape_id)
    f <- file.path(root, "datasets", x$generator, paste0(id, ".rds")); ft <- file.path(root, "truths", x$generator, paste0(id, "__truth.rds"))
    if (nrow(pr) != 1L || nrow(lr) != 1L) { bad("dataset", id, "its population or landscape is not one row of its table"); seen$dataset <- c(seen$dataset, f); seen$truth <- c(seen$truth, ft); next }
    same("dataset", id, "base seed against the population table", x$base_seed, pr$base_seed)
    d <- NULL
    rr <- need("dataset", id, f)   # L2D-A4n fix1
    if (!is.null(rr)) {   # L2D-A4n fix1
      d <- readRDS(f)
      if (!is.null(pop_md5[[x$population_id]])) {   # L2D-A4n fix1
        same("dataset", id, "population content hash of its run record against the population", kn_l2d_a4n_item(rr, "cmp:population_content_md5"), pop_md5[[x$population_id]]); n_pop_hash <- n_pop_hash + 1L   # L2D-A4n fix1
      }   # L2D-A4n fix1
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
    if (file.exists(f)) { same("truth", id, "input hash of its run record against the data set file", kn_run2_sha256(f), kn_l2d_a4n_item(r, "cmp:input_sha256:dataset")); n_ds_hash <- n_ds_hash + 1L }   # L2D-A4n fix1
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
    extra <- setdiff(have, exp)   # L2D-A4n fix1
    if (identical(k[[1L]], "truth") && length(extra)) extra <- extra[!kn_l2d_a4n_truth_link(file.path(root, k[[2L]]), extra, seen$truth %||% character(0))]   # L2D-A4n fix1
    for (f in extra) bad(k[[1L]], f, "a result file without a table row")   # L2D-A4n fix1
  }
  found <- function(kind) sum(file.exists(unique(seen[[kind]] %||% character(0))))
  tally("landscape qualification", want[["landscapes"]], nrow(l), found("qual"))
  tally("population", want[["populations"]], nrow(p), found("population"))
  tally("data set", want[["datasets"]], nrow(ds), found("dataset"))
  tally("truth object", want[["datasets"]], nrow(ds), found("truth"))
  tally("population content hash of a data set record, compared", want[["datasets"]], nrow(ds), n_pop_hash)   # L2D-A4n fix1
  tally("input hash of a truth record against its data set, compared", want[["datasets"]], nrow(ds), n_ds_hash)   # L2D-A4n fix1
  cn <- do.call(rbind, counts)
  problems <- if (length(prob)) do.call(rbind, prob) else data.frame(kind = character(0), id = character(0), problem = character(0), stringsAsFactors = FALSE)   # L2D-A4n fix1
  # a PASS needs no problem AND, for every kind, the rows and the finds (or comparisons) that were planned   # L2D-A4n fix1
  list(counts = cn, problems = problems, ok = !nrow(problems) && all(cn$found == cn$expected) && all(cn$table_rows == cn$expected))   # L2D-A4n fix1
}

if (sys.nframe() == 0L) {
  args <- commandArgs(trailingOnly = TRUE)
  opt <- function(name, default) { i <- match(paste0("--", name), args); if (is.na(i) || i == length(args)) default else args[i + 1L] }
  if (length(args) < 1L || startsWith(args[[1L]], "--")) stop("usage: kn_l2d_a4n_complete_Ver2.R LABEL_DIR [--stage main|first]", call. = FALSE)   # L2D-A4n fix1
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
  stage <- opt("stage", L2DA4N$stages[length(L2DA4N$stages)])   # L2D-A4n fix1
  if (!(stage %in% L2DA4N$stages)) stop("unknown stage ", stage, call. = FALSE)   # L2D-A4n fix1
  if (!dir.exists(file.path(root, "tables"))) stop("no tables folder under ", root, call. = FALSE)   # L2D-A4n fix1
  outd <- kn_l2d_a4n_new_attempt(root); vf <- file.path(outd, "completeness_verdict.txt")   # claimed before anything is read: a run that dies is the newest attempt, without a verdict   # L2D-A4n fix1
  cat(sprintf("completeness attempt: %s\n", basename(outd)))   # L2D-A4n fix1
  design_tabs <- Sys.getenv("KN_CPL_DESIGN_DIR", ""); tdir <- if (nzchar(design_tabs)) design_tabs else NULL   # tests point the guard's lookup at synthetic design tables
  kn_split_guard_start(tables_dir = tdir)                                                   # (3) LAST setup step
  tabs <- lapply(KL2DC$files[c("landscapes", "populations", "record_days", "datasets")], function(f) {
    path <- file.path(root, "tables", f)
    if (!file.exists(path)) stop("no table ", path, call. = FALSE)
    kn_split_guard_start(path, tables_dir = tdir)
  })
  res <- kn_l2d_a4n_completeness(tabs, root, stage)   # L2D-A4n fix1
  kt_write_tsv(res$counts, file.path(outd, "completeness.tsv"))
  kt_write_tsv(res$problems, file.path(outd, "completeness_problems.tsv"))
  ok <- isTRUE(res$ok)   # L2D-A4n fix1
  lines <- c(if (ok) "PASS" else "FAIL", paste("stage", stage), sprintf("%s: expected %d, table rows %d, found %d", res$counts$kind, res$counts$expected, res$counts$table_rows, res$counts$found),   # L2D-A4n fix1
             sprintf("problems %d", nrow(res$problems)))
  tmp <- paste0(vf, ".tmp"); writeLines(lines, tmp); if (!file.rename(tmp, vf)) stop("could not write ", vf, call. = FALSE)   # L2D-A4n fix1
  cat(lines, sep = "\n")   # L2D-A4n fix1
  if (!ok) { print(utils::head(res$problems, 20L), row.names = FALSE); quit(status = L2DA4N2$exit_gate) }   # L2D-A4n fix1
}
