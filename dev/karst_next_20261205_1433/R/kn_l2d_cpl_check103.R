# kn_l2d_cpl_check103.R -- the test of design/D2d_COUPLING_r2.md 10.3 on stage 1's STORED data (finding 3 of audit L2D_C.6b; fix round L2D_C.6bfix, 2026-12-20; model: Sonnet 5.5).
# Specification: design/D2d_COUPLING_r2.md (sha256 916a25e4fdc5d314021cfbafb3c8ee597ef00eae6e3fdd2024aa6962d32f7f6d) 10.1 to 10.3; PLAN_L2d_AMENDMENT_3_r3.md (sha256 fc19a493724ab69c3fc07dc2a222681824271f3236ca2a4216ac1ecc93fa9416) 8.7 row C.5;
# the audit's ruling 2 (log/L2D_C.6b.md): the comparator reads stage 1's per-group tables, the matching rows of the study's data-set table, stage 2's truth objects and stage 2's stored default records in both arms, all through the guard and
# stage 1's audited readers, development half only; it writes a verdict file whose line 1 is PASS or FAIL. It runs by sbatch on RED (hpc/l2d_cpl_fit_job_Ver2.sh, jobs check103_units and check103_summary) and must pass before M3pre is shown at S-C1
# and in any case before C.10. It reads no fit of stage C and writes nothing but its own folder.
#
#   Rscript R/kn_l2d_cpl_check103.R units   --s1-dir DIR --run2-root DIR --datasets T --out DIR [--part K --of N]
#   Rscript R/kn_l2d_cpl_check103.R summary --s1-dir DIR --out DIR [--of N]
#     --s1-dir     stage 1's results folder <root>/<label>: one folder per group (iso, chr, ctx, bg-G, bg-MG) with l2d_datasets.tsv and l2d_units.tsv.gz, and summary/l2d_cell.tsv and summary/l2d_base.tsv.gz
#     --run2-root  stage 2's results folder: truths/truth/<rate_id>/<dataset_id>__truth.rds and the stored default KARST records fits/karst/<rate_id>/<id>__fit__karst__<arm>__default.rds (the oracle and the default arm)
#     --datasets   the study's data-set table (a table with a `split` column: read only through the split guard): cutoff_day and t0 of each data set, for dt
#     --out        <label>/check103 of a stage-C label (the folder is never overwritten: a folder that holds a verdict file is refused)
#     units    One part (data set i of the sorted list of stage 1's data sets of the rate sets lit1 to lit3 goes to part ((i - 1) mod N) + 1): for each data set the pre-fit units (R/kn_l2d_cpl_prefit_Ver2.R, rule 2', the majors M_node, rule 4
#              off) are built from the truth object and compared with stage 1's stored units; the pre-fit units of every data set with a valid truth object are kept for item 4. Writes <out>/parts/c103_*.
#     summary  Reads the parts and stage 1's stored tables and writes the verdict (l2d_cpl_check103_verdict.txt, line 1 PASS or FAIL), the items table and the tables beside.
# The items (note 10.3; the audit's ruling 2):
#   0  dt: cutoff_day - t0 of the study's table equals stage 1's stored dt of every data set.
#   1  the list: for every data set that stage 1 kept and whose majors agree (major_check equal or prefix_equal), the pre-fit triples (data set, major, chromosome) less those that fail rule 4 on the stored records (the prediction must
#      be finite at the major and at both neighbours in both arms) equal stage 1's stored units, with the same class and the same informed side. Data sets that stage 1 dropped for a fit reason are in the pre-fit list and are counted.
#   2  the majors: M_node equals the stored major set (the stored count and the stored units' majors) wherever major_check is equal or prefix_equal; the other data sets are listed and left out of item 1; MORE THAN 1% left out is a stop.
#   3  the number: m3_split and m3_slope recomputed by kn_cpl_m3_cell() on stage 1's stored unit list (the oracle arm, the rate sets lit1 to lit3) equal stage 1's stored cell values and base values to 1e-12, for the main cell (the group set
#      pool3) and for bg-MG; the intervals are recomputed with stage 1's own seed keys and compared too. The group sets are those of stage 1's original library R/kn_l2d_lib_Ver3.R (the marked copy of stage C has no pool3).
#   4  the size of the difference: M3pre against stage 1's M3 in the main cell, bg-G, bg-MG and chr, both values and their difference; no tolerance; a difference above 0.05 in the main cell is reported before C.10 (the verdict
#      carries it as a line, not as a failure).
# The verdict is PASS when items 0 to 3 hold (and at least one data set was compared); item 4 never decides it.
# Setup order of rule 1 (PLAN_Ver5 section 5): kn_guard first, packages and sources, kn_split_guard_start() LAST; kn_run2_assert_guard() before every read.

