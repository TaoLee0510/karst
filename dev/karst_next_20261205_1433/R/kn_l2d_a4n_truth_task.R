# R/kn_l2d_a4n_truth_task.R -- L2D-A4n change: marked copy of R/kn_l2d_cpl_truth_task_Ver2.R (sha256 44598ad704ded27522016fc0598583c62e6fb857b24ba9b968d54a14f167bbf0), step L2D_A4_3.1a.
# L2D-A4n change: the original is unchanged. Every changed line is marked `L2D-A4n change`.
# L2D-A4n change: the comments below are the original's; where they name a file or table of stage C, the l2d_a4n copy is meant in this file.
# kn_l2d_cpl_truth_task_Ver2.R -- one truth object per data set of stage C (step C.4; design/D2d_COUPLING_r2.md 916a25e4..., sections 15.3, 15.5, 15.6).   # [L2D_C.4] L2D_C.6afix
# Marked copy of R/kn_l2d_m1_truth_task_Ver2.R (sha256 f41e5e6117b8dd67fe69058c312748b554711bed4cd90748e88f6fc39a7284fe); the original is unchanged. The script part differs from it ONLY where   # [L2D_C.4] L2D_C.6afix
# a line carries the marker `[L2D_C.4]`; the function that builds the truth object is new (stage M1's added the rate fields, this one adds the fields of 15.3).
#
#   Rscript R/kn_l2d_a4n_truth_task.R TABLE TASK   # L2D-A4n change
#
#   TABLE  l2d_cpl_datasets.tsv (R/kn_l2d_cpl_tables_Ver2.R), one truth object per data-set row; TASK = its `dataset_task` number.   # [L2D_C.4] L2D_C.6afix
#   Output <root>/<generator>/<dataset_id>__truth.rds, <dataset_id>__truth.rds.run.tsv and <dataset_id>__nodes.tsv (the node labels, as R/kn_run2_truth.R).
#          root = KN_L2D_CPL_TRUTH, else <KN_OUT>/l2d_cpl_truths. Inputs: the data set <KN_L2D_CPL_DATASETS, else <KN_OUT>/l2d_cpl_datasets>/<generator>/ and its   # [L2D_C.4] L2D_C.6afix
#          population <KN_L2D_CPL_POPULATIONS, else <KN_OUT>/l2d_cpl_populations>/<generator>/.   # [L2D_C.4] L2D_C.6afix
#
# The truth object is made by kn_run2_truth_object() of R/kn_run2_truth_lib.R, UNCHANGED. Then, in this order (note 15.6 G2 and 15.3):   # [L2D_C.4] L2D_C.6afix
#  1. `group` is set by kn_l2d_cpl_group() (cpl, cpl-chr, cpl-hng) and `group_source` = "kn_l2d_cpl_group"; the study's function (NA for these ids) is never asked first; an NA group stops the task.   # [L2D_C.4] L2D_C.6afix
#  2. The study's truth function reads the mixture through `landscape$family == "M"`, and finds no softmax gate on a family-C landscape: its `dominant` is NA, `component_class` NULL, `patches_crossed`   # [L2D_C.4] L2D_C.6afix
#     NA. The note says `dominant` keeps its meaning (the dominant component is the background's), so the three are set again from the INNER mixture of the landscape (the same functions of   # [L2D_C.4] L2D_C.6afix
#     R/kn_run2_truth_lib.R on the background), and km_check_truth() is run again. (Interpretation of 15.3; also in log/L2D_C.4.md.)   # [L2D_C.4] L2D_C.6afix
#  3. The node table gains `layer` = A(k), and `mixture` = f_B(k), from rv_cpl_parts_cpp(); fitness = layer + mixture is checked on every viable node.   # [L2D_C.4] L2D_C.6afix
#  4. New fields: cpl_family, cpl_level_id, cpl_level, cpl_share, cpl_measured (the landscape's measured coupling on its solve sample), cpl_axis, cpl_event, landscape_id, table_sha256, purpose.   # [L2D_C.4] L2D_C.6afix
# Setup order (rule 1): R/kn_l2d_cpl_task_common_Ver2.R; the sources; kn_split_guard_start(<task table>) LAST. Exit codes as R/kn_run2_truth.R.   # [L2D_C.4] L2D_C.6afix

