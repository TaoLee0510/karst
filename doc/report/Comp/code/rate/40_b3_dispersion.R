# 3B, B3: is the Salehi population more dispersed than the simulations at
# 5e-5, so that the fixed rate is too low?
#
# Dispersion (share of cells in karyotypes seen once in a 300-cell draw) of the
# paper's ABM_varyMisseg simulations (true rate 5e-5 to 8e-4, lambda 0.8) and
# of the Salehi passage pairs, per line. Fig. 2d on varyMisseg at Salehi cell
# numbers with both methods fitted and forecast at 5e-5 (as on Salehi) or at
# the true rate; landscape accuracy (Pearson r with the truth) of the same fits,
# one point per fit.
# Writes figures/rate/b3_dispersion, results/rate/b3_*.tsv,
# tables/rate/b3_dispersion.tsv, tables/rate/b3_fig2d.tsv, facts r_b3_*.
#
# Comp report Ver3: copied from Ver11's code/rate/40_b3_dispersion.R. Change: wording only (the
# paper's simulations = "alfak's ABM simulator", KARST's own benchmark =
# "Sparse ABM simulator", no "benchmark"); every number is unchanged
# (code/91_check_ver11_numbers.R compares the results with Ver11's).
source(file.path(Sys.getenv("COMP_ROOT", "."), "code", "lib", "common.R"))
source(file.path(comp_root, "code", "rate", "00_helpers.R"))
suppressPackageStartupMessages(library(patchwork))

disp <- read_rc_tsv(PART4, "fig2d_misseg", "dispersion.tsv")
fd <- list(fixed = read_rc_tsv(PART4, "fig2d_misseg", "analysis", "beta_fixed", "fig2d.tsv"),
           true = read_rc_tsv(PART4, "fig2d_misseg", "analysis", "beta_true", "fig2d.tsv"))
dif <- list(fixed = read_rc_tsv(PART4, "fig2d_misseg", "analysis", "beta_fixed", "differences.tsv"),
            true = read_rc_tsv(PART4, "fig2d_misseg", "analysis", "beta_true", "differences.tsv"))
acc <- list(fixed = read_rc_tsv(PART4, "fig2d_misseg", "analysis", "beta_fixed", "accuracy.tsv"),
            true = read_rc_tsv(PART4, "fig2d_misseg", "analysis", "beta_true", "accuracy.tsv"))
sal <- read_rc_tsv(ROUND, "analysis", "fig2d_noise", "fig2d_noise.tsv")
arm_label <- c(fixed = "fitted and forecast at 5e-5 (as on Salehi)", true = "fitted and forecast at the true rate")
RATES <- c("5e-05", "1e-04", "2e-04", "4e-04", "8e-04")

