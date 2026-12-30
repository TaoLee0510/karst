# benchmark_rc (Tao, 2026-12-03): the own benchmark's held-out L01-L12 use the
# regenerated datasets (brc_own.sh regen; the stored alfak2-era copies are in
# Data/rc/own_benchmark_alfak2era_L01_L12). Two inputs derived from a dataset
# must follow it, made here exactly as the round's code makes them:
#
#   Rscript rc/own_l01_l12_inputs.R index STAGE_DIR
#     STAGE_DIR holds dataset_index_heldout.csv after add_landscapes.R --index-only
#     recomputed the rows of heldout_L01-L13 (from Data/rc/own_benchmark/datasets).
#     Checks: the columns are the stored index's; the recomputed L13 rows equal the
#     stored ones (a control: L13's dataset is unchanged); every other landscape's
#     rows are the stored ones. Writes STAGE_DIR/dataset_index_heldout.final.csv:
#     the stored index in its row order, with the L01-L12 rows replaced, and
#     STAGE_DIR/index_changes.tsv (per dataset and column, old and new value).
#
#   Rscript rc/own_l01_l12_inputs.R far OUT_DIR
#     the far sweep's nodes (stt_far_nodes(), as far_nodes() in
#     validation/sparse_joint/far_distance.R, which would write them into the
#     read-only data folder) of every L01-L12 dataset that had far nodes
#     (Data/rc/own_benchmark_alfak2era_L01_L12/far/nodes), into OUT_DIR.
# Run in the container from Code/rc/own (rc_container_rscript, STT_DATA_DIR =
# Data/rc/own_benchmark).
args <- commandArgs(TRUE)
mode <- args[[1L]]; dir <- args[[2L]]
for (part in c("landscape.R", "config.R", "generate.R", "profile.R", "score.R")) {
  source(file.path("benchmark/sparse_two_timepoint", part))
}
config <- stt_config(output_dir = dir, data_dir = Sys.getenv("STT_DATA_DIR"))
old_dir <- file.path(dirname(config$data_dir), "own_benchmark_alfak2era_L01_L12")
affected <- sprintf("heldout_L%02d", 1:12)

if (mode == "index") {
  old <- utils::read.csv(file.path(old_dir, "dataset_index_heldout.csv"), stringsAsFactors = FALSE)
  new <- utils::read.csv(file.path(dir, "dataset_index_heldout.csv"), stringsAsFactors = FALSE)
  stopifnot(identical(sort(names(old)), sort(names(new))), !anyDuplicated(new$dataset_id),
            setequal(old$dataset_id, new$dataset_id))
  new <- new[match(old$dataset_id, new$dataset_id), names(old)]
  same_row <- function(i) isTRUE(all.equal(old[i, ], new[i, ], check.attributes = FALSE, tolerance = 1e-12))
  control <- which(old$landscape_id == "heldout_L13")
  stopifnot(length(control) > 0L)
  bad_control <- control[!vapply(control, same_row, logical(1))]
  if (length(bad_control)) stop("recomputed L13 rows differ from the stored ones: ", paste(old$dataset_id[bad_control], collapse = ", "))
  others <- which(!old$landscape_id %in% c(affected, "heldout_L13"))
  bad_other <- others[!vapply(others, same_row, logical(1))]
  if (length(bad_other)) stop(length(bad_other), " rows of unchanged landscapes differ")
  final <- old
  rows <- which(old$landscape_id %in% affected)
  final[rows, ] <- new[rows, ]
  changes <- do.call(rbind, lapply(rows, function(i) {
    cols <- names(old)[!mapply(function(a, b) isTRUE(all.equal(a, b)), old[i, ], new[i, ])]
    if (!length(cols)) return(NULL)
    data.frame(dataset_id = old$dataset_id[i], column = cols, old = vapply(cols, function(v) format(old[i, v]), ""),
               new = vapply(cols, function(v) format(new[i, v]), ""), stringsAsFactors = FALSE)
  }))
  utils::write.csv(final, file.path(dir, "dataset_index_heldout.final.csv"), row.names = FALSE)
  utils::write.table(changes, file.path(dir, "index_changes.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
  cat(sprintf("index: %d rows, %d replaced (L01-L12), %d control rows (L13) equal, %d other rows equal; %d changed values\n",
              nrow(final), length(rows), length(control), length(others), if (is.null(changes)) 0L else nrow(changes)))
} else if (mode == "far") {
  ids <- sub("[.]rds$", "", list.files(file.path(old_dir, "far", "nodes"), pattern = "[.]rds$"))
  stopifnot(length(ids) > 0L, all(sub("_P01_.*", "", ids) %in% affected))
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  # control: the first three stored far nodes of L13 are made again and must be identical
  stored <- file.path(config$data_dir, "far", "nodes")
  control <- head(sort(grep("^heldout_L13_", list.files(stored), value = TRUE)), 3L)
  stopifnot(length(control) == 3L)
  for (f in control) {
    dataset <- readRDS(stt_dataset_path(config, sub("[.]rds$", "", f)))
    again <- stt_far_nodes(dataset$counts, config$scoring$min_cn, config$scoring$max_cn, 2000L, dataset$seed + 3L)
    if (!identical(again, readRDS(file.path(stored, f)))) stop("control far nodes differ: ", f)
  }
  cat("control: 3 stored far nodes of L13 made again, identical\n")
  for (id in ids) {
    out <- file.path(dir, paste0(id, ".rds"))
    if (file.exists(out)) stop("exists: ", out)
    dataset <- readRDS(stt_dataset_path(config, id))
    nodes <- stt_far_nodes(dataset$counts, config$scoring$min_cn, config$scoring$max_cn, 2000L, dataset$seed + 3L)
    saveRDS(nodes, out)
  }
  cat("far nodes:", length(ids), "datasets ->", dir, "\n")
} else stop("unknown mode ", mode)
