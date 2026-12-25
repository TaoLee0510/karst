#!/usr/bin/env Rscript
# Phase 0, D1 (dev/PLAN.md): RMF and NK landscape families with the design of
# the development benchmark. Functions in dev/R/families.R.
#
#   Rscript dev/phase0/d1_families.R truth FAMILY [WORKERS]     truth trajectories
#   Rscript dev/phase0/d1_families.R datasets FAMILY [WORKERS]  datasets, index, nodes
#   Rscript dev/phase0/d1_families.R stats                      the D1 rule (both families vs GRF)
#   Rscript dev/phase0/d1_families.R tasks                      HPC task table of the base fits
#   Rscript dev/phase0/d1_families.R TASK_FILE ID               one base fit (HPC array)
#   Rscript dev/phase0/d1_families.R scores                     base-fit scores vs the GRF dev set
# The parameter set of each family is dev_family_param_set in dev/R/families.R.

source(file.path(Sys.getenv("DEV_REPO", getwd()), "dev", "R", "common.R"))
source(file.path(dev_repo, "dev", "R", "families.R"))
d1_root <- file.path(dev_results, "phase0", "d1")
grf_ref <- file.path(d1_root, "grf_ref")

load_karst <- function() {
  lib <- Sys.getenv("DEV_LIBDIR", file.path(dev_results, "lib", "karst_base"))
  .libPaths(c(lib, .libPaths()))
  loadNamespace("karst")
}

parallel_map <- function(items, fun, workers) {
  out <- parallel::mclapply(items, function(x) tryCatch(fun(x), error = function(e) structure(conditionMessage(e), class = "d1_error")),
                            mc.cores = workers, mc.preschedule = FALSE)
  bad <- vapply(out, inherits, logical(1), "d1_error")
  if (any(bad)) stop(sum(bad), " task(s) failed; first: ", out[[which(bad)[1]]])
  out
}

stage_truth <- function(family, workers) {
  config <- dev_family_config(family)
  dev_load_abm()
  rows <- lapply(seq_len(nrow(config$landscapes)), function(i) config$landscapes[i, ])
  paths <- parallel_map(rows, function(l) dev_family_truth(config, l), workers)
  for (p in paths) {
    t <- readRDS(unlist(p))
    cat(t$landscape_id, "draw", t$landscape$draw, "founder fitness", round(t$landscape$founder_fitness, 3),
        "cells at 1440:", sum(t$snapshots[["1440"]]), "karyotypes:", length(t$snapshots[["1440"]]), "\n")
  }
}

stage_datasets <- function(family, workers) {
  config <- dev_family_config(family)
  dev_load_abm()
  plan <- dev_family_plan(config)
  paths <- parallel_map(plan, function(item) dev_family_make_dataset(config, item), workers)
  index <- do.call(rbind, lapply(seq_along(plan), function(i) {
    d <- readRDS(unlist(paths[[i]]))
    data.frame(dataset_id = d$dataset_id, family = family, landscape_id = d$landscape_id,
               scenario = d$scenario, role = "core", t(stt_count_profile(d$counts)), stringsAsFactors = FALSE)
  }))
  parallel_map(index$dataset_id, function(id) {
    d <- dev_family_dataset(config, id)
    dev_family_node_truth(config, d, dev_family_nodes(config, d))
    TRUE
  }, workers)
  utils::write.csv(index, file.path(config$output_dir, "dataset_index.csv"), row.names = FALSE)
  cat(family, ":", nrow(index), "datasets\n")
}

grf_core_ids <- function() {
  index <- utils::read.csv(file.path(grf_ref, "dataset_index_dev.csv"), stringsAsFactors = FALSE)
  index <- index[index$role == "core" & index$scoreboard & index$patient == 1, ]
  index$dataset_id[file.exists(file.path(grf_ref, "datasets", paste0(index$dataset_id, ".rds")))]
}

stage_stats <- function() {
  load_karst()
  grf <- do.call(rbind, lapply(grf_core_ids(), function(id) {
    cbind(data.frame(family = "grf", dataset_id = id), dev_family_count_stats(readRDS(file.path(grf_ref, "datasets", paste0(id, ".rds")))$counts))
  }))
  fam <- do.call(rbind, lapply(c("rmf", "nk"), function(family) {
    config <- dev_family_config(family)
    index <- utils::read.csv(file.path(config$output_dir, "dataset_index.csv"), stringsAsFactors = FALSE)
    do.call(rbind, lapply(index$dataset_id, function(id) {
      cbind(data.frame(family = family, dataset_id = id), dev_family_count_stats(dev_family_dataset(config, id)$counts))
    }))
  }))
  stats <- rbind(grf, fam)
  vars <- c("n_major", "domain_share", "n_karyotypes")
  range <- sapply(vars, function(v) stats::quantile(grf[[v]], c(0.1, 0.9)))
  verdict <- do.call(rbind, lapply(c("rmf", "nk"), function(family) {
    x <- stats[stats$family == family, ]
    med <- vapply(vars, function(v) stats::median(x[[v]]), numeric(1))
    inside <- med >= range[1, ] & med <= range[2, ]
    data.frame(family = family, statistic = vars, median = med, grf_q10 = range[1, ], grf_q90 = range[2, ],
               grf_median = vapply(vars, function(v) stats::median(grf[[v]]), numeric(1)), inside = inside)
  }))
  print(verdict, row.names = FALSE, digits = 3)
  pass <- tapply(verdict$inside, verdict$family, all)
  cat("D1 rule per family:", paste(names(pass), ifelse(pass, "PASS", "OUT OF RANGE"), collapse = "; "), "\n")
  tag <- paste(names(dev_family_param_set), dev_family_param_set, sep = "", collapse = "_")
  dev_save_rds(list(stats = stats, verdict = verdict, pass = pass, param_set = dev_family_param_set),
               file.path(d1_root, sprintf("stats_%s.rds", tag)))
}

