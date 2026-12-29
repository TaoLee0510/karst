# Figures of report/REP_L2d_gap_Ver1.md (plan L2d-GAP, step 3.3). Reads only the score folder S.
# Usage: Rscript R/kn_l2d_gap_report_fig.R <STUDY>
# Writes report/fig_L2d_gap/fig1_split.{pdf,png} and fig2_repair.{pdf,png}.
suppressPackageStartupMessages({library(data.table); library(ggplot2); library(patchwork)})
study <- commandArgs(TRUE)[1]
S <- file.path(study, "results_local/l2d_gap/score_u1"); OUT <- file.path(study, "report/fig_L2d_gap")
MANIFEST <- "d77f70504d31c3b75e36ad9ffea2c48add35ae537c75a225b2e2fe31750cc747"
sha <- function(f) sub(" .*", "", system2("shasum", c("-a", "256", shQuote(f)), stdout = TRUE))
stopifnot(sha(file.path(S, "gap_manifest.tsv")) == MANIFEST)
man <- fread(file.path(S, "gap_manifest.tsv"))
stopifnot(all(vapply(file.path(S, man$file), sha, "") == man$sha256))
sp <- fread(file.path(S, "gap_split.tsv"), na.strings = "NA"); cm <- fread(file.path(S, "gap_compare.tsv"), na.strings = "NA")

sets <- c(own_pool3 = "Own landscapes", cpl_str = "Coupling: strongest", cpl_m0p50 = "Coupling set at \u22120.50",
          cpl_m0p25 = "Coupling set at \u22120.25", cpl_p0p00 = "Coupling set at 0", cpl_p0p25 = "Coupling set at +0.25")
rd <- c(main = "all days", day11 = "day 11", day26 = "day 26", day70 = "day 70")
prep <- function(d) d[reading %in% names(rd)][, `:=`(setf = factor(sets[set], levels = sets), rf = factor(rd[reading], levels = rd))]
sp <- prep(sp); cm <- prep(cm)
ink <- "#1f1f1f"; ink2 <- "#5f5f5f"; grid <- "#e6e6e6"
pal <- c("Starting cells lost" = "#257de0", "Cells lost on the way" = "#f47230", "Wrong fitness values" = "#00b894")
whole <- "Reach (the first two together)"
th <- theme_minimal(base_size = 9.5) + theme(panel.grid.minor = element_blank(), panel.grid.major.x = element_blank(),
  panel.grid.major.y = element_line(colour = grid, linewidth = 0.3), strip.text = element_text(face = "bold", hjust = 0, colour = ink),
  axis.text = element_text(colour = ink2), axis.title = element_text(colour = ink2), legend.position = "top", legend.justification = "left",
  legend.title = element_blank(), plot.title = element_text(size = 10.5, face = "bold", colour = ink), plot.title.position = "plot",
  panel.spacing.x = unit(12, "pt"), plot.background = element_rect(fill = "white", colour = NA))
lev <- c(names(pal), whole)
cols <- c(pal, setNames(ink, whole)); shp <- setNames(c(16, 17, 15, 18), lev)
long <- rbindlist(lapply(c(a = 1, b = 2, c = 3, ab = 4), function(i) { k <- c("a", "b", "c", "ab")[i]
  data.table(setf = sp$setf, rf = sp$rf, part = factor(lev[i], levels = lev), y = 100 * sp[[paste0("share_", k)]],
             lo = 100 * sp[[paste0("share_", k, "_lo")]], hi = 100 * sp[[paste0("share_", k, "_hi")]]) }))
stopifnot(nrow(long) == 96, !anyNA(long$lo))
pd <- position_dodge(width = 0.68)
sep <- geom_vline(xintercept = 1.5, colour = "#bdbdbd", linewidth = 0.3)
pA <- ggplot(long, aes(rf, y, colour = part, shape = part)) + sep +
  geom_hline(yintercept = c(0, 100), colour = "#9a9a9a", linewidth = 0.35) + geom_hline(yintercept = 50, colour = ink, linetype = "dashed", linewidth = 0.35) +
  geom_linerange(aes(ymin = lo, ymax = hi), position = pd, linewidth = 0.7) + geom_point(position = pd, size = 2.3) +
  facet_wrap(~setf, ncol = 3, axes = "all_x") + scale_colour_manual(values = cols, limits = lev) + scale_shape_manual(values = shp, limits = lev) +
  scale_y_continuous(breaks = seq(0, 100, 25), limits = c(min(0, long$lo), max(100, long$hi))) +
  labs(title = "A. Share of the gap, % (mean over bases, 95% interval). Reach wholly above the dashed 50% line = \"mainly reach\"", x = NULL, y = "% of the gap") + th
nat <- rbindlist(lapply(1:3, function(i) data.table(setf = sp$setf, rf = sp$rf, part = factor(lev[i], levels = lev), y = sp[[paste0("mean_", c("a", "b", "c")[i])]])))
gl <- "Gap (the three parts together), with 95% interval"
pB <- ggplot(nat, aes(rf, y)) + sep + geom_hline(yintercept = 0, colour = "#9a9a9a", linewidth = 0.35) +
  geom_linerange(data = sp, aes(x = rf, ymin = gap_lo, ymax = gap_hi), inherit.aes = FALSE, colour = ink2, linewidth = 0.7, position = position_nudge(x = 0.32)) +
  geom_point(data = sp, aes(x = rf, y = mean_gap, fill = gl), shape = 23, colour = ink2, size = 2.4, position = position_nudge(x = 0.32)) +
  geom_point(aes(colour = part, shape = part), position = position_dodge(width = 0.5), size = 2.3, show.legend = FALSE) +
  facet_wrap(~setf, ncol = 3, axes = "all_x") + scale_colour_manual(values = cols, limits = lev) + scale_shape_manual(values = shp, limits = lev) +
  scale_fill_manual(values = setNames("white", gl)) +
  labs(title = "B. Size, nat per cell (mean over bases; above 0 = default KARST loses this much)", x = NULL, y = "nat per cell") + th
f1 <- pA / pB
save2 <- function(p, name, w, h) { ggsave(file.path(OUT, paste0(name, ".pdf")), p, width = w, height = h, device = cairo_pdf)
  ggsave(file.path(OUT, paste0(name, ".png")), p, width = w, height = h, dpi = 200, bg = "white") }
save2(f1, "fig1_split", 9.5, 10.5)

r <- cm[comparison %in% c("Kfill-K", "Kfill-N")]
l2 <- c("against default KARST", "against the neutral forecast")
r[, vs := factor(ifelse(comparison == "Kfill-K", l2[1], l2[2]), levels = l2)]
stopifnot(nrow(r) == 48, !anyNA(r$lo))
pd2 <- position_dodge(width = 0.45)
f2 <- ggplot(r, aes(rf, D, colour = vs, shape = vs)) + sep + geom_hline(yintercept = 0, colour = ink, linewidth = 0.4) +
  geom_linerange(aes(ymin = lo, ymax = hi), position = pd2, linewidth = 0.8) + geom_point(position = pd2, size = 2.6) +
  facet_wrap(~setf, ncol = 3, axes = "all_x") + scale_colour_manual(values = setNames(c("#257de0", "#f47230"), l2)) +
  scale_shape_manual(values = setNames(c(16, 17), l2)) +
  labs(title = "KARST with the missing starting cells added: score difference (above 0 = the repaired forecast is better)", x = NULL,
       y = "nat per cell (median over bases, 95% interval)") + th
save2(f2, "fig2_repair", 9.5, 6)
cat("figures written\n")
