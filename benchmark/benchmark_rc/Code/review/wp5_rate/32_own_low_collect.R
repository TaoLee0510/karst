# L2: collect per-fit score records, check against all 22,000 task keys, and
# reproduce the frozen rate grid's design-within-landscape aggregation.
suppressPackageStartupMessages(library(data.table))
home <- Sys.getenv("ROUND_HOME")
rc <- Sys.getenv("RC_HOME")
root <- file.path(home, "scores", "wp5", "own_rate_low")
files <- list.files(file.path(root, "rows"), pattern = "[.]rds$", recursive = TRUE, full.names = TRUE)
if (!length(files)) stop("no own low-rate records")
items <- lapply(files, readRDS)
metrics <- rbindlist(lapply(items, `[[`, "metrics"))
direction <- rbindlist(lapply(items, `[[`, "direction"))
expected <- rbindlist(lapply(list.files(file.path(home, "tasks", "own_rate_low"),
                                        pattern = "^(karst|alfak_dev)_x1_[24][.]tsv$", full.names = TRUE), fread))
keys <- c("dataset_id", "method", "multiple")
done <- unique(metrics[, c(keys, "status", "seconds"), with = FALSE])
stopifnot(nrow(expected) == 22000L, !anyDuplicated(expected[, ..keys]), !anyDuplicated(done[, ..keys]))
missing <- expected[!done, on = keys]
fwrite(missing, file.path(root, "missing.tsv"), sep = "\t")
if (nrow(missing)) stop(nrow(missing), " low-rate fit score records missing")
extra <- done[!expected, on = keys]
stopifnot(!nrow(extra))
index <- fread(file.path(rc, "data", "own_benchmark", "dataset_index_heldout.csv"))
key_index <- index[, .(dataset_id, landscape_id, wavelength_class, scenario, role)]
stopifnot(!anyDuplicated(key_index$dataset_id))
tab <- key_index[metrics, on = "dataset_id"]
dr <- key_index[direction, on = "dataset_id"]
stopifnot(!anyNA(tab$landscape_id), !anyNA(dr$landscape_id))
fwrite(tab, file.path(root, "metrics_heldout_grid.tsv"), sep = "\t", na = "NA")
fwrite(dr, file.path(root, "direction_heldout_grid.tsv"), sep = "\t", na = "NA")
fwrite(done[, .(attempted = .N, failed = sum(status != "ok"), median_seconds = stats::median(seconds, na.rm = TRUE)),
            by = .(method, multiple)], file.path(root, "completeness.tsv"), sep = "\t", na = "NA")

mean_na <- function(x) if (all(is.na(x))) NA_real_ else mean(x, na.rm = TRUE)
to_landscapes <- function(x, cols) {
  x <- x[stratum %in% c("d0", "d1", "d2")]
  design <- x[, lapply(.SD, mean_na), by = .(method, multiple, wavelength_class, landscape_id, scenario, stratum), .SDcols = cols]
  design[, lapply(.SD, mean_na), by = .(method, multiple, wavelength_class, landscape_id, stratum), .SDcols = cols]
}
vars <- c("rmse", "rmse_zero", "bias", "spearman", "coverage95", "prediction_fraction")
summary <- rbindlist(lapply(c("core", "all", "stress"), function(scope) {
  v <- switch(scope, core = tab[role == "core"], all = tab, stress = tab[role != "core"])
  w <- switch(scope, core = dr[role == "core"], all = dr, stress = dr[role != "core"])
  l <- merge(to_landscapes(v, vars), to_landscapes(w, "direction"),
             by = c("method", "multiple", "wavelength_class", "landscape_id", "stratum"), all.x = TRUE)
  values <- c(vars, "direction")
  pool <- rbind(l, copy(l)[, wavelength_class := "all"])
  out <- pool[, c(list(landscapes = .N), lapply(.SD, mean_na)),
              by = .(method, multiple, wavelength_class, stratum), .SDcols = values]
  out[, `:=`(error_ratio = rmse / rmse_zero, scope = scope)]
  out
}))
fwrite(summary, file.path(root, "landscape_summary.tsv"), sep = "\t", na = "NA")
print(summary[wavelength_class == "all" & scope == "core", .(method, multiple, stratum, landscapes, error_ratio, direction)])
