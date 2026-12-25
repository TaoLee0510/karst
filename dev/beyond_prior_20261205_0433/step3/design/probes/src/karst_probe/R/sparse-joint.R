# Sparse joint count model: domain, design, fit and prediction.
#
# The model is anchored on the well-sampled ("major") karyotypes. Its domain
# is the majors and every one-step neighbour of a major, observed or not, so
# that a neighbour seen in one cell is judged against all its unseen siblings.
# Fitness further away is predicted from the fitted trend.

one_step_neighbours <- function(karyotypes, min_cn, max_cn) {
  karyotypes <- as.matrix(karyotypes)
  n_chr <- ncol(karyotypes)
  out <- vector("list", 2L * n_chr)
  for (chr in seq_len(n_chr)) {
    for (direction in c(-1L, 1L)) {
      moved <- karyotypes
      moved[, chr] <- moved[, chr] + direction
      keep <- moved[, chr] >= min_cn & moved[, chr] <= max_cn
      out[[2L * (chr - 1L) + (direction + 3L) %/% 2L]] <- moved[keep, , drop = FALSE]
    }
  }
  out <- do.call(rbind, out)
  storage.mode(out) <- "integer"
  out[!duplicated(format_karyotypes(out)), , drop = FALSE]
}

# bp-E2: the labels of the domain of the majors `major_labels`: the majors
# first, then their one-step neighbours as before; with `steps` 2 (the option
# `domain = "two_step"`) then the one-step neighbours of all of these that are
# not yet in it, which are the karyotypes two steps from the nearest major.
# bp-E3: `observed` (NULL, or the labels of the observed karyotypes with the
# option `domain_observed = "residual"`): those not yet in the domain are
# added at its end, in their order.
sparse_joint_domain_labels <- function(major_labels, min_cn, max_cn, steps = 1L, observed = NULL) {
  labels <- union(major_labels, format_karyotypes(one_step_neighbours(parse_karyotypes(major_labels), min_cn, max_cn)))
  if (steps >= 2L) {
    labels <- union(labels, format_karyotypes(one_step_neighbours(parse_karyotypes(labels), min_cn, max_cn)))
  }
  if (!is.null(observed)) labels <- union(labels, observed)
  labels
}

# Major karyotypes anchor the domain: at least `major_frequency` of the cells at any
# time point and at least `major_count` cells over all time points. The share adapts the rule to depth:
# one cell in 3000 may be a member of the mutational cloud around a clone.
# The count is needed as well. A major's neighbours enter the likelihood
# whether observed or not, and an unobserved neighbour is evidence only if a
# cell falling on it would have left it a neighbour. Were a single cell enough
# to make a karyotype major, all cells at a time point with few cells would sit on majors
# by construction and every unobserved neighbour would look strongly unfit.
# Without any such karyotype the most abundant ones are used. If the domain
# would exceed `max_states`, the share is raised to the lowest value that fits.
# bp-E2: the size compared with `max_states` is that of the domain that would
# be fitted (sparse_joint_domain_labels(): with `steps` 2 the two-step domain).
# bp-E3: with `observed_inside` that domain includes every observed karyotype
# (the rows of `counts`).
sparse_joint_major <- function(counts, major_frequency, major_count = 3, max_states = Inf,
                               min_cn = 1L, max_cn = 8L, steps = 1L, observed_inside = FALSE) {
  share <- do.call(pmax, lapply(seq_len(ncol(counts)), function(k) counts[, k] / sum(counts[, k])))
  total <- rowSums(counts)
  labels <- rownames(counts)
  eligible <- share >= major_frequency & total >= major_count
  if (!any(eligible)) eligible <- total == max(total)
  tiers <- sort(unique(share[eligible]))
  domain_size <- function(threshold) {
    major <- labels[eligible & share >= threshold]
    length(sparse_joint_domain_labels(major, min_cn, max_cn, steps, if (observed_inside) labels))
  }
  tier <- 1L
  while (tier < length(tiers) && domain_size(tiers[tier]) > max_states) tier <- tier + 1L
  labels[eligible & share >= tiers[tier]]
}

# Lattice distance from each karyotype to the nearest major karyotype.
sparse_joint_major_distance <- function(karyotypes, major) {
  out <- rep(Inf, nrow(karyotypes))
  for (m in seq_len(nrow(major))) {
    out <- pmin(out, rowSums(abs(sweep(karyotypes, 2L, major[m, ], "-"))))
  }
  out
}

# Domain: the major karyotypes, listed first, and every one-step neighbour of
# one. Observed karyotypes outside it are left out with their cells. `y` has
# one column per timepoint; `y0` and `y1` are its first two.
#
# bp-E2: with `steps` 2 the domain also holds the karyotypes two steps from
# the nearest major, listed after the one-step neighbours. Only the
# two-time-point fit passes it; every other caller gets the domain as before.
#
# bp-E3: with `observed_inside` the observed karyotypes outside that domain
# are not left out: they are states of the domain, listed last, with their
# counts, and `dropped` is empty. The same callers.
sparse_joint_domain <- function(counts, major_frequency, major_count, max_states, min_cn, max_cn,
                                major_columns = NULL, steps = 1L, observed_inside = FALSE) {
  observed <- rownames(counts)
  # `major_columns`: the time points the majors are chosen from (all by default).
  from <- if (is.null(major_columns)) counts else counts[, major_columns, drop = FALSE]
  major_labels <- sparse_joint_major(from, major_frequency, major_count, max_states, min_cn, max_cn, steps,
                                     observed_inside)
  major <- parse_karyotypes(major_labels)
  labels <- sparse_joint_domain_labels(major_labels, min_cn, max_cn, steps, if (observed_inside) observed)
  in_data <- match(labels, observed)
  y <- matrix(0, length(labels), ncol(counts))
  y[!is.na(in_data), ] <- counts[in_data[!is.na(in_data)], , drop = FALSE]
  outside <- !observed %in% labels
  list(labels = labels, karyotypes = parse_karyotypes(labels), major = major,
       n_major = length(major_labels), y = y, y0 = y[, 1L], y1 = y[, 2L],
       dropped = observed[outside], dropped_cells = sum(counts[outside, ]))
}

# How much of each time point the domain holds: its cells and those
# inside the domain, its karyotypes, those that meet the share and count of a
# major at that time point (`major_candidates`) and the majors seen in it, the
# karyotypes it shares with another timepoint (with two timepoints, those both
# share), and the median distance from its cells outside the domain to the
# nearest major.
sparse_joint_domain_coverage <- function(counts, domain, major_frequency, major_count) {
  labels <- rownames(counts)
  inside <- labels %in% domain$labels
  majors <- labels %in% domain$labels[seq_len(domain$n_major)]
  total <- rowSums(counts)
  distance <- rep(NA_real_, length(labels))
  if (any(!inside)) distance[!inside] <- sparse_joint_major_distance(parse_karyotypes(labels[!inside]), domain$major)
  seen <- counts > 0
  rows <- lapply(seq_len(ncol(counts)), function(t) {
    cells <- counts[, t]
    out <- !inside & cells > 0
    data.frame(
      timepoint = colnames(counts)[[t]], cells = sum(cells), cells_in_domain = sum(cells[inside]),
      fraction = sum(cells[inside]) / sum(cells), karyotypes = sum(cells > 0),
      major_candidates = sum(cells / sum(cells) >= major_frequency & total >= major_count),
      majors = sum(majors & cells > 0), shared = sum(seen[, t] & rowSums(seen[, -t, drop = FALSE]) > 0),
      median_distance_outside = if (any(out)) stats::median(rep(distance[out], cells[out])) else NA_real_,
      stringsAsFactors = FALSE
    )
  })
  do.call(rbind, rows)
}

# Error for a dataset with a timepoint that has no cell inside its domain. The
# first sentence of the message is fixed, since callers match it; the rest
# says why. `coverage` is attached to the condition; with `by_sample` it has
# a `sample` column naming the unit: a dataset of a cohort, or a pair of time
# points (`unit`).
sparse_joint_coverage_error <- function(coverage, first, by_sample = FALSE, unit = "Dataset") {
  plural <- function(n, word) sprintf("%d %s%s", as.integer(n), word, if (n == 1) "" else "s")
  empty <- coverage[coverage$cells_in_domain <= 0, , drop = FALSE]
  reasons <- vapply(seq_len(nrow(empty)), function(i) {
    row <- empty[i, ]
    same <- if (by_sample) coverage$sample == row$sample else rep(TRUE, nrow(coverage))
    other <- coverage[same & coverage$timepoint != row$timepoint, , drop = FALSE]
    where <- if (by_sample) sprintf("%s %s, timepoint %s", unit, row$sample, row$timepoint) else
      sprintf("Timepoint %s", row$timepoint)
    if (nrow(other) == 1L) {
      shared <- if (row$shared == 0) "the time points share no karyotype" else
        sprintf("the time points share %s", plural(row$shared, "karyotype"))
      majors <- other$majors[[1L]]
      source <- if (majors == 1) sprintf("the only major comes from %s", other$timepoint[[1L]]) else
        sprintf("all %d majors come from %s", as.integer(majors), other$timepoint[[1L]])
    } else {
      shared <- if (row$shared == 0) "it shares no karyotype with another timepoint" else
        sprintf("it shares %s with other timepoints", plural(row$shared, "karyotype"))
      source <- sprintf("the majors come from %s", paste(other$timepoint[other$majors > 0], collapse = ", "))
    }
    sprintf("%s: none of its %s lies within one step of a major karyotype; %s, %s, and the median distance to the nearest major is %s.",
            where, plural(row$cells, "cell"), source, shared, format(row$median_distance_outside))
  }, character(1))
  message <- paste(c(first, reasons, "The time points may be too far apart, or one of them may be noisy."), collapse = " ")
  stop(errorCondition(message, class = "karst_domain_coverage_error", coverage = coverage, call = NULL))
}

# Coverage of a dataset's domain; an error if a timepoint in `required` (all by
# default) has no cell in it.
# bp-E2, bp-E3: `steps` and `observed_inside` as in sparse_joint_domain().
sparse_joint_check_coverage <- function(counts, major_frequency, major_count, max_states, min_cn, max_cn,
                                        major_columns = NULL, required = NULL, steps = 1L, observed_inside = FALSE) {
  domain <- sparse_joint_domain(counts, major_frequency, major_count, max_states, min_cn, max_cn, major_columns,
                                steps = steps, observed_inside = observed_inside)
  coverage <- sparse_joint_domain_coverage(counts, domain, major_frequency, major_count)
  if (is.null(required)) required <- seq_len(nrow(coverage))
  if (any(coverage$cells_in_domain[required] <= 0)) {
    sparse_joint_coverage_error(coverage, "A timepoint has no cell inside the model domain.")
  }
  coverage
}

# "t0 812 of 1000 (81%), t1 640 of 1000 (64%)", optionally prefixed by dataset.
sparse_joint_format_coverage <- function(coverage) {
  label <- if (!is.null(coverage$sample)) paste(coverage$sample, coverage$timepoint) else
    if (!is.null(coverage$pair)) paste0("pair ", coverage$pair, ": ", coverage$timepoint) else coverage$timepoint
  paste(sprintf("%s %d of %d (%.0f%%)", label, as.integer(coverage$cells_in_domain), as.integer(coverage$cells),
                100 * coverage$fraction), collapse = ", ")
}

# Trend design: intercept, chromosome dosage and curvature around the
# population's mean karyotype, and a shell term. The shell term is the
# distance to the nearest major karyotype raised to `shell_power`. It is
# measured to majors only: whether a neighbour was observed must not enter its
# own covariates, because its count is what the likelihood explains.
#
# driver_known: `driver_chromosomes` (NULL, or distinct 1-based chromosome
# indices) moves the dosage column and the curvature column of each of these
# chromosomes from their groups (1 and 2) to group 3, the "interaction" group,
# which holds no other column. The design matrix itself does not change. Only
# the two-time-point problem passes it (sparse_joint_problem()); every other
# caller leaves it NULL and gets the groups as before.
#
# bp-C1: `driver_step` (NULL, or the checked list of
# sparse_joint_validate_driver_step()) replaces, for each of its chromosomes c
# with reference copy number r and direction d, the dosage column of c by the
# step column u(k) = 1 if d (k_c - r) >= 1, else 0, and removes the curvature
# column of c. The step column keeps the place and the group of the dosage
# column: group 1, or group 3 when c is also in `driver_chromosomes`. The
# design then has one column fewer per such chromosome; the other columns keep
# their order. The fit and predict() pass it; every other caller leaves it
# NULL and gets the design as before.
#
# bp-C2: with `chromosome_effect` "gain_loss" (NULL otherwise) the dosage
# column of every chromosome c is replaced by the gain column max(0, k_c - m_c)
# and its curvature column by the loss column max(0, m_c - k_c), `mode` (m)
# being the modal copy number of each chromosome (sparse_joint_modal_copy()).
# Places and groups stay: the gain columns are in group 1 with the scale named
# "dosage", the loss columns in group 2 with the scale named "curvature", and
# both columns of a chromosome in `driver_chromosomes` in group 3. The fit and
# predict() pass it; every other caller gets the design as before.
sparse_joint_design <- function(karyotypes, centre, major, shell_power, driver_chromosomes = NULL,
                                driver_step = NULL, chromosome_effect = NULL, mode = NULL) {
  dx <- sweep(karyotypes, 2L, centre, "-")
  design <- cbind(1, dx, dx^2, sparse_joint_major_distance(karyotypes, major)^shell_power)
  group <- c(0L, rep(1L, ncol(dx)), rep(2L, ncol(dx)), 4L)
  # driver_known: columns are 1 the intercept, 1 + c the dosage of chromosome
  # c, 1 + n_chr + c its curvature, 2 n_chr + 2 the shell term.
  if (!is.null(driver_chromosomes)) {
    n_chr <- ncol(dx)
    if (!is.integer(driver_chromosomes) || !length(driver_chromosomes) || anyNA(driver_chromosomes) ||
        any(driver_chromosomes < 1L | driver_chromosomes > n_chr) || anyDuplicated(driver_chromosomes)) {
      stop("Internal error: `driver_chromosomes` must be distinct chromosome indices of the design.", call. = FALSE)
    }
    group[c(1L + driver_chromosomes, 1L + n_chr + driver_chromosomes)] <- 3L
  }
  # bp-C2
  if (identical(chromosome_effect, "gain_loss")) {
    n_chr <- ncol(dx)
    if (length(mode) != n_chr || anyNA(mode)) {
      stop("Internal error: `mode` must give the modal copy number of each chromosome.", call. = FALSE)
    }
    from_mode <- sweep(karyotypes, 2L, mode, "-")
    design[, 1L + seq_len(n_chr)] <- pmax(from_mode, 0)
    design[, 1L + n_chr + seq_len(n_chr)] <- pmax(-from_mode, 0)
  }
  # bp-C1: after the groups are set, so that the step column has the group
  # of the dosage column it replaces.
  if (!is.null(driver_step)) {
    n_chr <- ncol(dx)
    for (i in seq_along(driver_step$chromosome)) {
      chr <- driver_step$chromosome[[i]]
      design[, 1L + chr] <- as.numeric(driver_step$direction[[i]] *
                                         (karyotypes[, chr] - driver_step$reference[[i]]) >= 1)
    }
    curvature <- 1L + n_chr + driver_step$chromosome
    design <- design[, -curvature, drop = FALSE]
    group <- group[-curvature]
  }
  list(design = unname(design), group = group)
}

