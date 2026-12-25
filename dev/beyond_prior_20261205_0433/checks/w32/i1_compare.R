# W3.2 check 2 (I1 local): the comparisons, from the saved fits. Loads no karst.
#
#   Rscript checks/w32/i1_compare.R
#
# Part 1 (unset): lib_s3 against lib_bp (W1.1's saved fits, checks/w11/out/i1/bp_unset) on the 10
#   pilot data sets and drv_L01_a_A1_T50_main; 1b: three lib_bp fits made again now against the saved.
# Part 2 (driver_chromosomes): lib_s3 against W1.1's saved lib_bp fits (checks/w11/out/i1/bp_driver).
# Part 3 (B7b): lib_s3 against lib_bp, both fitted now with the step-1 B7b frame.
# Part 4 (every step-3 argument given at its default): lib_s3 against lib_s3 unset.
# identical() on the whole fit object without `diagnostics$seconds` (the estimates, the objectives,
# the chosen history and its profile, the convergence record, the settings) and on predict() with all
# its columns; also the gradient of the stored mode in the rebuilt problem. HPC convergence codes from
# the step-1 records of this study (results/step1/fits/tbd_base/{A0,A1}, tbd_B7b/B7b.A0).
# Writes out/i1.tsv and out/i1.txt.

source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "common.R"))
s3_setup(NULL)
numeric_columns <- function(df) df[vapply(df, is.numeric, logical(1))]
hpc_code <- function(id, record) {
  path <- file.path(s3_study, "results", "step1", "fits", record, paste0(id, ".rds"))
  if (file.exists(path)) as.integer(readRDS(path)$extract$convergence) else NA_integer_
}
w11 <- function(dir, id) readRDS(file.path(s3_study, "checks", "w11", "out", "i1", dir, paste0(id, ".rds")))
lib_of <- function(x) {
  path <- if (!is.null(x$session$karst)) x$session$karst else x$build$path
  basename(dirname(path))
}
compare <- function(id, part, reference, reference_source, candidate, record) {
  a <- reference$fit; b <- candidate$fit
  data.frame(
    part = part, dataset_id = id, reference = reference_source, reference_lib = lib_of(reference),
    candidate_lib = lib_of(candidate), reference_so_md5 = reference$session$karst_so_md5,
    candidate_so_md5 = candidate$session$karst_so_md5,
    states = nrow(a$summary), nodes = nrow(reference$full_prediction),
    convergence_mac = a$diagnostics$convergence, convergence_hpc = hpc_code(id, record),
    history = a$diagnostics$history,
    identical_fit = identical(s3_without_seconds(a), s3_without_seconds(b)),
    identical_prediction = identical(reference$full_prediction, candidate$full_prediction),
    identical_rebuild_gradient = identical(reference$rebuild_gradient, candidate$rebuild_gradient),
    identical_summary = identical(a$summary, b$summary),
    identical_objectives = identical(a$diagnostics[c("objective", "posterior_objective")],
                                     b$diagnostics[c("objective", "posterior_objective")]),
    identical_history = identical(a$diagnostics$history, b$diagnostics$history) &&
      identical(a$diagnostics$history_profile, b$diagnostics$history_profile),
    identical_settings = identical(a$settings, b$settings),
    identical_optimisation = identical(a$diagnostics$optimisation, b$diagnostics$optimisation),
    summary_max_abs = s3_max_abs(numeric_columns(a$summary), numeric_columns(b$summary)),
    prediction_max_abs = s3_max_abs(numeric_columns(reference$full_prediction),
                                    numeric_columns(candidate$full_prediction)),
    stringsAsFactors = FALSE)
}
listed <- function(dir) sub("\\.rds$", "", list.files(file.path(s3_out, "i1", dir), pattern = "\\.rds$"))
rows <- list()
for (id in listed("s3_unset")) {
  rows[[length(rows) + 1L]] <- compare(id, "1 unset", w11("bp_unset", id), "lib_bp, W1.1 2026-12-05",
                                       s3_read("i1", "s3_unset", paste0(id, ".rds")), "tbd_base/A0")
}
for (id in listed("bp_unset")) {
  rows[[length(rows) + 1L]] <- compare(id, "1b lib_bp again", w11("bp_unset", id), "lib_bp, W1.1 2026-12-05",
                                       s3_read("i1", "bp_unset", paste0(id, ".rds")), "tbd_base/A0")
}
for (id in listed("s3_driver")) {
  rows[[length(rows) + 1L]] <- compare(id, "2 driver_chromosomes", w11("bp_driver", id), "lib_bp, W1.1 2026-12-05",
                                       s3_read("i1", "s3_driver", paste0(id, ".rds")), "tbd_base/A1")
}
for (id in intersect(listed("s3_b7b"), listed("bp_b7b"))) {
  rows[[length(rows) + 1L]] <- compare(id, "3 B7b", s3_read("i1", "bp_b7b", paste0(id, ".rds")), "lib_bp, now",
                                       s3_read("i1", "s3_b7b", paste0(id, ".rds")), "tbd_B7b/B7b.A0")
}
for (id in listed("s3_defaults")) {
  rows[[length(rows) + 1L]] <- compare(id, "4 defaults given", s3_read("i1", "s3_unset", paste0(id, ".rds")),
                                       "lib_s3 unset, now", s3_read("i1", "s3_defaults", paste0(id, ".rds")),
                                       "tbd_base/A0")
}
i1 <- do.call(rbind, rows)
utils::write.table(i1, file.path(s3_out, "i1.tsv"), sep = "\t", quote = FALSE, row.names = FALSE, na = "NA")

