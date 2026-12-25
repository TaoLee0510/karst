# kn_qualify.R -- qualification measures of landscape/DEFINITION.md section 9
# Package C4 of dev/karst_next_20261205_1433 (PLAN.md 7.4, 7.5).
#
# Truth only. Works on fitness functions (a landscape object made by
# kn_qual_landscape()) and on true population tables. It fits nothing,
# simulates nothing and reads no file.
#
# Extends benchmark/benchmark_rc/Code/expansion/qualify/10_landscape_metrics.R
# (karst db9893c1; copy in R/copied/, sha256 714c588ac8a8e074...). Its
# per-landscape columns are kept by kn_q_existing(), which reproduces its
# metrics() exactly for the same seed (R/tests/test_kn_qualify.R checks it).
# One change: the correlation columns cor_d* of the assembled row follow
# DEFINITION 9.4 (d = 1..8, x from Omega_4, a seed per distance); the old
# cor_d1..cor_d6 are returned by kn_q_existing(cor = TRUE) only.
#
# Entry points
#   kn_q_seed(key)                 seed of a key (DEFINITION section 10)
#   kn_qual_landscape(fit, ...)    wrap a fitness function into a landscape object
#   kn_qual_from_rv(x, ...)        the same for an rv landscape (needs rv_fitness loaded)
#   kn_qual_from_parts(parts, ...) the same for a parts function returning fitness and dominant (C2)
#   kn_qualify_landscape(ls)       one row: every per-landscape measure of 9.1-9.6
#   kn_q_traj_from_snapshots(s)    long trajectory table from a list of named counts by day
#   kn_qualify_population(ls, traj, last_training_day)   one row: 9.7 for one population
#   kn_q_patch_size(s, A, J), kn_q_patch_size_table(tab)  9.3 per condition
#   kn_q_rule_q1() .. kn_q_rule_q5()                      9.8
#
# Q1 (ruled by Tao, 2026-12-05, DEFINITION 13.1): the deciding statistic is
# V_B(r). The between share S(r) is computed and reported beside it with the
# same rule applied, for information only (column `deciding` = FALSE).
# Version 2 (after the C6 audit, 2026-12-05): rulings and fixes in the rules
# section; share_3med and kurtosis tolerance in 9.1; J required for a softmax
# gate; repeated (day, karyotype) rows refused.
#
# Sampling seeds: kn_q_seed("qual|<landscape_id>|<generator>|<measure>"), with
# measure one of existing, effects, effects_near, patchiness|<r>,
# gate_contrast, agreement, cor|<d>, peaks. Each measure draws from its own
# seed, so a measure's value does not depend on which other measures run.
# The random geometry (Omega_W, move by s) consumes random numbers in the same
# order as the C1 prototype (landscape/proto/kn_proto_lib.R), so that the
# prototype's numbers are reproduced on the same seeds.

suppressWarnings(RNGkind("Mersenne-Twister", "Inversion", "Rejection"))

KNQ <- list(
  n_chr = 22L, founder_cn = 2L, cn_lo = 1L, cn_hi = 8L,
  caps = list(abm_karst = c(1L, 8L), abm_alfak = c(1L, .Machine$integer.max)),
  grf_style = c(abm_karst = 0L, abm_alfak = 1L),
  W = 16L, W_near = 4L, n_effects = 200L,
  radii = c(2L, 4L, 8L), M = 400L, m = 4L, floor_s = 1e-12,
  n_contrast = 300L,
  agree_s = c(1L, 2L, 3L, 4L, 6L, 8L, 12L, 16L), n_agree = 400L,
  cor_d = 1:8, n_cor = 400L, W_cor = 4L, cor_min_pairs = 20L,
  n_peaks = 200L, max_steps = 500L,
  threshold = 0.01, dt = 0.1,
  q1_quantile = 0.95, q1_min_share = 0.8, q2_span = 4, q4_min_share = 0.5, q5_min_share = 0.2
)

# ---- Seeds (DEFINITION section 10) --------------------------------------------------------
kn_q_seed <- function(key) {
  h <- digest::digest(enc2utf8(paste0("karst_next|", key)), algo = "sha256", serialize = FALSE)
  v <- strtoi(substr(h, 1L, 4L), 16L) * 65536 + strtoi(substr(h, 5L, 8L), 16L)
  as.integer(v %% 2147483647)
}
kn_q_set_seed <- function(key) {
  RNGkind("Mersenne-Twister", "Inversion", "Rejection")
  s <- kn_q_seed(key)
  set.seed(s)
  invisible(s)
}
kn_q_key <- function(ls, measure) paste("qual", ls$landscape_id, ls$generator, measure, sep = "|")

