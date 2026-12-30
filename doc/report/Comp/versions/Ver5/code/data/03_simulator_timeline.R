# 3.0: the benchmark data on one time axis. When each simulator starts, with
# how many cells, when the population is recorded, which time points the
# methods are given (and how many cells each), and when forecasts are scored;
# the real cultures (Salehi, Kester) on the same axis for comparison.
#
# Sources:
# - The paper's simulations (main set and varied missegregation): the time
#   points of one representative simulation each, read from the raw files in
#   the freeze (data/paper/raw/ABM, ABM_varyMisseg; column names = days). The
#   simulator settings are those of the paper's scripts/S01_run_abm_sims.R
#   (ALFA-K repository d1acaf0): 5e4 founder cells, delta t 0.1 day, above 2e6
#   cells every clone keeps a binomial 1%, the population recorded at every
#   passage and 1,000 cells drawn at each record. The benchmark's windows: the
#   2, 4 or 8 consecutive records ending at the last record before day 120;
#   forecasts scored at the next 10 records.
# - KARST's own benchmark: its configuration in the freeze
#   (Code/own/benchmark/sparse_two_timepoint/config.R): 5e4 founder cells,
#   same passaging, records every 60 days to day 2,520, the first time point at
#   day 1,440, the eight core designs (cells and interval).
# - Salehi and Kester: this report's sampling tables (code/data/01_sampling.R);
#   days = passage x 5 (cell lines), x 15 (xenografts), x 7 (organoids).
#
# Writes figures/data/simulator_timeline (16:9), results/data/simulator_timeline.tsv,
# facts data_timeline.json.
source(file.path(Sys.getenv("COMP_ROOT", "."), "code", "lib", "common.R"))
suppressPackageStartupMessages(library(patchwork))

PAPER <- list(founders = 5e4, max_pop = 2e6, keep = 0.01, delta_t = 0.1, cells = 1000, train_end = 120, horizon = 10)

# ---------------------------------------------------------------- the paper's simulations
times_of <- function(dir, id) as.numeric(colnames(read_rc_rds("data", "paper", "raw", dir, paste0(id, ".Rds"))$abm_output$x))
windows_of <- function(t) {
  li <- max(which(t < PAPER$train_end))
  list(times = t, last = li, start = c(`2` = li - 1L, `4` = li - 3L, `8` = li - 7L),
       horizon = if (li + PAPER$horizon <= length(t)) li + PAPER$horizon else NA_integer_)
}
# Representative simulation: last training record and horizon closest to the
# medians over the 400 simulations (Ver11's table of the paper's windows).
smp <- utils::read.delim(v11_path("results", "data", "abm_sampling.tsv"), stringsAsFactors = FALSE)
med_last <- stats::median(smp$last_train); med_hor <- stats::median(smp$horizon, na.rm = TRUE)
smp$score <- abs(smp$last_train - med_last) + abs(smp$horizon - med_hor)
abm_id <- smp$sim_id[which.min(smp$score)]
abm <- windows_of(times_of("ABM", abm_id))
# varied missegregation: the same rule over its 125 files, representative the same way.
vm_files <- sub("\\.Rds$", "", list.files(rc_path("data", "paper", "raw", "ABM_varyMisseg")))
vm_tab <- do.call(rbind, lapply(vm_files, function(id) {
  w <- windows_of(times_of("ABM_varyMisseg", id))
  data.frame(id = id, last = w$times[w$last], horizon = if (is.na(w$horizon)) NA_real_ else w$times[w$horizon],
             n_rec = length(w$times), t_end = max(w$times))
}))
vm_tab$score <- abs(vm_tab$last - stats::median(vm_tab$last)) + abs(vm_tab$horizon - stats::median(vm_tab$horizon, na.rm = TRUE))
vm_id <- vm_tab$id[which.min(vm_tab$score)]
vm <- windows_of(times_of("ABM_varyMisseg", vm_id))

# ---------------------------------------------------------------- KARST's own benchmark
cfg_env <- new.env()
sys.source(rc_path("Code", "own", "benchmark", "sparse_two_timepoint", "config.R"), envir = cfg_env)
cfg <- cfg_env$stt_config(output_dir = tempdir(), data_dir = tempdir())
sc <- cfg$scenarios[cfg$scenarios$role == "core", ]
own_rec <- seq(0, cfg$abm$end_day, by = cfg$abm$record_days)
t0 <- cfg$t0

