# part 6: sign words of package D (R_d, paired differences)
source("R/kn_l2d_s6_recompute_lib.R")
mc <- readRDS(file.path(RC_OUT, "parts", "mycell.rds")); ss <- rc_read("l2d_s6_sign.tsv")
setkeyv(mc, c("stratum_set", "arm", "rate_set", "unit_set", "split_by", "level", "form", "measure"))
my <- copy(ss[, .(reading, form, stratum_set, arm, rate_set, split_by, level, score, about)])
getc <- function(i) { r <- my[i]; ms <- if (grepl("^R_d", r$score)) r$score else paste0("D:", r$score)
  mc[.(r$stratum_set, r$arm, r$rate_set, "datasets", r$split_by, r$level, r$form, ms)] }
cc <- rbindlist(lapply(seq_len(nrow(my)), getc))
my[, `:=`(n_base = cc$n_base, median = cc$median, lo = cc$lo, hi = cc$hi)]
my[, word := mapply(rc_sign, lo, hi, about, n_base)]
my[, better_is := fifelse(grepl("^R_d|^rmse_d|^r_small", score), "lower", fifelse(grepl("^coverage95", score), "near 0.95", "higher"))]
cmpc <- function(a, b) !((is.na(a) & is.na(b)) | (!is.na(a) & !is.na(b) & a == b))
cmpn <- function(a, b) (is.na(a) != is.na(b)) | (!is.na(a) & !is.na(b) & abs(a - b) > 1e-10)
res <- data.table(col = c("n_base", "median", "lo", "hi", "word", "better_is"),
  differ = c(sum(cmpc(my$n_base, ss$n_base)), sum(cmpn(my$median, ss$median)), sum(cmpn(my$lo, ss$lo)), sum(cmpn(my$hi, ss$hi)), sum(cmpc(my$word, ss$word)), sum(cmpc(my$better_is, ss$better_is))), n = nrow(ss))
print(res); fwrite(res, file.path(RC_OUT, "parts", "sign_compare_summary.tsv"), sep = "\t")
saveRDS(my, file.path(RC_OUT, "parts", "mysign.rds"))
# near-bound for sign words: interval end within 0.005 of "about"
my[, near := (is.finite(lo) & abs(lo - about) < 0.005) | (is.finite(hi) & abs(hi - about) < 0.005)]
cat("sign words with an interval end within 0.005 of the bound:", sum(my$near), "\n")
