# kn_l1e_fc_lib.R -- pure functions of stage F (forecast check of the existing L1 fits; PLAN_OL1e Amendment 1 step F.3;
# design/D1e_FORECAST.md revision 1, sha256 3729bc3a0db9b0e8e79a5daf2f89974a1dfa9b12e264a35d2a984ee64213e4d4).
#
# This file reads no file and runs no engine. The scripts that source it (R/kn_l1e_fc_make_tasks.R, R/kn_l1e_fc_task.R,
# R/kn_l1e_fc_units.R, R/kn_l1e_fc_score.R) read records, each behind the split guard (PLAN_Ver6 5, rules 1 to 10).
# Needs, sourced by the caller before the functions are CALLED (the top level below uses nothing but base R and KR2):
#   R/kn_run2_lib.R (KR2, ids), R/kn_measures.R (km_*), R/kn_forecast_measures.R (fm_*), R/kn_e4_lib.R (KE4, ke4_*),
#   R/kn_e2_lib.R (KE2), R/kn_l1e_lib.R (kl1e_ol1c_group).
# Sections:  1 constants   2 names, ids, planned rows   3 task tables   4 identity (a) to (c), items R, D, N, S
#            5 the record of one data set   6 statistics and labels   7 assembly of the tables   8 writers and comparison
# Numbers of the note are cited as "N 4.3" (section 4.3 of design/D1e_FORECAST.md).

# ---- 1. Constants ----------------------------------------------------------------------------------------------------------

KL1F <- list(
  version = "L1E-FC code Ver1 (design/D1e_FORECAST.md revision 1, 3729bc3a)",
  note_sha256 = "3729bc3a0db9b0e8e79a5daf2f89974a1dfa9b12e264a35d2a984ee64213e4d4",
  rule_version = "D1e_FORECAST 8.1 rev 1",
  purpose = "L1E-FC", purpose_units = "L1E-FC-units",
  groups = c("iso", "chr", "ctx"),
  rate_ids = c("lit1", "lit2", "lit3", "r1"),
  rate_sets = list(`lit1-3` = c("lit1", "lit2", "lit3"), lit1 = "lit1", lit2 = "lit2", lit3 = "lit3", r1 = "r1"),
  view_of_rate = c(lit1 = "oracle", lit2 = "oracle", lit3 = "oracle", r1 = "both"),      # N 2.1
  generators = c("abm_alfak", "abm_karst"),                                              # R/kn_d2c.R line 88 asserts these two
  horizons = c(11, 26, 70),
  # the forecast variants of stage F (N 2.2): "F-" + the fit variant; none is a name of RECORD_SPEC 1
  fc_variants = c("F-default", "F-B7b", "F-O-L1", "F-O-L1+B7b", "F-O-L1b", "F-O-L1b+B7b", "F-O-L1c", "F-O-L1c+B7b"),
  main_variants = c("F-B7b", "F-O-L1", "F-O-L1+B7b", "F-O-L1b", "F-O-L1b+B7b"),
  beside_variants = c("F-O-L1c", "F-O-L1c+B7b"),                                         # group C only (physical)
  fit_variants = c("default", "B7b", "O-L1", "O-L1+B7b", "O-L1b", "O-L1b+B7b", "O-L1c", "O-L1c+B7b"),
  # the members of a data set (N 2.2): "default" = K0, or F-default where identity (a) fails or K0 is absent
  members = c("default", "F-B7b", "F-O-L1", "F-O-L1+B7b", "F-O-L1b", "F-O-L1b+B7b", "F-O-L1c", "F-O-L1c+B7b",
              "A-dev", "A-main", "N", "T", "NC"),
  items = c("repro", "main", "beside"),                                                  # task items, in task order
  n_repro = 2L,                                                                          # per (group, rate_id) cell: 24 data sets
  repro_prefix = "karst_next|l1e_fc|repro|",                                             # N 3.4 (r1, T9)
  forecast_horizon_count = 3L,
  # tolerances and judgement values (N 12)
  margin = 0.10,                                                                         # 0.10 * gamma_hat (amendment 9)
  tol_map_rel = 1e-12,                                                                   # item N
  tol_unit_equal = 1e-9,                                                                 # "same forecast up to rounding" in the floor table
  # Item S (N 3.7) reads ONE named parameter set, KL1F$item_s_params, defined after this list (option A, Tao 2026-12-17, ledger 517; audit log/L1E_FC_A.md line 238).
  # Reason (OPEN ITEM 1, log/OL1E_F_3.md, audit B2): transport's W1 solver draws random numbers (spread about 1e-9 between calls on one input), so package E's stored
  # W1 values cannot equal a recomputation within 1e-12. Nothing else reads a tolerance of item S.
  w1_cols = c("wasserstein_pred", "wasserstein_base", "pred0", "base", "ratio", "win_wasserstein"),   # the unit values that come from W1 (information; the rule reads item_s_params)
  w1_seed_key = "l1e_fc|w1",                                                              # our own W1 calls are seeded with km_seed(key): same input, same value, in every process
  tol_recompute = 1e-9,                                                                  # F.7 recomputation, relative
  min_base = 6L, min_units_rho = 20L, n_boot = 10000L, conf = 0.95,                      # E1 7, unchanged
  engine_replicates = 5L,
  paired_measures = c("log_score", "wasserstein_pred", "angle", "win_overlap", "win_cosine", "win_euclidean", "win_wasserstein"),
  label_levels = c("better", "worse", "no change", "no headroom", "unclear", "not evaluable"),
  floor_levels = c("pass", "fail", "not measured", "not judged"),
  main_cell = list(group = "iso", arm = "oracle", rate_set = "lit1-3", stratum = "all", level = "all", measure = "log_score"),
  mirror_names = c("l1e_fc_cells", "l1e_fc_labels", "l1e_fc_outcome", "l1e_fc_floor", "l1e_fc_position", "l1e_fc_fig2d", "l1e_fc_counts", "l1e_fc_identity"),   # the eight mirrored summaries
  numeric_digits = 12L,
  mirror_max_bytes = 20e6
)
KL1F$pairs <- data.frame(
  pair = c("P1", "P2", "P3", "P4", "P5", "P6", "P7", "A1", "A2", "R-N", "R-NC"),
  first = c("F-O-L1", "F-O-L1b", "F-B7b", "F-O-L1+B7b", "F-O-L1b+B7b", "F-O-L1c", "F-O-L1c+B7b", "default", "default", "default", "default"),
  baseline = c("default", "default", "default", "F-B7b", "F-B7b", "default", "F-B7b", "A-dev", "A-main", "N", "NC"),
  main = c(TRUE, TRUE, TRUE, TRUE, TRUE, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE),      # role main: only these, in the main reading cell
  noise = c(TRUE, TRUE, FALSE, TRUE, TRUE, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE),    # has a noise-floor set (N 4.3)
  acts_key = c("O-L1", "O-L1b", NA, "O-L1", "O-L1b", NA, NA, NA, NA, NA, NA),            # the option read from extra$oracle$acts
  fit_first = c("O-L1", "O-L1b", "B7b", "O-L1+B7b", "O-L1b+B7b", "O-L1c", "O-L1c+B7b", NA, NA, NA, NA),
  frame_pair = c(FALSE, FALSE, FALSE, TRUE, TRUE, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE),   # item N: extra$frame_sha256 equal
  iso_only = c(FALSE, FALSE, FALSE, FALSE, FALSE, TRUE, TRUE, FALSE, FALSE, FALSE, FALSE),
  ask_c = c(rep(TRUE, 7), rep(FALSE, 4)),                                                # N 3.3
  stringsAsFactors = FALSE
)
KL1F$item_s_columns <- c("log_score", "log_score_draw", "angle", "overlap_pred", "overlap_base", "cosine_pred", "cosine_base", "euclidean_pred", "euclidean_base",
                         "wasserstein_pred", "wasserstein_base", "pred0", "base", "coverage", "win_overlap", "win_cosine", "win_euclidean", "win_wasserstein", "ratio",
                         "truth_out_share", "status", "w1_failed")                      # the 19 unit values of KE4$unit_values (tested), the truth-out share, the status and the W1-failure flag
# The parameter set of item S, option A (Tao 2026-12-17, ledger 517; audit log/L1E_FC_A.md line 238). Named parameters, no literal in the judge:
#   tol_default           1e-12 absolute: the 14 values without W1 (13 of KE4$unit_values and truth_out_share); status and w1_failed stay "identical" (0)
#   tol_w1                1e-6 absolute: wasserstein_pred, wasserstein_base, pred0, base
#   tol_ratio_consistency 1e-12: stored ratio = stored pred0 / stored base (pseudo column ratio_consistency); the `ratio` column itself is NOT judged against ours
#   tie_bound             2e-6: win_wasserstein is judged at tol_default unless our two distances differ by at most this (pseudo column win_gap, in `ours`): the unit is a tie, exempt, counted
# `tol` gives per column the largest absolute difference that still counts as equal; a column not in `tol` (ratio, win_gap) is not judged. `tie` names the tie rule.
KL1F$item_s_tol_default <- 1e-12
KL1F$item_s_tol_w1 <- 1e-6
KL1F$item_s_tol_ratio_consistency <- 1e-12
KL1F$item_s_tie_bound <- 2e-6
KL1F$item_s_w1_judged <- c("wasserstein_pred", "wasserstein_base", "pred0", "base")
KL1F$item_s_params <- local({
  cols <- c(setdiff(KL1F$item_s_columns, c("ratio", "status", "w1_failed")), "ratio_consistency", "status", "w1_failed")
  tol <- stats::setNames(rep(KL1F$item_s_tol_default, length(cols)), cols)
  tol[KL1F$item_s_w1_judged] <- KL1F$item_s_tol_w1
  tol["ratio_consistency"] <- KL1F$item_s_tol_ratio_consistency
  tol[c("status", "w1_failed")] <- 0
  list(name = "option A, Tao 2026-12-17, ledger 517", tol = tol, tie = list(column = "win_wasserstein", gap_column = "win_gap", bound = KL1F$item_s_tie_bound),
       ratio_consistency_column = "ratio_consistency")
})
KL1F$noise_pairs <- KL1F$pairs$pair[KL1F$pairs$noise]                                    # P1, P2, P4, P5
KL1F$main_pairs <- KL1F$pairs$pair[KL1F$pairs$main]

# A path with its longest existing prefix resolved (symbolic links, the macOS /var alias): two paths of which one does not exist yet compare equal.
kl1f_norm <- function(p) {
  parts <- strsplit(p, "/", fixed = TRUE)[[1L]]
  if (any(parts %in% c(".", ".."))) stop(structure(class = c("kl1f_defect", "error", "condition"), list(message = paste0("a path with a . or .. component is refused: ", p), call = NULL)))
  rest <- character(0); q <- p
  while (nzchar(q) && !file.exists(q) && dirname(q) != q) { rest <- c(basename(q), rest); q <- dirname(q) }
  paste(c(normalizePath(q, mustWork = FALSE), rest), collapse = "/")
}
# A label (run label or score label): letters, digits, _ . - ; it must not begin with a dot, so `.` and `..` can never be one.
kl1f_label_ok <- function(x) is.character(x) && length(x) == 1L && grepl("^[A-Za-z0-9_][A-Za-z0-9_.-]*$", x)
# A defect of stage F's code or inputs: a stop of the standing rules, never a recorded outcome (class kl1f_defect).
kl1f_defect <- function(msg) stop(structure(class = c("kl1f_defect", "error", "condition"), list(message = msg, call = NULL)))
`%||%` <- function(a, b) if (is.null(a)) b else a

# ---- 2. Names, ids, planned rows -------------------------------------------------------------------------------------------

kl1f_fit_variant_of <- function(fc_variant) sub("^F-", "", fc_variant)                  # F-O-L1+B7b -> O-L1+B7b
kl1f_arm_key <- function(rate_id, method = "karst") kn_run2_arm_key("oracle", rate_id, method)   # oracle, or both at r1
kl1f_fit_id <- function(dataset_id, rate_id, fit_variant) kn_run2_fit_id_for(dataset_id, "karst", "oracle", fit_variant, rate_id)
kl1f_fc_id <- function(dataset_id, rate_id, fc_variant) kn_run2_fc_id(dataset_id, "karst", kl1f_arm_key(rate_id), fc_variant)
# package E's records (N 2.2): K0 = default fit, variant none; the builds and the references
kl1f_e_fc_id <- function(dataset_id, rate_id, member) {
  switch(member,
         K0 = kn_run2_fc_id(dataset_id, "karst", kl1f_arm_key(rate_id), "none"),
         `A-dev` = kn_run2_fc_id(dataset_id, "alfak-dev", kn_run2_arm_key("oracle", rate_id, "alfak-dev"), "none"),
         `A-main` = kn_run2_fc_id(dataset_id, "alfak-main", kn_run2_arm_key("oracle", rate_id, "alfak-main"), "none"),
         N = kn_run2_fc_id(dataset_id, "ref_neutral", kn_run2_arm_key("oracle", rate_id, "ref_neutral"), "none"),
         T = kn_run2_fc_id(dataset_id, "ref_true_landscape", "both", "none"),
         stop("not a package E member: ", member, call. = FALSE))
}
kl1f_e_method <- function(member) c(K0 = "karst", `A-dev` = "alfak-dev", `A-main` = "alfak-main", N = "ref_neutral", T = "ref_true_landscape")[[member]]
kl1f_fc_file <- function(fc_root, rate_id, forecast_id) kn_run2_out_file(fc_root, list(kind = "forecast", method = "karst", rate_id = rate_id, row_id = forecast_id))
kl1f_units_id <- function(dataset_id) paste0(dataset_id, "__l1e_fc_units")
kl1f_units_file <- function(fc_root, rate_id, dataset_id) file.path(fc_root, "units", rate_id, paste0(kl1f_units_id(dataset_id), ".rds"))
kl1f_score_file <- function(run2_root, member, rate_id, forecast_id) file.path(run2_root, "scores", kl1f_e_method(member), rate_id, paste0(forecast_id, "__score.rds"))

