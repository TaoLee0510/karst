# kn_d5t_score_lib.R -- the score part of D5-tab (step 2.6a of PLAN_Ver6 11.4): the L2 labels and fields in per-fit score
# records, and the score task tables of the three table stages (nd: the calibration pass; d8; de8). Specification
# design/D5_L2.md (revision 1, sha256 e8727031...) sections 7 to 11; records design/RECORD_SPEC.md 4, 11, 14.
#
# What is new against stage 2 and stage 2b (R/kn_d4_score_lib.R and R/kn_d4b_score_lib.R are sourced and NOT edited):
#   * kd5t_score_fit(): kd4b_score_fit() (the same measures, km_fit_measures of R/kn_measures.R through kd4_score_fit; the
#     oracle fields read with exact names) with the L2 fields of RECORD_SPEC 14 (extra$l2, read with exact names: column
#     prefix l2_), the purpose of the fit row, its interval and depth, extra$calibration_sha256, the L2 build its gate names,
#     and the true event chromosomes of the data set (from the truth object's edge table: the chromosomes of the edges whose
#     two ends have different driver multipliers, D1 3.1 "event"), so that "a moved or released chromosome is a true driver"
#     (note 9.2 beside; note 11) is decided at scoring from the truth object and nothing else.
#   * The variant of a record is its own `variant` (an L2 name); a crossing's extra$oracle$variant is stage 2's name (B7b or
#     O-L2) and is never used as the label (log/D6.md open point 3).
#   * Score records go to <run2 root>/scores_d5/karst/<rate_id>/<fit id>__score.rds: stage 2's scores/ and stage 2b's
#     scores_d4b/ are never written. Every fit (L2, the default fits of E2, the stage-2 B7b and O-L2 references) is scored by
#     this one code, so a table holds one score code hash.
#   * The run record compares (cmp:row_md5) the fit's identity only (score id, fit id, data set, method, arm, variant, rate,
#     beta given): a fit scored for one stage's table is skipped, not rescored, when it is a row of a later stage's table.
#
# Pure functions on objects already in memory: no read, no write. Needs, sourced by the caller: R/kn_measures.R,
# R/kn_run2_lib.R, R/kn_d4_score_lib.R, R/kn_d4b_score_lib.R.

KD5S <- list(
  version = "D5-tab Ver1",
  purpose = "D5-tab",
  score_dir = "scores_d5",
  stages = c("cal", "d8", "de8"),
  nu_grid = c(5, 7, 10),
  cal_variants = c("L2-S-cal", "L2-T-nu5", "L2-T-nu7", "L2-T-nu10"),
  refs = c("B7b", "O-L2"),                                               # stage 2's references (D4 oracle arm; D8-ref default arm)
  # the L2 fields of a score record (RECORD_SPEC 14, "for the statistics table of step 2.6a"), one value each
  l2_num = c("nu", "tau", "max", "n_moved", "T1", "dof1", "r_max", "n_released", "n_stages", "n_test_error", "n_refit_error",
             "n_truth_events", "n_moved_true", "n_released_true"),
  l2_chr = c("form", "moved", "given", "chromosomes", "released", "stop", "test_status", "refit_status", "truth_events",
             "ol2_chromosomes", "status")
)

# The score file of a D5-tab score row (name = <fit id>__score.rds; it begins with the data set id: rule 5).
kd5t_score_file <- function(run2_root, row) file.path(run2_root, KD5S$score_dir, row$method, row$rate_id, paste0(row$row_id, ".rds"))

# The L2 variants of the frozen forms: "L2-S" (when tau is calibrated) and "L2-T-nu<nu>" (when nu is), each with +B7b, +O-L2.
kd5t_forms <- function(fz) c(if (identical(fz$tau_status, "calibrated")) "L2-S", if (identical(fz$nu_status, "calibrated")) paste0("L2-T-nu", fz$nu))
kd5t_is_l2 <- function(v) grepl("^L2-", v)
kd5t_form_of <- function(v) sub("[+](B7b|O-L2)$", "", v)

