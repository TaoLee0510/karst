# Step 3 of the beyond-prior study: from the development fits to the decisions of plan sections 8.2 and
# 8.3, the inputs of 8.4, and what is reported beside them (PLAN_Ver4.md sections 6, 8.2-8.5, log of
# 2026-12-06; design notes step3/design/NOTE_P0.md, NOTE_P1.md, SUMMARY.md; log/G3a.md; brief W3.4s).
# Written by W3.4s (claude-opus-5-5).
#
# Needs step 1's R/bp_measures.R and R/bp_analyse.R (sourced unchanged, measures unchanged) and the
# driver study's helpers (bp_source_drv()). Every rule's formula is written out in log/W3.4s.md.
#
# Layers:
#   1. Exact bootstrap quantile of the median over landscapes (s3_exact_*), the fixed-seed bootstrap beside.
#   2. Labels, forms, K0c's path and reading at T, A0s's keep rule, K1d's truth.
#   3. Per data set (s3_dataset_task()): step 1's bp_dataset_task() on every fit configuration, K0c path
#      fits and A0s starts as their own labels, plus the edge RMSE (N-d), K0c / A0s / pool / K1d records,
#      the comparators' equality with their step-1 records.
#   4. K0c's calibration of T (s3_k0c_calibrate()).
#   5. Collect (s3_collect()): K0c read at T, the criteria G-a, G-b, G-c, 8.3's conditions 1-3, N-a to N-d,
#      the choice within a place (8.2), the inputs of 8.4, and the tables reported beside.

`%||%` <- function(a, b) if (is.null(a)) b else a

# ---- 0. Constants fixed before any fit (plan 6, 8.3, 8.5; notes; G3a; log 2026-12-06 04:03) --------------

s3_rules <- list(
  min_landscapes = 10L,          # fewer: "not evaluable" = not passed (plan section 2; P0-8 withdrawn)
  probs = c(0.025, 0.975),       # every rule's interval: the exact 2.5% and 97.5% points
  prob_tol = 1e-12,              # P(median <= v) >= p is tested as >= p - 1e-12 (floating point only)
  n_boot = 10000L, boot_seed = 20261205L,   # the fixed-seed bootstrap reported beside (does not decide)
  gain = 0.10,                   # G-a, G-c: median paired gain >= 0.10, interval above 0
  gb_floor_b = -0.03,            # G-b: timing (b) median not below -0.03
  c2_floor = -0.03,              # 8.3 condition 2: median not below -0.03
  overshoot_median = 1.15,       # 8.3 condition 3 / 8.4 O-1: median level <= 1.15
  overshoot_value = 1.5,         # ... share of landscapes above 1.5
  overshoot_share = 0.20,        # ... at most 0.20
  na_rmse = 1.02, na_spearman = 0.01, na_coverage = 0.02,   # N-a
  na_rmse_distances = 0:2, na_spearman_distances = 0L, na_coverage_distances = 0:2,
  nb_rmse = 1.02, nb_sign = 0.01, nb_distances = 0:2,       # N-b
  short_interval = 14,           # N-b: TB-D controls with an interval of 14 days or less
  short_scenarios = "^short_", short_required = 2L,   # N-b: TB-O short_30d, short_60d (development: short_500_700_30d / _60d)
  nc_code1 = 0.05, nc_time = 2,  # N-c
  nc_time_reported_only = "K0c", # N-c: forms whose median-seconds part is reported, not deciding (Tao 2026-12-06 11:43, choice b)
  nd_ratio = 1.02, nd_distance = 1L,                        # N-d: edge RMSE at distance 1
  k0c_grid = c(0, 1, 2, 3, 4, 5, 6, 8, 10),                 # K0c: T from this grid
  k0c_rare = 0.05,               # "rare" = at most 5% of the TB-O development core data sets (4 of 96)
  k0c_n_expected = 96L,
  k0c_C = log(0.01)^2 / (2 * 1.5^2),                        # 4.712798: constant of a non-empty S
  eigen_tol = 2e-3,              # K0c eligibility and A0s's "healthy inner Hessian"
  g_tol = 1e-6,                  # stored gain G against the gain recomputed from the V's
  tie = 0.01,                    # 8.2: gains within 0.01 tie; the simpler form wins
  eps = 1e-9,                    # floating-point allowance on thresholds only
  k1d_order = 0.99, k1d_cover = 0.90, k1d_z = 1.96, k1d_status_breaks = c(0.1, 0.5),
  effects = c("1.1", "1.3", "2"), tests = c("P-A", "P-B"), timings = c("a", "b"), pooled = "pooled_1.3_2"
)

# The forms of step 3 and where each is judged (8.3 table; Tao 2026-12-06: B7b is P0's oracle, B7 beside).
# order: simplicity within the place (ties go to the lower order): P0 K0a, K0b, K0c (NOTE_P0 2.2 item 5);
# P1 K1a (majors only), then K1a with the wide pool (the same form with a larger pool).
s3_forms <- data.frame(
  form = c("K0a", "K0b", "K0c", "K1a", "K1a_wide"),
  place = c("P0", "P0", "P0", "P1", "P1"),
  order = c(1L, 2L, 3L, 1L, 2L),
  label = c("K0a@A0", "K0b@A0", "K0c@A0", "K1a@A0", "K1a_wide@A0"),
  oracle_label = c("K0a@B7b", "K0b@B7b", "K0c@B7b", "K1a@A1", "K1a_wide@A1"),
  oracle_comparator = c("B7b@A0", "B7b@A0", "B7b@A0", "A1", "A1"),
  beside_label = c("K0a@B7", "K0b@B7", "K0c@B7", NA, NA),
  beside_comparator = c("B7@A0", "B7@A0", "B7@A0", NA, NA),
  stringsAsFactors = FALSE)
s3_comparators <- c("A0", "A1", "B7b@A0", "B7@A0")

# ---- 1. Exact bootstrap quantile of the median ----------------------------------------------------------
#
# z: the n landscape values (NA left out before; the caller counts them). A resample draws n of the n
# positions with replacement. Sorted positions 1..n (ties in value kept as distinct positions with equal
# value). N_i = number of draws at positions <= i ~ Binomial(n, i/n).
#   odd n, k = (n+1)/2: median = X_(k);  P(X_(k) <= z_(i)) = P(N_i >= k).
#   even n, k = n/2:   median = (X_(k) + X_(k+1)) / 2, with
#     H(i, j) = P(X_(k) <= pos i, X_(k+1) <= pos j) = P(N_i >= k, N_j >= k+1) for i <= j
#             = sum_{a >= k} P(N_i = a) P(Binomial(n - a, (j - i)/(n - i)) >= k + 1 - a),
#     H(i, j) = P(N_j >= k + 1) for j < i,  H(0, .) = 0,
#     P(median <= v) = sum_i [H(i, J_i) - H(i - 1, J_i)],  J_i = max{j : z_j <= 2v - z_i}.
# The p-quantile is the smallest value v of the median's support with P(median <= v) >= p (NOTE_P0 2.1).

s3_H <- function(i, j, n, k) {
  if (i <= 0L || j <= 0L) return(0)
  if (j < i) return(stats::pbinom(k, n, j / n, lower.tail = FALSE))
  if (j == i) return(stats::pbinom(k, n, i / n, lower.tail = FALSE))
  a <- k:n
  sum(stats::dbinom(a, n, i / n) * stats::pbinom(k - a, n - a, (j - i) / (n - i), lower.tail = FALSE))
}

# P(median <= v) for sorted z (no NA).
s3_median_cdf <- function(z, v) {
  n <- length(z)
  tol <- 1e-12 * max(1, abs(z))
  if (n %% 2L == 1L) {
    k <- (n + 1L) / 2L
    J <- sum(z <= v + tol)
    return(stats::pbinom(k - 1L, n, J / n, lower.tail = FALSE))
  }
  k <- n / 2L
  s <- 0
  for (i in seq_len(n)) {
    J <- sum(z <= 2 * v - z[[i]] + 2 * tol)
    if (J < i) next
    s <- s + s3_H(i, J, n, k) - s3_H(i - 1L, J, n, k)
  }
  min(max(s, 0), 1)
}

# Support of the bootstrap median (sorted, unique).
s3_median_support <- function(z) {
  z <- sort(z)
  if (length(z) %% 2L == 1L) return(unique(z))
  sort(unique(as.vector(outer(z, z, "+")[upper.tri(diag(length(z)), diag = TRUE)] / 2)))
}

# Exact p-quantile(s) of the bootstrap median of z (NA removed first). Binary search over the support.
s3_exact_quantile <- function(z, p, prob_tol = s3_rules$prob_tol) {
  z <- sort(z[!is.na(z)])
  if (!length(z)) return(rep(NA_real_, length(p)))
  s <- s3_median_support(z)
  vapply(p, function(pp) {
    lo <- 1L
    hi <- length(s)
    while (lo < hi) {
      mid <- (lo + hi) %/% 2L
      if (s3_median_cdf(z, s[[mid]]) >= pp - prob_tol) hi <- mid else lo <- mid + 1L
    }
    s[[lo]]
  }, numeric(1))
}

# The whole distribution (for checks): support and probability.
s3_exact_distribution <- function(z) {
  z <- sort(z[!is.na(z)])
  s <- s3_median_support(z)
  cdf <- vapply(s, function(v) s3_median_cdf(z, v), numeric(1))
  data.frame(value = s, cdf = cdf, prob = diff(c(0, cdf)))
}

# Brute force for small n: every resample as a count vector (composition of n into n parts) with its
# multinomial probability; the resample's median from the counts. Independent of the formula above.
s3_bruteforce_distribution <- function(z) {
  z <- sort(z)
  n <- length(z)
  comps <- list()
  rec <- function(prefix, left, slots) {
    if (slots == 1L) { comps[[length(comps) + 1L]] <<- c(prefix, left); return(invisible()) }
    for (a in 0:left) rec(c(prefix, a), left - a, slots - 1L)
  }
  rec(integer(), n, n)
  med <- prob <- numeric(length(comps))
  for (r in seq_along(comps)) {
    cnt <- comps[[r]]
    x <- rep(z, cnt)
    med[[r]] <- stats::median(x)
    prob[[r]] <- exp(lfactorial(n) - sum(lfactorial(cnt)) - n * log(n))
  }
  a <- stats::aggregate(prob, list(value = signif(med, 12)), sum)
  names(a)[2] <- "prob"
  a$cdf <- cumsum(a$prob)
  a
}

# One cell's statistic from per-landscape values `lv` (named; NA = landscape in the cell without a value):
# landscapes without a value are left out first and counted (n_missing); median; exact interval;
# fixed-seed bootstrap beside (step 1's bp_boot_median() on the same values; seed 20261205; does not decide).
s3_exact_cell <- function(lv, rules = s3_rules) {
  v <- lv[!is.na(lv)]
  n <- length(v)
  out <- data.frame(n_landscapes = n, n_missing = sum(is.na(lv)), median = NA_real_, ci_low = NA_real_,
                    ci_high = NA_real_, seed_ci_low = NA_real_, seed_ci_high = NA_real_,
                    enough = n >= rules$min_landscapes, share_above = NA_real_)
  if (!n) return(out)
  q <- s3_exact_quantile(unname(v), rules$probs, rules$prob_tol)
  b <- bp_boot_median(unname(v), utils::modifyList(bp_rules, list(n_boot = rules$n_boot, boot_seed = rules$boot_seed)))
  out$median <- stats::median(v)
  out$ci_low <- q[[1L]]
  out$ci_high <- q[[2L]]
  out$seed_ci_low <- b$ci_low
  out$seed_ci_high <- b$ci_high
  out$share_above <- mean(v > rules$overshoot_value)
  out
}

