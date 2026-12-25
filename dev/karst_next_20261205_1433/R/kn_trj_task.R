# kn_trj_task.R -- one row of a TRJ task table: one fit or one forecast run of line TRJ (PLAN_TRJ + PLAN_TRJ_AMENDMENT_1, step 2.2; design/DT_TRJ.md rev. 1, 4.5).
# A COPY of R/kn_run2_task.R (RUN-2; sha256 63d2a608e895ee702164f6e96e3a43dba1d500518f36d0d5673a49ca7ee67f3d at copy time; not edited), made on the pattern of
# R/kn_l1e_fc_task.R, with these changes only, each marked "TRJ change" (numbers are those of N 4.5):
#   1. two roots: package E's records are read from KN_RUN2_OUT (its run2 folder, never written); every TRJ record is read from and written to KN_TRJ_OUT,
#      which must be exactly <KN_RUN2_OUT>/trj/<label>; else the task stops. Column `fit_root` of a forecast row (E or TRJ) says where its fit lies;
#   2. only rows of purpose TRJ with a variant of KTRJ (R/kn_trj_lib.R), and only the plug-in file R/kn_trj_plugins.R (kind fit) or R/kn_trj_fc_plugins.R (kind forecast), by the full normalized path (fix 1);
#   3. the runner hash also covers this file and R/kn_trj_lib.R;
#   4. --code-hash KIND METHOD PLUGINS prints the array's code hash in the form of R/kn_run2_code_hash.R and exits before the split guard starts;
#   5. the message prefix of the error exit names this file;
#   6. every write of the task (the record, .run.tsv, .run.tsv.started, what kn_run2_begin moves aside, extra outputs) goes under KN_TRJ_OUT (asserted before the begin step);
#   7. KN_SUPERSEDE=1 is refused (a label is never overwritten);
#   8. forecast rows: input$horizons is the row's `horizons` column (not KR2$horizons), checked against the variant's horizons. The parent stays the runner's own
#      rule (the last training column of the row's data set: tp2 for dsA, tp4 for dsB). The replicate seeds stay kn_run2_fc_seed_keys(dataset_id);
#   9. fit rows: the node labels come from the row's node file: package E's (<KN_RUN2_NODES>/<rate_id>/<dsA>__nodes.tsv) for node_case E (TRJ-A-default), the TRJ
#      node file of the case (<KN_TRJ_OUT>/truths/trj/<rate_id>/<dsB>__trjnodes_<case>.tsv) for B and C. A missing node file is exit 3 (input missing), for every TRJ fit;
#  10. plug-ins with needs_truth get ctx$trj_dataset(id): another data set of the same population (the row's ds_t2, ds_s4, ds_s8), read through the same guarded reader
#      as ctx$dataset_full(); its sha256 goes into the run record (trj_inputs);
#  11. a forecast whose fit has status `error`, or no map, is written by the runner's own rule (RS 7, 10) with the row's horizon names; a plug-in result whose
#      status names are not the row's horizons is a defect.
# The seed of a fit row is the runner's: kn_run2_seed(row$seed_key). So a refit row (TRJ-A-default, TRJ-B-default) that carries package E's key `fit|<ds>|<method>|default`
# is seeded as package E's fit (N 4.3).
#   Rscript R/kn_trj_task.R TABLE TASK
#   Rscript R/kn_trj_task.R --code-hash KIND METHOD PLUGINS
# Everything else (environment, setup order of rule 1, guards, run protocol, exit codes) is R/kn_run2_task.R's, whose header follows.
# ----------------------------------------------------------------------------------------------------------------------------------------
# kn_run2_task.R -- one row of a stage-2 task table: one fit or one forecast run (step RUN-2; PLAN_Ver5 5, 11.3, 12).
#
#   Rscript R/kn_run2_task.R TABLE TASK
#     TABLE  a task table made by R/kn_run2_make_tables.R (or by E4 with the same columns), absolute or relative to KN_STUDY
#     TASK   its `task` number (hpc/run2_array_task.sh passes SLURM_ARRAY_TASK_ID + KN_ARRAY_OFFSET)
#
# Environment:
#   KN_RUN2_PLUGINS   the R file that registers the method plug-ins (kn_run2_register; here R/kn_trj_plugins.R for fit, R/kn_trj_fc_plugins.R for forecast)
#   KN_RUN2_METHOD, KN_RUN2_KIND  the method and kind of this array (one array = one method); the row must match
#   KN_RUN2_OUT       results root of stage 2 (default <KN_OUT>/run2): package E's records, read only
#   KN_TRJ_OUT        the TRJ label folder <KN_RUN2_OUT>/trj/<label> (TRJ change 1)
#   KN_RUN2_DATASETS  folder of the data sets (default <KN_OUT>/datasets; files <generator>/<dataset_id>.rds)
#   KN_RUN2_POPULATIONS  folder of the populations (default <KN_OUT>/populations), read only by needs_truth plug-ins
#   KN_RUN2_NODES     folder of package E's node files (default <KN_RUN2_OUT>/truths/truth; files <rate_id>/<dataset_id>__nodes.tsv)
#   KN_CODE_HASH      the array's code hash (the submit script); KN_MEM_TIER its memory tier; KN_SUPERSEDE=1 is refused here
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
source(file.path(KN_STUDY, "R", "kn_trj_lib.R"))                                    # TRJ change 2: KTRJ, ktrj_norm, ktrj_label_ok, ktrj_nodes_file
args <- commandArgs(trailingOnly = TRUE)
code_hash_mode <- length(args) == 4L && args[[1L]] == "--code-hash"                 # TRJ change 4
if (code_hash_mode) { Sys.setenv(KN_RUN2_KIND = args[[2L]], KN_RUN2_METHOD = args[[3L]], KN_RUN2_PLUGINS = args[[4L]]); args <- c("-", "0") }
if (length(args) != 2L) stop("usage: kn_trj_task.R TABLE TASK | --code-hash KIND METHOD PLUGINS", call. = FALSE)
table_file <- if (grepl("^/", args[[1L]])) args[[1L]] else file.path(KN_STUDY, args[[1L]])
task_no <- as.integer(args[[2L]])
if (is.na(task_no)) stop("TASK must be an integer", call. = FALSE)
plugins_file <- Sys.getenv("KN_RUN2_PLUGINS", "")
want_method <- Sys.getenv("KN_RUN2_METHOD", ""); want_kind <- Sys.getenv("KN_RUN2_KIND", "")
if (!nzchar(plugins_file) || !nzchar(want_method) || !nzchar(want_kind)) stop("KN_RUN2_PLUGINS, KN_RUN2_METHOD and KN_RUN2_KIND must be set", call. = FALSE)
# TRJ change 2 (fix 1): kind fit runs exactly <KN_STUDY>/R/kn_trj_plugins.R, kind forecast exactly <KN_STUDY>/R/kn_trj_fc_plugins.R, compared on the full normalized path
# (a file of the right name in another folder is refused; the file of the other kind is refused)
if (!(want_kind %in% c("fit", "forecast")) ||
    !identical(ktrj_norm(kn_run2_abs(plugins_file, KN_STUDY)), ktrj_norm(file.path(KN_STUDY, "R", if (want_kind == "fit") "kn_trj_plugins.R" else "kn_trj_fc_plugins.R"))))
  stop("kn_trj_task.R runs R/kn_trj_plugins.R for kind fit and R/kn_trj_fc_plugins.R for kind forecast, by the full path, and nothing else", call. = FALSE)
