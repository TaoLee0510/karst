# kn_d4b_table_lib.R -- the table part of D4b-tab (step 1.5 of PLAN_Ver6 11.4): the G-B1 cells and verdict of
# design/D1b_OL1B.md (revision 1 with F2 decided, sha256 4fc848b0...) section 4, the O-L1b counterparts of the stage-2 helpers that did not
# know O-L1b (F5 of log/D2b_A.md), the identity check against the O-L1b gate (ruling 1 of log/D2b_A.md, second part), and the
# agreement of the two O-L1b variants of one data set (note 4.2).
#
# Pure functions on objects already in memory: no read, no write (R/kn_d4b_tables.R reads, behind the split guard), except
# kd4b_code_sha256(), which hashes code files of this study (code, not data; as kn_run2_code_hashes does). Calls D1's
# km_pair, km_cell, km_criterion_cell, km_landscape_means, km_judged_rows, km_beside_rows; nothing of D1 is re-implemented.
# Stage-2 functions used as they are: kd4_acts_level, .kd4_not_acting, kd4_stats_row. Needs, sourced by the caller:
# R/kn_measures.R, R/kn_run2_lib.R, R/kn_d4_score_lib.R, R/kn_d4_table_lib.R, R/kn_d4b_score_lib.R.

KD4BT <- list(
  version = "D4b-tab tables Ver2",
  # Which reading of G-B1 decides (note 4.3, F2 of log/D1b_R.md). "A": items 1-3 on the all-pairs cells (PLAN 8.2 as
  # written). "B": items 1-3 AND item3_act ("not evaluable" counts as not passed). Decided by Tao 2026-12-13 21:2x
  # ("采纳建议"; design/D1b_OL1B.md 4fc848b0, log/MAIN.md 21:26): reading B, before step 1.8 and before any O-L1b result.
  # Never changed after a result. Both readings are always written (gb1_cells_A.tsv, gb1_cells_B.tsv, passes_A, passes_B).
  reading = "B",
  level = "L1b",
  groups = c("patchy", "chr", "ctx", "iso"),                             # L1's condition groups (PLAN 8.2; note 2)
  mark_of_group = c(patchy = "none", chr = "chromosome", ctx = "context", iso = "isolated"),
  rate_sets = c("lit1-3", "lit1", "lit2", "lit3", "r1"),                 # lit1-3 decides; the others beside; r1 never pooled
  ratio_max = 1.02,                                                      # item 3: median RMSE_d0 ratio at most 1.02 (PLAN 8.2)
  check_tol = 1e-12,                                                     # note 4.3: 1 - median(g) = median(ratio) to 1e-12
  # note 4.3 and 4.2 (F3): the items, their pairs, values and thresholds
  items = data.frame(
    item = c("item1", "item2", "item3", "item3x", "item1_act", "item2_act", "item3_act"),
    route = c("rlarge", "rlarge", "rmse0", "rmse0", "rlarge", "rlarge", "rmse0"),
    variant_a = c("O-L1b", "O-L1b+B7b", "O-L1b", "O-L1b+B7b", "O-L1b", "O-L1b+B7b", "O-L1b"),
    variant_b = c("default", "B7b", "default", "B7b", "default", "B7b", "default"),
    value = c("r_large_all", "r_large_all", "rmse_d0_ratio", "rmse_d0_ratio", "r_large_all", "r_large_all", "rmse_d0_ratio"),
    kind = c("item1", "item2", "ratio", "ratio", "item1", "item2", "ratio"),
    acting = c(FALSE, FALSE, FALSE, FALSE, TRUE, TRUE, TRUE),
    stringsAsFactors = FALSE),
  # the stage-2 oracle build's code files of the O-L1b plug-in, in the order of its method hash (R/kn_run2_task.R:
  # kn_run2_code_hashes(plugin, KN_RUN2_PLUGINS = "R/kn_d2b_plugins.R"): unique(c(plug-in file, kn_d2b_fit_plugin()$code_files))).
  # The test checks this list against R/kn_d2_fit.R and R/kn_d2b_fit.R.
  method_files = c("R/kn_d2b_plugins.R",
                   "R/kn_d2_plugins.R", "R/kn_d2_lib.R", "R/kn_d2_oracle.R", "R/kn_d2_fit.R", "R/kn_e2_lib.R", "R/kn_e2_fit.R",
                   "R/kn_run2_truth_lib.R", "R/kn_measures.R",
                   "landscape/code/sim/sim_api.R", "landscape/code/sim/landscape/kn_landscape.R", "landscape/code/sim/landscape/landscape.R",
                   "patches/ORDER.tsv", "patches/copied/driver_known.patch", "patches/copied/01_common.patch",
                   "patches/copied/02_B4_initial_centring.patch", "patches/copied/03_B7_initial_prior_override.patch",
                   "patches/d2/04_d2_common.patch", "patches/d2/05_d2_OL1.patch", "patches/d2/06_d2_OL3.patch", "patches/d2/07_d2_OL4.patch",
                   "R/kn_d2b_oracle.R", "R/kn_d2b_fit.R"),
  gate_files = c("R/kn_d2b_oracle.R", "R/kn_d2b_fit.R", "R/kn_d2b_plugins.R", "R/kn_d2b_identity.R")   # KD2B$gate_files
)
KD4BT$items$threshold <- c(km_rules$gain_large, km_rules$gain_cross, KD4BT$ratio_max, KD4BT$ratio_max,
                           km_rules$gain_large, km_rules$gain_cross, KD4BT$ratio_max)

