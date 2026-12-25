# From fits to the study's answer (PLAN_Ver2.md, sections 7 and 8, as amended
# by Tao's G0 decisions Q1-Q4 in the plan's log; brief W1.3).
#
# Needs R/dl_landscape.R, R/dl_design.R, R/dl_score.R, R/dl_edges.R and
# R/dl_forecast.R.
#
# Layers:
#   1. Fit records: one normalised record per data set x fit type
#      (dl_fit_record()), with the fit status of Q1 = B.
#   2. Per data set (one task each, dl_dataset_metrics()): M1, M2, M3, M4, the
#      secondary driver-part outputs, and (dl_forecast_task()) M5.
#   3. dl_analyse(): collects the per-data-set tables, computes the primary
#      cells, the landscape bootstrap, the classes, the verdict (main and the
#      code-0 sensitivity of Q1 = B), the stop rule, and everything that is
#      reported beside the verdict. Writes tidy TSV tables.
#
# Method (fit type) names: karst_default, karst_known, alfak.

dl_methods <- c("karst_default", "karst_known", "alfak")

# The fit types of a data set (plan section 6): all three for a driver data
# set; a control has no "driver known" fit.
dl_methods_for <- function(dataset) if (identical(dataset$role, "driver")) dl_methods else c("karst_default", "alfak")

# Constants of section 8 (fixed before any result).
dl_rules <- list(
  effects = c(A1 = 1.1, A2 = 1.3, A3 = 2),     # primary arms and their effect m
  pa_labels = c("T15", "T50", "T85"),          # P-A: mean over these, main depth, visible only
  pb_label = "T50",                            # P-B: sparse depth
  low = 0.70, high = 0.85,                     # class thresholds on medians
  min_landscapes = 10L,                        # else "not enough data"
  stop_fraction = 0.10,                        # stop rule (Q1 = B failures)
  n_boot = 10000L, boot_seed = 20261204L,      # landscape bootstrap
  class_order = c("shrinkage deficit", "credited to residuals", "not recovered with drivers known", "no deficit")
)

# Label of the plan's class "not identifiable" (section 8), renamed after the
# patch audit (log/audit_patch.md, A1). Its condition is unchanged: median
# M1_all < 0.70 with interval below 1 for both KARST fits.
dl_class_nr <- "not recovered with drivers known"
dl_class_nr_note <- paste("driver known removes only the driver's shrinkage; other parts of the model are unchanged,",
                          "so this class does not show that the data cannot identify the effect")

# Tag of "driver known" rows in the M2 and M5 tables (patch audit A2; main
# session's ruling of 19:30): those quantities read the far side of the
# reference, where the "driver known" trend bends away from the truth.
dl_known_note <- "not interpreted (far side of the reference; ruling 19:30)"

# ---- 1. Fit records -------------------------------------------------------------

# Integer after "<key>=" in a detail string, NA when absent.
dl_detail_int <- function(detail, key) {
  if (is.null(detail) || is.na(detail)) return(NA_integer_)
  hit <- regmatches(detail, regexpr(paste0(key, "=-?[0-9]+"), detail))
  if (!length(hit)) return(NA_integer_)
  as.integer(sub(paste0(key, "="), "", hit))
}

# A normalised record of one fit. `raw` is what the runner saved (a list with
# status, detail, prediction, seconds; for KARST, extract; for alfak through
# W1.2's runner, prediction_forecast: its predictions on M5's forecast list),
# or NULL when the fit does not exist. kriging_only (alfak) is counted on the
# scored rows, as the karyotypes without a fitness_sd (step-1 audit S9; the
# runner's detail string also counts the forecast rows). The failure rule of Q1 = B is applied later by
# dl_fit_status(), which needs the data set's favoured-step edges.
dl_fit_record <- function(raw, method) {
  if (is.null(raw)) {
    return(list(method = method, available = FALSE, status = "missing", detail = NA_character_, prediction = NULL,
                prediction_forecast = NULL, extract = NULL, convergence = NA_integer_, seconds = NA_real_,
                n_frequent = NA_integer_, kriging_only = NA_integer_, failed = FALSE, fail_reason = "missing"))
  }
  detail <- if (is.null(raw$detail)) NA_character_ else as.character(raw$detail)
  convergence <- if (!is.null(raw$extract$convergence)) as.integer(raw$extract$convergence) else
    dl_detail_int(detail, "convergence")
  kriging <- if (identical(method, "alfak") && !is.null(raw$prediction) && "fitness_sd" %in% names(raw$prediction))
    sum(is.na(raw$prediction$fitness_sd)) else NA_integer_
  list(method = method, available = TRUE, status = as.character(raw$status), detail = detail,
       prediction = raw$prediction, prediction_forecast = raw$prediction_forecast, extract = raw$extract,
       convergence = convergence, seconds = if (is.null(raw$seconds)) NA_real_ else as.numeric(raw$seconds),
       n_frequent = dl_detail_int(detail, "frequent"), kriging_only = as.integer(kriging),
       failed = NA, fail_reason = NA_character_)
}

# Fit status (Q1 = B). A KARST fit counts as failed only with an error
# (status not "ok" or no prediction), convergence code 99, or a non-finite
# prediction on an end of a favoured-step edge (`favoured_ends`: the
# karyotypes at either end of the data set's favoured-step edges). Code 1
# stays in. An alfak fit fails with an error (status not "ok" or no
# prediction). Returns the record with `failed` and `fail_reason` set.
dl_fit_status <- function(fit, favoured_ends) {
  if (!isTRUE(fit$available)) {
    fit$failed <- FALSE
    fit$fail_reason <- "missing"
    return(fit)
  }
  reason <- NA_character_
  if (!identical(fit$status, "ok") || is.null(fit$prediction)) {
    reason <- "error"
  } else if (grepl("^karst", fit$method)) {
    if (isTRUE(fit$convergence == 99L)) {
      reason <- "convergence 99"
    } else {
      f <- stats::setNames(as.numeric(fit$prediction$fitness), as.character(fit$prediction$karyotype))
      if (length(favoured_ends) && any(!is.finite(f[favoured_ends]))) reason <- "non-finite prediction on a favoured-step edge"
    }
  }
  fit$failed <- !is.na(reason)
  fit$fail_reason <- if (is.na(reason)) "ok" else reason
  fit
}

# Fit index of step 1 (W1.2's runner): <fits_dir>/<fit_type>/<dataset_id>.rds.
dl_fit_index_step1 <- function(fits_dir) {
  rows <- lapply(dl_methods, function(type) {
    files <- list.files(file.path(fits_dir, type), pattern = "\\.rds$", full.names = TRUE)
    files <- files[!grepl("\\.prov\\.rds$", files)]
    if (!length(files)) return(NULL)
    data.frame(dataset_id = sub("\\.rds$", "", basename(files)), fit_type = type, path = files,
               stringsAsFactors = FALSE)
  })
  do.call(rbind, rows)
}

# Fit index of the pilot (W0.5): <dir>/<dataset_id>__karst_sparse_joint_balance.rds
# (KARST default) and <dataset_id>__alfak_minobs20.rds (alfak).
dl_fit_index_pilot <- function(fits_dir) {
  files <- list.files(fits_dir, pattern = "\\.rds$", full.names = TRUE)
  type <- ifelse(grepl("__karst_sparse_joint_balance\\.rds$", files), "karst_default",
                 ifelse(grepl("__alfak_minobs20\\.rds$", files), "alfak", NA))
  data.frame(dataset_id = sub("__.*$", "", basename(files)), fit_type = type, path = files,
             stringsAsFactors = FALSE)[!is.na(type), ]
}

# The fit records of a data set from a fit index; `extract_override` (optional,
# pilot only): fit_type -> function(dataset_id) returning an extract or NULL.
dl_load_fits <- function(dataset_id, fit_index, methods = dl_methods, extract_override = NULL) {
  out <- lapply(methods, function(method) {
    row <- fit_index[fit_index$dataset_id == dataset_id & fit_index$fit_type == method, , drop = FALSE]
    if (nrow(row) > 1L) stop("Two fits of ", method, " for ", dataset_id, call. = FALSE)
    raw <- if (nrow(row)) readRDS(row$path) else NULL
    if (!is.null(raw) && is.null(raw$extract) && !is.null(extract_override[[method]])) {
      raw$extract <- extract_override[[method]](dataset_id, raw)
    }
    dl_fit_record(raw, method)
  })
  names(out) <- methods
  out
}

# ---- 2. Per data set -----------------------------------------------------------------

