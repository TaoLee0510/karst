# WP2, step 11: the task table of the new alfak-main fits (array, ALFAK=main).
#
#   Rscript wp2_realdata/11_fit_tasks.R
#
# Reads WP2_OUT/scores/wp2/inputs.tsv (step 10). Writes
# WP2_OUT/tasks/wp2/alfak_main_ends.tsv: one row per fit, the arguments of
# wp2_realdata/12_fit_task.R (trajectory, minobs), leaving out fits whose
# run.Rds exists.
#
# Which fits: alfak-main (alfakR 4ad82b0) on the first and the last passage
# ("ends") of every analysable Salehi trajectory of three or more passages,
# minobs 5, 10 and 20. The paper fitted every passage only; for a 2-passage
# trajectory that is the first and the last passage, so its published fit
# is the "ends" fit and is not repeated. Inputs KARST cannot analyse (step 10,
# R/coverage.R) are left out for every method, as in the paper benchmark.
source(file.path(Sys.getenv("ROUND_HOME"), "wp2_realdata", "wp2_lib.R"))
paths <- wp2_paths()
tr <- utils::read.delim(file.path(paths$scores, "inputs.tsv"), stringsAsFactors = FALSE)
# benchmark_rc (decision 5): alfak-main is fitted here for both designs; the
# published fits are no longer used. "ends": every analysable trajectory
# (2-passage ones too); "all": analysable trajectories of 3 or more passages.
ends <- tr$traj[tr$analysable_ends %in% TRUE]
all <- tr$traj[tr$analysable_all %in% TRUE & tr$passages >= 3L]
sel <- tr[tr$traj %in% union(ends, all), ]
tasks <- rbind(expand.grid(minobs = wp2_minobs, traj = ends, design = "ends", stringsAsFactors = FALSE),
               expand.grid(minobs = wp2_minobs, traj = all, design = "all", stringsAsFactors = FALSE))[
  c("traj", "minobs", "design")]
runs <- file.path(vapply(seq_len(nrow(tasks)), function(i)
  wp2_new_fit_dir(tasks$traj[i], tasks$minobs[i], paths, tasks$design[i]), character(1)), "run.Rds")
done <- file.exists(runs)
failed <- done & vapply(runs, function(f) file.exists(f) && !identical(readRDS(f)$status, "ok"), logical(1))
# RETRY_FAILED=1 (a second attempt, only when the user has decided on it):
# the failed fits, written to alfak_main_ends_retry.tsv; 12_fit_task.R must
# then run with RETRY_FAILED=1 too.
if (Sys.getenv("RETRY_FAILED") == "1") {
  wp2_write_tsv(tasks[failed, ], file.path(paths$tasks, "alfak_main_ends_retry.tsv"))
} else {
  wp2_write_tsv(tasks[!done, ], file.path(paths$tasks, "alfak_main_ends.tsv"))
}
cat(sprintf("alfak-main fits: %d trajectories (ends %d, all %d) x %d minobs = %d; done %d (failed %d); task table %d rows\n",
            nrow(sel), length(ends), length(all), length(wp2_minobs), nrow(tasks), sum(done), sum(failed),
            if (Sys.getenv("RETRY_FAILED") == "1") sum(failed) else sum(!done)))
