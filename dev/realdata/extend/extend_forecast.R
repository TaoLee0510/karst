#!/usr/bin/env Rscript
# X3/X4 of dev/realdata/extend/PLAN.md: one forecast of one Salehi trajectory,
# scored on its extended list E.
# The ABM is alfakR's (run_karyotype_abm), called as predict_evo() calls it
# (same initial allocation, step grid, record interval and seeds 1-5) but read
# sparsely, since predict_evo() builds a data frame with one column per list
# member. Mode "check" runs both on the original list and compares them.
#   Rscript dev/realdata/extend/extend_forecast.R TASK_FILE ID
# Task columns: id, method (alfak | karst | neutral_alfak | neutral_karst | check_alfak),
#   list (orig | ext), F (forecast rate, multiple of 5e-5).
# Output: DEV_RESULTS/realdata/extend/forecasts/<method>_<list>_F<F>/<id>.rds
source(file.path(Sys.getenv("DEV_REPO", getwd()), "dev", "R", "common.R"))
source(file.path(dev_repo, "dev", "realdata", "R", "realdata.R"))
rd_load_karst()
args <- commandArgs(TRUE)
task <- dev_task_row(args[[1]], args[[2]])
tag <- paste0(task$method, "_", task$list, "_F", task$F)
out_file <- file.path(dev_results, "realdata", "extend", "forecasts", tag, paste0(task$id, ".rds"))
if (file.exists(out_file)) quit(save = "no")
setwd(file.path(dev_repo, "benchmark", "paper"))
Sys.setenv(BENCH_RESULTS = file.path(dev_results, "realdata", "extend", "bench_unused"))
for (f in list.files("R", full.names = TRUE)) source(f)
paths <- bench_paths()
settings <- bench_settings$forecast_salehi
nb <- 1e7; max_depth <- 4L; eps <- 1e-2
pm <- 5e-5 * task$F
done <- function(status, ...) {
  dev_save_rds(c(list(task = task, status = status), list(...)), out_file)
  cat(task$id, tag, status, "\n")
  quit(save = "no")
}

## ---- list and fitness ----
lst <- readRDS(file.path(dev_results, "realdata", "extend", "lists", "two_step", paste0(task$id, ".rds")))
E <- lst$E
fit_method <- sub("^(neutral_|check_)", "", task$method)
fz <- file.path(dev_results, "realdata", "extend", "fitness", fit_method, paste0(task$id, ".rds"))
if (!file.exists(fz)) done("no fitness")
fz <- readRDS(fz)
if (!identical(fz$status, "ok")) done(paste("fitness", fz$status))
if (task$list == "orig") { k <- fz$orig_k; fit_k <- fz$orig_mean } else { k <- E; fit_k <- fz$E_mean }

## ---- as forecast_score.R: descendants, counts, parent frequencies ----
meta <- utils::read.csv(paths$salehi_meta, stringsAsFactors = FALSE)
lineages <- readRDS(paths$salehi_lineages)
inputs <- list.files(paths$salehi_inputs)
li <- lineages[[task$id]]
parent <- utils::tail(li$ids, 1)
tp <- function(uid) as.numeric(sub("X", "", meta$timepoint[match(uid, meta$uid)]))
days_per_p <- ifelse(meta$PDX_id[match(parent, meta$uid)] %in% c("SA906", "SA039"), 5, 15)
desc <- list(); frontier <- parent
for (depth in seq_len(max_depth)) {
  frontier <- meta$uid[!is.na(meta$parent) & meta$parent %in% frontier]
  if (!length(frontier)) break
  desc[[depth]] <- data.frame(uid = frontier, depth = depth, stringsAsFactors = FALSE)
}
if (!length(desc)) done("no descendants")
desc <- do.call(rbind, desc)
desc$days <- (tp(desc$uid) - tp(parent)) * days_per_p
desc <- desc[desc$days <= 60, ]
if (!nrow(desc)) done("no descendant within 60 days")
canon <- function(v) karst:::format_karyotypes(karst:::parse_karyotypes(v))
counts_of <- function(uid) {
  stem <- paste(meta$datasetname[match(uid, meta$uid)], meta$timepoint[match(uid, meta$uid)], sep = "_")
  hit <- inputs[startsWith(inputs, paste0(stem, "_l_"))]
  if (!length(hit)) return(NULL)
  x <- readRDS(file.path(paths$salehi_inputs, hit[[1]]))$x
  v <- stats::setNames(x[, ncol(x)], canon(rownames(x)))
  v <- v[v > 0]
  tapply(v, names(v), sum)
}
yi <- salehi_input(task$id, ends = TRUE, paths)
xin <- yi$x; rownames(xin) <- canon(rownames(xin))
x0 <- stats::setNames(numeric(length(k)), k)
last <- xin[rownames(xin) %in% k, ncol(xin)]
x0[names(last)] <- last
if (sum(x0) <= 0) done("parent outside list")
x0 <- x0 / sum(x0)
if (grepl("^neutral_", task$method)) {
  # one constant: the parent-weighted mean of the method's own fitness on its original list
  po <- stats::setNames(numeric(length(fz$orig_k)), fz$orig_k)
  lo <- xin[rownames(xin) %in% fz$orig_k, ncol(xin)]; po[names(lo)] <- lo
  fit_k <- rep(sum(po * fz$orig_mean) / sum(po), length(k))
}

