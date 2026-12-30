# The profile of the Laplace objective along the residual scale (Step 12), as
# SVG (embedded in the HTML), PDF and PNG.
#   Rscript 05_figures.R RESULTS_DIR FIGURES_DIR
args <- commandArgs(TRUE); res <- args[[1]]; figs <- args[[2]]
pr <- utils::read.delim(file.path(res, "profile_sigma_r.tsv"))
fit_scale <- readRDS(file.path(res, "laplace_at_hat.rds"))$scales_hat[[3]]
draw <- function() {
  par(mfrow = c(1, 2), mar = c(4.2, 4.6, 2.2, 0.8), family = "sans", cex = 0.95)
  ticks <- c(5e-4, 1e-3, 2e-3, 5e-3, 0.01, 0.02, 0.05, 0.1, 0.2)
  lab <- format(ticks, scientific = FALSE, drop0trailing = TRUE)
  panel <- function(y, ylab, main, ylim = range(y), keep = rep(TRUE, length(y))) {
    plot(pr$sigma_r[keep], y[keep], log = "x", type = "l", lwd = 2.2, col = "#2B6CB0", ylim = ylim,
         xlab = expression("residual scale " * sigma[r] * " (log axis)"), ylab = ylab, las = 1, bty = "l", xaxt = "n",
         main = main, font.main = 1, cex.main = 1)
    axis(1, at = ticks, labels = lab)
    points(pr$sigma_r[keep], y[keep], pch = 16, cex = 0.7, col = "#2B6CB0")
    abline(v = fit_scale, lty = 2, col = "#C53030", lwd = 1.6)
  }
  panel(pr$objective, expression("Laplace objective " * L(psi)), "a. the whole range")
  text(fit_scale, max(pr$objective), bquote(hat(sigma)[r] == .(signif(fit_scale, 2))), pos = 4, col = "#C53030")
  d <- pr$objective - min(pr$objective)
  keep <- d <= 8
  panel(d, expression(L(psi) - min ~ L), "b. near the minimum", ylim = c(0, 8), keep = keep)
}
svg(file.path(figs, "profile_sigma_r.svg"), width = 9.6, height = 4.2); draw(); dev.off()
pdf(file.path(figs, "profile_sigma_r.pdf"), width = 9.6, height = 4.2); draw(); dev.off()
png(file.path(figs, "profile_sigma_r.png"), width = 9.6, height = 4.2, units = "in", res = 200); draw(); dev.off()
cat("figures written\n")
