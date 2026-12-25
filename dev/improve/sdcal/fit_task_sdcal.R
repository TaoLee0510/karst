#!/usr/bin/env Rscript
# Fits of dev/improve/sdcal/PLAN.md, one per task, library 1.1.3 (karst_6ae2a24).
#   set v7 | v9: one simulated dataset at one multiple of 5e-5, fitted with the
#     settings of dev/improve/fit_task.R; stores per scoring node (distance <= 2)
#     KARST's own relative fitness, the reported and the model sd, shell, the
#     truth against KARST's reference (majors weighted by their cells) and
#     against the scoring reference, and per dataset the candidate observables
#     of step 0 (median |relative| / model sd and spread of relative fitness of
#     the observed karyotypes, trend residual scale, S_B of
#     dev/realdata/noise/R/cloud_level.R, used for ruggedness only).
#   set salehi: one Salehi trajectory (first and last passage, benchmark
#     settings, as dev/improve/fit_task.R), the same columns on its observed
#     karyotypes (no truth).
#   Rscript dev/improve/sdcal/fit_task_sdcal.R TASK_FILE ID   (columns: set, family, dataset_id, multiple)
# Output: DEV_RESULTS/improve/sdcal/fits/<set>/x<m>/<safe id>.rds
source(file.path(Sys.getenv("DEV_REPO", getwd()), "dev", "R", "common.R"))
args <- commandArgs(TRUE)
task <- dev_task_row(args[[1]], args[[2]])
library_dir <- Sys.getenv("DEV_LIBDIR", "")
if (!nzchar(library_dir) || !dir.exists(file.path(library_dir, "karst"))) stop("No karst in ", library_dir)
.libPaths(c(library_dir, .libPaths()))
loadNamespace("karst")
Sys.setenv(OMP_NUM_THREADS = "1")
source(file.path(dev_repo, "dev", "improve", "common_improve.R"))
m <- as.numeric(task$multiple); beta <- imp_beta_default * m
safe <- gsub("[^A-Za-z0-9_.-]", "_", task$dataset_id)
out_file <- imp_path("sdcal", "fits", task$set, sprintf("x%02d", as.integer(m)), paste0(safe, ".rds"))
if (file.exists(out_file)) quit(save = "no")
key <- list(set = task$set, family = task$family, dataset_id = task$dataset_id, multiple = m, beta = beta,
            karst = as.character(utils::packageVersion("karst")))
save <- function(rec) dev_save_rds(c(key, rec), out_file)
run_fit <- function(arguments) {
  started <- proc.time()[["elapsed"]]
  fit <- tryCatch(suppressWarnings(do.call(karst::fit_sparse_joint, arguments)), error = function(e) e)
  list(fit = fit, seconds = proc.time()[["elapsed"]] - started)
}
failure <- function(r) list(status = if (inherits(r$fit, "karst_domain_coverage_error")) "domain error" else "failed",
                            message = conditionMessage(r$fit), seconds = r$seconds)
col <- function(x, j) { v <- stats::setNames(as.numeric(x[, j]), rownames(x)); v[v > 0] }
# Majors and their weights in KARST's reference (cells over the time points).
majors_of <- function(fit) {
  s <- fit$summary; major <- which(s$major)
  w <- rowSums(as.matrix(s[grep("^count_", names(s))]))[major]
  list(karyotype = s$karyotype[major], weight = w / sum(w))
}
observables <- function(fit, rel, msd, observed) {
  ok <- observed & is.finite(rel) & is.finite(msd) & msd > 0
  resid <- tryCatch(as.numeric(fit$trend$scales[["residual"]]), error = function(e) NA_real_)
  data.frame(obs_snr = if (any(ok)) stats::median(abs(rel[ok]) / msd[ok]) else NA_real_,
             obs_spread = if (sum(ok) >= 2) stats::sd(rel[ok]) else NA_real_,
             trend_resid = if (length(resid) == 1L) resid else NA_real_,
             n_major = fit$diagnostics$n_major, birth_rate = fit$diagnostics$birth_rate)
}
s_b <- function(counts, dt, id) {
  source(file.path(dev_repo, "dev", "realdata", "noise", "R", "envelope.R"), local = TRUE)
  source(file.path(dev_repo, "dev", "realdata", "noise", "R", "cloud_level.R"), local = TRUE)
  tryCatch(cl_stats(col(counts, 1), col(counts, ncol(counts)), dt, 1, imp_seed(id) %% 100000L)$S_B,
           error = function(e) NA_real_)
}

