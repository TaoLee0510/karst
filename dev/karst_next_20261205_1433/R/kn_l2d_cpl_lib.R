# L2D-CPL change (begin; the header of the copy)
# kn_l2d_cpl_lib.R -- stage 1's library as stage C of line L2d uses it (step C.5, L2D_C.5): a MARKED COPY of R/kn_l2d_lib_Ver3.R (sha256 0308946d1523654055c8861f0c66e5b41720e847d3bea52f53f339af6fc36ebd, the version in force).
# Every change is marked `L2D-CPL change` (one line, or a block between `L2D-CPL change (begin)` and `L2D-CPL change (end)`); every other line is stage 1's, unchanged (the header comments of stage 1 below included).
# Specification: design/D2d_COUPLING_r2.md (sha256 916a25e4fdc5d314021cfbafb3c8ee597ef00eae6e3fdd2024aa6962d32f7f6d) 15.6 (every reader of `group`: the labels `cpl`, `cpl-chr`, `cpl-hng` of G1, set unconditionally and never by km_group_of();
# `cpl-chr` counts as `chr` for the event part of M6 only, G3; the cells of G4) and 9 (the groups of the pure-GRF cross-check: stage 1 holds `bg-G`, the 0.8 control, only; the three other wavelengths get `xw-0p2`, `xw-0p4`,
# `xw-1p6` here); PLAN_L2d_AMENDMENT_3_r3.md (sha256 fc19a493724ab69c3fc07dc2a222681824271f3236ca2a4216ac1ecc93fa9416) 13. The U0 fit of stage C is the variant L2d-U0 (fitted in the same array as the forms, r3 8.5): where stage 1 reads the
# KARST fit of variant `default`, l2d_plan() hands it the L2d-U0 rows under that name; the fit id (row_id) is the L2d-U0 record's. Nothing else of stage 1's rules is changed: units, sides, classes, levels, M2 to M7, the checks.
# The seed keys of stage 1's cells are prefixed d1|table|l2d_cpl|s1cell (and ...|m6) so that no key of stage 1 is used again (15.7).
# L2D-CPL change (end)
# Version 3 (fix round L2D_1.5_fix, log/L2D_1.5_fix.md): l2d_split_levels no longer calls seq(2L, length(i), by = 2L) (an error when a major has exactly one unit of class none); the halves are
# taken by position (odd ranks to half A, even ranks to half B). Nothing else is changed from Version 2.
# Version 2 (fix round of the audit log/L2D_1.4.md; the step-1.3 file R/kn_l2d_lib.R is unchanged): finding 1 (8.3 compares the oracle arm with the default arm explicitly),
# finding 2 (8.1 cannot end as not applied or dr-only where O-L1e holds the group), finding 3 (M7 uses the scored horizons only), finding 4 (M7 secondary: A1 from the
# secondary level). No rule, threshold or definition of the note is changed.
# kn_l2d_lib_Ver3.R -- the stage-1 profile of line L2d: what the default prior does at a direction without data
# (code of design/D2d_PROFILE_r4.md, sha256 87f5c63d6f7bb1cc14e5ff912f5bf7a26ec595ec6ce37cbd7de5c04bf6a5cee1; PLAN_L2d step 1.3).
# Section numbers in the comments are the note's. "D1 ... D14", "R1", "R2" are its departures and rulings (section 0).
#
# The file holds functions only. Everything that is computed is a pure function of objects in memory. The readers
# (section A.3) call kn_run2_assert_guard() first; the table readers take the development rows through kn_dev_rows. No fit is
# made and nothing is predicted: the file calls no fitting or prediction function of the package (the tests scan for that).
# Needs, sourced by the caller: R/kn_split_guard.R, R/kn_run2_lib.R, R/kn_measures.R, R/kn_d4_score_lib.R, R/kn_d4_table_lib.R,
# R/kn_d4b_score_lib.R and the audited O-L1e library R/kn_l1e_lib_Ver3.R (sourced, never edited: kl1e_major_node, kl1e_ref,
# kl1e_scales, kl1e_info_class, kl1e_dt, kl1e_edge_truth, .kl1e_ids).
#
# Where the note leaves a point to step 1.3 (its section 12) the answer is a constant or a rule here, with its source:
#   (a) F `map$mean` is NOT self*exp(mode) at the domain states in the package code: as_alfak() (karst R/alfak-compat.R lines 426, 434-436, 462-475)
#       stores the mean over draws of (relative + level) / divisor, with divisor = 2 P - 1 (correct_efflux = TRUE, as the default fits are made:
#       R/kn_e2_fit.R line 47) and the level of alfak's population growth (n0, nb), not the model's own level. So route A is not confirmed (guard (a)
#       of 3.4 fails): KL2D$route_a_confirmed is FALSE and every data set takes route B. The route-A function and its run-time guards (b), (c)
#       are still written and tested.
#   (b) the package default birth rate is 1 (karst R/sparse-joint.R line 992); the default KARST fit is called with counts, dt and beta only
#       (R/kn_e2_fit.R lines 9-11), so B = 1 (the oracle records hold the same: R/kn_d2_oracle.R line 49, birth_rate = eval(f$birth_rate)).
#   (c) target record: design/E1_FORECAST_MEASURES.md 10.1 (lines 403-421) and R/kn_e2_forecast.R lines 99-116: `U` is a character vector of labels;
#       `horizons` is a list named by horizon ("11", "26", "70"); per horizon `truth_on_U` is a named count vector (positive
#       only), `truth_cells` the total, `truth_out_cells` the cells outside U and `truth_out_karyotypes` the NUMBER of distinct
#       karyotypes outside U (not labels). Package E has no inclusion threshold of its own (E1 section 10 and 11: only the log-score
#       constant eps = 0.01, which is a smoothing constant); the share 0.01 of 4.7 stands.
#   (d) edge tables: `l1e_edges` (key dataset_id, lo, hi; columns chromosome, base, dr, ...) and `l1e_edge_pred` (key dataset_id, lo, hi,
#       arm, variant; column dp, ...) both carry `split` (design/D1e_PROFILE.md section 8; R/kn_l1e_Ver3.R lines 288-310).
#   (e) condition ids (R/kn_measures.R lines 84-97, km_group_of): the three groups are MD-(G0p8|J3P4g)-(chr|ctx|iso)-(x1p3|x2); the background
#       is G for G0p8 and MG for J3P4g. The two background conditions are G-w0p8 (km_group_of: "ctrl") and MG-J3-P4-g (km_group_of:
#       "patchy"); both groups hold other conditions, so the background sets are chosen by the exact condition id.

KL2D <- list(
  version = "L2d profile code Ver3 (design/D2d_PROFILE_r4.md, 87f5c63d)",
  note_sha256 = "87f5c63d6f7bb1cc14e5ff912f5bf7a26ec595ec6ce37cbd7de5c04bf6a5cee1",
  # L2D-CPL change (begin; 15.6 G1, G4 and 9: the groups and the cells of stage C; the study's group sets pool3, pool5, iso, chr, ctx and bg-MG do not exist in a table of stage C)
  groups = c("iso", "chr", "ctx", "bg-G", "bg-MG", "cpl", "cpl-chr", "cpl-hng", "xw-0p2", "xw-0p4", "xw-1p6"),
  driver_groups = c("iso", "chr", "ctx"),
  bg_conditions = c(`bg-G` = "G-w0p8", `bg-MG` = "MG-J3-P4-g", `xw-0p2` = "G-w0p2", `xw-0p4` = "G-w0p4", `xw-1p6` = "G-w1p6"),
  cpl_groups = c("cpl", "cpl-chr", "cpl-hng"), event_groups = c("chr", "ctx", "cpl-chr"),
  group_sets = list(cpl = "cpl", `cpl-chr` = "cpl-chr", `cpl-hng` = "cpl-hng", `bg-G` = "bg-G", `xw-0p2` = "xw-0p2", `xw-0p4` = "xw-0p4", `xw-1p6` = "xw-1p6"),
  # L2D-CPL change (end)
  rate_sets = list(`lit1-3` = c("lit1", "lit2", "lit3"), lit1 = "lit1", lit2 = "lit2", lit3 = "lit3", r1 = "r1"),
  arms_of_set = list(`lit1-3` = c("oracle", "default"), lit1 = c("oracle", "default"), lit2 = c("oracle", "default"),
                     lit3 = c("oracle", "default"), r1 = "both"),
  main_cell = c(group_set = "cpl", arm = "oracle", rate_set = "lit1-3"),   # L2D-CPL change
  statuses = c("primary", "secondary"),
  unit_sets = c("all", "base", "partner"),
  # records
  plugin_order = c("O-L1", "O-L1b", "B7b", "O-L1+B7b", "O-L1b+B7b"),     # which oracle plug-in record gives n_major, the birth rate, proxy scales
  max_plugin_reads = 2L,
  birth_rate_default = 1,
  dts = c(11, 26, 70),
  # definitions (3, 4)
  min_side_level = 5L, min_units_ds = 3L, min_half_sides = 3L,
  min_units_base = 20L, min_ds_base = 3L, min_base_cell = 5L, base_lt10 = 10L, min_units_row4 = 200L,
  row_hi = 1.05, row_lo = 0.95,
  appear_share = 0.01,
  # checks (1.7, 8.2)
  delta = 0.02, tau = 0.01, clean_x = 0.25,
  gamma_grid = round(seq(-15, 15) / 100, 2),
  route_a_confirmed = FALSE, route_a_tol = 1e-9, route_a_bound = 0.5,
  proxy_tol = 1e-10, attained_min = 0.01,
  edge_tol = 1e-12, identity_tol = 1e-12,
  n_boot = 10000L,
  text_cols = c("dataset_id", "base_id", "split", "group", "background", "rate_id", "generator", "arm", "fit_id", "major", "gain_kary", "loss_kary", "lo", "hi", "karyotype", "side", "class", "class_sec", "horizon", "scale_src", "abs_route", "major_check", "condition_id"),
  strata = c("all", "background", "rate_id", "dt", "generator", "inf_side", "inf_large", "marked_side", "inf_count", "absx", "n_lev", "n_major_class"),
  # reasons
  drop_reasons = c("truth_error", "truth_invalid", "fit_missing_oracle", "fit_missing_default", "fit_error_oracle", "fit_error_default", "no_prediction"),
  triple_reasons = c("major_not_node", "major_rate_na", "nb_not_in_domain", "nb_not_node", "nb_rate_na", "pred_na"),
  clean_check_ok = c("equal", "record_subset", "prefix_equal"),
  anchor_seeds = c(
    cell = "d1|table|l2d|cell|pool3|oracle|lit1-3|primary|all|ratio_raw|all|all",
    cell_secondary = "d1|table|l2d|cell|iso|default|lit2|secondary|base|m2_slope|background|G")
)

l2d_defect <- function(msg) stop(structure(class = c("l2d_defect", "error", "condition"), list(message = msg, call = NULL)))
l2d_med <- function(x) { x <- x[is.finite(x)]; if (length(x)) stats::median(x) else NA_real_ }
l2d_na <- function(n, v = NA_real_) rep(v, n)

# ---- A.1 Groups, backgrounds, karyotype labels ----------------------------------------------------------------------------------

# The group of a condition id: iso, chr, ctx (km_group_of), `bg-G` and `bg-MG` for the two background conditions, else NA.
l2d_group_label <- function(condition_id) {
  c <- as.character(condition_id)
  g <- km_group_of(c)
  out <- ifelse(g %in% KL2D$driver_groups, g, NA_character_)
  out[c %in% KL2D$bg_conditions[["bg-G"]]] <- "bg-G"
  out[c %in% KL2D$bg_conditions[["bg-MG"]]] <- "bg-MG"
  # L2D-CPL change (begin; 15.6 G1: the three labels by the exact patterns of kn_l2d_cpl_group(); km_group_of() returns NA for these ids and is not asked; 9: the pure-GRF controls)
  out[grepl("^CPL-J3P4g-(str|m0p50|m0p25|p0p00|p0p25)$", c)] <- "cpl"
  out[grepl("^CPL-J3P4g-(str|m0p50|m0p25|p0p00|p0p25)-chr-x2$", c)] <- "cpl-chr"
  out[grepl("^CPL-J3P4g-hng$", c)] <- "cpl-hng"
  for (w in c("xw-0p2", "xw-0p4", "xw-1p6")) out[c %in% KL2D$bg_conditions[[w]]] <- w
  # L2D-CPL change (end)
  out
}
# The background of a condition id: "G" or "MG" (NA when it cannot be read from the id; counted by the caller).
l2d_background <- function(condition_id) {
  c <- as.character(condition_id); out <- rep(NA_character_, length(c))
  out[grepl("^MD-G0p8-(chr|ctx|iso)-(x1p3|x2)$", c) | c == KL2D$bg_conditions[["bg-G"]]] <- "G"
  out[grepl("^MD-J3P4g-(chr|ctx|iso)-(x1p3|x2)$", c) | c == KL2D$bg_conditions[["bg-MG"]]] <- "MG"
  out[grepl("^CPL-J3P4g-", c)] <- "MG"; out[c %in% KL2D$bg_conditions[c("xw-0p2", "xw-0p4", "xw-1p6")]] <- "G"   # L2D-CPL change
  out
}

# Labels of K + delta on chromosome `chrom` (one value per row of the numeric matrix Kmat).
l2d_shift_labels <- function(Kmat, chrom, delta) {
  M <- unname(Kmat); i <- cbind(seq_len(nrow(M)), chrom)
  M[i] <- M[i] + delta
  km_format_karyotypes(M)
}

# Probability that a daughter keeps the parent's copy number: the closed form of karst::chromosome_transition_probability(cn, cn, beta)
# (src/karst_core.h): sum over m = 0, 2, 4, ... <= cn of C(cn, m) beta^m (1 - beta)^(cn - m) 0.5^m C(m, m / 2). The tests compare it with a
# hand value; when the package is loaded the check-only job compares it with the package's own function.
l2d_stay <- function(cn, beta) {
  vapply(cn, function(p) {
    if (!is.finite(p) || p < 0) return(NA_real_)
    m <- seq(0, p, by = 2)
    sum(choose(p, m) * beta^m * (1 - beta)^(p - m) * 0.5^m * choose(m, m / 2))
  }, 0)
}
# self(k) = 2 P(k) - 1 for the rows of a copy-number matrix (the package's sparse_joint_self_probability: product over chromosomes of the stay probability).
l2d_self <- function(Kmat, beta) {
  Kmat <- unname(as.matrix(Kmat))
  if (!nrow(Kmat)) return(numeric(0))
  ok <- rowSums(!is.finite(Kmat) | Kmat < 0) == 0
  out <- rep(NA_real_, nrow(Kmat))
  if (any(ok)) {
    mx <- max(Kmat[ok, ])
    stay <- l2d_stay(0:mx, beta)
    out[ok] <- 2 * exp(rowSums(log(matrix(stay[Kmat[ok, , drop = FALSE] + 1L], nrow = sum(ok))))) - 1
  }
  out
}
# self of a vector of labels (one parse per distinct label).
l2d_self_labels <- function(labels, beta) {
  u <- unique(as.character(labels))
  if (!length(u)) return(numeric(0))
  v <- l2d_self(km_parse_karyotypes(u), beta)
  unname(v[match(as.character(labels), u)])
}

