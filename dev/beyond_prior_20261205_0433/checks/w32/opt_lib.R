# Helpers of the W3.2 checks 3 to 5 (step-3 options set). Sourced after common.R, in a process that
# has loaded lib_s3. Written from patches/step3/NOTES.md and the design notes, not from the patch code.

# ---- the arguments of each variant ------------------------------------------------------------

# The data set's drivers (a control: its first bookkeeping driver, for the check only).
s3_driver_chromosomes <- function(dataset) {
  driver <- dataset$driver
  sort(as.integer(if (identical(dataset$role, "driver")) driver$chr else driver$chr[[1L]]))
}

# `variant`: one of the names below, or several joined by "+".
#   K0a   coefficient_prior = "student" (coefficient_df 5, its default)
#   K0b   coefficient_scales = "chromosome", with the task's nlminb limits (NOTE_P0 4.1)
#   K0bd  the same with the default limits (as W3.1's probe ran it)
#   K0c   driver_screen = list(threshold = Inf, keep_path = TRUE) (the development tasks)
#   K0cT2 driver_screen = list(threshold = 2) (the screen without the path)
#   A0s   scale_search = "two_starts";  A0s2  scale_search = "second_start"
#   K1a   initial_pool = "majors";  K1aw  initial_pool = "later";  K1d  unseen_range = TRUE
#   A1    driver_chromosomes = the drivers;  B7, B7b  initial_prior_override = the step-1 frame
s3_variant_arguments <- function(variant, dataset) {
  out <- list()
  for (part in strsplit(variant, "+", fixed = TRUE)[[1L]]) {
    new <- switch(part,
      K0a = list(coefficient_prior = "student"),
      K0b = list(coefficient_scales = "chromosome", control = list(eval.max = 1000, iter.max = 500)),
      K0bd = list(coefficient_scales = "chromosome"),
      K0c = list(driver_screen = list(threshold = Inf, keep_path = TRUE)),
      K0cT2 = list(driver_screen = list(threshold = 2)),
      A0s = list(scale_search = "two_starts"),
      A0s2 = list(scale_search = "second_start"),
      K1a = list(initial_pool = "majors"),
      K1aw = list(initial_pool = "later"),
      K1d = list(unseen_range = TRUE),
      A1 = list(driver_chromosomes = s3_driver_chromosomes(dataset)),
      B7 = list(initial_prior_override = s3_oracle(dataset$dataset_id, "b7")),
      B7b = list(initial_prior_override = s3_oracle(dataset$dataset_id, "b7b")),
      stop("unknown variant ", part))
    out[names(new)] <- new
  }
  out
}

# ---- the joint density of a fit's problem at a stored point ----------------------------------

# The template's joint negative log density of the problem that `settings` (default: the fit's)
# define, at the latent values and log scales in `posterior` (default: the fit's), with the
# template's report there.
s3_joint_at <- function(fit, settings = fit$settings, posterior = fit$posterior) {
  problem <- karst:::sparse_joint_problem(fit$data, settings)
  parameters <- problem$parameters
  stored <- intersect(names(parameters), names(posterior))
  parameters[stored] <- posterior[stored]
  map <- problem$map
  map$log_scale <- factor(rep(NA, length(parameters$log_scale)))
  objective <- TMB::MakeADFun(problem$tmb_data, parameters, map = map, random = problem$random, DLL = "karst",
                              silent = TRUE)
  par <- objective$env$par
  list(value = as.numeric(objective$env$f(par, order = 0)), report = objective$report(par), problem = problem,
       parameters = parameters, objective = objective, par = par)
}

# States that the majors feed, from the edges (the template's `fed`).
s3_fed <- function(tmb_data) {
  n <- length(tmb_data$y0)
  from <- tmb_data$edge_from + 1L
  to <- tmb_data$edge_to + 1L
  seq_len(n) %in% to[from <= tmb_data$n_major & to > tmb_data$n_major]
}

# ---- the rebuilt fit against the fit ------------------------------------------------------------