# ---- per-fit landscape accuracy (rows/<sim>.Rds$fits)
# As fig2d_truth_analyse.R: only the fits behind complete rows (every arm's
# forecast present) at the daughter nearest 15 days after the parent.
arms_needed <- c("karst", "alfak", "truth", "truth_fixed")
fits <- list()
for (a in names(arm_label)) {
  folder <- rc_path(PART4, "fig2d_misseg", paste0("beta_", a), "rows")
  for (f in list.files(folder, full.names = TRUE)) {
    x <- readRDS(f)
    if (is.null(x$fits) || !nrow(x$fits)) next
    obs <- x$obs; preds <- x$preds
    key <- function(d) paste(d$design, d$min_obs, d$j)
    ok <- rep(TRUE, nrow(obs))
    for (arm in arms_needed) ok <- ok & is.finite(preds$pred[preds$arm == arm][match(key(obs), key(preds[preds$arm == arm, ]))])
    dt <- unique(obs[, c("j", "dt")])
    j15 <- dt$j[which.min(abs(dt$dt - 15))]
    used <- unique(paste(obs$design, obs$min_obs)[ok & obs$j == j15])
    fx <- x$fits[paste(x$fits$design, x$fits$min_obs) %in% used, ]
    if (!nrow(fx)) next
    fits[[length(fits) + 1L]] <- data.frame(arm = a, sim_id = fx$sim_id, pmis = fx$pmis, design = fx$design,
                                            min_obs = fx$min_obs, method = fx$method, r = fx$r)
  }
}
fits <- do.call(rbind, fits)
# beta_true holds the rates above 5e-5; at 5e-5 both arms are the same fits.
fits <- rbind(fits, transform(fits[fits$arm == "fixed" & fits$pmis == 5e-5, ], arm = "true"))
fits$rate <- factor(formatC(fits$pmis, format = "e", digits = 0), levels = c("5e-05", "1e-04", "2e-04", "4e-04", "8e-04"))
fits$method <- factor(ifelse(fits$method == "karst", "KARST", "alfak"), levels = c("KARST", "alfak"))
save_table(fits, "b3_fit_accuracy", "rate")
# Check against the frozen medians (accuracy.tsv, r).
for (a in names(arm_label)) for (rt in RATES) {
  fr <- acc[[a]][acc[[a]]$group == paste("rate", rt) & acc[[a]]$score == "r", ]
  if (!nrow(fr)) next
  mine <- fits[fits$arm == a & as.character(fits$rate) == rt, ]
  both <- merge(mine[mine$method == "KARST", ], mine[mine$method == "alfak", ],
                by = c("sim_id", "design", "min_obs"), suffixes = c("_k", "_a"))
  both <- both[is.finite(both$r_k) & is.finite(both$r_a), ]
  if (abs(stats::median(both$r_k) - fr$karst_median) > 5e-4 || abs(stats::median(both$r_a) - fr$alfak_median) > 5e-4)
    stop(sprintf("Per-fit r does not reproduce accuracy.tsv at %s, %s", a, rt))
}

# ---- dispersion
vm <- disp[disp$set == "ABM_varyMisseg", ]
vm$rate <- factor(formatC(vm$pmis, format = "e", digits = 0), levels = RATES)
sl <- disp[disp$set == "Salehi", ]
sl_line <- stats::aggregate(cbind(simpson, top, once, new_in_daughter, on_list) ~ line, sl, stats::median)
sl_line$pairs <- as.vector(table(sl$line)[sl_line$line])
vm_med <- stats::aggregate(cbind(simpson, top, once, new_in_daughter) ~ rate, vm, stats::median)
save_table(vm_med, "b3_dispersion_varymisseg", "rate"); save_table(sl_line, "b3_dispersion_salehi_lines", "rate")
# Closest varyMisseg level for each line (on the share seen once).
nearest <- function(x) {
  lv <- vm_med$once; names(lv) <- as.character(vm_med$rate)
  if (x < 0.5 * min(lv)) return("below 5e-5")
  if (x > max(lv) + 0.05) return("above 8e-4")
  as.character(names(lv)[which.min(abs(lv - x))])
}
sl_line$closest <- vapply(sl_line$once, nearest, character(1))
pa_data <- rbind(data.frame(panel = "alfak's ABM simulator,\nvaried missegregation", x = as.character(vm$rate), once = vm$once, label = NA),
                 data.frame(panel = "Salehi lines", x = sl_line$line, once = sl_line$once, label = sl_line$line))
pa_data$x <- factor(pa_data$x, levels = c(RATES, sl_line$line[order(sl_line$once)]))
pa_data$panel <- factor(pa_data$panel, levels = c("alfak's ABM simulator,\nvaried missegregation", "Salehi lines"))
pa <- ggplot(pa_data, aes(x, once)) +
  geom_hline(yintercept = stats::median(sl$once), colour = INK2, linetype = 3, linewidth = 0.5) +
  geom_boxplot(data = pa_data[pa_data$panel != "Salehi lines", ], outlier.shape = NA, width = 0.55, colour = INK2, fill = NA) +
  geom_jitter(data = pa_data[pa_data$panel != "Salehi lines", ], width = 0.15, height = 0, size = 0.8, colour = MUTED, alpha = 0.7) +
  geom_point(data = pa_data[pa_data$panel == "Salehi lines", ], size = 2.2, colour = INK) +
  facet_grid(. ~ panel, scales = "free_x", space = "free_x") +
  labs(x = NULL, y = "share of cells in karyotypes\nseen once (300-cell draw)",
       title = "a  How dispersed the populations are",
       subtitle = sprintf("Dotted: median of the %d Salehi passage pairs (%s). Simulations: one point per simulation; Salehi: median per line.",
                          nrow(sl), f2(stats::median(sl$once)))) +
  theme(axis.text.x = element_text(angle = 40, hjust = 1, size = 7))

