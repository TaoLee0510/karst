D <- "/Users/4482173/Documents/GitHub/karst/dev/karst_next_20261205_1433/sideline_alfak_lit4/speed"
L <- readRDS(file.path(D, "out/landscapes.rds"))
RD <- c(30,41,56,60,71,86,90,100,120,130,131,146,150,180,190,210,240,251,266,270,300,310,330,360,390,420,450,480,491,506,510)
BETA <- c(r1 = 5e-5, lit1 = 0.00011, lit2 = 0.00049, lit3 = 0.0022, lit4 = 0.01)
get_sim <- function(pkg, lib) getExportedValue(loadNamespace(pkg, lib.loc = file.path(D, lib)), "rv_abm_alfak_cpp")
founder <- stats::setNames(list(5e4), paste(rep(2L, 22), collapse = "."))
# the call rv_sim_run() makes for ABM-alfak
run_sim <- function(f, ls, beta, seed, days, end, rec = as.integer(round(days / 0.1)), pass_max = 0L, beta_chr = numeric(0), initial = founder, max_pop = 2e6, cull = 0.01)
  f(initial_population_r = initial, fitness_map_r = stats::setNames(list(), character(0)), p_missegregation = beta, dt = 0.1, n_steps = as.integer(round(end / 0.1)),
    max_population_size = max_pop, culling_survival_fraction = cull, record_interval = -1L, seed = as.integer(seed), grf_centroids = matrix(numeric(0), 0, 0), grf_lambda = NA_real_,
    landscape_r = ls, record_steps = if (length(rec)) rec else as.integer(round(end / 0.1)) + 1L, cull_record_max_step = pass_max, beta_chr = beta_chr)
