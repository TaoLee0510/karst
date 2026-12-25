# kn_l2d_m1_truth_task_Ver2.R (fix round L2D_M1.7_fix; the old file is unchanged: the rvsim library is recorded by its folder name, not its path) -- one truth object per data set of stage M1 (step M1.6; design/D2d_RATE_M1_r2.md, sha256
# efaa61a24e1906a48a89fdd30aa8bb816521db1933a05700bbee714e0e38568c, sections 3.6 T-1 to T-4, 4.3, 6 gate 6; the file name was approved by Tao at S-M0).
# New file after R/kn_run2_truth.R.
#
#   Rscript R/kn_l2d_m1_truth_task_Ver2.R TABLE TASK
#
#   TABLE  l2d_m1_datasets.tsv (R/kn_l2d_m1_tables_Ver2.R), one truth object per data-set row; TASK = its `dataset_task` number.
#   Output <root>/<generator>/<dataset_id>__truth.rds, <dataset_id>__truth.rds.run.tsv and <dataset_id>__nodes.tsv (the node labels, as R/kn_run2_truth.R).
#          root = KN_L2D_M1_TRUTH, else <KN_OUT>/l2d_m1_truths. Inputs: the data set <KN_L2D_M1_DATASETS, else <KN_OUT>/l2d_m1_datasets>/<generator>/ and its
#          population <KN_L2D_M1_POPULATIONS, else <KN_OUT>/l2d_m1_populations>/<generator>/.
#
# The truth object is made by kn_run2_truth_object() of R/kn_run2_truth_lib.R, UNCHANGED (note T-1, T-3): its field `rate` is log(1 + dt f b) / dt with b = 1
# (ABM-Karst) or b = 1 - beta (ABM-alfak), beta the population's mean rate (T-2: the population row's `beta` is the mean rate, the object stores it as `beta_own`).
# No term uses the rate per copy of a chromosome. This file then ADDS, after the call: rate_rule_own (the rule id; the name in rate_rule_own_name), beta_own_chr
# (the 22 rates as given to the simulator; checked equal to beta * w of the rule from the frozen table), weights_sha256 and lengths_sha256 (note 4.3).
# Setup order (rule 1): R/kn_task_common.R; the sources; kn_split_guard_start(<task table>) LAST. Exit codes as R/kn_run2_truth.R.

if (nzchar(Sys.getenv("KN_STUDY")) && !exists("kn_l2d_m1_population_id", mode = "function")) source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_l2d_m1_tables_Ver2.R"))

# The truth object of one data set, with the fields of note 4.3. ds, pop: the data set and its population as the tasks wrote them; row: the data-set row.
kn_l2d_m1_truth_build <- function(ds, pop, row) {
  if (!kn_l2d_m1_has_rule_pop(pop)) stop("the population was made without a rule: it has no rates per chromosome to record", call. = FALSE)
  rule <- as.character(pop$rule_id)
  if (!identical(rule, as.character(row$rule_id))) stop("the population's rule is not the data-set row's rule", call. = FALSE)
  w <- kn_l2d_rate_weights(rule)
  truth <- kn_run2_truth_object(ds, pop, row)                                          # unchanged (T-3)
  beta <- truth$beta_own
  if (!isTRUE(abs(beta - kt_beta(row$rate_id)) <= 1e-12 * beta)) stop("T-2: beta_own is not the mean rate of the rate id", call. = FALSE)
  bchr <- kn_l2d_beta_chr(beta, w)
  if (!kn_l2d_m1_same(as.numeric(pop$beta_chr), bchr)) stop("the 22 rates recorded with the population are not beta * w of its rule", call. = FALSE)
  if (!isTRUE(abs(mean(pop$beta_chr) - beta) <= 1e-14 * beta)) stop("the mean of the 22 recorded rates is not beta_own", call. = FALSE)
  if (!identical(pop$weights_sha256, KL2DR$tables$weights_sha256) || !identical(pop$lengths_sha256, KL2DR$tables$lengths_sha256))
    stop("the population holds other table hashes than the frozen tables'", call. = FALSE)
  truth$rate_rule_own <- rule
  truth$rate_rule_own_name <- as.character(pop$rate_rule)
  truth$beta_own_chr <- as.numeric(pop$beta_chr)
  truth$weights_sha256 <- pop$weights_sha256
  truth$lengths_sha256 <- pop$lengths_sha256
  truth
}
kn_l2d_m1_has_rule_pop <- function(pop) !is.null(pop$rule_id) && length(pop$rule_id) == 1L && !is.na(pop$rule_id) && !is.null(pop$beta_chr) && length(pop$beta_chr) == 22L

