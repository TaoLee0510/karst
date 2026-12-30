# 3B, B2: is the Fig. 2d gap sampling noise?
#
# Salehi: the paper benchmark's noise analysis (each parent and daughter split
# into random halves; the distance between halves is the noise): Spearman of
# each method raw and with the noise held fixed (partial), and the ranking by
# noise alone. Simulations with a known landscape (fig2d_truth): the paper's
# ABM, step 1 with the observation subsampled to 1000-100 cells, step 2 with
# fits and observations at Salehi-like cell numbers; the true landscape,
# KARST and alfak forecast with the same engine.
# Writes figures/rate/b2_noise, results/rate/b2_noise_*.tsv,
# tables/rate/b2_noise.tsv, facts r_b2_*.
#
# Comp report Ver3: copied from Ver11's code/rate/30_b2_noise.R. Change: wording only (the
# paper's simulations = "alfak's ABM simulator", KARST's own benchmark =
# "Sparse ABM simulator", no "benchmark"); every number is unchanged
# (code/91_check_ver11_numbers.R compares the results with Ver11's).
source(file.path(Sys.getenv("COMP_ROOT", "."), "code", "lib", "common.R"))
source(file.path(comp_root, "code", "rate", "00_helpers.R"))
suppressPackageStartupMessages(library(patchwork))

sal <- read_rc_tsv(ROUND, "analysis", "fig2d_noise", "fig2d_noise.tsv")
s1 <- read_rc_tsv(PART4, "fig2d_truth", "analysis", "step1", "fig2d.tsv")
s2 <- read_rc_tsv(PART4, "fig2d_truth", "analysis", "step2", "fig2d.tsv")
d2 <- read_rc_tsv(PART4, "fig2d_truth", "analysis", "step2", "differences.tsv")
acc2 <- read_rc_tsv(PART4, "fig2d_truth", "analysis", "step2", "accuracy.tsv")
sal_cells <- read_rc_tsv(PART4, "fig2d_truth", "salehi_cells.tsv")

ARM_COL <- c(KARST = unname(COL["KARST"]), alfak = unname(COL["alfak"]), `true landscape` = unname(COL["truth"]),
             `noise alone` = "#a3a199")
arm_name <- function(a) c(karst = "KARST", alfak = "alfak", truth = "true landscape", noise = "noise alone")[a]

# ---- Salehi
sal_sel <- sal[(sal$group == "2 time points" & sal$subset == "every trajectory") |
                 (sal$group == "all time points" & sal$subset == "3-10 passages"), ]
sal_sel <- sal_sel[sal_sel$arm %in% c("karst", "alfak", "noise"), ]
sal_sel$arm_name <- factor(arm_name(sal_sel$arm), levels = names(ARM_COL))
sal_sel$measure <- factor(sal_sel$measure, levels = c("raw", "noise held fixed"))
save_table(sal_sel, "b2_noise_salehi", "rate")
noise_line <- sal_sel[sal_sel$arm == "noise", c("group", "rho")]
pa <- ggplot(sal_sel[sal_sel$arm != "noise", ], aes(measure, rho, colour = arm_name)) +
  geom_hline(data = noise_line, aes(yintercept = rho), colour = ARM_COL[["noise alone"]], linetype = 2, linewidth = 0.6) +
  geom_errorbar(aes(ymin = lo, ymax = hi), width = 0, position = position_dodge(0.4), linewidth = 0.5) +
  geom_point(size = 2.3, position = position_dodge(0.4)) +
  facet_wrap(~group, nrow = 1) +
  scale_colour_manual(values = ARM_COL, name = NULL, breaks = c("KARST", "alfak")) +
  coord_cartesian(ylim = c(-0.1, 1)) +
  labs(x = NULL, y = "Spearman ρ", title = "a  Salehi: every forecast both methods made",
       subtitle = "Dashed: the observed change ranked by sampling noise alone") +
  theme(legend.position = "top", legend.justification = "left")

