# Step 1 of the beyond-prior study: the measures of one fit on one data set
# (PLAN_Ver4.md, section 6, as fixed by gate G0's condition C5; brief W1.3).
# Written by W1.3 (claude-opus-5-5).
#
# Needs the driver study's R/dl_landscape.R (it sources the benchmark's
# score.R: stt_score_predictions(), stt_parse_karyotypes(), ...), R/dl_score.R
# and R/dl_edges.R (dl_edge_table(), dl_edge_dp(), dl_recovery(), dl_m1()).
# bp_source_drv() loads them read-only. Nothing of the driver study is edited.
#
# Every function here works on one fit record of one data set and returns
# plain numbers; the aggregation is in R/bp_analyse.R. The formulas are
# written out in log/W1.3.md, section 2.

# ---- Constants fixed before any fit (plan section 6, C5, log 11:38) ---------------------

bp_rules <- list(
  min_edges = 5L,               # an edge-based value needs >= 5 edges (driver study)
  min_landscapes = 10L,         # else "not enough data"
  n_boot = 10000L,              # landscape bootstrap draws
  boot_seed = 20261205L,        # fixed seed of this study's bootstrap
  effects = c(A1 = 1.1, A2 = 1.3, A3 = 2),
  pooled_effects = c(1.3, 2),   # the step-3 rule's cells (C5c): x1.3 and x2 pooled per landscape
  pa_labels = c("T15", "T50", "T85"),   # P-A: main depth, these time points, c1 visible
  pb_label = "T50",                     # P-B: sparse depth, T50, no visibility filter
  gain_c1 = 0.10,               # criterion 1: median paired gain >= 0.10, interval above 0
  gain_c2 = 0.05,               # criterion 2 (11:38): explained away below 0.05 or interval reaching 0
  eps = 1e-9,                   # floating-point allowance on the two gain thresholds only
  riser_max_t0 = 2,             # riser: a major with <= 2 cells at the first time point
  riser_min_t1 = 5,             # ... and >= 5 cells at the second
  scale_bounds = c(1e-4, 0.5),  # H4: karst's bounds on the free scales
  scale_bound_tol = 1e-6,       # |log(scale) - log(bound)| below this counts as at the bound
  fixed_scales = "interaction", # not free in the two-time-point model (no interaction terms)
  h_ratio = 1.02,               # H1-H4: default within 0.02 RMSE ratio of the best value tried
  pair_kinds = c("major_major", "domain_nonmajor", "unseen_outside", "observed_outside"),
  distances = 0:2,
  score_metrics = c("rmse_rel_zero", "spearman", "edge_sign_accuracy", "coverage95", "rmse", "rmse_zero")
)

# ---- Loading the driver study's helpers (read-only) --------------------------------------

# Sources DRV/R/dl_landscape.R (which sources REPO/benchmark/sparse_two_timepoint/
# landscape.R and score.R), dl_score.R and dl_edges.R into the global
# environment. DL_STUDY must point at the driver study for its path helpers.
bp_source_drv <- function(drv_dir = Sys.getenv("BP_DRV", ""), repo_dir = Sys.getenv("BP_REPO", "")) {
  if (!nzchar(drv_dir)) stop("Set BP_DRV to the driver study's folder.", call. = FALSE)
  Sys.setenv(DL_STUDY = normalizePath(drv_dir, mustWork = TRUE))
  if (nzchar(repo_dir)) Sys.setenv(DL_REPO = normalizePath(repo_dir, mustWork = TRUE))
  for (f in c("dl_landscape.R", "dl_score.R", "dl_edges.R")) source(file.path(drv_dir, "R", f), local = FALSE)
  invisible(TRUE)
}

# ---- Small helpers -----------------------------------------------------------------------

bp_mean_na <- function(x) if (all(is.na(x))) NA_real_ else mean(x, na.rm = TRUE)

# Copy-number matrix of karyotype labels "a.b.c...".
bp_parse <- function(labels) {
  if (!length(labels)) return(matrix(integer(), 0L, 0L))
  do.call(rbind, lapply(strsplit(as.character(labels), ".", fixed = TRUE), as.integer))
}

