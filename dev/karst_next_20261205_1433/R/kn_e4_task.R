# kn_e4_task.R -- one row of an E4 attribution forecast table (step E4; E1 9). A COPY of R/kn_run2_task.R (RUN-2; not edited,
# sha256 at copy time in log/E4.md) with four changes, each marked "E4 change":
#   1. the fit files of a row are looked up under the method of each fit id (R/kn_run2_task.R takes the row's own method), so
#      that item H gets KARST's fit and the comparator build's fit (E3 F16; E1 10.2: fit_ids hold the comparator for H);
#   2. the runner hash also covers this file (R/kn_run2_lib.R's kn_run2_runner_files names R/kn_run2_task.R only);
#   3. --code-hash KIND METHOD PLUGINS prints the array's code hash in the form of R/kn_run2_code_hash.R and exits before the
#      split guard starts (hpc/e4_submit.sh; reads no data);
#   4. the message prefix of the error exit names this file (kn_e4_task).
#   Rscript R/kn_e4_task.R TABLE TASK
#   Rscript R/kn_e4_task.R --code-hash KIND METHOD PLUGINS
# Everything else (environment, setup order of rule 1, guards, run protocol, exit codes) is R/kn_run2_task.R's:
#
#   Rscript R/kn_run2_task.R TABLE TASK
#     TABLE  a task table made by R/kn_run2_make_tables.R (or by E4 with the same columns), absolute or relative to KN_STUDY
#     TASK   its `task` number (hpc/run2_array_task.sh passes SLURM_ARRAY_TASK_ID + KN_ARRAY_OFFSET)
#
# Environment:
#   KN_RUN2_PLUGINS   the R file that registers the method plug-ins (kn_run2_register; R/kn_run2_stub.R for tests)
#   KN_RUN2_METHOD, KN_RUN2_KIND  the method and kind of this array (one array = one method); the row must match
#   KN_RUN2_OUT       results root of stage 2 (default <KN_OUT>/run2)
#   KN_RUN2_DATASETS  folder of the data sets (default <KN_OUT>/datasets; files <generator>/<dataset_id>.rds)
#   KN_RUN2_POPULATIONS  folder of the populations (default <KN_OUT>/populations), read only by needs_truth plug-ins
#   KN_RUN2_NODES     folder of the node files written by R/kn_run2_truth.R (default <KN_RUN2_OUT>/truths/truth; files <rate_id>/<dataset_id>__nodes.tsv);
#                     KN_RUN2_REQUIRE_NODES=1: a two-time-point fit without its node file stops (input missing, exit 3)
#   KN_CODE_HASH      the array's code hash (hpc/run2_submit.sh); KN_MEM_TIER its memory tier; KN_SUPERSEDE=1 see kn_run2_begin
#
# Setup in the order of rule 1 (PLAN_Ver5 5): kn_guard_install (kn_boot_guard.R) first; then every package and every
# source(), the plug-ins' packages included; kn_guard_install again (readers of packages loaded since); then
# kn_split_guard_start(<task table>) as the LAST setup step. kn_split_guard_active() is checked after the setup and
# before every read (rule 2). Exit codes: 0 done (a recorded method error is done), 1 a defect, 3 an input is missing,
# 4 R ran out of memory, 5 a guard refused a read.
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) kn_guard_install(strict = TRUE)
suppressPackageStartupMessages(library(digest))                                    # (2) packages and sources
source(file.path(KN_STUDY, "R", "kn_split_guard.R"))
source(file.path(KN_STUDY, "R", "kn_run2_lib.R"))
args <- commandArgs(trailingOnly = TRUE)
code_hash_mode <- length(args) == 4L && args[[1L]] == "--code-hash"                 # E4 change 3
if (code_hash_mode) { Sys.setenv(KN_RUN2_KIND = args[[2L]], KN_RUN2_METHOD = args[[3L]], KN_RUN2_PLUGINS = args[[4L]]); args <- c("-", "0") }
if (length(args) != 2L) stop("usage: kn_e4_task.R TABLE TASK | --code-hash KIND METHOD PLUGINS", call. = FALSE)
table_file <- if (grepl("^/", args[[1L]])) args[[1L]] else file.path(KN_STUDY, args[[1L]])
task_no <- as.integer(args[[2L]])
if (is.na(task_no)) stop("TASK must be an integer", call. = FALSE)
plugins_file <- Sys.getenv("KN_RUN2_PLUGINS", "")
want_method <- Sys.getenv("KN_RUN2_METHOD", ""); want_kind <- Sys.getenv("KN_RUN2_KIND", "")
if (!nzchar(plugins_file) || !nzchar(want_method) || !nzchar(want_kind)) stop("KN_RUN2_PLUGINS, KN_RUN2_METHOD and KN_RUN2_KIND must be set", call. = FALSE)
source(kn_run2_abs(plugins_file, KN_STUDY))
plugin <- kn_run2_plugin(want_kind, want_method)
for (p in plugin$packages) suppressPackageStartupMessages(loadNamespace(p))
hashes <- kn_run2_code_hashes(plugin, plugins_file, KN_STUDY)                     # code files only (no data)
hashes$runner <- kn_run2_sha_text(c(hashes$runner, digest::digest(file = file.path(KN_STUDY, "R", "kn_e4_task.R"), algo = "sha256")))   # E4 change 2
hashes$combined <- kn_run2_sha_text(c(hashes$runner, hashes$method, hashes$library))
if (code_hash_mode) {                                                               # E4 change 3: as R/kn_run2_code_hash.R prints it
  cat(hashes$combined, "\n", "runner ", hashes$runner, "\n", "method ", hashes$method, "\n", "library ", hashes$library, "\n", sep = "")
  cf <- unique(sub(paste0("^", KN_STUDY, "/"), "", normalizePath(kn_run2_abs(plugin$code_files, KN_STUDY), mustWork = TRUE)))
  if (length(cf)) cat(paste0("code_file ", cf, "\n"), sep = "")
  quit(status = 0L)
}
kn_guard_install(sealed = file.path(KN_STUDY, "isolation", "SEALED.tsv"), allowed = KN_ALLOWED, strict = TRUE)   # readers of the packages loaded above
tab <- kn_split_guard_start(table_file); kn_run2_assert_guard()                                             # (3) kn_split_guard_start(): LAST setup step
if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)   # rule 2

