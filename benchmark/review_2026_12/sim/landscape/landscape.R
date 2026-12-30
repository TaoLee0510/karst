# Landscape families of round review_2026_12 (sim/README.md, "Landscape
# families"). A landscape is an R list; rv_landscape_for_cpp() turns it into
# what sim/landscape/landscape.h reads, so that the simulators and the scoring
# evaluate fitness with one piece of code (landscape_eval.cpp).
#
# Families:
#   G  Gaussian random field (the ALFA-K simulations' landscape)
#   A  additive optimum
#   E  pairwise epistasis (the A form plus sparse interactions)
#   D  dosage balance with favoured events and lethal monosomies
#   N  flat
# Every family except G is scaled from the truth alone, before any fit, so
# that the founder's fitness and the spread of its one-step effects equal
# those of GRF landscapes at wavelength 0.8 (rv_family_targets()). The
# constants are written to data/sim/design/family_targets.tsv by
# sim/design/10_design.R and never changed afterwards.

rv_family_code <- c(G = 0L, A = 1L, E = 2L, D = 3L, N = 4L)

# Relative gene content of chromosomes 1-22, used as weights in A, E and D:
# approximate numbers of protein-coding genes (Ensembl, GRCh38), rounded to
# tens. Only their ratios matter; they are scaled to a mean of 1.
rv_gene_weights <- function() {
  genes <- c(2050, 1300, 1080, 750, 880, 1040, 990, 680, 790, 730, 1300,
             1030, 320, 610, 610, 870, 1190, 270, 1470, 540, 230, 490)
  genes / mean(genes)
}

# Chromosome lengths 1-22 in Mb (GRCh38), for missegregation rates that
# follow chromosome length (set U3).
rv_chromosome_length_mb <- function() {
  c(248.96, 242.19, 198.30, 190.21, 181.54, 170.81, 159.35, 145.14, 138.39,
    133.80, 135.09, 133.28, 114.36, 107.04, 101.99, 90.34, 83.26, 80.37,
    58.62, 64.44, 46.71, 50.82)
}

rv_parse_karyotypes <- function(labels) {
  parts <- strsplit(as.character(labels), ".", fixed = TRUE)
  n <- lengths(parts)
  if (length(unique(n)) != 1L) stop("Karyotype labels have inconsistent dimensions.", call. = FALSE)
  matrix(as.integer(unlist(parts, use.names = FALSE)), ncol = n[[1L]], byrow = TRUE,
         dimnames = list(as.character(labels), NULL))
}

rv_format_karyotypes <- function(karyotypes) {
  do.call(paste, c(as.data.frame(as.matrix(karyotypes)), sep = "."))
}

# The one-step neighbours (one copy more or fewer of one chromosome) of k.
rv_one_step <- function(k) {
  n <- length(k)
  rbind(t(vapply(seq_len(n), function(c) { x <- k; x[c] <- x[c] + 1L; x }, integer(n))),
        t(vapply(seq_len(n), function(c) { x <- k; x[c] <- x[c] - 1L; x }, integer(n))))
}

# GRF fitness in R, as the own benchmark's stt_grf_fitness (used only to draw
# centroids; the truth comes from landscape.h).
rv_grf_fitness_r <- function(karyotypes, centroids, wavelength) {
  karyotypes <- as.matrix(karyotypes)
  squared <- outer(rowSums(karyotypes^2), rowSums(centroids^2), "+") - 2 * karyotypes %*% t(centroids)
  rowSums(sin(sqrt(pmax(squared, 0)) / wavelength)) / (pi * sqrt(nrow(centroids)))
}

# Centroids drawn as the ALFA-K simulations and the own benchmark draw them:
# 10 waves, coordinates -10..20, redrawn until the founder's fitness > 0.4.
rv_grf_centroids <- function(seed, wavelength, n_chr = 22L, n_waves = 10L, founder_cn = 2L,
                             min_founder_fitness = 0.4) {
  set.seed(seed)
  founder <- rep(founder_cn, n_chr)
  repeat {
    centroids <- matrix(sample((-10):20, n_waves * n_chr, replace = TRUE), nrow = n_waves, byrow = TRUE)
    if (rv_grf_fitness_r(matrix(founder, nrow = 1L), centroids, wavelength) > min_founder_fitness) return(centroids)
  }
}

