# Outputs in the format of alfak, so that analyses written for alfak run on
# karst fits.
#
# alfakR::alfak() (branch dev2, f93b2d2) returns its cross-validation R2R
# invisibly and writes four files: bootstrap_res.Rds (fitness of the frequent karyotypes and
# their one-step neighbours, one row per bootstrap replicate),
# landscape.Rds (mean, median and sd of fitness over those karyotypes and
# their neighbours' neighbours), landscape_posterior_samples.Rds (one column
# per bootstrap replicate of that landscape) and xval.Rds (a list with R2R and
# the paired predictions; branch dev, 9d3eece, saves R2R alone). Here the replicates
# are draws from the posterior of the sparse joint model, the landscape is
# its prediction, and the cross-validation holds out the counts of each
# frequent karyotype and its neighbours in turn.

# One-step neighbours of `ids` in alfak's order (gen_all_neighbours()): for
# each id, chromosome by chromosome, one copy fewer then one more; first
# occurrence kept, the ids themselves and nullisomic karyotypes removed.
alfak_neighbours <- function(ids) {
  if (!length(ids)) return(character())
  k <- parse_karyotypes(ids)
  n_chr <- ncol(k)
  steps <- matrix(0L, 2L * n_chr, n_chr)
  steps[cbind(seq(1L, 2L * n_chr, 2L), seq_len(n_chr))] <- -1L
  steps[cbind(seq(2L, 2L * n_chr, 2L), seq_len(n_chr))] <- 1L
  moved <- k[rep(seq_len(nrow(k)), each = 2L * n_chr), , drop = FALSE] +
    steps[rep(seq_len(2L * n_chr), nrow(k)), , drop = FALSE]
  moved <- moved[rowSums(moved < 1L) == 0L, , drop = FALSE]
  labels <- unique(format_karyotypes(moved))
  labels[!labels %in% ids]
}

# R-squared of alfak's cross-validation: both series centred first.
alfak_r2r <- function(observation, prediction) {
  observation <- observation - mean(observation)
  prediction <- prediction - mean(prediction)
  1 - sum((prediction - observation)^2) / sum(observation^2)
}

# Draws of relative fitness at `labels` about its posterior mean, one column
# per draw. Domain karyotypes take their log birth rates from the joint
# posterior, karyotypes predicted from the trend take its coefficients from it
# and add the residual, and observed karyotypes outside the domain vary
# independently about the observed level. The reference, the count-weighted
# mean of the majors, is drawn with them. Each karyotype then receives
# independent noise for the part of its calibrated standard deviation that the
# model's own does not explain, so that differences between karyotypes keep
# the model's correlations.
sparse_joint_relative_draws <- function(fit, solver, labels, prediction, k) {
  latent <- solver$draw(k)
  g_index <- which(solver$names == "g")
  coef_index <- which(solver$names == "coef")
  inside <- match(labels, fit$summary$karyotype)
  log_birth <- matrix(0, length(labels), k)
  rows <- which(!is.na(inside))
  log_birth[rows, ] <- latent[g_index[inside[rows]], , drop = FALSE]
  outside <- which(is.na(inside))
  if (length(outside)) {
    trend <- fit$trend
    left_out <- labels[outside] %in% fit$dropped & !is.null(trend$observed_level)
    from_trend <- outside[!left_out]
    if (length(from_trend)) {
      design <- sparse_joint_design(parse_karyotypes(labels[from_trend]), trend$centre, trend$major,
                                    trend$shell_power)$design
      log_birth[from_trend, ] <- design %*% latent[coef_index, , drop = FALSE] +
        trend$scales[["residual"]] * matrix(stats::rnorm(length(from_trend) * k), length(from_trend), k)
    }
    level <- outside[left_out]
    if (length(level)) {
      log_birth[level, ] <- trend$observed_level[["sd"]] * matrix(stats::rnorm(length(level) * k), length(level), k)
    }
  }
  fitness <- prediction$fitness_mean * log_birth
  major <- seq_len(fit$diagnostics$n_major)
  # The majors' cells over every time point, as the point estimate's reference.
  weight <- rowSums(as.matrix(fit$summary[grep("^count_t[0-9]+$", names(fit$summary))]))[major]
  weight <- weight / sum(weight)
  reference <- colSums(weight * fit$summary$fitness_mean[major] * latent[g_index[major], , drop = FALSE])
  relative <- sweep(fitness, 2L, reference, "-")
  extra <- sqrt(pmax(prediction$relative_sd^2 - prediction$relative_sd_model^2, 0))
  relative <- relative + extra * matrix(stats::rnorm(length(labels) * k), length(labels), k)
  list(relative = relative, latent = latent)
}

# `nboot` columns about `mean` from `deviation` (one column per pair): each
# deviation and its mirror image, interleaved, and the mean itself when
# `nboot` is odd. Each row is then scaled to standard deviation `sd`. Row
# means and medians equal `mean` and row standard deviations equal `sd`
# exactly, while correlations between rows are those of the draws.
alfak_symmetric_columns <- function(mean, sd, deviation, nboot) {
  pairs <- nboot %/% 2L
  columns <- matrix(0, length(mean), nboot)
  if (pairs > 0L) {
    columns[, seq(1L, 2L * pairs, 2L)] <- deviation[, seq_len(pairs)]
    columns[, seq(2L, 2L * pairs, 2L)] <- -deviation[, seq_len(pairs)]
    spread <- sqrt(rowSums(columns^2) / (nboot - 1L))
    columns <- columns * ifelse(spread > 0, sd / spread, 0)
  }
  mean + columns
}

