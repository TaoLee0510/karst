# Use the same fitted support for the observed and true training targets.
# Compare simulated held-out forecasts at the same target and horizon.
# Use `u0_between` to report the complete U0 intermediate targets from
# their phase collector while the other forecast phases are still running.
# Use `retrospective_only` when the training scores are ready before forecasts.
suppressPackageStartupMessages({ library(data.table); library(ggplot2) })
args <- commandArgs(trailingOnly = TRUE)
stopifnot(length(args) == 0L || (length(args) == 1L && args %in% c("u0_between", "retrospective_only")))
between_only <- identical(args, "u0_between")
home <- Sys.getenv("ROUND_HOME")
tables <- file.path(home, "tables", "wp4")
figures <- file.path(home, "figures", "wp4")
dir.create(tables, recursive = TRUE, showWarnings = FALSE)
dir.create(figures, recursive = TRUE, showWarnings = FALSE)
simulators <- c(abm_alfak = "alfak's ABM simulator", abm_karst = "KARST's ABM simulator")
methods <- c(karst = "KARST", alfak_dev = "alfak-dev", alfak_main = "alfak-main")
palette <- c(KARST = "#257de0", `alfak-dev` = "#ca542c", `alfak-main` = "#008b74")
style <- theme_minimal(base_size = 11) +
  theme(legend.position = "top", panel.grid.minor = element_blank())
mean_finite <- function(x) if (any(is.finite(x))) mean(x[is.finite(x)]) else NA_real_
bootstrap <- function(x) {
  x <- x[is.finite(x)]
  if (length(x) < 2L) return(c(NA_real_, NA_real_))
  draws <- replicate(2000L, mean(x[sample.int(length(x), replace = TRUE)]))
  stats::quantile(draws, c(.025, .975), names = FALSE)
}
read_scores <- function(folder, name, sets) {
  files <- file.path(home, "scores", "sim", folder, paste0(name, "_", outer(names(simulators), sets, paste, sep = "_"), ".tsv"))
  if (!all(file.exists(files))) stop("missing score tables: ", paste(basename(files[!file.exists(files)]), collapse = ", "))
  rbindlist(lapply(files, fread), fill = TRUE)
}
design_group <- function(set, design) {
  fifelse(set == "U0", fifelse(startsWith(design, "P-"), "U0 early passage", "U0 late pair"),
          fifelse(set == "U1", sub("^D-s[0-9]+-", "", design), "U2 explore"))
}
save <- function(p, name, w, h) {
  ggsave(file.path(figures, paste0(name, ".pdf")), p, width = w, height = h)
  ggsave(file.path(figures, paste0(name, ".png")), p, width = w, height = h, dpi = 150, bg = "white")
}
write <- function(x, name) fwrite(x, file.path(tables, paste0(name, ".tsv")), sep = "\t", na = "NA")
label <- function(x) {
  x[, `:=`(method = unname(methods[method]), simulator = unname(simulators[simulator]))]
  x
}
set.seed(20261201L)