# ---- Fig. 2d against the true rate
pick <- function(d, a) {
  x <- d[d$set == "15 days | no selection" & d$observed == "Salehi-sized samples" & d$measure == "raw" &
           d$arm %in% c("karst", "alfak", "truth", "noise"), ]
  x$rate <- factor(sub("rate ", "", x$group), levels = RATES)
  x$fit_arm <- a
  x
}
f2d <- rbind(pick(fd$fixed, "fixed"), pick(fd$true, "true"))
f2d <- f2d[!is.na(f2d$rate), ]
# The true landscape and the noise do not depend on the fitting arm; the
# beta_true table has no rate 5e-5 rows for them, take them from beta_fixed.
f2d$arm_name <- factor(c(karst = "KARST", alfak = "alfak", truth = "true landscape", noise = "noise alone")[f2d$arm],
                       levels = c("KARST", "alfak", "true landscape", "noise alone"))
f2d$panel <- arm_label[f2d$fit_arm]
save_table(f2d, "b3_fig2d", "rate")
salref <- sal[sal$group == "2 time points" & sal$subset == "every trajectory" & sal$measure == "raw" & sal$arm %in% c("karst", "alfak"), ]
salref$arm_name <- factor(c(karst = "KARST", alfak = "alfak")[salref$arm], levels = levels(f2d$arm_name))
ARM_COL <- c(KARST = unname(COL["KARST"]), alfak = unname(COL["alfak"]), `true landscape` = unname(COL["truth"]),
             `noise alone` = "#a3a199")
pb <- ggplot(f2d, aes(as.numeric(rate), rho, colour = arm_name)) +
  geom_hline(data = salref, aes(yintercept = rho, colour = arm_name), linetype = 3, linewidth = 0.6, show.legend = FALSE) +
  geom_ribbon(data = f2d[f2d$arm %in% c("karst", "alfak"), ], aes(ymin = lo, ymax = hi, fill = arm_name), colour = NA, alpha = 0.12) +
  geom_line(aes(linetype = arm_name == "noise alone"), linewidth = 0.7) + geom_point(size = 1.8) +
  facet_wrap(~panel, nrow = 1) +
  scale_x_continuous(breaks = seq_along(RATES), labels = RATES) +
  scale_colour_manual(values = ARM_COL, name = NULL) + scale_fill_manual(values = ARM_COL, guide = "none") +
  scale_linetype_manual(values = c(`FALSE` = 1, `TRUE` = 2), guide = "none") +
  labs(x = "true missegregation rate of the simulation", y = "Spearman ρ",
       title = "b  Fig. 2d on alfak's ABM simulator (varied missegregation), Salehi cell numbers",
       subtitle = "Dotted: Salehi, 2 time points, every forecast (KARST, alfak). Ribbons: 95% intervals over simulations (KARST, alfak).") +
  theme(legend.position = "top", legend.justification = "left")

