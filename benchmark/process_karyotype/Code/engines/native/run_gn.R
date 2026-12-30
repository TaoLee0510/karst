args <- commandArgs(trailingOnly = TRUE)
project <- args[[1L]]
library(ProCESS)
source(file.path(project, "Code/engines/native/passenger_cn.R"))
native_assert_library()

results <- Sys.getenv("PROCESS_RESULTS")
if (Sys.getenv("PROCESS_BUILD") == "deletion-fix") {
  smoke <- read.delim(file.path(results, "smoke/deletion-fix.tsv"))
  stopifnot(smoke$before == 2L, smoke$after == 1L, smoke$loss_records == smoke$cells)
}
out <- file.path(results, "G-N", Sys.getenv("NATIVE_JOB_ID", "manual"))
dir.create(out, recursive = TRUE, showWarnings = FALSE)
setwd(out)
paths <- native_cna_paths(project)
catalogue <- read.delim(file.path(paths$ref, "passenger_cnas_44.tsv"))
stopifnot(identical(catalogue$chr, rep(1:22, each = 2L)), all(catalogue$begin == 1L),
          identical(catalogue$end, rep(paths$lengths$length, each = 2L)),
          identical(catalogue$major, rep(c(2L, 1L), 22L)),
          identical(catalogue$minor, rep(c(1L, 0L), 22L)))

sim <- TissueSimulation(width = 450, height = 450, seed = 95200)
sim$death_activation_level <- 100
sim$add_mutant("Founder", growth_rates = 0.3, death_rates = 0.1)
sim$place_cell("Founder", 225L, 225L)
sim$run_up_to_size("Founder", 12000L, TRUE)
sim$sample_cells("GN", 100L)
forest <- sim$get_sample_forest()
nodes <- forest$get_nodes()
ids <- sort(nodes$cell_id[which(nodes$sample == "GN")])
stopifnot(length(ids) == 100L, !anyDuplicated(ids))

cache <- native_copy_engine_cache(paths)
engine <- native_cna_engine(paths, cache$index, cache$germline)
engine$add_mutant("Founder", list(SNV = 0, indel = 0, CNA = 7e-12))
phylogeny <- engine$place_mutations(forest, 0L, 0L, 95201L)
stopifnot(nrow(phylogeny$get_sampled_cell_mutations()) == 0L)
events <- phylogeny$get_sampled_cell_CNAs()
fragments <- phylogeny$get_cell_allelic_fragmentation()
native_write_tsv(events, "raw_cna_events.tsv")
native_write_tsv(fragments, "native_allelic_fragmentation.tsv")
converted <- native_cna_matrix(events, ids, paths$lengths)

fragment_row <- match(fragments$cell_id, ids)
fragment_chr <- match(fragments$chr, paths$lengths$chr)
stopifnot(nrow(fragments) == 2200L, !anyNA(fragment_row), !anyNA(fragment_chr),
          all(fragments$begin == 1L), all(fragments$end == paths$lengths$length[fragment_chr]),
          !anyDuplicated(cbind(fragment_row, fragment_chr)))
native <- matrix(NA_integer_, nrow = 100L, ncol = 22L, dimnames = dimnames(converted))
native[cbind(fragment_row, fragment_chr)] <- fragments$major + fragments$minor
native_write_tsv(data.frame(cell_id = ids, converted, check.names = FALSE), "converted_22_cn.tsv")
native_write_tsv(data.frame(cell_id = ids, native, check.names = FALSE), "native_22_cn.tsv")

# Display each recorded event and each non-diploid copy number for line-by-line review.
sparse <- function(copy_numbers) {
  non_diploid <- which(copy_numbers != 2L)
  if (!length(non_diploid)) return(".")
  paste(paste0(non_diploid, "=", copy_numbers[non_diploid]), collapse = " ")
}
event_label <- setNames(rep(".", length(ids)), as.character(ids))
for (id in unique(events$cell_id)) {
  cell <- events[events$cell_id == id, , drop = FALSE]
  cell <- cell[order(as.integer(cell$chr)), , drop = FALSE]
  tokens <- paste0(cell$chr, ifelse(cell$type == "A", "+", "-"))
  event_label[as.character(id)] <- paste(tokens, collapse = " ")
}
review <- data.frame(cell_id = ids, raw_events = unname(event_label),
                     converter_non_diploid = apply(converted, 1L, sparse),
                     native_non_diploid = apply(native, 1L, sparse),
                     matching_chromosomes = rowSums(converted == native))
native_write_tsv(review, "cell_by_cell_review.tsv")
stats <- data.frame(cells = length(ids), chromosomes = ncol(native), compared = length(native),
                    mismatches = sum(converted != native), cna_rows = nrow(events),
                    gains = sum(events$type == "A"), losses = sum(events$type == "D"),
                    zero_event_cells = sum(event_label == "."),
                    observed_templates = length(unique(paste(events$chr, events$type))))
native_write_tsv(stats, "automated_check.tsv")
print(stats)
stopifnot(all(converted >= 0L), identical(converted, native), all(c("A", "D") %in% events$type))
