# Driver landscapes: seeds, landscapes, driver draw and selection, fitness.
#
# A driver landscape is the benchmark's Gaussian-random-field landscape
# (the background) times a driver term for one to three chromosomes
# (PLAN_Ver2.md, section 4). This file holds the pure R parts; the simulator
# is in src/abm_driver.cpp and R/dl_generate.R.

# ---- Paths -----------------------------------------------------------------

# The study folder: DL_STUDY, else the folder (or a parent of the working
# directory) that holds PLAN_Ver2.md.
dl_study_dir <- function() {
  env <- Sys.getenv("DL_STUDY", "")
  if (nzchar(env)) return(normalizePath(env, mustWork = TRUE))
  here <- normalizePath(getwd(), mustWork = TRUE)
  repeat {
    if (file.exists(file.path(here, "PLAN_Ver2.md"))) return(here)
    parent <- dirname(here)
    if (identical(parent, here)) stop("Cannot find the study folder; set DL_STUDY.", call. = FALSE)
    here <- parent
  }
}

# The karst repository: DL_REPO, else two levels above the study folder
# (REPO/dev/<study>).
dl_repo_dir <- function() {
  env <- Sys.getenv("DL_REPO", "")
  if (nzchar(env)) return(normalizePath(env, mustWork = TRUE))
  normalizePath(file.path(dl_study_dir(), "..", ".."), mustWork = TRUE)
}

# Benchmark helpers, sourced (never edited): stt_parse_karyotypes(),
# stt_format_karyotypes(), stt_generate_centroids(), stt_grf_fitness(),
# stt_effective_growth_rate() and stt_scoring_nodes().
dl_source_benchmark <- function() {
  bench <- file.path(dl_repo_dir(), "benchmark", "sparse_two_timepoint")
  source(file.path(bench, "landscape.R"), local = FALSE)
  source(file.path(bench, "score.R"), local = FALSE)
  invisible(TRUE)
}
dl_source_benchmark()

# ---- Seeds -----------------------------------------------------------------

# 31-bit seed of a key: the first 8 hex digits of SHA-256 of
# "driver_landscape|<key>", modulo 2147483647. Same construction as
# rc_seed_of() of benchmark_rc, with another prefix. Keys hold no path.
dl_seed <- function(key) {
  text <- enc2utf8(paste("driver_landscape", key, sep = "|"))
  hash <- digest::digest(text, algo = "sha256", serialize = FALSE)
  value <- strtoi(substr(hash, 1L, 4L), 16L) * 65536 + strtoi(substr(hash, 5L, 8L), 16L)
  as.integer(value %% 2147483647)
}

# Set the R random state from an integer seed, with the generator fixed.
dl_set_seed <- function(seed) {
  RNGkind("Mersenne-Twister", "Inversion", "Rejection")
  set.seed(seed)
}

# ---- Landscapes ------------------------------------------------------------

# The 15 landscapes: 3 per wavelength class, in the benchmark's class order.
dl_landscapes <- function() {
  classes <- data.frame(wavelength_class = c("w0.4", "w0.8", "w1.2", "w1.6", "w0.2"),
                        wavelength = c(0.4, 0.8, 1.2, 1.6, 0.2), stringsAsFactors = FALSE)
  grid <- classes[rep(seq_len(nrow(classes)), each = 3L), ]
  index <- seq_len(nrow(grid))
  data.frame(landscape_id = sprintf("drv_L%02d", index),
             wavelength_class = grid$wavelength_class, wavelength = grid$wavelength,
             landscape_seed = 93000L + index, stringsAsFactors = FALSE, row.names = NULL)
}

# One row of dl_landscapes() by id.
dl_landscape_row <- function(landscape_id) {
  all <- dl_landscapes()
  all[all$landscape_id == landscape_id, , drop = FALSE]
}

# GRF centroids exactly as stt_generate_truth() makes them: seed with the
# landscape seed, then draw until the diploid founder divides fast enough.
dl_centroids <- function(landscape) {
  dl_set_seed(landscape$landscape_seed)
  stt_generate_centroids(rep(2L, 22L), 10L, landscape$wavelength)
}

# ---- Driver draw and selection --------------------------------------------

# The random order of the 22 chromosomes and a direction for each, drawn once
# per landscape and used by both timings. dir[c] is the direction of
# chromosome c (not of the c-th chromosome in the order). The key
# paste(id, "drivers") is the brief's literal text.
dl_driver_draw <- function(landscape_id) {
  dl_set_seed(dl_seed(paste(landscape_id, "drivers")))
  order <- sample.int(22L)
  dir <- sample(c(-1L, 1L), 22L, replace = TRUE)
  list(landscape_id = landscape_id, order = order, dir = dir)
}

