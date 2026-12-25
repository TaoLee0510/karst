# fc part 3: position table
source("R/kn_l2d_s6_recompute_fc_lib.R")
u <- fc_read("l2d_s6_fc_units.tsv.gz"); sp <- fc_read("l2d_s6_fc_position.tsv"); w <- fc_wide(u)
fr <- unique(sp[, .(form, set, arm, rate_set, split_by, level)])
my <- rbindlist(lapply(seq_len(nrow(fr)), function(i) { r <- fr[i]; z <- fc_position(w, r$form, r$set, r$arm, r$rate_set, r$split_by, r$level); cbind(r[rep(1L, nrow(z))], z) }))
saveRDS(my, file.path(RC_OUT, "parts", "fc_my_position.rds"))
K <- c("form", "set", "arm", "rate_set", "split_by", "level", "member")
m <- merge(my, sp, by = K, suffixes = c(".m", ".s"), all = TRUE); cat("rows mine/stored/merged", nrow(my), nrow(sp), nrow(m), "\n")
res <- list()
for (cn in c("n_units", "n_base", "mean_level", "G", "G_low", "G_high", "pos", "pos_low", "pos_high", "ratio_median", "ratio_low", "ratio_high", "seed", "key")) {
  a <- m[[paste0(cn, ".m")]]; b <- m[[paste0(cn, ".s")]]
  bad <- if (is.character(a) || is.character(b)) !((is.na(a) & is.na(b)) | (!is.na(a) & !is.na(b) & a == b)) else { a <- as.numeric(a); b <- as.numeric(b); (is.na(a) != is.na(b)) | (!is.na(a) & !is.na(b) & abs(a - b) > 1e-9 * pmax(1, abs(b))) }
  res[[cn]] <- data.table(col = cn, n = length(a), differ = sum(bad)) }
r <- rbindlist(res); print(r); fwrite(r, file.path(RC_OUT, "parts", "fc_cmp_position.tsv"), sep = "\t")
