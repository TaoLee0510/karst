# W1.1 gates I1, I2 and I3: the comparisons, from the files that
# checks/w11_run.sh wrote. Loads no karst.
#
#   Rscript checks/w11_compare.R
#
# Writes checks/out/w11/gates.txt (the verdict of each gate with its numbers)
# and the tables i1.tsv, i2.tsv, i2_structure.tsv, i3.tsv, sanity.tsv,
# sanity_predictions.tsv.

source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "w11_common.R"))
w11_setup(NULL)
tol_abs <- 1e-10
tol_rel <- 1e-8
tol_i2 <- 1e-8

# Whether every finite number of `a` is within abs 1e-10 or rel 1e-8 of `b`
# (same shape, same non-finite values).
within_tolerance <- function(a, b) {
  a <- as.numeric(unlist(a)); b <- as.numeric(unlist(b))
  if (length(a) != length(b)) return(FALSE)
  fa <- is.finite(a); fb <- is.finite(b)
  if (any(fa != fb) || !identical(a[!fa], b[!fb])) return(FALSE)
  d <- abs(a[fa] - b[fb])
  all(d <= tol_abs | d <= tol_rel * pmax(abs(a[fa]), abs(b[fb])))
}
numeric_columns <- function(df) df[vapply(df, is.numeric, logical(1))]
without_seconds <- function(fit) {
  fit$diagnostics$seconds <- NULL
  fit
}
write_table <- function(x, name) {
  utils::write.table(x, file.path(w11_out, name), sep = "\t", quote = FALSE, row.names = FALSE, na = "NA")
}
have <- function(...) file.exists(file.path(w11_out, ...))

ids <- w11_ids()
driver_ids <- w11_driver_ids()
lines <- c("W1.1 gates of the \"driver known\" patch (brief W1.1; plan section 6)",
           sprintf("Compared at %s", format(Sys.time(), "%Y-%m-%d %H:%M:%S")), "")

# ---- I1: option unset, lib_known against lib_base ---------------------------

i1 <- do.call(rbind, lapply(ids, function(id) {
  if (!have("base_unset", paste0(id, ".rds")) || !have("known_unset", paste0(id, ".rds"))) return(NULL)
  b <- w11_read("base_unset", paste0(id, ".rds"))
  k <- w11_read("known_unset", paste0(id, ".rds"))
  fb <- b$wrapper$fit
  fk <- k$wrapper$fit
  # Every element of the fit (rc_compare() of benchmark_rc: abs 1e-10 or rel
  # 1e-8; names, classes and discrete values equal; `seconds` skipped).
  whole <- rc_compare(fb, fk, tol_abs = tol_abs, tol_rel = tol_rel)
  prediction <- rc_compare(b$full_prediction, k$full_prediction, tol_abs = tol_abs, tol_rel = tol_rel)
  data.frame(
    dataset_id = id, done = TRUE,
    states = nrow(fb$summary), nodes = nrow(b$full_prediction),
    build_base = basename(dirname(b$wrapper$build$path)), build_known = basename(dirname(k$wrapper$build$path)),
    same_key = identical(b$wrapper$task, k$wrapper$task),
    summary_rows_equal = identical(fb$summary$karyotype, fk$summary$karyotype),
    summary_max_abs = w11_max_abs(numeric_columns(fb$summary), numeric_columns(fk$summary)),
    summary_within = within_tolerance(numeric_columns(fb$summary), numeric_columns(fk$summary)),
    scales_max_abs = w11_max_abs(fb$trend$scales, fk$trend$scales),
    scales_within = within_tolerance(fb$trend$scales, fk$trend$scales),
    coefficients_max_abs = w11_max_abs(fb$trend$coefficients, fk$trend$coefficients),
    coefficients_within = within_tolerance(fb$trend$coefficients, fk$trend$coefficients),
    covariance_max_abs = w11_max_abs(fb$trend$covariance, fk$trend$covariance),
    prediction_rows_equal = identical(b$full_prediction$karyotype, k$full_prediction$karyotype) &&
      identical(b$full_prediction$in_domain, k$full_prediction$in_domain),
    prediction_max_abs = w11_max_abs(numeric_columns(b$full_prediction), numeric_columns(k$full_prediction)),
    prediction_within = within_tolerance(numeric_columns(b$full_prediction), numeric_columns(k$full_prediction)),
    whole_fit_differences = nrow(whole), prediction_differences = nrow(prediction),
    identical_fit = identical(without_seconds(fb), without_seconds(fk)),
    identical_prediction = identical(b$full_prediction, k$full_prediction),
    identical_settings_names = identical(names(fb$settings), names(fk$settings)),
    convergence = fb$diagnostics$convergence, history = fb$diagnostics$history,
    stringsAsFactors = FALSE)
}))
if (is.null(i1)) i1 <- data.frame(done = logical(0))
i1_done <- nrow(i1) == 10L
i1_pass <- i1_done && all(i1$same_key, i1$summary_rows_equal, i1$summary_within, i1$scales_within,
                          i1$coefficients_within, i1$prediction_rows_equal, i1$prediction_within,
                          i1$whole_fit_differences == 0L, i1$prediction_differences == 0L,
                          i1$build_base == "lib_base", i1$build_known == "lib_known")
