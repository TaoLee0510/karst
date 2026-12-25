# W3.2 checks 3 and 4: one fit with step-3 options set (lib_s3), and what it proves.
#
#   Rscript checks/w32/opt_fit.R <variant> <dataset_id>
#
#   variant   none (the default fit), or K0a | K0b | K0bd | K0c | K0cT2 | A0s | A0s2 | K1a | K1aw | K1d,
#             or parts joined by "+" with A1, B7, B7b (see s3_variant_arguments() in opt_lib.R).
#
# For every fit: the objectives are finite; predict() is finite on the scored karyotypes; the fit's
# settings hold the options asked for; the fit rebuilt from its settings equals the fit
# (s3_rebuild_check(); for K0c and A0s also every stored path or start fit). Per form, the numbers of
# check 3 (written from the design notes): see the sections below. Criteria fixed before the runs:
#   rebuild: gradient <= 1e-5; mode, expected counts, log birth sd, relative fitness, trend covariance
#            within 1e-8; model variance of the relative fitness within 1e-12 (W1.1's limits);
#   same-point densities (K0a, K0b, K1a, K1aw): |J(form) - J(default) - hand| <= 1e-8;
#   K0a curvature: |(H_info - H_obs)[k,k] - (w_k / s^2 - t''(c_k))| <= 1e-8 on every coefficient of
#            groups 1 and 2, 0 elsewhere; covariance from the hand-built information within 1e-8;
#   identities (K0c S_0, A0s first start, K1a with an empty pool, K1d without its output): identical().
# Saves checks/w32/out/opt/<variant>/<dataset_id>.rds.

source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "common.R"))
options(warn = 1)
args <- commandArgs(TRUE)
variant <- args[[1L]]; id <- args[[2L]]
s3_setup("s3", wrapper = TRUE)
source(file.path(s3_study, "checks", "w32", "opt_lib.R"))
parts <- strsplit(variant, "+", fixed = TRUE)[[1L]]
has <- function(part) part %in% parts
dataset <- s3_dataset(id)
nodes <- dataset$nodes$karyotype
extra <- if (variant == "none") list() else s3_variant_arguments(variant, dataset)
cat("variant:", variant, " data set:", id, "\n")
cat("arguments:", paste(names(extra), collapse = ", "), "\n")

# The default fit ("unset") or the "driver known" fit ("driver") of the same data set: check 2's lib_s3 fit
# (I1) where it exists; else W1.1's saved lib_bp fit (checks/w11/out/i1, to which check 2 shows lib_s3
# identical); else check 3's lib_s3 "none" fit.
default_of <- function(mode) {
  if (s3_have("i1", paste0("s3_", mode), paste0(id, ".rds"))) return(s3_read("i1", paste0("s3_", mode), paste0(id, ".rds"))$fit)
  w11 <- file.path(s3_study, "checks", "w11", "out", "i1", paste0("bp_", mode), paste0(id, ".rds"))
  if (file.exists(w11)) return(readRDS(w11)$fit)
  if (mode == "unset" && s3_have("opt", "none", paste0(id, ".rds"))) return(s3_read("opt", "none", paste0(id, ".rds"))$fit)
  NULL
}
default_fit <- default_of("unset")

started <- proc.time()[["elapsed"]]
warned <- character(0)
fit <- withCallingHandlers(s3_call(dataset, extra, key = paste("w32_opt", variant, id, sep = "|")),
                           warning = function(w) {
                             warned <<- c(warned, conditionMessage(w))
                             invokeRestart("muffleWarning")
                           })
seconds <- proc.time()[["elapsed"]] - started
d <- fit$diagnostics
cat(sprintf("fit: %.1f s; states %d, majors %d, convergence %d, history %s, objective %.4f, posterior objective %.4f\n",
            seconds, d$n_states, d$n_major, d$convergence, format(d$history), d$objective, d$posterior_objective))