KC103 <- list(
  version = "L2d cpl check 10.3 Ver1 (design/D2d_COUPLING_r2.md 916a25e4)",
  tol = 1e-12, max_left_out_share = 0.01, flag_main_diff = 0.05,
  groups = c("iso", "chr", "ctx", "bg-G", "bg-MG"), rates = c("lit1", "lit2", "lit3"),
  fit_reasons = c("fit_missing_oracle", "fit_missing_default", "fit_error_oracle", "fit_error_default", "no_prediction"),
  truth_reasons = c("truth_error", "truth_invalid"),
  equal_checks = c("equal", "prefix_equal"),
  cells = c("pool3", "bg-G", "bg-MG", "chr"), item3_cells = c("pool3", "bg-MG"), measures = c("m3_split", "m3_slope"),
  key_cell = "d1|table|l2d|cell|%1$s|oracle|lit1-3|primary|all|%2$s|all|all",       # stage 1's own key of a cell row (l2d_cell_rows), so that the intervals are recomputed with the same seed
  key_pre = "d1|table|l2d_cpl|check103|%s|%s",
  max_listed = 2000L,
  stored_cols = c("dataset_id", "split", "arm", "major", "chrom", "class_p", "inf_side", "major_check", "n_major")
)

# ---- 1. Pure functions of tables in memory --------------------------------------------------------------------------------------------------------------

