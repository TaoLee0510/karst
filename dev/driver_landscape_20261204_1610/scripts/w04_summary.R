# W0.4 steps 6-8: summary.md files and figures from results/step0/*.
#   Rscript scripts/w04_summary.R
script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
study <- normalizePath(file.path(dirname(script), ".."))
root <- file.path(study, "results", "step0"); ex <- file.path(root, "explore_ceiling_1pct")
fig_dir <- file.path(study, "report", "figures")
suppressMessages(library(ggplot2))
rd <- function(dir, f) utils::read.delim(file.path(dir, f), stringsAsFactors = FALSE)
rng <- function(x) { x <- x[!is.na(x)]; if (!length(x)) "-" else sprintf("%g (%g-%g)", stats::median(x), min(x), max(x)) }
rngp <- function(x) { x <- x[!is.na(x)]; if (!length(x)) "-" else sprintf("%.4f (%.4f-%.4f)", stats::median(x), min(x), max(x)) }
md_table <- function(df) c(paste0("| ", paste(names(df), collapse = " | "), " |"),
                           paste0("|", paste(rep("---", ncol(df)), collapse = "|"), "|"),
                           apply(df, 1L, function(r) paste0("| ", paste(r, collapse = " | "), " |")))

per_arm <- function(d) {
  rows <- list()
  for (tm in unique(d$timing)) for (arm in sort(unique(d$arm))) {
    s <- d[d$timing == tm & d$arm == arm, ]; w <- s[!s$no_sweep, ]
    rows[[length(rows) + 1L]] <- data.frame(
      timing = tm, arm = arm, sweeps = sprintf("%d/%d", nrow(w), nrow(s)),
      int_T15 = rng(w$int_T15), int_T50 = rng(w$int_T50), int_T85 = sprintf("%s [n=%d]", rng(w$int_T85), sum(!is.na(w$int_T85))),
      int_Tfin = rng(w$int_Tfin), fav1_first = rngp(w$fav1_first),
      moved_days = sum(w$T15_moved != 0 | FALSE, na.rm = TRUE) + sum(w$T50_moved != 0, na.rm = TRUE) +
        sum(w$T85_moved != 0, na.rm = TRUE) + sum(w$Tfin_moved != 0, na.rm = TRUE),
      stringsAsFactors = FALSE)
  }
  do.call(rbind, rows)
}
g0_rule <- function(d) {
  rows <- list()
  for (tm in unique(d$timing)) for (arm in c("A2", "A3", "A5")) {
    s <- d[d$timing == tm & d$arm == arm, ]
    rows[[length(rows) + 1L]] <- data.frame(timing = tm, arm = arm, no_50pct = sum(s$no_sweep), of = nrow(s),
      verdict = if (sum(s$no_sweep) > 5) "STOP" else "ok", stringsAsFactors = FALSE)
  }
  do.call(rbind, rows)
}
short_int <- function(d) {   # data sets with interval <= 3 days (main: T15,T50,T85,Tfin; sparse: T50)
  rows <- list()
  for (tm in unique(d$timing)) for (arm in sort(unique(d$arm))) {
    s <- d[d$timing == tm & d$arm == arm & !d$no_sweep, ]
    main <- sum(s$int_T15 <= 3, na.rm = TRUE) + sum(s$int_T50 <= 3, na.rm = TRUE) + sum(s$int_T85 <= 3, na.rm = TRUE) + sum(s$int_Tfin <= 3, na.rm = TRUE)
    total <- main + sum(s$int_T50 <= 3, na.rm = TRUE)
    n_all <- 4 * nrow(s) - sum(is.na(s$int_T85)) + nrow(s)
    rows[[length(rows) + 1L]] <- data.frame(timing = tm, arm = arm, main_le3 = main, incl_sparse_le3 = total,
                                            datasets = n_all, stringsAsFactors = FALSE)
  }
  do.call(rbind, rows)
}
c1_range <- function(d, tm) { s <- d[d$timing == tm & !d$no_sweep & d$arm == "A1", ]; s }

