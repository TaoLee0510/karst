# part 2: cells. Bootstrap of the per-base values of part 1; compare with l2d_s6_cell.tsv.
source("R/kn_l2d_s6_recompute_lib.R")
t0 <- Sys.time()
mine <- readRDS(file.path(RC_OUT, "parts", "mybase.rds")); mypool <- readRDS(file.path(RC_OUT, "parts", "mypool.rds"))
sc <- rc_read("l2d_s6_cell.tsv")
FK <- c("stratum_set", "arm", "rate_set", "unit_set", "split_by", "level", "form", "measure")
cells <- sc[, ..FK]
cells[, ckey := do.call(paste, c(.SD, sep = "\r")), .SDcols = FK]
mine[, ckey := do.call(paste, c(.SD, sep = "\r")), .SDcols = FK]
setkey(mine, ckey)
mypool[, ckey := do.call(paste, c(.SD, sep = "\r")), .SDcols = FK]; setkey(mypool, ckey)
has_pool <- function(ms) ms %in% c("Cu", "Cu_n", "Ci", "Ci_n")
res <- vector("list", nrow(cells))
for (i in seq_len(nrow(cells))) {
  cc <- cells[i]
  v <- mine[.(cc$ckey), nomatch = 0L]
  key <- paste("d1|table|l2d_s6|cell", cc$stratum_set, cc$arm, cc$rate_set, cc$unit_set, cc$split_by, cc$level, cc$form, cc$measure, sep = "|")
  n <- nrow(v)
  b <- rc_boot(v$value, v$base_id, key)
  pooled <- NA_real_
  if (has_pool(cc$measure)) { pv <- mypool[.(cc$ckey), nomatch = 0L]; if (nrow(pv) == 1L && pv$b > 0) pooled <- sqrt(pv$a / pv$b) }
  res[[i]] <- data.table(n_base = n, n_base_lt10 = (n >= 5 && n < 10), n_units = sum(v$n_units), n_datasets = sum(v$n_datasets),
    median = b$median, lo = b$lo, hi = b$hi, pooled = pooled, status = if (n >= 5) "ok" else "insufficient", ckey_text = key, seed = b$seed)
}
mc <- cbind(cells[, ..FK], rbindlist(res)); setnames(mc, "ckey_text", "key")
saveRDS(mc, file.path(RC_OUT, "parts", "mycell.rds"))
cat("cells:", nrow(mc), "elapsed", format(Sys.time() - t0), "\n")
