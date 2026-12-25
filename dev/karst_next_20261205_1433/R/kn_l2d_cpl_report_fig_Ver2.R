# kn_l2d_cpl_report_fig_Ver2.R | line L2d, step C.16a_fix: figure 1 of report/REP_L2d_coupling_Ver2.md, with the dagger marks (check item W9).
# Copy of R/kn_l2d_cpl_report_fig.R (figure 1 only; figures 2 to 5 stay as made by the original script). The only changes: the dagger and the file name.
# Run from the study folder: KN_STUDY=$PWD Rscript R/kn_l2d_cpl_report_fig_Ver2.R
# Out: report/fig_L2d_coupling/fig1_curve_Ver2 (PDF and PNG).

source("R/kn_split_guard.R"); kn_split_guard_start()
suppressPackageStartupMessages(library(ggplot2))
TAB <- "results_hpc/l2d/l2d_cpl_20261220/tables"; PRE <- "results_hpc/l2d/l2d_cpl_20261220/prefit"
XTAB <- "results_hpc/l2d/l2d_cpl_20261220x/xw/tables"; OUT <- "report/fig_L2d_coupling"
dir.create(OUT, showWarnings = FALSE)
rd <- function(d, f) {
  x <- read.delim(file.path(d, f), stringsAsFactors = FALSE, check.names = FALSE); stopifnot(!"split" %in% names(x)); x
}
save2 <- function(p, name, w, h) {
  ggsave(file.path(OUT, paste0(name, ".pdf")), p, width = w, height = h, device = cairo_pdf)
  ggsave(file.path(OUT, paste0(name, ".png")), p, width = w, height = h, dpi = 200, bg = "white")
}
LV <- c("str", "m0p50", "m0p25", "p0p00", "p0p25"); LAB <- c("str", "\u22120.5", "\u22120.25", "0", "+0.25")
FORMS <- c("U3", "U4a", "U4b", "U2")
FL <- c(U3 = "U3: uncouples everywhere", U4a = "U4a: fits the share, starts at half",
        U4b = "U4b: fits the share, starts near none", U2 = "U2: uncouples at one reference")
RL <- c(Cu = "Sides without data (Cu)", Ci = "Sides with data (Ci)"); TOL <- c(Cu = 0.05, Ci = 0.02)
WCOL <- c(cost = "#B2182B", none = "#4D4D4D", help = "#2166AC", open = "white")
th <- theme_bw(base_size = 10) + theme(panel.grid.minor = element_blank(), strip.background = element_rect(fill = "grey94", colour = NA),
  legend.position = "bottom", plot.title = element_text(size = 11, face = "bold"), plot.subtitle = element_text(size = 9, colour = "grey30"))
word_scale <- function(w) scale_fill_manual("word of the rule", values = WCOL, breaks = intersect(names(WCOL), unique(as.character(w))),
  guide = guide_legend(override.aes = list(shape = 21, size = 3)))
band <- function(x) data.frame(ratio = factor(names(TOL), names(TOL)), ymin = 1 - TOL, ymax = 1 + TOL)

# ---- Figure 1: the curve
w <- rd(TAB, "l2d_cpl_curve_words.tsv"); w <- w[w$form %in% FORMS, ]
co <- rd(TAB, "l2d_cpl_coordinates.tsv"); w$x <- co$axis_median[match(w$level_id, co$level_id)]
w$dag <- (w$form == "U4a" & w$level_id %in% c("m0p50", "p0p25")) | (w$form == "U4b" & w$level_id == "m0p25")
w$form <- factor(w$form, FORMS); w$ratio <- factor(w$ratio, names(RL)); w$word <- factor(w$word, names(WCOL))
p1 <- ggplot(w, aes(x, median)) +
  geom_rect(data = band(), aes(ymin = ymin, ymax = ymax), xmin = -Inf, xmax = Inf, fill = "grey88", inherit.aes = FALSE) +
  geom_hline(yintercept = 1, colour = "grey45", linewidth = 0.3) +
  geom_line(colour = "grey45", linewidth = 0.4) + geom_errorbar(aes(ymin = lo, ymax = hi), width = 0.03, linewidth = 0.4) +
  geom_point(aes(fill = word), shape = 21, size = 2.6) + word_scale(w$word) +
  geom_text(data = w[w$dag, ], aes(y = hi + 0.012, label = "\u2021"), vjust = 0, size = 5, colour = "black") +
  facet_grid(ratio ~ form, labeller = labeller(form = FL, ratio = RL)) +
  scale_x_continuous(breaks = co$axis_median[match(LV, co$level_id)], labels = LAB) + th +
  labs(x = "set level of the coupling, str at its measured \u22120.81  (\u22121: a loss undoes a gain; 0: gain and loss unrelated)",
       y = "error over the default's error", title = "Error of each form against the default U0, by the coupling the landscapes were built to have",
       subtitle = "Oracle arm, event-free. Median over 15 base landscapes, 95% interval. Grey band: tolerance. Below 1 is better than the default.\n\u2021: the start check of U4 was missed at the marked points (U4a at \u22120.5 and +0.25, U4b at \u22120.25).")
save2(p1, "fig1_curve_Ver2", 10.5, 6)

