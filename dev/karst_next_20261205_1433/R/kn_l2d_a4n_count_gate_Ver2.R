# L2D-A4n fix1: R/kn_l2d_a4n_count_gate_Ver2.R is a new version of R/kn_l2d_a4n_count_gate.R (sha256 c5638eee3964c58fd421a38cdcd3599df4910c4d07bb66273a978d07d23f32a6), which is unchanged. Changed and new lines carry `L2D-A4n fix1`.
# L2D-A4n fix1: the newest completeness attempt only, and only a PASS (M1); exit 20 for a missed level (remark 4). The gate itself is unchanged.
# R/kn_l2d_a4n_count_gate.R -- the count gate of stage 3 of Amendment 4, line L2d (step L2D_A4_3.1a; stop S-A4-3). From counts and truth only.
# PLAN_L2d_AMENDMENT_4_r4.md (e94b7026...), stage 3, "Order", part 2: per level at least 6 of the 10 new bases with at least 3 usable data sets (of 18, both event conditions). Usable: valid truth on at
# least one of the three days; a karyotype with 10 or more training cells; a start cell in R_d; at least one cell inside the model's domain (kn_cpl_domain(), as the pre-fit step computes it).
# It says nothing on fitness step sizes, coupling after the fits or any method.
#
#   Rscript R/kn_l2d_a4n_count_gate_Ver2.R LABEL_DIR      (compute node: hpc/l2d_a4n_job_Ver2.sh countgate)   # L2D-A4n fix1
# It runs only when the NEWEST completeness attempt, LABEL_DIR/checks/attempt_NNN, is a PASS of the stage main.   # L2D-A4n fix1
#   source("R/kn_l2d_a4n_count_gate_Ver2.R")   # L2D-A4n fix1                   (functions only; R/kn_measures.R, kn_run2_lib.R, kn_run2_truth_lib.R, kn_e2_lib.R loaded)
#
# The domain functions below are a MARKED COPY of R/kn_l2d_cpl_prefit_Ver2.R (sha256 e12fa7534cbeeddafcfd21afb3889e016968e090498e0729eda8466838e85e35): between the lines `begin copy` and `end copy` every line is the original's, unchanged,
# except the line marked `L2D-A4n change`. The rest of this file is new. The other three conditions are computed with the code that owns them, sourced unchanged: kn_e2_Rd() and KE2$minobs
# (R/kn_e2_lib.R), the start cells as R/kn_run2_task.R takes them (the counts at the cutoff, positive only), the horizons KR2$horizons and ds$scored_forecast (R/kn_run2_lib.R, the data set).
# Writes LABEL_DIR/count_gate/: count_datasets.tsv, count_bases.tsv, count_levels.tsv, count_verdict.txt (line 1 PASS or `STOP S-A4-3 <levels>`). Exit 20 when a level misses (L2D-A4n fix1); exit 1 on any error.

if (!exists("L2DA4N2")) source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_l2d_a4n_settings_Ver2.R"))   # L2D-A4n fix1
KL2DP <- list(   # L2D-A4n change: only the entry `pkg` of the original's KL2DP (the package's defaults of fit_sparse_joint) is kept
  pkg = list(major_frequency = 0.01, major_count = 3, max_states = 5000, min_cn = 1L))
