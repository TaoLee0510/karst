# Frames of step 1 (brief W1.2, part 1): TB-D (the driver study's data sets, read in place),
# TB-O development (168 data sets, converted by a reader) and G1 (counts at 100 times the depth).
# Mac only: the simulated draws differ between platforms, the HPC only fits.
#
# Standard form of a data set (the runner and W1.3 read this): the driver study's data set list
#   dataset_id, role, timing, interval, beta, counts (integer matrix, columns "0" and the interval),
#   nodes (karyotype, distance, count_t0, count_t1, benchmark_set, favoured_partner, truth_rate),
#   truth (centroids, wavelength, abm_delta_t, frequency_t0, frequency_t1, ...), driver.
# TB-O data sets are converted into it; their driver is the "none" driver and role "control".

# ---- TB-D ---------------------------------------------------------------------

# The primary data sets of the driver study and their paired controls (plan section 6): arms A1-A3 at
# T15, T50, T85 (main depth) and T50 (sparse depth), and the control of each. Read from the driver
# study's manifest; nothing is regenerated. Every file's SHA-256 is recomputed and compared with the
# manifest.
bp_frame_tbd <- function(study = bp_study_dir(), drv = bp_drv_dir(study), verify = TRUE) {
  m <- utils::read.delim(file.path(drv, "results", "step1", "manifest.tsv"), stringsAsFactors = FALSE)
  m <- m[m$set == "main", , drop = FALSE]
  d <- m[m$role == "driver" & m$arm %in% c("A1", "A2", "A3") &
           ((m$timepoint_label %in% c("T15", "T50", "T85") & m$depth == "main") | (m$timepoint_label == "T50" & m$depth == "sparse")), , drop = FALSE]
  c0 <- m[m$dataset_id %in% unique(d$control_id), , drop = FALSE]
  if (nrow(c0) != length(unique(d$control_id))) stop("A control of the frame is not in the manifest.", call. = FALSE)
  out <- rbind(d, c0)
  out <- out[order(out$landscape, out$timing, out$role, out$dataset_id, method = "radix"), , drop = FALSE]
  rownames(out) <- NULL
  if (anyDuplicated(out$dataset_id)) stop("A data set is listed twice.", call. = FALSE)
  out$source_file <- out$file                       # relative to the driver study's folder
  out$file <- NULL
  if (verify) {
    found <- vapply(out$source_file, function(f) bp_sha256(file.path(drv, f)), "")
    bad <- which(found != out$sha256)
    if (length(bad)) stop("The SHA-256 differs from the driver study's manifest for: ", paste(out$dataset_id[bad], collapse = ", "), call. = FALSE)
  }
  out$set <- "tbd"
  out$source <- "drv"
  out
}

# Cells of the frame: counts per timing x role x arm x time-point label x depth.
bp_frame_cells <- function(frame) {
  frame$arm_or_control <- ifelse(frame$role == "control", "control", frame$arm)
  frame$label <- ifelse(is.na(frame$timepoint_label), "-", frame$timepoint_label)
  cells <- stats::aggregate(dataset_id ~ timing + role + arm_or_control + label + depth, data = frame,
                            FUN = function(x) length(x))
  names(cells)[names(cells) == "dataset_id"] <- "data_sets"
  land <- stats::aggregate(landscape ~ timing + role + arm_or_control + label + depth, data = frame,
                           FUN = function(x) length(unique(x)))
  names(land)[names(land) == "landscape"] <- "landscapes"
  merge(cells, land, by = c("timing", "role", "arm_or_control", "label", "depth"))
}

# ---- TB-O development ------------------------------------------------------------

bp_tbo_source_dir <- function(study = bp_study_dir()) {
  normalizePath(file.path(study, "..", "..", "benchmark", "rc_1.1.4", "data", "own_benchmark_dev"), mustWork = TRUE)
}

