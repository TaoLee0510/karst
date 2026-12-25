# L2D-A4o change (begin; replaces lines 1-34 of the original)
# kn_l2d_a4o_fc_checks.R -- the probe, the per-forecast checks, the comparison with stage 6's forecasts and the classification of stage 1 of amendment 4 (line L2d).
# A MARKED COPY of R/kn_l2d_s6_fc_score_Ver4.R (sha256 f793da0942b974cf84d78a1ceef818f5f39218d9f14935ec5a2750802746ee52). Every change is marked `L2D-A4o change` (one line, or a block between
# `L2D-A4o change (begin ...)` and `L2D-A4o change (end)`); every other line is the original's. The functions kl2f_rv, kl2f_info and kl2f_fit_info are lines 76-104 of
# R/kn_l2d_s6_fc_units_Ver4.R (sha256 7d6ab538ae4aec6dcc4d70c1d2e6dbec9fa7bff5de8c5d8c67a6f7ea6b6dbba4), unchanged.
# Specification: PLAN_L2d_AMENDMENT_4_r4.md (sha256 e94b702674d092046305d21fe17967eac7b1c42a19e748566e5eefcca1a073b5) 2.10, 3.13, 6.3; design/D2d_COUPLING_FC_r4.md 6.
# The units, row F, the cells, the writers and the score modes of the original are left out (step 1.2 part b).
#   Rscript R/kn_l2d_a4o_fc_checks.R probe    --l2d-root DIR --tasks PROBE_TABLE --states FILE --jobs FILE [--run2-root DIR] [--out DIR]     (R_LIBS = lib_l2d_form3: it opens the fit records)
#   Rscript R/kn_l2d_a4o_fc_checks.R perfc    --l2d-root DIR [--run2-root DIR] [--out DIR]                                                   (R_LIBS = lib_l2d_form3)
#   Rscript R/kn_l2d_a4o_fc_checks.R nodes    --l2d-root DIR --s6-root DIR [--out DIR]
#   Rscript R/kn_l2d_a4o_fc_checks.R compare  --l2d-root DIR --s6-root DIR --node-kinds FILE [--out DIR]                                      (R_LIBS = lib_l2d_form3)
#   Rscript R/kn_l2d_a4o_fc_checks.R classify --l2d-root DIR --tasks TABLE --states FILE --jobs FILE [--run2-root DIR] [--out DIR]
#     probe    the forecast path run before the first array, per form: the Slurm task COMPLETED with exit 0, the record and its run record, identity (a) against the fit, the map equal to the fit record's,
#              the fit_info, no horizon with `fit failed`, `fit has no map` or `engine error caught and recorded`, checks (b) and (c) against the default forecast. One row that does not pass is a stop (exit 1).
#     perfc    for every row of the form and alfak tables with a completed forecast: (a), (b) and, for the four forms, (c) against the stored default forecast (package E's K0), and map_outside_Rd of the fit.
#              A form's map with other karyotypes than the default's, or a map outside R_d, is stop S-A4-6; a failed (a) or (b) is stop S-A4-2 (exit 1).
#     nodes    writes the node names of the new and the stored pilot forecasts of U3, U4a, U4b (input of hpc/l2d_form_nodekinds.sh).
#     compare  the pilot forecasts of U3, U4a, U4b against stage 6's (the eleven fields of item R without fit_ids), only where the two fits' maps are identical(); node rule of amendment 2.10. U1 has no stored forecast.
#     classify every row of one forecast table: completed, recorded outcome, failure by cause; the shares for stop S-A4-6 (final failures above 5% of one member; engine errors above 5% where the default has none).
# Setup order of rule 1: kn_boot_guard first, packages and sources, kn_split_guard_start() LAST; kn_run2_assert_guard() before every read. No mode runs an engine. A label is never overwritten.
# L2D-A4o change (end)

# L2D-A4o change: lines 36-59 of the original left out (the presence rows and counts of stage 6)

# ---- the classification (N 9.7) ----------------------------------------------------------------------------------------------------

