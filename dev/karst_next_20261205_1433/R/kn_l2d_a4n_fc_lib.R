# kn_l2d_a4n_fc_lib.R -- the library of part b of step 3.1 (line L2d, Amendment 4): sources stage 2's audited libraries UNCHANGED, sets their settings to the new label, and adds the task rows of this step.
# A new file (no original). Full hashes of the sourced files: results_local/l2d_a4_dev/code_set_a4n_run_v1.txt. The values of stage 2's settings that name a stage are replaced below; nothing else is changed.
# Needs, sourced by the caller before the functions are CALLED: R/kn_run2_lib.R, R/kn_e2_lib.R, R/kn_split_guard.R (readers). KN_STUDY must be set.
local({
  r <- file.path(Sys.getenv("KN_STUDY"), "R")
  for (f in c("kn_l2d_a4n_settings.R", "kn_l2d_a4n_fit_settings.R", "kn_l2d_a4c_settings.R", "kn_l2d_a4c_settings_Ver2.R")) source(file.path(r, f))
})
if (!exists("kn_a4c_stop", mode = "function")) source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_l2d_a4c_tasks.R"))
if (!exists("kn_a4c_fc_rows", mode = "function")) source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_l2d_a4c_fc_lib.R"))

# ---- the settings of stage 2 that name a stage, set to the new label ----
KL2A4C$label_re <- L2DA4N$label_re
KL2A4C$job_prefix <- KL2A4N$job_prefix
KL2A4C$data_label <- "-"                    # there is no other stage's data folder here: every input lies under the new label
KL2A4C$s3_label <- "-"
KL2A4C$condition_re <- KL2A4N$condition_re
KL2A4C$groups <- KL2A4N$groups
KL2A4C$generators <- KL2A4N$generators
KL2A4C$stored_forms <- character(0)
KL2A4C$make_T <- TRUE
KL2A4C$fc_purpose <- KL2A4N$fc_purpose
KL2A4C$n_datasets <- KL2A4N$n_datasets
KL2A4C$n_base_seeds <- KL2A4N$n_base_seeds
KL2F$label_re <- L2DA4N$label_re
KL2F$purpose <- KL2A4N$fc_purpose
KL2F$manifest <- KL2A4N$fc_manifest
KL2F$tables <- stats::setNames(sprintf("tasks_l2d_a4n_fc_%s.tsv", names(KL2A4N$fc_counts)), names(KL2A4N$fc_counts))

# no write below results_hpc/l2d/ of another label (part a's rule), no `..`
kn_a4c_write_ok <- function(dir) {
  p <- kn_a4c_full_path(dir)
  if (any(strsplit(p, "/", fixed = TRUE)[[1L]] == "..")) stop(sprintf("refused: a path with `..`: %s", dir), call. = FALSE)
  kn_l2d_a4n_assert_out(p)
  invisible(dir)
}

kn_a4n_fit_table_name <- function(name) sprintf("tasks_l2d_a4n_fit_%s.tsv", name)
kn_a4n_task_cols <- function() c(.kn_run2_cols, "fit_variant", "group", "fit_from", "write_sub")

# ---- the frame: one row per data set of the new label, with beta_own, level, event, set id and stage (first: slots 1 and 2; main: slots 3 to 10) ----
kn_a4n_frame <- function(ds, pops) {
  need <- c("dataset_id", "population_id", "base_seed", "condition_id", "set", "rate_id", "generator", "design_id", "split", "cutoff_day", "n_tp", "stage", "group", "cpl_level_id")
  miss <- setdiff(need, names(ds)); kn_a4c_chk(!length(miss), sprintf("the data-set table lacks: %s", paste(miss, collapse = ", ")))
  x <- kn_run2_join_rates(ds, pops)
  kn_a4c_chk(!anyDuplicated(x$dataset_id), "a data set id is in the table twice")
  kn_a4c_chk(all(x$n_tp == 2L), "a data set of the table is not a two-time-point data set")
  kn_a4c_chk(all(x$rate_id == KL2A4N$rate_id), "a data set of the table has another rate than lit2")
  kn_a4c_chk(all(x$generator %in% KL2A4N$generators), "a data set has another generator than KARST's simulator")
  kn_a4c_chk(all(x$group %in% KL2A4N$groups) && all(grepl(KL2A4N$condition_re, x$condition_id)), "a condition or a group is not one of the new seeds")
  kn_a4c_chk(all(x$stage %in% L2DA4N$stages), "the stage of a data set is not first or main")
  x$level <- sub(KL2A4N$condition_re, "\\1", x$condition_id)
  x$event <- grepl("-chr-x2$", x$condition_id)
  x$set_id <- ifelse(x$event, paste0(x$level, "_chr"), x$level)
  kn_a4c_chk(identical(x$group == "cpl-chr", x$event), "a data set's group and event condition disagree")
  kn_a4c_count("data sets of the new label", nrow(x), KL2A4N$n_datasets)
  kn_a4c_count("base seeds of the new label", length(unique(x$base_seed)), KL2A4N$n_base_seeds)
  kn_a4c_count("data sets of the first stage (slots 1 and 2)", sum(x$stage == "first"), KL2A4N$n_first)
  if (!kn_a4c_small()) kn_a4c_chk(sum(x$stage == "main") == KL2A4N$n_main, "the main stage does not hold its data sets")
  x[order(x$dataset_id, method = "radix"), , drop = FALSE]
}

