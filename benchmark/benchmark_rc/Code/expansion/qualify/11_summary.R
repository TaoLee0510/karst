# Part E, step E2: qualification summary per condition and generator, from the
# landscape metrics (10_landscape_metrics.R; exploration replicates only).
#
#   Rscript expansion/qualify/11_summary.R      (cwd ROUND_HOME)
#
# Reads  BENCH_HOME/Results/expansion/design/conditions.tsv
#        BENCH_HOME/Results/expansion/qualify/landscape/<condition_id>.tsv (all 49)
#        BENCH_HOME/Results/expansion/families/family_targets_4w.tsv
# Writes BENCH_HOME/Results/expansion/qualify/qualification.tsv   per condition x generator:
#          medians (and 10%/90% where useful) of every metric over the 15
#          replicates; the reference one-step sd of the condition's strength;
#          the ratio achieved / reference; structural flags
#        BENCH_HOME/Results/expansion/qualify/verdict.txt
# Structural failures (any one stops part E, stop-and-ask): a missing
# condition or replicate; non-finite founder fitness or one-step effects; a
# founder with fitness <= 0; for A, E, P, T (scaled exactly to the reference)
# a median achieved one-step sd off the reference by more than 1%. Everything
# else (f <= 0 shares, viability, correlations, peaks) is reported, not judged:
# no condition is dropped for it (approved plan section 3).
source(file.path(Sys.getenv("BENCH_HOME"), "Code", "expansion", "lib", "ex_lib.R"))
P <- ex_paths()
q <- P$qualify
cond_file <- file.path(P$design, "conditions.tsv")
targets_file <- file.path(P$families, "family_targets_4w.tsv")
cond <- utils::read.delim(cond_file, stringsAsFactors = FALSE, colClasses = "character")
targets <- utils::read.delim(targets_file)
files <- file.path(q, "landscape", paste0(cond$condition_id, ".tsv"))
missing <- cond$condition_id[!file.exists(files)]
if (length(missing)) stop("metrics missing for: ", paste(missing, collapse = ", "), call. = FALSE)
m <- do.call(rbind, lapply(files, utils::read.delim, stringsAsFactors = FALSE, colClasses = c(level = "character",
                                                                                           strength = "character")))
num <- names(m)[vapply(m, is.numeric, logical(1))]
med <- function(x) stats::median(x, na.rm = TRUE)
rows <- lapply(split(m, list(m$condition_id, m$simulator), drop = TRUE), function(d) {
  cd <- cond[cond$condition_id == d$condition_id[1], ]
  ref_w <- if (nzchar(cd$wavelength)) cd$wavelength else cd$reference_grf_wavelength
  ref_sd <- if (nzchar(ref_w)) targets$one_step_sd[abs(targets$wavelength - as.numeric(ref_w)) < 1e-12] else NA_real_
  out <- data.frame(condition_id = d$condition_id[1], simulator = d$simulator[1], family = cd$family,
                    level = cd$level, strength = cd$strength, n_replicates = nrow(d), stringsAsFactors = FALSE)
  for (v in num) out[[paste0(v, "_median")]] <- med(d[[v]])
  out$one_step_sd_q10 <- stats::quantile(d$one_step_sd, 0.1, na.rm = TRUE, names = FALSE)
  out$one_step_sd_q90 <- stats::quantile(d$one_step_sd, 0.9, na.rm = TRUE, names = FALSE)
  out$reference_one_step_sd <- ref_sd
  out$sd_ratio <- out$one_step_sd_median / ref_sd
  flags <- character(0)
  if (nrow(d) != 15L) flags <- c(flags, sprintf("%d replicates", nrow(d)))
  if (any(!is.finite(d$founder_fitness)) || any(!is.finite(d$one_step_sd))) flags <- c(flags, "non-finite")
  if (any(d$founder_fitness <= 0, na.rm = TRUE)) flags <- c(flags, "founder fitness <= 0")
  if (cd$family %in% c("A", "E", "P", "T") && abs(out$sd_ratio - 1) > 0.01) flags <- c(flags, "one-step sd off reference")
  out$flags <- paste(flags, collapse = "; ")
  out
})
res <- do.call(rbind, rows)
res <- res[order(match(res$condition_id, cond$condition_id), res$simulator), ]
stopifnot(nrow(res) == 2L * nrow(cond))
ex_write_tsv(res, file.path(q, "qualification.tsv"))
ex_prov(file.path(q, "qualification.tsv"), c(cond_file, targets_file, files))
bad <- res[nzchar(res$flags), c("condition_id", "simulator", "flags")]
verdict <- if (nrow(bad)) "FAIL" else "PASS"
writeLines(c(verdict, utils::capture.output(print(bad, row.names = FALSE))), file.path(q, "verdict.txt"))
show <- c("condition_id", "simulator", "founder_fitness_median", "one_step_sd_median", "reference_one_step_sd",
          "viable_1_median", "f_le0_1_median", "f_le0_2_median", "cor_d1_median", "cor_d3_median", "walk_local_peak_median")
print(res[, show], digits = 3, row.names = FALSE)
cat(verdict, "\n")
if (verdict != "PASS") quit(status = 1L)
