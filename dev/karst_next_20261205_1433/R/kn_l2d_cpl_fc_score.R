# L2D_C.F3 (begin; replaces lines 1-34 of the original; header)
# kn_l2d_cpl_fc_score.R -- presence, the checks R1, R2 and S, the probe, the classification, the tables and the comparison of stage C's forecasts (step C.F3; design/D2d_COUPLING_FC_r4.md (sha256 729bae6a1673bcb300721c178d30c513ff9a2138d58ac6e8a445994955907ac2) 5, 6, 7).
# A MARKED COPY of R/kn_l2d_s6_fc_score_Ver4.R (stage 6's, sha256 f793da0942b974cf84d78a1ceef818f5f39218d9f14935ec5a2750802746ee52, the version in code_set_s6_v6.txt). Every change is marked `L2D_C.F3`; every other line is the original's.
#   Rscript R/kn_l2d_cpl_fc_score.R --presence --l2d-root DIR --source-table T --s1-dir DIR [--run2-root DIR] [--out DIR]
#   Rscript R/kn_l2d_cpl_fc_score.R --checks   --l2d-root DIR [--tasks CHECK_TABLE] [--run2-root DIR] [--out DIR] [--node-kinds FILE]
#   Rscript R/kn_l2d_cpl_fc_score.R --probe    --l2d-root DIR --tasks PROBE_TABLE --states FILE --jobs FILE [--run2-root DIR] [--out DIR]     (R_LIBS = lib_l2d_form3: it opens the fit records)
#   Rscript R/kn_l2d_cpl_fc_score.R --classify TABLE_KIND --l2d-root DIR --tasks TABLE --states FILE --jobs FILE [--run2-root DIR] [--out DIR]     (TABLE_KIND check, ref_first, ref_main, probe, fc_first, fc_first_u4, fc_main or fc_main_u4)
#   Rscript R/kn_l2d_cpl_fc_score.R --tables   --l2d-root DIR --units-table T --score-label S --units-tag TAG [--classes-file F] [--rows-dir D] [--failed-share-file F] [--checks-file F] [--stop-file F] [--kept-file F] [--set-axis-file F] [--run2-root DIR]
#   Rscript R/kn_l2d_cpl_fc_score.R --compare DIR_A DIR_B
# All paths are relative to KN_STUDY or absolute inside it; the output folders are fresh and hold no sealed id. No mode runs an engine. A label is never overwritten (a score label folder that has its tables is refused).   # L2D_C.F3
#   --presence  for the stored data sets of the check set (bg-MG and chr on the patchy background, lit2): K0 present, completed, its status, identity (a) and its reason; T and the target record present, in both arms. Writes l2d_cpl_fc_presence.tsv (stays on RED).
#   --checks    R1: the forecast of the stored default fit made again (F-L2d-K0, under <label>/fc_check) against package E's K0 on the eleven fields; R2: the reference T made again with the patched landscape code against package E's T (the ten
#               fields without fit_ids) and every field of the target record, identical(); S: our unit measures on these records against package E's stored scores (the tolerance set of the study). A difference on the processor of another kind is
#               the node rule of note 6: written down, not hidden. One difference that is not passed is exit 1 (stop S-CF).
#   --probe     the F-L2d-<F> path run before its array: the Slurm task COMPLETED with exit 0, the record and its run record, identity (a) against the fit, the map equal to the fit record's, the fit_info the task copied equal to the fit
#               record's, no horizon with `fit failed`, `fit has no map` or `engine error caught and recorded`, checks (b) and (c) against the default F-L2d-U0 and (b) against T. One row that does not pass is exit 1 (stop S-CF). The probe is exempt from the U4 mode gate.
#   --classify  (note 5.3) the classification of the rows of one forecast table by the runner library's own functions. Writes <label>/failed/<table>__<tag>__fc_rows.tsv and merges the counts into l2d_cpl_fc_classes.tsv and the triggers of the standing stop into l2d_cpl_fc_failed_share.tsv.
#   --tables    (notes 5.1 to 5.8) every unit record, the classes, the cells, row F per form and level, the headroom per level, the common margin, both trends, the numbers of 5.6, the position, the rank correlation and the counts; written under <label>/fc_score/<score label>/.
#   --compare   two score folders: the mirrored summaries equal within 1e-9 * max(1, |value|), every word, row and count identical.   # L2D_C.F3
# Setup order of rule 1 (PLAN_Ver5 5): kn_boot_guard first, packages and sources, kn_split_guard_start() LAST; kn_run2_assert_guard() before every read. Every scoring job (--tables) compares today's sha256 of the files it sources with <label>/protocol_fc_sha256.txt at its start (note 6).
# L2D_C.F3 (end)

# ---- presence (N 9.3) ------------------------------------------------------------------------------------------------------------

