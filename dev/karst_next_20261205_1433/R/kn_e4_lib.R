# kn_e4_lib.R -- forecast scores, deficit map, attribution tables and cause rule of package E (step E4; PLAN_Ver5 9.2, 11.3).
#
# Pure functions on objects already in memory. This file reads no file and writes no file: the readers are the scripts that
# source it (R/kn_e4_make_score_table.R, R/kn_e4_score.R, R/kn_e4_tables.R, R/kn_e4_make_att_tables.R), each behind the split
# guard (PLAN_Ver5 5, rules 1 to 7). The measures, the deficit rule and the cause rule are E1's (R/kn_forecast_measures.R,
# design/E1_FORECAST_MEASURES.md Ver4): this file calls fm_unit_measures, fm_check_run, fm_check_target, fm_replicate_mean,
# fm_group_of, fm_decides, fm_choose_comparator, fm_deficit, fm_cause, fm_pair, fm_stat_mean, fm_stat_rho, fm_rho_units,
# fm_spearman, fm_comparator_rows; it does not re-implement them. Records: design/RECORD_SPEC.md (it holds over E1 10).
# Needs, sourced by the caller in this order: R/kn_run2_lib.R (KR2, ids), R/kn_measures.R, R/kn_forecast_measures.R.
#
# Sections
#   1. constants and ids                    5. the deficit map (E1 8) and what is shown beside it (E1 5, 6, 8.3)
#   2. the score task table                 6. the attribution task tables (E1 9; PLAN 12)
#   3. one score record per forecast run    7. the cause rule (E1 9) on the attribution scores
#   4. units, consequence 4, the arm rule

# ---- 1. Constants and ids --------------------------------------------------------------------------------------------------

KE4 <- list(
  version = "E4 Ver1",
  kind = "score",
  purpose_score = "E4-score",
  purpose_att = "E4",
  horizons = c(11, 26, 70),                                             # E1 1
  # consequence 4 of DESIGN 11 for forecasts: the measure names of kn_dataset_flags (R/kn_rules_v4.R): forecast_h<i> for the
  # i-th target day, the target days in increasing order (11, 26, 70 days after the cutoff; DESIGN 7.5)
  cell_measure = c(`11` = "forecast_h1", `26` = "forecast_h2", `70` = "forecast_h3"),
  cell_label = "truth-invalid at this design",
  builds = c("alfak-dev", "alfak-main"),
  fc_methods = c("karst", "alfak-dev", "alfak-main", "ref_neutral", "ref_true_landscape"),
  no_change = "no_change",
  items = c("R_both", "R_fit", "R_forecast", "L_in", "L_out", "B7b", "S", "H"),      # E1 9, in this order
  rate_items = c("R_both", "R_fit", "R_forecast"),                                    # empty in the r1 groups
  att_variants = c("R_fit", "R_forecast", "B7b", "L_in", "L_out", "S", "H"),          # forecast variants of the attribution
  h_tag = c(`alfak-dev` = "H.alfak-dev", `alfak-main` = "H.alfak-main"),
  # a horizon the target record does not keep (RECORD_SPEC 12): the truth is not valid at the target day, or a used day has
  # no cells; the record does not say which, so the wording names neither (fix round 1, F11)
  not_scored = "not scored (horizon not kept by the target record)",
  missing_reason = "run missing (no completed forecast record)",              # id tags of item H (one run per build used)
  sets = c("controls", "patchy", "driver", "other"),
  classes = c("r1", "lit12", "lit34"),
  # PLAN 12 with item I on two-time-point designs only (E1 9 v3; D2 log; E3 R7): new B7b fits at most 8,316 (main lit1-3
  # two time points); forecast runs at most 2 x 10,164 + 4 x 14,344 + 11,736 (B7b on two time points) = 89,440 (= PLAN's 92,048
  # less 2,608 series B7b), plus one more H run per data set where the two deciding measures chose different builds (at most
  # 14,344 more; E4 reading 4, log/E4.md; main-session ruling 2026-12-12: sizes, not limits). Enforced by the table builder
  # (fix round 1, F5).
  bound_fits_new = 8316L,
  bound_fc = 89440L,
  bound_h_extra = 14344L,
  unit_values = c("log_score", "log_score_draw", "angle", "overlap_pred", "overlap_base", "cosine_pred", "cosine_base",
                  "euclidean_pred", "euclidean_base", "wasserstein_pred", "wasserstein_base", "pred0", "base", "coverage",
                  "win_overlap", "win_cosine", "win_euclidean", "win_wasserstein", "ratio")
)
KE4$groups <- as.vector(outer(KE4$sets, KE4$classes, paste, sep = "|"))

# A failed check of an E4 script: a defect (exit 1), never a recorded outcome.
ke4_defect <- function(msg) stop(structure(class = c("kn_run2_fail", "error", "condition"), list(message = msg, call = NULL, exit = 1L)))

# A fit id "<dataset_id>__fit__<method>__<arm>__<tag>" (RECORD_SPEC 1). Data set ids hold "__" themselves, so the id is read
# from the end. Returns a data frame (dataset_id, method, arm, tag); stops on an id of another form.
ke4_parse_fit_id <- function(id) {
  p <- strsplit(as.character(id), "__", fixed = TRUE)
  out <- lapply(seq_along(p), function(i) {
    x <- p[[i]]; n <- length(x)
    if (n < 5L || x[n - 3L] != "fit" || !(x[n - 2L] %in% KR2$fit_methods) || !(x[n - 1L] %in% KR2$arms))
      stop("not a fit id of RECORD_SPEC 1: ", id[i], call. = FALSE)
    data.frame(dataset_id = paste(x[seq_len(n - 4L)], collapse = "__"), method = x[n - 2L], arm = x[n - 1L], tag = x[n], stringsAsFactors = FALSE)
  })
  do.call(rbind, out)
}

ke4_rate_set <- function(rate_id) ifelse(rate_id == "r1", "r1 control", "main")      # as kn_rate_set of R/kn_rules_v4.R

