# Fig. 2 of the paper on the Salehi data, every panel with KARST added.
#   2a  lineage graph of the passages, each node coloured by the best CV
#       score of the fits whose last training passage it is (one graph per
#       method, side by side; red edges: cisplatin).
#   2b  CV score against the number of training passages (best minobs per
#       trajectory).
#   2c  ECDF of the forecast angle (paper's selection, evaluation passage),
#       with the forked sister passages, unrelated lineages and the null of
#       random directions; the paper's cluster test per curve.
#   2d  predicted against observed Wasserstein distance from the parent.
#   2e  share of selected trajectories beating the parent ("no evolution")
#       by days after training, per lineage and metric.
#   2f  share beating the parent at the evaluation passage, per lineage.
#   2g  the same for the forked sister passages (data reference).
#   2h  passages available for 2f and 2g.
# The paper's design is every passage of the trajectory ("all time points");
# the first and last passage only ("2 time points") is shown as an additional
# arm where it fits in the panel. The paper's selection rule (best minobs,
# then best trajectory per start, CV > 0) is the benchmark's (sel_eval of the
# x1 run of the rate grid, identical to the round); checked against the
# round's frozen tables.
#
# Comp report: copied from Ver11's code/paper/30_fig2.R. Changes:
#   2b  adds KARST's CV score against the like-for-like target (karst 1.1.4,
#       as_alfak(xval_target = "own"): each held-out karyotype's fitness from
#       its own counts, resampled once, as alfak's target is), from the round's
#       tables/xv_own_target.Rds, best minobs per trajectory by that score;
#       checked against the frozen analysis_xv_own_target/salehi table.
#   2d  one least-squares line per method, in the method's colour.
#   2f  the shares beating the parent at the evaluation passage as a page
#       table (tables/paper/fig2f_reading.tsv).
source(file.path(Sys.getenv("COMP_ROOT", "."), "code", "lib", "common.R"))
source(file.path(comp_root, "code", "lib", "paper_bench.R"))
suppressPackageStartupMessages(library(patchwork))

prep <- salehi_prepared()
scores <- prep$scores; meta <- prep$meta
sel_eval <- read_rc_rds("results_rc", "part1_paper", "salehi_rate_grid", "x01", "analysis", "salehi", "sel_eval.Rds")
sel_eval <- sel_eval[, !duplicated(names(sel_eval))]
sel_eval$arm <- fit_arm(sel_eval$fit); sel_eval$tp <- fit_design(sel_eval$fit)
ref <- read_rc_rds(PAPER_ROUND, "tables", "salehi_reference.Rds")
ARM3 <- c("KARST", "alfak", "paper")
arm_tp_label <- function(arm, tp) ifelse(tp == "ends", paste0(ARM_LABELS[arm], ", 2 time points"), ARM_LABELS[arm])

## checks against the round's frozen tables -----------------------------------
f2d_mine <- do.call(rbind, lapply(split(sel_eval[sel_eval$metric == "wasserstein", ],
                                        as.character(sel_eval$fit[sel_eval$metric == "wasserstein"])), function(x)
  data.frame(fit = as.character(x$fit[1]), n = nrow(x), spearman = round(stats::cor(x$base, x$pred0, method = "spearman"), 3),
             pearson = round(stats::cor(x$base, x$pred0), 3))))
fr2d <- read_rc_tsv(PAPER_ROUND, "analysis", "salehi", "fig2d_wasserstein.tsv")
check_against(f2d_mine, fr2d[fr2d$fit %in% f2d_mine$fit, ], "fit", c("n", "spearman", "pearson"), tol = 1e-9, what = "Fig. 2d")
f2f_mine <- merge(stats::aggregate(win ~ fit + metric, data = transform(sel_eval, fit = as.character(fit)), FUN = mean),
                  stats::aggregate(cbind(n = win) ~ fit + metric, data = transform(sel_eval, fit = as.character(fit)), FUN = length))
fr2f <- read_rc_tsv(PAPER_ROUND, "analysis", "salehi", "fig2f_beat_baseline_eval_pooled.tsv")
check_against(f2f_mine, fr2f[fr2f$fit %in% f2f_mine$fit, ], c("fit", "metric"), c("win", "n"), tol = 1e-9, what = "Fig. 2f pooled")

