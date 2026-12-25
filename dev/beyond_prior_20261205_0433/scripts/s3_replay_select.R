# The 2% replay after the arrays: a seeded sample of the tasks of each array, stratified by configuration (at least
# one task per configuration), written as a row list per array for
#   bash hpc/s3_submit.sh ARRAY --batch B --replay post/NAME --array <rows>
# and compared with `Rscript scripts/s3_replay_compare.R post <replay folder>`.
#   Rscript scripts/bp_replay_select.R [fraction = 0.02] [seed = 20261205]
# Writes results/step3/dev/replay/post_rows.tsv (array, rows as a comma list, n) and post_sample.tsv (one task per line).
script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
study <- normalizePath(file.path(dirname(script), ".."))
args <- commandArgs(TRUE)
fraction <- if (length(args) >= 1L) as.numeric(args[[1L]]) else 0.02
seed <- if (length(args) >= 2L) as.integer(args[[2L]]) else 20261205L
tasks <- utils::read.delim(file.path(study, "results", "step3", "dev", "tasks.tsv"), stringsAsFactors = FALSE)
set.seed(seed, kind = "Mersenne-Twister", sample.kind = "Rejection")
pick <- do.call(rbind, lapply(split(tasks, paste(tasks$table, tasks$config)), function(t) {
  n <- max(1L, ceiling(fraction * nrow(t)))
  t[sample.int(nrow(t), min(n, nrow(t))), c("array", "batch", "table", "row", "task_id", "config", "output")]
}))
pick <- pick[order(match(pick$array, unique(tasks$array)), pick$row), ]
dir.create(file.path(study, "results", "step3", "dev", "replay"), showWarnings = FALSE)
f1 <- file.path(study, "results", "step3", "dev", "replay", "post_sample.tsv"); f2 <- file.path(study, "results", "step3", "dev", "replay", "post_rows.tsv")
if (file.exists(f1) || file.exists(f2)) stop("The replay sample exists (never overwritten).", call. = FALSE)
utils::write.table(pick, f1, sep = "\t", quote = FALSE, row.names = FALSE)
rows <- do.call(rbind, lapply(split(pick, pick$table), function(p) data.frame(array = p$array[[1L]], batch = p$batch[[1L]], table = p$table[[1L]], rows = paste(p$row, collapse = ","), n = nrow(p))))
utils::write.table(rows, f2, sep = "\t", quote = FALSE, row.names = FALSE)
cat("replay sample:", nrow(pick), "of", nrow(tasks), "tasks (", round(100 * nrow(pick) / nrow(tasks), 2), "%)\n"); print(rows[c("table", "n")])
