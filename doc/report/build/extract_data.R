# Collects every number shown in the KARST report into data/data.json.
#
# Reads only results of the current KARST round (KARST_ROUND, default 6ae2a24):
#   - the ALFA-K paper benchmark: benchmark/paper/results_<round>/analysis and
#     /tables of this repository (local copies of the HPC round; git-ignored);
#   - forecasts against later passages: validation/sparse_joint/salehi_horizon/
#     results/<round>;
#   - KARST's own simulation benchmark, held-out split: data/own_<own round>
#     (KARST_OWN_ROUND, default 6ae2a24; build/fetch_own.sh),
#     summarised by build/own_benchmark_summary.R and build/own_coverage.R into
#     data/own_summary.json and data/own_coverage.json;
#   - the posterior searches of each fit of the round (benchmark/paper/results_<round>/
#     report_extra/restart_counts_<round>.tsv, made on the HPC by
#     build/restart_counts_<round>.R from the fits' run.Rds; optional);
#   - the GBM data summary in validation/sparse_joint/README.md;
#   - the two simulated ground truths (build/truth_sims.R): the ALFA-K paper's
#     simulations in data/paper_sims (build/fetch_paper_sims.sh), the own
#     benchmark's datasets, and the assessment in doc/notes/nonpositive_fitness/.
# Nothing is refitted here. Rows of the tables are found by their labels; a
# label that is missing stops the script.
#
#   Rscript build/extract_data.R        (from doc/report)

suppressPackageStartupMessages(library(jsonlite))

here <- normalizePath(".")
repo <- normalizePath(file.path(here, "../.."))
round <- Sys.getenv("KARST_ROUND", "6ae2a24")
own_round <- Sys.getenv("KARST_OWN_ROUND", "6ae2a24")
bench <- file.path(repo, "benchmark/paper", paste0("results_", round), "analysis")
tab_dir <- file.path(repo, "benchmark/paper", paste0("results_", round), "tables")
hz_dir <- file.path(repo, "validation/sparse_joint/salehi_horizon/results", round)
own_dir <- file.path(here, "data", paste0("own_", own_round))
extra_dir <- file.path(repo, "benchmark/paper", paste0("results_", round), "report_extra")
stopifnot(file.exists(file.path(repo, "DESCRIPTION")), dir.exists(bench), dir.exists(tab_dir),
          dir.exists(hz_dir), dir.exists(own_dir),
          file.exists(file.path(here, "data/own_summary.json")), file.exists(file.path(here, "data/own_coverage.json")))
source(file.path(here, "build/salehi_selection.R"))   # labels and the paper's Fig. 2 selection

tsv <- function(...) {
  utils::read.delim(file.path(bench, ...), check.names = FALSE, stringsAsFactors = FALSE)
}
facts <- list()
fact <- function(key, value) {
  if (length(value) != 1 || is.na(value)) stop("fact ", key, " is missing")
  if (!is.null(facts[[key]])) stop("fact ", key, " is set twice")
  facts[[key]] <<- value
}
one <- function(d, ...) {
  cond <- list(...)
  keep <- rep(TRUE, nrow(d))
  for (k in names(cond)) keep <- keep & d[[k]] == cond[[k]]
  if (sum(keep) != 1) stop("expected one row for ", deparse(cond), ", got ", sum(keep))
  d[keep, , drop = FALSE]
}
f2 <- function(x) sprintf("%.2f", x)
f3 <- function(x) sprintf("%.3f", x)
pct <- function(x) sprintf("%d%%", as.integer(floor(100 * x + 0.5)))  # half up, as the page's JS
pval <- function(p) {
  if (p < 1e-4) paste0("&lt; 10<sup>", floor(log10(p)) + 1L, "</sup>")
  else if (p < 0.001) sprintf("%.4f", p) else sprintf("%.3f", p)
}
minus <- function(s) gsub("-", "−", s, fixed = TRUE)
fz <- function(v) f2(ifelse(abs(v) < 0.005, 0, v))   # no "-0.00"

# Labels, as in the benchmark (benchmark/paper/R/labels.R). Fact keys: ks = KARST
# (default, anchored), ak = alfak dev2, pw / ss = KARST pairwise / state space.
KEY <- c(karst = "ks", alfak = "ak", karst_pairwise = "pw", karst_state_space = "ss")
G2 <- "2 time points"; GA <- "all time points"
gk <- c("2" = G2, all = GA)
LAB <- list(ks = method_label[["karst"]], ak = method_label[["alfak"]], pw = method_label[["karst_pairwise"]],
            ss = method_label[["karst_state_space"]], paper = LAB_PAPER)

# ---------------------------------------------------------------- versions
desc <- read.dcf(file.path(repo, "DESCRIPTION"))
fact("karst_version", desc[, "Version"])
fact("round", round)
fact("own_round", own_round)
# the package version of each round's commit
version_at <- function(commit) {
  d <- system2("git", c("-C", shQuote(repo), "show", paste0(commit, ":DESCRIPTION")), stdout = TRUE)
  sub("^Version:\\s*", "", grep("^Version:", d, value = TRUE))
}
fact("round_version", version_at(round))
fact("own_version", version_at(own_round))
if (facts$round_version != facts$karst_version) stop("round ", round, " is KARST ", facts$round_version,
                                                     ", the repository is ", facts$karst_version)
head_commit <- system2("git", c("-C", shQuote(repo), "rev-parse", "--short", "HEAD"), stdout = TRUE)
fact("repo_head", head_commit)

# ---------------------------------------------------------------- summary
acc <- tsv("summary/summary_accuracy.tsv")
acc_get <- function(panel, x, method) one(acc, panel = panel, x = x, method = method)

P_R <- "ABM: landscape Pearson r"
P_R2 <- "ABM: landscape rescaled R^2"
P_MR <- "Missegregation: landscape Pearson r"
P_FE <- "ABM: forecast beats baseline, passage 10 (euclidean)"
P_FW <- "ABM: forecast beats baseline, passage 10 (wasserstein)"
P_SW <- "Salehi: share of daughters where the forecast beats the parent (wasserstein)"
P_SE <- "Salehi: share of daughters where the forecast beats the parent (euclidean)"
P_SN <- "Salehi: novel karyotypes, fitness predicts emergence"

for (w in c(2, 4, 8)) {
  x <- sprintf("2 time points window %d", w)
  for (m in c("karst", "alfak")) {
    s <- KEY[[m]]
    fact(sprintf("abm_r_w%d_2_%s", w, s), f2(acc_get(P_R, x, m)$value))
    fact(sprintf("abm_R2_w%d_2_%s", w, s), f2(acc_get(P_R2, x, m)$value))
    fact(sprintf("mis_r_w%d_2_%s", w, s), f2(acc_get(P_MR, x, m)$value))
    fact(sprintf("abm_fe_w%d_2_%s", w, s), f2(acc_get(P_FE, x, m)$value))
  }
  a <- acc_get(P_R, x, "karst")
  fact(sprintf("abm_r_w%d_2_better", w), pct(a$better_than_alfak))
  fact(sprintf("abm_r_w%d_2_pairs", w), format(a$pairs, big.mark = ","))
}
for (w in c(4, 8)) {
  x <- sprintf("all time points window %d", w)
  for (m in names(KEY)) {
    s <- KEY[[m]]
    fact(sprintf("abm_r_w%d_all_%s", w, s), f2(acc_get(P_R, x, m)$value))
    fact(sprintf("abm_R2_w%d_all_%s", w, s), f2(acc_get(P_R2, x, m)$value))
    fact(sprintf("mis_r_w%d_all_%s", w, s), f2(acc_get(P_MR, x, m)$value))
    fact(sprintf("abm_fe_w%d_all_%s", w, s), f2(acc_get(P_FE, x, m)$value))
    fact(sprintf("abm_fw_w%d_all_%s", w, s), f2(acc_get(P_FW, x, m)$value))
  }
  fact(sprintf("abm_r_w%d_all_better", w), pct(acc_get(P_R, x, "karst")$better_than_alfak))
  fact(sprintf("abm_r_w%d_ss_vs_anch", w), pct(acc_get(P_R, x, "karst_state_space")$better_than_anchored))
  fact(sprintf("abm_r_w%d_pw_vs_anch", w), pct(acc_get(P_R, x, "karst_pairwise")$better_than_anchored))
}
sal_x <- c("2" = "2 time points", all = "all time points (3-10 passages)", sw = "all time points (sweeps)")
for (k in names(sal_x)) {
  for (m in names(KEY)) {
    if (k == "2" && m %in% c("karst_pairwise", "karst_state_space")) next
    s <- KEY[[m]]
    fact(sprintf("sal_ws_%s_%s", k, s), f2(acc_get(P_SW, sal_x[[k]], m)$value))
    fact(sprintf("sal_eu_%s_%s", k, s), f2(acc_get(P_SE, sal_x[[k]], m)$value))
    fact(sprintf("sal_nov_%s_%s", k, s), f2(acc_get(P_SN, sal_x[[k]], m)$value))
  }
}
fact("sal_nov_all_pw_p", pval(acc_get(P_SN, sal_x[["all"]], "karst_pairwise")$p_vs_anchored))
fact("sal_ws_all_ss_p", pval(acc_get(P_SW, sal_x[["all"]], "karst_state_space")$p_vs_anchored))
fact("sal_nov_sw_pw_p", pval(acc_get(P_SN, sal_x[["sw"]], "karst_pairwise")$p_vs_anchored))

