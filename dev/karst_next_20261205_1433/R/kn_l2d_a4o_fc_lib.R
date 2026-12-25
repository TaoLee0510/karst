# L2D-A4o change (begin; replaces lines 1-15 of the original)
# kn_l2d_a4o_fc_lib.R -- pure functions of the forecast side of stage 1 of amendment 4 (line L2d): names, ids, the draw of the probe, the forecast task tables and check (b).
# A MARKED COPY of R/kn_l2d_s6_fc_lib.R (sha256 1e3e47a6c33fa2d12e263fd728bc37fdd9c3badaa4e708eb501137de86f9d911).
# Every change is marked `L2D-A4o change` (one line, or a block between `L2D-A4o change (begin ...)` and `L2D-A4o change (end)`); every other line is the original's.
# Specification: PLAN_L2d_AMENDMENT_4_r4.md (sha256 e94b702674d092046305d21fe17967eac7b1c42a19e748566e5eefcca1a073b5) 2.10, 3.13, 6.1 to 6.3; design/D2d_COUPLING_FC_r4.md 6.
# The units, rows F, cells and writers of the original are left out (step 1.2 part b). This file reads no file and runs no engine. It sources ONE file of O-L1e, R/kn_l1e_fc_lib.R (code only, as the original does).
# Needs, sourced by the caller before the functions are CALLED: R/kn_run2_lib.R (KR2, ids), R/kn_e2_lib.R (KE2).

if (!exists("KL1F", inherits = FALSE)) source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_l1e_fc_lib.R"))
# L2D-A4o change (end)
# ---- 1. Constants ----------------------------------------------------------------------------------------------------------

# L2D-A4o change (begin; replaces lines 18-79 of the original)
.kl2f_fit_members <- c("F-L2d-U1", "F-L2d-U3", "F-L2d-U4a", "F-L2d-U4b")                      # forecasts of the four forms
KL2F <- list(
  version = "L2d a4 own forecast Ver1 (PLAN_L2d_AMENDMENT_4_r4 e94b7026)",
  label_re = "^l2d_a4own_[0-9]{8}$",
  purpose = "L2d-a4o-fc",
  s6_label = "l2d_s6_20261220",                                 # stage 6's label folder of record: its forecasts and fits are read, never written
  groups = c("iso", "chr", "ctx", "bg-G", "bg-MG"),
  rates_main = c("lit1", "lit2", "lit3"), rate_r1 = "r1",
  beta_default = 5e-5,
  fc_variants = .kl2f_fit_members,
  fit_members = .kl2f_fit_members,
  compare_members = c("F-L2d-U3", "F-L2d-U4a", "F-L2d-U4b"),    # U1 has no stored forecast (amendment 2.10)
  alfak_methods = c("alfak-dev", "alfak-main"),
  fit_variant_of = c(`F-L2d-U1` = "L2d-U1", `F-L2d-U3` = "L2d-U3", `F-L2d-U4a` = "L2d-U4a", `F-L2d-U4b` = "L2d-U4b", none = "default"),
  fit_id_end = c(`F-L2d-U1` = "__L2d-U1", `F-L2d-U3` = "__L2d-U3", `F-L2d-U4a` = "__L2d-U4a", `F-L2d-U4b` = "__L2d-U4b", none = "__default"),
  tables = c(probe = "tasks_l2d_a4o_fc_probe.tsv", first = "tasks_l2d_a4o_fc_first.tsv", rest = "tasks_l2d_a4o_fc_rest.tsv",
             `alfak-dev` = "tasks_l2d_a4o_fc_alfak_dev.tsv", `alfak-main` = "tasks_l2d_a4o_fc_alfak_main.tsv", rerun = "tasks_l2d_a4o_fc_rerun.tsv"),
  manifest = "tasks_l2d_a4o_fc_manifest.tsv",
  gate_fits = "log/gate_l2d_a4_own_fits.txt", gate_fc = "log/gate_l2d_a4_own_fc.txt",
  probe_prefix = "karst_next|l2d|a4own|probe|",
  expected = c(first = 2304L, rest = 16000L, probe_per_cell = 1L),
  fail_share = 0.05,
  status_pending = c("oom", "cancelled", "active", "not_submitted", "input_missing"),
  status_final = c("failed_crash", "failed_missing_file", "failed_timeout", "failed_oom_top", "guard_refusal")
)
# L2D-A4o change (end)

`%||%` <- function(a, b) if (is.null(a)) b else a

# A defect of stage 6's forecast code or inputs; `stop` names the stop of the plan that it is ("S-6b" .. "S-6d"), or NULL.   # L2D-S6 change
kl2f_defect <- function(msg, stop = NULL)
  base::stop(structure(class = c("kl2f_defect", "kl1f_defect", "error", "condition"), list(message = if (is.null(stop)) msg else sprintf("stop %s: %s", stop, msg), call = NULL, stop = stop)))
