#!/usr/bin/env Rscript
# WP3b step 1: karyotype x time point count matrices for the Curtis pilot
# cultures (no fits).
#
# Runs ON THE WORKSTATION, read only on the data folder, with the rule of
# 00_v0_rule.R (the same code as 10_inventory.R):
#   cat 00_v0_rule.R 20_counts.R | ssh ... 'Rscript - <dataset_root> <out_dir>'
#   dataset_root  .../EarlyGastricCancer_phs003249.v1 (holds Numbat_CNVs/ and METADATA/)
#   out_dir       a temporary folder under /tmp on the workstation
#
# Writes, per culture <id>:
#   <id>__own09.tsv, <id>__own05.tsv, <id>__clone.tsv
#       rows: 22-chromosome karyotype "c1.c2....c22"; columns: the time points,
#       named by days since the culture's first time point; values: cells.
#       Every called cell is counted, including cells with a 0-copy chromosome.
#   <id>__<version>__T2_wells.tsv   (D2C2_R2 only) the six T2 hash wells
#   <id>__timepoints.tsv   one row per time point (days, cells, confidence, karyotypes)
#   <id>__passages.tsv     passaging between the two time points (Table S2)
#   <id>__meta.tsv         field / value: run used, convergence, population sizes
# and counts_summary.tsv (culture x version x time point).
# Output files hold karyotype counts only; no cell barcodes or per-cell rows.

suppressMessages({ library(data.table); library(readxl) })
options(scipen = 100)   # write cell numbers as integers, not 5e+05
args <- commandArgs(trailingOnly = TRUE)
stopifnot(length(args) == 2)
droot <- normalizePath(args[1])
out <- args[2]
dir.create(out, showWarnings = FALSE, recursive = TRUE)
if (!exists("v0_loaded")) {
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
  source(file.path(dirname(normalizePath(this)), "00_v0_rule.R"))
}
nroot <- file.path(droot, "Numbat_CNVs")
s2 <- list.files(file.path(droot, "METADATA"), pattern = "^TableS2.*\\.xlsx$", full.names = TRUE)[1]

# ---------------------------------------------------------------- the pilot
# One Numbat run per culture that holds every time point of the culture.
spec <- list(
  list(id = "D2C2_R1", folder = "Seq25.D2C2_R1", culture = "D2C2", rep = "R1", design = "ecb",
       tps = list(list(label = "T2", hashes = "D2C2_R1_T2"), list(label = "T12", hashes = "D2C2_R1_T12")),
       why = "standalone run of 10x run Seq25 that hashed both time points of R1"),
  list(id = "D2C2_R3", folder = "Seq25.D2C2_R3", culture = "D2C2", rep = "R3", design = "ecb",
       tps = list(list(label = "T2", hashes = "D2C2_R3_T2"), list(label = "T12", hashes = "D2C2_R3_T12")),
       why = "standalone run of 10x run Seq25 that hashed both time points of R3"),
  list(id = "D2C2_R2", folder = "D2C2_R2", culture = "D2C2", rep = "R2", design = "ecb",
       tps = list(list(label = "T2", hashes = paste0("D2C2_R2_T2_", 1:6)), list(label = "T12", hashes = "D2C2_R2_T12")),
       wells = TRUE,
       why = paste("T2 (10x run Seq8, six hash wells) and T12 (10x run Seq25) were sequenced in different 10x runs;",
                   "the merged per-culture Numbat run D2C2_R2 calls both jointly, so it is used.",
                   "The standalone runs (toDelete/Seq8, toDelete/Seq25.D2C2_R2) each hold one time point only")),
  list(id = "D1C3", folder = "D1C3", culture = "D1C3", rep = "none", design = "10x",
       tps = list(list(label = "EARLY", hashes = "RG_D1C3_EARLY_042117"), list(label = "MID", hashes = "RG_D1C3_MID")),
       why = paste("Early (10x run Seq30) and Mid (10x run Seq27) were sequenced in different 10x runs;",
                   "the merged per-culture Numbat run D1C3 calls both jointly, so it is used"))
)

# ---------------------------------------------------------------- Table S2
ecb <- as.data.table(read_excel(s2, sheet = "ECB replicate cultures", .name_repair = "unique"))
setnames(ecb, 1:10, c("donor", "clone", "rep", "viab", "total", "perwell", "seeded", "date", "tp", "day"))
ecb <- ecb[!is.na(donor), .(culture = paste0(donor, clone), rep, tp, tn = suppressWarnings(as.integer(sub("T", "", tp))),
                            day = as.integer(day), seeded = as.numeric(seeded),
                            total = suppressWarnings(as.numeric(total)), viab = suppressWarnings(as.numeric(viab)))]