# alfak's constant `k` of the efflux correction (ALFA-K.R, solve_fitness_bootstrap()):
# fitness is reported as (f_rel - k) / v, where v = 2 P_ii - 1 and k makes the
# mean over the frequent karyotypes, weighted by their frequencies x0 at time 0
# of alfak's time axis, equal the population growth g0:
# k = (sum(x0 * f_rel / v) - g0) / sum(x0 / v). `relative`, `divisor` and
# `log_first` are the frequent karyotypes' relative fitness, v and log
# abundance at the first time point. alfak's x0 are frequencies among the
# frequent karyotypes at time 0. Here they are those at the first time point
# moved back by `first_time` with the reported fitness, as the reported
# frequencies are. When `first_time` is not 0 they depend on k, and k is the
# root of the weighted mean minus g0.
alfak_efflux_constant <- function(relative, divisor, log_first, first_time, growth) {
  weights <- function(k) {
    w <- log_first - first_time * (relative - k) / divisor
    w <- exp(w - max(w))
    w / sum(w)
  }
  x0 <- weights(0)
  k <- (sum(x0 * relative / divisor) - growth) / sum(x0 / divisor)
  if (first_time == 0) return(k)
  gap <- function(k) sum(weights(k) * (relative - k) / divisor) - growth
  root <- tryCatch(stats::uniroot(gap, k + c(-1, 1), extendInt = "yes", tol = 1e-12, maxiter = 1000L),
                   error = function(e) NULL)
  if (is.null(root) || !is.finite(root$root)) {
    stop("The level of the efflux correction (alfak's constant k) could not be solved for.", call. = FALSE)
  }
  root$root
}

alfak_row_summary <- function(x, f) {
  apply(x, 1L, function(v) {
    v <- v[is.finite(v)]
    if (!length(v) || (identical(f, stats::sd) && length(v) < 2L)) NA_real_ else f(v)
  })
}

# Cross-validation in alfak's folds: each frequent karyotype with those of
# its one-step neighbours not already in an earlier fold. A fold's karyotypes
# inside the model domain are treated as never observed: their counts leave
# the likelihood, their initial abundance gets the prior of an unseen
# karyotype, and the trend's centre and major karyotypes, from which the
# distance covariate is measured, are recomputed without them. The posterior
# mode is then found again with the scales fixed, and the prediction for each
# held-out karyotype is compared with its fitness from all the data.
# Karyotypes outside the domain are not tested: their fitness never came from
# their own counts. Attribute `folds`: the folds whose posterior mode was
# found (`rebuilt`), of them those found only by the second search
# (`restarted`, sparse_joint_inner_mode()), and those whose mode was not found
# (`failed`, left out); as_alfak() moves it to its `rebuild` record.
# `target`, when given (named by karyotype, on the scale of `observation`),
# replaces the fitness from all the data as what each prediction is compared
# with (as_alfak(xval_target = "own")); a karyotype whose target is NA is not
# tested.
sparse_joint_alfak_xval <- function(fit, fq, observation, level, divisor, target = NULL) {
  folds <- c(rebuilt = 0L, restarted = 0L, failed = 0L)
  empty <- list(R2R = NA_real_, predictions = numeric(0), observations = numeric(0),
                xval_data = data.frame(k = character(0), observation = numeric(0), prediction = numeric(0),
                                       stringsAsFactors = FALSE),
                tmp = matrix(numeric(0), ncol = 2L, dimnames = list(NULL, c("test_f", "est_f"))))
  if (!length(fq)) return(structure(empty, folds = folds))
  summary <- fit$summary
  n <- nrow(summary)
  n_major <- fit$diagnostics$n_major
  fold <- unlist(lapply(seq_along(fq), function(i) {
    members <- c(fq[[i]], alfak_neighbours(fq[[i]]))
    stats::setNames(rep(i, length(members)), members)
  }))
  fold <- fold[!duplicated(names(fold))]
  problem <- sparse_joint_problem(fit$data, fit$settings)
  depth_first <- if (is.null(problem$tmb_data[["y"]])) sum(problem$tmb_data$y0) else sum(problem$tmb_data[["y"]][, 1L])
  never_seen <- log(depth_first) + fit$settings$initial_frequency[[1L]]
  never_seen_pair <- if (is.null(problem$tmb_data$y_start)) NULL else
    log(colSums(problem$tmb_data$y_start)) + fit$settings$initial_frequency[[1L]]
  karyotypes <- problem$domain$karyotypes
  # Drift weight (state space) of a state seen at no time point: 1 / (half a
  # cell of each of an interval's two time points).
  drift_unseen <- if (is.null(problem$tmb_data$drift_weight)) NULL else {
    depth <- colSums(problem$tmb_data[["y"]])
    depth[-length(depth)] + depth[-1L]
  }
  self <- 2 * exp(problem$kernel$log_self) - 1
  weight_major <- rowSums(as.matrix(summary[grep("^count_t[0-9]+$", names(summary))]))[seq_len(n_major)]
  reference <- fit$trend$reference$fitness
  pairs <- lapply(unique(fold), function(i) {
    members <- names(fold)[fold == i]
    state <- match(members, summary$karyotype)
    tested <- members[!is.na(state)]
    state <- state[!is.na(state)]
    if (!length(state)) return(NULL)
    weight <- rep(1, n)
    weight[state] <- 0
    prior_mean <- problem$tmb_data$zeta_prior_mean
    prior_sd <- problem$tmb_data$zeta_prior_sd
    # A matrix (pairwise method): one column per pair, each centred, as in the
    # fit, on the depth at the start of its pair.
    if (is.matrix(prior_mean)) {
      prior_mean[state, ] <- matrix(never_seen_pair, length(state), ncol(prior_mean), byrow = TRUE)
      prior_sd[state, ] <- fit$settings$initial_frequency[[2L]]
    } else {
      prior_mean[state] <- never_seen
      prior_sd[state] <- fit$settings$initial_frequency[[2L]]
    }
    # A fold holding every major karyotype leaves nothing to predict from.
    major <- setdiff(seq_len(n_major), state)
    if (!length(major)) return(NULL)
    total <- problem$total * weight
    design <- sparse_joint_design(karyotypes, colSums(karyotypes * total) / sum(total),
                                  karyotypes[major, , drop = FALSE], fit$settings$shell_power)$design
    # State space: the drift variance of a state scales with the inverse of
    # its frequency, from its counts; held out, it takes that of a state seen
    # at no time point.
    drift_weight <- problem$tmb_data$drift_weight
    if (!is.null(drift_weight)) drift_weight[state, ] <- matrix(drift_unseen, length(state), ncol(drift_weight),
                                                                byrow = TRUE)
    mode <- tryCatch(sparse_joint_rebuild(fit, weight, prior_mean, prior_sd, design = design, posterior = FALSE,
                                          drift_weight = drift_weight),
                     error = function(e) NULL)
    if (is.null(mode)) {
      folds[["failed"]] <<- folds[["failed"]] + 1L
      return(NULL)
    }
    folds[["rebuilt"]] <<- folds[["rebuilt"]] + 1L
    if (isTRUE(attr(mode, "restart"))) folds[["restarted"]] <<- folds[["restarted"]] + 1L
    held_out <- self * exp(mode$g)
    # Anchor the refit on the majors outside the fold, whose relative fitness
    # it shares with the full fit up to a constant.
    w <- weight_major[major] / sum(weight_major[major])
    shift <- sum(w * (held_out[major] - summary$fitness_mean[major]))
    relative <- held_out[state] - shift - reference
    test_f <- if (is.null(target)) observation[tested] else target[tested]
    cbind(test_f = test_f, est_f = (relative + level) / divisor[tested])
  })
  tmp <- do.call(rbind, pairs)
  if (is.null(tmp)) return(structure(empty, folds = folds))
  tmp <- tmp[stats::complete.cases(tmp), , drop = FALSE]
  observations <- tmp[, "test_f"]
  predictions <- tmp[, "est_f"]
  structure(list(R2R = if (nrow(tmp) >= 2L) alfak_r2r(observations, predictions) else NA_real_,
                 predictions = predictions, observations = observations,
                 xval_data = data.frame(k = rownames(tmp), observation = unname(observations),
                                        prediction = unname(predictions), stringsAsFactors = FALSE),
                 tmp = tmp),
            folds = folds)
}