options_asked <- setdiff(names(extra), "control")
prediction <- stats::predict(fit, nodes)
out <- list(variant = variant, dataset_id = id, arguments = names(extra), seconds = seconds, warnings = warned,
            fit = fit, prediction = prediction, session = s3_session())
out$general <- list(
  objective = d$objective, posterior_objective = d$posterior_objective,
  objectives_finite = is.finite(d$objective) && is.finite(d$posterior_objective),
  prediction_finite = all(is.finite(prediction$relative_fitness)) && all(is.finite(prediction$relative_sd)),
  settings_hold = all(options_asked %in% names(fit$settings)) || variant == "none",
  convergence = d$convergence, history = d$history, n_states = d$n_states)
out$rebuild <- s3_rebuild_check(fit)
out$rebuild_pass <- s3_rebuild_pass(out$rebuild)
cat(sprintf("general: objectives finite %s, predictions finite %s, settings hold %s; rebuild %s (gradient %.2g, largest %.2g)\n",
            out$general$objectives_finite, out$general$prediction_finite, out$general$settings_hold, out$rebuild_pass,
            out$rebuild$gradient, max(unlist(out$rebuild[c("mode_g", "expected", "log_birth_sd", "relative_fitness", "covariance")]))))

proof <- list()

# ---- K0a: the t term at the mode, and the curvature in the expected information ------------------
if (has("K0a")) {
  nu <- fit$settings$coefficient_df
  plain <- fit$settings[setdiff(names(fit$settings), c("coefficient_prior", "coefficient_df"))]
  j_form <- s3_joint_at(fit)
  j_plain <- s3_joint_at(fit, settings = plain)
  group <- j_form$problem$tmb_data$coef_group
  on <- group %in% c(1L, 2L)
  s <- exp(fit$posterior$log_scale)[pmax(group, 1L)]
  c_hat <- fit$posterior$coef
  t_term <- -(stats::dt(c_hat / s, df = nu, log = TRUE) - log(s))
  normal_term <- -stats::dnorm(c_hat, 0, s, log = TRUE)
  hand <- sum((t_term - normal_term)[on])
  info <- s3_k0a_information(fit)
  t_second <- (nu + 1) * (nu * s^2 - c_hat^2) / (nu * s^2 + c_hat^2)^2
  curvature_hand <- ifelse(on, info$weight / s^2 - t_second, 0)
  k <- which(on)[[which.max(abs(c_hat[on]))]]
  proof$K0a <- list(
    nu = nu, coefficients_t = sum(on), t_flags = sum(j_form$problem$tmb_data$coef_student),
    density_difference = j_form$value - j_plain$value, hand = hand, error = (j_form$value - j_plain$value) - hand,
    largest = list(index = k, group = group[[k]], coefficient = c_hat[[k]], scale = s[[k]], t_term = t_term[[k]],
                   normal_term = normal_term[[k]], weight = info$weight[[k]]),
    curvature_error = max(abs((info$info_diag - info$observed_diag) - curvature_hand)),
    covariance_by_hand = s3_max_abs(info$covariance, fit$trend$covariance),
    scales = fit$trend$scales)
  cat(sprintf("K0a: J(K0a) - J(normal) at the mode %.10f, by hand %.10f, error %.2g; curvature error %.2g; covariance by hand %.2g\n",
              proof$K0a$density_difference, hand, proof$K0a$error, proof$K0a$curvature_error, proof$K0a$covariance_by_hand))
  cat(sprintf("K0a: largest coefficient %d (group %d) = %.4f at scale %.4f: t term %.4f against normal term %.4f, weight %.4f\n",
              k, group[[k]], c_hat[[k]], s[[k]], t_term[[k]], normal_term[[k]], info$weight[[k]]))
}