# The 168 development data sets (patient 1; 12 landscapes x 14 scenarios) from the index.
bp_tbo_index <- function(src = bp_tbo_source_dir()) {
  idx <- utils::read.csv(file.path(src, "dataset_index_dev.csv"), stringsAsFactors = FALSE)
  idx <- idx[idx$patient == 1L, , drop = FALSE]
  idx[order(idx$landscape_id, idx$scenario, method = "radix"), , drop = FALSE]
}

# Reader: one TB-O development data set into the standard form. The scorer is the benchmark's
# score.R; the truth rate of a scored karyotype is stt_true_growth_rate(), as the benchmark's
# scoring uses it. Needs bp_source_benchmark() first.
bp_tbo_read <- function(dataset_id, src = bp_tbo_source_dir(), role = NA_character_) {
  raw_file <- file.path(src, "datasets", paste0(dataset_id, ".rds"))
  nodes_file <- file.path(src, "nodes", paste0(dataset_id, ".rds"))
  raw <- readRDS(raw_file)
  nodes <- readRDS(nodes_file)
  if (!identical(raw$dataset_id, dataset_id)) stop("The file holds ", raw$dataset_id, ", not ", dataset_id, call. = FALSE)
  counts <- raw$counts
  storage.mode(counts) <- "integer"
  nodes <- as.data.frame(nodes, stringsAsFactors = FALSE)
  shell_sizes <- attr(nodes, "shell_sizes")
  nodes$benchmark_set <- TRUE
  nodes$favoured_partner <- FALSE
  nodes$truth_rate <- stt_true_growth_rate(nodes$karyotype, raw$truth)
  rownames(nodes) <- NULL
  attr(nodes, "shell_sizes") <- shell_sizes
  list(dataset_id = raw$dataset_id, landscape_id = raw$landscape_id, wavelength_class = raw$wavelength_class,
       scenario = raw$scenario, scenario_role = role, timing = NA_character_, arm = NA_character_, role = "control",
       control_id = NA_character_, timepoint_label = NA_character_, depth_label = NA_character_,
       depth_t0 = raw$depth_t0, depth_t1 = raw$depth_t1, t0_day = raw$t0, t1_day = raw$t0 + raw$interval,
       interval = raw$interval, beta = raw$beta, seed = raw$seed, bottleneck = raw$bottleneck, shift = raw$shift,
       counts = counts, driver = list(chr = integer(), dir = integer(), ref = integer(), m = 1, shape = "none"),
       truth = raw$truth, nodes = nodes,
       source = list(dataset_file = file.path("benchmark/rc_1.1.4/data/own_benchmark_dev/datasets", basename(raw_file)),
                     dataset_sha256 = bp_sha256(raw_file),
                     nodes_file = file.path("benchmark/rc_1.1.4/data/own_benchmark_dev/nodes", basename(nodes_file)),
                     nodes_sha256 = bp_sha256(nodes_file)))
}

# Convert all 168 into STUDY/results/step1/frame/tbo/ (never overwrites) and list them.
bp_frame_tbo <- function(study = bp_study_dir()) {
  idx <- bp_tbo_index()
  if (nrow(idx) != 168L) stop("Expected 168 development data sets, found ", nrow(idx), call. = FALSE)
  out_dir <- file.path(study, "results", "step1", "frame", "tbo")
  dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
  rows <- lapply(seq_len(nrow(idx)), function(i) {
    id <- idx$dataset_id[[i]]
    path <- file.path(out_dir, paste0(id, ".rds"))
    if (!file.exists(path)) {
      ds <- bp_tbo_read(id, role = idx$role[[i]])
      bp_save_new(ds, path)
    } else {
      ds <- readRDS(path)
    }
    data.frame(dataset_id = id, set = "tbo", role = "control", landscape = idx$landscape_id[[i]], wavelength_class = idx$wavelength_class[[i]],
               scenario = idx$scenario[[i]], scenario_role = idx$role[[i]], timing = NA_character_, arm = NA_character_,
               timepoint_label = NA_character_, depth = NA_character_, depth_t0 = ds$depth_t0, depth_t1 = ds$depth_t1,
               interval = ds$interval, observed_karyotypes = nrow(ds$counts), scored_karyotypes = nrow(ds$nodes),
               source = "study", source_file = file.path("results", "step1", "frame", "tbo", paste0(id, ".rds")),
               sha256 = bp_sha256(path), original_dataset_sha256 = ds$source$dataset_sha256,
               original_nodes_sha256 = ds$source$nodes_sha256, stringsAsFactors = FALSE)
  })
  do.call(rbind, rows)
}