#' Convert a sparse joint fit to the outputs of alfak
#'
#' Produces, from a fit of [fit_sparse_joint()], the objects that
#' `alfakR::alfak()` (branch dev2, commit f93b2d2) saves, with the same
#' names, columns and layout, so that code written for alfak results can read them.
#' [write_alfak_outputs()] saves them under alfak's file names, and
#' [alfak_compat()] does both in one call with alfak's arguments.
#'
#' Fits of two or more time points are converted alike. The karyotypes are
#' chosen as alfak chooses them. The frequent karyotypes
#' (`fq`) have at least `minobs` cells over all time points; `nn` are their
#' one-step neighbours without nullisomy; the landscape covers both and the
#' one-step neighbours of `nn`. `minobs` affects only this choice. The fit
#' itself uses every cell, with its own major karyotypes.
#'
#' Where alfak has bootstrap replicates, these are draws from the posterior
#' of the model: jointly for all karyotypes, so that a difference between two
#' karyotypes has the uncertainty the model gives it, and widened to the
#' calibrated standard deviation of [predict.karst_sparse_joint_fit()]. They
#' come in mirrored pairs. As a result the landscape's `mean` and `median` are
#' the model's prediction and its `sd` the calibrated standard deviation,
#' while each is also the summary of `landscape_posterior_samples`, as in
#' alfak. `initial_fitness` equals `final_fitness`: the model has no
#' separate first estimate.
#'
#' The frequencies of the frequent karyotypes follow alfak's convention:
#' they are the frequencies at time 0 of alfak's time axis, from which
#' alfak projects to time `t` as `x0 * exp(f * t)`. The model estimates them
#' at the first time point, so each draw is moved back from `first_time`, the
#' time of the first time point on that axis, with the draw's `final_fitness`;
#' projecting the reported frequencies to `first_time` in alfak's way gives
#' back the model's frequencies at the first time point. With `first_time = 0`
#' the two coincide.
#'
#' The scale is alfak's. Fitness is the net growth rate per unit of time,
#' shifted so that the count-weighted mean of the major karyotypes is
#' `g0 = log(nb / n0) / dt`, the growth rate alfak assigns to the population,
#' with `dt` the first interval between time points, as in alfak.
#' alfak weights by the estimated initial frequencies of the frequent
#' karyotypes instead. With `n0 = NULL` and `nb = NULL` the model's own level
#' at its assumed birth rate is kept.
#'
#' `correct_efflux = TRUE` reports birth rates, converted as alfak's efflux
#' correction converts them: `(f - k) / v`, where `f` is relative fitness,
#' `v = 2 P_ii - 1` the share of divisions that return the parent's karyotype
#' less the share that leave it, and the constant `k` makes the mean over the
#' frequent karyotypes, weighted by their reported frequencies at time 0
#' (`final_frequencies` at the posterior mode), equal `g0`. alfak takes `v`
#' as `2 (1 - pm)^N - 1` for a karyotype of `N` copies; the model's own
#' `P_ii` differs from `(1 - pm)^N` by terms of order `pm^2`. The landscape,
#' the replicates, the cross-validation and `landscape_data` use the same
#' `k`. With `n0 = NULL` and `nb = NULL` the model's own net growth rates are
#' divided by `v`. Up to karst cfabe12 the level was added first and the sum
#' divided by `v`, which shifts the major karyotypes' mean away from `g0`.
#'
#' The cross-validation uses alfak's folds: each frequent karyotype with its
#' one-step neighbours, each karyotype in the first fold that contains it. The
#' counts of a fold are held out and treated as never observed, the posterior
#' mode is found again with the fitted scales, and the predictions for the
#' fold are compared with the fitness estimated from all the data. Held-out
#' karyotypes also leave the trend's reference points: the distance
#' covariate is measured to the remaining major karyotypes. Only karyotypes
#' inside the model domain are tested, and a fold holding every major
#' karyotype is skipped. `R2R` is alfak's statistic on these pairs.
#'
#' What a held-out prediction is compared with (`xval_target`). alfak
#' compares it with one bootstrap draw of the karyotype's first-stage fitness,
#' an estimate from its own counts with their sampling noise. By default
#' (`"model"`) it is compared here with the model's fitness from all the
#' data, which comes from the same smooth model as the prediction and lies
#' close to it, so that the scores are higher than alfak's and not on its
#' scale. With `"own"` it is compared with the karyotype's fitness from its
#' own counts: every other latent variable of the fit stays at the fit's mode,
#' and the karyotype's own terms of the objective (its counts, its initial
#' abundance term and, in the state-space method, its own transitions) are
#' minimised over its birth rate and its own abundances, without the
#' landscape prior on its birth rate. With `xval_resample = TRUE` its counts
#' are first resampled once, cell by cell at each time point, as alfak's
#' bootstrap resamples cells (with seed `xval_seed`; the global random state
#' is left as it was). Only karyotypes with at least one cell in the counts
#' the fit uses are then tested.
#'
#' The replicates are random draws from the posterior. With `seed`, they are
#' drawn from a stream of their own: the generator is set to
#' Mersenne-Twister, Inversion and Rejection, seeded with `seed`, and the
#' caller's random state (and generator kinds) is restored afterwards, so
#' `as_alfak(fit, seed = s)` draws exactly what `set.seed(s)` with those kinds
#' followed by `as_alfak(fit)` draws. Without `seed`, the draws continue the
#' caller's random stream, as before. Either way the output records what
#' reproduces them (`rng`): the seed (`NA` without one), the generator kinds
#' and the random state at the start of the draws (`.Random.seed`), and
#' `xval_seed` when the cross-validation resampled counts (otherwise `NA`).
#' Setting `.Random.seed` to `rng$state` (or passing `seed = rng$seed`) and
#' calling `as_alfak()` with the same fit and arguments gives the same output.
#'
#' @param fit An `karst_sparse_joint_fit`, or an
#'   `karst_sparse_joint_rate_fit`, whose point fit is then used.
#' @param minobs Minimum number of cells, over all time points, of a frequent
#'   karyotype.
#' @param nboot Number of posterior draws, alfak's bootstrap replicates.
#' @param n0,nb Population sizes that set the scale as in alfak, or both
#'   `NULL` to keep the model's level.
#' @param correct_efflux Logical; report birth rates instead of net growth
#'   rates, converted as alfak converts them (see Details).
#' @param xval Logical; run the cross-validation. With `FALSE`, `xval` holds
#'   no pairs and `R2R` is `NA`.
#' @param xval_target What a held-out prediction is compared with: `"model"`
#'   (the default), the model's fitness from all the data; `"own"`, the
#'   karyotype's fitness from its own counts (see Details).
#' @param xval_resample Logical; with `xval_target = "own"`, resample the
#'   counts once before estimating (alfak's one bootstrap draw), or use the
#'   counts as they are.
#' @param xval_seed Seed of that resampling.
#' @param seed Optional whole number: seed of the posterior draws (see
#'   Details). `NULL` (the default) continues the caller's random stream.
#' @param landscape_data_output Logical; also return `landscape_data`, the
#'   counterpart of alfak's Kriging models: a list with elements `mean` and
#'   `median`, each an object whose [predict()] method returns the fitness of
#'   any karyotypes on the same scale as `landscape`.
#' @param first_time Time of the first time point on alfak's time axis (the
#'   first passage time, or column name times `dt`); sets the time 0 of the
#'   reported frequencies.
#'
#' @return An `karst_alfak_output` list with `bootstrap_res`, `landscape`,
#'   `landscape_posterior_samples`, `xval` (`R2R`, `predictions`,
#'   `observations`, `xval_data`, and `tmp`, the paired matrix of earlier
#'   alfak versions), `landscape_data` (`NULL` unless requested), `fit`, and
#'   With `xval_target = "own"`, `xval` also holds `target = "own"`.
#'   `rng`, what reproduces the draws (`seed`, `kind`, `state`, `xval_seed`;
#'   written by [write_alfak_outputs()] as `karst_rng.Rds`), and
#'   `rebuild`, how the posterior of the fit was rebuilt (not written by
#'   [write_alfak_outputs()]): the posterior is taken at the fit's stored
#'   mode, and `gradient` is the largest absolute gradient of the joint
#'   objective over the latent variables there (near 0 at an exact mode);
#'   `xval_folds` counts the cross-validation folds whose mode was found, of
#'   them those found only by the second search, and those left out because
#'   no mode was found.
#' @export
as_alfak <- function(fit, minobs = 20, nboot = 45, n0 = 1e5, nb = 1e7, correct_efflux = FALSE,
                      xval = TRUE, landscape_data_output = FALSE, first_time = 0, xval_target = c("model", "own"),
                      xval_resample = TRUE, xval_seed = 1L, seed = NULL) {
  if (inherits(fit, "karst_sparse_joint_rate_fit")) fit <- fit$fits[[fit$point]]
  if (!inherits(fit, "karst_sparse_joint_fit")) {
    stop("`fit` must come from fit_sparse_joint() or fit_sparse_joint_rates().", call. = FALSE)
  }
  # driver_known: the alfak outputs (posterior draws, cross-validation folds)
  # have not been checked for a fit with `driver_chromosomes`; not offered.
  if (!is.null(fit$settings$driver_chromosomes)) {
    stop("as_alfak() is not available for a fit with `driver_chromosomes` (study build).", call. = FALSE)
  }
  # beyond_prior: nor for a fit with an option of the beyond-prior study: the
  # posterior draws, the folds and the own-count targets rebuild the problem
  # and its design in their own ways, which have not been checked with them.
  if (length(sparse_joint_bp_set(fit$settings))) {
    stop(sprintf("as_alfak() is not available for a fit with %s (study build).",
                 sparse_joint_bp_quote(sparse_joint_bp_set(fit$settings))), call. = FALSE)
  }
  validate_scalar(minobs, "minobs", lower = 0)
  validate_scalar(nboot, "nboot", lower = 1)
  validate_scalar(first_time, "first_time")
  if (nboot != round(nboot)) stop("`nboot` must be a whole number.", call. = FALSE)
  nboot <- as.integer(nboot)
  if (xor(is.null(n0), is.null(nb))) stop("Give both `n0` and `nb`, or neither.", call. = FALSE)
  if (!is.null(n0)) {
    validate_scalar(n0, "n0", lower = .Machine$double.eps)
    validate_scalar(nb, "nb", lower = .Machine$double.eps)
  }
  xval_target <- match.arg(xval_target)
  validate_scalar(xval_seed, "xval_seed")
  if (!is.null(seed)) {
    validate_scalar(seed, "seed")
    if (seed != round(seed) || abs(seed) > .Machine$integer.max) {
      stop("`seed` must be a whole number within the integer range.", call. = FALSE)
    }
  }
  for (flag in c("correct_efflux", "xval", "landscape_data_output", "xval_resample")) {
    value <- get(flag)
    if (!is.logical(value) || length(value) != 1L || is.na(value)) {
      stop(sprintf("`%s` must be TRUE or FALSE.", flag), call. = FALSE)
    }
  }
  # The input as given: a fit that left time points out keeps it in `fit$input`.
  input <- if (is.null(fit$input)) fit$data else fit$input
  counts <- input$counts
  fq <- rownames(counts)[rowSums(counts) >= minobs]
  if (!length(fq)) {
    stop(sprintf("no frequent karyotypes detected for minobs = %s; frequent karyotypes require rowSums(x) >= minobs",
                 format(minobs, trim = TRUE)), call. = FALSE)
  }
  nn <- alfak_neighbours(fq)
  k <- unique(c(fq, nn, alfak_neighbours(nn)))
  prediction <- stats::predict(fit, k)
  divisor <- if (correct_efflux) 2 * sparse_joint_self_probability(parse_karyotypes(k), fit$data$beta) - 1 else
    rep(1, length(k))
  names(divisor) <- k

  solver <- sparse_joint_rebuild(fit)$solver
  rng <- alfak_rng_start(seed)
  rng_caller <- rng$caller
  if (!is.null(seed)) on.exit(alfak_rng_restore(rng_caller), add = TRUE)
  draws <- sparse_joint_relative_draws(fit, solver, k, prediction, max(nboot %/% 2L, 1L))
  # Relative fitness (net growth rate minus the reference), one column per draw.
  relative <- alfak_symmetric_columns(prediction$relative_fitness, prediction$relative_sd, draws$relative, nboot)

  # Log abundances of the frequent karyotypes at the first time point: drawn
  # with the fitness for those in the domain, the observed count for the
  # others. Each state's log abundance at the first time point among the
  # latent variables; a state with none there takes its observed count.
  zeta_index <- sparse_joint_first_sample_latent(fit, solver)
  inside <- match(fq, fit$summary$karyotype)
  inside[!is.na(inside)][is.na(zeta_index[inside[!is.na(inside)]])] <- NA
  log_first <- log(pmax(counts[fq, 1L], .Machine$double.xmin))
  log_count <- matrix(log_first, length(fq), nboot)
  rows <- which(!is.na(inside))
  if (length(rows)) {
    mode <- sparse_joint_first_sample_zeta(fit)[inside[rows]]
    log_first[rows] <- mode
    deviation <- draws$latent[zeta_index[inside[rows]], , drop = FALSE]
    pairs <- nboot %/% 2L
    shift <- matrix(0, length(rows), nboot)
    if (pairs > 0L) {
      shift[, seq(1L, 2L * pairs, 2L)] <- deviation[, seq_len(pairs)]
      shift[, seq(2L, 2L * pairs, 2L)] <- -deviation[, seq_len(pairs)]
    }
    log_count[rows, ] <- mode + shift
  }

  # What is added to relative fitness before dividing by `divisor`: the
  # reference itself (the model's level), or the level that alfak gives the
  # population, with alfak's population growth log(nb / n0) over the first
  # interval between time points of the input (the whole interval for two).
  growth <- if (is.null(n0)) NULL else log(nb / n0) / diff(karst_data_times(input))[[1L]]
  level <- if (is.null(n0)) {
    fit$trend$reference$fitness
  } else if (correct_efflux) {
    -alfak_efflux_constant(prediction$relative_fitness[match(fq, k)], divisor[fq], log_first, first_time, growth)
  } else {
    growth
  }
  samples <- (relative + level) / divisor
  landscape <- data.frame(k = k,
                          mean = alfak_row_summary(samples, mean),
                          median = alfak_row_summary(samples, stats::median),
                          sd = alfak_row_summary(samples, stats::sd),
                          fq = k %in% fq, nn = k %in% nn, stringsAsFactors = FALSE)

  final_fitness <- t(samples[match(fq, k), , drop = FALSE])
  colnames(final_fitness) <- fq

  # Frequencies of the frequent karyotypes among themselves, moved back from
  # the first time point to time 0 with each draw's fitness.
  log_count <- log_count - first_time * t(final_fitness)
  frequency <- t(exp(sweep(log_count, 2L, apply(log_count, 2L, max), "-")))
  frequency <- frequency / rowSums(frequency)
  colnames(frequency) <- fq

  nn_fitness <- if (length(nn)) t(samples[match(nn, k), , drop = FALSE]) else matrix(numeric(0), nboot, 0L)
  if (length(nn)) colnames(nn_fitness) <- nn
  bootstrap_res <- list(initial_fitness = final_fitness, final_fitness = final_fitness,
                        initial_frequencies = frequency, final_frequencies = frequency, nn_fitness = nn_fitness)
  attr(bootstrap_res, "bootstrap_retry_log") <- data.frame(
    target_replicate = integer(0), attempt = integer(0), error_message = character(0),
    warning_message = character(0), stringsAsFactors = FALSE
  )
  attr(bootstrap_res, "bootstrap_retry_summary") <- list(
    requested_nboot = nboot, successful_replicates = nboot, total_attempts = nboot,
    failed_attempts = 0L, max_attempts = nboot * 20L
  )

  observation <- stats::setNames(landscape$mean, k)
  # Targets from each karyotype's own counts, on the landscape's scale, for
  # the karyotypes of the folds (each frequent karyotype and its neighbours).
  target <- NULL
  if (xval && xval_target == "own") {
    members <- unique(c(fq, alfak_neighbours(fq)))
    own <- sparse_joint_own_fitness(fit, members, resample = xval_resample, seed = xval_seed)
    target <- stats::setNames((as.numeric(own) - fit$trend$reference$fitness + level) / divisor[members], members)
  }
  cross_validation <- if (xval) {
    sparse_joint_alfak_xval(fit, fq, observation, level, divisor, target)
  } else {
    sparse_joint_alfak_xval(fit, character(0), observation, level, divisor)
  }
  # How the posterior was rebuilt: the largest gradient of the joint objective
  # at the fit's stored mode, where the posterior is taken (`gradient`), and
  # the cross-validation folds.
  rebuild <- list(gradient = solver$gradient, xval_folds = attr(cross_validation, "folds"))
  attr(cross_validation, "folds") <- NULL
  rng <- list(seed = if (is.null(seed)) NA_integer_ else as.integer(seed), kind = rng$kind, state = rng$state,
              xval_seed = if (xval && xval_target == "own" && xval_resample) as.integer(xval_seed) else NA_integer_)
  if (!is.null(target)) cross_validation$target <- "own"

  landscape_data <- if (landscape_data_output) {
    model <- structure(list(fit = fit, level = level, correct_efflux = correct_efflux),
                       class = "karst_alfak_landscape")
    list(mean = model, median = model)
  } else NULL

  structure(list(bootstrap_res = bootstrap_res, landscape = landscape, landscape_posterior_samples = unname(samples),
                 xval = cross_validation, landscape_data = landscape_data, fit = fit, rng = rng,
                 rebuild = rebuild),
            class = "karst_alfak_output")
}

