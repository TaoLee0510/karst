# kn_l2d_cpl_report_fig.R | line L2d, step C.16a: the figures of report/REP_L2d_coupling.md (summary tables only).
# Run from the study folder: KN_STUDY=$PWD Rscript R/kn_l2d_cpl_report_fig.R
# Out: report/fig_L2d_coupling/fig1..fig5 (PDF and PNG).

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
w$form <- factor(w$form, FORMS); w$ratio <- factor(w$ratio, names(RL)); w$word <- factor(w$word, names(WCOL))
p1 <- ggplot(w, aes(x, median)) +
  geom_rect(data = band(), aes(ymin = ymin, ymax = ymax), xmin = -Inf, xmax = Inf, fill = "grey88", inherit.aes = FALSE) +
  geom_hline(yintercept = 1, colour = "grey45", linewidth = 0.3) +
  geom_line(colour = "grey45", linewidth = 0.4) + geom_errorbar(aes(ymin = lo, ymax = hi), width = 0.03, linewidth = 0.4) +
  geom_point(aes(fill = word), shape = 21, size = 2.6) + word_scale(w$word) +
  facet_grid(ratio ~ form, labeller = labeller(form = FL, ratio = RL)) +
  scale_x_continuous(breaks = co$axis_median[match(LV, co$level_id)], labels = LAB) + th +
  labs(x = "set level of the coupling, str at its measured \u22120.81  (\u22121: a loss undoes a gain; 0: gain and loss unrelated)",
       y = "error over the default's error", title = "Error of each form against the default U0, by the coupling the landscapes were built to have",
       subtitle = "Oracle arm, event-free. Median over 15 base landscapes, 95% interval. Grey band: tolerance. Below 1 is better than the default.")
save2(p1, "fig1_curve", 10.5, 5.6)

# ---- Figure 2: the same against the realised coupling, per base
b <- rd(TAB, "l2d_cpl_base.tsv.gz")
b <- b[b$arm == "oracle" & b$rate_set == "lit1-3" & b$unit_set == "common" & b$split_by == "none" & b$stratum_set %in% LV &
         b$form %in% FORMS & b$measure %in% names(RL), ]
m <- rd(TAB, "l2d_cpl_m3_after_base.tsv"); m <- m[m$measure == "m3_split", ]
b$real <- m$value[match(paste(b$base_id, b$stratum_set), paste(m$base_id, m$level_id))]; b <- b[!is.na(b$real), ]
b$form <- factor(b$form, FORMS); b$ratio <- factor(b$measure, names(RL)); b$lev <- factor(b$stratum_set, LV, LAB)
b <- b[order(b$real), ]
p2 <- ggplot(b, aes(real, value)) +
  geom_rect(data = band(), aes(ymin = ymin, ymax = ymax), xmin = -Inf, xmax = Inf, fill = "grey88", inherit.aes = FALSE) +
  geom_hline(yintercept = 1, colour = "grey45", linewidth = 0.3) +
  geom_point(aes(colour = lev, shape = lev), size = 1.7) +
  scale_colour_manual("set level", values = c("#440154", "#3B528B", "#21908C", "#E69F00", "#D55E00")) +
  scale_shape_manual("set level", values = c(15, 16, 17, 18, 8)) +
  facet_grid(ratio ~ form, labeller = labeller(form = FL, ratio = RL)) + scale_y_log10() + th +
  labs(x = "realised coupling at the majors of the base (stage 1's M3 after the fits)", y = "error over the default's error (log scale)",
       title = "The same errors against the coupling that the populations realised",
       subtitle = "One point per base landscape and level (oracle arm, event-free). str has a value in 4 bases only.")
save2(p2, "fig2_realised", 10.5, 5.6)

# ---- Figure 3: the default's fitted coupling beside the true one
c1 <- rd(TAB, "l2d_cpl_coupling.tsv")
c1 <- c1[c1$split_by == "none" & c1$stratum_set %in% LV & c1$rate_set == "lit1-3" & c1$status == "ok", ]
pick <- function(form, arm, measure, name) {
  d <- c1[c1$form == form & c1$arm == arm & c1$measure == measure, c("stratum_set", "median", "lo", "hi")]; d$what <- name; d
}
N3 <- c("true coupling at the majors", "fitted by U0, population's own rate", "fitted by U0, default rate", "fitted by U3, population's own rate")
pr <- rd(PRE, "prefit_cell.tsv"); pr <- pr[pr$group == "cpl" & pr$level_id == "str" & pr$measure == "m3_split", ]
d3 <- rbind(pick("U0", "oracle", "m3_split", N3[1]), pick("U0", "oracle", "m2_split", N3[2]),
            pick("U0", "default", "m2_split", N3[3]), pick("U3", "oracle", "m2_split", N3[4]),
            data.frame(stratum_set = "str", median = pr$median, lo = pr$lo, hi = pr$hi, what = N3[1]))
d3$x <- match(d3$stratum_set, LV); d3$what <- factor(d3$what, N3)
p3 <- ggplot(d3, aes(x, median, colour = what, shape = what)) + geom_hline(yintercept = 0, colour = "grey45", linewidth = 0.3) +
  geom_line(position = position_dodge(0.35), linewidth = 0.5) +
  geom_errorbar(aes(ymin = lo, ymax = hi), width = 0.15, position = position_dodge(0.35)) +
  geom_point(size = 2.6, position = position_dodge(0.35), fill = "white") +
  scale_colour_manual(NULL, values = setNames(c("black", "#B2182B", "#E69F00", "#2166AC"), N3)) +
  scale_shape_manual(NULL, values = setNames(c(16, 17, 24, 15), N3)) +
  scale_x_continuous(breaks = 1:5, labels = LAB) + guides(colour = guide_legend(nrow = 2), shape = guide_legend(nrow = 2)) + th +
  labs(x = "set level", y = "coupling (split slope)", title = "The default's fitted coupling stays strong at every level",
       subtitle = "Event-free. Median over 11 to 13 bases, 95% interval. At str: the truth before the fits (5 bases);\nno fitted value is given there (4 bases).")
