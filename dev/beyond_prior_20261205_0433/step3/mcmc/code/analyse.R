# W3.4c: the quantities, d and r (Part 1), the medians (Part 2), evaluability and the verdict of NOTE_P0 section 6.
source("/Users/4482173/Documents/GitHub/karst/dev/beyond_prior_20261205_0433/step3/mcmc/code/common.R")
suppressPackageStartupMessages(library(rstan))

dfile <- function(part, model, id) file.path(MC, "draws", sprintf("%s__%s__%s.rds", part, model, id))

# R-hat (rank-normalised split R-hat, rstan::Rhat) and bulk ESS (rstan::ess_bulk) of each column of a draws array
# (iterations x chains x quantities).
diagnose <- function(arr) {
  k <- dim(arr)[3]
  data.frame(quantity = dimnames(arr)[[3]],
             rhat = vapply(seq_len(k), function(j) rstan::Rhat(arr[, , j]), 0),
             ess_bulk = vapply(seq_len(k), function(j) rstan::ess_bulk(arr[, , j]), 0),
             stringsAsFactors = FALSE)
}

part1 <- function(id, model) {
  f <- dfile("part1", model, id)
  if (!file.exists(f)) return(NULL)
  run <- readRDS(f)
  fit <- readRDS(fit_path(id, model))$fit
  arr <- run$draws
  pars <- dimnames(arr)[[3]]
  sampled <- arr[, , pars != "lp__", drop = FALSE]
  stopifnot(dim(sampled)[3] == length(run$par_names))
  nm <- run$par_names
  info <- run$problem_info
  # (i) the 44 dosage and curvature coefficients (groups 1 and 2)
  coef_pos <- which(nm == "coef")
  sel <- which(info$coef_group %in% c(1L, 2L))
  stopifnot(length(sel) == 44L)
  coef_draws <- sampled[, , coef_pos[sel], drop = FALSE]
  coef_names <- paste0(rep(c("dosage_chr", "curvature_chr"), each = 22), rep(1:22, 2))
  dimnames(coef_draws)[[3]] <- coef_names
  coef_fit <- as.numeric(fit$trend$coefficients)[sel]
  coef_sd <- sqrt(diag(fit$trend$covariance))[sel]
  # (ii) the relative fitness of each major, as predict() computes it: (2 P_ii - 1) exp(g_i) minus the count-weighted
  # mean over the majors; fit-side sd relative_sd_model
  nmaj <- info$n_major
  g_pos <- which(nm == "g")[seq_len(nmaj)]
  self <- 2 * exp(info$log_self[seq_len(nmaj)]) - 1
  stopifnot(isTRUE(all.equal(self, (fit$summary$fitness_mean / exp(fit$summary$log_birth_mean))[seq_len(nmaj)])))
  w <- info$total[seq_len(nmaj)]; w <- w / sum(w)
  fitness <- sweep(exp(sampled[, , g_pos, drop = FALSE]), 3, self, "*")
  ref <- apply(fitness, c(1, 2), function(x) sum(w * x))
  rel <- sweep(fitness, c(1, 2), ref, "-")
  dimnames(rel)[[3]] <- paste0("relfit_major", seq_len(nmaj))
  stopifnot(all(fit$summary$major[seq_len(nmaj)]))
  rel_fit <- fit$summary$relative_fitness[seq_len(nmaj)]
  rel_sd <- fit$summary$relative_sd_model[seq_len(nmaj)]
  # check: the fit's relative fitness from the stored g by the same formula
  g_fit <- fit$posterior$g[seq_len(nmaj)]
  chk <- self * exp(g_fit) - sum(w * self * exp(g_fit))
  q <- abind_last(coef_draws, rel)
  value <- c(coef_fit, rel_fit); model_sd <- c(coef_sd, rel_sd)
  mcmc_mean <- apply(q, 3, mean); mcmc_sd <- apply(q, 3, sd)
  tab <- data.frame(dataset_id = id, model = model, quantity = dimnames(q)[[3]],
                    kind = c(rep("coefficient", 44), rep("relative_fitness", nmaj)),
                    fit_value = value, fit_model_sd = model_sd, mcmc_mean = mcmc_mean, mcmc_sd = mcmc_sd,
                    d = abs(mcmc_mean - value) / mcmc_sd, r = model_sd / mcmc_sd, stringsAsFactors = FALSE)
  qd <- diagnose(q)
  tab$rhat <- qd$rhat; tab$ess_bulk <- qd$ess_bulk
  all_d <- diagnose(sampled)
  big_fit <- which.max(abs(coef_fit)); big_mcmc <- which.max(abs(mcmc_mean[1:44]))
  summary <- data.frame(
    dataset_id = id, model = model, n_quantities = nrow(tab), n_sampled = dim(sampled)[3],
    divergent = run$divergent, treedepth_max = run$treedepth_max,
    rhat_max_all = max(all_d$rhat), ess_bulk_min_all = min(all_d$ess_bulk),
    rhat_max_q = max(qd$rhat), ess_bulk_min_q = min(qd$ess_bulk),
    # ruling 06:33: evaluable over the compared quantities (no divergence in the whole run); all parameters beside
    evaluable = max(qd$rhat) <= 1.01 && min(qd$ess_bulk) >= 400 && run$divergent == 0,
    evaluable_all_parameters = max(all_d$rhat) <= 1.01 && min(all_d$ess_bulk) >= 400 && run$divergent == 0,
    share_d_le_0.5 = mean(tab$d <= 0.5), largest_coef = coef_names[big_fit], d_largest = tab$d[big_fit],
    largest_coef_by_mcmc = coef_names[big_mcmc], d_largest_by_mcmc = tab$d[big_mcmc],
    share_r_in = mean(tab$r >= 0.67 & tab$r <= 1.5), wall_s = run$wall, sampling_s_max = max(run$elapsed[, 2]),
    relfit_check_max = max(abs(chk - rel_fit)), stringsAsFactors = FALSE)
  summary$pass_T1 <- summary$share_d_le_0.5 >= 0.95
  summary$pass_T2 <- summary$d_largest <= 1
  summary$pass_T3 <- summary$share_r_in >= 0.90
  summary$pass <- summary$pass_T1 && summary$pass_T2 && summary$pass_T3
  list(table = tab, summary = summary, all = cbind(dataset_id = id, model = model, all_d))
}