# The planned data sets: the development rows of the O-L1b fit table (N 2.1): kind fit, KARST, two time points, rate lit1-3 or r1,
# group iso/chr/ctx. `tab`: a data frame already cut to development rows by the guard. Returns one row per data set with the id fields.
kl1f_planned_ds <- function(tab) {
  need <- c(KR2$id_fields, "kind", "method", "n_tp", "beta_own", "variant", "row_id")
  miss <- setdiff(need, names(tab))
  if (length(miss)) kl1f_defect(paste("the O-L1b fit table lacks:", paste(miss, collapse = ", ")))
  x <- tab[tab$kind == "fit" & tab$method == "karst" & tab$n_tp == 2L & tab$rate_id %in% KL1F$rate_ids, , drop = FALSE]
  x$group <- km_group_of(x$condition_id)
  x <- x[x$group %in% KL1F$groups & !duplicated(x$dataset_id), c(KR2$id_fields, "n_tp", "beta_own", "group"), drop = FALSE]
  if (!all(x$split == "development")) kl1f_defect("a planned data set is not a development row")
  x$view <- unname(KL1F$view_of_rate[x$rate_id])
  x$arm_key <- kl1f_arm_key(x$rate_id)
  x <- x[order(x$dataset_id, method = "radix"), , drop = FALSE]; rownames(x) <- NULL
  x
}

# Every planned fit row of the three fit task tables (N 2.2): for each data set the six fit variants named, with their row ids.
# `tabs`: list of the three fit tables (baseline, D4, O-L1b). Returns list(ok, missing = data frame dataset_id, fit_variant, fit_id).
kl1f_check_fit_rows <- function(ds, tabs) {
  ids <- unique(unlist(lapply(tabs, function(t) t$row_id[t$kind == "fit" & t$method == "karst"])))
  want <- do.call(rbind, lapply(setdiff(KL1F$fit_variants, c("O-L1c", "O-L1c+B7b")), function(v)
    data.frame(dataset_id = ds$dataset_id, fit_variant = v, fit_id = kl1f_fit_id(ds$dataset_id, ds$rate_id, v), stringsAsFactors = FALSE)))
  miss <- want[!(want$fit_id %in% ids), , drop = FALSE]
  list(ok = !nrow(miss), missing = miss, n_planned = nrow(want))
}

# N 3.4 and T9: the item R sample. `elig`: data frame dataset_id, group, rate_id of the kept data sets whose K0 run completed ok or
# partial. Per (group, rate_id) cell the first two in radix order of sha256("karst_next|l1e_fc|repro|<dataset_id>"); fewer than two
# take what there is. Returns the sample (one row per data set, with rank and the hash) and the cells with fewer than two.
kl1f_repro_sample <- function(elig, n = KL1F$n_repro) {
  elig$hash <- vapply(elig$dataset_id, function(d) digest::digest(enc2utf8(paste0(KL1F$repro_prefix, d)), algo = "sha256", serialize = FALSE), "")
  out <- list(); short <- list()
  for (g in KL1F$groups) for (r in KL1F$rate_ids) {
    e <- elig[elig$group == g & elig$rate_id == r, , drop = FALSE]
    e <- e[order(e$hash, method = "radix"), , drop = FALSE]
    k <- e[seq_len(min(n, nrow(e))), , drop = FALSE]
    if (nrow(k)) { k$rank <- seq_len(nrow(k)); out[[length(out) + 1L]] <- k }
    if (nrow(k) < n) short[[length(short) + 1L]] <- data.frame(group = g, rate_id = r, n_eligible = nrow(e), stringsAsFactors = FALSE)
  }
  list(sample = if (length(out)) do.call(rbind, out) else elig[0, , drop = FALSE], short = if (length(short)) do.call(rbind, short) else NULL)
}

# ---- 3. Task tables --------------------------------------------------------------------------------------------------------

.kl1f_task_cols <- c(.kn_run2_cols, "fit_variant", "group", "item")

# Forecast rows of one stage F variant on the data sets `ds` (with beta_own; the fit row's beta_fit = beta_own is asserted).
kl1f_rows <- function(ds, variant, item) {
  if (!nrow(ds)) return(NULL)
  stopifnot(variant %in% KL1F$fc_variants, item %in% KL1F$items)
  fv <- kl1f_fit_variant_of(variant)
  x <- kn_run2_rows(ds, "forecast", KL1F$purpose, "karst", "oracle", variant, fit_variant = fv)
  if (!all(abs(x$beta_fit - x$beta_own) <= 1e-12 * x$beta_own) || !all(abs(x$beta_forecast - x$beta_own) <= 1e-12 * x$beta_own))
    kl1f_defect("a forecast row's beta is not the population's own rate")
  x$fit_variant <- fv; x$group <- ds$group; x$item <- item
  x[, .kl1f_task_cols]
}

# The task table (N 5): rows in the order item (repro, main, beside), group, variant, rate_id, dataset_id; tasks 1..n.
# `ds`: planned data sets that are kept; `repro_ids`: the item R sample; `group_c`: dataset_id of the O-L1c group C rows (iso).
kl1f_task_table <- function(ds, repro_ids, group_c) {
  rows <- list()
  rows[[1L]] <- kl1f_rows(ds[ds$dataset_id %in% repro_ids, , drop = FALSE], "F-default", "repro")
  for (v in KL1F$main_variants) rows[[length(rows) + 1L]] <- kl1f_rows(ds, v, "main")
  c_ds <- ds[ds$dataset_id %in% group_c & ds$group == "iso", , drop = FALSE]
  for (v in KL1F$beside_variants) rows[[length(rows) + 1L]] <- kl1f_rows(c_ds, v, "beside")
  .kl1f_finish(rows)
}

# F-default rows beyond item R: one per data set where identity (a) fails or K0 is absent (N 2.2, 5); `ids` are those data sets.
kl1f_default_table <- function(ds, ids, repro_ids) {
  d <- ds[ds$dataset_id %in% setdiff(ids, repro_ids), , drop = FALSE]
  if (!nrow(d)) return(NULL)
  .kl1f_finish(list(kl1f_rows(d, "F-default", "main")))
}

.kl1f_finish <- function(rows) {
  x <- do.call(rbind, Filter(Negate(is.null), rows))
  if (is.null(x) || !nrow(x)) kl1f_defect("an empty task table")
  o <- order(match(x$item, KL1F$items), match(x$group, KL1F$groups), match(x$variant, KL1F$fc_variants), match(x$rate_id, KL1F$rate_ids), x$dataset_id, method = "radix")
  x <- x[o, , drop = FALSE]; x$task <- seq_len(nrow(x)); rownames(x) <- NULL
  kl1f_check_task_table(x)
  x
}

# The checks of a stage F task table (also run by the runner's make-tasks step).
kl1f_check_task_table <- function(x) {
  if (anyDuplicated(x$row_id)) kl1f_defect(paste("duplicate forecast id", x$row_id[duplicated(x$row_id)][1L]))
  if (!all(x$kind == "forecast" & x$method == "karst" & x$purpose == KL1F$purpose)) kl1f_defect("a row is not a stage F forecast row")
  if (!all(x$variant %in% KL1F$fc_variants)) kl1f_defect("a row names a variant outside KL1F$fc_variants")
  if (!all(kn_run2_id_ok(x$row_id)) || !all(startsWith(x$row_id, paste0(x$dataset_id, "__")))) kl1f_defect("a forecast id breaks the id rules")
  if (!all(x$split == "development")) kl1f_defect("a row of the task table is not development")
  if (!all(x$arm == ifelse(x$rate_id == "r1", "both", "oracle"))) kl1f_defect("an arm is not oracle (both at r1)")
  if (!all(x$row_id == kn_run2_fc_id(x$dataset_id, "karst", x$arm, x$variant))) kl1f_defect("a row id is not the forecast id of its variant")
  if (!all(x$fit_ids == kn_run2_fit_id(x$dataset_id, "karst", x$arm, x$fit_variant))) kl1f_defect("a row's fit id is not the fit of its variant")
  if (!all(x$seed_key == paste0("E1|forecast_abm|", x$dataset_id))) kl1f_defect("a seed key is not E1|forecast_abm|<data set id>")
  if (!all(x$task == seq_len(nrow(x)))) kl1f_defect("the task numbers are not 1..n")
  invisible(TRUE)
}

# The units table: one row per planned data set (one unit task each; N 11).
kl1f_units_table <- function(ds) {
  d <- ds[order(ds$dataset_id, method = "radix"), , drop = FALSE]
  out <- data.frame(task = seq_len(nrow(d)), chunk = seq_len(nrow(d)), row_id = kl1f_units_id(d$dataset_id), kind = "units", purpose = KL1F$purpose_units,
                    d[, c(KR2$id_fields, "n_tp", "beta_own", "group")], stringsAsFactors = FALSE)
  if (anyDuplicated(out$row_id)) kl1f_defect("duplicate units row id")
  out
}

# ---- 4. Identity (a) to (c) and items R, D, N, S ---------------------------------------------------------------------------

# One record of a run as the scripts read it: list(rec, status, result_sha, sha_now, parent_sha, node). `status` is NA when the run
# record is missing: "completed" means status is not NA.
kl1f_done <- function(info) !is.null(info) && !is.null(info$rec) && !is.na(info$status)

# N 3.1: identity (a) of a forecast record against the fit it should come from. `fit`: list(id, sha_now, result_sha) of that fit.
kl1f_id_a <- function(info, fit) {
  r <- function(ok, why) list(ok = ok, reason = if (ok) "" else why)
  if (!kl1f_done(info)) return(r(FALSE, "a: record missing or not completed"))
  fi <- info$rec$fit_ids
  if (!(is.data.frame(fi) && nrow(fi) == 1L && identical(as.character(fi$fit_id), fit$id))) return(r(FALSE, "a: fit_ids does not name the planned fit"))
  if (is.null(fit$sha_now) || is.na(fit$sha_now)) return(r(FALSE, "a: the fit file is missing"))
  if (!identical(as.character(fi$sha256), as.character(fit$sha_now))) return(r(FALSE, "a: fit_ids sha256 differs from the fit file now"))
  if (!identical(as.character(fi$sha256), as.character(fit$result_sha))) return(r(FALSE, "a: fit_ids sha256 differs from the fit's run record"))
  r(TRUE, "")
}

# N 3.2: identity (b). `x`, `y`: forecast records (with an engine); `parents`: the three parent hashes (x, y, T); `d`, `beta_own`.
# Returns list(ok, reason); NA when a member has no engine (a recorded outcome: the pair is not evaluable, not a difference).
kl1f_id_b <- function(x, y, d, beta_own, parent_x, parent_y, parent_T) {
  if (is.null(x$engine) || is.null(y$engine)) return(list(ok = NA, reason = ""))
  bad <- character(0)
  if (!identical(x$beta_forecast, y$beta_forecast) || !isTRUE(abs(x$beta_forecast - beta_own) <= 1e-12 * beta_own)) bad <- c(bad, "b1: beta_forecast")
  if (!identical(x$engine$settings, y$engine$settings) || !identical(x$engine$settings, KE2$abm) ||
      !identical(as.integer(x$engine$replicates), KL1F$engine_replicates) || !identical(as.integer(y$engine$replicates), KL1F$engine_replicates) ||
      !identical(x$engine$test_override, FALSE) || !identical(y$engine$test_override, FALSE)) bad <- c(bad, "b2: engine settings")
  want <- as.integer(kn_run2_seed(kn_run2_fc_seed_keys(d)) %% 2147483646L + 1L)
  if (!identical(x$engine$abm_seeds, y$engine$abm_seeds) || !identical(as.integer(x$engine$abm_seeds), want)) bad <- c(bad, "b3: abm_seeds")
  if (!identical(x$engine$build$build_id, y$engine$build$build_id)) bad <- c(bad, "b4: engine build")
  if (!(identical(parent_x, parent_y) && identical(parent_x, parent_T) && !is.na(parent_x))) bad <- c(bad, "b5: parent")
  list(ok = !length(bad), reason = paste(bad, collapse = "; "))
}

