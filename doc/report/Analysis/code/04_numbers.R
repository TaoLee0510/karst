# Every number the explainer document cites, read from the example fits.
#   Rscript 04_numbers.R LIB RESULTS_DIR COMMIT
# Writes RESULTS_DIR/numbers.json (key -> formatted text). COMMIT: the karst
# commit installed in LIB.
args <- commandArgs(TRUE)
.libPaths(c(args[[1]], .libPaths())); library(karst); library(jsonlite)
res <- args[[2]]
N <- list()
N$commit <- args[[3]]; N$karst_version <- as.character(packageVersion("karst"))
put <- function(key, value) { N[[key]] <<- as.character(value) }
fx <- function(x, d = 3) formatC(x, format = "f", digits = d)
fs <- function(x, d = 3) formatC(signif(x, d), format = "fg", digits = d, flag = "#")
fi <- function(x) format(round(x), big.mark = ",", scientific = FALSE, trim = TRUE)
fp <- function(x, d = 1) paste0(formatC(100 * x, format = "f", digits = d), "%")
# x in TeX scientific notation, for use inside $...$: 9.97\times10^{-5}
ftex <- function(x, d = 2) { e <- floor(log10(abs(x))); sprintf("%.*f\\times10^{%d}", d, x / 10^e, e) }

## the example input ---------------------------------------------------------------
input <- "/Users/4482173/Documents/GitHub/karst/benchmark/rc_1.1.4/data/paper/processed/salehi/alfak_inputs/SA609_X7_l_4_d1_2_d2_1.Rds"
yi <- readRDS(input); x <- yi$x[rowSums(yi$x) > 0, ]
times <- as.numeric(colnames(x)) * yi$dt
put("ex_name", "SA609_X7_l_4_d1_2_d2_1"); put("ex_tp", ncol(x)); put("ex_dt", yi$dt)
put("ex_passages", paste0("X", colnames(x)[1], "–X", colnames(x)[ncol(x)]))
put("ex_times", paste(times, collapse = ", ")); put("ex_cells", paste(colSums(x), collapse = ", "))
put("ex_karyotypes", fi(nrow(x))); put("ex_once", fp(mean(rowSums(x) == 1), 0))

