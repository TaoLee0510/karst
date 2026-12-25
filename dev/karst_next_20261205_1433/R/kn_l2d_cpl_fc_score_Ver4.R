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
# L2D_C.F4_fix (begin; header of the fix round)
# kn_l2d_cpl_fc_score_Ver3.R: the fix round of step L2D_C.F4_fix on kn_l2d_cpl_fc_score.R (the first version stays). Every changed line carries `L2D_C.F4_fix`. Changed (audit numbers):   # L2D_C.F4_fix2
#   2  the probe expects the rule of record by variant: `continue` for U3, U4a and U4b, NA for U0 and U2 (what R/kn_l2d_s6_plugins_Ver2.R writes)
#   6  --tables reads the CHECK TABLES themselves (--checks-table, optional --checks-rerun-tables, --refcheck-dir, --probe-table) and asks for the full counts of note 6 (R1 16, R2 8, S 24, C1/C3/C4 of every usable data set, C2 22, the probe 60 with B);
#      a file put together by hand (--checks-file) is no longer accepted
#   7  the node rule: R2 has three readings (no tag; --tag kinds with --node-kinds; --tag r2rerun, which reads the rerun under fc_check/r2rerun/), each written to a table of its own; the open lists and the node names are written for the
#      commands; `unknown` is a stop; --refcheck-collect puts the readings of the references' checks together and holds the bound floor(2% of all T checked)
#   8  triggers 3 and 4 of S-CF 3 are the share of ONE member; the largest decides; the row names the member
#  13  --kept-dir (stage 1's three l2d_datasets.tsv, through the guard) and --set-axis-file (prefit_axis.tsv)
#  17  the units table is compared with the option's number; the classification must name every PLANNED table
#  20  a difference in R1 or S is a stop on any kind of node (the node rule is for R2 and C1 only)
#  22  texts of stage 6 that a runner would read are stage C's
#   5  every job (not presence) compares the protocol file against the fixed list at its start
# L2D_C.F4_fix (end)
# L2D_C.F4_fix2 (begin; header of the second fix round)
# kn_l2d_cpl_fc_score_Ver3.R: the second fix round (step L2D_C.F4_fix2) on kn_l2d_cpl_fc_score_Ver2.R (Ver2 stays). Every changed line carries `L2D_C.F4_fix2`. Changed:
#   N1  R2: a node of a reading with --tag kinds or --tag r2rerun that the --node-kinds file does not hold at all is looked up, not called "not of the stored side's kind": l2d_cpl_fc_checks_<tag>_nodes_missing.txt, the line that says which
#       command is next, exit 10, and nothing of the reading is written
#   N2  l2d_cpl_fc_checks_open_r2_index.tsv holds paths relative to the study folder
#   S1  --refcheck-collect: when only rows that wait (KINDS or OPEN) are not passed and the bound holds, its own line and exit 11; a row that is a stop, or the bound broken, stays exit 1; the bound counts the KINDS rows too (a difference
#       is a stop if it is not across kinds, and a difference across kinds counts; more than the bound of differences is a stop whatever they turn out to be)
#   S2  the readings with a tag of the parts of slot `all` are told apart by the refcheck script's names (the collect step already read them by K and N)
#   S3  --tables stops without --kept-dir and --set-axis-file unless --without-kept or --without-set-axis says so in the call (the tables then say it)
#   R5  --tables writes the tables with `not_readable` when a check is incomplete (note 5.2) and then exits 12 with a line that names what is missing
#   R6  the manifest row names this file
# L2D_C.F4_fix2 (end)
# L2D_C.F5r2 (begin; header of step C.F5r2: R2 judged by the size of the difference)
# kn_l2d_cpl_fc_score_Ver4.R: step L2D_C.F5r2 on kn_l2d_cpl_fc_score_Ver3.R (Ver3 stays). Every changed line carries `L2D_C.F5r2`. The specification is Tao's ruling of 2026-12-21, log/ruling_l2d_cpl_fc_R2.txt
# (sha256 4feb5778294b3b7c275122c2f16ac450afc75f8b4880c2510921d454b77f4993), at stop S-CF: "judge by size". Nothing of it is changed here. Changed:
#   --checks --tag r2size   a reading of R2 on the T rows of the check table: the records of the first run (<label>/fc_check/) against package E's, by items 1 to 3 of the ruling (all fields but `map` identical() as R2 compares them; the map: the same
#                           karyotypes in the same order, the same columns and types, `mean` finite in the same places and |new - old| <= 1e-12 * max(1, |old|); the target record: every field identical() but ref_set$fitness and f0, which are held to the
#                           same bound, and ref_set$karyotype and ref_set$viable identical()). It writes l2d_cpl_fc_checks_r2size.tsv (the columns of the other readings) and l2d_cpl_fc_checks_r2size_detail.tsv (counts, largest differences, names of
#                           the fields that differ; no fitness value and no forecast value), prints one line per data set and exits 1 when one does not pass. It refuses to run when the ruling file is missing or has another sha256, when
#                           --node-kinds is given, and when the check table does not hold the 8 data sets.
#   --tables                R2 is read from this reading only (8 data sets, all passed, with the detail file); R2 of the first readings and of the rerun reading no longer counts; the report line says that R2 was judged by size and gives the largest difference
#   every job              (not --presence) also compares the protocol file with hpc/l2d_cpl_fc_protocol_list_Ver4.txt: every name of that list must be in it (the first protocol file, made from the Ver3 list, is refused)
#   names                   the file name of this script, the manifest row, the usage line
# L2D_C.F5r2 (end)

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
# L2D_C.F4_fix (begin; audit 8: the share of ONE member, not pooled over the forms of a table; the largest share decides and the row names the member. `t4`: NULL or a data frame member, n_num, n_den, share)
kl2f_s4d_triggers <- function(table, rows, cls, t4 = NULL) {
  sub <- cls$class != "not_submitted"
  one <- function(trigger, text, value, bound, n, den, holds, member = NA_character_) data.frame(table = table, trigger = trigger, description = text, value = value, bound = bound, n = n, n_den = den, holds = holds, member = member, stringsAsFactors = FALSE)
  mem <- sort(unique(rows$variant), method = "radix")
  sh3 <- vapply(mem, function(m) { s <- sub & rows$variant == m; if (sum(s)) sum(cls$final & s) / sum(s) else NA_real_ }, 0)
  n3 <- vapply(mem, function(m) sum(cls$final & sub & rows$variant == m), 0L); d3 <- vapply(mem, function(m) sum(sub & rows$variant == m), 0L)
  i3 <- if (any(is.finite(sh3))) which.max(replace(sh3, !is.finite(sh3), -1)) else NA_integer_
  t4row <- if (is.null(t4) || !nrow(t4) || !any(is.finite(t4$share))) NULL else t4[which.max(replace(t4$share, !is.finite(t4$share), -1)), , drop = FALSE]
  rbind(
    one(1L, "rows of class guard_refusal", sum(cls$class == "guard_refusal"), 0, sum(cls$class == "guard_refusal"), nrow(cls), sum(cls$class == "guard_refusal") > 0),
    one(2L, "rows of class failed_crash whose last exit code is 1", sum(cls$class == "failed_crash" & cls$last_exit_code %in% 1L), 0, sum(cls$class == "failed_crash" & cls$last_exit_code %in% 1L), nrow(cls),
        any(cls$class == "failed_crash" & cls$last_exit_code %in% 1L)),
    one(3L, "largest share of final failures among the submitted rows of ONE member", if (is.na(i3)) NA_real_ else sh3[[i3]], KL2F$s6d_share, if (is.na(i3)) 0L else n3[[i3]], if (is.na(i3)) 0L else d3[[i3]],
        isTRUE(any(sh3 > KL2F$s6d_share, na.rm = TRUE)), if (is.na(i3)) NA_character_ else mem[[i3]]),
    if (is.null(t4)) one(4L, "largest share of one member's rows with an engine error recorded, among those whose default member has none (not evaluated for this table)", NA_real_, KL2F$s6d_share, NA_integer_, NA_integer_, NA)
    else if (is.null(t4row)) one(4L, "largest share of one member's rows with an engine error recorded, among those whose default member has none", NA_real_, KL2F$s6d_share, 0L, 0L, FALSE)
    else one(4L, "largest share of one member's rows with an engine error recorded, among those whose default member has none", t4row$share, KL2F$s6d_share, t4row$n_num, t4row$n_den, isTRUE(any(t4$share > KL2F$s6d_share, na.rm = TRUE)), t4row$member))
}
# Trigger 4 per member (note: "more than 5% of the runs of a form with a recorded engine error where the default has none"): one row per form of the table (the default itself is the comparator and has none).
kl2f_trigger4_by_member <- function(um, dm, variant) {
  mem <- setdiff(sort(unique(variant), method = "radix"), KL2F$default_member)
  if (!length(mem)) return(NULL)
  do.call(rbind, lapply(mem, function(m) { i <- variant == m; r <- kl2f_trigger4(um[i], dm[i]); data.frame(member = m, n_num = r$n_num, n_den = r$n_den, share = r$share, stringsAsFactors = FALSE) }))
}
# L2D_C.F4_fix (end)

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
  # L2D_C.F4_fix (begin; audit 2: the rule of record by variant. R/kn_l2d_s6_plugins_Ver2.R writes `continue` for U3, U4a and U4b and NA_character_ for U0 and U2; a test of `not NULL` stopped every row of U0 and U2)
  has_rule <- !is.null(fit_rec$extra$l2d)
  want_rule <- if (row$variant %in% c("F-L2d-U3", "F-L2d-U4a", "F-L2d-U4b")) "continue" else NA_character_
  got_rule <- fit_rec$extra$l2d$outside_rule
  same_rule <- function(a, b) (length(a) == 1L && is.na(a) && length(b) == 1L && is.na(b)) || identical(as.character(a), as.character(b))
  rule_ok <- if (!has_rule) NA else chk(same_rule(got_rule, want_rule), sprintf("the fit record's outside rule is not %s (the rule of record of %s)", if (is.na(want_rule)) "NA" else want_rule, row$variant))
  fi_ok <- if (!has_rule) NA else chk(done && identical(info$rec$fit_info$levels, fit_rec$extra$l2d$levels) && same_rule(info$rec$fit_info$outside_rule, got_rule), "the forecast record's fit_info is not the fit record's fitted set and outside rule")
  # L2D_C.F4_fix (end)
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
       stop_file = opt("--stop-file"), kept_dir = opt("--kept-dir"), axis_file = opt("--set-axis-file"), node_kinds = opt("--node-kinds"),   # L2D_C.F4_fix: --checks-file and --kept-file are gone (audit 6, 13)
       tag = opt("--tag"), refcheck_dir = opt("--refcheck-dir"), checks_dir = opt("--checks-dir"), probe_table = opt("--probe-table"), slot = opt("--slot"),   # L2D_C.F4_fix   # L2D_C.F4_fix2
       without_kept = "--without-kept" %in% a, without_axis = "--without-set-axis" %in% a)   # L2D_C.F4_fix2: S3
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

