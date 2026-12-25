# kn_measures.R -- the measures of package D (PLAN_Ver5.md 8.2, step D1).
#
# The note that fixes every rule used here is design/D1_MEASURES.md (read it first). Section numbers
# below ("note 3.2") refer to that note.
#
# Pure functions on in-memory objects. This file reads no file, writes no file and calls no guard.
# The readers that load truth objects and fit records come later (D4-tab, audited in D3-T); they must
# follow the split guard (PLAN_Ver5 section 5) and pass the objects described in note 9 to these
# functions.
#
# Version 2 (2026-12-12): fix round after D3's audit (log/D3_D1.md: F4, F5, F6, F7, F8, F14, F16, F17);
# version 1 is kept in log/D1_work/Ver1/kn_measures.R (sha256 ccb31fd2...). Records: design/RECORD_SPEC.md.
#
# Needs the R packages digest (seeds) and, if installed, matrixStats (faster bootstrap; the result is
# the same without it).
#
# Code copied from elsewhere, with source path and sha256 of the source file:
#   [S1] benchmark/benchmark_rc/Code/rc/own/benchmark/sparse_two_timepoint/landscape.R
#        sha256 dcf09ee7151e55fa57cf7c7ecd08db9871e521dc1dbec466ec6c2ef94a4faf65
#        (stt_parse_karyotypes, stt_format_karyotypes -> km_parse_karyotypes, km_format_karyotypes)
#   [S2] benchmark/benchmark_rc/Code/rc/own/benchmark/sparse_two_timepoint/score.R
#        sha256 eb0fd8873a398a254138539a6c3144d2cdbb96f0faa25e53fe915b360a2b86d4
#        (stt_reference_weights, stt_auc, stt_safe_cor, stt_rank_correlation and the per-distance
#        formulas of stt_score_predictions -> km_reference_weights, km_auc, km_safe_cor,
#        km_rank_correlation, km_whole_landscape)
#   [S3] benchmark/benchmark_rc/Code/review/lib/scoring.R
#        sha256 80a3d8e9d9c2fa3993cc514b8bdaa46c24175f5ff5b84bc8605a0a58c4d596e6
#        (rv_score_common: karyotypes with f <= 0 are dropped before the scorer and counted)
#   [S4] dev/driver_landscape_20261204_1610/R/dl_edges.R
#        sha256 f7ce7d6325a897a084907c23207c4c4501fd51dacd811e1a1e8f33f6c4cc64da
#        (the edge construction of dl_edge_table, dl_edge_dp and dl_recovery -> km_edges, km_edge_dp,
#        km_recovery)
#   [S5] dev/driver_landscape_20261204_1610/R/dl_analyse.R
#        sha256 4703244357a893131c10f073ca63e5e47ce43b5563d29921bd5df0d34b7526eb
#        (dl_bootstrap, dl_landscape_means -> km_boot_median, km_landscape_means)
#   [S6] R/kn_tables_lib.R of this study
#        sha256 d3099e38b0f97b42b274c97f2414962e821675f0045cb5707b8d7342b042ee53
#        (the seed formula of kn_seed -> km_seed)

# ---- 0. Rules (note 2 to 8). Every number here is in the note with its kind of evidence. ----------

km_rules <- list(
  version = "D1_MEASURES Ver2",
  theta_factor = 3, theta_floor = 0.005,          # large step (note 3.1; DEFINITION.md 8)
  call_factor = 3, call_floor = 0.005,            # call rule (note 3.4)
  min_edges = 5L,                                 # R-large, R-event, R-small, recall, AUC per class (note 6)
  min_called = 5L,                                # precision (note 6)
  min_nodes = 5L,                                 # whole-landscape statistic at one distance (note 6)
  min_base_statistic = 5L,                        # a cell's statistic is shown (note 6)
  few_base = 10L,                                 # a shown cell with fewer base landscapes is flagged
  min_base_criterion = 10L,                       # a criterion is evaluable (note 6)
  min_datasets_criterion = 20L,                   # a criterion is evaluable (note 6)
  gain_large = 0.10,                              # R-large route, item 1 (PLAN 8.2)
  gain_cross = 0.05,                              # R-large route, item 2 (PLAN 8.2)
  g_star = 0.05,                                  # L4 RMSE route (PLAN 8.2, P4; note 7.3)
  g_cross = 0.025,                                # L4 RMSE route crossing item (V15; g_star / 2)
  n_boot = 10000L, conf = 0.95,                   # note 8
  judged_levels = c("lit1", "lit2", "lit3"),      # note 5
  judged_arm = "oracle",                          # PLAN 3 (P1 = B5), 8.2 D4
  distances = 0:2,
  zero_tol = 1e-12,
  class_tol = 1e-9,                               # wavelength class at the log middle (note 5.1; D3 F5)
  method = "karst"                                # the level rule uses KARST fits only (note 9.3; D3 F7)
)

# Condition groups (note 4). Every development condition of D4 is in exactly one group.
km_groups <- c("ctrl", "flat", "global", "patchy", "variants", "chr", "ctx", "iso", "fpure", "fmix")

# The groups in which each level is judged (note 4.2). The other groups are shown beside.
km_level_groups <- list(
  L1 = c("patchy", "chr", "ctx", "iso"),
  L2 = "chr",
  L3 = "patchy",
  L4 = c("patchy", "chr", "ctx", "iso")
)

# Variant names of a fit record (note 9.2).
km_variants <- c("default", "B7b",
                 "O-L1", "O-L1+B7b", "O-L2", "O-L2+B7b", "O-L3", "O-L3+B7b", "O-L4", "O-L4+B7b",
                 "O-all", "O-all+B7b")

