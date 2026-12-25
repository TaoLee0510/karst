# kn_d4_table_lib.R -- the table part of package D's D4-tab code (PLAN_Ver5.md 8.2, 11.3; D1 7, 8, 9.3): the statistics
# table, the consequence-4 join, the identity check of the two builds (D3-T F1), fit health, ceiling tables, strata, default
# levels, evaluable pairs and the level rule. Split from R/kn_d4_lib.R after D3-T (F11); not in the score code hash.
#
# Pure functions on objects already in memory: no read, no write (R/kn_d4_tables.R reads, behind the split guard). Calls D1's
# km_pair, km_cell, km_fit_health, km_judged_rows, km_beside_rows and km_level_rule; nothing is re-implemented. Needs, sourced
# by the caller: R/kn_measures.R, R/kn_run2_lib.R, R/kn_d4_score_lib.R (KD4, kd4_assert_arms, file paths).

KD4T <- list(
  cell_label = "truth-invalid at this design",                           # consequence 4 (DESIGN 11; R/kn_rules_v4.R)
  lit_sets = c("lit1", "lit2", "lit3", "lit1-3"),                       # rate sets shown in the oracle and default arms
  lit_levels = c("lit1", "lit2", "lit3"),
  health_levels = c("lit1", "lit2", "lit3", "lit4", "r1"),
  missing_share = 0.05,                                                 # PLAN 12, 13: more than 5% of planned fits missing stops the table step
  gradient_conv0 = 1e-6, gradient_any = 1e-3,                           # D3_D2 F8: flags of rebuild_gradient
  gap_cuts = c(0.05, 0.2),                                              # D3_D2 F4: strata of the majors' level gap (log birth rate), fixed before any score
  # identity and record fields of a statistics row (D1 9.3; RECORD_SPEC 4 names; D3-T F1)
  id_cols = c("score_id", "fit_id", "dataset_id", "population_id", "base_seed", "base_id", "condition_id", "group", "set",
              "rate_id", "rate_level", "generator", "design_id", "split", "method", "arm", "variant", "beta_given",
              "status", "not_defined", "fit_message", "convergence", "seconds", "peak_memory", "memory_tier", "map_status",
              "prediction_on", "truth_status", "truth_valid", "patches", "score_note", "fit_code_hash", "fit_record_spec",
              "fit_library_hash", "gate_verdict", "gate_reference_library_hash_e2", "gate_oracle_build_sha256",
              "score_code_hash", "measures_version", "measures_note")
)

# Comparisons of the ceiling tables. item1 and item2 are the two items of the level rule (PLAN 8.2; D1 7.3); O-all is shown
# beside (no level's oracle, D1 7.3); B7b alone against the default is exploratory and decides nothing (PLAN 8.2 D2).
kd4_comparisons <- data.frame(
  level = c("L1", "L1", "L2", "L2", "L3", "L3", "L4", "L4", "all", "all", "B7b"),
  comparison = c(rep(c("item1", "item2"), 5L), "B7b_vs_default"),
  variant_a = c("O-L1", "O-L1+B7b", "O-L2", "O-L2+B7b", "O-L3", "O-L3+B7b", "O-L4", "O-L4+B7b", "O-all", "O-all+B7b", "B7b"),
  variant_b = c(rep(c("default", "B7b"), 5L), "default"),
  role = c(rep("level", 8L), "beside", "beside", "exploratory"),
  stringsAsFactors = FALSE)

# Measures of the ceiling tables: the per-fit measures of km_fit_measures (D1 3) and how a pair is formed (D1 7.1):
# "difference" = a - b; "rmse_gain" = 1 - a / b. `better`: the direction in which a's value is better than b's.
kd4_measures <- data.frame(
  measure = c("r_large_all", "r_large_obs", "r_large_unobs", "r_large_event",
              "r_large_dom_rugged", "r_large_dom_smooth", "r_large_dom_border", "r_large_dom_single",
              "r_small", "det_auc", "det_precision", "det_recall", "det_share_called_base",
              "rmse_d0", "rmse_d1", "rmse_d2", "spearman_d0", "spearman_d1", "spearman_d2", "coverage95_d0", "coverage95_d1",
              "coverage95_d2", "edge_rmse_d1", "edge_sign_accuracy_d1"),
  type = c(rep("difference", 13L), "rmse_gain", "rmse_gain", "rmse_gain", rep("difference", 6L), "rmse_gain", "difference"),
  better = c(rep("higher", 8L), "lower", "higher", "higher", "higher", "none", rep("higher", 11L)),
  stringsAsFactors = FALSE)
