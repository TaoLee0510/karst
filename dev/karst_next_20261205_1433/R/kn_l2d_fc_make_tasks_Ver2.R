# kn_l2d_fc_make_tasks_Ver2.R -- Ver2 of R/kn_l2d_fc_make_tasks.R after the audit log/L2D_4.5.md (fixes marked `L2D-FC fix1`: finding 1 the units table carries the default member fixed at 4.10 and so needs the presence table; finding 2 a probe row needs a completed T). The five forecast task tables of stage 4 of line L2d (step 4.4, code B; design/D2d_STAGE4_r2.md 8.2, 9.2, 9.3).
#   Rscript R/kn_l2d_fc_make_tasks_Ver2.R MODE --l2d-root DIR --s1-dir DIR [--s3-dir DIR] [--out DIR] [--first TABLE] [--fit TABLE] [--presence FILE] [--repro-table TABLE] [--u2-table TABLE]
#     --l2d-root  results_hpc/l2d/<label>; its last part must match ^l2d_s4_ (stage 4 has one label and never writes anywhere else)
#     --s1-dir    stage 1's tables: <s1-dir>/<group>/l2d_datasets.tsv (development rows, through the guard; only the columns dataset_id, split, base_id, group, rate_id, kept)
#     --s3-dir    (units) stage 3's tables folder: l2d_s3_select.tsv (stratum, dataset_id: no `split` column) names the data sets of the pilot
#     --out       default <l2d-root>/tables; --first and --fit default to <out>/tasks_l2d_s4_first.tsv and tasks_l2d_s4_fit.tsv (code A's two fit task tables, read through the guard)
#     --presence  default <out>/l2d_s4_fc_presence.tsv (written by R/kn_l2d_fc_score_Ver2.R --presence; it carries no `split` column)
#   MODE u2      tasks_l2d_s4_fc_u2.tsv     4,576 rows, variant F-L2d-U2, fit_variant L2d-U2: one forecast per planned U2 fit (made after the main fit array's table exists)
#   MODE repro   tasks_l2d_s4_fc_repro.tsv  70 rows, variant F-L2d-U0: item R (2 data sets in each of 35 cells, drawn among K0 that completed ok or partial and pass identity (a))
#   MODE probe   tasks_l2d_s4_fc_probe.tsv  at most 35 rows TAKEN FROM the u2 table (equal in every column but `task`): one in each of the 35 cells, among the first table's U2 fits that are ok with a map
#                                           and whose K0 is eligible and whose T is a completed record (L2D-FC fix1, finding 2) (needs R_LIBS = lib_l2d_form: it opens the fit records)
#   MODE u0      tasks_l2d_s4_fc_u0.tsv     variant F-L2d-U0: one row per (data set, arm) where K0 is absent or fails identity (a), without the rows of item R (0 expected; no table is written when 0)
#   MODE units   tasks_l2d_s4_fc_units.tsv  2,828 rows, one per kept data set (purpose L2d-s4-fc-units); L2D-FC fix1 (finding 1): the columns dm_oracle, dm_default, dm_both name the default member fixed at step 4.10 for each arm
#                                           (K0 where the presence table says k0_ok, else F-L2d-U0), so the units table is made after the presence table (and after item R and the u0 table)
# Every mode writes its table and updates <out>/tasks_l2d_s4_fc_manifest.tsv (role, file, sha256; the form hpc/l2d_fc_submit_Ver2.sh reads). Counts the code must reach: 4,576 planned rows, 2,828 data sets; a
# difference is a stop S-4a. No random number is used: every order is the sha256 of a key (N 9.3). This file is also sourced by R/kn_l2d_fc_score_Ver2.R for its functions; sourcing runs nothing.
# Setup order of rule 1 (PLAN_Ver5 5): kn_boot_guard first, packages and sources, kn_split_guard_start() LAST; kn_run2_assert_guard() before every read.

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
# Stage 1's data-set tables, development rows, the six allowed columns only; the kept rows are the frame (N 2.1). Written here (not stage 1's reader): the forecast side sources no library of stage 1.
kl2f_read_frame <- function(s1_dir) {
  want <- c("dataset_id", "split", "base_id", "group", "rate_id", "kept")
  out <- lapply(KL2F$groups, function(g) {
    f <- file.path(s1_dir, g, "l2d_datasets.tsv"); if (!file.exists(f)) return(NULL)
    kn_run2_assert_guard()
    hd <- strsplit(readLines(f, n = 1L, warn = FALSE), "\t", fixed = TRUE)[[1L]]
    miss <- setdiff(want, hd); if (length(miss)) kl2f_defect(sprintf("%s lacks: %s", f, paste(miss, collapse = ", ")), "S-4a")
    cc <- rep("NULL", length(hd)); names(cc) <- hd; cc[want] <- "character"
    kn_dev_rows(utils::read.delim(f, stringsAsFactors = FALSE, quote = "", comment.char = "", colClasses = cc, na.strings = "NA"))
  })
  x <- do.call(rbind, Filter(Negate(is.null), out))
  if (is.null(x) || !nrow(x)) kl2f_defect(paste("no stage-1 data-set table found under", s1_dir), "S-4a")
  x <- x[x$kept %in% c(TRUE, "TRUE"), c("dataset_id", "base_id", "group", "rate_id"), drop = FALSE]
  x <- x[order(x$dataset_id, method = "radix"), , drop = FALSE]; rownames(x) <- NULL
  if (anyDuplicated(x$dataset_id)) kl2f_defect("the frame lists a data set twice", "S-4a")
  x
}