# ---- A.2 The planned rows ------------------------------------------------------------------------------------------------------

# The planned rows of the profile from the fit task tables (development rows only: the caller passes the tables through
# kn_split_guard_start). One data set is planned when it is a two-time-point data set of the rate sets lit1-3 or r1, of a group of
# KL2D$groups, and has a KARST `default` row in the baseline table. Plug-in rows (KL2D$plugin_order) are listed for metadata.
# Returns list(ds, plan): `ds` one row per data set (group label, background), `plan` one row per (data set, view, variant) as
# kl1e_plan (view oracle, default or both; both only at r1).
l2d_plan <- function(tabs) {
  x <- do.call(rbind, lapply(tabs, function(t) {
    miss <- setdiff(.kl1e_ids, names(t)); if (length(miss)) stop("a fit task table lacks: ", paste(miss, collapse = ", "), call. = FALSE)
    t[t$kind == "fit", .kl1e_ids, drop = FALSE]
  }))
  x$group <- l2d_group_label(x$condition_id)
  x$variant[x$variant == "L2d-U0"] <- "default"   # L2D-CPL change: the U0 fit of stage C is the variant L2d-U0 (its row_id, the L2d-U0 record's, is kept)
  want <- x$n_tp == 2L & x$rate_id %in% c("lit1", "lit2", "lit3", "r1") & x$method == "karst" & !is.na(x$group) &
    x$variant %in% c("default", KL2D$plugin_order)
  x <- x[want & !duplicated(x$row_id), , drop = FALSE]
  has_default <- unique(x$dataset_id[x$variant == "default"])
  x <- x[x$dataset_id %in% has_default, , drop = FALSE]
  if (!nrow(x)) stop("no planned row in the fit task tables", call. = FALSE)
  ds <- x[!duplicated(x$dataset_id), c("dataset_id", "base_seed", "condition_id", "rate_id", "generator", "design_id", "set", "split", "population_id", "cutoff_day", "group"), drop = FALSE]
  ds$background <- l2d_background(ds$condition_id)
  plan <- do.call(rbind, lapply(c("oracle", "default", "both"), function(v) {
    y <- x[kn_run2_in_arm(x$arm, v) & ((v == "both") == (x$rate_id == "r1")), , drop = FALSE]
    if (!nrow(y)) return(NULL)
    data.frame(dataset_id = y$dataset_id, view = v, variant = y$variant, row_id = y$row_id, method = y$method, rate_id = y$rate_id, stringsAsFactors = FALSE)
  }))
  d <- duplicated(paste(plan$dataset_id, plan$view, plan$variant))
  if (any(d)) l2d_defect(sprintf("two planned rows for %s, view %s, variant %s", plan$dataset_id[d][1L], plan$view[d][1L], plan$variant[d][1L]))
  ds <- ds[order(ds$dataset_id, method = "radix"), , drop = FALSE]; rownames(ds) <- NULL
  plan <- plan[order(plan$dataset_id, plan$view, plan$variant, method = "radix"), , drop = FALSE]; rownames(plan) <- NULL
  list(ds = ds, plan = plan)
}

# ---- A.3 Guarded readers (nothing else in this file reads a file) -------------------------------------------------------------------

# The guard set-up: the one call a runner makes LAST in its set-up (PLAN_Ver5 5, rule 1); the table is read through kn_split_guard_start.
l2d_guard_setup <- function(table = NULL, tables_dir = NULL) {
  tab <- kn_split_guard_start(table, tables_dir)
  kn_run2_assert_guard()
  tab
}
l2d_read_rds <- function(f) { kn_run2_assert_guard(); readRDS(f) }
# A table with a `split` column: the development rows only (rule 3). `f` may be a .gz file. The identifier columns are read as text (a base seed
# of 100000 must not become "1e+05"); every other column by type.
l2d_read_dev_tsv <- function(f, colClasses = NULL) {
  kn_run2_assert_guard()
  hd <- l2d_header(f)
  if (is.null(colClasses)) { colClasses <- rep(NA_character_, length(hd)); names(colClasses) <- hd; colClasses[intersect(hd, KL2D$text_cols)] <- "character" }
  con <- if (grepl("\\.gz$", f)) gzfile(f, "rt") else file(f, "rt")
  on.exit(close(con))
  x <- utils::read.delim(con, stringsAsFactors = FALSE, quote = "", comment.char = "", na.strings = "NA", colClasses = colClasses)
  if (!("split" %in% names(x))) l2d_defect(sprintf("%s has no split column: it cannot be read", basename(f)))
  kn_dev_rows(x)
}
# The first line of a table (its header) and its size: the check-only job reads nothing else of an edge table.
l2d_header <- function(f) {
  kn_run2_assert_guard()
  con <- if (grepl("\\.gz$", f)) gzfile(f, "rt") else file(f, "rt")
  on.exit(close(con))
  strsplit(readLines(con, n = 1L), "\t", fixed = TRUE)[[1L]]
}
# Writes a table (atomically; .gz by extension). The output folders are fresh and hold no sealed id.
l2d_write_tsv <- function(x, f) {
  dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE)
  tmp <- paste0(f, ".tmp", Sys.getpid())
  con <- if (grepl("\\.gz$", f)) gzfile(tmp, "w") else file(tmp, "w")
  utils::write.table(x, con, sep = "\t", quote = FALSE, row.names = FALSE, na = "NA")
  close(con)
  if (!file.rename(tmp, f)) stop("could not write ", f, call. = FALSE)
  invisible(f)
}
# Files of the run2 tree (RECORD_SPEC 1). The run record beside a fit or truth file says it is complete.
l2d_exists2 <- function(f) file.exists(f) && file.exists(paste0(f, ".run.tsv"))
l2d_fit_file <- function(run2_root, rate_id, row_id) kn_run2_out_file(run2_root, list(kind = "fit", method = "karst", rate_id = rate_id, row_id = row_id))
l2d_target_file <- function(run2_root, rate_id, dataset_id) file.path(run2_root, "forecasts", "ref_true_landscape", rate_id, paste0(dataset_id, "__fc_targets.rds"))

# Loads what one data set needs, through the guarded readers: the truth object, the default KARST record of each arm, up to
# KL2D$max_plugin_reads oracle plug-in records per arm (metadata only), the target record. A missing record is NULL.
# `pr`: the plan rows of the data set; `read_target` FALSE leaves the target out.
l2d_load_dataset <- function(row, pr, run2_root, read_target = TRUE) {
  kn_run2_assert_guard()
  tf <- kd4_truth_file(run2_root, list(rate_id = row$rate_id, dataset_id = row$dataset_id))
  tr <- if (l2d_exists2(tf)) l2d_read_rds(tf) else NULL
  rd <- function(rid) { f <- l2d_fit_file(run2_root, row$rate_id, rid); if (l2d_exists2(f)) l2d_read_rds(f) else NULL }
  views <- unique(pr$view)
  arm_views <- if ("both" %in% views) list(oracle = "both", default = "both") else list(oracle = "oracle", default = "default")
  by_view <- list()
  for (v in unique(unlist(arm_views))) {
    d <- pr$row_id[pr$view == v & pr$variant == "default"]
    fit <- if (length(d) == 1L) rd(d) else NULL
    p <- NULL; n <- 0L
    for (variant in KL2D$plugin_order) {
      rid <- pr$row_id[pr$view == v & pr$variant == variant]
      if (length(rid) != 1L || n >= KL2D$max_plugin_reads) next
      r <- rd(rid); n <- n + 1L
      if (is.null(r) || l2d_rec_status(r) != "ok" || is.null(l2d_get(l2d_get(l2d_get(r, "extra"), "oracle"), "domain"))) next
      acts <- l2d_get(l2d_get(l2d_get(r, "extra"), "oracle"), "acts")
      if (is.null(p)) p <- r
      if (length(acts) && !any(acts %in% TRUE)) { p <- r; break }          # an oracle build whose options all read acts = FALSE can serve as a proxy
    }
    by_view[[v]] <- list(fit = fit, plug = p, n = n)
  }
  fits <- list(oracle = by_view[[arm_views$oracle]]$fit, default = by_view[[arm_views$default]]$fit)
  plug <- list(oracle = by_view[[arm_views$oracle]]$plug, default = by_view[[arm_views$default]]$plug)
  plug_n <- vapply(by_view, function(z) z$n, 0L)
  tg <- if (read_target) { f <- l2d_target_file(run2_root, row$rate_id, row$dataset_id); if (file.exists(f)) l2d_read_rds(f) else NULL } else NULL
  list(truth = tr, fits = fits, plug = plug, target = tg, n_plugin_reads = plug_n)
}

# ---- A.4 Records ------------------------------------------------------------------------------------------------------------------

l2d_get <- function(x, k) if (is.list(x)) x[[k, exact = TRUE]] else NULL
# "ok": status ok with a prediction on the nodes and no `not_defined` flag (the O-L1e rule); "error", or "missing" for NULL.
l2d_rec_status <- function(r) {
  if (is.null(r)) return("missing")
  ex <- l2d_get(r, "extra")
  if (identical(r[["status", exact = TRUE]], "ok") && !isTRUE(l2d_get(ex, "not_defined"))) "ok" else "error"
}
l2d_has_prediction <- function(r) !is.null(r[["prediction", exact = TRUE]]) && identical(r[["prediction_on", exact = TRUE]], "nodes") &&
  is.data.frame(r$prediction) && nrow(r$prediction) > 0L
# Predicted fitness by karyotype; non-finite values are NA.
l2d_pred_vec <- function(r) {
  p <- r$prediction
  v <- stats::setNames(as.numeric(p$fitness), as.character(p$karyotype))
  v[!is.finite(v)] <- NA_real_
  v
}

# The majors of 3.1: M_rec (the first n labels of the domain, n = n_major of an oracle plug-in record) else M_node by the package rule;
# `major_check` equal / record_subset / differ with a record, prefix_equal / prefix_differ without (D13).
l2d_majors <- function(domain, n_major, nodes) {
  mn <- kl1e_major_node(nodes); domain <- as.character(domain)
  if (length(n_major) == 1L && is.finite(n_major) && n_major >= 1L && length(domain)) {
    mr <- domain[seq_len(min(as.integer(n_major), length(domain)))]
    check <- if (setequal(mr, mn)) "equal" else if (all(mr %in% mn)) "record_subset" else "differ"
    list(use = mr, node = mn, rec = mr, check = check)
  } else {
    mn <- mn[order(match(mn, domain), na.last = TRUE)]
    dm <- domain[seq_len(min(length(mn), length(domain)))]
    list(use = mn, node = mn, rec = NULL, check = if (setequal(dm, mn)) "prefix_equal" else "prefix_differ")
  }
}

# Scales of a record as c(dosage, curvature, residual) (NA where absent) from extra$scales (kl1e_scales).
l2d_scales_vec <- function(r) {
  s <- kl1e_scales(l2d_get(r, "extra"))
  v <- c(dosage = NA_real_, curvature = NA_real_, residual = NA_real_)
  if (!is.null(s)) for (k in names(v)) if (k %in% names(s)) v[[k]] <- s[[k]]
  v
}
# The scales of a data set and arm (4.2): the default record's own; else a proxy (an oracle-build record of the same data set and arm
# whose options all read acts = FALSE and whose prediction equals the default's at every node to KL2D$proxy_tol); else none.
l2d_scale_source <- function(default_rec, plug_rec) {
  s <- l2d_scales_vec(default_rec)
  if (all(is.finite(s[c("dosage", "curvature")]))) return(list(src = "default", sd = s, proxy_differs = FALSE))
  if (!is.null(plug_rec) && l2d_rec_status(plug_rec) == "ok" && l2d_has_prediction(plug_rec)) {
    ps <- l2d_scales_vec(plug_rec)
    acts <- l2d_get(l2d_get(l2d_get(plug_rec, "extra"), "oracle"), "acts")
    if (all(is.finite(ps[c("dosage", "curvature")])) && length(acts) && !any(acts %in% TRUE)) {
      a <- l2d_pred_vec(default_rec); b <- l2d_pred_vec(plug_rec)
      same <- setequal(names(a), names(b)) && all(abs(a - b[names(a)]) <= KL2D$proxy_tol | (is.na(a) & is.na(b[names(a)])))
      if (isTRUE(same)) return(list(src = "proxy", sd = ps, proxy_differs = FALSE))
      return(list(src = "none", sd = c(dosage = NA_real_, curvature = NA_real_, residual = NA_real_), proxy_differs = TRUE))
    }
  }
  list(src = "none", sd = c(dosage = NA_real_, curvature = NA_real_, residual = NA_real_), proxy_differs = FALSE)
}

# ---- B. Units, steps, levels (3) ----------------------------------------------------------------------------------------------------

# The class of a unit from the two side flags: both / gain_only / loss_only / none (3.3).
l2d_class_of <- function(gain_inf, loss_inf) ifelse(gain_inf & loss_inf, "both", ifelse(gain_inf, "gain_only", ifelse(loss_inf, "loss_only", "none")))
l2d_info_index <- function(c0, c1, dt) ifelse(c0 > 0 & c1 > 0, dt^2 * c0 * c1 / (c0 + c1), 0)

