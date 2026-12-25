# Figures 6 to 8 of report/REP_L2d_coupling_Ver4.md (stage C, section 8: the forecasts), version 2 of the script:
# a copy of R/kn_l2d_cpl_report_fc_fig.R with the reservation mark (double dagger) on the three places where
# the start check of U4 was missed (U4a at -0.5 and +0.25, U4b at -0.25). Files are written as *_Ver2.
# Reads only the small forecast tables of FCS (label l2d_cpl_20261220, score label fcs_u1).
# None of these tables has a column named exactly `split`, so no split-guard reader is needed.
# Usage: Rscript R/kn_l2d_cpl_report_fc_fig_Ver2.R   (run from the study folder)

suppressPackageStartupMessages(library(ggplot2))

fcs <- "results_local/l2d_cpl_dev/fc_score_fcs_u1"
out <- "report/fig_L2d_coupling"
rd  <- function(f) read.delim(file.path(fcs, f), stringsAsFactors = FALSE, check.names = FALSE)

levels_id  <- c("str", "m0p50", "m0p25", "p0p00", "p0p25")
axis_val   <- c(str = -0.593, m0p50 = -0.537, m0p25 = -0.314, p0p00 = -0.152, p0p25 = 0.054)
level_name <- c(str = "str", m0p50 = "-0.5", m0p25 = "-0.25", p0p00 = "0", p0p25 = "+0.25")
forms      <- c("U2", "U3", "U4a", "U4b")
# places where the start check of U4 was missed (report section 4): marked with the reservation sign
dropped    <- data.frame(form = c("U4a", "U4a", "U4b"), set = c("m0p50", "p0p25", "m0p25"), stringsAsFactors = FALSE)
dag        <- "\u2021"
dag_note   <- paste0(dag, " the start check of U4 was missed at this place (report section 4).")

# colours: reference palette slots 1-4 for the forms, slot 7 for T; the default in neutral grey
col_member <- c(U0 = "#666666", U2 = "#257de0", U3 = "#f47230", U4a = "#00b894",
                U4b = "#f2a600", T = "#6a4ce2")
shp_member <- c(U0 = 16, U2 = 15, U3 = 17, U4a = 18, U4b = 25, T = 4)

# tick labels: realised value over the level; str and -0.5 lie 0.056 apart, so their labels lean apart
xlab_txt   <- sprintf("%+.2f\n%s", axis_val, level_name[names(axis_val)])
xlab_hjust <- c(1, 0, 0.5, 0.5, 0.5)

theme_rep <- theme_minimal(base_size = 10) +
  theme(panel.grid.minor = element_blank(),
        panel.grid.major = element_line(colour = "#e6e6e6", linewidth = 0.3),
        strip.text = element_text(face = "bold"),
        legend.position = "bottom")

save_both <- function(p, name, w, h) {
  ggsave(file.path(out, paste0(name, ".pdf")), p, width = w, height = h, device = cairo_pdf)  # cairo: the double dagger needs it
  ggsave(file.path(out, paste0(name, ".png")), p, width = w, height = h, dpi = 200, bg = "white")
}

