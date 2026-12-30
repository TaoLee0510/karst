# 3B, B5: does the rate matter for fitting the landscape or for forecasting?
#
# Three frozen studies, each scored its own way:
#   a) Salehi later passages (real-data decomposition, KARST): per-cell log
#      score on the passages after the window, gain over fit x1 / forecast x1,
#      sweeping the fit rate only, the forecast rate only, or both together;
#   b) the 41 Salehi daughters forecast from the full parent (forecast-rate
#      study): angle, W1, overlap, new-karyotype error, direction of the near
#      out-of-domain share; KARST arms and alfak at x1, plus the alfak arms of
#      Ver11's N3 run (results/n3/) when present;
#   c) the varyMisseg simulations (forecast-rate study): W1 of KARST at the
#      true rate used for forecasting only or for both, and KARST against alfak.
# Writes figures/rate/b5_*, results/rate/b5_*.tsv, tables/rate/b5_*.tsv,
# facts r_b5_*.
#
# Comp report Ver3: copied from Ver11's code/rate/60_b5_fit_vs_forecast.R. Change: wording only (the
# paper's simulations = "alfak's ABM simulator", KARST's own benchmark =
# "Sparse ABM simulator", no "benchmark"); every number is unchanged
# (code/91_check_ver11_numbers.R compares the results with Ver11's).
source(file.path(Sys.getenv("COMP_ROOT", "."), "code", "lib", "common.R"))
source(file.path(comp_root, "code", "rate", "00_helpers.R"))
suppressPackageStartupMessages(library(patchwork))

ev <- read_rc_rds(PART4, "dev_results", "realdata", "beta", "decomp", "evaluation.rds")
srows <- read_rc_tsv(PART4, "forecast_rate", "results", "final", "salehi_rows.tsv")
kva <- read_rc_tsv(PART4, "forecast_rate", "results", "final", "karst_vs_alfak.tsv")
q1 <- read_rc_tsv(PART4, "forecast_rate", "results", "final", "q1.tsv")
q2 <- read_rc_tsv(PART4, "forecast_rate", "results", "final", "q2.tsv")
q3 <- read_rc_tsv(PART4, "forecast_rate", "results", "final", "q3.tsv")
own_ratio <- read_rc_tsv("results_rc", "part2_own", "rate_grid", "summary", "core_ratio.tsv")
fixed_f2d <- read_rc_tsv(PART4, "fig2d_misseg", "analysis", "beta_fixed", "fig2d.tsv")

# ---------------------------------------------------------------- a) decomposition
r <- ev$rows
r$sweep <- ifelse(r$L == r$F, "J", ifelse(r$F == 1, "L", ifelse(r$L == 1, "F", NA)))
r1 <- r[r$L == 1 & r$F == 1, ]
r <- rbind(r[!is.na(r$sweep), ], transform(r1, sweep = "L"), transform(r1, sweep = "F"))
r$multiple <- ifelse(r$sweep == "F", r$F, r$L)
# per line: mean gain over its later passages (as evaluation.rds$curves)
by_line <- stats::aggregate(diff ~ sweep + multiple + line, r, mean)
cur <- ev$curves[ev$curves$stat == "mean", ]
chk <- merge(by_line[by_line$multiple == 16, ], data.frame(sweep = cur$sweep, line = cur$line, frozen = cur$x16), by = c("sweep", "line"))
if (max(abs(chk$diff - chk$frozen)) > 1e-9) stop("Decomposition rows do not reproduce evaluation.rds curves")
pooled <- do.call(rbind, lapply(split(r, list(r$sweep, r$multiple), drop = TRUE), function(d) {
  b <- cluster_boot(d, "id", function(x) mean(x$diff), B = 1000)
  data.frame(sweep = d$sweep[1], multiple = d$multiple[1], gain = b[["est"]], lo = b[["lo"]], hi = b[["hi"]],
             passages = nrow(d), trajectories = length(unique(d$id)))
}))
save_table(rbind(transform(by_line, kind = "line", lo = NA, hi = NA), transform(pooled[, c("sweep", "multiple")], diff = pooled$gain, line = "all", kind = "pooled", lo = pooled$lo, hi = pooled$hi)),
           "b5_decomp", "rate")
