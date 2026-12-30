# WP1, part B: summary of the inclusion accounting, and performance against it
# (review points 1.3 and 1.13).
#
#   Rscript wp1_ledger/21_inclusion_summary.R
#
# Reads ledger/inclusion_{paper_abm,paper_misseg,salehi,own}.tsv[.gz]
# (wp1_ledger/20_inclusion.R) and the frozen score and run tables of round
# 6ae2a24 (RC_FROZEN, default ../rc_1.1.4/results_rc; local copy suffices).
# Writes
#   tables/wp1/inclusion_summary.tsv     per data set, design, method (and alfak's
#                                        minobs): coverage by time point position,
#                                        dropped time points, in-between weights,
#                                        alfak's shares
#   tables/wp1/inclusion_by_fit.tsv      per fit: inclusion columns joined to its score
#   tables/wp1/inclusion_crosscheck.tsv  KARST's recomputed coverage and dropped time
#                                        points against the frozen run tables
#   figures/wp1/performance_vs_coverage.{pdf,png}
#
# Definitions (per time point, from the ledger):
#   coverage  KARST: share of the time point's cells on the fit's states (majors +
#             one-step neighbours; pairwise and state space: the union of the pair
#             domains). alfak: share on the frequent karyotypes.
#   used      share of the time point's cells whose counts enter the fit
#             (unweighted). KARST anchored in between: majors only; dropped: 0.
#             alfak: frequent karyotypes and their one-step neighbours. A fit that
#             did not run counts 0.
# KARST's fit is the same for every minobs: it is summarised once per input
# (minobs "fit"); alfak per minobs. Coverage statistics are over every fit
# attempted (a failed fit keeps the coverage its input has under the method's
# rule); dropped time points and weights over the fits that ran.
# Scores (the frozen tables, no rescoring):
#   ABM, varyMisseg  landscape Pearson r against the true fitness
#                    (tables/abm_dfl.Rds, misseg_dfl.Rds: r)
#   Salehi           forecast angle in degrees between the predicted and the
#                    observed change of the mean karyotype, averaged over the
#                    evaluated daughter passages (analysis/salehi/per_fit.Rds,
#                    metric wasserstein: angle; also `win`, the share of daughters
#                    closer to the forecast than to no change)
#   own benchmark    error ratio = mean RMSE / mean RMSE of the zero prediction,
#                    over distances 0-2 (metrics_heldout.csv)
suppressPackageStartupMessages({
  library(data.table)
  library(ggplot2)
  library(patchwork)
})
home <- Sys.getenv("ROUND_HOME", getwd())
frozen <- Sys.getenv("RC_FROZEN", file.path(home, "..", "rc_1.1.4", "results_rc"))
round_dir <- file.path(frozen, "part1_paper", "round_6ae2a24")
own_dir <- file.path(frozen, "part2_own", "round_6ae2a24")
tab_dir <- file.path(home, "tables", "wp1")
fig_dir <- file.path(home, "figures", "wp1")
dir.create(tab_dir, recursive = TRUE, showWarnings = FALSE)
dir.create(fig_dir, recursive = TRUE, showWarnings = FALSE)

read_ledger <- function(part) {
  p <- file.path(home, "ledger", paste0("inclusion_", part, ".tsv"))
  if (!file.exists(p)) p <- paste0(p, ".gz")
  fread(p, colClasses = c(minobs = "character", tp_label = "character", dropped_tp = "character"))
}
led_all <- rbindlist(lapply(c("paper_abm", "paper_misseg", "salehi", "own"), read_ledger), use.names = TRUE)
led_all[, dataset := c(paper_abm = "ABM", paper_misseg = "varyMisseg", salehi = "Salehi", own = "own")[dataset]]
karst_methods <- c("karst", "karst_pairwise", "karst_state_space")
led_all[, is_karst := method %in% karst_methods]
led_all[is_karst == TRUE & dataset == "own", minobs := "fit"]
led_all[, ran := ifelse(is_karst, !is.na(cells_used), status == "ok")]
led_all[, cover := ifelse(is_karst, share_domain, share_frequent)]
led_all[, used := ifelse(ran, share_used, 0)]
# For the summary, KARST's fit once: the rows of its smallest minobs folder.
led_all[, minobs_num := suppressWarnings(as.numeric(minobs))]
first_minobs <- led_all[is_karst == TRUE, .(minobs = if (all(is.na(minobs_num))) minobs[1] else
  minobs[which.min(minobs_num)]), by = .(dataset, input, design, method)]
