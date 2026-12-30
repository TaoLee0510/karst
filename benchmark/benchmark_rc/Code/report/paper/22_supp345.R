# Supp. Fig. 3 and 5 of the paper (ABM simulations).
#   3   Pearson r of inferred and true fitness by missegregation rate
#       (ABM_varyMisseg, both methods given the simulated rate); boxplots with
#       every simulation as a point, one panel per number of time points.
#   5a  ECDF of the forecast angle by CV sign, horizon 1 and 10 passages,
#       with the null of random directions in 22 dimensions.
#   5b  share of forecasts beating the no-evolution baseline by passage, per
#       metric, CV score > 0 (main) and <= 0 (second figure).
# Recomputed from the per-fit tables with the benchmark's code and checked
# against the frozen analysis tables. KARST's and alfak's CV scores are each
# computed against their own targets; within a method they flag accuracy as
# the paper tests, across methods the scores are not comparable.
#
# Comp report: copied from Ver11's code/paper/22_supp345.R. Change: Supp. Fig. 3
# gains two rows from Ver11's B3 (results/rate/b3_fit_accuracy.tsv, read only):
# the same varyMisseg simulations refitted at Salehi cell numbers, first and
# last time point of the window, both methods given the true rate, and both
# fitted at the default 5e-5 whatever the true rate; minobs 10 as in the top
# row, so every point is one simulation. Supp. Fig. 5 is unchanged.
# Ver6: Supp. Fig. 4 is dropped from the report (its figures, tables and facts
# with it); how the CV sign relates to accuracy is in code/paper/23_cv_sign_accuracy.R.
# Ver4 renumbering: 3B = performance analysis (C1-C5 -> B1-B5), 3C = computational
# performance, 3D = KARST's methods, 3E = why KARST is behind (B0-B8 -> E0-E8).
source(file.path(Sys.getenv("COMP_ROOT", "."), "code", "lib", "common.R"))
source(file.path(comp_root, "code", "lib", "paper_bench.R"))
source(file.path(comp_root, "code", "lib", "sankey.R"))
suppressPackageStartupMessages(library(patchwork))
clip <- function(x) pmax(-1, x)
q3 <- function(x) stats::quantile(x, c(0.1, 0.5, 0.9), na.rm = TRUE, names = FALSE)
samples_lab <- function(w) factor(sprintf("%d samples", w), sprintf("%d samples", c(2, 4, 8)))

## Supp. Fig. 3 ----------------------------------------------------------------
mis <- label_abm_fits(read_rc_rds(PAPER_ROUND, "tables", "misseg_dfl.Rds"))
inputs <- read_rc_rds(PAPER_ROUND, "tables", "abm_inputs.Rds")
excluded <- paper_code$not_analysable_keys(inputs, c("source", "sim_id", "design"))
mis <- mis[!input_key(mis$source, mis$sim_id, mis$design) %in% excluded, ]
mis$r[!is.finite(mis$r)] <- NA
s3 <- do.call(rbind, lapply(split(mis, mis[c("fit", "window", "pmis")], drop = TRUE), function(x) {
  q <- round(q3(x$r), 4)
  data.frame(fit = as.character(x$fit[1]), window = x$window[1], pmis = x$pmis[1], r_q10 = q[1], r_median = q[2], r_q90 = q[3], n = nrow(x))
}))
fr3 <- read_rc_tsv(PAPER_ROUND, "analysis", "abm", "supp3_misseg_pearson.tsv")
check_against(s3, fr3, c("fit", "window", "pmis"), c("r_q10", "r_median", "r_q90", "n"), tol = 1e-9, what = "Supp. Fig. 3")
mis$arm <- fit_arm(mis$fit); mis$tp <- fit_design(mis$fit)
s3$arm <- fit_arm(s3$fit); s3$tp <- fit_design(s3$fit)
save_table(s3, "supp3_misseg_pearson", "paper")
m3 <- mis[mis$tp == "all" & mis$arm %in% c("KARST", "alfak"), ]
m3$arm <- factor(m3$arm, ARM_LEVELS)
m3$rate <- factor(format(m3$pmis, scientific = TRUE), format(sort(unique(m3$pmis)), scientific = TRUE))
m3$samples <- samples_lab(m3$window)
# Rows 2-3: Ver11's B3 fits (Salehi cell numbers, first and last time point).
b3 <- utils::read.delim(v11_path("results", "rate", "b3_fit_accuracy.tsv"), stringsAsFactors = FALSE)
# minobs 10 only, as the top row (the paper's varyMisseg fits are at minobs 10):
# one point per simulation in every row.
stopifnot(all(as.character(m3$minobs) == "10"))
b3 <- b3[is.finite(b3$r) & b3$min_obs == 10, ]
ROWS <- c("1,000 cells, every time point;\ngiven the true rate (the paper)",
          "Salehi cell numbers, first and last;\ngiven the true rate",
          "Salehi cell numbers, first and last;\nfitted at 5e-05 (the default)")
