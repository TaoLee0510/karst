# Locate the planned score and noise timing rows whose exact fits are ready.
suppressPackageStartupMessages(library(data.table))
args <- commandArgs(trailingOnly = TRUE)
stopifnot(length(args) == 1L)
home <- Sys.getenv("ROUND_HOME")
inputs <- file.path(Sys.getenv("RC_HOME"), "data", "paper", "processed", "salehi", "alfak_inputs")
ids <- sort(sub("[.]Rds$", "", list.files(inputs, pattern = "[.]Rds$")))
stopifnot(length(ids) == 277L, !anyDuplicated(ids))

results <- rbindlist(lapply(c("x1_2", "x1_4"), function(tag) {
  dir <- file.path(home, "tasks", "salehi_rate_low", tag)
  fits <- fread(file.path(dir, "tasks_salehi.tsv"), colClasses = c(minobs = "character"))
  fit_root <- file.path(home, "work", "salehi_rate_grid", tag, "fits", "salehi")
  fits[, missing := vapply(seq_len(.N), function(i) {
    levels <- strsplit(minobs[i], ",", fixed = TRUE)[[1L]]
    run <- file.path(fit_root, dataset[i], design[i], method[i], paste0("minobs_", levels), "run.Rds")
    sum(!file.exists(run))
  }, integer(1L))]
  stopifnot(setequal(fits$dataset, ids))
  rbindlist(lapply(c("score", "noise"), function(stage) {
    p <- fread(file.path(dir, paste0("pilot_", stage, ".tsv")))
    jobs <- fread(file.path(dir, paste0(stage, ".tsv")))
    stopifnot(nrow(p) == 3L, sum(p$represented) == nrow(jobs),
              all(jobs$index[p$index + 1L] == p$index + 1L))
    p[, `:=`(tag = tag, stage = stage, missing_records = vapply(index, function(i) {
      use <- if (stage == "score") ids[i + 1L] else ids[(10L * i + 1L):min(length(ids), 10L * (i + 1L))]
      sum(fits[dataset %in% use, missing])
    }, integer(1L))) ]
    p
  }))
}))
fwrite(results, args[1L], sep = "\t")
print(results[, .(tag, stage, index, represented, missing_records)])
