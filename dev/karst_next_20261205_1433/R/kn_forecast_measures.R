# kn_forecast_measures.R -- the forecast measures, references, groups, deficit rule and attribution of
# package E (PLAN_Ver5.md 9.2, step E1, part 2).
#
# The note that fixes every rule used here is design/E1_FORECAST_MEASURES.md (version 3, 2026-12-12).
# Section numbers below ("note 2.5") refer to that note. Record names and fields follow
# design/RECORD_SPEC.md (step RUN-2), which holds where it and the note differ (note 10.4).
#
# Pure functions on in-memory objects. This file reads no file, writes no file and calls no guard.
# It reuses the helpers of R/kn_measures.R (step D1: km_seed, km_pair, km_landscape_means,
# km_boot_median, km_parse_karyotypes). The caller sources R/kn_measures.R first; this file stops if it
# was not. In fm_cause an item's rows carry the item's own label in `method` (for R-both, the oracle-arm
# KARST rows relabelled), so that they are not taken for the baseline "karst" rows.
# The readers that load target records and run records come later (E4 code, audited in E4a-1); they
# follow the split guard (PLAN_Ver5 section 5) and pass the objects of note 10 to these functions.
#
# Needs the R packages digest (fold order; seeds through km_seed) and transport (W1).
#
# Formulas copied from elsewhere, with source path and sha256 of the source file:
#   [F1] benchmark/benchmark_rc/Code/review/lib/sim_wasserstein.R
#        sha256 04f4217a91cbc0850e210137df1390fe679fc54b758d27c1a0fd2d763b6011a6
#        (rv_sim_w1 -> fm_w1, unchanged)
#   [F2] benchmark/benchmark_rc/Code/review/wp2_realdata/wp2_lib.R (metric functions only)
#        sha256 68d1502ad4ebbeddfa72be40c4820bb4882ff1c26f72cd7e5cb6da981c4301f8
#        (wp2_on, wp2_loglik, wp2_mean_cn, wp2_angle -> fm_on, fm_log_score, fm_centroid, fm_angle)
#   [F3] benchmark/benchmark_rc/Code/rc/dev_repo/benchmark/paper/R/metrics_salehi.R
#        sha256 297f46e617ab6607ce257202c5eb7d52c77cd93d14c7447f23f0baa01850e89e
#        (the pred0 / pred / base forms of the four metrics and the angle, lines 28-30, 35-36, 57-64)
#   [F4] benchmark/benchmark_rc/Code/rc/dev_repo/benchmark/paper/scripts/analyse_salehi.R
#        sha256 43fbc73cf65c355deb876f03cc4af0a6b597306cc722477d50d584d370905996
#        (win, lines 270-272; Fig. 2d Spearman of base and pred0, lines 326-329)
#   [F5] benchmark/benchmark_rc/Code/expansion/forecast/30_forecast_task.R
#        sha256 1f3fc9c30c19ffc4afe12076214fbde5ba84001c17c9351af03f1dfdba02bc01
#        (eps, replicate mean, start on the map, neutral level f0: lines 53, 148, 156-158, 171-173)

if (!exists("km_seed", mode = "function") || !exists("km_boot_median", mode = "function") ||
    !exists("km_pair", mode = "function") || !exists("km_landscape_means", mode = "function")) {
  stop("Source R/kn_measures.R (step D1) before R/kn_forecast_measures.R.", call. = FALSE)
}

# ---- 0. Rules (note 2 to 9, 11). Every number is in the note with its kind of evidence. -------------

fm_rules <- list(
  version = "E1_FORECAST_MEASURES Ver3",
  eps = 0.01,                                   # log score mixing (note 2.1)
  horizons = c(11, 26, 70),                     # days after the cutoff (note 1)
  target_depth = 640L,                          # target draw Y_h (note 1, 2)
  replicates = 5L,                              # forecast replicates (note 3)
  beta_default = 5e-5,                          # default arm (note 3)
  n_boot = 10000L, conf = 0.95,                 # note 7
  # Smallest number of base landscapes for a deciding statistic of package E: 6 (note 7; mathematics).
  # Tao, 2026-12-12 ("都按建议", D3 F3): package E uses 6; package D keeps its own 10 base landscapes and
  # 20 data sets (km_rules). Not taken from km_rules.
  min_base = 6L,
  min_units_rho = 20L,                          # Fig. 2d, evaluable units per horizon (note 7)
  min_base_fold = 3L,                           # comparator choice, other fold (note 8.1)
  tie_build = "alfak-dev",                      # comparator choice, tie (note 8.1)
  builds = c("alfak-dev", "alfak-main"),        # method names (RECORD_SPEC 1)
  arms = c("default", "oracle", "both", "mixed"),                         # RECORD_SPEC 1
  variants = c("none", "R_fit", "R_forecast", "L_in", "L_out", "B7b", "S", "H"),  # RECORD_SPEC 1
  psi_min = 0.5,                                # cause rule (note 9)
  measures = c("log_score", "fig2d")            # deciding measures (note 8.2)
)

# Sets of note 5 from the `set` column of conditions.tsv.
fm_set_of <- function(set) {
  s <- as.character(set)
  out <- rep(NA_character_, length(s))
  out[s %in% c("M-G controls", "M-G global")] <- "controls"
  out[s %in% c("M-G patchy", "M-G variants")] <- "patchy"
  out[s == "M-D"] <- "driver"
  out[s %in% c("M-F", "M-X")] <- "other"
  out
}

