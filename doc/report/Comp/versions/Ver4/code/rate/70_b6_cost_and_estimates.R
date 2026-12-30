# 3B, B6: what a higher rate costs where the truth is known, and whether the
# data can set the rate.
#
# a) The own benchmark (truth 5e-5): KARST default and alfak minobs 10 refitted
#    at 5e-5 x {1..64} on the 500 held-out landscapes, core designs; error
#    ratio per landscape and pooled, bias of the fitness values, direction
#    accuracy, share of landscapes where KARST is better.
# b) One table of every attempt to estimate the rate from the data, with the
#    verdict of its pre-registered rule; the verdict sentences are checked
#    against the frozen reports.
# Writes figures/rate/b6_own_grid, results/rate/b6_*.tsv, tables/rate/b6_*.tsv,
# facts r_b6_*.
#
# Comp report Ver3-Ver4: copied from Ver11's code/rate/70_b6_cost_and_estimates.R. Change: wording only (the
# paper's simulations = "alfak's ABM simulator", KARST's own benchmark =
# "Sparse ABM simulator", no "benchmark"); every number is unchanged
# (code/91_check_ver11_numbers.R compares the results with Ver11's).
# Ver4 renumbering: 3B = performance analysis (C1-C5 -> B1-B5), 3C = computational
# performance, 3D = KARST's methods, 3E = why KARST is behind (B0-B8 -> E0-E8).
source(file.path(Sys.getenv("COMP_ROOT", "."), "code", "lib", "common.R"))
source(file.path(comp_root, "code", "rate", "00_helpers.R"))
suppressPackageStartupMessages({ library(patchwork); library(data.table) })

OG <- file.path("results_rc", "part2_own", "rate_grid")
ratio <- read_rc_tsv(OG, "summary", "core_ratio.tsv")
direc <- read_rc_tsv(OG, "summary", "core_direction.tsv")
spear <- read_rc_tsv(OG, "summary", "core_spearman.tsv")
diag <- read_rc_tsv(OG, "summary", "core_scale_diag.tsv")
pb <- read_rc_tsv(OG, "summary", "paired_bootstrap.tsv")
comp <- read_rc_tsv(OG, "summary", "completeness.tsv")
m <- fread(rc_path(OG, "metrics_heldout_grid.csv"),
           select = c("landscape_id", "wavelength_class", "role", "multiple", "method", "status", "stratum", "rmse", "rmse_zero"))
m <- m[role == "core" & method %in% c("karst_sparse_joint_balance", "alfak_minobs10")]
land <- m[, .(rmse = mean(rmse), rmse_zero = mean(rmse_zero)), by = .(method, multiple, stratum, landscape_id, wavelength_class)]
land[, ratio := rmse / rmse_zero]
land <- land[stratum %in% c("d0", "d1", "d2")]
pooled <- land[, .(value = mean(rmse) / mean(rmse_zero), landscapes = .N), by = .(method, multiple, stratum)]
chk <- merge(pooled, ratio[ratio$wavelength_class == "all", ], by = c("method", "multiple", "stratum"), suffixes = c("", "_frozen"))
if (max(abs(chk$value - chk$value_frozen)) > 1e-9) stop("Per-landscape ratios do not reproduce core_ratio.tsv")
meth_name <- c(karst_sparse_joint_balance = "KARST", alfak_minobs10 = "alfak")
land[, meth := factor(meth_name[method], levels = c("KARST", "alfak"))]
pooled[, meth := factor(meth_name[method], levels = c("KARST", "alfak"))]
save_table(as.data.frame(land), "b6_own_landscapes", "rate")
dist_lab <- c(d0 = "observed karyotypes (distance 0)", d1 = "one step away (distance 1)", d2 = "two steps away (distance 2)")
land[, dist := factor(dist_lab[stratum], levels = dist_lab)]; pooled[, dist := factor(dist_lab[stratum], levels = dist_lab)]

pa <- ggplot(land, aes(factor(multiple), ratio, colour = meth)) +
  geom_hline(yintercept = 1, colour = INK2, linetype = 2, linewidth = 0.4) +
  geom_boxplot(aes(group = interaction(multiple, meth)), outlier.shape = NA, width = 0.6, fill = NA, position = position_dodge(0.75), linewidth = 0.4) +
  geom_point(data = pooled, aes(factor(multiple), value, group = meth), position = position_dodge(0.75), shape = 23, size = 2.2, fill = "white", stroke = 0.9) +
  facet_wrap(~dist, nrow = 1) +
  scale_y_continuous(trans = "log10", breaks = c(0.25, 0.5, 1, 2, 4, 8, 16), labels = c("0.25", "0.5", "1", "2", "4", "8", "16")) +
  coord_cartesian(ylim = c(0.2, 20)) +
  scale_x_discrete(labels = function(x) mult_label(as.numeric(x))) +
  scale_colour_manual(values = METHOD_COLS, name = NULL) +
  labs(x = "rate used for fitting (multiple of 5e-5; the truth is ×1)", y = "error / error of \"no differences\"",
       title = "a  Error ratio: boxes over the 500 landscapes, diamonds pooled (lower is better; dashed: no better than the null)") +
  theme(legend.position = "top", legend.justification = "left", axis.text.x = element_text(size = 6.5))

