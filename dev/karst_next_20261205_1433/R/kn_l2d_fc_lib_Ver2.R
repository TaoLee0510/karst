# kn_l2d_fc_lib_Ver2.R -- Ver2 of R/kn_l2d_fc_lib.R after the audit log/L2D_4.5.md (fixes marked `L2D-FC fix1`, with the finding number). Pure functions of the forecast side of stage 4 of line L2d (step 4.4, code B).
# Specification: design/D2d_STAGE4_r2.md (sha256 9e2ca13a095b4e0ed446c351e2ed376cd534288fb700350028f664933cda8ab8), sections 8.2, 8.3, 9 and 10;
# PLAN_L2d_AMENDMENT_2_r2.md section 5 (approved by Tao on 2026-12-18 with every default: U2 only; row L not in force).
#
# This file reads no file and runs no engine. It sources ONE file of O-L1e, R/kn_l1e_fc_lib.R (design note 8.1: R/kn_l1e_lib.R is not sourced), and uses from it, as they are, the functions
# of note 8.3 (kl1f_norm, kl1f_label_ok, kl1f_defect, kl1f_done, kl1f_id_a, kl1f_id_c, kl1f_item_r, kl1f_item_d, kl1f_item_s_rows/judge/item_s, kl1f_w1, kl1f_dg, kl1f_cell_stat,
# kl1f_margin_holds, kl1f_label, kl1f_label_wide, kl1f_rho_member, kl1f_rho_pair, kl1f_status_class, kl1f_fmt, kl1f_write_tsv, kl1f_compare_tables) and the constants of KL1F named there.
# What the note lists as "not used at all" is never called here (the noise floor, kl1f_outcome, kl1f_ol1c_group_of, stage F's task-table functions, kl1f_unit_record, kl1f_pair_row, kl1f_assemble).
# Needs, sourced by the caller before the functions are CALLED: R/kn_run2_lib.R (KR2, ids), R/kn_measures.R (km_*), R/kn_forecast_measures.R (fm_*), R/kn_e4_lib.R (KE4, ke4_*), R/kn_e2_lib.R (KE2).
# Sections:  1 constants   2 names, ids, planned rows   3 task tables   4 identity (b), unit measures, map facts   5 the record of one data set and arm   6 row F (words, rows, sentences)
#            7 assembly of the tables   8 writers, the cells file, the protocol check
# Numbers of the note are cited as "N 9.3" (section 9.3 of design/D2d_STAGE4_r2.md).

if (!exists("KL1F", inherits = FALSE)) source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_l1e_fc_lib.R"))

# ---- 1. Constants ----------------------------------------------------------------------------------------------------------

KL2F <- list(
  version = "L2d stage 4 forecast Ver1 (design/D2d_STAGE4_r2.md 9e2ca13a)",
  note_sha256 = "9e2ca13a095b4e0ed446c351e2ed376cd534288fb700350028f664933cda8ab8",
  rule_version = "D2d_STAGE4_r2 10",
  label_re = "^l2d_s4_[A-Za-z0-9_.-]+$",
  purpose = "L2d-s4-fc", purpose_units = "L2d-s4-fc-units",
  groups = c("iso", "chr", "ctx", "bg-G", "bg-MG"), driver_groups = c("iso", "chr", "ctx"), bg_groups = c("bg-G", "bg-MG"),
  group_sets = list(pool3 = c("iso", "chr", "ctx"), iso = "iso", chr = "chr", ctx = "ctx", `bg-G` = "bg-G", `bg-MG` = "bg-MG"),
  rates_main = c("lit1", "lit2", "lit3"), rate_r1 = "r1",
  beta_default = 5e-5,
  # the arm and the rate set of a cell (5.2): oracle and default with lit1-3, lit1, lit2, lit3; both with r1
  arm_rates = list(list(arm = "oracle", rate_set = "lit1-3", rates = c("lit1", "lit2", "lit3")), list(arm = "oracle", rate_set = "lit1", rates = "lit1"),
                   list(arm = "oracle", rate_set = "lit2", rates = "lit2"), list(arm = "oracle", rate_set = "lit3", rates = "lit3"),
                   list(arm = "default", rate_set = "lit1-3", rates = c("lit1", "lit2", "lit3")), list(arm = "default", rate_set = "lit1", rates = "lit1"),
                   list(arm = "default", rate_set = "lit2", rates = "lit2"), list(arm = "default", rate_set = "lit3", rates = "lit3"),
                   list(arm = "both", rate_set = "r1", rates = "r1")),
  # the forecast variants of stage 4 (N 8.2): "F-" + the fit variant; neither is a name of RECORD_SPEC 1
  fc_variants = c("F-L2d-U2", "F-L2d-U0"),
  default_members = c("K0", "F-L2d-U0"),                                                   # L2D-FC fix1 (finding 1): the default member fixed at step 4.10, by (data set, arm)
  fit_variant_of = c(`F-L2d-U2` = "L2d-U2", `F-L2d-U0` = "default"),
  fit_id_end = c(`F-L2d-U2` = "__L2d-U2", `F-L2d-U0` = "__default"),
  members = c("default", "F-L2d-U2", "N", "T", "NC"),
  first = "F-L2d-U2", baseline = "default",
  generators = c("abm_alfak", "abm_karst"), horizons = c(11, 26, 70),
  tables = c(repro = "tasks_l2d_s4_fc_repro.tsv", u2 = "tasks_l2d_s4_fc_u2.tsv", probe = "tasks_l2d_s4_fc_probe.tsv", u0 = "tasks_l2d_s4_fc_u0.tsv", units = "tasks_l2d_s4_fc_units.tsv"),
  manifest = "tasks_l2d_s4_fc_manifest.tsv",
  gate_fc = "log/gate_l2d_s4_fc.txt", gated = c("u2", "u0"),
  repro_prefix = "karst_next|l2d|s4|repro|", probe_prefix = "karst_next|l2d|s4|probe|",
  n_repro = 2L, n_probe = 1L,
  expected = c(planned = 4576L, repro = 70L, probe_max = 35L, units = 2828L, main_datasets = 1502L, main_units = 4506L),
  fail_share = 0.05, s4d_share = 0.05,
  strata = list(all = "all", horizon = c("11", "26", "70"), generator = c("abm_alfak", "abm_karst"), pilot = c("in", "out"), support = "differs"),
  mirror_names = c("l2d_s4_fc_cells", "l2d_s4_fc_rowF", "l2d_s4_fc_position", "l2d_s4_fc_fig2d", "l2d_s4_fc_mapfacts", "l2d_s4_fc_counts", "l2d_s4_fc_identity"),
  main_reading = "main",
  status_pending = c("oom", "cancelled", "active", "not_submitted"),
  status_final = c("failed_crash", "failed_missing_file", "failed_timeout", "failed_oom_top", "guard_refusal"),
  default_arm_caveat = paste("In the default arm the true-landscape forecast runs at the population's own rate and the two members at 5e-5.",
                             "The headroom here therefore holds the gap of the rate as well as of the landscape, the margin is wider than in the main cell, and `none` is easier to reach.")
)
# The readings of row F (N 10.3): reading, group set, arm, rate set, stratum, level
KL2F$readings <- data.frame(
  reading = c("main", "default_arm", "r1", "iso", "chr", "ctx", "bg-G", "bg-MG", "h11", "h26", "h70", "abm_alfak", "abm_karst", "lit1", "lit2", "lit3", "pilot_out"),
  group_set = c("pool3", "pool3", "pool3", "iso", "chr", "ctx", "bg-G", "bg-MG", rep("pool3", 9)),
  arm = c("oracle", "default", "both", rep("oracle", 14)),
  rate_set = c("lit1-3", "lit1-3", "r1", rep("lit1-3", 10), "lit1", "lit2", "lit3", "lit1-3"),
  stratum = c(rep("all", 8), rep("horizon", 3), rep("generator", 2), rep("all", 3), "pilot"),
  level = c(rep("all", 8), "11", "26", "70", "abm_alfak", "abm_karst", "all", "all", "all", "out"), stringsAsFactors = FALSE)
KL2F$readings$main <- KL2F$readings$reading == "main"
KL2F$main_cell <- list(group_set = "pool3", arm = "oracle", rate_set = "lit1-3", stratum = "all", level = "all", measure = "log_score")

`%||%` <- function(a, b) if (is.null(a)) b else a

# A defect of stage 4's forecast code or inputs; `stop` names the stop of the note that it is ("S-4a" .. "S-4d"), or NULL.
kl2f_defect <- function(msg, stop = NULL)
  base::stop(structure(class = c("kl2f_defect", "kl1f_defect", "error", "condition"), list(message = if (is.null(stop)) msg else sprintf("stop %s: %s", stop, msg), call = NULL, stop = stop)))
kl2f_label_ok <- function(x) is.character(x) && length(x) == 1L && !is.na(x) && grepl(KL2F$label_re, x)

# ---- 2. Names, ids, planned rows -------------------------------------------------------------------------------------------

