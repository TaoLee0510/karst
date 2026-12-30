# Recover the exact workload strata from the existing L1 timing plan.
# Keep their original frozen-format task indices and separate the timed groups
# from the group that still needs a high-memory timing.
suppressPackageStartupMessages(library(data.table))
home <- Sys.getenv("ROUND_HOME")
rc <- Sys.getenv("RC_HOME")
frozen <- file.path(rc, "data", "paper", "processed", "salehi", "alfak_inputs")
args <- commandArgs(trailingOnly = TRUE)
stopifnot(length(args) == 0L || identical(args, "upper_pilot"))

for (tag in c("x1_2", "x1_4")) {
  dir <- file.path(home, "tasks", "salehi_rate_low", tag)
  inputs <- fread(file.path(dir, "tasks_salehi.tsv"), colClasses = c(minobs = "character"))
  tasks <- fread(file.path(dir, "fit_alfak.tsv"))[, task_index := seq_len(.N) - 1L]
  deferred <- fread(file.path(dir, "fit_alfak_all_minobs5.tsv"))$index
  ranked <- inputs[tasks[index %in% deferred], on = .(task = index)]
  stopifnot(nrow(ranked) == 205L, all(ranked$method == "alfak"),
            all(ranked$design == "all"), all(ranked$minobs == "5"))
  ranked[, proxy := vapply(dataset, function(id) {
    x <- readRDS(file.path(frozen, paste0(id, ".Rds")))$x
    nrow(x) * sqrt(ncol(x))
  }, numeric(1L))]
  setorder(ranked, proxy, dataset)

  p <- fread(file.path(dir, "pilot_fit_alfak.tsv"))[design == "all" & minobs == 5L]
  strata <- split(ranked$task_index, ceiling(seq_len(nrow(ranked)) * nrow(p) / nrow(ranked)))
  pick <- vapply(strata, function(i) i[ceiling(length(i) / 2)], integer(1L))
  pick[length(pick)] <- tail(strata[[length(strata)]], 1L)
  stopifnot(nrow(p) == 3L, identical(unname(pick), p$index), identical(unname(lengths(strata)), p$represented))
  upper <- tail(strata, 1L)[[1L]]
  write <- function(i, suffix) {
    release <- tasks[task_index %in% i, .(stage, label, index)]
    stopifnot(nrow(release) == length(i), all(release$index %in% deferred))
    fwrite(release, file.path(dir, paste0("fit_alfak_all_minobs5_", suffix, ".tsv")), sep = "\t")
  }

  if (length(args)) {
    majority <- ceiling(.75 * length(upper))
    upper_plan <- data.table(index = c(upper[ceiling(majority / 2)], tail(upper, 1L)),
                             represented = c(majority, length(upper) - majority))
    path <- file.path(dir, "pilot_fit_alfak_all_minobs5_upper.tsv")
    fwrite(upper_plan, path, sep = "\t")
    write(head(upper, majority), "upper_majority")
    write(tail(upper, length(upper) - majority), "upper_tail")
    cat(tag, "upper-stratum timing indices", paste(upper_plan$index, collapse = " and "), "\n")
    next
  }

  write(unlist(head(strata, -1L), use.names = FALSE), "timed")
  write(upper, "upper")
  cat(tag, sum(head(p$represented, -1L)), "already timed and", tail(p$represented, 1L), "in the upper stratum\n")
}