dg <- diag[diag$method %in% names(meth_name), ]
dg$meth <- factor(meth_name[dg$method], levels = c("KARST", "alfak")); dg$dist <- factor(dist_lab[dg$stratum], levels = dist_lab)
truth_level <- unique(dg[, c("stratum", "truth_sd")])
pb1 <- ggplot(dg, aes(multiple, bias, colour = meth)) +
  geom_hline(yintercept = 0, colour = AXIS) +
  geom_line(linewidth = 0.7) + geom_point(size = 1.6) +
  facet_wrap(~dist, nrow = 1) +
  scale_x_continuous(trans = "log2", breaks = MULT, labels = mult_label(MULT)) +
  scale_colour_manual(values = METHOD_COLS, guide = "none") +
  labs(x = NULL, y = "bias (prediction − truth)", title = "b  Level of the fitness values: mean bias against the reference karyotypes") +
  theme(axis.text.x = element_text(size = 6.5))
dr <- direc[direc$wavelength_class == "all" & direc$method %in% names(meth_name), ]
dr$meth <- factor(meth_name[dr$method], levels = c("KARST", "alfak")); dr$dist <- factor(dist_lab[dr$stratum], levels = dist_lab)
pc <- ggplot(dr, aes(multiple, value, colour = meth)) +
  geom_hline(yintercept = 0.5, colour = INK2, linetype = 2, linewidth = 0.4) +
  geom_line(linewidth = 0.7) + geom_point(size = 1.6) +
  facet_wrap(~dist, nrow = 1) +
  scale_x_continuous(trans = "log2", breaks = MULT, labels = mult_label(MULT)) +
  scale_colour_manual(values = METHOD_COLS, guide = "none") +
  coord_cartesian(ylim = c(0.35, 0.9)) +
  labs(x = "rate used for fitting (multiple of 5e-5)", y = "share of one-copy changes\nwith the right sign",
       title = "c  Direction accuracy (higher is better; dashed: guessing)") +
  theme(axis.text.x = element_text(size = 6.5))
fig <- pa / pb1 / pc + plot_layout(heights = c(1.3, 1, 1))
save_fig(fig, "b6_own_grid", "rate", width = 9.5, height = 9.5)

# Page table: pooled values and share of landscapes, distance 1
pk <- function(tab, meth, mult, d) tab$value[tab$method == meth & tab$multiple == mult & tab$stratum == d & tab$wavelength_class == "all"]
share <- function(metric, mult, d) pb$share_better[pb$comparison == "KARST - ALFA-K m10 (core)" & pb$metric == metric & pb$multiple == mult & pb$stratum == d]
dbias <- function(meth, mult, d) dg$bias[dg$method == meth & dg$multiple == mult & dg$stratum == d]
fails_k <- comp[grepl("^KARST", comp$method) | grepl("karst", comp$method), ]
tab <- do.call(rbind, lapply(MULT, function(k) data.frame(
  Rate = mult_label(k),
  `Error ratio d0 / d1 / d2, KARST` = paste(f2(pk(ratio, "karst_sparse_joint_balance", k, "d0")), f2(pk(ratio, "karst_sparse_joint_balance", k, "d1")),
                                            f2(pk(ratio, "karst_sparse_joint_balance", k, "d2")), sep = " / "),
  `Error ratio d0 / d1 / d2, alfak` = paste(f2(pk(ratio, "alfak_minobs10", k, "d0")), f2(pk(ratio, "alfak_minobs10", k, "d1")),
                                            f2(pk(ratio, "alfak_minobs10", k, "d2")), sep = " / "),
  `KARST bias d1` = num(dbias("karst_sparse_joint_balance", k, "d1")),
  `Direction d1, KARST / alfak` = paste(f3(pk(direc, "karst_sparse_joint_balance", k, "d1")), f3(pk(direc, "alfak_minobs10", k, "d1")), sep = " / "),
  `Landscapes where KARST's error is lower, d1` = pct(share("error ratio", k, "d1")),
  `Landscapes where KARST's direction is better, d1` = pct(share("direction", k, "d1")),
  check.names = FALSE)))
save_page_table(tab, "b6_own_grid")