# One row describing a data set: ids, design, days, interval, the true
# favoured-state fraction of each driver at both time points and its
# visibility class at the second (section 7: not yet < 5%, visible 5-95%,
# finished > 95%), the moved-day record.
dl_dataset_info <- function(dataset, set = "main") {
  d <- dataset$driver
  out <- data.frame(
    dataset_id = dataset$dataset_id, set = set, landscape_id = dataset$landscape_id,
    wavelength_class = dataset$wavelength_class, timing = dataset$timing, arm = dataset$arm, role = dataset$role,
    control_id = if (is.null(dataset$control_id)) NA_character_ else dataset$control_id,
    timepoint_label = if (is.null(dataset$timepoint_label)) NA_character_ else dataset$timepoint_label,
    depth_label = dataset$depth_label, t0_day = dataset$t0_day, t1_day = dataset$t1_day,
    interval = dataset$interval, forecast_day = dataset$truth$forecast_day,
    t1_day_moved_by = if (is.null(dataset$t1_day_moved_by)) NA_real_ else dataset$t1_day_moved_by,
    t1_day_was_moved = if (is.null(dataset$t1_day_was_moved)) NA else dataset$t1_day_was_moved,
    shape = d$shape, m = d$m, n_drivers = length(d$chr),
    observed_karyotypes = sum(rowSums(dataset$counts) > 0), scored_karyotypes = nrow(dataset$nodes),
    stringsAsFactors = FALSE)
  for (i in 1:3) {
    has <- i <= length(d$chr)
    out[[paste0("chr_c", i)]] <- if (has) d$chr[[i]] else NA_integer_
    out[[paste0("fav_t0_c", i)]] <- if (has) unname(dataset$truth$favoured_t0[[i]]) else NA_real_
    out[[paste0("fav_t1_c", i)]] <- if (has) unname(dataset$truth$favoured_t1[[i]]) else NA_real_
    out[[paste0("visibility_c", i)]] <- if (has) unname(dl_visibility(dataset$truth$favoured_t1[[i]])) else NA_character_
  }
  out
}

# Everything per data set except M5. `fits`: named list of fit records
# (dl_load_fits()). For a driver data set, `control` and `control_fits` are
# its control (control_id) and the control's fit records: they give M4's
# driver-minus-control pair and the paired driver-part recovery (both with the
# driver data set's drivers). Returns a list of data frames.
dl_dataset_metrics <- function(dataset, fits, control = NULL, control_fits = NULL, set = "main") {
  id <- dataset$dataset_id
  info <- dl_dataset_info(dataset, set)
  preds <- function(fs) lapply(fs, function(f) if (isTRUE(f$available) && identical(f$status, "ok")) f$prediction else NULL)
  edges <- dl_edge_table(dataset, preds(fits))
  favoured_ends <- unique(c(edges$lo[edges$favoured], edges$hi[edges$favoured]))
  fits <- lapply(fits, dl_fit_status, favoured_ends = favoured_ends)
  # A failed fit is counted and not scored: its differences are removed.
  for (f in fits) if (isTRUE(f$failed)) edges[[paste0("dp_", f$method)]] <- NA_real_
  fit_rows <- do.call(rbind, lapply(fits, function(f) {
    data.frame(dataset_id = id, method = f$method, available = f$available, status = f$status,
               failed = f$failed, fail_reason = f$fail_reason, convergence = f$convergence,
               code1 = isTRUE(f$convergence == 1L), has_extract = !is.null(f$extract), seconds = f$seconds,
               n_frequent = f$n_frequent, kriging_only = f$kriging_only, stringsAsFactors = FALSE)
  }))
  scored <- Filter(function(f) isTRUE(f$available) && !isTRUE(f$failed), fits)
  m1 <- do.call(rbind, lapply(scored, function(f) cbind(data.frame(dataset_id = id, method = f$method,
                                                                  stringsAsFactors = FALSE), dl_m1(edges, f$method))))
  m1_source <- if (!is.null(scored$alfak)) cbind(data.frame(dataset_id = id, method = "alfak", stringsAsFactors = FALSE),
                                                 dl_m1_by_source(edges, scored$alfak$prediction)) else NULL
  m2 <- do.call(rbind, lapply(scored, function(f) dl_m2_fit(dataset, f)))
  m3 <- NULL
  m3_coef <- NULL
  m3_scales <- NULL
  for (f in scored[grepl("^karst", names(scored))]) {
    if (is.null(f$extract)) next
    m3 <- rbind(m3, cbind(data.frame(dataset_id = id, method = f$method, stringsAsFactors = FALSE),
                          dl_m3(edges, f$extract, edges[[paste0("dp_", f$method)]])))
    co <- dl_karst_coefficients(f$extract, dataset$driver)
    m3_scales <- rbind(m3_scales, cbind(data.frame(dataset_id = id, method = f$method, stringsAsFactors = FALSE), co$scales))
    if (!is.null(co$drivers) && identical(dataset$role, "driver")) {
      m3_coef <- rbind(m3_coef, cbind(data.frame(dataset_id = id, method = f$method, stringsAsFactors = FALSE), co$drivers))
    }
  }
  out <- list(info = info, fits = fit_rows, m1 = m1, m1_source = m1_source, m2 = m2, m3 = m3,
              m3_coefficients = m3_coef, m3_scales = m3_scales,
              driver_split = cbind(data.frame(dataset_id = id, stringsAsFactors = FALSE), dl_driver_split_summary(edges)),
              raw_step = cbind(data.frame(dataset_id = id, stringsAsFactors = FALSE), dl_raw_step(dataset)),
              favoured_edges = cbind(data.frame(dataset_id = id, stringsAsFactors = FALSE), edges[edges$favoured, , drop = FALSE]))
  if (identical(dataset$role, "driver")) {
    m4 <- list()
    for (f in scored) {
      r <- dl_m4_fit(dataset, f, dataset$driver)
      if (!is.null(r)) m4[[length(m4) + 1L]] <- cbind(data.frame(dataset_id = id, method = f$method, of = "driver",
                                                                 stringsAsFactors = FALSE), r)
    }
    recovery <- NULL
    if (!is.null(control)) {
      if (!identical(control$dataset_id, dataset$control_id)) stop("The control of ", id, " is ", dataset$control_id, call. = FALSE)
      cedges <- dl_edge_table(control, preds(control_fits), driver = dataset$driver)
      cfavoured <- unique(c(cedges$lo[cedges$favoured], cedges$hi[cedges$favoured]))
      control_fits <- lapply(control_fits, dl_fit_status, favoured_ends = cfavoured)
      for (f in control_fits) if (isTRUE(f$failed)) cedges[[paste0("dp_", f$method)]] <- NA_real_
      cscored <- Filter(function(f) isTRUE(f$available) && !isTRUE(f$failed), control_fits)
      for (f in cscored) {
        r <- dl_m4_fit(control, f, dataset$driver)
        if (!is.null(r)) m4[[length(m4) + 1L]] <- cbind(data.frame(dataset_id = id, method = f$method, of = "control",
                                                                   stringsAsFactors = FALSE), r)
      }
      pairs <- list(c("karst_default", "karst_default"), c("alfak", "alfak"), c("karst_known", "karst_default"))
      for (p in pairs) {
        if (is.null(scored[[p[[1L]]]]) || is.null(cscored[[p[[2L]]]])) next
        recovery <- rbind(recovery, cbind(data.frame(dataset_id = id, method = p[[1L]], control_method = p[[2L]],
                                                     stringsAsFactors = FALSE),
                                          dl_driver_part_recovery(edges, cedges, p[[1L]], p[[2L]])))
      }
    }
    out$m4 <- if (length(m4)) do.call(rbind, m4) else NULL
    out$driver_part_recovery <- recovery
    out$history_pair <- cbind(data.frame(dataset_id = id, stringsAsFactors = FALSE),
                              dl_history_pair(fits$karst_default, fits$karst_known))
  }
  out
}

# Exploratory, outside the verdict (patch audit A1): a fit-free estimate of
# the favoured step of c1 from the raw counts. Classes: the favoured state of
# c1 (u >= 1, plan section 4.1) and its reference state (u = 0). With n_F, n_R
# the cells of the two classes in the sample at each time point,
#   raw_est = [log(n_F1 / n_R1) - log(n_F0 / n_R0)] / interval,
# the difference of the classes' log growth per day; a zero count is replaced
# by 0.5 (`zero_counts` says how many of the four were). Compared with
#   raw_true = mean true rate of the favoured class - mean true rate of the
#              reference class, each weighted by the true frequencies at t0
#              (truth$frequency_t0), true rate = dl_true_rate() (background x
#              driver, effective rate);
# raw_ratio = raw_est / raw_true. For a control the classes are those of its
# bookkeeping c1 (the true difference is then the background's). Returns one
# row (NA where a class is empty in the true t0 population).
dl_raw_step <- function(dataset) {
  d <- dataset$driver
  if (is.null(d) || !length(d$chr)) {
    return(data.frame(raw_est = NA_real_, raw_true = NA_real_, raw_ratio = NA_real_, zero_counts = NA_integer_,
                      n_fav_t0 = NA_real_, n_ref_t0 = NA_real_, n_fav_t1 = NA_real_, n_ref_t1 = NA_real_))
  }
  u_of <- function(labels) d$dir[[1L]] * (stt_parse_karyotypes(labels)[, d$chr[[1L]]] - d$ref[[1L]])
  counts <- dataset$counts
  u <- u_of(rownames(counts))
  n <- c(fav0 = sum(counts[u >= 1, 1L]), ref0 = sum(counts[u == 0, 1L]),
         fav1 = sum(counts[u >= 1, 2L]), ref1 = sum(counts[u == 0, 2L]))
  zero <- sum(n == 0)
  m <- ifelse(n == 0, 0.5, n)
  est <- (log(m[["fav1"]] / m[["ref1"]]) - log(m[["fav0"]] / m[["ref0"]])) / dataset$interval
  freq <- dataset$truth$frequency_t0
  truth <- NA_real_                       # no true t0 population stored: no true value
  if (length(freq)) {
    ut <- u_of(names(freq))
    rate <- dl_true_rate(names(freq), dataset$truth$centroids, dataset$truth$wavelength, dataset$truth$driver,
                         dataset$truth$abm_delta_t)
    wmean <- function(use) if (sum(freq[use]) > 0) sum(freq[use] * rate[use]) / sum(freq[use]) else NA_real_
    truth <- wmean(ut >= 1) - wmean(ut == 0)
  }
  data.frame(raw_est = est, raw_true = truth, raw_ratio = dl_ratio(est, abs(truth)) * sign(truth),
             zero_counts = zero, n_fav_t0 = n[["fav0"]], n_ref_t0 = n[["ref0"]], n_fav_t1 = n[["fav1"]],
             n_ref_t1 = n[["ref1"]])
}