# ---- Landscape object --------------------------------------------------------------------
# fit(K): fitness of the rows of an integer matrix K (n x n_chr), as the
#   generator sees it (its GRF style). Must return one number per row.
# min_cn, max_cn: the landscape's own viability rule per chromosome (NULL or
#   NA = no rule), as landscape.h applies it on top of the generator's caps.
# dom(K): dominant component (integer per row); required for gate "softmax".
# J, gate, wavelengths, eta: descriptors written into the row; wavelengths
#   (GRF components) give wavelength_span for rule Q2.
kn_qual_landscape <- function(fit, landscape_id, generator = c("abm_karst", "abm_alfak"),
                              n_chr = KNQ$n_chr, k0 = rep(KNQ$founder_cn, n_chr),
                              min_cn = NULL, max_cn = NULL, dom = NULL, J = NA_integer_,
                              gate = c("none", "global", "softmax"), wavelengths = NULL, eta = NA_real_) {
  generator <- match.arg(generator)
  gate <- match.arg(gate)
  stopifnot(is.function(fit), length(k0) == n_chr, is.character(landscape_id), length(landscape_id) == 1L)
  if (gate == "softmax" && !is.function(dom)) stop("gate 'softmax' needs dom(K)", call. = FALSE)
  if (gate == "softmax" && (is.na(J) || J < 2L)) stop("gate 'softmax' needs J >= 2", call. = FALSE)
  rule_lo <- if (length(min_cn)) as.integer(min_cn) else rep(NA_integer_, n_chr)
  rule_hi <- if (length(max_cn)) as.integer(max_cn) else rep(NA_integer_, n_chr)
  stopifnot(length(rule_lo) == n_chr, length(rule_hi) == n_chr)
  lo <- as.integer(pmax(rep(KNQ$cn_lo, n_chr), rule_lo, na.rm = TRUE))
  hi <- as.integer(pmin(rep(KNQ$cn_hi, n_chr), rule_hi, na.rm = TRUE))
  if (any(hi < lo)) stop("empty copy-number range on some chromosome", call. = FALSE)
  as_k <- function(K) matrix(as.integer(K), ncol = n_chr)
  cap <- KNQ$caps[[generator]]
  rlo <- ifelse(is.na(rule_lo), -.Machine$integer.max, rule_lo)
  rhi <- ifelse(is.na(rule_hi), .Machine$integer.max, rule_hi)
  viable <- function(K) {
    K <- as_k(K)
    n <- nrow(K)
    rowSums(K < cap[1L] | K > cap[2L]) == 0L &
      rowSums(K < matrix(rlo, n, n_chr, byrow = TRUE) | K > matrix(rhi, n, n_chr, byrow = TRUE)) == 0L
  }
  f <- function(K) {
    K <- as_k(K)
    v <- as.numeric(fit(K))
    if (length(v) != nrow(K)) stop("fit() returned ", length(v), " values for ", nrow(K), " karyotypes", call. = FALSE)
    v
  }
  d <- if (is.function(dom)) function(K) as.integer(dom(as_k(K))) else NULL
  span <- if (length(wavelengths)) max(wavelengths) / min(wavelengths) else NA_real_
  structure(list(landscape_id = landscape_id, generator = generator, n_chr = n_chr, k0 = as.integer(k0),
                 fit = f, dom = d, viable = viable, lo = lo, hi = hi, rule_lo = rule_lo, rule_hi = rule_hi,
                 J = as.integer(J), gate = gate, wavelengths = wavelengths, wavelength_span = span, eta = eta),
            class = "kn_qual_landscape")
}

# An rv landscape object (benchmark_rc sim/landscape/landscape.R). Needs
# rv_fitness() with its compiled evaluator loaded. GRF style per generator.
kn_qual_from_rv <- function(x, landscape_id, generator = c("abm_karst", "abm_alfak"), ...) {
  generator <- match.arg(generator)
  if (!exists("rv_fitness", mode = "function")) stop("rv_fitness() is not loaded", call. = FALSE)
  style <- KNQ$grf_style[[generator]]
  n_chr <- if (!is.null(x$n_chr)) as.integer(x$n_chr) else KNQ$n_chr
  kn_qual_landscape(function(K) rv_fitness(x, K, style), landscape_id, generator, n_chr = n_chr,
                    min_cn = x$min_cn, max_cn = x$max_cn, ...)
}

# A parts function as DEFINITION section 11 describes for C2
# (rv_landscape_parts_cpp): parts(K) returns a list or data frame with at
# least `fitness` and, for a softmax gate, `dominant`.
kn_qual_from_parts <- function(parts, landscape_id, generator = c("abm_karst", "abm_alfak"),
                               gate = c("none", "global", "softmax"), ...) {
  gate <- match.arg(gate)
  dom <- if (gate == "softmax") function(K) parts(K)$dominant else NULL
  kn_qual_landscape(function(K) parts(K)$fitness, landscape_id, match.arg(generator), dom = dom, gate = gate, ...)
}