.kd5t_get <- function(x, k) if (is.list(x)) x[[k, exact = TRUE]] else NULL
.kd5t_num <- function(x) if (length(x) == 1L && (is.numeric(x) || is.logical(x)) && !is.null(x)) as.numeric(x) else NA_real_
.kd5t_chr <- function(x) if (length(x) == 1L && !is.null(x) && !is.na(x)) as.character(x) else NA_character_
.kd5t_set <- function(x) if (is.null(x) || !length(x)) "" else paste(sort(as.integer(x)), collapse = ",")

# The L2 fields of one fit record (one-row data frame; every column NA or "" where the record has no L2 block) and the true
# event chromosomes of the data set from `edges` (km_edge_truth of the truth object; NULL when the truth is missing).
kd5t_l2_fields <- function(extra, edges) {
  l2 <- .kd5t_get(extra, "l2")
  st <- .kd5t_get(l2, "stages")
  ev <- if (is.null(edges)) NA_character_ else .kd5t_set(unique(edges$chromosome[edges$event %in% TRUE]))
  evs <- if (is.na(ev) || !nzchar(ev)) integer(0) else as.integer(strsplit(ev, ",", fixed = TRUE)[[1L]])
  moved <- .kd5t_get(l2, "moved"); rel <- .kd5t_get(l2, "released")
  ol2 <- .kd5t_get(.kd5t_get(.kd5t_get(extra, "oracle"), "O-L2"), "chromosomes")
  out <- data.frame(
    l2_form = .kd5t_chr(.kd5t_get(l2, "form")), l2_status = .kd5t_chr(.kd5t_get(l2, "status")),
    l2_nu = .kd5t_num(.kd5t_get(l2, "nu")), l2_tau = .kd5t_num(.kd5t_get(l2, "tau")), l2_max = .kd5t_num(.kd5t_get(l2, "max")),
    l2_n_moved = .kd5t_num(.kd5t_get(l2, "n_moved")), l2_moved = if (is.null(l2) || is.null(moved)) NA_character_ else .kd5t_set(moved),
    l2_given = if (is.null(l2)) NA_character_ else .kd5t_set(.kd5t_get(l2, "given")),
    l2_chromosomes = if (is.null(l2)) NA_character_ else .kd5t_set(.kd5t_get(l2, "chromosomes")),
    l2_T1 = .kd5t_num(.kd5t_get(l2, "T1")), l2_dof1 = .kd5t_num(.kd5t_get(l2, "dof1")), l2_stop = .kd5t_chr(.kd5t_get(l2, "stop")),
    l2_n_stages = if (is.data.frame(st)) nrow(st) else NA_real_,
    l2_test_status = if (is.data.frame(st) && nrow(st)) paste(st$status, collapse = ",") else NA_character_,
    l2_n_test_error = if (is.data.frame(st)) sum(!(st$status %in% "ok")) else NA_real_,
    l2_refit_status = if (is.data.frame(st) && nrow(st)) paste(st$refit_status, collapse = ",") else NA_character_,
    l2_n_refit_error = if (is.data.frame(st)) sum(st$refit_status %in% "error") else NA_real_,
    l2_r_max = .kd5t_num(.kd5t_get(l2, "r_max")), l2_n_released = .kd5t_num(.kd5t_get(l2, "n_released")),
    l2_released = if (is.null(l2) || is.null(rel)) NA_character_ else .kd5t_set(rel),
    l2_truth_events = ev, l2_n_truth_events = if (is.na(ev)) NA_real_ else length(evs),
    l2_n_moved_true = if (is.null(moved) || is.na(ev)) NA_real_ else sum(as.integer(moved) %in% evs),
    l2_n_released_true = if (is.null(rel) || is.na(ev)) NA_real_ else sum(as.integer(rel) %in% evs),
    l2_ol2_chromosomes = if (is.null(ol2)) NA_character_ else .kd5t_set(ol2),
    stringsAsFactors = FALSE)
  out
}

