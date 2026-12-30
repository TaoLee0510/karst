#!/usr/bin/env Rscript
# WP3a: inventory of the Numbat outputs of the Curtis organoid data (no fits).
#
# Runs ON THE WORKSTATION, read only on the data folder. It writes only
# aggregate tables (per folder x time point, per folder x segment, per clone
# x time point); no per-cell rows leave the workstation.
#
# Usage: Rscript 10_inventory.R <numbat_root> <out_dir>
#   numbat_root  .../EarlyGastricCancer_phs003249.v1/Numbat_CNVs
#   out_dir      a temporary folder under /tmp on the workstation
#
# The conversion to 22 whole-chromosome copy numbers (rule v0) and the input
# versions own09, own05 and clone are defined in 00_v0_rule.R. Run on the
# workstation as: cat 00_v0_rule.R 10_inventory.R | ssh ... 'Rscript - <args>'.

suppressMessages(library(data.table))
args <- commandArgs(trailingOnly = TRUE)
stopifnot(length(args) == 2)
root <- normalizePath(args[1])
out <- args[2]
dir.create(out, showWarnings = FALSE, recursive = TRUE)

if (!exists("v0_loaded")) {
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
  source(file.path(dirname(normalizePath(this)), "00_v0_rule.R"))
}

# ---------------------------------------------------------------- folder info

log_info <- function(d) {
  lf <- file.path(d, "log.txt")
  if (!file.exists(lf)) return(list())
  lg <- readLines(lf, warn = FALSE)
  par <- function(k) {
    x <- grep(paste0("^", k, " = "), lg, value = TRUE)
    if (length(x)) sub(paste0("^", k, " = "), "", x[1]) else NA_character_
  }
  dts <- regmatches(lg, regexpr("\\d{4}-\\d{2}-\\d{2} \\d{2}:\\d{2}", lg))
  mse <- grep("Expression noise level", lg, value = TRUE)
  nn <- grep("Found \\d+ normal cells", lg, value = TRUE)
  ncnv <- grep("Using \\d+ CNVs to construct phylogeny", lg, value = TRUE)
  list(
    numbat_version = sub("Numbat version: ", "", grep("^Numbat version", lg, value = TRUE)[1]),
    scistreer_version = sub("Scistreer version: ", "", grep("^Scistreer version", lg, value = TRUE)[1]),
    genome = par("genome"), max_iter = par("max_iter"), min_cells = par("min_cells"),
    init_k = par("init_k"), gamma = par("gamma"), t = par("t"), max_entropy = par("max_entropy"),
    min_LLR = par("min_LLR"), multi_allelic = par("multi_allelic"),
    log_start = if (length(dts)) min(dts) else NA, log_end = if (length(dts)) max(dts) else NA,
    numbat_runs_in_log = sum(grepl("^Numbat version", lg)),
    converged = any(grepl("Convergence reached", lg)), all_done = any(grepl("All done", lg)),
    cells_in_log = suppressWarnings(as.integer(sub(" cells$", "", grep("^\\d+ cells$", lg, value = TRUE)[1]))),
    normal_cells_found_last = if (length(nn)) as.integer(sub(".*Found (\\d+) normal.*", "\\1", tail(nn, 1))) else NA,
    expression_noise_msg = if (length(mse)) sub(".*\\] ", "", tail(mse, 1)) else NA,
    cnvs_in_phylogeny_last = if (length(ncnv)) as.integer(sub(".*Using (\\d+) CNVs.*", "\\1", tail(ncnv, 1))) else NA
  )
}

pileup_runs <- function(d) {
  f <- file.path(d, "run_pileup.sh")
  if (!file.exists(f)) return(NA_character_)
  x <- paste(readLines(f, warn = FALSE), collapse = " ")
  r <- unique(regmatches(x, gregexpr("cellranger_run/[^/]+", x))[[1]])
  paste(sub("cellranger_run/", "", r), collapse = ",")
}

# ------------------------------------------------------------- one folder
kstats <- function(k, prefix) {
  # k: character vector of karyotype strings for the cells of one time point
  tb <- sort(table(k), decreasing = TRUE)
  n <- length(k)
  r <- list(
    n_karyotypes = length(tb),
    n_karyotypes_ge10 = sum(tb >= 10),
    share_top_karyotype = if (n) as.numeric(tb[1]) / n else NA,
    share_cells_in_ge10 = if (n) sum(tb[tb >= 10]) / n else NA,
    n_singletons = sum(tb == 1),
    share_cells_diploid22 = if (n) mean(k == paste(rep(2, 22), collapse = ".")) else NA
  )
  setNames(r, paste0(prefix, "_", names(r)))
}