sweep_lab <- c(F = "forecast rate only (landscape fitted at ×1)", L = "fit rate only (forecast at ×1)",
               J = "fit and forecast at the same rate")
by_line$panel <- factor(sweep_lab[by_line$sweep], levels = sweep_lab); pooled$panel <- factor(sweep_lab[pooled$sweep], levels = sweep_lab)
end_lab <- by_line[by_line$multiple == 128, ]
mlab <- c(0.25, 1, 4, 16, 64)
pa <- ggplot() +
  geom_hline(yintercept = 0, colour = AXIS, linewidth = 0.5) +
  geom_line(data = by_line, aes(multiple, diff, group = line), colour = "#b9b7af", linewidth = 0.5) +
  geom_text(data = end_lab, aes(multiple * 1.15, diff, label = line), hjust = 0, size = 2.1, colour = INK2, family = FONT) +
  geom_ribbon(data = pooled, aes(multiple, ymin = lo, ymax = hi), fill = COL[["KARST"]], alpha = 0.18) +
  geom_line(data = pooled, aes(multiple, gain), colour = COL[["KARST"]], linewidth = 1) +
  geom_point(data = pooled, aes(multiple, gain), colour = COL[["KARST"]], size = 1.6) +
  facet_wrap(~panel, nrow = 1) +
  scale_x_continuous(trans = "log2", breaks = mlab, labels = c("×1/4", "×1", "×4", "×16", "×64"), expand = expansion(mult = c(0.04, 0.22))) +
  coord_cartesian(ylim = c(-3, 1.3)) +
  labs(x = "missegregation rate (multiple of 5e-5)", y = "log score gain per cell\nover fit ×1 / forecast ×1",
       title = "KARST on the Salehi passages after each window: which use of the rate helps",
       subtitle = sprintf("%d trajectories, %d later passages (days ≤ 60); grey: each Salehi line (mean over its passages); orange: all passages, 95%% interval over trajectories.",
                          length(unique(r$id)), length(unique(r$key)))) +
  theme(strip.text = element_text(size = 7.5))
save_fig(pa, "b5_decomp", "rate", width = 9.5, height = 3.9)

