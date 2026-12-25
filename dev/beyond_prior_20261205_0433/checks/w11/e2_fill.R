# W1.1, for the ruling on E2: why a two-step fit costs so much more than its
# number of states suggests. For one data set, the inner problem of the
# default domain and of the two-step domain: the number of latent variables,
# the non-zeros of the inner Hessian (TMB's sparse Hessian of the joint
# density over the latent variables, at the starting values) and of its
# Cholesky factor (CHOLMOD with its fill-reducing ordering, as TMB uses it).
#
#   Rscript checks/w11/e2_fill.R <dataset_id>
#
# Writes out/e2_fill__<dataset_id>.txt.

source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "common.R"))
id <- commandArgs(TRUE)[[1L]]
bp_setup("bp")
dataset <- bp_dataset(id)
counts <- dataset$counts
storage.mode(counts) <- "integer"
data <- prepare_karst_data(counts, dt = dataset$interval, beta = dataset$beta)
settings <- list(birth_rate = 1, birth_rate_log_sd = 0.05, major_frequency = 0.01, major_count = 3, max_states = 5000,
                 min_cn = 1L, max_cn = 8L, shell_power = 0.85, shell_sd = 0.5,
                 initial_frequency = c(mean = log(1e-5), sd = 3), initial_state = "balance", history = dataset$interval,
                 balance_sd = 1, calibration = karst:::sparse_joint_default_calibration,
                 inner_control = list(maxit = 200, tol = 1e-10))
one <- function(label, settings) {
  problem <- karst:::sparse_joint_problem(data, settings)
  objective <- TMB::MakeADFun(problem$tmb_data, problem$parameters, map = problem$map, random = problem$random,
                              DLL = "karst", silent = TRUE, inner.control = settings$inner_control)
  hessian <- objective$env$spHess(objective$env$par, random = TRUE)
  n <- nrow(hessian)
  started <- proc.time()[["elapsed"]]
  # A matrix with the Hessian's pattern that is certainly positive definite
  # (absolute values, diagonal above the row sums): the factor's pattern
  # depends on the pattern alone.
  pattern <- methods::as(abs(hessian), "generalMatrix")
  Matrix::diag(pattern) <- Matrix::rowSums(pattern) + 1
  pattern <- Matrix::forceSymmetric(pattern)
  factor <- Matrix::Cholesky(pattern, perm = TRUE, LDL = FALSE, super = TRUE)
  seconds <- proc.time()[["elapsed"]] - started
  lower <- Matrix::tril(hessian)
  # Non-zeros of the factor L (P A P' = L L').
  factor_nnz <- Matrix::nnzero(methods::as(factor, "CsparseMatrix"))
  data.frame(domain = label, states = length(problem$domain$labels), majors = problem$domain$n_major,
             edges = length(problem$kernel$from), latent = n, hessian_nnz_lower = Matrix::nnzero(lower),
             hessian_share = Matrix::nnzero(lower) / (n * (n + 1) / 2), factor_nnz = factor_nnz,
             factor_share = factor_nnz / (n * (n + 1) / 2), factor_seconds = seconds, stringsAsFactors = FALSE)
}
x <- rbind(one("default (one step)", settings), one("two steps (E2)", c(settings, list(domain = "two_step"))))
lines <- c(sprintf("W1.1: the inner Hessian of %s, default domain against the two-step domain (lib_bp), %s", id,
                   format(Sys.time(), "%Y-%m-%d %H:%M:%S")),
           "(the Hessian's pattern at the starting values; the factor is that of a positive definite matrix with the same pattern)",
           "",
           sprintf("%-20s states %5d, majors %2d, edges %6d, latent variables %5d; Hessian: %8d non-zeros in the lower triangle (%.1f%% of a dense one); Cholesky factor: %8d non-zeros (%.1f%% of a dense one), factorised in %.2f s",
                   x$domain, x$states, x$majors, x$edges, x$latent, x$hessian_nnz_lower, 100 * x$hessian_share,
                   x$factor_nnz, 100 * x$factor_share, x$factor_seconds))
writeLines(lines, file.path(bp_out, paste0("e2_fill__", id, ".txt")))
cat(lines, sep = "\n")
