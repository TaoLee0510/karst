# L2D_C.F3 (begin; replaces lines 1-24 of the original; header)
# kn_l2d_cpl_fc_make_tasks.R -- the forecast task tables of stage C of line L2d (step C.F3; design/D2d_COUPLING_FC_r4.md (sha256 729bae6a1673bcb300721c178d30c513ff9a2138d58ac6e8a445994955907ac2) 4, 6, 7).
# A MARKED COPY of R/kn_l2d_s6_fc_make_tasks_Ver2.R (stage 6's, sha256 9e576459ef6a2d7c85473a6cc53d3b47b94e487a7f66dcec950938b41580dbab, the version in code_set_s6_v6.txt). Every change is marked `L2D_C.F3`; every other line is the original's.
#   Rscript R/kn_l2d_cpl_fc_make_tasks.R MODE --l2d-root DIR [--option B] [--datasets T --populations T] [--out DIR] [--source-table T --s1-dir DIR --presence FILE]
#     --l2d-root   results_hpc/l2d/<label>; its last part must match ^l2d_cpl_ (stage C has one label and never writes anywhere else)
#     --datasets   l2d_cpl_datasets.tsv of step C.10 and --populations l2d_cpl_populations.tsv (tables with a `split` column: read only through the split guard); the data sets of the option are the plan
#     --option     one of note 4: B (default), B0, C, D. A needs the neutral forecast and the default arm and is refused
#     --out        default <l2d-root>/tables
#   MODE ref_first  tasks_l2d_cpl_fc_ref_first.tsv   the forecast from the true landscape T of the timing stage (slot 1: 198 data sets with B), method ref_true_landscape, purpose L2d-cpl-fc-ref
#        ref_main   tasks_l2d_cpl_fc_ref_main.tsv    T of the other 14 slots (1,782 with B)
#        fc_first   tasks_l2d_cpl_fc_fc_first.tsv    F-L2d-U0, F-L2d-U2, F-L2d-U3 of the timing stage (the forms of the option; oracle arm); fc_first_u4: F-L2d-U4a, F-L2d-U4b in a table of their own (they wait for the U4 mode gate)
#        fc_main    tasks_l2d_cpl_fc_fc_main.tsv     the same for the other slots; fc_main_u4 likewise
#        units      tasks_l2d_cpl_fc_units.tsv       one row per data set (purpose L2d-cpl-fc-units)
#        probe      tasks_l2d_cpl_fc_probe.tsv       rows TAKEN FROM the fc tables of slot 1 (equal in every column but `task`): two data sets per event-free level, one with the event, one of the twin, every form of the option; the data
#                   sets are drawn among those whose fits are ok with a map and whose T is completed (it opens the fit records: R_LIBS = lib_l2d_form3)
#        check      tasks_l2d_cpl_fc_check.tsv       R1 and R2 on stored data sets (--source-table: a task table with karst rows of stage 6 or package E; --s1-dir stage 1's tables for the groups; --presence the presence table of
#                   R/kn_l2d_cpl_fc_score.R --presence): two per (group, simulator) of bg-MG and chr (patchy), F-L2d-K0 in both arms and T, at most 24 rows
# Every mode writes its table and updates <out>/tasks_l2d_cpl_fc_manifest.tsv (role, file, sha256; the form hpc/l2d_cpl_fc_submit.sh reads). The counts of the option (note 4) are asserted: a difference is a stop S-CF. No random number is used.
# This file is also sourced by R/kn_l2d_cpl_fc_score.R for its functions; sourcing runs nothing.
# Setup order of rule 1 (PLAN_Ver5 5): kn_boot_guard first, packages and sources, kn_split_guard_start() LAST; kn_run2_assert_guard() before every read.   # L2D_C.F3
# L2D_C.F3 (end)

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
  out <- lapply(c("iso", "chr", "ctx", "bg-G", "bg-MG"), function(g) {   # L2D_C.F3
    f <- file.path(s1_dir, g, "l2d_datasets.tsv"); if (!file.exists(f)) return(NULL)
    kn_run2_assert_guard()
    hd <- strsplit(readLines(f, n = 1L, warn = FALSE), "\t", fixed = TRUE)[[1L]]
    miss <- setdiff(want, hd); if (length(miss)) kl2f_defect(sprintf("%s lacks: %s", f, paste(miss, collapse = ", ")), "S-6b")   # L2D-S6 change
    cc <- rep("NULL", length(hd)); names(cc) <- hd; cc[want] <- "character"
    kn_dev_rows(utils::read.delim(f, stringsAsFactors = FALSE, quote = "", comment.char = "", colClasses = cc, na.strings = "NA"))
  })
  x <- do.call(rbind, Filter(Negate(is.null), out))
  if (is.null(x) || !nrow(x)) kl2f_defect(paste("no stage-1 data-set table found under", s1_dir), "S-6b")   # L2D-S6 change
  x <- x[x$kept %in% c(TRUE, "TRUE"), c("dataset_id", "base_id", "group", "rate_id"), drop = FALSE]
  x <- x[order(x$dataset_id, method = "radix"), , drop = FALSE]; rownames(x) <- NULL
  if (anyDuplicated(x$dataset_id)) kl2f_defect("the frame lists a data set twice", "S-6b")   # L2D-S6 change
  x
}

