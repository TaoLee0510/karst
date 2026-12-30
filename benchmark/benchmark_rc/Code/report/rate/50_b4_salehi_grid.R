# 3B, B4: the Salehi tests with both methods at the same missegregation rate,
# 5e-5 x {1, 2, 4, 8, 16, 32, 64}, for fitting and forecasting.
#
# Reads the frozen rate grid (results_rc/part1_paper/salehi_rate_grid; x01 is
# the round itself). Figures:
#   b4_grid_angle   Fig. 2c: paired median angle without selection, and the
#                   paper's rule; values and KARST's paired advantage per rate
#   b4_grid_rho     Fig. 2d: the paper's rule, every forecast raw, and with
#                   the noise held fixed
#   b4_fig2c_ecdf   Fig. 2c in the paper's layout at each rate
#   b4_fig2d_scatter Fig. 2d in the paper's layout at each rate
#   b4_paired_scatter  KARST against alfak, one point per forecast, x1 and x64
#   b4_lines        per Salehi line: median angle against the rate (2 time points)
# Writes results/rate/b4_*.tsv, tables/rate/b4_*.tsv, facts r_b4_*.
#
# Comp report: copied from Ver11's code/rate/50_b4_salehi_grid.R. Change:
# b4_fig2d_scatter has one least-squares line per method, in the method's
# colour (fitted on every forecast of the panel, also those outside the drawn
# range). The other figures, tables and facts are unchanged.
source(file.path(Sys.getenv("COMP_ROOT", "."), "code", "lib", "common.R"))
source(file.path(comp_root, "code", "rate", "00_helpers.R"))
suppressPackageStartupMessages(library(patchwork))

paired <- read_rc_tsv(RG, "analysis", "fig2c_paired.tsv")
rule <- read_rc_tsv(RG, "analysis", "fig2c_rule.tsv")
f2d <- read_rc_tsv(RG, "analysis", "fig2d_rule.tsv")
nrho <- read_rc_tsv(RG, "analysis", "fig2d_noise_rho.tsv")
ndif <- read_rc_tsv(RG, "analysis", "fig2d_noise_differences.tsv")
fails <- read_rc_tsv(RG, "analysis", "failures.tsv")
line_best <- read_rc_tsv(RG, "analysis", "line_best.tsv")
own_best <- read_rc_tsv(RG, "analysis", "own_best.tsv")
per_line <- read_rc_tsv(RG, "analysis", "per_line_angles.tsv")
ref <- read_rc_rds(RG, "x01", "tables", "salehi_reference.Rds")

xlab_mult <- scale_x_continuous(trans = "log2", breaks = MULT, labels = mult_label(MULT))
MCOL <- METHOD_COLS

# ---------------------------------------------------------------- (i) per test
val_rows <- list(); adv_rows <- list()
addv <- function(test, design, m, karst, alfak, klo = NA, khi = NA, alo = NA, ahi = NA) {
  val_rows[[length(val_rows) + 1L]] <<- rbind(
    data.frame(test = test, design = design, multiple = m, method = "KARST", value = karst, lo = klo, hi = khi),
    data.frame(test = test, design = design, multiple = m, method = "alfak", value = alfak, lo = alo, hi = ahi))
}
adda <- function(test, design, m, adv, lo, hi) {
  adv_rows[[length(adv_rows) + 1L]] <<- data.frame(test = test, design = design, multiple = m, advantage = adv, lo = lo, hi = hi)
}
T_PAIR <- "Fig. 2c, every forecast (paired)"; T_RULE <- "Fig. 2c, paper's rule"
T_D2RULE <- "Fig. 2d, paper's rule"; T_RAW <- "Fig. 2d, every forecast"; T_FIX <- "Fig. 2d, noise held fixed"
for (i in seq_len(nrow(paired))) {
  x <- paired[i, ]
  addv(T_PAIR, x$design, x$multiple, x$angle_karst, x$angle_alfak); adda(T_PAIR, x$design, x$multiple, x$diff, x$lo, x$hi)
}
for (i in seq_len(nrow(rule))) {
  x <- rule[i, ]
  addv(T_RULE, x$design, x$multiple, x$angle_karst, x$angle_alfak); adda(T_RULE, x$design, x$multiple, x$diff, x$lo, x$hi)
}
for (i in seq_len(nrow(f2d))) {
  x <- f2d[i, ]
  addv(T_D2RULE, x$design, x$multiple, x$rho_karst, x$rho_alfak); adda(T_D2RULE, x$design, x$multiple, x$diff, x$lo, x$hi)
}
sub_of <- c(`2 time points` = "every trajectory", `all time points` = "3-10 passages")
for (g in DESIGNS) for (m in MULT) for (ms in c("raw", "noise held fixed")) {
  k <- nrho[nrho$multiple == m & nrho$group == g & nrho$subset == sub_of[[g]] & nrho$arm == "karst" & nrho$measure == ms, ]
  a <- nrho[nrho$multiple == m & nrho$group == g & nrho$subset == sub_of[[g]] & nrho$arm == "alfak" & nrho$measure == ms, ]
  d <- ndif[ndif$multiple == m & ndif$group == g & ndif$subset == sub_of[[g]] & ndif$arm == "karst" & ndif$measure == ms, ]
  if (!nrow(k) || !nrow(a) || !nrow(d)) next
  tt <- if (ms == "raw") T_RAW else T_FIX
  addv(tt, g, m, k$rho, a$rho, k$lo, k$hi, a$lo, a$hi); adda(tt, g, m, d$difference_from_alfak, d$lo, d$hi)
}
vals <- do.call(rbind, val_rows); advs <- do.call(rbind, adv_rows)
advs$significant <- advs$lo > 0 | advs$hi < 0
save_table(vals, "b4_values", "rate"); save_table(advs, "b4_advantage", "rate")

