#!/usr/bin/env Rscript
# WP5, step 2 (review points 5.1 and 5.2): one consolidated view of how the
# results of KARST and alfak-dev depend on the missegregation rate, read from
# the rc freeze and available low-rate summaries. No fit or forecast is run.
#
# Principle, printed on every rate page: use independently supported rate
# information or report sensitivity; never choose a rate because it makes a
# result look better. Attempts to estimate the rate from the data are closed.
#
# The rate is the missegregation probability per chromosome copy and per cell
# division, as both methods use it (default 5e-5); "x8" means 8 x 5e-5 = 4e-4.
# Methods and builds:
#   KARST      karst 6ae2a24 (1.1.3), whose default fits are identical to the
#              1.1.4 rc 50e5889 (rc_check2, 60 of 60); the own-benchmark refits
#              at x2-x64 are 50e5889 itself
#   alfak-dev  alfakR f93b2d2 (branch alfakR_dev2)
# alfak-main (alfakR 4ad82b0) is not part of these frozen studies.
#
# Data sets and sources (paths relative to RC_HOME/results_rc):
#   A  Salehi (real data, true rate unknown); both methods fitted and forecast
#      at the same multiple x1-x64:  part1_paper/salehi_rate_grid/analysis/
#   B  KARST's ABM simulator (own benchmark, 500 held-out landscapes, true rate
#      x1); landscape recovery at fit multiples x1-x64:
#      part2_own/rate_grid/summary/
#   C  alfak's ABM simulator, the paper's varied-rate simulations
#      (ABM_varyMisseg, lambda 0.8, true rate x1-x16); the x axis is the true
#      rate of the simulation:
#      part1_paper/round_6ae2a24/analysis/abm/supp3_misseg_pearson.tsv,
#      part4_rate_choice/fig2d_misseg/analysis/beta_{fixed,true}/,
#      part4_rate_choice/forecast_rate/results/final/sim_rows.tsv (+ q2.tsv)
#   D  the rate used for fitting against the rate used for forecasting:
#      part4_rate_choice/forecast_rate/results/final/{q3,salehi_rows}.tsv
# Left out: the real-data beta decomposition (dev_results/realdata/beta/decomp)
# was fitted with karst cd342db (1.1.2), not a current build.
#
# Values computed here from frozen rows (column `derivation`):
#   C4  median paired W1 ratios of each method's true-rate arms against its
#       5e-5 arm, with a 95% bootstrap over simulations, exactly as the study's
#       scripts/analyse.R does; the KARST arms are checked against q2.tsv;
#   D3, D4  medians over the 41 Salehi daughters by arm, checked against the
#       study's report (reports/rate_choice/forecast_rate/report.md).
# Every other value is copied from a frozen table.
#
# Writes (ROUND_HOME = benchmark/review_2026_12):
#   tables/wp5/rate_sensitivity.tsv          one row per data set x measure x
#                                             design x method x rate use x multiple
#   tables/wp5/rate_sensitivity_inputs.tsv   every input, its sha256 and the
#                                             freeze's MANIFEST.tsv sha256
#   figures/wp5/rate_sensitivity.pdf, .png   panels A1-D4
# Stops if an input differs from MANIFEST.tsv or a check fails.
#
# Usage: Rscript wp5_rate/10_sensitivity.R    (ROUND_HOME and RC_HOME optional)
# Needs R 4.x with ggplot2 (>= 3.5), patchwork and ragg.

suppressPackageStartupMessages({
  library(ggplot2)
  library(patchwork)
})

script_file <- local({
  a <- grep("^--file=", commandArgs(FALSE), value = TRUE)
  if (length(a)) normalizePath(sub("^--file=", "", a[[1]])) else NA_character_
})
ROUND_HOME <- normalizePath(Sys.getenv("ROUND_HOME", if (is.na(script_file)) getwd() else dirname(dirname(script_file))))
RC_HOME <- normalizePath(Sys.getenv("RC_HOME", file.path(ROUND_HOME, "..", "rc_1.1.4")))
stopifnot(file.exists(file.path(RC_HOME, "MANIFEST.tsv")), dir.exists(file.path(ROUND_HOME, "wp5_rate")))
if (startsWith(paste0(ROUND_HOME, "/"), paste0(RC_HOME, "/"))) stop("ROUND_HOME must not be inside the rc freeze")
TAB <- file.path(ROUND_HOME, "tables", "wp5")
FIG <- file.path(ROUND_HOME, "figures", "wp5")
dir.create(TAB, recursive = TRUE, showWarnings = FALSE)
dir.create(FIG, recursive = TRUE, showWarnings = FALSE)

PRINCIPLE <- paste("Use independently supported rate information or report sensitivity; never choose a rate",
                   "because it makes a result look better. Attempts to estimate the rate from the data are closed.")
BASE <- 5e-5
MULT <- c(0.25, 0.5, 1, 2, 4, 8, 16, 32, 64)
B_KARST <- "karst 6ae2a24 (1.1.3; default fits = 1.1.4 rc)"
B_RC <- "karst 50e5889 (1.1.4 rc)"
B_ALFAK <- "alfakR f93b2d2 (alfak-dev)"

# ---------------------------------------------------------------- inputs
inputs <- character(0)
new_inputs <- character(0)
rc <- function(...) {
  rel <- paste(c("results_rc", unlist(list(...))), collapse = "/")
  full <- file.path(RC_HOME, rel)
  if (!file.exists(full)) stop("Not in the freeze: ", rel, call. = FALSE)
  inputs <<- union(inputs, rel)
  full
}
read_tsv <- function(...) utils::read.delim(rc(...), stringsAsFactors = FALSE, check.names = FALSE)
src <- function(...) paste(c("results_rc", unlist(list(...))), collapse = "/")
low_table <- function(...) {
  rel <- file.path("scores", "wp5", ...)
  file <- file.path(ROUND_HOME, rel)
  if (!file.exists(file)) return(NULL)
  new_inputs <<- union(new_inputs, rel)
  utils::read.delim(file, stringsAsFactors = FALSE, check.names = FALSE)
}

# ---------------------------------------------------------------- rows
COLS <- c("panel", "dataset", "true_rate_known", "true_multiple", "target", "measure", "better", "design",
          "method", "build", "rate_use", "x_is", "multiple", "rate", "fit_multiple", "forecast_multiple",
          "value", "lo", "hi", "interval", "n", "n_what", "independent_units", "derivation", "source")
out <- list()
add <- function(...) {
  d <- data.frame(..., stringsAsFactors = FALSE, check.names = FALSE)
  for (k in setdiff(COLS, names(d))) d[[k]] <- NA
  d$rate <- d$multiple * BASE
  out[[length(out) + 1L]] <<- d[, COLS]
}
X_USED <- "rate multiple used by the method"
X_TRUE <- "true rate multiple of the simulation"

# ================================================================ A. Salehi
SG <- c("part1_paper", "salehi_rate_grid", "analysis")
DS_A <- "Salehi (real data)"
T_FC <- "held-out forecast, next passage"
UNIT_LINES <- "Salehi lines (bootstrap unit)"
salehi_table <- function(name) {
  d <- read_tsv(SG, name)
  d$source_file <- src(SG, name)
  ext <- low_table("salehi_rate_grid", "analysis", name)
  if (!is.null(ext)) {
    stopifnot(setequal(names(ext), setdiff(names(d), "source_file")), setequal(ext$multiple, c(.25, .5)))
    ext$source_file <- file.path("scores", "wp5", "salehi_rate_grid", "analysis", name)
    d <- rbind(d, ext[names(d)])
  }
  d
}
evidence <- function(file) ifelse(startsWith(file, "scores/"), "low-rate round result", "frozen value")

p2c <- salehi_table("fig2c_paired.tsv")
M_2C <- "Fig. 2c: median angle between forecast and observed change, every forecast both methods made, paired (degrees)"
for (m in c("KARST", "alfak-dev")) {
  add(panel = "A1", dataset = DS_A, true_rate_known = FALSE, target = T_FC, measure = M_2C, better = "lower",
      design = p2c$design, method = m, build = if (m == "KARST") B_KARST else B_ALFAK, rate_use = "fit and forecast",
      x_is = X_USED, multiple = p2c$multiple, fit_multiple = p2c$multiple, forecast_multiple = p2c$multiple,
      value = if (m == "KARST") p2c$angle_karst else p2c$angle_alfak, interval = "",
      n = p2c$pairs, n_what = "forecasts (pairs)", independent_units = paste(p2c$lines, "Salehi lines"),
      derivation = evidence(p2c$source_file), source = p2c$source_file)
}
add(panel = "", dataset = DS_A, true_rate_known = FALSE, target = T_FC, measure = M_2C, better = "higher (KARST closer)",
    design = p2c$design, method = "difference: alfak-dev minus KARST", rate_use = "fit and forecast", x_is = X_USED,
    multiple = p2c$multiple, fit_multiple = p2c$multiple, forecast_multiple = p2c$multiple,
    value = p2c$diff, lo = p2c$lo, hi = p2c$hi, interval = "95% bootstrap over Salehi lines",
    n = p2c$pairs, n_what = "forecasts (pairs)", independent_units = paste(p2c$lines, "Salehi lines"),
    derivation = evidence(p2c$source_file), source = p2c$source_file)

