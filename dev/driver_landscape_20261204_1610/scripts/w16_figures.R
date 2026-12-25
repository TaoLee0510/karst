# W1.6: step-1 figures, drawn from the TSV tables of results/step1/analysis/ only.
#   Rscript scripts/w16_figures.R
# Writes report/figures/fig1..fig8 (PDF and PNG) and report/figures/CAPTIONS.md.
# Intervals: the decision table's landscape-bootstrap intervals for KARST default,
# driver known and their difference; for alfak (and M3/M5 pooled values) a percentile
# bootstrap of the median over landscapes in this script (B = 2000, seed 20261205).
suppressMessages(library(ggplot2))
study <- normalizePath(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), ".."))
adir <- function(set) file.path(study, "results", "step1", "analysis", set)
fdir <- file.path(study, "report", "figures")
dir.create(fdir, showWarnings = FALSE, recursive = TRUE)
rd <- function(set, f) utils::read.delim(file.path(adir(set), paste0(f, ".tsv")), stringsAsFactors = FALSE, na.strings = c("NA", ""))

eff_lab <- c(A1 = "x1.1", A2 = "x1.3", A3 = "x2")
tim_lab <- c(a = "timing a", b = "timing b")
meth_lab <- c(karst_default = "KARST default", karst_known = "KARST driver known", alfak = "alfak")
meth_col <- c("KARST default" = "#1b6ca8", "KARST driver known" = "#d55e00", "alfak" = "#4d4d4d")
primary <- c("A1", "A2", "A3")
set.seed(20261205)
boot_med <- function(v, B = 2000) {
  v <- v[is.finite(v)]
  if (!length(v)) return(c(NA, NA, NA, 0))
  b <- replicate(B, stats::median(sample(v, length(v), replace = TRUE)))
  c(stats::median(v), stats::quantile(b, c(0.025, 0.975), names = FALSE), length(v))
}
pool <- function(df, by, col = "value") {
  keys <- unique(df[by])
  out <- lapply(seq_len(nrow(keys)), function(i) {
    sel <- Reduce(`&`, lapply(by, function(b) df[[b]] == keys[[b]][i]))
    r <- boot_med(df[[col]][sel])
    cbind(keys[i, , drop = FALSE], median = r[1], lo = r[2], hi = r[3], n = r[4])
  })
  do.call(rbind, out)
}
save_fig <- function(p, name, w, h) {
  ggsave(file.path(fdir, paste0(name, ".pdf")), p, width = w, height = h)
  ggsave(file.path(fdir, paste0(name, ".png")), p, width = w, height = h, dpi = 150)
}
th <- theme_bw(base_size = 9) + theme(strip.background = element_rect(fill = "grey92"), legend.position = "bottom")
captions <- character()
add_cap <- function(title, text) captions <<- c(captions, paste0("## ", title, "\n\n", text, "\n"))