# ---- fit rows ----
kn_a4n_variant_plugin <- function(variant) {
  if (variant == "L2d-U1") KL2A4N$plugin_u1 else if (grepl("-m[1-4]$", variant)) KL2A4N$plugin_modes else if (variant %in% paste0("L2d-", setdiff(KL2A4N$forms, "U1"))) KL2A4N$plugin_forms else
    stop(sprintf("refused: variant %s is not fitted in this step", variant), call. = FALSE)
}
# The fit tables but the extra starts. `frame`: kn_a4n_frame().
kn_a4n_fit_tables <- function(frame) {
  out <- list()
  for (name in setdiff(names(KL2A4N$fit_counts), "modes_forms")) {
    kind <- sub("_.*", "", name); member <- sub("^[^_]*_", "", name)
    ds <- kn_a4c_both_arms(frame[frame$stage == if (kind == "first") "first" else "main", , drop = FALSE])
    rows <- if (member %in% c("alfak_dev", "alfak_main")) kn_a4c_fit_rows(ds, sub("_", "-", member), "default", KL2A4N$fit_alfak_purpose) else
      do.call(rbind, lapply(KL2A4N$fit_variants[[name]], function(v) kn_a4c_fit_rows(ds, "karst", v, kn_a4n_variant_plugin(v)[["purpose"]])))
    t <- kn_run2_finish(list(rows))
    kn_a4c_count(sprintf("rows of the %s fit table", name), nrow(t), KL2A4N$fit_counts[[name]])
    kn_a4c_chk(all(ifelse(t$arm == "oracle", t$beta_fit == t$beta_own, t$beta_fit == KR2$beta_default)), "a beta_fit is neither 5e-5 (default arm) nor the population's own rate (oracle arm)")
    out[[name]] <- t
  }
  out
}
# The extra starts m1 to m4 of U4a and U4b: event-free data sets of the first stage, oracle arm; a refused start (design/D2d_COUPLING_r2.md 15.7) is left out and listed.
# KL2DC is defined by two files (R/kn_l2d_s6_checks_Ver2.R, stage C's, and R/kn_l2d_a4o_checks_Ver2.R, which lacks the start-check values): without stage C's, sourced LAST, a refused start would
# silently be planned and no start would count as lower
kn_a4n_need_start_values <- function() kn_a4c_chk(exists("KL2DC") && length(KL2DC$mode_u_gap) == 1L && length(KL2DC$lower_gap) == 1L && length(KL2DC$flags$T2a) == 1L && exists("kn_l2d_mode_refused_start", mode = "function"),
                                                 "the start-check values are not stage C's: R/kn_l2d_s6_checks_Ver2.R must be sourced after every other definition of KL2DC")
