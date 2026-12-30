# 3D cost and 3E KARST's three methods for more than two time points, from
# the paper round's frozen summary tables (analysis/summary/):
#   summary_performance.tsv  fits, failures (share and 95% interval), time per
#                            input (all minobs) and peak memory, per data set,
#                            design and method
#   summary_accuracy.tsv     paired accuracy on the same inputs, with the
#                            share better than alfak / than anchored
# One figure each: time and memory per input (median and 10th-90th
# percentile) by data set and design; landscape r, forecasts and novel
# karyotypes for anchored, pairwise, state space and alfak.
#
# Comp report Ver3-Ver4: copied from Ver11's code/cost/10_cost_methods.R. Change: wording only (the
# paper's simulations = "alfak's ABM simulator", KARST's own benchmark =
# "Sparse ABM simulator", no "benchmark"); every number is unchanged
# (code/91_check_ver11_numbers.R compares the results with Ver11's).
# Ver4 renumbering: 3B = performance analysis (C1-C5 -> B1-B5), 3C = computational
# performance, 3D = KARST's methods, 3E = why KARST is behind (B0-B8 -> E0-E8).
source(file.path(Sys.getenv("COMP_ROOT", "."), "code", "lib", "common.R"))
suppressPackageStartupMessages(library(patchwork))
R <- file.path("results_rc", "part1_paper", "round_6ae2a24", "analysis", "summary")

## 3D ------------------------------------------------------------------------
perf <- read_rc_tsv(R, "summary_performance.tsv")
mlab <- c(karst = "KARST (anchored)", karst_pairwise = "KARST pairwise", karst_state_space = "KARST state space", alfak = "alfak")
mcol <- c("KARST (anchored)" = COL[["KARST"]], "KARST pairwise" = COL[["pairwise"]], "KARST state space" = COL[["state_space"]], alfak = COL[["alfak"]])
perf$m <- factor(mlab[perf$method], mlab)
perf$data <- factor(c(abm = "alfak's ABM simulator", misseg = "alfak's ABM simulator, varied missegregation", salehi = "Salehi")[perf$source],
                    c("alfak's ABM simulator", "alfak's ABM simulator, varied missegregation", "Salehi"))
perf <- perf[!is.na(perf$m), ]
save_table(perf, "cost_performance", "cost")
pt <- ggplot(perf, aes(group, time_median_s, colour = m)) +
  geom_errorbar(aes(ymin = time_q10_s, ymax = time_q90_s), position = position_dodge(width = 0.7), width = 0, linewidth = 0.6) +
  geom_point(position = position_dodge(width = 0.7), size = 2) +
  facet_wrap(~ data, labeller = label_wrap_gen(width = 26)) + scale_y_log10() +
  scale_colour_manual(values = mcol, name = NULL) +
  labs(x = NULL, y = "time per input, all minobs (s, log scale)", title = "a  fit time")
pm <- ggplot(perf, aes(group, memory_median_mb / 1024, colour = m)) +
  geom_errorbar(aes(ymin = memory_q10_mb / 1024, ymax = memory_q90_mb / 1024), position = position_dodge(width = 0.7), width = 0, linewidth = 0.6) +
  geom_point(position = position_dodge(width = 0.7), size = 2) +
  facet_wrap(~ data, labeller = label_wrap_gen(width = 26)) + scale_y_log10() +
  scale_colour_manual(values = mcol, name = NULL) +
  labs(x = NULL, y = "peak memory per task (GB, log scale)", title = "b  memory")
p <- (pt / pm) + plot_layout(guides = "collect") +
  plot_annotation(title = "3C: computational performance, time and memory of the fits of the paper's tests",
                  subtitle = "Median and 10th-90th percentile over inputs. KARST fits once per input and derives every minobs; alfak fits each minobs.") &
  theme(legend.position = "top", legend.justification = "left")
save_fig(p, "cost_time_memory", "cost", width = 9, height = 6.6)
tab <- data.frame(`Data` = perf$data, `Design` = perf$group, `Method` = perf$m, `Inputs` = perf$inputs,
                  `Failed fits` = sprintf("%s (%s–%s)", pct(perf$share_failed, 1), pct(perf$share_failed_lo, 1), pct(perf$share_failed_hi, 1)),
                  `Median time (s)` = round(perf$time_median_s), `Max time (s)` = round(perf$time_max_s),
                  `Median memory (GB)` = f2(perf$memory_median_mb / 1024), `Max memory (GB)` = f1(perf$memory_max_mb / 1024),
                  check.names = FALSE)
