#!/usr/bin/env Rscript
# Phase B of dev/realdata/PLAN.md: one fit per task.
#   Rscript dev/realdata/B/fit_task.R TASK_FILE TASK_ID
# Task columns: kind (numbat | loo | salehi), cancer, sample, variant.
#   numbat  variant rate1/rate2/rate3 (birth rate 0.02, 0.141, 1 per day),
#           beta_q / beta_4 (beta x1/4, x4), free (initial_state "free"),
#           delivered (diploid left out, as PANcanKFLs delivers it),
#           half1 / half2 (split halves); all but rate1/rate3 at 0.141.
#   loo     cohort fit of the cancer's other patients, scored on `sample`.
#   salehi  variant default (alfak outputs for the horizon test too),
#           beta_q, beta_4, free, half1, half2.
# Output: DEV_RESULTS/realdata/B/<kind>/<cancer>/<sample>__<variant>.rds.
source(file.path(Sys.getenv("DEV_REPO", getwd()), "dev", "R", "common.R"))
source(file.path(dev_repo, "dev", "realdata", "R", "realdata.R"))
args <- commandArgs(TRUE)
task <- dev_task_row(args[[1]], args[[2]])
version <- rd_load_karst()
out <- file.path(rd_results, "B", task$kind, task$cancer, sprintf("%s__%s.rds", task$sample, task$variant))
if (file.exists(out)) quit(save = "no")
cat("karst", version, find.package("karst"), "| task", paste(unlist(task), collapse = " "), "\n")
Sys.setenv(OMP_NUM_THREADS = "1")
timed <- function(expr) {
  started <- proc.time()[["elapsed"]]
  value <- tryCatch(expr, error = function(e) e)
  list(value = value, seconds = proc.time()[["elapsed"]] - started)
}
variant_args <- function(variant, beta) {
  switch(variant,
         beta_q = list(beta = beta / 4), beta_4 = list(beta = beta * 4),
         free = list(initial_state = "free"), list())
}

if (task$kind == "numbat") {
  r <- rd_restore(task$cancer, task$sample)
  if (r$status != "ok") {
    dev_save_rds(list(status = "not restored", restore = r$status), out)
    quit(save = "no")
  }
  counts <- rd_ends(if (task$variant == "delivered") r$delivered else r$restored)
  dt <- diff(range(r$times))
  bounds <- rd_cn_bounds(task$cancer)
  rate <- switch(task$variant, rate1 = rd_rates[1], rate3 = rd_rates[3], rd_rates[rd_central])
  full <- counts
  if (task$variant %in% c("half1", "half2")) {
    counts <- rd_split_half(counts, rd_seed(paste(task$cancer, task$sample)))[[if (task$variant == "half1") 1L else 2L]]
  }
  arguments <- utils::modifyList(list(counts, dt = dt, beta = rd_beta, birth_rate = rate, min_cn = bounds[["min_cn"]],
                                      max_cn = bounds[["max_cn"]]), variant_args(task$variant, rd_beta))
  fit <- timed(do.call(karst::fit_sparse_joint, arguments))
  record <- rd_fit_record(fit$value, fit$seconds,
                          list(birth_rate = rate, dt = dt, cells = colSums(counts), karyotypes = nrow(counts),
                               version = version))
  # predictions on every observed karyotype (domain or not) of the full data
  # (a half is scored on the full data's karyotypes too), for the comparisons
  if (identical(record$status, "ok")) {
    record$observed <- stats::predict(fit$value, rownames(full))[c("karyotype", "relative_fitness", "relative_sd")]
    record$observed$count_t0 <- full[, 1]; record$observed$count_t1 <- full[, 2]
  }
  dev_save_rds(record, out)
}

