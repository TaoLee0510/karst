# Task tables of P1 step 2 (fits and alfak on E): one row per trajectory of
# the inventory (the 155 with descendants), sorted by id.
#   Rscript scripts/make_tasks_p1_fit.R      (run in the run folder)
tr <- utils::read.delim("p1/inventory/trajectories.tsv", stringsAsFactors = FALSE)
ids <- sort(tr$id)
stopifnot(length(ids) == 155L, !anyDuplicated(ids))
dir.create("tasks", showWarnings = FALSE)
utils::write.table(data.frame(id = ids), "tasks/p1_fit.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
# single-case regression first: the smallest last time point of SA1035
one <- tr[tr$source == "SA1035", ]
one <- one$id[order(one$cells_first + one$cells_last)][1]
utils::write.table(data.frame(id = one), "tasks/p1_fit_single.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
cat("p1_fit:", length(ids), " single:", one, "\n")