grid_fig <- function(tests, ylab_val, ylab_adv, title, subtitle, unit = "") {
  v <- vals[vals$test %in% tests, ]; a <- advs[advs$test %in% tests, ]
  v$col <- factor(paste(v$test, v$design, sep = "\n"), levels = as.vector(t(outer(tests, DESIGNS, paste, sep = "\n"))))
  a$col <- factor(paste(a$test, a$design, sep = "\n"), levels = levels(v$col))
  v$method <- factor(v$method, levels = c("KARST", "alfak"))
  p1 <- ggplot(v, aes(multiple, value, colour = method)) +
    geom_ribbon(aes(ymin = lo, ymax = hi, fill = method), colour = NA, alpha = 0.12, na.rm = TRUE) +
    geom_line(linewidth = 0.7) + geom_point(size = 1.9) +
    facet_wrap(~col, nrow = 1) + xlab_mult +
    scale_colour_manual(values = MCOL, name = NULL) + scale_fill_manual(values = MCOL, guide = "none") +
    labs(x = NULL, y = ylab_val, title = title, subtitle = subtitle) +
    theme(legend.position = "top", legend.justification = "left", axis.text.x = element_text(size = 6.5),
          strip.text = element_text(size = 7.5))
  p2 <- ggplot(a, aes(multiple, advantage)) +
    geom_hline(yintercept = 0, colour = AXIS, linewidth = 0.5) +
    geom_errorbar(aes(ymin = lo, ymax = hi), width = 0, colour = INK2, linewidth = 0.5) +
    geom_point(aes(shape = significant), size = 2, colour = INK, fill = "white") +
    scale_shape_manual(values = c(`TRUE` = 16, `FALSE` = 21), labels = c(`TRUE` = "interval excludes 0", `FALSE` = "interval includes 0"), name = NULL) +
    facet_wrap(~col, nrow = 1) + xlab_mult +
    labs(x = "missegregation rate (multiple of 5e-5), both methods, fit and forecast", y = ylab_adv) +
    theme(legend.position = "bottom", legend.justification = "left", axis.text.x = element_text(size = 6.5),
          strip.text = element_blank(), strip.background = element_blank())
  p1 / p2 + plot_layout(heights = c(1.4, 1))
}
fa <- grid_fig(c(T_PAIR, T_RULE), "median angle (degrees)", "KARST's advantage\n(alfak − KARST, degrees)",
               "Fig. 2c at each rate: direction of the forecast change (lower angle is better)",
               "Every forecast: paired median over forecasts both methods made (bootstrap over Salehi lines).\nPaper's rule: median of lineage-type medians, each method on its own selected fits (bootstrap over lines).")
