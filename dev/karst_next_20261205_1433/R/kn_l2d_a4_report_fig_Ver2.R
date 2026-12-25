# Figures of report/REP_L2d_forecast_vs_alfak_Ver2.md (line L2d, Amendment 4, step 4.3b).
# Against the first version: the start-check mark also in figure 1 (lower panel), figure 2 and figure 5.
# Reads only the score tables a4_cells, a4_place and a4_pairs. No number is computed here apart from
# drawing positions and 100 * margin / gamma (= 10%).
# Use, from the study folder: Rscript --vanilla R/kn_l2d_a4_report_fig_Ver2.R [score folder] [output folder]
suppressPackageStartupMessages({library(ggplot2); library(patchwork)})
a <- commandArgs(TRUE)
S   <- if (length(a) >= 1) a[1] else "results_local/l2d_a4_recompute/input/score_s2"
OUT <- if (length(a) >= 2) a[2] else "report/fig_L2d_vs_alfak_Ver2"
dir.create(OUT, showWarnings = FALSE, recursive = TRUE)
rd <- function(f) read.delim(file.path(S, paste0(f, ".tsv")), quote = "", strip.white = TRUE,
                             stringsAsFactors = FALSE)
cells <- rd("a4_cells"); place <- rd("a4_place"); pairs <- rd("a4_pairs")

mem <- c(K0 = "Default KARST", U1 = "Shared scale", U2 = "Split at reference", U3 = "Split everywhere",
         U4a = "Learned, from 0.5", U4b = "Learned, from 0.1", Astar = "alfak (chosen build)")
colr <- setNames(c("#191919", "#257de0", "#f47230", "#00b894", "#f2a600", "#ee7fac", "#6a4ce2"), mem)
shp  <- setNames(c(16, 15, 17, 18, 6, 8, 4), mem)
main <- c(own_pool3 = "Own landscapes\nwith a driver event", cpl_str = "Coupling:\nstrongest",
          cpl_m0p50 = "Coupling\nset at -0.50", cpl_m0p25 = "Coupling\nset at -0.25",
          cpl_p0p00 = "Coupling\nset at 0", cpl_p0p25 = "Coupling\nset at +0.25")
marked <- c("cpl_m0p50 U4a", "cpl_p0p25 U4a", "cpl_str U4b", "cpl_m0p50 U4b", "cpl_m0p25 U4b")
num <- function(d, v) { for (k in v) d[[k]] <- suppressWarnings(as.numeric(d[[k]])); d }
cells <- num(cells, c("D", "D_low", "D_high", "margin", "pct", "pct_low", "pct_high"))

th <- theme_minimal(base_size = 11) +
  theme(panel.grid.major.x = element_blank(), panel.grid.minor = element_blank(),
        panel.grid.major.y = element_line(colour = "#e7e7e7", linewidth = 0.3),
        text = element_text(colour = "#191919"), axis.text = element_text(colour = "#444444"),
        plot.title = element_text(size = 11.5, face = "bold"), plot.subtitle = element_text(size = 9.5, colour = "#444444"),
        strip.text = element_text(size = 10.5, face = "bold", hjust = 0), legend.position = "bottom",
        legend.title = element_blank(), plot.background = element_rect(fill = "white", colour = NA),
        panel.spacing = unit(14, "pt"))
key <- function(n) guides(colour = guide_legend(nrow = n), shape = guide_legend(nrow = n))
sc <- function() list(scale_colour_manual(values = colr, breaks = unname(mem)), scale_shape_manual(values = shp, breaks = unname(mem)))
dg <- position_dodge(width = 0.75)
pts <- function() list(geom_linerange(position = dg, linewidth = 0.7), geom_point(position = dg, size = 2.1))
sav <- function(p, f, w, h) {
  if (inherits(p, "patchwork")) p <- p + plot_annotation(theme = th + theme(legend.position = "bottom"))
  ggsave(file.path(OUT, paste0(f, ".pdf")), p, width = w, height = h, device = grDevices::cairo_pdf)
  ggsave(file.path(OUT, paste0(f, ".png")), p, width = w, height = h, dpi = 200, device = ragg::agg_png)
}
ddg <- function(d, y) {                      # the start-check mark above the interval
  d$lab <- ifelse(paste(d$cell, d$form) %in% marked, "\u2021", "")
  geom_text(data = d, aes(y = .data[[y]], label = lab), position = dg, vjust = -0.35, size = 3.4,
            colour = "#191919", show.legend = FALSE)
}

