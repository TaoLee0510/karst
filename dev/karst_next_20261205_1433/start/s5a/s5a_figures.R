# s5a_figures.R -- figures of step S5a (PDF and PNG) from the tables of start/s5a/s5a_tables.R.
#   Rscript start/s5a/s5a_figures.R      (from anywhere; reads results/s5a/tables, writes results/s5a/figures)
# Base graphics. Colours: categorical slots 1-3 of the default validated palette (blue, orange, aqua), one per data group,
# fixed order; identity is also given by point shape and a legend.
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
study <- normalizePath(file.path(dirname(this), "..", ".."))
td <- file.path(study, "results", "s5a", "tables"); fd <- file.path(study, "results", "s5a", "figures"); dir.create(fd, showWarnings = FALSE)
rd <- function(f) utils::read.delim(file.path(td, f), stringsAsFactors = FALSE)
GR <- c("TB-D control", "TB-D driver", "TB-O"); COL <- c("#257de0", "#f47230", "#00b894"); PCH <- c(16, 17, 15)
CAPS <- c(1.1, 1.3, 2, 4); INK <- "#333333"; GRID <- "#dddddd"
both <- function(name, w, h, fun) {
  grDevices::pdf(file.path(fd, paste0(name, ".pdf")), width = w, height = h); fun(); grDevices::dev.off()
  grDevices::png(file.path(fd, paste0(name, ".png")), width = w, height = h, units = "in", res = 200); fun(); grDevices::dev.off()
}
axis_caps <- function() axis(1, at = seq_along(CAPS), labels = CAPS, col = GRID, col.ticks = GRID, col.axis = INK)
panel <- function(ylim, ylab, main, log = "") {
  plot(NA, xlim = c(0.7, 4.3), ylim = ylim, xaxt = "n", xlab = "cap level c", ylab = ylab, main = main, bty = "n", col.axis = INK, col.lab = INK,
       cex.main = 0.95, font.main = 1, log = log); axis_caps()
}
lines_by_group <- function(d, ycol) for (g in seq_along(GR)) {
  z <- d[d$study_group == GR[g], ]; z <- z[order(z$cap), ]; x <- match(z$cap, CAPS) + (g - 2) * 0.08
  lines(x, z[[ycol]], col = COL[g], lwd = 2); points(x, z[[ycol]], col = COL[g], pch = PCH[g], cex = 1.2)
}

## Figure 1: how many karyotypes get a lower end above 0, and how often that lower end is at or below the true start
t1 <- rd("T1_main_study_group.tsv"); t1 <- t1[t1$scenario == "unknown", ]
lo <- t1[t1$measure == "lower_Uplus", ]; nu <- t1[t1$measure == "n_Uplus", ]
both("fig1_lower_end_by_cap", 9, 4, function() {
  par(mfrow = c(1, 2), mar = c(4.2, 4.4, 2.6, 1), oma = c(1.6, 0, 0, 0))
  panel(c(0.8, max(nu$pooled, 10) * 1.5), "karyotypes with L > 0 (U+), all data sets", "U+ size, divisions unknown", log = "y")
  nu$pooled[nu$pooled <= 0] <- NA; lines_by_group(nu, "pooled")
  legend("topright", legend = GR, col = COL, pch = PCH, lwd = 2, bty = "n", cex = 0.85, text.col = INK)
  panel(c(0, 1), "share of U+ with L <= true start (pooled)", "Lower side of the range (S-G1b asks 0.95)")
  abline(h = 0.95, col = "#999999", lty = 2); lines_by_group(lo, "pooled")
  mtext("Stored TB-D / TB-O development data, beta 5e-5, steps of 0.1 day; no point: no karyotype in U+ (TB-O has none at any cap)", side = 1, line = 0.3, outer = TRUE, cex = 0.7, col = "#666666", adj = 1)
})

## Figure 2: share of fair data sets that carry a flag
t4 <- rd("T4_share_main_study_group.tsv"); t4 <- t4[t4$scenario == "unknown" & t4$measure == "share_flagged", ]
both("fig2_flag_share_by_cap", 5, 4, function() {
  par(mar = c(4.2, 4.4, 2.6, 1))
  panel(c(0, max(0.1, t4$pooled, na.rm = TRUE) * 1.1), "share of data sets with a flag (pooled)", "Flags on fairly sampled data (S-G2 limit 0.05)")
  abline(h = 0.05, col = "#999999", lty = 2); lines_by_group(t4, "pooled")
  legend("topright", legend = GR, col = COL, pch = PCH, lwd = 2, bty = "n", cex = 0.85, text.col = INK)
})

## Figure 3: lower end against the true start, every karyotype of U+ (expected cells at the first time point, N0 x share), cap 1.1 and 1.3
f <- file.path(td, "T1_uplus_points.tsv")
if (file.exists(f)) {
  p <- utils::read.delim(f, stringsAsFactors = FALSE)
  both("fig3_lower_end_vs_truth", 9, 4.4, function() {
    par(mfrow = c(1, 2), mar = c(4.2, 4.4, 2.6, 1), oma = c(1.6, 0, 0, 0))
    for (cap in c(1.1, 1.3)) {
      z <- p[p$cap == cap, ]; if (!nrow(z)) { plot.new(); title(sprintf("cap %s: no karyotype in U+", cap)); next }
      fl <- 0.01; xx <- pmax(z$N0 * z$x0, fl); yy <- z$N0 * z$L
      r <- range(c(xx, yy, 0.05, 50))
      plot(NA, xlim = r, ylim = r, log = "xy", xlab = "true expected cells at t0, N0 x0 (0 drawn at 0.01)", ylab = "lower end, N0 L", bty = "n",
           main = sprintf("cap %s: U+ karyotypes (n = %d)", cap, nrow(z)), cex.main = 0.95, font.main = 1, col.axis = INK, col.lab = INK)
      abline(0, 1, col = "#999999", lty = 2)
      for (g in seq_along(GR)) { k <- z$study_group == GR[g]; points(xx[k], yy[k], col = COL[g], pch = PCH[g], cex = 0.8) }
      legend("bottomright", legend = c(GR, "L = true start"), col = c(COL, "#999999"), pch = c(PCH, NA), lty = c(NA, NA, NA, 2), bty = "n", cex = 0.8, text.col = INK)
    }
    mtext("Points above the dashed line: lower end above the true start (a miss)", side = 1, line = 0.3, outer = TRUE, cex = 0.7, col = "#666666", adj = 1)
  })
}
cat("figures done\n")
