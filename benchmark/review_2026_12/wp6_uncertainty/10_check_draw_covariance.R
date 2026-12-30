# WP6 step 0: compare within-draw contrasts with the posterior covariance
# on the WP1 worked example. These are model draws before calibration.
home <- Sys.getenv("ROUND_HOME")
stopifnot(requireNamespace("karst", quietly = TRUE))
fits <- readRDS(file.path(home, "tables", "wp1", "worked_example", "karst_fits.rds"))
ns <- asNamespace("karst")
draws <- 20000L
max_relative_error <- 5 / sqrt(2 * (draws - 1L))
contrasts <- list(
  gain_chr1 = c(`2.2.2.2` = -1, `3.2.2.2` = 1),
  gain_chr1_chr4_epistasis = c(`2.2.2.2` = 1, `3.2.2.2` = -1, `2.2.2.3` = -1, `3.2.2.3` = 1))
stopifnot(all(vapply(contrasts, sum, numeric(1)) == 0))
labels <- unique(unlist(lapply(contrasts, names)))
out <- do.call(rbind, lapply(seq_along(fits), function(i) {
  fit <- fits[[i]]
  solver <- ns$sparse_joint_rebuild(fit)$solver
  g_index <- which(solver$names == "g")
  pos <- match(labels, fit$summary$karyotype)
  stopifnot(!anyNA(pos))
  prediction <- stats::predict(fit, labels)
  prediction$relative_sd <- prediction$relative_sd_model
  set.seed(20261201L + i)
  x <- ns$sparse_joint_relative_draws(fit, solver, labels, prediction, draws)$relative
  do.call(rbind, lapply(names(contrasts), function(name) {
    weights <- contrasts[[name]]
    j <- match(names(weights), labels)
    a <- numeric(length(solver$mode))
    a[g_index[pos[j]]] <- weights * prediction$fitness_mean[j]
    analytic_sd <- sqrt(sum(a * solver$solve(a)))
    draw_sd <- stats::sd(drop(crossprod(weights, x[j, , drop = FALSE])))
    error <- abs(draw_sd / analytic_sd - 1)
    data.frame(method = names(fits)[i], contrast = name, draws = draws, analytic_sd = analytic_sd,
               draw_sd = draw_sd, relative_error = error, tolerance = max_relative_error,
               passed = is.finite(error) && error <= max_relative_error)
  }))
}))
dir <- file.path(home, "tables", "wp6")
dir.create(dir, recursive = TRUE, showWarnings = FALSE)
utils::write.table(out, file.path(dir, "draw_covariance_gate.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
print(out, row.names = FALSE)
if (!all(out$passed)) stop("within-draw uncertainty failed the covariance gate")