# Rate class of note 5: r1, lit12 (lit1, lit2), lit34 (lit3, lit4).
fm_rate_class <- function(rate_level) {
  r <- as.character(rate_level)
  out <- rep(NA_character_, length(r))
  out[r == "r1"] <- "r1"
  out[r %in% c("lit1", "lit2")] <- "lit12"
  out[r %in% c("lit3", "lit4")] <- "lit34"
  out
}

# Group id "<set>|<class>" (note 5).
fm_group_of <- function(set, rate_level) {
  s <- fm_set_of(set)
  c <- fm_rate_class(rate_level)
  ifelse(is.na(s) | is.na(c), NA_character_, paste(s, c, sep = "|"))
}

# Whether a unit enters the verdict of its group (note 5): in "lit34" only lit3 decides; lit4 is beside.
fm_decides <- function(rate_level) {
  r <- as.character(rate_level)
  r %in% c("r1", "lit1", "lit2", "lit3")
}

# ---- 1. Distributions on karyotypes (note 1, 2) -----------------------------------------------------

# [F2] A named count or frequency vector placed on the karyotypes `ks` (0 elsewhere).
fm_on <- function(v, ks) {
  out <- stats::setNames(numeric(length(ks)), ks)
  if (length(v)) {
    hit <- intersect(names(v), ks)
    out[hit] <- v[hit]
  }
  out
}

# Copy-number matrix of labels "c1.c2...." (one row per label).
fm_cn <- function(labels) km_parse_karyotypes(labels)

# [F2] Centroid (mean copy-number vector) of a distribution `p` on the rows of `cn`.
fm_centroid <- function(cn, p) colSums(cn * (p / sum(p)))

# [F2] Angle in degrees between two vectors; the cosine is clamped to [-1, 1]; NA when a length is 0.
fm_angle <- function(a, b) {
  den <- sqrt(sum(a^2)) * sqrt(sum(b^2))
  if (!is.finite(den) || den <= 0) return(NA_real_)
  180 * acos(max(-1, min(1, sum(a * b) / den))) / pi
}

# [F3] Overlap and cosine of two distributions on the same karyotypes.
fm_overlap <- function(a, b) sum(pmin(a, b)) / min(sum(a), sum(b))
fm_cosine <- function(a, b) sum(a * b) / prod(sqrt(sum(a^2)), sqrt(sum(b^2)))

# [F1] Exact W1 (Euclidean copy-number cost, p = 1) between two distributions on the rows of `cn`.
# The common mass stays in place; only the difference is transported (Kantorovich-Rubinstein).
# Addition to [F1]: when the difference sits on one point at either end, the only transport plan is
# computed directly (transport::wasserstein stops with "Not a matrix" on a 1 x n problem; found by the
# tests). The value is the same exact W1.
fm_w1 <- function(cn, observed, forecast) {
  observed <- observed / sum(observed)
  forecast <- forecast / sum(forecast)
  delta <- observed - forecast
  from <- which(delta > 0)
  to <- which(delta < 0)
  mass <- sum(delta[from])
  if (mass <= 16 * .Machine$double.eps) return(0)
  if (length(from) == 1L || length(to) == 1L) {
    dist <- sqrt(colSums((t(cn[to, , drop = FALSE]) - cn[from[1L], ])^2))
    if (length(from) == 1L) return(sum(-delta[to] * dist))
    dist <- sqrt(colSums((t(cn[from, , drop = FALSE]) - cn[to[1L], ])^2))
    return(sum(delta[from] * dist))
  }
  a <- transport::wpp(cn[from, , drop = FALSE], mass = delta[from] / mass)
  b <- transport::wpp(cn[to, , drop = FALSE], mass = -delta[to] / sum(-delta[to]))
  mass * transport::wasserstein(a, b, method = "revsimplex")
}

# Log score per cell (note 2.1), compact form: counts of the truth on U (`truth_on_U`, named), the
# truth's cells outside U (`truth_out`; every forecast is 0 there), the size |S_h| of the common support
# and the forecast `q` (named, on U). [F2] wp2_loglik when truth_out = 0 and the names cover S.
fm_log_score <- function(truth_on_U, q, S_size, truth_out = 0, eps = fm_rules$eps) {
  total <- sum(truth_on_U) + truth_out
  if (total <= 0 || !is.finite(sum(q)) || sum(q) <= 0 || S_size < 1) return(NA_real_)
  q <- q / sum(q)
  qt <- fm_on(q, names(truth_on_U))
  floor_ <- eps / S_size
  (sum(truth_on_U * log((1 - eps) * qt + floor_)) + truth_out * log(floor_)) / total
}

# [F5] Start of a forecast: the parent restricted to the map's karyotypes and normalised. NULL when no
# cell of the parent is on the map (recorded outcome "no start cell on the map", note 6).
fm_x0 <- function(parent, map_k) {
  x0 <- fm_on(parent, as.character(map_k))
  if (sum(x0) <= 0) return(NULL)
  x0 / sum(x0)
}

# [F5] Forecast at one horizon from its replicates: each replicate a named frequency (or count) vector,
# or NULL when extinct. Mean of the normalised replicate vectors over all replicates (an extinct one
# adds 0), then normalised. NULL when every replicate is extinct ("no positive population").
fm_replicate_mean <- function(replicates) {
  live <- Filter(function(r) !is.null(r) && sum(r) > 0, replicates)
  if (!length(live)) return(NULL)
  ks <- sort(unique(unlist(lapply(live, names))))
  m <- Reduce(`+`, lapply(live, function(r) fm_on(r / sum(r), ks))) / length(replicates)
  m <- m[m > 0]
  m / sum(m)
}

# ---- 2. Measures of one unit (note 2) -----------------------------------------------------------

