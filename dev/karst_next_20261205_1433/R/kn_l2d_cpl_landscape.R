# L2d, stage C, step C.3: the R constructor of the landscape family C (family code 11), design/D2d_COUPLING_r2.md
# sections 2.2, 4, 5.3, 12.1, 14.1 and 15.2, 15.3, 15.7.
#
# A landscape of family C is a GRF background (the study's patchy mixture MG-J3-P4-g of base seed S, scaled by
# sqrt(1 - w)) plus an additive layer: f(k) = f_B(k) + sum over chromosomes of tab[c, k_c]; the layer is a chain of
# steps with correlation phi between successive steps, phi solved per base landscape so that the measured coupling
# `cpl` on the near region reaches the set level, tau set so that the layer's share of the one-step variance is w.
#
# Source order (the compiled evaluator must be the PATCHED library, R/kn_l2d_cpl_landscape.patch):
#   source(file.path(KN_STUDY, "R", "kn_l2d_cpl_landscape.R")); kn_cpl_setup(<patched code copy>, <its library or NULL>)
# kn_cpl_setup() sets ROUND_HOME, sources sim/sim_api.R and sim/landscape/kn_landscape.R of that copy, loads the
# simulators (RVSIM_LIB if given: the prebuilt library, checked against the sources; else compiled in a temp folder)
# and compiles the measure kernel R/kn_l2d_cpl_measure.cpp.
#
# Nothing here reads a population, a data set, a fit or a forecast. Every draw is seeded from a key without a path.
# Spec decisions of Tao at S-C0 (2026-12-20) that change the note's text are in KN_CPL_SETTINGS below.

# ---- constants -----------------------------------------------------------------------------------------
KN_CPL <- list(
  n_chr = 22L, founder_cn = 2L,
  share = 0.6,                      # w: the layer's share of the one-step variance (S-C0: 0.6)
  region_W = 4L,                    # the near region (walks of 0 to 4 steps), 6.1
  n_solve = 4000L, n_qual = 4000L,  # the solve sample and the independent sample, 4.4 and 11.2
  grid = seq(1, -1, by = -0.1), n_bisect = 30L,
  levels = c(-0.5, -0.25, 0, 0.25), # the solved levels; `str` is the straight-line level (phi = 1)
  twin_level = -0.25,               # the hinge twin is built from this level (section 8)
  beta_alfak = 4.9e-4,              # ABM-alfak's rate formula at the literature level lit2 (11.2 c)
  reject_share = 0.5, max_attempt = 9L,   # founder rule 4.7; the background's attempt number 12.1 (iii)
  slots = 169001:169015, reserves = 169031:169040, alfak_slots = 1:5, cap = 3L,   # 12.1
  law_layers = 2000L, law_phis = c(-1, -0.9, -0.5, -0.25, 0, 0.25, 0.5, 0.9, 1)
)

# Tolerances of 11.2 (the sets of gates this file can evaluate on a landscape), and the settings of Tao at S-C0
# that change the note's text. Nothing here was chosen with a fit or a forecast in view.
KN_CPL_SETTINGS <- list(
  tol_a_stored = 1e-9,    # (a) cpl recomputed vs the constructor's stored value
  tol_a_set = 0.001,      # (a) cpl on the solve sample vs the set level
  tol_b = 0.03,           # (b) cpl on an independent sample vs the set level
  tol_c = 0.001,          # (c) ABM-alfak's GRF style and rate formula vs (b)
  tol_share = 0.03,       # 11.4 on the independent sample
  # Tao, S-C0, 2026-12-20: the bound of "spans" in 11.6 is 0.7 (not one half); the gate itself lives in C.5's
  # pre-fit step, which reads these two numbers from here. "rises" needs at least 5 bases with a slope.
  spans_bound = 0.7, rises_min_bases = 5L,
  # Tao, S-C0: a miss of (a) or (c) of 11.2 stays stop S-C2 (the note calls it a defect of the code).
  miss_of_a_or_c_is_stop = TRUE
)

# ---- setup ---------------------------------------------------------------------------------------------
kn_cpl_setup <- function(code_home, lib = NULL, study = Sys.getenv("KN_STUDY", "")) {
  code_home <- normalizePath(code_home, mustWork = TRUE)
  Sys.setenv(ROUND_HOME = code_home)
  if (!is.null(lib)) Sys.setenv(RVSIM_LIB = normalizePath(lib, mustWork = TRUE)) else Sys.unsetenv("RVSIM_LIB")
  source(file.path(code_home, "sim", "sim_api.R"), local = FALSE)
  source(file.path(code_home, "sim", "landscape", "kn_landscape.R"), local = FALSE)
  rv_load_simulators()
  if (!exists("rv_cpl_parts_cpp", mode = "function")) stop("The loaded simulators are not the patched ones (no rv_cpl_parts_cpp).", call. = FALSE)
  if (!nzchar(study)) stop("Set KN_STUDY to the study folder.", call. = FALSE)
  Rcpp::sourceCpp(file.path(study, "R", "kn_l2d_cpl_measure.cpp"), cacheDir = file.path(tempdir(), "cpl_measure_cache"), env = globalenv())
  invisible(code_home)
}

