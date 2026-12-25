# L2D_A4_4.2, independent re-computation: read the unit records into one long table.
base <- "results_local/l2d_a4_recompute"
fs <- list.files(file.path(base, "input"), "\\.rds$", recursive = TRUE, full.names = TRUE)
stopifnot(length(fs) == 2828 + 1980 + 900)
mem <- vector("list", 2 * length(fs)); chk <- mem; k <- 0L
for (f in fs) {
  x <- readRDS(f)
  label <- sub(".*/input/([^/]+)/.*", "\\1", f)
  for (r in x$records) {
    k <- k + 1L
    id <- r$id
    m <- r$members
    mem[[k]] <- data.frame(label = label, dataset_id = id$dataset_id, base = id$base_id, lset = id$landscape_set,
      group = id$group, level = id$level, rate = id$rate_id, event = id$event, twin = id$twin, generator = id$generator,
      design = id$design_id, condition = id$condition_id, seeds = id$seeds, arm = r$arm, horizon = m$horizon,
      member = m$member, ls = m$log_score, status = m$status, scored = m$scored,
      truth_valid = if (is.null(m$truth_valid)) NA else m$truth_valid)
    chk[[k]] <- data.frame(label = label, dataset_id = id$dataset_id, arm = r$arm, r$checks)
  }
}
mem <- do.call(rbind, mem[seq_len(k)]); chk <- do.call(rbind, chk[seq_len(k)])
saveRDS(list(mem = mem, chk = chk), file.path(base, "out", "long.rds"))
cat("records", k, "member rows", nrow(mem), "\n")
print(table(mem$label, mem$arm)/33); print(table(mem$member)); print(table(chk$member))
print(table(mem$lset, mem$group)/33); print(table(mem$rate, mem$level, useNA="a")/33)
print(table(substr(mem$status,1,30), mem$member))
print(table(mem$scored, mem$truth_valid, useNA="a"))
print(table(mem$label, mem$scored))
print(table(chk$reason, chk$member))
print(table(is.na(mem$ls), mem$status=="ok"))
