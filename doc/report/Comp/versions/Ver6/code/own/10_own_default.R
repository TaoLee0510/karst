# 3C: KARST's own benchmark at the default missegregation rate (5e-5, the
# simulations' true rate), KARST 1.1.4 rc default (= round 6ae2a24's fits)
# against alfak dev2 at minobs 5, 10 and 20. Held-out split: 500 landscapes
# (100 per wavelength), 8 core designs, patient 1.
#   C1  numeric accuracy: error ratio (RMSE / RMSE of "no fitness
#       differences"), distances 0-2
#   C2  direction accuracy of one-copy changes (ties 1/2), distances 0-2
#   C3  far distances 3-4: error ratio and direction
# Every value from the round's frozen own_summary.json (made by
# Code/own/doc/report/build/own_benchmark_summary.R): per-landscape values
# (boxes and points), pooled values and 2000-draw landscape bootstrap
# intervals (whiskers). Coverage of KARST's 95% intervals from own_coverage.json.
#
# Comp report Ver3-Ver4: copied from Ver11's code/own/10_own_default.R. Change: wording only (the
# paper's simulations = "alfak's ABM simulator", KARST's own benchmark =
# "Sparse ABM simulator", no "benchmark"); every number is unchanged
# (code/91_check_ver11_numbers.R compares the results with Ver11's).
# Ver4 renumbering: 3B = performance analysis (C1-C5 -> B1-B5), 3C = computational
# performance, 3D = KARST's methods, 3E = why KARST is behind (B0-B8 -> E0-E8).
source(file.path(Sys.getenv("COMP_ROOT", "."), "code", "lib", "common.R"))
suppressPackageStartupMessages(library(patchwork))

js <- jsonlite::read_json(rc_path("results_rc", "part2_own", "round_6ae2a24", "own_summary.json"), simplifyVector = TRUE)
cov <- jsonlite::read_json(rc_path("results_rc", "part2_own", "round_6ae2a24", "own_coverage.json"), simplifyVector = TRUE)
waves <- unlist(js$waves)
wave_lab <- function(w) factor(paste0("λ = ", sub("^w", "", w)), paste0("λ = ", c("0.2", "0.4", "0.8", "1.2", "1.6")))
methods <- c(default = "KARST", alfak5 = "alfak, minobs 5", alfak10 = "alfak, minobs 10", alfak20 = "alfak, minobs 20")
mcol <- c("KARST" = COL[["KARST"]], "alfak, minobs 5" = "#9cc3f0", "alfak, minobs 10" = COL[["alfak"]], "alfak, minobs 20" = "#163f73")

pooled <- function(field, ci_field) {
  do.call(rbind, lapply(names(methods), function(m) do.call(rbind, lapply(waves, function(w) {
    v <- js[[field]][[m]][[w]]
    ci <- js[[ci_field]][[m]][[w]]
    data.frame(method = methods[[m]], wave = w, stratum = paste0("d", seq_along(v) - 1), value = v,
               lo = ci[, 1], hi = ci[, 2])
  }))))
}
ratio <- pooled("ratio", "ratio_ci")
direction <- pooled("direction", "direction_ci")
land_r <- as.data.frame(js$ratio_land); land_r <- land_r[land_r$method %in% names(methods), ]
land_d <- as.data.frame(js$direction_land); land_d <- land_d[land_d$method %in% names(methods), ]
land_r$method <- methods[land_r$method]; land_d$method <- methods[land_d$method]
save_table(ratio, "own_error_ratio_pooled", "own")
save_table(direction, "own_direction_pooled", "own")
save_table(land_r, "own_error_ratio_per_landscape", "own")
save_table(land_d, "own_direction_per_landscape", "own")