rows <- rbind(
  data.frame(row = ROWS[1], arm = as.character(m3$arm), window = m3$window, pmis = m3$pmis, r = m3$r),
  data.frame(row = ifelse(b3$arm == "true", ROWS[2], ROWS[3]), arm = b3$method,
             window = as.integer(sub("^w(\\d+)_ends$", "\\1", b3$design)), pmis = b3$pmis, r = b3$r))
rows$row <- factor(rows$row, ROWS)
rows$arm <- factor(rows$arm, ARM_LEVELS)
rows$rate <- factor(format(rows$pmis, scientific = TRUE), format(sort(unique(m3$pmis)), scientific = TRUE))
rows$samples <- factor(sprintf("window of %d samples", rows$window), sprintf("window of %d samples", c(2, 4, 8)))
p3 <- ggplot(rows, aes(rate, r, colour = arm, fill = arm)) +
  geom_hline(yintercept = 0, colour = AXIS, linewidth = 0.3) +
  geom_boxplot(position = position_dodge(width = 0.8), width = 0.65, alpha = 0.18, outlier.shape = NA, linewidth = 0.4) +
  geom_point(position = position_jitterdodge(jitter.width = 0.18, dodge.width = 0.8, seed = 1), size = 0.55, alpha = 0.5) +
  facet_grid(row ~ samples) +
  scale_colour_manual(values = COL, labels = ARM_LABELS, name = NULL) +
  scale_fill_manual(values = COL, labels = ARM_LABELS, name = NULL) +
  coord_cartesian(ylim = c(-0.6, 1)) +
  labs(x = "true missegregation rate of the simulation (per chromosome copy per division)",
       y = "Pearson r (true vs inferred fitness)",
       title = "Supp. Fig. 3: robustness of fitness inference to the missegregation rate",
       subtitle = paste0("alfak's ABM simulator, varied missegregation, λ = 0.8, 25 simulations per rate (5e-05 to 8e-04 in every panel), minobs 10. Boxes: quartiles; ",
                         "points: simulations.\nTop row: the paper's design. Rows 2–3: the same simulations at Salehi cell ",
                         "numbers (3E, E3; simulations behind complete rows only).")) +
  theme(legend.position = "top", legend.justification = "left", axis.text.x = element_text(angle = 35, hjust = 1, size = 6.8),
        strip.text.y = element_text(angle = 0, size = 7, hjust = 0))
save_fig(p3, "supp3_misseg_pearson", "paper", width = 10, height = 6.6)
s3x <- do.call(rbind, lapply(split(rows, rows[c("row", "arm", "window", "pmis")], drop = TRUE), function(x)
  data.frame(row = x$row[1], arm = x$arm[1], window = x$window[1], pmis = x$pmis[1], n = nrow(x),
             r_median = stats::median(x$r))))
