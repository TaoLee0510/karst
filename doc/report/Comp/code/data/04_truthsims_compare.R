# 3.0, "the two simulated truths" (Comp Ver2): the two simulation benchmarks
# side by side in one figure.
#   a-g  What the methods are given, the same statistics on both sides: for
#        every two-time-point input, the days between the two time points, the
#        cells per time point, the karyotypes observed, the share seen at both
#        time points, the total variation between them, the largest clone and
#        the share seen in one cell only (stt_count_profile() of the own
#        benchmark). Paper: the first and last time point of the windows of 2,
#        4 and 8 records before day 120 (abm_input() of the benchmark), all 400
#        main simulations; varied missegregation: window of 4, 125 simulations.
#        Own benchmark: the 4,000 held-out datasets of the eight core designs.
#   h    What each benchmark scores against: the paper's truth is f itself;
#        the own benchmark's is the per-day rate the simulated counts follow,
#        log(1 + max(f, 0) dt) / dt with dt = 0.1 day.
# The medians and quartiles are checked against the page's table (facts tp_*,
# carried from Ver10's extraction of round 6ae2a24).
#
# Writes figures/data/truthsims_compare (16:9), results/data/truthsims_profiles.tsv,
# results/data/truthsims_quantiles.tsv, facts data_truthsims.json.
source(file.path(Sys.getenv("COMP_ROOT", "."), "code", "lib", "common.R"))
suppressPackageStartupMessages(library(patchwork))

env <- new.env()
sys.source(rc_path("Code", "own", "benchmark", "sparse_two_timepoint", "profile.R"), envir = env)
sys.source(rc_path("Code", "paper", "R", "abm.R"), envir = env)

# ---------------------------------------------------------------- the paper's inputs
paper_profiles <- function(set, windows, group_of) {
  dir <- rc_path("data", "paper", "raw", set)
  do.call(rbind, lapply(sort(list.files(dir, pattern = "\\.Rds$", full.names = TRUE)), function(f) {
    s <- readRDS(f)
    do.call(rbind, lapply(windows, function(w) {
      inp <- env$abm_input(s, list(window = w, ends = TRUE))
      tw <- as.numeric(colnames(inp$x))
      pr <- env$stt_count_profile(inp$x)
      data.frame(group = group_of(w), id = sub("\\.Rds$", "", basename(f)), days = diff(tw),
                 cells_t0 = pr[["depth_t0"]], cells_t1 = pr[["depth_t1"]], n_karyotypes = pr[["n_karyotypes"]],
                 shared_fraction = pr[["shared_fraction"]], total_variation = pr[["total_variation"]],
                 top_fraction = pr[["top_fraction"]], singleton_fraction = pr[["singleton_fraction"]])
    }))
  }))
}
GROUPS <- c(p2 = "alfak's ABM simulator,\nwindow of 2", p4 = "alfak's ABM simulator,\nwindow of 4", p8 = "alfak's ABM simulator,\nwindow of 8",
            m4 = "alfak's ABM simulator, varied\nmissegregation, window of 4", own = "Sparse ABM simulator,\n8 core designs")
pap <- paper_profiles("ABM", c(2L, 4L, 8L), function(w) paste0("p", w))
mis <- paper_profiles("ABM_varyMisseg", 4L, function(w) "m4")

# ---------------------------------------------------------------- the own benchmark's inputs
idx <- read_rc_csv("data", "own_benchmark", "dataset_index_heldout.csv")
idx <- idx[idx$role == "core", ]
own <- data.frame(group = "own", id = idx$dataset_id, days = as.numeric(sub("^.*_([0-9]+)d$", "\\1", idx$scenario)),
                  cells_t0 = idx$depth_t0, cells_t1 = idx$depth_t1, n_karyotypes = idx$n_karyotypes,
                  shared_fraction = idx$shared_fraction, total_variation = idx$total_variation,
                  top_fraction = idx$top_fraction, singleton_fraction = idx$singleton_fraction)
prof <- rbind(pap, mis, own)
save_table(prof, "truthsims_profiles", "data")