# The balance-prior history chosen by the default and the "driver known" fit
# of one driver data set (patch audit A5), from the fit extracts
# (`extract$history`, W1.1's dl_karst_extract(): the chosen candidate's
# history). same_history is NA unless both fits are scored and have it.
dl_history_pair <- function(default, known) {
  h <- function(f) {
    if (is.null(f) || !isTRUE(f$available) || isTRUE(f$failed)) return(list(value = NA_real_, why = "no scored fit"))
    if (is.null(f$extract)) return(list(value = NA_real_, why = "no fit extract"))
    if (is.null(f$extract$history)) return(list(value = NA_real_, why = "extract has no history"))
    list(value = as.numeric(f$extract$history), why = "ok")
  }
  a <- h(default)
  b <- h(known)
  same <- if (is.finite(a$value) && is.finite(b$value)) isTRUE(all.equal(a$value, b$value)) else NA
  data.frame(history_default = a$value, history_known = b$value, same_history = same,
             history_status = if (identical(a$why, "ok") && identical(b$why, "ok")) "ok" else
               paste0("default: ", a$why, "; known: ", b$why), stringsAsFactors = FALSE)
}

# M5 of a data set from its fit records: rate sets of the methods whose
# rates are finite on the whole list (KARST from its extract, checked against
# its predictions; alfak from its prediction table, which must cover the
# list). Missing ones are reported with the reason.
dl_forecast_task <- function(dataset, fits) {
  edges <- dl_edge_table(dataset)
  fits <- lapply(fits, dl_fit_status, favoured_ends = unique(c(edges$lo[edges$favoured], edges$hi[edges$favoured])))
  labels <- dl_forecast_list(dataset)
  rate_sets <- list()
  notes <- list()
  for (f in fits) {
    if (!isTRUE(f$available) || isTRUE(f$failed) || !identical(f$status, "ok")) {
      notes[[f$method]] <- if (!isTRUE(f$available)) "missing: no fit" else "missing: failed fit"
      next
    }
    if (grepl("^karst", f$method)) {
      if (is.null(f$extract)) {
        notes[[f$method]] <- "missing: no fit extract"
        next
      }
      rates <- dl_karst_rates_on_list(f$extract, labels, check = list(prediction = f$prediction, beta = dataset$beta))
      check <- attr(rates, "max_abs_check")
      if (!is.finite(check) || check > 1e-8) {
        notes[[f$method]] <- sprintf("missing: extract does not reproduce the predictions (max abs %.3g)", check)
        next
      }
      rate_sets[[f$method]] <- as.numeric(rates)
    } else {
      # alfak: its predictions on the forecast list (runner field
      # prediction_forecast, step-1 audit S4); else the scored rows only,
      # which do not cover the list (then M5 is reported missing).
      pred <- if (!is.null(f$prediction_forecast)) f$prediction_forecast else f$prediction
      rate_sets[[f$method]] <- dl_rates_from_prediction(pred, labels)
    }
  }
  # Level-aligned variants (ruling S10, report only; precedent
  # patch/forecast_rate f1a): alfak and KARST default shifted by one constant
  # each so that their mean rate over the start sample equals the truth's.
  start <- dataset$counts[, 2L]
  weights <- numeric(length(labels))
  weights[match(names(start[start > 0]), labels)] <- start[start > 0]
  truth <- dl_forecast_truth_rates(dataset, labels)
  for (m in c("alfak", "karst_default")) {
    if (!is.null(rate_sets[[m]]) && all(is.finite(rate_sets[[m]]))) {
      rate_sets[[paste0(m, "_aligned")]] <- dl_align_rates(rate_sets[[m]], truth, weights)
    }
  }
  out <- dl_forecast_dataset(dataset, rate_sets, labels)
  build_seconds <- attr(out, "build_seconds")
  for (m in names(notes)) {
    out <- dl_rbind_fill(list(out, data.frame(dataset_id = dataset$dataset_id, rates = m, status = notes[[m]],
                                              stringsAsFactors = FALSE)))
  }
  out$method <- sub("_aligned$", "", out$rates)
  out$variant <- ifelse(grepl("_aligned$", out$rates), "aligned", ifelse(out$rates %in% c("truth", "equal"), "reference", "raw"))
  out$label <- ifelse(out$method %in% c("alfak", "karst_default"), "report only, outside the verdict", "")
  attr(out, "build_seconds") <- build_seconds
  out
}

# Level alignment (ruling S10): `rates` shifted by the constant that makes
# their weighted mean over `weights` (the start sample's cells on the list)
# equal that of `truth` on the same karyotypes and weights. Differences
# between karyotypes are kept.
dl_align_rates <- function(rates, truth, weights) {
  w <- weights / sum(weights)
  rates + (sum(w * truth) - sum(w * rates))
}

# ---- 3. Landscape bootstrap ----------------------------------------------------------

# Median over landscapes with a 95% percentile interval from resampling
# landscapes (`n_boot` draws, fixed `seed`). `values`: a data frame with one
# row per landscape (column landscape_id) and one column per statistic, NA
# where a landscape has no value. All statistics share the same draws of
# landscapes (paired differences are their own per-landscape column, so they
# are resampled with the landscapes); each draw's median of a statistic is
# taken over the drawn landscapes that have a value for it. Returns one row
# per statistic: statistic, n_landscapes, median, ci_low, ci_high.
dl_bootstrap <- function(values, stats = setdiff(names(values), "landscape_id"),
                         n_boot = dl_rules$n_boot, seed = dl_rules$boot_seed) {
  values <- values[order(values$landscape_id), , drop = FALSE]
  n <- nrow(values)
  empty <- data.frame(statistic = stats, n_landscapes = 0L, median = NA_real_, ci_low = NA_real_, ci_high = NA_real_,
                      stringsAsFactors = FALSE)
  if (!n) return(empty)
  dl_set_seed(seed)
  draws <- matrix(sample.int(n, n * n_boot, replace = TRUE), nrow = n_boot)
  row_median <- if (requireNamespace("matrixStats", quietly = TRUE)) {
    function(m) matrixStats::rowMedians(m, na.rm = TRUE)
  } else function(m) apply(m, 1L, stats::median, na.rm = TRUE)
  do.call(rbind, lapply(stats, function(s) {
    v <- as.numeric(values[[s]])
    k <- sum(!is.na(v))
    if (!k) return(empty[empty$statistic == s, ])
    boot <- row_median(matrix(v[draws], nrow = n_boot))
    q <- stats::quantile(boot, c(0.025, 0.975), na.rm = TRUE, names = FALSE)
    data.frame(statistic = s, n_landscapes = k, median = stats::median(v, na.rm = TRUE), ci_low = q[[1L]],
               ci_high = q[[2L]], stringsAsFactors = FALSE)
  }))
}

# Mean of the non-missing values; NA when there is none.
dl_mean_na <- function(x) if (all(is.na(x))) NA_real_ else mean(x, na.rm = TRUE)

# Per-landscape means of per-data-set values: `x` has landscape_id, the
# grouping columns `by` and the value column `value`. Returns landscape_id,
# the groups and `value` (the mean over the group's data sets of that
# landscape).
dl_landscape_means <- function(x, by, value = "value") {
  if (is.null(x) || !nrow(x)) return(NULL)
  key <- interaction(x[c(by, "landscape_id")], drop = TRUE, lex.order = TRUE)
  first <- x[!duplicated(key), c(by, "landscape_id"), drop = FALSE]
  first[[value]] <- as.numeric(tapply(x[[value]], key, dl_mean_na)[as.character(key[!duplicated(key)])])
  rownames(first) <- NULL
  first
}

