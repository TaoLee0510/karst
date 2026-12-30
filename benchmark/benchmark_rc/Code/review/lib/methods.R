# The methods of round review_2026_12, one wrapper each, the same outputs:
#
#   karst              KARST (karst 50e5889 = 1.1.4 rc), default model; with more
#                      than two time points series = "anchored" (the default)
#   karst_pairwise     KARST, series = "pairwise" (more than two time points only)
#   karst_state_space  KARST, series = "state_space" (more than two time points only)
#   alfak_dev          alfakR f93b2d2 (branch alfakR_dev2)
#   alfak_main         alfakR 4ad82b0, the version of the ALFA-K paper (needs ALFAK=main)
#
# rv_fit_method() writes into OUT_DIR:
#   run.Rds                 status, message, seconds, peak memory, build, the
#                           settings, and what entered each fit (rv_inclusion())
#   minobs_<m>/             alfak's four files (landscape.Rds, bootstrap_res.Rds,
#                           landscape_posterior_samples.Rds, xval.Rds); for
#                           KARST from karst::as_alfak()
#   predictions.rds         the common view: fitness and sd of every scored
#                           karyotype (lib/scoring.R, rv_scored_nodes()), with
#                           where each value comes from
#   karst_fit.Rds           KARST's fit (for joint posterior draws, WP6)
#
# Settings (README.md, "Methods"), fixed for the whole round:
#   alfak_dev   as the paper benchmark (PANcanKFLs): correct_efflux TRUE,
#               passage_times NULL (times = column names x dt), landscape data
#               kept for predictions beyond the landscape table; nboot 500 on the
#               paper's design and Salehi, 45 on the simulators' other designs
#               (decision of 2026-12-01: about 4,800 instead of 7,500 CPU-hours)
#   alfak_main  as the paper's own scripts: S02 for simulated data
#               (passage_times = the column times, nboot default 45), 02_run_alfak.R
#               for Salehi (passage_times = min:max, nboot 100)
#   karst       fit_sparse_joint() defaults; alfak's files by as_alfak() with
#               nboot 500 and correct_efflux TRUE, as the paper benchmark
#   n0, nb      the data set's: paper design 2e5 / 2e7 (as the paper), other
#               simulated designs 5e4 / 2e6 (the simulators' founder count and
#               cap), Salehi 1e5 / 1e7
#   pm (beta)   the rate the task names (5e-5 unless a panel says otherwise)

rv_methods <- c("karst", "karst_pairwise", "karst_state_space", "alfak_dev", "alfak_main")
rv_karst_series <- c(karst = "anchored", karst_pairwise = "pairwise", karst_state_space = "state_space")

rv_save_atomic <- function(object, path) {
  dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
  tmp <- file.path(dirname(path), paste0(".", basename(path), ".", Sys.getpid(), ".tmp"))
  saveRDS(object, tmp)
  if (!file.rename(tmp, path)) stop("Could not write ", path)
  invisible(path)
}

rv_peak_mb <- function() {
  if (!file.exists("/proc/self/status")) return(NA_real_)
  v <- grep("^VmHWM:", readLines("/proc/self/status"), value = TRUE)
  if (!length(v)) NA_real_ else as.numeric(gsub("[^0-9]", "", v)) / 1024
}