# The arm-free part of the units of one data set (3.1, 3.2, 3.6; counts and the truth only).
#   truth    the truth object's `truth` (nodes with karyotype, count_t0, count_t1, rate, multiplier, in_benchmark)
#   domain   F `domain` (identical in both arms); majors  l2d_majors(); preds  list(oracle = <named fitness>, default = <named fitness>)
#   dt       the interval in days (kl1e_dt)
# Returns list(units, n_triples, dropped (named integer, six reasons), lone (lone sides), centre, n_domain_not_node, ref).
l2d_skeleton <- function(truth, domain, majors, preds, dt) {
  nodes <- truth$nodes; lab <- as.character(nodes$karyotype); domain <- as.character(domain)
  c0 <- nodes$count_t0; c1 <- nodes$count_t1; rate <- nodes$rate; mult <- nodes$multiplier; inb <- nodes$in_benchmark
  M <- as.character(majors$use); nM <- length(M)
  KM <- km_parse_karyotypes(M); nchr <- ncol(KM)
  D <- km_parse_karyotypes(domain)
  cd <- c0[match(domain, lab)] + c1[match(domain, lab)]; cd[is.na(cd)] <- 0
  centre <- if (sum(cd) > 0) colSums(D * cd) / sum(cd) else rep(NA_real_, nchr)
  ref <- kl1e_ref(domain, nodes)$ref
  tr <- data.frame(major = rep(M, each = nchr), chrom = rep(seq_len(nchr), times = nM), stringsAsFactors = FALSE)
  Kr <- unname(KM[rep(seq_len(nM), each = nchr), , drop = FALSE])
  tr$gain_kary <- l2d_shift_labels(Kr, tr$chrom, 1); tr$loss_kary <- l2d_shift_labels(Kr, tr$chrom, -1)
  im <- match(tr$major, lab); ig <- match(tr$gain_kary, lab); il <- match(tr$loss_kary, lab)
  fin <- function(v) is.finite(v)
  ps <- lapply(preds, function(F) list(m = unname(F[tr$major]), g = unname(F[tr$gain_kary]), l = unname(F[tr$loss_kary])))
  g_pred <- Reduce(`&`, lapply(ps, function(z) fin(z$m) & fin(z$g)))
  l_pred <- Reduce(`&`, lapply(ps, function(z) fin(z$m) & fin(z$l)))
  in_g <- tr$gain_kary %in% domain; in_l <- tr$loss_kary %in% domain
  reason <- rep(NA_character_, nrow(tr))
  set <- function(cond, r) reason[is.na(reason) & cond] <<- r
  set(is.na(im), "major_not_node"); set(!fin(rate[im]), "major_rate_na")
  set(!(in_g & in_l), "nb_not_in_domain"); set(is.na(ig) | is.na(il), "nb_not_node")
  set(!(fin(rate[ig]) & fin(rate[il])), "nb_rate_na"); set(!(g_pred & l_pred), "pred_na")
  dropped <- vapply(KL2D$triple_reasons, function(r) sum(reason %in% r), 0L)
  # lone sides (3.1): K passes rule 1, one neighbour passes rules 2 to 4 for itself and K, the other fails
  k_ok <- !is.na(im) & fin(rate[im])
  g_ok <- k_ok & in_g & !is.na(ig) & fin(rate[ig]) & g_pred
  l_ok <- k_ok & in_l & !is.na(il) & fin(rate[il]) & l_pred
  lone_g <- !is.na(reason) & g_ok & !l_ok; lone_l <- !is.na(reason) & l_ok & !g_ok
  lone <- rbind(
    if (any(lone_g)) data.frame(major = tr$major[lone_g], chrom = tr$chrom[lone_g], side = "gain", kary = tr$gain_kary[lone_g], stringsAsFactors = FALSE),
    if (any(lone_l)) data.frame(major = tr$major[lone_l], chrom = tr$chrom[lone_l], side = "loss", kary = tr$loss_kary[lone_l], stringsAsFactors = FALSE))
  if (!is.null(lone)) { j <- match(lone$kary, lab); i <- match(lone$major, lab); lone$c0 <- c0[j]; lone$c1 <- c1[j]; lone$t <- rate[j] - rate[i] }
  keep <- is.na(reason)
  u <- tr[keep, , drop = FALSE]; Ku <- Kr[keep, , drop = FALSE]
  im <- im[keep]; ig <- ig[keep]; il <- il[keep]
  u$n_major <- rep(nM, nrow(u)); u$major_check <- rep(majors$check, nrow(u))
  u$major_c <- c0[im] + c1[im]
  u$is_ref <- !is.na(ref) & u$major == ref
  u$is_founder <- rowSums(Ku != 2) == 0
  u$major_mult <- mult[im]
  u$x <- Ku[cbind(seq_len(nrow(u)), u$chrom)] - centre[u$chrom]
  u$gain_c0 <- c0[ig]; u$gain_c1 <- c1[ig]; u$loss_c0 <- c0[il]; u$loss_c1 <- c1[il]
  u$gain_obs <- (u$gain_c0 + u$gain_c1) > 0; u$loss_obs <- (u$loss_c0 + u$loss_c1) > 0
  u$gain_I <- l2d_info_index(u$gain_c0, u$gain_c1, dt); u$loss_I <- l2d_info_index(u$loss_c0, u$loss_c1, dt)
  u$gain_info <- u$gain_I > 0; u$loss_info <- u$loss_I > 0
  u$gain_is_major <- u$gain_kary %in% M; u$loss_is_major <- u$loss_kary %in% M
  u$all_base <- (inb[im] & inb[ig] & inb[il]) %in% TRUE
  u$gain_mult <- mult[ig]; u$loss_mult <- mult[il]
  mg <- (!is.na(u$gain_mult) & !is.na(u$major_mult) & u$gain_mult != u$major_mult); ml <- (!is.na(u$loss_mult) & !is.na(u$major_mult) & u$loss_mult != u$major_mult)
  u$marked_side <- ifelse(!mg & !ml, "none", ifelse(mg & ml, "both", ifelse(mg, ifelse(u$gain_obs, "informed", "uninformed"), ifelse(u$loss_obs, "informed", "uninformed"))))
  u$class_p <- l2d_class_of(u$gain_obs, u$loss_obs); u$class_s <- l2d_class_of(u$gain_info, u$loss_info)
  u$t_gain <- rate[ig] - rate[im]; u$t_loss <- rate[il] - rate[im]
  # clean candidates (8.2 (a), (b), (d); the step and level condition (c) needs fitted values): from the domain and the counts only
  total <- sum(cd)
  uniform <- vapply(seq_len(nchr), function(cc) length(unique(KM[, cc])) == 1L, NA)
  cells_differ <- rep(NA_real_, nrow(u))
  for (cc in seq_len(nchr)) {
    s <- which(u$chrom == cc); if (!length(s)) next
    by_cn <- tapply(cd, D[, cc], sum)
    v <- by_cn[as.character(Ku[s, cc])]; v[is.na(v)] <- 0
    cells_differ[s] <- total - as.numeric(v)
  }
  inf_cells <- ifelse(u$class_p == "gain_only", u$gain_c0 + u$gain_c1, u$loss_c0 + u$loss_c1)
  u$clean_pre <- u$class_p %in% c("gain_only", "loss_only") & uniform[u$chrom] & (cells_differ == inf_cells) %in% TRUE & is.finite(u$x) &
    abs(u$x) <= KL2D$clean_x & u$major_check %in% KL2D$clean_check_ok
  list(units = u, n_triples = nrow(tr), dropped = dropped, lone = lone, centre = centre, n_domain_not_node = sum(!(domain %in% lab)), ref = ref)
}

# Route A (3.4): the absolute fitness F_j from F `map$mean`, used only when the three guards hold: (a) the constant KL2D$route_a_confirmed
# (the package code, see the header: FALSE); (b) for every node of the data set that is a domain state, (map step) - (prediction step)
# from the first major is at most KL2D$route_a_tol in size; (c) |log(F_K / (self(K) B))| <= KL2D$route_a_bound at every major.
# `Fv` the prediction (relative, named); `map` data frame k, mean. Returns list(ok, F, why).
l2d_route_a <- function(map, Fv, domain, majors_use, self_of, B, nodes_lab, confirmed = KL2D$route_a_confirmed) {
  if (!isTRUE(confirmed)) return(list(ok = FALSE, F = NULL, why = "guard (a): the map column is not self*exp(mode) in the package code"))
  if (is.null(map) || !is.data.frame(map) || !all(c("k", "mean") %in% names(map))) return(list(ok = FALSE, F = NULL, why = "no map"))
  m <- stats::setNames(as.numeric(map$mean), as.character(map$k))
  dm <- as.character(domain); nd <- dm[dm %in% nodes_lab]
  if (!all(dm %in% names(m))) return(list(ok = FALSE, F = NULL, why = "the map does not cover every domain state"))
  k0 <- majors_use[1L]
  ms <- m[nd] - m[[k0]]; ps <- Fv[nd] - Fv[[k0]]
  if (any(!is.finite(ps)) || any(abs(ms - ps) > KL2D$route_a_tol)) return(list(ok = FALSE, F = NULL, why = "guard (b): the map steps differ from the prediction steps"))
  s <- self_of(majors_use)
  if (any(!is.finite(s) | s <= 0) || any(abs(log(m[majors_use] / (s * B))) > KL2D$route_a_bound)) return(list(ok = FALSE, F = NULL, why = "guard (c): a major's level is off self*B"))
  list(ok = TRUE, F = m[dm], why = "")
}

# The arm part of the units (3.4): fitted steps, self, the kernel term `off`, and what the log birth scale needs.
#   Fv  the arm's prediction (named, NA where not finite); beta_given; B the birth rate; Fabs optional absolute fitness (route A)
# F_K(gamma) = A0 exp(gamma) + fK_rel: route B anchors the first finite domain node a at self(a) B exp(gamma) (A0 = self(a) B, fK_rel = F_K - F_a);
# route A has A0 = 0 and fK_rel = the absolute F_K.
l2d_arm_cols <- function(u, Fv, beta_given, B, domain, nodes_lab, Fabs = NULL) {
  pK <- unname(Fv[u$major])
  out <- data.frame(p_gain = unname(Fv[u$gain_kary]) - pK, p_loss = unname(Fv[u$loss_kary]) - pK, stringsAsFactors = FALSE)
  out$self_major <- l2d_self_labels(u$major, beta_given); out$self_gain <- l2d_self_labels(u$gain_kary, beta_given); out$self_loss <- l2d_self_labels(u$loss_kary, beta_given)
  out$off_gain <- B * (out$self_gain - out$self_major); out$off_loss <- B * (out$self_loss - out$self_major)
  if (!is.null(Fabs)) {
    out$A0 <- 0; out$fK_rel <- unname(Fabs[u$major]); out$abs_route <- "A"
  } else {
    dom <- as.character(domain); a <- dom[dom %in% nodes_lab & is.finite(unname(Fv[dom]))][1L]
    out$A0 <- if (is.na(a)) NA_real_ else l2d_self_labels(a, beta_given) * B
    out$fK_rel <- if (is.na(a)) rep(NA_real_, nrow(u)) else pK - unname(Fv[a])
    out$abs_route <- "B"
  }
  out
}

# Steps on the log birth scale for one value of gamma (3.4): g(N; K) = log(F_N / F_K) - log(self(N) / self(K)), NA where F <= 0 or self <= 0.
l2d_gsteps <- function(U, gamma = 0) {
  FK <- U$A0 * exp(gamma) + U$fK_rel
  one <- function(p, sN) {
    FN <- FK + p
    ok <- is.finite(FK) & is.finite(FN) & FK > 0 & FN > 0 & is.finite(sN) & sN > 0 & is.finite(U$self_major) & U$self_major > 0
    v <- rep(NA_real_, length(FK))
    v[ok] <- log(FN[ok] / FK[ok]) - log(sN[ok] / U$self_major[ok])
    v
  }
  list(g_gain = one(U$p_gain, U$self_gain), g_loss = one(U$p_loss, U$self_loss))
}

# The class of every unit under a status definition. primary: observed (c > 0); secondary: information above zero.
l2d_class <- function(U, status) if (identical(status, "primary")) l2d_class_of(U$gain_obs, U$loss_obs) else l2d_class_of(U$gain_info, U$loss_info)

# Levels of the majors (3.5) for one status. `gg`, `gl`: steps on the log birth scale of the gain and loss sides. N0(K) = the sides of the
# units of class none of K that have no neighbour in M (two sides per unit). A major has a level with at least KL2D$min_side_level sides.
# Returns a data frame with one row per row of U: n_lev, lev_fit, levn_fit, levg_fit, lev_true.
l2d_levels <- function(U, status, gg = U$g_gain, gl = U$g_loss) {
  n <- nrow(U)
  out <- data.frame(n_lev = integer(n), lev_fit = rep(NA_real_, n), levn_fit = rep(NA_real_, n), levg_fit = rep(NA_real_, n), lev_true = rep(NA_real_, n))
  if (!n) return(out)
  cls <- l2d_class(U, status)
  sel <- which(cls == "none" & !U$gain_is_major & !U$loss_is_major)
  ix <- split(sel, U$major[sel])
  for (m in names(ix)) {
    i <- ix[[m]]; rows <- which(U$major == m)
    out$n_lev[rows] <- 2L * length(i)
    if (2L * length(i) < KL2D$min_side_level) next
    out$lev_fit[rows] <- l2d_med(c(U$p_gain[i], U$p_loss[i]))
    out$levn_fit[rows] <- l2d_med(c(U$p_gain[i] - U$off_gain[i], U$p_loss[i] - U$off_loss[i]))
    gv <- c(gg[i], gl[i])
    out$levg_fit[rows] <- if (sum(is.finite(gv)) >= KL2D$min_side_level) l2d_med(gv) else NA_real_
    out$lev_true[rows] <- l2d_med(c(U$t_gain[i], U$t_loss[i]))
  }
  out
}
# The log-scale level alone for a given gamma (used by the check of 8.2 for every gamma of the grid).
l2d_levg <- function(U, gg, gl, status = "primary") {
  out <- rep(NA_real_, nrow(U))
  cls <- l2d_class(U, status)
  sel <- which(cls == "none" & !U$gain_is_major & !U$loss_is_major)
  ix <- split(sel, U$major[sel])
  for (m in names(ix)) {
    i <- ix[[m]]; gv <- c(gg[i], gl[i])
    if (2L * length(i) >= KL2D$min_side_level && sum(is.finite(gv)) >= KL2D$min_side_level) out[U$major == m] <- l2d_med(gv)
  }
  out
}

# Split levels (3.5, primary status): the units of class none of K without a neighbour in M, ordered by chromosome, go alternately to half A
# (ranks 1, 3, 5, ...) and half B (ranks 2, 4, ...); both sides of a unit go to the same half; each half needs at least KL2D$min_half_sides sides.
# Returns a data frame with one row per row of U: lev_half, levA_fit, levB_fit, levA_true, levB_true.
l2d_split_levels <- function(U) {
  n <- nrow(U)
  out <- data.frame(lev_half = rep(NA_character_, n), levA_fit = rep(NA_real_, n), levB_fit = rep(NA_real_, n), levA_true = rep(NA_real_, n), levB_true = rep(NA_real_, n),
                    stringsAsFactors = FALSE)
  if (!n) return(out)
  cls <- l2d_class(U, "primary")
  sel <- which(cls == "none" & !U$gain_is_major & !U$loss_is_major)
  ix <- split(sel, U$major[sel])
  for (m in names(ix)) {
    i <- ix[[m]]; i <- i[order(U$chrom[i])]
    A <- i[seq_along(i) %% 2L == 1L]; Bh <- i[seq_along(i) %% 2L == 0L]          # Version 3: odd ranks to half A, even ranks to half B (seq(2L, length(i), by = 2L) stops for length(i) = 1)
    if (2L * length(A) < KL2D$min_half_sides || 2L * length(Bh) < KL2D$min_half_sides) next
    rows <- which(U$major == m)
    md <- function(j, col_g, col_l) l2d_med(c(U[[col_g]][j], U[[col_l]][j]))
    out$levA_fit[rows] <- md(A, "p_gain", "p_loss"); out$levB_fit[rows] <- md(Bh, "p_gain", "p_loss")
    out$levA_true[rows] <- md(A, "t_gain", "t_loss"); out$levB_true[rows] <- md(Bh, "t_gain", "t_loss")
    out$lev_half[A] <- "A"; out$lev_half[Bh] <- "B"
  }
  out
}