# ---------------------------------------------------------------- real cultures
sal <- utils::read.delim(comp_path("results", "data", "salehi_samples.tsv"), stringsAsFactors = FALSE)
sal <- sal[!is.na(sal$cells), ]
sal$system <- ifelse(sal$PDX_id %in% c("SA039", "SA906"), "hTERT", "PDX")
sal$day <- sal$passage * ifelse(sal$system == "hTERT", 5, 15)
kes <- utils::read.delim(comp_path("results", "data", "kester_samples.tsv"), stringsAsFactors = FALSE)
kes$day <- kes$passage * 7

# ---------------------------------------------------------------- one table of marks
ROWS <- c(paper = "alfak's ABM simulator\n400 simulations, λ 0.2–1.6",
          vm = "alfak's ABM simulator,\nvaried missegregation,\n125 simulations, λ 0.8",
          own180 = "Sparse ABM simulator\n180 days apart, 2 designs",
          own360 = "Sparse ABM simulator\n360 days apart, 5 designs",
          own1080 = "Sparse ABM simulator\n1,080 days apart, 1 design",
          salh = "Salehi, 184-hTERT cell lines\n1 passage ≈ 5 days",
          salp = "Salehi, xenografts\n1 passage ≈ 15 days",
          kes = "Kester organoids\n1 passage = 7 days")
mk <- function(row, day, kind, cells = NA_real_, label = NA_character_)
  data.frame(row = row, day = day, kind = kind, cells = cells, label = label, stringsAsFactors = FALSE)
marks <- list()
for (r in c("paper", "vm")) {
  w <- if (r == "paper") abm else vm
  tr <- w$times[w$start[["8"]]:w$last]
  sc_t <- if (is.na(w$horizon)) numeric(0) else w$times[(w$last + 1L):w$horizon]
  other <- setdiff(w$times[-1], c(tr, sc_t))
  marks[[length(marks) + 1L]] <- rbind(
    mk(r, 0, "start"), mk(r, other, "recorded"), mk(r, tr, "train", PAPER$cells),
    mk(r, sc_t, "scored"))
}
big_lab <- function(v) paste(formatC(v, format = "d", big.mark = ","), collapse = " / ")
for (iv in c(180, 360, 1080)) {
  r <- paste0("own", iv)
  s <- sc[sc$interval == iv, ]
  rec <- setdiff(own_rec, c(t0, t0 + iv))
  marks[[length(marks) + 1L]] <- rbind(
    mk(r, 0, "start"), mk(r, rec[rec > 0], "recorded"),
    mk(r, t0, "train", max(s$depth_t0), big_lab(sort(unique(s$depth_t0)))),
    mk(r, t0 + iv, "train", max(s$depth_t1), big_lab(sort(unique(s$depth_t1)))))
  if (any(s$bottleneck > 0)) marks[[length(marks) + 1L]] <- mk(r, t0 + 110, "bottleneck", label = max(s$bottleneck))
}
marks[[length(marks) + 1L]] <- mk("salh", sal$day[sal$system == "hTERT"], "real", sal$cells[sal$system == "hTERT"])
marks[[length(marks) + 1L]] <- mk("salp", sal$day[sal$system == "PDX"], "real", sal$cells[sal$system == "PDX"])
marks[[length(marks) + 1L]] <- mk("kes", kes$day, "real", kes$cells_used)
marks <- do.call(rbind, marks)
marks$row <- factor(marks$row, rev(names(ROWS)))
save_table(marks, "simulator_timeline", "data")

# ---------------------------------------------------------------- the figure
# Two panels on one row axis: days 0-320 (every data set) and 1,380-2,560 (the
# own benchmark's two time points). Linear time in both.
KIND <- c(start = "start: 5×10⁴ diploid founder cells", recorded = "recorded, not given to the methods",
          train = "time point given to the methods", scored = "forecast scored (next 10 records)",
          bottleneck = "bottleneck: 200 cells survive, regrow", real = "real sample (Salehi, Kester)")