# L2D_C.F5r2 (begin; R2 judged by the size of the difference: Tao's ruling of 2026-12-21, log/ruling_l2d_cpl_fc_R2.txt)
# The bound is ONE constant: the bound of check C2 of the note, |new - old| <= 1e-12 * max(1, |old|); beside it the ruling's file name and its sha256 (the reading refuses to run on another file).
KR2S <- list(tag = "r2size", bound = 1e-12, ruling = "log/ruling_l2d_cpl_fc_R2.txt", ruling_sha256 = "4feb5778294b3b7c275122c2f16ac450afc75f8b4880c2510921d454b77f4993", protocol_list = "hpc/l2d_cpl_fc_protocol_list_Ver4.txt")
# The ruling file must exist and be the one named above; returns its sha256.
kl2f_r2s_ruling <- function(study) {
  f <- file.path(study, KR2S$ruling)
  if (!file.exists(f)) stop(sprintf("refused: the ruling file %s is missing: check R2 is judged by size under it", KR2S$ruling), call. = FALSE)
  sh <- digest::digest(file = f, algo = "sha256")
  if (!identical(sh, KR2S$ruling_sha256)) stop(sprintf("refused: %s has sha256 %s, not %s: check R2 is judged by size under that file only", KR2S$ruling, sh, KR2S$ruling_sha256), call. = FALSE)
  invisible(sh)
}
# Every name of the Ver4 list is in the protocol file (the first protocol file was made from the Ver3 list and lacks the new files); the sha256 of every listed file is compared by kl2f_protocol_check. Returns the number of names.
kl2f_r2s_protocol <- function(root, study, protocol = KL2F$protocol) {
  kn_run2_assert_guard()
  lf <- file.path(study, KR2S$protocol_list)
  if (!file.exists(lf)) kl2f_defect(sprintf("the Ver4 list of the protocol file is missing: %s", KR2S$protocol_list), "S-CF")
  x <- readLines(lf, warn = FALSE); x <- trimws(sub("\\s*#.*$", "", x)); x <- x[nzchar(x)]
  opt <- startsWith(x, "?"); p <- gsub("@LABEL@", basename(sub("/+$", "", root)), sub("^\\?", "", x), fixed = TRUE)
  need <- p[!opt | file.exists(file.path(study, p))]
  listed <- kl2f_protocol_parse(readLines(file.path(root, protocol), warn = FALSE))
  lacks <- setdiff(need, listed$path)
  if (length(lacks)) kl2f_defect(sprintf("the protocol file lacks %d name(s) of %s (first: %s): it must be made again (hpc/l2d_cpl_fc_job_submit_Ver4.sh protocol-again)", length(lacks), KR2S$protocol_list, lacks[1L]), "S-CF")
  length(need)
}
# One numeric vector (the map's `mean`, the reference set's `fitness`, f0) against its stored twin, by item 2 or 3 of the ruling: the same type and length, finite in the same places, the other values identical(), and at every finite
# place |new - old| <= bound * max(1, |old|). Returns list(ok, n, n_differ (values that are not equal), max_abs, max_ratio (|new - old| / max(1, |old|)), finite_differs (the finite pattern differs), why). Values are not returned.
kl2f_r2s_num <- function(new, old, bound = KR2S$bound) {
  r <- list(ok = FALSE, n = NA_integer_, n_differ = NA_integer_, max_abs = NA_real_, max_ratio = NA_real_, finite_differs = NA, why = "")
  if (!(is.numeric(new) && is.numeric(old)) || !identical(typeof(new), typeof(old))) { r$why <- "not numeric of one type"; return(r) }
  if (length(new) != length(old)) { r$why <- "not of one length"; return(r) }
  r$n <- length(old); fn <- is.finite(new); fo <- is.finite(old)
  r$finite_differs <- !identical(unname(fn), unname(fo))
  if (r$finite_differs) { r$why <- "finite in other places"; return(r) }
  if (!identical(unname(new[!fn]), unname(old[!fo]))) { r$why <- "other values that are not finite"; return(r) }
  d <- abs(new[fn] - old[fo]); den <- pmax(1, abs(old[fo]))
  r$n_differ <- sum(new[fn] != old[fo]); r$max_abs <- if (length(d)) max(d) else 0; r$max_ratio <- if (length(d)) max(d / den) else 0
  r$ok <- all(d <= bound * den); if (!r$ok) r$why <- "above the bound"
  r
}
# Item 2: the map (columns k and mean, as R2 compares it): the same karyotypes in the same order (identical()), the same column names and types, `mean` by kl2f_r2s_num. Returns the fields of kl2f_r2s_num plus n_new, n_old.
kl2f_r2s_map <- function(new, old) {
  r <- list(ok = FALSE, n_new = NA_integer_, n_old = NA_integer_, n_differ = NA_integer_, max_abs = NA_real_, max_ratio = NA_real_, finite_differs = NA, why = "")
  if (is.null(new) && is.null(old)) return(list(ok = TRUE, n_new = 0L, n_old = 0L, n_differ = 0L, max_abs = 0, max_ratio = 0, finite_differs = FALSE, why = ""))
  if (is.data.frame(new)) r$n_new <- nrow(new); if (is.data.frame(old)) r$n_old <- nrow(old)
  if (!is.data.frame(new) || !is.data.frame(old) || !all(c("k", "mean") %in% names(new)) || !all(c("k", "mean") %in% names(old))) { r$why <- "a map is missing or has no columns k and mean"; return(r) }
  ty <- function(z) vapply(z, function(cl) paste(c(typeof(cl), class(cl)), collapse = "/"), "")
  # L2D_C.F5r2_fix (begin; S1: the column names and types of the maps are compared as they are stored, before anything is cut: the same names in the same order, as the ruling says)
  if (!identical(names(new), names(old)) || !identical(ty(new), ty(old))) { r$why <- "other column names or types (the whole maps)"; return(r) }
  # L2D_C.F5r2_fix (end)
  a <- new[, c("k", "mean")]; b <- old[, c("k", "mean")]
  if (!identical(names(a), names(b)) || !identical(ty(a), ty(b))) { r$why <- "other column names or types"; return(r) }
  if (!identical(a$k, b$k)) { r$why <- "other karyotypes or another order"; return(r) }
  z <- kl2f_r2s_num(a$mean, b$mean); r[c("ok", "n_differ", "max_abs", "max_ratio", "finite_differs", "why")] <- z[c("ok", "n_differ", "max_abs", "max_ratio", "finite_differs", "why")]
  r
}
# Item 3: the target record. Same names in the same order; every field identical() but ref_set$fitness and f0; ref_set$karyotype and ref_set$viable identical() (and every other column and attribute of ref_set); ref_set$fitness and f0 by
# kl2f_r2s_num (f0 identical() when it is a text). Returns list(ok, other = names of the fields that are not identical(), ref = the numbers of ref_set$fitness, f0 = the numbers of f0, f0_kind).
kl2f_r2s_target <- function(tn, to) {
  no <- list(ok = FALSE, n_new = NA_integer_, n_old = NA_integer_, n_differ = NA_integer_, max_abs = NA_real_, max_ratio = NA_real_, finite_differs = NA, why = "")
  out <- list(ok = FALSE, other = character(0), ref = no, f0 = no, f0_kind = NA_character_)
  if (!is.list(tn) || !is.list(to)) { out$other <- "target record"; return(out) }
  if (!identical(names(tn), names(to))) { out$other <- "target:names"; return(out) }
  other <- character(0)
  for (nm in setdiff(names(tn), c("ref_set", "f0"))) if (!identical(tn[[nm]], to[[nm]])) other <- c(other, paste0("target:", nm))
  rn <- tn[["ref_set"]]; ro <- to[["ref_set"]]; ref <- no
  if (is.data.frame(rn) && is.data.frame(ro)) {
    ref$n_new <- nrow(rn); ref$n_old <- nrow(ro)
    if (!identical(names(rn), names(ro))) other <- c(other, "target:ref_set$names")
    else if (!("fitness" %in% names(rn))) other <- c(other, "target:ref_set$fitness")
    else {
      for (cn in setdiff(names(rn), "fitness")) if (!identical(rn[[cn]], ro[[cn]])) other <- c(other, paste0("target:ref_set$", cn))
      a2 <- rn; b2 <- ro; a2$fitness <- NULL; b2$fitness <- NULL
      if (!length(grep("^target:ref_set\\$", other)) && !identical(a2, b2)) other <- c(other, "target:ref_set (structure)")
      if (identical(rn$karyotype, ro$karyotype)) ref <- utils::modifyList(ref, kl2f_r2s_num(rn$fitness, ro$fitness)[c("ok", "n_differ", "max_abs", "max_ratio", "finite_differs", "why")]) else ref$why <- "other karyotypes or another order"
    }
  } else if (!identical(rn, ro)) other <- c(other, "target:ref_set")
  f0n <- tn[["f0"]]; f0o <- to[["f0"]]; f0 <- no
  kind <- if (is.character(f0n) && is.character(f0o)) "text" else if (is.character(f0n) || is.character(f0o)) "text against number" else if (is.numeric(f0n) && is.numeric(f0o)) "number" else "other"
  if (kind == "number") f0 <- utils::modifyList(f0, kl2f_r2s_num(f0n, f0o)[c("ok", "n_differ", "max_abs", "max_ratio", "finite_differs", "why")])
  else { f0$ok <- identical(f0n, f0o) && kind != "text against number"; f0$n_differ <- as.integer(!f0$ok); f0$finite_differs <- NA; if (!f0$ok) f0$why <- "not identical" }
  list(ok = !length(other) && isTRUE(ref$ok) && isTRUE(f0$ok), other = other, ref = ref, f0 = f0, f0_kind = kind)
}
# L2D_C.F5r2_fix (begin; M1: what --tables asks of the r2size table and its detail file. The pass is made again from the detail row, not taken from the column.)
# `r2`: the rows of the r2size table (pass as logical); `dt`: the detail table (all text); `r1_ids`: the data sets of R1's rows of the check table in l2d_cpl_fc_checks.tsv. Returns list(ok, why).
kl2f_r2s_state_ok <- function(r2, dt, r1_ids, bound = KR2S$bound, ruling_sha = KR2S$ruling_sha256) {
  why <- character(0); no <- function(m) why <<- c(why, m); num <- function(v) suppressWarnings(as.numeric(v)); ids <- r2$dataset_id
  need <- c("dataset_id", "n_map_new", "n_map_old", "n_ref_new", "n_ref_old", "map_max_ratio", "ref_max_ratio", "f0_kind", "f0_n_differ", "f0_max_ratio", "map_finite_pattern_differs", "ref_fitness_finite_pattern_differs", "other_fields", "bound", "ruling_sha256")
  if (length(setdiff(need, names(dt)))) return(list(ok = FALSE, why = sprintf("the detail file lacks column(s): %s", paste(setdiff(need, names(dt)), collapse = ", "))))
  if (anyDuplicated(ids) || anyDuplicated(dt$dataset_id)) no("a data set stands twice")
  if (is.null(r1_ids) || !setequal(ids, r1_ids)) no("the data sets are not exactly those of R1's rows of the check table")
  if (nrow(dt) != nrow(r2) || !setequal(dt$dataset_id, ids)) no("the detail rows are not the data sets of the table")
  if (!all(r2$pass) || any(!startsWith(r2$verdict, "within the bound (R2 judged by size")) || any(nzchar(r2$differ))) no("a row of the table is not a pass of the reading by size")
  if (any(is.na(num(dt$bound)) | num(dt$bound) != bound)) no("a detail row does not carry the bound")
  if (any(is.na(dt$ruling_sha256) | dt$ruling_sha256 != ruling_sha)) no("a detail row does not carry the ruling's sha256")
  inb <- function(v) !is.na(num(v)) & num(v) <= bound
  if (!all(inb(dt$map_max_ratio)) || !all(inb(dt$ref_max_ratio))) no("a ratio of the map or the reference set is missing or above the bound")
  fk <- dt$f0_kind; if (!all(fk %in% c("number", "text"))) no("the kind of f0 is not number or text")
  if (any(fk == "number" & !inb(dt$f0_max_ratio)) || any(fk == "text" & (is.na(num(dt$f0_n_differ)) | num(dt$f0_n_differ) != 0))) no("f0 is missing, above the bound or differs as text")
  if (any(is.na(dt$n_map_new) | is.na(dt$n_map_old) | dt$n_map_new != dt$n_map_old | is.na(dt$n_ref_new) | is.na(dt$n_ref_old) | dt$n_ref_new != dt$n_ref_old | dt$n_map_new == "NA" | dt$n_ref_new == "NA")) no("the numbers of karyotypes differ or are missing")
  if (any(dt$map_finite_pattern_differs != "FALSE" | dt$ref_fitness_finite_pattern_differs != "FALSE")) no("a finite pattern differs")
  if (any(!is.na(dt$other_fields) & nzchar(dt$other_fields))) no("another field differs")
  list(ok = !length(why), why = paste(why, collapse = "; "))
}
# L2D_C.F5r2_fix (end)
# The reading of R2 by size (--checks --tag r2size). Items 1 to 3 of the ruling on the T rows of the check table; one line per data set; exit 1 when one does not pass.
kl2f_sc_r2size <- function(A, study, root, run2, out) {
  sha_rul <- kl2f_r2s_ruling(study)
  if (!is.null(A$node_kinds)) stop(sprintf("refused: --tag %s takes no --node-kinds: R2 is judged by size, not by the kind of node (%s)", KR2S$tag, KR2S$ruling), call. = FALSE)
  tab <- kl2f_read_task_table(A$tasks %||% file.path(out, KL2F$tables[["check"]]))
  tab <- tab[tab$method == "ref_true_landscape", , drop = FALSE]
  ff <- file.path(out, sprintf("l2d_cpl_fc_checks_%s.tsv", KR2S$tag)); fd <- file.path(out, sprintf("l2d_cpl_fc_checks_%s_detail.tsv", KR2S$tag))
  if (file.exists(ff) || file.exists(fd)) stop(sprintf("refused: %s or %s exists (a reading is never overwritten)", basename(ff), basename(fd)), call. = FALSE)
  if (nrow(tab) != KL2F$n_check_sets || anyDuplicated(tab$dataset_id)) stop(sprintf("refused: the check table holds %d T row(s) of %d data set(s); %d data sets are asked, and one miss in any of them is a stop (%s)", nrow(tab), length(unique(tab$dataset_id)), KL2F$n_check_sets, KR2S$ruling), call. = FALSE)
  croot <- file.path(root, "fc_check")
  fmt <- function(x) if (length(x) != 1L || is.na(x)) "NA" else format(x, digits = 3)
  rows <- list(); det <- list(); lines <- character(0)
  for (i in seq_len(nrow(tab))) {
    p <- tab[i, ]; rate <- p$rate_id; d <- p$dataset_id
    ours <- kl2f_info(croot, "ref_true_landscape", rate, kn_run2_fc_id(d, "ref_true_landscape", "both", "none")); old <- kl2f_info(run2, "ref_true_landscape", rate, kl2f_e_fc_id(d, p$arm, rate, "T"))
    tf <- kl2f_target_file(croot, rate, d); tk <- kl2f_target_file(run2, rate, d)
    kn_run2_assert_guard()
    no <- list(ok = FALSE, n_new = NA_integer_, n_old = NA_integer_, n_differ = NA_integer_, max_abs = NA_real_, max_ratio = NA_real_, finite_differs = NA, why = "")
    mp <- no; tr <- list(ok = FALSE, other = character(0), ref = no, f0 = no, f0_kind = NA_character_); fields <- character(0); gone <- character(0)
    if (!(kl1f_done(ours) && kl1f_done(old))) gone <- "a forecast record is missing or not completed"
    else if (!(file.exists(tf) && file.exists(tk))) gone <- "a target record is missing"
    else {
      f <- ours$rec; k <- old$rec
      mp <- kl2f_r2s_map(f$map, k$map)
      f$map <- NULL; k$map <- NULL; f$fit_ids <- NULL; k$fit_ids <- NULL      # the fields R2 compares are kl1f_item_r's (package E's list); the map is read above, fit_ids is left out as before
      fields <- kl1f_item_r(f, k)$differ
      tr <- kl2f_r2s_target(readRDS(tf), readRDS(tk))
    }
    pass <- !length(gone) && isTRUE(mp$ok) && !length(fields) && isTRUE(tr$ok)
    differ <- c(if (length(gone)) "record", if (!length(gone) && !isTRUE(mp$ok)) "map", fields, tr$other, if (!length(gone) && !isTRUE(tr$ref$ok)) "target:ref_set$fitness", if (!length(gone) && !isTRUE(tr$f0$ok)) "target:f0")
    verdict <- if (pass) sprintf("within the bound (R2 judged by size, %s)", basename(KR2S$ruling)) else sprintf("STOP: R2 by size: %s", paste(c(gone, unique(differ)), collapse = ", "))
    rows[[i]] <- data.frame(item = "R2", dataset_id = d, arm = "both", pass = pass, verdict = verdict, differ = paste(unique(differ), collapse = ","), node_new = ours$node, node_old = old$node, kind_new = NA_character_, kind_old = NA_character_, task = p$task, stringsAsFactors = FALSE)
    det[[i]] <- data.frame(dataset_id = d, task = p$task, n_map_new = mp$n_new, n_map_old = mp$n_old, n_ref_new = tr$ref$n_new, n_ref_old = tr$ref$n_old,
                           map_n_differ = mp$n_differ, map_max_abs = mp$max_abs, map_max_ratio = mp$max_ratio, ref_n_differ = tr$ref$n_differ, ref_max_abs = tr$ref$max_abs, ref_max_ratio = tr$ref$max_ratio,
                           f0_kind = tr$f0_kind, f0_n_differ = tr$f0$n_differ, f0_max_abs = tr$f0$max_abs, f0_max_ratio = tr$f0$max_ratio, map_finite_pattern_differs = mp$finite_differs, ref_fitness_finite_pattern_differs = tr$ref$finite_differs,
                           other_fields = paste(unique(c(if (length(gone)) "record", fields, tr$other)), collapse = ","), bound = KR2S$bound, ruling_sha256 = sha_rul, pass = pass, stringsAsFactors = FALSE)   # L2D_C.F5r2_fix: the ruling's sha256 in every detail row
    lines <- c(lines, sprintf("R2 by size %s: %s | map %s/%s karyotypes, %s differ, largest %s (ratio %s) | reference set %s/%s, %s differ, largest %s (ratio %s) | f0 (%s) %s differ, ratio %s | finite pattern differs: map %s, reference set %s | other fields: %s",
                              d, if (pass) "PASS" else "FAIL", fmt(mp$n_new), fmt(mp$n_old), fmt(mp$n_differ), fmt(mp$max_abs), fmt(mp$max_ratio), fmt(tr$ref$n_new), fmt(tr$ref$n_old), fmt(tr$ref$n_differ), fmt(tr$ref$max_abs), fmt(tr$ref$max_ratio),
                              fmt(tr$f0_kind), fmt(tr$f0$n_differ), fmt(tr$f0$max_ratio), fmt(mp$finite_differs), fmt(tr$ref$finite_differs), if (length(c(gone, fields, tr$other))) paste(c(gone, fields, tr$other), collapse = ",") else "none"))
  }
  x <- do.call(rbind, rows); dt <- do.call(rbind, det)
  kl2f_sc_write(x, ff); kl2f_sc_write(dt, fd)
  kl2f_sc_write(stats::aggregate(list(n = rep(1L, nrow(x)), n_pass = as.integer(x$pass)), list(item = x$item), sum), sub("\\.tsv$", "_summary.tsv", ff))
  for (ln in lines) kl2f_sc_say("%s", ln)
  mx <- function(v) if (any(is.finite(v))) max(v[is.finite(v)]) else NA_real_
  kl2f_sc_say("R2 by size: %d data set(s), %d pass (bound %g of |new - old| / max(1, |old|); ruling %s, sha256 %s); largest ratio: map %s, reference set %s, f0 %s", nrow(x), sum(x$pass), KR2S$bound, KR2S$ruling, sha_rul, fmt(mx(dt$map_max_ratio)), fmt(mx(dt$ref_max_ratio)), fmt(mx(dt$f0_max_ratio)))
  if (any(!x$pass)) { kl2f_sc_say("STOP S-CF: %d data set(s) of R2 not passed (by size): %s", sum(!x$pass), paste(x$dataset_id[!x$pass], collapse = ", ")); return(invisible(1L)) }
  invisible(0L)
}
# L2D_C.F5r2 (end)
# L2D_C.F3 (begin; replaces lines 255-271 of the original; the checks R1, R2 and S)
# The checks R1, R2 and S of note 6 on the stored data sets of the check table. R1: the forecast of the stored default fit made again (F-L2d-K0, under <label>/fc_check) against package E's K0 on the eleven fields of
# kl1f_item_r. R2: T made again with the patched landscape code against package E's T on the same fields without fit_ids, and every field of the target record, identical(). S: our unit measures on these records against package E's
# stored scores, under the tolerance set of the study. The node rule: a difference between two nodes of one kind is a stop; between two kinds the row must be done again on the stored side's kind (open, not passed).
# L2D_C.F4_fix (begin; the checks R1, R2 and S of the fix round, replacing kl2f_sc_checks of the first version)
# R1 and S: a difference is a stop on any kind of node (audit 20; the node rule is for R2 and C1 only). R2 has three readings, each into a table of its own (audit 7d, 23): reading 1 (no tag), `--tag kinds --node-kinds F`
# (R2 only: the difference between two kinds of node becomes `OPEN`), and `--tag r2rerun --node-kinds F` (R2 of the open data sets, read from <label>/fc_check/r2rerun/, made on a node of the stored side's kind). The files for the
# commands are written beside: the node names (for hpc/l2d_form_nodekinds.sh; one name per line), the open data sets with their task numbers, and one list of task numbers per kind of the stored side's node. `unknown` is a stop.
kl2f_sc_checks <- function(A, study, root, run2, out) {
  tab <- kl2f_read_task_table(A$tasks %||% file.path(out, KL2F$tables[["check"]]))
  tag <- A$tag %||% ""
  if (!(tag %in% c("", "kinds", KL2F$check_sub))) stop(sprintf("--tag is kinds or %s", KL2F$check_sub), call. = FALSE)
  croot <- if (tag == KL2F$check_sub) file.path(root, "fc_check", KL2F$check_sub) else file.path(root, "fc_check")
  ff <- file.path(out, sprintf("l2d_cpl_fc_checks%s.tsv", if (nzchar(tag)) paste0("_", tag) else ""))
  if (file.exists(ff)) stop(sprintf("refused: %s exists (a reading is never overwritten; use --tag kinds or --tag %s for a later reading)", ff, KL2F$check_sub), call. = FALSE)
  kinds <- if (!is.null(A$node_kinds)) kl2f_read_plain_tsv(kl2f_abs(A$node_kinds, study), c("node", "kind")) else NULL
  if (nzchar(tag) && is.null(kinds)) stop(sprintf("--tag %s needs --node-kinds (the kinds of the nodes)", tag), call. = FALSE)
  kind_of <- function(n) kl2f_kind_of(kinds, n)
  if (nzchar(tag)) tab <- tab[tab$method == "ref_true_landscape", , drop = FALSE]
  if (tag == KL2F$check_sub) {
    of <- file.path(out, "l2d_cpl_fc_checks_open_r2.tsv"); if (!file.exists(of)) stop(sprintf("--tag %s needs %s (the open data sets of the reading with --tag kinds)", tag, basename(of)), call. = FALSE)
    tab <- tab[tab$dataset_id %in% kl2f_read_plain_tsv(of, "dataset_id")$dataset_id, , drop = FALSE]
  }
  if (!nrow(tab)) kl2f_defect("the check table has no row for this reading", "S-CF")
  # R1 and S: identical or a stop. R2: identical; the node rule (a difference between two kinds is OPEN; the same kind, an unknown kind: a stop; no kinds given: KINDS, the kinds are asked for first)
  verdict_stop <- function(same) if (isTRUE(same)) "identical" else "STOP: a difference in R1 or S is a stop on any kind of node (the node rule is for R2 and C1)"
  verdict_r2 <- function(same, n_new, n_old) {
    # L2D_C.F4_fix2 (begin; N1: the nodes were looked up before this (a node that is not in the kinds file never gets here); the texts say what is wrong)
    if (isTRUE(same)) return(if (tag == KL2F$check_sub) { kn <- kind_of(n_new); ko <- kind_of(n_old)
      if (is.na(kn) || is.na(ko)) "STOP: the kind of a node cannot be found (a node that Slurm no longer knows is `unknown`)" else if (identical(kn, ko)) "identical on a node of the stored side's kind"
      else sprintf("STOP: the rerun ran on a node of kind %s, not of the stored side's kind %s", kn, ko) } else "identical")
    # L2D_C.F4_fix2 (end)
    if (tag == KL2F$check_sub) return("STOP: different on the stored side's kind too")
    if (is.null(kinds)) return("KINDS: a difference; the kinds of the two nodes are needed (hpc/l2d_form_nodekinds.sh on the node names of the _nodes.txt file)")
    kn <- kind_of(n_new); ko <- kind_of(n_old)
    if (is.na(kn) || is.na(ko)) "STOP: the kind of a node cannot be found (a node that Slurm no longer knows is `unknown`)" else if (identical(kn, ko)) "STOP: the same kind of node and a difference" else "OPEN: do the row again on the stored side's kind (fc_check/r2rerun)"
  }
  miss <- character(0)   # L2D_C.F4_fix2: the nodes that the kinds file does not hold (N1)
  rows <- list(); add <- function(item, d, a, same, differ, n_new, n_old, v) rows[[length(rows) + 1L]] <<- data.frame(item = item, dataset_id = d, arm = a, pass = isTRUE(same) && !grepl("^(STOP|KINDS|OPEN)", v), verdict = v,
                                                                                                         differ = paste(differ, collapse = ","), node_new = n_new, node_old = n_old, kind_new = kind_of(n_new), kind_old = kind_of(n_old), task = NA_integer_, stringsAsFactors = FALSE)
  for (i in seq_len(nrow(tab))) {
    p <- tab[i, ]; rate <- p$rate_id; d <- p$dataset_id; a <- p$arm
    if (p$method == "karst") {
      ours <- kl2f_info(croot, "karst", rate, kl2f_fc_id(d, a, rate, KL2F$k0_member)); old <- kl2f_info(run2, "karst", rate, kl2f_e_fc_id(d, a, rate, "K0"))
      r <- if (kl1f_done(ours) && kl1f_done(old)) kl1f_item_r(ours$rec, old$rec) else list(ok = FALSE, differ = "a record is missing or not completed")
      add("R1", d, a, r$ok, r$differ, ours$node, old$node, verdict_stop(r$ok))
      member <- "K0"
    } else {
      ours <- kl2f_info(croot, "ref_true_landscape", rate, kn_run2_fc_id(d, "ref_true_landscape", "both", "none")); old <- kl2f_info(run2, "ref_true_landscape", rate, kl2f_e_fc_id(d, a, rate, "T"))
      r <- if (kl1f_done(ours) && kl1f_done(old)) { f <- ours$rec; k <- old$rec; f$fit_ids <- NULL; k$fit_ids <- NULL; kl1f_item_r(f, k) } else list(ok = FALSE, differ = "a record is missing or not completed")
      tf <- kl2f_target_file(croot, rate, d); tk <- kl2f_target_file(run2, rate, d)
      kn_run2_assert_guard()
      tg_same <- file.exists(tf) && file.exists(tk) && identical(readRDS(tf), readRDS(tk))
      # L2D_C.F4_fix2 (begin; N1: the rerun's node is a node of the commands' own choosing (--constraint names a kind, not a node): a node that the kinds file does not hold is looked up, it is not "of another kind")
      if (!is.null(kinds) && (tag == KL2F$check_sub || !isTRUE(r$ok && tg_same))) { m_ <- kl2f_nodes_missing(kinds, c(ours$node, old$node)); if (length(m_)) { miss <- union(miss, m_); next } }   # also in a reading without a tag that is given the kinds
      # L2D_C.F4_fix2 (end)
      add("R2", d, "both", r$ok && tg_same, c(r$differ, if (!tg_same) "target record"), ours$node, old$node, verdict_r2(r$ok && tg_same, ours$node, old$node))
      rows[[length(rows)]]$task <- p$task
      member <- "T"
    }
    if (nzchar(tag)) next
    # S: our unit measures on our record against the stored target, compared with package E's stored score of the same member
    tk <- kl2f_target_file(run2, rate, d); kn_run2_assert_guard()
    if (kl1f_done(ours) && kl1f_done(old) && file.exists(tk)) {
      target <- readRDS(tk); th <- ke4_target_horizons(target)
      st <- kl2f_read_stored(run2, member, rate, old$forecast_id)
      if (!is.null(st$units)) {
        s <- kl1f_item_s(kl2f_units_of(ours$rec, target, th$scored), st$units)
        ok_s <- s$n_compared > 0L && s$n_equal == s$n_compared
        add("S", d, if (member == "T") "both" else a, ok_s, if (s$n_equal < s$n_compared) "unit measures" else character(0), ours$node, old$node, verdict_stop(ok_s))
      } else add("S", d, a, FALSE, "no stored score record", ours$node, old$node, verdict_stop(FALSE))
    } else add("S", d, a, FALSE, "a record or the target is missing", NA_character_, NA_character_, verdict_stop(FALSE))
  }
  # L2D_C.F4_fix2 (begin; N1: nodes that are not in the kinds file: written, the next command named, exit 10; nothing of this reading is written, so that it can be made again)
  if (length(miss)) return(invisible(kl2f_nodes_missing_report(miss, file.path(out, sprintf("l2d_cpl_fc_checks_%s_nodes_missing.txt", if (nzchar(tag)) tag else "first")), kl2f_abs(A$node_kinds, study), study, sprintf("the R2 reading %s", if (nzchar(tag)) paste("--tag", tag) else "without a tag"))))
  # L2D_C.F4_fix2 (end)
  x <- do.call(rbind, rows)
  kl2f_sc_write(x, ff)
  s <- stats::aggregate(list(n = rep(1L, nrow(x)), n_pass = as.integer(x$pass)), list(item = x$item), sum)
  kl2f_sc_write(s, sub("\\.tsv$", "_summary.tsv", ff))
  for (i in seq_len(nrow(s))) kl2f_sc_say("check %s: %d row(s), %d identical", s$item[i], s$n[i], s$n_pass[i])
  # the files for the commands
  kk <- x[x$item == "R2" & grepl("^KINDS", x$verdict), , drop = FALSE]
  if (nrow(kk)) writeLines(sort(unique(c(kk$node_new, kk$node_old)[!is.na(c(kk$node_new, kk$node_old))]), method = "radix"), file.path(out, "l2d_cpl_fc_checks_nodes.txt"))
  oo <- x[x$item == "R2" & grepl("^OPEN", x$verdict), , drop = FALSE]
  if (nrow(oo)) {
    kl2f_sc_write(oo[, c("dataset_id", "task", "node_new", "node_old", "kind_old")], file.path(out, "l2d_cpl_fc_checks_open_r2.tsv"))
    idx <- list()
    for (k in sort(unique(oo$kind_old), method = "radix")) {
      lf <- file.path(out, sprintf("l2d_cpl_fc_checks_open_r2_%s.txt", gsub("[^A-Za-z0-9]+", "_", k))); tk <- oo$task[oo$kind_old == k]
      writeLines(paste(sort(tk), collapse = ","), lf); idx[[length(idx) + 1L]] <- data.frame(kind = k, list_file = kl2f_rel(study, lf), n = length(tk), stringsAsFactors = FALSE)   # L2D_C.F4_fix2: relative to the study folder (N2)
    }
    kl2f_sc_write(do.call(rbind, idx), file.path(out, "l2d_cpl_fc_checks_open_r2_index.tsv"))
  }
  stops <- !x$pass & !grepl("^(KINDS|OPEN)", x$verdict)
  if (any(stops)) { kl2f_sc_say("STOP S-CF: %d check row(s) not passed: %s", sum(stops), paste(unique(x$verdict[stops]), collapse = " | ")); return(invisible(1L)) }
  if (any(!x$pass)) kl2f_sc_say("%d R2 row(s) go on to the next reading (KINDS or OPEN): not a pass yet, not a stop", sum(!x$pass))
  invisible(0L)
}
# L2D_C.F4_fix (end)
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
    t4 <- kl2f_trigger4_by_member(um, dm, tab$variant)   # L2D_C.F3   # L2D_C.F4_fix: one share per member (audit 8)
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
  # L2D_C.F4_fix (begin; audit 17: the units table is compared with the option's number: one option, its data sets, its timing stage and its forms; 5 of 54 planned data sets gave tables with exit 0)
  opt_name <- unique(as.character(units$option)); if (length(opt_name) != 1L || is.na(opt_name)) kl2f_defect("the units table names no option or more than one", "S-CF")
  o_plan <- kl2f_option(opt_name)
  if (nrow(units) != o_plan$n_datasets || sum(units$stage == "timing") != o_plan$n_timing)
    kl2f_defect(sprintf("the units table has %d data sets (%d of the timing stage); option %s plans %d (%d)", nrow(units), sum(units$stage == "timing"), opt_name, o_plan$n_datasets, o_plan$n_timing), "S-CF")
  if (!identical(unique(as.character(units$forms)), paste(o_plan$forms, collapse = ";"))) kl2f_defect("the units table's forms are not the option's", "S-CF")
  # L2D_C.F4_fix (end)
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
  # L2D_C.F4_fix (begin; audit 17: the classification must name every PLANNED table of the option, not only those that exist)
  planned_tabs <- kl2f_planned_tables(opt_name); miss_tabs <- planned_tabs[!file.exists(file.path(out, KL2F$tables[planned_tabs]))]
  run_tabs <- setdiff(planned_tabs, miss_tabs)
  # L2D_C.F4_fix (end)
  cl_tables <- if (!is.null(A$classes_file) && file.exists(kl2f_abs(A$classes_file, study))) kl2f_read_plain_tsv(kl2f_abs(A$classes_file, study))$table else character(0)
  ready <- list(class_table = length(run_tabs) > 0L && !length(miss_tabs) && all(run_tabs %in% cl_tables), checks_open = TRUE, stop_open = FALSE, pending = NULL)   # L2D_C.F4_fix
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
  # L2D_C.F4_fix (begin; audit 6, 13, 15: the check tables themselves with the full counts of the option; the kept lists of stage 1 through the guard; the set-level axis table, one value per base and level)
  cstate <- kl2f_checks_state(out, units, opt_name, if (is.null(A$probe_table)) NULL else kl2f_abs(A$probe_table, study), if (is.null(A$refcheck_dir)) NULL else kl2f_abs(A$refcheck_dir, study), if (is.null(A$checks_dir)) NULL else kl2f_abs(A$checks_dir, study), study)   # L2D_C.F5r2: the study folder, for the ruling file
  ready$checks_open <- cstate$open
  # L2D_C.F4_fix2 (begin; S3: the kept split and trend 1 against the set level are asked for unless the call says in so many words that they are left out)
  if (is.null(A$kept_dir) && !A$without_kept) stop("--tables needs --kept-dir (stage 1's kept lists) or --without-kept: without it the kept split would be left out silently", call. = FALSE)
  if (is.null(A$axis_file) && !A$without_axis) stop("--tables needs --set-axis-file (prefit_axis.tsv) or --without-set-axis: without it trend 1 against the set level would be left out silently", call. = FALSE)
  if ((!is.null(A$kept_dir) && A$without_kept) || (!is.null(A$axis_file) && A$without_axis)) stop("--kept-dir and --without-kept (or --set-axis-file and --without-set-axis) name the same input twice: say one", call. = FALSE)
  # L2D_C.F4_fix2 (end)
  kept <- if (!is.null(A$kept_dir)) kl2f_read_kept(kl2f_abs(A$kept_dir, study)) else NULL
  set_axis <- if (!is.null(A$axis_file)) kl2f_read_set_axis(kl2f_abs(A$axis_file, study)) else NULL
  # L2D_C.F4_fix (end)
  res <- kl2f_assemble(recs, units, ready, kept, set_axis)
  res$checks <- c(res$checks, plan_note, sprintf("protocol hash file %s: %d file(s) compared, all equal", KL2F$protocol, n_prot), sprintf("unit records read from %s", basename(kl2f_units_dir(root, A$units_tag))),
                  sprintf("state: class table %s%s, standing stop %s (triggers held: %s), checks of section 6 %s", if (ready$class_table) "present" else "MISSING", if (length(miss_tabs)) sprintf(" (planned table(s) missing: %s)", paste(miss_tabs, collapse = ", ")) else "",   # L2D_C.F4_fix
                          if (ready$stop_open) "OPEN" else "not open", holds, if (ready$checks_open) "OPEN or incomplete" else "all passed"),   # L2D_C.F4_fix
                  paste("checks of section 6:", cstate$lines),   # L2D_C.F4_fix   # L2D_C.F4_fix2
                  if (A$without_kept) "the kept split is LEFT OUT: the call said --without-kept", if (A$without_axis) "trend 1 against the set level is LEFT OUT: the call said --without-set-axis")   # L2D_C.F4_fix2
  files <- kl2f_write_outputs(res, sdir, ids = unique(units$dataset_id))   # L2D_C.F3
  # L2D_C.F4_fix (begin; the tables job writes the sha256 of every input it read, the kept lists and the axis table included: they exist only after the fits and are not in the protocol file)
  inp <- c(A$units_table, A$classes_file, A$failed_share_file, A$stop_file, A$axis_file, if (!is.null(A$kept_dir)) file.path(A$kept_dir, KL2F$groups, "l2d_datasets.tsv"),
           file.path(out, c("l2d_cpl_fc_checks.tsv", "l2d_cpl_fc_checks_kinds.tsv", "l2d_cpl_fc_checks_r2rerun.tsv", "l2d_cpl_fc_checks_r2size.tsv", "l2d_cpl_fc_checks_r2size_detail.tsv", "l2d_cpl_fc_probe.tsv")), file.path(study, KR2S$ruling))   # L2D_C.F5r2: the reading by size and the ruling file
  inp <- inp[file.exists(vapply(inp, kl2f_abs, "", study = study))]   # L2D_C.F4_fix: only the files that exist (the optional readings may not)
  # L2D_C.F4_fix (end)
  mani <- rbind(data.frame(role = "input", file = vapply(inp, function(z) basename(z), ""), sha256 = vapply(inp, function(z) if (file.exists(kl2f_abs(z, study))) kn_run2_sha256(kl2f_abs(z, study)) else NA_character_, ""), stringsAsFactors = FALSE),
                data.frame(role = "output", file = basename(files), sha256 = vapply(files, kn_run2_sha256, ""), stringsAsFactors = FALSE),   # L2D_C.F3
                data.frame(role = "code_hash", file = "the files of kl2f_code_files(score), Ver3 names", sha256 = kl2f_code_hash(study, "score"), stringsAsFactors = FALSE),   # L2D_C.F4_fix2: R6   # L2D_C.F5r2: the name   # L2D_C.F5r2_fix: remark 4: the name says what the hash is over
                data.frame(role = "code_file", file = "R/kn_l2d_cpl_fc_score_Ver4.R", sha256 = digest::digest(file = file.path(study, "R", "kn_l2d_cpl_fc_score_Ver4.R"), algo = "sha256"), stringsAsFactors = FALSE),   # L2D_C.F5r2: this file's own sha256 (the hash above is that of the Ver3 list's files)
                data.frame(role = "note", file = "design/D2d_COUPLING_FC_r4.md", sha256 = KL2F$note_sha256, stringsAsFactors = FALSE))
  kn_run2_write_tsv(mani, file.path(sdir, "manifest.tsv"))   # L2D_C.F3
  kl2f_sc_say("tables written under %s: %s", sdir, paste(basename(files), collapse = ", "))   # L2D_C.F3
  for (ln in res$first_lines) kl2f_sc_say("%s", ln)
  for (ln in res$checks) kl2f_sc_say("  %s", ln)   # L2D_C.F3
  # L2D_C.F4_fix2 (begin; R5: the tables are written with `not_readable` when a check is incomplete (note 5.2); the job then exits non-zero, after writing them, with a line that names what is missing)
  if (isTRUE(ready$checks_open)) { kl2f_sc_say("STOP S-CF: the tables are written under %s, but the checks of section 6 are not complete or not all passed, so every row F is `not_readable`. Missing: %s", sdir, paste(cstate$missing, collapse = " | ")); return(invisible(KL2F$exit_incomplete)) }
  # L2D_C.F4_fix2 (end)
  invisible(0L)   # L2D_C.F3
}   # L2D_C.F3
# L2D_C.F3 (end)