# ---- K0b: 44 own scales, their mapping, the density at one point --------------------------------
if (has("K0b") || has("K0bd")) {
  problem <- karst:::sparse_joint_problem(fit$data, fit$settings)
  n_chr <- ncol(problem$domain$karyotypes)
  group <- problem$tmb_data$coef_group
  hand_scale <- ifelse(group %in% c(1L, 2L, 3L), group - 1L, 0L)
  dosage <- 1L + seq_len(n_chr); curvature <- 1L + n_chr + seq_len(n_chr)
  hand_scale[dosage][group[dosage] == 1L] <- (3L + seq_len(n_chr))[group[dosage] == 1L]
  hand_scale[curvature][group[curvature] == 2L] <- (3L + n_chr + seq_len(n_chr))[group[curvature] == 2L]
  scales <- fit$trend$scales
  own <- scales[-(1:4)]
  check <- list(
    n_scales = length(scales), n_own = length(own), n_free = nlevels(problem$map$log_scale),
    mapping_by_hand = identical(as.integer(problem$tmb_data$coef_scale), as.integer(hand_scale)),
    shared_fixed = unname(scales[c("dosage", "curvature")]),
    released_dosage = sum(own[grepl("^dosage", names(own))] > 0.03),
    released_curvature = sum(own[grepl("^curvature", names(own))] > 0.03),
    largest_own = sort(own, decreasing = TRUE)[1:3],
    nlminb = fit$diagnostics$optimisation[c("nlminb_convergence", "nlminb_message", "evaluations")])
  if (identical(dataset$role, "driver")) {
    check$driver_own_dosage <- unname(own[paste0("dosage_chr", dataset$driver$chr)])
    check$driver_own_curvature <- unname(own[paste0("curvature_chr", dataset$driver$chr)])
  }
  # The density at one point: the default fit's mode, every own scale at the default's shared one; the
  # problem without K0b has the fit's other options (B7, B7b, K1a, ...), so any point serves.
  if (!is.null(default_fit)) {
    ls <- default_fit$posterior$log_scale
    point <- default_fit$posterior
    point$log_scale <- c(log(0.01), log(0.01), ls[[3L]], ls[[4L]], rep(ls[[1L]], n_chr), rep(ls[[2L]], n_chr))
    j_form <- s3_joint_at(fit, posterior = point)
    j_plain <- s3_joint_at(fit, settings = fit$settings[setdiff(names(fit$settings), "coefficient_scales")],
                           posterior = default_fit$posterior)
    prior <- function(x) -stats::dnorm(x, log(0.01), 1.5, log = TRUE)
    hand <- sum(prior(point$log_scale[-(1:4)])) + 2 * prior(log(0.01)) - prior(ls[[1L]]) - prior(ls[[2L]])
    check$density_difference <- j_form$value - j_plain$value
    check$hand <- hand
    check$error <- check$density_difference - hand
  }
  proof$K0b <- check
  cat(sprintf("K0b: %d scales (%d own, %d free); mapping by hand %s; shared fixed at %s; released (> 0.03) dosage %d, curvature %d; density error %.2g\n",
              check$n_scales, check$n_own, check$n_free, check$mapping_by_hand, paste(signif(check$shared_fixed, 4), collapse = ", "),
              check$released_dosage, check$released_curvature, if (is.null(check$error)) NA else check$error))
  if (!is.null(check$driver_own_dosage)) cat(sprintf("K0b: the driver's own dosage / curvature scale %s / %s\n",
                                                     paste(signif(check$driver_own_dosage, 3), collapse = ","),
                                                     paste(signif(check$driver_own_curvature, 3), collapse = ",")))
}

