# Compact summaries for L3a and L3b. Estimates weight simulation landscapes
# equally. The L3b forecast ranks use the original Fig. 2d definitions.
suppressPackageStartupMessages(library(data.table))
args <- commandArgs(trailingOnly = TRUE)
stopifnot(length(args) >= 1L, args[[1L]] %in% c("core", "paper", "forecast_tasks"))
home <- Sys.getenv("ROUND_HOME")
mode <- args[[1L]]
base <- file.path(home, "scores", "wp5")
landscape_root <- file.path(base, "low_sim_landscapes")
paper_root <- file.path(base, "low_paper")
output <- file.path(base, "low_sim_summary")
dir.create(output, recursive = TRUE, showWarnings = FALSE)
write <- function(x, name) fwrite(x, file.path(output, paste0(name, ".tsv")), sep = "\t", na = "NA")
mean_na <- function(v) if (any(is.finite(v))) mean(v[is.finite(v)]) else NA_real_
median_na <- function(v) if (any(is.finite(v))) stats::median(v[is.finite(v)]) else NA_real_

if (mode == "forecast_tasks") {
  stopifnot(length(args) == 3L)
  r <- fread(args[[2L]])
  tasks <- unique(r[set == "U3lowPaper" &
                      grepl("__P-w[248]_ends(-salehi)?[.]rds$", basename(file)), .(file)])
  stopifnot(nrow(tasks) > 0L, nrow(tasks) <= 300L, !anyDuplicated(tasks$file))
  tasks[, roster := args[[2L]]]
  fwrite(tasks, args[[3L]], sep = "\t")
  cat(nrow(tasks), "paper-design forecast tasks\n")
  quit(save = "no")
}

if (mode == "core") {
  files <- file.path(landscape_root, sprintf("common_%s_U3.tsv", c("abm_karst", "abm_alfak")))
  d <- rbindlist(lapply(files, fread))
  stopifnot(all(d$true_beta %in% c(2.5e-5, 1.25e-5)))
  d <- d[truth == "positive" & stratum %in% paste0("d", 0:2)]
  d[, error_ratio := fifelse(rmse_zero > 0, rmse / rmse_zero, NA_real_)]
  d[, `:=`(true_multiple = true_beta / 5e-5, fit_multiple = fit_beta / 5e-5)]
  pair_keys <- c("dataset_id", "landscape_id", "simulator", "design", "method", "stratum", "true_multiple")
  f <- d[fit_multiple == 1, c(pair_keys, "error_ratio", "fit_status"), with = FALSE]
  t <- d[fit_multiple == true_multiple, c(pair_keys, "error_ratio", "fit_status"), with = FALSE]
  pairs <- merge(f, t, by = pair_keys, suffixes = c("_default", "_true"))
  stopifnot(nrow(pairs) * 2L == nrow(d))
  summary <- pairs[, .(landscapes = uniqueN(landscape_id),
                       paired = sum(is.finite(error_ratio_true) & is.finite(error_ratio_default)),
                       success_default = sum(fit_status_default == "ok"), success_true = sum(fit_status_true == "ok"),
                       mean_ratio_default = mean_na(error_ratio_default), mean_ratio_true = mean_na(error_ratio_true),
                       mean_delta = mean_na(error_ratio_true - error_ratio_default)),
                   by = .(simulator, design, method, stratum, true_multiple)]
  write(summary, "low_core")
  quit(save = "no")
}

stopifnot(length(args) == 2L)
accuracy <- fread(file.path(landscape_root, "paper_abm_alfak_U3lowPaper.tsv"))
stopifnot(all(accuracy$true_beta %in% c(2.5e-5, 1.25e-5)))
accuracy[, `:=`(true_multiple = true_beta / 5e-5, fit_multiple = fit_beta / 5e-5,
                 depth = fifelse(endsWith(design, "-salehi"), "Salehi depth", "1,000 cells"))]
a <- melt(accuracy, id.vars = c("landscape_id", "true_multiple", "fit_multiple", "method", "design", "depth"),
          measure.vars = c("r", "rfq", "rnn", "rd2"), variable.name = "metric", value.name = "value")
quant <- function(v, q) if (any(is.finite(v))) stats::quantile(v[is.finite(v)], q, names = FALSE) else NA_real_
av <- a[, .(attempted = .N, scored = sum(is.finite(value)), landscapes = uniqueN(landscape_id),
            median = median_na(value), low = quant(value, .1), high = quant(value, .9)),
        by = .(true_multiple, fit_multiple, method, design, depth, metric)]
eligible <- accuracy[grepl("^P-w[248]_ends", design),
                     .(all_methods = all(landscape_available) && .N == 2L), by = .(dataset_id, fit_multiple)]
ap <- melt(accuracy[eligible[all_methods == TRUE], on = .(dataset_id, fit_multiple)],
           id.vars = c("landscape_id", "true_multiple", "fit_multiple", "method", "depth"),
           measure.vars = c("r", "rfq", "rnn", "rd2"), variable.name = "metric", value.name = "value")
