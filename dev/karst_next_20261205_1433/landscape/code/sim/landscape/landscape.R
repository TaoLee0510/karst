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
#
# Families of the review expansion (E1; Code/expansion/families/README.md),
# added without changing anything above for G, A, E, D, N:
#   P  competing peaks (Experiment A)
#   T  three-way epistasis (Experiment A)
#   K  discrete multistate NK (Experiment B, own parameter file)
#   S  limiting-subunit dosage saturation (Experiment B, own parameter file)
# plus the four reference strengths of Experiment A for A, E, D, P, T
# (rv_scale_strength, rv_landscape_at_strength).

rv_family_code <- c(G = 0L, A = 1L, E = 2L, D = 3L, N = 4L, P = 5L, T = 6L, K = 7L, S = 8L,
                    M = 9L, V = 10L)  # M, V: karst_next (C2), landscape/DEFINITION.md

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
  # karst_next (C2): the gated mixture and the driver layer carry their own
  # fields; the code below is untouched for families G ... S.
  if (x$family %in% c("M", "V")) return(rv_landscape_for_cpp_kn(x, grf_style))
  out <- list(family = unname(rv_family_code[[x$family]]),
       centroids = matrix(as.numeric(x$centroids), nrow = nrow(x$centroids)),
       lambda = as.numeric(x$lambda), grf_style = as.integer(grf_style),
       f0 = as.numeric(x$f0), scale = as.numeric(x$scale),
       optimum = as.numeric(x$optimum), weight = as.numeric(x$weight), bonus = as.numeric(x$bonus),
       pair_i = as.integer(x$pair_i) - 1L, pair_j = as.integer(x$pair_j) - 1L, pair_b = as.numeric(x$pair_b),
       min_cn = as.integer(x$min_cn))
  # Fields of the expansion's families (E1), only when the landscape has them:
  # the lists of G, A, E, D, N stay exactly as before.
  if (!is.null(x$max_cn)) out$max_cn <- as.integer(x$max_cn)
  if (!is.null(x$trip_c)) {
    out$trip_c <- as.integer(x$trip_c) - 1L  # 3 x n_triplets, by column
    out$trip_d <- as.integer(x$trip_d)
    out$trip_b <- as.numeric(x$trip_b)
  }
  if (!is.null(x$n_states)) out$n_states <- as.integer(x$n_states)
  if (!is.null(x$nk_neighbours)) {
    out$nk_nbr <- as.integer(t(x$nk_neighbours)) - 1L  # by chromosome
    out$nk_table <- as.numeric(x$nk_table)
  }
  if (!is.null(x$sub_src)) {
    out$sub_src <- as.integer(x$sub_src) - 1L
    out$sub_cx <- as.integer(x$sub_cx) - 1L
    out$cx_weight <- as.numeric(x$cx_weight)
    out$cx_demand <- as.numeric(x$cx_demand)
    out$supply <- as.numeric(x$supply)
  }
  out
}

# karst_next (C2), DEFINITION.md section 11: the list landscape.h reads for family 9 (M, gated
# mixture) and 10 (V, driver layer). The base fields are those every landscape carries; the
# components and the background are converted with the same grf_style.
rv_landscape_for_cpp_kn <- function(x, grf_style) {
  n_chr <- x$n_chr
  out <- list(family = unname(rv_family_code[[x$family]]),
              centroids = matrix(numeric(0), 0L, n_chr), lambda = 1, grf_style = as.integer(grf_style),
              f0 = 0, scale = 0, optimum = rep(2, n_chr), weight = rep(1, n_chr), bonus = rep(0, n_chr),
              pair_i = integer(0), pair_j = integer(0), pair_b = numeric(0),
              min_cn = as.integer(x$min_cn), max_cn = as.integer(x$max_cn))
  if (x$family == "M") out$mix_founder <- as.integer(x$mix_founder) else out$drv_founder <- as.integer(x$drv_founder)
  asmat <- function(m) matrix(as.numeric(m), nrow = nrow(m))
  if (x$family == "M") {
    out$mix_components <- lapply(x$components, rv_landscape_for_cpp, grf_style = grf_style)
    out$mix_amp <- as.numeric(x$amp)
    out$mix_gate <- as.integer(x$gate_code)
    out$mix_gate_centroids <- if (x$gate_code == 2L) lapply(x$gate_centroids, asmat) else list()
    out$mix_gate_lambda <- as.numeric(x$gate_lambda)
    out$mix_tau <- as.numeric(x$tau)
    out$mix_eta <- as.numeric(x$eta)
    out$mix_height_centroids <- if (x$eta != 0) asmat(x$height_centroids) else matrix(numeric(0), 0L, n_chr)
    out$mix_height_lambda <- as.numeric(x$height_lambda)
    out$mix_c <- as.numeric(x$c)
  } else {
    out$drv_background <- rv_landscape_for_cpp(x$background, grf_style)
    out$drv_chr <- as.integer(x$drv_chr) - 1L
    out$drv_dir <- as.integer(x$drv_dir)
    out$drv_mult <- as.numeric(x$drv_mult)
    out$drv_ctx <- as.integer(x$drv_ctx)
    out$drv_ctx_source <- as.integer(x$drv_ctx_source)
    out$drv_ctx_centroids <- if (x$drv_ctx_source == 2L) lapply(x$ctx_centroids, asmat) else list()
    out$drv_ctx_lambda <- as.numeric(x$ctx_lambda)
    out$drv_iso_threshold <- as.numeric(x$iso_threshold)
    out$drv_iso_seed <- as.integer(x$iso_seed)
    out$drv_iso_mult <- as.numeric(x$iso_mult)
  }
  out
}