# The random state of as_alfak()'s draws. With `seed`, the caller's state
# (`.Random.seed`, absent in a fresh session, and the generator kinds) is kept
# in `caller` and the draws get a stream of their own; without, the draws
# continue the caller's stream, which is created first if absent (set.seed(NULL),
# as R would on the first draw), so that its start can be recorded. `kind` and
# `state` are the generator kinds and `.Random.seed` where the draws start.
alfak_rng_kind <- c("Mersenne-Twister", "Inversion", "Rejection")
alfak_rng_start <- function(seed) {
  env <- globalenv()
  caller <- NULL
  if (!is.null(seed)) {
    caller <- list(kind = RNGkind(),
                   state = if (exists(".Random.seed", envir = env, inherits = FALSE)) get(".Random.seed", envir = env))
    RNGkind(alfak_rng_kind[[1L]], alfak_rng_kind[[2L]], alfak_rng_kind[[3L]])
    set.seed(seed)
  } else if (!exists(".Random.seed", envir = env, inherits = FALSE)) {
    set.seed(NULL)
  }
  list(kind = RNGkind(), state = get(".Random.seed", envir = env, inherits = FALSE), caller = caller)
}
alfak_rng_restore <- function(caller) {
  env <- globalenv()
  suppressWarnings(RNGkind(caller$kind[[1L]], caller$kind[[2L]], caller$kind[[3L]]))
  if (is.null(caller$state)) {
    if (exists(".Random.seed", envir = env, inherits = FALSE)) rm(".Random.seed", envir = env)
  } else {
    assign(".Random.seed", caller$state, envir = env)
  }
}

