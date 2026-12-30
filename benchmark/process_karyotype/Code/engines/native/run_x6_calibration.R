args <- commandArgs(trailingOnly = TRUE)
project <- args[[1L]]
stage <- match.arg(args[[2L]], c("forest", "pilot", "validation", "pilot_refined", "validation_refined",
                                "validation_final"))
tissue <- args[[3L]]
seed <- as.integer(args[[4L]])
results <- Sys.getenv("PROCESS_RESULTS")
gate <- read.delim(file.path(results, "G-N/PASS.tsv"))
stopifnot(identical(Sys.getenv("PROCESS_BUILD"), "deletion-fix"), identical(gate$build, "deletion-fix"),
          identical(gate$status, "PASS"), gate$cells == 100L, gate$compared == 2200L)
library(ProCESS)
source(file.path(project, "Code/engines/native/passenger_cn.R"))
source(file.path(project, "Code/engines/native/x6_forest.R"))
native_assert_library()
paths <- native_cna_paths(project)

tissue_dir <- file.path(results, "X6", "forests", tissue)
dir.create(tissue_dir, recursive = TRUE, showWarnings = FALSE)
forest_path <- file.path(tissue_dir, "forest.bin")
timepoints <- c("T1", "T2")
if (stage == "forest") {
  grown <- native_x6_forest(tissue, seed, timepoints, tissue_dir)
  forest <- grown$forest
  forest$save(paste0(forest_path, ".part"))
  stopifnot(file.rename(paste0(forest_path, ".part"), forest_path))
  nodes <- forest$get_nodes()
  nodes <- nodes[order(nodes$cell_id), ]
  parent <- match(nodes$ancestor, nodes$cell_id)
  depth <- integer(nrow(nodes))
  for (i in seq_len(nrow(nodes))) {
    prev <- parent[[i]]
    stopifnot(is.na(prev) || prev < i)
    depth[[i]] <- if (is.na(prev)) 1L else depth[[prev]] + 1L
  }
  summary <- grown$growth
  summary$mean_lineage_nodes <- vapply(timepoints,
    function(tp) mean(depth[which(nodes$sample == tp)]), numeric(1L))
  stopifnot(all(is.finite(summary$mean_lineage_nodes)))
  native_write_tsv(summary, file.path(tissue_dir, "growth.tsv"))
  print(summary)
} else {
  rates_file <- args[[5L]]
  rates <- read.delim(rates_file)
  stopifnot(nrow(rates) > 0L, all(rates$rate >= 0))
  placement_repeats <- switch(stage, pilot_refined = 16L, validation_refined = 16L,
                              validation_final = 32L, 2L)
  forest <- ProCESS::load_sample_forest(forest_path)
  nodes <- forest$get_nodes()
  sampled <- nodes[which(nodes$sample %in% timepoints), c("cell_id", "sample")]
  stopifnot(nrow(sampled) == 2000L, !anyDuplicated(sampled$cell_id),
            all(table(sampled$sample) == 1000L))
  cache <- native_copy_engine_cache(paths)
  measurements <- list()
  for (i in seq_len(nrow(rates))) {
    engine <- native_cna_engine(paths, cache$index, cache$germline)
    for (mutant in c("A", "B", "C")) {
      engine$add_mutant(mutant, list(SNV = 0, indel = 0, CNA = rates$rate[[i]]))
    }
    for (repeat_id in seq_len(placement_repeats)) {
      placement_seed <- if (placement_repeats > 2L) {
        as.integer((seed + 1000000L) * 100L + repeat_id)
      } else {
        as.integer((seed + 1000000L) * 10L + repeat_id)
      }
      phylogeny <- engine$place_mutations(forest, 0L, 0L, placement_seed)
      events <- phylogeny$get_sampled_cell_CNAs()
      counts <- tabulate(match(events$cell_id, sampled$cell_id), nrow(sampled))
      cn <- native_cna_matrix(events, sampled$cell_id, paths$lengths)
      stopifnot(all(cn >= 0L), sum(counts) == nrow(events))
      for (tp in timepoints) {
        tp_counts <- counts[sampled$sample == tp]
        measurements[[length(measurements) + 1L]] <- data.frame(
          tissue, seed, placement_seed, repeat_id, timepoint = tp, rate = rates$rate[[i]],
          cells = length(tp_counts), events = sum(tp_counts), mean_events = mean(tp_counts),
          fraction_zero = mean(tp_counts == 0L)
        )
      }
    }
  }
  out <- file.path(results, "X6", stage, tissue)
  dir.create(out, recursive = TRUE, showWarnings = FALSE)
  native_write_tsv(do.call(rbind, measurements), file.path(out, "placements.tsv"))
}
