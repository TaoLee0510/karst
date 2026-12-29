# kn_l2d_gap_check_lib.R -- what the Ver2 scripts of plan L2d-GAP share (fix round after the audit log/L2D_GAP_1.3.md): the code-file lists of the changed steps, the checks of the new forecast records
# (M1) and of the unit records (M1), the failed shares of the new members (S1), and the pinned hashes of the code list and of the plan (S5). A new file. The forecast code (R/kn_l2d_gap_lib.R,
# R/kn_l2d_gap_io.R, R/kn_l2d_gap_task.R) stays in use unchanged.
# Needs, sourced by the caller before the functions are CALLED: R/kn_split_guard.R, R/kn_run2_lib.R, R/kn_e2_lib.R, R/kn_l2d_gap_lib.R; the record check also R/kn_l2d_a4_units_lib_Ver2.R
# (ka4u_abs_b, KE2, KL1F).

KL2GC <- list(
  version = "L2d gap check Ver1 (L2D_GAP_1.3F)",
  list_file = "results_local/l2d_gap/code_set_gap_v3.txt",
  list_sha_file = "results_local/l2d_gap/code_set_gap_v3.sha256",
  plan_file = "PLAN_L2d_GAP.md",
  max_fail_percent = 5,                       # PLAN_L2d_GAP section 6, point 3: more than 5% failures of one new member stops (exactly 5% passes)
  run_status_engine_less = "error"            # the only run_status of a recorded outcome without an engine run
)

# The code files of the changed steps (the code hash of a run record). The forecast step keeps kl2g_code_files("fc").
kl2gc_code_files <- function(mode) {
  common <- c("R/kn_l2d_gap_lib.R", "R/kn_l2d_gap_io.R", "R/kn_l2d_gap_check_lib.R", "R/kn_run2_lib.R", "R/kn_split_guard.R", "R/kn_guard.R", "R/kn_boot_guard.R")
  dep <- c("R/kn_l2d_a4_units_lib_Ver2.R", "R/kn_l1e_fc_lib.R", "R/kn_measures.R", "R/kn_forecast_measures.R", "R/kn_e4_lib.R", "R/kn_e2_lib.R")
  switch(mode,
         units = c("R/kn_l2d_gap_units_Ver2.R", common, dep),
         score = c("R/kn_l2d_gap_score_Ver2.R", "R/kn_l2d_gap_score_lib_Ver2.R", "R/kn_l2d_a4_score_lib_Ver3.R", common, dep),
         tables = c("R/kn_l2d_gap_tables_Ver2.R", common, dep),
         stop("unknown mode ", mode))
}

# The hash of a set of code files, computed as R/kn_l2d_gap_task.R computes its code_hash.
kl2gc_hash_files <- function(study, files) kn_run2_sha_text(vapply(file.path(study, files), function(f) digest::digest(file = f, algo = "sha256"), ""))
kl2gc_fc_hash <- function(study) kl2gc_hash_files(study, kl2g_code_files("fc"))

# ---- M1: a new forecast record (Tstart, Tmap, Nmap, Kfill and the remake rows) ------------------------------------------------------

# The fields of `rec` that are wrong for its place; character(0) when it passes. `row`: the task-table row (dataset_id, rate_id, beta_own, k_sha, t_sha, n_sha), `member`, `kbuild` the engine build
# of the stored K record, `fc_hash` the hash of the forecast code now in force. A record without an engine (a recorded outcome) is exempt from the engine checks, never from the others.
kl2gc_new_problems <- function(rec, row, member, kbuild, fc_hash) {
  bad <- character(0)
  if (!identical(rec$format, KL2G$format_fc)) bad <- c(bad, "format")
  if (!identical(as.character(rec$dataset_id), as.character(row$dataset_id))) bad <- c(bad, "dataset_id")
  if (!identical(as.character(rec$member), member)) bad <- c(bad, "member")
  if (!identical(as.character(rec$rate_id), as.character(row$rate_id))) bad <- c(bad, "rate_id")
  if (!identical(as.character(rec$arm), KL2G$arm)) bad <- c(bad, "arm")
  if (!identical(as.character(rec$variant), kl2g_variant(member))) bad <- c(bad, "variant")
  want <- c(K = row$k_sha, T = row$t_sha, N = row$n_sha)
  s <- rec$sources
  if (is.null(s) || !identical(as.character(s$role), c("K", "T", "N")) || !identical(as.character(s$sha256), unname(as.character(want)))) bad <- c(bad, "sources")
  if (!identical(rec$code_hash, fc_hash)) bad <- c(bad, "code_hash")
  if (is.null(rec$engine)) {
    if (!identical(as.character(rec$run_status), KL2GC$run_status_engine_less)) bad <- c(bad, "engine (absent, but run_status is not 'error')")
    if (!is.null(rec$q) || !is.null(rec$replicates) || any(rec$status == "ok")) bad <- c(bad, "engine (absent, but the record holds a forecast)")
  } else {
    e <- ka4u_abs_b(rec, as.character(row$dataset_id), row$beta_own)
    if ("b1: beta_forecast" %in% e) bad <- c(bad, "beta_forecast (rate)")
    if ("b2: engine settings" %in% e) bad <- c(bad, c("engine$settings", "engine$replicates", "engine$test_override")[c(!identical(rec$engine$settings, KE2$abm),
                                                  !identical(as.integer(rec$engine$replicates), KL1F$engine_replicates), !identical(rec$engine$test_override, FALSE))])
    if ("b3: abm_seeds" %in% e) bad <- c(bad, "engine$abm_seeds")
    if (!identical(rec$engine$build$build_id, kbuild) || is.null(kbuild)) bad <- c(bad, "engine$build$build_id")
  }
  bad
}
# Stops (a defect) with the field names. `label`: what the record is, for the message.
kl2gc_verify_new <- function(rec, row, member, kbuild, fc_hash, label) {
  bad <- kl2gc_new_problems(rec, row, member, kbuild, fc_hash)
  if (length(bad)) kl2g_defect(sprintf("%s: the new forecast record is not the one of its place, field(s): %s", label, paste(bad, collapse = ", ")))
  invisible(TRUE)
}