#' Save alfak outputs
#'
#' Writes the objects of [as_alfak()] under the file names of
#' `alfakR::alfak()`: `bootstrap_res.Rds`, `landscape.Rds`,
#' `landscape_posterior_samples.Rds`, `xval.Rds` and, when present,
#' `landscape_data.Rds`. The karst fit is saved beside them as
#' `karst_fit.Rds`, and what reproduces the draws (`rng` of [as_alfak()]) as
#' `karst_rng.Rds`.
#'
#' @param x An `karst_alfak_output` from [as_alfak()].
#' @param outdir Directory, created if needed.
#'
#' @return The paths written, invisibly.
#' @export
write_alfak_outputs <- function(x, outdir) {
  if (!inherits(x, "karst_alfak_output")) stop("`x` must come from as_alfak().", call. = FALSE)
  if (!is.character(outdir) || length(outdir) != 1L || !nzchar(outdir)) {
    stop("`outdir` must be one directory path.", call. = FALSE)
  }
  dir.create(outdir, recursive = TRUE, showWarnings = FALSE)
  objects <- list(bootstrap_res.Rds = x$bootstrap_res, landscape.Rds = x$landscape,
                  landscape_posterior_samples.Rds = x$landscape_posterior_samples, xval.Rds = x$xval)
  if (!is.null(x$landscape_data)) objects$landscape_data.Rds <- x$landscape_data
  objects$karst_fit.Rds <- x$fit
  if (!is.null(x$rng)) objects$karst_rng.Rds <- x$rng
  paths <- file.path(outdir, names(objects))
  for (i in seq_along(objects)) saveRDS(objects[[i]], file = paths[[i]])
  invisible(paths)
}