# ---- Figure 6: D with its interval against the margin, per level, four forms (main reading)
rf <- rd("l2d_cpl_fc_rowF.tsv")
rf <- rf[rf$main %in% c(TRUE, "TRUE") & rf$split_by == "none" & rf$at == "all", ]
stopifnot(nrow(rf) == 20, all(rf$set %in% levels_id))
rf$x <- axis_val[rf$set]
rf$form <- factor(rf$form, levels = forms)
mk6 <- merge(rf, dropped, by = c("form", "set"))
mk6$ytxt <- pmax(mk6$D_high, mk6$margin) + 0.008
p6 <- ggplot(rf, aes(x = x)) +
  geom_hline(yintercept = 0, colour = "#999999", linewidth = 0.3) +
  geom_errorbar(aes(ymin = -margin, ymax = margin), width = 0.05, colour = "#bdbdbd", linewidth = 2.2) +
  geom_errorbar(aes(ymin = D_low, ymax = D_high, colour = form), width = 0.025, linewidth = 0.6) +
  geom_point(aes(y = D, colour = form, shape = form), size = 2.2) +
  geom_text(data = mk6, aes(y = ytxt, label = dag, colour = form), vjust = 0, size = 4.5) +
  facet_wrap(~form, nrow = 1) +
  scale_colour_manual(values = col_member[forms], guide = "none") +
  scale_shape_manual(values = shp_member[forms], guide = "none") +
  scale_x_continuous(breaks = axis_val, labels = xlab_txt) +
  scale_y_continuous(expand = expansion(mult = c(0.05, 0.12))) +
  labs(x = "realised coupling at the frequent karyotypes (level below)",
       y = "D, nat per cell (form minus default; above 0: form better)",
       title = "Forecasts: D and its 95% interval (colour) against the margin, ±0.10 of the headroom (grey bar)",
       subtitle = paste("Oracle arm, event-free, both simulators, horizons pooled; median over 15 bases. Every row is 'none'.", dag_note, sep = "\n")) +
  theme_rep + theme(axis.text.x = element_text(size = 7, hjust = xlab_hjust))
save_both(p6, "fig6_fc_D_margin_Ver2", 10, 4)

# ---- Figure 7: D as a share of the headroom per level, with the trend slopes written in each panel
rf$ratio_pc <- 100 * rf$ratio; rf$rlo <- 100 * rf$ratio_low; rf$rhi <- 100 * rf$ratio_high
tr <- rd("l2d_cpl_fc_trend.tsv")
tr <- tr[tr$group == "cpl", ]
lab <- do.call(rbind, lapply(forms, function(f) {
  g <- function(k) tr[tr$form == f & tr$trend == k, ]
  t1 <- g("trend1"); tp <- g("paired"); t2 <- g("trend2")
  data.frame(form = f, label = sprintf(
    "trend 1: %.3f [%.3f, %.3f]\npaired: %.3f [%.3f, %.3f]\ntrend 2: %.3f [%.3f, %.3f]",
    t1$slope, t1$low, t1$high, tp$slope, tp$low, tp$high, t2$slope, t2$low, t2$high))
}))
lab$form <- factor(lab$form, levels = forms)
mk7 <- merge(rf, dropped, by = c("form", "set"))
mk7$ytxt <- mk7$rhi + 0.3
p7 <- ggplot(rf, aes(x = x)) +
  geom_hline(yintercept = 0, colour = "#999999", linewidth = 0.3) +
  geom_hline(yintercept = c(-10, 10), colour = "#bdbdbd", linetype = "dashed", linewidth = 0.3) +
  geom_errorbar(aes(ymin = rlo, ymax = rhi, colour = form), width = 0.025, linewidth = 0.6) +
  geom_point(aes(y = ratio_pc, colour = form, shape = form), size = 2.2) +
  geom_text(data = mk7, aes(y = ytxt, label = dag, colour = form), vjust = 0, size = 4.5) +
  geom_text(data = lab, aes(x = -0.62, y = 9, label = label), hjust = 0, vjust = 1, size = 2.4,
            colour = "#191919", lineheight = 0.95) +
  facet_wrap(~form, nrow = 1) +
  scale_colour_manual(values = col_member[forms], guide = "none") +
  scale_shape_manual(values = shp_member[forms], guide = "none") +
  scale_x_continuous(breaks = axis_val, labels = xlab_txt) +
  coord_cartesian(ylim = c(-2, 10)) +
  labs(x = "realised coupling at the frequent karyotypes (level below)",
       y = "D / headroom, % (dashed: the margin, 10%)",
       title = "Forecasts: D as a share of the headroom, and the trends along the levels",
       subtitle = paste(paste("Trend 1 and the paired slope: nat per cell per unit of coupling; trend 2: D / headroom per unit of coupling.",
                        "All three in favour of the form for every form.",
                        sep = " "),
                  paste("The trends of U4a and U4b use all five levels, including the places marked", dag,
                        "(start check of U4 missed, report section 4)."), sep = "\n")) +
  theme_rep + theme(axis.text.x = element_text(size = 7, hjust = xlab_hjust))
