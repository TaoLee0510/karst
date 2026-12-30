# Compare the paper simulator with the simulator shipped in alfak-dev on ten
# matched settings. This measures differences and does not gate fit release.
suppressPackageStartupMessages(library(data.table))
home <- Sys.getenv("ROUND_HOME")
source(file.path(home, "sim", "sim_api.R"))
stopifnot(Sys.getenv("ALFAK") == "dev", nzchar(Sys.getenv("RVSIM_LIB")))
rv_load_simulators()
dev <- getFromNamespace("run_karyotype_abm", "alfakR")
settings <- data.table(
  setting = seq_len(10L), wavelength = c(.8, .2, .4, 1.6, .8, .8, .8, .8, .8, 1.6),
  beta = c(rep(5e-5, 4), 1e-3, rep(5e-5, 3), 2e-4, 2e-4),
  seed = c(42L, 42L, 42L, 42L, 42L, 7L, 123L, 42L, 123L, 42L),
  max_pop = c(rep(2e6, 7), 3e5, 2e6, 2e6))
founder <- stats::setNames(list(5e4), paste(rep(2, 22), collapse = "."))
freq <- function(collection) {
  x <- unlist(collection)
  if (sum(x) > 0) x / sum(x) else x
}
value <- function(x, keys) {
  answer <- numeric(length(keys))
  hit <- match(names(x), keys)
  answer[hit] <- x
  answer
}
rows <- rbindlist(lapply(seq_len(nrow(settings)), function(i) {
  s <- settings[i]
  land <- rv_landscape_grf(100L + i, s$wavelength)
  args <- list(initial_population_r = founder, fitness_map_r = stats::setNames(list(), character(0)),
               p_missegregation = s$beta, dt = .1, n_steps = 600L,
               max_population_size = s$max_pop, culling_survival_fraction = .01, record_interval = 50L,
               seed = s$seed, grf_centroids = matrix(as.numeric(land$centroids), nrow = nrow(land$centroids)),
               grf_lambda = s$wavelength)
  paper <- do.call(rv_abm_alfak_cpp, args)
  current <- do.call(dev, args)
  common <- intersect(names(paper), names(current))
  stopifnot(length(common) > 0L)
  rbindlist(lapply(common, function(step) {
    a <- freq(paper[[step]])
    b <- freq(current[[step]])
    k <- union(names(a), names(b))
    cbind(s, time = as.numeric(step) / 10, paper_cells = sum(unlist(paper[[step]])),
          dev_cells = sum(unlist(current[[step]])), paper_karyotypes = length(a), dev_karyotypes = length(b),
          total_variation = .5 * sum(abs(value(a, k) - value(b, k))),
          paper_mean_fitness = sum(a * rv_fitness(land, names(a), 1L)),
          dev_mean_fitness = sum(b * rv_fitness(land, names(b), 1L)))
  }))
}))
stopifnot(uniqueN(rows$setting) == 10L, all(is.finite(rows$time)))
out <- file.path(home, "tables", "wp4")
dir.create(out, showWarnings = FALSE, recursive = TRUE)
fwrite(rows, file.path(out, "alfak_simulator_build_comparison.tsv"), sep = "\t", na = "NA")
print(rows[, .(records = .N, median_total_variation = median(total_variation), last_total_variation = tail(total_variation, 1L)),
           by = setting])
