# L3b: the frozen Fig. 2d forecast engine and observation definitions on
# new trajectory windows, with fixed or known simulated missegregation rates.
# Rscript wp5_rate/51_low_paper_forecast.R DATASET FIT_ROSTER [PILOT_ROOT]
args <- commandArgs(trailingOnly = TRUE)
stopifnot(length(args) %in% c(2L, 3L), Sys.getenv("ALFAK", "dev") == "dev")
home <- Sys.getenv("ROUND_HOME")
source(file.path(home, "lib", "methods.R"))
source(file.path(home, "lib", "sim_wasserstein.R"))
source(file.path(home, "sim", "sim_api.R"))
source(file.path(home, "wp2_realdata", "wp2_lib.R"))
wp2_source_paper()
source(file.path(wp2_paths()$rc_code, "forecast.R"))
rv_load_simulators()
started <- proc.time()[["elapsed"]]
d <- readRDS(args[[1L]])
stopifnot(d$set == "U3lowPaper", d$split == "explore", d$simulator == "abm_alfak",
          grepl("^P-w[248]_ends(-salehi)?$", d$design), ncol(d$counts) == 2L)
root <- if (length(args) == 3L) args[[3L]] else file.path(home, "scores", "wp5", "low_paper", "forecasts")
output <- file.path(root, paste0(d$dataset_id, ".rds"))
if (file.exists(output)) quit(save = "no")
fit <- utils::read.delim(args[[2L]], stringsAsFactors = FALSE)
fit <- fit[fit$dataset_id == d$dataset_id, ]
stopifnot(nrow(fit) == 4L, !anyDuplicated(fit[c("method", "beta")]), all(fit$minobs == 10L))
land <- readRDS(file.path(home, "data", "sim", "design", "landscapes", paste0(d$landscape_id, ".rds")))
meta <- data.frame(dataset_id = d$dataset_id, landscape_id = d$landscape_id, true_multiple = d$beta / 5e-5,
                   design = d$design, depth = if (endsWith(d$design, "-salehi")) "Salehi depth" else "1,000 cells")
fit_directory <- function(t) {
  file.path(t$out_root, t$set, sprintf("%s__b%s", t$method, format(t$beta, scientific = TRUE)), d$dataset_id)
}
map_for <- function(t) {
  dir <- fit_directory(t)
  run <- file.path(dir, "run.Rds")
  landscape <- file.path(dir, "minobs_10", "landscape.Rds")
  if (!all(file.exists(c(run, landscape))) || readRDS(run)$status != "ok") return(NULL)
  x <- readRDS(landscape)[c("k", "mean")]
  if (nrow(x) && all(is.finite(x$mean)) && !anyDuplicated(x$k)) x else NULL
}
settings <- bench_settings$forecast_abm
settings$horizon <- 3L
days <- utils::head(d$truth$forecast_days, settings$horizon)
end <- max(d$days)
start <- stats::setNames(d$counts[, 2L], rownames(d$counts))

# With one support point on either side, the transport plan is unique.
# Evaluating it directly also preserves matrix dimensions for singleton arms.
singleton_w1 <- function(k, observed, forecast) {
  from <- which(observed > 0)
  to <- which(forecast > 0)
  if (!length(from) || !length(to)) return(NULL)
  distance <- function(point, others) {
    sqrt(rowSums(sweep(k[others, , drop = FALSE], 2L, k[point, ], "-")^2))
  }
  if (length(from) == 1L) return(sum(forecast[to] * distance(from, to)))
  if (length(to) == 1L) return(sum(observed[from] * distance(to, from)))
  NULL
}

# Keep the frozen solver for noise splits whose supports both have several points.
paper_wasserstein <- wp2_wasserstein
wp2_wasserstein <- function(k, observed, forecast) {
  exact <- singleton_w1(k, observed / sum(observed), forecast / sum(forecast))
  if (is.null(exact)) paper_wasserstein(k, observed, forecast) else exact
}

w1 <- function(keys, a, b) {
  ap <- wp2_on(a, keys)
  bp <- wp2_on(b, keys)
  if (sum(ap) <= 0 || sum(bp) <= 0) return(NA_real_)
  k <- wp2_s2m(keys)
  delta <- ap / sum(ap) - bp / sum(bp)
  if (sum(delta[delta > 0]) <= 16 * .Machine$double.eps) return(0)
  exact <- singleton_w1(k, pmax(delta, 0), pmax(-delta, 0))
  if (is.null(exact)) rv_sim_w1(k, ap, bp) else exact
}