r2c <- salehi_table("fig2c_rule.tsv")
M_2CR <- "Fig. 2c, paper's rule: median over lineage types of the median angle, each method on its own CV-selected fits (degrees)"
for (m in c("KARST", "alfak-dev")) {
  k <- m == "KARST"
  add(panel = "A2", dataset = DS_A, true_rate_known = FALSE, target = T_FC, measure = M_2CR, better = "lower",
      design = r2c$design, method = m, build = if (k) B_KARST else B_ALFAK, rate_use = "fit and forecast",
      x_is = X_USED, multiple = r2c$multiple, fit_multiple = r2c$multiple, forecast_multiple = r2c$multiple,
      value = if (k) r2c$angle_karst else r2c$angle_alfak, interval = "",
      n = if (k) r2c$n_karst else r2c$n_alfak, n_what = "selected forecasts", independent_units = UNIT_LINES,
      derivation = evidence(r2c$source_file), source = r2c$source_file)
}
add(panel = "", dataset = DS_A, true_rate_known = FALSE, target = T_FC, measure = M_2CR, better = "higher (KARST closer)",
    design = r2c$design, method = "difference: alfak-dev minus KARST", rate_use = "fit and forecast", x_is = X_USED,
    multiple = r2c$multiple, fit_multiple = r2c$multiple, forecast_multiple = r2c$multiple,
    value = r2c$diff, lo = r2c$lo, hi = r2c$hi, interval = "95% bootstrap over Salehi lines",
    n = r2c$n_karst + r2c$n_alfak, n_what = "selected forecasts, both methods", independent_units = UNIT_LINES,
    derivation = evidence(r2c$source_file), source = r2c$source_file)

nrho <- salehi_table("fig2d_noise_rho.tsv")
ndif <- salehi_table("fig2d_noise_differences.tsv")
M_2D <- function(ms) paste0("Fig. 2d, every forecast both methods made: Spearman between predicted and observed size of change",
                            if (ms == "raw") " (raw)" else " (partial, sampling noise held fixed)")
arm_lab <- c(karst = "KARST", alfak = "alfak-dev", noise = "noise only (sampling noise ranks the changes)")
for (i in seq_len(nrow(nrho))) {
  x <- nrho[i, ]
  draw <- x$measure == "raw" && ((x$group == "2 time points" && x$subset == "every trajectory") ||
                                 (x$group == "all time points" && x$subset == "3-10 passages"))
  add(panel = if (draw) "A3" else "", dataset = DS_A, true_rate_known = FALSE, target = T_FC, measure = M_2D(x$measure),
      better = "higher", design = paste0(x$group, ", ", x$subset), method = arm_lab[[x$arm]],
      build = switch(x$arm, karst = B_KARST, alfak = B_ALFAK, noise = ""), rate_use = if (x$arm == "noise") "" else "fit and forecast",
      x_is = X_USED, multiple = x$multiple, fit_multiple = if (x$arm == "noise") NA else x$multiple,
      forecast_multiple = if (x$arm == "noise") NA else x$multiple, value = x$rho, lo = x$lo, hi = x$hi,
      interval = "95% bootstrap over lineage types", n = x$rows, n_what = "forecasts",
      independent_units = sprintf("%d trajectories, %d lineage types", x$trajectories, x$lineage_types),
      derivation = evidence(x$source_file), source = x$source_file)
}
add(panel = "", dataset = DS_A, true_rate_known = FALSE, target = T_FC, measure = vapply(ndif$measure, M_2D, ""),
    better = "higher (KARST ahead)", design = paste0(ndif$group, ", ", ndif$subset), method = "difference: KARST minus alfak-dev",
    rate_use = "fit and forecast", x_is = X_USED, multiple = ndif$multiple, fit_multiple = ndif$multiple,
    forecast_multiple = ndif$multiple, value = ndif$difference_from_alfak, lo = ndif$lo, hi = ndif$hi,
    interval = "95% bootstrap over lineage types", derivation = evidence(ndif$source_file), source = ndif$source_file)

r2d <- salehi_table("fig2d_rule.tsv")
M_2DR <- "Fig. 2d, paper's rule: Spearman between predicted and observed size of change, each method on its own CV-selected fits"
for (m in c("KARST", "alfak-dev")) {
  k <- m == "KARST"
  add(panel = "A4", dataset = DS_A, true_rate_known = FALSE, target = T_FC, measure = M_2DR, better = "higher",
      design = r2d$design, method = m, build = if (k) B_KARST else B_ALFAK, rate_use = "fit and forecast",
      x_is = X_USED, multiple = r2d$multiple, fit_multiple = r2d$multiple, forecast_multiple = r2d$multiple,
      value = if (k) r2d$rho_karst else r2d$rho_alfak, interval = "",
      n = if (k) r2d$n_karst else r2d$n_alfak, n_what = "selected forecasts", independent_units = UNIT_LINES,
      derivation = evidence(r2d$source_file), source = r2d$source_file)
}
add(panel = "", dataset = DS_A, true_rate_known = FALSE, target = T_FC, measure = M_2DR, better = "higher (KARST ahead)",
    design = r2d$design, method = "difference: KARST minus alfak-dev", rate_use = "fit and forecast", x_is = X_USED,
    multiple = r2d$multiple, fit_multiple = r2d$multiple, forecast_multiple = r2d$multiple,
    value = r2d$diff, lo = r2d$lo, hi = r2d$hi, interval = "95% bootstrap over Salehi lines",
    n = r2d$n_karst + r2d$n_alfak, n_what = "selected forecasts, both methods", independent_units = UNIT_LINES,
    derivation = evidence(r2d$source_file), source = r2d$source_file)

fl <- salehi_table("failures.tsv")
add(panel = "", dataset = DS_A, true_rate_known = FALSE, target = "fit completeness", measure = "failed fits (share of inputs)",
    better = "lower", design = ifelse(fl$design == "ends", "2 time points", "all time points"),
    method = ifelse(fl$method == "karst", "KARST", "alfak-dev"), build = ifelse(fl$method == "karst", B_KARST, B_ALFAK),
    rate_use = "fit and forecast", x_is = X_USED, multiple = fl$multiple, fit_multiple = fl$multiple,
    forecast_multiple = fl$multiple, value = fl$failed, derivation = evidence(fl$source_file), source = fl$source_file)

# ================================================================ B. own benchmark
OG <- c("part2_own", "rate_grid", "summary")
DS_B <- "KARST's ABM simulator (own benchmark, held-out main table)"
T_LR <- "landscape recovery"
own_m <- c(karst_sparse_joint_balance = "KARST", alfak_minobs10 = "alfak-dev", zero = "no fitness differences")
own_build <- function(meth, mult) ifelse(meth == "KARST", ifelse(mult == 1, B_KARST, B_RC),
                                         ifelse(meth == "alfak-dev", paste(B_ALFAK, "minobs 10"), ""))
own_design <- function(s) paste0("8 core designs, distance ", sub("^d", "", s), " from an observed karyotype")
own_rows <- function(tab, file, measure, better, panel_d1) {
  t <- tab[tab$wavelength_class == "all", ]
  meth <- unname(own_m[t$method])
  add(panel = ifelse(t$stratum == "d1" & meth != "no fitness differences", panel_d1, ""), dataset = DS_B,
      true_rate_known = TRUE, true_multiple = 1, target = T_LR, measure = measure, better = better,
      design = own_design(t$stratum), method = meth, build = own_build(meth, t$multiple),
      rate_use = ifelse(meth == "no fitness differences", "", "fit (no forecast)"), x_is = X_USED,
      multiple = t$multiple, fit_multiple = ifelse(meth == "no fitness differences", NA, t$multiple),
      n = 4000, n_what = "datasets (500 landscapes x 8 core designs)", independent_units = "500 landscapes",
      value = t$value, derivation = "frozen value", source = src(OG, file))
}
own_rows(read_tsv(OG, "core_ratio.tsv"), "core_ratio.tsv",
         "error ratio: RMSE / RMSE of no fitness differences (mean over designs, then landscapes)", "lower", "B1")
