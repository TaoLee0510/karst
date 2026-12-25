# Compare replayed fits with their references (Mac, after the replay's fits and sidecars were fetched from the HPC).
#   Rscript scripts/bp_replay_compare.R i1   <replay folder>   identity check I1 (C3): A0 and A1 of lib_bp, every option unset, against the
#                                                              driver study's HPC production fits (A0: karst_default, A1: karst_known)
#   Rscript scripts/bp_replay_compare.R post <replay folder> [expected.tsv]   the 2% replay: replayed fits against this study's own production fits
#                                                              (same relative path), whole records
#   Rscript scripts/bp_replay_compare.R selftest <result.rds>  the comparison on one of this study's records: against itself (must be
#                                                              identical) and against a copy with one number changed by 1e-9 (must differ)
# <replay folder> holds results/step1/fits/ (BP_DIR/replay/pre/NAME or post/NAME, fetched). Output: <replay folder>/compare_<mode>.tsv.
#
# What is compared (AU-7):
#  * I1: the driver study's records have the older extract, so the comparison uses what both hold, with NOTHING lost that both hold:
#      prediction (karyotype, fitness, fitness_sd, model_sd, shell), extract$states on EVERY column both tables have (the columns this study
#      adds are listed in the output, not compared), extract$coefficients on `estimate` and `se` (the label columns differ by design),
#      and every other extract field both have (convergence, history, objectives, scales, dropped, history_profile, ...).
#  * post / selftest: both records are this study's: the whole record (prediction, prediction_e1, prediction_base, prediction_choose, the whole extract
#      including all `states` columns and the `coefficients` table as stored, args, task key), leaving out only run-dependent fields (seconds, the sidecar
#      copy, the fit's own timing).
# EVERY EXPECTED FIT MUST BE PRESENT (AU-22). Expected: for i1 the 17 rows of results/step1/identity/i1_rows.tsv (their `output` paths from tasks.tsv); for post
# the tasks of results/step1/replay/post_sample.tsv whose array has a replayed fit in the folder, or the `task_id`/`output` rows of [expected.tsv].
# A missing fit (a row skipped by the cap guard is listed in <folder>/replay_skipped.tsv, a killed or failed one has no file) makes the script print
# "FAIL: missing N of M" with the list, write <folder>/compare_<mode>_missing.tsv and exit with status 1; the I1 gate is PASS only if nothing is missing.
# The verdict is "identical" only if `identical()` holds on every compared piece; otherwise the pieces that differ are named in `differs`.
# The CPU models of the two sidecars are reported (a difference of CPU model makes a difference uninformative: condition C1).
script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
study <- normalizePath(file.path(dirname(script), ".."))
Sys.setenv(BP_STUDY = study)
source(file.path(study, "R", "bp_common.R"))
bench <- bp_bench_dir(study)
source(file.path(bench, "Code", "common", "repro.R"))

