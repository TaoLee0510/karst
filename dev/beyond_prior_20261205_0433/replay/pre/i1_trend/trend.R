bp <- Sys.getenv("BP_OUT"); drv <- Sys.getenv("BP_DRV")
dir <- file.path(bp, "replay/pre/i1/results/step1/fits/tbd_base")
files <- list.files(dir, pattern = "\\.rds$", recursive = TRUE, full.names = TRUE); files <- files[!grepl("\\.prov\\.rds$", files)]
out <- list()
for (f in files) {
  new <- readRDS(f); cfg <- new$config
  if (!cfg %in% c("A0", "A1")) next
  ref <- readRDS(file.path(drv, "results/step1/fits", if (cfg == "A1") "karst_known" else "karst_default", basename(f)))
  nx <- new$extract; rx <- ref$extract; ns <- nx$states; rs <- rx$states
  karyotypes <- do.call(rbind, lapply(strsplit(ns$karyotype, ".", fixed = TRUE), as.integer))
  n_chr <- ncol(karyotypes); coefficients <- as.numeric(nx$coefficients$estimate)
  dx <- sweep(karyotypes, 2L, nx$centre, "-")
  tv <- as.numeric(coefficients[[1L]] + dx %*% coefficients[1L + seq_len(n_chr)] +
                     dx^2 %*% coefficients[1L + n_chr + seq_len(n_chr)] +
                     coefficients[[2L * n_chr + 2L]] * ns$shell^nx$shell_power)
  common <- intersect(names(ns), names(rs)); other_cols <- setdiff(common, c("trend", "residual"))
  pc <- c("karyotype", "fitness", "fitness_sd", "model_sd", "shell")
  others <- setdiff(intersect(names(nx), names(rx)), c("states", "coefficients", "fit_seconds", "extract_version"))
  out[[length(out) + 1]] <- data.frame(dataset_id = new$dataset_id, config = cfg,
    trend_drvformula_vs_ref = identical(tv, rs$trend),
    residual_drvformula_vs_ref = identical(ns$log_birth - tv, rs$residual),
    max_abs_trend_new_stored_vs_ref = max(abs(ns$trend - rs$trend)),
    max_abs_trend_drvformula_vs_ref = max(abs(tv - rs$trend)),
    trend_stored_identical = identical(ns$trend, rs$trend),
    other_states_cols_identical = all(vapply(other_cols, function(c) identical(ns[[c]], rs[[c]]), TRUE)),
    other_states_cols_differing = paste(other_cols[!vapply(other_cols, function(c) identical(ns[[c]], rs[[c]]), TRUE)], collapse = ","),
    prediction_identical = identical(new$prediction[pc], ref$prediction[pc]),
    coef_estimate_identical = identical(nx$coefficients$estimate, rx$coefficients$estimate),
    coef_se_identical = identical(nx$coefficients$se, rx$coefficients$se),
    n_extract_fields = length(others),
    extract_fields_identical = sum(vapply(others, function(x) identical(nx[[x]], rx[[x]]), TRUE)),
    extract_fields_differing = paste(others[!vapply(others, function(x) identical(nx[[x]], rx[[x]]), TRUE)], collapse = ","),
    stringsAsFactors = FALSE)
}
res <- do.call(rbind, out)
od <- file.path(bp, "replay/pre/i1_trend"); write.table(res, file.path(od, "trend_check.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
cat(R.version.string, "\n"); print(extSoftVersion()[c("BLAS")]); print(sessionInfo()$BLAS); print(sessionInfo()$LAPACK)
print(res[, c("dataset_id","config","trend_drvformula_vs_ref","residual_drvformula_vs_ref","max_abs_trend_drvformula_vs_ref","other_states_cols_identical","prediction_identical","coef_estimate_identical","coef_se_identical","extract_fields_identical","n_extract_fields")])
cat("all trend identical:", all(res$trend_drvformula_vs_ref), " all residual:", all(res$residual_drvformula_vs_ref), "\n")