# The ceiling comparisons of O-L1b (shown beside; decide nothing): R-large by edge set, RMSE, Spearman, coverage, ... (all of
# kd4_measures) for REP-2b. Their bootstrap keys are table keys (d1|table|ceiling|...; D1 8); the G-B1 items are in the cells.
kd4b_comparisons <- data.frame(level = "L1b", comparison = c("item1", "item2"), variant_a = c("O-L1b", "O-L1b+B7b"),
                               variant_b = c("default", "B7b"), role = "level", stringsAsFactors = FALSE)

# F5: did the variant's own level option act? kd4_acts_level (stage 2) for its variants; O-L1b and O-L1b+B7b: acts[O-L1b].
kd4b_acts_level <- function(st) {
  out <- kd4_acts_level(st)
  i <- st$variant %in% KD4B$variants
  out[i] <- st$acts_O_L1b[i] %in% TRUE
  out
}

# One statistics row from one D4b score record: the stage-2 row (identity, oracle fields, measures) and the fit fields of the
# G-B1 identity check.
kd4b_stats_row <- function(s) {
  r <- kd4_stats_row(s)
  for (k in KD4B$fit_cols) { v <- s[[k, exact = TRUE]]; r[[k]] <- if (is.null(v) || !length(v)) NA else v[[1L]] }
  r
}

# ---- identity against the O-L1b gate (ruling 1 of log/D2b_A.md, second part) ------------------------------------------

# A gate file (line 1 the verdict, then key=value lines) as list(verdict, kv = named character, dup = keys given twice).
kd4b_parse_gate <- function(lines) {
  kv <- lines[-1L][grepl("=", lines[-1L], fixed = TRUE)]
  keys <- sub("=.*$", "", kv); vals <- sub("^[^=]*=", "", kv)
  list(verdict = if (length(lines)) lines[[1L]] else NA_character_, kv = stats::setNames(vals, keys), dup = unique(keys[duplicated(keys)]))
}
.kd4b_one <- function(g, k) if (sum(names(g$kv) == k) == 1L) unname(g$kv[names(g$kv) == k]) else NA_character_

# sha256 of a code file of this study (code is hashed directly, as kn_run2_code_hashes does; no data file is passed here).
kd4b_code_sha256 <- function(study, f) digest::digest(file = file.path(study, f), algo = "sha256")

# The method hash an O-L1b fit record must carry if it ran with the O-L1b files the gate names: the runner's formula
# (kn_run2_sha_text over the sha256 of KD4BT$method_files), with the gate's sha256 for the O-L1b files and the current sha256
# for the stage-2 files (frozen; the gate's stage-2 identity covers the build).
kd4b_expected_method_hash <- function(d2b, study) {
  h <- vapply(KD4BT$method_files, function(f) {
    k <- paste0(sub("[.]R$", "", basename(f)), "_sha256")
    if (f %in% KD4BT$gate_files) .kd4b_one(d2b, k) else kd4b_code_sha256(study, f)
  }, "")
  if (anyNA(h)) stop("the O-L1b gate does not name the sha256 of ", paste(KD4BT$method_files[is.na(h)], collapse = ", "), call. = FALSE)
  kn_run2_sha_text(h)
}

