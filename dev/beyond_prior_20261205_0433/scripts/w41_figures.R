# Figures of the final report (brief W4.1). Written by W4.1 (claude-opus-5-5).
#   Rscript scripts/w41_figures.R      (after scripts/w41_numbers.R)
# Draws from report/tables_final/*.tsv only; medians and exact intervals are read from there.
suppressMessages(library(ggplot2))
file_arg <- grep("^--file=", commandArgs(FALSE), value = TRUE)
here <- if (length(file_arg)) dirname(normalizePath(sub("^--file=", "", file_arg[1L]))) else getwd()
study <- normalizePath(file.path(here, "..")); td <- file.path(study, "report", "tables_final"); fd <- file.path(study, "report", "figures_final")
dir.create(fd, recursive = TRUE, showWarnings = FALSE)
rd <- function(n) { x <- utils::read.delim(file.path(td, paste0(n, ".tsv")), stringsAsFactors = FALSE, quote = ""); if ("effect" %in% names(x)) x$effect <- as.character(x$effect); x }
sv <- function(p, n, w, h) { ggsave(file.path(fd, paste0(n, ".pdf")), p, width = w, height = h); ggsave(file.path(fd, paste0(n, ".png")), p, width = w, height = h, dpi = 150) }
blue <- "#257de0"; orange <- "#f47230"; grey <- "#8a8a8a"; ink <- "#191919"
th <- theme_bw(base_size = 9) + theme(panel.grid.minor = element_blank(), panel.grid.major.y = element_blank(), panel.grid.major.x = element_line(colour = "grey92"),
  strip.background = element_rect(fill = "grey95", colour = NA), strip.text = element_text(colour = ink), legend.position = "bottom", plot.title = element_text(size = 10), plot.title.position = "plot")
dots <- function(d, s, x, y, colour) list(geom_point(data = d, aes(.data[[x]], .data[[y]], colour = .data[[colour]]), alpha = 0.55, size = 1.5, position = position_jitter(height = 0.13, width = 0, seed = 1)),
  geom_linerange(data = s, aes(y = .data[[y]], xmin = ci_low, xmax = ci_high), colour = ink, linewidth = 0.6, position = position_nudge(y = -0.3)),
  geom_point(data = s, aes(median, .data[[y]]), colour = ink, size = 1.9, position = position_nudge(y = -0.3)))
nm <- c("K0a@A0" = "K0a", "K0b@A0" = "K0b", "K0c@A0" = "K0c", "K1a@A0" = "K1a", "K1a_wide@A0" = "K1a_wide", "C1@A0" = "C1 (combination)", "A1" = "A1: driver known (oracle)", "B7b@A0" = "B7b: true initial state (oracle)", "A0s" = "A0s: search control")
lev <- rev(unname(nm)); kcol <- scale_colour_manual(values = c(candidate = blue, reference = grey), name = NULL)

f1 <- rd("f01_landscape_gains"); s1 <- rd("f02_gain_summary")
prep <- function(d) { d$form <- factor(nm[d$label], lev); d$kind <- ifelse(d$label %in% c("A1", "B7b@A0", "A0s"), "reference", "candidate"); d }
w <- c("G-c cell", "G-a cell"); st <- c("G-c cell" = "G-c (place P0): M1_all, timing b, x2, P-A", "G-a cell" = "G-a (place P1): major-level recovery, timing a, x1.3 + x2, P-A")
a <- prep(f1[f1$what %in% w, ]); b <- prep(s1[s1$what %in% w, ]); a$panel <- factor(st[a$what], st); b$panel <- factor(st[b$what], st)
p <- ggplot() + geom_vline(xintercept = 0, colour = "grey60") + geom_vline(xintercept = 0.10, linetype = 2, colour = "grey30") + dots(a, b, "value", "form", "kind") + facet_wrap(~panel, ncol = 1, scales = "free_y") + kcol +
  labs(x = "Paired gain over the default A0 (dashed line: 0.10, the median required)", y = NULL) + th