# Cell summaries for everything reported beside the verdict: per group of
# `by`, the per-landscape means of `value` (per data set), then the median over
# landscapes with its bootstrap interval. Returns list(cells, landscapes).
dl_summarise <- function(x, by, value = "value") {
  lm <- dl_landscape_means(x, by, value)
  if (is.null(lm)) return(list(cells = NULL, landscapes = NULL))
  key <- interaction(lm[by], drop = TRUE, lex.order = TRUE)
  cells <- do.call(rbind, lapply(split(seq_len(nrow(lm)), key), function(rows) {
    part <- lm[rows, , drop = FALSE]
    b <- dl_bootstrap(data.frame(landscape_id = part$landscape_id, value = part[[value]]), "value")
    cbind(part[1L, by, drop = FALSE], b[c("n_landscapes", "median", "ci_low", "ci_high")])
  }))
  rownames(cells) <- NULL
  list(cells = cells, landscapes = lm)
}

# ---- 3. Primary cells, classes and verdict -----------------------------------------------

# Per data set, the statistics of the primary tests (section 8) from M1:
# def_all, def_obs, def_unobs (KARST default), known_all (driver known), and
# diff_all = known_all - def_all (paired within the data set; NA unless both).
# `code0_only`: the sensitivity of Q1 = B, keeping only fits with convergence
# code 0 (others set to NA).
dl_primary_values <- function(info, m1, fits, code0_only = FALSE) {
  d <- info[info$role == "driver", c("dataset_id", "landscape_id", "timing", "arm", "timepoint_label", "depth_label",
                                     "visibility_c1"), drop = FALSE]
  get <- function(method, version) {
    if (is.null(m1)) return(rep(NA_real_, nrow(d)))
    rows <- m1[m1$method == method & m1$version == version, , drop = FALSE]
    v <- rows$value[match(d$dataset_id, rows$dataset_id)]
    if (code0_only) {
      fr <- fits[fits$method == method, , drop = FALSE]
      conv <- fr$convergence[match(d$dataset_id, fr$dataset_id)]
      v[!(conv %in% 0L)] <- NA_real_
    }
    v
  }
  d$def_all <- get("karst_default", "all")
  d$def_obs <- get("karst_default", "obs")
  d$def_unobs <- get("karst_default", "unobs")
  d$known_all <- get("karst_known", "all")
  d$diff_all <- d$known_all - d$def_all
  d
}

dl_primary_stats <- c("def_all", "known_all", "diff_all", "def_obs", "def_unobs")

# The data sets of a primary test: P-A = the arm at main depth, T15/T50/T85,
# visible class of c1 only; P-B = the arm at sparse depth, T50 (the plan sets
# no visibility filter on P-B; `pb_visible_only` = TRUE adds it).
dl_test_rows <- function(prim, timing, arm, test, pb_visible_only = FALSE) {
  base <- prim$timing == timing & prim$arm == arm
  if (test == "P-A") {
    base & prim$depth_label == "main" & prim$timepoint_label %in% dl_rules$pa_labels & prim$visibility_c1 %in% "visible"
  } else {
    base & prim$depth_label == "sparse" & prim$timepoint_label == dl_rules$pb_label &
      (!pb_visible_only | prim$visibility_c1 %in% "visible")
  }
}

# Per-landscape values of one primary test: the mean of each statistic over
# the test's data sets of the landscape (P-A: up to three; P-B: one).
dl_test_landscapes <- function(prim, rows) {
  part <- prim[rows, , drop = FALSE]
  if (!nrow(part)) return(data.frame(landscape_id = character()))
  ids <- sort(unique(part$landscape_id))
  out <- data.frame(landscape_id = ids, stringsAsFactors = FALSE)
  for (s in dl_primary_stats) {
    out[[s]] <- vapply(ids, function(l) dl_mean_na(part[[s]][part$landscape_id == l]), numeric(1))
  }
  out$n_datasets <- vapply(ids, function(l) sum(part$landscape_id == l), integer(1))
  out
}

# The classes of section 8, exactly as the plan's table writes them, for one
# test. `s`: data frame of dl_bootstrap() rows for the statistics def_all,
# known_all, diff_all, def_obs, def_unobs. A test with fewer than
# `min_landscapes` landscapes with a def_all value is "not enough data". A
# statistic with fewer than `min_landscapes` landscapes cannot enter a
# condition: that condition is NA (not met). Returns a list: class (the first
# matching class in the plan's order, else "intermediate"), matched (every
# class whose condition holds, ";"-joined), and each condition (TRUE, FALSE,
# NA).
dl_classify <- function(s, rules = dl_rules) {
  get <- function(stat) {
    r <- s[s$statistic == stat, , drop = FALSE]
    if (!nrow(r) || r$n_landscapes < rules$min_landscapes) return(NULL)
    r
  }
  def_all <- get("def_all")
  known_all <- get("known_all")
  diff_all <- get("diff_all")
  def_obs <- get("def_obs")
  def_unobs <- get("def_unobs")
  low <- rules$low
  high <- rules$high
  below <- function(x) x$median < low && x$ci_high < 1          # "median < 0.70 with interval below 1"
  need <- function(...) all(!vapply(list(...), is.null, logical(1)))
  cond <- c(
    "shrinkage deficit" = if (need(def_all, known_all, diff_all))
      below(def_all) && known_all$median >= high && diff_all$ci_low > 0 else NA,
    "credited to residuals" = if (need(def_obs, def_unobs))
      def_obs$median >= high && below(def_unobs) else NA,
    "not recovered with drivers known" = if (need(def_all, known_all))     # the plan's "not identifiable"
      below(def_all) && below(known_all) else NA,
    "no deficit" = if (need(def_all, def_unobs))
      def_all$median >= high && def_unobs$median >= high else NA)
  if (is.null(def_all)) {
    return(list(class = "not enough data", matched = "", conditions = cond))
  }
  matched <- names(cond)[cond %in% TRUE]
  class <- if (length(matched)) matched[[1L]] else "intermediate"
  # Step-1 audit S13: with def_all below 0.70, the two classes that need the
  # driver-known fit cannot be evaluated when it (or the paired difference)
  # has fewer than `min_landscapes` landscapes. `matched` still lists what
  # holds, so the verdict still reads e.g. "credited to residuals".
  if (def_all$median < low && (is.null(known_all) || is.null(diff_all))) class <- "not enough data (driver known)"
  list(class = class, matched = paste(matched, collapse = ";"), conditions = cond)
}

# The verdict of section 8 from the decision table (one row per test, with
# columns timing, class, matched, and the stop flag `stop_rule`):
#   - stop rule triggered in any primary cell: "stop: report and wait";
#   - "propose step 2" if at least one test is "shrinkage deficit" or
#     "credited to residuals" (in its matched classes); the timings are named;
#   - "close the line" if all twelve tests are "no deficit";
#   - otherwise "report without a proposal".
dl_verdict <- function(table, n_tests = 12L) {
  propose <- grepl("shrinkage deficit|credited to residuals", table$matched)
  timings <- sort(unique(table$timing[propose]))
  by_classes <- if (any(propose)) "propose step 2" else
    if (nrow(table) == n_tests && all(table$class == "no deficit")) "close the line" else "report without a proposal"
  stopped <- any(table$stop_rule %in% TRUE)
  data.frame(verdict = if (stopped) "stop: report and wait" else by_classes, verdict_by_classes = by_classes,
             stop_rule_triggered = stopped,
             propose_timings = paste(timings, collapse = ","),
             propose_tests = paste(paste(table$timing, table$effect, table$test, sep = "/")[propose], collapse = ";"),
             tests_no_deficit = sum(table$class == "no deficit"),
             tests_not_enough_data = sum(table$class == "not enough data"), n_tests = nrow(table),
             stringsAsFactors = FALSE)
}

