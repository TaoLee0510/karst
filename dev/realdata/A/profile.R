#!/usr/bin/env Rscript
# Phase A of dev/realdata/PLAN.md: data profile, read only.
#   Rscript dev/realdata/A/profile.R TASK_FILE TASK_ID   (task: part = numbat | numbat_post | salehi)
# Writes DEV_RESULTS/realdata/A/<part>.rds (tables of aggregates).
source(file.path(Sys.getenv("DEV_REPO", getwd()), "dev", "R", "common.R"))
source(file.path(dev_repo, "dev", "realdata", "R", "realdata.R"))
args <- commandArgs(TRUE)
part <- dev_task_row(args[[1]], args[[2]])$part
out_dir <- file.path(rd_results, "A")
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
parse_cn <- function(labels) do.call(rbind, lapply(strsplit(labels, ".", fixed = TRUE), as.integer))

# A1: scale and structure of every NUMBAT input, restored.
if (part == "numbat") {
  inputs <- rd_numbat_inputs()
  rows <- lapply(seq_len(nrow(inputs)), function(i) {
    r <- rd_restore(inputs$cancer[i], inputs$sample[i])
    base <- data.frame(cancer = r$cancer, sample = r$sample, status = r$status, timepoints = ncol(r$delivered),
                       labels = paste(r$matched, collapse = " | "), times = paste(r$times, collapse = ","),
                       stringsAsFactors = FALSE)
    if (r$status != "ok") return(list(dataset = base, timepoints = NULL))
    x <- r$restored
    cn <- parse_cn(rownames(x))
    ploidy <- rowMeans(cn)
    tp <- data.frame(cancer = r$cancer, sample = r$sample, column = seq_len(ncol(x)), label = r$matched,
                     time = r$times, cells = colSums(x), delivered_cells = colSums(r$delivered),
                     diploid = r$diploid, diploid_share = r$diploid / pmax(colSums(x), 1),
                     karyotypes = colSums(x > 0), singleton_share = colSums(x == 1) / pmax(colSums(x), 1),
                     mean_ploidy = colSums(x * ploidy) / pmax(colSums(x), 1), stringsAsFactors = FALSE)
    ends <- rd_ends(x)
    ecn <- parse_cn(rownames(ends))
    base$cells_first <- sum(ends[, 1]); base$cells_last <- sum(ends[, 2])
    base$interval_days <- diff(range(r$times))
    base$karyotypes_ends <- nrow(ends)
    base$variable_chromosomes <- sum(apply(ecn, 2, function(v) any(v != 2L)))
    base$diploid_first <- r$diploid[1]; base$diploid_last <- r$diploid[length(r$diploid)]
    base$min_cn <- min(ecn); base$max_cn <- max(ecn)
    list(dataset = base, timepoints = tp)
  })
  dataset <- do.call(rbind, lapply(rows, `[[`, "dataset"))
  # columns of failed rows
  timepoints <- do.call(rbind, lapply(rows, `[[`, "timepoints"))
  dev_save_rds(list(datasets = dataset, timepoints = timepoints), file.path(out_dir, "numbat.rds"))
  print(dataset, row.names = FALSE)
}

