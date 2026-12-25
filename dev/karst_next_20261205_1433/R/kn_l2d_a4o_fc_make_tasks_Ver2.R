# L2D-A4o fix1: Ver2 of kn_l2d_a4o_fc_make_tasks.R (sha256 355e5160c4600792cb818f83bc3edb6e14fe53604e9fee1b5b0c3d3ff999e99a), step L2D_A4_1.2a_fix after the audit log/L2D_A4_1.3a.md; every change against it is marked `L2D-A4o fix1` (one line, or a block).
# L2D-A4o change (begin; replaces lines 1-24 of the original)
# kn_l2d_a4o_fc_make_tasks_Ver2.R -- the forecast task tables of stage 1 of amendment 4 (line L2d): the four forms, the alfak rows of step 1.1, the probe and the one-more-run table.   # L2D-A4o fix1
# A MARKED COPY of R/kn_l2d_s6_fc_make_tasks_Ver2.R (sha256 9e576459ef6a2d7c85473a6cc53d3b47b94e487a7f66dcec950938b41580dbab). Every change is marked `L2D-A4o change` (one line, or a block between
# `L2D-A4o change (begin ...)` and `L2D-A4o change (end)`); every other line is the original's.
# Specification: PLAN_L2d_AMENDMENT_4_r4.md (sha256 e94b702674d092046305d21fe17967eac7b1c42a19e748566e5eefcca1a073b5) 2.10, 2.11, 3.13, 6.3; design/D2d_COUPLING_FC_r4.md 6.
#
#   Rscript R/kn_l2d_a4o_fc_make_tasks_Ver2.R fc    --l2d-root DIR --s1-dir DIR --missing FILE [--out DIR]   # L2D-A4o fix1
#   Rscript R/kn_l2d_a4o_fc_make_tasks_Ver2.R probe --l2d-root DIR --run2-root DIR [--out DIR]          (R_LIBS = lib_l2d_form3: it opens fit records)   # L2D-A4o fix1
#   Rscript R/kn_l2d_a4o_fc_make_tasks_Ver2.R rerun --l2d-root DIR [--out DIR]   # L2D-A4o fix1
#     fc     tasks_l2d_a4o_fc_first.tsv (the rows of the first fit table), tasks_l2d_a4o_fc_rest.tsv, and tasks_l2d_a4o_fc_alfak_dev.tsv / _main.tsv for the missing rows (an empty list: no table)
#     probe  tasks_l2d_a4o_fc_probe.tsv: per form and per (group, rate id, arm) one eligible row (fit ok with a map, K0 completed and passing (a), T completed), taken from the two form tables (rows of the first array before others)
#     rerun  tasks_l2d_a4o_fc_rerun.tsv: the rows of l2d_a4o_fc_rerun_rows.tsv (written by R/kn_l2d_a4o_fc_checks_Ver2.R compare), from the first-array table   # L2D-A4o fix1
# Each table is written once; the manifest tasks_l2d_a4o_fc_manifest.tsv holds the sha256 of every table (the submit script reads it).
# Setup order of rule 1: kn_boot_guard first, packages and sources, kn_split_guard_start() LAST; kn_run2_assert_guard() before every read.
# L2D-A4o change (end)

# ---- readers (guarded) --------------------------------------------------------------------------------------------------------