# Rule 4 on the stored records: TRUE for a pre-fit triple whose prediction is finite at the major and at both neighbours in both arms. `u`: pre-fit units (columns major, chrom); `Fo`, `Fd`: named fitness vectors of the two arms
# (l2d_pred_vec of the stored records). A label that is not named in a vector has no prediction.
kn_c103_rule4 <- function(u, Fo, Fd) {
  KM <- km_parse_karyotypes(u$major)
  gain <- l2d_shift_labels(KM, u$chrom, 1); loss <- l2d_shift_labels(KM, u$chrom, -1)
  ok <- function(F) is.finite(unname(F[u$major])) & is.finite(unname(F[gain])) & is.finite(unname(F[loss]))
  ok(Fo) & ok(Fd)
}
# Item 1 for one data set. `pre`: the pre-fit units (major, chrom, cls, inf_side); `stored`: stage 1's stored units of the oracle arm (major, chrom, class_p, inf_side); `keep4`: rule 4 as a logical vector over the rows of `pre`
# (NULL: rule 4 is not applied). Returns list(n_prefit, n_after4, n_stored, only_prefit, only_stored, n_class_diff, n_inf_diff, pass); the only_* are the keys `major|chrom`.
kn_c103_compare <- function(pre, stored, keep4 = NULL) {
  p <- if (is.null(pre)) data.frame(major = character(0), chrom = integer(0), cls = character(0), inf_side = character(0), stringsAsFactors = FALSE) else pre
  if (!is.null(keep4)) p <- p[keep4, , drop = FALSE]
  kp <- paste(p$major, p$chrom, sep = "|"); ks <- paste(stored$major, stored$chrom, sep = "|")
  both <- intersect(kp, ks)
  ip <- match(both, kp); is_ <- match(both, ks)
  n_class <- sum(as.character(p$cls[ip]) != as.character(stored$class_p[is_]), na.rm = TRUE)
  inf_p <- as.character(p$inf_side[ip]); inf_s <- as.character(stored$inf_side[is_])
  n_inf <- sum(xor(is.na(inf_p), is.na(inf_s)) | (!is.na(inf_p) & !is.na(inf_s) & inf_p != inf_s))
  list(n_prefit = if (is.null(pre)) 0L else nrow(pre), n_after4 = nrow(p), n_stored = nrow(stored), only_prefit = setdiff(kp, ks), only_stored = setdiff(ks, kp), n_class_diff = n_class, n_inf_diff = n_inf,
       pass = !length(setdiff(kp, ks)) && !length(setdiff(ks, kp)) && !anyDuplicated(kp) && !anyDuplicated(ks) && n_class == 0L && n_inf == 0L)
}
# The unit frame of kn_cpl_m3_cell() from stage 1's stored units `U` (the rows of one arm): the keys and the columns of l2d_view().
kn_c103_view_frame <- function(U) {
  U$base_id <- as.character(U$base_id)
  V <- l2d_view(U, "primary")
  cbind(data.frame(dataset_id = U$dataset_id, base_id = U$base_id, group = U$group, level_id = "s1", generator = U$generator, major = U$major, chrom = U$chrom, at_hinge = NA, n_major = U$n_major, stringsAsFactors = FALSE), V)
}
# Item 3 for one cell: recompute m3_split and m3_slope on stage 1's stored units of the cell and compare with the stored cell rows (n_base, median, lo, hi) and base rows (value of each base). `UV`: kn_c103_view_frame() rows of the
# cell; `cell_row`/`base_rows`: stage 1's stored l2d_cell / l2d_base rows of the cell (group_set, arm oracle, rate_set lit1-3, primary, all units, no stratum), with the columns measure, n_base, median, lo, hi and measure, base_id, value.
# Returns data.frame(cell, measure, n_base_stored, n_base_new, max_diff_value, max_diff_median, max_diff_lo, max_diff_hi, n_base_missing, pass).
kn_c103_item3 <- function(UV, cell, cell_rows, base_rows, tol = KC103$tol) {
  m <- kn_cpl_m3_cell(UV, cell, KC103$key_cell)
  do.call(rbind, lapply(KC103$measures, function(me) {
    nc <- m$cell[m$cell$measure == me, , drop = FALSE]; sc <- cell_rows[cell_rows$measure == me, , drop = FALSE]
    nb <- if (is.null(m$base)) NULL else m$base[m$base$measure == me, , drop = FALSE]; sb <- base_rows[base_rows$measure == me, , drop = FALSE]
    d <- function(a, b) { a <- as.numeric(a); b <- as.numeric(b); if (!length(a) || !length(b)) return(NA_real_); if (is.na(a) && is.na(b)) return(0); if (is.na(a) || is.na(b)) return(Inf); abs(a - b) }
    mb <- if (is.null(nb)) integer(0) else match(as.character(sb$base_id), as.character(nb$base_id))
    miss <- sum(is.na(mb)) + (if (is.null(nb)) 0L else sum(!(as.character(nb$base_id) %in% as.character(sb$base_id))))
    dv <- if (length(mb) && !all(is.na(mb))) max(abs(as.numeric(sb$value) - as.numeric(nb$value[mb])), na.rm = TRUE) else NA_real_
    dm <- d(nc$median, sc$median); dlo <- d(nc$lo, sc$lo); dhi <- d(nc$hi, sc$hi)
    nbs <- if (nrow(sc)) as.integer(sc$n_base) else 0L; nbn <- if (nrow(nc)) as.integer(nc$n_base) else 0L
    ok <- nrow(sc) == 1L && nrow(nc) == 1L && nbs == nbn && miss == 0L && all(c(dm, dlo, dhi) <= tol) && (is.na(dv) && nbs == 0L || (!is.na(dv) && dv <= tol))
    data.frame(cell = cell, measure = me, n_base_stored = nbs, n_base_new = nbn, max_diff_value = dv, max_diff_median = dm, max_diff_lo = dlo, max_diff_hi = dhi, n_base_missing = miss, pass = isTRUE(ok), stringsAsFactors = FALSE)
  }))
}
# Item 4 for one cell: M3pre (kn_cpl_m3_cell() on the pre-fit units of the cell's data sets) against stage 1's stored M3 of the cell. Returns data.frame(cell, measure, m3pre, m3, difference, n_base_pre, n_base_s1, above_flag).
kn_c103_item4 <- function(UVpre, cell, cell_rows) {
  m <- kn_cpl_m3_cell(UVpre, cell, KC103$key_pre)
  do.call(rbind, lapply(KC103$measures, function(me) {
    a <- m$cell[m$cell$measure == me, , drop = FALSE]; s <- cell_rows[cell_rows$measure == me, , drop = FALSE]
    pre <- if (nrow(a)) as.numeric(a$median) else NA_real_; s1 <- if (nrow(s)) as.numeric(s$median) else NA_real_
    data.frame(cell = cell, measure = me, m3pre = pre, m3 = s1, difference = pre - s1, n_base_pre = if (nrow(a)) as.integer(a$n_base) else 0L, n_base_s1 = if (nrow(s)) as.integer(s$n_base) else 0L,
               above_flag = cell == "pool3" && is.finite(pre - s1) && abs(pre - s1) > KC103$flag_main_diff, stringsAsFactors = FALSE)
  }))
}
# The verdict of items 0 to 3 from the per-data-set table `ds` (kn_c103_ds_row() rows), the item 3 table and the number of data sets compared. Returns list(pass, items, lines).
kn_c103_verdict <- function(ds, i3, i4 = NULL) {
  kept <- ds[ds$kept %in% TRUE, , drop = FALSE]
  cmp <- ds[ds$status %in% "compared", , drop = FALSE]
  left <- ds[ds$status %in% "left_out_major", , drop = FALSE]
  eq <- ds[ds$kept %in% TRUE & ds$check_equal %in% TRUE, , drop = FALSE]
  fitdrop <- ds[ds$status %in% "dropped_fit", , drop = FALSE]
  bad <- ds[ds$kept %in% TRUE & ds$status %in% c("truth_missing", "no_design_row"), , drop = FALSE]
  it <- function(item, name, n, n_fail, pass, detail) data.frame(item = item, name = name, n = n, n_fail = n_fail, pass = isTRUE(pass), detail = detail, stringsAsFactors = FALSE)
  rows <- list(
    it(0L, "dt equal", sum(!is.na(ds$dt_equal)), sum(ds$dt_equal %in% FALSE), all(ds$dt_equal %in% TRUE | is.na(ds$dt_equal)) && any(!is.na(ds$dt_equal)), "cutoff_day - t0 of the study's table against stage 1's stored dt"),
    it(1L, "the list", nrow(cmp) + nrow(bad), sum(!(cmp$pass %in% TRUE)) + nrow(bad), nrow(cmp) > 0L && all(cmp$pass %in% TRUE) && nrow(bad) == 0L,
       sprintf("pre-fit triples less rule 4 against stage 1's stored units; %d unit(s) only in the pre-fit list, %d only in stage 1's; %d kept data set(s) without a truth object or a design row", sum(cmp$n_only_prefit), sum(cmp$n_only_stored), nrow(bad))),
    it(2L, "the majors", nrow(eq), sum(eq$majors_equal %in% FALSE), all(eq$majors_equal %in% TRUE) && (nrow(kept) == 0L || nrow(left) / nrow(kept) <= KC103$max_left_out_share),
       sprintf("M_node against the stored majors where major_check is equal; %d of %d kept data set(s) left out of item 1 (%.2f%%; more than 1%% is a stop)", nrow(left), nrow(kept), if (nrow(kept)) 100 * nrow(left) / nrow(kept) else NA_real_)),
    it(3L, "the number", nrow(i3), sum(!(i3$pass %in% TRUE)), nrow(i3) > 0L && all(i3$pass %in% TRUE), "m3_split and m3_slope recomputed on stage 1's stored unit list against its stored cell and base values, 1e-12; cells pool3 and bg-MG"))
  items <- do.call(rbind, rows)
  extra <- c(sprintf("data sets dropped by stage 1 for a fit reason (in the pre-fit list, counted): %d, of which %d have at least one pre-fit unit", nrow(fitdrop), sum(fitdrop$n_prefit > 0L, na.rm = TRUE)),
             sprintf("data sets dropped by stage 1 for a truth reason: %d", sum(ds$status %in% "dropped_truth")),
             sprintf("data sets compared in item 1: %d", nrow(cmp)))
  if (!is.null(i4) && nrow(i4)) {
    mn <- i4[i4$cell == "pool3", , drop = FALSE]
    extra <- c(extra, sprintf("item 4 (M3pre against M3, no tolerance): %s%s", paste(sprintf("%s %s %.4f vs %.4f (difference %.4f)", i4$cell, i4$measure, i4$m3pre, i4$m3, i4$difference), collapse = "; "),
                                 if (any(mn$above_flag, na.rm = TRUE)) " -- THE MAIN CELL DIFFERS BY MORE THAN 0.05: report to the main session before C.10" else ""))
  }
  pass <- all(items$pass)
  list(pass = pass, items = items, lines = c(if (pass) "PASS" else "FAIL", sprintf("%s item %d %s: %d checked, %d failed -- %s", ifelse(items$pass, "ok  ", "FAIL"), items$item, items$name, items$n, items$n_fail, items$detail), extra))
}

