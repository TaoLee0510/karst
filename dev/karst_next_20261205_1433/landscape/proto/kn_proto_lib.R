# Prototype of landscape/DEFINITION.md (package C1 of karst_next_20261205_1433).
#
# Pure R, truth only: it draws landscapes and evaluates their fitness. It fits
# nothing and reads no data. It exists to check that the definition is exact
# and that its constants do what the note says.
#
# It is NOT the implementation (package C2) and NOT the independent reference
# (package C3). C3 writes its reference from DEFINITION.md alone and should not
# read this file.
#
# Reads (never edits) benchmark/benchmark_rc/Code/review/sim/landscape/landscape.R
# for the existing constructors.

suppressWarnings(RNGkind("Mersenne-Twister", "Inversion", "Rejection"))

kn_repo <- function() {
  env <- Sys.getenv("KN_REPO", "")
  if (nzchar(env)) return(normalizePath(env, mustWork = TRUE))
  here <- normalizePath(getwd(), mustWork = TRUE)
  repeat {
    if (file.exists(file.path(here, "DESCRIPTION")) && dir.exists(file.path(here, "benchmark"))) return(here)
    parent <- dirname(here)
    if (identical(parent, here)) stop("Cannot find the karst repository; set KN_REPO.", call. = FALSE)
    here <- parent
  }
}
KN_SIM <- file.path(kn_repo(), "benchmark", "benchmark_rc", "Code", "review", "sim")
source(file.path(KN_SIM, "landscape", "landscape.R"))

# ---- Constants of DEFINITION.md ---------------------------------------------
KN <- list(
  n_chr = 22L, founder_cn = 2L, n_waves = 10L,
  grf_levels = c(0.2, 0.4, 0.8, 1.6),
  # gate wavelength by number of components J (rows) and patch level (columns)
  gate_lambda = matrix(c(0.36, 0.51, 0.72,  0.39, 0.55, 0.78,  0.41, 0.59, 0.83,  0.43, 0.61, 0.87,  0.45, 0.63, 0.90),
                       nrow = 5L, byrow = TRUE, dimnames = list(as.character(2:6), c("2", "4", "8"))),
  tau = c(sharp = 0.1, gradual = 0.3),
  eta = 0.5, lambda_v = 1.6, height_div = sqrt(2), amp_sd = 0.3,
  cn_lo = 1L, cn_hi = 8L,
  reject_share = 0.5, max_attempts = 100L,
  sigma_ref = NA_real_,                                   # set by kn_sigma_ref()
  theta_factor = 3, theta_min = 0.005, dt = 0.1
)

# ---- Seeds -------------------------------------------------------------------
kn_seed <- function(key) {
  h <- digest::digest(enc2utf8(paste0("karst_next|", key)), algo = "sha256", serialize = FALSE)
  v <- strtoi(substr(h, 1L, 4L), 16L) * 65536 + strtoi(substr(h, 5L, 8L), 16L)
  as.integer(v %% 2147483647)
}
kn_set_seed <- function(key) {
  RNGkind("Mersenne-Twister", "Inversion", "Rejection")
  s <- kn_seed(key)
  set.seed(s)
  invisible(s)
}

# ---- Fields ------------------------------------------------------------------
# Sum over centroids of sin(|k - r| / lambda) for each row of K.
kn_sines <- function(K, cen, lambda) {
  K <- matrix(as.numeric(K), ncol = ncol(cen))
  sq <- outer(rowSums(K^2), rowSums(cen^2), "+") - 2 * K %*% t(cen)
  rowSums(sin(sqrt(pmax(sq, 0)) / lambda))
}
kn_grf <- function(K, cen, lambda) kn_sines(K, cen, lambda) / (pi * sqrt(nrow(cen)))   # grf_style 0
kn_unit <- function(K, cen, lambda) kn_sines(K, cen, lambda) / sqrt(nrow(cen) / 2)     # unit ensemble variance