# A task table with a `split` column: the development rows only (rule 3). Read as text (a base seed of 100000 must not become "1e+05"); the numeric columns are converted.
kl2f_read_task_table <- function(f) {
  kn_run2_assert_guard()
  x <- utils::read.delim(f, stringsAsFactors = FALSE, quote = "", comment.char = "", colClasses = "character", na.strings = "NA")
  x <- kn_dev_rows(x)
  for (cn in intersect(c("task", "n_tp", "chunk"), names(x))) x[[cn]] <- as.integer(x[[cn]])
  for (cn in intersect(c("beta_own", "beta_fit", "beta_forecast", "cutoff_day"), names(x))) x[[cn]] <- as.numeric(x[[cn]])
  x
}
# A table with no `split` column of this study (stage 3's lists, our own presence table): all text.
kl2f_read_plain_tsv <- function(f, cols = NULL) {
  kn_run2_assert_guard()
  hd <- strsplit(readLines(f, n = 1L, warn = FALSE), "\t", fixed = TRUE)[[1L]]
  if ("split" %in% hd) kl2f_defect(sprintf("%s has a `split` column: it must be read through the guard", basename(f)))
  cc <- rep("character", length(hd)); names(cc) <- hd
  if (!is.null(cols)) { miss <- setdiff(cols, hd); if (length(miss)) kl2f_defect(sprintf("%s lacks: %s", basename(f), paste(miss, collapse = ", "))); cc[setdiff(hd, cols)] <- "NULL" }
  utils::read.delim(f, stringsAsFactors = FALSE, quote = "", comment.char = "", colClasses = cc, na.strings = "NA")
}
# L2D-A4o change: lines 46-64 of the original left out (the frame reader: kn_l2a4_read_frame of R/kn_l2d_a4o_tasks.R is used)
# L2D-A4o change (begin; replaces lines 65-212 of the original)
# ---- the tables ------------------------------------------------------------------------------------------------------------
# The (data set, arm) rows of the fit tables with the id fields, n_tp, beta_own and the frame's group.
kl2f_ds_rows <- function(fits, frame) {
  x <- fits[!duplicated(paste(fits$dataset_id, fits$arm)), c(KR2$id_fields, "n_tp", "beta_own", "arm"), drop = FALSE]
  m <- match(x$dataset_id, frame$dataset_id)
  if (anyNA(m)) kl2f_defect(sprintf("%d data set(s) of the fit tables are not in the frame", sum(is.na(m))))
  if (!all(x$rate_id == frame$rate_id[m]) || !all(as.character(x$base_seed) == as.character(frame$base_id[m]))) kl2f_defect("the rate or base of a data set differs from the frame's")
  x$group <- as.character(frame$group[m]); rownames(x) <- NULL
  x
}
# The forecast table of one fit table: one row per fit row, variant F-<fit variant>.
kl2f_make_fc <- function(fit_tab, ds, kind) {
  if (!all(fit_tab$kind == "fit" & fit_tab$method == "karst" & paste0("F-", fit_tab$variant) %in% KL2F$fc_variants)) kl2f_defect(sprintf("the %s fit table holds another row than a fit of the four forms", kind))
  parts <- lapply(KL2F$fc_variants, function(v) {
    s <- fit_tab[paste0("F-", fit_tab$variant) == v, , drop = FALSE]
    kl2f_rows(ds[match(paste(s$dataset_id, s$arm), paste(ds$dataset_id, ds$arm)), , drop = FALSE], v)
  })
  x <- kl2f_finish(parts, kind)
  if (nrow(x) != nrow(fit_tab) || !setequal(x$fit_ids, fit_tab$row_id)) kl2f_defect(sprintf("the %s forecast table does not name each fit of its fit table once", kind))
  x
}
# The forecast table of one alfak build for the missing rows, or NULL. A row that needs a fit reads the new label's fit; else package E's.
kl2f_make_alfak <- function(missing, ds, method) {
  s <- missing[missing$method == method, , drop = FALSE]
  if (!nrow(s)) return(NULL)
  d <- ds[match(paste(s$dataset_id, s$arm), paste(ds$dataset_id, ds$arm)), , drop = FALSE]
  if (anyNA(d$dataset_id)) kl2f_defect("a missing row is not a row of the fit tables")
  kl2f_finish(list(kl2f_rows(d, "none", method, fit_from = ifelse(s$need_fit, "label", "run2"))), method)
}
# Eligible for the probe: the form's fit is ok with a map, K0 completed (ok or partial) and passes identity (a) against package E's fit, T completed.
kl2f_probe_eligible <- function(p, root, run2) {
  fit <- kl2f_fit_info(root, p$rate_id, p$fit_ids)
  if (!isTRUE(fit$completed) || !identical(fit$status, "ok")) return(FALSE)
  k0 <- kl2f_info(run2, "karst", p$rate_id, kl2f_e_fc_id(p$dataset_id, p$arm, p$rate_id, "K0"))
  if (!kl1f_done(k0) || !(k0$status %in% c("ok", "partial"))) return(FALSE)
  if (is.null(k0$rec$engine)) return(FALSE)   # L2D-A4o fix1 (S4: with no engine in the default forecast, check (b) of the probe cannot be evaluated)
  if (!isTRUE(kl1f_id_a(k0, kl2f_fit_info(run2, p$rate_id, kl2f_fit_id(p$dataset_id, p$arm, p$rate_id, "default")))$ok)) return(FALSE)
  if (!kl1f_done(kl2f_info(run2, "ref_true_landscape", p$rate_id, kl2f_e_fc_id(p$dataset_id, p$arm, p$rate_id, "T")))) return(FALSE)
  kn_run2_assert_guard()
  !is.null(readRDS(fit$file)$map)
}
# The probe: per form and per (group, rate id, arm) that the two form tables hold, the first eligible row; rows of the first array before others, then by the sha256 of the prefix and the cell and data set.
# A cell with rows and no eligible one is a stop (the fit arrays may not be complete yet). `eligible`: function(row) -> TRUE/FALSE (a parameter for the tests).
# L2D-A4o fix1 (begin; S4: `expected` also asks for all 35 kinds of cell for every form, 140 rows)
kl2f_make_probe <- function(src, first_ids, eligible, expected = FALSE) {
  if (expected) {
    cells <- kl2f_cells_of_draw(); want <- paste(cells$group, cells$rate_id, cells$arm, sep = "|")
    for (v in KL2F$fc_variants) {
      s <- src[src$variant == v, , drop = FALSE]; lack <- setdiff(want, paste(s$group, s$rate_id, s$arm, sep = "|"))
      if (length(lack)) kl2f_defect(sprintf("the forecast tables hold no row of %s for %d of the %d kinds of cell (first: %s)", v, length(lack), length(want), lack[1L]), "S-A4-6")
    }
  }
# L2D-A4o fix1 (end)
  cell <- paste(src$variant, src$group, src$rate_id, src$arm, sep = "|")
  hash <- vapply(seq_len(nrow(src)), function(i) digest::digest(enc2utf8(paste0(KL2F$probe_prefix, src$group[i], "|", src$rate_id[i], "|", src$arm[i], "|", src$dataset_id[i])), algo = "sha256", serialize = FALSE), "")
  ord <- order(cell, !(src$row_id %in% first_ids), hash, method = "radix")
  ids <- character(0); empty <- character(0)
  for (cl in unique(cell[ord])) {
    got <- NA_character_
    for (i in ord[cell[ord] == cl]) if (isTRUE(eligible(src[i, , drop = FALSE]))) { got <- src$row_id[i]; break }
    if (is.na(got)) empty <- c(empty, cl) else ids <- c(ids, got)
  }
  if (length(empty)) kl2f_defect(sprintf("no eligible probe row in %d kind(s) of cell (first: %s): are both fit arrays complete?", length(empty), empty[1L]), "S-A4-6")
  zero <- setdiff(KL2F$fc_variants, src$variant[match(ids, src$row_id)])
  if (length(zero)) kl2f_defect(sprintf("no probe row for %s: a form with no probe row is untested", paste(zero, collapse = ", ")), "S-A4-6")
  # L2D-A4o fix1 (begin; S4)
  if (expected && length(ids) != nrow(kl2f_cells_of_draw()) * length(KL2F$fc_variants)) kl2f_defect(sprintf("the probe has %d rows, not %d", length(ids), nrow(kl2f_cells_of_draw()) * length(KL2F$fc_variants)), "S-A4-6")
  # L2D-A4o fix1 (end)
  kl2f_probe_table(src, ids, "probe")
}

