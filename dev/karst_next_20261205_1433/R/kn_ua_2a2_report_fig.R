# kn_ua_2a2_report_fig.R -- line UA, step 2A.15: figure 1 of report/REP_UA_stage2A2_Ver1.md. Author: main session of line UA, 2026-12-26.
# Reads score_main/ua_diff.tsv of stage 2A-2 only, checked against its manifest. Run from the study folder: Rscript R/kn_ua_2a2_report_fig.R
suppressPackageStartupMessages(library(ggplot2))
S <- "results_local/ua/ua_s2a2_20261226/score_main"
OUT <- "report/fig_UA_stage2A2"
MAN_SHA <- "a9f6d98f9234c94193410a27aab457f557692092949affa49906ce4972cf5cf4"
sha <- function(f) sub(" .*", "", system2("shasum", c("-a", "256", shQuote(f)), stdout = TRUE))
man <- read.delim(file.path(S, "ua_manifest.tsv"))
f <- file.path(S, "ua_diff.tsv")
stopifnot(dir.exists(OUT), sha(file.path(S, "ua_manifest.tsv")) == MAN_SHA, sha(f) == man$sha256[man$role == "output" & man$file == "ua_diff.tsv"])
d <- read.delim(f, check.names = FALSE)
stopifnot(!"split" %in% names(d))

SETS <- c(pilot_own_pool3 = "Own landscapes (12 bases)", pilot_cpl_old15 = "Coupled landscapes (6 bases)")
ROUTES <- c("K0m" = "Route 1: KARST's map only", "F1b-m" = "Route 2: all starting cells")
STEPS <- c("z abm5" = "Shrinkage\n(simulation)", "p det" = "Averaging\n(calculation)", "zp det" = "Shrinkage, then averaging\n(calculation)")
k <- expand.grid(set = names(SETS), ref = names(ROUTES), step = names(STEPS), stringsAsFactors = FALSE)
P <- do.call(rbind, lapply(seq_len(nrow(k)), function(i) {
  sp <- strsplit(k$step[i], " ")[[1]]
  r <- d[d$set == k$set[i] & d$engine == sp[2] & d$arm == paste0(k$ref[i], "-", sp[1]) & d$ref == k$ref[i], ]
  stopifnot(nrow(r) == 1L)
  data.frame(set = SETS[[k$set[i]]], route = ROUTES[[k$ref[i]]], step = STEPS[[k$step[i]]], D = r$D, lo = r$lo, hi = r$hi, line = 0.1 * r$gamma)
}))
P$set <- factor(P$set, SETS); P$route <- factor(P$route, ROUTES); P$step <- factor(P$step, rev(STEPS))
# the 10% line of route 2, the narrower of the two in both sets
B <- aggregate(line ~ set, P, min)
INK <- "#191919"; INK2 <- "#666666"
p <- ggplot(P, aes(x = D, y = step, colour = route, shape = route)) +
  geom_rect(data = B, aes(xmin = -line, xmax = line, ymin = -Inf, ymax = Inf), inherit.aes = FALSE, fill = "#ececec") +
  geom_vline(xintercept = 0, colour = INK2, linewidth = 0.4) +
  geom_linerange(aes(xmin = lo, xmax = hi), position = position_dodge(width = -0.5), linewidth = 0.8) +
  geom_point(position = position_dodge(width = -0.5), size = 2.6) +
  facet_wrap(~set, nrow = 1) + coord_cartesian(xlim = c(-0.1, 0.1)) +
  scale_colour_manual(values = c("#257de0", "#f47230"), name = NULL) + scale_shape_manual(values = c(16, 17), name = NULL) +
  labs(x = "Change of the log score, nat per cell (above 0 = better)", y = NULL,
       caption = "Medians over base landscapes, 95% intervals. Grey: within 10% of the possible gain of route 2 (the narrower line).") +
  theme_minimal(base_size = 11) +
  theme(panel.grid.minor = element_blank(), panel.grid.major.y = element_blank(), panel.grid.major.x = element_line(colour = "#e7e7e7", linewidth = 0.3),
        strip.text = element_text(face = "bold", colour = INK, hjust = 0), axis.text = element_text(colour = INK2), axis.title = element_text(colour = INK2),
        legend.position = "top", legend.justification = "left", legend.text = element_text(colour = INK), plot.caption = element_text(colour = INK2, hjust = 0, size = 8),
        plot.caption.position = "plot", plot.background = element_rect(fill = "white", colour = NA), panel.spacing = unit(1.2, "lines"))
ggsave(file.path(OUT, "fig1_steps.pdf"), p, width = 8.6, height = 3.6, useDingbats = FALSE)
ggsave(file.path(OUT, "fig1_steps.png"), p, width = 8.6, height = 3.6, dpi = 200)
cat("figure written\n")