# The two measures of the level rule (D1 7.3): their cells are also written into the table of evaluable pairs.
kd4_rule_measures <- c("r_large_all", "rmse_d1")

# ---- 4. The statistics table (D1 9.3) -----------------------------------------------------------------------------------

# One row of the statistics table from one score record, as a named list of single values: identity, status, truth
# validity, the oracle fields, the measures (absent for a fit without measures; kd4_bind_rows fills NA). A list, not a
# data frame, so that 130,000 rows bind in seconds (column by column).
kd4_stats_row <- function(s) {
  id <- lapply(KD4T$id_cols, function(k) { v <- s[[k]]; if (is.null(v) || !length(v)) NA else v[[1L]] })
  names(id) <- KD4T$id_cols
  c(id, as.list(s$oracle), if (!is.null(s$measures)) as.list(s$measures) else NULL)
}
kd4_bind_rows <- function(rows) {
  cols <- unique(unlist(lapply(rows, names), use.names = FALSE))
  cols <- unique(c(cols, kd4_measures$measure, "r_large_all", "rmse_d1"))
  out <- lapply(cols, function(k) {
    v <- lapply(rows, function(r) { x <- r[[k]]; if (is.null(x) || !length(x)) NA else x[[1L]] })
    unlist(v, use.names = FALSE)
  })
  names(out) <- cols
  out <- as.data.frame(out, stringsAsFactors = FALSE, optional = TRUE)
  for (k in c(kd4_measures$measure, "r_large_all", "rmse_d1")) if (is.logical(out[[k]])) out[[k]] <- as.numeric(out[[k]])
  out
}

# Checks of the statistics table: KARST rows only (D1 9.3), one row per fit id and per (data set, arm, variant), the arm rule
# (D3 R2), the rate levels known.
kd4_check_stats <- function(st) {
  if (!all(st$method == KD4$method)) stop("the statistics table holds KARST fits only (D1 9.3)", call. = FALSE)
  if (anyDuplicated(st$fit_id)) stop("a fit has more than one score record (first: ", st$fit_id[duplicated(st$fit_id)][1L], ")", call. = FALSE)
  k <- paste(st$dataset_id, st$arm, st$variant, sep = "\r")
  if (anyDuplicated(k)) stop("more than one score for a data set, arm and variant", call. = FALSE)
  if (!all(st$rate_level %in% KD4T$health_levels)) stop("unknown rate level: ", paste(setdiff(unique(st$rate_level), KD4T$health_levels), collapse = ", "), call. = FALSE)
  kd4_assert_arms(st)
  invisible(TRUE)
}

# Consequence 4 (DESIGN 11; ruling M3; D3 re-check 1 R1, carry row). `cells`: truth_cells.tsv of R/kn_run2_truth_counts.R
# (kn_truth_invalid_cells()$cells: condition_id, design_id, generator, measure, rate_set, label). A data set whose cell
# (measure "fit", its rate set: "r1 control" at r1, "main" otherwise) has the label "truth-invalid at this design" is not
# valid, whatever the object's flag. Adds truth_valid_object (the object's flag, consequence 3), truth_cell_invalid and sets
# truth_valid = truth_valid_object and not truth_cell_invalid. Stops when a row has no cell or a cell occurs twice.
kd4_join_truth_cells <- function(st, cells) {
  need <- c("condition_id", "design_id", "generator", "measure", "rate_set", "label")
  miss <- setdiff(need, names(cells))
  if (length(miss)) stop("truth_cells.tsv lacks: ", paste(miss, collapse = ", "), call. = FALSE)
  cells <- cells[cells$measure == "fit", , drop = FALSE]
  kc <- paste(cells$condition_id, cells$design_id, cells$generator, cells$rate_set, sep = "\r")
  if (anyDuplicated(kc)) stop("truth_cells.tsv holds a cell twice", call. = FALSE)
  ks <- paste(st$condition_id, st$design_id, st$generator, ifelse(st$rate_level == "r1", "r1 control", "main"), sep = "\r")
  m <- match(ks, kc)
  if (anyNA(m)) {
    stop(sprintf("%d statistics row(s) have no consequence-4 cell (first: %s, %s, %s, %s)", sum(is.na(m)), st$condition_id[is.na(m)][1L],
                 st$design_id[is.na(m)][1L], st$generator[is.na(m)][1L], st$rate_level[is.na(m)][1L]), call. = FALSE)
  }
  st$truth_valid_object <- st$truth_valid %in% TRUE
  st$truth_cell_invalid <- cells$label[m] %in% KD4T$cell_label
  st$truth_valid <- st$truth_valid_object & !st$truth_cell_invalid
  st
}

