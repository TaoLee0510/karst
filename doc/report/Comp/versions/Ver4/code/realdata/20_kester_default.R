# 3C, C6: Kester organoids at the default missegregation rate (5e-5), KARST
# 1.1.4 rc against alfak dev2 (minobs 5, 10, 20), from the frozen Kester run
# (results_rc/part3_kester; one passage = 7 days, birth rate 1/day).
#   C6a  Salehi-like cultures APKS1-3: per-cell log score of the held-out
#        passage, deterministic engine on list E from the last training
#        passage; folds with every training passage and with the first and
#        last only; neutral (flat landscape) and persistence as references
#   C6b  angle of the forecast change (engine and the paper's ABM forecast)
#   C6c  GBM-like cultures A3 and AP1: within-harvest cell holdout,
#        negative log likelihood per held-out cell at the later passage
# One point per fold (the replicates); means over folds as in the Kester
# report, checked against its summary tables. Descriptive only: 6 + 3 folds
# and 2 cultures, 23-541 cells per passage.
#
# Comp report Ver3-Ver4: copied from Ver11's code/realdata/20_kester_default.R. Change: wording only (the
# paper's simulations = "alfak's ABM simulator", KARST's own benchmark =
# "Sparse ABM simulator", no "benchmark"); every number is unchanged
# (code/91_check_ver11_numbers.R compares the results with Ver11's).
# Ver4 renumbering: 3B = performance analysis (C1-C5 -> B1-B5), 3C = computational
# performance, 3D = KARST's methods, 3E = why KARST is behind (B0-B8 -> E0-E8).
source(file.path(Sys.getenv("COMP_ROOT", "."), "code", "lib", "common.R"))
suppressPackageStartupMessages(library(patchwork))

s <- read_rc_tsv("results_rc", "part3_kester", "scores.tsv")
man <- read_rc_tsv("results_rc", "part3_kester", "fold_manifest.tsv")
s1 <- s[s$multiple == 1, ]
s1$design <- man$design[match(s1$input, man$input)]
arm_lab <- c(karst = "KARST", alfak_m5 = "alfak, minobs 5", alfak_m10 = "alfak, minobs 10", alfak_m20 = "alfak, minobs 20",
             neutral = "neutral (flat landscape)", persistence = "persistence (no change)", karst_native_expected = "KARST, own expected composition")
acol <- c("KARST" = COL[["KARST"]], "KARST, own expected composition" = "#b8441a", "alfak, minobs 5" = "#9cc3f0",
          "alfak, minobs 10" = COL[["alfak"]], "alfak, minobs 20" = "#163f73", "neutral (flat landscape)" = COL[["neutral"]],
          "persistence (no change)" = COL[["persistence"]])

## C6a ------------------------------------------------------------------------
eng <- s1[s1$type == "engine" & grepl("^APKS", s1$input), ]
eng$arm_l <- factor(arm_lab[eng$arm], arm_lab[c("karst", "alfak_m5", "alfak_m10", "alfak_m20", "neutral", "persistence")])
mean_ls <- stats::aggregate(log_score ~ design + arm, eng, mean)
fr <- read_rc_tsv("results_rc", "part3_kester", "summary", "salehi_engine_log_score.tsv")
fr1 <- fr[fr$multiple == 1, ]
for (i in seq_len(nrow(mean_ls))) {
  v <- fr1[fr1$design == mean_ls$design[i], mean_ls$arm[i]]
  if (abs(v - mean_ls$log_score[i]) > 1e-9) stop("Kester log score differs from the frozen summary: ", mean_ls$arm[i])
}
cat("  check Kester log scores: means over folds equal the frozen summary\n")
eng$fold <- sub("_(all|ends)$", "", eng$input)
eng$panel <- factor(ifelse(eng$design == "all", "every training passage (6 folds)", "first and last training passage (3 folds)"),
                    c("every training passage (6 folds)", "first and last training passage (3 folds)"))
save_table(eng[c("input", "design", "arm", "log_score", "angle", "w1", "overlap", "target_cells_outside_E")], "kester_salehi_like_folds", "realdata")
mm <- stats::aggregate(log_score ~ panel + arm_l, eng, mean)
pa <- ggplot(eng, aes(log_score, arm_l, colour = arm_l)) +
  geom_point(aes(shape = fold), size = 1.9, alpha = 0.85, position = position_jitter(height = 0.12, width = 0, seed = 3)) +
  geom_point(data = mm, shape = 124, size = 6, colour = INK) +
  facet_wrap(~ panel, ncol = 1) +
  scale_colour_manual(values = acol, guide = "none") +
  scale_shape_manual(values = c(15, 16, 17, 18, 0, 1, 2, 5, 6), name = "fold") +
  scale_y_discrete(limits = rev) +
  labs(x = "log score per held-out cell (higher is better)", y = NULL, title = "a  Salehi-like cultures APKS1–3: held-out passage",
       subtitle = "Deterministic engine on list E from the last training passage. Points: folds; bar: mean over folds.") +
  theme(legend.position = "right", legend.text = element_text(size = 6.2))

