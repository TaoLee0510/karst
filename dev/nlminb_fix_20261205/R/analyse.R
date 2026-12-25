# Paired comparison of A and B against O on the failed own fits (PLAN.md choice
# and adoption rules), from report/fix_near_all.tsv and report/fits.tsv.
# Writes report/fix_rule.tsv. Rscript R/analyse.R
x <- utils::read.delim("report/fix_near_all.tsv", stringsAsFactors = FALSE)
fits <- utils::read.delim("report/fits.tsv", stringsAsFactors = FALSE)
o <- x[x$variant == "O", ]
w <- function(v) {
  a <- x[x$variant == v, ]
  m <- merge(a, o[c("id", "rmse", "spearman", "slope", "pred_sd")], by = "id", suffixes = c("", "_O"))
  m$d_rmse <- m$rmse - m$rmse_O
  m$d_spearman <- m$spearman - m$spearman_O
  m$d_slope <- m$slope - m$slope_O
  m$r_pred_sd <- m$pred_sd / m$pred_sd_O
  m
}
summ <- function(m, label) {
  f <- function(g) data.frame(
    fits = nrow(g), changed = sum(abs(g$d_rmse) > 1e-12 | abs(g$d_spearman) > 1e-12),
    rmse_O = mean(g$rmse_O), d_rmse_mean = mean(g$d_rmse), d_rmse_rel = mean(g$rmse) / mean(g$rmse_O) - 1,
    rmse_worse = sum(g$d_rmse > 1e-12), rmse_better = sum(g$d_rmse < -1e-12),
    p_rmse = if (sum(g$d_rmse != 0) >= 5) suppressWarnings(stats::wilcox.test(g$d_rmse)$p.value) else NA,
    spearman_O = mean(g$spearman_O), d_spearman_mean = mean(g$d_spearman),
    spearman_better = sum(g$d_spearman > 1e-12), spearman_worse = sum(g$d_spearman < -1e-12),
    p_spearman = if (sum(g$d_spearman != 0) >= 5) suppressWarnings(stats::wilcox.test(g$d_spearman)$p.value) else NA,
    slope_O = mean(g$slope_O), d_slope_mean = mean(g$d_slope), pred_sd_ratio_median = stats::median(g$r_pred_sd))
  rows <- list()
  for (meth in c("karst_sparse_joint", "karst_sparse_joint_balance")) for (grp in c("all", "chosen", "other")) {
    g <- m[m$method == meth, ]
    if (grp == "chosen") g <- g[g$chosen_failed_O %in% TRUE, ]
    if (grp == "other") g <- g[g$chosen_failed_O %in% FALSE, ]
    if (!nrow(g)) next
    rows[[length(rows) + 1L]] <- cbind(variant = label, method = meth, failed_candidate = grp, f(g))
  }
  do.call(rbind, rows)
}
res <- rbind(summ(w("A"), "A"), summ(w("B"), "B"))
utils::write.table(res, "report/fix_rule.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
options(width = 250)
print(res, digits = 3, row.names = FALSE)
cat("\nfits with B errors (kept as O in the round tables):\n")
print(setdiff(o$id, x$id[x$variant == "B"]))