# ---- the tables (pure) ------------------------------------------------------------------------------------------------------

kl2f_make_u2 <- function(planned, expected = KL2F$expected) {
  if (!is.null(expected) && nrow(planned) != expected[["planned"]]) kl2f_defect(sprintf("the fit tables plan %d U2 fits, the note %d", nrow(planned), expected[["planned"]]), "S-4a")
  kl2f_finish(list(kl2f_rows(planned, "F-L2d-U2")), "u2")
}
# `presence`: dataset_id, group, rate_id, arm, k0_ok (completed and identity (a)), eligible_repro (k0_ok and status ok or partial). Returns list(table, draw).
kl2f_make_repro <- function(planned, presence, expected = KL2F$expected) {
  e <- presence[presence$eligible_repro %in% TRUE, c("dataset_id", "group", "rate_id", "arm"), drop = FALSE]
  dr <- kl2f_repro_set(e)
  pl <- planned[match(paste(dr$sample$dataset_id, dr$sample$arm), paste(planned$dataset_id, planned$arm)), , drop = FALSE]
  if (anyNA(pl$dataset_id) && nrow(pl)) kl2f_defect("an item R data set is not a planned row", "S-4a")
  if (!nrow(pl)) kl2f_defect("no data set is eligible for item R (no K0 that completed and passes identity (a))", "S-4b")
  tab <- kl2f_finish(list(kl2f_rows(pl, "F-L2d-U0")), "repro")
  if (!is.null(expected) && nrow(tab) > expected[["repro"]]) kl2f_defect(sprintf("the item R table has %d rows, at most %d", nrow(tab), expected[["repro"]]), "S-4a")
  list(table = tab, draw = dr)
}
# `fit_ok`: the row ids of the first table's U2 fits that are ok with a map. Returns list(table, draw). Rows come from the u2 table (equal in every column but task).
kl2f_make_probe <- function(u2, presence, first_ids, fit_ok, expected = KL2F$expected) {
  keep <- u2$fit_ids %in% intersect(first_ids, fit_ok)
  e <- u2[keep, c("dataset_id", "group", "rate_id", "arm", "row_id"), drop = FALSE]
  # L2D-FC fix1 (finding 2): a probe row needs a K0 that is eligible AND a completed T record (check (b) compares T's parent only where T exists)
  good <- presence$eligible_repro %in% TRUE & presence$t_completed %in% TRUE
  e <- e[paste(e$dataset_id, e$arm) %in% paste(presence$dataset_id[good], presence$arm[good]), , drop = FALSE]
  dr <- kl2f_probe_set(e)
  if (!nrow(dr$sample)) kl2f_defect("no probe row is eligible (no first-table U2 fit that is ok with a map and whose K0 is eligible)", "S-4b")
  if (!is.null(expected) && nrow(dr$sample) > expected[["probe_max"]]) kl2f_defect(sprintf("the probe table has %d rows, at most %d", nrow(dr$sample), expected[["probe_max"]]), "S-4a")
  list(table = kl2f_probe_table(u2, dr$sample$row_id), draw = dr)
}
# `presence$k0_ok` FALSE rows, without the item R rows. NULL when there are none.
kl2f_make_u0 <- function(planned, presence, repro_table) {
  need <- presence[!(presence$k0_ok %in% TRUE), c("dataset_id", "arm"), drop = FALSE]
  need <- need[!(paste(need$dataset_id, need$arm) %in% paste(repro_table$dataset_id, repro_table$arm)), , drop = FALSE]
  if (!nrow(need)) return(NULL)
  pl <- planned[match(paste(need$dataset_id, need$arm), paste(planned$dataset_id, planned$arm)), , drop = FALSE]
  if (anyNA(pl$dataset_id)) kl2f_defect("a U0 row is not a planned row", "S-4a")
  kl2f_finish(list(kl2f_rows(pl, "F-L2d-U0")), "u0")
}
kl2f_make_units <- function(planned, in_pilot_ids, presence, expected = KL2F$expected) {
  d <- planned[!duplicated(planned$dataset_id), , drop = FALSE]
  d$in_pilot <- ifelse(d$dataset_id %in% in_pilot_ids, "in", "out")
  # L2D-FC fix1 (begin; finding 1): the default member of each (data set, arm), as fixed at step 4.10: K0 where it completed and passes identity (a) (presence k0_ok), else F-L2d-U0
  pk <- paste(presence$dataset_id, presence$arm); pl <- paste(planned$dataset_id, planned$arm)
  if (!all(pl %in% pk)) kl2f_defect(sprintf("%d planned (data set, arm) row(s) have no presence row: the units table is made after the presence table", sum(!(pl %in% pk))), "S-4a")
  dm <- ifelse(presence$k0_ok[match(pl, pk)] %in% TRUE, "K0", "F-L2d-U0")
  for (a in c("oracle", "default", "both")) { col <- paste0("dm_", a); d[[col]] <- ""; i <- match(paste(d$dataset_id, a), pl); d[[col]][!is.na(i)] <- dm[i[!is.na(i)]] }
  # L2D-FC fix1 (end)
  if (!is.null(expected) && nrow(d) != expected[["units"]]) kl2f_defect(sprintf("the frame holds %d data sets, the note %d", nrow(d), expected[["units"]]), "S-4a")
  kl2f_units_table(d)
}

