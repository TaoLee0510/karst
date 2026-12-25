# W1.1 checks 3 and 4: one fit with options set (lib_bp), and what it proves.
#
#   Rscript checks/w11/opt_fit.R <variant> <dataset_id>
#
#   variant   B4 | B7 | B8 | C1 | C2 | E2 | E3 | F1, or parts joined by "+":
#             A1 (driver_chromosomes), free (initial_state = "free"), hint
#             (history = the interval), D1 (a true birth_rate), for example
#             A1+B7+C1. See bp_variant_arguments() in opt_lib.R.
#
# For every fit: the objectives are finite; the fit's settings hold the
# options; the fit rebuilt from its settings equals the fit
# (bp_rebuild_check()); the stored mode is not a mode of the problem without
# the options; predict() on the scored karyotypes.
# Per variant: the numbers that show it does what patches/NOTES.md says. Where
# the variant keeps the latent variables (B4, B7, F1), the joint density of
# its problem and of the default problem are evaluated at one point, the
# default fit's mode, and their difference is compared with the prior terms
# computed by hand in R.
# Saves checks/w11/out/opt/<variant>/<dataset_id>.rds.

source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "common.R"))
options(warn = 1)
args <- commandArgs(TRUE)
variant <- args[[1L]]; id <- args[[2L]]
bp_setup("bp")
source(file.path(bp_study, "checks", "w11", "opt_lib.R"))
parts <- strsplit(variant, "+", fixed = TRUE)[[1L]]
has <- function(part) part %in% parts

dataset <- bp_dataset(id)
nodes <- dataset$nodes$karyotype
# The default fit of the same data set with the same build (check 2 saved it),
# and with `driver_chromosomes` where the variant has A1.
default_fit <- if (bp_have("i1", "bp_unset", paste0(id, ".rds"))) bp_read("i1", "bp_unset", paste0(id, ".rds"))$fit
base_fit <- if (has("A1") && bp_have("i1", "bp_driver", paste0(id, ".rds"))) {
  bp_read("i1", "bp_driver", paste0(id, ".rds"))$fit
} else if (!has("A1")) default_fit
extra <- bp_variant_arguments(variant, dataset, default_fit)
cat("variant:", variant, " data set:", id, "\n")
cat("arguments:", paste(names(extra), collapse = ", "), "\n")

started <- proc.time()[["elapsed"]]
warned <- character(0)
fit <- withCallingHandlers(bp_call(dataset, extra),
                           warning = function(w) {
                             warned <<- c(warned, conditionMessage(w))
                             invokeRestart("muffleWarning")
                           })
seconds <- proc.time()[["elapsed"]] - started
d <- fit$diagnostics
cat(sprintf("fit: %.1f s; states %d, majors %d, convergence %d, history %s, objective %.4f\n", seconds, d$n_states,
            d$n_major, d$convergence, format(d$history), d$objective))

study_options <- c("initial_centring", "initial_prior_override", "history_combine", "driver_step",
                   "chromosome_effect", "domain", "domain_observed", "major_residual_scale")
set_options <- intersect(names(fit$settings), c(study_options, "driver_chromosomes"))
out <- list(variant = variant, dataset_id = id, arguments = names(extra), seconds = seconds, warnings = warned,
            fit = fit, session = bp_session())
out$general <- list(
  objective = d$objective, posterior_objective = d$posterior_objective,
  finite = is.finite(d$objective) && is.finite(d$posterior_objective),
  convergence = d$convergence, history = d$history, n_states = d$n_states, n_major = d$n_major,
  dropped = d$dropped_karyotypes, finite_uncertainty = d$finite_uncertainty,
  settings_options = paste(set_options, collapse = ","),
  scales = fit$trend$scales,
  default_n_states = if (!is.null(default_fit)) default_fit$diagnostics$n_states else NA,
  default_convergence = if (!is.null(default_fit)) default_fit$diagnostics$convergence else NA,
  default_history = if (!is.null(default_fit)) default_fit$diagnostics$history else NA
)