# bp-C1: `driver_step` checked and in a fixed form: a list of three integer
# vectors of one length, `chromosome` (distinct, 1 to `n_chr`), `reference`
# (the reference copy number of each) and `direction` (1 or -1: the favoured
# side), ordered by chromosome. A checked list passes unchanged.
sparse_joint_validate_driver_step <- function(step, n_chr) {
  whole <- function(x) is.numeric(x) && length(x) > 0L && !anyNA(x) && all(is.finite(x)) && all(x == round(x))
  parts <- c("chromosome", "reference", "direction")
  if (!is.list(step) || !setequal(names(step), parts) || !all(vapply(step[parts], whole, logical(1))) ||
      length(unique(lengths(step[parts]))) != 1L) {
    stop("`driver_step` must be NULL or a list of `chromosome`, `reference` and `direction`: ",
         "whole numbers, one of each per driver.", call. = FALSE)
  }
  if (any(step$chromosome < 1 | step$chromosome > n_chr) || anyDuplicated(step$chromosome)) {
    stop(sprintf("`driver_step$chromosome` must be distinct whole numbers between 1 and %d (the chromosomes).", n_chr),
         call. = FALSE)
  }
  if (any(!step$direction %in% c(-1, 1)) || any(step$reference < 0)) {
    stop("`driver_step$direction` must be 1 or -1 and `driver_step$reference` a copy number.", call. = FALSE)
  }
  order <- order(step$chromosome)
  list(chromosome = as.integer(step$chromosome)[order], reference = as.integer(step$reference)[order],
       direction = as.integer(step$direction)[order])
}

# bp-C2: the modal copy number of each chromosome: the copy number with the
# largest sum of `weight` (the cells of each row of `karyotypes`); the lowest
# one if several tie.
sparse_joint_modal_copy <- function(karyotypes, weight) {
  vapply(seq_len(ncol(karyotypes)), function(chr) {
    cells <- tapply(weight, karyotypes[, chr], sum)
    as.integer(names(cells)[[which.max(cells)]])
  }, integer(1))
}

# bp-C1, bp-C2: the trend design of a fit for `karyotypes` (an integer matrix;
# by default the fit's own states), built as predict() builds it away from the
# domain: with the fit's centre, majors and shell power, its `driver_step`, its
# `chromosome_effect` and the modal copy numbers it stored. For code that
# needs the trend of a fit whatever its design, such as the study's extract:
# the trend of a state is this design times `fit$trend$coefficients`. No part
# of a fit or of predict() calls it.
sparse_joint_fit_design <- function(fit, karyotypes = parse_karyotypes(fit$summary$karyotype)) {
  trend <- fit$trend
  sparse_joint_design(karyotypes, trend$centre, trend$major, trend$shell_power,
                      driver_step = fit$settings$driver_step, chromosome_effect = fit$settings$chromosome_effect,
                      mode = trend$mode)$design
}

# bp-C1, bp-C2: what each column of the trend design is, in the design's
# order, for a fit whose design differs from the default (kept in the fit as
# `trend$columns`): `name`, `term` (intercept, dosage, curvature, step, gain,
# loss, shell), `chromosome` and `group` (the coefficient group of the
# template).
sparse_joint_design_columns <- function(n_chr, group, driver_step = NULL, chromosome_effect = NULL) {
  gain_loss <- identical(chromosome_effect, "gain_loss")
  term <- c("intercept", rep(if (gain_loss) "gain" else "dosage", n_chr),
            rep(if (gain_loss) "loss" else "curvature", n_chr), "shell")
  chromosome <- c(NA_integer_, seq_len(n_chr), seq_len(n_chr), NA_integer_)
  if (!is.null(driver_step)) {
    term[1L + driver_step$chromosome] <- "step"
    curvature <- 1L + n_chr + driver_step$chromosome
    term <- term[-curvature]
    chromosome <- chromosome[-curvature]
  }
  if (length(term) != length(group)) stop("Internal error: the design's columns and groups do not match.", call. = FALSE)
  data.frame(name = ifelse(is.na(chromosome), term, paste0(term, "_chr", chromosome)), term = term,
             chromosome = chromosome, group = group, stringsAsFactors = FALSE)
}

# driver_known: whether `dots`, the list(...) of a caller that passes its
# further arguments on to fit_sparse_joint(), holds a value other than NULL
# under a name that R would match to `driver_chromosomes` (exactly or
# partially). Such callers (fit_sparse_joint_rates(), alfak_compat()) refuse it.
sparse_joint_driver_given <- function(dots) {
  given <- names(dots)
  if (is.null(given)) return(FALSE)
  any(nzchar(given) & startsWith("driver_chromosomes", given) & !vapply(dots, is.null, logical(1)))
}

# beyond_prior: the options of the study build of
# dev/beyond_prior_20261205_0433 (one patch per option in its patches/ folder;
# their marks are `beyond_prior:` and `bp-<variant>:`). Each is an argument of
# fit_sparse_joint() whose default reproduces the fit without it. A value
# other than the default is stored under the argument's name in the fit's
# settings, and only then, so that other fits stay as they were;
# sparse_joint_problem(), sparse_joint_rebuild() and predict() read it there.
# Each patch adds its argument to this vector.
sparse_joint_bp_arguments <- c("initial_centring", "initial_prior_override", "history_combine", "driver_step",
                               "chromosome_effect", "domain", "domain_observed", "major_residual_scale")

# beyond_prior: the study's options stored in `settings`: those not at their
# default.
sparse_joint_bp_set <- function(settings) intersect(sparse_joint_bp_arguments, names(settings))

# beyond_prior: the names in `dots`, the list(...) of a caller that passes its
# further arguments on to fit_sparse_joint(), that R would match to one of the
# study's options: the option's name, or the start of one when the name is not
# itself an argument of fit_sparse_joint() (R matches exact names first). A
# value of NULL does not count. Such callers (fit_sparse_joint_rates(),
# alfak_compat()) refuse them.
sparse_joint_bp_given <- function(dots) {
  given <- names(dots)
  if (is.null(given) || !length(sparse_joint_bp_arguments)) return(character(0))
  formal <- names(formals(fit_sparse_joint))
  hit <- vapply(seq_along(dots), function(i) {
    name <- given[[i]]
    if (!nzchar(name) || is.null(dots[[i]])) return(FALSE)
    if (name %in% formal) return(name %in% sparse_joint_bp_arguments)
    any(startsWith(sparse_joint_bp_arguments, name))
  }, logical(1))
  given[hit]
}

# beyond_prior: "`a`, `b`" for messages.
sparse_joint_bp_quote <- function(names) paste0("`", names, "`", collapse = ", ")

# Prior on the log expected count at the first timepoint. Seen then: the
# count itself, essentially free. Seen only later: its frequency at the
# earliest timepoint it was seen, scaled to the depth at the first time point. Never
# seen: rare, on the frequency scale given by `initial_frequency`.
sparse_joint_initial_prior <- function(y0, y1, initial_frequency) {
  sparse_joint_initial_prior_matrix(cbind(y0, y1), initial_frequency)
}

# bp-B4: `centring` "later" is the prior as described. With "none" a karyotype
# seen only later gets the prior of one seen at no time point: the later time
# points are not looked at, so its mean is log(depth[1]) + initial_frequency[1]
# and its sd initial_frequency[2] (which it had already). A karyotype seen at
# the first time point is not affected. Only the two-time-point problem passes
# `centring` (sparse_joint_problem()); every other caller gets "later".
sparse_joint_initial_prior_matrix <- function(y, initial_frequency, depth = colSums(y), centring = "later") {
  y0 <- y[, 1L]
  seen_first <- y0 > 0
  mean <- rep(log(depth[[1L]]) + initial_frequency[[1L]], length(y0))
  # Latest timepoint first, so that the earliest one seen is written last.
  # bp-B4: no later time point with `centring = "none"`.
  later <- if (identical(centring, "none")) integer(0) else rev(seq_len(ncol(y))[-1L])
  for (k in later) {
    yk <- y[, k]
    mean <- ifelse(yk > 0, log(pmax(yk, 1) * depth[[1L]] / depth[[k]]), mean)
  }
  list(
    mean = ifelse(seen_first, log(pmax(y0, 1)), mean),
    sd = ifelse(seen_first, 10, initial_frequency[[2L]])
  )
}

# bp-B7: `initial_prior_override` checked and in a fixed form: a data frame
# with `karyotype` (labels as the fit writes them, each once), `mean` and `sd`
# (finite numbers, sd positive), at least one row. Other columns are dropped.
# A checked frame passes unchanged.
sparse_joint_validate_prior_override <- function(override) {
  if (!is.data.frame(override) || !all(c("karyotype", "mean", "sd") %in% names(override)) || !nrow(override)) {
    stop("`initial_prior_override` must be NULL or a data frame with columns `karyotype`, `mean` and `sd` ",
         "and at least one row.", call. = FALSE)
  }
  karyotype <- canonical_karyotype_labels(override$karyotype)
  if (anyDuplicated(karyotype)) {
    stop(sprintf("`initial_prior_override` lists karyotype %s more than once.",
                 karyotype[duplicated(karyotype)][[1L]]), call. = FALSE)
  }
  if (!is.numeric(override$mean) || !is.numeric(override$sd) || any(!is.finite(override$mean)) ||
      any(!is.finite(override$sd)) || any(override$sd <= 0)) {
    stop("`initial_prior_override` needs finite `mean` and finite, positive `sd`.", call. = FALSE)
  }
  data.frame(karyotype = karyotype, mean = as.numeric(override$mean), sd = as.numeric(override$sd),
             stringsAsFactors = FALSE)
}

# Scale parameters: sparse_joint_optimise_scales() in sparse-joint-convergence.R.

# Finds the posterior mode of the latent variables at the scales `par_fixed`
# (left in `objective$env$last.par`). When TMB's inner Newton search fails,
# the objective is not finite and `last.par` holds the last point tried, not a
# mode. TMB starts that search from its best mode so far: in a fit, a mode
# found during the scale optimisation, which can lie far from the mode at
# these scales (at other scales, or from a degenerate Laplace approximation);
# in a rebuild, the fit's stored mode. The search is then made once more from
# `start`, the initial latent values of the problem in TMB's order (by
# default the objective's own, which are those in a fit;
# sparse_joint_latent_vector() for a rebuild), as the convergence check does
# (sparse_joint_check_scales()), and TMB's own start restored afterwards. A
# search that fails from both is an error (class karst_inner_failure), not a
# result. Returns the objective, with attribute `restart` TRUE when it was
# found by the second search.
sparse_joint_inner_mode <- function(objective, par_fixed, start = NULL) {
  finite <- function(value) length(value) == 1L && is.finite(value)
  value <- objective$fn(par_fixed)
  if (finite(value)) return(invisible(value))
  env <- objective$env
  if (is.null(start)) start <- env$par[env$random]
  if (length(start) != length(env$random)) {
    stop("Internal error: the initial latent values do not match the objective's latent variables.",
         call. = FALSE)
  }
  tmb_start <- get("random.start", envir = env)
  on.exit(assign("random.start", tmb_start, envir = env), add = TRUE)
  sparse_joint_fix_inner_start(env, start)
  value <- objective$fn(par_fixed)
  if (!finite(value)) {
    stop(errorCondition(paste0("The inner optimisation (the posterior mode at the fitted scales) failed, ",
                               "from TMB's best mode so far and from the initial latent values."),
                        class = "karst_inner_failure", call = NULL))
  }
  invisible(structure(value, restart = TRUE))
}

# The latent variables of `parameters` (a list) as TMB orders them in the
# parameter vector of an objective with `map`: `latent`, the names of its
# latent variables in the objective's order
# (unique(names(objective$env$par)[objective$env$random])), and for a mapped
# parameter one value per level, the mean of its entries (TMB's updateMap()),
# entries mapped to NA left out.
sparse_joint_latent_vector <- function(parameters, map, latent) {
  unlist(lapply(latent, function(name) {
    value <- as.numeric(parameters[[name]])
    if (is.null(map[[name]])) value else as.numeric(tapply(value, map[[name]], mean))
  }), use.names = FALSE)
}

# Posterior covariance of the latent variables given the scales, as a solver.
#
# The covariance is the inverse of the expected information at the mode: the
# Hessian of the same objective with the counts replaced by their fitted
# expectations, and the residuals of the balance prior set to zero. The observed Hessian is not used. The intensities are not
# log-linear in the birth rates, so where the fit to the counts is poor the
# observed Hessian has directions of negative curvature, and its inverse then
# gives standard deviations far wider than the prior or none at all. The
# expected information is positive definite by construction.
#
# Returns the mode, a solver for right-hand sides, the variances of selected
# latent variables, draws of all latent variables about the mode, the names of
# the latent variables, the fitted expected counts, `value`: the objective at
# the mode, `restart`: that objective when the mode was found only from
# `start` (see sparse_joint_inner_mode()), NULL otherwise, and `stored`: TRUE
# when the mode was given.
#
# `stored`, from sparse_joint_rebuild() for a fit's own posterior: the full
# parameter vector of the fit's stored mode and scales. The posterior is then
# taken there, with no search, and `value` is `stored_value`, the objective the
# fit reported at that mode.
sparse_joint_posterior <- function(objective, tmb_data, parameters, map, random, par_fixed, inner_control,
                                   start = NULL, stored = NULL, stored_value = NA_real_) {
  if (is.null(stored)) {
    found <- sparse_joint_inner_mode(objective, par_fixed, start)
  } else {
    found <- stored_value
    assign("last.par", stored, envir = objective$env)
  }
  mode <- objective$env$last.par
  latent <- objective$env$random
  report <- objective$report(mode)
  expected <- tmb_data
  series_method <- tmb_data$model %in% c("sparse_joint_pairwise", "sparse_joint_state_space")
  if (series_method) {
    # The prior residuals of these templates are set to zero there as well.
    computed <- sparse_joint_series_method_expected(tmb_data, parameters, map, mode, report)
    expected <- computed$data
  } else if (identical(tmb_data$model, "sparse_joint_series")) {
    expected$y <- cbind(exp(unname(mode[names(mode) == "zeta"])), exp(report$log_intensity))
  } else {
    expected$y0 <- exp(unname(mode[names(mode) == "zeta"]))
    expected$y1 <- exp(as.numeric(report$log_intensity1))
  }
  # The balance prior on initial abundances is not log-linear either: its
  # curvature is taken at zero residual in the same way.
  if (!series_method) expected$balance_offset <- as.numeric(report$balance_residual)
  # W3.1 probe K0a: the Student-t term of a coefficient is replaced by the normal with the precision
  # (nu + 1) / (nu sigma^2 + c^2) at the mode (its curvature as a scale mixture), which is positive.
  if (isTRUE(tmb_data$coef_t == 1L)) {
    at <- objective$env$parList(par = mode)
    sigma <- exp(at$log_scale)[tmb_data$coef_scale + 1L]
    expected$coef_t_information <- 1L
    expected$coef_t_weight <- (tmb_data$coef_t_df + 1) / (tmb_data$coef_t_df + (as.numeric(at$coef) / sigma)^2)
  }
  information <- TMB::MakeADFun(expected, parameters, map = map, random = random, DLL = "karst",
                                silent = TRUE, inner.control = inner_control)$env$spHess(mode, random = TRUE)
  factor <- Matrix::Cholesky(information, LDL = FALSE)
  n <- nrow(information)
  solve <- function(rhs) as.matrix(Matrix::solve(factor, rhs))
  expected_counts <- if (series_method) computed$counts else if (is.null(expected[["y"]])) cbind(expected$y0, expected$y1) else expected[["y"]]
  list(
    mode = unname(mode[latent]), names = names(mode)[latent], solve = solve,
    value = as.numeric(found), restart = if (isTRUE(attr(found, "restart"))) as.numeric(found),
    stored = !is.null(stored),
    # Fitted expected counts, for comparison with the observed ones: one
    # column per timepoint, and the first two separately.
    expected = expected_counts, expected_t0 = expected_counts[, 1L], expected_t1 = expected_counts[, 2L],
    # `k` draws of the latent variables from the Gaussian posterior, centred on
    # zero, as columns. With P A P' = L L', P' L^-T z has covariance A^-1.
    draw = function(k) {
      z <- matrix(stats::rnorm(n * k), n, k)
      as.matrix(Matrix::solve(factor, Matrix::solve(factor, z, system = "Lt"), system = "Pt"))
    },
    # Diagonal of the inverse at `index`, a few hundred columns at a time.
    variance = function(index) {
      out <- numeric(length(index))
      for (chunk in split(seq_along(index), ceiling(seq_along(index) / 400))) {
        rhs <- Matrix::sparseMatrix(i = index[chunk], j = seq_along(chunk), x = 1, dims = c(n, length(chunk)))
        out[chunk] <- solve(rhs)[cbind(index[chunk], seq_along(chunk))]
      }
      out
    }
  )
}