# ---- the script ----------------------------------------------------------------------------------------------------------------

kl2f_mk_args <- function(a) {
  opt <- function(k, d = NULL) if (k %in% a) a[match(k, a) + 1L] else d
  list(mode = a[1L], l2d = opt("--l2d-root"), s1 = opt("--s1-dir"), s3 = opt("--s3-dir"), out = opt("--out"), first = opt("--first"), fit = opt("--fit"), presence = opt("--presence"),
       repro = opt("--repro-table"), u2 = opt("--u2-table"))
}
kl2f_mk_say <- function(...) cat(sprintf(...), "\n", sep = "")

kl2f_mk_main <- function(argv) {
  if (any(argv %in% c("--supersede", "--force"))) stop("refused: --supersede / --force is not an option of a stage-4 script", call. = FALSE)
  if (nzchar(Sys.getenv("KN_SUPERSEDE"))) stop("refused: KN_SUPERSEDE is set; a stage-4 label is never overwritten", call. = FALSE)
  A <- kl2f_mk_args(argv)
  if (is.na(A$mode) || !(A$mode %in% names(KL2F$tables))) stop("usage: kn_l2d_fc_make_tasks_Ver2.R repro|u2|probe|u0|units --l2d-root DIR --s1-dir DIR ...", call. = FALSE)
  if (is.null(A$l2d)) stop("--l2d-root is required", call. = FALSE)
  label <- basename(sub("/+$", "", A$l2d))
  if (!kl2f_label_ok(label)) stop(sprintf("refused: the results folder %s is not a stage-4 label folder (l2d_s4_<date>)", A$l2d), call. = FALSE)
  out <- if (is.null(A$out)) file.path(A$l2d, "tables") else A$out
  first_f <- A$first %||% file.path(out, "tasks_l2d_s4_first.tsv"); fit_f <- A$fit %||% file.path(out, "tasks_l2d_s4_fit.tsv")
  pres_f <- A$presence %||% file.path(out, "l2d_s4_fc_presence.tsv")
  kn_run2_assert_guard()
  needs_planned <- A$mode %in% c("u2", "repro", "u0", "units")
  planned <- NULL
  if (needs_planned) {
    if (is.null(A$s1)) stop("--s1-dir is required", call. = FALSE)
    frame <- kl2f_read_frame(A$s1)
    planned <- kl2f_planned(kl2f_read_task_table(first_f), kl2f_read_task_table(fit_f), frame)
    kl2f_mk_say("L2d stage 4 forecast tasks %s (%s), label %s: %d planned (data set, arm) rows on %d data sets", A$mode, KL2F$version, label, nrow(planned), length(unique(planned$dataset_id)))
  }
  presence <- NULL
  if (A$mode %in% c("repro", "probe", "u0", "units")) {   # L2D-FC fix1: units reads the presence table too (finding 1)
    presence <- kl2f_read_plain_tsv(pres_f, c("dataset_id", "arm", "group", "rate_id", "k0_ok", "eligible_repro", "t_completed"))
    presence$k0_ok <- presence$k0_ok == "TRUE"; presence$eligible_repro <- presence$eligible_repro == "TRUE"; presence$t_completed <- presence$t_completed == "TRUE"
    if (!is.null(planned) && !all(paste(planned$dataset_id, planned$arm) %in% paste(presence$dataset_id, presence$arm))) kl2f_defect("a planned row has no presence row", "S-4a")
  }
  tab <- NULL; note <- character(0)
  if (A$mode == "u2") tab <- kl2f_make_u2(planned)
  if (A$mode == "repro") { r <- kl2f_make_repro(planned, presence); tab <- r$table; kl2f_mk_write(r$draw$cells, file.path(out, "l2d_s4_fc_repro_cells.tsv")) }
  if (A$mode == "probe") {
    u2 <- kl2f_read_task_table(A$u2 %||% file.path(out, KL2F$tables[["u2"]]))
    first <- kl2f_read_task_table(first_f)
    root <- A$l2d
    ok_fit <- vapply(first$row_id, function(fid) {                               # the U2 fit completed with status ok and has a map: the record is opened (R_LIBS = lib_l2d_form)
      rid <- first$rate_id[match(fid, first$row_id)]
      f <- kn_run2_out_file(root, list(kind = "fit", method = "karst", rate_id = rid, row_id = fid))
      if (!(file.exists(f) && file.exists(paste0(f, ".run.tsv")))) return(FALSE)
      if (!identical(kn_run2_record_value(kn_run2_read_record(paste0(f, ".run.tsv")), "status"), "ok")) return(FALSE)
      r <- readRDS(f); identical(r$status, "ok") && !is.null(r$map)
    }, NA)
    r <- kl2f_make_probe(u2, presence, first$row_id, first$row_id[ok_fit])
    tab <- r$table; kl2f_mk_write(r$draw$cells, file.path(out, "l2d_s4_fc_probe_cells.tsv"))
    kl2f_mk_say("probe: %d of %d first-table U2 fits are ok with a map; %d row(s) taken", sum(ok_fit), length(ok_fit), nrow(tab))
  }
  if (A$mode == "u0") {
    rp <- kl2f_read_task_table(A$repro %||% file.path(out, KL2F$tables[["repro"]]))
    tab <- kl2f_make_u0(planned, presence, rp)
    if (is.null(tab)) { kl2f_mk_say("no F-L2d-U0 row is needed beyond item R: no u0 table is written (0 rows)"); kl2f_mk_manifest(out, character(0), c(first_f, fit_f, pres_f), 0L); return(invisible(0L)) }
  }
  if (A$mode == "units") {
    if (is.null(A$s3)) stop("--s3-dir is required", call. = FALSE)
    sel <- kl2f_read_plain_tsv(file.path(A$s3, "l2d_s3_select.tsv"), c("stratum", "dataset_id"))
    tab <- kl2f_make_units(planned, unique(sel$dataset_id), presence)   # L2D-FC fix1 (finding 1)
  }
  f <- file.path(out, KL2F$tables[[A$mode]]); kn_run2_write_tsv(tab, f)
  kl2f_mk_say("task table %s: %d rows", basename(f), nrow(tab))
  kl2f_mk_manifest(out, f, c(first_f, fit_f, if (file.exists(pres_f)) pres_f), nrow(tab))
  invisible(0L)
}
kl2f_mk_write <- function(x, f) { kn_run2_write_tsv(x, f); invisible(f) }
# The manifest (the form hpc/l2d_fc_submit_Ver2.sh reads: role, file, sha256): the outputs so far, the inputs of this call, and `provisional no`.
kl2f_mk_manifest <- function(out, outputs, inputs, n) {
  mf <- file.path(out, KL2F$manifest)
  old <- if (file.exists(mf)) kl2f_read_plain_tsv(mf) else NULL
  new <- rbind(if (length(outputs)) data.frame(role = "output", file = file.path("tables", basename(outputs)), sha256 = vapply(outputs, kn_run2_sha256, ""), stringsAsFactors = FALSE),
               data.frame(role = "input", file = inputs, sha256 = vapply(inputs, kn_run2_sha256, ""), stringsAsFactors = FALSE))
  rownames(new) <- NULL
  kn_run2_write_tsv(kl2f_manifest_update(old, new), mf)
  kl2f_mk_say("manifest %s: %d row(s)", basename(mf), nrow(kl2f_manifest_update(old, new)))
}

local({
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  if (!is.na(this) && identical(basename(this), "kn_l2d_fc_make_tasks_Ver2.R")) {
    Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
    source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) kn_guard first
    suppressPackageStartupMessages(library(digest))                                   # (2) packages and sources
    if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
    for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_measures.R", "kn_forecast_measures.R", "kn_e4_lib.R", "kn_e2_lib.R", "kn_l2d_fc_lib_Ver2.R"))
      source(file.path(Sys.getenv("KN_STUDY"), "R", f))
    argv <- commandArgs(trailingOnly = TRUE)
    kn_guard_install(sealed = file.path(Sys.getenv("KN_STUDY"), "isolation", "SEALED.tsv"), allowed = KN_ALLOWED, strict = TRUE)
    kn_split_guard_start()                                                             # (3) the guard, LAST
    if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)
    st <- tryCatch(kl2f_mk_main(argv), error = function(e) e)
    if (inherits(st, "error")) { message("kn_l2d_fc_make_tasks: ", conditionMessage(st)); quit(status = 1L) }
    quit(status = st)
  }
})