raw <- as.data.frame(read_excel(s2, sheet = "Sequencing dates for 10X, WGS", col_names = FALSE, .name_repair = "minimal"))
r10 <- which(raw[, 1] == "10X") + 1:9
tenx <- rbindlist(lapply(r10, function(i) data.table(
  culture = raw[i, 1], label = c("EARLY", "MID", "LATE"),
  passage = suppressWarnings(as.integer(unlist(raw[i, c(3, 6, 9)]))),
  day = suppressWarnings(as.integer(unlist(raw[i, c(4, 7, 10)]))))))
midl <- as.data.table(read_excel(s2, sheet = "Full trajectory Mid"))
setnames(midl, make.names(names(midl)))
midl[, `:=`(culture = paste0(Donor, Culture), day = as.integer(Days_final),
            seeded = suppressWarnings(as.numeric(Cells.seeded)),
            total = suppressWarnings(as.numeric(Total.viable.cells)),
            viab = suppressWarnings(as.numeric(Viability)), thawed = !(Thaw.date %in% c("Na", NA)))]

tp_day <- function(sp, lab) {
  if (sp$design == "ecb") ecb[culture == sp$culture & rep == sp$rep & tp == lab, day]
  else tenx[culture == sp$culture & label == lab, day]
}
passages <- function(sp, d1, d2, l1, l2) {
  if (sp$design == "ecb") {
    t1 <- as.integer(sub("T", "", l1)); t2 <- as.integer(sub("T", "", l2))
    ecb[culture == sp$culture & rep == sp$rep & tn > t1 & tn <= t2,
        .(day, passage = tp, seeded, total_viable = total, viability = viab, thawed = FALSE)]
  } else {
    # the 10x Mid sample lies on the Mid line (original line to the freeze
    # point, then thawed and regrown): "Full trajectory Mid" of Table S2
    midl[culture == sp$culture & day > d1 & day <= d2,
         .(day, passage = as.character(Passage), seeded, total_viable = total, viability = viab, thawed)]
  }
}

# ---------------------------------------------------------------- per culture
kstr <- function(K) apply(K, 1, paste, collapse = ".")
count_table <- function(k, groups, colnames_) {
  # k: karyotype per cell; groups: list of cell index vectors, one per column
  tabs <- lapply(groups, function(ix) as.data.table(table(karyotype = k[ix])))
  for (i in seq_along(tabs)) setnames(tabs[[i]], c("karyotype", colnames_[i]))
  m <- Reduce(function(x, y) merge(x, y, by = "karyotype", all = TRUE), tabs)
  setcolorder(m, c("karyotype", colnames_))
  for (j in colnames_) set(m, which(is.na(m[[j]])), j, 0L)
  m[, tot__ := rowSums(.SD), .SDcols = colnames_]
  setorder(m, -tot__, karyotype)
  m[, tot__ := NULL]
  m
}