abind_last <- function(a, b) {
  out <- array(NA_real_, c(dim(a)[1:2], dim(a)[3] + dim(b)[3]))
  out[, , seq_len(dim(a)[3])] <- a; out[, , dim(a)[3] + seq_len(dim(b)[3])] <- b
  dimnames(out) <- list(NULL, NULL, c(dimnames(a)[[3]], dimnames(b)[[3]]))
  out
}

# the median of each log scale from the grid's marginal cumulative weights (linear interpolation between grid points;
# the cumulative weight at a grid point is the marginal mass at and below it)
grid_median <- function(axis, mass) {
  cw <- cumsum(mass) / sum(mass)
  k <- which(cw >= 0.5)[1]
  if (k == 1L) return(axis[1])
  axis[k - 1] + (0.5 - cw[k - 1]) / (cw[k] - cw[k - 1]) * (axis[k] - axis[k - 1])
}

part2 <- function(id, model) {
  f <- dfile("part2", model, id); g <- file.path(MC, "draws", sprintf("grid__%s__%s.rds", model, id))
  if (!file.exists(f) || !file.exists(g)) return(NULL)
  run <- readRDS(f); grid <- readRDS(g)
  fit <- readRDS(fit_path(id, model))$fit
  arr <- run$draws
  sampled <- arr[, , dimnames(arr)[[3]] != "lp__", drop = FALSE]
  ls <- which(run$par_names == "log_scale"); stopifnot(length(ls) == 3L)
  scales <- sampled[, , ls, drop = FALSE]; dimnames(scales)[[3]] <- c("dosage", "curvature", "residual")
  all_d <- diagnose(sampled); sd_ <- diagnose(scales)
  mc_median <- apply(scales, 3, median)
  G <- grid$grid
  finite <- is.finite(G$objective)
  wt <- ifelse(finite, exp(-(G$objective - min(G$objective[finite]))), 0)
  axis <- grid$axis
  gm <- vapply(c("dosage", "curvature", "residual"), function(s) {
    mass <- vapply(axis, function(a) sum(wt[abs(G[[s]] - a) < 1e-9]), 0)
    grid_median(axis, mass)
  }, 0)
  best <- which.min(ifelse(finite, G$objective, Inf))
  fitted <- log(as.numeric(fit$trend$scales[c("dosage", "curvature", "residual")]))
  tab <- data.frame(dataset_id = id, model = model, scale = names(gm), fitted_log_scale = fitted,
                    grid_mode = as.numeric(unlist(G[best, c("dosage", "curvature", "residual")])),
                    grid_median = gm, mcmc_median = mc_median, difference = gm - mc_median,
                    mcmc_q05 = apply(scales, 3, quantile, 0.05), mcmc_q95 = apply(scales, 3, quantile, 0.95),
                    rhat = sd_$rhat, ess_bulk = sd_$ess_bulk, stringsAsFactors = FALSE)
  summary <- data.frame(dataset_id = id, model = model, n_sampled = dim(sampled)[3], divergent = run$divergent,
                        treedepth_max = run$treedepth_max, rhat_max_all = max(all_d$rhat),
                        ess_bulk_min_all = min(all_d$ess_bulk), rhat_max_q = max(sd_$rhat), ess_bulk_min_q = min(sd_$ess_bulk),
                        evaluable = max(sd_$rhat) <= 1.01 && min(sd_$ess_bulk) >= 400 && run$divergent == 0,
                        evaluable_all_parameters = max(all_d$rhat) <= 1.01 && min(all_d$ess_bulk) >= 400 && run$divergent == 0,
                        grid_nonfinite = sum(!finite), grid_min_objective = min(G$objective[finite]),
                        fit_posterior_objective = fit$diagnostics$posterior_objective,
                        max_abs_difference = max(abs(gm - mc_median)), pass = all(abs(gm - mc_median) <= 0.25),
                        wall_s = run$wall, grid_wall_s = grid$wall, stringsAsFactors = FALSE)
  list(table = tab, summary = summary, all = cbind(dataset_id = id, model = model, all_d))
}