out_root <- Sys.getenv("KN_RUN2_OUT", file.path(KN_OUT, "run2"))
ds_root <- Sys.getenv("KN_RUN2_DATASETS", file.path(KN_OUT, "datasets"))
pop_root <- Sys.getenv("KN_RUN2_POPULATIONS", file.path(KN_OUT, "populations"))
node_root <- Sys.getenv("KN_RUN2_NODES", file.path(out_root, "truths", "truth"))

# A condition that ends the task with a given exit code.
fail <- function(msg, code, class = "kn_run2_fail") stop(structure(class = unique(c(class, "kn_run2_fail", "error", "condition")), list(message = msg, call = NULL, exit = code)))

main <- function() {
  row <- tab[tab$task == task_no, , drop = FALSE]
  if (nrow(row) != 1L) fail(sprintf("task %d is not exactly one development row of %s", task_no, basename(table_file)), 1L)
  if (row$kind != want_kind || row$method != want_method) fail(sprintf("row %s is %s/%s, the array is %s/%s", row$row_id, row$kind, row$method, want_kind, want_method), 1L)
  if (!(row$variant %in% plugin$variants)) fail(sprintf("the plug-in %s does not run variant %s", plugin$name, row$variant), 1L)
  out <- kn_run2_out_file(out_root, row)
  ds_file <- file.path(ds_root, row$generator, paste0(row$dataset_id, ".rds"))

  kn_run2_assert_guard()                                                          # rule 2, before the reads
  if (!file.exists(ds_file) || !file.exists(paste0(ds_file, ".run.tsv"))) fail(paste0("the data set is missing or has no completed run record: ", ds_file), KR2$exit_input_missing, "kn_run2_input_missing")
  inputs <- c(dataset = kn_run2_sha256(ds_file))
  node_file <- file.path(node_root, row$rate_id, paste0(row$dataset_id, "__nodes.tsv"))
  use_nodes <- row$kind == "fit" && row$n_tp == 2L && file.exists(node_file)
  if (row$kind == "fit" && row$n_tp == 2L && !use_nodes && Sys.getenv("KN_RUN2_REQUIRE_NODES") == "1")
    fail(paste0("the node file of a two-time-point data set is missing (run R/kn_run2_truth.R first): ", node_file), KR2$exit_input_missing, "kn_run2_input_missing")
  if (use_nodes) inputs <- c(inputs, nodes = kn_run2_sha256(node_file))
  fit_ids <- if (row$kind == "forecast" && nzchar(row$fit_ids)) strsplit(row$fit_ids, ";", fixed = TRUE)[[1L]] else character(0)
  # E4 change 1: each fit under the method of its own id (the id is read from its end; data set ids hold "__")
  fit_method <- vapply(strsplit(fit_ids, "__", fixed = TRUE), function(p) if (length(p) >= 5L && p[length(p) - 3L] == "fit") p[length(p) - 2L] else NA_character_, "")
  if (anyNA(fit_method) || !all(fit_method %in% KR2$fit_methods) || !all(startsWith(fit_ids, paste0(row$dataset_id, "__fit__"))))
    fail(sprintf("row %s names a fit id that is not a fit of its data set (RECORD_SPEC 1)", row$row_id), 1L)
  fit_files <- vapply(seq_along(fit_ids), function(i) kn_run2_out_file(out_root, list(kind = "fit", method = fit_method[i], rate_id = row$rate_id, row_id = fit_ids[i])), "")
  for (f in fit_files) if (!(file.exists(f) && file.exists(paste0(f, ".run.tsv")))) fail(paste0("the fit record is missing or not completed: ", f), KR2$exit_input_missing, "kn_run2_input_missing")
  if (length(fit_files)) inputs <- c(inputs, stats::setNames(vapply(fit_files, kn_run2_sha256, ""), paste0("fit:", fit_ids)))

  seed_keys <- if (row$kind == "fit") row$seed_key else kn_run2_fc_seed_keys(row$dataset_id)
  seeds <- kn_run2_seed(seed_keys)
  row_md5 <- digest::digest(paste(unlist(row[setdiff(names(row), "task")]), collapse = "|"), algo = "md5", serialize = FALSE)
  cmp <- c(code_hash = hashes$combined, runner_hash = hashes$runner, method_hash = hashes$method, library_hash = hashes$library,
           row_md5 = row_md5, seed = paste(seeds, collapse = ","), stats::setNames(inputs, paste0("input_sha256:", names(inputs))))
  info <- rbind(do.call(kn_run2_info, c(list(row_id = row$row_id, task = task_no, table = basename(table_file), kind = row$kind, purpose = row$purpose,
                                             method = row$method, arm = row$arm, variant = row$variant, beta_fit = row$beta_fit, beta_forecast = row$beta_forecast,
                                             seed_key = seed_keys, plugins = plugins_file, plugin = plugin$name, memory_tier = kn_run2_memory_tier(),
                                             node = Sys.info()[["nodename"]], R = R.version.string, started = format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z"),
                                             slurm_job = Sys.getenv("SLURM_JOB_ID"), slurm_array_job = Sys.getenv("SLURM_ARRAY_JOB_ID"),
                                             slurm_array_task = Sys.getenv("SLURM_ARRAY_TASK_ID"), sif_sha256 = Sys.getenv("KN_SIF_SHA256")))),
                data.frame(item = paste0("cmp:", names(cmp)), value = kn_run2_clean(cmp), stringsAsFactors = FALSE))
  if (kn_run2_begin(out, info) == "exists") { cat(sprintf("EXISTS, not rerun (record verifies): %s\n", row$row_id)); return(invisible(0L)) }

  t_start <- proc.time()[["elapsed"]]
  kn_run2_assert_guard()
  ds <- readRDS(ds_file)
  if (!identical(ds$dataset_id, row$dataset_id)) fail("the data set file holds another data set", 1L)
  # what a method sees: the training counts only (no targets, no divisions, no truth flags)
  train <- list(dataset_id = ds$dataset_id, counts = ds$counts, days = ds$days, days_rel = ds$days_rel, depth = ds$depth,
                cutoff_day = ds$cutoff_day, t0 = ds$t0)
  truth_read <- FALSE
  ctx <- list(tmp = tempfile("kn_run2_"), memory_tier = kn_run2_memory_tier(), log = function(msg) message(row$row_id, ": ", msg))
  dir.create(ctx$tmp)
  if (isTRUE(plugin$needs_truth)) {
    ctx$dataset_full <- function() { truth_read <<- TRUE; ds }
    ctx$read_population <- function() {
      kn_run2_assert_guard(); truth_read <<- TRUE
      f <- file.path(pop_root, row$generator, paste0(row$population_id, ".rds"))
      if (!file.exists(f)) fail(paste0("the population is missing: ", f), KR2$exit_input_missing, "kn_run2_input_missing")
      readRDS(f)
    }
  }
  common <- c(as.list(row[KR2$id_fields]), list(base_id = row$base_seed, rate_level = row$rate_id, n_tp = row$n_tp, row_id = row$row_id,
              method = row$method, arm = row$arm, arms_served = if (row$arm == "both") c("default", "oracle") else row$arm, variant = row$variant,
              plugin = plugin$name, record_spec = KR2$record_spec, runner_version = KR2$version))
  warns <- character(0)
  call_plugin <- function(expr) withCallingHandlers(tryCatch(expr, error = function(e) e),
                                                    warning = function(w) { warns <<- c(warns, conditionMessage(w)); invokeRestart("muffleWarning") })
  extra_outputs <- list()
  if (row$kind == "fit") {
    res <- if (is.null(train$counts)) list(status = "error", message = "data set unusable: a training day has no cells") else
      call_plugin(plugin$run(list(row = row, train = train, beta = row$beta_fit, seed = seeds, seed_key = seed_keys), ctx))
    if (inherits(res, "error")) { if (kn_run2_fatal_error(res)) stop(res); res <- list(status = "error", message = conditionMessage(res)) }
    kn_run2_check_fit_result(res, row$method, row$variant)
    status <- if (is.null(res$status)) "ok" else res$status
    prediction <- NULL; prediction_on <- "none"
    if (status == "ok" && use_nodes) {
      kn_run2_assert_guard()
      nodes <- sort(utils::read.delim(node_file, stringsAsFactors = FALSE, colClasses = "character")$karyotype)
      if (!is.function(plugin$predict)) fail("a node file exists but the plug-in has no predict()", 1L)
      pr <- call_plugin(plugin$predict(res$state, nodes))
      if (inherits(pr, "error")) { if (kn_run2_fatal_error(pr)) stop(pr); status <- "error"; res$message <- paste("predict failed:", conditionMessage(pr)) }
      else { kn_run2_check_prediction(pr, nodes); prediction <- pr; prediction_on <- "nodes" }
    }
    rec <- c(common, list(fit_id = row$row_id, beta_given = row$beta_fit, status = status, message = if (is.null(res$message)) "" else res$message,
                          convergence = if (is.null(res$convergence)) NA_integer_ else res$convergence,
                          minobs = if (is.null(res$minobs)) NA_integer_ else res$minobs, minobs_source = if (is.null(res$minobs_source)) NA_character_ else res$minobs_source,
                          map = if (status == "ok") res$map else NULL, domain = if (status == "ok") res$domain else NULL,
                          map_status = if (status != "ok") "none (fit error)" else if (is.null(res$map)) "none" else "ok",
                          no_map_reason = if (status == "ok" && is.null(res$map)) res$no_map_reason else NA_character_,
                          prediction = prediction, prediction_on = prediction_on, extra = res$extra,
                          state = if (isTRUE(plugin$keep_state)) res$state else NULL,
                          seed = seeds, seed_key = seed_keys, scored_fit = ds$scored_fit))
  } else {
    parent <- if (is.null(train$counts)) NULL else { x <- train$counts[, ncol(train$counts)]; x[x > 0] }
    fits <- list(); fit_sha <- character(0)
    for (i in seq_along(fit_ids)) { kn_run2_assert_guard(); fits[[fit_ids[i]]] <- readRDS(fit_files[i]); fit_sha[fit_ids[i]] <- inputs[[paste0("fit:", fit_ids[i])]] }
    bad_fit <- Filter(function(f) !identical(f$status, "ok"), fits)
    no_map <- Filter(function(f) identical(f$status, "ok") && is.null(f$map), fits)      # RECORD_SPEC 10 (Tao 2026-12-12, E3 F4)
    hz <- as.character(KR2$horizons)
    if (is.null(parent)) {
      res <- list(map = NULL, x0 = NULL, start_share = NA_real_, engine = NULL, replicates = NULL, q = NULL,
                  status = stats::setNames(rep("data set unusable: a training day has no cells", length(hz)), hz))
    } else if (length(bad_fit)) {
      msg <- paste0("fit failed: ", bad_fit[[1L]]$message)
      res <- list(map = NULL, x0 = NULL, start_share = NA_real_, engine = NULL, replicates = NULL, q = NULL, status = stats::setNames(rep(msg, length(hz)), hz))
    } else if (length(no_map)) {
      msg <- paste0("fit has no map: ", no_map[[1L]]$no_map_reason)
      res <- list(map = NULL, x0 = NULL, start_share = NA_real_, engine = NULL, replicates = NULL, q = NULL, status = stats::setNames(rep(msg, length(hz)), hz))
    } else {
      res <- call_plugin(plugin$run(list(row = row, train = train, beta_fit = row$beta_fit, beta_forecast = row$beta_forecast, parent = parent,
                                         horizons = KR2$horizons, replicate_seeds = seeds, replicate_seed_keys = seed_keys, fits = fits), ctx))
      if (inherits(res, "error")) {
        if (kn_run2_fatal_error(res)) stop(res)
        res <- list(map = NULL, x0 = NULL, start_share = NA_real_, engine = NULL, replicates = NULL, q = NULL,
                    status = stats::setNames(rep(paste("engine error caught and recorded:", conditionMessage(res)), length(hz)), hz))
      }
    }
    kn_run2_check_fc_result(res)
    if (!is.null(res$extra_outputs)) extra_outputs <- res$extra_outputs
    status <- if (all(res$status == "ok")) "ok" else if (any(res$status == "ok")) "partial" else "error"
    rec <- c(common, list(beta_fit = row$beta_fit, beta_forecast = row$beta_forecast,
                          fit_ids = data.frame(fit_id = fit_ids, sha256 = unname(fit_sha[fit_ids]), stringsAsFactors = FALSE),
                          map = res$map, x0 = res$x0, start_share = res$start_share, engine = res$engine, replicates = res$replicates,
                          q = res$q, status = res$status, run_status = status, message = paste(unique(res$status[res$status != "ok"]), collapse = "; "),
                          extra = res$extra, seeds = seeds, seed_keys = seed_keys))
  }
  secs <- proc.time()[["elapsed"]] - t_start
  peak <- kn_run2_peak_memory_mb()
  rec <- c(rec, list(seconds = secs, peak_memory = peak, memory_tier = kn_run2_memory_tier(), code_hash = hashes$combined,
                     runner_hash = hashes$runner, method_hash = hashes$method, library_hash = hashes$library, node = Sys.info()[["nodename"]],
                     truth_read = truth_read, warnings = utils::head(unique(warns), 20L)))
  # extra outputs (for example E1's target record): <data set id>__<suffix>.rds beside the result
  ex_items <- character(0)
  for (nm in names(extra_outputs)) {
    if (!grepl("^[A-Za-z0-9_.-]+$", nm)) fail(paste0("bad extra output name: ", nm), 1L)
    f <- file.path(dirname(out), paste0(row$dataset_id, "__", nm, ".rds"))
    kn_run2_atomic_rds(extra_outputs[[nm]], f)
    ex_items <- c(ex_items, paste0(basename(f), "=", kn_run2_sha256(f)))
  }
  kn_run2_atomic_rds(rec, out)
  run_status <- if (row$kind == "fit") rec$status else rec$run_status
  kn_run2_complete(out, kn_run2_info(status = run_status, message = rec$message, seconds = sprintf("%.3f", secs), peak_memory_mb = sprintf("%.1f", peak),
                                     result_sha256 = kn_run2_sha256(out), extra_outputs = paste(ex_items, collapse = ";"), truth_read = truth_read))
  cat(sprintf("%s: %s in %.1f s%s\n", row$row_id, run_status, secs, if (nzchar(rec$message)) paste0(" (", rec$message, ")") else ""))
  invisible(0L)
}

r <- tryCatch(main(), error = function(e) e)
if (inherits(r, "error")) {
  code <- if (inherits(r, c("kn_sealed_split_read", "kn_sealed_read", "kn_outside_allowed_read"))) KR2$exit_guard else
          if (grepl(KR2$resource_error, conditionMessage(r), ignore.case = TRUE)) KR2$exit_memory else
          if (!is.null(r$exit)) r$exit else 1L
  message("kn_e4_task: ", if (code == KR2$exit_guard) "GUARD REFUSAL (stop rule of PLAN 13): " else "", conditionMessage(r))   # E4 change 4
  quit(status = code)
}
