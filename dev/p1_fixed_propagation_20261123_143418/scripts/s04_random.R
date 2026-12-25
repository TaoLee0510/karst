# Steps 02, 04, 05 (RED): one random-propagation forecast (origin x method x arm x seed)
# with fp_abm.cpp (alfakR dev2 f93b2d2 kernel plus bookkeeping and dilution modes).
# Reads only the frozen input (and, for the F arms, the deterministic common schedule).
#   Rscript scripts/s04_random.R TASK_FILE ID       (task columns: set, traj_id, method, arm, seed)
# Arms: AB (auto, binomial: the native ABM), FB (common schedule, binomial), FL (common
# schedule, low-variance), AL (auto, low-variance), FB_early / FB_late (shifted schedules),
# FL_rev (FL with the reversed label order).
# AB seeds 1-10 of the main set are compared with the OLD seed files (replay); for seed 1
# the image's own alfakR run_karyotype_abm is run as well and compared with fp_run_abm.
# FB seed 1 dumps the integer state before the first common dilution (for the forks).
# Output RUN_RESULTS/predictions/<arm>/<set>/<id>/<method>/seed_<s>.rds
source(file.path(Sys.getenv("RUN_CODE", getwd()), "scripts", "common.R"))
load_kernels()
cfg <- jsonlite::fromJSON(file.path(run_code, "manifest", "config.json"))
task <- task_row(commandArgs(TRUE)[[1]], commandArgs(TRUE)[[2]])
seed <- as.integer(task$seed); arm <- task$arm; me <- task$method
out_file <- file.path(run_results, "predictions", arm, task$set, task$traj_id, me, sprintf("seed_%02d.rds", seed))
if (file.exists(out_file)) quit(save = "no")
z <- readRDS(file.path(run_results, "inventory", "frozen", task$set, paste0(task$traj_id, ".rds")))
a <- cfg$abm; E <- z$E
days <- z$days; rec <- as.integer(round(days / a$dt)); n_steps <- max(rec)
rates <- if (me == "K") z$rates_K else rep(z$N_const, length(E))
fmap <- stats::setNames(as.list(rates), E)
spec <- list(AB = c(0, 0), FB = c(1, 0), FL = c(1, 1), AL = c(0, 1), FB_early = c(1, 0), FB_late = c(1, 0), FL_rev = c(1, 2))[[arm]]
fs <- integer(0); fr <- numeric(0)
if (spec[1] == 1) {
  d <- readRDS(file.path(run_results, "predictions", "det", task$set, paste0(task$traj_id, ".rds")))
  s <- switch(arm, FB_early = d$schedule_early, FB_late = d$schedule_late, d$schedule)
  fs <- as.integer(s$step); fr <- as.numeric(s$r)
}
dump_step <- if (arm == "FB" && seed == 1L && length(fs)) fs[1] else -1L
t0 <- proc.time()[["elapsed"]]
o <- fp_run_abm(z$init_list, fmap, a$beta, a$dt, as.integer(n_steps), a$max_pop, a$cull, as.integer(a$record_interval), seed,
                matrix(numeric(0), 0, 0), NA_real_, as.integer(spec[1]), fs, fr, as.integer(spec[2]),
                as.integer(cfg$seeds$lowvar_offset + seed), TRUE, as.integer(dump_step), cfg$tech_cap)
seconds <- proc.time()[["elapsed"]] - t0
recs <- o$records
freq <- lapply(as.character(rec), function(st) { v <- recs[[st]]; if (is.null(v) || !length(v) || sum(v) <= 0) return(numeric(0)); v / sum(v) })
cells <- vapply(as.character(rec), function(st) { v <- recs[[st]]; if (is.null(v)) NA_real_ else sum(v) }, 0)
valid <- vapply(freq, function(v) length(v) > 0 && all(is.finite(v)) && abs(sum(v) - 1) <= 1e-10 && all(names(v) %in% E), logical(1))
if (isTRUE(o$tech_cap_hit)) valid[] <- FALSE
replay <- NULL
if (arm == "AB" && task$set == "main" && seed <= 10L) {
  of <- file.path(old_results, "p1", "forecasts", paste0(me, "_F1"), task$traj_id, sprintf("seed_%02d.rds", seed))
  if (file.exists(of)) {
    ol <- readRDS(of)
    replay <- do.call(rbind, lapply(seq_along(days), function(i) { j <- match(days[i], ol$days)
      if (is.na(j)) return(data.frame(day = days[i], found = FALSE, max_abs_diff = NA, labels_new = length(freq[[i]]), labels_old = NA))
      v <- ol$freq[[j]]; k <- union(names(v), names(freq[[i]])); p <- freq[[i]][k]; q <- (v / sum(v))[k]; p[is.na(p)] <- 0; q[is.na(q)] <- 0
      data.frame(day = days[i], found = TRUE, max_abs_diff = max(abs(p - q)), labels_new = length(freq[[i]]), labels_old = length(v)) }))
  } else replay <- data.frame(day = days, found = FALSE, max_abs_diff = NA, labels_new = NA, labels_old = NA)
  if (seed == 1L) {   # the image's native function on the same input
    nat <- alfakR:::run_karyotype_abm(z$init_list, fmap, a$beta, a$dt, as.integer(n_steps), a$max_pop, a$cull, as.integer(a$record_interval),
                                      seed, matrix(numeric(0), 0, 0), NA_real_)
    attr(replay, "native_identical") <- identical(nat, recs)
  }
}
run_save_rds(list(task = task, status = if (isTRUE(o$tech_cap_hit)) "tech_cap" else "ok", days = days, freq = stats::setNames(freq, days),
                  valid = valid, cells = cells, events = o$events, steps = o$steps, dump = o$dump, tech_cap_hit = o$tech_cap_hit,
                  last_step = o$last_step, schedule = data.frame(step = fs, r = fr), replay = replay,
                  native_identical = attr(replay, "native_identical"), input_hashes = z$hashes, seconds = seconds,
                  peak_mb = peak_rss_mb(), host = Sys.info()[["nodename"]]), out_file)
cat(task$set, task$traj_id, me, arm, seed, if (isTRUE(o$tech_cap_hit)) "tech_cap" else "ok", round(seconds), "s\n")