# Files (folders named by method and rate, never by an id; every file name begins with its row id, rule 5)
ke4_fc_file <- function(root, method, rate_id, fc_id) kn_run2_out_file(root, list(kind = "forecast", method = method, rate_id = rate_id, row_id = fc_id))
ke4_score_file <- function(root, row) file.path(root, "scores", row$method, row$rate_id, paste0(row$fc_id, "__score.rds"))
ke4_target_file <- function(root, row) file.path(root, "forecasts", "ref_true_landscape", row$rate_id, paste0(row$dataset_id, "__fc_targets.rds"))
ke4_true_ref_file <- function(root, row) ke4_fc_file(root, "ref_true_landscape", row$rate_id, kn_run2_fc_id(row$dataset_id, "ref_true_landscape", "both", "none"))
ke4_no_change_id <- function(dataset_id) paste(dataset_id, "fc", KE4$no_change, "both", "none", sep = "__")

# The arm rule of a forecast or score row (RECORD_SPEC 1; carry row D3 R2 for package E): "both" exactly at r1, for the
# true-landscape reference and for "no change"; "mixed" exactly for R_fit and R_forecast; otherwise default or oracle.
ke4_assert_arms <- function(x) {
  r1 <- x$rate_id == "r1"; tl <- x$method %in% c("ref_true_landscape", KE4$no_change); mx <- x$variant %in% c("R_fit", "R_forecast")
  bad <- (x$arm == "both") != (r1 | tl) | (x$arm == "mixed") != (mx & !r1) | (mx & r1) | !(x$arm %in% c(KR2$arms, "mixed"))
  if (any(bad)) stop(sum(bad), " forecast row(s) break the arm rule (\"both\" exactly at r1 and for the true-landscape reference and no change; ",
                     "\"mixed\" exactly for R_fit and R_forecast, never at r1), first: ", x$row_id[bad][1L], " (arm ", x$arm[bad][1L], ")", call. = FALSE)
  invisible(TRUE)
}

# ---- 2. The score task table ---------------------------------------------------------------------------------------------

# From the development rows of forecast task tables (RUN-2's tasks_run2_forecast_baseline.tsv; E4's tasks_e4_att_forecast.tsv):
# one score row per forecast row, plus (no_change = TRUE) one "no change" row per data set (E1 3: no run, no record; scored from
# the parent). `chunk` numbers the data sets (one Slurm task scores every run of one data set); `task` numbers the rows.
ke4_score_table <- function(fc, no_change = TRUE) {
  need <- c("row_id", "kind", "method", "arm", "variant", "fit_ids", "beta_fit", "beta_forecast", "beta_own", "n_tp", KR2$id_fields)
  miss <- setdiff(need, names(fc))
  if (length(miss)) stop("the forecast tables lack: ", paste(miss, collapse = ", "), call. = FALSE)
  if (!all(fc$kind == "forecast")) stop("a row of the forecast tables is not of kind forecast", call. = FALSE)
  if (!all(fc$method %in% KE4$fc_methods)) stop("unknown forecast method: ", paste(setdiff(unique(fc$method), KE4$fc_methods), collapse = ", "), call. = FALSE)
  if (anyDuplicated(fc$row_id)) stop("a forecast id occurs twice (first: ", fc$row_id[duplicated(fc$row_id)][1L], ")", call. = FALSE)
  ke4_assert_arms(fc)
  x <- data.frame(fc[, c(KR2$id_fields, "n_tp", "method", "arm", "variant", "beta_own", "beta_fit", "beta_forecast", "fit_ids")],
                  fc_id = fc$row_id, fc_table = if ("fc_table" %in% names(fc)) fc$fc_table else NA_character_, stringsAsFactors = FALSE)
  if (no_change) {
    d <- fc[!duplicated(fc$dataset_id), , drop = FALSE]
    nc <- data.frame(d[, c(KR2$id_fields, "n_tp")], method = KE4$no_change, arm = "both", variant = "none", beta_own = d$beta_own,
                     beta_fit = NA_real_, beta_forecast = NA_real_, fit_ids = "", fc_id = ke4_no_change_id(d$dataset_id),
                     fc_table = "none (no change: no run)", stringsAsFactors = FALSE)
    x <- rbind(x, nc)
  }
  ds <- sort(unique(x$dataset_id), method = "radix")
  mo <- factor(x$method, levels = c(KE4$fc_methods, KE4$no_change))
  o <- order(match(x$dataset_id, ds), mo, x$variant, x$arm, x$fc_id, method = "radix")
  x <- x[o, , drop = FALSE]
  out <- data.frame(task = seq_len(nrow(x)), chunk = match(x$dataset_id, ds), row_id = paste0(x$fc_id, "__score"), kind = KE4$kind,
                    purpose = KE4$purpose_score, x, stringsAsFactors = FALSE)
  rownames(out) <- NULL
  ke4_check_score_table(out)
  out
}

ke4_check_score_table <- function(tab) {
  need <- c("task", "chunk", "row_id", "kind", "fc_id", "method", "arm", "variant", "split", KR2$id_fields)
  miss <- setdiff(need, names(tab))
  if (length(miss)) stop("the score table lacks: ", paste(miss, collapse = ", "), call. = FALSE)
  if (!all(tab$kind == KE4$kind)) stop("a row of the score table is not of kind score", call. = FALSE)
  if (anyDuplicated(tab$row_id) || anyDuplicated(tab$task)) stop("the score table repeats a row id or a task number", call. = FALSE)
  if (!all(startsWith(tab$row_id, paste0(tab$dataset_id, "__"))) || !all(startsWith(tab$fc_id, paste0(tab$dataset_id, "__"))))
    stop("a score row id does not begin with its data set id (rule 5)", call. = FALSE)
  if (!all(kn_run2_id_ok(tab$row_id))) stop("a score row id holds a character outside [A-Za-z0-9_.+-]", call. = FALSE)
  if (!all(tab$split == "development")) stop("a row of the score table is not development", call. = FALSE)
  per <- tapply(tab$dataset_id, tab$chunk, function(z) length(unique(z)))
  if (any(per != 1L)) stop("a chunk of the score table holds more than one data set", call. = FALSE)
  ke4_assert_arms(tab)
  invisible(TRUE)
}

# ---- 3. One score record per forecast run -------------------------------------------------------------------------------