# Free centroids (no founder condition): the existing constructor with
# min_founder_fitness = -Inf, which accepts its first draw.
kn_free_centroids <- function(seed, n_chr = KN$n_chr) {
  rv_grf_centroids(seed, 1, n_chr = n_chr, n_waves = KN$n_waves, founder_cn = KN$founder_cn,
                   min_founder_fitness = -Inf)
}

# ---- Components ----------------------------------------------------------------
# A component is list(spec, fit = function(K) fitness, min_cn, max_cn, object).
# GRF components are evaluated in R (style 0); other families need the compiled
# evaluator (rv_fitness), loaded by kn_load_eval().
kn_component <- function(spec, seed, n_chr = KN$n_chr, targets_4w = NULL, params = NULL) {
  parts <- strsplit(spec, ":", fixed = TRUE)[[1L]]
  family <- parts[1L]
  lv <- strsplit(parts[2L], "@", fixed = TRUE)[[1L]]
  level <- lv[1L]
  strength <- if (length(lv) > 1L) as.numeric(lv[2L]) else NA_real_
  if (family == "G") {
    x <- rv_landscape_grf(seed, as.numeric(level), n_chr)
    fit <- function(K) kn_grf(K, x$centroids, x$lambda)
  } else {
    x <- switch(family,
      A = , E = , D = , P = , T = rv_landscape_at_strength(family, level, seed, targets_4w, strength, n_chr),
      N = rv_landscape_new("N", "flat", seed, targets_4w[abs(targets_4w$wavelength - 0.8) < 1e-12, ], n_chr),
      K = , S = rv_landscape_new(family, level, seed, NULL, n_chr, params = params[[family]]),
      stop("Unknown family ", family, call. = FALSE))
    fit <- function(K) rv_fitness(x, matrix(as.integer(K), ncol = n_chr), 0L)
  }
  min_cn <- if (length(x$min_cn)) as.integer(x$min_cn) else rep(NA_integer_, n_chr)
  max_cn <- if (!is.null(x$max_cn) && length(x$max_cn)) as.integer(x$max_cn) else rep(NA_integer_, n_chr)
  list(spec = spec, family = family, level = level, strength = strength, seed = seed, fit = fit,
       min_cn = min_cn, max_cn = max_cn, object = x)
}

kn_load_eval <- function(build_dir = file.path(tempdir(), "kn_proto_eval")) {
  if (exists("rv_landscape_fitness_cpp", mode = "function")) return(invisible(TRUE))
  dir.create(build_dir, recursive = TRUE, showWarnings = FALSE)
  for (f in c("landscape.h", "landscape_eval.cpp")) file.copy(file.path(KN_SIM, "landscape", f), build_dir, overwrite = TRUE)
  Rcpp::sourceCpp(file.path(build_dir, "landscape_eval.cpp"), cacheDir = file.path(build_dir, "cache"), env = globalenv())
  invisible(TRUE)
}