write_table(i1, "i1.tsv")
lines <- c(lines, sprintf("I1  %s  option unset: lib_known against lib_base on %d of 10 pilot data sets",
                          if (i1_pass) "PASS" else if (!i1_done) "INCOMPLETE" else "FAIL", sum(i1$done)))
if (any(i1$done)) {
  d <- i1[i1$done, ]
  lines <- c(lines,
    sprintf("    largest absolute difference: summary %.3g, scales %.3g, trend coefficients %.3g, trend covariance %.3g, predictions on the scored karyotypes %.3g",
            max(d$summary_max_abs), max(d$scales_max_abs), max(d$coefficients_max_abs), max(d$covariance_max_abs),
            max(d$prediction_max_abs)),
    sprintf("    whole fit object (every element but `seconds`): %d differences beyond abs 1e-10 or rel 1e-8; identical() in %d of %d",
            sum(d$whole_fit_differences), sum(d$identical_fit), nrow(d)),
    sprintf("    predict() on the scored karyotypes (all 10 columns): identical() in %d of %d; %d to %d scored karyotypes, %d to %d states",
            sum(d$identical_prediction), nrow(d), min(d$nodes), max(d$nodes), min(d$states), max(d$states)),
    sprintf("    same task key and seeds in both builds: %d of %d", sum(d$same_key), nrow(d)), "")
}

# ---- I3: the study wrapper against the benchmark's stt_run_method() ----------