# The classes of the rows of one forecast table. `rows`: task rows; `state`: the file state of every row (kn_run2_row_state: ok, partial, error, started, absent); `sacct`, `jobs`: as kn_run2_classify;
# `input_missing`: logical per row. Returns one row per task: class, final, tier, next_tier, last_state, last_exit, last_exit_code.
kl2f_classify <- function(rows, state, sacct, jobs, input_missing) {
  n <- nrow(rows)
  out <- data.frame(task = rows$task, row_id = rows$row_id, file_state = state, class = NA_character_, final = FALSE, tier = NA_character_, next_tier = NA_character_,
                    last_state = NA_character_, last_exit = NA_character_, last_exit_code = NA_integer_, stringsAsFactors = FALSE)
  done <- state %in% c("ok", "partial", "error")
  out$class[done] <- state[done]
  if (any(!done)) {
    r <- kn_run2_classify(rows[!done, , drop = FALSE], state[!done], sacct, jobs, input_missing[!done])
    out$class[!done] <- r$class; out$final[!done] <- r$final; out$tier[!done] <- r$tier; out$next_tier[!done] <- r$next_tier; out$last_state[!done] <- r$last_state
  }
  if (nrow(sacct) && nrow(jobs)) {                                              # the last ExitCode of every row, by the same merge as kn_run2_classify
    j <- merge(sacct, jobs, by = "job"); j$task <- j$index + j$offset
    j <- j[order(j$order, j$job), , drop = FALSE]
    last <- j[!duplicated(j$task, fromLast = TRUE), , drop = FALSE]
    m <- match(rows$task, last$task)
    out$last_exit <- last$exit[m]
    out$last_exit_code <- suppressWarnings(as.integer(sub(":.*", "", out$last_exit)))
    if (any(!done)) { t <- match(out$task, last$task); out$tier[is.na(out$tier)] <- kn_run2_reqmem_tier(ifelse(is.na(last$reqmem[t[is.na(out$tier)]]), "", last$reqmem[t[is.na(out$tier)]])) }
  }
  out
}
# Counts per table, variant, group, rate id and arm (no data set id; mirrored).
kl2f_class_counts <- function(rows, cls, table) {
  x <- data.frame(table = table, variant = rows$variant, group = rows$group, rate_id = rows$rate_id, arm = rows$arm, class = cls$class, stringsAsFactors = FALSE)
  a <- stats::aggregate(list(n = rep(1L, nrow(x))), x, sum)
  a[order(a$variant, a$group, a$rate_id, a$arm, a$class, method = "radix"), , drop = FALSE]
}
# L2D-A4o change (begin; replaces lines 92-112 of the original)
# The members of a forecast table: the variant for the four forms, the method for the alfak rows.
kl2f_member_of <- function(rows) ifelse(rows$method == "karst", rows$variant, rows$method)
# The engine errors of one member (amendment 3.13): among the rows whose default forecast (K0) has no horizon with the outcome `engine error caught and recorded`, the share that has one.
kl2f_engine_share <- function(message, default_message) {
  e <- function(m) !is.na(m) & grepl("engine error caught and recorded", m, fixed = TRUE)
  den <- !is.na(default_message) & !e(default_message) & !is.na(message)
  list(n_den = sum(den), n_num = sum(den & e(message)), share = if (sum(den)) sum(den & e(message)) / sum(den) else NA_real_)
}
# The shares of stop S-A4-6 for one forecast table: `rows` the task rows, `cls` their classes, `message` and `default_message` the run records' messages of each row and of its default forecast.
kl2f_shares <- function(table, rows, cls, message, default_message) {
  member <- kl2f_member_of(rows)
  do.call(rbind, lapply(sort(unique(member), method = "radix"), function(m) {
    i <- member == m
    es <- kl2f_engine_share(message[i], default_message[i])
    final <- sum(cls$class[i] %in% KL2F$status_final)
    data.frame(table = table, member = m, n_planned = sum(i), n_completed = sum(cls$class[i] %in% c("ok", "partial", "error")), n_final_failed = final, n_pending = sum(cls$class[i] %in% KL2F$status_pending),
               n_guard_refusal = sum(cls$class[i] == "guard_refusal"), final_share = final / sum(i), n_engine_den = es$n_den, n_engine_error = es$n_num, engine_share = es$share,
               stop_S_A4_6 = isTRUE(final / sum(i) > KL2F$fail_share) || sum(cls$class[i] == "guard_refusal") > 0L || isTRUE(es$share > KL2F$fail_share), stringsAsFactors = FALSE)
  }))
}
# L2D-A4o change (end)

# ---- the probe (N 9.3) ----------------------------------------------------------------------------------------------------------------

