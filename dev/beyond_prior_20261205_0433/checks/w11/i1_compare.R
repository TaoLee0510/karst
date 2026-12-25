# W1.1 check 2 (I1 local): the comparisons, from the saved fits. Loads no
# karst.
#
#   Rscript checks/w11/i1_compare.R
#
# Part 1 (all options unset): lib_bp against lib_base on the 10 pilot data
#   sets. The lib_base fits are the ones the driver study's gate I1 saved on
#   this Mac on 2026-12-04; three of them were fitted again today.
# Part 2 (`driver_chromosomes` set): lib_bp against lib_known on 10 driver
#   data sets: the 5 pilot ones (lib_known fits saved by the driver study) and
#   5 more (lib_known fitted today).
# identical() on the whole fit object without `diagnostics$seconds` (so on the
# estimates, the objectives, the chosen history and its profile, the
# convergence record, the settings) and on predict() with all its columns.
# Writes out/i1.tsv and out/i1.txt.

source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "common.R"))
bp_setup(NULL)
drv_saved <- file.path(bp_drv, "checks", "out", "w11")
numeric_columns <- function(df) df[vapply(df, is.numeric, logical(1))]
hpc_code <- function(id, type) {
  path <- file.path(bp_drv, "results", "step1", "fits", type, paste0(id, ".rds"))
  if (file.exists(path)) readRDS(path)$extract$convergence else NA_integer_
}

compare <- function(id, part, reference, reference_source, candidate, hpc_type) {
  a <- reference$fit; b <- candidate$fit
  data.frame(
    part = part, dataset_id = id, reference = reference_source,
    reference_lib = basename(dirname(reference$build$path)), candidate_lib = basename(dirname(candidate$build$path)),
    states = nrow(a$summary), nodes = nrow(reference$full_prediction),
    convergence_mac = a$diagnostics$convergence, convergence_hpc = hpc_code(id, hpc_type),
    history = a$diagnostics$history,
    identical_fit = identical(bp_without_seconds(a), bp_without_seconds(b)),
    identical_prediction = identical(reference$full_prediction, candidate$full_prediction),
    identical_summary = identical(a$summary, b$summary),
    identical_objectives = identical(a$diagnostics[c("objective", "posterior_objective")],
                                     b$diagnostics[c("objective", "posterior_objective")]),
    identical_history = identical(a$diagnostics$history, b$diagnostics$history) &&
      identical(a$diagnostics$history_profile, b$diagnostics$history_profile),
    identical_settings = identical(a$settings, b$settings),
    identical_optimisation = identical(a$diagnostics$optimisation, b$diagnostics$optimisation),
    same_task = identical(reference$task, candidate$task),
    summary_max_abs = bp_max_abs(numeric_columns(a$summary), numeric_columns(b$summary)),
    scales_max_abs = bp_max_abs(a$trend$scales, b$trend$scales),
    coefficients_max_abs = bp_max_abs(a$trend$coefficients, b$trend$coefficients),
    covariance_max_abs = bp_max_abs(a$trend$covariance, b$trend$covariance),
    prediction_max_abs = bp_max_abs(numeric_columns(reference$full_prediction),
                                    numeric_columns(candidate$full_prediction)),
    stringsAsFactors = FALSE)
}
# The driver study's saved result in the shape of this study's.
saved <- function(dir, id) {
  s <- readRDS(file.path(drv_saved, dir, paste0(id, ".rds")))
  list(fit = s$wrapper$fit, full_prediction = s$full_prediction, task = s$wrapper$task, build = s$wrapper$build,
       saved_at = s$session$time)
}