# sparse_joint_rebuild() of `fit` against what the fit reports (as W1.1's bp_rebuild_check()).
s3_rebuild_check <- function(fit) {
  rebuilt <- karst:::sparse_joint_rebuild(fit)
  solver <- rebuilt$solver
  summary <- fit$summary
  g_index <- which(solver$names == "g")
  expected <- as.matrix(summary[grep("^expected_", names(summary))])
  relative <- karst:::sparse_joint_relative(solver, g_index, summary$fitness_mean, summary$log_birth_sd,
                                            ifelse(summary$major, rebuilt$problem$total, 0))
  list(
    states_equal = identical(rebuilt$problem$domain$labels, summary$karyotype),
    gradient = solver$gradient,
    mode_g = s3_max_abs(solver$mode[g_index], summary$log_birth_mean),
    expected = s3_max_abs(solver$expected, expected),
    log_birth_sd = s3_max_abs(sqrt(solver$variance(g_index)), summary$log_birth_sd),
    relative_fitness = s3_max_abs(relative$mean, summary$relative_fitness),
    relative_sd_model = s3_max_abs(relative$sd, summary$relative_sd_model),
    relative_variance_model = s3_max_abs(relative$sd^2, summary$relative_sd_model^2),
    covariance = s3_max_abs(karst:::sparse_joint_coef_covariance(solver), fit$trend$covariance),
    joint_at_mode = as.numeric(rebuilt$objective$env$f(rebuilt$objective$env$par, order = 0))
  )
}
s3_rebuild_pass <- function(r) {
  isTRUE(r$states_equal) && isTRUE(r$gradient <= 1e-5) &&
    all(c(r$mode_g, r$expected, r$log_birth_sd, r$relative_fitness, r$covariance) <= 1e-8, na.rm = FALSE) &&
    isTRUE(r$relative_variance_model <= 1e-12)
}

# A fit stored without its data (K0c's path, A0s's starts) with the data put back where a fit holds it, as
# the first element (the order of a list's elements counts for identical()).
s3_attach_data <- function(f, data) {
  f$data <- NULL
  structure(c(list(data = data), unclass(f)), class = class(f))
}

# A fit with its study extras taken out: what the fit would be without the output-only parts.
s3_strip <- function(fit, settings = character(0), diagnostics = character(0), elements = character(0)) {
  fit$settings[settings] <- NULL
  fit$diagnostics[diagnostics] <- NULL
  fit[elements] <- NULL
  fit$diagnostics$seconds <- NULL
  fit
}

# ---- K0a: the expected information by hand --------------------------------------------------------

# The expected information of a K0a fit at its stored mode, built here from the note (NOTE_P0 3.1):
# counts replaced by their fitted expectations, balance residuals set to zero, the Student-t term of
# each coefficient of groups 1 and 2 replaced by N(0, s^2 / w), w = (nu + 1) / (nu + c^2 / s^2). Returns
# the coefficient covariance from it, the weights, and the coefficient diagonal of the observed and the
# expected Hessian at the mode (for the curvature check).
s3_k0a_information <- function(fit) {
  at <- s3_joint_at(fit)
  td <- at$problem$tmb_data
  par <- at$par
  report <- at$report
  nu <- fit$settings$coefficient_df
  group <- td$coef_group
  on <- group %in% c(1L, 2L)
  s <- exp(fit$posterior$log_scale)[pmax(group, 1L)]
  c_hat <- fit$posterior$coef
  w <- rep(1, length(group))
  w[on] <- (nu + 1) / (nu + (c_hat[on] / s[on])^2)
  expected <- td
  expected$y0 <- exp(fit$posterior$zeta)
  expected$y1 <- exp(as.numeric(report$log_intensity1))
  expected$balance_offset <- as.numeric(report$balance_residual)
  expected$coef_information <- 1L
  expected$coef_weight <- w
  map <- at$problem$map
  map$log_scale <- factor(rep(NA, length(at$parameters$log_scale)))
  info <- TMB::MakeADFun(expected, at$parameters, map = map, random = at$problem$random, DLL = "karst",
                         silent = TRUE)$env$spHess(par, random = TRUE)
  observed <- at$objective$env$spHess(par, random = TRUE)
  latent <- names(par)[at$objective$env$random]
  coef_index <- which(latent == "coef")
  covariance <- as.matrix(Matrix::solve(info, Matrix::sparseMatrix(i = coef_index, j = seq_along(coef_index), x = 1,
                                                                   dims = c(nrow(info), length(coef_index)))))[coef_index, ]
  list(weight = w, on = on, s = s, c_hat = c_hat, covariance = covariance,
       info_diag = Matrix::diag(info)[coef_index], observed_diag = Matrix::diag(observed)[coef_index])
}