fmt_block <- function(d, title) {
  pa <- per_arm(d)
  c(paste0("## ", title), "", "### Per timing and arm (landscapes with a sweep: T50 reached within the trace)", "",
    "Intervals are days from the first time point, median (range) over the landscapes with a sweep. moved_days counts used days that differ from raw (T15, T50, T85, Tfin together).", "",
    md_table(pa), "",
    "### G0 stop rule (plan 9.4): landscapes where c1 does not reach 50% within the trace", "",
    md_table(g0_rule(d)), "",
    "### C5: largest division probability (max_divide) over all traces", "",
    sprintf("%.4f (limit 1)", max(d$max_divide)), "",
    "### Data sets with an interval of 3 days or less (main = four labels at the main depth; incl_sparse adds the sparse T50 data set; datasets = all data sets of the arm)", "",
    md_table(short_int(d)), "")
}

d <- rd(root, "design.tsv"); de <- rd(ex, "design.tsv")
bgm <- rd(root, "background_summary.tsv")
steps <- rd(root, "background_steps.tsv")
st_sum <- do.call(rbind, lapply(split(steps, steps$timing), function(s) data.frame(timing = s$timing[1],
  q50 = rng(s$q50), q90 = rng(s$q90), q99 = rng(s$q99), nonpositive_pairs = sum(s$n_nonpositive), pairs = sum(s$n_pairs))))
# by wavelength class
steps$class <- steps$wavelength_class
st_cls <- do.call(rbind, lapply(split(steps, list(steps$timing, steps$class)), function(s) data.frame(timing = s$timing[1], class = s$class[1],
  q50 = sprintf("%.3f", stats::median(s$q50)), q90 = sprintf("%.3f", stats::median(s$q90)), q99 = sprintf("%.3f", stats::median(s$q99)),
  nonpositive_pairs = sum(s$n_nonpositive), pairs = sum(s$n_pairs))))
drv <- rd(root, "drivers.tsv"); drve <- rd(ex, "drivers.tsv")
fav_a <- function(x) { x <- x[x$timing == "a" & x$driver == "c1", ]; x$favoured_fraction_1440 }

# --- summary.md (main) ---
meas <- readRDS(file.path(root, "measure.rds"))
lines <- c("# W0.4 summary for G0 (plan rule: 10% ceiling in timing a)", "",
  "15 landscapes, timings a and b, arms A1-A6 (A0 traced; no time points). Source: results/step0/design.tsv.", "",
  fmt_block(d, "Plan rule"),
  "## c1 favoured fraction at day 1440, timing (a), per landscape (plan rule)", "",
  md_table(data.frame(landscape_id = drv$landscape_id[drv$timing == "a" & drv$driver == "c1"],
    chr = drv$chr[drv$timing == "a" & drv$driver == "c1"], dir = drv$dir[drv$timing == "a" & drv$driver == "c1"],
    ref = drv$ref[drv$timing == "a" & drv$driver == "c1"],
    fav = sprintf("%.4f", fav_a(drv)))), "",
  "## Skipped chromosomes (landscape-level)", "",
  md_table(unique(drv[drv$skipped != "" & !is.na(drv$skipped), c("landscape_id", "timing", "skipped")])), "",
  "## Background one-step differences |Delta| = |log(f(neighbour)/f(karyotype))|, GRF only", "",
  "Top 20 karyotypes of the first time point (timing a: day-1440 background; timing b: the founder, one karyotype, 44 neighbours). Quantiles per landscape in background_steps.tsv; here the median (range) over the 15 landscapes, then medians by wavelength class. Effects for comparison: s = log m = 0.0953 (x1.1), 0.262 (x1.3), 0.693 (x2).", "",
  md_table(st_sum), "", md_table(st_cls), "")
writeLines(lines, file.path(root, "summary.md"))

