# Helpers of the W1.1 checks 3 and 4 (options set). Sourced after common.R, in
# a process that has loaded lib_bp.

# ---- the arguments of each variant ------------------------------------------

# B7's frame as the task builds it (G0 condition C7): a karyotype present in
# the true population at the first time point gets mean
# log(true frequency x depth at the first time point), sd 0.1; absent
# karyotypes are not listed. The depth is the number of cells sampled at the
# first time point (all karyotypes).
bp_override_frame <- function(dataset) {
  frequency <- dataset$truth$frequency_t0
  frequency <- frequency[frequency > 0]
  data.frame(karyotype = names(frequency), mean = log(unname(frequency) * sum(dataset$counts[, 1L])), sd = 0.1,
             stringsAsFactors = FALSE)
}

# C1's list: the data set's drivers (a control keeps c1-c3 for bookkeeping;
# its first one is used).
bp_driver_step <- function(dataset) {
  driver <- dataset$driver
  use <- if (identical(dataset$role, "driver")) seq_along(driver$chr) else 1L
  list(chromosome = driver$chr[use], reference = driver$ref[use], direction = driver$dir[use])
}

# The driver chromosomes of "driver known" (the control: its first bookkeeping
# driver, for the check only).
bp_driver_chromosomes <- function(dataset) {
  driver <- dataset$driver
  sort(as.integer(if (identical(dataset$role, "driver")) driver$chr else driver$chr[[1L]]))
}

# The true cell-weighted mean rate of the majors (D1, for combination X3;
# W1.2 owns the definition used in the tasks): the mean of the truth rate over
# the majors of the default fit, weighted by their cells at both time points.
bp_true_major_rate <- function(dataset, default_fit) {
  major <- default_fit$summary[default_fit$summary$major, ]
  truth <- dataset$nodes$truth_rate[match(major$karyotype, dataset$nodes$karyotype)]
  weight <- major$count_t0 + major$count_t1
  sum(truth * weight) / sum(weight)
}

# `variant`: one of the names below, or several joined by "+", for example
# "A1+B7+C1". A1 is `driver_chromosomes`; D1 a true `birth_rate`; `free`,
# `hint` and `cap1100` set existing arguments of the fit.
bp_variant_arguments <- function(variant, dataset, default_fit = NULL) {
  out <- list()
  for (part in strsplit(variant, "+", fixed = TRUE)[[1L]]) {
    new <- switch(part,
      A1 = list(driver_chromosomes = bp_driver_chromosomes(dataset)),
      B4 = list(initial_centring = "none"),
      free = list(initial_state = "free"),
      hint = list(history = dataset$interval),
      B7 = list(initial_prior_override = bp_override_frame(dataset)),
      B8 = list(history_combine = "average"),
      C1 = list(driver_step = bp_driver_step(dataset)),
      C2 = list(chromosome_effect = "gain_loss"),
      D1 = list(birth_rate = bp_true_major_rate(dataset, default_fit)),
      E2 = list(domain = "two_step"),
      # With E2 only, to keep a check fit near 1,000 states: the cap then
      # leaves the one major with the highest share (the existing rule).
      cap1100 = list(max_states = 1100),
      E3 = list(domain_observed = "residual"),
      F1 = list(major_residual_scale = "separate"),
      stop("unknown variant ", part))
    out[names(new)] <- new
  }
  out
}

# ---- the joint density of a fit's problem at a stored point --------------------

# The template's joint negative log density of the problem that `fit$settings`
# define, at the latent values and log scales in `fit$posterior` (as
# sparse_joint_rebuild() assembles them), with the template's report there.
bp_joint_at <- function(fit) {
  problem <- karst:::sparse_joint_problem(fit$data, fit$settings)
  parameters <- problem$parameters
  stored <- intersect(names(parameters), names(fit$posterior))
  parameters[stored] <- fit$posterior[stored]
  map <- problem$map
  map$log_scale <- factor(rep(NA, length(parameters$log_scale)))
  objective <- TMB::MakeADFun(problem$tmb_data, parameters, map = map, random = problem$random, DLL = "karst",
                              silent = TRUE)
  par <- objective$env$par
  list(value = as.numeric(objective$env$f(par, order = 0)), report = objective$report(par), problem = problem,
       parameters = parameters)
}

# States that the majors feed (the template's `fed`): a state that is not
# major with an edge from a major.
bp_fed <- function(tmb_data) {
  n <- length(tmb_data$y0)
  from <- tmb_data$edge_from + 1L
  to <- tmb_data$edge_to + 1L
  seq_len(n) %in% to[from <= tmb_data$n_major & to > tmb_data$n_major]
}

# ---- the rebuilt fit against the fit ------------------------------------------