# L2D_C.F3 (begin; replaces lines 38-59 of the original; the presence row of the check set)
# One presence row of the check set. `k0`, `tt`: record infos (kl2f_info; NULL fields when absent); `fit`: the stored default fit (kl2f_fit_info); `target_exists`: the target record's file exists.
kl2f_presence_row <- function(p, k0, fit, tt, target_exists) {
  ida <- kl1f_id_a(k0, list(id = fit$id, sha_now = fit$sha_now, result_sha = fit$result_sha))   # L2D_C.F3
  done <- kl1f_done(k0)   # L2D_C.F3
  data.frame(dataset_id = p$dataset_id, base_id = as.character(p$base_seed), group = p$group, generator = p$generator, rate_id = p$rate_id, arm = p$arm,
             k0_present = file.exists(k0$file), k0_completed = done, k0_status = k0$status, k0_id_a = if (done) ida$ok else NA, k0_id_a_reason = ida$reason,   # L2D_C.F3
             k0_ok = done && isTRUE(ida$ok), eligible_repro = done && isTRUE(ida$ok) && k0$status %in% c("ok", "partial"),   # L2D_C.F3
             t_completed = kl1f_done(tt), target_present = target_exists, node_k0 = k0$node, stringsAsFactors = FALSE)
}   # L2D_C.F3
# L2D_C.F3 (end)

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
# Trigger 4 of S-4d (N 9.7): among the F-L2d-U2 rows whose default member has no horizon with the outcome `engine error caught and recorded`, the share that has one.
kl2f_trigger4 <- function(u2_message, default_message) {
  e <- function(m) !is.na(m) & grepl("engine error caught and recorded", m, fixed = TRUE)
  has_def <- !is.na(default_message)
  den <- has_def & !e(default_message) & !is.na(u2_message)
  list(n_den = sum(den), n_num = sum(den & e(u2_message)), share = if (sum(den)) sum(den & e(u2_message)) / sum(den) else NA_real_)
}
# The four triggers of stop S-6d for one table: `cls` the classes, `rows` the task rows; trigger 4 only when `t4` is given. Returns a data frame.   # L2D-S6 change
kl2f_s4d_triggers <- function(table, rows, cls, t4 = NULL) {
  sub <- cls$class != "not_submitted"
  one <- function(trigger, text, value, bound, n, den, holds) data.frame(table = table, trigger = trigger, description = text, value = value, bound = bound, n = n, n_den = den, holds = holds, stringsAsFactors = FALSE)
  var <- unique(rows$variant)
  rbind(
    one(1L, "rows of class guard_refusal", sum(cls$class == "guard_refusal"), 0, sum(cls$class == "guard_refusal"), nrow(cls), sum(cls$class == "guard_refusal") > 0),
    one(2L, "rows of class failed_crash whose last exit code is 1", sum(cls$class == "failed_crash" & cls$last_exit_code %in% 1L), 0, sum(cls$class == "failed_crash" & cls$last_exit_code %in% 1L), nrow(cls),
        any(cls$class == "failed_crash" & cls$last_exit_code %in% 1L)),
    one(3L, sprintf("share of final failures among the submitted %s rows", paste(var, collapse = ",")), if (sum(sub)) sum(cls$final & sub) / sum(sub) else NA_real_, KL2F$s6d_share, sum(cls$final & sub), sum(sub),   # L2D-S6 change
        isTRUE(sum(sub) > 0 && sum(cls$final & sub) / sum(sub) > KL2F$s6d_share)),   # L2D-S6 change
    if (is.null(t4)) one(4L, "share of the table's forecast rows with an engine error recorded, among those whose default member has none (not evaluated for this table)", NA_real_, KL2F$s6d_share, NA_integer_, NA_integer_, NA)   # L2D-S6 change
    else one(4L, "share of the table's forecast rows with an engine error recorded, among those whose default member has none", t4$share, KL2F$s6d_share, t4$n_num, t4$n_den, isTRUE(t4$share > KL2F$s6d_share)))   # L2D-S6 change
}

# ---- the probe (N 9.3) ----------------------------------------------------------------------------------------------------------------

# L2D_C.F3 (begin; replaces lines 116-139 of the original; the probe row of stage C)
# One probe row (note 6): the path that a stage-C fit takes. `info`: the forecast record of the row; `fit`: the fit of the row's variant (kl2f_fit_info); `fit_rec`: the fit record (opened under lib_l2d_form3); `dflt`: the default
# F-L2d-U0 record's info (checks (b) and (c) are made against it); `slurm`: list(state, exit) or NULL; `T_info`: the record info of T. Returns a one-row data frame; `pass` is TRUE only when every item holds.
kl2f_probe_row <- function(row, info, fit, fit_rec, dflt, slurm, T_info) {
  why <- character(0); chk <- function(ok, msg) { if (!isTRUE(ok)) why <<- c(why, msg); isTRUE(ok) }   # L2D_C.F3
  slurm_ok <- !is.null(slurm) && grepl("^COMPLETED", slurm$state) && identical(sub(":.*", "", slurm$exit), "0"); chk(slurm_ok, "the Slurm task did not end COMPLETED with exit 0")   # L2D_C.F3
  done <- chk(kl1f_done(info), "the forecast record or its completed run record is missing")   # L2D_C.F3
  ida <- if (done) kl1f_id_a(info, fit) else list(ok = FALSE, reason = "no record")   # L2D_C.F3
  id_a <- chk(done && ida$ok && identical(as.character(info$rec$fit_ids$fit_id), fit$id), paste("identity (a) against the fit:", ida$reason))
  map_ok <- chk(done && !is.null(info$rec$map) && !is.null(fit_rec$map) && identical(info$rec$map[, c("k", "mean")], fit_rec$map[, c("k", "mean")]), "the forecast record's map[, c(k, mean)] is not identical to the fit record's")   # L2D_C.F3
  has_rule <- !is.null(fit_rec$extra$l2d$outside_rule)
  rule_ok <- if (!has_rule) NA else chk(identical(fit_rec$extra$l2d$outside_rule, "continue"), "the fit record's outside rule is not continue (the rule of record)")
  fi_ok <- if (!has_rule) NA else chk(done && identical(info$rec$fit_info$levels, fit_rec$extra$l2d$levels) && identical(info$rec$fit_info$outside_rule, fit_rec$extra$l2d$outside_rule), "the forecast record's fit_info is not the fit record's fitted set and outside rule")
  st <- if (done) unname(info$rec$status) else character(0)   # L2D_C.F3
  bad_status <- done && any(grepl("^(fit failed|fit has no map|engine error caught and recorded)", st))   # L2D_C.F3
  chk(!bad_status, "a horizon has a status that begins fit failed, fit has no map or engine error caught and recorded")   # L2D_C.F3
  id_b <- NA; id_c <- NA   # L2D_C.F3
  if (done && !identical(row$variant, KL2F$default_member)) {
    if (kl1f_done(dflt)) {
      td <- kl1f_done(T_info)
      b <- kl2f_id_b(info$rec, dflt$rec, row$dataset_id, kl2f_beta_row("oracle", row$beta_own), info$parent_sha, dflt$parent_sha, T_info$parent_sha %||% NA_character_, T_done = td, Trec = if (td) T_info$rec else NULL, beta_own = row$beta_own)
      cc <- kl1f_id_c(info$rec, dflt$rec); id_b <- b$ok; id_c <- cc$ok
      chk(!isFALSE(id_b), paste("check (b):", b$reason)); chk(!isFALSE(id_c), paste("check (c):", cc$reason))
    } else chk(FALSE, "the default record F-L2d-U0 is not a completed record")
  }   # L2D_C.F3
  data.frame(dataset_id = row$dataset_id, group = row$group, rate_id = row$rate_id, arm = row$arm, variant = row$variant, slurm_state = slurm$state %||% NA_character_, slurm_exit = slurm$exit %||% NA_character_,
             record_status = info$status, id_a = id_a, map_identical = map_ok, bad_status = bad_status, id_b = id_b, id_c = id_c, fit_info_ok = fi_ok, rule_ok = rule_ok, node = info$node, pass = !length(why), reason = paste(why, collapse = "; "), stringsAsFactors = FALSE)
}   # L2D_C.F3
# L2D_C.F3 (end)