source(kn_run2_abs(plugins_file, KN_STUDY))
plugin <- kn_run2_plugin(want_kind, want_method)
for (p in plugin$packages) suppressPackageStartupMessages(loadNamespace(p))
hashes <- kn_run2_code_hashes(plugin, plugins_file, KN_STUDY)                     # code files only (no data)
hashes$runner <- kn_run2_sha_text(c(hashes$runner, digest::digest(file = file.path(KN_STUDY, "R", "kn_trj_task.R"), algo = "sha256"),
                                    digest::digest(file = file.path(KN_STUDY, "R", "kn_trj_lib.R"), algo = "sha256")))   # TRJ change 3
hashes$combined <- kn_run2_sha_text(c(hashes$runner, hashes$method, hashes$library))
if (code_hash_mode) {                                                               # TRJ change 4: as R/kn_run2_code_hash.R prints it
  cat(hashes$combined, "\n", "runner ", hashes$runner, "\n", "method ", hashes$method, "\n", "library ", hashes$library, "\n", sep = "")
  cf <- unique(sub(paste0("^", KN_STUDY, "/"), "", normalizePath(kn_run2_abs(plugin$code_files, KN_STUDY), mustWork = TRUE)))
  if (length(cf)) cat(paste0("code_file ", cf, "\n"), sep = "")
  quit(status = 0L)
}
kn_guard_install(sealed = file.path(KN_STUDY, "isolation", "SEALED.tsv"), allowed = KN_ALLOWED, strict = TRUE)   # readers of the packages loaded above
tab <- kn_split_guard_start(table_file); kn_run2_assert_guard()                                             # (3) kn_split_guard_start(): LAST setup step
if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)   # rule 2

