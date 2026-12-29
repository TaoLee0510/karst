# kn_ua_s1_task.R -- one forecast row of line UA, step 1.2s (Ng0, Nmapg0, Kedge, or the remake Nre of the stored neutral forecast). A new file, in the order of the setup and run protocol of
# R/kn_l2d_gap_task.R: boot guard, hash check, packages and sources, the split guard last, then the run protocol of R/kn_run2_lib.R (a completed result is never overwritten). No simulator, no truth
# code, no truth object and no fit is loaded; the engine is kn_e2_engine() untouched.
#   Rscript R/kn_ua_s1_task.R TABLE TASK
#   Rscript R/kn_ua_s1_task.R --code-hash
# Environment: KN_UA_S1_OUT = <study>/results_hpc/ua/ua_s1_<date> (the only write root), R_LIBS holds the pinned library lib_alfak_dev_f93b2d2, KN_SUPERSEDE refused.
# Exit codes: 0 done (a recorded outcome is done), 1 a defect, 3 an input is missing, 4 R ran out of memory, 5 a guard refused a read.
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
suppressPackageStartupMessages(library(digest))
for (f in c("kn_ua_s1_lib.R", "kn_ua_s1_io.R")) source(file.path(KN_STUDY, "R", f))
kus_check_gap(KN_STUDY, kus_deps("fc"), KUS$gap_list, KUS$gap_list_sha256)
for (f in setdiff(kus_deps("fc"), c("R/kn_boot_guard.R", "R/kn_guard.R", "R/kn_l1e_fc_lib.R"))) source(file.path(KN_STUDY, f))

args <- commandArgs(trailingOnly = TRUE)
code_hash <- kus_hash_files(KN_STUDY, kus_code_files("fc"))
if (identical(args, "--code-hash")) { cat(code_hash, "\n", sep = ""); quit(status = 0L) }
if (length(args) != 2L) stop("usage: kn_ua_s1_task.R TABLE TASK | --code-hash", call. = FALSE)
task_no <- suppressWarnings(as.integer(args[[2L]]))
if (is.na(task_no)) stop("TASK must be an integer", call. = FALSE)
if (nzchar(Sys.getenv("KN_SUPERSEDE"))) stop("KN_SUPERSEDE is set: a label is never overwritten", call. = FALSE)
suppressPackageStartupMessages(loadNamespace("alfakR"))
.libs <- basename(strsplit(Sys.getenv("R_LIBS", ""), ":", fixed = TRUE)[[1L]])
if (!("lib_alfak_dev_f93b2d2" %in% .libs) || any(grepl("^lib_l2d", .libs))) stop("the pinned engine library lib_alfak_dev_f93b2d2 (and no stage library) must be on R_LIBS", call. = FALSE)
if (!identical(normalizePath(find.package("alfakR")), normalizePath(file.path(KN_STUDY, "lib_alfak_dev_f93b2d2", "alfakR"), mustWork = FALSE)))
  stop("the loaded alfakR is not the one of lib_alfak_dev_f93b2d2: ", find.package("alfakR"), call. = FALSE)

root <- sub("/+$", "", Sys.getenv("KN_UA_S1_OUT", ""))
if (!nzchar(root) || !startsWith(root, file.path(KN_STUDY, "results_hpc", "ua", "")) || !kus_label_ok(basename(root)))
  stop("KN_UA_S1_OUT must lie below <study>/results_hpc/ua/ and end in a label ua_s1_<date>", call. = FALSE)
table_file <- kl2g_abs(args[[1L]], KN_STUDY)

fail <- function(msg, code = 1L) stop(structure(class = c("kn_run2_fail", "error", "condition"), list(message = msg, call = NULL, exit = code)))