# ---------------------------------------------------------------- landscape by lambda (Supp. Fig. 2a)
supp2a <- tsv("abm/supp2a_landscape_accuracy.tsv")
s2 <- function(fit, window, w, col = "r_median", minobs = 10) {
  one(supp2a, fit = fit, window = window, w = w, minobs = minobs)[[col]]
}
for (w in c(0.2, 1.6)) {
  tag <- sub("\\.", "", as.character(w))
  fact(paste0("abm_r_l", tag, "_w4_2_ks"), f2(s2(fit_label("karst", G2), 4, w)))
  fact(paste0("abm_r_l", tag, "_w4_2_ak"), f2(s2(fit_label("alfak", G2), 4, w)))
  fact(paste0("abm_r_l", tag, "_w8_all_ks"), f2(s2(fit_label("karst", GA), 8, w)))
  fact(paste0("abm_r_l", tag, "_w8_2_ks"), f2(s2(fit_label("karst", G2), 8, w)))
  fact(paste0("abm_r_l", tag, "_w8_all_ak"), f2(s2(fit_label("alfak", GA), 8, w)))
}
# karyotypes few cells were seen on: 1 and 2 steps from a frequent one (minobs 10)
for (w in c(0.4, 0.8, 1.6)) {
  tag <- sub("\\.", "", as.character(w))
  for (m in c("karst", "alfak")) {
    s <- KEY[[m]]
    fact(sprintf("nn_l%s_%s", tag, s), f2(s2(fit_label(m, G2), 4, w, "rnn_median")))
    fact(sprintf("d2_l%s_%s", tag, s), f2(s2(fit_label(m, G2), 4, w, "rd2_median")))
    fact(sprintf("fq_l%s_%s", tag, s), f2(s2(fit_label(m, G2), 4, w, "rfq_median")))
  }
}
for (m in c("karst", "alfak")) fact(sprintf("nn_l08_all_%s", KEY[[m]]), f2(s2(fit_label(m, GA), 8, 0.8, "rnn_median")))

# ---------------------------------------------------------------- missegregation (Supp. Fig. 3)
supp3 <- tsv("abm/supp3_misseg_pearson.tsv")
s3 <- function(m, g, window, pmis) one(supp3, fit = fit_label(m, g), window = window, pmis = pmis)$r_median
fact("mis8e4_w8_2_ks", f2(s3("karst", G2, 8, 8e-4)))
fact("mis8e4_w8_all_ks", f2(s3("karst", GA, 8, 8e-4)))
fact("mis8e4_w8_all_ss", f2(s3("karst_state_space", GA, 8, 8e-4)))
fact("mis8e4_w8_all_pw", f2(s3("karst_pairwise", GA, 8, 8e-4)))
fact("mis8e4_w8_all_ak", f2(s3("alfak", GA, 8, 8e-4)))
fact("mis8e4_w8_2_ak", f2(s3("alfak", G2, 8, 8e-4)))
mis <- readRDS(file.path(tab_dir, "misseg_dfl.Rds"))
mis <- mis[mis$method %in% c("karst", "alfak") & is.finite(mis$r), c("design", "method", "pmis", "sim_id", "r")]
mis$r <- round(mis$r, 4)
stopifnot(all(table(mis$design, mis$method, mis$pmis) == 25))

# ---------------------------------------------------------------- forecasts (Fig. 1g) and the example trajectories
fig1g <- tsv("abm/fig1g_beat_baseline.tsv")
de <- tsv("abm/supp2de_example.tsv")
for (m in c("karst", "alfak")) for (g in names(gk)) {
  fact(sprintf("mae_w8_%s_%s", g, KEY[[m]]), f3(one(de, fit = fit_label(m, gk[[g]]), window = 8)$mae))
}

# ---------------------------------------------------------------- inputs
inputs_sal <- readRDS(file.path(tab_dir, "salehi_inputs.Rds"))
ends <- inputs_sal[inputs_sal$design == "ends", ]
allx <- inputs_sal[inputs_sal$design == "all", ]
fact("sal_traj", nrow(ends))
fact("sal_excl", sum(!ends$analysable))
fact("sal_multi", sum(allx$analysable & allx$samples > 2))
cells <- c(ends$cells_1[ends$analysable], ends$cells_2[ends$analysable])
fact("sal_cells_med", round(stats::median(cells)))
fact("sal_cells_lo", min(cells))
fact("sal_cells_hi", max(cells))
fact("sal_maxtp", max(allx$samples))
inputs_abm <- readRDS(file.path(tab_dir, "abm_inputs.Rds"))
ia <- inputs_abm[inputs_abm$source == "abm" & inputs_abm$design == "w2_ends", ]
fact("abm_sims", length(unique(ia$sim_id)))
fact("abm_cells", stats::median(c(ia$cells_1, ia$cells_2)))
fact("abm_sims_per_lambda", length(unique(ia$sim_id)) / 4)
im <- inputs_abm[inputs_abm$source == "misseg" & inputs_abm$design == "w2_ends", ]
fact("mis_sims", length(unique(im$sim_id)))

# ---------------------------------------------------------------- cost
perf <- tsv("summary/summary_performance.tsv")
pf <- function(source, group, method) one(perf, source = source, group = group, method = method)
for (src in c("abm", "salehi")) for (g in names(gk)) for (m in c("karst", "alfak")) {
  r <- pf(src, gk[[g]], m)
  s <- KEY[[m]]
  fact(sprintf("t_%s_%s_%s", src, g, s), sprintf("%.0f", r$time_median_s))
  fact(sprintf("mem_%s_%s_%s", src, g, s), sprintf("%.1f", r$memory_median_mb / 1024))
  fact(sprintf("fail_%s_%s_%s", src, g, s), pct(r$share_failed))
}
fact("t_abm_2_ratio", sprintf("%.0f", pf("abm", G2, "alfak")$time_median_s / pf("abm", G2, "karst")$time_median_s))
fact("memmax_mis_all_ak", sprintf("%.0f", pf("misseg", GA, "alfak")$memory_max_mb / 1024))
fact("tmax_sal_all_ss", sprintf("%.1f", pf("salehi", GA, "karst_state_space")$time_max_s / 3600))
for (m in c("karst_pairwise", "karst_state_space")) {
  fact(sprintf("t_abm_all_%s", KEY[[m]]), sprintf("%.0f", pf("abm", GA, m)$time_median_s))
}

# convergence check: share of fits not accepted (minobs 10, completed)
runs <- readRDS(file.path(tab_dir, "abm_runs.Rds"))
runs <- runs[runs$minobs == "10" & runs$status == "ok" & grepl("^karst", runs$method), ]
conv <- stats::aggregate(convergence ~ source + design + method, runs, function(x) mean(x == 1))
sruns <- readRDS(file.path(tab_dir, "salehi_runs.Rds"))
sruns <- sruns[sruns$min_obs == "10" & sruns$status == "ok" & grepl("^karst", sruns$method), ]
sconv <- stats::aggregate(convergence ~ design + method, sruns, function(x) mean(x == 1))
sconv$source <- "salehi"
conv <- rbind(conv, sconv[, names(conv)])
conv$convergence <- round(conv$convergence, 3)
cvf <- function(source, design, method) pct(one(conv, source = source, design = design, method = method)$convergence)
fact("conv_abm_w8_all_ks", cvf("abm", "w8_all", "karst"))
fact("conv_abm_w8_all_ss", cvf("abm", "w8_all", "karst_state_space"))
fact("conv_abm_w4_2_ks", cvf("abm", "w4_ends", "karst"))