save2(p3, "fig3_U0_coupling", 7, 4.8)

# ---- Figure 4: U4's readings on the levels that are kept
s <- rd(TAB, "l2d_cpl_share.tsv"); s <- s[s$arm == "oracle" & s$stratum_set %in% LV, ]
u <- rd(TAB, "l2d_cpl_curve_u4_levels.tsv")
u <- u[u$arm == "oracle" & u$condition == "cpl" & u$stat == "displacement" & u$setting == "U4b" & u$level_id %in% c("str", "m0p50", "p0p00"), ]
sb <- s[s$item == "share_upper_among_branch" & s$setting == "U4a" & s$stratum_set %in% c("str", "m0p25", "p0p00"), ]
sr <- s[s$item == "R" & s$saddle == "out" & s$level == "all" & s$stratum_set %in% c("str", "p0p00"), ]
P <- c("U4a: share of its two-mode fits on\nthe 'continuation' branch (pooled)", "U4b: shift of the fitted share from what\nits prior alone would give",
       "R: share of the gap between U4a and\nU4b that the data leave open")
d4 <- rbind(data.frame(l = sb$stratum_set, m = sb$value, lo = NA, hi = NA, what = P[1]),
            data.frame(l = u$level_id, m = u$median, lo = u$lo, hi = u$hi, what = P[2]),
            data.frame(l = sr$stratum_set, m = sr$value, lo = sr$lo, hi = sr$hi, what = P[3]))
d4$x <- match(d4$l, LV); d4$what <- factor(d4$what, P)
dr <- data.frame(x = c(2, 5, 3, 5, 2, 3, 5), what = factor(P[c(1, 1, 2, 2, 3, 3, 3)], P))
hl <- data.frame(what = factor(P[c(2, 3)], P), y = c(0, 1))
p4 <- ggplot(d4, aes(x, m)) + geom_vline(data = dr[!(dr$x == 5), ], aes(xintercept = x), colour = "grey85", linewidth = 8) +
  geom_text(data = dr[!(dr$x == 5), ], aes(x = x, y = 0.5), label = "dropped", angle = 90, colour = "grey45", size = 3) +
  geom_hline(data = hl, aes(yintercept = y), linetype = 2, colour = "grey45") +
  geom_line(colour = "grey45", linewidth = 0.4) + geom_errorbar(aes(ymin = lo, ymax = hi), width = 0.12, na.rm = TRUE) +
  geom_point(size = 2.6) + facet_wrap(~what) + scale_x_continuous(breaks = 1:4, labels = LAB[1:4], limits = c(0.6, 4.4)) +
  coord_cartesian(ylim = c(0, 1.02)) + th +
  labs(x = "set level", y = NULL, title = "What U4 reads from the data, on the levels that passed its start check",
       subtitle = "Oracle arm, event-free. Dashed: where the prior alone would put the value. Intervals: 95%, whole bases.")
save2(p4, "fig4_U4_kept", 9.5, 4)

# ---- Figure 5: the cross-check by wavelength
x <- rd(XTAB, "l2d_cpl_words.tsv")
x <- x[x$rate_set == "lit1-3" & x$unit_set == "common" & x$split_by == "none" & x$scale == "raw" & x$form %in% FORMS, ]
WL <- c("w0p2", "w0p4", "w0p8", "w1p6"); x$x <- match(x$stratum_set, WL)
x$form <- factor(x$form, FORMS); x$ratio <- factor(x$ratio, names(RL)); x$word <- factor(x$word, names(WCOL))
xc <- rd(XTAB, "l2d_cpl_coupling.tsv")
xc <- xc[xc$form == "U0" & xc$measure == "m3_split" & xc$split_by == "none" & xc$rate_set == "lit1-3", ]
xl <- sprintf("%s\n(%s)", c("0.2", "0.4", "0.8", "1.6"), sub("-", "\u2212", sprintf("%.2f", xc$median[match(WL, xc$stratum_set)])))
p5 <- ggplot(x, aes(x, median)) +
  geom_rect(data = band(), aes(ymin = ymin, ymax = ymax), xmin = -Inf, xmax = Inf, fill = "grey88", inherit.aes = FALSE) +
  geom_hline(yintercept = 1, colour = "grey45", linewidth = 0.3) + geom_errorbar(aes(ymin = lo, ymax = hi), width = 0.12, linewidth = 0.4) +
  geom_point(aes(fill = word), shape = 21, size = 2.6) + word_scale(x$word) +
  facet_grid(ratio ~ form, labeller = labeller(form = FL, ratio = RL)) + scale_x_continuous(breaks = 1:4, labels = xl, limits = c(0.6, 4.4)) + th +
  labs(x = "wavelength of the pure wave field (realised coupling at the majors)", y = "error over the default's error",
       title = "Cross-check on pure wave fields: the wavelength changes ruggedness and coupling together",
       subtitle = "Oracle arm, three literature rates. Median over 7 to 11 bases, 95% interval. Not part of the curve.")
save2(p5, "fig5_wavelength", 10.5, 5.6)
