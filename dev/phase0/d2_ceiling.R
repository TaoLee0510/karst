#!/usr/bin/env Rscript
# Phase 0, D2 (dev/PLAN.md): ceiling of ranking karyotypes at distances 3 and 4
# on the development GRF landscapes, against KARST's own Spearman there.
#
#   Rscript dev/phase0/d2_ceiling.R [WORKERS]
#
# Inputs (copied read-only from the HPC karst clone,
# benchmark/results/sparse_two_timepoint, round e7e32f8, into
# dev/results/phase0/d2/hpc/): dataset_index_dev.csv, sweeps/far/
# metrics_far_dev.csv, the far nodes, the default (balance) fit objects and the
# datasets of the dev core scoreboard.
#
# Ceiling ("oracle"): a GP over the karyotype lattice whose prior is the GRF
# family itself. M centroid sets per wavelength are drawn with the dev
# benchmark's own generator (stt_generate_centroids, founder 2 x 22, 10 waves),
# and the truth function of the scoring (stt_true_growth_rate: the effective
# growth rate of the GRF fitness) is evaluated at every point needed.
#  - primary (as specified): stationary covariance C(r) of the truth as a
#    function of the L2 distance r between karyotypes (Monte Carlo over the
#    draws, around the domains of that wavelength), the family mean at each
#    point (mean over the draws); simple kriging conditioned on the TRUE value
#    at every karyotype of KARST's fit domain (the base fit's summary);
#  - sensitivity: the family's full (non-stationary) covariance across the
#    draws, the same conditioning.
# Predictions at every scored node of the far sweep are scored with
# stt_score_predictions() and aggregated exactly as far_results.R does
# (stt_null_rank, mean over scenarios per landscape, then over landscapes).
# Spearman is invariant to the reference shift of the scoring.

suppressMessages({
  repo <- Sys.getenv("DEV_REPO", getwd())
  for (part in c("landscape.R", "config.R", "generate.R", "profile.R", "score.R")) {
    source(file.path(repo, "benchmark", "sparse_two_timepoint", part))
  }
  source(file.path(repo, "benchmark", "sparse_two_timepoint", "report.R"))
})
args <- commandArgs(TRUE)
workers <- if (length(args)) as.integer(args[[1L]]) else 3L
root <- file.path(repo, "dev", "results", "phase0", "d2")
hpc <- file.path(root, "hpc")
config <- stt_config(file.path(root, "stt_unused"))
M <- 2000L
founder <- rep(config$founder_cn, config$n_chr)
delta_t <- config$abm$delta_t

truth_of <- function(points, centroids, wavelength) {
  stt_effective_growth_rate(stt_grf_fitness(points, centroids, wavelength), delta_t)
}

# M centroid sets per wavelength, the same for every dataset of that wavelength.
draws_for <- function(wavelength) {
  path <- file.path(root, sprintf("draws_w%s.rds", format(wavelength)))
  if (file.exists(path)) return(readRDS(path))
  set.seed(424242L + round(wavelength * 100))
  draws <- lapply(seq_len(M), function(i) stt_generate_centroids(founder, config$n_waves, wavelength))
  saveRDS(draws, path)
  draws
}

# Draws x points matrix of the truth function.
truth_matrix <- function(points, draws, wavelength) {
  vapply(draws, function(cen) truth_of(points, cen, wavelength), numeric(nrow(points)))
}

# Stationary covariance by L2 distance, around the domains of a wavelength.
cov_function <- function(wavelength, draws, domain_points) {
  path <- file.path(root, sprintf("cov_w%s.rds", format(wavelength)))
  if (file.exists(path)) return(readRDS(path))
  set.seed(77L + round(wavelength * 100))
  base <- domain_points[sample.int(nrow(domain_points), min(300L, nrow(domain_points))), , drop = FALSE]
  r_grid <- seq(0, 20, by = 0.25)
  dirs <- matrix(stats::rnorm(nrow(base) * ncol(base)), nrow(base))
  dirs <- dirs / sqrt(rowSums(dirs^2))
  g0 <- truth_matrix(base, draws, wavelength)                       # base x draws
  g0c <- g0 - rowMeans(g0)
  cov_r <- vapply(r_grid, function(r) {
    moved <- base + r * dirs
    g1 <- truth_matrix(moved, draws, wavelength)
    g1c <- g1 - rowMeans(g1)
    mean(rowSums(g0c * g1c) / (M - 1L))
  }, numeric(1))
  out <- data.frame(r = r_grid, cov = cov_r)
  saveRDS(out, path)
  out
}