# ---- K0c: the stored path and the stage gains ------------------------------------------------------
if (has("K0c") || has("K0cT2")) {
  screen <- fit$diagnostics$driver_screen
  stages <- screen$stages
  constant <- log(0.01)^2 / (2 * 1.5^2)
  # G by hand from the V's: V(S) of the stage's current fit (S_0's V for stage 1, the chosen candidate's
  # V of the stage before otherwise), minus V(S + k), plus C when S is empty.
  v_current <- numeric(nrow(stages))
  for (s in unique(stages$stage)) {
    v_current[stages$stage == s] <- if (s == 1L) screen$V0 else stages$V[stages$stage == s - 1L & stages$chosen]
  }
  g_hand <- v_current - stages$V + constant * (stages$S_before == "")
  eligible_hand <- stages$status == "ok" & !is.na(stages$min_eigen) & stages$min_eigen >= 2e-3 & is.finite(g_hand)
  chosen_hand <- unlist(lapply(split(seq_len(nrow(stages)), stages$stage), function(rows) {
    pick <- rep(FALSE, length(rows))
    if (any(eligible_hand[rows])) pick[which(eligible_hand[rows])[[which.max(g_hand[rows][eligible_hand[rows]])]]] <- TRUE
    pick
  }), use.names = FALSE)
  # The candidates: the largest absolute dosage coefficients of the stage's current fit, outside S.
  check <- list(constant = screen$constant, constant_hand = constant, V0 = screen$V0,
                G_error = max(abs(stages$G - g_hand), na.rm = TRUE), G_na_same = identical(is.na(stages$G), is.na(g_hand)),
                eligible_by_hand = identical(stages$eligible, eligible_hand),
                chosen_by_hand = identical(stages$chosen, chosen_hand),
                returned_stage = screen$returned_stage, returned_chromosomes = screen$returned_chromosomes,
                path = screen$path, stages = stages)
  # The returned fit at the threshold: the first stage s with g_s <= T or no eligible candidate gives F(S_{s-1}).
  threshold <- screen$threshold
  gains <- screen$path$gain[-1L]
  first_stop <- which(is.na(gains) | !(gains > threshold))
  check$returned_by_hand <- if (length(first_stop)) first_stop[[1L]] - 1L else length(gains)
  if (!is.null(fit$driver_screen_path)) {
    path_fits <- fit$driver_screen_path
    check$path_reached <- vapply(path_fits, Negate(is.null), logical(1))
    check$path_settings <- lapply(path_fits, function(f) f$settings$driver_chromosomes)
    # S_0 is the fit without the screen: the default fit for K0c alone (check 2's or W1.1's), else a direct fit
    # with the variant's other arguments
    others <- extra[setdiff(names(extra), "driver_screen")]
    s0 <- path_fits$S0
    s0 <- s3_attach_data(s0, fit$data)
    direct0 <- if (variant == "K0c" && !is.null(default_fit)) default_fit else s3_call(dataset, others)
    check$S0_identical_default <- identical(s3_without_seconds(s0), s3_without_seconds(direct0))
    # the returned fit is the path fit of the returned stage, with the screen's additions
    returned <- path_fits[[check$returned_by_hand + 1L]]
    returned <- s3_attach_data(returned, fit$data)
    check$returned_identical_path <- identical(s3_strip(fit, "driver_screen", "driver_screen", "driver_screen_path"),
                                               s3_strip(returned))
    # every stored path fit rebuilds
    check$path_rebuild <- vapply(path_fits[check$path_reached], function(f) {
      f <- s3_attach_data(f, fit$data)
      s3_rebuild_pass(s3_rebuild_check(f))
    }, logical(1))
    # S_1 against a direct "driver known" fit with the same chromosomes (driver data sets: check 2's fit)
    if (isTRUE(check$path_reached[["S1"]])) {
      s1 <- path_fits$S1
      s1 <- s3_attach_data(s1, fit$data)
      direct <- if (variant == "K0c") default_of("driver")
      if (is.null(direct) || !identical(as.integer(direct$settings$driver_chromosomes), as.integer(s1$settings$driver_chromosomes))) {
        direct <- s3_call(dataset, c(others, list(driver_chromosomes = s1$settings$driver_chromosomes)))
      }
      check$S1_identical_driver_known <- identical(s3_without_seconds(s1), s3_without_seconds(direct))
    }
  }
  if (identical(dataset$role, "driver")) check$true_driver <- dataset$driver$chr
  proof$K0c <- check
  cat(sprintf("K0c: C %.7f (hand %.7f), V0 %.4f; G by hand error %.2g; eligible by hand %s; chosen by hand %s; returned stage %d (by hand %d)\n",
              check$constant, constant, check$V0, check$G_error, check$eligible_by_hand, check$chosen_by_hand,
              check$returned_stage, check$returned_by_hand))
  print(stages[c("stage", "S_before", "chromosome", "abs_dosage", "status", "convergence", "min_eigen", "V", "G", "eligible", "chosen", "moved", "seconds")],
        row.names = FALSE)
  print(screen$path, row.names = FALSE)
  if (!is.null(check$S0_identical_default)) cat("K0c: S_0 identical to the default fit:", check$S0_identical_default,
                                                "; returned = path fit:", check$returned_identical_path,
                                                "; path fits rebuild:", paste(check$path_rebuild, collapse = ","),
                                                "; S_1 identical to a driver-known fit:", check$S1_identical_driver_known, "\n")
  if (!is.null(check$true_driver)) cat("K0c: true driver", paste(check$true_driver, collapse = ","), "\n")
}

