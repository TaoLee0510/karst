# W3.1 probes (EXPLORATORY, Mac; not a result): the study's measures of the probe fits of one data set, beside
# the saved Mac fits of lib_bp (A0: checks/w11/out/i1/bp_unset; A1: checks/w11/out/i1/bp_driver; b7b_diag A0).
#   Rscript step3/design/probes/code/probe_score.R <dataset_id>
# Appends to step3/design/probes/out/probe_scores.tsv (rows of this data set are replaced).
id <- commandArgs(TRUE)[[1L]]
study <- normalizePath("."); probes <- file.path(study, "step3", "design", "probes")
drv <- normalizePath(file.path(study, "..", "driver_landscape_20261204_1610"))
Sys.setenv(BP_STUDY = study, BP_DRV = drv)
.libPaths(c(file.path(probes, "lib"), .libPaths())); suppressPackageStartupMessages(library(karst))
source(file.path(study, "R", "bp_common.R")); source(file.path(study, "R", "bp_measures.R"))
bp_source_drv(drv)
ds <- readRDS(file.path(drv, "results/step1/datasets", paste0(id, ".rds")))
is_driver <- identical(ds$role, "driver")
truth <- stats::setNames(ds$nodes$truth_rate, ds$nodes$karyotype)
edges <- if (is_driver) dl_edge_table(ds) else NULL
scored <- ds$nodes[ds$nodes$benchmark_set, ]
fits <- list()
add <- function(label, file) if (file.exists(file)) { x <- readRDS(file); fits[[label]] <<- if (!is.null(x$fit)) x$fit else x }
add("A0 (saved, lib_bp)", file.path(study, "checks/w11/out/i1/bp_unset", paste0(id, ".rds")))
add("A0 (saved, b7b_diag)", file.path(study, "checks/b7b_diag/out/A0", paste0(id, ".rds")))
add("A1 (saved, lib_bp)", file.path(study, "checks/w11/out/i1/bp_driver", paste0(id, ".rds")))
for (d in list.dirs(file.path(probes, "out", "fits"), recursive = FALSE)) add(basename(d), file.path(d, paste0(id, ".rds")))
ref_states <- NULL
rows <- list()
for (label in names(fits)) {
  fit <- fits[[label]]
  if (is.null(fit$summary)) next
  p <- predict(fit, ds$nodes$karyotype)
  pred <- data.frame(karyotype = p$karyotype, fitness = p$relative_fitness, fitness_sd = p$relative_sd, stringsAsFactors = FALSE)
  st <- fit$summary
  if (is.null(ref_states)) ref_states <- st
  d <- fit$diagnostics; sc <- fit$trend$scales
  row <- data.frame(dataset_id = id, label = label, convergence = d$convergence, history = d$history, seconds = round(d$seconds, 1),
                    objective = round(d$posterior_objective, 3), sigma_dosage = sc[["dosage"]], sigma_curvature = sc[["curvature"]],
                    sigma_residual = sc[["residual"]], n_major = d$n_major, stringsAsFactors = FALSE)
  if (is_driver) {
    mr <- bp_major_recovery(st, pred, truth, ds$driver)
    inf <- bp_inflation(st, ds$driver)
    fav <- edges[edges$favoured, , drop = FALSE]
    em <- bp_edge_measures(edges, pred, bp_pair_kind(fav, ref_states))
    co <- fit$trend$coefficients; chr <- ds$driver$chr[[1L]]
    row <- cbind(row, major_recovery = mr$major_recovery, m1_all = em$value[em$measure == "m1_all"],
                 driver_part = em$value[em$measure == "driver_part_all"], inflation_primary = inf$inflation_primary,
                 inflation_fav_majors = inf$inflation_fav_majors,
                 driver_dosage = ds$driver$dir[[1L]] * co[[1L + chr]], driver_curvature = co[[1L + 22L + chr]])
  } else row <- cbind(row, major_recovery = NA, m1_all = NA, driver_part = NA, inflation_primary = NA, inflation_fav_majors = NA,
                      driver_dosage = NA, driver_curvature = NA)
  bs <- bp_benchmark_scores(scored, pred)
  v <- function(m) { x <- bs$value[bs$measure == m]; if (length(x)) x else NA }
  row <- cbind(row, rmse_d0 = v("rmse_rel_zero_d0"), rmse_d1 = v("rmse_rel_zero_d1"), rmse_d2 = v("rmse_rel_zero_d2"), spearman_d0 = v("spearman_d0"))
  if (!is.null(fit$posterior$zeta_level) && !is.null(fit$settings$probe$pool)) row$pool_level <- fit$posterior$zeta_level else row$pool_level <- NA
  un <- st$major & st$count_t0 == 0
  row$unseen_majors <- sum(un); row$unseen_major_mean_log_expected_t0 <- if (any(un)) mean(log(st$expected_t0[un])) else NA
  rows[[label]] <- row
}
out <- do.call(rbind, rows); rownames(out) <- NULL
file <- file.path(probes, "out", "probe_scores.tsv")
if (file.exists(file)) { old <- utils::read.delim(file, stringsAsFactors = FALSE); old <- old[old$dataset_id != id, ]; out2 <- rbind(old, out) } else out2 <- out
utils::write.table(out2, file, sep = "\t", quote = FALSE, row.names = FALSE)
num <- vapply(out, is.numeric, TRUE); out[num] <- lapply(out[num], function(x) signif(x, 3))
print(out[c("label", "convergence", "history", "seconds", "sigma_dosage", "sigma_curvature", "sigma_residual", "major_recovery", "m1_all", "driver_part",
            "inflation_primary", "driver_dosage", "driver_curvature", "rmse_d0", "rmse_d1", "rmse_d2", "pool_level", "unseen_majors", "unseen_major_mean_log_expected_t0")], row.names = FALSE)