if (!between_only) {
  r <- read_scores("landscapes", "retrospective", c("U0", "U1", "U2"))
  r <- r[support == "common" & method %in% names(methods)]
  rk <- c("simulator", "set", "design", "landscape_id", "dataset_id", "fit_beta", "method", "time_point")
  stopifnot(!anyDuplicated(r[, c(rk, "target"), with = FALSE]))
  rt <- dcast(r, simulator + set + design + landscape_id + dataset_id + fit_beta + method + time_point ~ target,
              value.var = c("tvd", "cells_scored", "cells_all"))
  rt[, `:=`(design_group = design_group(set, design),
            gap = tvd_population - tvd_observed,
            observed_share = cells_scored_observed / cells_all_observed,
            population_share = cells_scored_population / cells_all_population)]
  rt[!is.finite(gap), `:=`(tvd_observed = NA_real_, tvd_population = NA_real_)]
  rl <- rt[, .(datasets = uniqueN(dataset_id), paired_time_points = sum(is.finite(gap)),
               observed_tvd = mean_finite(tvd_observed), population_tvd = mean_finite(tvd_population),
               observed_share = mean_finite(observed_share), population_share = mean_finite(population_share),
               gap = mean_finite(gap)), by = .(simulator, set, design_group, landscape_id, method)]
  rs <- rl[, {
    ci <- bootstrap(gap)
    .(datasets = sum(datasets), paired_time_points = sum(paired_time_points),
      landscapes = sum(is.finite(gap)), observed_tvd = mean_finite(observed_tvd),
      population_tvd = mean_finite(population_tvd), observed_share = mean_finite(observed_share),
      population_share = mean_finite(population_share), population_minus_observed_tvd = mean_finite(gap),
      low = ci[1L], high = ci[2L])
  }, by = .(simulator, set, design_group, method)]
  write(rs, "simulation_retrospective_summary")
  retro <- label(rs[set == "U0" & is.finite(population_minus_observed_tvd)])
  stopifnot(nrow(retro) > 0L)
  p <- ggplot(retro, aes(design_group, population_minus_observed_tvd, colour = method, shape = method)) +
    geom_hline(yintercept = 0, colour = "grey55") +
    geom_errorbar(aes(ymin = low, ymax = high), width = .10, position = position_dodge(.45)) +
    geom_point(size = 2.4, position = position_dodge(.45)) +
    facet_wrap(~simulator) + scale_colour_manual(values = palette) +
    labs(x = NULL, y = "TVD to population minus\nTVD to observed counts", colour = NULL, shape = NULL) + style
  save(p, "simulation_retrospective", 11, 4.5)
  if (identical(args, "retrospective_only")) quit(save = "no")
}

if (between_only) {
  f <- read_scores("forecasts_u0_between", "forecasts", "U0")[target == "between"]
  stopifnot(nrow(f) > 0L, setequal(f$simulator, names(simulators)))
} else {
  f <- read_scores("forecasts", "forecasts", c("U0", "U1"))
}
forecast_output <- if (between_only) "simulation_u0_between" else "simulation_forecast"
baselines <- c("no_change", "neutral_spread", "true_landscape")
f <- f[method %in% c(names(methods), baselines)]
f[, design_group := design_group(set, design)]
fk <- c("simulator", "set", "design_group", "landscape_id", "dataset_id", "target", "days")
stopifnot(!anyDuplicated(f[, c(fk, "method"), with = FALSE]))
write(f[, .(rows = .N, ok = .N * as.integer(isTRUE(.BY$message == "ok")),
            scored_w1 = sum(is.finite(w1)), landscapes = uniqueN(landscape_id)),
        by = .(simulator, set, design_group, target, days, method, message)], paste0(forecast_output, "_availability"))
metrics <- c(log_score = 1, w1 = -1, angle = -1, overlap = 1)
m <- melt(f, id.vars = c(fk, "method"), measure.vars = names(metrics), variable.name = "metric")
wide <- dcast(m, simulator + set + design_group + landscape_id + dataset_id + target + days + metric ~ method,
              value.var = "value")
stopifnot(all(c(names(methods), baselines) %in% names(wide)))
wide[, complete := Reduce(`&`, lapply(.SD, is.finite)), .SDcols = names(methods)]
paired <- rbindlist(lapply(baselines, function(baseline) rbindlist(lapply(names(methods), function(method) {
  available <- is.finite(wide[[baseline]])
  y <- copy(wide[available])
  y[, `:=`(baseline = baseline, method = method,
            gain = unname(metrics[as.character(metric)]) * (get(method) - get(baseline)),
            gain_filled = unname(metrics[as.character(metric)]) *
              (fifelse(is.finite(get(method)), get(method), no_change) - get(baseline)))]
  y[, c(fk, "metric", "baseline", "method", "complete", "gain", "gain_filled"), with = FALSE]
}))))
eligible <- rbind(paired[complete == TRUE, .(simulator, set, design_group, landscape_id, dataset_id, target,
                                            days, metric, baseline, method, rule = "complete three", gain)],
                  paired[, .(simulator, set, design_group, landscape_id, dataset_id, target,
                             days, metric, baseline, method, rule = "no change for missing", gain = gain_filled)])