i3 <- do.call(rbind, lapply(ids, function(id) {
  if (!have("base_unset", paste0(id, ".rds"))) return(NULL)
  b <- w11_read("base_unset", paste0(id, ".rds"))
  w <- b$wrapper
  pilot <- readRDS(file.path(w11_study, "results", "pilot", "fits", paste0(id, "__karst_sparse_joint_balance.rds")))
  e <- w$extract
  data.frame(
    dataset_id = id, done = TRUE,
    method_identical = isTRUE(b$method_identical),
    prediction_identical = identical(w$prediction, b$bench$prediction),
    status_detail_identical = identical(w[c("status", "detail")], b$bench[c("status", "detail")]),
    task_identical = identical(w$task, b$bench_task),
    task_key = w$task$task_key,
    pilot_prediction_identical = identical(w$prediction, pilot$prediction),
    pilot_detail_identical = identical(w$detail, pilot$detail),
    rows = nrow(w$prediction),
    # The extract: the trend against the template's own report at the stored
    # mode, trend + residual against the log birth mode, groups against the
    # rebuilt problem, standard errors against the fit's covariance.
    extract_ok = is.null(w$extract_error) && !is.null(e),
    trend_vs_report = max(abs(e$states$trend - b$rebuild$trend)),
    split_vs_log_birth = max(abs(e$states$trend + e$states$residual - w$fit$summary$log_birth_mean)),
    groups_equal = identical(e$coefficients$group, b$rebuild$coef_group),
    se_equal = identical(e$coefficients$se, sqrt(diag(w$fit$trend$covariance))),
    rebuild_gradient = b$rebuild$gradient,
    stringsAsFactors = FALSE)
}))
if (is.null(i3)) i3 <- data.frame(done = logical(0))
i3_done <- nrow(i3) == 10L
i3_pass <- i3_done && all(i3$method_identical, i3$prediction_identical, i3$status_detail_identical, i3$task_identical,
                          i3$pilot_prediction_identical, i3$pilot_detail_identical, i3$extract_ok,
                          i3$trend_vs_report <= 1e-12, i3$split_vs_log_birth <= 1e-12, i3$groups_equal, i3$se_equal)
write_table(i3, "i3.tsv")
lines <- c(lines, sprintf("I3  %s  dl_karst_fit() against stt_run_method() (lib_base, option unset) on %d of 10 pilot data sets",
                          if (i3_pass) "PASS" else if (!i3_done) "INCOMPLETE" else "FAIL", sum(i3$done)))
if (any(i3$done)) {
  d <- i3[i3$done, ]
  lines <- c(lines,
    sprintf("    predictions identical() to stt_run_method()'s in the same process: %d of %d; status and detail: %d; task key, seed and stage seed: %d",
            sum(d$prediction_identical), nrow(d), sum(d$status_detail_identical), sum(d$task_identical)),
    sprintf("    predictions identical() to the pilot's saved stt_run_method() results (W0.5, other processes): %d of %d",
            sum(d$pilot_prediction_identical), nrow(d)),
    sprintf("    dl_karst_method() identical() to the benchmark's karst_sparse_joint_balance: %d of %d", sum(d$method_identical), nrow(d)),
    sprintf("    extract: trend against the template's report, largest difference %.3g; trend + residual against the log birth mode %.3g; groups and standard errors equal in %d and %d of %d",
            max(d$trend_vs_report), max(d$split_vs_log_birth), sum(d$groups_equal), sum(d$se_equal), nrow(d)), "")
}

# ---- I2: option set, the objective of both builds at the same points ---------