# Group of a condition id (DESIGN.md 2; design/tables/conditions.tsv). NA for a condition with no
# development half (T, S, M-X) or an unknown id.
km_group_of <- function(condition_id) {
  c <- as.character(condition_id)
  out <- rep(NA_character_, length(c))
  out[grepl("^G-w(0p2|0p4|0p8|1p6)$", c)] <- "ctrl"
  out[c == "N-flat"] <- "flat"
  out[grepl("^MG-J[234]-global$", c)] <- "global"
  out[grepl("^MG-J[234]-P[248]-[gs]$", c)] <- "patchy"
  out[c %in% c("MG-cont-P4-g", "MG-J3-P4-g-eqh", "MG-J3-P4-g-match")] <- "variants"
  out[grepl("^MD-(G0p8|J3P4g)-chr-(x1p3|x2)$", c)] <- "chr"
  out[grepl("^MD-(G0p8|J3P4g)-ctx-(x1p3|x2)$", c)] <- "ctx"
  out[grepl("^MD-(G0p8|J3P4g)-iso-(x1p3|x2)$", c)] <- "iso"
  out[grepl("^MF-[AEDPK]-c[12]$", c)] <- "fpure"
  out[grepl("^MF-[AEDPK]-P4-[gs]$", c)] <- "fmix"
  out
}

# ---- 1. Small helpers ------------------------------------------------------------------------------

# Seed of an identity key: the first 8 hexadecimal digits of SHA-256 of "karst_next|<key>", modulo
# 2^31 - 1 (the formula of kn_seed, [S6]). The key must hold no path.
km_seed <- function(key) {
  stopifnot(is.character(key), length(key) == 1L, !grepl("/", key, fixed = TRUE))
  h <- digest::digest(enc2utf8(paste0("karst_next|", key)), algo = "sha256", serialize = FALSE)
  v <- strtoi(substr(h, 1L, 4L), 16L) * 65536 + strtoi(substr(h, 5L, 8L), 16L)
  as.integer(v %% 2147483647)
}

# [S1] Karyotype labels "c1.c2.....c22" to an integer-valued matrix and back.
km_parse_karyotypes <- function(labels) {
  parts <- strsplit(as.character(labels), ".", fixed = TRUE)
  n_chr <- lengths(parts)
  if (length(unique(n_chr)) != 1L) stop("Karyotype labels have inconsistent dimensions.", call. = FALSE)
  matrix(as.numeric(unlist(parts, use.names = FALSE)), ncol = n_chr[[1L]], byrow = TRUE,
         dimnames = list(as.character(labels), NULL))
}
km_format_karyotypes <- function(karyotypes) {
  karyotypes <- as.matrix(karyotypes)
  do.call(paste, c(as.data.frame(karyotypes), sep = "."))
}

# [S2] Area under the curve of `score` for `positive` against the rest (ties count one half).
km_auc <- function(score, positive) {
  ok <- is.finite(score) & !is.na(positive)
  score <- score[ok]
  positive <- positive[ok]
  n_pos <- sum(positive)
  n_neg <- sum(!positive)
  if (n_pos == 0L || n_neg == 0L) return(NA_real_)
  (sum(rank(score)[positive]) - n_pos * (n_pos + 1) / 2) / (n_pos * n_neg)
}

# [S2]
km_safe_cor <- function(x, y, method) {
  if (length(x) < 3L || stats::sd(x) == 0 || stats::sd(y) == 0) return(NA_real_)
  stats::cor(x, y, method = method)
}

# [S2] A prediction that is the same everywhere (a flat answer) has rank correlation 0, not NA.
km_rank_correlation <- function(prediction, truth) {
  if (length(prediction) >= 3L && stats::sd(prediction) == 0 && stats::sd(truth) > 0) return(0)
  km_safe_cor(prediction, truth, "spearman")
}

# [S2] Reference weights: count-weighted over observed karyotypes with at least `min_count` cells
# summed over the two time points; all observed karyotypes when none reaches it.
km_reference_weights <- function(nodes, min_count = 5) {
  total <- nodes$count_t0 + nodes$count_t1
  eligible <- nodes$distance == 0L & total >= min_count
  if (!any(eligible)) eligible <- nodes$distance == 0L
  weights <- ifelse(eligible, total, 0)
  weights / sum(weights)
}

# ---- 2. Input contract checks (note 9) ---------------------------------------------------------------

km_truth_node_fields <- c("karyotype", "distance", "count_t0", "count_t1", "in_benchmark", "partner",
                          "fitness", "rate", "multiplier", "dominant")
km_truth_fields <- c("dataset_id", "base_id", "condition_id", "rate_level", "generator", "design_id",
                     "truth_valid", "component_class", "patches_crossed", "nodes")

# Stops with a message when `truth` does not hold what note 9.1 asks for.
km_check_truth <- function(truth) {
  miss <- setdiff(km_truth_fields, names(truth))
  if (length(miss)) stop("The truth object lacks: ", paste(miss, collapse = ", "), call. = FALSE)
  nodes <- truth$nodes
  miss <- setdiff(km_truth_node_fields, names(nodes))
  if (length(miss)) stop("The truth nodes lack: ", paste(miss, collapse = ", "), call. = FALSE)
  if (anyDuplicated(nodes$karyotype)) stop("The truth nodes repeat a karyotype.", call. = FALSE)
  if (!all(nodes$distance %in% 0:2)) stop("Node distances must be 0, 1 or 2.", call. = FALSE)
  observed <- (nodes$count_t0 + nodes$count_t1) > 0
  if (!identical(observed, nodes$distance == 0L)) {
    stop("A node has distance 0 exactly when it has a cell at some time point.", call. = FALSE)
  }
  if (any(nodes$partner & nodes$in_benchmark)) stop("A partner node is not a benchmark node.", call. = FALSE)
  if (any(!nodes$partner & !nodes$in_benchmark)) stop("Every node is a benchmark node or a partner.", call. = FALSE)
  if (any(nodes$partner & nodes$distance != 1L)) stop("Partner nodes are one step from the observed set.", call. = FALSE)
  pos <- is.finite(nodes$fitness) & nodes$fitness > 0
  if (any(pos != is.finite(nodes$rate))) stop("`rate` is finite exactly where fitness > 0.", call. = FALSE)
  if (any(!is.na(nodes$dominant)) && is.null(truth$component_class)) {
    stop("Nodes have a dominant component but `component_class` is NULL.", call. = FALSE)
  }
  invisible(TRUE)
}

# Stops unless `prediction` has karyotype, fitness and sd (sd may be NA).
km_check_prediction <- function(prediction) {
  miss <- setdiff(c("karyotype", "fitness", "sd"), names(prediction))
  if (length(miss)) stop("The prediction lacks: ", paste(miss, collapse = ", "), call. = FALSE)
  if (anyDuplicated(as.character(prediction$karyotype))) stop("The prediction repeats a karyotype.", call. = FALSE)
  invisible(TRUE)
}