# posterior searches (karst 1.1.1 / 1.1.2 / 1.1.3): candidate histories whose mode needed the
# second search, candidates with no mode, and fits whose history differs from the one
# nlminb's objective would have chosen (main fits that ran; KARST free has no candidates)
rc_file <- file.path(extra_dir, sprintf("restart_counts_%s.tsv", round))
if (!file.exists(rc_file)) stop("missing ", rc_file, " (build/restart_counts_<round>.R on the HPC)")
rc <- utils::read.delim(rc_file, stringsAsFactors = FALSE)
# as_alfak()'s rebuild (karst 1.1.3, run$rebuild): the largest latent gradient at the
# fit's stored mode, and the cross-validation folds (every fit that ran, main and free)
rb_cols <- c("rebuild_runs", "rebuild_gradient", "xval_rebuilt", "xval_restarted", "xval_failed")
if (!all(rb_cols %in% names(rc))) stop(rc_file, " has no rebuild columns (karst >= 1.1.3 round needed)")
rb <- rc[!rc$fit_failed & rc$rebuild_runs > 0, ]
fact("rb_fits", format(nrow(rb), big.mark = ","))
fact("rb_nonstat", sum(rb$rebuild_gradient > 1e-3, na.rm = TRUE))
fact("rb_grad_max", formatC(max(rb$rebuild_gradient, na.rm = TRUE), format = "g", digits = 2))
fact("rb_folds", format(sum(rb$xval_rebuilt), big.mark = ","))
fact("rb_folds_restart", sum(rb$xval_restarted))
fact("rb_folds_failed", sum(rb$xval_failed))
rc <- rc[rc$root == "main" & !rc$fit_failed, ]
fact("ps_fits", format(nrow(rc), big.mark = ","))
fact("ps_candidates", format(sum(rc$candidates), big.mark = ","))
fact("ps_restart_fits", sum(rc$restart_candidates > 0))
fact("ps_restart_cand", sum(rc$restart_candidates))
fact("ps_restart_chosen", sum(rc$chosen_restart %in% TRUE))
fact("ps_nomode_cand", sum(rc$inner_failure_candidates))
fact("ps_changed", sum(rc$differs_from_nlminb %in% TRUE))
fact("ps_changed_pct", sprintf("%.1f%%", 100 * mean(rc$differs_from_nlminb %in% TRUE)))

dropped <- tsv("summary/summary_dropped.tsv")
for (m in c("karst", "karst_pairwise")) {
  s <- if (m == "karst") "anch" else "pw"
  r <- one(dropped, source = "salehi", design = "all", method = m)
  fact(paste0("drop_sal_", s, "_inputs"), r$inputs_left_out)
  fact(paste0("drop_sal_", s, "_tp"), r$samples_left_out)
}

# ---------------------------------------------------------------- GBM data (validation/sparse_joint/README.md)
readme <- readLines(file.path(repo, "validation/sparse_joint/README.md"))
line <- paste(readme[grep("on 20 GBM datasets", readme) + 0:1], collapse = " ")
m <- regmatches(line, regexec(
  "on (\\d+) GBM datasets \\((\\d+) chromosomes, (\\d+)\\D(\\d+) cells per timepoint, (\\d+)\\D(\\d+) days apart", line))[[1]]
if (length(m) != 7) stop("GBM summary line not found")
fact("gbm_n", m[2]); fact("gbm_chr", m[3])
fact("gbm_cells_lo", m[4]); fact("gbm_cells_hi", format(as.integer(m[5]), big.mark = ","))
fact("gbm_days_lo", m[6]); fact("gbm_days_hi", format(as.integer(m[7]), big.mark = ","))

# ---------------------------------------------------------------- Salehi: the paper's Fig. 2 and 3
sal_tab <- list(
  angle = tsv("salehi/fig2c_angle_test.tsv"),
  wass = tsv("salehi/fig2d_wasserstein.tsv"),
  beat = tsv("salehi/fig2f_beat_baseline_eval_pooled.tsv"),
  novel = tsv("salehi/fig3ef_novel_karyotypes.tsv"),
  by_gap = tsv("salehi/paired_forecast_by_gap.tsv")
)
# the selection rebuilt from tables/salehi_scores.Rds, checked against the benchmark's tables
sel_eval <- salehi_fig2_selection(tab_dir)
fits_sel <- unique(sel_eval$fit)
f2f_mine <- merge(stats::aggregate(win ~ fit + type + metric, sel_eval, mean),
                  stats::aggregate(cbind(n = win) ~ fit + type + metric, sel_eval, length))
f2f_bench <- tsv("salehi/fig2f_beat_baseline_eval.tsv")
f2f_bench <- f2f_bench[f2f_bench$fit %in% fits_sel, ]
chk <- merge(f2f_mine, f2f_bench, by = c("fit", "type", "metric"), all = TRUE)
if (any(is.na(chk$n.x) | is.na(chk$n.y)) || any(chk$n.x != chk$n.y) || max(abs(chk$win.x - chk$win.y)) > 1e-9)
  stop("rebuilt Fig. 2f selection differs from the benchmark's table")
wass <- sel_eval[sel_eval$metric == "wasserstein", ]
d_chk <- do.call(rbind, lapply(split(wass, wass$fit), function(x) data.frame(
  fit = x$fit[1], n = nrow(x), spearman = round(stats::cor(x$base, x$pred0, method = "spearman"), 3))))
d_chk <- merge(d_chk, sal_tab$wass[c("fit", "n", "spearman")], by = "fit")
if (nrow(d_chk) != length(fits_sel) || any(d_chk$n.x != d_chk$n.y) || any(abs(d_chk$spearman.x - d_chk$spearman.y) > 1e-9))
  stop("rebuilt Fig. 2d data differ from the benchmark's table")
euc <- sel_eval[sel_eval$metric == "euclidean", ]
a_bench <- sal_tab$angle[sal_tab$angle$group == "predicted" & sal_tab$angle$fit %in% fits_sel, c("fit", "n")]
a_mine <- stats::aggregate(cbind(m = is.finite(angle) & !is.na(type)) ~ fit, euc, sum, na.action = na.pass)
a_chk <- merge(a_mine, a_bench, by = "fit")
if (nrow(a_chk) != nrow(a_bench) || any(a_chk$m != a_chk$n)) stop("rebuilt Fig. 2c angles differ in number")
fig2c <- lapply(split(euc$angle[is.finite(euc$angle)], euc$fit[is.finite(euc$angle)]), function(a) round(sort(a), 1))
refs <- readRDS(file.path(tab_dir, "salehi_reference.Rds"))
set.seed(1)
theor <- acos(2 * stats::rbeta(1e5, 21 / 2, 21 / 2) - 1) * 180 / pi
fig2c_ref <- list(
  forked = round(sort(refs$sisters$value[refs$sisters$metric == "angle"]), 1),
  unrelated = round(stats::quantile(refs$unrelated$angle, seq(0, 1, 0.01), names = FALSE), 1),
  theoretical = round(stats::quantile(theor, seq(0, 1, 0.01), names = FALSE), 1))
# Forecast origin: a lineage and its last training passage (the fit id without window
# and passage offsets). The paper's selection keeps one fit per origin, by CV score;
# each origin is scored at every daughter passage, so one origin can give several dots.
origin_of <- function(fi) sub("_l_\\d+_d1_\\d+_d2_\\d+$", "", fi)
wass$origin <- origin_of(wass$fi)
fig2d <- lapply(split(wass[, c("base", "pred0", "type", "origin")], wass$fit), function(x) {
  x$base <- round(x$base, 4); x$pred0 <- round(x$pred0, 4); x })
for (g in names(gk)) for (m in c("karst", "alfak")) {
  fit <- fit_label(m, gk[[g]]); s <- KEY[[m]]
  fact(sprintf("f2f_ws_%s_%s", g, s), f2(one(sal_tab$beat, fit = fit, metric = "wasserstein")$win))
  fact(sprintf("ang_%s_%s", g, s), sprintf("%.0f", one(sal_tab$angle, fit = fit, group = "predicted")$median_of_medians))
  fact(sprintf("wsp_%s_%s", g, s), f2(one(sal_tab$wass, fit = fit)$spearman))
  nv <- one(sal_tab$novel, fit = fit, rule = "paper")
  fact(sprintf("f3_f_%s_%s", g, s), f2(nv$f_significant))
  fact(sprintf("f3_fmost_%s_%s", g, s), f2(nv$f_most_significant))
  # pooled over the plotted fits: angles (Fig. 2c) and predicted / actual distance (Fig. 2d)
  a <- fig2c[[fit]]
  fact(sprintf("angp_med_%s_%s", g, s), sprintf("%.0f", stats::median(a)))
  fact(sprintf("angp_lt90_%s_%s", g, s), pct(mean(a < 90)))
  d <- fig2d[[fit]]
  fact(sprintf("dratio_%s_%s", g, s), f2(stats::median(d$pred0 / d$base)))
  fact(sprintf("dbelow_%s_%s", g, s), pct(mean(d$pred0 < d$base)))
  fact(sprintf("f2d_orig_%s_%s", g, s), length(unique(d$origin)))
  fact(sprintf("f2d_n_%s_%s", g, s), nrow(d))
}
fact("f2f_ws_paper", f2(one(sal_tab$beat, fit = LAB_PAPER, metric = "wasserstein")$win))
nvp <- one(sal_tab$novel, fit = LAB_PAPER, rule = "paper")
fact("f3_f_paper", f2(nvp$f_significant)); fact("f3_d1_paper", f2(nvp$d1_significant))