# ---- A0s: both starts and the rule's choice ------------------------------------------------------------
if (has("A0s")) {
  table <- fit$diagnostics$scale_search
  usable <- table$status == "ok" & is.finite(table$posterior_objective)
  accepted <- usable & table$convergence == 0
  healthy <- usable & table$min_eigen >= 2e-3
  pool <- if (any(accepted)) accepted else if (any(healthy)) healthy else usable
  kept_hand <- which(pool)[[which.min(table$posterior_objective[pool])]]
  check <- list(table = table, rule = fit$diagnostics$scale_search_rule, kept_by_hand = table$start[[kept_hand]],
                kept = table$start[table$kept], kept_agrees = identical(table$start[table$kept], table$start[[kept_hand]]))
  starts <- fit$scale_search_fits
  first <- starts$first; first <- s3_attach_data(first, fit$data)
  if (!is.null(default_fit)) check$first_identical_default <- identical(s3_without_seconds(first), s3_without_seconds(default_fit))
  if (!is.null(starts$second)) {
    second <- starts$second; second <- s3_attach_data(second, fit$data)
    check$second_setting <- second$settings$scale_search
    check$second_start_values <- exp(karst:::sparse_joint_problem(second$data, second$settings)$parameters$log_scale)
    check$second_rebuild <- s3_rebuild_pass(s3_rebuild_check(second))
  }
  returned <- starts[[kept_hand]]; returned <- s3_attach_data(returned, fit$data)
  check$returned_identical_kept <- identical(s3_strip(fit, "scale_search", c("scale_search", "scale_search_rule"), "scale_search_fits"),
                                             s3_strip(returned, "scale_search"))
  proof$A0s <- check
  print(table, row.names = FALSE)
  cat(sprintf("A0s: rule \"%s\"; kept %s, by hand %s; first start identical to the default fit %s; second start values %s; returned = kept start's fit %s\n",
              check$rule, check$kept, check$kept_by_hand, check$first_identical_default,
              paste(signif(check$second_start_values, 3), collapse = ","), check$returned_identical_kept))
}
if (has("A0s2")) {
  proof$A0s2 <- list(start_values = exp(karst:::sparse_joint_problem(fit$data, fit$settings)$parameters$log_scale),
                     scales = fit$trend$scales)
  cat("A0s2: start", paste(signif(proof$A0s2$start_values, 3), collapse = ","), "; fitted scales",
      paste(signif(fit$trend$scales, 3), collapse = ","), "\n")
}