# The statistic of a cell for a per-data-set vector x (named by dataset_id): step 1's per-landscape values
# (bp_landscape_values(): mean per landscape; pooled cells: mean over the effects), then s3_exact_cell().
s3_stat <- function(cell, x, rules = s3_rules) {
  lv <- bp_landscape_values(cell$rows, x, cell$pooled)
  e <- s3_exact_cell(lv, rules)
  e$n_pairs <- sum(is.finite(x[cell$rows$dataset_id]))
  e$n_both <- attr(lv, "n_both")
  e
}

# ---- 2. Labels, forms, K0c, A0s, K1d ---------------------------------------------------------------------

# Label of a task row: step 1's bp_label() (variant, "_level", "@base"); comparators keep step 1's labels.
s3_label <- function(variant, base, level) bp_label(variant, base, level)
s3_form_of <- function(label) sub("@.*$", "", sub("[.]S[0-3]@", "@", label))

# K0c: the stage table, normalised. Columns used: stage, candidate, V, G, eligible, chosen, seconds,
# min_eigen, status. Missing columns are added as NA and listed in attr "missing".
s3_k0c_stage_table <- function(raw) {
  st <- raw$forms$k0c_stages
  need <- c("stage", "S_before", "candidate", "V", "G", "eligible", "chosen", "seconds", "min_eigen", "status")
  if (is.null(st) || !is.data.frame(st)) return(structure(NULL, missing = need))
  if (!"candidate" %in% names(st) && "chromosome" %in% names(st)) st$candidate <- st$chromosome   # W3.2's name
  miss <- setdiff(need, names(st))
  for (m in miss) st[[m]] <- NA
  st$stage <- as.integer(st$stage)
  st$eligible <- as.logical(st$eligible)
  st$chosen <- as.logical(st$chosen)
  structure(st, missing = miss)
}

# Chromosomes of a set given as integers or as a label ("3,7" in W3.2's path table, "3;7" here): sorted integers.
s3_chr_vec <- function(x) {
  if (is.null(x) || !length(x)) return(integer())
  if (is.numeric(x)) return(sort(as.integer(x)))
  v <- unlist(regmatches(as.character(x), gregexpr("[0-9]+", as.character(x))))
  sort(as.integer(v))
}
s3_chr_label <- function(x) paste(s3_chr_vec(x), collapse = ";")
# The objective V of a stored fit entry (K0c path fit, A0s start): V, else posterior_objective, else the
# extract's posterior objective.
s3_entry_V <- function(e) as.numeric(e$V %||% e$posterior_objective %||% e$extract$posterior_objective %||% e$row$posterior_objective %||% NA)

# K0c: the path entries F(S_0)..F(S_3) (list of 4; an entry with status "not reached", or NULL, is not on
# the path).
s3_k0c_path <- function(raw) {
  p <- raw$forms$k0c_path
  if (is.null(p)) return(list())
  p
}
s3_k0c_reached <- function(e) !is.null(e) && !identical(as.character(e$status %||% "ok"), "not reached")

# K0c: per stage s = 1..3 the gain of every candidate recomputed from the V's, G = V(S_{s-1}) - V + C [s = 1];
# k*_s = the eligible candidate (stored eligibility) with the largest recomputed gain (ties: the first row, as
# the patch's which.max); g_s = its gain, compared with its stored G (g_mismatch); the stored `chosen` flags
# compared with k*_s (chosen_mismatch: no flag, two flags, a flag on another candidate, or a flag where none is
# eligible; W3.3b m2); the eligibility recomputed (fit ok, min_eigen >= 2e-3, finite V) against the stored one.
# V0 = V(S_0) from the path. Returns a data frame with one row per stage 1..3.
s3_k0c_summary <- function(raw, rules = s3_rules) {
  st <- s3_k0c_stage_table(raw)
  path <- s3_k0c_path(raw)
  V0 <- if (length(path) && s3_k0c_reached(path[[1L]])) s3_entry_V(path[[1L]]) else NA_real_
  if (!is.finite(V0)) V0 <- as.numeric(raw$forms$k0c_info$V0 %||% NA)
  out <- data.frame(stage = 1:3, run = FALSE, n_candidates = 0L, eligible_any = FALSE, chosen = NA_character_,
                    g = NA_real_, g_stored = NA_real_, g_mismatch = FALSE, eligible_mismatch = 0L, chosen_mismatch = FALSE,
                    candidate_seconds = 0, V_before = NA_real_, V_after = NA_real_, stringsAsFactors = FALSE)
  if (is.null(st)) return(out)
  Vprev <- V0
  for (s in 1:3) {
    r <- st[st$stage %in% s, , drop = FALSE]
    out$V_before[[s]] <- Vprev
    if (!nrow(r)) break
    out$run[[s]] <- TRUE
    out$n_candidates[[s]] <- nrow(r)
    out$candidate_seconds[[s]] <- sum(as.numeric(r$seconds), na.rm = TRUE)
    elig_re <- (is.na(r$status) | as.character(r$status) == "ok") & is.finite(as.numeric(r$min_eigen)) &
      as.numeric(r$min_eigen) >= rules$eigen_tol & is.finite(as.numeric(r$V))
    out$eligible_mismatch[[s]] <- sum(elig_re != (r$eligible %in% TRUE))
    elig <- r$eligible %in% TRUE
    out$eligible_any[[s]] <- any(elig)
    G_re <- Vprev - as.numeric(r$V) + if (s == 1L) rules$k0c_C else 0
    flags <- which(r$chosen %in% TRUE)
    if (!any(elig)) {
      out$chosen_mismatch[[s]] <- length(flags) > 0L
      break
    }
    k <- which(elig)[[which.max(ifelse(is.finite(G_re[elig]), G_re[elig], -Inf))]]
    out$chosen_mismatch[[s]] <- !(length(flags) == 1L && flags == k)
    Vc <- as.numeric(r$V[[k]])
    out$chosen[[s]] <- as.character(r$candidate[[k]])
    out$g[[s]] <- G_re[[k]]
    out$g_stored[[s]] <- as.numeric(r$G[[k]])
    out$g_mismatch[[s]] <- !isTRUE(abs(out$g[[s]] - out$g_stored[[s]]) <= rules$g_tol)
    out$V_after[[s]] <- Vc
    Vprev <- Vc
  }
  out
}

# K0c at threshold T (NOTE_P0 5.1, fix F1): the fit F(S_{s-1}) for the first stage s with no eligible
# candidate or g_s <= T; F(S_3) if g_1, g_2, g_3 all exceed T. Returns the index s* in 0..3.
s3_k0c_reading <- function(g, eligible_any, T) {
  for (s in 1:3) if (!isTRUE(eligible_any[[s]]) || !isTRUE(g[[s]] > T)) return(s - 1L)
  3L
}

# K0c: G1 of a data set (calibration): the largest stage-1 gain over its eligible candidates, recomputed
# from the V's (= g_1 of the path), -Inf if no candidate is eligible.
s3_k0c_g1 <- function(summary) if (isTRUE(summary$eligible_any[[1L]])) summary$g[[1L]] else -Inf

# K0c: the threshold T from the G1 of the calibration data sets: the smallest grid value with at most
# floor(0.05 n) data sets above it (n = 96: at most 4); "not calibratable" if T = 10 leaves more.
s3_k0c_threshold <- function(G1, rules = s3_rules) {
  n <- length(G1)
  allowed <- floor(rules$k0c_rare * n + rules$eps)
  above <- vapply(rules$k0c_grid, function(t) sum(G1 > t), integer(1))
  ok <- above <= allowed
  list(T = if (any(ok)) rules$k0c_grid[which(ok)[1L]] else NA_real_, calibratable = any(ok), n = n,
       allowed = allowed, grid = data.frame(T = rules$k0c_grid, n_above = above, ok = ok))
}

# A0s's keep rule (NOTE_P0 7.2, P0-1): the accepted fit (code 0) with the lower V; if neither is accepted,
# the one with a healthy inner Hessian (min_eigen >= 2e-3) and the lower V; else the lower V. Ties in V:
# the first start (the default's).
s3_a0s_keep <- function(V, convergence, min_eigen, rules = s3_rules) {
  V <- as.numeric(V)
  pick <- function(i) i[which.min(ifelse(is.finite(V[i]), V[i], Inf))]
  acc <- which(convergence %in% 0L & is.finite(V))
  if (length(acc)) return(list(keep = pick(acc), reason = "accepted (code 0), lower V"))
  h <- which(is.finite(min_eigen) & min_eigen >= rules$eigen_tol & is.finite(V))
  if (length(h)) return(list(keep = pick(h), reason = "none accepted; healthy inner Hessian, lower V"))
  list(keep = pick(seq_along(V)), reason = "none accepted, none healthy; lower V")
}

# K1d: true status of an unseen major at the first time point from the true expected count
# (frequency_t0 x cells counted at t0): "absent", "<0.1", "0.1-0.5", ">=0.5".
s3_k1d_status <- function(expected, rules = s3_rules) {
  b <- rules$k1d_status_breaks
  ifelse(is.na(expected) | expected <= 0, "absent", ifelse(expected < b[[1L]], "<0.1", ifelse(expected < b[[2L]], "0.1-0.5", ">=0.5")))
}

# K1d bracket (NOTE_P1 5.3 C2, fix F9): bound <= new: [bound - z sd_bound, new + z sd_new]; bound > new: from
# the lower end minus z of its sd to the upper end plus z of its sd; "new" not attainable: [bound - z sd_bound,
# Inf). Returns lo, hi, and the bare bracket.
s3_k1d_bracket <- function(bound, sd_bound, new, sd_new, attainable, z = s3_rules$k1d_z) {
  att <- attainable %in% TRUE & is.finite(new)
  lo_end_bound <- !att | bound <= new
  lo <- ifelse(lo_end_bound, bound - z * sd_bound, new - z * sd_new)
  hi <- ifelse(!att, Inf, ifelse(bound <= new, new + z * sd_new, bound + z * sd_bound))
  bare_lo <- ifelse(!att, bound, pmin(bound, new))
  bare_hi <- ifelse(!att, Inf, pmax(bound, new))
  data.frame(lo = lo, hi = hi, bare_lo = bare_lo, bare_hi = bare_hi)
}

# TRUE where any of the named logical columns is TRUE; NA when none of them exists.
s3_any_flag <- function(df, cols) {
  cols <- intersect(cols, names(df))
  if (!length(cols)) return(rep(NA, nrow(df)))
  Reduce(`|`, lapply(cols, function(c) as.logical(df[[c]]) %in% TRUE))
}