# ---- keys, ids, hexadecimal text (15.3, 15.7) -----------------------------------------------------------
kn_cpl_hex <- function(x) sprintf("%a", x)
kn_cpl_unhex <- function(x) as.numeric(x)

kn_cpl_key <- function(S, what) sprintf("cpl|%d|%s", as.integer(S), what)   # what: layer, anchor, solve

# `m0p50` etc.: m = minus, p = plus, the set level to two decimals; no ".", "-" or "+" (they are separators of the split guard)
kn_cpl_level_id <- function(level) {
  if (is.character(level)) { stopifnot(level %in% c("str", "hng")); return(level) }
  stopifnot(is.finite(level), abs(level) < 1)
  sprintf("%s0p%02d", if (level < 0) "m" else "p", as.integer(round(abs(level) * 100)))
}
kn_cpl_level_of_id <- function(id) {
  vapply(id, function(i) {
    if (i %in% c("str", "hng")) return(NA_real_)
    m <- regmatches(i, regexec("^([mp])0p([0-9]{2})$", i))[[1L]]
    if (length(m) != 3L) stop("Not a level id: ", i, call. = FALSE)
    (if (m[2L] == "m") -1 else 1) * as.integer(m[3L]) / 100
  }, 1, USE.NAMES = FALSE)
}
kn_cpl_condition_id <- function(level_id, event = FALSE) {
  stopifnot(level_id %in% c("str", "m0p50", "m0p25", "p0p00", "p0p25", "hng"))
  if (event && level_id == "hng") stop("The hinge twin has no event condition.", call. = FALSE)
  paste0("CPL-J3P4g-", level_id, if (event) "-chr-x2" else "")
}
kn_cpl_landscape_id <- function(condition_id, S) sprintf("%s__S%d", condition_id, as.integer(S))
# The independent sample of 11.2 (b), (c): 4,000 karyotypes of the near region under this key (the key names abm_karst
# for both styles: (c) is the same sample read in the other style)
kn_cpl_qual_key <- function(landscape_id) sprintf("qual|%s|abm_karst|cpl", landscape_id)
# Resample keys of 15.7 (through km_seed in the later steps); `use` as in the table of 15.7
kn_cpl_resample_key <- function(use, ..., level = NULL, measure = NULL, form = NULL, arm = NULL, condition = NULL) {
  switch(use,
    prefit = sprintf("d1|table|l2d_cpl|prefit|%s|%s", level, measure),
    gate_m3pre = "d1|table|l2d_cpl|gate|m3pre|slope",
    m3 = sprintf("d1|table|l2d_cpl|m3|%s|%s", level, measure),
    gate_m3 = "d1|table|l2d_cpl|gate|m3|slope",
    row = sprintf("d1|table|l2d_cpl|row|%s|%s", level, measure),
    slope = sprintf("d1|table|l2d_cpl|slope|%s|%s|%s|%s", form, measure, arm, condition),
    stop("Unknown resample use: ", use, call. = FALSE))
}

# ---- the region of the solve and of the samples (landscape definition 9.0; note 4.4) ---------------------------
# n karyotypes: t uniform on 0..W, then for each karyotype with t > 0 a chromosome sample and a direction sample; a step
# that would leave [lo_c, hi_c] takes the other direction. Draw order exactly as 4.4 says.
kn_cpl_region <- function(n, W, key, lo = rep(1L, KN_CPL$n_chr), hi = rep(8L, KN_CPL$n_chr)) {
  rng <- kn_rng_save(); on.exit(kn_rng_restore(rng), add = TRUE)
  kn_set_seed(key)
  X <- matrix(KN_CPL$founder_cn, n, KN_CPL$n_chr)
  t <- sample.int(W + 1L, n, replace = TRUE) - 1L
  for (i in seq_len(n)) if (t[i] > 0L) {
    x <- X[i, ]
    cc <- sample.int(KN_CPL$n_chr, t[i], replace = TRUE)
    dd <- sample(c(-1L, 1L), t[i], replace = TRUE)
    for (s in seq_len(t[i])) {
      v <- x[cc[s]] + dd[s]
      if (v < lo[cc[s]] || v > hi[cc[s]]) v <- x[cc[s]] - dd[s]
      x[cc[s]] <- v
    }
    X[i, ] <- x
  }
  X
}

