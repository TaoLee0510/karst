# U0 bridge and U1 two-time-point forecasts. A single alfak-dev ABM
# forecaster evaluates fitted, persistence, neutral and true landscapes.
# Rscript lib/forecast_sim_task.R DATASET_FILE FIT_ROSTER [PILOT_ROOT]
args <- commandArgs(trailingOnly = TRUE)
stopifnot(length(args) %in% c(2L, 3L), Sys.getenv("ALFAK", "dev") == "dev")
home <- Sys.getenv("ROUND_HOME")
source(file.path(home, "lib", "methods.R"))
source(file.path(home, "sim", "sim_api.R"))
source(file.path(home, "lib", "sim_wasserstein.R"))
source(file.path(home, "wp2_realdata", "wp2_lib.R"))
wp2_source_paper()
stopifnot(nzchar(Sys.getenv("RVSIM_LIB")))
rv_load_simulators()
fs <- bench_settings$forecast_abm

d <- readRDS(args[[1L]])
stopifnot(d$split != "sealed", d$set %in% c("U0", "U1"), d$set != "U1" || ncol(d$counts) == 2L)
root <- if (length(args) == 3L) args[[3L]] else file.path(home, "scores", "sim", "forecasts")
path <- file.path(root, d$set, paste0(d$dataset_id, ".rds"))
if (file.exists(path)) quit(save = "no")
started <- proc.time()[["elapsed"]]
roster <- utils::read.delim(args[[2L]], stringsAsFactors = FALSE)
roster <- roster[roster$dataset_id == d$dataset_id, ]
stopifnot(nrow(roster) > 0L, !anyDuplicated(roster[c("method", "beta")]))
land <- readRDS(file.path(home, "data", "sim", "design", "landscapes", paste0(d$landscape_id, ".rds")))
style <- rv_grf_style(d$simulator)
fit_maps <- lapply(seq_len(nrow(roster)), function(i) {
  t <- roster[i, ]
  fits <- file.path(t$out_root, t$set, sprintf("%s__b%s", t$method, format(t$beta, scientific = TRUE)), d$dataset_id)
  run <- file.path(fits, "run.Rds")
  file <- file.path(fits, "minobs_10", "landscape.Rds")
  # benchmark_rc: a roster fit not run yet stops the task (it would be frozen
  # as "no landscape" in a file the next run skips); a fit that ran and failed
  # has no landscape
  if (!file.exists(run)) stop("roster fit not run yet: ", fits)
  if (!file.exists(file) || !identical(readRDS(run)$status, "ok")) return(NULL)
  out <- readRDS(file)[c("k", "mean")]
  if (!nrow(out) || any(!is.finite(out$mean)) || anyDuplicated(out$k)) return(NULL)
  out
})
names(fit_maps) <- roster$method

predict <- function(map, start, days) {
  x0 <- wp2_on(start, as.character(map$k))
  if (sum(x0) <= 0) stop("start unavailable on landscape")
  x0 <- x0 / sum(x0)
  replicates <- lapply(seq_len(fs$reps), function(i) {
    z <- suppressMessages(alfakR::predict_evo(map, d$beta, c(0, days), x0, prediction_type = "ABM",
                                               abm_pop_size = fs$abm_pop_size, abm_max_pop = fs$abm_max_pop,
                                               abm_delta_t = fs$abm_delta_t, abm_culling_survival = fs$abm_culling_survival,
                                               abm_record_interval = fs$abm_record_interval, abm_seed = i))
    t <- match(days, z$time)
    if (anyNA(t)) stop("forecast omitted a requested day")
    k <- match(map$k, names(z))
    r <- matrix(0, nrow = length(days), ncol = nrow(map), dimnames = list(NULL, map$k))
    r[, !is.na(k)] <- as.matrix(z[t, k[!is.na(k)], drop = FALSE])
    r
  })
  row <- Reduce(`+`, replicates) / length(replicates)
  norm <- rowSums(row)
  row / ifelse(norm > 0, norm, NA_real_)
}

positive <- function(x) x[x > 0]
work <- list(later = list(start = positive(d$counts[, ncol(d$counts)]), day0 = max(d$days),
                          days = d$truth$forecast_days, values = d$truth$forecast_populations))