panel <- function(pool, land, strata, ylab, yline, log = FALSE, title) {
  pool <- pool[pool$stratum %in% strata, ]; land <- land[land$stratum %in% strata, ]
  pool$method <- factor(pool$method, methods); land$method <- factor(land$method, methods)
  pool$w <- wave_lab(pool$wave); land$w <- wave_lab(land$wavelength_class)
  pool$dist <- factor(sub("d", "distance ", pool$stratum)); land$dist <- factor(sub("d", "distance ", land$stratum))
  yv <- if ("ratio" %in% names(land)) "ratio" else "direction"
  p <- ggplot(land, aes(w, .data[[yv]], colour = method)) +
    geom_hline(yintercept = yline, linetype = 2, colour = "#d62728", linewidth = 0.35) +
    geom_boxplot(aes(fill = method), position = position_dodge(width = 0.82), width = 0.7, outlier.shape = NA,
                 alpha = 0.15, linewidth = 0.3) +
    geom_errorbar(data = pool, aes(y = value, ymin = lo, ymax = hi), position = position_dodge(width = 0.82), width = 0,
                  linewidth = 0.8) +
    geom_point(data = pool, aes(y = value), position = position_dodge(width = 0.82), size = 1.6, shape = 21,
               fill = "white", stroke = 0.9) +
    facet_wrap(~ dist, ncol = 1) +
    scale_colour_manual(values = mcol, name = NULL) + scale_fill_manual(values = mcol, name = NULL) +
    labs(x = NULL, y = ylab, title = title) +
    theme(legend.position = "top", legend.justification = "left")
  if (log) p <- p + scale_y_log10(breaks = c(0.25, 0.5, 1, 2, 5, 10, 25, 50))
  p
}
sub_txt <- "Box: landscapes (100 per λ; each averaged over the 8 core designs). Point and whisker: pooled value and 95% landscape-bootstrap interval."
p1 <- panel(ratio, land_r, c("d0", "d1", "d2"), "error ÷ error of \"no fitness differences\" (log scale)", 1, TRUE,
            "B1: numeric accuracy on the Sparse ABM simulator (true rate 5e-5)") + labs(subtitle = paste0("Lower is better; 1 = no better than predicting no differences.\n", sub_txt))
save_fig(p1, "own_c1_error_ratio", "own", width = 9, height = 8)
p2 <- panel(direction, land_d, c("d0", "d1", "d2"), "direction accuracy of one-copy changes", 0.5, FALSE,
            "B2: direction of one-copy fitness changes") + labs(subtitle = paste0("Higher is better; 0.5 = guessing.\n", sub_txt))
save_fig(p2, "own_c2_direction", "own", width = 9, height = 8)
p3a <- panel(ratio, land_r, c("d3", "d4"), "error ratio (log scale)", 1, TRUE, "numeric accuracy")
p3b <- panel(direction, land_d, c("d3", "d4"), "direction accuracy", 0.5, FALSE, "direction")
p3 <- (p3a | p3b) + plot_layout(guides = "collect") +
  plot_annotation(title = "B3: far from the data, three and four copy changes from the nearest observed karyotype",
                  subtitle = sub_txt) & theme(legend.position = "top")
save_fig(p3, "own_c3_far", "own", width = 10, height = 6)

# Share of landscapes where KARST beats alfak's best minobs (chosen per landscape and distance, favouring alfak)
wide <- stats::reshape(land_r[c("method", "landscape_id", "wavelength_class", "stratum", "ratio")], idvar = c("landscape_id", "wavelength_class", "stratum"),
                       timevar = "method", direction = "wide")
names(wide) <- sub("^ratio\\.", "", names(wide))
wide$alfak_best <- pmin(wide[["alfak, minobs 5"]], wide[["alfak, minobs 10"]], wide[["alfak, minobs 20"]], na.rm = TRUE)
win <- stats::aggregate(cbind(karst_below_null = KARST < 1, karst_below_alfak = KARST < alfak_best) ~ stratum, wide, mean)
wd <- stats::reshape(land_d[c("method", "landscape_id", "wavelength_class", "stratum", "direction")], idvar = c("landscape_id", "wavelength_class", "stratum"),
                     timevar = "method", direction = "wide")
names(wd) <- sub("^direction\\.", "", names(wd))
wd$alfak_best <- pmax(wd[["alfak, minobs 5"]], wd[["alfak, minobs 10"]], wd[["alfak, minobs 20"]], na.rm = TRUE)
wind <- stats::aggregate(cbind(karst_above_alfak = KARST > alfak_best, karst_above_half = KARST > 0.5) ~ stratum, wd, mean)
summ <- merge(win, wind, by = "stratum")
save_table(summ, "own_landscape_wins", "own")