# strip what depends on the run, not on the fit
bp_cmp_strip <- function(x) {
  x$seconds <- NULL; x$sidecar <- NULL
  if (!is.null(x$extract)) { x$extract$fit_seconds <- NULL }
  x
}
bp_cmp_pieces <- function(new, ref, mode) {
  out <- list()
  pc <- c("karyotype", "fitness", "fitness_sd", "model_sd", "shell")
  out[["prediction"]] <- identical(new$prediction[pc], ref$prediction[pc])
  nx <- new$extract; rx <- ref$extract
  if (is.null(nx) || is.null(rx)) { out[["extract_present"]] <- is.null(nx) == is.null(rx); return(list(identical = out, not_compared = character())) }
  not_compared <- character()
  if (mode == "i1") {
    sc <- intersect(names(nx$states), names(rx$states))
    not_compared <- c(not_compared, paste0("states$", setdiff(names(nx$states), names(rx$states))))
    out[["states(common columns)"]] <- identical(nx$states[sc], rx$states[sc])
    if (!out[["states(common columns)"]]) out[["states: columns that differ"]] <- paste(sc[!vapply(sc, function(c) identical(nx$states[[c]], rx$states[[c]]), TRUE)], collapse = ",")
    out[["coefficients$estimate"]] <- identical(nx$coefficients$estimate, rx$coefficients$estimate)
    out[["coefficients$se"]] <- identical(nx$coefficients$se, rx$coefficients$se)
    other <- setdiff(intersect(names(nx), names(rx)), c("states", "coefficients", "fit_seconds", "extract_version"))
    for (f in other) out[[paste0("extract$", f)]] <- identical(nx[[f]], rx[[f]])
    not_compared <- c(not_compared, paste0("extract$", setdiff(names(nx), names(rx))))
  } else {
    n2 <- bp_cmp_strip(new); r2 <- bp_cmp_strip(ref)
    for (f in setdiff(union(names(n2), names(r2)), c("prediction", "extract"))) out[[f]] <- identical(n2[[f]], r2[[f]])
    for (f in union(names(n2$extract), names(r2$extract))) out[[paste0("extract$", f)]] <- identical(n2$extract[[f]], r2$extract[[f]])
    out[["whole record"]] <- identical(n2, r2)
  }
  list(identical = out, not_compared = not_compared)
}
bp_cmp_verdict <- function(pieces) {
  ok <- vapply(pieces$identical, function(v) if (is.logical(v)) isTRUE(v) else TRUE, TRUE)
  bad <- names(pieces$identical)[!ok]
  list(verdict = if (all(ok)) "identical" else "DIFFERENT", differs = paste(bad, collapse = "; "),
       not_compared = paste(pieces$not_compared, collapse = ","))
}