# The kappa values of 1.7 for a one-sided unit: offset x, informed side d (+1 gain, -1 loss), scales sb, sq, se (se may be NA: kappa3 NA).
# Hulls over x - delta, x, x + delta; kappa0_hi the scale-free upper end (largest of 0, r(x - delta), r(x), r(x + delta)).
l2d_kappa <- function(x, d, sb, sq, se, delta = KL2D$delta) {
  k2 <- function(xx) ((1 - 4 * xx^2) * sq^2 - sb^2) / (sb^2 + (1 + 2 * d * xx)^2 * sq^2)
  k3 <- function(xx) ((1 - 4 * xx^2) * sq^2 - sb^2) / (sb^2 + (1 + 2 * d * xx)^2 * sq^2 + se^2)
  r <- function(xx) (1 - 2 * d * xx) / (1 + 2 * d * xx)
  xs <- list(x - delta, x, x + delta)
  hull <- function(f) { m <- do.call(cbind, lapply(xs, f)); list(lo = apply(m, 1L, min), hi = apply(m, 1L, max)) }
  h2 <- hull(k2); h3 <- hull(k3)
  list(kappa2 = k2(x), kappa2_lo = h2$lo, kappa2_hi = h2$hi, kappa3 = k3(x), kappa3_lo = h3$lo, kappa3_hi = h3$hi,
       kappa0_hi = pmax(0, r(xs[[1L]]), r(xs[[2L]]), r(xs[[3L]])))
}

# ---- C. Views and measure terms (4) ------------------------------------------------------------------------------------------------

# Everything a status definition changes, derived from the stored columns of the units table (the same function makes the primary
# columns of l2d_units.tsv and the secondary ones that are not stored). U must hold: gain_obs, loss_obs, gain_info, loss_info,
# p_gain, p_loss, off_gain, off_loss, g_gain, g_loss, t_gain, t_loss, gain_is_major, loss_is_major, the levels of the status
# (lev_fit_p ... lev_true_p, or the _s columns), levA_fit ... (primary only), theta, is_founder, gain_mult, loss_mult, major_mult.
l2d_view <- function(U, status = "primary") {
  sfx <- if (identical(status, "primary")) "p" else "s"
  n <- nrow(U)
  cls <- l2d_class(U, status)
  gn <- cls == "gain_only"; os <- cls %in% c("gain_only", "loss_only")
  pick <- function(a, b) ifelse(os, ifelse(gn, a, b), NA_real_)
  V <- data.frame(cls = cls, onesided = os, inf_side = ifelse(gn, "gain", ifelse(cls == "loss_only", "loss", NA_character_)), stringsAsFactors = FALSE)
  V$p_inf <- pick(U$p_gain, U$p_loss); V$p_unf <- pick(U$p_loss, U$p_gain)
  V$off_inf <- pick(U$off_gain, U$off_loss); V$off_unf <- pick(U$off_loss, U$off_gain)
  V$t_inf <- pick(U$t_gain, U$t_loss); V$t_unf <- pick(U$t_loss, U$t_gain)
  V$g_inf <- pick(U$g_gain, U$g_loss); V$g_unf <- pick(U$g_loss, U$g_gain)
  V$inf_is_major <- ifelse(os, ifelse(gn, U$gain_is_major, U$loss_is_major), NA)
  V$n_lev <- U[[paste0("n_lev_", sfx)]]; V$lev_fit <- U[[paste0("lev_fit_", sfx)]]; V$levn_fit <- U[[paste0("levn_fit_", sfx)]]
  V$levg_fit <- U[[paste0("levg_fit_", sfx)]]; V$lev_true <- U[[paste0("lev_true_", sfx)]]
  prim <- identical(status, "primary")
  for (k in c("levA_fit", "levB_fit", "levA_true", "levB_true")) V[[k]] <- if (prim) U[[k]] else rep(NA_real_, n)
  V$p_gain <- U$p_gain; V$p_loss <- U$p_loss; V$t_gain <- U$t_gain; V$t_loss <- U$t_loss
  V$gain_is_major <- U$gain_is_major; V$loss_is_major <- U$loss_is_major
  V$I_fit <- V$p_inf - V$lev_fit; V$U_fit <- V$p_unf - V$lev_fit
  V$In_fit <- (V$p_inf - V$off_inf) - V$levn_fit; V$Un_fit <- (V$p_unf - V$off_unf) - V$levn_fit
  V$Ig_fit <- V$g_inf - V$levg_fit; V$Ug_fit <- V$g_unf - V$levg_fit
  V$I_true <- V$t_inf - V$lev_true; V$U_true <- V$t_unf - V$lev_true
  V$in_m4 <- os & is.finite(V$lev_fit) & is.finite(V$p_inf) & is.finite(V$p_unf)
  V$in_m2 <- V$in_m4 & !(V$inf_is_major %in% TRUE)
  m <- V$in_m4
  V$err_A0 <- ifelse(m, V$p_unf - V$t_unf, NA_real_); V$err_A1 <- ifelse(m, V$lev_fit - V$t_unf, NA_real_)
  V$err_A1s <- ifelse(m, V$levn_fit + V$off_unf - V$t_unf, NA_real_)
  V$err_A0n <- ifelse(m, (V$p_unf - V$off_unf) - V$t_unf, NA_real_); V$err_A1n <- ifelse(m, V$levn_fit - V$t_unf, NA_real_)
  th <- U$theta
  for (k in c("A0", "A1", "A0n", "A1n")) {
    e <- V[[paste0("err_", k)]]
    V[[paste0("low_", k)]] <- ifelse(is.finite(e), e <= -th, NA); V[[paste0("high_", k)]] <- ifelse(is.finite(e), e >= th, NA)
  }
  V$inf_large <- ifelse(os & is.finite(V$t_inf), ifelse(V$t_inf >= th, "up", ifelse(V$t_inf <= -th, "down", "small")), NA_character_)
  # M6 (4.6): a unit at the founder K0 (every copy number 2) with exactly one marked side whose multiplier is the larger one is an event unit
  gi <- if (prim) U$gain_obs else U$gain_info; li <- if (prim) U$loss_obs else U$loss_info
  mg <- !is.na(U$gain_mult) & !is.na(U$major_mult) & U$gain_mult != U$major_mult; ml <- !is.na(U$loss_mult) & !is.na(U$major_mult) & U$loss_mult != U$major_mult
  ev_g <- U$is_founder & mg & !ml & U$gain_mult > U$major_mult; ev_l <- U$is_founder & ml & !mg & U$loss_mult > U$major_mult
  ev <- ev_g | ev_l
  fav_inf <- ifelse(ev_g, gi, li); oth_inf <- ifelse(ev_g, li, gi)
  V$m6_case <- ifelse(!ev, NA_character_, ifelse(fav_inf & !oth_inf, "a", ifelse(!fav_inf & oth_inf, "b", ifelse(fav_inf & oth_inf, "both", "none"))))
  V$both_marked <- U$is_founder & mg & ml
  V$marked_lower <- U$is_founder & (mg != ml) & !ev
  V
}

# The terms of every measure of 4.1 to 4.5 (and of 4.2 to 4.3 per data set): list of list(e = eligible, a, b) with value sum(a) / sum(b),
# and the M4 forms list(e, e0sq, e1sq, d2, cr).
l2d_terms <- function(V) {
  n <- nrow(V)
  mk <- function(e, a, b = rep(1, n)) { e <- (e %in% TRUE) & is.finite(a) & is.finite(b); list(e = e, a = ifelse(e, a, 0), b = ifelse(e, b, 0)) }
  spl <- function(lA, lB) is.finite(lA) & is.finite(lB)
  both <- V$cls == "both"; nomaj <- !V$gain_is_major & !V$loss_is_major
  T <- list()
  T$share_one_sided <- mk(V$cls != "none", as.numeric(V$onesided))
  T$share_gain <- mk(V$onesided, as.numeric(V$inf_side %in% "gain"))
  T$share_one_sided_lev <- mk(V$cls != "none" & is.finite(V$lev_fit), as.numeric(V$onesided))
  T$m2_slope <- mk(V$in_m2, V$U_fit * V$I_fit, V$I_fit^2)
  T$m2_net <- mk(V$in_m2, V$Un_fit * V$In_fit, V$In_fit^2)
  T$m2_g <- mk(V$in_m2, V$Ug_fit * V$Ig_fit, V$Ig_fit^2)
  T$m2_split <- mk(V$in_m2 & spl(V$levA_fit, V$levB_fit), (V$p_unf - V$levB_fit) * (V$p_inf - V$levA_fit), (V$p_inf - V$levA_fit) * (V$p_inf - V$levB_fit))
  T$m2_both <- mk(both & is.finite(V$lev_fit) & nomaj, (V$p_gain - V$lev_fit) * (V$p_loss - V$lev_fit), (V$p_loss - V$lev_fit)^2)
  T$m3_slope <- mk(V$in_m2 & is.finite(V$lev_true), V$U_true * V$I_true, V$I_true^2)
  T$m3_split <- mk(V$in_m2 & spl(V$levA_true, V$levB_true), (V$t_unf - V$levB_true) * (V$t_inf - V$levA_true), (V$t_inf - V$levA_true) * (V$t_inf - V$levB_true))
  T$m3_both <- mk(both & is.finite(V$lev_true), (V$t_gain - V$lev_true) * (V$t_loss - V$lev_true), (V$t_loss - V$lev_true)^2)
  T$m3_both_nomaj <- mk(both & is.finite(V$lev_true) & nomaj, (V$t_gain - V$lev_true) * (V$t_loss - V$lev_true), (V$t_loss - V$lev_true)^2)
  T$m3_both_split <- mk(both & spl(V$levA_true, V$levB_true), (V$t_gain - V$levB_true) * (V$t_loss - V$levA_true), (V$t_loss - V$levA_true) * (V$t_loss - V$levB_true))
  for (f in c("raw", "s", "n")) {
    e0 <- switch(f, raw = V$err_A0, s = V$err_A0, n = V$err_A0n); e1 <- switch(f, raw = V$err_A1, s = V$err_A1s, n = V$err_A1n)
    e <- V$in_m4 & is.finite(e0) & is.finite(e1)
    T[[paste0("m4_", f)]] <- list(e = e, e0sq = ifelse(e, e0^2, 0), e1sq = ifelse(e, e1^2, 0), d2 = ifelse(e, (e0 - e1)^2, 0), cr = ifelse(e, (e0 - e1) * (-e1), 0))
  }
  for (f in c("raw", "n")) for (k in c("A0", "A1")) for (w in c("low", "high")) {
    col <- paste0(w, "_", k, if (f == "n") "n" else "")
    T[[paste0(w, "_", k, "_", f)]] <- mk(V$in_m4 & !is.na(V[[col]]), as.numeric(V[[col]] %in% TRUE))
  }
  T
}
l2d_ratio_measures <- function(T) setdiff(names(T), grep("^m4_", names(T), value = TRUE))
l2d_m4_measures <- function() as.vector(outer(c("A0", "A1", "ratio", "msU", "cross"), c("raw", "s", "n"), paste, sep = "_"))

# A slope over rows: sum(a) / sum(b) over the eligible rows; NA with fewer than `min_n` rows or a denominator that is not positive.
l2d_ratio <- function(a, b, e = rep(TRUE, length(a)), min_n = KL2D$min_units_ds) {
  e <- e & is.finite(a) & is.finite(b)
  if (sum(e) < min_n) return(NA_real_)
  sb <- sum(b[e]); if (!(sb > 0)) NA_real_ else sum(a[e]) / sb
}

# ---- D. Base landscapes, cells and outcome rows (4.0, 5) -----------------------------------------------------------------------------

# Sums over the rows `ix` of one measure, by base landscape. bc, dc: integer codes of base and data set (full length); nb: number of bases.
# Returns NULL or list(base = codes, n = rows per base, nds = data sets per base, S = matrix of sums by base, columns as `vals`).
l2d_agg <- function(ix, e, vals, bc, dc, nb) {
  k <- ix[e[ix]]
  if (!length(k)) return(NULL)
  b <- bc[k]
  M <- do.call(cbind, lapply(vals, function(v) v[k])); colnames(M) <- names(vals)
  S <- rowsum(M, b, reorder = FALSE)
  n <- as.vector(rowsum(rep(1, length(k)), b, reorder = FALSE))
  key <- as.numeric(b) * (max(dc) + 1) + dc[k]; ud <- !duplicated(key)
  base <- as.integer(rownames(S))
  list(base = base, n = n, nds = tabulate(b[ud], nbins = nb)[base], S = S)
}
# Base values of one measure from the aggregate: a base has a value with at least KL2D$min_units_base rows from at least KL2D$min_ds_base
# data sets and a positive denominator (D1e 5.1). Returns data frame(base, value, n_units, n_datasets) over the bases with a value.
l2d_base_value <- function(ag, measure, T) {
  if (is.null(ag)) return(NULL)
  if (grepl("^(A0|A1|ratio|msU|cross)_(raw|s|n)$", measure)) {
    f <- sub("^.*_", "", measure); w <- sub("_.*$", "", measure)
    S <- ag$S; A1 <- sqrt(S[, "e1sq"] / ag$n)
    v <- switch(w, A0 = sqrt(S[, "e0sq"] / ag$n), A1 = A1, ratio = sqrt(S[, "e0sq"] / ag$n) / A1, msU = S[, "d2"] / ag$n, cross = S[, "cr"] / ag$n)
    ok <- ag$n >= KL2D$min_units_base & ag$nds >= KL2D$min_ds_base & A1 > 0
  } else {
    v <- ag$S[, "a"] / ag$S[, "b"]
    ok <- ag$n >= KL2D$min_units_base & ag$nds >= KL2D$min_ds_base & ag$S[, "b"] > 0
  }
  if (!any(ok)) return(NULL)
  data.frame(base = ag$base[ok], value = as.numeric(v[ok]), n_units = as.integer(ag$n[ok]), n_datasets = as.integer(ag$nds[ok]))
}

# The cell statistic: median over the bases with a value and a 95% interval from KL2D$n_boot resamples of whole bases (km_boot_median;
# with exactly five bases the interval is the smallest and the largest base value, 4.0). Fewer than KL2D$min_base_cell bases: no median.
l2d_cell_stat <- function(base_id, value, key) {
  f <- is.finite(value); nb <- sum(f)
  out <- list(n_base = nb, n_base_lt10 = nb >= KL2D$min_base_cell && nb < KL2D$base_lt10, status = if (nb >= KL2D$min_base_cell) "ok" else "insufficient",
              median = NA_real_, lo = NA_real_, hi = NA_real_, key = key, seed = km_seed(key))
  if (nb >= KL2D$min_base_cell) {
    b <- km_boot_median(base_id[f], value[f], key, n_boot = KL2D$n_boot)
    out$median <- b[["median"]]; out$lo <- b[["ci_low"]]; out$hi <- b[["ci_high"]]
    if (nb == KL2D$min_base_cell) { out$lo <- min(value[f]); out$hi <- max(value[f]) }
  }
  out
}

# The outcome row of 5.2 on a cell of the ratio A0 / A1 (tried in the order 4, 1, 2, 3). n_units: one-sided units in the bases that have a value.
l2d_row_rule <- function(median, lo, hi, n_base, n_units) {
  if (!is.finite(n_base) || n_base < KL2D$min_base_cell || !is.finite(n_units) || n_units < KL2D$min_units_row4 || !is.finite(median) || !is.finite(lo) || !is.finite(hi)) return(4L)
  if (median > KL2D$row_hi && lo > 1) return(1L)
  if (median < KL2D$row_lo && hi < 1) return(2L)
  3L
}
l2d_row_text <- c(`1` = "the coupling hurts on these simulations; stage 2 is proposed",
                  `2` = "the coupling carries real information here; uncoupling would cost, and stage 2 would have to weigh that cost",
                  `3` = "no material difference on average", `4` = "too little to tell")