## 2a ------------------------------------------------------------------------
lineages <- read_rc_rds("data", "paper", "processed", "salehi", "lineages.Rds")
fits <- scores[!duplicated(scores[c("fit", "fi", "min_obs")]), ]
fits <- fits[fits$fit_ok & is.finite(fits$xv), ]
fits$end_uid <- vapply(fits$fi, function(f) utils::tail(lineages[[f]]$ids, 1), numeric(1))
node_cv <- stats::aggregate(xv ~ arm + tp + end_uid, data = fits, FUN = max)
save_table(node_cv, "fig2a_node_cv", "paper")
meta$passage <- as.integer(sub("^X", "", meta$timepoint))
family_order <- c("SA039", "SA906", "SA532", "SA1035", "SA535", "SA609")
rows <- unique(meta[c("PDX_id", "datasetname")])
rows$start <- vapply(rows$datasetname, function(d) min(meta$passage[meta$datasetname == d]), numeric(1))
rows$main <- rows$datasetname %in% c("SA039U", "SA906a", "SA532", "SA1035U", "SA535_CISPLATIN_CombinedU", "SA609")
rows <- rows[order(match(rows$PDX_id, family_order), !rows$main, rows$start, rows$datasetname), ]
rows$y <- rev(seq_len(nrow(rows)))
meta$y <- rows$y[match(meta$datasetname, rows$datasetname)]
# passages on one axis: cell lines by passage / 5 (5 days per passage vs 15), so that both fit one panel
meta$x <- ifelse(meta$PDX_id %in% c("SA039", "SA906"), meta$passage / 5, meta$passage)
edges <- merge(meta[!is.na(meta$parent), c("uid", "parent", "x", "y", "on_treatment")],
               meta[, c("uid", "x", "y")], by.x = "parent", by.y = "uid", suffixes = c("", "_p"))
graph_panel <- function(arm, tp, title) {
  nd <- meta
  cv <- node_cv[node_cv$arm == arm & node_cv$tp == tp, ]
  nd$cv <- cv$xv[match(nd$uid, cv$end_uid)]
  ggplot() +
    geom_segment(data = edges, aes(x = x_p, y = y_p, xend = x, yend = y, colour = on_treatment == "y"), linewidth = 0.5) +
    geom_point(data = nd[is.na(nd$cv), ], aes(x, y), shape = 21, fill = "grey80", colour = "white", size = 2.2) +
    geom_point(data = nd[!is.na(nd$cv), ], aes(x, y, fill = pmax(-1, cv)), shape = 21, colour = "white", size = 2.6, stroke = 0.4) +
    scale_colour_manual(values = c(`FALSE` = "#203A50", `TRUE` = "#d62728"), labels = c("treatment off", "treatment on"), name = NULL) +
    scale_fill_viridis_c(limits = c(-1, 1), name = "CV score", option = "viridis") +
    scale_y_continuous(breaks = rows$y, labels = sub("_CISPLATIN_Combined", "-", rows$datasetname)) +
    labs(x = "passage (cell lines: passage / 5)", y = NULL, title = title) +
    theme(axis.text.y = element_text(size = 6), axis.line.y = element_blank(), axis.ticks.y = element_blank(),
          plot.title = element_text(size = 9.5))
}
p2a <- (graph_panel("KARST", "all", "KARST") | graph_panel("alfak", "all", "alfak") | graph_panel("paper", "all", "paper's fits")) +
  plot_layout(guides = "collect") +
  plot_annotation(title = "Fig. 2a: lineage graph of the Salehi passages, coloured by the CV score",
                  subtitle = "Each node: the best CV score among the fits (every passage of the trajectory, minobs 5/10/20) whose last training passage it is; grey: no such fit.") &
  theme(legend.position = "right")
save_fig(p2a, "fig2a_lineage_cv", "paper", width = 10, height = 5.6)

## 2b ------------------------------------------------------------------------
x0 <- select_by_cv(fits, c("fit", "fi"), "min_obs", "xv")
f2b <- do.call(rbind, lapply(split(x0, list(as.character(x0$fit), x0$ntrain), drop = TRUE), function(y) data.frame(
  fit = as.character(y$fit[1]), ntrain = y$ntrain[1], gap = y$gap[1], trajectories = nrow(y),
  xv_median = round(stats::median(y$xv), 3), xv_share_pos = round(mean(y$xv > 0), 3))))