own_rows(read_tsv(OG, "core_direction.tsv"), "core_direction.tsv",
         "direction accuracy of one-copy changes (ties count 1/2; chance 0.5)", "higher", "B3")
own_rows(read_tsv(OG, "core_spearman.tsv"), "core_spearman.tsv", "Spearman correlation with the true fitness", "higher", "B4")
cov <- read_tsv(OG, "core_coverage95.tsv")
cov <- cov[cov$wavelength_class == "all", ]
add(panel = "", dataset = DS_B, true_rate_known = TRUE, true_multiple = 1, target = T_LR,
    measure = "coverage of KARST's 95% intervals of fitness", better = "near 0.95", design = own_design(cov$stratum),
    method = "KARST", build = own_build("KARST", cov$multiple), rate_use = "fit (no forecast)", x_is = X_USED,
    multiple = cov$multiple, fit_multiple = cov$multiple, value = cov$value, n = 4000,
    n_what = "datasets (500 landscapes x 8 core designs)", independent_units = "500 landscapes",
    derivation = "frozen value", source = src(OG, "core_coverage95.tsv"))
sdg <- read_tsv(OG, "core_scale_diag.tsv")
sd_meth <- unname(own_m[sdg$method])
add(panel = ifelse(sdg$stratum == "d1" & sd_meth != "no fitness differences", "B2", ""), dataset = DS_B,
    true_rate_known = TRUE, true_multiple = 1, target = T_LR,
    measure = "bias: mean of (prediction minus truth), fitness relative to the reference karyotypes", better = "closer to 0",
    design = own_design(sdg$stratum), method = sd_meth, build = own_build(sd_meth, sdg$multiple),
    rate_use = ifelse(sd_meth == "no fitness differences", "", "fit (no forecast)"), x_is = X_USED,
    multiple = sdg$multiple, fit_multiple = ifelse(sd_meth == "no fitness differences", NA, sdg$multiple),
    value = sdg$bias, n = 4000, n_what = "datasets (500 landscapes x 8 core designs)", independent_units = "500 landscapes",
    derivation = "frozen value", source = src(OG, "core_scale_diag.tsv"))
add(panel = "", dataset = DS_B, true_rate_known = TRUE, true_multiple = 1, target = T_LR,
    measure = "error sd: sd of (prediction minus truth) (true spread sd: column value of 'truth sd' rows)", better = "lower",
    design = own_design(sdg$stratum), method = sd_meth, build = own_build(sd_meth, sdg$multiple),
    rate_use = ifelse(sd_meth == "no fitness differences", "", "fit (no forecast)"), x_is = X_USED,
    multiple = sdg$multiple, fit_multiple = ifelse(sd_meth == "no fitness differences", NA, sdg$multiple),
    value = sdg$error_sd, derivation = "frozen value", source = src(OG, "core_scale_diag.tsv"))
tsd <- sdg[sdg$method == "zero", ]
add(panel = "", dataset = DS_B, true_rate_known = TRUE, true_multiple = 1, target = T_LR,
    measure = "truth sd: spread of the true fitness of the scored karyotypes", better = "", design = own_design(tsd$stratum),
    method = "truth", rate_use = "", x_is = X_USED, multiple = tsd$multiple, value = tsd$truth_sd,
    derivation = "frozen value", source = src(OG, "core_scale_diag.tsv"))
pb <- read_tsv(OG, "paired_bootstrap.tsv")
pb_lab <- c(`KARST - ALFA-K m10 (core)` = "difference: KARST minus alfak-dev (core designs)",
            `KARST xk - KARST x1 (all designs)` = "difference: KARST at the multiple minus KARST at x1 (all 14 designs)",
            `ALFA-K xk - ALFA-K x1 (core)` = "difference: alfak-dev at the multiple minus alfak-dev at x1 (core designs)")
add(panel = "", dataset = DS_B, true_rate_known = TRUE, true_multiple = 1, target = T_LR,
    measure = ifelse(pb$metric == "error ratio", "error ratio: RMSE / RMSE of no fitness differences (mean over designs, then landscapes)",
                     "direction accuracy of one-copy changes (ties count 1/2; chance 0.5)"),
    better = paste("see measure; share_better in n_what"), design = own_design(pb$stratum),
    method = unname(pb_lab[pb$comparison]), rate_use = "fit (no forecast)", x_is = X_USED,
    multiple = pb$multiple, fit_multiple = pb$multiple, value = pb$diff, lo = pb$lo, hi = pb$hi,
    interval = "95% bootstrap over landscapes within wavelength", n = pb$n,
    n_what = sprintf("landscapes; share with the first term better: %.3f", pb$share_better),
    independent_units = "500 landscapes", derivation = "frozen value", source = src(OG, "paired_bootstrap.tsv"))
cmp <- read_tsv(OG, "completeness.tsv")
cmp <- cmp[cmp$method != "zero", ]
add(panel = "", dataset = DS_B, true_rate_known = TRUE, true_multiple = 1, target = "fit completeness",
    measure = "failed fits (share; scored as the zero prediction)", better = "lower",
    design = ifelse(cmp$method == "KARST", "all 14 designs", "8 core designs"),
    method = ifelse(cmp$method == "KARST", "KARST", "alfak-dev"),
    build = own_build(ifelse(cmp$method == "KARST", "KARST", "alfak-dev"), cmp$multiple), rate_use = "fit (no forecast)",
    x_is = X_USED, multiple = cmp$multiple, fit_multiple = cmp$multiple, value = cmp$failed / cmp$n, n = cmp$n,
    n_what = "datasets", derivation = "frozen value", source = src(OG, "completeness.tsv"))

own_low <- low_table("own_rate_low", "landscape_summary.tsv")
if (!is.null(own_low)) {
  s <- own_low[own_low$scope == "core" & own_low$wavelength_class == "all", ]
  stopifnot(setequal(s$multiple, c(.25, .5)), all(s$landscapes == 500L))
  defs <- list(
    error_ratio = c("B1", "error ratio: RMSE / RMSE of no fitness differences (mean over designs, then landscapes)", "lower"),
    bias = c("B2", "bias: mean of (prediction minus truth), fitness relative to the reference karyotypes", "closer to 0"),
    direction = c("B3", "direction accuracy of one-copy changes (ties count 1/2; chance 0.5)", "higher"),
    spearman = c("B4", "Spearman correlation with the true fitness", "higher"),
    coverage95 = c("", "coverage of KARST's 95% intervals of fitness", "near 0.95"))
  for (metric in names(defs)) {
    d <- if (metric == "coverage95") s[s$method == "karst_sparse_joint_balance", ] else s
    m <- unname(own_m[d$method])
    add(panel = ifelse(d$stratum == "d1", defs[[metric]][1L], ""), dataset = DS_B, true_rate_known = TRUE, true_multiple = 1,
        target = T_LR, measure = defs[[metric]][2L], better = defs[[metric]][3L], design = own_design(d$stratum),
        method = m, build = own_build(m, d$multiple), rate_use = "fit (no forecast)", x_is = X_USED,
        multiple = d$multiple, fit_multiple = d$multiple, value = d[[metric]], n = 8L * d$landscapes,
        n_what = "datasets (500 landscapes x 8 core designs)", independent_units = paste(d$landscapes, "landscapes"),
        derivation = "low-rate round result", source = file.path("scores", "wp5", "own_rate_low", "landscape_summary.tsv"))
  }
}

# ================================================================ C. varied-rate simulations
DS_C1 <- "alfak's ABM simulator, the paper's varied-rate set (ABM_varyMisseg, lambda 0.8), 1,000 cells per time point"
DS_C <- "alfak's ABM simulator, the paper's varied-rate set (ABM_varyMisseg, lambda 0.8), Salehi-sized time points"
s3 <- read_tsv("part1_paper", "round_6ae2a24", "analysis", "abm", "supp3_misseg_pearson.tsv")
s3_meth <- ifelse(grepl("^alfak", s3$fit), "alfak-dev", sub(" (2|all) time points?$", "", s3$fit))
s3_meth <- sub(" all$", "", s3_meth)
s3_tp <- ifelse(grepl("2 time points$", s3$fit), "first and last time point", "all time points")
s3_mult <- round(s3$pmis / BASE)
add(panel = ifelse(s3_tp == "first and last time point" & s3_meth %in% c("KARST", "alfak-dev"), "C1", ""),
    dataset = DS_C1, true_rate_known = TRUE, true_multiple = s3_mult, target = T_LR,
    measure = "Pearson r of the fitted landscape against the true fitness (the paper's Supp. Fig. 3), median over simulations",
    better = "higher", design = sprintf("window of %d passages, %s", s3$window, s3_tp), method = s3_meth,
    build = ifelse(s3_meth == "alfak-dev", B_ALFAK, B_KARST), rate_use = "fit at 5e-5 (no forecast)", x_is = X_TRUE,
    multiple = s3_mult, fit_multiple = 1, value = s3$r_median, lo = s3$r_q10, hi = s3$r_q90,
    interval = "10th to 90th percentile over simulations", n = s3$n, n_what = "simulations",
    independent_units = paste(s3$n, "simulations"), derivation = "frozen value",
    source = src("part1_paper", "round_6ae2a24", "analysis", "abm", "supp3_misseg_pearson.tsv"))