# ---- 3. Strata labels (note 5) -------------------------------------------------------------------

# Class of each component of a mixture (note 5.1). `ruggedness`: one positive number per component,
# larger = more rugged (GRF component: 1 / wavelength; M-F component: its index, 1 smooth, 2 rugged).
# A component is "rugged" when log(ruggedness) is at least the middle of the smallest and largest
# log ruggedness, else "smooth". "At" is taken with a tolerance of 1e-9 (D3 F5): the middle component
# of {0.2, 0.4, 0.8} lies exactly on the log middle, and rounding must not decide its class.
# All equal (within 1e-9 relative): NA (no class).
km_component_class <- function(ruggedness) {
  r <- as.numeric(ruggedness)
  stopifnot(length(r) >= 1L, all(is.finite(r)), all(r > 0))
  if (max(r) <= min(r) * (1 + 1e-9)) return(rep(NA_character_, length(r)))
  mid <- (log(min(r)) + log(max(r))) / 2
  ifelse(log(r) >= mid - km_rules$class_tol, "rugged", "smooth")
}

# Stratum of an edge by dominant component: "border" when its ends have different dominant
# components; else the class of the shared component ("rugged" or "smooth"); "single" when the
# landscape has no softmax gate (dominant NA) or the component has no class.
km_edge_dom_stratum <- function(dom_lo, dom_hi, component_class) {
  out <- rep("single", length(dom_lo))
  gated <- !is.na(dom_lo) & !is.na(dom_hi)
  if (!any(gated)) return(out)
  border <- gated & dom_lo != dom_hi
  out[border] <- "border"
  same <- gated & !border
  cls <- component_class[dom_lo[same]]
  out[same] <- ifelse(is.na(cls), "single", cls)
  out
}

# Stratum of a data set by patches crossed (DEFINITION.md 9.7): "1", "2+", or "no gate".
km_patches_stratum <- function(patches_crossed) {
  p <- as.numeric(patches_crossed)
  ifelse(is.na(p), "no gate", ifelse(p >= 2, "2+", "1"))
}

# ---- 4. Edge table (note 3) -----------------------------------------------------------------------

# [S4] Pairs of nodes one copy apart (lo = k, hi = k + one copy of `chromosome`) with at least one
# observed end (distance 0). Returns lo, hi (row indices of `nodes`) and chromosome.
km_edges <- function(nodes) {
  k <- km_parse_karyotypes(nodes$karyotype)
  index_of <- stats::setNames(seq_len(nrow(nodes)), nodes$karyotype)
  rows <- lapply(seq_len(ncol(k)), function(chr) {
    moved <- k
    moved[, chr] <- moved[, chr] + 1
    up <- index_of[km_format_karyotypes(moved)]
    keep <- which(!is.na(up))
    data.frame(lo = keep, hi = unname(up[keep]), chromosome = rep(chr, length(keep)))
  })
  e <- do.call(rbind, rows)
  observed <- nodes$distance == 0L
  e <- e[observed[e$lo] | observed[e$hi], , drop = FALSE]
  rownames(e) <- NULL
  e
}

# Large-step threshold (note 3.1; DEFINITION.md 8): max(3 x median |dr|, 0.005 per day) over the
# base edges with dr present. NA when there is no such edge.
km_theta <- function(dr, factor = km_rules$theta_factor, floor = km_rules$theta_floor) {
  d <- abs(dr[is.finite(dr)])
  if (!length(d)) return(NA_real_)
  max(factor * stats::median(d), floor)
}

# The truth side of a data set's edge table (note 3). One row per edge with at least one observed
# end. Columns: lo, hi (labels), lo_i, hi_i (node rows), chromosome, lo_observed, hi_observed,
# n_observed, both_observed, base (both ends benchmark nodes), dr (true rate hi - lo; NA when an end
# has f <= 0), large, event (the ends have different driver multipliers), border, dom_stratum.
# Attributes: theta, n_edges_nonpositive (edges left out because an end has f <= 0).
km_edge_truth <- function(truth) {
  km_check_truth(truth)
  nodes <- truth$nodes
  e <- km_edges(nodes)
  observed <- nodes$distance == 0L
  out <- data.frame(lo = nodes$karyotype[e$lo], hi = nodes$karyotype[e$hi], lo_i = e$lo, hi_i = e$hi,
                    chromosome = e$chromosome, stringsAsFactors = FALSE)
  out$lo_observed <- observed[e$lo]
  out$hi_observed <- observed[e$hi]
  out$n_observed <- out$lo_observed + out$hi_observed
  out$both_observed <- out$n_observed == 2L
  out$base <- nodes$in_benchmark[e$lo] & nodes$in_benchmark[e$hi]
  out$dr <- nodes$rate[e$hi] - nodes$rate[e$lo]
  theta <- km_theta(out$dr[out$base])
  out$large <- if (is.finite(theta)) abs(out$dr) >= theta else NA
  out$large[!is.finite(out$dr)] <- NA
  out$event <- nodes$multiplier[e$lo] != nodes$multiplier[e$hi]
  out$border <- !is.na(nodes$dominant[e$lo]) & !is.na(nodes$dominant[e$hi]) &
    nodes$dominant[e$lo] != nodes$dominant[e$hi]
  out$dom_stratum <- km_edge_dom_stratum(nodes$dominant[e$lo], nodes$dominant[e$hi], truth$component_class)
  attr(out, "theta") <- theta
  attr(out, "n_edges_nonpositive") <- sum(!is.finite(out$dr))
  out
}

# [S4] Predicted difference hi - lo; NA where an end has no finite prediction.
km_edge_dp <- function(edges, prediction) {
  if (is.null(prediction)) return(rep(NA_real_, nrow(edges)))
  fitness <- stats::setNames(as.numeric(prediction$fitness), as.character(prediction$karyotype))
  d <- unname(fitness[edges$hi] - fitness[edges$lo])
  d[!is.finite(d)] <- NA_real_
  d
}

# ---- 5. Edge measures (note 3) ---------------------------------------------------------------------