# ==== begin copy of R/kn_l2d_cpl_prefit_Ver2.R ====
kn_cpl_one_step <- function(K, min_cn, max_cn) {
  K <- as.matrix(K); n_chr <- ncol(K)
  out <- vector("list", 2L * n_chr)
  for (chr in seq_len(n_chr)) for (direction in c(-1L, 1L)) {
    moved <- K; moved[, chr] <- moved[, chr] + direction
    keep <- moved[, chr] >= min_cn & moved[, chr] <= max_cn
    out[[2L * (chr - 1L) + (direction + 3L) %/% 2L]] <- moved[keep, , drop = FALSE]
  }
  out <- do.call(rbind, out); storage.mode(out) <- "integer"
  out[!duplicated(km_format_karyotypes(out)), , drop = FALSE]
}
kn_cpl_major <- function(counts, major_frequency, major_count = 3, max_states = Inf, min_cn = 1L, max_cn = 8L) {
  share <- do.call(pmax, lapply(seq_len(ncol(counts)), function(k) counts[, k] / sum(counts[, k])))
  total <- rowSums(counts); labels <- rownames(counts)
  eligible <- share >= major_frequency & total >= major_count
  if (!any(eligible)) eligible <- total == max(total)
  tiers <- sort(unique(share[eligible]))
  domain_size <- function(threshold) {
    major <- labels[eligible & share >= threshold]
    length(union(major, km_format_karyotypes(kn_cpl_one_step(km_parse_karyotypes(major), min_cn, max_cn))))
  }
  tier <- 1L
  while (tier < length(tiers) && domain_size(tiers[tier]) > max_states) tier <- tier + 1L
  labels[eligible & share >= tiers[tier]]
}
# `counts`: integer matrix, rows named by karyotype labels, one column per time point (two here). Returns list(labels, n_major, majors, max_cn).
kn_cpl_domain <- function(counts, pkg = KL2DP$pkg) {
  observed_cn <- km_parse_karyotypes(rownames(counts))
  max_cn <- max(observed_cn) + 1L
  major_labels <- kn_cpl_major(counts, pkg$major_frequency, pkg$major_count, pkg$max_states, pkg$min_cn, max_cn)
  major <- km_parse_karyotypes(major_labels)
  labels <- union(major_labels, km_format_karyotypes(kn_cpl_one_step(major, pkg$min_cn, max_cn)))
  list(labels = labels, n_major = length(major_labels), majors = major_labels, max_cn = max_cn)
}
# The counts the package would see: the nodes that hold a cell at either time point, in node order (note 10.1: "recomputed from the node counts").
kn_cpl_counts_of_nodes <- function(nodes) {
  keep <- (nodes$count_t0 + nodes$count_t1) > 0
  m <- cbind(as.numeric(nodes$count_t0[keep]), as.numeric(nodes$count_t1[keep])); rownames(m) <- as.character(nodes$karyotype[keep]); colnames(m) <- c("t0", "t1")
  m
}
# ==== end copy ====