rv_landscape_empty <- function(family, n_chr) {
  list(family = family, n_chr = n_chr, centroids = matrix(numeric(0), 0L, n_chr), lambda = 1,
       f0 = 0, scale = 0, optimum = rep(2, n_chr), weight = rep(1, n_chr), bonus = rep(0, n_chr),
       pair_i = integer(0), pair_j = integer(0), pair_b = numeric(0), min_cn = integer(0))
}

# The list landscape.h reads. grf_style: 1 for alfak's ABM, 0 for KARST's
# (only the GRF's last floating-point digit depends on it).
rv_landscape_for_cpp <- function(landscape, grf_style) {
  x <- landscape
  list(family = unname(rv_family_code[[x$family]]),
       centroids = matrix(as.numeric(x$centroids), nrow = nrow(x$centroids)),
       lambda = as.numeric(x$lambda), grf_style = as.integer(grf_style),
       f0 = as.numeric(x$f0), scale = as.numeric(x$scale),
       optimum = as.numeric(x$optimum), weight = as.numeric(x$weight), bonus = as.numeric(x$bonus),
       pair_i = as.integer(x$pair_i) - 1L, pair_j = as.integer(x$pair_j) - 1L, pair_b = as.numeric(x$pair_b),
       min_cn = as.integer(x$min_cn))
}

# Truth: fitness of karyotypes (matrix or labels) under a landscape, as the
# simulator `grf_style` sees it. Needs rv_load_landscape_eval().
rv_fitness <- function(landscape, karyotypes, grf_style = 0L) {
  if (is.character(karyotypes)) karyotypes <- rv_parse_karyotypes(karyotypes)
  k <- matrix(as.integer(karyotypes), nrow = nrow(as.matrix(karyotypes)))
  rv_landscape_fitness_cpp(rv_landscape_for_cpp(landscape, grf_style), k)
}

rv_viable <- function(landscape, karyotypes) {
  if (is.character(karyotypes)) karyotypes <- rv_parse_karyotypes(karyotypes)
  k <- matrix(as.integer(karyotypes), nrow = nrow(as.matrix(karyotypes)))
  rv_landscape_viable_cpp(rv_landscape_for_cpp(landscape, 0L), k)
}

# --- Targets from GRF at wavelength 0.8 -------------------------------------

# The founder's fitness and the standard deviation of its 44 one-step effects
# over `n` GRF landscapes at `wavelength` (median over landscapes).
rv_family_targets <- function(n = 200L, wavelength = 0.8, seed = 20261201L, n_chr = 22L) {
  founder <- rep(2L, n_chr)
  steps <- rv_one_step(founder)
  rows <- lapply(seq_len(n), function(i) {
    cen <- rv_grf_centroids(seed + i, wavelength, n_chr)
    f0 <- rv_grf_fitness_r(matrix(founder, nrow = 1L), cen, wavelength)
    f1 <- rv_grf_fitness_r(steps, cen, wavelength)
    data.frame(founder_fitness = f0, one_step_sd = stats::sd(f1 - f0),
               one_step_abs = stats::median(abs(f1 - f0)))
  })
  rows <- do.call(rbind, rows)
  data.frame(wavelength = wavelength, n_landscapes = n, seed = seed,
             founder_fitness = stats::median(rows$founder_fitness),
             one_step_sd = stats::median(rows$one_step_sd),
             one_step_abs = stats::median(rows$one_step_abs))
}

# Standard deviation of the founder's one-step effects under a landscape.
rv_one_step_sd <- function(landscape, n_chr = 22L) {
  founder <- rep(2L, n_chr)
  f <- rv_fitness(landscape, rbind(founder, rv_one_step(founder)))
  stats::sd(f[-1L] - f[1L])
}

# --- Families -----------------------------------------------------------------

rv_landscape_grf <- function(seed, wavelength, n_chr = 22L) {
  x <- rv_landscape_empty("G", n_chr)
  x$centroids <- rv_grf_centroids(seed, wavelength, n_chr)
  x$lambda <- wavelength
  x
}