# --- exploratory summary ---
side <- function(a, b, tm_filter = "a") {
  rows <- list()
  for (arm in sort(unique(a$arm))) {
    sa <- a[a$timing == "a" & a$arm == arm, ]; sb <- b[b$timing == "a" & b$arm == arm, ]
    wa <- sa[!sa$no_sweep, ]; wb <- sb[!sb$no_sweep, ]
    sh <- function(w) sum(w$int_T50 <= 3, na.rm = TRUE)
    rows[[length(rows) + 1L]] <- data.frame(arm = arm,
      sweeps_10pct = sprintf("%d/15", nrow(wa)), sweeps_1pct = sprintf("%d/15", nrow(wb)),
      int_T50_10pct = rng(wa$int_T50), int_T50_1pct = rng(wb$int_T50),
      T50_le3_10pct = sh(wa), T50_le3_1pct = sh(wb),
      fav1_first_10pct = rngp(wa$fav1_first), fav1_first_1pct = rngp(wb$fav1_first), stringsAsFactors = FALSE)
  }
  do.call(rbind, rows)
}
chg <- merge(drv[drv$timing == "a" & drv$driver == "c1", c("landscape_id", "chr", "dir", "ref", "favoured_fraction_1440")],
             drve[drve$timing == "a" & drve$driver == "c1", c("landscape_id", "chr", "dir", "ref", "favoured_fraction_1440")],
             by = "landscape_id", suffixes = c("_10pct", "_1pct"))
chg$same_c1 <- chg$chr_10pct == chg$chr_1pct & chg$dir_10pct == chg$dir_1pct
chg$favoured_fraction_1440_10pct <- sprintf("%.4f", chg$favoured_fraction_1440_10pct)
chg$favoured_fraction_1440_1pct <- sprintf("%.4f", chg$favoured_fraction_1440_1pct)
chg_all <- merge(drv[drv$timing == "a", c("landscape_id", "driver", "chr", "dir")], drve[drve$timing == "a", c("landscape_id", "driver", "chr", "dir")],
                 by = c("landscape_id", "driver"), suffixes = c("_10", "_1"))
chg_all$same <- chg_all$chr_10 == chg_all$chr_1 & chg_all$dir_10 == chg_all$dir_1
lines_e <- c("# W0.4 exploratory: 1% ceiling in the driver rule (timing a only)", "",
  "EXPLORATORY. Not the plan's rule. The only change: cfg$max_fraction_a = 0.01 instead of 0.10; same backgrounds, same draws, same seeds. A question for Tao at G0.", "",
  sprintf("Drivers changed by the 1%% ceiling: %d of %d driver slots (c1-c3, 15 landscapes) differ in chromosome or direction; c1 differs in %d of 15 landscapes.",
          sum(!chg_all$same), nrow(chg_all), sum(!chg$same_c1)), "",
  "## Side by side, timing (a)", "", md_table(side(d, de)), "",
  "## c1 at day 1440 under both rules", "", md_table(chg[, c("landscape_id", "chr_10pct", "dir_10pct", "favoured_fraction_1440_10pct", "chr_1pct", "dir_1pct", "favoured_fraction_1440_1pct", "same_c1")]), "",
  fmt_block(de, "1% ceiling (timing a)"),
  "## Skipped chromosomes under the 1% ceiling", "",
  md_table(unique(drve[drve$skipped != "" & !is.na(drve$skipped), c("landscape_id", "timing", "skipped")])), "")
writeLines(lines_e, file.path(ex, "summary.md"))

