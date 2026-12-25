# kn_l2d_a4c_fc_lib.R -- pure functions of the forecast side of stage 2 of amendment 4 (line L2d): members, ids, roots, the forecast task rows and their checks.
# Specification: PLAN_L2d_AMENDMENT_4_r4.md (sha256 e94b702674d092046305d21fe17967eac7b1c42a19e748566e5eefcca1a073b5) 6.1 to 6.3.
# Originals: R/kn_l2d_a4o_fc_lib.R is sourced UNCHANGED (sha256 89e6e4ed...: ids, arm keys, the forecast rate, check (b), the manifest form, KL1F through it); the constants of KL2F that name the stage are
# replaced below. kn_a4c_fc_rows and kn_a4c_check_fc_table follow kl2f_rows and kl2f_check_task_table of that file; new: the fit root `stagec`, the neutral member, the column data_from. Full hashes: log/L2D_A4_2.1a.md.
# Needs, sourced by the caller before the functions are CALLED: R/kn_run2_lib.R, R/kn_e2_lib.R, R/kn_split_guard.R (readers).

if (!exists("KL2A4C", inherits = FALSE)) source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_l2d_a4c_settings.R"))
if (!exists("KL2F", inherits = FALSE)) source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_l2d_a4o_fc_lib.R"))

.kn_a4c_members <- paste0("F-L2d-", KL2A4C$forms)
KL2F$label_re <- KL2A4C$label_re
KL2F$purpose <- KL2A4C$fc_purpose
KL2F$fc_variants <- .kn_a4c_members
KL2F$fit_members <- setdiff(.kn_a4c_members, "F-L2d-U0")
KL2F$alfak_methods <- KL2A4C$alfak_methods
KL2F$fit_variant_of <- c(stats::setNames(paste0("L2d-", KL2A4C$forms), .kn_a4c_members), none = "default")
KL2F$fit_id_end <- c(stats::setNames(paste0("__L2d-", KL2A4C$forms), .kn_a4c_members), none = "__default")
KL2F$manifest <- "tasks_l2d_a4c_fc_manifest.tsv"
KL2F$fail_share <- KL2A4C$fail_share
# the forecast tables: one method per table (one array per table)
.kn_a4c_check_tables <- c("check_alfak_dev", "check_alfak_main", "check_neutral")
.kn_a4c_tables <- c(.kn_a4c_check_tables, "timing_u1", "timing_alfak_dev", "timing_alfak_main", "timing_neutral", "main_forms", "main_alfak_dev", "main_alfak_main", "main_neutral", "probe",
                    paste0("rerun_", .kn_a4c_check_tables))
KL2F$tables <- stats::setNames(sprintf("tasks_l2d_a4c_fc_%s.tsv", .kn_a4c_tables), .kn_a4c_tables)

kn_a4c_table_method <- function(name) {
  if (!(name %in% names(KL2F$tables))) kl2f_defect(sprintf("unknown forecast table kind %s", name))
  if (endsWith(name, "alfak_dev")) "alfak-dev" else if (endsWith(name, "alfak_main")) "alfak-main" else if (endsWith(name, "neutral")) "ref_neutral" else "karst"
}
kn_a4c_member_of <- function(rows) ifelse(rows$method == "karst", rows$variant, ifelse(rows$method == "ref_neutral", "neutral", rows$method))
# Where a row's fit is read: the new label (U1 and the new alfak fits), stage C (the stored forms), package E (the stored alfak fits of the check data sets), nowhere (N).
kn_a4c_fit_from <- function(method, variant, check) {
  if (method == "ref_neutral") "none" else if (method == "karst") { if (sub("^F-L2d-", "", variant) %in% KL2A4C$stored_forms) "stagec" else "label" } else if (check) "run2" else "label"
}
# `label_root`: the new label folder (the check fits are not read by any forecast); `stagec`, `run2`: stage C's label folder and package E's run2.
kn_a4c_fit_root <- function(fit_from, label_root, stagec, run2) {
  switch(as.character(fit_from), label = label_root, stagec = stagec, run2 = run2, stop(sprintf("no fit root for %s", fit_from), call. = FALSE))
}
.kn_a4c_task_cols <- c(.kn_run2_cols, "fit_variant", "group", "fit_from", "write_sub", "data_from")

