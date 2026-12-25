# kn_run2_truth.R -- one truth object per task (step RUN-2, after the D3 audit of D1: findings F2 and F10).
#
#   Rscript R/kn_run2_truth.R TABLE TASK
#     TABLE  tasks_run2_truth.tsv of R/kn_run2_make_tables.R (one row per two-time-point development data set)
#     TASK   its `task` number
#
# Writes, in <KN_RUN2_OUT>/truths/truth/<rate_id>/:
#   <dataset_id>__truth.rds        the truth object (design/RECORD_SPEC.md 3; D1 9.1), with its large-edge summary
#   <dataset_id>__truth.rds.run.tsv  its run record (the protocol of R/kn_run2_lib.R section 6)
#   <dataset_id>__nodes.tsv        the node labels only (one column `karyotype`, sorted): what a fit task reads to predict
# It reads the data set and its population (the landscape object inside it), nothing else. No fit.
# Environment: KN_RUN2_OUT, KN_RUN2_DATASETS, KN_RUN2_POPULATIONS (as R/kn_run2_task.R), RVSIM_LIB (the simulator library).
# Setup order (rule 1): R/kn_task_common.R installs kn_guard first, loads the simulators and installs kn_guard again;
# then the sources; kn_split_guard_start(<task table>) last. Exit codes as R/kn_run2_task.R.
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_task_common.R"))                # (1) kn_guard, simulators, kn_guard again
source(file.path(KN_STUDY, "R", "kn_split_guard.R"))                               # (2) sources (no package is loaded here)
source(file.path(KN_STUDY, "R", "kn_run2_lib.R"))
source(file.path(KN_STUDY, "R", "kn_measures.R"))
source(file.path(KN_STUDY, "R", "kn_run2_truth_lib.R"))
args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 2L) stop("usage: kn_run2_truth.R TABLE TASK", call. = FALSE)
table_file <- if (grepl("^/", args[[1L]])) args[[1L]] else file.path(KN_STUDY, args[[1L]])
task_no <- as.integer(args[[2L]])
truth_files <- file.path(KN_STUDY, "R", c("kn_run2_truth.R", "kn_run2_truth_lib.R", "kn_run2_lib.R", "kn_measures.R", "kn_split_guard.R"))
code_hash <- kn_run2_sha_text(c(kn_code_hash(file.path(KN_STUDY, "R", "kn_run2_truth.R")),     # simulators, landscape code, guards (kn_code_files)
                                vapply(truth_files, function(f) digest::digest(file = f, algo = "sha256"), "")))
tab <- kn_split_guard_start(table_file); kn_run2_assert_guard()                                             # (3) kn_split_guard_start(): LAST setup step
if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)

out_root <- Sys.getenv("KN_RUN2_OUT", file.path(KN_OUT, "run2"))
ds_root <- Sys.getenv("KN_RUN2_DATASETS", file.path(KN_OUT, "datasets"))
pop_root <- Sys.getenv("KN_RUN2_POPULATIONS", file.path(KN_OUT, "populations"))
fail <- function(msg, code, class = "kn_run2_fail") stop(structure(class = unique(c(class, "kn_run2_fail", "error", "condition")), list(message = msg, call = NULL, exit = code)))