kn_l2d_a4n_dkey <- function(d) format(d, scientific = FALSE, trim = TRUE)
# The flags of one data set. ds: the data-set file's object; truth: the truth object (NULL only when the data set has no counts). Returns a one-row data frame.
kn_l2d_a4n_usable <- function(ds, truth) {
  days <- ds$cutoff_day + KR2$horizons
  if (is.null(ds$counts)) {                    # a training day has no cells: no counts, no truth object; not usable
    return(data.frame(no_counts = TRUE, valid_11 = FALSE, valid_26 = FALSE, valid_70 = FALSE, c_valid = FALSE, c_cells = FALSE, c_start = FALSE, c_domain = FALSE, usable = FALSE,
                      start_cell_in_domain = FALSE, stringsAsFactors = FALSE))
  }
  if (is.null(truth)) stop("no truth object for a data set with counts: ", ds$dataset_id, call. = FALSE)
  keys <- kn_l2d_a4n_dkey(days)
  if (!all(keys %in% names(ds$scored_forecast))) stop("the data set ", ds$dataset_id, " has no forecast flag for one of the three days", call. = FALSE)
  valid <- vapply(keys, function(k) isTRUE(unname(ds$scored_forecast[k])), NA)
  counts <- as.matrix(ds$counts)
  if (!identical(as.numeric(ds$days[length(ds$days)]), as.numeric(ds$cutoff_day))) stop("the last training day of ", ds$dataset_id, " is not the cutoff day", call. = FALSE)
  parent <- counts[, ncol(counts)]; parent <- parent[parent > 0]
  dom <- kn_cpl_domain(kn_cpl_counts_of_nodes(truth$nodes))$labels
  train_labels <- rownames(counts)[rowSums(counts) > 0]
  c_valid <- any(valid); c_cells <- any(rowSums(counts) >= KE2$minobs)
  c_start <- any(names(parent) %in% kn_e2_Rd(counts)); c_domain <- any(train_labels %in% dom)
  data.frame(no_counts = FALSE, valid_11 = unname(valid[1L]), valid_26 = unname(valid[2L]), valid_70 = unname(valid[3L]), c_valid = c_valid, c_cells = c_cells, c_start = c_start,
             c_domain = c_domain, usable = c_valid && c_cells && c_start && c_domain, start_cell_in_domain = any(names(parent) %in% dom), stringsAsFactors = FALSE)
}
# rows: one row per data set (dataset_id, base_seed, level_id, event and the flags). levels: the level ids; n_per: the data sets every base has per level.
# Returns list(bases, levels, pass, missed).
kn_l2d_a4n_count_tables <- function(rows, levels = L2DA4N$levels, bases = NULL, n_per, min_usable = L2DA4N$min_usable, min_bases = L2DA4N$min_bases) {
  if (!nrow(rows)) stop("no data set: nothing to count", call. = FALSE)
  if (is.null(bases)) bases <- sort(unique(rows$base_seed))
  if (length(bases) < min_bases) stop(sprintf("%d base seeds in the data sets, fewer than the %d the gate asks for", length(bases), min_bases), call. = FALSE)
  if (anyDuplicated(rows$dataset_id)) stop("a data set is counted twice", call. = FALSE)
  if (!all(rows$level_id %in% levels)) stop("a data set of another level", call. = FALSE)
  bs <- do.call(rbind, lapply(levels, function(lv) do.call(rbind, lapply(bases, function(S) {
    x <- rows[rows$level_id == lv & rows$base_seed == S, , drop = FALSE]
    if (nrow(x) != n_per) stop(sprintf("level %s, base seed %d: %d data sets, %d expected", lv, as.integer(S), nrow(x), as.integer(n_per)), call. = FALSE)
    data.frame(level_id = lv, base_seed = S, datasets = nrow(x), usable = sum(x$usable), counted = sum(x$usable) >= min_usable,
               no_counts = sum(x$no_counts), no_valid_truth = sum(!x$no_counts & !x$c_valid), no_10_cells = sum(!x$no_counts & !x$c_cells), no_start_cell_in_Rd = sum(!x$no_counts & !x$c_start),
               no_cell_in_domain = sum(!x$no_counts & !x$c_domain), stringsAsFactors = FALSE)
  }))))
  lv <- do.call(rbind, lapply(levels, function(v) {
    b <- bs[bs$level_id == v, , drop = FALSE]; x <- rows[rows$level_id == v, , drop = FALSE]
    data.frame(level_id = v, bases = nrow(b), bases_counted = sum(b$counted), min_bases = min_bases, pass = sum(b$counted) >= min_bases, datasets = sum(b$datasets), usable = sum(b$usable),
               no_counts = sum(b$no_counts), no_valid_truth = sum(b$no_valid_truth), no_10_cells = sum(b$no_10_cells), no_start_cell_in_Rd = sum(b$no_start_cell_in_Rd),
               no_cell_in_domain = sum(b$no_cell_in_domain), valid_truth_day_11 = sum(x$valid_11), valid_truth_day_26 = sum(x$valid_26), valid_truth_day_70 = sum(x$valid_70),
               start_cell_outside_domain = sum(!x$no_counts & !x$start_cell_in_domain), stringsAsFactors = FALSE)
  }))
  missed <- lv$level_id[!lv$pass]
  list(bases = bs, levels = lv, pass = !length(missed), missed = missed)
}