# D3-T F1: the paired gain rests on the bit identity of the base build (E2's default fits) and the oracle build with the
# options off. Stops unless (a) every default fit carries one library hash H; (b) every other fit ran under an identity gate
# with verdict PASS whose reference_library_hash_e2 is H; (c) each such fit's own library hash is its gate's oracle build hash,
# and that is one value. Returns a list(H, oracle build hash, counts) for checks.txt.
kd4_check_identity <- function(st) {
  d <- st[st$variant == "default", , drop = FALSE]; o <- st[st$variant != "default", , drop = FALSE]
  H <- unique(d$fit_library_hash)
  if (length(H) != 1L || is.na(H)) stop(sprintf("identity (D3-T F1): the default fits carry %d library hash(es) (%s); exactly one is needed",
                                                length(H), paste(substr(H, 1L, 12L), collapse = ", ")), call. = FALSE)
  bad_v <- !(o$gate_verdict %in% "PASS")
  if (any(bad_v)) stop(sprintf("identity (D3-T F1): %d oracle fit(s) without an identity gate of verdict PASS (first: %s)", sum(bad_v), o$fit_id[bad_v][1L]), call. = FALSE)
  bad_r <- !(o$gate_reference_library_hash_e2 %in% H)
  if (any(bad_r)) stop(sprintf("identity (D3-T F1): %d oracle fit(s) whose gate's reference library hash is not the default fits' %s (first: %s)",
                               sum(bad_r), substr(H, 1L, 12L), o$fit_id[bad_r][1L]), call. = FALSE)
  bad_b <- is.na(o$fit_library_hash) | o$fit_library_hash != o$gate_oracle_build_sha256
  if (any(bad_b)) stop(sprintf("identity (D3-T F1): %d oracle fit(s) whose library hash is not the gate's oracle build hash (first: %s)", sum(bad_b), o$fit_id[bad_b][1L]), call. = FALSE)
  B <- unique(o$gate_oracle_build_sha256)
  if (length(B) > 1L) stop(sprintf("identity (D3-T F1): the oracle fits ran under %d oracle builds; one is needed", length(B)), call. = FALSE)
  list(H = H, B = if (length(B)) B else NA_character_, n_default = nrow(d), n_oracle = nrow(o))
}

# D3-T F7: did the variant's own level option act? O-Lk and O-Lk+B7b: acts[O-Lk]; O-all and O-all+B7b: any of the four level
# options; default and B7b: NA (no level option).
kd4_acts_level <- function(st) {
  v <- st$variant
  out <- rep(NA, nrow(st))
  for (k in 1:4) {
    i <- v %in% paste0("O-L", k, c("", "+B7b"))
    out[i] <- st[[paste0("acts_O_L", k)]][i] %in% TRUE
  }
  i <- v %in% c("O-all", "O-all+B7b")
  out[i] <- (st$acts_O_L1[i] %in% TRUE) | (st$acts_O_L2[i] %in% TRUE) | (st$acts_O_L3[i] %in% TRUE) | (st$acts_O_L4[i] %in% TRUE)
  out
}

# D3-T F2: planned fits without a completed fit record, per rate level x arm x variant, with their share. `missing_ids`: the
# fit ids counted as "fit missing".
kd4_missing_shares <- function(planned, missing_ids) {
  planned$missing <- planned$fit_id %in% missing_ids
  a <- stats::aggregate(list(n_planned = rep(1L, nrow(planned)), n_missing = as.integer(planned$missing)),
                        planned[, c("rate_level", "arm", "variant")], sum)
  a$share_missing <- a$n_missing / a$n_planned
  a <- a[order(-a$share_missing, match(a$rate_level, KD4T$health_levels), a$arm, match(a$variant, km_variants)), , drop = FALSE]
  rownames(a) <- NULL
  a
}

