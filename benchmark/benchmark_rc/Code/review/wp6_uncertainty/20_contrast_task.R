# WP6: measure event, epistasis and sign-reversal uncertainties for one
# eligible simulated dataset, using whole stored columns of each export.
# Rscript wp6_uncertainty/20_contrast_task.R DATASET_FILE ROSTER [PILOT_ROOT]
args <- commandArgs(trailingOnly = TRUE)
stopifnot(length(args) %in% c(2L, 3L))
home <- Sys.getenv("ROUND_HOME")
source(file.path(home, "sim", "sim_api.R"))
source(file.path(home, "lib", "methods.R"))
source(file.path(home, "lib", "scoring.R"))
source(file.path(home, "wp6_uncertainty", "contrasts.R"))
stopifnot(nzchar(Sys.getenv("RVSIM_LIB")), requireNamespace("karst", quietly = TRUE))
rv_load_simulators()
ns <- asNamespace("karst")

d <- readRDS(args[[1L]])
stopifnot(d$set %in% c("U0", "U2", "U4"), d$split != "sealed")
out <- if (length(args) == 3L) args[[3L]] else file.path(home, "scores", "wp6", "rows")
out <- file.path(out, d$set, paste0(d$dataset_id, ".rds"))
if (file.exists(out)) quit(save = "no")
roster <- utils::read.delim(args[[2L]], stringsAsFactors = FALSE)
roster <- roster[roster$dataset_id == d$dataset_id, ]
stopifnot(nrow(roster) > 0L, !anyDuplicated(roster[c("method", "beta")]))
land <- readRDS(file.path(home, "data", "sim", "design", "landscapes", paste0(d$landscape_id, ".rds")))
style <- rv_grf_style(d$simulator)
meta <- data.frame(dataset_id = d$dataset_id, simulator = d$simulator, set = d$set, design = d$design,
                   landscape_id = d$landscape_id, family = land$family, true_beta = d$beta)
fit_started <- proc.time()[["elapsed"]]
measures <- list()
zeros <- list()
status <- list()

for (i in seq_len(nrow(roster))) {
  x <- roster[i, ]
  root <- file.path(x$out_root, d$set, sprintf("%s__b%s", x$method, format(x$beta, scientific = TRUE)), d$dataset_id)
  dir <- file.path(root, "minobs_10")
  run_path <- file.path(root, "run.Rds")
  run <- if (file.exists(run_path)) readRDS(run_path) else list(status = "missing")
  info <- cbind(meta, method = x$method, fit_beta = x$beta)
  paths <- file.path(dir, c("landscape.Rds", "landscape_posterior_samples.Rds"))
  done <- identical(run$status, "ok") && all(file.exists(paths))
  karst_method <- startsWith(x$method, "karst")
  status[[i]] <- cbind(info, fit_status = run$status, draw_export_exists = done)
  if (!done) next
  export <- readRDS(paths[1L])
  draws <- as.matrix(readRDS(paths[2L]))
  keys <- as.character(export$k)
  stopifnot(nrow(export) == nrow(draws), ncol(draws) > 0L, !anyDuplicated(keys))
  valid <- rowSums(is.finite(draws)) > 0L
  if (any(valid)) {
    delta <- rowMeans(draws[valid, , drop = FALSE], na.rm = TRUE) - export$mean[valid]
    stopifnot(all(is.finite(delta)), max(abs(delta)) < 1e-7)
  }
  freq <- keys[export$fq %in% TRUE]
  fit <- if (karst_method) readRDS(file.path(root, "karst_fit.Rds")) else NULL
  domain <- if (karst_method) as.character(fit$summary$karyotype) else keys[export$fq %in% TRUE | export$nn %in% TRUE]
  raw <- rv_fitness(land, keys, style)
  cn <- rv_parse_karyotypes(keys)
  viable <- rv_viable(land, cn) & rowSums(cn < 1) == 0L & is.finite(raw) & raw > 0
  if (d$simulator == "abm_karst") viable <- viable & rowSums(cn > 8) == 0L
  geometry <- rv_contrast_geometry(keys, freq, domain, viable)
  modes <- list(export = list(draws = draws, truth = raw, scale = "division fitness"))
  if (karst_method) {
    solver <- ns$sparse_joint_rebuild(fit)$solver
    p <- stats::predict(fit, keys)
    p$relative_sd <- p$relative_sd_model
    set.seed(d$seed + i)
    draws_model <- ns$sparse_joint_relative_draws(fit, solver, keys, p, 500L)$relative
    modes$model <- list(draws = p$relative_fitness + draws_model, truth = rv_truth_rate(raw, d$simulator, d$beta),
                        scale = "effective net growth per day")
    major <- as.character(fit$summary$karyotype[fit$summary$major])
    groups <- data.table::rbindlist(lapply(major, function(anchor) {
      cn <- rv_parse_karyotypes(anchor)
      neighbours <- rv_one_step(cn[1L, ])
      keep <- rowSums(neighbours < 1) == 0L & rv_viable(land, neighbours)
      if (d$simulator == "abm_karst") keep <- keep & rowSums(neighbours > 8) == 0L
      neighbours <- neighbours[keep, , drop = FALSE]
      if (!nrow(neighbours)) return(NULL)
      labels <- do.call(paste, c(as.data.frame(neighbours), sep = "."))
      data.frame(observed = labels %in% rownames(d$counts), domain = labels %in% domain,
                 deficit = rv_fitness(land, neighbours, style) < rv_fitness(land, cn, style))
    }))
    if (nrow(groups)) zeros[[i]] <- cbind(info, groups[, .(events = .N, true_deficit = sum(deficit)), by = .(observed, domain)],
                                         turnover_per_30d = d$dynamics$turnover_per_30d)
  }
  for (mode in names(modes)) {
    m <- modes[[mode]]
    tab <- data.table::rbindlist(list(rv_intervals(geometry$events, m$draws, m$truth, "event"),
                                      rv_intervals(geometry$epistasis, m$draws, m$truth, "epistasis"),
                                      rv_sign_reversal(geometry$events, m$draws, m$truth)), fill = TRUE)
    if (nrow(tab)) {
      measures[[length(measures) + 1L]] <- cbind(info, draw_mode = mode, scale = m$scale, draws = ncol(m$draws),
                                                candidates_event = nrow(geometry$events),
                                                candidates_epistasis = nrow(geometry$epistasis), tab)
    }
  }
}
elapsed <- proc.time()[["elapsed"]] - fit_started
rv_save_atomic(list(measures = data.table::rbindlist(measures, fill = TRUE), zero_counts = data.table::rbindlist(zeros),
                    fits = data.table::rbindlist(status), elapsed = elapsed, peak_mb = rv_peak_mb()), out)
cat(sprintf("WP6 %s: %d fits of %d with draw exports, %.2f s, peak %.1f MB\n", d$dataset_id,
            sum(vapply(status, function(s) s$draw_export_exists, logical(1))), length(status), elapsed, rv_peak_mb()))