FM <- c("part4_rate_choice", "fig2d_misseg", "analysis")
acc_lab <- c(r = "Pearson r, every karyotype of alfak's list", rfq = "Pearson r, frequent karyotypes",
             rnn = "Pearson r, one-step neighbours of frequent karyotypes", rd2 = "Pearson r, two or more steps from a frequent karyotype")
for (arm in c("beta_fixed", "beta_true")) {
  a <- read_tsv(FM, arm, "accuracy.tsv")
  tm <- round(as.numeric(sub("^rate ", "", a$group)) / BASE)
  fitm <- if (arm == "beta_fixed") rep(1, nrow(a)) else tm
  use <- if (arm == "beta_fixed") "fit at 5e-5" else "fit at the true rate"
  for (m in c("KARST", "alfak-dev")) {
    add(panel = ifelse(a$score == "r", "C2", ""), dataset = DS_C, true_rate_known = TRUE, true_multiple = tm, target = T_LR,
        measure = paste0("landscape accuracy: ", acc_lab[a$score], ", median over fits (designs w2, w4, w8; minobs 5, 10, 20)"),
        better = "higher", design = "2 time points of Salehi size (median 389 cells), windows of 2, 4, 8 passages",
        method = m, build = if (m == "KARST") B_KARST else B_ALFAK, rate_use = use, x_is = X_TRUE, multiple = tm,
        fit_multiple = fitm, value = if (m == "KARST") a$karst_median else a$alfak_median, n = a$fits,
        n_what = "fits with both methods (paired)", independent_units = "25 simulations per rate",
        derivation = if (arm == "beta_true") ifelse(tm == 1, "frozen value (x1: the same fits as the 5e-5 arm)", "frozen value") else "frozen value",
        source = src(FM, arm, "accuracy.tsv"))
  }
  add(panel = "", dataset = DS_C, true_rate_known = TRUE, true_multiple = tm, target = T_LR,
      measure = paste0("landscape accuracy: ", acc_lab[a$score], ", median over fits (designs w2, w4, w8; minobs 5, 10, 20)"),
      better = "", design = "2 time points of Salehi size (median 389 cells), windows of 2, 4, 8 passages",
      method = "share of paired fits where KARST is higher", rate_use = use, x_is = X_TRUE, multiple = tm, fit_multiple = fitm,
      value = a$karst_higher, n = a$fits, n_what = "fits with both methods (paired)", derivation = "frozen value",
      source = src(FM, arm, "accuracy.tsv"))
}
f2m_lab <- c(karst = "KARST", alfak = "alfak-dev", truth = "true landscape (forecast at the true rate)",
             truth_fixed = "true landscape (forecast at 5e-5)", noise = "noise only (sampling noise ranks the changes)")
for (arm in c("beta_fixed", "beta_true")) {
  f <- read_tsv(FM, arm, "fig2d.tsv")
  f <- f[f$set == "15 days | no selection" & f$measure %in% c("raw", "noise held fixed"), ]
  if (arm == "beta_true") f <- f[f$arm %in% c("karst", "alfak"), ]          # truth and noise rows are shared
  tm <- round(as.numeric(sub("^rate ", "", f$group)) / BASE)
  meth <- unname(f2m_lab[f$arm])
  is_m <- f$arm %in% c("karst", "alfak")
  use <- ifelse(is_m, if (arm == "beta_fixed") "fit and forecast at 5e-5" else "fit and forecast at the true rate",
                ifelse(f$arm == "truth", "forecast at the true rate", ifelse(f$arm == "truth_fixed", "forecast at 5e-5", "")))
  fitm <- ifelse(is_m, if (arm == "beta_fixed") 1 else tm, NA)
  fcm <- ifelse(is_m, if (arm == "beta_fixed") 1 else tm, ifelse(f$arm == "truth", tm, ifelse(f$arm == "truth_fixed", 1, NA)))
  draw <- f$observed == "Salehi-sized samples" & f$measure == "raw" & f$arm %in% c("karst", "alfak", "truth", "noise")
  f2m_add <- function(f, tm, meth, use, fitm, fcm, panel, derivation) {
    add(panel = panel, dataset = ifelse(f$observed == "1000 cells", DS_C1, DS_C), true_rate_known = TRUE,
        true_multiple = tm, target = "held-out forecast, daughter about 15 days ahead",
        measure = paste0("Fig. 2d, no selection: Spearman between predicted and observed size of change",
                         ifelse(f$measure == "raw", " (raw)", " (partial, sampling noise held fixed)")),
        better = "higher", design = paste(ifelse(f$observed == "1000 cells", "1,000 cells per time point", "Salehi-sized time points"),
                                           "with windows of 2, 4 and 8 passages at minobs 5, 10 and 20"),
        method = meth, build = ifelse(f$arm == "karst", B_KARST, ifelse(f$arm == "alfak", B_ALFAK, "")), rate_use = use,
        x_is = X_TRUE, multiple = tm, fit_multiple = fitm, forecast_multiple = fcm, value = f$rho, lo = f$lo, hi = f$hi,
        interval = "95% bootstrap over simulations within rate", n = f$rows, n_what = "forecast rows (simulation x design x minobs)",
        independent_units = paste(f$simulations, "simulations"), derivation = derivation, source = src(FM, arm, "fig2d.tsv"))
  }
  f2m_add(f, tm, meth, use, fitm, fcm, ifelse(draw, "C3", ""),
          if (arm == "beta_true") ifelse(tm == 1, "frozen value (x1: the same fits as the 5e-5 arm)", "frozen value") else "frozen value")
}

# C4: W1 of each method's true-rate arms against its own 5e-5 arm (forecast-rate study)
FR <- c("part4_rate_choice", "forecast_rate", "results", "final")
L <- read_tsv(FR, "sim_rows.tsv")
q2 <- read_tsv(FR, "q2.tsv")
BOOT_B <- 2000L; BOOT_SEED <- 20261125L                      # as the study's scripts/analyse.R
pair <- function(x, a, b) {
  A <- x[x$arm == a, ]; Bm <- x[x$arm == b, ]
  m <- merge(A, Bm, by = c("input", "unit", "set", "half", "true_mult"), suffixes = c("_a", "_b"))
  m[is.finite(m$w1_a) & is.finite(m$w1_b), ]
}
w1r <- function(m) stats::median(m$w1_a / m$w1_b)
stat_boot <- function(m) {
  est <- w1r(m)
  ids <- unique(m$unit); rows <- split(seq_len(nrow(m)), factor(m$unit, levels = ids))
  set.seed(BOOT_SEED)
  b <- replicate(BOOT_B, w1r(m[unlist(rows[sample.int(length(ids), replace = TRUE)]), , drop = FALSE]))
  c(est = est, low = unname(stats::quantile(b, 0.025, na.rm = TRUE)), high = unname(stats::quantile(b, 0.975, na.rm = TRUE)),
    n = nrow(m), sims = length(ids))
}
c4 <- list()
for (s in c("vM x2", "vM x4", "vM x8", "vM x16")) {
  x <- L[L$set == s, ]; t <- x$true_mult[1]
  arms <- rbind(c("KARST", "forecast only at the true rate", sprintf("f1_g%d", t), "f1_g1", 1, t),
                c("KARST", "fit and forecast at the true rate", sprintf("f%d_g%d", t, t), "f1_g1", t, t),
                c("alfak-dev", "forecast only at the true rate", "alfak_gtrue", "alfak_g1", 1, t),
                c("alfak-dev", "fit and forecast at the true rate", "alfakT_gtrue", "alfak_g1", t, t))
  for (i in seq_len(nrow(arms))) {
    sb <- stat_boot(pair(x, arms[i, 3], arms[i, 4]))
    c4[[length(c4) + 1L]] <- data.frame(set = s, true = t, method = arms[i, 1], use = arms[i, 2], arm = arms[i, 3],
                                        fitm = as.numeric(arms[i, 5]), fcm = as.numeric(arms[i, 6]),
                                        est = sb[["est"]], low = sb[["low"]], high = sb[["high"]], n = sb[["n"]], sims = sb[["sims"]])
  }
}
c4 <- do.call(rbind, c4)
# check: the KARST arms reproduce the frozen q2.tsv (FO, BOTH)
chk <- merge(c4[c4$method == "KARST", ], data.frame(set = q2$set, use = ifelse(q2$arm == "FO", "forecast only at the true rate",
                                                     ifelse(q2$arm == "BOTH", "fit and forecast at the true rate", NA)),
                                                     q_est = q2$est, q_low = q2$low, q_high = q2$high, q_n = q2$inputs),
             by = c("set", "use"))