draw_cells <- function(counts, n, seed) {
  if (!length(counts) || sum(counts) <= 0) return(numeric())
  set.seed(seed)
  v <- stats::setNames(as.numeric(stats::rmultinom(1L, n, counts)[, 1L]), names(counts))
  v[v > 0]
}
pop <- d$truth$populations[[length(d$days)]]
salehi_depth <- endsWith(d$design, "-salehi")
if (salehi_depth) {
  stopifnot(sum(start) <= 1000L)
  extra <- draw_cells(pop, 1000L - sum(start), d$seed + 132000L)
  keys <- union(names(start), names(extra))
  start_full <- wp2_on(start, keys) + wp2_on(extra, keys)
  path <- file.path(Sys.getenv("RC_FROZEN"), "part4_rate_choice", "fig2d_truth", "salehi_cells.tsv")
  pool <- utils::read.delim(path)$cells
  set.seed(d$seed + 135000L)
  daughter_depth <- pmin(1000L, sample(pool, length(days), replace = TRUE))
} else {
  start_full <- start
  daughter_depth <- rep(1000L, length(days))
}
daughters <- lapply(seq_along(days), function(j) {
  pop <- d$truth$forecast_populations[[j]]
  full <- draw_cells(pop, 1000L, d$seed + 134000L + j)
  matched <- full
  if (length(full) && daughter_depth[j] < sum(full)) {
    set.seed(d$seed + 133000L + j)
    idx <- rep.int(seq_along(full), full)
    counts <- stats::setNames(tabulate(idx[sample.int(length(idx), daughter_depth[j])], length(full)), names(full))
    matched <- counts[counts > 0L]
  }
  list(matched = matched, full = full)
})

preds <- list()
truth_keys <- NULL
truth_predictions <- NULL
for (beta in c(5e-5, d$beta)) {
  method_order <- c("alfak_dev", "karst")
  maps <- stats::setNames(lapply(method_order, function(m) map_for(fit[fit$method == m & fit$beta == beta, ])), method_order)
  ref <- if (!is.null(maps$alfak_dev)) maps$alfak_dev else maps$karst
  if (is.null(ref) || !length(days)) next
  keys <- ref$k
  k <- wp2_s2m(keys)
  truth <- data.frame(k = keys, mean = rv_fitness(land, keys, rv_grf_style("abm_alfak")))
  # The frozen study uses alfak-dev's list, with KARST's as fallback.
  # Keep each fit's predicted step on that fit's own forecast support.
  targets <- sort(unique(c(end, days)))
  sample_x <- matrix(0, nrow = length(start), ncol = length(targets), dimnames = list(names(start), targets))
  sample_x[, 1L] <- start
  forecast <- function(map, rate) {
    keep <- !is.null(map) && sum(start[names(start) %in% map$k]) > 0
    if (!keep) return(NULL)
    f <- lapply(seq_len(settings$reps), function(rep) forecast_abm(map, sample_x, rate, rep, settings = settings))
    m <- Reduce(`+`, lapply(f, function(y) as.matrix(y[, -1L, drop = FALSE]))) / length(f)
    rownames(m) <- NULL
    m
  }
  safe_forecast <- function(map, rate, arm) {
    tryCatch(forecast(map, rate), error = function(e) {
      message(d$dataset_id, " ", arm, " ", conditionMessage(e))
      NULL
    })
  }
  if (!identical(keys, truth_keys)) {
    truth_keys <- keys
    truth_predictions <- list(truth = safe_forecast(truth, d$beta, "truth"),
                              truth_fixed = safe_forecast(truth, 5e-5, "truth_fixed"))
  }
  fitted <- c(stats::setNames(lapply(method_order, function(m) safe_forecast(maps[[m]], beta, m)), method_order),
              truth_predictions)
  parent <- wp2_on(start, keys)
  for (j in seq_along(days)) {
    drawn <- daughters[[j]]
    ds <- wp2_on(drawn$matched, keys)
    fs <- wp2_on(start_full, keys)
    fd <- wp2_on(drawn$full, keys)
    observed <- c(matched = w1(keys, parent, ds), full = w1(keys, fs, fd))
    noise <- c(matched = mean(c(wp2_halves(k, parent), wp2_halves(k, ds))),
               full = mean(c(wp2_halves(k, fs), wp2_halves(k, fd))))
    for (arm in names(fitted)) {
      forecast <- fitted[[arm]]
      value <- if (is.null(forecast)) NULL else forecast[j + 1L, ]
      score_keys <- union(keys, names(value))
      step <- if (is.null(value)) NA_real_ else w1(score_keys, parent, value)
      whole <- if (is.null(value)) NA_real_ else w1(score_keys, ds, value)
      preds[[length(preds) + 1L]] <- cbind(meta, fit_multiple = beta / 5e-5, passage_ahead = j,
                                           horizon = days[j] - end, arm = arm, predicted_step = step, w1 = whole,
                                           observed_matched = observed[["matched"]], observed_1000 = observed[["full"]],
                                           noise_matched = noise[["matched"]], noise_1000 = noise[["full"]],
                                           parent_share = sum(parent) / sum(start),
                                           daughter_share = sum(ds) / sum(drawn$matched))
    }
  }
}

