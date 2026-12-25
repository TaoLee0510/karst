# Simulation, sampling and data sets of the driver-landscape study.
# Needs R/dl_landscape.R and R/dl_design.R (and the compiled simulator).
#
# Days are absolute days since the founder everywhere in this file. A run that
# starts at day `start_day` (the restart of timing (a)) records and traces on
# absolute days.

# ---- Simulator -------------------------------------------------------------

# Compile src/abm_driver.cpp once per process. The cache lives in the study.
dl_load_abm <- function(cfg = dl_config()) {
  if (exists("dl_abm_cpp", mode = "function")) return(invisible(TRUE))
  cache <- file.path(dl_study_dir(), "build", "cpp_cache")
  dir.create(cache, recursive = TRUE, showWarnings = FALSE)
  Rcpp::sourceCpp(file.path(dl_study_dir(), "src", "abm_driver.cpp"), cacheDir = cache, env = globalenv())
  invisible(TRUE)
}

# The diploid founder population: 5e4 cells of 2.2.....2.
dl_founder <- function(cfg = dl_config()) {
  stats::setNames(cfg$abm$pop_size, paste(rep(cfg$founder_cn, cfg$n_chr), collapse = "."))
}

# Platform fingerprint: what the simulator's trajectories depend on (the C++
# standard library and compiler, R, Rcpp, the operating system). It is written
# into every background, trace and data set so that a mix of platforms is
# detectable. Computed once per process.
dl_fingerprint_env <- new.env()
dl_fingerprint <- function() {
  if (is.null(dl_fingerprint_env$value)) {
    info <- Sys.info()
    dl_fingerprint_env$value <- list(
      os = paste(info[["sysname"]], info[["release"]], info[["machine"]]),
      r_platform = R.version$platform, r_version = R.version.string,
      rcpp_version = as.character(utils::packageVersion("Rcpp")),
      cpp = dl_cpp_info())            # C++ standard library and compiler
  }
  dl_fingerprint_env$value
}

# SHA-256 of a population: labels sorted (byte order), each with its count.
# Independent of the order in which the simulator lists the karyotypes.
dl_population_hash <- function(population) {
  population <- population[order(names(population), method = "radix")]
  text <- paste(names(population), format(as.numeric(population), scientific = FALSE, trim = TRUE),
                sep = ":", collapse = "\n")
  digest::digest(enc2utf8(text), algo = "sha256", serialize = FALSE)
}

# Names of days in lists of populations ("1440", "1468").
dl_day_name <- function(day) format(round(day, 6), trim = TRUE, scientific = FALSE)

# Driver list -> the arguments of dl_abm_cpp(). NULL means no driver.
dl_driver_args <- function(driver) {
  if (is.null(driver) || length(driver$chr) == 0L) {
    return(list(driver_chr = integer(), driver_dir = integer(), driver_ref = integer(),
                driver_log_effect = 0, driver_shape = 0L))
  }
  list(driver_chr = as.integer(driver$chr), driver_dir = as.integer(driver$dir),
       driver_ref = as.integer(driver$ref),
       driver_log_effect = log(driver$m),
       driver_shape = c(none = 0L, step = 1L, linear = 2L)[[driver$shape]])
}

# One simulator run from `initial` (a named count vector) that starts at
# `start_day`. It records the full population on `record_days` (absolute) and,
# when `trace_days` > 0, a daily trace for `trace_days` days from the start.
# The run lasts to the later of the last record day and the trace end. Returns
# list(populations = named count vectors per record day, trace = data frame
# with absolute days, or NULL).
dl_run <- function(initial, centroids, wavelength, driver, record_days, trace_days, seed, cfg,
                   start_day = 0) {
  abm <- cfg$abm
  record_steps <- sort(unique(as.integer(round((record_days - start_day) / abm$delta_t))))
  if (any(record_steps < 0L)) stop("A record day lies before the start of the run.", call. = FALSE)
  trace_steps <- if (trace_days > 0) as.integer(round(trace_days / abm$delta_t)) else 0L
  raw <- do.call(dl_abm_cpp, c(list(
    initial_karyotypes = matrix(as.integer(stt_parse_karyotypes(names(initial))), nrow = length(initial)),
    initial_counts = as.numeric(initial), centroids = centroids, wavelength = wavelength,
    beta = cfg$beta, delta_t = abm$delta_t, n_steps = max(c(record_steps, trace_steps, 0L)),
    record_steps = record_steps, max_population = abm$max_pop, culling_survival = abm$culling_survival,
    min_cn = abm$min_cn, max_cn = abm$max_cn, seed = seed,
    trace_every = if (trace_days > 0) as.integer(cfg$trace_every) else 0L), dl_driver_args(driver)))
  by_step <- split(seq_along(raw$step), raw$step)
  populations <- lapply(record_steps, function(step) {
    rows <- by_step[[as.character(step)]]
    if (is.null(rows)) return(stats::setNames(numeric(), character()))  # population died out
    stats::setNames(raw$count[rows], raw$karyotype[rows])
  })
  names(populations) <- dl_day_name(record_steps * abm$delta_t + start_day)
  trace <- raw$trace
  if (!is.null(trace)) trace$day <- round(trace$day, 6) + start_day
  list(populations = populations, trace = trace)
}