if (nrow(chk) != 8L || max(abs(c(chk$est - chk$q_est, chk$low - chk$q_low, chk$high - chk$q_high))) > 1e-9 || any(chk$n != chk$q_n)) {
  stop("C4: the KARST arms do not reproduce q2.tsv")
}
cat("C4 check: KARST arms equal q2.tsv (est, interval, inputs) in all 8 rows\n")
add(panel = "C4", dataset = "alfak's ABM simulator, the paper's varied-rate set (ABM_varyMisseg, lambda 0.8), Salehi-sized time points",
    true_rate_known = TRUE, true_multiple = c4$true, target = "held-out forecast, daughter time point",
    measure = "W1 of the forecast against the same method fitted and forecast at 5e-5 (median paired ratio)",
    better = "lower", design = "2 time points of Salehi size, windows w2, w4, w8, minobs 10; deterministic forecast on list E",
    method = c4$method, build = ifelse(c4$method == "KARST", B_KARST, B_ALFAK), rate_use = c4$use, x_is = X_TRUE,
    multiple = c4$true, fit_multiple = c4$fitm, forecast_multiple = c4$fcm, value = c4$est, lo = c4$low, hi = c4$high,
    interval = "95% bootstrap over simulations (2,000 draws, seed 20261125)", n = c4$n, n_what = "inputs (paired)",
    independent_units = paste(c4$sims, "simulations"),
    derivation = ifelse(c4$method == "KARST", "computed here from frozen rows; equals q2.tsv", "computed here from frozen rows"),
    source = src(FR, "sim_rows.tsv"))
for (m in c("KARST", "alfak-dev")) for (u in c("forecast only at the true rate", "fit and forecast at the true rate")) {
  add(panel = "C4", dataset = "alfak's ABM simulator, the paper's varied-rate set (ABM_varyMisseg, lambda 0.8), Salehi-sized time points",
      true_rate_known = TRUE, true_multiple = 1, target = "held-out forecast, daughter time point",
      measure = "W1 of the forecast against the same method fitted and forecast at 5e-5 (median paired ratio)", better = "lower",
      design = "2 time points of Salehi size, windows w2, w4, w8, minobs 10; deterministic forecast on list E",
      method = m, build = if (m == "KARST") B_KARST else B_ALFAK, rate_use = u, x_is = X_TRUE, multiple = 1,
      fit_multiple = 1, forecast_multiple = 1, value = 1, derivation = "reference: at x1 the true rate is 5e-5 (ratio 1 by definition)",
      source = src(FR, "sim_rows.tsv"))
}

# Append the new lower true rates. Keep their source and realized number of
# independent landscapes visible because the minobs and simulation differ.
low_acc <- low_table("low_sim_summary", "paper_accuracy.tsv")
if (!is.null(low_acc)) {
  source <- file.path("scores", "wp5", "low_sim_summary", "paper_accuracy.tsv")
  methods <- c(karst = "KARST", alfak_dev = "alfak-dev")
  a <- low_acc[low_acc$depth == "1,000 cells" & low_acc$metric == "r" &
                 low_acc$fit_multiple == 1 & grepl("^P-w[248]_ends$", low_acc$design), ]
  if (nrow(a)) {
    window <- as.integer(sub("^P-w([248])_ends$", "\\1", a$design))
    add(panel = "C1", dataset = DS_C1, true_rate_known = TRUE, true_multiple = a$true_multiple,
        target = T_LR, measure = "Pearson r against the true landscape at minobs 10",
        better = "higher", design = sprintf("window of %d passages, first and last time point", window),
        method = unname(methods[a$method]), build = ifelse(a$method == "karst", B_RC, B_ALFAK),
        rate_use = "fit at 5e-5 (no forecast)", x_is = X_TRUE, multiple = a$true_multiple,
        fit_multiple = 1, value = a$median, lo = a$low, hi = a$high, interval = "10th to 90th percentile over simulations",
        n = a$scored, n_what = "landscapes scored", independent_units = paste(a$landscapes, "landscapes attempted"),
        derivation = "low-rate round result at minobs 10", source = source)
  }
  a <- low_acc[low_acc$depth == "Salehi depth" & low_acc$design == "ends pooled", ]
  if (nrow(a)) {
    add(panel = ifelse(a$metric == "r", "C2", ""), dataset = DS_C, true_rate_known = TRUE, true_multiple = a$true_multiple,
        target = T_LR, measure = paste("Landscape Pearson r at minobs 10", unname(acc_lab[a$metric])),
        better = "higher", design = "First and last time points at Salehi depth in windows of 2, 4 and 8 passages",
        method = unname(methods[a$method]), build = ifelse(a$method == "karst", B_RC, B_ALFAK),
        rate_use = ifelse(a$fit_multiple == 1, "fit at 5e-5", "fit at the true rate"), x_is = X_TRUE,
        multiple = a$true_multiple, fit_multiple = a$fit_multiple, value = a$median,
        n = a$scored, n_what = "fits with both landscapes", independent_units = paste(a$landscapes, "landscapes"),
        derivation = "low-rate round result at minobs 10", source = source)
  }
}
low_fig2d <- low_table("low_sim_summary", "paper_fig2d.tsv")
if (!is.null(low_fig2d)) {
  arms <- c(karst = "KARST", alfak_dev = "alfak-dev", truth = "true landscape (forecast at the true rate)",
            truth_fixed = "true landscape (forecast at 5e-5)", noise = "noise only (sampling noise ranks the changes)")
  a <- low_fig2d[low_fig2d$observed == "matched" & low_fig2d$depth == "Salehi depth" &
                   (low_fig2d$fit_multiple == 1 | low_fig2d$arm %in% c("karst", "alfak_dev")), ]
  m <- a$arm %in% c("karst", "alfak_dev")
  add(panel = ifelse(a$target == "nearest 15 days" & a$metric == "raw" &
                       a$arm %in% c("karst", "alfak_dev", "truth", "noise"), "C3", ""),
      dataset = DS_C, true_rate_known = TRUE, true_multiple = a$true_multiple,
      target = paste("held-out forecast", a$target), measure = paste("Fig. 2d Spearman,", a$metric),
      better = "higher", design = "Salehi depth, first and last time point, minobs 10",
      method = unname(arms[a$arm]), build = ifelse(a$arm == "karst", B_RC, ifelse(a$arm == "alfak_dev", B_ALFAK, "")),
      rate_use = ifelse(m, ifelse(a$fit_multiple == 1, "fit and forecast at 5e-5", "fit and forecast at the true rate"), ""),
      x_is = X_TRUE, multiple = a$true_multiple, fit_multiple = ifelse(m, a$fit_multiple, NA_real_),
      forecast_multiple = ifelse(m, a$fit_multiple, ifelse(a$arm == "truth", a$true_multiple, ifelse(a$arm == "truth_fixed", 1, NA_real_))),
      value = a$rho, lo = a$low, hi = a$high, interval = "95% bootstrap over landscapes",
      n = a$rows, n_what = "forecast rows", independent_units = paste(a$landscapes, "landscapes"),
      derivation = "low-rate round result at minobs 10", source = file.path("scores", "wp5", "low_sim_summary", "paper_fig2d.tsv"))
}
low_w1 <- low_table("low_sim_summary", "paper_w1_ratio.tsv")
if (!is.null(low_w1)) {
  a <- low_w1[low_w1$depth == "Salehi depth", ]
  add(panel = "C4", dataset = DS_C, true_rate_known = TRUE,
      true_multiple = a$true_multiple, target = "held-out forecast, second daughter passage",
      measure = "W1 of the forecast against the same method fitted and forecast at 5e-5 (median paired ratio)",
      better = "lower", design = "First and last time point at Salehi depth, windows w2, w4, w8, minobs 10; deterministic forecast on list E",
      method = ifelse(a$arm == "karst", "KARST", "alfak-dev"), build = ifelse(a$arm == "karst", B_RC, B_ALFAK),
      rate_use = paste(a$use, "at the true rate"), x_is = X_TRUE, multiple = a$true_multiple, fit_multiple = a$fit_multiple,
      forecast_multiple = a$true_multiple, value = a$w1_ratio, lo = a$low, hi = a$high,
      interval = "95% bootstrap over landscapes", n = a$rows, n_what = "inputs (paired)",
      independent_units = paste(a$landscapes, "landscapes"), derivation = "low-rate round result",
      source = file.path("scores", "wp5", "low_sim_summary", "paper_w1_ratio.tsv"))
}

