# One task (PLAN.md): refit row FX_ROW (or SLURM_ARRAY_TASK_ID) of FX_MANIFEST
# with the patched build, as the round fitted it.
#   kind "own":   the own round's karst_sparse_joint(_balance) fit
#                 (Code/rc/own/benchmark/sparse_two_timepoint config.R, methods.R);
#   kind "paper": the paper round's KARST fit (Code/rc/paper scripts/run_task.R,
#                 R/fit.R fit_karst(): same input, arguments and seed).
# Every fit runs with karst.nlminb_failure = "restart" (A). If any scale
# optimisation of the fit (one per history candidate) stopped with an error,
# it also runs with "search" (B) and "fallback" (O). Checks:
#   - no error anywhere: A must reproduce the round's result;
#   - an error: O must reproduce the round's result.
# Writes FX_OUT/<id>.rds; the A and B fits of a failed fit go to FX_OUT/fits/.
lib <- Sys.getenv("FX_LIB")
.libPaths(c(lib, .libPaths()))
suppressPackageStartupMessages(library(karst))
ns <- asNamespace("karst")
stopifnot(exists("sparse_joint_nlminb_failure_modes", envir = ns),
          normalizePath(find.package("karst")) == normalizePath(file.path(lib, "karst")))
brc <- Sys.getenv("BRC")
manifest <- utils::read.delim(Sys.getenv("FX_MANIFEST"), stringsAsFactors = FALSE)
env_or <- function(name, default) { v <- Sys.getenv(name); if (nzchar(v)) v else default }
row <- manifest[as.integer(env_or("FX_ROW", Sys.getenv("SLURM_ARRAY_TASK_ID"))), ]
out_dir <- env_or("FX_OUT", "results")
out <- file.path(out_dir, paste0(row$id, ".rds"))
if (file.exists(out)) { cat("exists:", out, "\n"); quit(save = "no") }
dir.create(file.path(out_dir, "fits"), recursive = TRUE, showWarnings = FALSE)
started <- Sys.time()
tol_abs <- 1e-10
tol_rel <- 1e-8

# Every scale optimisation's record, in call order (bookkeeping only).
calls_env <- new.env()
calls_env$calls <- list()
suppressMessages(trace("sparse_joint_optimise_scales", where = ns, print = FALSE,
                       exit = quote(calls_env$calls[[length(calls_env$calls) + 1L]] <- returnValue()$check)))
slim <- function(check) check[setdiff(names(check), c("flat_direction", "flat_composition"))]

compare <- function(a, b) {
  if (length(a) != length(b)) return(c(abs = Inf, rel = Inf))
  d <- abs(a - b)
  d[is.na(a) & is.na(b)] <- 0
  c(abs = max(d), rel = max(d / pmax(abs(b), 1e-300), na.rm = TRUE))
}
same <- function(check) all(is.finite(check[, "abs"])) && all(check[, "abs"] <= tol_abs | check[, "rel"] <= tol_rel)

## The fit, its reference and its scored karyotypes ---------------------------
if (row$kind == "own") {
  dataset <- readRDS(file.path(brc, "Data/rc/own_benchmark/datasets", paste0(row$dataset_id, ".rds")))
  nodes <- readRDS(file.path(brc, "Data/rc/own_benchmark/nodes", paste0(row$dataset_id, ".rds")))
  key <- paste0(row$dataset_id, "__", row$method)
  record <- readRDS(file.path(brc, "Results/rc/part2_own/round_6ae2a24/fits", paste0(key, ".rds")))
  far_path <- file.path(brc, "Results/rc/part2_own/round_6ae2a24/sweeps/far/fits", paste0(key, ".rds"))
  far <- if (file.exists(far_path)) readRDS(far_path) else NULL
  counts <- dataset$counts
  storage.mode(counts) <- "integer"
  state <- c(karst_sparse_joint = "free", karst_sparse_joint_balance = "balance")[[row$method]]
  do_fit <- function() karst::fit_sparse_joint(counts, dt = dataset$interval, beta = dataset$beta, birth_rate = 1,
                                               min_cn = 1L, max_cn = 8L, initial_state = state)
  sets <- list(near = list(karyotypes = record$prediction$karyotype, reference = record$prediction))
  if (!is.null(far) && identical(far$status, "ok") && !is.null(far$prediction)) {
    sets$far <- list(karyotypes = far$prediction$karyotype, reference = far$prediction)
  }
} else {
  paper_dir <- file.path(brc, "Code/rc/paper")
  # As the pipeline's R profile (Code/common/rprofile.R) sets things up: the
  # reproducibility helpers attached, the benchmark's folder as RC_HOME.
  Sys.setenv(RC_HOME = brc, BENCH_HOME = brc)
  repro <- new.env()
  sys.source(file.path(brc, "Code/common/repro.R"), envir = repro)
  attach(repro, name = "rc_repro", warn.conflicts = FALSE)
  owd <- setwd(paper_dir)
  for (f in list.files("R", full.names = TRUE)) source(f)
  paths <- bench_paths()
  setwd(owd)
  task <- row
  fit_key <- paste("paper_fit", task$source, task$dataset, task$design, task$method, "-",
                   format(task$pm, digits = 15), format(task$n0, digits = 15), format(task$nb, digits = 15), sep = "|")
  rc_task_init(fit_key)
  if (task$source %in% c("abm", "misseg")) {
    raw <- if (task$source == "abm") paths$abm_raw else paths$misseg_raw
    sim <- read_abm_sim(task$dataset, raw)
    yi <- abm_input(sim, abm_designs[abm_designs$design == task$design, ])
  } else {
    yi <- salehi_input(task$dataset, ends = task$design == "ends", paths)
  }
  extra <- if (task$source == "salehi") bench_settings$salehi$karst_args else list()
  if (task$method %in% names(karst_series_methods)) extra$series <- karst_series_methods[[task$method]]
  x <- as.matrix(yi$x)
  storage.mode(x) <- "double"
  times <- input_times(yi)
  do_fit <- function() {
    rc_set_seed("fit_sparse_joint")
    do.call(karst::fit_sparse_joint, c(list(x, dt = diff(times), beta = task$pm), extra))
  }
  stored <- readRDS(file.path(row$path, "karst_fit.Rds"))
  stored_pred <- stats::predict(stored, stored$summary$karyotype)
  sets <- list(near = list(karyotypes = stored$summary$karyotype,
                           reference = data.frame(karyotype = stored_pred$karyotype,
                                                  fitness = stored_pred$relative_fitness,
                                                  fitness_sd = stored_pred$relative_sd,
                                                  model_sd = stored_pred$relative_sd_model)))
}

