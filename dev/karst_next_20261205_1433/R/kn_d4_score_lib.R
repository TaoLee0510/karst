# kn_d4_score_lib.R -- the score part of package D's D4-tab code (PLAN_Ver5.md 8.2, 11.3): the score task table, the arm rule,
# paths, and one score record per fit. Split from R/kn_d4_lib.R in the fix round after D3-T (F11): only this file (with
# R/kn_d4_score.R, R/kn_measures.R, R/kn_run2_lib.R and the guards) is in the score code hash, so an edit of a table function
# (R/kn_d4_table_lib.R) never forces a rescoring.
#
# Pure functions on objects already in memory: no read, no write. The measures are D1's (R/kn_measures.R): kd4_score_fit calls
# km_fit_measures; nothing is re-implemented. Records: design/RECORD_SPEC.md. Needs, sourced by the caller: R/kn_measures.R,
# R/kn_run2_lib.R (KR2, kn_run2_out_file, kn_run2_id_ok).

# ---- 1. Constants -------------------------------------------------------------------------------------------------------

KD4 <- list(
  version = "D4-tab Ver2",
  kind = "score",
  purpose = "D4-tab",
  method = "karst",                                                     # D1 9.3: KARST fits only
  options = c("O-L1", "O-L2", "O-L3", "O-L4", "B7b"),                   # the options of an oracle fit (RECORD_SPEC 11, oracle$acts)
  measures_note = "design/D1_MEASURES.md Ver3"                          # the note in force; km_rules$version is the code's rule version
)

# ---- 2. The score task table ---------------------------------------------------------------------------------------------

# The score task table from the development rows of the fit task tables of RUN-2 (R/kn_run2_make_tables.R): one row per
# KARST fit of a two-time-point data set; `chunk` numbers the data sets (one Slurm task scores every fit of one data set);
# `task` numbers the rows (1..n, one per fit, as RUN-2's tables). `fits`: rbind of the fit tables' development rows (with a
# column `fit_table`, the basename of the table each row came from).
kd4_score_table <- function(fits) {
  need <- c("row_id", "kind", "method", "arm", "variant", "dataset_id", "rate_id", "n_tp", "split", KR2$id_fields)
  miss <- setdiff(need, names(fits))
  if (length(miss)) stop("the fit tables lack: ", paste(miss, collapse = ", "), call. = FALSE)
  x <- fits[fits$kind == "fit" & fits$method == KD4$method & fits$n_tp == 2L, , drop = FALSE]
  if (!nrow(x)) stop("no KARST fit of a two-time-point data set in the fit tables", call. = FALSE)
  if (anyDuplicated(x$row_id)) stop("a KARST fit id occurs in more than one row (first: ", x$row_id[duplicated(x$row_id)][1L], ")", call. = FALSE)
  kd4_assert_arms(data.frame(arm = x$arm, rate_level = x$rate_id, row_id = x$row_id))
  ds <- sort(unique(x$dataset_id), method = "radix")
  vo <- factor(x$variant, levels = unique(c(km_variants, sort(unique(x$variant)))))
  o <- order(match(x$dataset_id, ds), vo, x$arm, method = "radix")
  x <- x[o, , drop = FALSE]
  out <- data.frame(task = seq_len(nrow(x)), chunk = match(x$dataset_id, ds), row_id = paste0(x$row_id, "__score"),
                    kind = KD4$kind, purpose = KD4$purpose, x[, KR2$id_fields], n_tp = x$n_tp, method = x$method,
                    arm = x$arm, variant = x$variant, beta_own = x$beta_own, beta_fit = x$beta_fit, fit_id = x$row_id,
                    fit_table = if ("fit_table" %in% names(x)) x$fit_table else NA_character_, stringsAsFactors = FALSE)
  rownames(out) <- NULL
  kd4_check_score_table(out)
  out
}

# Checks a score task table (development rows): kind, method, ids (rule 5), one data set per chunk and one chunk per data
# set, the arm rule (D3 R2), two time points only.
kd4_check_score_table <- function(tab) {
  need <- c("task", "chunk", "row_id", "kind", "method", "arm", "variant", "dataset_id", "rate_id", "n_tp", "fit_id", "split")
  miss <- setdiff(need, names(tab))
  if (length(miss)) stop("the score table lacks: ", paste(miss, collapse = ", "), call. = FALSE)
  if (!nrow(tab)) stop("an empty score table", call. = FALSE)
  if (!all(tab$kind == KD4$kind) || !all(tab$method == KD4$method)) stop("a score table holds kind 'score' and method 'karst' only", call. = FALSE)
  if (anyDuplicated(tab$row_id) || anyDuplicated(tab$task)) stop("duplicate row ids or task numbers in the score table", call. = FALSE)
  if (!all(tab$row_id == paste0(tab$fit_id, "__score"))) stop("a score id is not <fit id>__score", call. = FALSE)
  if (!all(startsWith(tab$fit_id, paste0(tab$dataset_id, "__")))) stop("a fit id does not begin with its data set id (rule 5)", call. = FALSE)
  if (!all(kn_run2_id_ok(tab$row_id))) stop("a score id holds a character outside [A-Za-z0-9_.+-]", call. = FALSE)
  if (!all(tab$n_tp == 2L)) stop("package D scores two-time-point data sets only (D1 1)", call. = FALSE)
  if (!all(tab$split == "development")) stop("a row of the score table is not development", call. = FALSE)
  per_chunk <- tapply(tab$dataset_id, tab$chunk, function(v) length(unique(v)))
  per_ds <- tapply(tab$chunk, tab$dataset_id, function(v) length(unique(v)))
  if (any(per_chunk != 1L) || any(per_ds != 1L)) stop("a chunk must hold exactly one data set, and a data set one chunk", call. = FALSE)
  kd4_assert_arms(data.frame(arm = tab$arm, rate_level = tab$rate_id, row_id = tab$row_id))
  invisible(TRUE)
}

