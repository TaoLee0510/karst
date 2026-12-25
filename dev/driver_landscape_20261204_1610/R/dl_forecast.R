# Metric M5 of the driver-landscape study (PLAN_Ver2.md, section 7; brief
# W1.3): a deterministic expected-value forecast from the sample at the second
# time point to truth$forecast_day, scored against truth$frequency_forecast.
# Secondary; not part of the verdict.
#
# Needs R/dl_landscape.R (dl_true_rate(), dl_favoured(), benchmark helpers)
# and the packages Matrix and transport. KARST rates on the list need the
# karst namespace (dl_karst_rates_on_list(); lib_base is enough, see there).
#
# ---- The engine --------------------------------------------------------------
#
# It follows patch/forecast_rate/R/engine.R (read only), rewritten for this
# study's simulator, src/abm_driver.cpp:
#   - per step of dt = 0.1 day a cell of a clone with fitness f > 0 divides
#     with probability min(1, f dt); f <= 0 does not divide;
#   - each of the N copies of a dividing cell missegregates independently with
#     probability beta (5e-5); a missegregating copy goes to one daughter (+1)
#     and is missing from the other (-1);
#   - a daughter with a copy number outside [1, 8] dies;
#   - thinning above 2e6 cells keeps a uniform binomial fraction: it does not
#     change frequencies in expectation and is ignored.
# Expected counts per step, for karyotype j with n_j cells, N_j copies and
# division fraction d_j:
#   n_j  <- n_j (1 - d_j + 2 p0_j d_j)          p0 = (1 - beta)^N  (no error)
#   n_{j +- e_i} += n_j d_j p1_j c_ij / N_j     p1 = N beta (1 - beta)^(N - 1)
#                                               (exactly one error, on chr i;
#                                               its daughters are j + e_i and j - e_i)
# Divisions with two or more errors (probability about (N beta)^2 / 2, 2.4e-6
# per division at N = 44) are dropped, as in engine.R; so are daughters off the
# list, and daughters outside [1, 8] die as in the simulator.
#
# Rates. The engine takes a rate r per karyotype on the effective (continuous,
# per day) scale and divides the fraction d = min(1, expm1(max(r, 0) dt)) per
# step. For the truth, r = stt_effective_growth_rate(f) = log1p(max(f, 0) dt) / dt
# (dl_true_rate()), so d = max(f, 0) dt exactly: the simulator's expected
# growth. KARST's rate is its division (birth) rate exp(log_birth), as in
# patch/forecast_rate (fitness_mean / (2 P_ii - 1)); alfak's is its fitness.

# The list of the forecast: karyotypes observed at the second time point, then
# their one-step neighbours, then two-step neighbours (copy numbers in
# [min_cn, max_cn]), each once.
dl_forecast_list <- function(dataset, min_cn = 1L, max_cn = 8L) {
  counts <- dataset$counts
  observed <- rownames(counts)[counts[, 2L] > 0]
  step <- function(labels) {
    stt_format_karyotypes(stt_one_step_neighbours(stt_parse_karyotypes(labels), min_cn, max_cn))
  }
  one <- setdiff(step(observed), observed)
  two <- setdiff(step(one), c(observed, one))
  c(observed, one, two)
}

# Index of each karyotype's +1 and -1 neighbour on each chromosome within the
# list (NA off the list), and whether that neighbour is viable (in
# [min_cn, max_cn]).
dl_engine_build <- function(labels, min_cn = 1L, max_cn = 8L) {
  cn <- stt_parse_karyotypes(labels)
  storage.mode(cn) <- "integer"
  plus <- minus <- matrix(NA_integer_, nrow(cn), ncol(cn))
  plus_viable <- cn + 1L <= max_cn
  minus_viable <- cn - 1L >= min_cn
  for (i in seq_len(ncol(cn))) {
    up <- cn
    up[, i] <- up[, i] + 1L
    plus[, i] <- match(stt_format_karyotypes(up), labels)
    dn <- cn
    dn[, i] <- dn[, i] - 1L
    minus[, i] <- match(stt_format_karyotypes(dn), labels)
  }
  plus[!plus_viable] <- NA_integer_
  minus[!minus_viable] <- NA_integer_
  list(labels = labels, cn = cn, copies = rowSums(cn), plus = plus, minus = minus,
       plus_viable = plus_viable, minus_viable = minus_viable)
}