n_chr <- 22L
i2_rows <- list()
structure_rows <- list()
for (id in driver_ids) {
  if (!have("objective", paste0(id, "__lib_base.rds")) || !have("objective", paste0(id, "__lib_known.rds"))) next
  base <- w11_read("objective", paste0(id, "__lib_base.rds"))
  known <- w11_read("objective", paste0(id, "__lib_known.rds"))
  points <- w11_read("objective", paste0(id, "__points.rds"))
  fit <- w11_read("base_unset", paste0(id, ".rds"))$wrapper$fit
  bp <- base$variants$base$problem
  # The design's columns of chromosome c, computed here from the fitted
  # domain alone: copy number minus the count-weighted mean, and its square.
  karyotypes <- do.call(rbind, lapply(strsplit(fit$summary$karyotype, ".", fixed = TRUE), as.integer))
  total <- fit$summary$count_t0 + fit$summary$count_t1
  centre <- colSums(karyotypes * total) / sum(total)
  for (variant in c("unset", "drivers", "three")) {
    kv <- known$variants[[variant]]
    kp <- kv$problem
    chromosomes <- switch(variant, unset = integer(0), drivers = known$drivers, three = known$three)
    dosage_at <- 1L + chromosomes
    curvature_at <- 1L + n_chr + chromosomes
    expected_group <- bp$tmb_data$coef_group
    expected_group[c(dosage_at, curvature_at)] <- 3L
    columns_are_the_chromosomes <- all(vapply(seq_along(chromosomes), function(i) {
      x <- karyotypes[, chromosomes[i]] - centre[chromosomes[i]]
      max(abs(kp$tmb_data$design[, dosage_at[i]] - x)) <= 1e-12 &&
        max(abs(kp$tmb_data$design[, curvature_at[i]] - x^2)) <= 1e-12
    }, logical(1)))
    other_data <- setdiff(names(bp$tmb_data), "coef_group")
    expected_log_scale <- bp$parameters$log_scale
    if (length(chromosomes)) expected_log_scale[3L] <- 0
    structure_rows[[length(structure_rows) + 1L]] <- data.frame(
      dataset_id = id, variant = variant, chromosomes = paste(chromosomes, collapse = ","),
      group_as_expected = identical(kp$tmb_data$coef_group, expected_group),
      moved_columns = sum(kp$tmb_data$coef_group != bp$tmb_data$coef_group),
      columns_are_the_chromosomes = columns_are_the_chromosomes,
      other_data_identical = identical(names(kp$tmb_data), names(bp$tmb_data)) &&
        identical(kp$tmb_data[other_data], bp$tmb_data[other_data]),
      parameters_identical_but_log_scale = identical(kp$parameters[names(kp$parameters) != "log_scale"],
                                                     bp$parameters[names(bp$parameters) != "log_scale"]),
      log_scale_as_expected = identical(kp$parameters$log_scale, expected_log_scale),
      fixed_log_scale_3 = kp$parameters$log_scale[3L],
      map_identical = identical(kp$map, bp$map), random_identical = identical(kp$random, bp$random),
      free_scale_identical = identical(kp$free_scale, bp$free_scale) && identical(kp$free_scale, c(TRUE, TRUE, FALSE, TRUE)),
      par_names_identical = identical(kv$par_names, base$variants$base$par_names),
      stringsAsFactors = FALSE)
    for (point in names(points)) {
      p <- points[[point]]
      coef <- unname(p[names(p) == "coef"])
      free <- unname(p[names(p) == "log_scale"])           # dosage, curvature, residual
      sigma_dosage <- exp(free[[1L]])
      sigma_curvature <- exp(free[[2L]])
      # By hand: for each moved coefficient, -log N(coef; 0, 1) + log N(coef; 0, sigma of its original group).
      hand_coef <- sum(-stats::dnorm(coef[dosage_at], 0, 1, log = TRUE) + stats::dnorm(coef[dosage_at], 0, sigma_dosage, log = TRUE)) +
        sum(-stats::dnorm(coef[curvature_at], 0, 1, log = TRUE) + stats::dnorm(coef[curvature_at], 0, sigma_curvature, log = TRUE))
      # By hand: the prior density of the fixed log scale of group 3, at 0 in
      # place of its default (the template adds it for every log scale).
      prior_mean <- bp$tmb_data$log_scale_prior_mean[[3L]]
      prior_sd <- bp$tmb_data$log_scale_prior_sd[[3L]]
      hand_scale <- if (length(chromosomes)) {
        -stats::dnorm(0, prior_mean, prior_sd, log = TRUE) +
          stats::dnorm(bp$parameters$log_scale[[3L]], prior_mean, prior_sd, log = TRUE)
      } else 0
      observed <- kv$value[[point]] - base$variants$base$value[[point]]
      observed_double <- kv$value_double[[point]] - base$variants$base$value_double[[point]]
      i2_rows[[length(i2_rows) + 1L]] <- data.frame(
        dataset_id = id, variant = variant, chromosomes = paste(chromosomes, collapse = ","), point = point,
        states = nrow(fit$summary),
        objective_base = base$variants$base$value[[point]], objective_known = kv$value[[point]],
        observed = observed, hand_coefficients = hand_coef, hand_scale_prior = hand_scale,
        expected = hand_coef + hand_scale, error = observed - (hand_coef + hand_scale),
        error_double = observed_double - (hand_coef + hand_scale),
        tape_vs_double_base = base$variants$base$value[[point]] - base$variants$base$value_double[[point]],
        sigma_dosage = sigma_dosage, sigma_curvature = sigma_curvature,
        moved_coefficients = paste(signif(coef[c(dosage_at, curvature_at)], 4), collapse = ","),
        stringsAsFactors = FALSE)
    }
  }
}
i2 <- do.call(rbind, i2_rows)
i2_structure <- do.call(rbind, structure_rows)
i2_done <- !is.null(i2) && length(unique(i2$dataset_id)) == length(driver_ids)
structure_ok <- !is.null(i2_structure) && with(i2_structure, all(
  group_as_expected, columns_are_the_chromosomes, other_data_identical, parameters_identical_but_log_scale,
  log_scale_as_expected, map_identical, random_identical, free_scale_identical, par_names_identical))