# ---- Background and arms ---------------------------------------------------

# Background of a landscape: the founder grows on the background landscape
# alone (no driver) to day `t0_day` with the seed key drv|<L>|founder. The
# population of that day is returned with its SHA-256 and the platform
# fingerprint, and saved in `out_dir` (when given) as list(population, sha256,
# fingerprint, landscape_id, t0_day). `t0_day` defaults to the plan's 1440;
# checks pass a short horizon.
dl_background <- function(landscape, cfg, out_dir = NULL, t0_day = cfg$t0_day_a, trace_days = 0) {
  centroids <- dl_centroids(landscape)
  run <- dl_run(dl_founder(cfg), centroids, landscape$wavelength, NULL, record_days = t0_day,
                trace_days = trace_days, seed = dl_seed(dl_key_founder(landscape$landscape_id)), cfg = cfg)
  population <- run$populations[[dl_day_name(t0_day)]]
  record <- list(population = population, sha256 = dl_population_hash(population),
                 fingerprint = dl_fingerprint(), landscape_id = landscape$landscape_id, t0_day = t0_day)
  path <- NA_character_
  if (!is.null(out_dir)) {
    dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
    path <- file.path(out_dir, sprintf("%s_background_d%s.rds", landscape$landscape_id, dl_day_text(t0_day)))
    saveRDS(record, path)
  }
  c(record, list(path = path, trace = run$trace))
}

# The run of one arm, shared by the trace run and the snapshot run so that they
# use the same seed key and the same driver. Timing (a): the restart from the
# day-1440 population (key drv|<L>|a|restart). Timing (b): the run from the
# founder with the driver on from day 0 (key drv|<L>|founder). `start` is
# list(population, day). The control A0 uses the same keys with no driver.
dl_arm_run <- function(landscape, centroids, timing, arm, drivers, start, cfg, record_days, trace_days) {
  key <- if (identical(timing, "a")) dl_key_restart(landscape$landscape_id) else
    dl_key_founder(landscape$landscape_id)
  dl_run(start$population, centroids, landscape$wavelength, dl_arm_driver(arm, drivers),
         record_days, trace_days, dl_seed(key), cfg, start_day = start$day)
}

# Trace run of an arm: a daily trace for 300 days (a) or 600 days (b) from the
# start of the run. Returns the trace (absolute days).
dl_trace_arm <- function(landscape, timing, arm, drivers, start, cfg, centroids = dl_centroids(landscape)) {
  trace_days <- if (identical(timing, "a")) cfg$trace_days_a else cfg$trace_days_b
  trace <- dl_arm_run(landscape, centroids, timing, arm, drivers, start, cfg,
                      record_days = numeric(), trace_days = trace_days)$trace
  attr(trace, "fingerprint") <- dl_fingerprint()   # subsetting a trace drops it
  trace
}

# Snapshot run of an arm: the same run (same key, hence the same trajectory),
# recording the full populations on `days` only. A day may lie past the end of
# the trace. Returns the list of populations named by day.
dl_snapshot_arm <- function(landscape, timing, arm, drivers, start, cfg, days,
                            centroids = dl_centroids(landscape)) {
  dl_arm_run(landscape, centroids, timing, arm, drivers, start, cfg,
             record_days = days, trace_days = 0)$populations
}

# ---- Sampling and data sets ------------------------------------------------

