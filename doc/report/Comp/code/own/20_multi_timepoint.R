# 3C, C4: two against several time points on KARST's own benchmark, from
# Ver11's run N1 (results/n1/, made by code/hpc/n1/n1_summary.R).
#   N1   488 held-out landscapes x 2 core designs (sparse_200_200_360d,
#        typical_500_700_360d): 2 time points (the round's datasets and fits),
#        3 (days 0, 180, 360) and 7 (every 60 days). The first and last
#        columns are the round's; the added time points also add cells.
#   N1b  100 landscapes: the same total cells spread over 2, 3 or 7 time
#        points (every column drawn anew), separating "more time points"
#        from "more cells".
# KARST 1.1.4 rc default (anchored for more than two time points); alfak
# dev2 at minobs 5, 10, 20 with every time point. Error ratio and direction
# as in C1-C2; distances 0-2 weighted equally per landscape ("d0-2").
# Boxes: landscapes; points and whiskers: pooled values with 95% landscape
# bootstrap intervals.
#
# Comp report Ver3-Ver4: copied from Ver11's code/own/20_multi_timepoint.R. Change: wording only (the
# paper's simulations = "alfak's ABM simulator", KARST's own benchmark =
# "Sparse ABM simulator", no "benchmark"); every number is unchanged
# (code/91_check_ver11_numbers.R compares the results with Ver11's).
# Ver4 renumbering: 3B = performance analysis (C1-C5 -> B1-B5), 3C = computational
# performance, 3D = KARST's methods, 3E = why KARST is behind (B0-B8 -> E0-E8).
source(file.path(Sys.getenv("COMP_ROOT", "."), "code", "lib", "common.R"))
suppressPackageStartupMessages(library(patchwork))

sm <- utils::read.delim(v11_path("results", "n1", "summary", "summary.tsv"), stringsAsFactors = FALSE)
pdiff <- utils::read.delim(v11_path("results", "n1", "summary", "paired_differences.tsv"), stringsAsFactors = FALSE)
land <- utils::read.delim(v11_path("results", "n1", "summary", "landscape_level.tsv"), stringsAsFactors = FALSE)
ft <- utils::read.delim(v11_path("results", "n1", "summary", "fits_failures_times.tsv"), stringsAsFactors = FALSE)
chk <- utils::read.delim(v11_path("results", "n1", "scores", "check_rescore_2tp.tsv"), stringsAsFactors = FALSE)
excl <- readLines(v11_path("results", "n1", "setup", "excluded_landscapes.txt"))

mlab <- c(karst_sparse_joint_balance = "KARST", alfak_minobs5 = "alfak, minobs 5", alfak_minobs10 = "alfak, minobs 10",
          alfak_minobs20 = "alfak, minobs 20")
mcol <- c("KARST" = COL[["KARST"]], "alfak, minobs 5" = "#9cc3f0", "alfak, minobs 10" = COL[["alfak"]], "alfak, minobs 20" = "#163f73")
alab <- c(N1 = "N1: time points added (more cells)", N1b = "N1b: same cells, spread over the time points")

pool <- sm[sm$wavelength_class == "all" & sm$stratum == "d0-2", ]
pool$m <- factor(mlab[pool$method], mlab); pool$a <- factor(alab[pool$arm], alab)
ld <- land[land$stratum == "d0-2", ]
ld$ratio <- ld$rmse / ld$rmse_zero
ld$m <- factor(mlab[ld$method], mlab); ld$a <- factor(alab[ld$arm], alab)
save_table(pool, "multi_tp_pooled", "own")