sv(p, "fig1_gains", 7, 5.6)

f5 <- rd("f05_landscape_ratios"); s5 <- rd("f05b_ratio_summary")
pl <- function(d) { d$form <- factor(nm[d$label], lev); cn <- c("TB-O core" = "N-a: TB-O core", "TB-D controls, interval <= 14 d" = "N-b: TB-D controls up to 14 d", short_500_700_30d = "N-b: TB-O short, 30 d", short_500_700_60d = "N-b: TB-O short, 60 d", "TB-D controls" = "N-d: all TB-D controls")
  e <- d$measure == "edge_rmse_rel_zero_d1"; d$cellname <- ifelse(e & d$cell == "TB-O core", "N-d: TB-O core", cn[d$cell]); d$panel <- paste0(d$cellname, ", ", ifelse(e, "edges d1", sub("rmse_", "", d$measure)))
  o <- c(outer(paste0(", d", 0:2), cn[1:4], function(x, y) paste0(y, x)), "N-d: all TB-D controls, edges d1", "N-d: TB-O core, edges d1"); d$panel <- factor(d$panel, o)
  d[!(e & d$label %in% c("K1a@A0", "K1a_wide@A0")), ] }
a <- pl(f5); b <- pl(s5); a$kind <- "candidate"; b$fails <- b$median > 1.02
p <- ggplot() + geom_vline(xintercept = 1, colour = "grey60") + geom_vline(xintercept = 1.02, linetype = 2, colour = "grey30") + geom_point(data = a, aes(ratio, form), colour = blue, alpha = 0.5, size = 1.1) +
  geom_linerange(data = b, aes(y = form, xmin = ci_low, xmax = ci_high), colour = ink, position = position_nudge(y = -0.3)) +
  geom_point(data = b, aes(median, form, shape = fails), colour = ink, fill = "white", size = 2, position = position_nudge(y = -0.3)) +
  scale_shape_manual(values = c(`FALSE` = 16, `TRUE` = 24), labels = c(`FALSE` = "median at most 1.02 (passes)", `TRUE` = "median above 1.02 (fails)"), name = NULL) +
  scale_x_log10(breaks = function(l) { b <- if (diff(log(l)) < 0.5) c(0.9, 1, 1.1, 1.2) else c(0.7, 1, 1.5, 2); b[b > l[1] * 1.02 & b < l[2] / 1.02] }, labels = function(v) format(v, nsmall = 1, trim = TRUE)) +
  facet_wrap(~panel, ncol = 3, scales = "free_x") + labs(x = "Error ratio to the default A0, per landscape (log scale; dashed line: limit 1.02)", y = NULL) + th + theme(panel.spacing.x = unit(1, "lines"), plot.margin = margin(5, 12, 5, 5))
sv(p, "fig2_no_loss", 8.6, 9.6)

f3 <- rd("f03f_landscape_conditions"); s3 <- rd("f03g_condition_summary"); ml <- c(major_recovery = "Major-level recovery", driver_part_all = "Driver part of M1")
p3 <- function(d, wh) { d <- d[d$what == wh, ]; d$form <- factor(sub("@", " with ", d$label), rev(c("K0a with B7b", "K0b with B7b", "K0c with B7b", "K1a with A1", "K1a_wide with A1"))); d$m <- factor(ml[d$measure], ml); d$t <- paste("Timing", d$timing); d$cell <- factor(paste0(d$timing, " x", d$effect, " ", d$test), rev(c(outer(c(outer(c("x1.1", "x1.3", "x2"), c("P-A", "P-B"), paste)), c("a", "b"), function(x, y) paste(y, x))))); d$kind <- "candidate"; d }
a <- p3(f3, "condition 2"); b <- p3(s3, "condition 2")
p <- ggplot() + geom_vline(xintercept = 0, colour = "grey60") + geom_vline(xintercept = -0.03, linetype = 2, colour = "grey30") + dots(a, b, "value", "form", "kind") + facet_grid(t ~ m) + kcol +
  labs(x = "Form with the oracle minus the oracle alone, P-A, x1.3 + x2 (dashed line: lowest median allowed, -0.03)", y = NULL) + th + theme(legend.position = "none")