# L2D_C.F3 (begin; replaces lines 65-135 of the original; the tables of stage C)
# ---- the tables (pure) ------------------------------------------------------------------------------------------------------   # L2D_C.F3
# The tables of an option from the planned data sets `frame` (kl2f_frame): T of the timing stage and of the rest, the forecasts of the forms (U0 and U2, U3 in one table; U4a, U4b in a table of their own, which waits for the
# gate of the U4 mode check), and the units table. `assert_counts`: the counts of note 4 (a stop S-CF).
kl2f_make_tables <- function(frame, option = "B", assert_counts = TRUE) {
  opt <- kl2f_option(option)
  fm <- paste0("F-L2d-", opt$forms)
  nonu4 <- c(KL2F$default_member, intersect(fm, c("F-L2d-U2", "F-L2d-U3"))); u4 <- intersect(fm, KL2F$u4_members)
  first <- frame[frame$stage == "timing", , drop = FALSE]; main <- frame[frame$stage == "main", , drop = FALSE]
  mk <- function(ds, vars, kind) if (!length(vars) || !nrow(ds)) NULL else kl2f_finish(lapply(vars, function(v) kl2f_rows(ds, v)), kind)
  out <- list(ref_first = if (nrow(first)) kl2f_finish(list(kl2f_ref_rows(first)), "ref_first"), ref_main = if (nrow(main)) kl2f_finish(list(kl2f_ref_rows(main)), "ref_main"),
              fc_first = mk(first, nonu4, "fc_first"), fc_first_u4 = mk(first, u4, "fc_first_u4"), fc_main = mk(main, nonu4, "fc_main"), fc_main_u4 = mk(main, u4, "fc_main_u4"),
              units = kl2f_units_table(frame, option))
  if (assert_counts) {
    want <- c(ref_first = opt$n_timing, ref_main = opt$n_datasets - opt$n_timing, fc_first = opt$n_timing * length(nonu4), fc_first_u4 = opt$n_timing * length(u4),
              fc_main = (opt$n_datasets - opt$n_timing) * length(nonu4), fc_main_u4 = (opt$n_datasets - opt$n_timing) * length(u4), units = opt$n_datasets)
    got <- vapply(names(want), function(k) if (is.null(out[[k]])) 0L else nrow(out[[k]]), 0L)
    if (!identical(unname(got), unname(as.integer(want)))) kl2f_defect(sprintf("the counts of option %s differ: %s", opt$name, paste(sprintf("%s %d (wanted %d)", names(want), got, as.integer(want))[got != want], collapse = "; ")), "S-CF")
  }   # L2D_C.F3
  out
}   # L2D_C.F3
# Whether a stored data set is on the patchy background (the check set takes bg-MG and chr on it, note 6): the condition id names the mixture J3 P4 g.
.kl2f_patchy <- function(condition_id) grepl("J3-?P4-?g", condition_id)
# The check table (note 6): R1 and R2 on eight STORED data sets: two per (group, simulator) of bg-MG and of chr on the patchy background, among those whose K0 is completed and passes identity (a) in both arms and whose T is
# completed (`presence`: dataset_id, arm, k0_ok, eligible_repro, t_completed). `src`: a task table with karst rows (id fields, n_tp, beta_own); `frame1`: stage 1's frame (dataset_id, group). Returns list(table, chosen).
kl2f_make_check <- function(src, frame1, presence, n = KL2F$n_repro_per_cell) {
  d <- src[!duplicated(src$dataset_id), , drop = FALSE]
  d$group <- frame1$group[match(d$dataset_id, frame1$dataset_id)]
  d <- d[d$rate_id == KL2F$rate & d$group %in% KL2F$check_groups & (d$group != "chr" | .kl2f_patchy(d$condition_id)), , drop = FALSE]
  ok_arm <- function(a) paste(presence$dataset_id, presence$arm)[presence$eligible_repro %in% TRUE & presence$arm == a]
  elig <- d$dataset_id %in% presence$dataset_id[presence$t_completed %in% TRUE] & paste(d$dataset_id, "oracle") %in% ok_arm("oracle") & paste(d$dataset_id, "default") %in% ok_arm("default")
  e <- d[elig, c("dataset_id", "group", "generator"), drop = FALSE]
  pick <- kl2f_draw(e)
  if (!nrow(pick)) kl2f_defect("no stored data set is eligible for R1 and R2 (K0 completed and passing identity (a) in both arms, T completed, bg-MG or chr on the patchy background)", "S-CF")
  ds <- d[match(pick$dataset_id, d$dataset_id), , drop = FALSE]
  rows <- list(kl2f_rows(ds, KL2F$k0_member, KL2F$purpose_check, "oracle"), kl2f_rows(ds, KL2F$k0_member, KL2F$purpose_check, "default"), kl2f_ref_rows(ds, KL2F$purpose_check))
  list(table = kl2f_finish(rows, "check"), chosen = pick)
}   # L2D_C.F3
# The probe's rows (note 6): the rows of the fc tables of slot 1 of the picked data sets. `src`: the fc tables of slot 1 bound; `units`: the units table (dataset_id, set_id); `fit_ok`: the fit ids that are ok with a map;
# `t_done`: the data sets whose T is completed. A data set is eligible when every form row of it has such a fit. Returns the probe table.
kl2f_make_probe <- function(src, units, fit_ok, t_done) {
  by <- split(src$fit_ids %in% fit_ok, src$dataset_id)
  elig <- names(by)[vapply(by, all, NA)]
  elig <- intersect(elig, t_done)
  u <- units[units$dataset_id %in% elig, c("dataset_id", "set_id"), drop = FALSE]
  names(u)[2L] <- "set"
  pick <- kl2f_probe_pick(u)
  if (!nrow(pick)) kl2f_defect("no data set of slot 1 is eligible for the probe (every fit ok with a map and T completed)", "S-CF")
  kl2f_probe_table(src, src$row_id[src$dataset_id %in% pick$dataset_id])
}   # L2D_C.F3
# L2D_C.F3 (end)

