# W3.4c step 2: Mac fits of K0a and of the default model (A0, no step-3 option) on the seven data sets, with lib_s3,
# the step-1 frames (data sets read in place) and the default initial state, as the runner fits them
# (bp_karst_fit() with the task row's key and arguments; for A0 the output-only `extra_hex` (K1d) is NOT merged).
source("/Users/4482173/Documents/GitHub/karst/dev/beyond_prior_20261205_0433/step3/mcmc/code/common.R")
for (f in c("bp_common.R", "bp_task.R", "s3_task.R")) source(file.path(STUDY, "R", f))
s3_task_load(STUDY)
rows <- list()
for (id in DATASETS$dataset_id) for (model in names(MODELS)) {
  out <- fit_path(id, model)
  task <- task_row(id, model)
  input <- bp_task_input(task, STUDY)
  stopifnot(identical(bp_sha256(input), task$sha256))
  if (!file.exists(out)) {
    dataset <- readRDS(input)
    res <- bp_karst_fit(dataset, task, keep_fit = TRUE, study = STUDY)   # args_hex only: no extra
    stopifnot(identical(res$status, "ok"))
    res$input <- input
    saveRDS(res, out)
  }
  res <- readRDS(out)
  fit <- res$fit
  rows[[length(rows) + 1L]] <- data.frame(
    dataset_id = id, model = model, args = bp_args_text(bp_args_unpack(task$args_hex)),
    convergence = fit$diagnostics$convergence, message = fit$diagnostics$message,
    history = fit$diagnostics$history, settings_history = fit$settings$history,
    n_states = fit$diagnostics$n_states, n_major = fit$diagnostics$n_major,
    scale_dosage = fit$trend$scales[["dosage"]], scale_curvature = fit$trend$scales[["curvature"]],
    scale_residual = fit$trend$scales[["residual"]], posterior_objective = fit$diagnostics$posterior_objective,
    min_eigen = fit$diagnostics$optimisation$min_eigen, seconds = res$seconds, stringsAsFactors = FALSE)
  cat(id, model, "code", fit$diagnostics$convergence, "history", fit$diagnostics$history, "\n")
}
tab <- do.call(rbind, rows)
utils::write.table(tab, file.path(MC, "tables", "fits.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
print(tab[, c("dataset_id", "model", "convergence", "history", "n_states", "n_major", "scale_dosage", "scale_curvature", "scale_residual", "seconds")])
