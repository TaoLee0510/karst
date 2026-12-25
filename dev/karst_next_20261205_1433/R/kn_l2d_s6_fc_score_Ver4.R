# kn_l2d_s6_fc_score_Ver4.R, step 6.13fix (L2D_6.13fix, 2026-12-20): Ver4 of R/kn_l2d_s6_fc_score_Ver3.R (unchanged); follows the change of the unit step (R/kn_l2d_s6_fc_units_Ver4.R: a data set's arms are the ones its units-table row plans). `--tables` takes the (data set, arm) rows of the fc table (576 on 476 data sets) as the plan and checks it against the units table and the unit records, in both directions (an unplanned arm with a record, a planned arm without one, a plan that differs between the two tables are defects); `--dscores-xb` takes the same plan, stops on a fit or xb row outside it and prints the planned rows without a fit row or without an xb row. Every changed line is marked `L2D_6.13fix`; the earlier marks stay.   # L2D_6.13fix
# kn_l2d_s6_fc_score_Ver3.R, step 6.12fix (L2D_6.4, 2026-12-20): Ver3 of R/kn_l2d_s6_fc_score_Ver2.R (unchanged); defect 2 of RED (job 25569660, --presence): `KL2F$dscores <-` ran at the top of the script before the library was sourced (object KL2F not found in every mode); it is now set after the source loop; the file's own name and the units file's name are Ver3. Every changed line is marked `L2D-S6 fix3`; the earlier marks stay. L2D-S6 fix3
# Ver2 of R/kn_l2d_s6_fc_score.R: the fix round of L2D_6.4 after audit 6.5 (log/L2D_6.5.md, briefs/L2D_6.5_fixB.md); R/kn_l2d_s6_fc_score.R is unchanged. Every changed line is marked `L2D-S6 fix1`; the marks of Ver1 (`L2D-S6 change`) stay. Changes: the names of the Ver2 files (the source loop, the manifest, the usage line, the script test).   # L2D-S6 fix1
# L2D-S6 change (begin; replaces lines 1-23 of the original: the header)
# kn_l2d_s6_fc_score_Ver4.R -- presence, item R, the probes, the classification, the tables and the comparison of stage 6's forecasts (step 6.4, code B; design/D2d_U3U4_r2.md (sha256   # L2D-S6 fix1   # L2D-S6 fix3   # L2D_6.13fix
# 083f41fe2e9c026d210a9c741d7444028872b622a2863ffdbf9e3ca7a4fdcb27) 14.4, 15.2, 15.3; PLAN_L2d_AMENDMENT_3_r3.md (sha256 fc19a493724ab69c3fc07dc2a222681824271f3236ca2a4216ac1ecc93fa9416) 6.5).
# A MARKED COPY of R/kn_l2d_fc_score_Ver3.R (stage 4's, sha256 7a36f8d487468f5d6242a78bc311a3fec73348e79ba203832d6cee01c8011e3b, the version in force). Every change is marked `L2D-S6 change` (one line, or a block between
# `L2D-S6 change (begin)` and `L2D-S6 change (end)`); every other line is the original's.
#   Rscript R/kn_l2d_s6_fc_score_Ver4.R --presence --l2d-root DIR [--tasks FC_TABLE] [--run2-root DIR] [--out DIR] [--e4-tables-dir DIR]   # L2D-S6 fix1   # L2D-S6 fix3   # L2D_6.13fix
#   Rscript R/kn_l2d_s6_fc_score_Ver4.R --repro    --l2d-root DIR --tasks REPRO_TABLE [--run2-root DIR] [--out DIR]   # L2D-S6 fix1   # L2D-S6 fix3   # L2D_6.13fix
#   Rscript R/kn_l2d_s6_fc_score_Ver4.R --probe|--xbprobe --l2d-root DIR --tasks PROBE_TABLE --states FILE --jobs FILE [--run2-root DIR] [--out DIR]     (R_LIBS = lib_l2d_form3: it opens the fit or export records)   # L2D-S6 fix1   # L2D-S6 fix3   # L2D_6.13fix
#   Rscript R/kn_l2d_s6_fc_score_Ver4.R --classify TABLE_KIND --l2d-root DIR --tasks TABLE --states FILE --jobs FILE [--presence-file FILE: REQUIRED for fc and xb] [--run2-root DIR] [--out DIR]     (TABLE_KIND repro, probe, xbprobe, fc, xb or u0)   # L2D-S6 fix1   # L2D-S6 fix3   # L2D_6.13fix
#   Rscript R/kn_l2d_s6_fc_score_Ver4.R --tables   --l2d-root DIR --units-table T --truth-cells FILE --score-label S --units-tag TAG [--fc-table T] [--repro-file F] [--classes-file F] [--rows-file-fc F] [--rows-file-xb F] [--rows-file-u0 F] [--failed-share-file F] [--s6d-file F] [--run2-root DIR]   # L2D-S6 fix1   # L2D-S6 fix3   # L2D_6.13fix
#   Rscript R/kn_l2d_s6_fc_score_Ver4.R --dscores-xb --l2d-root DIR --fit-dir DIR --xb-dir DIR --score-label S --units-tag TAG [--run2-root DIR]   # L2D-S6 fix1   # L2D-S6 fix3   # L2D_6.13fix
#   Rscript R/kn_l2d_s6_fc_score_Ver4.R --compare DIR_A DIR_B   # L2D-S6 fix1   # L2D-S6 fix3   # L2D_6.13fix
# All paths are relative to KN_STUDY or absolute inside it; the output folders are fresh and hold no sealed id. No mode runs an engine. A label is never overwritten (a score label folder that has its tables is refused).
#   --presence  (N 9.3) for every (data set, arm) of the fc table: K0 present, completed, its status, identity (a) and its reason; N, T and the target record present. Writes l2d_s6_fc_presence.tsv (stays on RED),
#               l2d_s6_fc_presence_counts.tsv (per group, rate id, arm; no data set id) and the shares of data sets without T or without a target record per group (told to Tao above 10%); lists every
#               <run2>/truth_counts/*/truth_cells.tsv with its sha256 and chooses the cells file by the rule of N 9.5 (l2d_s6_fc_cells_files.tsv, l2d_s6_fc_cells_choice.tsv).
#   --repro     item R: kl1f_item_r of every F-L2d-U0 record of the repro table against its K0 (the eleven fields of N 3.4); one difference is stop S-6c (exit 1). Writes l2d_s6_fc_repro.tsv (names both nodes).
#   --probe     the F-L2d-<F> path run before its array: the Slurm task COMPLETED with exit 0, the record and its run record, identity (a) against the fit, the map equal to the fit record's, the fit_info the task copied equal to
#               the fit record's fitted set and outside rule, no horizon with `fit failed`, `fit has no map` or `engine error caught and recorded`, checks (b) and (c) against K0. One row that does not pass is stop S-6c (exit 1).
#   --xbprobe   the same on the F-L2d-<F>-xb path (U 15.3): in addition the fit-root rule for ids that end in -xb, and the read of a record the export task wrote (variant, export_of, the outside rule flat). Writes l2d_s6_fc_xbprobe.tsv.
#   --classify  (N 9.7) the classification of the rows of one forecast table by the runner library's own functions: a completed record (ok, partial, error) is its state; input_missing is judged under the fit
#               root of the row's variant; every other row goes to kn_run2_classify() with the sacct records. Writes <root>/failed/<table>__<tag>__fc_rows.tsv (rows that are not completed), merges the table's
#               rows into l2d_s6_fc_classes.tsv and l2d_s6_fc_failed_share.tsv (the four triggers of stop S-6d).
#   --tables    (N 9.4 to 9.6, 10; U 14.4, 15.3) every unit record, the cells, row F per form (rule (a)), beside: U2, the -xb members, the paired differences, the position, Fig. 2d, the map facts of T-f, the counts, items R, D and S;
#               written under <root>/fc_score/<score label>/.
#   --dscores-xb  package D's scores at distance 2 (rmse_d2, spearman_d2, coverage95_d2) of the -xb prediction beside those of the fit (U 15.3): the paired difference (xb minus fit) per form and cell, from the
#               l2d_s6_dscores.tsv.gz of two runs of code A's scorer (the fit run, and the run in which KSC$variant_of names the -xb variants) and the fit run's l2d_s6_fits.tsv. Writes l2d_s6_fc_dscores_xb.tsv.
#   --compare   two score folders: the mirrored summaries equal within 1e-9 * max(1, |value|), every word, row and count identical.
# Setup order of rule 1 (PLAN_Ver5 5): kn_boot_guard first, packages and sources, kn_split_guard_start() LAST; kn_run2_assert_guard() before every read. Every scoring job (--tables, --dscores-xb; --compare is exempt: it
# reads summaries only) compares today's sha256 of the files it sources with <root>/protocol_sha256_<TAG>.txt and with <root>/protocol_xb_sha256.txt at its start (N 12; U 15.3).
# L2D-S6 change (end)

