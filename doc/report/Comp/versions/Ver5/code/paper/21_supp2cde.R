# Supp. Fig. 2c-e of the paper on the benchmark's example simulation
# w_1p6_m_5e-05_rep_74 (lambda 1.6; the paper's legend says lambda 0.8, its
# code S05 and this benchmark use rep_74 at lambda 1.6).
#   2c  true against estimated fitness of the frequent karyotypes (both
#       centred), by minobs (columns) and number of time points (rows); the
#       paper highlights the clones whose rank order is inverted.
#   2d-e frequencies of the 8 most common karyotypes over the window,
#       observed (points) and projected from each bootstrap replicate's
#       frequencies at the first time point and fitness (minobs 20; median of
#       the replicates), windows of 2 (2d) and 8 (2e) time points.
# The same computation as Code/paper/scripts/example_abm.R, on the fits fetched
# by code/data/00_fetch_hpc.sh; the per-fit summaries are checked against the
# frozen supp2c_example.tsv and supp2de_example.tsv.
#
# Comp report: copied from Ver11's code/paper/21_supp2cde.R. Change: Supp.
# Fig. 2c has one least-squares line per method, in the method's colour; the
# line estimate = truth stays, dashed. The fits are read from Ver11's copy of
# the HPC-only frozen files (results/fetched, checked against MANIFEST.tsv).
source(file.path(Sys.getenv("COMP_ROOT", "."), "code", "lib", "common.R"))
source(file.path(comp_root, "code", "lib", "paper_bench.R"))
suppressPackageStartupMessages(library(patchwork))

id <- "w_1p6_m_5e-05_rep_74"
highlight <- c("2.2.2.2.2.2.2.2.2.2.2.2.2.2.2.2.2.2.2.1.2.2", "2.2.2.2.2.2.2.2.2.2.2.2.2.2.2.2.2.2.3.2.2.2")
sim <- read_rc_rds("data", "paper", "raw", "ABM", paste0(id, ".Rds"))
w <- 1.6
fits <- rbind(
  data.frame(fit = "KARST 2 time points", arm = "KARST", window = 2L, design = "w2_ends", folder = "karst", tp = "all"),
  data.frame(fit = "alfak dev2@f93b2d2 2 time points", arm = "alfak", window = 2L, design = "w2_ends", folder = "alfak", tp = "all"),
  data.frame(fit = "paper (alfak main@4ad82b0)", arm = "paper", window = 2L, design = NA, folder = "alfak_paper", tp = "all"),
  data.frame(fit = "KARST all time points", arm = "KARST", window = 8L, design = "w8_all", folder = "karst", tp = "all"),
  data.frame(fit = "alfak dev2@f93b2d2 all time points", arm = "alfak", window = 8L, design = "w8_all", folder = "alfak", tp = "all"),
  data.frame(fit = "paper (alfak main@4ad82b0)", arm = "paper", window = 8L, design = NA, folder = "alfak_paper", tp = "all"),
  data.frame(fit = "KARST 2 time points", arm = "KARST", window = 8L, design = "w8_ends", folder = "karst", tp = "ends"),
  data.frame(fit = "alfak dev2@f93b2d2 2 time points", arm = "alfak", window = 8L, design = "w8_ends", folder = "alfak", tp = "ends"))
fit_file <- function(i, m, name) {
  rel <- if (fits$folder[i] == "alfak_paper") {
    file.path("data", "reference", "paper", "processed", "ABM", id, sprintf("minobs_%s_ntp_%d", m, fits$window[i]), name)
  } else file.path(PAPER_ROUND, "fits", "abm", id, fits$design[i], fits$folder[i], paste0("minobs_", m), name)
  full <- file.path(v11_root, "results", "fetched", rel)
  if (!file.exists(full)) { message("no ", name, ": ", fits$fit[i], " window ", fits$window[i], " minobs ", m); return(NULL) }
  rc_fetched_path(rel)
}

## 2c ------------------------------------------------------------------------
c_rows <- do.call(rbind, lapply(seq_len(nrow(fits)), function(i) do.call(rbind, lapply(c(5, 10, 20), function(m) {
  path <- fit_file(i, m, "landscape.Rds")
  if (is.null(path)) return(NULL)
  ls <- readRDS(path); ls <- ls[ls$fq, ]
  if (!nrow(ls)) return(NULL)
  tru <- grf_fitness(ls$k, w, sim$true_landscape)
  data.frame(fit = fits$fit[i], arm = fits$arm[i], window = fits$window[i], tp = fits$tp[i], minobs = m, k = ls$k,
             est = ls$mean - mean(ls$mean), true = tru - mean(tru), hi = ls$k %in% highlight)
}))))
c_tab <- do.call(rbind, lapply(split(c_rows, c_rows[c("fit", "window", "minobs", "tp")], drop = TRUE), function(x) data.frame(
  fit = x$fit[1], arm = x$arm[1], window = x$window[1], tp = x$tp[1], minobs = x$minobs[1], frequent = nrow(x),
  pearson_r = if (nrow(x) > 2) round(stats::cor(x$true, x$est), 3) else NA_real_)))