# The gate files themselves, before any score is read: the O-L1b gate reads PASS and names one value of every key; the
# stage-2 gate it names (stage2_gate_sha256) is the stage-2 gate file given, reads PASS, and names the same oracle build.
# `d2b`, `d2`: kd4b_parse_gate() of the two files; `d2_sha`: sha256 of the stage-2 gate file. Returns the values used.
kd4b_check_gate_files <- function(d2b, d2, d2_sha) {
  if (!identical(d2b$verdict, "PASS")) stop("G-B1 refused: the O-L1b identity gate does not read PASS (", d2b$verdict, "); no pair without a passed identity test (note 5)", call. = FALSE)
  need <- c("oracle_build_sha256", "stage2_gate_sha256", paste0(sub("[.]R$", "", basename(KD4BT$gate_files)), "_sha256"))
  miss <- need[is.na(vapply(need, function(k) .kd4b_one(d2b, k), ""))]
  if (length(miss)) stop("G-B1 refused: the O-L1b identity gate lacks (or repeats) ", paste(miss, collapse = ", "), call. = FALSE)
  if (!identical(d2$verdict, "PASS")) stop("G-B1 refused: the stage-2 identity gate does not read PASS", call. = FALSE)
  if (!identical(.kd4b_one(d2b, "stage2_gate_sha256"), d2_sha)) stop("G-B1 refused: the O-L1b gate was made under another stage-2 gate (stage2_gate_sha256 differs)", call. = FALSE)
  B <- .kd4b_one(d2b, "oracle_build_sha256")
  if (!identical(.kd4b_one(d2, "oracle_build_sha256"), B)) stop("G-B1 refused: the two gates name different oracle builds", call. = FALSE)
  H <- .kd4b_one(d2, "reference_library_hash_e2")
  if (is.na(H)) stop("G-B1 refused: the stage-2 gate names no reference_library_hash_e2", call. = FALSE)
  list(B = B, H = H)
}

# The records against the gates (after the scores are read): every O-L1b, O-L1b+B7b and B7b record names the gate's oracle
# build (extra$build_sha256, its own library hash, its stage-2 gate's oracle build) and the stage-2 reference library; every
# default record's library hash is that reference; every O-L1b record's method hash is the one the gate's O-L1b files give.
# Stops at the first broken rule. Returns counts for checks.txt.
kd4b_check_records <- function(st, gates, method_hash) {
  oracle <- st$variant %in% c(KD4B$variants, "B7b"); ol1b <- st$variant %in% KD4B$variants; def <- st$variant == "default"
  stopf <- function(n, what, i) stop(sprintf("G-B1 refused: %d record(s) %s (first: %s)", n, what, st$fit_id[i][1L]), call. = FALSE)
  b <- oracle & !(st$fit_build_sha256 %in% gates$B); if (any(b)) stopf(sum(b), "whose extra$build_sha256 is not the gate's oracle build", b)
  b <- oracle & !(st$fit_library_hash %in% gates$B); if (any(b)) stopf(sum(b), "whose library hash is not the gate's oracle build", b)
  b <- oracle & !(st$gate_oracle_build_sha256 %in% gates$B); if (any(b)) stopf(sum(b), "that ran under a stage-2 gate of another oracle build", b)
  b <- oracle & !(st$gate_reference_library_hash_e2 %in% gates$H); if (any(b)) stopf(sum(b), "whose stage-2 gate names another reference library", b)
  b <- def & !(st$fit_library_hash %in% gates$H); if (any(b)) stopf(sum(b), "of the default fits whose library hash is not the stage-2 gate's reference_library_hash_e2", b)
  b <- ol1b & !(st$fit_method_hash %in% method_hash); if (any(b)) stopf(sum(b), "of O-L1b whose method hash is not the one of the O-L1b files the gate names", b)
  v <- unique(st$fit_d2b_version[ol1b])
  if (length(v) != 1L || is.na(v)) stop(sprintf("G-B1 refused: the O-L1b records carry %d plug-in versions (%s)", length(v), paste(v, collapse = ", ")), call. = FALSE)
  list(n_oracle = sum(oracle), n_ol1b = sum(ol1b), n_default = sum(def), d2b_version = v)
}