save_fig(fa, "b4_grid_angle", "rate", width = 9.5, height = 5.6)
fb <- grid_fig(c(T_D2RULE, T_RAW, T_FIX), "Spearman ρ", "KARST's advantage\n(KARST − alfak)",
               "Fig. 2d at each rate: ranking of the size of the change (higher ρ is better)",
               "Paper's rule: each method on its own selected fits (bootstrap over lines). Every forecast: all trajectories both methods forecast\n(all time points: 3–10 passages), raw and with the sampling noise held fixed (bootstrap over lineage types). Ribbons: 95% intervals.")
save_fig(fb, "b4_grid_rho", "rate", width = 10, height = 5.8)

# ---------------------------------------------------------------- (ii) paper layout per rate
fit_k <- function(g) paste("KARST", g); fit_a <- function(g) paste("alfak dev2@f93b2d2", g)
ecdf_rows <- list(); scat_rows <- list(); dists <- list()
for (m in MULT) {
  se <- read_rc_rds(RG, mult_dir(m), "analysis", "salehi", "sel_eval.Rds")
  se$fit <- as.character(se$fit)
  for (g in DESIGNS) {
    for (meth in c("KARST", "alfak")) {
      f <- if (meth == "KARST") fit_k(g) else fit_a(g)
      e <- se[se$fit == f & se$metric == "euclidean" & is.finite(se$angle), ]
      if (nrow(e)) ecdf_rows[[length(ecdf_rows) + 1L]] <- data.frame(multiple = m, design = g, method = meth, angle = e$angle, type = e$type)
      w <- se[se$fit == f & se$metric == "wasserstein" & is.finite(se$base) & is.finite(se$pred0), ]
      if (nrow(w)) {
        scat_rows[[length(scat_rows) + 1L]] <- data.frame(multiple = m, design = g, method = meth, observed = w$base, predicted = w$pred0)
        dists[[length(dists) + 1L]] <- data.frame(multiple = m, design = g, method = meth, n = nrow(w),
                                                  rho = stats::cor(w$base, w$pred0, method = "spearman"),
                                                  median_ratio = stats::median(w$pred0 / w$base))
      }
    }
  }
}
ntypes <- stats::aggregate(type ~ multiple + design + method, do.call(rbind, ecdf_rows), function(v) length(unique(v[!is.na(v)])))
ecd <- do.call(rbind, ecdf_rows); sct <- do.call(rbind, scat_rows); dists <- do.call(rbind, dists)
# The Spearman of the selected rows must equal the frozen paper-rule table.
chk <- merge(dists, rbind(data.frame(multiple = f2d$multiple, design = f2d$design, method = "KARST", frozen = f2d$rho_karst),
                          data.frame(multiple = f2d$multiple, design = f2d$design, method = "alfak", frozen = f2d$rho_alfak)))
if (max(abs(chk$rho - chk$frozen)) > 1e-9) stop("Fig. 2d rho from sel_eval differs from fig2d_rule.tsv")
save_table(dists, "b4_fig2d_rows", "rate")
ecd$method <- factor(ecd$method, levels = c("KARST", "alfak")); sct$method <- factor(sct$method, levels = c("KARST", "alfak"))
ecd$rate <- factor(mult_label(ecd$multiple), levels = mult_label(MULT)); sct$rate <- factor(mult_label(sct$multiple), levels = mult_label(MULT))
theta <- seq(0, 180, by = 1)
dens <- sin(theta * pi / 180)^(22 - 2)
null_cdf <- data.frame(angle = theta, cdf = cumsum(dens) / sum(dens))
sis <- ref$sisters$value[ref$sisters$metric == "angle"]
sis_cdf <- data.frame(angle = sort(sis), cdf = seq_along(sis) / length(sis))
pe <- ggplot(ecd, aes(angle, colour = method)) +
  geom_line(data = null_cdf, aes(angle, cdf), inherit.aes = FALSE, colour = "#a3a199", linetype = 2, linewidth = 0.45) +
  geom_step(data = sis_cdf, aes(angle, cdf), inherit.aes = FALSE, colour = "#6f8f74", linewidth = 0.45) +
  stat_ecdf(linewidth = 0.6) +
  facet_grid(design ~ rate) +
  scale_colour_manual(values = MCOL, name = NULL) +
  scale_x_continuous(breaks = c(0, 90, 180)) +
  labs(x = "angle between forecast and observed change (degrees)", y = "cumulative fraction",
       title = "Fig. 2c in the paper's layout at each rate (the paper's rule)",
       subtitle = "Grey dashed: random directions in 22 dimensions (theoretical); green: forked sister passages (the paper's reference, independent of the rate).") +
  theme(legend.position = "top", legend.justification = "left", axis.text = element_text(size = 6.5))