process_folder <- function(d) {
  v0 <- v0_calls(d)
  if (is.null(v0)) return(NULL)
  for (nm in names(v0)) assign(nm, v0[[nm]])

  kstr <- function(K) apply(K, 1, paste, collapse = ".")
  k09 <- kstr(K09); k05 <- kstr(K05); kc <- kstr(KC)

  fold <- sub(paste0(root, "/"), "", d)
  hashes <- a[, .N, by = hash][order(-N)]$hash
  cpa <- merge(cp, a[, .(cell, hash, Seq)], by = "cell")
  jpa <- merge(jpc, a[, .(cell, hash)], by = "cell")

  # library size per cell from the gene x cell count matrix (aggregated below)
  cnt_f <- list.files(d, pattern = "\\.count\\.rds$", full.names = TRUE)[1]
  umi <- NULL
  if (!is.na(cnt_f)) {
    m <- readRDS(cnt_f)
    umi <- data.table(cell = colnames(m), umi = Matrix::colSums(m), genes = Matrix::colSums(m > 0))
    rm(m); invisible(gc())
  }
  tp <- rbindlist(lapply(hashes, function(h) {
    cc <- cpa[hash == h]
    jj <- jpa[hash == h]
    ix <- match(cc$cell, cells)
    conf <- pmax(jj$p_cnv, 1 - jj$p_cnv)
    amb <- jj[, .(n_amb = sum(p_cnv > 0.1 & p_cnv < 0.9)), by = cell]
    ctab <- cc[, .N, by = clone_opt]
    c(list(folder = fold, hash = h,
           seq_runs = paste(cc[, .N, by = Seq][, paste0(Seq, ":", N)], collapse = ","),
           cells = nrow(cc),
           n_clones_present = nrow(ctab), n_clones_ge10 = sum(ctab$N >= 10),
           share_dominant_clone = max(ctab$N) / nrow(cc),
           share_normal_compartment = mean(cc$compartment_opt == "normal"),
           p_opt_median = median(cc$p_opt), p_opt_q10 = unname(quantile(cc$p_opt, 0.1)),
           share_p_opt_ge0.9 = mean(cc$p_opt >= 0.9), share_p_opt_ge0.99 = mean(cc$p_opt >= 0.99),
           share_p_opt_lt0.5 = mean(cc$p_opt < 0.5),
           median_umi_per_cell = if (is.null(umi)) NA else median(umi[cell %in% cc$cell, umi]),
           median_genes_per_cell = if (is.null(umi)) NA else median(umi[cell %in% cc$cell, genes]),
           n_cnv_segments = uniqueN(jj$segkey),
           share_cellseg_conf_ge0.9 = mean(conf >= 0.9),
           mean_ambiguous_segs_per_cell = mean(amb$n_amb),
           share_cells_no_ambiguous_seg = mean(amb$n_amb == 0),
           share_own09_eq_clone = mean(k09[ix] == kc[ix]),
           share_own09_eq_own05 = mean(k09[ix] == k05[ix]),
           mean_nondiploid_chrom_own09 = mean(rowSums(K09[ix, , drop = FALSE] != 2)),
           mean_nondiploid_chrom_clone = mean(rowSums(KC[ix, , drop = FALSE] != 2))),
      kstats(k09[ix], "own09"), kstats(k05[ix], "own05"), kstats(kc[ix], "clone"))
  }), fill = TRUE)

  # per segment x time point: share of cells altered
  sg <- jpa[, .(share_own09 = mean(p_cnv >= 0.9), share_own05 = mean(p_cnv >= 0.5),
                mean_p_cnv = mean(p_cnv)), by = .(hash, segkey)]
  cl_alt <- merge(cpa[, .(cell, hash, clone_opt)], gt_long[, .(clone_opt, segkey)], by = "clone_opt",
                  allow.cartesian = TRUE)[, .(n_alt = .N), by = .(hash, segkey)]
  ncell_h <- cpa[, .(n = .N), by = hash]
  cl_alt <- merge(cl_alt, ncell_h, by = "hash")[, .(hash, segkey, share_clone = n_alt / n)]
  sg <- merge(sg, cl_alt, by = c("hash", "segkey"), all.x = TRUE)
  sg[is.na(share_clone), share_clone := 0]
  sg <- merge(segs[, .(segkey, CHROM, seg, start_mb = round(seg_start / 1e6, 2), end_mb = round(seg_end / 1e6, 2),
                       cons_state, multi_allelic, arm, frac_of_chrom = round(frac_of_chrom, 3))],
              sg, by = "segkey")
  sg[, folder := fold]

  # per chromosome x time point
  ch <- rbindlist(lapply(hashes, function(h) {
    ix <- match(cpa[hash == h]$cell, cells)
    data.table(folder = fold, hash = h, CHROM = 1:22,
               own09_share_lt2 = colMeans(K09[ix, , drop = FALSE] < 2),
               own09_share_gt2 = colMeans(K09[ix, , drop = FALSE] > 2),
               clone_share_lt2 = colMeans(KC[ix, , drop = FALSE] < 2),
               clone_share_gt2 = colMeans(KC[ix, , drop = FALSE] > 2))
  }))

  # clone composition x time point, with the clone's events
  ev <- merge(gt_long, segs[, .(segkey, arm)], by = "segkey")
  ev <- ev[, .(events = paste0(CHROM, ifelse(arm == "whole", "", ifelse(arm == "p+q", "pq", arm)),
                               c(neu = "=", loh = "LOH", del = "-", amp = "+", bamp = "++", bdel = "--")[state],
                               collapse = ","),
               n_events = .N), by = clone_opt]
  cc <- cpa[, .(n_cells = .N, share_p_opt_ge0.9 = mean(p_opt >= 0.9)), by = .(hash, clone_opt)]
  cc <- merge(cc, ev, by = "clone_opt", all.x = TRUE)
  cc[is.na(events), `:=`(events = "", n_events = 0L)]
  first_cell <- cp[, .(cell = cell[1]), by = clone_opt]
  nd <- setNames(rowSums(KC[match(first_cell$cell, cells), , drop = FALSE] != 2), first_cell$clone_opt)
  cc[, clone_karyotype_nondiploid_chrom := nd[as.character(clone_opt)]]
  cc[, folder := fold]

  list(tp = tp, sg = sg, ch = ch, cc = cc, n_unmatched_gt = n_unmatched, it = it,
       cell_k = data.table(cell = cells, k09 = k09, kc = kc), K09 = K09, KC = KC,
       seqs = unique(a$Seq))
}