rv_build_info <- function() {
  pk <- function(p) tryCatch(list(path = find.package(p), version = as.character(utils::packageVersion(p))),
                             error = function(e) list(path = NA, version = NA))
  list(karst = pk("karst"), alfakR = pk("alfakR"), alfak_flavour = Sys.getenv("ALFAK", "dev"),
       host = Sys.info()[["nodename"]], time = format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z"))
}

# What entered a KARST fit, per time point (WP1, inclusion accounting).
rv_inclusion_karst <- function(fit, counts) {
  d <- fit$diagnostics
  s <- fit$summary
  domain <- as.character(s$karyotype)
  major <- if (!is.null(s$major)) as.character(s$karyotype[s$major]) else character(0)
  per_tp <- data.frame(timepoint = colnames(counts), cells = colSums(counts),
                       cells_major = colSums(counts[rownames(counts) %in% major, , drop = FALSE]),
                       cells_domain = colSums(counts[rownames(counts) %in% domain, , drop = FALSE]))
  per_tp$share_domain <- per_tp$cells_domain / per_tp$cells
  dropped <- d$dropped_samples
  list(per_timepoint = per_tp, n_states = d$n_states, n_major = d$n_major,
       dropped_timepoints = if (is.null(dropped)) character(0) else as.character(unlist(dropped)),
       intermediate_weight = d$intermediate_weight, domain_coverage = d$domain_coverage,
       history = d$history, convergence = d$convergence, series = d$series)
}

# What alfak uses: the frequent karyotypes (>= minobs cells over all time
# points) and their one-step neighbours.
rv_inclusion_alfak <- function(counts, landscape, minobs) {
  fq <- as.character(landscape$k[landscape$fq])
  nn <- as.character(landscape$k[landscape$nn])
  data.frame(minobs = minobs, timepoint = colnames(counts), cells = colSums(counts),
             cells_frequent = colSums(counts[rownames(counts) %in% fq, , drop = FALSE]),
             cells_neighbour = colSums(counts[rownames(counts) %in% nn, , drop = FALSE]),
             n_frequent = length(fq), n_neighbour = length(nn))
}

# Fit one method to one input.
#   counts  karyotype x time point counts; column names = days since the first
#   method  one of rv_methods
#   settings list(n0, nb, pm, minobs, origin = "paper" | "sim" | "salehi" | "real",
#                 karst_args = list(); for origin "salehi" also passage_days,
#                 the days per passage, which alfak-main's call needs)
#   nodes   karyotype labels of the common view (NULL: none)
rv_fit_method <- function(counts, method, settings, out_dir, nodes = NULL) {
  stopifnot(method %in% rv_methods)
  dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
  counts <- as.matrix(counts)
  storage.mode(counts) <- "double"
  times <- as.numeric(colnames(counts))
  # benchmark_rc: the fit's seeds come from what the fit is (the counts, the
  # method and its settings), not from the task table, output folder or the
  # process; the sub-seeds below add the stage and the minobs.
  counts_hash <- rc_sha256(paste(c(rownames(counts), colnames(counts), format(as.vector(counts), digits = 15)),
                                 collapse = ","))
  rc_task_init(paste("review_fit", if (is.null(settings$dataset_id)) "-" else settings$dataset_id, method,
                     format(settings$pm, digits = 15),  # minobs not in the key: each has its own sub-seed
                     format(settings$n0, digits = 15), format(settings$nb, digits = 15),
                     paste(deparse(settings$karst_args), collapse = ""), counts_hash, sep = "|"))
  started <- proc.time()[["elapsed"]]
  info <- list(method = method, settings = settings, timepoints = ncol(counts), build = rv_build_info())
  status <- "ok"; message <- NA_character_
  result <- tryCatch({
    if (method %in% names(rv_karst_series)) {
      if (method != "karst" && ncol(counts) < 3L) stop("series methods need more than two time points")
      args <- c(list(counts, dt = diff(times), beta = settings$pm), settings$karst_args)
      if (ncol(counts) > 2L) args$series <- rv_karst_series[[method]]
      rc_set_seed("fit_sparse_joint")
      fit <- do.call(karst::fit_sparse_joint, args)
      info$fit_seconds <- proc.time()[["elapsed"]] - started
      info$inclusion <- rv_inclusion_karst(fit, counts)
      rv_save_atomic(fit, file.path(out_dir, "karst_fit.Rds"))
      for (m in settings$minobs) {
        rc_set_seed(paste0("as_alfak/minobs_", m))
        out <- karst::as_alfak(fit, minobs = m, nboot = 500, n0 = settings$n0, nb = settings$nb,
                               correct_efflux = TRUE, first_time = times[1L])
        karst::write_alfak_outputs(out, file.path(out_dir, paste0("minobs_", m)))
      }
      if (length(nodes)) {
        p <- stats::predict(fit, nodes)
        rv_save_atomic(data.frame(karyotype = p$karyotype, fitness = p$relative_fitness, sd = p$relative_sd,
                                  sd_model = p$relative_sd_model, source = "karst_predict"),
                       file.path(out_dir, "predictions.rds"))
      }
    } else {
      want <- if (method == "alfak_main") "main" else "dev"
      if (Sys.getenv("ALFAK", "dev") != want) stop("method ", method, " needs ALFAK=", want)
      yi <- list(x = data.frame(counts, check.names = FALSE), dt = 1)
      info$inclusion <- list()
      preds <- NULL
      for (m in settings$minobs) {
        dir <- file.path(out_dir, paste0("minobs_", m))
        if (method == "alfak_dev") {
          # nboot 500 on the paper's design and Salehi (as the paper benchmark),
          # 45 on the simulators' other designs (user's decision 2026-12-01; the
          # own benchmark's setting for alfak)
          nboot_dev <- if (settings$origin %in% c("paper", "salehi")) 500 else 45
          info$nboot <- nboot_dev
          rc_set_seed(paste0("alfak/", method, "/minobs_", m))
          suppressWarnings(alfakR::alfak(yi, dir, passage_times = NULL, minobs = m, nboot = nboot_dev, n0 = settings$n0,
                                         nb = settings$nb, pm = settings$pm, correct_efflux = TRUE,
                                         landscape_data_output = TRUE))
        } else if (identical(settings$origin, "salehi")) {
          # 02_run_alfak.R: column names are passage numbers, yi$dt the days
          # per passage, passage_times = min:max of the passage numbers, so
          # that alfak spreads log(nb / n0) over one passage (dt days). Here
          # the columns are days; settings$passage_days (15; 5 for SA906 and
          # SA039) converts them back. (Before 2026-11-30 this branch used
          # dt = 1 with the days as passage times: one-day passages.)
          pd <- settings$passage_days
          if (is.null(pd) || !is.finite(pd) || pd <= 0) stop("alfak_main on Salehi needs settings$passage_days")
          p <- times / pd
          if (any(abs(p - round(p)) > 1e-8)) stop("Salehi column times are not whole passages of ", pd, " days")
          ym <- list(x = data.frame(counts, check.names = FALSE), dt = pd)
          colnames(ym$x) <- as.character(round(p))
          rc_set_seed(paste0("alfak/", method, "/minobs_", m))
          suppressWarnings(alfakR::alfak(ym, dir, min(round(p)):max(round(p)), minobs = m, nboot = 100,
                                         n0 = settings$n0, nb = settings$nb, pm = settings$pm))
        } else {
          rc_set_seed(paste0("alfak/", method, "/minobs_", m))
          suppressWarnings(alfakR::alfak(yi, dir, times, minobs = m, nboot = 45, n0 = settings$n0,
                                         nb = settings$nb, pm = settings$pm))
        }
        ls <- readRDS(file.path(dir, "landscape.Rds"))
        info$inclusion[[paste0("minobs_", m)]] <- rv_inclusion_alfak(counts, ls, m)
        if (length(nodes) && m == settings$minobs[[1L]]) {
          idx <- match(nodes, as.character(ls$k))
          fit <- as.numeric(ls$mean)[idx]; sd <- as.numeric(ls$sd)[idx]
          source <- ifelse(is.finite(fit), "landscape", "none")
          kfile <- file.path(dir, "landscape_data.Rds")
          miss <- which(!is.finite(fit))
          if (length(miss) && file.exists(kfile)) {
            krig <- readRDS(kfile)$mean
            if (!is.null(krig)) {
              k <- do.call(rbind, lapply(strsplit(nodes[miss], ".", fixed = TRUE), as.numeric))
              fit[miss] <- as.numeric(stats::predict(krig, k)); source[miss] <- "kriging"
            }
          }
          preds <- data.frame(karyotype = nodes, fitness = fit, sd = sd, sd_model = NA_real_, source = source,
                              minobs = m)
        }
      }
      if (!is.null(preds)) rv_save_atomic(preds, file.path(out_dir, "predictions.rds"))
    }
    NULL
  }, error = function(e) {
    # benchmark_rc: running out of memory is not a result of the method: raised
    # again (no run.Rds), so that a rerun at more memory fits it; at the top
    # memory tier (RC_FINAL_MEMORY=1) it is recorded as a failed fit
    if (grepl("cannot allocate|memory exhausted|bad_alloc", conditionMessage(e)) && Sys.getenv("RC_FINAL_MEMORY") != "1") stop(e)
    conditionMessage(e)
  })
  if (!is.null(result)) { status <- "failed"; message <- result }
  info$status <- status; info$message <- message
  info$seconds <- proc.time()[["elapsed"]] - started
  info$peak_mb <- rv_peak_mb()
  # benchmark_rc: task key, seed and sub-seeds of this fit (Code/common/repro.R)
  info$prov <- rc_task_info()
  rv_save_atomic(info, file.path(out_dir, "run.Rds"))
  invisible(status == "ok")
}