# ---- the rebuilt fit ---------------------------------------------------------
out$rebuild <- bp_rebuild_check(fit)
# The negative control: the stored mode in the problem without the options.
# Only for options that keep the numbers of states and coefficients (B4, B7,
# C2, F1; for F1 the fifth log scale is dropped with the option): with
# another number of either, the stored mode is not a point of that problem.
control_options <- intersect(set_options, c("initial_centring", "initial_prior_override", "chromosome_effect",
                                            "major_residual_scale"))
other_options <- intersect(set_options, c("driver_step", "domain", "domain_observed", "history_combine"))
out$rebuild$gradient_without_options <- if (length(other_options) || !length(control_options)) {
  "not applicable"
} else {
  without <- fit
  if ("major_residual_scale" %in% control_options) without$posterior$log_scale <- fit$posterior$log_scale[1:4]
  bp_gradient_without(without, control_options)
}
cat(sprintf("rebuild: gradient %.3g; expected %.3g, sd %.3g, relative %.3g (model variance %.3g, sd %.3g), covariance %.3g, trend %.3g; without the options: %s\n",
            out$rebuild$gradient, out$rebuild$expected, out$rebuild$log_birth_sd, out$rebuild$relative_fitness,
            out$rebuild$relative_variance_model, out$rebuild$relative_sd_model, out$rebuild$covariance,
            out$rebuild$trend_report, out$rebuild$gradient_without_options))

# ---- predict() -----------------------------------------------------------------
prediction <- stats::predict(fit, nodes)
out$prediction <- prediction
# With B8 predict() averages over the candidate histories; the trend check
# below is on the prediction of the chosen history, which is the fit's own.
own_prediction <- if (has("B8")) stats::predict(fit, nodes, history_combine = "choose") else prediction
out$predict <- list(rows = nrow(prediction), in_domain = sum(prediction$in_domain),
                    not_finite = sum(!is.finite(prediction$relative_fitness)),
                    not_finite_sd = sum(!is.finite(prediction$relative_sd)))
# Outside the domain and not left out, predict() is the trend: rebuilt here
# from a design written by hand (also the default design when neither C1 nor
# C2 is set).
problem <- karst:::sparse_joint_problem(fit$data, fit$settings)
td <- problem$tmb_data
summary <- fit$summary
karyotypes <- bp_parse(summary$karyotype)
major <- karyotypes[summary$major, , drop = FALSE]
total <- summary$count_t0 + summary$count_t1
centre <- colSums(karyotypes * total) / sum(total)
step <- if (has("C1")) bp_driver_step(dataset)
hand_mode <- if (has("C2")) bp_hand_mode(karyotypes, summary$count_t0)
hand <- bp_hand_design(karyotypes, centre, major, 0.85, step, hand_mode)
out$design <- list(columns = ncol(td$design), hand_columns = ncol(hand), max_abs = bp_max_abs(td$design, hand),
                   groups = paste(table(td$coef_group), collapse = "/"),
                   group_names = paste(names(table(td$coef_group)), collapse = "/"))
trend_only <- which(!own_prediction$in_domain & !own_prediction$karyotype %in% fit$dropped)
if (length(trend_only)) {
  cn <- bp_parse(own_prediction$karyotype[trend_only])
  hand_out <- bp_hand_design(cn, centre, major, 0.85, step, hand_mode)
  self <- 2 * karst:::sparse_joint_self_probability(cn, fit$data$beta) - 1
  hand_fitness <- self * exp(as.numeric(hand_out %*% fit$trend$coefficients))
  out$predict$trend_rows <- length(trend_only)
  out$predict$trend_max_abs <- bp_max_abs(own_prediction$fitness_mean[trend_only], hand_fitness)
  out$predict$relative_max_abs <- bp_max_abs(own_prediction$relative_fitness[trend_only],
                                             hand_fitness - fit$trend$reference$fitness)
}
cat(sprintf("design: %d columns, hand-built max abs %.3g; predict: %d rows, %d in the domain, %d not finite; trend rows %s, max abs %s\n",
            out$design$columns, out$design$max_abs, out$predict$rows, out$predict$in_domain, out$predict$not_finite,
            format(out$predict$trend_rows), format(out$predict$trend_max_abs)))

# ---- per variant -----------------------------------------------------------------
proof <- list()
y0 <- td$y0; y1 <- td$y1
n <- length(y0)
fed <- bp_fed(td)
balance <- td$balance == 1L
uses_zeta_prior <- if (balance) !fed else rep(TRUE, n)
log_dnorm <- function(x, mean, sd) stats::dnorm(x, mean, sd, log = TRUE)

