# Frames of step 1 (brief W1.2). Mac only. One heavy R process.
#   Rscript scripts/bp_make_frames.R tbd | tbo | g1
# Writes results/step1/frame/{tbd.tsv, tbd_cells.tsv, tbo.tsv, g1.tsv, g1/*.rds, tbo/*.rds}. Never overwrites a
# data set file; the tables are rewritten from the files each time.
script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
study <- normalizePath(file.path(dirname(script), ".."))
Sys.setenv(BP_STUDY = study)
source(file.path(study, "R", "bp_common.R")); source(file.path(study, "R", "bp_frame.R"))
what <- commandArgs(TRUE)[[1L]]
frame_dir <- file.path(study, "results", "step1", "frame")
dir.create(frame_dir, recursive = TRUE, showWarnings = FALSE)
drv <- bp_drv_dir(study)
w <- function(x, name) utils::write.table(x, file.path(frame_dir, name), sep = "\t", quote = FALSE, row.names = FALSE, na = "NA")

if (what == "tbd") {
  frame <- bp_frame_tbd(study, drv)
  w(frame, "tbd.tsv")
  w(bp_frame_cells(frame), "tbd_cells.tsv")
  cat("TB-D:", nrow(frame), "data sets;", sum(frame$role == "driver"), "driver,", sum(frame$role == "control"), "control; hashes verified\n")
} else if (what == "tbo") {
  bp_source_benchmark(study, methods = FALSE)
  frame <- bp_frame_tbo(study)
  w(frame, "tbo.tsv")
  cat("TB-O development:", nrow(frame), "data sets,", length(unique(frame$landscape)), "landscapes,", length(unique(frame$scenario)), "scenarios\n")
} else if (what == "g1") {
  Sys.setenv(DL_STUDY = drv)       # the driver study's generator, read only
  suppressPackageStartupMessages(library(digest))
  for (f in c("dl_landscape.R", "dl_design.R", "dl_generate.R")) source(file.path(drv, "R", f))
  frame <- utils::read.delim(file.path(frame_dir, "tbd.tsv"), stringsAsFactors = FALSE)
  out_dir <- file.path(frame_dir, "g1"); dir.create(out_dir, showWarnings = FALSE)
  rows <- vector("list", nrow(frame))
  for (i in seq_len(nrow(frame))) {
    path <- file.path(out_dir, paste0(frame$dataset_id[[i]], "_depth100.rds"))
    base <- readRDS(file.path(drv, frame$source_file[[i]]))
    if (!file.exists(path)) bp_save_new(bp_g1_make(base), path)
    ds <- readRDS(path)
    rows[[i]] <- data.frame(dataset_id = ds$dataset_id, base_dataset_id = base$dataset_id, set = "g1", role = base$role,
                            landscape = frame$landscape[[i]], timing = base$timing, arm = base$arm, timepoint_label = base$timepoint_label,
                            depth = ds$depth_label, depth_t0 = ds$depth_t0, depth_t1 = ds$depth_t1, interval = ds$interval,
                            observed_karyotypes = nrow(ds$counts), scored_karyotypes = nrow(ds$nodes),
                            key_t0 = ds$g1$key_t0, key_t1 = ds$g1$key_t1, seed_t0 = dl_seed(ds$g1$key_t0), seed_t1 = dl_seed(ds$g1$key_t1),
                            seed_nodes = dl_seed(ds$seed_keys$nodes), source = "study",
                            source_file = file.path("results", "step1", "frame", "g1", basename(path)),
                            sha256 = bp_sha256(path), base_sha256 = frame$sha256[[i]],
                            platform = ds$fingerprint$os, stringsAsFactors = FALSE)
    if (i %% 50 == 0) cat(i, "of", nrow(frame), format(Sys.time(), "%H:%M:%S"), "\n")
  }
  g1 <- do.call(rbind, rows)
  # the new keys must be free: no G1 seed equals a seed the driver study used
  used <- bp_drv_used_seeds(drv)
  mine <- c(g1$seed_t0, g1$seed_t1, g1$seed_nodes)
  g1$seed_collision <- g1$seed_t0 %in% used | g1$seed_t1 %in% used | g1$seed_nodes %in% used
  cat("G1 seeds:", length(mine), "of which", length(unique(mine)), "distinct;", sum(mine %in% used), "equal to a driver-study seed;",
      sum(g1$seed_collision), "data sets affected\n")
  w(g1, "g1.tsv")
  cat("G1:", nrow(g1), "data sets\n")
} else stop("usage: bp_make_frames.R tbd | tbo | g1")
