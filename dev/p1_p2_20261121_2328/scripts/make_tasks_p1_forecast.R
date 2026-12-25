# Task table of P1 step 3 (forecasts), after the fits.
#   Rscript scripts/make_tasks_p1_forecast.R     (run in the run folder; needs p1/fit_summary.tsv)
# Per instance with a scorable target in the main or long window: K and N at
# F 1 and 16 when the KARST fit is ok, A at F 1 when alfak on E is ok; seeds 1-10.
inst <- utils::read.delim("p1/inventory/instances.tsv", stringsAsFactors = FALSE)
fs <- utils::read.delim("p1/fit_summary.tsv", stringsAsFactors = FALSE)
inst <- inst[inst$n_main_targets + inst$n_long_targets > 0, ]
kok <- fs$id[fs$status_K == "ok"]; aok <- fs$id[fs$status_A == "ok"]
rows <- list()
for (id in sort(inst$instance_id)) {
  m <- character(0); f <- character(0)
  if (id %in% kok) { m <- c(m, "K", "N", "K", "N"); f <- c(f, "1", "1", "16", "16") }
  if (id %in% aok) { m <- c(m, "A"); f <- c(f, "1") }
  if (!length(m)) next
  rows[[id]] <- expand.grid(seed = 1:10, k = seq_along(m))
  rows[[id]] <- data.frame(instance_id = id, method = m[rows[[id]]$k], F = f[rows[[id]]$k], seed = rows[[id]]$seed,
                           stringsAsFactors = FALSE)
}
tasks <- do.call(rbind, rows)
tasks <- tasks[order(tasks$method, tasks$F, tasks$instance_id, tasks$seed), ]
utils::write.table(tasks, "tasks/p1_forecast.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
utils::write.table(data.frame(instance_id = sort(inst$instance_id)), "tasks/p1_collect.tsv", sep = "\t",
                   quote = FALSE, row.names = FALSE)
cat("forecast tasks:", nrow(tasks), "\n"); print(table(tasks$method, tasks$F))
cat("collect tasks:", nrow(inst), "\n")
