# Summarise available fits, sister transfers, and T2 well-pair references.
# Score tables contain aggregates, with no per-cell records or clone labels.
suppressPackageStartupMessages(library(data.table))
home <- Sys.getenv("ROUND_HOME")
source(file.path(home, "wp3_curtis", "pilot_lib.R"))
source(file.path(home, "wp2_realdata", "wp2_lib.R"))
wp2_source_paper()
out <- file.path(home, "tables", "wp3", "pilot")
task_dir <- file.path(home, "tasks", "curtis_pilot")
fit_inputs <- rbindlist(lapply(file.path(task_dir, paste0("fit_", curtis_methods, ".tsv")), fread))
stopifnot(nrow(fit_inputs) == 108L)
fit_inputs[, `:=`(status = NA_character_, method_error = NA_character_, seconds = NA_real_, n_k = NA_integer_)]
maps <- list()
for (i in seq_len(nrow(fit_inputs))) {
  t <- fit_inputs[i]
  dir <- curtis_fit_dir(t$culture, t$version, t$method, t$minobs)
  run_path <- file.path(dir, "run.Rds")
  if (!file.exists(run_path)) stop("missing fit record: ", dir)
  run <- readRDS(run_path)
  landscape <- file.path(dir, paste0("minobs_", t$minobs), "landscape.Rds")
  fit_inputs[i, `:=`(status = run$status, seconds = run$seconds, method_error = gsub("[\t\r\n]", " ", run$message))]
  if (identical(run$status, "ok") && file.exists(landscape)) {
    x <- readRDS(landscape)
    fit_inputs[i, n_k := nrow(x)]
    maps[[paste(t$culture, t$version, t$method, t$minobs)]] <- x
  }
}
fwrite(fit_inputs, file.path(out, "fit_status.tsv"), sep = "\t", na = "NA")

forecasts <- file.path(home, "scores", "wp3", "pilot", "forecasts")
names_out <- fit_inputs[, sprintf("%s__%s__%s__m%d.rds", culture, version, method, minobs)]
paths <- file.path(forecasts, names_out)
if (any(!file.exists(paths))) stop(sum(!file.exists(paths)), " Curtis forecast tasks have no result records")
rep <- rbindlist(lapply(paths, function(f) readRDS(f)$rows))
fwrite(rep, file.path(out, "forecasts.tsv"), sep = "\t", na = "NA")
metrics <- c("log_score", "w1", "angle")
key <- c("source", "target", "version", "method", "minobs", "transfer")
long <- melt(rep[, c(key, "arm", "status", metrics), with = FALSE], id.vars = c(key, "arm", "status"),
             variable.name = "metric", value.name = "value")
aligned <- dcast(long, source + target + version + method + minobs + transfer + metric ~ arm, value.var = "value")
aligned[, complete_methods := sum(is.finite(fitted)), by = .(source, target, transfer, version, minobs, metric)]
aligned[, `:=`(gain_persistence = fitted - get("no change"), gain_neutral = fitted - get("neutral spread"))]
fwrite(aligned, file.path(out, "paired_forecasts.tsv"), sep = "\t", na = "NA")
middle <- function(x) if (any(is.finite(x))) stats::median(x[is.finite(x)]) else NA_real_
summarise <- function(d, view) {
  x <- d[, .(attempted = .N, fitted = sum(is.finite(fitted)), with_persistence = sum(is.finite(gain_persistence)),
             with_neutral = sum(is.finite(gain_neutral)), median_fitted = middle(fitted),
             median_difference_persistence = middle(gain_persistence), median_difference_neutral = middle(gain_neutral)),
         by = .(version, method, minobs, transfer, metric)]
  x[, comparison_set := view]
  x
}
summary <- rbind(summarise(aligned, "all attempted"), summarise(aligned[complete_methods == length(curtis_methods)], "all three methods"))
fwrite(summary, file.path(out, "forecast_summary.tsv"), sep = "\t", na = "NA")

comparison <- unique(fit_inputs[, .(culture, method, minobs)])
sensitivity <- rbindlist(lapply(seq_len(nrow(comparison)), function(i) {
  t <- comparison[i]
  x <- maps[[paste(t$culture, "own09", t$method, t$minobs)]]
  rbindlist(lapply(c("clone", "own05"), function(v) {
    y <- maps[[paste(t$culture, v, t$method, t$minobs)]]
    v1 <- if (!is.null(x)) stats::setNames(x$mean, x$k) else numeric()
    v2 <- if (!is.null(y)) stats::setNames(y$mean, y$k) else numeric()
    common <- intersect(names(v1)[is.finite(v1)], names(v2)[is.finite(v2)])
    delta <- v2[common] - v1[common]
    cbind(t, versus = v, landscape_own09 = length(v1), landscape_other = length(v2), common_karyotypes = length(common),
          median_absolute_difference = middle(abs(delta)),
          centred_rmse = if (length(delta) >= 2L) sqrt(mean((delta - mean(delta))^2)) else NA_real_,
          rank_correlation = if (length(delta) >= 3L) suppressWarnings(stats::cor(v1[common], v2[common], method = "spearman")) else NA_real_)
  }))
}))
fwrite(sensitivity, file.path(out, "calling_sensitivity_landscape.tsv"), sep = "\t", na = "NA")

noise <- rbindlist(lapply(curtis_versions, function(version) {
  file <- file.path(curtis_inputs(), paste0("D2C2_R2__", version, "__T2_wells.tsv"))
  wells <- as.matrix(utils::read.delim(file, check.names = FALSE, row.names = "karyotype"))
  stopifnot(ncol(wells) == 6L, all(colSums(wells) > 0))
  k <- wp2_s2m(rownames(wells))
  rbindlist(utils::combn(seq_len(ncol(wells)), 2L, simplify = FALSE, FUN = function(idx) {
    a <- wells[, idx[1L]]; b <- wells[, idx[2L]]
    data.frame(version = version, well1 = idx[1L], well2 = idx[2L], cells1 = sum(a), cells2 = sum(b),
               w1 = wp2_wasserstein(k, a, b), tvd = 0.5 * sum(abs(a / sum(a) - b / sum(b))))
  }))
}))
fwrite(noise, file.path(out, "r2_t2_well_noise.tsv"), sep = "\t", na = "NA")
print(summary[minobs == 10L & version != "own05" & comparison_set == "all three methods"])
