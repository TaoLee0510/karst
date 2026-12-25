# Step 09 (local): K, N and G of AB, AL, DA, DF on all 117 historical rows (the arms valid on every
# row), overall, by source and by horizon stratum, from scores/paired_rows.tsv.
#   Rscript scripts/s09_own_rows.R   -> scores/own_rows_117.tsv
P <- utils::read.delim("scores/paired_rows.tsv", stringsAsFactors = FALSE); P <- P[P$main_pair, ]
hm <- function(d, v) { d <- d[is.finite(d[[v]]), , drop = FALSE]; t <- tapply(d[[v]], paste(d$source, d$target_uid), mean)
  s <- tapply(t, sub(" .*$", "", names(t)), mean); list(o = mean(s), s = s, nr = nrow(d), nt = length(t), ns = length(s)) }
out <- list()
for (ar in c("AB", "AL", "DA", "DF")) {
  P$G <- P[[paste0("L_K_", ar)]] - P[[paste0("L_N_", ar)]]; P$K <- P[[paste0("L_K_", ar)]] - P$L_P; P$N <- P[[paste0("L_N_", ar)]] - P$L_P
  for (st in c("all", sort(unique(P$stratum)))) { D <- if (st == "all") P else P[P$stratum == st, ]
    g <- hm(D, "G"); out[[length(out) + 1L]] <- data.frame(arm = ar, stratum = st, rows = g$nr, targets = g$nt, sources = g$ns, G = g$o, K_minus_P = hm(D, "K")$o, N_minus_P = hm(D, "N")$o,
      by_source = paste(sprintf("%s:%+.3f", names(g$s), g$s), collapse = " ")) }
}
o <- do.call(rbind, out); utils::write.table(o, "scores/own_rows_117.tsv", sep = "\t", quote = FALSE, row.names = FALSE); print(o, right = FALSE)
