# L2D-FC fix S-4c (Ver3 of R/kn_l2d_fc_score_Ver2.R, which is unchanged; log/L2D_4.13f.md): --tables reads the unit records of the rerun from <root>/fc_units_<TAG>/ (--units-tag TAG, required, u followed by digits) and checks the protocol file <root>/protocol_sha256_<TAG>.txt;
#   the other modes are the Ver2 modes. Every file name in the comments, the manifest, the usage text and the source loop points at the Ver3 files; every code line that differs from Ver2 is marked `# L2D-FC fix S-4c`.
# kn_l2d_fc_score_Ver3.R -- Ver2 of R/kn_l2d_fc_score.R after the audit log/L2D_4.5.md (fixes marked `L2D-FC fix1`, with the finding number: 2 probe without T; 4 order 0 sees every pending table; 5 trigger 4 cannot be skipped; 16 the S-4d decision names the label; 17 the cells file takes the manifest's inputs only). Presence, item R, the probe, the classification, the tables and the comparison of stage 4's forecasts (step 4.4, code B; design/D2d_STAGE4_r2.md 9.3, 9.5 to 9.7, 10, 12).
#   Rscript R/kn_l2d_fc_score_Ver3.R --presence --l2d-root DIR [--tasks U2_TABLE] [--run2-root DIR] [--out DIR] [--e4-tables-dir DIR]
#   Rscript R/kn_l2d_fc_score_Ver3.R --repro    --l2d-root DIR --tasks REPRO_TABLE [--run2-root DIR] [--out DIR]
#   Rscript R/kn_l2d_fc_score_Ver3.R --probe    --l2d-root DIR --tasks PROBE_TABLE --states FILE --jobs FILE [--run2-root DIR] [--out DIR]          (R_LIBS = lib_l2d_form: it opens the U2 fit records)
#   Rscript R/kn_l2d_fc_score_Ver3.R --classify TABLE_KIND --l2d-root DIR --tasks TABLE --states FILE --jobs FILE [--presence-file FILE: REQUIRED for u2 (trigger 4 of S-4d needs it; L2D-FC fix1, finding 5)] [--run2-root DIR] [--out DIR]     (TABLE_KIND repro, probe, u2 or u0)
#   Rscript R/kn_l2d_fc_score_Ver3.R --tables   --l2d-root DIR --units-table T --truth-cells FILE --score-label S [--u2-table T] [--repro-file F] [--classes-file F] [--rows-file-u2 F] [--rows-file-u0 F] [--failed-share-file F] [--s4d-file F] [--run2-root DIR]
#   Rscript R/kn_l2d_fc_score_Ver3.R --compare DIR_A DIR_B
# All paths are relative to KN_STUDY or absolute inside it; the output folders are fresh and hold no sealed id. No mode runs an engine. A label is never overwritten (a score label folder that has its tables is refused).
#   --presence  (N 9.3) for every (data set, arm) of the u2 table: K0 present, completed, its status, identity (a) and its reason; N, T and the target record present. Writes l2d_s4_fc_presence.tsv (stays on RED),
#               l2d_s4_fc_presence_counts.tsv (per group, rate id, arm; no data set id) and the shares of data sets without T or without a target record per group (told to Tao above 10%); lists every
#               <run2>/truth_counts/*/truth_cells.tsv with its sha256 and chooses the cells file by the rule of N 9.5 (l2d_s4_fc_cells_files.tsv, l2d_s4_fc_cells_choice.tsv).
#   --repro     item R: kl1f_item_r of every F-L2d-U0 record of the repro table against its K0 (the eleven fields of N 3.4); one difference is stop S-4b (exit 1). Writes l2d_s4_fc_repro.tsv (names both nodes).
#   --probe     the F-L2d-U2 path run before its array (N 9.3): the Slurm task COMPLETED with exit 0, the record and its run record, identity (a) against the U2 fit, the map equal to the fit record's, no horizon with
#               `fit failed`, `fit has no map` or `engine error caught and recorded`, checks (b) and (c) against K0. One row that does not pass is stop S-4b (exit 1). Writes l2d_s4_fc_probe.tsv.
#   --classify  (N 9.7) the classification of the rows of one forecast table by the runner library's own functions: a completed record (ok, partial, error) is its state; input_missing is judged under the fit
#               root of the row's variant; every other row goes to kn_run2_classify() with the sacct records. Writes <root>/failed/<table>__<tag>__fc_rows.tsv (rows that are not completed), merges the table's
#               rows into l2d_s4_fc_classes.tsv and l2d_s4_fc_failed_share.tsv (the four triggers of stop S-4d).
#   --tables    (N 9.4 to 9.6, 10) every unit record, the cells, row F, the position, Fig. 2d, the map facts, the counts, items R, D and S; written under <root>/fc_score/<score label>/.
#   --compare   two score folders: the mirrored summaries equal within 1e-9 * max(1, |value|), every word, row and count identical.
# Setup order of rule 1 (PLAN_Ver5 5): kn_boot_guard first, packages and sources, kn_split_guard_start() LAST; kn_run2_assert_guard() before every read. Every scoring job (--tables, --compare is exempt: it
# reads summaries only) compares today's sha256 of the files it sources with <root>/protocol_sha256.txt at its start (N 12).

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
# The four triggers of stop S-4d for one table: `cls` the classes, `rows` the task rows; trigger 4 only when `t4` is given. Returns a data frame.
kl2f_s4d_triggers <- function(table, rows, cls, t4 = NULL) {
  sub <- cls$class != "not_submitted"
  one <- function(trigger, text, value, bound, n, den, holds) data.frame(table = table, trigger = trigger, description = text, value = value, bound = bound, n = n, n_den = den, holds = holds, stringsAsFactors = FALSE)
  var <- unique(rows$variant)
  rbind(
    one(1L, "rows of class guard_refusal", sum(cls$class == "guard_refusal"), 0, sum(cls$class == "guard_refusal"), nrow(cls), sum(cls$class == "guard_refusal") > 0),
    one(2L, "rows of class failed_crash whose last exit code is 1", sum(cls$class == "failed_crash" & cls$last_exit_code %in% 1L), 0, sum(cls$class == "failed_crash" & cls$last_exit_code %in% 1L), nrow(cls),
        any(cls$class == "failed_crash" & cls$last_exit_code %in% 1L)),
    one(3L, sprintf("share of final failures among the submitted %s rows", paste(var, collapse = ",")), if (sum(sub)) sum(cls$final & sub) / sum(sub) else NA_real_, KL2F$s4d_share, sum(cls$final & sub), sum(sub),
        isTRUE(sum(sub) > 0 && sum(cls$final & sub) / sum(sub) > KL2F$s4d_share)),
    if (is.null(t4)) one(4L, "share of F-L2d-U2 rows with an engine error recorded, among those whose default member has none (not evaluated for this table)", NA_real_, KL2F$s4d_share, NA_integer_, NA_integer_, NA)
    else one(4L, "share of F-L2d-U2 rows with an engine error recorded, among those whose default member has none", t4$share, KL2F$s4d_share, t4$n_num, t4$n_den, isTRUE(t4$share > KL2F$s4d_share)))
}