# ---- E. The check of M2 against the value from the scales (8.2; 1.7; D1 to D4, D12; D13 through D1) ---------------------------------------

# U: the units of one data set and arm (primary levels and the columns of l2d_arm_cols / l2d_skeleton); sd: c(dosage, curvature, residual).
# The clean units are those of 8.2 (a), (b), (d) (`clean_pre`) that are one-sided and in M2 and have a step on the log birth scale at both sides and
# a log-scale level (c). Under route B the check is made for each gamma of the grid and passes when it passes for at least one.
l2d_check82 <- function(U, sd, gammas = KL2D$gamma_grid, delta = KL2D$delta, tau = KL2D$tau) {
  empty <- list(verdict = "not_applied:fewer_than_3_clean_units", gamma_pass = NA_real_, m2_g_clean = NA_real_, P2 = NA_real_, P3 = NA_real_, B_lo = NA_real_,
                B_hi = NA_real_, band = NA_character_, attained = NA_real_, n_clean = 0L)
  if (!nrow(U)) return(empty)
  if (!(U$major_check[1L] %in% KL2D$clean_check_ok)) { empty$verdict <- "not_applied:major_check"; return(empty) }
  route_a <- identical(U$abs_route[1L], "A")
  if (route_a) gammas <- 0
  V <- l2d_view(U, "primary")
  cand <- which(U$clean_pre & V$in_m2)
  band <- if (all(is.finite(sd[c("dosage", "curvature", "residual")]))) "three" else if (all(is.finite(sd[c("dosage", "curvature")]))) "two" else "free"
  sb <- sd[["dosage"]]; sq <- sd[["curvature"]]; se <- sd[["residual"]]
  one <- function(gam) {
    if (length(cand) < 3L) return(NULL)
    gg <- l2d_gsteps(U, gam); lg <- l2d_levg(U, gg$g_gain, gg$g_loss, "primary")
    gain <- V$inf_side[cand] == "gain"
    gi <- ifelse(gain, gg$g_gain[cand], gg$g_loss[cand]); gu <- ifelse(gain, gg$g_loss[cand], gg$g_gain[cand])
    I <- gi - lg[cand]; Ug <- gu - lg[cand]
    ok <- is.finite(I) & is.finite(Ug)
    if (sum(ok) < 3L) return(NULL)
    I <- I[ok]; Ug <- Ug[ok]; sI <- sum(I^2)
    if (!(sI > 0)) return(NULL)
    i <- cand[ok]; w <- I^2 / sI; x <- U$x[i]; d <- ifelse(gain[ok], 1, -1)
    m2 <- sum(Ug * I) / sI
    if (band == "free") {
      lo <- rep(-1, length(i)); r <- function(xx) (1 - 2 * d * xx) / (1 + 2 * d * xx)
      hi <- pmax(0, r(x - delta), r(x), r(x + delta)); P2 <- NA_real_; P3 <- NA_real_
    } else {
      kp <- l2d_kappa(x, d, sb, sq, if (band == "three") se else 0, delta)
      kk2 <- l2d_kappa(x, d, sb, sq, 0, delta)
      if (band == "three") { lo <- pmin(0, kp$kappa3_lo); hi <- pmax(0, kp$kappa3_hi); P3 <- sum(w * kp$kappa3) } else { lo <- pmin(0, kk2$kappa2_lo); hi <- pmax(0, kk2$kappa2_hi); P3 <- NA_real_ }
      P2 <- sum(w * kk2$kappa2)
    }
    B_lo <- sum(w * lo); B_hi <- sum(w * hi)
    list(gamma = gam, m2 = m2, B_lo = B_lo, B_hi = B_hi, pass = (m2 >= B_lo - tau) && (m2 <= B_hi + tau), n = length(i), P2 = P2, P3 = P3)
  }
  res <- lapply(gammas, one); names(res) <- as.character(gammas)
  okr <- Filter(Negate(is.null), res)
  if (!length(okr)) return(empty)
  passed <- Filter(function(r) r$pass, okr)
  use <- if (length(passed)) passed[[1L]] else if (!is.null(okr[["0"]])) okr[["0"]] else okr[[1L]]
  div <- if (band == "three") use$P3 else if (band == "two") use$P2 else NA_real_
  att <- if (is.finite(div) && abs(div) >= KL2D$attained_min) use$m2 / div else NA_real_
  list(verdict = if (length(passed)) "pass" else "fail", gamma_pass = if (length(passed) && !route_a) passed[[1L]]$gamma else NA_real_, m2_g_clean = use$m2, P2 = use$P2, P3 = use$P3,
       B_lo = use$B_lo, B_hi = use$B_hi, band = band, attained = att, n_clean = use$n)
}

# ---- F. One data set -----------------------------------------------------------------------------------------------------------------

l2d_perds_cols <- c("n_both", "n_gain_only", "n_loss_only", "n_none", "share_one_sided", "share_one_sided_lev", "n_m2", "m2_slope", "m2_net", "m2_g", "m2_split", "m2_both",
                    "m3_slope", "m3_split", "m3_both", "m3_both_nomaj", "m3_both_split", "rho_F2", "P2_all", "P3_all", "n_clean", "m2_g_clean", "P2", "P3", "B_lo", "B_hi",
                    "band", "gamma_pass", "attained", "scale_check")

# One row of l2d_perds.tsv: a data set, an arm and a status. V = l2d_view(U, status); chk = l2d_check82() (primary only).
l2d_perds_row <- function(U, V, status, sd, chk) {
  T <- l2d_terms(V)
  rt <- function(m) { t <- T[[m]]; l2d_ratio(t$a, t$b, t$e) }
  cnt <- function(k) sum(V$cls == k)
  nO <- sum(V$onesided); nB <- cnt("both"); nT <- nO + nB
  out <- list(n_both = nB, n_gain_only = cnt("gain_only"), n_loss_only = cnt("loss_only"), n_none = cnt("none"),
              share_one_sided = if (nT > 0) nO / nT else NA_real_,
              share_one_sided_lev = { e <- V$cls != "none" & is.finite(V$lev_fit); if (any(e)) sum(V$onesided[e]) / sum(e) else NA_real_ },
              n_m2 = sum(V$in_m2))
  for (m in c("m2_slope", "m2_net", "m2_g", "m2_split", "m2_both", "m3_slope", "m3_split", "m3_both", "m3_both_nomaj", "m3_both_split")) out[[m]] <- rt(m)
  prim <- identical(status, "primary")
  rho <- if (prim && all(is.finite(sd[c("dosage", "curvature")]))) (sd[["curvature"]]^2 - sd[["dosage"]]^2) / (sd[["curvature"]]^2 + sd[["dosage"]]^2) else NA_real_
  p2 <- NA_real_; p3 <- NA_real_
  if (prim && all(is.finite(sd[c("dosage", "curvature")]))) {
    e <- V$in_m2 & is.finite(V$Ig_fit) & is.finite(V$Ug_fit)
    if (sum(e) >= 1L && sum(V$Ig_fit[e]^2) > 0) {
      w <- V$Ig_fit[e]^2 / sum(V$Ig_fit[e]^2); d <- ifelse(V$inf_side[e] == "gain", 1, -1)
      p2 <- sum(w * l2d_kappa(U$x[e], d, sd[["dosage"]], sd[["curvature"]], 0)$kappa2)
      if (is.finite(sd[["residual"]])) p3 <- sum(w * l2d_kappa(U$x[e], d, sd[["dosage"]], sd[["curvature"]], sd[["residual"]])$kappa3)
    }
  }
  out$rho_F2 <- rho; out$P2_all <- p2; out$P3_all <- p3
  out$n_clean <- if (prim) chk$n_clean else NA_integer_
  out$m2_g_clean <- if (prim) chk$m2_g_clean else NA_real_; out$P2 <- if (prim) chk$P2 else NA_real_; out$P3 <- if (prim) chk$P3 else NA_real_
  out$B_lo <- if (prim) chk$B_lo else NA_real_; out$B_hi <- if (prim) chk$B_hi else NA_real_; out$band <- if (prim) chk$band else NA_character_
  out$gamma_pass <- if (prim) chk$gamma_pass else NA_real_; out$attained <- if (prim) chk$attained else NA_real_
  out$scale_check <- if (prim) chk$verdict else NA_character_
  as.data.frame(out, stringsAsFactors = FALSE)
}

# M7 rows of one data set and arm (4.7): sides with no cell at one of the time points (a superset of both status definitions' candidates), the
# karyotypes that appear later (share at least KL2D$appear_share of the true cells at a horizon of the target record). Returns
# list(rows, n_cand, n_outside_node, n_outside_not_node, n_undetermined).
l2d_later <- function(sk, U, Fv, beta_given, B, target, nodes, domain, theta) {
  none <- list(rows = NULL, n_cand = NA_integer_, n_outside_node = NA_integer_, n_outside_not_node = NA_integer_, n_undetermined = NA_integer_, n_hz_used = NA_integer_, n_hz_dropped = NA_integer_)
  if (is.null(target) || !length(target$horizons)) return(none)
  u <- sk$units
  cu <- rbind(
    if (nrow(u)) data.frame(kary = c(u$gain_kary, u$loss_kary), major = rep(u$major, 2L), chrom = rep(u$chrom, 2L), side = rep(c("gain", "loss"), each = nrow(u)),
                            c0 = c(u$gain_c0, u$loss_c0), c1 = c(u$gain_c1, u$loss_c1), class = rep(u$class_p, 2L), class_sec = rep(u$class_s, 2L), stringsAsFactors = FALSE),
    if (!is.null(sk$lone) && nrow(sk$lone)) data.frame(kary = sk$lone$kary, major = sk$lone$major, chrom = sk$lone$chrom, side = sk$lone$side, c0 = sk$lone$c0, c1 = sk$lone$c1,
                                                        class = "not_unit", class_sec = "not_unit", stringsAsFactors = FALSE))
  if (is.null(cu)) return(none)
  cu <- cu[cu$c0 * cu$c1 == 0, , drop = FALSE]
  lab <- as.character(nodes$karyotype); mc <- nodes$count_t0 + nodes$count_t1
  if (nrow(cu)) {
    cu$major_c <- mc[match(cu$major, lab)]
    cu <- cu[order(-cu$major_c, match(cu$major, domain), method = "radix"), , drop = FALSE]
    cu <- cu[!duplicated(cu$kary), , drop = FALSE]
  }
  hz_all <- target$horizons
  scored <- vapply(hz_all, function(h) !identical(h$scored_forecast, FALSE), NA)           # Version 2 (audit finding 3): only horizons whose truth is valid for scoring (E1 10.1, DESIGN 11)
  hz <- hz_all[scored]; n_hz_dropped <- sum(!scored)
  none$n_hz_used <- length(hz); none$n_hz_dropped <- n_hz_dropped
  if (!length(hz)) return(none)
  U_lab <- as.character(target$U)
  share_of <- function(k) vapply(hz, function(h) { tc <- h$truth_cells; v <- h$truth_on_U[k]; if (!is.finite(tc) || tc <= 0) NA_real_ else if (is.na(v)) 0 else as.numeric(v) / tc }, 0)
  out_share <- vapply(hz, function(h) if (is.finite(h$truth_cells) && h$truth_cells > 0) h$truth_out_cells / h$truth_cells else NA_real_, 0)
  n_und <- 0L; rows <- NULL
  if (nrow(cu)) {
    in_u <- cu$kary %in% U_lab
    sh <- t(vapply(cu$kary, share_of, numeric(length(hz))))
    if (length(hz) == 1L) sh <- matrix(sh, ncol = 1L)
    ms <- apply(sh, 1L, function(v) if (all(is.na(v))) NA_real_ else max(v, na.rm = TRUE))
    hh <- apply(sh, 1L, function(v) if (all(is.na(v))) NA_character_ else names(hz)[which.max(replace(v, is.na(v), -Inf))])
    und <- !in_u & any(out_share >= KL2D$appear_share, na.rm = TRUE)          # outside U the labels are not in the record: the share cannot be read
    n_und <- sum(und)
    ap <- in_u & is.finite(ms) & ms >= KL2D$appear_share
    if (any(ap)) {
      a <- cu[ap, , drop = FALSE]; a$max_share <- ms[ap]; a$horizon <- hh[ap]
      im <- match(a$major, lab); ik <- match(a$kary, lab)
      rate <- nodes$rate
      a$t_step <- rate[ik] - rate[im]
      a$p_step <- unname(Fv[a$kary]) - unname(Fv[a$major])
      a$off <- B * (l2d_self_labels(a$kary, beta_given) - l2d_self_labels(a$major, beta_given))
      lm <- match(a$major, U$major)
      a$lev_fit <- if (nrow(U)) U$lev_fit_p[lm] else NA_real_; a$levn_fit <- if (nrow(U)) U$levn_fit_p[lm] else NA_real_
      a$theta <- theta
      a$lev_fit_s <- if (nrow(U)) U$lev_fit_s[lm] else NA_real_; a$levn_fit_s <- if (nrow(U)) U$levn_fit_s[lm] else NA_real_
      a$low_A0 <- (a$p_step - a$t_step) <= -theta; a$low_A1 <- ifelse(is.finite(a$lev_fit), (a$lev_fit - a$t_step) <= -theta, NA)
      a$low_A0n <- ((a$p_step - a$off) - a$t_step) <= -theta; a$low_A1n <- ifelse(is.finite(a$levn_fit), (a$levn_fit - a$t_step) <= -theta, NA)
      # Version 2 (audit finding 4): the secondary status has its own level (3.5), so its A1 flags come from the secondary level
      a$low_A1_s <- ifelse(is.finite(a$lev_fit_s), (a$lev_fit_s - a$t_step) <= -theta, NA); a$low_A1n_s <- ifelse(is.finite(a$levn_fit_s), (a$levn_fit_s - a$t_step) <= -theta, NA)
      names(a)[names(a) == "kary"] <- "karyotype"
      rows <- a[, c("karyotype", "major", "chrom", "side", "c0", "c1", "class", "class_sec", "p_step", "off", "lev_fit", "levn_fit", "t_step", "theta", "max_share", "horizon",
                    "low_A0", "low_A1", "low_A0n", "low_A1n", "lev_fit_s", "levn_fit_s", "low_A1_s", "low_A1n_s")]
    }
  }
  # karyotypes without cells at the fit that reach the share, in U, and are no candidate side (counted, not valued; D7)
  cand <- if (nrow(cu)) cu$kary else character(0)
  reach <- unique(unlist(lapply(hz, function(h) { v <- h$truth_on_U; tc <- h$truth_cells; if (!length(v) || !is.finite(tc) || tc <= 0) character(0) else names(v)[v / tc >= KL2D$appear_share] })))
  c_at <- stats::setNames(mc, lab)
  no_cells <- reach[!is.finite(unname(c_at[reach])) | unname(c_at[reach]) == 0]
  outside <- setdiff(no_cells, cand)
  list(rows = rows, n_cand = nrow(cu), n_outside_node = sum(outside %in% lab), n_outside_not_node = sum(!(outside %in% lab)), n_undetermined = n_und, n_hz_used = length(hz), n_hz_dropped = n_hz_dropped)
}

