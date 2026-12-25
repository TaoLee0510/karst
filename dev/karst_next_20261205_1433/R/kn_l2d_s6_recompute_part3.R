# part 3: Tao's point (evt table)
source("R/kn_l2d_s6_recompute_lib.R")
u <- rc_prep_units(rc_units()); se <- rc_read("l2d_s6_evt.tsv")
rows <- list(); words_alt <- list()
for (i in seq_len(nrow(se))) {
  cc <- se[i]
  xs <- rc_sub(u, cc$stratum_set, cc$arm, cc$rate_set)
  lev <- paste(cc$mark, cc$at_reference, cc$hinge, cc$rule, sep = ";")
  o <- rc_evt_family(xs, cc$form, lev)
  a <- o$base[scale == cc$scale]
  key <- paste("d1|table|l2d_s6|cell", cc$stratum_set, cc$arm, cc$rate_set, "evt_units", "evt_mark", lev, cc$form,
               paste0("low_evt_diff_", cc$scale), sep = "|")
  b <- rc_boot(a$diff, a$base_id, key)
  n_units <- sum(a$n); n <- nrow(a)
  pl <- o$pool
  if (cc$scale == "raw") { lo0 <- pl$low0r; loF <- pl$lowFr } else { lo0 <- pl$low0; loF <- pl$lowF }
  wd <- function(nu) if (nu < 100 || n < 5) "too little to tell" else if (is.finite(b$median) && b$median < 0 && b$hi < 0) "lower" else if (is.finite(b$median) && b$median > 0 && b$lo > 0) "higher" else "no difference shown"
  rows[[i]] <- data.table(n_units = n_units, n_units_all = nrow(pl), n_base = n, n_base_lt10 = (n >= 5 && n < 10),
    median_diff = b$median, lo = b$lo, hi = b$hi, word = wd(n_units), word_alt_all = wd(nrow(pl)),
    share_form = mean(loF), share_U0 = mean(lo0), low_U0_only = sum(lo0 & !loF), low_form_only = sum(!lo0 & loF),
    low_both = sum(lo0 & loF), low_neither = sum(!lo0 & !loF), key_ = key)
}
my <- cbind(se[, .(stratum_set, arm, rate_set, mark, at_reference, hinge, form, rule, scale)], rbindlist(rows)); setnames(my, "key_", "key")
saveRDS(my, file.path(RC_OUT, "parts", "myevt.rds"))
K <- c("stratum_set", "arm", "rate_set", "mark", "at_reference", "hinge", "form", "rule", "scale")
m <- merge(my, se, by = K, suffixes = c(".m", ".s"))
res <- list()
for (cn in c("n_units", "n_units_all", "n_base", "median_diff", "lo", "hi", "share_form", "share_U0", "low_U0_only", "low_form_only", "low_both", "low_neither")) {
  a <- m[[paste0(cn, ".m")]]; b <- m[[paste0(cn, ".s")]]
  bad <- (is.na(a) != is.na(b)) | (!is.na(a) & !is.na(b) & abs(a - b) > 1e-10)
  res[[cn]] <- data.table(col = cn, n = length(a), differ = sum(bad))
}
for (cn in c("word", "key", "n_base_lt10")) { a <- as.character(m[[paste0(cn, ".m")]]); b <- as.character(m[[paste0(cn, ".s")]])
  res[[cn]] <- data.table(col = cn, n = length(a), differ = sum(!((is.na(a) & is.na(b)) | (!is.na(a) & !is.na(b) & a == b)))) }
print(rbindlist(res))
cat("word vs word_alt_all differ in", sum(m$word.m != m$word_alt_all.m), "rows\n")
fwrite(rbindlist(res), file.path(RC_OUT, "parts", "evt_compare_summary.tsv"), sep = "\t")
print(m[word.m != word.s][1:5, .(stratum_set, form, mark, hinge, rule, scale, n_units.m, n_base.m, word.m, word.s)])