frozen <- read_rc_tsv(PAPER_ROUND, "analysis", "abm", "supp2c_example.tsv")
# The frozen table also lists the window-2 "all time points" names (the same fits); compare on the fits drawn here.
fr_sel <- frozen[paste(frozen$fit, frozen$window) %in% paste(c_tab$fit, c_tab$window), ]
check_against(c_tab[c("fit", "window", "minobs", "frequent", "pearson_r")], fr_sel, c("fit", "window", "minobs"),
              c("frequent", "pearson_r"), tol = 1e-9, what = "Supp. Fig. 2c")
save_table(c_tab, "supp2c_example", "paper")
cp <- c_rows
cp$row <- factor(ifelse(cp$tp == "ends", "window of 8,\nfirst and last only", sprintf("%d samples", cp$window)),
                 c("2 samples", "8 samples", "window of 8,\nfirst and last only"))
cp$col <- factor(paste0("minobs = ", cp$minobs), paste0("minobs = ", c(5, 10, 20)))
cp$arm <- factor(cp$arm, ARM_LEVELS)
rl <- c_tab
rl$row <- factor(ifelse(rl$tp == "ends", "window of 8,\nfirst and last only", sprintf("%d samples", rl$window)), levels(cp$row))
rl$col <- factor(paste0("minobs = ", rl$minobs), levels(cp$col))
rl$arm <- factor(rl$arm, ARM_LEVELS)
rl <- rl[order(rl$arm), ]
rl$lab <- sprintf("%s r = %s", ARM_LABELS[as.character(rl$arm)], ifelse(is.na(rl$pearson_r), "–", f2(rl$pearson_r)))
rlab <- do.call(rbind, lapply(split(rl, rl[c("row", "col")], drop = TRUE), function(x)
  data.frame(row = x$row[1], col = x$col[1], lab = paste(x$lab, collapse = "\n"))))
p2c <- ggplot(cp, aes(true, est, colour = arm)) +
  geom_abline(colour = MUTED, linewidth = 0.35, linetype = "dashed") +
  geom_point(aes(size = hi, shape = hi), alpha = 0.75) +
  geom_smooth(aes(group = arm), method = "lm", formula = y ~ x, se = FALSE, linewidth = 0.75, fullrange = FALSE) +
  geom_text(data = rlab, aes(x = -Inf, y = Inf, label = lab), inherit.aes = FALSE, hjust = -0.05, vjust = 1.1,
            size = 2.1, colour = INK2, family = FONT, lineheight = 0.9) +
  facet_grid(row ~ col, scales = "free") +
  scale_size_manual(values = c("FALSE" = 0.9, "TRUE" = 2.4), guide = "none") +
  scale_shape_manual(values = c("FALSE" = 16, "TRUE" = 17), guide = "none") +
  scale_colour_manual(values = COL, labels = ARM_LABELS, name = NULL) +
  labs(x = "true fitness (centred)", y = "estimated fitness (centred)",
       title = "Supp. Fig. 2c: estimated against true fitness of the frequent karyotypes, one simulation",
       subtitle = sprintf(paste0("%s (λ = 1.6). Lines: least-squares fit of each method; dashed grey: estimate = truth.\n",
                                 "Triangles: the two karyotypes the paper highlights. r: Pearson, per method."), id)) +
  theme(legend.position = "top", legend.justification = "left", strip.text.y = element_text(angle = 0))
save_fig(p2c, "supp2c_example", "paper", width = 8.6, height = 6.6)

