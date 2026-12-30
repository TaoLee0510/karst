# WP2, step 40: the figures of the reconciled real-data summary.
#
#   Rscript wp2_realdata/40_figures.R
#
# Reads WP2_OUT/tables/wp2/evidence_matrix.tsv (step 30). Writes
# WP2_OUT/figures/wp2/ (each as PDF and PNG):
#   forest_<metric>   forest plot of one metric: KARST - alfak-dev, KARST -
#                     alfak-main, and each method minus "no change" and minus
#                     its neutral spread; rows by target and horizon, panels by
#                     design (first and last passage; all time points). The
#                     estimate is oriented so that right of 0 favours the first
#                     side; bars are 95% intervals of the lineage-type bootstrap.
#                     Main view: every minobs, rows both sides score ("common").
#                     Metrics: log score per cell, closer than no change, angle
#                     (Fig. 2c), rank correlation (Fig. 2d), and T2's two
#                     metrics (forest_t2)
#   horizon_T5, horizon_T3   each method's gain in log score per cell over "no
#                     change" and over its neutral spread, by days ahead (T5:
#                     from the last passage; T3: from the first passage to the
#                     passages in between); every method in one panel, panels
#                     by design
# Colours: categorical slots of the round's reference palette in fixed order
# (validated: adjacent and all-pairs CVD separation pass; below 3:1 contrast
# on white, so every colour has a shape and a legend, and the numbers are in
# tables/wp2/evidence_matrix.tsv).
suppressPackageStartupMessages({
  library(data.table)
  library(ggplot2)
})
source(file.path(Sys.getenv("ROUND_HOME"), "wp2_realdata", "wp2_lib.R"))
paths <- wp2_paths()
fig <- paths$figures
dir.create(fig, recursive = TRUE, showWarnings = FALSE)
em <- fread(file.path(paths$tables, "evidence_matrix.tsv"))
main <- em[subset == "all minobs" & version == "common" & comparison %in% c("method", "baseline")]
primary <- c("e2", "model", "W", "W, paper day", "paper day")
main <- main[variant %in% primary]

ink <- "#191919"; ink2 <- "#666666"; grid_ink <- "#e6e6e6"
kind_cols <- c("method minus method" = "#257de0", "minus no change" = "#f47230", "minus neutral spread" = "#00b894")
kind_shapes <- c("method minus method" = 16, "minus no change" = 17, "minus neutral spread" = 15)
method_cols <- c("KARST" = "#257de0", "alfak-dev" = "#f47230", "alfak-main" = "#00b894", "KARST pairwise" = "#f2a600",
                 "KARST state space" = "#ee7fac")
method_shapes <- c("KARST" = 16, "alfak-dev" = 17, "alfak-main" = 15, "KARST pairwise" = 18, "KARST state space" = 4)
theme_wp2 <- theme_minimal(base_size = 8) +
  theme(text = element_text(colour = ink), axis.text = element_text(colour = ink2),
        panel.grid.major.y = element_blank(), panel.grid.minor = element_blank(),
        panel.grid.major.x = element_line(colour = grid_ink, linewidth = 0.3),
        strip.text = element_text(colour = ink, face = "bold", hjust = 0), strip.text.y = element_text(angle = 0),
        legend.position = "top", legend.title = element_blank(), plot.background = element_rect(fill = "white", colour = NA))
save_both <- function(p, name, width, height) {
  ggsave(file.path(fig, paste0(name, ".pdf")), p, width = width, height = height, units = "mm", limitsize = FALSE)
  ggsave(file.path(fig, paste0(name, ".png")), p, width = width, height = height, units = "mm", dpi = 200, bg = "white",
         limitsize = FALSE)
}
method_of <- function(arm) sub(", (first and last|all time points)$", "", arm)
design_label <- c(ends = "first and last passage", all = "all time points")

## Forest plots --------------------------------------------------------------------------
f <- main[comparison == "baseline" | (method_of(first) == "KARST" & method_of(second) %in% c("alfak-dev", "alfak-main"))]
f <- f[second != "sister passage"]
f[, kind := fifelse(comparison == "method", "method minus method",
                    fifelse(second == "neutral spread", "minus neutral spread", "minus no change"))]
kind_cols["minus reference"] <- kind_cols[["minus no change"]]
kind_shapes["minus reference"] <- kind_shapes[["minus no change"]]
f[second %in% c("equal-win reference", "random direction (90 degrees)"), kind := "minus reference"]
f[, kind := factor(kind, names(kind_cols))]
f[, label := fifelse(comparison == "method", paste(method_of(first), "-", method_of(second)),
                     paste(method_of(first), "-", second))]
lab_levels <- c("KARST - alfak-dev", "KARST - alfak-main",
                unlist(lapply(c("KARST", "KARST pairwise", "KARST state space", "alfak-dev", "alfak-main"),
                              function(m) paste(m, "-", c("no change", "neutral spread", "equal-win reference",
                                                           "random direction (90 degrees)")))))
