# One KARST fit of step 1: the benchmark's KARST call plus the arguments of a configuration, and a
# light extract of the fit. Adapted from the driver study's R/dl_karst_fit.R (read only there).
#
# Changes from dl_karst_fit():
#  - the arguments come from the task row (text), not from dl_karst_method(); the oracle B7 builds its
#    frame from the data set's truth and is checked against the hash in the task row;
#  - every argument name is checked against fit_sparse_joint()'s formals before the fit, so that a
#    library without a variant's patch stops with a clear message instead of an "unused argument";
#  - the extract also works for fits whose design differs from the default (C1, C2) and keeps the
#    small fields of settings, diagnostics and trend that W1.1's options add (`settings_small`,
#    `diagnostics_extra`, `trend_extra`), so that nothing a variant reports is lost;
#  - the prediction keeps any extra columns predict() returns; for G1 data sets a second prediction on
#    the base data set's scored rows (`prediction_base`);
#  - the seed key is the task's own key (no path), the stage "fit_sparse_joint" as in the benchmark.
# The caller sources repro.R first (rc_task_init, rc_set_seed, rc_task_info).

bp_small <- function(x, limit = 5000L) {
  if (is.null(x) || is.function(x) || is.environment(x)) return(NULL)
  if (is.atomic(x)) return(if (length(x) <= limit) x else NULL)
  if (is.data.frame(x)) return(if (nrow(x) <= limit && ncol(x) <= 60L) x else NULL)
  if (is.list(x)) {
    out <- lapply(x, bp_small, limit = limit)
    out <- out[!vapply(out, is.null, TRUE)]
    return(if (length(out)) out else NULL)
  }
  NULL
}

