# Step 3, form K1a (NOTE_P1.md section 2): a pooled level for the majors seen
# only later, `initial_pool = c("none", "majors")`. Marks: `bp3-K1a:`.
SJ = "R/sparse-joint.R"
RD = "man/fit_sparse_joint.Rd"
CPP = "src/sparse_joint_model.h"
EDITS = [
# ---- template -----------------------------------------------------------------------
(CPP, '''  PARAMETER_VECTOR(zeta);             // log expected count at the first timepoint
''', '''  DATA_IVECTOR(zeta_pool);            // bp3-K1a: 1: zeta has the pooled prior N(zeta_level, pool_sd) and no other prior
  DATA_INTEGER(pool_level);           // bp3-K1a: 1: the level zeta_level is a latent variable with the prior N(pool_mean, pool_mean_sd)
  DATA_SCALAR(pool_sd);               // bp3-K1a: tau
  DATA_SCALAR(pool_mean);             // bp3-K1a: m0
  DATA_SCALAR(pool_mean_sd);          // bp3-K1a: s0

  PARAMETER_VECTOR(zeta);             // log expected count at the first timepoint
'''),
(CPP, '''  PARAMETER(balance_level);           // log factor between the fed abundances and the balance
''', '''  PARAMETER(balance_level);           // log factor between the fed abundances and the balance
  PARAMETER(zeta_level);              // bp3-K1a: the pooled level (mapped off without the option)
'''),
(CPP, '''    for (int i = 0; i < n; ++i) {
      if (fed(i) && zeta_override(i) == 0) {
        balance_residual(i) = zeta(i) - log_start(i) - balance_level;
        nll -= dnorm(balance_residual(i) - balance_offset(i), Type(0), balance_sd, true);
      } else {
        nll -= dnorm(zeta(i), zeta_prior_mean(i), zeta_prior_sd(i), true);
      }
    }
''', '''    // bp3-K1a: a state with zeta_pool 1 takes the pooled prior
    // N(zeta_level, pool_sd) before any other branch, in place of the prior of
    // its kind and of the balance prior (its balance_residual stays 0). With
    // all flags 0 the code is as before.
    for (int i = 0; i < n; ++i) {
      if (zeta_pool(i) == 1) {
        nll -= dnorm(zeta(i), zeta_level, pool_sd, true);
      } else if (fed(i) && zeta_override(i) == 0) {
        balance_residual(i) = zeta(i) - log_start(i) - balance_level;
        nll -= dnorm(balance_residual(i) - balance_offset(i), Type(0), balance_sd, true);
      } else {
        nll -= dnorm(zeta(i), zeta_prior_mean(i), zeta_prior_sd(i), true);
      }
    }
    // bp3-K1a: the hyperprior of the level, when it is a latent variable.
    if (pool_level == 1) nll -= dnorm(zeta_level, pool_mean, pool_mean_sd, true);
'''),
# ---- the study's options ------------------------------------------------------------
(SJ, '''                               "scale_search")
''', '''                               "scale_search", "initial_pool")
'''),
# ---- sparse_joint_problem(): the pool ----------------------------------------------
(SJ, '''    if (level_free) random <- c(random, "balance_level") else map$balance_level <- factor(NA)
  }
''', '''    if (level_free) random <- c(random, "balance_level") else map$balance_level <- factor(NA)
    # bp3-K1a: `settings$initial_pool` is stored only as "majors". The pool U
    # is then every state that is not fed (no edge from a major, as the
    # template defines it) and was seen only at the later time point
    # (y0 = 0 < y1); with the balance prior and the default domain, the majors
    # seen only later. A state of U has the prior N(zeta; mu, tau^2), tau = 1,
    # in place of the prior of its kind; mu, one latent variable per fit, has
    # the prior N(m0, s0^2): m0 is the package's own level of a karyotype seen
    # at no time point, log(depth at the first time point) +
    # initial_frequency[1] with the depth of sparse_joint_initial_prior_matrix()
    # above (colSums(domain$y)[1], the cells of the domain at the first time
    # point), and s0 = initial_frequency[2]. A pooled state and mu start at m0.
    # If U is empty, mu is mapped off and has no prior: the default fit.
    # Without the option the flags are all 0 and mu is mapped off.
    fed <- seq_len(n) %in% kernel$to[kernel$from <= domain$n_major & kernel$to > domain$n_major]
    pool <- if (is.null(settings$initial_pool)) rep(FALSE, n) else
      domain$y0 == 0 & domain$y1 > 0 & !fed
    pool_mean <- log(colSums(domain$y)[[1L]]) + settings$initial_frequency[[1L]]
    tmb_data$zeta_pool <- as.integer(pool)
    tmb_data$pool_level <- as.integer(any(pool))
    tmb_data$pool_sd <- 1
    tmb_data$pool_mean <- pool_mean
    tmb_data$pool_mean_sd <- settings$initial_frequency[[2L]]
    parameters$zeta_level <- pool_mean
    if (any(pool)) {
      parameters$zeta[pool] <- pool_mean
      random <- c(random, "zeta_level")
    } else {
      map$zeta_level <- factor(NA)
    }
    initial_pool <- list(pool = pool, fed = fed, mean = pool_mean)
  }
'''),
(SJ, '''  list(domain = domain, kernel = kernel, total = total, centre = centre, design = design, used = used,
       tmb_data = tmb_data, parameters = parameters, free_scale = free_scale, template = template,
       map = map, random = random,
''', '''  list(domain = domain, kernel = kernel, total = total, centre = centre, design = design, used = used,
       tmb_data = tmb_data, parameters = parameters, free_scale = free_scale, template = template,
       map = map, random = random,
       # bp3-K1a: the pool, the fed states and m0 (two-time-point template only).
       initial_pool = if (template == "pair") initial_pool,
'''),
# ---- fit_sparse_joint(): roxygen ----------------------------------------------------
(SJ, '''#'   second fit alone. Only alone: not with `driver_chromosomes` or another
#'   study option. Two time points only.
''', '''#'   second fit alone. Only alone: not with `driver_chromosomes` or another
#'   study option. Two time points only.
#' @param initial_pool Study build only (beyond_prior step 3, form K1a).
#'   `"none"`, the default: a karyotype seen only at the later time point has
#'   the prior of its kind (centred on its later frequency, or the balance
#'   prior if a major feeds it). `"majors"`: the states not fed by a major
#'   and seen only later (the majors seen only later) share a level: each has
#'   the prior N(mu, 1) and mu, a latent variable, the prior of a karyotype
#'   seen at no time point (`initial_frequency`) (`posterior$zeta_level`,
#'   `diagnostics$initial_pool`, `diagnostics$initial_pool_states`). Needs
#'   the balance prior; not with `initial_prior_override` or
#'   `initial_centring = "none"`. Two time points only.
'''),
# ---- fit_sparse_joint(): formals ----------------------------------------------------
(SJ, '''                             scale_search = c("single", "two_starts", "second_start")) {
''', '''                             scale_search = c("single", "two_starts", "second_start"),
                             initial_pool = c("none", "majors")) {
'''),
# ---- fit_sparse_joint(): checks (before the A0s check) ----------------------------
(SJ, '''  # bp3-A0s: only alone (main session 2026-12-06, ruling Q1 (a)): not with
''', '''  # bp3-K1a. Not with "free" (not designed), not with `initial_prior_override`
  # (B7, B7b: a state would be named twice) or `initial_centring = "none"`
  # (B4: the same states). "auto" is refused below, as for every option.
  initial_pool <- match.arg(initial_pool)
  if (initial_pool != "none") {
    bp_set <- c(bp_set, "initial_pool")
    if (initial_state == "free") {
      stop("`initial_pool` needs the balance prior: not with `initial_state = \\"free\\"` (study build).",
           call. = FALSE)
    }
    if (!is.null(initial_prior_override) || initial_centring != "later") {
      stop("`initial_pool` cannot be combined with `initial_prior_override` or `initial_centring = \\"none\\"`: ",
           "they set the prior of the same states (study build).", call. = FALSE)
    }
  }
  # bp3-A0s: only alone (main session 2026-12-06, ruling Q1 (a)): not with
'''),
# ---- fit_sparse_joint(): settings ---------------------------------------------------
(SJ, '''  if (scale_search != "single") settings$scale_search <- scale_search
''', '''  if (scale_search != "single") settings$scale_search <- scale_search
  # bp3-K1a
  if (initial_pool != "none") settings$initial_pool <- initial_pool
'''),
# ---- fit_sparse_joint(): the template's report at the mode, for the diagnostics ----
(SJ, '''  solver <- sparse_joint_posterior(objective, tmb_data, parameters, map, random, optimum$par, inner_control)
  g_index <- which(solver$names == "g")
''', '''  solver <- sparse_joint_posterior(objective, tmb_data, parameters, map, random, optimum$par, inner_control)
  # bp3-K1a: the balance residuals at the posterior mode (only with the option).
  pool_report <- if (!is.null(settings$initial_pool)) objective$report(objective$env$last.par)
  g_index <- which(solver$names == "g")
'''),
# ---- fit_sparse_joint(): diagnostics ------------------------------------------------
(SJ, '''  if (is.finite(dispersion)) fit$diagnostics$intermediate_dispersion <- dispersion
  # Only when the posterior mode was found from the initial latent values
''', '''  if (is.finite(dispersion)) fit$diagnostics$intermediate_dispersion <- dispersion
  # bp3-K1a: the size of the pool, the level mu and its posterior sd (NA when
  # the pool is empty), and the pooled states with their balance residual at
  # the mode (0 by construction).
  if (!is.null(settings$initial_pool)) {
    pooled <- problem$initial_pool$pool
    pool_index <- which(solver$names == "zeta_level")
    fit$diagnostics$initial_pool <- c(
      pooled = sum(pooled),
      level = if (length(pool_index)) solver$mode[[pool_index]] else NA_real_,
      level_sd = if (length(pool_index)) sqrt(solver$variance(pool_index)) else NA_real_)
    fit$diagnostics$initial_pool_states <- data.frame(
      karyotype = domain$labels[pooled], major = (seq_len(n) <= domain$n_major)[pooled],
      fed = problem$initial_pool$fed[pooled], balance_residual = as.numeric(pool_report$balance_residual)[pooled],
      stringsAsFactors = FALSE)
  }
  # Only when the posterior mode was found from the initial latent values
'''),
# ---- Rd ---------------------------------------------------------------------------------
(RD, '''  scale_search = c("single", "two_starts", "second_start")
)''', '''  scale_search = c("single", "two_starts", "second_start"),
  initial_pool = c("none", "majors")
)'''),
(RD, '''\\code{scale_search_fits}). \\code{"second_start"}: the second fit alone. Only
alone. Two time points only.}
}''', '''\\code{scale_search_fits}). \\code{"second_start"}: the second fit alone. Only
alone. Two time points only.}

\\item{initial_pool}{Study build only (beyond_prior step 3, form K1a).
\\code{"none"}, the default: a karyotype seen only at the later time point has
the prior of its kind. \\code{"majors"}: the states not fed by a major and seen
only later share a level: each has the prior N(mu, 1) and mu, a latent
variable, the prior of a karyotype seen at no time point
(\\code{initial_frequency}). Needs the balance prior; not with
\\code{initial_prior_override} or \\code{initial_centring = "none"}. Two time
points only.}
}'''),
]