# K1d rows of one fit with the truth: unseen_range (fit table), the data set's truth, the fit's majors.
# Truth of a major = true rate minus the weighted mean true rate of the majors, with the weights the fit's
# reference used (`ref_weights`, karyotype + weight) or, when not stored, count_t0 + count_t1 of the majors.
s3_k1d_rows <- function(ur, ds, states, ref_weights = NULL, label, rules = s3_rules) {
  if (is.null(ur) || !is.data.frame(ur) || !nrow(ur) || is.null(states)) return(NULL)
  truth <- stats::setNames(ds$nodes$truth_rate, ds$nodes$karyotype)
  maj <- states[states$major, , drop = FALSE]
  if (!is.null(ref_weights) && is.data.frame(ref_weights) && nrow(ref_weights)) {
    w <- stats::setNames(as.numeric(ref_weights$weight), ref_weights$karyotype)
    wsrc <- "stored"
  } else {
    w <- stats::setNames(maj$count_t0 + maj$count_t1, maj$karyotype)
    wsrc <- "count_t0 + count_t1"
  }
  tw <- unname(truth[names(w)])
  ok <- is.finite(tw) & is.finite(w)
  ref <- if (any(ok) && sum(w[ok]) > 0) sum(w[ok] * tw[ok]) / sum(w[ok]) else NA_real_
  f0 <- ds$truth$frequency_t0
  n_t0 <- if (!is.null(ds$counts)) sum(ds$counts[, 1L]) else NA_real_
  k <- as.character(ur$karyotype)
  exp_true <- if (!is.null(f0)) { x <- unname(f0[k]); x[is.na(x)] <- 0; x * n_t0 } else rep(NA_real_, length(k))
  g <- function(n) if (n %in% names(ur)) as.numeric(ur[[n]]) else rep(NA_real_, nrow(ur))
  br <- s3_k1d_bracket(g("relative_fitness_bound"), g("relative_sd_bound"), g("relative_fitness_new"), g("relative_sd_new"),
                       if ("new_attainable" %in% names(ur)) as.logical(ur$new_attainable) else rep(NA, nrow(ur)), rules$k1d_z)
  tr <- unname(truth[k]) - ref
  data.frame(dataset_id = ds$dataset_id, label = label, karyotype = k, count_t1 = g("count_t1"),
             fit = g("relative_fitness"), fit_sd = g("relative_sd"),
             bound = g("relative_fitness_bound"), sd_bound = g("relative_sd_bound"),
             new = g("relative_fitness_new"), sd_new = g("relative_sd_new"),
             new_attainable = if ("new_attainable" %in% names(ur)) as.logical(ur$new_attainable) else NA,
             inner_restart = s3_any_flag(ur, c("inner_restart", "inner_restart_bound", "inner_restart_new")),
             scenario_failed = s3_any_flag(ur, c("scenario_failed", "failed_bound", "failed_new")),
             truth = tr, true_expected_t0 = exp_true, true_status = s3_k1d_status(exp_true, rules),
             lo = br$lo, hi = br$hi,
             # A major whose scenario failed (bound NA, or "new" NA because its search failed) has no bracket: NA, counted in health.
             covered = ifelse(s3_any_flag(ur, c("scenario_failed", "failed_bound", "failed_new")) %in% TRUE | !is.finite(br$lo), NA,
                              is.finite(tr) & tr >= br$lo & tr <= br$hi),
             covered_bare = ifelse(s3_any_flag(ur, c("scenario_failed", "failed_bound", "failed_new")) %in% TRUE | !is.finite(br$bare_lo), NA,
                                   is.finite(tr) & tr >= br$bare_lo & tr <= br$bare_hi),
             order_ok = ifelse(as.logical(ur$new_attainable %||% NA) %in% TRUE & is.finite(g("relative_fitness_new")),
                               g("relative_fitness_bound") <= g("relative_fitness_new"), NA),
             weights = wsrc, stringsAsFactors = FALSE)
}

# ---- 3. Per data set ------------------------------------------------------------------------------------

# A0s: the two start entries (forms$a0s = list(start1, start2, ...) or an unnamed list of entries with V) and
# the stored choice (1 or 2).
s3_a0s_starts <- function(raw) {
  a <- raw$forms$a0s
  if (is.null(a)) return(list())
  if (all(c("start1", "start2") %in% names(a))) return(a[c("start1", "start2")])
  Filter(function(e) is.list(e) && !is.null(e$V), a)
}
s3_a0s_kept <- function(raw) {
  a <- raw$forms$a0s
  k <- if (is.list(a)) a$kept else NULL
  as.integer(k %||% raw$forms$a0s_kept %||% raw$forms$kept %||% NA)
}

# A sub-record (K0c path fit s, A0s start i) in the form bp_fit_record() reads; NULL when not reached.
# Its platform fields come from the task's record and sidecar (one fit file, one platform).
s3_sub_record <- function(raw, side, what, i) {
  if (is.null(raw)) return(NULL)
  e <- if (what == "k0c") { p <- s3_k0c_path(raw); if (length(p) >= i + 1L) p[[i + 1L]] else NULL } else
    { a <- s3_a0s_starts(raw); if (length(a) >= i) a[[i]] else NULL }
  if (!s3_k0c_reached(e)) return(NULL)
  ex <- e$extract
  if (!is.null(ex) && is.null(ex$convergence) && !is.null(e$convergence)) ex$convergence <- e$convergence
  list(status = as.character(e$status %||% "ok"), prediction = e$prediction, extract = ex,
       seconds = as.numeric(e$seconds %||% NA), sidecar = bp_platform(raw, side))
}

# Equality of a refitted comparator with its step-1 record (the amended I1 comparison, plan log 16:43):
# predictions identical; extract states identical except trend and residual, which are compared after
# being computed by one formula (both extracts use design %*% coefficients) to 1e-12; convergence and
# posterior objective identical.
s3_equal_step1 <- function(r3, r1) {
  if (is.null(r3) || is.null(r1)) return(data.frame(available = FALSE, identical_prediction = NA, identical_states = NA,
                                                    max_trend_diff = NA_real_, identical_convergence = NA,
                                                    identical_objective = NA, max_abs_prediction_diff = NA_real_, equal = NA))
  cols <- c("karyotype", "fitness", "fitness_sd", "model_sd", "shell")
  p3 <- r3$prediction
  p1 <- r1$prediction
  ip <- !is.null(p3) && !is.null(p1) && identical(p3[intersect(cols, names(p3))], p1[intersect(cols, names(p1))])
  d <- if (!is.null(p3) && !is.null(p1)) suppressWarnings(max(abs(bp_lookup(p3, p1$karyotype) - as.numeric(p1$fitness)), na.rm = TRUE)) else NA_real_
  s3 <- r3$extract$states
  s1 <- r1$extract$states
  drop <- c("trend", "residual")
  is_ <- !is.null(s3) && !is.null(s1) && identical(s3[setdiff(names(s3), drop)], s1[setdiff(names(s1), drop)])
  td <- if (!is.null(s3) && !is.null(s1) && nrow(s3) == nrow(s1) && all(drop %in% names(s3)) && all(drop %in% names(s1)))
    suppressWarnings(max(abs(c(s3$trend - s1$trend, s3$residual - s1$residual)), na.rm = TRUE)) else NA_real_
  ic <- identical(r3$extract$convergence, r1$extract$convergence)
  io <- identical(r3$extract$posterior_objective, r1$extract$posterior_objective)
  data.frame(available = TRUE, identical_prediction = ip, identical_states = is_,
             max_trend_diff = if (is.finite(td)) td else NA_real_, identical_convergence = ic, identical_objective = io,
             max_abs_prediction_diff = if (is.finite(d)) d else NA_real_,
             equal = ip && is_ && isTRUE(td <= 1e-12) && ic && io)
}

# Edge RMSE of a prediction (the benchmark's scorer, sourced read-only through the driver study): per
# distance d, edge_rmse_d<d> and edge_rmse_rel_zero_d<d> = edge_rmse / edge_rmse_zero. Long data frame.
s3_edge_scores <- function(scored, prediction, rules = s3_rules) {
  sc <- stt_score_predictions(scored, scored$truth_rate, prediction)$metrics
  rows <- list()
  for (d in 0:2) {
    r <- sc[sc$stratum == paste0("d", d), , drop = FALSE]
    e <- if (nrow(r)) as.numeric(r$edge_rmse) else NA_real_
    z <- if (nrow(r)) as.numeric(r$edge_rmse_zero) else NA_real_
    rows[[length(rows) + 1L]] <- data.frame(measure = c(paste0("edge_rmse_d", d), paste0("edge_rmse_rel_zero_d", d)),
                                            value = c(e, if (isTRUE(z > 0)) e / z else NA_real_), stringsAsFactors = FALSE)
  }
  do.call(rbind, rows)
}

