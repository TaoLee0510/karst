# Markdown tables for report/REP_2b.md from the extracts (02_ceiling.rds, 04_wide*.rds) and gb1_cells.tsv.
source("/Users/4482173/Documents/GitHub/karst/dev/karst_next_20261205_1433/report/REP_2b_fig/rep2b_read.R")
OUT <- file.path(STUDY, "report/REP_2b_fig")
sink(file.path(OUT, "06_md.out"))
f3 <- function(x) ifelse(is.na(x), "NA", sprintf("%.3f", x))
iv <- function(a, b) paste0("(", f3(a), ", ", f3(b), ")")
rs <- c("lit1-3", "lit1", "lit2", "lit3", "r1")
ms <- c("r_large_all","r_large_obs","r_large_unobs","rmse_d0","rmse_d1","rmse_d2","spearman_d0","spearman_d1","spearman_d2","coverage95_d0","coverage95_d1","coverage95_d2")
## G-B1 items
cl <- rd(file.path(G, "gb1_cells.tsv")); cl$line <- seq_len(nrow(cl)) + 1L
cat("### items\n| Group | Item | Median | 95% interval | Threshold | Status | Planned / used / err / not acting | Base | Line |\n|---|---|---|---|---|---|---|---|---|\n")
for (g in c("chr","ctx","iso")) for (it in c("item1","item2","item3","item1_act","item2_act","item3_act","item3x")) {
  r <- cl[cl$group == g & cl$item == it & cl$rate_set == "lit1-3", ]
  cat(sprintf("| %s | %s | %s | %s | %s | %s | %d / %d / %d / %d | %d | %d |\n", g, it, f3(r$median), iv(r$ci_low, r$ci_high), r$threshold, r$status, r$n_pairs_planned, r$n_datasets, r$n_error, r$n_a_not_acting, r$n_base, r$line))
}
cat("\n### items by rate (median; status)\n| Group | Item | lit1 | lit2 | lit3 | r1 |\n|---|---|---|---|---|---|\n")
for (g in c("chr","ctx","iso")) for (it in c("item1","item2","item3")) {
  v <- sapply(rs[-1], function(q) { r <- cl[cl$group == g & cl$item == it & cl$rate_set == q, ]; sprintf("%s (L%d)", f3(r$median), r$line) })
  cat(sprintf("| %s | %s | %s |\n", g, it, paste(v, collapse = " | ")))
}
## ceiling
z <- readRDS(file.path(OUT, "02_ceiling.rds")); b <- z$b; o <- z$o
get <- function(d, cmp, g, q, m) d[d$comparison == cmp & d$group == g & d$rate_set == q & d$measure == m, ]
cat("\n### lit1-3, item1 pairs (a against default)\n| Measure | Group | O-L1b median (interval) | base / data sets | line | O-L1 median (interval) | line |\n|---|---|---|---|---|---|---|\n")
for (m in ms) for (g in c("chr","ctx","iso")) { x <- get(b, "item1", g, "lit1-3", m); y <- get(o, "item1", g, "lit1-3", m)
  cat(sprintf("| %s | %s | %s %s | %d / %d | %d | %s %s | %d |\n", m, g, f3(x$median), iv(x$ci_low, x$ci_high), x$n_base, x$n_datasets, x$line, f3(y$median), iv(y$ci_low, y$ci_high), y$line)) }
cat("\n### lit1-3, item2 pairs (a+B7b against B7b), R-large sets\n| Measure | Group | O-L1b+B7b median (interval) | base / data sets | line | O-L1+B7b median (interval) | line |\n|---|---|---|---|---|---|---|\n")
for (m in ms[1:6]) for (g in c("chr","ctx","iso")) { x <- get(b, "item2", g, "lit1-3", m); y <- get(o, "item2", g, "lit1-3", m)
  cat(sprintf("| %s | %s | %s %s | %d / %d | %d | %s %s | %d |\n", m, g, f3(x$median), iv(x$ci_low, x$ci_high), x$n_base, x$n_datasets, x$line, f3(y$median), iv(y$ci_low, y$ci_high), y$line)) }
for (g in c("chr","ctx","iso")) {
  cat(sprintf("\n### by rate, %s, item1 pairs: O-L1b / O-L1 medians\n| Measure | lit1 | lit2 | lit3 | r1 (beside) |\n|---|---|---|---|---|\n", g))
  for (m in ms) cat(sprintf("| %s | %s |\n", m, paste(sapply(rs[-1], function(q) paste0(f3(get(b, "item1", g, q, m)$median), " / ", f3(get(o, "item1", g, q, m)$median))), collapse = " | ")))
  nb <- sapply(rs[-1], function(q) paste0(get(b, "item1", g, q, "r_large_all")$n_base))
  cat(sprintf("| base landscapes (R-large all) | %s |\n", paste(nb, collapse = " | ")))
}
## widening
w <- readRDS(file.path(OUT, "04_wide.rds")); w1 <- readRDS(file.path(OUT, "04_wide_OL1.rds"))
cat("\n### widened\n| Group | Rate | Fits | Acting (share) | n_wide median (acting) | q90 / max | n_wide = n_wide_marked | n_wide / n_states median (acting) | n_wide_observed median (acting) | n_marked median | reference widened | O-L1 n_wide median (of them driver) |\n|---|---|---|---|---|---|---|---|---|---|---|---|\n")
for (i in seq_len(nrow(w))) { x <- w[i, ]; y <- w1[w1$group == x$group & w1$rate == x$rate, ]
  cat(sprintf("| %s | %s | %d | %d (%.3f) | %s (%s) | %s / %d | %d of %d | %.4f (%.4f) | %s (%s) | %s | %d | %s (%s) |\n", x$group, x$rate, x$n_fits, x$n_acting, x$share_acting,
    format(x$med_n_wide), format(x$med_n_wide_act), format(x$q90_n_wide), x$max_n_wide, x$wide_eq_marked, x$n_fits, x$med_share_wide, x$med_share_wide_act,
    format(x$med_n_wide_obs), format(x$med_n_wide_obs_act), format(x$med_n_marked), x$n_ref_wide, format(y$med_n_wide), format(y$med_n_wide_driver))) }
sink()