# Cell-weighted modal copy number of each chromosome; a tie goes to the lower
# copy number. `population` is a named count vector (names are karyotype
# labels).
dl_reference <- function(population) {
  karyotypes <- stt_parse_karyotypes(names(population))
  vapply(seq_len(ncol(karyotypes)), function(chr) {
    weight_by_cn <- tapply(as.numeric(population), karyotypes[, chr], sum)
    as.integer(names(weight_by_cn)[which.max(weight_by_cn)])  # first maximum = lowest copy number
  }, integer(1))
}

# Fraction of cells of `population` in the favoured state of one chromosome
# (u >= 1 for direction `dir` and reference `ref`).
dl_favoured_fraction <- function(population, chr, dir, ref) {
  karyotypes <- stt_parse_karyotypes(names(population))
  sum(as.numeric(population)[dir * (karyotypes[, chr] - ref) >= 1]) / sum(population)
}

# Why a chromosome with direction `dir` is not valid, or NA when it is valid
# (PLAN_Ver2.md, section 5.2): the favoured state ref + dir must lie in
# [1, 8]; in timing "a" less than `max_fraction` of the cells may already be
# in it.
dl_driver_problem <- function(chr, dir, ref, timing, population, max_fraction, min_cn, max_cn) {
  favoured_cn <- ref[chr] + dir
  if (favoured_cn < min_cn || favoured_cn > max_cn) return("favoured state outside [1, 8]")
  if (identical(timing, "a")) {
    fraction <- dl_favoured_fraction(population, chr, dir, ref[chr])
    if (fraction >= max_fraction) return(sprintf("favoured fraction %.3f >= %.2f", fraction, max_fraction))
  }
  NA_character_
}

# The first three valid chromosomes of the draw's order (section 5.2). Each
# is tried with its drawn direction, then with the flipped one; if neither is
# valid it is skipped and recorded. `ref` has one entry per chromosome;
# `population` (the day-1440 population) is needed for timing "a" only.
dl_select_drivers <- function(draw, ref, timing, population = NULL, n_drivers = 3L,
                              max_fraction = 0.10, min_cn = 1L, max_cn = 8L) {
  if (identical(timing, "a") && is.null(population)) stop("Timing a needs the day-1440 population.", call. = FALSE)
  chosen <- data.frame(chr = integer(), dir = integer(), ref = integer())
  skipped <- data.frame(chromosome = integer(), reason = character(), stringsAsFactors = FALSE)
  for (chr in draw$order) {
    if (nrow(chosen) >= n_drivers) break
    dir <- draw$dir[chr]
    problem <- dl_driver_problem(chr, dir, ref, timing, population, max_fraction, min_cn, max_cn)
    if (is.na(problem)) {
      chosen[nrow(chosen) + 1L, ] <- list(chr, dir, ref[chr])
      next
    }
    flipped <- dl_driver_problem(chr, -dir, ref, timing, population, max_fraction, min_cn, max_cn)
    if (is.na(flipped)) {
      chosen[nrow(chosen) + 1L, ] <- list(chr, -dir, ref[chr])
    } else {
      skipped[nrow(skipped) + 1L, ] <- list(chr, paste0("dir ", dir, ": ", problem, "; dir ", -dir, ": ", flipped))
    }
  }
  list(chr = chosen$chr, dir = chosen$dir, ref = chosen$ref, skipped = skipped)
}

# The drivers c1-c3 of a landscape for a timing: the one function W0.4 calls.
# Timing (b): reference copy number = the founder's (2) for every chromosome,
# no population needed. Timing (a): reference = cell-weighted mode of the
# day-1440 `background` population (ties: lower copy number), and a favoured
# fraction below `max_fraction_a` in that population. Returns the list of
# dl_select_drivers() (chr, dir, ref, skipped).
dl_drivers <- function(landscape_id, timing, background = NULL, cfg = dl_config()) {
  draw <- dl_driver_draw(landscape_id)
  if (identical(timing, "b")) {
    if (!is.null(background)) stop("Timing b takes no background population (the reference is 2).", call. = FALSE)
    return(dl_select_drivers(draw, rep(as.integer(cfg$founder_cn), cfg$n_chr), "b", n_drivers = 3L,
                             min_cn = cfg$abm$min_cn, max_cn = cfg$abm$max_cn))
  }
  if (!identical(timing, "a")) stop("Timing must be \"a\" or \"b\".", call. = FALSE)
  if (is.null(background)) stop("Timing a needs the day-1440 background population.", call. = FALSE)
  dl_select_drivers(draw, dl_reference(background), "a", background, n_drivers = 3L,
                    max_fraction = cfg$max_fraction_a, min_cn = cfg$abm$min_cn, max_cn = cfg$abm$max_cn)
}