collect <- function() {
  p1 <- p2 <- list()
  for (id in DATASETS$dataset_id) for (m in names(MODELS)) {
    a <- part1(id, m); if (!is.null(a)) p1[[length(p1) + 1]] <- a
    b <- part2(id, m); if (!is.null(b)) p2[[length(p2) + 1]] <- b
  }
  w <- function(x, name) utils::write.table(x, file.path(MC, "tables", name), sep = "\t", quote = FALSE, row.names = FALSE)
  if (length(p1)) {
    w(do.call(rbind, lapply(p1, `[[`, "table")), "part1_quantities.tsv")
    w(do.call(rbind, lapply(p1, `[[`, "summary")), "part1_summary.tsv")
    w(do.call(rbind, lapply(p1, `[[`, "all")), "part1_all_parameters.tsv")
  }
  if (length(p2)) {
    w(do.call(rbind, lapply(p2, `[[`, "table")), "part2_scales.tsv")
    w(do.call(rbind, lapply(p2, `[[`, "summary")), "part2_summary.tsv")
    w(do.call(rbind, lapply(p2, `[[`, "all")), "part2_all_parameters.tsv")
  }
  invisible(list(p1 = p1, p2 = p2))
}

if (sys.nframe() == 0L) {
  x <- collect()
  options(width = 250)
  if (length(x$p1)) print(do.call(rbind, lapply(x$p1, `[[`, "summary")))
  if (length(x$p2)) { print(do.call(rbind, lapply(x$p2, `[[`, "summary"))); print(do.call(rbind, lapply(x$p2, `[[`, "table"))) }
}