# ---- reading what the classification and the tables need (guarded) ----------------------------------------------------------------------------

# L2D_C.F3 (begin; replaces lines 143-152 of the original; the arguments)
# the arguments of the modes
kl2f_sc_args <- function(a) {   # L2D_C.F3
  opt <- function(k, d = NULL) if (k %in% a) a[match(k, a) + 1L] else d   # L2D_C.F3
  list(l2d = opt("--l2d-root"), run2 = opt("--run2-root"), out = opt("--out"), tasks = opt("--tasks"), states = opt("--states"), jobs = opt("--jobs"), source = opt("--source-table"), s1 = opt("--s1-dir"),
       units_table = opt("--units-table"), slabel = opt("--score-label"), units_tag = opt("--units-tag"), classes_file = opt("--classes-file"), rows_dir = opt("--rows-dir"), failed_share_file = opt("--failed-share-file"),
       checks_file = opt("--checks-file"), stop_file = opt("--stop-file"), kept_file = opt("--kept-file"), axis_file = opt("--set-axis-file"), node_kinds = opt("--node-kinds"))
}   # L2D_C.F3
# L2D_C.F3 (end)
kl2f_sc_say <- function(...) cat(sprintf(...), "\n", sep = "")
kl2f_abs <- function(f, study) if (is.null(f)) NULL else if (grepl("^/", f)) f else file.path(study, f)
kl2f_read_sacct <- function(states, jobs) {
  kn_run2_assert_guard()
  s <- kn_run2_read_sacct(readLines(states, warn = FALSE))
  j <- utils::read.delim(jobs, header = FALSE, stringsAsFactors = FALSE, colClasses = c("character", "integer", "integer"), col.names = c("job", "offset", "order"))
  list(sacct = s, jobs = j)
}
# L2D_C.F3 (begin; replaces lines 161-167 of the original; no cells file in stage C (note 3.4))
# L2D_C.F3 (end)
# L2D_C.F3 (begin; replaces lines 168-184 of the original; the rows files and the pending rows)
# A rows file (R/kn_l2d_cpl_fc_score.R --classify) is read only for the table its name and its rows say it belongs to.
kl2f_read_rows_file <- function(f, kind) {   # L2D_C.F3
  if (!startsWith(basename(f), paste0(sub("\\.tsv$", "", KL2F$tables[[kind]]), "__"))) kl2f_defect(sprintf("the rows file %s does not belong to the %s table (its name must begin %s__)", basename(f), kind, sub("\\.tsv$", "", KL2F$tables[[kind]])))   # L2D_C.F3
  kl2f_read_plain_tsv(f, c("dataset_id", "arm", "class", "variant"))
}   # L2D_C.F3
# The planned rows of a table that are neither completed (by their forecast files) nor classified input_missing or a final failure: pending, however the rows file lists them. One planned row is a (data set, arm, variant).   # L2D_C.F3
kl2f_pending <- function(tab, state, rows) {   # L2D_C.F3
  completed <- state %in% c("ok", "partial", "error")   # L2D_C.F3
  listed <- if (is.null(rows) || !nrow(rows)) rep(NA_character_, nrow(tab)) else rows$class[match(paste(tab$dataset_id, tab$arm, tab$variant), paste(rows$dataset_id, rows$arm, rows$variant))]   # L2D_C.F3
  settled <- completed | listed %in% c("input_missing", KL2F$status_final)   # L2D_C.F3
  tab[!settled, c("dataset_id", "arm", "variant"), drop = FALSE]   # L2D_C.F3
}   # L2D_C.F3
# L2D_C.F3 (end)
kl2f_message_of <- function(info) if (kl1f_done(info)) kn_run2_record_value(info$run, "message") else NA_character_
# L2D_C.F3 (begin; replaces lines 186-216 of the original; no -xb members and no package D scores in stage C)
# L2D_C.F3 (end)

# ---- the modes -------------------------------------------------------------------------------------------------------------------------------

# L2D_C.F3 (begin; replaces lines 220-252 of the original; presence of the check set)
kl2f_sc_presence <- function(A, study, root, run2, out) {   # L2D_C.F3
  if (is.null(A$source) || is.null(A$s1)) stop("--presence needs --source-table and --s1-dir", call. = FALSE)
  src <- kl2f_read_task_table(kl2f_abs(A$source, study)); frame1 <- kl2f_read_frame(kl2f_abs(A$s1, study))
  d <- src[!duplicated(src$dataset_id), , drop = FALSE]
  d$group <- frame1$group[match(d$dataset_id, frame1$dataset_id)]
  d <- d[d$rate_id == KL2F$rate & d$group %in% KL2F$check_groups & (d$group != "chr" | .kl2f_patchy(d$condition_id)), , drop = FALSE]
  rows <- list()   # L2D_C.F3
  for (i in seq_len(nrow(d))) for (a in c("oracle", "default")) {
    p <- d[i, , drop = FALSE]; p$arm <- a; rate <- p$rate_id; ds <- p$dataset_id
    k0 <- kl2f_info(run2, "karst", rate, kl2f_e_fc_id(ds, a, rate, "K0"))
    fit <- kl2f_fit_info(run2, rate, kl2f_fit_id(ds, a, rate, "default"))
    tt <- kl2f_info(run2, "ref_true_landscape", rate, kl2f_e_fc_id(ds, a, rate, "T"))
    kn_run2_assert_guard()   # L2D_C.F3
    rows[[length(rows) + 1L]] <- kl2f_presence_row(p, k0, fit, tt, file.exists(kl2f_target_file(run2, rate, ds)))
  }   # L2D_C.F3
  if (!length(rows)) kl2f_defect("no stored data set of the check set (bg-MG, chr on the patchy background, lit2) is in the source table", "S-CF")
  pres <- do.call(rbind, rows)   # L2D_C.F3
  kl2f_sc_write(pres, file.path(out, "l2d_cpl_fc_presence.tsv"))
  kl2f_sc_say("presence: %d (data set, arm) rows; K0 ok (completed and identity (a)) %d, eligible for R1 %d; T completed %d", nrow(pres), sum(pres$k0_ok), sum(pres$eligible_repro), sum(pres$t_completed))
  invisible(0L)   # L2D_C.F3
}   # L2D_C.F3
# L2D_C.F3 (end)
kl2f_sc_write <- function(x, f) { kn_run2_write_tsv(x, f); invisible(f) }