# The data set row and the unit, later, perds and edge rows of one data set (sections 3 to 5, 7, 8).
#   row    one row of l2d_plan()$ds           truth   the truth object's `truth` (or NULL)         truth_valid  consequence 3 and 4 joined by the caller
#   fits   list(oracle =, default =) default KARST records (NULL when absent; r1: the same record twice)   plug  list(oracle =, default =) plug-in records or NULL
#   target the target record or NULL          dt      kl1e_dt of the data set's design row
# Returns list(ds, units, later, perds, edges, lone_n); units, later, perds, edges are NULL for a dropped data set.
l2d_dataset <- function(row, truth, fits, plug, target, dt, truth_valid = TRUE) {
  both_arm <- identical(as.character(row$rate_id), "r1")
  arms <- if (both_arm) "both" else c("oracle", "default")
  ds <- data.frame(dataset_id = row$dataset_id, split = row$split, base_id = as.character(row$base_seed), group = row$group, condition_id = row$condition_id,
                   background = row$background, rate_id = row$rate_id, generator = row$generator, dt = dt, kept = FALSE, drop_reason = NA_character_, stringsAsFactors = FALSE)
  fin <- function(reason) { ds$drop_reason <- reason; list(ds = ds, units = NULL, later = NULL, perds = NULL, edges = NULL, lone_n = 0L) }
  if (is.null(truth) || is.null(truth$nodes)) return(fin("truth_error"))
  if (!isTRUE(truth_valid)) return(fin("truth_invalid"))
  fo <- fits$oracle; fd <- fits$default
  if (is.null(fo)) return(fin("fit_missing_oracle"))
  if (is.null(fd)) return(fin("fit_missing_default"))
  if (l2d_rec_status(fo) != "ok") return(fin("fit_error_oracle"))
  if (l2d_rec_status(fd) != "ok") return(fin("fit_error_default"))
  if (!l2d_has_prediction(fo) || !l2d_has_prediction(fd)) return(fin("no_prediction"))
  id <- row$dataset_id
  chk <- function(cond, msg) if (!isTRUE(cond)) l2d_defect(sprintf("%s: %s", id, msg))
  dom <- as.character(unlist(fo$domain)); chk(identical(dom, as.character(unlist(fd$domain))), "the two default records hold different domains (D1e 3.2)")
  chk(length(dom) > 0L, "the default record holds no domain")
  nodes <- truth$nodes
  pl <- list(plug$oracle); if (!is.null(plug$default) && !identical(plug$default, plug$oracle)) pl <- c(pl, list(plug$default))
  plugs <- Filter(function(r) !is.null(r) && l2d_rec_status(r) == "ok", pl)
  for (r in plugs) { d <- as.character(unlist(l2d_get(r, "domain"))); chk(!length(d) || identical(d, dom), "an oracle plug-in record holds a domain that differs from the default records' (D1e 3.2)") }
  od <- lapply(plugs, function(r) l2d_get(l2d_get(l2d_get(r, "extra"), "oracle"), "domain"))
  od <- Filter(Negate(is.null), od)
  n_major <- if (length(od) && length(od[[1L]][["n_major", exact = TRUE]])) as.integer(od[[1L]][["n_major"]]) else NA_integer_
  br <- if (length(od) && length(od[[1L]][["birth_rate", exact = TRUE]])) as.numeric(od[[1L]][["birth_rate"]]) else NA_real_
  B <- KL2D$birth_rate_default
  chk(is.na(br) || abs(br - B) <= 1e-12, sprintf("the birth rate of the oracle plug-in record (%s) differs from the package default %s", format(br), format(B)))
  maj <- l2d_majors(dom, n_major, nodes)
  chk(length(maj$use) > 0L, "no major")
  th <- as.numeric(l2d_get(truth$summary, "theta")); if (!length(th)) th <- NA_real_
  Fv <- list(oracle = l2d_pred_vec(fo), default = l2d_pred_vec(fd))
  sk <- l2d_skeleton(truth, dom, maj, Fv, dt)
  u <- sk$units; lab <- as.character(nodes$karyotype)
  ds$kept <- TRUE
  ds$fit_id_oracle <- fo$fit_id; ds$fit_id_default <- fd$fit_id
  ds$beta_given_oracle <- as.numeric(fo$beta_given); ds$beta_given_default <- as.numeric(fd$beta_given)
  ds$birth_rate <- B; ds$theta <- th; ds$n_major <- length(maj$use); ds$major_check <- maj$check
  ds$n_domain <- length(dom); ds$n_domain_not_node <- sk$n_domain_not_node; ds$n_triples <- sk$n_triples; ds$n_units <- nrow(u)
  ds$n_lone_sides <- if (is.null(sk$lone)) 0L else nrow(sk$lone)
  for (r in KL2D$triple_reasons) ds[[paste0("n_drop_", r)]] <- sk$dropped[[r]]
  chk(ds$n_triples == ds$n_units + sum(sk$dropped), "22 x n_major differs from n_units + the dropped triples")
  recs <- list(oracle = fo, default = fd)
  U_arm <- list(); perds <- list(); later <- list(); edges <- list(); extra <- list()
  for (a in arms) {
    rec <- if (a == "both") fo else recs[[a]]
    beta <- as.numeric(rec$beta_given)
    Fa <- if (a == "both") Fv$oracle else Fv[[a]]
    if (!nrow(u)) { U_arm[[a]] <- NULL; next }
    A <- l2d_arm_cols(u, Fa, beta, B, dom, lab)
    U <- cbind(u, A, stringsAsFactors = FALSE)
    gg <- l2d_gsteps(U, 0); U$g_gain <- gg$g_gain; U$g_loss <- gg$g_loss
    lp <- l2d_levels(U, "primary", gg$g_gain, gg$g_loss); ls <- l2d_levels(U, "secondary", gg$g_gain, gg$g_loss)
    for (k in c("n_lev", "lev_fit", "levn_fit", "levg_fit", "lev_true")) { U[[paste0(k, "_p")]] <- lp[[k]]; U[[paste0(k, "_s")]] <- ls[[k]] }
    U <- cbind(U, l2d_split_levels(U), stringsAsFactors = FALSE)
    U$theta <- th
    scs <- l2d_scale_source(rec, plug[[if (a == "both") "oracle" else a]])
    V <- l2d_view(U, "primary")
    kp <- l2d_kappa(U$x, ifelse(V$inf_side == "gain", 1, -1), scs$sd[["dosage"]], scs$sd[["curvature"]], scs$sd[["residual"]])
    ok <- V$onesided & is.finite(U$x) & is.finite(scs$sd[["dosage"]]) & is.finite(scs$sd[["curvature"]])
    for (k in names(kp)) U[[k]] <- ifelse(ok & (k %in% c("kappa2", "kappa2_lo", "kappa2_hi", "kappa0_hi") | is.finite(scs$sd[["residual"]])), kp[[k]], NA_real_)
    U$sd_dosage <- scs$sd[["dosage"]]; U$sd_curv <- scs$sd[["curvature"]]; U$sd_resid <- scs$sd[["residual"]]; U$scale_src <- scs$src
    ck <- l2d_check82(U, scs$sd)
    U$clean <- U$clean_pre & V$in_m2 & is.finite(V$Ig_fit) & is.finite(V$Ug_fit)
    U$arm <- a; U$fit_id <- rec$fit_id; U$beta_given <- beta; U$birth_rate <- B
    U$dataset_id <- id; U$split <- row$split; U$base_id <- as.character(row$base_seed); U$group <- row$group; U$background <- row$background
    U$rate_id <- row$rate_id; U$generator <- row$generator; U$dt <- dt
    for (k in c("inf_side", "in_m2", "I_fit", "U_fit", "In_fit", "Un_fit", "Ig_fit", "Ug_fit", "err_A0", "err_A1", "err_A1s", "err_A0n", "err_A1n", "low_A0", "high_A0", "low_A1", "high_A1",
                "low_A0n", "high_A0n", "low_A1n", "high_A1n", "inf_large", "m6_case")) U[[k]] <- V[[k]]
    U$I_true <- V$I_true; U$U_true <- V$U_true
    U_arm[[a]] <- U
    for (st in KL2D$statuses) {
      Vs <- if (st == "primary") V else l2d_view(U, st)
      pr <- l2d_perds_row(U, Vs, st, scs$sd, ck)
      perds[[length(perds) + 1L]] <- cbind(data.frame(dataset_id = id, split = row$split, base_id = as.character(row$base_seed), group = row$group, rate_id = row$rate_id, arm = a, status = st, stringsAsFactors = FALSE), pr)
    }
    extra[[a]] <- list(scale_src = scs$src, proxy_differs = scs$proxy_differs, sd = scs$sd, n_clean = sum(U$clean), abs_route = U$abs_route[1L])
    lt <- l2d_later(sk, U, Fa, beta, B, target, nodes, dom, th)
    if (!is.null(lt$rows)) later[[a]] <- cbind(data.frame(dataset_id = id, split = row$split, base_id = as.character(row$base_seed), group = row$group, rate_id = row$rate_id, arm = a, stringsAsFactors = FALSE), lt$rows)
    extra[[a]]$later <- lt
    ib <- truth$nodes$in_benchmark
    eg <- data.frame(dataset_id = id, split = row$split, arm = a, lo = U$major, hi = U$gain_kary, chromosome = U$chrom, base = (ib[match(U$major, lab)] & ib[match(U$gain_kary, lab)]) %in% TRUE,
                     dr = U$t_gain, dp = U$p_gain, stringsAsFactors = FALSE)
    el <- data.frame(dataset_id = id, split = row$split, arm = a, lo = U$loss_kary, hi = U$major, chromosome = U$chrom, base = (ib[match(U$loss_kary, lab)] & ib[match(U$major, lab)]) %in% TRUE,
                     dr = -U$t_loss, dp = -U$p_loss, stringsAsFactors = FALSE)
    edges[[a]] <- rbind(eg, el)
  }
  a1 <- arms[1L]
  for (a in c("oracle", "default")) {
    e <- extra[[if (both_arm) "both" else a]]
    ds[[paste0("scale_src_", a)]] <- if (is.null(e)) NA_character_ else e$scale_src
    ds[[paste0("proxy_differs_", a)]] <- if (is.null(e)) NA else e$proxy_differs
    ds[[paste0("sd_dosage_", a)]] <- if (is.null(e)) NA_real_ else e$sd[["dosage"]]; ds[[paste0("sd_curv_", a)]] <- if (is.null(e)) NA_real_ else e$sd[["curvature"]]
    ds[[paste0("sd_resid_", a)]] <- if (is.null(e)) NA_real_ else e$sd[["residual"]]
    ds[[paste0("abs_route_", a)]] <- if (is.null(e)) NA_character_ else e$abs_route
    ds[[paste0("n_clean_", a)]] <- if (is.null(e)) NA_integer_ else e$n_clean
  }
  ds$has_target <- !is.null(target)
  lt1 <- extra[[a1]]$later
  ds$m7_n_cand <- if (is.null(lt1)) NA_integer_ else lt1$n_cand
  ds$m7_outside_node <- if (is.null(lt1)) NA_integer_ else lt1$n_outside_node; ds$m7_outside_not_node <- if (is.null(lt1)) NA_integer_ else lt1$n_outside_not_node
  ds$m7_undetermined <- if (is.null(lt1)) NA_integer_ else lt1$n_undetermined
  ds$m7_horizons_used <- if (is.null(lt1)) NA_integer_ else lt1$n_hz_used; ds$m7_horizons_dropped <- if (is.null(lt1)) NA_integer_ else lt1$n_hz_dropped
  # M6 status (4.6), chr and ctx only; the order of the tests: no_marked_unit before no_level
  ds$m6_status <- NA_character_; ds$n_m6_units <- NA_integer_; ds$n_both_marked <- NA_integer_; ds$n_marked_lower <- NA_integer_
  if (row$group %in% KL2D$event_groups) {   # L2D-CPL change (G3: cpl-chr counts as chr here)
    k0 <- paste(rep(2, ncol(km_parse_karyotypes(maj$use[1L]))), collapse = ".")
    U1 <- U_arm[[a1]]
    if (!(k0 %in% maj$use)) ds$m6_status <- "founder_not_major"
    else if (is.null(U1)) ds$m6_status <- "no_marked_unit"
    else {
      V1 <- l2d_view(U1, "primary"); ev <- !is.na(V1$m6_case)
      ds$n_both_marked <- sum(V1$both_marked); ds$n_marked_lower <- sum(V1$marked_lower)
      ds$m6_status <- if (!any(ev)) "no_marked_unit" else if (!all(is.finite(V1$lev_fit[ev]))) "no_level" else "ok"
      ds$n_m6_units <- if (ds$m6_status == "ok") sum(ev) else 0L
    }
  }
  list(ds = ds, units = if (length(U_arm)) do.call(rbind, U_arm) else NULL, later = if (length(later)) do.call(rbind, later) else NULL,
       perds = if (length(perds)) do.call(rbind, perds) else NULL, edges = if (length(edges)) do.call(rbind, edges) else NULL, lone_n = ds$n_lone_sides)
}

# The columns of l2d_units.tsv (7.2) in order, from the in-memory unit frame (the secondary columns are not stored).
l2d_units_cols <- c("dataset_id", "split", "base_id", "group", "background", "rate_id", "generator", "arm", "fit_id", "dt", "theta", "beta_given", "birth_rate",
  "major", "chrom", "n_major", "major_check", "major_c", "is_ref", "is_founder", "major_mult", "x", "gain_kary", "loss_kary", "gain_c0", "gain_c1", "loss_c0", "loss_c1",
  "gain_obs", "loss_obs", "gain_info", "loss_info", "gain_I", "loss_I", "gain_is_major", "loss_is_major", "all_base", "gain_mult", "loss_mult", "marked_side", "class_p", "class_s",
  "t_gain", "t_loss", "p_gain", "p_loss", "self_major", "self_gain", "self_loss", "off_gain", "off_loss", "abs_route", "g_gain", "g_loss",
  "n_lev_p", "lev_fit_p", "levn_fit_p", "levg_fit_p", "lev_true_p", "n_lev_s", "lev_fit_s", "levn_fit_s", "levg_fit_s", "lev_true_s",
  "lev_half", "levA_fit", "levB_fit", "levA_true", "levB_true", "scale_src", "sd_dosage", "sd_curv", "sd_resid",
  "kappa2", "kappa2_lo", "kappa2_hi", "kappa3", "kappa3_lo", "kappa3_hi", "kappa0_hi", "inf_side", "in_m2", "clean",
  "I_fit", "U_fit", "In_fit", "Un_fit", "Ig_fit", "Ug_fit", "I_true", "U_true", "err_A0", "err_A1", "err_A1s", "err_A0n", "err_A1n",
  "low_A0", "high_A0", "low_A1", "high_A1", "low_A0n", "high_A0n", "low_A1n", "high_A1n", "inf_large", "m6_case")
# Extra internal columns kept for the arithmetic of the assembly step: they are NOT dropped (A0 and fK_rel rebuild the log scale; clean_pre the check).
l2d_units_extra <- c("A0", "fK_rel", "clean_pre")
l2d_units_table <- function(U) U[, c(l2d_units_cols, l2d_units_extra), drop = FALSE]