# N 3.3: identity (c): the same karyotypes in the same order, and x0 equal bit for bit. NA when a member has no map.
kl1f_id_c <- function(x, y) {
  if (is.null(x$map) || is.null(y$map)) return(list(ok = NA, reason = ""))
  ok <- identical(as.character(x$map$k), as.character(y$map$k)) && identical(x$x0, y$x0)
  list(ok = ok, reason = if (ok) "" else "c: map karyotypes or x0 differ")
}

# Facts of two maps of one pair (pair table columns map_identical, map_max_rel_diff, n_map).
kl1f_map_facts <- function(x, y) {
  if (is.null(x$map) || is.null(y$map)) return(list(map_identical = NA, map_max_rel_diff = NA_real_, n_map = NA_integer_))
  same_k <- identical(as.character(x$map$k), as.character(y$map$k))
  mx <- as.numeric(x$map$mean); my <- as.numeric(y$map$mean)
  list(map_identical = same_k && identical(mx, my),
       map_max_rel_diff = if (same_k && length(mx) == length(my) && length(my)) max(abs(mx - my)) / max(abs(my)) else NA_real_,
       n_map = nrow(x$map))
}

.kl1f_q_same <- function(x, y, h) if (is.null(x) || is.null(y)) NA else identical(x$q[[h]], y$q[[h]])

# N 3.5, item D: every two physical members of one data set (K0, F-default, the stage F records) with equal beta_forecast and
# identical map$k and map$mean must have identical q, replicates and x0. `recs`: named list of records (NULL absent).
# Returns list(n_compared, n_equal, unequal = pairs of names).
kl1f_item_d <- function(recs) {
  recs <- recs[!vapply(recs, is.null, NA)]
  nm <- names(recs)[vapply(recs, function(r) !is.null(r$map) && !is.null(r$q), NA)]
  nc <- 0L; ne <- 0L; bad <- character(0)
  if (length(nm) >= 2L) for (i in seq_len(length(nm) - 1L)) for (j in seq(i + 1L, length(nm))) {
    x <- recs[[nm[i]]]; y <- recs[[nm[j]]]
    if (!identical(x$beta_forecast, y$beta_forecast)) next
    if (!(identical(as.character(x$map$k), as.character(y$map$k)) && identical(as.numeric(x$map$mean), as.numeric(y$map$mean)))) next
    nc <- nc + 1L
    if (identical(x$q, y$q) && identical(x$replicates, y$replicates) && identical(x$x0, y$x0)) ne <- ne + 1L else bad <- c(bad, paste(nm[i], nm[j], sep = " vs "))
  }
  list(n_compared = nc, n_equal = ne, unequal = bad)
}

# N 3.4, item R: F-default against K0 on the fields the note names. Returns list(ok, differ = names of the fields that differ).
kl1f_item_r <- function(f, k0) {
  fields <- list(x0 = function(r) r$x0, replicates = function(r) r$replicates, q = function(r) r$q, status = function(r) r$status,
                 start_share = function(r) r$start_share, beta_forecast = function(r) r$beta_forecast,
                 map = function(r) if (is.null(r$map)) NULL else r$map[, c("k", "mean")], fit_ids = function(r) r$fit_ids,
                 engine_settings = function(r) r$engine$settings, abm_seeds = function(r) r$engine$abm_seeds,
                 build_id = function(r) r$engine$build$build_id)
  differ <- names(fields)[!vapply(fields, function(g) identical(g(f), g(k0)), NA)]
  list(ok = !length(differ), differ = differ)
}

# N 3.7, item S: unit measures of a member against package E's stored score units. `ours`, `stored`: data frames with one row per horizon
# (horizon, status, the KE4$unit_values columns, w1_failed, truth_out_share). Returns the comparison in long form, one row per horizon and column
# (KL1F$item_s_columns): `abs_diff` (0 when both are NA, Inf when only one is; for status and w1_failed 0 when equal, Inf when not) and `ours` (our value).
# Two pseudo columns are added for every ruling that may need them: `ratio_consistency` (abs_diff = |stored ratio - stored pred0 / stored base|; a stored value
# never leaves this function, only that difference) and `win_gap` (`ours` = our |wasserstein_pred - wasserstein_base|). The stored values themselves are not kept.
kl1f_item_s_rows <- function(ours, stored) {
  if (is.null(stored)) return(NULL)
  h <- intersect(as.character(ours$horizon), as.character(stored$horizon))
  num <- function(z) suppressWarnings(as.numeric(z))
  do.call(rbind, lapply(h, function(k) {
    a <- ours[as.character(ours$horizon) == k, , drop = FALSE]; b <- stored[as.character(stored$horizon) == k, , drop = FALSE]
    nd <- function(cn) { u <- num(a[[cn]]); v <- num(b[[cn]]); if (is.na(u) && is.na(v)) 0 else if (is.na(u) != is.na(v)) Inf else abs(u - v) }
    cols <- setdiff(KL1F$item_s_columns, c("status", "w1_failed"))
    d <- vapply(cols, nd, 0)
    o <- vapply(cols, function(cn) num(a[[cn]]), 0)
    st <- if (identical(as.character(a$status), as.character(b$status))) 0 else Inf
    fl <- if (identical(is.na(a$w1_failed), is.na(b$w1_failed)) && (is.na(a$w1_failed) || identical(as.logical(a$w1_failed), as.logical(b$w1_failed)))) 0 else Inf
    sp <- num(b$pred0); sb <- num(b$base); sr <- num(b$ratio)
    rc <- if (is.finite(sb) && sb > 0 && is.finite(sp) && is.finite(sr)) abs(sr - sp / sb) else if (is.na(sr) && !(is.finite(sb) && sb > 0)) 0 else if (is.na(sr)) Inf else 0
    wg <- abs(num(a$wasserstein_pred) - num(a$wasserstein_base))
    data.frame(horizon = as.numeric(k), column = c(cols, "status", "w1_failed", "ratio_consistency", "win_gap"), abs_diff = c(d, st, fl, rc, NA_real_), ours = c(o, NA_real_, NA_real_, NA_real_, wg), stringsAsFactors = FALSE)
  }))
}
# The verdict of those rows under a parameter set (default KL1F$item_s_params, option A): a row is equal when its column is in `tol` and abs_diff <= tol[column]; columns not in
# `tol` (ratio, win_gap) are not judged. Tie rule (params$tie): a win_wasserstein row is exempt (a tie, counted) when the same unit's win_gap row has `ours` <= params$tie$bound;
# a unit is one data set x member x horizon (`unit_key` when the rows have it, else the horizon). Returns list(n_compared = horizons compared, n_equal = horizons with every
# judged row equal, max_abs = largest abs_diff among the judged rows that are not exempt, row_ok, n_ties = tie units, n_tie_exempt = ties whose win_wasserstein row would have
# failed at its own tolerance, n_ratio_consistency = ratio_consistency rows judged).
kl1f_item_s_judge <- function(rows, params = KL1F$item_s_params) {
  if (is.null(rows) || !nrow(rows)) return(list(n_compared = 0L, n_equal = 0L, max_abs = NA_real_, row_ok = logical(0), exempt = logical(0), n_ties = 0L, n_tie_exempt = 0L, n_ratio_consistency = 0L))
  ukey <- if ("unit_key" %in% names(rows)) rows$unit_key else as.character(rows$horizon)
  judged <- rows$column %in% names(params$tol)
  tol_row <- ifelse(judged, params$tol[rows$column], NA_real_)
  fine <- !is.na(rows$abs_diff) & rows$abs_diff <= tol_row
  tie_row <- rep(FALSE, nrow(rows))
  if (!is.null(params$tie)) {
    gap <- rows$ours[rows$column == params$tie$gap_column]; names(gap) <- ukey[rows$column == params$tie$gap_column]
    gk <- gap[ukey]                                                   # our distance gap of the row's unit (NA when the unit has no win_gap row)
    tie_row <- rows$column == params$tie$column & !is.na(gk) & gk <= params$tie$bound
  }
  ok_row <- !judged | fine | tie_row
  by_h <- tapply(ok_row, ukey, all)
  list(n_compared = length(by_h), n_equal = sum(by_h), max_abs = if (any(judged & !tie_row)) max(rows$abs_diff[judged & !tie_row], na.rm = TRUE) else NA_real_, row_ok = unname(ok_row), exempt = tie_row,
       n_ties = sum(tie_row), n_tie_exempt = sum(tie_row & !fine), n_ratio_consistency = sum(rows$column %in% params$ratio_consistency_column))
}
kl1f_item_s <- function(ours, stored, params = KL1F$item_s_params) {
  rows <- kl1f_item_s_rows(ours, stored)
  c(kl1f_item_s_judge(rows, params), list(rows = rows))
}

# W1 with a fixed seed, km_seed("l1e_fc|w1") (OPEN ITEM 1): the same input gives the same value in every process; the caller's random state is restored.
kl1f_w1 <- function(cn, observed, forecast) {
  had <- exists(".Random.seed", envir = globalenv(), inherits = FALSE)
  old <- if (had) get(".Random.seed", envir = globalenv(), inherits = FALSE) else NULL
  on.exit(if (had) assign(".Random.seed", old, envir = globalenv()) else if (exists(".Random.seed", envir = globalenv(), inherits = FALSE)) rm(".Random.seed", envir = globalenv()), add = TRUE)
  set.seed(km_seed(KL1F$w1_seed_key))
  fm_w1(cn, observed, forecast)
}

# N 4.3: the noise-floor read of a pair on a data set: whether the pair's residual-prior option acted, from the first member's fit.
# `fit`: list(status, acts = named logical or NULL). NA where it cannot be read.
kl1f_acted <- function(fit, key) {
  if (is.na(key) || is.null(fit) || !identical(fit$status, "ok") || is.null(fit$acts) || !(key %in% names(fit$acts))) return(NA)
  isTRUE(unname(fit$acts[[key]]))
}

# The group of O-L1c of a data set from its O-L1b fit summary (N 2.2): "A", "B", "C", or NA when the fit is not ok / has no block.
kl1f_ol1c_group_of <- function(fit_l1b) {
  if (is.null(fit_l1b) || !identical(fit_l1b$status, "ok") || is.null(fit_l1b$l1b_block)) return(NA_character_)
  kl1e_ol1c_group(fit_l1b$l1b_block)
}

# ---- 5. The record of one data set (the unit step's result) ---------------------------------------------------------------

# The unit rows of one record against the target, as package E scores them (N 6): the checks of the scorer (fm_check_run on a copy whose
# variant is none; q is the mean of its replicates), then ke4_units_of_run. `run` NULL = no change. Returns a data frame by horizon.
kl1f_units_of <- function(run, target, scored, no_target = NULL, w1 = kl1f_w1) {
  hz <- KE4$horizons
  blank <- function(status, scored_h) {
    u <- data.frame(horizon = hz, scored = scored_h, status = status, stringsAsFactors = FALSE)
    for (v in KE4$unit_values) u[[v]] <- NA_real_
    u$w1_failed <- NA; u$truth_out_share <- NA_real_
    u
  }
  if (!is.null(no_target)) return(blank(no_target, NA))
  if (!is.null(run)) {
    if (!(run$variant %in% KL1F$fc_variants || run$variant %in% fm_rules$variants)) kl1f_defect(paste("unknown variant in a record:", run$variant))
    r2 <- run; if (run$variant %in% KL1F$fc_variants) r2$variant <- "none"
    d <- ke4_run_defect(r2, target$U)
    if (nzchar(d)) kl1f_defect(paste0(run$dataset_id, ": ", d))
  }
  th <- ke4_target_horizons(target)
  ke4_units_of_run(run, th$target, th$scored, w1 = w1)
}