tab <- tab[order(tab$Data, tab$Design, tab$Method), ]
dir.create(file.path(comp_root, "tables", "cost"), recursive = TRUE, showWarnings = FALSE)
utils::write.table(tab, file.path(comp_root, "tables", "cost", "cost_performance.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
g <- function(src, grp, m, col) { x <- perf[perf$source == src & perf$group == grp & perf$method == m, col]; if (length(x) != 1) stop("cost fact"); x }

## 3E ------------------------------------------------------------------------
acc <- read_rc_tsv(R, "summary_accuracy.tsv")
acc <- acc[acc$group == "all time points" & acc$method %in% names(mlab), ]
acc$m <- factor(mlab[acc$method], mlab)
save_table(acc, "methods_accuracy", "methods")
keep_panels <- c("ABM: landscape Pearson r", "Missegregation: landscape Pearson r",
                 "ABM: forecast beats baseline, passage 10 (wasserstein)",
                 "Salehi: share of daughters where the forecast beats the parent (wasserstein)",
                 "Salehi: novel karyotypes, fitness predicts emergence")
d <- acc[acc$panel %in% keep_panels & !acc$x %in% "all time points (sweeps)", ]
d$panel <- factor(d$panel, keep_panels, c("alfak's ABM simulator:\nlandscape r", "alfak's ABM simulator,\nvaried missegregation:\nlandscape r", "alfak's ABM simulator:\nforecast beats baseline (p10, W)",
                                          "Salehi:\nforecast beats parent (W)", "Salehi:\nfitness predicts novel karyotypes"))
d$x <- sub("all time points ", "", d$x)
pe <- ggplot(d, aes(x, value, colour = m)) +
  geom_errorbar(aes(ymin = lo, ymax = hi), position = position_dodge(width = 0.7), width = 0, linewidth = 0.6) +
  geom_point(position = position_dodge(width = 0.7), size = 2) +
  facet_wrap(~ panel, scales = "free", nrow = 1) +
  scale_colour_manual(values = mcol, name = NULL) +
  labs(x = NULL, y = "value (median or share; 95% interval)",
       title = "3D: KARST's three ways of using more than two time points, against alfak",
       subtitle = "Every time point fitted, paired inputs. Anchored is the default. Bars: the summary table's intervals (quantiles for r, binomial or lineage bootstrap for shares).") +
  theme(legend.position = "top", legend.justification = "left", axis.text.x = element_text(angle = 25, hjust = 1, size = 6.5),
        strip.text = element_text(size = 7))
save_fig(pe, "methods_compared", "methods", width = 10, height = 4.4)
mt0 <- acc[acc$panel %in% keep_panels & !acc$x %in% "all time points (sweeps)", c("panel", "x", "method", "pairs", "value")]
mt <- stats::reshape(mt0, idvar = c("panel", "x"), timevar = "method", direction = "wide", drop = "pairs")
mt <- data.frame(Test = mt$panel, Design = mt$x, `KARST anchored` = f2(mt$value.karst), `KARST pairwise` = f2(mt$value.karst_pairwise),
                 `KARST state space` = f2(mt$value.karst_state_space), alfak = f2(mt$value.alfak), check.names = FALSE)
dir.create(file.path(comp_root, "tables", "methods"), recursive = TRUE, showWarnings = FALSE)
utils::write.table(mt, file.path(comp_root, "tables", "methods", "methods_compared.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)

ga <- function(panel, x, m, col = "value") { v <- acc[acc$panel == panel & acc$x == x & acc$method == m, col]; if (length(v) != 1) stop("acc fact ", panel, x, m); v }
set_facts("cost_methods",
  c_t_abm_2_ks = round(g("abm", "2 time points", "karst", "time_median_s")), c_t_abm_2_ak = round(g("abm", "2 time points", "alfak", "time_median_s")),
  c_t_abm_all_ks = round(g("abm", "all time points", "karst", "time_median_s")), c_t_abm_all_ak = round(g("abm", "all time points", "alfak", "time_median_s")),
  c_t_ratio_2 = f1(g("abm", "2 time points", "alfak", "time_median_s") / g("abm", "2 time points", "karst", "time_median_s")),
  c_t_ratio_all = f1(g("abm", "all time points", "alfak", "time_median_s") / g("abm", "all time points", "karst", "time_median_s")),
  c_mem_abm_2_ks = f1(g("abm", "2 time points", "karst", "memory_median_mb") / 1024), c_mem_abm_2_ak = f1(g("abm", "2 time points", "alfak", "memory_median_mb") / 1024),
  c_mem_abm_all_ks = f1(g("abm", "all time points", "karst", "memory_median_mb") / 1024), c_mem_abm_all_ak = f1(g("abm", "all time points", "alfak", "memory_median_mb") / 1024),
  c_fail_abm_2_ak = pct(g("abm", "2 time points", "alfak", "share_failed"), 1), c_fail_abm_all_ak = pct(g("abm", "all time points", "alfak", "share_failed"), 1),
  c_fail_sal_2_ks = pct(g("salehi", "2 time points", "karst", "share_failed"), 1), c_fail_sal_2_ak = pct(g("salehi", "2 time points", "alfak", "share_failed"), 1),
  c_t_ss_abm = round(g("abm", "all time points", "karst_state_space", "time_median_s")),
  m_r_w8_anch = f2(ga("ABM: landscape Pearson r", "all time points window 8", "karst")),
  m_r_w8_pw = f2(ga("ABM: landscape Pearson r", "all time points window 8", "karst_pairwise")),
  m_r_w8_ss = f2(ga("ABM: landscape Pearson r", "all time points window 8", "karst_state_space")),
  m_r_w8_ak = f2(ga("ABM: landscape Pearson r", "all time points window 8", "alfak")),
  m_r_w8_ss_vs_anch = pct(ga("ABM: landscape Pearson r", "all time points window 8", "karst_state_space", "better_than_anchored")),
  m_r_w8_pw_vs_anch = pct(ga("ABM: landscape Pearson r", "all time points window 8", "karst_pairwise", "better_than_anchored")))
finish_script()