# ---- the script ----------------------------------------------------------------------------------------------------------------
kl2f_mk_args <- function(a) {
  opt <- function(k, d = NULL) if (k %in% a) a[match(k, a) + 1L] else d
  list(mode = a[1L], l2d = opt("--l2d-root"), s1 = opt("--s1-dir"), out = opt("--out"), run2 = opt("--run2-root"), missing = opt("--missing"))
}
kl2f_mk_say <- function(...) cat(sprintf(...), "\n", sep = "")

# `expected` FALSE only in tests on small made-up tables.
kl2f_mk_main <- function(argv, expected = TRUE) {
  if (any(argv %in% c("--supersede", "--force"))) stop("refused: --supersede / --force is not an option here", call. = FALSE)
  if (nzchar(Sys.getenv("KN_SUPERSEDE"))) stop("refused: KN_SUPERSEDE is set; a label is never overwritten", call. = FALSE)
  A <- kl2f_mk_args(argv)
  if (is.na(A$mode) || !(A$mode %in% c("fc", "probe", "rerun"))) stop("usage: kn_l2d_a4o_fc_make_tasks_Ver2.R fc|probe|rerun --l2d-root DIR ...", call. = FALSE)   # L2D-A4o fix1
  if (is.null(A$l2d)) stop("--l2d-root is required", call. = FALSE)
  label <- basename(sub("/+$", "", A$l2d))
  if (!kl2f_label_ok(label)) stop(sprintf("refused: the results folder %s is not a label folder of stage 1 of amendment 4 (l2d_a4own_<date>)", A$l2d), call. = FALSE)
  out <- if (is.null(A$out)) file.path(A$l2d, "tables") else A$out
  kinds <- switch(A$mode, fc = c("first", "rest", KL2F$alfak_methods), A$mode)
  files <- file.path(out, KL2F$tables[kinds])
  if (any(file.exists(files))) stop(sprintf("refused: %s exists already (a table of a label is never overwritten)", files[file.exists(files)][1L]), call. = FALSE)
  kn_run2_assert_guard()
  fit_files <- file.path(out, c("tasks_l2d_a4o_first.tsv", "tasks_l2d_a4o_rest.tsv"))
  if (A$mode == "fc") {
    if (is.null(A$s1) || is.null(A$missing)) stop("--s1-dir and --missing are required", call. = FALSE)
    frame <- kn_l2a4_read_frame(A$s1)
    first <- kl2f_read_task_table(fit_files[1L]); rest <- kl2f_read_task_table(fit_files[2L])
    ds <- kl2f_ds_rows(rbind(first, rest), frame)
    missing <- kn_l2a4_missing(A$missing, kn_l2a4_planned(frame), if (expected) KL2S6$expected[["planned"]] else nrow(kn_l2a4_planned(frame)))
    tabs <- list(first = kl2f_make_fc(first, ds, "first"), rest = kl2f_make_fc(rest, ds, "rest"))
    if (expected && (nrow(tabs$first) != KL2F$expected[["first"]] || nrow(tabs$rest) != KL2F$expected[["rest"]])) kl2f_defect("the two forecast tables do not have 2,304 and 16,000 rows")
    if (nrow(missing)) for (m in KL2F$alfak_methods) tabs[[m]] <- kl2f_make_alfak(missing, ds, m) else kl2f_mk_say("the list of missing alfak rows is empty: no alfak forecast table, no alfak array")
    inputs <- c(fit_files, A$missing)
  }
  if (A$mode == "probe") {
    if (is.null(A$run2)) stop("--run2-root is required", call. = FALSE)
    first <- kl2f_read_task_table(file.path(out, KL2F$tables[["first"]])); rest <- kl2f_read_task_table(file.path(out, KL2F$tables[["rest"]]))
    src <- rbind(first, rest)
    tabs <- list(probe = kl2f_make_probe(src, first$row_id, function(p) kl2f_probe_eligible(p, A$l2d, A$run2), expected))   # L2D-A4o fix1
    kl2f_mk_say("probe: %d row(s), %d from the first array; per form: %s", nrow(tabs$probe), sum(tabs$probe$row_id %in% first$row_id), paste(names(table(tabs$probe$variant)), as.vector(table(tabs$probe$variant)), sep = ":", collapse = " "))
    inputs <- file.path(out, KL2F$tables[c("first", "rest")])
  }
  if (A$mode == "rerun") {
    f <- file.path(out, "l2d_a4o_fc_rerun_rows.tsv")
    ids <- kl2f_read_plain_tsv(f, "row_id")$row_id
    if (!length(ids)) { kl2f_mk_say("no row needs one more run: no rerun table"); return(invisible(0L)) }
    tabs <- list(rerun = kl2f_probe_table(kl2f_read_task_table(file.path(out, KL2F$tables[["first"]])), ids, "rerun"))
    inputs <- c(file.path(out, KL2F$tables[["first"]]), f)
  }
  made <- character(0)
  for (nm in names(tabs)) {
    if (is.null(tabs[[nm]])) next
    f <- file.path(out, KL2F$tables[[nm]]); kn_run2_write_tsv(tabs[[nm]], f); made <- c(made, f)
    kl2f_mk_say("task table %s: %d rows", basename(f), nrow(tabs[[nm]]))
  }
  kl2f_mk_manifest(out, made, inputs, length(made))
  invisible(0L)
}
# L2D-A4o change (end)
kl2f_mk_write <- function(x, f) { kn_run2_write_tsv(x, f); invisible(f) }
# The manifest (the form hpc/l2d_s6_fc_submit.sh reads: role, file, sha256): the outputs so far, the inputs of this call, and `provisional no`.   # L2D-S6 change
kl2f_mk_manifest <- function(out, outputs, inputs, n) {
  mf <- file.path(out, KL2F$manifest)
  old <- if (file.exists(mf)) kl2f_read_plain_tsv(mf) else NULL
  new <- rbind(if (length(outputs)) data.frame(role = "output", file = file.path("tables", basename(outputs)), sha256 = vapply(outputs, kn_run2_sha256, ""), stringsAsFactors = FALSE),
               data.frame(role = "input", file = inputs, sha256 = vapply(inputs, kn_run2_sha256, ""), stringsAsFactors = FALSE))
  rownames(new) <- NULL
  kn_run2_write_tsv(kl2f_manifest_update(old, new), mf)
  kl2f_mk_say("manifest %s: %d row(s)", basename(mf), nrow(kl2f_manifest_update(old, new)))
}

