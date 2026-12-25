#!/usr/bin/env Rscript
# Phase 2: one fit scored near (distances 0-2, the adapter's nodes) and far
# (distances 3-4: the far sweep's nodes, validation/sparse_joint/far_distance.R).
#   Rscript dev/phase2/far_fit.R TASK_FILE ID   (columns: method, lib, kind, dataset_id, extra)
# Far nodes: dev/heldout from the far sweep (HPC karst clone sweeps/far/nodes,
# or dev/results/inputs/devbench_far locally); rmf/nk made the same way
# (stt_far_nodes(counts, 1, 8, 2000, seed + 3)) and cached.
# Output: DEV_RESULTS/phase2/fits/<method>/<kind>/<dataset_id>.rds
source(file.path(Sys.getenv("DEV_REPO", getwd()), "dev", "R", "common.R"))
for (f in c("eset.R", "devbench.R", "adapters.R")) source(file.path(dev_repo, "dev", "R", f))
args <- commandArgs(TRUE)
tasks <- utils::read.delim(args[[1L]], stringsAsFactors = FALSE)
ids <- if (grepl("-", args[[2L]], fixed = TRUE)) {
  r <- as.integer(strsplit(args[[2L]], "-", fixed = TRUE)[[1L]]); seq(r[[1L]], r[[2L]])
} else as.integer(args[[2L]])
library_dir <- Sys.getenv("DEV_LIBDIR", "")
if (!nzchar(library_dir)) library_dir <- file.path(dev_results, "lib", tasks$lib[[ids[[1L]]]])
.libPaths(c(library_dir, .libPaths()))
loadNamespace("karst")

far_nodes <- function(a) {
  if (a$kind %in% c("dev", "heldout")) {
    local <- file.path(dev_inputs, "devbench_far", "nodes", paste0(a$id, ".rds"))
    path <- if (file.exists(local)) local else file.path(Sys.getenv("KARST_CLONE", "/share/lab_crd/taoli/Project/karst"),
      "benchmark", "results", "sparse_two_timepoint", "sweeps", "far", "nodes", paste0(a$id, ".rds"))
    return(readRDS(path))
  }
  path <- file.path(dev_results, "phase2", "far_nodes", a$kind, paste0(a$id, ".rds"))
  if (file.exists(path)) return(readRDS(path))
  counts <- a$dataset$counts
  storage.mode(counts) <- "integer"
  nodes <- stt_far_nodes(counts, 1L, 8L, 2000L, a$dataset$seed + 3L)
  dev_save_rds(nodes, path)
  nodes
}
far_truth <- function(a, labels) {
  if (a$kind %in% c("rmf", "nk")) dev_family_true_growth_rate(labels, a$dataset$truth) else
    stt_true_growth_rate(labels, a$dataset$truth)
}

for (i in ids[ids <= nrow(tasks)]) {
  task <- tasks[i, , drop = FALSE]
  if (basename(library_dir) != task$lib) stop("Task ", i, " needs library ", task$lib)
  path <- file.path(dev_results, "phase2", "fits", task$method, task$kind, paste0(task$dataset_id, ".rds"))
  if (file.exists(path)) next
  started <- proc.time()[["elapsed"]]
  result <- tryCatch({
    a <- dev_adapter(task$kind, task$dataset_id)
    extra <- if (!is.na(task$extra) && nzchar(task$extra)) eval(parse(text = task$extra)) else list()
    fit <- suppressWarnings(do.call(karst::fit_sparse_joint, utils::modifyList(a$args, extra)))
    near <- dev_adapter_score(a, stats::predict(fit, a$nodes$karyotype))
    fn <- far_nodes(a)
    sc <- fn[fn$scored, , drop = FALSE]
    p <- stats::predict(fit, sc$karyotype)
    pred <- data.frame(karyotype = p$karyotype, fitness = p$relative_fitness, fitness_sd = p$relative_sd,
                       model_sd = p$relative_sd_model, shell = p$shell, stringsAsFactors = FALSE)
    far <- stt_score_predictions(sc, far_truth(a, sc$karyotype), pred, 5)
    list(status = "ok", objective = fit$diagnostics$objective, history = fit$diagnostics$history,
         shell_coef = utils::tail(fit$trend$coefficients, 1), near_metrics = near$metrics, near_nodes = near$nodes,
         far_metrics = far$metrics,
         far_nodes = cbind(far$nodes[c("karyotype", "distance", "truth_relative", "pred_relative", "pred_sd")],
                           shell = pred$shell[match(far$nodes$karyotype, pred$karyotype)]),
         meta = a$meta)
  }, error = function(e) list(status = "failed", detail = conditionMessage(e)))
  dev_save_rds(c(list(method = task$method, kind = task$kind, dataset_id = task$dataset_id,
                      seconds = proc.time()[["elapsed"]] - started), result), path)
}