# Forecast rows of one method and variant on the (data set, arm) rows `ds` (id fields, n_tp, beta_own, arm, group). `check`: the rows of the check tables (package E's data sets).
kn_a4c_fc_rows <- function(ds, method, variant = "none", check = FALSE) {
  if (!nrow(ds)) return(NULL)
  if (method == "karst" && !(variant %in% KL2F$fc_variants)) kl2f_defect(sprintf("not a forecast variant of karst: %s", variant))
  if (method != "karst" && variant != "none") kl2f_defect(sprintf("method %s has the variant none only", method))
  if (!(method %in% c("karst", "ref_neutral", KL2F$alfak_methods))) kl2f_defect(sprintf("this stage makes no forecast of method %s", method))
  fv <- KL2F$fit_variant_of[[variant]]
  one <- function(d, arm) if (nrow(d)) kn_run2_rows(d, "forecast", KL2F$purpose, method, arm, variant, fit_variant = fv) else NULL
  x <- do.call(rbind, list(one(ds[ds$arm %in% c("default", "both"), , drop = FALSE], "default"), one(ds[ds$arm == "oracle", , drop = FALSE], "oracle")))
  k <- match(paste(x$dataset_id, x$arm), paste(ds$dataset_id, ifelse(ds$arm == "both", "both", kn_run2_arm_key(ifelse(ds$arm == "both", "default", ds$arm), ds$rate_id, method))))
  if (anyNA(k)) kl2f_defect("a forecast row has no (data set, arm) row")
  x$fit_variant <- fv; x$group <- ds$group[k]
  x$fit_from <- kn_a4c_fit_from(method, variant, check)
  x$write_sub <- if (check) "check" else "main"
  x$data_from <- if (check) "stage2" else "stagec"
  x[, .kn_a4c_task_cols]
}
kn_a4c_fc_finish <- function(rows, name) {
  x <- kn_run2_finish(Filter(Negate(is.null), rows))
  x <- x[, .kn_a4c_task_cols]
  kn_a4c_check_fc_table(x, name)
  x
}
# The checks of a forecast task table; `name` is a name of KL2F$tables.
kn_a4c_check_fc_table <- function(x, name) {
  method <- kn_a4c_table_method(name)
  check <- name %in% .kn_a4c_check_tables || startsWith(name, "rerun_")
  if (!nrow(x)) kl2f_defect(sprintf("the %s table is empty", name))
  if (anyDuplicated(x$row_id)) kl2f_defect(paste("duplicate forecast id", x$row_id[duplicated(x$row_id)][1L]))
  if (!all(x$kind == "forecast" & x$method == method & x$purpose == KL2F$purpose)) kl2f_defect(sprintf("a row is not a forecast row of the %s table (kind forecast, method %s, purpose %s)", name, method, KL2F$purpose))
  want_v <- if (method != "karst") "none" else if (name == "timing_u1") "F-L2d-U1" else KL2F$fc_variants
  if (!all(x$variant %in% want_v)) kl2f_defect(sprintf("a row of the %s table has a variant other than %s", name, paste(want_v, collapse = ", ")))
  if (!all(x$fit_variant == unname(KL2F$fit_variant_of[x$variant]))) kl2f_defect("a fit variant is not its forecast variant's")
  if (!all(kn_run2_id_ok(x$row_id)) || !all(startsWith(x$row_id, paste0(x$dataset_id, "__")))) kl2f_defect("a forecast id breaks the id rules")
  if (!all(x$split == "development")) kl2f_defect("a row of the task table is not development")
  if (!all(x$arm %in% if (check) c("oracle", "default", "both") else c("oracle", "default"))) kl2f_defect("an arm is not oracle or default")
  if (!check && !all(x$rate_id == KL2A4C$rate_id)) kl2f_defect("a row of a stage C data set has another rate than lit2")
  if (!all(x$row_id == kn_run2_fc_id(x$dataset_id, method, x$arm, x$variant))) kl2f_defect("a row id is not the forecast id of its variant")
  fid <- if (is.na(x$fit_ids[1L]) || method == "ref_neutral") NULL else kn_run2_fit_id(x$dataset_id, method, x$arm, x$fit_variant)
  if (method == "ref_neutral") { if (!all(is.na(x$fit_ids) | !nzchar(x$fit_ids))) kl2f_defect("a neutral row names a fit") } else
    if (is.null(fid) || !isTRUE(all(x$fit_ids == fid))) kl2f_defect("a row's fit id is not the fit of its variant")
  if (!all(x$seed_key == paste0("E1|forecast_abm|", x$dataset_id))) kl2f_defect("a seed key is not E1|forecast_abm|<data set id>")
  br <- kl2f_beta_row(x$arm, x$beta_own)
  if (!all(abs(x$beta_forecast - br) <= 1e-12 * br)) kl2f_defect("a forecast rate is not the arm's (oracle: the own rate; default and both: 5e-5)")
  if (method == "ref_neutral") { if (!all(is.na(x$beta_fit))) kl2f_defect("a neutral row has a fit rate") } else if (!all(abs(x$beta_fit - br) <= 1e-12 * br)) kl2f_defect("a fit rate is not the arm's")
  from <- vapply(x$variant, function(v) kn_a4c_fit_from(method, v, check), "")
  if (!identical(unname(from), as.character(x$fit_from))) kl2f_defect("a row's fit_from does not belong to its member")
  if (!all(x$write_sub == if (startsWith(name, "rerun_")) "check_rerun" else if (check) "check" else "main")) kl2f_defect("a row's write_sub does not belong to its table")
  if (!all(x$data_from == if (check) "stage2" else "stagec")) kl2f_defect("a row's data_from does not belong to its table")
  if (!all(x$task == seq_len(nrow(x)))) kl2f_defect("the task numbers are not 1..n")
  invisible(TRUE)
}
# The write root of a forecast row's write_sub under the label folder.
kn_a4c_fc_write_root <- function(label_root, write_sub) {
  switch(as.character(write_sub), main = label_root, check = file.path(label_root, "check"), check_rerun = file.path(label_root, "check", "rerun"), stop(sprintf("no write root for %s", write_sub), call. = FALSE))
}
