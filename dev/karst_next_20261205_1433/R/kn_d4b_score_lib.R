# kn_d4b_score_lib.R -- the score part of D4b-tab (step 1.5 of PLAN_Ver6 11.4; design/D1b_OL1B.md, revision 1 with F2
# decided, sha256 4fc848b0..., sections 3, 4, 5): the O-L1b label and fields in the per-fit score records of gate G-B1.
#
# What is new against stage 2 (R/kn_d4_score_lib.R, which is sourced and NOT edited; stage-2 outputs do not change):
#   * kd4b_oracle_fields(): the oracle fields of RECORD_SPEC 11 and 13 read with exact names only ([[ , exact = TRUE]]).
#     Finding F5 of log/D2b_A.md: the stage-2 reader kd4_oracle_fields() uses `o$\`O-L1\``, and R's partial `$` matching
#     returns `o$"O-L1b"` on an O-L1b record (no element "O-L1", one name that begins with it). Here the O-L1 columns of an
#     O-L1b record are NA and the O-L1b fields have their own columns (acts_O_L1b, l1b_*). On a record without O-L1b the
#     stage-2 columns are identical to kd4_oracle_fields() (tested).
#   * kd4b_score_fit(): kd4_score_fit() (stage 2, unchanged: the same measures, km_fit_measures of R/kn_measures.R) with the
#     oracle fields above and the record fields that gate G-B1's identity check needs (D2b-A ruling 1, second part):
#     extra$build_sha256, extra$patch_sha256, extra$frame_sha256, the fit's method_hash and runner_hash, extra$d2b_version,
#     extra$record_spec (RECORD_SPEC 13.1), extra$identity_gate$gate_sha256. Read with [[ ]] only.
#   * The score records of D4b go to their own folder (<run2 root>/scores_d4b/karst/<rate_id>/<fit id>__score.rds), so the
#     stage-2 score records (<run2 root>/scores/...) are never touched; the four variants of G-B1 (O-L1b, O-L1b+B7b and the
#     reused stage-2 fits default and B7b) are scored by one code (one code hash in the G-B1 tables).
#
# Pure functions on objects already in memory: no read, no write. Needs, sourced by the caller: R/kn_measures.R,
# R/kn_run2_lib.R, R/kn_d4_score_lib.R.

KD4B <- list(
  version = "D4b-tab Ver1",
  purpose = "D4b-tab",
  score_dir = "scores_d4b",                                              # beside stage 2's "scores" (never written by D4b)
  variants = c("O-L1b", "O-L1b+B7b"),                                    # design/D1b_OL1B.md 3
  reused = c("default", "B7b"),                                          # note 5: stage-2 fits reused (oracle arm; r1 "both")
  groups = c("chr", "ctx", "iso"),                                       # note 2: the groups where O-L1b is defined
  options = c("O-L1", "O-L1b", "O-L2", "O-L3", "O-L4", "B7b"),           # RECORD_SPEC 13: oracle$options of an O-L1b record
  # the O-L1b fields of RECORD_SPEC 13 kept per fit (column l1b_<name>); the statistics table of D1 9.3 takes acts, n_wide,
  # n_wide_marked, n_odd_steps, n_marked, n_wide_observed, reference_wide (note 3); the others are kept for REP-2b
  l1b_num = c("n_wide", "n_wide_marked", "n_odd_steps", "n_odd_two", "n_marked", "n_marked_observed", "n_wide_observed",
              "n_wide_major", "n_wide_up", "n_wide_down", "n_large", "n_event_steps", "n_large_unmarked", "n_large_same",
              "n_steps", "n_pairs", "theta"),
  l1b_lgl = c("reference_wide", "reference_marked", "acts"),
  l1b_chr = c("mark_kind", "mark_expected")
)

# The score file of a D4b score row: <run2 root>/scores_d4b/<method>/<rate_id>/<score id>.rds (the score id is
# <fit id>__score, so the name begins with the fit id, which begins with the data set id: rule 5).
kd4b_score_file <- function(run2_root, row) file.path(run2_root, KD4B$score_dir, row$method, row$rate_id, paste0(row$row_id, ".rds"))

