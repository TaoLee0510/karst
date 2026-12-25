# Independent R reference of the gated mixture (family 9, "M"), the sparse
# driver layer (family 10, "V") and the truth labels of
# landscape/DEFINITION.md (version 1, 2026-12-05). Package C3, phase 1.
#
# Written from DEFINITION.md alone. It does not read landscape/proto/*.R nor
# C2's code. It calls the existing code of families 0-8 only:
#   benchmark/benchmark_rc/Code/review/sim/landscape/landscape.R   (constructors)
#   benchmark/benchmark_rc/Code/review/sim/landscape/landscape_eval.cpp
#   benchmark/benchmark_rc/Code/review/sim/landscape/landscape.h   (F_j(k))
# Everything of sections 1-8 and 10 that is new (seeds, gate and height
# fields, weights, mixed fitness, reject rule, scale c, driver events, the
# one-at-a-time hash, labels) is written here, in plain R and with the
# formulas of the note, not its evaluation order (section 4 allows that; the
# agreement asked for is 1e-12).
#
# Use:
#   source("landscape/ref/kn_ref.R")
#   kn_ref_setup(karst_root)            # sources landscape.R, compiles the evaluator
#   mix <- kn_ref_build_mixture(160001, kn_ref_spec_mg(J = 3, patch = 4, tau = 0.3))
#   kn_ref_mix_parts(mix, K)$f
#
# Objects:
#   mixture  list(kind = "M", ...)  see kn_ref_mixture()
#   driver   list(kind = "V", ...)  see kn_ref_driver()
#   plain    a landscape of families 0-8 as landscape.R builds it

# --- Setup ---------------------------------------------------------------------

kn_ref_env <- new.env(parent = emptyenv())

# karst_root: the karst repository. Sources the existing landscape.R and
# compiles the existing landscape_eval.cpp (a copy, in build_dir).
kn_ref_setup <- function(karst_root, build_dir = file.path(tempdir(), "kn_ref_build"), quiet = TRUE) {
  code <- file.path(karst_root, "benchmark", "benchmark_rc", "Code")
  ls_dir <- file.path(code, "review", "sim", "landscape")
  source(file.path(ls_dir, "landscape.R"), local = globalenv())
  if (!exists("rv_landscape_fitness_cpp", mode = "function")) {
    dir.create(file.path(build_dir, "landscape"), recursive = TRUE, showWarnings = FALSE)
    file.copy(file.path(ls_dir, c("landscape.h", "landscape_eval.cpp")), file.path(build_dir, "landscape"),
              overwrite = TRUE)
    Rcpp::sourceCpp(file.path(build_dir, "landscape", "landscape_eval.cpp"),
                    cacheDir = file.path(build_dir, "cache"), env = globalenv(), verbose = !quiet)
  }
  kn_ref_env$code <- code
  kn_ref_env$nk <- rv_read_family_params(file.path(code, "expansion", "families", "params", "nk.tsv"))
  kn_ref_env$subunit <- rv_read_family_params(file.path(code, "expansion", "families", "params", "subunit.tsv"))
  # targets_4w as Code/expansion/families/targets.R computes it (pure R)
  kn_ref_env$targets_4w <- do.call(rbind, lapply(c(0.2, 0.4, 0.8, 1.6), function(w)
    rv_family_targets(n = 200L, wavelength = w, seed = 20261201L)))
  invisible(TRUE)
}

kn_ref_t08 <- function() {
  tt <- kn_ref_env$targets_4w
  tt[abs(tt$wavelength - 0.8) < 1e-12, , drop = FALSE]
}

# --- Constants (section 0) ------------------------------------------------------

kn_ref_const <- list(
  n_waves = 10L,
  tau = c(sharp = 0.1, gradual = 0.3),
  eta = 0.5,
  height_lambda = 1.6,
  amp_logsd = 0.3,
  sigma_ref = 0.055965728059396785,
  calib_seeds = 160001:160200,
  pi_iso = 0.005,
  max_attempt = 99L,
  ctx_lambda = 0.51,
  # gate wavelength: rows J = 2..6, columns patch 2, 4, 8 (section 2 table)
  gate_lambda = matrix(c(0.36, 0.51, 0.72,
                         0.39, 0.55, 0.78,
                         0.41, 0.59, 0.83,
                         0.43, 0.61, 0.87,
                         0.45, 0.63, 0.90), ncol = 3L, byrow = TRUE,
                       dimnames = list(as.character(2:6), c("2", "4", "8"))),
  rho_star = c(`2` = cos(pi / 4), `3` = 0.7429, `4` = 0.7669, `5` = 0.7847, `6` = 0.7973)
)