# The default problem with the same data, and both joint densities at the
# reference fit's mode (`base_fit`: the default fit, or the "driver known" fit
# with A1). Only where the variant keeps the latent variables.
same_latent <- !any(c("C1", "C2", "E2", "E3", "free", "hint", "D1", "B8") %in% parts) && !is.null(base_fit)
if (same_latent) {
  at_default <- bp_joint_at(base_fit)
  moved <- base_fit
  moved$settings <- fit$settings
  moved$settings$history <- base_fit$settings$history
  if (has("F1")) moved$posterior$log_scale <- c(base_fit$posterior$log_scale, log(0.05))
  at_variant <- bp_joint_at(moved)
  zeta <- at_default$parameters$zeta
  g <- at_default$parameters$g
  td0 <- at_default$problem$tmb_data
  tdv <- at_variant$problem$tmb_data
  fed0 <- bp_fed(td0)
  by_hand <- 0
  if (has("B4")) {
    changed <- which(td0$zeta_prior_mean != tdv$zeta_prior_mean & !(has("B7") & tdv$zeta_override == 1L))
    counted <- changed[if (td0$balance == 1L) !fed0[changed] else rep(TRUE, length(changed))]
    by_hand <- by_hand + sum(-log_dnorm(zeta[counted], tdv$zeta_prior_mean[counted], tdv$zeta_prior_sd[counted]) +
                               log_dnorm(zeta[counted], td0$zeta_prior_mean[counted], td0$zeta_prior_sd[counted]))
    proof$b4_same_point_states <- length(counted)
  }
  if (has("B7")) {
    listed <- which(tdv$zeta_override == 1L)
    balance_term <- log_dnorm(at_default$report$balance_residual[listed], 0, td0$balance_sd)
    own_term <- log_dnorm(zeta[listed], td0$zeta_prior_mean[listed], td0$zeta_prior_sd[listed])
    default_term <- if (td0$balance == 1L) ifelse(fed0[listed], balance_term, own_term) else own_term
    by_hand <- by_hand + sum(-log_dnorm(zeta[listed], tdv$zeta_prior_mean[listed], tdv$zeta_prior_sd[listed]) +
                               default_term)
  }
  if (has("F1")) {
    majors <- seq_len(td0$n_major)
    lambda <- moved$posterior$log_scale
    trend <- as.numeric(at_default$report$trend)
    by_hand <- by_hand + sum(-log_dnorm(g[majors], trend[majors], exp(lambda[[5L]])) +
                               log_dnorm(g[majors], trend[majors], exp(lambda[[4L]]))) -
      log_dnorm(lambda[[5L]], log(0.01), 1.5)
  }
  proof$same_point <- c(default = at_default$value, variant = at_variant$value,
                        difference = at_variant$value - at_default$value, by_hand = by_hand,
                        error = at_variant$value - at_default$value - by_hand)
  cat(sprintf("same point: variant - default = %.10f, by hand %.10f, error %.3g\n",
              proof$same_point[["difference"]], by_hand, proof$same_point[["error"]]))
}

