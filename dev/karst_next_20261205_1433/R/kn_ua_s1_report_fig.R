# kn_ua_s1_report_fig.R | line UA, step 1.7s. Three figures of the report, from the score tables only.
# Usage: Rscript R/kn_ua_s1_report_fig.R      (working folder = STUDY); writes PDF and PNG to report/fig_UA_stage1/
options(stringsAsFactors = FALSE)
suppressPackageStartupMessages(library(ggplot2))
S <- "results_local/ua/ua_s1_20261225/score"; OUT <- "report/fig_UA_stage1"
sha <- function(f) sub(" .*", "", system2("shasum", c("-a", "256", shQuote(f)), stdout = TRUE))
MAN <- c(forecast = "4e8abe57b5ab3867c560d7f4fbbf95fa4e6bdf04eed4cf9e674999e2f69e2730",
         axis1 = "6ac806ae53c95f47e807223b18c1261a588575647e1cd3b8f6da3cdf709fc49f")
rd <- function(d, f) { m <- file.path(S, d, "ua_manifest.tsv"); stopifnot(sha(m) == MAN[[d]]); t <- read.delim(m); p <- file.path(S, d, f)
  stopifnot(sha(p) == t$sha256[t$file == f]); read.delim(p, na.strings = "NA") }
COL <- c("#257de0", "#f47230", "#00b894"); INK <- "#191919"; INK2 <- "#666666"; mn <- function(x) sub("-", "\u2212", format(x), fixed = TRUE)
th <- theme_minimal(base_size = 10) + theme(panel.grid.minor = element_blank(), panel.grid.major.x = element_blank(), panel.grid.major.y = element_line(colour = "#e6e6e6", linewidth = 0.3),
  text = element_text(colour = INK), axis.text = element_text(colour = INK2), strip.text = element_text(colour = INK, face = "bold", hjust = 0, size = 9), legend.position = "top", legend.justification = "left", legend.margin = margin(0, 0, 0, 0), legend.box.spacing = unit(4, "pt"),
  plot.background = element_rect(fill = "white", colour = NA), plot.title = element_text(size = 11, face = "bold"), plot.title.position = "plot", panel.spacing = unit(12, "pt"))
save2 <- function(p, n, w, h) { ggsave(file.path(OUT, paste0(n, ".pdf")), p, width = w, height = h, device = cairo_pdf); ggsave(file.path(OUT, paste0(n, ".png")), p, width = w, height = h, dpi = 200); cat(n, "\n") }
P4 <- c(pilot_own_pool3 = "Own landscapes\n(12 bases)", pilot_cpl_old15 = "Coupled landscapes\n(6 bases)", "pilot_bg-G" = "Controls A, no event\n(6 bases)", "pilot_bg-MG" = "Controls B, no event\n(6 bases)")

# Figure 1: neutral's lead over default KARST and its three parts, per pilot set
t <- rd("forecast", "ua_part2.tsv"); t <- t[t$reading == "p2:main", ]
stopifnot(identical(t$n_bases[match(names(P4), t$set)], c(12L, 6L, 6L, 6L)))
parts <- c(gap = "Neutral's lead", level = "Growth level", support = "Karyotypes missing", values = "Relative values")
d <- do.call(rbind, lapply(names(parts), function(p) data.frame(set = t$set, part = parts[[p]], y = t[[paste0("mean_", p)]],
  lo = if (p == "gap") t$gap_lo else t[[paste0("mean_", p, "_lo")]], hi = if (p == "gap") t$gap_hi else t[[paste0("mean_", p, "_hi")]], what = if (p == "gap") "the whole lead" else "a part of it")))
d$set <- factor(P4[d$set], P4); d$part <- factor(d$part, rev(parts))
p1 <- ggplot(d, aes(y, part, colour = what)) + geom_vline(xintercept = 0, colour = INK2, linewidth = 0.4) + geom_errorbar(aes(xmin = lo, xmax = hi), orientation = "y", width = 0, linewidth = 0.8) + geom_point(size = 2.8) +
  geom_label(aes(label = sub("-", "\u2212", sprintf("%+.2f", y))), vjust = -0.6, size = 2.9, colour = INK, fill = "white", linewidth = 0, label.padding = unit(1, "pt"), show.legend = FALSE) + facet_wrap(~set, nrow = 1) +
  scale_colour_manual(breaks = c("the whole lead", "a part of it"), values = c("the whole lead" = INK, "a part of it" = COL[1]), name = NULL) + labs(x = "nat per cell; mean over bases, 95% interval", y = NULL, title = "Where neutral's lead over default KARST comes from") +
  th + theme(panel.grid.major.x = element_line(colour = "#e6e6e6", linewidth = 0.3), panel.grid.major.y = element_blank())