# [S4] Recovery sum(dp dr) / sum(dr^2) over the edges where both are finite. NA below `min_edges`
# such edges or when sum(dr^2) = 0. Returns c(value, n_edges).
km_recovery <- function(dp, dr, min_edges = km_rules$min_edges) {
  ok <- is.finite(dp) & is.finite(dr)
  n <- sum(ok)
  denominator <- sum(dr[ok]^2)
  value <- if (n >= min_edges && denominator > 0) sum(dp[ok] * dr[ok]) / denominator else NA_real_
  c(value = value, n_edges = n)
}

# R-large in the three edge sets (note 3.2) and R-event (event edges, all; beside). Returns a data
# frame: version (all, obs, unobs, event), value, n_edges.
km_r_large <- function(edges, dp) {
  large <- edges$large %in% TRUE
  sets <- list(all = large, obs = large & edges$both_observed, unobs = large & edges$n_observed == 1L,
               event = edges$event %in% TRUE)
  do.call(rbind, lapply(names(sets), function(v) {
    r <- km_recovery(dp[sets[[v]]], edges$dr[sets[[v]]])
    data.frame(version = v, value = r[["value"]], n_edges = r[["n_edges"]], stringsAsFactors = FALSE)
  }))
}

# R-large (all large edges) within each stratum value of `by` (note 5). Returns stratum, value, n_edges.
km_r_large_by <- function(edges, dp, by = "dom_stratum", levels = c("rugged", "smooth", "border", "single")) {
  s <- edges[[by]]
  do.call(rbind, lapply(levels, function(l) {
    use <- (edges$large %in% TRUE) & s == l
    r <- km_recovery(dp[use], edges$dr[use])
    data.frame(stratum = l, value = r[["value"]], n_edges = r[["n_edges"]], stringsAsFactors = FALSE)
  }))
}

# R-small (note 3.3): edge RMSE / edge RMSE of predicting zero, over the base edges that are not
# large. NA below `min_edges` edges or when every such dr is 0.
km_r_small <- function(edges, dp, min_edges = km_rules$min_edges) {
  use <- edges$base & (edges$large %in% FALSE) & is.finite(dp) & is.finite(edges$dr)
  n <- sum(use)
  rmse <- if (n) sqrt(mean((dp[use] - edges$dr[use])^2)) else NA_real_
  rmse_zero <- if (n) sqrt(mean(edges$dr[use]^2)) else NA_real_
  value <- if (n >= min_edges && isTRUE(rmse_zero > 0)) rmse / rmse_zero else NA_real_
  c(value = value, edge_rmse = rmse, edge_rmse_zero = rmse_zero, n_edges = n)
}

# Detection (note 3.4). AUC of |dp| for large against other edges (all edges of the table); the call
# rule: an edge is called large when |dp| >= theta_p = max(3 x median |dp| over the base edges, 0.005);
# precision, recall; the share of base edges called (used by N-d) and the true share beside.
km_detection <- function(edges, dp, rules = km_rules) {
  use <- is.finite(dp) & is.finite(edges$dr) & !is.na(edges$large)
  large <- edges$large %in% TRUE
  n_large <- sum(use & large)
  n_other <- sum(use & !large)
  auc <- if (n_large >= rules$min_edges && n_other >= rules$min_edges) km_auc(abs(dp[use]), large[use]) else NA_real_
  base_dp <- abs(dp[edges$base & is.finite(dp)])
  theta_p <- if (length(base_dp)) max(rules$call_factor * stats::median(base_dp), rules$call_floor) else NA_real_
  called <- is.finite(dp) & is.finite(theta_p) & abs(dp) >= theta_p
  n_called <- sum(use & called)
  tp <- sum(use & called & large)
  base_use <- use & edges$base
  c(auc = auc, theta_p = theta_p, n_large = n_large, n_other = n_other, n_called = n_called,
    precision = if (n_called >= rules$min_called) tp / n_called else NA_real_,
    recall = if (n_large >= rules$min_edges) tp / n_large else NA_real_,
    share_called_base = if (sum(base_use) >= rules$min_edges) mean(called[base_use]) else NA_real_,
    share_large_base = if (sum(base_use) >= rules$min_edges) mean(large[base_use]) else NA_real_)
}

# ---- 6. Whole-landscape measures (note 3.5) ----------------------------------------------------------