out_root <- Sys.getenv("KN_RUN2_OUT", file.path(KN_OUT, "run2"))                   # package E's records are read from here, never written
# TRJ change 1: every TRJ record lives in <out_root>/trj/<label> (one folder per label, never overwritten)
trj_root <- Sys.getenv("KN_TRJ_OUT", "")
trj_base <- file.path(ktrj_norm(out_root), "trj")
if (!nzchar(trj_root) || !identical(ktrj_norm(dirname(trj_root)), trj_base) || !ktrj_label_ok(basename(trj_root)))
  stop("KN_TRJ_OUT must be set and be exactly <KN_RUN2_OUT>/trj/<label> (a label of letters, digits, _ . -)", call. = FALSE)
trj_root <- file.path(trj_base, basename(trj_root))
if (Sys.getenv("KN_SUPERSEDE") == "1") stop("KN_SUPERSEDE=1 is refused: a TRJ label is never overwritten", call. = FALSE)   # TRJ change 7
ds_root <- Sys.getenv("KN_RUN2_DATASETS", file.path(KN_OUT, "datasets"))
pop_root <- Sys.getenv("KN_RUN2_POPULATIONS", file.path(KN_OUT, "populations"))
node_root <- Sys.getenv("KN_RUN2_NODES", file.path(out_root, "truths", "truth"))

# A condition that ends the task with a given exit code.
fail <- function(msg, code, class = "kn_run2_fail") stop(structure(class = unique(c(class, "kn_run2_fail", "error", "condition")), list(message = msg, call = NULL, exit = code)))
# TRJ change 6: a path the task writes must lie below KN_TRJ_OUT (a `.` or `..` component is refused by ktrj_norm)
assert_trj_write <- function(path) {
  if (!startsWith(ktrj_norm(path), paste0(trj_root, "/"))) fail(paste0("a write outside KN_TRJ_OUT is refused: ", path), 1L)
  invisible(path)
}
# the variants' base data set, node case and horizons (N 2.1, 2.2, 4.5)
trj_base_ds <- function(row) if (grepl("^TRJ-A", row$variant)) row$ds_t2 else row$ds_s4
trj_node_case <- function(variant) if (variant == "TRJ-A-default") "E" else if (variant == "TRJ-C") "C" else "B"
trj_horizons <- function(variant) switch(variant, `TRJ-A` = KTRJ$cases$A$horizons, `TRJ-A-repro` = KTRJ$repro_horizons, `TRJ-C` = KTRJ$cases$C$horizons,
                                         `TRJ-BC` = , `TRJ-B` = , `TRJ-B-pairwise` = , `TRJ-B-state_space` = KTRJ$cases$B$horizons, NULL)