# Posterior covariance of latent variables at `coef_index`, by default all
# trend coefficients.
sparse_joint_coef_covariance <- function(solver, coef_index = which(solver$names == "coef")) {
  selector <- Matrix::sparseMatrix(i = coef_index, j = seq_along(coef_index), x = 1,
                                   dims = c(length(solver$names), length(coef_index)))
  solver$solve(selector)[coef_index, , drop = FALSE]
}

# Calibration of the reported uncertainty of relative fitness.
#
# The model's own posterior standard deviation is too small. It is conditional
# on the fitted scales, and it takes the model to be true: the dynamics are
# first order in the mutational flux, and the spread of fitness among
# unobserved karyotypes is set by the observed ones, which selection has made
# alike. On simulated populations its 95% intervals cover about three in four
# observed karyotypes and half of the unobserved ones. The reported standard
# deviation adds two terms of model error to it:
#
#   sqrt(model sd^2 + (deficit * relative fitness)^2 +
#        (floor * baseline birth rate * (1 + shell))^2).
#
# The first says that a karyotype predicted far from the reference is known
# in proportion to that distance. The second is an error per division that no
# amount of data removes, growing with `shell`, the distance to the nearest
# major karyotype. Floor and deficit were fitted to the development landscapes
# of `benchmark/sparse_two_timepoint` (validation/sparse_joint/calibration_fit.R).
#
# Karyotypes seen at neither time point have a deficit of their own. How far below
# the majors they lie is not identified by zero counts, and the predicted
# drop is too shallow on moderately rugged landscapes, by up to 40% in young
# populations or at intervals of days to weeks; with the deficit of observed
# karyotypes their 95% intervals covered as few as 79%. No observable told
# those regimes apart from smoother or more rugged ones, so the deficit is the
# smallest that keeps every simulated regime at 90% or more
# (validation/sparse_joint/unobserved_bias/calibration_forms.R).
sparse_joint_default_calibration <- c(floor = 0.009, deficit = 0.6, deficit_unobserved = 1.1)

# Calibration constants in full. Without `deficit_unobserved`, unobserved
# karyotypes take the deficit of observed ones, as up to karst 33a045c.
sparse_joint_validate_calibration <- function(calibration) {
  if (is.null(calibration)) return(c(floor = 0, deficit = 0, deficit_unobserved = 0))
  two <- c("floor", "deficit")
  if (!is.numeric(calibration) || is.null(names(calibration)) ||
      !(setequal(names(calibration), two) || setequal(names(calibration), c(two, "deficit_unobserved"))) ||
      any(!is.finite(calibration)) || any(calibration < 0)) {
    stop("`calibration` must be NULL or non-negative numbers named floor, deficit and optionally ",
         "deficit_unobserved.", call. = FALSE)
  }
  unobserved <- if ("deficit_unobserved" %in% names(calibration)) calibration[["deficit_unobserved"]] else
    calibration[["deficit"]]
  c(floor = calibration[["floor"]], deficit = calibration[["deficit"]], deficit_unobserved = unobserved)
}

# `observed`: whether each karyotype was seen at a time point. Fits made before
# `deficit_unobserved` existed carry two constants and use `deficit` for all.
sparse_joint_calibrate <- function(model_sd, relative, shell, birth_rate, calibration, observed) {
  unobserved <- if ("deficit_unobserved" %in% names(calibration)) calibration[["deficit_unobserved"]] else
    calibration[["deficit"]]
  deficit <- ifelse(observed, calibration[["deficit"]], unobserved)
  sqrt(model_sd^2 + (deficit * relative)^2 + (calibration[["floor"]] * birth_rate * (1 + shell))^2)
}

# Fitness relative to a reference: the count-weighted mean fitness of the
# major karyotypes. Two time points say nothing about absolute fitness, and the
# posterior of every log birth rate carries the uncertainty of the baseline,
# which is common to all karyotypes and cancels in a difference. `latent` is
# the position of each row's log birth rate among the latent variables,
# `weight` its weight in the reference (zero outside it).
sparse_joint_relative <- function(solver, latent, fitness, log_birth_sd, weight) {
  weight <- weight / sum(weight)
  rhs <- numeric(length(solver$names))
  contribution <- weight * fitness
  rhs[unique(latent)] <- as.numeric(tapply(contribution, factor(latent, levels = unique(latent)), sum))
  covariance <- as.numeric(solver$solve(rhs))
  reference_variance <- sum(rhs * covariance)
  list(
    mean = fitness - sum(contribution),
    sd = sqrt(pmax(fitness^2 * log_birth_sd^2 + reference_variance - 2 * fitness * covariance[latent], 0)),
    # What `predict()` needs for karyotypes outside the domain.
    reference = list(fitness = sum(contribution), variance = reference_variance,
                     coef_covariance = covariance[solver$names == "coef"]),
    covariance = covariance
  )
}

# Relative fitness of karyotypes predicted from the trend or from the level
# of the observed neighbours, neither of which is a latent variable.
sparse_joint_relative_outside <- function(reference, fitness, log_birth_sd, design = NULL) {
  covariance <- if (is.null(design)) 0 else as.numeric(design %*% reference$coef_covariance)
  list(mean = fitness - reference$fitness,
       sd = sqrt(pmax(fitness^2 * log_birth_sd^2 + reference$variance - 2 * fitness * covariance, 0)))
}

# Level of the observed karyotypes that are not major: used to predict the
# observed karyotypes left out of the domain. An observed karyotype is much
# closer in fitness to the majors than an unobserved one at the same distance.
# `observed`: whether the likelihood uses a cell of each karyotype (with
# `intermediate = "majors"`, cells of other karyotypes at the time points in
# between do not count), as for the calibration.
sparse_joint_observed_level <- function(summary, observed = sparse_joint_summary_total(summary) > 0) {
  observed_minor <- !summary$major & observed
  if (!any(observed_minor)) return(NULL)
  c(log_birth = mean(summary$log_birth_mean[observed_minor]),
    sd = sqrt(mean(summary$log_birth_sd[observed_minor]^2) +
                if (sum(observed_minor) > 1L) stats::var(summary$log_birth_mean[observed_minor]) else 0))
}

# Cells of each karyotype of a fit's summary over all timepoints (columns
# count_t0, count_t1, ...).
sparse_joint_summary_total <- function(summary) {
  columns <- grep("^count_t[0-9]+$", names(summary), value = TRUE)
  if (length(columns) == 2L) summary[[columns[[1L]]]] + summary[[columns[[2L]]]] else
    rowSums(as.matrix(summary[columns]))
}

# Fitness columns from a log birth rate and its standard deviation. `self` is
# 2 P_ii - 1, the factor between birth rate and net growth rate.
sparse_joint_fitness_columns <- function(self, log_birth, log_birth_sd) {
  z <- stats::qnorm(0.975)
  data.frame(
    log_birth_mean = log_birth, log_birth_sd = log_birth_sd,
    fitness_mean = self * exp(log_birth), fitness_sd = self * exp(log_birth) * log_birth_sd,
    conf_low = self * exp(log_birth - z * log_birth_sd),
    conf_high = self * exp(log_birth + z * log_birth_sd)
  )
}

# Probability that a daughter has exactly its parent's karyotype.
sparse_joint_self_probability <- function(karyotypes, beta) {
  stay <- vapply(0:max(karyotypes), function(cn) karst_pij_cpp(cn, cn, beta), numeric(1))
  exp(rowSums(matrix(log(stay)[karyotypes + 1L], nrow = nrow(karyotypes))))
}

# Candidate histories of the balance prior: the interval, and 30, 100, 300,
# 1000 and 3000 divisions at the baseline birth rate where longer than the
# interval. Freely chosen by marginal likelihood, the history went to 30-100
# divisions even where the interval was 180-1080 days and predicted better;
# no candidate is therefore shorter than the interval
# (validation/sparse_joint/short_interval).
sparse_joint_history_candidates <- function(dt, birth_rate) {
  divisions <- c(30, 100, 300, 1000, 3000) / birth_rate
  c(dt, divisions[divisions > dt])
}

# bp-B8: weights of the candidate histories for `history_combine = "average"`.
# `value`: the objective each candidate is compared on (the negative log
# marginal likelihood at the posterior mode its fit reports; NA for a
# candidate that cannot be used, as for the choice). The weight of a usable
# candidate is proportional to exp(-value), computed about the lowest value;
# the others get 0. The weights sum to 1.
sparse_joint_history_weights <- function(value) {
  usable <- is.finite(value)
  weight <- numeric(length(value))
  weight[usable] <- exp(-(value[usable] - min(value[usable])))
  weight / sum(weight)
}

# bp-B8: data frames with one row per karyotype (`tables`, the same
# karyotypes in the same order) averaged with `weight`. Columns in `means`:
# the weighted mean, m = sum_h w_h m_h. Columns named in `sds`, each with its
# mean column as value: the standard deviation of the mixture,
# sqrt(sum_h w_h (sd_h^2 + (m_h - m)^2)). Every other column is the first
# table's.
sparse_joint_average_tables <- function(tables, weight, means, sds) {
  out <- tables[[1L]]
  for (table in tables) {
    if (!identical(table$karyotype, out$karyotype)) {
      stop("Internal error: the candidate histories do not hold the same karyotypes.", call. = FALSE)
    }
  }
  column <- function(name) {
    matrix(unlist(lapply(tables, function(table) as.numeric(table[[name]])), use.names = FALSE),
           nrow = nrow(out), ncol = length(tables))
  }
  averaged <- lapply(stats::setNames(nm = unique(c(means, unname(sds)))),
                     function(name) as.numeric(column(name) %*% weight))
  for (name in names(sds)) {
    centre <- averaged[[sds[[name]]]]
    out[[name]] <- sqrt(pmax(as.numeric((column(name)^2 + (column(sds[[name]]) - centre)^2) %*% weight), 0))
  }
  for (name in means) out[[name]] <- averaged[[name]]
  out
}

# bp-B8: what a fit with `history_combine = "average"` keeps of its candidate
# histories: those the choice could use (`usable`), their weights, the
# position of the chosen one among them, their fits (without the data, which
# are the fit's own) and the averaged summary. In that summary the expected
# counts, the log birth rate, the fitness and its interval bounds, and the
# relative fitness are weighted means; the standard deviations are those of
# the mixture. The interval bounds are means of bounds, not quantiles of the
# mixture.
sparse_joint_history_average <- function(fits, weight, history, usable, chosen) {
  kept <- which(usable)
  candidates <- lapply(fits[kept], function(fit) {
    fit$data <- NULL
    fit
  })
  summaries <- lapply(candidates, function(fit) fit$summary)
  expected <- grep("^expected_", names(summaries[[1L]]), value = TRUE)
  list(history = history[kept], weight = weight[kept], chosen = match(chosen, kept),
       summary = sparse_joint_average_tables(
         summaries, weight[kept],
         means = c(expected, "log_birth_mean", "fitness_mean", "conf_low", "conf_high", "relative_fitness"),
         sds = c(log_birth_sd = "log_birth_mean", fitness_sd = "fitness_mean", relative_sd = "relative_fitness",
                 relative_sd_model = "relative_fitness")),
       fits = candidates)
}

# Template of a fit: "pair" (src/sparse_joint_model.h) for two timepoints,
# "series" (src/sparse_joint_series_model.h) for more. The series template
# gives the same objective for two timepoints; `settings$template = "series"`
# forces it, to check exactly that.
sparse_joint_template <- function(data, settings) {
  if (ncol(data$counts) > 2L && !is.null(settings$series) && settings$series != "anchored") return(settings$series)
  if (ncol(data$counts) > 2L || identical(settings$template, "series")) "series" else "pair"
}

# The time points the majors are chosen from: all of them, or with more than two
# time points and `settings$intermediate` "majors" the first and the last. A clone
# that rises and falls between them, or appears in between only, would
# otherwise become a major, and the domain grow around it.
sparse_joint_major_columns <- function(data, settings) {
  n_time <- ncol(data$counts)
  if (n_time > 2L && identical(settings$intermediate, "majors")) c(1L, n_time) else NULL
}

# Time points between the first and the last with no cell on the states they
# count for: the majors with `intermediate` "majors", the domain with "all".
# Such a time point says nothing under the model. Its depth offset has a flat
# prior, so its likelihood is largest as the offset goes to minus infinity,
# where the time point contributes nothing, and the Laplace approximation over
# that offset is improper. Leaving it out is that limit. Leaving it out
# changes neither the majors nor the domain: it has no cell on them.
sparse_joint_uncounted_samples <- function(coverage, intermediate) {
  n_time <- nrow(coverage)
  if (n_time <= 2L) return(integer(0))
  middle <- seq(2L, n_time - 1L)
  counted <- if (identical(intermediate, "majors")) coverage$majors[middle] else coverage$cells_in_domain[middle]
  middle[counted <= 0]
}

# The data with only the time points in `kept` (in order, the first among them),
# as prepare_karst_data() would give them: karyotypes with no cell left are
# dropped.
sparse_joint_keep_samples <- function(data, kept) {
  times <- karst_data_times(data)[kept]
  times <- times - times[[1L]]
  counts <- data$counts[, kept, drop = FALSE]
  counts <- counts[rowSums(counts) > 0, , drop = FALSE]
  new_karst_data(counts = counts, dt = times[[length(times)]], beta = data$beta,
                  metadata = data$metadata, times = if (length(kept) > 2L) times else NULL)
}

# Dispersion of the majors' counts at the time points between the first and the
# last, against the fit's expectations scaled to each time point's total over the
# majors: about 1 for sampling noise alone, more when the population drifts
# between time points (Pearson statistic per count).
sparse_joint_intermediate_dispersion <- function(fit) {
  summary <- fit$summary
  counts <- as.matrix(summary[grep("^count_t[0-9]+$", names(summary))])
  expected <- as.matrix(summary[grep("^expected_t[0-9]+$", names(summary))])
  n_time <- ncol(counts)
  if (n_time < 3L || !any(summary$major)) return(NA_real_)
  middle <- seq(2L, n_time - 1L)
  y <- counts[summary$major, middle, drop = FALSE]
  e <- expected[summary$major, middle, drop = FALSE]
  e <- sweep(e, 2L, colSums(y) / colSums(e), "*")
  mean((y - e)^2 / pmax(e, 1e-8))
}

# The domain's counts as the likelihood uses them, with `sample_weight` (one
# row per state, one column per time point after the first: 1 counts, 0 left out)
# as an attribute. With more than two time points and `settings$intermediate`
# "majors", the counts of the other states at the time points between the first
# and the last are left out (and taken as zero for the priors): a rare clone
# seen in one of them owes its count largely to the chance with which such a
# clone arises, drifts and is lost, which the model does not describe, and the
# same chance event would otherwise count once per time point.
sparse_joint_used_counts <- function(domain, settings) {
  used <- domain$y
  n_time <- ncol(used)
  sample_weight <- matrix(1, nrow(used), n_time - 1L)
  if (n_time > 2L && identical(settings$intermediate, "majors")) {
    minor <- seq_len(nrow(used)) > domain$n_major
    middle <- seq(2L, n_time - 1L)
    used[minor, middle] <- 0
    sample_weight[minor, middle - 1L] <- 0
    weight <- if (is.null(settings$intermediate_weight)) 1 else settings$intermediate_weight
    sample_weight[!minor, middle - 1L] <- weight
  }
  attr(used, "sample_weight") <- sample_weight
  used
}