led <- rbind(led_all[is_karst == FALSE], led_all[first_minobs, on = .(dataset, input, design, method, minobs)])
led[is_karst == TRUE, minobs := "fit"]

## Per fit (every minobs folder) ----------------------------------------------
q <- function(v, p) if (all(is.na(v))) NA_real_ else unname(stats::quantile(v, p, na.rm = TRUE, names = FALSE))
fits <- led_all[, .(status = status[1], ran = ran[1], n_tp = n_tp[1], n_tp_fitted = n_tp_fitted[1],
                    n_dropped = n_dropped[1], dropped_tp = dropped_tp[1], intermediate_weight = intermediate_weight[1],
                    n_states = n_states[1], n_majors = n_majors[1], n_frequent = n_frequent[1],
                    n_frequent_nn_observed = n_frequent_nn_observed[1], convergence = convergence[1],
                    history_class = history_class[1], check = check[1],
                    cover_first = cover[position == "first"], cover_last = cover[position == "last"],
                    cover_between_median = if (any(position == "between")) stats::median(cover[position == "between"]) else
                      NA_real_,
                    cover_min = min(cover[!dropped %in% TRUE]),
                    used_min = if (ran[1]) min(used[!dropped %in% TRUE]) else 0,
                    cells = sum(cells), cells_used = sum(used * cells)),
                by = .(dataset, input, design, method, minobs)]

## Scores ---------------------------------------------------------------------
method_map <- c(alfak = "alfak_dev", alfak_paper = "alfak_main", karst = "karst", karst_pairwise = "karst_pairwise",
                karst_state_space = "karst_state_space")
dfl <- rbind(cbind(as.data.table(readRDS(file.path(round_dir, "tables", "abm_dfl.Rds"))), dataset = "ABM"),
             cbind(as.data.table(readRDS(file.path(round_dir, "tables", "misseg_dfl.Rds"))), dataset = "varyMisseg"))
dfl <- dfl[, .(dataset, input = sim_id, design, method = method_map[method], minobs, score = r)]
per_fit <- as.data.table(readRDS(file.path(round_dir, "analysis", "salehi", "per_fit.Rds")))[metric == "wasserstein"]
fit_map <- data.table(fit = c("KARST 2 time points", "KARST all time points", "KARST pairwise all time points",
                              "KARST state space all time points", "alfak dev2@f93b2d2 2 time points",
                              "alfak dev2@f93b2d2 all time points", "paper (alfak main@4ad82b0)"),
                      method = c("karst", "karst", "karst_pairwise", "karst_state_space", "alfak_dev", "alfak_dev",
                                 "alfak_main"),
                      design = c("ends", "all", "all", "all", "ends", "all", "all"))
sal <- fit_map[per_fit, on = "fit"][, .(dataset = "Salehi", input = fi, design, method, minobs = min_obs,
                                        score = angle, win_wasserstein = win)]
own <- fread(file.path(own_dir, "metrics_heldout.csv"))[stratum %in% c("d0", "d1", "d2") & status == "ok"]
own <- own[method %in% c("karst_sparse_joint_balance", "alfak_minobs5", "alfak_minobs10", "alfak_minobs20"),
           .(score = mean(rmse) / mean(rmse_zero), strata = .N), by = .(dataset_id, method)][strata == 3]
