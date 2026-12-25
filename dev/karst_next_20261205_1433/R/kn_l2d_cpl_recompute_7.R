# Independent re-computation: realised coupling after the fits and the gate (COUPLING 11.6, 11.8). L2D_C.14.
LEVELS <- c("str","m0p50","m0p25","p0p00","p0p25")
# s1: stage-1 unit list of group cpl (read through the split guard), dsmap: data frame dataset_id -> level_id (event-free group)
rc_m3_base <- function(s1, dsmap) {
  x <- s1[s1$arm == "oracle" & s1$class_p %in% c("gain_only","loss_only")]
  x <- merge(x, dsmap, by = "dataset_id"); x[, base_id := as.integer(base_id)]
  gi <- x$inf_side == "gain"
  x[, t_inf := ifelse(gi, t_gain, t_loss)][, t_unf := ifelse(gi, t_loss, t_gain)]
  x[, inf_major := ifelse(gi, gain_is_major, loss_is_major)]
  x <- x[inf_major == FALSE]
  out <- list()
  # slope: units with a level
  a <- x[!is.na(lev_true_p)]
  a[, `:=`(I = t_inf - lev_true_p, U = t_unf - lev_true_p)]
  r1 <- a[, .(num = sum(U * I), den = sum(I^2), n_units = .N, n_datasets = uniqueN(dataset_id)), by = .(level_id, base_id)]
  r1 <- r1[n_units >= 20L & n_datasets >= 3L & den > 0][, `:=`(measure = "m3_slope", value = num / den)]
  b <- x[!is.na(levA_true) & !is.na(levB_true)]
  b[, `:=`(nu = (t_unf - levB_true) * (t_inf - levA_true), de = (t_inf - levA_true) * (t_inf - levB_true))]
  r2 <- b[, .(num = sum(nu), den = sum(de), n_units = .N, n_datasets = uniqueN(dataset_id)), by = .(level_id, base_id)]
  r2 <- r2[n_units >= 20L & n_datasets >= 3L & den > 0][, `:=`(measure = "m3_split", value = num / den)]
  rbind(r1, r2)[, .(level_id, measure, base_id, value, n_units, n_datasets)]
}
rc_m3_cells <- function(mb) {
  out <- list()
  for (lv in LEVELS) for (m in c("m3_split", "m3_slope")) {
    d <- mb[level_id == lv & measure == m]
    key <- paste("d1|table|l2d_cpl|m3", lv, m, sep = "|")
    ce <- rc_cell(d$value, d$base_id, key)
    out[[length(out) + 1L]] <- data.table(level_id = lv, measure = m, n_base = nrow(d), n_base_lt10 = nrow(d) >= 5L && nrow(d) < 10L,
      median = ce$median, lo = ce$lo, hi = ce$hi, keystr = key, seed = ce$seed,
      status = if (nrow(d) >= 5L) "ok" else "insufficient")
  }
  r <- rbindlist(out); setnames(r, "keystr", "key"); r
}
# the gate: axis = prefit_axis (base_id, level_id, axis)
rc_gate <- function(mb, axis, bound = 0.7) {
  m <- merge(mb[measure == "m3_split"], axis[, .(base_id, level_id, axis)], by = c("base_id", "level_id"))
  s <- m[, .(slope = rc_ls(axis, value), n = .N), by = base_id][n >= 3L & is.finite(slope)]
  key <- "d1|table|l2d_cpl|gate|m3|slope"
  ce <- rc_cell(s$slope, s$base_id, key)
  rises <- nrow(s) >= 5L && !is.na(ce$lo) && ce$lo > 0
  cells <- rc_m3_cells(mb)[measure == "m3_split"]
  top <- cells[level_id == "p0p25"]; st <- cells[level_id == "str"]
  # value of the cell: the median of the bases with a value even when fewer than 5 (to read the size of the span)
  med_top <- median(mb[measure == "m3_split" & level_id == "p0p25"]$value)
  med_str <- median(mb[measure == "m3_split" & level_id == "str"]$value)
  ax_str <- median(axis[level_id == "str"]$axis); ax_top <- 0.25
  req <- bound * (ax_top - ax_str)
  list(n_slope = nrow(s), median = ce$median, lo = ce$lo, hi = ce$hi, seed = ce$seed, rises = rises,
       n_top = top$n_base, n_str = st$n_base, med_top = med_top, med_str = med_str, diff = med_top - med_str, req = req, ax_diff = ax_top - ax_str,
       spans = (top$n_base >= 5L && st$n_base >= 5L) && (med_top - med_str >= req),
       counts_short = nrow(s) < 5L || top$n_base < 5L || st$n_base < 5L, slopes = s)
}
