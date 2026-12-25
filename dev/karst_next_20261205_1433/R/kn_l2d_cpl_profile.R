# L2D-CPL change (begin; the header of the copy)
# kn_l2d_cpl_profile.R -- stage 1's unit step as stage C of line L2d runs it (step C.5, L2D_C.5): a MARKED COPY of R/kn_l2d_profile_Ver3.R (sha256 a89ae0ac61b39f37eae242ee0e146f6bb892d6e96053d688b7d33c5f154b3aa0, the version in force).
# Every change is marked `L2D-CPL change` (one line, or a block between `L2D-CPL change (begin)` and `L2D-CPL change (end)`); every other line is stage 1's, unchanged. Specification: design/D2d_COUPLING_r2.md (sha256
# 916a25e4fdc5d314021cfbafb3c8ee597ef00eae6e3fdd2024aa6962d32f7f6d) 15.6 (the option --group and `finish`: the three labels of stage C, and the groups of the cross-check) and 9; PLAN_L2d_AMENDMENT_3_r3.md 13.
# What is different: it sources R/kn_l2d_cpl_lib.R (the marked copy of stage 1's library) in the place of R/kn_l2d_lib_Ver3.R; the fit task table is stage C's (--baseline alone: the table of the fits of the label, whose U0 rows are the
# variant L2d-U0; there is no --d4, --ol1b or --truth-cells: stage C has no O-L1e plug-in rows, and the validity of a truth object is its own flag truth_valid); --datasets is the table of the data sets (l2d_cpl_datasets.tsv, or
# the study's datasets.tsv for the cross-check), read through the guard. The results root KN_RUN2_OUT is the label folder (results_hpc/l2d/<label>), which holds the fit records of the new array and the arrangement of its truth objects
# (hpc: --mode link of R/kn_l2d_cpl_fit_tasks.R). It makes no fit and predicts nothing.
# L2D-CPL change (end)
# Version 3 (fix round L2D_1.5_fix: the run array failed in l2d_split_levels, see log/L2D_1.5_fix.md): sources R/kn_l2d_lib_Ver3.R; nothing else differs from Version 2.
# Version 2 (fix round of the audit log/L2D_1.4.md): sources R/kn_l2d_lib_Ver3.R; join mode stops where 8.1 could be skipped (finding 2); the package kernel comparison runs before the guard starts (finding 6).
# kn_l2d_profile.R -- the stage-1 profile of line L2d (PLAN_L2d step 1.3; design/D2d_PROFILE_r4.md, sha256 87f5c63d6f7bb1cc14e5ff912f5bf7a26ec595ec6ce37cbd7de5c04bf6a5cee1).
# Reads existing truth objects, default KARST fit records and target records of the development data sets; makes no fit and predicts nothing.
# Exploratory tables for the report of step 1.7; the rules of every measure, outcome row and check are in R/kn_l2d_lib_Ver3.R (written before any result exists).
#
#   Rscript R/kn_l2d_profile_Ver3.R --mode check    --baseline T --d4 T --ol1b T --truth-cells F --label NAME [--datasets F] [--l1e-label L] [--l1e-dir D] [--out DIR]
#   Rscript R/kn_l2d_profile_Ver3.R --mode group    --baseline T --d4 T --ol1b T --truth-cells F --label NAME --group iso|chr|ctx|bg-G|bg-MG [--datasets F] [--out DIR]
#   Rscript R/kn_l2d_profile_Ver3.R --mode assemble --label NAME [--no-strata] [--out DIR]
#   Rscript R/kn_l2d_profile_Ver3.R --mode join     --label NAME --l1e-label L [--l1e-dir D] [--out DIR]
#     check     the counts of 8.0 (items 1 to 8) for every planned data set; writes <out>/<label>/check/ (l2d_checkonly.tsv, l2d_checks.txt); no table of units
#     group     one group (the array task): l2d_datasets, l2d_units, l2d_later, l2d_perds, l2d_edges, checks.txt, manifest.tsv in <out>/<label>/<group>/;
#               the checks of 8.2 and 8.3 that need one group only; a failed check is written to checks.txt and the job exits 1 (a stop, not a finding)
#     assemble  reads the five group folders: l2d_base, l2d_cell, l2d_outcome, l2d_m6, l2d_m7, l2d_counts, l2d_checks.txt in <out>/<label>/summary/
#     join      8.1: the steps of the units against O-L1e's edge tables (label l1e_20261217b by default; <l1e-dir>/<l1e-label>/<group>/); <out>/<label>/join/
#     --baseline, --d4, --ol1b  the fit task tables (as R/kn_l1e_Ver3.R); --truth-cells truth_cells.tsv; --datasets the design table of the data sets (dt)
#     --out         the results root (default <KN_STUDY>/results_hpc/l2d); the output folder is <out>/<label>/<part>/ and is never overwritten
# Setup in the order of rule 1 (PLAN_Ver5 5): kn_guard first (kn_boot_guard.R), packages and sources, kn_split_guard_start() LAST; kn_run2_assert_guard() before every
# read loop and for every data set (rule 2). Every table with a `split` column is read through the guard.
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) kn_guard first
suppressPackageStartupMessages(library(digest))                                    # (2) packages and sources
if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
source(file.path(KN_STUDY, "R", "kn_split_guard.R"))
source(file.path(KN_STUDY, "R", "kn_run2_lib.R"))
source(file.path(KN_STUDY, "R", "kn_measures.R"))
source(file.path(KN_STUDY, "R", "kn_d4_score_lib.R"))
source(file.path(KN_STUDY, "R", "kn_d4_table_lib.R"))
source(file.path(KN_STUDY, "R", "kn_d4b_score_lib.R"))
source(file.path(KN_STUDY, "R", "kn_l1e_lib_Ver3.R"))
source(file.path(KN_STUDY, "R", "kn_l2d_cpl_lib.R"))   # L2D-CPL change (the marked copy of stage 1's library)
kernel_note <- if (requireNamespace("karst", quietly = TRUE)) {                    # before the guard starts (rule 1: every library() first); a function of the kernel, not a fit
  d <- max(abs(l2d_stay(0:12, 5e-5) - vapply(0:12, function(cn) get("karst_pij_cpp", envir = asNamespace("karst"))(cn, cn, 5e-5), 0)))
  sprintf("max |difference| %.3g over copy numbers 0 to 12 (beta 5e-5)", d)
} else "the package is not loaded in this job; the closed form is checked by the tests"
a <- commandArgs(trailingOnly = TRUE)
valued <- c("--mode", "--baseline", "--d4", "--ol1b", "--truth-cells", "--datasets", "--group", "--label", "--out", "--l1e-label", "--l1e-dir")
bad <- a[grepl("^--", a) & !(a %in% c(valued, "--no-strata"))]
if (length(bad)) stop("unknown option: ", bad[1L], call. = FALSE)
opt <- function(k, d = NULL) if (k %in% a) a[match(k, a) + 1L] else d
mode <- opt("--mode"); group <- opt("--group"); label <- opt("--label"); out_opt <- opt("--out"); strata_on <- !("--no-strata" %in% a)
l1e_label <- opt("--l1e-label", "l1e_20261217b")
if (is.null(mode) || !(mode %in% c("check", "group", "assemble", "join"))) stop("--mode check|group|assemble|join is required", call. = FALSE)
if (is.null(label) || !grepl("^[A-Za-z0-9_.-]+$", label)) stop("--label NAME is required (letters, digits, _ . - only)", call. = FALSE)
if (mode == "group" && (is.null(group) || !(group %in% KL2D$groups))) stop("--group ", paste(KL2D$groups, collapse = "|"), " is required for --mode group", call. = FALSE)
abs_path <- function(p) if (is.null(p)) NULL else if (grepl("^/", p)) p else file.path(KN_STUDY, p)
needs_tables <- mode %in% c("check", "group")
if (needs_tables && !all(c("--baseline", "--datasets") %in% a)) stop("usage: --mode ", mode, " needs --baseline T --datasets F", call. = FALSE)   # L2D-CPL change (no --d4, --ol1b or --truth-cells in stage C)
out_root <- if (is.null(out_opt)) file.path(KN_STUDY, "results_hpc", "l2d") else abs_path(out_opt)
part <- switch(mode, check = "check", group = group, assemble = "summary", join = "join")
odir <- file.path(out_root, label, part)
code_files <- file.path(KN_STUDY, "R", c("kn_l2d_cpl_profile.R", "kn_l2d_cpl_lib.R", "kn_l1e_lib_Ver3.R", "kn_measures.R", "kn_d4_score_lib.R", "kn_d4_table_lib.R", "kn_d4b_score_lib.R",   # L2D-CPL change
                                        "kn_run2_lib.R", "kn_split_guard.R", "kn_guard.R", "kn_boot_guard.R"))