# Everything per data set. `fit_rows`: the task-table rows of the data set (label, variant, base, path,
# and optionally step1_path). `k0c_frozen`: TRUE once T is frozen; before, K0c rows are skipped (T is set
# on TB-O development core before any other K0c record is read; the calibration reads raw records itself).
# `read_raw(path)`: the stored record or NULL. Returns step 1's per-data-set list (info, fits, values,
# scales) plus k0c, a0s, pool, k1d, equality, skipped.
s3_dataset_task <- function(ds, set, fit_rows, k0c_frozen = FALSE, read_raw = NULL, rules = s3_rules) {
  if (is.null(read_raw)) read_raw <- function(p) if (!is.na(p) && file.exists(p)) readRDS(p) else NULL
  cache <- new.env(parent = emptyenv())
  raw_of <- function(p) {
    if (is.na(p)) return(NULL)
    if (!exists(p, envir = cache, inherits = FALSE)) assign(p, list(x = read_raw(p)), envir = cache)
    get(p, envir = cache)$x
  }
  rows <- list()
  skipped <- character()
  k0c <- list(); a0s <- list(); pool <- list(); k1d <- list(); eq <- list()
  for (i in seq_len(nrow(fit_rows))) {
    lab <- fit_rows$label[[i]]
    var <- fit_rows$variant[[i]]
    base <- fit_rows$base[[i]]
    path <- fit_rows$path[[i]]
    if (identical(var, "K0c")) {
      if (!k0c_frozen) { skipped <- c(skipped, lab); next }
      raw <- raw_of(path)
      rows[[length(rows) + 1L]] <- data.frame(label = lab, path = path, stringsAsFactors = FALSE)
      if (!is.null(raw) && identical(as.character(raw$status), "ok")) {
        p <- s3_k0c_path(raw)
        for (s in 0:3) if (length(p) >= s + 1L && s3_k0c_reached(p[[s + 1L]]))
          rows[[length(rows) + 1L]] <- data.frame(label = paste0("K0c.S", s, "@", base), path = paste0(path, "#k0c:", s),
                                                  stringsAsFactors = FALSE)
        sm <- s3_k0c_summary(raw, rules)
        sets <- vapply(0:3, function(s) if (length(p) >= s + 1L && s3_k0c_reached(p[[s + 1L]]))
          s3_chr_label(p[[s + 1L]]$S) else NA_character_, character(1))
        secs <- vapply(0:3, function(s) if (length(p) >= s + 1L && s3_k0c_reached(p[[s + 1L]])) as.numeric(p[[s + 1L]]$seconds %||% NA) else NA_real_, numeric(1))
        k0c[[length(k0c) + 1L]] <- cbind(data.frame(dataset_id = ds$dataset_id, label = lab, base = base, stringsAsFactors = FALSE),
                                         sm, S_after = sets[2:4], seconds_S_before = secs[1:3], seconds_S0 = secs[[1L]],
                                         stage_columns_missing = paste(attr(s3_k0c_stage_table(raw), "missing"), collapse = ","))
      }
      next
    }
    rows[[length(rows) + 1L]] <- data.frame(label = lab, path = path, stringsAsFactors = FALSE)
    raw <- raw_of(path)
    if (identical(var, "A0s") && !is.null(raw) && length(s3_a0s_starts(raw))) {
      st <- s3_a0s_starts(raw)
      for (j in seq_along(st)) if (s3_k0c_reached(st[[j]]))
        rows[[length(rows) + 1L]] <- data.frame(label = paste0("A0s.start", j), path = paste0(path, "#a0s:", j), stringsAsFactors = FALSE)
      V <- vapply(st, s3_entry_V, numeric(1))
      cv <- vapply(st, function(e) as.integer(e$convergence %||% NA), integer(1))
      me <- vapply(st, function(e) as.numeric(e$min_eigen %||% NA), numeric(1))
      kr <- s3_a0s_keep(V, cv, me, rules)
      a0s[[length(a0s) + 1L]] <- data.frame(dataset_id = ds$dataset_id, V1 = V[1], V2 = V[2], conv1 = cv[1], conv2 = cv[2],
                                            min_eigen1 = me[1], min_eigen2 = me[2], keep_rule = kr$keep, reason = kr$reason,
                                            keep_stored = s3_a0s_kept(raw), agrees = isTRUE(kr$keep == s3_a0s_kept(raw)),
                                            stringsAsFactors = FALSE)
    }
    if (var %in% c("K1a", "K1a_wide") && !is.null(raw$forms$pool)) {
      pl <- raw$forms$pool
      ip <- pl$initial_pool
      gp <- function(nm) if (!is.null(ip) && nm %in% names(ip)) as.numeric(ip[[nm]]) else NA_real_
      pool[[length(pool) + 1L]] <- data.frame(dataset_id = ds$dataset_id, label = lab,
                                              level = as.numeric(pl$level %||% pl$mu %||% gp("level")), level_sd = as.numeric(pl$level_sd %||% gp("level_sd")),
                                              n_pooled = as.numeric(pl$n_pooled %||% gp("pooled")), stringsAsFactors = FALSE)
    }
    if (!is.null(raw$forms$unseen_range) && identical(as.character(raw$status), "ok")) {
      k1d[[length(k1d) + 1L]] <- s3_k1d_rows(raw$forms$unseen_range, ds, raw$extract$states, raw$forms$reference_weights, lab, rules)
    }
    if (lab %in% s3_comparators && "step1_path" %in% names(fit_rows) && !is.na(fit_rows$step1_path[[i]])) {
      r1 <- read_raw(fit_rows$step1_path[[i]])
      eq[[length(eq) + 1L]] <- cbind(data.frame(dataset_id = ds$dataset_id, label = lab, stringsAsFactors = FALSE), s3_equal_step1(raw, r1))
    }
  }
  rows <- do.call(rbind, rows)
  read_fit <- function(p) {
    if (!grepl("#", p, fixed = TRUE)) return(raw_of(p))
    parts <- strsplit(p, "#", fixed = TRUE)[[1L]]
    raw <- raw_of(parts[[1L]])
    side <- bp_read_sidecar(parts[[1L]])
    w <- strsplit(parts[[2L]], ":", fixed = TRUE)[[1L]]
    s3_sub_record(raw, side, w[[1L]], as.integer(w[[2L]]))
  }
  res <- if (!is.null(rows) && nrow(rows)) bp_dataset_task(ds, set, rows, read_fit) else
    list(info = bp_dataset_info(ds, set), fits = NULL, values = NULL, scales = NULL, identity = NULL, kind_domain = "own")
  # The driver chromosomes of a driver data set (K0c's "moved the driver"); NA for controls, which carry their
  # landscape's driver record but no driver effect (smoke chain 06:11: a control showed "13;9;10").
  res$info$driver_chr <- if (identical(res$info$role, "driver") && !is.null(ds$driver$chr) && length(ds$driver$chr))
    paste(ds$driver$chr, collapse = ";") else NA_character_
  # Edge RMSE (N-d) of every scored fit, with the benchmark's scorer on the scored nodes.
  if (!is.null(res$fits)) {
    sds <- ds
    scored <- bp_scored_nodes(sds)
    add <- list()
    ok <- res$fits$available & !res$fits$failed & !res$fits$b8_nan_average & res$fits$kind == "plain"
    for (j in which(ok)) {
      f <- read_fit(rows$path[match(res$fits$fit_label[[j]], rows$label)])
      if (is.null(f$prediction)) next
      e <- s3_edge_scores(scored, f$prediction, rules)
      add[[length(add) + 1L]] <- data.frame(dataset_id = ds$dataset_id, label = res$fits$label[[j]], measure = e$measure,
                                            value = e$value, n = NA_real_, stringsAsFactors = FALSE)
    }
    if (length(add)) res$values <- rbind(res$values, do.call(rbind, add))
  }
  # The fit's own seconds (diagnostics$seconds, kept in the extract) beside the task's seconds (N-c, W3.3b N5).
  if (!is.null(res$fits)) res$fits$fit_seconds <- vapply(seq_len(nrow(res$fits)), function(j) {
    if (!isTRUE(res$fits$available[[j]])) return(NA_real_)
    f <- read_fit(rows$path[match(res$fits$fit_label[[j]], rows$label)])
    x <- f$extract$fit_seconds
    if (is.null(x) || !length(x)) NA_real_ else as.numeric(x[[1L]])
  }, numeric(1))
  res$k0c <- if (length(k0c)) do.call(rbind, k0c) else NULL
  res$a0s <- if (length(a0s)) do.call(rbind, a0s) else NULL
  res$pool <- if (length(pool)) do.call(rbind, pool) else NULL
  res$k1d <- if (length(k1d)) do.call(rbind, k1d) else NULL
  res$equality <- if (length(eq)) do.call(rbind, eq) else NULL
  res$skipped <- skipped
  res
}

# ---- 4. K0c's calibration of T ----------------------------------------------------------------------------

# From the raw K0c records of the TB-O development core data sets (list of list(dataset_id, raw)): G1 per data
# set, then T. A failed K0c task (a record whose status is not "ok") counts as a move, G1 = +Inf (main-session
# ruling 10, plan log 2026-12-06 04:28). Refuses (status) when an expected data set has no record at all (not run),
# a record with status "ok" has no stage table, or a stored gain or eligibility disagrees with the V's / min_eigen.
s3_k0c_calibrate <- function(records, expected_ids, rules = s3_rules) {
  rows <- lapply(expected_ids, function(id) {
    r <- records[[id]]
    if (is.null(r)) return(data.frame(dataset_id = id, status = "missing", G1 = NA_real_, n_eligible_stage1 = NA_integer_,
                                      chosen_stage1 = NA_character_, g_mismatch = NA, eligible_mismatch = NA_integer_, chosen_mismatch = NA, stringsAsFactors = FALSE))
    if (!identical(as.character(r$status), "ok")) return(data.frame(dataset_id = id, status = "failed task: counted as a move", G1 = Inf,
                                      n_eligible_stage1 = NA_integer_, chosen_stage1 = NA_character_, g_mismatch = NA,
                                      eligible_mismatch = NA_integer_, chosen_mismatch = NA, stringsAsFactors = FALSE))
    st <- s3_k0c_stage_table(r)
    sm <- s3_k0c_summary(r, rules)
    data.frame(dataset_id = id, status = if (is.null(st)) "no stage table" else "ok", G1 = s3_k0c_g1(sm),
               n_eligible_stage1 = if (is.null(st)) NA_integer_ else sum(st$eligible[st$stage %in% 1L] %in% TRUE),
               chosen_stage1 = sm$chosen[[1L]], g_mismatch = sm$g_mismatch[[1L]], eligible_mismatch = sm$eligible_mismatch[[1L]],
               chosen_mismatch = any(sm$chosen_mismatch),
               stringsAsFactors = FALSE)
  })
  tab <- do.call(rbind, rows)
  usable <- tab$status %in% c("ok", "failed task: counted as a move")
  problems <- c(if (any(!usable)) sprintf("%d data sets without a usable K0c record", sum(!usable)),
                if (any(tab$g_mismatch %in% TRUE)) sprintf("%d stored gains differ from the V's", sum(tab$g_mismatch %in% TRUE)),
                if (any(tab$chosen_mismatch %in% TRUE)) sprintf("%d data sets whose stored `chosen` flag is not the eligible candidate with the largest gain", sum(tab$chosen_mismatch %in% TRUE)),
                if (any(tab$eligible_mismatch > 0, na.rm = TRUE)) sprintf("%d data sets with a stored eligibility not equal to the rule", sum(tab$eligible_mismatch > 0, na.rm = TRUE)),
                if (length(expected_ids) != rules$k0c_n_expected) sprintf("%d expected data sets, not %d", length(expected_ids), rules$k0c_n_expected))
  if (length(problems)) return(list(status = "refused", problems = problems, table = tab, T = NA_real_))
  th <- s3_k0c_threshold(tab$G1, rules)
  list(status = if (th$calibratable) "calibrated" else "not calibratable", problems = character(), table = tab, T = th$T, threshold = th)
}

# Provenance of the calibration records (W3.3b N9): the number of record files present and the MD5 of the text
# "dataset_id<TAB>md5 of its record file" over the data sets sorted by id (a missing file gives "missing").
s3_records_provenance <- function(ids, paths) {
  m <- vapply(paths, function(p) if (!is.na(p) && file.exists(p)) unname(tools::md5sum(p)) else "missing", character(1), USE.NAMES = FALSE)
  o <- order(ids)
  txt <- paste(ids[o], m[o], sep = "\t", collapse = "\n")
  tf <- tempfile()
  on.exit(unlink(tf))
  writeLines(txt, tf)
  list(n_records = sum(m != "missing"), records_md5 = unname(tools::md5sum(tf)))
}

# ---- 5. Collect: K0c at T, the criteria, the choice -----------------------------------------------------

# K0c read at T: per data set and setting, the values and fit row of the chosen path fit become those of
# the label "K0c@<base>"; its seconds = the time a run at T would take (F(S_0) plus the candidates of
# every stage reached, up to the stage that stopped). Also the reading table (moves, driver moved).
s3_k0c_apply <- function(values, fits, k0c, info, T, rules = s3_rules) {
  if (is.null(k0c) || !nrow(k0c) || !is.finite(T)) return(list(values = values, fits = fits, readings = NULL))
  drivers <- if ("driver_chr" %in% names(info)) stats::setNames(info$driver_chr, info$dataset_id) else NULL
  rd <- list()
  newv <- list()
  for (key in unique(paste(k0c$dataset_id, k0c$label, sep = "\r"))) {
    x <- k0c[paste(k0c$dataset_id, k0c$label, sep = "\r") == key, , drop = FALSE]
    x <- x[order(x$stage), , drop = FALSE]
    id <- x$dataset_id[[1L]]
    lab <- x$label[[1L]]
    base <- x$base[[1L]]
    s_star <- s3_k0c_reading(x$g, x$eligible_any, T)
    stage_lab <- paste0("K0c.S", s_star, "@", base)
    stop_stage <- min(s_star + 1L, 3L)
    secs <- x$seconds_S0[[1L]] + sum(x$candidate_seconds[x$stage <= stop_stage & x$run], na.rm = TRUE)
    moved <- if (s_star > 0L) x$S_after[[s_star]] else ""
    dchr <- if (!is.null(drivers)) as.character(unname(drivers[id])) else NA_character_
    mv <- if (!is.na(moved) && nzchar(moved)) as.integer(strsplit(moved, ";", fixed = TRUE)[[1L]]) else integer()
    dv <- if (!is.na(dchr) && nzchar(dchr)) as.integer(strsplit(dchr, ";", fixed = TRUE)[[1L]]) else integer()
    rd[[length(rd) + 1L]] <- data.frame(dataset_id = id, label = lab, base = base, T = T, stage = s_star, moved = moved,
                                        n_moved = length(mv), driver_chr = dchr,
                                        moved_driver = if (length(dv)) any(mv %in% dv) else NA,
                                        moved_other = any(!mv %in% dv), seconds_at_T = secs, stringsAsFactors = FALSE)
    v <- values[values$dataset_id == id & values$label == stage_lab, , drop = FALSE]
    if (nrow(v)) { v$label <- lab; newv[[length(newv) + 1L]] <- v }
    fi <- which(fits$dataset_id == id & fits$label == stage_lab)
    mi <- which(fits$dataset_id == id & fits$label == lab)
    if (length(fi) == 1L && length(mi) == 1L) {
      keep_cols <- c("available", "status", "failed", "fail_reason", "convergence", "code1", "history", "history_key")
      for (cc in intersect(keep_cols, names(fits))) fits[[cc]][[mi]] <- fits[[cc]][[fi]]
      fits$seconds[[mi]] <- secs
      if ("fit_seconds" %in% names(fits)) fits$fit_seconds[[mi]] <- secs
    } else if (length(mi) == 1L) {
      fits$failed[[mi]] <- TRUE
      fits$fail_reason[[mi]] <- "K0c path fit at T not scored"
    }
  }
  base_labels <- unique(k0c$label)
  values <- values[!(values$label %in% base_labels), , drop = FALSE]
  values <- rbind(values, do.call(rbind, newv))
  list(values = values, fits = fits, readings = do.call(rbind, rd))
}