own[, `:=`(dataset = "own", input = dataset_id,
           minobs = ifelse(method == "karst_sparse_joint_balance", "fit", sub("alfak_minobs", "", method)),
           method = ifelse(method == "karst_sparse_joint_balance", "karst", "alfak_dev"))]
scores <- rbindlist(list(dfl, sal, own[, .(dataset, input, method, minobs, score)]), fill = TRUE)
own_design <- unique(led_all[dataset == "own", .(input, design)])
scores[dataset == "own", design := own_design$design[match(input, own_design$input)]]
by_fit <- scores[fits, on = .(dataset, input, design, method, minobs)]
by_fit[, score_measure := c(ABM = "landscape Pearson r", varyMisseg = "landscape Pearson r",
                            Salehi = "forecast angle (degrees)", own = "error ratio, distances 0-2")[dataset]]
setcolorder(by_fit, c("dataset", "input", "design", "method", "minobs", "status", "ran", "score_measure", "score"))
fwrite(by_fit, file.path(tab_dir, "inclusion_by_fit.tsv"), sep = "\t", na = "NA")

## Summary --------------------------------------------------------------------
pos_stats <- function(d, var, pos) {
  v <- d[position == pos][[var]]
  stats::setNames(c(q(v, 0.25), q(v, 0.5), q(v, 0.75)), paste(var, pos, c("q1", "median", "q3"), sep = "_"))
}
summary_tab <- led[, {
  sd <- .SD
  ran_fits <- unique(sd[ran == TRUE, .(input, n_tp, n_dropped, intermediate_weight, n_states, n_majors)])
  multi <- ran_fits[n_tp > 2 & !is.na(n_dropped)]
  w <- unique(sd[ran == TRUE & n_tp > 2 & method == "karst", .(input, intermediate_weight)])$intermediate_weight
  freq <- unique(sd[, .(input, n_frequent, n_frequent_nn_observed)])
  c(list(fits = uniqueN(sd$input), fits_ran = nrow(ran_fits), time_points = as.numeric(stats::median(sd[, .N, by = input]$N))),
    as.list(pos_stats(sd, "cover", "first")), as.list(pos_stats(sd, "cover", "between")),
    as.list(pos_stats(sd, "cover", "last")), as.list(pos_stats(sd, "used", "first")),
    as.list(pos_stats(sd, "used", "between")), as.list(pos_stats(sd, "used", "last")),
    list(fits_multi_ran = nrow(multi), fits_with_dropped = as.numeric(sum(multi$n_dropped > 0)),
         share_fits_with_dropped = if (nrow(multi)) mean(multi$n_dropped > 0) else NA_real_,
         time_points_between = as.numeric(sum(multi$n_tp - 2)), time_points_dropped = as.numeric(sum(multi$n_dropped)),
         weight_min = q(w, 0), weight_q1 = q(w, 0.25),
         weight_median = q(w, 0.5), weight_q3 = q(w, 0.75),
         share_weight_below1 = if (any(!is.na(w))) mean(w < 1, na.rm = TRUE) else NA_real_,
         n_majors_median = q(ran_fits$n_majors, 0.5), n_states_median = q(ran_fits$n_states, 0.5),
         n_frequent_median = q(freq$n_frequent, 0.5),
         n_frequent_nn_observed_median = q(freq$n_frequent_nn_observed, 0.5)))
}, by = .(dataset, design, method, minobs)]
num <- names(summary_tab)[vapply(summary_tab, is.double, logical(1))]
summary_tab[, (num) := lapply(.SD, round, 4), .SDcols = num]
summary_tab[, dataset := factor(dataset, c("ABM", "varyMisseg", "Salehi", "own"))]
setorder(summary_tab, dataset, design, method, minobs)
fwrite(summary_tab, file.path(tab_dir, "inclusion_summary.tsv"), sep = "\t", na = "NA")

