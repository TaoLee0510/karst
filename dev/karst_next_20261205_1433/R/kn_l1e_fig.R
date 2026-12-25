# Step 1.11: recovery slope R (pooled, primary profile cells) by information class and edge type.
# Input: mirrored summaries only (l1e_profile_cells.tsv.gz). Run: Rscript R/kn_l1e_fig.R  (from STUDY)
suppressMessages({library(data.table); library(ggplot2)})
IN  <- "results_hpc/l1e/l1e_20261217b"
OUT <- "report/OL1e_fig"
dir.create(OUT, showWarnings = FALSE, recursive = TRUE)
METHODS <- c("default", "alfak-dev", "alfak-main", "O-L1", "O-L1b")
COL <- c(default = "#0072B2", `alfak-dev` = "#E69F00", `alfak-main` = "#009E73",
         `O-L1` = "#CC79A7", `O-L1b` = "#D55E00")
SHP <- c(default = 16, `alfak-dev` = 17, `alfak-main` = 15, `O-L1` = 18, `O-L1b` = 8)
YLIM <- c(-2.5, 3)
SUPPORT <- "own"   # the only support on which all five methods have a row in every panel
PANELS <- data.table(arm = c("default", "oracle", "both"), rate_set = c("lit1-3", "lit1-3", "r1"),
  panel = c("Start: default; rate level lit1-3", "Start: oracle; rate level lit1-3",
            "Start: both; rate level r1"))
LV <- list(info = c("0", "1", "2-4", "5-19", "20+"), type = paste0("T", 1:5))
XL <- c(info = "Information class of the far end (cells)", type = "Edge type")
GL <- c(iso = "iso (isolated)", chr = "chr", ctx = "ctx")
for (g in names(GL)) {
  x <- fread(file.path(IN, g, "l1e_profile_cells.tsv.gz"))
  for (s in c("info", "type")) {
    d <- merge(x[primary == TRUE & measure == "R" & support == SUPPORT & stratum == s &
                   variant %in% METHODS], PANELS, by = c("arm", "rate_set"))
    d[, level := factor(level, LV[[s]])]
    d[, variant := factor(variant, METHODS)]
    d[, panel := factor(panel, PANELS$panel)]
    d <- d[order(panel, level, variant)]
    nm <- sprintf("l1e_%s_R_by_%s", g, s)
    fwrite(d[, !c("panel")], file.path(OUT, paste0(nm, "_data.tsv")), sep = "\t")
    ok <- d[status == "ok"]; ins <- copy(d[status == "insufficient"])
    lo <- YLIM[1]; hi <- YLIM[2]          # fixed window; values outside are labelled, full values in _data.tsv
    pad <- 0.12 * (hi - lo); base <- lo - pad
    off <- ok[median < lo | median > hi]
    off[, `:=`(y = pmin(pmax(median, lo), hi), lab = sprintf("%.1f", median))]
    ins[, y := base]
    nins <- ins[, .N]
    dg <- position_dodge(width = 0.8)
    p <- ggplot() +
      geom_hline(yintercept = 1, linetype = "dashed", colour = "grey30") +
      geom_hline(yintercept = 0, colour = "grey85") +
      geom_errorbar(data = ok, aes(level, ymin = ci_low, ymax = ci_high, colour = variant, group = variant),
                    position = dg, width = 0.0, linewidth = 0.6) +
      geom_point(data = ok, aes(level, median, colour = variant, shape = variant, group = variant),
                 position = dg, size = 2) +
      geom_text(data = off, aes(level, y, label = lab, colour = variant, group = variant),
                position = dg, size = 2.3, vjust = ifelse(off$median > hi, 1.4, -0.6), show.legend = FALSE) +
      geom_point(data = ins, aes(level, y, colour = variant, group = variant), shape = 1, size = 2,
                 position = dg, stroke = 0.9, show.legend = FALSE) +
      facet_wrap(~panel, nrow = 1) +
      scale_colour_manual(values = COL, drop = FALSE, name = "Method") +
      scale_shape_manual(values = SHP, drop = FALSE, name = "Method") +
      scale_x_discrete(drop = FALSE) +
      scale_y_continuous(expand = expansion(mult = c(0.01, 0.03))) +
      coord_cartesian(ylim = c(base - 0.5 * pad, hi)) +
      labs(x = XL[[s]], y = "Recovery slope R (median, 95% interval)",
           title = sprintf("Group %s: recovery slope by %s", GL[[g]], if (s == "info") "information class" else "edge type"),
           caption = paste0("Dashed line: R = 1. Axis window fixed at [-2.5, 3]: intervals are cut at the window; a median outside it is printed as a number at the edge\n(all values are in the _data.tsv). Open circles at the bottom: cell with fewer than 10 base landscapes (insufficient), no value.\n",
                            "Support: own edges of each method (a method with no row in a panel was not planned in that start). Primary cells.\nSlope pooled over the large edges of all data sets of a base landscape (weighted by Δr²); median over base landscapes, 95% interval from resampling base landscapes.")) +
      theme_bw(base_size = 10) +
      theme(legend.position = "bottom", plot.caption = element_text(hjust = 0, size = 7),
            panel.grid.minor = element_blank(), strip.text = element_text(size = 8))
    ggsave(file.path(OUT, paste0(nm, ".pdf")), p, width = 11, height = 4.3)
    ggsave(file.path(OUT, paste0(nm, ".png")), p, width = 11, height = 4.3, dpi = 150)
    cat(nm, "rows", nrow(d), "ok", nrow(ok), "insufficient", nins, "\n")
  }
}