# One probe row. `info`: the forecast record of the row; `fit`: the fit of the row's variant (kl2f_fit_info); `variant`: its fit variant (NULL: the checks of fit_info and of the outside rule are not made); `fit_rec`: the fit record (opened under lib_l2d_form); `k0`: the K0 record info; `slurm`: list(state, exit) or NULL;   # L2D-S6 change
# `T_parent`: the parent hash of T. Returns a one-row data frame; `pass` is TRUE only when every item holds.
kl2f_probe_row <- function(row, info, fit, fit_rec, k0, slurm, T_parent, T_done = !is.na(T_parent), variant = NULL) {   # L2D-FC fix1 (finding 2): T_done   # L2D-S6 change
  why <- character(0); chk <- function(ok, msg) { if (!isTRUE(ok)) why <<- c(why, msg); isTRUE(ok) }
  slurm_ok <- !is.null(slurm) && grepl("^COMPLETED", slurm$state) && identical(sub(":.*", "", slurm$exit), "0"); chk(slurm_ok, "the Slurm task did not end COMPLETED with exit 0")
  done <- chk(kl1f_done(info), "the forecast record or its completed run record is missing")
  ida <- if (done) kl1f_id_a(info, fit) else list(ok = FALSE, reason = "no record")
  id_a <- chk(done && ida$ok && identical(as.character(info$rec$fit_ids$fit_id), fit$id), paste("identity (a) against the fit:", ida$reason))   # L2D-S6 change
  map_ok <- chk(done && !is.null(info$rec$map) && !is.null(fit_rec$map) && identical(info$rec$map[, c("k", "mean")], fit_rec$map[, c("k", "mean")]), "the forecast record's map[, c(k, mean)] is not identical to the fit record's")
# L2D-A4o change (begin; replaces lines 125-125 of the original)
  rule_ok <- if (is.null(variant) || identical(variant, "L2d-U1")) NA else chk(identical(fit_rec$extra$l2d$outside_rule, "continue"), "the fit record's outside rule is not `continue` (U3, U4a, U4b)")
# L2D-A4o change (end)
  fi_ok <- if (is.null(variant)) NA else chk(done && identical(info$rec$fit_info$levels, fit_rec$extra$l2d$levels) && identical(info$rec$fit_info$outside_rule, fit_rec$extra$l2d$outside_rule), "the forecast record's fit_info is not the fit record's fitted set and outside rule")   # L2D-S6 change
# L2D-A4o change: lines 127-127 of the original left out (the check of an export record)
  st <- if (done) unname(info$rec$status) else character(0)
  bad_status <- done && any(grepl("^(fit failed|fit has no map|engine error caught and recorded)", st))
  chk(!bad_status, "a horizon has a status that begins fit failed, fit has no map or engine error caught and recorded")
  id_b <- NA; id_c <- NA
  if (done && kl1f_done(k0)) {
    b <- kl2f_id_b(info$rec, k0$rec, row$dataset_id, kl2f_beta_row(row$arm, row$beta_own), info$parent_sha, k0$parent_sha, T_parent, T_done = T_done)   # L2D-FC fix1 (finding 2): the parent of T is compared only where T is a completed record
    cc <- kl1f_id_c(info$rec, k0$rec); id_b <- b$ok; id_c <- cc$ok
    chk(!isFALSE(id_b), paste("check (b):", b$reason)); chk(!isFALSE(id_c), paste("check (c):", cc$reason))
  } else chk(FALSE, "K0 is not a completed record")
  data.frame(dataset_id = row$dataset_id, group = row$group, rate_id = row$rate_id, arm = row$arm, slurm_state = slurm$state %||% NA_character_, slurm_exit = slurm$exit %||% NA_character_,
             record_status = info$status, id_a = id_a, map_identical = map_ok, bad_status = bad_status, id_b = id_b, id_c = id_c, fit_info_ok = fi_ok, rule_ok = rule_ok, node = info$node, pass = !length(why), reason = paste(why, collapse = "; "), stringsAsFactors = FALSE)   # L2D-S6 change
}

# ---- reading what the classification and the tables need (guarded) ----------------------------------------------------------------------------

# L2D-A4o change (begin; replaces lines 143-152 of the original)
kl2f_sc_args <- function(a) {
  opt <- function(k, d = NULL) if (k %in% a) a[match(k, a) + 1L] else d
  list(l2d = opt("--l2d-root"), run2 = opt("--run2-root"), out = opt("--out"), tasks = opt("--tasks"), states = opt("--states"), jobs = opt("--jobs"), s6 = opt("--s6-root"), node_kinds = opt("--node-kinds"))
}
# L2D-A4o change (end)
kl2f_sc_say <- function(...) cat(sprintf(...), "\n", sep = "")
kl2f_abs <- function(f, study) if (is.null(f)) NULL else if (grepl("^/", f)) f else file.path(study, f)
kl2f_read_sacct <- function(states, jobs) {
  kn_run2_assert_guard()
  s <- kn_run2_read_sacct(readLines(states, warn = FALSE))
  j <- utils::read.delim(jobs, header = FALSE, stringsAsFactors = FALSE, colClasses = c("character", "integer", "integer"), col.names = c("job", "offset", "order"))
  list(sacct = s, jobs = j)
}
# L2D-A4o change (begin; replaces lines 161-272 of the original)
kl2f_sc_write <- function(x, f) { kn_run2_write_tsv(x, f); invisible(f) }
kl2f_message_of <- function(info) if (kl1f_done(info)) kn_run2_record_value(info$run, "message") else NA_character_
# ---- the records (lines 76-104 of R/kn_l2d_s6_fc_units_Ver4.R; kl2f_fit_info takes the method) ----
kl2f_rv <- function(run, item) if (is.null(run)) NA_character_ else kn_run2_record_value(run, item)
# One forecast record as the scripts read it: list(rec, status, result_sha, sha_now, parent_sha, node, forecast_id, run, file). `status` is NA unless the run record is completed;
# a result without a completed run record is not a record (rec NULL). A completed record whose file differs from its run record's sha256 is a defect.
kl2f_info <- function(root, method, rate_id, fc_id) {
  kn_run2_assert_guard()
  f <- kn_run2_out_file(root, list(kind = "forecast", method = method, rate_id = rate_id, row_id = fc_id))
  info <- list(rec = NULL, status = NA_character_, result_sha = NA_character_, sha_now = NA_character_, parent_sha = NA_character_, node = NA_character_, forecast_id = fc_id, run = NULL, file = f)
  if (!file.exists(f)) return(info)
  rf <- paste0(f, ".run.tsv")
  if (file.exists(rf)) {
    run <- kn_run2_read_record(rf); info$run <- run
    info$status <- kl2f_rv(run, "status"); info$result_sha <- kl2f_rv(run, "result_sha256"); info$parent_sha <- kl2f_rv(run, "cmp:input_sha256:dataset"); info$node <- kl2f_rv(run, "node")
  }
  info$sha_now <- kn_run2_sha256(f)
  if (!is.na(info$status)) {
    if (!identical(info$sha_now, info$result_sha)) kl2f_defect(sprintf("the forecast record %s differs from its run record's sha256", basename(f)))
    info$rec <- readRDS(f)
  }
  info
}
# A fit as identity (a) needs it: the file's sha256 now and the run record's: list(id, sha_now, result_sha, status). The fit record itself is not opened.
kl2f_fit_info <- function(root, rate_id, fit_id, method = "karst") {
  kn_run2_assert_guard()
  f <- kn_run2_out_file(root, list(kind = "fit", method = method, rate_id = rate_id, row_id = fit_id))
  rf <- paste0(f, ".run.tsv")
  run <- if (file.exists(rf)) kn_run2_read_record(rf) else NULL
  list(id = fit_id, file = f, sha_now = if (file.exists(f)) kn_run2_sha256(f) else NA_character_, result_sha = kl2f_rv(run, "result_sha256"), status = kl2f_rv(run, "status"), run = run,
       completed = file.exists(f) && !is.null(run))
}
# The default member of a row: package E's forecast of the stored default KARST fit (amendment 6.3; FC 6).
kl2f_k0 <- function(run2, p) kl2f_info(run2, "karst", p$rate_id, kl2f_e_fc_id(p$dataset_id, p$arm, p$rate_id, "K0"))
kl2f_row_fit <- function(root, run2, p) kl2f_fit_info(kl2f_fit_root(p$fit_from, root, run2), p$rate_id, p$fit_ids, p$method)

