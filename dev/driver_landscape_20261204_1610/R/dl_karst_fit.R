# KARST fits of the driver-landscape study: the benchmark's KARST call, plus a
# light extract of the fit (work package W1.1, step 6; G0 points 3 and 6d).
#
# dl_karst_fit() repeats what benchmark_rc's stt_run_method() ->
# stt_method_karst_sparse_joint() do
# (benchmark/benchmark_rc/Code/rc/own/benchmark/sparse_two_timepoint/methods.R):
# the same rc_task_init() key `own_fit|dataset_id|type|minobs|beta|arguments`,
# the same seed stage "fit_sparse_joint", the same call of
# karst::fit_sparse_joint() and predict(), the same prediction data frame,
# detail string and handling of errors. The benchmark's wrapper throws the fit
# away; this one keeps what metric M3 needs (dl_karst_extract()).
#
# The caller (the task runner) must, before calling dl_karst_fit():
#   - put the library of the build first on .libPaths(): lib_base for the
#     default fit, lib_known for the "driver known" fit;
#   - source benchmark_rc's Code/common/repro.R (rc_task_init(), rc_set_seed(),
#     rc_task_info()). dl_karst_fit() stops if it is not loaded: the
#     benchmark's own wrapper would then fit unseeded without an error (G0).
# Nothing here reads RC_TASK_SEED; do not set it.
#
# Methods:
#   dl_karst_method()                    KARST default, the benchmark's
#                                        karst_sparse_joint_balance
#   dl_karst_method(driver_chromosomes)  "driver known": the same call with
#                                        `driver_chromosomes` in the arguments,
#                                        so that they enter the task key
#   dl_driver_chromosomes(dataset)       the driver chromosomes of a driver
#                                        data set, sorted (1 or 3 integers)

# The benchmark's method list of the KARST fit. With `driver_chromosomes`
# NULL it is identical to stt_config()$methods$karst_sparse_joint_balance
# (checked by I3); otherwise the sorted indices are added to `arguments`.
dl_karst_method <- function(driver_chromosomes = NULL) {
  arguments <- list(initial_state = "balance")
  if (!is.null(driver_chromosomes)) {
    if (!is.numeric(driver_chromosomes) || !length(driver_chromosomes) || anyNA(driver_chromosomes) ||
        any(driver_chromosomes != round(driver_chromosomes)) || anyDuplicated(driver_chromosomes)) {
      stop("`driver_chromosomes` must be NULL or distinct whole numbers.", call. = FALSE)
    }
    arguments$driver_chromosomes <- sort(as.integer(driver_chromosomes))
  }
  list(type = "karst_sparse_joint", birth_rate = 1, min_cn = 1L, max_cn = 8L, arguments = arguments)
}

# The driver chromosomes of a driver data set (role "driver"): `driver$chr`,
# sorted. A control has no "driver known" fit (plan section 6).
dl_driver_chromosomes <- function(dataset) {
  if (!identical(dataset$role, "driver") || identical(dataset$driver$shape, "none") || !length(dataset$driver$chr)) {
    stop("Data set ", dataset$dataset_id, " is not a driver data set: it has no \"driver known\" fit.", call. = FALSE)
  }
  sort(as.integer(dataset$driver$chr))
}

# The task key of a fit, exactly as stt_run_method() builds it.
dl_karst_task_key <- function(dataset, method) {
  paste("own_fit", dataset$dataset_id, method$type, if (is.null(method$minobs)) "-" else method$minobs,
        format(dataset$beta, digits = 15), paste(deparse(method$arguments), collapse = ""), sep = "|")
}

