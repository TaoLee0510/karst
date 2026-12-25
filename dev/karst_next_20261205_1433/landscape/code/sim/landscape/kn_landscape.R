# karst_next (package C2): constructors of the gated mixture (family 9, "M"), the driver
# layer (family 10, "V") and the seeds, exactly as landscape/DEFINITION.md sections 1-6, 10
# and 11 say. Source after sim/landscape/landscape.R (which supplies the existing families and
# rv_landscape_for_cpp()) and after rv_load_simulators() (the compiled evaluator).
#
#   kn_seed(key)                         seed of a key (section 10)
#   kn_set_seed(key)                     RNGkind + set.seed(kn_seed(key))
#   kn_spec_mixture(...)                 a mixture specification (a list)
#   kn_landscape(spec, S)                the accepted mixture of base seed S (section 5)
#   kn_driver(background, S, ...)        the driver layer on a background (section 6)
#   kn_matched_scale(spec)               the scale c of the matched-strength variant (section 4)
#   kn_control_grf(S, lambda), kn_control_flat()   the controls of section 1; the "GRF 0.8"
#                                        background of the M-D set is kn_control_grf(S, 0.8), the
#                                        control object of the same base landscape (ruling 2)
#
# Nothing here reads data. Every draw is seeded from a key without a path.

KN_PREFIX <- "karst_next|"

KN_CONST <- list(
  n_chr = 22L, founder_cn = 2L,
  grf_levels = c(0.2, 0.4, 0.8, 1.6),
  # gate wavelength by number of components J (rows 2..6) and patch level (2, 4, 8): section 2
  gate_lambda = matrix(c(0.36, 0.51, 0.72,
                         0.39, 0.55, 0.78,
                         0.41, 0.59, 0.83,
                         0.43, 0.61, 0.87,
                         0.45, 0.63, 0.90), nrow = 5L, byrow = TRUE,
                       dimnames = list(as.character(2:6), c("2", "4", "8"))),
  tau = c(sharp = 0.1, gradual = 0.3),
  amp_log_sd = 0.3, eta = 0.5, height_lambda = 1.6,
  max_attempts = 100L, reject_share = 0.5,
  iso_share = 0.005, ctx_lambda = 0.51,
  design_seed_first = 165001L, design_seed_last = 170999L
)

# ---- Seeds (section 10) ----------------------------------------------------------------
# SHA-256 of the UTF-8 text "karst_next|<key>"; the first 8 hex digits as an integer; modulo
# 2147483647. The key holds no path.
kn_seed <- function(key) {
  h <- digest::digest(enc2utf8(paste0(KN_PREFIX, key)), algo = "sha256", serialize = FALSE)
  v <- strtoi(substr(h, 1L, 4L), 16L) * 65536 + strtoi(substr(h, 5L, 8L), 16L)
  as.integer(v %% 2147483647)
}

kn_set_seed <- function(key) {
  RNGkind("Mersenne-Twister", "Inversion", "Rejection")
  s <- kn_seed(key)
  set.seed(s)
  invisible(s)
}

# The constructors that take a seed call set.seed themselves; the generator kind must be the
# study's whatever the session had (section 10: RNGkind before every draw).
kn_rng_kind <- function() RNGkind("Mersenne-Twister", "Inversion", "Rejection")

# The session's generator (kind and state) is saved on entry of every public constructor and
# restored on exit: a build leaves the caller's random stream as it was.
#   rng <- kn_rng_save(); on.exit(kn_rng_restore(rng), add = TRUE)
kn_rng_save <- function() {
  had <- exists(".Random.seed", envir = globalenv(), inherits = FALSE)
  list(had = had, seed = if (had) get(".Random.seed", envir = globalenv(), inherits = FALSE) else NULL, kind = RNGkind())
}
kn_rng_restore <- function(saved) {
  if (saved$had) assign(".Random.seed", saved$seed, envir = globalenv()) else {
    if (exists(".Random.seed", envir = globalenv(), inherits = FALSE)) rm(".Random.seed", envir = globalenv())
    suppressWarnings(RNGkind(saved$kind[1L], saved$kind[2L], saved$kind[3L]))
    if (exists(".Random.seed", envir = globalenv(), inherits = FALSE)) rm(".Random.seed", envir = globalenv())
  }
  invisible(NULL)
}