# The expected-count map of one step as a sparse matrix M (n_new = M n), and
# the per-cell losses of a step: daughters off the list (`offlist`) and
# daughters outside [min_cn, max_cn] (`lethal`), per cell of each karyotype.
dl_engine_matrix <- function(eng, rates, beta, dt = 0.1) {
  stopifnot(length(rates) == length(eng$labels), all(is.finite(rates)))
  n <- length(rates)
  N <- eng$copies
  d <- pmin(1, expm1(pmax(rates, 0) * dt))
  p0 <- (1 - beta)^N
  p1 <- N * beta * (1 - beta)^pmax(N - 1, 0)
  share <- eng$cn / pmax(N, 1)
  i_idx <- seq_len(n)
  j_idx <- seq_len(n)
  x <- 1 - d + 2 * p0 * d
  offlist <- lethal <- numeric(n)
  for (chr in seq_len(ncol(eng$cn))) {
    w <- d * p1 * share[, chr]
    for (side in c("plus", "minus")) {
      target <- eng[[side]][, chr]
      viable <- eng[[paste0(side, "_viable")]][, chr]
      ok <- !is.na(target) & w > 0
      i_idx <- c(i_idx, target[ok])
      j_idx <- c(j_idx, which(ok))
      x <- c(x, w[ok])
      offlist <- offlist + ifelse(is.na(target) & viable, w, 0)
      lethal <- lethal + ifelse(!viable, w, 0)
    }
  }
  list(M = Matrix::sparseMatrix(i = i_idx, j = j_idx, x = x, dims = c(n, n)),  # duplicates are summed
       offlist = offlist, lethal = lethal, dropped_multi = d * (1 - p0 - p1))
}

# Run the engine from counts `n0` (aligned with the list) for `steps` steps.
# Frequencies are renormalised every step (the map is linear, so shares are
# unchanged and nothing overflows). Returns the frequencies at the end, with
# attributes: the share of cells lost off the list, lethal and in dropped
# multi-error divisions, summed over steps (each step relative to the
# population then).
dl_engine_run <- function(eng, n0, rates, beta, steps, dt = 0.1) {
  stopifnot(length(n0) == length(eng$labels), steps >= 0)
  step_map <- dl_engine_matrix(eng, rates, beta, dt)
  p <- as.numeric(n0) / sum(n0)
  lost <- c(offlist = 0, lethal = 0, multi = 0)
  for (s in seq_len(steps)) {
    lost <- lost + c(sum(step_map$offlist * p), sum(step_map$lethal * p), sum(step_map$dropped_multi * p))
    p <- as.numeric(step_map$M %*% p)
    p <- p / sum(p)
  }
  names(p) <- eng$labels
  attr(p, "lost") <- lost
  p
}

# ---- Rates on the list ---------------------------------------------------------

# True rates (the simulated landscape, background x driver) on `labels`.
dl_forecast_truth_rates <- function(dataset, labels) {
  dl_true_rate(labels, dataset$truth$centroids, dataset$truth$wavelength, dataset$truth$driver,
               dataset$truth$abm_delta_t)
}

# A method's rates from a prediction table (karyotype, fitness) on `labels`;
# NA where the table has no finite value (then M5 is missing for the method).
dl_rates_from_prediction <- function(prediction, labels) {
  if (is.null(prediction)) return(rep(NA_real_, length(labels)))
  f <- stats::setNames(as.numeric(prediction$fitness), as.character(prediction$karyotype))
  out <- unname(f[labels])
  out[!is.finite(out)] <- NA_real_
  out
}

