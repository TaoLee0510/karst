# Steps 03-05 (RED): deterministic propagation of one origin (fp_det.cpp), and its
# common schedule. Reads only the frozen input (inventory/frozen/<set>/<id>.rds):
# ordered E, K rates, N_const, the integer initial vector, the target days.
#   Rscript scripts/s03_det.R TASK_FILE ID          (task columns: set, traj_id)
# Outputs RUN_RESULTS/predictions/det/<set>/<id>.rds with
#   schedule            the common (step, r) list from the joint K/N mean trajectories (closure 0, m 1)
#   schedule_early/late the pure timing shifts (protocol section 4)
#   runs[[variant]]     per method (K, N): frequencies at the target days (entries >= 1e-16,
#                       normalised over E), events, totals, boundary loss, tail bound, sub-1-cell mass.
# Variants: DA (auto, closure 0, m 1), DF (common schedule), DF_early, DF_late, DA_c1, DF_c1
# (closure 1), and for |E| <= 200000 DA_m2, DF_m2 (m 2) plus the joint schedule with m 2.
source(file.path(Sys.getenv("RUN_CODE", getwd()), "scripts", "common.R"))
load_kernels()
cfg <- jsonlite::fromJSON(file.path(run_code, "manifest", "config.json"))
task <- task_row(commandArgs(TRUE)[[1]], commandArgs(TRUE)[[2]])
out_file <- file.path(run_results, "predictions", "det", task$set, paste0(task$traj_id, ".rds"))
if (file.exists(out_file)) quit(save = "no")
z <- readRDS(file.path(run_results, "inventory", "frozen", task$set, paste0(task$traj_id, ".rds")))
a <- cfg$abm; E <- z$E; nE <- length(E)
days <- z$days; rec <- as.integer(round(days / a$dt)); n_steps <- max(rec)
rates <- list(K = z$rates_K, N = rep(z$N_const, nE))
x0 <- as.numeric(z$init_vec)
t0 <- proc.time()[["elapsed"]]
sparse <- function(v) { k <- which(v >= 1e-16); stats::setNames(v[k], E[k]) }
run1 <- function(method, mode, steps = integer(0), r = numeric(0), closure = 0L, m = 1L) {
  s <- proc.time()[["elapsed"]]
  o <- fp_det_run(E, rates[[method]], x0, a$beta, a$dt, n_steps, rec, mode, a$max_pop, a$cull, as.integer(steps), as.numeric(r), closure, m)
  list(freq = lapply(o$freq, sparse), mass_below_1e16 = vapply(o$freq, function(v) sum(v[v < 1e-16]), 0), events = o$events,
       total = o$total, boundary_loss = sum(o$boundary_loss), tail_bound = sum(o$tail_bound), divisions = sum(o$divisions),
       sub1_mass_at_days = o$sub1_mass[rec + 1], sub1_div_share = sum(o$sub1_divisions) / max(sum(o$divisions), 1e-300),
       negative_mass = o$negative_mass, max_fdt = o$max_fdt, nnz = o$nnz, seconds = proc.time()[["elapsed"]] - s)
}
joint <- function(m) fp_det_joint(E, rates$K, rates$N, x0, a$beta, a$dt, n_steps, rec, a$max_pop, a$cull, 0L, m)$schedule
sched <- joint(1L)
# pure timing shifts: segments (previous target step, target step]; all events of a segment move together
shift_schedule <- function(s, dir) {
  if (!nrow(s)) return(list(schedule = s, moved = data.frame()))
  bounds <- c(0L, sort(unique(rec)))
  out <- s; mv <- list()
  for (j in 2:length(bounds)) {
    in_seg <- which(s$step > bounds[j - 1] & s$step <= bounds[j])
    if (!length(in_seg)) next
    first <- min(s$step[in_seg]); last <- max(s$step[in_seg])
    avail <- if (dir == "early") first - (bounds[j - 1] + 1L) else bounds[j] - last
    sh <- min(cfg$time_shift$max_steps, max(avail, 0L))
    out$step[in_seg] <- s$step[in_seg] + (if (dir == "early") -sh else sh)
    mv[[length(mv) + 1L]] <- data.frame(segment_end_step = bounds[j], events = length(in_seg), shift_steps = sh, available = avail)
  }
  # events after the last target day do not affect any record; they are left as they are
  list(schedule = out[order(out$step), ], moved = if (length(mv)) do.call(rbind, mv) else data.frame())
}
se <- shift_schedule(sched, "early"); sl <- shift_schedule(sched, "late")
runs <- list()
for (me in c("K", "N")) {
  runs$DA[[me]] <- run1(me, 0L)
  runs$DF[[me]] <- run1(me, 1L, sched$step, sched$r)
  runs$DF_early[[me]] <- run1(me, 1L, se$schedule$step, se$schedule$r)
  runs$DF_late[[me]] <- run1(me, 1L, sl$schedule$step, sl$schedule$r)
  runs$DA_c1[[me]] <- run1(me, 0L, closure = 1L)
  runs$DF_c1[[me]] <- run1(me, 1L, sched$step, sched$r, closure = 1L)
}
sched_m2 <- NULL
if (nE <= cfg$deterministic$m_check_max_E) {
  sched_m2 <- joint(2L)
  for (me in c("K", "N")) { runs$DA_m2[[me]] <- run1(me, 0L, m = 2L); runs$DF_m2[[me]] <- run1(me, 1L, sched$step, sched$r, m = 2L) }
}
run_save_rds(list(set = task$set, traj_id = task$traj_id, days = days, record_steps = rec, n_steps = n_steps, nE = nE,
                  schedule = sched, schedule_hash = obj_hash(paste(sched$step, sprintf("%.17g", sched$r))),
                  schedule_early = se$schedule, schedule_late = sl$schedule, moved_early = se$moved, moved_late = sl$moved,
                  schedule_m2 = sched_m2, runs = runs, input_hashes = z$hashes, seconds = proc.time()[["elapsed"]] - t0,
                  peak_mb = peak_rss_mb(), host = Sys.info()[["nodename"]]), out_file)
cat(task$set, task$traj_id, "nE", nE, "events", nrow(sched), "seconds", round(proc.time()[["elapsed"]] - t0), "\n")