# S and t are written as decimal integers.
kn_key <- function(S, t, ...) paste(c("ls", sprintf("%d", as.integer(S)), sprintf("%d", as.integer(t)), ...), collapse = "|")

# ---- Inputs read once -----------------------------------------------------------------------
kn_home <- function() {
  h <- Sys.getenv("ROUND_HOME", "")
  if (!nzchar(h)) stop("Set ROUND_HOME to the folder that holds sim/ (landscape/code).", call. = FALSE)
  normalizePath(h)
}

# The four reference strengths (Code/expansion/families/targets.R), recomputed at run time with
# rv_family_targets(n = 200, wavelength = w, seed = 20261201) (ruling of the main session,
# 2026-12-05: no stored decimal text of a double). Pure R, under a second; cached per process.
kn_targets_4w <- local({
  cache <- NULL
  function() {
    if (is.null(cache)) {
      rng <- kn_rng_save(); on.exit(kn_rng_restore(rng), add = TRUE)
      kn_rng_kind()
      cache <<- do.call(rbind, lapply(KN_CONST$grf_levels, function(w) rv_family_targets(n = 200L, wavelength = w, seed = 20261201L)))
    }
    cache
  }
})
# sigma_ref of section 4: the one_step_sd of the 0.8 row, as computed (not a typed literal).
kn_sigma_ref <- function() {
  tg <- kn_targets_4w()
  tg$one_step_sd[abs(tg$wavelength - 0.8) < 1e-12]
}

kn_family_params <- local({
  cache <- NULL
  function() {
    if (is.null(cache)) {
      d <- file.path(kn_home(), "expansion", "families", "params")
      cache <<- list(K = rv_read_family_params(file.path(d, "nk.tsv")), S = rv_read_family_params(file.path(d, "subunit.tsv")))
    }
    cache
  }
})

kn_ensure_eval <- function() {
  if (!exists("rv_landscape_fitness_cpp", mode = "function")) rv_load_simulators()
  invisible(TRUE)
}

# ---- Components (section 1) -----------------------------------------------------------------
# "family:level" or "family:level@strength"; strength 0.8 is the family's own definition.
kn_parse_component <- function(spec) {
  parts <- strsplit(spec, ":", fixed = TRUE)[[1L]]
  if (length(parts) != 2L) stop("Component specification must be family:level or family:level@strength: ", spec, call. = FALSE)
  lv <- strsplit(parts[2L], "@", fixed = TRUE)[[1L]]
  list(family = parts[1L], level = lv[1L], strength = if (length(lv) > 1L) as.numeric(lv[2L]) else 0.8)
}

kn_component_new <- function(spec, seed, n_chr = KN_CONST$n_chr) {
  rng <- kn_rng_save(); on.exit(kn_rng_restore(rng), add = TRUE)
  kn_rng_kind()
  p <- kn_parse_component(spec)
  tg <- kn_targets_4w()
  switch(p$family,
         G = rv_landscape_grf(seed, as.numeric(p$level), n_chr),
         A = , E = , D = , P = , T = rv_landscape_at_strength(p$family, p$level, seed, tg, p$strength, n_chr),
         N = rv_landscape_new("N", "flat", seed, tg[abs(tg$wavelength - 0.8) < 1e-12, , drop = FALSE], n_chr),
         K = rv_landscape_new("K", p$level, seed, NULL, n_chr, params = kn_family_params()$K),
         S = rv_landscape_new("S", p$level, seed, NULL, n_chr, params = kn_family_params()$S),
         stop("Unknown component family ", p$family, call. = FALSE))
}

