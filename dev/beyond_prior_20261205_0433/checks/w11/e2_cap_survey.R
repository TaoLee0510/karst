# W1.1, for the ruling on E2: over all data sets of the driver study's main set
# (TB-D), the size of the two-step domain without a cap and whether the cap
# `max_states = 5000` binds. No fit; light (the domains only, a few minutes).
#
#   Rscript checks/w11/e2_cap_survey.R
#
# Writes out/e2_cap_survey.tsv (one row per data set) and
# out/e2_cap_survey.txt.

source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "common.R"))
bp_setup("bp")
manifest <- utils::read.delim(file.path(bp_drv, "results", "step1", "manifest.tsv"), stringsAsFactors = FALSE)
manifest <- manifest[manifest$set == "main", ]
rows <- lapply(seq_len(nrow(manifest)), function(i) {
  id <- manifest$dataset_id[[i]]
  dataset <- bp_dataset(id)
  counts <- dataset$counts
  storage.mode(counts) <- "integer"
  data <- prepare_karst_data(counts, dt = dataset$interval, beta = dataset$beta)
  default <- karst:::sparse_joint_domain(data$counts, 0.01, 3, 5000, 1L, 8L)
  free <- karst:::sparse_joint_domain(data$counts, 0.01, 3, Inf, 1L, 8L, steps = 2L)
  data.frame(dataset_id = id, role = manifest$role[[i]], timing = manifest$timing[[i]], arm = manifest$arm[[i]],
             depth = manifest$depth[[i]], default_states = length(default$labels), majors = default$n_major,
             e2_free_states = length(free$labels), e2_free_majors = free$n_major, stringsAsFactors = FALSE)
})
x <- do.call(rbind, rows)
x$cap_binds <- x$e2_free_states > 5000
utils::write.table(x, file.path(bp_out, "e2_cap_survey.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)

share <- function(flag) sprintf("%d of %d (%.0f%%)", sum(flag), length(flag), 100 * mean(flag))
cell <- function(d, label) {
  q <- stats::quantile(d$e2_free_states, c(0.25, 0.5, 0.75, 0.9))
  sprintf("  %-18s %4d data sets; cap binds in %-20s; two-step states without a cap: quartiles %5.0f / %5.0f / %5.0f, 90%% point %5.0f, largest %5d",
          label, nrow(d), share(d$cap_binds), q[[1L]], q[[2L]], q[[3L]], q[[4L]], max(d$e2_free_states))
}
primary <- x$role == "driver" & x$arm %in% c("A1", "A2", "A3")
lines <- c("W1.1: the two-step domain (E2) over the driver study's main set, without fitting",
           sprintf("Made at %s with %s", format(Sys.time(), "%Y-%m-%d %H:%M:%S"), find.package("karst")), "",
           "The cap max_states = 5000 binds (majors are dropped) when the two-step domain of all majors has more than 5,000 states.",
           cell(x, "all"), cell(x[x$depth == "main", ], "main depth"), cell(x[x$depth == "sparse", ], "sparse depth"),
           cell(x[x$timing == "a", ], "timing a"), cell(x[x$timing == "b", ], "timing b"),
           cell(x[x$role == "control", ], "controls"), cell(x[primary, ], "arms A1 to A3"), "",
           "Data sets whose two-step domain fits under a cap of:",
           sprintf("  %6d states: %s", c(2000, 3000, 5000, 7500, 10000, 15000, 20000, 30000),
                   vapply(c(2000, 3000, 5000, 7500, 10000, 15000, 20000, 30000),
                          function(cap) share(x$e2_free_states <= cap), character(1))), "",
           sprintf("States per major of the two-step domain without a cap: median %.0f, range %.0f to %.0f",
                   stats::median(x$e2_free_states / x$e2_free_majors), min(x$e2_free_states / x$e2_free_majors),
                   max(x$e2_free_states / x$e2_free_majors)),
           sprintf("Largest number of majors with the cap not binding: %d; smallest with it binding: %d",
                   max(x$majors[!x$cap_binds]), min(x$majors[x$cap_binds])))
writeLines(lines, file.path(bp_out, "e2_cap_survey.txt"))
cat(lines, sep = "\n")