# ---- G. The summaries: bases, cells, outcome rows (4.0, 5, 7.3) -------------------------------------------------------------------------

# The strata of 5.3 (one at a time) as columns, from the stored unit columns (primary status). NA = the unit is in no level of that stratum.
l2d_strata_cols <- function(Up) {
  V <- l2d_view(Up, "primary")
  ic <- kl1e_info_class(ifelse(V$inf_side %in% "gain", Up$gain_c0 + Up$gain_c1, Up$loss_c0 + Up$loss_c1))
  data.frame(background = Up$background, rate_id = Up$rate_id, dt = as.character(Up$dt), generator = Up$generator, inf_side = V$inf_side,
             inf_large = V$inf_large, marked_side = Up$marked_side, inf_count = ifelse(V$onesided, ic, NA_character_),
             absx = ifelse(is.finite(Up$x), ifelse(abs(Up$x) < 0.05, "lt0.05", ifelse(abs(Up$x) < 0.25, "0.05-0.25", "ge0.25")), NA_character_),
             n_lev = ifelse(Up$n_lev_p >= 20, "20+", ifelse(Up$n_lev_p >= 10, "10-19", ifelse(Up$n_lev_p >= 5, "5-9", NA_character_))),
             n_major_class = ifelse(Up$n_major == 1L, "one", "multi"), stringsAsFactors = FALSE)
}

# Base values and cell rows of every measure for the rows `ix` (one group set, arm pass, rate set, status, unit set, stratum level).
# Returns list(base, cell, cellmap): `base` columns measure, base_id, value, n_units, n_datasets; `cell` one row per measure with a statistic.
l2d_cell_rows <- function(T, ix, bc, dc, bl, kp, stratum = "all", level = "all", role = "beside") {
  nb <- length(bl)
  ms <- c(l2d_ratio_measures(T), l2d_m4_measures())
  base <- list(); cell <- list()
  ag_of <- function(m) {
    if (grepl("^(A0|A1|ratio|msU|cross)_(raw|s|n)$", m)) { t <- T[[paste0("m4_", sub("^.*_", "", m))]]; l2d_agg(ix, t$e, list(e0sq = t$e0sq, e1sq = t$e1sq, d2 = t$d2, cr = t$cr), bc, dc, nb) }
    else { t <- T[[m]]; l2d_agg(ix, t$e, list(a = t$a, b = t$b), bc, dc, nb) }
  }
  cache <- list()
  for (m in ms) {
    ck <- if (grepl("^(A0|A1|ratio|msU|cross)_(raw|s|n)$", m)) paste0("m4_", sub("^.*_", "", m)) else m
    if (is.null(cache[[ck]])) cache[ck] <- list(ag_of(m))
    bv <- l2d_base_value(cache[[ck]], m, T)
    if (is.null(bv)) next
    bid <- bl[bv$base]
    key <- paste("d1|table|l2d_cpl|s1cell", kp[["group_set"]], kp[["arm"]], kp[["rate_set"]], kp[["status"]], kp[["unit_set"]], m, stratum, level, sep = "|")   # L2D-CPL change (15.7: no key of stage 1)
    cs <- l2d_cell_stat(bid, bv$value, key)
    base[[length(base) + 1L]] <- data.frame(measure = m, base_id = bid, value = bv$value, n_units = bv$n_units, n_datasets = bv$n_datasets, stringsAsFactors = FALSE)
    cell[[length(cell) + 1L]] <- data.frame(measure = m, role = role, n_base = cs$n_base, n_base_lt10 = cs$n_base_lt10, n_units = sum(bv$n_units), n_datasets = sum(bv$n_datasets),
                                           median = cs$median, lo = cs$lo, hi = cs$hi, cell_status = cs$status, key = cs$key, seed = cs$seed, stringsAsFactors = FALSE)
  }
  list(base = if (length(base)) .kl1e_bind_df(base) else NULL, cell = if (length(cell)) .kl1e_bind_df(cell) else NULL)
}

# All base, cell and outcome rows from the units table of the groups (every column of l2d_units_table; the secondary columns are rebuilt).
# strata = FALSE leaves out the stratum rows (tests).
l2d_summarise <- function(U, strata = TRUE, progress = NULL) {
  U$base_id <- as.character(U$base_id)
  base_rows <- list(); cell_rows <- list(); out_rows <- list()
  for (pass in c("oracle", "default", "both")) {
    Up <- U[U$arm == pass, , drop = FALSE]
    if (!nrow(Up)) next
    bl <- sort(unique(Up$base_id), method = "radix"); bc <- match(Up$base_id, bl); dc <- match(Up$dataset_id, unique(Up$dataset_id))
    st <- if (strata) l2d_strata_cols(Up) else NULL
    for (status in KL2D$statuses) {
      V <- l2d_view(Up, status); T <- l2d_terms(V)
      for (rs in names(KL2D$rate_sets)) {
        if (!(pass %in% KL2D$arms_of_set[[rs]])) next
        in_rs <- Up$rate_id %in% KL2D$rate_sets[[rs]]
        for (gs in names(KL2D$group_sets)) {
          in_gs <- in_rs & Up$group %in% KL2D$group_sets[[gs]]
          if (!any(in_gs)) next
          main <- identical(unname(c(gs, pass, rs)), unname(KL2D$main_cell[c("group_set", "arm", "rate_set")]))
          for (us in KL2D$unit_sets) {
            ix <- which(in_gs & (us == "all" | (us == "base" & Up$all_base) | (us == "partner" & !Up$all_base)))
            if (!length(ix)) next
            kp <- c(group_set = gs, arm = pass, rate_set = rs, status = status, unit_set = us)
            res <- l2d_cell_rows(T, ix, bc, dc, bl, kp, "all", "all", if (main && status == "primary" && us == "all") "main" else "beside")
            if (!is.null(res$base)) base_rows[[length(base_rows) + 1L]] <- cbind(data.frame(group_set = gs, arm = pass, rate_set = rs, status = status, unit_set = us, stratum = "all", level = "all", stringsAsFactors = FALSE), res$base)
            if (!is.null(res$cell)) cell_rows[[length(cell_rows) + 1L]] <- cbind(data.frame(group_set = gs, arm = pass, rate_set = rs, status = status, unit_set = us, stratum = "all", level = "all", stringsAsFactors = FALSE), res$cell)
            for (f in c("raw", "s", "n")) {         # an outcome row for every cell, also when no base has a value (row 4)
              r <- if (is.null(res$cell)) NULL else res$cell[res$cell$measure == paste0("ratio_", f), , drop = FALSE]
              has <- !is.null(r) && nrow(r) > 0L
              nb <- if (has) r$n_base else 0L; nu <- if (has) r$n_units else 0L
              md <- if (has) r$median else NA_real_; lo <- if (has) r$lo else NA_real_; hi <- if (has) r$hi else NA_real_
              out_rows[[length(out_rows) + 1L]] <- data.frame(group_set = gs, arm = pass, rate_set = rs, status = status, unit_set = us, form = f, n_base = nb, n_units = nu,
                median = md, lo = lo, hi = hi, row = l2d_row_rule(md, lo, hi, nb, nu),
                role = if (main && status == "primary" && us == "all" && f == "raw") "main" else "beside", stringsAsFactors = FALSE)
            }
          }
          if (strata && status == "primary") for (s in setdiff(KL2D$strata, "all")) {
            lv <- st[[s]]
            for (l in sort(unique(lv[in_gs & !is.na(lv)]), method = "radix")) {
              ix <- which(in_gs & lv %in% l)
              kp <- c(group_set = gs, arm = pass, rate_set = rs, status = status, unit_set = "all")
              res <- l2d_cell_rows(T, ix, bc, dc, bl, kp, s, l, "beside")
              id <- data.frame(group_set = gs, arm = pass, rate_set = rs, status = status, unit_set = "all", stratum = s, level = l, stringsAsFactors = FALSE)
              if (!is.null(res$base)) base_rows[[length(base_rows) + 1L]] <- cbind(id, res$base)
              if (!is.null(res$cell)) cell_rows[[length(cell_rows) + 1L]] <- cbind(id, res$cell)
            }
          }
        }
      }
    }
    if (!is.null(progress)) progress(pass)
  }
  list(base = if (length(base_rows)) .kl1e_bind_df(base_rows) else NULL, cell = if (length(cell_rows)) .kl1e_bind_df(cell_rows) else NULL,
       outcome = if (length(out_rows)) .kl1e_bind_df(out_rows) else NULL)
}

# ---- H. M6 and M7 tables -------------------------------------------------------------------------------------------------------------

# M6 (4.6): the event units at the founder in chr and ctx, by case, predictor (A0, A1) and form (raw, n). Cells: group sets chr and ctx, every
# arm and rate set. lo and hi: the 95% interval of the median over the bases of the per-base RMSE (with at least KL2D$min_base_cell bases that
# hold the case; else NA); `rmse_base_median` is that median. n_base: bases holding the case.
l2d_m6_table <- function(U) {
  U$base_id <- as.character(U$base_id)
  rows <- list()
  for (pass in c("oracle", "default", "both")) {
    Up <- U[U$arm == pass & U$group %in% KL2D$event_groups, , drop = FALSE]   # L2D-CPL change (G3)
    if (!nrow(Up)) next
    for (status in KL2D$statuses) {
      V <- l2d_view(Up, status)
      ev <- !is.na(V$m6_case)
      for (rs in names(KL2D$rate_sets)) {
        if (!(pass %in% KL2D$arms_of_set[[rs]])) next
        for (gs in KL2D$event_groups) {   # L2D-CPL change (G3)
          sel <- ev & Up$rate_id %in% KL2D$rate_sets[[rs]] & Up$group == gs
          if (!any(sel)) next
          for (cs in c("a", "b", "both", "none")) {
            i <- which(sel & V$m6_case == cs)
            if (cs %in% c("both", "none")) {
              rows[[length(rows) + 1L]] <- data.frame(group_set = gs, arm = pass, rate_set = rs, status = status, case = cs, predictor = NA_character_, form = NA_character_, n = length(i),
                n_base = length(unique(Up$base_id[i])), mean_err = NA_real_, median_err = NA_real_, rmse = NA_real_, share_low = NA_real_, share_high = NA_real_, median_ratio = NA_real_,
                rmse_base_median = NA_real_, lo = NA_real_, hi = NA_real_, stringsAsFactors = FALSE)
              next
            }
            i <- i[V$in_m4[i]]
            for (pr in c("A0", "A1")) for (f in c("raw", "n")) {
              e <- V[[paste0("err_", pr, if (f == "n") "n" else "")]][i]; th <- Up$theta[i]
              ok <- is.finite(e); i2 <- i[ok]; e <- e[ok]; th <- th[ok]
              pb <- if (length(i2)) tapply(e^2, Up$base_id[i2], function(v) sqrt(mean(v))) else numeric(0)
              cst <- if (length(pb) >= KL2D$min_base_cell) l2d_cell_stat(names(pb), as.numeric(pb), paste("d1|table|l2d_cpl|m6", gs, pass, rs, status, cs, pr, f, sep = "|")) else NULL   # L2D-CPL change (15.7: no key of stage 1)
              rows[[length(rows) + 1L]] <- data.frame(group_set = gs, arm = pass, rate_set = rs, status = status, case = cs, predictor = pr, form = f, n = length(e),
                n_base = length(pb), mean_err = if (length(e)) mean(e) else NA_real_, median_err = if (length(e)) stats::median(e) else NA_real_,
                rmse = if (length(e)) sqrt(mean(e^2)) else NA_real_, share_low = if (length(e)) mean(e <= -th) else NA_real_, share_high = if (length(e)) mean(e >= th) else NA_real_,
                median_ratio = if (pr == "A0" && f == "raw") l2d_med(V$U_fit[i2] / V$I_fit[i2]) else NA_real_,
                rmse_base_median = if (length(pb)) stats::median(pb) else NA_real_, lo = if (is.null(cst)) NA_real_ else cst$lo, hi = if (is.null(cst)) NA_real_ else cst$hi, stringsAsFactors = FALSE)
            }
          }
        }
      }
    }
  }
  if (length(rows)) .kl1e_bind_df(rows) else NULL
}

# M7 (4.7): per group set, arm, rate set and class: the karyotypes that appear later and the shares wrongly low under A0 and A1 (raw and net form).
# `status`: primary (the unit's class_p) or secondary (class_sec, over the same rows). DS: the data sets table (for the outside counts).
l2d_m7_table <- function(L, DS) {
  rows <- list()
  if (is.null(L) || !nrow(L)) return(NULL)
  for (pass in c("oracle", "default", "both")) {
    Lp <- L[L$arm == pass, , drop = FALSE]
    if (!nrow(Lp)) next
    for (rs in names(KL2D$rate_sets)) {
      if (!(pass %in% KL2D$arms_of_set[[rs]])) next
      for (gs in names(KL2D$group_sets)) {
        sel <- Lp$rate_id %in% KL2D$rate_sets[[rs]] & Lp$group %in% KL2D$group_sets[[gs]]
        d <- DS[DS$rate_id %in% KL2D$rate_sets[[rs]] & DS$group %in% KL2D$group_sets[[gs]] & DS$kept %in% TRUE, , drop = FALSE]
        for (status in KL2D$statuses) {
          cl <- if (status == "primary") Lp$class else Lp$class_sec
          cand <- if (status == "primary") (Lp$c0 + Lp$c1) == 0 else (Lp$c0 * Lp$c1) == 0       # primary: c = 0; secondary: I(N) = 0 (a cell at one time point only)
          for (k in c("all", "both", "gain_only", "loss_only", "none", "not_unit")) {
            i <- which(sel & cand & (k == "all" | cl == k))
            if (!length(i) && k != "all") next
            sh <- function(col) { if (status == "secondary" && col %in% c("low_A1", "low_A1n")) col <- paste0(col, "_s"); v <- Lp[[col]][i]; v <- v[!is.na(v)]; if (length(v)) mean(v) else NA_real_ }
            rows[[length(rows) + 1L]] <- data.frame(group_set = gs, arm = pass, rate_set = rs, status = status, class = k, n = length(i),
              share_low_A0 = sh("low_A0"), share_low_A1 = sh("low_A1"), share_low_A0n = sh("low_A0n"), share_low_A1n = sh("low_A1n"),
              n_outside_node = sum(d$m7_outside_node, na.rm = TRUE), n_outside_not_node = sum(d$m7_outside_not_node, na.rm = TRUE),
              n_undetermined = sum(d$m7_undetermined, na.rm = TRUE), stringsAsFactors = FALSE)
          }
        }
      }
    }
  }
  if (length(rows)) .kl1e_bind_df(rows) else NULL
}