# ---- the probe (N 9.3) ----------------------------------------------------------------------------------------------------------------

# One probe row. `info`: the forecast record of the row; `fit`: the U2 fit (kl2f_fit_info); `fit_rec`: the fit record (opened under lib_l2d_form); `k0`: the K0 record info; `slurm`: list(state, exit) or NULL;
# `T_parent`: the parent hash of T. Returns a one-row data frame; `pass` is TRUE only when every item holds.
kl2f_probe_row <- function(row, info, fit, fit_rec, k0, slurm, T_parent, T_done = !is.na(T_parent)) {   # L2D-FC fix1 (finding 2): T_done
  why <- character(0); chk <- function(ok, msg) { if (!isTRUE(ok)) why <<- c(why, msg); isTRUE(ok) }
  slurm_ok <- !is.null(slurm) && grepl("^COMPLETED", slurm$state) && identical(sub(":.*", "", slurm$exit), "0"); chk(slurm_ok, "the Slurm task did not end COMPLETED with exit 0")
  done <- chk(kl1f_done(info), "the forecast record or its completed run record is missing")
  ida <- if (done) kl1f_id_a(info, fit) else list(ok = FALSE, reason = "no record")
  id_a <- chk(done && ida$ok && identical(as.character(info$rec$fit_ids$fit_id), fit$id), paste("identity (a) against the U2 fit:", ida$reason))
  map_ok <- chk(done && !is.null(info$rec$map) && !is.null(fit_rec$map) && identical(info$rec$map[, c("k", "mean")], fit_rec$map[, c("k", "mean")]), "the forecast record's map[, c(k, mean)] is not identical to the fit record's")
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
             record_status = info$status, id_a = id_a, map_identical = map_ok, bad_status = bad_status, id_b = id_b, id_c = id_c, node = info$node, pass = !length(why), reason = paste(why, collapse = "; "), stringsAsFactors = FALSE)
}

