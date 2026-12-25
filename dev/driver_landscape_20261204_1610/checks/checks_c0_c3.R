# Checks C0-C3: constants, bit-exactness against the benchmark simulator,
# fitness function, one-step multipliers.

# ---- C0 --------------------------------------------------------------------

# dl_config() against stt_config() of the benchmark (config.R is sourced, not
# edited), for every constant they share.
c0_config <- function() {
  source(file.path(dl_repo_dir(), "benchmark", "sparse_two_timepoint", "config.R"), local = TRUE)
  b <- stt_config(output_dir = tempdir())
  typical <- b$scenarios[b$scenarios$scenario == "typical_500_700_360d", ]
  dev <- b$landscapes[b$landscapes$split == "dev", ]
  pairs <- list(
    n_chr = c(cfg$n_chr, b$n_chr), founder_cn = c(cfg$founder_cn, b$founder_cn),
    n_waves = c(cfg$n_waves, b$n_waves), beta = c(cfg$beta, b$beta),
    pop_size = c(cfg$abm$pop_size, b$abm$pop_size), max_pop = c(cfg$abm$max_pop, b$abm$max_pop),
    delta_t = c(cfg$abm$delta_t, b$abm$delta_t), culling_survival = c(cfg$abm$culling_survival, b$abm$culling_survival),
    min_cn = c(cfg$abm$min_cn, b$abm$min_cn), max_cn = c(cfg$abm$max_cn, b$abm$max_cn),
    t0_day_a = c(cfg$t0_day_a, b$t0),
    scoring_min_cn = c(cfg$scoring$min_cn, b$scoring$min_cn), scoring_max_cn = c(cfg$scoring$max_cn, b$scoring$max_cn),
    d1_cap = c(cfg$scoring$d1_cap, b$scoring$d1_cap), d2_cap = c(cfg$scoring$d2_cap, b$scoring$d2_cap),
    main_depth_t0 = c(cfg$depths$main[["t0"]], typical$depth_t0), main_depth_t1 = c(cfg$depths$main[["t1"]], typical$depth_t1))
  same <- vapply(pairs, function(p) isTRUE(all.equal(as.numeric(p[1]), as.numeric(p[2]), tolerance = 0)), logical(1))
  l <- dl_landscapes()
  classes_ok <- identical(l$wavelength_class, dev$wavelength_class) && identical(l$wavelength, dev$wavelength)
  seeds_ok <- identical(l$landscape_seed, 93001:93015)
  disjoint <- !any(l$landscape_seed %in% b$landscapes$landscape_seed)
  check_result(all(same) && classes_ok && seeds_ok && disjoint,
    sprintf("%d shared constants compared, %d differ%s", length(same), sum(!same),
            if (any(!same)) paste0(": ", paste(names(same)[!same], collapse = ", ")) else ""),
    sprintf("wavelength classes of drv_L01-L15 equal the benchmark's dev classes: %s", classes_ok),
    sprintf("landscape seeds 93001-93015: %s; none used by the benchmark: %s", seeds_ok, disjoint))
}

# ---- C1 --------------------------------------------------------------------

# One run of the benchmark's stt_abm_cpp() or of dl_abm_cpp(), from the diploid
# founder to day 200, recorded every 20 days; returns sorted snapshots.
c1_run <- function(fun, centroids, wavelength, seed, driver = NULL, trace_every = NULL) {
  founder <- dl_founder(cfg)
  steps <- seq(0L, 2000L, by = 200L)
  args <- list(initial_karyotypes = matrix(rep(2L, 22L), nrow = 1L), initial_counts = as.numeric(founder),
               centroids = centroids, wavelength = wavelength, beta = cfg$beta, delta_t = cfg$abm$delta_t,
               n_steps = 2000L, record_steps = steps, max_population = cfg$abm$max_pop,
               culling_survival = cfg$abm$culling_survival, min_cn = cfg$abm$min_cn, max_cn = cfg$abm$max_cn,
               seed = seed)
  if (!is.null(trace_every)) args <- c(args, dl_driver_args(driver), list(trace_every = trace_every))
  raw <- do.call(fun, args)
  list(snapshots = raw_snapshots(raw, steps), trace = raw$trace)
}

# C1: no driver gives exactly the benchmark's counts; so does shape "step"
# with m = 1 (the multiplier is exp(0) = 1) with the daily trace switched on.
c1_identical <- function() {
  bench <- new.env()
  cache <- file.path(study, "build", "cpp_cache_bench")
  dir.create(cache, showWarnings = FALSE, recursive = TRUE)
  Rcpp::sourceCpp(file.path(dl_repo_dir(), "benchmark", "sparse_two_timepoint", "abm.cpp"), cacheDir = cache, env = bench)
  step_m1 <- list(chr = c(3L, 7L, 11L), dir = c(1L, -1L, 1L), ref = c(2L, 3L, 2L), m = 1, shape = "step")
  rows <- list()
  for (id in c("drv_L01", "drv_L07", "drv_L13")) {
    landscape <- dl_landscape_row(id)
    centroids <- dl_centroids(landscape)
    for (rep in 1:2) {
      seed <- dl_seed(paste("check_c1", id, rep, sep = "|"))
      reference <- c1_run(bench$stt_abm_cpp, centroids, landscape$wavelength, seed)
      none <- c1_run(dl_abm_cpp, centroids, landscape$wavelength, seed, NULL, 0L)
      step <- c1_run(dl_abm_cpp, centroids, landscape$wavelength, seed, step_m1, 10L)
      note_trace(step$trace, paste("C1", id, rep, "step m=1"))
      rows[[length(rows) + 1L]] <- data.frame(
        landscape = id, seed_rep = rep,
        none_identical = all(mapply(identical, reference$snapshots, none$snapshots)),
        step_m1_identical = all(mapply(identical, reference$snapshots, step$snapshots)),
        final_cells = sum(reference$snapshots[[11L]]), final_clones = length(reference$snapshots[[11L]]),
        stringsAsFactors = FALSE)
    }
  }
  table <- do.call(rbind, rows)
  check_result(all(table$none_identical) && all(table$step_m1_identical),
    "6 runs (3 landscapes x 2 seeds), founder to day 200, recorded every 20 days (11 snapshots each); identical() on sorted named vectors",
    capture.output(print(table, row.names = FALSE)))
}

