# Step 07 (RED): forecasts of one Oracle unit for one arm, seeds 1-10.
#   Rscript scripts/o_forecast.R TASK_FILE ID       (task columns: unit, arm)
# Every arm starts from the same observed C composition (blind counts) and is
# reported 15, 30, 60 days after C.
#   Oracle        stt_grf_fitness() on E (division rate per day) via align_abm_forecast()
#   Oracle_mean   Oracle's C-weighted mean on all of E (differences set to zero)
#   K, N          the blind KARST fit (fitness_K mean; N_const on all of E)
#   Oracle_native the generator's own engine stt_abm_cpp() from the observed C
#                 (same integer allocation of 5e4 cells, prepare_abm_initial_population())
#   Native_trueC  the generator's engine from the true C population (its actual
#                 cell numbers): an extra diagnostic of the observation noise of C
# align_abm_forecast() settings: the generator's (pop 5e4, max 2e6, step 0.1 day,
# culling 0.01, p 5e-5), record interval 10 steps; E = align_list(counts)$E.
# Output RUN_RESULTS/p1_oracle/forecasts/<arm>/<unit>.rds
source(file.path(Sys.getenv("RUN_CODE", getwd()), "scripts", "common.R"))
load_paper_helpers()
load_stt_helpers(compile = TRUE)
task <- task_row(commandArgs(TRUE)[[1]], commandArgs(TRUE)[[2]])
unit <- task$unit; arm <- task$arm
out_file <- file.path(run_results, "p1_oracle", "forecasts", arm, paste0(unit, ".rds"))
if (file.exists(out_file)) quit(save = "no")
D <- readRDS(file.path(run_code, "inputs", "oracle_design.rds"))
u <- D[D$unit == unit, ]
cfg <- stt_config(output_dir = file.path(run_results, "p1_oracle"))
b <- readRDS(file.path(run_results, "p1_oracle", "blind", paste0(u$alias, ".rds")))
x <- as.matrix(b$counts); storage.mode(x) <- "double"
E <- align_list(x)$E
x1 <- canon_counts(x[, ncol(x)], rownames(x)); x0 <- x1 / sum(x1)
horizons <- c(15, 30, 60)
done <- function(status, ...) {
  run_save_rds(c(list(unit = unit, arm = arm, status = status, host = Sys.info()[["nodename"]], peak_mb = peak_rss_mb()), list(...)), out_file)
  cat(unit, arm, status, "\n"); quit(save = "no")
}
truth <- if (arm %in% c("Oracle", "Oracle_mean", "Oracle_native", "Native_trueC"))
  readRDS(file.path(run_results, "p1_oracle", "truth_units", paste0(unit, ".rds"))) else NULL
mean <- NULL
if (arm %in% c("Oracle", "Oracle_mean")) {
  f <- stt_grf_fitness(E, truth$centroids, truth$wavelength)
  mean <- if (arm == "Oracle") f else rep(sum(x0 * f[match(names(x0), E)]), length(E))
}
if (arm %in% c("K", "N")) {
  st <- readRDS(file.path(run_results, "p1_oracle", "fits", u$alias, "status.rds"))
  if (!identical(st$status, "ok")) done("no_fitness", fit_status = st$status)
  fz <- readRDS(file.path(run_results, "p1_oracle", "fits", u$alias, "fitness_K.rds"))
  stopifnot(identical(fz$E, E))
  mean <- if (arm == "K") fz$mean else rep(fz$N_const, length(E))
}
seeds <- 1:10
t0 <- proc.time()[["elapsed"]]
res <- lapply(seeds, function(s) {
  if (!is.null(mean)) {
    fc <- align_abm_forecast(E, mean, x0, 0:60, p = cfg$beta, pop_size = cfg$abm$pop_size, delta_t = cfg$abm$delta_t,
                             max_pop = cfg$abm$max_pop, culling = cfg$abm$culling_survival, record_interval = 10, seed = s)
    return(stats::setNames(fc$freq[match(horizons, fc$time)], horizons))
  }
  init <- if (arm == "Oracle_native") {
    ip <- alfakR:::prepare_abm_initial_population(x0, cfg$abm$pop_size); unlist(ip)
  } else truth$C_pop
  run <- stt_run_abm(init[init > 0], truth$centroids, truth$wavelength, cfg, record_days = horizons, seed = s, beta = cfg$beta)
  lapply(stats::setNames(run[as.character(horizons)], horizons), function(v) if (length(v) && sum(v) > 0) v / sum(v) else v)
})
valid <- vapply(res, function(r) all(vapply(r, function(v) length(v) > 0 && all(is.finite(v)) && abs(sum(v) - 1) <= 1e-10, logical(1))), logical(1))
done("ok", seeds = seeds, freq = res, valid = valid, seconds = proc.time()[["elapsed"]] - t0,
     mean_hash = if (is.null(mean)) NA_character_ else obj_hash(signif(mean, 15)),
     mean_C_weighted = if (is.null(mean)) NA_real_ else sum(x0 * mean[match(names(x0), E)]), n_E = length(E))