save_both(p7, "fig7_fc_trends_Ver2", 10, 4)

# ---- Figure 8: Tao's point, karyotypes without data beside a frequent one (horizons pooled)
ms <- rd("l2d_cpl_fc_missing.tsv")
ms <- ms[ms$set %in% levels_id & ms$split_by == "none" & ms$at == "all", ]
mem_map <- c(U0 = "U0", U2 = "U2", U3 = "U3", U4a = "U4a", U4b = "U4b", T = "T")
pick <- function(grp, qty, title) {
  d <- ms[ms$group == grp & ms$quantity == qty & ms$member %in% names(mem_map), ]
  d$panel <- title
  d
}
d8 <- rbind(pick("good", "little", "too little on the good ones"),
            pick("all", "much", "too much on all"),
            pick("all", "total", "total error"))
d8$member <- factor(d8$member, levels = names(mem_map))
d8$panel <- factor(d8$panel, levels = c("too little on the good ones", "too much on all", "total error"))
off <- c(U0 = -0.010, U2 = -0.006, U3 = -0.002, U4a = 0.002, U4b = 0.006, T = 0.010)
d8$x <- axis_val[d8$set] + off[as.character(d8$member)]
mk8 <- merge(d8, setNames(dropped, c("member", "set")), by = c("member", "set"))
ptrue <- ms[ms$group == "good" & ms$quantity == "p" & ms$member == "truth", ]
ptrue$panel <- factor("too little on the good ones", levels = levels(d8$panel))
ptrue$x <- axis_val[ptrue$set]
p8 <- ggplot(d8, aes(x = x, y = median, colour = member, shape = member)) +
  geom_point(data = ptrue, aes(x = x, y = median), inherit.aes = FALSE, shape = 95, size = 7, colour = "#191919") +
  geom_errorbar(aes(ymin = low, ymax = high), width = 0, linewidth = 0.4) +
  geom_point(size = 1.8) +
  geom_text(data = mk8, aes(y = high, label = dag), vjust = -0.1, size = 4, show.legend = FALSE) +
  facet_wrap(~panel, nrow = 1, scales = "free_y") +
  scale_colour_manual(values = col_member, name = NULL,
                      labels = c(U0 = "default (U0)", U2 = "U2", U3 = "U3", U4a = "U4a", U4b = "U4b",
                                 T = "true landscape (T)")) +
  scale_shape_manual(values = shp_member, name = NULL,
                     labels = c(U0 = "default (U0)", U2 = "U2", U3 = "U3", U4a = "U4a", U4b = "U4b",
                                T = "true landscape (T)")) +
  scale_x_continuous(breaks = axis_val, labels = xlab_txt) +
  expand_limits(y = 0) +
  labs(x = "realised coupling at the frequent karyotypes (level below)",
       y = "share of the true population at the horizon",
       title = "Karyotypes without data beside a frequent one: what each forecast puts there too little and too much",
       subtitle = paste(paste("Missing sides with a map value; median over bases, 95% interval; horizons pooled.",
                        "Black dash: true share on the good ones.", sep = " "),
                  dag_note, sep = "\n")) +
  theme_rep + theme(axis.text.x = element_text(size = 7, hjust = xlab_hjust))
save_both(p8, "fig8_fc_missing_Ver2", 10, 4.2)

cat("figures written:", file.path(out, c("fig6_fc_D_margin_Ver2", "fig7_fc_trends_Ver2", "fig8_fc_missing_Ver2")), sep = "\n")