if (has("B4")) {
  # The prior mean of the states seen only at the later time point: the
  # never-seen level log(N0) + log(1e-5), where the default has
  # log(y1 N0 / N1) (N: the domain's cells at each time point).
  # (With B7 as well, the states B7 lists have the listed prior and are left
  # out here; B7's own proof covers them.)
  later <- which(y0 == 0 & y1 > 0 & td$zeta_override == 0L)
  n0 <- sum(y0); n1 <- sum(y1)
  never <- log(n0) + log(1e-5)
  first <- if (length(later)) later[[1L]] else NA_integer_
  proof$b4 <- list(
    later_states = length(later), later_majors = sum(later <= td$n_major),
    later_using_the_prior = sum(uses_zeta_prior[later]),
    all_at_never_seen_level = all(td$zeta_prior_mean[later] == never), never_seen_level = never,
    example_state = if (is.na(first)) NA_character_ else summary$karyotype[[first]],
    example_cells = if (is.na(first)) NA_character_ else paste(y0[[first]], "->", y1[[first]]),
    example_mean = if (is.na(first)) NA_real_ else td$zeta_prior_mean[[first]],
    example_default_mean = if (is.na(first)) NA_real_ else log(y1[[first]] * n0 / n1),
    sd_all_3 = all(td$zeta_prior_sd[later] == 3),
    seen_first_unchanged = all(td$zeta_prior_mean[y0 > 0] == log(y0[y0 > 0])) && all(td$zeta_prior_sd[y0 > 0] == 10)
  )
  if (has("B7")) {
    proof$b4$note <- "states listed by B7 left out"
    seen <- which(y0 > 0 & td$zeta_override == 0L)
    proof$b4$seen_first_unchanged <- all(td$zeta_prior_mean[seen] == log(y0[seen])) && all(td$zeta_prior_sd[seen] == 10)
  }
  cat(sprintf("B4: %d states seen only later (%d majors, %d under the zeta prior); prior mean %.6f = never-seen level %.6f: %s; default mean of %s (cells %s): %.6f\n",
              length(later), proof$b4$later_majors, proof$b4$later_using_the_prior, proof$b4$example_mean, never,
              proof$b4$all_at_never_seen_level, proof$b4$example_state, proof$b4$example_cells,
              proof$b4$example_default_mean))
}

if (has("B7")) {
  frame <- extra$initial_prior_override
  at <- match(summary$karyotype, frame$karyotype)
  listed <- which(!is.na(at))
  first <- listed[[1L]]
  first_fed <- if (any(fed[listed])) listed[fed[listed]][[1L]] else NA_integer_
  proof$b7 <- list(
    listed = nrow(frame), in_domain = length(listed), diagnostics = fit$diagnostics$initial_prior_override,
    flags_are_the_listed = identical(which(td$zeta_override == 1L), listed),
    means_as_listed = identical(td$zeta_prior_mean[listed], frame$mean[at[listed]]),
    sds_as_listed = identical(td$zeta_prior_sd[listed], frame$sd[at[listed]]),
    listed_fed = sum(fed[listed]), listed_majors = sum(listed <= td$n_major),
    example_state = summary$karyotype[[first]], example_mean = td$zeta_prior_mean[[first]],
    example_sd = td$zeta_prior_sd[[first]],
    example_true_frequency = unname(dataset$truth$frequency_t0[summary$karyotype[[first]]]),
    depth_t0 = sum(dataset$counts[, 1L]),
    # At the fit's mode: a listed fed state has no balance residual, and its
    # log expected count is held near the listed mean.
    balance_residual_of_listed = local({
      rebuilt <- karst:::sparse_joint_rebuild(fit)
      max(abs(rebuilt$objective$report(rebuilt$objective$env$par)$balance_residual[listed]))
    }),
    largest_pull = max(abs(fit$posterior$zeta[listed] - td$zeta_prior_mean[listed])),
    fed_example = if (is.na(first_fed)) NA_character_ else summary$karyotype[[first_fed]]
  )
  cat(sprintf("B7: %d listed, %d in the domain (%d fed, %d majors); flags, means, sds as listed: %s %s %s; example %s: prior N(%.4f, %.2f^2) = log(%.6g x %d); largest |zeta - mean| at the mode %.3g\n",
              proof$b7$listed, proof$b7$in_domain, proof$b7$listed_fed, proof$b7$listed_majors,
              proof$b7$flags_are_the_listed, proof$b7$means_as_listed, proof$b7$sds_as_listed, proof$b7$example_state,
              proof$b7$example_mean, proof$b7$example_sd, proof$b7$example_true_frequency, proof$b7$depth_t0,
              proof$b7$largest_pull))
}