# One D5-tab score record: kd4b_score_fit() (stage 2b; the measures of D1 through kd4_score_fit) with the L2 fields and the
# fields of the D5-tab identity checks. Stops (a defect) as kd4_score_fit does, and when an L2 record names another variant in
# extra$l2 than its row (form T and nu, form S), or a crossing's oracle block names another option than its row.
kd5t_score_fit <- function(fit, trec, edges, row, code_hash, inputs) {
  s <- kd4b_score_fit(fit, trec, edges, row, code_hash, inputs)
  ex <- fit[["extra", exact = TRUE]]
  s$l2 <- kd5t_l2_fields(ex, edges)
  v <- row$variant
  if (kd5t_is_l2(v)) {
    f <- s$l2$l2_form; core <- kd5t_form_of(v)
    want <- if (startsWith(core, "L2-T")) "T" else "S"
    if (!is.na(f) && !identical(f, want)) stop(sprintf("the fit record of %s is filed as %s but its extra$l2 is of form %s", row$fit_id, v, f), call. = FALSE)
    if (want == "T" && !is.na(s$l2$l2_nu) && s$l2$l2_nu != as.numeric(sub("^L2-T-nu", "", core)))
      stop(sprintf("the fit record of %s names nu %s", row$fit_id, format(s$l2$l2_nu)), call. = FALSE)
    cross <- regmatches(v, regexpr("(B7b|O-L2)$", v))
    if (grepl("[+]", v) && identical(s$status, "ok")) {
      ov <- .kd5t_chr(.kd5t_get(.kd5t_get(ex, "oracle"), "variant"))
      if (!identical(ov, cross)) stop(sprintf("the crossing %s carries the oracle block of %s", row$fit_id, ov), call. = FALSE)
    }
  }
  gate <- .kd5t_get(ex, "identity_gate")
  s$fit_purpose <- row$fit_purpose
  s$interval_days <- as.numeric(row$interval_days)
  s$depth <- as.numeric(row$depth)
  s$fit_calibration_sha256 <- .kd5t_chr(.kd5t_get(ex, "calibration_sha256"))
  s$gate_l2_build_sha256 <- .kd5t_chr(.kd5t_get(gate, "l2_build_sha256"))
  s$fit_d5_version <- .kd5t_chr(.kd5t_get(ex, "d5_version"))
  s$d4tab_version <- KD5S$version
  s$d5t_purpose <- KD5S$purpose
  s
}

# The fields a D5-tab score record adds to the stage-2b statistics row (kd4b_stats_row).
KD5S$fit_cols <- c("fit_purpose", "interval_days", "depth", "fit_calibration_sha256", "gate_l2_build_sha256", "fit_d5_version")

# The md5 the run record of a score compares (cmp:row_md5): the fit's identity, never the stage's task or chunk number.
kd5t_row_md5 <- function(row) {
  digest::digest(paste(row$row_id, row$fit_id, row$dataset_id, row$method, row$arm, row$variant, row$rate_id,
                       format(as.numeric(row$beta_fit), digits = 15), sep = "|"), algo = "md5", serialize = FALSE)
}

# ---- the score task tables of the three stages ---------------------------------------------------------------------

.kd5t_key <- function(x) paste(x$dataset_id, x$arm, sep = "|")

# Every (data set, arm) key in `keys` has exactly one row of each variant in `variants` among `x`; returns the reasons it does not.
.kd5t_exact <- function(x, keys, variants, what) {
  out <- character(0)
  for (v in variants) {
    k <- .kd5t_key(x[x$variant == v, , drop = FALSE])
    if (anyDuplicated(k)) out <- c(out, sprintf("%s: %s has %d (data set, arm) key(s) twice", what, v, sum(duplicated(k))))
    miss <- setdiff(keys, k)
    if (length(miss)) out <- c(out, sprintf("%s: %s lacks %d of the %d (data set, arm) keys (first: %s)", what, v, length(miss), length(keys), miss[1L]))
    extra <- setdiff(k, keys)
    if (length(extra)) out <- c(out, sprintf("%s: %s has %d key(s) outside the stage (first: %s)", what, v, length(extra), extra[1L]))
  }
  out
}