# ---- reading what the classification and the tables need (guarded) ----------------------------------------------------------------------------

kl2f_sc_args <- function(a) {
  opt <- function(k, d = NULL) if (k %in% a) a[match(k, a) + 1L] else d
  list(l2d = opt("--l2d-root"), run2 = opt("--run2-root"), out = opt("--out"), tasks = opt("--tasks"), states = opt("--states"), jobs = opt("--jobs"), e4 = opt("--e4-tables-dir"),
       presence_file = opt("--presence-file"), units_table = opt("--units-table"), cells = opt("--truth-cells"), slabel = opt("--score-label"), u2 = opt("--u2-table"), repro_file = opt("--repro-file"),
       units_tag = opt("--units-tag"), classes_file = opt("--classes-file"),   # L2D-FC fix S-4c: units_tag
        rows_u2 = opt("--rows-file-u2"), rows_u0 = opt("--rows-file-u0"), failed_share_file = opt("--failed-share-file"), s4d_file = opt("--s4d-file"))
}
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
# L2D-FC fix1 (begin; finding 4): a rows file (R/kn_l2d_fc_score_Ver3.R --classify) is read only for the table its name and its rows say it belongs to
kl2f_read_rows_file <- function(f, kind) {
  if (!startsWith(basename(f), paste0(sub("\\.tsv$", "", KL2F$tables[[kind]]), "__"))) kl2f_defect(sprintf("the rows file %s does not belong to the %s table (its name must begin %s__)", basename(f), kind, sub("\\.tsv$", "", KL2F$tables[[kind]])))
  x <- kl2f_read_plain_tsv(f, c("dataset_id", "arm", "class", "variant"))
  want <- if (kind == "u2") "F-L2d-U2" else "F-L2d-U0"
  if (nrow(x) && !all(x$variant == want)) kl2f_defect(sprintf("the rows file %s holds rows of another variant than %s", basename(f), want))
  x
}
# The planned rows of a table that are neither completed (by their forecast files) nor classified input_missing or a final failure: pending, however the rows file lists them.
kl2f_pending <- function(tab, state, rows) {
  completed <- state %in% c("ok", "partial", "error")
  listed <- if (is.null(rows) || !nrow(rows)) rep(NA_character_, nrow(tab)) else rows$class[match(paste(tab$dataset_id, tab$arm), paste(rows$dataset_id, rows$arm))]
  settled <- completed | listed %in% c("input_missing", KL2F$status_final)
  tab[!settled, c("dataset_id", "arm"), drop = FALSE]
}
# L2D-FC fix1 (end)
kl2f_message_of <- function(info) if (kl1f_done(info)) kn_run2_record_value(info$run, "message") else NA_character_

# ---- the modes -------------------------------------------------------------------------------------------------------------------------------

