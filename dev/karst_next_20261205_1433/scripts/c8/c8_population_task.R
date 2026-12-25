# c8_population_task.R -- the C8 read of one development population (Q4, Q5, the span check, speed, truth validity). Truth only.
#
#   Rscript scripts/c8/c8_population_task.R --pop-root DIR [--table FILE] [--rows a-b | --row N] [--out DIR] [--cores 1|2] [--params-from-table]
#
#   --pop-root  the folder that holds <generator>/<population_id>.rds (the synced production populations; on the HPC the _main results folder)
#   --table     tasks_populations.tsv (default results/qualification/tasks_populations.tsv, made by c8_make_tasks.R: development rows only)
#   --rows/--row  task numbers of that table (default: all). On the HPC one array task per population: --row $SLURM_ARRAY_TASK_ID.
#   Per population, from its own result file only (the population is read once; the span time points are drawn with
#   the data sets' cells, keys obs / obs_sub, as kn_sim_timepoints_obs() does):
#     qual      one row per last training day of the five distinct designs (T2-i1, T2-i2, T2-i3, S4-d2, S8-d2; DESIGN 9):
#               kn_qualify_population() = informative, patches_crossed, max division probability, ...; the
#               total-variation distance between the true population at T0 and at that day; the speed ratio s at that day
#     timeline  the population's own per-record-day columns (cells, clones, speed ratio, validity columns)
#     span      the population's 12 time points (T0, T0+I_1..I_3 at the three depths) and their statistics, truth-invalid
#               populations give none (counted in `row`)
#   Output: DIR/cache/populations/<population_id>.rds, atomic; a finished file is kept. No sealed row is ever turned into a path.
#   The trajectory handed to kn_qualify_population() keeps every karyotype at >= 1% of its day's cells and replaces the rest of the day by
#   chunks of < 1% each ("~rest<i>"): the shares are the same, the table is small (lit4 days hold up to 800,000 clones).
source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "c8_common.R"))

# trajectory with the shares preserved (see the header); full table when a day is too small to be chunked
c8_traj_compact <- function(snapshots, threshold = KNQ$threshold) {
  rows <- lapply(names(snapshots), function(d) {
    pop <- snapshots[[d]]
    if (!length(pop) || sum(pop) <= 0) return(data.frame(day = as.numeric(d), karyotype = NA_character_, cells = 0))
    tot <- sum(pop); big <- pop / tot >= threshold
    chunk <- floor(0.5 * threshold * tot)
    if (chunk < 1) return(data.frame(day = as.numeric(d), karyotype = names(pop), cells = as.numeric(pop), stringsAsFactors = FALSE))
    rest <- tot - sum(pop[big])
    cells <- if (rest > 0) { n <- ceiling(rest / chunk); c(rep(chunk, n - 1L), rest - chunk * (n - 1L)) } else numeric(0)
    data.frame(day = as.numeric(d), karyotype = c(names(pop)[big], if (length(cells)) paste0("~rest", seq_along(cells))), cells = c(as.numeric(pop[big]), cells), stringsAsFactors = FALSE)
  })
  do.call(rbind, rows)
}
c8_tv <- function(a, b) {
  if (is.null(a) || is.null(b) || !length(a) || !length(b)) return(NA_real_)
  k <- union(names(a), names(b)); pa <- stats::setNames(numeric(length(k)), k); pb <- pa
  pa[names(a)] <- a / sum(a); pb[names(b)] <- b / sum(b); 0.5 * sum(abs(pa - pb))
}

# kn_sim_timepoints_obs() (R/kn_rules_v4.R) on an already loaded population: the same body, without its second readRDS (a lit4 file takes about 70 s to read)
c8_sim_timepoints_obs <- function(x, T0, I, D, exclude_invalid = TRUE) {
  pid <- x$row$population_id; out <- list(); n_missing <- 0L; left <- list()
  for (d in c(T0, T0 + I)) {
    if (exclude_invalid && !is.na(x$first_invalid_day) && x$first_invalid_day <= kt_end_day(T0, I)) { left[[length(left) + 1L]] <- data.frame(population_id = pid, T0 = T0, day = d); next }
    pop <- x$snapshots[[format(d, scientific = FALSE, trim = TRUE)]]
    if (is.null(pop) && !(d %in% x$missing_days)) stop("day ", d, " is not a record day of ", pid, " (nothing is interpolated)", call. = FALSE)
    if (is.null(pop) || !length(pop) || sum(pop) <= 0) { n_missing <- n_missing + 1L; next }
    dd <- kn_obs_depths(pop, pid, d, D)
    for (b in 3:1) out[[length(out) + 1L]] <- data.frame(population_id = pid, T0 = T0, day = d, role = if (d == T0) "first" else "second", depth = D[b],
                                                         as.list(kn_timepoint_stats(dd[[b]])), check.names = FALSE, stringsAsFactors = FALSE)
  }
  res <- if (length(out)) do.call(rbind, out) else data.frame()
  attr(res, "n_missing_timepoints") <- n_missing
  res
}