# [S2], [S3] The benchmark scorer on the benchmark nodes, by distance 0, 1, 2, after leaving out the
# karyotypes with f <= 0 (counted). Truth and prediction are centred with the same reference weights;
# a karyotype without a finite prediction is scored as relative fitness 0; a fit without a
# prediction for every reference karyotype is scored as 0 everywhere ([S2]). Coverage: share of
# karyotypes with an interval whose 95% normal interval (prediction +- 1.96 sd) holds the truth.
# A statistic at a distance with fewer than `min_nodes` karyotypes (coverage: with an interval) is NA.
# Edge scores of the scorer (D3 F6; for N-b and N-d): every pair of these karyotypes one copy apart,
# at the distance of its farther end; edge RMSE, edge RMSE of predicting zero, their ratio, and the
# sign accuracy over the edges whose true difference is not 0. Fewer than `min_edges` edges
# (sign accuracy: informative edges) give NA.
# Returns one row per distance: distance, n_nodes, prediction_fraction, interval_fraction, rmse,
# rmse_zero, rmse_rel_zero, spearman, coverage95, n_edges, edge_rmse, edge_rmse_zero,
# edge_rmse_rel_zero, edge_sign_accuracy, left_out_nonpositive.
km_whole_landscape <- function(nodes, prediction, rules = km_rules) {
  nodes <- nodes[nodes$in_benchmark, , drop = FALSE]
  keep <- is.finite(nodes$rate)
  left_out <- sum(!keep)
  nodes <- nodes[keep, , drop = FALSE]
  empty <- data.frame(distance = rules$distances, n_nodes = 0L, prediction_fraction = NA_real_,
                      interval_fraction = NA_real_, rmse = NA_real_, rmse_zero = NA_real_,
                      rmse_rel_zero = NA_real_, spearman = NA_real_, coverage95 = NA_real_,
                      n_edges = 0L, edge_rmse = NA_real_, edge_rmse_zero = NA_real_, edge_rmse_rel_zero = NA_real_,
                      edge_sign_accuracy = NA_real_, left_out_nonpositive = left_out)
  if (!nrow(nodes) || !any(nodes$distance == 0L)) return(empty)
  weights <- km_reference_weights(nodes)
  if (is.null(prediction)) prediction <- data.frame(karyotype = character(0), fitness = numeric(0), sd = numeric(0))
  m <- match(nodes$karyotype, as.character(prediction$karyotype))
  fitness <- as.numeric(prediction$fitness)[m]
  fitness_sd <- as.numeric(prediction$sd)[m]
  available <- is.finite(fitness)
  reference_ok <- all(available[weights > 0])
  truth_rel <- nodes$rate - sum(weights * nodes$rate)
  if (reference_ok) {
    pred_rel <- fitness - sum((weights * fitness)[weights > 0])
    pred_rel[!available] <- 0
  } else {
    pred_rel <- rep(0, nrow(nodes))
    available[] <- FALSE
  }
  has_sd <- available & is.finite(fitness_sd) & fitness_sd > 0
  half <- stats::qnorm(0.975) * fitness_sd
  # [S2] one-step moves: parent one copy below, child one copy above; distance of the farther end
  k <- km_parse_karyotypes(nodes$karyotype)
  index_of <- stats::setNames(seq_len(nrow(nodes)), nodes$karyotype)
  e <- do.call(rbind, lapply(seq_len(ncol(k)), function(chr) {
    moved <- k
    moved[, chr] <- moved[, chr] + 1
    child <- index_of[km_format_karyotypes(moved)]
    keep <- which(!is.na(child))
    cbind(from = keep, to = unname(child[keep]))
  }))
  edge_distance <- pmax(nodes$distance[e[, "from"]], nodes$distance[e[, "to"]])
  edge_truth <- truth_rel[e[, "to"]] - truth_rel[e[, "from"]]
  edge_pred <- pred_rel[e[, "to"]] - pred_rel[e[, "from"]]
  do.call(rbind, lapply(rules$distances, function(d) {
    use <- nodes$distance == d
    n <- sum(use)
    row <- empty[empty$distance == d, , drop = FALSE]
    row$n_nodes <- n
    if (n == 0L) return(row)
    t <- truth_rel[use]
    p <- pred_rel[use]
    s_ok <- has_sd[use]
    row$prediction_fraction <- mean(available[use])
    row$interval_fraction <- mean(s_ok)
    if (n >= rules$min_nodes) {
      row$rmse <- sqrt(mean((p - t)^2))
      row$rmse_zero <- sqrt(mean(t^2))
      row$rmse_rel_zero <- if (row$rmse_zero > 0) row$rmse / row$rmse_zero else NA_real_
      row$spearman <- km_rank_correlation(p, t)
    }
    if (sum(s_ok) >= rules$min_nodes) {
      lo <- (p - half[use])[s_ok]
      hi <- (p + half[use])[s_ok]
      row$coverage95 <- mean(t[s_ok] >= lo & t[s_ok] <= hi)
    }
    eu <- edge_distance == d
    row$n_edges <- sum(eu)
    if (sum(eu) >= rules$min_edges) {
      row$edge_rmse <- sqrt(mean((edge_pred[eu] - edge_truth[eu])^2))
      row$edge_rmse_zero <- sqrt(mean(edge_truth[eu]^2))
      row$edge_rmse_rel_zero <- if (row$edge_rmse_zero > 0) row$edge_rmse / row$edge_rmse_zero else NA_real_
    }
    informative <- eu & edge_truth != 0
    if (sum(informative) >= rules$min_edges) {
      row$edge_sign_accuracy <- mean(sign(edge_pred[informative]) == sign(edge_truth[informative]))
    }
    row
  }))
}

# ---- 7. All measures of one fit (note 3, 5) -------------------------------------------------------------

# One-row data frame with every per-fit measure of note 3 for one fit on one data set. `edges` may be
# given (km_edge_truth(truth), computed once per data set). A NULL prediction (a fit with a recorded
# error) is not scored here: the caller records its status, and the data set leaves the paired
# comparisons (note 7.1).
km_fit_measures <- function(truth, prediction, edges = km_edge_truth(truth)) {
  km_check_prediction(prediction)
  dp <- km_edge_dp(edges, prediction)
  rl <- km_r_large(edges, dp)
  by <- km_r_large_by(edges, dp)
  rs <- km_r_small(edges, dp)
  de <- km_detection(edges, dp)
  wl <- km_whole_landscape(truth$nodes, prediction)
  out <- data.frame(dataset_id = truth$dataset_id, theta = attr(edges, "theta"), n_edges = nrow(edges),
                    n_edges_base = sum(edges$base), n_edges_nonpositive = attr(edges, "n_edges_nonpositive"),
                    stringsAsFactors = FALSE)
  for (i in seq_len(nrow(rl))) {
    out[[paste0("r_large_", rl$version[i])]] <- rl$value[i]
    out[[paste0("n_large_", rl$version[i])]] <- rl$n_edges[i]
  }
  # D3 F14: how many of the large edges R-large (all) uses are partner edges (chosen with the truth)
  out$n_large_partner <- sum((edges$large %in% TRUE) & !edges$base & is.finite(dp) & is.finite(edges$dr))
  for (i in seq_len(nrow(by))) {
    out[[paste0("r_large_dom_", by$stratum[i])]] <- by$value[i]
    out[[paste0("n_large_dom_", by$stratum[i])]] <- by$n_edges[i]
  }
  out$r_small <- rs[["value"]]
  out$n_small <- rs[["n_edges"]]
  for (nm in names(de)) out[[paste0("det_", nm)]] <- de[[nm]]
  for (i in seq_len(nrow(wl))) {
    d <- wl$distance[i]
    for (nm in c("n_nodes", "rmse", "rmse_zero", "rmse_rel_zero", "spearman", "coverage95", "interval_fraction",
                 "prediction_fraction", "n_edges", "edge_rmse", "edge_rmse_zero", "edge_rmse_rel_zero",
                 "edge_sign_accuracy")) {
      out[[paste0(nm, "_d", d)]] <- wl[[nm]][i]
    }
  }
  out$left_out_nonpositive <- wl$left_out_nonpositive[1L]
  out
}

# Labels of a data set for the strata of note 5.
km_dataset_strata <- function(truth) {
  data.frame(dataset_id = truth$dataset_id, base_id = truth$base_id, condition_id = truth$condition_id,
             group = km_group_of(truth$condition_id), rate_level = truth$rate_level,
             generator = truth$generator, design_id = truth$design_id,
             patches = km_patches_stratum(truth$patches_crossed), truth_valid = isTRUE(truth$truth_valid),
             stringsAsFactors = FALSE)
}