COLK <- c(start = INK, recorded = "#b8b6ae", train = "#263446", scored = "#c2477f", bottleneck = "#6f4a00", real = "#7a8899")
ylab <- ROWS[levels(marks$row)]
panel <- function(xlim, breaks, title, show_y) {
  d <- marks[marks$day >= xlim[1] - 1 & marks$day <= xlim[2] + 1, ]
  p <- ggplot(d, aes(day, row)) +
    geom_hline(yintercept = seq_along(levels(marks$row)), colour = "#eeede8", linewidth = 0.3) +
    geom_point(data = d[d$kind == "recorded", ], shape = 124, size = 2.6, colour = COLK[["recorded"]]) +
    geom_point(data = d[d$kind == "scored", ], shape = 21, size = 1.9, stroke = 0.6, fill = "white", colour = COLK[["scored"]]) +
    geom_point(data = d[d$kind %in% c("train", "real"), ], aes(size = cells, fill = kind), shape = 21, stroke = 0,
               alpha = 0.75) +
    geom_point(data = d[d$kind == "start", ], shape = 23, size = 2.6, fill = COLK[["start"]], colour = COLK[["start"]]) +
    geom_point(data = d[d$kind == "bottleneck", ], shape = 25, size = 2.2,
               fill = COLK[["bottleneck"]], colour = COLK[["bottleneck"]]) +
    geom_text(data = d[d$kind == "train" & !is.na(d$label) & d$day == t0, ], aes(x = day - 25, label = paste("first:", label, "cells")),
              size = 2.45, nudge_y = 0.36, hjust = 0, colour = INK2, family = FONT) +
    geom_text(data = d[d$kind == "train" & !is.na(d$label) & d$day > t0, ],
              aes(x = 1990, hjust = 0.5, label = paste("second:", label, "cells")),
              size = 2.45, nudge_y = -0.36, colour = INK2, family = FONT) +
    scale_fill_manual(values = COLK[c("train", "real")], guide = "none") +
    scale_size_area(max_size = 5.5, limits = c(0, 3000), breaks = c(50, 500, 1000, 3000), name = "cells drawn") +
    scale_x_continuous(limits = xlim, breaks = breaks, labels = function(x) formatC(x, format = "d", big.mark = ","),
                       expand = expansion(mult = 0.02)) +
    scale_y_discrete(labels = ylab, drop = FALSE) +
    labs(title = title, x = "days since the start", y = NULL) +
    theme(axis.text.y = if (show_y) element_text(size = 7.8, lineheight = 0.9, hjust = 1) else element_blank(),
          axis.ticks.y = element_blank(), axis.line.y = element_blank(),
          panel.grid.major.x = element_line(colour = GRID, linewidth = 0.3), panel.grid.major.y = element_blank(),
          plot.title = element_text(size = 9.2, face = "bold", colour = INK), legend.position = "none",
          axis.text.x = element_text(size = 8))
  p
}
# Window brackets of the paper's rows: 2, 4 and 8 records ending at the last training record.
brk <- do.call(rbind, lapply(c("paper", "vm"), function(r) {
  w <- if (r == "paper") abm else vm
  do.call(rbind, lapply(names(w$start), function(k) data.frame(row = r, n = k, x0 = w$times[w$start[[k]]], x1 = w$times[w$last])))
}))
brk$y <- match(brk$row, levels(marks$row)) - 0.18 - 0.16 * (match(brk$n, c("2", "4", "8")) - 1)
left <- panel(c(0, 320), c(0, 50, 100, 150, 200, 250, 300), "Days 0–320: every data set", TRUE) +
  geom_segment(data = brk, aes(x = x0, xend = x1, y = y, yend = y), inherit.aes = FALSE, colour = COLK[["train"]], linewidth = 0.4) +
  geom_text(data = brk[brk$row == "paper", ], aes(x = x1 + 3, y = y, label = paste("window of", n)), inherit.aes = FALSE,
            hjust = 0, size = 2.15, colour = INK2, family = FONT) +
  geom_vline(xintercept = PAPER$train_end, linetype = "dashed", colour = MUTED, linewidth = 0.3) +
  annotate("text", x = PAPER$train_end + 2, y = length(ROWS) + 0.45, label = "windows end before day 120", hjust = 0,
           size = 2.4, colour = INK2, family = FONT)