# The horizons of a target record (RECORD_SPEC 12; carry row E2 3-6): the entries kept are the scored horizons; the others are
# named in `unscored_horizons`. A horizon in neither is a defect. Returns list(target = the record with scored entries only,
# for fm_check_target; scored = named logical per horizon).
ke4_target_horizons <- function(target) {
  hz <- as.character(KE4$horizons)
  ent <- names(target$horizons); if (is.null(ent)) ent <- character(0)
  sc <- vapply(target$horizons, function(h) isTRUE(h$scored_forecast), NA)
  uns <- if (is.null(target$unscored_horizons)) character(0) else as.character(target$unscored_horizons)
  uns <- union(uns, ent[!sc])                                                     # an entry with scored_forecast FALSE is not scored
  scored <- stats::setNames(hz %in% ent[sc], hz)
  neither <- hz[!(hz %in% ent) & !(hz %in% uns)]
  if (length(neither)) ke4_defect(paste0("the target record of ", target$dataset_id, " neither holds nor lists horizon(s) ", paste(neither, collapse = ", ")))
  t2 <- target; t2$horizons <- target$horizons[ent[sc]]
  list(target = t2, scored = scored)
}

# The checks a score makes on a run record before any measure (E1 1.1, 10.2; carry rows E2 3-6): E1's fm_check_run (fields,
# names, alfak table rows only, no mass outside U), and q equal to E1's replicate mean of the stored replicates (an extinct
# replicate stored as NULL, or as the text "extinct" of E1 10.2: both read as extinct). Returns "" or the defect text.
ke4_run_defect <- function(run, U) {
  m <- tryCatch({ fm_check_run(run, U); "" }, error = function(e) conditionMessage(e))
  if (nzchar(m)) return(paste("defect:", m))
  if (!is.null(run$replicates) && length(run$replicates)) {
    for (h in names(run$q)) {
      reps <- lapply(run$replicates, function(r) { v <- r[[h]]; if (is.null(v) || identical(v, "extinct") || is.character(v)) NULL else v })
      qm <- fm_replicate_mean(reps); q <- run$q[[h]]
      same <- (is.null(qm) && is.null(q)) || (!is.null(qm) && !is.null(q) && setequal(names(qm), names(q)) && max(abs(qm[names(q)] - q)) < 1e-9)
      if (!same) return(paste0("defect: q at horizon ", h, " is not the mean of its replicates (E1 10.2)"))
    }
  }
  ""
}

# The per-horizon rows of one run (or of "no change", run = NULL) against the target record. `scored`: named logical per
# horizon (ke4_target_horizons). Returns a data frame with one row per horizon: horizon, scored, status ("ok" or the recorded
# outcome of E1 6, or "not scored (horizon not kept by the target record)"), the measures of E1 2 (fm_unit_measures; NA when the
# status is not ok), w1_failed (a W1 that could not be computed: a recorded outcome, E1 12 point 5), truth_out_share (E1 2.7).
ke4_units_of_run <- function(run, target, scored, w1 = fm_w1) {
  na_row <- function(h, sc, status, tos) {
    r <- data.frame(horizon = as.numeric(h), scored = sc, status = status, stringsAsFactors = FALSE)
    for (v in KE4$unit_values) r[[v]] <- NA_real_
    r$w1_failed <- NA; r$truth_out_share <- tos
    r
  }
  rows <- lapply(as.character(KE4$horizons), function(h) {
    if (!isTRUE(scored[h])) return(na_row(h, FALSE, KE4$not_scored, NA_real_))   # F11: neutral (truth invalid or a used day extinct)
    th <- target$horizons[[h]]
    tos <- th$truth_out_cells / th$truth_cells
    st <- if (is.null(run)) "ok" else { s <- run$status[h]; if (is.null(s) || !length(s) || is.na(s)) "no status at this horizon" else unname(s) }
    if (!identical(st, "ok")) return(na_row(h, TRUE, st, tos))
    q <- if (is.null(run)) NULL else run$q[[h]]
    if (!is.null(run) && is.null(q)) return(na_row(h, TRUE, "no forecast at an ok horizon", tos))
    m <- fm_unit_measures(target$parent, th$draw, q, th$truth_on_U, th$truth_out_cells, th$S_size, w1 = w1)
    for (v in c("win_overlap", "win_cosine", "win_euclidean", "win_wasserstein")) m[[v]] <- as.numeric(m[[v]])
    r <- data.frame(horizon = as.numeric(h), scored = TRUE, status = "ok", m[, KE4$unit_values], stringsAsFactors = FALSE)
    r$w1_failed <- !all(is.finite(c(m$wasserstein_pred, m$wasserstein_base, m$pred0)))
    r$truth_out_share <- tos
    r
  })
  out <- do.call(rbind, rows); rownames(out) <- NULL
  out
}

# The score record of one row of the score table. `run`: the forecast run record (NULL for "no change"); `target`: the target
# record (NULL when the data set has none; then `no_target` holds the recorded reason and every horizon gets it). Returns a list:
# the identity of the row, the run's fields that the tables need (run status, β, fit ids, start share, the variant's numbers in
# `extra`), `units` (per horizon), `defect` ("" or the text: the score task then exits 1 and the table step refuses it).
ke4_score_record <- function(row, run, target, code_hash, input_sha256, no_target = NULL, w1 = fm_w1) {
  id <- as.list(row[c("row_id", "fc_id", KR2$id_fields, "n_tp", "method", "arm", "variant", "beta_own", "beta_fit", "beta_forecast", "fit_ids")])
  rec <- c(list(score_id = row$row_id), id, list(base_id = row$base_seed, rate_level = row$rate_id))
  defect <- ""
  if (!is.null(no_target)) {
    units <- data.frame(horizon = KE4$horizons, scored = NA, status = no_target, stringsAsFactors = FALSE)
    for (v in KE4$unit_values) units[[v]] <- NA_real_
    units$w1_failed <- NA; units$truth_out_share <- NA_real_
  } else {
    th <- ke4_target_horizons(target)
    fm_check_target(th$target)                                                    # a defect of the target record stops the task
    if (!is.null(run)) {
      for (k in c("method", "arm", "variant")) if (!identical(as.character(run[[k]]), as.character(row[[k]])))
        defect <- sprintf("defect: the run record's %s (%s) is not the row's (%s)", k, run[[k]], row[[k]])
      if (!identical(run$dataset_id, row$dataset_id)) defect <- "defect: the run record holds another data set"
      if (!nzchar(defect)) defect <- ke4_run_defect(run, target$U)
    }
    units <- if (nzchar(defect)) {
      u <- data.frame(horizon = KE4$horizons, scored = unname(th$scored), status = defect, stringsAsFactors = FALSE)
      for (v in KE4$unit_values) u[[v]] <- NA_real_
      u$w1_failed <- NA; u$truth_out_share <- NA_real_; u
    } else ke4_units_of_run(run, th$target, th$scored, w1 = w1)
  }
  ex <- if (is.null(run)) list() else run$extra
  h_build <- if (identical(row$variant, "H") && !is.null(ex$h_build)) ex$h_build else NA_character_
  c(rec, list(run_status = if (is.null(run)) (if (is.null(no_target)) "ok" else "error") else run$run_status,
              run_message = if (is.null(run)) (if (is.null(no_target)) "" else no_target) else run$message,
              start_share = if (is.null(run)) 1 else run$start_share,
              run_fit_ids = if (is.null(run)) NULL else run$fit_ids,
              h_build = h_build,
              variant_numbers = ex[intersect(names(ex), c("c_T", "c_A", "anchored", "b", "b_raw", "b_domain", "mu", "n_b", "n_replaced", "n_removed",
                                                          "n_from_alfak", "n_karst_kept_outside", "n_alfak_not_table", "n_alfak_only_not_added",
                                                          "outcome", "h_build"))],
              engine_build = if (is.null(run) || is.null(run$engine)) NA_character_ else paste(unlist(run$engine$build), collapse = ";"),
              units = units, defect = defect, score_code_hash = code_hash, input_sha256 = input_sha256,
              measures_version = fm_rules$version, e4_version = KE4$version))
}

