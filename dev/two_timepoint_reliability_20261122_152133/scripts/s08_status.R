# Step 08A (HPC, after s08_fit_multi.R and s08_align_multi.R): one status
# record per multi-time-point fit for p1/multitime/paths_used.tsv.
#   Rscript scripts/s08_status.R
# Fields of the fit (effective_series, used / left-out time points,
# intermediate weight, drift, convergence, optimisation stage) come from
# status.rds; where the fit task stopped before writing it (the alignment
# crash of manifest/changes.tsv change 1), the same fields are read from the
# saved karst_fit.rds with the code of s08_fit_multi.R. The final status is
# the alignment's (align_status.rds: ok / check_failed / start_outside_E /
# no_fit_or_export), or the fit's when the alignment skipped it
# (fit_failed / export_failed).
# Writes RUN_RESULTS/p1/multitime/fit_status/<series>/<id>.rds and
# RUN_RESULTS/p1/multitime/fit_status/summary.tsv
source(file.path(Sys.getenv("RUN_CODE", getwd()), "scripts", "common.R"))
tasks <- utils::read.delim(file.path(run_code, "tasks", "s08_fit_multi.tsv"), stringsAsFactors = FALSE)
inp_all <- readRDS(file.path(run_results, "p1", "inventory", "inputs_multi.rds"))
rows <- list()
for (i in seq_len(nrow(tasks))) {
  id <- tasks$traj_id[i]; series <- tasks$series[i]
  d <- file.path(run_results, "p1", "multitime", "fits", series, id)
  sf <- file.path(d, "status.rds"); af <- file.path(d, "align_status.rds"); ff <- file.path(d, "karst_fit.rds")
  g <- if (file.exists(sf)) readRDS(sf) else NULL
  source_of_fields <- "status.rds"
  if (is.null(g) && file.exists(ff)) {
    inp <- inp_all[[id]]; x <- as.matrix(inp$x); uids <- inp$uids; times <- inp$times
    fit <- readRDS(ff); dg <- fit$diagnostics
    left_out <- if (is.null(dg$dropped_samples) || !NROW(dg$dropped_samples)) integer(0) else as.integer(dg$dropped_samples$sample)
    used <- setdiff(seq_len(ncol(x)), left_out)
    g <- list(id = id, requested_series = series, status = "stopped_after_export (no status.rds)",
              input_uids = uids, used_uids = uids[used], left_out_uids = uids[left_out], times_input = times,
              times_fitted = dg$times, effective_series = if (!is.null(dg$series)) dg$series else if (length(used) > 2L) "anchored" else "two_point",
              intermediate_weight = dg$intermediate_weight, intermediate_dispersion = dg$intermediate_dispersion,
              drift = dg$drift, convergence = dg$convergence, stage = dg$optimisation$stage, history = dg$history)
    source_of_fields <- "karst_fit.rds (task stopped before status.rds)"
  }
  if (is.null(g)) g <- list(id = id, requested_series = series, status = "missing")
  al <- if (file.exists(af)) readRDS(af) else NULL
  g$fit_task_status <- g$status
  g$align_status <- if (is.null(al)) NA_character_ else al$status
  if (!is.null(al) && !startsWith(al$status, "skipped")) {
    g$status <- al$status
    for (v in c("n_left_out", "n_E", "n_E_used", "E_used_identical", "export_list_in_E_used", "check_original", "level_spread"))
      if (!is.null(al[[v]])) g[[paste0("align_", v)]] <- al[[v]]
  }
  g$fields_from <- source_of_fields
  save_rds_atomic(g, file.path(run_results, "p1", "multitime", "fit_status", series, paste0(id, ".rds")))
  rows[[i]] <- data.frame(traj_id = id, series = series, status = g$status, fit_task_status = g$fit_task_status,
                          align_status = g$align_status, fields_from = source_of_fields,
                          n_used = length(g$used_uids), n_input = length(g$input_uids), stringsAsFactors = FALSE)
}
S <- do.call(rbind, rows)
utils::write.table(S, file.path(run_results, "p1", "multitime", "fit_status", "summary.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
print(table(S$series, S$status)); print(table(S$fit_task_status, S$align_status, useNA = "ifany"))