if (needs_tables) {
  # L2D-CPL change (begin; the fit task table of the label and the table of the data sets, both through the guard)
  f_base <- vapply(strsplit(opt("--baseline"), ",", fixed = TRUE)[[1L]], abs_path, ""); f_d4 <- NULL; f_ol1b <- NULL; f_cells <- NULL   # --baseline: one or more fit task tables, comma-separated
  f_design <- abs_path(opt("--datasets", file.path("design", "tables", "datasets.tsv")))
  tabs_base <- lapply(f_base, kn_split_guard_start)                                # (3) the task tables, through the guard,
  design <- kn_split_guard_start(f_design)                                         #     LAST setup step
  # L2D-CPL change (end)
} else kn_split_guard_start()
kn_run2_assert_guard()
if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)   # rule 2
if (dir.exists(odir)) stop("the output folder exists: ", odir, " (never overwritten; give another --label)", call. = FALSE)
code_hash <- kn_run2_sha_text(vapply(code_files, kn_run2_sha256, ""))          # the hash of a file only after the guard checked its path

checks <- character(0)
note <- function(...) { s <- sprintf(...); checks <<- c(checks, s); cat(s, "\n", sep = "") }
stop_flag <- FALSE
fail_note <- function(...) { stop_flag <<- TRUE; note(...) }
finish <- function(files_in = character(0)) {
  dir.create(odir, recursive = TRUE, showWarnings = FALSE)
  cat(checks, sep = "\n", file = file.path(odir, "checks.txt"))
  outs <- list.files(odir, full.names = TRUE)
  ins <- c(files_in[file.exists(files_in)], code_files)
  man <- data.frame(role = c(rep("input", length(ins)), rep("output", length(outs))), file = c(basename(ins), basename(outs)),
                    sha256 = vapply(c(ins, outs), kn_run2_sha256, ""), stringsAsFactors = FALSE)
  l2d_write_tsv(man, file.path(odir, "manifest.tsv"))
  cat(sprintf("L2d profile %s done: %s%s\n", mode, odir, if (stop_flag) " (A CHECK FAILED: a stop, see checks.txt)" else ""))
  quit(status = if (stop_flag) 1L else 0L)
}
note("L2d profile %s, %s, code hash %s, %s", mode, KL2D$version, code_hash, format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z"))
note("note: design/D2d_PROFILE_r4.md sha256 %s", KL2D$note_sha256)
note("self(): closed form vs. the package kernel: %s", kernel_note)

# ---- the planned rows and what a data set needs (check, group) ----
if (needs_tables) {
  P <- l2d_plan(tabs_base)   # L2D-CPL change
  ds_all <- P$ds; plan_all <- P$plan
  need <- c("dataset_id", "cutoff_day", "t0")
  if (!all(need %in% names(design))) stop("the design table of the data sets lacks dataset_id, cutoff_day or t0", call. = FALSE)
  if (!all(ds_all$dataset_id %in% design$dataset_id)) stop("a planned data set has no development row in the design table of the data sets", call. = FALSE)
  note("planned data sets: %s", paste(paste(names(table(ds_all$group)), as.vector(table(ds_all$group)), sep = " "), collapse = ", "))
  fit_rows <- do.call(rbind, lapply(tabs_base, function(t) t[t$kind == "fit" & t$method == "karst" & t$n_tp == 2L, "variant", drop = FALSE]))   # L2D-CPL change
  # L2D-CPL change (begin; the U0 rows of stage C are the variant L2d-U0; there is no table of truth cells: the object's own flag decides)
  note("2.3 guard: development KARST fit rows of the two-time-point data sets by variant: %s; variant `L2d-U0` %d", paste(paste(names(table(fit_rows$variant)), as.vector(table(fit_rows$variant)), sep = " "), collapse = ", "), sum(fit_rows$variant %in% "L2d-U0"))
  if (!any(fit_rows$variant %in% c("L2d-U0", "default"))) stop("no KARST fit row of variant `L2d-U0` (the new data sets) or `default` (the cross-check's stored records) among the planned rows (the filter of 2.3 would select nothing)", call. = FALSE)
  # L2D-CPL change (end)
  run2_root <- Sys.getenv("KN_RUN2_OUT", file.path(KN_OUT, "run2"))
  ds_use <- if (mode == "group") ds_all[ds_all$group == group, , drop = FALSE] else ds_all
  if (!nrow(ds_use)) { note("no planned data set%s: nothing to read", if (mode == "group") paste0(" in group ", group) else ""); finish(c(f_base, f_design)) }   # L2D-CPL change
  one_dataset <- function(i, read_target = TRUE) {
    row <- ds_use[i, ]; pr <- plan_all[plan_all$dataset_id == row$dataset_id, , drop = FALSE]
    dt <- kl1e_dt(design[match(row$dataset_id, design$dataset_id), , drop = FALSE])
    x <- l2d_load_dataset(row, pr, run2_root, read_target)
    valid <- FALSE
    if (!is.null(x$truth) && !is.null(x$truth$truth)) valid <- isTRUE(x$truth$truth$truth_valid)   # L2D-CPL change: the object's own flag (scored_fit), no table of truth cells
    list(row = row, x = x, dt = dt, valid = valid)
  }
}

# ================================ check: the counts of 8.0 ================================
if (mode == "check") {
  kn_run2_assert_guard()
  note("check only: counts and metadata; nothing is written but this folder")
  res <- list(); t0 <- proc.time()[["elapsed"]]
  for (i in seq_len(nrow(ds_use))) {
    kn_run2_assert_guard()
    o <- one_dataset(i)
    res[[i]] <- tryCatch(l2d_checkonly_dataset(o$row, o$x$truth$truth, o$x$fits, o$x$plug, o$x$target, o$dt, o$valid), l2d_defect = function(e) e)
    if (inherits(res[[i]], "l2d_defect")) { fail_note("defect (%s): %s", ds_use$dataset_id[i], conditionMessage(res[[i]])); res[[i]] <- NULL }
    if (i %% 200L == 0L) cat(sprintf("  %d of %d data sets (%.0f s)\n", i, nrow(ds_use), proc.time()[["elapsed"]] - t0))
  }
  res <- Filter(Negate(is.null), res)
  fill <- function(l) { cols <- unique(unlist(lapply(l, names))); do.call(rbind, lapply(l, function(x) { for (c in setdiff(cols, names(x))) x[[c]] <- NA; x[, cols, drop = FALSE] })) }
  C <- fill(res)
  items <- list(); add <- function(item, group, rate_id, arm, name, value) items[[length(items) + 1L]] <<- data.frame(item = item, group = group, rate_id = rate_id, arm = arm, name = name, value = as.character(value), stringsAsFactors = FALSE)
  for (g in sort(unique(C$group))) for (r in sort(unique(C$rate_id[C$group == g]))) {
    d <- C[C$group == g & C$rate_id == r, , drop = FALSE]; k <- d[d$kept %in% TRUE, , drop = FALSE]
    add(0, g, r, "all", "planned", nrow(d)); add(0, g, r, "all", "kept", nrow(k))
    for (x in KL2D$drop_reasons) add(0, g, r, "all", paste0("dropped_", x), sum(d$drop_reason %in% x))
    for (arm in c("oracle", "default")) {
      add(1, g, r, arm, "default_records_with_scales", sum(k[[paste0("has_scales_", arm)]] %in% TRUE))
      for (x in c("default", "proxy", "none")) add(1, g, r, arm, paste0("scale_src_", x), sum(k[[paste0("scale_src_", arm)]] %in% x))
      add(1, g, r, arm, "proxy_differs", sum(k[[paste0("proxy_differs_", arm)]] %in% TRUE))
      add(5, g, r, arm, "beta_given_values", paste(sort(unique(signif(k[[paste0("beta_given_", arm)]], 6))), collapse = ";"))
      add(5, g, r, arm, "median_of_median_abs_off", signif(stats::median(k[[paste0("median_abs_off_", arm)]], na.rm = TRUE), 6))
      add(5, g, r, arm, "median_share_off_gt_0.01B", signif(stats::median(k[[paste0("share_off_gt_001B_", arm)]], na.rm = TRUE), 6))
      add(6, g, r, arm, "default_records_whose_map_covers_the_domain", sum(k[[paste0("map_covers_", arm)]] %in% TRUE))
    }
    add(2, g, r, "all", "kept_data_sets_with_one_major", sum(k$one_major %in% TRUE))
    add(2, g, r, "all", "clean_candidates_total", sum(k$n_clean_cand, na.rm = TRUE)); add(2, g, r, "all", "clean_candidates_with_a_level_total", sum(k$n_clean_cand_level, na.rm = TRUE))
    add(2, g, r, "all", "data_sets_with_3_or_more_clean_candidates_with_a_level", sum(k$n_clean_cand_level >= 3L, na.rm = TRUE))
    add(3, g, r, "all", "units", sum(k$n_units)); add(3, g, r, "all", "lone_sides", sum(k$n_lone_sides)); add(3, g, r, "all", "one_sided_units", sum(k$n_one_sided))
    for (x in KL2D$triple_reasons) add(3, g, r, "all", paste0("triples_", x), sum(k[[paste0("n_drop_", x)]]))
    for (x in unique(stats::na.omit(k$major_check))) add(2, g, r, "all", paste0("major_check_", x), sum(k$major_check %in% x))
    add(8, g, r, "all", "kept_data_sets_with_a_target_record", sum(k$has_target %in% TRUE))
  }
  for (g in c("bg-G", "bg-MG")) {
    cond <- KL2D$bg_conditions[[g]]
    add(4, g, "all", "all", "condition_id", cond); add(4, g, "all", "all", "km_group_of_returns", paste(unique(km_group_of(cond)), collapse = ";"))
    add(4, g, "all", "all", "planned_data_sets_with_a_default_fit", sum(ds_all$condition_id == cond)); add(4, g, "all", "all", "kept_data_sets", sum(C$group == g & C$kept %in% TRUE))
  }
  l1e_dir <- abs_path(opt("--l1e-dir", file.path("results", "run2", "l1e")))
  for (g in KL2D$driver_groups) for (fnm in c("l1e_edges.tsv.gz", "l1e_edge_pred.tsv.gz")) {
    f <- file.path(l1e_dir, l1e_label, g, fnm)
    if (file.exists(f)) { hd <- l2d_header(f); add(7, g, "all", "all", paste0(fnm, "_bytes"), file.info(f)$size); add(7, g, "all", "all", paste0(fnm, "_has_split_column"), "split" %in% hd) }
    else add(7, g, "all", "all", paste0(fnm, "_present"), FALSE)
  }
  c3 <- l2d_check83(C[, intersect(names(C), c("group", "rate_id", "kept", "drop_reason", "n_triples", "n_units", paste0("n_drop_", KL2D$triple_reasons)))], NULL, NULL, NULL)
  for (k in seq_len(nrow(c3))) (if (c3$pass[k]) note else fail_note)("8.3 (counts) %s: %d checked, %d failed: %s", c3$check[k], c3$n[k], c3$n_bad[k], if (c3$pass[k]) "PASS" else "FAIL")
  I <- do.call(rbind, items)
  l2d_write_tsv(I, file.path(odir, "l2d_checkonly.tsv"))
  note("check-only items: %d rows written; data sets read: %d of %d planned; defects: %d", nrow(I), length(res), nrow(ds_use), sum(grepl("^defect", checks)))
  finish(c(f_base, f_design))   # L2D-CPL change
}

# ================================ group: one group of data sets ================================
if (mode == "group") {
  kn_run2_assert_guard()
  note("group %s: %d planned data sets", group, nrow(ds_use))
  R <- list(); t0 <- proc.time()[["elapsed"]]
  for (i in seq_len(nrow(ds_use))) {
    kn_run2_assert_guard()
    o <- one_dataset(i)
    r <- tryCatch(l2d_dataset(o$row, o$x$truth$truth, o$x$fits, o$x$plug, o$x$target, o$dt, o$valid), l2d_defect = function(e) e)
    if (inherits(r, "l2d_defect")) { fail_note("defect: %s", conditionMessage(r)); break }
    R[[i]] <- r
    if (i %% 100L == 0L) cat(sprintf("  %d of %d data sets (%.0f s)\n", i, nrow(ds_use), proc.time()[["elapsed"]] - t0))
  }
  if (stop_flag) finish(c(f_base, f_design))   # L2D-CPL change
  note("read: %d of %d planned data sets (%.0f s)", length(R), nrow(ds_use), proc.time()[["elapsed"]] - t0)
  fill <- function(l) { l <- Filter(Negate(is.null), l); if (!length(l)) return(NULL); cols <- unique(unlist(lapply(l, names))); do.call(rbind, lapply(l, function(x) { for (c in setdiff(cols, names(x))) x[[c]] <- NA; x[, cols, drop = FALSE] })) }
  DS <- fill(lapply(R, `[[`, "ds")); U <- fill(lapply(R, `[[`, "units")); L <- fill(lapply(R, `[[`, "later")); PD <- fill(lapply(R, `[[`, "perds")); E <- fill(lapply(R, `[[`, "edges"))
  rm(R)
  note("kept %d of %d; dropped by reason: %s", sum(DS$kept), nrow(DS), paste(paste(KL2D$drop_reasons, vapply(KL2D$drop_reasons, function(x) sum(DS$drop_reason %in% x), 0L), sep = " "), collapse = ", "))
  c3 <- l2d_check83(DS, U, PD, NULL)
  for (k in seq_len(nrow(c3))) (if (c3$pass[k]) note else fail_note)("8.3 %s: %d checked, %d failed: %s", c3$check[k], c3$n[k], c3$n_bad[k], if (c3$pass[k]) "PASS" else "FAIL")
  if (!is.null(PD)) {
    p <- PD[PD$status == "primary", , drop = FALSE]
    tb <- table(sub(":.*$", "", p$scale_check), p$band, useNA = "ifany")
    note("8.2 verdicts by band (rows: verdict; columns: band): %s", paste(capture.output(print(tb)), collapse = " | "))
    n_checked <- sum(p$scale_check %in% c("pass", "fail")); n_fail <- sum(p$scale_check %in% "fail")
    note("8.2 coverage: n_checked %d (three %d, two %d, free %d); failed %d", n_checked, sum(p$scale_check %in% c("pass", "fail") & p$band %in% "three"), sum(p$scale_check %in% c("pass", "fail") & p$band %in% "two"),
         sum(p$scale_check %in% c("pass", "fail") & p$band %in% "free"), n_fail)
    if (n_fail > 0L) fail_note("8.2: %d data set(s) outside the band for every gamma of the grid (arm, group %s): a stop, not a finding", n_fail, group)
    if (n_checked > 0L) note("8.2 attained (m2_g_clean / P3 or P2) over the checked data sets: %s", paste(signif(stats::quantile(p$attained[p$scale_check %in% c("pass", "fail")], c(0, 0.25, 0.5, 0.75, 1), na.rm = TRUE), 3), collapse = " "))
  }
  kn_run2_assert_guard()
  l2d_write_tsv(DS, file.path(odir, "l2d_datasets.tsv"))
  if (!is.null(U)) l2d_write_tsv(l2d_units_table(U), file.path(odir, "l2d_units.tsv.gz"))
  if (!is.null(L)) l2d_write_tsv(L, file.path(odir, "l2d_later.tsv.gz"))
  if (!is.null(PD)) l2d_write_tsv(PD, file.path(odir, "l2d_perds.tsv.gz"))
  if (!is.null(E)) l2d_write_tsv(E, file.path(odir, "l2d_edges.tsv.gz"))
  finish(c(f_base, f_design))   # L2D-CPL change
}

# ================================ assemble: bases, cells, outcome rows ================================
if (mode == "assemble") {
  kn_run2_assert_guard()
  rd <- function(g, nm) { f <- file.path(out_root, label, g, nm); if (file.exists(f)) l2d_read_dev_tsv(f) else NULL }
  parts <- list()
  for (g in KL2D$groups) parts[[g]] <- list(ds = rd(g, "l2d_datasets.tsv"), u = rd(g, "l2d_units.tsv.gz"), l = rd(g, "l2d_later.tsv.gz"), pd = rd(g, "l2d_perds.tsv.gz"))
  have <- vapply(parts, function(p) !is.null(p$ds), NA)
  note("group folders found: %s; missing: %s", paste(names(have)[have], collapse = " "), paste(names(have)[!have], collapse = " "))
  if (!any(have)) stop("no group folder found under ", file.path(out_root, label), call. = FALSE)
  bind <- function(k) { l <- Filter(Negate(is.null), lapply(parts, `[[`, k)); if (!length(l)) return(NULL); cols <- unique(unlist(lapply(l, names))); do.call(rbind, lapply(l, function(x) { for (c in setdiff(cols, names(x))) x[[c]] <- NA; x[, cols, drop = FALSE] })) }
  DS <- bind("ds"); U <- bind("u"); L <- bind("l"); PD <- bind("pd"); rm(parts)
  for (k in c("dataset_id", "base_id", "group", "rate_id")) { DS[[k]] <- as.character(DS[[k]]); if (!is.null(U)) U[[k]] <- as.character(U[[k]]) }
  note("data sets %d (kept %d), unit rows %d", nrow(DS), sum(DS$kept), if (is.null(U)) 0L else nrow(U))
  S <- l2d_summarise(U, strata = strata_on, progress = function(p) note("pass %s done", p))
  M6 <- l2d_m6_table(U); M7 <- l2d_m7_table(L, DS); CT <- l2d_counts_table(DS, U)
  c3 <- l2d_check83(DS, U, PD, S$base)
  for (k in seq_len(nrow(c3))) (if (c3$pass[k]) note else fail_note)("8.3 %s: %d checked, %d failed: %s", c3$check[k], c3$n[k], c3$n_bad[k], if (c3$pass[k]) "PASS" else "FAIL")
  p <- PD[PD$status == "primary", , drop = FALSE]
  pc <- p[p$scale_check %in% c("pass", "fail"), , drop = FALSE]
  cov <- if (nrow(pc)) as.data.frame(table(group = pc$group, arm = pc$arm, band = pc$band), stringsAsFactors = FALSE) else NULL
  if (!is.null(cov)) cov <- cov[cov$Freq > 0L, , drop = FALSE]
  note("8.2 n_checked per group, arm and band: %s", if (!is.null(cov) && nrow(cov)) paste(paste(cov$group, cov$arm, cov$band, cov$Freq, sep = ":"), collapse = ", ") else "none (the check is not applied as a whole)")
  mc <- p[p$group %in% KL2D$group_sets$cpl & p$arm == "oracle" & p$rate_id %in% KL2D$rate_sets$`lit1-3` & p$scale_check %in% c("pass", "fail"), , drop = FALSE]   # L2D-CPL change (the main cell of stage C)
  if (!nrow(mc)) note("8.2: n_checked is 0 in the main cell: the check is NOT APPLIED AS A WHOLE; the report may not say that F2 was checked against the fits")
  else if (all(mc$band == "free")) note("8.2: only the band `free` applies in the main cell: the scales were not part of the check")
  o <- S$outcome[S$outcome$group_set == "cpl" & S$outcome$arm == "oracle" & S$outcome$rate_set == "lit1-3" & S$outcome$status == "primary" & S$outcome$unit_set == "all", , drop = FALSE]   # L2D-CPL change (the main cell of stage C)
  if (nrow(o)) for (k in seq_len(nrow(o))) note("outcome (main cell, primary, all units), form %s: row %d (%s); ratio %.4g [%.4g, %.4g]; bases %d; one-sided units %d", o$form[k], o$row[k], l2d_row_text[[as.character(o$row[k])]], o$median[k], o$lo[k], o$hi[k], o$n_base[k], o$n_units[k])
  l2d_write_tsv(S$base, file.path(odir, "l2d_base.tsv.gz")); l2d_write_tsv(S$cell, file.path(odir, "l2d_cell.tsv")); l2d_write_tsv(S$outcome, file.path(odir, "l2d_outcome.tsv"))
  if (!is.null(M6)) l2d_write_tsv(M6, file.path(odir, "l2d_m6.tsv")); if (!is.null(M7)) l2d_write_tsv(M7, file.path(odir, "l2d_m7.tsv")); if (!is.null(CT)) l2d_write_tsv(CT, file.path(odir, "l2d_counts.tsv"))
  l2d_write_tsv(c3, file.path(odir, "l2d_checks83.tsv"))
  finish(character(0))
}

# ================================ join: 8.1 against O-L1e's edge tables ================================
# Version 2 (audit finding 2): for the groups the label of O-L1e holds (iso, chr, ctx) a missing edge table, no data set in common with l1e_edges, and no shared
# fitted step in an arm for which l1e_edge_pred has rows of the group are stops, not "not applied". The background groups are not in O-L1e's tables: not applied.
if (mode == "join") {
  kn_run2_assert_guard()
  l1e_dir <- abs_path(opt("--l1e-dir", file.path("results", "run2", "l1e")))
  res <- list()
  for (g in KL2D$groups) {
    fe <- file.path(out_root, label, g, "l2d_edges.tsv.gz"); if (!file.exists(fe)) { note("8.1 group %s: no l2d_edges file (the group has no data set or was not run): not applied", g); next }
    E <- l2d_read_dev_tsv(fe); E$dataset_id <- as.character(E$dataset_id)
    fg <- file.path(l1e_dir, l1e_label, g, "l1e_edges.tsv.gz"); fp <- file.path(l1e_dir, l1e_label, g, "l1e_edge_pred.tsv.gz")
    if (!file.exists(fg) || !file.exists(fp)) {
      if (g %in% KL2D$driver_groups) fail_note("8.1 group %s: O-L1e's edge tables are missing (%s): a stop (a wrong --l1e-dir or --l1e-label?)", g, file.path(l1e_dir, l1e_label, g))
      else note("8.1 group %s: O-L1e's tables are not held for this group: not_applied", g)
      res[[g]] <- data.frame(group = g, arm = NA, n_edges = nrow(E), n_shared_dr = NA, n_bad_dr = NA, n_shared_dp = NA, n_bad_dp = NA, verdict = if (g %in% KL2D$driver_groups) "fail:tables_missing" else "not_applied", stringsAsFactors = FALSE)
      next
    }
    cc <- function(f, keep) { hd <- l2d_header(f); v <- rep("NULL", length(hd)); names(v) <- hd; v[names(keep)] <- keep; v }
    EG <- l2d_read_dev_tsv(fg, cc(fg, c(dataset_id = "character", lo = "character", hi = "character", dr = "numeric", split = "character")))
    EP <- l2d_read_dev_tsv(fp, cc(fp, c(dataset_id = "character", lo = "character", hi = "character", arm = "character", variant = "character", dp = "numeric", split = "character")))
    gof <- stats::setNames(rep(g, length(unique(E$dataset_id))), unique(E$dataset_id))
    r <- l2d_check81(E, EG, EP, gof); res[[g]] <- r
    for (k in seq_len(nrow(r))) (if (grepl("^fail", r$verdict[k])) fail_note else note)("8.1 group %s, arm %s: %d edges, shared dr %d (bad %d), shared dp %d (bad %d): %s", g, r$arm[k], r$n_edges[k], r$n_shared_dr[k], r$n_bad_dr[k], r$n_shared_dp[k], r$n_bad_dp[k], r$verdict[k])
  }
  if (length(res)) l2d_write_tsv(do.call(rbind, res), file.path(odir, "l2d_edge_check.tsv"))
  finish(character(0))
}
