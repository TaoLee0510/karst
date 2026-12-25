# Ver2 of R/kn_l2d_s6_fc_make_tasks.R: the fix round of L2D_6.4 after audit 6.5 (log/L2D_6.5.md, briefs/L2D_6.5_fixB.md); R/kn_l2d_s6_fc_make_tasks.R is unchanged. Every changed line is marked `L2D-S6 fix1`; the marks of Ver1 (`L2D-S6 change`) stay. Changes: S6 (a form with no probe row is a stop S-6c); the names of the Ver2 files.   # L2D-S6 fix1
# L2D-S6 change (begin; replaces lines 1-17 of the original: the header)
# kn_l2d_s6_fc_make_tasks_Ver2.R -- the forecast task tables of stage 6 of line L2d (step 6.4, code B; design/D2d_U3U4_r2.md (sha256 083f41fe2e9c026d210a9c741d7444028872b622a2863ffdbf9e3ca7a4fdcb27) 15.2, 15.3).   # L2D-S6 fix1
# A MARKED COPY of R/kn_l2d_fc_make_tasks_Ver2.R (stage 4's, sha256 0d91a498b0a190b9101f2bac24149c586ac10da0f6fdda9c2e1f5e0daaafa780, the version in force). Every change is marked `L2D-S6 change`; every other line is the original's.
#   Rscript R/kn_l2d_s6_fc_make_tasks_Ver2.R MODE --l2d-root DIR --s1-dir DIR [--s3-dir DIR] [--out DIR] [--first TABLE] [--fit TABLE] [--presence FILE] [--repro-table TABLE] [--fc-table TABLE] [--xb-table TABLE] [--hng-list FILE]   # L2D-S6 fix1
#     --l2d-root  results_hpc/l2d/<label>; its last part must match ^l2d_s6_ (stage 6 has one label and never writes anywhere else)
#     --s1-dir    stage 1's tables: <s1-dir>/<group>/l2d_datasets.tsv (development rows, through the guard; only the columns dataset_id, split, base_id, group, rate_id, kept)
#     --s3-dir    (units) stage 3's tables folder: l2d_s3_select.tsv (stratum, dataset_id, arms: no `split` column) names the strata of every (data set, arm)
#     --out       default <l2d-root>/tables; --first and --fit default to <out>/tasks_l2d_s6_check.tsv and tasks_l2d_s6_pilot.tsv (code A's fit task tables, read through the guard)
#     --presence  default <out>/l2d_s6_fc_presence.tsv (written by R/kn_l2d_s6_fc_score_Ver2.R --presence; it carries no `split` column)   # L2D-S6 fix1
#     --hng-list  the rows the rule of step 6.0 drew for stratum `hng` (columns dataset_id, rate_id; oracle arm), when it drew any: they add one planned (data set, arm) each
#   MODE fc       tasks_l2d_s6_fc_fc.tsv       576 planned rows x 3 forms = 1,728 rows (and the hng rows), variants F-L2d-U3, F-L2d-U4a, F-L2d-U4b, fit variants L2d-U3, L2d-U4a, L2d-U4b (rule (a) of D4)
#   MODE xb       tasks_l2d_s6_fc_xb.tsv       the same rows with the -xb variants F-L2d-<F>-xb, fit variants L2d-<F>-xb: the records of the second export (rule (b)), purpose L2d-s6-fc-xb (U 15.3)
#   MODE repro    tasks_l2d_s6_fc_repro.tsv    at most 30 rows, variant F-L2d-U0: item R on the check set in both arms (the planned rows of the check table whose K0 completed and passes identity (a))
#   MODE probe    tasks_l2d_s6_fc_probe.tsv    at most 30 rows per form TAKEN FROM the fc table (equal in every column but `task`): the check set's rows whose fit is ok with a map, whose K0 is eligible and whose T is a completed
#                                              record (needs R_LIBS = lib_l2d_form3: it opens the fit records)
#   MODE xbprobe  tasks_l2d_s6_fc_xbprobe.tsv  the same from the xb table (it opens the export records, under lib_l2d_form3)
#   MODE u0       tasks_l2d_s6_fc_u0.tsv       variant F-L2d-U0: one row per (data set, arm) where K0 is absent or fails identity (a), without the rows of item R (0 expected; no table is written when 0)
#   MODE units    tasks_l2d_s6_fc_units.tsv    476 rows (and the hng data sets), one per data set (purpose L2d-s6-fc-units): the columns dm_oracle, dm_default, dm_both name the default member fixed at step 6.12 for each arm
#                                              (K0 where the presence table says k0_ok, else F-L2d-U0) and strata_oracle, strata_default, strata_both the strata of stage 3's selection table
# Every mode writes its table and updates <out>/tasks_l2d_s6_fc_manifest.tsv (role, file, sha256; the form hpc/l2d_s6_fc_submit.sh reads). Counts the code must reach: 576 planned rows (and the hng rows), 476 data sets (and the hng data sets);
# a difference is a stop S-6b. No random number is used. This file is also sourced by R/kn_l2d_s6_fc_score_Ver2.R for its functions; sourcing runs nothing.   # L2D-S6 fix1
# Setup order of rule 1 (PLAN_Ver5 5): kn_boot_guard first, packages and sources, kn_split_guard_start() LAST; kn_run2_assert_guard() before every read.
# L2D-S6 change (end)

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

