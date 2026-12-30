# Step `nfp_plot`: the full-population Fig. 2c (three panels). Ported from the
# old plot.R; reference curves from this round's tables/salehi_reference.Rds
# instead of report Ver10's data.json, counts in the subtitle from the data,
# PDF and PNG by ggsave.
#
#   Rscript native_full_population/plot.R -

chain_dir <- dirname(dirname(normalizePath(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1]))))
source(file.path(chain_dir, "R", "common.R"))
library(ggplot2)
step <- "nfp_plot"
inputs <- f2c_need(c(file.path(F2C$nfp, "daughter_angles.tsv"), file.path(F2C$tables, "salehi_reference.Rds")))
stem <- file.path(F2C$nfp, "fig2c_full_population")
outputs <- paste0(stem, c(".pdf", ".png"))
f2c_skip_if_done(step)

pts <- f2c_read_tsv(inputs[1])
refs <- f2c_reference_curves()
methods <- c("KARST", "ALFA-K", "Sister passages", "Unrelated lineages", "Random directions")
columns <- c("karst_abm_full", "karst_abm_domain", "karst_export_full_score")
headings <- c("Direct fit, full parent", "Direct fit, fitted-domain parent", "Archived minobs export")
panel <- function(label, k) {
  rbind(f2c_curve(k, methods[1], label), f2c_curve(pts$alfak, methods[2], label), f2c_curve(refs$forked, methods[3], label),
        f2c_curve(refs$unrelated, methods[4], label, FALSE), f2c_curve(refs$theoretical, methods[5], label, FALSE))
}
stopifnot(nrow(pts) > 0, all(columns %in% names(pts)))
labels <- vapply(seq_along(columns), function(i) {
  sprintf("%s\nMedian   KARST %.1f deg   /   ALFA-K %.1f deg", headings[i], median(pts[[columns[i]]]), median(pts$alfak))
}, character(1))
dat <- do.call(rbind, lapply(seq_along(columns), function(i) panel(labels[i], pts[[columns[i]]])))
dat$panel <- factor(dat$panel, levels = labels)
dat$series <- factor(dat$series, levels = methods)
cols <- setNames(c("#cb5524", "#1c68a6", "#949b9e", "#70877c", "#737378"), methods)
types <- setNames(c("solid", "solid", "longdash", "dotdash", "dotted"), methods)
g <- ggplot(dat, aes(angle, fraction, colour = series, linetype = series, group = series)) +
  geom_hline(yintercept = .5, linewidth = .35, colour = "#d7dcdc") +
  geom_vline(xintercept = 90, linewidth = .35, colour = "#c6cece") +
  geom_path(data = subset(dat, series %in% methods[3:5]), linewidth = .57) +
  geom_path(data = subset(dat, series %in% methods[1:2]), linewidth = .98) +
  facet_wrap(~panel, nrow = 1) +
  scale_colour_manual(values = cols, limits = methods, name = NULL) +
  scale_linetype_manual(values = types, limits = methods, name = NULL) +
  scale_x_continuous(breaks = seq(0, 180, 45), limits = c(0, 180), expand = c(0, 0)) +
  scale_y_continuous(breaks = seq(0, 1, .25), labels = scales::label_percent(accuracy = 1), limits = c(0, 1),
                     expand = c(0, 0)) +
  labs(title = "Fig. 2c   |   Forecast direction from two training time points",
       subtitle = sprintf("%d aligned training windows  |  %d paired daughters  |  Both methods scored against all observed cells",
                          length(unique(pts$window)), nrow(pts)),
       x = "Angle between predicted and observed change (degrees)", y = "Cumulative fraction of daughters",
       caption = "All panels use the Ver10 agent-based simulator. ALFA-K forecasts and the three reference curves are shared across panels.") +
  theme_classic(base_size = 12) +
  theme(plot.title.position = "plot", plot.caption.position = "plot",
        plot.title = element_text(size = 20, face = "bold", margin = margin(b = 4)),
        plot.subtitle = element_text(size = 11.7, colour = "#3f4c53", margin = margin(b = 7)),
        strip.background = element_blank(),
        strip.text = element_text(face = "bold", size = 11, lineheight = 1.3, hjust = 0, margin = margin(t = 5, b = 12)),
        panel.spacing.x = grid::unit(1.4, "lines"), axis.text = element_text(size = 10, colour = "#36424a"),
        axis.line = element_line(colour = "#69747a", linewidth = .35), axis.ticks = element_line(linewidth = .35),
        axis.title.x = element_text(margin = margin(t = 9)), axis.title.y = element_text(margin = margin(r = 8)),
        legend.position = "top", legend.justification = "left", legend.text = element_text(size = 10.5),
        legend.key.width = grid::unit(1, "cm"), legend.margin = margin(1, 0, 4, 0),
        plot.caption = element_text(size = 9.5, colour = "#49565b", hjust = 0, margin = margin(t = 12)),
        plot.margin = margin(14, 18, 11, 15))
f2c_save_plot(g, stem, 12.35, 5.25)
f2c_mark_done(step, inputs, outputs)