# A2: NUMBAT's measurement, from the joint posterior of the last iteration
# (as PANcanKFLs' getCNVmatrix reads it), and a reproduction of karyo_in.
if (part == "numbat_post") {
  suppressPackageStartupMessages({ library(dplyr) })
  state_delta <- c(amp = 1L, bamp = 2L, del = -1L)
  one <- function(cancer, dir) {
    patient <- basename(dir)
    files <- list.files(dir, pattern = "^joint_post_[0-9]+[.]tsv$")
    if (!length(files)) return(data.frame(cancer = cancer, patient = patient, status = "no joint_post"))
    iteration <- max(as.integer(sub("^joint_post_([0-9]+)[.]tsv$", "\\1", files)))
    jp <- utils::read.delim(file.path(dir, sprintf("joint_post_%d.tsv", iteration)), stringsAsFactors = FALSE)
    jp$CHROM <- as.integer(as.character(jp$CHROM))
    if (!"n_states" %in% names(jp)) {
      jp$cnv_states <- jp$cnv_state
    } else {
      jp <- jp %>% group_by(cell, CHROM, seg_end, seg_start) %>% mutate(p_cnv = sum(p_cnv)) %>% ungroup() %>%
        distinct(cell, CHROM, seg_end, seg_start, .keep_all = TRUE) %>%
        mutate(cnv_states = ifelse(n_states > 1, cnv_state_map, cnv_state))
      jp <- as.data.frame(jp)
    }
    jp$region <- paste0(jp$CHROM, ":", jp$seg_start, "-", jp$seg_end)
    p <- jp$p_cnv
    regions <- unique(jp[c("region", "CHROM", "seg_start", "seg_end")])
    regions$length <- 1 + regions$seg_end - regions$seg_start
    # the region kept for each chromosome: the longest (first in order on ties)
    regions <- regions[order(match(regions$region, unique(jp$region))), ]
    kept <- do.call(rbind, lapply(split(regions, regions$CHROM), function(r) r[which.max(r$length), ]))
    row <- data.frame(cancer = cancer, patient = patient, status = "ok", iteration = iteration,
                      cells = length(unique(jp$cell)), segments = nrow(regions),
                      chromosomes_observable = length(unique(regions$CHROM)),
                      chromosomes_multi_segment = sum(table(regions$CHROM) > 1),
                      p_called = mean(p >= 0.9), p_uncertain = mean(p >= 0.5 & p < 0.9), p_low = mean(p < 0.5),
                      miss_rate = sum(p[p < 0.9]) / sum(p), false_rate = sum(1 - p[p >= 0.9]) / max(sum(p >= 0.9), 1),
                      # the same on the chromosomes' kept segments only (the ones that set the karyotype)
                      miss_rate_kept = with(jp[jp$region %in% kept$region, ], sum(p_cnv[p_cnv < 0.9]) / sum(p_cnv)),
                      stringsAsFactors = FALSE)
    # karyotype of every cell at a threshold
    karyotypes <- function(threshold) {
      k <- jp[jp$region %in% kept$region, c("cell", "CHROM", "cnv_states", "p_cnv")]
      state <- ifelse(k$p_cnv < threshold, "neu", k$cnv_states)
      delta <- state_delta[state]; delta[is.na(delta)] <- 0L
      cells <- unique(jp$cell)
      cn <- matrix(2L, length(cells), 22L, dimnames = list(cells, NULL))
      cn[cbind(match(k$cell, cells), k$CHROM)] <- 2L + delta
      stats::setNames(apply(cn, 1, paste, collapse = "."), cells)
    }
    at90 <- karyotypes(0.9)
    # strongest CNV posterior of each cell over the kept segments
    kp <- jp[jp$region %in% kept$region, ]
    maxp <- tapply(kp$p_cnv, kp$cell, max)[names(at90)]
    # PANcanKFLs reads the time points from Numbat_annotation/<cancer>/; GBM's
    # karyo_in may have been made with the malignant filter (cells called
    # malignant and aneuploid; results/Annotation/GBM/malignant_meta.Rds)
    anno_file <- file.path(rd_pancan, "Numbat_annotation", cancer, paste0(patient, ".cell4numbat.anno.txt"))
    robj <- file.path(rd_pancan, "processed", "ALFA_K", cancer, "karyotype_count", paste0(patient, ".RObj"))
    row$reproduced <- NA
    if (file.exists(anno_file) && file.exists(robj)) {
      anno <- utils::read.table(anno_file, header = TRUE, stringsAsFactors = FALSE)
      tp_all <- stats::setNames(anno$TimePoint, anno$Cell)[names(at90)]
      e <- new.env(); load(robj, envir = e)
      ki <- as.matrix(e$karyo_in)
      row$cells_karyo_in <- sum(ki)
      same_as_ki <- function(tp) {
        use <- !is.na(tp)
        mine <- table(factor(at90[use]), factor(tp[use]))
        if (!all(colnames(ki) %in% colnames(mine))) return(FALSE)
        m <- as.matrix(mine)[, colnames(ki), drop = FALSE]
        m <- m[rowSums(m) > 0, , drop = FALSE]
        k2 <- ki[rowSums(ki) > 0, , drop = FALSE]
        setequal(rownames(m), rownames(k2)) && all(m[rownames(k2), , drop = FALSE] == k2)
      }
      candidates <- list(all = tp_all)
      if (!is.null(malignant)) {
        keep <- malignant$cell_orig[malignant$PatientID == patient]
        tp_m <- tp_all; tp_m[!names(tp_m) %in% keep] <- NA
        candidates$malignant <- tp_m
      }
      hit <- names(candidates)[vapply(candidates, same_as_ki, logical(1))]
      row$reproduced <- length(hit) > 0
      row$reproduced_by <- if (length(hit)) hit[1] else NA
      row$cells_annotated <- sum(!is.na(tp_all))
      if (length(hit)) {
        tp <- candidates[[hit[1]]]
        use <- !is.na(tp)
        at50 <- karyotypes(0.5)
        row$cells_used <- sum(use)
        row$changed_at_0.5 <- mean(at50[use] != at90[use])
        row$diploid_at_0.9 <- mean(at90[use] == rd_diploid)
        row$diploid_at_0.5 <- mean(at50[use] == rd_diploid)
        dip <- use & at90 == rd_diploid
        row$diploid_cells <- sum(dip)
        row$diploid_maxp_median <- if (any(dip)) stats::median(maxp[dip]) else NA
        row$diploid_maxp_over_0.5 <- if (any(dip)) mean(maxp[dip] >= 0.5) else NA
        row$aneuploid_maxp_median <- if (any(use & !dip)) stats::median(maxp[use & !dip]) else NA
      }
    }
    row
  }
  malignant_file <- file.path(dirname(rd_pancan), "results", "Annotation", "GBM", "malignant_meta.Rds")
  rows <- list()
  for (cancer in rd_cancers) {
    malignant <- if (cancer == "GBM" && file.exists(malignant_file)) readRDS(malignant_file) else NULL
    dirs <- list.dirs(file.path(rd_pancan, "NUMBAT_outputs", cancer, "Numbat_CNVs"), recursive = FALSE)
    for (d in dirs) rows[[length(rows) + 1L]] <- tryCatch(one(cancer, d), error = function(e)
      data.frame(cancer = cancer, patient = basename(d), status = paste("error:", conditionMessage(e))))
  }
  all_cols <- unique(unlist(lapply(rows, names)))
  rows <- lapply(rows, function(r) { r[setdiff(all_cols, names(r))] <- NA; r[all_cols] })
  post <- do.call(rbind, rows)
  dev_save_rds(post, file.path(out_dir, "numbat_post.rds"))
  print(post, row.names = FALSE)
}

