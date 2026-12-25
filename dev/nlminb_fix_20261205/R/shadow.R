# Shadow copies of the own round for the summary step (PLAN.md Evaluation 3):
# shadow_<V>/ is a tree of links to the round's files (made by hpc/summary.sh
# with cp -as), in which this script replaces, for variant V (A or B), the
# metrics files (substituted/ from R/score.R) and the fit records of the failed
# fits (their predictions replaced by V's; everything else kept). A fit whose
# variant V run threw an error keeps the round's record (O), as R/score.R keeps
# O's metrics rows for it.
# Rscript R/shadow.R V [results dir]   (on the HPC)
args <- commandArgs(TRUE)
variant <- args[[1L]]
results_dir <- if (length(args) >= 2L) args[[2L]] else "results_own"
brc <- Sys.getenv("BRC")
round <- file.path(brc, "Results/rc/part2_own/round_6ae2a24")
shadow <- file.path(getwd(), paste0("shadow_", variant))
stopifnot(dir.exists(shadow), variant %in% c("A", "B"))
replace_file <- function(path, write) {
  if (file.exists(path) || nzchar(Sys.readlink(path))) unlink(path)
  write(path)
}
replace_file(file.path(shadow, "metrics_heldout.csv"),
             function(p) file.copy(file.path("substituted", paste0("metrics_near_", variant, ".csv")), p))
replace_file(file.path(shadow, "sweeps/far/metrics_far_heldout.csv"),
             function(p) file.copy(file.path("substituted", paste0("metrics_far_", variant, ".csv")), p))
results <- Filter(function(r) is.null(r$error) && isTRUE(r$failed),
                  lapply(list.files(results_dir, pattern = "\\.rds$", full.names = TRUE), readRDS))
swap <- function(record, prediction) {
  at <- match(record$prediction$karyotype, prediction$karyotype)
  stopifnot(!anyNA(at))
  for (cl in intersect(c("fitness", "fitness_sd", "model_sd"), names(record$prediction))) {
    record$prediction[[cl]] <- prediction[[cl]][at]
  }
  record
}
n <- 0L
kept <- character(0)
for (r in results) {
  v <- r[[variant]]
  if (is.null(v)) stop("variant ", variant, " missing for ", r$id)
  if (!is.null(v$error)) { kept <- c(kept, r$id); next }
  key <- paste0(r$row$dataset_id, "__", r$row$method, ".rds")
  record <- readRDS(file.path(round, "fits", key))
  replace_file(file.path(shadow, "fits", key), function(p) saveRDS(swap(record, v$predictions$near), p))
  far_file <- file.path(round, "sweeps/far/fits", key)
  if (file.exists(far_file) && !is.null(v$predictions$far)) {
    replace_file(file.path(shadow, "sweeps/far/fits", key), function(p) saveRDS(swap(readRDS(far_file), v$predictions$far), p))
  }
  n <- n + 1L
}
cat("shadow", variant, ": replaced", n, "fit records and both metrics files\n")
if (length(kept)) cat("  kept the round's record (variant", variant, "threw an error):", kept, sep = "\n    ")