kl2f_sc_presence <- function(A, study, root, run2, out) {
  tasks <- kl2f_read_task_table(A$tasks %||% file.path(out, KL2F$tables[["u2"]]))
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
  kl2f_sc_write(pres, file.path(out, "l2d_s4_fc_presence.tsv")); kl2f_sc_write(pc$counts, file.path(out, "l2d_s4_fc_presence_counts.tsv")); kl2f_sc_write(pc$shares, file.path(out, "l2d_s4_fc_presence_shares.tsv"))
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
  kl2f_sc_write(files, file.path(out, "l2d_s4_fc_cells_files.tsv")); kl2f_sc_write(data.frame(file = ch$file, sha256 = ch$sha256, rule = ch$rule, stringsAsFactors = FALSE), file.path(out, "l2d_s4_fc_cells_choice.tsv"))
  kl2f_sc_say("cells file: %s (%s)", ch$file %||% "NOT SETTLED", ch$rule)
  if (is.na(ch$file)) kl2f_sc_say("ATTENTION: the cells file is not settled; the main session is told at step 4.11 and no unit task is submitted")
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
  kl2f_sc_write(x, file.path(out, "l2d_s4_fc_repro.tsv"))
  kl2f_sc_say("item R: %d reproduction(s), %d identical, %d differ", nrow(x), sum(x$ok), sum(!x$ok))
  if (any(!x$ok)) { kl2f_sc_say("STOP S-4b: item R differs for %d row(s): %s", sum(!x$ok), paste(unique(x$differ[!x$ok]), collapse = " | ")); return(invisible(1L)) }
  invisible(0L)
}

kl2f_sc_probe <- function(A, study, root, run2, out) {
  tab <- kl2f_read_task_table(A$tasks %||% file.path(out, KL2F$tables[["probe"]]))
  if (is.null(A$states) || is.null(A$jobs)) stop("--probe needs --states and --jobs (the Slurm evidence of the probe's tasks)", call. = FALSE)
  sj <- kl2f_read_sacct(kl2f_abs(A$states, study), kl2f_abs(A$jobs, study))
  j <- merge(sj$sacct, sj$jobs, by = "job"); j$task <- j$index + j$offset; j <- j[order(j$order, j$job), , drop = FALSE]; last <- j[!duplicated(j$task, fromLast = TRUE), , drop = FALSE]
  ns_before <- loadedNamespaces()
  rows <- lapply(seq_len(nrow(tab)), function(i) {
    p <- tab[i, ]; rate <- p$rate_id; d <- p$dataset_id; a <- p$arm
    info <- kl2f_info(root, "karst", rate, kl2f_fc_id(d, a, rate, "F-L2d-U2"))
    fit <- kl2f_fit_info(root, rate, kl2f_fit_id(d, a, rate, "L2d-U2"))
    kn_run2_assert_guard()
    fit_rec <- if (isTRUE(fit$completed)) readRDS(fit$file) else NULL                      # the U2 fit record with its state: opened under lib_l2d_form, as the fit side does
    k0 <- kl2f_info(run2, "karst", rate, kl2f_e_fc_id(d, a, rate, "K0"))
    tt <- kl2f_info(run2, "ref_true_landscape", rate, kl2f_e_fc_id(d, a, rate, "T"))
    m <- match(p$task, last$task)
    kl2f_probe_row(p, info, fit, fit_rec, k0, if (is.na(m)) NULL else list(state = last$state[m], exit = last$exit[m]), tt$parent_sha, T_done = kl1f_done(tt))   # L2D-FC fix1 (finding 2)
  })
  x <- do.call(rbind, rows)
  kl2f_sc_write(x, file.path(out, "l2d_s4_fc_probe.tsv"))
  added <- setdiff(loadedNamespaces(), ns_before)
  kl2f_sc_say("probe: %d row(s), %d pass; namespaces loaded by reading the fit records: %s", nrow(x), sum(x$pass), if (length(added)) paste(added, collapse = ", ") else "none")
  if ("karst" %in% loadedNamespaces()) kl2f_sc_say("a karst namespace is loaded, from %s", dirname(system.file(package = "karst")))
  if (any(!x$pass)) { kl2f_sc_say("STOP S-4b: %d probe row(s) do not pass: %s", sum(!x$pass), paste(unique(x$reason[!x$pass]), collapse = " | ")); return(invisible(1L)) }
  invisible(0L)
}