# Multinomial sample of `depth` cells. The population is put in a fixed (byte)
# order first, so that the draw does not depend on the simulator's internal
# order. Returns a named count vector with a zero for unseen karyotypes.
dl_sample <- function(population, depth, key) {
  population <- population[order(names(population), method = "radix")]
  dl_set_seed(dl_seed(key))
  stats::setNames(as.numeric(stats::rmultinom(1L, depth, population / sum(population))[, 1L]),
                  names(population))
}

# The count matrix of the benchmark format: rows are the karyotypes seen at
# either time point, columns "0" and the interval, ordered by decreasing row
# sum as stt_sample_counts() does (ties by label, so the order is fixed).
dl_count_matrix <- function(sample_t0, sample_t1, interval) {
  labels <- sort(union(names(sample_t0), names(sample_t1)), method = "radix")
  column <- function(sampled) {
    out <- stats::setNames(numeric(length(labels)), labels)
    out[names(sampled)] <- sampled
    out
  }
  counts <- cbind(column(sample_t0), column(sample_t1))
  storage.mode(counts) <- "integer"
  colnames(counts) <- c("0", as.character(interval))
  counts <- counts[rowSums(counts) > 0, , drop = FALSE]
  counts[order(rowSums(counts), decreasing = TRUE, method = "radix"), , drop = FALSE]
}

# True fraction of the cells of `population` in the favoured state of each
# driver (named c1, c2, ...).
dl_population_favoured <- function(population, driver) {
  favoured <- dl_favoured(names(population), driver)
  stats::setNames(as.numeric(crossprod(as.numeric(population), favoured)) / sum(population), colnames(favoured))
}

# Visibility class of a favoured-state fraction: below 5% "not_yet", above 95%
# "finished", otherwise "visible".
dl_visibility <- function(fraction) {
  ifelse(fraction < 0.05, "not_yet", ifelse(fraction > 0.95, "finished", "visible"))
}

# One data set in the benchmark's format plus the study's fields.
#   info        list(dataset_id, timing, arm, role, control_id, timepoint_label, depth_label)
#   days        list(t0, t1, forecast): absolute days
#   populations list(t0, t1, forecast): named count vectors of the truth
#   driver      list(chr, dir, ref, m, shape); a control stores c1-c3 with m = 1, "none"
# Sampling seeds come from the keys of dl_design.R; the arm and its control
# use the same keys but sample their own populations.
dl_make_dataset <- function(info, landscape, centroids, days, populations, driver, cfg) {
  depth <- cfg$depths[[info$depth_label]]
  id <- landscape$landscape_id
  keys <- list(
    run = if (identical(info$timing, "a")) dl_key_restart(id) else dl_key_founder(id),
    t0sample = dl_key_t0sample(id, info$timing, days$t0, info$depth_label),
    t1sample = dl_key_t1sample(id, info$timing, days$t0, days$t1, info$depth_label),
    nodes = dl_key_nodes(info$dataset_id))
  interval <- days$t1 - days$t0
  sample_t0 <- dl_sample(populations$t0, depth[["t0"]], keys$t0sample)
  sample_t1 <- dl_sample(populations$t1, depth[["t1"]], keys$t1sample)
  freq <- function(population) population / sum(population)
  truth <- list(
    # centroids and wavelength are the BACKGROUND landscape only; the driver is
    # separate. Scoring must use nodes$truth_rate (background x driver), never
    # stt_true_growth_rate(labels, truth), which would ignore the driver.
    rate_source = "nodes$truth_rate",
    centroids = centroids, wavelength = landscape$wavelength, abm_delta_t = cfg$abm$delta_t, driver = driver,
    frequency_t0 = freq(populations$t0), frequency_t1 = freq(populations$t1),
    forecast_day = days$forecast, frequency_forecast = freq(populations$forecast),
    favoured_t0 = dl_population_favoured(populations$t0, driver),
    favoured_t1 = dl_population_favoured(populations$t1, driver))
  truth$visibility_t1 <- dl_visibility(truth$favoured_t1)
  dataset <- list(
    dataset_id = info$dataset_id, landscape_id = id, wavelength_class = landscape$wavelength_class,
    timing = info$timing, arm = info$arm, role = info$role, control_id = info$control_id,
    timepoint_label = info$timepoint_label, depth_label = info$depth_label,
    depth_t0 = depth[["t0"]], depth_t1 = depth[["t1"]], t0_day = days$t0, t1_day = days$t1,
    interval = interval, beta = cfg$beta, seed_keys = keys,
    seed = dl_seed(info$dataset_id),              # for the fit's random state (the benchmark runner reads it)
    fingerprint = dl_fingerprint(),               # platform the populations were simulated on
    background_sha256 = info$background_sha256,   # SHA-256 of the population the run started from
    # Days moved by the strictly-increasing rule (driver data sets; NA for a control,
    # which is shared by arms of equal days): the unmoved day, how far it moved, a flag.
    t1_day_unmoved = info$t1_day_unmoved, t1_day_moved_by = days$t1 - info$t1_day_unmoved,
    t1_day_was_moved = days$t1 != info$t1_day_unmoved,
    counts = dl_count_matrix(sample_t0, sample_t1, interval),
    driver = driver, truth = truth)
  dataset$nodes <- dl_nodes(dataset)
  dataset
}