.kd4b_num <- function(x) if (length(x) == 1L && is.numeric(x)) as.numeric(x) else NA_real_
.kd4b_lgl <- function(x) if (length(x) == 1L && !is.null(x) && is.logical(x)) x else NA
.kd4b_chr <- function(x) if (length(x) == 1L && !is.null(x) && !is.na(x)) as.character(x) else NA_character_
.kd4b_get <- function(x, k) if (is.list(x)) x[[k, exact = TRUE]] else NULL

# The oracle fields of a fit record, exact names only (F5). Columns 1-17 are those of kd4_oracle_fields() in the same order
# and meaning (stage 2); then acts_O_L1b, the O-L1b fields (l1b_*), the O-L1b frame hash and n_states.
kd4b_oracle_fields <- function(extra) {
  o <- .kd4b_get(extra, "oracle")
  acts <- .kd4b_get(o, "acts")
  if (is.null(acts)) acts <- logical(0)
  act <- function(opt) if (opt %in% names(acts)) as.logical(acts[[opt]]) else NA
  g <- .kd4b_get(o, "major_gap"); l1 <- .kd4b_get(o, "O-L1"); l4 <- .kd4b_get(o, "O-L4"); l1b <- .kd4b_get(o, "O-L1b")
  dom <- .kd4b_get(o, "domain")
  fs <- .kd4b_get(extra, "oracle_frame_sha256")
  out <- data.frame(acts_O_L1 = act("O-L1"), acts_O_L2 = act("O-L2"), acts_O_L3 = act("O-L3"), acts_O_L4 = act("O-L4"),
                    acts_B7b = act("B7b"), n_options = length(acts),
                    acts_all_false = if (length(acts)) !any(acts %in% TRUE) else NA,
                    n_wide = .kd4b_num(.kd4b_get(l1, "n_wide")), n_wide_driver = .kd4b_num(.kd4b_get(l1, "n_wide_driver")),
                    l4_n_listed = .kd4b_num(.kd4b_get(l4, "n_listed")),
                    gap_n_major = .kd4b_num(.kd4b_get(g, "n_major")), gap_n_listed = .kd4b_num(.kd4b_get(g, "n_listed")),
                    gap_n_gap = .kd4b_num(.kd4b_get(g, "n_gap")), gap_median_abs = .kd4b_num(.kd4b_get(g, "median_abs")),
                    gap_max_abs = .kd4b_num(.kd4b_get(g, "max_abs")),
                    gap_reference_is_major = .kd4b_lgl(.kd4b_get(g, "reference_is_major")),
                    rebuild_gradient = .kd4b_num(.kd4b_get(extra, "rebuild_gradient")),
                    acts_O_L1b = act("O-L1b"),
                    stringsAsFactors = FALSE)
  for (k in KD4B$l1b_num) out[[paste0("l1b_", k)]] <- .kd4b_num(.kd4b_get(l1b, k))
  for (k in KD4B$l1b_lgl) out[[paste0("l1b_", k)]] <- .kd4b_lgl(.kd4b_get(l1b, k))
  for (k in KD4B$l1b_chr) out[[paste0("l1b_", k)]] <- .kd4b_chr(.kd4b_get(l1b, k))
  out$l1b_frame_sha256 <- if (!is.null(fs) && "O-L1b" %in% names(fs)) .kd4b_chr(fs[["O-L1b"]]) else NA_character_
  out$n_states <- .kd4b_num(.kd4b_get(dom, "n_states"))
  out
}