main <- function() {
  tab <- kl2g_read_table(table_file)
  row <- tab[tab$task == task_no, , drop = FALSE]
  if (nrow(row) != 1L) fail(sprintf("task %d is not exactly one development row of %s", task_no, basename(table_file)))
  row <- as.list(row)
  member <- row$member
  is_remake <- identical(member, KUS$remake)
  if (row$kind != "forecast" || row$purpose != KUS$purpose_fc || !(is_remake || member %in% KUS$members)) fail(paste("not a forecast row of UA stage 1:", row$row_id))
  if (row$row_id != kus_row_id(row$dataset_id, member) || row$arm != KL2G$arm) fail(paste("the row id or arm is not the row's own:", row$row_id))
  out <- kus_fc_file(root, member, row$rate_id, row$dataset_id)
  if (!startsWith(out, paste0(root, "/forecasts/"))) fail(paste("the result lies outside the label:", out))

  roles <- if (is_remake) "N" else if (member == "Kedge") "K" else c("K", "N")
  src <- kl2g_read_sources(row, roles, KN_STUDY)
  ds <- kl2g_read_counts(row$data_root, KN_STUDY, row$generator, row$dataset_id)
  for (r in names(src)) if (!identical(src[[r]]$data_sha, ds$sha)) kus_defect(sprintf("%s: the data set is not the one that record %s was made from", row$row_id, r))
  seed_keys <- kn_run2_fc_seed_keys(row$dataset_id)
  seeds <- kn_run2_seed(seed_keys)
  build <- kn_e2_build_id("alfakR")
  for (r in names(src)) kus_check_source_engine(src[[r]]$rec, row$dataset_id, row$beta_own, build, paste(row$row_id, "record", r))
  sources <- data.frame(role = roles, row_id = unname(c(K = row$k_id, N = row$n_id)[roles]), sha256 = vapply(src, function(z) z$sha, ""), stringsAsFactors = FALSE)
  rownames(sources) <- NULL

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
    R <- src$N$rec
    res <- kl2g_run_remake(parent, R, KR2$horizons, seeds, seed_keys)
    rec <- kus_fc_record(row, member, res, R, seeds, seed_keys, sources)
    rec$stored_node <- src$N$node
  } else {
    res <- kus_run_member(member, parent, src$K$rec, N = src$N$rec, counts = if (member == "Kedge") ds$counts else NULL, beta_own = row$beta_own, horizons = KR2$horizons,
                          seeds = seeds, seed_keys = seed_keys, label = row$row_id)
    rec <- kus_fc_record(row, member, res, src$K$rec, seeds, seed_keys, sources)
  }
  secs <- proc.time()[["elapsed"]] - t0
  rec <- c(rec, list(seconds = secs, peak_memory = kn_run2_peak_memory_mb(), memory_tier = kn_run2_memory_tier(), code_hash = code_hash, node = Sys.info()[["nodename"]], truth_read = FALSE))
  kn_run2_atomic_rds(rec, out)
  kn_run2_complete(out, kn_run2_info(status = rec$run_status, message = rec$message, seconds = sprintf("%.3f", secs), peak_memory_mb = sprintf("%.1f", rec$peak_memory),
                                     result_sha256 = kn_run2_sha256(out)))
  cat(sprintf("%s: %s in %.1f s%s\n", row$row_id, rec$run_status, secs, if (nzchar(rec$message)) paste0(" (", rec$message, ")") else ""))
  invisible(0L)
}

r <- tryCatch({ kl2g_guard(KN_STUDY); kn_split_guard_start(); kus_guard_on(); main() }, error = function(e) e)
if (inherits(r, "error")) {
  code <- if (inherits(r, c("kn_sealed_split_read", "kn_sealed_read", "kn_outside_allowed_read"))) KR2$exit_guard else
          if (grepl(KR2$resource_error, conditionMessage(r), ignore.case = TRUE)) KR2$exit_memory else
          if (!is.null(r$exit)) r$exit else 1L
  message("kn_ua_s1_task: ", if (code == KR2$exit_guard) "GUARD REFUSAL (stop rule of PLAN 13): " else "", conditionMessage(r))
  quit(status = code)
}
