# W1.4a B7b diagnostic (exploratory, Mac fits, not a result): one fit of one TB-D data set.
#
#   Rscript checks/b7b_diag/diag_fit.R <dataset_id> <variant>
#
#   variant  A0       the planned A0 task (row of results/step1/tasks.tsv, config "A0")
#            B7       the planned B7.A0 task (added after the first 21 fits, for three comparisons)
#            B7b      the planned B7b.A0 task (config "B7b.A0"): W1.2's runner bp_karst_fit(), frame rebuilt
#                     and checked against the table's hash
#            B7b_sd3  probe: the same frame, except that every listed state absent from the true t0
#                     population that has cells at the second time point gets sd 3 in place of 1;
#                     otherwise the same arguments and the same runner (the frame passed as an argument)
#
# Saves checks/b7b_diag/out/<variant>/<dataset_id>.rds: W1.2's result list with the whole fit (keep_fit).
script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
study <- normalizePath(file.path(dirname(script), "..", ".."))
Sys.setenv(BP_STUDY = study)
a <- commandArgs(TRUE); id <- a[[1L]]; variant <- a[[2L]]
stopifnot(variant %in% c("A0", "B7", "B7b", "B7b_sd3"))
source(file.path(study, "R", "bp_common.R"))
source(file.path(study, "R", "bp_task.R"))
bp_task_threads()
lib <- bp_task_set_library(study)
bench <- bp_task_load(study)
stopifnot(startsWith(find.package("karst"), lib))
config <- switch(variant, A0 = "A0", B7 = "B7.A0", "B7b.A0")
if (variant != "B7") {
  tasks <- utils::read.delim(file.path(study, "results/step1/tasks.tsv"), stringsAsFactors = FALSE, check.names = FALSE, na.strings = "NA")
  task <- tasks[tasks$dataset_id == id & tasks$config == config, , drop = FALSE]
  stopifnot(nrow(task) == 1L)
  input <- bp_task_input(task, study)
  stopifnot(identical(bp_sha256(input), task$sha256))
  dataset <- readRDS(input)
} else {
  # B7 (added at 15:26, while W1.2 rebuilt the task table for the oracle-file change): the arguments from W1.2's
  # bp_config_args("B7.A0"), the frame from W1.2's Mac-written oracle file (checked identical to bp_b7_frame()),
  # passed as an argument; the runner is the same.
  fr <- utils::read.delim(file.path(study, "results/step1/frame/tbd.tsv"), stringsAsFactors = FALSE)
  fr <- fr[fr$dataset_id == id, ]
  dataset <- readRDS(file.path(bp_drv_dir(study), fr$source_file))
  stopifnot(identical(bp_sha256(file.path(bp_drv_dir(study), fr$source_file)), fr$sha256))
  a <- bp_config_args("B7.A0", dataset)
  frame <- readRDS(file.path(study, "results/step1/frame/oracle", paste0(id, "__b7.rds")))
  stopifnot(identical(frame, bp_b7_frame(dataset)), a$oracle == "b7")
  args <- a$args; args$initial_prior_override <- frame
  task <- data.frame(task_id = paste("diag", id, "B7.A0", sep = "|"), dataset_id = id, config = "B7.A0", variant = "B7",
                     oracle = NA_character_, oracle_sha256 = "", args_hex = bp_args_pack(args),
                     task_key = paste("diag", id, "B7.A0", sep = "|"), stringsAsFactors = FALSE)
}
if (variant == "B7b_sd3") {
  frame <- bp_b7b_frame(dataset, task$oracle_param)
  stopifnot(identical(bp_sha256_object(frame), task$oracle_sha256))   # the planned frame
  counts <- dataset$counts
  present <- names(dataset$truth$frequency_t0)[dataset$truth$frequency_t0 > 0]
  seen_t1 <- rownames(counts)[counts[, 2L] > 0]
  change <- !frame$karyotype %in% present & frame$karyotype %in% seen_t1
  frame$sd[change] <- 3
  cat("B7b_sd3: sd 3 for", sum(change), "absent states with t1 cells\n")
  args <- bp_args_unpack(task$args_hex)
  args$initial_prior_override <- frame
  task$args_hex <- bp_args_pack(args)
  task$oracle <- NA_character_
  task$oracle_sha256 <- ""
  task$task_key <- paste0(task$task_key, "|probe_sd3")
}
cat("data set", id, "variant", variant, "config", config, "lib", lib, "\n")
result <- bp_karst_fit(dataset, task, keep_fit = TRUE)
result$diag <- list(variant = variant, dataset_id = id, written = format(Sys.time(), "%Y-%m-%d %H:%M:%S"),
                    so_md5 = unname(tools::md5sum(file.path(lib, "karst", "libs", "karst.so"))))
cat(id, variant, result$status, round(result$seconds, 1), "s;", result$detail, "\n")
out <- file.path(study, "checks", "b7b_diag", "out", variant, paste0(id, ".rds"))
dir.create(dirname(out), recursive = TRUE, showWarnings = FALSE)
saveRDS(result, out)