# A: optimum `n_changes` copy changes from the diploid founder (distinct
# chromosomes, gain or loss with equal probability); f0 puts the founder at
# targets$founder_fitness; `scale` gives the founder's one-step effects the
# targets' spread.
rv_landscape_additive <- function(seed, n_changes, targets, n_chr = 22L) {
  set.seed(seed)
  x <- rv_landscape_empty("A", n_chr)
  x$weight <- rv_gene_weights()[seq_len(n_chr)]
  changed <- sample.int(n_chr, n_changes)
  x$optimum[changed] <- 2 + sample(c(-1, 1), n_changes, replace = TRUE)
  rv_scale_to_targets(x, targets)
}

# E: the A form with an optimum 3 copy changes away, plus `n_pairs`
# interactions b (k_i - 2)(k_j - 2) of random sign and size equal to the
# median absolute one-step effect of the target (one-step effects at the
# founder are additive only; the interactions act from two steps on).
rv_landscape_epistatic <- function(seed, n_pairs, targets, n_chr = 22L) {
  x <- rv_landscape_additive(seed, 3L, targets, n_chr)
  x$family <- "E"
  set.seed(seed + 1L)
  pairs <- utils::combn(n_chr, 2L)
  chosen <- pairs[, sample.int(ncol(pairs), n_pairs), drop = FALSE]
  x$pair_i <- chosen[1L, ]
  x$pair_j <- chosen[2L, ]
  x$pair_b <- sample(c(-1, 1), n_pairs, replace = TRUE) * targets$one_step_abs
  x
}

# D: imbalance cost of each chromosome's dosage relative to the weighted mean
# ploidy, four favoured events (two gains, two losses, each worth the target's
# median absolute one-step effect), and five chromosomes whose monosomy is
# lethal. `strength` "weak" or "strong": the imbalance cost of one gain of a
# chromosome of average weight is 0.5 or 2 times the target's one-step sd.
rv_landscape_dosage <- function(seed, strength, targets, n_chr = 22L) {
  set.seed(seed)
  x <- rv_landscape_empty("D", n_chr)
  x$weight <- rv_gene_weights()[seq_len(n_chr)]
  # one extra copy of a chromosome of weight 1 on a diploid background:
  # ploidy p = 2 + 1 / n, its relative dosage 3 / p - 1, imbalance
  # (3 / p - 1)^2 + (n - 1) (2 / p - 1)^2
  p <- 2 + 1 / n_chr
  rel_gain <- 3 / p - 1
  unit <- rel_gain^2 + (n_chr - 1) * (2 / p - 1)^2
  favoured <- sample.int(n_chr, 4L)
  x$bonus[favoured] <- c(1, 1, -1, -1) * targets$one_step_abs / rel_gain
  lethal <- sample(setdiff(seq_len(n_chr), favoured), 5L)
  x$min_cn <- rep(1L, n_chr)
  x$min_cn[lethal] <- 2L
  multiple <- c(weak = 0.5, strong = 2)[[strength]]
  x$scale <- multiple * targets$one_step_sd / unit
  founder <- rep(2L, n_chr)
  x$f0 <- 0
  x$f0 <- targets$founder_fitness - rv_fitness(x, matrix(founder, nrow = 1L))
  x
}

rv_landscape_flat <- function(targets, n_chr = 22L) {
  x <- rv_landscape_empty("N", n_chr)
  x$f0 <- targets$founder_fitness
  x
}

# Scale an A or E landscape: `scale` so that the founder's one-step effects
# have the targets' sd, then f0 so that the founder has the target fitness.
rv_scale_to_targets <- function(x, targets) {
  founder <- rep(2L, x$n_chr)
  x$scale <- 1
  x$f0 <- 0
  x$scale <- targets$one_step_sd / rv_one_step_sd(x, x$n_chr)
  x$f0 <- 0
  x$f0 <- targets$founder_fitness - rv_fitness(x, matrix(founder, nrow = 1L))
  x
}

rv_landscape_new <- function(family, level, seed, targets, n_chr = 22L) {
  switch(family,
         G = rv_landscape_grf(seed, as.numeric(level), n_chr),
         A = rv_landscape_additive(seed, as.integer(level), targets, n_chr),
         E = rv_landscape_epistatic(seed, as.integer(level), targets, n_chr),
         D = rv_landscape_dosage(seed, as.character(level), targets, n_chr),
         N = rv_landscape_flat(targets, n_chr),
         stop("Unknown family ", family, call. = FALSE))
}
