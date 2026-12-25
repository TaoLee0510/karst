# Step 2 sample (PLAN.md): the own-round KARST fits with convergence = 1,
# all of them if at most 600, otherwise a seeded random 400 allocated to
# method x scenario strata in proportion (largest remainder). Writes
# manifest.tsv and scan/own_cost.txt (the refits' CPU-h from the records).
# Rscript R/sample_own.R   (after R/scan.R)
own <- utils::read.delim("scan/own_records.tsv", stringsAsFactors = FALSE)
pool <- own[own$status == "ok" & own$convergence %in% 1L, , drop = FALSE]
set.seed(20261205L)
if (nrow(pool) <= 600L) {
  chosen <- pool
} else {
  stratum <- paste(pool$method, pool$scenario)
  sizes <- table(stratum)
  exact <- 400 * sizes / sum(sizes)
  take <- floor(exact)
  extra <- 400L - sum(take)
  if (extra > 0L) {
    order_remainder <- order(-(exact - take), names(sizes))
    take[order_remainder[seq_len(extra)]] <- take[order_remainder[seq_len(extra)]] + 1L
  }
  picked <- unlist(lapply(names(sizes), function(s) {
    rows <- which(stratum == s)
    if (take[[s]] >= length(rows)) rows else rows[sample.int(length(rows), take[[s]])]
  }))
  chosen <- pool[sort(picked), , drop = FALSE]
}
manifest <- data.frame(task = seq_len(nrow(chosen)), dataset_id = chosen$dataset_id, method = chosen$method,
                       scenario = chosen$scenario, record_seconds = chosen$seconds, stringsAsFactors = FALSE)
utils::write.table(manifest, "manifest.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
cost <- c(sprintf("own records: %d; ok: %d; convergence = 1: %d", nrow(own), sum(own$status == "ok"), nrow(pool)),
          sprintf("tasks: %d (%s)", nrow(manifest), if (nrow(pool) <= 600L) "all convergence = 1" else "seeded sample of 400"),
          sprintf("CPU-h from the records' seconds: %.1f (largest task %.0f s)", sum(manifest$record_seconds, na.rm = TRUE) / 3600,
                  max(manifest$record_seconds, na.rm = TRUE)))
writeLines(cost, "scan/own_cost.txt")
cat(cost, sep = "\n")
print(table(manifest$method, manifest$scenario))