# L2D_C.F3 (begin; replaces lines 255-271 of the original; the checks R1, R2 and S)
# The checks R1, R2 and S of note 6 on the stored data sets of the check table. R1: the forecast of the stored default fit made again (F-L2d-K0, under <label>/fc_check) against package E's K0 on the eleven fields of
# kl1f_item_r. R2: T made again with the patched landscape code against package E's T on the same fields without fit_ids, and every field of the target record, identical(). S: our unit measures on these records against package E's
# stored scores, under the tolerance set of the study. The node rule: a difference between two nodes of one kind is a stop; between two kinds the row must be done again on the stored side's kind (open, not passed).
kl2f_sc_checks <- function(A, study, root, run2, out) {
  tab <- kl2f_read_task_table(A$tasks %||% file.path(out, KL2F$tables[["check"]]))
  croot <- file.path(root, "fc_check")
  kinds <- if (!is.null(A$node_kinds)) kl2f_read_plain_tsv(kl2f_abs(A$node_kinds, study), c("node", "kind")) else NULL
  kind_of <- function(n) { if (is.null(kinds) || is.na(n)) return(NA_character_); k <- kinds$kind[kinds$node == n]; if (length(k)) k[1L] else NA_character_ }
  verdict <- function(same, n_new, n_old) {
    if (isTRUE(same)) return("identical")
    kn <- kind_of(n_new); ko <- kind_of(n_old)
    if (is.na(kn) || is.na(ko)) "STOP: the kind of a node cannot be found" else if (identical(kn, ko)) "STOP: the same kind of node and a difference" else "OPEN: do the row again on the stored side's kind (fc_check)"
  }   # L2D_C.F3
  rows <- list(); add <- function(item, d, a, same, differ, n_new, n_old) rows[[length(rows) + 1L]] <<- data.frame(item = item, dataset_id = d, arm = a, pass = isTRUE(same), verdict = verdict(same, n_new, n_old),
                                                                                                         differ = paste(differ, collapse = ","), node_new = n_new, node_old = n_old, kind_new = kind_of(n_new), kind_old = kind_of(n_old), stringsAsFactors = FALSE)
  for (i in seq_len(nrow(tab))) {
    p <- tab[i, ]; rate <- p$rate_id; d <- p$dataset_id; a <- p$arm   # L2D_C.F3
    if (p$method == "karst") {
      ours <- kl2f_info(croot, "karst", rate, kl2f_fc_id(d, a, rate, KL2F$k0_member)); old <- kl2f_info(run2, "karst", rate, kl2f_e_fc_id(d, a, rate, "K0"))
      r <- if (kl1f_done(ours) && kl1f_done(old)) kl1f_item_r(ours$rec, old$rec) else list(ok = FALSE, differ = "a record is missing or not completed")
      add("R1", d, a, r$ok, r$differ, ours$node, old$node)
      member <- "K0"
    } else {
      ours <- kl2f_info(croot, "ref_true_landscape", rate, kn_run2_fc_id(d, "ref_true_landscape", "both", "none")); old <- kl2f_info(run2, "ref_true_landscape", rate, kl2f_e_fc_id(d, a, rate, "T"))
      r <- if (kl1f_done(ours) && kl1f_done(old)) { f <- ours$rec; k <- old$rec; f$fit_ids <- NULL; k$fit_ids <- NULL; kl1f_item_r(f, k) } else list(ok = FALSE, differ = "a record is missing or not completed")
      tf <- kl2f_target_file(croot, rate, d); tk <- kl2f_target_file(run2, rate, d)
      kn_run2_assert_guard()
      tg_same <- file.exists(tf) && file.exists(tk) && identical(readRDS(tf), readRDS(tk))
      add("R2", d, "both", r$ok && tg_same, c(r$differ, if (!tg_same) "target record"), ours$node, old$node)
      member <- "T"
    }   # L2D_C.F3
    # S: our unit measures on our record against the stored target, compared with package E's stored score of the same member
    tk <- kl2f_target_file(run2, rate, d); kn_run2_assert_guard()
    if (kl1f_done(ours) && kl1f_done(old) && file.exists(tk)) {
      target <- readRDS(tk); th <- ke4_target_horizons(target)
      st <- kl2f_read_stored(run2, member, rate, old$forecast_id)
      if (!is.null(st$units)) {
        s <- kl1f_item_s(kl2f_units_of(ours$rec, target, th$scored), st$units)
        add("S", d, if (member == "T") "both" else a, s$n_compared > 0L && s$n_equal == s$n_compared, if (s$n_equal < s$n_compared) "unit measures" else character(0), ours$node, old$node)
      } else add("S", d, a, FALSE, "no stored score record", ours$node, old$node)
    } else add("S", d, a, FALSE, "a record or the target is missing", NA_character_, NA_character_)
  }   # L2D_C.F3
  x <- do.call(rbind, rows)   # L2D_C.F3
  kl2f_sc_write(x, file.path(out, "l2d_cpl_fc_checks.tsv"))
  s <- stats::aggregate(list(n = rep(1L, nrow(x)), n_pass = as.integer(x$pass)), list(item = x$item), sum)
  kl2f_sc_write(s, file.path(out, "l2d_cpl_fc_checks_summary.tsv"))
  for (i in seq_len(nrow(s))) kl2f_sc_say("check %s: %d row(s), %d identical", s$item[i], s$n[i], s$n_pass[i])
  if (any(!x$pass)) { kl2f_sc_say("STOP S-CF: %d check row(s) not passed: %s", sum(!x$pass), paste(unique(x$verdict[!x$pass]), collapse = " | ")); return(invisible(1L)) }
  invisible(0L)   # L2D_C.F3
}   # L2D_C.F3
# L2D_C.F3 (end)