save_table(s3x, "supp3_rows", "paper")
med3 <- function(rw, arm, win, pm) {
  x <- s3x[s3x$row == ROWS[rw] & s3x$arm == arm & s3x$window == win & abs(s3x$pmis - pm) < 1e-12, ]
  if (nrow(x) != 1) stop("Supp. Fig. 3 fact lookup: ", rw, arm, win, pm)
  f2(x$r_median)
}
set_facts("paper_supp3_rows", list(
  c_s3_true_w2_8e4_ks = med3(2, "KARST", 2, 8e-4), c_s3_true_w2_8e4_ak = med3(2, "alfak", 2, 8e-4),
  c_s3_fix_w2_8e4_ks = med3(3, "KARST", 2, 8e-4), c_s3_fix_w2_8e4_ak = med3(3, "alfak", 2, 8e-4),
  c_s3_fix_w8_8e4_ks = med3(3, "KARST", 8, 8e-4), c_s3_fix_w8_8e4_ak = med3(3, "alfak", 8, 8e-4),
  c_s3_fix_w4_8e4_ks = med3(3, "KARST", 4, 8e-4), c_s3_fix_w4_8e4_ak = med3(3, "alfak", 4, 8e-4),
  c_s3_fix_w2_4e4_ks = med3(3, "KARST", 2, 4e-4), c_s3_fix_w2_4e4_ak = med3(3, "alfak", 2, 4e-4),
  c_s3_fix_w2_5e5_ks = med3(3, "KARST", 2, 5e-5), c_s3_fix_w2_5e5_ak = med3(3, "alfak", 2, 5e-5),
  c_s3_fix_w8_2e4_ks = med3(3, "KARST", 8, 2e-4), c_s3_fix_w8_2e4_ak = med3(3, "alfak", 8, 2e-4),
  c_s3_main_w8_8e4_ks = med3(1, "KARST", 8, 8e-4), c_s3_main_w8_8e4_ak = med3(1, "alfak", 8, 8e-4)))

## Supp. Fig. 5 ----------------------------------------------------------------
dfp <- abm_forecasts()
sel <- select_by_cv(dfp[is.finite(dfp$Rxv), ], c("fit", "sim_id", "window"), "minobs", "Rxv")
ang <- sel[sel$metric == "euclidean" & sel$passage %in% c(1, 10), ]
s5a <- do.call(rbind, lapply(split(ang, ang[c("fit", "window", "passage", "pos_xv")], drop = TRUE), function(x) {
  q <- round(q3(x$angle), 4)
  data.frame(fit = as.character(x$fit[1]), window = x$window[1], passage = x$passage[1], pos_xv = x$pos_xv[1],
             angle_q10 = q[1], angle_median = q[2], angle_q90 = q[3], n = nrow(x))
}))
fr5a <- read_rc_tsv(PAPER_ROUND, "analysis", "abm", "supp5a_angle_selected.tsv"); fr5a$pos_xv <- as.logical(fr5a$pos_xv)
check_against(s5a, fr5a, c("fit", "window", "passage", "pos_xv"), c("angle_q10", "angle_median", "angle_q90", "n"),
              tol = 1e-9, what = "Supp. Fig. 5a")
s5a$arm <- fit_arm(s5a$fit); s5a$tp <- fit_design(s5a$fit)
save_table(s5a, "supp5a_angle_selected", "paper")
N <- 22; a <- 0:180
dens <- function(t) sin(t)^(N - 2) / stats::integrate(function(t) sin(t)^(N - 2), 0, pi)$value
null <- data.frame(angle = a, cdf = vapply(a * pi / 180, function(t) stats::integrate(dens, 0, t)$value, numeric(1)))
d5a <- ang[ang$tp == "all" & ang$arm %in% ARM_LEVELS, ]
d5a$arm <- factor(d5a$arm, ARM_LEVELS); d5a$samples <- samples_lab(d5a$window)
d5a$cv <- factor(ifelse(d5a$pos_xv, "CV > 0", "CV ≤ 0"), c("CV > 0", "CV ≤ 0"))
d5a$row <- factor(paste("passage", d5a$passage), c("passage 1", "passage 10"))
p5a <- ggplot(d5a, aes(angle, colour = arm, linetype = cv)) +
  geom_line(data = null, aes(angle, cdf), inherit.aes = FALSE, colour = INK, linetype = "22", linewidth = 0.4) +
  stat_ecdf(linewidth = 0.55, pad = FALSE) +
  facet_grid(row ~ samples) +
  scale_colour_manual(values = COL, labels = ARM_LABELS, name = NULL) +
  scale_linetype_manual(values = c("CV > 0" = "solid", "CV ≤ 0" = "13"), name = NULL) +
  labs(x = "angle metric (degrees)", y = "cumulative fraction",
       title = "Supp. Fig. 5a: direction of the forecasts (angle between forecast and true change)",
       subtitle = "Black dashed: random directions in 22 dimensions. Left-shifted is better. Fits chosen by best CV score.") +
  theme(legend.position = "top", legend.justification = "left")