if (has("B8")) {
  average <- fit$history_average
  profile <- d$history_profile
  compared <- ifelse(is.finite(profile$objective), profile$posterior_objective, NA_real_)
  hand_weight <- exp(-(compared - min(compared, na.rm = TRUE)))
  hand_weight[!is.finite(hand_weight)] <- 0
  hand_weight <- hand_weight / sum(hand_weight)
  # Every candidate fitted on its own, as a single history, and averaged here.
  single <- lapply(profile$history, function(h) {
    arguments <- extra
    arguments$history_combine <- NULL
    arguments$history <- h
    suppressWarnings(bp_call(dataset, arguments))
  })
  single_objective <- vapply(single, function(f) f$diagnostics$posterior_objective, numeric(1))
  single_prediction <- lapply(single, function(f) stats::predict(f, nodes))
  column <- function(name) vapply(single_prediction, function(p) p[[name]], numeric(length(nodes)))
  hand_mean <- as.numeric(column("relative_fitness") %*% hand_weight)
  hand_sd <- sqrt(as.numeric((column("relative_sd")^2 + (column("relative_fitness") - hand_mean)^2) %*% hand_weight))
  chosen_prediction <- stats::predict(fit, nodes, history_combine = "choose")
  b8_alone <- identical(intersect(set_options, study_options), "history_combine")
  stripped <- fit
  stripped$history_average <- NULL
  stripped$settings$history_combine <- NULL
  stripped$diagnostics$history_profile$weight <- NULL
  proof$b8 <- list(
    candidates = nrow(profile), weights = profile$weight, weight_sum = sum(profile$weight),
    weights_by_hand = bp_max_abs(profile$weight, hand_weight),
    kept = length(average$fits), chosen_history = d$history, chosen_weight = average$weight[[average$chosen]],
    largest_weight_is_chosen = which.max(profile$weight) == which(profile$history == d$history),
    single_objectives_equal = identical(single_objective, profile$posterior_objective),
    average_vs_hand = bp_max_abs(prediction$relative_fitness, hand_mean),
    average_sd_vs_hand = bp_max_abs(prediction$relative_sd, hand_sd),
    average_differs_from_chosen = bp_max_abs(prediction$relative_fitness, chosen_prediction$relative_fitness),
    summary_vs_hand = bp_max_abs(average$summary$relative_fitness,
                                 as.numeric(vapply(single, function(f) f$summary$relative_fitness, numeric(n)) %*%
                                              hand_weight)),
    # Only where B8 is the one study option of the fit: the chosen history's
    # fit is then the fit without B8 (the default fit, or the "driver known"
    # fit with A1). With other options there is no such reference (NA).
    choose_part_identical_to_default = if (!is.null(base_fit) && b8_alone) {
      identical(bp_without_seconds(stripped), bp_without_seconds(base_fit))
    } else NA,
    choose_prediction_identical_to_default = if (!is.null(base_fit) && b8_alone) {
      identical(chosen_prediction, stats::predict(base_fit, nodes))
    } else NA
  )
  cat(sprintf("B8: %d candidates, weights %s, sum %.15f; by hand %.3g; average against single fits averaged by hand %.3g (sd %.3g); against the chosen history %.3g; the rest identical to the default fit: %s, its prediction: %s\n",
              proof$b8$candidates, paste(signif(profile$weight, 4), collapse = " "), proof$b8$weight_sum,
              proof$b8$weights_by_hand, proof$b8$average_vs_hand, proof$b8$average_sd_vs_hand,
              proof$b8$average_differs_from_chosen, proof$b8$choose_part_identical_to_default,
              proof$b8$choose_prediction_identical_to_default))
}

if (has("C1")) {
  n_chr <- ncol(karyotypes)
  chr <- step$chromosome
  u <- vapply(seq_along(chr), function(i) as.numeric(step$direction[[i]] * (karyotypes[, chr[[i]]] - step$reference[[i]]) >= 1),
              numeric(n))
  columns <- fit$trend$columns
  proof$c1 <- list(
    chromosome = chr, reference = step$reference, direction = step$direction,
    columns = ncol(td$design), expected_columns = 2L * n_chr + 2L - length(chr),
    step_column = 1L + sort(chr), step_column_is_u = identical(unname(td$design[, 1L + sort(chr), drop = FALSE]),
                                                             unname(u[, order(chr), drop = FALSE])),
    favoured_states = colSums(u), step_group = td$coef_group[1L + sort(chr)],
    names = paste(columns$name[1L + sort(chr)], collapse = ","),
    no_curvature_of_driver = !any(columns$term == "curvature" & columns$chromosome %in% chr),
    no_dosage_of_driver = !any(columns$term == "dosage" & columns$chromosome %in% chr),
    columns_groups_equal = identical(columns$group, td$coef_group),
    step_coefficient = fit$trend$coefficients[1L + sort(chr)],
    step_se = sqrt(diag(fit$trend$covariance))[1L + sort(chr)],
    step_scale = if (has("A1")) fit$trend$scales[["interaction"]] else fit$trend$scales[["dosage"]]
  )
  cat(sprintf("C1: %d columns (%d expected); column %s is u of chromosome %s (%s favoured states): %s; group %s; coefficient %s (se %s)\n",
              proof$c1$columns, proof$c1$expected_columns, paste(proof$c1$step_column, collapse = ","),
              paste(sort(chr), collapse = ","), paste(proof$c1$favoured_states, collapse = ","),
              proof$c1$step_column_is_u, paste(proof$c1$step_group, collapse = ","),
              paste(signif(proof$c1$step_coefficient, 4), collapse = ","), paste(signif(proof$c1$step_se, 3), collapse = ",")))
}