pilot <- readLines(file.path(bp_drv, "results", "pilot", "datasets.txt"))
rows <- list()
for (id in pilot) {
  if (!bp_have("i1", "bp_unset", paste0(id, ".rds"))) next
  rows[[length(rows) + 1L]] <- compare(id, "1 unset", saved("base_unset", id), "lib_base, saved 2026-12-04",
                                       bp_read("i1", "bp_unset", paste0(id, ".rds")), "karst_default")
}
# The saved lib_base fits against lib_base fitted again today.
for (id in pilot) {
  if (!bp_have("i1", "base_unset", paste0(id, ".rds"))) next
  rows[[length(rows) + 1L]] <- compare(id, "1b base again", saved("base_unset", id), "lib_base, saved 2026-12-04",
                                       bp_read("i1", "base_unset", paste0(id, ".rds")), "karst_default")
}
# Data sets outside the pilot ten, fitted today with both builds (G0's third
# example for condition C3, drv_L01_a_A1_T50_main).
more <- setdiff(sub("\\.rds$", "", list.files(file.path(bp_out, "i1", "base_unset"), pattern = "\\.rds$")), pilot)
for (id in more) {
  if (!bp_have("i1", "bp_unset", paste0(id, ".rds"))) next
  rows[[length(rows) + 1L]] <- compare(id, "1c unset, one more", bp_read("i1", "base_unset", paste0(id, ".rds")),
                                       "lib_base, fitted today", bp_read("i1", "bp_unset", paste0(id, ".rds")),
                                       "karst_default")
}
driver_ids <- sub("\\.rds$", "", list.files(file.path(bp_out, "i1", "bp_driver"), pattern = "\\.rds$"))
for (id in driver_ids) {
  today <- bp_have("i1", "known_driver", paste0(id, ".rds"))
  if (!today && !file.exists(file.path(drv_saved, "known_set", paste0(id, ".rds")))) next
  reference <- if (today) bp_read("i1", "known_driver", paste0(id, ".rds")) else saved("known_set", id)
  rows[[length(rows) + 1L]] <- compare(id, "2 driver_chromosomes", reference,
                                       if (today) "lib_known, fitted today" else "lib_known, saved 2026-12-04",
                                       bp_read("i1", "bp_driver", paste0(id, ".rds")), "karst_known")
}
i1 <- do.call(rbind, rows)
utils::write.table(i1, file.path(bp_out, "i1.tsv"), sep = "\t", quote = FALSE, row.names = FALSE, na = "NA")

lines <- c("W1.1 check 2: I1 local, every option of the beyond-prior study unset (Mac against Mac)",
           sprintf("Compared at %s", format(Sys.time(), "%Y-%m-%d %H:%M:%S")), "")
verdict <- function(part, label, expected_lib) {
  d <- i1[i1$part == part, ]
  ok <- nrow(d) > 0L && all(d$identical_fit, d$identical_prediction, d$candidate_lib == expected_lib)
  code1 <- d$convergence_hpc == 1L
  c(sprintf("%s  %s: %d data sets", if (ok) "PASS" else "FAIL", label, nrow(d)),
    sprintf("    whole fit object identical() (without `seconds`): %d of %d; predict() on the scored karyotypes identical(): %d of %d",
            sum(d$identical_fit), nrow(d), sum(d$identical_prediction), nrow(d)),
    sprintf("    summary, objectives, history and profile, settings, convergence record identical(): %d, %d, %d, %d, %d",
            sum(d$identical_summary), sum(d$identical_objectives), sum(d$identical_history), sum(d$identical_settings),
            sum(d$identical_optimisation)),
    sprintf("    largest absolute difference: summary %.3g, scales %.3g, coefficients %.3g, covariance %.3g, predictions %.3g",
            max(d$summary_max_abs), max(d$scales_max_abs), max(d$coefficients_max_abs), max(d$covariance_max_abs),
            max(d$prediction_max_abs)),
    sprintf("    convergence code 1 in the stored HPC fit: %d data sets, all identical: %s; code 1 on the Mac: %d, all identical: %s",
            sum(code1, na.rm = TRUE), all(d$identical_fit[which(code1)] & d$identical_prediction[which(code1)]),
            sum(d$convergence_mac == 1L), all(d$identical_fit[d$convergence_mac == 1L])),
    sprintf("    %d to %d states, %d to %d scored karyotypes; reference fits: %s", min(d$states), max(d$states),
            min(d$nodes), max(d$nodes), paste(sprintf("%d %s", table(d$reference), names(table(d$reference))), collapse = "; ")),
    "")
}
lines <- c(lines,
           verdict("1 unset", "part 1, options unset: lib_bp against lib_base", "lib_bp"),
           verdict("1b base again", "part 1b, the saved lib_base fits against lib_base fitted again today", "lib_base"),
           if (any(i1$part == "1c unset, one more")) {
             verdict("1c unset, one more", "part 1c, options unset, a data set outside the pilot ten: lib_bp against lib_base", "lib_bp")
           },
           verdict("2 driver_chromosomes", "part 2, `driver_chromosomes` set: lib_bp against lib_known", "lib_bp"))
writeLines(lines, file.path(bp_out, "i1.txt"))
cat(lines, sep = "\n")
options(width = 250)
print(i1[c("part", "dataset_id", "states", "convergence_mac", "convergence_hpc", "history", "identical_fit",
           "identical_prediction", "summary_max_abs", "prediction_max_abs")], row.names = FALSE)
