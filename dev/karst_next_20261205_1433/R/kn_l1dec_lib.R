# kn_l1dec_lib.R -- L1-DEC (briefs/L1_DEC.md): decomposition of O-L1b's distance-0 loss from existing records (no fit).
# Exploratory: it changes no verdict (G-B1 stays FAIL); it names which case the distance-0 loss of O-L1b is.
#
# The quantity. D1's rmse_d0 (design/D1_MEASURES.md 3.5; km_whole_landscape of R/kn_measures.R) is the RMSE over the
# distance-0 benchmark nodes with f > 0 of e_k = pred_rel_k - truth_rel_k, where truth and prediction are each centred by
# the SAME count-weighted reference (km_reference_weights: observed nodes with at least 5 cells over the two time points).
# So rmse_d0 does not change when one constant is added to the whole prediction; but it is not centred over the scored
# distance-0 states: sum_k w_k e_k = 0, while the plain mean of e over the scored states is free. A wrong level of the
# heavily counted states against the others moves the other e_k together; mean(e) measures that. The decomposition is
# therefore not void: rmse_d0^2 = mean(e)^2 + centred^2 exactly.
# Anchoring: when the reference state carries most of the weight, its own e is near 0 by construction, so a wrong level of
# the reference against every other state gives e = c on the others and about 0 on the reference; the centred RMSE then still
# holds c * sqrt(n - 1) / n. So `centred_xref_d0` (the centred RMSE over the distance-0 states other than KARST's reference
# state) is computed too; reading rule Ver2 (2026-12-14, before any run) reads "level shift" on it. The same anchoring acts on
# the not-widened states when a widened state carries weight (audit F2, log/L1_DEC_A.md): an error delta on a widened state of
# weight w moves every other e_k by -w * delta. So `centred_notwide_d0` (the centred RMSE over the not-widened states) is
# computed too; reading rule Ver3 (2026-12-14, before any run) reads "own states" on it.
#
# The per-state errors are built with the same steps as km_whole_landscape (node filter, km_reference_weights, centring,
# missing prediction -> 0); every value is checked against km_whole_landscape's rmse_d0 (exact, tolerance 1e-10) and against
# the stored score record (tolerance 1e-10). Nothing of D1 is re-implemented as a measure: the RMSE that is reported is
# km_whole_landscape's; the decomposition only splits it.
#
# Pure functions on objects already in memory: no read, no write, no guard. Needs, sourced by the caller: R/kn_measures.R
# (km_rules, km_reference_weights, km_whole_landscape, km_group_of, km_pair, km_cell).

KL1D <- list(
  version = "L1-DEC Ver3",
  reading_rule = "reading rule Ver3 (2026-12-14, before any run)",
  groups = c("chr", "ctx", "iso"),
  rates = c("lit1", "lit2", "lit3", "r1"),
  rate_sets = list(`lit1-3` = c("lit1", "lit2", "lit3"), r1 = "r1"),
  tol = 1e-10,                                   # reproduction tolerance (brief, goal 1)
  read_limit = 1.02,                             # the reading rule of the brief (goal 3), item 3's threshold
  # reading rule Ver3 reads centred_xref and centred_notwide; total, centred and notwide are written beside
  ratios = c(total = "rmse_d0", centred = "centred_d0", notwide = "notwide_d0", centred_xref = "centred_xref_d0",
             centred_notwide = "centred_notwide_d0")
)

# Effect size of a driver condition from its id (MD-<bg>-<kind>-x1p3 | x2): "x1.3", "x2", NA otherwise.
kl1d_effect <- function(condition_id) {
  c <- as.character(condition_id)
  out <- rep(NA_character_, length(c))
  out[grepl("-x1p3$", c)] <- "x1.3"
  out[grepl("-x2$", c)] <- "x2"
  out
}