# ---------------------------------------------------------------- b) 41 daughters
arm_meta <- function(arm) {
  method <- ifelse(grepl("^alfak", arm), "alfak", "KARST")
  a <- sub("^alfak_", "", arm)
  use <- ifelse(grepl("^mix", a), "mixture", NA)
  fm <- suppressWarnings(as.numeric(sub("^f(\\d+)_g\\d+$", "\\1", a)))
  gm <- suppressWarnings(as.numeric(sub("^f\\d+_g(\\d+)$", "\\1", a)))
  if (a == "g1") { fm <- 1; gm <- 1 }
  use <- ifelse(!is.na(use), use, ifelse(fm == 1 & gm == 1, "default", ifelse(fm == 1, "forecast only", "fit and forecast")))
  data.frame(arm = arm, method = method, use = use, fit = fm, forecast = gm, stringsAsFactors = FALSE)
}
n3_file <- file.path(v11_root, "results", "n3", "salehi_rows_alfak.tsv")
n3_present <- file.exists(n3_file)
rows41 <- srows
if (n3_present) {
  extra <- utils::read.delim(v11_path("results", "n3", "salehi_rows_alfak.tsv"), stringsAsFactors = FALSE)
  extra <- extra[extra$arm != "alfak_g1", intersect(names(srows), names(extra))]
  rows41 <- rbind(srows, extra[, names(srows)])
}
meta <- do.call(rbind, lapply(unique(rows41$arm), arm_meta))
rows41 <- merge(rows41, meta, by = "arm")
med <- stats::aggregate(cbind(angle, w1, overlap, new_err) ~ arm, rows41, stats::median)
up <- rows41[rows41$obs_halo_change > 0, ]
med$direction_right <- tapply(up$pred_halo_change > 0, up$arm, mean)[med$arm]
med <- merge(med, meta, by = "arm")
cur <- med[med$arm == "f1_g1", ]
# Checks against the forecast-rate report's medians are implicit: same rows and
# the same median definitions as its analyse.R.
save_table(med, "b5_daughters_medians", "rate")
al1 <- rows41[rows41$arm == "alfak_g1", ]
wins <- do.call(rbind, lapply(setdiff(unique(rows41$arm), "alfak_g1"), function(a) {
  x <- rows41[rows41$arm == a, ]; mm <- match(paste(x$window, x$daughter), paste(al1$window, al1$daughter))
  data.frame(arm = a, angle_smaller = sum(x$angle < al1$angle[mm]), w1_smaller = sum(x$w1 < al1$w1[mm], na.rm = TRUE), n = nrow(x))
}))
save_table(wins, "b5_daughters_vs_alfak_x1", "rate")
pl <- med[med$use %in% c("default", "forecast only", "fit and forecast"), ]
pl <- rbind(pl, transform(pl[pl$use == "default", ], use = "forecast only"), transform(pl[pl$use == "default", ], use = "fit and forecast"))
pl <- pl[pl$use != "default", ]
pl$x <- ifelse(pl$use == "forecast only", pl$forecast, pl$fit)
pl_long <- rbind(
  data.frame(pl[, c("method", "use", "x")], metric = "angle (degrees, lower better)", value = pl$angle),
  data.frame(pl[, c("method", "use", "x")], metric = "W1 (lower better)", value = pl$w1),
  data.frame(pl[, c("method", "use", "x")], metric = "overlap (higher better)", value = pl$overlap),
  data.frame(pl[, c("method", "use", "x")], metric = "new-karyotype error (lower better)", value = pl$new_err),
  data.frame(pl[, c("method", "use", "x")], metric = "direction right (near out-of-domain share)", value = pl$direction_right))
pl_long$metric <- factor(pl_long$metric, levels = unique(pl_long$metric))
pl_long$method <- factor(pl_long$method, levels = c("KARST", "alfak"))
pl_long$use <- factor(pl_long$use, levels = c("fit and forecast", "forecast only"))
pl_long <- pl_long[order(pl_long$x), ]
alf_pt <- pl_long[pl_long$method == "alfak" & pl_long$x == 1, ]
pb <- ggplot(pl_long, aes(x, value, colour = method, linetype = use, group = interaction(method, use))) +
  geom_line(linewidth = 0.7) + geom_point(size = 1.5) +
  geom_point(data = alf_pt, size = 2.6, shape = 15) +
  facet_wrap(~metric, nrow = 1, scales = "free_y") +
  scale_x_continuous(trans = "log2", breaks = MULT, labels = mult_label(MULT)) +
  scale_colour_manual(values = METHOD_COLS, name = NULL) +
  scale_linetype_manual(values = c(`fit and forecast` = 1, `forecast only` = 2), name = NULL) +
  labs(x = "missegregation rate (multiple of 5e-5)", y = "median over the 41 daughters",
       title = "The 41 Salehi daughters forecast from the full parent (deterministic engine on list E)",
       subtitle = if (n3_present) "Solid: fit and forecast at the rate; dashed: landscape fitted at ×1, forecast at the rate. Square: alfak at ×1." else
         "Solid: fit and forecast at the rate; dashed: landscape fitted at ×1, forecast at the rate. Square: alfak at ×1. alfak at higher rates: pending (Ver11 run N3).") +
  theme(legend.position = "top", legend.justification = "left", axis.text.x = element_text(size = 6, angle = 45, hjust = 1),
        strip.text = element_text(size = 6.8))
save_fig(pb, "b5_daughters", "rate", width = 10, height = 3.9)