# A4 of log/D4b_A.md: note 4.2 defines acting by extra$oracle$"O-L1b"$acts (l1b_acts); the code reads
# extra$oracle$acts[["O-L1b"]] (acts_O_L1b). On every O-L1b record the two must be the same (both missing on a record without
# the block); a difference is a defect (stop). Returns the number of O-L1b records with the block.
kd4b_check_acts_fields <- function(st) {
  x <- st[st$variant %in% KD4B$variants, , drop = FALSE]
  a <- x$acts_O_L1b; b <- x$l1b_acts
  ok <- (is.na(a) & is.na(b)) | (!is.na(a) & !is.na(b) & a == b)
  if (!all(ok)) stop(sprintf("defect: %d O-L1b record(s) whose oracle$acts[[\"O-L1b\"]] and oracle$\"O-L1b\"$acts differ (first: %s); note 4.2, A4",
                             sum(!ok), x$fit_id[!ok][1L]), call. = FALSE)
  sum(!is.na(b))
}

# Note 4.2: O-L1b and O-L1b+B7b of one data set have the same frame. Where both records hold the O-L1b block, acts, the number
# of states widened and the frame hash must agree; a difference is a defect (stop). Returns the number of data sets compared.
kd4b_check_pair_agreement <- function(st) {
  a <- st[st$variant == "O-L1b" & !is.na(st$acts_O_L1b), , drop = FALSE]
  b <- st[st$variant == "O-L1b+B7b" & !is.na(st$acts_O_L1b), , drop = FALSE]
  m <- match(a$dataset_id, b$dataset_id); k <- which(!is.na(m))
  if (!length(k)) return(0L)
  same <- function(x, y) (is.na(x) & is.na(y)) | (!is.na(x) & !is.na(y) & x == y)
  ok <- same(a$acts_O_L1b[k], b$acts_O_L1b[m[k]]) & same(a$l1b_n_wide[k], b$l1b_n_wide[m[k]]) & same(a$l1b_frame_sha256[k], b$l1b_frame_sha256[m[k]])
  if (!all(ok)) stop(sprintf("defect: %d data set(s) whose O-L1b and O-L1b+B7b records differ in acts, n_wide or the O-L1b frame hash (first: %s); note 4.2",
                             sum(!ok), a$dataset_id[k][!ok][1L]), call. = FALSE)
  length(k)
}

# ---- G-B1 cells and verdict (note 4) ---------------------------------------------------------------------------------

# Item 3's cell (note 4.3): the evaluable pairs of km_pair(..., "rmse_d0", "rmse_gain") (RMSE_d0(b) > 0, both finite), the
# paired value rho = value_a / value_b, km_cell (base-landscape means, median, interval from 10,000 resamples), the counts of
# km_criterion_cell, status "pass" when evaluable (10 base landscapes and 20 data sets) and median <= 1.02. The interval is
# shown and is no condition (V20). Returns list(cell, g_check): g_check = |(1 - median of g over base means) - median rho|.
kd4b_ratio_cell <- function(pairs, key, threshold = KD4BT$ratio_max, rules = km_rules) {
  ev <- pairs[pairs$evaluable, , drop = FALSE]
  cell <- km_cell(ev$base_id, ev$value_a / ev$value_b, key, rules)
  cell$n_pairs_planned <- nrow(pairs)
  cell$n_not_evaluable <- sum(!pairs$evaluable)
  cell$n_error <- sum(pairs$reason %in% c("error_a", "error_b"))
  cell$n_missing <- sum(pairs$reason %in% c("missing_a", "missing_b", "missing_both"))
  enough <- cell$n_base >= rules$min_base_criterion && cell$n_datasets >= rules$min_datasets_criterion
  cell$threshold <- threshold
  cell$needs_interval_above_0 <- FALSE
  cell$status <- if (!enough) "not evaluable" else if (isTRUE(cell$median <= threshold)) "pass" else "fail"
  lm <- km_landscape_means(ev$base_id, ev$paired)
  g_check <- if (nrow(lm) && is.finite(cell$median)) abs((1 - stats::median(lm$value)) - cell$median) else NA_real_
  list(cell = cell, g_check = g_check)
}