# ---- G1: counts at 100 times the depth ----------------------------------------------

# The seeds the driver study used (every key of every data set of both of its sets, and the data sets'
# own seed field), so that G1's new keys can be checked free.
bp_drv_used_seeds <- function(drv = bp_drv_dir()) {
  m <- utils::read.delim(file.path(drv, "results", "step1", "manifest.tsv"), stringsAsFactors = FALSE)
  seeds <- integer()
  for (i in seq_len(nrow(m))) {
    ds <- readRDS(file.path(drv, m$file[[i]]))
    seeds <- c(seeds, vapply(ds$seed_keys, dl_seed, 1L), ds$seed)
  }
  unique(seeds)
}

# G1 data set of a TB-D data set: counts drawn at `factor` times both depths from the true frequencies
# of its two time points, the key `<dataset_id>|depth100` (|t0 and |t1 for the two draws), the driver
# study's own generator functions (dl_sample, dl_count_matrix, dl_nodes). The truth, the driver and
# the time points are the base data set's. `nodes` are the scored karyotypes of the new counts, built
# as the driver study builds them; `base_nodes` keeps the base data set's scored rows unchanged
# (bp_g1_base_nodes() puts the G1 counts into them), so that both sets can be scored.
bp_g1_make <- function(base, factor = 100L) {
  key <- paste(base$dataset_id, "depth100", sep = "|")
  key_t0 <- paste(key, "t0", sep = "|"); key_t1 <- paste(key, "t1", sep = "|")
  depth_t0 <- as.integer(factor) * as.integer(base$depth_t0); depth_t1 <- as.integer(factor) * as.integer(base$depth_t1)
  s0 <- dl_sample(base$truth$frequency_t0, depth_t0, key_t0)
  s1 <- dl_sample(base$truth$frequency_t1, depth_t1, key_t1)
  ds <- base
  ds$dataset_id <- paste0(base$dataset_id, "_depth100")
  ds$base_dataset_id <- base$dataset_id
  ds$depth_label <- paste0(base$depth_label, "_x", factor)
  ds$depth_t0 <- depth_t0; ds$depth_t1 <- depth_t1
  ds$counts <- dl_count_matrix(s0, s1, base$interval)
  ds$seed_keys <- list(g1_t0 = key_t0, g1_t1 = key_t1, nodes = dl_key_nodes(ds$dataset_id))
  ds$seed <- dl_seed(ds$dataset_id)
  ds$fingerprint <- list(os = paste(Sys.info()[["sysname"]], Sys.info()[["release"]], Sys.info()[["machine"]]),
                         r_platform = R.version$platform, r_version = R.version.string,
                         note = "G1 draws made on this platform (rmultinom); the base data set's own fingerprint is in base_fingerprint")
  ds$base_fingerprint <- base$fingerprint
  ds$base_nodes <- base$nodes
  ds$nodes <- dl_nodes(ds)
  ds$g1 <- list(factor = factor, key = key, key_t0 = key_t0, key_t1 = key_t1)
  ds
}

# Base nodes of a G1 data set with the G1 counts (for scoring on the base's scored karyotypes).
bp_g1_base_nodes <- function(ds) {
  n <- ds$base_nodes
  idx <- match(n$karyotype, rownames(ds$counts))
  n$count_t0 <- ifelse(is.na(idx), 0, ds$counts[idx, 1L])
  n$count_t1 <- ifelse(is.na(idx), 0, ds$counts[idx, 2L])
  n
}
