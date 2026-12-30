# Step `alfak_windows_plot`: Fig. 2c on the ALFA-K windows (three panels).
# Ported from the old alfak_windows/plot.R. Changes: the first panel and the
# reference curves come from this round (the audit's own selections and
# tables/salehi_reference.Rds) instead of report Ver10's data.json; labels in
# English; PDF and PNG written by ggsave (no pdftoppm, no Mac font).
#
#   Rscript alfak_windows/plot.R -

chain_dir <- dirname(dirname(normalizePath(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1]))))
source(file.path(chain_dir, "R", "common.R"))
library(ggplot2)
step <- "alfak_windows_plot"
inputs <- f2c_need(c(file.path(F2C$aw, "aligned_daughters.tsv"), file.path(F2C$audit, "daughter_angles.tsv"),
                     file.path(F2C$tables, "salehi_reference.Rds")))
stem <- file.path(F2C$aw, "fig2c_alfak_windows")
outputs <- paste0(stem, c(".pdf", ".png"))
f2c_skip_if_done(step)

x <- f2c_read_tsv(inputs[1])
audit <- f2c_read_tsv(inputs[2])
refs <- f2c_reference_curves()
k0 <- audit$plotted_angle_KARST[!is.na(audit$plotted_angle_KARST)]
a0 <- audit$plotted_angle_ALFAK[!is.na(audit$plotted_angle_ALFAK)]
if (!isTRUE(all.equal(sort(x$alfak_angle), sort(a0), tolerance = 0)) || !nrow(x) || !length(k0))
  stop("aligned ALFA-K angles differ from the audit's selection", call. = FALSE)
labels <- c(sprintf("Each method's own selection\nKARST n = %d  |  ALFA-K n = %d", length(k0), length(a0)),
            sprintf("Same start and end\neach method's minobs  |  n = %d pairs", nrow(x)),
            sprintf("Same threshold too\nALFA-K's minobs  |  n = %d pairs", nrow(x)))
series <- c("KARST", "ALFA-K dev2", "Sister passages", "Unrelated lineages", "Random directions")
panel_data <- function(i, k, a) {
  p <- labels[i]
  rbind(f2c_curve(refs$forked, series[3], p), f2c_curve(refs$unrelated, series[4], p, FALSE),
        f2c_curve(refs$theoretical, series[5], p, FALSE), f2c_curve(a, series[2], p), f2c_curve(k, series[1], p))
}
dat <- rbind(panel_data(1, k0, a0), panel_data(2, x$karst_angle_own, x$alfak_angle),
             panel_data(3, x$karst_angle_matched, x$alfak_angle))
dat$panel <- factor(dat$panel, levels = labels)
dat$series <- factor(dat$series, levels = series)
pal <- setNames(c("#d85422", "#206dc0", "#aaafb2", "#5d8b79", "#666969"), series)
types <- setNames(c("solid", "solid", "longdash", "dotdash", "dotted"), series)
g <- ggplot(dat, aes(angle, fraction, colour = series, linetype = series, group = series)) +
  geom_vline(xintercept = 90, colour = "#d2d7d7", linewidth = 0.3) +
  geom_hline(yintercept = 0.5, colour = "#e1e4e4", linewidth = 0.3) +
  geom_path(data = subset(dat, !(series %in% c("KARST", "ALFA-K dev2"))), linewidth = 0.52) +
  geom_path(data = subset(dat, series %in% c("KARST", "ALFA-K dev2")), linewidth = 0.92) +
  facet_wrap(~panel, nrow = 1) +
  scale_colour_manual(values = pal, limits = series, drop = FALSE, name = NULL) +
  scale_linetype_manual(values = types, limits = series, drop = FALSE, name = NULL) +
  scale_x_continuous(limits = c(0, 180), breaks = c(0, 45, 90, 135, 180), expand = c(0, 0)) +
  scale_y_continuous(limits = c(0, 1), breaks = seq(0, 1, .25), labels = scales::label_percent(accuracy = 1),
                     expand = c(0, 0)) +
  labs(title = "Fig. 2c  |  Two training time points",
       subtitle = "The same ALFA-K dev2 forecasts appear in all three panels.",
       x = "Angle between predicted and observed change (degrees)", y = "Cumulative frequency") +
  theme_classic(base_size = 12) +
  theme(plot.title = element_text(size = 19, face = "bold", margin = margin(b = 5)),
        plot.subtitle = element_text(size = 11.5, colour = "#414a50", margin = margin(b = 8)),
        strip.background = element_blank(),
        strip.text = element_text(size = 11, face = "bold", lineheight = 1.22, hjust = 0, margin = margin(t = 8, b = 10)),
        axis.line = element_line(linewidth = .35, colour = "#737b80"),
        axis.ticks = element_line(linewidth = .3, colour = "#737b80"),
        axis.text = element_text(size = 10, colour = "#363e44"), axis.title = element_text(size = 11),
        axis.title.x = element_text(margin = margin(t = 9)), axis.title.y = element_text(margin = margin(r = 9)),
        legend.position = "top", legend.justification = "left", legend.box.just = "left",
        legend.text = element_text(size = 10), legend.key.width = grid::unit(1.0, "cm"),
        legend.margin = margin(1, 0, 5, 0), panel.spacing.x = grid::unit(1.2, "lines"),
        plot.margin = margin(15, 17, 12, 14), plot.title.position = "plot")
f2c_save_plot(g, stem, 12.2, 5.25)
f2c_mark_done(step, inputs, outputs)