kl2f_sc_classify <- function(kind, A, study, root, run2, out) {
  if (!(kind %in% c("repro", "probe", "u2", "u0"))) stop("--classify takes repro, probe, u2 or u0", call. = FALSE)
  # L2D-FC fix1 (begin; finding 5): trigger 4 of S-4d cannot be skipped: the u2 classification needs the presence table
  if (kind == "u2" && is.null(A$presence_file)) stop("--classify u2 needs --presence-file: trigger 4 of stop S-4d must be evaluated", call. = FALSE)
  # L2D-FC fix1 (end)
  tab <- kl2f_read_task_table(A$tasks %||% file.path(out, KL2F$tables[[kind]]))
  if (is.null(A$states) || is.null(A$jobs)) stop("--classify needs --states and --jobs", call. = FALSE)
  sj <- kl2f_read_sacct(kl2f_abs(A$states, study), kl2f_abs(A$jobs, study))
  files <- vapply(seq_len(nrow(tab)), function(i) kn_run2_out_file(root, tab[i, ]), "")
  state <- vapply(files, kn_run2_row_state, "")
  fit_root <- ifelse(tab$variant == "F-L2d-U2", root, run2)
  fits <- vapply(seq_len(nrow(tab)), function(i) kn_run2_out_file(fit_root[i], list(kind = "fit", method = "karst", rate_id = tab$rate_id[i], row_id = tab$fit_ids[i])), "")
  input_missing <- !(file.exists(fits) & file.exists(paste0(fits, ".run.tsv")))
  cls <- kl2f_classify(tab, state, sj$sacct, sj$jobs, input_missing)
  tag <- sub("^.*__([A-Za-z0-9.]+)__states\\.txt$", "\\1", basename(A$states))             # the stamp of the usage files hpc/l2d_fc_job_submit_Ver3.sh wrote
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
  if (kind == "u2") {
    pres <- kl2f_read_plain_tsv(kl2f_abs(A$presence_file, study), c("dataset_id", "arm", "k0_ok")); ok0 <- pres$k0_ok[match(paste(tab$dataset_id, tab$arm), paste(pres$dataset_id, pres$arm))] == "TRUE"
    dm <- vapply(seq_len(nrow(tab)), function(i) { if (isTRUE(ok0[i])) kl2f_message_of(kl2f_info(run2, "karst", tab$rate_id[i], kl2f_e_fc_id(tab$dataset_id[i], tab$arm[i], tab$rate_id[i], "K0")))
                                                    else kl2f_message_of(kl2f_info(root, "karst", tab$rate_id[i], kl2f_fc_id(tab$dataset_id[i], tab$arm[i], tab$rate_id[i], "F-L2d-U0"))) }, "")
    um <- vapply(seq_len(nrow(tab)), function(i) kl2f_message_of(kl2f_info(root, "karst", tab$rate_id[i], kl2f_fc_id(tab$dataset_id[i], tab$arm[i], tab$rate_id[i], "F-L2d-U2"))), "")
    t4 <- kl2f_trigger4(um, dm)
  }
  tr <- kl2f_s4d_triggers(kind, tab, cls, t4)
  merge_into(cc, file.path(out, "l2d_s4_fc_classes.tsv"), kind); merge_into(tr, file.path(out, "l2d_s4_fc_failed_share.tsv"), kind)
  tb <- table(cls$class)
  kl2f_sc_say("classification of %s (%d rows): %s", KL2F$tables[[kind]], nrow(tab), paste(names(tb), as.integer(tb), sep = " ", collapse = ", "))
  pend <- sum(cls$class %in% KL2F$status_pending)
  if (pend) kl2f_sc_say("PENDING: %d row(s) are still oom, cancelled, active or not_submitted: the classification is not final", pend)
  if (any(tr$holds %in% TRUE)) kl2f_sc_say("STOP S-4d candidate: trigger(s) %s hold for the %s table: the main session reads them before step 4.13", paste(tr$trigger[tr$holds %in% TRUE], collapse = ","), kind)
  invisible(0L)
}