#' Fit a landscape with the arguments and outputs of alfak
#'
#' A replacement for `alfakR::alfak()` (branch dev2, commit f93b2d2) that
#' fits the sparse joint model, [fit_sparse_joint()], instead. It takes the same input,
#' writes the same files to `outdir` (see [as_alfak()] for how each is
#' obtained) and returns the cross-validation R-squared invisibly, so that a
#' pipeline built on alfak can switch by calling this function. The fit
#' itself is also saved, as `karst_fit.Rds`, and what reproduces the draws as
#' `karst_rng.Rds`.
#'
#' `yi$x` has one column per time point, two or more; their times are
#' `passage_times` or, without `passage_times`,
#' `as.numeric(colnames(yi$x)) * yi$dt`, as in alfak. The fit uses the times
#' between them; the time of the first sets the time 0 of the reported
#' frequencies (`first_time` of [as_alfak()]). `pm` is the
#' missegregation rate, `beta` of [fit_sparse_joint()]. alfak's arguments
#' for its own neighbour prior and Kriging (`nn_prior`, `nn_prior_sd`,
#' `nn_prior_sd_floor`, `krig_bootstrap_mode`) have no counterpart; giving
#' one is an error.
#'
#' The model needs a baseline birth rate per unit of time, `birth_rate`
#' (default 1), passed through `...` like any other argument of
#' [fit_sparse_joint()]. It is not the population growth `log(nb / n0)`,
#' which only sets the level of the reported fitness.
#'
#' @param yi List with `x`, a count matrix with karyotype row names and one
#'   column per time point, and `dt`, the time per unit of the column names.
#' @param outdir Directory for the output files.
#' @param passage_times Optional times of the time points, one per column of
#'   `yi$x`.
#' @param minobs,nboot,n0,nb,correct_efflux,landscape_data_output,xval_target,seed See
#'   [as_alfak()].
#' @param pm Missegregation rate per chromosome copy and division.
#' @param allow_noninteger_counts Logical; round non-integer counts with a
#'   warning instead of stopping.
#' @param ... Further arguments of [fit_sparse_joint()], such as
#'   `birth_rate`, `min_cn` and `max_cn`.
#'
#' @return The cross-validation R-squared, invisibly.
#' @export
alfak_compat <- function(yi, outdir, passage_times = NULL, minobs = 20, nboot = 45, n0 = 1e5, nb = 1e7,
                  pm = 0.00005, allow_noninteger_counts = FALSE, correct_efflux = FALSE,
                  landscape_data_output = FALSE, xval_target = c("model", "own"), seed = NULL, ...) {
  xval_target <- match.arg(xval_target)
  extra <- names(list(...))
  unsupported <- intersect(extra, c("nn_prior", "nn_prior_sd", "nn_prior_sd_floor", "krig_bootstrap_mode"))
  if (length(unsupported)) {
    stop(sprintf("karst has no counterpart of alfak's %s.", paste0("`", unsupported, "`", collapse = ", ")),
         call. = FALSE)
  }
  # driver_known: refused before the fit, as as_alfak() would refuse it after.
  if (sparse_joint_driver_given(list(...))) {
    stop("alfak_compat() does not take `driver_chromosomes` (study build).", call. = FALSE)
  }
  # beyond_prior: nor the options of the beyond-prior study.
  if (length(sparse_joint_bp_given(list(...)))) {
    stop(sprintf("alfak_compat() does not take %s (study build).",
                 sparse_joint_bp_quote(sparse_joint_bp_given(list(...)))), call. = FALSE)
  }
  if (!is.list(yi) || is.null(yi$x)) stop("`yi` must be a list containing a count matrix `x`.", call. = FALSE)
  x <- yi$x
  if (is.data.frame(x)) x <- as.matrix(x)
  if (!is.matrix(x) || !is.numeric(x)) stop("`yi$x` must be a numeric matrix.", call. = FALSE)
  if (ncol(x) < 2L) {
    stop(sprintf("karst fits two or more time points; `yi$x` has %d column.", ncol(x)), call. = FALSE)
  }
  if (any(abs(x - round(x)) > sqrt(.Machine$double.eps), na.rm = TRUE)) {
    if (!isTRUE(allow_noninteger_counts)) {
      stop("`yi$x` contains non-integer counts; set `allow_noninteger_counts = TRUE` to round them.", call. = FALSE)
    }
    warning("Non-integer counts in `yi$x` were rounded.", call. = FALSE)
    x <- round(x)
  }
  times <- if (is.null(passage_times)) {
    if (is.null(yi$dt) || !is.numeric(yi$dt) || length(yi$dt) != 1L || !is.finite(yi$dt)) {
      stop("`yi$dt` must be a single finite number when `passage_times` is NULL.", call. = FALSE)
    }
    axis <- suppressWarnings(as.numeric(colnames(x)))
    if (length(axis) != ncol(x) || any(!is.finite(axis))) {
      stop("Without `passage_times`, `colnames(yi$x)` must be numeric.", call. = FALSE)
    }
    axis * yi$dt
  } else {
    if (!is.numeric(passage_times) || length(passage_times) != ncol(x) || any(!is.finite(passage_times))) {
      stop("`passage_times` must give one finite time per time point.", call. = FALSE)
    }
    passage_times
  }
  interval <- diff(as.numeric(times))
  if (any(interval <= 0)) stop("Each time point must come after the one before.", call. = FALSE)
  # Two time points as before; more with their times.
  fit <- if (ncol(x) == 2L) fit_sparse_joint(x, dt = interval, beta = pm, ...) else
    fit_sparse_joint(x, times = as.numeric(times), beta = pm, ...)
  out <- as_alfak(fit, minobs = minobs, nboot = nboot, n0 = n0, nb = nb, correct_efflux = correct_efflux,
                   landscape_data_output = landscape_data_output, first_time = as.numeric(times)[1L],
                   xval_target = xval_target, seed = seed)
  write_alfak_outputs(out, outdir)
  invisible(out$xval$R2R)
}

