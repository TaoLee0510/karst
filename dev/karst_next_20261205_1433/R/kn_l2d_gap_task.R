# kn_l2d_gap_task.R -- one forecast row of plan L2d-GAP (one data set and member). A new file, in the order of the setup and run protocol of R/kn_l2d_a4n_fc_task.R: boot guard, packages and sources,
# the split guard last, then the run protocol of R/kn_run2_lib.R (a completed result is never overwritten). No simulator, no truth code and no fit is loaded; the engine is kn_e2_engine() untouched.
#   Rscript R/kn_l2d_gap_task.R TABLE TASK
#   Rscript R/kn_l2d_gap_task.R --code-hash
# Environment: KN_L2D_GAP_OUT = <study>/results_hpc/l2d/l2d_gap_<date> (the only write root), R_LIBS holds the pinned library lib_alfak_dev_f93b2d2, KN_SUPERSEDE refused.
# Exit codes: 0 done (a recorded outcome is done), 1 a defect, 3 an input is missing, 4 R ran out of memory, 5 a guard refused a read.
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) the strict guard
suppressPackageStartupMessages(library(digest))                                    # (2) packages and sources
for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_e2_lib.R", "kn_e2_forecast.R", "kn_l2d_gap_lib.R", "kn_l2d_gap_io.R")) source(file.path(KN_STUDY, "R", f))

args <- commandArgs(trailingOnly = TRUE)
code_hash <- kn_run2_sha_text(vapply(file.path(KN_STUDY, kl2g_code_files("fc")), function(f) digest::digest(file = f, algo = "sha256"), ""))
if (identical(args, "--code-hash")) { cat(code_hash, "\n", sep = ""); quit(status = 0L) }
if (length(args) != 2L) stop("usage: kn_l2d_gap_task.R TABLE TASK | --code-hash", call. = FALSE)
task_no <- suppressWarnings(as.integer(args[[2L]]))
if (is.na(task_no)) stop("TASK must be an integer", call. = FALSE)
if (nzchar(Sys.getenv("KN_SUPERSEDE"))) stop("KN_SUPERSEDE is set: a label is never overwritten", call. = FALSE)
suppressPackageStartupMessages(loadNamespace("alfakR"))
.libs <- basename(strsplit(Sys.getenv("R_LIBS", ""), ":", fixed = TRUE)[[1L]])
if (!("lib_alfak_dev_f93b2d2" %in% .libs) || any(grepl("^lib_l2d", .libs))) stop("the pinned engine library lib_alfak_dev_f93b2d2 (and no stage library) must be on R_LIBS", call. = FALSE)
if (!identical(normalizePath(find.package("alfakR")), normalizePath(file.path(KN_STUDY, "lib_alfak_dev_f93b2d2", "alfakR"), mustWork = FALSE)))
  stop("the loaded alfakR is not the one of lib_alfak_dev_f93b2d2: ", find.package("alfakR"), call. = FALSE)

root <- sub("/+$", "", Sys.getenv("KN_L2D_GAP_OUT", ""))
if (!nzchar(root) || !startsWith(root, file.path(KN_STUDY, "results_hpc", "l2d", "")) || !kl2g_label_ok(basename(root)))
  stop("KN_L2D_GAP_OUT must lie below <study>/results_hpc/l2d/ and end in a label l2d_gap_<date>", call. = FALSE)
table_file <- kl2g_abs(args[[1L]], KN_STUDY)

fail <- function(msg, code = 1L) stop(structure(class = c("kn_run2_fail", "error", "condition"), list(message = msg, call = NULL, exit = code)))

