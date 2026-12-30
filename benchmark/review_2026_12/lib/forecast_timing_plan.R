# Refine the simulator forecast timings by work done, retaining the timed rows.
# Rscript lib/forecast_timing_plan.R TASKS PREVIOUS_PLAN OUTPUT
suppressPackageStartupMessages(library(data.table))
args <- commandArgs(trailingOnly = TRUE)
stopifnot(length(args) == 3L)
task <- fread(args[[1L]])[, index := seq_len(.N) - 1L]
old <- fread(args[[2L]])
fit <- fread(unique(task$roster))[file %in% task$file]
tiers <- c("small", "mid", "big", "huge")
run_path <- file.path(fit$out_root, fit$set,
                     sprintf("%s__b%s", fit$method, vapply(fit$beta, format, character(1), scientific = TRUE)),
                     fit$dataset_id, "run.Rds")
fit[, ready := file.exists(run_path)]
model <- fit[, .(set = set[1L], tier = max(match(tier, tiers)),
                ready = all(ready), design = sub("^.*__", "", dataset_id[1L])), by = file]
d <- model[task, on = "file"]
stopifnot(nrow(d) == nrow(task), all(d$set %in% c("U0", "U1")), !anyNA(d$tier),
          !anyDuplicated(old$index), all(old$index %in% d$index))
d[, workload := fcase(
  set == "U0" & startsWith(design, "O-long_"), "U0 no later record",
  set == "U0" & startsWith(design, "O-"), "U0 late forecasts",
  set == "U0" & grepl("^P-w[48]_ends$", design), "U0 early forecasts and between",
  set == "U0", "U0 early forecasts",
  grepl("-[NC]2$", design), "U1 forecasts and between",
  default = "U1 forecasts")]
setorder(d, workload, tier, file)
out <- d[, {
  retained <- index[index %in% old$index]
  candidates <- index[ready & !index %in% retained]
  minimum <- if (workload[1L] == "U0 no later record") 1L else min(.N, max(2L, as.integer(ceiling(.N * .01))))
  remaining <- min(length(candidates), max(0L, minimum - length(retained)))
  selected <- c(retained, if (remaining > 0L)
      candidates[pmax(1L, ceiling((seq_len(remaining) - .5) * length(candidates) / remaining))])
  if (!length(selected)) {
    .(index = NA_integer_, represented = as.numeric(.N), available_for_timing = sum(ready), min_planned = minimum)
  } else {
    .(index = selected, represented = .N / length(selected), available_for_timing = sum(ready), min_planned = minimum)
  }
}, by = .(workload, tier)]
out[, `:=`(array_tasks = nrow(d), retained = index %in% old$index)]
setcolorder(out, c("index", "represented", "array_tasks"))
stopifnot(!anyDuplicated(out$index[!is.na(out$index)]), abs(sum(out$represented) - nrow(d)) < 1e-6)
print(out[, .(timings = sum(!is.na(index)), minimum = min_planned[1L],
             tasks = sum(represented), ready_inputs = available_for_timing[1L]), by = .(workload, tier)])
if (anyNA(out$index)) stop("forecast timing strata without a completed fit roster")
fwrite(out, args[[3L]], sep = "\t")