# Count of evaluable pairs whose variant a's own level option did not act (F7), for the pairs of km_pair on rows `rg`.
.kd4_not_acting <- function(pairs, rg, variant_a) {
  ra <- rg[rg$variant == variant_a, , drop = FALSE]
  al <- ra$acts_level[match(pairs$dataset_id[pairs$evaluable], ra$dataset_id)]
  sum(al %in% FALSE)
}

# ---- 5. Tables ----------------------------------------------------------------------------------------------------------

# Rows of one arm and rate set (D1 5.3). Oracle arm: km_judged_rows (lit1-3) and km_beside_rows (lit1, lit2, lit3, r1), as
# the level rule takes them. Default arm: arm "default" (or "both") at the levels of the set. r1: km_beside_rows (one record
# per data set and variant; arm "both"). lit4 is never a rate set of a gain (D1 5.3).
kd4_rows <- function(x, arm, rate_set) {
  if (rate_set == "lit4") stop("lit4 never enters a gain statistic (D1 5.3)", call. = FALSE)
  if (rate_set == "r1") return(km_beside_rows(x, "r1"))
  if (arm == "oracle") return(if (rate_set == "lit1-3") km_judged_rows(x) else km_beside_rows(x, rate_set))
  lv <- if (rate_set == "lit1-3") KD4T$lit_levels else rate_set
  stopifnot(arm == "default", all(lv %in% KD4T$lit_levels))
  x[x$arm %in% c("default", "both") & x$rate_level %in% lv, , drop = FALSE]
}

# The seed key of a ceiling cell. The cells that the level rule computes too (R-large (all) for items 1 and 2 of L1-L4, and
# the RMSE at distance 1 for L4, in the oracle arm and at r1) take the level rule's key, so that the two tables give the
# same interval (D1 8: d1|level_rule|...); every other cell d1|table|ceiling|... (D1 8: tables shown beside).
kd4_cell_key <- function(arm, level, comparison, group, rate_set, measure) {
  if (arm %in% c("oracle", "both") && level %in% names(km_level_groups) && comparison %in% c("item1", "item2")) {
    if (measure == "r_large_all") return(paste("d1", "level_rule", level, group, "rlarge", comparison, rate_set, sep = "|"))
    if (level == "L4" && measure == "rmse_d1")
      return(paste("d1", "level_rule", level, group, "rmse", c(item1 = "rmse1", item2 = "rmse2")[[comparison]], rate_set, sep = "|"))
  }
  paste("d1", "table", "ceiling", arm, level, comparison, group, rate_set, measure, sep = "|")
}

.kd4_reasons <- c("missing_both", "truth_invalid", "missing_a", "missing_b", "error_a", "error_b", "value_na")