kn_a4n_mode_tables <- function(frame) {
  kn_a4n_need_start_values()
  ds <- frame[frame$stage == "first" & frame$group == "cpl", , drop = FALSE]
  kn_a4c_count("event-free data sets of the first stage", nrow(ds), KL2A4N$n_first_free)
  ds$arm <- "oracle"
  rows <- list(); refused <- list()
  for (form in c("U4a", "U4b")) for (k in 1:4) {
    v <- sprintf("L2d-%s-m%d", form, k)
    no <- if (k == 4L) vapply(ds$dataset_id, function(d) isTRUE(kn_l2d_mode_refused_start(d, form, "cpl")), NA) else rep(FALSE, nrow(ds))
    if (any(no)) refused[[length(refused) + 1L]] <- data.frame(dataset_id = ds$dataset_id[no], form = form, k = k, variant = v, stringsAsFactors = FALSE)
    rows[[length(rows) + 1L]] <- kn_a4c_fit_rows(ds[!no, , drop = FALSE], "karst", v, KL2A4N$plugin_modes[["purpose"]])
  }
  t <- kn_run2_finish(Filter(Negate(is.null), rows))
  r <- if (length(refused)) do.call(rbind, refused) else data.frame(dataset_id = character(0), form = character(0), k = integer(0), variant = character(0), stringsAsFactors = FALSE)
  if (!kn_a4c_small()) kn_a4c_chk(nrow(t) + nrow(r) == KL2A4N$n_mode_starts, "the extra starts and the refused starts are not all planned")
  list(table = t, refused = r)
}

# ---- forecast rows ----
kn_a4n_table_method <- function(name) {
  if (!(name %in% names(KL2F$tables))) kl2f_defect(sprintf("unknown forecast table kind %s", name))
  switch(name, T = "ref_true_landscape", N = "ref_neutral", alfak_dev = "alfak-dev", alfak_main = "alfak-main", "karst")
}
kn_a4n_member_of <- function(rows) ifelse(rows$method == "karst", rows$variant, ifelse(rows$method == "ref_neutral", "N", ifelse(rows$method == "ref_true_landscape", "T", rows$method)))
kn_a4n_fit_from <- function(method) if (method %in% c("ref_neutral", "ref_true_landscape")) "none" else "label"
# Rows of one forecast table on the frame. T: one run per data set (arm both, the own rate); every other member in both arms.
kn_a4n_fc_table <- function(frame, name) {
  method <- kn_a4n_table_method(name)
  variants <- if (method == "karst") KL2A4N$fc_variants[[name]] else "none"
  rows <- list()
  for (v in variants) {
    fv <- KL2F$fit_variant_of[[v]]
    for (arm in if (name == "T") "oracle" else c("default", "oracle")) {
      x <- kn_run2_rows(frame, "forecast", KL2F$purpose, method, arm, v, fit_variant = fv)
      x$fit_variant <- fv; x$group <- frame$group[match(x$dataset_id, frame$dataset_id)]; x$fit_from <- kn_a4n_fit_from(method); x$write_sub <- "main"
      rows[[length(rows) + 1L]] <- x[, kn_a4n_task_cols()]
    }
  }
  t <- kn_run2_finish(rows)[, kn_a4n_task_cols()]
  kn_a4n_check_fc_table(t, name)
  t
}
# The checks of a forecast task table (the form of kn_a4c_check_fc_table).
kn_a4n_check_fc_table <- function(x, name) {
  method <- kn_a4n_table_method(name)
  if (!nrow(x)) kl2f_defect(sprintf("the %s table is empty", name))
  if (!kn_a4c_small() && nrow(x) != KL2A4N$fc_counts[[name]]) kl2f_defect(sprintf("the %s table has %d rows, not %d", name, nrow(x), KL2A4N$fc_counts[[name]]))
  if (anyDuplicated(x$row_id)) kl2f_defect(paste("duplicate forecast id", x$row_id[duplicated(x$row_id)][1L]))
  if (!all(x$kind == "forecast" & x$method == method & x$purpose == KL2F$purpose)) kl2f_defect(sprintf("a row is not a forecast row of the %s table", name))
  want_v <- if (method == "karst") KL2A4N$fc_variants[[name]] else "none"
  if (!all(x$variant %in% want_v)) kl2f_defect(sprintf("a row of the %s table has a variant other than %s", name, paste(want_v, collapse = ", ")))
  if (!all(x$fit_variant == unname(KL2F$fit_variant_of[x$variant]))) kl2f_defect("a fit variant is not its forecast variant's")
  if (!all(kn_run2_id_ok(x$row_id)) || !all(startsWith(x$row_id, paste0(x$dataset_id, "__")))) kl2f_defect("a forecast id breaks the id rules")
  if (!all(x$split == "development")) kl2f_defect("a row of the task table is not development")
  if (!all(x$arm %in% if (name == "T") "both" else c("oracle", "default"))) kl2f_defect("an arm is not the table's")
  if (!all(x$rate_id == KL2A4N$rate_id)) kl2f_defect("a row has another rate than lit2")
  if (!all(x$row_id == kn_run2_fc_id(x$dataset_id, method, x$arm, x$variant))) kl2f_defect("a row id is not the forecast id of its variant")
  br <- if (name == "T") x$beta_own else kl2f_beta_row(x$arm, x$beta_own)
  if (!all(abs(x$beta_forecast - br) <= 1e-12 * br)) kl2f_defect("a forecast rate is not the arm's (oracle and T: the own rate; default: 5e-5)")
  if (method %in% c("ref_neutral", "ref_true_landscape")) {
    if (!all(is.na(x$fit_ids) | !nzchar(x$fit_ids))) kl2f_defect("a reference row names a fit")
    if (!all(is.na(x$beta_fit))) kl2f_defect("a reference row has a fit rate")
  } else {
    if (!all(x$fit_ids == kn_run2_fit_id(x$dataset_id, method, x$arm, x$fit_variant))) kl2f_defect("a row's fit id is not the fit of its variant")
    if (!all(abs(x$beta_fit - br) <= 1e-12 * br)) kl2f_defect("a fit rate is not the arm's")
  }
  if (!all(x$seed_key == paste0("E1|forecast_abm|", x$dataset_id))) kl2f_defect("a seed key is not E1|forecast_abm|<data set id>")
  if (!all(x$fit_from == kn_a4n_fit_from(method))) kl2f_defect("a row's fit_from does not belong to its member")
  if (!all(x$write_sub == "main")) kl2f_defect("a row's write_sub does not belong to its table")
  if (!all(x$task == seq_len(nrow(x)))) kl2f_defect("the task numbers are not 1..n")
  invisible(TRUE)
}
# The units step's data-set table: the id fields, n_tp, beta_own, level, event and group of every data set.
kn_a4n_units_source <- function(frame) data.frame(frame[, c(KR2$id_fields, "n_tp", "beta_own")], level = frame$level, event = ifelse(frame$event, "yes", "no"), group = frame$group, stringsAsFactors = FALSE)