## C6b ------------------------------------------------------------------------
abm <- s1[s1$type == "paper_abm" & grepl("^APKS", s1$input), ]
ang <- rbind(data.frame(eng[eng$arm %in% c("karst", "alfak_m5", "alfak_m10", "alfak_m20", "neutral"), c("input", "design", "arm")],
                        forecast = "deterministic engine", angle = eng$angle[eng$arm %in% c("karst", "alfak_m5", "alfak_m10", "alfak_m20", "neutral")]),
             data.frame(abm[c("input", "design")], arm = sub("karst_m(5|10|20)", "karst", abm$arm), forecast = "forecast with alfak's ABM simulator", angle = abm$angle))
# The paper's ABM forecast of KARST: one row per minobs folder, the same landscape; keep minobs 10 (as the Kester report).
ang <- ang[!(ang$forecast == "forecast with alfak's ABM simulator" & ang$arm == "karst" & !abm$arm[match(paste(ang$input, "karst_m10"), paste(abm$input, abm$arm))] %in% "karst_m10"), ]
ang <- rbind(ang[ang$forecast == "deterministic engine", ],
             data.frame(abm[abm$arm %in% c("karst_m10", "alfak_m5", "alfak_m10", "alfak_m20"), c("input", "design")],
                        arm = sub("karst_m10", "karst", abm$arm[abm$arm %in% c("karst_m10", "alfak_m5", "alfak_m10", "alfak_m20")]),
                        forecast = "forecast with alfak's ABM simulator",
                        angle = abm$angle[abm$arm %in% c("karst_m10", "alfak_m5", "alfak_m10", "alfak_m20")]))
ang$arm_l <- factor(arm_lab[ang$arm], arm_lab[c("karst", "alfak_m5", "alfak_m10", "alfak_m20", "neutral")])
ang$design_l <- ifelse(ang$design == "all", "every training passage", "first and last only")
save_table(ang, "kester_salehi_like_angles", "realdata")
pb <- ggplot(ang[is.finite(ang$angle), ], aes(angle, arm_l, colour = arm_l)) +
  geom_vline(xintercept = 90, linetype = 2, colour = "#d62728", linewidth = 0.35) +
  geom_point(size = 1.8, alpha = 0.85, position = position_jitter(height = 0.12, width = 0, seed = 4)) +
  stat_summary(fun = stats::median, geom = "point", shape = 124, size = 6, colour = INK) +
  facet_grid(design_l ~ forecast) +
  scale_colour_manual(values = acol, guide = "none") + scale_y_discrete(limits = rev) +
  labs(x = "angle between forecast and observed change (degrees; 90 = random)", y = NULL,
       title = "b  direction of the change, same folds", subtitle = "Points: folds; bar: median. KARST's ABM forecast: minobs 10 (all minobs give the same landscape).") +
  theme(strip.text.y = element_text(angle = 0))

## C6c ------------------------------------------------------------------------
gb <- s1[grepl("_cells_", s1$input) & ((s1$type == "engine") | (s1$type == "passage_2")), ]
gb <- gb[gb$type == "engine" | gb$arm == "karst_native_expected", ]
gb$culture <- sub("_cells_.*", "", gb$input)
gb$arm_l <- factor(arm_lab[gb$arm], arm_lab[c("karst_native_expected", "karst", "alfak_m5", "alfak_m10", "alfak_m20", "neutral", "persistence")])
save_table(gb[c("input", "culture", "arm", "type", "nll_per_cell", "scored_cells", "total_cells")], "kester_gbm_like_folds", "realdata")
frg <- read_rc_tsv("results_rc", "part3_kester", "summary", "gbm_cell_holdout.tsv")
frg1 <- frg[frg$multiple == 1, ]
mg <- stats::aggregate(nll_per_cell ~ culture + arm, gb, mean)
for (i in seq_len(nrow(mg))) {
  typ <- if (mg$arm[i] == "karst_native_expected") "native" else "engine"
  v <- frg1$nll_per_cell[frg1$culture == mg$culture[i] & frg1$arm == mg$arm[i]]
  if (length(v) == 1 && abs(v - mg$nll_per_cell[i]) > 1e-9) stop("Kester GBM-like NLL differs: ", mg$arm[i], " ", mg$culture[i])
}
cat("  check Kester cell holdout: means over folds equal the frozen summary where it lists the arm\n")
mgl <- stats::aggregate(nll_per_cell ~ culture + arm_l, gb, mean)
pc <- ggplot(gb[is.finite(gb$nll_per_cell), ], aes(nll_per_cell, arm_l, colour = arm_l)) +
  geom_point(size = 1.9, alpha = 0.85, position = position_jitter(height = 0.1, width = 0, seed = 5)) +
  geom_point(data = mgl, shape = 124, size = 6, colour = INK) +
  facet_wrap(~ culture, scales = "free_x") +
  scale_colour_manual(values = acol, guide = "none") + scale_y_discrete(limits = rev) +
  labs(x = "negative log likelihood per held-out cell, later passage (lower is better)", y = NULL,
       title = "c  GBM-like cultures A3 and AP1: within-harvest cell holdout (three folds each)",
       subtitle = "A score on held-out cells of the same harvest, not a forecast of a later one. Points: folds; bar: mean.")