# per-landscape M1 of a primary test, from the dataset-level m1 table (mean over the test's data sets)
test_values <- function(set, version = "all") {
  m1 <- rd(set, "m1")
  m1 <- m1[m1$role == "driver" & m1$arm %in% primary & m1$version == version, ]
  pa <- m1[m1$depth_label == "main" & m1$timepoint_label %in% c("T15", "T50", "T85") & m1$visibility_c1 == "visible", ]
  pb <- m1[m1$depth_label == "sparse" & m1$timepoint_label == "T50", ]
  pa$test <- "P-A"; pb$test <- "P-B"
  d <- rbind(pa, pb)
  d <- d[is.finite(d$value), ]
  agg <- stats::aggregate(value ~ timing + arm + test + method + landscape_id, d, mean)
  agg$method <- factor(meth_lab[agg$method], levels = meth_lab)
  agg$effect <- factor(eff_lab[agg$arm], levels = eff_lab)
  agg$timing <- factor(tim_lab[agg$timing], levels = tim_lab)
  agg
}
ylim1 <- c(-1, 2.5)
fig1 <- function(set, name, label) {
  v <- test_values(set)
  s <- pool(transform(v, key = paste(timing, effect, test, method)), c("timing", "effect", "test", "method"))
  # intervals for the KARST fits come from the decision table (same landscapes)
  dt <- rd(set, "decision_table"); dt <- dt[dt$analysis == "main", ]
  for (i in seq_len(nrow(dt))) {
    for (mm in c("KARST default", "KARST driver known")) {
      pre <- if (mm == "KARST default") "def_all" else "known_all"
      j <- s$timing == tim_lab[[dt$timing[i]]] & s$effect == eff_lab[[dt$arm[i]]] & s$test == dt$test[i] & s$method == mm
      if (any(j) && is.finite(dt[[paste0(pre, "_median")]][i])) {
        s$median[j] <- dt[[paste0(pre, "_median")]][i]; s$lo[j] <- dt[[paste0(pre, "_ci_low")]][i]; s$hi[j] <- dt[[paste0(pre, "_ci_high")]][i]
      }
    }
  }
  n_clip <- sum(v$value < ylim1[1] | v$value > ylim1[2])
  p <- ggplot(v, aes(method, value, colour = method)) +
    geom_hline(yintercept = 0.70, linetype = "dashed", colour = "grey40") + geom_hline(yintercept = 0.85, linetype = "dotted", colour = "grey40") +
    geom_hline(yintercept = 0, colour = "grey70", linewidth = 0.3) +
    geom_jitter(width = 0.15, height = 0, size = 0.9, alpha = 0.55) +
    geom_pointrange(data = s, aes(y = median, ymin = lo, ymax = hi), colour = "black", size = 0.35, linewidth = 0.5) +
    facet_grid(timing + test ~ effect) + coord_cartesian(ylim = ylim1) +
    scale_colour_manual(values = meth_col) +
    labs(x = NULL, y = "M1_all (recovered favoured step / true)", colour = NULL, title = label) +
    th + theme(axis.text.x = element_blank(), axis.ticks.x = element_blank())
  save_fig(p, name, 8, 8.5)
  list(n = nrow(v), nland = tapply(v$landscape_id, list(v$timing, v$effect, v$test), function(x) length(unique(x))), clip = n_clip)
}
r1 <- fig1("main", "fig1_M1_all_primary", "M1_all per primary test (main set)")
add_cap("Figure 1. M1_all per primary test (fig1_M1_all_primary)",
  sprintf("One point per landscape (mean over the test's data sets; P-A: main depth, time points T15/T50/T85, c1 visible; P-B: sparse depth, T50), for KARST default, KARST driver known and alfak, in the same panel. Panels: timing (a, b) x test (P-A, P-B) in rows, effect (x1.1, x1.3, x2) in columns. Black marker and bar: pooled median over landscapes and its 95%% landscape-bootstrap interval (KARST default and driver known: the decision table's; alfak: percentile bootstrap in w16_figures.R). Dashed line 0.70, dotted line 0.85. The vertical axis is cut to [-1, 2.5]; %d of %d points lie outside and are not shown. Source: results/step1/analysis/main/m1.tsv (points) and decision_table.tsv (intervals). Data sets with failed fits have no value.", r1$clip, r1$n))

# ---- figure 2: paired gain
{
  dl <- rd("main", "decision_landscapes"); dl <- dl[dl$analysis == "main" & is.finite(dl$diff_all), ]
  dt <- rd("main", "decision_table"); dt <- dt[dt$analysis == "main", ]
  dl$effect <- factor(eff_lab[dl$arm], levels = eff_lab); dl$timing <- factor(tim_lab[dl$timing], levels = tim_lab)
  dt$effect <- factor(eff_lab[dt$arm], levels = eff_lab); dt$timing <- factor(tim_lab[dt$timing], levels = tim_lab)
  p <- ggplot(dl, aes(effect, diff_all)) +
    geom_hline(yintercept = 0, colour = "grey40") +
    geom_jitter(width = 0.12, height = 0, size = 1, alpha = 0.55, colour = meth_col[["KARST driver known"]]) +
    geom_pointrange(data = dt, aes(y = diff_all_median, ymin = diff_all_ci_low, ymax = diff_all_ci_high), size = 0.35, linewidth = 0.5) +
    facet_grid(timing ~ test) + labs(x = "Effect", y = "Paired gain: M1_all(driver known) - M1_all(default)") + th
  save_fig(p, "fig2_paired_gain", 6.5, 5)
  add_cap("Figure 2. Paired gain, driver known minus default (fig2_paired_gain)",
    sprintf("Per landscape, M1_all of the driver-known fit minus M1_all of the default fit on the same data sets (orange points, n = %d landscape values over the 12 cells), the pooled median and 95%% landscape-bootstrap interval (black), line at 0. Panels: timing (rows) and primary test (columns); x: effect. Source: results/step1/analysis/main/decision_landscapes.tsv and decision_table.tsv (analysis = main).", nrow(dl)))
}

