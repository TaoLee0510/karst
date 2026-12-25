#!/usr/bin/env Rscript
# R6 dosage prior: the score landscape family (dev/phase3/r6_dosage_spec.md).
#   Rscript dev/phase3/r6_dosage_family.R truth [WORKERS]
#   Rscript dev/phase3/r6_dosage_family.R datasets [WORKERS]
#   Rscript dev/phase3/r6_dosage_family.R stats      the family rule against the GRF dev core set
source(file.path(Sys.getenv("DEV_REPO", getwd()), "dev", "R", "common.R"))
source(file.path(dev_repo, "dev", "R", "families.R"))
source(file.path(dev_repo, "dev", "R", "score_family.R"))
grf_ref <- file.path(dev_results, "phase0", "d1", "grf_ref")

pmap <- function(items, fun, workers) {
  out <- parallel::mclapply(items, function(x) tryCatch(fun(x), error = function(e) structure(conditionMessage(e), class = "err")),
                            mc.cores = workers, mc.preschedule = FALSE)
  bad <- vapply(out, inherits, logical(1), "err")
  if (any(bad)) stop(sum(bad), " failed; first: ", out[[which(bad)[1]]])
  out
}

stage_truth <- function(workers) {
  config <- score_config()
  score_load_abm()
  rows <- lapply(seq_len(nrow(config$landscapes)), function(i) config$landscapes[i, ])
  for (p in pmap(rows, function(l) score_truth(config, l), workers)) {
    t <- readRDS(unlist(p))
    cat(t$landscape_id, "draw", t$landscape$draw, "founder", round(t$landscape$founder_fitness, 3),
        "cells at 1440:", sum(t$snapshots[["1440"]]), "karyotypes:", length(t$snapshots[["1440"]]), "\n")
  }
}

stage_datasets <- function(workers) {
  config <- score_config()
  score_load_abm()
  plan <- dev_family_plan(config)
  paths <- pmap(plan, function(item) score_make_dataset(config, item), workers)
  index <- do.call(rbind, lapply(seq_along(plan), function(i) {
    d <- readRDS(unlist(paths[[i]]))
    data.frame(dataset_id = d$dataset_id, family = "score", landscape_id = d$landscape_id, scenario = d$scenario,
               role = "core", t(stt_count_profile(d$counts)), stringsAsFactors = FALSE)
  }))
  pmap(index$dataset_id, function(id) {
    d <- score_dataset(config, id)
    nodes <- dev_family_nodes(config, d)
    score_node_truth(config, d, nodes)
    score_far(config, d)
    TRUE
  }, workers)
  utils::write.csv(index, file.path(config$output_dir, "dataset_index.csv"), row.names = FALSE)
  cat(nrow(index), "datasets\n")
}

stage_stats <- function() {
  .libPaths(c(file.path(dev_results, "lib", "karst_base"), .libPaths()))
  loadNamespace("karst")
  gi <- utils::read.csv(file.path(grf_ref, "dataset_index_dev.csv"), stringsAsFactors = FALSE)
  gi <- gi[gi$role == "core" & gi$scoreboard & gi$patient == 1, ]
  gi <- gi$dataset_id[file.exists(file.path(grf_ref, "datasets", paste0(gi$dataset_id, ".rds")))]
  grf <- do.call(rbind, lapply(gi, function(id) dev_family_count_stats(readRDS(file.path(grf_ref, "datasets", paste0(id, ".rds")))$counts)))
  config <- score_config()
  index <- utils::read.csv(file.path(config$output_dir, "dataset_index.csv"), stringsAsFactors = FALSE)
  sc <- do.call(rbind, lapply(index$dataset_id, function(id) dev_family_count_stats(score_dataset(config, id)$counts)))
  vars <- c("n_major", "domain_share", "n_karyotypes")
  out <- data.frame(statistic = vars,
                    score_median = vapply(vars, function(v) stats::median(sc[[v]]), numeric(1)),
                    grf_q10 = vapply(vars, function(v) stats::quantile(grf[[v]], 0.1), numeric(1)),
                    grf_q90 = vapply(vars, function(v) stats::quantile(grf[[v]], 0.9), numeric(1)))
  out$inside <- out$score_median >= out$grf_q10 & out$score_median <= out$grf_q90
  print(out, row.names = FALSE, digits = 3)
  cat("score family rule (param set", config$param_set, "):", if (all(out$inside)) "PASS" else "OUT OF RANGE", "\n")
  dev_save_rds(list(stats = out, per_dataset = sc, param_set = config$param_set),
               file.path(dev_results, "phase3", "r6d", sprintf("family_stats_set%s.rds", config$param_set)))
}

a <- commandArgs(TRUE)
w <- if (length(a) > 1) as.integer(a[[2]]) else 2L
switch(a[[1]], truth = stage_truth(w), datasets = stage_datasets(w), stats = stage_stats())