sv(p, "fig3a_condition2", 7.4, 4.8)
a <- p3(f3, "condition 3"); b <- p3(s3, "condition 3"); a$form <- factor(a$form, rev(levels(a$form))); b$form <- factor(b$form, rev(levels(b$form)))
p <- ggplot() + geom_vline(xintercept = 1, colour = "grey60") + geom_vline(xintercept = 1.15, linetype = 2, colour = "grey30") + dots(a, b, "value", "cell", "kind") + facet_grid(m ~ form) + kcol +
  labs(x = "Recovered share of the true difference (1 = all of it; dashed line: highest median allowed, 1.15)", y = NULL) + th + theme(legend.position = "none", panel.spacing.x = unit(0.8, "lines"))
sv(p, "fig3b_condition3", 10.5, 7.2)

f6 <- rd("f06_moves"); f6 <- f6[f6$form == "K0c" & !grepl("controls [ab]$|all$|14 d$|, [ab]$", f6$group) | (f6$form == "K0c" & f6$group %in% c("TB-D controls, interval <= 14 d", "TB-D controls, interval > 14 d")), ]
g <- sub("^TB-D driver ([ab]) ([0-9.]+) (P-[AB])$", "Driver, timing \\1, x\\2, \\3", f6$group); g <- sub("TB-D controls, interval <= 14 d", "TB-D controls, up to 14 d", sub("TB-D controls, interval > 14 d", "TB-D controls, over 14 d", g)); f6$g <- g
o <- c(sort(g[grepl("^Driver", g)]), "TB-D controls, up to 14 d", "TB-D controls, over 14 d", "TB-O core", "TB-O stress")
k <- c("true driver moved (others may be too)", "only another chromosome moved", "nothing moved")
d <- rbind(data.frame(g = f6$g, n = f6$n, v = f6$moved_driver, k = k[1]), data.frame(g = f6$g, n = f6$n, v = f6$moved - f6$moved_driver, k = k[2]), data.frame(g = f6$g, n = f6$n, v = f6$n - f6$moved, k = k[3]))
d$g <- factor(d$g, rev(o)); d$k <- factor(d$k, rev(k))
p <- ggplot(d, aes(v / n, g, fill = k)) + geom_col(width = 0.7, colour = "white", linewidth = 0.5) + geom_text(data = unique(d[c("g", "n")]), aes(x = 1.015, y = g, label = paste0("n = ", n)), inherit.aes = FALSE, hjust = 0, size = 2.7, colour = ink) +
  scale_fill_manual(values = stats::setNames(c(blue, orange, "grey88"), k), breaks = k, name = NULL) + scale_x_continuous(limits = c(0, 1.12), breaks = seq(0, 1, 0.25), expand = expansion(c(0, 0))) +
  labs(x = "Share of data sets, K0c at T = 0", y = NULL) + th
sv(p, "fig4_k0c_moves", 7.4, 4.8)

a <- f1[f1$what %in% c("G-b cell", "O-2 cell") & f1$label %in% c("K0c@A0", "K1a_wide@A0", "C1@A0"), ]; b <- s1[s1$what %in% c("G-b cell", "O-2 cell") & s1$label %in% c("K0c@A0", "K1a_wide@A0", "C1@A0"), ]
q <- function(d) { short <- c("K0c@A0" = "K0c", "K1a_wide@A0" = "K1a_wide", "C1@A0" = "C1", A0 = "A0"); d$y <- factor(paste(short[d$label], "minus", short[d$comparator]), rev(c("K0c minus A0", "K1a_wide minus A0", "C1 minus A0", "C1 minus K0c", "C1 minus K1a_wide"))); d$t <- paste("Timing", d$timing); d$kind <- "candidate"; d }
p <- ggplot() + geom_vline(xintercept = 0, colour = "grey60") + dots(q(a), q(b), "value", "y", "kind") + facet_grid(t ~ ., scales = "free_y", space = "free_y") + kcol + labs(x = "Paired difference in the driver part of M1, P-A, x1.3 + x2 (O-2 reads C1 minus K0c, timing a)", y = NULL) + th + theme(legend.position = "none")
sv(p, "fig5_combination", 7, 4)