p <- (pa / pb / pc) + plot_layout(heights = c(1.6, 1.5, 1.1)) +
  plot_annotation(title = "B5: Kester organoids at the default rate (5e-5): KARST against alfak",
                  subtitle = "Descriptive only: 6 + 3 folds of three Salehi-like cultures and two GBM-like cultures; 23–541 cells per passage.")
save_fig(p, "kester_default", "realdata", width = 9, height = 12)

# facts and a page table
wide <- stats::reshape(eng[eng$design == "all", c("input", "arm", "log_score")], idvar = "input", timevar = "arm", direction = "wide")
names(wide) <- sub("^log_score\\.", "", names(wide))
d_ak <- wide$karst - wide$alfak_m10
tab <- data.frame(
  Arm = arm_lab[c("karst", "alfak_m5", "alfak_m10", "alfak_m20", "neutral", "persistence")],
  `Log score, every training passage (mean of 6)` = f2(vapply(c("karst", "alfak_m5", "alfak_m10", "alfak_m20", "neutral", "persistence"), function(a) mean(eng$log_score[eng$design == "all" & eng$arm == a]), numeric(1))),
  `Log score, first and last only (mean of 3)` = f2(vapply(c("karst", "alfak_m5", "alfak_m10", "alfak_m20", "neutral", "persistence"), function(a) mean(eng$log_score[eng$design == "ends" & eng$arm == a]), numeric(1))),
  `Angle, engine, every passage (median)` = vapply(c("karst", "alfak_m5", "alfak_m10", "alfak_m20", "neutral", "persistence"), function(a) {
    v <- ang$angle[ang$forecast == "deterministic engine" & ang$design == "all" & ang$arm == a]; if (length(v) && any(is.finite(v))) f1(stats::median(v, na.rm = TRUE)) else "–" }, character(1)),
  check.names = FALSE)
dir.create(file.path(comp_root, "tables", "realdata"), recursive = TRUE, showWarnings = FALSE)
utils::write.table(tab, file.path(comp_root, "tables", "realdata", "kester_default.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
gm <- function(cu, a) mean(gb$nll_per_cell[gb$culture == cu & gb$arm == a])
set_facts("realdata_kester",
  k_ls_karst_all = f2(mean(wide$karst)), k_ls_alfak10_all = f2(mean(wide$alfak_m10)), k_ls_neutral_all = f2(mean(wide$neutral)),
  k_ls_persist_all = f2(mean(wide$persistence)), k_ls_diff_alfak = f2(mean(d_ak)), k_ls_wins_alfak = sprintf("%d of %d", sum(d_ak > 0), length(d_ak)),
  k_ls_wins_persist = sprintf("%d of %d", sum(wide$karst > wide$persistence), nrow(wide)),
  k_ls_wins_neutral = sprintf("%d of %d", sum(wide$karst > wide$neutral), nrow(wide)),
  k_gbm_a3_native = f2(gm("A3", "karst_native_expected")), k_gbm_a3_alfak10 = f2(gm("A3", "alfak_m10")),
  k_gbm_a3_persist = f2(gm("A3", "persistence")), k_gbm_ap1_native = f2(gm("AP1", "karst_native_expected")),
  k_gbm_ap1_alfak10 = f2(gm("AP1", "alfak_m10")), k_gbm_ap1_persist = f2(gm("AP1", "persistence")),
  k_ang_karst_all = f1(stats::median(ang$angle[ang$forecast == "deterministic engine" & ang$design == "all" & ang$arm == "karst"])),
  k_ang_alfak10_all = f1(stats::median(ang$angle[ang$forecast == "deterministic engine" & ang$design == "all" & ang$arm == "alfak_m10"], na.rm = TRUE)))
finish_script()
