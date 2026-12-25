# Step 3, form K1d (NOTE_P1.md section 5; Q5): for each major unseen at the
# first time point, its fitness if it started at the detection bound and if
# it arose during the interval, at the fit's own scales and chosen history.
# An output, not a change of the estimate: `unseen_range = FALSE`. R only.
# Marks: `bp3-K1d:`.
SJ = "R/sparse-joint.R"
RD = "man/fit_sparse_joint.Rd"
FUNCTIONS = r'''# bp3-K1d: the two scenarios (NOTE_P1.md 5.2). "bound": the state started at
# the detection bound, an expected log(-log 0.05) = 1.097 log cells (3.0
# cells, the largest start a zero count allows at the 5% level); "new": it
# arose during the interval, -40 (no cell at the first time point). A pin is
# the prior N(pin, 0.01^2) in place of the state's prior.
sparse_joint_unseen_pins <- c(bound = log(-log(0.05)), new = -40)
sparse_joint_unseen_pin_sd <- 0.01

# bp3-K1d: the range of fitness of the majors unseen at the first time point
# (U: majors with y0 = 0 < y1). For each scenario every state of U is pinned
# (a pooled state of `initial_pool` leaves the pool; the level mu stays with
# its prior, so the pool may be empty), and the posterior is rebuilt by
# sparse_joint_rebuild() at the fit's own scales and history: the inner search
# starts from the fit's mode with the pinned states at their pin, and once
# more from the initial latent values if that fails. Relative fitness and its
# calibrated sd are computed as the fit computes them (reference: the
# count-weighted mean fitness of the majors of the same scenario). "new" is
# attainable for a state if its expected count at the second time point under
# "new" is at least half its count there; if not, its "new" values are NA.
# Returns the table, one row per state of U, the scenarios (failed, message,
# restart, objective, seconds, pooled states left) and the reference weights.
sparse_joint_unseen_range <- function(fit) {
  summary <- fit$summary
  problem <- sparse_joint_problem(fit$data, fit$settings)
  domain <- problem$domain
  n <- length(domain$labels)
  y0 <- domain$y[, 1L]
  y1 <- domain$y[, 2L]
  unseen <- which(seq_len(n) <= domain$n_major & y0 == 0 & y1 > 0)
  cells <- ifelse(seq_len(n) <= domain$n_major, problem$total, 0)
  reference <- data.frame(karyotype = domain$labels[cells > 0], cells = cells[cells > 0],
                          weight = cells[cells > 0] / sum(cells), stringsAsFactors = FALSE)
  self <- 2 * exp(problem$kernel$log_self) - 1
  observed <- rowSums(problem$used) > 0
  pool <- problem$tmb_data$zeta_pool
  scenario <- function(name) {
    begun <- proc.time()[["elapsed"]]
    pin <- sparse_joint_unseen_pins[[name]]
    prior_mean <- problem$tmb_data$zeta_prior_mean
    prior_sd <- problem$tmb_data$zeta_prior_sd
    prior_mean[unseen] <- pin
    prior_sd[unseen] <- sparse_joint_unseen_pin_sd
    left <- if (is.null(pool)) NULL else replace(pool, unseen, 0L)
    start <- fit
    start$posterior$zeta[unseen] <- pin
    rebuilt <- tryCatch(sparse_joint_rebuild(start, zeta_prior_mean = prior_mean, zeta_prior_sd = prior_sd,
                                             zeta_pool = if (any(pool == 1L)) left),
                        error = function(e) e)
    # pooled states left in the scenario (NA without `initial_pool`)
    pool_left <- if (is.null(pool) || !any(pool == 1L)) NA_integer_ else sum(left)
    if (inherits(rebuilt, "error")) {
      return(list(failed = TRUE, message = conditionMessage(rebuilt), restart = NA, value = NA_real_,
                  seconds = proc.time()[["elapsed"]] - begun, pool_left = pool_left))
    }
    solver <- rebuilt$solver
    g_index <- which(solver$names == "g")
    log_birth_sd <- sqrt(solver$variance(g_index))
    fitness <- self * exp(solver$mode[g_index])
    relative <- sparse_joint_relative(solver, g_index, fitness, log_birth_sd, cells)
    list(failed = FALSE, message = NA_character_, restart = !is.null(solver$restart), value = solver$value,
         relative = relative$mean,
         sd = sparse_joint_calibrate(relative$sd, relative$mean, summary$shell, fit$trend$birth_rate,
                                     fit$trend$calibration, observed = observed),
         expected_t1 = as.numeric(solver$expected_t1), seconds = proc.time()[["elapsed"]] - begun,
         pool_left = pool_left)
  }
  scenario_names <- names(sparse_joint_unseen_pins)
  runs <- if (length(unseen)) lapply(stats::setNames(nm = scenario_names), scenario) else NULL
  scenarios <- data.frame(
    scenario = scenario_names, pin = unname(sparse_joint_unseen_pins), pin_sd = sparse_joint_unseen_pin_sd,
    run = length(unseen) > 0L,
    failed = if (length(unseen)) vapply(runs, `[[`, logical(1), "failed") else FALSE,
    message = if (length(unseen)) vapply(runs, function(r) as.character(r$message), character(1)) else
      "no major unseen at the first time point",
    inner_restart = if (length(unseen)) vapply(runs, function(r) as.logical(r$restart), logical(1)) else NA,
    value = if (length(unseen)) vapply(runs, function(r) as.numeric(r$value), numeric(1)) else NA_real_,
    seconds = if (length(unseen)) vapply(runs, function(r) as.numeric(r$seconds), numeric(1)) else 0,
    pool_left = if (length(unseen)) vapply(runs, function(r) as.integer(r$pool_left), integer(1)) else NA_integer_,
    stringsAsFactors = FALSE)
  rownames(scenarios) <- NULL
  column <- function(run, field) {
    if (is.null(run) || isTRUE(run$failed)) rep(NA_real_, length(unseen)) else run[[field]][unseen]
  }
  expected_t0 <- summary[[grep("^expected_", names(summary), value = TRUE)[[1L]]]]
  bound <- runs$bound
  new <- runs$new
  table <- data.frame(
    karyotype = domain$labels[unseen], count_t1 = y1[unseen], expected_t0 = expected_t0[unseen],
    relative_fitness = summary$relative_fitness[unseen], relative_sd = summary$relative_sd[unseen],
    relative_fitness_bound = column(bound, "relative"), relative_sd_bound = column(bound, "sd"),
    relative_fitness_new = column(new, "relative"), relative_sd_new = column(new, "sd"),
    expected_t1_bound = column(bound, "expected_t1"), expected_t1_new = column(new, "expected_t1"),
    stringsAsFactors = FALSE)
  table$new_attainable <- if (is.null(new) || isTRUE(new$failed)) rep(NA, length(unseen)) else
    table$expected_t1_new >= 0.5 * table$count_t1
  not_attainable <- !is.na(table$new_attainable) & !table$new_attainable
  table$relative_fitness_new[not_attainable] <- NA_real_
  table$relative_sd_new[not_attainable] <- NA_real_
  table$inner_restart_bound <- rep(if (is.null(bound)) NA else as.logical(bound$restart), length(unseen))
  table$inner_restart_new <- rep(if (is.null(new)) NA else as.logical(new$restart), length(unseen))
  table$failed_bound <- rep(if (is.null(bound)) NA else bound$failed, length(unseen))
  table$failed_new <- rep(if (is.null(new)) NA else new$failed, length(unseen))
  rownames(table) <- NULL
  list(table = table, scenarios = scenarios, reference = reference)
}

# bp3-K1d: adds the range to a fit. A failure of K1d does not fail the fit:
# it is recorded in `diagnostics$unseen_range$error` (a scenario that fails
# is recorded in its row). With `initial_pool`, `diagnostics$initial_pool`
# also gets the number of pooled states left in each scenario (0: the pool was
# empty there, and mu had only its prior).
sparse_joint_add_unseen_range <- function(fit) {
  result <- tryCatch(sparse_joint_unseen_range(fit), error = function(e) e)
  if (inherits(result, "error")) {
    fit$diagnostics$unseen_range <- list(error = conditionMessage(result))
    return(fit)
  }
  fit$unseen_range <- result$table
  fit$diagnostics$unseen_range <- list(scenarios = result$scenarios, reference = result$reference)
  if (!is.null(fit$diagnostics$initial_pool)) {
    left <- stats::setNames(result$scenarios$pool_left, paste0("pooled_left_", result$scenarios$scenario))
    fit$diagnostics$initial_pool <- c(fit$diagnostics$initial_pool, left)
  }
  fit
}

#' Fit the sparse joint count model
#'
#' Fits fitness'''
EDITS = [
(SJ, '''                               "scale_search", "initial_pool")
''', '''                               "scale_search", "initial_pool", "unseen_range")
'''),
(SJ, '''#' Fit the sparse joint count model
#'
#' Fits fitness''', FUNCTIONS),
# ---- sparse_joint_rebuild(): the pool flags can be replaced ------------------------
(SJ, '''sparse_joint_rebuild <- function(fit, weight = NULL, zeta_prior_mean = NULL, zeta_prior_sd = NULL,
                                 design = NULL, posterior = TRUE, drift_weight = NULL) {
''', '''# bp3-K1d: `zeta_pool` replaces the pool flags of `initial_pool` (a state
# pinned by K1d leaves the pool).
sparse_joint_rebuild <- function(fit, weight = NULL, zeta_prior_mean = NULL, zeta_prior_sd = NULL,
                                 design = NULL, posterior = TRUE, drift_weight = NULL, zeta_pool = NULL) {
'''),
(SJ, '''  if (!is.null(drift_weight)) tmb_data$drift_weight <- keep_shape(drift_weight, tmb_data$drift_weight)
''', '''  if (!is.null(drift_weight)) tmb_data$drift_weight <- keep_shape(drift_weight, tmb_data$drift_weight)
  if (!is.null(zeta_pool)) tmb_data$zeta_pool <- as.integer(zeta_pool)
'''),
(SJ, '''  own <- is.null(weight) && is.null(zeta_prior_mean) && is.null(zeta_prior_sd) && is.null(design) &&
    is.null(drift_weight) && all(problem$random %in% stored)
''', '''  own <- is.null(weight) && is.null(zeta_prior_mean) && is.null(zeta_prior_sd) && is.null(design) &&
    is.null(drift_weight) && is.null(zeta_pool) && all(problem$random %in% stored)
'''),
# ---- fit_sparse_joint(): roxygen ----------------------------------------------------
(SJ, '''#'   the balance prior; not with `initial_prior_override` or
#'   `initial_centring = "none"`. Two time points only.
''', '''#'   the balance prior; not with `initial_prior_override` or
#'   `initial_centring = "none"`. Two time points only.
#' @param unseen_range Study build only (beyond_prior step 3, form K1d).
#'   `FALSE`, the default, or `TRUE`: the fit gains `unseen_range`, for each
#'   major unseen at the first time point its relative fitness if it started
#'   at the detection bound (3.0 expected cells) and if it arose during the
#'   interval (no cell at the first time point), each from the posterior at
#'   the fit's scales and chosen history with those states pinned
#'   (`diagnostics$unseen_range`). It changes no other element of the fit.
#'   Two time points only.
'''),
# ---- fit_sparse_joint(): formals ----------------------------------------------------
(SJ, '''                             initial_pool = c("none", "majors", "later")) {
''', '''                             initial_pool = c("none", "majors", "later"),
                             unseen_range = FALSE) {
'''),
# ---- fit_sparse_joint(): checks (before the A0s check) ----------------------------
(SJ, '''  # bp3-A0s: only alone (main session 2026-12-06, ruling Q1 (a)): not with
''', '''  # bp3-K1d
  if (!is.logical(unseen_range) || length(unseen_range) != 1L || is.na(unseen_range)) {
    stop("`unseen_range` must be TRUE or FALSE.", call. = FALSE)
  }
  if (unseen_range) bp_set <- c(bp_set, "unseen_range")
  # bp3-A0s: only alone (main session 2026-12-06, ruling Q1 (a)): not with
'''),
# ---- fit_sparse_joint(): candidate histories ----------------------------------------
(SJ, '''    arguments$history_combine <- "choose"
''', '''    arguments$history_combine <- "choose"
    # bp3-K1d: computed once, at the chosen history (below).
    arguments$unseen_range <- FALSE
'''),
(SJ, '''      fit$history_average <- sparse_joint_history_average(fits, weight, history, is.finite(compared), chosen)
    }
    fit$diagnostics$seconds <- proc.time()[["elapsed"]] - started
''', '''      fit$history_average <- sparse_joint_history_average(fits, weight, history, is.finite(compared), chosen)
    }
    fit$diagnostics$seconds <- proc.time()[["elapsed"]] - started
    # bp3-K1d: at the chosen history, after the fit's own time is taken.
    if (unseen_range) {
      fit$settings$unseen_range <- TRUE
      fit <- sparse_joint_add_unseen_range(fit)
    }
'''),
# ---- fit_sparse_joint(): settings ---------------------------------------------------
(SJ, '''  if (initial_pool != "none") settings$initial_pool <- initial_pool
''', '''  if (initial_pool != "none") settings$initial_pool <- initial_pool
  # bp3-K1d
  if (unseen_range) settings$unseen_range <- TRUE
'''),
# ---- fit_sparse_joint(): a single history ------------------------------------------
(SJ, '''  if (!is.null(solver$restart)) fit$diagnostics$posterior_restart <- solver$restart
  sparse_joint_convergence_warning(fit$diagnostics$optimisation)
  fit
}
''', '''  if (!is.null(solver$restart)) fit$diagnostics$posterior_restart <- solver$restart
  # bp3-K1d: after the fit's own time is taken.
  if (isTRUE(settings$unseen_range)) fit <- sparse_joint_add_unseen_range(fit)
  sparse_joint_convergence_warning(fit$diagnostics$optimisation)
  fit
}
'''),
# ---- Rd ---------------------------------------------------------------------------------
(RD, '''  initial_pool = c("none", "majors", "later")
)''', '''  initial_pool = c("none", "majors", "later"),
  unseen_range = FALSE
)'''),
(RD, '''\\code{initial_prior_override} or \\code{initial_centring = "none"}. Two time
points only.}
}''', '''\\code{initial_prior_override} or \\code{initial_centring = "none"}. Two time
points only.}

\\item{unseen_range}{Study build only (beyond_prior step 3, form K1d).
\\code{FALSE}, the default, or \\code{TRUE}: the fit gains \\code{unseen_range},
for each major unseen at the first time point its relative fitness if it
started at the detection bound (3.0 expected cells) and if it arose during the
interval, each from the posterior at the fit's scales and chosen history with
those states pinned (\\code{diagnostics$unseen_range}). It changes no other
element of the fit. Two time points only.}
}'''),
]