# ---- landscape accuracy per fit
fits$panel <- arm_label[fits$arm]
pc <- ggplot(fits[is.finite(fits$r), ], aes(rate, r, colour = method)) +
  geom_boxplot(aes(group = interaction(rate, method)), outlier.shape = NA, width = 0.6, fill = NA, position = position_dodge(0.7)) +
  geom_point(position = position_jitterdodge(jitter.width = 0.15, dodge.width = 0.7), size = 0.35, alpha = 0.35) +
  facet_wrap(~panel, nrow = 1) +
  scale_colour_manual(values = METHOD_COLS, name = NULL, breaks = c("KARST", "alfak")) +
  labs(x = "true missegregation rate of the simulation", y = "Pearson r with the true landscape",
       title = "c  Landscape accuracy of the same fits (one point per fit: simulation × design × minobs)") +
  theme(legend.position = "top", legend.justification = "left")

fig <- pa / pb / pc + plot_layout(heights = c(0.9, 1, 1))
save_fig(fig, "b3_dispersion", "rate", width = 9.5, height = 11)

# ---- tables
disp_page <- data.frame(Data = c(paste("alfak's ABM simulator, rate", vm_med$rate), "Salehi, all pairs (median)"),
                        Simpson = f2(c(vm_med$simpson, stats::median(sl$simpson))),
                        `Largest clone` = f2(c(vm_med$top, stats::median(sl$top))),
                        `Seen once` = f2(c(vm_med$once, stats::median(sl$once))),
                        `New in daughter` = f2(c(vm_med$new_in_daughter, stats::median(sl$new_in_daughter))),
                        check.names = FALSE)
save_page_table(disp_page, "b3_dispersion")
line_page <- data.frame(Line = sl_line$line, `Passage pairs` = sl_line$pairs, `Seen once` = f2(sl_line$once),
                        `Largest clone` = f2(sl_line$top), `Parent cells on alfak's list` = f2(sl_line$on_list),
                        `Closest rate of alfak's ABM simulator` = sl_line$closest, check.names = FALSE)
line_page <- line_page[order(sl_line$once), ]
save_page_table(line_page, "b3_salehi_lines")
dd <- do.call(rbind, lapply(names(dif), function(a) {
  x <- dif[[a]]
  x <- x[x$set == "15 days | no selection" & x$observed == "Salehi-sized samples" & x$comparison == "KARST - alfak" & x$measure == "raw", ]
  if (!nrow(x)) return(NULL)
  data.frame(arm = a, rate = sub("rate ", "", x$group), diff = x$difference, lo = x$lo, hi = x$hi)
}))
# beta_true has no rate 5e-5 rows: the fits are those of beta_fixed.
dd <- rbind(dd, transform(dd[dd$arm == "fixed" & dd$rate == "5e-05", ], arm = "true"))
rho_of <- function(a, arm, rt) f2d$rho[f2d$fit_arm == a & f2d$arm == arm & as.character(f2d$rate) == rt]
acc_of <- function(a, rt, col) {
  x <- acc[[a]][acc[[a]]$group == paste("rate", rt) & acc[[a]]$score == "r", col]
  if (!length(x)) acc$fixed[acc$fixed$group == paste("rate", rt) & acc$fixed$score == "r", col] else x
}
f2d_page <- do.call(rbind, lapply(RATES, function(rt) {
  df <- dd[dd$arm == "fixed" & dd$rate == rt, ]; dt <- dd[dd$arm == "true" & dd$rate == rt, ]
  data.frame(`True rate` = rt,
             `Fig. 2d at 5e-5: KARST / alfak` = sprintf("%s / %s", num(rho_of("fixed", "karst", rt)), num(rho_of("fixed", "alfak", rt))),
             `KARST − alfak (95% interval)` = sprintf("%s (%s)", sgn(df$diff), ci_txt(df$lo, df$hi)),
             `Fig. 2d at the true rate: KARST / alfak` = if (rt == "5e-05") "same fits" else sprintf("%s / %s", num(rho_of("true", "karst", rt)), num(rho_of("true", "alfak", rt))),
             `KARST − alfak, true rate` = if (rt == "5e-05") "same fits" else sprintf("%s (%s)", sgn(dt$diff), ci_txt(dt$lo, dt$hi)),
             `Landscape r at 5e-5: KARST / alfak` = sprintf("%s / %s", f2(acc_of("fixed", rt, "karst_median")), f2(acc_of("fixed", rt, "alfak_median"))),
             `Landscape r at the true rate: KARST / alfak` = sprintf("%s / %s", f2(acc_of("true", rt, "karst_median")), f2(acc_of("true", rt, "alfak_median"))),
             check.names = FALSE)
}))
save_page_table(f2d_page, "b3_fig2d")

