# fc part 4: Fig. 2d
source("R/kn_l2d_s6_recompute_fc_lib.R")
u <- fc_read("l2d_s6_fc_units.tsv.gz"); sf <- fc_read("l2d_s6_fc_fig2d.tsv")
fr <- unique(sf[, .(form, set, arm, rate_set)])
rows <- list()
for (i in seq_len(nrow(fr))) {
  f <- fr[i]; o <- fc_fig2d(u, f$form, f$set, f$arm, f$rate_set); z <- o$z; mn <- o$mn; mem <- MEMBER_OF[[f$form]]
  hs <- c("11", "26", "70")
  zd <- u[arm == f$arm & fc_set_keep(u, f$set) & (if (f$rate_set == "lit1-3") rate_id %in% c("lit1", "lit2", "lit3") else rate_id == f$rate_set) & member == "default" & (truth_valid %in% TRUE) & status == "ok" & is.finite(log_score)]  # the default row: units evaluable for the default alone
  base_r <- list()
  for (h in hs) {
    zz <- z[horizon == as.integer(h)]
    rd <- fc_rho(zz$base_default, zz$pred0_default); rf <- fc_rho(zz[[paste0("base_", mn)]], zz[[paste0("pred0_", mn)]])
    ok20 <- nrow(zz) >= 20
    rows[[length(rows) + 1L]] <- data.table(form = f$form, set = f$set, arm = f$arm, rate_set = f$rate_set, member = "default", horizon = h, n_units = sum(zd$horizon == as.integer(h)), rho_first = NA_real_, rho_default = NA_real_, rho = fc_rho(zd$base[zd$horizon == as.integer(h)], zd$pred0[zd$horizon == as.integer(h)]), diff = NA_real_, ci_low = NA_real_, ci_high = NA_real_, status = if (nrow(z) > 0) "ok" else "not evaluable")
    rows[[length(rows) + 1L]] <- data.table(form = f$form, set = f$set, arm = f$arm, rate_set = f$rate_set, member = mem, horizon = h, n_units = nrow(zz), rho_first = NA_real_, rho_default = NA_real_, rho = rf, diff = NA_real_, ci_low = NA_real_, ci_high = NA_real_, status = if (nrow(z) > 0) "ok" else "not evaluable")
    if (nrow(z) > 0) rows[[length(rows) + 1L]] <- data.table(form = f$form, set = f$set, arm = f$arm, rate_set = f$rate_set, member = "pair", horizon = h, n_units = nrow(zz), rho_first = rf, rho_default = rd, rho = NA_real_, diff = rf - rd, ci_low = NA_real_, ci_high = NA_real_, status = if (nrow(z) > 0) "ok" else "not evaluable")
    base_r[[h]] <- list(n = nrow(zz), d = rf - rd)
  }
  # pooled pair row
  ds <- vapply(base_r, function(x) if (x$n >= 20 && is.finite(x$d)) x$d else NA_real_, 0)
  nbase <- uniqueN(z$base_id); ids <- sort(unique(as.character(z$base_id)), method = "radix")
  est <- if (any(is.finite(ds))) mean(ds, na.rm = TRUE) else NA_real_; lo <- hi <- NA_real_
  if (nrow(z) > 0 && nbase >= 6 && is.finite(est)) {
    key <- paste("L2F|boot", paste0(f$form, "-U0"), "l2d_s6", f$set, f$arm, f$rate_set, "all", "all", "fig2d", sep = "|")
    idx <- fc_idx(length(ids), key); bl <- split(seq_len(nrow(z)), factor(as.character(z$base_id), levels = ids))
    hz <- z$horizon; bd <- z$base_default; pd <- z$pred0_default; bf <- z[[paste0("base_", mn)]]; pf <- z[[paste0("pred0_", mn)]]
    vals <- numeric(nrow(idx))
    for (r in seq_len(nrow(idx))) {
      ii <- unlist(bl[idx[r, ]], use.names = FALSE); dd <- numeric(0)
      for (h in c(11L, 26L, 70L)) { j <- ii[hz[ii] == h]; if (length(j) >= 20) dd <- c(dd, fc_rho(bf[j], pf[j]) - fc_rho(bd[j], pd[j])) }
      vals[r] <- if (length(dd)) mean(dd) else NA_real_
    }
    q <- fc_q(vals); lo <- q[1]; hi <- q[2]
  }
  rows[[length(rows) + 1L]] <- data.table(form = f$form, set = f$set, arm = f$arm, rate_set = f$rate_set, member = "pair", horizon = "all", n_units = nrow(z), rho_first = NA_real_, rho_default = NA_real_, rho = NA_real_, diff = est, ci_low = lo, ci_high = hi, status = if (nrow(z) > 0 && nbase >= 6) "ok" else "not evaluable")
}
my <- rbindlist(rows); saveRDS(my, file.path(RC_OUT, "parts", "fc_my_fig2d.rds"))
K <- c("form", "set", "arm", "rate_set", "member", "horizon")
m <- merge(my, sf, by = K, suffixes = c(".m", ".s"), all = TRUE); cat("rows mine/stored/merged", nrow(my), nrow(sf), nrow(m), "\n")
res <- list()
for (cn in c("n_units", "rho_first", "rho_default", "rho", "diff", "ci_low", "ci_high", "status")) { a <- m[[paste0(cn, ".m")]]; b <- m[[paste0(cn, ".s")]]
  bad <- if (is.character(a) || is.character(b)) !((is.na(a) & is.na(b)) | (!is.na(a) & !is.na(b) & a == b)) else { a <- as.numeric(a); b <- as.numeric(b); (is.na(a) != is.na(b)) | (!is.na(a) & !is.na(b) & abs(a - b) > 1e-9 * pmax(1, abs(b))) }
  res[[cn]] <- data.table(col = cn, n = length(a), differ = sum(bad)) }
r <- rbindlist(res); print(r); fwrite(r, file.path(RC_OUT, "parts", "fc_cmp_fig2d.tsv"), sep = "\t")