# ---- the layer (4.2) ------------------------------------------------------------------------------------
# Two draws per base seed that every level shares. Step j of a chromosome is the change from j to j + 1 copies.
kn_cpl_layer_draw <- function(S) {
  rng <- kn_rng_save(); on.exit(kn_rng_restore(rng), add = TRUE)
  kn_set_seed(kn_cpl_key(S, "layer"))
  eps <- matrix(stats::rnorm(KN_CPL$n_chr * 7L), KN_CPL$n_chr, 7L)
  kn_set_seed(kn_cpl_key(S, "anchor"))
  anchor <- sample(1:2, KN_CPL$n_chr, replace = TRUE)
  list(eps = eps, anchor = anchor)
}
# The chain: u_a = eps_a at the anchor step a (1 or 2), then u_j = phi u_{j-1} + q eps_j going up, and
# u_1 = phi u_2 + q eps_1 when a = 2; q = sqrt(1 - phi^2). Unit variance, lag-one correlation phi.
kn_cpl_layer_steps <- function(eps, anchor, phi) {
  stopifnot(is.finite(phi), abs(phi) <= 1)
  q <- sqrt(max(0, 1 - phi^2))
  u <- eps
  for (c in seq_len(nrow(eps))) {
    e <- eps[c, ]
    v <- e
    if (anchor[c] == 1L) {
      for (j in 2:7) v[j] <- phi * v[j - 1L] + q * e[j]
    } else {
      for (j in 3:7) v[j] <- phi * v[j - 1L] + q * e[j]
      v[1L] <- phi * v[2L] + q * e[1L]
    }
    u[c, ] <- v
  }
  u
}
# The hinge twin's steps (section 8): steps 3 to 7 replaced by step 2.
kn_cpl_hinge_steps <- function(u) { u[, 3:7] <- u[, 2L]; u }
# h[c, n], n = 1..8 copies: h[, 2] = 0 exactly, h[, 1] = -u_1, h[, n] = h[, n - 1] + u_{n-1} for n = 3..8.
kn_cpl_layer_table <- function(u) {
  h <- matrix(0, nrow(u), 8L)
  h[, 1L] <- -u[, 1L]
  for (n in 3:8) h[, n] <- h[, n - 1L] + u[, n - 1L]
  h
}
kn_cpl_table_sha256 <- function(tab) digest::digest(paste(kn_cpl_hex(as.vector(tab)), collapse = "|"), algo = "sha256", serialize = FALSE)

# ---- measures (2.2, 4.3) --------------------------------------------------------------------------------
.cpl_rate <- function(f, generator = "abm_karst", beta = KN_CPL$beta_alfak) {
  r <- rep(NA_real_, length(f))
  ok <- !is.na(f) & f > 0
  r[ok] <- if (identical(generator, "abm_alfak")) log(1 + 0.1 * f[ok] * (1 - beta)) / 0.1 else log(1 + 0.1 * f[ok]) / 0.1
  dim(r) <- dim(f)
  r
}
.cpl_style <- function(generator) switch(generator, abm_karst = 0L, abm_alfak = 1L, stop("Unknown generator ", generator, call. = FALSE))
.cpl_centre <- function(G, L) { S <- cbind(G, L); S - rowMeans(S, na.rm = TRUE) }
.cpl_ms <- function(G, L) mean(.cpl_centre(G, L)^2, na.rm = TRUE)
# The fitness at X and at the 2 * 22 neighbours (NA where a neighbour is outside [lo, hi])
.cpl_eval_at <- function(ls, X, style, lo, hi) {
  n <- nrow(X); C <- ncol(X)
  rows <- rep(seq_len(n), each = C)
  idx <- cbind(seq_len(n * C), rep(seq_len(C), n))
  up <- X[rows, , drop = FALSE]; dn <- up
  vg <- up[idx] + 1L; vl <- dn[idx] - 1L
  cc <- rep(seq_len(C), n)
  okg <- vg <= hi[cc]; okl <- vl >= lo[cc]
  up[idx] <- ifelse(okg, vg, up[idx]); dn[idx] <- ifelse(okl, vl, dn[idx])
  F0 <- rv_fitness(ls, X, style)
  FG <- rv_fitness(ls, up, style); FG[!okg] <- NA_real_
  FL <- rv_fitness(ls, dn, style); FL[!okl] <- NA_real_
  list(F0 = F0, FG = matrix(FG, n, C, byrow = TRUE), FL = matrix(FL, n, C, byrow = TRUE))
}
# cpl, cpl_slope, cpl_cor, the variance ratio and the number of units from the fitness at X and its neighbours
.cpl_from_fitness <- function(F0, FG, FL, generator = "abm_karst", beta = KN_CPL$beta_alfak) {
  r0 <- .cpl_rate(F0, generator, beta)
  g <- .cpl_rate(FG, generator, beta) - r0
  l <- .cpl_rate(FL, generator, beta) - r0
  s <- kn_cpl_sums_cpp(g, l)
  c(cpl = s$s_num / s$s_den, cpl_slope = 2 * s$p_gl / (s$p_gg + s$p_ll), cpl_cor = s$p_gl / sqrt(s$p_gg * s$p_ll),
    var_ratio = s$p_gg / s$p_ll, n_units = s$n_units)
}
# kn_cpl_measure(landscape, X, generator): the one function used by the solve's check, the qualification and the tests.
# `landscape` is any R landscape of the study's families (G ... V, C); the bounds are its own (landscape definition 9.0).
kn_cpl_measure <- function(landscape, X, generator = "abm_karst", beta = KN_CPL$beta_alfak) {
  C <- ncol(X)
  lo <- if (length(landscape$min_cn)) pmax(1L, as.integer(landscape$min_cn)) else rep(1L, C)
  hi <- if (length(landscape$max_cn)) pmin(8L, as.integer(landscape$max_cn)) else rep(8L, C)
  e <- .cpl_eval_at(landscape, X, .cpl_style(generator), lo, hi)
  .cpl_from_fitness(e$F0, e$FG, e$FL, generator, beta)
}