# ---- The mixture -----------------------------------------------------------------
# spec: list(components = character specs or NULL (drawn GRF), J, J_set, levels,
#            continuous, gate = "none" | "global" | "softmax", patch, boundary,
#            eta, amp_sd, c)
kn_mix_draw <- function(spec, S, attempt = 0L, n_chr = KN$n_chr, targets_4w = NULL, params = NULL) {
  key <- function(stream) paste("ls", S, attempt, stream, sep = "|")
  k0 <- rep(KN$founder_cn, n_chr)
  if (!is.null(spec$components)) {
    comp_specs <- spec$components
    J <- length(comp_specs)
  } else {
    J <- spec[["J"]]   # exact matching: spec$J would partially match J_set
    if (is.null(J)) { kn_set_seed(key("J")); J <- spec[["J_set"]][sample.int(length(spec[["J_set"]]), 1L)] }
    kn_set_seed(key("levels"))
    lv <- if (isTRUE(spec$continuous)) exp(stats::runif(J, log(0.2), log(1.6))) else
      KN$grf_levels[sample.int(length(KN$grf_levels), J)]
    comp_specs <- paste0("G:", format(lv, digits = 17, trim = TRUE))
  }
  comp <- lapply(seq_len(J), function(j) kn_component(comp_specs[j], kn_seed(key(paste0("comp|", j))), n_chr, targets_4w, params))
  amp <- rep(1, J)
  if (spec$amp_sd > 0) { kn_set_seed(key("amp")); amp <- exp(spec$amp_sd * stats::rnorm(J)) }
  gate <- if (J == 1L) "none" else spec$gate
  gate_cen <- NULL; lambda_g <- NA_real_; tau <- NA_real_
  if (gate == "softmax") {
    gate_cen <- lapply(seq_len(J), function(j) kn_free_centroids(kn_seed(key(paste0("gate|", j))), n_chr))
    lambda_g <- if (!is.null(spec$lambda_g)) spec$lambda_g else KN$gate_lambda[as.character(J), as.character(spec$patch)]
    tau <- if (!is.null(spec$tau)) spec$tau else KN$tau[[spec$boundary]]
  }
  height_cen <- NULL
  lambda_v <- if (!is.null(spec$lambda_v)) spec$lambda_v else KN$lambda_v
  if (spec$eta != 0) height_cen <- kn_free_centroids(kn_seed(key("height")), n_chr)
  F0 <- vapply(comp, function(cp) cp$fit(matrix(k0, nrow = 1L)), numeric(1))
  lo <- pmax(KN$cn_lo, do.call(pmax, c(lapply(comp, function(cp) cp$min_cn), list(na.rm = TRUE))), na.rm = TRUE)
  hi <- pmin(KN$cn_hi, do.call(pmin, c(lapply(comp, function(cp) cp$max_cn), list(na.rm = TRUE))), na.rm = TRUE)
  mx <- list(S = S, attempt = attempt, spec = spec, n_chr = n_chr, k0 = k0, comp = comp, comp_specs = comp_specs,
             amp = amp, gate = gate, gate_cen = gate_cen, lambda_g = lambda_g, tau = tau,
             eta = spec$eta, height_cen = height_cen, lambda_v = lambda_v, c = spec$c,
             F0 = F0, f_founder = F0[1L], lo = as.integer(lo), hi = as.integer(hi))
  mx$v0 <- if (spec$eta != 0) kn_unit(matrix(k0, nrow = 1L), height_cen, lambda_v) else 0
  mx$height_div <- if (!is.null(spec$height_div)) spec$height_div else KN$height_div
  mx
}

# Weights (n x J).
kn_weights <- function(mx, K) {
  J <- length(mx$comp)
  n <- nrow(K)
  if (mx$gate == "none") return(matrix(1, n, 1L))
  if (mx$gate == "global") return(matrix(1 / J, n, J))
  z <- vapply(mx$gate_cen, function(cen) kn_unit(K, cen, mx$lambda_g), numeric(n))
  z <- matrix(z, nrow = n)
  e <- exp((z - apply(z, 1L, max)) / mx$tau)
  W <- e / rowSums(e)
  attr(W, "dom") <- max.col(z, ties.method = "first")   # the smallest j with the largest z_j
  W
}

# All parts of the mixture at the rows of K.
kn_mix_parts <- function(mx, K) {
  K <- matrix(as.integer(K), ncol = mx$n_chr)
  n <- nrow(K)
  J <- length(mx$comp)
  Fk <- matrix(vapply(mx$comp, function(cp) cp$fit(K), numeric(n)), nrow = n)
  W <- kn_weights(mx, K)
  hd <- if (is.null(mx$height_div)) KN$height_div else mx$height_div
  H <- if (mx$eta == 0) rep(1, n) else exp(mx$eta * ((kn_unit(K, mx$height_cen, mx$lambda_v) - mx$v0) / hd))
  aw <- W * matrix(mx$amp, n, J, byrow = TRUE)
  T <- rowSums(aw * Fk)
  T0 <- rowSums(aw * matrix(mx$F0, n, J, byrow = TRUE))
  g <- mx$c * H
  f <- g * T + (mx$f_founder - g * T0)
  is_founder <- rowSums(K != matrix(mx$k0, n, mx$n_chr, byrow = TRUE)) == 0L
  f[is_founder] <- mx$f_founder
  dom <- if (mx$gate == "softmax") attr(W, "dom") else if (J == 1L) rep(1L, n) else rep(0L, n)
  attr(W, "dom") <- NULL
  list(f = f, W = W, dom = dom, H = H, Fk = Fk)
}
kn_mix_fit <- function(mx) function(K) kn_mix_parts(mx, K)$f