# Ceiling tables (PLAN 8.2; D1 4.2, 5, 7, 8): the paired gain of each comparison (kd4_comparisons) on each measure
# (kd4_measures), by arm x rate set x condition group, the judged groups and those shown beside. Rate sets: lit1, lit2,
# lit3 and the pooled lit1-3 in each arm present (oracle; default only where a variant other than "default" exists there),
# and r1 beside (arm "both"), never pooled. lit4 is never in a gain. A cell of a variant that was not run there is left out.
# `planned`: the planned fits (dataset_id, base_id, condition_id, rate_level, arm, variant); a planned data set without a
# record of either variant counts as missing (D1 7.1, D3 F8). Returns one row per cell with the counts of D1 7.1 by reason.
kd4_ceiling <- function(st, planned, comparisons = kd4_comparisons, measures = kd4_measures, rules = km_rules) {
  st$group <- km_group_of(st$condition_id); planned$group <- km_group_of(planned$condition_id)
  if (!("acts_level" %in% names(st))) st$acts_level <- kd4_acts_level(st)
  for (m in measures$measure) if (!(m %in% names(st))) st[[m]] <- NA_real_
  arm_sets <- list()
  for (arm in c("oracle", "default")) {
    has <- any(planned$arm == arm & planned$variant != "default" & planned$rate_level %in% KD4T$lit_levels) ||
           any(st$arm == arm & st$variant != "default" & st$rate_level %in% KD4T$lit_levels)
    if (has) for (s in KD4T$lit_sets) arm_sets[[length(arm_sets) + 1L]] <- c(arm, s)
  }
  arm_sets[[length(arm_sets) + 1L]] <- c("both", "r1")
  out <- list()
  for (as in arm_sets) {
    arm <- as[1L]; set <- as[2L]
    rows_all <- kd4_rows(st, if (arm == "both") "oracle" else arm, set)
    prow_all <- kd4_rows(planned, if (arm == "both") "oracle" else arm, set)
    for (group in km_groups) {
      rg <- rows_all[rows_all$group %in% group, , drop = FALSE]
      pg <- prow_all[prow_all$group %in% group, , drop = FALSE]
      for (ci in seq_len(nrow(comparisons))) {
        cp <- comparisons[ci, ]
        if (!any(rg$variant == cp$variant_a) && !any(pg$variant == cp$variant_a)) next
        pl <- pg[pg$variant %in% c(cp$variant_a, cp$variant_b), c("dataset_id", "base_id"), drop = FALSE]
        pl <- pl[!duplicated(pl$dataset_id), , drop = FALSE]
        judged <- cp$level %in% names(km_level_groups) && group %in% km_level_groups[[cp$level]]
        for (mi in seq_len(nrow(measures))) {
          me <- measures[mi, ]
          key <- kd4_cell_key(arm, cp$level, cp$comparison, group, set, me$measure)
          pairs <- km_pair(rg, cp$variant_a, cp$variant_b, me$measure, me$type, planned = pl)
          ev <- pairs[pairs$evaluable, , drop = FALSE]
          cell <- km_cell(ev$base_id, ev$paired, key, rules)
          rc <- vapply(.kd4_reasons, function(r) sum(pairs$reason == r), 0L)
          nna <- .kd4_not_acting(pairs, rg, cp$variant_a)
          out[[length(out) + 1L]] <- data.frame(
            arm = arm, rate_set = set, group = group, level = cp$level, comparison = cp$comparison, role = cp$role,
            variant_a = cp$variant_a, variant_b = cp$variant_b, measure = me$measure, type = me$type, better = me$better,
            judged_group = judged, in_level_rule = grepl("^d1\\|level_rule\\|", key),
            decides = FALSE, n_pairs_planned = nrow(pairs), n_evaluable = sum(pairs$evaluable), n_a_not_acting = nna,
            as.list(stats::setNames(rc, paste0("n_", .kd4_reasons))),
            cell, stringsAsFactors = FALSE)
        }
      }
    }
  }
  r <- do.call(rbind, out); rownames(r) <- NULL
  r
}