i2_pass <- i2_done && structure_ok && all(abs(i2$error) <= tol_i2) && all(abs(i2$error_double) <= tol_i2)
if (!is.null(i2)) {
  write_table(i2, "i2.tsv")
  write_table(i2_structure, "i2_structure.tsv")
}
lines <- c(lines, sprintf("I2  %s  option set: objective of lib_known minus lib_base at the same parameter vectors, %d of %d pilot driver data sets",
                          if (i2_pass) "PASS" else if (!i2_done) "INCOMPLETE" else "FAIL",
                          if (is.null(i2)) 0L else length(unique(i2$dataset_id)), length(driver_ids)))
if (!is.null(i2)) {
  main <- i2[i2$variant == "drivers", ]
  lines <- c(lines,
    "    (known - base) against the hand-computed prior terms; P1 = the base fit's latent values and scales, P2 = a moved point",
    sprintf("    %-24s %-5s %-3s %18s %18s %14s %14s %10s", "data set", "chr", "pt", "known - base", "by hand", "coef. part", "scale prior", "error"),
    sprintf("    %-24s %-5s %-3s %18.10f %18.10f %14.8f %14.8f %10.2e", sub("_main$", "", main$dataset_id), main$chromosomes, main$point,
            main$observed, main$expected, main$hand_coefficients, main$hand_scale_prior, main$error),
    sprintf("    largest |error|: the data sets' drivers %.3g; three chromosomes (1, 22 and the driver; supplementary) %.3g; option unset in lib_known (must be 0) %.3g; plain-double evaluation %.3g",
            max(abs(main$error)), max(abs(i2$error[i2$variant == "three"])), max(abs(i2$observed[i2$variant == "unset"])),
            max(abs(i2$error_double))),
    sprintf("    structure (%d problems): groups as expected, moved columns are the chromosomes' dosage and curvature, every other TMB input identical, parameters identical but log_scale[3], map and latent variables identical: %s",
            nrow(i2_structure), if (structure_ok) "all TRUE" else "NOT ALL TRUE"), "")
}

# ---- Sanity look: full fits with the option set against the base fits --------