lines <- c("W3.2 check 2: I1 local, every step-3 option unset (Mac against Mac)",
           sprintf("Compared at %s", format(Sys.time(), "%Y-%m-%d %H:%M:%S")), "")
verdict <- function(part, label, expected_lib) {
  d <- i1[i1$part == part, ]
  ok <- nrow(d) > 0L && all(d$identical_fit, d$identical_prediction, d$identical_rebuild_gradient,
                            d$candidate_lib == expected_lib)
  code1 <- !is.na(d$convergence_hpc) & d$convergence_hpc == 1L
  c(sprintf("%s  %s: %d data sets", if (ok) "PASS" else "FAIL", label, nrow(d)),
    sprintf("    whole fit identical() (without `seconds`): %d of %d; predict() identical(): %d of %d; rebuild gradient identical(): %d of %d",
            sum(d$identical_fit), nrow(d), sum(d$identical_prediction), nrow(d), sum(d$identical_rebuild_gradient), nrow(d)),
    sprintf("    summary, objectives, history and profile, settings, convergence record identical(): %d, %d, %d, %d, %d",
            sum(d$identical_summary), sum(d$identical_objectives), sum(d$identical_history), sum(d$identical_settings),
            sum(d$identical_optimisation)),
    sprintf("    largest absolute difference: summary %.3g, predictions %.3g", max(d$summary_max_abs), max(d$prediction_max_abs)),
    sprintf("    convergence code 1 in the stored HPC fit: %d data sets, all identical: %s; code 1 on the Mac: %d, all identical: %s",
            sum(code1), all(d$identical_fit[code1] & d$identical_prediction[code1]),
            sum(d$convergence_mac == 1L), all(d$identical_fit[d$convergence_mac == 1L])),
    sprintf("    %d to %d states; candidate karst.so md5 %s; reference %s", min(d$states), max(d$states),
            paste(unique(d$candidate_so_md5), collapse = ","), paste(unique(d$reference_so_md5), collapse = ",")),
    "")
}
lines <- c(lines,
           verdict("1 unset", "part 1, every option unset: lib_s3 against lib_bp", "lib_s3"),
           verdict("1b lib_bp again", "part 1b, W1.1's saved lib_bp fits against lib_bp fitted again now", "lib_bp"),
           verdict("2 driver_chromosomes", "part 2, `driver_chromosomes` set: lib_s3 against lib_bp", "lib_s3"),
           verdict("3 B7b", "part 3, B7b (`initial_prior_override`) set: lib_s3 against lib_bp", "lib_s3"),
           verdict("4 defaults given", "part 4, every step-3 argument given at its default: lib_s3 against lib_s3 unset", "lib_s3"))
writeLines(lines, file.path(s3_out, "i1.txt"))
cat(lines, sep = "\n")
options(width = 250)
print(i1[c("part", "dataset_id", "states", "convergence_mac", "convergence_hpc", "history", "identical_fit",
           "identical_prediction", "identical_rebuild_gradient", "summary_max_abs", "prediction_max_abs")], row.names = FALSE)
