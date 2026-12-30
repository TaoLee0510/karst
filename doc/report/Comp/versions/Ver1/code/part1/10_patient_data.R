# Part 1: the patient data, by cancer type and by sample.
#
# Reads the ALFA-K inputs of the four cohorts in the freeze
# (data/pancan/processed/ALFA_K/<cohort>/ALFA-K_inputs/*.Rds: one count matrix
# per dataset, karyotypes x time points, column names = day of the time point;
# the all-diploid karyotype is already removed, as KARST and alfak receive
# them) and the time-point labels of the count files
# (karyotype_count/<dataset>.RObj) where their columns match the input's.
# Describes the data only; no method is run.
#
# Writes figures/part1/patients_sampling (16:9), figures/part1/patients_sparsity
# (16:9), results/part1/patients_*.tsv, tables/part1/patients_by_cohort.tsv,
# tables/part1/patients_by_sample.tsv, facts part1_patients.json.
source(file.path(Sys.getenv("COMP_ROOT", "."), "code", "lib", "common.R"))
suppressPackageStartupMessages(library(patchwork))

COHORTS <- c("GBM", "Ovarian", "HNSC", "Melanoma")
COHORT_LABEL <- c(GBM = "Glioblastoma (GBM)", Ovarian = "Ovarian cancer", HNSC = "Head and neck (HNSC)",
                  Melanoma = "Melanoma")
MINOBS <- c(5, 10, 20)

parse_k <- function(s) do.call(rbind, lapply(strsplit(s, ".", fixed = TRUE), as.integer))

# KARST's majors (step 2): >= 1% of the cells at some time point and >= 3 cells
# in all. Their one-step neighbours (copy number 1 to the largest observed + 1)
# that are not majors themselves; the share of those seen in at least one cell.
majors_and_neighbours <- function(X, K) {
  depth <- colSums(X)
  phi <- apply(sweep(X, 2, pmax(depth, 1), "/"), 1, max)
  major <- phi >= 0.01 & rowSums(X) >= 3
  if (!any(major)) return(c(n_major = 0, n_nb = 0, nb_seen = NA))
  cmax <- max(K) + 1
  keys <- apply(K, 1, paste, collapse = ".")
  seen <- keys[rowSums(X) > 0]
  nb <- character(0)
  for (m in which(major)) for (c in seq_len(ncol(K))) for (d in c(-1L, 1L)) {
    v <- K[m, ]; v[c] <- v[c] + d
    if (v[c] >= 1 && v[c] <= cmax) nb <- c(nb, paste(v, collapse = "."))
  }
  nb <- setdiff(unique(nb), keys[major])
  c(n_major = sum(major), n_nb = length(nb), nb_seen = mean(nb %in% seen))
}