## Figure 1: the six main sets, every KARST member against alfak ---------------------------------
d1 <- subset(cells, main_cell & reading == "main" & list == "main" & question %in% c("A", "B"))
d1$set <- factor(main[d1$cell], main); d1$member <- factor(mem[d1$form], mem)
p1a <- ggplot(d1, aes(set, D, ymin = D_low, ymax = D_high, colour = member, shape = member)) +
  geom_hline(yintercept = 0, colour = "#777777", linewidth = 0.4) + pts() + ddg(d1, "D_high") + sc() + th + key(1) +
  scale_y_continuous(expand = expansion(mult = c(0.03, 0.08))) +
  labs(x = NULL, y = "Nat per cell", title = "Score of KARST minus score of alfak",
       subtitle = "Above 0: KARST forecasts better. Median over base landscapes, 99% interval.")
p1b <- ggplot(d1, aes(set, pct, ymin = pct_low, ymax = pct_high, colour = member, shape = member)) +
  geom_hline(yintercept = 0, colour = "#777777", linewidth = 0.4) +
  geom_hline(yintercept = 10, colour = "#777777", linewidth = 0.4, linetype = 2) +
  pts() + ddg(d1, "pct_high") + sc() + th + key(1) +
  scale_y_continuous(expand = expansion(mult = c(0.03, 0.08))) +
  annotate("text", x = 0.45, y = 10, label = "10% line", hjust = 0, vjust = -0.5, size = 3, colour = "#444444") +
  labs(x = NULL, y = "% of the possible gain", title = "The same, as a share of the possible gain",
       subtitle = "100% = the forecast from the true landscape. \"Better\" needs a median above 10% and a 99% interval of the difference above 0.")
sav(p1a / p1b + plot_layout(guides = "collect"), "fig1_main_sets_vs_alfak", 11, 8.2)

## Figure 4: by day, rate or level ----------------------------------------------------------------
own <- c(own_r1 = "5e-5\n(beside)", own_lit1 = "1.1e-4", own_lit2 = "4.9e-4", own_lit3 = "2.2e-3")
cpl <- c(cpl_str = "strongest", cpl_m0p50 = "-0.50", cpl_m0p25 = "-0.25", cpl_p0p00 = "0", cpl_p0p25 = "+0.25")
days <- c(day11 = "Day 11", day26 = "Day 26", day70 = "Day 70")
byday <- function(lv, xlab, ttl, sub) {
  d <- subset(cells, cell %in% names(lv) & reading %in% names(days) & list == "main" & question %in% c("A", "B"))
  d$set <- factor(lv[d$cell], lv); d$member <- factor(mem[d$form], mem); d$day <- factor(days[d$reading], days)
  ggplot(d, aes(set, D, ymin = D_low, ymax = D_high, colour = member, shape = member)) +
    geom_hline(yintercept = 0, colour = "#777777", linewidth = 0.4) + pts() + ddg(d, "D_high") +
    facet_wrap(~day, nrow = 1) + sc() + th + key(1) +
    scale_y_continuous(expand = expansion(mult = c(0.03, 0.08))) +
    labs(x = xlab, y = "Nat per cell", title = ttl, subtitle = sub)
}
p2 <- byday(own, "Missegregation rate of the population",
            "Own landscapes: score of KARST minus score of alfak",
            "Median, 99% interval. At 1.1e-4 to 2.2e-3: landscapes with a driver event (8, 7 and 8 bases; with 7 no word is given). At 5e-5: all landscapes (30).") /
      byday(cpl, "Coupling level of the landscape (rate 4.9e-4)",
            "Coupled landscapes: score of KARST minus score of alfak",
            "Median over 25 bases, 99% interval.") + plot_layout(guides = "collect")
sav(p2, "fig4_by_day_vs_alfak", 12, 8.6)

