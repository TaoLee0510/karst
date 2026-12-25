#!/usr/bin/env Rscript
# Phase 1, R2 (i) (dev/PLAN.md): uncertainty of the fitted scales added to the
# model sd. Needs lib karst_r2 (option karst.fixed_log_scale).
#   1. base fit: scales psi_hat, history h;
#   2. Laplace objective f(psi) at fixed scales (history h): central finite
#      differences, step 0.15 in log scale, for the Hessian H; a scale within
#      0.15 of its bound is left fixed;
#   3. V = H^-1 (eigenvalues <= 1e-8 dropped), 30 draws psi_s ~ N(psi_hat, V),
#      clamped to the bounds; a fit at each;
#   4. var_add = variance over the draws of each node's relative fitness.
#   Rscript dev/phase1/r2_hyper.R TASK_FILE ID      (columns: kind, dataset_id)
source(file.path(Sys.getenv("DEV_REPO", getwd()), "dev", "R", "common.R"))
source(file.path(dev_repo, "dev", "R", "eset.R"))
source(file.path(dev_repo, "dev", "R", "devbench.R"))
source(file.path(dev_repo, "dev", "R", "adapters.R"))
library_dir <- Sys.getenv("DEV_LIBDIR", file.path(dev_results, "lib", "karst_r2"))
.libPaths(c(library_dir, .libPaths()))
loadNamespace("karst")

r2_one <- function(kind, id, n_draws = 30L, step = 0.15) {
  a <- dev_adapter(kind, id)
  quiet <- function(expr) suppressWarnings(expr)
  fit0 <- quiet(do.call(karst::fit_sparse_joint, a$args))
  free <- !is.na(c(TRUE, TRUE, NA, TRUE))  # pair template: dosage, curvature, residual free
  psi_hat <- fit0$posterior$log_scale[free]
  history <- fit0$diagnostics$history
  at_scales <- function(psi) {
    old <- options(karst.fixed_log_scale = psi)
    on.exit(options(old))
    quiet(do.call(karst::fit_sparse_joint, c(a$args, list(history = history))))
  }
  objective <- function(psi) at_scales(psi)$diagnostics$objective
  f0 <- objective(psi_hat)
  lower <- log(1e-4); upper <- log(0.5)
  use <- psi_hat > lower + step & psi_hat < upper - step
  k <- length(psi_hat)
  H <- matrix(0, k, k)
  e <- diag(step, k)
  fval <- list()
  for (i in which(use)) for (j in which(use)) {
    if (j < i) next
    if (i == j) {
      H[i, i] <- (objective(psi_hat + e[, i]) - 2 * f0 + objective(psi_hat - e[, i])) / step^2
    } else {
      H[i, j] <- H[j, i] <- (objective(psi_hat + e[, i] + e[, j]) - objective(psi_hat + e[, i] - e[, j]) -
                               objective(psi_hat - e[, i] + e[, j]) + objective(psi_hat - e[, i] - e[, j])) / (4 * step^2)
    }
  }
  V <- matrix(0, k, k)
  if (any(use)) {
    eg <- eigen(H[use, use, drop = FALSE], symmetric = TRUE)
    keep <- eg$values > 1e-8
    if (any(keep)) V[use, use] <- eg$vectors[, keep, drop = FALSE] %*% diag(1 / eg$values[keep], sum(keep)) %*%
      t(eg$vectors[, keep, drop = FALSE])
  }
  base_pred <- stats::predict(fit0, a$nodes$karyotype)
  draws <- NULL
  if (any(V != 0)) {
    root <- tryCatch(t(chol(V + diag(1e-12, k))), error = function(e) {
      eg <- eigen(V, symmetric = TRUE); eg$vectors %*% diag(sqrt(pmax(eg$values, 0)), k)
    })
    set.seed(1L)
    draws <- vapply(seq_len(n_draws), function(s) {
      psi <- pmin(pmax(psi_hat + as.vector(root %*% stats::rnorm(k)), lower), upper)
      p <- stats::predict(at_scales(psi), a$nodes$karyotype)
      p$relative_fitness
    }, numeric(nrow(a$nodes)))
  }
  var_add <- if (is.null(draws)) rep(0, nrow(a$nodes)) else apply(draws, 1L, stats::var)
  scored <- dev_adapter_score(a, base_pred)
  scored$nodes$var_add <- var_add[match(scored$nodes$karyotype, a$nodes$karyotype)]
  list(kind = kind, dataset_id = id, status = "ok", psi_hat = psi_hat, used = use, H = H, V = V,
       objective = fit0$diagnostics$objective, objective_fixed = f0, history = history,
       metrics = scored$metrics, nodes = scored$nodes, meta = a$meta)
}

args <- commandArgs(TRUE)
tasks <- utils::read.delim(args[[1L]], stringsAsFactors = FALSE)
ids <- if (grepl("-", args[[2L]], fixed = TRUE)) {
  r <- as.integer(strsplit(args[[2L]], "-", fixed = TRUE)[[1L]]); seq(r[[1L]], r[[2L]])
} else as.integer(args[[2L]])
for (i in ids[ids <= nrow(tasks)]) {
  task <- tasks[i, , drop = FALSE]
  path <- file.path(dev_results, "phase1", "r2", task$kind, paste0(task$dataset_id, ".rds"))
  if (file.exists(path)) next
  started <- proc.time()[["elapsed"]]
  result <- tryCatch(r2_one(task$kind, task$dataset_id),
                     error = function(e) list(kind = task$kind, dataset_id = task$dataset_id, status = "failed",
                                              detail = conditionMessage(e)))
  result$seconds <- proc.time()[["elapsed"]] - started
  dev_save_rds(result, path)
}
