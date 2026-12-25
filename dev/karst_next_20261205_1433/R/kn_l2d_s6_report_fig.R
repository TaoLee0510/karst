# kn_l2d_s6_report_fig.R -- the four figures of report/REP_L2d_stage6.md (line L2d, step 6.16).
# Reads four summary tables only (no unit table, no fit or forecast record; none has a `split` column):
#   tables/l2d_s6_words.tsv, tables/l2d_s6_share.tsv, fc_score/fc_s6_v1/l2d_s6_fc_rowF.tsv, .../l2d_s6_fc_position.tsv
# Writes PDF and PNG under report/fig_L2d_stage6/.
# Usage (from the study folder, with the Mac R lock held): Rscript R/kn_l2d_s6_report_fig.R
suppressPackageStartupMessages({library(ggplot2); library(patchwork)})
study <- normalizePath(".")
stopifnot(file.exists(file.path(study, "R/kn_split_guard.R")))
Sys.setenv(KN_STUDY = study)
source("R/kn_split_guard.R")
kn_split_guard_start()

root <- "results_hpc/l2d/l2d_s6_20261220"
rd <- function(f) {
  x <- read.delim(file.path(root, f), check.names = FALSE, stringsAsFactors = FALSE)
  stopifnot(!"split" %in% names(x))
  x
}
words <- rd("tables/l2d_s6_words.tsv")
share <- rd("tables/l2d_s6_share.tsv")
rowF  <- rd("fc_score/fc_s6_v1/l2d_s6_fc_rowF.tsv")
pos   <- rd("fc_score/fc_s6_v1/l2d_s6_fc_position.tsv")

out <- "report/fig_L2d_stage6"
dir.create(out, showWarnings = FALSE, recursive = TRUE)
ink <- "#191919"; ink2 <- "#666666"
blue <- "#257de0"; orange <- "#f47230"; aqua <- "#00b894"
theme_set(theme_minimal(base_size = 10) + theme(
  text = element_text(colour = ink), axis.text = element_text(colour = ink2), axis.title = element_text(colour = ink2),
  panel.grid.minor = element_blank(), panel.grid.major.y = element_blank(),
  panel.grid.major.x = element_line(colour = "#ececec", linewidth = 0.3),
  strip.text = element_text(colour = ink, hjust = 0, face = "bold"), legend.position = "bottom",
  legend.title = element_blank(), legend.text = element_text(colour = ink2),
  plot.title = element_text(size = 11, face = "bold"), plot.subtitle = element_text(size = 9, colour = ink2),
  plot.title.position = "plot", panel.spacing.x = grid::unit(1.6, "lines"), plot.margin = margin(6, 14, 6, 6)))
save <- function(p, name, w, h) {
  ggsave(file.path(out, paste0(name, ".pdf")), p, width = w, height = h, bg = "white")
  ggsave(file.path(out, paste0(name, ".png")), p, width = w, height = h, dpi = 200, bg = "white")
}
lab_form <- c(U2 = "U2: uncouples at\nthe reference", U3 = "U3: uncouples at\nevery major",
              U4a = "U4a: fits the share,\npreset 0.5", U4b = "U4b: fits the share,\npreset 0.1")
forms <- names(lab_form)

# ---- figure 1: Cu and Ci -------------------------------------------------------------------------------------
w <- subset(words, unit_set == "common" & split_by == "none" & scale == "raw" & rate_set == "lit1-3" & form %in% forms &
  ((stratum_set == "avg" & arm == "oracle") | stratum_set == "avg_core"))
w$reading <- ifelse(w$stratum_set == "avg", "main reading (368 data sets)",
  ifelse(w$arm == "oracle", "its 100-data-set core, own rate", "the same core, default rate"))
w$reading <- factor(w$reading, c("main reading (368 data sets)", "its 100-data-set core, own rate", "the same core, default rate"))
w$side <- factor(ifelse(w$ratio == "Cu", "Sides without data (Cu), tolerance 0.05", "Sides with data (Ci), tolerance 0.02"),
  c("Sides without data (Cu), tolerance 0.05", "Sides with data (Ci), tolerance 0.02"))