kn_ref_gate_lambda <- function(J, patch) {
  unname(kn_ref_const$gate_lambda[as.character(J), as.character(patch)])
}

# --- Seeds (section 10) -----------------------------------------------------------

# SHA-256 of "karst_next|<key>", first 8 hex digits as an integer, modulo
# 2147483647.
kn_ref_sha_first8 <- function(key) {
  substr(as.character(openssl::sha256(charToRaw(enc2utf8(paste0("karst_next|", key))))), 1L, 8L)
}
kn_ref_seed <- function(key) {
  hex <- kn_ref_sha_first8(key)
  digits <- match(strsplit(tolower(hex), "")[[1L]], c(0:9, letters[1:6])) - 1
  v <- sum(digits * 16^(7:0))
  as.integer(v %% 2147483647)
}

kn_ref_rng <- function(key) {
  RNGkind("Mersenne-Twister", "Inversion", "Rejection")
  set.seed(kn_ref_seed(key))
}

# --- Fields (sections 2, 3) ---------------------------------------------------------

# Unit-variance sum of sines: (1 / sqrt(n_waves / 2)) * sum_r sin(|k - R_r| / lambda).
kn_ref_field <- function(K, R, lambda) {
  K <- matrix(as.numeric(K), nrow = nrow(as.matrix(K)))
  acc <- numeric(nrow(K))
  for (r in seq_len(nrow(R))) {
    d <- sqrt(rowSums(sweep(K, 2L, as.numeric(R[r, ]), "-")^2))
    acc <- acc + sin(d / lambda)
  }
  acc / sqrt(nrow(R) / 2)
}

# Centroids of a gate, height or context field: the existing GRF centroid
# draw with the founder condition switched off.
kn_ref_field_centroids <- function(key, n_chr = 22L) {
  RNGkind("Mersenne-Twister", "Inversion", "Rejection")
  rv_grf_centroids(kn_ref_seed(key), 1, n_chr = n_chr, n_waves = kn_ref_const$n_waves, founder_cn = 2L,
                   min_founder_fitness = -Inf)
}

# --- Components (section 1) --------------------------------------------------------

# "family:level" or "family:level@strength".
kn_ref_parse_spec <- function(spec) {
  fam <- sub(":.*$", "", spec)
  rest <- sub("^[^:]*:", "", spec)
  strength <- if (grepl("@", rest, fixed = TRUE)) as.numeric(sub("^.*@", "", rest)) else NA_real_
  level <- sub("@.*$", "", rest)
  list(family = fam, level = level, strength = strength)
}

kn_ref_component <- function(spec, seed, n_chr = 22L) {
  p <- kn_ref_parse_spec(spec)
  RNGkind("Mersenne-Twister", "Inversion", "Rejection")
  switch(p$family,
    G = rv_landscape_grf(seed, as.numeric(p$level), n_chr),
    A = , E = , D = , P = , T = {
      s <- if (is.na(p$strength)) 0.8 else p$strength
      rv_landscape_at_strength(p$family, p$level, seed, kn_ref_env$targets_4w, s, n_chr)
    },
    N = rv_landscape_new("N", "flat", seed, kn_ref_t08(), n_chr),
    K = rv_landscape_new("K", p$level, seed, NULL, n_chr, params = kn_ref_env$nk),
    S = rv_landscape_new("S", p$level, seed, NULL, n_chr, params = kn_ref_env$subunit),
    stop("Unknown component family ", p$family, call. = FALSE))
}

kn_ref_kmat <- function(K, n_chr = NULL) {
  if (is.character(K)) K <- rv_parse_karyotypes(K)
  if (is.null(dim(K))) K <- matrix(K, nrow = 1L)
  matrix(as.integer(K), nrow = nrow(K))
}