# Every measure of note 2 for one forecast unit and one forecast `q` (named, on U; NULL means "no
# change": Q = P). `parent`: P counts; `draw`: Y_h counts; `truth_on_U`, `truth_out`, `S_size`: the
# target record (note 10.1). `w1`: the W1 function (a test may pass another). Returns a one-row data
# frame. W1 values are NA when W1 fails (a recorded outcome; note 12, point 5).
fm_unit_measures <- function(parent, draw, q, truth_on_U, truth_out, S_size, eps = fm_rules$eps, w1 = fm_w1) {
  P <- parent[parent > 0]
  P <- P / sum(P)
  Q <- if (is.null(q)) P else q[q > 0] / sum(q[q > 0])
  Y <- draw[draw > 0]
  Y <- Y / sum(Y)
  ks <- sort(unique(c(names(P), names(Q), names(Y))))
  cn <- fm_cn(ks)
  p <- fm_on(P, ks); y <- fm_on(Y, ks); qq <- fm_on(Q, ks)
  kb <- fm_centroid(cn, p); kt <- fm_centroid(cn, y); kp <- fm_centroid(cn, qq)
  safe_w1 <- function(a, b) tryCatch(w1(cn, a, b), error = function(e) NA_real_)
  w_pred <- safe_w1(y, qq); w_base <- safe_w1(y, p); pred0 <- safe_w1(p, qq)
  out <- data.frame(
    log_score = fm_log_score(truth_on_U, Q, S_size, truth_out, eps),
    log_score_draw = fm_log_score(draw[draw > 0], Q, S_size, 0, eps),
    angle = fm_angle(kt - kb, kp - kb),
    overlap_pred = fm_overlap(qq, y), overlap_base = fm_overlap(p, y),
    cosine_pred = fm_cosine(qq, y), cosine_base = fm_cosine(p, y),
    euclidean_pred = sqrt(sum((kp - kt)^2)), euclidean_base = sqrt(sum((kb - kt)^2)),
    wasserstein_pred = w_pred, wasserstein_base = w_base,
    pred0 = pred0, base = w_base,
    coverage = (sum(truth_on_U[names(truth_on_U) %in% names(Q)]) / (sum(truth_on_U) + truth_out)),
    stringsAsFactors = FALSE)
  # [F4] win: higher for overlap and cosine, lower for the distances; a tie is not a win.
  out$win_overlap <- out$overlap_pred > out$overlap_base
  out$win_cosine <- out$cosine_pred > out$cosine_base
  out$win_euclidean <- out$euclidean_pred < out$euclidean_base
  out$win_wasserstein <- out$wasserstein_pred < out$wasserstein_base
  out$ratio <- if (isTRUE(out$base > 0)) out$pred0 / out$base else NA_real_
  out
}

# ---- 3. References (note 3) ----------------------------------------------------------------------

# Neutral level f0 (note 3; [F5] line 148): the start-weighted mean true fitness over the reference set.
# `ref_set`: data frame karyotype, fitness, viable. Returns list(f0, map, outcome).
fm_neutral <- function(parent, ref_set) {
  r <- ref_set[is.finite(ref_set$fitness) & ref_set$viable %in% TRUE, , drop = FALSE]
  x <- fm_on(parent, r$karyotype)
  f0 <- if (sum(x) > 0) sum(x * r$fitness) / sum(x) else NA_real_
  if (!is.finite(f0) || f0 <= 0) {
    return(list(f0 = f0, map = NULL, outcome = "start mean fitness not positive"))
  }
  list(f0 = f0, map = data.frame(k = r$karyotype, mean = f0, stringsAsFactors = FALSE), outcome = "ok")
}

# The β of the forecast engine for a run (note 3, 9): references and methods by arm.
fm_beta_forecast <- function(method, arm, beta_true, variant = "none", beta_default = fm_rules$beta_default) {
  if (method == "no_change") return(NA_real_)
  if (method == "ref_true_landscape") return(beta_true)
  if (variant == "R_fit") return(beta_default)
  if (variant == "R_forecast") return(beta_true)
  # arm "both" (RECORD_SPEC 1): r1 rows, where the own rate is the default, and the true-landscape reference.
  if (arm %in% c("oracle", "both")) beta_true else beta_default
}

# ---- 4. Attribution maps (note 9) ---------------------------------------------------------------

# Level constant c (note 9): start-weighted mean of f_a - f_b over the karyotypes `keys`, weights x0;
# the unweighted mean when the weight is 0; NA when `keys` is empty.
fm_align_constant <- function(f_a, f_b, x0, keys) {
  keys <- intersect(keys, intersect(names(f_a), names(f_b)))
  keys <- keys[is.finite(f_a[keys]) & is.finite(f_b[keys])]
  if (!length(keys)) return(NA_real_)
  w <- fm_on(x0, keys)
  d <- f_a[keys] - f_b[keys]
  if (sum(w) > 0) sum(w * d) / sum(w) else mean(d)
}