# L2D-A4o change (begin; replaces lines 225-242 of the original)
local({
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  if (!is.na(this) && identical(basename(this), "kn_l2d_a4o_fc_make_tasks_Ver2.R")) {   # L2D-A4o fix1
    Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
    source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) kn_guard first
    suppressPackageStartupMessages(library(digest))                                   # (2) packages and sources
    for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_e2_lib.R", "kn_l2d_a4o_fc_lib.R", "kn_l2d_a4o_tasks.R", "kn_l2d_a4o_fc_checks_Ver2.R"))   # L2D-A4o fix1
      source(file.path(Sys.getenv("KN_STUDY"), "R", f))
    argv <- commandArgs(trailingOnly = TRUE)
    kn_guard_install(sealed = file.path(Sys.getenv("KN_STUDY"), "isolation", "SEALED.tsv"), allowed = KN_ALLOWED, strict = TRUE)
    kn_split_guard_start()                                                             # (3) the guard, LAST
    if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)
    st <- tryCatch(kl2f_mk_main(argv, expected = !(identical(Sys.getenv("KN_L2D_TEST"), "1") && identical(Sys.getenv("KN_L2D_TEST_SMALL"), "1"))), error = function(e) e)
    if (inherits(st, "error")) { message("kn_l2d_a4o_fc_make_tasks: ", conditionMessage(st)); quit(status = 1L) }
    quit(status = st)
  }
})
# L2D-A4o change (end)