# KARST's division rate exp(log_birth) on `labels` from a fit extract (W1.1),
# as predict.karst_sparse_joint_fit() places each karyotype:
#   - in the domain (extract$states): its posterior mode log_birth;
#   - an observed karyotype left out of the domain (extract$dropped):
#     extract$observed_level[["log_birth"]];
#   - any other: the trend, intercept + sum dosage dx + sum curvature dx^2 +
#     shell coef * (L1 distance to the nearest major)^shell_power, dx = k - centre.
# `check` (optional): list(prediction, beta). The rates are turned into
# relative fitness, self * exp(log_birth) - reference_fitness with
# self = 2 P_ii - 1 (karst's own sparse_joint_self_probability(), so the
# karst namespace must load), and compared with the fit's predictions on the
# karyotypes both have. The largest absolute difference is returned as
# attribute "max_abs_check" (NA without `check`).
dl_karst_rates_on_list <- function(extract, labels, check = NULL) {
  dl_check_extract(extract)
  st <- extract$states
  co <- extract$coefficients
  coef_of <- function(term) {
    rows <- co[co$term == term, , drop = FALSE]
    rows$estimate[order(rows$chromosome)]
  }
  intercept <- co$estimate[co$term == "intercept"]
  shell_coef <- co$estimate[co$term == "shell"]
  dosage <- coef_of("dosage")
  curvature <- coef_of("curvature")
  log_birth_of <- function(labels) {
    inside <- match(labels, st$karyotype)
    out <- rep(NA_real_, length(labels))
    out[!is.na(inside)] <- st$log_birth[inside[!is.na(inside)]]
    rest <- which(is.na(inside))
    if (length(rest)) {
      cn <- stt_parse_karyotypes(labels[rest])
      major <- stt_parse_karyotypes(st$karyotype[st$major])
      shell <- rep(Inf, nrow(cn))
      for (m in seq_len(nrow(major))) shell <- pmin(shell, rowSums(abs(sweep(cn, 2L, major[m, ], "-"))))
      dx <- sweep(cn, 2L, extract$centre, "-")
      out[rest] <- as.numeric(intercept + dx %*% dosage + dx^2 %*% curvature + shell_coef * shell^extract$shell_power)
      dropped <- labels[rest] %in% extract$dropped & !is.null(extract$observed_level)
      if (any(dropped)) out[rest[dropped]] <- extract$observed_level[["log_birth"]]
    }
    out
  }
  rates <- exp(log_birth_of(labels))
  attr(rates, "max_abs_check") <- NA_real_
  if (!is.null(check)) {
    pred <- check$prediction
    common <- intersect(as.character(pred$karyotype), labels)
    if (length(common)) {
      lb <- log_birth_of(common)
      cn <- stt_parse_karyotypes(common)
      self <- 2 * asNamespace("karst")$sparse_joint_self_probability(cn, check$beta) - 1
      inside <- match(common, st$karyotype)
      self[!is.na(inside)] <- st$self[inside[!is.na(inside)]]
      relative <- self * exp(lb) - extract$reference_fitness
      attr(rates, "max_abs_check") <- max(abs(relative - pred$fitness[match(common, pred$karyotype)]))
    }
  }
  rates
}

# ---- Scores ----------------------------------------------------------------------

# Cell-weighted mean karyotype of a frequency vector named by karyotype.
dl_centroid <- function(freq) {
  drop(crossprod(as.numeric(freq) / sum(freq), stt_parse_karyotypes(names(freq))))
}

# Angle in degrees between two vectors; NA when either is zero.
dl_angle <- function(x, y) {
  nx <- sqrt(sum(x^2))
  ny <- sqrt(sum(y^2))
  if (!(nx > 0 && ny > 0)) return(NA_real_)
  acos(pmax(-1, pmin(1, sum(x * y) / nx / ny))) * 180 / pi
}

# W1 (Wasserstein-1, Euclidean ground distance) between a forecast and the
# true frequencies, as patch/forecast_rate (od_w1): forecast states below
# `floor` (1e-5) are dropped and the rest renormalised; revsimplex.
dl_w1 <- function(forecast, truth, floor = 1e-5) {
  p <- forecast[forecast >= floor]
  q <- truth[truth > 0]
  transport::wasserstein(transport::wpp(stt_parse_karyotypes(names(p)), mass = p / sum(p)),
                         transport::wpp(stt_parse_karyotypes(names(q)), mass = q / sum(q)),
                         method = "revsimplex")
}