fr2b <- read_rc_tsv(PAPER_ROUND, "analysis", "salehi", "fig2b_cv_by_length.tsv")
check_against(f2b, fr2b, c("fit", "ntrain"), c("trajectories", "xv_median", "xv_share_pos"), tol = 1e-9, what = "Fig. 2b")
f2b$arm <- fit_arm(f2b$fit); f2b$tp <- fit_design(f2b$fit)
save_table(f2b, "fig2b_cv_by_length", "paper")
# KARST against the like-for-like target: the same fits, the score of
# as_alfak(xval_target = "own"); best minobs per trajectory by that score.
ot <- read_rc_rds(PAPER_ROUND, "tables", "xv_own_target.Rds")
# (A trajectory of two passages is stored under design "ends" for both arms.)
ot <- ot[ot$source == "salehi" & ot$method == "karst" & ot$status == "ok" & is.finite(ot$xv_own_target), ]
ks <- fits[fits$arm == "KARST" & fits$tp == "all", ]
ks$xv <- ot$xv_own_target[match(paste(ks$fi, ks$min_obs, ks$design), paste(ot$dataset, ot$minobs, ot$design))]
ks <- ks[is.finite(ks$xv), ]
x_ot <- select_by_cv(ks, c("fit", "fi"), "min_obs", "xv")
f2b_ot <- do.call(rbind, lapply(split(x_ot, x_ot$ntrain), function(y) data.frame(
  fit = as.character(y$fit[1]), ntrain = y$ntrain[1], trajectories = nrow(y),
  xv_median = round(stats::median(y$xv), 3), xv_share_pos = round(mean(y$xv > 0), 3))))
fr2b_ot <- read_rc_tsv(PAPER_ROUND, "analysis_xv_own_target", "salehi", "fig2b_cv_by_length.tsv")
check_against(f2b_ot, fr2b_ot[fr2b_ot$fit %in% f2b_ot$fit, ], c("fit", "ntrain"), c("trajectories", "xv_median", "xv_share_pos"),
              tol = 1e-9, what = "Fig. 2b, KARST like-for-like target")
save_table(f2b_ot, "fig2b_cv_by_length_own_target", "paper")
d2b <- x0[x0$tp == "all" & x0$arm %in% ARM3, ]
x_ot$arm <- "KARST_own"
d2b <- rbind(d2b[c("arm", "fi", "ntrain", "xv")], x_ot[c("arm", "fi", "ntrain", "xv")])
B_LEV <- c("KARST", "KARST_own", "alfak", "paper")
B_LAB <- c(KARST = "KARST, default target", KARST_own = "KARST, like-for-like target", alfak = "alfak", paper = "paper's fits")
d2b$arm <- factor(d2b$arm, B_LEV)
# Methods side by side along the passages axis (a fixed offset per method plus a
# small vertical jitter), so that every point stays at its CV score. (Ver11
# dodged along the CV axis, which moved the points horizontally.)
off <- c(KARST = -0.27, KARST_own = -0.09, alfak = 0.09, paper = 0.27)
d2b$y <- d2b$ntrain + off[as.character(d2b$arm)]
set.seed(2); d2b$yj <- d2b$y + stats::runif(nrow(d2b), -0.06, 0.06)
med2b <- stats::aggregate(xv ~ arm + ntrain + y, data = transform(d2b, xv = pmax(-1, xv)), FUN = stats::median)
p2b <- ggplot(d2b, aes(pmax(-1, xv), yj, colour = arm, shape = arm)) +
  geom_vline(xintercept = 0, colour = AXIS, linewidth = 0.3) +
  geom_point(size = 0.9, alpha = 0.7) +
  geom_segment(data = med2b, aes(x = xv, xend = xv, y = y - 0.085, yend = y + 0.085, colour = arm), inherit.aes = FALSE,
               linewidth = 1.4, show.legend = FALSE) +
  scale_colour_manual(values = c(KARST = unname(COL["KARST"]), KARST_own = unname(COL["KARST"]), alfak = unname(COL["alfak"]),
                                 paper = unname(COL["paper"])), labels = B_LAB, name = NULL) +
  scale_shape_manual(values = c(KARST = 16, KARST_own = 1, alfak = 16, paper = 16), labels = B_LAB, name = NULL) +
  scale_y_continuous(breaks = 2:10, minor_breaks = NULL) +
  scale_x_continuous(limits = c(-1, 1)) +
  labs(x = "CV score (best minobs per trajectory; below −1 drawn at −1)", y = "training samples (passages)",
       title = "Fig. 2b: CV score by the number of training passages",
       subtitle = paste0("One point per trajectory (every passage fitted); bars: medians. KARST's default target is its own\n",
                         "estimate from all the data; the like-for-like target, as alfak's, comes from the karyotype's own counts.")) +
  theme(legend.position = "top", legend.justification = "left") +
  guides(colour = guide_legend(nrow = 2), shape = guide_legend(nrow = 2))