# ---- 4. Units, consequence 4, the arm rule ---------------------------------------------------------------------------------

# The unit rows of a list of score records: one row per record x horizon, with the identity, unit_id = "<dataset_id>|<horizon>",
# the group (E1 5) and whether it decides (lit4 never; E1 5).
ke4_units <- function(recs) {
  if (!length(recs)) return(NULL)
  out <- do.call(rbind, lapply(recs, function(r) {
    u <- r$units
    one <- function(x, d) if (is.null(x) || !length(x)) d else x[[1L]]
    data.frame(score_id = r$score_id, fc_id = r$fc_id, dataset_id = r$dataset_id, population_id = r$population_id,
               base_id = as.character(r$base_seed), condition_id = r$condition_id, set = r$set, rate_id = r$rate_id,
               rate_level = r$rate_id, generator = r$generator, design_id = r$design_id, n_tp = as.integer(r$n_tp), method = r$method,
               arm = r$arm, variant = r$variant, h_build = one(r$h_build, NA_character_), start_share = as.numeric(one(r$start_share, NA_real_)),
               run_status = one(r$run_status, NA_character_), defect = one(r$defect, ""), u, stringsAsFactors = FALSE)
  }))
  out$unit_id <- paste(out$dataset_id, out$horizon, sep = "|")
  out$group <- fm_group_of(out$set, out$rate_id)
  out$decides <- fm_decides(out$rate_id)
  rownames(out) <- NULL
  out
}

# Consequence 4 (DESIGN 11; E1 5; ruling M3): `cells` = kn_truth_invalid_cells()$cells with the forecast measures
# (condition_id, design_id, generator, measure, rate_set, label), the measure of horizon h being forecast_h<i> (KE4$cell_measure).
# A unit is truth valid when its horizon is scored (consequence 3, the target record) and its cell is not labelled. A unit
# without its cell stops (the cells file must be complete); a cell given twice stops.
ke4_join_cells <- function(u, cells) {
  need <- c("condition_id", "design_id", "generator", "measure", "rate_set", "label")
  miss <- setdiff(need, names(cells))
  if (length(miss)) stop("the cells file lacks: ", paste(miss, collapse = ", "), call. = FALSE)
  cells <- cells[cells$measure %in% KE4$cell_measure, , drop = FALSE]
  kc <- paste(cells$condition_id, cells$design_id, cells$generator, cells$measure, cells$rate_set, sep = "\r")
  if (anyDuplicated(kc)) stop("the cells file holds a forecast cell twice", call. = FALSE)
  meas <- unname(KE4$cell_measure[as.character(u$horizon)])
  ku <- paste(u$condition_id, u$design_id, u$generator, meas, ke4_rate_set(u$rate_id), sep = "\r")
  m <- match(ku, kc)
  if (anyNA(m)) stop(sum(is.na(m)), " unit(s) have no consequence-4 cell (first: ", sub("\r.*", "", ku[is.na(m)][1L]), " ",
                     u$design_id[is.na(m)][1L], " ", u$generator[is.na(m)][1L], " ", meas[is.na(m)][1L], "); give the full cells file",
                     call. = FALSE)
  u$cell_invalid <- cells$label[m] %in% KE4$cell_label
  u$truth_valid <- u$scored %in% TRUE & !u$cell_invalid
  u
}

# The rows of arm a (RECORD_SPEC 1: arm == a or "both"; kn_run2_in_arm).
ke4_in_arm <- function(u, arm) u[kn_run2_in_arm(u$arm, arm), , drop = FALSE]

# ---- 5. The deficit map --------------------------------------------------------------------------------------------------

# The planned base landscapes of each group from the score table (E1 8.1 v3: folds from the planned base landscapes, not from
# the rows with scores). Verdict rows only (fm_decides). Returns a named list group -> base ids.
ke4_planned_base <- function(tab) {
  g <- fm_group_of(tab$set, tab$rate_id)
  keep <- !is.na(g) & fm_decides(tab$rate_id)
  lapply(split(as.character(tab$base_seed[keep]), g[keep]), function(z) sort(unique(z), method = "radix"))
}

# The scores of one group and arm in E1's form (fm_deficit, fm_cause): verdict rows of the methods `methods`.
ke4_group_scores <- function(u, group, arm, methods = c("karst", KE4$builds), decides = TRUE) {
  x <- u[u$group %in% group & u$method %in% methods, , drop = FALSE]
  if (!is.null(decides)) x <- x[x$decides == decides, , drop = FALSE]
  ke4_in_arm(x, arm)
}

