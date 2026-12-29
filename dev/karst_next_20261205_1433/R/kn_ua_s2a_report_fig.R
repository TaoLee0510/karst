# Figures of report/REP_UA_stage2A1_Ver1.md (step 2A.8). Author: agent UA_2A.8.
# Reads the score tables of stage 2A-1 only (folder S), each checked against ua_manifest.tsv.
# Run from the study folder: Rscript R/kn_ua_s2a_report_fig.R
suppressPackageStartupMessages(library(ggplot2))
S <- "results_local/ua/ua_s2a_20261225/score"
OUT <- "report/fig_UA_stage2A1"
MAN_SHA <- "390dccf5431ba6f8f6774fdfc26f3c37b786462f960fd0c9d21294b9cb61e27f"
sha <- function(f) sub(" .*", "", system2("shasum", c("-a", "256", shQuote(f)), stdout = TRUE))
stopifnot(dir.exists(OUT), sha(file.path(S, "ua_manifest.tsv")) == MAN_SHA)
man <- read.delim(file.path(S, "ua_manifest.tsv"))
man <- man[man$role == "output", ]
rd <- function(f) {
  stopifnot(sha(file.path(S, f)) == man$sha256[man$file == f])
  d <- read.delim(file.path(S, f), check.names = FALSE)
  stopifnot(!"split" %in% names(d))
  d
}

SETS <- c(pilot_own_pool3 = "Own landscapes (12 bases)", pilot_cpl_old15 = "Coupled landscapes (6 bases)")
ARMS <- c("K0m" = "KARST at the model's level", "F1a-m" = "All starting cells, first form",
          "F1b-m" = "All starting cells, second form", "F1c-m" = "All starting cells, third form",
          "N" = "Neutral", "T" = "True landscape", "K0" = "Default KARST")
INK <- "#191919"; INK2 <- "#666666"
COL <- c("#257de0", "#f47230", "#00b894", "#f2a600", "#8c8c8c", INK, INK2)
SHP <- c(15, 16, 17, 18, 1, 4, 0)
names(COL) <- names(SHP) <- ARMS

th <- theme_minimal(base_size = 10) +
  theme(panel.grid.minor = element_blank(), panel.grid.major = element_line(colour = "#e7e7e7", linewidth = 0.3),
        strip.text = element_text(face = "bold", colour = INK, hjust = 0), axis.text = element_text(colour = INK2),
        axis.title = element_text(colour = INK2), legend.text = element_text(colour = INK),
        plot.background = element_rect(fill = "white", colour = NA), panel.spacing = unit(1, "lines"))
save2 <- function(p, name, w, h) {
  ggsave(file.path(OUT, paste0(name, ".pdf")), p, width = w, height = h, device = "pdf", useDingbats = FALSE)
  ggsave(file.path(OUT, paste0(name, ".png")), p, width = w, height = h, dpi = 200)
}

# Figure 1: log score and selection signal against default KARST, side by side
ls1 <- rd("ua_diff.tsv"); f2 <- rd("ua_fig2d.tsv")
arms1 <- c("K0m", "F1a-m", "F1b-m", "F1c-m", "N", "T")
a <- subset(ls1, engine == "abm5" & ref == "K0" & arm %in% arms1 & set %in% names(SETS))
b <- subset(f2, engine == "abm5" & ref == "K0" & arm %in% arms1 & set %in% names(SETS))
QTY <- c("Log score, nat per cell", "Selection signal, rank correlation")
d1 <- rbind(data.frame(q = QTY[1], a[c("set", "arm")], v = a$D, lo = a$lo, hi = a$hi),
            data.frame(q = QTY[2], b[c("set", "arm")], v = b$estimate, lo = b$ci_low, hi = b$ci_high))