## two time points --------------------------------------------------------------------
fit <- readRDS(file.path(res, "fit_two.rds")); s <- fit$summary; dg <- fit$diagnostics
ends <- fit$data$counts
put("two_karyotypes", fi(nrow(ends))); put("two_cells0", sum(ends[, 1])); put("two_cells1", sum(ends[, 2]))
put("two_T", fit$data$dt); put("max_cn", dg$max_cn); put("min_cn", dg$min_cn)
put("two_seconds", fi(dg$seconds))
cov <- dg$domain_coverage
put("n_major", dg$n_major); put("n_states", fi(dg$n_states)); put("n_neighbours", fi(dg$n_states - dg$n_major))
put("n_edges", fi(dg$n_edges)); put("dropped_k", fi(dg$dropped_karyotypes)); put("dropped_cells", fi(dg$dropped_cells))
put("cells_in0", cov$cells_in_domain[1]); put("cells_in1", cov$cells_in_domain[2])
put("frac_in0", fp(cov$fraction[1], 0)); put("frac_in1", fp(cov$fraction[2], 0))
put("frac_out0", fp(1 - cov$fraction[1], 0))
put("cand0", cov$major_candidates[1]); put("cand1", cov$major_candidates[2])
put("med_out0", cov$median_distance_outside[1]); put("med_out1", cov$median_distance_outside[2])
observed <- s$count_t0 + s$count_t1 > 0
put("dom_observed", fi(sum(observed & !s$major))); put("dom_unobserved", fi(sum(!observed)))
put("one_step_per_major", 2 * 22)
# the largest major
tot <- s$count_t0 + s$count_t1
top <- which.max(ifelse(s$major, tot, -1))
put("top_label", s$karyotype[top]); put("top_y0", s$count_t0[top]); put("top_y1", s$count_t1[top])
put("top_share", fp(max(s$count_t0[top] / sum(ends[, 1]), s$count_t1[top] / sum(ends[, 2])), 1))
put("top_e0", fx(s$expected_t0[top], 1)); put("top_e1", fx(s$expected_t1[top], 1))
# majors that appear at one time point only
put("major_only_one", sum(s$major & (s$count_t0 == 0 | s$count_t1 == 0)))
# kernel of the largest major
cn <- karst:::parse_karyotypes(s$karyotype)
kern <- karst:::sparse_division_kernel(cn, fit$data$beta)
pii <- exp(kern$log_self[top]); put("top_pii", formatC(pii, format = "f", digits = 6))
put("top_copies", sum(cn[top, ])); put("top_2pii1", formatC(2 * pii - 1, format = "f", digits = 6))
e <- which(kern$from == top)
# a neighbour that gains one copy, and one that loses one
dif <- cn[kern$to[e], , drop = FALSE] - matrix(cn[top, ], length(e), ncol(cn), byrow = TRUE)
# a gain on the chromosome with the most copies, a loss on one with two copies
chr_e <- apply(dif != 0, 1, which)
gain <- e[which(rowSums(dif) == 1 & cn[top, chr_e] == max(cn[top, ]))[1]]
loss <- e[which(rowSums(dif) == -1 & cn[top, chr_e] == 2)[1]]
chr_of <- function(edge) which(cn[kern$to[edge], ] != cn[top, ])
put("gain_chr", chr_of(gain)); put("gain_from", cn[top, chr_of(gain)]); put("gain_pij", ftex(exp(kern$log_prob[gain])))
put("loss_chr", chr_of(loss)); put("loss_from", cn[top, chr_of(loss)]); put("loss_pij", ftex(exp(kern$log_prob[loss])))
put("edges_per_major", length(e))
# majors seen at both time points: the one that fell most and the one that rose most
both <- which(s$major & s$count_t0 > 0 & s$count_t1 > 0)
change <- log((s$count_t1[both] / sum(ends[, 2])) / (s$count_t0[both] / sum(ends[, 1])))
for (k in c("down", "up")) {
  i <- both[if (k == "down") which.min(change) else which.max(change)]
  put(paste0("maj_", k, "_y0"), s$count_t0[i]); put(paste0("maj_", k, "_y1"), s$count_t1[i])
  put(paste0("maj_", k, "_rho"), fx(s$relative_fitness[i], 3))
  put(paste0("maj_", k, "_rate"), fx(log((s$count_t1[i] / sum(ends[, 2])) / (s$count_t0[i] / sum(ends[, 1]))) / fit$data$dt, 3))
}
# the fitted landscape
sc <- fit$trend$scales
put("sig_d", fs(sc[["dosage"]])); put("sig_c", fs(sc[["curvature"]])); put("sig_r", fs(sc[["residual"]]))
put("sig_i", fs(sc[["interaction"]]))
put("n_coef", length(fit$trend$coefficients)); put("gamma0", fx(fit$trend$coefficients[1], 3))
put("b_fitted", fx(dg$fitted_birth_rate, 2)); put("theta1", fx(fit$posterior$theta1, 2))
put("centre_c1", fx(fit$trend$centre[1], 2)); put("centre_c3", fx(fit$trend$centre[3], 2))
# relative fitness: classes
rf <- s$relative_fitness
put("rho_top", fx(rf[top], 4)); put("g_top", fx(s$log_birth_mean[top], 3)); put("d_top", fx(s$fitness_mean[top], 3))
R <- s$fitness_mean[top] - rf[top]; put("R_ref", fx(R, 3))
med <- function(v) fx(stats::median(v), 4)
put("rho_major_med", med(rf[s$major])); put("rho_obs_med", med(rf[observed & !s$major])); put("rho_unobs_med", med(rf[!observed]))
put("rho_unobs_min", fx(min(rf[!observed]), 4)); put("rho_unobs_max", fx(max(rf[!observed]), 4))
# examples for uncertainty: the largest major, an observed non-major and an unobserved neighbour of the largest major
nb_top <- kern$to[e]
obs_nm <- which(observed & !s$major); obs_ex <- obs_nm[which.max(tot[obs_nm])]
unobs_nb <- nb_top[!observed[nb_top]]; unobs_ex <- unobs_nb[which.min(abs(rf[unobs_nb] - stats::median(rf[unobs_nb])))]
cal <- fit$trend$calibration
ex <- list(major = top, observed = obs_ex, unobserved = unobs_ex)
for (k in names(ex)) {
  i <- ex[[k]]
  put(paste0("u_", k, "_label"), s$karyotype[i]); put(paste0("u_", k, "_y"), paste0(s$count_t0[i], ", ", s$count_t1[i]))
  put(paste0("u_", k, "_rho"), fx(rf[i], 4)); put(paste0("u_", k, "_s"), fx(s$relative_sd_model[i], 4))
  put(paste0("u_", k, "_st"), fx(s$relative_sd[i], 4)); put(paste0("u_", k, "_dist"), s$shell[i])
  kappa <- if (observed[i]) cal[["deficit"]] else cal[["deficit_unobserved"]]
  check <- sqrt(s$relative_sd_model[i]^2 + (kappa * rf[i])^2 + (cal[["floor"]] * 1 * (1 + s$shell[i]))^2)
  put(paste0("u_", k, "_kappa"), kappa); put(paste0("u_", k, "_check"), fx(check, 4))
  put(paste0("u_", k, "_e0"), fs(s$expected_t0[i], 3)); put(paste0("u_", k, "_e1"), fs(s$expected_t1[i], 3))
  put(paste0("u_", k, "_g"), fx(s$log_birth_mean[i], 3)); put(paste0("u_", k, "_gsd"), fx(s$log_birth_sd[i], 3))
}
put("unobs_nb_n", length(unobs_nb)); put("nb_top_n", length(nb_top))
put("unobs_chr", which(cn[unobs_ex, ] != cn[top, ])); put("unobs_dir", ifelse(sum(cn[unobs_ex, ] - cn[top, ]) > 0, "gains", "loses"))
put("unobs_dir_zh", ifelse(sum(cn[unobs_ex, ] - cn[top, ]) > 0, "多", "少"))
# share of states whose calibrated interval excludes 0: none by construction
put("cal_floor", cal[["floor"]]); put("cal_kappa", cal[["deficit"]]); put("cal_kappa_u", cal[["deficit_unobserved"]])
# optimisation and history
op <- dg$optimisation
put("opt_evals", op$evaluations); put("opt_status", op$status); put("opt_msg", op$nlminb_message)
put("opt_min_eigen", fs(op$min_eigen)); put("opt_grad", fs(op$projected_gradient, 2))
put("objective", fx(dg$objective, 2)); put("history", dg$history)
hp <- dg$history_profile
for (i in seq_len(nrow(hp))) {
  put(paste0("h", i, "_h"), hp$history[i]); put(paste0("h", i, "_obj"), fx(hp$posterior_objective[i], 2))
  put(paste0("h", i, "_diff"), fx(hp$posterior_objective[i] - min(hp$posterior_objective, na.rm = TRUE), 2))
  put(paste0("h", i, "_conv"), hp$convergence[i])
}
put("n_hist", nrow(hp))
# Laplace parts
lp <- readRDS(file.path(res, "laplace_at_hat.rds"))
put("lap_obj", fx(lp$at_hat[["objective"]], 2)); put("lap_joint", fx(lp$at_hat[["joint_at_mode"]], 2))
put("lap_halfdet", fx(lp$at_hat[["half_log_det"]], 2)); put("lap_n", fi(lp$at_hat[["n_latent"]]))
put("lap_npi", fx(0.5 * lp$at_hat[["n_latent"]] * log(2 * pi), 2))
put("hess_dim", fi(lp$at_hat[["hessian_dim"]])); put("hess_nz", fi(lp$at_hat[["hessian_nonzero"]]))
put("hess_fill", fp(lp$at_hat[["hessian_nonzero"]] / lp$at_hat[["hessian_dim"]]^2, 1))
nl <- lp$n_latent_names; for (k in names(nl)) put(paste0("lat_", k), fi(nl[[k]]))
pr <- utils::read.delim(file.path(res, "profile_sigma_r.tsv"))
at <- function(v) pr[which.min(abs(log(pr$sigma_r) - log(v))), ]
for (v in c(0.0005, 0.002, 0.02, 0.2)) {
  r <- at(v); k <- gsub("\\.", "p", format(v, scientific = FALSE))
  put(paste0("prof_", k, "_s"), fs(r$sigma_r, 2)); put(paste0("prof_", k, "_obj"), fx(r$objective, 2))
  put(paste0("prof_", k, "_joint"), fx(r$joint_at_mode, 1)); put(paste0("prof_", k, "_det"), fx(r$half_log_det, 1))
  put(paste0("prof_", k, "_diff"), fx(r$objective - min(pr$objective), 1))
}
best <- pr[which.min(pr$objective), ]; put("prof_best_s", fs(best$sigma_r)); put("prof_best_obj", fx(best$objective, 2))
put("prof_best_joint", fx(best$joint_at_mode, 1)); put("prof_best_det", fx(best$half_log_det, 1))
# predictions beyond the domain
dropped <- fit$dropped[1]
two_step <- cn[top, ]; ch <- which(two_step >= 2)[1:2]; two_step[ch] <- two_step[ch] + 1L
lab2 <- paste(two_step, collapse = ".")
pdx <- predict(fit, c(dropped, lab2))
put("pred_drop_label", dropped); put("pred_drop_rho", fx(pdx$relative_fitness[1], 4)); put("pred_drop_st", fx(pdx$relative_sd[1], 4))
put("pred_drop_dist", pdx$shell[1]); put("pred_two_label", lab2); put("pred_two_rho", fx(pdx$relative_fitness[2], 4))
put("pred_two_st", fx(pdx$relative_sd[2], 4)); put("pred_two_s", fx(pdx$relative_sd_model[2], 4)); put("pred_two_dist", pdx$shell[2])
put("pred_two_chr", paste(ch, collapse = " and "))
put("obs_level_g", fx(fit$trend$observed_level[["log_birth"]], 3)); put("obs_level_sd", fx(fit$trend$observed_level[["sd"]], 3))
## the small exact example (03_toy_sigma.R) ------------------------------------------------
toy <- utils::read.delim(file.path(res, "toy_sigma.tsv"))
row <- function(r) {
  cells <- c(fx(r$sigma, 4), fx(r$fit, 2), fx(r$occam, 2), fx(r$log_ml, 2))
  if (isTRUE(r$best)) cells <- paste0("**", cells, "**")
  paste0("| ", paste(cells, collapse = " | "), " |")
}
put("toy_rows", paste(vapply(seq_len(nrow(toy)), function(i) row(toy[i, ]), ""), collapse = "\n"))
tb <- toy$sigma[toy$best]; put("toy_best", fx(tb, 3))
put("toy_shrink", fx(tb^2 / (tb^2 + 0.03^2), 2)); put("toy_post_sd", fx(sqrt(1 / (1 / tb^2 + 1 / 0.03^2)), 3))
## alfak export --------------------------------------------------------------------------
set.seed(1)
started <- Sys.time()
al <- as_alfak(fit)
put("alfak_seconds", fi(as.numeric(difftime(Sys.time(), started, units = "secs"))))
put("alfak_F", sum(al$landscape$fq)); put("alfak_N", sum(al$landscape$nn))
put("alfak_K", fi(nrow(al$landscape))); put("alfak_nboot", nrow(al$bootstrap_res$final_fitness))
put("alfak_minobs", 20)
put("alfak_r2", fx(al$xval$R2R, 3)); put("alfak_xval_n", fi(nrow(al$xval$xval_data %||% data.frame())))
saveRDS(list(bootstrap_res = al$bootstrap_res, landscape = al$landscape, xval = al$xval[c("R2R", "xval_data")]),
        file.path(res, "alfak_export_summary.rds"))