rows <- list(); tp_rows <- list()
for (co in COHORTS) {
  dir <- rc_path("data", "pancan", "processed", "ALFA_K", co, "ALFA-K_inputs")
  for (f in sort(list.files(dir, pattern = "\\.Rds$", full.names = TRUE))) {
    ds <- sub("\\.Rds$", "", basename(f))
    X <- as.matrix(readRDS(f)$x)
    storage.mode(X) <- "double"
    days <- as.numeric(colnames(X))
    K <- parse_k(rownames(X))
    # Time-point labels of the count file, when its columns are the input's time points.
    lab <- rep(NA_character_, ncol(X))
    cf <- file.path(rc_home, "data", "pancan", "processed", "ALFA_K", co, "karyotype_count", paste0(ds, ".RObj"))
    if (file.exists(cf)) {
      e <- new.env(); n <- load(rc_path("data", "pancan", "processed", "ALFA_K", co, "karyotype_count", paste0(ds, ".RObj")), envir = e)
      cm <- get(n[[1]], e)
      if (ncol(cm) == ncol(X)) lab <- colnames(cm)
    }
    tot <- rowSums(X)
    mn <- majors_and_neighbours(X, K)
    rows[[length(rows) + 1L]] <- data.frame(
      cohort = co, dataset = ds, n_tp = ncol(X), first_day = min(days), last_day = max(days),
      span_days = max(days) - min(days), cells_total = sum(X), karyotypes = sum(tot > 0),
      single = mean(tot[tot > 0] == 1), multi_tp = mean(rowSums(X[tot > 0, , drop = FALSE] > 0) >= 2),
      class_1 = mean(tot[tot > 0] == 1), class_2_4 = mean(tot[tot > 0] >= 2 & tot[tot > 0] <= 4),
      class_5_19 = mean(tot[tot > 0] >= 5 & tot[tot > 0] <= 19), class_20 = mean(tot[tot > 0] >= 20),
      freq5 = sum(tot >= 5), freq10 = sum(tot >= 10), freq20 = sum(tot >= 20),
      n_major = mn[["n_major"]], n_nb = mn[["n_nb"]], nb_seen = mn[["nb_seen"]],
      stringsAsFactors = FALSE)
    for (j in seq_len(ncol(X))) {
      tp_rows[[length(tp_rows) + 1L]] <- data.frame(
        cohort = co, dataset = ds, tp = j, day = days[j], day_rel = days[j] - min(days), label = lab[j],
        cells = sum(X[, j]), karyotypes = sum(X[, j] > 0),
        top_share = if (sum(X[, j]) > 0) max(X[, j]) / sum(X[, j]) else NA_real_, stringsAsFactors = FALSE)
    }
  }
}
ds <- do.call(rbind, rows)
tp <- do.call(rbind, tp_rows)
# Largest clone: the largest share at any time point of the dataset.
ds$top_share <- tapply(tp$top_share, paste(tp$cohort, tp$dataset), max, na.rm = TRUE)[paste(ds$cohort, ds$dataset)]
ds$cells_tp_min <- tapply(tp$cells, paste(tp$cohort, tp$dataset), min)[paste(ds$cohort, ds$dataset)]
ds$cells_tp_max <- tapply(tp$cells, paste(tp$cohort, tp$dataset), max)[paste(ds$cohort, ds$dataset)]
save_table(ds, "patients_datasets", "part1")
save_table(tp, "patients_timepoints", "part1")