panel <- function(yv, lo, hi, land_col, ylab, yline, log) {
  p <- ggplot(ld, aes(factor(n_timepoints), .data[[land_col]], colour = m)) +
    geom_hline(yintercept = yline, linetype = 2, colour = "#d62728", linewidth = 0.35) +
    geom_boxplot(aes(fill = m), position = position_dodge(width = 0.8), width = 0.68, outlier.shape = NA, alpha = 0.15, linewidth = 0.3) +
    geom_errorbar(data = pool, aes(y = .data[[yv]], ymin = .data[[lo]], ymax = .data[[hi]]), position = position_dodge(width = 0.8),
                  width = 0, linewidth = 0.8) +
    geom_point(data = pool, aes(y = .data[[yv]]), position = position_dodge(width = 0.8), size = 1.8, shape = 21, fill = "white", stroke = 0.9) +
    facet_wrap(~ a) +
    scale_colour_manual(values = mcol, name = NULL) + scale_fill_manual(values = mcol, name = NULL) +
    labs(x = "time points over the same 360 days", y = ylab)
  if (log) p <- p + scale_y_log10(breaks = c(0.25, 0.5, 1, 2, 5, 10, 25, 50))
  p
}
p1 <- panel("error_ratio", "error_ratio_lo", "error_ratio_hi", "ratio", "error ÷ error of \"no differences\" (log)", 1, TRUE)
p2 <- panel("direction", "direction_lo", "direction_hi", "direction", "direction accuracy of one-copy changes", 0.5, FALSE)
p <- (p1 / p2) + plot_layout(guides = "collect") +
  plot_annotation(title = "B4: two against several time points on the Sparse ABM simulator (true rate 5e-5)",
                  subtitle = "Distances 0-2 weighted equally. Box: landscapes; point and whisker: pooled value, 95% landscape-bootstrap interval. alfak minobs 5 at 7 time points in N1 was not run (cost cap).") &
  theme(legend.position = "top", legend.justification = "left")
save_fig(p, "own_c4_time_points", "own", width = 9.5, height = 8)

# Per wavelength, KARST and alfak minobs 10
pw <- sm[sm$wavelength_class != "all" & sm$stratum == "d0-2" & sm$method %in% c("karst_sparse_joint_balance", "alfak_minobs10"), ]
pw$m <- factor(mlab[pw$method], mlab); pw$a <- factor(alab[pw$arm], alab)
pw$w <- factor(paste0("λ = ", sub("^w", "", pw$wavelength_class)), paste0("λ = ", c("0.2", "0.4", "0.8", "1.2", "1.6")))
p3 <- ggplot(pw, aes(n_timepoints, error_ratio, colour = m)) +
  geom_hline(yintercept = 1, linetype = 2, colour = "#d62728", linewidth = 0.35) +
  geom_ribbon(aes(ymin = error_ratio_lo, ymax = error_ratio_hi, fill = m), alpha = 0.15, colour = NA) +
  geom_line(linewidth = 0.6) + geom_point(size = 1.5) +
  facet_grid(a ~ w) + scale_y_log10() + scale_x_continuous(breaks = c(2, 3, 7)) +
  scale_colour_manual(values = mcol, name = NULL) + scale_fill_manual(values = mcol, name = NULL) +
  labs(x = "time points", y = "error ratio (log)", title = "B4 by wavelength: KARST and alfak (minobs 10)",
       subtitle = "Pooled over landscapes of each λ; bands: 95% landscape-bootstrap intervals.") +
  theme(legend.position = "top", legend.justification = "left", strip.text.y = element_text(size = 7))
save_fig(p3, "own_c4_by_wavelength", "own", width = 10, height = 5.2)

# Page table: pooled values and paired differences against 2 time points
pd <- pdiff[pdiff$wavelength_class == "all" & pdiff$stratum == "d0-2", ]
getv <- function(arm, method, n, col) { v <- pool[pool$arm == arm & pool$method == method & pool$n_timepoints == n, col]; if (length(v) != 1) NA else v }
getd <- function(arm, method, n, metric) {
  v <- pd[pd$arm == arm & pd$method_a == method & pd$method_b == method & pd$n_timepoints_a == n & pd$n_timepoints_b == 2 & pd$metric == metric, ]
  if (nrow(v) != 1) return("–")
  sprintf("%+.3f (%+.3f to %+.3f)", v$diff, v$lo, v$hi)
}
tab <- do.call(rbind, lapply(c("N1", "N1b"), function(arm) do.call(rbind, lapply(names(mlab), function(m) data.frame(
  Run = arm, Method = mlab[[m]],
  `Error ratio, 2 / 3 / 7 time points` = paste(f3(getv(arm, m, 2, "error_ratio")), f3(getv(arm, m, 3, "error_ratio")), f3(getv(arm, m, 7, "error_ratio")), sep = " / "),
  `7 vs 2 (95% interval)` = getd(arm, m, 7, "error_ratio"),
  `Direction, 2 / 3 / 7` = paste(f3(getv(arm, m, 2, "direction")), f3(getv(arm, m, 3, "direction")), f3(getv(arm, m, 7, "direction")), sep = " / "),
  check.names = FALSE)))))
