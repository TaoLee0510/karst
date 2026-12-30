native_cna_paths <- function(project) {
  ref <- file.path(project, "Data/reference/autosomes")
  list(ref = ref, demo = file.path(project, "Data/reference/demo"),
       lengths = read.delim(file.path(ref, "chromosome_lengths.tsv"), colClasses = c("character", "integer")))
}

native_assert_library <- function() {
  expected <- file.path(Sys.getenv("PROCESS_LIBRARY"), "ProCESS")
  stopifnot(utils::packageVersion("ProCESS") == "1.1.6",
            identical(normalizePath(find.package("ProCESS")), normalizePath(expected)))
  cat("ProCESS library", find.package("ProCESS"), "\n")
}

native_copy_engine_cache <- function(paths) {
  index_dir <- tempfile("index-", tmpdir = tempdir())
  dir.create(index_dir)
  cache <- file.path(paths$ref, "mutation_engine")
  indexes <- c("context_index_100000.cif", "rs_index_1_20.rsif")
  stopifnot(all(file.copy(file.path(cache, indexes), index_dir)))
  germline <- file.path(paths$ref, "diploid_germline")
  stopifnot(file.copy(germline, index_dir, recursive = TRUE))
  list(index = index_dir, germline = file.path(index_dir, basename(germline)))
}

native_cna_engine <- function(paths, directory, germline = file.path(paths$ref, "diploid_germline")) {
  engine <- ProCESS::MutationEngine(
    directory = directory, reference_src = file.path(paths$ref, "GRCh38_autosomes.fa"),
    SBS_signatures_src = file.path(paths$demo, "SBS_demo_signatures.txt"),
    indel_signatures_src = file.path(paths$demo, "indel_demo_signatures.txt"),
    drivers_src = file.path(paths$ref, "drivers_empty.tsv"),
    passenger_CNAs_src = file.path(paths$ref, "passenger_cnas_44.tsv"),
    germline_src = germline, germline_subject = "SyntheticDiploid",
    context_sampling = 100000, max_motif_size = 1, max_repetition_storage = 20, quiet = TRUE
  )
  genome <- engine$get_genome_info()
  index <- match(paths$lengths$chr, genome$chr)
  stopifnot(nrow(genome) == 22L, !anyNA(index), all(genome$size[index] == paths$lengths$length),
            all(genome$num_of_alleles[index] == 2L))
  # Native placement looks up both exposures even at zero SNV and indel rates.
  engine$add_exposure(c(SBS1 = 1))
  engine$add_exposure(c(ID1 = 1))
  engine
}

native_cna_matrix <- function(cna, cell_ids, lengths) {
  stopifnot(!anyDuplicated(cell_ids))
  rows <- match(cna$cell_id, cell_ids)
  cols <- match(cna$chr, lengths$chr)
  stopifnot(!anyNA(rows), !anyNA(cols), all(cna$begin == 1L),
            all(cna$end == lengths$length[cols]), all(cna$type %in% c("A", "D")),
            all(cna$class == "passenger"))
  n <- length(cell_ids)
  bins <- rows + (cols - 1L) * n
  change <- tabulate(bins[cna$type == "A"], n * 22L) - tabulate(bins[cna$type == "D"], n * 22L)
  matrix(2L + change, nrow = n, dimnames = list(cell_ids, lengths$chr))
}

native_write_tsv <- function(x, path) {
  write.table(x, path, row.names = FALSE, quote = FALSE, sep = "\t", na = "")
}
