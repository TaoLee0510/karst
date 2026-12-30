# Collect WP6 denominators and report landscape-weighted accuracy of calls.
# Rscript wp6_uncertainty/30_collect.R COMPLETE_TASK_TABLE [MORE_TASK_TABLES...]
suppressPackageStartupMessages(library(data.table))
args <- commandArgs(trailingOnly = TRUE)
stopifnot(length(args) > 0L)
home <- Sys.getenv("ROUND_HOME")
task <- rbindlist(lapply(args, fread))
id <- sub("[.]rds$", "", basename(task$file))
set <- vapply(strsplit(id, "__", fixed = TRUE), `[`, character(1), 2L)
stopifnot(!anyDuplicated(id), all(set %in% c("U0", "U2", "U4")))
root <- file.path(home, "scores", "wp6", "rows")
files <- file.path(root, set, paste0(id, ".rds"))
if (any(!file.exists(files))) stop(sum(!file.exists(files)), " missing WP6 records")
rows <- lapply(files, readRDS)
out <- file.path(home, "tables", "wp6")
dir.create(out, recursive = TRUE, showWarnings = FALSE)
measure <- rbindlist(lapply(rows, `[[`, "measures"), fill = TRUE)
zero <- rbindlist(lapply(rows, `[[`, "zero_counts"))
fit <- rbindlist(lapply(rows, `[[`, "fits"))
fwrite(measure, file.path(out, "contrast_counts_by_fit.tsv"), sep = "\t", na = "NA")
fwrite(fit, file.path(out, "fit_status.tsv"), sep = "\t", na = "NA")
fwrite(zero, file.path(out, "zero_counts_by_fit.tsv"), sep = "\t", na = "NA")

nums <- c("evaluated", "covered", "exact_zero", "false_exact", "near_zero", "false_near", "informative", "direction",
          "called", "right_call", "n_ge002", "called_ge002", "n_ge005", "called_ge005", "n_ge010", "called_ge010",
          "true_reversal", "predicted_reversal", "detected", "false_reversal", "brier_sum")
sum_na <- function(x) if (all(is.na(x))) NA_real_ else sum(as.numeric(x), na.rm = TRUE)
mean_na <- function(x) if (all(is.na(x))) NA_real_ else mean(x, na.rm = TRUE)
group <- c("set", "family", "simulator", "method", "design", "draw_mode", "scale", "contrast", "level", "domain")
if (nrow(measure)) {
  for (m in setdiff(nums, names(measure))) measure[, (m) := NA_real_]
  z <- measure[, lapply(.SD, sum_na), by = c(group, "landscape_id"), .SDcols = nums]
  rate <- function(n, d) ifelse(d > 0, n / d, NA_real_)
  z[, `:=`(coverage = rate(covered, evaluated), false_positive_exact = rate(false_exact, exact_zero),
            false_positive_near = rate(false_near, near_zero), direction_accuracy = rate(direction, informative),
            direction_among_calls = rate(right_call, called), power002 = rate(called_ge002, n_ge002),
            power005 = rate(called_ge005, n_ge005), power010 = rate(called_ge010, n_ge010),
            reversal_sensitivity = rate(detected, true_reversal), reversal_false_positive = rate(false_reversal, evaluated - true_reversal),
            brier = rate(brier_sum, evaluated))]
  counts <- z[, c(list(landscapes = .N), lapply(.SD, sum_na)), by = group, .SDcols = nums]
  err <- z[, lapply(.SD, mean_na), by = group,
           .SDcols = c("coverage", "false_positive_exact", "false_positive_near", "direction_accuracy", "direction_among_calls",
                       "power002", "power005", "power010", "reversal_sensitivity", "reversal_false_positive", "brier")]
  fwrite(merge(counts, err, by = group), file.path(out, "contrast_summary.tsv"), sep = "\t", na = "NA")
}
if (nrow(zero)) {
  zero[, turnover := cut(turnover_per_30d, c(-Inf, 0.05, 0.2, Inf), labels = c("<=0.05", "0.05 to 0.2", ">0.2"))]
  zero <- zero[, .(landscapes = uniqueN(landscape_id), events = sum(events), true_deficit = sum(true_deficit),
                   share_true_deficit = sum(true_deficit) / sum(events)), by = .(set, simulator, family, method, observed, domain, turnover)]
  fwrite(zero, file.path(out, "zero_count_summary.tsv"), sep = "\t", na = "NA")
}
cat(nrow(fit), "fit records and", nrow(measure), "contrast-count rows\n")