# ---- Specification -------------------------------------------------------------------------------
# components   NULL (a mixed GRF: wavelengths drawn) or specification strings (one per component)
# J            fixed number of components of a mixed GRF; or J_set to draw it (equally likely)
# continuous   TRUE: wavelengths log-uniform in [0.2, 1.6]
# gate         "softmax" (patchy), "global" (w = 1/J) or "none" (J = 1)
# patch        2, 4 or 8 (softmax); boundary "gradual" or "sharp" (tau 0.3, 0.1); tau, lambda_g override
# amplitudes   FALSE: a_j = 1 and nothing drawn
# eta          height field strength (0: H = 1, no field drawn); height_lambda
# scale        c (1 native; the matched-strength value from kn_matched_scale())
kn_spec_mixture <- function(components = NULL, J = NULL, J_set = NULL, continuous = FALSE,
                            gate = "softmax", patch = 4, boundary = "gradual", tau = NULL, lambda_g = NULL,
                            amplitudes = TRUE, eta = KN_CONST$eta, height_lambda = KN_CONST$height_lambda, scale = 1) {
  if (!gate %in% c("softmax", "global", "none")) stop("gate must be softmax, global or none", call. = FALSE)
  num1 <- function(x, name, positive = FALSE) {
    if (!is.numeric(x) || length(x) != 1L || !is.finite(x) || (positive && x <= 0))
      stop(name, " must be a single finite", if (positive) " positive", " number.", call. = FALSE)
  }
  num1(scale, "scale", TRUE); num1(eta, "eta"); num1(patch, "patch", TRUE); num1(height_lambda, "height_lambda", TRUE)
  if (!is.null(tau)) num1(tau, "tau", TRUE)
  if (!is.null(lambda_g)) num1(lambda_g, "lambda_g", TRUE)
  if (!boundary %in% c("gradual", "sharp")) stop("boundary must be gradual or sharp", call. = FALSE)
  if (!is.logical(amplitudes) || length(amplitudes) != 1L || is.na(amplitudes)) stop("amplitudes must be TRUE or FALSE", call. = FALSE)
  if (!is.null(J)) num1(J, "J", TRUE)
  if (!is.null(components) && !is.character(components)) stop("components must be character specifications", call. = FALSE)
  if (is.null(components) && is.null(J) && is.null(J_set)) stop("Give components, J or J_set.", call. = FALSE)
  list(components = components, J = J, J_set = J_set, continuous = continuous, gate = gate, patch = patch,
       boundary = boundary, tau = tau, lambda_g = lambda_g, amplitudes = amplitudes, eta = eta,
       height_lambda = height_lambda, scale = scale)
}

# ---- One draw (no reject rule) --------------------------------------------------------------
kn_mixture_draw <- function(spec, S, t, n_chr = KN_CONST$n_chr) {
  rng <- kn_rng_save(); on.exit(kn_rng_restore(rng), add = TRUE)
  key <- function(...) kn_key(S, t, ...)
  k0 <- rep(KN_CONST$founder_cn, n_chr)
  wavelengths <- NULL
  if (!is.null(spec$components)) {
    comp_specs <- spec$components
    J <- length(comp_specs)
  } else {
    J <- spec[["J"]]  # exact matching: spec$J would partially match J_set
    if (is.null(J)) {
      kn_set_seed(key("J"))
      js <- spec[["J_set"]]
      J <- js[sample.int(length(js), 1L)]
    }
    kn_set_seed(key("levels"))
    wavelengths <- if (isTRUE(spec$continuous)) exp(stats::runif(J, log(0.2), log(1.6))) else
      KN_CONST$grf_levels[sample.int(length(KN_CONST$grf_levels), J)]
    comp_specs <- paste0("G:", sprintf("%a", wavelengths))  # a label only; the numbers below are passed as numbers
  }
  comps <- lapply(seq_len(J), function(j) {
    if (is.null(wavelengths)) return(kn_component_new(comp_specs[j], kn_seed(key("comp", j)), n_chr))
    kn_rng_kind()
    rv_landscape_grf(kn_seed(key("comp", j)), wavelengths[j], n_chr)  # the drawn wavelength itself, no decimal text
  })
  amp <- rep(1, J)
  if (isTRUE(spec$amplitudes)) {
    kn_set_seed(key("amp"))
    amp <- exp(KN_CONST$amp_log_sd * stats::rnorm(J))
  }
  gate <- if (J == 1L) "none" else spec$gate
  gate_code <- c(none = 0L, global = 1L, softmax = 2L)[[gate]]
  gate_centroids <- NULL; gate_lambda <- 1; tau <- 1
  kn_rng_kind()
  if (gate == "softmax") {
    gate_centroids <- lapply(seq_len(J), function(j) rv_grf_centroids(kn_seed(key("gate", j)), 1, n_chr = n_chr, n_waves = 10L,
                                                                      founder_cn = KN_CONST$founder_cn, min_founder_fitness = -Inf))
    gate_lambda <- if (!is.null(spec$lambda_g)) spec$lambda_g else {
      if (!as.character(J) %in% rownames(KN_CONST$gate_lambda) || !as.character(spec$patch) %in% colnames(KN_CONST$gate_lambda))
        stop("No gate wavelength for J = ", J, " and patch ", spec$patch, call. = FALSE)
      KN_CONST$gate_lambda[as.character(J), as.character(spec$patch)]
    }
    tau <- if (!is.null(spec$tau)) spec$tau else KN_CONST$tau[[spec$boundary]]
  }
  eta <- spec$eta
  height_centroids <- NULL
  if (eta != 0) height_centroids <- rv_grf_centroids(kn_seed(key("height")), 1, n_chr = n_chr, n_waves = 10L,
                                                     founder_cn = KN_CONST$founder_cn, min_founder_fitness = -Inf)
  # viability (section 7): per chromosome the largest min_cn and the smallest max_cn of the components
  has_min <- Filter(function(cp) length(cp$min_cn) > 0L, comps)
  has_max <- Filter(function(cp) length(cp$max_cn) > 0L, comps)
  min_cn <- if (length(has_min)) as.integer(do.call(pmax, lapply(has_min, function(cp) cp$min_cn))) else integer(0)
  max_cn <- if (length(has_max)) as.integer(do.call(pmin, lapply(has_max, function(cp) cp$max_cn))) else integer(0)
  x <- rv_landscape_empty("M", n_chr)
  x$min_cn <- min_cn
  x$max_cn <- max_cn
  x$mix_founder <- k0
  x$components <- comps
  x$comp_specs <- comp_specs
  x$J <- J
  x$amp <- amp
  x$gate <- gate
  x$gate_code <- gate_code
  x$gate_centroids <- gate_centroids
  x$gate_lambda <- gate_lambda
  x$tau <- tau
  x$eta <- eta
  x$height_centroids <- height_centroids
  x$height_lambda <- spec$height_lambda
  x$c <- spec$scale
  x$wavelengths <- wavelengths
  x$spec <- spec
  x$base_seed <- as.integer(S)
  x$attempt <- as.integer(t)
  x
}

