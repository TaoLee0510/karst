# kn_l2d_a4n_fit_tables.R -- every task table of part b of step 3.1 (line L2d, Amendment 4) and the arrangement of the truth files: fit tables, extra starts, forecast tables, the units step's data-set table.
# A new file (no original; the link step follows kn_l2cf_link_plan and kn_l2cf_link_make of R/kn_l2d_cpl_fit_tasks_Ver3.R, sha256 c40b474eeb7378b22b48b7164ba65f80d64c975d8976e40025c9a4d342747c72; their lines here are marked L2D-A4n change). Specification: amendment 4 stage 3; the fits' order stands in log/L2D_A4_3.1b.md.
#
#   Rscript R/kn_l2d_a4n_fit_tables_Ver2.R tables --l2d-root DIR [--out DIR]   # L2D-A4n fix1
# L2D-A4n fix1 (audit M1): Ver2 of R/kn_l2d_a4n_fit_tables.R (which stays). A data set with a training day without cells has a truth record `error` without a truth object and no node file. Such a missing node file, and
# no other, is accepted: an EMPTY node table (header `karyotype` only) is written at the linked place, so that the unchanged runner reaches its branch "data set unusable"; the data sets are listed in   # L2D-A4n fix1
# tables/l2d_a4n_unusable.tsv (0 rows included), which stands with the empty node tables in the fit manifest.   # L2D-A4n fix1
# ORDER: the truth links are made only after part a's completeness check has passed and the count gate has been read. The fits gate (log/gate_l2d_a4_new_fits.txt, written by the main session) says so;
# the job that runs this script (hpc/l2d_a4n_run_job.sh, job tables) refuses without it.
# Reads <root>/tables/l2d_a4n_{datasets,populations}.tsv (development rows, through the split guard). Every data set must have its data set, truth object and node file. Writes, once (the two
# manifests last; a run that died is run again: a file it left must be byte for byte the same, else a stop):
#   <root>/truths/truth/lit2/<id>__truth.rds, .run.tsv, __nodes.tsv   absolute links to <root>/truths/<generator>/ (the runner and the fit plug-ins read them there)
#   <out>/tasks_l2d_a4n_fit_<first|modes|main|mainu4>_<forms|u1|alfak_dev|alfak_main>.tsv, l2d_a4n_modes_refused.tsv, tasks_l2d_a4n_manifest.tsv
#   <out>/tasks_l2d_a4n_fc_<T|N|forms|formsu4|alfak_dev|alfak_main>.tsv, tasks_l2d_a4n_units_source.tsv, tasks_l2d_a4n_fc_manifest.tsv
# Setup order of rule 1: kn_boot_guard first, packages and sources, kn_split_guard_start() LAST; kn_run2_assert_guard() before every read.
if (!identical(basename(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "kn_l2d_a4n_fit_tables_Ver2.R")) {   # L2D-A4n fix1
  if (!exists("kn_a4n_frame", mode = "function")) source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_l2d_a4n_fc_lib.R"))
  if (!exists("kn_l2d_mode_refused_start", mode = "function")) source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_l2d_s6_checks_Ver2.R"))
  if (!exists("kn_a4n_unusable_ids", mode = "function")) source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_l2d_a4n_unusable.R"))   # L2D-A4n fix1
}

kn_a4n_data_files <- function(root, frame) {
  g <- frame$generator; id <- frame$dataset_id
  ds <- file.path(root, "datasets", g, paste0(id, ".rds")); tr <- file.path(root, "truths", g, paste0(id, "__truth.rds"))
  list(dataset = ds, dataset_run = paste0(ds, ".run.tsv"), truth = tr, truth_run = paste0(tr, ".run.tsv"), nodes = file.path(root, "truths", g, paste0(id, "__nodes.tsv")))
}
# L2D-A4n fix1 (begin; M1)
# Every data set has its files (compared and expected are printed; a missing one stops). The one exception is the node file of a data set with a training day without cells: its truth record says `error`
# and holds no truth object. Returns the flag per row of `frame`.
kn_a4n_files_complete <- function(root, frame) {
  kn_run2_assert_guard()
  f <- kn_a4n_data_files(root, frame)
  for (k in setdiff(names(f), "nodes")) {
    have <- file.exists(f[[k]])
    kn_a4c_say("data files, %s: %d expected, %d found", k, nrow(frame), sum(have))
    if (!all(have)) kn_a4c_stop(sprintf("%d data set(s) lack their %s file (first: %s)", sum(!have), k, f[[k]][!have][1L]))
  }
  dead <- vapply(seq_len(nrow(frame)), function(i) { kn_run2_assert_guard(); kn_assert_dev_path(f$dataset[i]); is.null(readRDS(f$dataset[i])$counts) }, NA)
  have <- file.exists(f$nodes)
  kn_a4c_say("data files, nodes: %d expected (%d data sets, %d of them without cells on a training day and so without nodes), %d found", sum(!dead), nrow(frame), sum(dead), sum(have & !dead))
  if (any(!have & !dead)) kn_a4c_stop(sprintf("%d data set(s) lack their nodes file (first: %s)", sum(!have & !dead), f$nodes[!have & !dead][1L]))
  for (i in which(dead)) {
    kn_run2_assert_guard(); kn_assert_dev_path(f$truth[i]); rec <- readRDS(f$truth[i])
    if (!identical(as.character(rec$status), "error") || !is.null(rec$truth)) kn_a4c_stop(sprintf("%s has no cells on a training day, but its truth record is not `error` without a truth object", frame$dataset_id[i]))
    if (have[i]) kn_a4c_stop(sprintf("%s has no cells on a training day and has a node file all the same: %s", frame$dataset_id[i], f$nodes[i]))
  }
  dead
}
# the empty node tables of the unusable data sets, at the linked place; returns their paths
kn_a4n_empty_nodes <- function(root, frame) {
  if (!nrow(frame)) return(character(0))
  vapply(seq_len(nrow(frame)), function(i) {
    f <- file.path(root, "truths", "truth", frame$rate_id[i], paste0(frame$dataset_id[i], "__nodes.tsv"))
    kn_run2_assert_guard(); kn_assert_dev_path(f)
    kn_a4n_write_once(data.frame(karyotype = character(0), stringsAsFactors = FALSE), f)
    f
  }, "")
}
# the list of the unusable data sets, one row each, header only when there is none
kn_a4n_unusable_table <- function(frame) data.frame(dataset_id = frame$dataset_id, population_id = frame$population_id, condition_id = frame$condition_id, level = frame$level,
                                                    event = ifelse(frame$event, "yes", "no"), stage = frame$stage, group = frame$group, cause = rep(KL2A4C$n_unusable, nrow(frame)), stringsAsFactors = FALSE)
# L2D-A4n fix1 (end)
# L2D-A4n change (begin): kn_a4n_link_plan and kn_a4n_link_make follow kn_l2cf_link_plan and kn_l2cf_link_make; a missing source stops before (kn_a4n_files_complete)
kn_a4n_link_plan <- function(root, row, nodes = TRUE) {   # L2D-A4n fix1
  nm <- paste0(row$dataset_id, c("__truth.rds", "__truth.rds.run.tsv", if (nodes) "__nodes.tsv"))   # L2D-A4n fix1
  data.frame(link = file.path(root, "truths", "truth", row$rate_id, nm), source = file.path(root, "truths", row$generator, nm), stringsAsFactors = FALSE)
}
# Add-only: a link that points to the same file is left, one that points elsewhere is a stop. Returns list(made, kept).
kn_a4n_link_make <- function(root, frame, dead = rep(FALSE, nrow(frame))) {   # L2D-A4n fix1
  made <- 0L; kept <- 0L
  root <- normalizePath(root)
  for (i in seq_len(nrow(frame))) {
    p <- kn_a4n_link_plan(root, frame[i, , drop = FALSE], nodes = !dead[i])   # L2D-A4n fix1
    kn_run2_assert_guard(); for (f in c(p$link, p$source)) kn_assert_dev_path(f)
    dir.create(dirname(p$link[1L]), recursive = TRUE, showWarnings = FALSE)
    for (j in seq_len(nrow(p))) {
      target <- normalizePath(p$source[j])
      cur <- Sys.readlink(p$link[j])
      if (nzchar(cur) && !is.na(cur) || file.exists(p$link[j])) {
        if (!identical(cur, target)) kn_a4c_stop(sprintf("%s exists and is not the link to %s", p$link[j], target))
        kept <- kept + 1L
      } else { if (!isTRUE(file.symlink(target, p$link[j]))) kn_a4c_stop(sprintf("could not link %s", p$link[j])); made <- made + 1L }
    }
  }
  list(made = made, kept = kept)
}
# L2D-A4n change (end)
kn_a4n_write_manifest <- function(outputs, inputs, f, names = file.path("tables", basename(outputs))) {   # L2D-A4n fix1
  rows <- rbind(data.frame(role = "output", file = names, sha256 = vapply(outputs, kn_run2_sha256, ""), stringsAsFactors = FALSE),   # L2D-A4n fix1
                data.frame(role = "input", file = inputs, sha256 = vapply(inputs, kn_run2_sha256, ""), stringsAsFactors = FALSE))
  rownames(rows) <- NULL
  kn_a4n_write_once(rows, f)
}
kn_a4n_tables_main <- function(argv) {
  kn_a4c_refuse(argv)
  opt <- function(k) if (k %in% argv) argv[match(k, argv) + 1L] else NULL
  if (!length(argv) || argv[[1L]] != "tables" || is.null(opt("--l2d-root"))) stop("usage: kn_l2d_a4n_fit_tables_Ver2.R tables --l2d-root DIR [--out DIR]", call. = FALSE)   # L2D-A4n fix1
  root <- sub("/+$", "", opt("--l2d-root"))
  label <- kn_a4c_label_of_root(root)
  out <- if (is.null(opt("--out"))) file.path(root, "tables") else opt("--out")
  kn_a4c_write_ok(out)
  src <- file.path(root, "tables", c("l2d_a4n_datasets.tsv", "l2d_a4n_populations.tsv"))
  fit_names <- names(KL2A4N$fit_counts); fc_names <- names(KL2A4N$fc_counts)
  fit_files <- file.path(out, vapply(fit_names, kn_a4n_fit_table_name, "")); fc_files <- file.path(out, KL2F$tables[fc_names])
  refused_file <- file.path(out, KL2A4N$refused_table); units_file <- file.path(out, KL2A4N$units_source)
  mans <- file.path(out, c(KL2A4N$fit_manifest, KL2A4N$fc_manifest))
  if (all(file.exists(mans))) stop(sprintf("refused: %s exists already: the tables of this label are complete (a table of a label is never overwritten)", mans[1L]), call. = FALSE)
  frame <- kn_a4n_frame(kn_a4c_read_split(src[1L]), kn_a4c_read_split(src[2L]))
  dead <- kn_a4n_files_complete(root, frame)                                                                                        # L2D-A4n fix1
  l <- kn_a4n_link_make(root, frame, dead)                                                                                          # L2D-A4n fix1
  kn_a4c_say("truth links: %d expected, %d made, %d already in place", 3L * nrow(frame) - sum(dead), l$made, l$kept)                # L2D-A4n fix1
  empty <- kn_a4n_empty_nodes(root, frame[dead, , drop = FALSE])                                                                    # L2D-A4n fix1
  unusable_file <- file.path(out, KL2A4N_DEAD$table)                                                                                # L2D-A4n fix1
  kn_a4n_write_once(kn_a4n_unusable_table(frame[dead, , drop = FALSE]), unusable_file)                                              # L2D-A4n fix1
  kn_a4c_say("data sets without cells on a training day: %d of %d (listed in %s; %d empty node tables written for them)%s", sum(dead), nrow(frame), basename(unusable_file), length(empty),   # L2D-A4n fix1
             if (any(dead)) paste0(": ", paste(frame$dataset_id[dead], collapse = ", ")) else "")                                   # L2D-A4n fix1
  # every table is built (and its counts asserted) before the first is written
  fits <- kn_a4n_fit_tables(frame)
  modes <- kn_a4n_mode_tables(frame)
  fits$modes_forms <- modes$table
  fcs <- lapply(stats::setNames(fc_names, fc_names), function(n) kn_a4n_fc_table(frame, n))
  ids <- unlist(lapply(fits, function(t) t$row_id)); kn_a4c_chk(!anyDuplicated(ids), "a fit id is in two tables")
  form <- sum(vapply(fits[c("first_forms", "first_u1", "main_forms", "main_u1", "mainu4_forms")], nrow, 0L))
  alfak <- sum(vapply(fits[c("first_alfak_dev", "first_alfak_main", "main_alfak_dev", "main_alfak_main")], nrow, 0L))
  if (!kn_a4c_small()) kn_a4c_chk(form == KL2A4N$form_fits && alfak == KL2A4N$alfak_fits, sprintf("the totals are %d form and %d alfak fits, not %d and %d", form, alfak, KL2A4N$form_fits, KL2A4N$alfak_fits))
  fid <- unlist(lapply(fcs, function(t) t$row_id)); kn_a4c_chk(!anyDuplicated(fid), "a forecast id is in two tables")
  # every forecast that reads a fit names a planned one
  want <- unlist(lapply(fcs[c("forms", "formsu4", "alfak_dev", "alfak_main")], function(t) t$fit_ids))
  kn_a4c_chk(all(want %in% ids), "a forecast row reads a fit that no table plans")
  for (n in fit_names) {
    f <- fit_files[[match(n, fit_names)]]; kn_a4n_write_once(fits[[n]], f)
    kn_a4c_say("task table %s: %d rows", basename(f), nrow(fits[[n]]))
  }
  kn_a4n_write_once(modes$refused, refused_file)
  kn_a4c_say("extra starts: %d planned, %d refused (listed in %s)", nrow(modes$table), nrow(modes$refused), basename(refused_file))
  m4 <- function(f) { x <- modes$table$task[modes$table$variant == sprintf("L2d-%s-m4", f)]; if (length(x)) as.character(min(x)) else "none" }   # L2D-A4n fix1: the m4 start that goes first (the table is not opened by hand)
  kn_a4c_say("first task of an m4 start in %s: U4a %s, U4b %s", basename(fit_files[[match("modes_forms", fit_names)]]), m4("U4a"), m4("U4b"))   # L2D-A4n fix1
  for (n in fc_names) {
    f <- fc_files[[match(n, fc_names)]]; kn_a4n_write_once(fcs[[n]], f)
    kn_a4c_say("task table %s: %d rows", basename(f), nrow(fcs[[n]]))
  }
  kn_a4n_write_once(kn_a4n_units_source(frame), units_file)
  kn_a4n_write_manifest(c(fit_files, refused_file, unusable_file, empty), src, mans[1L],                                           # L2D-A4n fix1
                        c(file.path("tables", basename(c(fit_files, refused_file, unusable_file))), substring(empty, nchar(root) + 2L)))   # L2D-A4n fix1
  kn_a4n_write_manifest(c(fc_files, units_file), src, mans[2L])
  kn_a4c_say("L2d a4 new seeds tables, label %s: %d data sets; %d form and %d alfak fits; %d form, %d alfak, %d T and %d N forecasts", label, nrow(frame), form, alfak,
             nrow(fcs$forms) + nrow(fcs$formsu4), nrow(fcs$alfak_dev) + nrow(fcs$alfak_main), nrow(fcs$T), nrow(fcs$N))
  invisible(0L)
}
local({
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  if (!is.na(this) && identical(basename(this), "kn_l2d_a4n_fit_tables_Ver2.R")) {   # L2D-A4n fix1
    Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
    source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) kn_guard first
    suppressPackageStartupMessages(library(digest))                                   # (2) packages and sources
    for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_l2d_a4n_fc_lib.R", "kn_l2d_s6_checks_Ver2.R", "kn_l2d_a4n_unusable.R")) source(file.path(Sys.getenv("KN_STUDY"), "R", f))   # L2D-A4n fix1
    argv <- commandArgs(trailingOnly = TRUE)
    kn_split_guard_start()                                                             # (3) the guard, LAST
    if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)
    quit(status = kn_a4n_tables_main(argv))
  }
})