# Fig. 2d on the origins both methods keep: the paper's rule keeps an origin only where a
# fit has a CV score above 0, so KARST and alfak keep different origins. Spearman's rho
# with a 95% interval from resampling origins (all dots of an origin together), paired.
fig2d_shared <- list()
rho <- function(x) stats::cor(x$base, x$pred0, method = "spearman")
ci <- function(v) stats::quantile(v, c(0.025, 0.975), na.rm = TRUE, names = FALSE)
span <- function(v) minus(sprintf("%s to %s", f2(ci(v)[1]), f2(ci(v)[2])))
set.seed(10)
for (g in names(gk)) {
  fa <- fit_label("karst", gk[[g]]); fr <- fit_label("alfak", gk[[g]])
  A <- fig2d[[fa]]; R <- fig2d[[fr]]
  both <- intersect(unique(A$origin), unique(R$origin))
  a <- A[A$origin %in% both, ]; r <- R[R$origin %in% both, ]
  fig2d_shared[[fa]] <- a; fig2d_shared[[fr]] <- r
  ia <- split(seq_len(nrow(a)), a$origin); ir <- split(seq_len(nrow(r)), r$origin)
  boot <- replicate(4000, { o <- sample(both, replace = TRUE); c(rho(a[unlist(ia[o]), ]), rho(r[unlist(ir[o]), ])) })
  fact(sprintf("f2ds_both_%s", g), length(both))
  fact(sprintf("f2ds_only_%s_ks", g), length(setdiff(unique(A$origin), both)))
  fact(sprintf("f2ds_only_%s_ak", g), length(setdiff(unique(R$origin), both)))
  fact(sprintf("wsps_%s_ks", g), f2(rho(a))); fact(sprintf("wsps_%s_ak", g), f2(rho(r)))
  fact(sprintf("wsps_ci_%s_ks", g), span(boot[1, ])); fact(sprintf("wsps_ci_%s_ak", g), span(boot[2, ]))
  fact(sprintf("wsps_diff_%s", g), f2(rho(r) - rho(a)))
  fact(sprintf("wsps_diff_ci_%s", g), span(boot[2, ] - boot[1, ]))
  fact(sprintf("dratios_%s_ks", g), f2(stats::median(a$pred0 / a$base)))
  fact(sprintf("dratios_%s_ak", g), f2(stats::median(r$pred0 / r$base)))
  fact(sprintf("wsps_extra_%s_ks", g), f2(rho(A[!A$origin %in% both, ])))
  fact(sprintf("f2ds_extra_n_%s_ks", g), sum(!A$origin %in% both))
}
# alfak leaves out an origin that KARST keeps only where every alfak fit has CV <= 0
sc_lab <- salehi_scores_labelled(tab_dir)
sc_lab$origin <- origin_of(sc_lab$fi)
for (g in names(gk)) {
  fr <- fit_label("alfak", gk[[g]])
  extra <- setdiff(unique(fig2d[[fit_label("karst", gk[[g]])]]$origin), unique(fig2d[[fr]]$origin))
  x <- sc_lab[sc_lab$fit == fr & sc_lab$origin %in% extra, ]
  best <- tapply(x$xv, x$origin, function(v) suppressWarnings(max(v, na.rm = TRUE)))
  if (length(best) != length(extra) || any(best > 0)) stop("expected alfak's CV <= 0 at every origin only KARST keeps")
}
f2f_tab <- f2f_mine

# ---------------------------------------------------------------- Fig. 2d with the sampling noise held fixed
nz <- tsv("fig2d_noise/fig2d_noise.tsv")
nzd <- tsv("fig2d_noise/fig2d_noise_differences.tsv")
nset <- c("every trajectory" = "tp2", "one interval (2 passages)" = "i1", "3-10 passages" = "all")
narm <- c(karst = "ks", karst_pairwise = "pw", karst_state_space = "ss", alfak = "ak", noise = "noise")
nmeas <- function(v) ifelse(v == "raw", "raw", "fixed")
for (i in seq_len(nrow(nz))) fact(sprintf("nz_%s_%s_%s", nset[[nz$subset[i]]], narm[[nz$arm[i]]], nmeas(nz$measure[i])),
                                  minus(fz(nz$rho[i])))
fact("nz_noise_lo", f2(min(nz$rho[nz$arm == "noise"]))); fact("nz_noise_hi", f2(max(nz$rho[nz$arm == "noise"])))
for (s in unique(nz$subset)) fact(sprintf("nz_n_%s", nset[[s]]), nz$rows[nz$subset == s][1])
for (i in seq_len(nrow(nzd))) fact(sprintf("nzd_%s_%s_%s", nset[[nzd$subset[i]]], narm[[nzd$arm[i]]], nmeas(nzd$measure[i])),
                                   minus(sprintf("%s (%s to %s)", fz(nzd$difference_from_alfak[i]), fz(nzd$lo[i]), fz(nzd$hi[i]))))
fig2d_noise <- nz[c("group", "subset", "rows", "arm", "measure", "rho", "lo", "hi")]

# ---------------------------------------------------------------- forecasts against later passages
source(file.path(here, "build/horizon_data.R"), local = TRUE)

# ---------------------------------------------------------------- KARST's own simulation benchmark
# Held-out split, core scenarios, five wavelengths; KARST (default model) and alfak at
# minobs 5, 10 and 20 (keys default, alfak5, alfak10, alfak20; null = no differences).
nw <- jsonlite::fromJSON(file.path(here, "data/own_summary.json"), simplifyDataFrame = TRUE)
cvg <- jsonlite::fromJSON(file.path(here, "data/own_coverage.json"))
# the summaries may be made on the HPC from the round's folder (500 landscapes): they
# carry the round they were made from
if (!identical(nw$round, own_round) || !identical(cvg$round, own_round))
  stop("data/own_summary.json and data/own_coverage.json must be made from round ", own_round,
       " (KARST_OWN_ROUND when they are made)")