# ---- one folder or file per attempt (a failed or unfinished check is repeatable under the same label, nothing is overwritten, the newest counts) ----
kn_a4n_attempt_re <- "^[0-9]{8}T[0-9]{6}(-[0-9]{2})?$"
# the attempt folders below `base`, oldest first
kn_a4n_attempts <- function(base) { d <- sort(list.files(base, pattern = kn_a4n_attempt_re), method = "radix"); if (length(d)) file.path(base, d) else character(0) }
# a new attempt folder below `base`, made before the check reads anything: an attempt that dies is the newest one and holds no verdict
kn_a4n_attempt_dir <- function(base) {
  dir.create(base, recursive = TRUE, showWarnings = FALSE)
  stamp <- kn_a4c_stamp()
  for (k in 1:99) { d <- file.path(base, if (k == 1L) stamp else sprintf("%s-%02d", stamp, k)); if (!file.exists(d) && dir.create(d, showWarnings = FALSE)) return(d) }
  stop("could not make an attempt folder below ", base, call. = FALSE)
}
kn_a4n_write_lines <- function(lines, f) { tmp <- paste0(f, ".tmp"); writeLines(lines, tmp); if (!file.rename(tmp, f)) stop("could not write ", f, call. = FALSE); invisible(f) }
# a table that is written once: a file of an earlier, unfinished run is kept when it is byte for byte the same, and is a stop otherwise
kn_a4n_write_once <- function(x, f) {
  if (!file.exists(f)) return(invisible(kn_run2_write_tsv(x, f)))
  tmp <- paste0(f, ".again"); on.exit(unlink(tmp))
  kn_run2_write_tsv(x, tmp)
  if (!identical(kn_run2_sha256(tmp), kn_run2_sha256(f))) stop(sprintf("refused: %s exists and differs from what this run would write (a table of a label is never overwritten)", f), call. = FALSE)
  invisible(f)
}

