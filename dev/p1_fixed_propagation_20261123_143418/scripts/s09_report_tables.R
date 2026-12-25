# Step 09 (local, after s07_analysis.R): the report's tables as Markdown, from the TSV outputs only.
#   Rscript scripts/s09_report_tables.R   -> attribution/report_tables.md
# Table 1: the six arms on the main row set (six-arm intersection) and on each arm's own valid
# historical rows: K, N (absolute, nat per cell), K-P, N-P, G = K-N, denominators.
# Table 2: delta, T, B, R, U, I and the extra contrasts: value, 2 MC SE, halves, sources, LOSO, label;
# then the same contrasts on their maximal available pairs (attribution/max_pairs.tsv).
P <- utils::read.delim("scores/paired_rows.tsv", stringsAsFactors = FALSE)
CT <- utils::read.delim("attribution/contrasts.tsv", stringsAsFactors = FALSE)
DC <- utils::read.delim("attribution/decisions.tsv", stringsAsFactors = FALSE, check.names = FALSE)
MP <- utils::read.delim("attribution/max_pairs.tsv", stringsAsFactors = FALSE, check.names = FALSE)
hm <- function(d, v) { d <- d[is.finite(d[[v]]), , drop = FALSE]; if (!nrow(d)) return(list(o = NA, nr = 0, nt = 0, ns = 0))
  t <- tapply(d[[v]], paste(d$source, d$target_uid), mean); s <- tapply(t, sub(" .*$", "", names(t)), mean)
  list(o = mean(s), nr = nrow(d), nt = length(t), ns = length(s), src = paste(sort(names(s)), collapse = ",")) }
f3 <- function(x) ifelse(is.na(x), "NA", sprintf("%+.3f", x))
six <- c("AB", "DA", "FB", "FL", "AL", "DF")
okrow <- function(ar) P$main_pair & is.finite(P[[paste0("L_K_", ar)]]) & is.finite(P[[paste0("L_N_", ar)]])
main <- Reduce(`&`, lapply(six, okrow))
lines <- c("## Table 1. Six arms: K, N and G (nat per interpretable cell)", "",
           "Main row set = historical rows valid in all six arms (K and N). Own rows = historical rows valid for that arm.", "",
           "| arm | K (main) | N (main) | K−P | N−P | G = K−N (main) | own rows / targets / sources | G (own rows) | K (own) | N (own) |",
           "|---|---|---|---|---|---|---|---|---|---|")
for (ar in six) {
  g <- function(nm) CT$value[CT$statistic == nm]
  D <- P[okrow(ar), ]; D$v <- D[[paste0("L_K_", ar)]] - D[[paste0("L_N_", ar)]]; D$k <- D[[paste0("L_K_", ar)]]; D$n <- D[[paste0("L_N_", ar)]]
  ho <- hm(D, "v")
  lines <- c(lines, sprintf("| %s | %s | %s | %s | %s | %s | %d / %d / %d | %s | %s | %s |", ar, f3(g(paste0("L_K_", ar))), f3(g(paste0("L_N_", ar))),
                            f3(g(paste0("K_minus_P_", ar))), f3(g(paste0("N_minus_P_", ar))), f3(g(paste0("G_", ar))), ho$nr, ho$nt, ho$ns, f3(ho$o),
                            f3(hm(D, "k")$o), f3(hm(D, "n")$o)))
}
Dm <- P[main, ]; hmain <- hm(transform(Dm, v = 0), "v")
lines <- c(lines, "", sprintf("Main row set: %d rows, %d targets, %d sources (%s). Historical scorable rows: %d.", hmain$nr, hmain$nt, hmain$ns, hmain$src, sum(P$main_pair)), "")
lines <- c(lines, "## Table 2. Decomposition on the main row set", "",
           "| statistic | value | 2 MC SE | half 1 | half 2 | sources same sign | LOSO range | conditions failed | label |", "|---|---|---|---|---|---|---|---|---|")
cn <- c("coverage", "magnitude", "halves_same_sign", "beyond_mc", "mc_precision", "sources_same_sign.1", "loso_no_flip")
for (i in seq_len(nrow(DC))) { fl <- cn[cn %in% names(DC)]; fl <- fl[!as.logical(DC[i, fl])]
  lines <- c(lines, sprintf("| %s | %s | %.3f | %s | %s | %s/%d | %s | %s | %s |", DC$statistic[i], f3(DC$value[i]), DC$two_se[i], f3(DC$half_1[i]), f3(DC$half_2[i]),
                            DC$sources_same_sign[i], hmain$ns, DC$loso_range[i], if (length(fl)) paste(sub("\\.1$", "", fl), collapse = ", ") else "none", DC$label[i])) }
lines <- c(lines, "", "## Table 2b. Each contrast on its maximal available pairs (supplementary, plan 06.4)", "",
           "| statistic | arms | rows / targets / sources | value | 2 MC SE | half 1 | half 2 | sources same sign | by source | LOSO range | label |", "|---|---|---|---|---|---|---|---|---|---|---|")
for (i in seq_len(nrow(MP))) lines <- c(lines, sprintf("| %s | %s | %d / %d / %d | %s | %.3f | %s | %s | %d/%d | %s | %s | %s |", MP$statistic[i], MP$arms[i], MP$rows[i], MP$targets[i], MP$sources[i],
                                                       f3(MP$value[i]), MP$two_se[i], f3(MP$half_1[i]), f3(MP$half_2[i]), MP$sources_same_sign[i], MP$sources[i], MP$by_source[i], MP$loso_range[i], MP$label[i]))
writeLines(lines, "attribution/report_tables.md"); cat(lines, sep = "\n")