save_fig(p2b, "fig2b_cv_by_length", "paper", width = 6.8, height = 5)

## 2c ------------------------------------------------------------------------
euc <- sel_eval[sel_eval$metric == "euclidean", ]
fr2c <- read_rc_tsv(PAPER_ROUND, "analysis", "salehi", "fig2c_angle_test.tsv")
N <- 22; a <- 0:180
dens <- function(t) sin(t)^(N - 2) / stats::integrate(function(t) sin(t)^(N - 2), 0, pi)$value
null <- data.frame(angle = a, y = vapply(a * pi / 180, function(t) stats::integrate(dens, 0, t)$value, numeric(1)))
ang <- rbind(
  data.frame(group = arm_tp_label(euc$arm, euc$tp), arm = euc$arm, tp = euc$tp, angle = euc$angle),
  data.frame(group = "forked sisters", arm = "forked", tp = "ref", angle = ref$sisters$value[ref$sisters$metric == "angle"]),
  data.frame(group = "unrelated lineages", arm = "unrelated", tp = "ref", angle = ref$unrelated$angle))
ang <- ang[ang$arm %in% c(ARM3, "forked", "unrelated"), ]
save_table(ang, "fig2c_angles", "paper")
cols2c <- c(COL[c("KARST", "alfak", "paper")], forked = "#8c6d31", unrelated = "#1a9e77")
lab2c <- function(g) {
  t <- fr2c
  t$key <- ifelse(t$group == "predicted", arm_tp_label(fit_arm(t$fit), fit_design(t$fit)),
                  ifelse(t$group == "forked sisters", "forked sisters", "unrelated lineages"))
  i <- match(g, t$key)
  ifelse(is.na(i), g, sprintf("%s: n = %d, median of lineage medians %s°, p = %s", g, t$n[i], f1(t$median_of_medians[i]),
                              ifelse(t$p[i] == 0, "< 0.0001 (10,000 draws)", formatC(t$p[i], format = "g", digits = 2))))
}
plot_2c <- function(tp_sel, title, sub) {
  d <- ang[ang$tp %in% c(tp_sel, "ref"), ]
  d$key <- ifelse(d$arm %in% ARM3, d$arm, d$arm)
  levs <- c(ARM3, "forked", "unrelated")
  d$key <- factor(d$key, levs)
  labs_ <- stats::setNames(lab2c(unique(d$group[order(d$key)])), levels(droplevels(d$key)))
  ggplot(d, aes(angle, colour = key)) +
    geom_line(data = null, aes(angle, y), inherit.aes = FALSE, colour = INK, linetype = "22", linewidth = 0.4) +
    stat_ecdf(aes(linetype = key), linewidth = 0.7, pad = FALSE) +
    scale_colour_manual(values = cols2c, labels = labs_, name = NULL) +
    scale_linetype_manual(values = c(KARST = "solid", alfak = "solid", paper = "22", forked = "solid", unrelated = "solid"),
                          labels = labs_, name = NULL) +
    guides(colour = guide_legend(ncol = 1), linetype = guide_legend(ncol = 1)) +
    labs(x = "angle (degrees)", y = "cumulative frequency", title = title, subtitle = sub) +
    theme(legend.position = "right", legend.text = element_text(size = 6.8))
}
p2c <- plot_2c("all", "Fig. 2c: direction of the forecasts against the next passage",
               "Every passage fitted; paper's selection (CV > 0). Black dashed: random directions in 22 dimensions (theoretical).")
