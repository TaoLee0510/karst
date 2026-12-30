# Build one simulator's score tasks and a weighted timing roster. Time only
# datasets for which the full set of planned fit records has arrived.
# Rscript lib/sim_score_pilots.R FIT_ROSTER TASK_TSV MODE PILOT_PLAN_TSV
suppressPackageStartupMessages(library(data.table))
args <- commandArgs(trailingOnly = TRUE)
stopifnot(length(args) == 4L)
home <- Sys.getenv("ROUND_HOME")
fit_file <- args[[1L]]
mode <- args[[3L]]
status <- system2(file.path(R.home("bin"), "Rscript"),
                  shQuote(c(rc_child_options, file.path(home, "lib", "score_tasks.R"), args[1:3])),
                  env = rc_child_env(c("lib/score_tasks.R", args[1:3])))
stopifnot(status == 0L)
tasks <- fread(args[[2L]])[, index := seq_len(.N) - 1L]
fit <- fread(fit_file)[file %in% tasks$file]
tier_levels <- c("small", "mid", "big", "huge")
stopifnot(all(fit$tier %in% tier_levels), !anyDuplicated(tasks$file))
run_paths <- file.path(fit$out_root, fit$set,
                       sprintf("%s__b%s", fit$method, vapply(fit$beta, format, character(1), scientific = TRUE)),
                       fit$dataset_id, "run.Rds")
fit[, ready := file.exists(run_paths)]
d <- fit[, .(set = set[1L], tier = max(match(tier, tier_levels)), observed = sum(ready), fits = .N),
         by = file]
d <- d[tasks, on = "file"]
stopifnot(nrow(d) == nrow(tasks), !anyNA(d$fits))
setorder(d, set, tier, fits, file)
plan <- d[, {
  ready <- .SD[observed == fits]
  n <- max(1L, ceiling(.N * 0.01))
  if (!nrow(ready)) stop("no completed fit roster in stratum ", set[1L], "/", tier[1L])
  at <- pmax(1L, ceiling(seq_len(min(n, nrow(ready))) * nrow(ready) / min(n, nrow(ready))))
  .(index = ready$index[at], represented = .N / length(at), tasks_in_stratum = .N,
    available_for_timing = nrow(ready))
}, by = .(set, tier)]
plan[, array_tasks := nrow(tasks)]
stopifnot(!anyDuplicated(plan$index), abs(sum(plan$represented) - nrow(tasks)) < 1e-6)
setcolorder(plan, c("index", "represented", "array_tasks"))
dir.create(dirname(args[[4L]]), recursive = TRUE, showWarnings = FALSE)
fwrite(plan, args[[4L]], sep = "\t")
print(plan[, .(pilots = .N, tasks = sum(represented), available_for_timing = max(available_for_timing)),
           by = .(set, tier)])