# The founder rule (section 5): the share of the founder's viable one-step neighbours with
# f <= 0, the draw evaluated with GRF style 0. A share above one half rejects the draw.
kn_founder_dead_share <- function(x, n_chr = KN_CONST$n_chr) {
  kn_ensure_eval()
  nb <- rv_one_step(rep(KN_CONST$founder_cn, n_chr))
  nb <- nb[apply(nb >= 1L & nb <= 8L, 1L, all), , drop = FALSE]
  nb <- nb[rv_viable(x, nb), , drop = FALSE]
  mean(rv_fitness(x, nb, 0L) <= 0)
}

# The accepted mixture of base seed S: attempts t = 0, 1, ... up to 99 (section 5). The object
# stores the attempt, the founder share of the accepted draw and the shares of the rejected ones.
kn_landscape <- function(spec, S, n_chr = KN_CONST$n_chr) {
  kn_ensure_eval()
  rejected <- numeric(0)
  for (t in 0:(KN_CONST$max_attempts - 1L)) {
    x <- kn_mixture_draw(spec, S, t, n_chr)
    share <- kn_founder_dead_share(x, n_chr)
    if (share <= KN_CONST$reject_share) {
      x$founder_dead_share <- share
      x$rejected_shares <- rejected
      return(x)
    }
    rejected <- c(rejected, share)
  }
  stop("No accepted draw for base seed ", S, " in ", KN_CONST$max_attempts, " attempts.", call. = FALSE)
}

# ---- Matched strength (section 4) ----------------------------------------------------------------
# c = sigma_ref / median over the calibration landscapes of the SD (denominator 43) of the
# founder's 44 one-step differences, the condition's specification with c = 1, base seeds
# 160001..160200, each with the reject rule, evaluated with GRF style 0; sigma_ref is computed at run time.
kn_matched_scale <- function(spec, seeds = 160001:160200, n_chr = KN_CONST$n_chr) {
  spec$scale <- 1
  k0 <- rep(KN_CONST$founder_cn, n_chr)
  steps <- rv_one_step(k0)
  sds <- vapply(seeds, function(S) {
    x <- kn_landscape(spec, S, n_chr)
    f <- rv_fitness(x, rbind(k0, steps), 0L)
    stats::sd(f[-1L] - f[1L])
  }, numeric(1))
  sigma <- stats::median(sds)
  sigma_ref <- kn_sigma_ref()
  list(c = sigma_ref / sigma, sigma_tilde = sigma, sigma_ref = sigma_ref, sds = sds, seeds = seeds)
}