# ---- the background and the solve ------------------------------------------------------------------------
# The study's patchy mixture MG-J3-P4-g: J = 3, softmax gate at patch 4, gradual boundary (tau 0.3), amplitudes on, height
# field eta 0.5 (DEFINITION 1-5), with its scale c = sqrt(1 - share).
kn_cpl_spec <- function(share = KN_CPL$share) {
  kn_spec_mixture(J = 3, gate = "softmax", patch = 4, boundary = "gradual", amplitudes = TRUE, eta = 0.5, scale = sqrt(1 - share))
}
kn_cpl_background <- function(S, share = KN_CPL$share) kn_landscape(kn_cpl_spec(share), S)

.cpl_cache <- new.env(parent = emptyenv())
kn_cpl_cache_clear <- function() { rm(list = ls(.cpl_cache), envir = .cpl_cache); invisible(TRUE) }

# Everything of one base seed that does not depend on the level: background (scale c_B), solve sample, the background's
# fitness at the sample and its neighbours, B, the layer's draws.
.cpl_context <- function(S, share, W, n, cache = TRUE) {
  key <- paste(S, kn_cpl_hex(share), W, n, sep = "|")
  if (cache && exists(key, envir = .cpl_cache, inherits = FALSE)) return(get(key, envir = .cpl_cache, inherits = FALSE))
  bg <- kn_cpl_background(S, share)
  C <- KN_CPL$n_chr
  lo <- if (length(bg$min_cn)) pmax(1L, as.integer(bg$min_cn)) else rep(1L, C)
  hi <- if (length(bg$max_cn)) pmin(8L, as.integer(bg$max_cn)) else rep(8L, C)
  X <- kn_cpl_region(n, W, kn_cpl_key(S, "solve"), lo, hi)
  e <- .cpl_eval_at(bg, X, 0L, lo, hi)
  ctx <- new.env(parent = emptyenv())
  ctx$S <- as.integer(S); ctx$share <- share; ctx$W <- W; ctx$n <- n
  ctx$bg <- bg; ctx$X <- X; ctx$lo <- lo; ctx$hi <- hi; ctx$e <- e
  ctx$B <- .cpl_ms(e$FG - e$F0, e$FL - e$F0)
  ctx$draw <- kn_cpl_layer_draw(S)
  ctx$grid_C <- NULL
  if (cache) assign(key, ctx, envir = .cpl_cache)
  ctx
}
.cpl_layer_eval <- function(h, X) {
  n <- nrow(X); C <- ncol(X)
  cidx <- rep(seq_len(C), each = n)
  H0 <- matrix(h[cbind(cidx, as.vector(X))], n, C)
  dG <- matrix(h[cbind(cidx, as.vector(pmin(X + 1L, 8L)))], n, C) - H0; dG[X >= 8L] <- NA_real_
  dL <- matrix(h[cbind(cidx, as.vector(pmax(X - 1L, 1L)))], n, C) - H0; dL[X <= 1L] <- NA_real_
  list(L0 = rowSums(H0), dG = dG, dL = dL)
}
# The whole landscape on the solve sample for a layer of steps u (unit scale): tau from the share, the measures, the table.
.cpl_at_u <- function(ctx, u, tau = NULL) {
  h <- kn_cpl_layer_table(u)
  lay <- .cpl_layer_eval(h, ctx$X)
  Lam <- .cpl_ms(lay$dG, lay$dL)
  if (is.null(tau)) tau <- sqrt(ctx$share / (1 - ctx$share) * ctx$B / Lam)
  e <- ctx$e
  F0 <- e$F0 + tau * lay$L0
  FG <- e$FG + tau * (lay$L0 + lay$dG)
  FL <- e$FL + tau * (lay$L0 + lay$dL)
  m <- .cpl_from_fitness(F0, FG, FL)
  list(tau = tau, Lambda = Lam, h = h, measures = m, cpl = m[["cpl"]])
}
.cpl_at_phi <- function(ctx, phi) .cpl_at_u(ctx, kn_cpl_layer_steps(ctx$draw$eps, ctx$draw$anchor, phi))
# C(phi) on the grid (shared by every level of the base seed)
.cpl_grid <- function(ctx) {
  if (is.null(ctx$grid_C)) ctx$grid_C <- vapply(KN_CPL$grid, function(p) .cpl_at_phi(ctx, p)$cpl, numeric(1))
  ctx$grid_C
}
# The solve of 4.4: the first grid interval going down from phi = 1 with C(upper phi) <= target <= C(lower phi), then 30
# bisections inside it. Returns list(reached, phi).
.cpl_solve_phi <- function(ctx, target) {
  grid <- KN_CPL$grid
  cg <- .cpl_grid(ctx)
  k <- which(cg[-length(cg)] <= target & cg[-1L] >= target)
  if (!length(k)) return(list(reached = FALSE, phi = NA_real_))
  lo <- grid[k[1L]]; hi <- grid[k[1L] + 1L]          # C(lo) <= target <= C(hi), lo > hi in phi
  for (i in seq_len(KN_CPL$n_bisect)) {
    mid <- (lo + hi) / 2
    if (.cpl_at_phi(ctx, mid)$cpl <= target) lo <- mid else hi <- mid
  }
  list(reached = TRUE, phi = (lo + hi) / 2)
}