# The deficit map of one arm: for each group and measure, fm_deficit (E1 8.2) and the comparator choice per base landscape
# (fm_choose_comparator, the same call fm_deficit makes; held fixed for the attribution). Returns list(map, choice).
ke4_map_arm <- function(u, planned, arm, groups = KE4$groups, rules = fm_rules) {
  rows <- list(); ch <- list()
  for (g in groups) for (ms in rules$measures) {
    pb <- planned[[g]]
    if (is.null(pb) || !length(pb)) {
      rows[[length(rows) + 1L]] <- data.frame(group = g, arm = arm, measure = ms, n_units = 0L, n_base = 0L, estimate = NA_real_, ci_low = NA_real_,
                                              ci_high = NA_real_, status = "no planned base landscape", deficit = NA, comparator_fold1 = NA_character_,
                                              comparator_fold2 = NA_character_, stringsAsFactors = FALSE)
      next
    }
    s <- ke4_group_scores(u, g, arm)
    d <- fm_deficit(s, g, arm, pb, ms, rules)
    choice <- fm_choose_comparator(s, g, pb, ms, rules)
    rows[[length(rows) + 1L]] <- d
    folds <- attr(choice, "folds")
    ch[[length(ch) + 1L]] <- data.frame(group = g, arm = arm, measure = ms, base_id = names(choice), fold = unname(folds[names(choice)]),
                                        build = unname(choice), stringsAsFactors = FALSE)
  }
  list(map = do.call(rbind, rows), choice = do.call(rbind, ch))
}

# The choice of one group, arm and measure as fm_cause wants it (named vector base_id -> build).
ke4_choice_vector <- function(choice, group, measure, arm = "default") {
  x <- choice[choice$group == group & choice$measure == measure & choice$arm == arm, , drop = FALSE]
  stats::setNames(x$build, x$base_id)
}

# One paired statistic beside the map (decides nothing): a - b on `value` per unit, median over base landscapes of the means,
# interval (fm_stat_mean). For Fig. 2d use ke4_beside_rho.
ke4_beside_mean <- function(s, a, b, value, key) {
  p <- fm_pair(s, a, b, value)
  fm_stat_mean(p, key)
}
ke4_beside_rho <- function(s, a, b, key) fm_stat_rho(fm_rho_units(s, a, b), key)

# "Missing as no change" (E1 6, beside): every attempted unit of method m is scored; a missing or non-ok forecast of m is
# scored as Q = P (the "no change" row of the unit): log score and wins only.
ke4_missing_as_no_change <- function(s, nc, method) {
  nc <- nc[nc$status == "ok", , drop = FALSE]
  have <- s[s$method == method, , drop = FALSE]
  ok_ids <- have$unit_id[have$status == "ok"]
  fill <- nc[!(nc$unit_id %in% ok_ids), , drop = FALSE]
  if (nrow(fill)) {
    fill$method <- method
    fill$arm <- if (nrow(have)) have$arm[1L] else fill$arm
    for (v in c("win_overlap", "win_cosine", "win_euclidean", "win_wasserstein")) fill[[v]] <- 0
  }
  rbind(s[!(s$method == method & !(s$unit_id %in% ok_ids)), , drop = FALSE], fill[, names(s), drop = FALSE])
}

# The comparisons shown beside the map (E1 8.3; decides nothing). `s`: the units of one group (all methods) and arm, verdict
# rows (or lit4 rows for the lit4 table); `choice`: the deciding comparator of the log score (named base -> build) for the
# "comparator" column. Returns one row per comparison x measure.
ke4_beside_table <- function(s, choice_ls, choice_2d, group, arm, label) {
  key0 <- function(...) paste("E4", "beside", arm, group, label, ..., sep = "|")
  out <- list()
  add <- function(st, comparison, measure) {
    st$comparison <- comparison; st$measure <- measure
    out[[length(out) + 1L]] <<- st[c("comparison", "measure", "n_units", "n_base", "estimate", "ci_low", "ci_high", "status")]
  }
  s_cmp_ls <- rbind(s, fm_comparator_rows(s, choice_ls))
  s_cmp_2d <- rbind(s, fm_comparator_rows(s, choice_2d))
  means <- c("log_score", "win_overlap", "win_cosine", "win_euclidean", "win_wasserstein", "angle", "wasserstein_pred", "ratio", "coverage", "start_share")
  for (b in c("comparator", KE4$builds, "ref_neutral", "ref_true_landscape", KE4$no_change)) {
    sb <- if (b == "comparator") s_cmp_ls else s
    if (!any(sb$method == b)) next
    for (v in means) add(ke4_beside_mean(sb, "karst", b, v, key0("karst-", b, v)), paste0("karst-", b), v)
    sr <- if (b == "comparator") s_cmp_2d else s
    if (b != KE4$no_change) add(ke4_beside_rho(sr, "karst", b, key0("karst-", b, "fig2d")), paste0("karst-", b), "fig2d")
  }
  # the builds against the references (where the default led alfak, E1 8.4, is read from the same table)
  for (b in KE4$builds) if (any(s$method == b) && any(s$method == KE4$no_change)) add(ke4_beside_mean(s, b, KE4$no_change, "log_score", key0(b, "-no_change|log_score")), paste0(b, "-no_change"), "log_score")
  # missing as no change (E1 6, beside): log score and wins only
  nc <- s[s$method == KE4$no_change, , drop = FALSE]
  if (nrow(nc)) {
    sm <- ke4_missing_as_no_change(s_cmp_ls[s_cmp_ls$method %in% c("karst", "comparator", KE4$no_change), , drop = FALSE], nc, "karst")
    sm <- ke4_missing_as_no_change(sm, nc, "comparator")
    for (v in c("log_score", "win_overlap", "win_cosine", "win_euclidean", "win_wasserstein"))
      add(ke4_beside_mean(sm, "karst", "comparator", v, key0("missing-as-no-change", v)), "karst-comparator (missing as no change)", v)
  }
  r <- do.call(rbind, out)
  if (is.null(r)) return(NULL)
  cbind(group = group, arm = arm, rows = label, r, decides = FALSE, stringsAsFactors = FALSE)
}