# ---- the tables (pure) ------------------------------------------------------------------------------------------------------

# L2D-S6 change (begin; replaces lines 60-63 of the original: the fc table of the three forms and the xb table)
# The fc table (U 15.2): one forecast per planned (data set, arm) and form. `n_hng`: the number of rows of the hng list (they add planned rows).
kl2f_make_fc <- function(planned, expected = KL2F$expected, n_hng = 0L) {
  if (!is.null(expected) && nrow(planned) != expected[["planned"]] + n_hng) kl2f_defect(sprintf("the fit tables plan %d (data set, arm) rows, the plan %d", nrow(planned), expected[["planned"]] + n_hng), "S-6b")
  kl2f_finish(lapply(KL2F$fit_members, function(v) kl2f_rows(planned, v)), "fc")
}
# The xb table (U 15.3): the same rows with the -xb variants, whose fits are the records the export task wrote.
kl2f_make_xb <- function(planned, expected = KL2F$expected, n_hng = 0L) {
  if (!is.null(expected) && nrow(planned) != expected[["planned"]] + n_hng) kl2f_defect(sprintf("the fit tables plan %d (data set, arm) rows, the plan %d", nrow(planned), expected[["planned"]] + n_hng), "S-6b")
  kl2f_finish(lapply(KL2F$xb_members, function(v) kl2f_rows(planned, v)), "xb")
}
# L2D-S6 change (end)
# L2D-S6 change (begin; replaces lines 64-74 of the original: item R on the check set in both arms, no draw)
# `presence`: dataset_id, group, rate_id, arm, k0_ok (completed and identity (a)), eligible_repro (k0_ok and status ok or partial). Item R (U 6.3): the planned rows of the check set (planned$in_check), both arms, among the
# K0 that completed ok or partial and pass identity (a): at most 30 rows. Returns list(table, n_check).
kl2f_make_repro <- function(planned, presence, expected = KL2F$expected) {
  e <- presence[presence$eligible_repro %in% TRUE, c("dataset_id", "arm"), drop = FALSE]
  chk <- planned[planned$in_check %in% TRUE, , drop = FALSE]
  pl <- chk[paste(chk$dataset_id, chk$arm) %in% paste(e$dataset_id, e$arm), , drop = FALSE]
  if (!nrow(pl)) kl2f_defect("no data set of the check set is eligible for item R (no K0 that completed and passes identity (a))", "S-6c")
  tab <- kl2f_finish(list(kl2f_rows(pl, "F-L2d-U0")), "repro")
  if (!is.null(expected) && nrow(tab) > expected[["repro"]]) kl2f_defect(sprintf("the item R table has %d rows, at most %d", nrow(tab), expected[["repro"]]), "S-6b")
  list(table = tab, n_check = nrow(chk))
}
# L2D-S6 change (end)
# L2D-S6 change (begin; replaces lines 75-86 of the original: the probes are the check set's rows, per form)
# `src`: the fc table (probe) or the xb table (xbprobe); `check`: the (data set, arm) of the check set; `fit_ok`: the fit ids (of the new forms or of the export records) that are ok with a map. A probe row needs a K0 that
# is eligible AND a completed T record (check (b) compares T's parent only where T exists). Returns list(table, n_by_variant): at most 30 rows per form, taken from `src` (equal in every column but task).
kl2f_make_probe <- function(src, presence, check, fit_ok, expected = KL2F$expected, kind = "probe") {
  keep <- src$fit_ids %in% fit_ok & paste(src$dataset_id, src$arm) %in% paste(check$dataset_id, check$arm)
  e <- src[keep, , drop = FALSE]
  good <- presence$eligible_repro %in% TRUE & presence$t_completed %in% TRUE
  e <- e[paste(e$dataset_id, e$arm) %in% paste(presence$dataset_id[good], presence$arm[good]), , drop = FALSE]
  if (!nrow(e)) kl2f_defect("no probe row is eligible (no check-set fit that is ok with a map and whose K0 is eligible and whose T is completed)", "S-6c")
  # L2D-S6 fix1 (begin; S6 of the audit 6.5): a form with no probe row is untested, a stop; fewer than 30 rows but at least one is not
  zero <- setdiff(if (kind == "xbprobe") KL2F$xb_members else KL2F$fit_members, e$variant)
  if (length(zero)) kl2f_defect(sprintf("no probe row for %s: a form with no probe row is untested", paste(zero, collapse = ", ")), "S-6c")
  # L2D-S6 fix1 (end)
  if (!is.null(expected) && any(table(e$variant) > expected[["probe_form"]])) kl2f_defect(sprintf("the probe table has more than %d rows of a form", expected[["probe_form"]]), "S-6b")
  list(table = kl2f_probe_table(src, e$row_id, kind), n_by_variant = table(e$variant))
}
# L2D-S6 change (end)
# `presence$k0_ok` FALSE rows, without the item R rows. NULL when there are none.
kl2f_make_u0 <- function(planned, presence, repro_table) {
  need <- presence[!(presence$k0_ok %in% TRUE), c("dataset_id", "arm"), drop = FALSE]
  need <- need[!(paste(need$dataset_id, need$arm) %in% paste(repro_table$dataset_id, repro_table$arm)), , drop = FALSE]
  if (!nrow(need)) return(NULL)
  pl <- planned[match(paste(need$dataset_id, need$arm), paste(planned$dataset_id, planned$arm)), , drop = FALSE]
  if (anyNA(pl$dataset_id)) kl2f_defect("a U0 row is not a planned row", "S-6b")   # L2D-S6 change
  kl2f_finish(list(kl2f_rows(pl, "F-L2d-U0")), "u0")
}
# L2D-S6 change (begin; replaces lines 96-107 of the original: the units table carries the strata of each arm)
# `sel`: stage 3's selection table (dataset_id, stratum, arms); `hng`: the hng list or NULL; `n_hng_ds`: the number of its data sets that are not in `sel` (they add data sets).
kl2f_make_units <- function(planned, sel, presence, expected = KL2F$expected, hng = NULL, n_hng_ds = 0L) {
  d <- planned[!duplicated(planned$dataset_id), , drop = FALSE]
  d$in_pilot <- "in"
  # the default member of each (data set, arm), as fixed at step 6.12: K0 where it completed and passes identity (a) (presence k0_ok), else F-L2d-U0
  pk <- paste(presence$dataset_id, presence$arm); pl <- paste(planned$dataset_id, planned$arm)
  if (!all(pl %in% pk)) kl2f_defect(sprintf("%d planned (data set, arm) row(s) have no presence row: the units table is made after the presence table", sum(!(pl %in% pk))), "S-6b")
  dm <- ifelse(presence$k0_ok[match(pl, pk)] %in% TRUE, "K0", "F-L2d-U0")
  for (a in c("oracle", "default", "both")) {
    col <- paste0("dm_", a); d[[col]] <- ""; i <- match(paste(d$dataset_id, a), pl); d[[col]][!is.na(i)] <- dm[i[!is.na(i)]]
    cs <- paste0("strata_", a); d[[cs]] <- ""; has <- !is.na(i)
    d[[cs]][has] <- vapply(which(has), function(r) kl2f_strata_of(sel, d$dataset_id[r], a, hng), "")
  }
  if (!is.null(expected) && nrow(d) != expected[["units"]] + n_hng_ds) kl2f_defect(sprintf("the pilot holds %d data sets, the plan %d", nrow(d), expected[["units"]] + n_hng_ds), "S-6b")
  kl2f_units_table(d)
}
# L2D-S6 change (end)

