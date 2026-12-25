# kn_l1e_fc_fig.R: figures of the stage F report (PLAN_OL1e Amendment 1, step F.8; agent OL1E_F_8).
# Reads only the mirrored summaries results_hpc/l1e_fc/l1e_fc_20261217b/ (no unit or pair table, no split
# column). All methods in one panel; panels by horizon and rate set, never by method. Group iso (the group of
# the main reading); rate set lit1-3 is view `oracle`, r1 is view `both` (D1e_FORECAST 2.1).
# Each figure: PDF, PNG and <name>_data.tsv (the plotted rows). sha256.txt lists every output.
# Run from the study folder: Rscript R/kn_l1e_fc_fig.R
suppressPackageStartupMessages(library(ggplot2))

mir <- "results_hpc/l1e_fc/l1e_fc_20261217b"
out <- "report/OL1e_fc_fig"
dir.create(out, showWarnings = FALSE, recursive = TRUE)

# Mirror check before any read.
ms <- read.table(file.path(mir, "mirror.sha256"), col.names = c("sha", "file"), stringsAsFactors = FALSE)
for (i in seq_len(nrow(ms))) {
  h <- strsplit(system2("shasum", c("-a", "256", shQuote(file.path(mir, ms$file[i]))), stdout = TRUE), " ")[[1]][1]
  if (!identical(h, ms$sha[i])) stop("mirror hash differs: ", ms$file[i])
}
rd <- function(f) read.delim(file.path(mir, f), stringsAsFactors = FALSE, check.names = FALSE,
                             na.strings = "NA")
lab <- rd("l1e_fc_labels.tsv")
pos <- rd("l1e_fc_position.tsv")
f2d <- rd("l1e_fc_fig2d.tsv")
stopifnot(!"split" %in% c(names(lab), names(pos), names(f2d)))

col_kind <- c(KARST = "#257de0", alfak = "#f47230", reference = "#6b6b6b")
views <- data.frame(arm = c("oracle", "both"), rate_set = c("lit1-3", "r1"))
panel_rate <- function(rs) factor(ifelse(rs == "lit1-3", "lit1-3 (view oracle)", "r1 (view both)"),
                                  levels = c("lit1-3 (view oracle)", "r1 (view both)"))
in_views <- function(d) paste(d$arm, d$rate_set) %in% paste(views$arm, views$rate_set)
save_fig <- function(p, name, data, w, h) {
  ggsave(file.path(out, paste0(name, ".pdf")), p, width = w, height = h)
  ggsave(file.path(out, paste0(name, ".png")), p, width = w, height = h, dpi = 200)
  write.table(data, file.path(out, paste0(name, "_data.tsv")), sep = "\t", quote = FALSE,
              row.names = FALSE, na = "NA")
}
th <- theme_bw(base_size = 9) +
  theme(panel.grid.minor = element_blank(), panel.grid.major.y = element_blank(),
        strip.background = element_rect(fill = "grey95"), legend.position = "bottom")

# Figure 1: D (log score, first member minus baseline) with its 95% interval, pairs P1 to P7; grey band =
# the margin +-0.10 * Gamma-hat of the same cell; label of the cell written at the right.
pairs <- c("P1", "P2", "P3", "P4", "P5", "P6", "P7")
d1 <- lab[lab$group == "iso" & lab$pair %in% pairs & in_views(lab) &
          lab$stratum %in% c("all", "horizon"), ]
d1$horizon <- factor(ifelse(d1$stratum == "all", "pooled", d1$level), levels = c("pooled", "11", "26", "70"))
d1$panel_rate <- panel_rate(d1$rate_set)
d1$pair <- factor(d1$pair, levels = rev(pairs))
d1$margin <- 0.10 * d1$gamma
d1 <- d1[order(d1$rate_set, d1$horizon, d1$pair),
         c("pair", "group", "arm", "rate_set", "stratum", "level", "horizon", "panel_rate", "label",
           "within_margin", "D", "D_low", "D_high", "gamma", "margin", "n_base", "n_units")]
p1 <- ggplot(d1, aes(y = pair)) +
  geom_rect(aes(xmin = -margin, xmax = margin, ymin = as.numeric(pair) - 0.35, ymax = as.numeric(pair) + 0.35),
            fill = "grey85") +
  geom_vline(xintercept = 0, linewidth = 0.3, colour = "grey40") +
  geom_errorbarh(aes(xmin = D_low, xmax = D_high), height = 0, linewidth = 0.6, colour = col_kind[["KARST"]]) +
  geom_point(aes(x = D), size = 1.6, colour = col_kind[["KARST"]]) +
  geom_text(aes(x = Inf, label = label), hjust = 1.05, size = 2.1, colour = "grey20") +
  facet_grid(panel_rate ~ horizon, scales = "free_x",
             labeller = labeller(horizon = function(x) ifelse(x == "pooled", "horizons pooled",
                                                               paste0("horizon ", x, " days")))) +
  scale_x_continuous(expand = expansion(mult = c(0.05, 0.45))) +
  labs(x = "D: log-score difference, first member minus baseline (nat), median over base landscapes, 95% interval",
       y = NULL,
       title = "Stage F, group iso: paired log-score difference D of P1 to P7",
       subtitle = paste("Grey band: +-0.10 x Gamma-hat of the cell. P1-P3, P6 against the default forecast;",
                        "P4, P5, P7 against F-B7b. Label of the cell at right (D1e_FORECAST 8.1).")) + th