# Strata beside (D1 5): the paired gain of the level comparisons on R-large (all) and the RMSE at distance 1, by a data-set
# stratum (patches crossed: "1", "2+", "no gate"; generator), in the oracle arm at lit1-3 and at r1 (beside). Decides nothing.
# D3-T F8 (D3_D2 F4): the L4 comparisons also by `l4_listed` (majors with a true level: "1" = O-L4 used no truth, "2+") and
# by `l4_gap` (median |gap| of the majors' fitted levels, log birth rate: "none" when n_gap is 0, else cut at KD4T$gap_cuts,
# fixed before any score). Both strata come from variant a's own record of the data set: RECORD_SPEC 11 records major_gap on
# oracle fits only, so E2's default fit has none.
kd4_l4_strata <- function(st, variant_a) {
  ra <- st[st$variant == variant_a, , drop = FALSE]
  listed <- ifelse(is.na(ra$l4_n_listed), NA_character_, ifelse(ra$l4_n_listed >= 2, "2+", "1"))
  g <- ra$gap_median_abs; c1 <- KD4T$gap_cuts[1L]; c2 <- KD4T$gap_cuts[2L]
  gap <- ifelse(!(ra$gap_n_gap > 0) | is.na(ra$gap_n_gap), "none",
                ifelse(is.na(g), NA_character_, ifelse(g <= c1, paste0("<=", c1), ifelse(g <= c2, paste0(c1, "-", c2), paste0(">", c2)))))
  m <- match(st$dataset_id, ra$dataset_id)
  list(l4_listed = listed[m], l4_gap = gap[m])
}
kd4_ceiling_strata <- function(st, comparisons = kd4_comparisons, strata = c("patches", "generator"), rules = km_rules) {
  st$group <- km_group_of(st$condition_id)
  ms <- kd4_measures[kd4_measures$measure %in% kd4_rule_measures, , drop = FALSE]
  cps <- comparisons[comparisons$comparison %in% c("item1", "item2"), , drop = FALSE]
  out <- list()
  for (set in c("lit1-3", "r1")) {
    rows_all <- kd4_rows(st, "oracle", set)
    arm <- if (set == "r1") "both" else "oracle"
    l4 <- lapply(c(item1 = "O-L4", item2 = "O-L4+B7b"), function(v) kd4_l4_strata(rows_all, v))
    for (sv in c(strata, "l4_listed", "l4_gap")) {
      l4s <- sv %in% c("l4_listed", "l4_gap")
      vals <- if (l4s) unique(c(l4$item1[[sv]], l4$item2[[sv]])) else rows_all[[sv]]
      for (lev in sort(unique(stats::na.omit(vals)), method = "radix")) for (group in km_groups) for (ci in seq_len(nrow(cps))) {
        cp <- cps[ci, ]
        if (l4s && cp$level != "L4") next
        sval <- if (l4s) l4[[cp$comparison]][[sv]] else rows_all[[sv]]
        rg <- rows_all[rows_all$group %in% group & sval %in% lev, , drop = FALSE]
        if (!nrow(rg) || !any(rg$variant == cp$variant_a)) next
        for (mi in seq_len(nrow(ms))) {
          key <- paste("d1", "table", "ceiling_strata", arm, sv, lev, cp$level, cp$comparison, group, set, ms$measure[mi], sep = "|")
          pairs <- km_pair(rg, cp$variant_a, cp$variant_b, ms$measure[mi], ms$type[mi])
          ev <- pairs[pairs$evaluable, , drop = FALSE]
          out[[length(out) + 1L]] <- data.frame(arm = arm, rate_set = set, stratum = sv, stratum_value = lev, group = group,
                                                level = cp$level, comparison = cp$comparison, variant_a = cp$variant_a,
                                                variant_b = cp$variant_b, measure = ms$measure[mi], decides = FALSE,
                                                n_pairs = nrow(pairs), km_cell(ev$base_id, ev$paired, key, rules), stringsAsFactors = FALSE)
        }
      }
    }
  }
  if (!length(out)) return(data.frame())
  r <- do.call(rbind, out); rownames(r) <- NULL
  r
}

# Values of the default fits beside (D1 5.3: "lit4 shown beside: the per-fit measures of the lit4 default fits"): per arm x
# rate level (lit1 to lit4; r1 as "both") x group x measure, the median over base landscapes of the per-landscape mean of the
# measure, over data sets whose truth is valid and whose fit is "ok". No gain; decides nothing.
kd4_default_levels <- function(st, measures = kd4_measures$measure, rules = km_rules) {
  st$group <- km_group_of(st$condition_id)
  d <- st[st$variant == "default" & st$status %in% "ok" & st$truth_valid %in% TRUE, , drop = FALSE]
  out <- list()
  combos <- unique(d[, c("arm", "rate_level")])
  combos <- combos[order(match(combos$arm, c("default", "oracle", "both")), match(combos$rate_level, KD4T$health_levels)), , drop = FALSE]
  for (i in seq_len(nrow(combos))) for (group in km_groups) {
    x <- d[d$arm == combos$arm[i] & d$rate_level == combos$rate_level[i] & d$group %in% group, , drop = FALSE]
    if (!nrow(x)) next
    for (m in intersect(measures, names(x))) {
      key <- paste("d1", "table", "default_level", combos$arm[i], combos$rate_level[i], group, m, sep = "|")
      out[[length(out) + 1L]] <- data.frame(arm = combos$arm[i], rate_level = combos$rate_level[i], group = group, measure = m,
                                            decides = FALSE, km_cell(x$base_id, as.numeric(x[[m]]), key, rules), stringsAsFactors = FALSE)
    }
  }
  if (!length(out)) return(data.frame())
  r <- do.call(rbind, out); rownames(r) <- NULL
  r
}