if (task$set %in% c("v7", "v9")) {
  dev_source_validation()
  source(file.path(dev_repo, "dev", "realdata", "CE", "c2_sim.R"))
  c2_bench_source()
  if (task$set == "v7") source(file.path(dev_repo, "dev", "realdata", "noise", "v7", "common_v7.R")) else
    source(file.path(dev_repo, "dev", "improve", "v9", "common_v9.R"))
  d <- readRDS(v7_path("sims", task$family, "datasets", paste0(task$dataset_id, ".rds")))
  key <- c(key, list(design = d$design, half = d$half, landscape_id = d$landscape_id, wavelength = d$wavelength,
                     truth_multiple = d$multiple, bottleneck = d$bottleneck, interval = d$interval,
                     depth_t0 = d$depth_t0, depth_t1 = d$depth_t1))
  counts <- d$counts
  max_cn <- if (d$family == "e") 8L else as.integer(d$max_cn)
  arguments <- if (d$family == "e") list(counts, times = c(0, d$interval), beta = beta, birth_rate = 1, min_cn = 1L, max_cn = 8L) else
    list(counts, dt = d$interval, beta = beta, birth_rate = 1, min_cn = 1L, max_cn = max_cn)
  nodes <- stt_scoring_nodes(counts, 1L, max_cn, 2000L, 2000L, d$seed)
  truth_fun <- if (d$family == "e") function(k) sm_true_net_rate(k, d$truth, d$beta) else {
    tr <- list(truth = readRDS(v7_check_read(d$truth_file))); function(k) c2_true_rate(k, tr)
  }
  truth <- truth_fun(nodes$karyotype)
  set.seed(d$seed)
  r <- run_fit(arguments)
  node_id <- list(n = nrow(nodes), hash = sum(nchar(nodes$karyotype) * seq_len(nrow(nodes))) %% 1e9)
  sb <- if (m == 1) s_b(counts, d$interval, task$dataset_id) else NA_real_
  if (inherits(r$fit, "error")) { save(c(failure(r), list(node_id = node_id, S_B = sb))); quit(save = "no") }
  p <- stats::predict(r$fit, nodes$karyotype)
  pred <- data.frame(karyotype = p$karyotype, fitness = p$relative_fitness, fitness_sd = p$relative_sd, stringsAsFactors = FALSE)
  score <- stt_score_predictions(nodes, truth, pred, 5)
  nt <- score$nodes
  mj <- majors_of(r$fit)
  truth_karst <- truth - sum(mj$weight * truth_fun(mj$karyotype))
  pm <- stats::predict(r$fit, mj$karyotype)
  ref_check <- sum(mj$weight * pm$relative_fitness)
  cal <- karst:::sparse_joint_default_calibration
  observed <- nt$distance == 0L
  sd_check <- sqrt(p$relative_sd_model^2 + (ifelse(observed, cal[["deficit"]], cal[["deficit_unobserved"]]) * p$relative_fitness)^2 +
                     (cal[["floor"]] * r$fit$diagnostics$birth_rate * (1 + p$shell))^2)
  keep <- nt$distance <= 2L
  tab <- data.frame(distance = as.integer(nt$distance), available = nt$available & is.finite(p$relative_fitness),
                    rel = p$relative_fitness, sd = p$relative_sd, model_sd = p$relative_sd_model, shell = p$shell,
                    truth_karst = truth_karst, truth_score = nt$truth_relative, pred_score = nt$pred_relative,
                    sd_recon = sd_check)[keep, ]
  save(list(status = "ok", seconds = r$seconds, nodes = tab, node_id = node_id, S_B = sb,
            observables = observables(r$fit, p$relative_fitness, p$relative_sd_model, observed),
            checks = list(reference = ref_check, sd = suppressWarnings(max(abs(sd_check - p$relative_sd)[keep], na.rm = TRUE)))))
} else if (task$set == "salehi") {
  setwd(file.path(dev_repo, "benchmark", "paper"))
  Sys.setenv(BENCH_RESULTS = file.path(tempdir(), "bench_unused"))
  for (f in list.files("R", full.names = TRUE)) source(f, local = globalenv())
  paths <- bench_paths()
  settings <- bench_settings$salehi
  yi <- salehi_input(task$dataset_id, ends = TRUE, paths)
  x <- as.matrix(yi$x); storage.mode(x) <- "double"; times <- input_times(yi)
  set.seed(imp_seed(task$dataset_id))
  r <- run_fit(c(list(x, dt = diff(times), beta = beta), settings$karst_args))
  sb <- if (m == 1) s_b(x, sum(diff(times)), task$dataset_id) else NA_real_
  if (inherits(r$fit, "error")) { save(c(failure(r), list(S_B = sb))); quit(save = "no") }
  p <- stats::predict(r$fit, rownames(x))
  save(list(status = "ok", seconds = r$seconds, S_B = sb,
            observables = observables(r$fit, p$relative_fitness, p$relative_sd_model, rep(TRUE, nrow(p))),
            predictions = data.frame(karyotype = p$karyotype, rel = p$relative_fitness, sd = p$relative_sd,
                                     model_sd = p$relative_sd_model, shell = p$shell,
                                     cells = rowSums(x)[match(p$karyotype, rownames(x))], stringsAsFactors = FALSE)))
} else stop("unknown set ", task$set)