# The record of one data set (the unit step's result; N 5, 6, 3). Everything it needs is in memory; the script reads the files.
#   id           one-row data frame: dataset_id, split, base_id, group, condition_id, rate_id, generator, design_id, view, beta_own
#   recs         named list of record infos (kl1f_done): K0, F-default, the stage F variants, A-dev, A-main, N, T (NULL where absent)
#   fits         named list by fit variant: list(id, status, sha_now, result_sha, acts, frame_sha, l1b_block); NULL where absent
#   target       the target record (NULL when none) and no_target its recorded reason; stored: package E's score units by member
#   mapping_group the frozen mapping's O-L1c group of this data set (NA: none); mapping_given: a mapping was given (then an iso data set with a group needs its row)
kl1f_unit_record <- function(id, recs, fits, target, no_target = NULL, stored = list(), mapping_group = NA_character_, mapping_given = FALSE) {
  d <- id$dataset_id; rate <- id$rate_id
  out <- list(id = id, kept = FALSE, members = NULL, pairs = NULL, item_d = NULL, item_s = NULL, ol1c_group = NA_character_)
  fd <- fits[["default"]]
  if (is.null(fd) || !identical(fd$status, "ok")) return(out)                                      # N 2.1: not kept
  out$kept <- TRUE
  if (is.null(target) && is.null(no_target)) kl1f_defect(paste0(d, ": neither a target record nor its recorded reason"))
  th <- NULL
  if (is.null(no_target)) { th <- ke4_target_horizons(target); fm_check_target(th$target) }
  scored <- if (is.null(th)) stats::setNames(rep(NA, 3L), as.character(KE4$horizons)) else th$scored
  fit_of <- function(v) { f <- fits[[v]]; if (is.null(f)) list(id = kl1f_fit_id(d, rate, v), sha_now = NA_character_, result_sha = NA_character_) else f }
  # -- each record is the record its place says (a stage F record that claims another variant, method or arm is a defect)
  for (nm in names(recs)) {
    info <- recs[[nm]]; if (!kl1f_done(info)) next
    rc <- info$rec
    want_m <- if (nm %in% c("K0", KL1F$fc_variants)) "karst" else kl1f_e_method(nm)
    want_v <- if (nm %in% KL1F$fc_variants) nm else "none"
    want_a <- if (nm == "T") "both" else if (nm %in% c("K0", KL1F$fc_variants, "N")) kl1f_arm_key(rate) else kn_run2_arm_key("oracle", rate, want_m)
    if (!identical(as.character(rc$dataset_id), d) || !identical(as.character(rc$method), want_m) || !identical(as.character(rc$variant), want_v) || !identical(as.character(rc$arm), want_a))
      kl1f_defect(sprintf("%s: the record of %s is not the record of its place (data set %s, method %s, variant %s, arm %s; wanted %s, %s, %s)", d, nm, rc$dataset_id, rc$method, rc$variant, rc$arm, want_m, want_v, want_a))
  }
  # -- the default member and the identity (a) of its sources
  ida_k0 <- kl1f_id_a(recs[["K0"]], fit_of("default"))
  ida_fd <- kl1f_id_a(recs[["F-default"]], fit_of("default"))
  default_src <- if (isTRUE(ida_k0$ok)) "E" else if (kl1f_done(recs[["F-default"]])) "F" else NA_character_
  ida_default <- if (identical(default_src, "E")) ida_k0 else if (identical(default_src, "F")) ida_fd else list(ok = NA, reason = "a: no default forecast (K0 fails (a) or is absent; F-default absent)")
  ida_b7b <- kl1f_id_a(recs[["F-B7b"]], fit_of("B7b"))
  # -- the members: record info, the member used, the id of the record
  grp <- if (identical(as.character(id$group), "iso")) kl1f_ol1c_group_of(fits[["O-L1b"]]) else NA_character_
  if (!is.na(grp) && !is.na(mapping_group) && !identical(grp, as.character(mapping_group)))
    kl1f_defect(sprintf("%s: the O-L1c group %s of the record differs from the frozen mapping's %s", d, grp, mapping_group))
  if (!is.na(grp) && is.na(mapping_group) && isTRUE(mapping_given))                            # N 2.2, as stage 1 (R/kn_l1e.R): a missing row of the frozen mapping is a defect
    kl1f_defect(sprintf("%s: the record has the O-L1c group %s but the frozen mapping has no row for it", d, grp))
  out$ol1c_group <- grp
  pick <- function(name) list(info = recs[[name]], source = name)
  mem <- list(
    default = if (identical(default_src, "E")) list(info = recs[["K0"]], source = "K0") else if (identical(default_src, "F")) list(info = recs[["F-default"]], source = "F-default") else list(info = NULL, source = NA_character_),
    `F-B7b` = pick("F-B7b"), `F-O-L1` = pick("F-O-L1"), `F-O-L1+B7b` = pick("F-O-L1+B7b"), `F-O-L1b` = pick("F-O-L1b"), `F-O-L1b+B7b` = pick("F-O-L1b+B7b"),
    `A-dev` = pick("A-dev"), `A-main` = pick("A-main"), N = pick("N"), T = pick("T"), NC = list(info = NULL, source = "NC"))
  c_member <- function(variant) {
    if (!identical(as.character(id$group), "iso")) return(list(info = NULL, source = NA_character_, why = "not applicable (O-L1c is a variant of iso data sets)"))
    if (is.na(grp)) return(list(info = NULL, source = NA_character_, why = "O-L1c group not defined (the O-L1b record is not ok)"))
    b7 <- grepl("+B7b", variant, fixed = TRUE)
    switch(grp,
           A = { s <- if (b7) "F-O-L1b+B7b" else "F-O-L1b"; list(info = recs[[s]], source = s, why = NULL) },
           B = if (b7) list(info = recs[["F-B7b"]], source = "F-B7b", why = NULL) else c(mem[["default"]], list(why = NULL)),
           C = list(info = recs[[variant]], source = variant, why = NULL))
  }
  mem[["F-O-L1c"]] <- c_member("F-O-L1c"); mem[["F-O-L1c+B7b"]] <- c_member("F-O-L1c+B7b")
  mem <- mem[KL1F$members]
  # -- unit rows, one computation per physical record
  cache <- list()
  units_of_info <- function(info) {
    key <- if (is.null(info)) "none" else info$forecast_id %||% paste(info$rec$method, info$rec$arm, info$rec$variant, sep = "|")
    if (!is.null(info) && !is.null(cache[[key]])) return(cache[[key]])
    u <- if (is.null(info)) NULL else if (!kl1f_done(info)) NULL else kl1f_units_of(info$rec, target, scored, no_target)
    if (!is.null(info)) cache[[key]] <<- u
    u
  }
  rows <- lapply(names(mem), function(m) {
    x <- mem[[m]]
    u <- if (m == "NC") kl1f_units_of(NULL, target, scored, no_target) else if (is.null(x$info) || !kl1f_done(x$info))
      kl1f_units_of_missing(scored, x$why %||% "missing") else units_of_info(x$info)
    u$member <- m; u$source_member <- x$source %||% NA_character_
    u$forecast_id <- if (m == "NC") paste(d, "fc", "no_change", "both", "none", sep = "__") else if (is.null(x$info)) NA_character_ else x$info$forecast_id %||% NA_character_
    u$start_share <- if (m == "NC") 1 else if (!is.null(x$info) && kl1f_done(x$info)) as.numeric(x$info$rec$start_share) else NA_real_
    u
  })
  out$members <- do.call(rbind, rows); rownames(out$members) <- NULL
  out$scored <- scored
  # -- the pairs
  out$pairs <- do.call(rbind, lapply(seq_len(nrow(KL1F$pairs)), function(i) kl1f_pair_row(KL1F$pairs[i, ], id, mem, recs, fits, ida_default, ida_b7b, default_src, grp)))
  # -- items D and S
  phys <- recs[intersect(c("K0", "F-default", KL1F$fc_variants), names(recs))]
  out$item_d <- kl1f_item_d(lapply(phys, function(i) if (kl1f_done(i)) i$rec else NULL))
  out$item_s <- do.call(rbind, lapply(c("K0", "A-dev", "A-main", "N", "T"), function(m) {
    info <- recs[[m]]
    rows <- if (kl1f_done(info) && !is.null(stored[[m]])) kl1f_item_s_rows(units_of_info(info), stored[[m]]) else NULL
    if (is.null(rows)) data.frame(member = m, record_present = kl1f_done(info), stored_present = !is.null(stored[[m]]), horizon = NA_real_, column = NA_character_, abs_diff = NA_real_, ours = NA_real_, stringsAsFactors = FALSE)
    else cbind(data.frame(member = m, record_present = TRUE, stored_present = TRUE, stringsAsFactors = FALSE), rows)
  }))
  out
}

# Unit rows of a member that has no completed record: status "missing" (or `why`) at every horizon.
kl1f_units_of_missing <- function(scored, why = "missing") {
  u <- data.frame(horizon = KE4$horizons, scored = unname(scored), status = if (identical(why, "missing")) "missing" else why, stringsAsFactors = FALSE)
  for (v in KE4$unit_values) u[[v]] <- NA_real_
  u$w1_failed <- NA; u$truth_out_share <- NA_real_
  u
}

# One row of the pair table (N 10). `pr`: a row of KL1F$pairs; `mem`: the members; `recs`, `fits`: as above.
kl1f_pair_row <- function(pr, id, mem, recs, fits, ida_default, ida_b7b, default_src, grp) {
  na <- NA
  row <- data.frame(split = id$split, dataset_id = id$dataset_id, base_id = id$base_id, group = id$group, rate_id = id$rate_id, arm = id$view,
                    pair = pr$pair, first = pr$first, baseline = pr$baseline, default_source = default_src %||% NA_character_,
                    id_a = na, id_b = na, id_c = na, reason = "", acted = na, ol1c_group = if (pr$iso_only) grp else NA_character_,
                    map_identical = na, map_max_rel_diff = NA_real_, q_identical_11 = na, q_identical_26 = na, q_identical_70 = na,
                    n_map = NA_integer_, frame_sha_equal = na, stringsAsFactors = FALSE)
  if (pr$iso_only && !identical(as.character(id$group), "iso")) return(NULL)
  fx <- mem[[pr$first]]$info; fy <- mem[[pr$baseline]]$info
  why <- character(0)
  # (a): of the default member where it is in the pair, and of F-B7b as a baseline
  ida <- list(ok = TRUE, reason = "")
  if ("default" %in% c(pr$first, pr$baseline)) ida <- ida_default
  if (identical(pr$baseline, "F-B7b")) ida <- if (isTRUE(ida$ok)) ida_b7b else ida
  # audit R2: the first member of P1 to P5 is a physical record: its fit_ids must name its planned fit with the sha256 of the file now
  if (pr$main && !is.na(pr$fit_first) && kl1f_done(fx)) {
    ff <- fits[[pr$fit_first]] %||% list(id = kl1f_fit_id(id$dataset_id, id$rate_id, pr$fit_first), sha_now = NA_character_, result_sha = NA_character_)
    fa <- kl1f_id_a(fx, ff)
    if (!fa$ok) { ida <- list(ok = FALSE, reason = sub("^a:", "a (first member):", fa$reason)) }
  }
  row$id_a <- ida$ok; if (!isTRUE(ida$ok) && nzchar(ida$reason)) why <- c(why, ida$reason)
  both <- kl1f_done(fx) && kl1f_done(fy) && !identical(pr$baseline, "NC")
  if (both) {
    x <- fx$rec; y <- fy$rec
    b <- kl1f_id_b(x, y, id$dataset_id, id$beta_own, fx$parent_sha, fy$parent_sha, recs[["T"]]$parent_sha %||% NA_character_)
    row$id_b <- b$ok; if (isFALSE(b$ok)) why <- c(why, b$reason)
    if (pr$ask_c) { cc <- kl1f_id_c(x, y); row$id_c <- cc$ok; if (isFALSE(cc$ok)) why <- c(why, cc$reason) }
    mf <- kl1f_map_facts(x, y)
    row$map_identical <- mf$map_identical; row$map_max_rel_diff <- mf$map_max_rel_diff; row$n_map <- mf$n_map
    for (h in c("11", "26", "70")) row[[paste0("q_identical_", h)]] <- .kl1f_q_same(x, y, h)
  } else if (kl1f_done(fx) && identical(pr$baseline, "NC")) row$n_map <- if (is.null(fx$rec$map)) NA_integer_ else nrow(fx$rec$map)
  if (pr$noise) row$acted <- kl1f_acted(fits[[pr$fit_first]], pr$acts_key)
  if (pr$frame_pair) {
    a <- fits[[pr$fit_first]]$frame_sha; bb <- fits[["B7b"]]$frame_sha
    row$frame_sha_equal <- if (is.null(a) || is.null(bb)) NA else identical(a, bb)
  }
  row$reason <- paste(why, collapse = "; ")
  row
}

# ---- 6. Statistics and labels (N 7, 8) -------------------------------------------------------------------------------------

.kl1f_rowmed <- function(m, na_rm = FALSE) {
  if (requireNamespace("matrixStats", quietly = TRUE)) matrixStats::rowMedians(m, na.rm = na_rm) else apply(m, 1L, stats::median, na.rm = na_rm)
}
.kl1f_base_means <- function(base, v, ids) as.numeric(tapply(v, factor(as.character(base), levels = ids), mean))