# ---- 8. Pairing, evaluable, fit health (note 7.1, 7.2) ------------------------------------------------

# Paired comparison of variant `a` against variant `b` on `value`, one row per data set (note 7.1).
# `stats`: one row per fit with dataset_id, base_id, condition_id, rate_level, arm, variant, status
# ("ok" or "error"), truth_valid and the measure column `value`. Rows of other variants are ignored.
# type "difference": a - b; type "rmse_gain": 1 - a / b (NA when b <= 0).
# A data set is evaluable when its truth is valid, both fits exist with status "ok", and both values
# are finite. `reason` says why a data set is not: missing_both, truth_invalid, missing_a, missing_b,
# error_a, error_b, value_na (checked in this order). Any status other than "ok" (NA included) is an
# error.
# `planned` (optional; D3 F8): data frame with dataset_id and base_id of the data sets planned for
# this pair. A planned data set with no record of either variant is a row with reason missing_both,
# so that it is counted in the cell.
km_pair <- function(stats, a, b, value, type = c("difference", "rmse_gain"), planned = NULL) {
  type <- match.arg(type)
  need <- c("dataset_id", "base_id", "variant", "status", "truth_valid", value)
  miss <- setdiff(need, names(stats))
  if (length(miss)) stop("The fit statistics lack: ", paste(miss, collapse = ", "), call. = FALSE)
  sa <- stats[stats$variant == a, , drop = FALSE]
  sb <- stats[stats$variant == b, , drop = FALSE]
  if (anyDuplicated(sa$dataset_id) || anyDuplicated(sb$dataset_id)) {
    stop("One fit per data set and variant is expected in a paired comparison.", call. = FALSE)
  }
  ids <- sort(unique(c(sa$dataset_id, sb$dataset_id, if (!is.null(planned)) planned$dataset_id)))
  if (!length(ids)) {
    return(data.frame(dataset_id = character(0), base_id = character(0), value_a = numeric(0),
                      value_b = numeric(0), paired = numeric(0), evaluable = logical(0), reason = character(0),
                      stringsAsFactors = FALSE))
  }
  ia <- match(ids, sa$dataset_id)
  ib <- match(ids, sb$dataset_id)
  base_id <- ifelse(!is.na(ia), as.character(sa$base_id[ia]), as.character(sb$base_id[ib]))
  if (!is.null(planned)) {
    none <- is.na(ia) & is.na(ib)
    base_id[none] <- as.character(planned$base_id[match(ids[none], planned$dataset_id)])
  }
  tv <- ifelse(!is.na(ia), sa$truth_valid[ia] %in% TRUE, sb$truth_valid[ib] %in% TRUE)
  va <- if (length(ia)) as.numeric(sa[[value]][ia]) else numeric(0)
  vb <- as.numeric(sb[[value]][ib])
  st_a <- as.character(sa$status[ia])
  st_b <- as.character(sb$status[ib])
  reason <- ifelse(is.na(ia) & is.na(ib), "missing_both",
            ifelse(!tv, "truth_invalid",
            ifelse(is.na(ia), "missing_a",
            ifelse(is.na(ib), "missing_b",
            ifelse(!(st_a %in% "ok"), "error_a",
            ifelse(!(st_b %in% "ok"), "error_b",
            ifelse(!is.finite(va) | !is.finite(vb), "value_na", "")))))))
  evaluable <- reason == ""
  paired <- rep(NA_real_, length(ids))
  if (type == "difference") {
    paired[evaluable] <- va[evaluable] - vb[evaluable]
  } else {
    ok <- evaluable & vb > 0
    paired[ok] <- 1 - va[ok] / vb[ok]
    reason[evaluable & !ok] <- "value_na"
    evaluable <- evaluable & ok
  }
  data.frame(dataset_id = ids, base_id = base_id, value_a = va, value_b = vb, paired = paired,
             evaluable = evaluable, reason = reason, stringsAsFactors = FALSE)
}

# Fit health (note 7.2): counts of fit records by rate level, arm, method and variant. `records`: one
# row per fit with rate_level, arm, method, variant, status ("ok" / "error") and, if present,
# convergence (code) and seconds. `planned` (optional): the same key columns, one row per planned
# fit; planned fits without a record are counted as missing (they count towards the 5% stop rule, a
# recorded error does not).
km_fit_health <- function(records, planned = NULL) {
  keys <- c("rate_level", "arm", "method", "variant")
  miss <- setdiff(c(keys, "status"), names(records))
  if (length(miss)) stop("The fit records lack: ", paste(miss, collapse = ", "), call. = FALSE)
  key_of <- function(x) do.call(paste, c(x[keys], sep = "\r"))
  rk <- key_of(records)
  all_keys <- unique(c(rk, if (!is.null(planned)) key_of(planned)))
  do.call(rbind, lapply(sort(all_keys), function(k) {
    r <- records[rk == k, , drop = FALSE]
    parts <- strsplit(k, "\r", fixed = TRUE)[[1L]]
    n_planned <- if (!is.null(planned)) sum(key_of(planned) == k) else NA_integer_
    conv <- if ("convergence" %in% names(r)) r$convergence else rep(NA, nrow(r))
    secs <- if ("seconds" %in% names(r)) r$seconds else rep(NA_real_, nrow(r))
    n_ok <- sum(r$status == "ok")
    n_error <- sum(r$status == "error")
    data.frame(rate_level = parts[1L], arm = parts[2L], method = parts[3L], variant = parts[4L],
               n_planned = n_planned, n_records = nrow(r), n_missing = if (is.na(n_planned)) NA_integer_ else n_planned - nrow(r),
               n_ok = n_ok, n_error = n_error, share_error = if (nrow(r)) n_error / nrow(r) else NA_real_,
               n_code1 = sum(conv %in% 1), share_code1 = if (n_ok) sum(conv[r$status == "ok"] %in% 1) / n_ok else NA_real_,
               median_seconds = if (any(is.finite(secs))) stats::median(secs[is.finite(secs)]) else NA_real_,
               stringsAsFactors = FALSE)
  }))
}

# ---- 9. Base-landscape summaries and bootstrap (note 8) ------------------------------------------------

