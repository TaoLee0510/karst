# Summary of the P1 fit and alfak-on-E status files (pulled to p1/fit_status/).
#   Rscript scripts/p1_fit_summary.R [DIR]     (default p1/fit_status)
# Writes p1/fit_summary.tsv and prints counts and regression extremes.
dir <- if (length(commandArgs(TRUE))) commandArgs(TRUE)[[1]] else "p1/fit_status"
ids <- list.dirs(dir, full.names = FALSE, recursive = FALSE)
g <- function(x, n, d = NA) if (is.null(x[[n]])) d else x[[n]]
rows <- lapply(ids, function(id) {
  k <- tryCatch(readRDS(file.path(dir, id, "status.rds")), error = function(e) NULL)
  a <- tryCatch(readRDS(file.path(dir, id, "status_A.rds")), error = function(e) NULL)
  r <- if (is.null(k)) list() else g(k, "regression", list())
  ra <- if (is.null(a)) list() else g(a, "regression", list())
  data.frame(id = id, status_K = if (is.null(k)) "missing" else k$status,
             condition = if (is.null(k)) NA else g(k, "condition_class"),
             fit_seconds = if (is.null(k)) NA else g(k, "fit_seconds"),
             export_seconds = if (is.null(k)) NA else g(k, "export_seconds"),
             align_seconds = if (is.null(k)) NA else g(k, "align_seconds"),
             peak_mb = if (is.null(k)) NA else g(k, "peak_mb"),
             n_E = if (is.null(k)) NA else g(k, "n_E"), check_original = if (is.null(k)) NA else g(k, "check_original"),
             level_spread = if (is.null(k)) NA else g(k, "level_spread"),
             fit_same_domain = g(r, "fit_same_domain"), fit_max_diff_relative = g(r, "fit_max_diff_relative"),
             landscape_same_k = g(r, "landscape_same_k"), landscape_max_diff = g(r, "landscape_max_diff"),
             E_identical_to_extend = g(r, "E_identical_to_extend"), extend_E_mean_max_diff = g(r, "extend_E_mean_max_diff"),
             extend_orig_same = g(r, "extend_orig_same"),
             status_A = if (is.null(a)) "missing" else a$status, A_agreement = if (is.null(a)) NA else g(a, "agreement"),
             A_E_identical = g(ra, "E_identical_to_extend"), A_extend_E_mean_max_diff = g(ra, "extend_E_mean_max_diff"),
             stringsAsFactors = FALSE)
})
s <- do.call(rbind, rows)
utils::write.table(s, "p1/fit_summary.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
cat("trajectories:", nrow(s), "\n"); print(table(K = s$status_K, A = s$status_A))
print(table(s$condition, useNA = "ifany"))
num <- c("fit_max_diff_relative", "landscape_max_diff", "extend_E_mean_max_diff", "A_extend_E_mean_max_diff",
         "check_original", "level_spread")
for (n in num) cat(sprintf("%-26s max %.3g  n>1e-8 %d  n=%d\n", n, suppressWarnings(max(s[[n]], na.rm = TRUE)),
                           sum(s[[n]] > 1e-8, na.rm = TRUE), sum(!is.na(s[[n]]))))
for (n in c("fit_same_domain", "landscape_same_k", "E_identical_to_extend", "extend_orig_same", "A_E_identical"))
  cat(sprintf("%-26s TRUE %d FALSE %d NA %d\n", n, sum(s[[n]] %in% TRUE), sum(s[[n]] %in% FALSE), sum(is.na(s[[n]]))))
cat("fit seconds median/max:", stats::median(s$fit_seconds, na.rm = TRUE), max(s$fit_seconds, na.rm = TRUE), "\n")