# L2D_C.F3 (begin; replaces lines 273-301 of the original; the probe)
# The probe (note 6; kind probe): each row's own variant, its fit under `root` (a fit of stage C), the default F-L2d-U0 and T under the same label.
kl2f_sc_probe <- function(A, study, root, run2, out, kind = "probe") {   # L2D_C.F3
  tab <- kl2f_read_task_table(A$tasks %||% file.path(out, KL2F$tables[[kind]]))   # L2D_C.F3
  if (is.null(A$states) || is.null(A$jobs)) stop("--probe needs --states and --jobs (the Slurm evidence of the probe's tasks)", call. = FALSE)
  sj <- kl2f_read_sacct(kl2f_abs(A$states, study), kl2f_abs(A$jobs, study))   # L2D_C.F3
  j <- merge(sj$sacct, sj$jobs, by = "job"); j$task <- j$index + j$offset; j <- j[order(j$order, j$job), , drop = FALSE]; last <- j[!duplicated(j$task, fromLast = TRUE), , drop = FALSE]   # L2D_C.F3
  ns_before <- loadedNamespaces()   # L2D_C.F3
  rows <- lapply(seq_len(nrow(tab)), function(i) {   # L2D_C.F3
    p <- tab[i, ]; rate <- p$rate_id; d <- p$dataset_id; a <- p$arm   # L2D_C.F3
    fv <- KL2F$fit_variant_of[[p$variant]]   # L2D_C.F3
    info <- kl2f_info(root, "karst", rate, kl2f_fc_id(d, a, rate, p$variant))   # L2D_C.F3
    fit <- kl2f_fit_info(root, rate, kl2f_fit_id(d, a, rate, fv))   # L2D_C.F3
    kn_run2_assert_guard()   # L2D_C.F3
    fit_rec <- if (isTRUE(fit$completed)) readRDS(fit$file) else NULL                      # the fit record with its state: opened under lib_l2d_form3, as the fit side does
    dflt <- kl2f_info(root, "karst", rate, kl2f_fc_id(d, a, rate, KL2F$default_member))
    tt <- kl2f_info(root, "ref_true_landscape", rate, kn_run2_fc_id(d, "ref_true_landscape", "both", "none"))
    m <- match(p$task, last$task)   # L2D_C.F3
    kl2f_probe_row(p, info, fit, fit_rec, dflt, if (is.na(m)) NULL else list(state = last$state[m], exit = last$exit[m]), tt)
  })   # L2D_C.F3
  x <- do.call(rbind, rows)   # L2D_C.F3
  kl2f_sc_write(x, file.path(out, sprintf("l2d_cpl_fc_%s.tsv", kind)))
  added <- setdiff(loadedNamespaces(), ns_before)   # L2D_C.F3
  kl2f_sc_say("%s: %d row(s), %d pass; namespaces loaded by reading the fit records: %s", kind, nrow(x), sum(x$pass), if (length(added)) paste(added, collapse = ", ") else "none")   # L2D_C.F3
  if ("karst" %in% loadedNamespaces()) kl2f_sc_say("a karst namespace is loaded, from %s", dirname(system.file(package = "karst")))   # L2D_C.F3
  if (any(!x$pass)) { kl2f_sc_say("STOP S-CF: %d %s row(s) do not pass: %s", sum(!x$pass), kind, paste(unique(x$reason[!x$pass]), collapse = " | ")); return(invisible(1L)) }
  invisible(0L)   # L2D_C.F3
}   # L2D_C.F3
# L2D_C.F3 (end)