kl2f_sc_tables <- function(A, study, root, run2, out) {
  if (is.null(A$units_table) || is.null(A$cells) || is.null(A$slabel)) stop("--tables needs --units-table, --truth-cells and --score-label", call. = FALSE)
  if (is.null(A$units_tag) || !kl2f_tag_ok(A$units_tag)) stop("--tables needs --units-tag TAG (the unit-folder tag of the rerun: u followed by digits, e.g. u3)", call. = FALSE)   # L2D-FC fix S-4c
  if (!kl1f_label_ok(A$slabel)) stop("--score-label: letters, digits, _ . -; not beginning with a dot", call. = FALSE)
  sdir <- file.path(root, "fc_score", A$slabel)
  if (file.exists(file.path(sdir, "l2d_s4_fc_cells.tsv"))) stop(sprintf("refused: %s has its tables (a score label is never overwritten)", sdir), call. = FALSE)
  n_prot <- kl2f_protocol_check(root, study, "score", protocol = kl2f_protocol_name(A$units_tag))   # L2D-FC fix S-4c: the protocol file of this tag
  units <- kl2f_read_task_table(kl2f_abs(A$units_table, study))
  u2 <- kl2f_read_task_table(kl2f_abs(A$u2 %||% file.path(out, KL2F$tables[["u2"]]), study))
  recs <- list(); inputs <- character(0)
  for (i in seq_len(nrow(units))) {
    f <- kl2f_units_file_tag(root, units$rate_id[i], units$dataset_id[i], A$units_tag); rf <- paste0(f, ".run.tsv")   # L2D-FC fix S-4c: <root>/fc_units_<tag>/
    kn_run2_assert_guard()
    if (!(file.exists(f) && file.exists(rf))) kl2f_defect(sprintf("the unit record of a data set is missing or not completed (%s)", basename(f)), "S-4c")
    if (!identical(kn_run2_record_value(kn_run2_read_record(rf), "status"), "ok") || !identical(kn_run2_sha256(f), kn_run2_record_value(kn_run2_read_record(rf), "result_sha256")))
      kl2f_defect(sprintf("the unit record %s is not ok or differs from its run record", basename(f)), "S-4c")
    r <- readRDS(f); recs <- c(recs, r$records)
  }
  planned <- u2[, c("dataset_id", "group", "rate_id", "arm", "generator")]
  planned$in_pilot <- units$in_pilot[match(planned$dataset_id, units$dataset_id)]
  cells <- kl2f_read_cells(kl2f_abs(A$cells, study))
  repro <- NULL
  if (!is.null(A$repro_file)) { x <- kl2f_read_plain_tsv(kl2f_abs(A$repro_file, study)); repro <- data.frame(group = x$group, arm = x$arm, rate_id = x$rate_id, rank = as.integer(x$rank), ok = x$ok == "TRUE", differ = x$differ, node_K0 = x$node_K0, node_F = x$node_F, stringsAsFactors = FALSE) }
  # the state of the classification (N 9.7, 10.2 order 0)
  # L2D-FC fix1 (begin; finding 4): order 0 sees every table that is run (u2, and u0 when it exists), checks that each rows file belongs to its table, and derives the pending rows from the forecast files plus the classes:
  # a planned row is settled when its forecast record is completed (ok, partial, error) or its class is input_missing or a final failure; every other row is pending, whatever the rows file says of it
  has_u0 <- file.exists(file.path(out, KL2F$tables[["u0"]]))
  ready <- list(class_table = FALSE, s4d_open = FALSE, pending = NULL)
  if (!is.null(A$classes_file) && file.exists(kl2f_abs(A$classes_file, study))) {
    cl <- kl2f_read_plain_tsv(kl2f_abs(A$classes_file, study))
    ready$class_table <- "u2" %in% cl$table && (!has_u0 || "u0" %in% cl$table)
  }
  pend <- list(); rows_ok <- TRUE
  for (k in c("u2", if (has_u0) "u0")) {
    rf <- kl2f_abs(if (k == "u2") A$rows_u2 else A$rows_u0, study)
    if (is.null(rf) || !file.exists(rf)) { rows_ok <- FALSE; next }
    rows_k <- kl2f_read_rows_file(rf, k)
    tab_k <- if (k == "u2") u2 else kl2f_read_task_table(file.path(out, KL2F$tables[["u0"]]))
    st_k <- vapply(seq_len(nrow(tab_k)), function(i) kn_run2_row_state(kn_run2_out_file(root, tab_k[i, ])), "")
    pend[[k]] <- kl2f_pending(tab_k, st_k, rows_k)
  }
  if (!rows_ok) ready$class_table <- FALSE
  ready$pending <- if (length(pend)) do.call(rbind, pend) else NULL
  holds <- FALSE
  if (!is.null(A$failed_share_file) && file.exists(kl2f_abs(A$failed_share_file, study))) {
    fs <- kl2f_read_plain_tsv(kl2f_abs(A$failed_share_file, study)); fs <- fs[fs$table %in% c("u2", "u0"), , drop = FALSE]
    holds <- any(fs$holds %in% "TRUE")
    t4 <- fs$holds[fs$table == "u2" & fs$trigger == "4"]
    if (!length(t4) || is.na(t4) || !(t4 %in% c("TRUE", "FALSE"))) ready$class_table <- FALSE      # trigger 4 was never evaluated: not readable
  } else ready$class_table <- FALSE
  # the decision of S-4d is bound to the label (remark 16): line 1 begins `S-4d closed`, line 2 is `label=<label>`
  lab <- basename(sub("/+$", "", root)); closed <- FALSE
  if (!is.null(A$s4d_file) && file.exists(kl2f_abs(A$s4d_file, study))) { x <- trimws(readLines(kl2f_abs(A$s4d_file, study), n = 2L, warn = FALSE)); closed <- length(x) == 2L && startsWith(x[1L], "S-4d closed") && identical(x[2L], paste0("label=", lab)) }
  ready$s4d_open <- holds && !closed
  # L2D-FC fix1 (end)
  res <- kl2f_assemble(recs, planned, cells, repro, ready)
  res$checks <- c(res$checks, sprintf("protocol hash file %s: %d sourced file(s) compared, all equal", kl2f_protocol_name(A$units_tag), n_prot), sprintf("unit records read from %s", basename(kl2f_units_dir(root, A$units_tag))),   # L2D-FC fix S-4c
                  sprintf("classification: class table %s, S-4d %s (triggers held: %s; decision file: %s)", if (ready$class_table) "present" else "MISSING", if (ready$s4d_open) "OPEN" else "not open", holds, if (closed) "closed" else "none"))
  files <- kl2f_write_outputs(res, sdir, ids = unique(units$dataset_id))
  inp <- c(A$units_table, A$u2 %||% file.path(out, KL2F$tables[["u2"]]), A$cells, A$repro_file, A$classes_file, A$rows_u2, A$rows_u0, A$failed_share_file, A$s4d_file)   # L2D-FC fix1 (finding 4)
  inp <- inp[!vapply(inp, is.null, NA)]
  mani <- rbind(data.frame(role = "input", file = vapply(inp, function(z) basename(z), ""), sha256 = vapply(inp, function(z) kn_run2_sha256(kl2f_abs(z, study)), ""), stringsAsFactors = FALSE),
                data.frame(role = "output", file = basename(files), sha256 = vapply(files, kn_run2_sha256, ""), stringsAsFactors = FALSE),
                data.frame(role = "code_hash", file = "R/kn_l2d_fc_score_Ver3.R", sha256 = kl2f_code_hash(study, "score"), stringsAsFactors = FALSE),   # L2D-FC fix S-4c: names the Ver3 file
                data.frame(role = "note", file = "design/D2d_STAGE4_r2.md", sha256 = KL2F$note_sha256, stringsAsFactors = FALSE))
  kn_run2_write_tsv(mani, file.path(sdir, "manifest.tsv"))
  kl2f_sc_say("tables written under %s: %s", sdir, paste(basename(files), collapse = ", "))
  for (ln in res$checks) kl2f_sc_say("  %s", ln)
  invisible(0L)
}