c8_population_result <- function(file, t, I, D, designs) {
  t_start <- proc.time()[["elapsed"]]
  x <- readRDS(file)
  read_s <- proc.time()[["elapsed"]] - t_start
  r <- x$row
  if (!identical(r$population_id, t$population_id)) stop("the file holds ", r$population_id, ", not ", t$population_id, call. = FALSE)
  if (!(r$split %in% c8_splits_ok())) stop("not a development population: ", r$population_id, call. = FALSE)
  t0 <- as.integer(r$t0); snaps <- x$snapshots
  ls <- c8_qual_landscape(x$landscape, r$landscape_id, r$generator)
  traj <- c8_traj_compact(snaps)
  ld <- unique(designs[, c("design_id", "cutoff_offset")]); ld <- ld[ld$design_id %in% c("T2-i1-d2", "T2-i2-d2", "T2-i3-d2", "S4-d2", "S8-d2"), ]
  tl <- x$timeline
  qual <- do.call(rbind, lapply(seq_len(nrow(ld)), function(i) {
    L <- t0 + ld$cutoff_offset[i]
    q <- kn_qualify_population(ls, traj, L, population_id = r$population_id)
    s_L <- tl$speed_ratio[match(L, tl$day)]; cells_L <- tl$cells[match(L, tl$day)]
    q$design_id <- ld$design_id[i]; q$t0 <- t0
    q$is_record_day <- L %in% tl$day
    q$cells_at_L <- cells_L; q$speed_ratio_L <- s_L
    q$tv_t0_L <- c8_tv(snaps[[format(t0, scientific = FALSE, trim = TRUE)]], snaps[[format(L, scientific = FALSE, trim = TRUE)]])
    q
  }))
  keep <- intersect(c("day", "cells", "clones", "dominant_share", "founder_share", "mean_fitness", "mean_rate", "speed_ratio", "n_ge1pct", "steps_largest", "share_f_le0", "phi_1pct", "phi_all", "share_phi_gt1"), names(tl))
  timeline <- tl[, keep, drop = FALSE]
  end_day <- kt_end_day(t0, I)
  fi <- x$first_invalid_day
  info <- data.frame(population_id = r$population_id, condition_id = r$condition_id, generator = r$generator, landscape_id = r$landscape_id, base_seed = r$base_seed,
                     rate_id = r$rate_id, rate_set = kn_rate_set(r$rate_id), t0 = t0, end_day = end_day, first_invalid_day = fi,
                     truth_invalid_by_END = !is.na(fi) && fi <= end_day, n_missing_days = length(x$missing_days), file_bytes = file.size(file),
                     task_seconds = x$seconds, task_peak_memory_mb = x$peak_memory_mb, stringsAsFactors = FALSE)
  rm(traj)
  sp <- c8_sim_timepoints_obs(x, t0, I, D, exclude_invalid = TRUE)
  info$span_timepoints <- nrow(sp); info$span_timepoints_missing <- attr(sp, "n_missing_timepoints")
  info$read_seconds <- read_s; info$seconds <- proc.time()[["elapsed"]] - t_start
  list(row = info, qual = qual, timeline = timeline, span = sp)
}

if (sys.nframe() == 0L) {
  out <- c8_out_dir(); cores <- c8_cores()
  root <- c8_opt("--pop-root"); if (is.null(root)) stop("--pop-root DIR is required", call. = FALSE)
  tfile <- c8_opt("--table", file.path(out, "tasks_populations.tsv"))
  tasks <- utils::read.delim(tfile, stringsAsFactors = FALSE, colClasses = c(population_id = "character")); c8_stop_if_sealed(tasks)
  rows <- if (!is.null(c8_opt("--row"))) as.integer(c8_opt("--row")) else if (!is.null(c8_opt("--rows"))) { z <- as.integer(strsplit(c8_opt("--rows"), "-")[[1L]]); z[1L]:z[2L] } else tasks$c8_task
  tasks <- tasks[tasks$c8_task %in% rows, ]
  if (!nrow(tasks)) stop("no task selected", call. = FALSE)
  par <- c8_params(); designs <- c8_designs()
  cache <- file.path(out, "cache", "populations"); dir.create(cache, recursive = TRUE, showWarnings = FALSE)
  one <- function(i) {
    t <- tasks[i, ]
    f <- file.path(cache, paste0(t$population_id, ".rds"))
    if (file.exists(f)) return(invisible(f))
    pf <- c8_pop_file(root, t$generator, t$population_id)
    if (!file.exists(pf) || !file.exists(paste0(pf, ".run.tsv"))) stop("population missing or without a completed run record: ", pf, call. = FALSE)
    kn_atomic_rds(c8_population_result(pf, t, par$I, par$D, designs), f)
    invisible(f)
  }
  t0 <- proc.time()[["elapsed"]]
  c8_map(seq_len(nrow(tasks)), one, cores)
  cat(sprintf("%d population(s) done in %.0f s on %d worker(s)\n", nrow(tasks), proc.time()[["elapsed"]] - t0, cores))
}
