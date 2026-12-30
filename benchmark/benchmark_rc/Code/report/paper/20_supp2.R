# Supp. Fig. 2a, 2b and 2f of the paper: landscape accuracy on the ABM
# simulations (every fit, no selection, as in the paper).
#   2a  Pearson r, rescaled R^2 and Spearman rho with the true landscape:
#       median and 10th-90th percentile over simulations, by lambda and minobs.
#       The paper colours by number of time points; here one figure per number
#       of time points (every time point of the window: the paper's design),
#       methods in the same panel; first-and-last-only windows as an
#       additional figure.
#   2b  global rescaled R^2 by the sign of the frequent-subset R^2 (R^2_F) and
#       by more or fewer than 8 frequent karyotypes.
#   2f  the paper's Sankey diagram as flows lambda -> time points -> R^2_F > 0
#       -> N_F > 8 -> R^2 > 0, one diagram per method, side by side.
# Recomputed from the per-fit table (tables/abm_dfl.Rds) with the benchmark's
# code and checked against the frozen analysis tables.
#
# Comp report: copied from Ver11's code/paper/20_supp2.R. Change: the three
# Supp. Fig. 2a figures (2, 4 and 8 samples) are drawn as one figure, laid out
# like the additional design (columns: number of samples and lambda). 2b, 2f
# and the additional design are unchanged.
source(file.path(Sys.getenv("COMP_ROOT", "."), "code", "lib", "common.R"))
source(file.path(comp_root, "code", "lib", "paper_bench.R"))
suppressPackageStartupMessages(library(patchwork))
source(file.path(comp_root, "code", "lib", "sankey.R"))

dfl <- abm_landscapes()
clip <- function(x) pmax(-1, x)
q3 <- function(x) stats::quantile(x, c(0.1, 0.5, 0.9), na.rm = TRUE, names = FALSE)

## 2a ------------------------------------------------------------------------
metrics <- c(r = "Pearson r", R = "rescaled R²", rho = "Spearman ρ")
s2a <- do.call(rbind, lapply(split(dfl, dfl[c("fit", "window", "w", "minobs")], drop = TRUE), function(x) {
  row <- data.frame(fit = as.character(x$fit[1]), window = x$window[1], w = x$w[1], minobs = x$minobs[1], n = nrow(x))
  for (v in c("r", "R", "rho")) { q <- q3(clip(x[[v]])); row[paste0(v, c("_q10", "_median", "_q90"))] <- q }
  row
}))
frozen <- read_rc_tsv(PAPER_ROUND, "analysis", "abm", "supp2a_landscape_accuracy.tsv")
mine <- s2a; for (v in grep("_q10$|_median$|_q90$", names(mine), value = TRUE)) mine[[v]] <- round(mine[[v]], 4)
check_against(mine, frozen, c("fit", "window", "w", "minobs"),
              c("n", "r_q10", "r_median", "r_q90", "R_q10", "R_median", "R_q90", "rho_q10", "rho_median", "rho_q90"),
              tol = 1e-9, what = "Supp. Fig. 2a")
s2a$arm <- fit_arm(s2a$fit); s2a$tp <- fit_design(s2a$fit)
save_table(s2a, "supp2a_landscape_accuracy", "paper")
long <- do.call(rbind, lapply(names(metrics), function(v) data.frame(
  s2a[c("arm", "tp", "window", "w", "minobs", "n")], metric = metrics[[v]],
  lo = s2a[[paste0(v, "_q10")]], med = s2a[[paste0(v, "_median")]], hi = s2a[[paste0(v, "_q90")]])))
long$metric <- factor(long$metric, metrics)
long$minobs <- factor(long$minobs, c("5", "10", "20"))