# ---------------------------------------------------------------- check against the page's table
# Read from Ver11 (code/00_copy_ver11.R copies the same file into Comp only
# after the analysis scripts; Ver6 rebuilds the facts from scratch).
facts_tp <- jsonlite::read_json(v11_path("results", "facts", "ver10_carried.json"), simplifyVector = TRUE)
qfmt <- function(v, fmt) {
  q <- stats::quantile(v, c(0.25, 0.5, 0.75), na.rm = TRUE, names = FALSE)
  sprintf("%s (%s–%s)", fmt(q[2]), fmt(q[1]), fmt(q[3]))
}
i0 <- function(v) format(round(v), big.mark = ",", trim = TRUE)
p2f <- function(v) sprintf("%.2f", v)
d1 <- function(v) sprintf("%.1f", v)
checks <- 0L
for (g in names(GROUPS)) {
  d <- prof[prof$group == g, ]
  want <- list(kary = qfmt(d$n_karyotypes, i0), shared = qfmt(d$shared_fraction, p2f), tv = qfmt(d$total_variation, p2f),
               top = qfmt(d$top_fraction, p2f), single = qfmt(d$singleton_fraction, p2f))
  if (g != "own") want$days <- qfmt(d$days, d1)
  want$n <- as.character(nrow(d))
  for (k in names(want)) {
    key <- sprintf("tp_%s_%s", g, k)
    if (!identical(want[[k]], facts_tp[[key]])) stop("truth sims: ", key, " is ", want[[k]], ", the page's table has ", facts_tp[[key]])
    checks <- checks + 1L
  }
}
cat(sprintf("  check: %d medians and quartiles equal to the page's table\n", checks))

# ---------------------------------------------------------------- panels a-g
STATS <- list(
  days = list(title = "a  Days between time points", log = TRUE),
  cells = list(title = "b  Cells per time point", log = TRUE),
  n_karyotypes = list(title = "c  Karyotypes observed", log = TRUE),
  shared_fraction = list(title = "d  Seen at both time points", log = FALSE),
  total_variation = list(title = "e  Change between them (TV)", log = FALSE),
  top_fraction = list(title = "f  Largest clone", log = FALSE),
  singleton_fraction = list(title = "g  Seen in one cell only", log = FALSE))
long <- do.call(rbind, c(
  lapply(setdiff(names(STATS), "cells"), function(s) data.frame(group = prof$group, stat = s, value = prof[[s]])),
  list(data.frame(group = prof$group, stat = "cells", value = prof$cells_t0),
       data.frame(group = prof$group, stat = "cells", value = prof$cells_t1))))
qs <- do.call(rbind, lapply(split(long, list(long$group, long$stat), drop = TRUE), function(d) {
  q <- stats::quantile(d$value, c(0.1, 0.25, 0.5, 0.75, 0.9), na.rm = TRUE, names = FALSE)
  data.frame(group = d$group[1], stat = d$stat[1], q10 = q[1], q25 = q[2], q50 = q[3], q75 = q[4], q90 = q[5], n = sum(is.finite(d$value)))
}))
save_table(qs, "truthsims_quantiles", "data")
qs$group <- factor(qs$group, rev(names(GROUPS)))
qs$bench <- ifelse(qs$group == "own", "own", "paper")
BCOL <- c(paper = "#a07b3b", own = "#3d4a5c")
stat_panel <- function(s, show_y) {
  d <- qs[qs$stat == s, ]
  sp <- STATS[[s]]
  p <- ggplot(d, aes(y = group, colour = bench)) +
    geom_segment(aes(x = q10, xend = q90, yend = group), linewidth = 0.5) +
    geom_segment(aes(x = q25, xend = q75, yend = group), linewidth = 3.2, alpha = 0.55) +
    geom_point(aes(x = q50), size = 1.9, shape = 21, fill = "white", stroke = 0.9) +
    scale_colour_manual(values = BCOL, guide = "none") +
    scale_y_discrete(labels = GROUPS[levels(qs$group)], drop = FALSE) +
    labs(title = sp$title, x = NULL, y = NULL) +
    theme(plot.title = element_text(size = 8.2, face = "bold", colour = INK, margin = margin(0, 0, 3, 0)),
          axis.text.y = if (show_y) element_text(size = 7, lineheight = 0.9) else element_blank(),
          axis.ticks.y = element_blank(), axis.line.y = element_blank(), axis.text.x = element_text(size = 6.8),
          panel.grid.major.x = element_line(colour = GRID, linewidth = 0.3), panel.grid.major.y = element_blank(),
          plot.margin = margin(4, 8, 4, 4))
  if (sp$log) p + scale_x_log10(labels = function(x) format(x, big.mark = ",", scientific = FALSE, trim = TRUE))
  else p + scale_x_continuous(limits = c(0, 1), breaks = c(0, 0.5, 1))
}