save_fig(p2c, "fig2c_angle", "paper", width = 8.6, height = 3.8)
p2c2 <- plot_2c("ends", "Fig. 2c, additional design: first and last passage only",
                "Not in the paper. Same selection and references.")
save_fig(p2c2, "fig2c_angle_ends", "paper", width = 8.6, height = 3.8)

## 2d ------------------------------------------------------------------------
ws <- sel_eval[sel_eval$metric == "wasserstein" & sel_eval$arm %in% ARM3, ]
ws$panel <- factor(ifelse(ws$tp == "all", "every passage fitted (paper's design)", "first and last passage only (additional)"),
                   c("every passage fitted (paper's design)", "first and last passage only (additional)"))
ws$arm <- factor(ws$arm, ARM_LEVELS)
rho <- do.call(rbind, lapply(split(ws, list(ws$arm, ws$panel), drop = TRUE), function(x) data.frame(
  arm = x$arm[1], panel = x$panel[1], n = nrow(x), rho = stats::cor(x$base, x$pred0, method = "spearman"))))
rho <- rho[order(rho$panel, rho$arm), ]
rho$lab <- sprintf("%s: ρ = %s (n = %d)", ARM_LABELS[as.character(rho$arm)], f2(rho$rho), rho$n)
rlab <- do.call(rbind, lapply(split(rho, rho$panel), function(x) data.frame(panel = x$panel[1], lab = paste(x$lab, collapse = "\n"))))
save_table(ws[c("arm", "tp", "fi", "min_obs", "type", "base", "pred0")], "fig2d_points", "paper")
save_table(rho[c("arm", "panel", "n", "rho")], "fig2d_spearman", "paper")
p2d <- ggplot(ws, aes(base, pred0, colour = arm)) +
  geom_abline(colour = MUTED, linewidth = 0.35, linetype = "dashed") +
  geom_point(aes(shape = arm), size = 1.6, alpha = 0.75) +
  geom_smooth(aes(group = arm), method = "lm", formula = y ~ x, se = FALSE, linewidth = 0.75) +
  geom_text(data = rlab, aes(x = -Inf, y = Inf, label = lab), inherit.aes = FALSE, hjust = -0.04, vjust = 1.15, size = 2.3,
            colour = INK2, family = FONT, lineheight = 0.95) +
  facet_wrap(~ panel) +
  scale_colour_manual(values = COL, labels = ARM_LABELS, name = NULL) +
  scale_shape_manual(values = c(KARST = 16, alfak = 17, paper = 1), labels = ARM_LABELS, name = NULL) +
  labs(x = "actual distance (parent → next passage, Wasserstein)", y = "predicted distance (parent → forecast)",
       title = "Fig. 2d: predicted against actual change between consecutive passages",
       subtitle = paste0("Paper's selection, evaluation passage. ρ: Spearman across forecasts (the paper's statistic).\n",
                         "Lines: least-squares fit of each method; dashed grey: predicted = actual.")) +
  theme(legend.position = "top", legend.justification = "left")
save_fig(p2d, "fig2d_wasserstein", "paper", width = 8.6, height = 4.4)

## 2e-2h ---------------------------------------------------------------------
f2e <- read_rc_tsv(PAPER_ROUND, "analysis", "salehi", "fig2e_beat_baseline_by_day.tsv")
f2e$arm <- fit_arm(f2e$fit); f2e$tp <- fit_design(f2e$fit)
d2e <- f2e[f2e$tp == "all" & f2e$arm %in% ARM3, ]
d2e$arm <- factor(d2e$arm, ARM_LEVELS)
p2e <- ggplot(d2e, aes(tt, win, colour = arm, linetype = arm)) +
  geom_hline(yintercept = 0.5, linetype = 2, colour = "#d62728", linewidth = 0.35) +
  geom_step(linewidth = 0.55) +
  facet_grid(type ~ metric) +
  scale_colour_manual(values = COL, labels = ARM_LABELS, name = NULL) +
  scale_linetype_manual(values = c(KARST = "solid", alfak = "solid", paper = "22"), labels = ARM_LABELS, name = NULL) +
  scale_y_continuous(limits = c(0, 1), breaks = c(0, 0.5, 1)) +
  labs(x = "time since the last training passage (days)", y = "fraction beating the parent",
       title = "Fig. 2e: forecasts beating the static (parent passage) baseline over time",
       subtitle = "Selected trajectories (every passage fitted, CV > 0), per lineage and metric.") +
  theme(legend.position = "top", legend.justification = "left", strip.text.y = element_text(angle = 0))