# The founder rule: share of the founder's viable one-step neighbours with f <= 0.
kn_founder_dead_share <- function(fit, k0, lo, hi) {
  nb <- kn_neighbours(matrix(k0, nrow = 1L), lo, hi)
  mean(fit(nb$K) <= 0)
}
# Draw with the reject rule; returns the accepted mixture with $attempt.
kn_mix_new <- function(spec, S, ...) {
  for (attempt in 0:(KN$max_attempts - 1L)) {
    mx <- kn_mix_draw(spec, S, attempt, ...)
    dead <- kn_founder_dead_share(kn_mix_fit(mx), mx$k0, mx$lo, mx$hi)
    if (dead <= KN$reject_share) { mx$founder_dead_share <- dead; return(mx) }
  }
  stop("No accepted draw for base seed ", S, call. = FALSE)
}

# ---- Geometry helpers -----------------------------------------------------------------
# One-step neighbours of each row inside the per-chromosome bounds [lo, hi].
# Returns list(K = stacked neighbours, row = index of the parent row,
# chr, dir). Order per row: gains of chromosome 1..n, then losses 1..n.
kn_neighbours <- function(K, lo, hi) {
  K <- matrix(as.integer(K), ncol = length(lo))
  n <- nrow(K); m <- ncol(K)
  rows <- rep(seq_len(n), each = 2L * m)
  chr <- rep(c(seq_len(m), seq_len(m)), times = n)
  dir <- rep(rep(c(1L, -1L), each = m), times = n)
  NB <- K[rows, , drop = FALSE]
  idx <- cbind(seq_along(rows), chr)
  NB[idx] <- NB[idx] + dir
  ok <- NB[idx] >= lo[chr] & NB[idx] <= hi[chr]
  list(K = NB[ok, , drop = FALSE], row = rows[ok], chr = chr[ok], dir = dir[ok])
}

# The reference sample Omega_W: n walks from the founder, each of t steps,
# t uniform on 0..W. A step: a chromosome uniform on 1..n_chr and a direction
# +1 or -1 with probability 1/2; if the step would leave [lo, hi] the other
# direction is taken.
kn_omega <- function(n, W, k0, lo, hi) {
  m <- length(k0)
  K <- matrix(k0, n, m, byrow = TRUE)
  t <- sample.int(W + 1L, n, replace = TRUE) - 1L
  for (s in seq_len(W)) {
    act <- which(t >= s)
    if (!length(act)) break
    chr <- sample.int(m, length(act), replace = TRUE)
    dir <- sample(c(-1L, 1L), length(act), replace = TRUE)
    idx <- cbind(act, chr)
    new <- K[idx] + dir
    bad <- new < lo[chr] | new > hi[chr]
    new[bad] <- K[idx][bad] - dir[bad]
    K[idx] <- new
  }
  K
}

# Move each row by r single-copy changes on r distinct chromosomes (uniform
# without replacement), each +1 or -1 with probability 1/2; a change that
# would leave [lo, hi] takes the other direction.
kn_move <- function(K, r, lo, hi) {
  n <- nrow(K); m <- ncol(K)
  for (i in seq_len(n)) {
    chr <- sample.int(m, r)
    dir <- sample(c(-1L, 1L), r, replace = TRUE)
    new <- K[i, chr] + dir
    bad <- new < lo[chr] | new > hi[chr]
    new[bad] <- K[i, chr][bad] - dir[bad]
    K[i, chr] <- new
  }
  K
}