# D3 re-check 1, R2 (carry row): arm "both" occurs only at r1 (and in the true-landscape reference, which is no fit), and an
# r1 fit is always filed "both" (RECORD_SPEC 1; kn_run2_arm_key). Stops otherwise. `x`: arm, rate_level and an id column.
kd4_assert_arms <- function(x) {
  id <- if ("row_id" %in% names(x)) x$row_id else if ("fit_id" %in% names(x)) x$fit_id else seq_len(nrow(x))
  bad <- (x$arm %in% "both") != (x$rate_level %in% "r1")
  if (any(bad)) {
    stop(sprintf("arm 'both' must occur exactly at r1 (D3 R2; RECORD_SPEC 1): %d row(s) break it (first: %s, arm %s, rate %s)",
                 sum(bad), id[bad][1L], x$arm[bad][1L], x$rate_level[bad][1L]), call. = FALSE)
  }
  invisible(TRUE)
}

# Paths. A fit record and a truth record are where RUN-2 writes them (kn_run2_out_file); a score record is
# <run2 root>/scores/karst/<rate_id>/<fit id>__score.rds (its name begins with the fit id, which begins with the data set id).
kd4_fit_file <- function(run2_root, row) kn_run2_out_file(run2_root, list(kind = "fit", method = row$method, rate_id = row$rate_id, row_id = row$fit_id))
kd4_truth_file <- function(run2_root, row) kn_run2_out_file(run2_root, list(kind = "truth", method = "truth", rate_id = row$rate_id, row_id = paste0(row$dataset_id, "__truth")))
kd4_score_file <- function(run2_root, row) kn_run2_out_file(run2_root, row)

# ---- 3. One score record per fit ----------------------------------------------------------------------------------------

.kd4_num <- function(x) if (length(x) == 1L && !is.null(x) && is.numeric(x)) as.numeric(x) else NA_real_
.kd4_lgl <- function(x) if (length(x) == 1L && !is.null(x) && is.logical(x)) x else NA

# The oracle fields of a fit record (RECORD_SPEC 11: "the statistics table of D1 9.3 takes from here acts per option,
# n_listed, n_gap and the two gap values, n_wide and n_wide_driver, and rebuild_gradient"). A default fit of E2 has no
# oracle record: every field NA, n_options 0.
kd4_oracle_fields <- function(extra) {
  o <- if (is.list(extra)) extra$oracle else NULL
  acts <- if (is.list(o) && length(o$acts)) o$acts else logical(0)
  act <- function(opt) if (opt %in% names(acts)) as.logical(acts[[opt]]) else NA
  g <- if (is.list(o)) o$major_gap else NULL
  out <- data.frame(acts_O_L1 = act("O-L1"), acts_O_L2 = act("O-L2"), acts_O_L3 = act("O-L3"), acts_O_L4 = act("O-L4"),
                    acts_B7b = act("B7b"), n_options = length(acts),
                    acts_all_false = if (length(acts)) !any(acts %in% TRUE) else NA,
                    n_wide = .kd4_num(o$`O-L1`$n_wide), n_wide_driver = .kd4_num(o$`O-L1`$n_wide_driver),
                    l4_n_listed = .kd4_num(o$`O-L4`$n_listed),
                    gap_n_major = .kd4_num(g$n_major), gap_n_listed = .kd4_num(g$n_listed), gap_n_gap = .kd4_num(g$n_gap),
                    gap_median_abs = .kd4_num(g$median_abs), gap_max_abs = .kd4_num(g$max_abs),
                    gap_reference_is_major = .kd4_lgl(g$reference_is_major),
                    rebuild_gradient = .kd4_num(if (is.list(extra)) extra$rebuild_gradient else NULL),
                    stringsAsFactors = FALSE)
  out
}

