# part 14: words with an interval end within 0.005 of a bound, re-read with 200,000 resamples (same seed as the 10,000 run)
source("R/kn_l2d_s6_recompute_lib.R")
mine <- readRDS(file.path(RC_OUT, "parts", "mybase.rds")); w <- readRDS(file.path(RC_OUT, "parts", "mywords.rds")); sg <- readRDS(file.path(RC_OUT, "parts", "mysign.rds"))
FK <- c("stratum_set", "arm", "rate_set", "unit_set", "split_by", "level", "form", "measure")
mine[, ckey := do.call(paste, c(.SD, sep = "\r")), .SDcols = FK]; setkey(mine, ckey)
nearw <- w[end_near_bound == TRUE]
cat("Cu/Ci words near a bound:", nrow(nearw), "\n")
res <- vector("list", nrow(nearw))
for (i in seq_len(nrow(nearw))) {
  r <- nearw[i]; v <- mine[.(paste(r$stratum_set, r$arm, r$rate_set, r$unit_set, r$split_by, r$level, r$form, r$measure, sep = "\r")), nomatch = 0L]
  b <- rc_boot(v$value, v$base_id, r$key, B = 200000L)
  w200 <- rc_word(b$median, b$lo, b$hi, b$n, r$t)
  res[[i]] <- data.table(kind = "Cu/Ci", cell_key = r$key, word_10k = r$word, word_200k = w200, lo_10k = r$lo, hi_10k = r$hi, lo_200k = b$lo, hi_200k = b$hi)
}
cu <- rbindlist(res)
# sign words of package D whose interval end lies within 0.005 of the sign bound
sg[, nb := (is.finite(lo) & abs(lo - about) < 0.005) | (is.finite(hi) & abs(hi - about) < 0.005)]
sgn <- sg[nb == TRUE]
cat("sign words near a bound:", nrow(sgn), "\n")
res2 <- vector("list", nrow(sgn))
for (i in seq_len(nrow(sgn))) {
  r <- sgn[i]; ms <- if (grepl("^R_d", r$score)) r$score else paste0("D:", r$score)
  v <- mine[.(paste(r$stratum_set, r$arm, r$rate_set, "datasets", r$split_by, r$level, r$form, ms, sep = "\r")), nomatch = 0L]
  key <- paste("d1|table|l2d_s6|cell", r$stratum_set, r$arm, r$rate_set, "datasets", r$split_by, r$level, r$form, ms, sep = "|")
  b <- rc_boot(v$value, v$base_id, key, B = 200000L)
  res2[[i]] <- data.table(kind = "sign", cell_key = key, word_10k = r$word, word_200k = rc_sign(b$lo, b$hi, r$about, b$n), lo_10k = r$lo, hi_10k = r$hi, lo_200k = b$lo, hi_200k = b$hi)
}
sn <- rbindlist(res2)
all <- rbind(cu, sn)
saveRDS(all, file.path(RC_OUT, "parts", "nearbound200k.rds")); fwrite(all, file.path(RC_OUT, "parts", "nearbound200k.tsv.gz"), sep = "\t")
cat("Cu/Ci words changed by 200k:", sum(cu$word_10k != cu$word_200k), " of ", nrow(cu), "\n")
cat("sign words changed by 200k:", sum(sn$word_10k != sn$word_200k), " of ", nrow(sn), "\n")
print(all[word_10k != word_200k])