# The arm key of a record (RECORD_SPEC 1): both at r1 (and always for the true-landscape reference), else the arm. `arm` may already be "both".
kl2f_arm_key <- function(arm, rate_id, method = "karst") ifelse(arm == "both", "both", kn_run2_arm_key(ifelse(arm == "both", "default", arm), rate_id, method))
kl2f_fit_id <- function(dataset_id, arm, rate_id, variant) kn_run2_fit_id(dataset_id, "karst", kl2f_arm_key(arm, rate_id), variant)
kl2f_fc_id <- function(dataset_id, arm, rate_id, fc_variant) kn_run2_fc_id(dataset_id, "karst", kl2f_arm_key(arm, rate_id), fc_variant)
# package E's records (N 9.1): K0 = the forecast of the stored default fit (variant none); N the neutral forecast; T the true-landscape forecast (the same record for every arm)
kl2f_e_fc_id <- function(dataset_id, arm, rate_id, member) {
  switch(member,
         K0 = kn_run2_fc_id(dataset_id, "karst", kl2f_arm_key(arm, rate_id), "none"),
         N = kn_run2_fc_id(dataset_id, "ref_neutral", kl2f_arm_key(arm, rate_id, "ref_neutral"), "none"),
         T = kn_run2_fc_id(dataset_id, "ref_true_landscape", "both", "none"),
         stop("not a package E member: ", member, call. = FALSE))
}
kl2f_e_method <- function(member) c(K0 = "karst", N = "ref_neutral", T = "ref_true_landscape")[[member]]
kl2f_units_id <- function(dataset_id) paste0(dataset_id, "__l2d_s4_fc_units")
kl2f_units_file <- function(root, rate_id, dataset_id) file.path(root, "fc_units", rate_id, paste0(kl2f_units_id(dataset_id), ".rds"))
kl2f_score_file <- function(run2_root, member, rate_id, forecast_id) file.path(run2_root, "scores", kl2f_e_method(member), rate_id, paste0(forecast_id, "__score.rds"))
kl2f_target_file <- function(run2_root, rate_id, dataset_id) file.path(run2_root, "forecasts", "ref_true_landscape", rate_id, paste0(dataset_id, "__fc_targets.rds"))
# the forecast rate of a row (N 9.1): oracle the population's own rate; default and both 5e-5
kl2f_beta_row <- function(arm, beta_own) ifelse(arm == "oracle", beta_own, KL2F$beta_default)
# The arms of a data set: oracle and default at lit1 to lit3, both at r1
kl2f_arms_of <- function(rate_id) if (identical(rate_id, "r1")) "both" else c("oracle", "default")

# The planned (data set, arm) rows, from the two fit task tables of section 2 (the first table and the fit table: the 4,576 `U2` rows) and the frame.
# `first`, `fit`: development rows of the two tables (through the guard). `frame`: data frame dataset_id, base_id, group, rate_id (the kept data sets of stage 1).
# One row per fit: the id fields, n_tp, beta_own, arm (the arm key of the fit), group, fit_id, fit_table.
kl2f_planned <- function(first, fit, frame) {
  need <- c(KR2$id_fields, "kind", "method", "variant", "arm", "n_tp", "beta_own", "beta_fit", "row_id")
  for (nm in c("first", "fit")) { t <- get(nm); miss <- setdiff(need, names(t)); if (length(miss)) kl2f_defect(sprintf("the %s table lacks: %s", nm, paste(miss, collapse = ", ")), "S-4a") }
  x <- rbind(cbind(first[, need], fit_table = rep("first", nrow(first)), stringsAsFactors = FALSE), cbind(fit[, need], fit_table = rep("fit", nrow(fit)), stringsAsFactors = FALSE))
  if (!nrow(x)) kl2f_defect("no planned U2 fit rows", "S-4a")
  if (!all(x$kind == "fit" & x$method == "karst" & x$variant == "L2d-U2")) kl2f_defect("a row of the fit tables is not a karst L2d-U2 fit row", "S-4a")
  if (anyDuplicated(x$row_id)) kl2f_defect(sprintf("a fit id is in two fit tables: %s", x$row_id[duplicated(x$row_id)][1L]), "S-4a")
  if (!all(x$split == "development")) kl2f_defect("a planned row is not a development row")
  m <- match(x$dataset_id, frame$dataset_id)
  if (anyNA(m)) kl2f_defect(sprintf("%d planned data set(s) are not in the frame (first: %s)", sum(is.na(m)), x$dataset_id[is.na(m)][1L]), "S-4a")
  if (!all(as.character(frame$rate_id[m]) == x$rate_id) || !all(as.character(frame$base_id[m]) == as.character(x$base_seed))) kl2f_defect("the frame's rate or base of a planned data set differs from its fit row's", "S-4a")
  x$group <- as.character(frame$group[m]); x$fit_id <- x$row_id
  if (!all(x$group %in% KL2F$groups)) kl2f_defect("a planned data set has a group outside the five", "S-4a")
  ok_arm <- ifelse(x$rate_id == "r1", x$arm == "both", x$arm %in% c("oracle", "default"))
  if (!all(ok_arm)) kl2f_defect("an arm is not (oracle or default at lit1 to lit3, both at r1)", "S-4a")
  if (!all(x$fit_id == kl2f_fit_id(x$dataset_id, x$arm, x$rate_id, "L2d-U2"))) kl2f_defect("a fit id is not the U2 fit id of its data set and arm", "S-4a")
  x <- x[order(x$dataset_id, x$arm, method = "radix"), c(KR2$id_fields, "n_tp", "beta_own", "arm", "group", "fit_id", "fit_table"), drop = FALSE]; rownames(x) <- NULL
  x
}

# N 9.3: the draw. `elig`: data frame dataset_id, group, rate_id, arm. Per cell (group, rate_id, arm) the first `n` in radix order of the hex digits of sha256(prefix + group|rate_id|arm|dataset_id).
# Returns list(sample = rows with rank and hash, cells = every cell with the count of eligible rows and of rows taken). The 35 cells are the five groups x (lit1..lit3 in oracle and default, r1 in both).
kl2f_cells_of_draw <- function() {
  g <- KL2F$groups
  x <- rbind(expand.grid(group = g, rate_id = KL2F$rates_main, arm = c("oracle", "default"), stringsAsFactors = FALSE),
             data.frame(group = g, rate_id = "r1", arm = "both", stringsAsFactors = FALSE))
  x <- x[order(match(x$group, g), match(x$rate_id, c(KL2F$rates_main, "r1")), match(x$arm, c("oracle", "default", "both")), method = "radix"), , drop = FALSE]; rownames(x) <- NULL
  x
}
kl2f_draw <- function(elig, prefix, n) {
  cells <- kl2f_cells_of_draw()
  elig$hash <- if (nrow(elig)) vapply(seq_len(nrow(elig)), function(i)
    digest::digest(enc2utf8(paste0(prefix, elig$group[i], "|", elig$rate_id[i], "|", elig$arm[i], "|", elig$dataset_id[i])), algo = "sha256", serialize = FALSE), "") else character(0)
  out <- list(); cells$n_eligible <- 0L; cells$n_taken <- 0L
  for (i in seq_len(nrow(cells))) {
    e <- elig[elig$group == cells$group[i] & elig$rate_id == cells$rate_id[i] & elig$arm == cells$arm[i], , drop = FALSE]
    e <- e[order(e$hash, method = "radix"), , drop = FALSE]
    k <- e[seq_len(min(n, nrow(e))), , drop = FALSE]
    cells$n_eligible[i] <- nrow(e); cells$n_taken[i] <- nrow(k)
    if (nrow(k)) { k$rank <- seq_len(nrow(k)); out[[length(out) + 1L]] <- k }
  }
  list(sample = if (length(out)) do.call(rbind, out) else elig[0, , drop = FALSE], cells = cells)
}
kl2f_repro_set <- function(elig, n = KL2F$n_repro) kl2f_draw(elig, KL2F$repro_prefix, n)
kl2f_probe_set <- function(elig, n = KL2F$n_probe) kl2f_draw(elig, KL2F$probe_prefix, n)

# ---- 3. Task tables ---------------------------------------------------------------------------------------------------------

.kl2f_task_cols <- c(.kn_run2_cols, "fit_variant", "group")