dir.create(file.path(comp_root, "tables", "own"), recursive = TRUE, showWarnings = FALSE)
utils::write.table(tab, file.path(comp_root, "tables", "own", "multi_tp.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)

kd <- function(arm, n, metric = "error_ratio") {
  v <- pd[pd$arm == arm & pd$method_a == "karst_sparse_joint_balance" & pd$method_b == "karst_sparse_joint_balance" &
            pd$n_timepoints_a == n & pd$n_timepoints_b == 2 & pd$metric == metric, ]
  v
}
ka <- function(arm, n, b) {
  v <- pd[pd$arm == arm & pd$method_a == "karst_sparse_joint_balance" & pd$method_b == b & pd$n_timepoints_a == n & pd$metric == "error_ratio", ]
  v
}
k72 <- kd("N1", 7); k72b <- kd("N1b", 7); a72 <- pd[pd$arm == "N1" & pd$method_a == "alfak_minobs10" & pd$method_b == "alfak_minobs10" & pd$n_timepoints_a == 7 & pd$metric == "error_ratio", ]
kva10 <- ka("N1", 7, "alfak_minobs10"); kva20 <- ka("N1", 7, "alfak_minobs20")
tm <- function(arm, m, n) { v <- ft$median_seconds[ft$arm == arm & ft$method == m & ft$n_timepoints == n]; if (length(v) != 1) NA else v }
set_facts("own_multi_tp",
  o_mt_landscapes = pool$landscapes[pool$arm == "N1" & pool$method == "karst_sparse_joint_balance" & pool$n_timepoints == 2],
  o_mt_excluded = length(excl),
  o_mt_ks_2 = f3(getv("N1", "karst_sparse_joint_balance", 2, "error_ratio")), o_mt_ks_3 = f3(getv("N1", "karst_sparse_joint_balance", 3, "error_ratio")),
  o_mt_ks_7 = f3(getv("N1", "karst_sparse_joint_balance", 7, "error_ratio")),
  o_mt_ks_d72 = sprintf("%+.3f", k72$diff), o_mt_ks_d72_ci = sprintf("%+.3f to %+.3f", k72$lo, k72$hi),
  o_mt_ks_dir_2 = f3(getv("N1", "karst_sparse_joint_balance", 2, "direction")), o_mt_ks_dir_7 = f3(getv("N1", "karst_sparse_joint_balance", 7, "direction")),
  o_mt_ak10_2 = f2(getv("N1", "alfak_minobs10", 2, "error_ratio")), o_mt_ak10_7 = f2(getv("N1", "alfak_minobs10", 7, "error_ratio")),
  o_mt_ak20_2 = f2(getv("N1", "alfak_minobs20", 2, "error_ratio")), o_mt_ak20_7 = f2(getv("N1", "alfak_minobs20", 7, "error_ratio")),
  o_mt_ak10_d72 = f2(a72$diff), o_mt_ak10_d72_ci = sprintf("%s to %s", f2(a72$lo), f2(a72$hi)),
  o_mt_kva10_7 = f2(kva10$diff), o_mt_kva10_7_share = pct(kva10$share_a_better), o_mt_kva20_7 = f2(kva20$diff),
  o_mt_b_ks_2 = f3(getv("N1b", "karst_sparse_joint_balance", 2, "error_ratio")), o_mt_b_ks_7 = f3(getv("N1b", "karst_sparse_joint_balance", 7, "error_ratio")),
  o_mt_b_ks_d72 = sprintf("%+.3f", k72b$diff), o_mt_b_ks_d72_ci = sprintf("%+.3f to %+.3f", k72b$lo, k72b$hi),
  o_mt_b_ak10_2 = f2(getv("N1b", "alfak_minobs10", 2, "error_ratio")), o_mt_b_ak10_7 = f2(getv("N1b", "alfak_minobs10", 7, "error_ratio")),
  o_mt_t_ks = sprintf("%s / %s / %s", round(tm("N1", "karst_sparse_joint_balance", 2)), round(tm("N1", "karst_sparse_joint_balance", 3)), round(tm("N1", "karst_sparse_joint_balance", 7))),
  o_mt_rescore_rows = format(chk$rows_matched, big.mark = ","), o_mt_rescore_maxdiff = formatC(chk$max_diff_rmse, format = "e", digits = 0))
finish_script()