# L2D_C.F4_fix (begin; audit 6, 7, 17: the readings of the references' checks put together, and the check state that --tables asks for)
# The readings of C1 to C4 (R/kn_l2d_cpl_fc_refcheck_Ver3.R) of one slot put together: the tables `l2d_cpl_fc_refcheck_<slot>_<K>_of_<N>.tsv` for K = 1..N (all parts, each once), then the readings with a tag (`kinds`, then `second`), which   # L2D_C.F4_fix2
# replace the rows of the data sets they name. Asked for (note 6): a C4 row for every data set of the slot, C1 and C3 for every USABLE one, the population rows of C3, C2 as many as the slot has (condition, simulator) cells; every row a
# pass; and the bound of the node rule: at most floor(2% of all T checked) rows may have needed it, all parts together. Returns list(ok, table, lines). `units`: the units table (read through the guard) of the slot.
kl2f_refcheck_collect <- function(out, units, slot = "all") {
  if (slot == "first") units <- units[units$stage == "timing", , drop = FALSE]
  lines <- character(0); say <- function(...) lines <<- c(lines, sprintf(...)); bad <- FALSE; no <- function(...) { bad <<- TRUE; say(...) }
  fs <- list.files(out, pattern = sprintf("^l2d_cpl_fc_refcheck_%s_[0-9]+_of_[0-9]+(_kinds|_second)?\\.tsv$", slot))
  if (!length(fs)) return(list(ok = FALSE, table = NULL, lines = sprintf("no refcheck table of the %s slot in %s", slot, out)))
  m <- regmatches(fs, regexec(sprintf("^l2d_cpl_fc_refcheck_%s_([0-9]+)_of_([0-9]+)(_kinds|_second)?\\.tsv$", slot), fs))
  K <- as.integer(vapply(m, `[`, "", 2L)); N <- as.integer(vapply(m, `[`, "", 3L)); tg <- sub("^_", "", vapply(m, `[`, "", 4L))
  first <- tg == ""
  if (length(unique(N[first])) != 1L) return(list(ok = FALSE, table = NULL, lines = "the first readings do not agree on the number of parts"))
  parts <- sort(K[first]); if (!identical(parts, seq_len(N[first][1L]))) return(list(ok = FALSE, table = NULL, lines = sprintf("the parts of the first reading are %s, not 1 to %d (each once)", paste(parts, collapse = ","), N[first][1L])))
  rd <- function(f) kl2f_read_plain_tsv(file.path(out, f))
  x <- do.call(rbind, lapply(fs[first][order(K[first])], rd)); x$stage <- "first"
  for (t in c("kinds", "second")) for (f in fs[tg == t]) {
    y <- rd(f); y$stage <- t; key <- paste(y$item, y$dataset_id)
    if (!all(key %in% paste(x$item, x$dataset_id))) return(list(ok = FALSE, table = NULL, lines = sprintf("%s names a row that no earlier reading has", f)))
    x <- rbind(x[!(paste(x$item, x$dataset_id) %in% key), , drop = FALSE], y[, names(x), drop = FALSE])
  }
  x$pass <- x$pass == "TRUE"; x$usable <- x$usable %in% "TRUE"
  if (anyDuplicated(paste(x$item, x$dataset_id))) no("a row (item, data set) appears twice after the readings are put together")
  ids <- sort(units$dataset_id, method = "radix"); c4 <- x[x$item == "C4", , drop = FALSE]
  if (!identical(sort(c4$dataset_id, method = "radix"), ids)) no("C4: the rows are not the data sets of the slot (%d rows, %d data sets planned)", nrow(c4), length(ids))
  use <- sort(c4$dataset_id[c4$usable], method = "radix")
  for (it in c("C1", "C3")) { r <- x[x$item == it & !grepl("^population:", x$dataset_id), , drop = FALSE]; if (!identical(sort(r$dataset_id, method = "radix"), use)) no("%s: %d rows for %d usable data sets", it, nrow(r), length(use)) }
  pr <- x$dataset_id[x$item == "C3" & grepl("^population:", x$dataset_id)]
  if (!identical(sort(sub("^population:", "", pr), method = "radix"), sort(unique(units$population_id), method = "radix"))) no("C3: the population rows are not the populations of the slot (%d rows, %d populations)", length(pr), length(unique(units$population_id)))
  n_c2 <- nrow(unique(units[, c("condition_id", "generator")])); if (sum(x$item == "C2") != n_c2) no("C2: %d rows, %d (condition, simulator) cells in the slot", sum(x$item == "C2"), n_c2)
  # L2D_C.F4_fix2 (begin; S1: a row that waits for the next reading (KINDS: the kinds of its nodes; OPEN: the second half) is not a stop; every other row that is not passed is. The bound counts the differences that need the node rule, the KINDS rows too)
  wt <- !x$pass & grepl("^(KINDS|OPEN)", x$verdict); n_wait <- sum(wt)
  if (any(!x$pass & !wt)) no("%d row(s) are not passed: %s", sum(!x$pass & !wt), paste(unique(x$verdict[!x$pass & !wt]), collapse = " | "))
  c1 <- x[x$item == "C1", , drop = FALSE]; needed <- sum(grepl("^(ok after|OPEN|KINDS)", c1$verdict)); bound <- kl2f_node_bound(nrow(c1))
  # L2D_C.F4_fix2 (end)
  if (needed > bound) no("the node rule was needed for %d of %d T, above the bound floor(%d%% of all T checked) = %d", needed, nrow(c1), KL2F$node_rerun_pct, bound)
  say("refcheck %s slot: %d part(s); %d data sets, %d usable; C1 %d, C2 %d, C3 %d + %d population row(s), C4 %d; the node rule was needed for %d of %d T (bound %d)", slot, N[first][1L], length(ids), length(use), nrow(c1), sum(x$item == "C2"),
      sum(x$item == "C3") - length(pr), length(pr), nrow(c4), needed, nrow(c1), bound)
  if (!bad && n_wait > 0L) say("WAITING: %d row(s) wait for the next reading (%d KINDS: the kinds of their nodes; %d OPEN: the second half on the stored side's kind); the bound holds (%d of %d T, bound %d); nothing is a stop; go on with the commands, then collect again", n_wait, sum(grepl("^KINDS", x$verdict[wt])), sum(grepl("^OPEN", x$verdict[wt])), needed, nrow(c1), bound)   # L2D_C.F4_fix2
  list(ok = !bad && n_wait == 0L, waiting = !bad && n_wait > 0L, table = x, lines = lines)   # L2D_C.F4_fix2
}
# The state of the checks of section 6 for --tables (audit 6): the check tables THEMSELVES with the full counts of the option, not a file put together by hand. Returns list(open, lines): open is TRUE unless every item is complete and passed.
kl2f_checks_state <- function(out, units, option, probe_file = NULL, refcheck_dir = NULL, checks_dir = NULL, study = NULL) {   # L2D_C.F5r2
  exp <- kl2f_expected_counts(option); lines <- character(0); open <- FALSE; missing <- character(0)   # L2D_C.F4_fix2: the lines of the items that are not complete or not passed (R5)
  chk <- function(ok, ...) { if (!isTRUE(ok)) open <<- TRUE; lines <<- c(lines, sprintf(...)); if (!isTRUE(ok)) missing <<- c(missing, sprintf(...)) }   # L2D_C.F4_fix2
  cd <- checks_dir %||% out; r1_ids <- NULL   # L2D_C.F5r2_fix: M1: the data sets of R1's rows
  f1 <- file.path(cd, "l2d_cpl_fc_checks.tsv")
  if (!file.exists(f1)) chk(FALSE, "R1, R2, S: %s is missing", basename(f1))
  else {
    x <- kl2f_read_plain_tsv(f1); x$pass <- x$pass == "TRUE"
    r1_ids <- unique(x$dataset_id[x$item == "R1"])   # L2D_C.F5r2_fix: M1
    for (it in c("R1", "S")) chk(sum(x$item == it) == exp[[it]] && all(x$pass[x$item == it]), "%s: %d row(s) asked %d, %d passed", it, sum(x$item == it), exp[[it]], sum(x$pass[x$item == it]))
    # L2D_C.F5r2 (begin; R2 of the first reading (l2d_cpl_fc_checks.tsv), of the reading with the kinds and of the rerun reading no longer counts: it is read below from the reading by size)
    # L2D_C.F5r2 (end)
  }
  # L2D_C.F5r2 (begin; item 2 of the ruling: R2 is taken from the reading --checks --tag r2size: 8 data sets, every one passed, and the detail file beside it; an r2size table with fewer than 8 data sets is not enough)
  rs_f <- file.path(cd, sprintf("l2d_cpl_fc_checks_%s.tsv", KR2S$tag)); rs_d <- file.path(cd, sprintf("l2d_cpl_fc_checks_%s_detail.tsv", KR2S$tag))
  rul <- if (is.null(study)) "no study folder given" else tryCatch({ kl2f_r2s_ruling(study); TRUE }, error = function(e) conditionMessage(e))
  if (!isTRUE(rul)) chk(FALSE, "R2 judged by size: the ruling file is not usable (%s)", rul)
  if (!file.exists(rs_f) || !file.exists(rs_d)) chk(FALSE, "R2 judged by size: %s or %s is missing (the reading --checks --tag %s has not been made)", basename(rs_f), basename(rs_d), KR2S$tag)
  else {
    y <- kl2f_read_plain_tsv(rs_f); y$pass <- y$pass == "TRUE"; r2 <- y[y$item == "R2", , drop = FALSE]; dt <- kl2f_read_plain_tsv(rs_d)
    st2 <- kl2f_r2s_state_ok(r2, dt, r1_ids)   # L2D_C.F5r2_fix: M1: the 8 data sets of R1, the bound and the ruling's sha256 in every detail row, every ratio within the bound, the pass made again from the detail
    chk(nrow(r2) == exp$R2 && st2$ok,
        "R2 judged by size (ruling of 2026-12-21): %d data set(s) asked %d, %d passed%s", nrow(r2), exp$R2, sum(r2$pass), if (st2$ok) "" else paste0("; the table or its detail is not accepted: ", st2$why))   # L2D_C.F5r2_fix
    mxr <- function(v) { v <- suppressWarnings(as.numeric(v)); if (any(is.finite(v))) format(max(v[is.finite(v)]), digits = 3) else "NA" }
    lines <- c(lines, sprintf("R2 was judged by the size of the difference, not by identical() (Tao, 2026-12-21; %s): largest |new - old| / max(1, |old|): map %s, reference set %s, f0 %s (bound %g)", KR2S$ruling, mxr(dt$map_max_ratio), mxr(dt$ref_max_ratio), mxr(dt$f0_max_ratio), KR2S$bound))
  }
  # L2D_C.F5r2 (end)
  rc <- kl2f_refcheck_collect(refcheck_dir %||% out, units, "all"); chk(rc$ok, "C1 to C4: %s", paste(rc$lines, collapse = " | "))
  pf <- probe_file %||% file.path(out, "l2d_cpl_fc_probe.tsv")
  if (!file.exists(pf)) chk(FALSE, "probe: %s is missing", basename(pf))
  else { p <- kl2f_read_plain_tsv(pf); chk(nrow(p) == exp$probe && length(unique(p$dataset_id)) == exp$probe_data_sets && all(p$pass == "TRUE"), "probe: %d row(s) asked %d (%d data sets asked %d), %d passed", nrow(p), exp$probe, length(unique(p$dataset_id)), exp$probe_data_sets, sum(p$pass == "TRUE")) }
  list(open = open, lines = lines, missing = missing)   # L2D_C.F4_fix2
}
# The one table `--refcheck-collect` writes: the items, what was asked, what there is, what passed.
kl2f_sc_collect <- function(A, study, root, out) {
  if (is.null(A$units_table)) stop("--refcheck-collect needs --units-table (and --slot first|all)", call. = FALSE)
  slot <- A$slot %||% "all"; if (!(slot %in% c("first", "all"))) stop("--slot is first or all", call. = FALSE)
  units <- kl2f_read_task_table(kl2f_abs(A$units_table, study))
  r <- kl2f_refcheck_collect(kl2f_abs(A$refcheck_dir, study) %||% out, units, slot)
  for (ln in r$lines) kl2f_sc_say("%s", ln)
  if (!is.null(r$table)) kl2f_sc_write(stats::aggregate(list(n = rep(1L, nrow(r$table)), n_pass = as.integer(r$table$pass)), list(item = r$table$item), sum), file.path(out, sprintf("l2d_cpl_fc_refcheck_collect_%s.tsv", slot)))
  if (isTRUE(r$waiting)) return(invisible(KL2F$exit_waiting))   # L2D_C.F4_fix2: only rows that wait, the bound holds: the line above says so, exit 11 (not a stop, not complete)
  if (!r$ok) { kl2f_sc_say("STOP S-CF: the references' checks of the %s slot are not complete or not all passed", slot); return(invisible(1L)) }
  invisible(0L)
}
# L2D_C.F4_fix (end)
# L2D_C.F4_fix
# L2D_C.F4_fix (begin; remark 26 / audit "event half": a table of the CPU seconds per form, event-free and event apart, read right after slot 1's forms, so that the standing stop can be read)
# --seconds --tasks TABLE: for every row of a forecast table with a completed run record, the `seconds` of the record (the clock of the engine run); per form (variant) and group (cpl event-free, cpl-chr with the event, cpl-hng the twin):
# rows, completed, mean seconds, CPU hours per run, and the same relative to the price of note 8.1 (0.0258 CPU-h per form forecast, 0.1028 per T). Writes l2d_cpl_fc_seconds_<table>.tsv (no id) and prints it.
kl2f_sc_seconds <- function(A, study, root, run2, out) {
  if (is.null(A$tasks)) stop("--seconds needs --tasks TABLE (a forecast table)", call. = FALSE)
  tab <- kl2f_read_task_table(A$tasks)
  sec <- vapply(seq_len(nrow(tab)), function(i) { f <- kn_run2_out_file(root, tab[i, ]); rf <- paste0(f, ".run.tsv"); kn_run2_assert_guard(); if (!file.exists(rf)) return(NA_real_); r <- kn_run2_read_record(rf); if (!identical(kn_run2_record_value(r, "status") %in% c("ok", "partial", "error"), TRUE)) return(NA_real_); suppressWarnings(as.numeric(kn_run2_record_value(r, "seconds"))) }, 0)
  price <- if (all(tab$method == "ref_true_landscape")) 0.1028 else 0.0258
  keys <- paste(tab$variant, tab$group, sep = "|"); rows <- lapply(sort(unique(keys), method = "radix"), function(k) { i <- keys == k; s <- sec[i]
    data.frame(variant = tab$variant[i][1L], group = tab$group[i][1L], rows = sum(i), completed = sum(is.finite(s)), mean_seconds = if (any(is.finite(s))) mean(s, na.rm = TRUE) else NA_real_, max_seconds = if (any(is.finite(s))) max(s, na.rm = TRUE) else NA_real_,
               cpu_hours_per_run = if (any(is.finite(s))) mean(s, na.rm = TRUE) / 3600 else NA_real_, relative_to_note_8_1 = if (any(is.finite(s))) mean(s, na.rm = TRUE) / 3600 / price else NA_real_, stringsAsFactors = FALSE) })
  x <- do.call(rbind, rows); kl2f_sc_write(x, file.path(out, sprintf("l2d_cpl_fc_seconds_%s.tsv", sub("^tasks_l2d_cpl_fc_|\\.tsv$", "", gsub("^tasks_l2d_cpl_fc_|\\.tsv$", "", basename(A$tasks))))))
  cat(sprintf("%-12s %-8s %6s %9s %12s %12s %10s %10s\n", "form", "group", "rows", "completed", "mean s", "max s", "CPU-h/run", "x note")); for (i in seq_len(nrow(x))) cat(sprintf("%-12s %-8s %6d %9d %12.1f %12.1f %10.4f %10.2f\n", x$variant[i], x$group[i], x$rows[i], x$completed[i], x$mean_seconds[i], x$max_seconds[i], x$cpu_hours_per_run[i], x$relative_to_note_8_1[i]))
  invisible(0L)
}
# L2D_C.F4_fix (end)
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
  if (any(argv %in% c("--checks-file", "--kept-file"))) stop("refused: --checks-file and --kept-file are gone: --tables reads the check tables themselves (--checks-dir, --refcheck-dir, --probe-table) and stage 1's kept lists (--kept-dir); a file put together by hand is not accepted", call. = FALSE)   # L2D_C.F4_fix (audit 6, 13)
  study <- Sys.getenv("KN_STUDY")   # L2D_C.F3
  mode <- argv[1L]   # L2D_C.F3
  if (identical(mode, "--compare")) return(kl2f_sc_compare(argv[-1L]))   # L2D_C.F3
  if (is.na(mode) || !(mode %in% c("--presence", "--checks", "--probe", "--classify", "--tables", "--refcheck-collect", "--seconds"))) stop("usage: kn_l2d_cpl_fc_score_Ver4.R --presence|--checks|--probe|--classify KIND|--tables|--refcheck-collect|--seconds|--compare ...", call. = FALSE)   # L2D_C.F4_fix   # L2D_C.F4_fix2   # L2D_C.F5r2
  kind <- if (mode == "--classify") argv[2L] else NULL   # L2D_C.F3
  A <- kl2f_sc_args(argv)   # L2D_C.F3
  if (is.null(A$l2d)) stop("--l2d-root is required", call. = FALSE)   # L2D_C.F3
  if (!kl2f_label_ok(basename(sub("/+$", "", A$l2d)))) stop(sprintf("refused: the results folder %s is not a stage-C label folder (l2d_cpl_<date>)", A$l2d), call. = FALSE)
  root <- kl2f_abs(A$l2d, study); out <- kl2f_abs(A$out, study) %||% file.path(root, "tables")   # L2D_C.F3
  run2 <- kl2f_abs(A$run2, study) %||% Sys.getenv("KN_RUN2_OUT", file.path(KN_OUT, "run2"))   # L2D_C.F3
  if (startsWith(kl1f_norm(root), paste0(kl1f_norm(run2), "/"))) stop("the stage-C root must not lie below package E's run2 folder", call. = FALSE)
  A$tasks <- kl2f_abs(A$tasks, study)   # L2D_C.F3
  kn_run2_assert_guard()   # L2D_C.F3
  if (mode != "--presence") kl2f_protocol_check(root, study, "score")   # L2D_C.F4_fix: every job after the protocol file compares it against the fixed list at its start (audit 5c); presence comes before it
  if (mode != "--presence") kl2f_r2s_protocol(root, study)   # L2D_C.F5r2: the protocol file holds every name of the Ver4 list (the first protocol file does not)
  switch(mode, `--presence` = kl2f_sc_presence(A, study, root, run2, out), `--checks` = if (identical(A$tag, KR2S$tag)) kl2f_sc_r2size(A, study, root, run2, out) else kl2f_sc_checks(A, study, root, run2, out), `--probe` = kl2f_sc_probe(A, study, root, run2, out, "probe"),   # L2D_C.F5r2: --checks --tag r2size is the reading by size
         `--classify` = kl2f_sc_classify(kind, A, study, root, run2, out), `--tables` = kl2f_sc_tables(A, study, root, run2, out), `--refcheck-collect` = kl2f_sc_collect(A, study, root, out), `--seconds` = kl2f_sc_seconds(A, study, root, run2, out))   # L2D_C.F4_fix
}   # L2D_C.F3
# L2D_C.F3 (end)