# The 72 cells of gb1_cells.tsv (note 4.4). `st`: statistics rows (KARST, truth_valid joined, acts_O_L1b); `planned`:
# kd4_planned of the score table. Rows: patchy x item1-3 at lit1-3 (no O-L1b fit there: counts 0, "not evaluable"); chr, ctx,
# iso x item1, item2, item3, item3x x lit1-3, lit1, lit2, lit3, r1; chr, ctx, iso x item1_act, item2_act, item3_act at lit1-3.
# Rows per rate set as km_level_rule takes them (lit1-3: km_judged_rows, oracle arm or "both"; the others km_beside_rows).
# An acting-only cell keeps the pairs whose variant a has a record with acts TRUE (note 4.2, F3), n_a_not_acting 0.
# `decides`: TRUE for {patchy, chr, ctx, iso} x {item1, item2, item3} at lit1-3, and under reading B also for item3_act.
# Returns the cells with attribute "g_check" (key, difference) for the check beside item 3.
kd4b_gb1_cells <- function(st, planned, reading = KD4BT$reading, rules = km_rules) {
  if (!(reading %in% c("A", "B"))) stop("the reading of G-B1 is A or B", call. = FALSE)
  st$group <- km_group_of(st$condition_id); planned$group <- km_group_of(planned$condition_id)
  if (!("acts_level" %in% names(st))) st$acts_level <- kd4b_acts_level(st)
  bad <- st$variant %in% KD4B$variants & !(st$group %in% KD4B$groups)
  if (any(bad)) stop(sprintf("defect: %d O-L1b record(s) outside chr, ctx, iso (first: %s); O-L1b is not defined there (note 2)", sum(bad), st$fit_id[bad][1L]), call. = FALSE)
  pick <- function(x, set) if (set == "lit1-3") km_judged_rows(x, rules) else km_beside_rows(x, set, rules)
  rows_set <- lapply(stats::setNames(KD4BT$rate_sets, KD4BT$rate_sets), function(s) pick(st, s))
  plan_set <- lapply(stats::setNames(KD4BT$rate_sets, KD4BT$rate_sets), function(s) pick(planned, s))
  out <- list(); gc <- list()
  one <- function(group, it, set) {
    rows <- rows_set[[set]]; prow <- plan_set[[set]]
    rows <- if (group == "patchy") rows[0L, , drop = FALSE] else rows[rows$group %in% group, , drop = FALSE]
    prow <- if (group == "patchy") prow[0L, , drop = FALSE] else prow[prow$group %in% group, , drop = FALSE]
    pl <- prow[prow$variant %in% c(it$variant_a, it$variant_b), c("dataset_id", "base_id"), drop = FALSE]
    pl <- pl[!duplicated(pl$dataset_id), , drop = FALSE]
    rlarge <- it$route == "rlarge"
    pairs <- km_pair(rows, it$variant_a, it$variant_b, if (rlarge) "r_large_all" else "rmse_d0", if (rlarge) "difference" else "rmse_gain", planned = pl)
    if (it$acting) {
      ra <- rows[rows$variant == it$variant_a, , drop = FALSE]
      pairs <- pairs[pairs$dataset_id %in% ra$dataset_id[ra$acts_O_L1b %in% TRUE], , drop = FALSE]
    }
    key <- paste("d1", "level_rule", KD4BT$level, group, it$route, it$item, set, sep = "|")
    if (rlarge) cell <- km_criterion_cell(pairs, it$kind, key, rules) else {
      r <- kd4b_ratio_cell(pairs, key, it$threshold, rules); cell <- r$cell
      gc[[length(gc) + 1L]] <<- data.frame(key = key, g_check = r$g_check, stringsAsFactors = FALSE)
    }
    if (!isTRUE(all.equal(cell$threshold, it$threshold))) stop("threshold of ", it$item, " is not note 4.4's", call. = FALSE)
    decides <- (it$item %in% c("item1", "item2", "item3") && set == "lit1-3") || (reading == "B" && it$item == "item3_act")
    nna <- if (it$acting || !nrow(rows)) 0L else .kd4_not_acting(pairs, rows, it$variant_a)
    out[[length(out) + 1L]] <<- data.frame(level = KD4BT$level, group = group, route = it$route, item = it$item, rate_set = set,
                                           variant_a = it$variant_a, variant_b = it$variant_b, value = it$value,
                                           judged_group = TRUE, decides = decides, cell, n_a_not_acting = nna, stringsAsFactors = FALSE)
  }
  it_of <- function(name) KD4BT$items[KD4BT$items$item == name, , drop = FALSE]
  for (group in KD4BT$groups) {
    if (group == "patchy") { for (i in c("item1", "item2", "item3")) one(group, it_of(i), "lit1-3"); next }
    for (i in c("item1", "item2", "item3", "item3x")) for (s in KD4BT$rate_sets) one(group, it_of(i), s)
    for (i in c("item1_act", "item2_act", "item3_act")) one(group, it_of(i), "lit1-3")
  }
  cells <- do.call(rbind, out); rownames(cells) <- NULL
  if (nrow(cells) != 72L) stop("gb1_cells holds ", nrow(cells), " rows, not 72 (note 4.4)", call. = FALSE)
  want <- c("level", "group", "route", "item", "rate_set", "variant_a", "variant_b", "value", "judged_group", "decides", "key",
            "n_datasets", "n_base", "median", "ci_low", "ci_high", "few", "n_pairs_planned", "n_not_evaluable", "n_error", "n_missing",
            "threshold", "needs_interval_above_0", "status", "n_a_not_acting")
  if (!identical(names(cells), want)) stop("gb1_cells columns are not the 25 of note 4.4", call. = FALSE)
  attr(cells, "g_check") <- if (length(gc)) do.call(rbind, gc) else data.frame(key = character(0), g_check = numeric(0))
  cells
}

