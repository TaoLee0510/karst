# Data section: sampling timelines of the Salehi and Kester data.
#
# Salehi: every sequenced sample of the paper's metadata, as passage against
# sub-line, with the parent links and the cells per sample (from the
# benchmark's 277 input count matrices; a sample's cell count is the same in
# every matrix that holds it, checked below). Kester: the five cultures as in
# dev/kester_sampling/kester_sampling_timeline.svg, with the cells that
# entered the KARST count tables next to the published counts.
#
# Writes figures/data/{salehi_sampling,kester_sampling}.{pdf,png},
# results/data/{salehi_samples,kester_samples}.tsv, facts data_sampling.
#
# Comp report: copied from Ver11's code/data/01_sampling.R. Change: the Salehi
# figure is 16:9 (10 x 5.625 in), in two columns: the cell lines and the
# xenografts SA532, SA1035, SA535 on the left, SA609 on the right (one
# passage axis for all xenografts). The Kester figure is unchanged.
source(file.path(Sys.getenv("COMP_ROOT", "."), "code", "lib", "common.R"))
suppressPackageStartupMessages(library(patchwork))

# ------------------------------------------------------------------ Salehi
meta <- read_rc_csv("data", "paper", "raw", "salehi", "metadata.csv")
input_dir <- rc_path("data", "paper", "processed", "salehi", "alfak_inputs")
files <- list.files(input_dir, full.names = TRUE)
# The input columns are named by passage; the lineage table gives the samples
# (uids) of each trajectory in the same order.
lineages <- read_rc_rds("data", "paper", "processed", "salehi", "lineages.Rds")
cells <- list()
for (f in files) {
  x <- readRDS(f)$x
  ids <- lineages[[sub("\\.Rds$", "", basename(f))]]$ids
  if (length(ids) != ncol(x)) stop("Lineage and input disagree: ", basename(f))
  cs <- colSums(x)
  for (j in seq_along(ids)) {
    u <- as.character(ids[[j]])
    cells[[u]] <- c(cells[[u]], cs[[j]])
  }
}
cells_unique <- vapply(cells, function(v) length(unique(v)), integer(1))
if (any(cells_unique != 1L)) stop("A sample has different cell counts in different inputs: ", paste(names(which(cells_unique != 1L)), collapse = ", "))
n_in <- vapply(cells, length, integer(1))
cells <- vapply(cells, `[[`, numeric(1), 1)
meta$cells <- unname(cells[as.character(meta$uid)])
meta$n_trajectories <- unname(n_in[as.character(meta$uid)])
meta$n_trajectories[is.na(meta$n_trajectories)] <- 0L
meta$passage <- as.integer(sub("^X", "", meta$timepoint))
meta$cell_line_system <- ifelse(meta$PDX_id %in% c("SA039", "SA906"), "hTERT", "PDX")
meta$treatment <- ifelse(meta$on_treatment == "y", "cisplatin",
                         ifelse(grepl("Holiday", meta$label), "drug holiday", "untreated"))

family_order <- c("SA039", "SA906", "SA532", "SA1035", "SA535", "SA609")
main_lines <- c("SA039U", "SA906a", "SA532", "SA1035U", "SA535_CISPLATIN_CombinedU", "SA609")
short_label <- function(label, name) {
  lab <- gsub("  +", " ", label)
  lab <- sub("^TNBC-SA[0-9]+ ", "", lab)
  lab <- sub("^p53-/- ", "p53−/− ", lab)
  lab <- sub("^Rx", "cisplatin", sub("^UnRx", "untreated", sub("^Holiday", "holiday", lab)))
  sprintf("%s  (%s)", name, lab)
}
rows <- unique(meta[, c("PDX_id", "datasetname", "label", "cell_line_system")])
rows <- rows[!duplicated(rows$datasetname), ]
rows$start <- vapply(rows$datasetname, function(d) min(meta$passage[meta$datasetname == d]), numeric(1))
rows$main <- rows$datasetname %in% main_lines
rows <- rows[order(match(rows$PDX_id, family_order), !rows$main, rows$start, rows$datasetname), ]
rows$row_label <- short_label(rows$label, sub("_CISPLATIN_Combined", "-", rows$datasetname))

tx_col <- c(untreated = "#203A50", cisplatin = "#b3261e", `drug holiday` = "#c98a00")