bp_karst_extract <- function(fit) {
  summary <- fit$summary
  trend <- fit$trend
  diagnostics <- fit$diagnostics
  settings <- fit$settings
  karyotypes <- do.call(rbind, lapply(strsplit(summary$karyotype, ".", fixed = TRUE), as.integer))
  n_chr <- ncol(karyotypes)
  coefficients <- as.numeric(trend$coefficients)
  drivers <- settings$driver_chromosomes
  # The trend at each state. lib_bp: from the fit's own design, whatever the variant (C1 step column, C2 gain/loss
  # columns): design %*% coefficients, and the coefficient table from fit$trend$columns (name, term, chromosome, group)
  # (W1.1, coordinator message). Older builds (lib_known): the default design (intercept, dosage, curvature, shell).
  design <- tryCatch(utils::getFromNamespace("sparse_joint_fit_design", "karst")(fit), error = function(e) NULL)
  if (is.list(design) && !is.matrix(design) && !is.null(design$design)) design <- design$design
  names_c <- names(trend$coefficients)
  se <- if (identical(dim(trend$covariance), rep(length(coefficients), 2L))) sqrt(diag(trend$covariance)) else rep(NA_real_, length(coefficients))
  trend_value <- rep(NA_real_, nrow(summary)); table <- NULL; design_source <- "none"
  if (is.matrix(design) && nrow(design) == nrow(summary) && ncol(design) == length(coefficients)) {
    trend_value <- as.numeric(design %*% coefficients); design_source <- "karst:::sparse_joint_fit_design"
    cols <- trend$columns
    if (is.data.frame(cols) && nrow(cols) == length(coefficients)) {
      table <- cbind(cols, estimate = coefficients, se = se)                 # C1, C2: fit$trend$columns (name, term, chromosome, group)
    } else if (length(coefficients) == 2L * n_chr + 2L && is.null(settings$driver_step) && is.null(settings$chromosome_effect)) {
      # the default design (A0, A1 and every variant that keeps it): `trend$columns` exists only for C1 and C2, so the labels are the driver
      # study's: intercept, dosage and curvature per chromosome, the shell term; group 1 dosage, 2 curvature, 3 the driver chromosomes of A1, 4 shell
      chr <- seq_len(n_chr)
      table <- data.frame(name = c("intercept", paste0("dosage_chr", chr), paste0("curvature_chr", chr), "shell"),
                          term = c("intercept", rep("dosage", n_chr), rep("curvature", n_chr), "shell"),
                          chromosome = c(NA_integer_, chr, chr, NA_integer_),
                          group = c(0L, rep(1L, n_chr), rep(2L, n_chr), 4L), stringsAsFactors = FALSE)
      table$group[table$chromosome %in% drivers] <- 3L
      table$estimate <- coefficients; table$se <- se
    } else {   # no labels known for this design: keep the numbers (the states are still stored); flagged by the missing `term` column
      table <- data.frame(name = if (length(names_c) == length(coefficients)) names_c else paste0("coef", seq_along(coefficients)), estimate = coefficients, se = se, stringsAsFactors = FALSE)
    }
  } else if (length(coefficients) == 2L * n_chr + 2L && is.null(settings$driver_step) &&
             (is.null(settings$chromosome_effect) || identical(settings$chromosome_effect, "dosage_curvature"))) {
    chr <- seq_len(n_chr)
    table <- data.frame(name = c("intercept", paste0("dosage_chr", chr), paste0("curvature_chr", chr), "shell"),
                        term = c("intercept", rep("dosage", n_chr), rep("curvature", n_chr), "shell"),
                        chromosome = c(NA_integer_, chr, chr, NA_integer_),
                        group = c(0L, rep(1L, n_chr), rep(2L, n_chr), 4L), stringsAsFactors = FALSE)
    table$group[table$chromosome %in% drivers] <- 3L
    table$estimate <- coefficients; table$se <- se
    dx <- sweep(karyotypes, 2L, trend$centre, "-")
    trend_value <- as.numeric(coefficients[[1L]] + dx %*% coefficients[1L + seq_len(n_chr)] +
                                dx^2 %*% coefficients[1L + n_chr + seq_len(n_chr)] +
                                coefficients[[2L * n_chr + 2L]] * summary$shell^trend$shell_power)
    design_source <- "default design recomputed"
  } else {
    table <- data.frame(name = if (length(names_c) == length(coefficients)) names_c else paste0("coef", seq_along(coefficients)), estimate = coefficients, se = se, stringsAsFactors = FALSE)
  }
  standard <- design_source != "none"
  count_columns <- grep("^(count|expected)_", names(summary), value = TRUE)
  keep <- intersect(c("karyotype", "major", "shell", count_columns), names(summary))
  states <- cbind(summary[keep],
                  data.frame(log_birth = summary$log_birth_mean, log_birth_sd = summary$log_birth_sd, trend = trend_value,
                             residual = summary$log_birth_mean - trend_value,
                             self = summary$fitness_mean / exp(summary$log_birth_mean), fitness_mean = summary$fitness_mean,
                             relative_fitness = summary$relative_fitness, relative_sd = summary$relative_sd,
                             relative_sd_model = summary$relative_sd_model))
  extra_state_columns <- setdiff(names(summary), c(keep, "log_birth_mean", "log_birth_sd", "fitness_mean", "relative_fitness", "relative_sd", "relative_sd_model"))
  if (length(extra_state_columns)) states <- cbind(states, summary[extra_state_columns])
  rownames(states) <- NULL
  # B8: the averaged per-state table (fit$history_average$summary). `states` then holds the AVERAGED fitness columns
  # (what B8 predicts; the chosen history's values are kept as *_chosen), `history` stays the history rule B chose.
  avg <- fit$history_average$summary
  states_average <- NULL
  if (is.data.frame(avg) && "karyotype" %in% names(avg)) {
    states_average <- avg
    idx <- match(states$karyotype, avg$karyotype)
    for (col in intersect(c("fitness_mean", "relative_fitness", "relative_sd", "relative_sd_model"), names(avg))) {
      states[[paste0(col, "_chosen")]] <- states[[col]]
      states[[col]] <- ifelse(is.na(idx), states[[col]], avg[[col]][idx])
    }
  }
  known <- c("scales", "convergence", "message", "optimisation", "objective", "posterior_objective", "posterior_restart",
             "finite_uncertainty", "n_states", "n_major", "n_edges", "dropped_cells", "domain_coverage", "initial_state",
             "history", "history_profile", "birth_rate", "fitted_birth_rate", "seconds")
  list(
    extract_version = 2L, design = design_source,
    driver_chromosomes = drivers, scales = trend$scales, log_scale = fit$posterior$log_scale,
    coefficients = table, centre = trend$centre, shell_power = trend$shell_power, states = states,
    convergence = diagnostics$convergence, message = diagnostics$message, optimisation = diagnostics$optimisation,
    objective = diagnostics$objective, posterior_objective = diagnostics$posterior_objective,
    posterior_restart = diagnostics$posterior_restart, finite_uncertainty = diagnostics$finite_uncertainty,
    n_states = diagnostics$n_states, n_major = diagnostics$n_major, n_edges = diagnostics$n_edges,
    dropped = fit$dropped, dropped_cells = diagnostics$dropped_cells, observed_level = trend$observed_level,
    reference_fitness = trend$reference$fitness, domain_coverage = diagnostics$domain_coverage,
    initial_state = diagnostics$initial_state, history = diagnostics$history, history_profile = diagnostics$history_profile,
    birth_rate = diagnostics$birth_rate, fitted_birth_rate = diagnostics$fitted_birth_rate, fit_seconds = diagnostics$seconds,
    states_average = if (!is.null(states_average) && nrow(states_average) <= 20000L) states_average else NULL,
    settings_small = bp_small(settings[setdiff(names(settings), c("counts", "data"))]),
    diagnostics_extra = bp_small(diagnostics[setdiff(names(diagnostics), known)]),
    trend_names = names(trend),
    trend_extra = bp_small(trend[setdiff(names(trend), c("coefficients", "covariance", "centre", "scales", "shell_power",
                                                         "observed_level", "reference"))])
  )
}