# The fits of a primary cell for the stop rule and the code-1 rates (Q1 = B):
# KARST fits (default and driver known) of the cell's data sets (P-A: the arm
# at main depth, T15/T50/T85, any visibility; P-B: sparse T50), and the
# KARST default fits of their controls. Returns one row.
dl_cell_fit_status <- function(info, fits, timing, arm, test, history = NULL, expected = NULL) {
  drv <- info[info$role == "driver" & info$timing == timing & info$arm == arm, , drop = FALSE]
  drv <- if (test == "P-A") drv[drv$depth_label == "main" & drv$timepoint_label %in% dl_rules$pa_labels, , drop = FALSE] else
    drv[drv$depth_label == "sparse" & drv$timepoint_label == dl_rules$pb_label, , drop = FALSE]
  pick <- function(ids, method) fits[fits$dataset_id %in% ids & fits$method == method, , drop = FALSE]
  def <- pick(drv$dataset_id, "karst_default")
  known <- pick(drv$dataset_id, "karst_known")
  ctl <- pick(unique(drv$control_id), "karst_default")
  karst <- rbind(def, known)
  avail <- karst[karst$available, , drop = FALSE]
  rate <- function(x) if (nrow(x)) mean(x$code1[x$available & !x$failed]) else NA_real_
  # Ruling S1 (22:15): a missing fit counts as failed. The denominator is the
  # expected KARST fits of the cell: from the expected list (the manifest's,
  # or the pilot's own) when given, else default and driver known for each
  # driver data set. dl_analyse() has already checked completeness, so every
  # expected data set is in `info`.
  n_expected <- if (is.null(expected)) 2L * nrow(drv) else
    sum(expected$dataset_id %in% drv$dataset_id & expected$fit_type %in% c("karst_default", "karst_known"))
  if (!is.null(expected)) {
    avail <- avail[paste(avail$dataset_id, avail$method) %in% paste(expected$dataset_id, expected$fit_type), , drop = FALSE]
  }
  missing <- n_expected - nrow(avail)
  failed_fraction <- if (n_expected) (sum(avail$failed) + missing) / n_expected else NA_real_
  data.frame(n_datasets = nrow(drv), karst_fits_expected = n_expected, karst_fits_available = nrow(avail),
             karst_fits_missing = missing, karst_failed = sum(avail$failed),
             karst_failed_fraction = failed_fraction,
             stop_rule = isTRUE(failed_fraction > dl_rules$stop_fraction),
             code1_rate_default = rate(def), code1_rate_known = rate(known),
             n_controls = length(unique(drv$control_id)), code1_rate_control_default = rate(ctl),
             alfak_failed = sum(fits$failed[fits$dataset_id %in% drv$dataset_id & fits$method == "alfak" & fits$available]),
             alfak_missing = sum(!fits$available[fits$dataset_id %in% drv$dataset_id & fits$method == "alfak"]),
             history_pairs = if (is.null(history)) 0L else sum(!is.na(history$same_history[history$dataset_id %in% drv$dataset_id])),
             history_differ = if (is.null(history)) 0L else sum(history$same_history[history$dataset_id %in% drv$dataset_id] %in% FALSE),
             stringsAsFactors = FALSE)
}

# The whole decision table (2 timings x 3 effects x 2 tests) for one analysis
# ("main", or "code0_sensitivity" with code0_only = TRUE). Returns
# list(table, landscapes, values, verdict).
dl_decision <- function(info, m1, fits, analysis = "main", code0_only = FALSE, pb_visible_only = FALSE,
                        history = NULL, expected = NULL) {
  prim <- dl_primary_values(info, m1, fits, code0_only)
  rows <- list()
  land <- list()
  for (timing in c("a", "b")) for (arm in names(dl_rules$effects)) for (test in c("P-A", "P-B")) {
    use <- dl_test_rows(prim, timing, arm, test, pb_visible_only)
    lv <- dl_test_landscapes(prim, use)
    boot <- dl_bootstrap(lv, dl_primary_stats)
    cls <- dl_classify(boot)
    status <- dl_cell_fit_status(info, fits, timing, arm, test, history, expected)
    row <- data.frame(analysis = analysis, timing = timing, effect = dl_rules$effects[[arm]], arm = arm, test = test,
                      n_datasets_used = sum(use), stringsAsFactors = FALSE)
    for (s in dl_primary_stats) {
      b <- boot[boot$statistic == s, ]
      row[[paste0(s, "_n")]] <- b$n_landscapes
      row[[paste0(s, "_median")]] <- b$median
      row[[paste0(s, "_ci_low")]] <- b$ci_low
      row[[paste0(s, "_ci_high")]] <- b$ci_high
    }
    for (k in names(cls$conditions)) row[[paste0("cond_", gsub(" ", "_", k))]] <- cls$conditions[[k]]
    row$class <- cls$class
    row$matched <- cls$matched
    row$class_note <- if (grepl(dl_class_nr, cls$matched, fixed = TRUE)) dl_class_nr_note else ""
    row <- cbind(row, status)
    rows[[length(rows) + 1L]] <- row
    if (nrow(lv)) land[[length(land) + 1L]] <- cbind(data.frame(analysis = analysis, timing = timing, arm = arm,
                                                                test = test, stringsAsFactors = FALSE), lv)
  }
  table <- do.call(rbind, rows)
  list(table = table, landscapes = dl_rbind_fill(land), values = cbind(data.frame(analysis = analysis), prim),
       verdict = cbind(data.frame(analysis = analysis, stringsAsFactors = FALSE), dl_verdict(table)))
}

# ---- 3. Collect and write ------------------------------------------------------------------

# ---- Completeness and task inputs (step-1 audit S1, S2) --------------------------------

# The fits a set must have (ruling S1, 22:15): KARST default and alfak for
# every data set, driver known for every driver data set. `rows`: data frame
# with dataset_id and role (the manifest's rows of the set, or the pilot's).
dl_expected_fits <- function(rows, fit_types = dl_methods) {
  out <- do.call(rbind, lapply(seq_len(nrow(rows)), function(i) {
    types <- if (identical(rows$role[[i]], "driver")) fit_types else setdiff(fit_types, "karst_known")
    data.frame(dataset_id = rows$dataset_id[[i]], fit_type = types, stringsAsFactors = FALSE)
  }))
  rownames(out) <- NULL
  out
}

# Problems that keep the decision table and the verdict from being written:
# an expected data set without a task output, an expected fit that is neither
# present nor recorded as failed (a fit file with a status other than "ok"
# counts as recorded), a task output for a data set that is not expected
# (another set, or an old id), and `stale` rows (task outputs whose recorded
# input hashes no longer match the files; from the collect step). Returns a
# data frame dataset_id, fit_type, problem (no rows when complete).
dl_completeness <- function(expected, results, stale = NULL) {
  have <- vapply(results, function(r) r$info$dataset_id, character(1))
  fits <- dl_rbind_fill(lapply(results, `[[`, "fits"))
  problems <- list()
  no_task <- setdiff(unique(expected$dataset_id), have)
  if (length(no_task)) problems[[1L]] <- data.frame(dataset_id = no_task, fit_type = NA_character_,
                                                    problem = "no task output", stringsAsFactors = FALSE)
  with_task <- expected[expected$dataset_id %in% have, , drop = FALSE]
  if (nrow(with_task)) {
    key <- paste(with_task$dataset_id, with_task$fit_type)
    ok <- if (is.null(fits)) character() else paste(fits$dataset_id, fits$method)[fits$available %in% TRUE]
    absent <- with_task[!key %in% ok, , drop = FALSE]
    if (nrow(absent)) problems[[length(problems) + 1L]] <- data.frame(absent, problem = "fit missing (neither present nor recorded as failed)",
                                                                      stringsAsFactors = FALSE)
  }
  extra <- setdiff(have, expected$dataset_id)
  if (length(extra)) problems[[length(problems) + 1L]] <- data.frame(dataset_id = extra, fit_type = NA_character_,
                                                                     problem = "task output not in the expected list", stringsAsFactors = FALSE)
  if (!is.null(stale) && nrow(stale)) problems[[length(problems) + 1L]] <- stale[c("dataset_id", "fit_type", "problem")]
  out <- dl_rbind_fill(problems)
  if (is.null(out)) out <- data.frame(dataset_id = character(), fit_type = character(), problem = character())
  out
}

# SHA-256 of a file (NA when it does not exist).
dl_file_sha256 <- function(path) {
  if (is.na(path) || !file.exists(path)) return(NA_character_)
  digest::digest(file = path, algo = "sha256")
}

# The files a data set's analysis task reads (step-1 audit S2): the data set,
# for a driver data set its control, and every expected fit of both (path NA
# and sha256 NA where the fit does not exist yet).
dl_task_inputs <- function(dataset, dataset_file, datasets_dir, fit_index) {
  rows <- list(data.frame(what = "dataset", dataset_id = dataset$dataset_id, fit_type = NA_character_,
                          path = dataset_file, stringsAsFactors = FALSE))
  fit_rows <- function(id, types) {
    do.call(rbind, lapply(types, function(t) {
      hit <- fit_index$path[fit_index$dataset_id == id & fit_index$fit_type == t]
      data.frame(what = "fit", dataset_id = id, fit_type = t, path = if (length(hit)) hit[[1L]] else NA_character_,
                 stringsAsFactors = FALSE)
    }))
  }
  rows[[2L]] <- fit_rows(dataset$dataset_id, dl_methods_for(dataset))
  if (identical(dataset$role, "driver")) {
    rows[[3L]] <- data.frame(what = "control", dataset_id = dataset$control_id, fit_type = NA_character_,
                             path = file.path(datasets_dir, paste0(dataset$control_id, ".rds")), stringsAsFactors = FALSE)
    rows[[4L]] <- fit_rows(dataset$control_id, c("karst_default", "alfak"))
  }
  out <- do.call(rbind, rows)
  out$sha256 <- vapply(out$path, dl_file_sha256, character(1), USE.NAMES = FALSE)
  rownames(out) <- NULL
  out
}