# Per-state errors at distance 0 in the quantity of rmse_d0: list(karyotype, e, w) over the scored distance-0 nodes (benchmark
# nodes with a finite rate), in the order of the node table; w = the scorer's reference weight of each such node.
# Same steps as km_whole_landscape (R/kn_measures.R); `prediction` NULL = no prediction (scores 0 everywhere).
kl1d_errors_d0 <- function(nodes, prediction) {
  nodes <- nodes[nodes$in_benchmark, , drop = FALSE]
  nodes <- nodes[is.finite(nodes$rate), , drop = FALSE]
  if (!nrow(nodes) || !any(nodes$distance == 0L)) return(list(karyotype = character(0), e = numeric(0), w = numeric(0)))
  weights <- km_reference_weights(nodes)
  if (is.null(prediction)) prediction <- data.frame(karyotype = character(0), fitness = numeric(0), sd = numeric(0))
  m <- match(nodes$karyotype, as.character(prediction$karyotype))
  fitness <- as.numeric(prediction$fitness)[m]
  available <- is.finite(fitness)
  reference_ok <- all(available[weights > 0])
  truth_rel <- nodes$rate - sum(weights * nodes$rate)
  if (reference_ok) {
    pred_rel <- fitness - sum((weights * fitness)[weights > 0])
    pred_rel[!available] <- 0
  } else {
    pred_rel <- rep(0, nrow(nodes))
  }
  use <- nodes$distance == 0L
  list(karyotype = as.character(nodes$karyotype[use]), e = (pred_rel - truth_rel)[use], w = weights[use])
}

# The decomposition of one error vector (pure algebra; the test plants values here). `wide`: labels of the states O-L1b
# widened; `reference`: label of KARST's reference state (NA when unknown). RMSE parts need at least km_rules$min_nodes
# states (D1 6), as rmse_d0 itself.
kl1d_decompose <- function(karyotype, e, w, wide, reference, min_nodes = km_rules$min_nodes) {
  n <- length(e)
  nw <- !(karyotype %in% wide)
  ir <- if (length(reference) == 1L && !is.na(reference)) match(reference, karyotype) else NA_integer_
  out <- list(n_d0 = n, n_wide_d0 = sum(!nw), n_notwide_d0 = sum(nw), reference_in_d0 = !is.na(ir),
              w_ref = if (is.na(ir)) NA_real_ else w[ir], rmse_d0 = NA_real_, shift_d0 = NA_real_, centred_d0 = NA_real_,
              notwide_d0 = NA_real_, centred_notwide_d0 = NA_real_, centred_xref_d0 = NA_real_, e_ref = if (is.na(ir)) NA_real_ else e[ir], w_mean_e = if (n) sum(w * e) else NA_real_)
  if (n >= min_nodes) {
    s <- mean(e)
    out$rmse_d0 <- sqrt(mean(e^2))
    out$shift_d0 <- s
    out$centred_d0 <- sqrt(mean((e - s)^2))
  }
  if (sum(nw) >= min_nodes) {
    out$notwide_d0 <- sqrt(mean(e[nw]^2))
    out$centred_notwide_d0 <- sqrt(mean((e[nw] - mean(e[nw]))^2))
  }
  xr <- if (is.na(ir)) rep(TRUE, n) else seq_len(n) != ir
  if (!is.na(ir) && sum(xr) >= min_nodes) out$centred_xref_d0 <- sqrt(mean((e[xr] - mean(e[xr]))^2))
  out
}

# Stops (class kl1d_reproduction) unless two rmse_d0 values agree: both NA, or both finite within `tol`.
kl1d_assert_same <- function(x, y, what, id, tol = KL1D$tol) {
  same <- (is.na(x) && is.na(y)) || (is.finite(x) && is.finite(y) && abs(x - y) <= tol)
  if (!same) {
    stop(structure(class = c("kl1d_reproduction", "error", "condition"),
                   list(message = sprintf("reproduction failed for %s: %s (%s vs %s)", id, what, format(x, digits = 17), format(y, digits = 17)),
                        call = NULL)))
  }
  invisible(TRUE)
}