# Names of the arguments `args` that fit_sparse_joint() of the loaded karst does not have.
bp_missing_arguments <- function(args) setdiff(names(args), names(formals(karst::fit_sparse_joint)))

# One fit. `task`: one row of the task table (task_key, args, oracle, oracle_sha256, config, dataset_id).
# Returns the result list: status, detail, prediction, seconds, extract, extract_error, task, build,
# args, oracle, and (G1) prediction_base.
bp_karst_fit <- function(dataset, task, nodes = dataset$nodes, keep_fit = FALSE, study = bp_study_dir()) {
  for (f in c("rc_task_init", "rc_set_seed", "rc_task_info")) {
    if (!exists(f, mode = "function")) stop("benchmark_rc's repro.R is not loaded (", f, "() is missing): the fit would not be seeded.", call. = FALSE)
  }
  args <- bp_args_unpack(task$args_hex)
  missing <- bp_missing_arguments(args)
  if (length(missing)) {
    stop("The karst on the library path (", find.package("karst"), ") has no argument ", paste(missing, collapse = ", "),
         " in fit_sparse_joint(): this is not the study build lib_bp for configuration ", task$config, ".", call. = FALSE)
  }
  oracle <- if (is.na(task$oracle)) "" else task$oracle
  if (grepl("b7", oracle, fixed = TRUE)) {   # "b7" (present states) or "b7b" (plus every absent domain state)
    # the frame was written on the Mac (R/bp_tasks.R bp_oracle_file); it is read unchanged and the SHA-256 of the FILE is checked (bp_sha256: digest, openssl or
    # sha256sum/shasum, whichever the image has). Nothing is recomputed here.
    path <- file.path(study, task$oracle_file)
    if (!file.exists(path)) stop("The oracle frame file is missing: ", path, call. = FALSE)
    got <- bp_sha256(path)
    if (!identical(got, task$oracle_sha256)) stop("The oracle frame file ", task$oracle_file, " does not have the SHA-256 of the task table (", got, ").", call. = FALSE)
    frame <- readRDS(path)
    args$initial_prior_override <- frame
  }
  counts <- dataset$counts
  storage.mode(counts) <- "integer"
  call_args <- list(counts, dt = dataset$interval, beta = dataset$beta, birth_rate = 1, min_cn = 1L, max_cn = 8L)
  for (nm in names(args)) call_args[[nm]] <- args[[nm]]
  started <- proc.time()[["elapsed"]]
  rc_task_init(task$task_key)
  fit <- NULL
  result <- tryCatch({
    rc_set_seed("fit_sparse_joint")
    fit <- do.call(karst::fit_sparse_joint, call_args)
    standard <- c("karyotype", "relative_fitness", "relative_sd", "relative_sd_model", "shell")
    pred_of <- function(karyotypes) {
      p <- stats::predict(fit, karyotypes)
      out <- data.frame(karyotype = p$karyotype, fitness = p$relative_fitness, fitness_sd = p$relative_sd,
                        model_sd = p$relative_sd_model, shell = p$shell, stringsAsFactors = FALSE)
      # every other column of predict() (fitness_mean, conf_low, conf_high, and what a variant adds, e.g. the
      # averaged and the chosen estimate of B8) is kept with the prefix "predict_"
      extra <- setdiff(names(p), standard)
      if (length(extra)) {
        e <- as.data.frame(p[extra], stringsAsFactors = FALSE); names(e) <- paste0("predict_", extra)
        out <- cbind(out, e)
      }
      out
    }
    diagnostics <- fit$diagnostics
    # E1 (prediction only): rule R1 on the full fit, for A0, A1 and X3 (W1.3's requirement); B8: also the chosen history's.
    e1 <- NULL
    if (task$variant %in% c("A0", "A1", "X3")) {
      e1 <- tryCatch(bp_e1_r1(fit, nodes$karyotype), error = function(e) structure(list(error = conditionMessage(e)), class = "bp_e1_error"))
    }
    choose <- NULL
    if (identical(args$history_combine, "average")) {
      choose <- tryCatch({ p <- stats::predict(fit, nodes$karyotype, history_combine = "choose")
        data.frame(karyotype = p$karyotype, fitness = p$relative_fitness, fitness_sd = p$relative_sd, stringsAsFactors = FALSE) },
        error = function(e) NULL)
    }
    list(status = "ok", prediction_e1 = e1, prediction_choose = choose,
         detail = sprintf("states=%d major=%d dropped=%d convergence=%d finite_sd=%s birth=%.2f",
                          diagnostics$n_states, diagnostics$n_major, diagnostics$dropped_karyotypes, diagnostics$convergence,
                          diagnostics$finite_uncertainty, diagnostics$fitted_birth_rate),
         prediction = pred_of(nodes$karyotype),
         prediction_base = if (!is.null(dataset$base_nodes)) pred_of(dataset$base_nodes$karyotype) else NULL)
  }, error = function(e) {
    # As the benchmark's stt_run_method(): running out of memory is not a result of the method (the
    # task fails without a file) unless this is the top memory tier (RC_FINAL_MEMORY = 1).
    if (grepl("cannot allocate|memory exhausted|bad_alloc", conditionMessage(e)) && Sys.getenv("RC_FINAL_MEMORY") != "1") stop(e)
    list(status = "failed", prediction = NULL, prediction_base = NULL, detail = conditionMessage(e))
  })
  result$seconds <- proc.time()[["elapsed"]] - started
  result["extract"] <- list(NULL)
  result["extract_error"] <- list(NULL)
  if (identical(result$status, "ok")) {
    extract <- tryCatch(bp_karst_extract(fit), error = function(e) e)
    if (inherits(extract, "error")) {
      result$extract_error <- conditionMessage(extract)
      warning("bp_karst_extract() failed for ", dataset$dataset_id, ": ", conditionMessage(extract), call. = FALSE)
    } else result$extract <- extract
  }
  result$task <- suppressWarnings(rc_task_info())[c("task_key", "task_seed", "stages")]
  result$args <- args[setdiff(names(args), "initial_prior_override")]
  result$oracle <- oracle
  result$build <- list(path = find.package("karst"), version = as.character(utils::packageVersion("karst")))
  if (isTRUE(keep_fit)) result["fit"] <- list(fit)
  result
}
