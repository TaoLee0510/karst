# Fig. 1g of the paper: share of simulations whose forecast beats the
# no-evolution baseline (Euclidean distance of the centroid), by passage after
# the last training time point, lambda 0.4 and 0.8, fits with a CV score > 0,
# minobs chosen by the best CV score (the paper's rule, analyse_abm.R).
# The paper colours by the number of time points (2, 4, 8); here the colour is
# the method and the number of time points is the row. Main figure: every
# time point of the window (the paper's design). Additional figure: first and
# last time point only (windows of 4 and 8).
#
# Comp report: copied from Ver11's code/paper/12_fig1g.R. Change: the two
# figures have the same size and the same 3 x 2 panel grid, so that they can
# stand side by side at the same scale. In the additional design the window of
# 2 has only its first and last time point, so its row is the main figure's
# row (KARST and alfak), marked as such.
# Ver6: the y axis says what the share is (simulations whose forecast beats
# "no change"; a proportion from 0 to 1, no unit).
source(file.path(Sys.getenv("COMP_ROOT", "."), "code", "lib", "common.R"))
source(file.path(comp_root, "code", "lib", "paper_bench.R"))

dfp <- abm_forecasts()
sel <- select_by_cv(dfp[is.finite(dfp$Rxv), ], c("fit", "sim_id", "window"), "minobs", "Rxv")
f1g <- sel[sel$w %in% c(0.4, 0.8) & sel$pos_xv & sel$metric == "euclidean" & sel$passage >= 1, ]
tab <- do.call(rbind, lapply(split(f1g, f1g[c("fit", "window", "w", "passage")], drop = TRUE), function(x)
  data.frame(fit = as.character(x$fit[1]), window = x$window[1], w = x$w[1], passage = x$passage[1], n = nrow(x),
             k = sum(x$win, na.rm = TRUE), fwin = mean(x$win, na.rm = TRUE))))
frozen <- read_rc_tsv(PAPER_ROUND, "analysis", "abm", "fig1g_beat_baseline.tsv")
check_against(transform(tab, fwin = round(fwin, 3)), frozen, c("fit", "window", "w", "passage"), c("n", "fwin"),
              tol = 1e-9, what = "Fig. 1g")
# Wilson 95% interval of each share (simulations are the replicates).
wilson <- function(k, n, z = 1.96) {
  p <- k / n; d <- 1 + z^2 / n; c0 <- p + z^2 / (2 * n); h <- z * sqrt(p * (1 - p) / n + z^2 / (4 * n^2))
  cbind(lo = (c0 - h) / d, hi = (c0 + h) / d)
}
tab[c("lo", "hi")] <- wilson(tab$k, tab$n)
tab$arm <- fit_arm(tab$fit)
tab$tp <- fit_design(tab$fit)
save_table(tab, "fig1g_beat_baseline", "paper")

plot_f1g <- function(d, rows_label) {
  d$arm <- factor(d$arm, ARM_LEVELS)
  d$row <- factor(rows_label(d$window), unique(rows_label(sort(unique(d$window)))))
  d$col <- paste0("λ = ", d$w)
  nlab <- do.call(rbind, lapply(split(d[d$passage == 10, ], d[d$passage == 10, c("row", "col")], drop = TRUE), function(x) {
    x <- x[order(x$arm), ]
    data.frame(row = x$row[1], col = x$col[1],
               lab = paste(sprintf("%s n = %d", ARM_LABELS[as.character(x$arm)], x$n), collapse = "\n"))
  }))
  ggplot(d, aes(passage, fwin, colour = arm, fill = arm)) +
    geom_hline(yintercept = 0.5, linetype = 2, colour = "#d62728", linewidth = 0.4) +
    geom_ribbon(aes(ymin = lo, ymax = hi), alpha = 0.12, colour = NA) +
    geom_line(aes(linetype = arm), linewidth = 0.7) +
    geom_point(size = 1.1) +
    geom_text(data = nlab, aes(x = 10, y = 0.04, label = lab), inherit.aes = FALSE, hjust = 1, vjust = 0,
              size = 2.2, colour = INK2, family = FONT, lineheight = 0.9) +
    facet_grid(row ~ col) +
    scale_colour_manual(values = COL, labels = ARM_LABELS, name = NULL) +
    scale_fill_manual(values = COL, labels = ARM_LABELS, name = NULL) +
    scale_linetype_manual(values = c(KARST = "solid", alfak = "solid", paper = "22"), labels = ARM_LABELS, name = NULL) +
    scale_x_continuous(breaks = c(2, 4, 6, 8, 10)) +
    scale_y_continuous(limits = c(0, 1), breaks = seq(0, 1, 0.25)) +
    labs(x = "passage number (after the last training time point)", y = "share of simulations whose forecast\nbeats \"no change\" (0 to 1)") +
    theme(legend.position = "top", legend.justification = "left", strip.text.y = element_text(size = 7.2, angle = 270))
}
main <- tab[tab$tp == "all" & tab$arm %in% ARM_LEVELS, ]
p1 <- plot_f1g(main, function(w) sprintf("%d samples", w)) +
  labs(title = "Fig. 1g: forecasts that beat the no-evolution baseline",
       subtitle = "Every time point of the window (the paper's design). Fits with CV > 0, minobs by\nbest CV score; bands: Wilson 95% intervals. Red dashed line: half of the simulations.")
save_fig(p1, "fig1g_beat_baseline", "paper", width = 6.4, height = 6.2)

ends <- tab[tab$tp == "ends" & tab$window %in% c(4, 8) & tab$arm %in% ARM_LEVELS, ]
# The window of 2 is first-and-last already: its row is the main design's.
w2 <- tab[tab$tp == "all" & tab$window == 2 & tab$arm %in% c("KARST", "alfak"), ]
ends2 <- rbind(w2, ends)
p2 <- plot_f1g(ends2, function(w) ifelse(w == 2, "2 samples (= first and last)", sprintf("%d samples: first and last only", w))) +
  labs(title = "Fig. 1g, additional design: first and last time point only",
       subtitle = "Not in the paper. Same rule as the main figure; the window of 2 is the\nmain figure's row. Red dashed line: half of the simulations.")
save_fig(p2, "fig1g_beat_baseline_ends", "paper", width = 6.4, height = 6.2)

g <- function(arm, win, w, pass = 10, tp = "all") {
  x <- tab[tab$arm == arm & tab$window == win & tab$w == w & tab$passage == pass & tab$tp == tp, ]
  if (nrow(x) != 1) stop("fact lookup: ", arm, win, w)
  x
}
facts <- list()
for (win in c(2, 4, 8)) for (w in c(0.4, 0.8)) for (arm in c("KARST", "alfak", "paper")) {
  x <- g(arm, win, w)
  key <- sprintf("p_f1g_%s_w%d_l%s", tolower(arm), win, sub(".", "", w, fixed = TRUE))
  facts[[key]] <- f2(x$fwin)
  facts[[paste0(key, "_n")]] <- x$n
}
set_facts("paper_fig1g", facts)
finish_script()