# u_i(k) = dir_i * (k[chr_i] - ref_i) for driver i of `driver` (list chr, dir, ref).
bp_u <- function(labels, driver, i = 1L) {
  k <- bp_parse(labels)
  driver$dir[[i]] * (k[, driver$chr[[i]]] - driver$ref[[i]])
}

# Fitness lookup from a prediction table (karyotype, fitness); NA where absent
# or not finite.
bp_lookup <- function(prediction, labels) {
  if (is.null(prediction)) return(rep(NA_real_, length(labels)))
  f <- stats::setNames(as.numeric(prediction$fitness), as.character(prediction$karyotype))
  out <- unname(f[as.character(labels)])
  out[!is.finite(out)] <- NA_real_
  out
}

# ---- Fit records and failure ---------------------------------------------------------------

# A normalised record of one stored fit (W1.2's runner). `kind` = "plain"
# uses `prediction`; "e1" uses `prediction_e1` (rule R1's predictions of the
# observed karyotypes outside the domain); "base" uses `prediction_base` (a G1
# fit's predictions on its TB-D source's node table). `raw` NULL = the fit file
# does not exist. `sidecar`: the runner's sidecar (`<output>.prov.rds`) when
# the result record has no `sidecar` element. Platform fields (C1, AU-5) are
# read from raw$sidecar (cpu_model, host, build_hash, so_hash), else from the
# sidecar file (cpu_model, host, build$source_commit, build$so_sha256).
bp_fit_record <- function(raw, label, kind = c("plain", "e1", "base"), sidecar = NULL) {
  kind <- match.arg(kind)
  if (is.null(raw)) {
    return(list(label = label, kind = kind, available = FALSE, status = "missing", prediction = NULL, extract = NULL,
                convergence = NA_integer_, seconds = NA_real_, history = NA_real_, birth_rate = NA_real_,
                history_tied = NA, cpu_model = NA_character_, host = NA_character_, build_hash = NA_character_,
                so_hash = NA_character_, failed = NA, fail_reason = "missing", b8_nan_average = FALSE))
  }
  ex <- raw$extract
  conv <- if (!is.null(ex$convergence)) as.integer(ex$convergence) else if (!is.null(raw$convergence))
    as.integer(raw$convergence) else NA_integer_
  pred <- switch(kind, plain = raw$prediction, e1 = raw$prediction_e1, base = raw$prediction_base)
  prof <- ex$history_profile
  tied <- if (!is.null(prof) && nrow(prof) > 1L && "objective" %in% names(prof) && all(is.finite(prof$objective)))
    diff(range(prof$objective)) < 1e-8 * max(1, abs(prof$objective[[1L]])) else NA
  pl <- bp_platform(raw, sidecar)
  extract_failed <- identical(as.character(raw$status), "ok") && (is.null(ex) || !is.null(raw$extract_error))
  c(list(label = label, kind = kind, available = TRUE, status = as.character(if (is.null(raw$status)) NA else raw$status),
         prediction = pred, prediction_choose = raw$prediction_choose, extract = ex, extract_failed = extract_failed,
         convergence = conv, seconds = if (is.null(raw$seconds)) NA_real_ else as.numeric(raw$seconds),
         history = if (is.null(ex$history)) NA_real_ else as.numeric(ex$history),
         birth_rate = if (is.null(ex$birth_rate)) 1 else as.numeric(ex$birth_rate), history_tied = tied,
         initial_state = if (is.null(ex$initial_state)) NA_character_ else as.character(ex$initial_state),
         failed = NA, fail_reason = NA_character_, b8_nan_average = FALSE), pl)
}