# ---- Controls (section 1) -------------------------------------------------------------------------
kn_control_grf <- function(S, lambda, n_chr = KN_CONST$n_chr) {
  rng <- kn_rng_save(); on.exit(kn_rng_restore(rng), add = TRUE)
  kn_rng_kind()
  rv_landscape_grf(kn_seed(kn_key(S, 0L, "comp", 1L)), lambda, n_chr)
}
kn_control_flat <- function(n_chr = KN_CONST$n_chr) {
  rng <- kn_rng_save(); on.exit(kn_rng_restore(rng), add = TRUE)
  kn_rng_kind()
  tg <- kn_targets_4w()
  rv_landscape_new("N", "flat", 0L, tg[abs(tg$wavelength - 0.8) < 1e-12, , drop = FALSE], n_chr)
}

# ---- Driver layer (section 6) --------------------------------------------------------------------
# background  any R landscape of family G ... S or M
# kinds       the chromosome and context events, in order: "chromosome" and/or "context"
#             (character(0) for none)
# effect      the multiplier M of every chromosome and context event (a vector is recycled), and
#             the isolated multiplier m (isolated karyotypes get m or 1/m)
# iso         TRUE: isolated karyotypes of share iso_share
kn_driver <- function(background, S, kinds = "chromosome", effect = 1.3, iso = FALSE,
                      iso_share = KN_CONST$iso_share, n_chr = KN_CONST$n_chr) {
  rng <- kn_rng_save(); on.exit(kn_rng_restore(rng), add = TRUE)
  k0 <- rep(KN_CONST$founder_cn, n_chr)
  lo <- if (length(background$min_cn)) pmax(1L, background$min_cn) else rep(1L, n_chr)
  hi <- if (length(background$max_cn)) pmin(8L, background$max_cn) else rep(8L, n_chr)
  kn_set_seed(paste("drv", sprintf("%d", as.integer(S)), "order", sep = "|"))
  order <- sample.int(n_chr)
  dir <- sample(c(-1L, 1L), n_chr, replace = TRUE)
  E <- length(kinds)
  chr <- integer(0); dd <- integer(0)
  for (c in order) {
    if (length(chr) >= E) break
    for (d in c(dir[c], -dir[c])) {
      if (k0[c] + d >= lo[c] && k0[c] + d <= hi[c]) { chr <- c(chr, c); dd <- c(dd, d); break }
    }
  }
  if (length(chr) < E) stop("Fewer viable chromosomes than events.", call. = FALSE)
  ctx <- as.integer(kinds == "context")
  if (!all(kinds %in% c("chromosome", "context"))) stop("kinds must be chromosome or context", call. = FALSE)
  has_softmax <- background$family == "M" && background$gate_code == 2L
  source <- if (!any(ctx == 1L)) 0L else if (has_softmax) 1L else 2L
  ctx_centroids <- NULL
  kn_rng_kind()
  if (source == 2L) {
    ctx_centroids <- lapply(1:2, function(i) rv_grf_centroids(kn_seed(paste("drv", sprintf("%d", as.integer(S)), "ctx", i, sep = "|")), 1,
                                                              n_chr = n_chr, n_waves = 10L, founder_cn = KN_CONST$founder_cn,
                                                              min_founder_fitness = -Inf))
  }
  mult <- rep_len(as.numeric(effect), E)
  x <- rv_landscape_empty("V", n_chr)
  x$min_cn <- background$min_cn
  x$max_cn <- background$max_cn
  x$drv_founder <- k0
  x$background <- background
  x$drv_chr <- as.integer(chr)
  x$drv_dir <- as.integer(dd)
  x$drv_mult <- mult
  x$drv_ctx <- ctx
  x$drv_ctx_source <- source
  x$ctx_centroids <- ctx_centroids
  x$ctx_lambda <- KN_CONST$ctx_lambda
  x$iso_threshold <- if (isTRUE(iso)) floor(iso_share * 4294967296) else 0
  x$iso_seed <- kn_seed(paste("drv", sprintf("%d", as.integer(S)), "iso", sep = "|"))
  x$iso_mult <- as.numeric(effect[[1L]])
  x$order <- order
  x$dir <- dir
  x$kinds <- kinds
  x$base_seed <- as.integer(S)
  x
}
