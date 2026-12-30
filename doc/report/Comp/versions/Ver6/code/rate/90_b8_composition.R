# 3B, B8: what Fig. 2d does not measure.
#
# Fig. 2d ranks how far forecasts move; it does not score where they land.
# a) The 45 paired daughters of the original Fig. 2d (default rate): the
#    distance from forecast to observed daughter (W1) and the karyotype
#    overlap, KARST against the published alfak fits and alfak dev2, scored
#    against the full daughter; and each against carrying the parent forward.
# b) SA906a, X15 + X25 -> X30: the high-copy cells that grow and how each
#    landscape rates them (group rates, and alfak's relabelling control).
# Writes figures/rate/b8_daughters, results/rate/b8_*.tsv, tables/rate/b8_*.tsv,
# facts r_b8_*.
#
# Comp report Ver3: copied from Ver11's code/rate/90_b8_composition.R. Change: wording only (the
# paper's simulations = "alfak's ABM simulator", KARST's own benchmark =
# "Sparse ABM simulator", no "benchmark"); every number is unchanged
# (code/91_check_ver11_numbers.R compares the results with Ver11's).
source(file.path(Sys.getenv("COMP_ROOT", "."), "code", "lib", "common.R"))
source(file.path(comp_root, "code", "rate", "00_helpers.R"))
suppressPackageStartupMessages(library(patchwork))

PE <- file.path(RG, "analysis", "fig2d_original_audit", "paired_endpoints")
pts <- read_rc_tsv(PE, "no_change_45_points.tsv")
wins_frozen <- read_rc_tsv(PE, "paired_win_counts.tsv")
nc_frozen <- read_rc_tsv(PE, "no_change_win_counts.tsv")
X25 <- file.path(ROUND, "analysis", "fig2c_two_timepoints", "oracle_both", "benchmark_audit", "X25_predictors")
grp <- read_rc_tsv(X25, "group_rate_components.tsv")
relab <- read_rc_tsv(X25, "landscape_sampling_audit", "alfak_relabel_control.tsv")
obs <- read_rc_tsv(X25, "landscape_sampling_audit", "observed_counts.tsv")

# ---- a) win counts recomputed from the points, checked against the frozen counts
cmp <- list(alfak_paper = c("alfak_paper_w1", "alfak_paper_overlap"), alfak = c("alfak_dev2_w1", "alfak_dev2_overlap"))
grp_of <- function(g) ifelse(g == "SA609 family", "SA609 family", "Other lineages")
rows <- list()
for (v in names(cmp)) for (g in c("SA609 family", "Other lineages", "All")) {
  d <- if (g == "All") pts else pts[grp_of(pts$group) == g, ]
  w1 <- d$karst_w1 < d[[cmp[[v]][1]]]; ov <- d$karst_overlap > d[[cmp[[v]][2]]]
  rows[[length(rows) + 1L]] <- data.frame(alfak_version = v, group = g, n = nrow(d), w1_karst = sum(w1), overlap_karst = sum(ov), karst_both = sum(w1 & ov),
                                          alfak_both = sum(!w1 & !ov))
}
wins <- do.call(rbind, rows)
fr <- wins_frozen[wins_frozen$scope == "full_daughter", ]
chk <- merge(wins, fr[, c("alfak_version", "group", "w1_karst", "overlap_karst", "karst_both", "alfak_both")],
             by = c("alfak_version", "group"), suffixes = c("", "_frozen"))
if (nrow(chk) != 6 || any(chk$w1_karst != chk$w1_karst_frozen | chk$karst_both != chk$karst_both_frozen | chk$alfak_both != chk$alfak_both_frozen))
  stop("Win counts recomputed from the 45 points differ from paired_win_counts.tsv")
save_table(wins, "b8_wins", "rate")
nc <- nc_frozen
save_table(nc, "b8_vs_no_change", "rate")