# ---- the per-forecast checks (FC 6) ----------------------------------------------------------------------------------------------
# One row's checks. `info` the forecast record, `fit` its fit (kl2f_fit_info), `k0` the default forecast, `outside` the fit record's map_outside_Rd (NA where the record has none).
# outcome: checked, no_forecast (no completed record: the classification's row), no_default (no completed K0). id_b and id_c are NA where a member has no engine or no map (a recorded outcome).
kl2f_perfc_row <- function(p, info, fit, k0, outside = NA_integer_) {
  out <- data.frame(row_id = p$row_id, dataset_id = p$dataset_id, group = p$group, rate_id = p$rate_id, arm = p$arm, method = p$method, variant = p$variant, outcome = "checked",
                    id_a = NA, id_b = NA, id_c = NA, map_outside_Rd = as.integer(outside), reason = "", stringsAsFactors = FALSE)
  if (!kl1f_done(info)) { out$outcome <- "no_forecast"; return(out) }
  a <- kl1f_id_a(info, fit); out$id_a <- a$ok
  why <- if (a$ok) character(0) else a$reason
  if (!kl1f_done(k0)) out$outcome <- "no_default"
  else {
    b <- kl2f_id_b(info$rec, k0$rec, p$dataset_id, kl2f_beta_row(p$arm, p$beta_own), info$parent_sha, k0$parent_sha, NA_character_, T_done = FALSE)
    out$id_b <- b$ok; if (isFALSE(b$ok)) why <- c(why, b$reason)
    if (p$method == "karst") { cc <- kl1f_id_c(info$rec, k0$rec); out$id_c <- cc$ok; if (isFALSE(cc$ok)) why <- c(why, cc$reason) }
  }
  out$reason <- paste(why, collapse = "; ")
  out
}
# The stops of the per-forecast checks: s6 (another karyotype set than the default's, or a map outside R_d), s2 (identity (a) or (b) fails).
kl2f_perfc_stops <- function(x) list(s6 = sum(x$id_c %in% FALSE | (!is.na(x$map_outside_Rd) & x$map_outside_Rd > 0L)), s2 = sum(x$id_a %in% FALSE | x$id_b %in% FALSE))