main <- function() {
  row <- tab[tab$task == task_no, , drop = FALSE]
  if (nrow(row) != 1L || row$kind != "truth") fail(sprintf("task %d is not exactly one truth row of %s", task_no, basename(table_file)), 1L)
  if (row$n_tp != 2L) fail("a truth object is made for two-time-point data sets only", 1L)
  out <- kn_run2_out_file(out_root, row)
  ds_file <- file.path(ds_root, row$generator, paste0(row$dataset_id, ".rds"))
  pop_file <- file.path(pop_root, row$generator, paste0(row$population_id, ".rds"))
  kn_run2_assert_guard()
  for (f in c(ds_file, pop_file)) if (!file.exists(f) || !file.exists(paste0(f, ".run.tsv"))) fail(paste0("input missing or not completed: ", f), KR2$exit_input_missing, "kn_run2_input_missing")
  cmp <- c(code_hash = code_hash, row_md5 = digest::digest(paste(unlist(row[setdiff(names(row), "task")]), collapse = "|"), algo = "md5", serialize = FALSE),
           `input_sha256:dataset` = kn_run2_sha256(ds_file), `input_sha256:population_record` = kn_run2_sha256(paste0(pop_file, ".run.tsv")))
  info <- rbind(kn_run2_info(row_id = row$row_id, task = task_no, table = basename(table_file), kind = "truth", memory_tier = kn_run2_memory_tier(),
                             node = Sys.info()[["nodename"]], R = R.version.string, started = format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z"),
                             slurm_job = Sys.getenv("SLURM_JOB_ID"), slurm_array_job = Sys.getenv("SLURM_ARRAY_JOB_ID"), slurm_array_task = Sys.getenv("SLURM_ARRAY_TASK_ID"),
                             rvsim_lib = Sys.getenv("RVSIM_LIB")),
                data.frame(item = paste0("cmp:", names(cmp)), value = unname(cmp), stringsAsFactors = FALSE))
  if (kn_run2_begin(out, info) == "exists") { cat(sprintf("EXISTS, not rerun (record verifies): %s\n", row$row_id)); return(invisible(0L)) }
  t0 <- proc.time()[["elapsed"]]
  kn_run2_assert_guard()
  ds <- readRDS(ds_file)
  kn_run2_assert_guard()
  pop <- readRDS(pop_file)
  if (!identical(ds$dataset_id, row$dataset_id) || !identical(pop$row$population_id, row$population_id)) fail("an input file holds another id", 1L)
  status <- "ok"; msg <- ""; truth <- NULL
  if (is.null(ds$counts)) { status <- "error"; msg <- "data set unusable: a training day has no cells" }
  else truth <- kn_run2_truth_object(ds, pop, row)
  rm(pop)
  rec <- list(dataset_id = row$dataset_id, row_id = row$row_id, status = status, message = msg, truth = truth,
              seconds = proc.time()[["elapsed"]] - t0, peak_memory = kn_run2_peak_memory_mb(), memory_tier = kn_run2_memory_tier(), code_hash = code_hash)
  node_file <- file.path(dirname(out), paste0(row$dataset_id, "__nodes.tsv"))
  ex <- character(0)
  if (!is.null(truth)) {
    kn_run2_write_tsv(data.frame(karyotype = sort(truth$nodes$karyotype), stringsAsFactors = FALSE), node_file)
    ex <- paste0(basename(node_file), "=", kn_run2_sha256(node_file))
  }
  kn_run2_atomic_rds(rec, out)
  sm <- if (is.null(truth)) NULL else truth$summary
  fi <- ds$first_invalid_day
  extinct <- !isTRUE(ds$scored_fit) && !(length(fi) == 1L && is.finite(fi) && any(ds$days >= fi))   # DESIGN 11 (kn_dataset_flags): not scored, not truth-invalid
  items <- kn_run2_info(status = status, message = msg, seconds = sprintf("%.3f", rec$seconds), peak_memory_mb = sprintf("%.1f", rec$peak_memory),
                        result_sha256 = kn_run2_sha256(out), extra_outputs = paste(ex, collapse = ";"),
                        scored_fit = isTRUE(ds$scored_fit), extinct = extinct, first_invalid_day = if (length(fi) == 1L) fi else NA)
  if (!is.null(sm)) items <- rbind(items, data.frame(item = paste0("summary:", names(sm)), value = vapply(sm, function(v) as.character(v), ""), stringsAsFactors = FALSE),
                                   kn_run2_info(`summary:truth_valid` = truth$truth_valid))
  kn_run2_complete(out, items)
  cat(sprintf("%s: %s in %.1f s%s\n", row$row_id, status, rec$seconds, if (!is.null(sm)) sprintf(" (%d nodes, %d partners, %d large edges)", sm$n_nodes, sm$n_partners, sm$n_large_all) else ""))
  invisible(0L)
}

r <- tryCatch(main(), error = function(e) e)
if (inherits(r, "error")) {
  code <- if (inherits(r, c("kn_sealed_split_read", "kn_sealed_read", "kn_outside_allowed_read"))) KR2$exit_guard else
          if (grepl(KR2$resource_error, conditionMessage(r), ignore.case = TRUE)) KR2$exit_memory else
          if (!is.null(r$exit)) r$exit else 1L
  message("kn_run2_truth: ", if (code == KR2$exit_guard) "GUARD REFUSAL (stop rule of PLAN 13): " else "", conditionMessage(r))
  quit(status = code)
}