kn_ref_component_fitness <- function(comp, K, grf_style = 0L) {
  rv_fitness(comp, kn_ref_kmat(K), grf_style)
}

# --- Mixture object (sections 2-5, 7) ------------------------------------------------

# components: list of family 0-8 landscapes. gate: "none", "global", "softmax".
kn_ref_mixture <- function(components, amp = rep(1, length(components)), gate = "softmax",
                           gate_centroids = NULL, gate_lambda = NA_real_, tau = NA_real_,
                           eta = 0, height_centroids = NULL, height_lambda = kn_ref_const$height_lambda,
                           c = 1, founder = NULL, n_chr = NULL) {
  J <- length(components)
  if (is.null(n_chr)) n_chr <- if (!is.null(founder)) length(founder) else 22L
  if (is.null(founder)) founder <- rep(2L, n_chr)
  if (gate == "none" && J != 1L) stop("Gate none needs J = 1.", call. = FALSE)
  if (gate == "softmax" && length(gate_centroids) != J) stop("One gate field per component.", call. = FALSE)
  # viability: intersection of the components' rules (section 7)
  mins <- Filter(length, lapply(components, function(x) x$min_cn))
  maxs <- Filter(length, lapply(components, function(x) x$max_cn))
  min_cn <- if (length(mins)) as.integer(Reduce(pmax, mins)) else integer(0)
  max_cn <- if (length(maxs)) as.integer(Reduce(pmin, maxs)) else integer(0)
  list(kind = "M", n_chr = n_chr, founder = as.integer(founder), components = components, J = J,
       amp = as.numeric(amp), gate = gate, gate_centroids = gate_centroids, gate_lambda = gate_lambda,
       tau = tau, eta = eta, height_centroids = height_centroids, height_lambda = height_lambda, c = c,
       min_cn = min_cn, max_cn = max_cn)
}

# Every part of the mixed fitness at the rows of K.
kn_ref_mix_parts <- function(mix, K, grf_style = 0L) {
  K <- kn_ref_kmat(K)
  k0 <- mix$founder
  J <- mix$J
  Fk <- vapply(mix$components, kn_ref_component_fitness, numeric(nrow(K)), K = K, grf_style = grf_style)
  Fk <- matrix(Fk, nrow = nrow(K))
  F0 <- vapply(mix$components, kn_ref_component_fitness, numeric(1), K = matrix(k0, nrow = 1L),
               grf_style = grf_style)
  f_founder <- F0[[1L]]
  Z <- NULL
  if (mix$gate == "none") {
    W <- matrix(1, nrow(K), 1L); dom <- rep(1L, nrow(K))
  } else if (mix$gate == "global") {
    W <- matrix(1 / J, nrow(K), J); dom <- rep(0L, nrow(K))
  } else {
    Z <- vapply(mix$gate_centroids, function(R) kn_ref_field(K, R, mix$gate_lambda), numeric(nrow(K)))
    Z <- matrix(Z, nrow = nrow(K))
    m <- apply(Z, 1L, max)
    E <- exp((Z - m) / mix$tau)
    W <- E / rowSums(E)
    dom <- max.col(Z, ties.method = "first")
  }
  if (mix$eta == 0) {
    v <- rep(NA_real_, nrow(K)); v0 <- NA_real_; H <- rep(1, nrow(K))
  } else {
    v <- kn_ref_field(K, mix$height_centroids, mix$height_lambda)
    v0 <- kn_ref_field(matrix(k0, nrow = 1L), mix$height_centroids, mix$height_lambda)
    H <- exp(mix$eta * (v - v0) / sqrt(2))
  }
  Fc <- sweep(Fk, 2L, F0, "-")
  S <- rowSums(sweep(W * Fc, 2L, mix$amp, "*"))
  f <- f_founder + mix$c * H * S
  at0 <- rowSums(sweep(K, 2L, k0, "!=")) == 0
  f[at0] <- f_founder
  # T and T0 of the evaluation order, for comparison with the note
  sum_t <- rowSums(sweep(W * Fk, 2L, mix$amp, "*"))
  sum_t0 <- rowSums(sweep(W, 2L, mix$amp * F0, "*"))
  list(f = f, F = Fk, F0 = F0, f_founder = f_founder, Z = Z, W = W, dom = dom, v = v, v0 = v0, H = H,
       T = sum_t, T0 = sum_t0)
}