# ---- Truth labels and qualification measures -------------------------------------------
# Local ruggedness: sd (n - 1) of f(k') - f(k) over the one-step neighbours
# inside the bounds; NA with fewer than 2 neighbours. Also returns the effects.
kn_local_rug <- function(fit, K, lo, hi, keep_effects = FALSE) {
  K <- matrix(as.integer(K), ncol = length(lo))
  nb <- kn_neighbours(K, lo, hi)
  f0 <- fit(K)
  e <- fit(nb$K) - f0[nb$row]
  s <- as.numeric(tapply(e, factor(nb$row, levels = seq_len(nrow(K))), function(v) if (length(v) >= 2L) stats::sd(v) else NA_real_))
  if (keep_effects) list(s = s, effects = e, row = nb$row, f0 = f0) else s
}

# Patchiness at radius r: one-way random-effects decomposition of
# l = log(local ruggedness) over M neighbourhoods of m members each.
# Returns c(v_between, v_within, share).
kn_patchiness <- function(fit, k0, lo, hi, r, M = 200L, m = 4L, W = 16L, floor_s = 1e-12) {
  centres <- kn_omega(M, W, k0, lo, hi)
  members <- kn_move(centres[rep(seq_len(M), each = m), , drop = FALSE], r, lo, hi)
  s <- kn_local_rug(fit, members, lo, hi)
  l <- matrix(log(pmax(s, floor_s)), nrow = m)   # column = neighbourhood
  ok <- colSums(is.finite(l)) == m
  l <- l[, ok, drop = FALSE]
  Mk <- ncol(l)
  gm <- mean(l)
  msb <- m * sum((colMeans(l) - gm)^2) / (Mk - 1L)
  msw <- sum((l - matrix(colMeans(l), m, Mk, byrow = TRUE))^2) / (Mk * (m - 1L))
  vb <- max(0, (msb - msw) / m)
  c(v_between = vb, v_within = msw, share = if (vb + msw > 0) vb / (vb + msw) else 0, n_nbhd = Mk)
}

# Excess kurtosis of the pooled one-step effects of n points of Omega_W, and
# the share of |effect| >= 3 x median |effect|.
kn_tails <- function(fit, k0, lo, hi, n = 200L, W = 16L) {
  pts <- kn_omega(n, W, k0, lo, hi)
  e <- kn_local_rug(fit, pts, lo, hi, keep_effects = TRUE)$effects
  d <- e - mean(e)
  med <- stats::median(abs(e))
  c(sd = stats::sd(e), kurtosis = mean(d^4) / mean(d^2)^2 - 3, share_3med = mean(abs(e) >= 3 * med), median_abs = med)
}

# Steepest-ascent hill climbing from n starts of Omega_W. A move goes to the
# fittest one-step neighbour inside the bounds if it is strictly fitter (ties:
# the first in the order gains 1..n_chr, losses 1..n_chr). Stops at a local
# peak or after max_steps.
kn_peaks <- function(fit, k0, lo, hi, n = 200L, W = 16L, max_steps = 500L) {
  K <- kn_omega(n, W, k0, lo, hi)
  f <- fit(K)
  steps <- integer(n)
  active <- rep(TRUE, n)
  for (it in seq_len(max_steps)) {
    idx <- which(active)
    if (!length(idx)) break
    nb <- kn_neighbours(K[idx, , drop = FALSE], lo, hi)
    fn <- fit(nb$K)
    best <- tapply(seq_along(fn), nb$row, function(i) i[which.max(fn[i])])
    best <- as.integer(best[as.character(seq_along(idx))])
    better <- !is.na(best) & fn[best] > f[idx]
    K[idx[better], ] <- nb$K[best[better], , drop = FALSE]
    f[idx[better]] <- fn[best[better]]
    steps[idx[better]] <- steps[idx[better]] + 1L
    active[idx[!better]] <- FALSE
  }
  lab <- apply(K, 1L, paste, collapse = ".")
  distinct <- !duplicated(lab)
  list(n_starts = n, converged = sum(!active), n_distinct = sum(distinct), height = f, distinct = distinct,
       peak_sd_distinct = if (sum(distinct) >= 3L) stats::sd(f[distinct]) else NA_real_,
       peak_sd_basin = stats::sd(f), steps = steps, K = K)
}

