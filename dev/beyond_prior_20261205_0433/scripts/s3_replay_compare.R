# Compare step-3 fits with a reference (Mac, after fetching). Modes:
#   Rscript scripts/s3_replay_compare.R step1 <folder>   comparator fits (A0, A1, B7b.A0, B7.A0) of lib_s3 against their STEP-1 records (column step1_output
#                                                        of the task table): I1 for step 3 and the free build check. Compared with identity(): prediction, prediction_e1,
#                                                        every field of extract (the amended I1: trend and residual of `states` are recomputed with one formula,
#                                                        design %*% coefficients, in both records already), args, task key. Left out: seconds, sidecar, forms, fit_seconds.
#   Rscript scripts/s3_replay_compare.R ref <folder> <reference folder>   a Mac dry run against another Mac folder of records (same relative paths): lib_s3 against lib_bp
#   Rscript scripts/s3_replay_compare.R post <folder> [expected.tsv]   the 2% replay: replayed fits against this study's own production fits (same relative path
#                                                        under results/step3/dev on the Mac): the whole record except seconds, sidecar.
# <folder> holds fits/<array>/<config>/<id>.rds (fetched replay/..., or the Mac dry run's out folder). Output <folder>/compare_<mode>.tsv. EVERY EXPECTED FIT
# MUST BE PRESENT: in step1 mode the expected list is every comparator fit in the folder's task table rows `expected.tsv` (task_id, output) when given; a missing
# fit prints FAIL and exits 1. Comparators with code 1 are counted. "Identical" = identical() with no tolerance.
script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
study <- normalizePath(file.path(dirname(script), ".."))
Sys.setenv(BP_STUDY = study)
source(file.path(study, "R", "bp_common.R"))
args <- commandArgs(TRUE); mode <- args[[1L]]; folder <- normalizePath(args[[2L]])
tasks <- utils::read.delim(file.path(study, "results", "step3", "dev", "tasks.tsv"), stringsAsFactors = FALSE, na.strings = "NA", colClasses = c(extra_hex = "character", step1_output = "character"))
fits <- list.files(file.path(folder, "fits"), pattern = "\\.rds$", recursive = TRUE, full.names = TRUE)
fits <- fits[!grepl("\\.prov\\.rds$", fits)]
if (!length(fits)) stop("No fits under ", folder, "/fits", call. = FALSE)
strip <- function(x) { x$seconds <- NULL; x$sidecar <- NULL; x$forms <- NULL; x$seconds_k1d_failed_attempt <- NULL; x$build <- NULL; if (!is.null(x$extract)) x$extract$fit_seconds <- NULL; x }
pieces <- function(new, ref) {
  n <- strip(new); r <- strip(ref); out <- list()
  # step-3 records carry the extra K1d option and the forms; step 1's do not: compare what both hold
  if (mode %in% c("step1", "ref")) {   # the K1d option is an output: leave it and its two entries out
    n$args <- n$args[setdiff(names(n$args), "unseen_range")]
    if (!is.null(n$extract)) { n$extract$settings_small$unseen_range <- NULL; n$extract$diagnostics_extra$unseen_range <- NULL }
    if (mode == "ref") { r$args <- r$args[setdiff(names(r$args), "unseen_range")]   # both sides are step-3 records
      if (!is.null(r$extract)) { r$extract$settings_small$unseen_range <- NULL; r$extract$diagnostics_extra$unseen_range <- NULL } }
  }
  for (f in setdiff(union(names(n), names(r)), c("prediction", "extract", "array", "task"))) out[[f]] <- identical(n[[f]], r[[f]])
  out[["prediction"]] <- identical(n$prediction, r$prediction)
  for (f in union(names(n$extract), names(r$extract))) out[[paste0("extract$", f)]] <- identical(n$extract[[f]], r$extract[[f]])
  out[["task key and seed"]] <- identical(n$task$task_key, r$task$task_key) && identical(n$task$task_seed, r$task$task_seed)
  out
}
rows <- lapply(fits, function(f) {
  rel <- sub(paste0("^", folder, "/"), "", f)
  new <- readRDS(f); np <- readRDS(sub("\\.rds$", ".prov.rds", f))
  t <- tasks[tasks$output == rel, , drop = FALSE]
  ref_file <- if (mode == "ref") file.path(normalizePath(args[[3L]]), rel) else if (mode == "step1") (if (nrow(t) == 1L && nzchar(t$step1_output)) file.path(study, t$step1_output) else NA_character_) else file.path(study, "results", "step3", "dev", rel)
  if (is.na(ref_file) || !file.exists(ref_file)) return(data.frame(file = rel, verdict = "no reference", stringsAsFactors = FALSE))
  ref <- readRDS(ref_file); rp <- readRDS(sub("\\.rds$", ".prov.rds", ref_file))
  p <- pieces(new, ref); ok <- vapply(p, isTRUE, TRUE)
  data.frame(file = rel, dataset_id = new$dataset_id, config = new$config, status_new = new$status, status_ref = ref$status,
             code_new = if (is.null(new$extract)) NA_integer_ else new$extract$convergence, code_ref = if (is.null(ref$extract)) NA_integer_ else ref$extract$convergence,
             cpu_new = np$cpu_model, cpu_ref = if (!is.null(rp$cpu_model)) rp$cpu_model else NA_character_,
             max_abs_diff_fitness = tryCatch(max(abs(new$prediction$fitness - ref$prediction$fitness)), error = function(e) NA_real_),
             max_abs_diff_scales = tryCatch(max(abs(unlist(new$extract$scales) - unlist(ref$extract$scales))), error = function(e) NA_real_),
             verdict = if (all(ok)) "identical" else "DIFFERENT", differs = paste(names(p)[!ok], collapse = "; "), stringsAsFactors = FALSE)
})
cols <- unique(unlist(lapply(rows, names)))
out <- do.call(rbind, lapply(rows, function(r) { for (n in setdiff(cols, names(r))) r[[n]] <- NA; r[cols] }))
out$same_cpu <- out$cpu_new == out$cpu_ref
f_out <- file.path(folder, sprintf("compare_%s.tsv", mode))
if (file.exists(f_out)) stop(f_out, " exists (never overwritten)", call. = FALSE)
utils::write.table(out, f_out, sep = "\t", quote = FALSE, row.names = FALSE, na = "NA")
cat(nrow(out), "fits compared;", sum(out$verdict == "identical", na.rm = TRUE), "identical;", sum(out$verdict == "DIFFERENT", na.rm = TRUE), "different;", sum(out$code_ref %in% 1L, na.rm = TRUE), "with code 1 in the reference\n")
expected <- if (mode != "ref" && length(args) >= 3L) utils::read.delim(args[[3L]], stringsAsFactors = FALSE)[c("task_id", "output")] else NULL
if (!is.null(expected)) {
  missing <- expected[!file.exists(file.path(folder, expected$output)), , drop = FALSE]
  cat("expected fits present:", nrow(expected) - nrow(missing), "of", nrow(expected), "\n")
  if (nrow(missing)) { cat("FAIL: missing", nrow(missing), "\n", paste0("  ", missing$task_id, collapse = "\n"), "\n"); quit(save = "no", status = 1) }
}
cat(toupper(mode), "gate:", if (all(out$verdict == "identical")) "PASS" else "FAIL (a fit differs: see `differs`; a CPU model difference makes it uninformative)", "\n")
