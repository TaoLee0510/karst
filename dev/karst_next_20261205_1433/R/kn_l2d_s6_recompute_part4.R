# part 4: words of Cu and Ci (from my cells), compared with l2d_s6_words.tsv
source("R/kn_l2d_s6_recompute_lib.R")
mc <- readRDS(file.path(RC_OUT, "parts", "mycell.rds")); sw <- rc_read("l2d_s6_words.tsv")
w <- mc[measure %in% c("Cu", "Cu_n", "Ci", "Ci_n")]
w[, `:=`(ratio = sub("_n$", "", measure), scale = fifelse(grepl("_n$", measure), "net", "raw"))]
w[, t := fifelse(ratio == "Cu", 0.05, 0.02)]
w[, word := mapply(rc_word, median, lo, hi, n_base, t)]
near <- function(x, t) is.finite(x) && any(abs(x - c(1 - t, 1, 1 + t)) < 0.005)
w[, end_near_bound := mapply(function(l, h, t) near(l, t) || near(h, t), lo, hi, t)]
K <- c("stratum_set", "arm", "rate_set", "unit_set", "split_by", "level", "form", "ratio", "scale")
saveRDS(w, file.path(RC_OUT, "parts", "mywords.rds"))
m <- merge(w, sw, by = K, suffixes = c(".m", ".s"), all = TRUE)
cat("rows mine/stored/merged", nrow(w), nrow(sw), nrow(m), "\n")
for (cn in c("word", "end_near_bound", "t", "n_base")) { a <- as.character(m[[paste0(cn, ".m")]]); b <- as.character(m[[paste0(cn, ".s")]])
  cat(cn, "differ:", sum(!((is.na(a) & is.na(b)) | (!is.na(a) & !is.na(b) & a == b))), "\n") }
for (cn in c("median", "lo", "hi")) { a <- m[[paste0(cn, ".m")]]; b <- m[[paste0(cn, ".s")]]
  cat(cn, "differ:", sum((is.na(a) != is.na(b)) | (!is.na(a) & !is.na(b) & abs(a - b) > 1e-10)), "\n") }
print(table(m$word.m, m$word.s, useNA = "a"))
print(table(m$end_near_bound.m, m$end_near_bound.s, useNA = "a"))