# Spearman rho of each method alone per horizon (E1 2.5): base and pred0 over the method's evaluable units.
ke4_rho_by_method <- function(s, group, arm, label) {
  ok <- s$status == "ok" & s$truth_valid %in% TRUE & is.finite(s$pred0) & is.finite(s$base)
  x <- s[ok, , drop = FALSE]
  if (!nrow(x)) return(NULL)
  k <- split(seq_len(nrow(x)), list(x$method, x$horizon), drop = TRUE)
  do.call(rbind, lapply(names(k), function(nm) {
    i <- k[[nm]]
    data.frame(group = group, arm = arm, rows = label, method = x$method[i[1L]], horizon = x$horizon[i[1L]], n_units = length(i),
               n_base = length(unique(x$base_id[i])), rho = fm_spearman(x$base[i], x$pred0[i]), decides = FALSE, stringsAsFactors = FALSE)
  }))
}

# Counts of each unit status (recorded outcomes, not scored, missing) by group, rate level, method and arm (E1 5, 6); and the
# share of units of a group whose W1 failed (E1 12 point 5: above 5% the Fig. 2d verdict goes to the main session first).
ke4_status_counts <- function(u) {
  x <- u
  x$status_kind <- ifelse(x$status == "ok", "ok", ifelse(grepl("^not scored", x$status), "not scored (target record)", x$status))
  x$status_kind[x$status == "ok" & !x$truth_valid] <- "consequence 4 (cell labelled truth-invalid)"
  stats::aggregate(list(n_units = rep(1L, nrow(x))), x[, c("group", "rate_level", "method", "arm", "variant", "status_kind")], sum)
}
ke4_w1_share <- function(u, arm) {
  x <- ke4_in_arm(u[u$decides & u$method %in% c("karst", KE4$builds) & u$status == "ok" & u$truth_valid, , drop = FALSE], arm)
  if (!nrow(x)) return(data.frame(group = character(0), arm = character(0), n_units = integer(0), n_w1_failed = integer(0), share = numeric(0), flag = logical(0)))
  a <- stats::aggregate(list(n_units = rep(1L, nrow(x)), n_w1_failed = as.integer(x$w1_failed %in% TRUE)), list(group = x$group), sum)
  a$arm <- arm; a$share <- a$n_w1_failed / a$n_units; a$flag <- a$share > 0.05
  a[, c("group", "arm", "n_units", "n_w1_failed", "share", "flag")]
}

# The subsets shown beside each group (E1 5: the two-time-point designs alone; each generator; each horizon; each rate level;
# decides nothing): KARST minus the deciding comparator on both measures, the comparator held fixed.
ke4_subsets <- function(s, choice_ls, choice_2d, group, arm) {
  subs <- list(two_time_points = s$n_tp == 2L)
  for (g in sort(unique(s$generator))) subs[[paste0("generator ", g)]] <- s$generator == g
  for (h in sort(unique(s$horizon))) subs[[paste0("horizon ", h)]] <- s$horizon == h
  lv <- sort(unique(s$rate_level)); if (length(lv) > 1L) for (l in lv) subs[[paste0("level ", l)]] <- s$rate_level == l
  do.call(rbind, lapply(names(subs), function(nm) {
    x <- s[subs[[nm]], , drop = FALSE]
    key <- function(ms) paste("E4", "subset", arm, group, nm, ms, sep = "|")
    a <- fm_stat_mean(fm_pair(rbind(x, fm_comparator_rows(x, choice_ls)), "karst", "comparator", "log_score"), key("log_score"))
    b <- fm_stat_rho(fm_rho_units(rbind(x, fm_comparator_rows(x, choice_2d)), "karst", "comparator"), key("fig2d"))
    rbind(data.frame(group = group, arm = arm, subset = nm, measure = "log_score", a[c("n_units", "n_base", "estimate", "ci_low", "ci_high", "status")], decides = FALSE),
          data.frame(group = group, arm = arm, subset = nm, measure = "fig2d", b[c("n_units", "n_base", "estimate", "ci_low", "ci_high", "status")], decides = FALSE))
  }))
}

# The cell-level map (E1 5: exploratory): mean of KARST - comparator (log score) per condition x design x horizon x level.
ke4_cell_map <- function(s, choice_ls, group, arm) {
  p <- fm_pair(rbind(s, fm_comparator_rows(s, choice_ls)), "karst", "comparator", "log_score")
  p <- p[p$evaluable, , drop = FALSE]
  if (!nrow(p)) return(NULL)
  info <- s[match(p$unit_id, s$unit_id), c("condition_id", "design_id", "rate_level")]
  a <- stats::aggregate(list(mean_diff = p$paired), cbind(info, horizon = p$horizon), mean)
  n <- stats::aggregate(list(n_units = rep(1L, nrow(p))), cbind(info, horizon = p$horizon), sum)
  cbind(group = group, arm = arm, merge(a, n), exploratory = TRUE)
}

# The deficit groups file (E1 8.2; PLAN 11.3: written down before any attribution run): one row per group of the default arm
# that is a deficit on at least one measure, with the measure(s).
ke4_deficit_groups <- function(map) {
  d <- map[map$arm == "default" & map$deficit %in% TRUE, , drop = FALSE]
  if (!nrow(d)) return(data.frame(group = character(0), measures = character(0), stringsAsFactors = FALSE))
  a <- stats::aggregate(list(measures = d$measure), list(group = d$group), function(z) paste(sort(z), collapse = ";"))
  a[order(match(a$group, KE4$groups)), , drop = FALSE]
}

# ---- 6. The attribution task tables (E1 9; PLAN 12; RUN-2's column layout, so that the runners take them) ----------------

