# c8_dataset_flags.R -- scored / extinct flags of the development data sets (DESIGN 11, consequence 4; R/kn_rules_v4.R kn_dataset_flags()).
#
#   Rscript scripts/c8/c8_dataset_flags.R --ds-root DIR [--table FILE] [--rows a-b] [--out DIR] [--chunk N]
#
#   --ds-root  folder that holds <generator>/<dataset_id>.rds (the synced production data sets)
#   --table    tasks_datasets.tsv (default results/qualification/tasks_datasets.tsv: development rows only)
#   One row per data set x measure ("fit", "forecast_h1".."h3") with scored and extinct, plus the realised divisions between the training
#   time points. A data set file is READ ONLY for these fields (status, days, scored_*, first_invalid_day, divisions); no count is used.
#   Output: DIR/cache/dataset_flags/flags_<from>_<to>.tsv (chunks of --chunk rows, default 500; a finished chunk is kept).
source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "c8_common.R"))
out <- c8_out_dir()
root <- c8_opt("--ds-root"); if (is.null(root)) stop("--ds-root DIR is required", call. = FALSE)
tasks <- utils::read.delim(c8_opt("--table", file.path(out, "tasks_datasets.tsv")), stringsAsFactors = FALSE, colClasses = c(population_id = "character")); c8_stop_if_sealed(tasks)
rows <- if (!is.null(c8_opt("--rows"))) { z <- as.integer(strsplit(c8_opt("--rows"), "-")[[1L]]); z[1L]:z[2L] } else tasks$c8_task
tasks <- tasks[tasks$c8_task %in% rows, ]
if (!nrow(tasks)) stop("no task selected", call. = FALSE)
chunk <- as.integer(c8_opt("--chunk", "500")); cache <- file.path(out, "cache", "dataset_flags"); dir.create(cache, recursive = TRUE, showWarnings = FALSE)
starts <- seq(1L, nrow(tasks), by = chunk)
for (s in starts) {
  tk <- tasks[s:min(nrow(tasks), s + chunk - 1L), ]
  f <- file.path(cache, sprintf("flags_%d_%d.tsv", min(tk$c8_task), max(tk$c8_task)))
  if (file.exists(f)) next
  res <- lapply(seq_len(nrow(tk)), function(i) {
    t <- tk[i, ]
    p <- c8_ds_file(root, t$generator, t$dataset_id)
    if (!file.exists(p) || !file.exists(paste0(p, ".run.tsv"))) stop("data set missing or without a completed run record: ", p, call. = FALSE)
    r <- readRDS(p)
    if (!identical(r$dataset_id, t$dataset_id)) stop("the file holds ", r$dataset_id, ", not ", t$dataset_id, call. = FALSE)
    fl <- kn_dataset_flags(r)
    dv <- r$divisions
    cbind(data.frame(dataset_id = t$dataset_id, population_id = t$population_id, landscape_id = t$landscape_id, condition_id = t$condition_id, generator = t$generator,
                     rate_id = t$rate_id, design_id = t$design_id, t0 = t$t0, base_seed = t$base_seed, stringsAsFactors = FALSE), fl,
          data.frame(first_invalid_day = if (is.null(r$first_invalid_day)) NA_real_ else r$first_invalid_day,
                     realised_divisions = if (is.null(dv)) NA_real_ else sum(as.numeric(unlist(dv)), na.rm = TRUE), stringsAsFactors = FALSE))
  })
  c8_write_tsv(do.call(rbind, res), f)
  cat(sprintf("chunk %s written (%d data sets)\n", basename(f), nrow(tk)))
}
