#!/usr/bin/env Rscript
# R10, piecewise part, criterion P1 (dev/phase3/r10_spec.md): Salehi PDX
# holiday passages. A holiday passage is an untreated passage whose parent
# (metadata parent link) is treated. For each, the "all" trajectory that ends at
# that parent with the most passages and with both untreated and treated
# passages; minobs 10. Constant model: base anchored fit; piecewise: R10 fit
# with the treated shares from metadata on_treatment (an interval is treated
# when the passage that ends it is). Both forecast from the parent with the
# paper benchmark's engine (alfakR::predict_evo, ABM, 5 replicates, as
# validation/sparse_joint/salehi_horizon/forecast_score.R) to the holiday
# passage, scored by ll_fc_e2 (mean log-likelihood per cell, uniform weight
# 0.01, on the fit's landscape).
#   Rscript dev/phase3/r10_salehi.R units               # task tables (base, piecewise)
#   Rscript dev/phase3/r10_salehi.R run TASK_FILE ID     # one task
#   Rscript dev/phase3/r10_salehi.R score
source(file.path(Sys.getenv("DEV_REPO", getwd()), "dev", "R", "common.R"))
for (f in c("config.R", "salehi.R")) source(file.path(dev_repo, "benchmark", "paper", "R", f))
Sys.setenv(BENCH_RESULTS = Sys.getenv("BENCH_RESULTS", file.path(dev_results, "phase3", "r10", "bench_unused")))
paths <- bench_paths()
out <- file.path(dev_results, "phase3", "r10", "p1")
meta <- utils::read.csv(paths$salehi_meta, stringsAsFactors = FALSE)
lineages <- readRDS(paths$salehi_lineages)
inputs <- sub("\\.Rds$", "", list.files(paths$salehi_inputs, pattern = "\\.Rds$"))
treat_of <- function(uid) meta$on_treatment[match(uid, meta$uid)]

make_units <- function() {
  holiday <- meta$uid[meta$on_treatment == "n" & !is.na(meta$parent) &
                        treat_of(meta$parent) %in% "y"]
  rows <- lapply(holiday, function(h) {
    p <- meta$parent[match(h, meta$uid)]
    cand <- inputs[vapply(inputs, function(id) {
      l <- lineages[[id]]
      # an interval is treated when the passage that ends it is: both kinds needed
      !is.null(l) && utils::tail(l$ids, 1) == p && any(treat_of(l$ids[-1]) == "n") && any(treat_of(l$ids[-1]) == "y")
    }, logical(1))]
    if (!length(cand)) return(NULL)
    len <- vapply(cand, function(id) length(lineages[[id]]$ids), integer(1))
    id <- cand[which.max(len)]
    data.frame(holiday = h, parent = p, id = id, passages = max(len),
               pattern = paste(treat_of(lineages[[id]]$ids), collapse = ""), stringsAsFactors = FALSE)
  })
  units <- do.call(rbind, rows)
  dir <- file.path(dev_repo, "dev", "phase3", "tasks")
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  print(units, row.names = FALSE)
  for (m in c("base", "piecewise")) {
    x <- units
    x$method <- m
    x$lib <- if (m == "base") "karst_base" else "karst_r10p"
    utils::write.table(x, file.path(dir, paste0("r10_p1_", m, ".tsv")), sep = "\t", quote = FALSE, row.names = FALSE)
  }
  cat(nrow(units), "holiday units\n")
}

counts_of <- function(uid) {
  stem <- paste(meta$datasetname[match(uid, meta$uid)], meta$timepoint[match(uid, meta$uid)], sep = "_")
  hit <- inputs[startsWith(inputs, paste0(stem, "_l_"))]
  if (!length(hit)) return(NULL)
  x <- readRDS(file.path(paths$salehi_inputs, paste0(hit[[1]], ".Rds")))$x
  v <- stats::setNames(x[, ncol(x)], rownames(x))
  v[v > 0]
}