# ------------------------------------------------------------------- run
dirs <- c(list.dirs(root, recursive = FALSE), list.dirs(file.path(root, "toDelete"), recursive = FALSE))
dirs <- dirs[basename(dirs) != "toDelete"]
res <- list(); finfo <- list()
for (d in dirs) {
  fold <- sub(paste0(root, "/"), "", d)
  message("processing ", fold)
  li <- log_info(d)
  r <- tryCatch(process_folder(d), error = function(e) { message("  error: ", conditionMessage(e)); NULL })
  res[[fold]] <- r
  finfo[[fold]] <- c(list(folder = fold, status = ifelse(grepl("^toDelete/", fold), "toDelete", "current"),
                          final_iteration = if (!is.null(r)) r$it else NA,
                          cellranger_runs = pileup_runs(d),
                          gt_labels_unmatched = if (!is.null(r)) r$n_unmatched_gt else NA,
                          size_gb = NA), li)
}
fi <- rbindlist(finfo, fill = TRUE)
fwrite(fi, file.path(out, "numbat_folders.tsv"), sep = "\t")
all_ok <- names(res)[!sapply(res, is.null)]
fwrite(rbindlist(lapply(all_ok, function(f) res[[f]]$tp), fill = TRUE), file.path(out, "numbat_timepoints.tsv"), sep = "\t")
fwrite(rbindlist(lapply(all_ok, function(f) res[[f]]$sg), fill = TRUE), file.path(out, "numbat_segments.tsv"), sep = "\t")
fwrite(rbindlist(lapply(all_ok, function(f) res[[f]]$ch), fill = TRUE), file.path(out, "numbat_chromosomes.tsv"), sep = "\t")
fwrite(rbindlist(lapply(all_ok, function(f) res[[f]]$cc), fill = TRUE), file.path(out, "numbat_clones.tsv"), sep = "\t")

# cross-run agreement for cells present in two Numbat runs (aggregate only)
ag <- list()
for (i in seq_along(all_ok)) for (j in seq_along(all_ok)) if (i < j) {
  ra <- res[[all_ok[i]]]; rb <- res[[all_ok[j]]]
  sh <- intersect(rownames(ra$K09), rownames(rb$K09))
  if (length(sh) >= 20) {
    # same source: one run is a standalone run of a sequencing run merged into the other
    same_src <- basename(all_ok[j]) %in% ra$seqs || basename(all_ok[i]) %in% rb$seqs
    a9 <- ra$K09[sh, , drop = FALSE]; b9 <- rb$K09[sh, , drop = FALSE]
    ac <- ra$KC[sh, , drop = FALSE]; bc <- rb$KC[sh, , drop = FALSE]
    nd9 <- (a9 != 2) | (b9 != 2); ndc <- (ac != 2) | (bc != 2)
    ag[[length(ag) + 1]] <- data.table(
      run_a = all_ok[i], run_b = all_ok[j], same_source = same_src, shared_cells = length(sh),
      share_same_own09_karyotype = mean(rowSums(a9 != b9) == 0),
      share_same_clone_karyotype = mean(rowSums(ac != bc) == 0),
      share_chrom_equal_own09 = mean(a9 == b9),
      share_chrom_equal_own09_among_nondiploid = if (any(nd9)) mean((a9 == b9)[nd9]) else NA,
      share_chrom_equal_clone_among_nondiploid = if (any(ndc)) mean((ac == bc)[ndc]) else NA)
  }
}
fwrite(rbindlist(ag), file.path(out, "numbat_crossrun.tsv"), sep = "\t")
message("done")