# ---- figure 3: M1_obs against M1_unobs
{
  dl <- rd("main", "decision_landscapes"); dl <- dl[dl$analysis == "main" & is.finite(dl$def_obs) & is.finite(dl$def_unobs), ]
  dl$effect <- factor(eff_lab[dl$arm], levels = eff_lab); dl$timing <- factor(tim_lab[dl$timing], levels = tim_lab)
  dt <- rd("main", "decision_table"); dt <- dt[dt$analysis == "main", ]
  dt$effect <- factor(eff_lab[dt$arm], levels = eff_lab); dt$timing <- factor(tim_lab[dt$timing], levels = tim_lab)
  dt <- dt[is.finite(dt$def_obs_median) & is.finite(dt$def_unobs_median), ]
  p <- ggplot(dl, aes(def_obs, def_unobs)) +
    geom_abline(slope = 1, intercept = 0, colour = "grey50") +
    geom_point(size = 1, alpha = 0.6, colour = meth_col[["KARST default"]]) +
    geom_point(data = dt, aes(def_obs_median, def_unobs_median), shape = 4, size = 2.5, stroke = 1) +
    facet_grid(timing + test ~ effect) +
    labs(x = "M1_obs (both ends observed)", y = "M1_unobs (one end observed)") + th
  save_fig(p, "fig3_M1_obs_unobs", 8, 8.5)
  add_cap("Figure 3. M1_obs against M1_unobs, KARST default (fig3_M1_obs_unobs)",
    sprintf("One point per landscape (n = %d across the 12 cells; landscapes without both values are absent), KARST default only. Cross: the cell's pooled medians. Diagonal: equal. Panels as in Figure 1. Source: results/step1/analysis/main/decision_landscapes.tsv (def_obs, def_unobs) and decision_table.tsv.", nrow(dl)))
}

# ---- figure 4: M3
{
  m3 <- rd("main", "m3"); m3 <- m3[m3$role == "driver" & m3$arm %in% primary & m3$depth_label == "main" &
    m3$timepoint_label %in% c("T15", "T50", "T85") & m3$visibility_c1 == "visible", ]
  long <- rbind(data.frame(m3[c("landscape_id", "timing", "arm", "method")], part = "trend", value = m3$m3_trend),
                data.frame(m3[c("landscape_id", "timing", "arm", "method")], part = "residual", value = m3$m3_residual))
  long <- long[is.finite(long$value), ]
  agg <- stats::aggregate(value ~ landscape_id + timing + arm + method + part, long, mean)
  agg$method <- factor(meth_lab[agg$method], levels = meth_lab)
  agg$effect <- factor(eff_lab[agg$arm], levels = eff_lab); agg$timing <- factor(tim_lab[agg$timing], levels = tim_lab)
  agg$part <- factor(agg$part, levels = c("trend", "residual"))
  s <- pool(agg, c("timing", "effect", "method", "part"))
  p <- ggplot(agg, aes(effect, value, colour = method)) +
    geom_hline(yintercept = 0, colour = "grey70") +
    geom_point(position = position_jitterdodge(jitter.width = 0.1, dodge.width = 0.6), size = 0.9, alpha = 0.5) +
    geom_pointrange(data = s, aes(y = median, ymin = lo, ymax = hi, group = method), colour = "black", size = 0.3,
                    position = position_dodge(width = 0.6), show.legend = FALSE) +
    facet_grid(part ~ timing, scales = "free_y") + scale_colour_manual(values = meth_col, drop = TRUE) +
    labs(x = "Effect", y = "Part of the recovered favoured step (M3, in units of the true step)", colour = NULL) + th
  save_fig(p, "fig4_M3_trend_residual", 7.5, 6)
  add_cap("Figure 4. Trend and residual parts of the recovered favoured step (fig4_M3_trend_residual)",
    sprintf("M3_trend and M3_residual (they add to M1 on the fitted domain) per landscape (mean over the P-A data sets: main depth, T15/T50/T85, c1 visible), for KARST default and driver known; alfak has no trend/residual split. n = %d landscape values. Black: pooled median and 95%% landscape-bootstrap interval (percentile bootstrap in w16_figures.R). Panels: part (rows) and timing (columns); x: effect; colour: method. Source: results/step1/analysis/main/m3.tsv.", nrow(agg)))
}

