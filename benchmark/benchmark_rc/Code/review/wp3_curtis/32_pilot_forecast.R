# Fit-source transfers: each D2C2 landscape predicts both other sisters;
# D1C3 is the other-donor control predicting those same three targets.
# Rscript wp3_curtis/32_pilot_forecast.R CULTURE VERSION METHOD MINOBS [PILOT_SCORE_ROOT]
args <- commandArgs(trailingOnly = TRUE)
stopifnot(length(args) %in% c(4L, 5L), Sys.getenv("ALFAK", "dev") == "dev")
home <- Sys.getenv("ROUND_HOME")
source(file.path(home, "wp3_curtis", "pilot_lib.R"))
source(file.path(home, "wp2_realdata", "wp2_lib.R"))
source(file.path(home, "lib", "methods.R"))
wp2_source_paper()
culture <- args[[1L]]; version <- args[[2L]]; method <- args[[3L]]; minobs <- as.integer(args[[4L]])
scores <- if (length(args) == 5L) args[[5L]] else file.path(home, "scores", "wp3", "pilot", "forecasts")
out <- file.path(scores, sprintf("%s__%s__%s__m%d.rds", culture, version, method, minobs))
if (file.exists(out)) quit(save = "no")
started <- proc.time()[["elapsed"]]
fs <- bench_settings$forecast_salehi
load_landscape <- function(train, m) {
  dir <- curtis_fit_dir(train, version, m, minobs)
  record <- file.path(dir, "run.Rds")
  file <- file.path(dir, paste0("minobs_", minobs), "landscape.Rds")
  if (!file.exists(record) || !file.exists(file) || !identical(readRDS(record)$status, "ok")) return(NULL)
  ls <- readRDS(file)[c("k", "mean")]
  if (!nrow(ls) || any(!is.finite(ls$mean)) || anyDuplicated(ls$k)) return(NULL)
  ls
}
landscapes <- stats::setNames(lapply(curtis_cultures, function(train) {
  stats::setNames(lapply(curtis_methods, function(m) load_landscape(train, m)), curtis_methods)
}), curtis_cultures)
ls <- landscapes[[culture]][[method]]
get_forecast <- function(map, start, end, pop) {
  m <- lapply(seq_len(fs$reps), function(rep) {
    y <- suppressMessages(alfakR::predict_evo(map, curtis_beta, c(0, end), start, prediction_type = "ABM",
                                               abm_pop_size = pop$n0, abm_max_pop = pop$nb, abm_delta_t = fs$abm_delta_t,
                                               abm_culling_survival = fs$abm_culling_survival,
                                               abm_record_interval = fs$abm_record_interval, abm_seed = rep))
    j <- match(end, y$time)
    if (is.na(j)) stop("forecaster omitted the target day")
    match_col <- match(map$k, names(y))
    v <- numeric(length(match_col))
    valid <- !is.na(match_col)
    v[valid] <- as.numeric(y[j, match_col[valid], drop = FALSE])
    v[is.na(v)] <- 0
    stats::setNames(v, map$k)
  })
  v <- Reduce(`+`, m) / length(m)
  if (!is.finite(sum(v)) || sum(v) <= 0) stop("forecast has no positive population at the target day")
  v / sum(v)
}
targets <- setdiff(curtis_cultures[startsWith(curtis_cultures, "D2C2")], culture)
rows <- lapply(targets, function(target) {
  x <- curtis_read(target, version)
  source_keys <- lapply(landscapes[setdiff(curtis_cultures, target)], function(maps) lapply(maps, `[[`, "k"))
  support <- sort(unique(c(rownames(x), unlist(source_keys, use.names = FALSE))))
  mat <- wp2_s2m(support)
  parent <- wp2_on(stats::setNames(x[, 1L], rownames(x)), support)
  observed <- wp2_on(stats::setNames(x[, 2L], rownames(x)), support)
  no_change <- parent / sum(parent)
  horizon <- diff(as.numeric(colnames(x)))
  pop <- curtis_population(target)
  scores <- function(arm, q, status) {
    good <- !is.null(q)
    angle <- if (good) wp2_angle(wp2_mean_cn(mat, observed) - wp2_mean_cn(mat, parent),
                                wp2_mean_cn(mat, q) - wp2_mean_cn(mat, parent)) else NA_real_
    data.frame(source = culture, target = target, version = version, method = method, minobs = minobs, horizon = horizon,
               transfer = if (culture == "D1C3") "other donor" else "sister", arm = arm, status = status,
               log_score = if (good) wp2_loglik(observed, q, 0.01) else NA_real_,
               w1 = if (good) wp2_wasserstein(mat, observed, q) else NA_real_, angle = angle,
               observed_cells = sum(observed), support_size = length(support))
  }
  persistence <- scores("no change", no_change, "ok")
  if (is.null(ls)) {
    return(cbind(rbind(persistence, scores("fitted", NULL, "fit unavailable"), scores("neutral spread", NULL, "fit unavailable")),
                 start_share = NA_real_, neutral_fitness = NA_real_))
  }
  start <- wp2_on(parent, ls$k)
  start_share <- sum(start) / sum(parent)
  if (start_share <= 0) {
    return(cbind(rbind(persistence, scores("fitted", NULL, "no start cells on landscape"),
                      scores("neutral spread", NULL, "no start cells on landscape")), start_share = 0, neutral_fitness = NA_real_))
  }
  start <- start / sum(start)
  neutral <- sum(start * ls$mean)
  predict <- function(map, arm) {
    q <- tryCatch(get_forecast(map, start, horizon, pop), error = identity)
    if (inherits(q, "error")) return(scores(arm, NULL, conditionMessage(q)))
    scores(arm, wp2_on(q, support), "ok")
  }
  a <- predict(ls, "fitted")
  b <- if (neutral > 0) predict(transform(ls, mean = neutral), "neutral spread") else
    scores("neutral spread", NULL, "nonpositive neutral fitness")
  cbind(rbind(persistence, a, b), start_share = start_share, neutral_fitness = neutral)
})
result <- list(rows = do.call(rbind, rows), seconds = proc.time()[["elapsed"]] - started, peak_mb = rv_peak_mb())
rv_save_atomic(result, out)
cat(sprintf("Curtis transfer %s %s %s m%d: %d of %d fitted forecasts, %.2f s, peak %.1f MB\n", culture, version, method, minobs,
            sum(result$rows$arm == "fitted" & result$rows$status == "ok"), length(targets), result$seconds, result$peak_mb))
