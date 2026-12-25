# Steps 02, 05, 06 (RED, one job after the forecasts): index of every prediction file,
# the event logs, the native replay, the deterministic precision and the common schedules.
# Reads predictions only (no future count).
#   Rscript scripts/s06_index.R
# Output RUN_RESULTS/index/{predictions.rds, events.rds, native_replay.rds, det_runs.rds, calendar.rds}
source(file.path(Sys.getenv("RUN_CODE", getwd()), "scripts", "common.R"))
base <- file.path(run_results, "predictions")
fs <- list.files(base, pattern = "^seed_[0-9]+\\.rds$", recursive = TRUE, full.names = TRUE)
ix <- list(); ev <- list(); rp <- list()
for (f in fs) {
  r <- readRDS(f); t <- r$task
  k <- data.frame(set = t$set, traj_id = t$traj_id, method = t$method, arm = t$arm, seed = as.integer(t$seed), status = r$status,
                  all_valid = all(r$valid), n_days = length(r$days), seconds = r$seconds, peak_mb = r$peak_mb, host = r$host,
                  events = nrow(r$events), trims = if (nrow(r$events)) sum(r$events$trim) else 0L, tech_cap = isTRUE(r$tech_cap_hit),
                  divisions = sum(r$steps$divisions, na.rm = TRUE), daughters_outside_map = sum(r$steps$daughters_outside_map, na.rm = TRUE),
                  daughters_invalid = sum(r$steps$daughters_invalid, na.rm = TRUE), max_total_after_growth = max(r$steps$total_after_growth, na.rm = TRUE),
                  cells_last_day = r$cells[length(r$cells)], file = sub(paste0("^", base, "/"), "", f), stringsAsFactors = FALSE)
  ix[[length(ix) + 1L]] <- k
  if (nrow(r$events)) ev[[length(ev) + 1L]] <- cbind(k[, c("set", "traj_id", "method", "arm", "seed")], r$events)
  if (!is.null(r$replay)) rp[[length(rp) + 1L]] <- cbind(k[, c("set", "traj_id", "method", "arm", "seed")], r$replay,
                                                         native_identical = if (is.null(r$native_identical)) NA else r$native_identical)
}
run_save_rds(do.call(rbind, ix), file.path(run_results, "index", "predictions.rds"))
run_save_rds(do.call(rbind, ev), file.path(run_results, "index", "events.rds"))
run_save_rds(do.call(rbind, rp), file.path(run_results, "index", "native_replay.rds"))
tv <- function(p, q) { k <- union(names(p), names(q)); a <- p[k]; b <- q[k]; a[is.na(a)] <- 0; b[is.na(b)] <- 0; sum(abs(a - b)) / 2 }
dr <- list(); cal <- list()
for (f in list.files(file.path(base, "det"), pattern = "\\.rds$", recursive = TRUE, full.names = TRUE)) {
  d <- readRDS(f)
  cal[[length(cal) + 1L]] <- data.frame(set = d$set, traj_id = d$traj_id, nE = d$nE, last_day = max(d$days), n_target_days = length(d$days),
    common_events = nrow(d$schedule), common_steps = paste(d$schedule$step, collapse = ","), common_r = paste(signif(d$schedule$r, 4), collapse = ","),
    schedule_hash = d$schedule_hash, early_shift_steps = paste(d$moved_early$shift_steps, collapse = ","), late_shift_steps = paste(d$moved_late$shift_steps, collapse = ","),
    events_before_last_day = sum(d$schedule$step <= max(d$record_steps)), m2_schedule_equal = if (is.null(d$schedule_m2)) NA else
      identical(d$schedule_m2$step, d$schedule$step) && isTRUE(all.equal(d$schedule_m2$r, d$schedule$r, tolerance = 1e-12)),
    seconds = d$seconds, peak_mb = d$peak_mb)
  for (v in names(d$runs)) for (me in names(d$runs[[v]])) { x <- d$runs[[v]][[me]]
    ref <- if (grepl("^DA", v)) d$runs$DA[[me]] else d$runs$DF[[me]]
    tvs <- vapply(names(x$freq), function(k) tv(x$freq[[k]], ref$freq[[k]]), 0)
    dr[[length(dr) + 1L]] <- data.frame(set = d$set, traj_id = d$traj_id, variant = v, method = me, events = nrow(x$events),
      event_steps = paste(x$events$step, collapse = ","), boundary_loss = x$boundary_loss, tail_bound = x$tail_bound, divisions = x$divisions,
      boundary_share = x$boundary_loss / max(2 * x$divisions, 1e-300), tail_share = x$tail_bound / max(2 * x$divisions, 1e-300),
      sub1_div_share = x$sub1_div_share, max_mass_below_1e16 = max(x$mass_below_1e16), negative_mass = x$negative_mass, max_fdt = x$max_fdt,
      nnz = x$nnz, max_tv_to_main_variant = max(tvs), seconds = x$seconds, stringsAsFactors = FALSE) }
}
run_save_rds(do.call(rbind, dr), file.path(run_results, "index", "det_runs.rds"))
run_save_rds(do.call(rbind, cal), file.path(run_results, "index", "calendar.rds"))
cat(length(fs), "prediction files;", length(dr), "deterministic runs\n")