# Fitness of a plain landscape, a mixture or a driver layer.
kn_ref_fitness <- function(obj, K, grf_style = 0L) {
  K <- kn_ref_kmat(K)
  if (identical(obj$kind, "M")) return(kn_ref_mix_parts(obj, K, grf_style)$f)
  if (identical(obj$kind, "V")) return(kn_ref_drv_parts(obj, K, grf_style)$f_D)
  rv_fitness(obj, K, grf_style)
}

# The landscape's own rule (min_cn, max_cn); for a driver layer the
# background's.
kn_ref_rule <- function(obj) {
  if (identical(obj$kind, "V")) return(kn_ref_rule(obj$background))
  list(min_cn = as.integer(obj$min_cn), max_cn = as.integer(if (is.null(obj$max_cn)) integer(0) else obj$max_cn))
}

# Viability for a generator: "karst" copy numbers 1-8, "alfak" copy numbers
# >= 1, "cn18" copy numbers 1-8 (qualification geometry); plus the rule.
kn_ref_viable <- function(obj, K, generator = "karst") {
  K <- kn_ref_kmat(K)
  ok <- if (generator == "alfak") rowSums(K < 1L) == 0 else rowSums(K < 1L | K > 8L) == 0
  r <- kn_ref_rule(obj)
  if (length(r$min_cn)) ok <- ok & rowSums(sweep(K, 2L, r$min_cn, "<")) == 0
  if (length(r$max_cn)) ok <- ok & rowSums(sweep(K, 2L, r$max_cn, ">")) == 0
  ok
}

# One-step neighbours: gains of chromosomes 1..n, then losses 1..n.
kn_ref_neighbours <- function(k) {
  k <- as.integer(k); n <- length(k)
  G <- matrix(k, n, n, byrow = TRUE); diag(G) <- diag(G) + 1L
  L <- matrix(k, n, n, byrow = TRUE); diag(L) <- diag(L) - 1L
  rbind(G, L)
}

# Reject rule (section 5): share of the founder's karst-viable one-step
# neighbours with background f <= 0 (GRF style 0).
kn_ref_founder_share <- function(obj) {
  k0 <- if (identical(obj$kind, "V")) obj$founder else if (identical(obj$kind, "M")) obj$founder else rep(2L, obj$n_chr)
  N <- kn_ref_neighbours(k0)
  N1 <- N[kn_ref_viable(obj, N, "karst"), , drop = FALSE]
  if (!nrow(N1)) return(0)
  f <- kn_ref_fitness(if (identical(obj$kind, "V")) obj$background else obj, N1, 0L)
  mean(f <= 0)
}

# --- Specifications and builder (sections 1-5, 10) -----------------------------------

# Mixed GRF: J fixed (2, 3, 4) or NULL (drawn from J_set); levels "discrete"
# or "continuous".
kn_ref_spec_mg <- function(J = NULL, J_set = 2:4, levels = "discrete", gate = "softmax", patch = 4,
                           tau = 0.3, amp = TRUE, eta = 0.5, c = 1) {
  list(type = "MG", J = J, J_set = J_set, levels = levels, gate = gate, patch = patch, tau = tau,
       amp = amp, eta = eta, c = c)
}

# Mixtures of given components (M-F, M-X): component specs as strings.
kn_ref_spec_mf <- function(components, gate = "softmax", patch = 4, tau = 0.3, amp = TRUE, eta = 0.5, c = 1) {
  list(type = "MF", components = components, gate = gate, patch = patch, tau = tau, amp = amp, eta = eta,
       c = c)
}