# Items L-in and L-out (note 9). `map`: data frame k, mean, in_domain (KARST). `truth`: data frame
# karyotype, fitness, viable, covering the map's karyotypes. `x0`: the start on the map.
# region "inside": truth + c_T on the domain; "outside": truth + c_T off the domain. c_T is anchored on
# the domain's viable karyotypes. Non-viable karyotypes of the replaced region are removed.
# Returns list(map, c_T, n_replaced, n_removed, outcome).
fm_map_replace <- function(map, truth, x0, region = c("inside", "outside")) {
  region <- match.arg(region)
  fK <- stats::setNames(map$mean, map$k)
  tt <- truth[match(map$k, truth$karyotype), , drop = FALSE]
  fT <- stats::setNames(tt$fitness, map$k)
  viable <- stats::setNames(tt$viable %in% TRUE & is.finite(tt$fitness), map$k)
  dom <- map$k[map$in_domain %in% TRUE]
  c_T <- fm_align_constant(fK, fT, x0, dom[viable[dom]])
  if (!is.finite(c_T)) return(list(map = NULL, c_T = NA_real_, n_replaced = 0L, n_removed = 0L, outcome = "no anchor"))
  in_region <- if (region == "inside") map$in_domain %in% TRUE else !(map$in_domain %in% TRUE)
  out <- map
  repl <- in_region & viable[map$k]
  remove <- in_region & !viable[map$k]
  out$mean[repl] <- fT[map$k][repl] + c_T
  out <- out[!remove, , drop = FALSE]
  rownames(out) <- NULL
  list(map = out, c_T = c_T, n_replaced = sum(repl), n_removed = sum(remove), outcome = "ok")
}

# Item S (note 9): f' = mu + b (f - mu) on the whole map; mu = sum x0 f (start-weighted);
# b = max(0, cov(f_true, f) / var(f)) over the map's viable karyotypes (unweighted).
# Returns list(map, b, b_raw, mu, n_b, b_domain, outcome).
fm_map_size <- function(map, truth, x0) {
  tt <- truth[match(map$k, truth$karyotype), , drop = FALSE]
  use <- tt$viable %in% TRUE & is.finite(tt$fitness) & is.finite(map$mean)
  slope <- function(u) {
    if (sum(u) < 2L || stats::var(map$mean[u]) <= 0) return(NA_real_)
    stats::cov(tt$fitness[u], map$mean[u]) / stats::var(map$mean[u])
  }
  b_raw <- slope(use)
  dom_use <- use & map$in_domain %in% TRUE
  x <- fm_on(x0, map$k)
  if (!is.finite(b_raw) || sum(x) <= 0) {
    return(list(map = NULL, b = NA_real_, b_raw = b_raw, mu = NA_real_, n_b = sum(use),
                b_domain = if ("in_domain" %in% names(map)) slope(dom_use) else NA_real_, outcome = "slope not defined"))
  }
  mu <- sum(x * map$mean) / sum(x)
  b <- max(0, b_raw)
  out <- map
  out$mean <- mu + b * (map$mean - mu)
  list(map = out, b = b, b_raw = b_raw, mu = mu, n_b = sum(use),
       b_domain = if ("in_domain" %in% names(map)) slope(dom_use) else NA_real_, outcome = "ok")
}

# Item H (note 9; version 3, Tao 2026-12-12, E3 F12; comment corrected in version 4, E3 re-check 1 R1): the
# karyotypes of KARST's map, no other. On KARST's domain KARST's value; outside it the value of the comparator
# build's own landscape table + c_A where that table has a row for the karyotype (`source == "table"`; without a
# `source` column every row is a table row, RECORD_SPEC 4), else KARST's value. The table holds the frequent
# karyotypes, their neighbours and the neighbours of those (the last with the build's own kriged values); all are
# table rows. No value from outside the build's own landscape table enters (not alfak-dev's separate kriging
# object applied to other karyotypes, not the alfak-main reconstruction: rows labelled otherwise). alfak-only
# karyotypes are not added, so the start of the forecast equals the KARST baseline's.
# c_A = start-weighted mean of f_K - f_alfak over the domain karyotypes with a table value (0 if none, logged).
fm_alfak_table <- function(map_alfak) {
  if ("source" %in% names(map_alfak)) map_alfak[map_alfak$source %in% "table", , drop = FALSE] else map_alfak
}
fm_map_hybrid <- function(map_karst, map_alfak, x0) {
  tab <- fm_alfak_table(map_alfak)
  fK <- stats::setNames(map_karst$mean, map_karst$k)
  fA <- stats::setNames(tab$mean, tab$k)
  dom <- map_karst$k[map_karst$in_domain %in% TRUE]
  c_A <- fm_align_constant(fK, fA, x0, dom)
  anchored <- is.finite(c_A)
  if (!anchored) c_A <- 0
  out <- map_karst
  outside <- !(out$in_domain %in% TRUE) & out$k %in% names(fA)
  out$mean[outside] <- fA[out$k[outside]] + c_A
  rownames(out) <- NULL
  list(map = out, c_A = c_A, anchored = anchored, n_from_alfak = sum(outside),
       n_karst_kept_outside = sum(!(map_karst$in_domain %in% TRUE)) - sum(outside),
       n_alfak_not_table = nrow(map_alfak) - nrow(tab),
       n_alfak_only_not_added = length(setdiff(tab$k, map_karst$k)))
}

# Forecast outcome of a fit record before any forecast (note 6; version 3, Tao 2026-12-12, E3 F4): "ok" when
# the fit has status ok and a usable map; "fit failed: <message>" for a fit with status error; "fit has no map"
# for a fit with status ok but no alfak-format map (for example no karyotype with minobs cells: the fit is kept
# and scored in package D, its forecast is this recorded outcome); "map empty or not finite" otherwise.
fm_fit_outcome <- function(fit) {
  if (!identical(fit$status, "ok")) {
    return(paste("fit failed:", if (is.null(fit$message) || is.na(fit$message)) "" else fit$message))
  }
  m <- fit$map
  if (is.null(m) || !is.data.frame(m) || !all(c("k", "mean") %in% names(m))) return("fit has no map")
  if (!nrow(m) || any(!is.finite(m$mean)) || anyDuplicated(m$k)) return("map empty or not finite")
  "ok"
}