# Forecast rows of one stage-4 variant on the planned (data set, arm) rows `ds` (kl2f_planned form). Oracle rows: oracle arm (beta_own); default and r1 rows: default arm (5e-5).
kl2f_rows <- function(ds, variant, purpose = KL2F$purpose) {
  if (!nrow(ds)) return(NULL)
  if (!(variant %in% KL2F$fc_variants)) kl2f_defect(sprintf("not a stage-4 forecast variant: %s", variant))
  fv <- KL2F$fit_variant_of[[variant]]
  one <- function(d, arm) if (nrow(d)) kn_run2_rows(d, "forecast", purpose, "karst", arm, variant, fit_variant = fv) else NULL
  x <- do.call(rbind, list(one(ds[ds$arm %in% c("default", "both"), , drop = FALSE], "default"), one(ds[ds$arm == "oracle", , drop = FALSE], "oracle")))
  x$fit_variant <- fv; x$group <- ds$group[match(x$dataset_id, ds$dataset_id)]
  x[, .kl2f_task_cols]
}
# The finished table (task numbers 1..n, ids checked by the runner's own kn_run2_finish) and its checks.
kl2f_finish <- function(rows, kind) {
  x <- kn_run2_finish(Filter(Negate(is.null), rows))
  x <- x[, .kl2f_task_cols]
  kl2f_check_task_table(x, kind)
  x
}
# The checks of a stage-4 forecast task table (N 9.2); `kind` is the table's kind (repro, u2, probe, u0).
kl2f_check_task_table <- function(x, kind) {
  want_v <- if (kind %in% c("u2", "probe")) "F-L2d-U2" else "F-L2d-U0"
  if (anyDuplicated(x$row_id)) kl2f_defect(paste("duplicate forecast id", x$row_id[duplicated(x$row_id)][1L]))
  if (!all(x$kind == "forecast" & x$method == "karst" & x$purpose == KL2F$purpose)) kl2f_defect("a row is not a stage-4 forecast row (kind forecast, method karst, purpose L2d-s4-fc)")
  if (!all(x$variant == want_v)) kl2f_defect(sprintf("a row of the %s table has a variant other than %s", kind, want_v))
  if (!all(x$fit_variant == KL2F$fit_variant_of[[want_v]]) || !all(endsWith(x$fit_ids, KL2F$fit_id_end[[want_v]]))) kl2f_defect(sprintf("a fit id of the %s table does not end in %s", kind, KL2F$fit_id_end[[want_v]]))
  if (!all(kn_run2_id_ok(x$row_id)) || !all(startsWith(x$row_id, paste0(x$dataset_id, "__")))) kl2f_defect("a forecast id breaks the id rules")
  if (!all(x$split == "development")) kl2f_defect("a row of the task table is not development")
  if (!all(ifelse(x$rate_id == "r1", x$arm == "both", x$arm %in% c("oracle", "default")))) kl2f_defect("an arm is not (oracle or default at lit1 to lit3, both at r1)")
  if (!all(x$row_id == kn_run2_fc_id(x$dataset_id, "karst", x$arm, x$variant))) kl2f_defect("a row id is not the forecast id of its variant")
  if (!all(x$fit_ids == kn_run2_fit_id(x$dataset_id, "karst", x$arm, x$fit_variant))) kl2f_defect("a row's fit id is not the fit of its variant")
  if (!all(x$seed_key == paste0("E1|forecast_abm|", x$dataset_id))) kl2f_defect("a seed key is not E1|forecast_abm|<data set id>")
  br <- kl2f_beta_row(x$arm, x$beta_own)
  if (!all(abs(x$beta_fit - br) <= 1e-12 * br) || !all(abs(x$beta_forecast - br) <= 1e-12 * br)) kl2f_defect("a beta is not the row's forecast rate (oracle: the own rate; default and both: 5e-5)")
  if (!all(x$task == seq_len(nrow(x)))) kl2f_defect("the task numbers are not 1..n")
  invisible(TRUE)
}
# The probe table (N 9.2): at most 35 rows taken from the u2 table, equal to its rows in every column but `task` (asserted); `task` runs 1..n.
kl2f_probe_table <- function(u2, ids) {
  p <- u2[u2$row_id %in% ids, , drop = FALSE]
  if (length(ids) != nrow(p)) kl2f_defect("a probe row is not a row of the u2 table")
  p <- p[match(ids, p$row_id), , drop = FALSE]; p$task <- seq_len(nrow(p)); rownames(p) <- NULL
  m <- u2[match(p$row_id, u2$row_id), setdiff(names(u2), "task"), drop = FALSE]; rownames(m) <- NULL
  if (!identical(m, p[, setdiff(names(p), "task"), drop = FALSE]) && !isTRUE(all.equal(m, p[, setdiff(names(p), "task"), drop = FALSE], check.attributes = FALSE)))
    kl2f_defect("a probe row differs from its u2 row in a column other than task")
  kl2f_check_task_table(p, "probe")
  p
}
# The units table: one row per kept data set (one unit task each; N 9.2). `ds`: the data sets (id fields, n_tp, beta_own, group, in_pilot, dm_oracle, dm_default, dm_both).
kl2f_units_table <- function(ds) {
  d <- ds[order(ds$dataset_id, method = "radix"), , drop = FALSE]
  d <- d[!duplicated(d$dataset_id), , drop = FALSE]
  # L2D-FC fix1 (finding 1): the columns dm_oracle, dm_default, dm_both hold the default member fixed at step 4.10 for each arm of the data set (K0 or F-L2d-U0; empty where the data set has no such arm)
  out <- data.frame(task = seq_len(nrow(d)), chunk = seq_len(nrow(d)), row_id = kl2f_units_id(d$dataset_id), kind = "units", purpose = KL2F$purpose_units,
                    d[, c(KR2$id_fields, "n_tp", "beta_own", "group", "in_pilot", "dm_oracle", "dm_default", "dm_both")], stringsAsFactors = FALSE)
  if (anyDuplicated(out$row_id)) kl2f_defect("duplicate units row id")
  if (!all(out$split == "development")) kl2f_defect("a row of the units table is not development")
  rownames(out) <- NULL
  out
}
# The manifest of the five forecast tables (the form the submit script reads: role, file, sha256). `old`: the manifest so far or NULL; `new`: rows to add or replace (same form).
kl2f_manifest_update <- function(old, new) {
  cols <- c("role", "file", "sha256")
  if (!is.null(old) && nrow(old)) { old <- old[, cols]; keep <- !(paste(old$role, old$file) %in% paste(new$role, new$file)) & old$role != "provisional"; old <- old[keep, , drop = FALSE] } else old <- NULL
  x <- rbind(old, new[, cols], data.frame(role = "provisional", file = "no", sha256 = "NA", stringsAsFactors = FALSE))
  rownames(x) <- NULL
  x
}

# ---- 4. Identity (b), unit measures, map facts ------------------------------------------------------------------------------

# N 9.4 (b): the forecast rate equal in both members and equal to the row's (relative 1e-12); engine settings, 5 replicates, test_override FALSE, the abm seeds, the build, and the parent of both
# members and of T. NA when a member has no engine (a recorded outcome: the pair is not evaluable, not a difference). `beta_row`: the row's forecast rate.
kl2f_id_b <- function(x, y, d, beta_row, parent_x, parent_y, parent_T, T_done = TRUE) {   # L2D-FC fix1 (finding 2): T_done
  if (is.null(x$engine) || is.null(y$engine)) return(list(ok = NA, reason = ""))
  bad <- character(0)
  if (!identical(x$beta_forecast, y$beta_forecast) || !isTRUE(abs(x$beta_forecast - beta_row) <= 1e-12 * beta_row)) bad <- c(bad, "b1: beta_forecast")
  if (!identical(x$engine$settings, y$engine$settings) || !identical(x$engine$settings, KE2$abm) ||
      !identical(as.integer(x$engine$replicates), KL1F$engine_replicates) || !identical(as.integer(y$engine$replicates), KL1F$engine_replicates) ||
      !identical(x$engine$test_override, FALSE) || !identical(y$engine$test_override, FALSE)) bad <- c(bad, "b2: engine settings")
  want <- as.integer(kn_run2_seed(kn_run2_fc_seed_keys(d)) %% 2147483646L + 1L)
  if (!identical(x$engine$abm_seeds, y$engine$abm_seeds) || !identical(as.integer(x$engine$abm_seeds), want)) bad <- c(bad, "b3: abm_seeds")
  if (!identical(x$engine$build$build_id, y$engine$build$build_id)) bad <- c(bad, "b4: engine build")
  # L2D-FC fix1 (begin; finding 2): the parent of T is compared only when T is a completed record; without T the two members are compared with each other (T is then a lost unit of the cell, not a failure of the pair)
  if (!(identical(parent_x, parent_y) && !is.na(parent_x) && (!isTRUE(T_done) || identical(parent_x, parent_T)))) bad <- c(bad, "b5: parent")
  # L2D-FC fix1 (end)
  list(ok = !length(bad), reason = paste(bad, collapse = "; "))
}

# The unit rows of one record against the target (N 9.5; E1 6): the checks of the scorer, then package E's ke4_units_of_run. `run` NULL = no change. Returns a data frame by horizon.
# Written anew: kl1f_units_of stops on a variant outside stage F's and package E's lists, so on F-L2d-U2.
kl2f_units_of <- function(run, target, scored, no_target = NULL, w1 = kl1f_w1) {
  hz <- KE4$horizons
  blank <- function(status, scored_h) {
    u <- data.frame(horizon = hz, scored = scored_h, status = status, stringsAsFactors = FALSE)
    for (v in KE4$unit_values) u[[v]] <- NA_real_
    u$w1_failed <- NA; u$truth_out_share <- NA_real_
    u
  }
  if (!is.null(no_target)) return(blank(no_target, NA))
  if (!is.null(run)) {
    if (!(run$variant %in% KL2F$fc_variants || run$variant %in% fm_rules$variants)) kl2f_defect(paste("unknown variant in a record:", run$variant))
    r2 <- run; if (run$variant %in% KL2F$fc_variants) r2$variant <- "none"
    d <- ke4_run_defect(r2, target$U)
    if (nzchar(d)) kl2f_defect(paste0(run$dataset_id, ": ", d))
  }
  th <- ke4_target_horizons(target)
  ke4_units_of_run(run, th$target, th$scored, w1 = w1)
}
kl2f_units_of_missing <- function(scored, why = "missing") {
  u <- data.frame(horizon = KE4$horizons, scored = unname(scored), status = why, stringsAsFactors = FALSE)
  for (v in KE4$unit_values) u[[v]] <- NA_real_
  u$w1_failed <- NA; u$truth_out_share <- NA_real_
  u
}