save_fig(pe, "b4_fig2c_ecdf", "rate", width = 10, height = 4.6)
lab <- dists; lab$rate <- factor(mult_label(lab$multiple), levels = mult_label(MULT))
lab$method <- factor(lab$method, levels = c("KARST", "alfak"))
lab$text <- sprintf("%s ρ %s", lab$method, num(lab$rho))
lab$y <- ifelse(lab$method == "KARST", 3.6, 3.2)
ps <- ggplot(sct, aes(observed, predicted, colour = method)) +
  geom_abline(slope = 1, intercept = 0, colour = MUTED, linetype = 2, linewidth = 0.4) +
  geom_point(size = 0.9, alpha = 0.7) +
  geom_smooth(aes(group = method), method = "lm", formula = y ~ x, se = FALSE, linewidth = 0.7, fullrange = FALSE) +
  geom_text(data = lab, aes(x = 0.05, y = y, label = text), hjust = 0, size = 2.3, family = FONT, colour = INK, show.legend = FALSE) +
  facet_grid(design ~ rate) +
  scale_colour_manual(values = MCOL, name = NULL) +
  coord_cartesian(xlim = c(0, 3.2), ylim = c(0, 3.8)) +
  labs(x = "observed distance, parent → daughter (Wasserstein)", y = "predicted distance, parent → forecast",
       title = "Fig. 2d in the paper's layout at each rate (the paper's rule)",
       subtitle = "One point per selected forecast; lines: least-squares fit of each method; dashed grey: predicted = observed. ρ: Spearman of each method.") +
  theme(legend.position = "top", legend.justification = "left", axis.text = element_text(size = 6.5))
save_fig(ps, "b4_fig2d_scatter", "rate", width = 10, height = 4.8)
# Comp: the slopes of the drawn least-squares lines.
slopes <- do.call(rbind, lapply(split(sct, list(sct$method, sct$design, sct$rate), drop = TRUE), function(d)
  data.frame(method = d$method[1], design = d$design[1], rate = d$rate[1], n = nrow(d),
             slope = unname(stats::coef(stats::lm(predicted ~ observed, data = d))[2]))))
save_table(slopes, "b4_fig2d_slopes", "rate")
slope_of <- function(m, des, r) f2(slopes$slope[slopes$method == m & slopes$design == des & slopes$rate == r])
set_facts("comp_b4_slopes", list(
  c_b4_sl_ks_2_x1 = slope_of("KARST", "2 time points", "×1"), c_b4_sl_ks_2_x64 = slope_of("KARST", "2 time points", "×64"),
  c_b4_sl_ks_all_x1 = slope_of("KARST", "all time points", "×1"), c_b4_sl_ks_all_x64 = slope_of("KARST", "all time points", "×64"),
  c_b4_sl_ak_2_x1 = slope_of("alfak", "2 time points", "×1"), c_b4_sl_ak_2_x64 = slope_of("alfak", "2 time points", "×64"),
  c_b4_sl_ak_all_x1 = slope_of("alfak", "all time points", "×1"), c_b4_sl_ak_all_x64 = slope_of("alfak", "all time points", "×64"),
  c_b4_sl_ak_2_x32 = slope_of("alfak", "2 time points", "×32"), c_b4_sl_ks_2_x32 = slope_of("KARST", "2 time points", "×32"),
  c_b4_sl_ak_all_x16 = slope_of("alfak", "all time points", "×16"), c_b4_sl_ks_all_x16 = slope_of("KARST", "all time points", "×16")))