summ <- list()
for (sp in spec) {
  d <- file.path(nroot, sp$folder)
  v0 <- v0_calls(d)
  lg <- readLines(file.path(d, "log.txt"), warn = FALSE)
  converged <- any(grepl("Convergence reached", lg))
  nver <- sub("Numbat version: ", "", grep("^Numbat version", lg, value = TRUE)[1])
  a <- v0$a; cp <- v0$cp; cells <- v0$cells
  all_hash <- a[, .N, by = hash]
  want <- unlist(lapply(sp$tps, `[[`, "hashes"))
  stopifnot(all(want %in% all_hash$hash))
  excluded <- all_hash[!hash %in% want]
  K <- list(own09 = v0$K09, own05 = v0$K05, clone = v0$KC)
  ks <- lapply(K, kstr)

  days <- sapply(sp$tps, function(t) tp_day(sp, t$label))
  rel <- as.character(days - days[1])
  idx <- lapply(sp$tps, function(t) match(a[hash %in% t$hashes, cell], cells))

  for (v in names(K)) {
    fwrite(count_table(ks[[v]], idx, rel), file.path(out, sprintf("%s__%s.tsv", sp$id, v)), sep = "\t")
    if (isTRUE(sp$wells)) {
      wh <- sp$tps[[1]]$hashes
      widx <- lapply(wh, function(h) match(a[hash == h, cell], cells))
      fwrite(count_table(ks[[v]], widx, paste0(rel[1], "_well", sub(".*_", "", wh))),
             file.path(out, sprintf("%s__%s__T2_wells.tsv", sp$id, v)), sep = "\t")
    }
  }

  # time point table
  cpa <- merge(cp, a[, .(cell, hash, Seq)], by = "cell")
  tpt <- rbindlist(lapply(seq_along(sp$tps), function(i) {
    t <- sp$tps[[i]]; ix <- idx[[i]]; cc <- cpa[hash %in% t$hashes]
    r <- list(column = rel[i], label = t$label, hashes = paste(t$hashes, collapse = ","),
              abs_day = days[i], days_since_first = as.integer(rel[i]),
              passage_10x = if (sp$design == "10x") tenx[culture == sp$culture & label == t$label, passage] else NA_integer_,
              tenx_runs = paste(cc[, .N, by = Seq][, paste0(Seq, ":", N)], collapse = ","),
              cells_tagged = a[hash %in% t$hashes, .N], cells = length(ix),
              share_max_clone_post_ge0.9 = round(mean(cc$p_opt >= 0.9), 4),
              share_max_clone_post_lt0.5 = round(mean(cc$p_opt < 0.5), 4),
              share_normal_compartment = round(mean(cc$compartment_opt == "normal"), 4))
    for (v in names(K)) {
      tb <- table(ks[[v]][ix])
      r[[paste0(v, "_karyotypes")]] <- length(tb)
      r[[paste0(v, "_karyotypes_ge10")]] <- sum(tb >= 10)
      r[[paste0(v, "_cells_in_ge10")]] <- sum(tb[tb >= 10])
      r[[paste0(v, "_cells_with_0copy_chrom")]] <- sum(rowSums(K[[v]][ix, , drop = FALSE] == 0) > 0)
      r[[paste0(v, "_share_diploid22")]] <- round(mean(ks[[v]][ix] == paste(rep(2, 22), collapse = ".")), 4)
    }
    r
  }))
  fwrite(tpt, file.path(out, sprintf("%s__timepoints.tsv", sp$id)), sep = "\t")
  summ[[sp$id]] <- tpt[, c(list(culture = sp$id), .SD)]

  # passaging and population sizes between the two time points
  ps <- passages(sp, days[1], days[length(days)], sp$tps[[1]]$label, sp$tps[[length(sp$tps)]]$label)
  fwrite(ps, file.path(out, sprintf("%s__passages.tsv", sp$id)), sep = "\t")
  pint <- diff(c(days[1], ps$day))
  pint <- pint[pint > 0]   # a freeze and the thaw share one day
  meta <- data.table(field = c(
    "culture", "replicate", "numbat_run_folder", "numbat_run_why", "numbat_version", "numbat_final_iteration",
    "numbat_converged", "time_points", "abs_days", "column_names", "interval_days",
    "tags_in_run_not_used", "passages_between", "passage_interval_days_median", "passage_interval_days_range",
    "seeded_cells_per_passage_min", "seeded_cells_per_passage_median", "seeded_cells_per_passage_max",
    "total_viable_per_passage_min", "total_viable_per_passage_median", "total_viable_per_passage_max",
    "thaw_events_between", "day_source", "rule", "versions"),
    value = c(
      sp$culture, sp$rep, sp$folder, sp$why, nver, v0$it, converged,
      paste(sapply(sp$tps, `[[`, "label"), collapse = ","), paste(days, collapse = ","), paste(rel, collapse = ","),
      days[length(days)] - days[1],
      if (nrow(excluded)) paste(excluded[, paste0(hash, ":", N)], collapse = ",") else "none",
      sum(!is.na(ps$seeded)), median(pint), paste(range(pint), collapse = "-"),
      min(ps$seeded, na.rm = TRUE), median(ps$seeded, na.rm = TRUE), max(ps$seeded, na.rm = TRUE),
      min(ps$total_viable, na.rm = TRUE), median(ps$total_viable, na.rm = TRUE), max(ps$total_viable, na.rm = TRUE),
      sum(diff(c(FALSE, ps$thawed)) == 1),
      if (sp$design == "ecb") "Table S2, ECB replicate cultures (days in culture after the TP53 knock-out)"
      else "Table S2, Sequencing dates for 10X (days in culture after the TP53 knock-out, frozen period excluded)",
      "v0 (00_v0_rule.R)", "own09, own05, clone"))
  fwrite(meta, file.path(out, sprintf("%s__meta.tsv", sp$id)), sep = "\t")
  message(sp$id, ": ", paste(tpt$cells, collapse = "/"), " cells")
}
fwrite(rbindlist(summ, fill = TRUE), file.path(out, "counts_summary.tsv"), sep = "\t")
message("done")