# One score record (a list) for one fit record `fit` on the truth record `trec` (list(status, truth, ...) of
# R/kn_run2_truth.R). `row`: the score table row; `edges`: km_edge_truth(trec$truth) (computed once per data set; NULL when
# the truth object is missing). Stops (a defect, not an outcome) when the fit record is not the row's fit, or when a
# prediction is not on the truth object's node table.
kd4_score_fit <- function(fit, trec, edges, row, code_hash, inputs) {
  if (!identical(fit$dataset_id, row$dataset_id) || !identical(fit$fit_id, row$fit_id) || !identical(fit$method, row$method) ||
      !identical(fit$arm, row$arm) || !identical(fit$variant, row$variant)) {
    stop(sprintf("the fit record of %s is not the row's fit (data set, fit id, method, arm or variant differ)", row$fit_id), call. = FALSE)
  }
  # D3-T F10: the rate the fit was given is the rate planned (oracle arm and r1: the generating level; default arm: 5e-5)
  bg <- .kd4_num(fit[["beta_given"]]); bp <- as.numeric(row$beta_fit)
  if (!is.finite(bg) || !is.finite(bp) || abs(bg - bp) > 1e-12 * abs(bp)) {
    stop(sprintf("the fit record of %s was given the rate %s, the row plans %s", row$fit_id, format(bg, digits = 15), format(bp, digits = 15)), call. = FALSE)
  }
  truth <- trec$truth
  status <- if (is.null(fit$status) || is.na(fit$status)) NA_character_ else as.character(fit$status)
  # D3-T F1: the library of the fit and, for an oracle fit, the identity gate it ran under (read with [[ ]], never $)
  gate <- if (is.list(fit[["extra"]])) fit[["extra"]][["identity_gate"]] else NULL
  chr1 <- function(x) if (length(x) == 1L && !is.null(x) && !is.na(x)) as.character(x) else NA_character_
  ex <- fit$extra
  not_defined <- isTRUE(if (is.list(ex)) ex$not_defined else FALSE)
  measures <- NULL; note <- ""
  if (identical(status, "ok") && !not_defined) {
    if (is.null(truth)) {
      note <- "truth object missing (data set unusable)"
    } else if (is.null(fit$prediction)) {
      note <- "fit ok without a prediction on the nodes"
    } else {
      p <- fit$prediction
      if (!setequal(as.character(p$karyotype), as.character(truth$nodes$karyotype))) {
        stop(sprintf("the prediction of %s is not on the truth object's node table (%d predicted, %d nodes)", row$fit_id, nrow(p), nrow(truth$nodes)), call. = FALSE)
      }
      measures <- km_fit_measures(truth, p, edges)
      measures$dataset_id <- NULL
    }
  } else if (!identical(status, "ok") && !identical(status, "error")) {
    note <- paste("fit status", status)
  }
  list(score_id = row$row_id, fit_id = row$fit_id, dataset_id = row$dataset_id, population_id = row$population_id,
       base_seed = row$base_seed, base_id = row$base_seed, condition_id = row$condition_id, group = km_group_of(row$condition_id),
       set = row$set, rate_id = row$rate_id, rate_level = row$rate_id, generator = row$generator, design_id = row$design_id,
       split = row$split, method = row$method, arm = row$arm, arms_served = fit$arms_served, variant = row$variant,
       beta_given = .kd4_num(fit$beta_given),
       status = status, not_defined = not_defined, fit_message = if (is.null(fit$message)) "" else as.character(fit$message),
       convergence = .kd4_num(fit$convergence), seconds = .kd4_num(fit$seconds), peak_memory = .kd4_num(fit$peak_memory),
       memory_tier = if (is.null(fit$memory_tier)) NA_character_ else as.character(fit$memory_tier),
       map_status = if (is.null(fit$map_status)) NA_character_ else as.character(fit$map_status),
       prediction_on = if (is.null(fit$prediction_on)) NA_character_ else as.character(fit$prediction_on),
       truth_status = if (is.null(trec$status)) NA_character_ else as.character(trec$status),
       truth_valid = isTRUE(truth$truth_valid),                   # the object's flag = scored_fit (consequence 3); the table step joins consequence 4
       patches = if (is.null(truth)) NA_character_ else km_patches_stratum(truth$patches_crossed),
       score_note = note,
       oracle = kd4_oracle_fields(ex),
       measures = measures,
       fit_code_hash = if (is.null(fit$code_hash)) NA_character_ else as.character(fit$code_hash),
       fit_library_hash = chr1(fit[["library_hash"]]),
       gate_verdict = chr1(if (is.list(gate)) gate[["verdict"]] else NULL),
       gate_reference_library_hash_e2 = chr1(if (is.list(gate)) gate[["reference_library_hash_e2"]] else NULL),
       gate_oracle_build_sha256 = chr1(if (is.list(gate)) gate[["oracle_build_sha256"]] else NULL),
       fit_record_spec = if (is.null(fit$record_spec)) NA_character_ else as.character(fit$record_spec),
       score_code_hash = code_hash, measures_version = km_rules$version, measures_note = KD4$measures_note, d4tab_version = KD4$version,
       input_sha256 = inputs)
}