kl2f_sc_compare <- function(dirs) {
  if (length(dirs) != 2L) stop("--compare takes exactly two score folders", call. = FALSE)
  rd <- function(d) { nm <- paste0(KL2F$mirror_names, ".tsv"); x <- lapply(nm, function(n) { f <- file.path(d, n); if (file.exists(f)) utils::read.delim(f, stringsAsFactors = FALSE, quote = "", comment.char = "", colClasses = "character") else NULL }); names(x) <- KL2F$mirror_names; x }
  r <- kl1f_compare_tables(rd(dirs[1L]), rd(dirs[2L]))
  for (nm in names(r$detail)) kl2f_sc_say("%s: %s", nm, r$detail[[nm]])
  kl2f_sc_say(if (r$equal) "the two score folders agree" else "the two score folders DIFFER")
  invisible(if (r$equal) 0L else 1L)
}

kl2f_sc_main <- function(argv) {
  if (any(argv %in% c("--supersede", "--force"))) stop("refused: --supersede / --force is not an option of a stage-4 script", call. = FALSE)
  if (nzchar(Sys.getenv("KN_SUPERSEDE"))) stop("refused: KN_SUPERSEDE is set; a stage-4 label is never overwritten", call. = FALSE)
  study <- Sys.getenv("KN_STUDY")
  mode <- argv[1L]
  if (identical(mode, "--compare")) return(kl2f_sc_compare(argv[-1L]))
  if (is.na(mode) || !(mode %in% c("--presence", "--repro", "--probe", "--classify", "--tables"))) stop("usage: kn_l2d_fc_score_Ver3.R --presence|--repro|--probe|--classify KIND|--tables|--compare ...", call. = FALSE)   # L2D-FC fix S-4c
  kind <- if (mode == "--classify") argv[2L] else NULL
  A <- kl2f_sc_args(argv)
  if (is.null(A$l2d)) stop("--l2d-root is required", call. = FALSE)
  if (!kl2f_label_ok(basename(sub("/+$", "", A$l2d)))) stop(sprintf("refused: the results folder %s is not a stage-4 label folder (l2d_s4_<date>)", A$l2d), call. = FALSE)
  root <- kl2f_abs(A$l2d, study); out <- kl2f_abs(A$out, study) %||% file.path(root, "tables")
  run2 <- kl2f_abs(A$run2, study) %||% Sys.getenv("KN_RUN2_OUT", file.path(KN_OUT, "run2"))
  if (startsWith(kl1f_norm(root), paste0(kl1f_norm(run2), "/"))) stop("the stage-4 root must not lie below package E's run2 folder", call. = FALSE)
  A$tasks <- kl2f_abs(A$tasks, study)
  kn_run2_assert_guard()
  switch(mode, `--presence` = kl2f_sc_presence(A, study, root, run2, out), `--repro` = kl2f_sc_repro(A, study, root, run2, out), `--probe` = kl2f_sc_probe(A, study, root, run2, out),
         `--classify` = kl2f_sc_classify(kind, A, study, root, run2, out), `--tables` = kl2f_sc_tables(A, study, root, run2, out))
}

