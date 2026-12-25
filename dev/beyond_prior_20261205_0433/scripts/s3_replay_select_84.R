# The 2% replay selection of the combination array s3_C1 (W3.6m): a copy of scripts/s3_replay_select.R for the tasks of results/step3/dev/tasks_84.tsv (one configuration, 780 tasks);
# the existing selection files (results/step3/dev/replay/) are not touched. Seed 20261205, fraction 0.02: ceiling(0.02 x 780) = 16 tasks.
#   Rscript scripts/s3_replay_select_84.R [fraction = 0.02] [seed = 20261205]
# Writes results/step3/dev/replay_84/post_sample.tsv (one task per line) and post_rows.tsv (array, rows as a comma list, n); never overwrites.
#   bash hpc/s3_submit.sh s3_C1 --batch 1 --replay post/s3_C1 --array <rows>
script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
study <- normalizePath(file.path(dirname(script), ".."))
args <- commandArgs(TRUE)
fraction <- if (length(args) >= 1L) as.numeric(args[[1L]]) else 0.02
seed <- if (length(args) >= 2L) as.integer(args[[2L]]) else 20261205L
tasks <- utils::read.delim(file.path(study, "results", "step3", "dev", "tasks_84.tsv"), stringsAsFactors = FALSE)
set.seed(seed, kind = "Mersenne-Twister", sample.kind = "Rejection")
pick <- do.call(rbind, lapply(split(tasks, paste(tasks$table, tasks$config)), function(t) {
  n <- max(1L, ceiling(fraction * nrow(t)))
  t[sample.int(nrow(t), min(n, nrow(t))), c("array", "batch", "table", "row", "task_id", "config", "output")]
}))
pick <- pick[order(match(pick$array, unique(tasks$array)), pick$row), ]
out <- file.path(study, "results", "step3", "dev", "replay_84"); dir.create(out, showWarnings = FALSE)
f1 <- file.path(out, "post_sample.tsv"); f2 <- file.path(out, "post_rows.tsv")
if (file.exists(f1) || file.exists(f2)) stop("The replay sample exists (never overwritten).", call. = FALSE)
utils::write.table(pick, f1, sep = "\t", quote = FALSE, row.names = FALSE)
rows <- do.call(rbind, lapply(split(pick, pick$table), function(p) data.frame(array = p$array[[1L]], batch = p$batch[[1L]], table = p$table[[1L]], rows = paste(p$row, collapse = ","), n = nrow(p))))
utils::write.table(rows, f2, sep = "\t", quote = FALSE, row.names = FALSE)
cat("replay sample:", nrow(pick), "of", nrow(tasks), "tasks (", round(100 * nrow(pick) / nrow(tasks), 2), "%)\n"); print(rows[c("table", "n", "rows")])