# ---- the script ----------------------------------------------------------------------------------------------------------------

# L2D-S6 change (begin; replaces lines 111-176 of the original: the arguments and the modes of stage 6)
kl2f_mk_args <- function(a) {
  opt <- function(k, d = NULL) if (k %in% a) a[match(k, a) + 1L] else d
  list(mode = a[1L], l2d = opt("--l2d-root"), s1 = opt("--s1-dir"), s3 = opt("--s3-dir"), out = opt("--out"), first = opt("--first"), fit = opt("--fit"), presence = opt("--presence"),
       repro = opt("--repro-table"), fc = opt("--fc-table"), xb = opt("--xb-table"), hng = opt("--hng-list"))
}
kl2f_mk_say <- function(...) cat(sprintf(...), "\n", sep = "")

kl2f_mk_main <- function(argv) {
  if (any(argv %in% c("--supersede", "--force"))) stop("refused: --supersede / --force is not an option of a stage-6 script", call. = FALSE)
  if (nzchar(Sys.getenv("KN_SUPERSEDE"))) stop("refused: KN_SUPERSEDE is set; a stage-6 label is never overwritten", call. = FALSE)
  A <- kl2f_mk_args(argv)
  if (is.na(A$mode) || !(A$mode %in% names(KL2F$tables))) stop("usage: kn_l2d_s6_fc_make_tasks_Ver2.R repro|fc|probe|u0|units|xb|xbprobe --l2d-root DIR --s1-dir DIR ...", call. = FALSE)   # L2D-S6 fix1
  if (is.null(A$l2d)) stop("--l2d-root is required", call. = FALSE)
  label <- basename(sub("/+$", "", A$l2d))
  if (!kl2f_label_ok(label)) stop(sprintf("refused: the results folder %s is not a stage-6 label folder (l2d_s6_<date>)", A$l2d), call. = FALSE)
  out <- if (is.null(A$out)) file.path(A$l2d, "tables") else A$out
  first_f <- A$first %||% file.path(out, "tasks_l2d_s6_check.tsv"); fit_f <- A$fit %||% file.path(out, "tasks_l2d_s6_pilot.tsv")
  pres_f <- A$presence %||% file.path(out, "l2d_s6_fc_presence.tsv")
  kn_run2_assert_guard()
  hng <- if (!is.null(A$hng)) kl2f_read_plain_tsv(A$hng, c("dataset_id", "rate_id")) else NULL
  n_hng <- if (is.null(hng)) 0L else nrow(hng)
  needs_planned <- A$mode %in% c("fc", "xb", "repro", "u0", "units")
  planned <- NULL
  if (needs_planned) {
    if (is.null(A$s1)) stop("--s1-dir is required", call. = FALSE)
    frame <- kl2f_read_frame(A$s1)
    planned <- kl2f_planned(kl2f_read_task_table(first_f), kl2f_read_task_table(fit_f), frame)
    kl2f_mk_say("L2d stage 6 forecast tasks %s (%s), label %s: %d planned (data set, arm) rows on %d data sets", A$mode, KL2F$version, label, nrow(planned), length(unique(planned$dataset_id)))
  }
  presence <- NULL
  if (A$mode %in% c("repro", "probe", "xbprobe", "u0", "units")) {
    presence <- kl2f_read_plain_tsv(pres_f, c("dataset_id", "arm", "group", "rate_id", "k0_ok", "eligible_repro", "t_completed"))
    presence$k0_ok <- presence$k0_ok == "TRUE"; presence$eligible_repro <- presence$eligible_repro == "TRUE"; presence$t_completed <- presence$t_completed == "TRUE"
    if (!is.null(planned) && !all(paste(planned$dataset_id, planned$arm) %in% paste(presence$dataset_id, presence$arm))) kl2f_defect("a planned row has no presence row", "S-6b")
  }
  tab <- NULL; note <- character(0)
  if (A$mode == "fc") tab <- kl2f_make_fc(planned, n_hng = n_hng)
  if (A$mode == "xb") tab <- kl2f_make_xb(planned, n_hng = n_hng)
  if (A$mode == "repro") { r <- kl2f_make_repro(planned, presence); tab <- r$table; kl2f_mk_say("item R: %d of %d check-set rows are eligible", nrow(tab), r$n_check) }
  if (A$mode %in% c("probe", "xbprobe")) {
    xbm <- A$mode == "xbprobe"
    src <- kl2f_read_task_table(if (xbm) (A$xb %||% file.path(out, KL2F$tables[["xb"]])) else (A$fc %||% file.path(out, KL2F$tables[["fc"]])))
    first <- kl2f_read_task_table(first_f)
    check <- first[first$variant == "L2d-U3", c("dataset_id", "arm"), drop = FALSE]
    root <- A$l2d
    in_check <- paste(src$dataset_id, src$arm) %in% paste(check$dataset_id, check$arm)
    ok_fit <- rep(FALSE, nrow(src))
    ok_fit[in_check] <- vapply(which(in_check), function(i) {                       # the fit (or export) record completed with status ok and has a map: the record is opened (R_LIBS = lib_l2d_form3)
      f <- kn_run2_out_file(root, list(kind = "fit", method = "karst", rate_id = src$rate_id[i], row_id = src$fit_ids[i]))
      if (!(file.exists(f) && file.exists(paste0(f, ".run.tsv")))) return(FALSE)
      if (!identical(kn_run2_record_value(kn_run2_read_record(paste0(f, ".run.tsv")), "status"), "ok")) return(FALSE)
      r <- readRDS(f); identical(r$status, "ok") && !is.null(r$map)
    }, NA)
    r <- kl2f_make_probe(src, presence, check, src$fit_ids[ok_fit], kind = A$mode)
    tab <- r$table
    kl2f_mk_say("%s: %d of %d check-set rows have a fit that is ok with a map; %d row(s) taken (%s)", A$mode, sum(ok_fit), sum(in_check), nrow(tab), paste(names(r$n_by_variant), as.vector(r$n_by_variant), sep = ":", collapse = " "))
  }
  if (A$mode == "u0") {
    rp <- kl2f_read_task_table(A$repro %||% file.path(out, KL2F$tables[["repro"]]))
    tab <- kl2f_make_u0(planned, presence, rp)
    if (is.null(tab)) { kl2f_mk_say("no F-L2d-U0 row is needed beyond item R: no u0 table is written (0 rows)"); kl2f_mk_manifest(out, character(0), c(first_f, fit_f, pres_f), 0L); return(invisible(0L)) }
  }
  if (A$mode == "units") {
    if (is.null(A$s3)) stop("--s3-dir is required", call. = FALSE)
    sel <- kl2f_read_plain_tsv(file.path(A$s3, "l2d_s3_select.tsv"), c("stratum", "dataset_id", "arms"))
    tab <- kl2f_make_units(planned, sel, presence, hng = hng, n_hng_ds = if (is.null(hng)) 0L else length(setdiff(unique(hng$dataset_id), unique(sel$dataset_id))))
  }
  f <- file.path(out, KL2F$tables[[A$mode]]); kn_run2_write_tsv(tab, f)
  kl2f_mk_say("task table %s: %d rows", basename(f), nrow(tab))
  kl2f_mk_manifest(out, f, c(first_f, fit_f, if (file.exists(pres_f)) pres_f, A$hng), nrow(tab))
  invisible(0L)
}
# L2D-S6 change (end)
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
  if (!is.na(this) && identical(basename(this), "kn_l2d_s6_fc_make_tasks_Ver2.R")) {   # L2D-S6 change   # L2D-S6 fix1
    Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
    source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) kn_guard first
    suppressPackageStartupMessages(library(digest))                                   # (2) packages and sources
    if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
    for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_measures.R", "kn_forecast_measures.R", "kn_e4_lib.R", "kn_e2_lib.R", "kn_l2d_s6_fc_lib.R"))   # L2D-S6 change
      source(file.path(Sys.getenv("KN_STUDY"), "R", f))
    argv <- commandArgs(trailingOnly = TRUE)
    kn_guard_install(sealed = file.path(Sys.getenv("KN_STUDY"), "isolation", "SEALED.tsv"), allowed = KN_ALLOWED, strict = TRUE)
    kn_split_guard_start()                                                             # (3) the guard, LAST
    if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)
    st <- tryCatch(kl2f_mk_main(argv), error = function(e) e)
    if (inherits(st, "error")) { message("kn_l2d_s6_fc_make_tasks: ", conditionMessage(st)); quit(status = 1L) }   # L2D-S6 change
    quit(status = st)
  }
})