# Fit health (D1 7.2; km_fit_health): by rate level x arm x method x variant, lit4 included, "both" as its own arm. Records
# of a design where the variant is not defined (RECORD_SPEC 11) are never counted. Beside km_fit_health's columns: the fits
# whose truth is not valid (object flag or consequence 4), the oracle fits whose options all had nothing to act on
# (= default fits made by the oracle build, RECORD_SPEC 11), the fits whose own level option did not act (F7), status-ok fits
# without a usable prediction, and rebuild_gradient (F8): median and largest |value|, fits with convergence 0 and a gradient
# above 1e-6, fits with a gradient above 1e-3 whatever the convergence.
kd4_health <- function(st, planned) {
  rec <- st[!(st$not_defined %in% TRUE), , drop = FALSE]
  h <- km_fit_health(rec, planned)
  key <- function(x) paste(x$rate_level, x$arm, x$method, x$variant, sep = "\r")
  kr <- key(rec); kh <- key(h)
  h$n_truth_invalid <- vapply(kh, function(k) sum(kr == k & !(rec$truth_valid %in% TRUE)), 0L, USE.NAMES = FALSE)
  h$n_acts_all_false <- vapply(kh, function(k) sum(kr == k & rec$acts_all_false %in% TRUE), 0L, USE.NAMES = FALSE)
  al <- if ("acts_level" %in% names(rec)) rec$acts_level else kd4_acts_level(rec)
  h$n_level_not_acting <- vapply(kh, function(k) sum(kr == k & al %in% FALSE), 0L, USE.NAMES = FALSE)          # F7
  rg <- as.numeric(rec$rebuild_gradient); cv <- as.numeric(rec$convergence)                                       # F8 (D3_D2 F8)
  h$n_rebuild_gradient <- vapply(kh, function(k) sum(kr == k & is.finite(rg)), 0L, USE.NAMES = FALSE)
  h$median_rebuild_gradient <- vapply(kh, function(k) { x <- abs(rg[kr == k & is.finite(rg)]); if (length(x)) stats::median(x) else NA_real_ }, 0, USE.NAMES = FALSE)
  h$max_rebuild_gradient <- vapply(kh, function(k) { x <- abs(rg[kr == k & is.finite(rg)]); if (length(x)) max(x) else NA_real_ }, 0, USE.NAMES = FALSE)
  h$n_grad_conv0_above_1e6 <- vapply(kh, function(k) sum(kr == k & cv %in% 0 & is.finite(rg) & abs(rg) > KD4T$gradient_conv0), 0L, USE.NAMES = FALSE)
  h$n_grad_above_1e3 <- vapply(kh, function(k) sum(kr == k & is.finite(rg) & abs(rg) > KD4T$gradient_any), 0L, USE.NAMES = FALSE)
  h$n_ok_no_measures <- vapply(kh, function(k) sum(kr == k & rec$status %in% "ok" & nzchar(rec$score_note)), 0L, USE.NAMES = FALSE)
  h$n_not_defined <- vapply(kh, function(k) sum(key(st) == k & st$not_defined %in% TRUE), 0L, USE.NAMES = FALSE)
  h <- h[order(match(h$rate_level, KD4T$health_levels), match(h$arm, c("default", "oracle", "both")),
               match(h$variant, km_variants), method = "radix"), , drop = FALSE]
  rownames(h) <- NULL
  h
}

# The table of evaluable pairs (V13; D1 7.1): the ceiling cells of the two measures of the level rule, with the planned
# pairs, the evaluable ones and every reason a data set left the comparison.
kd4_evaluable <- function(ceiling) {
  cols <- c("arm", "rate_set", "group", "level", "comparison", "variant_a", "variant_b", "measure", "judged_group", "in_level_rule",
            "n_pairs_planned", "n_evaluable", "n_a_not_acting", paste0("n_", .kd4_reasons), "n_base")
  ceiling[ceiling$measure %in% kd4_rule_measures, cols, drop = FALSE]
}

# The level rule of PLAN 8.2 with both routes (km_level_rule; D1 7.3). `st` must carry the joined truth_valid.
kd4_level_rule <- function(st, planned) km_level_rule(st, planned = planned)

# The planned fits of the score table, in the form km_fit_health, km_pair and km_level_rule take.
kd4_planned <- function(tab) {
  data.frame(dataset_id = tab$dataset_id, base_id = as.character(tab$base_seed), condition_id = tab$condition_id,
             rate_level = tab$rate_id, arm = tab$arm, method = tab$method, variant = tab$variant, fit_id = tab$fit_id,
             stringsAsFactors = FALSE)
}