kl2f_label_ok <- function(x) is.character(x) && length(x) == 1L && !is.na(x) && grepl(KL2F$label_re, x)

# ---- 2. Names, ids, planned rows -------------------------------------------------------------------------------------------
# L2D-A4o change (begin; replaces lines 89-111 of the original)
# The arm key of a record (RECORD_SPEC 1): both at r1 (and always for the true-landscape reference), else the arm. `arm` may already be "both".
kl2f_arm_key <- function(arm, rate_id, method = "karst") ifelse(arm == "both", "both", kn_run2_arm_key(ifelse(arm == "both", "default", arm), rate_id, method))
kl2f_fit_id <- function(dataset_id, arm, rate_id, variant, method = "karst") kn_run2_fit_id(dataset_id, method, kl2f_arm_key(arm, rate_id, method), variant)
kl2f_fc_id <- function(dataset_id, arm, rate_id, fc_variant, method = "karst") kn_run2_fc_id(dataset_id, method, kl2f_arm_key(arm, rate_id, method), fc_variant)
# package E's records: K0 = the forecast of the stored default fit (variant none); T the true-landscape forecast (the same record for every arm)
kl2f_e_fc_id <- function(dataset_id, arm, rate_id, member) {
  switch(member,
         K0 = kn_run2_fc_id(dataset_id, "karst", kl2f_arm_key(arm, rate_id), "none"),
         T = kn_run2_fc_id(dataset_id, "ref_true_landscape", "both", "none"),
         stop("not a package E member: ", member, call. = FALSE))
}
# the forecast rate of a row (N 9.1): oracle the population's own rate; default and both 5e-5
kl2f_beta_row <- function(arm, beta_own) ifelse(arm == "oracle", beta_own, KL2F$beta_default)
# The fit root of a forecast row, from the row: `label` = the new label folder (the forms, and the alfak fits made again), `run2` = package E's stored fit (alfak rows that need a forecast only).
kl2f_fit_root <- function(fit_from, fc_root, out_root) {
  if (identical(fit_from, "label")) fc_root else if (identical(fit_from, "run2")) out_root else stop(sprintf("no fit root for %s", fit_from), call. = FALSE)
}
# L2D-A4o change (end)
# L2D-A4o change: lines 112-168 of the original left out (the planned rows, the strata and the fitted set of stage 6)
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
# L2D-A4o change: lines 192-193 of the original left out (the item R and probe sets of stage 6: the probe draw of this step is in the task maker)

# ---- 3. Task tables ---------------------------------------------------------------------------------------------------------

# L2D-A4o change (begin; replaces lines 197-270 of the original)
.kl2f_task_cols <- c(.kn_run2_cols, "fit_variant", "group", "fit_from", "write_sub")