# Everything a fit needs that follows from the data and the settings alone:
# the domain, the division kernel, the trend design and the TMB inputs. Used by
# the fit and to rebuild a fit's posterior later from its stored settings.
sparse_joint_problem <- function(data, settings) {
  template <- sparse_joint_template(data, settings)
  level_free <- identical(settings$balance_level, "free") && settings$initial_state == "balance"
  if (level_free && template != "pair") {
    stop("`balance_level = \"free\"` is implemented for two time points only.", call. = FALSE)
  }
  # driver_known: the two-time-point template only. Checked here as well as in
  # fit_sparse_joint(), because a problem is also rebuilt from stored settings.
  if (!is.null(settings$driver_chromosomes) && template != "pair") {
    stop("`driver_chromosomes` is implemented for the two-time-point template only (study build).", call. = FALSE)
  }
  # beyond_prior: the study's options are implemented in the two-time-point
  # template only. Checked here as well as in fit_sparse_joint(), because a
  # problem is also rebuilt from stored settings.
  if (length(sparse_joint_bp_set(settings)) && template != "pair") {
    stop(sprintf("%s: implemented for the two-time-point template only (study build).",
                 sparse_joint_bp_quote(sparse_joint_bp_set(settings))), call. = FALSE)
  }
  if (template == "pairwise") return(sparse_joint_pairwise_problem(data, settings))
  if (template == "state_space") return(sparse_joint_state_space_problem(data, settings))
  # bp-E2: `settings$domain` is stored only as "two_step".
  # bp-E3: `settings$domain_observed` is stored only as "residual".
  domain <- sparse_joint_domain(data$counts, settings$major_frequency, settings$major_count, settings$max_states,
                                as.integer(settings$min_cn), as.integer(settings$max_cn),
                                sparse_joint_major_columns(data, settings),
                                steps = if (identical(settings$domain, "two_step")) 2L else 1L,
                                observed_inside = identical(settings$domain_observed, "residual"))
  n <- length(domain$labels)
  kernel <- sparse_division_kernel(domain$karyotypes, data$beta)
  # The counts the likelihood uses: with `intermediate = "majors"`, the
  # time points between the first and the last count for the majors only.
  used <- sparse_joint_used_counts(domain, settings)
  total <- if (ncol(domain$y) == 2L) domain$y0 + domain$y1 else rowSums(used)
  centre <- colSums(domain$karyotypes * total) / sum(total)
  # driver_known: the driver chromosomes' dosage and curvature columns get
  # group 3 (NULL, the default, gives the groups as before).
  # bp-C1: `settings$driver_step` (NULL without the option) replaces the
  # dosage and curvature columns of its chromosomes by a step column.
  # bp-C2: `settings$chromosome_effect` is stored only as "gain_loss"; the
  # modal copy numbers are those of the domain's cells at the first time
  # point (NULL, and not used, without the option).
  mode <- if (identical(settings$chromosome_effect, "gain_loss")) {
    sparse_joint_modal_copy(domain$karyotypes, domain$y0)
  }
  design <- sparse_joint_design(domain$karyotypes, centre, domain$major, settings$shell_power,
                                settings$driver_chromosomes, driver_step = settings$driver_step,
                                chromosome_effect = settings$chromosome_effect, mode = mode)
  # bp-B4: `settings$initial_centring` is stored only as "none"; without it
  # the prior is centred on the later frequency, as before.
  initial <- sparse_joint_initial_prior_matrix(used, settings$initial_frequency, depth = colSums(domain$y),
                                               centring = if (is.null(settings$initial_centring)) "later" else
                                                 settings$initial_centring)
  # bp-B7: a state of the domain listed in `settings$initial_prior_override`
  # gets the listed mean and sd as the prior of its log expected count at the
  # first time point, and the flag `zeta_override` 1, by which the template
  # gives it that prior in place of the balance prior too (a state that the
  # majors feed). Listed karyotypes outside the domain have no state and are
  # ignored. Without the option the flags are all 0 and nothing changes.
  zeta_override <- rep(0L, n)
  if (!is.null(settings$initial_prior_override)) {
    listed <- settings$initial_prior_override
    at <- match(listed$karyotype, domain$labels)
    inside <- !is.na(at)
    if (!any(inside)) stop("`initial_prior_override` lists no state of the model domain.", call. = FALSE)
    initial$mean[at[inside]] <- listed$mean[inside]
    initial$sd[at[inside]] <- listed$sd[inside]
    zeta_override[at[inside]] <- 1L
  }
  counts_data <- if (template == "pair") {
    list(model = "sparse_joint", y0 = domain$y0, y1 = domain$y1, dt = data$dt)
  } else {
    list(model = "sparse_joint_series", y = domain$y, tau = karst_data_times(data)[-1L],
         sample_weight = attr(used, "sample_weight"))
  }
  tmb_data <- c(counts_data, list(
    edge_from = kernel$from - 1L, edge_to = kernel$to - 1L,
    edge_log_prob = kernel$log_prob, log_self = kernel$log_self,
    design = design$design, coef_group = design$group,
    reference = which.max(total) - 1L,
    zeta_prior_mean = initial$mean, zeta_prior_sd = initial$sd,
    intercept_mean = log(settings$birth_rate), intercept_sd = settings$birth_rate_log_sd,
    shell_sd = settings$shell_sd,
    # Centred on a 1% effect per step; wide enough to reach 0.05% and 20%.
    log_scale_prior_mean = rep(log(0.01), 4L),
    log_scale_prior_sd = rep(1.5, 4L),
    n_major = domain$n_major, balance = as.integer(settings$initial_state == "balance"),
    history = settings$history, balance_sd = settings$balance_sd, balance_offset = rep(0, n),
    weight = rep(1, n)
  ))
  # Log depth ratio of each later time point to the first.
  depth <- if (template == "pair") list(theta1 = log(sum(domain$y1) / sum(domain$y0))) else
    list(theta = log(colSums(domain$y[, -1L, drop = FALSE]) / sum(domain$y[, 1L])))
  parameters <- c(list(
    zeta = tmb_data$zeta_prior_mean,
    g = rep(log(settings$birth_rate), n),
    coef = c(log(settings$birth_rate), rep(0, ncol(design$design) - 1L))),
    depth,
    list(log_scale = tmb_data$log_scale_prior_mean)
  )
  # There are no interaction terms in the design, so their scale is not free.
  free_scale <- c(TRUE, TRUE, FALSE, TRUE)
  # driver_known: the scale of group 3 is 1 (log scale 0) and stays fixed
  # (`free_scale[3]` is FALSE as before), so the driver chromosomes' dosage
  # and curvature coefficients have the prior N(0, 1). Its prior mean and sd
  # in `tmb_data` are left as they are: the template adds the prior density of
  # every log scale, fixed or free, so the objective gains the constant
  # -log N(0; log 0.01, 1.5) + log N(log 0.01; log 0.01, 1.5) = 4.7128, which
  # depends on no parameter.
  if (!is.null(settings$driver_chromosomes)) parameters$log_scale[3L] <- 0
  # bp-F1: `settings$major_residual_scale` is stored only as "separate". The
  # residuals of the majors then have a scale of their own, a fifth entry of
  # `log_scale` ("residual_major"): free, started at and with the prior of the
  # shared one (N(log 0.01, 1.5^2) on its log; the search keeps every free
  # scale in the same box). `residual_group` tells the template which states
  # use it (1: the majors); the fourth entry, "residual", is then the scale
  # of the other states. Without the option the groups are all 0, `log_scale`
  # has its four entries and nothing changes.
  residual_group <- rep(0L, n)
  scale_names <- NULL
  if (identical(settings$major_residual_scale, "separate")) {
    residual_group[seq_len(domain$n_major)] <- 1L
    tmb_data$log_scale_prior_mean <- c(tmb_data$log_scale_prior_mean, log(0.01))
    tmb_data$log_scale_prior_sd <- c(tmb_data$log_scale_prior_sd, 1.5)
    parameters$log_scale <- c(parameters$log_scale, log(0.01))
    free_scale <- c(free_scale, TRUE)
    scale_names <- c("dosage", "curvature", "interaction", "residual", "residual_major")
  }
  map <- list(log_scale = factor(ifelse(free_scale, cumsum(free_scale), NA)))
  random <- c("zeta", "g", "coef", names(depth))
  # Level of the balance prior (two time points): fixed at the balance itself,
  # or one log factor for all fed states, estimated with the latent variables.
  if (template == "pair") {
    # bp-B7: read by the two-time-point template only (all 0 without the option).
    tmb_data$zeta_override <- zeta_override
    # bp-F1: likewise.
    tmb_data$residual_group <- residual_group
    tmb_data$level_free <- as.integer(level_free)
    tmb_data$level_sd <- if (is.null(settings$balance_level_sd)) 1 else settings$balance_level_sd
    parameters$balance_level <- 0
    if (level_free) random <- c(random, "balance_level") else map$balance_level <- factor(NA)
  }
  # W3.1 probes (scratch copy only; exploratory): `settings$probe`, a list, NULL without a probe.
  #   driver_dosage_only  TRUE: of the chromosomes in `driver_chromosomes` only the dosage column is in group 3
  #   coef_t              degrees of freedom of a Student-t prior on the coefficients of groups 1 and 2 (K0a);
  #   coef_t_groups       which of the groups 1 and 2 (default both)
  #   own_scales          TRUE: one scale per chromosome for dosage and for curvature (K0b)
  #   balance_bend        bend constant of the log-cosh loss on the balance residual (K1b)
  #   pool                "majors": majors seen only later share a level (K1a); "wide": every state seen only later
  #   pool_sd, pool_mean, pool_mean_sd   its constants (defaults 1; log N0 + initial_frequency mean; initial_frequency sd)
  probe <- settings$probe
  n_coef <- ncol(design$design)
  n_chr <- ncol(domain$karyotypes)
  if (isTRUE(probe$driver_dosage_only) && !is.null(settings$driver_chromosomes)) {
    design$group[1L + n_chr + settings$driver_chromosomes] <- 2L
    tmb_data$coef_group <- design$group
  }
  coef_scale <- pmax(design$group - 1L, 0L)
  coef_scale[design$group %in% c(0L, 4L)] <- 0L
  if (isTRUE(probe$own_scales)) {
    stopifnot(template == "pair", n_coef == 2L * n_chr + 2L, is.null(scale_names))
    dosage <- 1L + seq_len(n_chr); curvature <- 1L + n_chr + seq_len(n_chr)
    own <- design$group %in% c(1L, 2L)
    coef_scale[dosage] <- ifelse(own[dosage], 4L + seq_len(n_chr) - 1L, coef_scale[dosage])
    coef_scale[curvature] <- ifelse(own[curvature], 4L + n_chr + seq_len(n_chr) - 1L, coef_scale[curvature])
    tmb_data$log_scale_prior_mean <- rep(log(0.01), 4L + 2L * n_chr)
    tmb_data$log_scale_prior_sd <- rep(1.5, 4L + 2L * n_chr)
    parameters$log_scale <- c(parameters$log_scale, rep(log(0.01), 2L * n_chr))
    free_scale <- c(FALSE, FALSE, FALSE, TRUE, own[dosage], own[curvature])
    scale_names <- c("dosage", "curvature", "interaction", "residual", paste0("dosage_chr", seq_len(n_chr)),
                     paste0("curvature_chr", seq_len(n_chr)))
    map$log_scale <- factor(ifelse(free_scale, cumsum(free_scale), NA))
  }
  #   scale_start         start of the scale search: dosage, curvature, residual (the model is unchanged)
  if (!is.null(probe$scale_start)) {
    stopifnot(length(probe$scale_start) == 3L, !isTRUE(probe$own_scales))
    parameters$log_scale[c(1L, 2L, 4L)] <- log(probe$scale_start)
  }
  if (template == "pair") {
    tmb_data$coef_scale <- as.integer(coef_scale)
    tmb_data$coef_t <- as.integer(!is.null(probe$coef_t))
    tmb_data$coef_t_df <- if (is.null(probe$coef_t)) 0 else probe$coef_t
    t_groups <- if (is.null(probe$coef_t_groups)) c(1L, 2L) else as.integer(probe$coef_t_groups)
    tmb_data$coef_t_on <- as.integer(design$group %in% t_groups)
    tmb_data$coef_t_information <- 0L
    tmb_data$coef_t_weight <- rep(1, n_coef)
    tmb_data$balance_robust <- as.integer(!is.null(probe$balance_bend))
    tmb_data$balance_bend <- if (is.null(probe$balance_bend)) 1 else probe$balance_bend
    zeta_pool <- rep(0L, n)
    pool_mean <- if (is.null(probe$pool_mean)) log(sum(domain$y0)) + settings$initial_frequency[[1L]] else probe$pool_mean
    if (!is.null(probe$pool)) {
      later <- domain$y0 == 0 & domain$y1 > 0
      zeta_pool[later & (seq_len(n) <= domain$n_major | identical(probe$pool, "wide"))] <- 1L
      # as for B4 and B7: a pooled state starts at the mean of its prior
      parameters$zeta[zeta_pool == 1L] <- pool_mean
    }
    tmb_data$zeta_pool <- zeta_pool
    tmb_data$pool_sd <- if (is.null(probe$pool_sd)) 1 else probe$pool_sd
    tmb_data$pool_mean <- pool_mean
    tmb_data$pool_mean_sd <- if (is.null(probe$pool_mean_sd)) settings$initial_frequency[[2L]] else probe$pool_mean_sd
    parameters$zeta_level <- pool_mean
    if (any(zeta_pool == 1L) && settings$initial_state == "balance") random <- c(random, "zeta_level") else map$zeta_level <- factor(NA)
  }
  list(domain = domain, kernel = kernel, total = total, centre = centre, design = design, used = used,
       tmb_data = tmb_data, parameters = parameters, free_scale = free_scale, template = template,
       map = map, random = random,
       # bp-B7: which states have an overridden prior (for the fit's diagnostics).
       zeta_override = zeta_override,
       # bp-C2: the modal copy numbers of the design (NULL without the option).
       mode = mode,
       # bp-F1: the names of the five scales (NULL without the option: the
       # fit then names its four scales as before).
       scale_names = scale_names)
}