if (nzchar(Sys.getenv("KN_STUDY")) && !exists("kn_l2d_cpl_population_id", mode = "function")) source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_l2d_a4n_tables.R"))   # L2D-A4n change

# The mixture inside a landscape of stage C: the family-C landscape's background, under a driver layer or not.   # [L2D_C.4] L2D_C.6afix
kn_l2d_cpl_inner_mixture <- function(landscape) {   # [L2D_C.4] L2D_C.6afix
  b <- if (identical(landscape$family, "V")) landscape$background else landscape   # [L2D_C.4] L2D_C.6afix
  if (identical(b$family, "C")) b$background else b   # [L2D_C.4] L2D_C.6afix
}   # [L2D_C.4] L2D_C.6afix
# The truth object of one data set, with the fields of note 15.3. ds, pop: the data set and its population as the tasks wrote them; row: the data-set row.   # [L2D_C.4] L2D_C.6afix
kn_l2d_cpl_truth_build <- function(ds, pop, row) {   # [L2D_C.4] L2D_C.6afix
  truth <- kn_run2_truth_object(ds, pop, row)                                          # unchanged   # [L2D_C.4] L2D_C.6afix
  grp <- kn_l2d_cpl_group(row$condition_id)                                            # 1.   # [L2D_C.4] L2D_C.6afix
  if (is.na(grp) || !identical(grp, as.character(row$group))) stop("the truth object's group is NA or not the row's (15.6 G2)", call. = FALSE)   # [L2D_C.4] L2D_C.6afix
  truth$group <- grp; truth$group_source <- "kn_l2d_cpl_group"   # [L2D_C.4] L2D_C.6afix
  landscape <- pop$landscape; style <- rv_grf_style(row$generator)   # [L2D_C.4] L2D_C.6afix
  inner <- kn_l2d_cpl_inner_mixture(landscape)                                         # 2.   # [L2D_C.4] L2D_C.6afix
  K <- kn_run2_stt_parse_karyotypes(truth$nodes$karyotype); storage.mode(K) <- "integer"   # [L2D_C.4] L2D_C.6afix
  parts <- rv_landscape_parts(landscape, K, style)   # [L2D_C.4] L2D_C.6afix
  truth$nodes$dominant <- as.integer(parts$dominant)   # [L2D_C.4] L2D_C.6afix
  truth$component_class <- kn_run2_component_class(inner)   # [L2D_C.4] L2D_C.6afix
  truth$patches_crossed <- kn_run2_patches_crossed(pop, inner, style, truth$last_training_day)   # [L2D_C.4] L2D_C.6afix
  cp <- rv_cpl_parts_cpp(rv_landscape_for_cpp(landscape, style), K)                    # 3.   # [L2D_C.4] L2D_C.6afix
  truth$nodes$layer <- as.numeric(cp$layer); truth$nodes$mixture <- as.numeric(cp$mixture)   # [L2D_C.4] L2D_C.6afix
  viable <- !is.na(truth$nodes$fitness)   # [L2D_C.4] L2D_C.6afix
  if (!isTRUE(all.equal(truth$nodes$fitness[viable], (truth$nodes$mixture + truth$nodes$layer)[viable] * as.numeric(parts$multiplier)[viable], tolerance = 1e-12)))   # [L2D_C.4] L2D_C.6afix
    stop("the nodes' fitness is not (mixture + layer) x multiplier", call. = FALSE)   # [L2D_C.4] L2D_C.6afix
  km_check_truth(truth)   # [L2D_C.4] L2D_C.6afix
  b <- if (identical(landscape$family, "V")) landscape$background else landscape        # 4.   # [L2D_C.4] L2D_C.6afix
  truth$landscape_id <- as.character(row$landscape_id); truth$cpl_family <- as.character(row$cpl_family); truth$cpl_level_id <- as.character(row$cpl_level_id)   # [L2D_C.4] L2D_C.6afix
  truth$cpl_level <- as.numeric(row$cpl_level); truth$cpl_share <- b$cpl_share; truth$cpl_measured <- b$solve$measured; truth$cpl_axis <- b$cpl_axis   # [L2D_C.4] L2D_C.6afix
  truth$cpl_event <- as.character(row$cpl_event); truth$table_sha256 <- b$table_sha256; truth$purpose <- KL2DC$purposes[["truth"]]   # [L2D_C.4] L2D_C.6afix
  if (!identical(as.character(row$cpl_event), if (is.null(landscape$cpl_event)) "none" else landscape$cpl_event)) stop("the landscape's event is not the row's", call. = FALSE)   # [L2D_C.4] L2D_C.6afix
  truth
}
# [L2D_C.4] (L2D_C.6afix note) the original's kn_l2d_m1_has_rule_pop() is not carried over: stage C has no rate rule, so nothing reads it.   # L2D_C.6afix

