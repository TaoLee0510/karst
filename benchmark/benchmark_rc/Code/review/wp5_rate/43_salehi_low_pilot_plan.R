# Stratify L1 fit timings by time-point design and frequent threshold, then
# by the observed number of karyotypes and window length.
suppressPackageStartupMessages(library(data.table))
home <- Sys.getenv("ROUND_HOME")
rc <- Sys.getenv("RC_HOME")
root <- file.path(home, "tasks", "salehi_rate_low")
frozen <- file.path(rc, "data", "paper", "processed", "salehi", "alfak_inputs")
for (tag in c("x1_2", "x1_4")) {
  dir <- file.path(root, tag)
  truth <- fread(file.path(dir, "tasks_salehi.tsv"), colClasses = c(minobs = "character"))
  input <- unique(truth$dataset)
  info <- rbindlist(lapply(input, function(i) {
    x <- readRDS(file.path(frozen, paste0(i, ".Rds")))$x
    data.table(dataset = i, rows = nrow(x), time_points = ncol(x))
  }))
  stopifnot(nrow(info) == length(input), !anyNA(info$rows))
  for (method in c("karst", "alfak")) {
    task <- fread(file.path(dir, paste0("fit_", method, ".tsv")))[, task_index := seq_len(.N) - 1L]
    link <- truth[task, on = .(task = index)]
    link <- info[link, on = "dataset"]
    stopifnot(nrow(link) == nrow(task), !anyNA(link$rows))
    link[, proxy := rows * fifelse(design == "ends", sqrt(2), sqrt(time_points))]
    setorder(link, design, minobs, proxy, dataset)
    plan <- link[, {
      sizes <- min(.N, max(2L, ceiling(.N * .01)))
      strata <- split(task_index, ceiling(seq_len(.N) * sizes / .N))
      idx <- vapply(strata, function(x) x[ceiling(length(x) / 2)], integer(1))
      idx[sizes] <- tail(tail(strata, 1L)[[1L]], 1L)
      .(index = idx, represented = lengths(strata))
    }, by = .(design, minobs)]
    plan[, array_tasks := nrow(task)]
    stopifnot(!anyDuplicated(plan$index), sum(plan$represented) == nrow(task))
    fwrite(plan[, .(index, represented, array_tasks, design, minobs)],
           file.path(dir, paste0("pilot_fit_", method, ".tsv")), sep = "\t")
    cat(tag, method, nrow(plan), "pilot rows for", nrow(task), "array tasks\n")
  }
  ids <- sub("[.]Rds$", "", list.files(frozen, pattern = "[.]Rds$"))
  cells <- info[match(ids, dataset)]
  stopifnot(nrow(cells) == 277L, identical(cells$dataset, ids))
  cells[, `:=`(index = seq_len(.N) - 1L, proxy = rows ^ 2 * time_points)]
  for (stage in c("score", "noise")) {
    workload <- if (stage == "score") cells[, .(index, proxy)] else
      cells[, .(proxy = sum(proxy)), by = .(index = index %/% 10L)]
    stopifnot(nrow(workload) == nrow(fread(file.path(dir, paste0(stage, ".tsv")))))
    setorder(workload, proxy, index)
    strata <- split(workload$index, ceiling(seq_len(nrow(workload)) * 3 / nrow(workload)))
    rows <- vapply(strata, function(x) x[ceiling(length(x) / 2)], integer(1))
    rows[3L] <- tail(strata[[3L]], 1L)
    fwrite(data.table(index = rows, represented = lengths(strata), array_tasks = nrow(workload)),
           file.path(dir, paste0("pilot_", stage, ".tsv")), sep = "\t")
  }
}