# `ds`: development data-set rows (the columns of RUN-2's tables, with beta_own and n_tp), `groups`: the deficit groups file,
# `choice`: the comparator choices of the default arm (ke4_map_arm()$choice), `d4_ids`: fit ids of RUN-2's D4 table (the r1
# B7b fits are reused from there, RECORD_SPEC 1). Only verdict rows (lit4 never; lit34 = lit3). Returns list(fit, forecast, counts).
ke4_att_tables <- function(ds, groups, choice, d4_ids) {
  need <- c("dataset_id", "rate_id", "n_tp", "beta_own", "set", "base_seed", KR2$id_fields)
  miss <- setdiff(need, names(ds))
  if (length(miss)) stop("the data-set rows lack: ", paste(miss, collapse = ", "), call. = FALSE)
  if (anyDuplicated(ds$dataset_id)) stop("a data set occurs twice in the data-set rows", call. = FALSE)
  if (!all(groups$group %in% KE4$groups)) stop("unknown group in the deficit groups file", call. = FALSE)
  ds$group <- fm_group_of(ds$set, ds$rate_id)
  d <- ds[ds$group %in% groups$group & fm_decides(ds$rate_id), , drop = FALSE]
  empty <- list(fit = NULL, forecast = NULL, counts = data.frame(item = character(0), n = integer(0)))
  if (!nrow(d)) return(empty)
  main <- d[d$rate_id != "r1", , drop = FALSE]
  two <- d[d$n_tp == 2L, , drop = FALSE]
  fid <- function(x, method, arm, variant = "default") if (!nrow(x)) character(0) else kn_run2_fit_id_for(x$dataset_id, method, arm, variant, x$rate_id)
  mk <- function(x, variant, arm, beta_fit, beta_forecast, fit_ids, tag = variant) {
    if (!nrow(x)) return(NULL)
    a <- if (arm == "mixed") rep("mixed", nrow(x)) else kn_run2_arm_key(arm, x$rate_id, "karst")
    out <- data.frame(task = NA_integer_, row_id = paste(x$dataset_id, "fc", "karst", a, tag, sep = "__"), kind = "forecast", purpose = KE4$purpose_att,
                      x[, KR2$id_fields], n_tp = x$n_tp, method = "karst", arm = a, variant = variant, beta_own = x$beta_own,
                      beta_fit = beta_fit, beta_forecast = beta_forecast, fit_ids = fit_ids, seed_key = sprintf("E1|forecast_abm|%s", x$dataset_id),
                      stringsAsFactors = FALSE)
    out
  }
  bd <- KR2$beta_default
  rows <- list(
    mk(main, "R_fit", "mixed", main$beta_own, bd, fid(main, "karst", "oracle")),
    mk(main, "R_forecast", "mixed", rep(bd, nrow(main)), main$beta_own, fid(main, "karst", "default")),
    mk(two, "B7b", "default", rep(bd, nrow(two)), rep(bd, nrow(two)), fid(two, "karst", "default", "B7b")),
    mk(d, "L_in", "default", rep(bd, nrow(d)), rep(bd, nrow(d)), fid(d, "karst", "default")),
    mk(d, "L_out", "default", rep(bd, nrow(d)), rep(bd, nrow(d)), fid(d, "karst", "default")),
    mk(d, "S", "default", rep(bd, nrow(d)), rep(bd, nrow(d)), fid(d, "karst", "default")))
  # item H: one run per build that a deciding measure of the group chose for the data set's base landscape (E1 9: alfak = the
  # comparator build of the base landscape). Usually one build; two where the two deficit measures chose different builds.
  meas <- stats::setNames(strsplit(groups$measures, ";", fixed = TRUE), groups$group)
  hb <- lapply(seq_len(nrow(d)), function(i) {
    g <- d$group[i]; b <- as.character(d$base_seed[i])
    v <- vapply(meas[[g]], function(ms) { cv <- ke4_choice_vector(choice, g, ms, "default"); if (b %in% names(cv)) cv[[b]] else NA_character_ }, "")
    if (anyNA(v)) stop("no comparator choice for base landscape ", b, " of group ", g, call. = FALSE)
    sort(unique(v))
  })
  for (bld in KE4$builds) {
    use <- vapply(hb, function(v) bld %in% v, NA)
    x <- d[use, , drop = FALSE]
    rows[[length(rows) + 1L]] <- mk(x, "H", "default", rep(bd, nrow(x)), rep(bd, nrow(x)),
                                    paste(fid(x, "karst", "default"), fid(x, bld, "default"), sep = ";"), tag = KE4$h_tag[[bld]])
  }
  fc <- kn_run2_finish(rows, order_by = c("variant", "rate_id", "arm"))
  # B7b fits (fit variant B7b, default arm): new ones on the main two-time-point data sets; the r1 ones are D4's (same id)
  two_main <- two[two$rate_id != "r1", , drop = FALSE]
  fit <- if (nrow(two_main)) kn_run2_finish(list(kn_run2_rows(two_main, "fit", KE4$purpose_att, "karst", "default", "B7b"))) else NULL
  r1_need <- fid(two[two$rate_id == "r1", , drop = FALSE], "karst", "default", "B7b")
  if (length(setdiff(r1_need, d4_ids))) stop(length(setdiff(r1_need, d4_ids)), " r1 B7b fit(s) are not rows of the D4 table (first: ",
                                             setdiff(r1_need, d4_ids)[1L], ")", call. = FALSE)
  if (!is.null(fit) && length(intersect(fit$row_id, d4_ids))) stop("a new B7b fit id is a D4 row", call. = FALSE)
  # every forecast's fit is planned: in E2's baseline (default, oracle), in the new B7b fits, or in D4's r1 B7b rows
  counts <- data.frame(item = c("data sets", "main data sets", "two-time-point data sets", "B7b fits new", "B7b fits reused from D4 (r1)",
                                paste("forecast", sort(unique(fc$variant))), "forecast H runs", "forecast runs", "H data sets with two builds"),
                       n = c(nrow(d), nrow(main), nrow(two), if (is.null(fit)) 0L else nrow(fit), length(r1_need),
                             as.integer(table(fc$variant)[sort(unique(fc$variant))]), sum(fc$variant == "H"), nrow(fc), sum(lengths(hb) == 2L)),
                       stringsAsFactors = FALSE)
  list(fit = fit, forecast = fc, counts = counts)
}

# ---- 7. The cause rule ------------------------------------------------------------------------------------------------------

# The rows of item `item` in E1's form for fm_cause: the item's own label in `method` (carry row "R-both rows need their own
# method label"). R_both = the oracle-arm KARST baseline rows (E1 9: "none new"); the other items = the attribution runs of that
# variant; H = the run whose build is the comparator of the unit's base landscape for `measure` (`choice`: base -> build).
ke4_item_rows <- function(u_base, u_att, item, choice = NULL) {
  if (item == "R_both") x <- u_base[u_base$method == "karst" & u_base$arm == "oracle" & u_base$variant == "none", , drop = FALSE]
  else if (item == "H") {
    x <- u_att[u_att$method == "karst" & u_att$variant == "H", , drop = FALSE]
    want <- unname(choice[as.character(x$base_id)])
    x <- x[!is.na(want) & !is.na(x$h_build) & x$h_build == want, , drop = FALSE]
  } else x <- u_att[u_att$method == "karst" & u_att$variant == item, , drop = FALSE]
  if (anyDuplicated(x$unit_id)) stop("item ", item, ": more than one run per unit", call. = FALSE)
  x$method <- rep(item, nrow(x))
  x
}