long <- rbind(
  data.frame(metric = "W1, forecast → daughter (lower is better)", comparator = "published alfak fits",
             alfak = pts$alfak_paper_w1, karst = pts$karst_w1, group = grp_of(pts$group)),
  data.frame(metric = "W1, forecast → daughter (lower is better)", comparator = "alfak dev2 (this evaluation)",
             alfak = pts$alfak_dev2_w1, karst = pts$karst_w1, group = grp_of(pts$group)),
  data.frame(metric = "karyotype overlap (higher is better)", comparator = "published alfak fits",
             alfak = pts$alfak_paper_overlap, karst = pts$karst_overlap, group = grp_of(pts$group)),
  data.frame(metric = "karyotype overlap (higher is better)", comparator = "alfak dev2 (this evaluation)",
             alfak = pts$alfak_dev2_overlap, karst = pts$karst_overlap, group = grp_of(pts$group)))
long$metric <- factor(long$metric, levels = unique(long$metric))
long$comparator <- factor(long$comparator, levels = unique(long$comparator))
GCOL <- c(`SA609 family` = "#7a5195", `Other lineages` = "#6f8f74")
lab <- do.call(rbind, lapply(split(long, list(long$metric, long$comparator)), function(d) {
  better <- if (grepl("W1", d$metric[1])) d$karst < d$alfak else d$karst > d$alfak
  data.frame(metric = d$metric[1], comparator = d$comparator[1], text = sprintf("KARST better in %d of %d", sum(better), nrow(d)))
}))
pa <- ggplot(long, aes(alfak, karst, colour = group)) +
  geom_abline(slope = 1, intercept = 0, colour = INK2, linetype = 2, linewidth = 0.4) +
  geom_point(size = 1.8, alpha = 0.85) +
  geom_text(data = lab, aes(x = -Inf, y = Inf, label = text), hjust = -0.05, vjust = 1.5, size = 2.6, colour = INK, family = FONT, inherit.aes = FALSE) +
  facet_wrap(metric ~ comparator, scales = "free", ncol = 4) +
  scale_colour_manual(values = GCOL, name = NULL) +
  labs(x = "alfak", y = "KARST", title = "a  The 45 paired daughters of the original Fig. 2d: where the forecasts land (default rate)",
       subtitle = "Scored against the full daughter. W1: below the dashed line KARST is closer; overlap: above it KARST is closer.") +
  theme(legend.position = "top", legend.justification = "left", strip.text = element_text(size = 7))

# ---- b) SA906a
obs$high_share <- obs$high_cells / obs$total
pb_d <- obs
pb <- ggplot(pb_d, aes(passage, high_share)) +
  geom_line(colour = INK2, linewidth = 0.6) + geom_point(size = 2, colour = INK) +
  geom_text(aes(label = sprintf("%d/%d", high_cells, total)), vjust = -0.9, size = 2.3, colour = INK2, family = FONT) +
  annotate("rect", xmin = 14, xmax = 26, ymin = -Inf, ymax = Inf, alpha = 0.08, fill = INK) +
  annotate("text", x = 20, y = 0.72, label = "training\nX15, X25", size = 2.4, colour = INK2, family = FONT) +
  scale_y_continuous(labels = function(x) paste0(round(100 * x), "%"), limits = c(0, 0.8)) +
  labs(x = "SA906a passage", y = "high-copy cells (mean copy number ≥ 3)",
       title = "b  SA906a: high-copy cells grow after X25")
gr <- grp
gr$group_lab <- ifelse(grepl("at_least", gr$group), "11 high-copy\ncells of X25", "the other\n201 cells")
gl <- rbind(data.frame(group = gr$group_lab, method = "KARST", rate = gr$karst_abm_division),
            data.frame(group = gr$group_lab, method = "alfak", rate = gr$alfak_abm_division))
gl$method <- factor(gl$method, levels = c("KARST", "alfak"))
gl$group <- factor(gl$group, levels = c("the other\n201 cells", "11 high-copy\ncells of X25"))
pc <- ggplot(gl, aes(group, rate, fill = method)) +
  geom_col(width = 0.6) +
  geom_text(aes(label = f3(rate)), vjust = -0.4, size = 2.4, colour = INK, family = FONT) +
  facet_wrap(~method, scales = "free_y") +
  scale_fill_manual(values = METHOD_COLS, guide = "none") +
  labs(x = NULL, y = "division rate given to the simulator (per day)",
       title = "c  How each landscape rates the X25 parent cells",
       subtitle = "Scales differ between the methods; compare the two bars within a method.") +
  theme(axis.text.x = element_text(size = 7))
