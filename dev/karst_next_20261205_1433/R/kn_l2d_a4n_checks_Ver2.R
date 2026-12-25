# kn_l2d_a4n_checks.R -- the checks of part b of step 3.1 (line L2d, Amendment 4): classification of fit and forecast tables, the start check of U4a and U4b, the per-forecast checks and the neutral check.
# A new file. Originals of the marked blocks: kn_a4c_mode_classify (R/kn_l2d_a4c_checks_Ver2.R), kn_a4c_fc_classify, kn_a4c_perfc_one, kn_a4c_perfc_verdict and kn_a4c_fc_perfc (R/kn_l2d_a4c_fc_checks_Ver2.R),
# kn_l2d_cpl_modes_table, kn_l2d_cpl_modes_reading and kn_l2d_cpl_modes_stops (R/kn_l2d_cpl_score_Ver3.R). A changed or new line of a copied block carries `L2D-A4n change`. The helpers of those files are sourced unchanged.
#
# L2D-A4n fix1 (audit M1, S1, remark 1): Ver2 of R/kn_l2d_a4n_checks.R (which stays). The data sets without cells on a training day (tables/l2d_a4n_unusable.tsv) are counted in every check, expected against found; the start check
# prints the starts per form and level; the classification of a forecast table prints the recorded engine errors per member and arm; the end file of a classification that STOPs says how many rows are pending; new mode records.   # L2D-A4n fix1
#   Rscript R/kn_l2d_a4n_checks_Ver2.R records --l2d-root DIR --tasks TABLE --list LIST [--states FILE --jobs FILE]   (reads the records of the listed tasks of one table; a reading aid)   # L2D-A4n fix1
#   Rscript R/kn_l2d_a4n_checks_Ver2.R fit_classify --l2d-root DIR --tasks TABLE --states FILE --jobs FILE   (R_LIBS = lib_l2d_form3)   # L2D-A4n fix1
#   Rscript R/kn_l2d_a4n_checks_Ver2.R start_check  --l2d-root DIR                                           (R_LIBS = lib_l2d_form3)   # L2D-A4n fix1
#   Rscript R/kn_l2d_a4n_checks_Ver2.R fc_classify  --l2d-root DIR --tasks TABLE --states FILE --jobs FILE   # L2D-A4n fix1
#   Rscript R/kn_l2d_a4n_checks_Ver2.R perfc        --l2d-root DIR                                           (R_LIBS = lib_l2d_form3)   # L2D-A4n fix1
# Setup order of rule 1: kn_boot_guard first, packages and sources, kn_split_guard_start() LAST; kn_run2_assert_guard() before every read. No mode runs a fit or an engine. Nothing is overwritten.
# Every check is repeatable under the same label, one file or folder per attempt; THE NEWEST ATTEMPT COUNTS and one that did not finish does not pass:
#   classify: <root>/failed/<table>__<stamp>__<fit|fc>_begin.txt first, __<fit|fc>_rows.tsv, and __<fit|fc>_end.txt last (PASS, STOP or PENDING)
#   start_check: <root>/tables/l2d_a4n_start_check/<stamp>/ (verdict: the last line of start_check.txt, written last)
#   perfc:       <root>/tables/l2d_a4n_fc_perfc/<stamp>/ (verdict: verdict.txt, written last)
if (!identical(basename(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "kn_l2d_a4n_checks_Ver2.R")) {   # L2D-A4n fix1
  if (!exists("kn_a4n_frame", mode = "function")) source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_l2d_a4n_fc_lib.R"))
  if (!exists("kl2f_perfc_row", mode = "function")) source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_l2d_a4c_fc_checks_Ver2.R"))
  if (!exists("kn_a4n_unusable_ids", mode = "function")) source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_l2d_a4n_unusable.R"))   # L2D-A4n fix1
}

# a stamp that no earlier classification of this table has; the begin file is written before anything is read
kn_a4n_claim <- function(root, tag, suffix) {
  dir.create(file.path(root, "failed"), recursive = TRUE, showWarnings = FALSE)
  repeat {
    stamp <- kn_a4c_stamp()
    f <- file.path(root, "failed", sprintf("%s__%s__%s_%s", tag, stamp, suffix, c("begin.txt", "rows.tsv", "end.txt")))
    if (!any(file.exists(f))) break
    Sys.sleep(1)
  }
  kn_a4n_write_lines(format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z"), f[1L])
  list(stamp = stamp, end = f[3L])
}

# L2D-A4n fix1 (begin; M1): the recorded outcome of the data sets without cells. `dead`: the row is of a listed data set. `done`: the row has a completed record. `is_it`: that record says the data set is unusable.
# Returns the counts and the number of rows that do not fit together (a completed record of a listed data set that says something else, or that message on a data set that is not listed).
kn_a4n_dead_count <- function(dead, done, is_it) list(expected = sum(dead), found = sum(dead & done & is_it), without_record = sum(dead & !done), wrong = sum(dead & done & !is_it) + sum(!dead & done & is_it))
kn_a4n_dead_say <- function(what, d) kn_a4c_say("%s: data sets without cells on a training day: %d row(s) expected as their recorded outcome, %d found, %d without a completed record; %d row(s) that do not fit the list",
                                               what, d$expected, d$found, d$without_record, d$wrong)
# L2D-A4n fix1 (end)

# ==== the classification of a fit table (marked copy of kn_a4c_mode_classify) ====
kn_a4n_fit_classify <- function(root, tasks, states, jobsf) {
  tag <- sub("[.]tsv$", "", basename(tasks))
  name <- sub("^tasks_l2d_a4n_fit_", "", tag)                                                                              # L2D-A4n change
  kn_a4c_chk(startsWith(tag, "tasks_l2d_a4n_fit_") && name %in% names(KL2A4N$fit_counts), "classify takes a fit table of this step")   # L2D-A4n change
  claim <- kn_a4n_claim(root, tag, "fit")
  tab <- kn_a4c_read_split(tasks)
  want <- KL2A4N$fit_counts[[name]]                                                                                        # L2D-A4n change
  if (name == "modes_forms") want <- KL2A4N$n_mode_starts - nrow(kn_a4c_read_plain(file.path(root, "tables", KL2A4N$refused_table)))   # L2D-A4n change
  kn_a4c_count(sprintf("rows of %s", tag), nrow(tab), want)
  kn_run2_assert_guard()
  sacct <- kn_run2_read_sacct(readLines(states, warn = FALSE))
  jobs <- utils::read.delim(jobsf, header = FALSE, stringsAsFactors = FALSE, colClasses = c("character", "integer", "integer"), col.names = c("job", "offset", "order"))
  files <- vapply(seq_len(nrow(tab)), function(i) kn_run2_out_file(root, tab[i, ]), "")
  state <- vapply(files, kn_run2_row_state, "")
  cls <- data.frame(class = ifelse(state %in% c("ok", "error"), state, NA_character_), final = FALSE, tier = NA_character_, next_tier = NA_character_, stringsAsFactors = FALSE)
  todo <- is.na(cls$class)
  if (any(todo)) {
    r <- kn_run2_classify(tab[todo, , drop = FALSE], state[todo], sacct, jobs, rep(FALSE, sum(todo)))
    cls$class[todo] <- r$class; cls$final[todo] <- r$final; cls$tier[todo] <- r$tier; cls$next_tier[todo] <- r$next_tier
  }
  last <- kn_a4c_last_exit(tab, sacct, jobs)
  outside <- rep(NA_integer_, nrow(tab)); has_map <- rep(FALSE, nrow(tab)); no_value <- rep(FALSE, nrow(tab)); no_map <- rep(FALSE, nrow(tab))
  for (i in which(state == "ok")) {
    rec <- kn_l2d_read_rds(files[i]); n <- kn_l2d_get(rec, "extra", "map_outside_Rd")
    if (!is.null(n)) outside[i] <- as.integer(n)
    has_map[i] <- !is.null(rec$map); no_map[i] <- !has_map[i]; no_value[i] <- has_map[i] && (is.null(n) || is.na(n))
  }
  member <- ifelse(tab$method == "karst", sub("-m[1-4]$", "", tab$variant), tab$method)                                    # L2D-A4n change: a member is a form or an alfak build (the four extra starts of a form together)
  dead_ids <- kn_a4n_unusable_ids(root)                                                                                    # L2D-A4n fix1 (begin; M1)
  dead <- tab$dataset_id %in% dead_ids; done <- state %in% c("ok", "error")
  is_it <- rep(FALSE, nrow(tab)); for (i in which(state == "error")) is_it[i] <- identical(unname(kn_run2_row_message(files[i])), KL2A4C$n_unusable)   # L2D-A4n fix1 (end)
  rows <- data.frame(table = tag, task = tab$task, row_id = tab$row_id, dataset_id = tab$dataset_id, arm = tab$arm, method = tab$method, variant = tab$variant, file_state = state, cls, unusable = dead,   # L2D-A4n fix1
                     no_map = no_map, last_exit_code = ifelse(state %in% c("ok", "error"), NA_integer_, last), stringsAsFactors = FALSE)
  stamp <- claim$stamp
  kn_run2_write_tsv(rows, file.path(root, "failed", sprintf("%s__%s__fit_rows.tsv", tag, stamp)))
  keys <- unique(data.frame(member = member, arm = tab$arm, stringsAsFactors = FALSE))                                      # L2D-A4n change (begin)
  keys <- keys[order(keys$member, keys$arm, method = "radix"), ]
  final_share <- vapply(split(cls$class %in% kn_a4c_final, member), mean, 0)
  sh <- do.call(rbind, lapply(seq_len(nrow(keys)), function(k) {
    i <- member == keys$member[k] & tab$arm == keys$arm[k]
    data.frame(table = tag, member = keys$member[k], arm = keys$arm[k], n_planned = sum(i), n_ok = sum(cls$class[i] == "ok"), n_recorded_outcome = sum(cls$class[i] == "error"), n_no_map = sum(no_map[i]),
               n_final_failed = sum(cls$class[i] %in% kn_a4c_final), n_pending = sum(!(cls$class[i] %in% c("ok", "error", kn_a4c_final))), member_final_share = final_share[[keys$member[k]]],   # L2D-A4n fix1
               n_unusable_expected = sum(dead[i]), n_unusable = sum(dead[i] & is_it[i]), stringsAsFactors = FALSE)   # L2D-A4n fix1
  }))                                                                                                                       # L2D-A4n change (end)
  n_guard <- sum(cls$class == "guard_refusal"); n_out <- sum(outside > 0L, na.rm = TRUE); n_noval <- sum(no_value)
  crash <- kn_a4c_crash_stops(cls$class, last)
  n_exit1 <- sum(cls$class == "failed_crash" & last %in% 1L)
  kn_run2_write_tsv(sh, file.path(root, "tables", sprintf("l2d_a4n_fit_shares__%s__%s.tsv", tag, stamp)))
  for (i in seq_len(nrow(sh))) kn_a4c_say("%s %s arm %s: %d planned, %d ok, %d recorded outcomes, %d without a map, %d final failures, %d pending", tag, sh$member[i], sh$arm[i], sh$n_planned[i], sh$n_ok[i], sh$n_recorded_outcome[i], sh$n_no_map[i], sh$n_final_failed[i], sh$n_pending[i])
  kn_a4c_say("%s: %d row(s); map_outside_Rd read on %d of %d fits with a map", tag, nrow(tab), sum(has_map & !no_value), sum(has_map))
  dc <- kn_a4n_dead_count(dead, done, is_it)                                                                                # L2D-A4n fix1
  kn_a4n_dead_say(tag, dc)                                                                                                  # L2D-A4n fix1
  if (sum(sh$n_pending)) kn_a4c_say("PENDING: %d row(s) are oom, cancelled, active or not submitted: the classification is not final", sum(sh$n_pending))
  bad <- any(final_share > KL2A4C$fail_share) || n_guard > 0L || n_out > 0L || n_noval > 0L || length(crash) > 0L || dc$wrong > 0L   # L2D-A4n change   # L2D-A4n fix1
  if (any(tab$method %in% KL2A4C$alfak_methods)) {                                                                          # L2D-A4n change
    err <- which(state == "error")
    msg <- unname(vapply(files[err], kn_run2_row_message, ""))
    kn_a4c_error_report(kn_a4c_error_counts(rep(tag, length(err)), tab$method[err], tab$arm[err], msg), file.path(root, "tables", sprintf("l2d_a4n_fit_errors__%s__%s.tsv", tag, stamp)), "recorded errors of alfak fits")
  }
  kn_a4c_timeout_say(cls$class)
  kn_a4c_crash_say(tab$row_id, last, crash)
  if (bad) kn_a4c_say("STOP S-A4-6: final failures of a member %s (bound %.2f), guard refusals %d, maps outside R_d %d, maps without map_outside_Rd %d, failed_crash that stops %d (with exit code 1: %d)",   # L2D-A4n change
                      paste(sprintf("%s %.4f", names(final_share), final_share), collapse = ", "), KL2A4C$fail_share, n_guard, n_out, n_noval, length(crash), n_exit1)   # L2D-A4n change
  if (dc$wrong) kn_a4c_say("STOP S-A4-2: %d record(s) of %s do not agree with the list of data sets without cells", dc$wrong, tag)   # L2D-A4n fix1
  kn_a4n_write_lines(c(if (bad) "STOP" else if (sum(sh$n_pending)) "PENDING" else "PASS", if (bad) sprintf("pending=%d", sum(sh$n_pending))), claim$end)   # L2D-A4n fix1
  if (bad || sum(sh$n_pending)) 1L else 0L
}

# ==== the start check of U4a and U4b (design/D2d_COUPLING_r2.md 15.7, rule M; amendment 2.9: a miss is a notice) ====
KL2A4N_MODE <- list(n_ds = 18L, stop_lower = 6L, min_reading = 15L)        # KSCC$mode of R/kn_l2d_cpl_score_Ver3.R: 6 of 18, 15 of 18
KL2A4N_LEVELS <- c("str", "m0p50", "m0p25", "p0p00", "p0p25")
kn_l2d_bind <- function(l) { l <- Filter(Negate(is.null), l); if (!length(l)) NULL else do.call(rbind, l) }   # one line of R/kn_l2d_cpl_score_Ver3.R, unchanged
# marked copy of kn_l2d_cpl_modes_table. `final_fit`: the fit ids the newest fit classification holds as a final failure (such a start is counted as failed, not as missing).
kn_a4n_modes_table <- function(root, ds, level_of, final_fit = character(0)) {   # L2D-A4n change
  rows <- list(); std <- list()
  for (i in seq_len(nrow(ds))) {
    g <- ds[i, , drop = FALSE]
    for (fm in c("U4a", "U4b")) for (k in 0:4) {
      variant <- if (k == 0L) paste0("L2d-", fm) else sprintf("L2d-%s-m%d", fm, k)
      id <- kn_l2d_fit_id(g$dataset_id, "oracle", variant)                                                                  # L2D-A4n change
      f <- kn_l2d_record_file(root, g$rate_id, id)
      refused <- k == 4L && kn_l2d_mode_refused_start(g$dataset_id, fm, "cpl")
      r <- if (file.exists(f) && file.exists(paste0(f, ".run.tsv"))) kn_l2d_read_rds(f) else NULL
      J <- if (is.null(r) || !identical(r$status, "ok")) NA_real_ else as.numeric(kn_l2d_get(r, "extra", "l2d", "objective"))
      if (length(J) != 1L || !is.finite(J)) J <- NA_real_
      fl <- if (!is.null(r) && identical(r$status, "ok")) kn_l2d_u4_flag(fm, as.numeric(kn_l2d_get(r, "extra", "l2d", "scale_dosage")), as.numeric(kn_l2d_get(r, "extra", "l2d", "scale_step"))) else NULL
      status <- if (!is.null(r) && refused) "refused_start_with_record" else if (refused) "refused_start" else if (is.null(r)) { if (id %in% final_fit) "final_failure" else "missing" } else r$status   # L2D-A4n change
      rows[[length(rows) + 1L]] <- data.frame(dataset_id = g$dataset_id, level_id = unname(level_of[g$dataset_id]), form = fm, k = k, variant = variant, J = J, status = status, refused_start = refused,   # L2D-A4n change
                                              structure_ok = if (is.null(r) || !identical(r$status, "ok")) NA else isTRUE(kn_l2d_get(r, "extra", "l2d", "structure_ok")),
                                              total = if (is.null(fl)) NA_real_ else fl$total, share = if (is.null(fl)) NA_real_ else fl$share, flag = if (is.null(fl)) NA_character_ else fl$flag, kind = if (is.null(fl)) NA_character_ else fl$kind,
                                              branch = if (is.null(fl)) NA_character_ else fl$branch, stringsAsFactors = FALSE)
      if (k == 0L && fm == "U4a") std[[length(std) + 1L]] <- data.frame(dataset_id = g$dataset_id, saddle_stay = !is.null(fl) && isTRUE(fl$total > KL2DC$flags$T2a && abs(fl$share - 0.5) <= KL2DC$flags$delta), stringsAsFactors = FALSE)
    }
  }
  list(tab = kn_l2d_bind(rows), standard = kn_l2d_bind(std))
}
# marked copy of kn_l2d_cpl_modes_reading (the branch columns and the stop messages are left out: a miss is a notice here)
kn_a4n_modes_reading <- function(tab, standard, lower_gap = KL2DC$lower_gap, md = KL2A4N_MODE) {   # L2D-A4n change
  per <- do.call(rbind, lapply(split(tab, list(tab$dataset_id, tab$form), drop = TRUE), function(d) {
    J0 <- d$J[d$k == 0L]; J0 <- if (length(J0)) J0[[1L]] else NA_real_
    ex <- d[d$k > 0L, , drop = FALSE]; reading <- is.finite(J0)
    lower <- reading & is.finite(ex$J) & (J0 - ex$J > lower_gap)
    nref <- sum(ex$refused_start %in% TRUE)
    compared <- reading & is.finite(ex$J)                                                                                   # L2D-A4n fix1
    data.frame(dataset_id = d$dataset_id[[1L]], level_id = d$level_id[[1L]], form = d$form[[1L]], J_standard = J0, reading = reading, n_starts = nrow(ex) - nref, n_compared = sum(compared), n_lower = sum(lower),   # L2D-A4n fix1
               any_lower = if (sum(compared)) any(lower) else NA, n_failed = sum(!is.finite(ex$J)) - nref, n_refused = nref, stringsAsFactors = FALSE)   # L2D-A4n fix1: NA = no start was compared
  }))
  rownames(per) <- NULL
  per$saddle_stay <- FALSE
  if (!is.null(standard)) { m <- match(per$dataset_id, standard$dataset_id); per$saddle_stay <- per$form == "U4a" & (standard$saddle_stay[m] %in% TRUE) }
  keys <- unique(per[, c("level_id", "form")]); keys <- keys[order(match(keys$level_id, KL2A4N_LEVELS), keys$form), , drop = FALSE]   # L2D-A4n change
  counts <- do.call(rbind, lapply(seq_len(nrow(keys)), function(i) {
    p <- per[per$level_id == keys$level_id[i] & per$form == keys$form[i], , drop = FALSE]; a <- keys$form[i] == "U4a"
    c_out <- sum(p$any_lower %in% TRUE & !p$saddle_stay); c_F <- sum(p$any_lower %in% TRUE); n_saddle <- sum(p$saddle_stay); n_read <- sum(p$reading)   # L2D-A4n fix1
    stop_lower <- if (a) c_out >= md$stop_lower else c_F >= md$stop_lower
    data.frame(level_id = keys$level_id[i], form = keys$form[i], n_datasets = nrow(p), n_reading = n_read, c_F = c_F, c_outside_saddle = c_out, c_by_prior_shape = sum(p$any_lower %in% TRUE & p$saddle_stay), n_saddle_stay = n_saddle,   # L2D-A4n fix1
               n_refused_starts = sum(p$n_refused), miss_lower = stop_lower, miss_readings = n_read < md$min_reading, miss_saddle = a && n_saddle >= md$stop_lower, stringsAsFactors = FALSE)   # L2D-A4n change
  }))
  list(per = per, counts = counts)
}
# marked copy of kn_l2d_cpl_modes_stops, with the missing starts
kn_a4n_modes_stops <- function(tab) {   # L2D-A4n change
  cases <- function(ix) paste(utils::head(paste(tab$dataset_id, tab$variant)[ix], 6L), collapse = "; ")
  bad_struct <- which(tab$structure_ok %in% FALSE); ref_rec <- which(tab$status %in% "refused_start_with_record"); miss <- which(tab$status %in% "missing")   # L2D-A4n change
  lines <- character(0)
  if (length(miss)) lines <- c(lines, sprintf("STOP: %d start(s) are missing or unclassified (no record, and no final failure in a fit classification): %s", length(miss), cases(miss)))   # L2D-A4n change
  if (length(ref_rec)) lines <- c(lines, sprintf("STOP: %d refused start(s) have a record: the table of tasks was not the one of the note: %s", length(ref_rec), cases(ref_rec)))
  if (length(bad_struct)) lines <- c(lines, sprintf("STOP: %d fit(s) failed the structure check: %s", length(bad_struct), cases(bad_struct)))
  list(stop = length(lines) > 0L, lines = lines)
}
kn_a4n_verdict_word <- function(x) {
  why <- c(if (x$miss_lower) sprintf("lower start in %d of %d", if (x$form == "U4a") x$c_outside_saddle else x$c_F, x$n_datasets), if (x$miss_readings) sprintf("%d readings of %d", x$n_reading, x$n_datasets),
           if (x$miss_saddle) sprintf("saddle kept in %d of %d", x$n_saddle_stay, x$n_datasets))
  if (length(why)) paste0("NOTICE (", paste(why, collapse = "; "), ")") else "ok"
}
# L2D-A4n fix1 (begin; audit remark 1): the starts of one form and level. A start counts as compared only when its value and the standard start's value are both read.
kn_a4n_start_counts <- function(tab, dead_ids) {
  keys <- unique(tab[, c("level_id", "form")]); keys <- keys[order(match(keys$level_id, KL2A4N_LEVELS), keys$form), , drop = FALSE]
  do.call(rbind, lapply(seq_len(nrow(keys)), function(i) {
    t <- tab[tab$level_id == keys$level_id[i] & tab$form == keys$form[i], , drop = FALSE]
    s <- t[t$k == 0L, , drop = FALSE]; e <- t[t$k > 0L, , drop = FALSE]
    dead <- e$dataset_id %in% dead_ids; planned <- !e$refused_start
    J0 <- s$J[match(e$dataset_id, s$dataset_id)]
    compared <- planned & is.finite(e$J) & is.finite(J0); lower <- compared & (J0 - e$J > KL2DC$lower_gap)
    failed <- planned & e$status %in% c("final_failure", "error")
    data.frame(level_id = keys$level_id[i], form = keys$form[i], n_datasets = nrow(s), n_datasets_unusable = sum(s$dataset_id %in% dead_ids), n_standard_read = sum(is.finite(s$J)),
               planned = sum(planned), planned_usable = sum(planned & !dead), refused = sum(e$refused_start), recorded = sum(planned & e$status %in% c("ok", "error", "partial")), read = sum(planned & is.finite(e$J)),
               final_or_error = sum(failed), final_or_error_unusable = sum(failed & dead), compared = sum(compared), lower = sum(lower), not_lower = sum(compared & !lower), not_compared = sum(planned & !compared),
               wrong_unusable = sum(t$dataset_id %in% dead_ids & is.finite(t$J)), stringsAsFactors = FALSE)
  }))
}
# L2D-A4n fix1 (end)
kn_a4n_start_check <- function(root) {
  kn_a4n_need_start_values()
  att <- kn_a4n_attempt_dir(file.path(root, "tables", "l2d_a4n_start_check"))
  d <- kn_a4c_read_split(file.path(root, "tables", "l2d_a4n_datasets.tsv"))
  ds <- d[d$stage == "first" & d$group == "cpl", , drop = FALSE]
  kn_a4c_count("event-free data sets of the first stage", nrow(ds), KL2A4N$n_first_free)
  level_of <- stats::setNames(ds$cpl_level_id, ds$dataset_id)
  mt <- kn_a4n_modes_table(root, ds, level_of, kn_a4c_fit_final(root))
  rd <- kn_a4n_modes_reading(mt$tab, mt$standard)
  st <- kn_a4n_modes_stops(mt$tab)
  dead_ids <- kn_a4n_unusable_ids(root)                                                                                     # L2D-A4n fix1 (begin)
  sc <- kn_a4n_start_counts(mt$tab, dead_ids)
  add_stop <- function(line) st <<- list(stop = TRUE, lines = c(st$lines, line))
  # nothing compared although a data set with cells was planned: a stop. Where every data set of a form and level lacks cells, that is their recorded outcome: the rule of the readings gives a notice
  for (i in which(sc$compared < 1L & (sc$planned_usable > 0L | sc$planned < 1L))) add_stop(sprintf("STOP: %s %s: no extra start could be compared with the standard start (%d planned, %d of data sets with cells): the check compared nothing", sc$form[i], sc$level_id[i], sc$planned[i], sc$planned_usable[i]))
  if (any(sc$wrong_unusable > 0L)) add_stop(sprintf("STOP S-A4-2: %d start(s) of a data set without cells on a training day have a value", sum(sc$wrong_unusable)))   # L2D-A4n fix1 (end)
  cn <- rd$counts
  cn$verdict <- vapply(seq_len(nrow(cn)), function(i) kn_a4n_verdict_word(cn[i, ]), "")
  planned <- nrow(cn) == 2L * length(KL2A4N_LEVELS) && all(cn$n_datasets == KL2A4N_MODE$n_ds)
  if (!kn_a4c_small() && !planned) st <- list(stop = TRUE, lines = c(st$lines, sprintf("STOP: the check does not hold %d data sets for each form and level", KL2A4N_MODE$n_ds)))
  t <- mt$tab
  n_start <- sum(t$k > 0L & !t$refused_start)
  n_ref <- sum(t$refused_start)
  lines <- c(sprintf("start check of U4a and U4b: %d event-free data sets of slots 1 and 2; extra starts %d planned, %d refused; standard fits %d expected, %d read; extra starts %d expected, %d read",
                     nrow(ds), n_start, n_ref, sum(t$k == 0L), sum(t$k == 0L & is.finite(t$J)), n_start, sum(t$k > 0L & is.finite(t$J))),
             sprintf("%s %s: planned %d, readable %d, lower %d (outside saddle %d, by the prior's shape %d), saddle kept %d, refused starts %d: %s", cn$form, cn$level_id, cn$n_datasets, cn$n_reading, cn$c_F, cn$c_outside_saddle,
                     cn$c_by_prior_shape, cn$n_saddle_stay, cn$n_refused_starts, cn$verdict),
             sprintf("%s %s: data sets %d (without cells on a training day: %d), standard start read %d; extra starts planned %d, refused %d, recorded %d, read %d, with a final failure or a recorded error %d (of a data set without cells: %d); compared with the standard start %d: lower %d, not lower %d; not compared %d",   # L2D-A4n fix1
                     sc$form, sc$level_id, sc$n_datasets, sc$n_datasets_unusable, sc$n_standard_read, sc$planned, sc$refused, sc$recorded, sc$read, sc$final_or_error, sc$final_or_error_unusable, sc$compared, sc$lower, sc$not_lower, sc$not_compared),   # L2D-A4n fix1
             sprintf("data sets without cells on a training day among the %d: %d%s", nrow(ds), sum(ds$dataset_id %in% dead_ids), if (any(ds$dataset_id %in% dead_ids)) paste0(" (not readable): ", paste(ds$dataset_id[ds$dataset_id %in% dead_ids], collapse = ", ")) else ""),   # L2D-A4n fix1
             st$lines)
  notice <- any(cn$miss_lower | cn$miss_readings | cn$miss_saddle)
  lines <- c(lines, if (st$stop) "FAILED" else if (notice) "NOTICE: a form and level misses the start check; tell Tao and go on (amendment 2.9)" else "OK: no miss")
  kn_run2_write_tsv(cn, file.path(att, "start_check.tsv"))
  kn_run2_write_tsv(sc, file.path(att, "start_counts.tsv"))   # L2D-A4n fix1
  kn_run2_write_tsv(mt$tab, file.path(att, "starts.tsv"))
  kn_run2_write_tsv(rd$per, file.path(att, "datasets.tsv"))
  kn_a4n_write_lines(lines, file.path(att, "start_check.txt"))
  kn_a4c_say("start check: written in %s", att)
  for (l in lines) kn_a4c_say("%s", l)
  if (st$stop) 1L else 0L
}

# ==== the classification of a forecast table (marked copy of kn_a4c_fc_classify, with fix A1) ====
kn_a4n_fc_classify <- function(root, tasks, states, jobsf) {   # L2D-A4n change
  tag <- sub("[.]tsv$", "", basename(tasks))
  name <- names(KL2F$tables)[match(basename(tasks), KL2F$tables)]
  kn_a4c_chk(!is.na(name), "classify takes a forecast table of this step")
  claim <- kn_a4n_claim(root, tag, "fc")
  tab <- kn_a4c_read_split(tasks); tab$table_name <- name
  kn_a4c_count(sprintf("rows of the %s forecast table", name), nrow(tab), KL2A4N$fc_counts[[name]])   # L2D-A4n change
  s <- kl2f_read_sacct(states, jobsf)
  files <- vapply(seq_len(nrow(tab)), function(i) kn_run2_out_file(root, tab[i, ]), "")   # L2D-A4n change
  state <- vapply(files, kn_run2_row_state, "")
  completed_now <- rep(FALSE, nrow(tab))                                                  # L2D-A4n change
  input_missing <- vapply(seq_len(nrow(tab)), function(i) {
    p <- tab[i, ]
    if (is.na(p$fit_ids) || !nzchar(p$fit_ids)) return(FALSE)
    fit <- kl2f_fit_info(root, p$rate_id, p$fit_ids, p$method)                            # L2D-A4n change
    if (isTRUE(fit$completed)) completed_now[i] <<- TRUE                                  # L2D-A4n change
    !isTRUE(fit$completed)
  }, NA)
  own <- kl2f_classify(tab, state, s$sacct, s$jobs, rep(FALSE, nrow(tab)))
  input_missing <- input_missing & (is.na(own$last_state) | own$last_exit_code %in% KR2$exit_input_missing)
  cls <- kl2f_classify(tab, state, s$sacct, s$jobs, input_missing)
  final_fit <- kn_a4c_fit_final(root)
  fit_final <- cls$class %in% "input_missing" & tab$fit_ids %in% final_fit & !completed_now   # L2D-A4n change (A1: an outcome through its fit only if that fit has no completed record now)
  msg <- vapply(seq_len(nrow(tab)), function(i) kn_run2_row_message(files[i]), "")
  is_ref <- tab$method %in% c("ref_neutral", "ref_true_landscape")                        # L2D-A4n change
  def_msg <- vapply(seq_len(nrow(tab)), function(i) {
    p <- tab[i, ]
    if (is_ref[i]) return("")                                                             # L2D-A4n change: a reference has no default: the share is over its completed rows
    kn_run2_row_message(kn_run2_out_file(root, list(kind = "forecast", method = "karst", rate_id = p$rate_id, row_id = kn_run2_fc_id(p$dataset_id, "karst", p$arm, "F-L2d-U0"))))   # L2D-A4n change
  }, "")
  no_map <- no_start <- rep(FALSE, nrow(tab))
  no_map[!is.na(msg)] <- grepl("fit has no map|map empty or not finite", msg[!is.na(msg)]); no_start[!is.na(msg)] <- grepl("no start cell on the map", msg[!is.na(msg)])
  rows <- data.frame(table = tag, task = tab$task, row_id = tab$row_id, dataset_id = tab$dataset_id, arm = tab$arm, method = tab$method, variant = tab$variant, file_state = state, class = cls$class,
                     final = cls$final, next_tier = cls$next_tier, tier = cls$tier, last_exit_code = cls$last_exit_code, fit_final = fit_final, stringsAsFactors = FALSE)
  crash <- kn_a4c_crash_stops(cls$class, cls$last_exit_code)
  stamp <- claim$stamp
  kn_run2_write_tsv(rows, file.path(root, "failed", sprintf("%s__%s__fc_rows.tsv", tag, stamp)))   # L2D-A4n change
  member <- kn_a4n_member_of(tab)                                                          # L2D-A4n change
  # L2D-A4n fix1 (begin; audit S1 and M1): recorded engine errors per member and arm, plainly (the default included); the data sets without cells, expected against found
  dead <- tab$dataset_id %in% kn_a4n_unusable_ids(root); done <- state %in% c("ok", "partial", "error")
  is_it <- !is.na(msg) & msg == KL2A4C$n_unusable
  eng <- !is.na(msg) & grepl("engine error caught and recorded", msg, fixed = TRUE)
  ka <- unique(data.frame(member = member, arm = tab$arm, stringsAsFactors = FALSE)); ka <- ka[order(ka$member, ka$arm, method = "radix"), ]
  ea <- do.call(rbind, lapply(seq_len(nrow(ka)), function(k) {
    i <- member == ka$member[k] & tab$arm == ka$arm[k]
    data.frame(table = tag, member = ka$member[k], arm = ka$arm[k], n_rows = sum(i), n_with_record = sum(done[i]), n_engine_error_recorded = sum(eng[i]), n_unusable_expected = sum(dead[i]), n_unusable = sum(dead[i] & is_it[i]), stringsAsFactors = FALSE)
  }))
  kn_run2_write_tsv(ea, file.path(root, "tables", sprintf("l2d_a4n_fc_engine__%s__%s.tsv", tag, stamp)))
  for (i in seq_len(nrow(ea))) kn_a4c_say("%s %s arm %s: recorded engine errors %d of %d row(s) (%d with a completed record)", tag, ea$member[i], ea$arm[i], ea$n_engine_error_recorded[i], ea$n_rows[i], ea$n_with_record[i])
  dc <- kn_a4n_dead_count(dead, done, is_it)
  kn_a4n_dead_say(tag, dc)
  # L2D-A4n fix1 (end)
  sh <- do.call(rbind, lapply(sort(unique(member), method = "radix"), function(m) {
    i <- member == m
    completed <- cls$class[i] %in% c("ok", "partial", "error")
    es <- kl2f_engine_share(msg[i], def_msg[i])
    data.frame(table = tag, member = m, n_planned = sum(i), n_completed = sum(completed), n_outcome_fit_final = sum(fit_final[i]),
               n_final_failed = sum(cls$class[i] %in% kn_a4c_final), n_pending = sum(!(cls$class[i] %in% c("ok", "partial", "error", kn_a4c_final)) & !fit_final[i]),
               n_guard_refusal = sum(cls$class[i] == "guard_refusal"), n_crash_exit1 = sum(cls$class[i] == "failed_crash" & cls$last_exit_code[i] %in% 1L), n_crash_stop = sum(which(i) %in% crash),
               n_no_map = sum(no_map[i]), n_no_start = sum(no_start[i]), n_engine_den = es$n_den, n_engine_error = es$n_num, engine_share = es$share,
               n_without_default = sum(completed & is.na(def_msg[i])), final_share = sum(cls$class[i] %in% kn_a4c_final) / sum(i), stringsAsFactors = FALSE)
  }))
  kn_run2_write_tsv(sh, file.path(root, "tables", sprintf("l2d_a4n_fc_shares__%s__%s.tsv", tag, stamp)))   # L2D-A4n change
  for (i in seq_len(nrow(sh))) kn_a4c_say("%s %s: %d planned, %d completed, %d final failures (%.4f), %d outcomes of a fit's final failure, %d pending; engine errors %d of %d; no map %d, no start cell %d",
                                          tag, sh$member[i], sh$n_planned[i], sh$n_completed[i], sh$n_final_failed[i], sh$final_share[i], sh$n_outcome_fit_final[i], sh$n_pending[i], sh$n_engine_error[i], sh$n_engine_den[i], sh$n_no_map[i], sh$n_no_start[i])
  pend <- sum(sh$n_pending)
  if (pend) kn_a4c_say("PENDING: %d row(s): the classification is not final", pend)
  bad <- sh$final_share > KL2A4C$fail_share | sh$n_guard_refusal > 0L | sh$n_crash_stop > 0L | (!is.na(sh$engine_share) & sh$engine_share > KL2A4C$fail_share) | (sh$n_engine_den == 0L & sh$n_completed > 0L)
  if (any(sh$n_without_default > 0L)) kn_a4c_say("%d completed row(s) have no default (F-L2d-U0) record yet: classify the forms tables before the alfak tables", sum(sh$n_without_default))   # L2D-A4n change
  if (any(tab$method %in% KL2A4C$alfak_methods)) {
    i <- which(tab$method %in% KL2A4C$alfak_methods & !is.na(msg) & grepl(KL2A4C$fit_failure_re, msg))
    kn_a4c_error_report(kn_a4c_error_counts(rep(tag, length(i)), tab$method[i], tab$arm[i], unname(msg[i])), file.path(root, "tables", sprintf("l2d_a4n_fc_errors__%s__%s.tsv", tag, stamp)),
                        "recorded errors of alfak forecasts that failed because of the fit")
  }
  kn_a4c_timeout_say(cls$class)
  kn_a4c_crash_say(tab$row_id, cls$last_exit_code, crash)
  if (any(bad)) kn_a4c_say("STOP S-A4-6: %s (final failures or engine errors above %.2f, a guard refusal, a failed_crash that is not a kill by a named signal, or no row on which engine errors can be read)", paste(sh$member[bad], collapse = ", "), KL2A4C$fail_share)
  if (dc$wrong) kn_a4c_say("STOP S-A4-2: %d record(s) of %s do not agree with the list of data sets without cells", dc$wrong, tag)   # L2D-A4n fix1
  stopped <- any(bad) || dc$wrong > 0L                                                                                     # L2D-A4n fix1
  kn_a4n_write_lines(c(if (stopped) "STOP" else if (pend) "PENDING" else "PASS", if (stopped) sprintf("pending=%d", pend)), claim$end)   # L2D-A4n fix1
  if (stopped || pend) 1L else 0L                                                                                          # L2D-A4n fix1
}

# ==== the per-forecast checks (a), (b), (c), (b) against T, map_outside_Rd; the neutral check (marked copies) ====
kn_a4n_default_of <- function(p, root) {   # L2D-A4n change: the default of every row is the new F-L2d-U0 forecast of the same arm
  id <- kn_run2_fc_id(p$dataset_id, "karst", p$arm, "F-L2d-U0")
  list(info = kl2f_info(root, "karst", p$rate_id, id), id = id)
}
kn_a4n_perfc_one <- function(p, root, final_fc, final_fit, fit_fc, t_of) {   # L2D-A4n change
  info <- kl2f_info(root, p$method, p$rate_id, p$row_id)
  fit <- kl2f_fit_info(root, p$rate_id, p$fit_ids, p$method)                 # L2D-A4n change
  outside <- NA_integer_; missing_value <- FALSE
  if (identical(fit$status, "ok")) {
    kn_run2_assert_guard(); r <- readRDS(fit$file); n <- r$extra$map_outside_Rd
    if (!is.null(n)) outside <- as.integer(n)
    missing_value <- !is.null(r$map) && is.na(outside)
  }
  self <- p$method == "karst" && p$variant == "F-L2d-U0"                     # L2D-A4n change: in both arms
  def <- if (self) NULL else kn_a4n_default_of(p, root)                      # L2D-A4n change
  dfit <- function() kl2f_fit_info(root, p$rate_id, kn_run2_fit_id(p$dataset_id, "karst", p$arm, "L2d-U0"), "karst")   # L2D-A4n change
  o <- kl2f_perfc_row(p, info, fit, if (self) info else def$info, outside, dfit, missing_value)
  o$state <- o$outcome; o$id_bT <- NA; o$t_missing <- FALSE
  o$unusable <- kl1f_done(info) && is.null(info$rec$engine) && identical(unique(as.character(unname(info$rec$status))), KL2A4C$n_unusable)   # L2D-A4n fix1
  if (o$outcome == "no_forecast") o$state <- if (p$row_id %in% final_fc) "no_forecast_final" else
    if (!isTRUE(fit$completed) && p$fit_ids %in% final_fit && p$row_id %in% fit_fc) "fit_final_failure" else "no_forecast_pending"
  else if (self) { o$id_b <- NA; o$id_c <- NA; o$state <- "self_default" }
  else if (o$outcome == "no_default") o$state <- if (def$id %in% final_fc || (!isTRUE(dfit()$completed) && dfit()$id %in% final_fit)) "default_final_failure" else "default_missing"
  if (kl1f_done(info) && !is.null(info$rec$engine)) {
    t <- t_of(p$rate_id, p$dataset_id)
    if (!kl1f_done(t)) o$t_missing <- TRUE else {
      bt <- kn_a4c_id_b_T(info$rec, t$rec, p$dataset_id, kl2f_beta_row(p$arm, p$beta_own), info$parent_sha, t$parent_sha)
      o$id_bT <- bt$ok
      if (isFALSE(bt$ok)) o$reason <- paste(c(o$reason[nzchar(o$reason)], paste("against T:", bt$reason)), collapse = "; ")
    }
  }
  o$table_name <- p$table_name
  o
}
kn_a4n_perfc_verdict <- function(x) {   # L2D-A4n change
  form <- x$method == "karst"
  bad_ab <- x$id_a %in% FALSE | x$id_b %in% FALSE | x$id_bT %in% FALSE
  bad_c <- x$id_c %in% FALSE | (!is.na(x$map_outside_Rd) & x$map_outside_Rd > 0L) | x$map_outside_Rd_missing %in% TRUE | x$one_sided %in% "unexplained"
  accounted <- x$state %in% c("no_forecast_final", "fit_final_failure", "self_default", "default_final_failure")   # L2D-A4n change: nothing is deferred
  short <- x$state %in% c("no_forecast_pending", "default_missing") |
           (x$state == "checked" & is.na(x$id_b) & !(x$one_sided %in% c("no_engine_both", "explained_fit_error", "engine_error", "recorded_outcome"))) |
           (!(x$state %in% c("no_forecast_final", "fit_final_failure", "no_forecast_pending")) & is.na(x$id_a))
  member <- ifelse(x$method == "karst", x$variant, x$method)
  cnt <- do.call(rbind, lapply(split(seq_len(nrow(x)), paste(member, x$arm)), function(i)
    data.frame(member = member[i[1L]], arm = x$arm[i[1L]], n_expected = length(i), a_evaluated = sum(!is.na(x$id_a[i])), b_evaluated = sum(!is.na(x$id_b[i])), c_evaluated = sum(!is.na(x$id_c[i])), bT_evaluated = sum(!is.na(x$id_bT[i])),
               n_self = sum(x$state[i] == "self_default"), n_final_outcome = sum(x$state[i] %in% c("no_forecast_final", "fit_final_failure", "default_final_failure")),   # L2D-A4n change
               n_short = sum(short[i]), stringsAsFactors = FALSE)))
  cnt <- cnt[order(cnt$member, cnt$arm, method = "radix"), ]
  need_b <- cnt$n_expected - cnt$n_self - cnt$n_final_outcome > 0L           # L2D-A4n change
  cnt$empty <- cnt$a_evaluated < 1L | (need_b & (cnt$b_evaluated < 1L | (cnt$member %in% KL2F$fc_variants & cnt$c_evaluated < 1L))) |
    (cnt$n_expected - cnt$n_final_outcome > 0L & cnt$bT_evaluated < 1L)      # L2D-A4n change (R2: (b) against T counts too)
  list(x = x, counts = cnt, s2 = sum(form & bad_ab), s6 = sum((form & bad_c) | (!form & (bad_ab | bad_c))), short = sum(short), empty = sum(cnt$empty), accounted = sum(accounted))
}
# One N row against T and its target record. A data set whose T has no completed record is pending (not a failed N and not an outcome).
kn_a4n_n_row <- function(p, root, t_of_info, final_fc = character(0)) {   # L2D-A4n change
  info <- kl2f_info(root, p$method, p$rate_id, p$row_id)
  tr <- t_of_info(p$rate_id, p$dataset_id)
  pending <- !kl1f_done(tr$info) || (!kl1f_done(info) && !(p$row_id %in% final_fc))     # an N that is a final failure itself is a failed N, as in stage 2
  why <- if (!kl1f_done(tr$info)) "pending: T has no completed record" else kn_a4c_n_reasons(p, info, tr$info, tr$target)
  out <- attr(why, "outcome")
  if (!pending && isTRUE(attr(why, "t_missing")) && is.null(tr$target))
    why <- sprintf("T completed without a target record (T's status: %s)", paste(unique(as.character(tr$info$rec$status)), collapse = " | "))
  data.frame(row_id = p$row_id, dataset_id = p$dataset_id, arm = p$arm, pass = !length(why), outcome = if (is.null(out)) NA_character_ else out, pending = pending, reason = paste(why, collapse = "; "), stringsAsFactors = FALSE)
}
kn_a4n_perfc <- function(root) {   # L2D-A4n change
  att <- kn_a4n_attempt_dir(file.path(root, "tables", "l2d_a4n_fc_perfc"))
  read1 <- function(n) { t <- kn_a4c_read_split(file.path(root, "tables", KL2F$tables[[n]])); kn_a4c_count(sprintf("rows of the %s forecast table", n), nrow(t), KL2A4N$fc_counts[[n]]); t$table_name <- n; t }
  a <- do.call(rbind, lapply(c("forms", "formsu4", "alfak_dev", "alfak_main"), read1))
  nn <- read1("N")
  kn_a4c_chk(!anyDuplicated(c(a$row_id, nn$row_id)), "a forecast id is in two tables")
  final_fc <- kn_a4c_final_ids(file.path(root, "failed"), "fc_rows"); final_fit <- kn_a4c_fit_final(root); fit_fc <- kn_a4c_fc_fit_final(root); t_of <- kn_a4c_t_of(root)
  x <- do.call(rbind, lapply(seq_len(nrow(a)), function(i) kn_a4n_perfc_one(a[i, ], root, final_fc, final_fit, fit_fc, t_of)))
  vd <- kn_a4n_perfc_verdict(x)
  seen <- new.env(parent = emptyenv())
  t_info_of <- function(rate_id, dataset_id) { k <- paste(rate_id, dataset_id); if (is.null(seen[[k]])) seen[[k]] <- kn_a4c_t_records(root, rate_id, dataset_id); seen[[k]] }
  nres <- do.call(rbind, lapply(seq_len(nrow(nn)), function(i) kn_a4n_n_row(nn[i, ], root, t_info_of, final_fc)))
  # L2D-A4n fix1 (begin; M1): the data sets without cells, per member and arm and in the neutral check: expected against found
  dead_ids <- kn_a4n_unusable_ids(root)
  xm <- ifelse(x$method == "karst", x$variant, x$method)
  xd <- x$dataset_id %in% dead_ids
  gone <- x$state %in% c("no_forecast_final", "fit_final_failure")
  vd$counts$n_unusable_expected <- vapply(seq_len(nrow(vd$counts)), function(k) sum(xd & xm == vd$counts$member[k] & x$arm == vd$counts$arm[k]), 0L)
  vd$counts$n_unusable <- vapply(seq_len(nrow(vd$counts)), function(k) sum(xd & x$unusable %in% TRUE & xm == vd$counts$member[k] & x$arm == vd$counts$arm[k]), 0L)
  wrong_x <- sum((xd & !(x$unusable %in% TRUE) & !gone & x$state != "no_forecast_pending") | (!xd & x$unusable %in% TRUE))
  nd <- nres$dataset_id %in% dead_ids; no <- !is.na(nres$outcome) & nres$outcome == KL2A4C$n_unusable
  wrong_n <- sum((nd & !no & !nres$pending & nres$pass) | (!nd & no))
  # L2D-A4n fix1 (end)
  lost <- sort(unique(x$dataset_id[x$t_missing %in% TRUE]), method = "radix")
  arms <- c("default", "oracle")
  none <- vapply(arms, function(ar) !any(nres$pass & is.na(nres$outcome) & nres$arm == ar), NA)
  # expected and compared, per member and arm
  n_bad_count <- if (kn_a4c_small()) 0L else sum(vd$counts$n_expected != KL2A4N$n_per_member_arm) + as.integer(nrow(vd$counts) != 16L) + sum(vapply(arms, function(ar) sum(nres$arm == ar) != KL2A4N$n_per_member_arm, NA))
  ok <- nrow(x) > 0L && nrow(nres) > 0L && !vd$s2 && !vd$s6 && !vd$short && !vd$empty && all(nres$pass) && !length(lost) && !any(none) && !n_bad_count && !wrong_x && !wrong_n   # L2D-A4n fix1
  kn_run2_write_tsv(vd$x, file.path(att, "perfc.tsv")); kn_run2_write_tsv(vd$counts, file.path(att, "counts.tsv")); kn_run2_write_tsv(nres, file.path(att, "ncheck.tsv"))
  cnt <- vd$counts
  for (i in seq_len(nrow(cnt))) kn_a4c_say("per-forecast check, %s, arm %s: %d expected; (a) %d, (b) %d, (b) against T %d, (c) %d; default itself %d, outcome of a final failure %d, short %d",
                                           cnt$member[i], cnt$arm[i], cnt$n_expected[i], cnt$a_evaluated[i], cnt$b_evaluated[i], cnt$bT_evaluated[i], cnt$c_evaluated[i], cnt$n_self[i], cnt$n_final_outcome[i], cnt$n_short[i])
  for (ar in arms) { i <- nres$arm == ar; kn_a4c_say("neutral check, arm %s: %d expected, %d compared and equal, %d the recorded outcome of the data set, %d pending", ar, sum(i), sum(nres$pass[i] & is.na(nres$outcome[i])), sum(!is.na(nres$outcome[i])), sum(nres$pending[i])) }
  for (i in seq_len(nrow(cnt))) kn_a4c_say("per-forecast check, %s, arm %s: data sets without cells on a training day: %d expected as their recorded outcome, %d found", cnt$member[i], cnt$arm[i], cnt$n_unusable_expected[i], cnt$n_unusable[i])   # L2D-A4n fix1
  for (ar in arms) kn_a4c_say("neutral check, arm %s: data sets without cells on a training day: %d expected, %d found", ar, sum(nd & nres$arm == ar), sum(nd & no & nres$arm == ar))   # L2D-A4n fix1
  if (wrong_x || wrong_n) kn_a4c_say("STOP S-A4-2: %d member row(s) and %d neutral row(s) do not agree with the list of data sets without cells", wrong_x, wrong_n)   # L2D-A4n fix1
  if (any(!is.na(nres$outcome))) { ids <- sort(unique(nres$dataset_id[!is.na(nres$outcome)]), method = "radix")
    kn_a4c_say("neutral check: %d forecast(s) of %d data set(s) are the recorded outcome of the data set, as in its T record: %s", sum(!is.na(nres$outcome)), length(ids), paste(ids, collapse = ", ")) }
  if (length(lost)) kn_a4c_say("STOP S-A4-2: T has no completed record for %d data set(s) on which a forecast was checked: %s", length(lost), paste(utils::head(lost, 20L), collapse = ", "))
  if (any(none)) kn_a4c_say("STOP S-A4-2: the neutral check compared no forecast in arm(s): %s", paste(names(none)[none], collapse = ", "))
  if (n_bad_count) kn_a4c_say("STOP: a member or arm does not hold the planned number of rows")
  if (vd$s2) kn_a4c_say("STOP S-A4-2: %d form forecast(s) fail check (a) or (b)", vd$s2)
  if (vd$s6) kn_a4c_say("STOP S-A4-6: %d forecast(s) fail check (c), R_d or, for alfak, (a) or (b)", vd$s6)
  if (vd$short) kn_a4c_say("STOP: %d row(s) are not checked and no final failure explains it (pending: run fc_classify on their tables; a missing default)", vd$short)
  if (vd$empty) kn_a4c_say("STOP: nothing was compared for %d member and arm(s)", vd$empty)
  failed <- !nres$pass & !nres$pending
  if (any(failed)) kn_a4c_say("STOP S-A4-2: %d of %d neutral forecast(s) fail the check: %s", sum(failed), nrow(nres), paste(utils::head(unique(nres$reason[failed]), 5L), collapse = " | "))
  if (any(nres$pending)) kn_a4c_say("PENDING: %d neutral forecast(s) wait for their own record or T's", sum(nres$pending))
  kn_a4n_write_lines(if (ok) "PASS" else "FAIL", file.path(att, "verdict.txt"))
  kn_a4c_say("per-forecast check: %s, written in %s", if (ok) "PASS" else "FAIL", att)
  if (ok) 0L else 1L
}

# L2D-A4n fix1 (begin; the audit's first tasks): the records of the listed tasks of one fit or forecast table, read through the guard: exit code (from the sacct files), run status, message, node, time, memory, engine.
# A reading aid: it judges nothing. Exit 0 when every listed task has a completed record.
kn_a4n_expand <- function(list) {
  kn_a4c_chk(length(list) == 1L && grepl("^[0-9]+(-[0-9]+)?(,[0-9]+(-[0-9]+)?)*$", list), "the task list is not numbers and ranges like 1,181,361-362")
  unlist(lapply(strsplit(list, ",", fixed = TRUE)[[1L]], function(p) { e <- as.integer(strsplit(p, "-", fixed = TRUE)[[1L]]); if (length(e) == 2L) seq(e[1L], e[2L]) else e }))
}
kn_a4n_records <- function(root, tasks, list, states = NULL, jobsf = NULL) {
  tab <- kn_a4c_read_split(tasks)
  want <- kn_a4n_expand(list)
  kn_a4c_chk(length(want) > 0L && !anyDuplicated(want) && all(want %in% tab$task), "the task list names a task twice or one that is not in the table")
  t <- tab[match(want, tab$task), , drop = FALSE]
  last <- rep(NA_integer_, nrow(t))
  if (!is.null(states) && !is.null(jobsf)) {
    kn_run2_assert_guard()
    sacct <- kn_run2_read_sacct(readLines(states, warn = FALSE))
    jobs <- utils::read.delim(jobsf, header = FALSE, stringsAsFactors = FALSE, colClasses = c("character", "integer", "integer"), col.names = c("job", "offset", "order"))
    last <- kn_a4c_last_exit(t, sacct, jobs)
  }
  one <- function(x) if (is.null(x) || !length(x)) "-" else paste(x, collapse = "|")
  seen <- character(0)
  for (i in seq_len(nrow(t))) {
    f <- kn_run2_out_file(root, t[i, ]); state <- kn_run2_row_state(f); seen <- c(seen, state)
    head <- sprintf("task %d  %s  exit %s", t$task[i], t$row_id[i], if (is.na(last[i])) "unknown" else last[i])
    if (!(state %in% c("ok", "partial", "error"))) { kn_a4c_say("%s  record: %s (no completed record)", head, state); next }
    kn_run2_assert_guard(); r <- readRDS(f)
    more <- if (identical(t$kind[i], "fit")) sprintf("map %s  convergence %s  map_outside_Rd %s", one(r$map_status), one(r$convergence), one(r$extra$map_outside_Rd)) else
      sprintf("engine %s  abm seeds %d  horizons %s", one(r$engine$build$build_id), length(r$engine$abm_seeds), paste(sprintf("%s=%s", names(r$status), ifelse(r$status == "ok", "ok", "not ok")), collapse = " "))
    kn_a4c_say("%s  status %s  message: %s  node %s  %.0f s  peak %.0f MB  tier %s  %s", head, state, if (length(r$message) == 1L && nzchar(r$message)) r$message else "-", one(r$node),
               as.numeric(r$seconds), as.numeric(r$peak_memory), one(r$memory_tier), more)
  }
  done <- seen %in% c("ok", "partial", "error")
  kn_a4c_say("records of %s: %d task(s) asked, %d with a completed record (ok %d, partial %d, error %d), %d without one", basename(tasks), length(seen), sum(done), sum(seen == "ok"), sum(seen == "partial"), sum(seen == "error"), sum(!done))
  if (all(done)) 0L else 1L
}
# L2D-A4n fix1 (end)
kn_a4n_checks_main <- function(argv) {
  kn_a4c_refuse(argv)
  mode <- if (length(argv)) argv[[1L]] else ""
  if (!(mode %in% c("fit_classify", "start_check", "fc_classify", "perfc", "records"))) stop("usage: kn_l2d_a4n_checks_Ver2.R fit_classify|start_check|fc_classify|perfc|records --l2d-root DIR ...", call. = FALSE)   # L2D-A4n fix1
  root <- kn_a4c_opt(argv, "--l2d-root")
  if (is.null(root)) stop("--l2d-root is required", call. = FALSE)
  root <- sub("/+$", "", root)
  label <- kn_a4c_label_of_root(root)
  kn_run2_assert_guard()
  kn_a4c_say("L2d a4 new seeds checks %s, label %s", mode, label)
  if (mode == "start_check") return(kn_a4n_start_check(root))
  if (mode == "perfc") return(kn_a4n_perfc(root))
  if (mode == "records") {   # L2D-A4n fix1 (begin)
    b <- lapply(c("--tasks", "--list"), function(k) kn_a4c_opt(argv, k))
    if (any(vapply(b, is.null, NA))) stop("records needs --tasks and --list", call. = FALSE)
    return(kn_a4n_records(root, b[[1L]], b[[2L]], kn_a4c_opt(argv, "--states"), kn_a4c_opt(argv, "--jobs")))
  }                                                                                         # L2D-A4n fix1 (end)
  a <- lapply(c("--tasks", "--states", "--jobs"), function(k) kn_a4c_opt(argv, k))
  if (any(vapply(a, is.null, NA))) stop(mode, " needs --tasks, --states and --jobs", call. = FALSE)
  if (mode == "fit_classify") kn_a4n_fit_classify(root, a[[1L]], a[[2L]], a[[3L]]) else kn_a4n_fc_classify(root, a[[1L]], a[[2L]], a[[3L]])
}
local({
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  if (!is.na(this) && identical(basename(this), "kn_l2d_a4n_checks_Ver2.R")) {   # L2D-A4n fix1
    Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
    source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) kn_guard first
    suppressPackageStartupMessages(library(digest))                                   # (2) packages and sources
    if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
    argv <- commandArgs(trailingOnly = TRUE)
    for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_e2_lib.R", "kn_l2d_a4n_fc_lib.R", "kn_l2d_a4c_fc_checks_Ver2.R", "kn_l2d_a4n_unusable.R")) source(file.path(Sys.getenv("KN_STUDY"), "R", f))   # L2D-A4n fix1
    if (identical(argv[1L], "start_check")) source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_l2d_s6_checks_Ver2.R"))
    kn_guard_install(sealed = file.path(Sys.getenv("KN_STUDY"), "isolation", "SEALED.tsv"), allowed = KN_ALLOWED, strict = TRUE)
    kn_split_guard_start()                                                             # (3) the guard, LAST
    if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)
    quit(status = kn_a4n_checks_main(argv))
  }
})
