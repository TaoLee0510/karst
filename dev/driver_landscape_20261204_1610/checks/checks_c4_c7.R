# Checks C4-C7: pairing of arms and controls, snapshot against trace runs,
# repeatability, and timing (b) with m = 1. All runs are short.

# A time-point list in the format of dl_timepoints(), with days given by hand
# (the short runs of the checks do not reach a sweep). `first` is the first
# time point; `offsets` are the days after it of T15, T50, T85 and Tfin.
fake_timepoints <- function(first, offsets) {
  days <- first + stats::setNames(offsets, c("T15", "T50", "T85", "Tfin"))
  list(no_sweep = FALSE, t85_missing = FALSE, first = first, days = days, raw = days, moved = days * 0,
       forecast = first + 2 * (days - first))
}

# The t0 sample of a data set: nonzero entries of the column "0".
t0_sample_of <- function(dataset) {
  column <- dataset$counts[, "0"]
  sorted_vector(column[column > 0])
}

# Drivers (c1-c3) of a landscape for timing (b): the draw, with reference 2.
drivers_timing_b <- function(landscape_id) dl_drivers(landscape_id, "b")

# ---- C4 --------------------------------------------------------------------

# Timing (a), short version: the background runs to day 100 instead of 1440,
# the arms restart from it for 40 days. Every arm and the control must start
# from the identical population and get the identical t0 sample at each depth.
c4_timing_a <- function() {
  cfg_s <- cfg; cfg_s$t0_day_a <- 100; cfg_s$trace_days_a <- 20
  landscape <- dl_landscape_row("drv_L01")
  centroids <- dl_centroids(landscape)
  background <- dl_background(landscape, cfg_s, file.path(out_dir, "tmp"), t0_day = 100)
  drivers <- dl_drivers(landscape$landscape_id, "a", background$population, cfg_s)
  start <- list(population = background$population, day = 100)
  tp <- fake_timepoints(100, c(5, 10, 15, 20))
  arms <- dl_arms()[c(1, 2, 4, 5, 7), ]            # A0, A1, A3, A4, A6
  starts <- list(); datasets <- list(); trace_start <- list()
  for (i in seq_len(nrow(arms))) {
    arm <- arms[i, ]
    snap <- dl_snapshot_arm(landscape, "a", arm, drivers, start, cfg_s, days = 100, centroids)
    starts[[arm$arm]] <- sorted_vector(snap[["100"]])
    trace <- dl_trace_arm(landscape, "a", arm, drivers, start, cfg_s, centroids)
    note_trace(trace, paste("C4", arm$arm)); trace_start[[arm$arm]] <- trace[1L, c("day", "cells", "n_karyotypes")]
    if (arm$arm != "A0") datasets <- c(datasets, dl_arm_datasets(landscape, "a", arm, drivers, start, tp, cfg_s, centroids, check_thresholds = FALSE))
  }
  reference <- sorted_vector(background$population)
  same_start <- vapply(starts, function(s) identical(s, reference), logical(1))
  same_trace_row <- vapply(trace_start, function(r) identical(r, trace_start[[1L]]), logical(1))
  datasets <- datasets[!duplicated(names(datasets))]
  depth_ok <- vapply(c("main", "sparse"), function(depth) {
    expected <- sorted_vector(dl_sample(reference, cfg$depths[[depth]][["t0"]], dl_key_t0sample(landscape$landscape_id, "a", 100, depth)))
    expected <- expected[expected > 0]
    storage.mode(expected) <- "integer"      # counts of a data set are integers
    members <- Filter(function(d) d$depth_label == depth, datasets)
    all(vapply(members, function(d) identical(t0_sample_of(d), expected), logical(1)))
  }, logical(1))
  n_per_depth <- table(vapply(datasets, function(d) d$depth_label, character(1)))
  check_result(all(same_start) && all(same_trace_row) && all(depth_ok),
    sprintf("short version: first time point at day 100 (not 1440); restart of 40 days; arms %s", paste(arms$arm, collapse = " ")),
    sprintf("population at the first time point identical to the background's for every arm and the control: %s", paste(names(same_start), same_start, sep = "=", collapse = " ")),
    sprintf("trace row at the first time point (day, cells, karyotypes) identical across arms: %s", all(same_trace_row)),
    sprintf("t0 sample identical to dl_sample() of the background in all %d data sets (arms and controls): main %s, sparse %s",
            length(datasets), depth_ok[["main"]], depth_ok[["sparse"]]),
    sprintf("data sets compared per depth: %s", paste(names(n_per_depth), n_per_depth, sep = " = ", collapse = ", ")),
    sprintf("drivers of the landscape in timing (a): chr %s dir %s ref %s", paste(drivers$chr, collapse = ","),
            paste(drivers$dir, collapse = ","), paste(drivers$ref, collapse = ",")))
}

