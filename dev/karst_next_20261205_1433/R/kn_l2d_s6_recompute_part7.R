# part 7: M7 (karyotypes that appear later), from l2d_s6_later.tsv.gz; flags recomputed from the steps and theta
source("R/kn_l2d_s6_recompute_lib.R")
l <- rc_read("l2d_s6_later.tsv.gz"); s7 <- rc_read("l2d_s6_m7.tsv")
l[, `:=`(a0 = (p_step - t_step) <= -theta, a0n = (p_step - off - t_step) <= -theta,
         a1 = (lev_fit - t_step) <= -theta, a1n = (levn_fit - t_step) <= -theta)]
rows <- list()
for (i in unique(seq_len(nrow(s7)))) NULL
fr <- unique(s7[, .(stratum_set, arm, rate_set, form)])
for (i in seq_len(nrow(fr))) {
  f <- fr[i]
  k <- l[[RC_STRAT[[f$stratum_set]]]] & l$arm == f$arm & l$form == f$form
  if (f$rate_set != "lit1-3") k <- k & l$rate_id == f$rate_set
  z <- l[k]
  for (cl in c("all", "both", "gain_only", "loss_only", "none", "not_unit")) {
    y <- if (cl == "all") z else z[class == cl]
    sh <- function(v) if (all(is.na(v))) NA_real_ else mean(v, na.rm = TRUE)
    rows[[length(rows) + 1L]] <- cbind(f, data.table(class = cl, n = nrow(y), share_low_A0 = sh(y$a0), share_low_A1 = sh(y$a1), share_low_A0n = sh(y$a0n), share_low_A1n = sh(y$a1n)))
  }
}
my <- rbindlist(rows)
K <- c("stratum_set", "arm", "rate_set", "form", "class")
m <- merge(my, s7, by = K, suffixes = c(".m", ".s"), all = TRUE)
cat("rows mine/stored/merged:", nrow(my), nrow(s7), nrow(m), "\n")
res <- list()
for (cn in c("n", "share_low_A0", "share_low_A1", "share_low_A0n", "share_low_A1n")) { a <- m[[paste0(cn, ".m")]]; b <- m[[paste0(cn, ".s")]]
  res[[cn]] <- data.table(col = cn, n = length(a), differ = sum((is.na(a) != is.na(b)) | (!is.na(a) & !is.na(b) & abs(a - b) > 1e-10))) }
r <- rbindlist(res); print(r); fwrite(r, file.path(RC_OUT, "parts", "m7_compare_summary.tsv"), sep = "\t")