# ---------------------------------------------------------------- (iii) paired per forecast, x1 and x64
pp <- list()
for (m in c(1, 64)) {
  pf <- read_rc_rds(RG, mult_dir(m), "analysis", "salehi", "per_fit.Rds")
  pf <- pf[pf$metric == "euclidean", ]
  keys <- c("fi", "min_obs", "metric", "gap", "type", "coverage", "cov_bin", "gap_group", "sample")
  for (g in DESIGNS) {
    x <- merge(pf[pf$fit == fit_k(g), c(keys, "angle")], pf[pf$fit == fit_a(g), c(keys, "angle")], by = keys, suffixes = c("_karst", "_alfak"))
    x <- x[is.finite(x$angle_karst) & is.finite(x$angle_alfak), ]
    pp[[length(pp) + 1L]] <- data.frame(multiple = m, design = g, line = line_of(x$fi), type = x$type,
                                        angle_karst = x$angle_karst, angle_alfak = x$angle_alfak)
  }
}
pp <- do.call(rbind, pp)
pchk <- stats::aggregate(cbind(angle_karst, angle_alfak) ~ multiple + design, pp, stats::median)
pref <- merge(pchk, paired[, c("multiple", "design", "angle_karst", "angle_alfak", "pairs")], by = c("multiple", "design"), suffixes = c("", "_frozen"))
if (max(abs(pref$angle_karst - pref$angle_karst_frozen), abs(pref$angle_alfak - pref$angle_alfak_frozen)) > 1e-9)
  stop("Paired angles from per_fit.Rds differ from fig2c_paired.tsv")
save_table(pp, "b4_paired_forecasts", "rate")
pp$rate <- factor(mult_label(pp$multiple), levels = mult_label(c(1, 64)))
share <- stats::aggregate(list(below = pp$angle_karst < pp$angle_alfak), list(rate = pp$rate, design = pp$design), mean)
share$n <- as.vector(table(interaction(pp$rate, pp$design))[paste(share$rate, share$design, sep = ".")])
share$text <- sprintf("KARST smaller in %s of %d", pct(share$below), share$n)
fam_col <- c(SA609 = "#7a5195", SA535 = "#ef5675", SA532 = "#ffa600", SA1035 = "#003f5c", `p53 k.o` = "#2f9e44", `p53 w.t` = "#8d8d8d")
pq <- ggplot(pp, aes(angle_alfak, angle_karst)) +
  geom_abline(slope = 1, intercept = 0, colour = INK2, linetype = 2, linewidth = 0.4) +
  geom_point(aes(colour = type), size = 0.9, alpha = 0.7) +
  geom_text(data = share, aes(x = 2, y = 178, label = text), hjust = 0, vjust = 1, size = 2.6, family = FONT, colour = INK) +
  facet_grid(design ~ rate) +
  scale_colour_manual(values = fam_col, name = "lineage type", na.value = "#bdbdbd") +
  coord_equal(xlim = c(0, 180), ylim = c(0, 180)) +
  scale_x_continuous(breaks = c(0, 45, 90, 135, 180)) + scale_y_continuous(breaks = c(0, 45, 90, 135, 180)) +
  labs(x = "alfak: angle (degrees)", y = "KARST: angle (degrees)",
       title = "Every forecast both methods made, KARST against alfak",
       subtitle = "Below the dashed line KARST's direction is closer to the observed change.") +
  theme(legend.position = "right")
save_fig(pq, "b4_paired_scatter", "rate", width = 7.6, height = 6.6)

# ---------------------------------------------------------------- (iv) per line
pl <- per_line[per_line$design == "2 time points", ]
pl <- merge(pl, line_best[, c("line", "once", "karst_best_rate", "alfak_best_rate")], by = "line")
pl$line_lab <- sprintf("%s (n %d, %s)", pl$line, pl$n, ifelse(is.na(pl$once), "dispersion not measured", paste("once", f2(pl$once))))
ord <- unique(pl$line_lab[order(pl$once)])
pl$line_lab <- factor(pl$line_lab, levels = ord)
pll <- rbind(data.frame(pl[, c("line_lab", "multiple")], method = "KARST", angle = pl$angle_karst,
                        best = pl$multiple == pl$karst_best_rate),
             data.frame(pl[, c("line_lab", "multiple")], method = "alfak", angle = pl$angle_alfak,
                        best = pl$multiple == pl$alfak_best_rate))
pll$method <- factor(pll$method, levels = c("KARST", "alfak"))
save_table(pll, "b4_lines", "rate")
pli <- ggplot(pll, aes(multiple, angle, colour = method)) +
  geom_line(linewidth = 0.6) + geom_point(size = 1.2) +
  geom_point(data = pll[pll$best, ], shape = 21, size = 3, stroke = 0.9, fill = NA) +
  facet_wrap(~line_lab, ncol = 4) + xlab_mult +
  scale_colour_manual(values = MCOL, name = NULL) +
  labs(x = "missegregation rate (multiple of 5e-5)", y = "median angle (degrees), every forecast",
       title = "Per Salehi line: Fig. 2c angle against the rate (2 time points, no selection)",
       subtitle = "Ringed: each method's best rate for that line, chosen on the same forecasts (optimistic). Lines ordered by dispersion (share seen once).") +
  theme(legend.position = "top", legend.justification = "left", axis.text.x = element_text(size = 6, angle = 45, hjust = 1),
        strip.text = element_text(size = 7))