# Platform and build of a fit (C1, AU-5): cpu_model, host, build_hash,
# so_hash from raw$sidecar, else from the sidecar file's record. NA where
# neither has the field.
bp_platform <- function(raw, sidecar = NULL) {
  one <- function(...) {
    for (x in list(...)) if (!is.null(x) && length(x) == 1L && !is.na(x) && nzchar(as.character(x))) return(as.character(x))
    NA_character_
  }
  sc <- raw$sidecar
  list(cpu_model = one(sc$cpu_model, sidecar$cpu_model, raw$cpu_model),
       host = one(sc$host, sidecar$host),
       build_hash = one(sc$build_hash, sidecar$build_hash, sidecar$build$source_commit),
       so_hash = one(sc$so_hash, sidecar$so_hash, sidecar$build$so_sha256))
}

# Failure rule (the driver study's Q1 = B, extended): a fit is failed when its
# status is not "ok", its extract failed (AU-16: "no extract"), it has no
# prediction (for kind "e1": no prediction_e1; "base": no prediction_base),
# its convergence code is 99, or a prediction needed by a measure (`needed`:
# the scored karyotypes and the ends of favoured-step edges) is not finite.
# Exception (ruling A6 of 14:28): a B8 fit (`is_b8`) whose averaged prediction
# is not finite where its `prediction_choose` is finite is NOT failed; it is
# flagged `b8_nan_average` and gives no measure (counted in fit health).
# Code 1 stays in. A missing fit is not failed: it is missing (and the
# collect step refuses the decision tables).
bp_fit_status <- function(fit, needed = character(), is_b8 = FALSE) {
  if (!isTRUE(fit$available)) {
    fit$failed <- FALSE
    fit$fail_reason <- "missing"
    return(fit)
  }
  reason <- NA_character_
  if (!identical(fit$status, "ok")) {
    reason <- "error"
  } else if (isTRUE(fit$extract_failed)) {
    reason <- "no extract"
  } else if (is.null(fit$prediction)) {
    reason <- "no prediction"
  } else if (isTRUE(fit$convergence == 99L)) {
    reason <- "convergence 99"
  } else if (length(needed) && anyNA(bp_lookup(fit$prediction, needed))) {
    if (is_b8 && identical(fit$kind, "plain") && !is.null(fit$prediction_choose) &&
        !anyNA(bp_lookup(fit$prediction_choose, needed))) {
      fit$b8_nan_average <- TRUE
      fit$failed <- FALSE
      fit$fail_reason <- "B8 average not finite, prediction_choose finite (not failed, no measure)"
      return(fit)
    }
    reason <- "non-finite or absent prediction on a scored karyotype"
  }
  fit$failed <- !is.na(reason)
  fit$fail_reason <- if (is.na(reason)) "ok" else reason
  fit
}

# ---- Major-level recovery (C5a) -------------------------------------------------------------

# Majors are the fit's majors (extract$states$major). Favoured majors have
# u >= 1 for the data set's first driver, reference majors u = 0. With weights
# w = count_t0 + count_t1 (the data's counts),
#   wm(x, S) = sum_{S} w x / sum_{S} w,
#   recovery = [wm(p, F) - wm(p, R)] / [wm(t, F) - wm(t, R)],
# p = the fit's predicted fitness (prediction table, relative fitness; a
# constant shift cancels), t = nodes$truth_rate. NA when F or R is empty, a
# class has zero weight, the true difference is not positive, or a major has
# no prediction or truth. Returns a one-row data frame.
bp_major_recovery <- function(states, prediction, truth, driver) {
  out <- data.frame(major_recovery = NA_real_, fit_diff = NA_real_, true_diff = NA_real_, n_fav_major = 0L,
                    n_ref_major = 0L, reason = "ok", stringsAsFactors = FALSE)
  maj <- states[states$major, , drop = FALSE]
  if (!nrow(maj)) { out$reason <- "no majors"; return(out) }
  u <- bp_u(maj$karyotype, driver, 1L)
  fav <- u >= 1
  ref <- u == 0
  out$n_fav_major <- sum(fav)
  out$n_ref_major <- sum(ref)
  w <- maj$count_t0 + maj$count_t1
  p <- bp_lookup(prediction, maj$karyotype)
  t <- unname(truth[maj$karyotype])
  if (!any(fav) || !any(ref)) { out$reason <- "no favoured or no reference major"; return(out) }
  if (sum(w[fav]) <= 0 || sum(w[ref]) <= 0) { out$reason <- "zero weight"; return(out) }
  use <- fav | ref
  if (anyNA(p[use]) || anyNA(t[use])) { out$reason <- "major without prediction or truth"; return(out) }
  wm <- function(x, s) sum(w[s] * x[s]) / sum(w[s])
  out$fit_diff <- wm(p, fav) - wm(p, ref)
  out$true_diff <- wm(t, fav) - wm(t, ref)
  if (!(out$true_diff > 0)) { out$reason <- "true difference not positive"; return(out) }
  out$major_recovery <- out$fit_diff / out$true_diff
  out
}