# ---- 5. Pairing and evaluable (note 6, 7) --------------------------------------------------------

# When `scores` has an `arm` column: every row must serve arm `arm`, that is arm == `arm` or "both"
# (RECORD_SPEC 1; the readers select with kn_run2_in_arm). A score table without `arm` passes.
fm_check_arm_rows <- function(scores, arm) {
  if (!"arm" %in% names(scores)) return(invisible(TRUE))
  bad <- !(scores$arm %in% c(arm, "both"))
  if (any(bad)) stop("Score rows of another arm (", paste(unique(scores$arm[bad]), collapse = ", "),
                     ") in a statistic of arm ", arm, ".", call. = FALSE)
  invisible(TRUE)
}

# `scores`: one row per unit x method with unit_id, base_id, horizon, rate_level, method, status ("ok"
# or a recorded outcome text; no row = missing), truth_valid (the horizon's scored_forecast) and the
# measure columns. Paired comparison of method a against method b on `value`, through D1's km_pair
# (unit = data set x horizon in place of D1's data set). Returns km_pair's columns plus horizon.
fm_pair <- function(scores, a, b, value) {
  s <- scores[scores$method %in% c(a, b), , drop = FALSE]
  st <- data.frame(dataset_id = s$unit_id, base_id = s$base_id, variant = s$method,
                   status = ifelse(s$status == "ok", "ok", "error"), truth_valid = s$truth_valid %in% TRUE,
                   v = as.numeric(s[[value]]), stringsAsFactors = FALSE)
  names(st)[names(st) == "v"] <- value
  p <- km_pair(st, a, b, value, "difference")
  p$horizon <- scores$horizon[match(p$dataset_id, scores$unit_id)]
  names(p)[names(p) == "dataset_id"] <- "unit_id"
  p
}

# The comparator column (note 8.1): for each unit the row of the build chosen for its base landscape.
# `choice`: named character vector base_id -> build. The rows get method "comparator".
fm_comparator_rows <- function(scores, choice) {
  b <- scores[scores$method %in% fm_rules$builds, , drop = FALSE]
  ch <- unname(choice[as.character(b$base_id)])
  b <- b[!is.na(ch) & b$method == ch, , drop = FALSE]
  b$method <- rep("comparator", nrow(b))
  b
}

# Units evaluable for every method of `methods` together (note 9, cause rule step 1): truth valid and
# every method's row present with status "ok" and a finite value of every column in `values`.
fm_common_units <- function(scores, methods, values) {
  s <- scores[scores$method %in% methods, , drop = FALSE]
  good <- s$status == "ok" & s$truth_valid %in% TRUE
  for (v in values) good <- good & is.finite(as.numeric(s[[v]]))
  n_good <- tapply(good, s$unit_id, sum)
  n_row <- tapply(rep(1L, nrow(s)), s$unit_id, sum)
  ids <- names(n_good)[n_good == length(methods) & n_row == length(methods)]
  sort(ids)
}

# ---- 6. Bootstrap (note 7) ------------------------------------------------------------------------

# Resample indices of base landscapes. km_boot_median (D1) returns no indices, so this file draws its
# own, with D1's seed rule and the same steps as km_boot_median (base ids in radix order, km_seed(key),
# Mersenne-Twister / Inversion / Rejection, one matrix of n_boot rows); the caller's random state is
# restored. With the same key and the same base landscapes the draws equal km_boot_median's (tested).
# Returns list(base = sorted ids, idx = n_boot x n matrix of positions).
fm_boot_indices <- function(base_ids, key, n_boot = fm_rules$n_boot) {
  ids <- sort(unique(as.character(base_ids)), method = "radix")
  n <- length(ids)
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
  idx <- if (n) matrix(sample.int(n, n * n_boot, replace = TRUE), nrow = n_boot) else matrix(integer(0), n_boot, 0)
  list(base = ids, idx = idx)
}

fm_interval <- function(x, conf = fm_rules$conf) {
  x <- x[is.finite(x)]
  if (!length(x)) return(c(NA_real_, NA_real_))
  a <- (1 - conf) / 2
  stats::quantile(x, c(a, 1 - a), names = FALSE)
}

# ---- 7. Statistics of a group (note 7, 8.2) --------------------------------------------------------

# Spearman correlation of the observed distance `base` and the predicted distance `pred0` (ranks, ties
# averaged). NA below 3 values or when `base` is constant; 0 when `pred0` is constant (version 3, E3 F11:
# a forecast that ranks nothing has no rank information, as D1's km_rank_correlation; note 2.5).
fm_spearman <- function(base, pred0) {
  ok <- is.finite(base) & is.finite(pred0)
  base <- base[ok]; pred0 <- pred0[ok]
  if (length(base) < 3L || stats::sd(base) == 0) return(NA_real_)
  if (stats::sd(pred0) == 0) return(0)
  stats::cor(base, pred0, method = "spearman")
}

# Log-score statistic from paired values (unit level, `paired` = a - b): base-landscape means
# (km_landscape_means), median over base landscapes with its interval (km_boot_median, the same draws
# as fm_boot_indices). Status "not evaluable" below min_base base landscapes.
fm_stat_mean <- function(pairs, key, rules = fm_rules) {
  ev <- pairs[pairs$evaluable, , drop = FALSE]
  lm <- km_landscape_means(ev$base_id, ev$paired)
  out <- data.frame(key = key, n_units = nrow(ev), n_base = nrow(lm), estimate = NA_real_,
                    ci_low = NA_real_, ci_high = NA_real_, status = "not evaluable", stringsAsFactors = FALSE)
  if (nrow(lm) >= rules$min_base) {
    b <- km_boot_median(lm$base_id, lm$value, key, rules$n_boot, rules$conf)
    out$estimate <- b[["median"]]; out$ci_low <- b[["ci_low"]]; out$ci_high <- b[["ci_high"]]
    out$status <- "ok"
  }
  out
}