# ---- the constructor (15.2) -------------------------------------------------------------------------------
# kn_cpl_landscape(S, level, share, kind, region_W, n_solve)
#   kind "chain" : the set level `level` (a number), phi solved.
#   kind "str"   : phi = 1, no solve (`level` is ignored); the axis value is the landscape's measured cpl (14.1).
#   kind "twin"  : the hinge twin of the level -0.25 (section 8): its phi and tau, steps 3 to 7 replaced by step 2.
# `level` may also be the text "str" or "hng" in place of `kind`.
# A level out of reach for this base seed stops with a condition of class `kn_cpl_out_of_reach` (on_miss = "stop") or
# returns the record (on_miss = "return": an object of class `kn_cpl_miss`, with `solve` and the grid of C).
kn_cpl_landscape <- function(S, level = NULL, share = KN_CPL$share, kind = "chain", region_W = KN_CPL$region_W,
                             n_solve = KN_CPL$n_solve, on_miss = c("stop", "return"), cache = TRUE) {
  on_miss <- match.arg(on_miss)
  if (is.character(level)) { kind <- switch(level, str = "str", hng = "twin", stop("Unknown level text: ", level, call. = FALSE)); level <- NULL }
  stopifnot(kind %in% c("chain", "str", "twin"))
  if (kind == "chain" && (is.null(level) || !is.finite(level))) stop("A chain landscape needs a set level.", call. = FALSE)
  rng <- kn_rng_save(); on.exit(kn_rng_restore(rng), add = TRUE)
  ctx <- .cpl_context(S, share, region_W, n_solve, cache)
  C <- KN_CPL$n_chr
  grid <- data.frame(phi = KN_CPL$grid, coupling = .cpl_grid(ctx))
  reach <- c(lo = min(grid$coupling[c(1L, nrow(grid))]), hi = max(grid$coupling[c(1L, nrow(grid))]))
  hinge <- kind == "twin"
  set_level <- switch(kind, chain = level, str = NA_real_, twin = KN_CPL$twin_level)
  if (kind == "str") {
    phi <- 1; u <- kn_cpl_layer_steps(ctx$draw$eps, ctx$draw$anchor, phi)
  } else {
    sv <- .cpl_solve_phi(ctx, set_level)
    if (!sv$reached) {
      miss <- list(cpl_reached = FALSE, base_seed = as.integer(S), cpl_level = set_level, solve = list(grid = grid, reach_lo = reach[["lo"]], reach_hi = reach[["hi"]], B = ctx$B))
      if (on_miss == "return") return(structure(miss, class = "kn_cpl_miss"))
      stop(structure(class = c("kn_cpl_out_of_reach", "error", "condition"),
                     list(message = sprintf("The level %g is out of reach for base seed %d (reach %.3f to %.3f).", set_level, S, reach[["lo"]], reach[["hi"]]),
                          call = NULL, record = miss)))
    }
    phi <- sv$phi
    u <- kn_cpl_layer_steps(ctx$draw$eps, ctx$draw$anchor, phi)
  }
  fit <- .cpl_at_u(ctx, u)                      # tau and Lambda of the chain at phi (the twin keeps this tau)
  tau <- fit$tau
  if (hinge) { u <- kn_cpl_hinge_steps(u); fit <- .cpl_at_u(ctx, u, tau = tau) }   # the twin: tau not solved again
  tab <- tau * kn_cpl_layer_table(u)
  tab[, 2L] <- 0                                # exact: h[, 2] is 0 already; the table's column 2 is the founder's copy number
  cb <- sqrt(1 - share)
  bg <- ctx$bg
  x <- rv_landscape_empty("C", C)
  x$min_cn <- bg$min_cn; x$max_cn <- bg$max_cn
  x$background <- bg
  x$cpl_founder <- rep(KN_CPL$founder_cn, C)
  x$cpl_table <- tab
  x$cpl_kind <- kind
  x$cpl_family <- if (hinge) "fam-H" else "fam-S"
  x$cpl_level_id <- switch(kind, str = "str", twin = "hng", kn_cpl_level_id(level))
  x$cpl_level <- if (kind == "chain") level else NA_real_
  x$cpl_axis <- switch(kind, chain = level, str = fit$measures[["cpl"]], twin = NA_real_)
  x$cpl_share <- share; x$cpl_cb <- cb
  x$cpl_phi <- phi; x$cpl_tau <- tau; x$cpl_u <- u
  x$cpl_phi_hex <- kn_cpl_hex(phi); x$cpl_tau_hex <- kn_cpl_hex(tau); x$cpl_cb_hex <- kn_cpl_hex(cb)   # 4.4: also as hexadecimal text inside the object
  x$cpl_eps <- ctx$draw$eps; x$cpl_anchor <- ctx$draw$anchor
  x$cpl_event <- "none"
  x$base_seed <- as.integer(S); x$attempt <- bg$attempt
  x$solve <- list(region_W = region_W, n_solve = n_solve, key = kn_cpl_key(S, "solve"), B = ctx$B, Lambda = fit$Lambda, grid = grid,
                  measured = fit$measures[["cpl"]], cpl_slope = fit$measures[["cpl_slope"]], cpl_cor = fit$measures[["cpl_cor"]],
                  var_ratio = fit$measures[["var_ratio"]], n_units = fit$measures[["n_units"]],
                  reach_lo = reach[["lo"]], reach_hi = reach[["hi"]], n_bisect = KN_CPL$n_bisect, target = set_level)
  x$table_sha256 <- kn_cpl_table_sha256(tab)
  # C1: f(k0) is the background's value bit for bit
  k0 <- matrix(KN_CPL$founder_cn, 1L, C)
  if (!identical(rv_fitness(x, k0, 0L), rv_fitness(bg, k0, 0L))) stop("C1 fails: f(k0) differs from the background's founder fitness.", call. = FALSE)
  x$cpl_founder_dead_share <- kn_founder_dead_share(x)
  x
}