# The parts of one fit on one data set. `fit`: a fit record (RECORD_SPEC 4); `stored`: rmse_d0 of its score record (NA when the
# score record has no measures). The RMSE is km_whole_landscape's; the split of it is checked against it and against `stored`.
kl1d_fit_parts <- function(truth, fit, stored, wide, reference, id) {
  ok <- identical(fit[["status", exact = TRUE]], "ok") && !is.null(fit[["prediction", exact = TRUE]]) && !is.null(truth)
  if (!ok) {
    kl1d_assert_same(NA_real_, stored, "the fit has no scored prediction but the score record holds rmse_d0", id)
    return(c(kl1d_decompose(character(0), numeric(0), numeric(0), wide, reference), list(rmse_km = NA_real_, scored = FALSE)))
  }
  p <- fit[["prediction", exact = TRUE]]
  wl <- km_whole_landscape(truth$nodes, p)
  rmse_km <- wl$rmse[wl$distance == 0L]
  er <- kl1d_errors_d0(truth$nodes, p)
  d <- kl1d_decompose(er$karyotype, er$e, er$w, wide, reference)
  kl1d_assert_same(d$rmse_d0, rmse_km, "the per-state errors against km_whole_landscape", id)
  kl1d_assert_same(rmse_km, stored, "km_whole_landscape against the stored score", id)
  if (is.finite(d$rmse_d0) && abs(d$rmse_d0^2 - (d$shift_d0^2 + d$centred_d0^2)) > 1e-9 * max(1, d$rmse_d0^2))
    stop(sprintf("the decomposition does not add up for %s", id), call. = FALSE)
  c(d, list(rmse_km = rmse_km, scored = TRUE))
}

.kl1d_get <- function(x, k) if (is.list(x)) x[[k, exact = TRUE]] else NULL
.kl1d_lgl <- function(x) if (length(x) == 1L && is.logical(x)) x else NA
.kl1d_stored <- function(score) { m <- .kl1d_get(score, "measures"); v <- if (is.data.frame(m) && "rmse_d0" %in% names(m)) m$rmse_d0[1L] else NA_real_; as.numeric(v) }

