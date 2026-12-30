# Plot the scheduled time points against the paired simulator trajectories.
suppressPackageStartupMessages({
  library(data.table)
  library(ggplot2)
  library(patchwork)
})
home <- Sys.getenv("ROUND_HOME", getwd())
tab <- file.path(home, "tables", "wp4")
fig <- file.path(home, "figures", "wp4")
dir.create(fig, recursive = TRUE, showWarnings = FALSE)
tr <- fread(file.path(tab, "sim_timelines.tsv"))
windows <- fread(file.path(tab, "sim_windows.tsv"))
simulators <- c(abm_alfak = "alfak's ABM simulator", abm_karst = "KARST's ABM simulator")
metrics <- c(mean_fitness = "Mean fitness", dominant = "Dominant share", turnover_30d = "30-day turnover",
             shannon = "Shannon diversity", cells = "Population size", clones = "Distinct karyotypes")
tr[, (names(metrics)) := lapply(.SD, as.numeric), .SDcols = names(metrics)]
colour <- c("alfak's ABM simulator" = "#B05236", "KARST's ABM simulator" = "#245777")
for (x in list(tr, windows)) {
  stopifnot(all(x$simulator %in% names(simulators)))
  x[, simulator := factor(simulators[simulator], levels = simulators)]
}
stopifnot(!anyDuplicated(windows$dataset_id))
designs <- unique(windows[, .(set, design)])
setorder(designs, set, design)
designs[, row := seq_len(.N), by = set]
graphics_theme <- theme_minimal(base_size = 11) +
  theme(panel.grid.minor = element_blank(), panel.grid.major.x = element_line(colour = "#E3E8EB"),
        strip.text = element_text(face = "bold"), axis.title.y = element_blank(),
        legend.position = "none", plot.title = element_text(face = "bold"))

timeline_plot <- function(landscape, design_set) {
  w <- copy(windows[landscape_id == landscape & set == design_set])
  d <- melt(tr[landscape_id == landscape], id.vars = c("simulator", "day"),
            measure.vars = names(metrics), variable.name = "metric")
  d[, metric := factor(metrics[metric], levels = metrics)]
  w[designs, row := i.row, on = c("set", "design")]
  points <- w[!is.na(days) & nzchar(days),
              .(day = as.numeric(strsplit(days, ";", fixed = TRUE)[[1L]])),
              by = .(dataset_id, simulator, row, status)]
  complete <- w[is.finite(first_day) & is.finite(last_day)]
  stopifnot(all(table(w$simulator) == if (design_set == "U0") 13L else 72L),
            nrow(points) == sum(w[!is.na(days) & nzchar(days), lengths(strsplit(days, ";", fixed = TRUE))]))
  x_axis <- scale_x_continuous(limits = range(c(d$day, points$day), finite = TRUE),
                                breaks = seq(0, 2520, by = 360), expand = expansion(mult = 0.025))
  a <- ggplot(d[is.finite(value)], aes(day, value, colour = simulator)) +
    geom_line(linewidth = 0.44) + x_axis +
    scale_colour_manual(values = colour) + facet_grid(metric ~ simulator, scales = "free_y", switch = "y") +
    labs(title = paste(design_set, "paired trajectories", landscape), x = NULL) + graphics_theme +
    theme(axis.text.x = element_blank(), strip.placement = "outside",
          strip.text.y.left = element_text(angle = 0, hjust = 1))
  b <- ggplot(complete) +
    geom_segment(aes(x = first_day, xend = last_day, y = row, yend = row, colour = simulator,
                     linetype = status == "ok"), alpha = 0.7, linewidth = if (design_set == "U0") 0.45 else 0.26) +
    geom_point(data = points, aes(day, row, colour = simulator, shape = status == "ok"),
               alpha = 0.8, size = if (design_set == "U0") 1.3 else 0.56) +
    facet_grid(. ~ simulator) + x_axis + scale_colour_manual(values = colour) +
    scale_shape_manual(values = c("FALSE" = 4, "TRUE" = 16)) +
    scale_linetype_manual(values = c("FALSE" = "dashed", "TRUE" = "solid")) +
    labs(x = "Days since the trajectory began",
         caption = paste0("One row per window, ordered by design. Dots mark time points given to the fits.\n",
                           "Dashed lines and crosses mark eligibility failures. The schedule table includes windows without recorded days.")) +
    graphics_theme + scale_y_continuous(breaks = if (design_set == "U0") c(1, 7, 13) else c(1, 24, 48, 72)) +
    theme(strip.text.x = element_blank(), plot.caption = element_text(hjust = 0, colour = "#394C58"))
  a / b + plot_layout(heights = c(6, if (design_set == "U0") 1.75 else 2.7))
}

examples <- c(U0 = "G-w0p8__L001", U1 = "G-w0p8__L001")
for (set in names(examples)) {
  p <- timeline_plot(examples[[set]], set)
  name <- paste0("timeline_", tolower(set))
  ggsave(file.path(fig, paste0(name, ".pdf")), p, width = 12, height = 11)
  ggsave(file.path(fig, paste0(name, ".png")), p, width = 12, height = 11, dpi = 180)
}
landscapes <- sort(unique(windows[set == "U1", landscape_id]))
stopifnot(length(landscapes) == 30L, nrow(windows[set == "U1"]) == 4320L)
pdf(file.path(fig, "timeline_u1_atlas.pdf"), width = 12, height = 11)
for (id in landscapes) print(timeline_plot(id, "U1"))
dev.off()
fwrite(designs[order(set, design)], file.path(tab, "sim_window_designs.tsv"), sep = "\t", na = "NA")
cat(length(landscapes), "paired U1 timelines and", nrow(windows), "scheduled U0/U1 windows\n")
