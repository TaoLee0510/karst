# Step 06.3 (RED): one Oracle unit (development landscape x template). From the
# true day-1440 population A of the landscape's truth, one continuous ABM run
# (stt_run_abm(), the generator's settings) records C = 1440 + interval and the
# true future populations at C + 15, 30, 60 days. A and C counts are sampled
# with stt_sample_counts() (template depths); each D is sampled independently
# from its true population at the template's C depth. True populations go to
# the scorer's folder (truth_units/); the fit side gets only the anonymous id,
# the A/C counts, the interval and beta (blind/<alias>.rds).
#   Rscript scripts/o_simulate.R TASK_FILE ID      (task column: unit)
source(file.path(Sys.getenv("RUN_CODE", getwd()), "scripts", "common.R"))
load_stt_helpers()
task <- task_row(commandArgs(TRUE)[[1]], commandArgs(TRUE)[[2]])
D <- readRDS(file.path(run_code, "inputs", "oracle_design.rds"))
u <- D[D$unit == task$unit, ]
stopifnot(nrow(u) == 1L)
cfg <- stt_config(output_dir = file.path(run_results, "p1_oracle"))
truth_file <- if (u$L <= 12L) file.path(old_root, "code", "inputs", "devbench", "truth", sprintf("%s_P01.rds", u$landscape_id)) else
  file.path(run_results, "p1_oracle", "truth", sprintf("%s_P01.rds", u$landscape_id))
if (!file.exists(truth_file) && u$L <= 12L) truth_file <- file.path(old_root, "inputs", "devbench", "truth", sprintf("%s_P01.rds", u$landscape_id))
truth <- readRDS(truth_file)
# checks of the truth against the configuration
set.seed(u$landscape_seed)
cen <- stt_generate_centroids(rep(cfg$founder_cn, cfg$n_chr), cfg$n_waves, u$wavelength)
chk <- list(centroids_identical = identical(as.numeric(cen), as.numeric(truth$centroids)),
            wavelength = truth$wavelength == u$wavelength, beta = truth$beta == 5e-5, delta_t = truth$abm_delta_t == cfg$abm$delta_t,
            has_1440 = "1440" %in% names(truth$snapshots), landscape_id = identical(truth$landscape_id, u$landscape_id),
            truth_file = truth_file, truth_md5 = unname(tools::md5sum(truth_file)))
stopifnot(chk$centroids_identical, chk$wavelength, chk$beta, chk$delta_t, chk$has_1440)
A <- stt_snapshot(truth, 1440)
days <- c(u$interval, u$interval + c(15, 30, 60))
t0 <- proc.time()[["elapsed"]]
run <- stt_run_abm(A, truth$centroids, truth$wavelength, cfg, record_days = days, seed = u$seed_truth, beta = truth$beta)
C <- run[[as.character(u$interval)]]
Dp <- lapply(c(15, 30, 60), function(h) run[[as.character(u$interval + h)]])
names(Dp) <- c("15", "30", "60")
counts <- stt_sample_counts(A, C, u$depth_A, u$depth_C, u$interval, u$seed_ac)
dseeds <- c(u$seed_d15, u$seed_d30, u$seed_d60)
Dobs <- lapply(1:3, function(h) {
  set.seed(dseeds[h]); p <- Dp[[h]]
  v <- stats::rmultinom(1L, u$depth_D, p / sum(p))[, 1L]; names(v) <- names(p); v[v > 0]
})
names(Dobs) <- names(Dp)
run_save_rds(list(unit = u$unit, alias = u$alias, landscape_id = u$landscape_id, wavelength = u$wavelength, t = u$t,
                  centroids = truth$centroids, beta = truth$beta, abm_delta_t = truth$abm_delta_t,
                  A_pop = A, C_pop = C, D_pop = Dp, D_obs = Dobs, counts = counts, interval = u$interval,
                  seeds = c(truth = u$seed_truth, ac = u$seed_ac, d = dseeds), checks = chk,
                  seconds = proc.time()[["elapsed"]] - t0, peak_mb = peak_rss_mb()),
             file.path(run_results, "p1_oracle", "truth_units", paste0(u$unit, ".rds")))
# the fit side's view: anonymous id, counts, interval, beta
run_save_rds(list(id = u$alias, counts = counts, interval = u$interval, beta = 5e-5),
             file.path(run_results, "p1_oracle", "blind", paste0(u$alias, ".rds")))
cat(u$unit, "->", u$alias, "C cells", sum(C), "D cells", vapply(Dp, sum, numeric(1)), "\n")