save_fig(pli, "b4_lines", "rate", width = 9.5, height = 7)

# ---------------------------------------------------------------- tables and facts
tab <- function(test, unit_angle) {
  a <- advs[advs$test == test, ]; v <- vals[vals$test == test, ]
  out <- do.call(rbind, lapply(seq_len(nrow(a)), function(i) {
    k <- v$value[v$method == "KARST" & v$design == a$design[i] & v$multiple == a$multiple[i]]
    al <- v$value[v$method == "alfak" & v$design == a$design[i] & v$multiple == a$multiple[i]]
    fmt <- if (unit_angle) function(x) paste0(f1(x), "°") else num
    data.frame(design = a$design[i], multiple = a$multiple[i], txt = sprintf("%s / %s", fmt(k), fmt(al)),
               adv = sprintf("%s%s (%s)", if (unit_angle) sgn(a$advantage[i], 1) else sgn(a$advantage[i]), if (unit_angle) "°" else "",
                             if (unit_angle) ci_txt(a$lo[i], a$hi[i], 1) else ci_txt(a$lo[i], a$hi[i])),
               sig = a$significant[i])
  }))
  out
}
mk_page <- function(test, unit_angle, name) {
  t <- tab(test, unit_angle)
  page <- data.frame(Rate = mult_label(MULT))
  for (g in DESIGNS) {
    x <- t[t$design == g, ]; x <- x[match(MULT, x$multiple), ]
    page[[paste0(g, ": KARST / alfak")]] <- x$txt
    page[[paste0(g, ": KARST's advantage")]] <- ifelse(x$sig, paste0(x$adv, " *"), x$adv)
  }
  save_page_table(page, name)
}
mk_page(T_PAIR, TRUE, "b4_fig2c_paired"); mk_page(T_RULE, TRUE, "b4_fig2c_rule")
mk_page(T_D2RULE, FALSE, "b4_fig2d_rule"); mk_page(T_RAW, FALSE, "b4_fig2d_raw"); mk_page(T_FIX, FALSE, "b4_fig2d_fixed")
ob <- own_best
ob_page <- data.frame(Test = ob$test, Comparison = ob$comparison, Design = ob$design,
                      `KARST (rate)` = sprintf("%s (%s)", ifelse(grepl("2c", ob$test), paste0(f1(ob$karst), "°"), f2(ob$karst)), mult_label(ob$karst_rate)),
                      `alfak (rate)` = sprintf("%s (%s)", ifelse(grepl("2c", ob$test), paste0(f1(ob$alfak), "°"), f2(ob$alfak)), mult_label(ob$alfak_rate)),
                      `KARST's advantage (95% interval)` = ifelse(grepl("2c", ob$test), sprintf("%s° (%s)", sgn(ob$diff, 1), ci_txt(ob$lo, ob$hi, 1)),
                                                                  sprintf("%s (%s)", sgn(ob$diff), ci_txt(ob$lo, ob$hi))),
                      check.names = FALSE)
save_page_table(ob_page, "b4_best_rate")
fl <- fails[fails$multiple == 1, ]
save_page_table(data.frame(Design = ifelse(fl$design == "ends", "2 time points", "all time points"), Method = fl$method,
                           `Failed fits (every rate)` = pct(fl$failed, 1), check.names = FALSE), "b4_failures")
stopifnot(all(tapply(fails$failed, paste(fails$method, fails$design), function(v) length(unique(v)) == 1)))