# Find a cell of bp_cells() output.
s3_cell <- function(cells, timing, effect, test) {
  for (c in cells) if (identical(c$timing, timing) && identical(c$effect, effect) && identical(c$test, test)) return(c)
  NULL
}
s3_empty_cell <- function(name) list(timing = NA_character_, effect = NA_character_, test = name,
                                     rows = data.frame(dataset_id = character(), landscape_id = character(), effect = numeric()), pooled = FALSE)

# One row of a criterion table.
s3_row <- function(criterion, form, part, label, comparator, measure, statistic, cell, st, threshold, rule, pass, decides = TRUE) {
  data.frame(criterion = criterion, form = form, part = part, label = label, comparator = if (is.null(comparator)) NA_character_ else comparator,
             measure = measure, statistic = statistic,
             timing = if (is.null(cell)) NA_character_ else as.character(cell$timing %||% NA),
             effect = if (is.null(cell)) NA_character_ else as.character(cell$effect %||% NA),
             cell = if (is.null(cell)) NA_character_ else as.character(cell$test %||% NA),
             n_landscapes = st$n_landscapes, n_missing = st$n_missing, n_pairs = st$n_pairs %||% NA_integer_,
             median = st$median, ci_low = st$ci_low, ci_high = st$ci_high, share_above_1.5 = st$share_above,
             seed_ci_low = st$seed_ci_low, seed_ci_high = st$seed_ci_high, comparator_value = NA_real_,
             threshold = threshold, rule = rule,
             status = if (!isTRUE(st$enough)) "not evaluable" else if (isTRUE(pass)) "pass" else "fail",
             pass = isTRUE(st$enough) && isTRUE(pass), decides = decides, stringsAsFactors = FALSE)
}

s3_na_stat <- function() data.frame(n_landscapes = 0L, n_missing = 0L, median = NA_real_, ci_low = NA_real_, ci_high = NA_real_,
                                    seed_ci_low = NA_real_, seed_ci_high = NA_real_, enough = FALSE, share_above = NA_real_,
                                    n_pairs = 0L, n_both = NA_integer_)

# Paired statistic of a cell (NULL cell: not evaluable).
s3_cell_paired <- function(ctx, cell, with, without, measure, type = "diff") {
  if (is.null(cell) || !nrow(cell$rows)) return(s3_na_stat())
  ids <- cell$rows$dataset_id
  s3_stat(cell, bp_paired(ctx$idx, ctx$cidx, ids, with, without, measure, type, ctx$code0), ctx$rules)
}

# The context of the criteria: value and convergence indexes, cells, rules, code0.
s3_context <- function(info, values, fits, rules = s3_rules, code0 = FALSE) {
  drv <- info[info$set == "TB-D" & !is.na(info$test), , drop = FALSE]
  ctl <- info[info$set == "TB-D" & info$role %in% "control", , drop = FALSE]
  tbo <- info[info$set == "TB-O", , drop = FALSE]
  short_ctl <- ctl[is.finite(ctl$interval) & ctl$interval <= rules$short_interval, , drop = FALSE]
  tbo_cells <- if (nrow(tbo)) bp_cells(tbo, "tbo") else list()
  find_tbo <- function(name) { for (c in tbo_cells) if (identical(c$test, name)) return(c); NULL }
  shorts <- sort(unique(tbo$scenario[grepl(rules$short_scenarios, tbo$scenario)]))
  list(idx = bp_value_index(values), cidx = bp_conv_index(fits), fits = fits, info = info, rules = rules, code0 = code0,
       driver_cells = if (nrow(drv)) bp_cells(drv, "driver") else list(),
       core = find_tbo("pooled_core"),
       ctl_all = if (nrow(ctl)) list(timing = "all", effect = NA_character_, test = "TB-D controls", rows = ctl, pooled = FALSE) else NULL,
       ctl_short = if (nrow(short_ctl)) list(timing = "all", effect = NA_character_, test = sprintf("TB-D controls, interval <= %g d", rules$short_interval),
                                             rows = short_ctl, pooled = FALSE) else s3_empty_cell("TB-D controls, short"),
       tbo_short = stats::setNames(lapply(shorts, find_tbo), shorts))
}

# G-c (P0; plan 8.5; NOTE_P0 2.2 item 1): timing (b), x2, P-A: M1_all paired gain over the comparator >= 0.10
# with ci_low > 0; and in none of the twelve primary tests (a, b x 1.1, 1.3, 2 x P-A, P-B) a paired loss with
# the interval below 0 (ci_high < 0); every test needs >= 10 landscapes.
s3_gc <- function(ctx, form, label, comparator = "A0", decides = TRUE) {
  r <- ctx$rules
  out <- list()
  cell <- s3_cell(ctx$driver_cells, "b", "2", "P-A")
  st <- s3_cell_paired(ctx, cell, label, comparator, "m1_all")
  out[[1L]] <- s3_row("G-c", form, "gain b x2 P-A", label, comparator, "m1_all", "paired_difference", cell %||% list(timing = "b", effect = "2", test = "P-A"), st,
                      r$gain, "median >= 0.10 and ci_low > 0", st$median >= r$gain - r$eps && st$ci_low > 0, decides)
  for (tm in r$timings) for (ts in r$tests) for (e in r$effects) {
    cell <- s3_cell(ctx$driver_cells, tm, e, ts)
    st <- s3_cell_paired(ctx, cell, label, comparator, "m1_all")
    out[[length(out) + 1L]] <- s3_row("G-c", form, "no loss", label, comparator, "m1_all", "paired_difference",
                                      cell %||% list(timing = tm, effect = e, test = ts), st, 0, "not ci_high < 0", !(st$ci_high < 0), decides)
  }
  do.call(rbind, out)
}

# G-a (P1): timing (a), pooled x1.3 + x2, P-A: major-level recovery paired gain >= 0.10, ci_low > 0.
s3_ga <- function(ctx, form, label, comparator = "A0", decides = TRUE) {
  r <- ctx$rules
  cell <- s3_cell(ctx$driver_cells, "a", r$pooled, "P-A")
  st <- s3_cell_paired(ctx, cell, label, comparator, "major_recovery")
  s3_row("G-a", form, "gain a pooled P-A", label, comparator, "major_recovery", "paired_difference",
         cell %||% list(timing = "a", effect = r$pooled, test = "P-A"), st, r$gain, "median >= 0.10 and ci_low > 0",
         st$median >= r$gain - r$eps && st$ci_low > 0, decides)
}

# G-b (8.4 inputs; P3, P4, combinations): driver part of M1 (driver_part_all), pooled x1.3 + x2, P-A:
# timing (a) ci_low > 0; timing (b) median >= -0.03.
s3_gb <- function(ctx, form, label, comparator = "A0", decides = TRUE) {
  r <- ctx$rules
  ca <- s3_cell(ctx$driver_cells, "a", r$pooled, "P-A")
  cb <- s3_cell(ctx$driver_cells, "b", r$pooled, "P-A")
  sa <- s3_cell_paired(ctx, ca, label, comparator, "driver_part_all")
  sb <- s3_cell_paired(ctx, cb, label, comparator, "driver_part_all")
  rbind(s3_row("G-b", form, "a pooled P-A", label, comparator, "driver_part_all", "paired_difference",
               ca %||% list(timing = "a", effect = r$pooled, test = "P-A"), sa, 0, "ci_low > 0", sa$ci_low > 0, decides),
        s3_row("G-b", form, "b pooled P-A", label, comparator, "driver_part_all", "paired_difference",
               cb %||% list(timing = "b", effect = r$pooled, test = "P-A"), sb, r$gb_floor_b, "median >= -0.03",
               sb$median >= r$gb_floor_b - r$eps, decides))
}

# 8.3 condition 2: with the other prior at its oracle, (form + oracle) - oracle alone, pooled x1.3 + x2, P-A,
# each timing, major-level recovery and driver part: median >= -0.03 (>= 10 landscapes).
s3_c2 <- function(ctx, form, label, comparator, decides = TRUE, criterion = "8.3-2") {
  r <- ctx$rules
  out <- list()
  for (tm in r$timings) for (m in c("major_recovery", "driver_part_all")) {
    cell <- s3_cell(ctx$driver_cells, tm, r$pooled, "P-A")
    st <- s3_cell_paired(ctx, cell, label, comparator, m)
    out[[length(out) + 1L]] <- s3_row(criterion, form, "no hurt under the oracle", label, comparator, m, "paired_difference",
                                      cell %||% list(timing = tm, effect = r$pooled, test = "P-A"), st, r$c2_floor, "median >= -0.03",
                                      st$median >= r$c2_floor - r$eps, decides)
  }
  do.call(rbind, out)
}

# 8.3 condition 3 (and 8.4 O-1 with no oracle): in each cell timing x effect x test (12 cells, not pooled),
# the median level of major-level recovery and of the driver part <= 1.15 and the share of landscapes above
# 1.5 <= 0.20 (>= 10 landscapes; fewer: not evaluable = not passed). The pooled cells are reported beside.
s3_c3 <- function(ctx, form, label, decides = TRUE, criterion = "8.3-3") {
  r <- ctx$rules
  out <- list()
  for (tm in r$timings) for (ts in r$tests) for (e in c(r$effects, r$pooled)) for (m in c("major_recovery", "driver_part_all")) {
    cell <- s3_cell(ctx$driver_cells, tm, e, ts)
    st <- s3_cell_paired(ctx, cell, label, NULL, m)
    out[[length(out) + 1L]] <- s3_row(criterion, form, if (e == r$pooled) "overshoot (pooled cell, beside)" else "overshoot", label, NA, m, "level",
                                      cell %||% list(timing = tm, effect = e, test = ts), st, r$overshoot_median,
                                      "median <= 1.15 and share > 1.5 <= 0.20",
                                      st$median <= r$overshoot_median + r$eps && st$share_above <= r$overshoot_share + r$eps,
                                      decides && e != r$pooled)
  }
  do.call(rbind, out)
}