right <- panel(c(1340, 2600), c(1440, 1800, 2160, 2520), "Days 1,340–2,600: the Sparse ABM simulator's time points", FALSE)
legend_d <- data.frame(kind = factor(names(KIND), names(KIND)), x = 1, y = seq_along(KIND))
key <- ggplot(legend_d, aes(x, y)) +
  geom_point(data = legend_d[legend_d$kind == "start", ], shape = 23, size = 2.6, fill = COLK[["start"]], colour = COLK[["start"]]) +
  geom_point(data = legend_d[legend_d$kind == "recorded", ], shape = 124, size = 2.6, colour = COLK[["recorded"]]) +
  geom_point(data = legend_d[legend_d$kind == "train", ], shape = 21, size = 3.6, fill = COLK[["train"]], colour = "white") +
  geom_point(data = legend_d[legend_d$kind == "scored", ], shape = 21, size = 1.9, stroke = 0.6, fill = "white", colour = COLK[["scored"]]) +
  geom_point(data = legend_d[legend_d$kind == "bottleneck", ], shape = 25, size = 2.2, fill = COLK[["bottleneck"]], colour = COLK[["bottleneck"]]) +
  geom_point(data = legend_d[legend_d$kind == "real", ], shape = 21, size = 3.6, fill = COLK[["real"]], colour = "white") +
  geom_text(aes(x = 1.25, label = KIND[as.character(kind)]), hjust = 0, size = 2.55, colour = INK2, family = FONT) +
  # point area: three examples on the figure's scale
  geom_point(data = data.frame(x = c(1, 2, 3.2), y = length(KIND) + 1.1, cells = c(50, 500, 3000)), aes(size = cells),
             shape = 21, fill = COLK[["train"]], colour = "white", stroke = 0) +
  geom_text(data = data.frame(x = c(1, 2, 3.2), y = length(KIND) + 1.75, lab = c("50", "500", "3,000 cells")),
            aes(label = lab), size = 2.4, colour = INK2, family = FONT) +
  annotate("text", x = 0.9, y = length(KIND) + 0.55, label = "area: cells drawn", hjust = 0, size = 2.55, colour = INK2, family = FONT) +
  scale_size_area(max_size = 5.5, limits = c(0, 3000), guide = "none") +
  scale_x_continuous(limits = c(0.9, 6)) + scale_y_reverse() + theme_void()
fig <- (left | right | key) + plot_layout(widths = c(1, 0.52, 0.66)) +
  plot_annotation(
    title = "The evaluation data on one time axis: when each simulator starts, records, gives the methods their time points and is scored",
    subtitle = paste0("Both simulators start from 5×10⁴ diploid founder cells, step 0.1 day; above 2×10⁶ cells every clone keeps a binomial 1% (passaging).\n",
                      "alfak's ABM simulator: the population recorded at every passage, 1,000 cells drawn at each; rows show one representative simulation each (",
                      abm_id, ", ", vm_id, ").\nSparse ABM simulator: recorded every 60 days, two time points, the first at day 1,440. ",
                      "Salehi and Kester: day = passage × days per passage."),
    theme = theme(plot.title = element_text(face = "bold", size = 10, colour = INK, family = FONT),
                  plot.subtitle = element_text(size = 8, colour = INK2, family = FONT)))
save_fig(fig, "simulator_timeline", "data", width = 10, height = 5.625)

# ---------------------------------------------------------------- facts
f1d <- function(x) formatC(x, format = "f", digits = 1)
big <- function(x) formatC(x, format = "d", big.mark = ",")
set_facts("data_timeline", list(
  c_tl_abm_id = abm_id, c_tl_vm_id = vm_id,
  c_tl_abm_last = f1d(abm$times[abm$last]), c_tl_abm_hor = f1d(abm$times[abm$horizon]),
  c_tl_abm_start8 = f1d(abm$times[abm$start[["8"]]]), c_tl_abm_nrec = length(abm$times),
  c_tl_abm_end = f1d(max(abm$times)), c_tl_abm_spacing = f1d(stats::median(diff(abm$times))),
  c_tl_vm_last = f1d(vm$times[vm$last]), c_tl_vm_hor = f1d(vm$times[vm$horizon]),
  c_tl_own_t0 = big(t0), c_tl_own_end = big(cfg$abm$end_day), c_tl_own_rec = cfg$abm$record_days,
  c_tl_own_bottleneck = big(max(sc$bottleneck)),
  c_tl_sal_day_hi = big(max(sal$day)), c_tl_kes_day_hi = big(max(kes$day))))
finish_script()