# Forecast-only and fit-and-forecast W1 use the deterministic Study B engine,
# the training-defined list E, and its original second-passage target.
deterministic <- list()
if (endsWith(d$design, "-salehi") && length(days) >= 2L && length(daughters[[2L]]$full)) {
  study <- file.path(Sys.getenv("RC_HOME"), "Code", "patch", "forecast_rate", "R")
  engine <- new.env()
  for (f in c("common.R", "engine.R", "fr.R")) sys.source(file.path(study, f), envir = engine)
  E <- engine$fr_list_e(rownames(d$counts))
  eng <- engine$engine_build(E)
  ns <- asNamespace("karst")
  map_on_E <- function(t) {
    dir <- fit_directory(t)
    map <- map_for(t)
    if (is.null(map)) return(NULL)
    if (t$method == "karst") {
      model <- readRDS(file.path(dir, "karst_fit.Rds"))
      x <- stats::predict(model, E)$fitness_mean
      return(x / (2 * ns$sparse_joint_self_probability(eng$cn, t$beta) - 1))
    }
    xy <- match(E, map$k)
    out <- map$mean[xy]
    idx <- which(is.na(xy))
    if (!length(idx)) return(out)
    b <- readRDS(file.path(dir, "minobs_10", "bootstrap_res.Rds"))
    labels <- c(colnames(b$final_fitness), colnames(b$nn_fitness))
    f <- colMeans(cbind(b$final_fitness, b$nn_fitness), na.rm = TRUE)[labels]
    train <- engine$od_parse(labels)
    storage.mode(train) <- "double"
    valid <- is.finite(f)
    s <- suppressWarnings(fields::Krig(train[valid, , drop = FALSE], f[valid],
                                       cov.function = "stationary.cov", cov.args = alfakR:::krig_covariance_args(),
                                       nstep.cv = alfakR:::ALFAK_KRIG_NSTEP_CV, give.warnings = FALSE))
    chunks <- split(idx, ceiling(seq_along(idx) / 20000L))
    for (j in chunks) out[j] <- as.numeric(stats::predict(s, eng$cn[j, , drop = FALSE]))
    out
  }
  fk <- lapply(seq_len(nrow(fit)), function(i) tryCatch(map_on_E(fit[i, ]), error = function(e) {
    message(d$dataset_id, " deterministic landscape ", fit$method[i], " at ", fit$beta[i], ": ", conditionMessage(e))
    NULL
  }))
  n0 <- wp2_on(start, E)
  go <- function(rate_map, rate) {
    if (is.null(rate_map) || any(!is.finite(rate_map))) return(NA_real_)
    fc <- engine$engine_run(eng, n0, rate_map, rate, dt = .1, steps = as.integer(round((days[2L] - end) * 10)))[, 1L]
    engine$od_w1(fc, daughters[[2L]]$full, floor = 1e-5)
  }
  for (m in c("karst", "alfak_dev")) {
    i0 <- which(fit$method == m & fit$beta == 5e-5)
    i1 <- which(fit$method == m & fit$beta == d$beta)
    arms <- list(default = list(fk[[i0]], 5e-5), forecast_only = list(fk[[i0]], d$beta),
                 fit_and_forecast = list(fk[[i1]], d$beta))
    for (arm in names(arms)) {
      result <- tryCatch(do.call(go, arms[[arm]]), error = function(e) {
        message(d$dataset_id, " deterministic ", m, " ", arm, ": ", conditionMessage(e))
        NA_real_
      })
      deterministic[[length(deterministic) + 1L]] <- cbind(meta, method = m, use = arm, w1 = result)
    }
  }
}
elapsed <- proc.time()[["elapsed"]] - started
rv_save_atomic(list(rows = data.table::rbindlist(preds), deterministic = data.table::rbindlist(deterministic),
                    elapsed = elapsed, peak_mb = rv_peak_mb()), output)
cat(sprintf("L3b %s: %d rows, %.2f s, peak %.1f MB\n", d$dataset_id, length(preds), elapsed, rv_peak_mb()))