# N-a (core scenarios, TB-O development pooled core): RMSE ratio <= 1.02 at d0, d1, d2; Spearman at d0 not lower
# by more than 0.01; coverage not lower by more than 0.02 (at d0, d1, d2: open point).
s3_na <- function(ctx, form, label, comparator = "A0", decides = TRUE) {
  r <- ctx$rules
  cell <- ctx$core
  out <- list()
  for (d in r$na_rmse_distances) {
    st <- s3_cell_paired(ctx, cell, label, comparator, paste0("rmse_d", d), "ratio")
    out[[length(out) + 1L]] <- s3_row("N-a", form, "TB-O core", label, comparator, paste0("rmse_d", d), "ratio", cell, st, r$na_rmse,
                                      "median ratio <= 1.02", st$median <= r$na_rmse + r$eps, decides)
  }
  for (d in r$na_spearman_distances) {
    st <- s3_cell_paired(ctx, cell, label, comparator, paste0("spearman_d", d))
    out[[length(out) + 1L]] <- s3_row("N-a", form, "TB-O core", label, comparator, paste0("spearman_d", d), "paired_difference", cell, st,
                                      -r$na_spearman, "median >= -0.01", st$median >= -r$na_spearman - r$eps, decides)
  }
  for (d in r$na_coverage_distances) {
    st <- s3_cell_paired(ctx, cell, label, comparator, paste0("coverage95_d", d))
    out[[length(out) + 1L]] <- s3_row("N-a", form, "TB-O core", label, comparator, paste0("coverage95_d", d), "paired_difference", cell, st,
                                      -r$na_coverage, "median >= -0.02", st$median >= -r$na_coverage - r$eps, decides)
  }
  do.call(rbind, out)
}

# N-b (short intervals: TB-D controls with an interval <= 14 days; TB-O short_30d and short_60d, each):
# RMSE ratio <= 1.02 and sign accuracy of one-step pairs not lower by more than 0.01, at d0, d1, d2.
s3_nb <- function(ctx, form, label, comparator = "A0", decides = TRUE) {
  r <- ctx$rules
  cells <- c(list(ctx$ctl_short), ctx$tbo_short)
  # Both short scenarios must be there (a collect without TB-O cannot pass N-b).
  if (length(ctx$tbo_short) < r$short_required) for (k in seq_len(r$short_required - length(ctx$tbo_short)))
    cells[[length(cells) + 1L]] <- s3_empty_cell("TB-O short scenario missing")
  out <- list()
  for (cell in cells) {
    nm <- if (is.null(cell)) "missing cell" else cell$test
    for (d in r$nb_distances) {
      st <- s3_cell_paired(ctx, cell, label, comparator, paste0("rmse_d", d), "ratio")
      out[[length(out) + 1L]] <- s3_row("N-b", form, nm, label, comparator, paste0("rmse_d", d), "ratio", cell, st, r$nb_rmse,
                                        "median ratio <= 1.02", st$median <= r$nb_rmse + r$eps, decides)
      st <- s3_cell_paired(ctx, cell, label, comparator, paste0("edge_sign_accuracy_d", d))
      out[[length(out) + 1L]] <- s3_row("N-b", form, nm, label, comparator, paste0("edge_sign_accuracy_d", d), "paired_difference", cell, st,
                                        -r$nb_sign, "median >= -0.01", st$median >= -r$nb_sign - r$eps, decides)
    }
  }
  do.call(rbind, out)
}

# N-c (fit health) on the data sets both labels were run on: failed fits of the form <= the comparator's;
# code-1 share (among scored fits) at most 0.05 above; median seconds at most twice. Not a bootstrap.
s3_nc <- function(ctx, form, label, comparator = "A0", decides = TRUE) {
  r <- ctx$rules
  f <- ctx$fits
  a <- f[f$label == label & f$available %in% TRUE, , drop = FALSE]
  b <- f[f$label == comparator & f$available %in% TRUE, , drop = FALSE]
  ids <- intersect(a$dataset_id, b$dataset_id)
  a <- a[a$dataset_id %in% ids, , drop = FALSE]
  b <- b[b$dataset_id %in% ids, , drop = FALSE]
  sc <- function(x) x[!(x$failed %in% TRUE), , drop = FALSE]
  fa <- sum(a$failed %in% TRUE); fb <- sum(b$failed %in% TRUE)
  ca <- if (nrow(sc(a))) mean(sc(a)$convergence %in% 1L) else NA_real_
  cb <- if (nrow(sc(b))) mean(sc(b)$convergence %in% 1L) else NA_real_
  # The fit's own seconds (extract$fit_seconds = diagnostics$seconds: without K1d's searches and the E1 prediction,
  # which only the comparator tasks run; W3.3b N5), else the task's seconds.
  secs <- function(x) if ("fit_seconds" %in% names(x)) ifelse(is.finite(x$fit_seconds), x$fit_seconds, x$seconds) else x$seconds
  ta <- suppressWarnings(stats::median(secs(sc(a)), na.rm = TRUE)); tb <- suppressWarnings(stats::median(secs(sc(b)), na.rm = TRUE))
  mk <- function(part, value_form, value_comp, stat, thr, rule, pass, dec = decides) {
    data.frame(criterion = "N-c", form = form, part = part, label = label, comparator = comparator, measure = part, statistic = stat,
               timing = NA_character_, effect = NA_character_, cell = "all development data sets of the label", n_landscapes = NA_integer_,
               n_missing = NA_integer_, n_pairs = length(ids), median = value_form, ci_low = NA_real_, ci_high = NA_real_,
               share_above_1.5 = NA_real_, seed_ci_low = NA_real_, seed_ci_high = NA_real_, comparator_value = value_comp, threshold = thr, rule = rule,
               status = if (!length(ids)) "not evaluable" else if (isTRUE(pass)) "pass" else "fail", pass = length(ids) > 0 && isTRUE(pass),
               decides = dec, stringsAsFactors = FALSE)
  }
  rbind(mk("failed fits", fa, fb, "count (form in median, comparator in comparator_value)", 0, "form <= comparator", fa <= fb),
        mk("code-1 share", ca, cb, "share (form in median, comparator in comparator_value)", r$nc_code1, "form - comparator <= 0.05", ca - cb <= r$nc_code1 + r$eps),
        if (form %in% r$nc_time_reported_only)
          mk("median seconds", ta, tb, "median fit seconds (form in median, comparator in comparator_value)", r$nc_time,
             "form / comparator <= 2 (reported only for this form: Tao 2026-12-06, choice b)", ta / tb <= r$nc_time + r$eps, dec = FALSE)
        else
          mk("median seconds", ta, tb, "median fit seconds (form in median, comparator in comparator_value)", r$nc_time, "form / comparator <= 2", ta / tb <= r$nc_time + r$eps))
}

# N-d (P0 forms): TB-D controls and TB-O core: edge RMSE relative to zero at distance 1 at most 1.02 times the
# default's (per data set ratio, landscape mean, median over landscapes).
s3_nd <- function(ctx, form, label, comparator = "A0", decides = TRUE) {
  r <- ctx$rules
  m <- paste0("edge_rmse_rel_zero_d", r$nd_distance)
  out <- list()
  for (cell in list(ctx$ctl_all, ctx$core)) {
    st <- s3_cell_paired(ctx, cell, label, comparator, m, "ratio")
    out[[length(out) + 1L]] <- s3_row("N-d", form, if (is.null(cell)) "missing cell" else cell$test, label, comparator, m, "ratio", cell, st,
                                      r$nd_ratio, "median ratio <= 1.02", st$median <= r$nd_ratio + r$eps, decides)
  }
  do.call(rbind, out)
}

# All criteria of one form. Returns the criterion rows and the form's summary row.
s3_form_criteria <- function(ctx, f, mcmc = NULL) {
  r <- ctx$rules
  gain_rows <- if (f$place == "P0") s3_gc(ctx, f$form, f$label) else s3_ga(ctx, f$form, f$label)
  gb <- s3_gb(ctx, f$form, f$label, decides = FALSE)
  c2 <- s3_c2(ctx, f$form, f$oracle_label, f$oracle_comparator)
  c3 <- s3_c3(ctx, f$form, f$oracle_label)
  beside <- NULL
  if (!is.na(f$beside_label)) {
    b2 <- s3_c2(ctx, f$form, f$beside_label, f$beside_comparator, decides = FALSE, criterion = "8.3-2 under B7 (beside)")
    b3 <- s3_c3(ctx, f$form, f$beside_label, decides = FALSE, criterion = "8.3-3 under B7 (beside)")
    beside <- rbind(b2, b3)
  }
  nrows <- rbind(s3_na(ctx, f$form, f$label), s3_nb(ctx, f$form, f$label), s3_nc(ctx, f$form, f$label),
                 if (f$place == "P0") s3_nd(ctx, f$form, f$label))
  all_pass <- function(x) nrow(x) > 0 && all(x$pass[x$decides])
  c1 <- all_pass(gain_rows)
  main <- gain_rows[1L, ]
  m <- if (!is.null(mcmc) && f$form %in% mcmc$form) mcmc[mcmc$form == f$form, , drop = FALSE] else NULL
  mcmc_status <- if (is.null(m)) (if (f$form == "K0a") "pending" else "not required") else as.character(m$status[[1L]])
  summary <- data.frame(form = f$form, place = f$place, order = f$order, label = f$label,
                        gain_criterion = if (f$place == "P0") "G-c" else "G-a", gain = main$median, gain_ci_low = main$ci_low,
                        gain_ci_high = main$ci_high, gain_n = main$n_landscapes,
                        c1 = c1, c1_status = if (any(gain_rows$status == "not evaluable")) "not evaluable" else if (c1) "pass" else "fail",
                        c2 = all_pass(c2), c3 = all_pass(c3), pass_8.3 = c1 && all_pass(c2) && all_pass(c3),
                        N_a = all_pass(nrows[nrows$criterion == "N-a", ]), N_b = all_pass(nrows[nrows$criterion == "N-b", ]),
                        N_c = all_pass(nrows[nrows$criterion == "N-c", ]),
                        N_d = if (f$place == "P0") all_pass(nrows[nrows$criterion == "N-d", ]) else NA,
                        mcmc = mcmc_status, note = "", stringsAsFactors = FALSE)
  summary$N_all <- summary$N_a && summary$N_b && summary$N_c && (is.na(summary$N_d) || summary$N_d)
  summary$Gb_a <- gb$median[[1L]]; summary$Gb_a_ci_low <- gb$ci_low[[1L]]; summary$Gb_a_ci_high <- gb$ci_high[[1L]]
  summary$Gb_b <- gb$median[[2L]]
  summary$Gb_pass <- all(gb$pass)
  list(rows = rbind(gain_rows, gb, c2, c3, beside, nrows), summary = summary)
}

# K0c's row in forms.tsv when K0c is not evaluated (W3.3b m1): "not evaluated: T not frozen" (the P0 choice is
# then provisional) or "not calibratable: K0c stops (NOTE_P0 5.2, step 4)". K0c does not pass 8.3 in either case.
s3_k0c_absent_row <- function(summ, labels, k0c_state) {
  if (is.null(summ) || "K0c" %in% summ$form || identical(k0c_state, "frozen")) return(summ)
  if (!any(summ$place == "P0")) return(summ)
  row <- summ[1L, , drop = FALSE]
  for (nm in names(row)) row[[nm]] <- if (is.logical(row[[nm]])) FALSE else if (is.numeric(row[[nm]])) NA else NA_character_
  row$form <- "K0c"; row$place <- "P0"; row$order <- 3L; row$label <- "K0c@A0"; row$gain_criterion <- "G-c"
  row$N_d <- NA; row$mcmc <- "not required"
  row$c1_status <- if (identical(k0c_state, "not calibratable")) "not calibratable" else "not evaluated"
  row$note <- if (identical(k0c_state, "not calibratable")) "not calibratable: K0c stops (NOTE_P0 5.2, step 4)" else
    if (identical(k0c_state, "path inconsistent")) "not evaluated: K0c path records inconsistent (chosen, gain or eligibility mismatch)" else
    "not evaluated: T not frozen"
  rbind(summ, row)
}