# One output row for one data set. `row`: the planned O-L1b row (task table); fits and score records of the O-L1b fit and of
# the default fit; `trec`: the truth record (list(status, truth, ...)). Stops on any identity mismatch (a defect).
kl1d_dataset_row <- function(row, trec, fit_def, fit_l1b, score_def, score_l1b) {
  id <- row$dataset_id
  truth <- .kl1d_get(trec, "truth")
  chk <- function(cond, msg) if (!isTRUE(cond)) stop(sprintf("%s: %s", id, msg), call. = FALSE)
  chk(identical(.kl1d_get(trec, "dataset_id"), id), "the truth record holds another data set")
  chk(identical(fit_l1b$dataset_id, id) && identical(fit_def$dataset_id, id), "a fit record holds another data set")
  chk(identical(fit_l1b$variant, "O-L1b") && identical(fit_def$variant, "default"), "the fit records are not O-L1b and default")
  chk(identical(score_l1b$fit_id, fit_l1b$fit_id) && identical(score_def$fit_id, fit_def$fit_id), "a score record belongs to another fit")
  ex <- fit_l1b[["extra", exact = TRUE]]
  o <- .kl1d_get(ex, "oracle")
  l1b <- .kl1d_get(o, "O-L1b")
  wide <- as.character(unlist(.kl1d_get(l1b, "wide")))
  reference <- .kl1d_get(.kl1d_get(o, "domain"), "reference")
  reference <- if (length(reference) == 1L) as.character(reference) else NA_character_
  ref_wide <- .kl1d_lgl(.kl1d_get(l1b, "reference_wide"))
  # acts as G-B1 reads it (audit F1): oracle$acts is a named logical VECTOR (R/kn_d2b_oracle.R); names + [[ ]]. The O-L1b
  # block's own flag must agree; NA on an O-L1b record with status ok is a defect.
  av <- if (is.list(o)) o[["acts", exact = TRUE]] else NULL
  acts <- if (!is.null(av) && "O-L1b" %in% names(av)) as.logical(av[["O-L1b"]]) else NA
  acts_block <- .kl1d_lgl(.kl1d_get(l1b, "acts"))
  if (identical(fit_l1b$status, "ok")) {
    chk(length(acts) == 1L && !is.na(acts), "acts of O-L1b is NA on a record with status ok (oracle$acts)")
    chk(is.na(acts_block) || identical(acts, acts_block), "oracle$acts and the O-L1b block's acts disagree")
  }
  if (identical(fit_l1b$status, "ok") && !is.na(reference)) chk(identical(ref_wide, reference %in% wide), "reference_wide disagrees with the widened labels")
  a <- kl1d_fit_parts(truth, fit_def, .kl1d_stored(score_def), wide, reference, paste0(id, " (default)"))
  b <- kl1d_fit_parts(truth, fit_l1b, .kl1d_stored(score_l1b), wide, reference, paste0(id, " (O-L1b)"))
  chk(identical(a$n_d0, b$n_d0) && identical(a$n_wide_d0, b$n_wide_d0) || !(a$scored && b$scored), "the two fits have different scored state sets")
  base <- if (a$scored) a else b
  data.frame(dataset_id = id, base_id = as.character(row$base_seed), condition_id = row$condition_id, group = km_group_of(row$condition_id),
             effect = kl1d_effect(row$condition_id), rate_id = row$rate_id, generator = row$generator, design_id = row$design_id,
             split = row$split, set = row$set,
             truth_status = as.character(if (is.null(trec$status)) NA else trec$status), truth_valid = isTRUE(.kl1d_get(truth, "truth_valid")),
             status_default = as.character(fit_def$status), status_ol1b = as.character(fit_l1b$status),
             acts = if (length(acts) == 1L) acts else NA, n_wide = length(wide), reference = reference,
             reference_wide = ref_wide, reference_in_d0 = base$reference_in_d0, w_ref = base$w_ref,
             n_d0 = base$n_d0, n_wide_d0 = base$n_wide_d0, n_notwide_d0 = base$n_notwide_d0,
             rmse_d0_default = a$rmse_d0, stored_rmse_d0_default = .kl1d_stored(score_def),
             shift_d0_default = a$shift_d0, centred_d0_default = a$centred_d0, notwide_d0_default = a$notwide_d0,
             centred_notwide_d0_default = a$centred_notwide_d0, centred_xref_d0_default = a$centred_xref_d0, e_ref_default = a$e_ref,
             rmse_d0_ol1b = b$rmse_d0, stored_rmse_d0_ol1b = .kl1d_stored(score_l1b),
             shift_d0_ol1b = b$shift_d0, centred_d0_ol1b = b$centred_d0, notwide_d0_ol1b = b$notwide_d0,
             centred_notwide_d0_ol1b = b$centred_notwide_d0, centred_xref_d0_ol1b = b$centred_xref_d0, e_ref_ol1b = b$e_ref,
             stringsAsFactors = FALSE)
}

# A row for a planned data set whose records are not all there (counted in checks.txt; it leaves every pair as "missing").
kl1d_missing_row <- function(row, what) {
  data.frame(dataset_id = row$dataset_id, base_id = as.character(row$base_seed), condition_id = row$condition_id,
             group = km_group_of(row$condition_id), effect = kl1d_effect(row$condition_id), rate_id = row$rate_id,
             generator = row$generator, design_id = row$design_id, split = row$split, set = row$set, missing = what,
             stringsAsFactors = FALSE)
}

# Long statistics frame for km_pair: one row per (data set, variant) with status, truth_valid (already joined with
# consequence 4) and the three values.
kl1d_stats_long <- function(rows) {
  one <- function(v, s) data.frame(dataset_id = rows$dataset_id, base_id = rows$base_id, variant = v, status = rows[[paste0("status_", s)]],
                                   truth_valid = rows$truth_valid, rmse_d0 = rows[[paste0("rmse_d0_", s)]],
                                   centred_d0 = rows[[paste0("centred_d0_", s)]], notwide_d0 = rows[[paste0("notwide_d0_", s)]],
                                   centred_xref_d0 = rows[[paste0("centred_xref_d0_", s)]],
                                   centred_notwide_d0 = rows[[paste0("centred_notwide_d0_", s)]],
                                   stringsAsFactors = FALSE)
  rbind(one("default", "default"), one("O-L1b", "ol1b"))
}