# One attempt t of base seed S (no reject rule).
kn_ref_draw_mixture <- function(S, spec, t = 0L, n_chr = 22L) {
  key <- function(...) paste("ls", S, t, ..., sep = "|")
  J_drawn <- NULL; levels_drawn <- NULL
  if (spec$type == "MG") {
    J <- spec$J
    if (is.null(J)) {
      kn_ref_rng(key("J"))
      J <- spec$J_set[sample.int(length(spec$J_set), 1L)]
      J_drawn <- J
    }
    kn_ref_rng(key("levels"))
    lev <- if (spec$levels == "discrete") c(0.2, 0.4, 0.8, 1.6)[sample.int(4L, J)] else
      exp(stats::runif(J, log(0.2), log(1.6)))
    levels_drawn <- lev
    comp_specs <- paste0("G:", sprintf("%.17g", lev))
    comps <- lapply(seq_len(J), function(j) {
      RNGkind("Mersenne-Twister", "Inversion", "Rejection")
      rv_landscape_grf(kn_ref_seed(key("comp", j)), lev[[j]], n_chr)
    })
  } else {
    comp_specs <- spec$components
    J <- length(comp_specs)
    comps <- lapply(seq_len(J), function(j) kn_ref_component(comp_specs[[j]], kn_ref_seed(key("comp", j)), n_chr))
  }
  comp_seeds <- vapply(seq_len(J), function(j) kn_ref_seed(key("comp", j)), integer(1))
  amp <- rep(1, J)
  if (isTRUE(spec$amp)) {
    kn_ref_rng(key("amp"))
    eps <- stats::rnorm(J)
    amp <- exp(kn_ref_const$amp_logsd * eps)
  }
  gate <- if (J == 1L && spec$gate != "global") "none" else spec$gate
  gc <- NULL; gl <- NA_real_; tau <- NA_real_
  if (gate == "softmax") {
    gl <- kn_ref_gate_lambda(J, spec$patch)
    tau <- spec$tau
    gc <- lapply(seq_len(J), function(j) kn_ref_field_centroids(key("gate", j), n_chr))
  }
  hc <- NULL
  if (spec$eta != 0) hc <- kn_ref_field_centroids(key("height"), n_chr)
  mix <- kn_ref_mixture(comps, amp = amp, gate = gate, gate_centroids = gc, gate_lambda = gl, tau = tau,
                        eta = spec$eta, height_centroids = hc, c = spec$c, n_chr = n_chr)
  mix$spec <- spec; mix$component_specs <- comp_specs; mix$component_seeds <- comp_seeds
  mix$base_seed <- S; mix$attempt <- as.integer(t); mix$J_drawn <- J_drawn; mix$levels_drawn <- levels_drawn
  mix
}

# The landscape of base seed S: attempts t = 0, 1, ... until the reject rule
# accepts (share <= 1/2), at most t = 99.
kn_ref_build_mixture <- function(S, spec, n_chr = 22L) {
  for (t in 0:kn_ref_const$max_attempt) {
    mix <- kn_ref_draw_mixture(S, spec, t, n_chr)
    share <- kn_ref_founder_share(mix)
    if (share <= 0.5) { mix$founder_share <- share; return(mix) }
  }
  stop("Base seed ", S, ": no accepted draw up to attempt ", kn_ref_const$max_attempt, call. = FALSE)
}

# Founder one-step SD (denominator 43) of a landscape (all 44 neighbours).
kn_ref_founder_sd <- function(obj, grf_style = 0L) {
  k0 <- if (!is.null(obj$founder)) obj$founder else rep(2L, obj$n_chr)
  f <- kn_ref_fitness(obj, rbind(k0, kn_ref_neighbours(k0)), grf_style)
  stats::sd(f[-1L] - f[1L])
}

# Matched-strength scale (section 4): c = sigma_ref / median founder SD over
# the calibration base seeds, the specification taken with c = 1. sigma_ref
# is taken as computed (the one_step_sd of rv_family_targets at 0.8): R's
# parser reads the 17-digit literal of the note 1 ulp away from it.
kn_ref_matched_c <- function(spec, seeds = kn_ref_const$calib_seeds) {
  spec$c <- 1
  one <- lapply(seeds, function(S) {
    m <- kn_ref_build_mixture(S, spec)
    c(sd = kn_ref_founder_sd(m, 0L), attempt = m$attempt)
  })
  sds <- vapply(one, `[[`, numeric(1), "sd")
  list(sds = sds, attempts = vapply(one, `[[`, numeric(1), "attempt"), sigma_tilde = stats::median(sds),
       c = kn_ref_t08()$one_step_sd / stats::median(sds))
}