d41_page <- med[med$use != "mixture", ]
d41_page <- d41_page[order(d41_page$method != "KARST", match(d41_page$use, c("default", "forecast only", "fit and forecast")), pmax(d41_page$fit, d41_page$forecast)), ]
wins_k <- wins[match(d41_page$arm, wins$arm), ]
d41_tab <- data.frame(
  Method = d41_page$method,
  `Rate used for` = ifelse(d41_page$use == "default", "default (×1 for both)",
                           ifelse(d41_page$use == "forecast only", sprintf("forecast only (%s)", mult_label(d41_page$forecast)),
                                  sprintf("fit and forecast (%s)", mult_label(d41_page$fit)))),
  Angle = paste0(f1(d41_page$angle), "°"), W1 = f2(d41_page$w1), Overlap = f3(d41_page$overlap),
  `New-karyotype error` = f2(d41_page$new_err), `Direction right` = pct(d41_page$direction_right),
  `Angle smaller than alfak ×1` = ifelse(d41_page$arm == "alfak_g1", "–", sprintf("%d of %d", wins_k$angle_smaller, wins_k$n)),
  check.names = FALSE)
if (!n3_present) d41_tab <- rbind(d41_tab, data.frame(Method = "alfak", `Rate used for` = "forecast only, fit and forecast (×8–×64)",
                                                      Angle = "pending", W1 = "pending", Overlap = "pending", `New-karyotype error` = "pending",
                                                      `Direction right` = "pending", `Angle smaller than alfak ×1` = "pending", check.names = FALSE))
save_page_table(d41_tab, "b5_daughters")

# ---------------------------------------------------------------- c) varyMisseg
true_mult <- function(set) ifelse(set == "main", 1, suppressWarnings(as.numeric(sub("vM x", "", set))))
q2s <- q2[q2$arm %in% c("FO", "BOTH") & q2$set != "main", ]
q2s$x <- true_mult(q2s$set)
q2s$use <- ifelse(q2s$arm == "FO", "forecast only", "fit and forecast")
kv <- kva[kva$comparison %in% c("KARST default vs ALFA-K default", "both forecast at the true rate (fits at 5e-5)",
                                "both fitted and forecast at the true rate", "true landscape x1 vs ALFA-K default"), ]
kv$x <- true_mult(kv$set); kv <- kv[kv$set != "main", ]
kv$what <- c(`KARST default vs ALFA-K default` = "both at 5e-5",
             `both forecast at the true rate (fits at 5e-5)` = "both forecast at the true rate",
             `both fitted and forecast at the true rate` = "both fitted and forecast at the true rate",
             `true landscape x1 vs ALFA-K default` = "true landscape (forecast at 5e-5) vs alfak at 5e-5")[kv$comparison]
save_table(q2s, "b5_varymisseg_karst", "rate"); save_table(kv, "b5_varymisseg_vs_alfak", "rate")
pc1 <- ggplot(q2s, aes(x, est, linetype = use)) +
  geom_hline(yintercept = 1, colour = AXIS) +
  geom_ribbon(aes(ymin = low, ymax = high, group = use), fill = COL[["KARST"]], alpha = 0.15, show.legend = FALSE) +
  geom_line(colour = COL[["KARST"]], linewidth = 0.8) + geom_point(colour = COL[["KARST"]], size = 1.6) +
  scale_x_continuous(trans = "log2", breaks = c(1, 2, 4, 8, 16), labels = mult_label(c(1, 2, 4, 8, 16))) +
  scale_linetype_manual(values = c(`fit and forecast` = 1, `forecast only` = 2), name = NULL) +
  labs(x = "true rate of the simulation", y = "W1 / W1 at 5e-5 (KARST)",
       title = "a  alfak's ABM simulator, varied missegregation:\nKARST given the true rate", subtitle = "Median paired ratio, 95% interval over simulations; below 1 is better.") +
  theme(legend.position = "top", legend.justification = "left")
kv$what <- factor(kv$what, levels = c("both at 5e-5", "both forecast at the true rate", "both fitted and forecast at the true rate",
                                      "true landscape (forecast at 5e-5) vs alfak at 5e-5"))