# A3: Salehi trajectories (the paper benchmark's inputs), ends design.
if (part == "salehi") {
  setwd(file.path(dev_repo, "benchmark", "paper"))
  Sys.setenv(BENCH_RESULTS = file.path(rd_results, "salehi"))
  for (f in list.files("R", full.names = TRUE)) source(f)
  paths <- bench_paths()
  meta <- utils::read.csv(paths$salehi_meta, stringsAsFactors = FALSE)
  lineages <- readRDS(paths$salehi_lineages)
  ids <- sort(salehi_trajectories(paths)$traj_id)
  rows <- lapply(ids, function(id) {
    full <- readRDS(file.path(paths$salehi_inputs, paste0(id, ".Rds")))
    yi <- salehi_input(id, ends = TRUE, paths)
    x <- as.matrix(yi$x)
    x <- x[rowSums(x) > 0, , drop = FALSE]
    cn <- parse_cn(rownames(x))
    ploidy <- rowMeans(cn)
    li <- lineages[[id]]
    first <- li$ids[1]; last <- utils::tail(li$ids, 1)
    line <- meta$PDX_id[match(last, meta$uid)]
    days_per_p <- if (line %in% c("SA906", "SA039")) 5 else 15
    data.frame(id = id, line = line, datasetname = meta$datasetname[match(last, meta$uid)],
               passages = ncol(full$x), treat_first = meta$on_treatment[match(first, meta$uid)],
               treat_last = meta$on_treatment[match(last, meta$uid)],
               interval_passages = diff(as.numeric(colnames(x))) * yi$dt, dt = yi$dt,
               interval_days = diff(as.numeric(sub("X", "", meta$timepoint[match(c(first, last), meta$uid)]))) * days_per_p,
               cells_first = sum(x[, 1]), cells_last = sum(x[, 2]), karyotypes = nrow(x),
               singleton_share_first = sum(x[, 1] == 1) / sum(x[, 1]), singleton_share_last = sum(x[, 2] == 1) / sum(x[, 2]),
               variable_chromosomes = sum(apply(cn, 2, function(v) length(unique(v)) > 1)),
               mean_ploidy = sum(rowSums(x) * ploidy) / sum(x),
               wgd_share_first = sum(x[ploidy >= 2.8, 1]) / sum(x[, 1]), wgd_share_last = sum(x[ploidy >= 2.8, 2]) / sum(x[, 2]),
               zero_copy_share = sum(rowSums(x)[apply(cn, 1, min) == 0]) / sum(x),
               descendants = length(li$dec1), first_uid = first, last_uid = last, stringsAsFactors = FALSE)
  })
  salehi <- do.call(rbind, rows)
  dev_save_rds(salehi, file.path(out_dir, "salehi.rds"))
  print(table(salehi$line, salehi$treat_last, useNA = "ifany"))
  print(stats::aggregate(cbind(cells_first, cells_last, karyotypes, wgd_share_last) ~ line, salehi, stats::median))
}
