# Step 3 (PLAN.md) for the fits whose other mode is a distinct peak:
# (a) each peak against the truth landscape, (b) the scales re-optimised from
# each peak (every inner search started at that peak).
# Rscript R/step3.R   (local; inputs in fits/step3, results/main/fits)
source("R/mm_engine.R")
mm_load_karst("lib")
ns <- asNamespace("karst")

# Truth functions copied from benchmark_rc (own: landscape.R; paper: R/abm.R).
grf <- function(labels, centroids, wavelength) {
  k <- do.call(rbind, lapply(strsplit(labels, ".", fixed = TRUE), as.numeric))
  squared <- outer(rowSums(k^2), rowSums(centroids^2), "+") - 2 * k %*% t(centroids)
  rowSums(sin(sqrt(pmax(squared, 0)) / wavelength)) / (pi * sqrt(nrow(centroids)))
}
own_truth <- function(labels, truth) {
  log1p(pmax(grf(labels, truth$centroids, truth$wavelength), 0) * truth$abm_delta_t) / truth$abm_delta_t
}

cases <- data.frame(
  id = c("abm__w_0p4_m_5e-05_rep_02__w8_ends__karst", "heldout_L338_P01_long_500_700_1080d",
         "heldout_L388_P01_unbalanced_100_3000_360d"),
  fit = c("fits/step3/abm_rep02/karst_fit.Rds", "fits/step3/own_L338/karst_fit.Rds",
          "fits/step3/own_L388/karst_fit.Rds"),
  truth = c("fits/step3/truth/w_0p4_m_5e-05_rep_02.Rds", "fits/step3/truth/heldout_L338_P01_long_500_700_1080d.rds",
            "fits/step3/truth/heldout_L388_P01_unbalanced_100_3000_360d.rds"),
  kind = c("abm", "own", "own"), wavelength = c(0.4, NA, NA), stringsAsFactors = FALSE)

# Scales re-optimised with every inner search started at `u_start`.
rescale <- function(fit, u_start) {
  problem <- ns$sparse_joint_problem(fit$data, fit$settings)
  parameters <- problem$parameters
  stored <- intersect(names(parameters), names(fit$posterior))
  parameters[stored] <- fit$posterior[stored]
  obj <- TMB::MakeADFun(problem$tmb_data, parameters, map = problem$map, random = problem$random, DLL = "karst",
                        silent = TRUE, inner.control = fit$settings$inner_control)
  ns$sparse_joint_fix_inner_start(obj$env, u_start)
  start_value <- obj$fn(obj$par)
  lower <- if (is.null(problem$scale_bounds)) -Inf else problem$scale_bounds$lower
  upper <- if (is.null(problem$scale_bounds)) Inf else problem$scale_bounds$upper
  opt <- suppressWarnings(stats::nlminb(obj$par, obj$fn, obj$gr, lower = lower, upper = upper))
  final <- obj$fn(opt$par)
  par_end <- obj$env$last.par
  u_end <- unname(par_end[obj$env$random])
  grad <- max(abs(as.numeric(obj$env$f(par_end, order = 1L))[obj$env$random]))
  min_eigen <- suppressWarnings(tryCatch(ns$sparse_joint_inner_min_eigen(obj$env, par_end), error = function(e) NA_real_))
  list(start_value = start_value, value = final, scales = opt$par, convergence = opt$convergence,
       message = opt$message, dist_from_start = max(abs(u_end - u_start)), u_end = u_end,
       grad_end = grad, min_eigen_end = min_eigen, scale_gradient = max(abs(obj$gr(opt$par))))
}

metrics <- function(rel, truth, set) {
  if (sum(set) < 3) return(c(n = sum(set), spearman = NA, rmse = NA))
  c(n = sum(set), spearman = suppressWarnings(stats::cor(rel[set], truth[set], method = "spearman")),
    rmse = sqrt(mean((rel[set] - truth[set])^2)))
}