# Fig. 2d difference on a paired unit table `u` (columns base_id, horizon, base, pred0_a, pred0_b):
# per horizon rho_a - rho_b; horizons with fewer than min_units_rho units are left out; the estimate is
# the mean over the horizons kept. Returns list(estimate, by_horizon, horizons).
fm_rho_diff <- function(u, rules = fm_rules, horizons = NULL) {
  hs <- sort(unique(u$horizon))
  by <- do.call(rbind, lapply(hs, function(h) {
    x <- u[u$horizon == h, , drop = FALSE]
    data.frame(horizon = h, n_units = nrow(x), rho_a = fm_spearman(x$base, x$pred0_a),
               rho_b = fm_spearman(x$base, x$pred0_b), stringsAsFactors = FALSE)
  }))
  if (is.null(by)) by <- data.frame(horizon = numeric(0), n_units = integer(0), rho_a = numeric(0), rho_b = numeric(0))
  by$diff <- by$rho_a - by$rho_b
  if (is.null(horizons)) horizons <- by$horizon[by$n_units >= rules$min_units_rho]
  d <- by$diff[match(horizons, by$horizon)]
  list(estimate = if (length(horizons) && all(is.finite(d))) mean(d) else NA_real_, by_horizon = by, horizons = horizons)
}

# Fig. 2d statistic with its cluster-bootstrap interval (note 7): base landscapes resampled with all
# their units, the rho recomputed per horizon on the resampled multiset; the horizons kept are those
# of the full table. Status "not evaluable" below min_base base landscapes or without a kept horizon.
fm_stat_rho <- function(u, key, rules = fm_rules) {
  full <- fm_rho_diff(u, rules)
  n_base <- length(unique(u$base_id))
  out <- data.frame(key = key, n_units = nrow(u), n_base = n_base, estimate = full$estimate,
                    ci_low = NA_real_, ci_high = NA_real_, n_boot_na = NA_integer_,
                    horizons = paste(full$horizons, collapse = ";"), status = "not evaluable", stringsAsFactors = FALSE)
  if (n_base < rules$min_base || !length(full$horizons) || !is.finite(full$estimate)) return(out)
  bi <- fm_boot_indices(u$base_id, key, rules$n_boot)
  rows_of <- split(seq_len(nrow(u)), factor(as.character(u$base_id), levels = bi$base))
  boot <- apply(bi$idx, 1L, function(ix) {
    r <- unlist(rows_of[ix], use.names = FALSE)
    fm_rho_diff(u[r, , drop = FALSE], rules, full$horizons)$estimate
  })
  ci <- fm_interval(boot, rules$conf)
  out$ci_low <- ci[1]; out$ci_high <- ci[2]; out$n_boot_na <- sum(!is.finite(boot)); out$status <- "ok"
  out
}

# Paired Fig. 2d table of methods a and b: units where both are evaluable on pred0 and base.
fm_rho_units <- function(scores, a, b) {
  ids <- fm_common_units(scores, c(a, b), c("pred0", "base"))
  sa <- scores[scores$method == a & scores$unit_id %in% ids, , drop = FALSE]
  sb <- scores[scores$method == b & scores$unit_id %in% ids, , drop = FALSE]
  sb <- sb[match(sa$unit_id, sb$unit_id), , drop = FALSE]
  data.frame(unit_id = sa$unit_id, base_id = as.character(sa$base_id), horizon = sa$horizon, base = sa$base,
             pred0_a = sa$pred0, pred0_b = sb$pred0, stringsAsFactors = FALSE)
}

# ---- 8. Comparator by cross-fitting (note 8.1) ----------------------------------------------------

# Folds of a group's base landscapes: sorted by SHA-256 of "E1|fold|<group>|<base_id>", then 1, 2, 1, 2.
fm_folds <- function(base_ids, group) {
  ids <- sort(unique(as.character(base_ids)), method = "radix")
  h <- vapply(ids, function(b) digest::digest(enc2utf8(paste("E1", "fold", group, b, sep = "|")),
                                              algo = "sha256", serialize = FALSE), "")
  o <- order(h, ids)
  stats::setNames(rep_len(c(1L, 2L), length(ids))[order(o)], ids)
}