forecast_groups <- c("simulator", "set", "design_group", "target", "days", "metric", "baseline", "method", "rule")
summarise_forecasts <- function(records, groups) {
  landscape_groups <- append(groups, "landscape_id", after = 3L)
  by_landscape <- records[, .(target_count = .N, paired_count = sum(is.finite(gain)),
                                gain = mean_finite(gain), wins = mean_finite((gain > 0) + 0.5 * (gain == 0))),
                            by = landscape_groups]
  by_landscape[, {
    ci <- bootstrap(gain)
    .(target_count = sum(target_count), paired_count = sum(paired_count), landscapes = sum(is.finite(gain)),
      improvement = mean_finite(gain), low = ci[1L], high = ci[2L], win_share = mean_finite(wins))
  }, by = groups]
}
fs <- summarise_forecasts(eligible, forecast_groups)
write(fs, paste0(forecast_output, "_summary"))
if (between_only) {
  # Pool matched targets within each landscape before giving landscapes equal weight.
  write(summarise_forecasts(eligible, setdiff(forecast_groups, "days")), paste0(forecast_output, "_pooled"))
  quit(save = "no")
}

windows <- fread(file.path(tables, "sim_windows.tsv"))[
  set == "U1", .(dataset_id, first_day, turnover_per_30d)]
stopifnot(!anyDuplicated(windows$dataset_id))
u <- eligible[set == "U1" & target == "later" & baseline == "no_change" & rule == "complete three"]
stopifnot(all(u$dataset_id %in% windows$dataset_id))
u <- windows[u, on = "dataset_id"]
u[, turnover := cut(turnover_per_30d, c(-Inf, .05, .2, Inf),
                   labels = c("≤0.05", "0.05–0.2", ">0.2"))]
window_vars <- c("simulator", "design_group", "days", "metric", "method")
by_window <- function(axis) {
  vars <- c(window_vars, axis)
  z <- u[, .(gain = mean_finite(gain), targets = sum(is.finite(gain))),
         by = c(vars, "landscape_id")]
  setnames(z, axis, "stratum")
  z[, stratum := as.character(stratum)]
  z <- z[, {
    ci <- bootstrap(gain)
    .(landscapes = sum(is.finite(gain)), targets = sum(targets),
      improvement = mean_finite(gain), low = ci[1L], high = ci[2L])
  }, by = c(window_vars, "stratum")]
  z[, dimension := axis]
  z
}
write(rbind(by_window("first_day"), by_window("turnover")), "simulation_forecast_u1_dynamics")

exact <- fs[design_group != "U0 early passage" & metric == "w1" & baseline == "no_change" &
              rule == "complete three" & is.finite(improvement)]
early <- eligible[design_group == "U0 early passage" & metric == "w1" & baseline == "no_change" &
                    rule == "complete three"]
early[, days := 15 * (floor(days / 15) + .5)]
bins <- summarise_forecasts(early, forecast_groups)[is.finite(improvement)]
exact[, horizon := "Exact day"]
bins[, horizon := "15-day display bin midpoint"]
forecast <- rbind(exact, bins)
stopifnot(nrow(forecast) > 0L)
write(forecast, paste0(forecast_output, "_plot_data"))
forecast <- label(forecast)
forecast[, target := fifelse(target == "between", "T3 · Left-out time points", "Later time points")]
p <- ggplot(forecast, aes(days, improvement, colour = method, shape = method, group = method)) +
  geom_hline(yintercept = 0, colour = "grey55") + geom_line() +
  geom_errorbar(aes(ymin = low, ymax = high), width = 0) + geom_point(size = 1.6) +
  facet_grid(simulator + target ~ design_group, scales = "free_x", space = "free_x") +
  scale_x_continuous(breaks = scales::breaks_pretty(n = 3)) + scale_colour_manual(values = palette) +
  labs(x = "Days from forecast start", y = "W1 reduction versus no change", colour = NULL, shape = NULL,
       caption = "U0 early-passage targets are pooled in 15-day bins and plotted at the bin midpoints.") +
  style + theme(plot.caption = element_text(hjust = 0))
save(p, "simulation_forecast", 13, 9)
