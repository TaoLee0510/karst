# W1.1, for the ruling on E2 (coordinator, 2026-12-05): what the cap
# `max_states = 5000` does to the two-step domain. No fit: the domains are
# built with the functions of lib_bp, as a fit would build them.
#
#   Rscript checks/w11/e2_domain_sizes.R
#
# Part 1: for 10 data sets of TB-D (the 5 of the checks and 5 more: both
#   timings, both depths, effects x1.1, x1.3 and x2, three drivers, a control),
#   the default domain, the two-step domain with the cap at 5,000 and without
#   a cap: states, majors, observed karyotypes left out.
# Part 2: over all 1,414 data sets of the driver study's main set, the number
#   of majors of the stored default fits (HPC), which is what decides whether
#   the cap binds.
# Writes out/e2_domain_sizes.tsv and out/e2_domain_sizes.txt.

source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "common.R"))
bp_setup("bp")

ids <- c(
  # the data sets of checks 2 to 5
  "drv_L10_b_A0_d12_d23_main", "drv_L01_a_A3_T50_main", "drv_L10_b_A3_T50_main", "drv_L07_a_A3_T15_main",
  "drv_L10_a_A3_T50_main",
  # five more
  "drv_L05_a_A1_T85_main", "drv_L12_b_A2_T15_main", "drv_L03_a_A3_T50_sparse", "drv_L14_b_A5_T85_main",
  "drv_L08_b_A0_d201_d371_main")
manifest <- utils::read.delim(file.path(bp_drv, "results", "step1", "manifest.tsv"), stringsAsFactors = FALSE)
rows <- lapply(ids, function(id) {
  dataset <- bp_dataset(id)
  counts <- dataset$counts
  storage.mode(counts) <- "integer"
  data <- prepare_karst_data(counts, dt = dataset$interval, beta = dataset$beta)
  domain <- function(max_states, steps) {
    started <- proc.time()[["elapsed"]]
    d <- karst:::sparse_joint_domain(data$counts, 0.01, 3, max_states, 1L, 8L, steps = steps)
    c(states = length(d$labels), majors = d$n_major, left_out = length(d$dropped), left_out_cells = d$dropped_cells,
      seconds = proc.time()[["elapsed"]] - started)
  }
  default <- domain(5000, 1L)
  capped <- domain(5000, 2L)
  free <- domain(Inf, 2L)
  m <- manifest[manifest$dataset_id == id, ]
  data.frame(dataset_id = id, timing = m$timing, arm = m$arm, depth = m$depth, interval = m$interval,
             cells = paste(colSums(counts), collapse = "/"), observed = nrow(counts),
             default_states = default[["states"]], default_majors = default[["majors"]],
             default_left_out = default[["left_out"]],
             e2_cap_states = capped[["states"]], e2_cap_majors = capped[["majors"]],
             e2_cap_left_out = capped[["left_out"]],
             e2_free_states = free[["states"]], e2_free_majors = free[["majors"]], e2_free_left_out = free[["left_out"]],
             majors_lost = free[["majors"]] - capped[["majors"]], stringsAsFactors = FALSE)
})
sizes <- do.call(rbind, rows)
utils::write.table(sizes, file.path(bp_out, "e2_domain_sizes.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)

# Part 2: majors of the stored default fits of the whole main set.
fits <- file.path(bp_drv, "results", "step1", "fits", "karst_default", paste0(manifest$dataset_id[manifest$set == "main"], ".rds"))
fits <- fits[file.exists(fits)]
stored <- do.call(rbind, lapply(fits, function(path) {
  f <- readRDS(path)
  if (is.null(f$extract)) return(NULL)
  data.frame(dataset_id = f$dataset_id, n_major = f$extract$n_major, n_states = f$extract$n_states, seconds = f$seconds,
             stringsAsFactors = FALSE)
}))
stored <- merge(stored, manifest[c("dataset_id", "role", "timing", "depth")], by = "dataset_id")
share <- function(x) sprintf("%d of %d (%.0f%%)", sum(x), length(x), 100 * mean(x))
by_cell <- function(d, label) {
  sprintf("  %-22s %4d data sets; majors: median %2.0f, quartiles %2.0f to %2.0f, largest %3d; more than 5 majors: %s; more than 8: %s",
          label, nrow(d), stats::median(d$n_major), stats::quantile(d$n_major, 0.25), stats::quantile(d$n_major, 0.75),
          max(d$n_major), share(d$n_major > 5), share(d$n_major > 8))
}
# States per major of the two-step domain without a cap, from part 1: the cap
# binds when majors x that exceeds 5,000.
per_major <- sizes$e2_free_states / sizes$e2_free_majors
lines <- c("W1.1: the two-step domain (E2) and the cap max_states = 5000 (no fit)",
           sprintf("Made at %s with %s", format(Sys.time(), "%Y-%m-%d %H:%M:%S"), find.package("karst")), "",
           "Part 1: ten data sets of TB-D (states / majors / observed karyotypes left out)",
           sprintf("  %-30s %-6s %-6s %-9s %-16s %-18s %-18s %s", "data set", "timing", "arm", "cells", "default",
                   "E2, cap 5,000", "E2, no cap", "majors lost to the cap"),
           sprintf("  %-30s %-6s %-6s %-9s %-16s %-18s %-18s %d", sizes$dataset_id, sizes$timing, sizes$arm, sizes$cells,
                   sprintf("%d / %d / %d", sizes$default_states, sizes$default_majors, sizes$default_left_out),
                   sprintf("%d / %d / %d", sizes$e2_cap_states, sizes$e2_cap_majors, sizes$e2_cap_left_out),
                   sprintf("%d / %d / %d", sizes$e2_free_states, sizes$e2_free_majors, sizes$e2_free_left_out),
                   sizes$majors_lost),
           sprintf("  states per major of the two-step domain without a cap: %.0f to %.0f (at most 1,013: 1 + 44 + 968 with every copy number free to move both ways)",
                   min(per_major), max(per_major)), "",
           sprintf("Part 2: majors of the stored default fits (HPC) of the main set, %d data sets", nrow(stored)),
           by_cell(stored, "all"),
           by_cell(stored[stored$depth == "main", ], "main depth"),
           by_cell(stored[stored$depth == "sparse", ], "sparse depth"),
           by_cell(stored[stored$timing == "a", ], "timing a"),
           by_cell(stored[stored$timing == "b", ], "timing b"),
           by_cell(stored[stored$role == "driver", ], "driver data sets"),
           by_cell(stored[stored$role == "control", ], "controls"),
           sprintf("  largest default domain: %d states (%d majors)", max(stored$n_states), stored$n_major[which.max(stored$n_states)]))
writeLines(lines, file.path(bp_out, "e2_domain_sizes.txt"))
cat(lines, sep = "\n")