# gb1_verdict.tsv (note 4.4): one row per group (patchy, chr, ctx, iso), then group "any". `msh`: kd4_missing_shares (largest
# first) or NULL.
kd4b_gb1_verdict <- function(cells, reading = KD4BT$reading, msh = NULL) {
  if (!(reading %in% c("A", "B"))) stop("the reading of G-B1 is A or B", call. = FALSE)
  c13 <- cells[cells$rate_set == "lit1-3", , drop = FALSE]
  get <- function(g, it, col) { x <- c13[[col]][c13$group == g & c13$item == it]; if (length(x) == 1L) x else NA }
  st_of <- function(g, it) { s <- get(g, it, "status"); if (is.na(s)) "not evaluable" else s }
  mn <- function(v) { v <- v[!is.na(v)]; if (length(v)) min(v) else NA }
  rows <- lapply(KD4BT$groups, function(g) {
    pa <- all(vapply(c("item1", "item2", "item3"), function(i) st_of(g, i) == "pass", NA))
    pb <- pa && st_of(g, "item3_act") == "pass"
    ev1 <- get(g, "item1", "n_pairs_planned") - get(g, "item1", "n_not_evaluable")
    data.frame(rule = "G-B1", level = KD4BT$level, group = g, mark = KD4BT$mark_of_group[[g]],
               item1_status = st_of(g, "item1"), item1_median = get(g, "item1", "median"), item1_ci_low = get(g, "item1", "ci_low"),
               item1_ci_high = get(g, "item1", "ci_high"), item2_status = st_of(g, "item2"), item2_median = get(g, "item2", "median"),
               item3_status = st_of(g, "item3"), item3_median = get(g, "item3", "median"), item3_ci_low = get(g, "item3", "ci_low"),
               item3_ci_high = get(g, "item3", "ci_high"),
               n_base_min = mn(vapply(c("item1", "item2", "item3"), function(i) as.numeric(get(g, i, "n_base")), 0)),
               n_datasets_min = mn(vapply(c("item1", "item2", "item3"), function(i) as.numeric(get(g, i, "n_datasets")), 0)),
               share_not_acting = if (isTRUE(ev1 > 0)) get(g, "item1", "n_a_not_acting") / ev1 else NA_real_,
               item1_act_status = st_of(g, "item1_act"), item1_act_median = get(g, "item1_act", "median"),
               item2_act_status = st_of(g, "item2_act"), item2_act_median = get(g, "item2_act", "median"),
               item3_act_status = st_of(g, "item3_act"), item3_act_median = get(g, "item3_act", "median"),
               item3_act_ci_low = get(g, "item3_act", "ci_low"), item3_act_ci_high = get(g, "item3_act", "ci_high"),
               n_base_act_min = mn(vapply(c("item1_act", "item2_act", "item3_act"), function(i) as.numeric(get(g, i, "n_base")), 0)),
               n_datasets_act_min = mn(vapply(c("item1_act", "item2_act", "item3_act"), function(i) as.numeric(get(g, i, "n_datasets")), 0)),
               passes_A = pa, passes_B = pb, reading = reading, passes = if (reading == "A") pa else pb,
               groups_passed_A = NA_character_, groups_passed_B = NA_character_, n_groups_not_evaluable = NA_integer_,
               largest_missing_share = NA_real_, largest_missing_group = NA_character_, stringsAsFactors = FALSE)
  })
  v <- do.call(rbind, rows)
  dec <- cells[cells$decides, , drop = FALSE]
  n_ne <- length(unique(dec$group[dec$status == "not evaluable"]))
  any_row <- v[1L, , drop = FALSE]
  for (k in names(any_row)) any_row[[k]] <- NA
  any_row$rule <- "G-B1"; any_row$level <- KD4BT$level; any_row$group <- "any"; any_row$mark <- NA_character_
  any_row$passes_A <- any(v$passes_A); any_row$passes_B <- any(v$passes_B); any_row$reading <- reading
  any_row$passes <- if (reading == "A") any_row$passes_A else any_row$passes_B
  any_row$groups_passed_A <- paste(v$group[v$passes_A], collapse = ";")
  any_row$groups_passed_B <- paste(v$group[v$passes_B], collapse = ";")
  any_row$n_groups_not_evaluable <- n_ne
  any_row$largest_missing_share <- if (!is.null(msh) && nrow(msh)) msh$share_missing[1L] else NA_real_
  any_row$largest_missing_group <- if (!is.null(msh) && nrow(msh)) paste(msh$rate_level[1L], msh$arm[1L], msh$variant[1L]) else NA_character_
  out <- rbind(v, any_row); rownames(out) <- NULL
  out
}