main <- function() {
  row <- tab[tab$task == task_no, , drop = FALSE]
  if (nrow(row) != 1L) fail(sprintf("task %d is not exactly one development row of %s", task_no, basename(table_file)), 1L)
  if (row$kind != want_kind || row$method != want_method) fail(sprintf("row %s is %s/%s, the array is %s/%s", row$row_id, row$kind, row$method, want_kind, want_method), 1L)
  if (!(row$variant %in% plugin$variants)) fail(sprintf("the plug-in %s does not run variant %s", plugin$name, row$variant), 1L)
  need_cols <- c("trj_case", "item", "ds_t2", "ds_s4", "ds_s8", "cols", "series", "node_case", "fit_root", "horizons", "fit_ids")
  if (!all(need_cols %in% names(row))) fail(paste("the task table lacks the TRJ column(s):", paste(setdiff(need_cols, names(row)), collapse = ", ")), 1L)
  if (!(row$variant %in% c(KTRJ$fit_variants, KTRJ$fc_variants)) || row$purpose != KTRJ$purpose)   # TRJ change 2
    fail(sprintf("row %s is not a TRJ row (purpose %s, variant %s)", row$row_id, row$purpose, row$variant), 1L)
  if (row$kind == "fit" && !(row$variant %in% KTRJ$fit_variants) || row$kind == "forecast" && !(row$variant %in% KTRJ$fc_variants))
    fail(sprintf("variant %s is not a TRJ %s variant", row$variant, row$kind), 1L)
  if (!identical(row$dataset_id, trj_base_ds(row))) fail(sprintf("row %s: the base data set %s is not the one of variant %s", row$row_id, row$dataset_id, row$variant), 1L)
  out <- kn_run2_out_file(trj_root, row)                                          # TRJ change 1 and 6: the write root
  if (!startsWith(ktrj_norm(dirname(out)), paste0(trj_root, "/", row$kind, "s/"))) fail(paste0("the record lies outside KN_TRJ_OUT: ", out), 1L)
  ds_file <- file.path(ds_root, row$generator, paste0(row$dataset_id, ".rds"))

  kn_run2_assert_guard()                                                          # rule 2, before the reads
  if (!file.exists(ds_file) || !file.exists(paste0(ds_file, ".run.tsv"))) fail(paste0("the data set is missing or has no completed run record: ", ds_file), KR2$exit_input_missing, "kn_run2_input_missing")
  inputs <- c(dataset = kn_run2_sha256(ds_file))
  node_file <- NA_character_
  if (row$kind == "fit") {                                                        # TRJ change 9
    nc <- trj_node_case(row$variant)
    if (!identical(as.character(row$node_case), nc)) fail(sprintf("row %s: node_case %s, the variant %s needs %s", row$row_id, row$node_case, row$variant, nc), 1L)
    node_file <- if (nc == "E") file.path(node_root, row$rate_id, paste0(row$dataset_id, "__nodes.tsv"))
                 else file.path(trj_root, "truths", "trj", row$rate_id, ktrj_nodes_file(row$ds_s4, nc))
    if (!file.exists(node_file)) fail(paste0("the node file of this fit is missing (run the truth step first): ", node_file), KR2$exit_input_missing, "kn_run2_input_missing")
    inputs <- c(inputs, nodes = kn_run2_sha256(node_file))
  }
  fit_ids <- if (row$kind == "forecast" && nzchar(row$fit_ids)) strsplit(row$fit_ids, ";", fixed = TRUE)[[1L]] else character(0)
  fit_files <- character(0)
  if (length(fit_ids)) {                                                          # TRJ change 1: the fit lies in package E's root or in the TRJ root
    if (!(row$fit_root %in% c("E", "TRJ"))) fail(sprintf("row %s: fit_root must be E or TRJ, not %s", row$row_id, row$fit_root), 1L)
    froot <- if (row$fit_root == "E") out_root else trj_root
    fit_files <- vapply(fit_ids, function(fid) kn_run2_out_file(froot, list(kind = "fit", method = row$method, rate_id = row$rate_id, row_id = fid)), "")
  }
  for (f in fit_files) if (!(file.exists(f) && file.exists(paste0(f, ".run.tsv")))) fail(paste0("the fit record is missing or not completed: ", f), KR2$exit_input_missing, "kn_run2_input_missing")
  if (length(fit_files)) inputs <- c(inputs, stats::setNames(vapply(fit_files, kn_run2_sha256, ""), paste0("fit:", fit_ids)))
  hz_days <- NULL                                                                 # TRJ change 8
  if (row$kind == "forecast") {
    hz_days <- suppressWarnings(as.numeric(strsplit(as.character(row$horizons), ";", fixed = TRUE)[[1L]]))
    want_hz <- trj_horizons(row$variant)
    if (anyNA(hz_days) || !length(hz_days) || is.null(want_hz) || !identical(hz_days, as.numeric(want_hz)))
      fail(sprintf("row %s: the horizons %s are not those of variant %s", row$row_id, row$horizons, row$variant), 1L)
  }
  assert_trj_write(out); assert_trj_write(paste0(out, ".run.tsv")); assert_trj_write(paste0(out, ".run.tsv.started"))   # TRJ change 6: before the begin step

  seed_keys <- if (row$kind == "fit") row$seed_key else kn_run2_fc_seed_keys(row$dataset_id)
  seeds <- kn_run2_seed(seed_keys)
  row_md5 <- digest::digest(paste(unlist(row[setdiff(names(row), "task")]), collapse = "|"), algo = "md5", serialize = FALSE)
  cmp <- c(code_hash = hashes$combined, runner_hash = hashes$runner, method_hash = hashes$method, library_hash = hashes$library,
           row_md5 = row_md5, seed = paste(seeds, collapse = ","), stats::setNames(inputs, paste0("input_sha256:", names(inputs))))
  info <- rbind(do.call(kn_run2_info, c(list(row_id = row$row_id, task = task_no, table = basename(table_file), kind = row$kind, purpose = row$purpose,
                                             method = row$method, arm = row$arm, variant = row$variant, beta_fit = row$beta_fit, beta_forecast = row$beta_forecast,
                                             trj_case = row$trj_case, trj_label = basename(trj_root), trj_note_sha256 = KTRJ$note_sha256,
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
  trj_read <- character(0)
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
    ctx$trj_dataset <- function(id) {                                             # TRJ change 10
      if (!(length(id) == 1L && id %in% c(row$ds_t2, row$ds_s4, row$ds_s8))) fail(paste0("not a data set of this population: ", paste(id, collapse = ",")), 1L)
      kn_run2_assert_guard(); truth_read <<- TRUE
      f <- file.path(ds_root, row$generator, paste0(id, ".rds"))
      if (!file.exists(f) || !file.exists(paste0(f, ".run.tsv"))) fail(paste0("the data set is missing or has no completed run record: ", f), KR2$exit_input_missing, "kn_run2_input_missing")
      d <- readRDS(f)
      if (!identical(d$dataset_id, id)) fail("the data set file holds another data set", 1L)
      trj_read[[id]] <<- kn_run2_sha256(f)
      d
    }
  }
  common <- c(as.list(row[KR2$id_fields]), list(base_id = row$base_seed, rate_level = row$rate_id, n_tp = row$n_tp, row_id = row$row_id,
              method = row$method, arm = row$arm, arms_served = if (row$arm == "both") c("default", "oracle") else row$arm, variant = row$variant,
              plugin = plugin$name, record_spec = KR2$record_spec, runner_version = KR2$version, trj_case = row$trj_case))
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
    if (status == "ok") {                                                         # TRJ change 9: every TRJ fit has its node file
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
    hz <- as.character(hz_days)                                                   # TRJ change 8 and 11: the row's horizons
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
                                         horizons = hz_days, replicate_seeds = seeds, replicate_seed_keys = seed_keys, fits = fits), ctx))
      if (inherits(res, "error")) {
        if (kn_run2_fatal_error(res)) stop(res)
        res <- list(map = NULL, x0 = NULL, start_share = NA_real_, engine = NULL, replicates = NULL, q = NULL,
                    status = stats::setNames(rep(paste("engine error caught and recorded:", conditionMessage(res)), length(hz)), hz))
      }
    }
    kn_run2_check_fc_result(res)
    if (!identical(names(res$status), hz)) fail(sprintf("row %s: the forecast status names (%s) are not the row's horizons (%s)", row$row_id, paste(names(res$status), collapse = ","), paste(hz, collapse = ",")), 1L)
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
  # extra outputs (for example the target record): <data set id>__<suffix>.rds beside the result, under KN_TRJ_OUT (TRJ change 6)
  ex_items <- character(0)
  for (nm in names(extra_outputs)) {
    if (!grepl("^[A-Za-z0-9_.-]+$", nm)) fail(paste0("bad extra output name: ", nm), 1L)
    f <- assert_trj_write(file.path(dirname(out), paste0(row$dataset_id, "__", nm, ".rds")))
    kn_run2_atomic_rds(extra_outputs[[nm]], f)
    ex_items <- c(ex_items, paste0(basename(f), "=", kn_run2_sha256(f)))
  }
  assert_trj_write(out)
  kn_run2_atomic_rds(rec, out)
  run_status <- if (row$kind == "fit") rec$status else rec$run_status
  kn_run2_complete(out, kn_run2_info(status = run_status, message = rec$message, seconds = sprintf("%.3f", secs), peak_memory_mb = sprintf("%.1f", peak),
                                     result_sha256 = kn_run2_sha256(out), extra_outputs = paste(ex_items, collapse = ";"), truth_read = truth_read,
                                     trj_inputs = paste0(names(trj_read), "=", unname(trj_read), collapse = ";")))
  cat(sprintf("%s: %s in %.1f s%s\n", row$row_id, run_status, secs, if (nzchar(rec$message)) paste0(" (", rec$message, ")") else ""))
  invisible(0L)
}

r <- tryCatch(main(), error = function(e) e)
if (inherits(r, "error")) {
  code <- if (inherits(r, c("kn_sealed_split_read", "kn_sealed_read", "kn_outside_allowed_read"))) KR2$exit_guard else
          if (grepl(KR2$resource_error, conditionMessage(r), ignore.case = TRUE)) KR2$exit_memory else
          if (!is.null(r$exit)) r$exit else 1L
  message("kn_trj_task: ", if (code == KR2$exit_guard) "GUARD REFUSAL (stop rule of PLAN 13): " else "", conditionMessage(r))
  quit(status = code)
}