kl2f_sc_perfc <- function(A, study, root, run2, out) {
  files <- file.path(out, KL2F$tables[c("first", "rest", KL2F$alfak_methods)])
  if (!all(file.exists(files[1:2]))) stop("the first and the rest forecast tables must both exist", call. = FALSE)
  tab <- do.call(rbind, lapply(files[file.exists(files)], kl2f_read_task_table))
  rows <- lapply(seq_len(nrow(tab)), function(i) {
    p <- tab[i, ]
    info <- kl2f_info(root, p$method, p$rate_id, p$row_id)
    fit <- kl2f_row_fit(root, run2, p)
    outside <- NA_integer_
    if (kl1f_done(info) && identical(fit$status, "ok")) {
      kn_run2_assert_guard()
      n <- readRDS(fit$file)$extra$map_outside_Rd
      if (!is.null(n)) outside <- as.integer(n)
    }
    kl2f_perfc_row(p, info, fit, kl2f_k0(run2, p), outside)
  })
  x <- do.call(rbind, rows)
  kl2f_sc_write(x, file.path(out, "l2d_a4o_fc_perfc.tsv"))
  st <- kl2f_perfc_stops(x)
  kl2f_sc_say("per-forecast checks: %d row(s); checked %d, without a completed forecast %d, without a completed default %d; (a) not evaluable or failed %d, (b) evaluated %d, (c) evaluated %d; fits without map_outside_Rd %d",
              nrow(x), sum(x$outcome == "checked"), sum(x$outcome == "no_forecast"), sum(x$outcome == "no_default"), sum(x$id_a %in% FALSE), sum(!is.na(x$id_b)), sum(!is.na(x$id_c)), sum(is.na(x$map_outside_Rd)))
  if (st$s6) kl2f_sc_say("STOP S-A4-6: %d row(s) have a map with other karyotypes than the default's or a karyotype outside R_d", st$s6)
  if (st$s2) kl2f_sc_say("STOP S-A4-2: %d row(s) fail identity (a) or check (b): %s", st$s2, paste(unique(x$reason[x$id_a %in% FALSE | x$id_b %in% FALSE]), collapse = " | "))
  invisible(if (st$s6 || st$s2) 1L else 0L)
}

# ---- the comparison of the pilot forecasts with stage 6's (amendment 2.10) --------------------------------------------------------
kl2f_compare_rows <- function(tab) tab[tab$variant %in% KL2F$compare_members, , drop = FALSE]
kl2f_new_info <- function(root, p, sub = "main") kl2f_info(if (sub == "rerun") file.path(root, "rerun") else root, "karst", p$rate_id, p$row_id)
kl2f_stored_info <- function(s6, p) kl2f_info(s6, "karst", p$rate_id, p$row_id)
# The second pass (after the one-more-run array wrote under <root>/rerun/) writes its tables under their own names: none is overwritten.
kl2f_pass_suffix <- function(root) if (dir.exists(file.path(root, "rerun", "forecasts"))) "_after_rerun" else ""

kl2f_sc_nodes <- function(A, study, root, run2, out) {
  tab <- kl2f_compare_rows(kl2f_read_task_table(file.path(out, KL2F$tables[["first"]])))
  x <- do.call(rbind, lapply(seq_len(nrow(tab)), function(i) {
    p <- tab[i, ]
    i3 <- list(new = kl2f_new_info(root, p), stored = kl2f_stored_info(A$s6, p), rerun = kl2f_new_info(root, p, "rerun"))
    data.frame(row_id = p$row_id, side = names(i3), node = vapply(i3, function(z) z$node, ""), stringsAsFactors = FALSE)
  }))
  x <- x[!is.na(x$node), , drop = FALSE]
  kl2f_sc_write(x, file.path(out, paste0("l2d_a4o_fc_compare_nodes", kl2f_pass_suffix(root), ".tsv")))
  kl2f_sc_say("nodes: %d row(s); records: new %d, stored %d, one-more-run %d", nrow(tab), sum(x$side == "new"), sum(x$side == "stored"), sum(x$side == "rerun"))
  invisible(0L)
}

# The outcome of one pair. `maps`: "identical", "within" (within 1e-8) or "differ". `new`, `old`, `rerun`: the record infos; `kind_of`: node name -> kind or NA (unknown).
# equal, equal_after_rerun and maps_within_not_compared pass; no_stored_record is counted; rerun_pending waits for one more run on the stored kind; every other outcome fails.
kl2f_compare_one <- function(new, old, rerun, maps, kind_of) {
  r <- function(outcome, differ = "", new_kind = NA_character_, old_kind = NA_character_) list(outcome = outcome, differ = differ, new_kind = new_kind, old_kind = old_kind)
  if (!kl1f_done(old)) return(r("no_stored_record"))
  if (!kl1f_done(new)) return(r("new_record_missing"))
  if (identical(maps, "differ")) return(r("fit_maps_differ"))
  if (identical(maps, "within")) return(r("maps_within_not_compared"))
  items <- function(x, y) setdiff(kl1f_item_r(x$rec, y$rec)$differ, "fit_ids")
  d <- items(new, old)
  if (!length(d)) return(r("equal"))
  kn <- kind_of(new$node); ko <- kind_of(old$node); d1 <- paste(d, collapse = ",")
  if (is.na(kn) || is.na(ko)) return(r("differ_unknown_kind", d1, kn, ko))
  if (identical(kn, ko)) return(r("differ_same_kind", d1, kn, ko))
  if (!kl1f_done(rerun) || !identical(kind_of(rerun$node), ko)) return(r("rerun_pending", d1, kn, ko))
  d2 <- items(rerun, old)
  if (!length(d2)) r("equal_after_rerun", d1, kn, ko) else r("rerun_differs", paste(d2, collapse = ","), kn, ko)
}
kl2f_compare_verdict <- function(outcome) {
  pass <- outcome %in% c("equal", "equal_after_rerun", "maps_within_not_compared", "no_stored_record")
  pending <- outcome == "rerun_pending"
  list(fail = sum(!pass & !pending), pending = sum(pending), compared = sum(outcome %in% c("equal", "equal_after_rerun")))
}
# The two fit records' maps: identical(), or the same rows, columns and texts with numbers within 1e-8, or different.
kl2f_maps_of <- function(a, b) {
  if (identical(a, b)) return("identical")
  if (!is.data.frame(a) || !is.data.frame(b) || !identical(dim(a), dim(b)) || !identical(names(a), names(b))) return("differ")
  for (cn in names(a)) {
    x <- a[[cn]]; y <- b[[cn]]
    if (is.numeric(x) && is.numeric(y)) { if (!identical(is.na(x), is.na(y)) || any(abs(x - y) > 1e-8, na.rm = TRUE)) return("differ") }
    else if (!identical(as.character(x), as.character(y))) return("differ")
  }
  "within"
}