l2_distance <- function(a, b) {
  sqrt(pmax(outer(rowSums(a^2), rowSums(b^2), "+") - 2 * a %*% t(b), 0))
}

krige_dataset <- function(id, wl_info) {
  path <- file.path(root, "datasets", paste0(id, ".rds"))
  if (file.exists(path)) return(readRDS(path))
  dataset <- readRDS(file.path(hpc, "datasets", paste0(id, ".rds")))
  nodes <- readRDS(file.path(hpc, "nodes", paste0(id, ".rds")))
  fit <- readRDS(file.path(hpc, "objects", paste0(id, "__karst_sparse_joint_balance.rds")))
  wavelength <- dataset$truth$wavelength
  info <- wl_info[[format(wavelength)]]
  scored <- nodes[nodes$scored, , drop = FALSE]
  domain <- fit$summary$karyotype
  targets <- setdiff(scored$karyotype, domain)
  labels <- c(domain, targets)
  points <- stt_parse_karyotypes(labels)
  storage.mode(points) <- "double"
  y_true <- stt_true_growth_rate(labels, dataset$truth)
  G <- truth_matrix(points, info$draws, wavelength)                # points x draws
  mu <- rowMeans(G)
  d_index <- seq_along(domain)
  t_index <- length(domain) + seq_along(targets)
  resid <- y_true[d_index] - mu[d_index]
  c0 <- info$cov$cov[[1L]]
  # primary: stationary C(r), simple kriging with the family mean
  cov_at <- function(r) stats::approx(info$cov$r, info$cov$cov, xout = pmin(r, max(info$cov$r)), rule = 2)$y
  K_dd <- matrix(cov_at(l2_distance(points[d_index, , drop = FALSE], points[d_index, , drop = FALSE])), length(d_index))
  nugget <- 1e-8 * c0
  repeat {
    chol_dd <- tryCatch(chol(K_dd + diag(nugget, nrow(K_dd))), error = function(e) NULL)
    if (!is.null(chol_dd) || nugget > 1e-2 * c0) break
    nugget <- nugget * 10
  }
  pred_stat <- y_true
  if (length(t_index) && !is.null(chol_dd)) {
    K_td <- matrix(cov_at(l2_distance(points[t_index, , drop = FALSE], points[d_index, , drop = FALSE])), length(t_index))
    w <- backsolve(chol_dd, forwardsolve(t(chol_dd), resid))
    pred_stat[t_index] <- mu[t_index] + as.numeric(K_td %*% w)
  } else if (length(t_index)) pred_stat[t_index] <- NA_real_
  # sensitivity: full covariance across the draws (Woodbury in draw space)
  Gc <- (G - mu) / sqrt(M - 1L)
  U <- Gc[d_index, , drop = FALSE]                                  # n_d x M
  eps <- 1e-6 * c0
  inner <- crossprod(U) + diag(eps, ncol(U))                        # M x M
  w_full <- (resid - U %*% solve(inner, crossprod(U, resid))) / eps
  pred_full <- y_true
  if (length(t_index)) pred_full[t_index] <- mu[t_index] + as.numeric(Gc[t_index, , drop = FALSE] %*% crossprod(U, w_full))
  truth_scored <- stt_true_growth_rate(scored$karyotype, dataset$truth)
  score <- function(pred) {
    p <- data.frame(karyotype = labels, fitness = pred, stringsAsFactors = FALSE)
    stt_score_predictions(scored, truth_scored, p, config$scoring$reference_min_count)$metrics
  }
  out <- list(dataset_id = id, wavelength = wavelength, n_domain = length(domain), n_targets = length(targets),
              nugget = nugget, stationary = score(pred_stat), full = score(pred_full))
  dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
  saveRDS(out, path)
  out
}