# N 9.5: the facts of two maps of one pair (x: F-L2d-U2, y: the default member). Over the karyotypes both maps hold, inside the fit's domain (in_domain, asserted identical in both maps) and outside it:
# the share of values that differ, the largest absolute difference and the largest difference relative to the largest absolute default value. NA when a map is missing or the karyotypes differ.
kl2f_map_facts <- function(x, y) {
  na <- list(n_map = NA_integer_, same_keys = NA, in_domain_equal = NA, n_in = NA_integer_, n_out = NA_integer_, share_diff_in = NA_real_, share_diff_out = NA_real_,
             max_abs_in = NA_real_, max_abs_out = NA_real_, max_rel_in = NA_real_, max_rel_out = NA_real_, map_identical = NA)
  if (is.null(x$map) || is.null(y$map)) return(na)
  kx <- as.character(x$map$k); ky <- as.character(y$map$k)
  out <- na; out$n_map <- length(kx)
  out$same_keys <- identical(kx, ky)
  if (!out$same_keys) return(out)
  dx <- x$map$in_domain; dy <- y$map$in_domain
  out$in_domain_equal <- !is.null(dx) && !is.null(dy) && identical(as.logical(dx), as.logical(dy))
  mx <- as.numeric(x$map$mean); my <- as.numeric(y$map$mean)
  out$map_identical <- identical(mx, my)
  if (!isTRUE(out$in_domain_equal)) return(out)
  dif <- mx != my; ab <- abs(mx - my)
  one <- function(sel) {
    if (!any(sel)) return(c(NA_real_, NA_real_, NA_real_))
    sc <- max(abs(my[sel]))
    c(mean(dif[sel]), max(ab[sel]), if (isTRUE(sc > 0)) max(ab[sel]) / sc else NA_real_)
  }
  i <- one(as.logical(dx)); o <- one(!as.logical(dx))
  out$n_in <- sum(as.logical(dx)); out$n_out <- sum(!as.logical(dx))
  out$share_diff_in <- i[1L]; out$max_abs_in <- i[2L]; out$max_rel_in <- i[3L]
  out$share_diff_out <- o[1L]; out$max_abs_out <- o[2L]; out$max_rel_out <- o[3L]
  out
}

# ---- 5. The record of one data set and arm (the unit step's result) ------------------------------------------------------------

.kl2f_run_value <- function(info, item) if (is.null(info$run)) NA_character_ else kn_run2_record_value(info$run, item)

# The place a record must have (N 8.2: a record that claims another variant, method or arm is a defect). `arm`: the arm key of the pair (oracle, default or both).
kl2f_places <- function(arm, rate_id) {
  list(K0 = c(method = "karst", variant = "none", arm = kl2f_arm_key(arm, rate_id)),
       `F-L2d-U0` = c(method = "karst", variant = "F-L2d-U0", arm = kl2f_arm_key(arm, rate_id)),
       `F-L2d-U2` = c(method = "karst", variant = "F-L2d-U2", arm = kl2f_arm_key(arm, rate_id)),
       N = c(method = "ref_neutral", variant = "none", arm = kl2f_arm_key(arm, rate_id, "ref_neutral")),
       T = c(method = "ref_true_landscape", variant = "none", arm = "both"))
}

# One (data set, arm) of the unit step. Everything it needs is in memory; the script reads the files.
#   id      one-row data frame: dataset_id, base_id, group, condition_id, rate_id, generator, design_id, beta_own, in_pilot ("in" or "out")
#   arm     the arm key of this pair (oracle, default or both)
#   recs    named list of record infos (kl1f_done): K0, F-L2d-U0, F-L2d-U2, N, T (NULL where absent). An info is list(rec, status, result_sha, parent_sha, forecast_id, run)
#   fits    list(default = list(id, sha_now, result_sha), u2 = list(id, sha_now, result_sha)): the stored default fit and the U2 fit
#   target  the target record (NULL when none) and no_target its recorded reason; stored: package E's score units by member (K0, N, T)
kl2f_unit_record <- function(id, arm, recs, fits, target, no_target = NULL, stored = list(), planned_default) {   # L2D-FC fix1 (finding 1): planned_default
  d <- id$dataset_id; rate <- id$rate_id
  # L2D-FC fix1 (begin; finding 1): the default member is the one fixed at step 4.10 (K0 where it was completed and passed (a), else F-L2d-U0); the unit step does not choose it again
  if (missing(planned_default) || !(length(planned_default) == 1L && planned_default %in% KL2F$default_members)) kl2f_defect(sprintf("%s: the default member fixed at step 4.10 (K0 or F-L2d-U0) is not given", d))
  # L2D-FC fix1 (end)
  beta_row <- kl2f_beta_row(arm, id$beta_own)
  if (is.null(target) && is.null(no_target)) kl2f_defect(paste0(d, ": neither a target record nor its recorded reason"))
  th <- NULL
  if (is.null(no_target)) { th <- ke4_target_horizons(target); fm_check_target(th$target) }
  scored <- if (is.null(th)) stats::setNames(rep(NA, 3L), as.character(KE4$horizons)) else th$scored
  places <- kl2f_places(arm, rate)
  for (nm in names(recs)) {
    info <- recs[[nm]]; if (!kl1f_done(info)) next
    rc <- info$rec; w <- places[[nm]]
    if (!identical(as.character(rc$dataset_id), d) || !identical(as.character(rc$method), w[["method"]]) || !identical(as.character(rc$variant), w[["variant"]]) || !identical(as.character(rc$arm), w[["arm"]]))
      kl2f_defect(sprintf("%s: the record of %s is not the record of its place (data set %s, method %s, variant %s, arm %s; wanted %s, %s, %s)", d, nm, rc$dataset_id, rc$method, rc$variant, rc$arm, w[["method"]], w[["variant"]], w[["arm"]]))
  }
  ida_k0 <- kl1f_id_a(recs[["K0"]], fits$default)
  ida_u0 <- kl1f_id_a(recs[["F-L2d-U0"]], fits$default)
  ida_u2 <- kl1f_id_a(recs[["F-L2d-U2"]], fits$u2)
  # L2D-FC fix1 (begin; finding 1): (a) is evaluated again on the member fixed at 4.10 and a failure is a defect (S-4c, N 9.4). A K0 chosen at 4.10 that is absent or fails (a) now stops the task; a K0 that passes now but was
  # replaced at 4.10 is not used (the 4.10 member is). Only a planned F-L2d-U0 without a completed record leaves the default member missing (the class of N 9.7 says why; its units are `missing`).
  if (planned_default == "K0") {
    if (!kl1f_done(recs[["K0"]])) kl2f_defect(sprintf("%s: K0 was chosen as the default member at step 4.10 and has no completed record now", d), "S-4c")
    if (!isTRUE(ida_k0$ok)) kl2f_defect(sprintf("%s: K0 was chosen as the default member at step 4.10 and fails identity (a) now: %s", d, ida_k0$reason), "S-4c")
    default_src <- "E"; ida_default <- ida_k0
  } else if (kl1f_done(recs[["F-L2d-U0"]])) { default_src <- "L2d"; ida_default <- ida_u0
  } else { default_src <- NA_character_; ida_default <- list(ok = NA, reason = "a: the planned F-L2d-U0 has no completed record (its class, N 9.7)") }
  # L2D-FC fix1 (end)
  mem <- list(default = if (identical(default_src, "E")) list(info = recs[["K0"]], source = "K0") else if (identical(default_src, "L2d")) list(info = recs[["F-L2d-U0"]], source = "F-L2d-U0") else list(info = NULL, source = NA_character_),
              `F-L2d-U2` = list(info = recs[["F-L2d-U2"]], source = "F-L2d-U2"), N = list(info = recs[["N"]], source = "N"), T = list(info = recs[["T"]], source = "T"), NC = list(info = NULL, source = "NC"))
  cache <- list()
  units_of_info <- function(info) {
    key <- info$forecast_id %||% paste(info$rec$method, info$rec$arm, info$rec$variant, sep = "|")
    if (!is.null(cache[[key]])) return(cache[[key]])
    u <- kl2f_units_of(info$rec, target, scored, no_target)
    cache[[key]] <<- u
    u
  }
  rows <- lapply(names(mem), function(m) {
    x <- mem[[m]]
    u <- if (m == "NC") kl2f_units_of(NULL, target, scored, no_target) else if (is.null(x$info) || !kl1f_done(x$info)) kl2f_units_of_missing(scored, "missing") else units_of_info(x$info)
    u$member <- m; u$source_member <- x$source %||% NA_character_
    u$forecast_id <- if (m == "NC") paste(d, "fc", "no_change", "both", "none", sep = "__") else if (is.null(x$info)) NA_character_ else x$info$forecast_id %||% NA_character_
    u$start_share <- if (m == "NC") 1 else if (!is.null(x$info) && kl1f_done(x$info)) as.numeric(x$info$rec$start_share) else NA_real_
    u
  })
  members <- do.call(rbind, rows); rownames(members) <- NULL
  pair <- kl2f_pair_row(id, arm, beta_row, mem, recs, ida_default, ida_u2, default_src)
  phys <- recs[intersect(c("K0", "F-L2d-U0", "F-L2d-U2"), names(recs))]
  item_d <- kl1f_item_d(lapply(phys, function(i) if (kl1f_done(i)) i$rec else NULL))
  item_s <- do.call(rbind, lapply(c("K0", "N", "T"), function(m) {
    info <- recs[[m]]
    rows <- if (kl1f_done(info) && !is.null(stored[[m]])) kl1f_item_s_rows(units_of_info(info), stored[[m]]) else NULL
    if (is.null(rows)) data.frame(member = m, record_present = kl1f_done(info), stored_present = !is.null(stored[[m]]), horizon = NA_real_, column = NA_character_, abs_diff = NA_real_, ours = NA_real_, stringsAsFactors = FALSE)
    else cbind(data.frame(member = m, record_present = TRUE, stored_present = TRUE, stringsAsFactors = FALSE), rows)
  }))
  list(id = id, arm = arm, members = members, scored = scored, pair = pair, item_d = item_d, item_s = item_s)
}