# ---- K1a and the wide pool: the pool, m0, mu and the pooled prior ------------------------------------
if (has("K1a") || has("K1aw")) {
  wide <- has("K1aw")
  plain <- fit$settings[setdiff(names(fit$settings), "initial_pool")]
  j_form <- s3_joint_at(fit)
  j_plain <- s3_joint_at(fit, settings = plain)
  td <- j_plain$problem$tmb_data
  fed <- s3_fed(td)
  later <- td$y0 == 0 & td$y1 > 0
  pool_hand <- later & (wide | !fed)
  labels <- j_plain$problem$domain$labels
  m0_hand <- log(sum(td$y0)) + log(1e-5)
  never_seen <- td$y0 == 0 & td$y1 == 0
  mu <- if (is.null(fit$posterior$zeta_level)) NA_real_ else fit$posterior$zeta_level
  zeta <- fit$posterior$zeta
  hand <- if (any(pool_hand)) {
    sum(-stats::dnorm(zeta[pool_hand], mu, 1, log = TRUE)) -
      sum(-stats::dnorm(zeta[pool_hand & !fed], td$zeta_prior_mean[pool_hand & !fed], td$zeta_prior_sd[pool_hand & !fed], log = TRUE)) -
      sum(-stats::dnorm(as.numeric(j_plain$report$balance_residual)[pool_hand & fed], 0, 1, log = TRUE)) -
      stats::dnorm(mu, m0_hand, 3, log = TRUE)
  } else 0
  check <- list(
    pooled = sum(pool_hand), pooled_fed = sum(pool_hand & fed), pooled_majors = sum(pool_hand & seq_along(fed) <= td$n_major),
    pool_by_hand = identical(sort(fit$diagnostics$initial_pool_states$karyotype), sort(labels[pool_hand])),
    diagnostics = fit$diagnostics$initial_pool, states = fit$diagnostics$initial_pool_states,
    m0 = j_form$problem$tmb_data$pool_mean, m0_hand = m0_hand,
    m0_equals_never_seen_mean = if (any(never_seen)) unique(td$zeta_prior_mean[never_seen]) else NA_real_,
    balance_residual_pooled_fed = if (any(pool_hand & fed)) max(abs(as.numeric(j_form$report$balance_residual)[pool_hand & fed])) else NA_real_,
    density_difference = j_form$value - j_plain$value, hand = hand, error = (j_form$value - j_plain$value) - hand)
  if (!any(pool_hand) && !is.null(default_fit)) {
    check$empty_pool_identical_default <- identical(s3_strip(fit, "initial_pool", c("initial_pool", "initial_pool_states")),
                                                    s3_without_seconds(default_fit))
  }
  # the true levels of the pooled majors at the first time point (driver study truth), for orientation
  truth <- dataset$truth$frequency_t0
  if (!is.null(truth)) {
    f0 <- truth[labels[pool_hand]]; f0[is.na(f0)] <- 0
    check$true_log_expected_t0 <- log(unname(f0) * sum(dataset$counts[, 1L]))
  }
  proof[[if (wide) "K1aw" else "K1a"]] <- check
  cat(sprintf("%s: pooled %d (fed %d, majors %d), pool by hand %s; m0 %.6f (hand %.6f, never-seen prior mean %s); mu %.4f sd %.4f;\n     max |balance residual| of pooled fed states %s; J(form) - J(default) %.10f, by hand %.10f, error %.2g\n",
              if (wide) "K1aw" else "K1a", check$pooled, check$pooled_fed, check$pooled_majors, check$pool_by_hand,
              check$m0, m0_hand, paste(signif(check$m0_equals_never_seen_mean, 8), collapse = ","),
              check$diagnostics[["level"]], check$diagnostics[["level_sd"]], format(check$balance_residual_pooled_fed),
              check$density_difference, hand, check$error))
  if (!is.null(check$empty_pool_identical_default)) cat("K1a: empty pool, identical to the default fit:", check$empty_pool_identical_default, "\n")
}