# ---- Inflation (C5b) --------------------------------------------------------------------------

# Primary (ruling 12:19, item 1; AU-2): every domain state of the favoured
# class (u >= 1) of the first driver ("the survey's version", as G0 computed it):
#   inflation_primary = log((sum_D expected_t0 + 0.5) / (sum_D count_t0 + 0.5)),
#   D = domain states with u >= 1.
# Secondary: the same over the favoured MAJORS only (inflation_fav_majors);
# and per riser: a riser is a major with count_t0 <= 2 and count_t1 >= 5; per
# riser log((expected_t0 + 0.5) / (count_t0 + 0.5)); the data set's value is
# the mean over its risers, over all risers (inflation_risers) and over
# favoured risers (inflation_risers_favoured). NA where the set is empty.
bp_inflation <- function(states, driver, rules = bp_rules) {
  u <- bp_u(states$karyotype, driver, 1L)
  infl <- function(s) if (any(s)) log((sum(states$expected_t0[s]) + 0.5) / (sum(states$count_t0[s]) + 0.5)) else NA_real_
  fav_major <- states$major & u >= 1
  riser <- states$major & states$count_t0 <= rules$riser_max_t0 & states$count_t1 >= rules$riser_min_t1
  per_state <- log((states$expected_t0 + 0.5) / (states$count_t0 + 0.5))
  data.frame(
    inflation_primary = infl(u >= 1),
    inflation_fav_majors = infl(fav_major),
    inflation_risers = if (any(riser)) mean(per_state[riser]) else NA_real_,
    inflation_risers_favoured = if (any(riser & u >= 1)) mean(per_state[riser & u >= 1]) else NA_real_,
    n_fav_major = sum(fav_major), n_risers = sum(riser), n_risers_favoured = sum(riser & u >= 1),
    counted_fav_domain_t0 = sum(states$count_t0[u >= 1]), expected_fav_domain_t0 = sum(states$expected_t0[u >= 1]),
    counted_fav_major_t0 = sum(states$count_t0[fav_major]), expected_fav_major_t0 = sum(states$expected_t0[fav_major]))
}

# ---- Edges: M1, the driver part, kinds of pair ---------------------------------------------

# Kind of each favoured-step edge, from a fit's domain (`domain_states`: the
# extract's states, karyotype and major), in this order of precedence (W0.1,
# survey section 4.2):
#   observed_outside  an observed end (distance 0) that is not in the domain;
#   unseen_outside    an end not observed and not in the domain;
#   major_major       both ends majors;
#   domain_nonmajor   otherwise (both ends in the domain, at least one not a major).
bp_pair_kind <- function(edges, domain_states) {
  dom <- domain_states$karyotype
  maj <- domain_states$karyotype[domain_states$major]
  lo_in <- edges$lo %in% dom
  hi_in <- edges$hi %in% dom
  obs_out <- (edges$lo_observed & !lo_in) | (edges$hi_observed & !hi_in)
  unseen_out <- (!edges$lo_observed & !lo_in) | (!edges$hi_observed & !hi_in)
  both_major <- edges$lo %in% maj & edges$hi %in% maj
  ifelse(obs_out, "observed_outside", ifelse(unseen_out, "unseen_outside",
                                             ifelse(both_major, "major_major", "domain_nonmajor")))
}