# [S5] Per base landscape, the mean of the finite per-data-set values; and the number of them.
km_landscape_means <- function(base_id, value) {
  ok <- is.finite(value)
  if (!any(ok)) return(data.frame(base_id = character(0), value = numeric(0), n_datasets = integer(0)))
  b <- as.character(base_id[ok])
  v <- value[ok]
  ids <- sort(unique(b), method = "radix")
  data.frame(base_id = ids, value = as.numeric(tapply(v, b, mean)[ids]), n_datasets = as.integer(table(b)[ids]),
             stringsAsFactors = FALSE)
}

# [S5] Median over base landscapes with a percentile interval from `n_boot` resamples of the base
# landscapes. The seed is km_seed(key). The values are sorted by base_id first (radix order, which
# does not depend on the locale; D3 F17), so the result does not depend on the input order. The caller's random-number state is restored on exit.
km_boot_median <- function(base_id, value, key, n_boot = km_rules$n_boot, conf = km_rules$conf) {
  o <- order(as.character(base_id), method = "radix")
  v <- as.numeric(value)[o]
  v <- v[is.finite(v)]
  n <- length(v)
  if (!n) return(c(median = NA_real_, ci_low = NA_real_, ci_high = NA_real_, n_base = 0))
  had_seed <- exists(".Random.seed", envir = globalenv(), inherits = FALSE)
  old_seed <- if (had_seed) get(".Random.seed", envir = globalenv(), inherits = FALSE) else NULL
  old_kind <- RNGkind()
  on.exit({
    do.call(RNGkind, as.list(old_kind))
    if (had_seed) assign(".Random.seed", old_seed, envir = globalenv()) else
      if (exists(".Random.seed", envir = globalenv(), inherits = FALSE)) rm(".Random.seed", envir = globalenv())
  }, add = TRUE)
  RNGkind("Mersenne-Twister", "Inversion", "Rejection")
  set.seed(km_seed(key))
  draws <- matrix(v[sample.int(n, n * n_boot, replace = TRUE)], nrow = n_boot)
  boot <- if (requireNamespace("matrixStats", quietly = TRUE)) matrixStats::rowMedians(draws) else
    apply(draws, 1L, stats::median)
  alpha <- (1 - conf) / 2
  q <- stats::quantile(boot, c(alpha, 1 - alpha), names = FALSE)
  c(median = stats::median(v), ci_low = q[[1L]], ci_high = q[[2L]], n_base = n)
}

# A cell (note 8): per-data-set values -> base-landscape means -> median with its interval. Shown
# only with at least `min_base_statistic` base landscapes; flagged `few` below `few_base`.
km_cell <- function(base_id, value, key, rules = km_rules) {
  lm <- km_landscape_means(base_id, value)
  n_base <- nrow(lm)
  n_ds <- sum(lm$n_datasets)
  out <- data.frame(key = key, n_datasets = n_ds, n_base = n_base, median = NA_real_, ci_low = NA_real_,
                    ci_high = NA_real_, few = n_base < rules$few_base, stringsAsFactors = FALSE)
  if (n_base >= rules$min_base_statistic) {
    b <- km_boot_median(lm$base_id, lm$value, key, rules$n_boot, rules$conf)
    out$median <- b[["median"]]
    out$ci_low <- b[["ci_low"]]
    out$ci_high <- b[["ci_high"]]
  }
  out
}

# ---- 10. The level rule (note 7.3) ---------------------------------------------------------------

# Rows of `stats` that a criterion of the level rule may use (note 5): oracle arm, rate levels lit1 to
# lit3. lit4 and r1 never enter a criterion. A row filed with arm "both" (design/RECORD_SPEC.md 1: one
# run that serves both arms) counts for the oracle arm.
km_judged_rows <- function(stats, rules = km_rules) {
  stats[stats$arm %in% c(rules$judged_arm, "both") & stats$rate_level %in% rules$judged_levels, , drop = FALSE]
}

# Rows of a rate set shown beside (note 5): "lit1", "lit2", "lit3" one at a time (oracle arm, or
# "both"); "r1" (the r1 runs are the same in both arms; one record per data set and variant is kept:
# the oracle arm's, else "both", else the default arm's).
km_beside_rows <- function(stats, rate_set, rules = km_rules) {
  if (rate_set == "r1") {
    r <- stats[stats$rate_level == "r1", , drop = FALSE]
    pref <- match(r$arm, c(rules$judged_arm, "both"), nomatch = 3L)
    r <- r[order(pref, method = "radix"), , drop = FALSE]
    return(r[!duplicated(paste(r$dataset_id, r$variant, sep = "\r")), , drop = FALSE])
  }
  stopifnot(rate_set %in% rules$judged_levels)
  stats[stats$arm %in% c(rules$judged_arm, "both") & stats$rate_level == rate_set, , drop = FALSE]
}

# One criterion cell of the level rule. `kind`: "item1" (median >= gain_large and interval above 0),
# "item2" (median >= gain_cross), "rmse1" (median >= g_star and interval above 0), "rmse2"
# (median >= g_cross). Status "pass", "fail" or "not evaluable" (fewer than min_base_criterion base
# landscapes or min_datasets_criterion data sets with a paired value).
km_criterion_cell <- function(pairs, kind, key, rules = km_rules) {
  ev <- pairs[pairs$evaluable, , drop = FALSE]
  cell <- km_cell(ev$base_id, ev$paired, key, rules)
  cell$n_pairs_planned <- nrow(pairs)
  cell$n_not_evaluable <- sum(!pairs$evaluable)
  cell$n_error <- sum(pairs$reason %in% c("error_a", "error_b"))
  cell$n_missing <- sum(pairs$reason %in% c("missing_a", "missing_b", "missing_both"))
  enough <- cell$n_base >= rules$min_base_criterion && cell$n_datasets >= rules$min_datasets_criterion
  threshold <- switch(kind, item1 = rules$gain_large, item2 = rules$gain_cross,
                      rmse1 = rules$g_star, rmse2 = rules$g_cross)
  need_interval <- kind %in% c("item1", "rmse1")
  cell$threshold <- threshold
  cell$needs_interval_above_0 <- need_interval
  cell$status <- if (!enough) "not evaluable" else if (isTRUE(cell$median >= threshold) &&
                                                       (!need_interval || isTRUE(cell$ci_low > 0))) "pass" else "fail"
  cell
}

