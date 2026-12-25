# One array task of the main run: row SLURM_ARRAY_TASK_ID of manifest.tsv.
# kind "paper": a stored benchmark_rc fit (karst_fit.Rds in `path`).
# kind "own":   an own-benchmark held-out dataset, refitted first with the
#               round's settings (karst_sparse_joint_balance), its
#               predictions checked against the round's record, the fit kept.
# Writes results/<id>.rds (and own_fits/<id>/karst_fit.Rds for "own").
source(Sys.getenv("MM_ENGINE", "R/mm_engine.R"))
mm_load_karst(Sys.getenv("MM_LIB", "lib"))
brc <- Sys.getenv("BRC", "/share/lab_crd/taoli/Project/karst/benchmark/benchmark_rc")
manifest <- utils::read.delim("manifest.tsv", stringsAsFactors = FALSE)
row <- manifest[as.integer(Sys.getenv("SLURM_ARRAY_TASK_ID")), ]
out <- file.path("results", paste0(row$id, ".rds"))
if (file.exists(out)) { cat("exists:", out, "\n"); quit(save = "no") }
started <- Sys.time()

refit_own <- function(dataset_id) {
  dataset <- readRDS(file.path(brc, "Data/rc/own_benchmark/datasets", paste0(dataset_id, ".rds")))
  nodes <- readRDS(file.path(brc, "Data/rc/own_benchmark/nodes", paste0(dataset_id, ".rds")))
  record <- readRDS(file.path(brc, "Results/rc/part2_own/round_6ae2a24/fits",
                              paste0(dataset_id, "__karst_sparse_joint_balance.rds")))
  counts <- dataset$counts
  storage.mode(counts) <- "integer"
  # config.R karst_sparse_joint_balance; the fit draws no random numbers.
  fit <- karst::fit_sparse_joint(counts, dt = dataset$interval, beta = dataset$beta, birth_rate = 1,
                                 min_cn = 1L, max_cn = 8L, initial_state = "balance")
  prediction <- stats::predict(fit, nodes$karyotype)
  old <- record$prediction
  at <- match(old$karyotype, prediction$karyotype)
  compare <- function(a, b) c(abs = max(abs(a - b)), rel = max(abs(a - b) / pmax(abs(b), 1e-300)))
  check <- rbind(fitness = compare(prediction$relative_fitness[at], old$fitness),
                 fitness_sd = compare(prediction$relative_sd[at], old$fitness_sd),
                 model_sd = compare(prediction$relative_sd_model[at], old$model_sd))
  same <- all(is.finite(at)) && all(check[, "abs"] <= 1e-10 | check[, "rel"] <= 1e-8)
  dir.create(file.path("own_fits", dataset_id), recursive = TRUE, showWarnings = FALSE)
  saveRDS(fit, file.path("own_fits", dataset_id, "karst_fit.Rds"))
  list(fit = fit, check = check, same = same, truth = dataset$truth, nodes = nodes)
}

result <- tryCatch({
  if (row$kind == "own") {
    own <- refit_own(row$id)
    if (!own$same) stop("refit does not reproduce the round's predictions: ",
                        paste(capture.output(print(own$check)), collapse = " | "))
    r <- mm_check_fit(own$fit, row$id)
    r$refit_check <- own$check
    r
  } else {
    mm_check_fit(readRDS(file.path(row$path, "karst_fit.Rds")), row$id)
  }
}, error = function(e) list(id = row$id, error = conditionMessage(e)))
result$row <- row
result$seconds_total <- as.numeric(difftime(Sys.time(), started, units = "secs"))
result$karst <- list(version = as.character(utils::packageVersion("karst")), lib = Sys.getenv("MM_LIB"))
result$node <- Sys.info()[["nodename"]]
result$written <- format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z")
dir.create("results", showWarnings = FALSE)
saveRDS(result, paste0(out, ".tmp"))
file.rename(paste0(out, ".tmp"), out)
cat(row$id, if (is.null(result$error)) "ok" else paste("ERROR", result$error), sprintf("%.0f s\n", result$seconds_total))