# --- One-at-a-time hash (section 6c) ------------------------------------------------

kn_ref_xor32 <- function(a, b) {
  ah <- a %/% 65536; al <- a %% 65536
  bh <- b %/% 65536; bl <- b %% 65536
  bitwXor(as.integer(ah), as.integer(bh)) * 65536 + bitwXor(as.integer(al), as.integer(bl))
}

# bytes: a matrix, one byte string per row (values 0..255). Returns doubles.
kn_ref_oat <- function(bytes) {
  bytes <- matrix(as.numeric(bytes), nrow = nrow(as.matrix(bytes)))
  M <- 2^32
  h <- numeric(nrow(bytes))
  for (i in seq_len(ncol(bytes))) {
    h <- (h + bytes[, i]) %% M
    h <- (h + (h * 1024) %% M) %% M
    h <- kn_ref_xor32(h, floor(h / 64))
  }
  h <- (h + (h * 8) %% M) %% M
  h <- kn_ref_xor32(h, floor(h / 2048))
  h <- (h + (h * 32768) %% M) %% M
  h
}

kn_ref_oat_string <- function(s) {
  h <- kn_ref_oat(matrix(as.integer(charToRaw(s)), nrow = 1L))
  sprintf("%04x%04x", as.integer(h %/% 65536), as.integer(h %% 65536))
}

# B(salt, k): salt, the four bytes of s (low first), k_c mod 256, four zeros.
kn_ref_hash_bytes <- function(salt, s, K) {
  K <- kn_ref_kmat(K)
  s <- as.numeric(s)
  sb <- c(s %% 256, (s %/% 256) %% 256, (s %/% 65536) %% 256, (s %/% 16777216) %% 256)
  cbind(salt, matrix(sb, nrow(K), 4L, byrow = TRUE), K %% 256L, matrix(0, nrow(K), 4L))
}

kn_ref_iso_threshold <- function(pi_share) floor(pi_share * 2^32)

# --- Driver layer (section 6) --------------------------------------------------------

# events: data.frame(chr (1-based), dir (+1/-1), mult, ctx (0 chromosome, 1 context)).
# ctx_source: 0 none, 1 the background's softmax gate, 2 own gate.
kn_ref_driver <- function(background, events = NULL, ctx_source = 0L, ctx_centroids = NULL,
                          ctx_lambda = kn_ref_const$ctx_lambda, iso_threshold = 0, iso_seed = 0L,
                          iso_mult = 1, founder = NULL) {
  if (is.null(founder)) founder <- if (!is.null(background$founder)) background$founder else rep(2L, background$n_chr)
  if (is.null(events)) events <- data.frame(chr = integer(0), dir = integer(0), mult = numeric(0), ctx = integer(0))
  drv <- list(kind = "V", background = background, n_chr = length(founder), founder = as.integer(founder),
              events = events, ctx_source = as.integer(ctx_source), ctx_centroids = ctx_centroids,
              ctx_lambda = ctx_lambda, iso_threshold = iso_threshold, iso_seed = iso_seed, iso_mult = iso_mult)
  drv$q0 <- if (any(events$ctx == 1L)) kn_ref_context(drv, matrix(drv$founder, nrow = 1L))$q else NA_integer_
  drv
}

# Context q(k): the background's dominant component, or 1/2 from the own gate.
kn_ref_context <- function(drv, K, grf_style = 0L) {
  K <- kn_ref_kmat(K)
  if (drv$ctx_source == 1L) {
    return(list(q = kn_ref_mix_parts(drv$background, K, grf_style)$dom, z = NULL))
  }
  if (drv$ctx_source == 2L) {
    z <- vapply(drv$ctx_centroids, function(R) kn_ref_field(K, R, drv$ctx_lambda), numeric(nrow(K)))
    z <- matrix(z, nrow = nrow(K))
    return(list(q = ifelse(z[, 1L] >= z[, 2L], 1L, 2L), z = z))
  }
  stop("No context source.", call. = FALSE)
}