.kl2f_q_same <- function(x, y, h) if (is.null(x) || is.null(y)) NA else identical(x$q[[h]], y$q[[h]])

# The pair row of (F-L2d-U2, default) (N 9.6).
kl2f_pair_row <- function(id, arm, beta_row, mem, recs, ida_default, ida_u2, default_src) {
  fx <- mem[["F-L2d-U2"]]$info; fy <- mem[["default"]]$info
  row <- data.frame(dataset_id = id$dataset_id, base_id = id$base_id, group = id$group, rate_id = id$rate_id, arm = arm, default_source = default_src %||% NA_character_,
                    id_a = NA, id_b = NA, id_c = NA, reason = "", stringsAsFactors = FALSE)
  why <- character(0)
  a_ok <- c(ida_default$ok, if (kl1f_done(fx)) ida_u2$ok)                       # NA entries are members that do not exist
  row$id_a <- if (any(a_ok %in% FALSE)) FALSE else if (kl1f_done(fx) && isTRUE(ida_default$ok) && isTRUE(ida_u2$ok)) TRUE else NA
  if (isFALSE(ida_default$ok)) why <- c(why, ida_default$reason)
  if (kl1f_done(fx) && isFALSE(ida_u2$ok)) why <- c(why, sub("^a:", "a (first member):", ida_u2$reason))
  mf <- kl2f_map_facts(list(map = NULL), list(map = NULL))
  if (kl1f_done(fx) && kl1f_done(fy)) {
    x <- fx$rec; y <- fy$rec
    b <- kl2f_id_b(x, y, id$dataset_id, beta_row, fx$parent_sha, fy$parent_sha, recs[["T"]]$parent_sha %||% NA_character_, T_done = kl1f_done(recs[["T"]]))   # L2D-FC fix1 (finding 2)
    row$id_b <- b$ok; if (isFALSE(b$ok)) why <- c(why, b$reason)
    cc <- kl1f_id_c(x, y); row$id_c <- cc$ok; if (isFALSE(cc$ok)) why <- c(why, cc$reason)
    mf <- kl2f_map_facts(x, y)
    for (h in c("11", "26", "70")) row[[paste0("q_identical_", h)]] <- .kl2f_q_same(x, y, h)
  } else for (h in c("11", "26", "70")) row[[paste0("q_identical_", h)]] <- NA
  row$reason <- paste(why, collapse = "; ")
  cbind(row, as.data.frame(mf, stringsAsFactors = FALSE))
}

# ---- 6. Row F (N 10) -----------------------------------------------------------------------------------------------------------

# N 10.1: the word of a cell. `st`: a cell row with n_base, D, D_low, D_high, gamma, gamma_low. Tested in this order; the first rule that holds gives the word:
# "no word" (fewer than 6 bases), "open" (gamma's lower end not above 0: no margin exists), "cost", "help", "none", "open".
kl2f_word <- function(st, margin = KL1F$margin) {
  if (!isTRUE(st$n_base >= KL1F$min_base) || !identical(as.character(st$status), "ok") || !isTRUE(is.finite(st$D_low))) return("no word")
  if (!isTRUE(st$gamma_low > 0)) return("open")
  m <- margin * st$gamma
  if (isTRUE(st$D < -m) && isTRUE(st$D_high < 0)) return("cost")
  if (isTRUE(st$D > m) && isTRUE(st$D_low > 0)) return("help")
  if (isTRUE(st$D_low >= -m) && isTRUE(st$D_high <= m)) return("none")
  "open"
}
.kl2f_num <- function(x) if (is.finite(x)) formatC(x, digits = 3, format = "g", width = 1L) else "NA"
.kl2f_where <- function(lo, hi) if (isTRUE(hi < 0)) "below 0" else if (isTRUE(lo > 0)) "above 0" else "across 0"
# The sentences of A 5.5, word for word (N 10.2); "x% of the headroom" is 100 * D / gamma with the interval of D* / gamma*.
kl2f_sentence <- function(row, st, reading = "") {
  d <- sprintf("%s [%s, %s]", .kl2f_num(st$D), .kl2f_num(st$D_low), .kl2f_num(st$D_high))
  # L2D-FC fix1 (begin; finding 10): `cost` states the fall as a positive size, with its interval [-D_high, -D_low]; x% of the headroom is 100 * D / gamma with the interval of D* / gamma* (N 10.2), for cost as its magnitude
  pctx <- function(r, lo, hi) if (isTRUE(is.finite(r))) sprintf("%s%% [%s%%, %s%%]", .kl2f_num(100 * r), .kl2f_num(100 * lo), .kl2f_num(100 * hi)) else "NA%"
  fall <- sprintf("%s [%s, %s]", .kl2f_num(-st$D), .kl2f_num(-st$D_high), .kl2f_num(-st$D_low))
  s <- switch(row,
    fail = sprintf("`U2` gives no forecast in %s%% of the cases where `U0` does. The forecast row is not read.", .kl2f_num(100 * st$share_no_forecast)),
    `open (counts)` = "Too little to tell.",
    cost = sprintf("`U2` costs in forecasts: the log score falls by %s nat per cell, which is %s of the headroom.", fall, pctx(-st$ratio, -st$ratio_high, -st$ratio_low)),
    help = sprintf("`U2` helps in forecasts on these simulations: %s, %s of the headroom. The simulator holds no general direction, so this is a property of its landscapes.", d, pctx(st$ratio, st$ratio_low, st$ratio_high)),
  # L2D-FC fix1 (end)
    none = "No material difference in forecasts: the change is within one tenth of the headroom.",
    open = sprintf("Too little to tell within the margin: %s nat per cell; its interval lies %s; headroom %s.", d, .kl2f_where(st$D_low, st$D_high),
                   if (isTRUE(st$gamma_low > 0)) .kl2f_num(st$gamma) else "none measured"),
    not_readable = "",
    "")
  if (identical(reading, "default_arm") && row != "not_readable") s <- paste(s, KL2F$default_arm_caveat)
  s
}
# N 10.2: the row of a cell, tested from the top.
#   st      the cell's statistics (kl1f_cell_stat on log_score) plus n_fail_den, n_fail_num (the denominator and numerator of `fail`)
#   ready   list(class_table = TRUE/FALSE, s4d_open = TRUE/FALSE, n_not_complete = integer): the state of the classification of N 9.7 for this cell
# Returns list(row, word, sentence, share_no_forecast).
kl2f_row <- function(st, ready, reading = "", margin = KL1F$margin) {
  share <- if (isTRUE(st$n_fail_den > 0)) st$n_fail_num / st$n_fail_den else NA_real_
  st$share_no_forecast <- share
  if (!isTRUE(ready$class_table) || isTRUE(ready$s4d_open) || isTRUE(ready$n_not_complete > 0))
    return(list(row = "not_readable", word = NA_character_, sentence = "", share_no_forecast = share))
  if (isTRUE(share > KL2F$fail_share)) return(list(row = "fail", word = NA_character_, sentence = kl2f_sentence("fail", st, reading), share_no_forecast = share))
  w <- kl2f_word(st, margin)
  if (w == "no word") return(list(row = "open (counts)", word = w, sentence = kl2f_sentence("open (counts)", st, reading), share_no_forecast = share))
  list(row = w, word = w, sentence = kl2f_sentence(w, st, reading), share_no_forecast = share)
}

# ---- 7. Cells and assembly of the tables (N 9.5, 9.6) ------------------------------------------------------------------------

.kl2f_ev <- function(M, member, ms) M[[member]]$status == "ok" & is.finite(as.numeric(M[[member]][[ms]]))
kl2f_boot_key <- function(pair, group_set, arm, rate_set, stratum, level, measure) paste("L2F|boot", pair, group_set, arm, rate_set, stratum, level, measure, sep = "|")
kl2f_strata <- function() {
  x <- do.call(rbind, lapply(names(KL2F$strata), function(s) data.frame(stratum = s, level = KL2F$strata[[s]], stringsAsFactors = FALSE)))
  x
}
.kl2f_sel <- function(UF, group_set, ar) UF$group %in% KL2F$group_sets[[group_set]] & UF$arm == ar$arm & UF$rate_id %in% ar$rates
.kl2f_strat_sel <- function(UF, stratum, level) {
  switch(stratum, all = rep(TRUE, nrow(UF)), horizon = UF$horizon == as.numeric(level), generator = UF$generator == level, pilot = UF$in_pilot == level, support = rep(TRUE, nrow(UF)))
}