# ---- 2. The jobs (run as a script) ----------------------------------------------------------------------------------------------------------------------
kn_c103_args <- function(a) {
  opt <- function(k, d = NULL) if (k %in% a) a[match(k, a) + 1L] else d
  list(mode = a[1L], s1 = opt("--s1-dir"), run2 = opt("--run2-root"), datasets = opt("--datasets"), out = opt("--out"), part = as.integer(opt("--part", 1L)), of = as.integer(opt("--of", 1L)),
       supersede = any(a %in% c("--supersede", "--force")))
}
kn_c103_abs <- function(p) if (is.null(p)) NULL else if (grepl("^/", p)) p else file.path(Sys.getenv("KN_STUDY"), p)
kn_c103_label_in <- function(path) any(grepl("^l2d_cpl_[A-Za-z0-9_.-]+$", strsplit(path, "/", fixed = TRUE)[[1L]]))
# A plain table (no `split` column): stage 1's cell and base tables and our own parts, through the guard's assertion.
kn_c103_read <- function(f) {
  kn_run2_assert_guard()
  hd <- l2d_header(f); cc <- rep(NA_character_, length(hd)); names(cc) <- hd; cc[intersect(c("dataset_id", "base_id", "group_set", "arm", "rate_set", "status", "unit_set", "stratum", "level", "measure", "major", "level_id", "drop_reason", "major_check", "status"), hd)] <- "character"
  con <- if (grepl("\\.gz$", f)) gzfile(f, "rt") else file(f, "rt"); on.exit(close(con))
  utils::read.delim(con, stringsAsFactors = FALSE, quote = "", comment.char = "", na.strings = "NA", colClasses = cc)
}
# Stage 1's data-set tables of the five groups, bound (the rows of the rate sets lit1 to lit3 only; a data set of another rate set, r1, is outside the main cell and counted by the caller).
kn_c103_s1_datasets <- function(s1_dir) {
  l <- lapply(KC103$groups, function(g) { f <- file.path(s1_dir, g, "l2d_datasets.tsv"); if (file.exists(f)) l2d_read_dev_tsv(f) else NULL })
  l <- Filter(Negate(is.null), l)
  if (!length(l)) stop(sprintf("stop: no l2d_datasets.tsv of stage 1 under %s", s1_dir), call. = FALSE)
  cols <- unique(unlist(lapply(l, names)))
  x <- do.call(rbind, lapply(l, function(z) { for (cn in setdiff(cols, names(z))) z[[cn]] <- NA; z[, cols, drop = FALSE] }))
  for (k in c("dataset_id", "base_id", "group", "rate_id")) x[[k]] <- as.character(x[[k]])
  x
}
# Stage 1's stored units of the oracle arm, of the given columns (units mode: the keys and the class; summary mode: all columns), of the groups of `groups`.
kn_c103_s1_units <- function(s1_dir, groups = KC103$groups, cols = NULL, ids = NULL) {
  l <- lapply(groups, function(g) {
    f <- file.path(s1_dir, g, "l2d_units.tsv.gz"); if (!file.exists(f)) return(NULL)
    hd <- l2d_header(f); cc <- rep(NA_character_, length(hd)); names(cc) <- hd; cc[intersect(hd, KL2D$text_cols)] <- "character"
    if (!is.null(cols)) { cc[setdiff(hd, cols)] <- "NULL" }
    u <- l2d_read_dev_tsv(f, cc); u <- u[u$arm == "oracle", , drop = FALSE]
    if (!is.null(ids)) u <- u[u$dataset_id %in% ids, , drop = FALSE]
    u
  })
  l <- Filter(Negate(is.null), l)
  if (!length(l)) return(NULL)
  do.call(rbind, l)
}
# One row of the per-data-set table.
kn_c103_ds_row <- function(row, status, ...) {
  x <- list(dataset_id = row$dataset_id, group = row$group, rate_id = row$rate_id, kept = row$kept %in% c(TRUE, "TRUE"), drop_reason = as.character(row$drop_reason), major_check = as.character(row$major_check),
            status = status, check_equal = as.character(row$major_check) %in% KC103$equal_checks, majors_equal = NA, dt_stored = as.numeric(row$dt), dt_design = NA_real_, dt_equal = NA,
            n_major_stored = suppressWarnings(as.integer(row$n_major)), n_major_node = NA_integer_, n_prefit = NA_integer_, n_after_rule4 = NA_integer_, n_stored = NA_integer_,
            n_only_prefit = NA_integer_, n_only_stored = NA_integer_, n_class_diff = NA_integer_, n_inf_diff = NA_integer_, pass = NA)
  a <- list(...); for (k in names(a)) x[[k]] <- a[[k]]
  as.data.frame(x, stringsAsFactors = FALSE)
}