stopifnot(nrow(d1) == 24, !anyNA(d1))
d1$q <- factor(d1$q, QTY)
d1$set <- factor(SETS[d1$set], SETS)
d1$name <- factor(ARMS[d1$arm], rev(ARMS[arms1]))
d1$kind <- ifelse(d1$arm %in% c("N", "T"), "Yardstick (uses the truth)", "KARST")
bound <- data.frame(q = factor(QTY[2], QTY), x = -0.03)
p1 <- ggplot(d1, aes(v, name, colour = kind, shape = kind)) +
  geom_vline(xintercept = 0, colour = "#c2c2c2", linewidth = 0.5) +
  geom_vline(data = bound, aes(xintercept = x), linetype = "22", colour = "#dc3c3d", linewidth = 0.4) +
  geom_linerange(aes(xmin = lo, xmax = hi), linewidth = 0.8) + geom_point(size = 2.6) +
  facet_grid(set ~ q, scales = "free_x") +
  scale_colour_manual(values = c("KARST" = "#257de0", "Yardstick (uses the truth)" = INK2)) +
  scale_shape_manual(values = c("KARST" = 16, "Yardstick (uses the truth)" = 15)) +
  labs(x = "Difference to default KARST (above 0: better than default KARST)", y = NULL, colour = NULL, shape = NULL) +
  th + theme(legend.position = "top", strip.text.y = element_text(angle = 270, hjust = 0.5))
save2(p1, "fig1_two_directions", 8.2, 4.8)

# Figure 2: the selection signal itself, by forecast day (no intervals in the table)
bd <- subset(rd("ua_fig2d_by_day.tsv"), engine == "abm5" & set %in% names(SETS))
arms2 <- c("F1a-m", "F1b-m", "F1c-m", "N", "T")
d2 <- rbind(subset(bd, ref == "K0" & arm %in% arms2)[c("set", "arm", "horizon", "rho_a")],
            within(subset(bd, ref == "K0" & arm == "T"), { rho_a <- rho_b; arm <- "K0" })[c("set", "arm", "horizon", "rho_a")])
stopifnot(nrow(d2) == 36)
d2$set <- factor(SETS[d2$set], SETS)
d2$name <- factor(ARMS[d2$arm], ARMS[c("T", "K0", "F1c-m", "F1b-m", "F1a-m", "N")])
d2$x <- factor(d2$horizon)
p2 <- ggplot(d2, aes(x, rho_a, colour = name, shape = name, linetype = name, group = name)) +
  geom_line(linewidth = 0.8) + geom_point(size = 2.8, stroke = 1) + facet_wrap(~set) +
  scale_colour_manual(values = COL) + scale_shape_manual(values = SHP) +
  scale_linetype_manual(values = setNames(c("solid", "solid", "solid", "solid", "42", "42", "42"), ARMS)) +
  scale_y_continuous(limits = c(0, 1), breaks = seq(0, 1, 0.2)) +
  labs(x = "Forecast day", y = "Selection signal (rank correlation)", colour = NULL, shape = NULL, linetype = NULL) +
  th + theme(legend.position = "right", legend.key.width = unit(2.2, "lines"))
save2(p2, "fig2_selection_by_day", 8.2, 3.6)

# Figure 3: log score against default KARST by forecast day over training interval
BIN <- c(below1 = "below 1", "1to3" = "1 to 3", above3 = "above 3")
arms3 <- c("K0m", "F1a-m", "F1b-m", "F1c-m")
d3 <- subset(rd("ua_beside_bins.tsv"), engine == "abm5" & arm %in% arms3 & set %in% names(SETS))
stopifnot(nrow(d3) == 24, !anyNA(d3$lo))
d3$set <- factor(SETS[d3$set], SETS)
d3$name <- factor(ARMS[d3$arm], ARMS[arms3])
d3$x <- factor(BIN[d3$bin], BIN)
pd <- position_dodge(width = 0.6)
p3 <- ggplot(d3, aes(x, value, colour = name, shape = name)) +
  geom_hline(yintercept = 0, colour = "#c2c2c2", linewidth = 0.5) +
  geom_linerange(aes(ymin = lo, ymax = hi), linewidth = 0.8, position = pd) +
  geom_point(size = 2.8, position = pd) + facet_wrap(~set) +
  scale_colour_manual(values = COL) + scale_shape_manual(values = SHP) +
  labs(x = "Forecast day divided by training interval", y = "Log score minus default KARST,\nnat per cell", colour = NULL, shape = NULL) +
  th + theme(legend.position = "top") + guides(colour = guide_legend(nrow = 2))
save2(p3, "fig3_score_by_horizon", 8.2, 4)
cat("figures written\n")