# ---- presence (N 9.3) ------------------------------------------------------------------------------------------------------------

# One presence row. `k0`, `nn`, `tt`: record infos (kl2f_info; NULL fields when absent); `fit`: the stored default fit (kl2f_fit_info); `target_exists`: the target record's file exists.
kl2f_presence_row <- function(p, k0, fit, nn, tt, target_exists) {
  ida <- kl1f_id_a(k0, list(id = fit$id, sha_now = fit$sha_now, result_sha = fit$result_sha))
  done <- kl1f_done(k0)
  data.frame(dataset_id = p$dataset_id, base_id = as.character(p$base_seed), group = p$group, rate_id = p$rate_id, arm = p$arm,
             k0_present = file.exists(k0$file), k0_completed = done, k0_status = k0$status, k0_id_a = if (done) ida$ok else NA, k0_id_a_reason = ida$reason,
             k0_ok = done && isTRUE(ida$ok), eligible_repro = done && isTRUE(ida$ok) && k0$status %in% c("ok", "partial"),
             n_completed = kl1f_done(nn), t_completed = kl1f_done(tt), target_present = target_exists, node_k0 = k0$node, stringsAsFactors = FALSE)
}
# The counts per group, rate id and arm (no data set id) and the shares without T or without a target record per group.
kl2f_presence_counts <- function(pres) {
  one <- function(x) data.frame(n = nrow(x), k0_completed = sum(x$k0_completed), k0_id_a = sum(x$k0_id_a %in% TRUE), k0_ok = sum(x$k0_ok), eligible_repro = sum(x$eligible_repro),
                                n_completed = sum(x$n_completed), t_completed = sum(x$t_completed), target_present = sum(x$target_present), stringsAsFactors = FALSE)
  key <- paste(pres$group, pres$rate_id, pres$arm, sep = "\r")
  cnt <- do.call(rbind, lapply(unique(key), function(k) { x <- pres[key == k, , drop = FALSE]; cbind(data.frame(group = x$group[1L], rate_id = x$rate_id[1L], arm = x$arm[1L], stringsAsFactors = FALSE), one(x)) }))
  rownames(cnt) <- NULL
  ds <- pres[!duplicated(pres$dataset_id), , drop = FALSE]
  sh <- do.call(rbind, lapply(unique(ds$group), function(g) { x <- ds[ds$group == g, , drop = FALSE]
    data.frame(group = g, n_datasets = nrow(x), n_without_T_or_target = sum(!(x$t_completed & x$target_present)), share = mean(!(x$t_completed & x$target_present)),
               tell_tao = mean(!(x$t_completed & x$target_present)) > 0.10, stringsAsFactors = FALSE) }))
  list(counts = cnt, shares = sh)
}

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