# The driver layer of the condition with the event: the study's kn_driver on this landscape, one chromosome event, x2 (15.2).
kn_cpl_driver <- function(background, S = background$base_seed) {
  d <- kn_driver(background = background, S = S, kinds = "chromosome", effect = 2)
  d$cpl_event <- kn_cpl_event_text(d)
  d$cpl_level_id <- background$cpl_level_id
  d
}
kn_cpl_event_text <- function(driver) sprintf("c%d:%+d", as.integer(driver$drv_chr), as.integer(driver$drv_dir))

# One row of the landscape table (15.3); phi, tau and c_B as hexadecimal text.
kn_cpl_record_row <- function(x, landscape_id = NA_character_) {
  s <- x$solve
  data.frame(landscape_id = landscape_id, cpl_family = x$cpl_family, cpl_level_id = x$cpl_level_id, cpl_level = x$cpl_level,
             cpl_axis = x$cpl_axis, cpl_share = kn_cpl_hex(x$cpl_share), cpl_cb = kn_cpl_hex(x$cpl_cb),
             cpl_phi = kn_cpl_hex(x$cpl_phi), cpl_tau = kn_cpl_hex(x$cpl_tau), cpl_region_W = s$region_W, cpl_n_solve = s$n_solve,
             cpl_measured = s$measured, cpl_slope = s$cpl_slope, cpl_cor = s$cpl_cor, cpl_var_ratio = s$var_ratio,
             cpl_reach_lo = s$reach_lo, cpl_reach_hi = s$reach_hi, cpl_founder_dead_share = x$cpl_founder_dead_share,
             cpl_event = x$cpl_event, attempt = x$attempt, table_sha256 = x$table_sha256, stringsAsFactors = FALSE)
}

# 14.1: the axis value of `str` is each landscape's measured cpl; its level value the median over the bases in use.
kn_cpl_str_level <- function(str_landscapes) stats::median(vapply(str_landscapes, function(x) x$cpl_axis, numeric(1)))

# ---- 11.2: the gates on coupling (a), (b), (c) -----------------------------------------------------------
# First computation, by the code of this file; step C.8's second computation (written from 2.2 alone) replaces the
# comparison of (a) with the stored value. Solved levels only: `str` and the hinge twin have no gate (reported).
# Returns a data frame (part, value, reference, diff, tol, pass) with the verdict as attributes `pass` and `stop`.
kn_cpl_check_coupling <- function(x, landscape_id, n_qual = KN_CPL$n_qual, region_W = KN_CPL$region_W,
                                  beta = KN_CPL$beta_alfak, settings = KN_CPL_SETTINGS) {
  if (!identical(x$cpl_kind, "chain")) stop("Only a solved level has a gate on coupling (11.2).", call. = FALSE)
  rho <- x$cpl_level
  Xs <- kn_cpl_region(x$solve$n_solve, x$solve$region_W, x$solve$key)
  a_val <- kn_cpl_measure(x, Xs, "abm_karst")[["cpl"]]
  Xq <- kn_cpl_region(n_qual, region_W, kn_cpl_qual_key(landscape_id))
  b_val <- kn_cpl_measure(x, Xq, "abm_karst")[["cpl"]]
  c_val <- kn_cpl_measure(x, Xq, "abm_alfak", beta)[["cpl"]]
  rows <- data.frame(
    part = c("a_stored", "a_set", "b", "c"),
    value = c(a_val, a_val, b_val, c_val),
    reference = c(x$solve$measured, rho, rho, b_val),
    tol = c(settings$tol_a_stored, settings$tol_a_set, settings$tol_b, settings$tol_c), stringsAsFactors = FALSE)
  rows$diff <- rows$value - rows$reference
  rows$pass <- is.finite(rows$diff) & abs(rows$diff) <= rows$tol
  all_pass <- all(rows$pass)
  # a miss of (b) is stop S-C2 (r3); a miss of (a) or (c) is a defect of the code and stays stop S-C2 (Tao, S-C0)
  stop_it <- !all_pass && (!all(rows$pass[rows$part == "b"]) || isTRUE(settings$miss_of_a_or_c_is_stop))
  attr(rows, "pass") <- all_pass
  attr(rows, "stop") <- if (stop_it) "S-C2" else ""
  rows
}
kn_cpl_stop_if_missed <- function(check) {
  if (identical(attr(check, "stop"), "S-C2"))
    stop(structure(class = c("kn_cpl_stop_S_C2", "error", "condition"),
                   list(message = paste0("Stop S-C2: the gate on coupling missed at ", paste(check$part[!check$pass], collapse = ", "), "."),
                        call = NULL, check = check)))
  invisible(check)
}

