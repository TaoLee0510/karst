# The edge table and metrics M1, M3 and M4 of the driver-landscape study
# (PLAN_Ver2.md, section 7, with Tao's G0 decision Q3 = B; brief W1.3), plus
# the secondary driver-part outputs of Q3 = B.
#
# Needs R/dl_landscape.R (dl_favoured(), dl_true_rate(), dl_driver_multiplier(),
# the benchmark's score.R) and R/dl_score.R (dl_benchmark_nodes(),
# dl_scorer_edges(), dl_ratio()).
#
# Truth is always nodes$truth_rate (background x driver), never
# stt_true_growth_rate(labels, truth) (truth$centroids are the background only).
#
# Orientation of an edge. A favoured-step edge of driver c joins the karyotype
# with u_c = 0 ("lo", the unfavoured end) and the one with u_c = 1 ("hi", the
# favoured end). Any other edge joins k ("lo") and k + e_chr ("hi"). Every
# difference is hi minus lo: dr (truth), dp_<method> (prediction). M1 does not
# depend on the orientation as long as dr and dp share it.

# Minimum number of edges for an M1-type value (plan section 7: "at least 5
# edges, else missing").
dl_min_edges <- 5L

# The edge table of a data set: every pair of scored karyotypes (all rows of
# dataset$nodes, including the favoured-step partners) one copy apart with at
# least one observed end (distance 0).
#   predictions  named list: method -> prediction data frame (karyotype,
#                fitness); NULL entries give dp NA. Any extra rows are ignored.
#   driver       the driver list that defines favoured steps; default the data
#                set's own (a control: its c1-c3 bookkeeping drivers).
# Columns: lo, hi, chromosome, favoured, driver_index (1-3, NA), lo_observed,
# hi_observed, n_observed (1 or 2), both_observed, both_benchmark, truth_lo,
# truth_hi, dr, dr_background (the same difference with no driver),
# dr_driver (dr - dr_background), s_dh (the driver's log-fitness step
# s * (sum h(hi) - sum h(lo))), and dp_<method> per method.
dl_edge_table <- function(dataset, predictions = list(), driver = dataset$driver) {
  nodes <- dataset$nodes
  karyotypes <- stt_parse_karyotypes(nodes$karyotype)
  index_of <- stats::setNames(seq_len(nrow(nodes)), nodes$karyotype)
  rows <- lapply(seq_len(ncol(karyotypes)), function(chr) {
    moved <- karyotypes
    moved[, chr] <- moved[, chr] + 1L
    up <- index_of[stt_format_karyotypes(moved)]
    keep <- which(!is.na(up))
    data.frame(a = keep, b = unname(up[keep]), chromosome = rep(chr, length(keep)))
  })
  e <- do.call(rbind, rows)
  observed <- nodes$distance == 0L
  e <- e[observed[e$a] | observed[e$b], , drop = FALSE]
  # Favoured steps: for driver i on this chromosome, {u(a), u(b)} = {0, 1}.
  e$favoured <- FALSE
  e$driver_index <- NA_integer_
  e$lo <- e$a
  e$hi <- e$b
  if (!is.null(driver) && length(driver$chr)) {
    for (i in seq_along(driver$chr)) {
      on <- e$chromosome == driver$chr[[i]]
      if (!any(on)) next
      u_a <- driver$dir[[i]] * (karyotypes[e$a, driver$chr[[i]]] - driver$ref[[i]])
      u_b <- driver$dir[[i]] * (karyotypes[e$b, driver$chr[[i]]] - driver$ref[[i]])
      step_ab <- on & u_a == 0 & u_b == 1
      step_ba <- on & u_a == 1 & u_b == 0
      e$favoured[step_ab | step_ba] <- TRUE
      e$driver_index[step_ab | step_ba] <- i
      e$lo[step_ba] <- e$b[step_ba]
      e$hi[step_ba] <- e$a[step_ba]
    }
  }
  bench <- if (is.null(nodes$benchmark_set)) rep(TRUE, nrow(nodes)) else nodes$benchmark_set
  background <- dl_true_rate(nodes$karyotype, dataset$truth$centroids, dataset$truth$wavelength, NULL,
                             dataset$truth$abm_delta_t)
  log_multiplier <- log(dl_driver_multiplier(karyotypes, dataset$truth$driver))
  out <- data.frame(
    lo = nodes$karyotype[e$lo], hi = nodes$karyotype[e$hi], chromosome = e$chromosome,
    favoured = e$favoured, driver_index = e$driver_index,
    lo_observed = observed[e$lo], hi_observed = observed[e$hi],
    stringsAsFactors = FALSE)
  out$n_observed <- out$lo_observed + out$hi_observed
  out$both_observed <- out$n_observed == 2L
  out$both_benchmark <- bench[e$lo] & bench[e$hi]
  out$truth_lo <- nodes$truth_rate[e$lo]
  out$truth_hi <- nodes$truth_rate[e$hi]
  out$dr <- out$truth_hi - out$truth_lo
  out$dr_background <- background[e$hi] - background[e$lo]
  out$dr_driver <- out$dr - out$dr_background
  out$s_dh <- log_multiplier[e$hi] - log_multiplier[e$lo]
  for (method in names(predictions)) {
    out[[paste0("dp_", method)]] <- dl_edge_dp(predictions[[method]], out$lo, out$hi)
  }
  rownames(out) <- NULL
  out
}

