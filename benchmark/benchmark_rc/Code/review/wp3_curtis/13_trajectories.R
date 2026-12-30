#!/usr/bin/env Rscript
# WP3a: inventory.tsv (one row per culture x time label) and trajectories.tsv
# (candidate trajectories, ranked) from the aggregate tables of 10_ - 12_.
#
# Usage: Rscript 13_trajectories.R <tables_dir>
# Reads numbat_folders.tsv, numbat_timepoints.tsv, numbat_clones.tsv,
# numbat_chromosomes.tsv, timepoint_map.tsv, ecb_passaging.tsv, thawed_lines.tsv
# and trajectory_ranking.tsv (the hand-written ranking).

suppressMessages(library(data.table))
args <- commandArgs(trailingOnly = TRUE)
stopifnot(length(args) == 1)
td <- args[1]
rd <- function(f) fread(file.path(td, f))
fo <- rd("numbat_folders.tsv"); tp <- rd("numbat_timepoints.tsv"); cl <- rd("numbat_clones.tsv")
ch <- rd("numbat_chromosomes.tsv"); tm <- rd("timepoint_map.tsv"); ep <- rd("ecb_passaging.tsv")
tl <- rd("thawed_lines.tsv")

# ------------------------------------------------------------- inventory.tsv
inv <- merge(tm[, .(folder, hash, donor, culture, replicate, label, well, base, day, passage, day_source)],
             tp, by = c("folder", "hash"))
inv <- merge(inv, fo[, .(folder, status, numbat_version, final_iteration, converged)], by = "folder")
inv <- inv[status == "current"]
inv[, seq_run := sub(":.*", "", seq_runs)]
inv <- inv[, .(donor, culture, replicate, time_label = hash, label, well, base, day, passage,
               cells, n_numbat_clones = n_clones_present, n_numbat_clones_ge10 = n_clones_ge10,
               share_max_clone_post_ge0.9 = round(share_p_opt_ge0.9, 3),
               share_max_clone_post_lt0.5 = round(share_p_opt_lt0.5, 3),
               share_normal_compartment = round(share_normal_compartment, 3),
               share_cellseg_calls_conf_ge0.9 = round(share_cellseg_conf_ge0.9, 3),
               mean_ambiguous_segs_per_cell = round(mean_ambiguous_segs_per_cell, 2),
               n_cnv_segments,
               own09_n_karyotypes, own09_n_karyotypes_ge10, own09_share_diploid22 = round(own09_share_cells_diploid22, 3),
               clone_n_karyotypes, clone_n_karyotypes_ge10, clone_share_diploid22 = round(clone_share_cells_diploid22, 3),
               share_own09_eq_clone = round(share_own09_eq_clone, 3),
               median_umi_per_cell = round(median_umi_per_cell), seq_run, numbat_converged = converged,
               numbat_final_iteration = final_iteration, folder, day_source)]
setorder(inv, culture, replicate, day, time_label)
fwrite(inv, file.path(td, "inventory.tsv"), sep = "\t")