local({
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  if (!is.na(this) && identical(basename(this), "kn_l2d_cpl_fc_score_Ver4.R")) {   # L2D_C.F4_fix: the Ver2 name   # L2D-FC fix S-4c   # L2D-S6 change   # L2D-S6 fix1   # L2D-S6 fix3   # L2D_6.13fix   # L2D_C.F3   # L2D_C.F4_fix2   # L2D_C.F5r2
    Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
    source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) kn_guard first
    suppressPackageStartupMessages(library(digest))                                   # (2) packages and sources
    if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
    for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_measures.R", "kn_forecast_measures.R", "kn_e4_lib.R", "kn_e2_lib.R", "kn_l2d_cpl_prefit_Ver2.R", "kn_l2d_cpl_fc_lib_Ver3.R", "kn_l2d_cpl_fc_units_Ver3.R", "kn_l2d_cpl_fc_make_tasks_Ver3.R"))   # L2D_C.F3   # L2D_C.F4_fix: Ver2 names   # L2D_C.F4_fix2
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
      message("kn_l2d_cpl_fc_score_Ver4: ", if (code == KR2$exit_guard) "GUARD REFUSAL (stop rule of PLAN 13): " else "", conditionMessage(st))   # L2D-S6 change   # L2D_C.F3   # L2D_C.F4_fix   # L2D_C.F4_fix2   # L2D_C.F5r2
      quit(status = code)
    }
    quit(status = st)
  }
})
