# P1 step 2: one KARST fit of one Salehi trajectory (first and last time point)
# with the snapshot build, its minobs-10 alfak-format landscape, and the
# K / N inputs of the forecasts on the extended list E.
#   Rscript scripts/p1_fit.R TASK_FILE ID      (task column: id)
# Settings: the paper benchmark's Salehi entry (fit_karst() with
# bench_settings$salehi): beta 5e-5, dt = diff(times) in days, min_cn 0,
# package defaults birth_rate 1 (per day) and initial_state "balance";
# as_alfak(minobs 10, nboot 500, n0 1e5, nb 1e7, correct_efflux TRUE,
# xval FALSE, first_time), set.seed(1L), write_alfak_outputs().
# Output RUN_RESULTS/p1/fits/<id>/: karst_fit.rds, minobs_10/, fitness_K.rds, status.rds
source(file.path(Sys.getenv("RUN_CODE", getwd()), "scripts", "common.R"))
load_paper_helpers()
paths <- bench_paths()
args <- commandArgs(TRUE)
task <- task_row(args[[1]], args[[2]])
id <- task$id
out <- file.path(run_results, "p1", "fits", id)
status_file <- file.path(out, "status.rds")
if (file.exists(status_file)) quit(save = "no")
dir.create(out, recursive = TRUE, showWarnings = FALSE)
done <- function(status, ...) {
  save_rds_atomic(c(list(id = id, status = status, host = Sys.info()[["nodename"]],
                         job = Sys.getenv("SLURM_JOB_ID"), peak_mb = peak_rss_mb()), list(...)), status_file)
  cat(id, status, "\n"); quit(save = "no")
}

yi <- salehi_input(id, ends = TRUE, paths)
x <- as.matrix(yi$x); storage.mode(x) <- "double"
times <- input_times(yi)
t0 <- proc.time()[["elapsed"]]
fit <- tryCatch(karst::fit_sparse_joint(x, dt = diff(times), beta = 5e-5, birth_rate = 1,
                                        initial_state = "balance", min_cn = 0), error = function(e) e)
fit_seconds <- proc.time()[["elapsed"]] - t0
if (inherits(fit, "error"))
  done("fit_failed", condition_class = class(fit)[[1L]], message = conditionMessage(fit), fit_seconds = fit_seconds)
save_rds_atomic(fit, file.path(out, "karst_fit.rds"))

dir10 <- file.path(out, "minobs_10")
t1 <- proc.time()[["elapsed"]]
exp_res <- tryCatch({
  set.seed(1L)
  a <- karst::as_alfak(fit, minobs = 10, nboot = 500, n0 = 1e5, nb = 1e7, correct_efflux = TRUE,
                       xval = FALSE, first_time = times[1])
  karst::write_alfak_outputs(a, dir10)
  a$rebuild
}, error = function(e) e)
export_seconds <- proc.time()[["elapsed"]] - t1
if (inherits(exp_res, "error"))
  done("export_failed", message = conditionMessage(exp_res), fit_seconds = fit_seconds,
       diagnostics = fit$diagnostics[c("convergence", "n_states", "n_major", "history", "domain_coverage")])

## ---- K on E ----
t2 <- proc.time()[["elapsed"]]
lst <- align_list(x)
E <- lst$E
K <- align_karst_landscape(fit, dir10, E, correct_efflux = TRUE)
lsc <- readRDS(file.path(dir10, "landscape.Rds"))
stopifnot(identical(canon(lsc$k), as.character(lsc$k)))
# source of each value on E: model domain (posterior), observed level (observed,
# left out of the domain), trend
in_dom <- E %in% fit$summary$karyotype
obs_level <- E %in% fit$dropped & !is.null(fit$trend$observed_level)
category <- ifelse(in_dom, "domain", ifelse(obs_level, "observed_level", "trend"))
x1 <- canon_counts(x[, ncol(x)], rownames(x))
stopifnot(all(names(x1) %in% E))
x0 <- x1 / sum(x1)
po <- x1[as.character(lsc$k)]; po[is.na(po)] <- 0
N_const <- if (sum(po) > 0) sum(po * lsc$mean) / sum(po) else NA_real_
align_seconds <- proc.time()[["elapsed"]] - t2

## ---- regression against the 6ae2a24 round and the historical extend inputs ----
reg <- list()
old_dir <- file.path(Sys.getenv("KARST_CLONE"), "benchmark", "paper", "results_6ae2a24", "fits", "salehi", id,
                     "ends", "karst", "minobs_10")
if (file.exists(file.path(old_dir, "karst_fit.Rds"))) {
  of <- readRDS(file.path(old_dir, "karst_fit.Rds"))
  m <- match(fit$summary$karyotype, of$summary$karyotype)
  reg$fit_same_domain <- identical(sort(fit$summary$karyotype), sort(of$summary$karyotype))
  reg$fit_max_diff_relative <- if (!anyNA(m)) max(abs(fit$summary$relative_fitness - of$summary$relative_fitness[m])) else NA
  reg$fit_history <- c(new = fit$diagnostics$history, old = of$diagnostics$history)
  ol <- readRDS(file.path(old_dir, "landscape.Rds"))
  reg$landscape_same_k <- identical(as.character(ol$k), as.character(lsc$k))
  reg$landscape_max_diff <- if (reg$landscape_same_k) max(abs(ol$mean - lsc$mean)) else NA
} else reg$old_fit <- "missing"
dev_ro <- Sys.getenv("DEV_RESULTS_RO")
hl <- file.path(dev_ro, "realdata", "extend", "lists", "two_step", paste0(id, ".rds"))
if (file.exists(hl)) { h <- readRDS(hl); reg$E_identical_to_extend <- identical(h$E, E) }
hf <- file.path(dev_ro, "realdata", "extend", "fitness", "karst", paste0(id, ".rds"))
if (file.exists(hf)) {
  h <- readRDS(hf)
  if (identical(h$status, "ok")) {
    reg$extend_E_mean_max_diff <- if (isTRUE(reg$E_identical_to_extend)) max(abs(h$E_mean - K$mean)) else NA
    reg$extend_orig_same <- identical(as.character(h$orig_k), as.character(lsc$k))
  } else reg$extend_fitness_status <- h$status
}

save_rds_atomic(list(id = id, E = E, dist = lst$dist, mean = K$mean, category = category, level = K$level,
                     level_spread = K$level_spread, check_original = K$check_original, x0 = x0,
                     N_const = N_const, orig_k = as.character(lsc$k), orig_mean = lsc$mean),
                file.path(out, "fitness_K.rds"))
done(if (K$check_original <= 1e-8 && is.finite(N_const)) "ok" else "check_failed",
     fit_seconds = fit_seconds, export_seconds = export_seconds, align_seconds = align_seconds,
     n_E = length(E), n_orig = nrow(lsc), check_original = K$check_original, level_spread = K$level_spread,
     category_counts = table(category), rebuild = exp_res, regression = reg,
     diagnostics = fit$diagnostics[c("convergence", "n_states", "n_major", "history", "domain_coverage",
                                     "dropped_karyotypes")])