# ---------------------------------------------------------------- panel h: the truth scored against
dt <- 0.1
fx <- seq(-1, 1, by = 0.005)
truth <- rbind(data.frame(f = fx, y = fx, bench = "paper"),
               data.frame(f = fx, y = log(1 + pmax(fx, 0) * dt) / dt, bench = "own"))
ph <- ggplot(truth, aes(f, y, colour = bench, linetype = bench)) +
  annotate("rect", xmin = -1, xmax = 0, ymin = -Inf, ymax = Inf, fill = "#f3efe6") +
  geom_hline(yintercept = 0, colour = AXIS, linewidth = 0.3) +
  geom_line(linewidth = 0.9) +
  annotate("text", x = -0.97, y = 0.88, hjust = 0, vjust = 1, size = 2.25, colour = INK2, family = FONT, lineheight = 0.95,
           label = "f ≤ 0:\nalfak's ABM simulator:\nthe clone dies at once;\nSparse ABM simulator:\nit stops dividing (0)") +
  scale_colour_manual(values = BCOL, labels = c(paper = "alfak's ABM: f itself", own = "Sparse ABM: per-day rate"), name = NULL) +
  scale_linetype_manual(values = c(paper = "solid", own = "22"), labels = c(paper = "alfak's ABM: f itself", own = "Sparse ABM: per-day rate"), name = NULL) +
  coord_cartesian(xlim = c(-1, 1), ylim = c(-1, 1)) +
  labs(title = "h  The truth scored against", x = "f, the formula's fitness", y = "true value scored") +
  theme(plot.title = element_text(size = 8.2, face = "bold", colour = INK, margin = margin(0, 0, 3, 0)),
        axis.text = element_text(size = 6.8), axis.title = element_text(size = 7.4),
        legend.position = c(0.98, 0.04), legend.justification = c(1, 0), legend.text = element_text(size = 6.8),
        legend.key.width = unit(14, "pt"), legend.background = element_blank(),
        panel.grid.major.x = element_line(colour = GRID, linewidth = 0.3), plot.margin = margin(4, 4, 4, 8))

panels <- c(lapply(names(STATS), function(s) stat_panel(s, s %in% c("days", "total_variation"))), list(ph))
fig <- wrap_plots(panels, nrow = 2, ncol = 4) +
  plot_annotation(
    title = "The two simulators: what the methods are given, and what they are scored against",
    subtitle = paste0("Every two-time-point input: the windows of alfak's ABM simulator (first and last time point; 400 simulations, varied missegregation 125) and the Sparse ABM simulator's ",
                      format(nrow(own), big.mark = ","), " held-out core datasets.\n",
                      "Circle: median; thick bar: quartiles; thin line: 10th–90th percentile. Brown: alfak's ABM simulator; slate: Sparse ABM simulator. ",
                      "Log scale in a–c; d–g: share of\nthe karyotypes (d, g) or of the cells (f); TV: total variation distance between the two time points' compositions."),
    theme = theme(plot.title = element_text(face = "bold", size = 10, colour = INK, family = FONT),
                  plot.subtitle = element_text(size = 7.6, colour = INK2, family = FONT)))
save_fig(fig, "truthsims_compare", "data", width = 10, height = 5.625)

# ---------------------------------------------------------------- facts
qv <- function(g, s, col = "q50") qs[[col]][qs$group == g & qs$stat == s]
set_facts("data_truthsims", list(
  c_ts_checks = checks,
  c_ts_own_n = format(nrow(own), big.mark = ","),
  c_ts_kary_p2 = i0(qv("p2", "n_karyotypes")), c_ts_kary_own = i0(qv("own", "n_karyotypes")), c_ts_kary_m4 = i0(qv("m4", "n_karyotypes")),
  c_ts_shared_p8 = p2f(qv("p8", "shared_fraction")), c_ts_shared_own = p2f(qv("own", "shared_fraction")),
  c_ts_tv_p2 = p2f(qv("p2", "total_variation")), c_ts_tv_p8 = p2f(qv("p8", "total_variation")), c_ts_tv_own = p2f(qv("own", "total_variation")),
  c_ts_top_m4 = p2f(qv("m4", "top_fraction")), c_ts_top_p4 = p2f(qv("p4", "top_fraction")),
  c_ts_single_own = p2f(qv("own", "singleton_fraction")), c_ts_single_p4 = p2f(qv("p4", "singleton_fraction")),
  c_ts_single_m4 = p2f(qv("m4", "singleton_fraction"))))
finish_script()