index <- utils::read.csv(file.path(hpc, "dataset_index_dev.csv"), stringsAsFactors = FALSE)
index <- index[index$scoreboard & index$role == "core", ]
waves <- sort(unique(as.numeric(sub("^w", "", index$wavelength_class))))
wl_info <- lapply(stats::setNames(waves, format(waves)), function(wl) {
  ids <- index$dataset_id[index$wavelength_class == paste0("w", format(wl))]
  domain_points <- do.call(rbind, lapply(ids, function(id) {
    stt_parse_karyotypes(readRDS(file.path(hpc, "objects", paste0(id, "__karst_sparse_joint_balance.rds")))$summary$karyotype)
  }))
  storage.mode(domain_points) <- "double"
  draws <- draws_for(wl)
  list(draws = draws, cov = cov_function(wl, draws, unique(domain_points)))
})
for (wl in names(wl_info)) {
  cv <- wl_info[[wl]]$cov
  cat(sprintf("lambda %s: C(0) %.4f, C(1)/C(0) %.2f, C(2)/C(0) %.2f, C(3)/C(0) %.2f, C(4)/C(0) %.2f\n", wl, cv$cov[1],
              cv$cov[cv$r == 1] / cv$cov[1], cv$cov[cv$r == 2] / cv$cov[1], cv$cov[cv$r == 3] / cv$cov[1],
              cv$cov[cv$r == 4] / cv$cov[1]))
}
results <- parallel::mclapply(index$dataset_id, krige_dataset, wl_info = wl_info, mc.cores = workers,
                              mc.preschedule = FALSE)
failed <- vapply(results, function(r) inherits(r, "try-error") || is.null(r$stationary), logical(1))
if (any(failed)) stop("Failed: ", paste(index$dataset_id[failed], collapse = ", "))

# Same aggregation as far_results.R.
aggregate_spearman <- function(m) {
  m <- stt_null_rank(m)
  cell <- stats::aggregate(m["spearman"], m[c("method", "wavelength_class", "landscape_id", "scenario", "stratum")],
                           function(v) if (all(is.na(v))) NA_real_ else mean(v, na.rm = TRUE))
  land <- stats::aggregate(cell["spearman"], cell[c("method", "wavelength_class", "landscape_id", "stratum")],
                           function(v) if (all(is.na(v))) NA_real_ else mean(v, na.rm = TRUE))
  stats::aggregate(land["spearman"], land[c("method", "wavelength_class", "stratum")],
                   function(v) if (all(is.na(v))) NA_real_ else mean(v, na.rm = TRUE))
}
oracle_rows <- do.call(rbind, lapply(results, function(r) {
  do.call(rbind, lapply(c("stationary", "full"), function(kind) {
    x <- r[[kind]]
    x <- x[x$stratum %in% c("d3", "d4"), c("stratum", "n_nodes", "truth_sd", "prediction_fraction", "spearman")]
    cbind(data.frame(dataset_id = r$dataset_id, method = paste0("oracle_", kind), status = "ok",
                     stringsAsFactors = FALSE), x)
  }))
}))
oracle_rows <- merge(index[c("dataset_id", "landscape_id", "wavelength_class", "scenario")], oracle_rows, by = "dataset_id")
far <- utils::read.csv(file.path(hpc, "metrics_far_dev.csv"), stringsAsFactors = FALSE)
far <- far[far$stratum %in% c("d3", "d4") & far$method == "karst_sparse_joint_balance" &
             far$dataset_id %in% index$dataset_id, ]
cols <- c("dataset_id", "landscape_id", "wavelength_class", "scenario", "method", "status", "stratum", "n_nodes",
          "truth_sd", "prediction_fraction", "spearman")
wl <- aggregate_spearman(rbind(far[cols], oracle_rows[cols]))
table <- reshape(wl, idvar = c("wavelength_class", "stratum"), timevar = "method", direction = "wide")
names(table) <- sub("^spearman\\.", "", names(table))
table$ratio <- table$karst_sparse_joint_balance / table$oracle_stationary
table$ratio_full <- table$karst_sparse_joint_balance / table$oracle_full
table <- table[order(as.numeric(sub("^w", "", table$wavelength_class)), table$stratum), ]
print(table, digits = 3, row.names = FALSE)
check <- table[table$wavelength_class %in% c("w0.4", "w0.8"), ]
near_ceiling <- all(check$ratio >= 0.8)
cat("\nRule: KARST >= 0.8 x ceiling at lambda 0.4 and 0.8, distances 3 and 4:", near_ceiling, "\n")
cat(if (near_ceiling) "-> R3 is judged on bias/RMSE only (no ranking criterion)\n" else
  "-> R3's ranking criterion applies (pooled Spearman gain >= 0.05, bootstrap CI excluding 0)\n")
saveRDS(list(table = table, near_ceiling = near_ceiling, per_dataset = oracle_rows, karst = far[cols],
             cov = lapply(wl_info, `[[`, "cov"), M = M), file.path(root, "d2_summary.rds"))