# Forecast rows of one variant on the (data set, arm) rows `ds` (id fields, n_tp, beta_own, arm, group). Oracle rows: oracle arm (beta_own); default and r1 rows: default arm (5e-5).
# `fit_from` may be one value or one per row of `ds`.
kl2f_rows <- function(ds, variant, method = "karst", fit_from = "label", write_sub = "main") {
  if (!nrow(ds)) return(NULL)
  if (!(variant %in% names(KL2F$fit_variant_of)) || (method == "karst") != (variant %in% KL2F$fc_variants)) kl2f_defect(sprintf("not a forecast variant of %s: %s", method, variant))
  fv <- KL2F$fit_variant_of[[variant]]
  ds$fit_from <- fit_from
  one <- function(d, arm) if (nrow(d)) kn_run2_rows(d, "forecast", KL2F$purpose, method, arm, variant, fit_variant = fv) else NULL
  x <- do.call(rbind, list(one(ds[ds$arm %in% c("default", "both"), , drop = FALSE], "default"), one(ds[ds$arm == "oracle", , drop = FALSE], "oracle")))
  k <- match(paste(x$dataset_id, x$arm), paste(ds$dataset_id, kl2f_arm_key(ds$arm, ds$rate_id, method)))
  x$fit_variant <- fv; x$group <- ds$group[k]; x$fit_from <- ds$fit_from[k]; x$write_sub <- write_sub
  x[, .kl2f_task_cols]
}
# The finished table (task numbers 1..n, ids checked by the runner's own kn_run2_finish) and its checks.
kl2f_finish <- function(rows, kind) {
  x <- kn_run2_finish(Filter(Negate(is.null), rows))
  x <- x[, .kl2f_task_cols]
  kl2f_check_task_table(x, kind)
  x
}
# The checks of a forecast task table; `kind` is a name of KL2F$tables: probe, first, rest and rerun hold the forms (method karst), alfak-dev and alfak-main the alfak rows of step 1.1.
kl2f_check_task_table <- function(x, kind) {
  if (!(kind %in% names(KL2F$tables))) kl2f_defect(sprintf("unknown table kind %s", kind))
  alfak <- kind %in% KL2F$alfak_methods
  want_m <- if (alfak) kind else "karst"
  want_v <- if (alfak) "none" else KL2F$fc_variants
  if (!nrow(x)) kl2f_defect(sprintf("the %s table is empty", kind))
  if (anyDuplicated(x$row_id)) kl2f_defect(paste("duplicate forecast id", x$row_id[duplicated(x$row_id)][1L]))
  if (!all(x$kind == "forecast" & x$method == want_m & x$purpose == KL2F$purpose)) kl2f_defect(sprintf("a row is not a forecast row of this table (kind forecast, method %s, purpose %s)", want_m, KL2F$purpose))
  if (!all(x$variant %in% want_v)) kl2f_defect(sprintf("a row of the %s table has a variant other than %s", kind, paste(want_v, collapse = ", ")))
  if (!all(x$fit_variant == unname(KL2F$fit_variant_of[x$variant])) || !all(endsWith(x$fit_ids, unname(KL2F$fit_id_end[x$variant])))) kl2f_defect(sprintf("a fit id of the %s table does not end as its variant's fit does", kind))
  if (!all(kn_run2_id_ok(x$row_id)) || !all(startsWith(x$row_id, paste0(x$dataset_id, "__")))) kl2f_defect("a forecast id breaks the id rules")
  if (!all(x$split == "development")) kl2f_defect("a row of the task table is not development")
  if (!all(ifelse(x$rate_id == "r1", x$arm == "both", x$arm %in% c("oracle", "default")))) kl2f_defect("an arm is not (oracle or default at lit1 to lit3, both at r1)")
  if (!all(x$row_id == kn_run2_fc_id(x$dataset_id, want_m, x$arm, x$variant))) kl2f_defect("a row id is not the forecast id of its variant")
  if (!all(x$fit_ids == kn_run2_fit_id(x$dataset_id, want_m, x$arm, x$fit_variant))) kl2f_defect("a row's fit id is not the fit of its variant")
  if (!all(x$seed_key == paste0("E1|forecast_abm|", x$dataset_id))) kl2f_defect("a seed key is not E1|forecast_abm|<data set id>")
  br <- kl2f_beta_row(x$arm, x$beta_own)
  if (!all(abs(x$beta_fit - br) <= 1e-12 * br) || !all(abs(x$beta_forecast - br) <= 1e-12 * br)) kl2f_defect("a beta is not the row's forecast rate (oracle: the own rate; default and both: 5e-5)")
  if (!all(x$fit_from %in% (if (alfak) c("label", "run2") else "label"))) kl2f_defect("a row's fit_from is not label (the forms) or label or run2 (alfak)")
  if (!all(x$write_sub == (if (kind == "rerun") "rerun" else "main"))) kl2f_defect("a row's write_sub does not belong to its table")
  if (!all(x$task == seq_len(nrow(x)))) kl2f_defect("the task numbers are not 1..n")
  invisible(TRUE)
}
# The probe table and the rerun table are taken from the first-array table: rows equal to their rows there in every column but `task` (and, for a rerun, write_sub); `task` runs 1..n.
kl2f_probe_table <- function(src, ids, kind = "probe") {
  p <- src[match(ids, src$row_id), , drop = FALSE]
  if (anyNA(p$row_id)) kl2f_defect(sprintf("a %s row is not a row of the first-array table", kind))
  p$task <- seq_len(nrow(p)); rownames(p) <- NULL
  if (kind == "rerun") p$write_sub <- "rerun"
  kl2f_check_task_table(p, kind)
  p
}
# The manifest of the forecast tables (the form the submit script reads: role, file, sha256). `old`: the manifest so far or NULL; `new`: rows to add or replace (same form).
kl2f_manifest_update <- function(old, new) {
  cols <- c("role", "file", "sha256")
  if (!is.null(old) && nrow(old)) { old <- old[, cols]; keep <- !(paste(old$role, old$file) %in% paste(new$role, new$file)) & old$role != "provisional"; old <- old[keep, , drop = FALSE] } else old <- NULL
  x <- rbind(old, new[, cols], data.frame(role = "provisional", file = "no", sha256 = "NA", stringsAsFactors = FALSE))
  rownames(x) <- NULL
  x
}
# L2D-A4o change (end)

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

# L2D-A4o change: lines 292-870 of the original left out (the unit measures, the unit records, row F, the cells and the writers (step 1.2 part b) and the protocol check (done by the shell scripts))
