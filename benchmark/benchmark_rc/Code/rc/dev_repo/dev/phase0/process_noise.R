#!/usr/bin/env Rscript
# Phase 0, D6 + D4 (dev/PLAN.md): process noise of the e-set ABM.
#
#   Rscript dev/phase0/process_noise.R tasks   # write the task tables
#   Rscript dev/phase0/process_noise.R TASK_FILE ID   # one task
#
# Task kinds (column `kind`):
#   neutral  constant fitness 0.9, beta 0, 2e6 cells split over 10 karyotypes,
#            bottleneck B, run `days`, replicate `replicate`: frequencies at
#            the end and the passages.
#   replay   one window of an e set (its k = 8, 1000-cell dataset), replayed
#            with the same seed: passages, and a check that every time point
#            equals the dataset's true frequencies.
#   reps     one e1 window from the same start with seed offset
#            replicate * 1e5: populations at time points 4 and 8.
# Output: DEV_RESULTS/phase0/process_noise/<kind>/<task>.rds
#
# benchmark_rc (2026-12-03): copied from karst/dev/phase0 (not in the rc
# freeze's code). Only the "replay" kind is run (tasks/replay.tsv, 264
# windows): noise/n1_measure.R reads the replays (dev/R/eset.R
# dev_eset_passages) and recorded NA bottlenecks without them.

source(file.path(Sys.getenv("DEV_REPO", getwd()), "dev", "R", "common.R"))
out_root <- file.path(dev_results, "phase0", "process_noise")

write_tasks <- function() {
  dir <- file.path(dev_repo, "dev", "phase0", "tasks")
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  neutral <- expand.grid(replicate = 1:40, days = c(60, 360), bottleneck = c(200, 2000, 20000))
  neutral <- data.frame(kind = "neutral", task = sprintf("neutral_b%05d_d%03d_r%02d", neutral$bottleneck,
                                                         neutral$days, neutral$replicate),
                        set = NA, dataset_id = NA, bottleneck = neutral$bottleneck, days = neutral$days,
                        replicate = neutral$replicate, stringsAsFactors = FALSE)
  windows <- do.call(rbind, lapply(c("e1", "e2", "e3", "e4"), function(set) {
    index <- utils::read.csv(file.path(dev_set_inputs(set), "dataset_index.csv"), stringsAsFactors = FALSE)
    # one dataset per window: the 8-sample, 1000-cell one
    keep <- index[index$samples == 8 & index$depth == 1000, , drop = FALSE]
    data.frame(kind = "replay", task = paste0("replay_", set, "_", keep$dataset_id), set = set,
               dataset_id = keep$dataset_id, bottleneck = keep$bottleneck, days = NA, replicate = 0,
               stringsAsFactors = FALSE)
  }))
  e1 <- windows[windows$set == "e1", ]
  reps <- do.call(rbind, lapply(1:30, function(r) {
    data.frame(kind = "reps", task = sprintf("reps_%s_r%02d", e1$dataset_id, r), set = "e1",
               dataset_id = e1$dataset_id, bottleneck = e1$bottleneck, days = NA, replicate = r,
               stringsAsFactors = FALSE)
  }))
  for (part in list(neutral = neutral, replay = windows, reps = reps)) {
    kind <- part$kind[[1L]]
    utils::write.table(part, file.path(dir, paste0(kind, ".tsv")), sep = "\t", quote = FALSE, row.names = FALSE)
    cat(kind, nrow(part), "tasks\n")
  }
}

run_neutral <- function(task) {
  config <- dev_set_config("e1")
  founder <- rep(2L, config$n_chr)
  labels <- vapply(1:10, function(c) { k <- founder; k[c] <- 3L; paste(k, collapse = ".") }, character(1))
  initial <- stats::setNames(rep(config$abm$max_pop / 10, 10), labels)
  run <- dev_run_abm(initial, config$abm, record_days = task$days,
                     seed = 7e8 + task$bottleneck * 10 + task$days * 1000 + task$replicate,
                     beta = 0, culling_survival = task$bottleneck / config$nb, constant_fitness = 0.9)
  final <- run$populations[[1L]]
  frequency <- stats::setNames(numeric(10), labels)
  frequency[names(final)] <- final / sum(final)
  list(task = task, frequency = frequency, passages = run$passages, total = sum(final))
}

load_window <- function(task) {
  config <- dev_set_config(task$set)
  dataset <- readRDS(file.path(config$input_dir, "datasets", paste0(task$dataset_id, ".rds")))
  truth <- readRDS(file.path(dev_truth_dir(task$set), sprintf("%s_P%02d.rds", dataset$landscape_id, 1L)))
  list(config = config, dataset = dataset, truth = truth)
}

run_replay <- function(task) {
  w <- load_window(task)
  r <- dev_replay_window(w$config, w$dataset, w$truth)
  populations <- c(list(r$start), unname(r$populations))
  same <- vapply(seq_along(populations), function(k) {
    p <- populations[[k]] / sum(populations[[k]])
    q <- w$dataset$truth$frequencies[[k]]
    length(p) == length(q) && all(names(q) %in% names(p)) && isTRUE(all.equal(unname(p[names(q)]), unname(q)))
  }, logical(1))
  list(task = task, times = w$dataset$times, t0 = w$dataset$t0, passages = r$passages, identical = same,
       population_sizes = vapply(populations, sum, numeric(1)))
}

run_reps <- function(task) {
  w <- load_window(task)
  r <- dev_replay_window(w$config, w$dataset, w$truth, seed_offset = task$replicate * 1e5, record_index = c(4L, 8L))
  list(task = task, times = w$dataset$times[c(4L, 8L)], populations = r$populations, passages = r$passages,
       start_total = sum(r$start))
}

main <- function() {
  args <- commandArgs(TRUE)
  if (identical(args[[1L]], "tasks")) return(write_tasks())
  # ID may be one row, or a range "a-b" (several tasks in one process).
  ids <- if (grepl("-", args[[2L]], fixed = TRUE)) {
    r <- as.integer(strsplit(args[[2L]], "-", fixed = TRUE)[[1L]]); seq(r[[1L]], r[[2L]])
  } else as.integer(args[[2L]])
  tasks <- utils::read.delim(args[[1L]], stringsAsFactors = FALSE)
  dev_source_validation()
  for (id in ids[ids <= nrow(tasks)]) {
    task <- tasks[id, , drop = FALSE]
    path <- file.path(out_root, task$kind, paste0(task$task, ".rds"))
    if (file.exists(path)) next
    started <- proc.time()[["elapsed"]]
    result <- switch(task$kind, neutral = run_neutral(task), replay = run_replay(task), reps = run_reps(task),
                     stop("Unknown kind ", task$kind))
    result$seconds <- proc.time()[["elapsed"]] - started
    dev_save_rds(result, path)
  }
}

if (sys.nframe() == 0L) main()