# l2d_counts.tsv: long format (group, rate_id, arm, item, value). DS: data sets table; U: units (all arms); P: perds.
l2d_counts_table <- function(DS, U = NULL) {
  rows <- list(); add <- function(g, r, a, item, v) rows[[length(rows) + 1L]] <<- data.frame(group = g, rate_id = r, arm = a, item = item, value = as.numeric(v), stringsAsFactors = FALSE)
  for (g in unique(DS$group)) for (r in unique(DS$rate_id[DS$group == g])) {
    d <- DS[DS$group == g & DS$rate_id == r, , drop = FALSE]; k <- d[d$kept %in% TRUE, , drop = FALSE]
    add(g, r, "all", "planned", nrow(d)); add(g, r, "all", "kept", nrow(k))
    for (x in KL2D$drop_reasons) add(g, r, "all", paste0("dropped_", x), sum(d$drop_reason %in% x))
    add(g, r, "all", "units", sum(k$n_units)); add(g, r, "all", "lone_sides", sum(k$n_lone_sides))
    for (x in KL2D$triple_reasons) add(g, r, "all", paste0("triples_", x), sum(k[[paste0("n_drop_", x)]]))
    for (x in c("founder_not_major", "no_marked_unit", "no_level", "ok")) add(g, r, "all", paste0("m6_", x), sum(k$m6_status %in% x))
    add(g, r, "all", "both_marked", sum(k$n_both_marked, na.rm = TRUE)); add(g, r, "all", "marked_lower", sum(k$n_marked_lower, na.rm = TRUE))
    for (x in unique(stats::na.omit(k$major_check))) add(g, r, "all", paste0("major_check_", x), sum(k$major_check %in% x))
    for (a in c("oracle", "default")) {
      for (x in c("default", "proxy", "none")) add(g, r, a, paste0("scale_src_", x), sum(k[[paste0("scale_src_", a)]] %in% x))
      add(g, r, a, "proxy_differs", sum(k[[paste0("proxy_differs_", a)]] %in% TRUE)); add(g, r, a, "no_scales", sum(k[[paste0("scale_src_", a)]] %in% "none"))
      for (x in c("A", "B")) add(g, r, a, paste0("abs_route_", x), sum(k[[paste0("abs_route_", a)]] %in% x))
      add(g, r, a, "clean_units", sum(k[[paste0("n_clean_", a)]], na.rm = TRUE))
    }
    if (!is.null(U) && nrow(U)) {
      u <- U[U$group == g & U$rate_id == r, , drop = FALSE]
      for (a in unique(u$arm)) {
        ua <- u[u$arm == a, , drop = FALSE]
        for (st in KL2D$statuses) { cls <- if (st == "primary") ua$class_p else ua$class_s; for (x in c("both", "gain_only", "loss_only", "none")) add(g, r, a, paste0("units_", st, "_", x), sum(cls == x)) }
        os <- ua$class_p %in% c("gain_only", "loss_only")
        add(g, r, a, "no_level_units", sum(!is.finite(ua$lev_fit_p))); add(g, r, a, "inf_is_major", sum(os & ifelse(ua$class_p == "gain_only", ua$gain_is_major, ua$loss_is_major)))
        add(g, r, a, "no_log_step", sum(os & !(is.finite(ua$g_gain) & is.finite(ua$g_loss))))
      }
    }
  }
  if (length(rows)) .kl1e_bind_df(rows) else NULL
}

# ---- I. Checks of step 1.5 (8.1, 8.3) -----------------------------------------------------------------------------------------------------

# 8.1: the steps of the units against O-L1e's edge tables. E: l2d_edges (dataset_id, arm, lo, hi, dr, dp); EG: l1e_edges (dataset_id, lo, hi, dr);
# EP: l1e_edge_pred (dataset_id, lo, hi, arm, variant, dp). `groups`: group label of each data set (named by dataset_id). Returns a data frame
# (group, arm, n_edges, n_shared_dr, n_bad_dr, n_shared_dp, n_bad_dp, verdict).
l2d_check81 <- function(E, EG, EP, group_of, tol = KL2D$edge_tol) {
  ke <- paste(E$dataset_id, E$lo, E$hi, sep = "\r")
  kg <- paste(EG$dataset_id, EG$lo, EG$hi, sep = "\r"); m <- match(ke, kg)
  sh <- !is.na(m); bad_dr <- rep(FALSE, nrow(E)); bad_dr[sh] <- !((abs(E$dr[sh] - EG$dr[m[sh]]) <= tol) %in% TRUE)        # NA is a failure, not an error
  EPd <- EP[EP$variant == "default", , drop = FALSE]
  kp <- paste(EPd$dataset_id, EPd$lo, EPd$hi, EPd$arm, sep = "\r"); m2 <- match(paste(ke, E$arm, sep = "\r"), kp)
  sp <- !is.na(m2); bad_dp <- rep(FALSE, nrow(E))
  if (any(sp)) {
    a <- E$dp[sp]; b <- EPd$dp[m2[sp]]
    bad_dp[sp] <- !((is.na(a) & is.na(b)) | (is.finite(a) & is.finite(b) & abs(a - b) <= tol))
  }
  g <- unname(group_of[E$dataset_id])
  in_g <- function(gr) names(group_of)[group_of == gr]
  out <- list()
  for (gr in unique(g)) {
    i_g <- g == gr; ns_g <- sum(sh[i_g])
    held <- gr %in% KL2D$driver_groups                                    # O-L1e's tables hold iso, chr and ctx: for them nothing may be skipped
    overlap <- any(unique(EG$dataset_id) %in% in_g(gr))
    for (arm in unique(E$arm[i_g])) {
      i <- i_g & E$arm == arm
      ns <- sum(sh[i]); nb <- sum(bad_dr[i]); np <- sum(sp[i]); nbp <- sum(bad_dp[i])
      ep_g <- any(EPd$dataset_id %in% in_g(gr)); ep_arm <- any(EPd$dataset_id %in% in_g(gr) & EPd$arm == arm)
      ep_rows <- ep_g && (ep_arm || sum(sp[i_g]) == 0L)                  # l1e_edge_pred holds rows of this group and arm, or of the group while no arm shares a step (a label mismatch)
      verdict <- if (!held && !overlap) "not_applied"
                 else if (held && !overlap) "fail:no_data_set_in_common"
                 else if (ns_g == 0L) "fail:no_shared_edge"
                 else if (held && ep_rows && np == 0L) "fail:no_shared_dp_edge"
                 else if (nb + nbp > 0L) "fail" else "pass"
      out[[length(out) + 1L]] <- data.frame(group = gr, arm = arm, n_edges = sum(i), n_shared_dr = ns, n_bad_dr = nb, n_shared_dp = np, n_bad_dp = nbp, verdict = verdict, stringsAsFactors = FALSE)
    }
  }
  do.call(rbind, out)
}

# 8.3: the counts that must hold exactly. DS, U, PD (perds), BASE (the base table rows). Returns a data frame (check, n, n_bad, pass).
l2d_check83 <- function(DS, U, PD, BASE = NULL, tol = KL2D$identity_tol) {
  rows <- list(); add <- function(name, n, bad) rows[[length(rows) + 1L]] <<- data.frame(check = name, n = n, n_bad = bad, pass = bad == 0L, stringsAsFactors = FALSE)
  d <- DS[, c("group", "rate_id", "kept", "drop_reason")]
  g <- split(d, paste(d$group, d$rate_id))
  add("planned = kept + dropped by reason (per group and rate level)", length(g), sum(vapply(g, function(x) sum(x$kept %in% TRUE) + sum(!is.na(x$drop_reason)) != nrow(x), NA)))
  add("at least one record selected (per group and rate level: a data set with a default record in a status other than missing)", length(g),
      sum(vapply(g, function(x) sum(!(x$drop_reason %in% c("truth_error", "truth_invalid", "fit_missing_oracle", "fit_missing_default"))) == 0L, NA)))
  k <- DS[DS$kept %in% TRUE, , drop = FALSE]
  dr <- rowSums(k[, paste0("n_drop_", KL2D$triple_reasons), drop = FALSE])
  add("22 x n_major = n_units + dropped triples (per kept data set)", nrow(k), sum(k$n_triples != k$n_units + dr))
  if (!is.null(PD) && nrow(PD)) add("n_units = n_both + n_gain_only + n_loss_only + n_none (per data set, arm, status)", nrow(PD),
    sum({ nu <- DS$n_units[match(PD$dataset_id, DS$dataset_id)]; nu != PD$n_both + PD$n_gain_only + PD$n_loss_only + PD$n_none }))
  if (!is.null(U) && nrow(U)) {
    # Version 2 (audit finding 1): the two arms are named, never taken from the row order (an r1 data set, arm `both`, can sort first)
    ukey <- function(x) paste(x$dataset_id, x$major, x$chrom, x$class_p, x$class_s, sep = "\r")
    ko <- ukey(U[U$arm == "oracle", , drop = FALSE]); kd <- ukey(U[U$arm == "default", , drop = FALSE]); kb <- ukey(U[U$arm == "both", , drop = FALSE])
    if (length(ko) || length(kd)) add("the unit keys and classes of the arms oracle and default of a data set are identical", length(ko) + length(kd), length(setdiff(ko, kd)) + length(setdiff(kd, ko)))
    if (length(kb)) add("an r1 data set (arm both) holds each unit key once", length(kb), sum(duplicated(kb)))
    V <- l2d_view(U, "primary")
    add("every unit in M2 has a level with n_lev >= 5", sum(V$in_m2), sum(V$in_m2 & !(U$n_lev_p >= KL2D$min_side_level)))
    add("no unit of class none is in M2 to M5", nrow(U), sum(V$cls == "none" & (V$in_m2 | V$in_m4)))
    e <- (U$err_A0 - U$err_A1s) - (U$err_A0n - U$err_A1n); ok <- is.finite(e)
    add("(err_A0 - err_A1s) = (err_A0n - err_A1n) (forms s and n share a0 - a1), per unit", sum(ok), sum(abs(e[ok]) > tol))
  }
  if (!is.null(BASE) && nrow(BASE)) {
    for (f in c("raw", "s", "n")) {
      b <- BASE[BASE$measure %in% paste0(c("A0", "A1", "msU", "cross"), "_", f), , drop = FALSE]
      key <- paste(b$group_set, b$arm, b$rate_set, b$status, b$unit_set, b$stratum, b$level, b$base_id, sep = "\r")
      w <- stats::reshape(data.frame(key = key, measure = sub("_.*$", "", b$measure), value = b$value, stringsAsFactors = FALSE), idvar = "key", timevar = "measure", direction = "wide")
      names(w) <- sub("^value\\.", "", names(w))
      add(sprintf("A0^2 = A1^2 + msU - 2 cross, every base row of M4 (form %s)", f), nrow(w), sum(abs(w$A0^2 - (w$A1^2 + w$msU - 2 * w$cross)) > tol, na.rm = TRUE))
    }
  }
  do.call(rbind, rows)
}

# ---- J. The check-only counts (8.0) ----------------------------------------------------------------------------------------------------------

# Counts of one data set for the items of 8.0 (no fitted step, no level, no truth value beyond what a count needs). Returns a one-row data frame.
# Item 1: scale records; item 2: kept, one major, clean candidates (8.2 (a), (b), (d)) and those whose major has the sides for a level; item 3: units, lone
# sides and triples by reason; item 5: beta_given and the median |off| over unit sides against 0.01 B; item 6: maps that cover the domain; item 8: target.
l2d_checkonly_dataset <- function(row, truth, fits, plug, target, dt, truth_valid = TRUE) {
  both_arm <- identical(as.character(row$rate_id), "r1")
  out <- data.frame(dataset_id = row$dataset_id, split = row$split, group = row$group, rate_id = row$rate_id, kept = FALSE, drop_reason = NA_character_, stringsAsFactors = FALSE)
  fo <- fits$oracle; fd <- fits$default
  reason <- if (is.null(truth) || is.null(truth$nodes)) "truth_error" else if (!isTRUE(truth_valid)) "truth_invalid" else if (is.null(fo)) "fit_missing_oracle" else if (is.null(fd)) "fit_missing_default" else
    if (l2d_rec_status(fo) != "ok") "fit_error_oracle" else if (l2d_rec_status(fd) != "ok") "fit_error_default" else if (!l2d_has_prediction(fo) || !l2d_has_prediction(fd)) "no_prediction" else NA_character_
  if (!is.na(reason)) { out$drop_reason <- reason; return(out) }
  out$kept <- TRUE
  nodes <- truth$nodes; dom <- as.character(unlist(fo$domain))
  pl <- list(plug$oracle); if (!is.null(plug$default) && !identical(plug$default, plug$oracle)) pl <- c(pl, list(plug$default))
  od <- Filter(Negate(is.null), lapply(Filter(function(r) !is.null(r) && l2d_rec_status(r) == "ok", pl), function(r) l2d_get(l2d_get(l2d_get(r, "extra"), "oracle"), "domain")))
  n_major <- if (length(od) && length(od[[1L]][["n_major", exact = TRUE]])) as.integer(od[[1L]][["n_major"]]) else NA_integer_
  maj <- l2d_majors(dom, n_major, nodes)
  Fv <- list(oracle = l2d_pred_vec(fo), default = l2d_pred_vec(fd))
  sk <- l2d_skeleton(truth, dom, maj, Fv, dt)
  u <- sk$units; lab <- as.character(nodes$karyotype)
  out$n_major <- length(maj$use); out$major_check <- maj$check; out$one_major <- length(maj$use) == 1L
  out$n_triples <- sk$n_triples; out$n_units <- nrow(u); out$n_lone_sides <- if (is.null(sk$lone)) 0L else nrow(sk$lone)
  for (r in KL2D$triple_reasons) out[[paste0("n_drop_", r)]] <- sk$dropped[[r]]
  out$n_one_sided <- sum(u$class_p %in% c("gain_only", "loss_only")); out$n_clean_cand <- sum(u$clean_pre)
  nn <- u[u$class_p == "none" & !u$gain_is_major & !u$loss_is_major, , drop = FALSE]
  has_sides <- names(which(table(nn$major) * 2L >= KL2D$min_side_level))
  out$n_clean_cand_level <- sum(u$clean_pre & u$major %in% has_sides)
  for (a in c("oracle", "default")) {
    rec <- if (both_arm) fo else if (a == "oracle") fo else fd
    sc <- l2d_scales_vec(rec); pg <- plug[[a]]
    out[[paste0("has_scales_", a)]] <- all(is.finite(sc[c("dosage", "curvature")]))
    sx <- l2d_scale_source(rec, if (both_arm) plug$oracle else pg)
    out[[paste0("scale_src_", a)]] <- sx$src; out[[paste0("proxy_differs_", a)]] <- sx$proxy_differs
    beta <- as.numeric(rec$beta_given); out[[paste0("beta_given_", a)]] <- beta
    if (nrow(u)) {
      off <- c(abs(l2d_self_labels(u$gain_kary, beta) - l2d_self_labels(u$major, beta)), abs(l2d_self_labels(u$loss_kary, beta) - l2d_self_labels(u$major, beta))) * KL2D$birth_rate_default
      out[[paste0("median_abs_off_", a)]] <- stats::median(off); out[[paste0("share_off_gt_001B_", a)]] <- mean(off > 0.01 * KL2D$birth_rate_default)
    } else { out[[paste0("median_abs_off_", a)]] <- NA_real_; out[[paste0("share_off_gt_001B_", a)]] <- NA_real_ }
    mp <- rec$map
    out[[paste0("map_covers_", a)]] <- is.data.frame(mp) && all(c("k", "mean") %in% names(mp)) && all(dom %in% as.character(mp$k))
  }
  out$has_target <- !is.null(target)
  out
}
