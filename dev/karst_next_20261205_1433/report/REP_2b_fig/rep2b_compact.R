# Compact side-by-side of 02_ceiling.rds: O-L1b (gb1_ceiling.tsv) and O-L1 (stage-2 ceiling.tsv), with file lines.
OUT <- "/Users/4482173/Documents/GitHub/karst/dev/karst_next_20261205_1433/report/REP_2b_fig"
z <- readRDS(file.path(OUT, "02_ceiling.rds"))
f <- function(d) sprintf("%.3f (%.3f, %.3f) [%d/%d] L%d", d$median, d$ci_low, d$ci_high, d$n_base, d$n_datasets, d$line)
key <- function(d) paste(d$comparison, d$group, d$rate_set, d$measure)
b <- z$b; o <- z$o
m <- merge(data.frame(k = key(b), comparison = b$comparison, group = b$group, rate = b$rate_set, measure = b$measure, type = b$type, OL1b = f(b)),
           data.frame(k = key(o), OL1 = f(o)), by = "k", all.x = TRUE)
rs <- c("lit1-3", "lit1", "lit2", "lit3", "r1")
ms <- c("r_large_all","r_large_obs","r_large_unobs","rmse_d0","rmse_d1","rmse_d2","spearman_d0","spearman_d1","spearman_d2","coverage95_d0","coverage95_d1","coverage95_d2")
m <- m[order(m$comparison, m$group, match(m$rate, rs), match(m$measure, ms)), -1]
sink(file.path(OUT, "05_compact.out"))
cat("cell: median (95% interval) [base landscapes/data sets] L<file line>; rmse_* rows are g = 1 - RMSE(a)/RMSE(b)\n")
cat(sprintf("%-6s %-4s %-7s %-14s | %-45s | %s\n", m$comparison, m$group, m$rate, m$measure, m$OL1b, m$OL1), sep = "")
sink()