# ---------------------------------------------------------------- page tables
big <- function(x) formatC(x, format = "d", big.mark = ",")
rng <- function(x) if (min(x) == max(x)) big(min(x)) else paste0(big(min(x)), "–", big(max(x)))
medr <- function(x) sprintf("%s (%s)", big(round(stats::median(x))), rng(x))
pc <- function(x) paste0(round(100 * x), "%")
medpc <- function(x) sprintf("%s (%s–%s)", pc(stats::median(x, na.rm = TRUE)), pc(min(x, na.rm = TRUE)), pc(max(x, na.rm = TRUE)))
label_note <- function(co) {
  l <- unique(stats::na.omit(tp$label[tp$cohort == co]))
  if (!length(l) || length(l) > 4) "" else paste(l, collapse = " → ")
}
coh <- do.call(rbind, lapply(COHORTS, function(co) {
  d <- ds[ds$cohort == co, ]; t <- tp[tp$cohort == co, ]
  data.frame(
    `Cancer type` = COHORT_LABEL[[co]],
    Datasets = nrow(d),
    `Time points per dataset` = rng(d$n_tp),
    `Time-point labels in the count files` = ifelse(nzchar(label_note(co)), label_note(co), "–"),
    `Days, first to last time point` = rng(d$span_days),
    `Cells per time point, median (range)` = medr(t$cells),
    `Karyotypes per dataset, median (range)` = medr(d$karyotypes),
    `Karyotypes seen in one cell` = medpc(d$single),
    `Karyotypes seen at two or more time points` = medpc(d$multi_tp),
    `Largest clone at a time point` = medpc(d$top_share),
    `KARST majors per dataset` = medr(d$n_major),
    `Karyotypes with ≥ 5 / 10 / 20 cells (alfak's minobs)` = sprintf("%s / %s / %s", big(round(stats::median(d$freq5))),
                                                                  big(round(stats::median(d$freq10))), big(round(stats::median(d$freq20)))),
    `One-step neighbours of the majors seen at all` = medpc(d$nb_seen),
    check.names = FALSE, stringsAsFactors = FALSE)
}))
# The page shows it transposed: one row per statistic, one column per cancer type.
coh_t <- data.frame(Statistic = names(coh)[-1], t(as.matrix(coh[, -1])), check.names = FALSE, stringsAsFactors = FALSE)
names(coh_t) <- c("", coh[["Cancer type"]])
dt <- out_dir("tables", "part1")
utils::write.table(coh_t, file.path(dt, "patients_by_cohort.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)

per <- do.call(rbind, lapply(seq_len(nrow(ds)), function(i) {
  d <- ds[i, ]; t <- tp[tp$cohort == d$cohort & tp$dataset == d$dataset, ]
  data.frame(
    `Cancer type` = d$cohort, Dataset = d$dataset,
    `Days of the time points` = paste(big(t$day_rel), collapse = " · "),
    `Cells per time point` = paste(big(t$cells), collapse = " · "),
    `Karyotypes per time point` = paste(big(t$karyotypes), collapse = " · "),
    `Karyotypes in all` = big(d$karyotypes),
    `Seen in one cell` = pc(d$single), `Seen at ≥ 2 time points` = pc(d$multi_tp),
    `Largest clone` = pc(d$top_share), `KARST majors` = big(d$n_major),
    `≥ 5 / 10 / 20 cells` = sprintf("%d / %d / %d", d$freq5, d$freq10, d$freq20),
    `Neighbours of majors seen` = ifelse(is.na(d$nb_seen), "–", sprintf("%s of %s", pc(d$nb_seen), big(d$n_nb))),
    check.names = FALSE, stringsAsFactors = FALSE)
}))
utils::write.table(per, file.path(dt, "patients_by_sample.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)

# ---------------------------------------------------------------- figure 1: sampling (16:9)
ord <- function(co) {
  d <- ds[ds$cohort == co, ]
  d$dataset[order(-d$span_days, d$dataset)]
}
timeline <- function(co, show_x_title = TRUE) {
  t <- tp[tp$cohort == co, ]
  t$dataset <- factor(t$dataset, levels = rev(ord(co)))
  span <- max(t$day_rel)
  ggplot(t, aes(day_rel, dataset)) +
    geom_line(aes(group = dataset), colour = AXIS, linewidth = 0.5) +
    geom_point(aes(size = cells), shape = 21, fill = "#3d4a5c", colour = "white", stroke = 0.4) +
    # Labels above the odd and below the even time points, so that close time points stay readable.
    geom_text(aes(y = as.numeric(dataset) + ifelse(tp %% 2 == 1, 0.36, -0.36), label = big(cells)),
              size = 2.1, colour = INK2, family = FONT) +
    scale_size_area(max_size = 4.2, limits = c(0, max(tp$cells)), breaks = c(100, 1000, 3000), guide = "none") +
    scale_x_continuous(trans = scales::pseudo_log_trans(sigma = 1, base = 10), breaks = c(0, 1, 10, 100, 1000),
                       labels = function(x) big(round(x)), expand = expansion(mult = c(0.04, 0.06)), limits = c(0, max(span, 1))) +
    labs(title = sprintf("%s: %d dataset%s", COHORT_LABEL[[co]], length(unique(t$dataset)), ifelse(length(unique(t$dataset)) > 1, "s", "")),
         x = if (show_x_title) "days since the first time point (log scale)" else NULL, y = NULL) +
    theme(plot.title = element_text(size = 9, face = "bold", colour = INK),
          axis.text.y = element_text(size = 6.6), panel.grid.major.x = element_line(colour = GRID, linewidth = 0.3),
          panel.grid.major.y = element_blank())
}
p_sampling <- (timeline("GBM") | (timeline("Ovarian", FALSE) / timeline("HNSC", FALSE) / timeline("Melanoma") +
                                     plot_layout(heights = c(13, 4, 5)))) +
  plot_layout(widths = c(1, 1)) +
  plot_annotation(
    title = "Patient data: when each dataset was sampled, and how many cells each time point has",
    subtitle = paste0("One row per dataset, one point per time point; point area and numbers: cells in the methods' input ",
                      "(the all-diploid karyotype removed). Days: the files' time-point names."),
    theme = theme(plot.title = element_text(face = "bold", size = 11, colour = INK),
                  plot.subtitle = element_text(size = 8.4, colour = INK2)))
save_fig(p_sampling, "patients_sampling", "part1", width = 10, height = 5.625)

# ---------------------------------------------------------------- figure 2: sparsity (16:9)
tp$cohort_f <- factor(COHORT_LABEL[tp$cohort], levels = COHORT_LABEL[COHORTS])
lim <- c(1, max(tp$cells))
pa <- ggplot(tp[tp$cells > 0, ], aes(cells, karyotypes)) +
  geom_abline(slope = 1, intercept = 0, linetype = "dashed", colour = MUTED, linewidth = 0.4) +
  geom_point(size = 1.5, colour = "#3d4a5c", alpha = 0.85) +
  facet_wrap(~cohort_f, nrow = 2) +
  scale_x_log10(limits = lim, labels = big) + scale_y_log10(limits = lim, labels = big) +
  labs(title = "a  Karyotypes against cells, per time point",
       subtitle = "Dashed: every cell a karyotype of its own.", x = "cells at the time point", y = "distinct karyotypes") +
  theme(panel.grid.major.x = element_line(colour = GRID, linewidth = 0.3))

cl <- ds[, c("cohort", "dataset", "class_1", "class_2_4", "class_5_19", "class_20")]
long <- do.call(rbind, lapply(c("class_1", "class_2_4", "class_5_19", "class_20"), function(k)
  data.frame(cohort = cl$cohort, dataset = cl$dataset, class = k, share = cl[[k]])))
CLASS_LABEL <- c(class_1 = "1 cell", class_2_4 = "2–4", class_5_19 = "5–19", class_20 = "≥ 20 cells")
long$class <- factor(CLASS_LABEL[long$class], levels = rev(CLASS_LABEL))
long$cohort_f <- factor(long$cohort, levels = COHORTS)
ord_single <- ds$dataset[order(ds$cohort, -ds$class_1)]
long$dataset <- factor(long$dataset, levels = unique(ord_single))
pb <- ggplot(long, aes(dataset, share, fill = class)) +
  geom_col(width = 0.82, colour = "white", linewidth = 0.15) +
  facet_grid(. ~ cohort_f, scales = "free_x", space = "free_x") +
  scale_fill_manual(values = c(`1 cell` = "#d5dbe3", `2–4` = "#9fadbf", `5–19` = "#5f7189", `≥ 20 cells` = "#263446"),
                    breaks = unname(CLASS_LABEL), name = "cells of the karyotype, all time points") +
  scale_y_continuous(labels = function(x) paste0(round(100 * x), "%"), expand = c(0, 0)) +
  labs(title = "b  Karyotypes of each dataset by their number of cells",
       subtitle = "Share of the dataset's distinct karyotypes; datasets sorted by the share seen in one cell.",
       x = NULL, y = "share of karyotypes") +
  theme(axis.text.x = element_text(angle = 90, hjust = 1, vjust = 0.5, size = 5.6), legend.position = "top",
        legend.title = element_text(size = 7.5), legend.text = element_text(size = 7.5),
        legend.key.size = unit(8, "pt"), strip.text = element_text(size = 7.5))
p_sparsity <- (wrap_elements(full = pa) | wrap_elements(full = pb)) + plot_layout(widths = c(0.85, 1.4))
save_fig(p_sparsity, "patients_sparsity", "part1", width = 10, height = 5.625)

# ---------------------------------------------------------------- facts
cnt <- function(co) sum(ds$cohort == co)
set_facts("part1_patients", list(
  pt_n_datasets = nrow(ds), pt_n_cohorts = length(COHORTS),
  pt_n_gbm = cnt("GBM"), pt_n_ovarian = cnt("Ovarian"), pt_n_hnsc = cnt("HNSC"), pt_n_melanoma = cnt("Melanoma"),
  pt_two_tp = sum(ds$n_tp == 2), pt_multi_tp = sum(ds$n_tp > 2), pt_max_tp = max(ds$n_tp),
  pt_cells_lo = big(min(tp$cells)), pt_cells_hi = big(max(tp$cells)), pt_cells_med = big(round(stats::median(tp$cells))),
  pt_span_lo = big(min(ds$span_days)), pt_span_hi = big(max(ds$span_days)),
  pt_kary_lo = big(min(ds$karyotypes)), pt_kary_hi = big(max(ds$karyotypes)),
  pt_single_med = pc(stats::median(ds$single)), pt_multi_med = pc(stats::median(ds$multi_tp)),
  pt_single_gt50 = sum(ds$single > 0.5),
  pt_major_med = big(round(stats::median(ds$n_major))), pt_major_lo = big(min(ds$n_major)), pt_major_hi = big(max(ds$n_major)),
  pt_freq10_med = big(round(stats::median(ds$freq10))), pt_freq10_lt5 = sum(ds$freq10 < 5),
  pt_freq20_med = big(round(stats::median(ds$freq20))),
  pt_nb_seen_med = pc(stats::median(ds$nb_seen, na.rm = TRUE)), pt_nb_seen_max = pc(max(ds$nb_seen, na.rm = TRUE)),
  pt_one_kary = sum(ds$karyotypes <= 1), pt_tp_lt20 = sum(tp$cells < 20)
))
finish_script()