# ---- 5.3 and 12.1: the base seeds, their replacement and the cap ----------------------------------------------
# kn_cpl_eval_seed(S): builds the landscapes of every solved level, `str` and the twin of base seed S and applies the three
# truth-only rules of 12.1: (i) a set level is out of reach, (ii) the founder rule fails at a level or for the twin
# (the share of the founder's neighbours with f <= 0 above one half), (iii) the background needs an attempt above 9.
# Nothing of a population or a fit enters. Returns list(S, pass, reasons, per_landscape (a data frame), bg_cpl).
kn_cpl_eval_seed <- function(S, levels = KN_CPL$levels, share = KN_CPL$share, region_W = KN_CPL$region_W, n_solve = KN_CPL$n_solve) {
  reasons <- character(0)
  rows <- list()
  ctx <- .cpl_context(S, share, region_W, n_solve, cache = TRUE)
  on.exit(kn_cpl_cache_clear(), add = TRUE)
  if (ctx$bg$attempt > KN_CPL$max_attempt) reasons <- c(reasons, "attempt")
  bgm <- kn_cpl_measure(ctx$bg, ctx$X, "abm_karst")
  add <- function(x) rows[[length(rows) + 1L]] <<- data.frame(S = S, level_id = x$cpl_level_id, phi = x$cpl_phi, tau = x$cpl_tau, measured = x$solve$measured,
      reach_lo = x$solve$reach_lo, reach_hi = x$solve$reach_hi, founder_dead_share = x$cpl_founder_dead_share, stringsAsFactors = FALSE)
  one <- function(lv, kind) {
    x <- kn_cpl_landscape(S, if (kind == "chain") lv else NULL, share, kind, region_W, n_solve, on_miss = "return", cache = TRUE)
    if (inherits(x, "kn_cpl_miss")) {
      reasons <<- c(reasons, "unreachable")
      rows[[length(rows) + 1L]] <<- data.frame(S = S, level_id = if (kind == "chain") kn_cpl_level_id(lv) else if (kind == "str") "str" else "hng",
        phi = NA_real_, tau = NA_real_, measured = NA_real_, reach_lo = x$solve$reach_lo, reach_hi = x$solve$reach_hi,
        founder_dead_share = NA_real_, stringsAsFactors = FALSE)
      return(invisible(NULL))
    }
    if (x$cpl_founder_dead_share > KN_CPL$reject_share) reasons <<- c(reasons, "founder_rule")
    add(x)
  }
  for (lv in levels) one(lv, "chain")
  one(NA, "str")
  one(NA, "twin")
  list(S = S, pass = !length(reasons), reasons = unique(reasons), per_landscape = do.call(rbind, rows), bg_cpl = bgm[["cpl"]])
}

# kn_cpl_select_bases(): fills the 15 slots in ascending order; a seed that fails the seed check (seed_hit(S) TRUE: C.4's
# check, no truth involved) or a truth-only rule is replaced by the next reserve; a reserve takes the slot of the seed it
# replaces; a reserve must itself pass both, else it is passed over; one cap: more than `cap` (3) slots replaced for a
# truth-only reason, reserves passed over for a truth-only reason counted too (replacements after a seed-check hit are not
# counted) is a stop for the main session, before any population; if the reserves run out before all slots are
# filled, the stop is the same. No seed outside slots and reserves is ever taken.
# `evaluate` is a function(S) giving list(pass, reasons, bg_cpl, ...) (kn_cpl_eval_seed by default; the tests pass a stand-in).
# Returns list(status = "ok" | "stop_cap" | "stop_no_reserve", final (the seed of each slot), alfak (the occupants of slots
# 1 to 5), trials (every seed tried: role, slot, kind, reasons, bg_cpl), counted, cap, message).
kn_cpl_select_bases <- function(slots = KN_CPL$slots, reserves = KN_CPL$reserves, seed_hit = function(S) FALSE,
                                evaluate = kn_cpl_eval_seed, cap = KN_CPL$cap, verbose = FALSE) {
  trials <- list(); counted <- 0L; used <- 0L
  final <- rep(NA_integer_, length(slots))
  try_seed <- function(S, role, slot) {
    if (isTRUE(seed_hit(S))) kind <- "seed_check" else { ev <- evaluate(S); kind <- if (ev$pass) "ok" else "truth" }
    trials[[length(trials) + 1L]] <<- data.frame(seed = S, role = role, slot = slot, kind = kind,
      reasons = if (kind == "truth") paste(ev$reasons, collapse = ",") else if (kind == "seed_check") "seed_check" else "",
      bg_cpl = if (kind == "seed_check") NA_real_ else ev$bg_cpl, stringsAsFactors = FALSE)
    if (verbose) message(sprintf("seed %d (%s, slot %d): %s", S, role, slot, kind))
    kind
  }
  finish <- function(status, msg) {
    tr <- if (length(trials)) do.call(rbind, trials) else data.frame()
    list(status = status, final = final, alfak = final[KN_CPL$alfak_slots], trials = tr, counted = counted, cap = cap, message = msg)
  }
  for (i in seq_along(slots)) {
    kind <- try_seed(slots[i], "slot", i)
    if (kind == "ok") { final[i] <- slots[i]; next }
    if (kind == "truth") { counted <- counted + 1L; if (counted > cap) return(finish("stop_cap", sprintf("More than %d slots or reserves lost for a truth-only reason (%d): stop S-C2.", cap, counted))) }
    repeat {
      if (used >= length(reserves)) return(finish("stop_no_reserve", sprintf("The reserves are used up before slot %d is filled: stop S-C2.", i)))
      used <- used + 1L
      r <- reserves[used]
      kind <- try_seed(r, "reserve", i)
      if (kind == "ok") { final[i] <- r; break }
      if (kind == "truth") { counted <- counted + 1L; if (counted > cap) return(finish("stop_cap", sprintf("More than %d slots or reserves lost for a truth-only reason (%d): stop S-C2.", cap, counted))) }
    }
  }
  finish("ok", "All slots filled.")
}