# D, Gamma and D / Gamma from per-unit values (N 7.2). `base`: base landscape of each unit; `s`: d(first, baseline); `g`: d(T, baseline) or
# NULL. D = median over base landscapes of the base means; the interval from one index matrix of whole base landscapes
# (fm_boot_indices(base, key)): D* and Gamma* are the medians of one resample. Below `min_base` base landscapes: "not evaluable". Returns a named list (cheap to build).
kl1f_dg <- function(base, s, g, key, r = NULL, n_boot = KL1F$n_boot, min_base = KL1F$min_base) {
  ids <- sort(unique(as.character(base)), method = "radix")
  out <- list(n_base = length(ids), status = "not evaluable", D = NA_real_, D_low = NA_real_, D_high = NA_real_,
              gamma = NA_real_, gamma_low = NA_real_, gamma_high = NA_real_, ratio = NA_real_, ratio_low = NA_real_, ratio_high = NA_real_,
              n_boot_gamma_nonpos = NA_integer_, w1ratio = NA_real_, w1ratio_low = NA_real_, w1ratio_high = NA_real_)
  if (length(ids) < min_base) return(out)
  bi <- fm_boot_indices(ids, key, n_boot)
  sb <- .kl1f_base_means(base, s, ids)
  Dstar <- .kl1f_rowmed(matrix(sb[bi$idx], nrow = n_boot))
  ci <- fm_interval(Dstar)
  out$status <- "ok"; out$D <- stats::median(sb); out$D_low <- ci[1L]; out$D_high <- ci[2L]
  if (!is.null(g)) {
    gb <- .kl1f_base_means(base, g, ids)
    Gstar <- .kl1f_rowmed(matrix(gb[bi$idx], nrow = n_boot))
    cg <- fm_interval(Gstar)
    out$gamma <- stats::median(gb); out$gamma_low <- cg[1L]; out$gamma_high <- cg[2L]
    out$n_boot_gamma_nonpos <- sum(Gstar <= 0)
    if (isTRUE(out$gamma_low > 0)) {
      pos <- Gstar > 0
      out$ratio <- out$D / out$gamma
      q <- fm_interval((Dstar / Gstar)[pos])
      out$ratio_low <- q[1L]; out$ratio_high <- q[2L]
    }
  }
  if (!is.null(r)) {                                   # E1 2.6: the median per base landscape, then the median over base landscapes
    rb <- vapply(ids, function(b) { v <- r[as.character(base) == b & is.finite(r)]; if (length(v)) stats::median(v) else NA_real_ }, 0)
    if (any(is.finite(rb))) {
      Rstar <- .kl1f_rowmed(matrix(rb[bi$idx], nrow = n_boot), na_rm = TRUE)
      cr <- fm_interval(Rstar)
      out$w1ratio <- stats::median(rb, na.rm = TRUE); out$w1ratio_low <- cr[1L]; out$w1ratio_high <- cr[2L]
    }
  }
  out
}

# N 8.1: the label of a cell, in the fixed order. `st`: a one-row result of kl1f_dg (or the cell row with the same columns).
kl1f_margin_holds <- function(st, margin = KL1F$margin) {
  isTRUE(st$gamma_low > 0) && isTRUE(st$D_low >= -margin * st$gamma) && isTRUE(st$D_high <= margin * st$gamma)
}
kl1f_label <- function(st, margin = KL1F$margin) {
  if (!identical(st$status, "ok") || is.na(st$D_low)) return("not evaluable")                    # 0
  if (isTRUE(st$D_low > 0)) return("better")                                                    # 1
  if (isTRUE(st$D_high < 0)) return("worse")                                                    # 2
  if (kl1f_margin_holds(st, margin)) return("no change")                                        # 3
  if (!isTRUE(st$gamma_low > 0)) return("no headroom")                                          # 4
  "unclear"                                                                                     # 5
}
# the label of the amendment's own set: rules 0 to 2 only (N 7.2, "beside")
kl1f_label_wide <- function(st) {
  if (!identical(st$status, "ok") || is.na(st$D_low)) "not evaluable" else if (isTRUE(st$D_low > 0)) "better" else if (isTRUE(st$D_high < 0)) "worse" else "neither"
}

# N 4.3 (r1): the verdict of one pair's noise floor against the Gamma of its main-reading cell.
#   gamma, gamma_low: Gamma's estimate and lower end; D0 / D0_low / D0_high with D0_source ("cell", "pooled", "not measured");
#   n_units0 and A0 (largest |d| on the whole noise-floor set).
kl1f_floor_verdict <- function(gamma, gamma_low, D0_low, D0_high, D0_source, n_units0, A0, margin = KL1F$margin) {
  if (!isTRUE(gamma_low > 0)) return("not judged")
  bound <- margin * gamma
  if (!identical(D0_source, "not measured") && is.finite(D0_low) && is.finite(D0_high))
    return(if (D0_low >= -bound && D0_high <= bound) "pass" else "fail")
  if (isTRUE(n_units0 >= 1) && isTRUE(is.finite(A0)) && A0 <= bound) "pass" else "not measured"
}

# N 8.2 (amendment 6.2): the outcome row from the five main labels (a named character vector P1..P5) and the gate.
kl1f_outcome <- function(labels, floors) {
  issued <- all(floors[KL1F$noise_pairs] == "pass")
  also_worse <- names(labels)[labels == "worse"]
  if (!issued) return(list(issued = FALSE, outcome = 0L, text = "not issued: a noise floor of P1, P2, P4 or P5 did not pass (S-F3)", variants = "", also_worse = ""))
  four <- labels[KL1F$noise_pairs]
  if (any(four == "better")) return(list(issued = TRUE, outcome = 1L, text = "a residual prior is better on the forecast", variants = paste(names(four)[four == "better"], collapse = ","), also_worse = paste(also_worse, collapse = ",")))
  if (any(four == "worse")) return(list(issued = TRUE, outcome = 2L, text = "none better, one worse: forecast no-harm is recommended as criterion (vi); Tao decides", variants = paste(names(four)[four == "worse"], collapse = ","), also_worse = paste(also_worse, collapse = ",")))
  if (all(four == "no change")) return(list(issued = TRUE, outcome = 3L, text = "the forecast is insensitive to the residual prior here", variants = "", also_worse = paste(also_worse, collapse = ",")))
  list(issued = TRUE, outcome = 4L, text = "unclear; the labels as they are", variants = "", also_worse = paste(also_worse, collapse = ","))
}

# ---- 7. Cells and assembly of the tables (N 7, 10) ---------------------------------------------------------------------------

# A member's evaluability for a measure (E1 6): status ok and a finite value.
.kl1f_ev <- function(M, member, ms) M[[member]]$status == "ok" & is.finite(as.numeric(M[[member]][[ms]]))

# One cell of one pair and one measure (N 7.2). Returns a named list. `UF`: the unit frame (one row per data set x horizon; base_key, truth_valid);
# `M`: the unit values of every member aligned to UF; `keep`: units of the cell that are usable for the pair; `key`: the bootstrap key.
# E = evaluable for first, baseline and T together; W = for the two members alone (the amendment's own set, "wide").
kl1f_cell_stat <- function(UF, M, first, baseline, ms, keep, key, keyW, acted = NULL) {
  tv <- keep & UF$truth_valid %in% TRUE
  ef <- .kl1f_ev(M, first, ms); eb <- .kl1f_ev(M, baseline, ms); et <- .kl1f_ev(M, "T", ms)
  E <- tv & ef & eb & et; W <- tv & ef & eb
  nbad <- (!ef) + (!eb) + (!et)
  s <- as.numeric(M[[first]][[ms]]) - as.numeric(M[[baseline]][[ms]])
  g <- as.numeric(M[["T"]][[ms]]) - as.numeric(M[[baseline]][[ms]])
  st <- kl1f_dg(UF$base_key[E], s[E], g[E], key, r = if (ms == "log_score") as.numeric(M[[first]][["ratio"]])[E] else NULL)
  sw <- kl1f_dg(UF$base_key[W], s[W], NULL, keyW)
  list(n_units = sum(E), n_units_ab = sum(W), n_lost_first = sum(tv & !ef & eb & et), n_lost_baseline = sum(tv & ef & !eb & et),
             n_lost_T = sum(tv & ef & eb & !et), n_lost_several = sum(tv & nbad >= 2L), n_base = st$n_base, status = st$status,
             D = st$D, D_low = st$D_low, D_high = st$D_high, D_interval_degenerate = isTRUE(st$D_low == st$D_high),
             D_wide = sw$D, D_wide_low = sw$D_low, D_wide_high = sw$D_high, n_base_wide = sw$n_base, label_wide = kl1f_label_wide(sw),
             gamma = st$gamma, gamma_low = st$gamma_low, gamma_high = st$gamma_high, ratio = st$ratio, ratio_low = st$ratio_low, ratio_high = st$ratio_high,
             n_boot_gamma_nonpos = st$n_boot_gamma_nonpos, w1ratio_first = st$w1ratio, w1ratio_first_low = st$w1ratio_low, w1ratio_first_high = st$w1ratio_high,
             n_ds_acted = if (is.null(acted)) NA_integer_ else length(unique(UF$dataset_id[E & acted %in% TRUE])),
             n_base_acted = if (is.null(acted)) NA_integer_ else length(unique(UF$base_key[E & acted %in% TRUE])))
}

# Strata and levels of a pair (N 7.1). Horizons are pooled in every stratum but `horizon`.
kl1f_strata <- function(pr) {
  x <- rbind(data.frame(stratum = "all", level = "all", stringsAsFactors = FALSE),
             data.frame(stratum = "horizon", level = as.character(KL1F$horizons), stringsAsFactors = FALSE),
             data.frame(stratum = "generator", level = KL1F$generators, stringsAsFactors = FALSE),
             if (isTRUE(pr$noise)) data.frame(stratum = "acted", level = c("yes", "no"), stringsAsFactors = FALSE),
             data.frame(stratum = "support", level = "differs", stringsAsFactors = FALSE))
  x[, c("stratum", "level")]
}
kl1f_boot_key <- function(pair, group, arm, rate_set, stratum, level, measure) paste("L1F|boot", pair, group, arm, rate_set, stratum, level, measure, sep = "|")

# The pair attributes of the table, aligned to the unit frame: usable (no failure of (a), (b), (c)), fail_c (failed only (c): the
# stratum `support = differs`), acted.
.kl1f_pair_attr <- function(PT, pair, UF) {
  p <- PT[PT$pair == pair, , drop = FALSE]
  m <- match(UF$dataset_id, p$dataset_id)
  fa <- p$id_a %in% FALSE; fb <- p$id_b %in% FALSE; fc <- p$id_c %in% FALSE
  list(usable = !is.na(m) & !(fa | fb | fc)[m], fail_c = !is.na(m) & (fc & !fa & !fb)[m], acted = p$acted[m])
}

.kl1f_sel <- function(UF, g, rs) UF$group == g & UF$arm == unname(KL1F$view_of_rate[KL1F$rate_sets[[rs]][1L]]) & UF$rate_id %in% KL1F$rate_sets[[rs]]
.kl1f_strat_sel <- function(UF, PA, stratum, level) {
  switch(stratum, all = rep(TRUE, nrow(UF)), horizon = UF$horizon == as.numeric(level), generator = UF$generator == level,
         acted = PA$acted %in% (level == "yes") & !is.na(PA$acted), support = rep(TRUE, nrow(UF)))
}

# The widest pooling of the noise-floor set of a pair (N 4.3, O5): all groups, all rate levels, both views; base landscapes keyed by the base id alone (N 7.1: base landscape = base_seed; audit C4). Returns the D statistic row (n_base < 6: status "not evaluable").
kl1f_pooled_d0 <- function(UF, M, pr, PA, ms = "log_score") {
  keep <- PA$usable & PA$acted %in% FALSE
  U2 <- UF; U2$base_key <- UF$base_id                       # N 7.1: base landscape = base_seed (audit C4)
  st <- kl1f_cell_stat(U2, M, pr$first, pr$baseline, ms, keep, kl1f_boot_key(pr$pair, "all", "all", "all", "acted", "no", ms),
                       kl1f_boot_key(pr$pair, "all", "all", "all", "acted_wide", "no", ms))
  st
}

# The unit-level floor of a pair on its whole noise-floor set (N 4.3): n_units0, share of units with q bit-identical, share with
# |d| <= 1e-9, the largest |d| (A0). `qid`: q_identical per unit (aligned to UF; NA where the pair has none).
kl1f_unit_floor <- function(UF, M, pr, PA, qid, ms = "log_score") {
  keep <- PA$usable & PA$acted %in% FALSE & UF$truth_valid %in% TRUE & .kl1f_ev(M, pr$first, ms) & .kl1f_ev(M, pr$baseline, ms)
  d <- as.numeric(M[[pr$first]][[ms]]) - as.numeric(M[[pr$baseline]][[ms]])
  data.frame(n_ds0 = length(unique(UF$dataset_id[keep])), n_units0 = sum(keep), n_base0 = length(unique(UF$base_id[keep])),
             share_q_identical = if (sum(keep)) mean(qid[keep] %in% TRUE) else NA_real_,
             share_within_1e9 = if (sum(keep)) mean(abs(d[keep]) <= KL1F$tol_unit_equal) else NA_real_,
             A0 = if (sum(keep)) max(abs(d[keep])) else NA_real_, stringsAsFactors = FALSE)
}