# ---- figure 5: M1 against interval class and c1 fraction class
{
  sl <- rd("main", "summaries_landscapes"); ss <- rd("main", "summaries")
  mk <- function(qty, cls, lab) {
    a <- sl[sl$quantity == qty & sl$version == "all" & sl$arm %in% primary & sl$depth_label == "main" & sl$method %in% c("karst_default", "karst_known") & is.finite(sl$value), ]
    b <- ss[ss$quantity == qty & ss$version == "all" & ss$arm %in% primary & ss$depth_label == "main" & ss$method %in% c("karst_default", "karst_known"), ]
    for (d in c("a", "b")) NULL
    a$method <- factor(meth_lab[a$method], levels = meth_lab); b$method <- factor(meth_lab[b$method], levels = meth_lab)
    a$effect <- factor(eff_lab[a$arm], levels = eff_lab); b$effect <- factor(eff_lab[b$arm], levels = eff_lab)
    a$timing <- factor(tim_lab[a$timing], levels = tim_lab); b$timing <- factor(tim_lab[b$timing], levels = tim_lab)
    a$cls <- a[[cls]]; b$cls <- b[[cls]]
    lv <- if (cls == "interval_class") c("<=3", "4-14", "15-60", ">60") else c("<0.1%", "0.1-1%", ">=1%")
    a$cls <- factor(a$cls, levels = lv); b$cls <- factor(b$cls, levels = lv)
    a <- a[!is.na(a$cls), ]; b <- b[!is.na(b$cls), ]
    clip <- sum(a$value < ylim1[1] | a$value > ylim1[2])
    p <- ggplot(a, aes(cls, value, colour = method)) +
      geom_hline(yintercept = 0, colour = "grey60", linewidth = 0.3) + geom_hline(yintercept = 0.70, linetype = "dashed", colour = "grey60", linewidth = 0.3) + geom_hline(yintercept = 0.85, linetype = "dotted", colour = "grey60", linewidth = 0.3) +
      geom_point(position = position_jitterdodge(jitter.width = 0.12, dodge.width = 0.6), size = 0.7, alpha = 0.45) +
      geom_pointrange(data = b, aes(y = median, ymin = ci_low, ymax = ci_high, group = method), colour = "black", size = 0.25,
                      position = position_dodge(width = 0.6), show.legend = FALSE) +
      facet_grid(timing ~ effect) + coord_cartesian(ylim = ylim1) + scale_colour_manual(values = meth_col, drop = TRUE) +
      labs(x = lab, y = "M1_all", colour = NULL) + th
    list(p = p, n = nrow(a), clip = clip)
  }
  f5a <- mk("M1 by interval class (exploratory)", "interval_class", "Interval between the two time points (days; exploratory classes)")
  f5b <- mk("M1 by c1 fraction at t0 (exploratory)", "t0_fraction_class_c1", "Fraction of c1 at the first time point (exploratory classes)")
  save_fig(f5a$p, "fig5a_M1_by_interval", 8, 5); save_fig(f5b$p, "fig5b_M1_by_c1_fraction", 8, 5)
  add_cap("Figure 5a. M1_all by interval length (fig5a_M1_by_interval)",
    sprintf("Per landscape and class M1_all (main depth only, so one black marker per class and method; the sparse-depth rows of the table are not drawn; one arm per panel: A1 = x1.1, A2 = x1.3, A3 = x2; all time points of the arm and timing in the class) for KARST default and driver known, n = %d points (%d outside the axis range [-1, 2.5], not shown). Black: class median and 95%% landscape-bootstrap interval as written in the table. Panels: timing (rows) and effect (columns). Classes are exploratory (<=3, 4-14, 15-60, >60 days). Source: results/step1/analysis/main/summaries_landscapes.tsv and summaries.tsv (quantity 'M1 by interval class (exploratory)', version all).", f5a$n, f5a$clip))
  add_cap("Figure 5b. M1_all by c1's fraction at the first time point (fig5b_M1_by_c1_fraction)",
    sprintf("As Figure 5a (arms A1, A2, A3 only, main depth only), with classes of c1's fraction at the first time point (<0.1%%, 0.1-1%%, >=1%%; exploratory), n = %d points (%d outside the axis range, not shown). Source: summaries_landscapes.tsv and summaries.tsv (quantity 'M1 by c1 fraction at t0 (exploratory)', version all).", f5b$n, f5b$clip))
}