save2(p1, "fig1_level_part", 9.2, 3.4)

# Figure 2: the repair by forecast day over training interval
t <- rd("forecast", "ua_part5_bins.tsv"); t <- t[t$set %in% c("own_pool3", "cpl_old15") & t$quantity %in% c("Kfill-K", "Kfill-N"), ]
t$set <- factor(c(own_pool3 = "Own landscapes (23 bases)", cpl_old15 = "Coupled landscapes together (15 bases)")[t$set], c("Own landscapes (23 bases)", "Coupled landscapes together (15 bases)"))
stopifnot(all(t$n_bases == ifelse(grepl("^Own", t$set), 23L, 15L)))
t$bin <- factor(c("p5:bin:below1" = "below 1", "p5:bin:1to3" = "1 to 3", "p5:bin:above3" = "above 3")[t$reading], c("below 1", "1 to 3", "above 3"))
t$q <- factor(c("Kfill-K" = "Repair minus default KARST", "Kfill-N" = "Repair minus neutral")[t$quantity], c("Repair minus default KARST", "Repair minus neutral"))
pd <- position_dodge(width = 0.4)
p2 <- ggplot(t, aes(bin, median, colour = q, shape = q)) + geom_hline(yintercept = 0, colour = INK2, linewidth = 0.4) + geom_errorbar(aes(ymin = lo, ymax = hi), width = 0, linewidth = 0.8, position = pd) + geom_point(size = 2.8, position = pd) +
  facet_wrap(~set) + scale_colour_manual(values = COL[1:2], name = NULL) + scale_shape_manual(values = c(16, 17), name = NULL) +
  scale_y_continuous(labels = mn) + labs(x = "forecast day divided by training interval", y = "nat per cell; median over bases, 95% interval", title = "What the repair does, by how far the forecast goes beyond the data") + th
save2(p2, "fig2_repair_by_horizon", 7.6, 3.8)

# Figure 3: steps between neighbouring karyotypes, by cells at the far end
t <- rd("axis1", "ua_item5.tsv"); t <- t[t$set %in% c("own_pool3", "cpl_old15") & t$nodes == "study" & t$arm == "oracle" & t$role == "main" & t$quantity %in% c("r_large", "r_small"), ]
cl <- c(far0 = "0", far1 = "1", "far2-4" = "2\u20134", "far5-19" = "5\u201319", "far20+" = "20+"); t$cl <- factor(cl[t$cell], cl)
t$set <- factor(c(own_pool3 = "Own landscapes", cpl_old15 = "Coupled landscapes together")[t$set], c("Own landscapes", "Coupled landscapes together"))
t$q <- factor(c(r_large = "Large steps: share recovered\n(1 = in full, 0 = none)", r_small = "Small steps: error\n(1 = as large as when no step is assumed)")[t$quantity])
nr <- t[is.na(t$lo), ]; cat("points without an interval:", paste(nr$set, nr$cell, nr$quantity, nr$n_bases), "\n")
p3 <- ggplot(t, aes(cl, median, colour = set, shape = set)) + geom_hline(data = data.frame(q = levels(t$q), y = 1), aes(yintercept = y), colour = INK2, linewidth = 0.4, linetype = "22") +
  geom_errorbar(aes(ymin = lo, ymax = hi), width = 0, linewidth = 0.8, position = pd, na.rm = TRUE) + geom_point(size = 2.8, position = pd) +
  facet_wrap(~q, scales = "free_y") + scale_colour_manual(values = COL[1:2], name = NULL) + scale_shape_manual(values = c(16, 17), name = NULL) + scale_y_continuous(limits = c(0, NA), expand = expansion(mult = c(0, 0.05))) +
  labs(x = "training cells at the end of the step that has fewer", y = "median over bases, 95% interval", title = "Steps between neighbouring karyotypes, fit with the true rate") + th
save2(p3, "fig3_steps_by_cells", 7.6, 3.8)