pooled <- ap[, .(attempted = .N, scored = sum(is.finite(value)), landscapes = uniqueN(landscape_id),
                 median = median_na(value), low = quant(value, .1), high = quant(value, .9)),
             by = .(true_multiple, fit_multiple, method, depth, metric)]
av <- rbind(av, pooled[, design := "ends pooled"], use.names = TRUE)
write(av, "paper_accuracy")

task <- fread(args[[2L]])
ids <- sub("[.]rds$", "", basename(task$file))
files <- file.path(paper_root, "forecasts", paste0(ids, ".rds"))
stopifnot(!anyDuplicated(ids), all(file.exists(files)))
records <- lapply(files, readRDS)
d <- rbindlist(lapply(records, `[[`, "rows"))
stopifnot(nrow(d) > 0L, all(d$dataset_id %in% ids))
write(rbindlist(lapply(seq_along(records), function(i) {
  row <- records[[i]]$rows
  deterministic <- records[[i]]$deterministic
  data.table(dataset_id = ids[i], forecast_rows = nrow(row),
             forecast_scores = sum(is.finite(row$predicted_step)),
             deterministic_rows = nrow(deterministic),
             deterministic_scores = sum(is.finite(deterministic$w1)))
})), "paper_forecast_status")
be <- c("karst", "alfak_dev", "truth", "truth_fixed")
keys <- c("dataset_id", "landscape_id", "true_multiple", "fit_multiple", "design", "depth", "passage_ahead", "horizon",
          "observed_matched", "observed_1000", "noise_matched", "noise_1000")
z <- dcast(d[arm %in% be, c(keys, "arm", "predicted_step"), with = FALSE], paste(paste(keys, collapse = " + "), "~ arm"),
           value.var = "predicted_step")
z[, near15 := passage_ahead == passage_ahead[which.min(abs(horizon - 15))], by = .(dataset_id, fit_multiple)]
z <- z[stats::complete.cases(z[, ..be])]
correlation <- function(y, x, control = NULL) {
  ok <- is.finite(y) & is.finite(x)
  if (!is.null(control)) ok <- ok & is.finite(control)
  if (sum(ok) < 3L) return(NA_real_)
  if (is.null(control)) return(suppressWarnings(stats::cor(y[ok], x[ok], method = "spearman")))
  zn <- rank(control[ok])
  suppressWarnings(stats::cor(stats::lm.fit(cbind(1, zn), rank(y[ok]))$residuals,
                              stats::lm.fit(cbind(1, zn), rank(x[ok]))$residuals))
}
spearman_by <- function(x) {
  rbindlist(lapply(c("matched", "1000"), function(observed) {
    y <- x[[paste0("observed_", observed)]]
    noise <- x[[paste0("noise_", observed)]]
    rbindlist(lapply(c(be, "noise"), function(arm) {
      pred <- if (arm == "noise") noise else x[[arm]]
      stat <- function(i, partial) correlation(y[i], pred[i], if (partial) noise[i] else NULL)
      groups <- split(seq_len(nrow(x)), x$landscape_id)
      set.seed(20261201L)
      picks <- replicate(1000L, unlist(sample(groups, length(groups), replace = TRUE), use.names = FALSE), simplify = FALSE)
      rbindlist(lapply(if (arm == "noise") FALSE else c(FALSE, TRUE), function(partial) {
        draws <- vapply(picks, stat, numeric(1), partial = partial)
        data.table(observed = observed, arm = arm, metric = if (partial) "noise held fixed" else "raw",
                   rho = stat(seq_len(nrow(x)), partial), low = quant(draws, .025), high = quant(draws, .975),
                   rows = nrow(x), landscapes = length(groups), median_horizon = stats::median(x$horizon))
      }))
    }))
  }))
}
daughters <- rbind(copy(z[passage_ahead == 1L])[, target := "next passage"],
                  copy(z[near15 == TRUE])[, target := "nearest 15 days"])
rho <- daughters[, spearman_by(.SD), by = .(true_multiple, fit_multiple, depth, target)]
write(rho, "paper_fig2d")

det <- rbindlist(lapply(records, `[[`, "deterministic"))
keys <- c("dataset_id", "landscape_id", "true_multiple", "design", "depth", "method")
base_scores <- det[use == "default", c(keys, "w1"), with = FALSE]
setnames(base_scores, "w1", "default_w1")
b <- det[use != "default"]
b[, `:=`(fit_multiple = fifelse(use == "forecast_only", 1, true_multiple),
         use = gsub("_", " ", use))]
paired <- merge(b, base_scores, by = keys)
paired <- paired[is.finite(w1) & is.finite(default_w1) & default_w1 > 0]
paired[, w1_ratio := w1 / default_w1]
rs <- paired[, {
  groups <- split(w1_ratio, landscape_id)
  set.seed(20261201L)
  v <- replicate(2000L, stats::median(unlist(sample(groups, length(groups), replace = TRUE), use.names = FALSE)))
  .(w1_ratio = median_na(w1_ratio), low = quant(v, .025), high = quant(v, .975),
    rows = .N, landscapes = length(groups))
}, by = .(true_multiple, fit_multiple, depth, arm = method, use)]
write(rs, "paper_w1_ratio")