# Agreement of the dominant component at distance s, for pairs (x, x moved by s).
kn_agreement <- function(mx, s_values = c(1L, 2L, 3L, 4L, 6L, 8L, 12L, 16L), n = 400L, W = 16L) {
  x <- kn_omega(n, W, mx$k0, mx$lo, mx$hi)
  dx <- kn_mix_parts(mx, x)$dom
  agree <- vapply(s_values, function(s) mean(kn_mix_parts(mx, kn_move(x, s, mx$lo, mx$hi))$dom == dx), numeric(1))
  p <- tabulate(dx, nbins = length(mx$comp)) / n
  list(s = s_values, agree = agree, chance = sum(p^2), p = p, n = n)
}
# Half-agreement distance from an agreement curve (linear interpolation in s;
# agreement 1 at s = 0). NA_real_ when the curve never falls to the half level.
kn_half_distance <- function(s, agree, chance) {
  half <- (1 + chance) / 2
  s <- c(0, s); a <- c(1, agree)
  below <- which(a <= half)
  if (!length(below)) return(Inf)
  i <- below[1L]
  if (i == 1L) return(0)
  s[i - 1L] + (a[i - 1L] - half) / (a[i - 1L] - a[i]) * (s[i] - s[i - 1L])
}

# Gate contrast: the share of the variance of l = log(local ruggedness) of n
# points of Omega_W that lies between the dominant-component labels (one-way
# decomposition by label; 0 with one label).
kn_gate_contrast <- function(mx, n = 300L, W = 16L, floor_s = 1e-12) {
  pts <- kn_omega(n, W, mx$k0, mx$lo, mx$hi)
  l <- log(pmax(kn_local_rug(kn_mix_fit(mx), pts, mx$lo, mx$hi), floor_s))
  dom <- kn_mix_parts(mx, pts)$dom
  ok <- is.finite(l)
  l <- l[ok]; dom <- dom[ok]
  tot <- sum((l - mean(l))^2)
  if (tot <= 0 || length(unique(dom)) < 2L) return(c(contrast = 0, var_log_rug = stats::var(l)))
  between <- sum(tapply(l, dom, function(v) length(v) * (mean(v) - mean(l))^2))
  c(contrast = between / tot, var_log_rug = stats::var(l))
}

# ---- Driver layer ------------------------------------------------------------------
# Bob Jenkins' one-at-a-time hash of a byte vector (values 0..255), 32 bit,
# in exact double arithmetic.
kn_u32 <- function(x) x %% 4294967296
kn_xor32 <- function(a, b) {
  ah <- a %/% 65536; al <- a %% 65536; bh <- b %/% 65536; bl <- b %% 65536
  bitwXor(as.integer(ah), as.integer(bh)) * 65536 + bitwXor(as.integer(al), as.integer(bl))
}
kn_oaat <- function(bytes) {
  h <- 0
  for (b in bytes) {
    h <- kn_u32(h + b)
    h <- kn_u32(h + kn_u32(h * 1024))
    h <- kn_xor32(h, h %/% 64)
  }
  h <- kn_u32(h + kn_u32(h * 8))
  h <- kn_xor32(h, h %/% 2048)
  h <- kn_u32(h + kn_u32(h * 32768))
  h
}
# Bytes of an isolated-event hash: the salt byte, the 4 bytes of the seed (least
# significant first), the copy numbers (each modulo 256), then 4 zero bytes.
kn_iso_bytes <- function(seed, k, salt) c(salt, seed %% 256, (seed %/% 256) %% 256, (seed %/% 65536) %% 256, (seed %/% 16777216) %% 256, k %% 256, 0, 0, 0, 0)
kn_iso_threshold <- function(pi_share) floor(pi_share * 4294967296)
# Isolated multiplier of each row of K: 1, m or 1/m. The founder is never affected.
kn_iso_multiplier <- function(K, seed, pi_share, m, k0) {
  K <- matrix(as.integer(K), ncol = length(k0))
  thr <- kn_iso_threshold(pi_share)
  vapply(seq_len(nrow(K)), function(i) {
    k <- K[i, ]
    if (all(k == k0)) return(1)
    if (kn_oaat(kn_iso_bytes(seed, k, 1)) >= thr) return(1)
    if (kn_oaat(kn_iso_bytes(seed, k, 2)) < 2147483648) m else 1 / m
  }, numeric(1))
}