# ---- K1d: the two conditional values and the bracket ---------------------------------------------------
if (has("K1d")) {
  table <- fit$unseen_range
  scenarios <- fit$diagnostics$unseen_range$scenarios
  check <- list(table = table, scenarios = scenarios, reference = fit$diagnostics$unseen_range$reference)
  # the fit without K1d's output is the fit without the option: the default fit for K1d alone, the "driver
  # known" fit for K1d+A1, else a direct fit with the variant's other arguments
  base <- if (variant == "K1d") default_fit else if (variant == "K1d+A1") default_of("driver") else
    s3_call(dataset, extra[setdiff(names(extra), "unseen_range")])
  if (!is.null(base)) {
    check$without_output_identical <- identical(s3_strip(fit, "unseen_range", "unseen_range", "unseen_range"),
                                                s3_without_seconds(base))
  }
  if (nrow(table)) {
    # the pins hold at the scenario's mode, recomputed here through sparse_joint_rebuild()
    problem <- karst:::sparse_joint_problem(fit$data, fit$settings)
    unseen <- match(table$karyotype, problem$domain$labels)
    pin_mode <- vapply(c(bound = log(-log(0.05)), new = -40), function(pin) {
      m <- problem$tmb_data$zeta_prior_mean; s <- problem$tmb_data$zeta_prior_sd
      m[unseen] <- pin; s[unseen] <- 0.01
      pool <- problem$tmb_data$zeta_pool
      start <- fit; start$posterior$zeta[unseen] <- pin
      r <- tryCatch(karst:::sparse_joint_rebuild(start, zeta_prior_mean = m, zeta_prior_sd = s,
                                                 zeta_pool = if (any(pool == 1L)) replace(pool, unseen, 0L)),
                    error = function(e) NULL)
      if (is.null(r)) return(NA_real_)
      max(abs(r$solver$mode[r$solver$names == "zeta"][unseen] - pin))
    }, numeric(1))
    check$pin_mode_distance <- pin_mode
    # C1 and the bracket of NOTE_P1 5.3 (with F9), against the truth of the driver study
    truth <- dataset$nodes$truth_rate[match(problem$domain$labels, dataset$nodes$karyotype)]
    w <- ifelse(seq_along(truth) <= problem$domain$n_major, problem$total, 0)
    truth_rel <- truth - sum(w * truth, na.rm = TRUE) / sum(w[!is.na(truth)])
    attainable <- table$new_attainable %in% TRUE
    lo_end <- ifelse(attainable & table$relative_fitness_new < table$relative_fitness_bound, "new", "bound")
    lower <- ifelse(lo_end == "new", table$relative_fitness_new - 1.96 * table$relative_sd_new,
                    table$relative_fitness_bound - 1.96 * table$relative_sd_bound)
    upper <- ifelse(!attainable, Inf, ifelse(lo_end == "new", table$relative_fitness_bound + 1.96 * table$relative_sd_bound,
                                             table$relative_fitness_new + 1.96 * table$relative_sd_new))
    check$order <- ifelse(attainable, table$relative_fitness_bound <= table$relative_fitness_new, NA)
    check$truth <- truth_rel[unseen]
    check$in_bracket <- check$truth >= lower & check$truth <= upper
    check$bracket <- data.frame(karyotype = table$karyotype, truth = check$truth, lower = lower, upper = upper,
                                order = check$order, in_bracket = check$in_bracket, stringsAsFactors = FALSE)
  }
  proof$K1d <- check
  op <- options(width = 250)
  print(table, row.names = FALSE)
  print(scenarios, row.names = FALSE)
  if (!is.null(check$bracket)) print(check$bracket, row.names = FALSE)
  options(op)
  cat("K1d: without its output identical to the fit without the option:", format(check$without_output_identical),
      "; pinned zeta at the scenario modes within",
      if (is.null(check$pin_mode_distance)) "- (nothing pinned)" else paste(signif(check$pin_mode_distance, 3), collapse = " / "),
      "of the pins\n")
  if (!is.null(fit$diagnostics$initial_pool)) print(fit$diagnostics$initial_pool)
}

out$proof <- proof
s3_save(out, "opt", variant, paste0(id, ".rds"))
cat("saved\n")