# ---------------------------------------------------- candidate trajectories
# Each time point is a set of hash tags (pooled); time points in time order.
cand <- list(
  list(id = "D2C2_R1", f = "Seq25.D2C2_R1", tps = list("D2C2_R1_T2", "D2C2_R1_T12"), lineage = "yes",
       sisters = "D2C2_R2, D2C2_R3 (same donor and culture, split at day 143-157, same schedule)",
       treat = "none between T2 and T12; seeding 500k -> 400k -> 250k -> 125k cells per passage; low viability at T9 (all D2 replicates)"),
  list(id = "D2C2_R3", f = "Seq25.D2C2_R3", tps = list("D2C2_R3_T2", "D2C2_R3_T12"), lineage = "yes",
       sisters = "D2C2_R1, D2C2_R2",
       treat = "as D2C2_R1"),
  list(id = "D2C2_R2", f = "D2C2_R2", tps = list(paste0("D2C2_R2_T2_", 1:6), "D2C2_R2_T12"), lineage = "yes",
       sisters = "D2C2_R1, D2C2_R3",
       treat = "as D2C2_R1; T2 has six hash wells (pooled here)"),
  list(id = "D1C3_E_M", f = "D1C3", tps = list("RG_D1C3_EARLY_042117", "RG_D1C3_MID"), lineage = "yes",
       sisters = "none sampled under the same schedule (D1C1, D1C2 are other clones of the same donor)",
       treat = "frozen at day 280, thawed later with normocin, then regrown to day 373"),
  list(id = "D1C3_E_L", f = "D1C3", tps = list("RG_D1C3_EARLY_042117", "RG_D1C3_LATE"), lineage = "yes",
       sisters = "none", treat = "frozen at day 730, thawed with normocin, regrown to day 862"),
  list(id = "D1C1_E_L", f = "D1C1", tps = list("RG_D1C1_EARLY_060917", "RG_D1C1_LATE_102219"), lineage = "yes",
       sisters = "none (D1C1 ECB replicates R1-R3 exist in Table S2/S3 but have no scRNA-seq here)",
       treat = "frozen at day 540, thawed with normocin, regrown to day 608; MID has only 8 cells"),
  list(id = "D1C2_E_M", f = "D1C2", tps = list("RG_D1C2_EARLY_042117", "RG_D1C2_MID"), lineage = "yes",
       sisters = "none", treat = "frozen at day 280, thawed with normocin, regrown to day 413"),
  list(id = "D1C2_E_L", f = "D1C2", tps = list("RG_D1C2_EARLY_042117", "RG_D1C2_LATE"), lineage = "yes",
       sisters = "none", treat = "Late sheet shows a thaw at day 334 and the freeze point of the late line at day 703"),
  list(id = "D2C2_E_M", f = "D2C2", tps = list("RG_D2C2_EARLY_052617", "RG_D2C2_MID"), lineage = "yes",
       sisters = "ECB replicates R1-R3 branch from this line after day 101",
       treat = "frozen at day 190, thawed with normocin, regrown to day 323"),
  list(id = "D2C2_E_L", f = "D2C2", tps = list("RG_D2C2_EARLY_052617", "RG_D2C2_LATE"), lineage = "yes",
       sisters = "ECB replicates R1-R3 branch from this line after day 101",
       treat = "frozen at day 623, thawed with normocin, regrown to day 756"),
  list(id = "D3C2_MB_M", f = "Seq19.RG_D3C2", tps = list("RG_D3C2_MID_BASE", "RG_D3C2_MID"), lineage = "uncertain",
       sisters = "ECB D3C2_R1, D3C2_R2 have one time point each (day 189)",
       treat = "meaning of _BASE unknown; if it is the thawed stock, the interval is day 190 -> 323"),
  list(id = "D3C2_LB_L", f = "Seq19.RG_D3C2", tps = list("RG_D3C2_LATE_BASE", "RG_D3C2_LATE"), lineage = "uncertain",
       sisters = "as above", treat = "meaning of _BASE unknown; if it is the thawed stock, the interval is day 638 -> 778"),
  list(id = "D3C1_MB_M", f = "Seq19.RG_D3C1", tps = list("RG_D3C1_MID_BASE", "RG_D3C1_MID"), lineage = "uncertain",
       sisters = "none", treat = "meaning of _BASE unknown"),
  list(id = "D3C1_LB_L", f = "Seq19.RG_D3C1", tps = list("RG_D3C1_LATE_BASE", "RG_D3C1_LATE"), lineage = "uncertain",
       sisters = "none", treat = "meaning of _BASE unknown"),
  list(id = "D2C3_R3", f = "Seq18.D2C3", tps = list("D2C3_R3_T1", "D2C3_R3_T4", "D2C3_R3_T8"), lineage = "yes",
       sisters = "D2C3_R1, D2C3_R2 exist (Table S2) but have no scRNA-seq here",
       treat = "none; seeding 500k -> 400k"),
  list(id = "D2C1_R3", f = "Seq24", tps = as.list(paste0("D2C1_R3_T", 0:12)), lineage = "yes",
       sisters = "D2C1_R1, D2C1_R2 sequenced (Seq20) but Numbat found no CNV; not in the folder",
       treat = "T0 is the parent before the split; seeding 500k -> 125k"),
  list(id = "D2C3_E_M", f = "D2C3", tps = list("RG_D2C3_EARLY_052617", "RG_D2C3_MID"), lineage = "yes",
       sisters = "ECB R1-R3 branch after day 101", treat = "frozen at day 190, thawed with normocin; CDKN2A sample unexplained"),
  list(id = "D2C3_E_L", f = "D2C3", tps = list("RG_D2C3_EARLY_052617", "RG_D2C3_LATE"), lineage = "yes",
       sisters = "as above", treat = "frozen at day 637, thawed with normocin"),
  list(id = "D3C3_d201_L", f = "D3C3", tps = list("RG_D3C3_090317", "RG_D3C3_LATE"), lineage = "yes",
       sisters = "none", treat = "frozen at day 651, thawed with normocin"),
  list(id = "D2C1_E_L", f = "D2C1", tps = list("RG_D2C1_EARLY_052617", c("RG_D2C1_LATE", "RG_D2C1_LATE_102219")),
       lineage = "uncertain", sisters = "ECB R1-R3 branch after day 101",
       treat = "the two LATE tags come from two sequencing runs and may not be the same sample; first count after thaw 47,970 cells")
)

tvd <- function(f, a, b) {
  x <- cl[folder == f & hash %in% a, .(n = sum(n_cells)), by = clone_opt]
  y <- cl[folder == f & hash %in% b, .(n = sum(n_cells)), by = clone_opt]
  m <- merge(x, y, by = "clone_opt", all = TRUE); m[is.na(m)] <- 0
  0.5 * sum(abs(m$n.x / sum(m$n.x) - m$n.y / sum(m$n.y)))
}
chrom_shift <- function(f, a, b) {
  g <- function(h) {
    z <- merge(ch[folder == f & hash %in% h], tp[folder == f, .(hash, cells)], by = "hash")
    z[, .(nd = sum((own09_share_lt2 + own09_share_gt2) * cells) / sum(cells)), by = CHROM]
  }
  m <- merge(g(a), g(b), by = "CHROM")
  i <- which.max(abs(m$nd.y - m$nd.x))
  list(max = abs(m$nd.y - m$nd.x)[i], chrom = m$CHROM[i])
}