# States widened per fit, beside (note 2, D1b ruling 7.2-7.3; REP-2b shows them): per O-L1b variant x group x rate level, the
# records, how many acted, and the widening (n_wide, its share of the domain, observed, marked). Decides nothing.
kd4b_acts_summary <- function(st) {
  x <- st[st$variant %in% KD4B$variants, , drop = FALSE]
  if (!nrow(x)) return(data.frame())
  x$group <- km_group_of(x$condition_id)
  md <- function(v) { v <- v[is.finite(v)]; if (length(v)) stats::median(v) else NA_real_ }
  keys <- unique(x[, c("variant", "group", "rate_level")])
  keys <- keys[order(match(keys$variant, KD4B$variants), match(keys$group, KD4B$groups), match(keys$rate_level, c("lit1", "lit2", "lit3", "r1"))), , drop = FALSE]
  do.call(rbind, lapply(seq_len(nrow(keys)), function(i) {
    r <- x[x$variant == keys$variant[i] & x$group == keys$group[i] & x$rate_level == keys$rate_level[i], , drop = FALSE]
    data.frame(keys[i, , drop = FALSE], n_records = nrow(r), n_ok = sum(r$status %in% "ok"), n_acts_true = sum(r$acts_O_L1b %in% TRUE),
               n_acts_false = sum(r$acts_O_L1b %in% FALSE), n_acts_na = sum(is.na(r$acts_O_L1b)),
               share_acting = if (sum(!is.na(r$acts_O_L1b))) mean(r$acts_O_L1b[!is.na(r$acts_O_L1b)]) else NA_real_,
               median_n_wide = md(r$l1b_n_wide), max_n_wide = if (any(is.finite(r$l1b_n_wide))) max(r$l1b_n_wide, na.rm = TRUE) else NA_real_,
               median_share_wide = md(r$l1b_n_wide / r$n_states), median_n_wide_observed = md(r$l1b_n_wide_observed),
               median_n_marked = md(r$l1b_n_marked), median_n_odd_steps = md(r$l1b_n_odd_steps), n_reference_wide = sum(r$l1b_reference_wide %in% TRUE),
               mark_kinds = paste(sort(unique(stats::na.omit(r$l1b_mark_kind))), collapse = ";"), decides = FALSE, stringsAsFactors = FALSE)
  }))
}

