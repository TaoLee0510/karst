# Step 03: one two-time-point KARST fit of one trajectory (first and last time
# point), its minobs-10 landscape and the K / N inputs on E_AC, exactly as the
# OLD run's p1_fit.R (same settings; reads the locked inventory object
# inputs_two_point.rds, never a target's counts). Used for trajectories the
# OLD run did not fit (the supplementary interpolation queue).
#   Rscript scripts/s03_fit.R TASK_FILE ID      (task column: id)
# Output RUN_RESULTS/p1/fits/<id>/: karst_fit.rds, minobs_10/, fitness_K.rds, status.rds
source(file.path(Sys.getenv("RUN_CODE", getwd()), "scripts", "common.R"))
load_paper_helpers()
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
inp <- readRDS(file.path(run_results, "p1", "inventory", "inputs_two_point.rds"))[[id]]
x <- as.matrix(inp$x); storage.mode(x) <- "double"
times <- inp$times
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
t2 <- proc.time()[["elapsed"]]
lst <- align_list(x)
E <- lst$E
K <- align_karst_landscape(fit, dir10, E, correct_efflux = TRUE)
lsc <- readRDS(file.path(dir10, "landscape.Rds"))
stopifnot(identical(canon(lsc$k), as.character(lsc$k)))
in_dom <- E %in% fit$summary$karyotype
obs_level <- E %in% fit$dropped & !is.null(fit$trend$observed_level)
category <- ifelse(in_dom, "domain", ifelse(obs_level, "observed_level", "trend"))
x1 <- canon_counts(x[, ncol(x)], rownames(x))
stopifnot(all(names(x1) %in% E))
x0 <- x1 / sum(x1)
po <- x1[as.character(lsc$k)]; po[is.na(po)] <- 0
N_const <- if (sum(po) > 0) sum(po * lsc$mean) / sum(po) else NA_real_
align_seconds <- proc.time()[["elapsed"]] - t2
save_rds_atomic(list(id = id, E = E, dist = lst$dist, mean = K$mean, category = category, level = K$level,
                     level_spread = K$level_spread, check_original = K$check_original, x0 = x0,
                     N_const = N_const, N_cells = sum(po), orig_k = as.character(lsc$k), orig_mean = lsc$mean),
                file.path(out, "fitness_K.rds"))
done(if (K$check_original <= 1e-8 && is.finite(N_const)) "ok" else "check_failed",
     fit_seconds = fit_seconds, export_seconds = export_seconds, align_seconds = align_seconds,
     n_E = length(E), n_orig = nrow(lsc), check_original = K$check_original, level_spread = K$level_spread,
     category_counts = table(category), rebuild = exp_res,
     diagnostics = fit$diagnostics[c("convergence", "n_states", "n_major", "history", "domain_coverage",
                                     "dropped_karyotypes", "optimisation")])