# Predicted difference hi - lo from a prediction table (karyotype, fitness);
# NA where either end has no finite prediction, or for a NULL prediction.
dl_edge_dp <- function(prediction, lo, hi) {
  if (is.null(prediction)) return(rep(NA_real_, length(lo)))
  fitness <- stats::setNames(as.numeric(prediction$fitness), as.character(prediction$karyotype))
  d <- unname(fitness[hi] - fitness[lo])
  d[!is.finite(d)] <- NA_real_
  d
}

# M1-type recovery: sum(dp * dr) / sum(dr^2) over the edges where both are
# finite. Missing (NA) with fewer than `min_edges` such edges or sum(dr^2) = 0.
# Returns c(value, n_edges).
dl_recovery <- function(dp, dr, min_edges = dl_min_edges) {
  ok <- is.finite(dp) & is.finite(dr)
  n <- sum(ok)
  denominator <- sum(dr[ok]^2)
  value <- if (n >= min_edges && denominator > 0) sum(dp[ok] * dr[ok]) / denominator else NA_real_
  c(value = value, n_edges = n)
}

# M1 of one method on an edge table: over favoured-step edges, for all edges
# (M1_all), both ends observed (M1_obs) and one end observed (M1_unobs).
# Returns a data frame: version, value, n_edges.
dl_m1 <- function(edges, method) {
  dp <- edges[[paste0("dp_", method)]]
  if (is.null(dp)) dp <- rep(NA_real_, nrow(edges))
  versions <- list(all = edges$favoured, obs = edges$favoured & edges$both_observed,
                   unobs = edges$favoured & edges$n_observed == 1L)
  do.call(rbind, lapply(names(versions), function(v) {
    use <- versions[[v]]
    r <- dl_recovery(dp[use], edges$dr[use])
    data.frame(version = v, value = r[["value"]], n_edges = r[["n_edges"]], stringsAsFactors = FALSE)
  }))
}

# alfak's M1 split by prediction source (G0 point 4): "table" = both ends have
# a finite fitness_sd (alfak's landscape table), "kriging" = at least one end
# has none (predicted from the Kriging surface only). Same rule as dl_m1()
# (all favoured-step edges of each source). Returns version, value, n_edges.
dl_m1_by_source <- function(edges, prediction, method = "alfak") {
  dp <- edges[[paste0("dp_", method)]]
  if (is.null(prediction) || is.null(dp)) {
    return(data.frame(version = c("all_table", "all_kriging"), value = NA_real_, n_edges = 0, stringsAsFactors = FALSE))
  }
  sd <- stats::setNames(as.numeric(prediction$fitness_sd), as.character(prediction$karyotype))
  table_both <- is.finite(sd[edges$lo]) & is.finite(sd[edges$hi])
  versions <- list(all_table = edges$favoured & table_both, all_kriging = edges$favoured & !table_both)
  do.call(rbind, lapply(names(versions), function(v) {
    r <- dl_recovery(dp[versions[[v]]], edges$dr[versions[[v]]])
    data.frame(version = v, value = r[["value"]], n_edges = r[["n_edges"]], stringsAsFactors = FALSE)
  }))
}

# ---- M3: where KARST credited the effect -----------------------------------

# Interface assumed for a KARST fit extract (W1.1, R/dl_karst_fit.R,
# dl_karst_extract(), extract_version 1): `states` (karyotype, major, log_birth,
# trend, residual, self, fitness_mean), `coefficients` (name, term, chromosome,
# group, estimate, se), `scales`, `centre`, `shell_power`, `dropped`,
# `observed_level`, `reference_fitness`, `convergence`, `message`,
# `optimisation$reasons`.
dl_extract_fields <- c("states", "coefficients", "scales", "centre", "shell_power", "convergence",
                       "reference_fitness")