kl2f_sc_compare <- function(A, study, root, run2, out) {
  if (is.null(A$node_kinds)) stop("--node-kinds is required (hpc/l2d_form_nodekinds.sh on the file of mode nodes)", call. = FALSE)
  kinds <- kl2f_read_plain_tsv(A$node_kinds)
  kind_of <- function(n) { k <- kinds$kind[match(n, kinds$node)]; if (length(k) != 1L || is.na(k) || identical(k, "unknown")) NA_character_ else k }
  tab <- kl2f_compare_rows(kl2f_read_task_table(file.path(out, KL2F$tables[["first"]])))
  rows <- lapply(seq_len(nrow(tab)), function(i) {
    p <- tab[i, ]
    new <- kl2f_new_info(root, p); old <- kl2f_stored_info(A$s6, p); rerun <- kl2f_new_info(root, p, "rerun")
    nf <- kl2f_fit_info(root, p$rate_id, p$fit_ids); of <- kl2f_fit_info(A$s6, p$rate_id, p$fit_ids)
    kn_run2_assert_guard()
    maps <- if (isTRUE(nf$completed) && isTRUE(of$completed)) kl2f_maps_of(readRDS(nf$file)$map, readRDS(of$file)$map) else "differ"
    v <- kl2f_compare_one(new, old, rerun, maps, kind_of)
    data.frame(row_id = p$row_id, dataset_id = p$dataset_id, group = p$group, rate_id = p$rate_id, arm = p$arm, variant = p$variant, maps = maps, outcome = v$outcome, differ = v$differ,
               new_node = new$node, old_node = old$node, new_kind = v$new_kind, old_kind = v$old_kind, stringsAsFactors = FALSE)
  })
  x <- do.call(rbind, rows)
  kl2f_sc_write(x, file.path(out, paste0("l2d_a4o_fc_compare", kl2f_pass_suffix(root), ".tsv")))
  kl2f_sc_write(x[x$outcome == "rerun_pending", c("row_id", "old_node", "old_kind"), drop = FALSE], file.path(out, paste0("l2d_a4o_fc_rerun_rows", kl2f_pass_suffix(root), ".tsv")))
  tb <- table(x$outcome); vd <- kl2f_compare_verdict(x$outcome)
  kl2f_sc_say("comparison with stage 6: %d row(s): %s", nrow(x), paste(names(tb), as.integer(tb), sep = " ", collapse = ", "))
  if (vd$pending) kl2f_sc_say("PENDING: %d row(s) differ between two kinds of node: one more run on the stored kind (make_tasks rerun; l2d_a4o_fc_rerun_rows.tsv names the kind)", vd$pending)
  if (vd$fail) kl2f_sc_say("STOP S-A4-2: %d forecast(s) do not match stage 6's (fields: %s)", vd$fail, paste(unique(x$differ[x$outcome %in% c("differ_same_kind", "differ_unknown_kind", "rerun_differs")]), collapse = " | "))
  if (!vd$compared && !vd$pending && !vd$fail) kl2f_sc_say("STOP S-A4-2: no forecast was compared with stage 6's")
  invisible(if (vd$fail || vd$pending || !vd$compared) 1L else 0L)
}
# L2D-A4o change (end)
# L2D-S6 change (begin; replaces lines 223-247 of the original: the probe of the three forms and of the export records)
# The probe (U 15.2, 15.3; kind probe for the fc table, xbprobe for the xb table): each row's own variant, its fit under `root` (a stored fit, or the record the export task wrote), K0 and T under package E's folder.
# L2D-A4o change (begin; replaces lines 275-276 of the original)
kl2f_sc_probe <- function(A, study, root, run2, out, kind = "probe") {
  tab <- kl2f_read_task_table(A$tasks %||% file.path(out, KL2F$tables[[kind]]))
# L2D-A4o change (end)
  if (is.null(A$states) || is.null(A$jobs)) stop("probe needs --states and --jobs (the Slurm evidence of the probe's tasks)", call. = FALSE)   # L2D-A4o change
  sj <- kl2f_read_sacct(kl2f_abs(A$states, study), kl2f_abs(A$jobs, study))
  j <- merge(sj$sacct, sj$jobs, by = "job"); j$task <- j$index + j$offset; j <- j[order(j$order, j$job), , drop = FALSE]; last <- j[!duplicated(j$task, fromLast = TRUE), , drop = FALSE]
  ns_before <- loadedNamespaces()
  rows <- lapply(seq_len(nrow(tab)), function(i) {
    p <- tab[i, ]; rate <- p$rate_id; d <- p$dataset_id; a <- p$arm
    fv <- KL2F$fit_variant_of[[p$variant]]
    info <- kl2f_info(root, "karst", rate, kl2f_fc_id(d, a, rate, p$variant))
    fit <- kl2f_fit_info(root, rate, kl2f_fit_id(d, a, rate, fv))
    kn_run2_assert_guard()
    fit_rec <- if (isTRUE(fit$completed)) readRDS(fit$file) else NULL                      # the fit (or export) record with its state: opened under lib_l2d_form3, as the fit side does
    k0 <- kl2f_info(run2, "karst", rate, kl2f_e_fc_id(d, a, rate, "K0"))
    tt <- kl2f_info(run2, "ref_true_landscape", rate, kl2f_e_fc_id(d, a, rate, "T"))
    m <- match(p$task, last$task)
    kl2f_probe_row(p, info, fit, fit_rec, k0, if (is.na(m)) NULL else list(state = last$state[m], exit = last$exit[m]), tt$parent_sha, T_done = kl1f_done(tt), variant = fv)
  })
  x <- do.call(rbind, rows)
  kl2f_sc_write(x, file.path(out, sprintf("l2d_a4o_fc_%s.tsv", kind)))   # L2D-A4o change
  added <- setdiff(loadedNamespaces(), ns_before)
  kl2f_sc_say("%s: %d row(s), %d pass; namespaces loaded by reading the fit records: %s", kind, nrow(x), sum(x$pass), if (length(added)) paste(added, collapse = ", ") else "none")
  if ("karst" %in% loadedNamespaces()) kl2f_sc_say("a karst namespace is loaded, from %s", dirname(system.file(package = "karst")))
  if (any(!x$pass)) { kl2f_sc_say("STOP %s: %d %s row(s) do not pass: %s", if (any(x$id_c %in% FALSE)) "S-A4-6" else "S-A4-2", sum(!x$pass), kind, paste(unique(x$reason[!x$pass]), collapse = " | ")); return(invisible(1L)) }   # L2D-A4o change
  invisible(0L)
}
# L2D-S6 change (end)
# L2D-A4o change (begin; replaces lines 302-532 of the original)
kl2f_sc_classify <- function(A, study, root, run2, out) {
  if (is.null(A$tasks) || is.null(A$states) || is.null(A$jobs)) stop("classify needs --tasks, --states and --jobs", call. = FALSE)
  kind <- names(KL2F$tables)[match(basename(A$tasks), KL2F$tables)]
  if (is.na(kind)) stop("--tasks must be one of the forecast tables of this step", call. = FALSE)
  tab <- kl2f_read_task_table(A$tasks)
  wroot <- if (kind == "rerun") file.path(root, "rerun") else root
  sj <- kl2f_read_sacct(kl2f_abs(A$states, study), kl2f_abs(A$jobs, study))
  files <- vapply(seq_len(nrow(tab)), function(i) kn_run2_out_file(wroot, tab[i, ]), "")
  state <- vapply(files, kn_run2_row_state, "")
  fits <- vapply(seq_len(nrow(tab)), function(i) kn_run2_out_file(kl2f_fit_root(tab$fit_from[i], root, run2), list(kind = "fit", method = tab$method[i], rate_id = tab$rate_id[i], row_id = tab$fit_ids[i])), "")
  input_missing <- !(file.exists(fits) & file.exists(paste0(fits, ".run.tsv")))
  cls <- kl2f_classify(tab, state, sj$sacct, sj$jobs, input_missing)
  tag <- sub("\\.tsv$", "", KL2F$tables[[kind]])
  stamp <- format(Sys.time(), "%Y%m%dT%H%M%S")
  nc <- cbind(tab[, c("task", "row_id", "dataset_id", "group", "rate_id", "arm", "method", "variant")], cls[, c("file_state", "class", "final", "tier", "next_tier", "last_state", "last_exit", "last_exit_code")])
  kl2f_sc_write(nc[!(cls$class %in% c("ok", "partial", "error")), , drop = FALSE], file.path(root, "failed", sprintf("%s__%s__fc_rows.tsv", tag, stamp)))
  um <- vapply(seq_len(nrow(tab)), function(i) kl2f_message_of(kl2f_info(wroot, tab$method[i], tab$rate_id[i], tab$row_id[i])), "")
  dm <- vapply(seq_len(nrow(tab)), function(i) kl2f_message_of(kl2f_k0(run2, tab[i, ])), "")
  cc <- kl2f_class_counts(tab, cls, kind); cc$n <- as.integer(cc$n)
  sh <- kl2f_shares(kind, tab, cls, um, dm)
  kl2f_sc_write(cc, file.path(out, sprintf("l2d_a4o_fc_classes__%s__%s.tsv", tag, stamp))); kl2f_sc_write(sh, file.path(out, sprintf("l2d_a4o_fc_shares__%s__%s.tsv", tag, stamp)))
  tb <- table(cls$class)
  kl2f_sc_say("classification of %s (%d rows): %s", KL2F$tables[[kind]], nrow(tab), paste(names(tb), as.integer(tb), sep = " ", collapse = ", "))
  for (i in seq_len(nrow(sh))) kl2f_sc_say("  %s: %d planned, %d completed, %d final failures (%.4f), %d pending, engine errors %d of %d", sh$member[i], sh$n_planned[i], sh$n_completed[i], sh$n_final_failed[i], sh$final_share[i], sh$n_pending[i], sh$n_engine_error[i], sh$n_engine_den[i])
  pend <- sum(cls$class %in% KL2F$status_pending)
  if (pend) kl2f_sc_say("PENDING: %d row(s) are still oom, cancelled, active, input_missing or not_submitted: the classification is not final", pend)
  if (any(sh$stop_S_A4_6)) kl2f_sc_say("STOP S-A4-6: %s (final failures or engine errors above 5%%, or a guard refusal)", paste(sh$member[sh$stop_S_A4_6], collapse = ", "))
  invisible(if (any(sh$stop_S_A4_6) || pend) 1L else 0L)
}