# One data set's analysis task (scripts/w13_analysis.R, task mode). Writes
# list(metrics, m5, inputs, seconds) to `out_file`. An existing output is kept
# when its recorded inputs (paths and SHA-256) equal the current ones;
# otherwise (a fit or data set changed, or a missing fit now exists) the task
# is computed again and the file replaced. Returns "skipped", "computed" or
# "recomputed".
dl_analysis_task <- function(dataset_file, datasets_dir, fit_index, out_file, set = "main", m5 = TRUE) {
  ds <- readRDS(dataset_file)
  inputs <- dl_task_inputs(ds, dataset_file, datasets_dir, fit_index)
  action <- "computed"
  if (file.exists(out_file)) {
    old <- readRDS(out_file)$inputs
    same <- !is.null(old) && identical(old[c("what", "dataset_id", "fit_type", "path", "sha256")],
                                       inputs[c("what", "dataset_id", "fit_type", "path", "sha256")])
    if (same) return("skipped")
    action <- "recomputed"
  }
  started <- proc.time()[["elapsed"]]
  fits <- dl_load_fits(ds$dataset_id, fit_index, methods = dl_methods_for(ds))
  control <- NULL
  control_fits <- NULL
  if (identical(ds$role, "driver")) {
    control <- readRDS(file.path(datasets_dir, paste0(ds$control_id, ".rds")))
    control_fits <- dl_load_fits(ds$control_id, fit_index, methods = dl_methods_for(control))
  }
  out <- list(metrics = dl_dataset_metrics(ds, fits, control, control_fits, set = set), inputs = inputs)
  out$metrics_seconds <- proc.time()[["elapsed"]] - started
  if (m5) {
    t0 <- proc.time()[["elapsed"]]
    out$m5 <- dl_forecast_task(ds, fits)
    out$m5_seconds <- proc.time()[["elapsed"]] - t0
  }
  dir.create(dirname(out_file), recursive = TRUE, showWarnings = FALSE)
  tmp <- paste0(out_file, ".tmp", Sys.getpid())
  saveRDS(out, tmp)
  if (!file.rename(tmp, out_file)) stop("could not write ", out_file, call. = FALSE)
  action
}

# Task outputs whose recorded inputs no longer match the files (or whose
# missing fit now exists): rows dataset_id, fit_type, problem.
dl_stale_tasks <- function(tasks) {
  rows <- lapply(tasks, function(t) {
    if (is.null(t$inputs)) return(data.frame(dataset_id = t$metrics$info$dataset_id, fit_type = NA_character_,
                                             problem = "task output records no input hashes", stringsAsFactors = FALSE))
    now <- vapply(t$inputs$path, dl_file_sha256, character(1), USE.NAMES = FALSE)
    changed <- !(is.na(now) & is.na(t$inputs$sha256)) & (is.na(now) | is.na(t$inputs$sha256) | now != t$inputs$sha256)
    if (!any(changed)) return(NULL)
    data.frame(dataset_id = t$metrics$info$dataset_id, fit_type = t$inputs$fit_type[changed],
               problem = paste("stale task output: input changed since the task ran:", t$inputs$what[changed],
                               t$inputs$dataset_id[changed]), stringsAsFactors = FALSE)
  })
  dl_rbind_fill(rows)
}

# rbind of one element over the per-data-set results.
dl_collect <- function(results, name) dl_rbind_fill(lapply(results, function(r) r[[name]]))

# Interval classes and c1's t0 fraction classes (G0 Q2: results by interval
# and by c1's fraction at the first time point). The bins are this package's
# choice and the tables are labelled exploratory.
dl_interval_class <- function(days) {
  as.character(cut(days, c(-Inf, 3, 14, 60, Inf), labels = c("<=3", "4-14", "15-60", ">60")))
}
dl_t0_fraction_class <- function(f) {
  as.character(cut(f, c(-Inf, 0.001, 0.01, Inf), labels = c("<0.1%", "0.1-1%", ">=1%"), right = FALSE))
}

# Write a table as TSV (and record it in the index).
dl_write <- function(x, out_dir, name, about, index) {
  path <- file.path(out_dir, paste0(name, ".tsv"))
  if (is.null(x)) x <- data.frame(note = "no rows")
  utils::write.table(x, path, sep = "\t", quote = FALSE, row.names = FALSE, na = "NA")
  rbind(index, data.frame(file = basename(path), rows = nrow(x), about = about, stringsAsFactors = FALSE))
}