# ---- Simulations, step 1: observation cells
st1 <- s1[s1$set == "15 days | no selection" & s1$group == "all wavelengths" & s1$measure == "raw", ]
st1$cells <- as.integer(sub(" cells", "", st1$observed))
st1$arm_name <- factor(arm_name(st1$arm), levels = names(ARM_COL))
save_table(st1, "b2_noise_step1", "rate")
pb <- ggplot(st1, aes(cells, rho, colour = arm_name)) +
  geom_ribbon(aes(ymin = lo, ymax = hi, fill = arm_name), colour = NA, alpha = 0.12) +
  geom_line(aes(linetype = arm_name == "noise alone"), linewidth = 0.7) + geom_point(size = 1.8) +
  scale_x_continuous(trans = "log10", breaks = c(100, 200, 400, 1000)) +
  scale_colour_manual(values = ARM_COL, name = NULL) + scale_fill_manual(values = ARM_COL, guide = "none") +
  scale_linetype_manual(values = c(`FALSE` = 1, `TRUE` = 2), guide = "none") +
  coord_cartesian(ylim = c(0, 1)) +
  labs(x = "cells observed per passage (fits on 1000 cells)", y = "Spearman ρ",
       title = "b  Simulations: noise added to the observation only",
       subtitle = "alfak's ABM simulator, 400 simulations, no selection, daughter at about 15 days") +
  theme(legend.position = "top", legend.justification = "left")

# ---- Simulations, step 2: fits and observations at Salehi-like cell numbers
st2 <- s2[s2$set == "15 days | no selection" & s2$observed == "Salehi-sized samples" & s2$measure %in% c("raw", "noise held fixed"), ]
st2$arm_name <- factor(arm_name(st2$arm), levels = names(ARM_COL))
st2$measure <- factor(st2$measure, levels = c("raw", "noise held fixed"))
st2$wave <- ifelse(st2$group == "all wavelengths", "all", sub("wavelength ", "λ ", st2$group))
save_table(st2, "b2_noise_step2", "rate")
all2 <- st2[st2$wave == "all", ]
per_wave <- st2[st2$wave != "all", ]
pc <- ggplot(all2, aes(measure, rho, colour = arm_name)) +
  geom_point(data = per_wave, aes(group = arm_name), position = position_dodge(0.6), size = 1, alpha = 0.45, shape = 16) +
  geom_errorbar(aes(ymin = lo, ymax = hi), width = 0, position = position_dodge(0.6), linewidth = 0.5) +
  geom_point(size = 2.4, position = position_dodge(0.6)) +
  scale_colour_manual(values = ARM_COL, name = NULL) +
  coord_cartesian(ylim = c(0, 1)) +
  labs(x = NULL, y = "Spearman ρ", title = "c  Simulations at Salehi cell numbers",
       subtitle = "Large: all wavelengths, 95% interval; small: each \u03bb (0.2, 0.4, 0.8, 1.6)") +
  theme(legend.position = "top", legend.justification = "left")

fig <- pa / (pb | pc) + plot_layout(heights = c(1, 1.15))
save_fig(fig, "b2_noise", "rate", width = 9.5, height = 7.8)

# ---- Page table: the same statistic in the three settings
get <- function(d, arm, ms) d$rho[d$arm == arm & d$measure == ms]
sal2 <- sal_sel[sal_sel$group == "2 time points", ]
s1_100 <- st1[st1$cells == 100, ]; s1_1000 <- st1[st1$cells == 1000, ]
page <- data.frame(
  Setting = c("Salehi, 2 time points (every forecast)", "Salehi, all time points (3–10 passages)",
              "Simulations, fits on 1000 cells, observed with 1000", "Simulations, fits on 1000 cells, observed with 100",
              "Simulations at Salehi cell numbers"),
  `Noise alone` = f2(c(get(sal2, "noise", "raw"), get(sal_sel[sal_sel$group == "all time points", ], "noise", "raw"),
                       get(s1_1000, "noise", "raw"), get(s1_100, "noise", "raw"), get(all2, "noise", "raw"))),
  `True landscape` = c("–", "–", f2(get(s1_1000, "truth", "raw")), f2(get(s1_100, "truth", "raw")), f2(get(all2, "truth", "raw"))),
  KARST = f2(c(get(sal2, "karst", "raw"), get(sal_sel[sal_sel$group == "all time points", ], "karst", "raw"),
               get(s1_1000, "karst", "raw"), get(s1_100, "karst", "raw"), get(all2, "karst", "raw"))),
  alfak = f2(c(get(sal2, "alfak", "raw"), get(sal_sel[sal_sel$group == "all time points", ], "alfak", "raw"),
               get(s1_1000, "alfak", "raw"), get(s1_100, "alfak", "raw"), get(all2, "alfak", "raw"))),
  check.names = FALSE)
