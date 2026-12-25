#!/usr/bin/env Rscript
# R6 dosage prior (dev/phase3/r6_dosage_spec.md): one fit scored near (0-2) and
# far (3-4), as dev/phase2/far_fit.R.
#   Rscript dev/phase3/r6_dosage_fit.R tasks             write dev/phase3/tasks/r6d.tsv
#   Rscript dev/phase3/r6_dosage_fit.R TASK_FILE ID      (columns: method, lib, kind, dataset_id, prior)
# kind: heldout (GRF core) or score; prior: none or ga.
# Output: DEV_RESULTS/phase3/r6d/fits/<method>/<kind>/<dataset_id>.rds
source(file.path(Sys.getenv("DEV_REPO", getwd()), "dev", "R", "common.R"))
for (f in c("eset.R", "devbench.R", "adapters.R", "families.R", "score_family.R")) source(file.path(dev_repo, "dev", "R", f))

write_tasks <- function() {
  hi <- utils::read.csv(file.path(dev_inputs, "devbench", "dataset_index_heldout.csv"), stringsAsFactors = FALSE)
  held <- hi$dataset_id[hi$scoreboard & hi$role == "core"]
  sc <- utils::read.csv(file.path(dev_results, "phase3", "r6d", "score", "dataset_index.csv"), stringsAsFactors = FALSE)$dataset_id
  ids <- rbind(data.frame(kind = "heldout", dataset_id = held), data.frame(kind = "score", dataset_id = sc))
  rows <- rbind(cbind(data.frame(method = "base", lib = "karst_r6d"), ids, prior = "none"),
                cbind(data.frame(method = "r6d", lib = "karst_r6d"), ids, prior = "ga"))
  dir <- file.path(dev_repo, "dev", "phase3", "tasks")
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  utils::write.table(rows, file.path(dir, "r6d.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
  cat(nrow(rows), "tasks\n")
}

load_case <- function(kind, id) {
  if (kind == "heldout") {
    a <- dev_adapter("heldout", id)
    local <- file.path(dev_inputs, "devbench_far", "nodes", paste0(id, ".rds"))
    fpath <- if (file.exists(local)) local else file.path(Sys.getenv("KARST_CLONE", "/share/lab_crd/taoli/Project/karst"),
      "benchmark", "results", "sparse_two_timepoint", "sweeps", "far", "nodes", paste0(id, ".rds"))
    far <- readRDS(fpath)
    far <- far[far$scored, , drop = FALSE]
    far_truth <- stt_true_growth_rate(far$karyotype, a$dataset$truth)
    return(list(args = a$args, nodes = a$nodes, truth = a$truth, far = far, far_truth = far_truth,
                meta = list(scenario = a$dataset$scenario, wavelength_class = a$dataset$wavelength_class,
                            landscape_id = a$dataset$landscape_id)))
  }
  config <- score_config()
  d <- score_dataset(config, id)
  nodes <- dev_family_nodes(config, d)
  far <- score_far(config, d)
  far <- far[far$scored, , drop = FALSE]
  counts <- d$counts
  storage.mode(counts) <- "integer"
  list(args = list(counts, dt = d$interval, beta = d$beta, birth_rate = 1, min_cn = 1L, max_cn = 8L,
                   initial_state = "balance"),
       nodes = nodes, truth = score_node_truth(config, d, nodes), far = far, far_truth = far$truth,
       meta = list(scenario = d$scenario, wavelength_class = "score", landscape_id = d$landscape_id))
}

score_pred <- function(nodes, truth, p) {
  pred <- data.frame(karyotype = p$karyotype, fitness = p$relative_fitness, fitness_sd = p$relative_sd,
                     model_sd = p$relative_sd_model, shell = p$shell, stringsAsFactors = FALSE)
  stt_score_predictions(nodes, truth, pred, 5)$metrics
}

run <- function(task_file, id_arg) {
  tasks <- utils::read.delim(task_file, stringsAsFactors = FALSE)
  ids <- if (grepl("-", id_arg, fixed = TRUE)) { r <- as.integer(strsplit(id_arg, "-", fixed = TRUE)[[1L]]); seq(r[[1L]], r[[2L]]) } else as.integer(id_arg)
  library_dir <- Sys.getenv("DEV_LIBDIR", "")
  if (!nzchar(library_dir)) library_dir <- file.path(dev_results, "lib", tasks$lib[[ids[[1L]]]])
  .libPaths(c(library_dir, .libPaths()))
  loadNamespace("karst")
  for (i in ids[ids <= nrow(tasks)]) {
    task <- tasks[i, , drop = FALSE]
    path <- file.path(dev_results, "phase3", "r6d", "fits", task$method, task$kind, paste0(task$dataset_id, ".rds"))
    if (file.exists(path)) next
    started <- proc.time()[["elapsed"]]
    result <- tryCatch({
      cs <- load_case(task$kind, task$dataset_id)
      args <- cs$args
      if (identical(task$prior, "ga")) args$dosage_prior <- score_ga_prior()
      fit <- suppressWarnings(do.call(karst::fit_sparse_joint, args))
      near <- score_pred(cs$nodes, cs$truth, stats::predict(fit, cs$nodes$karyotype))
      far <- score_pred(cs$far, cs$far_truth, stats::predict(fit, cs$far$karyotype))
      list(status = "ok", objective = fit$diagnostics$objective, kappa = fit$diagnostics$dosage_kappa,
           near_metrics = near, far_metrics = far, meta = cs$meta, library = library_dir)
    }, error = function(e) list(status = "failed", detail = conditionMessage(e)))
    dev_save_rds(c(list(method = task$method, kind = task$kind, dataset_id = task$dataset_id,
                        seconds = proc.time()[["elapsed"]] - started), result), path)
  }
}

a <- commandArgs(TRUE)
if (identical(a[[1]], "tasks")) write_tasks() else run(a[[1]], a[[2]])
