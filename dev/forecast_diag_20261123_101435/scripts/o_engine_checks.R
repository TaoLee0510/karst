# Step 07.3 (RED): unit checks of the two propagation engines on development
# landscapes. (1) One karyotype, no missegregation: composition conserved (alfakR
# table engine and the generator's GRF engine). (2) A constant landscape and the
# neutral table of the same constant give the same forecast under the same seed.
# (3) One day of growth from 1e5 cells of one karyotype without missegregation or
# culling, against log1p(max(f, 0) dt)/dt, for karyotypes of dev_L01 with known
# GRF division rates (alfakR engine given those rates; generator engine computing
# them itself). (4) Seeds of the true-C control differ from the truth seeds.
#   Rscript scripts/o_engine_checks.R
# Output RUN_RESULTS/p1_oracle/engine_checks.rds
source(file.path(Sys.getenv("RUN_CODE", getwd()), "scripts", "common.R"))
load_paper_helpers()
load_stt_helpers(compile = TRUE)
cfg <- stt_config(output_dir = file.path(run_results, "p1_oracle"))
tr <- readRDS(file.path(run_results, "p1_oracle", "truth_units", "dev_L01_P01_T1.rds"))
D <- readRDS(file.path(run_code, "inputs", "oracle_design.rds"))
out <- list()
# (1) conservation, one karyotype, p = 0
k1 <- names(sort(tr$C_pop, decreasing = TRUE))[1]
f1 <- stt_grf_fitness(k1, tr$centroids, tr$wavelength)
a1 <- align_abm_forecast(k1, f1, stats::setNames(1, k1), 0:10, p = 0, pop_size = 5e4, delta_t = 0.1, max_pop = 2e6,
                         culling = 0.01, record_interval = 10, seed = 1L)
n1 <- stt_run_abm(stats::setNames(5e4, k1), tr$centroids, tr$wavelength, cfg, record_days = 1:10, seed = 1L, beta = 0)
out$conservation <- data.frame(engine = c("alfakR table", "generator GRF"),
  labels_seen = c(length(unique(unlist(lapply(a1$freq, names)))), length(unique(unlist(lapply(n1, names))))),
  max_abs_freq_error = c(max(abs(vapply(a1$freq, function(v) v[[k1]], 0) - 1)), max(abs(vapply(n1, function(v) v[[k1]] / sum(v), 0) - 1))))
# (2) constant landscape vs neutral table of the same constant, same seed
b <- readRDS(file.path(run_results, "p1_oracle", "blind", paste0(D$alias[D$unit == "dev_L01_P01_T1"], ".rds")))
x <- as.matrix(b$counts); storage.mode(x) <- "double"; E <- align_list(x)$E
x1 <- canon_counts(x[, 2], rownames(x)); x0 <- x1 / sum(x1)
cst <- sum(x0 * stt_grf_fitness(names(x0), tr$centroids, tr$wavelength))
r1 <- align_abm_forecast(E, rep(cst, length(E)), x0, 0:15, 5e-5, 5e4, 0.1, 2e6, 0.01, 10, 3L)
r2 <- align_abm_forecast(rev(E), rep(cst, length(E)), x0[rev(names(x0))], 0:15, 5e-5, 5e4, 0.1, 2e6, 0.01, 10, 3L)
om <- readRDS(file.path(run_results, "p1_oracle", "forecasts", "Oracle_mean", "dev_L01_P01_T1.rds"))
out$constant <- data.frame(item = c("constant equals Oracle_mean's constant", "same constant, list order reversed, day 15 TV",
                                    "Oracle_mean seed 3 day 15 vs neutral table seed 3, TV"),
  value = c(abs(cst - om$mean_C_weighted), tv(r1$freq[[16]], r2$freq[[16]]), tv(om$freq[[3]][["15"]], r1$freq[[16]])))
# (3) one-day growth of both engines
cand <- names(tr$C_pop)
fv <- stt_grf_fitness(cand, tr$centroids, tr$wavelength)
pick <- unique(c(cand[which.min(fv)], cand[order(abs(fv - 0.2))[1]], cand[order(abs(fv - 0.6))[1]], cand[which.max(fv)]))
g <- list()
for (k in pick) { f <- stt_grf_fitness(k, tr$centroids, tr$wavelength)
  for (s in 1:20) {
    res <- alfakR:::run_karyotype_abm(initial_population_r = stats::setNames(list(1e5), k),
      fitness_map_r = stats::setNames(list(f), k), p_missegregation = 0, dt = 0.1, n_steps = 10L, max_population_size = 1e12,
      culling_survival_fraction = 0.01, record_interval = 10L, seed = s, grf_centroids = matrix(numeric(0), 0, 0), grf_lambda = NA_real_)
    na <- sum(res[["10"]])
    nn <- stt_abm_cpp(initial_karyotypes = matrix(as.integer(stt_parse_karyotypes(k)), nrow = 1), initial_counts = 1e5,
      centroids = tr$centroids, wavelength = tr$wavelength, beta = 0, delta_t = 0.1, n_steps = 10L, record_steps = 10L,
      max_population = 1e12, culling_survival = 0.01, min_cn = 1L, max_cn = 8L, seed = s)
    g[[length(g) + 1L]] <- data.frame(karyotype = k, fitness = f, seed = s, alfakR_rate = log(na / 1e5), generator_rate = log(sum(nn$count) / 1e5),
                                      expected = stt_effective_growth_rate(f, 0.1))
  } }
G <- do.call(rbind, g)
out$growth <- stats::aggregate(cbind(alfakR_rate, generator_rate, expected) ~ karyotype + fitness, G, mean)
out$growth_sd <- stats::aggregate(cbind(alfakR_rate, generator_rate) ~ karyotype, G, stats::sd)
# (4) seeds
out$seeds <- data.frame(item = c("truth continuation seeds", "true-C control seeds"), range = c(paste(range(D$seed_truth), collapse = "-"), "1-10"))
run_save_rds(out, file.path(run_results, "p1_oracle", "engine_checks.rds"))
print(out)