# The posterior of a fitted model, rebuilt from its stored settings and mode
# with the scales fixed at their fitted values. `weight`,
# `zeta_prior_mean`/`zeta_prior_sd`, `design` and (state space) `drift_weight`
# replace the defaults, for instance to hold out the counts of some states. Returns the problem, the solver of
# `sparse_joint_posterior()` (for the fit's own posterior with `gradient`, see
# below) and the TMB objective; with `posterior = FALSE` only the mode, as a
# list of the latent parameters, after a search with attribute `restart` TRUE
# when it was found by the second search.
sparse_joint_rebuild <- function(fit, weight = NULL, zeta_prior_mean = NULL, zeta_prior_sd = NULL,
                                 design = NULL, posterior = TRUE, drift_weight = NULL) {
  if (is.null(fit$settings) || is.null(fit$posterior)) {
    stop("This fit predates stored settings; refit it with the current karst.", call. = FALSE)
  }
  problem <- sparse_joint_problem(fit$data, fit$settings)
  tmb_data <- problem$tmb_data
  if (!is.null(weight)) tmb_data$weight <- as.numeric(weight)
  # A matrix keeps its shape (pairwise method: one column per pair).
  keep_shape <- function(new, old) if (is.matrix(old)) matrix(as.numeric(new), nrow(old)) else as.numeric(new)
  if (!is.null(zeta_prior_mean)) tmb_data$zeta_prior_mean <- keep_shape(zeta_prior_mean, tmb_data$zeta_prior_mean)
  if (!is.null(zeta_prior_sd)) tmb_data$zeta_prior_sd <- keep_shape(zeta_prior_sd, tmb_data$zeta_prior_sd)
  if (!is.null(design)) tmb_data$design <- design
  if (!is.null(drift_weight)) tmb_data$drift_weight <- keep_shape(drift_weight, tmb_data$drift_weight)
  # Parameters a fit did not store keep their starting values: the level of
  # the balance prior (fixed at zero) of fits made before it existed.
  parameters <- problem$parameters
  stored <- intersect(names(parameters), names(fit$posterior))
  parameters[stored] <- fit$posterior[stored]
  map <- problem$map
  map$log_scale <- factor(rep(NA, length(parameters$log_scale)))
  inner_control <- fit$settings$inner_control
  objective <- TMB::MakeADFun(tmb_data, parameters, map = map, random = problem$random, DLL = "karst",
                              silent = TRUE, inner.control = inner_control)
  latent_of <- function(mode) {
    lapply(stats::setNames(nm = problem$random), function(name) unname(mode[names(mode) == name]))
  }
  # The fit's own posterior (nothing replaced) is taken at its stored mode, with
  # no new search: that is the mode the fit reports, and its summary comes
  # from it. A new search from there can end elsewhere: TMB's search fails at
  # a mode whose inner Hessian is numerically singular, and moves on from a
  # mode at which the fit's search stopped early; karst 1.1.1 and 1.1.2 then
  # searched again from the initial latent values and could end at another,
  # worse mode. `gradient`: the largest absolute gradient of the joint objective
  # over the latent variables at the stored mode (0 at an exact mode).
  # A fit that did not store every latent variable (made before one existed)
  # has no complete stored mode and is searched, as a fold is.
  own <- is.null(weight) && is.null(zeta_prior_mean) && is.null(zeta_prior_sd) && is.null(design) &&
    is.null(drift_weight) && all(problem$random %in% stored)
  if (own) {
    stored_mode <- objective$env$par
    if (!posterior) return(latent_of(stored_mode))
    gradient <- max(abs(as.numeric(objective$env$f(stored_mode, order = 1L))[objective$env$random]))
    value <- if (is.null(fit$diagnostics$posterior_objective)) NA_real_ else fit$diagnostics$posterior_objective
    solver <- sparse_joint_posterior(objective, tmb_data, parameters, map, problem$random, numeric(0), inner_control,
                                     stored = stored_mode, stored_value = value)
    solver$gradient <- gradient
    return(list(problem = problem, solver = solver, objective = objective, tmb_data = tmb_data))
  }
  # Otherwise (a cross-validation fold, or a fit without a complete stored
  # mode) the inner search starts from the stored mode; should it fail, it is
  # made once more from the problem's own initial latent values
  # (sparse_joint_inner_mode()).
  start <- sparse_joint_latent_vector(problem$parameters, map,
                                      unique(names(objective$env$par)[objective$env$random]))
  if (!posterior) {
    found <- sparse_joint_inner_mode(objective, numeric(0), start)
    return(structure(latent_of(objective$env$last.par), restart = isTRUE(attr(found, "restart"))))
  }
  solver <- sparse_joint_posterior(objective, tmb_data, parameters, map, problem$random, numeric(0), inner_control,
                                   start)
  list(problem = problem, solver = solver, objective = objective, tmb_data = tmb_data)
}