waves <- nw$waves
AK <- c(alfak5 = "5", alfak10 = "10", alfak20 = "20")
fitted <- c("default", names(AK))
grab <- function(lst, d, w = waves) unlist(lapply(w, function(x) lst[[x]][d]))
rng <- function(v, digits = 2) sprintf(paste0("%.", digits, "f–%.", digits, "f"), min(v), max(v))
fact("own_n_waves", length(waves))
fact("own_ks_lo", f2(min(grab(nw$ratio$default, 1:3)))); fact("own_ks_hi", f2(max(grab(nw$ratio$default, 1:3))))
fact("own_ks_far_lo", f2(min(grab(nw$ratio$default, 4:5)))); fact("own_ks_far_hi", f2(max(grab(nw$ratio$default, 4:5))))
fact("own_dir_ks_lo", f2(min(grab(nw$direction$default, 1:3)))); fact("own_dir_ks_hi", f2(max(grab(nw$direction$default, 1:3))))
fact("own_dir_ks_d1_lo", f2(min(grab(nw$direction$default, 2)))); fact("own_dir_ks_d1_hi", f2(max(grab(nw$direction$default, 2))))
# alfak: each minobs, and the range over all three
ak_ratio <- unlist(lapply(names(AK), function(m) grab(nw$ratio[[m]], 1:3)))
ak_dir <- unlist(lapply(names(AK), function(m) grab(nw$direction[[m]], 1:3)))
fact("own_ak_lo", f2(min(ak_ratio, na.rm = TRUE))); fact("own_ak_hi", sprintf("%.0f", max(ak_ratio, na.rm = TRUE)))
fact("own_dir_ak_lo", f2(min(ak_dir, na.rm = TRUE))); fact("own_dir_ak_hi", f2(max(ak_dir, na.rm = TRUE)))
for (m in names(AK)) {
  k <- AK[[m]]
  r <- grab(nw$ratio[[m]], 1:3)
  fact(sprintf("own_ak%s_lo", k), f2(min(r, na.rm = TRUE))); fact(sprintf("own_ak%s_hi", k), sprintf("%.1f", max(r, na.rm = TRUE)))
  d <- grab(nw$direction[[m]], 1:3)
  fact(sprintf("own_dir_ak%s_lo", k), f2(min(d, na.rm = TRUE))); fact(sprintf("own_dir_ak%s_hi", k), f2(max(d, na.rm = TRUE)))
  fact(sprintf("own_below_ak%s", k), nw$below_null[[m]]$below)
  fact(sprintf("own_ds_below_ak%s", k), nw$per_dataset[[m]]$below)
  fact(sprintf("own_land_below_ak%s", k), sum(nw$ratio_land$method == m & nw$ratio_land$ratio < 1))
}
fact("own_below_total", nw$below_null$default$total)
fact("own_below_ks", nw$below_null$default$below)
# replicates: each held-out landscape, distances 0-4
rl <- nw$ratio_land
fact("own_land_total", sum(rl$method == "default"))
fact("own_land_below_ks", sum(rl$method == "default" & rl$ratio < 1))
fact("own_land_ks_lo", f2(min(rl$ratio[rl$method == "default"]))); fact("own_land_ks_hi", f2(max(rl$ratio[rl$method == "default"])))
dlnd <- nw$direction_land
fact("own_land_dir_ks_lo", f2(min(dlnd$direction[dlnd$method == "default"])))
fact("own_land_dir_ak_hi", f2(max(dlnd$direction[dlnd$method %in% names(AK)])))
# per dataset and distance (one landscape, one design)
fact("own_ds_total", nw$per_dataset$default$total)
fact("own_ds_below_ks", nw$per_dataset$default$below)
# fits, failures, time
st <- nw$status
st_ks <- st[st$method == "karst_sparse_joint_balance", ]
fact("own_ks_failed", sum(st_ks$failed)); fact("own_ks_hours", sprintf("%.1f", sum(st_ks$seconds_total) / 3600))
fact("own_datasets", sum(st_ks$fits))
fact("own_land_per_wave", sum(st_ks$fits) / length(waves) / 8L)   # datasets per wavelength / sampling designs
for (m in names(AK)) {
  x <- st[st$method == paste0("alfak_minobs", AK[[m]]), ]
  if (sum(x$fits) != sum(st_ks$fits)) stop("alfak minobs ", AK[[m]], " lacks fits")
  fact(sprintf("own_fail_ak%s", AK[[m]]), sum(x$failed))
  fact(sprintf("own_fail_ak%s_l02", AK[[m]]), sum(x$failed[x$wave == "w0.2"]))
}
own_m <- read.csv(file.path(own_dir, "metrics_heldout.csv"), stringsAsFactors = FALSE)
own_m <- unique(own_m[own_m$role == "core" & own_m$scoreboard & own_m$method == "karst_sparse_joint_balance", c("dataset_id", "seconds")])
fact("own_ks_median_s", sprintf("%.0f", stats::median(own_m$seconds)))
own_detail <- vapply(own_m$dataset_id, function(id) readRDS(file.path(own_dir, "fits",
  paste0(id, "__karst_sparse_joint_balance.rds")))$detail, "")
fact("own_ks_notaccepted", sum(grepl("convergence=1", own_detail, fixed = TRUE)))
# wavelength 0.2, the class added to the held-out split (distances 0-2)
fact("own_ks_l02", rng(grab(nw$ratio$default, 1:3, "w0.2")))
fact("own_ak_l02", rng(unlist(lapply(names(AK), function(m) grab(nw$ratio[[m]], 1:3, "w0.2"))), 1))
fact("own_dir_ks_l02", rng(grab(nw$direction$default, 1:3, "w0.2")))
fact("own_dir_ak_l02", rng(unlist(lapply(names(AK), function(m) grab(nw$direction[[m]], 1:3, "w0.2")))))
# coverage of the nominal 95% intervals (build/own_coverage.R)
bo <- cvg$by_observed
fact("cov_model_obs", pct(bo$model[bo$observed])); fact("cov_model_unobs", pct(bo$model[!bo$observed]))
fact("cov_cal_obs", pct(bo$calibrated[bo$observed])); fact("cov_cal_unobs", pct(bo$calibrated[!bo$observed]))
fact("cov_cal_lo", sub("%", "", pct(min(cvg$by_cell$calibrated)), fixed = TRUE)); fact("cov_cal_hi", pct(max(cvg$by_cell$calibrated)))
# the sampling designs (benchmark/sparse_two_timepoint/config.R): cells at each time point, days apart
own_ix <- read.csv(file.path(own_dir, "dataset_index_heldout.csv"), stringsAsFactors = FALSE)
own_ix <- own_ix[own_ix$scoreboard & own_ix$role == "core", ]
dcells <- as.integer(unlist(regmatches(own_ix$scenario, gregexpr("(?<=_)\\d+(?=_)", own_ix$scenario, perl = TRUE))))
fact("own_cells_lo", min(dcells)); fact("own_cells_hi", max(dcells))
ddays <- as.integer(sub("^.*_(\\d+)d$", "\\1", own_ix$scenario))
fact("own_days_lo", min(ddays)); fact("own_days_hi", format(max(ddays), big.mark = ","))
# sparsity of the simulated data (not of any fit): per held-out core dataset, the share of
# observed karyotypes seen in one cell and at both time points; median over datasets
own_sp <- t(vapply(own_ix$dataset_id, function(id) {
  cm <- readRDS(file.path(own_dir, "datasets", paste0(id, ".rds")))$counts
  tot <- rowSums(cm); o <- tot > 0
  c(single = mean(tot[o] == 1), both = mean(cm[o, 1] > 0 & cm[o, 2] > 0))
}, numeric(2)))
if (nrow(own_sp) != sum(st_ks$fits)) stop("sparsity: expected one row per held-out core dataset")
fact("own_single", pct(stats::median(own_sp[, "single"]))); fact("own_both", pct(stats::median(own_sp[, "both"])))
# alfak at each minobs and wavelength, distances 0-2 (pooled error ratio)
wtag <- function(w) sub(".", "", sub("^w", "l", w), fixed = TRUE)
for (m in names(AK)) for (w in waves) fact(sprintf("own_ak%s_%s", AK[[m]], wtag(w)), rng(grab(nw$ratio[[m]], 1:3, w), 1))
# the wavelength-0.2 landscapes: change between the time points (total variation of the
# sampled counts) and share of the largest clone, median over each landscape's 8 designs;
# a landscape "replaces" its clones at a total variation of 0.9 or more, "stays one
# clone" when the largest clone holds 90% or more and the total variation is 0.1 or less
l02 <- own_ix[own_ix$wavelength_class == "w0.2", ]
lt <- aggregate(cbind(total_variation, top_fraction) ~ landscape_id, l02, stats::median)
n_rep <- sum(lt$total_variation >= 0.9)
n_one <- sum(lt$top_fraction >= 0.9 & lt$total_variation <= 0.1)
fact("own_l02_n", nrow(lt)); fact("own_l02_replaced", n_rep); fact("own_l02_onecl", n_one)
fact("own_l02_ds", nrow(l02))
fact("own_l02_turnover", nrow(lt) - n_rep - n_one)
# 95% intervals of the pooled error ratios (bootstrap over the landscapes of a wavelength),
# distances 0-2: the highest upper end of KARST's, the lowest lower end of alfak's
ci_mat <- function(x) if (is.matrix(x)) x else do.call(rbind, x)   # rows d0-d4, columns lower and upper end
ci_ends <- function(key, end) unlist(lapply(waves, function(w) ci_mat(nw$ratio_ci[[key]][[w]])[1:3, end]))
fact("own_ks_ci_hi", f2(max(ci_ends("default", 2))))
fact("own_ak_ci_lo", f2(min(unlist(lapply(names(AK), ci_ends, end = 1)))))
fact("own_n_boot", format(nw$n_boot, big.mark = ","))
# karyotypes observed per dataset (median over the core datasets of a wavelength)
for (w in waves) fact(sprintf("own_kary_%s", wtag(w)),
                      sprintf("%.0f", stats::median(own_ix$n_karyotypes[own_ix$wavelength_class == w])))
vs_of <- function(m) unlist(nw$designs[[m]][nw$designs[[m]]$scenario == "very_sparse_50_50_180d", waves])
fact("own_vs_ks", rng(vs_of("default")))
fact("own_vs_ak", rng(unlist(lapply(names(AK), vs_of)), 1))
own <- list(waves = waves, ratio = nw$ratio[fitted], direction = nw$direction[fitted],
            ratio_land = nw$ratio_land[nw$ratio_land$method %in% fitted, ], direction_land = nw$direction_land,
            design_land = nw$design_land, designs = nw$designs[fitted], cells = nw$cells,
            ratio_ci = nw$ratio_ci[fitted], direction_ci = nw$direction_ci[fitted])

# ---------------------------------------------------------------- the two simulated ground truths
# in an environment of its own: its working variables must not replace this
# script's tables (it reports only through `fact`)
local(source(file.path(here, "build/truth_sims.R"), local = TRUE))