# The level rule of PLAN_Ver5 8.2 in computable form (note 7.3).
# `stats`: one row per fit (note 9.3) with dataset_id, base_id, condition_id, rate_level, arm, variant,
# status, truth_valid, r_large_all and rmse_d1; and `method` if the table holds more than one method
# (only rows with method == "karst" are used; D3 F7). The group is always derived from condition_id
# (km_group_of); a column `group` in the input is ignored (D3 F7).
# `planned` (optional; D3 F8): one row per planned fit with dataset_id, base_id, condition_id,
# rate_level, arm, variant (and method). A planned data set without a record of either variant of a
# pair is counted in the cell as "missing".
# Returns list(cells, verdict, n_rows_other_methods):
#   cells: one row per level x group x route x item x rate set: the pooled set "lit1-3" for every group
#          (D3 F4; Tao 2026-12-12) and the sets shown beside (lit1, lit2, lit3, r1). decides = TRUE only
#          for "lit1-3" in a group judged for the level; `judged_group` says whether the group is one.
#          Cells of a set whose variant a was not run (O-L2 outside chr) are left out, except the
#          judged ones;
#   verdict: one row per level: goes_on, the judged groups that passed each route, and, shown beside
#          and deciding nothing, the groups not judged whose pooled lit1-3 cells would have passed.
km_level_rule <- function(stats, rules = km_rules, level_groups = km_level_groups,
                          beside_sets = c("lit1", "lit2", "lit3", "r1"), planned = NULL) {
  n_other <- 0L
  if ("method" %in% names(stats)) {
    other <- !(stats$method %in% rules$method)
    n_other <- sum(other)
    stats <- stats[!other, , drop = FALSE]
  }
  stats$group <- km_group_of(stats$condition_id)
  if (!is.null(planned)) {
    need <- c("dataset_id", "base_id", "condition_id", "rate_level", "arm", "variant")
    miss <- setdiff(need, names(planned))
    if (length(miss)) stop("The planned fits lack: ", paste(miss, collapse = ", "), call. = FALSE)
    if ("method" %in% names(planned)) planned <- planned[planned$method %in% rules$method, , drop = FALSE]
    planned$group <- km_group_of(planned$condition_id)
  }
  pick <- function(x, set) if (set == "lit1-3") km_judged_rows(x, rules) else km_beside_rows(x, set, rules)
  routes <- function(level) {
    o <- paste0("O-", level)
    r <- list(rlarge = list(item1 = c(o, "default"), item2 = c(paste0(o, "+B7b"), "B7b"),
                            value = "r_large_all", type = "difference", kinds = c("item1", "item2")))
    if (level == "L4") {
      r$rmse <- list(item1 = c(o, "default"), item2 = c(paste0(o, "+B7b"), "B7b"),
                     value = "rmse_d1", type = "rmse_gain", kinds = c("rmse1", "rmse2"))
    }
    r
  }
  cells <- list()
  for (level in names(level_groups)) {
    for (group in km_groups) {
      judged_group <- group %in% level_groups[[level]]
      for (route_name in names(routes(level))) {
        route <- routes(level)[[route_name]]
        for (set in c("lit1-3", beside_sets)) {
          rows <- pick(stats, set)
          rows <- rows[rows$group %in% group, , drop = FALSE]
          prow <- if (!is.null(planned)) {
            p <- pick(planned, set)
            p[p$group %in% group, , drop = FALSE]
          } else NULL
          run_a <- any(rows$variant == route$item1[1L]) || (!is.null(prow) && any(prow$variant == route$item1[1L]))
          # A cell that decides nothing is skipped when the variant was not run there (O-L2 outside chr).
          if (!(judged_group && set == "lit1-3") && !run_a) next
          for (i in 1:2) {
            v <- route[[paste0("item", i)]]
            kind <- route$kinds[i]
            key <- paste("d1", "level_rule", level, group, route_name, kind, set, sep = "|")
            pl <- if (!is.null(prow)) {
              q <- prow[prow$variant %in% v, c("dataset_id", "base_id"), drop = FALSE]
              q[!duplicated(q$dataset_id), , drop = FALSE]
            } else NULL
            pairs <- km_pair(rows, v[1L], v[2L], route$value, route$type, planned = pl)
            cell <- km_criterion_cell(pairs, kind, key, rules)
            cells[[length(cells) + 1L]] <- data.frame(
              level = level, group = group, route = route_name, item = kind, rate_set = set,
              variant_a = v[1L], variant_b = v[2L], value = route$value, judged_group = judged_group,
              decides = judged_group && set == "lit1-3", cell, stringsAsFactors = FALSE)
          }
        }
      }
    }
  }
  cells <- do.call(rbind, cells)
  rownames(cells) <- NULL
  route_pass <- function(d, route_name) {
    x <- d[d$route == route_name, , drop = FALSE]
    groups <- unique(x$group)
    ok <- vapply(groups, function(g) {
      s <- x$status[x$group == g]
      length(s) == 2L && all(s == "pass")
    }, logical(1))
    groups[ok]
  }
  verdict <- do.call(rbind, lapply(names(level_groups), function(level) {
    d <- cells[cells$level == level & cells$decides, , drop = FALSE]
    b <- cells[cells$level == level & cells$rate_set == "lit1-3" & !cells$judged_group, , drop = FALSE]
    rl <- route_pass(d, "rlarge")
    rm_ <- if (level == "L4") route_pass(d, "rmse") else character(0)
    data.frame(level = level, goes_on = length(rl) > 0L || length(rm_) > 0L,
               rlarge_groups_passed = paste(rl, collapse = ";"),
               rmse_groups_passed = if (level == "L4") paste(rm_, collapse = ";") else NA_character_,
               n_groups_judged = length(level_groups[[level]]),
               n_groups_not_evaluable = length(unique(d$group[d$status == "not evaluable"])),
               beside_rlarge_would_pass = paste(route_pass(b, "rlarge"), collapse = ";"),
               beside_rmse_would_pass = if (level == "L4") paste(route_pass(b, "rmse"), collapse = ";") else NA_character_,
               stringsAsFactors = FALSE)
  }))
  list(cells = cells, verdict = verdict, n_rows_other_methods = n_other)
}