# The analysis of one set of data sets (main or sens1pct, never pooled).
#   results   list of dl_dataset_metrics() outputs
#   m5        rbind of dl_forecast_task() outputs (NULL to skip)
#   out_dir   where the TSV tables go
#   set       label written into every table ("main", "sens1pct", "pilot")
# Returns the decision outputs invisibly.
dl_analyse <- function(results, m5 = NULL, out_dir, set = "main", expected, stale = NULL) {
  dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
  # Ruling S1: no decision table or verdict unless every expected fit is
  # present or recorded as failed. Otherwise an INCOMPLETE report only.
  problems <- dl_completeness(expected, results, stale)
  # Never leave tables of an earlier, different run beside this one: remove
  # every table the last index listed, the index, and the completeness files.
  old_index <- file.path(out_dir, "index.tsv")
  old <- if (file.exists(old_index)) utils::read.delim(old_index, stringsAsFactors = FALSE)$file else character()
  unlink(file.path(out_dir, c(old, "index.tsv", "decision_table.tsv", "verdict.tsv", "INCOMPLETE.md", "incomplete.tsv")))
  if (nrow(problems)) {
    utils::write.table(problems, file.path(out_dir, "incomplete.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
    tab <- table(problems$problem)
    writeLines(c(sprintf("# INCOMPLETE: no decision table and no verdict (set %s, %s)", set, format(Sys.time(), "%Y-%m-%d %H:%M %Z")), "",
                 sprintf("%d expected fits over %d data sets; %d task outputs found; %d problems:", nrow(expected),
                         length(unique(expected$dataset_id)), length(results), nrow(problems)), "",
                 sprintf("- %s: %d", names(tab), as.integer(tab)), "",
                 "Every problem is listed in incomplete.tsv (dataset_id, fit_type, problem)."),
               file.path(out_dir, "INCOMPLETE.md"))
    return(invisible(list(complete = FALSE, problems = problems)))
  }
  info <- dl_collect(results, "info")
  info$interval_class <- dl_interval_class(info$interval)
  info$t0_fraction_class_c1 <- dl_t0_fraction_class(info$fav_t0_c1)
  info$interval_le3 <- info$interval <= 3
  info$tfin_moved <- info$timepoint_label %in% "Tfin" & info$t1_day_was_moved %in% TRUE
  fits <- dl_collect(results, "fits")
  m1 <- dl_collect(results, "m1")
  m2 <- dl_collect(results, "m2")
  m4 <- dl_collect(results, "m4")
  history <- dl_collect(results, "history_pair")
  raw <- dl_collect(results, "raw_step")
  # "driver known" rows of M2 and M5 are tagged, not dropped (patch audit A2).
  tag_known <- function(x, col) {
    if (is.null(x) || !nrow(x)) return(x)
    x$note <- ifelse(x[[col]] %in% "karst_known", dl_known_note, "")
    x
  }
  m2 <- tag_known(m2, "method")
  if (!is.null(m5)) m5 <- tag_known(m5, "rates")
  index <- data.frame(file = character(), rows = integer(), about = character(), stringsAsFactors = FALSE)
  w <- function(x, name, about) index <<- dl_write(x, out_dir, name, about, index)
  key <- c("dataset_id", "landscape_id", "timing", "arm", "role", "timepoint_label", "depth_label")
  with_info <- function(x) {
    if (is.null(x)) return(NULL)
    cols <- c(key, "control_id", "visibility_c1", "interval_class", "t0_fraction_class_c1", "tfin_moved")
    merge(info[setdiff(cols, setdiff(names(x), "dataset_id"))], x, by = "dataset_id")
  }
  # Per-data-set tables.
  w(info, "datasets", "one row per data set: design, days, interval, favoured fractions and visibility per driver, moved days, exploratory classes")
  w(fits, "fits", "one row per data set x fit type: availability, status, Q1 = B failure and reason, convergence code, code 1, alfak frequent and kriging-only counts")
  w(with_info(m1), "m1", "M1 per data set x method x version (all, obs, unobs): value and number of favoured-step edges")
  w(with_info(dl_collect(results, "m1_source")), "m1_alfak_source", "alfak M1 by prediction source: both ends in alfak's table (all_table) or at least one Kriging-only end (all_kriging)")
  w(with_info(m2), "m2", "M2 per data set x method x subset (all; favoured / other within driver data sets) x stratum")
  m2p <- tag_known(dl_m2_paired(m2, info), "method")
  w(with_info(m2p), "m2_paired", "M2 driver data set minus its control (control_id), subset all, per method x stratum x metric")
  w(with_info(dl_collect(results, "m3")), "m3", "M3 per KARST fit: M1 on favoured edges with both ends in the domain and its trend and residual parts (they add up)")
  w(with_info(dl_collect(results, "m3_coefficients")), "m3_coefficients", "KARST drivers' dosage and curvature coefficients, standard errors, rank of the dosage coefficient among the 22")
  w(with_info(dl_collect(results, "m3_scales")), "m3_scales", "KARST fitted scales per fit")
  w(with_info(m4), "m4", "M4 per driver data set x method, of the driver data set and of its control (with the driver data set's drivers)")
  w(with_info(dl_collect(results, "driver_split")), "driver_split", "secondary (Q3 = B): truth decomposition of favoured-step edges per data set")
  w(with_info(dl_collect(results, "driver_part_recovery")), "driver_part_recovery", "secondary (Q3 = B): paired driver-part recovery, driver data set against its control")
  fe <- dl_collect(results, "favoured_edges")
  if (!is.null(fe)) fe <- fe[fe$dataset_id %in% info$dataset_id[info$role == "driver"], , drop = FALSE]
  w(fe, "favoured_edges", "every favoured-step edge of the driver data sets: ends, observation, truth split (dr, dr_driver, dr_background, s_dh), predicted differences")
  if (!is.null(m5)) w(with_info(m5), "m5", "M5 per data set x rate set (truth, equal, methods raw, alfak and KARST default also level-aligned to the truth's mean rate over the start sample; alfak and KARST rows are report only): W1 (and its error), angle, favoured-fraction errors, mean rate over the start sample, share of rates <= 0, engine losses, seconds")

  w(with_info(history), "history_pairs", "per driver data set: balance-prior history chosen by the KARST default and the driver-known fit, and whether they are the same (patch audit A5)")

  # Decision tables: main and the code-0 sensitivity (Q1 = B).
  main <- dl_decision(info, m1, fits, "main", code0_only = FALSE, history = history, expected = expected)
  sens <- dl_decision(info, m1, fits, "code0_sensitivity", code0_only = TRUE, history = history, expected = expected)
  decision <- rbind(main$table, sens$table)
  decision$set <- set
  w(decision, "decision_table", "section 8: 2 timings x 3 effects x 2 tests, main and code-0 sensitivity: statistics, bootstrap intervals, conditions, class, fit status and stop rule")
  w(dl_rbind_fill(list(main$landscapes, sens$landscapes)), "decision_landscapes", "each landscape's value of each primary statistic beside the pooled one")
  w(rbind(main$values, sens$values), "primary_values", "per driver data set: the statistics entering the primary tests")
  verdict <- rbind(main$verdict, sens$verdict)
  verdict$set <- set
  w(verdict, "verdict", "verdict of section 8 (main) and the same rule on code-0 fits (sensitivity, labelled)")

  # Exploratory, outside the verdict (patch audit A1): the raw-count estimate
  # of c1's favoured step, per data set beside M1_all, and per primary cell
  # with the primary cell's data-set selection.
  if (!is.null(raw)) {
    rs <- raw
    for (m in dl_methods) {
      v <- if (is.null(m1)) NULL else m1[m1$method == m & m1$version == "all", ]
      rs[[paste0("m1_all_", m)]] <- if (is.null(v)) NA_real_ else v$value[match(rs$dataset_id, v$dataset_id)]
    }
    rs$label <- "exploratory, outside the verdict"
    w(with_info(rs), "raw_step", "EXPLORATORY, outside the verdict: fit-free raw-count estimate of c1's favoured step (log growth difference per day, favoured u >= 1 vs reference u = 0; 0.5 for zero counts), the true t0-weighted difference, and M1_all of each method beside it")
    prim <- main$values
    prim <- merge(prim, rs[c("dataset_id", "raw_est", "raw_true", "raw_ratio", "zero_counts")], by = "dataset_id", all.x = TRUE)
    cells <- list()
    for (timing in c("a", "b")) for (arm in names(dl_rules$effects)) for (test in c("P-A", "P-B")) {
      part <- prim[dl_test_rows(prim, timing, arm, test), , drop = FALSE]
      if (!nrow(part)) next
      ids <- sort(unique(part$landscape_id))
      lv <- data.frame(landscape_id = ids, stringsAsFactors = FALSE)
      for (stat in c("raw_est", "raw_true", "raw_ratio", "def_all", "known_all")) {
        lv[[stat]] <- vapply(ids, function(l) dl_mean_na(part[[stat]][part$landscape_id == l]), numeric(1))
      }
      b <- dl_bootstrap(lv, c("raw_est", "raw_true", "raw_ratio", "def_all", "known_all"))
      cells[[length(cells) + 1L]] <- cbind(data.frame(timing = timing, effect = dl_rules$effects[[arm]], arm = arm, test = test,
                                                      n_datasets = nrow(part), zero_count_datasets = sum(part$zero_counts > 0, na.rm = TRUE),
                                                      stringsAsFactors = FALSE), b)
    }
    rc <- dl_rbind_fill(cells)
    if (!is.null(rc)) rc$label <- "exploratory, outside the verdict"
    w(rc, "raw_step_cells", "EXPLORATORY, outside the verdict: per primary cell (P-A / P-B data-set selection), median over landscapes with bootstrap interval of the raw-count estimate, its true value, their ratio, and M1_all of both KARST fits beside")
  }

  # Reported beside the verdict.
  dr <- info[info$role == "driver", , drop = FALSE]
  cell_by <- c("timing", "arm", "depth_label", "timepoint_label")
  summaries <- list()
  landscapes <- list()
  add <- function(x, by, what) {
    if (is.null(x) || !nrow(x)) return(invisible(NULL))
    s <- dl_summarise(x, by)
    if (is.null(s$cells)) return(invisible(NULL))
    summaries[[length(summaries) + 1L]] <<- cbind(data.frame(quantity = what, stringsAsFactors = FALSE), s$cells)
    landscapes[[length(landscapes) + 1L]] <<- cbind(data.frame(quantity = what, stringsAsFactors = FALSE), s$landscapes)
  }
  long <- function(x, value_col, extra) {
    if (is.null(x) || !nrow(x)) return(NULL)
    x <- merge(dr[c("dataset_id", "landscape_id", cell_by, "visibility_c1", "interval_class", "t0_fraction_class_c1")], x,
               by = "dataset_id")
    x$value <- x[[value_col]]
    x
  }
  if (!is.null(m1)) {
    x <- long(m1, "value")
    add(x, c(cell_by, "method", "version"), "M1, all visibility classes")
    add(x[x$visibility_c1 %in% "visible", ], c(cell_by, "method", "version"), "M1, visible c1 only")
    add(x, c("timing", "arm", "depth_label", "interval_class", "method", "version"), "M1 by interval class (exploratory)")
    add(x, c("timing", "arm", "depth_label", "t0_fraction_class_c1", "method", "version"), "M1 by c1 fraction at t0 (exploratory)")
    pair <- function(a, b) {
      pa <- m1[m1$method == a, c("dataset_id", "version", "value")]
      pb <- m1[m1$method == b, c("dataset_id", "version", "value")]
      p <- merge(pa, pb, by = c("dataset_id", "version"), suffixes = c("_a", "_b"))
      p$diff <- p$value_a - p$value_b
      p
    }
    add(long(pair("alfak", "karst_default"), "diff"), c(cell_by, "version"), "M1 paired difference alfak - KARST default")
    add(long(pair("karst_known", "karst_default"), "diff"), c(cell_by, "version"), "M1 paired difference driver known - KARST default")
    al <- long(m1[m1$method == "alfak", ], "value")
    if (!is.null(al)) {                         # none when every alfak fit of the set failed
      al <- merge(al, fits[fits$method == "alfak", c("dataset_id", "n_frequent")], by = "dataset_id")
      al$frequent_class <- ifelse(al$n_frequent <= 4, "frequent<=4", "frequent>4")
      add(al, c(cell_by, "frequent_class", "version"), "alfak M1 by number of frequent karyotypes")
    }
  }
  add(long(dl_collect(results, "m1_source"), "value"), c(cell_by, "version"), "alfak M1 by prediction source")
  if (!is.null(m2p)) {
    for (metric in c("rmse_rel_zero", "spearman", "edge_rmse_rel_zero", "edge_sign_accuracy", "coverage95", "rmse", "edge_rmse")) {
      x <- m2p[m2p$metric == metric, ]
      add(long(x, "difference"), c(cell_by, "method", "stratum"), paste0("M2 ", metric, ": driver data set - control"))
    }
  }
  if (!is.null(m2)) {
    for (metric in c("rmse_rel_zero", "spearman", "edge_rmse_rel_zero", "edge_sign_accuracy", "coverage95")) {
      x <- m2[m2$subset %in% c("favoured", "other"), c("dataset_id", "method", "subset", "stratum", metric)]
      add(long(x, metric), c(cell_by, "method", "subset", "stratum"), paste0("M2 ", metric, " within driver data sets"))
      a <- m2[m2$subset == "all" & m2$method == "alfak", c("dataset_id", "stratum", metric)]
      k <- m2[m2$subset == "all" & m2$method == "karst_default", c("dataset_id", "stratum", metric)]
      p <- merge(a, k, by = c("dataset_id", "stratum"), suffixes = c("_alfak", "_karst"))
      p$diff <- p[[paste0(metric, "_alfak")]] - p[[paste0(metric, "_karst")]]
      add(long(p, "diff"), c(cell_by, "stratum"), paste0("M2 ", metric, ": alfak - KARST default"))
    }
  }
  if (!is.null(m4)) {
    for (metric in c("edge_rmse_rel_zero", "spearman_d1")) {
      d <- m4[m4$of == "driver", c("dataset_id", "method", metric)]
      c <- m4[m4$of == "control", c("dataset_id", "method", metric)]
      p <- merge(d, c, by = c("dataset_id", "method"), suffixes = c("_d", "_c"))
      p$diff <- p[[paste0(metric, "_d")]] - p[[paste0(metric, "_c")]]
      add(long(p, "diff"), c(cell_by, "method"), paste0("M4 ", metric, ": driver data set - control"))
      for (other in c("karst_known", "alfak")) {
        q <- merge(d[d$method == other, ], d[d$method == "karst_default", ], by = "dataset_id", suffixes = c("_o", "_k"))
        q$diff <- q[[paste0(metric, "_o")]] - q[[paste0(metric, "_k")]]
        add(long(q, "diff"), cell_by, paste0("M4 ", metric, ": ", other, " - KARST default (driver data sets)"))
      }
    }
  }
  m3 <- dl_collect(results, "m3")
  if (!is.null(m3)) for (col in c("m1_domain", "m3_trend", "m3_residual")) {
    add(long(m3, col), c(cell_by, "method"), paste0("M3 ", col))
  }
  ds <- dl_collect(results, "driver_split")
  if (!is.null(ds)) for (col in c("m1_background_only", "share_dr_negative")) {
    add(long(ds, col), cell_by, paste0("secondary: ", col))
  }
  rec <- dl_collect(results, "driver_part_recovery")
  if (!is.null(rec)) {
    rec$pair <- paste(rec$method, "vs control", rec$control_method)
    add(long(rec, "value"), c(cell_by, "pair"), "secondary: paired driver-part recovery")
  }
  if (!is.null(m5)) {
    ok <- m5[m5$status %in% "ok", , drop = FALSE]
    ok$abs_fav_error_c1 <- abs(ok$fav_error_c1)
    for (metric in intersect(c("w1", "angle", "abs_fav_error_c1", "fav_error_c1", "mean_rate_start", "share_rate_le0"), names(ok))) {
      add(long(ok[c("dataset_id", "rates", metric)], metric), c(cell_by, "rates"), paste0("M5 ", metric))
      # alfak - KARST default, raw and level-aligned (ruling S10; report only)
      for (v in c("", "_aligned")) {
        a <- ok[ok$rates == paste0("alfak", v), c("dataset_id", metric)]
        k <- ok[ok$rates == paste0("karst_default", v), c("dataset_id", metric)]
        p <- merge(a, k, by = "dataset_id", suffixes = c("_alfak", "_karst"))
        p$diff <- p[[paste0(metric, "_alfak")]] - p[[paste0(metric, "_karst")]]
        add(long(p, "diff"), cell_by, paste0("M5 ", metric, ": alfak - KARST default, ",
                                             if (v == "") "raw" else "level-aligned", " (report only, outside the verdict)"))
      }
    }
  }
  if (!is.null(raw)) for (col in c("raw_est", "raw_true", "raw_ratio")) {
    add(long(raw, col), cell_by, paste0("exploratory (outside the verdict): raw-count favoured step, ", col))
  }
  tag_summary <- function(x) {
    if (is.null(x)) return(x)
    known <- (if ("method" %in% names(x)) x$method %in% "karst_known" else FALSE) |
      (if ("rates" %in% names(x)) x$rates %in% "karst_known" else FALSE)
    x$note <- ifelse(grepl("^M[25] ", x$quantity) & known, dl_known_note, "")
    x
  }
  summaries <- list(tag_summary(dl_rbind_fill(summaries)))
  landscapes <- list(tag_summary(dl_rbind_fill(landscapes)))
  w(dl_rbind_fill(summaries), "summaries", "reported beside the verdict: per cell (timing x arm x depth x time point, and the groups named) the median over landscapes of per-landscape means, with a 95% landscape-bootstrap interval")
  w(dl_rbind_fill(landscapes), "summaries_landscapes", "each landscape's value of every summary, beside the pooled one")

  # Counts beside the verdict.
  counts <- do.call(rbind, lapply(split(dr, interaction(dr[cell_by], drop = TRUE)), function(part) {
    f <- fits[fits$dataset_id %in% part$dataset_id, ]
    cnt <- function(method, what) sum(f[[what]][f$method == method], na.rm = TRUE)
    cbind(part[1L, cell_by, drop = FALSE], data.frame(
      n_datasets = nrow(part), n_landscapes = length(unique(part$landscape_id)),
      n_visible_c1 = sum(part$visibility_c1 %in% "visible"), n_tfin_moved = sum(part$tfin_moved),
      n_interval_le3 = sum(part$interval_le3),
      karst_default_failed = cnt("karst_default", "failed"), karst_default_code1 = cnt("karst_default", "code1"),
      karst_known_available = cnt("karst_known", "available"), karst_known_failed = cnt("karst_known", "failed"),
      karst_known_code1 = cnt("karst_known", "code1"),
      alfak_available = cnt("alfak", "available"), alfak_failed = cnt("alfak", "failed"),
      alfak_frequent_le4 = sum(f$n_frequent[f$method == "alfak"] <= 4, na.rm = TRUE),
      history_pairs = if (is.null(history)) 0L else sum(!is.na(history$same_history[history$dataset_id %in% part$dataset_id])),
      history_differ = if (is.null(history)) 0L else sum(history$same_history[history$dataset_id %in% part$dataset_id] %in% FALSE)))
  }))
  counts$history_differ_share <- ifelse(counts$history_pairs > 0, counts$history_differ / counts$history_pairs, NA_real_)
  w(counts, "cell_counts", "per cell: data sets, landscapes, visible, moved Tfin, intervals <= 3 days, KARST failures and code 1, alfak availability, failures and fits with <= 4 frequent karyotypes, default and driver-known fits with a different balance-prior history (pairs, differ, share)")
  ctl <- info[info$role == "control", , drop = FALSE]
  ctl_fits <- fits[fits$dataset_id %in% ctl$dataset_id, ]
  w(do.call(rbind, lapply(split(ctl_fits, ctl_fits$method), function(f) {
    data.frame(method = f$method[[1L]], n = nrow(f), available = sum(f$available), failed = sum(f$failed),
               code1 = sum(f$code1), stringsAsFactors = FALSE)
  })), "control_fit_counts", "controls: fits per method, available, failed (Q1 = B), code 1")

  # Caveats that the report states beside the verdict.
  a1 <- info[info$role == "driver" & info$arm == "A1", ]
  caveats <- data.frame(
    caveat = c("x1.1 (Q4 = A)", "sens1pct (Q2 = C)", "code-0 sensitivity (Q1 = B)", "moved Tfin", "P-B visibility",
               "exploratory bins", "class 'not recovered with drivers known' (patch audit A1)", "raw-count favoured step (A1)",
               "driver known in M2 and M5 (A2)", "balance-prior history (A5)"),
    text = c(sprintf("The x1.1 tests cover only the landscapes where a x1.1 driver sweeps: timing a %d, timing b %d landscapes with A1 data sets in this set.",
                     length(unique(a1$landscape_id[a1$timing == "a"])), length(unique(a1$landscape_id[a1$timing == "b"]))),
             "The sens1pct set is analysed separately, labelled, and never pooled with the main set; it does not enter the verdict.",
             "The decision table is repeated on code-0 KARST fits only (analysis = code0_sensitivity); it is a sensitivity analysis and does not replace the main verdict.",
             sprintf("%d Tfin data sets have a moved second time point (t1_day_moved_by > 0); they are flagged (datasets.tsv: tfin_moved).", sum(info$tfin_moved)),
             sprintf("P-B uses every sparse T50 data set (the plan sets no visibility filter on P-B); %d of them are not in the visible class.",
                     sum(info$role == "driver" & info$depth_label == "sparse" & !info$visibility_c1 %in% "visible")),
             "Interval classes (<=3, 4-14, 15-60, >60 days) and c1 t0-fraction classes (<0.1%, 0.1-1%, >=1%) are this package's bins: exploratory.",
             paste0("The plan's class 'not identifiable' is reported as '", dl_class_nr, "' with the same condition: ", dl_class_nr_note, "."),
             sprintf("raw_step.tsv and raw_step_cells.tsv are exploratory and outside the verdict: a fit-free estimate of c1's favoured step from the counts; %d data sets needed 0.5 for a zero count.",
                     if (is.null(raw)) 0L else sum(raw$zero_counts > 0, na.rm = TRUE)),
             paste0("Rows of the driver-known fit in the M2 and M5 tables and summaries are tagged '", dl_known_note, "' and are not interpreted."),
             sprintf("The default and driver-known fits chose a different balance-prior history in %d of %d driver data sets with both histories; there the difference between the two fits is not only the shrinkage (history_pairs.tsv, cell_counts.tsv).",
                     if (is.null(history)) 0L else sum(history$same_history %in% FALSE), if (is.null(history)) 0L else sum(!is.na(history$same_history)))),
    set = set, stringsAsFactors = FALSE)
  w(caveats, "caveats", "statements reported beside the verdict, with their numbers")
  utils::write.table(index, file.path(out_dir, "index.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
  invisible(list(complete = TRUE, decision = decision, verdict = verdict, info = info, fits = fits))
}
