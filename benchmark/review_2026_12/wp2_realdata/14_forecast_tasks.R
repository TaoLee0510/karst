# WP2, step 14: the task tables of the forecast-and-score arrays (step 15).
#
#   Rscript wp2_realdata/14_forecast_tasks.R [REGISTRY]
#
# Reads WP2_OUT/scores/wp2/fits.tsv (step 13; REGISTRY names another file of
# that folder, e.g. fits_subset.tsv in tests). Writes
# WP2_OUT/tasks/wp2/forecast_<method>.tsv: one row per fit that ran (status
# "ok"), the arguments of wp2_realdata/15_forecast_score.R (trajectory,
# design, method, minobs), leaving out tasks whose rows file exists; and
# WP2_OUT/tasks/wp2/forecast_summary.tsv (fits by method, design, status).
# Fits that failed or are missing get no task; the analysis counts them from
# fits.tsv. Every fit gets a task, also without descendants or passages in
# between: T2 needs only the fit.
#
# The arrays run with ALFAK=dev (the forecaster is alfak-dev's predict_evo),
# alfak-main's fits included; they start after step 13.
source(file.path(Sys.getenv("ROUND_HOME"), "wp2_realdata", "wp2_lib.R"))
paths <- wp2_paths()
args <- commandArgs(trailingOnly = TRUE)
reg <- if (length(args)) args[[1L]] else "fits.tsv"
fits <- utils::read.delim(file.path(paths$scores, reg), stringsAsFactors = FALSE)
ok <- fits[fits$status == "ok", c("traj", "design", "method", "minobs")]
done <- file.exists(file.path(paths$scores, "rows", sprintf("%s__%s__%s__m%s.rds", ok$traj, ok$design, ok$method,
                                                              ok$minobs)))
for (m in wp2_methods$method) {
  t <- ok[ok$method == m & !done, ]
  wp2_write_tsv(t, file.path(paths$tasks, sprintf("forecast_%s.tsv", m)))
}
summary <- stats::aggregate(n ~ method + design + status, data = transform(fits, n = 1), FUN = sum)
wp2_write_tsv(summary, file.path(paths$tasks, "forecast_summary.tsv"))
print(summary, row.names = FALSE)
cat(sprintf("tasks: %d fits that ran, %d done, %d to run\n", nrow(ok), sum(done), sum(!done)))
print(table(method = ok$method[!done], design = ok$design[!done]))