# Page table: pooled error ratio and direction per wavelength, distances 0-2 and 3-4
tab <- do.call(rbind, lapply(waves, function(w) {
  r <- function(m, s) ratio$value[ratio$method == m & ratio$wave == w & ratio$stratum == s]
  d <- function(m, s) direction$value[direction$method == m & direction$wave == w & direction$stratum == s]
  rng <- function(f, m, ss) { v <- vapply(ss, function(s) f(m, s), numeric(1)); sprintf("%s–%s", f2(min(v)), f2(max(v))) }
  ak_best_r <- function(ss) { v <- vapply(ss, function(s) min(r("alfak, minobs 5", s), r("alfak, minobs 10", s), r("alfak, minobs 20", s)), numeric(1)); sprintf("%s–%s", f2(min(v)), f2(max(v))) }
  ak_best_d <- function(ss) { v <- vapply(ss, function(s) max(d("alfak, minobs 5", s), d("alfak, minobs 10", s), d("alfak, minobs 20", s)), numeric(1)); sprintf("%s–%s", f2(min(v)), f2(max(v))) }
  data.frame(`λ` = sub("^w", "", w),
             `KARST error ratio, d0–d2` = rng(r, "KARST", c("d0", "d1", "d2")), `alfak best, d0–d2` = ak_best_r(c("d0", "d1", "d2")),
             `KARST direction, d0–d2` = rng(d, "KARST", c("d0", "d1", "d2")), `alfak best, direction d0–d2` = ak_best_d(c("d0", "d1", "d2")),
             `KARST error ratio, d3–d4` = rng(r, "KARST", c("d3", "d4")), `KARST direction, d3–d4` = rng(d, "KARST", c("d3", "d4")),
             check.names = FALSE)
}))
dir.create(file.path(comp_root, "tables", "own"), recursive = TRUE, showWarnings = FALSE)
utils::write.table(tab, file.path(comp_root, "tables", "own", "own_summary.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)

cc <- as.data.frame(cov$by_cell)
covtab <- do.call(rbind, lapply(waves, function(w) data.frame(`λ` = sub("^w", "", w),
  `distance 0` = f3(cc$calibrated[cc$wavelength_class == w & cc$distance == 0]),
  `distance 1` = f3(cc$calibrated[cc$wavelength_class == w & cc$distance == 1]),
  `distance 2` = f3(cc$calibrated[cc$wavelength_class == w & cc$distance == 2]), check.names = FALSE)))
utils::write.table(covtab, file.path(comp_root, "tables", "own", "own_coverage.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)

kr <- ratio[ratio$method == "KARST", ]; kd <- direction[direction$method == "KARST", ]
ar <- ratio[ratio$method != "KARST", ]; ad <- direction[direction$method != "KARST", ]
near <- c("d0", "d1", "d2"); far <- c("d3", "d4")
set_facts("own_default",
  o_landscapes = length(unique(land_r$landscape_id)), o_per_wave = 100L, o_boot = js$n_boot,
  o_ks_ratio_lo = f2(min(kr$value[kr$stratum %in% near])), o_ks_ratio_hi = f2(max(kr$value[kr$stratum %in% near])),
  o_ks_ratio_ci_hi = f2(max(kr$hi[kr$stratum %in% near])),
  o_ak_ratio_lo = f2(min(ar$value[ar$stratum %in% near])), o_ak_ratio_hi = f1(max(ar$value[ar$stratum %in% near])),
  o_ak_ratio_ci_lo = f2(min(ar$lo[ar$stratum %in% near])),
  o_ks_dir_lo = f2(min(kd$value[kd$stratum %in% near])), o_ks_dir_hi = f2(max(kd$value[kd$stratum %in% near])),
  o_ak_dir_lo = f2(min(ad$value[ad$stratum %in% near])), o_ak_dir_hi = f2(max(ad$value[ad$stratum %in% near])),
  o_ks_far_ratio_lo = f2(min(kr$value[kr$stratum %in% far])), o_ks_far_ratio_hi = f2(max(kr$value[kr$stratum %in% far])),
  o_ak_far_ratio_lo = f2(min(ar$value[ar$stratum %in% far])), o_ak_far_ratio_hi = f2(max(ar$value[ar$stratum %in% far])),
  o_ks_far_dir_lo = f2(min(kd$value[kd$stratum %in% far])), o_ks_far_dir_hi = f2(max(kd$value[kd$stratum %in% far])),
  o_ak_far_dir_lo = f2(min(ad$value[ad$stratum %in% far])), o_ak_far_dir_hi = f2(max(ad$value[ad$stratum %in% far])),
  o_win_alfak_near = pct(min(summ$karst_below_alfak[summ$stratum %in% near])),
  o_win_null_near = pct(min(summ$karst_below_null[summ$stratum %in% near])),
  o_win_dir_near = pct(min(summ$karst_above_alfak[summ$stratum %in% near])),
  o_win_alfak_far = pct(min(summ$karst_below_alfak[summ$stratum %in% far])),
  o_cov_lo = f3(min(cc$calibrated)), o_cov_hi = f3(max(cc$calibrated)),
  o_cov_model_lo = f2(min(cc$model)), o_cov_model_hi = f2(max(cc$model)))
finish_script()