# Draw of chromosome or context events (key drv|S|order): the first E
# chromosomes of `order` whose favoured state k0_c + d is viable, dir[c] first.
kn_ref_draw_events <- function(background, S, E = 1L, mult = 1.3, ctx = 0L) {
  kn_ref_rng(paste("drv", S, "order", sep = "|"))
  order <- sample.int(22L)
  dir <- sample(c(-1L, 1L), 22L, replace = TRUE)
  k0 <- if (!is.null(background$founder)) background$founder else rep(2L, 22L)
  ev <- data.frame(chr = integer(0), dir = integer(0))
  for (c in order) {
    for (d in c(dir[c], -dir[c])) {
      k <- k0; k[c] <- k0[c] + d
      if (kn_ref_viable(background, matrix(k, nrow = 1L), "karst")) { ev <- rbind(ev, data.frame(chr = c, dir = d)); break }
    }
    if (nrow(ev) >= E) break
  }
  ev$mult <- mult
  ev$ctx <- as.integer(ctx)
  list(events = ev, order = order, dir = dir)
}

# A driver layer of base seed S of one kind: "chromosome", "context",
# "isolated"; effect m.
kn_ref_build_driver <- function(background, S, kind, m, E = 1L, pi_share = kn_ref_const$pi_iso) {
  has_softmax <- identical(background$kind, "M") && identical(background$gate, "softmax")
  if (kind %in% c("chromosome", "context")) {
    dr <- kn_ref_draw_events(background, S, E, m, ctx = as.integer(kind == "context"))
    src <- 0L; cc <- NULL
    if (kind == "context") {
      if (has_softmax) src <- 1L else {
        src <- 2L
        cc <- lapply(1:2, function(i) kn_ref_field_centroids(paste("drv", S, "ctx", i, sep = "|"), 22L))
      }
    }
    drv <- kn_ref_driver(background, dr$events, ctx_source = src, ctx_centroids = cc)
    drv$order <- dr$order; drv$dir_draw <- dr$dir
  } else if (kind == "isolated") {
    drv <- kn_ref_driver(background, iso_threshold = kn_ref_iso_threshold(pi_share),
                         iso_seed = kn_ref_seed(paste("drv", S, "iso", sep = "|")), iso_mult = m)
  } else stop("Unknown event kind ", kind, call. = FALSE)
  drv$base_seed <- S; drv$event_kind <- kind
  drv
}

kn_ref_drv_parts <- function(drv, K, grf_style = 0L) {
  K <- kn_ref_kmat(K)
  bg <- drv$background
  bparts <- if (identical(bg$kind, "M")) kn_ref_mix_parts(bg, K, grf_style) else NULL
  f <- if (!is.null(bparts)) bparts$f else rv_fitness(bg, K, grf_style)
  k0 <- drv$founder
  f_D <- f
  mult <- rep(1, nrow(K))
  ev <- drv$events
  active <- matrix(FALSE, nrow(K), nrow(ev))
  q <- NULL
  if (any(ev$ctx == 1L)) q <- kn_ref_context(drv, K, grf_style)$q
  for (e in seq_len(nrow(ev))) {
    fav <- ev$dir[e] * (K[, ev$chr[e]] - k0[ev$chr[e]]) >= 1
    act <- if (ev$ctx[e] == 1L) fav & q == drv$q0 else fav
    active[, e] <- act
    mult[act] <- mult[act] * ev$mult[e]
  }
  iso <- rep(0L, nrow(K)); h1 <- h2 <- rep(NA_real_, nrow(K))
  if (drv$iso_threshold > 0) {
    h1 <- kn_ref_oat(kn_ref_hash_bytes(1, drv$iso_seed, K))
    h2 <- kn_ref_oat(kn_ref_hash_bytes(2, drv$iso_seed, K))
    not0 <- rowSums(sweep(K, 2L, k0, "!=")) > 0
    aff <- not0 & h1 < drv$iso_threshold
    up <- h2 < 2^31
    M <- ifelse(up, drv$iso_mult, 1 / drv$iso_mult)
    iso[aff] <- ifelse(up[aff], 1L, -1L)
    mult[aff] <- mult[aff] * M[aff]
  }
  # DEFINITION v2, section 13b point 7: f_D = f * D, D = ((1 * M_1) * M_2 ...) * M_iso
  f_D <- f * mult
  list(f_D = f_D, f = f, background = bparts, multiplier = mult, active = active, iso = iso, h1 = h1, h2 = h2,
       q = q)
}