# One D4b score record: kd4_score_fit() of stage 2 (identity, status, truth flag, measures through km_fit_measures, the
# stage-2 gate fields, code hash, input sha256), with kd4b_oracle_fields() in place of the stage-2 oracle fields and the
# fields of the G-B1 identity check. Stops (a defect) as kd4_score_fit does, and when an O-L1b record does not name O-L1b
# in its options (a record of another variant filed under an O-L1b id).
kd4b_score_fit <- function(fit, trec, edges, row, code_hash, inputs) {
  s <- kd4_score_fit(fit, trec, edges, row, code_hash, inputs)
  ex <- fit[["extra", exact = TRUE]]
  s$oracle <- kd4b_oracle_fields(ex)
  if (row$variant %in% KD4B$variants) {
    # a recorded error without the oracle block is still scored (an outcome); any other O-L1b record must set O-L1b
    opts <- .kd4b_get(.kd4b_get(ex, "oracle"), "options")
    if ((identical(s$status, "ok") || !is.null(opts)) && !("O-L1b" %in% names(opts) && isTRUE(opts[["O-L1b"]])))
      stop(sprintf("the fit record of %s is filed as %s but does not set the option O-L1b", row$fit_id, row$variant), call. = FALSE)
  }
  gate <- .kd4b_get(ex, "identity_gate")
  s$fit_build_sha256 <- .kd4b_chr(.kd4b_get(ex, "build_sha256"))
  s$fit_patch_sha256 <- .kd4b_chr(.kd4b_get(ex, "patch_sha256"))
  s$fit_frame_sha256 <- .kd4b_chr(.kd4b_get(ex, "frame_sha256"))
  s$fit_method_hash <- .kd4b_chr(fit[["method_hash", exact = TRUE]])
  s$fit_runner_hash <- .kd4b_chr(fit[["runner_hash", exact = TRUE]])
  s$fit_d2b_version <- .kd4b_chr(.kd4b_get(ex, "d2b_version"))
  s$fit_extra_record_spec <- .kd4b_chr(.kd4b_get(ex, "record_spec"))
  s$gate_sha256 <- .kd4b_chr(.kd4b_get(gate, "gate_sha256"))
  s$d4tab_version <- KD4B$version
  s$d4b_purpose <- KD4B$purpose
  s
}

# The fields a D4b score record adds to the stage-2 identity columns of a statistics row (kd4b_stats_row).
KD4B$fit_cols <- c("fit_build_sha256", "fit_patch_sha256", "fit_frame_sha256", "fit_method_hash", "fit_runner_hash",
                   "fit_d2b_version", "fit_extra_record_spec", "gate_sha256")

# The D4b score task table: kd4_score_table() of stage 2 on the fit rows of G-B1 (purpose set to D4b-tab). `fits`: rbind of
# the development rows of the O-L1b task table (R/kn_d4b_make_tasks.R) and of the stage-2 fit tables that hold the reused
# fits (tasks_run2_fit_baseline.tsv: default; tasks_run2_fit_d4.tsv: B7b). Keeps: every O-L1b row; the default fits of the
# oracle arm (arm "oracle"; at r1 "both") and the B7b fits of the same data sets. Stops unless every data set has exactly the
# four variants (one row each): no pair can then miss a planned partner by construction of the table.
kd4b_score_rows <- function(fits) {
  x <- fits[fits$kind == "fit" & fits$method == "karst" & fits$n_tp == 2L, , drop = FALSE]
  ol1b <- x[x$variant %in% KD4B$variants, , drop = FALSE]
  if (!nrow(ol1b)) stop("no O-L1b row in the fit tables (give the O-L1b task table)", call. = FALSE)
  ds <- unique(ol1b$dataset_id)
  reuse <- x[x$dataset_id %in% ds & x$variant %in% KD4B$reused & x$arm %in% c("oracle", "both"), , drop = FALSE]
  y <- rbind(ol1b, reuse)
  y <- y[!duplicated(y$row_id), , drop = FALSE]
  per <- table(factor(y$dataset_id, levels = ds), factor(y$variant, levels = c(KD4B$reused, KD4B$variants)))
  bad <- rownames(per)[apply(per, 1L, function(r) any(r != 1L))]
  if (length(bad)) stop(sprintf("%d data set(s) do not have exactly one row of each of default, B7b, O-L1b, O-L1b+B7b (first: %s); give the baseline and D4 fit tables",
                                length(bad), bad[1L]), call. = FALSE)
  y
}
kd4b_score_table <- function(fits) {
  tab <- kd4_score_table(kd4b_score_rows(fits))
  tab$purpose <- KD4B$purpose
  bad <- !(km_group_of(tab$condition_id) %in% KD4B$groups)
  if (any(bad)) stop(sprintf("a D4b score row outside chr, ctx, iso (first: %s); O-L1b is defined there only (note 2)", tab$fit_id[bad][1L]), call. = FALSE)
  kd4_check_score_table(tab)
  tab
}