# Scores of one forecast against the truth at the forecast day:
#   w1                W1 with the floor 1e-5;
#   angle             angle between the forecast's and the truth's change of
#                     the centroid from the start sample's centroid;
#   fav_error_c<i>    forecast minus true favoured-state fraction of driver i.
dl_forecast_scores <- function(forecast, dataset, start) {
  truth <- dataset$truth$frequency_forecast
  c_start <- dl_centroid(start)
  w1_error <- ""
  w1 <- tryCatch(dl_w1(forecast, truth), error = function(e) { w1_error <<- conditionMessage(e); NA_real_ })
  out <- data.frame(w1 = w1, w1_error = w1_error,
                    angle = dl_angle(dl_centroid(forecast) - c_start, dl_centroid(truth) - c_start),
                    stringsAsFactors = FALSE)
  driver <- dataset$driver
  for (i in seq_along(driver$chr)) {
    one <- list(chr = driver$chr[[i]], dir = driver$dir[[i]], ref = driver$ref[[i]])
    f_fc <- sum(forecast[dl_favoured(names(forecast), one)[, 1L]])
    f_true <- sum(truth[dl_favoured(names(truth), one)[, 1L]]) / sum(truth)
    out[[paste0("fav_forecast_c", i)]] <- f_fc
    out[[paste0("fav_true_c", i)]] <- f_true
    out[[paste0("fav_error_c", i)]] <- f_fc - f_true
  }
  out
}

# M5 of one data set: one row per rate set.
#   rate_sets  named list: name -> rates on the list (numeric, aligned with
#              `labels`); a set with any non-finite rate is reported as
#              missing ("no finite rate on the whole list"), not run.
# The truth and equal rates are added here: "truth" (dl_forecast_truth_rates())
# and "equal" (every karyotype at the start sample's cell-weighted mean true
# rate; any constant keeps frequencies when beta = 0).
# Start: the sample at the second time point (counts column 2). Horizon:
# truth$forecast_day - t1_day, in steps of 0.1 day.
dl_forecast_dataset <- function(dataset, rate_sets = list(), labels = dl_forecast_list(dataset),
                                min_cn = 1L, max_cn = 8L, dt = 0.1) {
  started <- proc.time()[["elapsed"]]
  start <- dataset$counts[, 2L]
  start <- start[start > 0]
  eng <- dl_engine_build(labels, min_cn, max_cn)
  n0 <- numeric(length(labels))
  n0[match(names(start), labels)] <- start
  stopifnot(!anyNA(match(names(start), labels)))
  horizon <- dataset$truth$forecast_day - dataset$t1_day
  steps <- as.integer(round(horizon / dt))
  truth <- dl_forecast_truth_rates(dataset, labels)
  sets <- c(list(truth = truth, equal = rep(sum(n0 * truth) / sum(n0), length(labels))), rate_sets)
  build_seconds <- proc.time()[["elapsed"]] - started
  rows <- lapply(names(sets), function(name) {
    t0 <- proc.time()[["elapsed"]]
    rates <- sets[[name]]
    base <- data.frame(dataset_id = dataset$dataset_id, rates = name, n_list = length(labels), steps = steps,
                       horizon_days = horizon, stringsAsFactors = FALSE)
    if (is.null(rates) || length(rates) != length(labels) || any(!is.finite(rates))) {
      base$status <- "missing: no finite rate on the whole list"
      base$n_finite <- if (is.null(rates)) 0L else sum(is.finite(rates))
      return(base)
    }
    fc <- dl_engine_run(eng, n0, rates, dataset$beta, steps, dt)
    lost <- attr(fc, "lost")
    base$status <- "ok"
    base$n_finite <- length(rates)
    base$mean_rate_start <- sum(n0 * rates) / sum(n0)      # cell-weighted over the start sample
    base$share_rate_le0 <- mean(rates <= 0)                 # karyotypes of the list that do not divide
    base$lost_offlist <- lost[["offlist"]]
    base$lost_lethal <- lost[["lethal"]]
    base$lost_multi <- lost[["multi"]]
    base <- cbind(base, dl_forecast_scores(fc, dataset, start))
    base$seconds <- proc.time()[["elapsed"]] - t0
    base
  })
  out <- dl_rbind_fill(rows)
  attr(out, "build_seconds") <- build_seconds
  out
}

# rbind of data frames with different columns (missing ones are NA).
dl_rbind_fill <- function(rows) {
  rows <- Filter(Negate(is.null), rows)
  if (!length(rows)) return(NULL)
  columns <- unique(unlist(lapply(rows, names)))
  out <- do.call(rbind, lapply(rows, function(r) {
    for (col in setdiff(columns, names(r))) r[[col]] <- NA
    r[columns]
  }))
  rownames(out) <- NULL
  out
}
