# Scoring of fits on simulated data, round review_2026_12.
#
# The common view (every method on the same karyotypes): the own benchmark's
# frozen stt_score_predictions() (rc freeze, Code/own/benchmark/
# sparse_two_timepoint/score.R) on the dataset's scored nodes (observed, up to
# 2,000 one-step and 2,000 two-step neighbours): error against "no fitness
# differences", rank correlation, direction of one-step moves, coverage, by
# distance. A node a method does not predict counts as "no difference" and in
# prediction_fraction; a failed fit is "no differences" on every node.
#
# Truth: the per-day growth rate the simulator's counts follow.
#   KARST's ABM (binomial divisions):   log(1 + f dt) / dt
#   alfak's ABM (Poisson, extra loss):  log(1 + f dt (1 - beta)) / dt
# Karyotypes with f <= 0 behave differently in the two simulators (KARST's:
# no division, they survive; alfak's: they die). The primary scores leave them
# out of every stratum (`truth = "positive"`) and report how many were left
# out; `truth = "clip"` scores them at rate 0, as the own benchmark did.

rv_stt_env <- function() {
  rc <- Sys.getenv("RC_HOME", file.path(Sys.getenv("ROUND_HOME"), "..", "rc_1.1.4"))
  code <- file.path(rc, "Code", "own", "benchmark", "sparse_two_timepoint")
  env <- new.env()
  sys.source(file.path(code, "landscape.R"), envir = env)
  sys.source(file.path(code, "score.R"), envir = env)
  env
}

rv_truth_rate <- function(fitness, simulator, beta, dt = 0.1, truth = c("positive", "clip")) {
  truth <- match.arg(truth)
  factor <- if (simulator == "abm_alfak") 1 - beta else 1
  rate <- log1p(pmax(fitness, 0) * dt * factor) / dt
  if (truth == "positive") rate[fitness <= 0] <- NA_real_
  rate
}

# Score one fit's predictions.rds (or NULL for a failed fit) on a dataset.
# Returns the metrics by stratum with columns `left_out_nonpositive`.
rv_score_common <- function(dataset, landscape, predictions, stt = rv_stt_env(), truth = "positive") {
  style <- if (dataset$simulator == "abm_alfak") 1L else 0L
  f <- rv_fitness(landscape, dataset$nodes$karyotype, style)
  rate <- rv_truth_rate(f, dataset$simulator, dataset$beta, truth = truth)
  keep <- is.finite(rate)
  nodes <- dataset$nodes[keep, , drop = FALSE]
  if (!nrow(nodes)) {
    return(data.frame(stratum = "no eligible nodes", n_nodes = 0L, left_out_nonpositive = sum(!keep),
                      reference_available = NA))
  }
  pred <- if (is.null(predictions)) data.frame(karyotype = character(0), fitness = numeric(0)) else
    data.frame(karyotype = predictions$karyotype, fitness = predictions$fitness, fitness_sd = predictions$sd)
  res <- stt$stt_score_predictions(nodes, rate[keep], pred)
  m <- res$metrics
  m$left_out_nonpositive <- sum(!keep)
  m$reference_available <- res$reference_available
  m
}