# One probe row. `info`: the forecast record of the row; `fit`: the fit of the row's variant (kl2f_fit_info); `variant`: its fit variant (NULL: the checks of fit_info and of the outside rule are not made); `fit_rec`: the fit record (opened under lib_l2d_form); `k0`: the K0 record info; `slurm`: list(state, exit) or NULL;   # L2D-S6 change
# `T_parent`: the parent hash of T. Returns a one-row data frame; `pass` is TRUE only when every item holds.
kl2f_probe_row <- function(row, info, fit, fit_rec, k0, slurm, T_parent, T_done = !is.na(T_parent), variant = NULL) {   # L2D-FC fix1 (finding 2): T_done   # L2D-S6 change
  why <- character(0); chk <- function(ok, msg) { if (!isTRUE(ok)) why <<- c(why, msg); isTRUE(ok) }
  slurm_ok <- !is.null(slurm) && grepl("^COMPLETED", slurm$state) && identical(sub(":.*", "", slurm$exit), "0"); chk(slurm_ok, "the Slurm task did not end COMPLETED with exit 0")
  done <- chk(kl1f_done(info), "the forecast record or its completed run record is missing")
  ida <- if (done) kl1f_id_a(info, fit) else list(ok = FALSE, reason = "no record")
  id_a <- chk(done && ida$ok && identical(as.character(info$rec$fit_ids$fit_id), fit$id), paste("identity (a) against the fit:", ida$reason))   # L2D-S6 change
  map_ok <- chk(done && !is.null(info$rec$map) && !is.null(fit_rec$map) && identical(info$rec$map[, c("k", "mean")], fit_rec$map[, c("k", "mean")]), "the forecast record's map[, c(k, mean)] is not identical to the fit record's")
  rule_ok <- if (is.null(variant)) NA else chk(identical(fit_rec$extra$l2d$outside_rule, if (endsWith(variant, "-xb")) "flat" else "continue"), "the fit record's outside rule is not the rule of its variant (continue for a fit, flat for an export)")   # L2D-S6 change
  fi_ok <- if (is.null(variant)) NA else chk(done && identical(info$rec$fit_info$levels, fit_rec$extra$l2d$levels) && identical(info$rec$fit_info$outside_rule, fit_rec$extra$l2d$outside_rule), "the forecast record's fit_info is not the fit record's fitted set and outside rule")   # L2D-S6 change
  if (!is.null(variant) && endsWith(variant, "-xb")) chk(identical(as.character(fit_rec$variant), variant) && identical(as.character(fit_rec$export_of), sub("-xb$", "", fit$id)), "the record is not the export of its parent (variant, export_of)")   # L2D-S6 change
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

# L2D-S6 change (begin; replaces lines 129-135 of the original: the arguments of stage 6)
kl2f_sc_args <- function(a) {
  opt <- function(k, d = NULL) if (k %in% a) a[match(k, a) + 1L] else d
  list(l2d = opt("--l2d-root"), run2 = opt("--run2-root"), out = opt("--out"), tasks = opt("--tasks"), states = opt("--states"), jobs = opt("--jobs"), e4 = opt("--e4-tables-dir"),
       presence_file = opt("--presence-file"), units_table = opt("--units-table"), cells = opt("--truth-cells"), slabel = opt("--score-label"), fc = opt("--fc-table"), repro_file = opt("--repro-file"),
       units_tag = opt("--units-tag"), classes_file = opt("--classes-file"),
       rows_fc = opt("--rows-file-fc"), rows_xb = opt("--rows-file-xb"), rows_u0 = opt("--rows-file-u0"), failed_share_file = opt("--failed-share-file"), s6d_file = opt("--s6d-file"),
       fit_dir = opt("--fit-dir"), xb_dir = opt("--xb-dir"))
}
# L2D-S6 change (end)
kl2f_sc_say <- function(...) cat(sprintf(...), "\n", sep = "")
kl2f_abs <- function(f, study) if (is.null(f)) NULL else if (grepl("^/", f)) f else file.path(study, f)
kl2f_read_sacct <- function(states, jobs) {
  kn_run2_assert_guard()
  s <- kn_run2_read_sacct(readLines(states, warn = FALSE))
  j <- utils::read.delim(jobs, header = FALSE, stringsAsFactors = FALSE, colClasses = c("character", "integer", "integer"), col.names = c("job", "offset", "order"))
  list(sacct = s, jobs = j)
}
# the cells file of package E (truth-invalid cells, N 9.5); a `split` column, if there is one, goes through the guard
kl2f_read_cells <- function(f) {
  kn_run2_assert_guard()
  x <- utils::read.delim(f, stringsAsFactors = FALSE, quote = "", comment.char = "", colClasses = "character", na.strings = "NA")
  if ("split" %in% names(x)) x <- kn_dev_rows(x)
  x
}
# L2D-S6 change (begin; replaces lines 151-166 of the original: the rows file and the pending rows are per variant)
# A rows file (R/kn_l2d_s6_fc_score_Ver4.R --classify) is read only for the table its name and its rows say it belongs to.   # L2D-S6 fix1   # L2D-S6 fix3   # L2D_6.13fix
kl2f_read_rows_file <- function(f, kind) {
  if (!startsWith(basename(f), paste0(sub("\\.tsv$", "", KL2F$tables[[kind]]), "__"))) kl2f_defect(sprintf("the rows file %s does not belong to the %s table (its name must begin %s__)", basename(f), kind, sub("\\.tsv$", "", KL2F$tables[[kind]])))
  x <- kl2f_read_plain_tsv(f, c("dataset_id", "arm", "class", "variant"))
  want <- switch(kind, fc = KL2F$fit_members, xb = KL2F$xb_members, "F-L2d-U0")
  if (nrow(x) && !all(x$variant %in% want)) kl2f_defect(sprintf("the rows file %s holds rows of another variant than %s", basename(f), paste(want, collapse = ", ")))
  x
}
# The planned rows of a table that are neither completed (by their forecast files) nor classified input_missing or a final failure: pending, however the rows file lists them. One planned row is a (data set, arm, variant).
kl2f_pending <- function(tab, state, rows) {
  completed <- state %in% c("ok", "partial", "error")
  listed <- if (is.null(rows) || !nrow(rows)) rep(NA_character_, nrow(tab)) else rows$class[match(paste(tab$dataset_id, tab$arm, tab$variant), paste(rows$dataset_id, rows$arm, rows$variant))]
  settled <- completed | listed %in% c("input_missing", KL2F$status_final)
  tab[!settled, c("dataset_id", "arm", "variant"), drop = FALSE]
}
# L2D-S6 change (end)
kl2f_message_of <- function(info) if (kl1f_done(info)) kn_run2_record_value(info$run, "message") else NA_character_
# L2D-S6 change (begin; U 15.3, package D's scores at distance 2)
# Package D's scores at distance 2 of the -xb prediction beside those of the fit: per form (U3, U4a, U4b), arm and cell (the nine base cells of KL2F$cells), the paired difference (xb minus fit) of rmse_d2, spearman_d2 and
# coverage95_d2 by km_pair, the base means (km_landscape_means) and their median with the interval (km_cell). `fit_ds`, `xb_ds`: the dscores tables of code A's scorer of the two runs (columns dataset_id, base_id, arm, form,
# status, truth_valid and the scores); `flags`: data frame dataset_id, arm, rate_id, in_avg, in_avg_core, in_evt, in_bkg, in_hng (the fit run's l2d_s6_fits.tsv). Nothing in the output holds a data set id.
if (exists("KL2F", inherits = FALSE)) KL2F$dscores <- c("rmse_d2", "spearman_d2", "coverage95_d2")   # defect 2 of RED: run as a script, this line ran before the block below sourced the library (KL2F not found); here it only runs when the library is already loaded (tests), and the block sets it after sourcing   # L2D-S6 fix3
kl2f_dscores_xb <- function(fit_ds, xb_ds, flags) {
  rows <- list()
  cells0 <- KL2F$cells[KL2F$cells$split_by == "none", , drop = FALSE]
  for (f in KL2F$forms) for (arm in sort(unique(as.character(fit_ds$arm)), method = "radix")) {
    a <- fit_ds[fit_ds$form == f & fit_ds$arm == arm, , drop = FALSE]; x <- xb_ds[xb_ds$form == f & xb_ds$arm == arm, , drop = FALSE]
    if (!nrow(a) || !nrow(x)) next
    mk <- function(d, v) data.frame(dataset_id = d$dataset_id, base_id = as.character(d$base_id), variant = v, status = d$status, truth_valid = d$truth_valid, d[, KL2F$dscores, drop = FALSE], stringsAsFactors = FALSE)
    st <- rbind(mk(x, "xb"), mk(a, "fit"))
    fl <- flags[flags$arm == arm, , drop = FALSE]
    for (k in which(cells0$arm == arm)) {
      cd <- cells0[k, ]
      ids <- fl$dataset_id[fl[[paste0("in_", cd$set)]] %in% c(TRUE, "TRUE") & fl$rate_id %in% KL2F$rate_sets[[cd$rate_set]]]
      for (sc in KL2F$dscores) {
        d <- km_pair(st, "xb", "fit", sc, "difference")
        sel <- d$dataset_id %in% ids & d$evaluable & is.finite(d$paired)
        lm <- if (any(sel)) km_landscape_means(d$base_id[sel], d$paired[sel]) else NULL
        key <- paste("L2F|boot|dscores-xb", f, cd$set, arm, cd$rate_set, sc, sep = "|")
        cl <- if (is.null(lm) || !nrow(lm)) km_cell(character(0), numeric(0), key) else km_cell(lm$base_id, lm$value, key)
        rows[[length(rows) + 1L]] <- data.frame(form = f, arm = arm, set = cd$set, rate_set = cd$rate_set, score = sc, n_datasets = sum(sel), n_base = cl$n_base, median = cl$median, lo = cl$ci_low, hi = cl$ci_high,
                                               status = if (cl$n_base >= 5L) "ok" else "insufficient", key = key, seed = km_seed(key), stringsAsFactors = FALSE)
      }
    }
  }
  .kl2f_bind(rows)
}
# L2D-S6 change (end)

# ---- the modes -------------------------------------------------------------------------------------------------------------------------------

kl2f_sc_presence <- function(A, study, root, run2, out) {
  tasks <- kl2f_read_task_table(A$tasks %||% file.path(out, KL2F$tables[["fc"]]))   # L2D-S6 change
  tasks <- tasks[!duplicated(paste(tasks$dataset_id, tasks$arm)), , drop = FALSE]   # L2D-S6 change: one presence row per (data set, arm), not per form
  rows <- lapply(seq_len(nrow(tasks)), function(i) {
    p <- tasks[i, ]; rate <- p$rate_id; d <- p$dataset_id; a <- p$arm
    k0 <- kl2f_info(run2, "karst", rate, kl2f_e_fc_id(d, a, rate, "K0"))
    fit <- kl2f_fit_info(run2, rate, kl2f_fit_id(d, a, rate, "default"))
    nn <- kl2f_info(run2, "ref_neutral", rate, kl2f_e_fc_id(d, a, rate, "N"))
    tt <- kl2f_info(run2, "ref_true_landscape", rate, kl2f_e_fc_id(d, a, rate, "T"))
    kn_run2_assert_guard()
    kl2f_presence_row(p, k0, fit, nn, tt, file.exists(kl2f_target_file(run2, rate, d)))
  })
  pres <- do.call(rbind, rows)
  pc <- kl2f_presence_counts(pres)
  kl2f_sc_write(pres, file.path(out, "l2d_s6_fc_presence.tsv")); kl2f_sc_write(pc$counts, file.path(out, "l2d_s6_fc_presence_counts.tsv")); kl2f_sc_write(pc$shares, file.path(out, "l2d_s6_fc_presence_shares.tsv"))   # L2D-S6 change
  kl2f_sc_say("presence: %d (data set, arm) rows; K0 ok (completed and identity (a)) %d, eligible for item R %d; without a completed K0 or failing (a): %d (the u0 table would have that many rows before item R)",
              nrow(pres), sum(pres$k0_ok), sum(pres$eligible_repro), sum(!pres$k0_ok))
  if (any(pc$shares$tell_tao)) kl2f_sc_say("TELL TAO (above 10%% of a group's data sets lack T or a target record): %s", paste(sprintf("%s %.1f%%", pc$shares$group[pc$shares$tell_tao], 100 * pc$shares$share[pc$shares$tell_tao]), collapse = "; "))
  # the cells file (N 9.5): every truth_cells.tsv under <run2>/truth_counts/, its sha256, and the rule that chooses one
  tc <- list.files(file.path(run2, "truth_counts"), pattern = "^truth_cells\\.tsv$", recursive = TRUE, full.names = TRUE)
  files <- data.frame(file = tc, sha256 = vapply(tc, kn_run2_sha256, ""), stringsAsFactors = FALSE)
  e4 <- character(0)
  if (!is.null(A$e4)) for (mf in list.files(kl2f_abs(A$e4, study), pattern = "manifest.*\\.tsv$", full.names = TRUE)) {
    m <- utils::read.delim(mf, stringsAsFactors = FALSE, quote = "", comment.char = "", colClasses = "character")
    if ("role" %in% names(m)) m <- m[tolower(m$role) == "input", , drop = FALSE]      # L2D-FC fix1 (remark 17): the manifest's INPUT rows only (N 9.5), where the manifest has a role column
    e4 <- c(e4, unlist(m)[grepl("^[0-9a-f]{64}$", unlist(m))])
  }
  ch <- kl2f_choose_cells_file(files, unique(e4))
  kl2f_sc_write(files, file.path(out, "l2d_s6_fc_cells_files.tsv")); kl2f_sc_write(data.frame(file = ch$file, sha256 = ch$sha256, rule = ch$rule, stringsAsFactors = FALSE), file.path(out, "l2d_s6_fc_cells_choice.tsv"))   # L2D-S6 change
  kl2f_sc_say("cells file: %s (%s)", ch$file %||% "NOT SETTLED", ch$rule)
  if (is.na(ch$file)) kl2f_sc_say("ATTENTION: the cells file is not settled; the main session is told at step 6.12 and no unit task is submitted")   # L2D-S6 change
  invisible(0L)
}
kl2f_sc_write <- function(x, f) { kn_run2_write_tsv(x, f); invisible(f) }

kl2f_sc_repro <- function(A, study, root, run2, out) {
  tab <- kl2f_read_task_table(A$tasks %||% file.path(out, KL2F$tables[["repro"]]))
  rows <- lapply(seq_len(nrow(tab)), function(i) {
    p <- tab[i, ]; rate <- p$rate_id; d <- p$dataset_id; a <- p$arm
    f <- kl2f_info(root, "karst", rate, kl2f_fc_id(d, a, rate, "F-L2d-U0"))
    k0 <- kl2f_info(run2, "karst", rate, kl2f_e_fc_id(d, a, rate, "K0"))
    r <- if (kl1f_done(f) && kl1f_done(k0)) kl1f_item_r(f$rec, k0$rec) else list(ok = FALSE, differ = if (!kl1f_done(f)) "F-L2d-U0 record missing or not completed" else "K0 record missing or not completed")
    data.frame(dataset_id = d, group = p$group, rate_id = rate, arm = a, ok = r$ok, differ = paste(r$differ, collapse = ","), node_K0 = k0$node, node_F = f$node,
               status_F = f$status, status_K0 = k0$status, stringsAsFactors = FALSE)
  })
  x <- do.call(rbind, rows)
  x$rank <- ave(seq_len(nrow(x)), x$group, x$rate_id, x$arm, FUN = seq_along)
  kl2f_sc_write(x, file.path(out, "l2d_s6_fc_repro.tsv"))   # L2D-S6 change
  kl2f_sc_say("item R: %d reproduction(s), %d identical, %d differ", nrow(x), sum(x$ok), sum(!x$ok))
  if (any(!x$ok)) { kl2f_sc_say("STOP S-6c: item R differs for %d row(s): %s", sum(!x$ok), paste(unique(x$differ[!x$ok]), collapse = " | ")); return(invisible(1L)) }   # L2D-S6 change
  invisible(0L)
}

# L2D-S6 change (begin; replaces lines 223-247 of the original: the probe of the three forms and of the export records)
# The probe (U 15.2, 15.3; kind probe for the fc table, xbprobe for the xb table): each row's own variant, its fit under `root` (a stored fit, or the record the export task wrote), K0 and T under package E's folder.
kl2f_sc_probe <- function(A, study, root, run2, out, kind = "probe") {
  tab <- kl2f_read_task_table(A$tasks %||% file.path(out, KL2F$tables[[kind]]))
  if (is.null(A$states) || is.null(A$jobs)) stop("--probe and --xbprobe need --states and --jobs (the Slurm evidence of the probe's tasks)", call. = FALSE)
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
  kl2f_sc_write(x, file.path(out, sprintf("l2d_s6_fc_%s.tsv", kind)))
  added <- setdiff(loadedNamespaces(), ns_before)
  kl2f_sc_say("%s: %d row(s), %d pass; namespaces loaded by reading the fit records: %s", kind, nrow(x), sum(x$pass), if (length(added)) paste(added, collapse = ", ") else "none")
  if ("karst" %in% loadedNamespaces()) kl2f_sc_say("a karst namespace is loaded, from %s", dirname(system.file(package = "karst")))
  if (any(!x$pass)) { kl2f_sc_say("STOP S-6c: %d %s row(s) do not pass: %s", sum(!x$pass), kind, paste(unique(x$reason[!x$pass]), collapse = " | ")); return(invisible(1L)) }
  invisible(0L)
}
# L2D-S6 change (end)

# L2D-S6 change (begin; replaces lines 249-289 of the original: the classification of the six tables of stage 6)
kl2f_sc_classify <- function(kind, A, study, root, run2, out) {
  if (!(kind %in% c("repro", "probe", "xbprobe", "fc", "xb", "u0"))) stop("--classify takes repro, probe, xbprobe, fc, xb or u0", call. = FALSE)
  # trigger 4 of S-6d cannot be skipped: the classification of the fc and xb tables needs the presence table
  if (kind %in% c("fc", "xb") && is.null(A$presence_file)) stop(sprintf("--classify %s needs --presence-file: trigger 4 of stop S-6d must be evaluated", kind), call. = FALSE)
  tab <- kl2f_read_task_table(A$tasks %||% file.path(out, KL2F$tables[[kind]]))
  if (is.null(A$states) || is.null(A$jobs)) stop("--classify needs --states and --jobs", call. = FALSE)
  sj <- kl2f_read_sacct(kl2f_abs(A$states, study), kl2f_abs(A$jobs, study))
  files <- vapply(seq_len(nrow(tab)), function(i) kn_run2_out_file(root, tab[i, ]), "")
  state <- vapply(files, kn_run2_row_state, "")
  fit_root <- vapply(tab$variant, kl2f_fit_root, "", fc_root = root, out_root = run2, USE.NAMES = FALSE)
  fits <- vapply(seq_len(nrow(tab)), function(i) kn_run2_out_file(fit_root[i], list(kind = "fit", method = "karst", rate_id = tab$rate_id[i], row_id = tab$fit_ids[i])), "")
  input_missing <- !(file.exists(fits) & file.exists(paste0(fits, ".run.tsv")))
  cls <- kl2f_classify(tab, state, sj$sacct, sj$jobs, input_missing)
  tag <- sub("^.*__([A-Za-z0-9.]+)__states\\.txt$", "\\1", basename(A$states))             # the stamp of the usage files hpc/l2d_s6_fc_job_submit.sh wrote
  fdir <- file.path(root, "failed")
  nc <- cbind(tab[, c("task", "row_id", "dataset_id", "group", "rate_id", "arm", "variant")], cls[, c("file_state", "class", "final", "tier", "next_tier", "last_state", "last_exit", "last_exit_code")])
  kl2f_sc_write(nc[!(cls$class %in% c("ok", "partial", "error")), , drop = FALSE], file.path(fdir, sprintf("%s__%s__fc_rows.tsv", sub("\\.tsv$", "", KL2F$tables[[kind]]), tag)))
  merge_into <- function(new, f, drop_table) {
    old <- if (file.exists(f)) kl2f_read_plain_tsv(f) else NULL
    if (!is.null(old)) old <- old[old$table != drop_table, , drop = FALSE]
    kl2f_sc_write(rbind(old, new), f)
  }
  cc <- kl2f_class_counts(tab, cls, kind); cc$n <- as.integer(cc$n)
  t4 <- NULL
  if (kind %in% c("fc", "xb")) {
    pres <- kl2f_read_plain_tsv(kl2f_abs(A$presence_file, study), c("dataset_id", "arm", "k0_ok")); ok0 <- pres$k0_ok[match(paste(tab$dataset_id, tab$arm), paste(pres$dataset_id, pres$arm))] == "TRUE"
    dm <- vapply(seq_len(nrow(tab)), function(i) { if (isTRUE(ok0[i])) kl2f_message_of(kl2f_info(run2, "karst", tab$rate_id[i], kl2f_e_fc_id(tab$dataset_id[i], tab$arm[i], tab$rate_id[i], "K0")))
                                                    else kl2f_message_of(kl2f_info(root, "karst", tab$rate_id[i], kl2f_fc_id(tab$dataset_id[i], tab$arm[i], tab$rate_id[i], "F-L2d-U0"))) }, "")
    um <- vapply(seq_len(nrow(tab)), function(i) kl2f_message_of(kl2f_info(root, "karst", tab$rate_id[i], tab$row_id[i])), "")
    t4 <- kl2f_trigger4(um, dm)
  }
  tr <- kl2f_s4d_triggers(kind, tab, cls, t4)
  merge_into(cc, file.path(out, "l2d_s6_fc_classes.tsv"), kind); merge_into(tr, file.path(out, "l2d_s6_fc_failed_share.tsv"), kind)
  tb <- table(cls$class)
  kl2f_sc_say("classification of %s (%d rows): %s", KL2F$tables[[kind]], nrow(tab), paste(names(tb), as.integer(tb), sep = " ", collapse = ", "))
  pend <- sum(cls$class %in% KL2F$status_pending)
  if (pend) kl2f_sc_say("PENDING: %d row(s) are still oom, cancelled, active or not_submitted: the classification is not final", pend)
  if (any(tr$holds %in% TRUE)) kl2f_sc_say("STOP S-6d candidate: trigger(s) %s hold for the %s table: the main session reads them before step 6.13", paste(tr$trigger[tr$holds %in% TRUE], collapse = ","), kind)
  invisible(0L)
}
# L2D-S6 change (end)

# L2D_6.13fix (begin; the plan: the (data set, arm) rows of the fc table)
# The (data set, arm) rows the units table plans: the rows whose dm_<arm> is K0 or F-L2d-U0 (an empty cell is an arm that is not planned). Data frame dataset_id, arm, dm.
kl2f_units_plan <- function(units) {
  x <- lapply(c("oracle", "default", "both"), function(a) {
    col <- paste0("dm_", a)
    if (!(col %in% names(units))) kl2f_defect(sprintf("the units table has no column %s", col), "S-6b")
    v <- as.character(units[[col]]); i <- !is.na(v) & nzchar(trimws(v))
    if (any(i & !(trimws(v) %in% KL2F$default_members))) kl2f_defect(sprintf("the units table names no default member (K0 or F-L2d-U0) for arm %s of a data set", a), "S-6b")
    if (any(i)) data.frame(dataset_id = units$dataset_id[i], arm = a, dm = trimws(v[i]), stringsAsFactors = FALSE) else NULL
  })
  x <- do.call(rbind, Filter(Negate(is.null), x))
  if (is.null(x)) kl2f_defect("the units table plans no (data set, arm) row", "S-6b")
  x
}
# The plan against the units table and the unit records, in both directions (`--tables`). `units`: the units table; `fc`: the fc table; `recs`: the unit records (one per planned arm). Stops (S-6b: the two tables plan different rows;
# S-6d: a planned row has no unit record, a record lies outside the plan, or a record appears twice). Returns the text of the check (it goes into checks.txt).
kl2f_plan_check <- function(units, fc, recs) {
  kx <- function(d, a) paste(d, a, sep = "\r")
  fcp <- fc[!duplicated(paste(fc$dataset_id, fc$arm)), c("dataset_id", "arm"), drop = FALSE]
  up <- kl2f_units_plan(units)
  pk <- kx(fcp$dataset_id, fcp$arm); uk <- kx(up$dataset_id, up$arm)
  only_fc <- setdiff(pk, uk); only_u <- setdiff(uk, pk)
  if (length(only_fc)) kl2f_defect(sprintf("%d (data set, arm) row(s) are planned by the fc table and empty in the units table (first: %s)", length(only_fc), sub("\r", " / ", only_fc[1L], fixed = TRUE)), "S-6b")
  if (length(only_u)) kl2f_defect(sprintf("%d (data set, arm) row(s) are planned by the units table and are not in the fc table (first: %s)", length(only_u), sub("\r", " / ", only_u[1L], fixed = TRUE)), "S-6b")
  rk <- kx(vapply(recs, function(r) as.character(r$id$dataset_id), ""), vapply(recs, function(r) as.character(r$arm), ""))
  if (anyDuplicated(rk)) kl2f_defect(sprintf("a unit record appears twice (data set / arm: %s)", sub("\r", " / ", rk[duplicated(rk)][1L], fixed = TRUE)), "S-6d")
  lost <- setdiff(pk, rk); extra <- setdiff(rk, pk)
  if (length(lost)) kl2f_defect(sprintf("%d planned (data set, arm) row(s) have no unit record (first: %s)", length(lost), sub("\r", " / ", lost[1L], fixed = TRUE)), "S-6d")
  if (length(extra)) kl2f_defect(sprintf("%d unit record(s) lie outside the plan: an arm the fc table does not plan (first: %s)", length(extra), sub("\r", " / ", extra[1L], fixed = TRUE)), "S-6d")
  nd <- length(unique(fcp$dataset_id)); both <- sum(table(fcp$dataset_id) > 1L)
  sprintf("plan: %d planned (data set, arm) rows on %d data sets (%d in more than one arm); the units table plans the same rows; %d unit records, one per planned row, none outside the plan", nrow(fcp), nd, both, length(recs))
}
# The plan against the rows of package D's two scorer runs (`--dscores-xb`). `fit_ds`, `xb_ds`: the dscores tables (dataset_id, arm, form); `fc`: the fc table. A row of a new form outside the plan stops (S-6b); the planned rows without a
# fit row or without an xb row are counted per form and arm and told (an export that is missing is a known case, class input_missing, so it is not a stop). Returns a data frame form, arm, planned, with_fit, with_xb, with_both, no_fit, no_xb.
kl2f_dscores_plan <- function(fit_ds, xb_ds, fc) {
  fcp <- fc[!duplicated(paste(fc$dataset_id, fc$arm)), c("dataset_id", "arm"), drop = FALSE]
  pk <- paste(fcp$dataset_id, fcp$arm, sep = "\r")
  rows <- list()
  for (f in KL2F$forms) {
    fk <- function(d) { z <- d[d$form == f, , drop = FALSE]; unique(paste(z$dataset_id, z$arm, sep = "\r")) }
    kf <- fk(fit_ds); kxb <- fk(xb_ds)
    out <- setdiff(c(kf, kxb), pk)
    if (length(out)) kl2f_defect(sprintf("%d (data set, arm) row(s) of form %s in the dscores tables lie outside the plan (the fc table's rows) (first: %s)", length(out), f, sub("\r", " / ", out[1L], fixed = TRUE)), "S-6b")
    for (a in c("oracle", "default", "both")) {
      pa <- pk[fcp$arm == a]; if (!length(pa)) next
      rows[[length(rows) + 1L]] <- data.frame(form = f, arm = a, planned = length(pa), with_fit = sum(pa %in% kf), with_xb = sum(pa %in% kxb), with_both = sum(pa %in% kf & pa %in% kxb),
                                            no_fit = sum(!(pa %in% kf)), no_xb = sum(!(pa %in% kxb)), stringsAsFactors = FALSE)
    }
  }
  do.call(rbind, rows)
}
# L2D_6.13fix (end)
# L2D-S6 change (begin; replaces lines 291-360 of the original: the tables of stage 6)
kl2f_sc_tables <- function(A, study, root, run2, out) {
  if (is.null(A$units_table) || is.null(A$cells) || is.null(A$slabel)) stop("--tables needs --units-table, --truth-cells and --score-label", call. = FALSE)
  if (is.null(A$units_tag) || !kl2f_tag_ok(A$units_tag)) stop("--tables needs --units-tag TAG (the unit-folder tag: u followed by digits, e.g. u1)", call. = FALSE)
  if (!kl1f_label_ok(A$slabel)) stop("--score-label: letters, digits, _ . -; not beginning with a dot", call. = FALSE)
  sdir <- file.path(root, "fc_score", A$slabel)
  if (file.exists(file.path(sdir, "l2d_s6_fc_cells.tsv"))) stop(sprintf("refused: %s has its tables (a score label is never overwritten)", sdir), call. = FALSE)
  n_prot <- kl2f_protocol_check(root, study, "score", protocol = kl2f_protocol_name(A$units_tag))   # the protocol file of this tag
  n_prot_xb <- kl2f_protocol_xb_check(root, study, "score")                                          # the third protocol hash file, the second check (U 15.3)
  units <- kl2f_read_task_table(kl2f_abs(A$units_table, study))
  fc <- kl2f_read_task_table(kl2f_abs(A$fc %||% file.path(out, KL2F$tables[["fc"]]), study))
  recs <- list(); inputs <- character(0)
  for (i in seq_len(nrow(units))) {
    f <- kl2f_units_file_tag(root, units$rate_id[i], units$dataset_id[i], A$units_tag); rf <- paste0(f, ".run.tsv")   # <root>/fc_units_<tag>/
    kn_run2_assert_guard()
    if (!(file.exists(f) && file.exists(rf))) kl2f_defect(sprintf("the unit record of a data set is missing or not completed (%s)", basename(f)), "S-6d")
    if (!identical(kn_run2_record_value(kn_run2_read_record(rf), "status"), "ok") || !identical(kn_run2_sha256(f), kn_run2_record_value(kn_run2_read_record(rf), "result_sha256")))
      kl2f_defect(sprintf("the unit record %s is not ok or differs from its run record", basename(f)), "S-6d")
    r <- readRDS(f); recs <- c(recs, r$records)
  }
  plan_note <- kl2f_plan_check(units, fc, recs)   # L2D_6.13fix: the fc table's (data set, arm) rows are the plan; the units table and the unit records must agree with it in both directions
  planned <- fc[!duplicated(paste(fc$dataset_id, fc$arm)), c("dataset_id", "group", "rate_id", "arm", "generator")]
  planned$in_pilot <- units$in_pilot[match(planned$dataset_id, units$dataset_id)]
  planned$strata <- vapply(seq_len(nrow(planned)), function(i) { v <- units[[paste0("strata_", planned$arm[i])]]; if (is.null(v)) NA_character_ else as.character(v[match(planned$dataset_id[i], units$dataset_id)]) }, "")
  cells <- kl2f_read_cells(kl2f_abs(A$cells, study))
  repro <- NULL
  if (!is.null(A$repro_file)) { x <- kl2f_read_plain_tsv(kl2f_abs(A$repro_file, study)); repro <- data.frame(group = x$group, arm = x$arm, rate_id = x$rate_id, rank = as.integer(x$rank), ok = x$ok == "TRUE", differ = x$differ, node_K0 = x$node_K0, node_F = x$node_F, stringsAsFactors = FALSE) }
  # the state of the classification (N 9.7, 10.2 order 0): the fc table (the three forms of record) and the u0 table decide `class_table`; the xb table decides `class_table_xb`, which only the -xb members' readings need
  has_u0 <- file.exists(file.path(out, KL2F$tables[["u0"]])); has_xb <- file.exists(file.path(out, KL2F$tables[["xb"]]))
  ready <- list(class_table = FALSE, class_table_xb = FALSE, s6d_open = FALSE, pending = NULL)
  cl_tables <- character(0)
  if (!is.null(A$classes_file) && file.exists(kl2f_abs(A$classes_file, study))) cl_tables <- kl2f_read_plain_tsv(kl2f_abs(A$classes_file, study))$table
  ready$class_table <- all(c("fc", if (has_u0) "u0") %in% cl_tables); ready$class_table_xb <- has_xb && "xb" %in% cl_tables
  # every table that is run: a rows file that belongs to it, and the pending rows derived from the forecast files plus the classes (a planned row is settled when its forecast record is completed or its class is input_missing or a final failure)
  pend <- list(); rows_ok <- c(main = TRUE, xb = TRUE)
  for (k in c("fc", if (has_xb) "xb", if (has_u0) "u0")) {
    rf <- kl2f_abs(switch(k, fc = A$rows_fc, xb = A$rows_xb, u0 = A$rows_u0), study)
    if (is.null(rf) || !file.exists(rf)) { rows_ok[[if (k == "xb") "xb" else "main"]] <- FALSE; next }
    rows_k <- kl2f_read_rows_file(rf, k)
    tab_k <- if (k == "fc") fc else kl2f_read_task_table(file.path(out, KL2F$tables[[k]]))
    st_k <- vapply(seq_len(nrow(tab_k)), function(i) kn_run2_row_state(kn_run2_out_file(root, tab_k[i, ])), "")
    pend[[k]] <- kl2f_pending(tab_k, st_k, rows_k)
  }
  if (!rows_ok[["main"]]) ready$class_table <- FALSE
  if (!rows_ok[["xb"]]) ready$class_table_xb <- FALSE
  ready$pending <- if (length(pend)) do.call(rbind, pend) else NULL
  holds <- FALSE
  if (!is.null(A$failed_share_file) && file.exists(kl2f_abs(A$failed_share_file, study))) {
    fs <- kl2f_read_plain_tsv(kl2f_abs(A$failed_share_file, study)); fs <- fs[fs$table %in% c("fc", "xb", "u0"), , drop = FALSE]
    holds <- any(fs$holds %in% "TRUE")
    for (k in c("fc", "xb")) {
      t4 <- fs$holds[fs$table == k & fs$trigger == "4"]
      if (k == "fc" && (!length(t4) || is.na(t4) || !(t4 %in% c("TRUE", "FALSE")))) ready$class_table <- FALSE      # trigger 4 was never evaluated: not readable
      if (k == "xb" && (!length(t4) || is.na(t4) || !(t4 %in% c("TRUE", "FALSE")))) ready$class_table_xb <- FALSE
    }
  } else { ready$class_table <- FALSE; ready$class_table_xb <- FALSE }
  # the decision of S-6d is bound to the label (remark 16): line 1 begins `S-6d closed`, line 2 is `label=<label>`
  lab <- basename(sub("/+$", "", root)); closed <- FALSE
  if (!is.null(A$s6d_file) && file.exists(kl2f_abs(A$s6d_file, study))) { x <- trimws(readLines(kl2f_abs(A$s6d_file, study), n = 2L, warn = FALSE)); closed <- length(x) == 2L && startsWith(x[1L], "S-6d closed") && identical(x[2L], paste0("label=", lab)) }
  ready$s6d_open <- holds && !closed
  res <- kl2f_assemble(recs, planned, cells, repro, ready)
  res$checks <- c(res$checks, plan_note, sprintf("protocol hash file %s: %d sourced file(s) compared, all equal", kl2f_protocol_name(A$units_tag), n_prot), sprintf("protocol hash file protocol_xb_sha256.txt: %d file(s) compared, all equal", n_prot_xb),   # L2D_6.13fix
                  sprintf("unit records read from %s", basename(kl2f_units_dir(root, A$units_tag))),
                  sprintf("classification: class table %s, xb class table %s, S-6d %s (triggers held: %s; decision file: %s)", if (ready$class_table) "present" else "MISSING", if (ready$class_table_xb) "present" else "MISSING", if (ready$s6d_open) "OPEN" else "not open", holds, if (closed) "closed" else "none"))
  files <- kl2f_write_outputs(res, sdir, ids = unique(units$dataset_id))
  inp <- c(A$units_table, A$fc %||% file.path(out, KL2F$tables[["fc"]]), A$cells, A$repro_file, A$classes_file, A$rows_fc, A$rows_xb, A$rows_u0, A$failed_share_file, A$s6d_file)
  inp <- inp[!vapply(inp, is.null, NA)]
  mani <- rbind(data.frame(role = "input", file = vapply(inp, function(z) basename(z), ""), sha256 = vapply(inp, function(z) kn_run2_sha256(kl2f_abs(z, study)), ""), stringsAsFactors = FALSE),
                data.frame(role = "output", file = basename(files), sha256 = vapply(files, kn_run2_sha256, ""), stringsAsFactors = FALSE),
                data.frame(role = "code_hash", file = "R/kn_l2d_s6_fc_score_Ver4.R", sha256 = kl2f_code_hash(study, "score"), stringsAsFactors = FALSE),   # L2D-S6 fix1   # L2D-S6 fix3   # L2D_6.13fix
                data.frame(role = "note", file = "design/D2d_U3U4_r2.md", sha256 = KL2F$note_sha256, stringsAsFactors = FALSE))
  kn_run2_write_tsv(mani, file.path(sdir, "manifest.tsv"))
  kl2f_sc_say("tables written under %s: %s", sdir, paste(basename(files), collapse = ", "))
  for (ln in res$checks) kl2f_sc_say("  %s", ln)
  invisible(0L)
}
# Package D's scores at distance 2 of the -xb prediction beside the fit's (U 15.3): reads the two runs of code A's scorer, writes l2d_s6_fc_dscores_xb.tsv under <root>/fc_score/<score label>/.
kl2f_sc_dscores <- function(A, study, root, run2, out) {
  if (is.null(A$fit_dir) || is.null(A$xb_dir) || is.null(A$slabel)) stop("--dscores-xb needs --fit-dir, --xb-dir and --score-label", call. = FALSE)
  if (is.null(A$units_tag) || !kl2f_tag_ok(A$units_tag)) stop("--dscores-xb needs --units-tag TAG", call. = FALSE)
  if (!kl1f_label_ok(A$slabel)) stop("--score-label: letters, digits, _ . -; not beginning with a dot", call. = FALSE)
  sdir <- file.path(root, "fc_score", A$slabel); of <- file.path(sdir, "l2d_s6_fc_dscores_xb.tsv")
  if (file.exists(of)) stop(sprintf("refused: %s exists (never overwritten)", of), call. = FALSE)
  kl2f_protocol_check(root, study, "score", protocol = kl2f_protocol_name(A$units_tag)); kl2f_protocol_xb_check(root, study, "score")
  fit_ds <- kl2f_read_plain_tsv(file.path(kl2f_abs(A$fit_dir, study), "l2d_s6_dscores.tsv.gz")); xb_ds <- kl2f_read_plain_tsv(file.path(kl2f_abs(A$xb_dir, study), "l2d_s6_dscores.tsv.gz"))
  flags <- kl2f_read_plain_tsv(file.path(kl2f_abs(A$fit_dir, study), "l2d_s6_fits.tsv"), c("dataset_id", "arm", "rate_id", paste0("in_", names(KL2F$strata_sets))))
  for (cn in c("rmse_d2", "spearman_d2", "coverage95_d2")) { fit_ds[[cn]] <- as.numeric(fit_ds[[cn]]); xb_ds[[cn]] <- as.numeric(xb_ds[[cn]]) }
  # L2D_6.13fix (begin): the plan is the fc table's (data set, arm) rows; a row outside it stops, the planned rows without a fit or an xb row are counted and told
  fc_f <- kl2f_abs(A$fc %||% file.path(out, KL2F$tables[["fc"]]), study)
  if (!file.exists(fc_f)) kl2f_defect(sprintf("the fc table %s (the plan of the comparison) does not exist", basename(fc_f)), "S-6b")
  pl <- kl2f_dscores_plan(fit_ds, xb_ds, kl2f_read_task_table(fc_f))
  for (i in seq_len(nrow(pl))) kl2f_sc_say("plan, form %s, arm %s: %d planned (data set, arm) rows; fit row %d, xb row %d, both %d; no fit row %d, no xb row %d", pl$form[i], pl$arm[i], pl$planned[i], pl$with_fit[i], pl$with_xb[i], pl$with_both[i], pl$no_fit[i], pl$no_xb[i])
  # L2D_6.13fix (end)
  for (d in list(fit_ds, xb_ds)) if (!all(c("dataset_id", "base_id", "arm", "form", "status", "truth_valid") %in% names(d))) kl2f_defect("a dscores table lacks dataset_id, base_id, arm, form, status or truth_valid", "S-6d")
  fit_ds$truth_valid <- fit_ds$truth_valid %in% c(TRUE, "TRUE"); xb_ds$truth_valid <- xb_ds$truth_valid %in% c(TRUE, "TRUE")
  x <- kl2f_dscores_xb(fit_ds, xb_ds, flags)
  if (is.null(x) || !nrow(x)) kl2f_defect("the comparison holds no cell row (no form, arm and cell found in the two dscores tables)", "S-6d")   # L2D_6.13fix: an empty comparison is a defect, not a written file
  kl2f_check_mirror(list(l2d_s6_fc_dscores_xb = x), unique(c(fit_ds$dataset_id, xb_ds$dataset_id)))
  dir.create(sdir, recursive = TRUE, showWarnings = FALSE); kl2f_sc_write(x, of)
  kl2f_sc_say("package D at distance 2, -xb against the fit: %d cell rows written to %s", nrow(x), of)
  invisible(0L)
}
# L2D-S6 change (end)

kl2f_sc_compare <- function(dirs) {
  if (length(dirs) != 2L) stop("--compare takes exactly two score folders", call. = FALSE)
  rd <- function(d) { nm <- paste0(KL2F$mirror_names, ".tsv"); x <- lapply(nm, function(n) { f <- file.path(d, n); if (file.exists(f)) utils::read.delim(f, stringsAsFactors = FALSE, quote = "", comment.char = "", colClasses = "character") else NULL }); names(x) <- KL2F$mirror_names; x }
  r <- kl1f_compare_tables(rd(dirs[1L]), rd(dirs[2L]))
  for (nm in names(r$detail)) kl2f_sc_say("%s: %s", nm, r$detail[[nm]])
  kl2f_sc_say(if (r$equal) "the two score folders agree" else "the two score folders DIFFER")
  invisible(if (r$equal) 0L else 1L)
}

kl2f_sc_main <- function(argv) {
  if (any(argv %in% c("--supersede", "--force"))) stop("refused: --supersede / --force is not an option of a stage-6 script", call. = FALSE)   # L2D-S6 change
  if (nzchar(Sys.getenv("KN_SUPERSEDE"))) stop("refused: KN_SUPERSEDE is set; a stage-6 label is never overwritten", call. = FALSE)   # L2D-S6 change
  study <- Sys.getenv("KN_STUDY")
  mode <- argv[1L]
  if (identical(mode, "--compare")) return(kl2f_sc_compare(argv[-1L]))
  if (is.na(mode) || !(mode %in% c("--presence", "--repro", "--probe", "--xbprobe", "--classify", "--tables", "--dscores-xb"))) stop("usage: kn_l2d_s6_fc_score_Ver4.R --presence|--repro|--probe|--xbprobe|--classify KIND|--tables|--dscores-xb|--compare ...", call. = FALSE)   # L2D-S6 change   # L2D-S6 fix1   # L2D-S6 fix3   # L2D_6.13fix
  kind <- if (mode == "--classify") argv[2L] else NULL
  A <- kl2f_sc_args(argv)
  if (is.null(A$l2d)) stop("--l2d-root is required", call. = FALSE)
  if (!kl2f_label_ok(basename(sub("/+$", "", A$l2d)))) stop(sprintf("refused: the results folder %s is not a stage-6 label folder (l2d_s6_<date>)", A$l2d), call. = FALSE)   # L2D-S6 change
  root <- kl2f_abs(A$l2d, study); out <- kl2f_abs(A$out, study) %||% file.path(root, "tables")
  run2 <- kl2f_abs(A$run2, study) %||% Sys.getenv("KN_RUN2_OUT", file.path(KN_OUT, "run2"))
  if (startsWith(kl1f_norm(root), paste0(kl1f_norm(run2), "/"))) stop("the stage-6 root must not lie below package E's run2 folder", call. = FALSE)   # L2D-S6 change
  A$tasks <- kl2f_abs(A$tasks, study)
  kn_run2_assert_guard()
  # L2D-S6 change (begin; replaces lines 387-388 of the original: the modes of stage 6)
  switch(mode, `--presence` = kl2f_sc_presence(A, study, root, run2, out), `--repro` = kl2f_sc_repro(A, study, root, run2, out), `--probe` = kl2f_sc_probe(A, study, root, run2, out, "probe"), `--xbprobe` = kl2f_sc_probe(A, study, root, run2, out, "xbprobe"),
         `--classify` = kl2f_sc_classify(kind, A, study, root, run2, out), `--tables` = kl2f_sc_tables(A, study, root, run2, out), `--dscores-xb` = kl2f_sc_dscores(A, study, root, run2, out))
  # L2D-S6 change (end)
}

local({
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  if (!is.na(this) && identical(basename(this), "kn_l2d_s6_fc_score_Ver4.R")) {   # L2D-FC fix S-4c   # L2D-S6 change   # L2D-S6 fix1   # L2D-S6 fix3   # L2D_6.13fix
    Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
    source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) kn_guard first
    suppressPackageStartupMessages(library(digest))                                   # (2) packages and sources
    if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
    for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_measures.R", "kn_forecast_measures.R", "kn_e4_lib.R", "kn_e2_lib.R", "kn_l2d_s6_fc_lib.R", "kn_l2d_s6_fc_units_Ver4.R", "kn_l2d_s6_fc_make_tasks_Ver2.R"))   # L2D-FC fix S-4c: the units file is the Ver3 file   # L2D-S6 change   # L2D-S6 fix1   # L2D-S6 fix3   # L2D_6.13fix
      source(file.path(Sys.getenv("KN_STUDY"), "R", f))
    KL2F$dscores <<- c("rmse_d2", "spearman_d2", "coverage95_d2")   # defect 2 of RED: set here, after the library is sourced (the top-level line above needs it loaded)   # L2D-S6 fix3   # L2D_6.13fix: `<<-`: inside local() the `<-` made a LOCAL copy of KL2F, the global one kept no `dscores`, and --dscores-xb ran its score loop over nothing and wrote an empty table
    argv <- commandArgs(trailingOnly = TRUE)
    kn_guard_install(sealed = file.path(Sys.getenv("KN_STUDY"), "isolation", "SEALED.tsv"), allowed = KN_ALLOWED, strict = TRUE)
    kn_split_guard_start()                                                             # (3) the guard, LAST
    if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)
    st <- tryCatch(kl2f_sc_main(argv), error = function(e) e)
    if (inherits(st, "error")) {
      code <- if (inherits(st, c("kn_sealed_split_read", "kn_sealed_read", "kn_outside_allowed_read"))) KR2$exit_guard else 1L
      message("kn_l2d_s6_fc_score: ", if (code == KR2$exit_guard) "GUARD REFUSAL (stop rule of PLAN 13): " else "", conditionMessage(st))   # L2D-S6 change
      quit(status = code)
    }
    quit(status = st)
  }
})