# ---------------------------------------------------------------- Part 2 table: how many times better
# The fold of each pair of values on the page, computed from the values as shown:
#   hi  (higher is better)  KARST / alfak
#   lo  (lower is better)   alfak / KARST
#   lr  (log score per cell over the same "no change")  exp(KARST - alfak), the ratio of
#       the likelihood per cell a later passage has under the two forecasts
#   lrd (a paired difference KARST - alfak of such a log score)  exp(difference)
# Above 1 KARST is better; the page names the better method and gives the fold as 1 or
# more. No fold where a ratio would be of a value near zero (0.10 or less for hi, 0 for
# lo). Facts: fx_<row>_<design> (text), fxw_<row>_<design> (ks, ak, eq or na: the
# colour), fxn_<row>_<design> (the number alone, for sentences).
fact_num <- function(key) {
  v <- regmatches(facts[[key]], regexpr("[−-]?[0-9][0-9,]*\\.?[0-9]*", facts[[key]]))
  as.numeric(gsub(",", "", sub("−", "-", v, fixed = TRUE)))
}
fold_fact <- function(row, design, ks, ak = NULL, rule) {
  a <- fact_num(ks); b <- if (is.null(ak)) NA_real_ else fact_num(ak)
  f <- switch(rule,
              hi = if (min(a, b) > 0.1) a / b else NA_real_,
              lo = if (min(a, b) > 0) b / a else NA_real_,
              lr = exp(a - b),
              lrd = exp(a))
  num <- function(x) if (x < 100) sprintf("%.1f", x) else sprintf("%.0f", x)
  key <- paste(row, design, sep = "_")
  if (is.na(f)) {
    fact(paste0("fx_", key), "–"); fact(paste0("fxw_", key), "na"); fact(paste0("fxn_", key), "–")
  } else if (f >= 1.05) {
    fact(paste0("fx_", key), paste0("KARST ", num(f), "×")); fact(paste0("fxw_", key), "ks"); fact(paste0("fxn_", key), num(f))
  } else if (f <= 1 / 1.05) {
    fact(paste0("fx_", key), paste0("alfak ", num(1 / f), "×")); fact(paste0("fxw_", key), "ak"); fact(paste0("fxn_", key), num(1 / f))
  } else {
    fact(paste0("fx_", key), "≈ 1×"); fact(paste0("fxw_", key), "eq"); fact(paste0("fxn_", key), "1.0")
  }
}
# row, rule, then the facts of KARST and alfak with 2 time points and with all (NULL: none)
fold_rows <- list(
  list("r", "hi", "abm_r_w4_2_ks", "abm_r_w4_2_ak", "abm_r_w8_all_ks", "abm_r_w8_all_ak"),
  list("r2", "hi", "abm_R2_w4_2_ks", "abm_R2_w4_2_ak", "abm_R2_w8_all_ks", "abm_R2_w8_all_ak"),
  list("nn08", "hi", "nn_l08_ks", "nn_l08_ak", "nn_l08_all_ks", "nn_l08_all_ak"),
  list("nn16", "hi", "nn_l16_ks", "nn_l16_ak", NULL, NULL),
  list("mis", "hi", "mis_r_w8_2_ks", "mis_r_w8_2_ak", "mis_r_w8_all_ks", "mis_r_w8_all_ak"),
  list("fe", "hi", "abm_fe_w4_2_ks", "abm_fe_w4_2_ak", "abm_fe_w8_all_ks", "abm_fe_w8_all_ak"),
  list("mae", "lo", "mae_w8_2_ks", "mae_w8_2_ak", "mae_w8_all_ks", "mae_w8_all_ak"),
  list("f2f", "hi", "f2f_ws_2_ks", "f2f_ws_2_ak", "f2f_ws_all_ks", "f2f_ws_all_ak"),
  list("wsp", "hi", "wsp_2_ks", "wsp_2_ak", "wsp_all_ks", "wsp_all_ak"),
  list("wsps", "hi", "wsps_2_ks", "wsps_2_ak", "wsps_all_ks", "wsps_all_ak"),
  list("nzraw", "hi", "nz_tp2_ks_raw", "nz_tp2_ak_raw", "nz_all_ks_raw", "nz_all_ak_raw"),
  list("nzfix", "hi", "nz_tp2_ks_fixed", "nz_tp2_ak_fixed", "nz_all_ks_fixed", "nz_all_ak_fixed"),
  list("hz15", "lr", "hz_gv_d15_ks", "hz_gv_d15_ak", "hza_gv_d15_anch", "hza_gv_d15_ak"),
  list("hzws", "hi", "hz_closer_d15_ks", "hz_closer_d15_ak", NULL, NULL),
  list("nov", "hi", "sal_nov_2_ks", "sal_nov_2_ak", "sal_nov_all_ks", "sal_nov_all_ak"),
  list("novp", "hi", "f3_f_2_ks", "f3_f_2_ak", "f3_f_all_ks", "f3_f_all_ak"),
  list("time", "lo", "t_abm_2_ks", "t_abm_2_ak", "t_abm_all_ks", "t_abm_all_ak"),
  list("mem", "lo", "mem_abm_2_ks", "mem_abm_2_ak", "mem_abm_all_ks", "mem_abm_all_ak"),
  list("fail", "lo", "fail_abm_2_ks", "fail_abm_2_ak", "fail_abm_all_ks", "fail_abm_all_ak"))
for (r in fold_rows) {
  fold_fact(r[[1]], "2", r[[3]], r[[4]], r[[2]])
  if (!is.null(r[[5]])) fold_fact(r[[1]], "all", r[[5]], r[[6]], r[[2]])
}
# paired differences KARST - alfak of the log score per cell, every horizon
fold_fact("hzall", "2", "hz_d_all", rule = "lrd")
fold_fact("hzall", "all", "hza_d_anch", rule = "lrd")
# KARST's own benchmark: alfak's error ÷ KARST's per wavelength and distance 0-2 (both
# against the same null), alfak at its best minobs in each
own_fold <- unlist(lapply(waves, function(w) {
  k <- grab(nw$ratio$default, 1:3, w)
  a <- do.call(rbind, lapply(names(AK), function(m) grab(nw$ratio[[m]], 1:3, w)))
  apply(a, 2, min, na.rm = TRUE) / k
}))
fact("own_fold_lo", sprintf("%.1f", min(own_fold))); fact("own_fold_hi", sprintf("%.1f", max(own_fold)))
fact("own_fold_med", sprintf("%.1f", stats::median(own_fold))); fact("own_fold_n", length(own_fold))
if (min(own_fold) <= 1) stop("Part 2: KARST's own benchmark no longer has KARST better in every cell; update the page")
# the sentence "In folds" of Part 2 names the better method: check that it still is
need <- c(r_2 = "ks", fe_2 = "ks", hz15_2 = "ks", hzall_2 = "ks", nov_2 = "ks", time_2 = "ks", mem_2 = "ks",
          wsp_2 = "ak", wsp_all = "ak", mae_2 = "ak")
bad <- names(need)[vapply(names(need), function(k) facts[[paste0("fxw_", k)]] != need[[k]], logical(1))]
if (length(bad)) stop("Part 2, 'In folds' names the wrong method for: ", paste(bad, collapse = ", "))

# ---------------------------------------------------------------- what the CV score is compared with
# (benchmark/paper/docs/xv_target_6ae2a24_Ver2.md; tables of
# scripts/xv_target_report.R in analysis_xv_targets/). Targets: "own" is
# KARST's default (its estimate from all the data), "alfak_target" alfak's
# targets lent to KARST, "own_target" each karyotype's own counts resampled
# once (karst 1.1.4, as_alfak(xval_target = "own")), "own_point" the same
# without resampling.
xvt_dir <- file.path(repo, "benchmark/paper", paste0("results_", round), "analysis_xv_targets")
xvt <- function(name) utils::read.delim(file.path(xvt_dir, paste0(name, ".tsv")), check.names = FALSE,
                                        stringsAsFactors = FALSE)