# ---- 11.1: the law of the layer ---------------------------------------------------------------------------
# Layer i of the law gate: one stream under the key `cpl|law|<i>` gives eps (22 x 7 normal numbers) and then the anchors.
# (Production draws use the two keys of 4.2; the law gate has one key per layer, as 11.1 names it.)
kn_cpl_law_draw <- function(i) {
  rng <- kn_rng_save(); on.exit(kn_rng_restore(rng), add = TRUE)
  kn_set_seed(sprintf("cpl|law|%d", as.integer(i)))
  eps <- matrix(stats::rnorm(KN_CPL$n_chr * 7L), KN_CPL$n_chr, 7L)
  anchor <- sample(1:2, KN_CPL$n_chr, replace = TRUE)
  list(eps = eps, anchor = anchor)
}
# The statistics of 11.1 over `draws` (a list of kn_cpl_law_draw) at one phi: the correlation of successive steps pooled
# over the 22 x 6 pairs of every layer, the correlation of steps two apart, the mean square and the mean of the steps,
# and whether the anchor step of every chromosome of every layer equals eps exactly.
kn_cpl_law_stats <- function(phi, draws) {
  s <- c(s11 = 0, s00 = 0, s22 = 0, l2 = 0, l2a = 0, l2b = 0, sq = 0, sm = 0, n = 0)
  anchor_ok <- TRUE
  for (d in draws) {
    u <- kn_cpl_layer_steps(d$eps, d$anchor, phi)
    s[["s11"]] <- s[["s11"]] + sum(u[, 1:6] * u[, 2:7]); s[["s00"]] <- s[["s00"]] + sum(u[, 1:6]^2); s[["s22"]] <- s[["s22"]] + sum(u[, 2:7]^2)
    s[["l2"]] <- s[["l2"]] + sum(u[, 1:5] * u[, 3:7]); s[["l2a"]] <- s[["l2a"]] + sum(u[, 1:5]^2); s[["l2b"]] <- s[["l2b"]] + sum(u[, 3:7]^2)
    s[["sq"]] <- s[["sq"]] + sum(u^2); s[["sm"]] <- s[["sm"]] + sum(u); s[["n"]] <- s[["n"]] + length(u)
    ai <- cbind(seq_len(nrow(u)), d$anchor)
    if (!identical(u[ai], d$eps[ai])) anchor_ok <- FALSE
  }
  c(phi = phi, lag1 = s[["s11"]] / sqrt(s[["s00"]] * s[["s22"]]), lag2 = s[["l2"]] / sqrt(s[["l2a"]] * s[["l2b"]]),
    mean_sq = s[["sq"]] / s[["n"]], mean_step = s[["sm"]] / s[["n"]], anchor_exact = as.numeric(anchor_ok))
}
# The tolerances of 11.1, one row per phi: passes are columns.
kn_cpl_law_verdict <- function(stats_df) {
  edge <- abs(abs(stats_df$phi) - 1) < 1e-12
  stats_df$pass_lag1 <- ifelse(edge, abs(stats_df$lag1 - stats_df$phi) <= 1e-12, abs(stats_df$lag1 - stats_df$phi) <= 0.01)
  stats_df$pass_lag2 <- abs(stats_df$lag2 - stats_df$phi^2) <= 0.02
  stats_df$pass_mean_sq <- abs(stats_df$mean_sq - 1) <= ifelse(edge, 0.03, 0.02)
  stats_df$pass_mean_step <- abs(stats_df$mean_step) <= 0.01
  stats_df$pass_anchor <- stats_df$anchor_exact == 1
  stats_df$pass <- stats_df$pass_lag1 & stats_df$pass_lag2 & stats_df$pass_mean_sq & stats_df$pass_mean_step & stats_df$pass_anchor
  stats_df
}
# The last row of 11.1: the table of a landscape equals tau times the generator's output at its stored phi, to 1e-12.
kn_cpl_check_table <- function(x, tol = 1e-12) {
  d <- kn_cpl_layer_draw(x$base_seed)
  u <- kn_cpl_layer_steps(d$eps, d$anchor, x$cpl_phi)
  if (identical(x$cpl_kind, "twin")) u <- kn_cpl_hinge_steps(u)
  tab <- x$cpl_tau * kn_cpl_layer_table(u)
  diff <- max(abs(tab - x$cpl_table))
  list(max_abs_diff = diff, pass = is.finite(diff) && diff <= tol, column2_zero = all(x$cpl_table[, 2L] == 0))
}