## Cross-check against the frozen run tables ----------------------------------
runs <- rbind(
  as.data.table(readRDS(file.path(round_dir, "tables", "abm_runs.Rds")))[
    , .(dataset = ifelse(source == "abm", "ABM", "varyMisseg"), input = sim_id, design, method, minobs, status,
        dropped_rec = dropped_samples, coverage_rec = coverage)],
  as.data.table(readRDS(file.path(round_dir, "tables", "salehi_runs.Rds")))[
    , .(dataset = "Salehi", input = fi, design, method, minobs = min_obs, status, dropped_rec = dropped_samples,
        coverage_rec = coverage)])
runs <- runs[method %in% karst_methods]
# Per KARST fit and minobs folder: runs (the frozen run table), ledger (this
# accounting), fits that ran in both, and of them those whose number of dropped
# time points agrees (a two-time-point fit records none: 0) and, for the
# anchored method, whose lowest fitted share in the domain agrees (1e-4).
kall <- fits[method %in% karst_methods & dataset != "own",
             .(dataset, input, design, method, minobs, status_ledger = status, ran, n_dropped, cover_min)]
cc <- merge(runs, kall, by = c("dataset", "input", "design", "method", "minobs"), all = TRUE)
cc[, both_ran := !is.na(status) & ran %in% TRUE & !is.na(coverage_rec)]
cc[, dropped_agree := both_ran & fifelse(is.na(dropped_rec), 0L, as.integer(dropped_rec)) == n_dropped]
cc[, coverage_agree := both_ran & abs(coverage_rec - cover_min) < 1e-4]
cross <- cc[, .(fits_runs = sum(!is.na(status)), fits_ledger = sum(!is.na(status_ledger)),
                status_agree = sum(status == status_ledger, na.rm = TRUE), both_ran = sum(both_ran),
                dropped_agree = sum(dropped_agree),
                coverage_agree = if (method[1] == "karst") sum(coverage_agree) else NA_integer_),
            by = .(dataset, method)]
fwrite(cross, file.path(tab_dir, "inclusion_crosscheck.tsv"), sep = "\t")
print(cross)