if (ncol(d$counts) == 2L) {
  partner <- if (grepl("^P-w[48]_ends$", d$design)) sub("_ends$", "_all", d$design) else
    if (grepl("-[NC]2$", d$design)) sub("2$", "8", d$design) else NULL
  if (length(partner)) {
    companion <- sub(paste0(d$design, "[.]rds$"), paste0(partner, ".rds"), args[[1L]])
    # benchmark_rc: the companion dataset is part of the design; its absence stops the task
    if (!file.exists(companion)) stop("companion dataset missing: ", companion)
    {
      other <- readRDS(companion)
      stopifnot(isTRUE(all.equal(range(other$days), range(d$days), tolerance = 1e-10)))
      use <- other$days > min(d$days) & other$days < max(d$days)
      work$between <- list(start = positive(d$counts[, 1L]), day0 = min(d$days), days = other$days[use],
                           values = other$truth$populations[use])
    }
  }
}
support_map <- sort(unique(c(rownames(d$counts), d$nodes$karyotype, unlist(lapply(fit_maps, `[[`, "k"), use.names = FALSE))))
truth_map <- data.frame(k = support_map, mean = rv_fitness(land, support_map, style))
truth_map <- truth_map[is.finite(truth_map$mean) & rv_viable(land, truth_map$k), ]
fit_names <- names(fit_maps)
rows <- lapply(names(work), function(target) {
  w <- work[[target]]
  keep <- vapply(w$values, function(x) length(x) > 0L && sum(x) > 0, logical(1))
  if (!any(keep)) return(NULL)
  obs <- w$values[keep]
  days <- round(w$days[keep] - w$day0, 6)
  stopifnot(all(days > 0), !anyDuplicated(days))
  ks <- sort(unique(c(support_map, unlist(lapply(obs, names), use.names = FALSE))))
  cn <- wp2_s2m(ks)
  q0 <- wp2_on(w$start / sum(w$start), ks)
  x <- wp2_on(w$start, truth_map$k)
  f0 <- sum(x * truth_map$mean) / sum(x)
  maps <- c(fit_maps, list(true_landscape = truth_map,
                           neutral_spread = if (is.finite(f0) && f0 > 0) transform(truth_map, mean = f0) else NULL))
  results <- lapply(names(maps), function(method) {
    start_clock <- proc.time()[["elapsed"]]
    map <- maps[[method]]
    r <- if (is.null(map)) simpleError("no available landscape") else tryCatch(predict(map, w$start, days), error = identity)
    start_share <- if (is.null(map)) NA_real_ else sum(w$start[names(w$start) %in% map$k]) / sum(w$start)
    cat(sprintf("%s %s %s simulation %.1f s\n", d$dataset_id, target, method, proc.time()[["elapsed"]] - start_clock))
    list(name = method, fit = r, share = start_share)
  })
  metrics <- function(y, q) {
    if (is.null(q)) return(c(log_score = NA_real_, w1 = NA_real_, angle = NA_real_, overlap = NA_real_))
    y <- y / sum(y)
    w1 <- tryCatch(rv_sim_w1(cn, y, q), error = function(e) NA_real_)
    c(log_score = wp2_loglik(y, q, 0.01), w1 = w1,
      angle = wp2_angle(wp2_mean_cn(cn, y) - wp2_mean_cn(cn, q0), wp2_mean_cn(cn, q) - wp2_mean_cn(cn, q0)),
      overlap = sum(pmin(y, q)))
  }
  data.table::rbindlist(lapply(seq_along(obs), function(i) {
    actual <- wp2_on(obs[[i]], ks)
    baseline <- metrics(actual, q0)
    row <- function(name, q, message, start_share) {
      values <- metrics(actual, q)
      cbind(data.frame(target = target, days = days[i], method = name, message = message, start_share = start_share,
                       support_size = length(ks), actual_cells = sum(actual), log_gain = values[["log_score"]] - baseline[["log_score"]]),
            as.data.frame(as.list(values)))
    }
    data.table::rbindlist(c(list(row("no_change", q0, "ok", 1)), lapply(results, function(x) {
      if (inherits(x$fit, "error")) return(row(x$name, NULL, conditionMessage(x$fit), x$share))
      if (anyNA(x$fit[i, ])) return(row(x$name, NULL, "no positive population", x$share))
      row(x$name, wp2_on(x$fit[i, ], ks), "ok", x$share)
    })))
  }))
})
tab <- data.table::rbindlist(rows)
if (nrow(tab)) tab <- cbind(dataset_id = d$dataset_id, pair_id = d$pair_id, simulator = d$simulator, set = d$set, design = d$design,
                            landscape_id = d$landscape_id, tab)
elapsed <- proc.time()[["elapsed"]] - started
rv_save_atomic(list(scores = tab, fit_methods = fit_names, seconds = elapsed, peak_mb = rv_peak_mb()), path)
cat(sprintf("Simulation forecasts %s: %d scores, %.2f s, peak %.1f MB\n", d$dataset_id, nrow(tab), elapsed, rv_peak_mb()))