save_fig(p1, "fig1_pairs_D_iso", d1, 10, 5.2)

# Figure 2: position between the references, pos = G_m / G_T (0 = neutral reference N, 1 = true-landscape
# reference T), on the common unit set C of the cell (D1e_FORECAST 7.3).
mem <- c("default", "F-B7b", "F-O-L1", "F-O-L1+B7b", "F-O-L1b", "F-O-L1b+B7b", "A-dev", "A-main", "N", "T", "NC")
kind <- function(m) ifelse(m %in% c("A-dev", "A-main"), "alfak", ifelse(m %in% c("N", "T", "NC"), "reference", "KARST"))
d2 <- pos[pos$group == "iso" & in_views(pos) & pos$stratum %in% c("all", "horizon") &
          pos$measure == "log_score" & pos$member %in% mem, ]
d2$horizon <- factor(ifelse(d2$stratum == "all", "pooled", d2$level), levels = c("pooled", "11", "26", "70"))
d2$panel_rate <- panel_rate(d2$rate_set)
d2$member <- factor(d2$member, levels = rev(mem))
d2$kind <- factor(kind(as.character(d2$member)), levels = names(col_kind))
d2 <- d2[order(d2$rate_set, d2$horizon, d2$member),
         c("group", "arm", "rate_set", "stratum", "level", "horizon", "panel_rate", "member", "kind",
           "n_units", "n_base", "G", "G_low", "G_high", "pos", "pos_low", "pos_high")]
p2 <- ggplot(d2[!is.na(d2$pos), ], aes(y = member, colour = kind)) +
  geom_vline(xintercept = 0, linewidth = 0.3, colour = "grey40") +
  geom_vline(xintercept = 1, linewidth = 0.3, colour = "grey40", linetype = "dashed") +
  geom_errorbarh(aes(xmin = pos_low, xmax = pos_high), height = 0, linewidth = 0.6) +
  geom_point(aes(x = pos), size = 1.6) +
  facet_grid(panel_rate ~ horizon,
             labeller = labeller(horizon = function(x) ifelse(x == "pooled", "horizons pooled",
                                                               paste0("horizon ", x, " days")))) +
  scale_colour_manual(values = col_kind, name = NULL) +
  coord_cartesian(xlim = c(-4, 1.3)) +
  labs(x = "pos = G_m / G_T: 0 = neutral reference N, 1 = true-landscape reference T (95% interval)", y = NULL,
       title = "Stage F, group iso: position of each forecast between the two references",
       subtitle = paste("Common unit set C of each cell (members evaluable together); log score.",
                        "Axis cut at -4: alfak intervals that reach further are clipped; full values in the _data.tsv")) + th
save_fig(p2, "fig2_position_iso", d2, 10, 5.6)

# Figure 3: Fig. 2d rank correlation rho per member (E1 2.5, D1e_FORECAST 7.4), per horizon.
mem3 <- c("default", "F-B7b", "F-O-L1", "F-O-L1+B7b", "F-O-L1b", "F-O-L1b+B7b", "F-O-L1c", "F-O-L1c+B7b",
          "A-dev", "A-main", "N", "T")
d3 <- f2d[f2d$group == "iso" & in_views(f2d) & !is.na(f2d$member) & f2d$member %in% mem3 &
          f2d$horizon %in% c("11", "26", "70"), ]
d3$panel_rate <- panel_rate(d3$rate_set)
d3$horizon <- factor(d3$horizon, levels = c("11", "26", "70"))
d3$member <- factor(d3$member, levels = rev(mem3))
d3$kind <- factor(kind(as.character(d3$member)), levels = names(col_kind))
d3 <- d3[order(d3$rate_set, d3$horizon, d3$member),
         c("member", "group", "arm", "rate_set", "horizon", "panel_rate", "kind", "n_units", "rho", "status")]
p3 <- ggplot(d3[d3$status == "ok", ], aes(y = member, x = rho, colour = kind)) +
  geom_vline(xintercept = 0, linewidth = 0.3, colour = "grey40") +
  geom_point(size = 1.8) +
  facet_grid(panel_rate ~ horizon, labeller = labeller(horizon = function(x) paste0("horizon ", x, " days"))) +
  scale_colour_manual(values = col_kind, name = NULL) +
  labs(x = "rho (Fig. 2d rank correlation, E1 2.5), evaluable units of the member", y = NULL,
       title = "Stage F, group iso: Fig. 2d rank correlation per forecast",
       subtitle = "Point estimates only (the table gives no interval per member); each member on its own units") + th
save_fig(p3, "fig3_fig2d_iso", d3, 9, 5.6)

# sha256 of every output of this script.
fs <- sort(list.files(out, pattern = "\\.(pdf|png|tsv)$"))
hs <- vapply(fs, function(f) strsplit(system2("shasum", c("-a", "256", shQuote(file.path(out, f))), stdout = TRUE),
                                      " ")[[1]][1], "")
writeLines(paste(hs, fs, sep = "  "), file.path(out, "sha256.txt"))
cat("done:", length(fs), "files\n")