run <- function(mode) {
  calls_env$calls <- list()
  old <- options(karst.nlminb_failure = mode)
  on.exit(options(old))
  t0 <- Sys.time()
  fit <- tryCatch(suppressWarnings(do_fit()), error = function(e) e)
  seconds <- as.numeric(difftime(Sys.time(), t0, units = "secs"))
  calls <- lapply(calls_env$calls, slim)
  if (inherits(fit, "error")) return(list(mode = mode, error = conditionMessage(fit), calls = calls, seconds = seconds))
  d <- fit$diagnostics
  predictions <- lapply(sets, function(s) {
    p <- stats::predict(fit, s$karyotypes)
    data.frame(karyotype = p$karyotype, fitness = p$relative_fitness, fitness_sd = p$relative_sd,
               model_sd = p$relative_sd_model, stringsAsFactors = FALSE)
  })
  checks <- lapply(names(sets), function(n) {
    p <- predictions[[n]]
    r <- sets[[n]]$reference
    at <- match(r$karyotype, p$karyotype)
    if (anyNA(at)) return(rbind(fitness = c(abs = Inf, rel = Inf)))
    # the far sweep's records keep fitness and fitness_sd only
    columns <- intersect(c("fitness", "fitness_sd", "model_sd"), names(r))
    do.call(rbind, stats::setNames(lapply(columns, function(cl) compare(p[[cl]][at], r[[cl]])), columns))
  })
  names(checks) <- names(sets)
  list(mode = mode, fit = fit, seconds = seconds, calls = calls, predictions = predictions, checks = checks,
       same = all(vapply(checks, same, logical(1))),
       diagnostics = list(convergence = d$convergence, message = d$message, objective = d$objective,
                          posterior_objective = d$posterior_objective, history = d$history,
                          history_profile = d$history_profile, optimisation = slim(d$optimisation),
                          n_states = d$n_states, n_major = d$n_major))
}
any_failed <- function(r) any(vapply(r$calls, function(ch) !is.null(ch$nlminb_error), logical(1)))
keep <- function(r) r[setdiff(names(r), "fit")]

result <- tryCatch({
  A <- run("restart")
  if (!is.null(A$error)) stop("fit A: ", A$error)
  failed <- any_failed(A)
  res <- list(id = row$id, kind = row$kind, failed = failed, A = keep(A))
  if (!failed) {
    res$check <- if (A$same) "unchanged, reproduces the round" else "CHANGED WITHOUT AN NLMINB ERROR"
  } else {
    B <- run("search")
    O <- run("fallback")
    res$B <- keep(B)
    res$O <- keep(O)
    res$check <- if (isTRUE(O$same)) "failed; fallback reproduces the round" else "FAILED; FALLBACK DOES NOT REPRODUCE"
    saveRDS(A$fit, file.path(out_dir, "fits", paste0(row$id, "__A.Rds")))
    if (is.null(B$error)) saveRDS(B$fit, file.path(out_dir, "fits", paste0(row$id, "__B.Rds")))
  }
  res
}, error = function(e) list(id = row$id, kind = row$kind, error = conditionMessage(e)))
result$row <- row
result$seconds_total <- as.numeric(difftime(Sys.time(), started, units = "secs"))
result$karst <- list(version = as.character(utils::packageVersion("karst")), path = find.package("karst"))
result$node <- Sys.info()[["nodename"]]
result$written <- format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z")
saveRDS(result, paste0(out, ".tmp"))
invisible(file.rename(paste0(out, ".tmp"), out))
cat(row$id, if (is.null(result$error)) result$check else paste("ERROR", result$error),
    sprintf("%.0f s\n", result$seconds_total))