plot_2a <- function(d, title, subtitle) {
  d$arm <- factor(d$arm, ARM_LEVELS)
  ggplot(d, aes(minobs, med, colour = arm)) +
    geom_hline(yintercept = 0, colour = AXIS, linewidth = 0.3) +
    geom_errorbar(aes(ymin = lo, ymax = hi), width = 0, linewidth = 0.5, position = position_dodge(width = 0.65)) +
    geom_point(size = 1.9, position = position_dodge(width = 0.65)) +
    facet_grid(metric ~ paste0("λ = ", w), scales = "free_y") +
    scale_colour_manual(values = COL, labels = ARM_LABELS, name = NULL) +
    labs(x = "minimum observations (minobs)", y = "metric value", title = title, subtitle = subtitle) +
    theme(legend.position = "top", legend.justification = "left")
}
sub2a <- "Points: median over simulations; bars: 10th to 90th percentile (each simulation is one replicate)."
# One figure for 2, 4 and 8 samples (every time point of the window): two strip
# rows per column, the number of samples above lambda.
d <- long[long$tp == "all" & long$arm %in% ARM_LEVELS, ]
d$samples <- factor(paste(d$window, "samples"), paste(c(2, 4, 8), "samples"))
d$lam <- factor(paste0("λ = ", d$w), paste0("λ = ", sort(unique(d$w))))
p <- plot_2a(d, "Supp. Fig. 2a: landscape accuracy, every time point of the window (the paper's design)", sub2a) +
  facet_grid(metric ~ samples + lam, scales = "free_y") +
  theme(strip.text.x = element_text(size = 7.2, margin = margin(2, 1, 2, 1)), axis.text.x = element_text(size = 6.4),
        panel.spacing.x = unit(c(2, 2, 2, 8, 2, 2, 2, 8, 2, 2, 2), "pt"))
save_fig(p, "supp2a_accuracy", "paper", width = 10, height = 5.6)
d <- long[long$tp == "ends" & long$window %in% c(4, 8) & long$arm %in% c("KARST", "alfak"), ]
d$w <- paste0(d$w, ", window ", d$window)
p <- plot_2a(d, "Supp. Fig. 2a, additional design: first and last time point of windows of 4 and 8",
             paste(sub2a, "Not in the paper."))
p <- p + facet_grid(metric ~ factor(paste0("λ = ", w), unique(paste0("λ = ", d$w[order(d$window, as.numeric(sub(",.*", "", d$w)))]))),
                    scales = "free_y")
save_fig(p, "supp2a_accuracy_ends", "paper", width = 10, height = 5.6)

## 2b ------------------------------------------------------------------------
b <- dfl[dfl$tp == "all" & dfl$arm %in% ARM_LEVELS, ]
b$R <- clip(b$R)
b$rfq_group <- factor(ifelse(b$Rfq > 0, "R²_F > 0", "R²_F ≤ 0"), c("R²_F ≤ 0", "R²_F > 0"))
b$nfq_group <- factor(ifelse(b$nfq > 8, "> 8", "≤ 8"), c("≤ 8", "> 8"))
b$arm <- factor(b$arm, ARM_LEVELS)
# Frozen 2b table: per fit and window; recompute the same cells for the check.
s2b <- do.call(rbind, lapply(split(dfl, dfl[c("fit", "window")], drop = TRUE), function(x) {
  x$Rc <- clip(x$R)
  do.call(rbind, lapply(split(x, list(x$Rfq > 0, x$nfq > 8), drop = TRUE), function(y) {
    q <- round(q3(y$Rc), 4)
    data.frame(fit = as.character(y$fit[1]), window = y$window[1], Rfq_pos = y$Rfq[1] > 0, nfq_gt8 = y$nfq[1] > 8,
               R_q10 = q[1], R_median = q[2], R_q90 = q[3], n = nrow(y))
  }))
}))
fr2b <- read_rc_tsv(PAPER_ROUND, "analysis", "abm", "supp2b_R_by_nfq_and_Rfq.tsv")
fr2b$Rfq_pos <- as.logical(fr2b$Rfq_pos); fr2b$nfq_gt8 <- as.logical(fr2b$nfq_gt8)
check_against(s2b, fr2b, c("fit", "window", "Rfq_pos", "nfq_gt8"), c("R_q10", "R_median", "R_q90", "n"), tol = 1e-9,
              what = "Supp. Fig. 2b")
cnt <- aggregate(R ~ arm + rfq_group + nfq_group, b, length)
p2b <- ggplot(b, aes(nfq_group, R, fill = arm, colour = arm)) +
  geom_hline(yintercept = 0, colour = AXIS, linewidth = 0.3) +
  geom_violin(position = position_dodge(width = 0.85), scale = "width", alpha = 0.25, linewidth = 0.4, adjust = 0.8) +
  stat_summary(fun = stats::median, geom = "point", position = position_dodge(width = 0.85), size = 1.6, shape = 21,
               colour = "white", stroke = 0.4) +
  geom_text(data = cnt, aes(y = -1.08, label = R, group = arm), position = position_dodge(width = 0.85), size = 2,
            colour = INK2, family = FONT, show.legend = FALSE) +
  facet_wrap(~ rfq_group) +
  scale_fill_manual(values = COL, labels = ARM_LABELS, name = NULL) +
  scale_colour_manual(values = COL, labels = ARM_LABELS, name = NULL) +
  scale_y_continuous(limits = c(-1.12, 1)) +
  labs(x = "number of frequent karyotypes (N_F)", y = "rescaled R² of the whole landscape",
       title = "Supp. Fig. 2b: global accuracy by the accuracy of the frequent subset",
       subtitle = "Every fit of every time point design, windows of 2, 4 and 8 pooled. Points: medians; numbers: fits.") +
  theme(legend.position = "top", legend.justification = "left")