# ---- Geometry (DEFINITION 9.0) -------------------------------------------------------------
# One-step neighbours inside [lo, hi]. Order per row: gains of chromosome
# 1..n, then losses 1..n. Returns list(K, row, chr, dir).
kn_q_neighbours <- function(K, lo, hi) {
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

# Omega_W: n walks from k0 of t steps, t uniform on 0..W. A step takes a
# chromosome uniformly and a direction +-1 with probability 1/2; if it would
# leave [lo, hi] the other direction is taken (and if that leaves too, which
# needs lo = hi, the chromosome is not changed).
kn_q_omega <- function(n, W, k0, lo, hi) {
  m <- length(k0)
  K <- matrix(as.integer(k0), n, m, byrow = TRUE)
  t <- sample.int(W + 1L, n, replace = TRUE) - 1L
  for (s in seq_len(W)) {
    act <- which(t >= s)
    if (!length(act)) break
    chr <- sample.int(m, length(act), replace = TRUE)
    dir <- sample(c(-1L, 1L), length(act), replace = TRUE)
    idx <- cbind(act, chr)
    old <- K[idx]
    new <- old + dir
    bad <- new < lo[chr] | new > hi[chr]
    new[bad] <- old[bad] - dir[bad]
    stuck <- new < lo[chr] | new > hi[chr]
    new[stuck] <- old[stuck]
    K[idx] <- new
  }
  K
}

# Move each row by r single-copy changes on r distinct chromosomes, each +-1
# with probability 1/2, reflected at the bounds as in kn_q_omega().
kn_q_move <- function(K, r, lo, hi) {
  K <- matrix(as.integer(K), ncol = length(lo))
  n <- nrow(K); m <- ncol(K)
  for (i in seq_len(n)) {
    chr <- sample.int(m, r)
    dir <- sample(c(-1L, 1L), r, replace = TRUE)
    old <- K[i, chr]
    new <- old + dir
    bad <- new < lo[chr] | new > hi[chr]
    new[bad] <- old[bad] - dir[bad]
    stuck <- new < lo[chr] | new > hi[chr]
    new[stuck] <- old[stuck]
    K[i, chr] <- new
  }
  K
}

# ---- Local ruggedness (DEFINITION 8, 9.2) --------------------------------------------------
# s(x) = sd (denominator count - 1) of f(x') - f(x) over the one-step
# neighbours inside [lo, hi]; NA with fewer than 2 neighbours. This is rug_f
# with copy numbers 1-8 (and the landscape's own rule).
kn_q_local_rug <- function(ls, K, keep_effects = FALSE) {
  K <- matrix(as.integer(K), ncol = ls$n_chr)
  nb <- kn_q_neighbours(K, ls$lo, ls$hi)
  f0 <- ls$fit(K)
  e <- ls$fit(nb$K) - f0[nb$row]
  s <- as.numeric(tapply(e, factor(nb$row, levels = seq_len(nrow(K))),
                         function(v) if (length(v) >= 2L) stats::sd(v) else NA_real_))
  if (keep_effects) list(s = s, effects = e, row = nb$row, f0 = f0) else s
}

# ---- 9.1 One-step effects ----------------------------------------------------------------
# Statistics of a pooled vector of one-step effects. kurtosis = m4 / m2^2 - 3
# with central moments of denominator N. Tolerance tol = 1e-12 x max(1,
# fitness_scale), the zero-step test of 10_landscape_metrics.R; fitness_scale
# is the mean |f| of the points whose effects are pooled.
# - kurtosis is NA when sqrt(m2) <= tol (no variation beyond rounding);
# - share_3med = share of |e| >= 3 x median |e|; NA when median |e| <= tol
#   (C6 ruling, 2026-12-05: more than half of the steps neutral);
# - share_neutral = share of |e| <= tol; median_abs is reported beside.
kn_q_tail_stats <- function(e, fitness_scale = 1) {
  n <- length(e)
  if (!n) return(c(sd = NA_real_, kurtosis = NA_real_, share_3med = NA_real_, median_abs = NA_real_,
                   share_neutral = NA_real_, n = 0))
  tol <- 1e-12 * max(1, abs(fitness_scale))
  d <- e - mean(e)
  m2 <- mean(d^2)
  med <- stats::median(abs(e))
  c(sd = if (n >= 2L) stats::sd(e) else NA_real_,
    kurtosis = if (sqrt(m2) > tol) mean(d^4) / m2^2 - 3 else NA_real_,
    share_3med = if (med > tol) mean(abs(e) >= 3 * med) else NA_real_, median_abs = med,
    share_neutral = mean(abs(e) <= tol), n = n)
}
kn_q_effects <- function(ls, W = KNQ$W, n = KNQ$n_effects, measure = "effects") {
  kn_q_set_seed(kn_q_key(ls, measure))
  pts <- kn_q_omega(n, W, ls$k0, ls$lo, ls$hi)
  lr <- kn_q_local_rug(ls, pts, keep_effects = TRUE)
  kn_q_tail_stats(lr$effects, fitness_scale = mean(abs(lr$f0)))
}

# ---- 9.2 Patchiness -----------------------------------------------------------------------
# One-way decomposition of l (m x M matrix, one column per neighbourhood;
# columns with a missing value dropped).
kn_q_anova <- function(l) {
  l <- as.matrix(l)
  m <- nrow(l)
  l <- l[, colSums(is.finite(l)) == m, drop = FALSE]
  Mk <- ncol(l)
  if (Mk < 2L || m < 2L) return(c(v_between = NA_real_, v_within = NA_real_, share = NA_real_, n_nbhd = Mk))
  cm <- colMeans(l)
  gm <- mean(l)
  msb <- m * sum((cm - gm)^2) / (Mk - 1L)
  msw <- sum((l - matrix(cm, m, Mk, byrow = TRUE))^2) / (Mk * (m - 1L))
  vb <- max(0, (msb - msw) / m)
  c(v_between = vb, v_within = msw, share = if (vb + msw > 0) vb / (vb + msw) else 0, n_nbhd = Mk)
}
kn_q_patchiness <- function(ls, r, M = KNQ$M, m = KNQ$m, W = KNQ$W, floor_s = KNQ$floor_s) {
  kn_q_set_seed(kn_q_key(ls, paste0("patchiness|", r)))
  centres <- kn_q_omega(M, W, ls$k0, ls$lo, ls$hi)
  members <- kn_q_move(centres[rep(seq_len(M), each = m), , drop = FALSE], r, ls$lo, ls$hi)
  s <- kn_q_local_rug(ls, members)
  # n_floored (C6 note 15): members whose s is at or below the floor; where
  # exact plateaus lie beside slopes the floor, not the landscape, sets V_B.
  c(kn_q_anova(matrix(log(pmax(s, floor_s)), nrow = m)), n_floored = sum(s <= floor_s, na.rm = TRUE))
}

# Share of the variance of l over n points of Omega_W that lies between the
# dominant-component labels (softmax gates only; NA otherwise). 0 with one
# label or no variance.
kn_q_gate_contrast <- function(ls, n = KNQ$n_contrast, W = KNQ$W, floor_s = KNQ$floor_s) {
  if (ls$gate != "softmax") return(c(contrast = NA_real_, var_log_rug = NA_real_, n_floored = NA_real_))
  kn_q_set_seed(kn_q_key(ls, "gate_contrast"))
  pts <- kn_q_omega(n, W, ls$k0, ls$lo, ls$hi)
  s <- kn_q_local_rug(ls, pts)
  nf <- sum(s <= floor_s, na.rm = TRUE)
  l <- log(pmax(s, floor_s))
  dom <- ls$dom(pts)
  ok <- is.finite(l)
  l <- l[ok]; dom <- dom[ok]
  tot <- sum((l - mean(l))^2)
  if (tot <= 0 || length(unique(dom)) < 2L) return(c(contrast = 0, var_log_rug = stats::var(l), n_floored = nf))
  between <- sum(tapply(l, dom, function(v) length(v) * (mean(v) - mean(l))^2))
  c(contrast = between / tot, var_log_rug = stats::var(l), n_floored = nf)
}

# ---- 9.3 Patch size ------------------------------------------------------------------------
# Per landscape: agree_s = share of pairs (x, x moved by s) with the same
# dominant component (softmax gates only).
kn_q_agreement <- function(ls, s_values = KNQ$agree_s, n = KNQ$n_agree, W = KNQ$W) {
  if (ls$gate != "softmax") return(stats::setNames(rep(NA_real_, length(s_values)), paste0("agree_s", s_values)))
  kn_q_set_seed(kn_q_key(ls, "agreement"))
  x <- kn_q_omega(n, W, ls$k0, ls$lo, ls$hi)
  dx <- ls$dom(x)
  a <- vapply(s_values, function(s) mean(ls$dom(kn_q_move(x, s, ls$lo, ls$hi)) == dx), numeric(1))
  stats::setNames(a, paste0("agree_s", s_values))
}
# Per condition: the s at which A(s) (A(0) = 1, linear interpolation between
# the listed distances) first equals (1 + mean(1/J)) / 2. Inf ("above 16")
# when A stays above that level.
kn_q_patch_size <- function(s, A, J) {
  half <- (1 + mean(1 / J)) / 2
  s <- c(0, s); a <- c(1, A)
  if (anyNA(a) || is.na(half)) return(NA_real_)   # J missing: NA, never "above 16"
  below <- which(a <= half)
  if (!length(below)) return(Inf)
  i <- below[1L]
  if (i == 1L) return(0)
  s[i - 1L] + (a[i - 1L] - half) / (a[i - 1L] - a[i]) * (s[i] - s[i - 1L])
}
# tab: rows of kn_qualify_landscape(); groups by `by`; A(s) = mean over rows.
kn_q_patch_size_table <- function(tab, by = c("condition_id", "generator"), s_values = KNQ$agree_s) {
  cols <- paste0("agree_s", s_values)
  g <- split(tab, tab[by], drop = TRUE)
  do.call(rbind, lapply(g, function(d) {
    A <- colMeans(d[, cols, drop = FALSE])
    ps <- kn_q_patch_size(s_values, A, d$J)
    cbind(d[1L, by, drop = FALSE], n = nrow(d), half_level = (1 + mean(1 / d$J)) / 2,
          as.data.frame(t(A)), patch_size = ps,
          patch_size_label = if (is.na(ps)) NA_character_ else if (is.infinite(ps)) "above 16" else format(signif(ps, 4)),
          row.names = NULL)
  }))
}

# ---- 9.4 Fitness correlation by distance ----------------------------------------------------
kn_q_correlation <- function(ls, d_values = KNQ$cor_d, n = KNQ$n_cor, W = KNQ$W_cor) {
  notes <- character(0)
  r <- vapply(d_values, function(d) {
    kn_q_set_seed(kn_q_key(ls, paste0("cor|", d)))
    a <- kn_q_omega(n, W, ls$k0, ls$lo, ls$hi)
    b <- kn_q_move(a, d, ls$lo, ls$hi)
    ok <- ls$viable(a) & ls$viable(b)
    if (sum(ok) < KNQ$cor_min_pairs) { notes <<- c(notes, sprintf("d%d: %d viable pairs", d, sum(ok))); return(NA_real_) }
    fa <- ls$fit(a[ok, , drop = FALSE]); fb <- ls$fit(b[ok, , drop = FALSE])
    if (stats::sd(fa) == 0 || stats::sd(fb) == 0) { notes <<- c(notes, sprintf("d%d: constant fitness", d)); return(NA_real_) }
    stats::cor(fa, fb)
  }, numeric(1))
  list(cor = stats::setNames(r, paste0("cor_d", d_values)), note = if (length(notes)) paste(notes, collapse = "; ") else "")
}

# ---- 9.5 Peaks by hill climbing -------------------------------------------------------------
# Steepest ascent from n starts of Omega_W: move to the fittest neighbour
# inside [lo, hi] if it is strictly fitter (ties: the first in the order gains
# 1..n, losses 1..n); else stop (a local peak). At most max_steps moves.
# Distinct peaks, their heights and peak_sd are taken over the starts that
# reached a peak; peak_sd_basin over the same starts (all, when all converge).
kn_q_peaks <- function(ls, n = KNQ$n_peaks, W = KNQ$W, max_steps = KNQ$max_steps, details = FALSE) {
  kn_q_set_seed(kn_q_key(ls, "peaks"))
  m <- ls$n_chr
  start <- kn_q_omega(n, W, ls$k0, ls$lo, ls$hi)
  K <- start
  f <- ls$fit(K)
  steps <- integer(n)
  active <- rep(TRUE, n)
  for (it in seq_len(max_steps)) {
    idx <- which(active)
    if (!length(idx)) break
    na <- length(idx)
    rows <- rep(seq_len(na), each = 2L * m)
    chr <- rep(c(seq_len(m), seq_len(m)), times = na)
    dir <- rep(rep(c(1L, -1L), each = m), times = na)
    NB <- K[idx[rows], , drop = FALSE]
    pos <- cbind(seq_along(rows), chr)
    NB[pos] <- NB[pos] + dir
    inb <- NB[pos] >= ls$lo[chr] & NB[pos] <= ls$hi[chr]
    fn <- rep(-Inf, length(rows))
    if (any(inb)) fn[inb] <- ls$fit(NB[inb, , drop = FALSE])
    Fm <- matrix(fn, nrow = na, byrow = TRUE)          # row i: gains 1..m, losses 1..m
    best <- apply(Fm, 1L, which.max)                   # first maximum
    fb <- Fm[cbind(seq_len(na), best)]
    better <- is.finite(fb) & fb > f[idx]
    if (any(better)) {
      sel <- (which(better) - 1L) * 2L * m + best[better]
      K[idx[better], ] <- NB[sel, , drop = FALSE]
      f[idx[better]] <- fb[better]
      steps[idx[better]] <- steps[idx[better]] + 1L
    }
    active[idx[!better]] <- FALSE
  }
  conv <- !active
  lab <- apply(K, 1L, paste, collapse = ".")
  distinct <- conv & !duplicated(ifelse(conv, lab, NA_character_), incomparables = NA)
  hd <- f[distinct]
  out <- c(peaks_starts = n, peaks_converged = sum(conv), peaks_distinct = sum(distinct),
           peak_steps_median = if (any(conv)) stats::median(steps[conv]) else NA_real_,
           peak_height_median = if (length(hd)) stats::median(hd) else NA_real_,
           peak_sd = if (length(hd) >= 3L) stats::sd(hd) else NA_real_,
           peak_sd_basin = if (sum(conv) >= 2L) stats::sd(f[conv]) else NA_real_)
  if (details) attr(out, "details") <- list(start = start, end = K, steps = steps, converged = conv, height = f)
  out
}

# ---- Columns of 10_landscape_metrics.R (kept), incl. 9.6 --------------------------------------
# Reproduces metrics(x, sim) of the copied script for the same seed: there the
# seed is rc_seed_of("expansion_qualify|<id>|<sim>"); here it defaults to
# kn_q_seed(qual|<id>|<generator>|existing). With cor = TRUE its old
# correlations (d = 1..6, unbounded walks of 0-4 steps) are computed first, as
# in the original, so the random numbers line up; with cor = FALSE they are
# skipped and not returned.
kn_q_existing <- function(ls, seed = NULL, cor = FALSE) {
  N_CHR <- ls$n_chr
  founder <- ls$k0
  one_step <- function(k) {
    n <- length(k)
    rbind(t(vapply(seq_len(n), function(c) { x <- k; x[c] <- x[c] + 1L; x }, integer(n))),
          t(vapply(seq_len(n), function(c) { x <- k; x[c] <- x[c] - 1L; x }, integer(n))))
  }
  key_of <- function(k) apply(matrix(k, ncol = N_CHR), 1L, paste, collapse = ".")
  walk <- function(n) {
    k <- founder
    for (s in seq_len(n)) { c <- sample.int(N_CHR, 1L); k[c] <- k[c] + sample(c(-1L, 1L), 1L) }
    k
  }
  away <- function(k, d) {
    c <- sample.int(N_CHR, d)
    k[c] <- k[c] + sample(c(-1L, 1L), d, replace = TRUE)
    k
  }
  viable <- function(k) ls$viable(matrix(as.integer(k), ncol = N_CHR))
  fit <- function(k) ls$fit(matrix(as.integer(k), ncol = N_CHR))
  f0 <- fit(founder)
  n1 <- matrix(one_step(founder), ncol = N_CHR)
  v1 <- viable(n1); f1 <- fit(n1)
  e1 <- f1 - f0
  n2 <- do.call(rbind, lapply(seq_len(nrow(n1)), function(i) one_step(n1[i, ])))
  n2 <- unique(n2)
  n2 <- n2[!(key_of(n2) %in% c(key_of(founder), key_of(n1))), , drop = FALSE]
  v2 <- viable(n2); f2 <- fit(n2)
  if (is.null(seed)) seed <- kn_q_seed(kn_q_key(ls, "existing"))
  RNGkind("Mersenne-Twister", "Inversion", "Rejection")
  set.seed(seed)
  notes <- character(0)
  cors <- NULL
  if (cor) cors <- vapply(1:6, function(d) {
    pairs <- replicate(400L, { a <- walk(sample(0:4, 1L)); c(a, away(a, d)) })
    a <- t(pairs[seq_len(N_CHR), , drop = FALSE]); b <- t(pairs[N_CHR + seq_len(N_CHR), , drop = FALSE])
    ok <- viable(a) & viable(b)
    if (sum(ok) < 20L) { notes <<- c(notes, sprintf("d%d: %d viable pairs", d, sum(ok))); return(NA_real_) }
    fa <- fit(a[ok, , drop = FALSE]); fb <- fit(b[ok, , drop = FALSE])
    if (stats::sd(fa) == 0 || stats::sd(fb) == 0) { notes <<- c(notes, sprintf("d%d: constant fitness", d)); return(NA_real_) }
    stats::cor(fa, fb)
  }, numeric(1))
  pts <- t(replicate(200L, walk(sample(0:4, 1L))))
  pts <- pts[viable(pts), , drop = FALSE]
  peak <- zero <- numeric(0)
  for (i in seq_len(nrow(pts))) {
    nb <- matrix(one_step(pts[i, ]), ncol = N_CHR)
    nb <- nb[viable(nb), , drop = FALSE]
    fp <- fit(pts[i, ]); fn <- fit(nb)
    peak <- c(peak, all(fn < fp))
    zero <- c(zero, mean(abs(fn - fp) <= 1e-12 * max(1, abs(fp))))
  }
  q <- stats::quantile(e1[v1], c(0.05, 0.25, 0.5, 0.75, 0.95), names = FALSE)
  out <- data.frame(founder_fitness = f0, one_step_sd = stats::sd(e1[v1]),
             one_step_q05 = q[1], one_step_q25 = q[2], one_step_q50 = q[3], one_step_q75 = q[4], one_step_q95 = q[5],
             one_step_share_up = mean(e1[v1] > 0), one_step_share_zero = mean(abs(e1[v1]) <= 1e-12 * max(1, abs(f0))),
             viable_1 = mean(v1), f_le0_1 = mean(f1[v1] <= 0), n_two_step = nrow(n2), viable_2 = mean(v2),
             f_le0_2 = mean(f2[v2] <= 0), founder_local_peak = all(f1[v1] < f0))
  if (cor) out <- cbind(out, data.frame(cor_d1 = cors[1], cor_d2 = cors[2], cor_d3 = cors[3], cor_d4 = cors[4],
                                        cor_d5 = cors[5], cor_d6 = cors[6],
                                        cor_note = if (length(notes)) paste(notes, collapse = "; ") else ""))
  cbind(out, data.frame(walk_points = nrow(pts), walk_local_peak = if (length(peak)) mean(peak) else NA_real_,
                        walk_zero_steps = if (length(zero)) mean(zero) else NA_real_))
}

# ---- One row per landscape and generator ---------------------------------------------------------
kn_qualify_landscape <- function(ls, M = KNQ$M, radii = KNQ$radii) {
  stopifnot(inherits(ls, "kn_qual_landscape"))
  row <- data.frame(landscape_id = ls$landscape_id, generator = ls$generator, gate = ls$gate, J = ls$J,
                    eta = ls$eta, wavelength_span = ls$wavelength_span, stringsAsFactors = FALSE)
  row <- cbind(row, kn_q_existing(ls))
  t16 <- kn_q_effects(ls, KNQ$W, measure = "effects")
  t4 <- kn_q_effects(ls, KNQ$W_near, measure = "effects_near")
  row$effect_sd <- t16[["sd"]]; row$kurtosis <- t16[["kurtosis"]]; row$share_3med <- t16[["share_3med"]]
  row$median_abs_effect <- t16[["median_abs"]]; row$share_neutral <- t16[["share_neutral"]]; row$n_effects <- t16[["n"]]
  row$effect_sd_near <- t4[["sd"]]; row$kurtosis_near <- t4[["kurtosis"]]; row$share_3med_near <- t4[["share_3med"]]
  for (r in radii) {
    p <- kn_q_patchiness(ls, r, M = M)
    row[[paste0("vb_r", r)]] <- p[["v_between"]]
    row[[paste0("vw_r", r)]] <- p[["v_within"]]
    row[[paste0("share_r", r)]] <- p[["share"]]
    row[[paste0("nbhd_r", r)]] <- p[["n_nbhd"]]
    row[[paste0("floored_r", r)]] <- p[["n_floored"]]
  }
  gc <- kn_q_gate_contrast(ls)
  row$gate_contrast <- gc[["contrast"]]; row$var_log_rug <- gc[["var_log_rug"]]; row$floored_contrast <- gc[["n_floored"]]
  row <- cbind(row, as.data.frame(t(kn_q_agreement(ls))))
  cr <- kn_q_correlation(ls)
  row <- cbind(row, as.data.frame(t(cr$cor)))
  row$cor_note <- cr$note
  row <- cbind(row, as.data.frame(t(kn_q_peaks(ls))))
  row
}

# ---- 9.7 From the true populations ----------------------------------------------------------------
# Trajectory table: data.frame(day, karyotype, cells), karyotype as "2.2.….2"
# (copy numbers joined by "."). One row per karyotype and record day.
kn_q_traj_from_snapshots <- function(snapshots) {
  rows <- lapply(names(snapshots), function(d) {
    pop <- snapshots[[d]]
    if (!length(pop)) return(data.frame(day = as.numeric(d), karyotype = NA_character_, cells = 0))
    data.frame(day = as.numeric(d), karyotype = names(pop), cells = as.numeric(pop), stringsAsFactors = FALSE)
  })
  do.call(rbind, rows)
}
kn_q_parse <- function(labels, n_chr) {
  parts <- strsplit(labels, ".", fixed = TRUE)
  if (any(lengths(parts) != n_chr)) stop("a karyotype label does not have ", n_chr, " copy numbers", call. = FALSE)
  matrix(as.integer(unlist(parts, use.names = FALSE)), ncol = n_chr, byrow = TRUE)
}
# Informative (part E rule): a karyotype other than the founder holds >= 1% of
# the cells on some record day up to the last training day. R = karyotypes
# holding >= 1% on such a day (the founder included when it does), inside
# copy numbers 1-8 and the landscape's rule (outside ones counted, n_R_outside).
# patches_crossed = distinct dom(k) over R (softmax gates only). rug_f over R
# with copy numbers 1-8; max_div_prob = largest 0.1 f over R.
kn_qualify_population <- function(ls, traj, last_training_day, population_id = NA_character_,
                                  threshold = KNQ$threshold) {
  stopifnot(inherits(ls, "kn_qual_landscape"), all(c("day", "karyotype", "cells") %in% names(traj)))
  founder <- paste(ls$k0, collapse = ".")
  traj <- traj[!is.na(traj$karyotype) & traj$cells > 0, , drop = FALSE]
  if (anyDuplicated(traj[, c("day", "karyotype")]))
    stop("repeated (day, karyotype) rows in the trajectory table: one row per karyotype and day", call. = FALSE)
  days_all <- sort(unique(c(traj$day)))
  tot <- tapply(traj$cells, traj$day, sum)
  traj$share <- traj$cells / as.numeric(tot[as.character(traj$day)])
  first <- NA_real_; first_share <- NA_real_
  for (d in days_all) {
    x <- traj[traj$day == d & traj$karyotype != founder, , drop = FALSE]
    s <- if (nrow(x)) max(x$share) else 0
    if (s >= threshold) { first <- d; first_share <- s; break }
  }
  hit <- traj[traj$day <= last_training_day & traj$share >= threshold, , drop = FALSE]
  R_all <- unique(hit$karyotype)
  # Karyotypes outside the qualification range (copy numbers 1-8 and the
  # landscape's own rule; DEFINITION 13b.4; only ABM-alfak can reach 9 and
  # above) are left out of R and of every measure on R; they are counted.
  # Shares keep all cells in the denominator.
  inside <- if (length(R_all)) {
    KA <- kn_q_parse(R_all, ls$n_chr)
    rowSums(KA < matrix(ls$lo, nrow(KA), ls$n_chr, byrow = TRUE) | KA > matrix(ls$hi, nrow(KA), ls$n_chr, byrow = TRUE)) == 0L
  } else logical(0)
  R <- R_all[inside]
  # informative: the part E rule as frozen (any non-founder karyotype, inside
  # the range or not). informative_1_8: the same rule over karyotypes inside it.
  inf18 <- any(hit$karyotype != founder & hit$karyotype %in% R)
  row <- data.frame(population_id = population_id, landscape_id = ls$landscape_id, generator = ls$generator,
                    last_training_day = last_training_day, record_days_with_cells = length(days_all),
                    first_day_1pct = first, share_on_first_day = first_share,
                    informative = !is.na(first) && first <= last_training_day, informative_1_8 = inf18,
                    n_R = length(R), n_R_outside = sum(!inside),
                    max_share_outside = if (any(!inside)) max(hit$share[hit$karyotype %in% R_all[!inside]]) else 0,
                    stringsAsFactors = FALSE)
  if (!length(R)) {
    row$patches_crossed <- NA_integer_; row$patches <- NA_character_
    row$rug_max <- NA_real_; row$rug_min <- NA_real_; row$rug_missing <- 0L
    row$max_div_prob <- NA_real_; row$div_prob_above_1 <- NA
    return(row)
  }
  K <- kn_q_parse(R, ls$n_chr)
  if (ls$gate == "softmax") {
    dm <- sort(unique(ls$dom(K)))
    row$patches_crossed <- length(dm); row$patches <- paste(dm, collapse = ",")
  } else { row$patches_crossed <- NA_integer_; row$patches <- NA_character_ }
  rug <- kn_q_local_rug(ls, K)
  row$rug_max <- if (any(!is.na(rug))) max(rug, na.rm = TRUE) else NA_real_
  row$rug_min <- if (any(!is.na(rug))) min(rug, na.rm = TRUE) else NA_real_
  row$rug_missing <- sum(is.na(rug))
  row$max_div_prob <- KNQ$dt * max(ls$fit(K))
  row$div_prob_above_1 <- row$max_div_prob > 1
  row
}

# ---- 9.8 Rules ---------------------------------------------------------------------------------------
# All rules take tables of kn_qualify_landscape() / kn_qualify_population()
# rows with a condition_id column added by the caller, and are computed per
# generator. "Not evaluable" (no rows, missing statistics, missing controls)
# counts as not met.
# Rulings (main session after the C6 audit, 2026-12-05):
# - Q1-Q3 are landscape properties and are DECIDED on the ABM-Karst rows
#   (decide_on, 15 base landscapes); the ABM-alfak rows are computed and shown
#   beside (decides = FALSE). Q4 and Q5 are per generator.
# - Q1: V_B decides (Tao); S is reported with the same rule. The pooled 95th
#   percentile decides; each control's own 95th percentile is reported beside.
# - Q3: read on paired differences by base landscape (eta = 0.5 minus equal
#   heights); met when their median is > 0.

# Controls that have no row for generator g (empty when all are present).
kn_q_missing_controls <- function(tab, g, controls) {
  controls[!vapply(controls, function(cd) any(tab$generator == g & tab$condition_id == cd), logical(1))]
}

# Q1. patch_of: named integer vector, rule condition -> patch level (2 or 4);
# the radius is the patch level; these rows have in_rule = TRUE. beside: named
# list, condition -> radii, for rows shown beside (global mixture, equal
# heights): computed the same way, in_rule = FALSE, never in the verdict.
# controls: the four single-wavelength control conditions; every one must have
# rows for the generator, else the generator's rows are not evaluable (note
# and a warning). Threshold: the 95th percentile (type 7) over all their base
# landscapes pooled; "above" is strictly greater.
kn_q_rule_q1 <- function(tab, controls, patch_of, beside = list(), decide_on = "abm_karst",
                         q = KNQ$q1_quantile, min_share = KNQ$q1_min_share) {
  jobs <- c(lapply(names(patch_of), function(cd) list(cd = cd, r = patch_of[[cd]], in_rule = TRUE)),
            unlist(lapply(names(beside), function(cd) lapply(beside[[cd]], function(r) list(cd = cd, r = r, in_rule = FALSE))),
                   recursive = FALSE))
  out <- list()
  for (g in unique(tab$generator)) {
    miss <- kn_q_missing_controls(tab, g, controls)
    if (length(miss)) warning(sprintf("Q1, %s: no rows for control(s) %s; not evaluable", g, paste(miss, collapse = ", ")), call. = FALSE)
    for (jb in jobs) for (st in c("vb", "share")) {
      col <- paste0(st, "_r", jb$r)
      ctl <- tab[[col]][tab$generator == g & tab$condition_id %in% controls]
      per <- vapply(controls, function(cd) {
        x <- tab[[col]][tab$generator == g & tab$condition_id == cd]
        if (length(x) && !anyNA(x)) stats::quantile(x, q, names = FALSE, type = 7) else NA_real_
      }, numeric(1))
      v <- tab[[col]][tab$generator == g & tab$condition_id == jb$cd]
      thr <- if (!length(miss) && length(ctl) && !anyNA(ctl)) stats::quantile(ctl, q, names = FALSE, type = 7) else NA_real_
      evaluable <- length(v) > 0L && !anyNA(v) && !is.na(thr)
      n_above <- if (evaluable) sum(v > thr) else NA_integer_
      note <- c(if (length(miss)) paste("missing controls:", paste(miss, collapse = ", ")),
                if (!length(v)) "no rows" else if (anyNA(v)) "missing values",
                if (!length(miss) && length(ctl) && anyNA(ctl)) "missing control values")
      out[[length(out) + 1L]] <- data.frame(
        generator = g, condition_id = jb$cd, statistic = if (st == "vb") "V_B" else "S", deciding = st == "vb",
        in_rule = jb$in_rule, decides = st == "vb" && jb$in_rule && g == decide_on,
        radius = jb$r, n_controls = length(ctl), threshold = thr, n = length(v), n_above = n_above,
        share_above = if (evaluable) n_above / length(v) else NA_real_, evaluable = evaluable,
        rule_met = evaluable && n_above / length(v) >= min_share,
        per_control_p95 = paste(sprintf("%s=%.4g", controls, per), collapse = ";"),
        max_control_p95 = if (anyNA(per)) NA_real_ else max(per),
        share_above_max_control = if (length(v) && !anyNA(v) && !anyNA(per)) mean(v > max(per)) else NA_real_,
        note = paste(note, collapse = "; "), stringsAsFactors = FALSE)
    }
  }
  do.call(rbind, out)
}
# Q1 verdict: over the rows with in_rule and the V_B statistic, per generator;
# `decides` marks the generator whose verdict counts (decide_on). Met when
# every rule condition meets the rule (a not-evaluable row does not).
kn_q_rule_q1_verdict <- function(q1, decide_on = "abm_karst") {
  d <- q1[q1$deciding & q1$in_rule, , drop = FALSE]
  do.call(rbind, lapply(split(d, d$generator), function(x)
    data.frame(generator = x$generator[1L], decides = x$generator[1L] == decide_on, conditions = nrow(x),
               evaluable = sum(x$evaluable), met = sum(x$rule_met), q1_met = all(x$rule_met), stringsAsFactors = FALSE)))
}

# Q2. For each patchy condition: median kurtosis over its landscapes with
# wavelength_span >= 4, above the median of each single-wavelength control.
# Every control must have rows for the generator, else not evaluable.
kn_q_rule_q2 <- function(tab, controls, patchy, span_min = KNQ$q2_span, decide_on = "abm_karst") {
  out <- list()
  for (g in unique(tab$generator)) {
    miss <- kn_q_missing_controls(tab, g, controls)
    if (length(miss)) warning(sprintf("Q2, %s: no rows for control(s) %s; not evaluable", g, paste(miss, collapse = ", ")), call. = FALSE)
    cm <- vapply(controls, function(cd) {
      x <- tab$kurtosis[tab$generator == g & tab$condition_id == cd]
      if (length(x) && !anyNA(x)) stats::median(x) else NA_real_
    }, numeric(1))
    for (cd in patchy) {
      sel <- tab$generator == g & tab$condition_id == cd & !is.na(tab$wavelength_span) & tab$wavelength_span >= span_min
      k <- tab$kurtosis[sel]
      med <- if (length(k) && !anyNA(k)) stats::median(k) else NA_real_
      evaluable <- !is.na(med) && !anyNA(cm)
      out[[length(out) + 1L]] <- data.frame(generator = g, condition_id = cd, decides = g == decide_on,
                                            n_subset = sum(sel), median_kurtosis = med,
                                            max_control_median = if (anyNA(cm)) NA_real_ else max(cm),
                                            control_medians = paste(sprintf("%s=%.4g", controls, cm), collapse = ";"),
                                            evaluable = evaluable, rule_met = evaluable && all(med > cm),
                                            note = if (length(miss)) paste("missing controls:", paste(miss, collapse = ", ")) else
                                              if (!sum(sel)) "no landscape with the wavelength span" else "",
                                            stringsAsFactors = FALSE)
    }
  }
  do.call(rbind, out)
}

# Q3. Paired by base landscape (column paired_by): d = peak_sd(eta = 0.5,
# condition `heights`) - peak_sd(equal heights, condition `equal`); met when
# median(d) > 0. Not evaluable when a condition has no rows, a peak_sd is
# missing, or the base landscapes of the two conditions do not pair one to
# one. The medians of each condition are reported beside, and the landscapes
# and starts that did not reach a peak (columns peaks_starts, peaks_converged).
kn_q_rule_q3 <- function(tab, heights, equal, paired_by = "base_seed", decide_on = "abm_karst") {
  unconv <- function(x) {
    if (!all(c("peaks_starts", "peaks_converged") %in% names(x))) return(c(NA_integer_, NA_integer_))
    u <- x$peaks_starts - x$peaks_converged
    c(sum(u > 0), sum(u))
  }
  do.call(rbind, lapply(unique(tab$generator), function(g) {
    h <- tab[tab$generator == g & tab$condition_id == heights, , drop = FALSE]
    e <- tab[tab$generator == g & tab$condition_id == equal, , drop = FALSE]
    paired <- nrow(h) > 0L && nrow(h) == nrow(e) && !anyDuplicated(h[[paired_by]]) && !anyDuplicated(e[[paired_by]]) &&
      setequal(h[[paired_by]], e[[paired_by]])
    na_h <- sum(is.na(h$peak_sd)); na_e <- sum(is.na(e$peak_sd))
    evaluable <- paired && na_h == 0L && na_e == 0L
    dd <- if (paired) h$peak_sd - e$peak_sd[match(h[[paired_by]], e[[paired_by]])] else numeric(0)
    md <- if (evaluable) stats::median(dd) else NA_real_
    uh <- unconv(h); ue <- unconv(e)
    data.frame(generator = g, heights = heights, equal = equal, decides = g == decide_on,
               n_heights = nrow(h), n_equal = nrow(e), paired = paired, na_heights = na_h, na_equal = na_e,
               paired_n = length(dd), paired_larger = if (evaluable) sum(dd > 0) else NA_integer_,
               median_paired_diff = md,
               median_heights = if (nrow(h) && !na_h) stats::median(h$peak_sd) else NA_real_,
               median_equal = if (nrow(e) && !na_e) stats::median(e$peak_sd) else NA_real_,
               landscapes_unconverged = uh[1] + ue[1], starts_unconverged = uh[2] + ue[2],
               evaluable = evaluable, rule_met = evaluable && md > 0, stringsAsFactors = FALSE)
  }))
}

# Q4. pop: rows of kn_qualify_population() with condition_id (and design, if
# several). The share of base landscapes whose population is informative must
# be >= 1/2; one population per base landscape and group. A condition that
# fails stays in, labelled selection-poor.
# Version 4.1 (DESIGN 9): the production populations come at several rates, one main population per base landscape at its own literature level and an r1 control
# on 23 conditions. This function would stop on both together (more than one population per base landscape); R/kn_rules_v4.R kn_q4_v4() applies the same rule
# per rate set (main: ABM-Karst at least 8 of 15, ABM-alfak at least 3 of 5; r1 control apart) with the pass count by level.
kn_q_rule_q4 <- function(pop, by = intersect(c("condition_id", "generator", "design"), names(pop)),
                         min_share = KNQ$q4_min_share) {
  g <- split(pop, pop[by], drop = TRUE)
  do.call(rbind, lapply(g, function(d) {
    if (anyDuplicated(d$landscape_id)) stop("more than one population per base landscape in a Q4 group", call. = FALSE)
    s <- mean(d$informative)
    cbind(d[1L, by, drop = FALSE], n_landscapes = nrow(d), n_informative = sum(d$informative), share = s,
          label = if (s >= min_share) "informative" else "selection-poor", row.names = NULL)
  }))
}

# Q5 (reported, no pass rule). Share of populations crossing >= 2 patches,
# by group; below 20% the group is labelled "mixed between data sets".
kn_q_rule_q5 <- function(pop, by = intersect(c("condition_id", "generator", "design"), names(pop)),
                         min_share = KNQ$q5_min_share) {
  g <- split(pop, pop[by], drop = TRUE)
  do.call(rbind, lapply(g, function(d) {
    pc <- d$patches_crossed
    ok <- !is.na(pc)
    s <- if (any(ok)) mean(pc[ok] >= 2L) else NA_real_
    cbind(d[1L, by, drop = FALSE], n_populations = nrow(d), n_evaluable = sum(ok), n_crossing_2 = sum(pc[ok] >= 2L),
          share = s, label = if (is.na(s)) "not evaluable" else if (s < min_share) "mixed between data sets" else "mixed within data sets",
          row.names = NULL)
  }))
}