# L2D_C.F3 (begin; replaces lines 303-344 of the original; the classification of the tables of stage C)
# The classification (note 5.3 and S-CF 3) of the rows of one forecast table. Check rows lie under <label>/fc_check and read stored data sets; the other rows lie under the label.
kl2f_sc_classify <- function(kind, A, study, root, run2, out) {   # L2D_C.F3
  if (!(kind %in% setdiff(names(KL2F$tables), "units"))) stop("--classify takes check, ref_first, ref_main, probe, fc_first, fc_first_u4, fc_main or fc_main_u4", call. = FALSE)
  tab <- kl2f_read_task_table(A$tasks %||% file.path(out, KL2F$tables[[kind]]))   # L2D_C.F3
  if (is.null(A$states) || is.null(A$jobs)) stop("--classify needs --states and --jobs", call. = FALSE)   # L2D_C.F3
  sj <- kl2f_read_sacct(kl2f_abs(A$states, study), kl2f_abs(A$jobs, study))   # L2D_C.F3
  is_chk <- tab$purpose == KL2F$purpose_check
  rroot <- ifelse(is_chk, file.path(root, "fc_check"), root)
  files <- vapply(seq_len(nrow(tab)), function(i) kn_run2_out_file(rroot[i], tab[i, ]), "")
  state <- vapply(files, kn_run2_row_state, "")   # L2D_C.F3
  ds_root <- ifelse(is_chk, Sys.getenv("KN_RUN2_DATASETS", file.path(KN_OUT, "datasets")), file.path(root, "datasets"))
  ds_missing <- !file.exists(file.path(ds_root, tab$generator, paste0(tab$dataset_id, ".rds")))
  fit_missing <- vapply(seq_len(nrow(tab)), function(i) {
    if (tab$method[i] == "ref_true_landscape" || !nzchar(tab$fit_ids[i])) return(FALSE)
    f <- kn_run2_out_file(kl2f_fit_root(tab$variant[i], root, run2), list(kind = "fit", method = "karst", rate_id = tab$rate_id[i], row_id = tab$fit_ids[i]))
    !(file.exists(f) && file.exists(paste0(f, ".run.tsv")))
  }, NA)
  cls <- kl2f_classify(tab, state, sj$sacct, sj$jobs, ds_missing | fit_missing)
  tag <- sub("^.*__([A-Za-z0-9.]+)__states\\.txt$", "\\1", basename(A$states))             # the stamp of the usage files hpc/l2d_cpl_fc_job_submit.sh wrote
  fdir <- file.path(root, "failed")   # L2D_C.F3
  nc <- cbind(tab[, c("task", "row_id", "dataset_id", "group", "rate_id", "arm", "variant")], cls[, c("file_state", "class", "final", "tier", "next_tier", "last_state", "last_exit", "last_exit_code")])   # L2D_C.F3
  kl2f_sc_write(nc[!(cls$class %in% c("ok", "partial", "error")), , drop = FALSE], file.path(fdir, sprintf("%s__%s__fc_rows.tsv", sub("\\.tsv$", "", KL2F$tables[[kind]]), tag)))   # L2D_C.F3
  merge_into <- function(new, f, drop_table) {   # L2D_C.F3
    old <- if (file.exists(f)) kl2f_read_plain_tsv(f) else NULL   # L2D_C.F3
    if (!is.null(old)) old <- old[old$table != drop_table, , drop = FALSE]   # L2D_C.F3
    kl2f_sc_write(rbind(old, new), f)   # L2D_C.F3
  }   # L2D_C.F3
  cc <- kl2f_class_counts(tab, cls, kind); cc$n <- as.integer(cc$n)   # L2D_C.F3
  t4 <- NULL   # L2D_C.F3
  if (kind %in% c("fc_first", "fc_first_u4", "fc_main", "fc_main_u4")) {                       # trigger 4: a form with a recorded engine error where the default has none
    dm <- vapply(seq_len(nrow(tab)), function(i) kl2f_message_of(kl2f_info(root, "karst", tab$rate_id[i], kl2f_fc_id(tab$dataset_id[i], tab$arm[i], tab$rate_id[i], KL2F$default_member))), "")
    um <- vapply(seq_len(nrow(tab)), function(i) kl2f_message_of(kl2f_info(root, "karst", tab$rate_id[i], tab$row_id[i])), "")   # L2D_C.F3
    t4 <- kl2f_trigger4(um, dm)   # L2D_C.F3
  }   # L2D_C.F3
  tr <- kl2f_s4d_triggers(kind, tab, cls, t4)   # L2D_C.F3
  merge_into(cc, file.path(out, "l2d_cpl_fc_classes.tsv"), kind); merge_into(tr, file.path(out, "l2d_cpl_fc_failed_share.tsv"), kind)
  tb <- table(cls$class)   # L2D_C.F3
  kl2f_sc_say("classification of %s (%d rows): %s", KL2F$tables[[kind]], nrow(tab), paste(names(tb), as.integer(tb), sep = " ", collapse = ", "))   # L2D_C.F3
  pend <- sum(cls$class %in% KL2F$status_pending)   # L2D_C.F3
  if (pend) kl2f_sc_say("PENDING: %d row(s) are still oom, cancelled, active or not_submitted: the classification is not final", pend)   # L2D_C.F3
  if (any(tr$holds %in% TRUE)) kl2f_sc_say("STOP S-CF candidate: trigger(s) %s hold for the %s table: the main session reads them", paste(tr$trigger[tr$holds %in% TRUE], collapse = ","), kind)
  invisible(0L)   # L2D_C.F3
}   # L2D_C.F3
# L2D_C.F3 (end)