# The chromosome order and directions of a base seed (as the driver study).
kn_driver_draw <- function(S, n_chr = KN$n_chr) {
  kn_set_seed(paste("drv", S, "order", sep = "|"))
  order <- sample.int(n_chr)
  dir <- sample(c(-1L, 1L), n_chr, replace = TRUE)
  list(order = order, dir = dir)
}
# First valid chromosome and its direction: the favoured state founder + dir
# must lie inside [lo, hi]; otherwise the direction is flipped.
kn_driver_event <- function(S, k0, lo, hi, n_events = 1L) {
  d <- kn_driver_draw(S, length(k0))
  chr <- integer(0); dir <- integer(0)
  for (c in d$order) {
    if (length(chr) >= n_events) break
    dd <- d$dir[c]
    ok <- function(x) k0[c] + x >= lo[c] && k0[c] + x <= hi[c]
    if (!ok(dd)) dd <- -dd
    if (!ok(dd)) next
    chr <- c(chr, c); dir <- c(dir, dd)
  }
  list(chr = chr, dir = dir)
}
# Context index q(k): the background's dominant component (softmax gate), or
# the argmax of the event's own two gate fields.
kn_context <- function(drv, mx, K) {
  if (drv$ctx_source == "background") return(kn_mix_parts(mx, K)$dom)
  z <- vapply(drv$ctx_cen, function(cen) kn_unit(K, cen, drv$ctx_lambda), numeric(nrow(K)))
  max.col(matrix(z, nrow = nrow(K)), ties.method = "first")
}
# Driver-layer multiplier D(k): 1, times the multiplier of each active chromosome
# or context event in the order of the events, times the isolated multiplier last
# (DEFINITION.md section 6 and 13b point 7).
kn_driver_multiplier <- function(drv, mx = NULL) function(K) {
  K <- matrix(as.integer(K), ncol = length(drv$k0))
  D <- rep(1, nrow(K))
  for (e in seq_along(drv$chr)) {
    on <- drv$dir[e] * (K[, drv$chr[e]] - drv$k0[drv$chr[e]]) >= 1L
    if (drv$ctx[e] == 1L) on <- on & kn_context(drv, mx, K) == drv$q0
    D[on] <- D[on] * drv$mult[e]
  }
  if (!is.null(drv$iso_pi) && drv$iso_pi > 0) D <- D * kn_iso_multiplier(K, drv$iso_seed, drv$iso_pi, drv$iso_m, drv$k0)
  D
}
# Driver-layer fitness: one product, background times D(k).
kn_driver_fit <- function(bg_fit, drv, mx = NULL) function(K) bg_fit(K) * kn_driver_multiplier(drv, mx)(K)

# ---- Reference strength ---------------------------------------------------------------
# One-step sd of the founder (all 2 n_chr steps) under a fitness function.
kn_founder_sd <- function(fit, k0) {
  m <- length(k0)
  f <- fit(rbind(k0, rv_one_step(as.integer(k0))))
  stats::sd(f[-1L] - f[1L])
}
kn_key_text <- function(key) paste0("karst_next|", key)