# --- Truth labels (sections 7, 8) ----------------------------------------------------

# True rate per day; NA where f <= 0.
kn_ref_true_rate <- function(f, generator = "karst", beta = 5e-5) {
  r <- if (generator == "karst") log1p(0.1 * f) / 0.1 else log1p(0.1 * f * (1 - beta)) / 0.1
  r[!(f > 0)] <- NA_real_
  r
}

# Per-karyotype labels (DEFINITION version 2, section 8): fitness in the
# generator's GRF style (0 ABM-Karst, 1 ABM-alfak) and its true-rate formula;
# neighbour sets inside copy numbers 1-8 and the landscape's own min_cn /
# max_cn for both generators.
kn_ref_labels <- function(obj, K, generator = "karst", grf_style = if (generator == "alfak") 1L else 0L,
                          beta = 5e-5) {
  K <- kn_ref_kmat(K)
  n <- nrow(K)
  if (identical(obj$kind, "V")) {
    d <- kn_ref_drv_parts(obj, K, grf_style)
    fD <- d$f_D; fb <- d$f; mp <- d$background; mult <- d$multiplier; act <- d$active; iso <- d$iso
  } else if (identical(obj$kind, "M")) {
    mp <- kn_ref_mix_parts(obj, K, grf_style); fD <- fb <- mp$f
    mult <- rep(1, n); act <- matrix(FALSE, n, 0L); iso <- rep(0L, n)
  } else {
    fD <- fb <- rv_fitness(obj, K, grf_style); mp <- NULL
    mult <- rep(1, n); act <- matrix(FALSE, n, 0L); iso <- rep(0L, n)
  }
  rug <- function(i, gen, on_rate) {
    N <- kn_ref_neighbours(K[i, ])
    N <- N[kn_ref_viable(obj, N, gen), , drop = FALSE]
    if (nrow(N) < 2L) return(NA_real_)
    fn <- kn_ref_fitness(obj, N, grf_style)
    if (!on_rate) return(stats::sd(fn - fD[i]))
    if (!(fD[i] > 0)) return(NA_real_)
    keep <- fn > 0
    if (sum(keep) < 2L) return(NA_real_)
    rn <- kn_ref_true_rate(fn[keep], generator, beta)
    stats::sd(rn - kn_ref_true_rate(fD[i], generator, beta))
  }
  list(fitness = fD, background = fb, rate = kn_ref_true_rate(fD, generator, beta),
       weights = if (!is.null(mp)) mp$W else NULL, dominant = if (!is.null(mp)) mp$dom else rep(NA_integer_, n),
       height = if (!is.null(mp)) mp$H else rep(1, n), multiplier = mult, active = act, iso = iso,
       rug_f = vapply(seq_len(n), rug, numeric(1), gen = "cn18", on_rate = FALSE),
       rug_r = vapply(seq_len(n), rug, numeric(1), gen = "cn18", on_rate = TRUE))
}

# Per-edge labels from the labels of the two ends (lo, hi as package D
# orients them); `large` with the data set's threshold theta.
kn_ref_edge_labels <- function(lab_lo, lab_hi, kinds = NULL) {
  dr <- lab_hi$rate - lab_lo$rate
  event <- lab_lo$multiplier != lab_hi$multiplier
  border <- lab_lo$dominant != lab_hi$dominant
  data.frame(dr = dr, event = event, event_kind = if (is.null(kinds)) NA_character_ else ifelse(event, kinds, NA),
             border = border)
}

# theta = max(3 * median |dr| over the scored edges with dr present, 0.005).
kn_ref_large_threshold <- function(dr) max(3 * stats::median(abs(dr[!is.na(dr)])), 0.005)
kn_ref_large <- function(dr, theta = kn_ref_large_threshold(dr)) abs(dr) >= theta