if (sys.nframe() == 0L) {
  args <- commandArgs(trailingOnly = TRUE)
  if (length(args) != 1L) stop("usage: kn_l2d_a4n_count_gate_Ver2.R LABEL_DIR", call. = FALSE)   # L2D-A4n fix1
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
  source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                          # (1) the guard
  suppressPackageStartupMessages(library(digest))
  source(file.path(KN_STUDY, "R", "kn_split_guard.R"))                                      # (2) sources
  source(file.path(KN_STUDY, "R", "kn_tables_lib.R"))
  source(file.path(KN_STUDY, "R", "kn_measures.R"))
  source(file.path(KN_STUDY, "R", "kn_run2_lib.R"))
  source(file.path(KN_STUDY, "R", "kn_run2_truth_lib.R"))
  source(file.path(KN_STUDY, "R", "kn_e2_lib.R"))
  source(file.path(KN_STUDY, "R", "kn_l2d_a4n_tables.R"))                                  # the names of the tables (KL2DC$files)
  root <- args[[1L]]; if (!grepl("^/", root)) root <- file.path(KN_STUDY, root)
  kn_l2d_a4n_assert_out(root)
  outd <- file.path(root, "count_gate"); vf <- file.path(outd, "count_verdict.txt")
  if (file.exists(vf)) stop("an existing output is never overwritten: ", vf, call. = FALSE)
  attempt <- kn_l2d_a4n_completeness_pass(root)   # the newest completeness attempt only, and only a PASS   # L2D-A4n fix1
  design_tabs <- Sys.getenv("KN_CPL_DESIGN_DIR", ""); tdir <- if (nzchar(design_tabs)) design_tabs else NULL
  path <- file.path(root, "tables", KL2DC$files[["datasets"]])
  if (!file.exists(path)) stop("no table ", path, call. = FALSE)
  ds_tab <- kn_split_guard_start(path, tables_dir = tdir)                                   # (3) LAST setup step
  want <- L2DA4N$counts$main[["datasets"]]
  if (nrow(ds_tab) != want || anyDuplicated(ds_tab$dataset_id)) stop(sprintf("the data-set table has %d rows (%d expected) or a doubled id", nrow(ds_tab), want), call. = FALSE)
  n_per <- want / (length(L2DA4N$levels) * length(L2DA4N$slot_reps))
  rows <- do.call(rbind, lapply(seq_len(nrow(ds_tab)), function(i) {
    x <- ds_tab[i, , drop = FALSE]
    f <- file.path(root, "datasets", x$generator, paste0(x$dataset_id, ".rds")); ft <- file.path(root, "truths", x$generator, paste0(x$dataset_id, "__truth.rds"))
    for (z in c(f, ft)) if (!file.exists(z) || !file.exists(paste0(z, ".run.tsv"))) stop("missing or not completed (this stops the gate; it is not counted as unusable): ", z, call. = FALSE)
    d <- readRDS(f); tr <- readRDS(ft)
    if (!identical(d$dataset_id, x$dataset_id) || !identical(tr$dataset_id, x$dataset_id)) stop("an input file holds another id: ", x$dataset_id, call. = FALSE)
    if (is.null(tr$truth) && !(identical(tr$status, "error") && is.null(d$counts))) stop("no truth object though the data set has counts (a defect, not an unusable data set): ", x$dataset_id, call. = FALSE)
    cbind(data.frame(dataset_id = x$dataset_id, base_seed = as.integer(x$base_seed), level_id = as.character(x$cpl_level_id), event = as.character(x$cpl_event), design_id = as.character(x$design_id), stringsAsFactors = FALSE),
          kn_l2d_a4n_usable(d, tr$truth))
  }))
  res <- kn_l2d_a4n_count_tables(rows, n_per = n_per)
  dir.create(outd, recursive = TRUE, showWarnings = FALSE)
  kt_write_tsv(rows, file.path(outd, "count_datasets.tsv")); kt_write_tsv(res$bases, file.path(outd, "count_bases.tsv")); kt_write_tsv(res$levels, file.path(outd, "count_levels.tsv"))
  lines <- c(if (res$pass) "PASS" else paste("STOP S-A4-3", paste(res$missed, collapse = " ")),
             sprintf("level %s: %d of %d new bases with at least %d usable data sets (gate %d): %s; usable by base %s", res$levels$level_id, res$levels$bases_counted, res$levels$bases,
                     L2DA4N$min_usable, res$levels$min_bases, ifelse(res$levels$pass, "pass", "MISSED"),
                     vapply(res$levels$level_id, function(v) paste(res$bases$usable[res$bases$level_id == v], collapse = ","), "")))
  lines <- c(lines, sprintf("completeness %s", attempt))   # L2D-A4n fix1
  writeLines(lines, vf); cat(lines, sep = "\n")
  print(res$levels, row.names = FALSE)
  if (!res$pass) quit(status = L2DA4N2$exit_gate)   # L2D-A4n fix1
}
