# Step `sfp_simulate` (array, one task per window and seed): run the three
# rate maps of a window with exactly the same ordered keys, initial allocation
# and seed, with the compiled loader of build.R. Ported from the old
# simulate.R; the task row comes from alfak_windows/tasks/sfp_sim.tsv instead
# of an index formula over 35 windows.
#
#   Rscript shared_full_parent/simulate.R TASK_FILE ID RC_OUT
#     (Code/rc/hpc/submit_rc.sh; RC_OUT = shared_full_parent/reps)
#
# The ALFA-K map is replayed against A4's archived stock forecast of the same
# window, minobs and seed (align_karst/.../alfak/minobs_<m>/abm_preds/
# rep_<seed>.Rds) for every day from 0 to the evaluation day: the frequencies
# must agree within 1e-12 on the same support. Writes reps/rep_<id>.rds; a
# rerun keeps an existing one.

chain_dir <- dirname(dirname(normalizePath(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1]))))
source(file.path(chain_dir, "R", "common.R"))
task <- f2c_task_row(commandArgs(TRUE), file.path(F2C$sfp, "reps"))
seed <- as.integer(task$seed)
path <- file.path(F2C$sfp, "reps", sprintf("rep_%03d.rds", task$id))
same <- function(x) identical(x$window, task$window) && identical(as.integer(x$seed), seed)
if (f2c_array_done(path, same)) quit(save = "no")
if (!file.exists(f2c_marker("sfp_build"))) stop("step sfp_build is not complete", call. = FALSE)
stopifnot(seed %in% F2C_ABM$seeds)
z <- readRDS(f2c_need(F2C$sfp, "maps", sprintf("map_%02d.rds", task$window_index)))
if (!identical(z$window, task$window)) stop("map ", task$window_index, " is not window ", task$window, call. = FALSE)
driver <- readLines(f2c_need(F2C$sfp, "cpp_driver.txt"), warn = FALSE)
source(f2c_need(driver))
archive_dir <- file.path(F2C$align_fits, z$window, "ends", "alfak", paste0("minobs_", z$minobs))
if (!f2c_forecast_complete(archive_dir)) stop("A4 forecast not complete: ", archive_dir, call. = FALSE)
ref <- readRDS(f2c_need(archive_dir, "abm_preds", sprintf("rep_%d.Rds", seed)))
stopifnot(!anyDuplicated(z$keys), !anyDuplicated(names(z$allocated)), sum(z$allocated) == F2C_ABM$pop_size,
          setequal(names(z$allocated), names(z$parent_counts)), z$day %in% ref$time)
error_vs <- function(v, truth) {
  if (!setequal(names(v), names(truth))) stop("Different positive karyotype supports")
  max(abs(as.numeric(v[names(truth)]) - as.numeric(truth)))
}
steps_per_day <- round(1 / F2C_ABM$delta_t)
policies <- c("alfak", "karst_export", "karst_native")
out <- list()
replay_error <- NA_real_
# The ABM draws from its own generator, seeded by `seed` (1-5 as the
# original); the R stream is fixed too, for completeness.
rc_set_seed(sprintf("simulate/seed_%d", seed))
for (method in policies) {
  rates <- z[[method]]
  stopifnot(length(rates) == length(z$keys), all(is.finite(rates)))
  sim <- run_karyotype_abm(initial_population_r = as.list(z$allocated),
                           fitness_map_r = setNames(as.list(rates), z$keys), p_missegregation = F2C_ABM$pm,
                           dt = F2C_ABM$delta_t, n_steps = as.integer(z$day * steps_per_day),
                           max_population_size = F2C_ABM$max_pop, culling_survival_fraction = F2C_ABM$culling,
                           record_interval = F2C_ABM$record_interval, seed = seed,
                           grf_centroids = matrix(numeric(0), 0, 0), grf_lambda = NA_real_)
  initial <- sim[["0"]]
  stopifnot(error_vs(initial, z$allocated) == 0)
  if (method == "alfak") {
    replay_error <- max(vapply(0:z$day, function(day) {
      counts <- sim[[as.character(day * steps_per_day)]]
      error_vs(counts / sum(counts), ref$freq[[match(day, ref$time)]])
    }, numeric(1)))
    if (!(replay_error < 1e-12)) stop("ALFA-K replay differs from A4's archived forecast: ", replay_error, call. = FALSE)
  }
  endpoint <- sim[[as.character(z$day * steps_per_day)]]
  f <- endpoint / sum(endpoint)
  stopifnot(all(is.finite(f)), all(f > 0), abs(sum(f) - 1) < 1e-12)
  out[[method]] <- f
}
row <- list(window = z$window, seed = seed, day = z$day, endpoint = out, alfak_max_daily_replay_error = replay_error)
f2c_save_rds(row, path)