## Figure 3: the forms against the default, with the 10% margin -------------------------------------
d3 <- subset(cells, main_cell & reading == "main" & list == "main" & question == "C")
d3$set <- factor(main[d3$cell], main); d3$member <- factor(mem[d3$form], mem)
mg <- unique(d3[c("cell", "set", "margin")]); mg$x <- as.integer(mg$set)
p3 <- function(zoom) {
  g <- ggplot(d3, aes(set, D, ymin = D_low, ymax = D_high, colour = member, shape = member))
  if (!zoom) g <- g + geom_rect(data = mg, aes(xmin = x - 0.45, xmax = x + 0.45, ymin = -margin, ymax = margin),
                                inherit.aes = FALSE, fill = "#efefef", colour = "#c2c2c2", linewidth = 0.3)
  g <- g + geom_hline(yintercept = 0, colour = "#777777", linewidth = 0.4) + pts() + sc() + th + key(1) +
    labs(x = NULL, y = "Nat per cell")
  if (zoom) g + ddg(d3, "D_high") + scale_y_continuous(expand = expansion(mult = c(0.03, 0.1))) +
    labs(title = "The same differences, enlarged", subtitle = "Every interval lies inside the grey boxes above.")
  else g + labs(title = "Score of KARST with a form minus score of default KARST",
                subtitle = "Median over base landscapes, 95% interval. Grey box: plus or minus 10% of the possible gain over the default.")
}
sav(p3(FALSE) / p3(TRUE) + plot_layout(guides = "collect"), "fig3_forms_vs_default", 11, 8.2)

## Figure 2: places against the neutral forecast and against "no change" ------------------------------
d4 <- subset(place, cell %in% names(main) & reading == "main")
d4 <- num(d4, c("D", "D_low", "D_high"))
d4$form <- d4$member; d4$set <- factor(main[d4$cell], main); d4$member <- factor(mem[d4$member], mem)
p4 <- function(ag, ttl, sub) ggplot(subset(d4, against == ag),
    aes(set, D, ymin = D_low, ymax = D_high, colour = member, shape = member)) +
  geom_hline(yintercept = 0, colour = "#777777", linewidth = 0.4) + pts() + ddg(subset(d4, against == ag), "D_high") + sc() + th + key(1) +
  scale_y_continuous(expand = expansion(mult = c(0.03, 0.08))) +
  labs(x = NULL, y = "Nat per cell", title = ttl, subtitle = sub)
sav(p4("N", "Score minus the score of the neutral forecast (all karyotypes equally fit)",
       "0 = as good as assuming equal fitness. Below 0: worse. Median over base landscapes, 95% interval.") /
    p4("P", "Score minus the score of \"no change\" (the starting cells stay as they are)",
       "0 = as good as no change. Below 0: worse. Median over base landscapes, 95% interval.") + plot_layout(guides = "collect"), "fig2_places", 11, 8.2)

## Figure 5: the ten pairs of forms ---------------------------------------------------------------------
sh <- c(U1 = "Shared scale", U2 = "Split at reference", U3 = "Split everywhere", U4a = "Learned, from 0.5", U4b = "Learned, from 0.1")
d5 <- num(subset(pairs, reading == "main"), c("D", "D_low", "D_high"))
o <- unique(d5$pair); pl <- vapply(strsplit(o, "-"), function(z) paste0(sh[z[1]], " minus\n", tolower(sh[z[2]])), "")
d5$pl <- factor(pl[match(d5$pair, o)], rev(pl)); d5$set <- factor(gsub("\n", " ", main[d5$cell]), gsub("\n", " ", main))
d5$shown <- factor(ifelse(d5$sign == "no difference shown", "95% interval reaches 0", "95% interval on one side of 0"),
                   c("95% interval on one side of 0", "95% interval reaches 0"))
z5 <- strsplit(d5$pair, "-")               # marked if one of the two forms is at a marked level
d5$lab <- ifelse(mapply(function(ce, z) any(paste(ce, z) %in% marked), d5$cell, z5), "\u2021", "")
p5 <- ggplot(d5, aes(D, pl, xmin = D_low, xmax = D_high, colour = shown, shape = shown)) +
  geom_vline(xintercept = 0, colour = "#777777", linewidth = 0.4) + geom_linerange(linewidth = 0.7) + geom_point(size = 2.1, fill = "white") +
  geom_text(aes(x = D_high, label = lab), hjust = -0.6, size = 3.4, colour = "#191919", show.legend = FALSE) +
  facet_wrap(~set, nrow = 2, scales = "free_x") + th +
  scale_colour_manual(values = c("#257de0", "#8a8a8a")) + scale_shape_manual(values = c(16, 21)) +
  scale_x_continuous(n.breaks = 4, expand = expansion(mult = c(0.05, 0.1))) +
  theme(panel.grid.major.x = element_line(colour = "#e7e7e7", linewidth = 0.3), panel.grid.major.y = element_blank()) +
  labs(x = "Nat per cell (each panel has its own scale)", y = NULL, title = "The forms against each other",
       subtitle = "First form minus second. Median over base landscapes, 95% interval. 60 readings: about 3 would show a sign by chance if no pair differed.")
sav(p5, "fig5_pairs", 12, 8.2)
cat("figures written to", OUT, "\n")
