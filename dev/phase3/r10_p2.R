#!/usr/bin/env Rscript
# R10, piecewise part, criterion P2 (dev/phase3/r10_spec.md): an ABM whose
# landscape switches at day 30 (A -> B, half the waves of A redrawn), time
# points 0/30/60/90 days, 1000 cells each; the constant anchored fit (base)
# against the piecewise fit (treated shares 0, 1/2, 2/3), both scored on A
# (the untreated landscape) at distances 0-2.
#   Rscript dev/phase3/r10_p2.R data            # make the 24 datasets
#   Rscript dev/phase3/r10_p2.R fit METHOD IDS  # METHOD base|piecewise; IDS a-b
#   Rscript dev/phase3/r10_p2.R score
source(file.path(Sys.getenv("DEV_REPO", getwd()), "dev", "R", "common.R"))
for (part in c("landscape.R", "config.R", "generate.R", "profile.R", "score.R")) {
  source(file.path(dev_repo, "benchmark", "sparse_two_timepoint", part))
}
out <- file.path(dev_results, "phase3", "r10", "p2")
truth_dir <- file.path(dev_inputs, "devbench", "truth")
config <- stt_config(file.path(dev_results, "abm_cache", "r10_p2"))
times <- c(0, 30, 60, 90)
treated <- c(0, 0.5, 2 / 3)
plan <- expand.grid(replicate = 1:2, landscape = sprintf("dev_L%02d", 1:12), stringsAsFactors = FALSE)
plan$id <- sprintf("%s_r%d", plan$landscape, plan$replicate)

make_data <- function() {
  for (i in seq_len(nrow(plan))) {
    path <- file.path(out, "datasets", paste0(plan$id[[i]], ".rds"))
    if (file.exists(path)) next
    truth <- readRDS(file.path(truth_dir, paste0(plan$landscape[[i]], "_P01.rds")))
    start <- stt_snapshot(truth, 1440)
    seed <- 640000L + i * 10L
    shifted <- stt_shift_centroids(truth, start, 0.5, seed)
    a <- dev_run_abm(start, config$abm, record_days = 30, seed = seed + 1, beta = truth$beta,
                     culling_survival = config$abm$culling_survival, centroids = truth$centroids,
                     wavelength = truth$wavelength)
    p30 <- a$populations[[1L]]
    b <- dev_run_abm(p30, config$abm, record_days = c(30, 60), seed = seed + 2, beta = truth$beta,
                     culling_survival = config$abm$culling_survival, centroids = shifted,
                     wavelength = truth$wavelength)
    pops <- list(start, p30, b$populations[[1L]], b$populations[[2L]])
    set.seed(seed + 3)
    labels <- unique(unlist(lapply(pops, names)))
    counts <- vapply(pops, function(p) {
      v <- stats::setNames(numeric(length(labels)), labels)
      v[names(p)] <- stats::rmultinom(1L, 1000, p / sum(p))[, 1L]
      v
    }, numeric(length(labels)))
    counts <- matrix(counts, nrow = length(labels), dimnames = list(labels, as.character(times)))
    counts <- counts[rowSums(counts) > 0, , drop = FALSE]
    collapsed <- cbind(counts[, 1L], rowSums(counts[, -1L, drop = FALSE]))
    rownames(collapsed) <- rownames(counts)
    nodes <- stt_scoring_nodes(collapsed, 1L, 8L, 2000L, 2000L, seed)
    dev_save_rds(list(id = plan$id[[i]], counts = counts, times = times, beta = truth$beta, nodes = nodes,
                      truth_a = list(centroids = truth$centroids, wavelength = truth$wavelength,
                                     abm_delta_t = truth$abm_delta_t),
                      centroids_b = shifted), path)
  }
}

fit_one <- function(method, i) {
  path <- file.path(out, "fits", method, paste0(plan$id[[i]], ".rds"))
  if (file.exists(path)) return(invisible())
  d <- readRDS(file.path(out, "datasets", paste0(plan$id[[i]], ".rds")))
  args <- list(d$counts, times = d$times, beta = d$beta, birth_rate = 1, min_cn = 1L, max_cn = 8L)
  if (method == "piecewise") args$treated <- treated
  started <- proc.time()[["elapsed"]]
  fit <- tryCatch(suppressWarnings(do.call(karst::fit_sparse_joint, args)), error = function(e) e)
  res <- list(id = d$id, method = method, seconds = proc.time()[["elapsed"]] - started)
  if (inherits(fit, "error")) return(dev_save_rds(c(res, list(status = "failed", detail = conditionMessage(fit))), path))
  p <- stats::predict(fit, d$nodes$karyotype)
  pred <- data.frame(karyotype = p$karyotype, fitness = p$relative_fitness, fitness_sd = p$relative_sd,
                     stringsAsFactors = FALSE)
  truth <- stt_true_growth_rate(d$nodes$karyotype, d$truth_a)
  sc <- stt_score_predictions(d$nodes, truth, pred, 5)
  n <- sc$nodes[sc$nodes$distance <= 2, ]
  dev_save_rds(c(res, list(status = "ok", rmse = sqrt(mean((n$pred_relative - n$truth_relative)^2)),
                           metrics = sc$metrics, scales = fit$trend$scales,
                           dropped_samples = NROW(fit$diagnostics$dropped_samples))), path)
}

score <- function() {
  read <- function(m) do.call(rbind, lapply(list.files(file.path(out, "fits", m), full.names = TRUE), function(f) {
    x <- readRDS(f); data.frame(id = x$id, status = x$status, rmse = if (is.null(x$rmse)) NA else x$rmse)
  }))
  a <- read("base"); b <- read("piecewise")
  m <- merge(a, b, by = "id", suffixes = c("_base", "_piecewise"))
  m$ratio <- m$rmse_piecewise / m$rmse_base
  print(m, digits = 3, row.names = FALSE)
  med <- stats::median(m$ratio, na.rm = TRUE)
  cat(sprintf("datasets %d (both ok %d); median RMSE ratio piecewise/base %.3f -> P2 %s\n", nrow(m),
              sum(m$status_base == "ok" & m$status_piecewise == "ok"), med, if (isTRUE(med <= 0.9)) "PASS" else "FAIL"))
  dev_save_rds(list(table = m, median = med, pass = isTRUE(med <= 0.9)), file.path(out, "p2_summary.rds"))
}

a <- commandArgs(TRUE)
if (grepl("\\.tsv$", a[[1]])) {
  # called by dev/hpc/array_task.sh: TASK_FILE ID, columns method, index
  t <- utils::read.delim(a[[1]], stringsAsFactors = FALSE)[as.integer(a[[2]]), ]
  a <- c("fit", t$method, paste(t$index, t$index, sep = "-"))
}
if (a[[1]] == "data") make_data() else if (a[[1]] == "fit") {
  lib <- if (a[[2]] == "piecewise") "karst_r10p" else "karst_base"
  .libPaths(c(file.path(dev_results, "lib", lib), .libPaths()))
  loadNamespace("karst")
  r <- as.integer(strsplit(a[[3]], "-")[[1]])
  for (i in seq(r[[1]], r[[2]])) fit_one(a[[2]], i)
} else score()