# sparse_joint_rebuild() of `fit` against what the fit reports: the largest
# gradient at the stored mode, and the largest differences of the expected
# counts, the sd of the log birth rates, the relative fitness with its model
# sd, and the trend covariance, all recomputed from the rebuilt posterior.
bp_rebuild_check <- function(fit) {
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
    mode_g = bp_max_abs(solver$mode[g_index], summary$log_birth_mean),
    expected = bp_max_abs(solver$expected, expected),
    log_birth_sd = bp_max_abs(sqrt(solver$variance(g_index)), summary$log_birth_sd),
    relative_fitness = bp_max_abs(relative$mean, summary$relative_fitness),
    relative_sd_model = bp_max_abs(relative$sd, summary$relative_sd_model),
    # The same on the variance scale. The sd is a square root of a difference
    # that is exactly 0 for the reference itself (one major): rounding of
    # 1e-17 in the variance is then 3e-9 in the sd, in any fit.
    relative_variance_model = bp_max_abs(relative$sd^2, summary$relative_sd_model^2),
    covariance = bp_max_abs(karst:::sparse_joint_coef_covariance(solver), fit$trend$covariance),
    # The trend the template itself reports at the stored mode, against the
    # design of sparse_joint_fit_design() times the fit's coefficients (what
    # an extract of the fit uses to split a log birth rate).
    trend_report = bp_max_abs(as.numeric(rebuilt$objective$report(rebuilt$objective$env$par)$trend),
                              as.numeric(karst:::sparse_joint_fit_design(fit) %*% fit$trend$coefficients)),
    joint_at_mode = as.numeric(rebuilt$objective$env$f(rebuilt$objective$env$par, order = 0))
  )
}

# The same stored mode in the problem without the options `names`: its largest
# gradient there, or the error message when that problem does not take the
# stored mode (another number of states or coefficients).
bp_gradient_without <- function(fit, names) {
  without <- fit
  without$settings[names] <- NULL
  tryCatch(as.character(signif(karst:::sparse_joint_rebuild(without)$solver$gradient, 4)),
           error = function(e) paste("error:", conditionMessage(e)))
}

# ---- hand-built designs ----------------------------------------------------------

bp_parse <- function(labels) do.call(rbind, lapply(strsplit(labels, ".", fixed = TRUE), as.integer))

# Distance to the nearest of the rows of `major`.
bp_shell <- function(karyotypes, major) {
  apply(karyotypes, 1L, function(k) min(colSums(abs(t(major) - k))))
}

# The default design, C1's and C2's, written from NOTES.md alone.
bp_hand_design <- function(karyotypes, centre, major, shell_power, step = NULL, gain_loss_mode = NULL) {
  n_chr <- ncol(karyotypes)
  dx <- t(t(karyotypes) - centre)
  first <- dx
  second <- dx^2
  if (!is.null(gain_loss_mode)) {
    d <- t(t(karyotypes) - gain_loss_mode)
    first <- pmax(d, 0)
    second <- pmax(-d, 0)
  }
  keep_second <- rep(TRUE, n_chr)
  if (!is.null(step)) {
    for (i in seq_along(step$chromosome)) {
      c <- step$chromosome[[i]]
      first[, c] <- as.numeric(step$direction[[i]] * (karyotypes[, c] - step$reference[[i]]) >= 1)
      keep_second[c] <- FALSE
    }
  }
  unname(cbind(1, first, second[, keep_second, drop = FALSE], bp_shell(karyotypes, major)^shell_power))
}

# Cell-weighted modal copy number of each chromosome (lowest of ties).
bp_hand_mode <- function(karyotypes, cells) {
  vapply(seq_len(ncol(karyotypes)), function(c) {
    values <- sort(unique(karyotypes[, c]))
    totals <- vapply(values, function(v) sum(cells[karyotypes[, c] == v]), numeric(1))
    as.integer(values[totals == max(totals)][[1L]])
  }, integer(1))
}

# Every karyotype within `steps` steps of a row of `major`, with copy numbers
# in [min_cn, max_cn], as labels (written without karst's own functions).
bp_hand_neighbourhood <- function(major, steps, min_cn, max_cn) {
  n_chr <- ncol(major)
  moves <- list(rep(0L, n_chr))
  for (c in seq_len(n_chr)) for (d in c(-1L, 1L)) {
    move <- rep(0L, n_chr); move[c] <- d
    moves[[length(moves) + 1L]] <- move
  }
  if (steps >= 2L) {
    one <- moves[-1L]
    for (a in one) for (b in one) moves[[length(moves) + 1L]] <- a + b
  }
  moves <- unique(moves)
  out <- character(0)
  for (m in seq_len(nrow(major))) {
    for (move in moves) {
      k <- major[m, ] + move
      if (all(k >= min_cn & k <= max_cn)) out <- c(out, paste(k, collapse = "."))
    }
  }
  unique(out)
}