# The position between the references (N 7.3) for one cell of units `keep`: per member G_m = median over base landscapes of the
# per-base mean of LS_m - LS_N, with an interval; pos_m = G_m / G_T where G_T's interval lies above 0; ratio and level per member. Members of C only (11 rows).
kl1f_position_cell <- function(UF, M, keep, key) {
  mem <- setdiff(KL1F$members, c("NC", KL1F$beside_variants)); all_m <- c(mem, "NC")      # N 7.3: C holds the main members; O-L1c (beside, iso only) is not in it
  ok <- keep & UF$truth_valid %in% TRUE
  for (m in setdiff(all_m, "NC")) ok <- ok & .kl1f_ev(M, m, "log_score")
  base <- UF$base_key[ok]
  ids <- sort(unique(as.character(base)), method = "radix")
  rows <- lapply(all_m, function(m) data.frame(member = m, n_units = sum(ok), n_base = length(ids), mean_level = NA_real_, G = NA_real_, G_low = NA_real_, G_high = NA_real_,
                                               pos = NA_real_, pos_low = NA_real_, pos_high = NA_real_, ratio_median = NA_real_, ratio_low = NA_real_,
                                               ratio_high = NA_real_, stringsAsFactors = FALSE))
  names(rows) <- all_m
  if (length(ids) < KL1F$min_base) return(do.call(rbind, rows))
  bi <- fm_boot_indices(ids, key, KL1F$n_boot)
  ls_of <- function(m) as.numeric(M[[m]][["log_score"]])[ok]
  lsn <- ls_of("N")
  gstar <- list(); gb <- list()
  for (m in all_m) {
    v <- ls_of(m) - lsn
    b <- .kl1f_base_means(base, v, ids); gb[[m]] <- b
    gstar[[m]] <- .kl1f_rowmed(matrix(b[bi$idx], nrow = KL1F$n_boot))
    ci <- fm_interval(gstar[[m]])
    rows[[m]]$G <- stats::median(b); rows[[m]]$G_low <- ci[1L]; rows[[m]]$G_high <- ci[2L]
    rows[[m]]$mean_level <- stats::median(.kl1f_base_means(base, ls_of(m), ids))
    r <- as.numeric(M[[m]][["ratio"]])[ok]
    rb <- vapply(ids, function(bb) { z <- r[as.character(base) == bb & is.finite(r)]; if (length(z)) stats::median(z) else NA_real_ }, 0)
    if (any(is.finite(rb))) {
      rs <- fm_interval(.kl1f_rowmed(matrix(rb[bi$idx], nrow = KL1F$n_boot), na_rm = TRUE))
      rows[[m]]$ratio_median <- stats::median(rb, na.rm = TRUE); rows[[m]]$ratio_low <- rs[1L]; rows[[m]]$ratio_high <- rs[2L]
    }
  }
  gt <- rows[["T"]]
  if (isTRUE(gt$G_low > 0)) for (m in all_m) {
    pos <- gstar[["T"]] > 0
    q <- fm_interval((gstar[[m]] / gstar[["T"]])[pos])
    rows[[m]]$pos <- rows[[m]]$G / gt$G; rows[[m]]$pos_low <- q[1L]; rows[[m]]$pos_high <- q[2L]
  }
  do.call(rbind, rows)
}

# Fig. 2d (N 7.4). rho of one member over the evaluable units of one horizon (at least 20), and the paired statistic of two members.
kl1f_rho_member <- function(UF, M, member, keep, h) {
  ok <- keep & UF$truth_valid %in% TRUE & UF$horizon == h & M[[member]]$status == "ok" & is.finite(M[[member]]$pred0) & is.finite(M[[member]]$base)
  list(n = sum(ok), rho = if (sum(ok) >= KL1F$min_units_rho) fm_spearman(M[[member]]$base[ok], M[[member]]$pred0[ok]) else NA_real_)
}
kl1f_rho_pair <- function(UF, M, first, baseline, keep, key) {
  ok <- keep & UF$truth_valid %in% TRUE
  for (m in c(first, baseline)) ok <- ok & M[[m]]$status == "ok" & is.finite(M[[m]]$pred0) & is.finite(M[[m]]$base)
  u <- data.frame(unit_id = UF$unit_id[ok], base_id = UF$base_key[ok], horizon = UF$horizon[ok], base = M[[first]]$base[ok],
                  pred0_a = M[[first]]$pred0[ok], pred0_b = M[[baseline]]$pred0[ok], stringsAsFactors = FALSE)
  if (!nrow(u)) return(list(stat = data.frame(key = key, n_units = 0L, n_base = 0L, estimate = NA_real_, ci_low = NA_real_, ci_high = NA_real_, status = "not evaluable"), by = NULL))
  list(stat = fm_stat_rho(u, key, rules = utils::modifyList(fm_rules, list(n_boot = KL1F$n_boot))), by = fm_rho_diff(u)$by_horizon)
}

# The class of a recorded outcome (E1 6; audit C8): the outcome text up to its first colon ("fit failed", "fit has no map", "engine error caught and recorded", "no target record"),
# without a horizon number ("no positive population (every replicate extinct)"); a member that does not apply is its own class.
kl1f_status_class <- function(status) {
  x <- sub(":.*$", "", status); x <- gsub(" at [0-9]+ \\(", " (", x)
  ifelse(startsWith(status, "not applicable"), "not applicable", paste0("outcome: ", x))
}
.kl1f_rows_df <- function(rows) {                      # a list of equal named lists of scalars -> a data frame (one pass; data.frame() per row is slow)
  nm <- names(rows[[1L]])
  out <- lapply(nm, function(n) unlist(lapply(rows, function(r) r[[n]]), use.names = FALSE)); names(out) <- nm
  as.data.frame(out, stringsAsFactors = FALSE)
}
.kl1f_bind <- function(rows) { rows <- Filter(Negate(is.null), rows); if (!length(rows)) NULL else { x <- do.call(rbind, rows); rownames(x) <- NULL; x } }

# The unit table and the unit frame from the records of the kept data sets. `cells`: the consequence-4 cells (ke4_join_cells).
kl1f_unit_tables <- function(recs, cells) {
  K <- Filter(function(r) isTRUE(r$kept), recs)
  if (!length(K)) kl1f_defect("no kept data set")
  U <- .kl1f_bind(lapply(K, function(r) {
    i <- r$id; m <- r$members
    base <- data.frame(split = i$split, dataset_id = i$dataset_id, base_id = as.character(i$base_id), group = i$group, condition_id = i$condition_id,
                       rate_id = i$rate_id, generator = i$generator, design_id = i$design_id, arm = i$view, stringsAsFactors = FALSE)
    cbind(base[rep(1L, nrow(m)), , drop = FALSE], m)
  }))
  U <- ke4_join_cells(U, cells)
  U$unit_id <- paste(U$dataset_id, U$horizon, sep = "|")
  U <- U[order(U$dataset_id, U$horizon, match(U$member, KL1F$members), method = "radix"), , drop = FALSE]; rownames(U) <- NULL
  UF <- U[U$member == "NC", , drop = FALSE]; rownames(UF) <- NULL
  UF$base_key <- UF$base_id
  M <- lapply(KL1F$members, function(mm) {
    x <- U[U$member == mm, , drop = FALSE]
    x <- x[match(UF$unit_id, x$unit_id), , drop = FALSE]
    x$status[is.na(x$status)] <- "missing"
    x
  }); names(M) <- KL1F$members
  list(U = U, UF = UF, M = M)
}