# Stops unless `extract` has the fields M3 and M5 read.
dl_check_extract <- function(extract) {
  missing <- setdiff(dl_extract_fields, names(extract))
  if (length(missing)) stop("The fit extract lacks: ", paste(missing, collapse = ", "), call. = FALSE)
  need <- c("karyotype", "major", "log_birth", "trend", "residual", "self", "fitness_mean")
  missing <- setdiff(need, names(extract$states))
  if (length(missing)) stop("The extract's states lack: ", paste(missing, collapse = ", "), call. = FALSE)
  invisible(TRUE)
}

# M3 of one KARST fit. On favoured-step edges with both ends in the fitted
# domain (karyotypes of extract$states), the predicted difference
#   dp = fitness(hi) - fitness(lo),  fitness = self * exp(trend + residual)
# is split into
#   dp_trend = self(hi) exp(trend(hi)) - self(lo) exp(trend(lo))
#              (what the trend alone predicts: the residuals at their prior
#              mean 0, as karst predicts a karyotype outside the domain)
#   dp_residual = dp - dp_trend.
# Each is expressed like M1 over the same edges:
#   M3_trend = sum(dp_trend dr) / sum(dr^2),  M3_residual = sum(dp_residual dr) / sum(dr^2)
# and M3_trend + M3_residual = M1_domain = sum(dp dr) / sum(dr^2) exactly
# (same edges, same denominator). Missing below 5 edges.
# `prediction_dp` (optional): dp of the same edges from the fit's predictions,
# to check that the extract reproduces them (max_abs_dp_mismatch).
# Returns a one-row data frame.
dl_m3 <- function(edges, extract, prediction_dp = NULL) {
  dl_check_extract(extract)
  st <- extract$states
  lo <- match(edges$lo, st$karyotype)
  hi <- match(edges$hi, st$karyotype)
  use <- edges$favoured & !is.na(lo) & !is.na(hi)
  p <- st$fitness_mean
  p_trend <- st$self * exp(st$trend)
  dp <- p[hi[use]] - p[lo[use]]
  dp_trend <- p_trend[hi[use]] - p_trend[lo[use]]
  dp_residual <- dp - dp_trend
  dr <- edges$dr[use]
  n <- sum(use)
  denominator <- sum(dr^2)
  ok <- n >= dl_min_edges && denominator > 0
  part <- function(x) if (ok) sum(x * dr) / denominator else NA_real_
  mismatch <- if (!is.null(prediction_dp) && n) max(abs(dp - prediction_dp[use]), na.rm = TRUE) else NA_real_
  data.frame(n_edges_domain = n, n_edges_favoured = sum(edges$favoured),
             m1_domain = part(dp), m3_trend = part(dp_trend), m3_residual = part(dp_residual),
             max_abs_dp_mismatch = mismatch)
}

# What M3 records about each KARST fit besides the split (plan section 7):
# the scales, and for each driver of `driver` its dosage and curvature
# coefficient with standard error, and the rank of its dosage coefficient
# among the 22: by dir * estimate (1 = largest in the favoured direction)
# and by |estimate| (1 = largest in size). Returns a list(scales, drivers).
dl_karst_coefficients <- function(extract, driver) {
  dl_check_extract(extract)
  co <- extract$coefficients
  dosage <- co[co$term == "dosage", , drop = FALSE]
  dosage <- dosage[order(dosage$chromosome), , drop = FALSE]
  scales <- data.frame(scale = names(extract$scales), value = as.numeric(extract$scales), stringsAsFactors = FALSE)
  if (is.null(driver) || !length(driver$chr)) return(list(scales = scales, drivers = NULL))
  drivers <- do.call(rbind, lapply(seq_along(driver$chr), function(i) {
    chr <- driver$chr[[i]]
    dir <- driver$dir[[i]]
    d <- co[co$term == "dosage" & co$chromosome == chr, , drop = FALSE]
    cu <- co[co$term == "curvature" & co$chromosome == chr, , drop = FALSE]
    signed <- dir * dosage$estimate
    data.frame(driver = paste0("c", i), chromosome = chr, dir = dir,
               dosage = d$estimate, dosage_se = d$se, dosage_group = d$group,
               curvature = cu$estimate, curvature_se = cu$se,
               rank_dosage_signed = rank(-signed, ties.method = "min")[dosage$chromosome == chr],
               rank_dosage_abs = rank(-abs(dosage$estimate), ties.method = "min")[dosage$chromosome == chr],
               stringsAsFactors = FALSE)
  }))
  list(scales = scales, drivers = drivers)
}

# ---- M4: cost for the other chromosomes ------------------------------------

# Karyotypes in the reference state of every driver of `driver` (u_c = 0 for
# each driver chromosome c).
dl_in_reference_state <- function(labels, driver) {
  if (is.null(driver) || !length(driver$chr)) return(rep(TRUE, length(labels)))
  k <- stt_parse_karyotypes(labels)
  ok <- rep(TRUE, length(labels))
  for (i in seq_along(driver$chr)) ok <- ok & driver$dir[[i]] * (k[, driver$chr[[i]]] - driver$ref[[i]]) == 0
  ok
}

