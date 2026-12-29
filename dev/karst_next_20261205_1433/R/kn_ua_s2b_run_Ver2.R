# kn_ua_s2b_run_Ver2.R -- made from R/kn_ua_s2b_run.R (sha256 e93c9645944cc7453f3e84f8009dec3684742556f6cabd17489ccaaaea4bdad9) by UA_2B.1f (briefs/UA_2B.1f_fix.md). Changed: it sources and names the _Ver2 files.
# kn_ua_s2b_run_Ver2.R -- the driver of line UA, stage 2B: one row of a task table (true-rate bundle, default-rate bundle, forecast, unit record) by the frozen task functions. A new file.
#
#   Rscript R/kn_ua_s2b_run_Ver2.R TABLE TASK [TAG]      TABLE: a table of ROOT/tables; ROOT = the folder of TABLE's tables folder; TAG (u followed by digits) for unit rows.
#   R_LIBS: the alfakR library of the frozen code and, for bundles and forecasts, the karst library the manifest names.
# Exit codes: 0 done, 1 a defect or a failed check, 3 an input is missing, 4 out of memory, 5 a guard refused a read.

kua2b_run_row <- function(study, table_file, task_no, tag = NULL, det_dir = file.path(study, "build", "ua_det"), land_cells = NULL, rules = km_rules) {
  table_file <- kl2g_abs(table_file, study)
  kua2b_no_old(table_file)
  root <- kua2b_root(study, dirname(dirname(table_file)))
  run <- kua2b_start(study, root)
  if (!identical(table_file, file.path(root, "tables", basename(table_file)))) kua2b_stop("refused: the table must be one of the tables of its label")
  A <- kua2b_allowed(root)
  if (!identical(A$mode, run)) kua2b_stop("refused: the tables of this label were made in another mode")
  man <- kub22_manifest(root, "main")
  if (!(basename(table_file) %in% man$file[man$role == "output"])) kua2b_stop("refused: the table is not in the manifest of its label")
  tab <- kl2g_read_table(table_file)
  row <- tab[tab$task == task_no, , drop = FALSE]
  if (nrow(row) != 1L) kua2b_stop(sprintf("task %d is not exactly one development row of %s", task_no, basename(table_file)))
  row <- as.list(row)
  if (!(row$dataset_id %in% A$ids)) kua2b_stop("refused: the data set is not in the list of this label")
  kua2b_no_old(row)
  if (identical(row$kind, "bundle")) {
    if (identical(row$ua_fit, "true")) kua2_fit_task(study, root, table_file, task_no) else kua22_fit_task(study, root, table_file, task_no)
  } else if (identical(row$kind, "forecast")) {
    if (identical(row$ua_fit, "true")) {
      # the bundle exists only now: its sha256 goes into a copy of the row, which the frozen task reads and checks
      sha <- kub22_done_sha(kua22_bundle_file(root, root, row$ua_fit, row$rate_id, row$dataset_id))
      if (is.na(sha)) kl2g_missing(paste("the bundle of this data set is not completed:", row$dataset_id))
      bound <- tab[tab$task == task_no, , drop = FALSE]
      bound$bundle_sha <- sha
      for (n in names(bound)) if (is.numeric(bound[[n]])) bound[[n]] <- format(bound[[n]], digits = 17, trim = TRUE)
      f <- file.path(root, "tables_bound", paste0(row$row_id, ".tsv"))
      kua2_assert_out(f, root); dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE)
      kn_run2_write_tsv(bound, f)
      kua22_fc_task(study, root, root, f, task_no, det_dir)
    } else kua22_fc_task(study, root, root, table_file, task_no, det_dir)
  } else if (identical(row$kind, "units")) {
    if (is.null(tag)) kua2b_stop("a units row needs a tag u followed by digits")
    assign("kua2b_row", row, globalenv())
    if (is.null(land_cells)) land_cells <- kub22_land_cells(study)
    kub22_units_task(study, root, tag, table_file, task_no, land_cells = land_cells, rules = rules)
  } else kua2b_stop(paste("unknown kind of row:", row$kind))
  invisible(0L)
}

if (identical(basename(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "kn_ua_s2b_run_Ver2.R")) {
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
  source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
  suppressPackageStartupMessages(library(digest))
  if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
  source(file.path(KN_STUDY, "R", "kn_ua_s2b_lib_Ver2.R"))
  kua2b_load(KN_STUDY)
  args <- commandArgs(trailingOnly = TRUE)
  if (!(length(args) %in% 2:3) || is.na(suppressWarnings(as.integer(args[[2L]])))) stop("usage: kn_ua_s2b_run_Ver2.R TABLE TASK [TAG]", call. = FALSE)
  if (nzchar(Sys.getenv("KN_SUPERSEDE"))) stop("KN_SUPERSEDE is set: a label is never overwritten", call. = FALSE)
  if (nzchar(Sys.getenv("KN_E2_TEST_ENGINE_POP"))) stop("KN_E2_TEST_ENGINE_POP is set: a run uses the full engine size", call. = FALSE)
  for (p in c("karst", "alfakR", "transport")) if (requireNamespace(p, quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace(p)))
  r <- tryCatch({
    kub22_guard_on(KN_STUDY)
    kn_split_guard_start()
    kua2b_run_row(KN_STUDY, args[[1L]], as.integer(args[[2L]]), if (length(args) == 3L) args[[3L]])
  }, error = function(e) e)
  if (inherits(r, "error")) {
    code <- if (inherits(r, c("kn_sealed_split_read", "kn_sealed_read", "kn_outside_allowed_read"))) KR2$exit_guard else
            if (grepl(KR2$resource_error, conditionMessage(r), ignore.case = TRUE)) KR2$exit_memory else if (!is.null(r$exit)) r$exit else 1L
    message("kn_ua_s2b_run: ", if (code == KR2$exit_guard) "GUARD REFUSAL (stop rule of PLAN 13): " else "", conditionMessage(r))
    quit(status = code)
  }
}