## ---- ABM, as predict_evo(prediction_type = "ABM") ----
horizon <- max(desc$days)
times <- seq(0, horizon, by = 1)
steps <- alfakR:::abm_times_to_steps(times, settings$abm_delta_t)
n_steps <- max(steps)
record <- alfakR:::resolve_abm_record_interval(steps, n_steps, settings$abm_record_interval)
run_direct <- function(rep) {
  init <- alfakR:::prepare_abm_initial_population(x0, settings$abm_pop_size)
  res <- alfakR:::run_karyotype_abm(initial_population_r = init, fitness_map_r = stats::setNames(as.list(fit_k), k),
                                    p_missegregation = pm, dt = settings$abm_delta_t, n_steps = as.integer(n_steps),
                                    max_population_size = nb, culling_survival_fraction = settings$abm_culling_survival,
                                    record_interval = record, seed = as.integer(rep),
                                    grf_centroids = matrix(numeric(0), nrow = 0, ncol = 0), grf_lambda = NA_real_)
  lapply(seq_along(desc$days), function(i) {
    j <- which.min(abs(times - desc$days[i]))
    v <- res[[as.character(steps[j])]]
    if (!length(v) || sum(v) <= 0) return(stats::setNames(numeric(0), character(0)))
    v <- as.numeric(v) / sum(v); names(v) <- names(res[[as.character(steps[j])]]); v
  })
}
started <- proc.time()[["elapsed"]]
reps <- lapply(seq_len(settings$reps), run_direct)
seconds <- proc.time()[["elapsed"]] - started

if (task$method == "check_alfak") {
  # predict_evo() on the same list and seeds: frequencies must agree exactly
  lscape <- data.frame(k = k, mean = fit_k, stringsAsFactors = FALSE)
  worst <- 0
  for (rep in seq_len(settings$reps)) {
    y <- alfakR::predict_evo(lscape = lscape, p = pm, times = times, x0 = x0, prediction_type = "ABM",
                             abm_pop_size = settings$abm_pop_size, abm_delta_t = settings$abm_delta_t, abm_max_pop = nb,
                             abm_record_interval = settings$abm_record_interval,
                             abm_culling_survival = settings$abm_culling_survival, abm_seed = rep)
    for (i in seq_along(desc$days)) {
      j <- which.min(abs(y$time - desc$days[i]))
      a <- unlist(y[j, -1]); a <- a[a > 0]
      b <- reps[[rep]][[i]]
      ks <- union(names(a), names(b))
      av <- stats::setNames(numeric(length(ks)), ks); av[names(a)] <- a
      bv <- stats::setNames(numeric(length(ks)), ks); bv[names(b)] <- b
      worst <- max(worst, max(abs(av - bv)))
    }
  }
  done("checked", max_abs_diff = worst, seconds = seconds)
}

## ---- score on E ----
nE <- length(E)
rows <- list()
for (i in seq_len(nrow(desc))) {
  y <- counts_of(desc$uid[i])
  if (is.null(y)) next
  # mean over the replicates, then normalised (as forecast_score.R)
  all_k <- unique(unlist(lapply(reps, function(r) names(r[[i]]))))
  f <- stats::setNames(numeric(length(all_k)), all_k)
  for (rep in seq_len(settings$reps)) { v <- reps[[rep]][[i]]; j <- match(names(v), all_k); f[j] <- f[j] + v }
  f <- f / sum(f)
  inE <- names(y) %in% E
  inO <- names(y) %in% fz$orig_k
  yE <- y[inE]
  q <- f[names(yE)]; q[is.na(q)] <- 0
  contrib <- yE * log((1 - eps) * q + eps / nE)
  orig_part <- names(yE) %in% fz$orig_k
  # restricted to the original list (support = original list, forecast renormalised there)
  yO <- y[inO]
  fo <- f[names(f) %in% fz$orig_k]
  qo <- fo[names(yO)]; qo[is.na(qo)] <- 0
  qo <- if (sum(fo) > 0) qo / sum(fo) else qo
  rows[[length(rows) + 1L]] <- data.frame(
    id = task$id, uid = desc$uid[i], depth = desc$depth[i], days = desc$days[i], cells = sum(y),
    cov_orig = sum(y[inO]) / sum(y), cov_E = sum(yE) / sum(y),
    ll_E = sum(contrib) / sum(yE),
    ll_E_orig_part = sum(contrib[orig_part]) / sum(yE), ll_E_new_part = sum(contrib[!orig_part]) / sum(yE),
    ll_orig = if (sum(yO) > 0) sum(yO * log((1 - eps) * qo + eps / length(fz$orig_k))) / sum(yO) else NA_real_,
    mass_new = sum(f[!(names(f) %in% fz$orig_k)]), stringsAsFactors = FALSE)
}
if (!length(rows)) done("no scored passage")
done("ok", rows = do.call(rbind, rows), seconds = seconds, n_list = length(k))
