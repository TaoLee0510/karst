# History check instances: the three historical confirmation-group instances
# (one each of SA906, SA532, SA1035) with the smallest E among those scored
# in the extend evaluation (karst, ext, F 1).
#   Rscript scripts/make_tasks_p1_hist.R   (run in the run folder)
ev <- readRDS("../results/realdata/extend/evaluation.rds")$rows
ev <- ev[ev$method == "karst" & ev$list == "ext" & ev$F == 1 & ev$group == "confirm", ]
fs <- utils::read.delim("p1/fit_summary.tsv", stringsAsFactors = FALSE)
tr <- utils::read.delim("p1/inventory/trajectories.tsv", stringsAsFactors = FALSE)
c1 <- fs[fs$id %in% ev$id & fs$status_K == "ok", c("id", "n_E")]
c1$source <- tr$source[match(c1$id, tr$id)]
pick <- unlist(lapply(c("SA906", "SA532", "SA1035"), function(s) { x <- c1[c1$source == s, ]; x$id[which.min(x$n_E)] }))
utils::write.table(data.frame(instance_id = pick), "tasks/p1_hist_exact.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
print(c1[c1$id %in% pick, ])
