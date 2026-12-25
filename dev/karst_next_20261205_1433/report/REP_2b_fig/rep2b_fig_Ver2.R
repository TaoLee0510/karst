# REP-2b figure, Ver2 (axis label only; Ver1 kept as rep2b_fig.R): O-L1b and O-L1 (stage 2) against the default, by group and rate set (item-1 pairs).
# Input: 02_ceiling.rds (made by rep2b_extract.R from gb1_ceiling.tsv and d4_tables/main_1/ceiling.tsv).
suppressMessages(library(ggplot2))
OUT <- "/Users/4482173/Documents/GitHub/karst/dev/karst_next_20261205_1433/report/REP_2b_fig"
z <- readRDS(file.path(OUT, "02_ceiling.rds"))
ms <- c(r_large_all = "R-large gain, all", r_large_obs = "R-large gain, both ends obs.", r_large_unobs = "R-large gain, one end unobs.",
        rmse_d0 = "RMSE g, distance 0", rmse_d1 = "RMSE g, distance 1", rmse_d2 = "RMSE g, distance 2")
d <- rbind(cbind(z$b, oracle = "O-L1b"), cbind(z$o, oracle = "O-L1 (stage 2)"))
d <- d[d$comparison == "item1" & d$measure %in% names(ms), ]
d <- d[is.finite(d$median), ]  # ctx r1 both-ends-observed: 4 base landscapes, no median
d$measure <- factor(ms[d$measure], levels = ms)
d$rate_set <- factor(d$rate_set, levels = c("lit1-3", "lit1", "lit2", "lit3", "r1"))
d$oracle <- factor(d$oracle, levels = c("O-L1b", "O-L1 (stage 2)"))
LO <- -1.2; HI <- 1
d$clip <- d$median < LO | d$median > HI | d$ci_low < LO | d$ci_high > HI
d$med_c <- pmin(pmax(d$median, LO), HI); d$lo_c <- pmax(d$ci_low, LO); d$hi_c <- pmin(d$ci_high, HI)
d$shape <- ifelse(d$median < LO, "median below -1.2", ifelse(d$clip, "interval clipped", "within range"))
pd <- position_dodge(width = 0.55)
p <- ggplot(d, aes(rate_set, med_c, colour = oracle)) +
  annotate("rect", xmin = 0.5, xmax = 1.5, ymin = -Inf, ymax = Inf, fill = "grey92") +
  geom_hline(yintercept = 0, colour = "grey55", linewidth = 0.3) +
  geom_errorbar(aes(ymin = lo_c, ymax = hi_c), width = 0, linewidth = 0.6, position = pd, na.rm = TRUE) +
  geom_point(aes(shape = shape), size = 2.2, position = pd, na.rm = TRUE) +
  facet_grid(measure ~ group, labeller = labeller(measure = label_wrap_gen(16))) +
  scale_colour_manual(values = c("O-L1b" = "#257de0", "O-L1 (stage 2)" = "#f47230"), name = NULL) +
  scale_shape_manual(values = c("within range" = 16, "interval clipped" = 17, "median below -1.2" = 6), name = NULL) +
  scale_y_continuous(limits = c(LO, HI), breaks = c(-1, -0.5, 0, 0.5, 1)) +
  labs(x = "rate set (lit1-3 pooled, shaded; single levels have 7-8 base landscapes, 5-8 for both ends observed; all 'few')", y = "median over base landscapes, 95% interval",
       title = "O-L1b and O-L1 against the default fit (oracle arm; r1 arm 'both')",
       caption = "R-large gain: difference a - b. RMSE g = 1 - RMSE(a)/RMSE(b). Values outside [-1.2, 1] are drawn at the edge (triangle).\nSources: results_hpc/d4b_tables/gb1/gb1_ceiling.tsv; results_hpc/d4_tables/main_1/ceiling.tsv (comparison item1).") +
  theme_bw(base_size = 9) +
  theme(legend.position = "top", panel.grid.minor = element_blank(), panel.grid.major.x = element_blank(),
        strip.background = element_rect(fill = "grey97"), plot.caption = element_text(hjust = 0, colour = "grey30"))
ggsave(file.path(OUT, "fig1_OL1b_vs_OL1_Ver2.pdf"), p, width = 7.5, height = 9)
ggsave(file.path(OUT, "fig1_OL1b_vs_OL1_Ver2.png"), p, width = 7.5, height = 9, dpi = 150)
