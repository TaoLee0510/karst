args <- commandArgs(trailingOnly = TRUE)
project <- args[[1L]]
library(ProCESS)
source(file.path(project, "Code/engines/native/passenger_cn.R"))
native_assert_library()
variant <- match.arg(Sys.getenv("PROCESS_BUILD"), c("native", "deletion-fix"))
paths <- native_cna_paths(project)
cache <- native_copy_engine_cache(paths)
engine <- native_cna_engine(paths, cache$index, cache$germline)

sim <- TissueSimulation(width = 40L, height = 40L, seed = 95210L)
sim$add_mutant("Founder", growth_rates = 0.3, death_rates = 0)
sim$place_cell("Founder", 20L, 20L)
sim$run_up_to_size("Founder", 32L, TRUE)
sim$sample_cells("LossCheck", 8L)
forest <- sim$get_sample_forest()

genome <- engine$get_genome_info()
chr20 <- genome[genome$chr == "20", ]
stopifnot(nrow(chr20) == 1L, chr20$num_of_alleles == 2L)
whole_loss <- CNA("D", "20", 1L, chr20$size, allele = 1L)
engine$add_mutant("Founder", list(SNV = 0, indel = 0, CNA = 0), drivers = list(whole_loss))
phylogeny <- engine$place_mutations(forest, 0L, 0L, 95211L)
events <- phylogeny$get_sampled_cell_CNAs()
fragments <- phylogeny$get_cell_allelic_fragmentation()
is_chr20 <- fragments$chr == "20"
totals <- fragments$major + fragments$minor
after <- if (variant == "deletion-fix") 1L else 2L
stopifnot(nrow(events) == 8L, length(unique(events$cell_id)) == 8L,
          all(events$type == "D" & events$chr == "20" & events$begin == 1L & events$end == chr20$size),
          nrow(fragments) == 8L * 22L, sum(is_chr20) == 8L,
          all(fragments$begin[is_chr20] == 1L & fragments$end[is_chr20] == chr20$size),
          all(totals[is_chr20] == after), all(totals[!is_chr20] == 2L))
out <- file.path(project, "Results/01_engine_qualification/native/deletion_fix/smoke")
dir.create(out, recursive = TRUE, showWarnings = FALSE)
proof <- data.frame(build = variant, chromosome = 20L, cells = sum(is_chr20),
                    before = chr20$num_of_alleles, after, loss_records = nrow(events))
native_write_tsv(proof, file.path(out, paste0(variant, ".tsv")))
native_write_tsv(fragments[is_chr20, ], file.path(out, paste0(variant, "_allelic_fragments.tsv")))
print(proof)
