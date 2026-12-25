#!/usr/bin/env Rscript
# Wrap-up of own benchmark round 6ae2a24 (doc/plan/own_benchmark_wrapup_6ae2a24_plan.md), on the HPC.
# The round's folder and the previous round's (e7e32f8) are read only; outputs go to
# DEV_RESULTS/ownround/. Definitions as doc/report/build/own_benchmark_summary.R and own_coverage.R.
#   mode check:     completeness: fit files and metric rows of every expected dataset x method, statuses,
#                   failure reasons, fit times                                     -> check.rds
#   mode numeric:   compact metric rows (d0-d4) of the scored methods, core and stress  -> numeric.rds
#   mode compare:   L01-L15 against round e7e32f8: datasets, KARST fits (status, karyotypes, predicted
#                   fitness and sd), alfak fits, metric rows                          -> compare.rds
#   mode direction: direction accuracy of one-copy changes per dataset, method and distance, one part of
#                   the scoreboard datasets                                            -> direction_<part>.csv
#   mode coverage:  per dataset, distance and observed: karyotypes inside the 95% interval with the
#                   reported and with the model sd, inner and outer misses, one part   -> coverage_<part>.csv
#   Rscript dev/ownround/wrapup_task.R TASK_FILE ID   (columns: mode, part, parts)
source(file.path(Sys.getenv("DEV_REPO", getwd()), "dev", "R", "common.R"))
args <- commandArgs(TRUE)
task <- dev_task_row(args[[1]], args[[2]])
own_res <- "/share/lab_crd/taoli/Project/karst/benchmark/results/sparse_two_timepoint_6ae2a24"
old_res <- "/share/lab_crd/taoli/Project/karst/benchmark/results/sparse_two_timepoint"
out_dir <- file.path(dev_results, "ownround")
dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)
out_path <- function(name) {
  p <- file.path(out_dir, name)
  if (grepl("(^|/)[.][.](/|$)", p) || !startsWith(normalizePath(dirname(p)), normalizePath(out_dir))) stop("write outside ", out_dir)
  p
}
cores <- as.integer(Sys.getenv("SLURM_CPUS_PER_TASK", "8"))
Sys.setenv(STT_OUTPUT_DIR = file.path(tempdir(), "stt_unused"))
old_wd <- setwd(dev_repo)
for (f in c("landscape.R", "config.R", "score.R")) source(file.path("benchmark", "sparse_two_timepoint", f))
config <- stt_config()
setwd(old_wd)
z <- stats::qnorm(0.975)
methods <- c(default = "karst_sparse_joint_balance", independent = "karst_sparse_joint", alfak5 = "alfak_minobs5",
             alfak10 = "alfak_minobs10", alfak20 = "alfak_minobs20", null = "zero")
karst_m <- methods[c("default", "independent")]
alfak_m <- methods[c("alfak5", "alfak10", "alfak20")]
index <- read.csv(file.path(own_res, "dataset_index_heldout.csv"), stringsAsFactors = FALSE)
sb <- index[index$scoreboard & index$role %in% c("core", "stress"), ]
part_of <- function(ids) {
  p <- as.integer(task$part); n <- as.integer(task$parts)
  ids[(seq_along(ids) - 1L) %% n == (p - 1L)]
}
fit_file <- function(root, id, m, far = FALSE) file.path(root, if (far) file.path("sweeps", "far", "fits") else "fits", sprintf("%s__%s.rds", id, m))
expected <- function() {
  core <- sb$dataset_id[sb$role == "core"]; all <- sb$dataset_id
  main <- rbind(expand.grid(dataset_id = all, method = c(karst_m, "zero"), stringsAsFactors = FALSE),
                expand.grid(dataset_id = core, method = alfak_m, stringsAsFactors = FALSE))
  far <- expand.grid(dataset_id = core, method = c(karst_m, alfak_m, "zero"), stringsAsFactors = FALSE)
  rbind(cbind(board = "main", main), cbind(board = "far", far))
}