#' Fitness from an alfak-style landscape model
#'
#' @param object An element of `landscape_data` from [as_alfak()].
#' @param x Karyotypes, as a matrix with one row per karyotype or as labels.
#' @param ... Unused.
#'
#' @return A one-column matrix of fitness on the scale of the landscape.
#' @export
predict.karst_alfak_landscape <- function(object, x, ...) {
  if (is.factor(x)) x <- as.character(x)
  labels <- if (is.character(x)) x else {
    karyotypes <- as.matrix(x)
    if (any(abs(karyotypes - round(karyotypes)) > 1e-8, na.rm = TRUE)) {
      warning("Non-integer copy numbers in `x` were rounded.", call. = FALSE)
    }
    karyotypes <- round(karyotypes)
    storage.mode(karyotypes) <- "integer"
    format_karyotypes(karyotypes)
  }
  # `level` is added to relative fitness before the division by 2 P_ii - 1:
  # the reference, g0, or minus alfak's constant k (see as_alfak()).
  prediction <- stats::predict(object$fit, labels)
  value <- prediction$relative_fitness + object$level
  if (isTRUE(object$correct_efflux)) {
    unique_labels <- unique(prediction$karyotype)
    self <- 2 * sparse_joint_self_probability(parse_karyotypes(unique_labels), object$fit$data$beta) - 1
    value <- value / self[match(prediction$karyotype, unique_labels)]
  }
  matrix(value, ncol = 1L)
}

#' @export
print.karst_alfak_output <- function(x, ...) {
  cat("<karst_alfak_output>\n")
  cat("  frequent karyotypes:", sum(x$landscape$fq), " neighbours:", sum(x$landscape$nn),
      " landscape rows:", nrow(x$landscape), "\n")
  cat("  posterior draws:", ncol(x$landscape_posterior_samples), " xval R2R:", format(x$xval$R2R), "\n")
  invisible(x)
}