#' Fit the sparse joint count model
#'
#' Fits fitness to sparse karyotype counts of one population at two or more
#' timepoints, with a single count likelihood on a sparse domain: the
#' well-sampled ("major") karyotypes and all their one-step neighbours. Division dynamics use a closed form in which each
#' karyotype grows on its own and receives mutational influx from its
#' neighbours; an unobserved neighbour of an abundant karyotype is thereby
#' evidence that the neighbour is less fit. Fitness away from the domain is
#' predicted with [predict()] from a fitted trend in chromosome dosage,
#' curvature and distance to the nearest major karyotype.
#'
#' With more than two timepoints every later time point is compared with the
#' same closed-form dynamics started at the first time point, each with its own
#' depth; the dynamics are not restarted at intermediate time points. Fitness is
#' taken to be constant over the whole series, and the history of the balance
#' prior is at least the time from the first to the last time point. Two-timepoint
#' fits are unchanged. By default (`intermediate = "majors"`) the majors and
#' the domain come from the first and the last time point, and the time points in
#' between count for the majors only, weighted by the inverse of their
#' dispersion in a first fit (`diagnostics$intermediate_weight`,
#' `intermediate_dispersion`). Clones that arise, grow by chance and are lost
#' between time points, or are thinned by passaging, would otherwise count once
#' per time point and read as fit. On simulated passaged cultures the default was
#' as accurate as the first and the last time point alone; every time point for every
#' karyotype (`"all"`) was 4-6% more accurate with large bottlenecks (20000
#' cells) and up to 2.4 times less accurate with small ones (200)
#' (validation/sparse_joint/multi_timepoint).
#'
#' The first and the last time point must each have a cell in the domain. A
#' time point in between with no cell on the states it counts for (the majors by
#' default, the domain with `"all"`) is left out with a warning
#' (`diagnostics$dropped_samples`). Its depth is free, so such a time point says
#' nothing under the model, and the fit is the fit to the other time points.
#' Leaving it out is the limit of its own likelihood. The input as given is
#' kept in `input`, for [as_alfak()].
#'
#' With `series` `"pairwise"` or `"state_space"`, each pair of consecutive
#' time points has its own domain, and both time points of a pair need a cell in it.
#' A time point in between without one is left out in the same way, and its
#' neighbours become a pair. The first and the last time point are kept. When one
#' of them has no cell in its pair's domain, its neighbour in between is left
#' out instead, so that it pairs with a time point further in. This repeats until
#' every pair is covered. At worst the first and the last time point remain, and
#' the fit is the two-time-point fit.
#'
#' Observed karyotypes that are not next to a major karyotype are left out of
#' the likelihood, together with their cells. They would enter only because
#' they were observed, while their unobserved siblings would not, which
#' biases their fitness upwards. [predict()] places them at the level of the
#' observed non-major karyotypes inside the domain.
#'
#' `diagnostics$domain_coverage` reports, for each timepoint, how many of its
#' cells lie inside the domain. If a timepoint has none, typically because
#' every major karyotype comes from the other time point and the two time points share
#' no karyotype, there is nothing to fit and the function stops with an error
#' of class `karst_domain_coverage_error`. Its message begins "A timepoint
#' has no cell inside the model domain." and its `coverage` element holds the
#' same table. [check_sparse_joint_counts()] summarises a count matrix before
#' fitting.
#'
#' The scales of the trend and the residual are fitted by Laplace marginal
#' likelihood. `nlminb`'s own verdict on convergence is not taken as it is:
#' where the inner Hessian is nearly singular the Laplace approximation drops
#' for no reason in the data, and `nlminb` stops there with "false
#' convergence", or reports that at a true optimum. The fit checks the point
#' itself (healthy inner Hessian, the same objective from its own mode, no
#' better inner mode from the initial values, a small finite-difference
#' gradient). `diagnostics$convergence` is 0 when the point was accepted and 1
#' when not, with a warning of class `karst_convergence_warning`;
#' `diagnostics$optimisation` tells how (`status`, `stage`, `reasons`,
#' `restarts`, `evaluations`, `nlminb_convergence`, `nlminb_message`,
#' `min_eigen`, `projected_gradient`, `objective_difference`,
#' `joint_difference`, `flat_direction`, `flat_composition`). The fit itself
#' is the same as before this check (karst ff13cf4). `diagnostics$objective`
#' is nlminb's objective; `diagnostics$posterior_objective` is the objective
#' at the posterior mode the fit reports, which candidate histories are
#' compared on. The two differ when the search for that mode ends at another
#' mode than the one nlminb's objective was taken at.
#'
#' Most fits that are not accepted have a karyotype with very few cells, whose
#' initial abundance or birth rate the data hardly constrain. A count at the
#' second time point, for one, has two explanations of nearly equal weight: the
#' karyotype was there and not sampled, or its neighbours made it during the
#' interval. The Laplace approximation is then nearly flat along that
#' quantity, or jumps from one explanation to the other as the scales change.
#' For a fit that is not accepted, `flat_direction` lists the latent variables
#' with the largest shares of the flattest direction of the inner Hessian
#' (`variable`, `karyotype`, its `cells` at each time point, `major`, `share`),
#' `flat_composition` its make-up by kind of latent variable (`variable`,
#' `major`, `share`), and the warning names both when that Hessian is nearly
#' singular. Searching again from other starting values (an internal option,
#' off by default) was evaluated in validation/sparse_joint/convergence;
#' whether the fits it changed predict fitness as well as before is open (the
#' earlier evaluation also counted unchanged fits as changed).
#'
#' `relative_sd` is not the model's own posterior standard deviation, which
#' is kept as `relative_sd_model`. That one takes the model to be exact, and
#' on simulated populations its 95% intervals cover about three in four
#' observed karyotypes and half of the unobserved ones. The reported value is
#' `sqrt(model sd^2 + (deficit * relative fitness)^2 +
#' (floor * birth_rate * (1 + shell))^2)`, where `shell` is the distance to
#' the nearest major karyotype. The deficit is 0.6 for karyotypes seen at a
#' time point and 1.1 for those seen at none (with `intermediate = "majors"`,
#' a karyotype that is not major counts as seen only at the first or the last
#' time point, whose cells the likelihood uses): zero counts do not tell how far
#' below the major karyotypes an unobserved karyotype lies, and on moderately
#' rugged simulated landscapes the predicted drop was up to 40% too shallow.
#' On simulated landscapes the resulting 95% intervals covered at least 90%
#' of the karyotypes in every regime tested, and close to all of them on
#' smooth or very rugged landscapes, where they are wider than needed. The
#' constants carry over to real data only as far as those landscapes
#' resemble them.
#'
#' The baseline birth rate is supplied rather than estimated. Two time points
#' identify it only weakly, and a free baseline drifts upwards and inflates
#' every fitness difference. Rerun with other values to see how much a
#' conclusion depends on it.
#'
#' @param counts Count matrix with karyotype row names and one column per
#'   timepoint, at least two, in time order; or an `karst_data` object.
#' @param dt Time between the time points, if `counts` is a matrix: one interval
#'   for two timepoints, or one per pair of consecutive timepoints. See also
#'   `times`. Neither is used for an `karst_data` object, which holds its own
#'   times.
#' @param beta Missegregation rate per chromosome copy and division, in
#'   (0, 1). For `karst_data`, a rate given here replaces the one stored in
#'   the data; without it the data's own rate is used.
#' @param birth_rate Assumed baseline birth (division) rate per unit of `dt`.
#' @param birth_rate_log_sd Prior standard deviation of the log baseline birth
#'   rate around `log(birth_rate)`.
#' @param major_frequency Minimum share of the cells at any time point for a karyotype to
#'   anchor the domain as a major karyotype.
#' @param major_count Minimum number of cells for a major karyotype, over the
#'   time points the majors are chosen from: all of them, or with
#'   `intermediate = "majors"` and more than two time points the first and the
#'   last. A single cell must not be enough.
#' @param max_states Largest domain to fit. If the domain would be larger,
#'   the share required of a major karyotype is raised until it fits. If even
#'   the karyotypes with the highest share give a larger domain, that domain
#'   is fitted (`diagnostics$n_states`).
#' @param min_cn,max_cn Copy-number bounds of viable karyotypes. `max_cn`
#'   defaults to one above the largest observed copy number.
#' @param shell_power Exponent of the distance to the nearest major karyotype
#'   in the trend. Mean fitness falls slightly less than linearly with that
#'   distance.
#' @param shell_sd Prior standard deviation of the shell coefficient.
#' @param initial_frequency Prior mean and standard deviation of the log
#'   frequency at the first timepoint of a karyotype seen at no timepoint. It
#'   is a frequency, not a count: a domain has thousands of unseen
#'   karyotypes, and a prior in counts would give them a large share of a
#'   time point with few cells. A karyotype seen only later is centred on its frequency at
#'   the earliest timepoint it was seen, with the same standard deviation:
#'   absent other evidence its frequency is taken not to have changed (with
#'   `intermediate = "majors"`, a karyotype that is not major is seen only at
#'   the first or the last time point for this prior). The
#'   state-space method gives every karyotype not seen at the first time point
#'   the prior of one seen at none: its abundances at later time points are
#'   latent states of their own.
#' @param initial_state How abundances at the first timepoint are treated.
#'   `"balance"`, the default, starts every karyotype that is not major at
#'   mutation-selection balance with the major karyotypes next to it, so that
#'   its count at the first time point also informs its fitness. `"free"`
#'   estimates one for every karyotype and so uses the first time point only as a
#'   starting point. Balance takes fitness before the first time point to have
#'   resembled fitness between the time points. On simulated landscapes it was
#'   still more accurate than `"free"` when the landscape changed at the first
#'   time point, as under a new treatment. `"auto"` (an option, two time
#'   points) chooses between the two: a first fit with the balance prior, its
#'   level free (`balance_level = "free"`) and the history at the interval
#'   measures how much larger the cloud of non-major karyotypes is than the
#'   balance over the interval allows; if the log of that factor exceeds
#'   `auto_level`, the fit is `"free"`, otherwise `"balance"`; if the posterior
#'   mode of that first fit cannot be found, the level is `NA` and the fit
#'   `"balance"`. `diagnostics$initial_state_check` records the level, its
#'   standard deviation and the choice, and `diagnostics$initial_state` the state
#'   fitted. A cloud that large comes from a true missegregation rate above
#'   `beta` or from cells called a copy off, where the balance prior ranked
#'   neighbours worse than chance on simulated data; but also from a history
#'   much longer than the interval. With time points one passage apart (the
#'   ALFA-K paper's simulations, windows of two passages) `"auto"` switched to
#'   `"free"` in most fits even at the true missegregation rate, and their
#'   landscapes were clearly less accurate (correlation with the truth 0.58
#'   against 0.75). Do not use it at such intervals
#'   (validation/sparse_joint/cloud_level). With more than two time points
#'   `"auto"` is `"balance"`. karst 827c4b5 had `"auto"` as its default.
#' @param auto_level With `initial_state = "auto"`, the log factor of the
#'   cloud over the balance above which the fit is `"free"`.
#' @param balance_level With the balance prior and two time points, whether
#'   the balance sets the level of the non-major karyotypes' initial
#'   abundances (`"fixed"`, the default) or only their differences
#'   (`"free"`: one log factor for all, estimated). Used by
#'   `initial_state = "auto"`; on its own `"free"` gives up what the cloud's
#'   size says about the neighbours' fitness and was about a fifth less
#'   accurate on the development landscapes.
#' @param balance_level_sd Prior standard deviation of that log factor.
#' @param history Time, in units of `dt`, over which the balance built up
#'   before the first time point. By default it is chosen among the interval
#'   between the first and the last time point and 30, 100, 300, 1000 and 3000
#'   divisions at `birth_rate` that are longer than that interval: the model is fitted at
#'   each and the fit with the highest marginal likelihood is kept, so a fit
#'   takes up to six times as long; `diagnostics$history_profile` lists the
#'   candidates. They are compared on `posterior_objective`, the objective
#'   (negative log marginal likelihood) at the posterior mode each fit
#'   reports, among those whose scale optimisation gave a finite `objective`
#'   (nlminb's, by which they were compared up to karst 1.1.1). The posterior
#'   mode at a candidate's fitted scales is searched from TMB's best mode so
#'   far and, if that fails, once more from the initial latent values; a
#'   column `posterior_restart` (only when it was needed;
#'   `diagnostics$posterior_restart` for the fit kept, or for a single
#'   history) gives the objective at the mode so found. A candidate at which
#'   both searches fail is not chosen: its objectives and convergence are
#'   `NA`, and a column `inner_failure` marks it (only when a candidate
#'   failed); when no candidate is left the fit stops. A single value fixes the history;
#'   several values are the candidates. Up to karst 8327282 the history was the interval itself
#'   (`history = dt`). With time points a few weeks apart that is far shorter than
#'   the population has been evolving: the balance prior then holds the
#'   neighbours of the major karyotypes far below their observed abundance, and
#'   their fitness is overestimated (validation/sparse_joint/short_interval).
#' @param balance_sd Spread, on the log scale, of initial abundances around
#'   the balance.
#' @param calibration Constants `floor`, `deficit` and `deficit_unobserved`
#'   that turn the model's posterior standard deviation of relative fitness
#'   into the reported `relative_sd`; see Details. Without
#'   `deficit_unobserved`, unobserved karyotypes take `deficit`, as up to
#'   karst 33a045c (`c(floor = 0.009, deficit = 0.6)`). `NULL` reports the
#'   model's own.
#' @param control List passed to [stats::nlminb()] for the first search of
#'   the scale parameters; see Details for what follows it.
#' @param inner_control TMB inner Newton controls.
#' @param times Sampling times, one per column of `counts`, instead of `dt`;
#'   only their differences matter. When given, `dt` is not used.
#' @param series With more than two time points, how they are tied together.
#'   `"anchored"`, the default: one trajectory from the first time point, with
#'   the majors and the domain from the first and the last time point (see
#'   `intermediate`). `"pairwise"`: every pair of consecutive time points is
#'   fitted as two time points are, with its own majors, domain, initial
#'   abundances and depth, and all pairs share one landscape. `"state_space"`:
#'   every time point has latent abundances, linked from one time point to the next
#'   by the same dynamics plus a drift whose scale is estimated
#'   (`diagnostics$drift`); the pairs' domains are joined. Two time points
#'   give the same fit with all three. The three are compared in
#'   validation/sparse_joint/series_methods.
#' @param intermediate With more than two time points and `series =
#'   "anchored"`, how the time points between the first and the last are used
#'   (the other two methods do not use it). `"majors"`, the default: the majors and
#'   the domain are chosen from the first and the last time point, as for two
#'   time points, and the time points in between count for the majors only, with
#'   weight `intermediate_weight`; the other karyotypes are fitted to the first
#'   and the last time point. `"all"`: like the first and the last, for every
#'   state, with the majors chosen from every time point. See Details.
#' @param intermediate_weight With `intermediate = "majors"` (anchored), the
#'   weight of the time points in between, in (0, 1]. `NULL` estimates it: the
#'   inverse of the dispersion of the majors' counts at those time points in a
#'   first fit (at the shortest history), at most 1, so that a population that
#'   drifts between time points (small passaging bottlenecks) leans on the
#'   first and the last; 1 if that dispersion is not finite or the posterior
#'   mode of that first fit cannot be found. Not used by the other two methods.
#' @param driver_chromosomes Study build only (driver_known: patch
#'   `driver_known.patch` of dev/driver_landscape_20261204_1610, not part of
#'   karst). `NULL`, the default, or distinct 1-based indices of chromosomes
#'   taken as known drivers. The dosage and the curvature coefficient of each
#'   of these chromosomes then leave the shared dosage and curvature scales
#'   and get the prior N(0, 1): they move to the otherwise empty
#'   "interaction" group of coefficients, whose scale is fixed at 1
#'   (`trend$scales[["interaction"]]`). Everything else is as without it. Two
#'   time points only (the two-time-point template); with more time points,
#'   or in [fit_sparse_joint_rates()], [as_alfak()] and [alfak_compat()], it
#'   is an error. The indices are kept, sorted, in `settings$driver_chromosomes`.
#' @param initial_centring Study build only (beyond_prior, variant B4).
#'   `"later"`, the default: a karyotype seen only at the later time point has
#'   its initial abundance centred on its later frequency, as described under
#'   `initial_frequency`. `"none"`: it gets the prior of a karyotype seen at
#'   no time point (`initial_frequency`). Two time points only.
#' @param initial_prior_override Study build only (beyond_prior, variant B7).
#'   `NULL`, the default, or a data frame with columns `karyotype`, `mean` and
#'   `sd`. A state of the domain that is listed gets the prior N(mean, sd^2)
#'   on its log expected count at the first time point, in place of every
#'   other prior on it (the balance prior too). States not listed keep their
#'   prior; listed karyotypes outside the domain are ignored
#'   (`diagnostics$initial_prior_override`). Two time points only.
#' @param history_combine Study build only (beyond_prior, variant B8).
#'   `"choose"`, the default: the candidate history with the lowest objective
#'   is kept. `"average"`: the fit is the same, and it also keeps the fits of
#'   all candidates that the choice could use, with weights proportional to
#'   exp(-objective) (`history_average`, `diagnostics$history_profile$weight`);
#'   [predict()] then returns the weighted average of the candidates'
#'   predictions. Needs the balance prior and candidate histories. Two time
#'   points only.
#' @param driver_step Study build only (beyond_prior, variant C1). `NULL`, the
#'   default, or a list of `chromosome`, `reference` and `direction` (one of
#'   each per driver; direction 1 or -1). For each such chromosome the trend
#'   has, in place of its dosage and curvature terms, one step term: 1 for a
#'   karyotype whose copy number of that chromosome is on the favoured side
#'   of the reference, `direction * (copy number - reference) >= 1`, else 0.
#'   Its coefficient is in the dosage group, or has the prior N(0, 1) when
#'   the chromosome is also in `driver_chromosomes`. `trend$columns` names
#'   the columns. Not with `chromosome_effect = "gain_loss"`. Two time points
#'   only.
#' @param chromosome_effect Study build only (beyond_prior, variant C2).
#'   `"dosage_curvature"`, the default: the trend's dosage and curvature
#'   terms about the population's mean karyotype. `"gain_loss"`: for each
#'   chromosome a gain term `max(0, copy number - m)` and a loss term
#'   `max(0, m - copy number)` in their place, `m` being the chromosome's
#'   modal copy number among the domain's cells at the first time point
#'   (`trend$mode`; the lowest of tied ones). The gain coefficients take the
#'   dosage group and its scale (`trend$scales[["dosage"]]`), the loss
#'   coefficients the curvature group and its scale. `trend$columns` names
#'   the columns. Not with `driver_step`. Two time points only.
#' @param domain Study build only (beyond_prior, variant E2). `"neighbours"`,
#'   the default: the domain is the majors and their one-step neighbours.
#'   `"two_step"`: also the karyotypes two steps from the nearest major.
#'   `max_states` applies to that domain as it does to the default one: the
#'   share required of a major is raised until the domain fits. A state two
#'   steps away is not next to a major, so it has no balance prior: its
#'   initial abundance has the prior of its kind (seen at the first time
#'   point, seen only later, never seen). Two time points only.
#' @param domain_observed Study build only (beyond_prior, variant E3).
#'   `"drop"`, the default: observed karyotypes outside the domain are left
#'   out of the likelihood with their cells. `"residual"`: they are states of
#'   the domain, listed last, and their counts enter the likelihood; each has
#'   its own residual about the trend under the shared residual scale, and
#'   the initial-abundance prior of its kind (seen at the first time point,
#'   or only later). None is then left out (`dropped` is empty), and
#'   `max_states` applies to the domain with them. Two time points only.
#' @param major_residual_scale Study build only (beyond_prior, variant F1).
#'   `"shared"`, the default: one residual scale for all states.
#'   `"separate"`: the residuals of the majors have a scale of their own
#'   (`trend$scales[["residual_major"]]`), fitted like the shared one and
#'   with the same prior; `trend$scales[["residual"]]` is then the scale of
#'   the other states, which [predict()] also uses away from the domain. Two
#'   time points only.
#'
#' @return An `karst_sparse_joint_fit` object. `summary` has one row per
#'   domain karyotype, with its counts (`count_t0`, `count_t1`, ..., one
#'   column per time point fitted, named after the time points of the input,
#'   so `count_t0`, `count_t2` when `t1` was left out) and the counts the fit
#'   expects (`expected_t0`, ...; for the pairwise method, at a time point in
#'   between, those of the pair that ends there, `NA` for a state outside that
#'   pair's domain);
#'   `fitness_mean` is the net growth rate per unit of `dt`,
#'   and `relative_fitness` is that rate minus the count-weighted mean over
#'   the major karyotypes, with `relative_sd` its uncertainty.
#'   `diagnostics$domain_coverage` has one row per timepoint: `cells`,
#'   `cells_in_domain` and their ratio `fraction`, `karyotypes`,
#'   `major_candidates` (karyotypes with at least `major_frequency` of the cells at that
#'   time point and `major_count` cells over all time points), `majors` (major karyotypes seen
#'   at that timepoint), `shared` (karyotypes seen at another timepoint) and
#'   `median_distance_outside` (median distance from its cells outside the
#'   domain to the nearest major karyotype). For the pairwise and state-space
#'   methods it has two rows per pair of consecutive time points (`pair`), each
#'   against that pair's own domain; the state-space likelihood uses the union
#'   of these domains. With more than two timepoints,
#'   `diagnostics$times` are the times of the time points fitted and
#'   `diagnostics$dropped_samples` the time points left out. It has one row per
#'   time point left out (`sample`, its column in the input; `time`; and the
#'   coverage columns), and no rows when none was. For the pairwise and
#'   state-space methods its columns are `sample`, `time`, `timepoint`,
#'   `cells` and `uncovered`: the time point without a cell in its pair's domain,
#'   which is the time point itself, or a first or last time point next to it.
#'   Karyotypes seen only at time points left out and outside the domain of
#'   the fit to the others are in `dropped`, as observed karyotypes outside
#'   the domain; inside it they are states without counts.
#' @export
fit_sparse_joint <- function(counts,
                             dt = 1,
                             beta = 0.00005,
                             birth_rate = 1,
                             birth_rate_log_sd = 0.05,
                             major_frequency = 0.01,
                             major_count = 3,
                             max_states = 5000,
                             min_cn = 1,
                             max_cn = NULL,
                             shell_power = 0.85,
                             shell_sd = 0.5,
                             initial_frequency = c(mean = log(1e-5), sd = 3),
                             initial_state = c("balance", "free", "auto"),
                             auto_level = 1,
                             history = NULL,
                             balance_sd = 1,
                             balance_level = c("fixed", "free"),
                             balance_level_sd = 3,
                             calibration = sparse_joint_default_calibration,
                             control = list(eval.max = 200, iter.max = 100),
                             inner_control = list(maxit = 200, tol = 1e-10),
                             times = NULL,
                             series = c("anchored", "pairwise", "state_space"),
                             intermediate = c("majors", "all"),
                             intermediate_weight = NULL,
                             driver_chromosomes = NULL,  # driver_known: new argument
                             initial_centring = c("later", "none"),  # beyond_prior: new arguments, last
                             initial_prior_override = NULL,
                             history_combine = c("choose", "average"),
                             driver_step = NULL,
                             chromosome_effect = c("dosage_curvature", "gain_loss"),
                             domain = c("neighbours", "two_step"),
                             domain_observed = c("drop", "residual"),
                             major_residual_scale = c("shared", "separate")) {
  data <- if (inherits(counts, "karst_data")) {
    # A missegregation rate given explicitly replaces the one stored in the
    # data (fit_sparse_joint_rates() refits prepared data at each rate).
    if (!missing(beta)) {
      validate_beta(beta)
      counts$beta <- beta
    }
    counts
  } else if (is.null(times)) {
    prepare_karst_data(counts, dt = dt, beta = beta)
  } else {
    prepare_karst_data(counts, beta = beta, times = times)
  }
  # The rate used (fixed); the fits below that call this function again pass it on.
  beta <- data$beta
  validate_scalar(birth_rate, "birth_rate", lower = .Machine$double.eps)
  validate_scalar(birth_rate_log_sd, "birth_rate_log_sd", lower = .Machine$double.eps)
  validate_scalar(major_frequency, "major_frequency", lower = 0, upper = 1)
  validate_scalar(major_count, "major_count", lower = 2)
  validate_scalar(max_states, "max_states", lower = 1)
  validate_scalar(min_cn, "min_cn", lower = 0)
  validate_scalar(shell_power, "shell_power", lower = .Machine$double.eps)
  validate_scalar(shell_sd, "shell_sd", lower = .Machine$double.eps)
  if (!is.numeric(initial_frequency) || length(initial_frequency) != 2L ||
      any(!is.finite(initial_frequency)) || initial_frequency[[2L]] <= 0) {
    stop("`initial_frequency` must give a finite mean and a positive standard deviation.", call. = FALSE)
  }
  initial_state <- match.arg(initial_state)
  balance_level <- match.arg(balance_level)
  validate_scalar(balance_level_sd, "balance_level_sd", lower = .Machine$double.eps)
  validate_scalar(auto_level, "auto_level")
  # driver_known: checked once, before any fit; the fits below that call this
  # function again pass the checked, sorted indices on. NULL skips all of it.
  if (!is.null(driver_chromosomes)) {
    n_chr <- ncol(parse_karyotypes(rownames(data$counts)[1L]))
    if (!is.numeric(driver_chromosomes) || !length(driver_chromosomes) || anyNA(driver_chromosomes) ||
        any(!is.finite(driver_chromosomes)) || any(driver_chromosomes != round(driver_chromosomes)) ||
        any(driver_chromosomes < 1 | driver_chromosomes > n_chr) || anyDuplicated(driver_chromosomes)) {
      stop(sprintf("`driver_chromosomes` must be NULL or distinct whole numbers between 1 and %d (the chromosomes).",
                   n_chr), call. = FALSE)
    }
    if (ncol(data$counts) != 2L || identical(getOption("karst.sparse_joint_template"), "series")) {
      stop("`driver_chromosomes` is implemented for two time points only (the two-time-point template).",
           call. = FALSE)
    }
    driver_chromosomes <- sort(as.integer(driver_chromosomes))
  }
  # beyond_prior: the study's options. Each patch checks its option here, once
  # per call (the fits below that call this function again pass the checked
  # values on), and names it in `bp_set` when it is not at its default. An
  # option that is set is refused where it is not implemented (more than two
  # time points, the series template) or has not been checked (`"auto"`, a
  # free balance level). With every option at its default `bp_set` stays
  # empty and nothing is refused.
  bp_set <- character(0)
  # bp-B4
  initial_centring <- match.arg(initial_centring)
  if (initial_centring != "later") bp_set <- c(bp_set, "initial_centring")
  # bp-B7
  if (!is.null(initial_prior_override)) {
    initial_prior_override <- sparse_joint_validate_prior_override(initial_prior_override)
    bp_set <- c(bp_set, "initial_prior_override")
  }
  # bp-B8: there is something to average only with the balance prior and more
  # than one candidate history (the default candidates, or several values).
  history_combine <- match.arg(history_combine)
  if (history_combine != "choose") {
    bp_set <- c(bp_set, "history_combine")
    if (initial_state != "balance" || (!is.null(history) && length(history) < 2L)) {
      stop("`history_combine = \"average\"` needs the balance prior (`initial_state = \"balance\"`) and ",
           "candidate histories (`history` NULL or several values).", call. = FALSE)
    }
  }
  # bp-C1
  if (!is.null(driver_step)) {
    driver_step <- sparse_joint_validate_driver_step(driver_step, ncol(parse_karyotypes(rownames(data$counts)[1L])))
    bp_set <- c(bp_set, "driver_step")
  }
  # bp-C2: not with `driver_step`, which replaces the same two columns of its
  # chromosomes.
  chromosome_effect <- match.arg(chromosome_effect)
  if (chromosome_effect != "dosage_curvature") {
    bp_set <- c(bp_set, "chromosome_effect")
    if (!is.null(driver_step)) {
      stop("`driver_step` and `chromosome_effect = \"gain_loss\"` cannot be combined: both replace the dosage ",
           "and curvature terms of the driver chromosome (study build).", call. = FALSE)
    }
  }
  # bp-E2: the argument `domain` is the option (a word) down to the settings
  # of a single fit; after them the name is reused for the domain itself.
  domain <- match.arg(domain)
  if (domain != "neighbours") bp_set <- c(bp_set, "domain")
  # bp-E3
  domain_observed <- match.arg(domain_observed)
  if (domain_observed != "drop") bp_set <- c(bp_set, "domain_observed")
  # bp-F1
  major_residual_scale <- match.arg(major_residual_scale)
  if (major_residual_scale != "shared") bp_set <- c(bp_set, "major_residual_scale")
  if (length(bp_set)) {
    if (ncol(data$counts) != 2L || identical(getOption("karst.sparse_joint_template"), "series")) {
      stop(sprintf("%s: implemented for two time points only (the two-time-point template; study build).",
                   sparse_joint_bp_quote(bp_set)), call. = FALSE)
    }
    if (initial_state == "auto" || balance_level == "free") {
      stop(sprintf(paste0("%s: not available with `initial_state = \"auto\"` or `balance_level = \"free\"` ",
                          "(study build; not checked)."), sparse_joint_bp_quote(bp_set)), call. = FALSE)
    }
  }
  # The choice has been checked on two time points only (and the level is
  # implemented in the two-time-point template, which an internal option can
  # replace by the series template to check that both give the same fit).
  if (initial_state == "auto" &&
      (ncol(data$counts) != 2L || identical(getOption("karst.sparse_joint_template"), "series"))) {
    initial_state <- "balance"
  }
  if (initial_state == "auto") {
    arguments <- mget(names(formals(sys.function())), envir = environment())
    arguments$counts <- data
    # The level of the cloud, from a fit at the interval with a free level.
    check <- arguments
    check$initial_state <- "balance"
    check$balance_level <- "free"
    check$history <- data$dt
    started <- proc.time()[["elapsed"]]
    # A check fit whose posterior mode could not be found gives no level: the
    # balance is kept, as for a level that is not finite.
    first <- tryCatch(withCallingHandlers(do.call(fit_sparse_joint, check),
                                         karst_convergence_warning = function(w) invokeRestart("muffleWarning")),
                      karst_inner_failure = function(e) NULL)
    level <- if (is.null(first$diagnostics$balance_level)) NA_real_ else first$diagnostics$balance_level
    chosen <- if (is.finite(level) && level > auto_level) "free" else "balance"
    arguments$initial_state <- chosen
    fit <- do.call(fit_sparse_joint, arguments)
    fit$diagnostics$initial_state_check <- data.frame(
      level = level,
      level_sd = if (is.null(first$diagnostics$balance_level_sd)) NA_real_ else first$diagnostics$balance_level_sd,
      threshold = auto_level, chosen = chosen,
      check_convergence = if (is.null(first)) NA_integer_ else first$diagnostics$convergence,
      stringsAsFactors = FALSE)
    fit$diagnostics$seconds <- proc.time()[["elapsed"]] - started
    return(fit)
  }
  intermediate <- match.arg(intermediate)
  series <- match.arg(series)
  if (!is.null(intermediate_weight)) {
    validate_scalar(intermediate_weight, "intermediate_weight", lower = .Machine$double.eps, upper = 1)
  }
  calibration <- sparse_joint_validate_calibration(calibration)
  if (is.null(history)) {
    history <- if (initial_state == "balance") sparse_joint_history_candidates(data$dt, birth_rate) else data$dt
  }
  if (!is.numeric(history) || !length(history)) stop("`history` must be one or more positive times.", call. = FALSE)
  for (h in history) validate_scalar(h, "history", lower = .Machine$double.eps)
  # Without the balance prior the history does not enter the model.
  if (initial_state == "free") history <- history[[1L]]
  validate_scalar(balance_sd, "balance_sd", lower = .Machine$double.eps)
  counts <- data$counts
  observed_cn <- parse_karyotypes(rownames(counts))
  if (is.null(max_cn)) max_cn <- max(observed_cn) + 1L
  validate_scalar(max_cn, "max_cn", lower = min_cn)
  if (any(observed_cn < min_cn | observed_cn > max_cn)) {
    stop("Observed karyotypes must lie within the copy-number bounds.", call. = FALSE)
  }
  if (any(colSums(counts) <= 0)) {
    stop(if (ncol(counts) == 2L) "Both timepoints need at least one cell." else "Every timepoint needs at least one cell.",
         call. = FALSE)
  }
  # Checked once, before any candidate history is fitted: a first or last
  # time point with no cell next to a major karyotype leaves nothing to fit.
  n_input <- ncol(counts)
  # The pairwise and state-space methods: every pair of consecutive time points
  # with its own domain, each time point with a cell in it. Time points are left out
  # until that holds (sparse_joint_pair_left_out()).
  other_method <- n_input > 2L && series != "anchored"
  if (other_method) {
    pairs <- sparse_joint_pair_left_out(counts, major_frequency, major_count, max_states,
                                        as.integer(min_cn), as.integer(max_cn))
    left_out <- pairs$left_out
    if (length(left_out)) {
      # `uncovered`: the time point without a cell in its pair's domain, the left
      # out one itself or a first or last time point next to it.
      detail <- data.frame(sample = left_out, time = karst_data_times(data)[left_out],
                           timepoint = colnames(counts)[left_out], cells = colSums(counts)[left_out],
                           uncovered = pairs$uncovered, stringsAsFactors = FALSE)
      reason <- paste("a pair of consecutive time points had a time point with no cell in its domain",
                      "(the time point itself, or a first or last time point next to it)")
    } else {
      coverage <- sparse_joint_check_pair_coverage(counts, major_frequency, major_count, max_states,
                                                   as.integer(min_cn), as.integer(max_cn))
    }
  } else {
    # bp-E2, bp-E3: the coverage is that of the domain the fit will use.
    coverage <- sparse_joint_check_coverage(counts, major_frequency, major_count, max_states,
                                            as.integer(min_cn), as.integer(max_cn),
                                            sparse_joint_major_columns(data, list(intermediate = intermediate)),
                                            required = c(1L, n_input),
                                            steps = if (domain == "two_step") 2L else 1L,
                                            observed_inside = domain_observed == "residual")
    # Anchored: a time point in between with no cell on the states it counts for
    # is left out (see sparse_joint_uncounted_samples()), and the rest fitted.
    left_out <- sparse_joint_uncounted_samples(coverage, intermediate)
    if (length(left_out)) {
      detail <- cbind(data.frame(sample = left_out, time = karst_data_times(data)[left_out]),
                      coverage[left_out, , drop = FALSE])
      reason <- sprintf("no cell on the %s", if (intermediate == "majors") "major karyotypes" else "model domain")
    }
  }
  if (length(left_out)) {
    dropped_samples <- detail
    rownames(dropped_samples) <- NULL
    warning(warningCondition(
      sprintf(paste0("Left out %d of %d time points (%s): %s. Such a time point carries no information ",
                     "under the model; see diagnostics$dropped_samples."),
              length(left_out), n_input, paste(colnames(counts)[left_out], collapse = ", "), reason),
      class = "karst_samples_left_out_warning", call = NULL))
    arguments <- mget(names(formals(sys.function())), envir = environment())
    arguments$counts <- sparse_joint_keep_samples(data, setdiff(seq_len(n_input), left_out))
    fit <- do.call(fit_sparse_joint, arguments)
    fit$diagnostics$dropped_samples <- dropped_samples
    # The input as given, for as_alfak(): alfak picks its karyotypes from
    # every time point.
    fit$input <- data
    # Karyotypes seen only at the time points left out, and outside the domain
    # of the fit to the others, were observed all the same: predict() places
    # them at the observed level, as observed karyotypes outside the domain,
    # not on the trend of karyotypes never seen. Inside that domain they are
    # states without counts, as the likelihood treats them.
    only_left_out <- setdiff(rownames(data$counts), c(rownames(arguments$counts$counts), fit$summary$karyotype))
    if (length(only_left_out)) {
      fit$dropped <- c(fit$dropped, only_left_out)
      fit$diagnostics$dropped_karyotypes <- length(fit$dropped)
      fit$diagnostics$dropped_cells <- fit$diagnostics$dropped_cells + sum(data$counts[only_left_out, ])
    }
    return(fit)
  }
  # With intermediate time points for the majors only, their weight: the inverse of
  # the majors' dispersion in a first fit (at the shortest history), at most 1.
  dispersion <- NA_real_
  if (ncol(counts) > 2L && intermediate == "majors" && series == "anchored") {
    if (is.null(intermediate_weight)) {
      arguments <- mget(names(formals(sys.function())), envir = environment())
      arguments$counts <- data
      arguments$history <- min(history)
      arguments$intermediate_weight <- 1
      # A first fit whose posterior mode could not be found gives no
      # dispersion: the weight is then 1, as for a dispersion that is not
      # finite.
      first <- tryCatch(withCallingHandlers(do.call(fit_sparse_joint, arguments),
                                            karst_convergence_warning = function(w) invokeRestart("muffleWarning")),
                        karst_inner_failure = function(e) NULL)
      dispersion <- if (is.null(first)) NA_real_ else sparse_joint_intermediate_dispersion(first)
      intermediate_weight <- if (is.finite(dispersion)) 1 / max(1, dispersion) else 1
    }
    validate_scalar(intermediate_weight, "intermediate_weight", lower = .Machine$double.eps, upper = 1)
  }
  # bp-B8: with `history_combine = "average"` also when the default
  # candidates are one (an interval of 3000 divisions or more).
  if (length(history) > 1L || history_combine == "average") {
    # Candidate histories differ only in the means of the balance prior, so
    # their marginal likelihoods compare directly: fit at each, keep the best.
    started <- proc.time()[["elapsed"]]
    arguments <- mget(names(formals(sys.function())), envir = environment())
    arguments$counts <- data
    # bp-B8: each candidate is a plain fit at one history; the averaging is
    # done here, over them. ("choose" already without the option.)
    arguments$history_combine <- "choose"
    # Only the chosen candidate's convergence is warned about. A candidate
    # whose posterior mode could not be found (karst_inner_failure) has no
    # result and is not chosen.
    fits <- lapply(history, function(h) {
      arguments$history <- h
      tryCatch(withCallingHandlers(do.call(fit_sparse_joint, arguments),
                                   karst_convergence_warning = function(w) invokeRestart("muffleWarning")),
               karst_inner_failure = function(e) e)
    })
    failed <- vapply(fits, inherits, logical(1), what = "karst_inner_failure")
    diagnostic <- function(name) vapply(fits, function(f) if (inherits(f, "karst_inner_failure")) NA_real_ else
      f$diagnostics[[name]], numeric(1))
    objective <- diagnostic("objective")
    posterior_objective <- diagnostic("posterior_objective")
    convergence <- diagnostic("convergence")
    # Compared on the objective at the posterior mode each candidate's fit
    # reports, which can differ from nlminb's objective (validation/
    # sparse_joint/history_choice); only candidates whose scale optimisation
    # gave a finite objective take part.
    chosen <- sparse_joint_choose_candidate(ifelse(is.finite(objective), posterior_objective, NA_real_),
                                            convergence)
    if (is.na(chosen)) {
      candidates <- paste(format(history), collapse = ", ")
      if (all(failed)) {
        stop(errorCondition(sprintf(paste0("No candidate history (%s) could be used: the posterior mode at the ",
                                           "fitted scales could not be found at any."), candidates),
                            class = "karst_inner_failure", call = NULL))
      }
      if (any(failed)) {
        stop(sprintf(paste0("No candidate history (%s) could be used: the posterior mode at the fitted scales ",
                            "could not be found at %d, and the scale optimisation failed at the others. ",
                            "Give `history` to fit one of the others."),
                     candidates, sum(failed)), call. = FALSE)
      }
      stop(sprintf(paste0("No candidate history (%s) has a finite marginal likelihood: the scale optimisation ",
                          "failed at each. Give `history` to fit one of them."), candidates), call. = FALSE)
    }
    fit <- fits[[chosen]]
    fit$diagnostics$history_profile <- data.frame(history = history, objective = objective,
                                                  posterior_objective = posterior_objective,
                                                  convergence = convergence)
    # Only when a candidate failed, or had its posterior mode found from the
    # initial latent values alone, so that other fits stay as they were.
    if (any(failed)) fit$diagnostics$history_profile$inner_failure <- failed
    restart <- vapply(fits, function(f) {
      if (inherits(f, "karst_inner_failure") || is.null(f$diagnostics$posterior_restart)) NA_real_ else
        f$diagnostics$posterior_restart
    }, numeric(1))
    if (any(!is.na(restart))) fit$diagnostics$history_profile$posterior_restart <- restart
    if (balance_level == "free" && initial_state == "balance") {
      fit$diagnostics$history_profile$balance_level <- vapply(fits, function(f) {
        if (inherits(f, "karst_inner_failure") || is.null(f$diagnostics$balance_level)) NA_real_ else
          f$diagnostics$balance_level
      }, numeric(1))
    }
    if (is.finite(dispersion)) fit$diagnostics$intermediate_dispersion <- dispersion
    # bp-B8: the fit is the chosen candidate's, as with "choose". Added to it:
    # the weights (also a column of the history profile), the candidates' fits
    # and the averaged summary (`history_average`), and the option in its
    # settings, by which predict() averages.
    if (history_combine == "average") {
      compared <- ifelse(is.finite(objective), posterior_objective, NA_real_)
      weight <- sparse_joint_history_weights(compared)
      fit$diagnostics$history_profile$weight <- weight
      fit$settings$history_combine <- history_combine
      fit$history_average <- sparse_joint_history_average(fits, weight, history, is.finite(compared), chosen)
    }
    fit$diagnostics$seconds <- proc.time()[["elapsed"]] - started
    sparse_joint_convergence_warning(fit$diagnostics$optimisation)
    return(fit)
  }
  started <- proc.time()[["elapsed"]]

  settings <- list(birth_rate = birth_rate, birth_rate_log_sd = birth_rate_log_sd,
                   major_frequency = major_frequency, major_count = major_count, max_states = max_states,
                   min_cn = as.integer(min_cn), max_cn = as.integer(max_cn), shell_power = shell_power,
                   shell_sd = shell_sd, initial_frequency = initial_frequency, initial_state = initial_state,
                   history = history, balance_sd = balance_sd, calibration = calibration,
                   inner_control = inner_control)
  # Only when asked for, so that other fits stay as they were.
  if (balance_level == "free" && initial_state == "balance") {
    settings$balance_level <- balance_level
    settings$balance_level_sd <- balance_level_sd
  }
  # driver_known: stored only when given, so that other fits stay as they
  # were; sparse_joint_problem() reads it, in the fit and in every rebuild.
  if (!is.null(driver_chromosomes)) settings$driver_chromosomes <- driver_chromosomes
  # beyond_prior: the study's options, each stored only when it is not at its
  # default, so that other fits stay as they were (one line per patch).
  if (initial_centring != "later") settings$initial_centring <- initial_centring
  if (!is.null(initial_prior_override)) settings$initial_prior_override <- initial_prior_override
  if (!is.null(driver_step)) settings$driver_step <- driver_step
  if (chromosome_effect != "dosage_curvature") settings$chromosome_effect <- chromosome_effect
  if (domain != "neighbours") settings$domain <- domain
  if (domain_observed != "drop") settings$domain_observed <- domain_observed
  if (major_residual_scale != "shared") settings$major_residual_scale <- major_residual_scale
  # W3.1 probes (scratch copy only): the session option `karst.probe`, a list, stored only when set.
  if (!is.null(getOption("karst.probe"))) settings$probe <- getOption("karst.probe")
  # Only with more than two time points, so that two-time-point fits stay as they were.
  if (ncol(data$counts) > 2L && series == "anchored") {
    settings$intermediate <- intermediate
    if (intermediate == "majors") settings$intermediate_weight <- intermediate_weight
  } else if (ncol(data$counts) > 2L) {
    settings$series <- series
    # Internal options of the evaluation (validation/sparse_joint/series_methods).
    if (series == "pairwise") settings$pair_history <- getOption("karst.pair_history", "age")
    if (series == "state_space") settings$drift <- getOption("karst.state_space_drift")
  }
  # Internal: fit two timepoints with the template for more, to check that it
  # gives the same fit.
  if (identical(getOption("karst.sparse_joint_template"), "series")) settings$template <- "series"
  problem <- sparse_joint_problem(data, settings)
  # bp-E2: from here on `domain` is the domain, no longer the option.
  domain <- problem$domain
  n <- length(domain$labels)
  kernel <- problem$kernel
  total <- problem$total
  centre <- problem$centre
  design <- problem$design
  scale_names <- if (is.null(problem$scale_names)) c("dosage", "curvature", "interaction", "residual") else
    problem$scale_names
  tmb_data <- problem$tmb_data
  parameters <- problem$parameters
  free_scale <- problem$free_scale
  map <- problem$map
  random <- problem$random
  objective <- TMB::MakeADFun(tmb_data, parameters, map = map, random = random, DLL = "karst",
                              silent = TRUE, inner.control = inner_control)
  latent_names <- names(objective$env$par)[objective$env$random]
  labels <- sparse_joint_latent_labels(
    latent_names,
    states = data.frame(karyotype = domain$labels, cells = apply(domain$y, 1L, paste, collapse = " -> "),
                        major = seq_len(n) <= domain$n_major, stringsAsFactors = FALSE),
    state_index = sparse_joint_latent_states(problem, latent_names)
  )
  optimum <- if (is.null(problem$scale_bounds)) {
    sparse_joint_optimise_scales(objective, control, labels = labels)
  } else {
    sparse_joint_optimise_scales(objective, control, lower = problem$scale_bounds$lower,
                                 upper = problem$scale_bounds$upper, labels = labels)
  }
  # Uncertainty is conditional on the fitted scales: the marginal likelihood
  # is often flat in a scale.
  solver <- sparse_joint_posterior(objective, tmb_data, parameters, map, random, optimum$par, inner_control)
  g_index <- which(solver$names == "g")
  g_hat <- cbind(solver$mode[g_index], sqrt(solver$variance(g_index)))
  coef_hat <- cbind(solver$mode[solver$names == "coef"])
  coef_covariance <- sparse_joint_coef_covariance(solver)
  # Scales not free keep their values (the prior mean, or a fixed drift).
  log_scale <- parameters$log_scale
  log_scale[free_scale] <- optimum$par
  scale <- stats::setNames(exp(log_scale), scale_names)

  self <- 2 * exp(kernel$log_self) - 1
  n_time <- ncol(domain$y)
  # Named after the time points of the input (t0, t1, ...), also when some
  # were left out: count_t0 and count_t2 when t1 was.
  timepoint <- if (is.null(colnames(data$counts))) paste0("t", seq_len(n_time) - 1L) else colnames(data$counts)
  summary <- cbind(
    data.frame(karyotype = domain$labels, stringsAsFactors = FALSE),
    stats::setNames(as.data.frame(domain$y), paste0("count_", timepoint)),
    stats::setNames(as.data.frame(solver$expected), paste0("expected_", timepoint)),
    data.frame(major = seq_len(n) <= domain$n_major,
               shell = sparse_joint_major_distance(domain$karyotypes, domain$major)),
    sparse_joint_fitness_columns(self, g_hat[, 1L], g_hat[, 2L])
  )
  # Relative to the count-weighted mean fitness of the majors.
  relative <- sparse_joint_relative(solver, g_index, summary$fitness_mean,
                                    summary$log_birth_sd, ifelse(summary$major, total, 0))
  summary$relative_fitness <- relative$mean
  # Observed: a cell the likelihood uses (see sparse_joint_used_counts()).
  observed <- rowSums(problem$used) > 0
  summary$relative_sd <- sparse_joint_calibrate(relative$sd, relative$mean, summary$shell, birth_rate, calibration,
                                                observed = observed)
  summary$relative_sd_model <- relative$sd
  observed_level <- sparse_joint_observed_level(summary, observed)
  level_index <- which(solver$names == "balance_level")
  fit <- structure(list(
    data = data,
    summary = summary,
    dropped = domain$dropped,
    # What rebuilding the posterior needs: see sparse_joint_rebuild().
    settings = settings,
    posterior = c(sparse_joint_fill_latent(parameters, map, solver$mode, solver$names, random),
                  list(log_scale = log_scale)),
    trend = list(coefficients = coef_hat[, 1L], covariance = coef_covariance, centre = centre,
                 major = domain$major, shell_power = shell_power, scales = scale,
                 observed_level = observed_level, reference = relative$reference,
                 calibration = calibration, birth_rate = birth_rate),
    diagnostics = list(
      convergence = optimum$convergence, message = optimum$message, objective = optimum$objective,
      # The objective at the posterior mode this fit reports; candidate
      # histories are compared on it.
      posterior_objective = solver$value,
      optimisation = optimum$check,
      finite_uncertainty = all(is.finite(g_hat[, 2L])) && all(is.finite(relative$sd)),
      n_states = n, n_major = domain$n_major, n_edges = length(kernel$from),
      dropped_karyotypes = length(domain$dropped), dropped_cells = domain$dropped_cells,
      domain_coverage = coverage,
      birth_rate = birth_rate, fitted_birth_rate = exp(coef_hat[1L, 1L]),
      initial_state = initial_state, history = history,
      # Log factor of the fed abundances over the balance, and its posterior sd.
      balance_level = if (length(level_index)) solver$mode[[level_index]] else NULL,
      balance_level_sd = if (length(level_index)) sqrt(solver$variance(level_index)) else NULL,
      min_cn = as.integer(min_cn), max_cn = as.integer(max_cn),
      seconds = proc.time()[["elapsed"]] - started
    )
  ), class = "karst_sparse_joint_fit")
  if (n_time > 2L) {
    if (!is.null(settings$series)) {
      fit$diagnostics$series <- settings$series
      if (settings$series == "pairwise") fit$diagnostics$pair_history <- settings$pair_history
      if (settings$series == "state_space") fit$diagnostics$drift <- scale[["drift"]]
    }
    fit$diagnostics$times <- karst_data_times(data)
    # None left out here; a caller that left time points out replaces it. The
    # columns are those it would have (see the left-out time points above).
    fit$diagnostics$dropped_samples <- if (is.null(settings$series)) {
      cbind(data.frame(sample = integer(0), time = numeric(0)), coverage[0L, ])
    } else {
      data.frame(sample = integer(0), time = numeric(0), timepoint = character(0), cells = numeric(0),
                 uncovered = character(0), stringsAsFactors = FALSE)
    }
  }
  if (!is.null(settings$intermediate_weight)) fit$diagnostics$intermediate_weight <- settings$intermediate_weight
  # bp-C1, bp-C2: what the columns of the design are, when it is not the
  # default one, and for "gain_loss" the modal copy numbers it is built on.
  if (!is.null(settings$driver_step) || !is.null(settings$chromosome_effect)) {
    fit$trend$columns <- sparse_joint_design_columns(ncol(domain$karyotypes), design$group, settings$driver_step,
                                                     settings$chromosome_effect)
  }
  if (!is.null(problem$mode)) fit$trend$mode <- problem$mode
  # bp-B7: how many karyotypes were listed and how many of them are states of
  # the domain (only with the option).
  if (!is.null(settings$initial_prior_override)) {
    fit$diagnostics$initial_prior_override <- c(listed = nrow(settings$initial_prior_override),
                                                in_domain = sum(problem$zeta_override))
  }
  if (is.finite(dispersion)) fit$diagnostics$intermediate_dispersion <- dispersion
  # Only when the posterior mode was found from the initial latent values
  # alone (sparse_joint_inner_mode()): the objective at that mode.
  if (!is.null(solver$restart)) fit$diagnostics$posterior_restart <- solver$restart
  sparse_joint_convergence_warning(fit$diagnostics$optimisation)
  fit
}