ct1 <- suppressWarnings(stats::cor.test(line_best$once, line_best$karst_gain, method = "spearman"))
ct2 <- suppressWarnings(stats::cor.test(line_best$once, line_best$karst_best_rate, method = "spearman"))
A <- function(test, g, m) advs[advs$test == test & advs$design == g & advs$multiple == m, ]
V <- function(test, g, m, meth) vals$value[vals$test == test & vals$design == g & vals$multiple == m & vals$method == meth]
facts <- list(
  r_b4_rule2d_2_x1_ks = f2(V(T_D2RULE, "2 time points", 1, "KARST")), r_b4_rule2d_2_x64_ks = f2(V(T_D2RULE, "2 time points", 64, "KARST")),
  r_b4_rule2d_all_x1_ks = f2(V(T_D2RULE, "all time points", 1, "KARST")), r_b4_rule2d_all_x64_ks = f2(V(T_D2RULE, "all time points", 64, "KARST")),
  r_b4_rule2d_ak_lo = f2(min(vals$value[vals$test == T_D2RULE & vals$method == "alfak"])),
  r_b4_rule2d_ak_hi = f2(max(vals$value[vals$test == T_D2RULE & vals$method == "alfak"])),
  r_b4_rule2d_2_first_ahead = mult_label(min(advs$multiple[advs$test == T_D2RULE & advs$design == "2 time points" & advs$advantage > 0])),
  r_b4_rule2d_all_first_ahead = mult_label(min(advs$multiple[advs$test == T_D2RULE & advs$design == "all time points" & advs$advantage > 0])),
  r_b4_rule2d_all_x64_adv = sgn(A(T_D2RULE, "all time points", 64)$advantage), r_b4_rule2d_all_x64_ci = ci_txt(A(T_D2RULE, "all time points", 64)$lo, A(T_D2RULE, "all time points", 64)$hi),
  r_b4_rule2d_2_x64_adv = sgn(A(T_D2RULE, "2 time points", 64)$advantage), r_b4_rule2d_2_x64_ci = ci_txt(A(T_D2RULE, "2 time points", 64)$lo, A(T_D2RULE, "2 time points", 64)$hi),
  r_b4_rule2d_sig_alfak = paste(mult_label(advs$multiple[advs$test == T_D2RULE & advs$hi < 0 & advs$design == "all time points"]), collapse = ", "),
  r_b4_rule2d_n_sig_karst = sum(advs$test == T_D2RULE & advs$lo > 0),
  r_b4_pair_2_x1_adv = sgn(A(T_PAIR, "2 time points", 1)$advantage, 1), r_b4_pair_2_x64_adv = sgn(A(T_PAIR, "2 time points", 64)$advantage, 1),
  r_b4_pair_all_x64_adv = sgn(A(T_PAIR, "all time points", 64)$advantage, 1), r_b4_pair_all_x64_ci = ci_txt(A(T_PAIR, "all time points", 64)$lo, A(T_PAIR, "all time points", 64)$hi, 1),
  r_b4_pair_n_sig = sum(advs$test == T_PAIR & advs$lo > 0),
  r_b4_pair_2_x1_ks = f1(V(T_PAIR, "2 time points", 1, "KARST")), r_b4_pair_2_x64_ks = f1(V(T_PAIR, "2 time points", 64, "KARST")),
  r_b4_pair_2_x1_ak = f1(V(T_PAIR, "2 time points", 1, "alfak")), r_b4_pair_2_x64_ak = f1(V(T_PAIR, "2 time points", 64, "alfak")),
  r_b4_pair_share_lo = pct(min(paired$karst_smaller)), r_b4_pair_share_hi = pct(max(paired$karst_smaller)),
  r_b4_rule2c_2_x1_ks = f1(V(T_RULE, "2 time points", 1, "KARST")), r_b4_rule2c_2_x1_ak = f1(V(T_RULE, "2 time points", 1, "alfak")),
  r_b4_rule2c_n_alfak_closer = sum(advs$test == T_RULE & advs$advantage < 0),
  r_b4_rule2c_n_sig = sum(advs$test == T_RULE & advs$significant),
  r_b4_rule2c_sig_where = paste(sprintf("%s, %s", mult_label(advs$multiple[advs$test == T_RULE & advs$significant]),
                                        advs$design[advs$test == T_RULE & advs$significant]), collapse = "; "),
  r_b4_rule2c_sig_adv = paste(sgn(advs$advantage[advs$test == T_RULE & advs$significant], 1), collapse = "; "),
  r_b4_rule2c_sig_ci = paste(ci_txt(advs$lo[advs$test == T_RULE & advs$significant], advs$hi[advs$test == T_RULE & advs$significant], 1), collapse = "; "),
  r_b4_types_lo = min(ntypes$type), r_b4_types_hi = max(ntypes$type),
  r_b4_rule2c_nk_x1 = rule$n_karst[rule$multiple == 1 & rule$design == "2 time points"],
  r_b4_rule2c_nk_x64 = rule$n_karst[rule$multiple == 64 & rule$design == "2 time points"],
  r_b4_raw_2_x1_ks = f2(V(T_RAW, "2 time points", 1, "KARST")), r_b4_raw_2_x1_ak = f2(V(T_RAW, "2 time points", 1, "alfak")),
  r_b4_raw_2_x32_ks = f2(V(T_RAW, "2 time points", 32, "KARST")), r_b4_raw_2_x32_ak = f2(V(T_RAW, "2 time points", 32, "alfak")),
  r_b4_raw_2_x64_ks = f2(V(T_RAW, "2 time points", 64, "KARST")), r_b4_raw_2_x64_ak = f2(V(T_RAW, "2 time points", 64, "alfak")),
  r_b4_fix_2_x64_ks = f2(V(T_FIX, "2 time points", 64, "KARST")), r_b4_fix_2_x64_ak = f2(V(T_FIX, "2 time points", 64, "alfak")),
  r_b4_fix_2_x64_adv = sgn(A(T_FIX, "2 time points", 64)$advantage), r_b4_fix_2_x64_ci = ci_txt(A(T_FIX, "2 time points", 64)$lo, A(T_FIX, "2 time points", 64)$hi),
  r_b4_raw_all_x64_ks = f2(V(T_RAW, "all time points", 64, "KARST")), r_b4_raw_all_x64_ak = f2(V(T_RAW, "all time points", 64, "alfak")),
  r_b4_nosel_n_sig = sum(advs$test %in% c(T_RAW, T_FIX) & advs$significant),
  r_b4_nosel_rows_all = nrho$rows[nrho$multiple == 1 & nrho$group == "all time points" & nrho$subset == "3-10 passages" & nrho$arm == "karst" & nrho$measure == "raw"],
  r_b4_fail_karst_2 = pct(fails$failed[fails$multiple == 1 & fails$method == "karst" & fails$design == "ends"], 1),
  r_b4_fail_alfak_2 = pct(fails$failed[fails$multiple == 1 & fails$method == "alfak" & fails$design == "ends"], 1),
  r_b4_fail_karst_all = pct(fails$failed[fails$multiple == 1 & fails$method == "karst" & fails$design == "all"], 1),
  r_b4_fail_alfak_all = pct(fails$failed[fails$multiple == 1 & fails$method == "alfak" & fails$design == "all"], 1),
  r_b4_lines = nrow(line_best), r_b4_line_gain_rho = f2(unname(ct1$estimate)), r_b4_line_gain_p = f2(ct1$p.value),
  r_b4_line_rate_rho = f2(unname(ct2$estimate)),
  r_b4_ratio_2_x1_ks = f2(dists$median_ratio[dists$multiple == 1 & dists$design == "2 time points" & dists$method == "KARST"]),
  r_b4_ratio_2_x64_ks = f2(dists$median_ratio[dists$multiple == 64 & dists$design == "2 time points" & dists$method == "KARST"]),
  r_b4_ratio_2_x1_ak = f2(dists$median_ratio[dists$multiple == 1 & dists$design == "2 time points" & dists$method == "alfak"]))
ob2 <- function(test, cmp, g, col) ob[ob$test == test & ob$comparison == cmp & ob$design == g, col]
facts$r_b4_best2d_2_ks <- f2(ob2("Fig. 2d, paper rule", "own best", "2 time points", "karst"))
facts$r_b4_best2d_2_ak <- f2(ob2("Fig. 2d, paper rule", "own best", "2 time points", "alfak"))
facts$r_b4_best2d_2_akrate <- mult_label(ob2("Fig. 2d, paper rule", "own best", "2 time points", "alfak_rate"))
facts$r_b4_best2d_2_diff <- sgn(ob2("Fig. 2d, paper rule", "own best", "2 time points", "diff"))
facts$r_b4_best2d_2_ci <- ci_txt(ob2("Fig. 2d, paper rule", "own best", "2 time points", "lo"), ob2("Fig. 2d, paper rule", "own best", "2 time points", "hi"))
set_facts_fresh("rate_b4", facts)
finish_script()