# ---- C6 --------------------------------------------------------------------

# Cells and favoured fractions of a snapshot population, as the trace computes
# them.
snapshot_summary <- function(population, driver) {
  fav <- dl_population_favoured(population, driver)
  c(cells = sum(population), fav_1 = fav[["c1"]], fav_2 = fav[["c2"]], fav_3 = fav[["c3"]])
}

# Timing (b), arm A5 (step x1.3, three drivers), landscape drv_L07. A snapshot
# run must reproduce the trace run: at each snapshot day cells and fav_1-3
# computed from the population equal the trace's values exactly. A trace must
# not change the trajectory, a snapshot past the trace end must agree with a
# longer trace, and the same data set made twice must be identical().
c6_snapshot <- function() {
  cfg_s <- cfg; cfg_s$trace_days_b <- 40
  cfg_long <- cfg; cfg_long$trace_days_b <- 50
  landscape <- dl_landscape_row("drv_L07")
  centroids <- dl_centroids(landscape)
  drivers <- drivers_timing_b(landscape$landscape_id)
  arm <- dl_arms()[6L, ]
  driver <- dl_arm_driver(arm, drivers)
  start <- list(population = dl_founder(cfg), day = 0)
  trace <- dl_trace_arm(landscape, "b", arm, drivers, start, cfg_s, centroids)
  trace_long <- dl_trace_arm(landscape, "b", arm, drivers, start, cfg_long, centroids)
  note_trace(trace, "C6 trace 40 d"); note_trace(trace_long, "C6 trace 50 d")
  days <- c(0, 10, 20, 30, 40, 50)
  pops <- dl_snapshot_arm(landscape, "b", arm, drivers, start, cfg_s, days, centroids)
  compare <- function(day, source) {
    row <- source[source$day == day, ]
    identical(unname(snapshot_summary(pops[[dl_day_name(day)]], driver)),
              unname(c(row$cells, row$fav_1, row$fav_2, row$fav_3)))
  }
  within_trace <- vapply(days[days <= 40], compare, logical(1), source = trace)
  past_trace <- compare(50, trace_long)
  no_names <- function(d) { rownames(d) <- NULL; attr(d, "fingerprint") <- NULL; d }
  prefix_same <- identical(no_names(trace), no_names(trace_long[trace_long$day <= 40, ]))
  # A traced run and an untraced run follow one trajectory.
  traced <- dl_run(start$population, centroids, landscape$wavelength, driver, 40, 40, dl_seed(dl_key_founder(landscape$landscape_id)), cfg)
  untraced <- dl_run(start$population, centroids, landscape$wavelength, driver, 40, 0, dl_seed(dl_key_founder(landscape$landscape_id)), cfg)
  trace_inert <- identical(sorted_vector(traced$populations[["40"]]), sorted_vector(untraced$populations[["40"]])) &&
    identical(sorted_vector(untraced$populations[["40"]]), sorted_vector(pops[["40"]]))
  # The same data set twice.
  tp <- fake_timepoints(20, c(5, 10, 15, 20))
  start20 <- start
  first <- dl_arm_datasets(landscape, "b", arm, drivers, start20, tp, cfg_s, centroids, check_thresholds = FALSE)
  second <- dl_arm_datasets(landscape, "b", arm, drivers, start20, tp, cfg_s, centroids, check_thresholds = FALSE)
  repeatable <- identical(first, second)
  check_result(all(within_trace) && past_trace && prefix_same && trace_inert && repeatable,
    "landscape drv_L07, timing (b), arm A5, snapshot days 0, 10, ..., 50; trace 40 days (and a 50-day trace for the day past the first trace)",
    sprintf("cells and fav_1-3 of the snapshot equal the trace at days 0-40: %s (%d days)", all(within_trace), length(within_trace)),
    sprintf("day 50 (past the 40-day trace end) equals the 50-day trace: %s", past_trace),
    sprintf("the 40-day trace is the prefix of the 50-day trace: %s", prefix_same),
    sprintf("traced and untraced runs give the identical population at day 40 (the trace draws no random number): %s", trace_inert),
    sprintf("the same data sets made twice are identical(): %s (%d data sets, e.g. %s)", repeatable, length(first), names(first)[1L]))
}