# L2D_C.F3 (begin; replaces lines 346-500 of the original; the plan check and the tables)
# The plan against the units table and the unit records, in both directions (`--tables`). `units`: the units table (one row per planned data set); `recs`: the unit records (one per data set). Stops (S-CF): a planned data set
# without a unit record, a unit record outside the plan, a record twice. Returns the text of the check (it goes into checks.txt).
kl2f_plan_check <- function(units, recs) {
  pk <- as.character(units$dataset_id)
  if (!length(pk)) kl2f_defect("the units table plans no data set", "S-CF")
  if (anyDuplicated(pk)) kl2f_defect("a data set is in the units table twice", "S-CF")
  rk <- vapply(recs, function(r) as.character(r$id$dataset_id), "")
  if (anyDuplicated(rk)) kl2f_defect(sprintf("a unit record appears twice (data set: %s)", rk[duplicated(rk)][1L]), "S-CF")
  lost <- setdiff(pk, rk); extra <- setdiff(rk, pk)   # L2D_C.F3
  if (length(lost)) kl2f_defect(sprintf("%d planned data set(s) have no unit record (first: %s)", length(lost), lost[1L]), "S-CF")
  if (length(extra)) kl2f_defect(sprintf("%d unit record(s) lie outside the plan (first: %s)", length(extra), extra[1L]), "S-CF")
  sprintf("plan: %d planned data sets (option %s); %d unit records, one per planned data set, none outside the plan", length(pk), paste(unique(units$option), collapse = ","), length(recs))
}   # L2D_C.F3
# The latest rows file of a table in `dir`: <table stem>__<tag>__fc_rows.tsv (the highest tag in the order of the names), or NULL.
.kl2f_rows_file <- function(dir, kind) {
  f <- list.files(dir, pattern = paste0("^", sub("\\.tsv$", "", KL2F$tables[[kind]]), "__.*__fc_rows\\.tsv$"), full.names = TRUE)
  if (length(f)) sort(f)[length(f)] else NULL
}   # L2D_C.F3
# The tables of stage C (notes 5.1 to 5.8): the unit records of the units table, the state of the classification and of the checks, and kl2f_assemble().
kl2f_sc_tables <- function(A, study, root, run2, out) {   # L2D_C.F3
  if (is.null(A$units_table) || is.null(A$slabel)) stop("--tables needs --units-table and --score-label", call. = FALSE)
  if (is.null(A$units_tag) || !kl2f_tag_ok(A$units_tag)) stop("--tables needs --units-tag TAG (the unit-folder tag: u followed by digits, e.g. u1)", call. = FALSE)   # L2D_C.F3
  if (!kl1f_label_ok(A$slabel)) stop("--score-label: letters, digits, _ . -; not beginning with a dot", call. = FALSE)   # L2D_C.F3
  sdir <- file.path(root, "fc_score", A$slabel)   # L2D_C.F3
  if (file.exists(file.path(sdir, "l2d_cpl_fc_cells.tsv"))) stop(sprintf("refused: %s has its tables (a score label is never overwritten)", sdir), call. = FALSE)
  n_prot <- kl2f_protocol_check(root, study, "score")                                           # the protocol file (note 6): every file this job sources, listed and equal
  units <- kl2f_read_task_table(kl2f_abs(A$units_table, study))   # L2D_C.F3
  recs <- list(); inputs <- character(0)   # L2D_C.F3
  for (i in seq_len(nrow(units))) {   # L2D_C.F3
    f <- kl2f_units_file_tag(root, units$rate_id[i], units$dataset_id[i], A$units_tag); rf <- paste0(f, ".run.tsv")   # <root>/fc_units_<tag>/   # L2D_C.F3
    kn_run2_assert_guard()   # L2D_C.F3
    if (!(file.exists(f) && file.exists(rf))) kl2f_defect(sprintf("the unit record of a data set is missing or not completed (%s)", basename(f)), "S-CF")
    if (!identical(kn_run2_record_value(kn_run2_read_record(rf), "status"), "ok") || !identical(kn_run2_sha256(f), kn_run2_record_value(kn_run2_read_record(rf), "result_sha256")))   # L2D_C.F3
      kl2f_defect(sprintf("the unit record %s is not ok or differs from its run record", basename(f)), "S-CF")
    r <- readRDS(f); recs <- c(recs, r$records)   # L2D_C.F3
  }   # L2D_C.F3
  plan_note <- kl2f_plan_check(units, recs)
  # the state of the classification (note 5.3, rule of row F): every run table that exists is classified, its rows file is read, a standing-stop trigger that holds is open, a check not passed is open
  run_tabs <- intersect(c("ref_first", "ref_main", "fc_first", "fc_first_u4", "fc_main", "fc_main_u4"), names(KL2F$tables)[file.exists(file.path(out, KL2F$tables))])
  cl_tables <- if (!is.null(A$classes_file) && file.exists(kl2f_abs(A$classes_file, study))) kl2f_read_plain_tsv(kl2f_abs(A$classes_file, study))$table else character(0)
  ready <- list(class_table = length(run_tabs) > 0L && all(run_tabs %in% cl_tables), checks_open = TRUE, stop_open = FALSE, pending = NULL)
  rows_dir <- kl2f_abs(A$rows_dir, study) %||% file.path(root, "failed")
  pend <- list()
  for (k in run_tabs) {
    rf <- .kl2f_rows_file(rows_dir, k)
    if (is.null(rf)) { ready$class_table <- FALSE; next }
    tab_k <- kl2f_read_task_table(file.path(out, KL2F$tables[[k]]))
    st_k <- vapply(seq_len(nrow(tab_k)), function(i) kn_run2_row_state(kn_run2_out_file(root, tab_k[i, ])), "")   # L2D_C.F3
    pend[[k]] <- kl2f_pending(tab_k, st_k, kl2f_read_rows_file(rf, k))
  }   # L2D_C.F3
  ready$pending <- if (length(pend)) do.call(rbind, pend) else NULL   # L2D_C.F3
  holds <- FALSE   # L2D_C.F3
  if (!is.null(A$failed_share_file) && file.exists(kl2f_abs(A$failed_share_file, study))) {   # L2D_C.F3
    fs <- kl2f_read_plain_tsv(kl2f_abs(A$failed_share_file, study)); fs <- fs[fs$table %in% run_tabs, , drop = FALSE]
    holds <- any(fs$holds %in% "TRUE")   # L2D_C.F3
    for (k in intersect(run_tabs, c("fc_first", "fc_first_u4", "fc_main", "fc_main_u4"))) {
      t4 <- fs$holds[fs$table == k & fs$trigger == "4"]   # L2D_C.F3
      if (!length(t4) || is.na(t4[1L]) || !(t4[1L] %in% c("TRUE", "FALSE"))) ready$class_table <- FALSE      # trigger 4 was never evaluated: not readable
    }   # L2D_C.F3
  } else ready$class_table <- FALSE
  ready$stop_open <- holds || (!is.null(A$stop_file) && file.exists(kl2f_abs(A$stop_file, study)))
  if (!is.null(A$checks_file) && file.exists(kl2f_abs(A$checks_file, study))) { x <- kl2f_read_plain_tsv(kl2f_abs(A$checks_file, study), c("item", "pass")); ready$checks_open <- !nrow(x) || any(x$pass != "TRUE") }
  kept <- if (!is.null(A$kept_file)) kl2f_read_plain_tsv(kl2f_abs(A$kept_file, study), "dataset_id")$dataset_id else NULL
  set_axis <- NULL
  if (!is.null(A$axis_file)) { x <- kl2f_read_plain_tsv(kl2f_abs(A$axis_file, study), c("level_id", "value")); set_axis <- stats::setNames(as.numeric(x$value), x$level_id) }
  res <- kl2f_assemble(recs, units, ready, kept, set_axis)
  res$checks <- c(res$checks, plan_note, sprintf("protocol hash file %s: %d file(s) compared, all equal", KL2F$protocol, n_prot), sprintf("unit records read from %s", basename(kl2f_units_dir(root, A$units_tag))),
                  sprintf("state: class table %s, standing stop %s (triggers held: %s), checks of section 6 %s", if (ready$class_table) "present" else "MISSING", if (ready$stop_open) "OPEN" else "not open", holds, if (ready$checks_open) "OPEN or not given" else "all passed"))
  files <- kl2f_write_outputs(res, sdir, ids = unique(units$dataset_id))   # L2D_C.F3
  inp <- c(A$units_table, A$classes_file, A$failed_share_file, A$checks_file, A$stop_file, A$kept_file, A$axis_file)
  inp <- inp[!vapply(inp, is.null, NA)]   # L2D_C.F3
  mani <- rbind(data.frame(role = "input", file = vapply(inp, function(z) basename(z), ""), sha256 = vapply(inp, function(z) if (file.exists(kl2f_abs(z, study))) kn_run2_sha256(kl2f_abs(z, study)) else NA_character_, ""), stringsAsFactors = FALSE),
                data.frame(role = "output", file = basename(files), sha256 = vapply(files, kn_run2_sha256, ""), stringsAsFactors = FALSE),   # L2D_C.F3
                data.frame(role = "code_hash", file = "R/kn_l2d_cpl_fc_score.R", sha256 = kl2f_code_hash(study, "score"), stringsAsFactors = FALSE),
                data.frame(role = "note", file = "design/D2d_COUPLING_FC_r4.md", sha256 = KL2F$note_sha256, stringsAsFactors = FALSE))
  kn_run2_write_tsv(mani, file.path(sdir, "manifest.tsv"))   # L2D_C.F3
  kl2f_sc_say("tables written under %s: %s", sdir, paste(basename(files), collapse = ", "))   # L2D_C.F3
  for (ln in res$first_lines) kl2f_sc_say("%s", ln)
  for (ln in res$checks) kl2f_sc_say("  %s", ln)   # L2D_C.F3
  invisible(0L)   # L2D_C.F3
}   # L2D_C.F3
# L2D_C.F3 (end)