timeline_panel <- function(system, title, step, families = NULL, xlim = NULL) {
  r <- rows[rows$cell_line_system == system & (is.null(families) | rows$PDX_id %in% families), ]
  r$y <- rev(seq_len(nrow(r)))
  # A gap between families.
  fam_gap <- cumsum(c(0, diff(match(r$PDX_id, family_order)) != 0))
  r$y <- r$y + 0.6 * (max(fam_gap) - fam_gap)
  m <- meta[meta$cell_line_system == system & meta$datasetname %in% r$datasetname, ]
  m$y <- r$y[match(m$datasetname, r$datasetname)]
  e <- merge(m[!is.na(m$parent), c("uid", "parent", "passage", "y", "treatment")],
             m[, c("uid", "passage", "y")], by.x = "parent", by.y = "uid", suffixes = c("", "_parent"))
  fam <- do.call(rbind, lapply(split(r, r$PDX_id), function(d) data.frame(PDX_id = d$PDX_id[1], y = max(d$y) + 0.55)))
  xr <- if (is.null(xlim)) range(m$passage) else xlim
  ggplot() +
    geom_segment(data = e, aes(x = passage_parent, y = y_parent, xend = passage, yend = y, colour = treatment),
                 linewidth = 0.6, lineend = "round") +
    geom_point(data = m[!is.na(m$cells), ], aes(x = passage, y = y, fill = treatment), shape = 21, colour = "white", size = 2.2, stroke = 0.5) +
    # Samples that no benchmark input holds (no count matrix): hollow.
    geom_point(data = m[is.na(m$cells), ], aes(x = passage, y = y, colour = treatment), shape = 21, fill = "white", size = 1.9, stroke = 0.7) +
    geom_text(data = m[!is.na(m$cells), ], aes(x = passage, y = y - 0.4, label = cells),
              size = 1.75, colour = INK2, family = FONT) +
    geom_text(data = fam, aes(x = xr[1] - 0.012 * diff(xr), y = y, label = PDX_id), hjust = 0, size = 2.3,
              fontface = "bold", colour = INK, family = FONT) +
    scale_colour_manual(values = tx_col, limits = names(tx_col), guide = "none") +
    scale_fill_manual(values = tx_col, limits = names(tx_col), name = "Sample, and the interval leading to it:") +
    scale_y_continuous(breaks = r$y, labels = r$row_label, expand = expansion(add = c(0.6, 0.4))) +
    scale_x_continuous(breaks = seq(0, 100, step), expand = expansion(add = 0.9)) +
    coord_cartesian(xlim = xr) +
    labs(x = "Passage", y = NULL, title = title) +
    theme(panel.grid.major.y = element_line(colour = "#eeede8", linewidth = 0.3),
          panel.grid.major.x = element_line(colour = "#eeede8", linewidth = 0.3),
          plot.title = element_text(size = 8.6, face = "bold", colour = INK),
          axis.text.y = element_text(size = 6, hjust = 1), axis.text.x = element_text(size = 6.6),
          axis.title.x = element_text(size = 7.5),
          axis.line.y = element_blank(), axis.ticks.y = element_blank(),
          legend.position = "top")
}
meta$treatment <- factor(meta$treatment, levels = names(tx_col))
pdx_x <- range(meta$passage[meta$cell_line_system == "PDX"])
p_h <- timeline_panel("hTERT", "184-hTERT cell lines: one passage ≈ 5 days", 5)
p_p1 <- timeline_panel("PDX", "Xenografts SA532, SA1035, SA535: one passage ≈ 15 days", 1, c("SA532", "SA1035", "SA535"), pdx_x)
p_p2 <- timeline_panel("PDX", "Xenograft SA609: one passage ≈ 15 days", 1, "SA609", pdx_x)
p_h <- p_h + guides(fill = "none")  # cell lines: untreated only; one legend, from the xenograft panels
n_h <- sum(rows$cell_line_system == "hTERT")
n_p1 <- sum(rows$PDX_id %in% c("SA532", "SA1035", "SA535")); n_p2 <- sum(rows$PDX_id == "SA609")
# 16:9: two columns; one legend for all panels (they share the treatment scale).
left <- (p_h / p_p1) + plot_layout(heights = c(n_h + 1.2, n_p1 + 2.4))
fig <- (left | p_p2) + plot_layout(widths = c(1, 1), guides = "collect") &
  theme(legend.position = "top", legend.justification = "left", legend.text = element_text(size = 7.5),
        legend.title = element_text(size = 7.5))
fig <- fig + plot_annotation(
  title = "Single-cell DNA sampling in the Salehi et al. (2021) data",
  subtitle = sprintf("%d samples from %d sub-lines of %d models. Numbers under the points: cells per sample in the evaluation's inputs; hollow points: the %d samples\nof %s, whose trajectories are not among the %d inputs.",
                     nrow(meta), nrow(rows), length(family_order), sum(is.na(meta$cells)),
                     paste(sort(unique(meta$datasetname[is.na(meta$cells)])), collapse = ", "), length(files)),
  theme = theme(plot.title = element_text(face = "bold", size = 11, family = FONT, colour = INK),
                plot.subtitle = element_text(size = 7.8, family = FONT, colour = INK2)))
save_fig(fig, "salehi_sampling", "data", width = 10, height = 5.625)

salehi_tab <- meta[order(match(meta$PDX_id, family_order), meta$datasetname, meta$passage),
                   c("PDX_id", "datasetname", "label", "timepoint", "passage", "uid", "parent", "treatment", "cells", "n_trajectories")]