f9 <- rd("f09c_alfak_landscapes"); s9 <- rd("f09d_alfak_summary"); ms <- rev(c("alfak", "KARST default (A0)", "K0c", "K1a_wide", "C1"))
z <- function(d) { d <- d[d$type == "level", ]; d$method <- factor(d$method, ms); d$kind <- ifelse(d$method == "alfak", "alfak", "KARST"); d }
akol <- scale_colour_manual(values = c(KARST = blue, alfak = orange), breaks = c("KARST", "alfak"), name = NULL)
a <- z(f9[f9$measure == "m1_all" & !grepl("pooled", f9$cell), ]); b <- z(s9[s9$measure == "m1_all" & !grepl("pooled", s9$cell), ])
lo <- -2; hi <- 3; cat("fig6a: landscape values outside the axis:", sum(a$value < lo | a$value > hi), "of which alfak", sum((a$value < lo | a$value > hi) & a$method == "alfak"), "\n")
u <- unique(b[c("cell", "n_landscapes", "n_data_sets", "n_data_sets_cell")]); tt <- do.call(rbind, strsplit(u$cell, " ")); u$strip <- sprintf("%s, x%s, %s: %d of %d data sets,\n%d landscapes%s", paste("Timing", tt[, 1]), tt[, 2], tt[, 3], u$n_data_sets, u$n_data_sets_cell, u$n_landscapes, ifelse(u$n_landscapes < 10, " (not enough data)", ""))
u <- u[order(tt[, 3], tt[, 1], as.numeric(tt[, 2])), ]; a$panel <- factor(u$strip[match(a$cell, u$cell)], u$strip); b$panel <- factor(u$strip[match(b$cell, u$cell)], u$strip)
b$ci_low <- pmax(b$ci_low, lo); b$ci_high <- pmin(b$ci_high, hi); a <- a[a$value >= lo & a$value <= hi, ]
p <- ggplot() + geom_vline(xintercept = 0, colour = "grey75") + geom_vline(xintercept = 1, colour = "grey30", linetype = 2) + dots(a, b, "value", "method", "kind") + facet_wrap(~panel, ncol = 3) + akol + coord_cartesian(xlim = c(lo, hi)) +
  labs(x = "M1_all (dashed line: 1, the true step); axis cut at -2 and 3", y = NULL) + th
sv(p, "fig6a_alfak_driver", 8.6, 8)
mm <- c(rmse_rel_zero_d0 = "RMSE / zero, d0", rmse_rel_zero_d1 = "RMSE / zero, d1", rmse_rel_zero_d2 = "RMSE / zero, d2", edge_rmse_rel_zero_d1 = "Edge RMSE / zero, d1")
y <- function(d) { d <- z(d[d$measure %in% names(mm), ]); d$m <- factor(mm[d$measure], mm); d$c <- factor(ifelse(grepl("14", d$cell), "Controls, up to 14 d", "All controls"), c("All controls", "Controls, up to 14 d")); d }
p <- ggplot() + geom_vline(xintercept = 1, colour = "grey30", linetype = 2) + dots(y(f9), y(s9), "value", "method", "kind") + facet_grid(c ~ m) + akol + scale_x_log10(labels = function(v) format(v, scientific = FALSE, drop0trailing = TRUE, trim = TRUE)) +
  labs(x = "Error relative to predicting zero, TB-D controls (log scale; dashed line: 1, as good as predicting zero)", y = NULL) + th
sv(p, "fig6b_alfak_controls", 9, 4.6)