args <- commandArgs(TRUE)
mode <- args[[1L]]
if (mode == "selftest") {
  f <- normalizePath(args[[2L]]); x <- readRDS(f)
  same <- bp_cmp_verdict(bp_cmp_pieces(x, readRDS(f), "post"))
  y <- x; y$extract$states$relative_fitness[1L] <- y$extract$states$relative_fitness[1L] + 1e-9
  pert <- bp_cmp_verdict(bp_cmp_pieces(y, x, "post"))
  z <- x; z$prediction$fitness[2L] <- z$prediction$fitness[2L] + 1e-9
  pert2 <- bp_cmp_verdict(bp_cmp_pieces(z, x, "post"))
  cat(basename(f), "\n  against itself:                       ", same$verdict, "\n  states$relative_fitness[1] + 1e-9:     ", pert$verdict, "-", pert$differs,
      "\n  prediction$fitness[2] + 1e-9:         ", pert2$verdict, "-", pert2$differs, "\n")
  cat("  same record through the i1 pieces:     ", bp_cmp_verdict(bp_cmp_pieces(x, readRDS(f), "i1"))$verdict, "\n")
  stopifnot(same$verdict == "identical", pert$verdict == "DIFFERENT", pert2$verdict == "DIFFERENT")
  quit(save = "no")
}
folder <- normalizePath(args[[2L]])
drv <- bp_drv_dir(study)
fits <- list.files(file.path(folder, "results", "step1", "fits"), pattern = "\\.rds$", recursive = TRUE, full.names = TRUE)
fits <- fits[!grepl("\\.prov\\.rds$", fits)]
if (!length(fits)) stop("No replayed fits under ", folder, call. = FALSE)
rows <- lapply(fits, function(f) {
  rel <- sub(paste0("^", folder, "/"), "", f)
  new <- readRDS(f); new_prov <- readRDS(sub("\\.rds$", ".prov.rds", f))
  config <- new$config
  if (mode == "i1" && !config %in% c("A0", "A1")) return(data.frame(file = rel, config = config, verdict = "not an I1 configuration", stringsAsFactors = FALSE))
  ref_file <- if (mode == "i1") file.path(drv, "results", "step1", "fits", if (config == "A1") "karst_known" else "karst_default", basename(f)) else file.path(study, rel)
  if (!file.exists(ref_file)) return(data.frame(file = rel, config = config, verdict = "no reference", stringsAsFactors = FALSE))
  ref <- readRDS(ref_file); ref_prov <- readRDS(sub("\\.rds$", ".prov.rds", ref_file))
  v <- bp_cmp_verdict(bp_cmp_pieces(new, ref, mode))
  data.frame(file = rel, dataset_id = new$dataset_id, config = config, status_new = new$status, status_ref = ref$status,
             code_new = if (is.null(new$extract)) NA_integer_ else new$extract$convergence, code_ref = if (is.null(ref$extract)) NA_integer_ else ref$extract$convergence,
             history_new = if (is.null(new$extract)) NA_real_ else new$extract$history, history_ref = if (is.null(ref$extract)) NA_real_ else ref$extract$history,
             cpu_new = new_prov$cpu_model, cpu_ref = ref_prov$cpu_model %||% ref_prov$task_info$cpu,
             verdict = v$verdict, differs = v$differs, not_compared = v$not_compared, stringsAsFactors = FALSE)
})
# ---- every expected fit present? ----------------------------------------------------------------
tasks_all <- utils::read.delim(file.path(study, "results", "step1", "tasks.tsv"), stringsAsFactors = FALSE)
expected <- if (mode == "i1") {
  x <- utils::read.delim(file.path(study, "results", "step1", "identity", "i1_rows.tsv"), stringsAsFactors = FALSE)
  tasks_all[match(x$task_id, tasks_all$task_id), c("task_id", "output")]
} else if (length(args) >= 3L) {
  x <- utils::read.delim(args[[3L]], stringsAsFactors = FALSE)
  if ("output" %in% names(x)) x[c("task_id", "output")[c("task_id", "output") %in% names(x)]] else tasks_all[match(x$task_id, tasks_all$task_id), c("task_id", "output")]
} else {
  x <- utils::read.delim(file.path(study, "results", "step1", "replay", "post_sample.tsv"), stringsAsFactors = FALSE)
  have_arrays <- unique(sub("^results/step1/fits/([^/]+)/.*$", "\\1", sub(paste0("^", folder, "/"), "", fits)))
  x <- x[x$array %in% have_arrays, , drop = FALSE]
  x[c("task_id", "output")]
}
missing <- expected[!file.exists(file.path(folder, expected$output)), , drop = FALSE]
skipped_file <- file.path(folder, "replay_skipped.tsv")
skipped <- if (file.exists(skipped_file)) utils::read.delim(skipped_file, header = FALSE, stringsAsFactors = FALSE) else NULL
if (nrow(missing)) {
  sk_out <- if (!is.null(skipped)) tasks_all$output[match(paste(skipped[[2L]], skipped[[3L]]), paste(tasks_all$table, tasks_all$row))] else character()
  missing$skipped_by_cap_guard <- missing$output %in% sk_out
  utils::write.table(missing, file.path(folder, sprintf("compare_%s_missing.tsv", mode)), sep = "\t", quote = FALSE, row.names = FALSE)
}
cols <- unique(unlist(lapply(rows, names)))
out <- do.call(rbind, lapply(rows, function(r) { for (n in setdiff(cols, names(r))) r[[n]] <- NA; r[cols] }))
out$same_cpu <- out$cpu_new == out$cpu_ref
f_out <- file.path(folder, sprintf("compare_%s.tsv", mode))
if (file.exists(f_out)) stop(f_out, " exists (never overwritten)", call. = FALSE)
utils::write.table(out, f_out, sep = "\t", quote = FALSE, row.names = FALSE, na = "NA")
cat(nrow(out), "fits compared;", sum(out$verdict == "identical", na.rm = TRUE), "identical;", sum(out$verdict == "DIFFERENT", na.rm = TRUE), "different;",
    sum(out$code_ref %in% 1L, na.rm = TRUE), "with code 1 in the reference\n")
cat("expected fits present:", nrow(expected) - nrow(missing), "of", nrow(expected), "\n")
if (!is.null(skipped)) cat("rows skipped by the cap guard (replay_skipped.tsv):", nrow(skipped), "\n")
if (nrow(missing)) cat("FAIL: missing", nrow(missing), "of", nrow(expected), "expected fits:\n", paste0("  ", missing$task_id, collapse = "\n"), "\n")
if (mode == "i1") cat("I1 gate:", if (!nrow(missing) && all(out$verdict == "identical")) "PASS" else if (nrow(missing)) "FAIL (fits missing: see above)" else "FAIL (a fit differs: see `differs`; by condition C3 the patch is not accepted until the cause is found)", "\n")
if (nrow(missing)) quit(save = "no", status = 1)