#' Predict fitness from a sparse joint fit
#'
#' Karyotypes inside the fitted domain return their posterior. An observed
#' karyotype that was left out of the domain is placed at the level of the
#' observed, non-major karyotypes inside it. Any other karyotype is predicted
#' from the trend: chromosome dosage and curvature around the population's
#' mean karyotype, and distance to the nearest major karyotype, with the
#' residual scale as additional uncertainty.
#'
#' @param object An `karst_sparse_joint_fit`.
#' @param karyotypes Character labels (or a factor of them) or an integer
#'   matrix of karyotypes. Labels are rewritten as the fit writes them, without
#'   leading zeros (`"2.03"` is `"2.3"`), and are returned that way.
#' @param ... Unused.
#' @param history_combine Study build only (beyond_prior, variant B8). `NULL`,
#'   the default: as the fit was made. `"choose"`: the prediction of the
#'   chosen history. `"average"`: the weighted average over the candidate
#'   histories of a fit made with `history_combine = "average"`; means are
#'   weighted means, standard deviations those of the mixture, and `conf_low`
#'   and `conf_high` weighted means of the candidates' bounds.
#'
#' @return Data frame with `karyotype`, `fitness_mean` (net growth rate per
#'   unit of `dt`), `fitness_sd`, `conf_low`, `conf_high`, `relative_fitness`,
#'   `relative_sd`, `relative_sd_model`, `shell` and `in_domain`.
#'   `relative_fitness` is fitness minus the count-weighted mean fitness of
#'   the major karyotypes, which is what two time points identify. `relative_sd`
#'   is its calibrated uncertainty and `relative_sd_model` the model's own;
#'   see [fit_sparse_joint()]. Neither includes the uncertainty of the
#'   baseline birth rate, which is common to all karyotypes.
#' @export
predict.karst_sparse_joint_fit <- function(object, karyotypes, ..., history_combine = NULL) {
  if (is.factor(karyotypes)) karyotypes <- as.character(karyotypes)
  labels <- if (is.character(karyotypes)) canonical_karyotype_labels(karyotypes) else
    format_karyotypes(as.matrix(karyotypes))
  # Each karyotype once; repeated ones take the same row.
  if (anyDuplicated(labels)) {
    unique_labels <- unique(labels)
    # bp-B8: `history_combine` passed on (NULL by default, as before).
    out <- predict.karst_sparse_joint_fit(object, unique_labels,
                                          history_combine = history_combine)[match(labels, unique_labels), , drop = FALSE]
    rownames(out) <- NULL
    return(out)
  }
  # bp-B8: the prediction of each candidate history, averaged with the fit's
  # weights (sparse_joint_average_tables()). Without the option in the fit's
  # settings and with `history_combine` NULL, nothing here runs.
  combine <- if (is.null(history_combine)) object$settings$history_combine else
    match.arg(history_combine, c("choose", "average"))
  if (identical(combine, "average")) {
    average <- object$history_average
    if (is.null(average)) {
      stop("This fit holds no candidate histories to average; fit it with `history_combine = \"average\"`.",
           call. = FALSE)
    }
    tables <- lapply(average$fits, function(candidate) {
      candidate$data <- object$data
      predict.karst_sparse_joint_fit(candidate, labels, history_combine = "choose")
    })
    return(sparse_joint_average_tables(
      tables, average$weight, means = c("fitness_mean", "conf_low", "conf_high", "relative_fitness"),
      sds = c(fitness_sd = "fitness_mean", relative_sd = "relative_fitness", relative_sd_model = "relative_fitness")))
  }
  inside <- match(labels, object$summary$karyotype)
  out <- data.frame(karyotype = labels, fitness_mean = NA_real_, fitness_sd = NA_real_,
                    conf_low = NA_real_, conf_high = NA_real_, relative_fitness = NA_real_,
                    relative_sd = NA_real_, relative_sd_model = NA_real_, shell = NA_real_,
                    in_domain = !is.na(inside), stringsAsFactors = FALSE)
  columns <- c("fitness_mean", "fitness_sd", "conf_low", "conf_high", "relative_fitness", "relative_sd",
               "relative_sd_model", "shell")
  out[!is.na(inside), columns] <- object$summary[inside[!is.na(inside)], columns]
  outside <- which(is.na(inside))
  if (length(outside)) {
    trend <- object$trend
    cn <- parse_karyotypes(labels[outside])
    # bp-C1, bp-C2: the design of the fit (`driver_step`, `chromosome_effect`
    # and `trend$mode` are NULL without the options).
    design <- sparse_joint_design(cn, trend$centre, trend$major, trend$shell_power,
                                  driver_step = object$settings$driver_step,
                                  chromosome_effect = object$settings$chromosome_effect, mode = trend$mode)$design
    log_birth <- as.numeric(design %*% trend$coefficients)
    log_birth_sd <- sqrt(rowSums((design %*% trend$covariance) * design) + trend$scales[["residual"]]^2)
    left_out <- labels[outside] %in% object$dropped & !is.null(trend$observed_level)
    if (any(left_out)) {
      log_birth[left_out] <- trend$observed_level[["log_birth"]]
      log_birth_sd[left_out] <- trend$observed_level[["sd"]]
    }
    self <- 2 * sparse_joint_self_probability(cn, object$data$beta) - 1
    fitness <- sparse_joint_fitness_columns(self, log_birth, log_birth_sd)
    out[outside, c("fitness_mean", "fitness_sd", "conf_low", "conf_high")] <-
      fitness[c("fitness_mean", "fitness_sd", "conf_low", "conf_high")]
    relative <- sparse_joint_relative_outside(trend$reference, fitness$fitness_mean, log_birth_sd, design)
    level <- sparse_joint_relative_outside(trend$reference, fitness$fitness_mean, log_birth_sd)
    out$relative_fitness[outside] <- relative$mean
    out$relative_sd_model[outside] <- ifelse(left_out, level$sd, relative$sd)
    out$shell[outside] <- sparse_joint_major_distance(cn, trend$major)
    # Observed karyotypes left out of the domain count as observed; the rest
    # are predicted from the trend and were seen at no time point.
    out$relative_sd[outside] <- sparse_joint_calibrate(out$relative_sd_model[outside], relative$mean,
                                                       out$shell[outside], trend$birth_rate, trend$calibration,
                                                       observed = left_out)
  }
  out
}

#' @export
print.karst_sparse_joint_fit <- function(x, ...) {
  d <- x$diagnostics
  cat("<karst_sparse_joint_fit>\n")
  cat("  states:", d$n_states, "(", d$n_major, "major )\n")
  cat("  observed karyotypes outside the domain:", d$dropped_karyotypes, "(", d$dropped_cells, "cells )\n")
  if (!is.null(d$domain_coverage)) cat("  cells in the domain:", sparse_joint_format_coverage(d$domain_coverage), "\n")
  if (!is.null(d$initial_state)) {
    check <- d$initial_state_check
    cat("  initial state:", d$initial_state,
        if (!is.null(check)) sprintf("(chosen by \"auto\": cloud level %.2f, threshold %.2f)", check$level, check$threshold),
        "\n")
  }
  cat("  baseline birth rate:", d$birth_rate, " convergence:", d$convergence, "\n")
  invisible(x)
}