if (has("C2")) {
  n_chr <- ncol(karyotypes)
  gain <- td$design[, 1L + seq_len(n_chr), drop = FALSE]
  loss <- td$design[, 1L + n_chr + seq_len(n_chr), drop = FALSE]
  mode_matrix <- matrix(fit$trend$mode, n, n_chr, byrow = TRUE)
  at_mode <- karyotypes == mode_matrix
  proof$c2 <- list(
    mode = fit$trend$mode, mode_by_hand_equal = identical(fit$trend$mode, hand_mode),
    at_mode_both_zero = all(gain[at_mode] == 0 & loss[at_mode] == 0),
    one_above = all(gain[karyotypes == mode_matrix + 1L] == 1 & loss[karyotypes == mode_matrix + 1L] == 0),
    one_below = all(gain[karyotypes == mode_matrix - 1L] == 0 & loss[karyotypes == mode_matrix - 1L] == 1),
    never_both = all(gain * loss == 0),
    entries_at_mode = sum(at_mode), entries = length(at_mode),
    groups = paste(table(td$coef_group), collapse = "/"),
    terms = paste(names(table(fit$trend$columns$term)), table(fit$trend$columns$term), collapse = " "),
    columns_groups_equal = identical(fit$trend$columns$group, td$coef_group),
    scales = fit$trend$scales
  )
  cat(sprintf("C2: modes %s (by hand equal: %s); at m both columns 0: %s (%d of %d entries); one above: gain 1, loss 0: %s; one below: gain 0, loss 1: %s; groups %s\n",
              paste(fit$trend$mode, collapse = ""), proof$c2$mode_by_hand_equal, proof$c2$at_mode_both_zero,
              proof$c2$entries_at_mode, proof$c2$entries, proof$c2$one_above, proof$c2$one_below, proof$c2$groups))
}