w$f <- factor(lab_form[w$form], rev(lab_form))
stopifnot(nrow(w) == 24L)
band <- data.frame(side = factor(levels(w$side), levels(w$side)), lo = c(0.95, 0.98), hi = c(1.05, 1.02))
pd <- position_dodge(width = 0.6, orientation = "y", reverse = TRUE)
p1 <- ggplot(w, aes(y = f)) +
  geom_rect(data = band, aes(xmin = lo, xmax = hi, ymin = -Inf, ymax = Inf), inherit.aes = FALSE, fill = "#efefef") +
  geom_vline(xintercept = 1, colour = ink2, linewidth = 0.4) +
  geom_linerange(aes(xmin = lo, xmax = hi, colour = reading), position = pd, linewidth = 0.8) +
  geom_point(aes(x = median, colour = reading, shape = reading), position = pd, size = 2.4) +
  facet_wrap(~side) + scale_x_continuous(breaks = c(0.95, 1, 1.05), labels = c("0.95", "1.00", "1.05")) + scale_colour_manual(values = c(blue, orange, aqua)) + scale_shape_manual(values = c(16, 17, 15)) +
  labs(x = "Error of the form divided by error of the default U0 (above 1: further from the truth)", y = NULL,
    title = "Errors of the fitted steps against the default",
    subtitle = "Median over base landscapes, 95% interval; grey: the tolerance band") + guides(colour = guide_legend(nrow = 1))
save(p1, "fig1_Cu_Ci", 8.6, 4.4)

# ---- figure 2: D against the margin ----------------------------------------------------------------------------
fx <- c(U2 = "U2", U3 = "U3", U4a = "U4a", U4b = "U4b", U3xb = "U3, second export", U4axb = "U4a, second export",
        U4bxb = "U4b, second export")
r <- subset(rowF, reading == "main"); stopifnot(nrow(r) == 7L, all(r$word == "none"))
r$f <- factor(fx[r$form], rev(fx))
m <- unique(round(r$margin, 10)); stopifnot(length(m) == 1L)
r$kind <- ifelse(grepl("xb", r$form), "second export (beside)", "the form's row or U2 beside")
base2 <- function(d, under = NULL) ggplot(d, aes(y = f)) + under + geom_vline(xintercept = 0, colour = ink2, linewidth = 0.4) +
  geom_linerange(aes(xmin = D_low, xmax = D_high, colour = kind), linewidth = 0.9) +
  geom_point(aes(x = D, colour = kind, shape = kind), size = 2.4) + scale_colour_manual(values = c(orange, blue)) +
  scale_shape_manual(values = c(17, 16))
p2a <- base2(r, annotate("rect", xmin = -m, xmax = m, ymin = -Inf, ymax = Inf, fill = "#efefef")) +
  geom_vline(xintercept = c(-m, m), colour = ink2, linetype = 2, linewidth = 0.4) +
  labs(x = "D, nat per cell", y = NULL, title = "On the scale of the margin",
    subtitle = sprintf("dashed: the margin, plus and minus %.3f", m)) + coord_cartesian(xlim = c(-0.14, 0.14))
p2b <- base2(r) + labs(x = "D, nat per cell (above 0: better than the default)", y = NULL, title = "The same, enlarged",
  subtitle = "median over bases, 95% interval") + theme(axis.text.y = element_blank())
p2 <- (p2a + p2b + plot_layout(guides = "collect")) & theme(legend.position = "bottom")
save(p2, "fig2_D_margin", 8.6, 3.8)

# ---- figure 3: position between the neutral and the true-landscape forecast --------------------------------------
q <- subset(pos, set == "avg" & arm == "oracle" & rate_set == "lit1-3" & measure == "log_score" & form %in% forms &
  split_by %in% c("none", "horizon"))
q <- q[(q$member == "default" & q$form == "U3") | q$member == paste0("F-L2d-", q$form), ]
q$who <- ifelse(q$member == "default", "U0 (default)", q$form)
q$who <- factor(q$who, rev(c("U0 (default)", "U2", "U3", "U4a", "U4b")))
q$h <- factor(ifelse(q$split_by == "none", "all horizons", paste(q$level, "days")),
  c("all horizons", "11 days", "26 days", "70 days"))