# ---- figure 6: M5
{
  m5 <- rd("main", "m5"); m5 <- m5[m5$role == "driver" & m5$arm %in% primary & m5$depth_label == "main" &
    m5$timepoint_label %in% c("T15", "T50", "T85") & m5$visibility_c1 == "visible" & m5$rates != "karst_known", ]
  m5$abs_fav_error_c1 <- abs(m5$fav_error_c1)
  rl <- c(truth = "truth", equal = "equal rates", karst_default = "KARST default", karst_default_aligned = "KARST default, level-aligned",
          alfak = "alfak", alfak_aligned = "alfak, level-aligned")
  long <- rbind(data.frame(m5[c("landscape_id", "timing", "arm", "rates")], measure = "W1 (forecast vs truth)", value = m5$w1),
                data.frame(m5[c("landscape_id", "timing", "arm", "rates")], measure = "|favoured-fraction error| of c1", value = m5$abs_fav_error_c1))
  long <- long[is.finite(long$value) & long$rates %in% names(rl), ]
  agg <- stats::aggregate(value ~ landscape_id + timing + arm + rates + measure, long, mean)
  agg$rates <- factor(rl[agg$rates], levels = rl)
  agg$measure <- factor(agg$measure, levels = c("W1 (forecast vs truth)", "|favoured-fraction error| of c1"))
  agg$effect <- factor(eff_lab[agg$arm], levels = eff_lab); agg$timing <- factor(tim_lab[agg$timing], levels = tim_lab)
  s <- pool(agg, c("timing", "effect", "rates", "measure"))
  cols <- c("truth" = "#009e73", "equal rates" = "#999999", "KARST default" = "#1b6ca8", "KARST default, level-aligned" = "#7fb3d5",
            "alfak" = "#4d4d4d", "alfak, level-aligned" = "#a9a9a9")
  p <- ggplot(agg, aes(effect, value, colour = rates)) +
    geom_point(position = position_jitterdodge(jitter.width = 0.08, dodge.width = 0.8), size = 0.7, alpha = 0.4) +
    geom_pointrange(data = s, aes(y = median, ymin = lo, ymax = hi, group = rates), colour = "black", size = 0.22,
                    position = position_dodge(width = 0.8), show.legend = FALSE) +
    facet_grid(measure ~ timing, scales = "free_y") + scale_colour_manual(values = cols) +
    labs(x = "Effect", y = NULL, colour = "Rates used in the forecast") + th + guides(colour = guide_legend(nrow = 2))
  save_fig(p, "fig6_M5", 9, 7)
  add_cap("Figure 6. M5 forecast: W1 and the driver's favoured-fraction error (fig6_M5)",
    sprintf("Per landscape (mean over the P-A data sets: main depth, T15/T50/T85, c1 visible), the forecast's Wasserstein-1 distance to the truth (W1, top row) and the absolute error of c1's favoured fraction (bottom row), for forecasts run with the true rates (reference), equal rates (reference), KARST default and alfak (raw and level-aligned; report-only rows). The driver-known fit is not drawn (its M5 rows are tagged 'not interpreted'). n = %d landscape values. Black: pooled median and 95%% percentile-bootstrap interval over landscapes. Panels: measure (rows), timing (columns); x: effect. Source: results/step1/analysis/main/m5.tsv.", nrow(agg)))
}