save_fig(p2e, "fig2e_beat_baseline_by_day", "paper", width = 8.6, height = 6.4)

f2f <- read_rc_tsv(PAPER_ROUND, "analysis", "salehi", "fig2f_beat_baseline_eval.tsv")
f2f$arm <- fit_arm(f2f$fit); f2f$tp <- fit_design(f2f$fit)
f2g <- read_rc_tsv(PAPER_ROUND, "analysis", "salehi", "fig2g_sister_reference.tsv")
d2f <- f2f[f2f$tp == "all" & f2f$arm %in% ARM3, ]
d2f$arm <- factor(d2f$arm, rev(ARM_LEVELS))
lin_levels <- c("SA609", "SA535", "SA532", "SA1035", "p53 k.o")
d2f$type <- factor(d2f$type, rev(lin_levels))
p2f <- ggplot(d2f, aes(win, type, fill = arm)) +
  geom_vline(xintercept = 0.5, linetype = 2, colour = "#d62728", linewidth = 0.35) +
  geom_col(position = position_dodge(width = 0.8), width = 0.75) +
  facet_wrap(~ metric, nrow = 1) +
  scale_fill_manual(values = COL, labels = ARM_LABELS, name = NULL, breaks = ARM_LEVELS) +
  scale_x_continuous(limits = c(0, 1), breaks = c(0, 0.5, 1)) +
  labs(x = "fraction beating baseline", y = NULL, title = "f  forecasts at the next measured passage") +
  theme(legend.position = "top", legend.justification = "left", panel.grid.major.y = element_blank(),
        panel.grid.major.x = element_line(colour = GRID, linewidth = 0.3))
f2g$lineage <- factor(f2g$lineage, rev(lin_levels))
p2g <- ggplot(f2g, aes(win, lineage)) +
  geom_vline(xintercept = 0.5, linetype = 2, colour = "#d62728", linewidth = 0.35) +
  geom_col(fill = "#bdbdbd", width = 0.6) +
  facet_wrap(~ metric, nrow = 1) +
  scale_x_continuous(limits = c(0, 1), breaks = c(0, 0.5, 1)) +
  labs(x = "fraction beating baseline", y = NULL, title = "g  forked sister passages (the data's own reference)") +
  theme(panel.grid.major.y = element_blank(), panel.grid.major.x = element_line(colour = GRID, linewidth = 0.3))
nsis <- as.data.frame(table(lineage = ref$sisters$lineage[ref$sisters$metric == "angle"]))
nsis$group <- "forked"; nsis$arm <- "forked"
npred <- unique(d2f[d2f$metric == "euclidean", c("type", "arm", "n")])
h <- rbind(data.frame(group = "forked", lineage = nsis$lineage, arm = "forked", n = nsis$Freq),
           data.frame(group = "predicted", lineage = npred$type, arm = as.character(npred$arm), n = npred$n))
h$lineage <- factor(h$lineage, rev(lin_levels)); h$arm <- factor(h$arm, rev(c(ARM_LEVELS, "forked")))
save_table(h, "fig2h_passages", "paper")
p2h <- ggplot(h, aes(n, lineage, fill = arm)) +
  geom_col(position = position_dodge(width = 0.8), width = 0.75) +
  facet_wrap(~ group, nrow = 1, scales = "free_x") +
  scale_fill_manual(values = c(COL, forked = "#bdbdbd"), labels = c(ARM_LABELS, forked = "forked sisters"), name = NULL,
                    breaks = c(ARM_LEVELS, "forked")) +
  labs(x = "number of passages", y = NULL, title = "h  passages available for f and g") +
  theme(legend.position = "top", legend.justification = "left", panel.grid.major.y = element_blank())
p2fgh <- (p2f / p2g / p2h) + plot_layout(heights = c(1.2, 1, 1)) +
  plot_annotation(title = "Fig. 2f–h: forecasts beating the parent passage at the evaluation passage",
                  subtitle = "Every passage fitted; paper's selection. One bar per lineage; red dashed: half.")