main <- function() {
  tab <- kl2g_read_table(table_file)
  row <- tab[tab$task == task_no, , drop = FALSE]
  if (nrow(row) != 1L) fail(sprintf("task %d is not exactly one development row of %s", task_no, basename(table_file)))
  row <- as.list(row)
  member <- row$member
  is_remake <- member %in% names(KL2G$remake)
  if (row$kind != "forecast" || row$purpose != KL2G$purpose_fc || !(is_remake || member %in% KL2G$members)) fail(paste("not a forecast row of L2d-gap:", row$row_id))
  if (row$row_id != kl2g_row_id(row$dataset_id, member) || row$arm != KL2G$arm) fail(paste("the row id or arm is not the row's own:", row$row_id))
  out <- kn_run2_out_file(root, list(kind = "forecast", method = member, rate_id = row$rate_id, row_id = row$row_id))
  if (!startsWith(out, paste0(root, "/forecasts/"))) fail(paste("the result lies outside the label:", out))

  roles <- if (is_remake) KL2G$remake[[member]] else if (member == "Kfill") "K" else c("K", "T", "N")
  src <- kl2g_read_sources(row, roles, KN_STUDY)
  ds <- kl2g_read_counts(row$data_root, KN_STUDY, row$generator, row$dataset_id)
  for (r in names(src)) if (!identical(src[[r]]$data_sha, ds$sha)) kl2g_defect(sprintf("%s: the data set is not the one that record %s was made from", row$row_id, r))
  seed_keys <- kn_run2_fc_seed_keys(row$dataset_id)
  seeds <- kn_run2_seed(seed_keys)
  build <- kn_e2_build_id("alfakR")
  for (r in names(src)) {
    e <- src[[r]]$rec$engine
    if (!is.null(e) && !identical(e$build$build_id, build)) kl2g_defect(sprintf("%s: record %s was made with another engine build", row$row_id, r))
    if (!is.null(e) && !identical(e$test_override, FALSE)) kl2g_defect(sprintf("%s: record %s was made with a test override", row$row_id, r))
  }

  row_md5 <- digest::digest(paste(unlist(row[setdiff(names(row), "task")]), collapse = "|"), algo = "md5", serialize = FALSE)
  inputs <- c(dataset = ds$sha, vapply(src, function(z) z$sha, ""))
  cmp <- c(code_hash = code_hash, row_md5 = row_md5, seed = paste(seeds, collapse = ","), engine_build = build, stats::setNames(inputs, paste0("input_sha256:", names(inputs))))
  info <- rbind(kn_run2_info(row_id = row$row_id, task = task_no, table = basename(table_file), kind = row$kind, purpose = row$purpose, member = member, arm = row$arm,
                             memory_tier = kn_run2_memory_tier(), node = Sys.info()[["nodename"]], R = R.version.string, started = format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z"),
                             slurm_job = Sys.getenv("SLURM_JOB_ID"), slurm_array_job = Sys.getenv("SLURM_ARRAY_JOB_ID"), slurm_array_task = Sys.getenv("SLURM_ARRAY_TASK_ID"), sif_sha256 = Sys.getenv("KN_SIF_SHA256")),
                data.frame(item = paste0("cmp:", names(cmp)), value = kn_run2_clean(cmp), stringsAsFactors = FALSE))
  if (kn_run2_begin(out, info) == "exists") { cat(sprintf("EXISTS, not rerun (record verifies): %s\n", row$row_id)); return(invisible(0L)) }

  t0 <- proc.time()[["elapsed"]]
  parent <- kl2g_parent(ds$counts)
  if (is_remake) {
    R <- src[[roles]]$rec
    res <- kl2g_run_remake(parent, R, KR2$horizons, seeds, seed_keys)
    rec <- kl2g_fc_record(row, member, res, R, seeds, seed_keys, kl2g_sources_table(row, src))
    rec$stored_node <- src[[roles]]$node
  } else {
    res <- kl2g_run_member(member, parent, src$K$rec, src$T$rec, src$N$rec, row$beta_own, KR2$horizons, seeds, seed_keys, label = row$row_id)
    rec <- kl2g_fc_record(row, member, res, src$K$rec, seeds, seed_keys, kl2g_sources_table(row, src))
  }
  secs <- proc.time()[["elapsed"]] - t0
  rec <- c(rec, list(seconds = secs, peak_memory = kn_run2_peak_memory_mb(), memory_tier = kn_run2_memory_tier(), code_hash = code_hash, node = Sys.info()[["nodename"]], truth_read = FALSE))
  kn_run2_atomic_rds(rec, out)
  kn_run2_complete(out, kn_run2_info(status = rec$run_status, message = rec$message, seconds = sprintf("%.3f", secs), peak_memory_mb = sprintf("%.1f", rec$peak_memory),
                                     result_sha256 = kn_run2_sha256(out)))
  cat(sprintf("%s: %s in %.1f s%s\n", row$row_id, rec$run_status, secs, if (nzchar(rec$message)) paste0(" (", rec$message, ")") else ""))
  invisible(0L)
}

r <- tryCatch({ kl2g_guard(KN_STUDY); kn_split_guard_start(); main() }, error = function(e) e)
if (inherits(r, "error")) {
  code <- if (inherits(r, c("kn_sealed_split_read", "kn_sealed_read", "kn_outside_allowed_read"))) KR2$exit_guard else
          if (grepl(KR2$resource_error, conditionMessage(r), ignore.case = TRUE)) KR2$exit_memory else
          if (!is.null(r$exit)) r$exit else 1L
  message("kn_l2d_gap_task: ", if (code == KR2$exit_guard) "GUARD REFUSAL (stop rule of PLAN 13): " else "", conditionMessage(r))
  quit(status = code)
}