# One KARST fit of a data set. Returns a list:
#   status, detail, prediction, seconds   as stt_run_method() returns them
#     (prediction: karyotype, fitness, fitness_sd, model_sd, shell; one row per
#     row of `nodes`; NULL and status "failed" when the fit stopped with an error)
#   extract        dl_karst_extract() of the fit (NULL for a failed fit)
#   extract_error  NULL, or the message of an error while extracting
#   task           task_key, task_seed, stages (from rc_task_info(), after the fit)
#   build          path and version of the karst package used, and whether it
#                  has the argument `driver_chromosomes` (the study build)
#   method         the method list used
#   fit            the whole fit, only with keep_fit = TRUE (gates I1 and I2)
dl_karst_fit <- function(dataset, nodes = dataset$nodes, method = dl_karst_method(), keep_fit = FALSE) {
  for (f in c("rc_task_init", "rc_set_seed", "rc_task_info")) {
    if (!exists(f, mode = "function")) {
      stop("benchmark_rc's Code/common/repro.R is not loaded (", f, "() is missing): the fit would not be seeded.",
           call. = FALSE)
    }
  }
  if (!identical(method$type, "karst_sparse_joint")) stop("dl_karst_fit() runs the method type karst_sparse_joint only.", call. = FALSE)
  if (is.null(nodes$karyotype)) stop("`nodes` needs a column `karyotype`.", call. = FALSE)
  has_argument <- "driver_chromosomes" %in% names(formals(karst::fit_sparse_joint))
  if (!is.null(method$arguments$driver_chromosomes) && !has_argument) {
    stop("The karst on the library path (", find.package("karst"), ") is not the study build: ",
         "fit_sparse_joint() has no argument `driver_chromosomes`. Put lib_known first.", call. = FALSE)
  }
  started <- proc.time()[["elapsed"]]
  rc_task_init(dl_karst_task_key(dataset, method))
  fit <- NULL
  result <- tryCatch({
    # From here to `prediction`: stt_method_karst_sparse_joint(), word for word.
    counts <- dataset$counts
    storage.mode(counts) <- "integer"
    rc_set_seed("fit_sparse_joint")
    fit <- do.call(karst::fit_sparse_joint, c(
      list(counts, dt = dataset$interval, beta = dataset$beta, birth_rate = method$birth_rate,
           min_cn = method$min_cn, max_cn = method$max_cn),
      method$arguments
    ))
    prediction <- stats::predict(fit, nodes$karyotype)
    diagnostics <- fit$diagnostics
    list(status = "ok",
         detail = sprintf("states=%d major=%d dropped=%d convergence=%d finite_sd=%s birth=%.2f",
                          diagnostics$n_states, diagnostics$n_major, diagnostics$dropped_karyotypes,
                          diagnostics$convergence, diagnostics$finite_uncertainty, diagnostics$fitted_birth_rate),
         prediction = data.frame(karyotype = prediction$karyotype, fitness = prediction$relative_fitness,
                                 fitness_sd = prediction$relative_sd, model_sd = prediction$relative_sd_model,
                                 shell = prediction$shell, stringsAsFactors = FALSE))
  }, error = function(e) {
    # As stt_run_method(): running out of memory is not a result of the method
    # (the task fails without a file) unless this is the top memory tier.
    if (grepl("cannot allocate|memory exhausted|bad_alloc", conditionMessage(e)) && Sys.getenv("RC_FINAL_MEMORY") != "1") stop(e)
    list(status = "failed", prediction = NULL, detail = conditionMessage(e))
  })
  result$seconds <- proc.time()[["elapsed"]] - started
  # Everything below is the study's addition; the four elements above are the
  # benchmark's.
  result["extract"] <- list(NULL)
  result["extract_error"] <- list(NULL)
  if (identical(result$status, "ok")) {
    extract <- tryCatch(dl_karst_extract(fit), error = function(e) e)
    if (inherits(extract, "error")) {
      result$extract_error <- conditionMessage(extract)
      warning("dl_karst_extract() failed for ", dataset$dataset_id, ": ", conditionMessage(extract), call. = FALSE)
    } else {
      result$extract <- extract
    }
  }
  # (rc_task_info() reads /proc/cpuinfo, which warns where there is none.)
  result$task <- suppressWarnings(rc_task_info())[c("task_key", "task_seed", "stages")]
  result$build <- list(path = find.package("karst"), version = as.character(utils::packageVersion("karst")),
                       driver_argument = has_argument)
  result$method <- method
  if (isTRUE(keep_fit)) result["fit"] <- list(fit)
  result
}

# Names, terms, chromosomes and groups of the trend coefficients of a
# two-time-point fit with `n_chr` chromosomes, in the order of the design
# (karst's sparse_joint_design()): the intercept, one dosage coefficient per
# chromosome, one curvature coefficient per chromosome, the shell term.
# Groups: 0 intercept, 1 dosage, 2 curvature, 4 shell; in a "driver known" fit
# the dosage and curvature coefficients of `driver_chromosomes` are in group 3.
dl_karst_coefficient_table <- function(n_chr, driver_chromosomes = NULL) {
  chr <- seq_len(n_chr)
  out <- data.frame(
    name = c("intercept", paste0("dosage_chr", chr), paste0("curvature_chr", chr), "shell"),
    term = c("intercept", rep("dosage", n_chr), rep("curvature", n_chr), "shell"),
    chromosome = c(NA_integer_, chr, chr, NA_integer_),
    group = c(0L, rep(1L, n_chr), rep(2L, n_chr), 4L),
    stringsAsFactors = FALSE)
  out$group[out$chromosome %in% driver_chromosomes] <- 3L
  out
}