# ---------------------------------------------------------------- b) estimation attempts
RCR <- file.path("results_rc", "reports", "rate_choice")
attempts <- data.frame(
  Attempt = c("Beta studies E1–E3: marginal likelihood, data term, held-out prediction",
              "Beta study E4: forecast of the later passages of the same line",
              "N1–N3: noise and drift measured from two time points",
              "v2: envelope of the null over 5e-5 to 1e-2",
              "v3: thresholds on new simulations",
              "v4: negative-binomial noise term, rate from the data",
              "v5: bound from the growth of the neighbour cloud",
              "v6: calibration of the neighbour-cloud level",
              "v7: v6 on new simulations aligned to the data",
              "Dispersion gate: rate picked from the dispersion",
              "Marginal pseudo-likelihood per chromosome",
              "Fixed mixture over rates (forecast-rate study, Q4)"),
  Data = c("simulations e1–e4, Salehi", "Salehi (leave one trajectory out)", "simulations e1–e4 and the c2 grid; Salehi; NUMBAT cohorts",
           "simulations", "simulations", "simulations, Salehi", "simulations", "simulations", "simulations", "simulations (v7, Sparse ABM simulator, alfak's ABM simulator with varied missegregation)",
           "alfak's ABM simulator, Sparse ABM simulator", "alfak's ABM simulator (varied missegregation and main set)"),
  Verdict = c("failed on the development set", "passed its rule, but the gain is the forecast rate, not the fitted rate (E5)",
              "failed (N2 and N3)", "failed", "failed (criteria 3 and 4)", "failed (all three treatments)", "failed at step 2",
              "failed at step 3", "failed at step 2", "step 0 passed, step 1 failed", "stopped at step 0", "failed (costs 3–37% W1 at ×1)"),
  Report = c("realdata_beta/report.md", "realdata_beta/decomp/report.md", "noise/report.md", "noise/report_v2.md", "noise/report_v3.md",
             "noise/report_v4.md", "noise/report_v5.md", "noise/report_v6.md", "noise/report_v7.md", "dispersion_gate/README.md",
             "marginal_pl/report.md", "forecast_rate/report.md"),
  check = c("E1–E3 failed", "B: mainly", "neither N2 nor N3 passed", "P4 did not pass", "not passed", "none of the three treatments passed",
            "step 2 failed", "step 3 failed", "step 2 did not pass", "step 1, which failed", "stopped at step 0", "mixture failed"),
  stringsAsFactors = FALSE)
for (i in seq_len(nrow(attempts))) {
  txt <- paste(readLines(rc_path(RCR, attempts$Report[i]), warn = FALSE), collapse = "\n")
  if (!grepl(attempts$check[i], txt, fixed = TRUE)) stop("Verdict not found in ", attempts$Report[i], ": ", attempts$check[i])
}
save_page_table(attempts[, c("Attempt", "Data", "Verdict", "Report")], "b6_estimates")

set_facts_fresh("rate_b6",
  r_b6_ks_d1_x1 = f2(pk(ratio, "karst_sparse_joint_balance", 1, "d1")), r_b6_ks_d1_x2 = f2(pk(ratio, "karst_sparse_joint_balance", 2, "d1")),
  r_b6_ks_d1_x4 = f2(pk(ratio, "karst_sparse_joint_balance", 4, "d1")), r_b6_ks_d1_x64 = f2(pk(ratio, "karst_sparse_joint_balance", 64, "d1")),
  r_b6_ks_d0_x1 = f2(pk(ratio, "karst_sparse_joint_balance", 1, "d0")), r_b6_ks_d0_x4 = f2(pk(ratio, "karst_sparse_joint_balance", 4, "d0")),
  r_b6_ak_d1_x1 = f2(pk(ratio, "alfak_minobs10", 1, "d1")), r_b6_ak_d1_x64 = f2(pk(ratio, "alfak_minobs10", 64, "d1")),
  r_b6_bias_d1_x1 = num(dbias("karst_sparse_joint_balance", 1, "d1"), 3), r_b6_bias_d1_x8 = num(dbias("karst_sparse_joint_balance", 8, "d1"), 3),
  r_b6_bias_d1_x32 = num(dbias("karst_sparse_joint_balance", 32, "d1"), 3),
  r_b6_dir_d1_x1 = f3(pk(direc, "karst_sparse_joint_balance", 1, "d1")), r_b6_dir_d1_x16 = f3(pk(direc, "karst_sparse_joint_balance", 16, "d1")),
  r_b6_dir_d1_x64 = f3(pk(direc, "karst_sparse_joint_balance", 64, "d1")),
  r_b6_dir_ak_d1_x1 = f3(pk(direc, "alfak_minobs10", 1, "d1")), r_b6_dir_ak_d1_x64 = f3(pk(direc, "alfak_minobs10", 64, "d1")),
  r_b6_share_d1_x1 = pct(share("error ratio", 1, "d1")), r_b6_share_d1_x4 = pct(share("error ratio", 4, "d1")),
  r_b6_share_d1_x8 = pct(share("error ratio", 8, "d1")), r_b6_share_d1_x64 = pct(share("error ratio", 64, "d1")),
  r_b6_dshare_min = pct(min(pb$share_better[pb$comparison == "KARST - ALFA-K m10 (core)" & pb$metric == "direction"])),
  r_b6_landscapes = length(unique(land$landscape_id)),
  r_b6_attempts = nrow(attempts))
finish_script()
