# Step 08A, alignment of the multi-time-point fits (replaces the E rule of
# s08_fit_multi.R; see manifest/changes.tsv, change 1).
#   Rscript scripts/s08_align_multi.R TASK_FILE ID      (columns: traj_id, series)
# E_multi = align_list() of every allowed input time point (A, every B, C) --
# the benchmark's ALIGN semantics (benchmark/paper/scripts/align_task.R builds E
# from all columns of the input) -- also when the fit left time points out.
# s08_fit_multi.R built E from the time points the fit used; when the fit left
# some out, the minobs-10 export list could fall outside that E (check_original
# NA, 2 tasks stopped). The fit and the export are not redone: this script reads
# karst_fit.rds and minobs_10/ and writes fitness_M.rds and align_status.rds.
source(file.path(Sys.getenv("RUN_CODE", getwd()), "scripts", "common.R"))
load_paper_helpers()
args <- commandArgs(TRUE)
task <- task_row(args[[1]], args[[2]])
id <- task$traj_id; series <- task$series
out <- file.path(run_results, "p1", "multitime", "fits", series, id)
done <- function(status, ...) {
  save_rds_atomic(c(list(id = id, series = series, status = status, e_rule = "all allowed input time points"), list(...)),
                  file.path(out, "align_status.rds"))
  cat(id, series, status, "\n"); quit(save = "no")
}
st <- if (file.exists(file.path(out, "status.rds"))) readRDS(file.path(out, "status.rds"))$status else "no_status"
if (st %in% c("fit_failed", "export_failed")) done(paste("skipped:", st))
dir10 <- file.path(out, "minobs_10")
if (!file.exists(file.path(out, "karst_fit.rds")) || !file.exists(file.path(dir10, "landscape.Rds"))) done("no_fit_or_export", fit_status = st)
fit <- readRDS(file.path(out, "karst_fit.rds"))
inp <- readRDS(file.path(run_results, "p1", "inventory", "inputs_multi.rds"))[[id]]
x <- as.matrix(inp$x); storage.mode(x) <- "double"
d <- fit$diagnostics
left_out <- if (is.null(d$dropped_samples) || !NROW(d$dropped_samples)) integer(0) else as.integer(d$dropped_samples$sample)
used <- setdiff(seq_len(ncol(x)), left_out)
lst <- align_list(x); E <- lst$E
E_used <- align_list(x[, used, drop = FALSE])$E
lsc <- readRDS(file.path(dir10, "landscape.Rds"))
K <- align_karst_landscape(fit, dir10, E, correct_efflux = TRUE)
xC <- canon_counts(x[, ncol(x)], rownames(x))
if (!all(names(xC) %in% E)) done("start_outside_E", fit_status = st)
save_rds_atomic(list(id = id, series = series, E = E, dist = lst$dist, mean = K$mean, level = K$level,
                     level_spread = K$level_spread, check_original = K$check_original, x0 = xC / sum(xC), N_const = NA_real_,
                     e_rule = "all allowed input time points"), file.path(out, "fitness_M.rds"))
done(if (is.finite(K$check_original) && K$check_original <= 1e-8) "ok" else "check_failed", fit_status = st,
     n_left_out = length(left_out), n_E = length(E), n_E_used = length(E_used), E_used_identical = identical(E_used, E),
     export_list_in_E_used = all(as.character(lsc$k) %in% E_used), check_original = K$check_original,
     level_spread = K$level_spread)