# ================================================================ D. fitting rate against forecasting rate
q3 <- read_tsv(FR, "q3.tsv")
DS_D <- function(set) ifelse(set == "main", "alfak's ABM simulator, the paper's main set (rate 5e-5), Salehi-sized time points",
                             sprintf("alfak's ABM simulator, the paper's varied-rate set at true rate x%s, Salehi-sized time points",
                                     sub("^vM x", "", set)))
M_Q3 <- "W1 of KARST's forecast against KARST with the true rate in the same use (median paired ratio)"
q3_panel <- ifelse(q3$set == "vM x1", "D1", ifelse(q3$set == "vM x16", "D2", ""))
add(panel = q3_panel, dataset = DS_D(q3$set), true_rate_known = TRUE, true_multiple = q3$true,
    target = "held-out forecast, daughter time point", measure = M_Q3, better = "lower",
    design = "2 time points of Salehi size, windows w2, w4, w8, minobs 10; deterministic forecast on list E",
    method = "KARST", build = B_KARST, rate_use = ifelse(q3$usage == "forecast only", "forecast only (fit at x1)", "fit and forecast"),
    x_is = X_USED, multiple = q3$given, fit_multiple = ifelse(q3$usage == "forecast only", 1, q3$given),
    forecast_multiple = q3$given, value = q3$w1_ratio, n = q3$inputs, n_what = "inputs (paired)",
    derivation = "frozen value", source = src(FR, "q3.tsv"))
ref3 <- unique(q3[, c("set", "usage", "true")])
q3_low <- low_table("forecast_rate_low", "q3_low.tsv")
if (!is.null(q3_low)) {
  stopifnot(setequal(q3_low$given, c(.25, .5)))
  add(panel = ifelse(q3_low$set == "vM x1", "D1", ifelse(q3_low$set == "vM x16", "D2", "")),
      dataset = DS_D(q3_low$set), true_rate_known = TRUE, true_multiple = q3_low$true, target = "held-out forecast, daughter time point",
      measure = M_Q3, better = "lower", design = "2 time points of Salehi size, windows w2, w4, w8, minobs 10; deterministic forecast on list E",
      method = "KARST", build = B_RC, rate_use = ifelse(q3_low$usage == "forecast only", "forecast only (fit at x1)", "fit and forecast"),
      x_is = X_USED, multiple = q3_low$given, fit_multiple = ifelse(q3_low$usage == "forecast only", 1, q3_low$given),
      forecast_multiple = q3_low$given, value = q3_low$w1_ratio, n = q3_low$inputs, n_what = "inputs (paired)",
      independent_units = paste(q3_low$simulations, "simulations"), derivation = "low-rate round result",
      source = file.path("scores", "wp5", "forecast_rate_low", "q3_low.tsv"))
}
add(panel = ifelse(ref3$set == "vM x1", "D1", ifelse(ref3$set == "vM x16", "D2", "")), dataset = DS_D(ref3$set),
    true_rate_known = TRUE, true_multiple = ref3$true, target = "held-out forecast, daughter time point", measure = M_Q3,
    better = "lower", design = "2 time points of Salehi size, windows w2, w4, w8, minobs 10; deterministic forecast on list E",
    method = "KARST", build = B_KARST, rate_use = ifelse(ref3$usage == "forecast only", "forecast only (fit at x1)", "fit and forecast"),
    x_is = X_USED, multiple = ref3$true, fit_multiple = ifelse(ref3$usage == "forecast only", 1, ref3$true),
    forecast_multiple = ref3$true, value = 1, derivation = "reference: the true rate (ratio 1 by definition)", source = src(FR, "q3.tsv"))

S <- read_tsv(FR, "salehi_rows.tsv")
arm_info <- function(a) {
  if (a == "alfak_g1") return(c(method = "alfak-dev", use = "fit and forecast", f = 1, g = 1))
  if (grepl("^mix", a)) return(c(method = "KARST", use = "mixture", f = NA, g = NA))
  f <- as.numeric(sub("^f(\\d+)_g\\d+$", "\\1", a)); g <- as.numeric(sub("^f\\d+_g(\\d+)$", "\\1", a))
  c(method = "KARST", use = if (f == g) "fit and forecast" else "forecast only (fit at x1)", f = f, g = g)
}
med <- stats::aggregate(cbind(angle, w1) ~ arm, S, stats::median)
nd <- stats::aggregate(angle ~ arm, S, length)
med$n <- nd$angle[match(med$arm, nd$arm)]
info <- as.data.frame(do.call(rbind, lapply(med$arm, arm_info)), stringsAsFactors = FALSE)
med <- cbind(med, info)
med <- med[med$use != "mixture", ]
# check against the study's report (medians over the 41 daughters, one decimal for the angle, two for W1)
rep_chk <- data.frame(arm = c("f1_g1", "f1_g8", "f1_g16", "f8_g8", "f32_g32", "f64_g64", "alfak_g1"),
                      angle = c(88.6, 89.0, 89.6, 80.8, 74.2, 52.8, 68.2), w1 = c(1.46, 1.61, 1.65, 1.47, 1.40, 1.40, 1.67))
mm <- med[match(rep_chk$arm, med$arm), ]
if (any(abs(round(mm$angle, 1) - rep_chk$angle) > 1e-9) || any(abs(round(mm$w1, 2) - rep_chk$w1) > 1e-9) || any(mm$n != 41)) {
  stop("D3/D4: the 41-daughter medians do not match the forecast-rate report")
}
cat("D3/D4 check: medians equal the forecast-rate report for 7 arms (41 daughters each)\n")
# f1_g1 is both "forecast only" and "fit and forecast" at x1
med <- rbind(med, transform(med[med$arm == "f1_g1", ], use = "forecast only (fit at x1)"))
med$f <- as.numeric(med$f); med$g <- as.numeric(med$g)
med$x <- ifelse(med$use == "forecast only (fit at x1)", med$g, med$f)
DS_D3 <- "Salehi (real data): 41 daughter passages forecast from the full parent (34 windows)"
for (meas in c("angle", "w1")) {
  add(panel = if (meas == "angle") "D3" else "D4", dataset = DS_D3, true_rate_known = FALSE,
      target = "held-out forecast, daughter passage",
      measure = if (meas == "angle") "angle between forecast and observed change (degrees), median over daughters" else
        "W1 of the forecast from the observed daughter, median over daughters",
      better = "lower", design = "2 time points (window ends); deterministic forecast on list E",
      method = med$method, build = ifelse(med$method == "KARST", B_KARST, B_ALFAK), rate_use = med$use, x_is = X_USED,
      multiple = med$x, fit_multiple = med$f, forecast_multiple = med$g, value = med[[meas]], n = med$n,
      n_what = "daughter passages", independent_units = "34 windows of Salehi lines",
      derivation = "computed here from frozen rows; checked against the study's report", source = src(FR, "salehi_rows.tsv"))
}

salehi_low <- low_table("forecast_rate_low", "salehi_summary_low.tsv")
if (!is.null(salehi_low)) {
  stopifnot(setequal(salehi_low$multiple, c(.25, .5)))
  forecast_only <- salehi_low$arm == "forecast_only"
  for (meas in c("angle", "w1")) {
    add(panel = if (meas == "angle") "D3" else "D4", dataset = DS_D3, true_rate_known = FALSE,
        target = "held-out forecast, daughter passage",
        measure = if (meas == "angle") "angle between forecast and observed change (degrees), median over daughters" else
          "W1 of the forecast from the observed daughter, median over daughters",
        better = "lower", design = "2 time points (window ends); deterministic forecast on list E", method = "KARST", build = B_RC,
        rate_use = ifelse(forecast_only, "forecast only (fit at x1)", "fit and forecast"),
        x_is = X_USED, multiple = salehi_low$multiple, fit_multiple = ifelse(forecast_only, 1, salehi_low$multiple),
        forecast_multiple = salehi_low$multiple, value = salehi_low[[meas]], n = salehi_low[[paste0("n_", meas)]],
        n_what = "daughter passages scored", independent_units = paste(salehi_low$windows, "windows"),
        derivation = "low-rate round result", source = file.path("scores", "wp5", "forecast_rate_low", "salehi_summary_low.tsv"))
  }
}