kl2f_sc_main <- function(argv) {
  if (any(argv %in% c("--supersede", "--force"))) stop("refused: --supersede / --force is not an option here", call. = FALSE)
  if (nzchar(Sys.getenv("KN_SUPERSEDE"))) stop("refused: KN_SUPERSEDE is set; a label is never overwritten", call. = FALSE)
  study <- Sys.getenv("KN_STUDY")
  mode <- argv[1L]
  if (is.na(mode) || !(mode %in% c("probe", "perfc", "nodes", "compare", "classify"))) stop("usage: kn_l2d_a4o_fc_checks.R probe|perfc|nodes|compare|classify ...", call. = FALSE)
  A <- kl2f_sc_args(argv)
  if (is.null(A$l2d)) stop("--l2d-root is required", call. = FALSE)
  if (!kl2f_label_ok(basename(sub("/+$", "", A$l2d)))) stop(sprintf("refused: the results folder %s is not a label folder of stage 1 of amendment 4 (l2d_a4own_<date>)", A$l2d), call. = FALSE)
  root <- kl2f_abs(A$l2d, study); out <- kl2f_abs(A$out, study) %||% file.path(root, "tables")
  run2 <- kl2f_abs(A$run2, study) %||% Sys.getenv("KN_RUN2_OUT", file.path(KN_OUT, "run2"))
  if (startsWith(kl1f_norm(root), paste0(kl1f_norm(run2), "/"))) stop("the label folder must not lie below package E's run2 folder", call. = FALSE)
  if (mode %in% c("nodes", "compare")) {
    if (is.null(A$s6) || !identical(basename(sub("/+$", "", A$s6)), KL2F$s6_label)) stop(sprintf("refused: --s6-root is required and is the folder %s", KL2F$s6_label), call. = FALSE)
    A$s6 <- kl2f_abs(sub("/+$", "", A$s6), study)
  }
  A$tasks <- kl2f_abs(A$tasks, study)
  kn_run2_assert_guard()
  switch(mode, probe = kl2f_sc_probe(A, study, root, run2, out), perfc = kl2f_sc_perfc(A, study, root, run2, out), nodes = kl2f_sc_nodes(A, study, root, run2, out),
         compare = kl2f_sc_compare(A, study, root, run2, out), classify = kl2f_sc_classify(A, study, root, run2, out))
}
# L2D-A4o change (end)
# L2D-A4o change (begin; replaces lines 533-555 of the original)
local({
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  if (!is.na(this) && identical(basename(this), "kn_l2d_a4o_fc_checks.R")) {
    Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
    source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) kn_guard first
    suppressPackageStartupMessages(library(digest))                                   # (2) packages and sources
    if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
    for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_e2_lib.R", "kn_l2d_a4o_fc_lib.R", "kn_l2d_a4o_fc_make_tasks.R"))
      source(file.path(Sys.getenv("KN_STUDY"), "R", f))
    argv <- commandArgs(trailingOnly = TRUE)
    kn_guard_install(sealed = file.path(Sys.getenv("KN_STUDY"), "isolation", "SEALED.tsv"), allowed = KN_ALLOWED, strict = TRUE)
    kn_split_guard_start()                                                             # (3) the guard, LAST
    if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)
    st <- tryCatch(kl2f_sc_main(argv), error = function(e) e)
    if (inherits(st, "error")) {
      code <- if (inherits(st, c("kn_sealed_split_read", "kn_sealed_read", "kn_outside_allowed_read"))) KR2$exit_guard else 1L
      message("kn_l2d_a4o_fc_checks: ", if (code == KR2$exit_guard) "GUARD REFUSAL (stop rule of PLAN 13): " else "", conditionMessage(st))
      quit(status = code)
    }
    quit(status = st)
  }
})
# L2D-A4o change (end)