XVT <- c(model = "own", alfak = "alfak_target", owncount = "own_target", ownpoint = "own_point")
# two decimals, a minus sign, no "-0.00"
f2s <- function(x) {
  s <- sprintf("%.2f", x)
  if (s == "-0.00") s <- "0.00"
  sub("^-", "\u2212", s)
}
sc <- xvt("scores")
for (src in c("salehi", "abm")) {
  for (g in names(gk)) {
    for (t in c("alfak", "owncount", "ownpoint")) {
      r <- one(sc, xv = XVT[[t]], source = src, method = "karst", group = gk[[g]])
      fact(sprintf("cvt_%s_%s_%s", t, src, g), sprintf("%s (%s)", f2s(r$score_median), pct(r$score_pos)))
      if (t == "owncount") {
        fact(sprintf("cvt_model_%s_%s", src, g), sprintf("%s (%s)", f2s(r$own_median), pct(r$own_pos)))
        fact(sprintf("cvt_ak_%s_%s", src, g), sprintf("%s (%s)", f2s(r$alfak_own_median), pct(r$alfak_own_pos)))
      }
    }
  }
}
ts <- xvt("truth_scores")
for (g in names(gk)) {
  for (t in c("alfak", "owncount", "ownpoint")) {
    r <- one(ts, xv = XVT[[t]], source = "abm", method = "karst", group = gk[[g]])
    fact(sprintf("cvt_track_%s_%s", t, g), f2(r$score_within))
    if (t == "owncount") {
      fact(sprintf("cvt_track_model_%s", g), f2(r$own_within))
      fact(sprintf("cvt_track_ak_%s", g), f2(r$alfak_within))
    }
  }
}
tt <- xvt("truth_targets")
tmap <- c(owncount = "own", ownpoint = "own_point", model = "model", ak = "alfak")
for (g in names(gk)) {
  for (nm in names(tmap)) {
    r <- one(tt, source = "abm", method = "karst", group = gk[[g]], w = 0.8, target = tmap[[nm]])
    fact(sprintf("cvt_truth_%s_%s", nm, g), f2(r$median))
  }
}
sw <- xvt("fig2d_swap")
for (g in names(gk)) {
  for (t in names(XVT)) {
    r <- one(sw, xv = XVT[[t]], group = gk[[g]], rows_from = "each its own selection")
    fact(sprintf("cvt_f2d_%s_%s", t, g), f3(r$KARST))
    if (t == "model") fact(sprintf("cvt_f2d_ak_%s", g), f3(r$alfak))
    k <- one(sw, xv = XVT[[t]], group = gk[[g]], rows_from = "KARST selection")
    fact(sprintf("cvt_f2dk_%s_%s", t, g), sprintf("%s / %s", f3(k$KARST), f3(k$alfak)))
  }
  e <- one(sw, xv = "own", group = gk[[g]], rows_from = "every row both have")
  fact(sprintf("cvt_f2d_all_%s", g), sprintf("%s / %s", f3(e$KARST), f3(e$alfak)))
  fact(sprintf("cvt_f2d_all_ci_%s", g), sub("^-", "\u2212", gsub(" to -", " to \u2212", e$interval)))
}
with_runs <- c("model", "alfak", "owncount")
ks_fit <- c("2" = "KARST 2 time points", all = "KARST all time points")
ak_fit <- c("2" = paste(LAB$ak, G2), all = paste(LAB$ak, GA))
f2f_x <- xvt("compare_fig2f"); f2c_x <- xvt("compare_fig2c"); f3_x <- xvt("compare_fig3ef"); f456_x <- xvt("compare_fig456")
f456_x <- f456_x[!is.na(f456_x$agrees), ]
for (g in names(gk)) {
  for (t in with_runs) {
    fact(sprintf("cvt_f2f_%s_%s", t, g), f2(one(f2f_x, xv = XVT[[t]], fit = ks_fit[[g]], metric = "wasserstein")$win))
    fact(sprintf("cvt_f2c_%s_%s", t, g), sprintf("%.0f°", one(f2c_x, xv = XVT[[t]], fit = ks_fit[[g]])$median_of_medians))
    fact(sprintf("cvt_f3_%s_%s", t, g), f2(one(f3_x, xv = XVT[[t]], fit = ks_fit[[g]], rule = "paper")$f_significant))
    a <- f456_x[f456_x$xv == XVT[[t]] & f456_x$arm_label == ks_fit[[g]], ]
    fact(sprintf("cvt_f456_%s_%s", t, g), sprintf("%d/%d", sum(a$agrees), nrow(a)))
  }
  fact(sprintf("cvt_f2f_ak_%s", g), f2(one(f2f_x, xv = "own", fit = ak_fit[[g]], metric = "wasserstein")$win))
  fact(sprintf("cvt_f2c_ak_%s", g), sprintf("%.0f°", one(f2c_x, xv = "own", fit = ak_fit[[g]])$median_of_medians))
  fact(sprintf("cvt_f3_ak_%s", g), f2(one(f3_x, xv = "own", fit = ak_fit[[g]], rule = "paper")$f_significant))
  a <- f456_x[f456_x$xv == "own" & f456_x$arm_label == ak_fit[[g]], ]
  fact(sprintf("cvt_f456_ak_%s", g), sprintf("%d/%d", sum(a$agrees), nrow(a)))
}

# the page's sentences on these tables: check that they still hold
num1 <- function(key) as.numeric(sub("\u2212", "-", sub("^([^ /°(]+).*$", "\\1", facts[[key]])))
for (g in names(gk)) {
  if (!(num1(sprintf("cvt_f2c_owncount_%s", g)) < num1(sprintf("cvt_f2c_model_%s", g)) &&
        num1(sprintf("cvt_f2f_owncount_%s", g)) > num1(sprintf("cvt_f2f_model_%s", g)) &&
        num1(sprintf("cvt_f3_owncount_%s", g)) > num1(sprintf("cvt_f3_model_%s", g)) &&
        as.numeric(sub("/.*", "", facts[[sprintf("cvt_f456_owncount_%s", g)]])) >
          as.numeric(sub("/.*", "", facts[[sprintf("cvt_f456_model_%s", g)]])))) {
    stop("cvtargets: Fig. 2c, 2f, 3 and 4-6 no longer all improve with the own-count target (", g, ")")
  }
}
if (!(num1("cvt_f2d_alfak_2") > num1("cvt_f2d_model_2") && num1("cvt_f2d_alfak_2") < num1("cvt_f2d_ak_2"))) {
  stop("cvtargets: the Fig. 2d gap with alfak's targets no longer shrinks")
}
if (!(num1("cvt_truth_owncount_2") > num1("cvt_truth_ak_2") && num1("cvt_track_owncount_2") < num1("cvt_track_ak_2"))) {
  stop("cvtargets: the own-count target is no longer closer to the truth, or its score no longer tracks worse")
}

# ---------------------------------------------------------------- version B: alfak aligned to KARST
# (benchmark/paper/docs/align_karst_6ae2a24.md; scripts/align_report.R writes
# analysis_align_compare/, A and B side by side with a column `version`;
# scripts/align_check_fig6.R the sources of Fig. 6's dominant karyotypes).
rdir <- file.path(repo, "benchmark/paper", paste0("results_", round))
alb_dir <- file.path(rdir, "analysis_align_compare")
alb <- function(name) utils::read.delim(file.path(alb_dir, paste0(name, ".tsv")), check.names = FALSE,
                                        stringsAsFactors = FALSE)
arm_key <- c(ks = "karst", ak = "alfak")
pair2 <- function(a, b, fmt = f2) sprintf("%s / %s", fmt(a), fmt(b))
pf_s <- alb("paired_forecast_salehi"); pf_a <- alb("paired_forecast_abm"); pl <- alb("paired_landscape")
f2f_b <- alb("fig2f"); f2c_b <- alb("fig2c"); f2d_b <- alb("fig2d"); f3_b <- alb("fig3ef"); f456_b <- alb("fig456")
f456_b <- f456_b[!is.na(f456_b$agrees), ]
dom <- list(A = utils::read.delim(file.path(rdir, "analysis/fig456/fig6_dominance.tsv")),
            B = utils::read.delim(file.path(rdir, "align_karst/analysis/fig456/fig6_dominance.tsv")))