dget <- function(a, rt) dd[dd$arm == a & dd$rate == rt, ]
set_facts_fresh("rate_b3",
  r_b3_vm_per_rate = paste(unique(range(table(vm$rate))), collapse = "\u2013"),
  r_b3_sal_once = f2(stats::median(sl$once)), r_b3_sal_pairs = nrow(sl),
  r_b3_vm_once_1e4 = f2(vm_med$once[vm_med$rate == "1e-04"]), r_b3_vm_once_2e4 = f2(vm_med$once[vm_med$rate == "2e-04"]),
  r_b3_vm_once_5e5 = f2(vm_med$once[vm_med$rate == "5e-05"]), r_b3_vm_once_8e4 = f2(vm_med$once[vm_med$rate == "8e-04"]),
  r_b3_line_once_lo = f2(min(sl_line$once)), r_b3_line_once_hi = f2(max(sl_line$once)),
  r_b3_fix_5e5_ks = f2(rho_of("fixed", "karst", "5e-05")), r_b3_fix_5e5_ak = f2(rho_of("fixed", "alfak", "5e-05")),
  r_b3_fix_2e4_ks = f2(rho_of("fixed", "karst", "2e-04")), r_b3_fix_2e4_ak = f2(rho_of("fixed", "alfak", "2e-04")),
  r_b3_fix_8e4_ks = num(rho_of("fixed", "karst", "8e-04")), r_b3_fix_8e4_ak = f2(rho_of("fixed", "alfak", "8e-04")),
  r_b3_fix_8e4_diff = sgn(dget("fixed", "8e-04")$diff), r_b3_fix_8e4_ci = ci_txt(dget("fixed", "8e-04")$lo, dget("fixed", "8e-04")$hi),
  r_b3_fix_5e5_diff = sgn(dget("fixed", "5e-05")$diff), r_b3_fix_5e5_ci = ci_txt(dget("fixed", "5e-05")$lo, dget("fixed", "5e-05")$hi),
  r_b3_true_8e4_ks = f2(rho_of("true", "karst", "8e-04")), r_b3_true_8e4_ak = f2(rho_of("true", "alfak", "8e-04")),
  r_b3_true_4e4_ks = f2(rho_of("true", "karst", "4e-04")), r_b3_true_4e4_ak = f2(rho_of("true", "alfak", "4e-04")),
  r_b3_noise_4e4 = f2(rho_of("fixed", "noise", "4e-04")), r_b3_truth_4e4 = f2(rho_of("fixed", "truth", "4e-04")),
  r_b3_truth_5e5 = f2(rho_of("fixed", "truth", "5e-05")), r_b3_noise_5e5 = f2(rho_of("fixed", "noise", "5e-05")),
  r_b3_r_fix_8e4_ks = f2(acc_of("fixed", "8e-04", "karst_median")), r_b3_r_fix_8e4_ak = f2(acc_of("fixed", "8e-04", "alfak_median")),
  r_b3_r_true_8e4_ks = f2(acc_of("true", "8e-04", "karst_median")), r_b3_r_true_8e4_ak = f2(acc_of("true", "8e-04", "alfak_median")),
  r_b3_r_fix_4e4_ks = f2(acc_of("fixed", "4e-04", "karst_median")), r_b3_r_true_4e4_ks = f2(acc_of("true", "4e-04", "karst_median")),
  r_b3_sal_2_ks = f2(salref$rho[salref$arm == "karst"]), r_b3_sal_2_ak = f2(salref$rho[salref$arm == "alfak"]),
  r_b3_fits = nrow(fits[fits$arm == "fixed", ]))
finish_script()
