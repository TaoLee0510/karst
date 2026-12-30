# Represent each frozen held-out scenario proportionally, including its high
# karyotype-count end, to estimate the allocated time for each L2 array.
suppressPackageStartupMessages(library(data.table))
home <- Sys.getenv("ROUND_HOME")
rc <- Sys.getenv("RC_HOME")
index <- fread(file.path(rc, "data", "own_benchmark", "dataset_index_heldout.csv"),
               select = c("dataset_id", "scenario", "n_karyotypes"))
stopifnot(!anyDuplicated(index$dataset_id))
files <- list.files(file.path(home, "tasks", "own_rate_low"), full.names = TRUE,
                    pattern = "^(karst|alfak_dev)_x1_[24][.]tsv$")
stopifnot(length(files) == 4L)
for (file in files) {
  tasks <- fread(file)[, index := seq_len(.N) - 1L]
  d <- index[tasks, on = "dataset_id"]
  stopifnot(nrow(d) == nrow(tasks), !anyNA(d$n_karyotypes), !anyNA(d$scenario))
  setorder(d, scenario, n_karyotypes, dataset_id)
  plan <- d[, {
    strata <- min(.N, ceiling(.N * .01))
    g <- ceiling(seq_len(.N) * strata / .N)
    n <- tabulate(g, strata)
    representative <- vapply(seq_len(strata), function(j) {
      rows <- index[g == j]
      if (j == strata) tail(rows, 1L) else rows[ceiling(length(rows) / 2)]
    }, integer(1))
    .(index = representative, represented = n)
  }, by = scenario]
  plan[, array_tasks := nrow(tasks)]
  stopifnot(!anyDuplicated(plan$index), sum(plan$represented) == nrow(tasks))
  out <- file.path(dirname(file), paste0("pilot_", basename(file)))
  fwrite(plan[, .(index, represented, array_tasks, scenario)], out, sep = "\t")
  cat(basename(file), nrow(plan), "pilot tasks for", nrow(tasks), "production tasks\n")
}