# ---- C7 --------------------------------------------------------------------

# Timing (b), landscape drv_L13: an arm with shape "step" and m = 1 gives the
# control's populations at every day (and the identical trace), and the
# identical counts and t0 sample in its data sets. First time point at day 20
# (short version; the plan places it where fav_1 reaches 1%).
c7_timing_b <- function() {
  cfg_s <- cfg; cfg_s$trace_days_b <- 40
  landscape <- dl_landscape_row("drv_L13")
  centroids <- dl_centroids(landscape)
  drivers <- drivers_timing_b(landscape$landscape_id)
  arm <- data.frame(arm = "A9", shape = "step", n_drivers = 3L, m = 1, stringsAsFactors = FALSE)
  control <- dl_arms()[1L, ]
  start <- list(population = dl_founder(cfg), day = 0)
  trace_arm <- dl_trace_arm(landscape, "b", arm, drivers, start, cfg_s, centroids)
  trace_control <- dl_trace_arm(landscape, "b", control, drivers, start, cfg_s, centroids)
  note_trace(trace_arm, "C7 arm"); note_trace(trace_control, "C7 control")
  days <- seq(0, 40, by = 5)
  pops_arm <- dl_snapshot_arm(landscape, "b", arm, drivers, start, cfg_s, days, centroids)
  pops_control <- dl_snapshot_arm(landscape, "b", control, drivers, start, cfg_s, days, centroids)
  same_pops <- vapply(names(pops_arm), function(d) identical(sorted_vector(pops_arm[[d]]), sorted_vector(pops_control[[d]])), logical(1))
  tp <- fake_timepoints(20, c(5, 10, 15, 20))
  sets <- dl_arm_datasets(landscape, "b", arm, drivers, start, tp, cfg_s, centroids, check_thresholds = FALSE)
  driver_sets <- Filter(function(d) d$role == "driver", sets)
  pairs <- vapply(driver_sets, function(d) {
    partner <- sets[[d$control_id]]
    c(counts = identical(d$counts, partner$counts), t0 = identical(t0_sample_of(d), t0_sample_of(partner)),
      observed_nodes = identical(d$nodes[d$nodes$distance == 0L, ], partner$nodes[partner$nodes$distance == 0L, ]),
      freq_t1 = identical(d$truth$frequency_t1, partner$truth$frequency_t1))
  }, logical(4))
  check_result(all(same_pops) && identical(trace_arm, trace_control) && all(pairs),
    "landscape drv_L13, timing (b), arm = step x1 with three drivers; first time point at day 20 (short version)",
    sprintf("populations identical at %d days (0-40 every 5): %s", length(days), all(same_pops)),
    sprintf("daily traces identical (all columns, including fav_1-3 and mean_fitness): %s", identical(trace_arm, trace_control)),
    sprintf("%d driver data sets, each against its control: counts %s, t0 sample %s, observed scored nodes %s (the shells of unobserved nodes are subsampled with each data set's own seed), true t1 frequencies %s",
            ncol(pairs), all(pairs["counts", ]), all(pairs["t0", ]), all(pairs["observed_nodes", ]), all(pairs["freq_t1", ])),
    sprintf("data-set ids: %s", paste(names(sets), collapse = ", ")))
}

# ---- C5 --------------------------------------------------------------------

# The largest division probability (fitness x delta_t before the cap) of every
# traced run of the other checks.
c5_max_divide <- function() {
  rows <- max_divide_log$rows
  check_result(nrow(rows) > 0 && all(rows$max_divide < 1),
    sprintf("%d traced runs in these checks; largest max_divide overall: %.4f", nrow(rows), max(rows$max_divide)),
    sprintf("%-22s %.4f", rows$run, rows$max_divide))
}