# Per data set ratio O-L1b / default for one value, evaluable as D1 7.1 (km_pair, type rmse_gain: missing when the default
# value is 0): the ratio is 1 - paired. `planned`: dataset_id, base_id of every planned data set (missing ones counted).
kl1d_ratio <- function(rows, value, planned) {
  p <- km_pair(kl1d_stats_long(rows), "O-L1b", "default", value, "rmse_gain", planned = planned)
  p$ratio <- ifelse(p$evaluable, p$value_a / p$value_b, NA_real_)
  if (any(p$evaluable & abs((1 - p$paired) - p$ratio) > 1e-12)) stop("ratio and 1 - gain disagree", call. = FALSE)
  p
}

# Item-3 style cells (D1 8: per data set ratio, mean per base landscape, median over base landscapes, bootstrap interval via
# km_cell) for the three ratios of the brief (and centred_xref beside), by group x rate set x pairs (all, acting). Keys: the total ratio uses G-B1's own keys
# (d1|level_rule|L1b|<group>|rmse0|item3|<set> and item3_act; so its cell must equal G-B1's item-3 cell); the other two
# d1|table|l1dec|<group>|<ratio>|<pairs>|<set>.
kl1d_cells <- function(rows, planned) {
  out <- list()
  for (g in KL1D$groups) for (rs in names(KL1D$rate_sets)) {
    sel <- rows$group == g & rows$rate_id %in% KL1D$rate_sets[[rs]]
    pl <- planned[planned$group == g & planned$rate_id %in% KL1D$rate_sets[[rs]], c("dataset_id", "base_id"), drop = FALSE]
    r <- rows[sel, , drop = FALSE]
    if (!nrow(pl)) next
    if (!nrow(r)) stop(sprintf("no record was read for %s at %s although %d data set(s) are planned (see l1dec missing rows)", g, rs, nrow(pl)), call. = FALSE)
    for (ratio in names(KL1D$ratios)) {
      p <- kl1d_ratio(r, KL1D$ratios[[ratio]], pl)
      act <- r$acts[match(p$dataset_id, r$dataset_id)] %in% TRUE
      for (pairs in c("all", "acting")) {
        use <- p$evaluable & (pairs == "all" | act)
        key <- if (ratio == "total") sprintf("d1|level_rule|L1b|%s|rmse0|%s|%s", g, if (pairs == "all") "item3" else "item3_act", rs) else
          sprintf("d1|table|l1dec|%s|%s|%s|%s", g, ratio, pairs, rs)
        cell <- km_cell(p$base_id[use], p$ratio[use], key)
        out[[length(out) + 1L]] <- data.frame(group = g, rate_set = rs, ratio = ratio, pairs = pairs, n_planned = nrow(pl),
                                              n_evaluable = sum(use), n_base = cell$n_base, median = cell$median, ci_low = cell$ci_low,
                                              ci_high = cell$ci_high, few = cell$few, key = key,
                                              n_not_evaluable = if (pairs == "all") sum(!p$evaluable) else NA_integer_,
                                              reasons = if (pairs == "all") paste(names(table(p$reason[!p$evaluable])), table(p$reason[!p$evaluable]), sep = ":", collapse = ",") else "",
                                              stringsAsFactors = FALSE)
      }
    }
  }
  do.call(rbind, out)
}