# Everything of F.7 from the records of all data sets (N 3 to 10). `recs`: the unit records (kl1f_unit_record), one per planned data set;
# `planned`: the planned data sets (id fields, group); `cells`: consequence-4 cells; `repro`: item R rows (data frame: group, rate_id, rank,
# ok, differ, node_K0, node_F) or NULL. Stops (class kl1f_defect) on a defect of item D or S, on a main pair failing (b) and on a failed
# item R: no label is made then. Returns a list of tables and `checks` (every assertion with its count).
kl1f_assemble <- function(recs, planned, cells, repro = NULL, require_repro = TRUE, item_s_params = KL1F$item_s_params, require_s = TRUE) {
  checks <- character(0); note <- function(...) checks <<- c(checks, sprintf(...))
  T0 <- kl1f_unit_tables(recs, cells); U <- T0$U; UF <- T0$UF; M <- T0$M
  K <- Filter(function(r) isTRUE(r$kept), recs)
  note("planned data sets %d, kept %d (default fit record ok)", nrow(planned), length(K))
  PT <- .kl1f_bind(lapply(K, function(r) r$pairs))
  PT$q_any <- NA
  # ---- items D, S, R, N (identity table) ----
  idD <- do.call(rbind, lapply(K, function(r) data.frame(group = r$id$group, rate_id = r$id$rate_id, n_compared = r$item_d$n_compared, n_equal = r$item_d$n_equal)))
  if (sum(idD$n_compared - idD$n_equal) > 0L) kl1f_defect(sprintf("item D: %d pair(s) of forecasts with equal maps and beta differ (a wrapper that is not deterministic); no label is issued", sum(idD$n_compared - idD$n_equal)))
  note("item D: %d pairs compared, %d equal", sum(idD$n_compared), sum(idD$n_equal))
  S <- .kl1f_bind(lapply(K, function(r) cbind(dataset_id = r$id$dataset_id, group = r$id$group, rate_id = r$id$rate_id, r$item_s)))
  Sx <- S[S$stored_present %in% TRUE & !is.na(S$horizon), , drop = FALSE]
  Sx$unit_key <- paste(Sx$dataset_id, Sx$member, Sx$horizon, sep = "|")
  ju <- kl1f_item_s_judge(Sx, item_s_params)
  Sx$row_ok <- ju$row_ok; Sx$exempt <- ju$exempt
  unit_ok <- tapply(Sx$row_ok, Sx$unit_key, all)
  mem_of_unit <- sub("^[^|]*\\|([^|]*)\\|.*$", "\\1", names(unit_ok))
  s_members <- c("K0", "A-dev", "A-main", "N", "T")
  s_comp <- vapply(s_members, function(m) sum(mem_of_unit == m), 0L); s_eq <- vapply(s_members, function(m) sum(unit_ok[mem_of_unit == m]), 0L)
  s_nc <- vapply(s_members, function(m) sum(S$member == m & S$record_present %in% TRUE & !(S$stored_present %in% TRUE)), 0L)   # a record, no stored score record
  if (any(!unit_ok)) kl1f_defect(sprintf("item S: %d of %d unit measure rows (data set x member x horizon) of package E's members differ from the stored scores under the parameter set '%s' (largest judged difference %g); no label is issued",
                                         sum(!unit_ok), length(unit_ok), item_s_params$name, ju$max_abs))
  note("item S under the parameter set '%s': %s", item_s_params$name, paste(sprintf("%s compared %d equal %d not compared %d", s_members, s_comp, s_eq, s_nc), collapse = "; "))
  note("item S: %d win_wasserstein tie row(s) (our two distances within the tie bound; %d of them would have differed), %d ratio_consistency row(s) judged", ju$n_ties, ju$n_tie_exempt, ju$n_ratio_consistency)
  if (any(s_nc > 0L)) note("GATE NOTE: item S: %d record(s) of package E have no stored score record to compare with (%s)", sum(s_nc), paste(s_members[s_nc > 0L], s_nc[s_nc > 0L], sep = " ", collapse = ", "))
  if (require_s && any(s_comp == 0L)) kl1f_defect(sprintf("item S: member(s) %s have 0 rows compared (no stored score record found): item S cannot pass on nothing", paste(s_members[s_comp == 0L], collapse = ", ")))
  if (is.null(repro)) { if (require_repro) kl1f_defect("item R has not been run (no reproduction table): F.7 needs it") ; note("item R: not given (tests only)") }
  else {
    if (!all(repro$ok)) kl1f_defect(sprintf("item R: %d of %d reproductions of package E differ (S-F2): %s", sum(!repro$ok), nrow(repro), paste(unique(repro$differ[!repro$ok]), collapse = " | ")))
    note("item R: %d reproductions, all identical", nrow(repro))
  }
  mp <- PT[PT$pair %in% KL1F$main_pairs & PT$group == "iso" & PT$arm == "oracle", , drop = FALSE]
  if (any(mp$id_b %in% FALSE)) kl1f_defect(sprintf("%d pair(s) of the main reading fail identity (b) (S-F2)", sum(mp$id_b %in% FALSE)))
  note("identity (b): %d pairs asked, %d failed (main reading 0)", sum(!is.na(PT$id_b)), sum(PT$id_b %in% FALSE))
  note("identity (c): %d pairs asked, %d failed", sum(!is.na(PT$id_c)), sum(PT$id_c %in% FALSE))
  noise <- PT[PT$pair %in% KL1F$noise_pairs & PT$acted %in% FALSE, , drop = FALSE]
  itemN <- data.frame(pair = KL1F$noise_pairs, stringsAsFactors = FALSE)
  itemN$n_pairs <- vapply(itemN$pair, function(p) sum(noise$pair == p & !is.na(noise$map_identical)), 0L)
  itemN$n_bit_identical <- vapply(itemN$pair, function(p) sum(noise$pair == p & noise$map_identical %in% TRUE), 0L)
  itemN$n_within_tol <- vapply(itemN$pair, function(p) sum(noise$pair == p & (noise$map_identical %in% TRUE | noise$map_max_rel_diff <= KL1F$tol_map_rel), na.rm = TRUE), 0L)
  itemN$n_noise_no_map <- vapply(itemN$pair, function(p) sum(noise$pair == p & is.na(noise$map_identical)), 0L)
  itemN$largest <- vapply(itemN$pair, function(p) { z <- noise$map_max_rel_diff[noise$pair == p]; if (any(is.finite(z))) max(z[is.finite(z)]) else if (any(noise$pair == p & noise$map_identical %in% TRUE)) 0 else NA_real_ }, 0)
  itemN$n_frame_differ <- vapply(itemN$pair, function(p) sum(noise$pair == p & noise$frame_sha_equal %in% FALSE), 0L)
  itemN$n_above <- itemN$n_pairs - itemN$n_within_tol + itemN$n_frame_differ
  seed_reading <- if (sum(itemN$n_pairs) == 0L) "not measured (item N)" else if (sum(itemN$n_above) == 0L) "confirmed (item N)" else "refuted (item N)"
  note("item N: %d noise-floor pairs with maps, %d above %g or with a frame hash that differs; reading %s", sum(itemN$n_pairs), sum(itemN$n_above), KL1F$tol_map_rel, seed_reading)
  # ---- pair attributes aligned to the unit frame ----
  PA <- lapply(KL1F$pairs$pair, function(p) .kl1f_pair_attr(PT, p, UF)); names(PA) <- KL1F$pairs$pair
  qid_of <- function(p) { pp <- PT[PT$pair == p, , drop = FALSE]; m <- match(UF$dataset_id, pp$dataset_id)
    out <- rep(NA, nrow(UF)); for (h in KL1F$horizons) { sel <- UF$horizon == h; out[sel] <- pp[[paste0("q_identical_", h)]][m[sel]] }; out }
  # ---- cells ----
  rows <- list(); n_row <- 0L
  for (i in seq_len(nrow(KL1F$pairs))) {
    pr <- KL1F$pairs[i, ]; at <- PA[[pr$pair]]
    for (g in KL1F$groups) {
      if (isTRUE(pr$iso_only) && g != "iso") next
      for (rs in names(KL1F$rate_sets)) {
        view <- unname(KL1F$view_of_rate[KL1F$rate_sets[[rs]][1L]])
        sel <- .kl1f_sel(UF, g, rs)
        st_tab <- kl1f_strata(pr)
        for (k in seq_len(nrow(st_tab))) {
          stv <- st_tab$stratum[k]; lv <- st_tab$level[k]
          keep <- sel & .kl1f_strat_sel(UF, at, stv, lv) & (if (stv == "support") at$fail_c else at$usable)
          pl <- planned$group == g & planned$rate_id %in% KL1F$rate_sets[[rs]] & (if (stv == "generator") planned$generator == lv else TRUE)
          in_cell <- sel & .kl1f_strat_sel(UF, at, stv, lv)
          kept_ds <- length(unique(UF$dataset_id[in_cell])); usable_ds <- length(unique(UF$dataset_id[in_cell & (if (stv == "support") at$fail_c else at$usable)]))
          for (ms in KL1F$paired_measures) {
            key <- kl1f_boot_key(pr$pair, g, view, rs, stv, lv, ms); keyW <- kl1f_boot_key(pr$pair, g, view, rs, paste0(stv, "_wide"), lv, ms)
            cs <- kl1f_cell_stat(UF, M, pr$first, pr$baseline, ms, keep, key, keyW, acted = if (isTRUE(pr$noise)) at$acted else NULL)
            role <- if (pr$pair %in% KL1F$main_pairs && identical(c(g, view, rs, stv, lv, ms), unlist(KL1F$main_cell[c("group", "arm", "rate_set", "stratum", "level", "measure")], use.names = FALSE))) "main" else "beside"
            n_row <- n_row + 1L
            rows[[n_row]] <- c(list(pair = pr$pair, group = g, arm = view, rate_set = rs, stratum = stv, level = lv, measure = ms, role = role,
                                    n_ds_planned = if (stv %in% c("acted", "support")) NA_integer_ else sum(pl), n_ds_kept = kept_ds, n_ds_usable = usable_ds,
                                    n_units_planned = if (stv %in% c("acted", "support")) NA_integer_ else sum(pl) * (if (stv == "horizon") 1L else length(KL1F$horizons))),
                               cs, list(key = key, seed = km_seed(key)))
          }
        }
      }
    }
  }
  C <- .kl1f_rows_df(rows)
  note("cells: %d rows (%d pairs, %d with status ok)", nrow(C), length(unique(C$pair)), sum(C$status == "ok"))
  # ---- labels, noise floor, gate ----
  D0pool <- lapply(KL1F$noise_pairs, function(p) kl1f_pooled_d0(UF, M, KL1F$pairs[KL1F$pairs$pair == p, ], PA[[p]])); names(D0pool) <- KL1F$noise_pairs
  UFl <- lapply(KL1F$noise_pairs, function(p) kl1f_unit_floor(UF, M, KL1F$pairs[KL1F$pairs$pair == p, ], PA[[p]], qid_of(p))); names(UFl) <- KL1F$noise_pairs
  LS <- C[C$measure == "log_score", , drop = FALSE]
  lab_rows <- lapply(seq_len(nrow(LS)), function(j) {
    x <- LS[j, , drop = FALSE]
    lab <- kl1f_label(x)
    out <- data.frame(pair = x$pair, group = x$group, arm = x$arm, rate_set = x$rate_set, stratum = x$stratum, level = x$level, role = x$role, label = lab,
                      within_margin = kl1f_margin_holds(x), headroom = isTRUE(x$gamma_low > 0), D = x$D, D_low = x$D_low, D_high = x$D_high,
                      gamma = x$gamma, gamma_low = x$gamma_low, gamma_high = x$gamma_high,
                      ratio = x$ratio, ratio_low = x$ratio_low, ratio_high = x$ratio_high, D0 = NA_real_, D0_low = NA_real_, D0_high = NA_real_,
                      D0_source = NA_character_, floor = NA_character_, A0 = NA_real_, n_base = x$n_base, n_units = x$n_units, label_wide = x$label_wide,
                      n_ds_acted = x$n_ds_acted, n_base_acted = x$n_base_acted, label_acted = NA_character_,
                      D_interval_degenerate = x$D_interval_degenerate, stringsAsFactors = FALSE)
    if (x$pair %in% KL1F$noise_pairs && x$stratum == "all") {
      c0 <- C[C$pair == x$pair & C$group == x$group & C$arm == x$arm & C$rate_set == x$rate_set & C$stratum == "acted" & C$level == "no" & C$measure == "log_score", , drop = FALSE]
      pool <- D0pool[[x$pair]]
      if (nrow(c0) && identical(c0$status, "ok")) { out$D0 <- c0$D; out$D0_low <- c0$D_low; out$D0_high <- c0$D_high; out$D0_source <- "cell" }
      else if (identical(pool$status, "ok")) { out$D0 <- pool$D; out$D0_low <- pool$D_low; out$D0_high <- pool$D_high; out$D0_source <- "pooled" }
      else out$D0_source <- "not measured"
      u0 <- UFl[[x$pair]]; out$A0 <- u0$A0
      out$floor <- kl1f_floor_verdict(x$gamma, x$gamma_low, out$D0_low, out$D0_high, out$D0_source, u0$n_units0, u0$A0)
      ca <- C[C$pair == x$pair & C$group == x$group & C$arm == x$arm & C$rate_set == x$rate_set & C$stratum == "acted" & C$level == "yes" & C$measure == "log_score", , drop = FALSE]
      out$label_acted <- if (nrow(ca)) kl1f_label(ca) else NA_character_
    }
    out
  })
  Lb <- .kl1f_bind(lab_rows)
  mc <- KL1F$main_cell
  main_rows <- Lb[Lb$group == mc$group & Lb$arm == mc$arm & Lb$rate_set == mc$rate_set & Lb$stratum == "all" & Lb$pair %in% KL1F$main_pairs, , drop = FALSE]
  floors <- stats::setNames(main_rows$floor[match(KL1F$noise_pairs, main_rows$pair)], KL1F$noise_pairs); floors[is.na(floors)] <- "not measured"
  labels5 <- stats::setNames(main_rows$label[match(KL1F$main_pairs, main_rows$pair)], KL1F$main_pairs)
  oc <- kl1f_outcome(labels5, floors)
  Lb$issued <- ifelse(Lb$role == "main", oc$issued, TRUE)
  for (p in KL1F$noise_pairs) Lb[[paste0("floor_", p)]] <- unname(floors[p])
  Lb$rule_version <- KL1F$rule_version
  note("floors (main reading): %s; labels issued: %s", paste(names(floors), floors, sep = "=", collapse = " "), oc$issued)
  # ---- the outcome row ----
  O <- data.frame(reading = "main", issued = oc$issued, outcome = oc$outcome, outcome_text = oc$text, variants = oc$variants, also_worse = oc$also_worse,
                  seed_reading = seed_reading, rmse_cost = "from stage 1, not computed in stage F", stringsAsFactors = FALSE)
  for (p in KL1F$main_pairs) O[[paste0("label_", p)]] <- if (oc$issued) unname(labels5[p]) else ""
  for (p in KL1F$noise_pairs) {
    O[[paste0("floor_", p)]] <- unname(floors[p]); r <- main_rows[main_rows$pair == p, , drop = FALSE]
    O[[paste0("n_ds_acted_", p)]] <- r$n_ds_acted; O[[paste0("n_base_acted_", p)]] <- r$n_base_acted
    O[[paste0("label_acted_", p)]] <- r$label_acted; O[[paste0("D_interval_degenerate_", p)]] <- r$D_interval_degenerate
    O[[paste0("D0_inside_0p01_", p)]] <- if (identical(unname(floors[p]), "not judged")) isTRUE(r$D0_low >= -0.01 && r$D0_high <= 0.01) else NA
  }
  # ---- the floor table ----
  Fl <- .kl1f_bind(lapply(KL1F$noise_pairs, function(p) {
    r <- main_rows[main_rows$pair == p, , drop = FALSE]; u0 <- UFl[[p]]; pool <- D0pool[[p]]
    c0 <- C[C$pair == p & C$group == mc$group & C$arm == mc$arm & C$rate_set == mc$rate_set & C$stratum == "acted" & C$level == "no" & C$measure == "log_score", , drop = FALSE]
    one <- function(scope, st, n_base0) data.frame(pair = p, scope = scope, n_ds0 = u0$n_ds0, n_units0 = u0$n_units0, n_base0 = n_base0,
      D0 = if (identical(st$status, "ok")) st$D else NA_real_, D0_low = if (identical(st$status, "ok")) st$D_low else NA_real_, D0_high = if (identical(st$status, "ok")) st$D_high else NA_real_,
      share_q_identical = u0$share_q_identical, share_within_1e9 = u0$share_within_1e9, A0 = u0$A0, margin = KL1F$margin * r$gamma,
      floor = if (scope == "cell") unname(floors[p]) else kl1f_floor_verdict(r$gamma, r$gamma_low, if (identical(st$status, "ok")) st$D_low else NA_real_, if (identical(st$status, "ok")) st$D_high else NA_real_, if (identical(st$status, "ok")) "pooled" else "not measured", u0$n_units0, u0$A0),
      D0_inside_0p01 = if (identical(st$status, "ok")) isTRUE(st$D_low >= -0.01 && st$D_high <= 0.01) else NA, stringsAsFactors = FALSE)
    rbind(one("cell", if (nrow(c0)) c0 else data.frame(status = "not evaluable"), if (nrow(c0)) c0$n_base else 0L), one("pooled", pool, pool$n_base))
  }))
  # ---- position, Fig. 2d ----
  Ps <- list(); Fg <- list()
  for (g in KL1F$groups) for (rs in names(KL1F$rate_sets)) {
    view <- unname(KL1F$view_of_rate[KL1F$rate_sets[[rs]][1L]]); sel <- .kl1f_sel(UF, g, rs)
    for (sv in list(list("all", "all"), list("horizon", "11"), list("horizon", "26"), list("horizon", "70"), list("generator", "abm_alfak"), list("generator", "abm_karst"))) {
      keep <- sel & .kl1f_strat_sel(UF, NULL, sv[[1L]], sv[[2L]])
      key <- kl1f_boot_key("position", g, view, rs, sv[[1L]], sv[[2L]], "log_score")
      p <- kl1f_position_cell(UF, M, keep, key)
      p <- cbind(data.frame(group = g, arm = view, rate_set = rs, stratum = sv[[1L]], level = sv[[2L]], stringsAsFactors = FALSE), p[, "member", drop = FALSE], measure = "log_score", p[, setdiff(names(p), "member")], key = key, seed = km_seed(key))
      Ps[[length(Ps) + 1L]] <- p
    }
    for (m in setdiff(KL1F$members, "NC")) for (h in KL1F$horizons) {
      r <- kl1f_rho_member(UF, M, m, sel, h)
      Fg[[length(Fg) + 1L]] <- data.frame(pair = NA_character_, member = m, group = g, arm = view, rate_set = rs, horizon = as.character(h), n_units = r$n, rho = r$rho,
                                          rho_a = NA_real_, rho_b = NA_real_, diff = NA_real_, ci_low = NA_real_, ci_high = NA_real_, status = if (is.finite(r$rho)) "ok" else "not evaluable", stringsAsFactors = FALSE)
    }
    for (i in seq_len(nrow(KL1F$pairs))) {
      pr <- KL1F$pairs[i, ]; if (isTRUE(pr$iso_only) && g != "iso") next
      keep <- sel & PA[[pr$pair]]$usable
      key <- kl1f_boot_key(pr$pair, g, view, rs, "all", "all", "fig2d")
      z <- kl1f_rho_pair(UF, M, pr$first, pr$baseline, keep, key)
      Fg[[length(Fg) + 1L]] <- data.frame(pair = pr$pair, member = NA_character_, group = g, arm = view, rate_set = rs, horizon = "all", n_units = z$stat$n_units, rho = NA_real_,
                                          rho_a = NA_real_, rho_b = NA_real_, diff = z$stat$estimate, ci_low = z$stat$ci_low, ci_high = z$stat$ci_high, status = z$stat$status, stringsAsFactors = FALSE)
      if (!is.null(z$by)) for (j in seq_len(nrow(z$by))) Fg[[length(Fg) + 1L]] <- data.frame(pair = pr$pair, member = NA_character_, group = g, arm = view, rate_set = rs, horizon = as.character(z$by$horizon[j]),
        n_units = z$by$n_units[j], rho = NA_real_, rho_a = z$by$rho_a[j], rho_b = z$by$rho_b[j], diff = z$by$diff[j], ci_low = NA_real_, ci_high = NA_real_,
        status = if (z$by$n_units[j] >= KL1F$min_units_rho) "ok" else "below 20 units", stringsAsFactors = FALSE)
    }
  }
  Pos <- .kl1f_bind(Ps); Fig <- .kl1f_bind(Fg)
  # ---- counts ----
  cnt <- list()
  add <- function(g, arm, r, member, h, cls, n) cnt[[length(cnt) + 1L]] <<- data.frame(group = g, arm = arm, rate_id = r, member = member, horizon = as.character(h), status_class = cls, n = n, stringsAsFactors = FALSE)
  for (g in KL1F$groups) for (r in KL1F$rate_ids) {
    pl <- planned[planned$group == g & planned$rate_id == r, , drop = FALSE]; if (!nrow(pl)) next
    view <- unname(KL1F$view_of_rate[r])
    add(g, view, r, "(data sets)", "all", "planned", nrow(pl)); add(g, view, r, "(data sets)", "all", "kept", sum(vapply(K, function(z) z$id$group == g && z$id$rate_id == r, NA)))
    ufr <- U[U$group == g & U$rate_id == r, , drop = FALSE]
    for (m in KL1F$members) for (h in KL1F$horizons) {
      x <- ufr[ufr$member == m & ufr$horizon == h, , drop = FALSE]; if (!nrow(x)) next
      cls <- ifelse(x$status == "ok", ifelse(x$truth_valid, "ok", "truth invalid"), ifelse(x$status == "missing", "missing", ifelse(grepl("^not scored", x$status), "not scored", kl1f_status_class(x$status))))
      for (cl in unique(cls)) add(g, view, r, m, h, cl, sum(cls == cl))
    }
  }
  for (p in KL1F$pairs$pair) {
    x <- PT[PT$pair == p, , drop = FALSE]
    for (g in KL1F$groups) for (r in KL1F$rate_ids) {
      y <- x[x$group == g & x$rate_id == r, , drop = FALSE]; if (!nrow(y)) next
      view <- unname(KL1F$view_of_rate[r])
      vals <- c(n_pair = nrow(y), n_fail_a = sum(y$id_a %in% FALSE), n_fail_b = sum(y$id_b %in% FALSE), n_fail_c = sum(y$id_c %in% FALSE), n_default_F = sum(y$default_source %in% "F"),
                n_acted = sum(y$acted %in% TRUE), n_not_acted = sum(y$acted %in% FALSE), ol1c_A = sum(y$ol1c_group %in% "A"), ol1c_B = sum(y$ol1c_group %in% "B"), ol1c_C = sum(y$ol1c_group %in% "C"))
      for (nm in names(vals)) add(g, view, r, p, "all", nm, vals[[nm]])
    }
  }
  Cn <- .kl1f_bind(cnt)
  # ---- the identity table ----
  idr <- list()
  if (!is.null(repro)) for (j in seq_len(nrow(repro))) idr[[length(idr) + 1L]] <- data.frame(item = "R", group = repro$group[j], rate_id = repro$rate_id[j], key = as.character(repro$rank[j]), compared = 1L,
                                                                                       equal = as.integer(repro$ok[j]), largest = NA_real_, node_first = repro$node_K0[j], node_second = repro$node_F[j], pass = repro$ok[j], stringsAsFactors = FALSE)
  idr[[length(idr) + 1L]] <- data.frame(item = "D", group = "all", rate_id = "all", key = "all", compared = sum(idD$n_compared), equal = sum(idD$n_equal), largest = NA_real_, node_first = NA_character_, node_second = NA_character_, pass = sum(idD$n_compared) == sum(idD$n_equal), stringsAsFactors = FALSE)
  for (j in seq_len(nrow(itemN))) idr[[length(idr) + 1L]] <- data.frame(item = "N", group = "all", rate_id = "all", key = itemN$pair[j], compared = itemN$n_pairs[j], equal = itemN$n_bit_identical[j], largest = itemN$largest[j],
                                                                          node_first = NA_character_, node_second = NA_character_, pass = itemN$n_above[j] == 0L, stringsAsFactors = FALSE)
  for (i in seq_along(s_members)) { z <- Sx[Sx$member == s_members[i] & Sx$column %in% names(item_s_params$tol) & !Sx$exempt, , drop = FALSE]
    idr[[length(idr) + 1L]] <- data.frame(item = "S", group = "all", rate_id = "all", key = s_members[i], compared = s_comp[i], equal = s_eq[i], largest = if (nrow(z)) max(z$abs_diff, na.rm = TRUE) else NA_real_,
                                          node_first = NA_character_, node_second = NA_character_, pass = s_comp[i] > 0L && s_eq[i] == s_comp[i], not_compared = s_nc[i], stringsAsFactors = FALSE) }
  idr <- lapply(idr, function(z) { if (!"not_compared" %in% names(z)) z$not_compared <- NA_integer_; z[, c("item", "group", "rate_id", "key", "compared", "equal", "not_compared", "largest", "node_first", "node_second", "pass")] })
  Id <- .kl1f_bind(idr)
  list(units = U[, c("split", "base_id", "dataset_id", "horizon", "member", "group", "condition_id", "rate_id", "generator", "design_id", "arm", "forecast_id", "source_member", "status", "scored",
                    "cell_invalid", "truth_valid", KE4$unit_values, "w1_failed", "truth_out_share", "start_share")],
       pairs = PT[, setdiff(names(PT), "q_any")], cells = C, labels = Lb, outcome = O, floor = Fl, position = Pos, fig2d = Fig, counts = Cn, identity = Id,
       checks = checks, issued = oc$issued, seed_reading = seed_reading)
}