# The fit rows a stage scores, from the development rows of the fit tables given (rbind, with `fit_table`). `fz`:
# kn_d5_frozen() (NULL before the freeze; needed for d8 and de8). Returns the rows (with fit_purpose, interval_days, depth)
# or stops with every reason the tables do not have the stage's composition:
#   cal  the CAL-S and CAL-T rows (L2-S-cal, L2-T-nu5, -nu7, -nu10 on the null set in both arms: 2,160 keys) and E2's default
#        fit of each of their keys: exactly one row of each of the five variants per key.
#   d8   the forms of the freeze. Null keys (the L2-S D8-null rows, or for L2-T alone the CAL-T rows of the frozen nu): the
#        default and each form's null record (L2-S: purpose D8-null; L2-T-nu<nu>: purpose CAL-T, note 8.3). Gain keys (the
#        D8-gain rows): the default, each form, form+B7b, form+O-L2, and stage 2's B7b and O-L2 alone (oracle arm and r1:
#        the stage-2 D4 table; default arm: the D8 references): exactly one of each per key.
#   de8  the forms of the freeze that have DE8 rows (purpose "DE8"): for each, its null records (as d8), its D8-gain records
#        and its DE8 records cover the keys of E2's default fits of two-time-point data sets exactly once (note 10.1: DE8 =
#        every two-time-point development data set less the null set and the D8 gain rows); the default of every key.
kd5t_stage_rows <- function(stage, fits, fz = NULL) {
  if (!(stage %in% KD5S$stages)) stop("unknown stage ", stage, call. = FALSE)
  need <- c("row_id", "kind", "purpose", "method", "arm", "variant", "dataset_id", "rate_id", "n_tp", "split", "beta_own", "beta_fit", KR2$id_fields)
  miss <- setdiff(need, names(fits))
  if (length(miss)) stop("the fit tables lack: ", paste(miss, collapse = ", "), call. = FALSE)
  x <- fits[fits$kind == "fit" & fits$method == "karst" & fits$n_tp == 2L, , drop = FALSE]
  x$fit_purpose <- x$purpose
  def_all <- x[x$variant == "default", , drop = FALSE]
  probs <- character(0)
  if (stage == "cal") {
    l2 <- x[x$purpose %in% c("CAL-S", "CAL-T") & x$variant %in% KD5S$cal_variants, , drop = FALSE]
    if (!nrow(l2)) stop("no CAL-S or CAL-T row in the fit tables (give tasks_d5_cal.tsv)", call. = FALSE)
    keys <- unique(.kd5t_key(l2))
    def <- def_all[.kd5t_key(def_all) %in% keys, , drop = FALSE]
    y <- rbind(l2, def)
    probs <- .kd5t_exact(y, keys, c(KD5S$cal_variants, "default"), "cal")
  } else {
    if (is.null(fz)) stop("stage ", stage, " needs the frozen calibration", call. = FALSE)
    forms <- kd5t_forms(fz)
    if (!length(forms)) stop("neither form is calibrated (design/D5_L2.md 7.3)", call. = FALSE)
    null_of <- function(f) if (f == "L2-S") x[x$variant == "L2-S" & x$purpose == "D8-null", , drop = FALSE] else
      x[x$variant == f & x$purpose == "CAL-T", , drop = FALSE]
    gain_of <- function(v) x[x$variant == v & x$purpose %in% c("D8-gain", "D8-crossed"), , drop = FALSE]
    if (stage == "d8") {
      nulls <- do.call(rbind, lapply(forms, null_of))
      gains <- do.call(rbind, lapply(c(forms, paste0(forms, "+B7b"), paste0(forms, "+O-L2")), gain_of))
      if (is.null(gains) || !nrow(gains)) stop("no D8-gain or D8-crossed row in the fit tables (give tasks_d5_d8.tsv)", call. = FALSE)
      null_keys <- unique(.kd5t_key(nulls)); gain_keys <- unique(.kd5t_key(gains[gains$variant %in% forms, , drop = FALSE]))
      refs <- x[x$variant %in% KD5S$refs & .kd5t_key(x) %in% gain_keys &
                ((x$purpose == "D8-ref" & x$arm == "default") | (x$purpose == "D4" & x$arm %in% c("oracle", "both"))), , drop = FALSE]
      def <- def_all[.kd5t_key(def_all) %in% c(null_keys, gain_keys), , drop = FALSE]
      y <- rbind(nulls, gains, refs, def)
      probs <- c(.kd5t_exact(y[y$purpose %in% c("D8-null", "CAL-T") | (y$variant == "default" & .kd5t_key(y) %in% null_keys), , drop = FALSE],
                             null_keys, c("default", forms), "d8 null"),
                 .kd5t_exact(y[!(y$purpose %in% c("D8-null", "CAL-T")) & .kd5t_key(y) %in% gain_keys, , drop = FALSE], gain_keys,
                             c("default", forms, paste0(forms, "+B7b"), paste0(forms, "+O-L2"), KD5S$refs), "d8 gain"))
      if (length(intersect(null_keys, gain_keys))) probs <- c(probs, "a key is both a null key and a gain key")
    } else {
      de <- x[x$purpose == "DE8" & x$variant %in% forms, , drop = FALSE]
      if (!nrow(de)) stop("no DE8 row of a calibrated form in the fit tables (give the DE8 task tables)", call. = FALSE)
      forms <- intersect(forms, unique(de$variant))
      keys <- unique(.kd5t_key(def_all))
      per <- lapply(forms, function(f) rbind(null_of(f), x[x$variant == f & x$purpose == "D8-gain", , drop = FALSE], de[de$variant == f, , drop = FALSE]))
      y <- rbind(do.call(rbind, per), def_all)
      probs <- .kd5t_exact(y, keys, c("default", forms), "de8")
    }
  }
  if (length(probs)) stop(paste(c(sprintf("the fit tables do not have the composition of stage %s:", stage), paste0("  - ", probs)), collapse = "\n"), call. = FALSE)
  # interval and depth of the data set: from the L2 rows (the D5 tables carry them); every key of the stage has one
  src <- y[!is.na(suppressWarnings(as.numeric(y$interval_days))) & y$variant != "default", , drop = FALSE]
  m <- match(y$dataset_id, src$dataset_id)
  if (anyNA(m)) stop(sprintf("%d row(s) of data sets with no L2 row to take the interval from (first: %s)", sum(is.na(m)), y$row_id[is.na(m)][1L]), call. = FALSE)
  y$interval_days <- as.numeric(src$interval_days[m]); y$depth <- as.numeric(src$depth[m])
  y
}

# The D5-tab score task table of a stage: kd4_score_table() of stage 2 on the stage's rows (one data set per chunk), purpose
# D5-tab, with fit_purpose, interval_days and depth; checked as stage 2's (kd4_check_score_table).
kd5t_score_table <- function(stage, fits, fz = NULL) {
  y <- kd5t_stage_rows(stage, fits, fz)
  tab <- kd4_score_table(y)
  m <- match(tab$fit_id, y$row_id)
  tab$fit_purpose <- y$fit_purpose[m]; tab$interval_days <- y$interval_days[m]; tab$depth <- y$depth[m]
  tab$purpose <- KD5S$purpose
  tab$stage <- stage
  kd4_check_score_table(tab)
  tab
}