out <- list()
for (i in seq_len(nrow(cases))) {
  cs <- cases[i, ]
  fit <- readRDS(cs$fit)
  r <- readRDS(file.path("results/main/fits", paste0(cs$id, ".rds")))
  S <- mm_setup(fit)
  stopifnot(max(abs(S$u0 - r$u0)) < 1e-12)
  truth_raw <- if (cs$kind == "abm") grf(S$labels, readRDS(cs$truth)$true_landscape, cs$wavelength) else
    own_truth(S$labels, readRDS(cs$truth)$truth)
  truth_rel <- truth_raw - sum(S$weight * truth_raw)
  rel_a <- mm_relative(S, S$u0)
  major <- seq_len(S$n) <= S$n_major
  seen <- rowSums(S$y) > 0
  others <- which(r$modes$dist_latent >= 1e-3 & r$modes$delta_L < 3)
  scale_a <- rescale(fit, S$u0)
  for (k in others) {
    u_b <- r$mode_u[[k]]
    rel_b <- mm_relative(S, u_b)
    moved <- abs(rel_b - rel_a) > 0.01 | rank(-abs(u_b[S$g_index] - S$u0[S$g_index])) <= 20
    sets <- list(majors = major, seen_nonmajor = !major & seen, unseen = !seen, moved = moved, all = rep(TRUE, S$n))
    tab <- do.call(rbind, lapply(names(sets), function(s) {
      a <- metrics(rel_a, truth_rel, sets[[s]])
      b <- metrics(rel_b, truth_rel, sets[[s]])
      data.frame(id = cs$id, mode = k, set = s, n = a[["n"]], spearman_stored = a[["spearman"]],
                 spearman_other = b[["spearman"]], rmse_stored = a[["rmse"]], rmse_other = b[["rmse"]])
    }))
    scale_b <- rescale(fit, u_b)
    out[[length(out) + 1L]] <- list(
      id = cs$id, mode = k, delta_L = r$modes$delta_L[k], delta_J = r$modes$delta_J[k], truth = tab,
      rescale = data.frame(id = cs$id, mode = k, fit_objective = fit$diagnostics$objective,
                           stored_start = scale_a$start_value, stored_end = scale_a$value,
                           stored_moved = scale_a$dist_from_start, stored_conv = scale_a$convergence,
                           other_start = scale_b$start_value, other_end = scale_b$value,
                           other_moved = scale_b$dist_from_start, other_conv = scale_b$convergence,
                           delta_rescaled = scale_b$value - scale_a$value,
                           stored_msg = scale_a$message, other_msg = scale_b$message,
                           stored_eig_end = scale_a$min_eigen_end, other_eig_end = scale_b$min_eigen_end,
                           stored_grad_end = scale_a$grad_end, other_grad_end = scale_b$grad_end,
                           stored_scale_grad = scale_a$scale_gradient, other_scale_grad = scale_b$scale_gradient,
                           other_end_to_stored = max(abs(scale_b$u_end - S$u0))),
      u_end = list(stored = scale_a$u_end, other = scale_b$u_end),
      scales = rbind(fitted = fit$posterior$log_scale[!is.na(ns$sparse_joint_problem(fit$data, fit$settings)$map$log_scale)],
                     from_stored = scale_a$scales, from_other = scale_b$scales))
  }
}
dir.create("report", showWarnings = FALSE)
saveRDS(out, "report/step3.rds")
truth_table <- do.call(rbind, lapply(out, `[[`, "truth"))
rescale_table <- do.call(rbind, lapply(out, `[[`, "rescale"))
utils::write.table(truth_table, "report/step3_truth.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
utils::write.table(rescale_table, "report/step3_rescale.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
print(truth_table, digits = 3)
print(rescale_table, digits = 6)
for (o in out) { cat(o$id, "mode", o$mode, "\n"); print(o$scales, digits = 4) }