# The build chosen for each base landscape (named vector base_id -> build) on one measure.
# For fold j the build that is better on fold 3 - j (log score: median over base landscapes of the
# mean of LS_dev - LS_main; Fig. 2d: mean over horizons of rho_dev - rho_main); a tie or too few base
# landscapes / units in the other fold gives rules$tie_build. `detail` attribute: one row per fold.
# `planned_base`: the group's planned base landscapes (from the task table; version 3, E3 F10). The folds
# are made from them, so a base landscape without score rows changes no other base landscape's fold.
fm_choose_comparator <- function(scores, group, planned_base, measure = c("log_score", "fig2d"), rules = fm_rules) {
  measure <- match.arg(measure)
  dev <- rules$builds[1]; main <- rules$builds[2]
  all_base <- sort(unique(as.character(planned_base)), method = "radix")
  extra <- setdiff(as.character(scores$base_id), all_base)
  if (length(extra)) stop("Score rows of base landscapes that are not planned for the group: ",
                          paste(utils::head(extra, 5), collapse = ", "), call. = FALSE)
  folds <- fm_folds(all_base, group)
  choice <- stats::setNames(rep(rules$tie_build, length(all_base)), all_base)
  detail <- list()
  for (j in 1:2) {
    other <- names(folds)[folds == 3L - j]
    s <- scores[as.character(scores$base_id) %in% other, , drop = FALSE]
    value <- NA_real_; n_used <- 0L
    if (measure == "log_score") {
      p <- fm_pair(s, dev, main, "log_score")
      lm <- km_landscape_means(p$base_id[p$evaluable], p$paired[p$evaluable])
      n_used <- nrow(lm)
      if (n_used >= rules$min_base_fold) value <- stats::median(lm$value)
    } else {
      u <- fm_rho_units(s, dev, main)
      r <- fm_rho_diff(u, rules)
      n_used <- length(r$horizons)
      value <- r$estimate
    }
    pick <- if (is.finite(value) && value > 0) dev else if (is.finite(value) && value < 0) main else rules$tie_build
    choice[names(folds)[folds == j]] <- pick
    detail[[j]] <- data.frame(fold = j, from_fold = 3L - j, value = value, n_used = n_used, build = pick,
                              stringsAsFactors = FALSE)
  }
  attr(choice, "detail") <- do.call(rbind, detail)
  attr(choice, "folds") <- folds
  choice
}

# ---- 9. The deficit rule (note 8.2) --------------------------------------------------------------

# One group, one arm, one measure. `scores`: the group's verdict rows (fm_decides) of one arm, with the
# methods "karst", "alfak-dev", "alfak-main". Returns a one-row data frame with the statistic, the
# interval, deficit (TRUE / FALSE / NA when not evaluable) and the comparator choice per fold.
# The rows must be those of one arm as selected by kn_run2_in_arm (arm == a or arm == "both",
# RECORD_SPEC 1); fm_check_arm_rows stops otherwise. `planned_base`: see fm_choose_comparator.
fm_deficit <- function(scores, group, arm, planned_base, measure = c("log_score", "fig2d"), rules = fm_rules) {
  measure <- match.arg(measure)
  fm_check_arm_rows(scores, arm)
  choice <- fm_choose_comparator(scores, group, planned_base, measure, rules)
  s <- rbind(scores[scores$method == "karst", , drop = FALSE], fm_comparator_rows(scores, choice))
  key <- paste("E1", "boot", arm, group, measure, "karst-comparator", sep = "|")
  st <- if (measure == "log_score") fm_stat_mean(fm_pair(s, "karst", "comparator", "log_score"), key, rules) else
    fm_stat_rho(fm_rho_units(s, "karst", "comparator"), key, rules)
  d <- attr(choice, "detail")
  data.frame(group = group, arm = arm, measure = measure, st[c("n_units", "n_base", "estimate", "ci_low", "ci_high", "status")],
             deficit = if (st$status == "ok") st$ci_high < 0 else NA,
             comparator_fold1 = d$build[d$fold == 1], comparator_fold2 = d$build[d$fold == 2],
             stringsAsFactors = FALSE)
}

# ---- 10. The cause rule (note 9) ---------------------------------------------------------------

# Deficit group, measure, item. `scores` holds the methods "karst", the item's variant `item` and the
# two builds; `choice` is the comparator choice of the deficit (fm_choose_comparator, held fixed).
# On the units evaluable for KARST, the item and the comparator together: D (karst - comparator),
# D_i (item - comparator), G (item - karst), with the same resample indices; psi = 1 - D_i / D.
# The cause goes on when psi >= psi_min and the lower end of G's interval is above 0.
fm_cause <- function(scores, item, choice, group, arm, measure = c("log_score", "fig2d"), rules = fm_rules) {
  measure <- match.arg(measure)
  fm_check_arm_rows(scores[scores$method != item, , drop = FALSE], arm)
  s <- rbind(scores[scores$method %in% c("karst", item), , drop = FALSE], fm_comparator_rows(scores, choice))
  vals <- if (measure == "log_score") "log_score" else c("pred0", "base")
  ids <- fm_common_units(s, c("karst", item, "comparator"), vals)
  s <- s[s$unit_id %in% ids, , drop = FALSE]
  key <- paste("E1", "boot", arm, group, measure, paste0("cause-", item), sep = "|")
  na_row <- function(status) data.frame(group = group, arm = arm, measure = measure, item = item, n_units = length(ids),
                                        n_base = length(unique(s$base_id)), D = NA_real_, D_i = NA_real_, G = NA_real_,
                                        G_ci_low = NA_real_, G_ci_high = NA_real_, psi = NA_real_, goes_on = FALSE,
                                        status = status, stringsAsFactors = FALSE)
  if (length(unique(s$base_id)) < rules$min_base) return(na_row("not evaluable"))
  wide <- function(m, col) { x <- s[s$method == m, , drop = FALSE]; stats::setNames(as.numeric(x[[col]]), x$unit_id)[ids] }
  base_of <- as.character(s$base_id[match(ids, s$unit_id)])
  bi <- fm_boot_indices(base_of, key, rules$n_boot)
  if (measure == "log_score") {
    k <- wide("karst", "log_score"); it <- wide(item, "log_score"); cm <- wide("comparator", "log_score")
    means <- function(v) { lm <- km_landscape_means(base_of, v); lm$value[match(bi$base, lm$base_id)] }
    mD <- means(k - cm); mDi <- means(it - cm); mG <- means(it - k)
    D <- stats::median(mD); D_i <- stats::median(mDi); G <- stats::median(mG)
    bootG <- apply(bi$idx, 1L, function(ix) stats::median(mG[ix]))
  } else {
    hz <- s$horizon[match(ids, s$unit_id)]
    bs <- wide("karst", "base")
    u_of <- function(pa, pb) data.frame(base_id = base_of, horizon = hz, base = bs, pred0_a = pa, pred0_b = pb)
    pk <- wide("karst", "pred0"); pi_ <- wide(item, "pred0"); pc <- wide("comparator", "pred0")
    rD <- fm_rho_diff(u_of(pk, pc), rules)
    hs <- rD$horizons
    D <- rD$estimate
    D_i <- fm_rho_diff(u_of(pi_, pc), rules, hs)$estimate
    G <- fm_rho_diff(u_of(pi_, pk), rules, hs)$estimate
    rows_of <- split(seq_along(ids), factor(base_of, levels = bi$base))
    bootG <- if (length(hs)) apply(bi$idx, 1L, function(ix) {
      r <- unlist(rows_of[ix], use.names = FALSE)
      fm_rho_diff(u_of(pi_, pk)[r, , drop = FALSE], rules, hs)$estimate
    }) else NA_real_
  }
  if (!is.finite(D) || !is.finite(D_i) || !is.finite(G)) return(na_row("not evaluable"))
  if (D >= 0) return(na_row("not evaluable (no deficit on the common units)"))
  ci <- fm_interval(bootG, rules$conf)
  psi <- 1 - D_i / D
  data.frame(group = group, arm = arm, measure = measure, item = item, n_units = length(ids),
             n_base = length(bi$base), D = D, D_i = D_i, G = G, G_ci_low = ci[1], G_ci_high = ci[2], psi = psi,
             goes_on = isTRUE(psi >= rules$psi_min) && isTRUE(ci[1] > 0), status = "ok", stringsAsFactors = FALSE)
}

