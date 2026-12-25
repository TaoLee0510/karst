# Design of the driver-landscape study: constants, arms, seed keys, time
# points and data-set ids (PLAN_Ver2.md, sections 5 and 10; brief W0.2).
# Needs R/dl_landscape.R for dl_seed().

# ---- Constants -------------------------------------------------------------

# Every constant of the study. The values shared with the benchmark are the
# benchmark's (check C0 compares them with stt_config()).
dl_config <- function() {
  list(
    n_chr = 22L, founder_cn = 2L, n_waves = 10L, beta = 5e-5,
    abm = list(pop_size = 5e4, max_pop = 2e6, delta_t = 0.1, culling_survival = 0.01,
               min_cn = 1L, max_cn = 8L),
    t0_day_a = 1440,                       # first time point of timing (a)
    trace_days_a = 300, trace_days_b = 600, # trace length after the start of the run
    trace_every = 10L,                     # steps per trace row: daily at delta_t 0.1
    thresholds = list(first_b = 0.01, T15 = 0.15, T50 = 0.50, T85 = 0.85),
    max_fraction_a = 0.10,                 # driver fraction allowed at day 1440 in timing (a)
    depths = list(main = c(t0 = 500L, t1 = 700L), sparse = c(t0 = 100L, t1 = 100L)),
    sparse_labels = "T50",                 # the sparse depth is made at T50 only
    main_labels = c("T15", "T50", "T85", "Tfin"),
    scoring = list(min_cn = 1L, max_cn = 8L, d1_cap = 2000L, d2_cap = 2000L)
  )
}

# The arms of section 5.2. shape is "none", "step" or "linear"; m is the effect
# of one favoured step (s = log m); n_drivers counts c1, c2, c3 in that order.
dl_arms <- function() {
  data.frame(
    arm = paste0("A", 0:6),
    shape = c("none", "step", "step", "step", "step", "step", "linear"),
    n_drivers = c(0L, 1L, 1L, 1L, 3L, 3L, 1L),
    m = c(1, 1.1, 1.3, 2, 1.1, 1.3, 1.1),
    stringsAsFactors = FALSE
  )
}

# The driver list the simulator and dl_fitness() take for an arm. `drivers` is
# list(chr, dir, ref) of c1-c3 of the timing. The control (shape "none") keeps
# all three chromosomes: they have no effect on fitness but the trace follows
# their favoured fractions, so that arm and control are compared on them.
dl_arm_driver <- function(arm, drivers) {
  n <- if (identical(arm$shape, "none")) length(drivers$chr) else arm$n_drivers
  list(chr = drivers$chr[seq_len(n)], dir = drivers$dir[seq_len(n)], ref = drivers$ref[seq_len(n)],
       m = arm$m, shape = arm$shape)
}

# ---- Seed keys (brief W0.2, table; no path in any key) ---------------------

# Run from the founder: the background to day 1440 and, in timing (b), every
# arm and the control.
dl_key_founder <- function(landscape_id) paste("drv", landscape_id, "founder", sep = "|")

# Restart of timing (a) from the day-1440 population, every arm and control.
dl_key_restart <- function(landscape_id) paste("drv", landscape_id, "a", "restart", sep = "|")

# Sample at the first time point. Timing (a): one per landscape and depth.
# Timing (b): one per first-time-point day and depth; the day is absolute.
dl_key_t0sample <- function(landscape_id, timing, t0_day, depth_label) {
  if (identical(timing, "a")) return(paste("drv", landscape_id, "a", "t0sample", depth_label, sep = "|"))
  paste("drv", landscape_id, "b", "t0sample", paste0("d", dl_day_text(t0_day)), depth_label, sep = "|")
}

# Sample at the second time point.
dl_key_t1sample <- function(landscape_id, timing, t0_day, t1_day, depth_label) {
  paste("drv", landscape_id, timing, "t1sample", paste0("d", dl_day_text(t0_day)),
        paste0("d", dl_day_text(t1_day)), depth_label, sep = "|")
}