# ---- figure 7: code-0 sensitivity
{
  lab <- c(main = "all fits", code0_sensitivity = "code-0 fits only")
  dl <- rd("main", "decision_landscapes"); dl <- dl[dl$arm %in% primary, ]
  dt <- rd("main", "decision_table"); dt <- dt[dt$arm %in% primary, ]
  dl$set_ <- factor(lab[dl$analysis], levels = lab); dt$set_ <- factor(lab[dt$analysis], levels = lab)
  mk <- function(df, pre, ci) {
    d <- df[c("timing", "arm", "test", "set_", if (ci) paste0(pre, c("_median", "_ci_low", "_ci_high")) else pre, if (!ci) "landscape_id")]
    names(d)[5:(if (ci) 7 else 5)] <- if (ci) c("median", "lo", "hi") else "value"
    d$method <- if (pre == "def_all") "KARST default" else "KARST driver known"; d
  }
  pts <- rbind(mk(dl, "def_all", FALSE), mk(dl, "known_all", FALSE)); pts <- pts[is.finite(pts$value), ]
  sm <- rbind(mk(dt, "def_all", TRUE), mk(dt, "known_all", TRUE)); sm <- sm[is.finite(sm$median), ]
  for (d in c("pts", "sm")) {
    x <- get(d)
    x$effect <- factor(eff_lab[x$arm], levels = eff_lab); x$timing <- factor(tim_lab[x$timing], levels = tim_lab)
    x$method <- factor(x$method, levels = meth_lab[1:2]); assign(d, x)
  }
  clip <- sum(pts$value < ylim1[1] | pts$value > ylim1[2])
  p <- ggplot(pts, aes(set_, value, colour = method)) +
    geom_hline(yintercept = 0.70, linetype = "dashed", colour = "grey40") + geom_hline(yintercept = 0.85, linetype = "dotted", colour = "grey40") +
    geom_point(position = position_jitterdodge(jitter.width = 0.12, dodge.width = 0.7), size = 0.8, alpha = 0.5) +
    geom_pointrange(data = sm, aes(y = median, ymin = lo, ymax = hi, group = method), colour = "black", size = 0.3,
                    position = position_dodge(width = 0.7), show.legend = FALSE) +
    facet_grid(timing + test ~ effect) + coord_cartesian(ylim = ylim1) + scale_colour_manual(values = meth_col, drop = TRUE) +
    labs(x = NULL, y = "M1_all", colour = NULL, title = "Code-0 sensitivity (main set)") + th +
    theme(axis.text.x = element_text(angle = 20, hjust = 1))
  save_fig(p, "fig7_code0_sensitivity", 8, 8.5)
  add_cap("Figure 7. Code-0 sensitivity (fig7_code0_sensitivity)",
    sprintf("Figure 1's KARST values with all fits beside the values on landscapes' data sets with code-0 KARST fits only (the sensitivity analysis); each panel shows both. Points: per landscape (n = %d, %d outside [-1, 2.5], not shown); black: pooled median and 95%% bootstrap interval from the decision table. alfak is not drawn (its fits have no convergence code, so the restriction does not apply to it). Panels as in Figure 1. Source: results/step1/analysis/main/decision_landscapes.tsv and decision_table.tsv (analysis = main and code0_sensitivity).", nrow(pts), clip))
}

# ---- figure 8: sens1pct
{
  if (file.exists(file.path(adir("sens1pct"), "m1.tsv"))) {
    r8 <- fig1("sens1pct", "fig8_sens1pct_M1_all", "sens1pct set (1% ceiling on c1's favoured-state fraction at day 1440; separate set, outside the verdict)")
    add_cap("Figure 8. sens1pct set, M1_all per primary test (fig8_sens1pct_M1_all)",
      sprintf("Figure 1's layout for the separate sens1pct set: data sets generated under a 1%% ceiling on c1's favoured-state fraction at day 1440 (timing a; landscapes L07, L08, L10), analysed separately, never pooled with the main set and outside the verdict (it is not a depth). One point per landscape (n = %d, %d outside [-1, 2.5], not shown); black: pooled median and interval. Only landscapes of this set are present, so cells hold few points and several are empty. Source: results/step1/analysis/sens1pct/m1.tsv and decision_table.tsv.", r8$n, r8$clip))
  } else message("sens1pct tables not found; figure 8 skipped")
}

writeLines(c("# Captions for report/figures (W1.6)", "", "All figures: English labels; time point, never sample; drawn from results/step1/analysis/<set>/*.tsv only.", "", captions),
           file.path(fdir, "CAPTIONS.md"))
cat("done\n")
