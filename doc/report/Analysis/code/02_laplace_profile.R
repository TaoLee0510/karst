# The Laplace objective of the two-time-point example at fixed scales: its two
# parts (the joint objective at the inner mode, and half the log determinant of
# the Hessian) at the fitted scales and along a grid of the residual scale with
# the other two scales held at their fitted values.
#   Rscript 02_laplace_profile.R LIB RESULTS_DIR
args <- commandArgs(TRUE)
.libPaths(c(args[[1]], .libPaths())); library(karst); library(Matrix)
res <- args[[2]]
fit <- readRDS(file.path(res, "fit_two.rds"))
problem <- karst:::sparse_joint_problem(fit$data, fit$settings)
parameters <- problem$parameters
for (nm in intersect(problem$random, names(fit$posterior))) parameters[[nm]] <- fit$posterior[[nm]]
obj <- TMB::MakeADFun(problem$tmb_data, parameters, map = problem$map, random = problem$random, DLL = "karst",
                      silent = TRUE, inner.control = fit$settings$inner_control)
free <- which(problem$free_scale)
scales_hat <- fit$posterior$log_scale[free]          # dosage, curvature, residual
parts <- function(par) {
  value <- obj$fn(par)                                # Laplace: -log(marginal likelihood x scale prior)
  mode <- obj$env$last.par
  joint <- obj$env$f(mode)                            # -log joint density at the inner mode
  n <- length(obj$env$random)
  # TMB's Laplace value is joint + 0.5 log det H - (n/2) log(2 pi); the
  # determinant term follows from it (H recomputed at the fitted scales below
  # as a check).
  half_logdet <- value - joint + 0.5 * n * log(2 * pi)
  c(objective = value, joint_at_mode = joint, half_log_det = half_logdet, n_latent = n)
}
at_hat <- parts(scales_hat)
H <- obj$env$spHess(obj$env$last.par, random = TRUE)
at_hat <- c(at_hat, half_log_det_direct = 0.5 * as.numeric(Matrix::determinant(H, logarithm = TRUE)$modulus),
            hessian_dim = nrow(H), hessian_nonzero = Matrix::nnzero(H))
grid <- exp(seq(log(5e-4), log(0.2), length.out = 25))
grid <- sort(unique(c(grid, exp(scales_hat[[3]]))))
profile <- do.call(rbind, lapply(grid, function(s) {
  p <- parts(c(scales_hat[1:2], log(s)))
  data.frame(sigma_r = s, objective = p[["objective"]], joint_at_mode = p[["joint_at_mode"]],
             half_log_det = p[["half_log_det"]])
}))
write.table(profile, file.path(res, "profile_sigma_r.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
saveRDS(list(at_hat = at_hat, scales_hat = exp(scales_hat), n_latent_names = table(names(obj$env$par)[obj$env$random])),
        file.path(res, "laplace_at_hat.rds"))
print(at_hat); print(table(names(obj$env$par)[obj$env$random])); print(profile, digits = 6)