## more than two time points ----------------------------------------------------------------
methods <- c("anchored", "pairwise", "state_space")
for (m in methods) {
  f <- file.path(res, sprintf("fit_series_%s.rds", m)); if (!file.exists(f)) next
  sf <- readRDS(f); sd <- sf$diagnostics; ss <- sf$summary
  put(paste0(m, "_states"), fi(sd$n_states)); put(paste0(m, "_majors"), sd$n_major)
  put(paste0(m, "_history"), if (is.null(sd$history)) "NA" else paste(sd$history, collapse = ", "))
  put(paste0(m, "_objective"), fx(sd$objective, 2)); put(paste0(m, "_seconds"), fi(sd$example_seconds))
  scl <- sf$trend$scales
  put(paste0(m, "_sig_d"), fs(scl[["dosage"]])); put(paste0(m, "_sig_c"), fs(scl[["curvature"]])); put(paste0(m, "_sig_r"), fs(scl[["residual"]]))
  if ("drift" %in% names(scl)) put(paste0(m, "_drift"), ftex(scl[["drift"]]))
  if (!is.null(sd$intermediate_weight)) put(paste0(m, "_omega"), fx(sd$intermediate_weight, 3))
  if (!is.null(sd$intermediate_dispersion)) put(paste0(m, "_phi"), fx(sd$intermediate_dispersion, 2))
  shared <- intersect(ss$karyotype, s$karyotype)
  a <- rf[match(shared, s$karyotype)]; b <- ss$relative_fitness[match(shared, ss$karyotype)]
  put(paste0(m, "_shared"), fi(length(shared))); put(paste0(m, "_cor"), fx(stats::cor(a, b), 3))
  put(paste0(m, "_cor_sp"), fx(stats::cor(a, b, method = "spearman"), 3))
  for (k in names(ex)) {
    i <- match(s$karyotype[ex[[k]]], ss$karyotype)
    put(paste0(m, "_", k, "_rho"), if (is.na(i)) "outside" else fx(ss$relative_fitness[i], 4))
    put(paste0(m, "_", k, "_st"), if (is.na(i)) "–" else fx(ss$relative_sd[i], 4))
  }
  left <- sd$dropped_samples
  left_n <- if (is.data.frame(left)) nrow(left) else length(left)
  put(paste0(m, "_left_out"), if (left_n == 0) "none" else
    if (is.data.frame(left)) paste(left$timepoint, collapse = ", ") else paste(left, collapse = ", "))
  put(paste0(m, "_left_out_zh"), if (left_n == 0) "没有" else N[[paste0(m, "_left_out")]])
  put(paste0(m, "_evals"), sd$optimisation$evaluations)
  put(paste0(m, "_status"), sd$optimisation$status)
}
N <- N[order(names(N))]
write_json(N, file.path(res, "numbers.json"), auto_unbox = TRUE, pretty = TRUE)
cat(length(N), "numbers written\n")