# Recovery of `target` by `dp`: sum(dp * target) / sum(target^2) over edges
# where both are finite; NA below `min_edges` edges or a zero denominator.
# Returns value, num, den, n (num and den let the analysis pool sums).
bp_ratio_recovery <- function(dp, target, min_edges = bp_rules$min_edges) {
  ok <- is.finite(dp) & is.finite(target)
  n <- sum(ok)
  num <- sum(dp[ok] * target[ok])
  den <- sum(target[ok]^2)
  data.frame(value = if (n >= min_edges && den > 0) num / den else NA_real_, num = num, den = den, n = n)
}

# Edge measures of one prediction on a data set's edge table (dl_edge_table()
# of the driver study; favoured-step edges of every driver of the data set):
#   m1_all            sum(dp dr) / sum(dr^2) over all favoured-step edges
#                     (the driver study's M1_all, dl_m1() version "all");
#   driver_part_all   sum(dp dr_driver) / sum(dr_driver^2) over the same edges
#                     (survey 4.2; dr_driver = dr - dr_background);
#   driver_part_<kind> the same within each kind of pair (`kinds`, one per
#                     favoured edge, from bp_pair_kind() of the reference
#                     domain).
# dp = predicted fitness(hi) - fitness(lo). Long data frame: measure, value,
# num, den, n.
bp_edge_measures <- function(edges, prediction, kinds) {
  f <- edges[edges$favoured, , drop = FALSE]
  dp <- if (nrow(f)) dl_edge_dp(prediction, f$lo, f$hi) else numeric()
  rows <- list(cbind(measure = "m1_all", bp_ratio_recovery(dp, f$dr)),
               cbind(measure = "driver_part_all", bp_ratio_recovery(dp, f$dr_driver)))
  for (k in bp_rules$pair_kinds) {
    s <- kinds == k
    rows[[length(rows) + 1L]] <- cbind(measure = paste0("driver_part_", k), bp_ratio_recovery(dp[s], f$dr_driver[s]))
  }
  out <- do.call(rbind, rows)
  out$measure <- as.character(out$measure)
  out
}

# ---- The benchmark's scores -------------------------------------------------------------------

# The benchmark's scorer (stt_score_predictions(), sourced read-only) on the
# scored nodes (`nodes`: karyotype, distance, count_t0, count_t1, truth_rate),
# strata d0, d1, d2: rmse_rel_zero = rmse / rmse_zero, spearman,
# edge_sign_accuracy (one-step pairs of the stratum), coverage95, and rmse,
# rmse_zero. Long data frame: measure ("<metric>_d<k>"), value.
bp_benchmark_scores <- function(nodes, prediction, rules = bp_rules) {
  sc <- stt_score_predictions(nodes, nodes$truth_rate, prediction)
  m <- sc$metrics
  rows <- list()
  for (d in rules$distances) {
    r <- m[m$stratum == paste0("d", d), , drop = FALSE]
    val <- function(x) if (nrow(r)) as.numeric(r[[x]]) else NA_real_
    rel <- if (nrow(r) && is.finite(val("rmse_zero")) && val("rmse_zero") > 0) val("rmse") / val("rmse_zero") else NA_real_
    v <- c(rmse_rel_zero = rel, spearman = val("spearman"), edge_sign_accuracy = val("edge_sign_accuracy"),
           coverage95 = val("coverage95"), rmse = val("rmse"), rmse_zero = val("rmse_zero"))
    rows[[length(rows) + 1L]] <- data.frame(measure = paste0(names(v), "_d", d), value = unname(v), stringsAsFactors = FALSE)
  }
  out <- do.call(rbind, rows)
  attr(out, "reference_available") <- sc$reference_available
  out
}

# ---- Scales at a bound (H4) -------------------------------------------------------------------

