# The choice and adoption rules' measure (PLAN.md): per failed own fit and
# variant (O, A, B), RMSE and Spearman over all scored nodes of the near set
# (d0, d1, d2 together), with the round's stt_score_predictions() (its node
# table: predictions and truth centred on the round's reference). Also the
# slope of prediction on truth and the spread of the predictions, to see how
# a variant changes the fit. Writes report/fix_near_all.tsv.
# Rscript R/near_all.R   (locally; data_cache/ holds the failed fits' datasets
# and nodes, copied from the HPC; BRC_LOCAL is the local benchmark_rc copy)
brc <- Sys.getenv("BRC_LOCAL", "../../benchmark/benchmark_rc")
here <- getwd()
setwd(file.path(brc, "Code/rc/own"))
for (part in c("landscape.R", "config.R", "generate.R", "score.R")) source(file.path("benchmark/sparse_two_timepoint", part))
setwd(here)
min_count <- stt_config()$scoring$reference_min_count
fits <- utils::read.delim("report/fits.tsv", stringsAsFactors = FALSE)
fits <- fits[fits$kind == "own" & fits$failed %in% TRUE, , drop = FALSE]

one <- function(id) {
  r <- readRDS(file.path("results_own", paste0(id, ".rds")))
  ds <- r$row$dataset_id
  dataset <- readRDS(file.path("data_cache/datasets", paste0(ds, ".rds")))
  nodes <- readRDS(file.path("data_cache/nodes", paste0(ds, ".rds")))
  truth <- stt_true_growth_rate(nodes$karyotype, dataset$truth)
  rows <- list()
  for (v in c("O", "A", "B")) {
    x <- r[[v]]
    if (is.null(x) || !is.null(x$error)) next
    s <- stt_score_predictions(nodes, truth, x$predictions$near, min_count)
    nt <- s$nodes
    stopifnot(isTRUE(s$reference_available))
    p <- nt$pred_relative
    t <- nt$truth_relative
    rows[[length(rows) + 1L]] <- data.frame(
      id = id, dataset_id = ds, method = r$row$method, variant = v, n_nodes = nrow(nt),
      rmse = sqrt(mean((p - t)^2)), rmse_zero = sqrt(mean(t^2)),
      spearman = stt_rank_correlation(p, t),
      slope = stats::cov(p, t) / stats::var(t), pred_sd = stats::sd(p), truth_sd = stats::sd(t),
      bias = mean(p - t), stringsAsFactors = FALSE)
  }
  do.call(rbind, rows)
}
cores <- as.integer(Sys.getenv("CORES", "3"))
out <- do.call(rbind, parallel::mclapply(fits$id, one, mc.cores = cores))
out <- merge(out, fits[c("id", "chosen_failed_O", "history_changed_B", "changed_B", "changed_A")], by = "id")
utils::write.table(out, "report/fix_near_all.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
cat("rows:", nrow(out), " fits:", length(unique(out$id)), "\n")