# Scored karyotypes of a data set (section 7): the benchmark's set, flagged
# benchmark_set = TRUE, plus the favoured-step partners of the observed
# karyotypes that the set does not hold (benchmark_set = FALSE, distance 1).
# Drivers are the data set's own (a control: c1-c3 of its timing). Adds
# favoured_partner (TRUE for both ends of a favoured-step edge from an observed
# karyotype: the observed karyotype and its partner; the edge list itself is
# dl_favoured_partners() of the observed rows) and truth_rate. `scoring` (caps and copy-number range) is
# the config's; checks pass smaller caps to exercise the appended rows.
dl_nodes <- function(dataset, scoring = dl_config()$scoring) {
  nodes <- stt_scoring_nodes(dataset$counts, scoring$min_cn, scoring$max_cn, scoring$d1_cap, scoring$d2_cap,
                             seed = dl_seed(dl_key_nodes(dataset$dataset_id)))
  shell_sizes <- attr(nodes, "shell_sizes")
  nodes$benchmark_set <- TRUE
  drv <- dataset$driver
  partners <- dl_favoured_partners(nodes$karyotype[nodes$distance == 0L], drv$chr, drv$dir, drv$ref,
                                   scoring$min_cn, scoring$max_cn)
  added <- sort(setdiff(unique(partners$to), nodes$karyotype), method = "radix")
  if (length(added)) {
    nodes <- rbind(nodes, data.frame(karyotype = added, distance = 1L, count_t0 = 0, count_t1 = 0,
                                     benchmark_set = FALSE, stringsAsFactors = FALSE))
  }
  nodes$favoured_partner <- nodes$karyotype %in% c(partners$from, partners$to)
  nodes$truth_rate <- dl_true_rate(nodes$karyotype, dataset$truth$centroids, dataset$truth$wavelength,
                                   dataset$truth$driver, dataset$truth$abm_delta_t)
  rownames(nodes) <- NULL
  attr(nodes, "shell_sizes") <- shell_sizes
  nodes
}

# Which data sets one arm gets: the main depth at the labels of the config,
# the sparse depth at T50 only. Labels without a day (T85 not reached) are left
# out.
dl_dataset_plan <- function(tp, cfg) {
  plan <- rbind(data.frame(label = cfg$main_labels, depth_label = "main", stringsAsFactors = FALSE),
                data.frame(label = cfg$sparse_labels, depth_label = "sparse", stringsAsFactors = FALSE))
  plan[!is.na(tp$days[plan$label]), , drop = FALSE]
}

# A cache of control populations, so that the control of a landscape and timing
# is simulated once for all arms (`runs` counts the simulations made).
dl_new_cache <- function() {
  cache <- new.env()
  cache$runs <- 0L
  cache
}

# Populations of the control (arm A0) on `days`, from `cache` when it holds
# them. A control depends only on the landscape, the timing and the start
# population, so these key the cache; a day it does not hold makes one new run
# over all days so far (the trajectory is the same, so earlier days are
# unchanged). Without a cache the control is simply run.
dl_control_populations <- function(landscape, timing, drivers, start, cfg, days, centroids, cache = NULL) {
  control <- dl_arms()[1L, ]
  run <- function(at) dl_snapshot_arm(landscape, timing, control, drivers, start, cfg, at, centroids)
  if (is.null(cache)) return(run(days))
  key <- paste(landscape$landscape_id, timing, start$day, cfg$beta, dl_population_hash(start$population), sep = "|")
  held <- cache[[key]]
  if (is.null(held) || !all(dl_day_name(days) %in% names(held))) {
    all_days <- sort(unique(c(days, as.numeric(names(held)))))
    cache[[key]] <- run(all_days)
    cache$runs <- cache$runs + 1L
  }
  cache[[key]][dl_day_name(days)]
}