save_fig(p2b, "supp2b_global_vs_frequent", "paper", width = 7.6, height = 4.2)

## 2f ------------------------------------------------------------------------
fl <- dfl[dfl$tp == "all" & dfl$arm %in% c("KARST", "alfak", "paper"), ]
fl$lambda <- factor(fl$w)
fl$samples <- factor(fl$window)
fl$Rfq_pos <- factor(ifelse(fl$Rfq > 0, "TRUE", "FALSE"), c("FALSE", "TRUE"))
fl$nfq_pos <- factor(ifelse(fl$nfq > 8, "TRUE", "FALSE"), c("FALSE", "TRUE"))
fl$R_pos <- factor(ifelse(fl$R > 0, "TRUE", "FALSE"), c("FALSE", "TRUE"))
fl$route <- ifelse(fl$Rfq > 0 & fl$nfq > 8, "R²_F > 0 and N_F > 8",
                   ifelse(fl$Rfq <= 0, "R²_F ≤ 0", "N_F ≤ 8"))
s2f <- do.call(rbind, lapply(split(fl, fl[c("arm", "route", "R_pos")], drop = TRUE), function(x)
  data.frame(arm = x$arm[1], route = x$route[1], R_pos = x$R_pos[1], fits = nrow(x))))
save_table(s2f, "supp2f_flows", "paper")
route_col <- c("R\u00b2_F \u2264 0" = "#76b7b2", "N_F \u2264 8" = "#9c6ac0", "R\u00b2_F > 0 and N_F > 8" = "#cfcfcf")
sankey_one <- function(d, title) sankey_plot(d, c("lambda", "samples", "Rfq_pos", "nfq_pos", "R_pos"),
  c("\u03bb", "time points", "R\u00b2_F > 0", "N_F > 8", "R\u00b2 > 0"), route_col, title)
panels <- lapply(c("KARST", "alfak", "paper"), function(a) sankey_one(fl[fl$arm == a, ], sprintf("%s (%d fits)", ARM_LABELS[[a]], sum(fl$arm == a))))
p2f <- wrap_plots(panels, ncol = 3, guides = "collect") +
  plot_annotation(title = "Supp. Fig. 2f: how the frequent-subset accuracy and size lead to the global accuracy",
                  subtitle = "Every fit (every time point design; windows of 2, 4, 8; minobs 5, 10, 20). Flow colour: the route of the fit.") &
  theme(legend.position = "bottom")
save_fig(p2f, "supp2f_sankey", "paper", width = 10, height = 4.2)

## facts ----------------------------------------------------------------------
pick <- function(arm, win, w, m, v = "r_median", tp = "all") {
  x <- s2a[s2a$arm == arm & s2a$tp == tp & s2a$window == win & s2a$w == w & s2a$minobs == m, v]
  if (length(x) != 1) stop("fact lookup ", arm, win, w, m)
  x
}
facts <- list()
for (win in c(2, 4, 8)) for (w in c(0.2, 0.4, 0.8, 1.6)) for (arm in c("KARST", "alfak", "paper")) {
  facts[[sprintf("p_s2a_r_%s_w%d_l%s_m10", tolower(arm), win, sub(".", "", w, fixed = TRUE))]] <- f2(pick(arm, win, w, "10"))
}
# Ver6: the additional design (first and last time point of windows of 4 and 8),
# for the page's comparison with the first figure at the same window.
for (win in c(4, 8)) for (w in c(0.2, 0.4, 0.8, 1.6)) for (arm in c("KARST", "alfak")) {
  facts[[sprintf("p_s2a_r_%s_e%d_l%s_m10", tolower(arm), win, sub(".", "", w, fixed = TRUE))]] <- f2(pick(arm, win, w, "10", tp = "ends"))
}
share_pos <- function(arm) mean(fl$R[fl$arm == arm] > 0)
facts$p_s2f_Rpos_karst <- pct(share_pos("KARST")); facts$p_s2f_Rpos_alfak <- pct(share_pos("alfak"))
facts$p_s2f_Rpos_paper <- pct(share_pos("paper"))
set_facts("paper_supp2", facts)
finish_script()
