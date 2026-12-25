#!/usr/bin/env Rscript
# R5 copy of dev/phase1/devbench_replay.R that also keeps each passage's time
# (days after the first time point; a bottleneck at the restart itself at
# 1e-6). Output: DEV_RESULTS/phase3/r5_devbench_passages.rds.
# Passage records of the development benchmark datasets (scoreboard, dev and
# heldout splits), for R1 on the GRF landscapes (dev/PLAN.md, criterion 5 and
# R2). Each dataset's later population comes either from the truth trajectory
# (replayed from day 0 with its seed) or from a restart at t0
# (stt_restart_snapshot: optional survivors, then the ABM with seed + 1).
# Both are replayed with the dev ABM and checked against the dataset's true
# frequencies. Output: DEV_RESULTS/phase1/devbench_passages.rds, one row per
# dataset: id, survivors (list), check.
#   Rscript dev/phase1/devbench_replay.R
source(file.path(Sys.getenv("DEV_REPO", getwd()), "dev", "R", "common.R"))
for (part in c("landscape.R", "config.R", "generate.R", "score.R")) {
  source(file.path(dev_repo, "benchmark", "sparse_two_timepoint", part))
}
input <- file.path(dev_inputs, "devbench")
config <- stt_config(file.path(dev_results, "abm_cache", "devbench"))
same_population <- function(p, q) {
  p <- p / sum(p)
  length(p) == length(q) && all(names(q) %in% names(p)) && isTRUE(all.equal(unname(p[names(q)]), unname(q)))
}

index <- do.call(rbind, lapply(c("dev", "heldout"), function(s) {
  x <- utils::read.csv(file.path(input, sprintf("dataset_index_%s.csv", s)), stringsAsFactors = FALSE)
  x[x$scoreboard, ]
}))
trajectories <- list()
trajectory <- function(landscape_id, patient) {
  key <- sprintf("%s_P%02d", landscape_id, patient)
  if (!is.null(trajectories[[key]])) return(trajectories[[key]])
  truth <- readRDS(file.path(input, "truth", paste0(key, ".rds")))
  landscape <- config$landscapes[config$landscapes$landscape_id == landscape_id, ]
  founder <- rep(config$founder_cn, config$n_chr)
  initial <- stats::setNames(config$abm$pop_size, paste(founder, collapse = "."))
  run <- dev_run_abm(initial, config$abm, record_days = seq(0, config$abm$end_day, by = config$abm$record_days),
                     seed = landscape$landscape_seed * 100 + patient, beta = config$beta,
                     culling_survival = config$abm$culling_survival, centroids = truth$centroids,
                     wavelength = truth$wavelength)
  ok <- all(vapply(names(truth$snapshots), function(day) same_population(run$populations[[day]],
                                                                          truth$snapshots[[day]] / sum(truth$snapshots[[day]])),
                   logical(1)))
  trajectories[[key]] <<- list(truth = truth, run = run, ok = ok)
  trajectories[[key]]
}

rows <- lapply(seq_len(nrow(index)), function(i) {
  d <- readRDS(file.path(input, "datasets", paste0(index$dataset_id[[i]], ".rds")))
  tr <- trajectory(d$landscape_id, d$patient)
  shifted <- isTRUE(d$shift > 0)
  recorded <- as.character(d$t0 + d$interval) %in% names(tr$truth$snapshots)
  if (isTRUE(d$bottleneck > 0) || shifted || !recorded) {
    # stt_restart_snapshot(truth, config, t0, interval, seed + 1, n_survivors, centroids)
    seed <- d$seed + 1L
    start <- stt_snapshot(tr$truth, d$t0)
    survivors0 <- numeric()
    if (isTRUE(d$bottleneck > 0)) {
      set.seed(seed)
      s <- stats::rmultinom(1L, d$bottleneck, start / sum(start))[, 1L]
      names(s) <- names(start)
      start <- s[s > 0]
      survivors0 <- sum(start)
    }
    run <- dev_run_abm(start, config$abm, record_days = d$interval, seed = seed, beta = tr$truth$beta,
                       culling_survival = config$abm$culling_survival, centroids = d$truth$centroids,
                       wavelength = tr$truth$wavelength)
    check <- same_population(run$populations[[1L]], d$truth$frequency_t1)
    survivors <- c(survivors0, run$passages$after[run$passages$day > 0])
    times <- c(if (length(survivors0)) 1e-6 else numeric(0), run$passages$day[run$passages$day > 0])
    source_kind <- "restart"
  } else {
    p <- tr$run$passages
    use <- p$day > d$t0 & p$day <= d$t0 + d$interval + 1e-9
    survivors <- p$after[use]
    times <- p$day[use] - d$t0
    check <- tr$ok && same_population(tr$run$populations[[as.character(d$t0 + d$interval)]], d$truth$frequency_t1)
    source_kind <- "trajectory"
  }
  data.frame(dataset_id = d$dataset_id, split = index$split[[i]], scenario = d$scenario, kind = source_kind,
             n_passages = length(survivors), min_survivors = if (length(survivors)) min(survivors) else NA,
             check = check, survivors = I(list(survivors)), times = I(list(times)), stringsAsFactors = FALSE)
})
out <- do.call(rbind, rows)
cat("datasets:", nrow(out), " checks passed:", sum(out$check), "\n")
print(stats::aggregate(cbind(n_passages, min_survivors) ~ scenario + kind, out, stats::median))
dev_save_rds(out, file.path(dev_results, "phase3", "r5_devbench_passages.rds"))