# ---- C2 --------------------------------------------------------------------

# Largest absolute difference between dl_fitness() (R) and dl_fitness_cpp() on
# random karyotypes in [1, 8]^22 for one driver setting.
c2_setting <- function(karyotypes, centroids, wavelength, driver) {
  a <- dl_fitness(karyotypes, centroids, wavelength, driver)
  args <- dl_driver_args(driver)
  mode(karyotypes) <- "integer"
  b <- do.call(dl_fitness_cpp, c(list(karyotypes, centroids, wavelength), args))
  max(abs(a - b))
}

c2_fitness <- function() {
  landscape <- dl_landscape_row("drv_L01")
  centroids <- dl_centroids(landscape)
  dl_set_seed(dl_seed("check_c2"))
  karyotypes <- matrix(sample.int(8L, 10000L * 22L, replace = TRUE), ncol = 22L)
  settings <- list(
    "no driver" = NULL,
    "step x2, one driver" = list(chr = 5L, dir = -1L, ref = 3L, m = 2, shape = "step"),
    "step x1.3, three drivers" = list(chr = c(2L, 9L, 17L), dir = c(1L, -1L, 1L), ref = c(2L, 3L, 2L), m = 1.3, shape = "step"),
    "linear x1.1, one driver" = list(chr = 12L, dir = 1L, ref = 2L, m = 1.1, shape = "linear"))
  worst <- vapply(settings, function(d) c2_setting(karyotypes, centroids, landscape$wavelength, d), numeric(1))
  check_result(all(worst <= 1e-12), "10,000 random karyotypes, landscape drv_L01; largest |R - C++| per setting:",
               sprintf("%-26s %.3g", names(worst), worst),
               sprintf("fitness range of the sample (R, step x2): %.3f to %.3f",
                       min(dl_fitness(karyotypes, centroids, landscape$wavelength, settings[[2]])),
                       max(dl_fitness(karyotypes, centroids, landscape$wavelength, settings[[2]]))))
}

# ---- C3 --------------------------------------------------------------------

# Driver multiplier of each row (fitness with the driver / fitness without),
# from the R function and from the C++ function.
c3_multipliers <- function(karyotypes, centroids, wavelength, driver) {
  mode(karyotypes) <- "integer"
  without <- do.call(dl_fitness_cpp, c(list(karyotypes, centroids, wavelength), dl_driver_args(NULL)))
  with <- do.call(dl_fitness_cpp, c(list(karyotypes, centroids, wavelength), dl_driver_args(driver)))
  list(r = dl_fitness(karyotypes, centroids, wavelength, driver) / dl_fitness(karyotypes, centroids, wavelength, NULL),
       cpp = with / without)
}

# Largest deviation of the one-step multiplier ratios from the expected ones,
# over `n_base` random karyotypes, for one shape, effect, direction and reference.
c3_case <- function(centroids, wavelength, shape, m, dir, ref, chr, n_base = 40L) {
  worst <- c(r = 0, cpp = 0)
  for (b in seq_len(n_base)) {
    base <- sample.int(6L, 22L, replace = TRUE) + 1L
    ks <- t(vapply(1:8, function(v) { base[chr] <- v; base }, integer(22)))   # chromosome chr runs 1..8
    mult <- c3_multipliers(ks, centroids, wavelength, list(chr = chr, dir = dir, ref = ref, m = m, shape = shape))
    u <- dir * (1:8 - ref)
    for (which in c("r", "cpp")) {
      by_u <- mult[[which]][order(u)]          # multiplier ordered by increasing u
      u_sorted <- sort(u)
      ratio <- by_u[-1L] / by_u[-8L]           # step from u to u + 1
      expected <- if (shape == "step") ifelse(u_sorted[-8L] == 0, m, 1) else rep(m, 7L)
      worst[[which]] <- max(worst[[which]], abs(ratio - expected))
    }
  }
  worst
}

c3_steps <- function() {
  landscape <- dl_landscape_row("drv_L07")
  centroids <- dl_centroids(landscape)
  dl_set_seed(dl_seed("check_c3"))
  cases <- expand.grid(shape = c("step", "linear"), m = c(1.1, 2), dir = c(1L, -1L), ref = c(3L, 5L), stringsAsFactors = FALSE)
  worst <- t(vapply(seq_len(nrow(cases)), function(i) with(cases[i, ], c3_case(centroids, landscape$wavelength, shape, m, dir, ref, chr = 4L)),
                    numeric(2)))
  cases$worst_R <- worst[, 1]; cases$worst_cpp <- worst[, 2]
  check_result(all(worst <= 1e-12),
    "ratio of the driver multiplier at u + 1 to that at u, u over every copy number 1-8 of one chromosome, 40 random backgrounds per case",
    "step: expected m for u 0 -> 1, 1 for all other steps (u -1 -> 0, 1 -> 2, ...); linear: m for every step in the favoured direction (1/m against it)",
    "largest deviation per case (R and C++), tolerance 1e-12:",
    capture.output(print(cases, row.names = FALSE, digits = 3)))
}