# M4 of one fit on one data set, with the drivers `driver` (for a control
# paired with a driver data set: the driver data set's drivers). On the
# benchmark's scored karyotypes (benchmark_set TRUE), centred by the scorer:
#   edge_rmse_rel_zero  edge RMSE / edge RMSE of predicting zero, over the
#                       scorer's distance-1 edges along non-driver chromosomes
#                       whose ends are both in the reference state;
#   spearman_d1         Spearman (stt_rank_correlation) over the distance-1
#                       karyotypes in the reference state.
# Returns a one-row data frame (NULL for a missing or failed fit).
dl_m4_fit <- function(dataset, fit, driver) {
  if (!isTRUE(fit$available) || isTRUE(fit$failed)) return(NULL)
  nodes <- dl_benchmark_nodes(dataset)
  scored <- stt_score_predictions(nodes, nodes$truth_rate, fit$prediction)$nodes
  edges <- dl_scorer_edges(nodes)
  reference <- dl_in_reference_state(nodes$karyotype, driver)
  edge_use <- edges$distance == 1L & !edges$chromosome %in% driver$chr & reference[edges$from] & reference[edges$to]
  node_use <- nodes$distance == 1L & reference
  m <- dl_subset_metrics(scored, edges, node_use, edge_use)
  data.frame(edge_rmse = m$edge_rmse, edge_rmse_zero = m$edge_rmse_zero, edge_rmse_rel_zero = m$edge_rmse_rel_zero,
             spearman_d1 = m$spearman, n_edges = m$n_edges, n_nodes = m$n_nodes)
}

# ---- Secondary outputs of Q3 = B -------------------------------------------

# Truth decomposition of the favoured-step edges of a data set (G0 point 6a):
# each dr = dr_driver + dr_background, with dr_background the same difference
# with no driver. Per data set: the number of favoured-step edges, the M1 that
# a method predicting only the background difference would get
# (dl_recovery(dr_background, dr)), the share of favoured edges with dr < 0,
# the means of dr, dr_driver, dr_background and s_dh.
dl_driver_split_summary <- function(edges) {
  f <- edges[edges$favoured, , drop = FALSE]
  r <- dl_recovery(f$dr_background, f$dr)
  data.frame(n_favoured_edges = nrow(f), m1_background_only = r[["value"]],
             share_dr_negative = if (nrow(f)) mean(f$dr < 0) else NA_real_,
             mean_dr = if (nrow(f)) mean(f$dr) else NA_real_,
             mean_dr_driver = if (nrow(f)) mean(f$dr_driver) else NA_real_,
             mean_dr_background = if (nrow(f)) mean(f$dr_background) else NA_real_,
             mean_s_dh = if (nrow(f)) mean(f$s_dh) else NA_real_)
}

# Paired driver-part recovery (Q3 = B):
#   sum((dp_arm - dp_ctl)(dr_arm - dr_ctl)) / sum((dr_arm - dr_ctl)^2)
# over the favoured-step edges of the driver data set that are also edges of
# its control's table (same lo, hi), the control's table built with the
# driver data set's drivers. dp_arm from `method_arm` of the arm's table,
# dp_ctl from `method_ctl` of the control's. Missing below 5 edges. Also
# returned: the largest |(dr_arm - dr_ctl) - dr_driver(arm)|, which is 0 when
# the control's truth is the background (a check).
dl_driver_part_recovery <- function(edges_arm, edges_ctl, method_arm, method_ctl = method_arm) {
  a <- edges_arm[edges_arm$favoured, , drop = FALSE]
  key_a <- paste(a$lo, a$hi)
  key_c <- paste(edges_ctl$lo, edges_ctl$hi)
  at <- match(key_a, key_c)
  a <- a[!is.na(at), , drop = FALSE]
  c <- edges_ctl[at[!is.na(at)], , drop = FALSE]
  dp_a <- a[[paste0("dp_", method_arm)]]
  dp_c <- c[[paste0("dp_", method_ctl)]]
  if (is.null(dp_a)) dp_a <- rep(NA_real_, nrow(a))
  if (is.null(dp_c)) dp_c <- rep(NA_real_, nrow(c))
  ddr <- a$dr - c$dr
  r <- dl_recovery(dp_a - dp_c, ddr)
  data.frame(value = r[["value"]], n_edges = r[["n_edges"]], n_common = nrow(a),
             max_abs_driver_part_check = if (nrow(a)) max(abs(ddr - a$dr_driver)) else NA_real_)
}