if (task$kind == "loo") {
  inputs <- rd_numbat_inputs()
  inputs <- inputs[inputs$cancer == task$cancer, ]
  patient <- function(s) sub("_omentum_[0-9]+$", "", s)
  others <- inputs$sample[patient(inputs$sample) != patient(task$sample)]
  restored <- lapply(stats::setNames(others, others), function(s) rd_restore(task$cancer, s))
  restored <- restored[vapply(restored, function(r) r$status == "ok", logical(1))]
  samples <- lapply(restored, function(r) rd_ends(r$restored))
  dts <- vapply(restored, function(r) diff(range(r$times)), numeric(1))
  bounds <- rd_cn_bounds(task$cancer)
  left_out <- character()
  repeat {
    fit <- timed(karst::fit_sparse_joint_cohort(samples, dt = dts, beta = rd_beta, birth_rate = rd_rates[rd_central],
                                                sharing = "partial", min_cn = bounds[["min_cn"]],
                                                max_cn = bounds[["max_cn"]]))
    # a dataset with a time point outside its own domain is left out of the cohort
    if (inherits(fit$value, "karst_domain_coverage_error") && !is.null(fit$value$coverage$sample)) {
      bad <- unique(fit$value$coverage$sample[fit$value$coverage$cells_in_domain <= 0])
      bad <- intersect(bad, names(samples))
      if (length(bad) && length(samples) - length(bad) >= 2L) {
        left_out <- c(left_out, bad)
        samples <- samples[setdiff(names(samples), bad)]
        dts <- dts[names(samples)]
        next
      }
    }
    break
  }
  held <- rd_restore(task$cancer, task$sample)
  record <- list(status = if (inherits(fit$value, "error")) "failed" else "ok", seconds = fit$seconds,
                 cohort = names(samples), left_out = left_out, version = version)
  if (inherits(fit$value, "error")) {
    record$condition_class <- class(fit$value)[[1L]]
    record$message <- conditionMessage(fit$value)
  } else if (held$status == "ok") {
    counts <- rd_ends(held$restored)
    keep <- rowSums(counts) >= 3
    n <- colSums(counts)
    shared <- stats::predict(fit$value, rownames(counts)[keep])
    record$scores <- data.frame(karyotype = rownames(counts)[keep], count_t0 = counts[keep, 1], count_t1 = counts[keep, 2],
                                log_ratio = log((counts[keep, 2] + 0.5) / n[2]) - log((counts[keep, 1] + 0.5) / n[1]),
                                cohort_fitness = shared$relative_fitness, cohort_sd = shared$relative_sd,
                                source = shared$source, stringsAsFactors = FALSE)
    d <- fit$value$diagnostics
    record$diagnostics <- d[intersect(c("n_samples", "n_nodes", "shared_nodes", "n_states", "convergence",
                                        "trend", "trend_posterior_objective"), names(d))]
    record$scales <- fit$value$trend$scales
  } else {
    record$status <- "held-out not restored"
  }
  dev_save_rds(record, out)
}

if (task$kind == "salehi") {
  setwd(file.path(dev_repo, "benchmark", "paper"))
  Sys.setenv(BENCH_RESULTS = file.path(rd_results, "salehi"))
  for (f in list.files("R", full.names = TRUE)) source(f)
  paths <- bench_paths()
  settings <- bench_settings$salehi
  yi <- salehi_input(task$sample, ends = TRUE, paths)
  x <- as.matrix(yi$x)
  storage.mode(x) <- "double"
  times <- input_times(yi)
  full <- x[rowSums(x) > 0, , drop = FALSE]
  if (task$variant %in% c("half1", "half2")) {
    xi <- x; storage.mode(xi) <- "integer"
    x <- rd_split_half(xi[rowSums(xi) > 0, , drop = FALSE], rd_seed(task$sample))[[if (task$variant == "half1") 1L else 2L]]
    storage.mode(x) <- "double"
  }
  arguments <- utils::modifyList(c(list(x, dt = diff(times), beta = settings$pm), settings$karst_args),
                                 variant_args(task$variant, settings$pm))
  fit <- timed(do.call(karst::fit_sparse_joint, arguments))
  record <- rd_fit_record(fit$value, fit$seconds, list(dt = diff(times), cells = colSums(x), karyotypes = sum(rowSums(x) > 0),
                                                       version = version))
  if (identical(record$status, "ok")) {
    record$observed <- stats::predict(fit$value, rownames(full))[c("karyotype", "relative_fitness", "relative_sd")]
    record$observed$count_t0 <- full[, 1]; record$observed$count_t1 <- full[, 2]
  }
  # The default fit also writes alfak's files for the horizon test, as the
  # paper benchmark's fit_karst() does (same arguments, minobs 5, 10, 20).
  if (task$variant == "default") {
    outdir <- file.path(paths$results, "fits", "salehi", task$sample, "ends", "karst")
    for (m in bench_settings$minobs) {
      dir <- file.path(outdir, paste0("minobs_", m))
      if (inherits(fit$value, "error")) {
        write_run(dir, "failed", fit$seconds, conditionMessage(fit$value),
                  list(condition_class = class(fit$value)[[1L]], package = find.package("karst")))
        next
      }
      started <- proc.time()[["elapsed"]]
      result <- tryCatch({
        alfak_out <- karst::as_alfak(fit$value, minobs = m, nboot = bench_settings$nboot, n0 = settings$n0, nb = settings$nb,
                                     correct_efflux = bench_settings$correct_efflux, first_time = times[1])
        karst::write_alfak_outputs(alfak_out, dir)
        NULL
      }, error = function(e) conditionMessage(e))
      write_run(dir, if (is.null(result)) "ok" else "failed", proc.time()[["elapsed"]] - started,
                if (is.null(result)) NA_character_ else result,
                list(fit_seconds = fit$seconds, freq_origin = "time0", package = find.package("karst")))
    }
  }
  dev_save_rds(record, out)
}