# Truth labels from the C++ code (karst_next, DEFINITION.md section 8 and 11): per karyotype
# fitness, background, weights, dominant component, height, multiplier, active events and the
# isolated state. Needs rv_load_simulators() (or the landscape evaluator).
rv_landscape_parts <- function(landscape, karyotypes, grf_style = 0L) {
  if (is.character(karyotypes)) karyotypes <- rv_parse_karyotypes(karyotypes)
  k <- matrix(as.integer(karyotypes), nrow = nrow(as.matrix(karyotypes)))
  rv_landscape_parts_cpp(rv_landscape_for_cpp(landscape, grf_style), k)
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

# `params`: the parameter list of an Experiment B family (K, S), read with
# rv_read_family_params(); not used by the other families.
rv_landscape_new <- function(family, level, seed, targets, n_chr = 22L, params = NULL) {
  switch(family,
         G = rv_landscape_grf(seed, as.numeric(level), n_chr),
         A = rv_landscape_additive(seed, as.integer(level), targets, n_chr),
         E = rv_landscape_epistatic(seed, as.integer(level), targets, n_chr),
         D = rv_landscape_dosage(seed, as.character(level), targets, n_chr),
         N = rv_landscape_flat(targets, n_chr),
         P = rv_landscape_peaks(seed, as.character(level), targets, n_chr),
         T = rv_landscape_threeway(seed, as.integer(level), targets, n_chr),
         K = rv_landscape_nk(seed, as.integer(sub("^k", "", level)), params, n_chr),
         S = rv_landscape_subunit(seed, as.character(level), params, n_chr),
         stop("Unknown family ", family, call. = FALSE))
}

# --- Review expansion (E1): Experiment A ------------------------------------
# Native GRF conditions are family G as in U0 (centroids drawn per wavelength,
# rv_landscape_grf): Tao, 2026-12-03, in place of one centroid set for all
# four wavelengths (Code/expansion/families/README.md).

# P, competing peaks. Two peaks, each `distance` single-copy changes from the
# diploid founder (distinct chromosomes, gain or loss with equal probability).
# "near": the peaks share `shared` = 2 of their changes (separation 4 copy
# changes); "far": they share none (separation 8). Fitness
# f0 + h * sum over the two peaks of exp(-|k - peak|^2 / (2 width^2)), width
# 1.25 copy changes; h and f0 from the targets as for A (the founder's
# fitness and the sd of its 44 one-step effects). Every landscape of a level
# is the same up to chromosome labels and directions, so the peak height, the
# width and the valley are fixed per level. rv_peaks_geometry() verifies the
# valley and the access to both peaks; the constructor stops if either fails.
rv_peaks_design <- list(distance = 4L, shared = c(near = 2L, far = 0L), width = 1.25)

rv_landscape_peaks <- function(seed, separation, targets, n_chr = 22L) {
  d <- rv_peaks_design
  if (!separation %in% names(d$shared)) stop("Unknown peak separation ", separation, call. = FALSE)
  shared <- d$shared[[separation]]
  own <- d$distance - shared
  set.seed(seed)
  x <- rv_landscape_empty("P", n_chr)
  chosen <- sample.int(n_chr, shared + 2L * own)
  direction <- sample(c(-1, 1), shared + 2L * own, replace = TRUE)
  in_1 <- c(seq_len(shared), shared + seq_len(own))
  in_2 <- c(seq_len(shared), shared + own + seq_len(own))
  peak_1 <- peak_2 <- rep(2, n_chr)
  peak_1[chosen[in_1]] <- 2 + direction[in_1]
  peak_2[chosen[in_2]] <- 2 + direction[in_2]
  x$centroids <- rbind(peak_1, peak_2, deparse.level = 0L)
  x$lambda <- d$width
  x$peak_separation <- separation
  x <- rv_scale_to_targets(x, targets)
  geo <- rv_peaks_geometry(x)
  if (!geo$valley_depth > 0 || !geo$accessible || !geo$local_maxima)
    stop("Competing peaks (seed ", seed, "): valley or access not verified.", call. = FALSE)
  x$valley_depth <- geo$valley_depth
  x
}

# The geometry of a competing-peaks landscape, from its fitness (landscape.h):
#   peak_1, peak_2, founder  fitness of the peaks and the founder
#   barrier                  the highest lowest point over all shortest paths
#                            (one copy at a time) from peak 1 to peak 2
#   valley_depth             min(peak_1, peak_2) - barrier: > 0 means every
#                            path between the peaks goes down first
#   accessible               every shortest path from the founder to either
#                            peak rises at every step
#   local_maxima             both peaks are fitter than all 44 one-step
#                            neighbours
rv_peaks_geometry <- function(x) {
  n_chr <- x$n_chr
  founder <- rep(2L, n_chr)
  p1 <- as.integer(x$centroids[1L, ])
  p2 <- as.integer(x$centroids[2L, ])
  # all states between a and b (each differing chromosome at a's or b's
  # value), as a 0/1 matrix of which chromosomes have b's value
  between <- function(a, b) {
    diff <- which(a != b)
    z <- as.matrix(expand.grid(rep(list(0:1), length(diff))))
    k <- matrix(a, nrow = nrow(z), ncol = n_chr, byrow = TRUE)
    for (j in seq_along(diff)) k[z[, j] == 1L, diff[j]] <- b[diff[j]]
    list(z = z, f = rv_fitness(x, k))
  }
  index <- function(z) as.vector(z %*% 2^(seq_len(ncol(z)) - 1L)) + 1L
  # barrier: bottleneck over monotone paths p1 -> p2
  s <- between(p1, p2)
  best <- rep(-Inf, nrow(s$z))
  for (i in order(rowSums(s$z))) {
    z <- s$z[i, ]
    if (!any(z == 1L)) { best[i] <- s$f[i]; next }
    prev <- vapply(which(z == 1L), function(j) { y <- z; y[j] <- 0L; best[index(matrix(y, nrow = 1L))] }, numeric(1))
    best[i] <- min(s$f[i], max(prev))
  }
  barrier <- best[index(matrix(1L, 1L, ncol(s$z)))]
  # access: every step towards the peak rises, from every state in between
  rises <- function(peak) {
    a <- between(founder, peak)
    all(vapply(seq_len(nrow(a$z)), function(i) {
      z <- a$z[i, ]
      up <- which(z == 0L)
      if (!length(up)) return(TRUE)
      all(vapply(up, function(j) { y <- z; y[j] <- 1L; a$f[index(matrix(y, nrow = 1L))] > a$f[i] }, logical(1)))
    }, logical(1)))
  }
  top <- function(peak) all(rv_fitness(x, rv_one_step(peak)) < rv_fitness(x, matrix(peak, nrow = 1L)))
  f_peak <- rv_fitness(x, rbind(p1, p2))
  data.frame(peak_1 = f_peak[1L], peak_2 = f_peak[2L], founder = rv_fitness(x, matrix(founder, nrow = 1L)),
             barrier = barrier, valley_depth = min(f_peak) - barrier, accessible = rises(p1) && rises(p2),
             local_maxima = top(p1) && top(p2))
}

# T, three-way epistasis: the A form with an optimum 3 copy changes away (as
# E), plus `n_triplets` triplets of three designated events (distinct
# chromosomes, each a gain or a loss with equal probability). A triplet adds
# b when all three events are present (copy number >= 3 for a gain, <= 1 for a
# loss) and nothing otherwise; b has random sign and the size of the target's
# median absolute one-step effect (as E's pairs). The founder's one-step
# effects are those of A: triplets act from three steps on.
rv_landscape_threeway <- function(seed, n_triplets, targets, n_chr = 22L) {
  x <- rv_landscape_additive(seed, 3L, targets, n_chr)
  x$family <- "T"
  set.seed(seed + 1L)
  triplets <- utils::combn(n_chr, 3L)
  x$trip_c <- triplets[, sample.int(ncol(triplets), n_triplets), drop = FALSE]
  x$trip_d <- matrix(sample(c(-1L, 1L), 3L * n_triplets, replace = TRUE), nrow = 3L)
  x$trip_b <- sample(c(-1, 1), n_triplets, replace = TRUE) * targets$one_step_abs
  x
}

# Experiment A's reference strengths: the landscape's viable-state fitness
# differences from the founder multiplied by `ratio` (the reference one-step
# sd at the wavelength over that at 0.8), the founder's fitness held at its
# value. Explicit lethality (D's min_cn), optima, chromosomes and signs stay
# as they are. ratio 1 returns the landscape's parameters unchanged (the 0.8
# definition), with the strength recorded.
rv_scale_strength <- function(x, ratio, reference_grf_wavelength = NA_real_) {
  if (!x$family %in% c("A", "E", "D", "P", "T")) stop("Family ", x$family, " has no reference strength.", call. = FALSE)
  if (!identical(as.numeric(ratio), 1)) {
    founder <- matrix(rep(2L, x$n_chr), nrow = 1L)
    baseline <- rv_fitness(x, founder)
    x$scale <- ratio * x$scale
    if (x$family == "E") x$pair_b <- ratio * x$pair_b
    if (x$family == "D") x$bonus <- ratio * x$bonus
    if (x$family == "T") x$trip_b <- ratio * x$trip_b
    # the stored valley depth of P (a fitness difference) scales with the rest
    if (x$family == "P" && !is.null(x$valley_depth)) x$valley_depth <- ratio * x$valley_depth
    x$f0 <- 0
    x$f0 <- baseline - rv_fitness(x, founder)
  }
  x$strength_ratio <- as.numeric(ratio)
  x$reference_grf_wavelength <- reference_grf_wavelength
  x
}

# A family landscape of Experiment A at the strength of GRF wavelength
# `wavelength`: built at the 0.8 definition (the 0.8 row of `targets_table`,
# Code/expansion/families/targets.R) and scaled by the ratio of the
# reference one-step sds.
rv_landscape_at_strength <- function(family, level, seed, targets_table, wavelength, n_chr = 22L) {
  row <- function(w) {
    r <- targets_table[abs(targets_table$wavelength - w) < 1e-12, , drop = FALSE]
    if (nrow(r) != 1L) stop("No single targets row for wavelength ", w, call. = FALSE)
    r
  }
  t08 <- row(0.8)
  tw <- row(wavelength)
  x <- rv_landscape_new(family, level, seed, t08, n_chr)
  rv_scale_strength(x, tw$one_step_sd / t08$one_step_sd, wavelength)
}

# --- Review expansion (E1): Experiment B --------------------------------------

# Parameter file of an Experiment B family (Code/expansion/families/params):
# a TSV with columns parameter, value, description; vectors are written with
# ";" between elements. Numbers are returned as numbers.
rv_read_family_params <- function(path) {
  p <- utils::read.delim(path, colClasses = "character", comment.char = "#", quote = "")
  out <- lapply(p$value, function(v) {
    parts <- strsplit(v, ";", fixed = TRUE)[[1L]]
    num <- suppressWarnings(as.numeric(parts))
    if (length(parts) && !anyNA(num)) num else v
  })
  stats::setNames(out, p$parameter)
}

# The mechanism score of K and S mapped to a division rate: "ratio", the rate
# proportional to the score, the founder at params$founder_rate.
rv_score_to_rate <- function(x, params) {
  if (!identical(params$rate_map, "ratio")) stop("Unknown rate map ", params$rate_map, call. = FALSE)
  founder <- matrix(rep(2L, x$n_chr), nrow = 1L)
  x$f0 <- 0
  x$scale <- 1
  x$founder_score <- rv_fitness(x, founder)
  x$scale <- params$founder_rate / x$founder_score
  x
}

# Viability of K and S (decision D1): copy numbers 1..max_cn; the tables cover
# exactly these states.
rv_states_viability <- function(x, params) {
  if (params$max_cn != params$n_states) stop("The tables must cover 1..max_cn.", call. = FALSE)
  x$n_states <- as.integer(params$n_states)
  x$min_cn <- rep(1L, x$n_chr)
  x$max_cn <- rep(as.integer(params$max_cn), x$n_chr)
  x
}

# K, discrete multistate NK. Each chromosome c has `n_neighbours` designated
# neighbour chromosomes (distinct, other than c, drawn at random) and a lookup
# table of n_states^(n_neighbours + 1) values drawn from
# U(lookup_min, lookup_max), indexed by its own copy number and its
# neighbours' (copy numbers 1..n_states). The score is the mean of the 22
# looked-up values; the rate is params$founder_rate * score / founder score.
# nk_table is one vector: chromosome c's block of n_states^(n_neighbours + 1)
# values, in which the own copy number runs fastest, then the neighbours in
# order.
rv_landscape_nk <- function(seed, n_neighbours, params, n_chr = 22L) {
  if (is.null(params)) stop("Family K needs its parameter file.", call. = FALSE)
  if (!n_neighbours %in% params$n_neighbours) stop("Unknown number of NK neighbours ", n_neighbours, call. = FALSE)
  set.seed(seed)
  x <- rv_landscape_empty("K", n_chr)
  x <- rv_states_viability(x, params)
  nbr <- lapply(seq_len(n_chr), function(c) {
    pool <- setdiff(seq_len(n_chr), c)
    pool[sample.int(length(pool), n_neighbours)]
  })
  x$nk_neighbours <- matrix(unlist(nbr), nrow = n_chr, byrow = TRUE)
  x$nk_table <- stats::runif(n_chr * x$n_states^(n_neighbours + 1L), params$lookup_min, params$lookup_max)
  rv_score_to_rate(x, params)
}

# S, limiting-subunit dosage saturation. Complexes of fixed sizes and weights
# (params$complex_sizes, equal weights summing to params$total_weight); each
# subunit has one source chromosome, whose copy number k gives the supply
# params$supply[k]. A complex's output is the supply of its scarcest subunit,
# capped at its demand; the score is the weighted sum of output / demand and
# the rate params$founder_rate * score / founder score.
#   "disjoint"  every chromosome is the source of at most one subunit (22
#               subunits: each chromosome exactly one)
#   "shared"    params$shared_pool chromosomes are the sources, each of the
#               same number of subunits (22 / 11 = 2), in different complexes;
#               the other chromosomes supply nothing
# Within a complex the sources are distinct in both, so from the diploid
# founder every single gain is neutral.
rv_landscape_subunit <- function(seed, sources, params, n_chr = 22L) {
  if (is.null(params)) stop("Family S needs its parameter file.", call. = FALSE)
  sizes <- as.integer(params$complex_sizes)
  n_sub <- sum(sizes)
  complex <- rep(seq_along(sizes), sizes)
  distinct_within <- function(src) all(tapply(src, complex, function(v) !anyDuplicated(v)))
  set.seed(seed)
  x <- rv_landscape_empty("S", n_chr)
  x <- rv_states_viability(x, params)
  src <- switch(sources,
    disjoint = {
      if (n_sub > n_chr) stop("More subunits than chromosomes.", call. = FALSE)
      sample.int(n_chr, n_sub)
    },
    shared = {
      pool <- sample.int(n_chr, params$shared_pool)
      uses <- n_sub / length(pool)
      if (uses != round(uses)) stop("The subunits must divide evenly over the pool.", call. = FALSE)
      slots <- rep(pool, each = uses)
      repeat {
        s <- slots[sample.int(length(slots))]
        if (distinct_within(s)) break
      }
      s
    },
    stop("Unknown subunit sources ", sources, call. = FALSE))
  x$sub_src <- as.integer(src)
  x$sub_cx <- as.integer(complex)
  x$cx_weight <- rep(params$total_weight / length(sizes), length(sizes))
  x$cx_demand <- rep(as.numeric(params$demand), length.out = length(sizes))
  x$supply <- as.numeric(params$supply)
  if (length(x$supply) != x$n_states) stop("The supply table must cover 1..n_states.", call. = FALSE)
  x$subunit_sources <- sources
  rv_score_to_rate(x, params)
}