num <- list()
for (v in c("A", "B")) {
  for (g in names(gk)) {
    r <- one(pf_s, version = v, fit = ks_fit[[g]], reference = ak_fit[[g]], metric = "wasserstein")
    fact(sprintf("alb_sp_%s_%s", v, g), pair2(r$fwin_a2, r$fwin_ref)); num[[sprintf("sp_%s_%s", v, g)]] <- c(r$fwin_a2, r$fwin_ref)
    x <- pf_a[pf_a$version == v & pf_a$fit == ks_fit[[g]] & pf_a$reference == ak_fit[[g]] & pf_a$metric == "wasserstein", ]
    fact(sprintf("alb_af_%s_%s", v, g), pair2(mean(x$fwin_a2), mean(x$fwin_ref)))
    num[[sprintf("af_%s_%s", v, g)]] <- c(mean(x$fwin_a2), mean(x$fwin_ref))
    r <- one(pl, version = v, fit = ks_fit[[g]], reference = ak_fit[[g]], window = 4, w = 0.8)
    fact(sprintf("alb_al_%s_%s", v, g), pair2(r$r_a2, r$r_ref)); num[[sprintf("al_%s_%s", v, g)]] <- c(r$r_a2, r$r_ref)
    k <- one(f2f_b, version = v, fit = ks_fit[[g]], metric = "wasserstein"); a <- one(f2f_b, version = v, fit = ak_fit[[g]], metric = "wasserstein")
    fact(sprintf("alb_f2f_%s_%s", v, g), pair2(k$win, a$win)); fact(sprintf("alb_n_%s_%s", v, g), sprintf("%d / %d", k$n, a$n))
    num[[sprintf("n_%s_%s", v, g)]] <- c(k$n, a$n)
    k <- one(f2c_b, version = v, fit = ks_fit[[g]]); a <- one(f2c_b, version = v, fit = ak_fit[[g]])
    fact(sprintf("alb_f2c_%s_%s", v, g), sprintf("%.0f° / %.0f°", k$median_of_medians, a$median_of_medians))
    num[[sprintf("f2c_%s_%s", v, g)]] <- c(k$median_of_medians, a$median_of_medians)
    k <- one(f2d_b, version = v, fit = ks_fit[[g]]); a <- one(f2d_b, version = v, fit = ak_fit[[g]])
    fact(sprintf("alb_f2d_%s_%s", v, g), pair2(k$spearman, a$spearman))
    k <- one(f3_b, version = v, fit = ks_fit[[g]], rule = "paper"); a <- one(f3_b, version = v, fit = ak_fit[[g]], rule = "paper")
    fact(sprintf("alb_f3_%s_%s", v, g), pair2(k$f_significant, a$f_significant))
    ag <- vapply(c(ks_fit[[g]], ak_fit[[g]]), function(fl) {
      x <- f456_b[f456_b$version == v & f456_b$arm_label == fl, ]
      sprintf("%d/%d", sum(x$agrees), nrow(x))
    }, "")
    fact(sprintf("alb_f456_%s_%s", v, g), paste(ag, collapse = " · "))
    num[[sprintf("f456_%s_%s", v, g)]] <- as.numeric(sub("/.*", "", ag))
    d <- dom[[v]]
    sw <- d$share_switching[match(paste0(arm_key, "_", g), d$arm)]
    fact(sprintf("alb_f6_%s_%s", v, g), pair2(sw[1], sw[2]))
  }
  x <- pl[pl$version == v & pl$fit == ks_fit[["2"]] & pl$reference == ak_fit[["2"]], ]
  fact(sprintf("alb_alwin_%s", v), sprintf("%s–%s", f2(min(x$r_win)), f2(max(x$r_win))))
}
fact("alb_f6_paper", f2(dom$A$share_switching[dom$A$arm == "paper"]))
# how much the ABM forecasts move between the versions, per passage: paired
# over every input (KARST and alfak), and Fig. 1g's CV-selected shares
kk <- c("fit", "reference", "window", "metric", "passage")
m <- merge(pf_a[pf_a$version == "A", ], pf_a[pf_a$version == "B", ], by = kk)
pf_move <- max(abs(c(m$fwin_a2.x - m$fwin_a2.y, m$fwin_ref.x - m$fwin_ref.y)))
fact("alb_pf_move", f2(pf_move))
g1 <- stats::aggregate(fwin ~ version + fit + window + w + passage, alb("fig1g"), mean)
m <- merge(g1[g1$version == "A", ], g1[g1$version == "B", ], by = c("fit", "window", "w", "passage"))
ks_rows <- grepl("^KARST", m$fit)
fact("alb_f1g_move_ks", f2(max(abs(m$fwin.x - m$fwin.y)[ks_rows])))
fact("alb_f1g_move_ak", f2(max(abs(m$fwin.x - m$fwin.y)[grepl("^alfak", m$fit)])))
if (pf_move >= 0.05) stop("alignb: the paired ABM forecasts now move by ", pf_move, " between the versions")
# version B's lists (scripts/align_summary.R, analysis_align_compare/lists.tsv)
li <- alb("lists")
for (s in c("abm", "misseg", "salehi")) {
  fact(sprintf("alb_E_%s", s), format(round(one(li, source = s, fit = "KARST")$E_median, -3), big.mark = ","))
  fact(sprintf("alb_krig_%s", s), pct(one(li, source = s, fit = "alfak")$kriged_share_median))
}
fact("alb_E_max", sprintf("%.1f", max(li$E_max) / 1e6))
tasks_b <- readRDS(file.path(rdir, "align_karst/align_tasks.Rds"))
fact("alb_cpu", format(round(sum(tasks_b$inputs$seconds, na.rm = TRUE) / 3600), big.mark = ","))
# Fig. 6: where the dominant karyotype at the lowest rate lies (A: outside the
# frequent karyotypes and their neighbours; B: two steps from the observed)
dsrc <- list(A = readRDS(file.path(rdir, "fig6_dominant_source.Rds")),
             B = readRDS(file.path(rdir, "align_karst/fig6_dominant_source.Rds")))
for (v in c("A", "B")) {
  for (m in c("ks", "ak")) {
    x <- dsrc[[v]][dsrc[[v]]$rate == 1 & dsrc[[v]]$arm == paste0(arm_key[[m]], "_2"), ]
    edge <- if (v == "A") x$dist == "far" else x$dist == "2"
    fact(sprintf("alb_edge_%s_%s", v, m), sprintf("%d of %d", sum(edge), nrow(x)))
    fact(sprintf("alb_top_%s_%s", v, m), sprintf("%d of %d", sum(x$fitness_rank == 1), nrow(x)))
    if (mean(edge) < 0.8 || mean(x$fitness_rank == 1) < 0.8) {
      stop("alignb: Fig. 6's dominant karyotypes are no longer mostly the fittest at the list's edge (", v, ", ", m, ")")
    }
  }
}
xb <- dsrc$B[dsrc$B$rate == 1 & dsrc$B$arm == "alfak_2", ]
fact("alb_edge_krig", sprintf("%d of %d", sum(xb$source == "kriging" & xb$dist == "2"), nrow(xb)))
# the page's sentences on these tables: check that they still hold
for (v in c("A", "B")) for (g in names(gk)) {
  if (!(num[[sprintf("sp_%s_%s", v, g)]][1] > num[[sprintf("sp_%s_%s", v, g)]][2] &&
        num[[sprintf("al_%s_%s", v, g)]][1] > num[[sprintf("al_%s_%s", v, g)]][2] &&
        num[[sprintf("af_%s_%s", v, g)]][1] > num[[sprintf("af_%s_%s", v, g)]][2] &&
        num[[sprintf("f2c_%s_%s", v, g)]][1] < num[[sprintf("f2c_%s_%s", v, g)]][2])) {
    stop("alignb: KARST no longer leads alfak in forecasts, landscape and Fig. 2c (", v, ", ", g, ")")
  }
}
for (g in names(gk)) {
  if (!(num[[sprintf("n_B_%s", g)]][1] < num[[sprintf("n_A_%s", g)]][1])) stop("alignb: KARST's rule no longer keeps fewer trajectories in B (", g, ")")
  if (!(num[[sprintf("f456_B_%s", g)]][2] >= num[[sprintf("f456_A_%s", g)]][2] &&
        num[[sprintf("f456_B_%s", g)]][1] < num[[sprintf("f456_A_%s", g)]][1])) {
    stop("alignb: Fig. 4-6 agreement no longer rises for alfak and falls for KARST in B (", g, ")")
  }
}
if (any(li$kriged_share_median[li$fit == "alfak"] < 0.5)) stop("alignb: alfak's landscapes in B are no longer mostly Kriging")

# ---------------------------------------------------------------- write
out <- list(
  facts = facts,
  labels = LAB,
  own = own,
  acc = acc,
  supp2a = supp2a[, c("fit", "window", "w", "minobs", "n", grep("_(q10|median|q90)$", names(supp2a), value = TRUE))],
  mis_box = mis,
  fig1g = fig1g,
  fig2c = fig2c,
  fig2c_ref = fig2c_ref,
  fig2d = fig2d,
  fig2d_shared = fig2d_shared,
  fig2d_noise = fig2d_noise,
  fig2f = f2f_tab,
  fig3ef = sal_tab$novel,
  hz_gain = hz_gain,
  hz_types = hz_types,
  sal = sal_tab,
  perf = perf,
  conv = conv,
  dropped = dropped
)
dir.create(file.path(here, "data"), showWarnings = FALSE)
writeLines(toJSON(out, dataframe = "rows", digits = 6, auto_unbox = TRUE, na = "null"),
           file.path(here, "data/data.json"))
cat("facts:", length(facts), " bytes:", file.size(file.path(here, "data/data.json")), "\n")
