# K6 (PLAN.md 7.4): in both ABMs, a one-component GRF mixture reproduces the native GRF populations bit
# for bit. Four routes per simulator, same seed, raw output of the C++ simulators compared with identical():
#   native  the simulator's own GRF path (centroids and wavelength; no landscape object)
#   G       the family-0 landscape object (landscape_r)
#   M       the identity mixture (J = 1, amplitude 1, eta = 0, c = 1, gate none) of the same GRF
#   V       the driver layer without events on top of M
source("/Users/4482173/Documents/GitHub/karst/dev/karst_next_20261205_1433/landscape/checks/common.R")
k0 <- rep(2L, 22L)
founder_lab <- paste(k0, collapse = ".")
dt <- 0.1; n_steps <- 400L; rec <- c(50L, 100L, 200L, 400L)
run_raw <- function(sim, route, G, M, V, seed, beta = 5e-5) {
  land <- switch(route, native = NULL, G = G, M = M, V = V)
  ls_cpp <- if (is.null(land)) NULL else rv_landscape_for_cpp(land, rv_grf_style(sim))
  if (sim == "abm_alfak") {
    args <- list(initial_population_r = stats::setNames(list(5e4), founder_lab), fitness_map_r = stats::setNames(list(), character(0)),
                 p_missegregation = beta, dt = dt, n_steps = n_steps, max_population_size = 2e6, culling_survival_fraction = 0.01,
                 record_interval = -1L, seed = as.integer(seed), record_steps = rec, cull_record_max_step = 400L, beta_chr = numeric(0))
    if (is.null(ls_cpp)) { args$grf_centroids <- G$centroids; args$grf_lambda <- G$lambda } else {
      args$grf_centroids <- matrix(numeric(0), 0, 0); args$grf_lambda <- NA_real_; args$landscape_r <- ls_cpp }
    do.call(rv_abm_alfak_cpp, args)
  } else {
    args <- list(initial_karyotypes = matrix(k0, 1L), initial_counts = 5e4, centroids = if (is.null(ls_cpp)) G$centroids else matrix(0, 0L, 22L),
                 wavelength = G$lambda, beta = beta, delta_t = dt, n_steps = n_steps, record_steps = rec, max_population = 2e6,
                 culling_survival = 0.01, min_cn = 1L, max_cn = 8L, seed = seed, record_passages = TRUE, passage_record_max_step = 400L,
                 beta_chr = numeric(0))
    if (!is.null(ls_cpp)) args$landscape_r <- ls_cpp
    do.call(rv_abm_karst_cpp, args)
  }
}
for (w in c(0.4, 0.8, 1.6)) for (S in c(165700L, 165701L)) {
  G <- kn_control_grf(S, w)
  M <- kn_mixture_draw(kn_spec_mixture(components = paste0("G:", w), amplitudes = FALSE, eta = 0, scale = 1, gate = "none"), S, 0L)
  V <- kn_driver(M, S, kinds = character(0), effect = 1, iso = FALSE)
  for (sim in c("abm_alfak", "abm_karst")) {
    el <- system.time(raw <- lapply(c("native", "G", "M", "V"), function(rt) run_raw(sim, rt, G, M, V, seed = 5000L + S %% 100L)))
    nclone <- length(raw[[1L]][[length(raw[[1L]])]])
    same <- all(vapply(raw[-1L], identical, TRUE, y = raw[[1L]]))
    nonempty <- if (sim == "abm_alfak") length(raw[[1L]]) >= 4L else length(raw[[1L]]$count) > 100L
    kn_check(sprintf("K6 %s, GRF wavelength %s, base seed %d: native = G = M = V, raw output identical", sim, w, S), same && nonempty,
             sprintf("%d steps of %.1f d from 5e4 founders; 4 routes in %.0f s", n_steps, dt, el[["elapsed"]]))
  }
}
# the same through rv_sim_run (the interface the pipeline uses)
for (sim in c("abm_alfak", "abm_karst")) {
  G <- kn_control_grf(165702L, 0.8)
  M <- kn_mixture_draw(kn_spec_mixture(components = "G:0.8", amplitudes = FALSE, eta = 0, scale = 1, gate = "none"), 165702L, 0L)
  f <- stats::setNames(5e4, founder_lab)
  a <- rv_sim_run(sim, G, f, beta = 5e-5, seed = 11L, record_days = c(10, 20, 40), passages_until = 40, end_day = 40)
  b <- rv_sim_run(sim, M, f, beta = 5e-5, seed = 11L, record_days = c(10, 20, 40), passages_until = 40, end_day = 40)
  kn_check(sprintf("K6 %s through rv_sim_run: identity mixture = native GRF landscape (snapshots, passages, passage snapshots)", sim), identical(a, b) && identical(a$passages, b$passages) && length(a$snapshots) == 3L)
}
# cost of one fitness call (information for the C7 timing pilot)
K <- matrix(sample(1:4, 22L * 20000L, replace = TRUE), 20000L)
bench <- function(x, label) { t <- system.time(for (i in 1:5) rv_fitness(x, K, 0L))[["elapsed"]]; c(label = label, us_per_call = round(1e6 * t / (5 * nrow(K)), 2)) }
J4 <- kn_landscape(kn_spec_mixture(J = 4, patch = 4, boundary = "gradual"), 165703L)
J2 <- kn_landscape(kn_spec_mixture(J = 2, patch = 4, boundary = "gradual"), 165703L)
tb <- rbind(bench(kn_control_grf(165703L, 0.8), "GRF (native)"), bench(J2, "mixed GRF J=2 patchy, eta 0.5"), bench(J4, "mixed GRF J=4 patchy, eta 0.5"),
            bench(kn_driver(J4, 165703L, c("chromosome", "context"), 1.3, iso = TRUE), "J=4 patchy + chromosome, context, isolated"))
utils::write.table(tb, file.path(KN_OUT, "K6_cost.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
print(tb)
kn_write_results("K6")