# A3 of log/D4b_A.md (ruling 1 of log/D2b_A.md: note 5.2's check runs before the tables). The free check of
# R/kn_d4b_free_check.R must cover every O-L1b fit of the score table and must not have found a difference, and the fits must
# be the ones it checked. `verdict`: lines of free_check_verdict.txt; `fc`: free_check.tsv; `ol1b`: the O-L1b fit ids of the
# score table; `sha_now`: named vector fit id -> result_sha256 of the fit's completed run record (NA when not completed).
# Passes when line 1 is PASS, or INCOMPLETE with --allow-missing (`allow_missing`) and no mismatch, unknown or different acts and
# no record that is not comparable (the missing fits are final failures, counted by the 5% rule); the check ran over all rows
# (tasks=all) and its rows are exactly the O-L1b fits of the score table; every completed O-L1b fit is in the check as "same" or
# "acting" with the sha256 it has now, and every partner of a "same" row has the sha256 it had. Stops otherwise.
kd4b_check_free_check <- function(verdict, fc, ol1b, sha_now, allow_missing = FALSE) {
  kv <- kd4b_parse_gate(verdict)
  v <- kv$verdict
  zero <- function(k) identical(.kd4b_one(kv, k), "0")
  okv <- identical(v, "PASS") || (identical(v, "INCOMPLETE") && allow_missing && zero("mismatch") && zero("acts_unknown") &&
                                  zero("not_comparable") && zero("acts_differ"))
  if (!okv) stop(sprintf("G-B1 refused: the free check of note 5.2 reads %s%s; the tables need PASS (or INCOMPLETE with --allow-missing and no difference)",
                         v, if (identical(v, "INCOMPLETE") && !allow_missing) " without --allow-missing" else ""), call. = FALSE)
  if (!identical(.kd4b_one(kv, "tasks"), "all")) stop("G-B1 refused: the free check did not run over all rows (tasks=all needed)", call. = FALSE)
  if (anyDuplicated(fc$fit_id) || !setequal(fc$fit_id, ol1b))
    stop(sprintf("G-B1 refused: the free check covers %d fit(s), the score table holds %d O-L1b fits (%d not in the check)",
                 length(unique(fc$fit_id)), length(ol1b), length(setdiff(ol1b, fc$fit_id))), call. = FALSE)
  now <- unname(sha_now[fc$fit_id])
  done <- !is.na(now)
  bad <- done & !(fc$class %in% c("same", "acting") & !is.na(fc$sha256_a) & fc$sha256_a == now)
  if (any(bad)) stop(sprintf("G-B1 refused: %d completed O-L1b fit(s) not checked, or changed since the free check (first: %s); rerun the free check",
                             sum(bad), fc$fit_id[bad][1L]), call. = FALSE)
  s <- fc$class == "same"
  pnow <- unname(sha_now[fc$partner_fit_id[s]])
  badp <- is.na(pnow) | is.na(fc$sha256_b[s]) | fc$sha256_b[s] != pnow
  if (any(badp)) stop(sprintf("G-B1 refused: %d reused fit(s) changed since the free check (first: %s)", sum(badp), fc$partner_fit_id[s][badp][1L]), call. = FALSE)
  list(verdict = v, n = nrow(fc), n_same = sum(s), n_acting = sum(fc$class == "acting"), n_missing = sum(!done))
}
