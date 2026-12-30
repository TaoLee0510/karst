args <- commandArgs(trailingOnly = TRUE)
project <- args[[1L]]
name <- match.arg(args[[2L]], c("four_mutants", "sampling"))
placement <- if (length(args) >= 3L) match.arg(args[[3L]], c("published", "outer_A")) else "published"
library(ProCESS)
source(file.path(project, "Code/engines/native/passenger_cn.R"))
native_assert_library()
stopifnot(Sys.getenv("PROCESS_BUILD") == "native")

results <- file.path(project, "Results/01_engine_qualification/native/vignettes", name,
                     Sys.getenv("NATIVE_JOB_ID", "manual"))
dir.create(results, recursive = TRUE, showWarnings = FALSE)
setwd(results)
source_archive <- file.path(project, "Data/software/ProCESS-1.1.6.tar.gz")
revision <- "ProCESS-ec8cd8c9deff27fcc241369a212aeebb5a690990"
internal_file <- paste0(revision, "/vignettes/", name, ".Rmd")
untar(source_archive, files = internal_file)
input <- basename(internal_file)
stopifnot(file.copy(internal_file, input, overwrite = FALSE))
unlink(revision, recursive = TRUE)

evaluation <- new.env(parent = globalenv())
if (name == "four_mutants") {
  if (placement == "outer_A") {
    source(file.path(project, "Code/engines/native/four_mutant_placement.R"))
    placement_log <- file.path(results, "placement.tsv")
    cat("mutant\tstrategy\tx\ty\n", file = placement_log)
    introduce <- function(sim, name, strategy, parent) {
      cat(name, strategy, parent$position_x, parent$position_y, sep = "\t",
          file = placement_log, append = TRUE)
      cat("\n", file = placement_log, append = TRUE)
      sim$mutate_progeny(parent$position_x, parent$position_y, name)
    }
    evaluation$introduce_outer_C <- function(sim) {
      introduce(sim, "C", "outer_A", outer_a_parent(sim))
    }
    evaluation$introduce_D <- function(sim) {
      strategy <- "published_box"
      parent <- tryCatch(sim$choose_cell_in("B", c(240, 130), c(250, 150)), error = function(error) {
        if (!grepl("No border cells available", conditionMessage(error), fixed = TRUE)) stop(error)
        strategy <<- "border_B"
        sim$choose_cell_in("B")
      })
      introduce(sim, "D", strategy, parent)
    }
    old <- c('sim$mutate_progeny(sim$choose_cell_in("A"), "C")',
             'sim$mutate_progeny(sim$choose_cell_in("B", c(240, 130), c(250, 150)), "D")')
    source_text <- readLines(input)
    stopifnot(all(vapply(old, function(line) sum(source_text == line), integer(1L)) == 1L))
    source_text[match(old, source_text)] <- c("introduce_outer_C(sim)", "introduce_D(sim)")
    input <- "four_mutants_outer_A.Rmd"
    writeLines(source_text, input)
  }
  demo <- file.path(project, "Data/reference/demo")
  stopifnot(system(paste("cd", shQuote(demo), "&& sha256sum -c --quiet SHA256SUMS")) == 0L)
  untar(file.path(demo, "germline_data_demo.tar.bz2"))
  for (stem in c("driver_mutations_hg19.csv", "passenger_CNAs_hg19.csv")) {
    R.utils::bunzip2(file.path(demo, paste0(stem, ".bz2")),
                    destname = file.path(results, stem), remove = FALSE)
  }
  fasta <- file.path(results, "chr22.fa")
  original <- file.path(demo, "chr22.hg19.fa.gz")
  status <- system(paste("gzip -dc", shQuote(original),
                         "| awk 'NR == 1 { print \">22 dna:chromosome chromosome:GRCh37:22:1:51304566:1 UCSC\"; next } { print toupper($0) }' >", shQuote(fasta)))
  stopifnot(status == 0L, file.info(fasta)$size > 50000000)
  evaluation$MutationEngine <- function(setup_code, COSMIC_account) {
    stopifnot(setup_code == "demo")
    ProCESS::MutationEngine(
      directory = file.path(results, "demo_index"), reference_src = fasta,
      SBS_signatures_src = file.path(demo, "SBS_demo_signatures.txt"),
      indel_signatures_src = file.path(demo, "indel_demo_signatures.txt"),
      drivers_src = file.path(results, "driver_mutations_hg19.csv"),
      passenger_CNAs_src = file.path(results, "passenger_CNAs_hg19.csv"),
      germline_src = file.path(results, "germline_data"), quiet = TRUE
    )
  }
}

knitr::opts_chunk$set(error = FALSE)
out <- rmarkdown::render(input, envir = evaluation, quiet = FALSE)
stopifnot(file.exists(out), file.info(out)$size > 10000)
if (name == "four_mutants") {
  stopifnot(nrow(evaluation$sample_forest$get_nodes()) > 0L,
            nrow(evaluation$seq_results$mutations) > 0L)
  native_write_tsv(evaluation$sim$get_counts(), file.path(results, "final_counts.tsv"))
  native_write_tsv(evaluation$sim$get_samples_info(), file.path(results, "sampling.tsv"))
  cat("VIGNETTE_VARIANTS", nrow(evaluation$seq_results$mutations), "\n", sep = "\t")
}
cat("VIGNETTE_PASS", name, placement, basename(out), "\n", sep = "\t")