# The cause rule for one deficit group, one measure on which it is a deficit, one item (fm_cause, default arm). `u_base`: the
# baseline units (both arms), `u_att`: the attribution units, `choice`: the deciding comparator of this group and measure.
# Rate items in an r1 group: "empty (r1)". Returns fm_cause's row with a column `note`.
ke4_cause_one <- function(u_base, u_att, group, measure, item, choice, rows = "verdict", decides = TRUE, keep = NULL) {
  if (grepl("\\|r1$", group) && item %in% KE4$rate_items) {
    return(data.frame(group = group, arm = "default", measure = measure, item = item, n_units = 0L, n_base = 0L, D = NA_real_, D_i = NA_real_,
                      G = NA_real_, G_ci_low = NA_real_, G_ci_high = NA_real_, psi = NA_real_, goes_on = FALSE, status = "empty (r1)",
                      rows = rows, decides = decides, stringsAsFactors = FALSE))
  }
  b <- u_base[u_base$group %in% group & u_base$decides & u_base$method %in% c("karst", KE4$builds) & kn_run2_in_arm(u_base$arm, "default"), , drop = FALSE]
  it <- ke4_item_rows(u_base[u_base$group %in% group & u_base$decides, , drop = FALSE],
                      u_att[u_att$group %in% group & u_att$decides, , drop = FALSE], item, choice)
  s <- rbind(b[, intersect(names(b), names(it))], it[, intersect(names(b), names(it))])
  if (!is.null(keep)) s <- s[keep(s), , drop = FALSE]
  r <- fm_cause(s, item, choice, if (rows == "verdict") group else paste(group, rows, sep = " | "), "default", measure)
  r$group <- group; r$rows <- rows; r$decides <- decides
  r
}

# ---- 8. Checks and summaries added in fix round 1 (audit E4a-1) ---------------------------------------------------------------

# F8: the kind of a score table from its variants: "baseline" (every variant "none") or "attribution" (every variant one of
# KE4$att_variants). A table of both kinds, or of another variant, stops.
ke4_table_kind <- function(tab) {
  v <- as.character(tab$variant)
  if (length(v) && all(v == "none")) return("baseline")
  if (length(v) && all(v %in% KE4$att_variants)) return("attribution")
  stop("the score table is neither a baseline table (variant none) nor an attribution table (variants ", paste(KE4$att_variants, collapse = ", "),
       "): variants ", paste(utils::head(sort(unique(v)), 6L), collapse = ", "), call. = FALSE)
}

# F4: the planned runs without a completed forecast record, by group x method x variant x arm x rate level (one row per cell of
# the score table; "no change" rows have no run and are never missing). `reason`: per row of `tab`, "" or the reason of
# read_scores (R/kn_e4_tables.R). A cell is over when more than `share` of its runs are missing (PLAN 13, 5%).
ke4_missing_table <- function(tab, reason, share = KR2$stop_share) {
  x <- tab[tab$method != KE4$no_change, , drop = FALSE]; r <- reason[tab$method != KE4$no_change]
  if (!nrow(x)) return(data.frame(group = character(0), method = character(0), variant = character(0), arm = character(0), rate_level = character(0),
                                  n_runs = integer(0), n_missing = integer(0), share = numeric(0), over = logical(0)))
  key <- data.frame(group = fm_group_of(x$set, x$rate_id), method = x$method, variant = x$variant, arm = x$arm, rate_level = x$rate_id, stringsAsFactors = FALSE)
  a <- stats::aggregate(list(n_runs = rep(1L, nrow(x)), n_missing = as.integer(r == KE4$missing_reason)), key, sum)
  a$share <- a$n_missing / a$n_runs; a$over <- a$share > share
  a[order(match(a$group, KE4$groups), a$method, a$variant, a$arm, a$rate_level), , drop = FALSE]
}

# F10: per method alone (E1 2.3, 2.6; reported, decides nothing): per group, arm, method and horizon over the method's evaluable
# units (status ok, truth valid): the share that beats the parent per metric (mean of win), and the ratio pred0 / base as the
# median per base landscape, then the median over base landscapes (DE9 reads it).
ke4_method_summary <- function(s, group, arm, label) {
  x <- s[s$status == "ok" & s$truth_valid %in% TRUE, , drop = FALSE]
  if (!nrow(x)) return(NULL)
  mw <- function(w) { w <- as.numeric(w); w <- w[!is.na(w)]; if (length(w)) mean(w) else NA_real_ }   # a W1 that failed: not counted
  k <- split(seq_len(nrow(x)), list(x$method, x$horizon), drop = TRUE)
  do.call(rbind, lapply(names(k), function(nm) {
    i <- k[[nm]]; z <- x[i, , drop = FALSE]
    rz <- z[is.finite(z$ratio), , drop = FALSE]
    per_base <- if (nrow(rz)) vapply(split(rz$ratio, as.character(rz$base_id)), stats::median, 0) else numeric(0)
    data.frame(group = group, arm = arm, rows = label, method = z$method[1L], horizon = z$horizon[1L], n_units = nrow(z),
               n_base = length(unique(z$base_id)),
               share_beats_parent_overlap = mw(z$win_overlap), share_beats_parent_cosine = mw(z$win_cosine),
               share_beats_parent_euclidean = mw(z$win_euclidean), share_beats_parent_wasserstein = mw(z$win_wasserstein),
               n_w1_failed = sum(z$w1_failed %in% TRUE),
               n_ratio_units = nrow(rz), n_ratio_base = length(per_base),
               ratio_median_of_base_medians = if (length(per_base)) stats::median(per_base) else NA_real_,
               decides = FALSE, stringsAsFactors = FALSE)
  }))
}

# F7: the sha256 a manifest (role, file, sha256) records for a file of basename `base` and role `role`; NA when it has none, a
# stop when it has two different ones.
ke4_manifest_sha <- function(mf, base, role = c("input", "output")) {
  role <- match.arg(role)
  v <- unique(mf$sha256[mf$role == role & basename(mf$file) == base])
  if (length(v) > 1L) stop("the manifest records ", base, " twice with different sha256", call. = FALSE)
  if (!length(v)) NA_character_ else v
}