# Guard (against a mix of platforms or of runs): the true favoured fraction of
# c1 in the arm's population on each T15/T50/T85 day must meet that
# threshold, and in timing (b) the first time point's fraction must reach 1%.
# Stops with an error otherwise. The days come from a trace of the same run.
dl_assert_thresholds <- function(pops, arm, drivers, tp, timing, cfg) {
  driver <- dl_arm_driver(arm, drivers)
  fraction <- function(day) dl_population_favoured(pops[[dl_day_name(day)]], driver)[["c1"]]
  need <- cfg$thresholds[c("T15", "T50", "T85")]
  for (label in names(need)) {
    if (is.na(tp$days[[label]])) next
    got <- fraction(tp$days[[label]])
    if (got < need[[label]]) {
      stop(sprintf("%s: favoured fraction of c1 is %.4f on %s (day %s), below %.2f: the days do not belong to this run.",
                   arm$arm, got, label, tp$days[[label]], need[[label]]), call. = FALSE)
    }
  }
  if (identical(timing, "b") && fraction(tp$first) < cfg$thresholds$first_b) {
    stop(sprintf("%s: favoured fraction of c1 is below %.2f on the first time point (day %s).", arm$arm,
                 cfg$thresholds$first_b, tp$first), call. = FALSE)
  }
  invisible(TRUE)
}

# All data sets of one arm (driver data sets) and of its control (shared by
# the arm's data sets of equal days and depth; one copy per id), from two
# snapshot runs at the days of `tp`. `tp` is the list of dl_timepoints().
# `cache` (dl_new_cache()) shares the control run between arms.
# `check_thresholds = FALSE` is for checks that use made-up days; real days
# always pass the guard of dl_assert_thresholds().
dl_arm_datasets <- function(landscape, timing, arm, drivers, start, tp, cfg,
                            centroids = dl_centroids(landscape), cache = NULL, check_thresholds = TRUE) {
  control_arm <- dl_arms()[1L, ]
  plan <- dl_dataset_plan(tp, cfg)
  days <- sort(unique(c(tp$first, tp$days[plan$label], tp$forecast[plan$label])))
  pops <- list(arm = dl_snapshot_arm(landscape, timing, arm, drivers, start, cfg, days, centroids),
               control = dl_control_populations(landscape, timing, drivers, start, cfg, days, centroids, cache))
  if (check_thresholds) dl_assert_thresholds(pops$arm, arm, drivers, tp, timing, cfg)
  start_hash <- dl_population_hash(start$population)
  raw <- if (is.null(tp$raw)) tp$days else tp$raw
  out <- list()
  for (i in seq_len(nrow(plan))) {
    label <- plan$label[[i]]
    d <- list(t0 = tp$first, t1 = tp$days[[label]], forecast = tp$forecast[[label]])
    ids <- dl_dataset_ids(landscape$landscape_id, timing, arm$arm, label, d$t0, d$t1, plan$depth_label[[i]])
    make <- function(which, arm_row, dataset_id, role, control_id, tp_label, unmoved) {
      p <- pops[[which]]
      dl_make_dataset(list(dataset_id = dataset_id, timing = timing, arm = arm_row$arm, role = role,
                           control_id = control_id, timepoint_label = tp_label, depth_label = plan$depth_label[[i]],
                           background_sha256 = start_hash, t1_day_unmoved = unmoved),
                      landscape, centroids, d,
                      list(t0 = p[[dl_day_name(d$t0)]], t1 = p[[dl_day_name(d$t1)]],
                           forecast = p[[dl_day_name(d$forecast)]]),
                      dl_arm_driver(arm_row, drivers), cfg)
    }
    out[[ids$dataset_id]] <- make("arm", arm, ids$dataset_id, "driver", ids$control_id, label, raw[[label]])
    if (is.null(out[[ids$control_id]])) {
      out[[ids$control_id]] <- make("control", control_arm, ids$control_id, "control", NA_character_,
                                    NA_character_, NA_real_)   # shared by arms: no moved-day record
    }
  }
  out
}
