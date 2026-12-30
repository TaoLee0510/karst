args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 2L) stop("Usage: Rscript run_x6_tissue.R PROJECT TISSUE")
project <- args[[1L]]
tissue_id <- args[[2L]]
if (Sys.getenv("PROCESS_BUILD") != "deletion-fix") stop("X6 requires the qualified deletion-fix build")

design <- file.path(project, "Results/02_design")
roster <- read.delim(file.path(design, "exploration.tsv"))
tissue <- roster[roster$tissue == tissue_id & roster$experiment == "X6", , drop = FALSE]
stopifnot(nrow(tissue) == 1L, tissue$split == "exploration", tissue$cna_rate > 0)
gate <- read.delim(file.path(Sys.getenv("PROCESS_RESULTS"), "G-N", "PASS.tsv"))
stopifnot(nrow(gate) == 1L, gate$status == "PASS", gate$cells == 100L, gate$compared == 2200L)

library(ProCESS)
source(file.path(project, "Code/engines/native/passenger_cn.R"))
source(file.path(project, "Code/engines/native/x6_forest.R"))
native_assert_library()
paths <- native_cna_paths(project)
tissue_dir <- file.path(project, "Results/03_tissue_simulation/X6", tissue_id)
observation_dir <- file.path(project, "Results/04_observation/X6")
dir.create(tissue_dir, recursive = TRUE, showWarnings = FALSE)
dir.create(observation_dir, recursive = TRUE, showWarnings = FALSE)
dataset_path <- file.path(observation_dir, paste0(tissue_id, ".rds"))
if (file.exists(dataset_path) && file.exists(file.path(tissue_dir, "timing.tsv"))) {
  cat("Already complete", tissue_id, "\n")
  quit(status = 0L)
}

elapsed <- function() proc.time()[["elapsed"]]
started <- elapsed()
timepoints <- c("T1", "T2")
grown <- native_x6_forest(tissue_id, tissue$tissue_seed, timepoints, tissue_dir)
forest_path <- file.path(tissue_dir, "forest.bin")
grown$forest$save(paste0(forest_path, ".part"))
stopifnot(file.rename(paste0(forest_path, ".part"), forest_path))
native_write_tsv(grown$growth, file.path(tissue_dir, "growth.tsv"))
growth_seconds <- elapsed() - started

started <- elapsed()
cache <- native_copy_engine_cache(paths)
engine <- native_cna_engine(paths, cache$index, cache$germline)
for (mutant in c("A", "B", "C")) {
  engine$add_mutant(mutant, list(SNV = 0, indel = 0, CNA = tissue$cna_rate))
}
phylogeny <- engine$place_mutations(grown$forest, 0L, 0L, tissue$passenger_seed)
nodes <- grown$forest$get_nodes()
sampled <- nodes[which(nodes$sample %in% timepoints), c("cell_id", "sample")]
stopifnot(nrow(sampled) == 2000L, !anyDuplicated(sampled$cell_id),
          all(table(sampled$sample) == 1000L))
events <- phylogeny$get_sampled_cell_CNAs()
cells <- native_cna_matrix(events, sampled$cell_id, paths$lengths)
stopifnot(ncol(cells) == 22L, all(cells >= 0L))
labels <- apply(cells, 1L, paste, collapse = ".")
counts <- table(factor(labels, levels = sort(unique(labels))),
                factor(sampled$sample, levels = timepoints))
counts <- unclass(counts)
days <- grown$growth$day - grown$growth$day[[1L]]
stopifnot(length(days) == 2L, all(is.finite(days)), days[[2L]] > 0,
          all(colSums(counts) == 1000L))
colnames(counts) <- format(days, digits = 15L, scientific = FALSE, trim = TRUE)
data <- list(dataset_id = tissue_id, set = "exploration", design = tissue$condition,
             counts = counts, growth = grown$growth, min_cn = min(1L, cells),
             max_cn = max(8L, cells), causal_effect = 0, cna_rate = tissue$cna_rate,
             tissue_seed = tissue$tissue_seed, passenger_seed = tissue$passenger_seed)
tmp <- paste0(dataset_path, ".", Sys.getpid(), ".part")
saveRDS(data, tmp)
stopifnot(file.rename(tmp, dataset_path))
placement_seconds <- elapsed() - started

peak <- grep("^VmHWM:", readLines("/proc/self/status"), value = TRUE)
peak_mib <- as.numeric(gsub("[^0-9]", "", peak)) / 1024
timing <- data.frame(tissue = tissue_id, growth_seconds, placement_seconds,
                     peak_mib, sampled_cells = sum(counts), karyotypes = nrow(counts),
                     passenger_cnas = nrow(events), min_cn = min(cells), max_cn = max(cells))
native_write_tsv(timing, file.path(tissue_dir, "timing.tsv"))
print(timing)