fig <- pa / (pb | pc) + plot_layout(heights = c(1.25, 1))
save_fig(fig, "b8_composition", "rate", width = 10, height = 8.5)

w_tab <- wins[wins$alfak_version == "alfak_paper", ]
w_tab2 <- wins[wins$alfak_version == "alfak", ]
page <- data.frame(Lineages = w_tab$group, n = w_tab$n,
                   `Lower W1: KARST / published alfak` = sprintf("%d / %d", w_tab$w1_karst, w_tab$n - w_tab$w1_karst),
                   `Higher overlap: KARST / published alfak` = sprintf("%d / %d", w_tab$overlap_karst, w_tab$n - w_tab$overlap_karst),
                   `Lower W1: KARST / alfak dev2` = sprintf("%d / %d", w_tab2$w1_karst, w_tab2$n - w_tab2$w1_karst),
                   `Both better than the parent: KARST` = nc$both_better[nc$model == "karst"][match(w_tab$group, nc$group[nc$model == "karst"])],
                   `Both better than the parent: alfak dev2` = nc$both_better[nc$model == "alfak_dev2"][match(w_tab$group, nc$group[nc$model == "alfak_dev2"])],
                   check.names = FALSE)
save_page_table(page, "b8_daughters")

W <- function(v, g, col) wins[wins$alfak_version == v & wins$group == g, col]
N <- function(model, g, col) nc[nc$model == model & nc$group == g, col]
set_facts_fresh("rate_b8",
  r_b8_n = W("alfak_paper", "All", "n"), r_b8_w1_pub = W("alfak_paper", "All", "w1_karst"), r_b8_ov_pub = W("alfak_paper", "All", "overlap_karst"),
  r_b8_both_pub = W("alfak_paper", "All", "karst_both"), r_b8_both_pub_ak = W("alfak_paper", "All", "alfak_both"),
  r_b8_w1_dev2 = W("alfak", "All", "w1_karst"), r_b8_both_dev2 = W("alfak", "All", "karst_both"),
  r_b8_sa609_n = W("alfak_paper", "SA609 family", "n"), r_b8_sa609_both = W("alfak_paper", "SA609 family", "karst_both"),
  r_b8_other_n = W("alfak_paper", "Other lineages", "n"), r_b8_other_both = W("alfak_paper", "Other lineages", "karst_both"),
  r_b8_other_both_ak = W("alfak_paper", "Other lineages", "alfak_both"),
  r_b8_nc_karst_all = N("karst", "All", "both_better"), r_b8_nc_karst_sa609 = N("karst", "SA609 family", "both_better"),
  r_b8_nc_dev2_all = N("alfak_dev2", "All", "both_better"), r_b8_nc_pub_all = N("alfak_paper", "All", "both_better"),
  r_b8_x25_high = sprintf("%d/%d", obs$high_cells[obs$passage == 25], obs$total[obs$passage == 25]),
  r_b8_x30_high = sprintf("%d/%d", obs$high_cells[obs$passage == 30], obs$total[obs$passage == 30]),
  r_b8_x25_pct = pct(obs$high_share[obs$passage == 25], 1), r_b8_x30_pct = pct(obs$high_share[obs$passage == 30], 1),
  r_b8_x50_pct = pct(obs$high_share[obs$passage == 50], 0),
  r_b8_ks_high = f3(grp$karst_abm_division[grepl("at_least", grp$group)]), r_b8_ks_rest = f3(grp$karst_abm_division[!grepl("at_least", grp$group)]),
  r_b8_ak_high = f3(grp$alfak_abm_division[grepl("at_least", grp$group)]), r_b8_ak_rest = f3(grp$alfak_abm_division[!grepl("at_least", grp$group)]),
  r_b8_relabel_diff = format(max(relab$max_original_query_diff)))
finish_script()
