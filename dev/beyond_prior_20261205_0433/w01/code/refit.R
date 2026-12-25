# W0.1 refits: one R process works through a list of (dataset, variant) jobs.
# Usage: Rscript refit.R <jobfile.tsv>
# jobfile columns: dataset_id, variant. Output: w01/refits/<dataset_id>__<variant>.rds
# (skipped when present). Written by W0.1 (claude-opus-5-5), independently of pilot/code.

args <- commandArgs(trailingOnly = TRUE)
STUDY <- "/Users/4482173/Documents/GitHub/karst/dev/beyond_prior_20261205_0433"
DRV <- "/Users/4482173/Documents/GitHub/karst/dev/driver_landscape_20261204_1610"
.libPaths(c(file.path(DRV, "lib_known"), .libPaths()))
suppressPackageStartupMessages(library(karst))
stopifnot("driver_chromosomes" %in% names(formals(karst::fit_sparse_joint)))

ns <- asNamespace("karst")
original_prior <- get("sparse_joint_initial_prior_matrix", envir = ns)
# "No later-frequency centring": a state not seen at the first time point gets
# the never-seen prior whatever its later counts; a state seen first keeps the
# count-centred, essentially free prior (sd 10).
no_centring_prior <- function(y, initial_frequency, depth = colSums(y)) {
  y0 <- y[, 1L]
  seen_first <- y0 > 0
  never <- rep(log(depth[[1L]]) + initial_frequency[[1L]], length(y0))
  list(mean = ifelse(seen_first, log(pmax(y0, 1)), never),
       sd = ifelse(seen_first, 10, initial_frequency[[2L]]))
}
set_prior <- function(f) {
  unlockBinding("sparse_joint_initial_prior_matrix", ns)
  assign("sparse_joint_initial_prior_matrix", f, envir = ns)
  lockBinding("sparse_joint_initial_prior_matrix", ns)
}

# variant -> (driver known?, extra arguments, no centring?)
variant_spec <- function(v, dt) {
  known <- startsWith(v, "known")
  nc <- grepl("_nc", v)
  a <- list(initial_state = "balance")
  if (grepl("_hint", v)) a$history <- dt
  if (grepl("_free", v)) a$initial_state <- "free"
  if (grepl("_bsd3", v)) a$balance_sd <- 3
  if (grepl("_l7", v)) a$initial_frequency <- c(mean = log(1e-7), sd = 3)
  list(known = known, nc = nc, args = a)
}

jobs <- read.delim(args[[1]], stringsAsFactors = FALSE)
for (j in seq_len(nrow(jobs))) {
  id <- jobs$dataset_id[j]; v <- jobs$variant[j]
  out <- file.path(STUDY, "w01", "refits", paste0(id, "__", v, ".rds"))
  if (file.exists(out)) next
  ds <- readRDS(file.path(DRV, "results", "step1", "datasets", paste0(id, ".rds")))
  sp <- variant_spec(v, ds$interval)
  counts <- ds$counts; storage.mode(counts) <- "integer"
  call_args <- c(list(counts, dt = ds$interval, beta = ds$beta, birth_rate = 1, min_cn = 1L, max_cn = 8L), sp$args)
  if (sp$known) call_args$driver_chromosomes <- sort(as.integer(ds$driver$chr))
  set_prior(if (sp$nc) no_centring_prior else original_prior)
  set.seed(1)
  t0 <- proc.time()[["elapsed"]]
  fit <- tryCatch(do.call(karst::fit_sparse_joint, call_args), error = function(e) e)
  set_prior(original_prior)
  secs <- proc.time()[["elapsed"]] - t0
  if (inherits(fit, "error")) {
    res <- list(dataset_id = id, variant = v, status = "failed", message = conditionMessage(fit), seconds = secs)
  } else {
    pred <- stats::predict(fit, ds$nodes$karyotype)
    res <- list(dataset_id = id, variant = v, status = "ok", seconds = secs,
                summary = fit$summary, prediction = pred[c("karyotype", "relative_fitness", "relative_sd", "shell")],
                history = fit$diagnostics$history, history_profile = fit$diagnostics$history_profile,
                convergence = fit$diagnostics$convergence, fitted_birth_rate = fit$diagnostics$fitted_birth_rate,
                dropped = fit$dropped, scales = fit$trend$scales, args = sp)
  }
  saveRDS(res, out)
  cat(format(Sys.time()), id, v, res$status, round(secs, 1), if (!is.null(res$history)) res$history, "\n")
}