save_fig(p5a, "supp5a_angle", "paper", width = 8.6, height = 5)

s5b <- do.call(rbind, lapply(split(sel, sel[c("fit", "window", "metric", "passage", "pos_xv")], drop = TRUE), function(x)
  data.frame(fit = as.character(x$fit[1]), window = x$window[1], metric = x$metric[1], passage = x$passage[1],
             xv_pos = x$pos_xv[1], n = nrow(x), fwin = round(mean(x$win, na.rm = TRUE), 3))))
fr5b <- read_rc_tsv(PAPER_ROUND, "analysis", "abm", "supp5b_beat_baseline_selected.tsv"); fr5b$xv_pos <- as.logical(fr5b$xv_pos)
check_against(s5b, fr5b, c("fit", "window", "metric", "passage", "xv_pos"), c("n", "fwin"), tol = 1e-9, what = "Supp. Fig. 5b")
s5b$arm <- fit_arm(s5b$fit); s5b$tp <- fit_design(s5b$fit)
save_table(s5b, "supp5b_beat_baseline_selected", "paper")
plot_5b <- function(pos, title) {
  d <- s5b[s5b$tp == "all" & s5b$arm %in% ARM_LEVELS & s5b$xv_pos == pos, ]
  d$arm <- factor(d$arm, ARM_LEVELS); d$samples <- samples_lab(d$window)
  ggplot(d, aes(passage, fwin, colour = arm, linetype = arm)) +
    geom_hline(yintercept = 0.5, linetype = 2, colour = "#d62728", linewidth = 0.4) +
    geom_line(linewidth = 0.6) +
    facet_grid(samples ~ metric) +
    scale_colour_manual(values = COL, labels = ARM_LABELS, name = NULL) +
    scale_linetype_manual(values = c(KARST = "solid", alfak = "solid", paper = "22"), labels = ARM_LABELS, name = NULL) +
    scale_y_continuous(limits = c(0, 1)) +
    labs(x = "passage number (forecast horizon)", y = "beat baseline (share of simulations)", title = title,
         subtitle = "Fits chosen by best CV score; every λ pooled. Red dashed: half.") +
    theme(legend.position = "top", legend.justification = "left")
}
save_fig(plot_5b(TRUE, "Supp. Fig. 5b: forecasts beating the no-evolution baseline, fits with CV score > 0"),
         "supp5b_beat_baseline_cvpos", "paper", width = 8.6, height = 5.6)
save_fig(plot_5b(FALSE, "Supp. Fig. 5b: forecasts beating the no-evolution baseline, fits with CV score ≤ 0"),
         "supp5b_beat_baseline_cvneg", "paper", width = 8.6, height = 5.6)

## facts ----------------------------------------------------------------------
med3 <- function(arm, win, rate) {
  x <- s3$r_median[s3$arm == arm & s3$tp == "all" & s3$window == win & abs(s3$pmis - rate) < 1e-12]
  if (length(x) != 1) stop("fact s3"); f2(x)
}
facts <- list()
for (win in c(2, 4, 8)) for (rate in c(5e-5, 8e-4)) for (arm in c("KARST", "alfak"))
  facts[[sprintf("p_s3_r_%s_w%d_%s", tolower(arm), win, ifelse(rate == 5e-5, "5e5", "8e4"))]] <- med3(arm, win, rate)
for (arm in ARM_LEVELS) for (win in c(2, 4, 8)) {
  y <- s5a[s5a$arm == arm & s5a$tp == "all" & s5a$window == win & s5a$passage == 10 & s5a$pos_xv, ]
  facts[[sprintf("p_s5a_angle10_%s_w%d", tolower(arm), win)]] <- f1(y$angle_median)
}
set_facts("paper_supp345", facts)
finish_script()