f[, label := factor(label, rev(lab_levels))]
f[, panel_row := paste(target, horizon)]
hz_order <- c("first", "in between", "last", "all", "next passage", "<=15 days", "16-30 days", "31-60 days", ">60 days",
              "fork daughters")
f[, panel_row := factor(panel_row, unique(paste(rep(c("T2", "T3", "T4", "T5", "T6"), each = length(hz_order)),
                                                 hz_order)))]
f[, design := factor(design_label[design], design_label)]
metric_files <- c("log score per cell" = "log_score", "closer than no change" = "closer", "angle" = "angle",
                  "rank correlation" = "rank_correlation")
x_titles <- c("log score per cell" = "difference in mean log score per cell (right: first side better)",
              "closer than no change" = "difference in share closer than no change (equal-win reference: 0.5)",
              "angle" = "difference in median angle, degrees (random direction: 90; right: first side's angle smaller)",
              "rank correlation" = "difference in Spearman correlation (Fig. 2d; right: first side better)")
forest <- function(d, xlab, title) {
  ggplot(d, aes(estimate_oriented, label, colour = kind, shape = kind)) +
    geom_vline(xintercept = 0, colour = ink2, linewidth = 0.3) +
    geom_errorbar(aes(xmin = low_oriented, xmax = high_oriented), orientation = "y", width = 0, linewidth = 0.5) +
    geom_point(size = 2) +
    facet_grid(panel_row ~ design, scales = "free_y", space = "free_y") +
    scale_colour_manual(values = kind_cols) + scale_shape_manual(values = kind_shapes) +
    labs(x = xlab, y = NULL, title = title,
         subtitle = "Salehi passages; minobs 5, 10, 20 pooled; rows both sides score; 95% intervals: lineage-type bootstrap") +
    theme_wp2
}
for (m in names(metric_files)) {
  d <- f[metric == m & target != "T2"]
  if (!nrow(d)) next
  h <- 30 + 3.2 * nrow(unique(d[, .(panel_row, label)])) / max(1, uniqueN(d$design)) + 6 * uniqueN(d$panel_row)
  save_both(forest(d, x_titles[[m]], paste("WP2 evidence:", m)), paste0("forest_", metric_files[[m]]), 190, h)
}
d2 <- f[target == "T2"]
if (nrow(d2)) {
  d2[, panel_row := paste(metric, "|", horizon)]
  h <- 30 + 3.2 * nrow(unique(d2[, .(panel_row, label)])) / max(1, uniqueN(d2$design)) + 6 * uniqueN(d2$panel_row)
  save_both(forest(d2, "difference (oriented: right = first side fits the training time points better)",
                   "WP2 evidence: T2 retrospective fit of the frequent karyotypes (KARST: expected composition)"),
            "forest_t2", 190, h)
}

## By days ahead -------------------------------------------------------------------------------
for (t in c("T5", "T3")) {
  d <- em[target == t & metric == "log score per cell" & variant == "e2" & subset == "all minobs" & version == "common" &
            comparison == "baseline" & second %in% c("no change", "neutral spread") & horizon != "all"]
  if (!nrow(d)) next
  d[, method := factor(method_of(first), names(method_cols))]
  d[, design := factor(design_label[design], design_label)]
  d[, horizon := factor(horizon, c("<=15 days", "16-30 days", "31-60 days", ">60 days"))]
  d[, baseline := factor(paste("gain over", second), c("gain over no change", "gain over neutral spread"))]
  pd <- position_dodge(width = 0.6)
  p <- ggplot(d, aes(horizon, estimate, colour = method, shape = method, group = method)) +
    geom_hline(yintercept = 0, colour = ink2, linewidth = 0.3) +
    geom_errorbar(aes(ymin = low, ymax = high), width = 0, linewidth = 0.5, position = pd) +
    geom_point(size = 2, position = pd) +
    facet_grid(baseline ~ design, scales = "free_y") +
    scale_colour_manual(values = method_cols, drop = TRUE) + scale_shape_manual(values = method_shapes, drop = TRUE) +
    labs(x = if (t == "T5") "days ahead of the last fitted passage" else "days after the first passage (passages in between)",
         y = "mean log score per cell, difference", title = if (t == "T5") "T5: forecasts of later passages" else
           "T3: passages in between, left out of the fit",
         subtitle = "rows each method scores; minobs pooled; 95% intervals: lineage-type bootstrap") +
    theme_wp2 + theme(panel.grid.major.y = element_line(colour = grid_ink, linewidth = 0.3),
                      panel.grid.major.x = element_blank())
  save_both(p, paste0("horizon_", t), 190, 120)
}
cat("figures in", fig, ":", paste(list.files(fig), collapse = ", "), "\n")
