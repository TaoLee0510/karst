# W3.4c: the MCMC runs and the grid of NOTE_P0 section 6.
#   Rscript runs.R part1 <dataset_id> <model>    Part 1: tmbstan, laplace = FALSE, log scales fixed at the fitted values
#   Rscript runs.R part2 <dataset_id> <model>    Part 2: tmbstan, laplace = FALSE, log scales free in [log 1e-4, log 0.5]
#   Rscript runs.R grid  <dataset_id> <model> [n] Part 2: Laplace marginal of the three log scales on the 17^3 grid,
#                                                 inner start fixed at the initial latent values (first n points only
#                                                 when n is given: the timing run)
# model: "default" (A0) or "K0a". 4 chains, 2,000 iterations, 1,000 warm-up, adapt_delta 0.95, seed 20261206,
# inits the mode jittered by N(0, 0.1^2); at most 2 chains at a time (cores = 2).
source("/Users/4482173/Documents/GitHub/karst/dev/beyond_prior_20261205_0433/step3/mcmc/code/common.R")
suppressPackageStartupMessages(library(tmbstan))
TMB::openmp(1)

args <- commandArgs(trailingOnly = TRUE)
what <- args[[1]]; id <- args[[2]]; model <- args[[3]]
stopifnot(id %in% DATASETS$dataset_id, model %in% names(MODELS))
res <- readRDS(fit_path(id, model))
fit <- res$fit

draws_file <- function(part) file.path(MC, "draws", sprintf("%s__%s__%s.rds", part, model, id))

run_stan <- function(built, lower = numeric(0), upper = numeric(0)) {
  obj <- built$obj
  mode <- mode_vector(fit, built)
  set.seed(SEED)
  inits <- lapply(1:4, function(i) mode + stats::rnorm(length(mode), 0, 0.1))
  if (length(lower)) {
    fixed <- seq_along(mode)[-obj$env$random]
    bad <- vapply(inits, function(x) any(x[fixed] <= lower | x[fixed] >= upper), TRUE)
    if (any(bad)) stop("A jittered initial log scale lies outside the box: a choice the note leaves open.", call. = FALSE)
  }
  started <- Sys.time()
  s <- tmbstan(obj, chains = 4, iter = 2000, warmup = 1000, control = list(adapt_delta = 0.95), seed = SEED,
               init = inits, cores = 2, laplace = FALSE, lower = lower, upper = upper, refresh = 0,
               debug = TRUE)   # karst.so does not register tmb_forward (R_useDynamicSymbols FALSE): R-level fn/gr, same target
  wall <- as.numeric(difftime(Sys.time(), started, units = "secs"))
  arr <- as.array(s)                                    # iterations x chains x parameters (incl. lp__)
  sp <- rstan::get_sampler_params(s, inc_warmup = FALSE)
  list(draws = arr, divergent = sum(vapply(sp, function(x) sum(x[, "divergent__"]), 0)),
       treedepth_max = max(vapply(sp, function(x) max(x[, "treedepth__"]), 0)),
       stepsize = vapply(sp, function(x) x[1, "stepsize__"], 0),
       elapsed = rstan::get_elapsed_time(s), wall = wall, mode = mode, inits = inits,
       par_names = names(obj$env$last.par.best), random = obj$env$random)
}

if (what == "part1") {
  built <- build_objective(fit, "fixed")
  stopifnot(isTRUE(all.equal(unname(mode_vector(fit, built)), unname(built$obj$env$par))))
  out <- run_stan(built)
  out$problem_info <- list(coef_group = built$problem$tmb_data$coef_group, n_major = built$problem$domain$n_major,
                           log_self = built$problem$kernel$log_self, total = built$problem$total,
                           log_scale = fit$posterior$log_scale)
  saveRDS(out, draws_file("part1"))
  cat("part1", id, model, "wall", out$wall, "divergent", out$divergent, "\n")
} else if (what == "part2") {
  built <- build_objective(fit, "free")
  out <- run_stan(built, lower = rep(BOX[["lower"]], 3), upper = rep(BOX[["upper"]], 3))
  saveRDS(out, draws_file("part2"))
  cat("part2", id, model, "wall", out$wall, "divergent", out$divergent, "\n")
} else if (what == "grid") {
  n_max <- if (length(args) >= 4) as.integer(args[[4]]) else Inf
  built <- build_objective(fit, "free")
  obj <- built$obj
  stopifnot(sum(is.na(built$map$log_scale)) == 1L, length(obj$par) == 3L)
  karst:::sparse_joint_fix_inner_start(obj$env)          # every inner optimisation starts at the initial latent values
  axis <- seq(BOX[["lower"]], BOX[["upper"]], length.out = 17)
  grid <- expand.grid(dosage = axis, curvature = axis, residual = axis)
  if (is.finite(n_max)) grid <- grid[seq_len(n_max), ]
  grid$objective <- NA_real_
  grid$seconds <- NA_real_
  file <- file.path(MC, "draws", sprintf("grid%s__%s__%s.rds", if (is.finite(n_max)) paste0("_first", n_max) else "", model, id))
  started <- Sys.time()
  for (k in seq_len(nrow(grid))) {
    t0 <- proc.time()[["elapsed"]]
    v <- tryCatch(suppressWarnings(as.numeric(obj$fn(c(grid$dosage[k], grid$curvature[k], grid$residual[k])))),
                  error = function(e) NA_real_)
    grid$objective[k] <- v
    grid$seconds[k] <- proc.time()[["elapsed"]] - t0
    if (k %% 250 == 0) { saveRDS(grid, paste0(file, ".partial")); cat(k, "points,", format(Sys.time()), "\n") }
  }
  out <- list(grid = grid, axis = axis, wall = as.numeric(difftime(Sys.time(), started, units = "secs")))
  saveRDS(out, file)
  if (file.exists(paste0(file, ".partial"))) file.remove(paste0(file, ".partial"))
  cat("grid", id, model, nrow(grid), "points, wall", out$wall, "s, non-finite", sum(!is.finite(grid$objective)), "\n")
} else stop("unknown: ", what)