# The choice within a place (8.2, with P0-7 / P1-8): eligible = passed 8.3 (and K0a's MCMC check not failed:
# "fail" makes K0a ineligible; "pending" leaves it eligible, the choice is then provisional). Among the
# eligible, if any passes all of N-a to N-d (N-d for P0 only) only those remain. The largest gain (G-c for P0,
# G-a for P1) wins; gains within 0.01 of the largest tie, and the simplest of them (lowest order) is chosen.
s3_choice <- function(summary, rules = s3_rules) {
  out <- list()
  for (p in unique(summary$place)) {
    s <- summary[summary$place == p, , drop = FALSE]
    elig <- s$pass_8.3 %in% TRUE & !(s$mcmc %in% "fail")
    if (!any(elig)) {
      out[[length(out) + 1L]] <- data.frame(place = p, chosen = NA_character_, gain = NA_real_, provisional = FALSE,
                                            reason = "no form passes 8.3: the place closes (P1-7: K1d is still reported)",
                                            eligible = "", passing_N = "", tied = "", stringsAsFactors = FALSE)
      next
    }
    e <- s[elig, , drop = FALSE]
    nok <- e$N_all %in% TRUE
    pool <- if (any(nok)) e[nok, , drop = FALSE] else e
    best <- max(pool$gain)
    tied <- pool[pool$gain >= best - rules$tie - rules$eps, , drop = FALSE]
    ch <- tied[which.min(tied$order), , drop = FALSE]
    reason <- paste0(if (any(nok)) "among forms passing 8.3 and N-a-N-d" else "no eligible form passes N-a-N-d: among forms passing 8.3",
                     if (nrow(tied) > 1L) sprintf("; %d forms within %.2f of the largest gain, the simplest chosen", nrow(tied), rules$tie) else "; largest gain")
    out[[length(out) + 1L]] <- data.frame(place = p, chosen = ch$form, gain = ch$gain, provisional = ch$mcmc %in% "pending",
                                          reason = reason, eligible = paste(e$form, collapse = ","),
                                          passing_N = paste(e$form[nok], collapse = ","), tied = paste(tied$form, collapse = ","),
                                          stringsAsFactors = FALSE)
  }
  do.call(rbind, out)
}

# Beside, deciding nothing: A0s against A0 (G-c test and the twelve tests, G-a cell, G-b cells) and every
# P0 form against A0s on the G-c test; P1's G-a cell against A0s.
s3_a0s_beside <- function(ctx, labels) {
  if (!"A0s" %in% labels) return(NULL)
  rows <- list(s3_gc(ctx, "A0s", "A0s", "A0", decides = FALSE), s3_ga(ctx, "A0s", "A0s", "A0", decides = FALSE),
               s3_gb(ctx, "A0s", "A0s", "A0", decides = FALSE))
  for (i in seq_len(nrow(s3_forms))) {
    f <- s3_forms[i, ]
    if (!f$label %in% labels) next
    rows[[length(rows) + 1L]] <- if (f$place == "P0") s3_gc(ctx, f$form, f$label, "A0s", decides = FALSE)[1L, ] else
      s3_ga(ctx, f$form, f$label, "A0s", decides = FALSE)
  }
  out <- do.call(rbind, rows)
  out$decides <- FALSE
  out
}

# K1d's check (NOTE_P1 5.3): C1 order share >= 0.99 (attainable "new"); C2 bracket coverage per landscape
# (pooled unseen majors of the landscape), median over landscapes >= 0.90 in each timing with >= 10
# landscapes, driver and control apart; bare bracket beside; C3 errors by true status; C4 width over the
# true favoured-minus-reference difference; health. Per label.
s3_k1d_check <- function(k1d, info, values, rules = s3_rules) {
  if (is.null(k1d) || !nrow(k1d)) return(NULL)
  x <- merge(k1d, info[c("dataset_id", "landscape_id", "timing", "role", "effect")], by = "dataset_id")
  out <- list()
  for (lab in sort(unique(x$label))) {
    y <- x[x$label == lab, , drop = FALSE]
    o <- y[!is.na(y$order_ok), , drop = FALSE]
    c1 <- if (nrow(o)) mean(o$order_ok) else NA_real_
    out[[length(out) + 1L]] <- data.frame(label = lab, check = "C1 order", timing = "all", role = "all", n = nrow(o), n_landscapes = NA_integer_,
                                          value = c1, threshold = rules$k1d_order, pass = isTRUE(c1 >= rules$k1d_order - rules$eps),
                                          decides_usable = TRUE, stringsAsFactors = FALSE)
    c2_ok <- TRUE
    c2_any <- FALSE
    for (rl in c("driver", "control")) for (tm in rules$timings) {
      z <- y[y$role %in% rl & y$timing %in% tm & is.finite(y$truth), , drop = FALSE]
      for (what in c("covered", "covered_bare")) {
        per <- if (nrow(z)) tapply(z[[what]], z$landscape_id, function(v) if (all(is.na(v))) NA_real_ else mean(v, na.rm = TRUE)) else numeric()
        per <- per[!is.na(per)]
        n <- length(per)
        med <- if (n) stats::median(per) else NA_real_
        ev <- n >= rules$min_landscapes
        pass <- ev && med >= rules$k1d_cover - rules$eps
        if (what == "covered" && ev && !pass) c2_ok <- FALSE
        if (what == "covered" && ev) c2_any <- TRUE
        out[[length(out) + 1L]] <- data.frame(label = lab, check = if (what == "covered") "C2 bracket" else "C2 bare bracket (beside)",
                                              timing = tm, role = rl, n = nrow(z), n_landscapes = n, value = med, threshold = rules$k1d_cover,
                                              pass = if (ev) pass else NA, decides_usable = what == "covered" && ev, stringsAsFactors = FALSE)
      }
    }
    for (stt in c("absent", "<0.1", "0.1-0.5", ">=0.5")) {
      z <- y[y$true_status == stt & is.finite(y$truth), , drop = FALSE]
      for (end in c("bound", "new", "fit")) {
        out[[length(out) + 1L]] <- data.frame(label = lab, check = paste("C3 median error of", end), timing = "all", role = stt, n = nrow(z),
                                              n_landscapes = length(unique(z$landscape_id)),
                                              value = if (nrow(z)) stats::median(z[[end]] - z$truth, na.rm = TRUE) else NA_real_,
                                              threshold = NA_real_, pass = NA, decides_usable = FALSE, stringsAsFactors = FALSE)
      }
      out[[length(out) + 1L]] <- data.frame(label = lab, check = "health: share 'new' not attainable", timing = "all", role = stt, n = nrow(z),
                                            n_landscapes = length(unique(z$landscape_id)),
                                            value = if (nrow(z)) mean(!(z$new_attainable %in% TRUE)) else NA_real_, threshold = NA_real_,
                                            pass = NA, decides_usable = FALSE, stringsAsFactors = FALSE)
    }
    td <- values[values$label == lab & values$measure == "major_true_diff", c("dataset_id", "value")]
    y$true_diff <- td$value[match(y$dataset_id, td$dataset_id)]
    for (tm in rules$timings) for (rl in c("driver", "control")) {
      z <- y[y$timing %in% tm & y$role %in% rl & is.finite(y$new) & is.finite(y$bound), , drop = FALSE]
      w <- (z$new - z$bound) / z$true_diff
      out[[length(out) + 1L]] <- data.frame(label = lab, check = "C4 median width / true difference", timing = tm, role = rl, n = sum(is.finite(w)),
                                            n_landscapes = length(unique(z$landscape_id)),
                                            value = if (any(is.finite(w))) stats::median(w[is.finite(w)]) else NA_real_, threshold = NA_real_,
                                            pass = NA, decides_usable = FALSE, stringsAsFactors = FALSE)
    }
    out[[length(out) + 1L]] <- data.frame(label = lab, check = "health: share of majors with a restart or a failed scenario", timing = "all",
                                          role = "all", n = nrow(y), n_landscapes = length(unique(y$landscape_id)),
                                          value = mean(y$inner_restart %in% TRUE | y$scenario_failed %in% TRUE), threshold = NA_real_,
                                          pass = NA, decides_usable = FALSE, stringsAsFactors = FALSE)
    # Usable = C1 and C2; C2 needs at least one group with >= 10 landscapes (none: not evaluable = not usable).
    out[[length(out) + 1L]] <- data.frame(label = lab, check = if (c2_any) "K1d usable (C1 and C2)" else "K1d usable (C1 and C2): C2 not evaluable",
                                          timing = "all", role = "all", n = nrow(y),
                                          n_landscapes = length(unique(y$landscape_id)), value = NA_real_, threshold = NA_real_,
                                          pass = isTRUE(c1 >= rules$k1d_order - rules$eps) && c2_ok && c2_any, decides_usable = TRUE, stringsAsFactors = FALSE)
  }
  do.call(rbind, out)
}

# Landscapes lost per test (ruling 7, plan log 04:28): for every label run on TB-D driver data, per primary test
# (timing x effect x test) and pooled cell, the landscapes of the frame's cell, those with a value of each driver
# measure, and those lost (no data set of the landscape with a value, e.g. through failed fits). A test with fewer
# than 10 landscapes makes the criteria that read it not evaluable.
s3_landscapes_lost <- function(ctx, labels) {
  rows <- list()
  for (lab in labels) for (cell in ctx$driver_cells) for (m in c("m1_all", "major_recovery", "driver_part_all")) {
    ids <- cell$rows$dataset_id
    if (!bp_has(ctx$idx, ids, lab, m)) next
    lv <- bp_landscape_values(cell$rows, bp_paired(ctx$idx, ctx$cidx, ids, lab, NULL, m, "diff", ctx$code0), cell$pooled)
    n_frame <- length(unique(cell$rows$landscape_id))
    n_val <- sum(!is.na(lv))
    rows[[length(rows) + 1L]] <- data.frame(label = lab, measure = m, timing = cell$timing, effect = cell$effect, test = cell$test,
                                            n_landscapes_frame = n_frame, n_landscapes_with_value = n_val, n_landscapes_lost = n_frame - n_val,
                                            lost = paste(names(lv)[is.na(lv)], collapse = ","), evaluable = n_val >= ctx$rules$min_landscapes,
                                            stringsAsFactors = FALSE)
  }
  if (length(rows)) do.call(rbind, rows) else NULL
}

# Fit health per form (step 1's table) and comparator equality summary.
s3_equality_summary <- function(eq) {
  if (is.null(eq) || !nrow(eq)) return(NULL)
  do.call(rbind, lapply(split(eq, eq$label), function(x) data.frame(label = x$label[[1L]], n = nrow(x), n_available = sum(x$available),
    n_equal = sum(x$equal %in% TRUE), n_identical_prediction = sum(x$identical_prediction %in% TRUE),
    n_identical_states = sum(x$identical_states %in% TRUE), max_trend_diff = s3_max_or_na(x$max_trend_diff),
    max_abs_prediction_diff = s3_max_or_na(x$max_abs_prediction_diff), stringsAsFactors = FALSE)))
}

s3_max_or_na <- function(x) if (any(is.finite(x))) max(x[is.finite(x)]) else NA_real_