# ---------------------------------------------------------------- write the table
res <- do.call(rbind, out)
res <- res[order(res$panel == "", res$panel, res$dataset, res$measure, res$design, res$method, res$rate_use, res$multiple), ]
utils::write.table(res, file.path(TAB, "rate_sensitivity.tsv"), sep = "\t", quote = FALSE, row.names = FALSE, na = "")
cat(sprintf("rate_sensitivity.tsv: %d rows (%d in figure panels)\n", nrow(res), sum(res$panel != "")))

# ---------------------------------------------------------------- input check against MANIFEST.tsv
pat <- tempfile(fileext = ".txt")
writeLines(inputs, pat)
man <- system2("grep", c("-F", "-f", shQuote(pat), shQuote(file.path(RC_HOME, "MANIFEST.tsv"))), stdout = TRUE)
unlink(pat)
man <- do.call(rbind, strsplit(man, "\t", fixed = TRUE))
man_sha <- stats::setNames(man[, 3], man[, 1])
sha <- vapply(inputs, function(p) sub(" .*$", "", system2("shasum", c("-a", "256", shQuote(file.path(RC_HOME, p))), stdout = TRUE)), "")
inp <- data.frame(path = inputs, sha256 = unname(sha), manifest_sha256 = unname(man_sha[inputs]), stringsAsFactors = FALSE)
inp$match <- !is.na(inp$manifest_sha256) & inp$sha256 == inp$manifest_sha256
utils::write.table(inp, file.path(TAB, "rate_sensitivity_inputs.tsv"), sep = "\t", quote = FALSE, row.names = FALSE, na = "")
if (!all(inp$match)) stop("Inputs that differ from MANIFEST.tsv: ", paste(inp$path[!inp$match], collapse = ", "))
cat(sprintf("inputs: %d files, all equal to the freeze's MANIFEST.tsv\n", nrow(inp)))
if (length(new_inputs)) {
  new_sha <- vapply(file.path(ROUND_HOME, new_inputs), function(p) {
    sub(" .*$", "", system2("shasum", c("-a", "256", shQuote(p)), stdout = TRUE))
  }, "")
  utils::write.table(data.frame(path = new_inputs, sha256 = unname(new_sha)),
                     file.path(TAB, "rate_sensitivity_low_inputs.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
}

# ================================================================ figure
FONT <- "Helvetica"
INK <- "#0b0b0b"; INK2 <- "#52514e"; GRID <- "#e1e0d9"; AXIS <- "#c3c2b7"; REF <- "#898781"
COL <- c(KARST = "#eb6834", `alfak-dev` = "#2a78d6", `true landscape` = "#0b0b0b", reference = REF)
theme_set(theme_classic(base_size = 8, base_family = FONT) %+replace% theme(
  axis.line = element_line(colour = AXIS, linewidth = 0.4), axis.ticks = element_line(colour = AXIS, linewidth = 0.4),
  axis.text = element_text(colour = INK2, size = 6.5), axis.title = element_text(colour = INK, size = 7),
  panel.grid.major.y = element_line(colour = GRID, linewidth = 0.3),
  plot.title = element_text(colour = INK, face = "bold", size = 8, hjust = 0, margin = margin(0, 0, 2, 0)),
  plot.subtitle = element_text(colour = INK2, size = 6.3, hjust = 0, lineheight = 1.05, margin = margin(0, 0, 4, 0)),
  legend.position = "bottom", legend.justification = "left", legend.title = element_blank(),
  legend.text = element_text(colour = INK2, size = 6.3), legend.key.width = unit(16, "pt"),
  legend.key.height = unit(7, "pt"), legend.margin = margin(0, 0, 0, 0), legend.box.margin = margin(-4, 0, 0, 0),
  plot.margin = margin(4, 8, 4, 4)))

mult_lab <- function(x) paste0("×", x)
P <- function(id) res[res$panel == id, ]
col_key <- function(m) ifelse(m %in% c("KARST", "alfak-dev"), m, ifelse(grepl("^true landscape", m), "true landscape", "reference"))

# One panel: lines by colour (method) and linetype (lt), on a log2 x axis.
panel_plot <- function(d, lt, lt_values, title, subtitle, ylab, xlab, xbreaks = MULT, true_x = NA,
                       yref = NULL, ylog = FALSE, errorbars = FALSE, ybreaks = waiver(),
                       lt_breaks = names(lt_values)) {
  d$col <- factor(col_key(d$method), levels = names(COL))
  d$lt <- factor(lt, levels = names(lt_values))
  d <- d[order(d$multiple), ]
  pd <- if (errorbars) position_dodge(width = 0.18) else position_identity()
  p <- ggplot(d, aes(multiple, value, colour = col, linetype = lt, group = interaction(col, lt)))
  if (!is.null(yref)) p <- p + geom_hline(yintercept = yref, colour = AXIS, linewidth = 0.5)
  # the true rate, where known: a dashed vertical line and "(true)" under its axis label
  xlabels <- mult_lab(xbreaks)
  if (!is.finite(true_x) || true_x != 1) {
    p <- p + geom_vline(xintercept = 1, colour = REF, linewidth = 0.36, linetype = "13")
    xlabels <- ifelse(xbreaks == 1, paste0(xlabels, "\n(default)"), xlabels)
  }
  if (is.finite(true_x)) {
    p <- p + geom_vline(xintercept = true_x, colour = REF, linewidth = 0.4, linetype = "22")
    xlabels <- ifelse(xbreaks == true_x, paste0(xlabels, "\n(true)"), xlabels)
  }
  if (errorbars) p <- p + geom_errorbar(aes(ymin = lo, ymax = hi), width = 0, linewidth = 0.35, position = pd, linetype = 1,
                                        na.rm = TRUE, show.legend = FALSE)
  p <- p + geom_line(linewidth = 0.6, position = pd) + geom_point(size = 1.1, position = pd, show.legend = FALSE) +
    scale_colour_manual(values = COL, guide = "none", drop = FALSE) +
    scale_linetype_manual(values = lt_values, breaks = lt_breaks, drop = TRUE) +
    scale_x_continuous(trans = "log2", breaks = xbreaks, labels = xlabels) +
    labs(title = title, subtitle = subtitle, x = xlab, y = ylab) +
    guides(linetype = guide_legend(nrow = min(2L, length(intersect(lt_breaks, unique(lt)))), byrow = TRUE,
                                   override.aes = list(colour = INK2)))
  if (length(intersect(lt_breaks, unique(lt))) < 2) p <- p + guides(linetype = "none")
  if (ylog) p <- p + scale_y_continuous(trans = "log2", breaks = ybreaks) else p <- p + scale_y_continuous(breaks = ybreaks)
  p
}
XU <- "rate used (multiple of 5e-5)"
XT <- "true rate of the simulation (multiple of 5e-5)"
LT_DES <- c(`2 time points` = "solid", `all time points` = "22")
des_of <- function(x) ifelse(grepl("^2 time points", x), "2 time points", "all time points")

# ---- A: Salehi
d <- P("A1")
A1 <- panel_plot(d, des_of(d$design), LT_DES, "A1  Fig. 2c, every forecast both made",
                 "Paired median angle. See the table for counts by rate.\nLower is better. True rate unknown.",
                 "median angle (degrees)", XU)
d <- P("A2")
A2 <- panel_plot(d, des_of(d$design), LT_DES, "A2  Fig. 2c, paper's rule",
                 "Median of lineage-type medians, each method's\nCV-selected fits. Lower is better. True rate unknown.",
                 "median angle (degrees)", XU)
d <- P("A3")
A3 <- panel_plot(d, des_of(d$design), LT_DES, "A3  Fig. 2d, every forecast both made",
                 "Raw Spearman. All-time-point fits cover 3–10 passages.\nGrey shows noise alone. Higher is better.",
                 "Spearman ρ", XU)
d <- P("A4")
A4 <- panel_plot(d, des_of(d$design), LT_DES, "A4  Fig. 2d, paper's rule",
                 "Spearman, each method's CV-selected fits.\nHigher is better. True rate unknown.", "Spearman ρ", XU)

# ---- B: own benchmark
B_SUB <- "Core designs, distance 1, 500 landscapes."
d <- P("B1")
B1 <- panel_plot(d, rep("x", nrow(d)), c(x = "solid"), "B1  Error ratio",
                 paste(B_SUB, "\nRMSE / no fitness differences (line at 1). Lower is better."),
                 "error ratio (log scale)", XU, true_x = 1, yref = 1, ylog = TRUE, ybreaks = c(0.5, 1, 2, 4))
d <- P("B2")
B2 <- panel_plot(d, rep("x", nrow(d)), c(x = "solid"), "B2  Bias of the fitness values",
                 paste(B_SUB, "\nMean (prediction − truth). Closer to 0 is better."),
                 "bias (prediction − truth)", XU, true_x = 1, yref = 0)
d <- P("B3")
B3 <- panel_plot(d, rep("x", nrow(d)), c(x = "solid"), "B3  Direction of one-copy changes",
                 paste(B_SUB, "\nShare right (ties 1/2); chance 0.5. Higher is better."),
                 "direction accuracy", XU, true_x = 1, yref = 0.5)
d <- P("B4")
B4 <- panel_plot(d, rep("x", nrow(d)), c(x = "solid"), "B4  Rank correlation with the truth",
                 paste(B_SUB, "\nSpearman. Higher is better."), "Spearman ρ", XU, true_x = 1, yref = 0)

# ---- C: varied-rate simulations (x = true rate)
XC <- c(0.25, 0.5, 1, 2, 4, 8, 16)
d <- P("C1")
LT_W <- c(`window of 8 passages` = "solid", `window of 4 passages` = "42", `window of 2 passages` = "12")
C1 <- panel_plot(d, sub(", first and last time point$", "", d$design), LT_W, "C1  Landscape recovery, 1,000 cells",
                 "Supp. Fig. 3 design. Median Pearson r across\nsimulations, first and last time point, fit at 5e-5.",
                 "Pearson r", XT, xbreaks = XC)
d <- P("C2")
LT_FIT <- c(`fit at 5e-5` = "solid", `fit at the true rate` = "22")
C2 <- panel_plot(d, d$rate_use, LT_FIT, "C2  Landscape recovery, Salehi-sized",
                 "Median Pearson r across fits. Rates below ×1 use\nminobs 10. Frozen results use minobs 5, 10 and 20.", "Pearson r", XT, xbreaks = XC)
d <- P("C3")
lt3 <- ifelse(d$method %in% c("KARST", "alfak-dev"), d$rate_use, "fit and forecast at 5e-5")
lt3[!d$method %in% c("KARST", "alfak-dev")] <- "true landscape / noise only"
LT_FF <- c(`fit and forecast at 5e-5` = "solid", `fit and forecast at the true rate` = "22", `true landscape / noise only` = "solid")
C3 <- panel_plot(d, lt3, LT_FF, lt_breaks = names(LT_FF)[1:2], title = "C3  Fig. 2d, Salehi-sized", subtitle =
                 "Raw Spearman, daughter about 15 days ahead. The\nminobs settings follow C2. Grey shows noise alone.",
                 "Spearman ρ", XT, xbreaks = XC, yref = 0)
d <- P("C4")
LT_USE <- c(`fit and forecast at the true rate` = "solid", `forecast only at the true rate` = "22")
C4 <- panel_plot(d, d$rate_use, LT_USE, "C4  Forecast distance, true rate given",
                 "W1 against the same method at 5e-5 (median\npaired ratio, 95% interval). Below 1 is better.",
                 "W1 ratio", XT, xbreaks = XC, yref = 1, errorbars = TRUE)

# ---- D: fitting rate against forecasting rate
LT_D <- c(`fit and forecast` = "solid", `forecast only (fit at x1)` = "22")
d <- P("D1")
D1 <- panel_plot(d, d$rate_use, LT_D, "D1  Rate given wrongly: true rate ×1",
                 "Varied-rate set at ×1, 75 inputs; KARST only (alfak-dev not\nrun). W1 against the true rate, same use. Below 1 is better.",
                 "W1 ratio", XU, xbreaks = XC, true_x = 1, yref = 1)
d <- P("D2")
D2 <- panel_plot(d, d$rate_use, LT_D, "D2  Rate given wrongly: true rate ×16",
                 "Varied-rate set at ×16, 58 inputs; KARST only (alfak-dev not\nrun). W1 against the true rate, same use. Below 1 is better.",
                 "W1 ratio", XU, xbreaks = XC, true_x = 16, yref = 1)
d <- P("D3")
D3 <- panel_plot(d, d$rate_use, LT_D, "D3  Salehi daughters: direction",
                 "41 daughters forecast from the full parent; median\nangle. Lower is better. alfak-dev at ×1 only.",
                 "median angle (degrees)", XU)
d <- P("D4")
D4 <- panel_plot(d, d$rate_use, LT_D, "D4  Salehi daughters: distance",
                 "41 daughters; median W1 of the forecast from the\nobserved daughter. Lower is better. alfak-dev at ×1 only.",
                 "median W1", XU)

# ---- assembly
legend_grob <- local({
  ld <- data.frame(x = c(1, 2), y = 1, k = factor(rep(names(COL), each = 2), levels = names(COL)))
  lp <- ggplot(ld, aes(x, y, colour = k)) + geom_line(linewidth = 0.8) + geom_point(size = 1.4) +
    scale_colour_manual(values = COL, name = NULL,
                        labels = c("KARST", "alfak-dev (alfakR f93b2d2)", "true landscape (simulations)",
                                   "baseline: noise alone, no fitness differences, chance, or 1")) +
    theme(legend.position = "top", legend.justification = "left", legend.text = element_text(size = 7.5, colour = INK))
  g <- ggplotGrob(lp)
  boxes <- g$grobs[grepl("guide-box", g$layout$name)]
  boxes[[which(!vapply(boxes, inherits, logical(1), "zeroGrob"))[1]]]
})
row_head <- function(txt) wrap_elements(full = grid::textGrob(txt, x = grid::unit(4, "pt"), hjust = 0,
                                                             gp = grid::gpar(fontfamily = FONT, fontsize = 9, fontface = "bold", col = INK)))
fig <- wrap_elements(full = legend_grob) /
  row_head("A  Salehi (real data; true rate unknown). Both methods fitted and forecast at the same multiple.") / (A1 | A2 | A3 | A4) /
  row_head("B  KARST's ABM simulator (own benchmark; true rate ×1). Landscape recovery; both methods fitted at the multiple.") /
  (B1 | B2 | B3 | B4) /
  row_head("C  alfak's ABM simulator, the paper's varied-rate set (λ 0.8). The x axis is the true rate of the simulation.") /
  (C1 | C2 | C3 | C4) /
  row_head("D  The rate used for fitting against the rate used for forecasting (forecast-rate study; deterministic forecast on list E).") /
  (D1 | D2 | D3 | D4) +
  plot_layout(heights = c(0.07, 0.1, 1, 0.1, 1, 0.1, 1, 0.1, 1)) +
  plot_annotation(
    title = "Sensitivity of KARST and alfak-dev to the missegregation rate",
    subtitle = paste0("Principle: ", PRINCIPLE, "\nRate = missegregation probability per chromosome copy and per cell division; ×k = k × 5e-5 (the default of both methods). No panel selects a rate."),
    caption = "Point estimates, counts and source paths are in tables/wp5/rate_sensitivity.tsv. Frozen inputs are verified against MANIFEST.tsv. Script wp5_rate/10_sensitivity.R.",
    theme = theme(plot.title = element_text(face = "bold", size = 11, colour = INK, family = FONT),
                  plot.subtitle = element_text(size = 8, colour = INK2, family = FONT, lineheight = 1.1),
                  plot.caption = element_text(size = 6.5, colour = INK2, family = FONT, hjust = 0)))

W <- 15; H <- 17
# patchwork 1.3.1 with ggplot2 4.x warns "annotation$theme is not a valid theme"
# although the annotation theme is applied; only that warning is muffled.
print_fig <- function() withCallingHandlers(print(fig), warning = function(w) {
  if (grepl("annotation\\$theme is not a valid theme", conditionMessage(w))) invokeRestart("muffleWarning")
})
grDevices::cairo_pdf(file.path(FIG, "rate_sensitivity.pdf"), width = W, height = H, family = FONT)
print_fig()
invisible(grDevices::dev.off())
ragg::agg_png(file.path(FIG, "rate_sensitivity.png"), width = W, height = H, units = "in", res = 150, background = "white")
print_fig()
invisible(grDevices::dev.off())
cat("figure: figures/wp5/rate_sensitivity.pdf and .png\n")