save_page_table(page, "b2_noise")

dd <- d2[d2$set == "15 days | no selection" & d2$group == "all wavelengths" & d2$observed == "Salehi-sized samples", ]
dk <- function(cmp, ms) dd[dd$comparison == cmp & dd$measure == ms, ]
kr <- dk("KARST - alfak", "raw"); kf <- dk("KARST - alfak", "noise held fixed")
tk <- dk("true landscape - KARST", "raw")
fol <- all2  # step follows noise
sf <- s2[s2$set == "15 days | no selection" & s2$group == "all wavelengths" & s2$observed == "Salehi-sized samples" &
           s2$measure == "step follows noise", ]
ac <- acc2[acc2$group == "all wavelengths" & acc2$score == "r", ]
noise_rng <- range(sal$rho[sal$arm == "noise"])
set_facts_fresh("rate_b2",
  r_b2_sal_cells_median = stats::median(sal_cells$cells),
  r_b2_sal_noise_lo = f2(noise_rng[1]), r_b2_sal_noise_hi = f2(noise_rng[2]),
  r_b2_sal_2_ks_raw = f2(get(sal2, "karst", "raw")), r_b2_sal_2_ak_raw = f2(get(sal2, "alfak", "raw")),
  r_b2_sal_2_ks_fix = f2(get(sal2, "karst", "noise held fixed")), r_b2_sal_2_ak_fix = f2(get(sal2, "alfak", "noise held fixed")),
  r_b2_s1_1000_truth = f2(get(s1_1000, "truth", "raw")), r_b2_s1_1000_ks = f2(get(s1_1000, "karst", "raw")),
  r_b2_s1_1000_ak = f2(get(s1_1000, "alfak", "raw")), r_b2_s1_1000_noise = f2(get(s1_1000, "noise", "raw")),
  r_b2_s1_100_truth = f2(get(s1_100, "truth", "raw")), r_b2_s1_100_ks = f2(get(s1_100, "karst", "raw")),
  r_b2_s1_100_ak = f2(get(s1_100, "alfak", "raw")), r_b2_s1_100_noise = f2(get(s1_100, "noise", "raw")),
  r_b2_s2_truth = f2(get(all2, "truth", "raw")), r_b2_s2_ks = f2(get(all2, "karst", "raw")),
  r_b2_s2_ak = f2(get(all2, "alfak", "raw")), r_b2_s2_noise = f2(get(all2, "noise", "raw")),
  r_b2_s2_ks_fix = f2(get(all2, "karst", "noise held fixed")), r_b2_s2_ak_fix = f2(get(all2, "alfak", "noise held fixed")),
  r_b2_s2_diff_raw = sgn(kr$difference), r_b2_s2_diff_raw_ci = ci_txt(kr$lo, kr$hi),
  r_b2_s2_diff_fix = sgn(kf$difference), r_b2_s2_diff_fix_ci = ci_txt(kf$lo, kf$hi),
  r_b2_s2_rows = all2$rows[1], r_b2_s2_sims = all2$simulations[1],
  r_b2_s2_follow_truth = f2(sf$rho[sf$arm == "truth"]), r_b2_s2_follow_ks = f2(sf$rho[sf$arm == "karst"]),
  r_b2_s2_follow_ak = f2(sf$rho[sf$arm == "alfak"]),
  r_b2_s2_r_ks = f2(ac$karst_median), r_b2_s2_r_ak = f2(ac$alfak_median), r_b2_s2_r_higher = pct(ac$karst_higher))
finish_script()
