# kn_l2d_fc_itemS_diag.R -- read-only diagnosis of stop S-4c, item S (brief L2D_4.13s). New file; no existing file is edited.
#   Rscript R/kn_l2d_fc_itemS_diag.R --l2d-root DIR --units-table T --truth-cells F [--out DIR]
# Loads the same unit records and cells file as `kn_l2d_fc_score_Ver2.R --tables`, builds Sx and calls kl1f_item_s_judge exactly as kl2f_assemble does
# (R/kn_l2d_fc_lib_Ver2.R, lines 537-541), then writes the failing rows and a count table. It stops after item S and writes no stage-4 table.
# Setup order as the score script (kn_boot_guard first, sources, split guard last). A `split` column is read only through kl2f_read_cells (the guard).
local({
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  if (!is.na(this) && identical(basename(this), "kn_l2d_fc_itemS_diag.R")) {
    Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
    source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
    suppressPackageStartupMessages(library(digest))
    if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
    for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_measures.R", "kn_forecast_measures.R", "kn_e4_lib.R", "kn_e2_lib.R", "kn_l2d_fc_lib_Ver2.R", "kn_l2d_fc_units_Ver2.R", "kn_l2d_fc_make_tasks_Ver2.R", "kn_l2d_fc_score_Ver2.R"))
      source(file.path(Sys.getenv("KN_STUDY"), "R", f))
    argv <- commandArgs(trailingOnly = TRUE)
    kn_guard_install(sealed = file.path(Sys.getenv("KN_STUDY"), "isolation", "SEALED.tsv"), allowed = KN_ALLOWED, strict = TRUE)
    kn_split_guard_start()
    if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)
    st <- tryCatch({
      study <- Sys.getenv("KN_STUDY"); A <- kl2f_sc_args(argv)
      root <- kl2f_abs(A$l2d, study); outd <- kl2f_abs(A$out %||% file.path(A$l2d, "diag_itemS"), study)
      if (is.null(A$units_table) || is.null(A$cells)) stop("--units-table and --truth-cells are needed", call. = FALSE)
      kn_run2_assert_guard()
      units <- kl2f_read_task_table(kl2f_abs(A$units_table, study))
      recs <- list()
      for (i in seq_len(nrow(units))) {
        f <- kl2f_units_file(root, units$rate_id[i], units$dataset_id[i]); rf <- paste0(f, ".run.tsv")
        kn_run2_assert_guard()
        if (!(file.exists(f) && file.exists(rf))) stop(sprintf("unit record missing: %s", basename(f)))
        r <- readRDS(f); recs <- c(recs, r$records)
      }
      cells <- kl2f_read_cells(kl2f_abs(A$cells, study))
      cat(sprintf("records %d, cells rows %d\n", length(recs), nrow(cells)))
      T0 <- kl2f_unit_tables(recs, cells); UF <- T0$UF; M <- T0$M
      # --- exactly as kl2f_assemble ---
      S <- .kl2f_bind(lapply(recs, function(r) cbind(dataset_id = r$id$dataset_id, group = r$id$group, rate_id = r$id$rate_id, arm = r$arm, r$item_s)))
      Sx <- S[S$stored_present %in% TRUE & !is.na(S$horizon), , drop = FALSE]
      Sx$unit_key <- paste(Sx$dataset_id, Sx$arm, Sx$member, Sx$horizon, sep = "|")
      ju <- kl1f_item_s_judge(Sx, KL1F$item_s_params)
      Sx$row_ok <- ju$row_ok; Sx$exempt <- ju$exempt
      unit_ok <- tapply(Sx$row_ok, Sx$unit_key, all)
      cat(sprintf("units compared %d, failing units %d, max_abs %g\n", length(unit_ok), sum(!unit_ok), ju$max_abs))
      # --- extras for reading ---
      Sx$tol <- unname(KL1F$item_s_params$tol[Sx$column])
      Sx$ours_na <- is.na(Sx$ours)
      Sx$non_finite_diff <- !is.finite(Sx$abs_diff)
      uid <- paste(Sx$dataset_id, Sx$arm, Sx$horizon, sep = "|")
      Sx$truth_valid <- UF$truth_valid[match(uid, UF$unit_id)]
      Sx$generator <- UF$generator[match(uid, UF$unit_id)]
      Sx$member_status <- vapply(seq_len(nrow(Sx)), function(i) { m <- M[[Sx$member[i]]]; s <- m$status[match(uid[i], m$unit_id)]; if (length(s)) as.character(s) else NA_character_ }, "")
      Sx$unit_ok <- unit_ok[Sx$unit_key]
      bad <- Sx[!Sx$unit_ok, , drop = FALSE]
      fail_rows <- bad[!bad$row_ok, , drop = FALSE]
      dir.create(outd, recursive = TRUE, showWarnings = FALSE)
      # tables on the unit level: every row of a failing unit (so passing columns are visible), and the failing rows only
      kn_run2_write_tsv(bad, file.path(outd, "item_s_failing_units_all_rows.tsv"))
      kn_run2_write_tsv(fail_rows, file.path(outd, "item_s_failing_rows.tsv"))
      key <- fail_rows[, c("member", "arm", "group", "rate_id", "column", "horizon")]
      key$ours_na <- fail_rows$ours_na; key$abs_diff_inf <- is.infinite(fail_rows$abs_diff)
      cnt <- stats::aggregate(list(n = rep(1L, nrow(key))), key, sum)
      kn_run2_write_tsv(cnt, file.path(outd, "item_s_failing_counts.tsv"))
      cat(sprintf("failing rows %d in %d unit key(s); written under %s\n", nrow(fail_rows), length(unique(fail_rows$unit_key)), outd))
      print(table(fail_rows$member, fail_rows$column))
      0L
    }, error = function(e) e)
    if (inherits(st, "error")) { message("kn_l2d_fc_itemS_diag: ", conditionMessage(st)); quit(status = 1L) }
    quit(status = st)
  }
})