local({
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  if (!is.na(this) && identical(basename(this), "kn_l2d_fc_score_Ver3.R")) {   # L2D-FC fix S-4c
    Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
    source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) kn_guard first
    suppressPackageStartupMessages(library(digest))                                   # (2) packages and sources
    if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
    for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_measures.R", "kn_forecast_measures.R", "kn_e4_lib.R", "kn_e2_lib.R", "kn_l2d_fc_lib_Ver2.R", "kn_l2d_fc_units_Ver3.R", "kn_l2d_fc_make_tasks_Ver2.R"))   # L2D-FC fix S-4c: the units file is the Ver3 file
      source(file.path(Sys.getenv("KN_STUDY"), "R", f))
    argv <- commandArgs(trailingOnly = TRUE)
    kn_guard_install(sealed = file.path(Sys.getenv("KN_STUDY"), "isolation", "SEALED.tsv"), allowed = KN_ALLOWED, strict = TRUE)
    kn_split_guard_start()                                                             # (3) the guard, LAST
    if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)
    st <- tryCatch(kl2f_sc_main(argv), error = function(e) e)
    if (inherits(st, "error")) {
      code <- if (inherits(st, c("kn_sealed_split_read", "kn_sealed_read", "kn_outside_allowed_read"))) KR2$exit_guard else 1L
      message("kn_l2d_fc_score: ", if (code == KR2$exit_guard) "GUARD REFUSAL (stop rule of PLAN 13): " else "", conditionMessage(st))
      quit(status = code)
    }
    quit(status = st)
  }
})