pc2 <- ggplot(kv, aes(x, w1_ratio, colour = what)) +
  geom_hline(yintercept = 1, colour = AXIS) +
  geom_errorbar(aes(ymin = low, ymax = high), width = 0, position = position_dodge(0.25), linewidth = 0.5) +
  geom_line(position = position_dodge(0.25), linewidth = 0.6) + geom_point(position = position_dodge(0.25), size = 1.7) +
  scale_x_continuous(trans = "log2", breaks = c(1, 2, 4, 8, 16), labels = mult_label(c(1, 2, 4, 8, 16))) +
  scale_colour_manual(values = c("both at 5e-5" = "#52514e", "both forecast at the true rate" = "#8a5a00",
                                 "both fitted and forecast at the true rate" = COL[["KARST"]],
                                 "true landscape (forecast at 5e-5) vs alfak at 5e-5" = "#a3a199"), name = NULL) +
  labs(x = "true rate of the simulation", y = "W1 ratio KARST / alfak",
       title = "b  alfak's ABM simulator, varied missegregation:\nKARST against alfak", subtitle = "Median paired ratio, 95% interval; below 1: KARST's forecast closer.") +
  guides(colour = guide_legend(ncol = 1)) +
  theme(legend.position = "top", legend.justification = "left", legend.text = element_text(size = 7))
save_fig(pc1 | pc2, "b5_varymisseg", "rate", width = 9.5, height = 4.4)

# ---------------------------------------------------------------- summary table
es <- ev$estimates
e <- function(est, grp) es[es$estimator == est & es$group == grp, ]
ef <- e("F", "confirm"); el <- e("L", "confirm"); ej <- e("J", "confirm")
qq <- function(cmp) q1[q1$comparison == cmp, ]
fo <- qq("FO (f1, g true) vs base (f1, g1)"); bo <- qq("BOTH vs base")
mrow <- function(a) med[med$arm == a, ]
own <- function(m) own_ratio$value[own_ratio$method == "karst_sparse_joint_balance" & own_ratio$multiple == m & own_ratio$stratum == "d1" & own_ratio$wavelength_class == "all"]
truth_drop <- local({
  x <- fixed_f2d[fixed_f2d$set == "15 days | no selection" & fixed_f2d$observed == "Salehi-sized samples" & fixed_f2d$measure == "raw" &
                   fixed_f2d$arm %in% c("truth", "truth_fixed"), ]
  w <- reshape(x[, c("group", "arm", "rho")], idvar = "group", timevar = "arm", direction = "wide")
  max(w$rho.truth - w$rho.truth_fixed, na.rm = TRUE)
})
summ <- data.frame(
  `Where the rate is raised` = c("forecast only", "fit only", "fit and forecast"),
  `Salehi later passages, log score per cell (KARST; confirmation lines)` = c(
    sprintf("%s (%s); all passages pooled peak at %s", sgn(ef$gain), ci_txt(ef$lo, ef$hi),
            mult_label(pooled$multiple[pooled$sweep == "F"][which.max(pooled$gain[pooled$sweep == "F"])])),
    sprintf("%s (%s); ×4 and up worse", sgn(el$gain), ci_txt(el$lo, el$hi)),
    sprintf("%s (%s)", sgn(ej$gain), ci_txt(ej$lo, ej$hi))),
  `Salehi 41 daughters, angle / W1 (KARST ×1: %s)` = c(
    sprintf("×16: %s° / %s", f1(mrow("f1_g16")$angle), f2(mrow("f1_g16")$w1)),
    "not run",
    sprintf("×64: %s° / %s", f1(mrow("f64_g64")$angle), f2(mrow("f64_g64")$w1))),
  `alfak's ABM simulator, varied missegregation: W1 vs 5e-5 (true rate ≥ ×4)` = c(sprintf("%s (%s)", f3(fo$est), ci_txt(fo$low, fo$high, 3)), "not run",
                                                    sprintf("%s (%s)", f3(bo$est), ci_txt(bo$low, bo$high, 3))),
  `alfak's ABM simulator, varied missegregation: Fig. 2d` = c(sprintf("true landscape loses at most %s", f2(truth_drop)), "not run",
                            "KARST at or above alfak at every rate (intervals include 0 from 1e-4)"),
  `Sparse ABM simulator: error ratio at distance 1 (truth 5e-5)` = c("not applicable (no forecast)",
                                                              sprintf("×1 %s, ×2 %s, ×4 %s", f2(own(1)), f2(own(2)), f2(own(4))),
                                                              "as fit only"),
  check.names = FALSE)