# ---- Fitness ---------------------------------------------------------------

# Driver multiplier exp(s * sum_c h(u_c)) of each karyotype row; 1 without a
# driver or with shape "none". `driver` is NULL or list(chr, dir, ref, m, shape).
dl_driver_multiplier <- function(karyotypes, driver) {
  if (is.null(driver) || identical(driver$shape, "none") || length(driver$chr) == 0L) {
    return(rep(1, nrow(karyotypes)))
  }
  h_sum <- numeric(nrow(karyotypes))
  for (i in seq_along(driver$chr)) {
    u <- driver$dir[[i]] * (karyotypes[, driver$chr[[i]]] - driver$ref[[i]])
    h_sum <- h_sum + switch(driver$shape, step = as.numeric(u >= 1), linear = as.numeric(u),
                            stop("Unknown driver shape.", call. = FALSE))
  }
  exp(log(driver$m) * h_sum)
}

# R version of the simulator's fitness: background GRF times the driver
# multiplier. `karyotypes` is a matrix or a vector of labels.
dl_fitness <- function(karyotypes, centroids, wavelength, driver = NULL) {
  if (is.character(karyotypes)) karyotypes <- stt_parse_karyotypes(karyotypes)
  karyotypes <- as.matrix(karyotypes)
  background <- stt_grf_fitness(karyotypes, centroids, wavelength)
  if (is.null(driver) || identical(driver$shape, "none") || length(driver$chr) == 0L) return(as.numeric(background))
  as.numeric(background * dl_driver_multiplier(karyotypes, driver))
}

# True effective growth rate (what the simulated counts follow) of each row.
dl_true_rate <- function(karyotypes, centroids, wavelength, driver = NULL, abm_delta_t = 0.1) {
  stt_effective_growth_rate(dl_fitness(karyotypes, centroids, wavelength, driver), abm_delta_t)
}

# Logical matrix (karyotype x driver): is the karyotype in the favoured state
# (u >= 1) of that driver? Works for any driver list, also one with shape
# "none" (a control keeps c1-c3 for bookkeeping).
dl_favoured <- function(karyotypes, driver) {
  if (is.character(karyotypes)) karyotypes <- stt_parse_karyotypes(karyotypes)
  karyotypes <- as.matrix(karyotypes)
  out <- matrix(FALSE, nrow(karyotypes), length(driver$chr),
                dimnames = list(rownames(karyotypes), paste0("c", seq_along(driver$chr))))
  for (i in seq_along(driver$chr)) {
    out[, i] <- driver$dir[[i]] * (karyotypes[, driver$chr[[i]]] - driver$ref[[i]]) >= 1
  }
  out
}

# Partners of karyotypes across a favoured step. For each karyotype and driver
# chromosome: u == 0 -> partner k + dir * e_c; u == 1 -> partner k - dir * e_c;
# otherwise none. Partners outside [min_cn, max_cn] are dropped. Returns a data
# frame with columns from, to (labels) and chromosome.
dl_favoured_partners <- function(labels, chr, dir, ref, min_cn = 1L, max_cn = 8L) {
  empty <- data.frame(from = character(), to = character(), chromosome = integer(), stringsAsFactors = FALSE)
  if (!length(labels) || !length(chr)) return(empty)
  karyotypes <- stt_parse_karyotypes(labels)
  parts <- lapply(seq_along(chr), function(i) {
    u <- dir[[i]] * (karyotypes[, chr[[i]]] - ref[[i]])
    move <- ifelse(u == 0, dir[[i]], ifelse(u == 1, -dir[[i]], 0))
    keep <- which(move != 0 & karyotypes[, chr[[i]]] + move >= min_cn & karyotypes[, chr[[i]]] + move <= max_cn)
    if (!length(keep)) return(empty)
    moved <- karyotypes[keep, , drop = FALSE]
    moved[, chr[[i]]] <- moved[, chr[[i]]] + move[keep]
    data.frame(from = labels[keep], to = stt_format_karyotypes(moved), chromosome = as.integer(chr[[i]]),
               stringsAsFactors = FALSE)
  })
  out <- do.call(rbind, parts)
  rownames(out) <- NULL
  out
}