# ---- 8. Writers and recomputation (N 10) -------------------------------------------------------------------------------------

# Numbers are written with 12 significant digits (N 10); NA as "NA"; logicals as TRUE/FALSE.
kl1f_fmt <- function(x, digits = KL1F$numeric_digits) {
  for (cn in names(x)) {
    v <- x[[cn]]
    if (is.double(v)) x[[cn]] <- ifelse(is.na(v), "NA", ifelse(is.finite(v), formatC(v, digits = digits, format = "g"), as.character(v)))
    else if (is.character(v)) { v[is.na(v)] <- "NA"; x[[cn]] <- gsub("[\t\r\n]+", " ", v) }
  }
  x
}
kl1f_write_tsv <- function(x, file, gz = FALSE) {
  dir.create(dirname(file), recursive = TRUE, showWarnings = FALSE)
  tmp <- paste0(file, ".tmp", Sys.getpid())
  con <- if (gz) gzfile(tmp, "w") else file(tmp, "w")
  utils::write.table(kl1f_fmt(x), con, sep = "\t", quote = FALSE, row.names = FALSE, na = "NA")
  close(con)
  if (!file.rename(tmp, file)) stop("could not write ", file, call. = FALSE)
  invisible(file)
}

# The mirrored summaries hold no data set id, no split and no forecast id (N 10): by column name, and by value against the ids given.
kl1f_check_mirror <- function(tables, ids = character(0)) {
  bad <- character(0)
  for (nm in names(tables)) {
    x <- tables[[nm]]
    if (any(c("dataset_id", "split", "forecast_id", "population_id") %in% names(x))) bad <- c(bad, paste0(nm, ": a column that must not be mirrored"))
    if (length(ids)) for (cn in names(x)) if (is.character(x[[cn]]) && any(x[[cn]] %in% ids)) bad <- c(bad, paste0(nm, ": column ", cn, " holds a data set id"))
  }
  if (length(bad)) kl1f_defect(paste(bad, collapse = "; "))
  invisible(TRUE)
}

# The files of a score label (N 10): unit and pair tables (gz, stay on RED), the mirrored summaries, checks.txt. Returns the file names.
kl1f_write_outputs <- function(res, dir, ids = character(0)) {
  names(res$floor)[names(res$floor) == "share_within_1e9"] <- "share_within_1e-9"           # the column name of N 10
  mirror <- res[c("cells", "labels", "outcome", "floor", "position", "fig2d", "counts", "identity")]
  names(mirror) <- KL1F$mirror_names
  kl1f_check_mirror(mirror, ids)
  f <- character(0)
  f <- c(f, kl1f_write_tsv(res$units, file.path(dir, "l1e_fc_units.tsv.gz"), gz = TRUE), kl1f_write_tsv(res$pairs, file.path(dir, "l1e_fc_pairs.tsv.gz"), gz = TRUE))
  for (nm in names(mirror)) f <- c(f, kl1f_write_tsv(mirror[[nm]], file.path(dir, paste0(nm, ".tsv"))))
  cf <- file.path(dir, "checks.txt"); writeLines(res$checks, cf); f <- c(f, cf)
  size <- sum(file.info(f[!grepl("\\.gz$", f)])$size)
  if (size > KL1F$mirror_max_bytes) kl1f_defect(sprintf("the mirrored summaries are %g bytes, above the 20 MB limit", size))
  f
}

# F.7 recomputation: two directories of mirrored summaries are equal when every number agrees within 1e-9 * max(1, |value|) and every
# label, flag and count is identical. `a`, `b`: named lists of data frames read back from the TSVs (as character).
kl1f_compare_tables <- function(a, b, tol = KL1F$tol_recompute) {
  out <- list(); same <- TRUE
  for (nm in union(names(a), names(b))) {
    x <- a[[nm]]; y <- b[[nm]]
    if (is.null(x) || is.null(y)) { out[[nm]] <- "present in one folder only"; same <- FALSE; next }
    if (!identical(names(x), names(y)) || nrow(x) != nrow(y)) { out[[nm]] <- "columns or row count differ"; same <- FALSE; next }
    nbad <- 0L
    for (cn in names(x)) {
      u <- as.character(x[[cn]]); v <- as.character(y[[cn]])
      nu <- suppressWarnings(as.numeric(u)); nv <- suppressWarnings(as.numeric(v))
      isn <- !is.na(nu) & !is.na(nv)
      diff_num <- isn & abs(nu - nv) > tol * pmax(1, abs(nu))
      diff_txt <- !isn & !((is.na(u) & is.na(v)) | (!is.na(u) & !is.na(v) & u == v))
      lab_cols <- !isn & FALSE
      nbad <- nbad + sum(diff_num | diff_txt)
    }
    out[[nm]] <- if (nbad) sprintf("%d value(s) differ", nbad) else "equal"
    if (nbad) same <- FALSE
  }
  list(equal = same, detail = out)
}
