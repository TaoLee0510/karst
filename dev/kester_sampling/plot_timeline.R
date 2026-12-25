# Run with Rscript from any directory. Requires svglite.
script <- sub("^--file=", "", grep("^--file=", commandArgs(), value = TRUE))
folder <- dirname(normalizePath(script))
samples <- read.delim(file.path(folder, "samples.tsv"))
runs <- read.delim(file.path(folder, "runs.tsv"))
run_samples <- factor(runs$biosample, levels = samples$biosample)
stopifnot(!anyNA(run_samples), !anyDuplicated(samples$biosample), !anyDuplicated(runs$run),
          nrow(samples) == 16L, nrow(runs) == 44L,
          identical(as.integer(table(run_samples)), samples$downloaded_runs))
for (column in c("figure_2d_cells", "toverboom_clustered_cells")) {
  sums <- tapply(runs[[column]], run_samples, sum)
  stopifnot(identical(as.integer(sums), samples[[column]]))
}
stopifnot(all(xor(is.na(samples$figure_2d_cells), is.na(samples$toverboom_clustered_cells))),
          sum(samples$figure_2d_cells, na.rm = TRUE) == 1563L,
          sum(samples$toverboom_clustered_cells, na.rm = TRUE) == 97L)
samples$runs <- samples$downloaded_runs
samples$cells <- ifelse(is.na(samples$figure_2d_cells), samples$toverboom_clustered_cells,
                        samples$figure_2d_cells)

draw_timeline <- function(file) {
  svglite::svglite(file, width = 13.4, height = 7.65, bg = "white")
  on.exit(grDevices::dev.off())
  par(mar = rep(0, 4), xaxs = "i", yaxs = "i", family = "Arial", xpd = NA)
  plot.new()
  plot.window(xlim = c(0, 1340), ylim = c(765, 0))
  ink <- "#203A50"
  muted <- "#4B6271"
  color <- c(APKS1 = "#087B70", APKS2 = "#285E9C", APKS3 = "#AA4F1D",
             A3 = "#61528E", AP1 = "#765724")
  y <- c(APKS1 = 204, APKS2 = 307, APKS3 = 410, A3 = 513, AP1 = 616)
  px <- function(passage) 225 + (passage - 1) * 43
  label <- function(x, y, s, size, col = ink, align = 0, bold = FALSE) {
    text(x, y, labels = s, adj = c(align, 0.5), cex = size / 16.67,
         col = col, font = if (bold) 2 else 1)
  }

  label(34, 38, "Single-cell DNA sampling in Kester organoid cultures", 30, bold = TRUE)
  label(35, 78, "Kester et al. (2022)    /    5 cultures    /    16 harvests    /    44 paired-end sequencing runs", 17, muted)
  segments(34, 108, 1306, 108, col = "#AEBFC7", lwd = 0.9)
  label(35, 134, "Culture passage", 16, muted, bold = TRUE)
  major <- c(1, 5, 10, 15, 20, 25)
  for (p in major) {
    segments(px(p), c(151, y + 37), px(p), c(y - 37, 660),
             col = "#DCE5EA", lwd = 0.7)
    label(px(p), 134, p, 15, muted, align = 0.5)
  }
  for (culture in names(y)) {
    row <- samples[samples$culture == culture, ]
    height <- y[[culture]]
    hue <- color[[culture]]
    label(35, height - 8, culture, 23, hue, bold = TRUE)
    label(35, height + 18, sprintf("%d samples · %d runs", nrow(row), sum(row$runs)), 15, muted)
    segments(px(1), height, px(25), height, col = "#AEC2CA", lwd = 1.4)
    segments(px(1:25), height - 3, px(1:25), height + 3, col = "#9EB4BE", lwd = 0.9)
    for (i in seq_len(nrow(row))) {
      x <- px(row$passage[i])
      n <- row$runs[i]
      points(x, height, pch = 21, bg = hue, col = "white", lwd = 1.8, cex = 1.52)
      label(x, height - 23, sprintf("P%d", row$passage[i]), 17, hue, align = 0.5, bold = TRUE)
      label(x, height + 25, sprintf("%d %s · %d cells", n, if (n == 1) "run" else "runs",
                                   row$cells[i]), 14, align = 0.5)
    }
  }
  segments(34, 675, 1306, 675, col = "#AEBFC7", lwd = 0.9)
  label(35, 705, "Each dot is one harvest. APKS1–3 cell counts come from Figure 2D (1,563 cells across 12 harvests).", 15)
  label(35, 733, "A3 and AP1 cell counts come from the authors’ ToverBoom clustering table (97 cells across 4 harvests).", 15, muted)
}

draw_timeline(file.path(folder, "kester_sampling_timeline.svg"))