save_table(salehi_tab, "salehi_samples", "data")
fam_tab <- do.call(rbind, lapply(split(meta, meta$PDX_id), function(d) data.frame(
  model = d$PDX_id[1], system = d$cell_line_system[1], sublines = length(unique(d$datasetname)),
  samples = nrow(d), samples_in_inputs = sum(!is.na(d$cells)), cells = sum(d$cells, na.rm = TRUE),
  cells_median = stats::median(d$cells, na.rm = TRUE), passages = paste(range(d$passage), collapse = "–"))))
fam_tab <- fam_tab[match(family_order, fam_tab$model), ]
save_table(fam_tab, "salehi_models", "data")

# ------------------------------------------------------------------ Kester
ks <- utils::read.delim(repo_path("dev", "kester_sampling", "samples.tsv"), stringsAsFactors = FALSE)
used <- list()
for (cult in c("APKS1", "APKS2", "APKS3", "A3", "AP1")) {
  sub_dir <- if (cult %in% c("A3", "AP1")) "cohort_backbone_a3_ap1" else "cohort_backbone"
  d <- read_rc_tsv("data", "kester", "results", sub_dir, paste0(cult, "_karst_counts.tsv"))
  cs <- colSums(d[, -1, drop = FALSE])
  used[[cult]] <- data.frame(culture = cult, passage = as.integer(names(cs)), cells_used = as.numeric(cs),
                             karyotypes_used = colSums(d[, -1, drop = FALSE] > 0))
}
used <- do.call(rbind, used)
ks <- merge(ks, used, by = c("culture", "passage"), all.x = TRUE)
ks$published_cells <- ifelse(is.na(ks$figure_2d_cells), ks$toverboom_clustered_cells, ks$figure_2d_cells)
cult_order <- c("APKS1", "APKS2", "APKS3", "A3", "AP1")
ks <- ks[order(match(ks$culture, cult_order), ks$passage), ]
ks$y <- match(ks$culture, rev(cult_order))
kcol <- c(APKS1 = "#087B70", APKS2 = "#285E9C", APKS3 = "#AA4F1D", A3 = "#61528E", AP1 = "#765724")
lab <- do.call(rbind, lapply(split(ks, ks$culture), function(d) data.frame(
  culture = d$culture[1], y = d$y[1],
  text = sprintf("%d harvests · %d cells", nrow(d), sum(d$cells_used, na.rm = TRUE)))))
p_k <- ggplot(ks) +
  geom_segment(data = data.frame(y = 1:5), aes(x = 1, xend = 25, y = y, yend = y), colour = "#AEC2CA", linewidth = 0.5) +
  geom_point(aes(x = passage, y = y, fill = culture), shape = 21, colour = "white", size = 3.4, stroke = 0.7) +
  geom_text(aes(x = passage, y = y + 0.27, label = paste0("P", passage), colour = culture), size = 2.6,
            fontface = "bold", family = FONT) +
  geom_text(aes(x = passage, y = y - 0.27, label = sprintf("%d cells", cells_used)), size = 2.2,
            colour = INK2, family = FONT) +
  geom_text(data = lab, aes(x = -4.2, y = y + 0.1, label = culture, colour = culture), hjust = 0, size = 3.4,
            fontface = "bold", family = FONT) +
  geom_text(data = lab, aes(x = -4.2, y = y - 0.2, label = text), hjust = 0, size = 2.2, colour = INK2, family = FONT) +
  scale_fill_manual(values = kcol, guide = "none") + scale_colour_manual(values = kcol, guide = "none") +
  scale_x_continuous(breaks = c(1, 5, 10, 15, 20, 25), limits = c(-4.3, 26)) +
  scale_y_continuous(limits = c(0.5, 5.5)) +
  labs(x = "Culture passage (cultures split weekly)", y = NULL,
       title = "Single-cell DNA sampling in the Kester et al. (2022) organoid cultures",
       subtitle = "Five cultures, 16 harvests. Cells per harvest are those in the KARST count tables (after quality control).") +
  theme(axis.line.y = element_blank(), axis.ticks.y = element_blank(), axis.text.y = element_blank(),
        panel.grid.major.y = element_blank(), panel.grid.major.x = element_line(colour = "#eeede8", linewidth = 0.3))
save_fig(p_k, "kester_sampling", "data", width = 9.5, height = 4.2)
save_table(ks[, c("culture", "passage", "biosample", "downloaded_runs", "published_cells", "cells_used", "karyotypes_used")],
           "kester_samples", "data")

set_facts("data_sampling",
  d_salehi_samples = nrow(meta), d_salehi_samples_in_inputs = sum(!is.na(meta$cells)),
  d_salehi_sublines = nrow(rows), d_salehi_models = length(family_order), d_salehi_inputs = length(files),
  d_salehi_cells_median = stats::median(meta$cells, na.rm = TRUE),
  d_salehi_cells_range = paste(range(meta$cells, na.rm = TRUE), collapse = "–"),
  d_kester_harvests = nrow(ks), d_kester_cells_used = sum(ks$cells_used, na.rm = TRUE),
  d_kester_cells_published = sum(ks$published_cells),
  d_kester_cells_range = paste(range(ks$cells_used, na.rm = TRUE), collapse = "–"))
finish_script()