# The reading rule, Ver3 (2026-12-14, before any run; rulings of S8: Ver2 on open point 2 of log/L1_DEC.md, Ver3 on audit F2
# of log/L1_DEC_A.md; Ver1 and Ver2 are kept in log/L1_DEC_work/before_fix1/ and before_fix2/): on iso, lit1-3, all pairs, the
# item-3 style medians. "level shift" if the centred_xref ratio (centred RMSE without KARST's reference state) <= 1.02; else
# "own states" if the centred_notwide ratio (centred RMSE over the not-widened states) <= 1.02; else "scatter". The total, the
# plain centred and the plain not-widened ratios are written beside and decide nothing. Missing medians -> "not evaluable".
# chr and ctx get the same numbers and the name the rule would give, beside. Each ratio's pairs and base landscapes are written
# (audit F7: the ratios can rest on different pairs).
kl1d_reading <- function(cells, limit = KL1D$read_limit) {
  do.call(rbind, lapply(KL1D$groups, function(g) {
    cell <- function(r, col) { x <- cells[[col]][cells$group == g & cells$rate_set == "lit1-3" & cells$pairs == "all" & cells$ratio == r]; if (length(x) == 1L) x else NA_real_ }
    cx <- cell("centred_xref", "median"); cn <- cell("centred_notwide", "median")
    name <- if (!is.finite(cx)) "not evaluable" else if (cx <= limit) "level shift" else if (!is.finite(cn)) "not evaluable" else if (cn <= limit) "own states" else "scatter"
    out <- data.frame(group = g, rate_set = "lit1-3", pairs = "all", reading = name, reading_rule = KL1D$reading_rule,
                      role = if (g == "iso") "named (exploratory)" else "beside", stringsAsFactors = FALSE)
    for (r in c("centred_xref", "centred_notwide", "total", "centred", "notwide")) {
      tag <- if (r %in% c("centred_xref", "centred_notwide")) r else paste0(r, "_beside")
      out[[paste0("median_", tag)]] <- cell(r, "median")
      out[[paste0("n_pairs_", tag)]] <- cell(r, "n_evaluable")
      out[[paste0("n_base_", tag)]] <- cell(r, "n_base")
    }
    out
  }))
}

# Check (rulings of S8 on open point 4 and on audit F1): the iso, lit1-3 total-ratio cells must equal G-B1's: all pairs = its
# item3 cell, acting pairs = its item3_act cell (same keys, same pairs, same bootstrap). `gb1`: gb1_cells.tsv of
# R/kn_d4b_tables.R. Returns one-line notes; stops (class kl1d_gb1_mismatch) on a difference above `tol` in the median or the
# interval, on a value that is not finite, or when a cell is missing.
kl1d_check_gb1 <- function(cells, gb1, tol = 1e-9) {
  fail <- function(msg) stop(structure(class = c("kl1d_gb1_mismatch", "error", "condition"), list(message = msg, call = NULL)))
  one <- function(item, pairs) {
    key <- sprintf("d1|level_rule|L1b|iso|rmse0|%s|lit1-3", item)
    mine <- cells[cells$key == key & cells$pairs == pairs & cells$ratio == "total", , drop = FALSE]
    theirs <- gb1[gb1$key == key, , drop = FALSE]
    if (nrow(mine) != 1L || nrow(theirs) != 1L) fail(sprintf("the cell %s is missing (here %d, gb1_cells %d)", key, nrow(mine), nrow(theirs)))
    d <- c(median = mine$median - as.numeric(theirs$median), ci_low = mine$ci_low - as.numeric(theirs$ci_low),
           ci_high = mine$ci_high - as.numeric(theirs$ci_high))
    if (any(!is.finite(d)) || any(abs(d) > tol))
      fail(sprintf("iso lit1-3 total-ratio cell (%s pairs) differs from G-B1's %s cell: median %s vs %s, interval %s-%s vs %s-%s", pairs, item,
                   format(mine$median, digits = 15), theirs$median, format(mine$ci_low, digits = 15), theirs$ci_low,
                   format(mine$ci_high, digits = 15), theirs$ci_high))
    sprintf("G-B1 check: iso lit1-3 total-ratio cell, %s pairs = G-B1's %s cell (median %.10f, interval %.10f-%.10f, %d pairs; tolerance %g): PASS",
            pairs, item, mine$median, mine$ci_low, mine$ci_high, mine$n_evaluable, tol)
  }
  c(one("item3", "all"), one("item3_act", "acting"))
}