run_task <- function(task) {
  path <- file.path(out, task$method, paste0(task$holiday, ".rds"))
  if (file.exists(path)) return(invisible())
  yi <- salehi_input(task$id, ends = FALSE, paths)
  x <- as.matrix(yi$x); storage.mode(x) <- "double"
  times <- as.numeric(colnames(yi$x)) * yi$dt
  ids <- lineages[[task$id]]$ids
  args <- list(x, dt = diff(times), beta = 5e-5, min_cn = 0)
  res <- list(task = task)
  started <- proc.time()[["elapsed"]]
  fit <- tryCatch({
    if (task$method == "piecewise") {
      # shares of [t0, t_k] under treatment, for the time points the base fit keeps
      len <- diff(times)
      on <- treat_of(ids[-1]) == "y"
      share <- cumsum(len * on) / cumsum(len)
      probe <- suppressWarnings(do.call(karst::fit_sparse_joint, args))
      dropped <- probe$diagnostics$dropped_samples
      keep <- seq_along(share)
      if (NROW(dropped)) keep <- setdiff(keep, as.integer(dropped$sample) - 1L)
      res$treated_share <- share[keep]
      suppressWarnings(do.call(karst::fit_sparse_joint, c(args, list(treated = share[keep]))))
    } else suppressWarnings(do.call(karst::fit_sparse_joint, args))
  }, error = function(e) e)
  res$fit_seconds <- proc.time()[["elapsed"]] - started
  if (inherits(fit, "error")) return(dev_save_rds(c(res, list(status = "failed", detail = conditionMessage(fit))), path))
  res$scales <- fit$trend$scales
  al <- tryCatch(karst::as_alfak(fit, minobs = 10, nboot = 50, n0 = 1e5, nb = 1e7, correct_efflux = TRUE,
                                 first_time = times[1]), error = function(e) e)
  if (inherits(al, "error")) return(dev_save_rds(c(res, list(status = "failed", detail = conditionMessage(al))), path))
  lscape <- al$landscape
  k <- as.character(lscape$k)
  x0 <- stats::setNames(numeric(length(k)), k)
  last <- x[rownames(x) %in% k, ncol(x)]
  x0[names(last)] <- last
  if (sum(x0) <= 0) return(dev_save_rds(c(res, list(status = "parent outside landscape")), path))
  x0 <- x0 / sum(x0)
  tp <- function(uid) as.numeric(sub("X", "", meta$timepoint[match(uid, meta$uid)]))
  days_per_p <- ifelse(meta$PDX_id[match(task$parent, meta$uid)] %in% c("SA906", "SA039"), 5, 15)
  days <- (tp(task$holiday) - tp(task$parent)) * days_per_p
  s <- bench_settings$forecast_salehi
  fc <- lapply(seq_len(s$reps), function(rep) {
    y <- alfakR::predict_evo(lscape = lscape, p = 5e-5, times = seq(0, days, by = 1), x0 = x0,
                             prediction_type = "ABM", abm_pop_size = s$abm_pop_size, abm_delta_t = s$abm_delta_t,
                             abm_max_pop = 1e7, abm_record_interval = s$abm_record_interval,
                             abm_culling_survival = s$abm_culling_survival, abm_seed = rep)
    m <- as.matrix(y[, -1, drop = FALSE])
    m <- m[, match(k, colnames(m)), drop = FALSE]
    m[is.na(m)] <- 0
    list(time = y$time, m = m)
  })
  f <- Reduce(`+`, lapply(fc, function(z) z$m[which.min(abs(z$time - days)), ])) / length(fc)
  f <- f / sum(f)
  y <- counts_of(task$holiday)
  yl <- stats::setNames(numeric(length(k)), k)
  inl <- names(y)[names(y) %in% k]
  yl[inl] <- y[inl]
  loglik <- function(yv, q, eps) sum(yv * log((1 - eps) * q + eps / length(q))) / sum(yv)
  dev_save_rds(c(res, list(status = "ok", days = days, landscape_size = length(k), coverage = sum(yl) / sum(y),
                           ll_fc_e2 = loglik(yl, f, 1e-2), ll_p0_e2 = loglik(yl, x0, 1e-2))), path)
}

score <- function() {
  read <- function(m) do.call(rbind, lapply(list.files(file.path(out, m), full.names = TRUE), function(f) {
    r <- readRDS(f)
    data.frame(holiday = r$task$holiday, id = r$task$id, status = r$status,
               ll = if (is.null(r$ll_fc_e2)) NA_real_ else r$ll_fc_e2, stringsAsFactors = FALSE)
  }))
  a <- read("base"); b <- read("piecewise")
  m <- merge(a, b, by = c("holiday", "id"), suffixes = c("_base", "_piecewise"))
  m$better <- !is.na(m$ll_piecewise) & !is.na(m$ll_base) & m$ll_piecewise > m$ll_base
  print(m, digits = 4, row.names = FALSE)
  share <- mean(m$better)
  cat(sprintf("holiday units %d; piecewise better in %d (%.2f) -> P1 %s\n", nrow(m), sum(m$better), share,
              if (share >= 2 / 3) "PASS" else "FAIL"))
  dev_save_rds(list(table = m, share = share, pass = share >= 2 / 3), file.path(out, "p1_summary.rds"))
}

a <- commandArgs(TRUE)
if (grepl("\\.tsv$", a[[1]])) a <- c("run", a)  # called by dev/hpc/array_task.sh: TASK_FILE ID
if (a[[1]] == "units") make_units() else if (a[[1]] == "run") {
  tasks <- utils::read.delim(a[[2]], stringsAsFactors = FALSE)
  task <- tasks[as.integer(a[[3]]), , drop = FALSE]
  lib <- Sys.getenv("DEV_LIBDIR", file.path(dev_results, "lib", task$lib))
  .libPaths(c(lib, .libPaths()))
  if (basename(lib) != task$lib) stop("Task needs ", task$lib)
  loadNamespace("karst")
  run_task(task)
} else score()
