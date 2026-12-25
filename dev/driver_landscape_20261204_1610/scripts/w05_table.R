# W0.5 step 4: results/pilot/pilot.tsv from the fits and runs.tsv.
script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
study <- normalizePath(file.path(dirname(script), ".."))
runs <- read.delim(file.path(study, "results/pilot/runs.tsv"), stringsAsFactors = FALSE)
rows <- lapply(seq_len(nrow(runs)), function(i) {
  id <- runs$dataset_id[i]; m <- if (runs$method[i] == "karst") "karst_sparse_joint_balance" else "alfak_minobs20"
  ds <- readRDS(file.path(study, "results/pilot/datasets", paste0(id, ".rds")))
  fp <- file.path(study, "results/pilot/fits", sprintf("%s__%s.rds", id, m))
  r <- if (file.exists(fp)) readRDS(fp) else NULL
  d <- if (is.null(r)) NA_character_ else r$detail
  num <- function(key) { x <- regmatches(d, regexpr(paste0(key, "=[-0-9.]+"), d)); if (length(x)) as.numeric(sub(".*=", "", x)) else NA }
  fin <- if (!is.null(r) && !is.null(r$prediction)) mean(is.finite(r$prediction$fitness[match(ds$nodes$karyotype, r$prediction$karyotype)])) else NA
  fav <- ds$nodes$favoured_partner
  finfav <- if (!is.null(r) && !is.null(r$prediction) && any(fav)) mean(is.finite(r$prediction$fitness[match(ds$nodes$karyotype[fav], r$prediction$karyotype)])) else NA
  data.frame(dataset_id = id, timing = ds$timing, arm = ds$arm, interval = ds$interval,
    cells_t0 = ds$depth_t0, cells_t1 = ds$depth_t1, observed_karyotypes = nrow(ds$counts), scored_nodes = nrow(ds$nodes),
    method = m, status = if (is.null(r)) paste0("no result (exit ", runs$exit[i], ")") else r$status,
    elapsed_s = if (is.null(r)) runs$wall_s[i] else round(r$seconds, 1), peak_mb = runs$peak_mb[i],
    states = num("states"), majors = num("major"), convergence = num("convergence"),
    frequent = if (runs$method[i] == "alfak") num("frequent") else NA,
    kriging_only = if (runs$method[i] == "alfak") num("kriging_only") else NA,
    error = if (!is.null(r) && r$status != "ok") d else NA,
    finite_fraction = round(fin, 4), finite_fraction_favoured = round(finfav, 4), stringsAsFactors = FALSE)
})
tab <- do.call(rbind, rows)
write.table(tab, file.path(study, "results/pilot/pilot.tsv"), sep = "\t", row.names = FALSE, quote = FALSE)
print(tab, width = 250)
print(aggregate(cbind(elapsed_s, peak_mb) ~ method, tab, function(x) c(median = median(x), max = max(x))))