sanity_rows <- list()
prediction_rows <- list()
copy_rows <- list()
for (id in driver_ids) {
  if (!have("known_set", paste0(id, ".rds")) || !have("base_unset", paste0(id, ".rds"))) next
  dataset <- w11_dataset(id)
  runs <- list(base = w11_read("base_unset", paste0(id, ".rds")), known = w11_read("known_set", paste0(id, ".rds")))
  for (build in names(runs)) {
    run <- runs[[build]]
    e <- run$wrapper$extract
    for (chr in dl_driver_chromosomes(dataset)) {
      dosage <- e$coefficients[e$coefficients$term == "dosage" & e$coefficients$chromosome == chr, ]
      curvature <- e$coefficients[e$coefficients$term == "curvature" & e$coefficients$chromosome == chr, ]
      others <- e$coefficients[e$coefficients$term == "dosage" & e$coefficients$chromosome != chr, ]
      # The trend's change for one copy more or less of the driver chromosome
      # from its reference copy number (the other covariates unchanged).
      x0 <- dataset$driver$ref[match(chr, dataset$driver$chr)] - e$centre[[chr]]
      step <- function(u) dosage$estimate * u + curvature$estimate * ((x0 + u)^2 - x0^2)
      covariance <- run$wrapper$fit$trend$covariance[c(1L + chr, 1L + n_chr + chr), c(1L + chr, 1L + n_chr + chr)]
      # Its posterior sd given the scales, from the two coefficients' covariance.
      step_se <- function(u) {
        a <- c(u, (x0 + u)^2 - x0^2)
        sqrt(as.numeric(a %*% covariance %*% a))
      }
      sanity_rows[[length(sanity_rows) + 1L]] <- data.frame(
        dataset_id = id, build = build, driver_chr = chr, direction = dataset$driver$dir[match(chr, dataset$driver$chr)],
        group = dosage$group, dosage = dosage$estimate, dosage_se = dosage$se,
        curvature = curvature$estimate, curvature_se = curvature$se,
        dosage_curvature_correlation = covariance[1L, 2L] / sqrt(covariance[1L, 1L] * covariance[2L, 2L]),
        dosage_rank_of_22 = rank(-abs(c(dosage$estimate, others$estimate)))[[1L]],
        trend_step_plus1 = step(1), trend_step_plus1_se = step_se(1),
        trend_step_minus1 = step(-1), trend_step_minus1_se = step_se(-1),
        trend_step_plus2_from_plus1 = step(2) - step(1),
        scale_dosage = e$scales[["dosage"]], scale_curvature = e$scales[["curvature"]],
        scale_interaction = e$scales[["interaction"]], scale_residual = e$scales[["residual"]],
        convergence = e$convergence, reasons = paste(e$optimisation$reasons, collapse = "; "),
        history = e$history, objective = e$objective, states = e$n_states, majors = e$n_major,
        seconds = run$wrapper$seconds, rebuild_gradient = run$rebuild$gradient,
        rebuild_gradient_without_option = if (is.null(run$rebuild$gradient_without_option)) NA_real_ else
          run$rebuild$gradient_without_option,
        task_key = run$wrapper$task$task_key, stringsAsFactors = FALSE)
    }
    p <- run$wrapper$prediction
    # By copy number of the (first) driver chromosome: the states of the
    # fitted domain and the scored karyotypes.
    chr <- dl_driver_chromosomes(dataset)[[1L]]
    copies <- function(labels) vapply(strsplit(labels, ".", fixed = TRUE), function(x) as.integer(x[[chr]]), integer(1))
    state_copy <- copies(e$states$karyotype)
    node_copy <- copies(p$karyotype)
    for (copy in sort(unique(c(state_copy, node_copy)))) {
      st <- e$states[state_copy == copy, , drop = FALSE]
      copy_rows[[length(copy_rows) + 1L]] <- data.frame(
        dataset_id = id, build = build, driver_chr = chr, reference_copy = dataset$driver$ref[match(chr, dataset$driver$chr)],
        copy = copy, states = nrow(st), cells_t0 = sum(st$count_t0), cells_t1 = sum(st$count_t1),
        mean_log_birth = if (nrow(st)) mean(st$log_birth) else NA_real_, mean_trend = if (nrow(st)) mean(st$trend) else NA_real_,
        mean_residual = if (nrow(st)) mean(st$residual) else NA_real_,
        scored = sum(node_copy == copy), mean_prediction = if (any(node_copy == copy)) mean(p$fitness[node_copy == copy]) else NA_real_,
        stringsAsFactors = FALSE)
    }
    for (distance in sort(unique(dataset$nodes$distance))) {
      use <- dataset$nodes$distance == distance
      prediction_rows[[length(prediction_rows) + 1L]] <- data.frame(
        dataset_id = id, build = build, distance = distance, nodes = sum(use),
        not_finite = sum(!is.finite(p$fitness[use])), min = min(p$fitness[use]), median = stats::median(p$fitness[use]),
        max = max(p$fitness[use]), max_sd = max(p$fitness_sd[use]), stringsAsFactors = FALSE)
    }
  }
}
sanity <- do.call(rbind, sanity_rows)
if (!is.null(sanity)) {
  write_table(sanity, "sanity.tsv")
  write_table(do.call(rbind, prediction_rows), "sanity_predictions.tsv")
  by_copy <- do.call(rbind, copy_rows)
  write_table(by_copy, "sanity_by_copy.tsv")
  short <- function(id) sub("_main$", "", id)
  lines <- c(lines, sprintf("Sanity look (no verdict): full fits with the option set, %d of %d pilot driver data sets",
                            length(unique(sanity$dataset_id)), length(driver_ids)),
    sprintf("    %-24s %-5s %3s %9s %8s %10s %8s %9s %9s %9s %9s %4s %7s", "data set", "build", "chr", "dosage", "se", "curvature", "se",
            "s.dosage", "s.curv.", "s.inter.", "s.resid.", "conv", "seconds"),
    sprintf("    %-24s %-5s %3d %9.4f %8.4f %10.4f %8.4f %9.5f %9.5f %9.5f %9.5f %4d %7.1f", short(sanity$dataset_id), sanity$build,
            sanity$driver_chr, sanity$dosage, sanity$dosage_se, sanity$curvature, sanity$curvature_se, sanity$scale_dosage,
            sanity$scale_curvature, sanity$scale_interaction, sanity$scale_residual, sanity$convergence, sanity$seconds), "",
    "    The trend's change in log birth rate for copies of the driver chromosome, from its reference copy number",
    sprintf("    %-24s %-5s %3s %14s %8s %10s %8s %12s %12s", "data set", "build", "chr", "+1 (favoured)", "sd", "-1", "sd",
            "+2 from +1", "corr(d, c)"),
    sprintf("    %-24s %-5s %3d %14.3f %8.3f %10.3f %8.3f %12.3f %12.3f", short(sanity$dataset_id), sanity$build, sanity$driver_chr,
            sanity$trend_step_plus1, sanity$trend_step_plus1_se, sanity$trend_step_minus1, sanity$trend_step_minus1_se,
            sanity$trend_step_plus2_from_plus1, sanity$dosage_curvature_correlation), "",
    "    Fitted domain and scored karyotypes by copy number of the driver chromosome",
    sprintf("    %-24s %-5s %4s %6s %8s %8s %10s %9s %9s %7s %10s", "data set", "build", "copy", "states", "cells t0", "cells t1",
            "log birth", "trend", "residual", "scored", "prediction"),
    sprintf("    %-24s %-5s %4d %6d %8d %8d %10.3f %9.3f %9.3f %7d %10.3f", short(by_copy$dataset_id), by_copy$build, by_copy$copy,
            by_copy$states, as.integer(by_copy$cells_t0), as.integer(by_copy$cells_t1), by_copy$mean_log_birth, by_copy$mean_trend,
            by_copy$mean_residual, by_copy$scored, by_copy$mean_prediction), "")
}

lines <- c(lines, sprintf("Gates: I1 %s, I2 %s, I3 %s",
                          if (i1_pass) "PASS" else if (!i1_done) "INCOMPLETE" else "FAIL",
                          if (i2_pass) "PASS" else if (!i2_done) "INCOMPLETE" else "FAIL",
                          if (i3_pass) "PASS" else if (!i3_done) "INCOMPLETE" else "FAIL"))
writeLines(lines, file.path(w11_out, "gates.txt"))
cat(lines, sep = "\n")