if (has("E2") || has("E3")) {
  labels <- summary$karyotype
  one_step <- bp_hand_neighbourhood(major, 1L, 1L, 8L)
  hand_labels <- bp_hand_neighbourhood(major, if (has("E2")) 2L else 1L, 1L, 8L)
  observed <- rownames(fit$data$counts)
  added_observed <- setdiff(observed, hand_labels)
  if (has("E3")) hand_labels <- c(hand_labels, added_observed)
  shell <- bp_shell(karyotypes, major)
  far <- which(shell >= 2)
  n0 <- sum(y0); n1 <- sum(y1)
  kind_mean <- ifelse(y0 > 0, log(pmax(y0, 1)),
                      ifelse(y1 > 0, log(pmax(y1, 1) * n0 / n1), log(n0) + log(1e-5)))
  kind_sd <- ifelse(y0 > 0, 10, 3)
  unlisted <- if (has("B7")) which(td$zeta_override == 0L) else seq_len(n)
  default_major <- if (!is.null(default_fit)) default_fit$summary$karyotype[default_fit$summary$major]
  proof$domain <- list(
    n_states = n, n_major = td$n_major, default_n_states = if (!is.null(default_fit)) nrow(default_fit$summary) else NA,
    # (a fact about the data set and `max_states`, not a criterion: kept as text)
    same_majors_as_default = if (!is.null(default_fit)) as.character(identical(labels[summary$major], default_major)) else NA_character_,
    default_majors = length(default_major),
    labels_equal_by_hand = setequal(labels, hand_labels) && length(labels) == length(hand_labels),
    majors_first = all(which(summary$major) == seq_len(td$n_major)),
    states_by_shell = paste(names(table(shell)), table(shell), collapse = " "),
    one_step_states = length(one_step),
    far_states = length(far), far_fed = sum(fed[far]), far_observed = sum((y0 + y1)[far] > 0),
    prior_of_its_kind = if (has("B4")) NA else all(td$zeta_prior_mean[unlisted] == kind_mean[unlisted]) &&
      all(td$zeta_prior_sd[unlisted] == kind_sd[unlisted]),
    all_in_likelihood = all(td$weight == 1),
    dropped = length(fit$dropped), dropped_cells = d$dropped_cells,
    default_dropped = if (!is.null(default_fit)) length(default_fit$dropped) else NA,
    cells_in_domain = paste(d$domain_coverage$cells_in_domain, collapse = "/"),
    cells = paste(d$domain_coverage$cells, collapse = "/"),
    edges = d$n_edges,
    max_states = fit$settings$max_states
  )
  if (has("E3")) {
    proof$domain$added_observed <- length(added_observed)
    proof$domain$added_last <- identical(tail(labels, length(added_observed)), added_observed)
    proof$domain$added_counts_equal <- identical(unname(cbind(y0, y1)[match(added_observed, labels), , drop = FALSE]),
                                                 unname(fit$data$counts[added_observed, , drop = FALSE] + 0))
  }
  cat(sprintf("domain: %d states (default %s), %d majors (default %d, the same: %s); by hand equal: %s; by distance to a major: %s; beyond one step: %d (%d fed, %d observed); prior of its kind: %s; dropped %d (default %s); cells in the domain %s of %s\n",
              n, format(proof$domain$default_n_states), td$n_major, proof$domain$default_majors,
              proof$domain$same_majors_as_default, proof$domain$labels_equal_by_hand, proof$domain$states_by_shell,
              length(far), proof$domain$far_fed, proof$domain$far_observed, proof$domain$prior_of_its_kind,
              proof$domain$dropped, format(proof$domain$default_dropped), proof$domain$cells_in_domain,
              proof$domain$cells))
}

if (has("F1")) {
  proof$f1 <- list(
    scales = fit$trend$scales, log_scale = fit$posterior$log_scale,
    five_scales = length(fit$trend$scales) == 5L,
    names = paste(names(fit$trend$scales), collapse = ","),
    residual_group_is_major = identical(td$residual_group, as.integer(summary$major)),
    free_scale = paste(problem$free_scale, collapse = ","),
    prior_mean_5 = td$log_scale_prior_mean[[5L]], prior_sd_5 = td$log_scale_prior_sd[[5L]],
    optimiser_parameters = length(problem$map$log_scale[!is.na(problem$map$log_scale)]),
    default_residual = if (!is.null(base_fit)) base_fit$trend$scales[["residual"]] else NA
  )
  cat(sprintf("F1: scales %s; residual %.5f (other states), residual_major %.5f (majors); default fit's residual %s; group = major: %s; %d free scales\n",
              proof$f1$names, fit$trend$scales[["residual"]], fit$trend$scales[["residual_major"]],
              format(proof$f1$default_residual), proof$f1$residual_group_is_major, proof$f1$optimiser_parameters))
}

if (has("A1")) {
  drivers <- bp_driver_chromosomes(dataset)
  n_chr <- ncol(karyotypes)
  proof$a1 <- list(driver_chromosomes = fit$settings$driver_chromosomes, drivers = drivers,
                   group3_columns = which(td$coef_group == 3L), interaction_scale = fit$trend$scales[["interaction"]])
  cat(sprintf("A1: driver chromosomes %s; columns of group 3: %s; its fixed scale %g\n",
              paste(drivers, collapse = ","), paste(proof$a1$group3_columns, collapse = ","),
              proof$a1$interaction_scale))
}
if (has("D1")) proof$d1 <- list(birth_rate = extra$birth_rate, stored = fit$settings$birth_rate)

out$proof <- proof
bp_save(out, "opt", variant, paste0(id, ".rds"))
cat("saved\n")