## 2d-e ----------------------------------------------------------------------
project <- function(x0, f, tt) {
  lv <- outer(log(x0), rep(1, length(tt))) + outer(f, tt)
  lv <- sweep(lv, 2, apply(lv, 2, max))
  sweep(exp(lv), 2, colSums(exp(lv)), "/")
}
abm_x <- sim$abm_output$x
times_all <- as.numeric(colnames(abm_x))
window_input <- function(win, ends) {
  keep <- abm_window_times(times_all, win, ends)
  x <- abm_x[, times_all %in% keep, drop = FALSE]
  list(x = x, times = as.numeric(colnames(x)) * sim$abm_output$dt)
}
de_rows <- list(); de_tab <- list(); obs_rows <- list()
for (cfg in list(list(win = 2L, ends = TRUE, panel = "2d: 2 samples"), list(win = 8L, ends = FALSE, panel = "2e: 8 samples"))) {
  yi <- window_input(cfg$win, cfg$ends)
  obs <- yi$x[order(rowSums(yi$x), decreasing = TRUE), , drop = FALSE]
  top <- utils::head(rownames(obs), 8)
  obs_f <- sweep(as.matrix(yi$x), 2, colSums(yi$x), "/")[top, , drop = FALSE]
  obs_rows[[cfg$panel]] <- data.frame(panel = cfg$panel, k = rep(top, ncol(obs_f)), time = rep(yi$times, each = length(top)),
                                      freq = as.vector(obs_f))
  tt <- seq(min(yi$times), max(yi$times), length.out = 50)
  for (i in which(fits$window == cfg$win & fits$tp == "all")) {
    path <- fit_file(i, 20, "bootstrap_res.Rds")
    if (is.null(path)) next
    b <- readRDS(path)
    reps <- lapply(seq_len(nrow(b$final_frequencies)), function(r) {
      x0 <- b$final_frequencies[r, ]; ok <- x0 > 0
      pr <- project(x0[ok], b$final_fitness[r, ok], tt)
      rownames(pr) <- colnames(b$final_frequencies)[ok]
      pr[intersect(top, rownames(pr)), , drop = FALSE]
    })
    keep <- Reduce(intersect, lapply(reps, rownames))
    if (!length(keep)) next
    arr <- simplify2array(lapply(reps, function(r) r[keep, , drop = FALSE] / rep(colSums(r[keep, , drop = FALSE]), each = length(keep))))
    med <- apply(arr, c(1, 2), stats::median)
    at <- vapply(yi$times, function(t) which.min(abs(tt - t)), integer(1))
    obs_k <- sweep(obs_f[keep, , drop = FALSE], 2, colSums(obs_f[keep, , drop = FALSE]), "/")
    de_tab[[length(de_tab) + 1]] <- data.frame(fit = fits$fit[i], arm = fits$arm[i], window = cfg$win,
                                               karyotypes = length(keep), mae = round(mean(abs(med[, at] - obs_k)), 4))
    de_rows[[length(de_rows) + 1]] <- data.frame(panel = cfg$panel, arm = fits$arm[i], k = rep(keep, length(tt)),
                                                 time = rep(tt, each = length(keep)), freq = as.vector(med))
  }
}
de_tab <- do.call(rbind, de_tab)
fr_de <- read_rc_tsv(PAPER_ROUND, "analysis", "abm", "supp2de_example.tsv")
check_against(de_tab[c("fit", "window", "karyotypes", "mae")], fr_de[paste(fr_de$fit, fr_de$window) %in% paste(de_tab$fit, de_tab$window), ],
              c("fit", "window"), c("karyotypes", "mae"), tol = 1e-9, what = "Supp. Fig. 2d-e")
save_table(de_tab, "supp2de_example", "paper")
de <- do.call(rbind, de_rows); ob <- do.call(rbind, obs_rows)
allk <- sort(unique(c(de$k, ob$k)))
lab <- stats::setNames(LETTERS[seq_along(allk)], allk)
de$kl <- lab[de$k]; ob$kl <- lab[ob$k]
de$arm <- factor(de$arm, ARM_LEVELS)
de_panel <- function(panel, tag) {
  ggplot(de[de$panel == panel, ], aes(time, freq, colour = arm)) +
    geom_line(aes(linetype = arm), linewidth = 0.55) +
    geom_point(data = ob[ob$panel == panel, ], aes(time, freq), inherit.aes = FALSE, size = 1.2, colour = INK) +
    facet_wrap(~ kl, nrow = 2, scales = "free_y") +
    scale_colour_manual(values = COL, labels = ARM_LABELS, name = NULL) +
    scale_linetype_manual(values = c(KARST = "solid", alfak = "solid", paper = "22"), labels = ARM_LABELS, name = NULL) +
    labs(x = "simulation time (days)", y = "karyotype frequency", title = tag) +
    theme(legend.position = "top", legend.justification = "left", axis.text.x = element_text(size = 6.5),
          plot.title = element_text(size = 9))
}
p2de <- (de_panel("2d: 2 samples", "d  window of 2 samples") / de_panel("2e: 8 samples", "e  window of 8 samples")) +
  patchwork::plot_layout(guides = "collect") +
  patchwork::plot_annotation(
    title = "Supp. Fig. 2d\u2013e: frequency trajectories of the 8 most common karyotypes, same simulation",
    subtitle = "Points: observed. Lines: median over bootstrap replicates of the projection from each fit's starting frequencies and fitness (minobs 20).") &
  theme(legend.position = "top", legend.justification = "left")
save_fig(p2de, "supp2de_example", "paper", width = 9, height = 7.4)

g <- function(arm, win) de_tab$mae[de_tab$arm == arm & de_tab$window == win]
set_facts("paper_supp2cde",
  p_s2de_mae_karst_w2 = f3(g("KARST", 2)), p_s2de_mae_alfak_w2 = f3(g("alfak", 2)), p_s2de_mae_paper_w2 = f3(g("paper", 2)),
  p_s2de_mae_karst_w8 = f3(g("KARST", 8)), p_s2de_mae_alfak_w8 = f3(g("alfak", 8)), p_s2de_mae_paper_w8 = f3(g("paper", 8)),
  p_s2c_r_karst_w8_m20 = f2(c_tab$pearson_r[c_tab$arm == "KARST" & c_tab$window == 8 & c_tab$tp == "all" & c_tab$minobs == 20]),
  p_s2c_r_alfak_w8_m20 = f2(c_tab$pearson_r[c_tab$arm == "alfak" & c_tab$window == 8 & c_tab$tp == "all" & c_tab$minobs == 20]))
finish_script()
