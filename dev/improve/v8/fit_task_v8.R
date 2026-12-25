#!/usr/bin/env Rscript
# v8 copy of dev/improve/fit_task.R (kind sim only is used): v8 datasets, output DEV_RESULTS/improve/v8/fits.
#   kind sim:    one v7 dataset at one multiple (1, 4, 16) of 5e-5, scored on
#                stt_scoring_nodes() against the truth (as noise/v7/fit_task.R);
#                stores the compact node table, metrics and (x1) the features.
#   kind paper:  one of the 750 paper datasets of v7 (rebuilt as v7's
#                stats_task.R), x1, features only (no truth).
#   kind salehi: one Salehi trajectory (first and last passage, benchmark
#                settings) at one multiple; predictions on its observed karyotypes.
#   kind numbat: one NUMBAT dataset at x1 (birth rate 0.141, copy-number
#                bounds as stage B); features only.
#   Rscript dev/improve/fit_task.R TASK_FILE ID   (columns: kind, family, dataset_id, multiple)
# Output: DEV_RESULTS/improve/fits/<kind>/x<m>/<safe id>.rds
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
out_file <- imp_path("v8", "fits", task$kind, sprintf("x%02d", as.integer(m)), paste0(safe, ".rds"))
if (file.exists(out_file)) quit(save = "no")
key <- list(kind = task$kind, family = task$family, dataset_id = task$dataset_id, multiple = m, beta = beta,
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

if (task$kind == "sim") {
  dev_source_validation()
  source(file.path(dev_repo, "dev", "realdata", "CE", "c2_sim.R"))
  c2_bench_source()
  source(file.path(dev_repo, "dev", "improve", "v8", "common_v8.R"))
  d <- readRDS(v7_path("sims", task$family, "datasets", paste0(task$dataset_id, ".rds")))
  key <- c(key, list(design = d$design, half = d$half, landscape_id = d$landscape_id, wavelength = d$wavelength,
                     truth_multiple = d$multiple, bottleneck = d$bottleneck, interval = d$interval,
                     depth_t0 = d$depth_t0, depth_t1 = d$depth_t1))
  counts <- d$counts
  max_cn <- if (d$family == "e") 8L else as.integer(d$max_cn)
  arguments <- if (d$family == "e") list(counts, times = c(0, d$interval), beta = beta, birth_rate = 1, min_cn = 1L, max_cn = 8L) else
    list(counts, dt = d$interval, beta = beta, birth_rate = 1, min_cn = 1L, max_cn = max_cn)
  features <- if (m == 1) imp_count_features(counts, d$interval) else NULL
  nodes <- stt_scoring_nodes(counts, 1L, max_cn, 2000L, 2000L, d$seed)
  truth <- if (d$family == "e") sm_true_net_rate(nodes$karyotype, d$truth, d$beta) else
    c2_true_rate(nodes$karyotype, list(truth = readRDS(v7_check_read(d$truth_file))))
  set.seed(d$seed)
  r <- run_fit(arguments)
  node_id <- list(n = nrow(nodes), hash = sum(nchar(nodes$karyotype) * seq_len(nrow(nodes))) %% 1e9)
  if (inherits(r$fit, "error")) { save(c(failure(r), list(features = features, node_id = node_id))); quit(save = "no") }
  p <- stats::predict(r$fit, nodes$karyotype)
  pred <- data.frame(karyotype = p$karyotype, fitness = p$relative_fitness, fitness_sd = p$relative_sd, stringsAsFactors = FALSE)
  score <- stt_score_predictions(nodes, truth, pred, 5)
  nt <- score$nodes
  keep <- nt$distance <= 2L
  compact <- data.frame(distance = as.integer(nt$distance[keep]), truth = nt$truth_relative[keep],
                        pred = nt$pred_relative[keep], sd = nt$pred_sd[keep], available = nt$available[keep])
  if (m == 1) features <- cbind(features, imp_fit_features(r$fit, nt$pred_sd[nt$distance == 0L]))
  met <- score$metrics[score$metrics$stratum %in% c("d0", "d1", "d2"), c("stratum", "rmse", "rmse_zero")]
  save(list(status = "ok", seconds = r$seconds, metrics = met, nodes = compact, node_id = node_id, features = features,
            n_major = r$fit$diagnostics$n_major, coverage_min = min(r$fit$diagnostics$domain_coverage$fraction)))
} else if (task$kind == "paper") {
  setwd(file.path(dev_repo, "benchmark", "paper"))
  Sys.setenv(BENCH_RESULTS = file.path(tempdir(), "bench_unused"))
  for (f in list.files("R", full.names = TRUE)) source(f, local = globalenv())
  paths <- bench_paths()
  parts <- regmatches(task$dataset_id, regexec("^(.*)_w([0-9]+)_n([0-9]+)$", task$dataset_id))[[1]]
  sim_id <- parts[2]; w <- as.integer(parts[3]); n <- as.integer(parts[4])
  sim <- read_abm_sim(sim_id, paths$misseg_raw)
  x <- sim$abm_output$x; times <- as.numeric(colnames(x))
  tt <- abm_window_times(times, w, TRUE, 120)
  x0 <- col(x, which(times == tt[1])); x1 <- col(x, which(times == tt[2]))
  seed_v6 <- function(text) sum(utf8ToInt(text) * seq_along(utf8ToInt(text))) %% 100000L
  sub_cells <- function(v, k, seed) { set.seed(seed); t <- table(sample(rep(names(v), v), k)); stats::setNames(as.numeric(t), names(t)) }
  y0 <- if (n < sum(x0)) sub_cells(x0, n, seed_v6(paste0(task$dataset_id, "_t0"))) else x0
  y1 <- if (n < sum(x1)) sub_cells(x1, n, seed_v6(paste0(task$dataset_id, "_t1"))) else x1
  u <- union(names(y0), names(y1)); counts <- matrix(0, length(u), 2, dimnames = list(u, c("0", as.character(tt[2] - tt[1]))))
  counts[names(y0), 1] <- y0; counts[names(y1), 2] <- y1
  features <- imp_count_features(counts, tt[2] - tt[1])
  set.seed(imp_seed(task$dataset_id))
  r <- run_fit(list(counts, dt = tt[2] - tt[1], beta = beta))
  if (inherits(r$fit, "error")) { save(c(failure(r), list(features = features))); quit(save = "no") }
  p <- stats::predict(r$fit, rownames(counts))
  save(list(status = "ok", seconds = r$seconds, features = cbind(features, imp_fit_features(r$fit, p$relative_sd)),
            truth_multiple = abm_sim_info(sim_id)$pmis / imp_beta_default, window = w, depth = n))
} else if (task$kind == "salehi") {
  setwd(file.path(dev_repo, "benchmark", "paper"))
  Sys.setenv(BENCH_RESULTS = file.path(tempdir(), "bench_unused"))
  for (f in list.files("R", full.names = TRUE)) source(f, local = globalenv())
  paths <- bench_paths()
  settings <- bench_settings$salehi
  yi <- salehi_input(task$dataset_id, ends = TRUE, paths)
  x <- as.matrix(yi$x); storage.mode(x) <- "double"; times <- input_times(yi)
  features <- if (m == 1) imp_count_features(x[, c(1, ncol(x))], diff(times[c(1, length(times))])) else NULL
  set.seed(imp_seed(task$dataset_id))
  r <- run_fit(c(list(x, dt = diff(times), beta = beta), settings$karst_args))
  if (inherits(r$fit, "error")) { save(c(failure(r), list(features = features))); quit(save = "no") }
  p <- stats::predict(r$fit, rownames(x))
  if (m == 1) features <- cbind(features, imp_fit_features(r$fit, p$relative_sd))
  save(list(status = "ok", seconds = r$seconds, features = features,
            predictions = data.frame(karyotype = p$karyotype, pred = p$relative_fitness, sd = p$relative_sd,
                                     cells = rowSums(x)[match(p$karyotype, rownames(x))], stringsAsFactors = FALSE)))
} else if (task$kind == "numbat") {
  source(file.path(dev_repo, "dev", "realdata", "R", "realdata.R"))
  parts <- strsplit(task$dataset_id, "/", fixed = TRUE)[[1]]
  rr <- rd_restore(parts[1], parts[2])
  if (rr$status != "ok") { save(list(status = "not restored")); quit(save = "no") }
  counts <- rd_ends(rr$restored); dt <- diff(range(rr$times)); bounds <- rd_cn_bounds(parts[1])
  features <- imp_count_features(counts, dt)
  set.seed(imp_seed(task$dataset_id))
  r <- run_fit(list(counts, dt = dt, beta = beta, birth_rate = rd_rates[rd_central], min_cn = bounds[["min_cn"]],
                    max_cn = bounds[["max_cn"]]))
  if (inherits(r$fit, "error")) { save(c(failure(r), list(features = features))); quit(save = "no") }
  p <- stats::predict(r$fit, rownames(counts))
  save(list(status = "ok", seconds = r$seconds, features = cbind(features, imp_fit_features(r$fit, p$relative_sd))))
} else stop("unknown kind ", task$kind)