# The position (N 9.5) of one cell: G_m = median over bases of the per-base mean of the member's log score minus N's, on the units evaluable for default, F-L2d-U2, N and T together;
# pos = G_m / G_T where G_T's interval lies above 0. 0 is the neutral forecast, 1 the true-landscape forecast. Written anew: the original names O-L1e's member list.
kl2f_position_cell <- function(UF, M, keep, key) {
  all_m <- c("default", "F-L2d-U2", "N", "T")
  ok <- keep & UF$truth_valid %in% TRUE
  for (m in all_m) ok <- ok & .kl2f_ev(M, m, "log_score")
  base <- UF$base_key[ok]
  ids <- sort(unique(as.character(base)), method = "radix")
  rows <- lapply(all_m, function(m) data.frame(member = m, n_units = sum(ok), n_base = length(ids), mean_level = NA_real_, G = NA_real_, G_low = NA_real_, G_high = NA_real_,
                                               pos = NA_real_, pos_low = NA_real_, pos_high = NA_real_, ratio_median = NA_real_, ratio_low = NA_real_, ratio_high = NA_real_, stringsAsFactors = FALSE))
  names(rows) <- all_m
  if (length(ids) < KL1F$min_base) return(do.call(rbind, rows))
  bi <- fm_boot_indices(ids, key, KL1F$n_boot)
  ls_of <- function(m) as.numeric(M[[m]][["log_score"]])[ok]
  lsn <- ls_of("N")
  gstar <- list()
  for (m in all_m) {
    v <- ls_of(m) - lsn
    b <- .kl1f_base_means(base, v, ids)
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

.kl2f_bind <- function(rows) { rows <- Filter(Negate(is.null), rows); if (!length(rows)) NULL else { x <- do.call(rbind, rows); rownames(x) <- NULL; x } }

# The unit table and the unit frame from the records of all (data set, arm) pairs. `cells`: package E's consequence-4 cells file (ke4_join_cells).
kl2f_unit_tables <- function(recs, cells) {
  if (!length(recs)) kl2f_defect("no unit record")
  U <- .kl2f_bind(lapply(recs, function(r) {
    i <- r$id; m <- r$members
    base <- data.frame(dataset_id = i$dataset_id, base_id = as.character(i$base_id), group = i$group, condition_id = i$condition_id, rate_id = i$rate_id, generator = i$generator,
                       design_id = i$design_id, arm = r$arm, in_pilot = i$in_pilot, stringsAsFactors = FALSE)
    cbind(base[rep(1L, nrow(m)), , drop = FALSE], m)
  }))
  U <- ke4_join_cells(U, cells)
  U$unit_id <- paste(U$dataset_id, U$arm, U$horizon, sep = "|")
  U <- U[order(U$dataset_id, U$arm, U$horizon, match(U$member, KL2F$members), method = "radix"), , drop = FALSE]; rownames(U) <- NULL
  UF <- U[U$member == "NC", , drop = FALSE]; rownames(UF) <- NULL
  UF$base_key <- UF$base_id
  M <- lapply(KL2F$members, function(mm) {
    x <- U[U$member == mm, , drop = FALSE]
    x <- x[match(UF$unit_id, x$unit_id), , drop = FALSE]
    x$status[is.na(x$status)] <- "missing"
    x
  }); names(M) <- KL2F$members
  list(U = U, UF = UF, M = M)
}

# Everything of step 4.13 from the unit records (N 9.4 to 9.6, 10). `recs`: the unit records (kl2f_unit_record), one per (data set, arm); `planned`: kl2f_planned rows with generator and in_pilot added;
# `cells`: consequence-4 cells; `repro`: item R rows (group, rate_id, arm, rank, ok, differ, node_K0, node_F) or NULL;
# `ready`: list(class_table, s4d_open, pending = data frame dataset_id, arm of u2 rows that are pending); `margin` etc. Stops (class kl2f_defect) on a defect of the checks of 9.4: no table is made then.
kl2f_assemble <- function(recs, planned, cells, repro = NULL, ready = list(class_table = TRUE, s4d_open = FALSE, pending = NULL), require_repro = TRUE, require_s = TRUE, item_s_params = KL1F$item_s_params) {
  checks <- character(0); note <- function(...) checks <<- c(checks, sprintf(...))
  T0 <- kl2f_unit_tables(recs, cells); U <- T0$U; UF <- T0$UF; M <- T0$M
  note("planned (data set, arm) rows %d, unit records %d, units %d", nrow(planned), length(recs), nrow(UF))
  PT <- .kl2f_bind(lapply(recs, function(r) r$pair))
  # ---- items D, S, R ----
  idD <- do.call(rbind, lapply(recs, function(r) data.frame(group = r$id$group, arm = r$arm, rate_id = r$id$rate_id, n_compared = r$item_d$n_compared, n_equal = r$item_d$n_equal)))
  if (sum(idD$n_compared - idD$n_equal) > 0L) kl2f_defect(sprintf("item D: %d pair(s) of forecasts with equal maps and rate differ (a wrapper that is not deterministic); no table is made", sum(idD$n_compared - idD$n_equal)), "S-4c")
  note("item D: %d pairs compared, %d equal", sum(idD$n_compared), sum(idD$n_equal))
  S <- .kl2f_bind(lapply(recs, function(r) cbind(dataset_id = r$id$dataset_id, group = r$id$group, rate_id = r$id$rate_id, arm = r$arm, r$item_s)))
  Sx <- S[S$stored_present %in% TRUE & !is.na(S$horizon), , drop = FALSE]
  Sx$unit_key <- paste(Sx$dataset_id, Sx$arm, Sx$member, Sx$horizon, sep = "|")
  ju <- kl1f_item_s_judge(Sx, item_s_params)
  Sx$row_ok <- ju$row_ok; Sx$exempt <- ju$exempt
  unit_ok <- tapply(Sx$row_ok, Sx$unit_key, all)
  mem_of_unit <- vapply(strsplit(names(unit_ok), "|", fixed = TRUE), function(p) p[length(p) - 1L], "")
  s_members <- c("K0", "N", "T")
  s_comp <- vapply(s_members, function(m) sum(mem_of_unit == m), 0L); s_eq <- vapply(s_members, function(m) sum(unit_ok[mem_of_unit == m]), 0L)
  s_nc <- vapply(s_members, function(m) sum(S$member == m & S$record_present %in% TRUE & !(S$stored_present %in% TRUE)), 0L)       # a record, no stored score record: not compared (N 9.4)
  if (any(!unit_ok)) kl2f_defect(sprintf("item S: %d of %d unit measure rows (data set x arm x member x horizon) of package E's members differ from the stored scores under the parameter set '%s' (largest judged difference %g)",
                                         sum(!unit_ok), length(unit_ok), item_s_params$name, ju$max_abs), "S-4c")
  note("item S under the parameter set '%s': %s", item_s_params$name, paste(sprintf("%s compared %d equal %d not compared %d", s_members, s_comp, s_eq, s_nc), collapse = "; "))
  note("item S: %d win_wasserstein tie row(s) (%d of them would have differed), %d ratio_consistency row(s) judged", ju$n_ties, ju$n_tie_exempt, ju$n_ratio_consistency)
  if (require_s && any(s_comp == 0L)) kl2f_defect(sprintf("item S: member(s) %s have 0 rows compared (no stored score record found): item S cannot pass on nothing", paste(s_members[s_comp == 0L], collapse = ", ")), "S-4c")
  if (is.null(repro)) { if (require_repro) kl2f_defect("item R has not been run (no reproduction table)", "S-4b"); note("item R: not given (tests only)") }
  else {
    if (!all(repro$ok)) kl2f_defect(sprintf("item R: %d of %d reproductions of package E differ: %s", sum(!repro$ok), nrow(repro), paste(unique(repro$differ[!repro$ok]), collapse = " | ")), "S-4b")
    note("item R: %d reproductions, all identical", nrow(repro))
  }
  # ---- the checks (a), (b), (c) of 9.4 ----
  if (any(PT$id_a %in% FALSE)) kl2f_defect(sprintf("identity (a) fails for %d pair(s) on the member actually used (a defect; first: %s)", sum(PT$id_a %in% FALSE), PT$reason[PT$id_a %in% FALSE][1L]), "S-4c")
  main_pair <- PT$group %in% KL2F$driver_groups & PT$arm == "oracle" & PT$rate_id %in% KL2F$rates_main
  if (any(PT$id_b %in% FALSE & main_pair)) kl2f_defect(sprintf("%d pair(s) of the main cell fail identity (b)", sum(PT$id_b %in% FALSE & main_pair)), "S-4c")
  if (any(PT$id_c %in% FALSE)) kl2f_defect(sprintf("%d pair(s) fail identity (c) (the karyotypes or the start differ; it cannot happen for two KARST maps of one data set)", sum(PT$id_c %in% FALSE)), "S-4c")
  note("identity (a): %d pairs asked, %d failed; (b): %d asked, %d failed (main cell 0); (c): %d asked, %d failed", sum(!is.na(PT$id_a)), sum(PT$id_a %in% FALSE),
       sum(!is.na(PT$id_b)), sum(PT$id_b %in% FALSE), sum(!is.na(PT$id_c)), sum(PT$id_c %in% FALSE))
  # ---- pair attributes aligned to the unit frame ----
  m <- match(paste(UF$dataset_id, UF$arm), paste(PT$dataset_id, PT$arm))
  usable <- !is.na(m) & !(PT$id_a %in% FALSE | PT$id_b %in% FALSE | PT$id_c %in% FALSE)[m]
  fail_c <- !is.na(m) & (PT$id_c %in% FALSE & !(PT$id_a %in% FALSE) & !(PT$id_b %in% FALSE))[m]
  # ---- cells ----
  pl_arm <- planned; if (!("in_pilot" %in% names(pl_arm))) pl_arm$in_pilot <- NA_character_
  rows <- list(); n_row <- 0L
  st_tab <- kl2f_strata()
  for (gs in names(KL2F$group_sets)) for (ar in KL2F$arm_rates) {
    sel <- .kl2f_sel(UF, gs, ar)
    for (k in seq_len(nrow(st_tab))) {
      stv <- st_tab$stratum[k]; lv <- st_tab$level[k]
      in_cell <- sel & .kl2f_strat_sel(UF, stv, lv)
      keep <- in_cell & (if (stv == "support") fail_c else usable)
      pl <- pl_arm$group %in% KL2F$group_sets[[gs]] & pl_arm$arm == ar$arm & pl_arm$rate_id %in% ar$rates
      if (stv == "generator") pl <- pl & pl_arm$generator == lv
      if (stv == "pilot") pl <- pl & pl_arm$in_pilot %in% lv
      for (ms in KL1F$paired_measures) {
        key <- kl2f_boot_key("U2-U0", gs, ar$arm, ar$rate_set, stv, lv, ms); keyW <- kl2f_boot_key("U2-U0", gs, ar$arm, ar$rate_set, paste0(stv, "_wide"), lv, ms)
        cs <- kl1f_cell_stat(UF, M, KL2F$first, KL2F$baseline, ms, keep, key, keyW, acted = NULL)
        n_row <- n_row + 1L
        main <- identical(c(gs, ar$arm, ar$rate_set, stv, lv, ms), unlist(KL2F$main_cell[c("group_set", "arm", "rate_set", "stratum", "level", "measure")], use.names = FALSE))
        cs <- cs[setdiff(names(cs), c("n_ds_acted", "n_base_acted", "w1ratio_first", "w1ratio_first_low", "w1ratio_first_high", "D_interval_degenerate", "n_base_wide", "label_wide"))]
        rows[[n_row]] <- c(list(group_set = gs, arm = ar$arm, rate_set = ar$rate_set, stratum = stv, level = lv, measure = ms, main = main,
                                n_ds_planned = if (stv == "support") NA_integer_ else sum(pl), n_units_planned = if (stv == "support") NA_integer_ else sum(pl) * (if (stv == "horizon") 1L else length(KL2F$horizons))),
                            cs, list(key = key, seed = km_seed(key)))
      }
    }
  }
  C <- .kl2f_rows_df(rows)
  note("cells: %d rows (%d with status ok)", nrow(C), sum(C$status == "ok"))
  mc <- C[C$main, , drop = FALSE]
  if (nrow(mc)) note("main cell: %d data sets and %d units planned (the note: %d and %d), %d base(s) evaluable", mc$n_ds_planned, mc$n_units_planned, KL2F$expected[["main_datasets"]], KL2F$expected[["main_units"]], mc$n_base)
  # ---- row F ----
  RF <- .kl2f_bind(lapply(seq_len(nrow(KL2F$readings)), function(i) {
    rd <- KL2F$readings[i, ]
    x <- C[C$group_set == rd$group_set & C$arm == rd$arm & C$rate_set == rd$rate_set & C$stratum == rd$stratum & C$level == rd$level & C$measure == "log_score", , drop = FALSE]
    if (!nrow(x)) return(NULL)
    ar <- KL2F$arm_rates[[which(vapply(KL2F$arm_rates, function(a) a$arm == rd$arm && a$rate_set == rd$rate_set, NA))[1L]]]
    in_cell <- .kl2f_sel(UF, rd$group_set, ar) & .kl2f_strat_sel(UF, rd$stratum, rd$level)
    tv <- in_cell & UF$truth_valid %in% TRUE
    den <- tv & .kl2f_ev(M, KL2F$baseline, "log_score")
    num <- den & (!.kl2f_ev(M, KL2F$first, "log_score") | !usable)
    pend <- ready$pending
    n_nc <- if (is.null(pend) || !nrow(pend)) 0L else sum(paste(pend$dataset_id, pend$arm) %in% unique(paste(UF$dataset_id, UF$arm)[in_cell]))
    st <- as.list(x[1L, ]); st$n_fail_den <- sum(den); st$n_fail_num <- sum(num)
    rw <- kl2f_row(st, list(class_table = isTRUE(ready$class_table), s4d_open = isTRUE(ready$s4d_open), n_not_complete = n_nc), rd$reading)
    st$share_no_forecast <- rw$share_no_forecast
    data.frame(reading = rd$reading, n_fail_den = st$n_fail_den, n_fail_num = st$n_fail_num, share_no_forecast = rw$share_no_forecast, n_not_complete = n_nc, n_base = x$n_base,
               D = x$D, D_low = x$D_low, D_high = x$D_high, gamma = x$gamma, gamma_low = x$gamma_low, gamma_high = x$gamma_high, margin = KL1F$margin * x$gamma,
               ratio = x$ratio, ratio_low = x$ratio_low, ratio_high = x$ratio_high, word = rw$word, row = rw$row, sentence = rw$sentence,
               label_F = kl1f_label(x), within_margin = kl1f_margin_holds(x), headroom = isTRUE(x$gamma_low > 0), main = rd$main, stringsAsFactors = FALSE)
  }))
  note("row F: %s", paste(sprintf("%s=%s", RF$reading, RF$row), collapse = " "))
  # ---- position, Fig. 2d ----
  Ps <- list(); Fg <- list()
  for (gs in names(KL2F$group_sets)) for (ar in KL2F$arm_rates) {
    sel <- .kl2f_sel(UF, gs, ar)
    for (k in seq_len(nrow(st_tab))) {
      stv <- st_tab$stratum[k]; lv <- st_tab$level[k]
      if (stv == "support") next
      keep <- sel & .kl2f_strat_sel(UF, stv, lv) & usable
      key <- kl2f_boot_key("position", gs, ar$arm, ar$rate_set, stv, lv, "log_score")
      p <- kl2f_position_cell(UF, M, keep, key)
      Ps[[length(Ps) + 1L]] <- cbind(data.frame(group_set = gs, arm = ar$arm, rate_set = ar$rate_set, stratum = stv, level = lv, stringsAsFactors = FALSE), p[, "member", drop = FALSE], measure = "log_score",
                                     p[, setdiff(names(p), "member")], key = key, seed = km_seed(key))
    }
    keep <- sel & usable
    for (m in c("default", "F-L2d-U2")) for (h in KL2F$horizons) {
      r <- kl1f_rho_member(UF, M, m, keep, h)
      Fg[[length(Fg) + 1L]] <- data.frame(group_set = gs, arm = ar$arm, rate_set = ar$rate_set, member = m, horizon = as.character(h), n_units = r$n, rho_U2 = NA_real_, rho_default = NA_real_,
                                          rho = r$rho, diff = NA_real_, ci_low = NA_real_, ci_high = NA_real_, status = if (is.finite(r$rho)) "ok" else "not evaluable", stringsAsFactors = FALSE)
    }
    key <- kl2f_boot_key("U2-U0", gs, ar$arm, ar$rate_set, "all", "all", "fig2d")
    z <- kl1f_rho_pair(UF, M, KL2F$first, KL2F$baseline, keep, key)
    Fg[[length(Fg) + 1L]] <- data.frame(group_set = gs, arm = ar$arm, rate_set = ar$rate_set, member = "pair", horizon = "all", n_units = z$stat$n_units, rho_U2 = NA_real_, rho_default = NA_real_,
                                        rho = NA_real_, diff = z$stat$estimate, ci_low = z$stat$ci_low, ci_high = z$stat$ci_high, status = z$stat$status, stringsAsFactors = FALSE)
    if (!is.null(z$by)) for (j in seq_len(nrow(z$by))) Fg[[length(Fg) + 1L]] <- data.frame(group_set = gs, arm = ar$arm, rate_set = ar$rate_set, member = "pair", horizon = as.character(z$by$horizon[j]),
      n_units = z$by$n_units[j], rho_U2 = z$by$rho_a[j], rho_default = z$by$rho_b[j], rho = NA_real_, diff = z$by$diff[j], ci_low = NA_real_, ci_high = NA_real_,
      status = if (z$by$n_units[j] >= KL1F$min_units_rho) "ok" else "below 20 units", stringsAsFactors = FALSE)
  }
  Pos <- .kl2f_bind(Ps); Fig <- .kl2f_bind(Fg)
  # ---- map facts: per group set, arm, rate set ----
  MFr <- list()
  for (gs in names(KL2F$group_sets)) for (ar in KL2F$arm_rates) {
    p <- PT[PT$group %in% KL2F$group_sets[[gs]] & PT$arm == ar$arm & PT$rate_id %in% ar$rates, , drop = FALSE]
    if (!nrow(p)) next
    f <- function(v, fun) { z <- v[is.finite(v)]; if (length(z)) fun(z) else NA_real_ }
    MFr[[length(MFr) + 1L]] <- data.frame(group_set = gs, arm = ar$arm, rate_set = ar$rate_set, n_pairs = nrow(p), n_with_maps = sum(!is.na(p$same_keys)), n_keys_differ = sum(p$same_keys %in% FALSE),
      share_pairs_diff_in = if (any(!is.na(p$share_diff_in))) mean(p$share_diff_in[!is.na(p$share_diff_in)] > 0) else NA_real_,
      share_pairs_diff_out = if (any(!is.na(p$share_diff_out))) mean(p$share_diff_out[!is.na(p$share_diff_out)] > 0) else NA_real_,
      median_share_diff_in = f(p$share_diff_in, stats::median), median_share_diff_out = f(p$share_diff_out, stats::median),
      median_max_abs_in = f(p$max_abs_in, stats::median), max_abs_in = f(p$max_abs_in, max), median_max_abs_out = f(p$max_abs_out, stats::median), max_abs_out = f(p$max_abs_out, max),
      median_max_rel_in = f(p$max_rel_in, stats::median), max_rel_in = f(p$max_rel_in, max), median_max_rel_out = f(p$max_rel_out, stats::median), max_rel_out = f(p$max_rel_out, max), stringsAsFactors = FALSE)
  }
  MF <- .kl2f_bind(MFr)
  # ---- counts ----
  cnt <- list()
  add <- function(g, arm, r, member, h, cls, n) cnt[[length(cnt) + 1L]] <<- data.frame(group = g, arm = arm, rate_id = r, member = member, horizon = as.character(h), status_class = cls, n = n, stringsAsFactors = FALSE)
  for (g in KL2F$groups) for (r in c(KL2F$rates_main, KL2F$rate_r1)) for (a in kl2f_arms_of(r)) {
    pl <- planned[planned$group == g & planned$rate_id == r & planned$arm == a, , drop = FALSE]; if (!nrow(pl)) next
    add(g, a, r, "(data sets)", "all", "planned", nrow(pl))
    ufr <- U[U$group == g & U$rate_id == r & U$arm == a, , drop = FALSE]
    add(g, a, r, "(data sets)", "all", "with a unit record", length(unique(ufr$dataset_id)))
    for (m in KL2F$members) for (h in KL2F$horizons) {
      x <- ufr[ufr$member == m & ufr$horizon == h, , drop = FALSE]; if (!nrow(x)) next
      cls <- ifelse(x$status == "ok", ifelse(x$truth_valid, "ok", "truth invalid"), ifelse(x$status == "missing", "missing", ifelse(grepl("^not scored", x$status), "not scored", kl1f_status_class(x$status))))
      for (cl in unique(cls)) add(g, a, r, m, h, cl, sum(cls == cl))
    }
    y <- PT[PT$group == g & PT$rate_id == r & PT$arm == a, , drop = FALSE]
    vals <- c(n_pair = nrow(y), n_fail_a = sum(y$id_a %in% FALSE), n_fail_b = sum(y$id_b %in% FALSE), n_fail_c = sum(y$id_c %in% FALSE), n_default_L2d = sum(y$default_source %in% "L2d"))
    for (nm in names(vals)) add(g, a, r, "pair", "all", nm, vals[[nm]])
  }
  Cn <- .kl2f_bind(cnt)
  # ---- the identity table ----
  idr <- list()
  if (!is.null(repro)) for (j in seq_len(nrow(repro))) idr[[length(idr) + 1L]] <- data.frame(item = "R", group = repro$group[j], arm = repro$arm[j], rate_id = repro$rate_id[j], key = as.character(repro$rank[j]), compared = 1L,
                                                                                         equal = as.integer(repro$ok[j]), not_compared = NA_integer_, largest = NA_real_, node_first = repro$node_K0[j], node_second = repro$node_F[j], pass = repro$ok[j], stringsAsFactors = FALSE)
  idr[[length(idr) + 1L]] <- data.frame(item = "D", group = "all", arm = "all", rate_id = "all", key = "all", compared = sum(idD$n_compared), equal = sum(idD$n_equal), not_compared = NA_integer_, largest = NA_real_,
                                        node_first = NA_character_, node_second = NA_character_, pass = sum(idD$n_compared) == sum(idD$n_equal), stringsAsFactors = FALSE)
  for (i in seq_along(s_members)) { z <- Sx[Sx$member == s_members[i] & Sx$column %in% names(item_s_params$tol) & !Sx$exempt, , drop = FALSE]
    idr[[length(idr) + 1L]] <- data.frame(item = "S", group = "all", arm = "all", rate_id = "all", key = s_members[i], compared = s_comp[i], equal = s_eq[i], not_compared = s_nc[i],
                                          largest = if (nrow(z)) max(z$abs_diff, na.rm = TRUE) else NA_real_, node_first = NA_character_, node_second = NA_character_, pass = s_comp[i] > 0L && s_eq[i] == s_comp[i], stringsAsFactors = FALSE) }
  Id <- .kl2f_bind(idr)
  list(units = U[, c("dataset_id", "base_id", "group", "rate_id", "generator", "in_pilot", "arm", "horizon", "member", "source_member", "forecast_id", "status", "scored", "truth_valid", KE4$unit_values, "w1_failed", "truth_out_share", "start_share")],
       pairs = PT, cells = C, rowF = RF, position = Pos, fig2d = Fig, mapfacts = MF, counts = Cn, identity = Id, checks = checks)
}
.kl2f_rows_df <- function(rows) {                     # a list of equal named lists of scalars -> a data frame
  nm <- names(rows[[1L]])
  out <- lapply(nm, function(n) unlist(lapply(rows, function(r) r[[n]]), use.names = FALSE)); names(out) <- nm
  as.data.frame(out, stringsAsFactors = FALSE)
}

# ---- 8. Writers, the cells file, the protocol check ---------------------------------------------------------------------------

# No mirrored file holds a data set id, a forecast id, a fit id, a population id or a split (N 9.6): by column name and by value against the ids given.
kl2f_check_mirror <- function(tables, ids = character(0)) {
  bad <- character(0)
  for (nm in names(tables)) {
    x <- tables[[nm]]
    if (any(c("dataset_id", "split", "forecast_id", "population_id", "fit_id", "row_id") %in% names(x))) bad <- c(bad, paste0(nm, ": a column that must not be mirrored"))
    if (length(ids)) for (cn in names(x)) if (is.character(x[[cn]]) && any(x[[cn]] %in% ids)) bad <- c(bad, paste0(nm, ": column ", cn, " holds an id"))
  }
  if (length(bad)) kl2f_defect(paste(bad, collapse = "; "))
  invisible(TRUE)
}
# The files of a score label (N 9.6): the unit and pair tables (gz, stay on RED), the mirrored summaries and checks.txt. Returns the file names.
kl2f_write_outputs <- function(res, dir, ids = character(0)) {
  mirror <- list(l2d_s4_fc_cells = res$cells, l2d_s4_fc_rowF = res$rowF, l2d_s4_fc_position = res$position, l2d_s4_fc_fig2d = res$fig2d,
                 l2d_s4_fc_mapfacts = res$mapfacts, l2d_s4_fc_counts = res$counts, l2d_s4_fc_identity = res$identity)
  kl2f_check_mirror(mirror, ids)
  f <- character(0)
  f <- c(f, kl1f_write_tsv(res$units, file.path(dir, "l2d_s4_fc_units.tsv.gz"), gz = TRUE), kl1f_write_tsv(res$pairs, file.path(dir, "l2d_s4_fc_pairs.tsv.gz"), gz = TRUE))
  for (nm in names(mirror)) f <- c(f, kl1f_write_tsv(mirror[[nm]], file.path(dir, paste0(nm, ".tsv"))))
  cf <- file.path(dir, "checks.txt"); writeLines(res$checks, cf); f <- c(f, cf)
  size <- sum(file.info(f[!grepl("\\.gz$", f)])$size)
  if (size > KL1F$mirror_max_bytes) kl2f_defect(sprintf("the mirrored summaries are %g bytes, above the 20 MB limit", size))
  f
}

# N 9.5 (r2): which truth-cells file. `files`: data frame file, sha256 of every <run2>/truth_counts/<label>/truth_cells.tsv found; `e4_inputs`: the sha256 values the manifest of package E's own table
# folder names as inputs (character, possibly empty). One distinct sha256: that file. More than one: the one whose sha256 the manifest names (exactly one must). Returns list(file, sha256, rule) or list(file = NA, rule = why not).
kl2f_choose_cells_file <- function(files, e4_inputs = character(0)) {
  if (!nrow(files)) return(list(file = NA_character_, sha256 = NA_character_, rule = "no truth_cells.tsv found"))
  u <- unique(files$sha256)
  if (length(u) == 1L) return(list(file = files$file[1L], sha256 = u, rule = "one distinct sha256"))
  hit <- intersect(u, e4_inputs)
  if (length(hit) == 1L) return(list(file = files$file[files$sha256 == hit][1L], sha256 = hit, rule = "the sha256 named by package E's table manifest"))
  list(file = NA_character_, sha256 = NA_character_, rule = sprintf("%d distinct sha256 values and %d of them named by the manifest: not settled; the main session is told", length(u), length(hit)))
}

# N 12: the protocol hash file lists `<sha256>  <path>`; today's sha256 of every file named must equal the listed one. `listed`: data frame sha256, path; `now`: named character path -> sha256 today.
# Stops on a difference or on a file that is sourced and not listed. Returns the number of files compared.
kl2f_protocol_compare <- function(listed, now) {
  miss <- setdiff(names(now), listed$path)
  if (length(miss)) kl2f_defect(sprintf("a sourced file is not in the protocol hash file: %s", paste(miss, collapse = ", ")))
  bad <- names(now)[now != listed$sha256[match(names(now), listed$path)]]
  if (length(bad)) kl2f_defect(sprintf("a hash that differs from the protocol hash file: %s", paste(bad, collapse = ", ")))
  length(now)
}
kl2f_protocol_parse <- function(lines) {
  m <- regmatches(lines, regexec("^([0-9a-f]{64})[ \t]+([^ \t]+)[ \t]*$", lines))
  m <- Filter(function(z) length(z) == 3L, m)
  data.frame(sha256 = vapply(m, `[`, "", 2L), path = vapply(m, `[`, "", 3L), stringsAsFactors = FALSE)
}