kl2f_sc_compare <- function(dirs) {
  if (length(dirs) != 2L) stop("--compare takes exactly two score folders", call. = FALSE)
  rd <- function(d) { nm <- paste0(KL2F$mirror_names, ".tsv"); x <- lapply(nm, function(n) { f <- file.path(d, n); if (file.exists(f)) utils::read.delim(f, stringsAsFactors = FALSE, quote = "", comment.char = "", colClasses = "character") else NULL }); names(x) <- KL2F$mirror_names; x }
  r <- kl1f_compare_tables(rd(dirs[1L]), rd(dirs[2L]))
  for (nm in names(r$detail)) kl2f_sc_say("%s: %s", nm, r$detail[[nm]])
  kl2f_sc_say(if (r$equal) "the two score folders agree" else "the two score folders DIFFER")
  invisible(if (r$equal) 0L else 1L)
}

# L2D_C.F3 (begin; replaces lines 511-531 of the original; the modes of stage C)
kl2f_sc_main <- function(argv) {   # L2D_C.F3
  if (any(argv %in% c("--supersede", "--force"))) stop("refused: --supersede / --force is not an option of a stage-C script", call. = FALSE)
  if (nzchar(Sys.getenv("KN_SUPERSEDE"))) stop("refused: KN_SUPERSEDE is set; a stage-C label is never overwritten", call. = FALSE)
  study <- Sys.getenv("KN_STUDY")   # L2D_C.F3
  mode <- argv[1L]   # L2D_C.F3
  if (identical(mode, "--compare")) return(kl2f_sc_compare(argv[-1L]))   # L2D_C.F3
  if (is.na(mode) || !(mode %in% c("--presence", "--checks", "--probe", "--classify", "--tables"))) stop("usage: kn_l2d_cpl_fc_score.R --presence|--checks|--probe|--classify KIND|--tables|--compare ...", call. = FALSE)
  kind <- if (mode == "--classify") argv[2L] else NULL   # L2D_C.F3
  A <- kl2f_sc_args(argv)   # L2D_C.F3
  if (is.null(A$l2d)) stop("--l2d-root is required", call. = FALSE)   # L2D_C.F3
  if (!kl2f_label_ok(basename(sub("/+$", "", A$l2d)))) stop(sprintf("refused: the results folder %s is not a stage-C label folder (l2d_cpl_<date>)", A$l2d), call. = FALSE)
  root <- kl2f_abs(A$l2d, study); out <- kl2f_abs(A$out, study) %||% file.path(root, "tables")   # L2D_C.F3
  run2 <- kl2f_abs(A$run2, study) %||% Sys.getenv("KN_RUN2_OUT", file.path(KN_OUT, "run2"))   # L2D_C.F3
  if (startsWith(kl1f_norm(root), paste0(kl1f_norm(run2), "/"))) stop("the stage-C root must not lie below package E's run2 folder", call. = FALSE)
  A$tasks <- kl2f_abs(A$tasks, study)   # L2D_C.F3
  kn_run2_assert_guard()   # L2D_C.F3
  switch(mode, `--presence` = kl2f_sc_presence(A, study, root, run2, out), `--checks` = kl2f_sc_checks(A, study, root, run2, out), `--probe` = kl2f_sc_probe(A, study, root, run2, out, "probe"),
         `--classify` = kl2f_sc_classify(kind, A, study, root, run2, out), `--tables` = kl2f_sc_tables(A, study, root, run2, out))
}   # L2D_C.F3
# L2D_C.F3 (end)

local({
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  if (!is.na(this) && identical(basename(this), "kn_l2d_cpl_fc_score.R")) {   # L2D-FC fix S-4c   # L2D-S6 change   # L2D-S6 fix1   # L2D-S6 fix3   # L2D_6.13fix   # L2D_C.F3
    Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
    source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) kn_guard first
    suppressPackageStartupMessages(library(digest))                                   # (2) packages and sources
    if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
    for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_measures.R", "kn_forecast_measures.R", "kn_e4_lib.R", "kn_e2_lib.R", "kn_l2d_cpl_prefit_Ver2.R", "kn_l2d_cpl_fc_lib.R", "kn_l2d_cpl_fc_units.R", "kn_l2d_cpl_fc_make_tasks.R"))   # L2D_C.F3
      source(file.path(Sys.getenv("KN_STUDY"), "R", f))
# L2D_C.F3 (begin; replaces lines 542-542 of the original; no package D scores)
# L2D_C.F3 (end)
    argv <- commandArgs(trailingOnly = TRUE)
    kn_guard_install(sealed = file.path(Sys.getenv("KN_STUDY"), "isolation", "SEALED.tsv"), allowed = KN_ALLOWED, strict = TRUE)
    kn_split_guard_start()                                                             # (3) the guard, LAST
    if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)
    st <- tryCatch(kl2f_sc_main(argv), error = function(e) e)
    if (inherits(st, "error")) {
      code <- if (inherits(st, c("kn_sealed_split_read", "kn_sealed_read", "kn_outside_allowed_read"))) KR2$exit_guard else 1L
      message("kn_l2d_cpl_fc_score: ", if (code == KR2$exit_guard) "GUARD REFUSAL (stop rule of PLAN 13): " else "", conditionMessage(st))   # L2D-S6 change   # L2D_C.F3
      quit(status = code)
    }
    quit(status = st)
  }
})