stage_tasks <- function() {
  rows <- do.call(rbind, lapply(c("rmf", "nk"), function(family) {
    config <- dev_family_config(family)
    index <- utils::read.csv(file.path(config$output_dir, "dataset_index.csv"), stringsAsFactors = FALSE)
    data.frame(family = family, dataset_id = index$dataset_id, stringsAsFactors = FALSE)
  }))
  dir <- file.path(dev_repo, "dev", "phase0", "tasks")
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  utils::write.table(rows, file.path(dir, "d1_fits.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
  cat(nrow(rows), "fit tasks\n")
}

run_fit <- function(task_file, id) {
  load_karst()
  tasks <- utils::read.delim(task_file, stringsAsFactors = FALSE)
  ids <- if (grepl("-", id, fixed = TRUE)) { r <- as.integer(strsplit(id, "-")[[1]]); seq(r[1], r[2]) } else as.integer(id)
  for (i in ids[ids <= nrow(tasks)]) {
    config <- dev_family_config(tasks$family[[i]])
    path <- file.path(config$output_dir, "fits", paste0(tasks$dataset_id[[i]], "__karst_sparse_joint_balance.rds"))
    if (file.exists(path)) next
    dev_save_rds(dev_family_fit(config, tasks$dataset_id[[i]]), path)
  }
}

stage_scores <- function() {
  strata <- c("d0", "d1", "d2")
  keep <- c("rmse", "rmse_zero", "spearman", "coverage95", "bias")
  fam <- do.call(rbind, lapply(c("rmf", "nk"), function(family) {
    files <- list.files(file.path(d1_root, family, "fits"), full.names = TRUE)
    do.call(rbind, lapply(files, function(f) {
      x <- readRDS(f)
      if (!identical(x$status, "ok")) return(NULL)
      m <- x$metrics[x$metrics$stratum %in% strata, c("stratum", keep)]
      cbind(data.frame(family = family, dataset_id = x$dataset_id), m)
    }))
  }))
  grf <- utils::read.csv(file.path(grf_ref, "metrics_dev.csv"), stringsAsFactors = FALSE)
  grf <- grf[grf$method == "karst_sparse_joint_balance" & grf$role == "core" & grf$stratum %in% strata &
               grf$dataset_id %in% grf_core_ids(), ]
  grf <- cbind(data.frame(family = "grf", dataset_id = grf$dataset_id), grf[c("stratum", keep)])
  all <- rbind(grf, fam)
  all$rmse_ratio <- all$rmse / all$rmse_zero
  tab <- stats::aggregate(cbind(rmse, rmse_ratio, spearman, coverage95, bias) ~ family + stratum, all,
                          stats::median, na.action = stats::na.pass)
  n <- stats::aggregate(dataset_id ~ family + stratum, all, length)
  names(n)[3] <- "n"
  tab <- merge(tab, n)
  tab <- tab[order(match(tab$family, c("grf", "rmf", "nk")), tab$stratum), ]
  print(tab, row.names = FALSE, digits = 3)
  failed <- vapply(c("rmf", "nk"), function(family) {
    files <- list.files(file.path(d1_root, family, "fits"), full.names = TRUE)
    sum(vapply(files, function(f) !identical(readRDS(f)$status, "ok"), logical(1)))
  }, numeric(1))
  cat("failed fits:", paste(names(failed), failed, collapse = ", "), "\n")
  dev_save_rds(list(table = tab, rows = all, failed = failed), file.path(d1_root, "scores.rds"))
}

args <- commandArgs(TRUE)
if (sys.nframe() == 0L) {
  switch(args[[1L]],
    truth = stage_truth(args[[2L]], if (length(args) > 2) as.integer(args[[3L]]) else 3L),
    datasets = stage_datasets(args[[2L]], if (length(args) > 2) as.integer(args[[3L]]) else 3L),
    stats = stage_stats(),
    tasks = stage_tasks(),
    scores = stage_scores(),
    run_fit(args[[1L]], args[[2L]]))
}