# What metric M3 and the convergence record need from a fit
# (class karst_sparse_joint_fit, two time points).
#
#   scales        dosage, curvature, interaction, residual (sd of the priors;
#                 "interaction" is the fixed scale of group 3: 0.01 and unused
#                 in a default fit, 1 in a "driver known" fit)
#   coefficients  one row per trend coefficient: name, term, chromosome,
#                 group, estimate (posterior mode) and se (posterior sd given
#                 the fitted scales, from fit$trend$covariance)
#   centre, shell_power   what the trend's covariates are measured from
#   states        one row per state of the fitted domain: karyotype, major,
#                 shell, counts, expected counts, and
#                   log_birth     posterior mode of the log birth rate g
#                   trend         the trend at that state: design row x coefficients
#                   residual      log_birth - trend
#                   self          2 P_ii - 1, so that fitness_mean = self * exp(log_birth)
#                 `relative_fitness` = fitness_mean - reference is what
#                 predict() returns for a state of the domain.
#   convergence, message, optimisation   the fit's own check of its scale
#                 optimisation (status, stage, reasons, min_eigen,
#                 projected_gradient, flat_direction, ...)
#   the rest      sizes of the domain, the history chosen and its profile,
#                 objectives, the karyotypes left out of the domain (`dropped`;
#                 predict() places them at `observed_level`)
dl_karst_extract <- function(fit) {
  summary <- fit$summary
  trend <- fit$trend
  diagnostics <- fit$diagnostics
  karyotypes <- do.call(rbind, lapply(strsplit(summary$karyotype, ".", fixed = TRUE), as.integer))
  n_chr <- ncol(karyotypes)
  coefficients <- as.numeric(trend$coefficients)
  if (length(coefficients) != 2L * n_chr + 2L || !identical(dim(trend$covariance), rep(length(coefficients), 2L))) {
    stop("The trend does not have an intercept, a dosage and a curvature coefficient per chromosome, and a shell term.",
         call. = FALSE)
  }
  drivers <- fit$settings$driver_chromosomes
  table <- dl_karst_coefficient_table(n_chr, drivers)
  table$estimate <- coefficients
  table$se <- sqrt(diag(trend$covariance))
  # The trend at each state, from the fit's own covariates: copy numbers about
  # `centre`, their squares, and the distance to the nearest major (`shell`)
  # to the power `shell_power`. I3 checks it against the model's own report.
  dx <- sweep(karyotypes, 2L, trend$centre, "-")
  trend_value <- as.numeric(coefficients[[1L]] + dx %*% coefficients[1L + seq_len(n_chr)] +
                              dx^2 %*% coefficients[1L + n_chr + seq_len(n_chr)] +
                              coefficients[[2L * n_chr + 2L]] * summary$shell^trend$shell_power)
  count_columns <- grep("^(count|expected)_", names(summary), value = TRUE)
  states <- cbind(
    summary[c("karyotype", "major", "shell", count_columns)],
    data.frame(log_birth = summary$log_birth_mean, log_birth_sd = summary$log_birth_sd,
               trend = trend_value, residual = summary$log_birth_mean - trend_value,
               self = summary$fitness_mean / exp(summary$log_birth_mean),
               fitness_mean = summary$fitness_mean, relative_fitness = summary$relative_fitness,
               relative_sd = summary$relative_sd, relative_sd_model = summary$relative_sd_model)
  )
  rownames(states) <- NULL
  list(
    extract_version = 1L,
    driver_chromosomes = drivers,
    scales = trend$scales,
    log_scale = fit$posterior$log_scale,
    coefficients = table,
    centre = trend$centre,
    shell_power = trend$shell_power,
    states = states,
    convergence = diagnostics$convergence,
    message = diagnostics$message,
    optimisation = diagnostics$optimisation,
    objective = diagnostics$objective,
    posterior_objective = diagnostics$posterior_objective,
    posterior_restart = diagnostics$posterior_restart,
    finite_uncertainty = diagnostics$finite_uncertainty,
    n_states = diagnostics$n_states,
    n_major = diagnostics$n_major,
    n_edges = diagnostics$n_edges,
    dropped = fit$dropped,
    dropped_cells = diagnostics$dropped_cells,
    observed_level = trend$observed_level,
    reference_fitness = trend$reference$fitness,
    domain_coverage = diagnostics$domain_coverage,
    initial_state = diagnostics$initial_state,
    history = diagnostics$history,
    history_profile = diagnostics$history_profile,
    birth_rate = diagnostics$birth_rate,
    fitted_birth_rate = diagnostics$fitted_birth_rate,
    fit_seconds = diagnostics$seconds
  )
}