# ---- M1: a unit record, as the scorer reads it --------------------------------------------------------------------------------

# The fields of the unit record `r` that are wrong: made by another unit code, or from other stored records than the units table names.
kl2gc_unit_problems <- function(r, row, units_hash) {
  bad <- character(0)
  if (!identical(r$code_hash, units_hash)) bad <- c(bad, "code_hash")
  want <- c(stored_units = row$unit_sha, K = row$k_sha, T = row$t_sha, N = row$n_sha)
  for (n in names(want)) if (is.null(r$inputs) || !(n %in% names(r$inputs)) || !identical(unname(as.character(r$inputs[[n]])), as.character(want[[n]]))) bad <- c(bad, paste0("inputs$", n))
  bad
}

# ---- S1: the failed share of a new member --------------------------------------------------------------------------------

# `x`: one row per planned data set and new member: member, main_set, failed (logical). A failure: no completed record, or a completed one without any horizon of status "ok".
# Returns per member the share over all planned data sets (set "all") and per main set; above_5pct is "yes" when the share is strictly above 5% (integer arithmetic: exactly 5% is "no").
kl2gc_failures <- function(x) {
  one <- function(member, set, f) data.frame(member = member, set = set, n_planned = length(f), n_failed = sum(f), share = if (length(f)) sum(f) / length(f) else NA_real_,
                                             above_5pct = if (sum(f) * 100 > KL2GC$max_fail_percent * length(f)) "yes" else "no", stringsAsFactors = FALSE)
  out <- list()
  for (m in KL2G$members) {
    y <- x[x$member == m, , drop = FALSE]
    if (!nrow(y)) next
    out[[length(out) + 1L]] <- one(m, "all", y$failed %in% TRUE)
    for (s in KL2G$sets[KL2G$sets %in% y$main_set]) out[[length(out) + 1L]] <- one(m, s, y$failed[y$main_set == s] %in% TRUE)
  }
  do.call(rbind, out)
}
kl2gc_print_failures <- function(tab) {
  cat("## failed share of the new members (no completed record, or no horizon with status ok): over all planned data sets, then per main set\n")
  for (i in seq_len(nrow(tab))) cat(sprintf("%s %s: %d of %d failed (%.3f%%)%s\n", tab$member[i], tab$set[i], tab$n_failed[i], tab$n_planned[i], 100 * tab$share[i],
                                             if (tab$above_5pct[i] == "yes") "  ABOVE 5%" else ""))
  invisible(tab)
}

# ---- S5: the pinned hashes ----------------------------------------------------------------------------------------------------

# The sha256 of the code list, as written once into the .sha256 file; a list that differs from it is refused.
kl2gc_list_sha <- function(study) {
  sf <- file.path(study, KL2GC$list_sha_file); lf <- file.path(study, KL2GC$list_file)
  if (!file.exists(sf) || !file.exists(lf)) kl2g_defect(paste("the code list or its sha256 is missing:", KL2GC$list_file, KL2GC$list_sha_file))
  kn_split_guard_start()                              # idempotent: the guard is on before anything is read
  line <- readLines(sf, warn = FALSE)
  if (length(line) != 1L || !grepl(paste0("^[0-9a-f]{64}  ", KL2GC$list_file, "$"), line)) kl2g_defect(paste(KL2GC$list_sha_file, "has not the form `<sha256>  <list>`"))
  sha <- substr(line, 1L, 64L)
  if (!identical(digest::digest(file = lf, algo = "sha256"), sha)) kl2g_defect(paste("the code list differs from the sha256 in", KL2GC$list_sha_file))
  sha
}
# The plan in the study folder is the one the code was written for.
kl2gc_check_plan <- function(study) {
  f <- file.path(study, KL2GC$plan_file)
  if (!file.exists(f) || !identical(digest::digest(file = f, algo = "sha256"), KL2G$plan_sha256)) kl2g_defect(paste(KL2GC$plan_file, "is missing or differs from KL2G$plan_sha256"))
  invisible(TRUE)
}