names(summ)[3] <- sprintf("Salehi 41 daughters, angle / W1 (KARST ×1: %s° / %s)", f1(cur$angle), f2(cur$w1))
save_page_table(summ, "b5_summary")

kvs <- function(s, c) kva[kva$set == s & kva$comparison == c, ]
set_facts_fresh("rate_b5",
  r_b5_n3_present = if (n3_present) "yes" else "no",
  r_b5_traj = length(unique(r$id)), r_b5_passages = length(unique(r$key)),
  r_b5_F_conf = sgn(ef$gain), r_b5_F_conf_ci = ci_txt(ef$lo, ef$hi),
  r_b5_L_conf = sgn(el$gain), r_b5_L_conf_ci = ci_txt(el$lo, el$hi),
  r_b5_J_conf = sgn(ej$gain), r_b5_J_conf_ci = ci_txt(ej$lo, ej$hi),
  r_b5_F_dev = sgn(e("F", "dev")$gain), r_b5_L_dev = sgn(e("L", "dev")$gain), r_b5_J_dev = sgn(e("J", "dev")$gain),
  r_b5_L64_pooled = sgn(pooled$gain[pooled$sweep == "L" & pooled$multiple == 64]),
  r_b5_F16_pooled = sgn(pooled$gain[pooled$sweep == "F" & pooled$multiple == 16]),
  r_b5_d41_cur_angle = f1(cur$angle), r_b5_d41_cur_w1 = f2(cur$w1), r_b5_d41_cur_dir = pct(cur$direction_right),
  r_b5_d41_cur_new = f2(cur$new_err),
  r_b5_d41_fo16_angle = f1(mrow("f1_g16")$angle), r_b5_d41_fo16_w1 = f2(mrow("f1_g16")$w1),
  r_b5_d41_fo16_dir = pct(mrow("f1_g16")$direction_right), r_b5_d41_fo16_new = f2(mrow("f1_g16")$new_err),
  r_b5_d41_ff64_angle = f1(mrow("f64_g64")$angle), r_b5_d41_ff64_w1 = f2(mrow("f64_g64")$w1),
  r_b5_d41_ff64_dir = pct(mrow("f64_g64")$direction_right), r_b5_d41_ff64_new = f2(mrow("f64_g64")$new_err),
  r_b5_d41_ak_angle = f1(mrow("alfak_g1")$angle), r_b5_d41_ak_w1 = f2(mrow("alfak_g1")$w1),
  r_b5_d41_ak_dir = pct(mrow("alfak_g1")$direction_right),
  r_b5_d41_cur_wins = wins$angle_smaller[wins$arm == "f1_g1"], r_b5_d41_ff64_wins = wins$angle_smaller[wins$arm == "f64_g64"],
  r_b5_d41_ff64_w1wins = wins$w1_smaller[wins$arm == "f64_g64"],
  r_b5_fo_w1 = f3(fo$est), r_b5_fo_w1_ci = ci_txt(fo$low, fo$high, 3), r_b5_bo_w1 = f3(bo$est), r_b5_bo_w1_ci = ci_txt(bo$low, bo$high, 3),
  r_b5_vm16_default = f2(kvs("vM x16", "KARST default vs ALFA-K default")$w1_ratio),
  r_b5_vm16_both = f2(kvs("vM x16", "both fitted and forecast at the true rate")$w1_ratio),
  r_b5_vm1_default = f2(kvs("vM x1", "KARST default vs ALFA-K default")$w1_ratio),
  r_b5_main_default = f2(kvs("main", "KARST default vs ALFA-K default")$w1_ratio),
  r_b5_truth_drop = f2(truth_drop))
finish_script()