s3_write <- function(x, out_dir, name) {
  if (is.null(x)) x <- data.frame(note = "no rows")
  utils::write.table(x, file.path(out_dir, paste0(name, ".tsv")), sep = "\t", quote = FALSE, row.names = FALSE, na = "NA")
  invisible(nrow(x))
}

# The analysis. `results`: s3_dataset_task() outputs; `expected`: task rows (dataset_id, label) that must
# exist (K0c labels only when T is frozen); `T`: K0c's frozen threshold (NA: K0c not evaluated); `mcmc`:
# data frame form, status ("pass", "fail", "not runnable", "pending") or NULL.
s3_collect <- function(results, expected, out_dir, T = NA_real_, mcmc = NULL, k0c_state = if (is.finite(T)) "frozen" else "T not frozen",
                       allow_incomplete = FALSE, allow_platform_mix = FALSE,
                       label_note = "", smoke_T = FALSE, rules = s3_rules) {
  dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
  unlink(file.path(out_dir, c("INCOMPLETE.md", "incomplete.tsv", "PLATFORM.md")))
  stamp <- format(Sys.time(), "%Y-%m-%d %H:%M %Z")
  if (!length(results)) {
    writeLines(c(sprintf("# INCOMPLETE (%s)", stamp), "", "No task output at all. No tables written."), file.path(out_dir, "INCOMPLETE.md"))
    return(invisible(list(complete = FALSE)))
  }
  bind <- function(k) { x <- lapply(results, `[[`, k); x <- x[!vapply(x, is.null, TRUE)]; if (length(x)) do.call(rbind, x) else NULL }
  info <- bind("info"); fits <- bind("fits"); values <- bind("values")
  k0c <- bind("k0c"); a0s <- bind("a0s"); pool <- bind("pool"); k1d <- bind("k1d"); eq <- bind("equality")
  skipped <- unique(unlist(lapply(results, `[[`, "skipped")))
  # Driver chromosomes per data set for K0c's reading table.
  if (!"driver_chr" %in% names(info)) info$driver_chr <- NA_character_
  # Completeness (step 1's ruling S1): every expected main label available.
  key_e <- paste(expected$dataset_id, expected$label)
  key_a <- paste(fits$dataset_id, fits$fit_label)[fits$available %in% TRUE]
  missing <- expected[!key_e %in% key_a, , drop = FALSE]
  complete <- !nrow(missing)
  if (!complete) {
    utils::write.table(missing, file.path(out_dir, "incomplete.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
    writeLines(c(sprintf("# INCOMPLETE (%s)", stamp), "", sprintf("%d expected fits missing.", nrow(missing)),
                 if (allow_incomplete) "Tables written anyway (allow_incomplete): NOT A RESULT." else "No tables written."),
               file.path(out_dir, "INCOMPLETE.md"))
    if (!allow_incomplete) return(invisible(list(complete = FALSE, missing = missing)))
  }
  plat <- bp_platform_check(fits)
  s3_write(plat$table, out_dir, "platform")
  if (!plat$ok) {
    writeLines(c(sprintf("# PLATFORM CHECK FAILED (%s)", stamp), "", paste("Fields:", paste(plat$problems, collapse = ", ")),
                 if (allow_platform_mix) "Tables written anyway (allow_platform_mix): NOT A RESULT." else "No tables written."),
               file.path(out_dir, "PLATFORM.md"))
    if (!allow_platform_mix) return(invisible(list(complete = complete, platform_ok = FALSE)))
  }
  if (nzchar(label_note)) writeLines(label_note, file.path(out_dir, "LABEL.md"))
  # A T given for a smoke chain (W3.3b R1): banner file, mark in checks, forms and choice tables.
  unlink(file.path(out_dir, "SMOKE_T.md"))
  smoke_mark <- if (isTRUE(smoke_T)) "SMOKE T, NOT A RESULT" else ""
  if (isTRUE(smoke_T)) writeLines(c(sprintf("# SMOKE T, NOT A RESULT (%s)", stamp), "", sprintf("K0c was read at T = %g given for a smoke chain (S3_SMOKE_T), not a frozen T.", T)),
                                  file.path(out_dir, "SMOKE_T.md"))
  # K0c's path records must be consistent before any reading at T (W3.3b R4): a stored `chosen` flag that is not
  # k*, a stored gain or eligibility that disagrees -> K0c is not read ("path inconsistent").
  n_mis <- function(col) if (!is.null(k0c) && col %in% names(k0c)) sum(k0c[[col]] %in% TRUE | (is.numeric(k0c[[col]]) & k0c[[col]] > 0), na.rm = TRUE) else 0L
  mis <- c(chosen = n_mis("chosen_mismatch"), g = n_mis("g_mismatch"), eligible = n_mis("eligible_mismatch"))
  if (identical(k0c_state, "frozen") && any(mis > 0)) k0c_state <- "path inconsistent"
  # K0c at T.
  k0c_status <- if (identical(k0c_state, "not calibratable")) "not calibratable: K0c stops (NOTE_P0 5.2, step 4)" else
    if (identical(k0c_state, "path inconsistent")) sprintf("refused: K0c path records inconsistent (%d chosen, %d gain, %d eligibility mismatches); K0c not read",
                                                           mis[["chosen"]], mis[["g"]], mis[["eligible"]]) else
    if (!identical(k0c_state, "frozen") || !is.finite(T) || length(skipped)) "T not frozen: K0c not evaluated" else
    if (!is.null(k0c)) sprintf("read at T = %g", T) else "no K0c records"
  if (isTRUE(smoke_T)) k0c_status <- paste0(smoke_mark, ": ", k0c_status)
  # Without a frozen T no K0c value may enter a table (task outputs made under another T, or a smoke T).
  if (!identical(k0c_state, "frozen") || !is.finite(T)) {
    values <- values[!grepl("^K0c", values$label), , drop = FALSE]
    fits <- fits[!grepl("^K0c", fits$label), , drop = FALSE]
    k0c <- NULL
  }
  ap <- s3_k0c_apply(values, fits, k0c, info, T, rules)
  values <- ap$values; fits <- ap$fits
  labels <- sort(unique(fits$label[fits$available %in% TRUE]))
  s3_write(info, out_dir, "datasets"); s3_write(fits, out_dir, "fits"); s3_write(values, out_dir, "values")
  forms <- s3_forms[s3_forms$label %in% labels, , drop = FALSE]
  crit <- list(); summ <- list(); crit0 <- list(); summ0 <- list()
  for (code0 in c(FALSE, TRUE)) {
    ctx <- s3_context(info, values, fits, rules, code0)
    for (i in seq_len(nrow(forms))) {
      fc <- s3_form_criteria(ctx, forms[i, ], mcmc)
      if (code0) { fc$rows$decides <- FALSE; crit0[[i]] <- fc$rows; summ0[[i]] <- fc$summary } else { crit[[i]] <- fc$rows; summ[[i]] <- fc$summary }
    }
    if (!code0) { a0s_rows <- s3_a0s_beside(ctx, labels); lost_rows <- s3_landscapes_lost(ctx, labels) }
  }
  summ <- if (length(summ)) do.call(rbind, summ) else NULL
  summ <- s3_k0c_absent_row(summ, labels, k0c_state)
  choice <- if (!is.null(summ)) s3_choice(summ, rules) else NULL
  if (!is.null(choice) && k0c_state %in% c("T not frozen", "path inconsistent") && !("K0c@A0" %in% labels) && "P0" %in% choice$place) {
    i <- choice$place == "P0"
    choice$provisional[i] <- TRUE
    choice$reason[i] <- paste0(choice$reason[i], "; provisional: K0c not evaluated (",
                               if (k0c_state == "T not frozen") "T not frozen" else "path records inconsistent", ")")
  }
  if (!is.null(summ)) summ$banner <- smoke_mark
  if (!is.null(choice)) choice$banner <- smoke_mark
  if (!is.null(summ)) summ$chosen <- summ$form %in% choice$chosen
  inputs84 <- if (!is.null(summ)) summ[summ$pass_8.3 %in% TRUE, c("form", "place", "label", "chosen", "gain", "N_all", "Gb_a", "Gb_a_ci_low",
                                                                    "Gb_a_ci_high", "Gb_b", "Gb_pass", "mcmc")] else NULL
  # In the order 8.4 ranks by: the timing-(a) G-b median, largest first (W3.3b N7).
  if (!is.null(inputs84) && nrow(inputs84)) inputs84 <- inputs84[order(-ifelse(is.finite(inputs84$Gb_a), inputs84$Gb_a, -Inf)), , drop = FALSE]
  s3_write(if (length(crit)) do.call(rbind, crit) else NULL, out_dir, "criteria")
  s3_write(summ, out_dir, "forms")
  s3_write(choice, out_dir, "choice_8_2")
  s3_write(inputs84, out_dir, "inputs_8_4")
  s3_write(if (length(crit0)) do.call(rbind, crit0) else NULL, out_dir, "criteria_code0_beside")
  s3_write(if (length(summ0)) do.call(rbind, summ0) else NULL, out_dir, "forms_code0_beside")
  s3_write(a0s_rows, out_dir, "a0s_beside")
  s3_write(lost_rows, out_dir, "fit_health_landscapes_lost")
  s3_write(a0s, out_dir, "a0s_keep_rule")
  s3_write(ap$readings, out_dir, "k0c_readings")
  if (!is.null(ap$readings)) {
    r <- merge(ap$readings, info[c("dataset_id", "set", "role", "timing", "scenario_class", "test", "effect")], by = "dataset_id")
    r$group <- ifelse(r$set == "TB-O", paste("TB-O", r$scenario_class), ifelse(r$role == "control", paste("TB-D controls", r$timing),
                      paste("TB-D driver", r$timing, r$effect, r$test)))
    mv <- do.call(rbind, lapply(split(r, paste(r$label, r$group)), function(x) data.frame(label = x$label[[1L]], group = x$group[[1L]], n = nrow(x),
      share_moved = mean(x$n_moved > 0), share_moved_driver = mean(x$moved_driver %in% TRUE), share_moved_other = mean(x$moved_other %in% TRUE),
      stringsAsFactors = FALSE)))
    s3_write(mv, out_dir, "k0c_moves")
  }
  s3_write(k0c, out_dir, "k0c_paths")
  s3_write(pool, out_dir, "k1a_pool")
  s3_write(s3_k1d_check(k1d, info, values, rules), out_dir, "k1d_check")
  s3_write(k1d, out_dir, "k1d_rows")
  s3_write(eq, out_dir, "comparator_equality_rows")
  s3_write(s3_equality_summary(eq), out_dir, "comparator_equality")
  s3_write(bp_health_table(fits[!grepl("[.]S[0-3]@|^A0s[.]start", fits$label), , drop = FALSE], info), out_dir, "fit_health")
  checks <- data.frame(check = c("complete", "platform_ok", "k0c", "n_skipped_k0c_labels", "k0c_stages_chosen_mismatch", "k0c_stages_g_mismatch",
                                 "k0c_stages_eligible_mismatch", "analysis_time"),
                       value = c(as.character(complete), as.character(plat$ok), k0c_status, length(skipped), mis[["chosen"]],
                                 mis[["g"]], mis[["eligible"]], stamp), stringsAsFactors = FALSE)
  s3_write(checks, out_dir, "checks")
  invisible(list(complete = complete, platform_ok = plat$ok, forms = summ, choice = choice, criteria = if (length(crit)) do.call(rbind, crit) else NULL))
}