# ---- the script ----------------------------------------------------------------------------------------------------------------------------
if (sys.nframe() == 0L) {
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
  source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_l2d_a4n_task_common.R"))                # (1) kn_guard, patched code and library, simulators, kn_guard again   # L2D-A4n change
  source(file.path(KN_STUDY, "R", "kn_split_guard.R"))                                       # (2) sources (no package is loaded here)
  source(file.path(KN_STUDY, "R", "kn_l2d_cpl_landscape.R"))   # [L2D_C.4] L2D_C.6afix
  source(file.path(KN_STUDY, "R", "kn_l2d_a4n_tables.R"))   # L2D-A4n change
  source(file.path(KN_STUDY, "R", "kn_run2_truth_lib.R"))                                    # [L2D_C.4] stage M1 got it through the rate plug-in file; stage C sources it itself
  source(file.path(KN_STUDY, "R", "kn_measures.R"))
  args <- commandArgs(trailingOnly = TRUE)
  if (length(args) != 2L) stop("usage: kn_l2d_a4n_truth_task.R TABLE TASK", call. = FALSE)   # L2D-A4n change
  table_file <- if (grepl("^/", args[[1L]])) args[[1L]] else file.path(KN_STUDY, args[[1L]])
  task_no <- as.integer(args[[2L]])
  truth_files <- file.path(KN_STUDY, "R", c("kn_l2d_a4n_truth_task.R", "kn_l2d_a4n_tables.R", "kn_l2d_cpl_landscape.R",   # L2D-A4n change
                                            "kn_run2_truth_lib.R", "kn_run2_lib.R", "kn_measures.R", "kn_split_guard.R"))   # [L2D_C.4]   # L2D_C.6afix   # L2D-A4n change
  code_hash <- kn_run2_sha_text(c(kn_code_hash(file.path(KN_STUDY, "R", "kn_l2d_a4n_truth_task.R")),   # L2D-A4n change
                                  vapply(truth_files, function(f) digest::digest(file = f, algo = "sha256"), "")))
  design_tabs <- Sys.getenv("KN_CPL_DESIGN_DIR", "")                                         # [L2D_C.4] tests point the guard's lookup at synthetic design tables; empty = the study's own
  tab <- kn_split_guard_start(table_file, tables_dir = if (nzchar(design_tabs)) design_tabs else NULL); kn_run2_assert_guard()   # (3) kn_split_guard_start(): LAST setup step   # [L2D_C.4] L2D_C.6afix
  if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)
  out_root <- Sys.getenv("KN_L2D_CPL_TRUTH", file.path(KN_OUT, "l2d_a4n_truths"))   # L2D-A4n change
  ds_root <- Sys.getenv("KN_L2D_CPL_DATASETS", file.path(KN_OUT, "l2d_a4n_datasets"))   # L2D-A4n change
  pop_root <- Sys.getenv("KN_L2D_CPL_POPULATIONS", file.path(KN_OUT, "l2d_a4n_populations"))   # L2D-A4n change
  kn_l2d_a4n_assert_out(out_root)   # L2D-A4n change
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
             tables_sha256 = digest::digest(file = file.path(KN_STUDY, "R", "kn_l2d_a4n_tables.R"), algo = "sha256"))   # L2D-A4n change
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
    else truth <- kn_l2d_cpl_truth_build(ds, pop, row)   # [L2D_C.4] L2D_C.6afix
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
    message("kn_l2d_a4n_truth_task: ", if (code == KR2$exit_guard) "GUARD REFUSAL (stop rule of PLAN 13): " else "", conditionMessage(r))   # L2D-A4n change
    quit(status = code)
  }
}