stopifnot(nrow(q) == 20L)
p3 <- ggplot(q, aes(y = who)) + geom_vline(xintercept = 0, colour = ink2, linewidth = 0.4) +
  geom_vline(xintercept = 1, colour = ink2, linewidth = 0.4, linetype = 2) +
  geom_linerange(aes(xmin = pos_low, xmax = pos_high), colour = blue, linewidth = 0.9) +
  geom_point(aes(x = pos), colour = blue, size = 2.4) + facet_wrap(~h, nrow = 1) +
  scale_x_continuous(breaks = c(-1, 0, 1), limits = c(-1.25, 1.05)) +
  labs(x = "Position: 0 = neutral forecast (solid), 1 = forecast from the true landscape (dashed)", y = NULL,
    title = "Where each form's forecast stands", subtitle = "Log score, main cell; median over bases, 95% interval")
save(p3, "fig3_position", 8.6, 3.2)

# ---- figure 4: U4 against its silent-data reference ----------------------------------------------------------------
s <- subset(share, rate_set == "lit1-3" & ((stratum_set == "avg" & arm == "oracle") | (stratum_set == "avg_core" & arm == "default")))
n <- subset(s, item == "n_fits")
n$cell <- ifelse(n$arm == "oracle", "main reading", "core, default rate")
flag <- c("one:NA" = "one mode", "edge:threshold" = "near the threshold", "edge:saddle" = "between the two modes",
          "lower:NA" = "branch: no continuation", "upper:NA" = "branch: continuation")
n$flag <- factor(flag[n$level], flag); stopifnot(!anyNA(n$flag))
n$value <- as.numeric(n$value)
n$bar <- factor(paste0(n$setting, "\n", n$cell),
  rev(c("U4a\nmain reading", "U4b\nmain reading", "U4a\ncore, default rate", "U4b\ncore, default rate")))
n$frac <- n$value / ave(n$value, n$bar, FUN = sum)
p4a <- ggplot(n, aes(x = frac, y = bar, fill = flag)) +
  geom_col(width = 0.62, colour = "white", linewidth = 0.5, position = position_stack(reverse = TRUE)) +
  geom_text(aes(label = ifelse(frac > 0.05, value, "")), position = position_stack(vjust = 0.5, reverse = TRUE), size = 3,
    colour = ink) +
  scale_fill_manual(values = c("#9dc8f7", "#dcdcdc", "#b0b0b0", "#7fdcc8", "#f9b48f"), drop = FALSE) +
  scale_x_continuous(labels = function(x) paste0(100 * x, "%")) +
  labs(x = "Share of the fits (counts inside)", y = NULL, title = "What the prior says at each fit's total",
    subtitle = "branch: the prior has two modes; the fit sits in one") + guides(fill = guide_legend(nrow = 3))
g <- subset(s, saddle == "out" & item %in% c("R", "R_within_flag_of_U4a", "R_in_thirds_of_n_both") & !is.na(value))
g$value <- as.numeric(g$value)
g$name <- ifelse(g$item == "R", "all", ifelse(g$item == "R_within_flag_of_U4a", c(one = "U4a: one mode", upper = "U4a: continuation branch")[g$level],
  paste0("two-sided units: ", g$level, " third")))
g$name <- factor(g$name, rev(c("all", "U4a: one mode", "U4a: continuation branch", "two-sided units: low third",
  "two-sided units: middle third", "two-sided units: high third")))
g$cell <- factor(ifelse(g$arm == "oracle", "main reading", "core, default rate"), c("main reading", "core, default rate"))
stopifnot(!anyNA(g$name))
p4b <- ggplot(g, aes(y = name)) + geom_vline(xintercept = 1, colour = ink2, linewidth = 0.4, linetype = 2) +
  geom_vline(xintercept = 0, colour = ink2, linewidth = 0.4) +
  geom_linerange(aes(xmin = lo, xmax = hi, colour = cell), position = pd, linewidth = 0.9) +
  geom_point(aes(x = value, colour = cell, shape = cell), position = pd, size = 2.4) +
  scale_colour_manual(values = c(blue, aqua)) + scale_shape_manual(values = c(16, 15)) + coord_cartesian(xlim = c(0, 1.15)) +
  labs(x = "R: 1 = the priors alone, 0 = the data decide", y = NULL, title = "How much of the priors' gap remains",
    subtitle = "fits between the two modes left out")
save(p4a + p4b + plot_layout(widths = c(1.1, 1)), "fig4_U4_share", 10.4, 4.6)
cat("figures written to", out, "\n")
