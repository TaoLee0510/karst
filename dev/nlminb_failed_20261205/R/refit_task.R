# One step 2 task (PLAN.md): refit row SLURM_ARRAY_TASK_ID of manifest.tsv
# with the own round's settings (Code/rc/own/benchmark/sparse_two_timepoint
# config.R, methods.R; the fit draws no random numbers), check that its
# predictions reproduce the round's record, and keep its diagnostics in
# results/<id>__<method>.rds. The fit is kept (own_fits/<id>__<method>/
# karst_fit.Rds) only when its scale optimisation failed, for step 3.
lib <- Sys.getenv("NF_LIB", "")
if (nzchar(lib)) .libPaths(c(lib, .libPaths()))
suppressPackageStartupMessages(library(karst))
if (as.character(utils::packageVersion("karst")) != "1.1.4") stop("karst 1.1.4 (50e5889) expected")
brc <- Sys.getenv("BRC", "/share/lab_crd/taoli/Project/karst/benchmark/benchmark_rc")
manifest <- utils::read.delim("manifest.tsv", stringsAsFactors = FALSE)
row <- manifest[as.integer(Sys.getenv("SLURM_ARRAY_TASK_ID")), ]
key <- paste0(row$dataset_id, "__", row$method)
out <- file.path("results", paste0(key, ".rds"))
if (file.exists(out)) { cat("exists:", out, "\n"); quit(save = "no") }
started <- Sys.time()
initial_state <- c(karst_sparse_joint = "free", karst_sparse_joint_balance = "balance")[[row$method]]

result <- tryCatch({
  dataset <- readRDS(file.path(brc, "Data/rc/own_benchmark/datasets", paste0(row$dataset_id, ".rds")))
  nodes <- readRDS(file.path(brc, "Data/rc/own_benchmark/nodes", paste0(row$dataset_id, ".rds")))
  record <- readRDS(file.path(brc, "Results/rc/part2_own/round_6ae2a24/fits", paste0(key, ".rds")))
  counts <- dataset$counts
  storage.mode(counts) <- "integer"
  fit_started <- Sys.time()
  fit <- suppressWarnings(karst::fit_sparse_joint(counts, dt = dataset$interval, beta = dataset$beta,
                                                  birth_rate = 1, min_cn = 1L, max_cn = 8L,
                                                  initial_state = initial_state))
  fit_seconds <- as.numeric(difftime(Sys.time(), fit_started, units = "secs"))
  prediction <- stats::predict(fit, nodes$karyotype)
  old <- record$prediction
  at <- match(old$karyotype, prediction$karyotype)
  compare <- function(a, b) c(abs = max(abs(a - b)), rel = max(abs(a - b) / pmax(abs(b), 1e-300)))
  check <- rbind(fitness = compare(prediction$relative_fitness[at], old$fitness),
                 fitness_sd = compare(prediction$relative_sd[at], old$fitness_sd),
                 model_sd = compare(prediction$relative_sd_model[at], old$model_sd))
  same <- all(is.finite(at)) && all(check[, "abs"] <= 1e-10 | check[, "rel"] <= 1e-8)
  if (!same) stop("refit does not reproduce the round's predictions: ",
                  paste(capture.output(print(check)), collapse = " | "))
  d <- fit$diagnostics
  opt <- d$optimisation
  failed <- identical(opt$stage, "none") || identical(opt$nlminb_message, "nlminb failed")
  if (failed) {
    dir.create(file.path("own_fits", key), recursive = TRUE, showWarnings = FALSE)
    saveRDS(fit, file.path("own_fits", key, "karst_fit.Rds"))
  }
  list(id = row$dataset_id, method = row$method, scenario = row$scenario, record_detail = record$detail,
       convergence = d$convergence, message = d$message, objective = d$objective,
       posterior_objective = d$posterior_objective, history = d$history, history_profile = d$history_profile,
       optimisation = opt[setdiff(names(opt), c("flat_direction", "flat_composition"))],
       nlminb_failed = failed, log_scale = fit$posterior$log_scale,
       scales_at_start = all(abs(fit$posterior$log_scale - log(0.01)) < 1e-10),
       n_states = d$n_states, n_major = d$n_major, fit_seconds = fit_seconds, check = check, same = same)
}, error = function(e) list(id = row$dataset_id, method = row$method, scenario = row$scenario,
                            error = conditionMessage(e)))
result$task <- row$task
result$seconds_total <- as.numeric(difftime(Sys.time(), started, units = "secs"))
result$karst <- list(version = as.character(utils::packageVersion("karst")),
                     path = find.package("karst"))
result$node <- Sys.info()[["nodename"]]
result$written <- format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z")
dir.create("results", showWarnings = FALSE)
saveRDS(result, paste0(out, ".tmp"))
invisible(file.rename(paste0(out, ".tmp"), out))
cat(key, if (is.null(result$error)) sprintf("ok failed=%s", result$nlminb_failed) else
  paste("ERROR", result$error), sprintf("%.0f s\n", result$seconds_total))