# The free scales of a fit (every named scale except bp_rules$fixed_scales)
# and whether each is at a bound of [1e-4, 0.5]: |log(scale) - log(bound)| <
# 1e-6. Returns a data frame scale, value, at_lower, at_upper (no rows without
# scales).
bp_scales_at_bound <- function(scales, rules = bp_rules) {
  if (is.null(scales) || !length(scales)) {
    return(data.frame(scale = character(), value = numeric(), at_lower = logical(), at_upper = logical()))
  }
  s <- scales[!names(scales) %in% rules$fixed_scales]
  lv <- log(as.numeric(s))
  data.frame(scale = names(s), value = as.numeric(s),
             at_lower = abs(lv - log(rules$scale_bounds[[1L]])) < rules$scale_bound_tol,
             at_upper = abs(lv - log(rules$scale_bounds[[2L]])) < rules$scale_bound_tol,
             stringsAsFactors = FALSE)
}

# ---- E1: rule R1 for observed karyotypes outside the domain (runner side) -------------------

# Population z-score (patch/outside_rank, or_z()): 0 for fewer than 3 values or
# zero spread.
bp_z <- function(x) {
  if (length(x) < 3L) return(0 * x)
  v <- sqrt(mean((x - mean(x))^2))
  if (!is.finite(v) || v == 0) 0 * x else (x - mean(x)) / v
}

# Rule R1 of patch/outside_rank (PLAN.md, with its refinement of 2026-11-25):
# for each observed karyotype o left out of the domain (O = fit$dropped),
#   lb(o) = L + sigma_m * z(tr(o)),
# L = trend$observed_level["log_birth"]; tr(o) = the trend's log division rate
# at o; z = population z-score within O; sigma_m = sd of log_birth_mean over
# the observed in-domain non-majors (>= 2 of them), else observed_level["sd"].
# fitness_mean(o) = self(o) exp(lb(o)), relative fitness = fitness_mean(o) -
# trend$reference$fitness. Every other row and every sd column is unchanged.
# tr(o) comes from the build's own predict() with the observed level removed
# (predict() then uses the trend for O), so variants that change the design
# (C1, C2) are handled by their own predict(): tr(o) = log(fitness_mean / self).
# MUST run where the full fit exists (the HPC runner). Returns the runner's
# prediction format (karyotype, fitness, fitness_sd, model_sd, shell) for
# `labels`, with attribute "e1" (n_O, L, sigma_m, applied).
bp_e1_r1 <- function(fit, labels, k = asNamespace("karst")) {
  base <- stats::predict(fit, labels)
  O <- fit$dropped
  trend <- fit$trend
  info <- list(n_O = length(O), L = NA_real_, sigma_m = NA_real_, applied = FALSE)
  if (length(O) && !is.null(trend$observed_level)) {
    fit_trend <- fit
    fit_trend$trend$observed_level <- NULL
    tp <- stats::predict(fit_trend, O)
    self <- 2 * k$sparse_joint_self_probability(bp_parse(tp$karyotype), fit$data$beta) - 1
    tr <- log(tp$fitness_mean / self)
    s <- fit$summary
    total <- rowSums(as.matrix(s[grep("^count_t[0-9]+$", names(s))]))
    minor <- !s$major & total > 0
    sigma_m <- if (sum(minor) >= 2L) stats::sd(s$log_birth_mean[minor]) else trend$observed_level[["sd"]]
    L <- trend$observed_level[["log_birth"]]
    lb <- L + sigma_m * bp_z(tr)
    fm <- self * exp(lb)
    i <- match(base$karyotype, tp$karyotype)
    hit <- which(!is.na(i))
    base$fitness_mean[hit] <- fm[i[hit]]
    base$relative_fitness[hit] <- fm[i[hit]] - trend$reference$fitness
    info <- list(n_O = length(O), L = L, sigma_m = sigma_m, applied = TRUE)
  }
  out <- data.frame(karyotype = base$karyotype, fitness = base$relative_fitness, fitness_sd = base$relative_sd,
                    model_sd = base$relative_sd_model, shell = base$shell, stringsAsFactors = FALSE)
  attr(out, "e1") <- info
  out
}
