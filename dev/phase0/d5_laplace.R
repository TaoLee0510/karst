#!/usr/bin/env Rscript
# Phase 0, D5 (dev/PLAN.md): Laplace against NUTS. For the first 10 datasets
# of the development benchmark's dev split, the base fit (balance prior, the
# dev benchmark's karst_sparse_joint_balance settings), then NUTS (adnuts,
# dense metric = the Laplace covariance) on the joint posterior of the latent
# variables with the scales fixed at their fitted values. Compared: the sd of
# relative fitness of non-major states, Laplace (relative_sd_model) / NUTS.
#   Rscript dev/phase0/d5_laplace.R INDEX     (1..10; one dataset)
#   Rscript dev/phase0/d5_laplace.R summary
source(file.path(Sys.getenv("DEV_REPO", getwd()), "dev", "R", "common.R"))
.libPaths(c(file.path(dev_results, "lib", "karst_base"), file.path(dev_results, "lib", "extra"), .libPaths()))
suppressPackageStartupMessages({ loadNamespace("karst"); loadNamespace("adnuts") })
input <- file.path(dev_inputs, "dev")
out_dir <- file.path(dev_results, "phase0", "d5")
ids <- utils::head(utils::read.csv(file.path(input, "dataset_index_dev.csv"), stringsAsFactors = FALSE)$dataset_id, 10)

run_one <- function(i) {
  path <- file.path(out_dir, paste0(ids[[i]], ".rds"))
  if (file.exists(path)) return(invisible())
  d <- readRDS(file.path(input, "datasets", paste0(ids[[i]], ".rds")))
  fit <- suppressWarnings(karst::fit_sparse_joint(d$counts, dt = d$interval, beta = d$beta, birth_rate = 1,
                                                  min_cn = 1L, max_cn = 8L, initial_state = "balance"))
  rb <- karst:::sparse_joint_rebuild(fit)
  # joint posterior of the latent variables, scales fixed
  params <- rb$objective$env$parList()
  map <- rb$problem$map
  map$log_scale <- factor(rep(NA, length(params$log_scale)))
  joint <- TMB::MakeADFun(rb$tmb_data, params, map = map, random = NULL, DLL = "karst", silent = TRUE)
  mode <- joint$par
  names_latent <- names(mode)
  # Laplace covariance of the latent variables as the NUTS metric
  hessian <- joint$he(mode)
  metric <- tryCatch(solve(hessian), error = function(e) NULL)
  started <- proc.time()[["elapsed"]]
  draws <- tryCatch({
    fitm <- adnuts::sample_tmb(joint, iter = 1500, warmup = 500, chains = 1, seeds = i, init = list(mode),
                               control = list(metric = metric, adapt_delta = 0.9, max_treedepth = 10))
    as.matrix(fitm$samples[-(1:500), 1, seq_along(mode), drop = TRUE])
  }, error = function(e) e)
  seconds <- proc.time()[["elapsed"]] - started
  s <- fit$summary
  result <- list(dataset_id = ids[[i]], n_latent = length(mode), seconds = seconds)
  if (inherits(draws, "error")) return(dev_save_rds(c(result, list(error = conditionMessage(draws))), path))
  g_index <- which(names_latent == "g")
  self <- 2 * exp(rb$tmb_data$log_self) - 1
  total <- s$count_t0 + s$count_t1
  w <- ifelse(s$major, total, 0); w <- w / sum(w)
  fitness <- sweep(exp(draws[, g_index, drop = FALSE]), 2, self, `*`)
  relative <- fitness - as.vector(fitness %*% w)
  nuts_sd <- apply(relative, 2, stats::sd)
  minor <- !s$major
  dev_save_rds(c(result, list(
    karyotype = s$karyotype, major = s$major, observed = total > 0,
    laplace_sd = s$relative_sd_model, nuts_sd = nuts_sd,
    laplace_mean = s$relative_fitness, nuts_mean = colMeans(relative),
    ratio_median_minor = stats::median(s$relative_sd_model[minor] / nuts_sd[minor]))), path)
}

summary_table <- function() {
  x <- lapply(list.files(out_dir, full.names = TRUE, pattern = "rds$"), readRDS)
  rows <- do.call(rbind, lapply(x, function(r) {
    if (!is.null(r$error)) return(data.frame(dataset_id = r$dataset_id, n_latent = r$n_latent, ratio_minor = NA,
                                             ratio_observed = NA, ratio_unobserved = NA, seconds = r$seconds,
                                             note = r$error))
    minor <- !r$major
    data.frame(dataset_id = r$dataset_id, n_latent = r$n_latent,
               ratio_minor = stats::median(r$laplace_sd[minor] / r$nuts_sd[minor]),
               ratio_observed = stats::median((r$laplace_sd / r$nuts_sd)[minor & r$observed]),
               ratio_unobserved = stats::median((r$laplace_sd / r$nuts_sd)[minor & !r$observed]),
               seconds = r$seconds, note = "")
  }))
  print(rows, digits = 3, row.names = FALSE)
  cat("median Laplace/NUTS sd ratio over datasets (non-majors):", stats::median(rows$ratio_minor, na.rm = TRUE), "\n")
  dev_save_rds(rows, file.path(dev_results, "phase0", "d5_summary.rds"))
}

a <- commandArgs(TRUE)
if (identical(a[[1]], "summary")) summary_table() else run_one(as.integer(a[[1]]))