# --- figures ---
cls_cols <- c(w0.2 = "#7b3294", w0.4 = "#0072B2", w0.8 = "#009E73", w1.2 = "#E69F00", w1.6 = "#D55E00")
cls_lab <- c(w0.2 = "wavelength 0.2", w0.4 = "wavelength 0.4", w0.8 = "wavelength 0.8", w1.2 = "wavelength 1.2", w1.6 = "wavelength 1.6")
lands <- rd(root, "design.tsv")[, c("landscape_id", "wavelength_class")]
lands <- unique(lands)
curves <- function(dir, timing, d) {
  out <- list()
  for (i in seq_len(nrow(d))) {
    r <- d[i, ]; if (r$timing != timing || r$arm == "A0") next
    tr <- readRDS(file.path(dir, "trace", sprintf("%s_%s_%s.rds", r$landscape_id, timing, r$arm)))
    first <- if (timing == "a") 1440 else r$first
    if (is.na(first)) next
    tr <- tr[tr$day >= first, ]
    out[[length(out) + 1L]] <- data.frame(landscape_id = r$landscape_id, wavelength_class = r$wavelength_class, arm = r$arm,
                                          days = tr$day - first, fav = tr$fav_1)
  }
  do.call(rbind, out)
}
arm_lab <- c(A1 = "A1 step x1.1", A2 = "A2 step x1.3", A3 = "A3 step x2", A4 = "A4 three drivers x1.1", A5 = "A5 three drivers x1.3", A6 = "A6 linear x1.1")
savefig <- function(p, name, w, h) {
  ggsave(file.path(fig_dir, paste0(name, ".pdf")), p, width = w, height = h)
  ggsave(file.path(fig_dir, paste0(name, ".png")), p, width = w, height = h, dpi = 150)
}
for (tm in c("a", "b")) {
  cv <- curves(root, tm, d)
  cv$arm <- factor(arm_lab[cv$arm], levels = arm_lab)
  cv$days1 <- cv$days + 1   # +1 so that day 0 is visible on the log axis
  p <- ggplot(cv, aes(days1, fav, group = landscape_id, colour = wavelength_class)) +
    geom_hline(yintercept = c(0.15, 0.5, 0.85), linetype = "dashed", colour = "grey60", linewidth = 0.3) +
    geom_line(linewidth = 0.35, alpha = 0.85) + facet_wrap(~arm, ncol = 3) +
    scale_x_log10(breaks = c(1, 3, 10, 30, 100, 300), labels = c(0, 2, 9, 29, 99, 299)) +
    scale_colour_manual(values = cls_cols, labels = cls_lab, name = NULL) +
    scale_y_continuous(breaks = c(0, 0.15, 0.5, 0.85, 1)) +
    labs(x = "Days since the first time point (log scale, day + 1)", y = "Favoured fraction of c1",
         title = sprintf("Sweep curves, timing (%s); dashed lines at 15, 50, 85%%", tm)) +
    theme_bw(base_size = 10) + theme(legend.position = "bottom")
  savefig(p, paste0("sweep_curves_", tm), 9, 6)
}
iv <- function(dd, panel) {
  x <- dd[!dd$no_sweep & !is.na(dd$int_T50), c("landscape_id", "wavelength_class", "timing", "arm", "int_T50")]
  x$panel <- panel; x
}
iv_all <- rbind(iv(d, "plan rule (10% ceiling)"), iv(de, "EXPLORATORY: 1% ceiling"))
iv_all$arm <- factor(iv_all$arm, levels = paste0("A", 1:6))
iv_all$column <- ifelse(iv_all$panel == "plan rule (10% ceiling)", paste0("timing ", iv_all$timing), "EXPLORATORY 1% ceiling, timing a")
iv_all$column <- factor(iv_all$column, levels = c("timing a", "timing b", "EXPLORATORY 1% ceiling, timing a"))
p <- ggplot(iv_all, aes(arm, int_T50, colour = wavelength_class)) +
  geom_hline(yintercept = 3, linetype = "dashed", colour = "grey60", linewidth = 0.3) +
  geom_point(position = position_jitter(width = 0.15, height = 0, seed = 1), size = 1.6, alpha = 0.9) +
  facet_wrap(~column, nrow = 1) + scale_y_log10(breaks = c(1, 3, 10, 30, 100, 300)) +
  scale_colour_manual(values = cls_cols, labels = cls_lab, name = NULL) +
  labs(x = "Arm", y = "Interval to T50 (days since the first time point; log scale)",
       title = "Interval to T50 per arm; one dot per landscape with a sweep (dashed: 3 days)",
       subtitle = "Right panel: exploratory rule, not the plan's") + theme_bw(base_size = 10) + theme(legend.position = "bottom")
savefig(p, "intervals", 11, 4.8)
cat("done\n")