save_fig(p2fgh, "fig2fgh_beat_baseline", "paper", width = 8.6, height = 8.4)

## facts ----------------------------------------------------------------------
g <- function(tab, arm, tp, col, metric = NULL) {
  x <- tab[tab$arm == arm & tab$tp == tp & (if (is.null(metric)) TRUE else tab$metric == metric), col]
  if (length(x) != 1) stop("fact lookup ", arm, tp, col, metric); x
}
fr2c$arm <- fit_arm(fr2c$fit); fr2c$tp <- fit_design(fr2c$fit)
f2f_mine$arm <- fit_arm(f2f_mine$fit); f2f_mine$tp <- fit_design(f2f_mine$fit)
f2d_mine$arm <- fit_arm(f2d_mine$fit); f2d_mine$tp <- fit_design(f2d_mine$fit)
facts <- list()
for (arm in ARM3) for (tp in c("all", "ends")) {
  if (arm == "paper" && tp == "ends") next
  k <- sprintf("%s_%s", tolower(arm), tp)
  pr <- fr2c[fr2c$group == "predicted", ]
  facts[[paste0("p_f2c_mom_", k)]] <- f1(g(pr, arm, tp, "median_of_medians"))
  facts[[paste0("p_f2c_n_", k)]] <- g(pr, arm, tp, "n")
  facts[[paste0("p_f2d_rho_", k)]] <- f2(g(f2d_mine, arm, tp, "spearman"))
  facts[[paste0("p_f2d_n_", k)]] <- g(f2d_mine, arm, tp, "n")
  for (m in c("cosine", "euclidean", "overlap", "wasserstein")) facts[[sprintf("p_f2f_%s_%s", m, k)]] <- f2(g(f2f_mine, arm, tp, "win", m))
  facts[[paste0("p_f2c_lt90_", k)]] <- pct(mean(euc$angle[euc$arm == arm & euc$tp == tp] < 90))
  facts[[paste0("p_f2c_median_", k)]] <- f1(stats::median(euc$angle[euc$arm == arm & euc$tp == tp]))
}
facts$p_f2c_mom_forked <- f1(fr2c$median_of_medians[fr2c$group == "forked sisters"])
facts$p_f2c_mom_unrelated <- f1(fr2c$median_of_medians[fr2c$group == "unrelated"])
facts$p_f2b_trajectories <- length(unique(x0$fi))
# Comp: the shares beating the parent at the evaluation passage, as a page table.
rd <- do.call(rbind, lapply(ARM3, function(arm) {
  row <- data.frame(Method = unname(ARM_LABELS[arm]), check.names = FALSE)
  for (m in c("cosine", "euclidean", "overlap", "wasserstein"))
    row[[c(cosine = "Cosine", euclidean = "Euclidean", overlap = "Overlap", wasserstein = "Wasserstein")[[m]]]] <- f2(g(f2f_mine, arm, "all", "win", m))
  row$`Forecasts (n)` <- g(f2f_mine, arm, "all", "n", "wasserstein")
  row
}))
dtab <- out_dir("tables", "paper")
utils::write.table(rd, file.path(dtab, "fig2f_reading.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
for (k in seq_len(nrow(f2b_ot))) facts[[sprintf("c_f2b_ot_med_%d", f2b_ot$ntrain[k])]] <- f3(f2b_ot$xv_median[k])
facts$c_f2b_ot_med_all <- f3(stats::median(x_ot$xv))
facts$c_f2b_ks_med_all <- f3(stats::median(x0$xv[x0$arm == "KARST" & x0$tp == "all"]))
facts$c_f2b_ak_med_all <- f3(stats::median(x0$xv[x0$arm == "alfak" & x0$tp == "all"]))
facts$c_f2b_ot_pos <- pct(mean(x_ot$xv > 0))
facts$c_f2b_ks_pos <- pct(mean(x0$xv[x0$arm == "KARST" & x0$tp == "all"] > 0))
facts$c_f2b_ak_pos <- pct(mean(x0$xv[x0$arm == "alfak" & x0$tp == "all"] > 0))
facts$c_f2b_ot_n <- nrow(x_ot)
set_facts("paper_fig2", facts)
finish_script()