rows <- rbindlist(lapply(cand, function(cd) {
  st <- lapply(cd$tps, function(h) {
    z <- tp[folder == cd$f & hash %in% h]
    m <- tm[folder == cd$f & hash %in% h]
    list(cells = sum(z$cells), day = if (all(is.na(m$day))) NA_integer_ else max(m$day, na.rm = TRUE),
         popt = sum(z$share_p_opt_ge0.9 * z$cells) / sum(z$cells),
         k10 = max(z$own09_n_karyotypes_ge10), kc10 = max(z$clone_n_karyotypes_ge10),
         dip = sum(z$own09_share_cells_diploid22 * z$cells) / sum(z$cells),
         runs = paste(unique(sub(":.*", "", unlist(strsplit(z$seq_runs, ",")))), collapse = "+"))
  })
  g <- function(k) sapply(st, `[[`, k)
  first <- cd$tps[[1]]; last <- cd$tps[[length(cd$tps)]]
  cs <- chrom_shift(cd$f, first, last)
  days <- g("day")
  data.table(
    trajectory = cd$id, culture = sub("_.*", "", cd$id),
    replicate = ifelse(grepl("_R\\d", cd$id), sub(".*_(R\\d).*", "\\1", cd$id), "none"),
    folder = cd$f, lineage_valid = cd$lineage, n_time_points = length(cd$tps),
    time_labels = paste(sapply(cd$tps, paste, collapse = "+"), collapse = " | "),
    days = paste(ifelse(is.na(days), "?", days), collapse = ","),
    interval_days_first_last = if (any(is.na(days[c(1, length(days))]))) NA_integer_ else days[length(days)] - days[1],
    cells = paste(g("cells"), collapse = ","),
    min_cells = min(g("cells")),
    share_max_clone_post_ge0.9 = paste(round(g("popt"), 2), collapse = ","),
    own09_karyotypes_ge10 = paste(g("k10"), collapse = ","),
    clone_karyotypes_ge10 = paste(g("kc10"), collapse = ","),
    own09_share_diploid22 = paste(round(g("dip"), 2), collapse = ","),
    clone_composition_change_tvd = round(tvd(cd$f, first, last), 3),
    max_chrom_aneuploidy_shift = round(cs$max, 3), chrom_of_max_shift = cs$chrom,
    sequencing_runs = paste(g("runs"), collapse = " | "),
    same_run_all_time_points = length(unique(g("runs"))) == 1,
    numbat_converged = fo[folder == cd$f, converged],
    sister_cultures = cd$sisters, treatment_passage_bottleneck = cd$treat)
}))

# population sizes between the time points of the ECB replicates (Table S2)
pop <- function(cu, rp, t1, t2) {
  z <- ep[culture == cu & replicate == rp & as.integer(sub("T", "", tp)) > t1 & as.integer(sub("T", "", tp)) <= t2]
  sprintf("passages %d; seeded %s-%s; total viable %s-%s (median %s)", nrow(z),
          format(min(z$seeded), big.mark = ",", scientific = FALSE), format(max(z$seeded), big.mark = ",", scientific = FALSE),
          format(min(z$total, na.rm = TRUE), big.mark = ","), format(max(z$total, na.rm = TRUE), big.mark = ","),
          format(median(z$total, na.rm = TRUE), big.mark = ","))
}
rows[, population_between := NA_character_]
rows[trajectory == "D2C2_R1", population_between := pop("D2C2", "R1", 2, 12)]
rows[trajectory == "D2C2_R2", population_between := pop("D2C2", "R2", 2, 12)]
rows[trajectory == "D2C2_R3", population_between := pop("D2C2", "R3", 2, 12)]
rows[trajectory == "D2C3_R3", population_between := pop("D2C3", "R3", 1, 8)]
rows[trajectory == "D2C1_R3", population_between := pop("D2C1", "R3", 0, 12)]
fmt <- function(x) sapply(x, format, big.mark = ",", scientific = FALSE)
orig <- tl[sheet == "Full trajectory Late", .(culture, txt = sprintf(
  "original line: total viable per passage median %s (min %s); seeded %s-%s",
  fmt(median_total_viable), fmt(min_total_viable), fmt(min_seeded), fmt(max_seeded)))]
rows[is.na(population_between), population_between := orig$txt[match(culture, orig$culture)]]

# ranking and reasons: a judgement written down in <tables_dir>/trajectory_ranking.tsv
# (columns trajectory, rank, recommend, reasons_for, reasons_against). It is kept
# with the results, not in this script, because the reasons quote numbers derived
# from the controlled-access data (decision D7: nothing derived goes into git).
rk <- rd("trajectory_ranking.tsv")
rows <- merge(rows, rk, by = "trajectory")
setorder(rows, rank)
setcolorder(rows, c("rank", "trajectory", "recommend"))
fwrite(rows, file.path(td, "trajectories.tsv"), sep = "\t")
message("wrote inventory.tsv and trajectories.tsv")
