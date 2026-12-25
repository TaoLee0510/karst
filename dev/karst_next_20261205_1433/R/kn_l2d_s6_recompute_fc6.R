# fc part 6: package D's dscores, xb run minus the fit (xb - fit), per-base means, cells
source("R/kn_l2d_s6_recompute_fc_lib.R")
IN <- file.path(RC_OUT, "input"); T6 <- "results_hpc/l2d/l2d_s6_20261220/tables"
dx <- fread(file.path(IN, "l2d_s6_dscores.tsv.gz")); dm <- fread(file.path(T6, "l2d_s6_dscores.tsv.gz")); fits <- fread(file.path(T6, "l2d_s6_fits.tsv"))
sx <- fc_read("l2d_s6_fc_dscores_xb.tsv")
fl <- c(avg = "in_avg", avg_core = "in_avg_core", evt = "in_evt", bkg = "in_bkg", hng = "in_hng")
at <- fits[, c("dataset_id", "arm", "rate_id", fl), with = FALSE]; at <- at[!duplicated(at[, .(dataset_id, arm)])]
rows <- vector("list", nrow(sx))
for (i in seq_len(nrow(sx))) {
  r <- sx[i]; sc <- r$score
  a <- dx[form == r$form & arm == r$arm, c("dataset_id", "arm", "base_id", "status", "truth_valid", sc), with = FALSE]; setnames(a, c("status", "truth_valid", sc), c("st_x", "tv_x", "v_x"))
  b <- dm[form == r$form & arm == r$arm, c("dataset_id", "arm", "status", sc), with = FALSE]; setnames(b, c("status", sc), c("st_m", "v_m"))
  z <- merge(merge(a, b, by = c("dataset_id", "arm")), at, by = c("dataset_id", "arm"))
  k <- z[[fl[[r$set]]]] & (if (r$rate_set == "lit1-3") z$rate_id %in% c("lit1", "lit2", "lit3") else z$rate_id == r$rate_set)
  z <- z[k & tv_x %in% TRUE & st_x == "ok" & st_m == "ok" & is.finite(v_x) & is.finite(v_m)]
  z[, d := v_x - v_m]
  pb <- z[, .(m = mean(d)), by = base_id][order(as.character(base_id), method = "radix")]
  nb <- nrow(pb)
  key <- paste("L2F|boot", "dscores-xb", r$form, r$set, r$arm, r$rate_set, sc, sep = "|")
  med <- lo <- hi <- NA_real_
  if (nb >= 5) { med <- median(pb$m); if (nb == 5) { lo <- min(pb$m); hi <- max(pb$m) } else { q <- fc_q(fc_meds(pb$m, fc_idx(nb, key))); lo <- q[1]; hi <- q[2] } }
  rows[[i]] <- data.table(n_datasets = nrow(z), n_base = nb, median = med, lo = lo, hi = hi, status = if (nb >= 5) "ok" else "insufficient", key_text = key, seed = fc_seed(key))
}
my <- rbindlist(rows); setnames(my, "key_text", "key"); my <- cbind(sx[, .(form, arm, set, rate_set, score)], my)
res <- list()
for (cn in c("n_datasets", "n_base", "median", "lo", "hi", "status", "key", "seed")) { a <- my[[cn]]; b <- sx[[cn]]
  bad <- if (is.character(a) || is.character(b)) !((is.na(a) & is.na(b)) | (!is.na(a) & !is.na(b) & a == b)) else { a <- as.numeric(a); b <- as.numeric(b); (is.na(a) != is.na(b)) | (!is.na(a) & !is.na(b) & abs(a - b) > 1e-9 * pmax(1, abs(b))) }
  res[[cn]] <- data.table(col = cn, n = nrow(sx), differ = sum(bad)) }
r <- rbindlist(res); print(r); fwrite(r, file.path(RC_OUT, "parts", "fc_cmp_dscores_xb.tsv"), sep = "\t")
print(my[, .N, by = status]); print(my[n_base == 5])