# Scored karyotypes of a data set.
dl_key_nodes <- function(dataset_id) paste(dataset_id, "nodes", sep = "|")

# Absolute day as text without decimals (days are whole numbers).
dl_day_text <- function(day) sprintf("%d", as.integer(round(day)))

# ---- Time points -----------------------------------------------------------

# First day of `trace` (absolute days) at or after `from` on which `column`
# reaches `threshold`; NA when there is none.
dl_first_day_reaching <- function(trace, column, threshold, from = -Inf) {
  hit <- which(trace$day >= from & !is.na(trace[[column]]) & trace[[column]] >= threshold)
  if (length(hit)) trace$day[hit[[1L]]] else NA_real_
}

# Time points of one driver arm from its daily trace (section 5.3), all days
# absolute. First time point: timing (a) day `t0_day_a`; (b) the first day with
# fav_1 >= 0.01. T15, T50, T85: first days with fav_1 >= 0.15, 0.50, 0.85.
# Tfin = first + 2 (T50 - first). Days are made strictly increasing by moving
# each later day forward one day. Forecast day of T = first + 2 (T - first).
# No sweep: T50 not reached within the trace. T85 not reached: it is NA and
# its data sets are not made (t85_missing).
# Returned: `raw` (days before the strictly-increasing rule), `days` (days
# used), `moved` (days used minus raw; 0 when not moved), `forecast`.
# The trace must start on the day the run starts: `t0_day_a` in timing (a),
# day 0 in (b); otherwise the days found would be on another time scale.
dl_timepoints <- function(trace, timing, cfg) {
  expected_start <- if (identical(timing, "a")) cfg$t0_day_a else 0
  if (!isTRUE(trace$day[1L] == expected_start)) {
    stop(sprintf("Timing %s: the trace must start on day %s but starts on day %s.", timing,
                 expected_start, trace$day[1L]), call. = FALSE)
  }
  none <- list(no_sweep = TRUE, t85_missing = NA, first = NA_real_, days = NULL)
  first <- if (identical(timing, "a")) cfg$t0_day_a else
    dl_first_day_reaching(trace, "fav_1", cfg$thresholds$first_b)
  if (is.na(first)) return(none)
  th <- cfg$thresholds
  raw <- c(T15 = dl_first_day_reaching(trace, "fav_1", th$T15, first),
           T50 = dl_first_day_reaching(trace, "fav_1", th$T50, first),
           T85 = dl_first_day_reaching(trace, "fav_1", th$T85, first))
  if (is.na(raw[["T50"]])) return(none)
  raw <- c(raw, Tfin = first + 2 * (raw[["T50"]] - first))  # from the unmoved T50
  # Strictly increasing: each later day at least one day after the one before.
  days <- raw
  previous <- first
  for (label in names(days)) {
    if (is.na(days[[label]])) next
    days[[label]] <- max(days[[label]], previous + 1)
    previous <- days[[label]]
  }
  list(no_sweep = FALSE, t85_missing = is.na(days[["T85"]]), first = first, days = days, raw = raw,
       moved = days - raw, forecast = first + 2 * (days - first))
}

# ---- Data-set ids ----------------------------------------------------------

# Ids that sort sensibly. A driver data set: drv_L03_a_A3_T50_main. A control:
# drv_L03_a_A0_d1440_d1468_main; it is shared by every driver data set with
# the same landscape, timing, days and depth, so the driver data set records
# its control's id.
dl_dataset_ids <- function(landscape_id, timing, arm, label, t0_day, t1_day, depth_label) {
  control <- sprintf("%s_%s_A0_d%s_d%s_%s", landscape_id, timing, dl_day_text(t0_day),
                     dl_day_text(t1_day), depth_label)
  driver <- if (identical(arm, "A0")) NA_character_ else
    sprintf("%s_%s_%s_%s_%s", landscape_id, timing, arm, label, depth_label)
  list(dataset_id = if (identical(arm, "A0")) control else driver, control_id = control)
}