if (task$mode == "check") {
  cat("scoreboard datasets:", nrow(sb), "(core", sum(sb$role == "core"), ", stress", sum(sb$role == "stress"), ")\n")
  print(table(sb$wavelength_class, sb$role))
  ex <- expected()
  ex$file <- file.exists(ifelse(ex$board == "far", fit_file(own_res, ex$dataset_id, ex$method, TRUE), fit_file(own_res, ex$dataset_id, ex$method)))
  near <- read.csv(file.path(own_res, "metrics_heldout.csv"), stringsAsFactors = FALSE)
  far <- read.csv(file.path(own_res, "sweeps", "far", "metrics_far_heldout.csv"), stringsAsFactors = FALSE)
  key <- function(a, b) paste(a, b, sep = "\r")
  strata_n <- function(m, strata) tapply(m$stratum %in% strata, key(m$dataset_id, m$method), sum)
  nn <- strata_n(near, c("d0", "d1", "d2")); fn <- strata_n(far, c("d3", "d4"))
  k <- key(ex$dataset_id, ex$method)
  ex$strata <- ifelse(ex$board == "main", nn[k], fn[k]); ex$strata[is.na(ex$strata)] <- 0L
  st <- rbind(transform(unique(near[c("dataset_id", "method", "status", "seconds")]), board = "main"),
              transform(unique(far[c("dataset_id", "method", "status", "seconds")]), board = "far"))
  ex <- merge(ex, st, by = c("board", "dataset_id", "method"), all.x = TRUE)
  ex <- merge(ex, sb[c("dataset_id", "wavelength_class", "scenario", "role")], by = "dataset_id")
  tab <- do.call(rbind, lapply(split(ex, ex[c("board", "method")], drop = TRUE), function(y) data.frame(
    board = y$board[1], method = y$method[1], expected = nrow(y), files = sum(y$file), scored_complete = sum(y$strata == 2L),
    ok = sum(y$status %in% "ok"), not_ok = sum(!is.na(y$status) & y$status != "ok"), unscored = sum(is.na(y$status)),
    seconds_median = stats::median(y$seconds, na.rm = TRUE), cpu_hours = sum(y$seconds, na.rm = TRUE) / 3600)))
  print(tab, row.names = FALSE)
  bad <- ex[!is.na(ex$status) & ex$status != "ok", ]
  reason <- function(i) {
    f <- tryCatch(readRDS(if (bad$board[i] == "far") fit_file(own_res, bad$dataset_id[i], bad$method[i], TRUE) else
      fit_file(own_res, bad$dataset_id[i], bad$method[i])), error = function(e) NULL)
    d <- if (is.null(f)) "unreadable" else paste(unlist(f$detail), collapse = " ")
    substr(gsub("\\s+", " ", d), 1, 90)
  }
  bad$reason <- if (nrow(bad)) unlist(parallel::mclapply(seq_len(nrow(bad)), reason, mc.cores = cores)) else character()
  bad$reason_short <- sub("^(.{0,60}).*$", "\\1", gsub("[0-9]+", "#", bad$reason))
  rs <- if (nrow(bad)) aggregate(dataset_id ~ board + method + status + reason_short, bad, length) else NULL
  cat("\nnot ok, by reason:\n"); print(rs, row.names = FALSE)
  dev_save_rds(list(table = tab, expected = ex, failed = bad, reasons = rs), out_path("check.rds"))
} else if (task$mode == "numeric") {
  cols <- c("dataset_id", "method", "status", "stratum", "n_nodes", "rmse", "rmse_zero", "spearman", "coverage95",
            "slope", "bias", "seconds")
  near <- read.csv(file.path(own_res, "metrics_heldout.csv"), stringsAsFactors = FALSE)
  far <- read.csv(file.path(own_res, "sweeps", "far", "metrics_far_heldout.csv"), stringsAsFactors = FALSE)
  cols <- intersect(cols, intersect(names(near), names(far)))
  m <- rbind(near[near$stratum %in% c("d0", "d1", "d2"), cols], far[far$stratum %in% c("d3", "d4"), cols])
  m <- m[m$method %in% methods & m$dataset_id %in% sb$dataset_id, ]
  m <- merge(m, sb[c("dataset_id", "landscape_id", "wavelength_class", "scenario", "role")], by = "dataset_id")
  cat("rows", nrow(m), "\n"); print(table(m$method, m$stratum))
  dev_save_rds(m, out_path("numeric.rds"))
} else if (task$mode == "compare") {
  ids <- sb$dataset_id[as.integer(sub("^heldout_L", "", sb$landscape_id)) <= 15L]
  cat("L01-L15 scoreboard datasets:", length(ids), "\n")
  same_counts <- unlist(parallel::mclapply(ids, function(id) {
    a <- readRDS(file.path(own_res, "datasets", paste0(id, ".rds"))); bp <- file.path(old_res, "datasets", paste0(id, ".rds"))
    if (!file.exists(bp)) return(NA)
    b <- readRDS(bp); identical(a$counts, b$counts)
  }, mc.cores = cores))
  cat("datasets with identical counts:", sum(same_counts, na.rm = TRUE), " differing:", sum(!same_counts, na.rm = TRUE),
      " missing in e7e32f8:", sum(is.na(same_counts)), "\n")
  grid <- rbind(expand.grid(board = "main", dataset_id = ids, method = c(karst_m, alfak_m), stringsAsFactors = FALSE),
                expand.grid(board = "far", dataset_id = ids[sb$role[match(ids, sb$dataset_id)] == "core"], method = c(karst_m, alfak_m),
                            stringsAsFactors = FALSE))
  grid <- grid[!(grid$method %in% alfak_m & sb$role[match(grid$dataset_id, sb$dataset_id)] != "core"), ]
  one <- function(i) {
    g <- grid[i, ]; far <- g$board == "far"
    np <- fit_file(own_res, g$dataset_id, g$method, far); op <- fit_file(old_res, g$dataset_id, g$method, far)
    if (!file.exists(op)) op <- sub("__karst_", "__alfak2_", sub("__alfak_", "__alfakR_", op))
    base <- data.frame(g, status = NA_character_, old_status = NA_character_, karyotypes_equal = NA,
                       fitness_max_diff = NA_real_, sd_max_diff = NA_real_, seconds = NA_real_, old_seconds = NA_real_,
                       stringsAsFactors = FALSE)
    if (!file.exists(np)) return(base)
    n <- readRDS(np); base$status <- n$status; base$seconds <- n$seconds
    if (!file.exists(op)) return(base)
    o <- readRDS(op); base$old_status <- o$status; base$old_seconds <- o$seconds
    pn <- n$prediction; po <- o$prediction
    if (is.null(pn) || is.null(po)) return(base)
    base$karyotypes_equal <- identical(sort(as.character(pn$karyotype)), sort(as.character(po$karyotype)))
    j <- match(as.character(pn$karyotype), as.character(po$karyotype)); ok <- !is.na(j)
    if (any(ok)) {
      base$fitness_max_diff <- max(abs(pn$fitness[ok] - po$fitness[j[ok]]), na.rm = TRUE)
      if (!is.null(pn$fitness_sd) && !is.null(po$fitness_sd)) base$sd_max_diff <- max(abs(pn$fitness_sd[ok] - po$fitness_sd[j[ok]]), na.rm = TRUE)
    }
    base
  }
  rows <- do.call(rbind, parallel::mclapply(seq_len(nrow(grid)), one, mc.cores = cores))
  summ <- do.call(rbind, lapply(split(rows, rows[c("board", "method")], drop = TRUE), function(y) data.frame(
    board = y$board[1], method = y$method[1], fits = nrow(y), with_old = sum(!is.na(y$old_status)),
    status_same = sum(y$status == y$old_status, na.rm = TRUE), karyotypes_same = sum(y$karyotypes_equal, na.rm = TRUE),
    identical_fitness = sum(y$fitness_max_diff == 0, na.rm = TRUE), max_fitness_diff = suppressWarnings(max(y$fitness_max_diff, na.rm = TRUE)),
    median_fitness_diff = stats::median(y$fitness_max_diff, na.rm = TRUE))))
  print(summ, row.names = FALSE)
  rd <- function(res, file, strata) {
    m <- read.csv(file.path(res, file), stringsAsFactors = FALSE)
    m[m$dataset_id %in% ids & m$stratum %in% strata & m$method %in% c(methods, "alfak2_sparse_joint_balance", "alfak2_sparse_joint", "alfakR_minobs5", "alfakR_minobs10", "alfakR_minobs20"),
      intersect(c("dataset_id", "method", "status", "stratum", "rmse", "rmse_zero", "spearman", "coverage95"), names(m))]
  }
  mets <- list(new = rbind(rd(own_res, "metrics_heldout.csv", c("d0", "d1", "d2")), rd(own_res, file.path("sweeps", "far", "metrics_far_heldout.csv"), c("d3", "d4"))),
               old = tryCatch(rbind(rd(old_res, "metrics_heldout.csv", c("d0", "d1", "d2")),
                                    rd(old_res, file.path("sweeps", "far", "metrics_far_heldout.csv"), c("d3", "d4"))), error = function(e) NULL))
  dev_save_rds(list(datasets_same = sum(same_counts, na.rm = TRUE), datasets_differ = sum(!same_counts, na.rm = TRUE),
                    datasets_missing = sum(is.na(same_counts)), fits = rows, summary = summ, metrics = mets), out_path("compare.rds"))
} else if (task$mode == "direction") {
  direction <- function(nodes, truth, prediction, keep_distances) {
    table <- stt_score_predictions(nodes, truth, prediction, config$scoring$reference_min_count)$nodes
    cn <- stt_parse_karyotypes(table$karyotype)
    index_of <- stats::setNames(seq_len(nrow(table)), table$karyotype)
    edges <- do.call(rbind, lapply(seq_len(ncol(cn)), function(chr) {
      moved <- cn; moved[, chr] <- moved[, chr] + 1
      child <- index_of[stt_format_karyotypes(moved)]; keep <- which(!is.na(child))
      cbind(keep, unname(child[keep]))
    }))
    d <- pmax(table$distance[edges[, 1]], table$distance[edges[, 2]])
    dt <- table$truth_relative[edges[, 2]] - table$truth_relative[edges[, 1]]
    dp <- table$pred_relative[edges[, 2]] - table$pred_relative[edges[, 1]]
    dp[abs(dp) < 1e-12] <- 0
    score <- ifelse(dp == 0, 0.5, as.numeric(sign(dp) == sign(dt)))
    ok <- dt != 0
    do.call(rbind, lapply(keep_distances, function(k) { use <- ok & d == k
      data.frame(stratum = paste0("d", k), n_pairs = sum(use), direction = if (any(use)) mean(score[use]) else NA_real_) }))
  }
  get_pred <- function(path) {
    if (!file.exists(path)) return(data.frame(karyotype = character(), fitness = numeric()))
    p <- readRDS(path)$prediction
    if (is.null(p)) data.frame(karyotype = character(), fitness = numeric()) else p
  }
  ids <- part_of(sb$dataset_id)
  cat("part", task$part, "of", task$parts, ":", length(ids), "datasets\n")
  rows <- parallel::mclapply(ids, function(id) {
    role <- sb$role[match(id, sb$dataset_id)]
    dataset <- readRDS(file.path(own_res, "datasets", paste0(id, ".rds")))
    nn <- readRDS(file.path(own_res, "nodes", paste0(id, ".rds"))); tn <- stt_true_growth_rate(nn$karyotype, dataset$truth)
    ms <- if (role == "core") c(karst_m, alfak_m) else karst_m
    out <- lapply(names(ms), function(mm) cbind(dataset_id = id, method = mm, direction(nn, tn, get_pred(fit_file(own_res, id, ms[[mm]])), 0:2)))
    if (role == "core") {
      ff <- readRDS(file.path(own_res, "sweeps", "far", "nodes", paste0(id, ".rds"))); tf <- stt_true_growth_rate(ff$karyotype, dataset$truth)
      out <- c(out, lapply(names(ms), function(mm) cbind(dataset_id = id, method = mm, direction(ff, tf, get_pred(fit_file(own_res, id, ms[[mm]], TRUE)), 3:4))))
    }
    do.call(rbind, out)
  }, mc.cores = cores, mc.preschedule = FALSE)
  bad <- vapply(rows, inherits, logical(1), "try-error")
  if (any(bad)) stop("direction failed for: ", paste(ids[bad], collapse = ", "))
  utils::write.csv(do.call(rbind, rows), out_path(sprintf("direction_%02d.csv", as.integer(task$part))), row.names = FALSE)
  cat("done\n")
} else if (task$mode == "coverage") {
  ids <- part_of(sb$dataset_id)
  cat("part", task$part, "of", task$parts, ":", length(ids), "datasets\n")
  rows <- parallel::mclapply(ids, function(id) {
    dataset <- readRDS(file.path(own_res, "datasets", paste0(id, ".rds")))
    nodes <- readRDS(file.path(own_res, "nodes", paste0(id, ".rds"))); truth <- stt_true_growth_rate(nodes$karyotype, dataset$truth)
    do.call(rbind, lapply(names(karst_m), function(mm) {
      fp <- fit_file(own_res, id, karst_m[[mm]]); if (!file.exists(fp)) return(NULL)
      p <- readRDS(fp)$prediction; if (is.null(p)) return(NULL)
      sc <- lapply(c(calibrated = "fitness_sd", model = "model_sd"), function(col)
        stt_score_predictions(nodes, truth, data.frame(karyotype = p$karyotype, fitness = p$fitness, fitness_sd = p[[col]]),
                              config$scoring$reference_min_count)$nodes)
      t <- sc$calibrated; r <- t$pred_relative; tr <- t$truth_relative; s <- t$pred_sd; sm <- sc$model$pred_sd
      ok <- t$distance <= 2 & is.finite(s) & is.finite(sm)
      lo <- r - z * s; hi <- r + z * s
      inner <- (r > 0 & tr < lo) | (r < 0 & tr > hi); outer <- !(tr >= lo & tr <= hi) & !inner
      d <- data.frame(distance = t$distance, observed = (t$count_t0 + t$count_t1) > 0, cal_in = tr >= lo & tr <= hi,
                      model_in = abs(tr - r) <= z * sm, inner = inner, outer = outer, excl0 = abs(r) > z * s)[ok, ]
      if (!nrow(d)) return(NULL)
      d$n <- 1L
      a <- aggregate(cbind(n, cal_in, model_in, inner, outer, excl0) ~ distance + observed, d, sum)
      cbind(dataset_id = id, method = mm, a)
    }))
  }, mc.cores = cores, mc.preschedule = FALSE)
  bad <- vapply(rows, inherits, logical(1), "try-error")
  if (any(bad)) stop("coverage failed for: ", paste(ids[bad], collapse = ", "))
  utils::write.csv(do.call(rbind, rows), out_path(sprintf("coverage_%02d.csv", as.integer(task$part))), row.names = FALSE)
  cat("done\n")
} else stop("unknown mode ", task$mode)
