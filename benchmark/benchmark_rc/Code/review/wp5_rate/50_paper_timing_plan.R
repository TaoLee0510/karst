# Select matched paper-design pilot inputs for fitting and forecasting.
# Rscript wp5_rate/50_paper_timing_plan.R EXTRA_PILOT_DATASETS_ROOT OUTPUT_DIR
suppressPackageStartupMessages(library(data.table))
args <- commandArgs(trailingOnly = TRUE)
stopifnot(length(args) == 2L)
home <- Sys.getenv("ROUND_HOME")
out <- normalizePath(args[[2L]], mustWork = FALSE)
dir.create(out, recursive = TRUE, showWarnings = FALSE)
expected <- fread(file.path(home, "data", "sim", "design", "low_rate", "datasets.tsv"))[set == "U3lowPaper"]
expected[, `:=`(ends = grepl("_ends", design), salehi_depth = endsWith(design, "-salehi"))]
key <- c("rate_condition", "ends", "salehi_depth")
size <- expected[, .(planned = .N), by = key]
stopifnot(nrow(expected) == 500L, nrow(size) == 8L, !anyDuplicated(expected$dataset_id))

roots <- c(file.path(home, "data", "sim"), args[[1L]])
files <- unlist(lapply(roots, function(root) list.files(file.path(root, "abm_alfak", "datasets", "index"),
                                                         pattern = "__r[56][.]tsv$", full.names = TRUE)))
available <- rbindlist(lapply(files, fread), fill = TRUE)[status == "ok" & dataset_id %in% expected$dataset_id]
stopifnot(!anyDuplicated(available$dataset_id), all(file.exists(file.path(home, available$file))))
candidates <- expected[available[, .(dataset_id, file, n_timepoints, karyotypes_observed, span_days)], on = "dataset_id"]
candidates <- size[candidates, on = key]
candidates[, proxy := karyotypes_observed * sqrt(n_timepoints) * (1 + log1p(span_days) / 10)]
setorder(candidates, proxy, dataset_id)
pick <- candidates[, {
  stopifnot(.N >= 2L, all(is.finite(proxy)))
  middle <- min(.N - 1L, ceiling(.N * .75))
  at <- c(ceiling(middle / 2), .N)
  x <- .SD[at]
  x[, represented := planned * c(.75, .25)]
  x
}, by = key]
stopifnot(nrow(pick) == 16L, sum(pick$represented) == 500, !anyDuplicated(pick$dataset_id))

fit <- rbindlist(lapply(c("karst", "alfak_dev"), function(m) {
  z <- copy(pick)
  z[, `:=`(method = m, out_root = file.path(out, "fits"), minobs = 10L)]
  z[, tier := if (m == "karst") fifelse(ends, "small", "mid") else fifelse(ends, "big", "huge")]
  rbind(copy(z)[, `:=`(fit_beta = "true", beta = ifelse(rate_condition == "r5", 2.5e-5, 1.25e-5))],
        z[, `:=`(fit_beta = "5e-5", beta = 5e-5)])
}))
fit[, index := seq_len(.N) - 1L]
fit[, mem_gb := fcase(method == "karst", 16L, ends, 64L, default = 128L)]
fit[, array_tasks := sum(represented), by = .(method, tier)]
write <- function(x, name) fwrite(x, file.path(out, paste0(name, ".tsv")), sep = "\t")
write(fit[, .(file, method, fit_beta, minobs, out_root)], "fit_tasks")
write(fit[, .(index, represented, array_tasks, method, tier, mem_gb, rate_condition, proxy)], "fit_timing_plan")
roster <- file.path(out, "fit_roster.tsv")
fwrite(fit[, .(file, set, dataset_id, method, beta, minobs, out_root, tier)], roster, sep = "\t")
forecast <- pick[ends == TRUE, .(file, represented, salehi_depth, rate_condition, proxy)]
forecast[, index := seq_len(.N) - 1L]
write(forecast[, .(file, roster = roster)], "forecast_tasks")
write(forecast[, .(index, represented, array_tasks = sum(represented), salehi_depth, rate_condition, proxy)], "forecast_timing_plan")
print(fit[, .(timing_cases = .N, future_tasks = sum(represented)), by = .(method, tier, mem_gb)])
cat(nrow(forecast), "forecast timings for", sum(forecast$represented), "planned ends designs\n")
