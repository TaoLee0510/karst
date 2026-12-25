# Step 02 figure (local): K-N full-distribution distance (score scale) against the
# half-block seed noise, by source (columns) and horizon (rows), main pairing.
#   Rscript scripts/p1_tv_plot.R     (after p1_diag.R)
# Output p1_salehi/tv_by_source_horizon.pdf
TB <- utils::read.delim("p1_salehi/tv_by_task.tsv", stringsAsFactors = FALSE)
MP <- TB[TB$main_pair & TB$window == "main", ]
src <- sort(unique(MP$source)); hz <- c("(0,15]", "(15,30]", "(30,60]")
grDevices::pdf("p1_salehi/tv_by_source_horizon.pdf", width = 12, height = 7.5)
graphics::par(mfrow = c(3, length(src)), mar = c(2.5, 3.5, 2.5, 0.5), oma = c(2, 2, 3, 0))
ymax <- max(MP$TVQ_KN, na.rm = TRUE)
for (h in hz) for (s in src) {
  d <- MP[MP$source == s & MP$stratum == h, ]
  graphics::plot(NA, xlim = c(0.5, 2.5), ylim = c(0, ymax), xaxt = "n", xlab = "", ylab = "", main = sprintf("%s %s d (n=%d)", s, h, nrow(d)), cex.main = 0.9)
  graphics::axis(1, at = 1:2, labels = c("TV(K,N)", "noise"), cex.axis = 0.8)
  if (nrow(d)) {
    graphics::points(1 + stats::runif(nrow(d), -0.15, 0.15), d$TVQ_KN, pch = 16, cex = 0.7, col = grDevices::adjustcolor("#1f77b4", 0.7))
    graphics::points(2 + stats::runif(nrow(d), -0.15, 0.15), pmax(d$TVQ_K1K2, d$TVQ_N1N2), pch = 16, cex = 0.7, col = grDevices::adjustcolor("#d62728", 0.7))
  }
}
graphics::mtext("TV on the score scale Q (main pairing; noise = max of TV(K1,K2), TV(N1,N2))", outer = TRUE, line = 1)
grDevices::dev.off()