## Figure ---------------------------------------------------------------------
# Each method's accuracy against its own inclusion share: KARST's domain
# coverage of the worst fitted time point, alfak's share of cells on frequent
# karyotypes at its worst time point. minobs 10 (varyMisseg has only 10;
# KARST's score of minobs 10). Points: fits; lines: medians of quantile bins.
cols <- c("KARST" = "#257de0", "alfak-dev" = "#f47230", "alfak-main" = "#00b894")
lab <- c(karst = "KARST", alfak_dev = "alfak-dev", alfak_main = "alfak-main")
fd <- by_fit[method %in% names(lab) & minobs %in% c("10", "fit") & !is.na(score) & ran == TRUE]
fd[, Method := factor(lab[method], names(cols))]
design_lab <- function(ds, d) {
  if (ds %in% c("ABM", "varyMisseg")) {
    w <- sub("^w([0-9]+)_.*$", "\\1", d)
    paste0("window of ", w, " passages, ", if (w == "2") "both time points" else if (grepl("ends", d))
      "first and last time point" else paste("all", w, "time points"))
  } else if (ds == "Salehi") {
    ifelse(d == "ends", "first and last passage", "all passages")
  } else d
}
fd[, panel := mapply(design_lab, dataset, design)]
bins <- function(d) {
  d[, {
    n_bin <- max(1L, min(6L, .N %/% 15L))
    b <- if (n_bin > 1L) cut(rank(cover_min, ties.method = "first"), n_bin, labels = FALSE) else rep(1L, .N)
    .(x = tapply(cover_min, b, stats::median), y = tapply(score, b, stats::median))
  }, by = .(panel, Method)]
}
shapes <- c("KARST" = 16, "alfak-dev" = 17, "alfak-main" = 15)
block <- function(ds, ylab, log_y = FALSE, ncol = 5, xlim = NULL, ylim = NULL, legend = FALSE) {
  d <- fd[dataset == ds]
  if (!nrow(d)) return(NULL)
  lev <- unique(d$panel)
  if (ds %in% c("ABM", "varyMisseg")) lev <- unique(d[order(as.integer(sub("^w([0-9]+)_.*$", "\\1", design)),
                                                         !grepl("ends", design))]$panel)
  if (ds == "Salehi") lev <- c("first and last passage", "all passages")
  d[, panel := factor(panel, lev)]
  b <- bins(d)
  b[, panel := factor(panel, lev)]
  n <- d[, .N, by = .(panel, Method)]
  n[, label := paste0(Method, " n = ", N)]
  nl <- n[, .(label = paste(label, collapse = "\n")), by = panel]
  p <- ggplot(d, aes(cover_min, score, colour = Method, shape = Method)) +
    geom_point(size = 0.6, alpha = 0.25, stroke = 0) +
    geom_line(data = b, aes(x, y, colour = Method), linewidth = 0.6) +
    geom_point(data = b, aes(x, y, colour = Method, shape = Method), size = 1.8) +
    geom_text(data = nl, aes(x = -Inf, y = Inf, label = label), inherit.aes = FALSE, hjust = -0.05, vjust = 1.1,
              size = 2.3, colour = "grey35", lineheight = 0.9) +
    facet_wrap(~panel, ncol = ncol) +
    scale_colour_manual(values = cols, limits = names(cols), drop = FALSE) +
    scale_shape_manual(values = shapes, limits = names(shapes), drop = FALSE) +
    labs(x = "share of cells inside the fit, worst fitted time point", y = ylab, title = ds) +
    theme_minimal(base_size = 8) +
    theme(panel.grid.minor = element_blank(), legend.position = "bottom", plot.title = element_text(face = "bold"),
          strip.text = element_text(size = 7))
  if (!legend) p <- p + guides(colour = "none", shape = "none")
  if (log_y) p <- p + scale_y_log10()
  if (!is.null(xlim) || !is.null(ylim)) p <- p + coord_cartesian(xlim = xlim, ylim = ylim)
  p
}
own_index <- fread(file.path(Sys.getenv("RC_DATA", file.path(dirname(frozen), "data")), "own_benchmark",
                             "dataset_index_heldout.csv"))
role <- unique(own_index[, .(scenario, role)])
fd[dataset == "own", panel := paste0(design, " (", role$role[match(design, role$scenario)], ")")]
# One legend: the ABM block has all three methods.
p <- block("ABM", "landscape Pearson r", legend = TRUE) / block("varyMisseg", "landscape Pearson r") /
  block("Salehi", "forecast angle, degrees (lower is better)", ncol = 2, xlim = c(0, 1)) /
  block("own", "error ratio vs zero prediction (log; axis cut at 0.2-20)", log_y = TRUE, ncol = 5, xlim = c(0, 1),
        ylim = c(0.2, 20)) +
  plot_layout(heights = c(1, 1, 1, 3), guides = "collect") &
  theme(legend.position = "bottom")
p <- p + plot_annotation(
  title = "Performance against the share of cells that entered each fit",
  subtitle = paste("KARST: share of the worst fitted time point's cells in its domain (majors + one-step neighbours).",
                   "alfak: share on frequent karyotypes at the worst time point.\nminobs 10 (KARST: its minobs-10 score);",
                   "fits that ran and were scored; points: fits; lines: medians of quantile bins of the share."))
ggsave(file.path(fig_dir, "performance_vs_coverage.pdf"), p, width = 11, height = 17)
ggsave(file.path(fig_dir, "performance_vs_coverage.png"), p, width = 11, height = 17, dpi = 150, bg = "white")
cat("written:", file.path(tab_dir, c("inclusion_summary.tsv", "inclusion_by_fit.tsv", "inclusion_crosscheck.tsv")),
    file.path(fig_dir, "performance_vs_coverage.{pdf,png}"), sep = "\n")
