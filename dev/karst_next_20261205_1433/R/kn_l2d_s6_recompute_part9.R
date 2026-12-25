# part 9: coupling tables
source("R/kn_l2d_s6_recompute_lib.R")
mc <- readRDS(file.path(RC_OUT, "parts", "mycell.rds")); sk <- rc_read("l2d_s6_coupling.tsv"); sr <- rc_read("l2d_s6_coupling_corr.tsv")
K <- c("stratum_set", "arm", "rate_set", "unit_set", "split_by", "level", "form", "measure")
my <- mc[measure %in% c("m2_g", "m2_net", "m2_slope", "m2_split", "m3_slope", "m3_split")]
m <- merge(my, sk, by = K, suffixes = c(".m", ".s"), all = TRUE)
cat("coupling rows mine/stored/merged:", nrow(my), nrow(sk), nrow(m), "\n")
res <- list()
for (cn in c("n_base", "n_units", "n_datasets", "median", "lo", "hi", "pooled", "seed")) { a <- m[[paste0(cn, ".m")]]; b <- m[[paste0(cn, ".s")]]
  res[[cn]] <- data.table(col = cn, n = length(a), differ = sum((is.na(a) != is.na(b)) | (!is.na(a) & !is.na(b) & abs(a - b) > 1e-10))) }
for (cn in c("status", "key", "n_base_lt10")) { a <- as.character(m[[paste0(cn, ".m")]]); b <- as.character(m[[paste0(cn, ".s")]])
  res[[cn]] <- data.table(col = cn, n = length(a), differ = sum(!((is.na(a) & is.na(b)) | (!is.na(a) & !is.na(b) & a == b)))) }
r <- rbindlist(res); print(r); fwrite(r, file.path(RC_OUT, "parts", "coupling_compare_summary.tsv"), sep = "\t")
# correlations (pooled over the cell's M2 units)
u <- rc_prep_units(rc_units())
rows <- list()
for (i in seq_len(nrow(sr))) {
  f <- sr[i]
  xs <- rc_cell_units(u, f$stratum_set, f$arm, f$rate_set, "common", f$split_by, f$level)
  z <- xs[form == f$form & one_sided == TRUE & has_lev == TRUE & informed_is_major %in% FALSE]
  gi <- z$class_p == "gain_only"
  p_inf <- ifelse(gi, z$p_gain, z$p_loss); p_unf <- ifelse(gi, z$p_loss, z$p_gain)
  o_inf <- ifelse(gi, z$off_gain, z$off_loss); o_unf <- ifelse(gi, z$off_loss, z$off_gain)
  g_inf <- ifelse(gi, z$g_gain, z$g_loss); g_unf <- ifelse(gi, z$g_loss, z$g_gain)
  Ig <- g_inf - z$levg_fit_p; Ug <- g_unf - z$levg_fit_p
  In <- (p_inf - o_inf) - z$levn_fit; Un <- (p_unf - o_unf) - z$levn_fit
  I <- p_inf - z$lev_fit; U <- p_unf - z$lev_fit
  ok <- is.finite(Ig) & is.finite(Ug)
  rows[[i]] <- data.table(n_rows = nrow(z), corr_g = cor(Ug[ok], Ig[ok]), corr_net = cor(Un, In), corr_raw = cor(U, I))
}
mr <- cbind(sr[, .(stratum_set, arm, rate_set, split_by, level, form)], rbindlist(rows))
for (cn in c("n_rows", "corr_g", "corr_net")) { a <- mr[[cn]]; b <- sr[[cn]]; cat(cn, "differ:", sum((is.na(a) != is.na(b)) | (!is.na(a) & !is.na(b) & abs(a - b) > 1e-10)), "of", length(a), "\n") }