# ---- the script ----------------------------------------------------------------------------------------------------------------------------
if (sys.nframe() == 0L) {
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
  source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_task_common.R"))                        # (1) kn_guard, simulators, kn_guard again
  source(file.path(KN_STUDY, "R", "kn_split_guard.R"))                                       # (2) sources (no package is loaded here)
  source(file.path(KN_STUDY, "R", "kn_l2d_m1_tables_Ver2.R"))
  source(file.path(KN_STUDY, "R", "kn_measures.R"))
  args <- commandArgs(trailingOnly = TRUE)
  if (length(args) != 2L) stop("usage: kn_l2d_m1_truth_task_Ver2.R TABLE TASK", call. = FALSE)
  table_file <- if (grepl("^/", args[[1L]])) args[[1L]] else file.path(KN_STUDY, args[[1L]])
  task_no <- as.integer(args[[2L]])
  truth_files <- file.path(KN_STUDY, "R", c("kn_l2d_m1_truth_task_Ver2.R", "kn_l2d_m1_tables_Ver2.R", "kn_l2d_rate_plugins_Ver2.R", "kn_run2_truth_lib.R", "kn_run2_lib.R", "kn_measures.R", "kn_split_guard.R"))
  code_hash <- kn_run2_sha_text(c(kn_code_hash(file.path(KN_STUDY, "R", "kn_l2d_m1_truth_task_Ver2.R")),
                                  vapply(truth_files, function(f) digest::digest(file = f, algo = "sha256"), "")))
  tab <- kn_split_guard_start(table_file); kn_run2_assert_guard()                            # (3) kn_split_guard_start(): LAST setup step
  if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)
  out_root <- Sys.getenv("KN_L2D_M1_TRUTH", file.path(KN_OUT, "l2d_m1_truths"))
  ds_root <- Sys.getenv("KN_L2D_M1_DATASETS", file.path(KN_OUT, "l2d_m1_datasets"))
  pop_root <- Sys.getenv("KN_L2D_M1_POPULATIONS", file.path(KN_OUT, "l2d_m1_populations"))
  fail <- function(msg, code, class = "kn_run2_fail") stop(structure(class = unique(c(class, "kn_run2_fail", "error", "condition")), list(message = msg, call = NULL, exit = code)))

  main <- function() {
    row <- tab[tab$dataset_task == task_no, , drop = FALSE]
    if (nrow(row) != 1L) fail(sprintf("task %d is not exactly one data-set row of %s", task_no, basename(table_file)), 1L)
    if (row$n_tp != 2L) fail("a truth object is made for two-time-point data sets only", 1L)
    row_id <- paste0(row$dataset_id, "__truth")
    out <- file.path(out_root, row$generator, paste0(row_id, ".rds"))
    ds_file <- file.path(ds_root, row$generator, paste0(row$dataset_id, ".rds"))
    pop_file <- file.path(pop_root, row$generator, paste0(row$population_id, ".rds"))
    kn_run2_assert_guard()
    for (f in c(ds_file, pop_file)) if (!file.exists(f) || !file.exists(paste0(f, ".run.tsv"))) fail(paste0("input missing or not completed: ", f), KR2$exit_input_missing, "kn_run2_input_missing")
    cmp <- c(code_hash = code_hash, row_md5 = digest::digest(paste(unlist(row[setdiff(names(row), "dataset_task")]), collapse = "|"), algo = "md5", serialize = FALSE),
             `input_sha256:dataset` = kn_run2_sha256(ds_file), `input_sha256:population_record` = kn_run2_sha256(paste0(pop_file, ".run.tsv")),
             weights_sha256 = KL2DR$tables$weights_sha256, lengths_sha256 = KL2DR$tables$lengths_sha256)
    info <- rbind(kn_run2_info(row_id = row_id, task = task_no, table = basename(table_file), kind = "truth", memory_tier = kn_run2_memory_tier(),
                               node = Sys.info()[["nodename"]], R = R.version.string, started = format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z"),
                               slurm_job = Sys.getenv("SLURM_JOB_ID"), slurm_array_job = Sys.getenv("SLURM_ARRAY_JOB_ID"), slurm_array_task = Sys.getenv("SLURM_ARRAY_TASK_ID"),
                               rvsim_lib = basename(Sys.getenv("RVSIM_LIB"))),
                  data.frame(item = paste0("cmp:", names(cmp)), value = unname(cmp), stringsAsFactors = FALSE))
    if (kn_run2_begin(out, info) == "exists") { cat(sprintf("EXISTS, not rerun (record verifies): %s\n", row_id)); return(invisible(0L)) }
    t0 <- proc.time()[["elapsed"]]
    kn_run2_assert_guard()
    ds <- readRDS(ds_file)
    kn_run2_assert_guard()
    pop <- readRDS(pop_file)
    if (!identical(ds$dataset_id, row$dataset_id) || !identical(pop$row$population_id, row$population_id)) fail("an input file holds another id", 1L)
    status <- "ok"; msg <- ""; truth <- NULL
    if (is.null(ds$counts)) { status <- "error"; msg <- "data set unusable: a training day has no cells" }
    else truth <- kn_l2d_m1_truth_build(ds, pop, row)
    rm(pop)
    rec <- list(dataset_id = row$dataset_id, row_id = row_id, status = status, message = msg, truth = truth,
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
    extinct <- !isTRUE(ds$scored_fit) && !(length(fi) == 1L && is.finite(fi) && any(ds$days >= fi))
    items <- kn_run2_info(status = status, message = msg, seconds = sprintf("%.3f", rec$seconds), peak_memory_mb = sprintf("%.1f", rec$peak_memory),
                          result_sha256 = kn_run2_sha256(out), extra_outputs = paste(ex, collapse = ";"),
                          scored_fit = isTRUE(ds$scored_fit), extinct = extinct, first_invalid_day = if (length(fi) == 1L) fi else NA)
    if (!is.null(sm)) items <- rbind(items, data.frame(item = paste0("summary:", names(sm)), value = vapply(sm, function(v) as.character(v), ""), stringsAsFactors = FALSE),
                                     kn_run2_info(`summary:truth_valid` = truth$truth_valid))
    kn_run2_complete(out, items)
    cat(sprintf("%s: %s in %.1f s%s\n", row_id, status, rec$seconds, if (!is.null(sm)) sprintf(" (%d nodes, %d partners, %d large edges)", sm$n_nodes, sm$n_partners, sm$n_large_all) else ""))
    invisible(0L)
  }

  r <- tryCatch(main(), error = function(e) e)
  if (inherits(r, "error")) {
    code <- if (inherits(r, c("kn_sealed_split_read", "kn_sealed_read", "kn_outside_allowed_read"))) KR2$exit_guard else
            if (grepl(KR2$resource_error, conditionMessage(r), ignore.case = TRUE)) KR2$exit_memory else
            if (!is.null(r$exit)) r$exit else 1L
    message("kn_l2d_m1_truth_task: ", if (code == KR2$exit_guard) "GUARD REFUSAL (stop rule of PLAN 13): " else "", conditionMessage(r))
    quit(status = code)
  }
}