kn_c103_main <- function(argv, design = NULL) {
  A <- kn_c103_args(argv)
  say <- function(...) cat(sprintf(...), "\n", sep = "")
  if (isTRUE(A$supersede) || nzchar(Sys.getenv("KN_SUPERSEDE", ""))) stop("refused: --supersede, --force and KN_SUPERSEDE are not accepted: a stage-C label is never overwritten", call. = FALSE)
  if (is.na(A$mode) || !(A$mode %in% c("units", "summary"))) stop("usage: kn_l2d_cpl_check103.R units|summary ...", call. = FALSE)
  if (is.null(A$out) || is.null(A$s1)) stop("--s1-dir and --out are required", call. = FALSE)
  if (!kn_c103_label_in(A$out)) stop(sprintf("refused: --out %s is not inside a stage-C label folder (l2d_cpl_<date>)", A$out), call. = FALSE)
  s1_dir <- kn_c103_abs(A$s1); out <- kn_c103_abs(A$out)
  verdict_file <- file.path(out, "l2d_cpl_check103_verdict.txt")
  kn_run2_assert_guard()
  if (A$mode == "units") {
    if (is.null(A$run2) || is.null(design)) stop("--run2-root and --datasets (the study's data-set table, through the guard) are required for units", call. = FALSE)
    run2 <- kn_c103_abs(A$run2)
    s1 <- kn_c103_s1_datasets(s1_dir)
    n_other <- sum(!(s1$rate_id %in% KC103$rates)); s1 <- s1[s1$rate_id %in% KC103$rates, , drop = FALSE]
    ids <- sort(unique(s1$dataset_id), method = "radix"); mine <- ids[((seq_along(ids) - 1L) %% A$of) + 1L == A$part]
    say("check 10.3 units part %d of %d: %d of %d data sets (%d data set(s) of another rate set left out)", A$part, A$of, length(mine), length(ids), n_other)
    stored_all <- kn_c103_s1_units(s1_dir, cols = KC103$stored_cols, ids = mine)
    D <- list(); P <- list(); UNM <- list()
    for (id in mine) {
      kn_run2_assert_guard()
      row <- s1[s1$dataset_id == id, , drop = FALSE]
      if (nrow(row) != 1L) stop(sprintf("%s is not one data set of stage 1", id), call. = FALSE)
      kept <- row$kept %in% c(TRUE, "TRUE"); reason <- as.character(row$drop_reason)
      if (!kept && reason %in% KC103$truth_reasons) { D[[length(D) + 1L]] <- kn_c103_ds_row(row, "dropped_truth"); next }
      drow <- design[match(id, design$dataset_id), , drop = FALSE]
      if (!nrow(drow) || is.na(drow$dataset_id)) { D[[length(D) + 1L]] <- kn_c103_ds_row(row, "no_design_row", pass = FALSE); next }
      dt <- kl1e_dt(drow)
      pr <- data.frame(dataset_id = id, view = c("oracle", "default"), variant = "default", row_id = kn_run2_fit_id(id, "karst", c("oracle", "default"), "default"), method = "karst", rate_id = row$rate_id, stringsAsFactors = FALSE)
      x <- l2d_load_dataset(row, pr, run2, FALSE)
      truth <- x$truth$truth
      if (is.null(truth) || is.null(truth$nodes)) { D[[length(D) + 1L]] <- kn_c103_ds_row(row, "truth_missing", pass = !kept, dt_design = dt, dt_equal = isTRUE(all.equal(dt, as.numeric(row$dt), tolerance = 0))); next }
      prow <- data.frame(dataset_id = id, base_seed = as.character(row$base_id), group = row$group, cpl_level_id = row$group, generator = row$generator, condition_id = row$condition_id,
                         rate_id = row$rate_id, design_id = if ("design_id" %in% names(design)) as.character(drow$design_id) else NA_character_, stringsAsFactors = FALSE)
      r <- kn_cpl_prefit_dataset(prow, truth, dt)
      pre <- r$units
      if (!is.null(pre)) P[[length(P) + 1L]] <- pre
      mn <- kl1e_major_node(truth$nodes)
      base <- list(dt_design = dt, dt_equal = isTRUE(all.equal(dt, as.numeric(row$dt), tolerance = 0)), n_major_node = length(mn), n_prefit = if (is.null(pre)) 0L else nrow(pre))
      if (!kept) { D[[length(D) + 1L]] <- do.call(kn_c103_ds_row, c(list(row, if (reason %in% KC103$fit_reasons) "dropped_fit" else "dropped_other"), base)); next }
      st <- stored_all[stored_all$dataset_id == id, , drop = FALSE]
      chk_eq <- as.character(row$major_check) %in% KC103$equal_checks
      maj_eq <- length(mn) == suppressWarnings(as.integer(row$n_major)) && all(st$major %in% mn)
      if (!chk_eq) { D[[length(D) + 1L]] <- do.call(kn_c103_ds_row, c(list(row, "left_out_major", majors_equal = NA), base)); next }
      Fo <- l2d_pred_vec(x$fits$oracle); Fd <- l2d_pred_vec(x$fits$default)
      keep4 <- if (is.null(pre) || is.null(x$fits$oracle) || is.null(x$fits$default)) NULL else kn_c103_rule4(pre, Fo, Fd)
      cmp <- kn_c103_compare(pre, st, keep4)
      base2 <- c(base, list(majors_equal = maj_eq, n_after_rule4 = cmp$n_after4, n_stored = cmp$n_stored, n_only_prefit = length(cmp$only_prefit), n_only_stored = length(cmp$only_stored),
                            n_class_diff = cmp$n_class_diff, n_inf_diff = cmp$n_inf_diff, pass = isTRUE(cmp$pass) && maj_eq))
      D[[length(D) + 1L]] <- do.call(kn_c103_ds_row, c(list(row, "compared"), base2))
      if (length(cmp$only_prefit) || length(cmp$only_stored))
        UNM[[length(UNM) + 1L]] <- data.frame(dataset_id = id, side = c(rep("only_prefit", length(cmp$only_prefit)), rep("only_stored", length(cmp$only_stored))), key = c(cmp$only_prefit, cmp$only_stored), stringsAsFactors = FALSE)
      rm(x); invisible(gc(verbose = FALSE))
    }
    p <- file.path(out, "parts"); dir.create(p, recursive = TRUE, showWarnings = FALSE)
    if (length(D)) kn_cpl_wtab(do.call(rbind, D), file.path(p, sprintf("c103_ds_%03d.tsv", A$part)))
    if (length(P)) kn_cpl_wtab(do.call(rbind, P), file.path(p, sprintf("c103_prefit_%03d.tsv.gz", A$part)))
    if (length(UNM)) kn_cpl_wtab(do.call(rbind, UNM), file.path(p, sprintf("c103_unmatched_%03d.tsv", A$part)))
    say("part %d written: %d data set(s) read", A$part, length(D))
    return(invisible(0L))
  }
  # summary
  if (file.exists(verdict_file)) stop(sprintf("refused: %s exists (the folder holds a verdict: never overwritten)", verdict_file), call. = FALSE)
  want <- sprintf("c103_ds_%03d.tsv", seq_len(A$of)); miss <- want[!file.exists(file.path(out, "parts", want))]
  if (length(miss)) stop(sprintf("stop: the summary needs all %d parts and %d file(s) are missing (%s)", A$of, length(miss), paste(utils::head(miss, 4L), collapse = ", ")), call. = FALSE)
  rd <- function(pat) { fs <- sort(list.files(file.path(out, "parts"), pattern = pat, full.names = TRUE)); l <- lapply(fs, kn_cpl_rtab); l <- Filter(function(z) nrow(z) > 0L, l); if (length(l)) do.call(rbind, l) else NULL }
  ds <- rd("^c103_ds_"); pre <- rd("^c103_prefit_"); unm <- rd("^c103_unmatched_")
  for (cn in c("kept", "check_equal", "majors_equal", "dt_equal", "pass")) if (cn %in% names(ds)) ds[[cn]] <- ifelse(is.na(ds[[cn]]), NA, ds[[cn]] %in% c(TRUE, "TRUE"))
  ds$n_prefit <- suppressWarnings(as.integer(ds$n_prefit))
  # stage 1's stored tables: the units of the oracle arm (all columns), the cell rows and the base rows of the main cell, bg-MG, bg-G and chr
  S <- kn_c103_s1_units(s1_dir)
  if (is.null(S)) stop(sprintf("stop: no l2d_units.tsv.gz of stage 1 under %s", s1_dir), call. = FALSE)
  s1lib <- new.env(); sys.source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_l2d_lib_Ver3.R"), envir = s1lib)           # stage 1's original library: the group sets of its cells (pool3 is not in the marked copy)
  sets <- s1lib$KL2D$group_sets; rates <- s1lib$KL2D$rate_sets[["lit1-3"]]
  cell_f <- file.path(s1_dir, "summary", "l2d_cell.tsv"); base_f <- file.path(s1_dir, "summary", "l2d_base.tsv.gz")
  if (!file.exists(cell_f) || !file.exists(base_f)) stop(sprintf("stop: stage 1's summary tables are missing under %s/summary", s1_dir), call. = FALSE)
  CE <- kn_c103_read(cell_f); BA <- kn_c103_read(base_f)
  sel <- function(T, gs) T[T$group_set == gs & T$arm == "oracle" & T$rate_set == "lit1-3" & T$status == "primary" & T$unit_set == "all" & T$stratum == "all" & T$level == "all", , drop = FALSE]
  S <- S[S$rate_id %in% rates, , drop = FALSE]
  i3 <- list(); i4 <- list()
  for (cl in KC103$cells) {
    rows <- S[S$group %in% sets[[cl]], , drop = FALSE]
    if (cl %in% KC103$item3_cells && nrow(rows)) i3[[length(i3) + 1L]] <- kn_c103_item3(kn_c103_view_frame(rows), cl, sel(CE, cl), sel(BA, cl))
    if (!is.null(pre)) { pu <- pre[pre$group %in% sets[[cl]] & pre$dataset_id %in% ds$dataset_id[ds$rate_id %in% rates], , drop = FALSE]
      if (nrow(pu)) { for (cn in c("onesided", "in_m4", "in_m2", "inf_is_major", "gain_is_major", "loss_is_major", "both_marked", "marked_lower", "at_hinge")) if (cn %in% names(pu)) pu[[cn]] <- pu[[cn]] %in% c(TRUE, "TRUE")
        i4[[length(i4) + 1L]] <- kn_c103_item4(pu, cl, sel(CE, cl)) } }
  }
  i3 <- if (length(i3)) do.call(rbind, i3) else data.frame(cell = character(0), measure = character(0), pass = logical(0)); i4 <- if (length(i4)) do.call(rbind, i4) else NULL
  v <- kn_c103_verdict(ds, i3, i4)
  dir.create(out, recursive = TRUE, showWarnings = FALSE)
  kn_cpl_wtab(ds, file.path(out, "l2d_cpl_check103_datasets.tsv")); kn_cpl_wtab(v$items, file.path(out, "l2d_cpl_check103_items.tsv")); kn_cpl_wtab(i3, file.path(out, "l2d_cpl_check103_item3.tsv"))
  if (!is.null(i4)) kn_cpl_wtab(i4, file.path(out, "l2d_cpl_check103_item4.tsv"))
  if (!is.null(unm)) kn_cpl_wtab(utils::head(unm, KC103$max_listed), file.path(out, "l2d_cpl_check103_unmatched.tsv"))
  writeLines(v$lines, verdict_file); for (l in v$lines) say("%s", l)
  invisible(if (v$pass) 0L else 1L)
}

local({
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  if (!is.na(this) && identical(basename(this), "kn_l2d_cpl_check103.R")) {
    Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
    source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) kn_guard first
    suppressPackageStartupMessages(library(digest))                                   # (2) packages and sources
    if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
    for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_measures.R", "kn_d4_score_lib.R", "kn_d4_table_lib.R", "kn_d4b_score_lib.R", "kn_l1e_lib_Ver3.R", "kn_l2d_cpl_lib.R", "kn_l2d_cpl_prefit_Ver2.R"))
      source(file.path(Sys.getenv("KN_STUDY"), "R", f))
    argv <- commandArgs(trailingOnly = TRUE)
    f_ds <- if ("--datasets" %in% argv) kn_c103_abs(argv[match("--datasets", argv) + 1L]) else NULL
    design <- if (!is.null(f_ds) && identical(argv[1L], "units")) kn_split_guard_start(f_ds) else NULL       # (3) the guard, LAST: the study's data-set table through it
    if (is.null(design)) kn_split_guard_start()
    if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)
    quit(status = kn_c103_main(argv, design))
  }
})