# L2D_C.F3 (begin; replaces lines 137-212 of the original; the arguments and the modes of stage C)
# ---- the script ----------------------------------------------------------------------------------------------------------------   # L2D_C.F3
kl2f_mk_args <- function(a) {   # L2D_C.F3
  opt <- function(k, d = NULL) if (k %in% a) a[match(k, a) + 1L] else d   # L2D_C.F3
  list(mode = a[1L], l2d = opt("--l2d-root"), datasets = opt("--datasets"), populations = opt("--populations"), option = opt("--option", "B"), out = opt("--out"), source = opt("--source-table"),
       s1 = opt("--s1-dir"), presence = opt("--presence"))
}   # L2D_C.F3
kl2f_mk_say <- function(...) cat(sprintf(...), "\n", sep = "")   # L2D_C.F3
# the fit records the probe opens: status ok with a map (R_LIBS = lib_l2d_form3: the records hold objects of the fit library)
.kl2f_fit_has_map <- function(root, rate, fit_id) {
  f <- kn_run2_out_file(root, list(kind = "fit", method = "karst", rate_id = rate, row_id = fit_id))
  if (!(file.exists(f) && file.exists(paste0(f, ".run.tsv")))) return(FALSE)
  if (!identical(kn_run2_record_value(kn_run2_read_record(paste0(f, ".run.tsv")), "status"), "ok")) return(FALSE)
  r <- readRDS(f); identical(r$status, "ok") && !is.null(r$map)
}   # L2D_C.F3
kl2f_mk_main <- function(argv) {   # L2D_C.F3
  if (any(argv %in% c("--supersede", "--force"))) stop("refused: --supersede / --force is not an option of a stage-C script", call. = FALSE)
  if (nzchar(Sys.getenv("KN_SUPERSEDE"))) stop("refused: KN_SUPERSEDE is set; a stage-C label is never overwritten", call. = FALSE)
  A <- kl2f_mk_args(argv)   # L2D_C.F3
  if (is.na(A$mode) || !(A$mode %in% names(KL2F$tables))) stop("usage: kn_l2d_cpl_fc_make_tasks.R check|ref_first|ref_main|probe|fc_first|fc_first_u4|fc_main|fc_main_u4|units --l2d-root DIR ...", call. = FALSE)
  if (is.null(A$l2d)) stop("--l2d-root is required", call. = FALSE)   # L2D_C.F3
  label <- basename(sub("/+$", "", A$l2d))   # L2D_C.F3
  if (!kl2f_label_ok(label)) stop(sprintf("refused: the results folder %s is not a stage-C label folder (l2d_cpl_<date>)", A$l2d), call. = FALSE)
  out <- if (is.null(A$out)) file.path(A$l2d, "tables") else A$out   # L2D_C.F3
  kn_run2_assert_guard()   # L2D_C.F3
  tab <- NULL
  if (A$mode == "check") {
    if (is.null(A$source) || is.null(A$s1) || is.null(A$presence)) stop("check needs --source-table, --s1-dir and --presence", call. = FALSE)
    src <- kl2f_read_task_table(A$source); frame1 <- kl2f_read_frame(A$s1)
    pres <- kl2f_read_plain_tsv(A$presence, c("dataset_id", "arm", "eligible_repro", "t_completed"))
    pres$eligible_repro <- pres$eligible_repro == "TRUE"; pres$t_completed <- pres$t_completed == "TRUE"
    r <- kl2f_make_check(src, frame1, pres); tab <- r$table
    kl2f_mk_say("check: %d stored data set(s) chosen, %d rows", nrow(r$chosen), nrow(tab))
    inputs <- c(A$source, A$presence)
  } else {
    if (is.null(A$datasets) || is.null(A$populations)) stop("--datasets and --populations are required", call. = FALSE)
    ds <- kl2f_read_task_table(A$datasets); pops <- kl2f_read_task_table(A$populations); pops$beta <- as.numeric(pops$beta)
    frame <- kl2f_frame(ds, pops, A$option, assert_counts = TRUE)
    kl2f_mk_say("L2d stage C forecast tasks %s, label %s, option %s: %d data sets (%d of the timing stage)", A$mode, label, A$option, nrow(frame), sum(frame$stage == "timing"))
    inputs <- c(A$datasets, A$populations)
    if (A$mode == "probe") {
      fcs <- lapply(c("fc_first", "fc_first_u4"), function(k) { f <- file.path(out, KL2F$tables[[k]]); if (file.exists(f)) kl2f_read_task_table(f) else NULL })
      src <- do.call(rbind, Filter(Negate(is.null), fcs))
      if (is.null(src)) stop("the probe needs the fc tables of slot 1 (fc_first, fc_first_u4) in the output folder", call. = FALSE)
      units <- kl2f_read_task_table(file.path(out, KL2F$tables[["units"]]))
      fit_ok <- unique(src$fit_ids[vapply(seq_len(nrow(src)), function(i) .kl2f_fit_has_map(A$l2d, src$rate_id[i], src$fit_ids[i]), NA)])
      tids <- unique(src$dataset_id)
      t_done <- tids[vapply(tids, function(d) kn_run2_row_state(kn_run2_out_file(A$l2d, list(kind = "forecast", method = "ref_true_landscape", rate_id = KL2F$rate, row_id = kn_run2_fc_id(d, "ref_true_landscape", "both", "none")))) %in% c("ok", "partial"), NA)]
      tab <- kl2f_make_probe(src, units, fit_ok, t_done)
      inputs <- c(inputs, file.path(out, KL2F$tables[["units"]]))
    } else {
      tab <- kl2f_make_tables(frame, A$option, assert_counts = TRUE)[[A$mode]]
      if (is.null(tab)) { kl2f_mk_say("the option has no row for %s: no table is written (0 rows)", A$mode); return(invisible(0L)) }
    }
  }   # L2D_C.F3
  f <- file.path(out, KL2F$tables[[A$mode]]); kn_run2_write_tsv(tab, f)   # L2D_C.F3
  kl2f_mk_say("task table %s: %d rows", basename(f), nrow(tab))   # L2D_C.F3
  kl2f_mk_manifest(out, f, inputs, nrow(tab))
  invisible(0L)   # L2D_C.F3
}   # L2D_C.F3
# L2D_C.F3 (end)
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

local({
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  if (!is.na(this) && identical(basename(this), "kn_l2d_cpl_fc_make_tasks.R")) {   # L2D-S6 change   # L2D-S6 fix1   # L2D_C.F3
    Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
    source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) kn_guard first
    suppressPackageStartupMessages(library(digest))                                   # (2) packages and sources
    if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
    for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_measures.R", "kn_forecast_measures.R", "kn_e4_lib.R", "kn_e2_lib.R", "kn_l2d_cpl_fc_lib.R"))   # L2D-S6 change   # L2D_C.F3
      source(file.path(Sys.getenv("KN_STUDY"), "R", f))
    argv <- commandArgs(trailingOnly = TRUE)
    kn_guard_install(sealed = file.path(Sys.getenv("KN_STUDY"), "isolation", "SEALED.tsv"), allowed = KN_ALLOWED, strict = TRUE)
    kn_split_guard_start()                                                             # (3) the guard, LAST
    if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)
    st <- tryCatch(kl2f_mk_main(argv), error = function(e) e)
    if (inherits(st, "error")) { message("kn_l2d_cpl_fc_make_tasks: ", conditionMessage(st)); quit(status = 1L) }   # L2D-S6 change   # L2D_C.F3
    quit(status = st)
  }
})