# Summary by group x rate set x effect size x reference widened (evaluable pairs of the total ratio only). Medians of the
# parts; ratios as median and mean of the per-data-set values (no base-landscape step here: that is kl1d_cells).
kl1d_summary <- function(rows, planned) {
  p <- kl1d_ratio(rows, "rmse_d0", planned[, c("dataset_id", "base_id")])
  ev <- rows[rows$dataset_id %in% p$dataset_id[p$evaluable], , drop = FALSE]
  if (!nrow(ev)) return(data.frame())
  ev$ratio_total <- ev$rmse_d0_ol1b / ev$rmse_d0_default
  ev$ratio_centred <- ev$centred_d0_ol1b / ev$centred_d0_default
  ev$ratio_notwide <- ev$notwide_d0_ol1b / ev$notwide_d0_default
  ev$ratio_centred_xref <- ev$centred_xref_d0_ol1b / ev$centred_xref_d0_default
  ev$ratio_centred_notwide <- ev$centred_notwide_d0_ol1b / ev$centred_notwide_d0_default
  ev$shift_share_ol1b <- ev$shift_d0_ol1b^2 / ev$rmse_d0_ol1b^2
  ev$shift_share_default <- ev$shift_d0_default^2 / ev$rmse_d0_default^2
  ev$rate_set <- ifelse(ev$rate_id == "r1", "r1", "lit1-3")
  ev$ref_wide <- ifelse(is.na(ev$reference_wide), "NA", ifelse(ev$reference_wide, "yes", "no"))
  key <- paste(ev$group, ev$rate_set, ev$effect, ev$ref_wide, sep = "\r")
  med <- function(x) if (any(is.finite(x))) stats::median(x[is.finite(x)]) else NA_real_
  avg <- function(x) if (any(is.finite(x))) mean(x[is.finite(x)]) else NA_real_
  out <- do.call(rbind, lapply(sort(unique(key), method = "radix"), function(k) {
    d <- ev[key == k, , drop = FALSE]
    data.frame(group = d$group[1L], rate_set = d$rate_set[1L], effect = d$effect[1L], reference_wide = d$ref_wide[1L],
               n_datasets = nrow(d), n_base = length(unique(d$base_id)), n_acting = sum(d$acts %in% TRUE),
               median_n_d0 = med(d$n_d0), median_n_wide_d0 = med(d$n_wide_d0), median_w_ref = med(d$w_ref),
               median_ratio_total = med(d$ratio_total), mean_ratio_total = avg(d$ratio_total),
               median_ratio_centred = med(d$ratio_centred), mean_ratio_centred = avg(d$ratio_centred),
               median_ratio_notwide = med(d$ratio_notwide), mean_ratio_notwide = avg(d$ratio_notwide),
               median_ratio_centred_xref = med(d$ratio_centred_xref), mean_ratio_centred_xref = avg(d$ratio_centred_xref),
               median_ratio_centred_notwide = med(d$ratio_centred_notwide), mean_ratio_centred_notwide = avg(d$ratio_centred_notwide),
               median_rmse_default = med(d$rmse_d0_default), median_rmse_ol1b = med(d$rmse_d0_ol1b),
               median_shift_default = med(d$shift_d0_default), median_shift_ol1b = med(d$shift_d0_ol1b),
               median_abs_shift_default = med(abs(d$shift_d0_default)), median_abs_shift_ol1b = med(abs(d$shift_d0_ol1b)),
               median_shift_share_default = med(d$shift_share_default), median_shift_share_ol1b = med(d$shift_share_ol1b),
               median_centred_default = med(d$centred_d0_default), median_centred_ol1b = med(d$centred_d0_ol1b),
               median_notwide_default = med(d$notwide_d0_default), median_notwide_ol1b = med(d$notwide_d0_ol1b),
               median_abs_e_ref_default = med(abs(d$e_ref_default)), median_abs_e_ref_ol1b = med(abs(d$e_ref_ol1b)),
               stringsAsFactors = FALSE)
  }))
  rownames(out) <- NULL
  out
}