# ---- 11. Input contract checks (note 10) ------------------------------------------------------------

fm_target_fields <- c("dataset_id", "parent", "U", "ref_set", "f0", "horizons")
fm_target_horizon_fields <- c("target_day", "scored_forecast", "draw", "truth_on_U", "truth_out_cells",
                              "truth_out_karyotypes", "S_size", "truth_cells")
fm_run_fields <- c("dataset_id", "method", "arm", "variant", "beta_fit", "beta_forecast", "fit_ids", "map",
                   "x0", "start_share", "engine", "replicates", "q", "status")

# Stops unless the target record holds what note 10.1 asks for and is consistent.
fm_check_target <- function(target) {
  miss <- setdiff(fm_target_fields, names(target))
  if (length(miss)) stop("The target record lacks: ", paste(miss, collapse = ", "), call. = FALSE)
  for (h in names(target$horizons)) {
    th <- target$horizons[[h]]
    miss <- setdiff(fm_target_horizon_fields, names(th))
    if (length(miss)) stop("Horizon ", h, " of the target record lacks: ", paste(miss, collapse = ", "), call. = FALSE)
    if (!all(names(th$truth_on_U) %in% target$U)) stop("truth_on_U has a karyotype outside U.", call. = FALSE)
    if (abs(sum(th$truth_on_U) + th$truth_out_cells - th$truth_cells) > 1e-6) {
      stop("truth_on_U + truth_out_cells must equal truth_cells.", call. = FALSE)
    }
    if (th$S_size < length(union(target$U, names(th$draw[th$draw > 0])))) stop("S_size is smaller than U and the draw.", call. = FALSE)
    if (sum(th$draw) != fm_rules$target_depth) stop("The target draw does not hold ", fm_rules$target_depth, " cells.", call. = FALSE)
  }
  invisible(TRUE)
}

# Stops unless the run record holds what note 10.2 asks for and its forecasts lie on U (note 1.1).
fm_check_run <- function(run, U) {
  miss <- setdiff(fm_run_fields, names(run))
  if (length(miss)) stop("The run record lacks: ", paste(miss, collapse = ", "), call. = FALSE)
  if (!run$method %in% c("karst", fm_rules$builds, "ref_neutral", "ref_true_landscape")) {
    stop("Unknown method in the run record: ", run$method, call. = FALSE)
  }
  if (!run$arm %in% fm_rules$arms) stop("Unknown arm in the run record: ", run$arm, call. = FALSE)
  if (!run$variant %in% fm_rules$variants) stop("Unknown variant in the run record: ", run$variant, call. = FALSE)
  if (!all(names(run$status) %in% as.character(fm_rules$horizons))) {
    stop("`status` must be named by horizon (11, 26, 70).", call. = FALSE)
  }
  if (!is.data.frame(run$fit_ids) || !all(c("fit_id", "sha256") %in% names(run$fit_ids))) {
    stop("`fit_ids` must be a data frame with fit_id and sha256 (RECORD_SPEC 7).", call. = FALSE)
  }
  # version 3 (Tao 2026-12-12, Q3; comment corrected in version 4): no value from outside the build's own
  # landscape table enters a deciding statistic, so an alfak forecast map holds the table's rows only (which
  # include the build's own kriged values of the table; not the separate kriging object, not the reconstruction).
  if (run$method %in% fm_rules$builds && is.data.frame(run$map) && "source" %in% names(run$map) &&
      !all(run$map$source %in% "table")) {
    stop("An alfak forecast map holds rows that are not rows of the build's own landscape table.", call. = FALSE)
  }
  for (h in names(run$q)) {
    q <- run$q[[h]]
    if (!is.null(q) && !all(names(q[q > 0]) %in% U)) stop("The forecast at horizon ", h, " has mass outside U.", call. = FALSE)
  }
  invisible(TRUE)
}
