# kn_l2d_a4_unit_states.R -- a count of check states of unit records WITHOUT any score (line L2d, amendment 4, step 2.1 part b, L2D_A4_2.1b). A new file (no original). One job.
#   Rscript R/kn_l2d_a4_unit_states_Ver2.R --l2d-root DIR --units-tag uN --table TABLE --states-tag sN   # L2D-A4c fix1
# DIR: a label folder l2d_a4own_<date> (stage 1) or l2d_a4cpl_<date>; TABLE: its units table (<DIR>/tables/...). Writes <DIR>/unit_states/states_<sN>.tsv and states_<sN>.txt and nothing else (never overwritten).
# It prints and writes ids, group, arm, member, field names, states, named causes and counts ONLY: no score, no difference, no measure value, not in an error line either (an unexpected error prints its class and the step,
# never its text), and no status text of a record (a status is counted under a named cause).
# The demand and the verdict of item S are ka4s_item_checks of the audited R/kn_l2d_a4_score_lib_Ver3.R, sourced unchanged with what it uses, so that job and scorer read one rule.
# Exit 1: a unit of the table has no record; a run record is not ok; a check fails; a demanded comparison is not made; a member has nothing evaluated at all; a defect. 5: a guard refusal.
# A recorded outcome (no usable map, no start cell, a data set that cannot carry a forecast, a recorded error) is counted and is no failure of the job.
# L2D-A4c fix1 (begin): Ver2 of R/kn_l2d_a4_unit_states.R (which stays). Audit M1: a check that was not made stops the job, by the frozen scorer's own rule (ka4s_unit_table and ka4s_wide, called here); records that are
# not completed are named per arm and member, and the head line says so. Audit S1: records whose units are `missing` although completed are named as open. Audit S4: the label patterns are those of
# R/kn_l2d_a4c_units_settings_Ver2.R; item S is "not asked" on a label that holds new seeds only, a comparison that was made still counts. Audit remark 3: an engine error of T or N in the coupling study, on which
# the scorer stops, has its own line and exit 1.
# L2D-A4c fix1 (end)

KL2AS <- list(members = c("K0", "U1", "U2", "U3", "U4a", "U4b", "Am", "Ad", "N", "T"), no_fit = c("N", "T"), list_max = 50L,   # L2D-A4c fix1
              # the named causes of a horizon's status, in this order (the first that matches counts); "ok", "missing" and a horizon the target record does not keep are no cause
              causes = c(cannot_carry = "data set unusable|start mean fitness not positive", no_usable_map = "no usable map|fit has no map|map empty or not finite|no frequent karyotypes",
                         no_start_cell = "no start cell", engine_error = "engine error", extinct = "no positive population", no_target = "no target record",
                         fit_error_other = "^fit failed|^run error"),
              no_cause = "^ok$|^missing$|^not scored")

# The named cause of each status (NA: none; a status that matches nothing is `other`).
kl2as_cause <- function(status) {
  s <- as.character(status); out <- rep(NA_character_, length(s))
  left <- !is.na(s) & !grepl(KL2AS$no_cause, s)
  for (n in names(KL2AS$causes)) { hit <- left & grepl(KL2AS$causes[[n]], s); out[hit] <- n; left <- left & !hit }
  out[left] <- "other"
  out
}
# The unit records of the table's rows. list(recs = records with their row id, missing = row ids without a record, not_ok = row ids whose record is not completed or differs from its run record, unreadable = row ids).
kl2as_read <- function(tab, root, tag) {
  recs <- list(); missing <- not_ok <- unreadable <- character(0)
  for (i in seq_len(nrow(tab))) {
    id <- tab$row_id[i]
    f <- ka4u_units_file(root, tag, tab$rate_id[i], id); rf <- paste0(f, ".run.tsv")
    if (!file.exists(f) || !file.exists(rf)) { missing <- c(missing, id); next }
    r <- tryCatch({
      run <- kn_run2_read_record(rf)
      if (!identical(kn_run2_record_value(run, "status"), "ok") || !identical(kn_run2_record_value(run, "result_sha256"), kn_run2_sha256(f))) "not_ok" else {
        u <- readRDS(f)
        plan <- sort(strsplit(as.character(tab$arms[i]), ";", fixed = TRUE)[[1L]], method = "radix")
        if (!identical(u$format, KA4U$format) || !identical(u$unit_id, id) || !identical(as.character(u$dataset_id), tab$dataset_id[i]) || !length(plan) ||
            !identical(sort(vapply(u$records, function(z) as.character(z$arm), ""), method = "radix"), plan)) "unreadable" else u$records
      }
    }, error = function(e) if (inherits(e, c("kn_sealed_split_read", "kn_sealed_read", "kn_outside_allowed_read"))) stop(e) else "unreadable")
    if (identical(r, "not_ok")) not_ok <- c(not_ok, id) else if (identical(r, "unreadable")) unreadable <- c(unreadable, id) else
      recs <- c(recs, lapply(r, function(z) { z$row_id <- id; z }))
  }
  list(recs = recs, missing = missing, not_ok = not_ok, unreadable = unreadable)
}
# One line per planned record (unit, arm, member): its states, nothing else.
kl2as_states <- function(recs) {
  do.call(rbind, lapply(recs, function(r) {
    ck <- r$checks[match(KL2AS$members, r$checks$member), , drop = FALSE]
    cause <- kl2as_cause(r$members$status)
    x <- data.frame(row_id = r$row_id, group = as.character(r$id$group), arm = as.character(r$arm), member = KL2AS$members, present = !is.na(ck$member), done = ck$done %in% TRUE, usable = ck$done %in% TRUE & ck$usable %in% TRUE,
                    id_a = as.logical(ck$id_a), id_b = as.logical(ck$id_b), id_c = as.logical(ck$id_c), has_map = as.logical(ck$has_map), map_outside_Rd = as.integer(ck$map_outside_Rd), stringsAsFactors = FALSE)
    # a completed record counts under a cause when at least one of its horizons has it
    for (n in c(names(KL2AS$causes), "other")) x[[paste0("cause_", n)]] <- x$done & x$member %in% r$members$member[cause %in% n]
    x$cause_engine_error <- x$cause_engine_error | (x$done & ck$engine_error %in% TRUE)
    x$engine_flag <- x$done & ck$engine_error %in% TRUE                                          # L2D-A4c fix1 (audit remark 3): the scorer's flag
    x$cpl <- as.character(r$id$landscape_set) == "cpl"                                           # L2D-A4c fix1
    x$units_missing <- x$done & x$member %in% r$members$member[r$members$status == "missing"]     # L2D-A4c fix1 (audit S1): completed, but open
    x
  }))
}
# L2D-A4c fix1 (begin; audit M1): the rule for "a check was not made" is the frozen scorer's own: ka4s_wide's open flag (its `not_made`, and a map without map_outside_Rd). The scorer's unit table is made from a COPY of the
# records, and the other grounds of that flag are switched off there (a record set unusable, a pending record, a karyotype outside R_d: this job judges or names each itself), so that the flag holds exactly the units
# whose check was not made. Returns one row per (record, member, field): row_id, arm, member, field. The field names are read from the check row of the record; the verdict is the scorer's.
kl2as_not_made <- function(recs) {
  copy <- lapply(recs, function(r) { r$members$truth_valid <- TRUE; r })      # truth validity plays no part in the rule (and the own landscapes would need package E's cells file for it)
  U <- ka4s_unit_table(copy)
  U$usable <- TRUE; U$pending <- FALSE
  U$map_outside_Rd[!is.na(U$map_outside_Rd) & U$map_outside_Rd > 0L] <- 0L
  W <- ka4s_wide(U)
  k <- which(W$BAD, arr.ind = TRUE)
  if (!nrow(k)) return(NULL)
  hit <- unique(data.frame(dataset_id = W$UF$dataset_id[k[, 1L]], arm = W$UF$arm[k[, 1L]], member = colnames(W$BAD)[k[, 2L]], stringsAsFactors = FALSE))
  key <- vapply(recs, function(r) paste(r$id$dataset_id, r$arm, sep = "\r"), "")
  out <- do.call(rbind, lapply(seq_len(nrow(hit)), function(i) {
    r <- recs[[match(paste(hit$dataset_id[i], hit$arm[i], sep = "\r"), key)]]
    m <- hit$member[i]; ck <- r$checks[match(m, r$checks$member), , drop = FALSE]
    ok <- any(r$members$status[r$members$member == m] == "ok")                 # without an ok horizon only the map's check can be the missing one
    fitted <- !(m %in% KL2AS$no_fit)
    field <- c(if (ok && is.na(ck$id_b)) "id_b", if (ok && fitted && is.na(ck$id_a)) "id_a", if (ok && m %in% KA4S$forms && is.na(ck$id_c)) "id_c",
               if (fitted && is.na(ck$map_outside_Rd) && (ok || ck$has_map %in% TRUE)) "map_outside_Rd")
    if (!length(field)) field <- "unnamed"
    data.frame(row_id = r$row_id, arm = hit$arm[i], member = m, field = field, stringsAsFactors = FALSE)
  }))
  out[order(match(out$member, KL2AS$members), out$field, out$arm, out$row_id, method = "radix"), , drop = FALSE]
}
# L2D-A4c fix1 (end)
# What ka4s_item_checks reads of the unit table: the members' horizons with status and stored_due.
kl2as_item_rows <- function(recs) {
  do.call(rbind, lapply(recs, function(r) {
    m <- r$members[r$members$member %in% KL2AS$members, c("member", "horizon", "status"), drop = FALSE]
    data.frame(landscape_set = as.character(r$id$landscape_set), dataset_id = as.character(r$id$dataset_id), arm = as.character(r$arm), seeds = as.character(r$id$seeds), m,
               stored_due = r$checks$stored_due[match(m$member, r$checks$member)] %in% TRUE, stringsAsFactors = FALSE)
  }))
}
# The count table by group, arm and member; item S demanded, compared, agreeing, differing, demanded but not compared (data set x horizon).
kl2as_table <- function(st, recs) {
  key <- paste(st$group, st$arm, sep = "\r")
  rkey <- vapply(recs, function(r) paste(r$id$group, r$arm, sep = "\r"), "")
  out <- list()
  for (k in sort(unique(key), method = "radix")) {
    R <- recs[rkey == k]
    it <- ka4s_item_checks(R, kl2as_item_rows(R))$table
    for (m in KL2AS$members) {
      x <- st[key == k & st$member == m, , drop = FALSE]
      d <- x[x$done, , drop = FALSE]
      tf <- function(v) c(sum(v %in% TRUE), sum(v %in% FALSE), sum(is.na(v)))
      a <- tf(d$id_a); b <- tf(d$id_b); cc <- tf(d$id_c)
      map <- if (m %in% KL2AS$no_fit) c(NA, NA, NA) else c(sum(d$map_outside_Rd %in% 0L), sum(!is.na(d$map_outside_Rd) & d$map_outside_Rd > 0L), sum(d$has_map %in% TRUE & is.na(d$map_outside_Rd)))
      s <- it[it$member == m, , drop = FALSE]
      n <- function(cn) if (nrow(s)) as.integer(sum(s[[cn]])) else 0L
      causes <- paste0("cause_", c(names(KL2AS$causes), "other"))
      out[[length(out) + 1L]] <- data.frame(group = x$group[1L], arm = x$arm[1L], member = m, planned = nrow(x), done = nrow(d), usable = sum(d$usable),
        a_true = a[1L], a_false = a[2L], a_not_evaluated = a[3L], b_true = b[1L], b_false = b[2L], b_not_evaluated = b[3L], c_true = cc[1L], c_false = cc[2L], c_not_evaluated = cc[3L],
        map_outside_0 = map[1L], map_outside_above_0 = map[2L], map_outside_missing = map[3L], as.list(stats::setNames(colSums(d[, causes, drop = FALSE]), causes)),
        s_demanded = n("n_units_planned"), s_compared = n("n_units_compared"), s_agreeing = n("n_units_equal"),
        s_differing = n("n_units_compared") - n("n_units_equal"), s_demanded_not_compared = n("n_units_planned") - n("n_units_compared"), stringsAsFactors = FALSE)
    }
  }
  do.call(rbind, out)
}
# L2D-A4c fix1 (begin; audit S4): every comparison of item S that was made, judged by the scorer's own judge (a unit is one record x member x horizon).
kl2as_s_made <- function(recs) {
  n <- e <- 0L
  s <- ka4s_bind(lapply(recs, function(r) if (is.null(r$item_s) || !nrow(r$item_s)) NULL else
    cbind(data.frame(uid = paste(r$id$dataset_id, r$arm, sep = "|"), stringsAsFactors = FALSE), r$item_s)))
  if (!is.null(s)) for (m in unique(s$member[s$compared])) {
    z <- s[s$member == m & s$compared, , drop = FALSE]; z$unit_key <- paste(z$uid, z$horizon, sep = "|")
    j <- kl1f_item_s_judge(z); n <- n + as.integer(j$n_compared); e <- e + as.integer(j$n_equal)
  }
  list(n_compared = n, n_equal = e)
}
# L2D-A4c fix1 (end)
# Returns list(table, lines, fail = character vector of reasons).
kl2as_judge <- function(tab, got) {
  lines <- character(0); fail <- character(0)
  say <- function(...) lines <<- c(lines, sprintf(...))
  listed <- function(what, ids) if (length(ids)) { say("%s: %d", what, length(ids)); for (i in utils::head(ids, KL2AS$list_max)) say("  %s: %s", what, i) }
  say("units of the table: %d; records read: %d (data set, arm)", nrow(tab), length(got$recs))
  listed("no record", got$missing); listed("run record not ok", got$not_ok); listed("record unreadable or not the record of its row and arms", got$unreadable)
  if (length(got$missing)) fail <- c(fail, "a unit of the table has no record")
  if (length(got$not_ok)) fail <- c(fail, "a run record is not ok")
  if (length(got$unreadable)) fail <- c(fail, "a record is unreadable or not the record of its row")
  if (!length(got$recs)) return(list(table = NULL, lines = c(lines, "no record was read: nothing was evaluated"), fail = unique(c(fail, "no record was read"))))
  st <- kl2as_states(got$recs)
  t <- kl2as_table(st, got$recs)
  if (any(!st$present)) fail <- c(fail, "a member has no check row")
  bad <- function(sel, field, state) if (any(sel)) {
    for (i in utils::head(which(sel), KL2AS$list_max)) say("  check fails: %s arm %s member %s field %s state %s", st$row_id[i], st$arm[i], st$member[i], field, state)
    say("check %s %s: %d record(s)", field, state, sum(sel)); fail <<- c(fail, "a check fails")
  }
  bad(st$done & st$id_a %in% FALSE, "id_a", "false"); bad(st$done & st$id_b %in% FALSE, "id_b", "false"); bad(st$done & st$id_c %in% FALSE, "id_c", "false")
  bad(st$done & !is.na(st$map_outside_Rd) & st$map_outside_Rd > 0L, "map_outside_Rd", "above_0")
  # L2D-A4c fix1 (begin; audit M1): a check that was not made (the scorer's rule) stops the job; member, arm, field and count
  if (all(st$present)) {
    nm <- kl2as_not_made(got$recs)
    if (!is.null(nm)) {
      for (i in utils::head(seq_len(nrow(nm)), KL2AS$list_max)) say("  check not made: %s arm %s member %s field %s", nm$row_id[i], nm$arm[i], nm$member[i], nm$field[i])
      g <- unique(nm[, c("arm", "member", "field")])
      for (i in seq_len(nrow(g))) say("check not made: arm %s member %s field %s: %d record(s)", g$arm[i], g$member[i], g$field[i], sum(nm$arm == g$arm[i] & nm$member == g$member[i] & nm$field == g$field[i]))
      fail <- c(fail, "a check was not made")
    }
  } else say("checks not made: not tested, a member has no check row")
  # (audit M1 ii) planned records that are not completed, per arm and member; no stop. (audit S1) completed records whose units are `missing`: open, not an outcome.
  n_open_rec <- 0L
  for (a in sort(unique(st$arm), method = "radix")) for (m in KL2AS$members) {
    d <- st[st$arm == a & st$member == m, , drop = FALSE]; k <- sum(!d$done); n_open_rec <- n_open_rec + k
    if (k) say("not completed: arm %s member %s: %d of %d planned record(s)", a, m, k, nrow(d))
    if (any(d$units_missing)) say("open, not an outcome: arm %s member %s: %d completed record(s) with units `missing`", a, m, sum(d$units_missing))
  }
  # (audit remark 3) the scorer stops on an engine error of T or N in the coupling study
  for (a in sort(unique(st$arm), method = "radix")) for (m in c("T", "N")) {
    k <- sum(st$engine_flag & st$cpl & st$arm == a & st$member == m)
    if (k) { say("engine error of %s: arm %s: %d record(s): the scorer stops on this", m, a, k); fail <- c(fail, "an engine error of T or N") }
  }
  # L2D-A4c fix1 (end)
  # the recorded outcomes, per member (the two alfak builds each by itself)
  for (n in c(names(KL2AS$causes), "other")) for (m in KL2AS$members) for (a in sort(unique(st$arm), method = "radix")) {
    k <- sum(st[[paste0("cause_", n)]] & st$member == m & st$arm == a)
    if (k) say("recorded outcome %s: arm %s member %s: %d record(s)", n, a, m, k)
  }
  # item D per group and arm (pairs of KARST records with equal rate and map)
  dk <- vapply(got$recs, function(r) paste(r$id$group, r$arm), "")
  nc <- vapply(got$recs, function(r) if (is.null(r$item_d)) 0L else as.integer(r$item_d$n_compared), 0L)
  ne <- vapply(got$recs, function(r) if (is.null(r$item_d)) 0L else as.integer(r$item_d$n_equal), 0L)
  for (k in sort(unique(dk), method = "radix")) say("item D, %s: pairs %d, equal %d, unequal %d", k, sum(nc[dk == k]), sum(ne[dk == k]), sum(nc[dk == k] - ne[dk == k]))
  if (sum(nc) != sum(ne)) fail <- c(fail, "a check fails")
  # item S: the verdict is the scorer's, on all records of the label together
  if (all(vapply(got$recs, function(r) identical(as.character(r$id$seeds), "new"), NA))) {   # L2D-A4c fix1 (begin; audit S4): new seeds only: no stored score exists, so item S is not asked
    made <- kl2as_s_made(got$recs)
    say("item S: not asked (the label holds new seeds only); comparisons made %d, agreeing %d", made$n_compared, made$n_equal)
    if (made$n_equal != made$n_compared) fail <- c(fail, "item S fails")
  } else {                                                                                   # L2D-A4c fix1 (end)
    all <- ka4s_item_checks(got$recs, kl2as_item_rows(got$recs))   # L2D-A4c fix1
    say("item S (the scorer's rule): %s; demanded %d, compared %d, agreeing %d", if (all$s_ok) "PASS" else "FAIL", as.integer(sum(all$table$n_units_planned)), as.integer(sum(all$table$n_units_compared)), as.integer(sum(all$table$n_units_equal)))   # L2D-A4c fix1
    for (i in which(!all$table$pass)) say("  item S fails: set %s member %s", all$table$landscape_set[i], all$table$member[i])   # L2D-A4c fix1
    if (!all$s_ok) fail <- c(fail, "item S fails")   # L2D-A4c fix1
    if (any(all$table$n_units_compared < all$table$n_units_planned)) fail <- c(fail, "a demanded comparison was not made")   # L2D-A4c fix1
  }                                                                                          # L2D-A4c fix1
  # a member of an arm with nothing evaluated: no completed record, or no check of a completed record that has an answer
  for (a in sort(unique(st$arm), method = "radix")) for (m in KL2AS$members) {
    d <- st[st$arm == a & st$member == m & st$done, , drop = FALSE]
    ev <- if (m %in% KL2AS$no_fit) !is.na(d$id_b) else !is.na(d$id_a) | !is.na(d$id_b) | !is.na(d$id_c) | !is.na(d$map_outside_Rd)
    if (!any(ev)) { say("nothing evaluated: arm %s member %s (completed records %d)", a, m, nrow(d)); fail <- c(fail, "a member has nothing evaluated") }
  }
  list(table = t, lines = lines, fail = unique(fail), n_not_completed = n_open_rec)   # L2D-A4c fix1
}
kl2as_main <- function(argv = commandArgs(trailingOnly = TRUE)) {
  study <- Sys.getenv("KN_STUDY")
  step <- "arguments"
  res <- tryCatch({
    a <- list()
    key <- c("--l2d-root" = "root", "--units-tag" = "tag", "--table" = "table", "--states-tag" = "stag")
    if (length(argv) != 8L || !all(argv[c(1L, 3L, 5L, 7L)] %in% names(key)) || anyDuplicated(argv[c(1L, 3L, 5L, 7L)])) ka4u_fail("usage: kn_l2d_a4_unit_states_Ver2.R --l2d-root DIR --units-tag uN --table TABLE --states-tag sN")   # L2D-A4c fix1
    for (i in c(1L, 3L, 5L, 7L)) a[[key[[argv[i]]]]] <- argv[i + 1L]
    abs_of <- function(p) sub("/+$", "", if (grepl("^/", p)) p else file.path(study, p))
    kn_guard_install(sealed = file.path(study, "isolation", "SEALED.tsv"), allowed = KN_ALLOWED, strict = TRUE)
    kn_split_guard_start()                                                   # the LAST setup step
    if (!isTRUE(kn_split_guard_active())) ka4u_fail("the split guard is not active after the setup")
    step <- "folders"
    base <- file.path(kl1f_norm(study), "results_hpc", "l2d")
    root <- abs_of(a$root); table_file <- abs_of(a$table)
    if (!startsWith(kl1f_norm(root), paste0(base, "/")) || !(ka4u_label_ok(basename(root), KL2A4CU$own_label_re) || ka4u_label_ok(basename(root), KL2A4CU$label_re)))   # L2D-A4c fix1 (begin; audit S4)
      ka4u_fail(paste("--l2d-root must lie below <study>/results_hpc/l2d/ and be a label", KL2A4CU$own_label_word, "or", KL2A4CU$label_word))              # L2D-A4c fix1 (end)
    if (!identical(kl1f_norm(dirname(table_file)), kl1f_norm(file.path(root, "tables")))) ka4u_fail("--table must be a table of that label's tables folder")
    if (!ka4u_tag_ok(a$tag) || !grepl("^s[0-9]+$", a$stag)) ka4u_fail("--units-tag is u and digits, --states-tag s and digits")
    out <- file.path(root, "unit_states"); tsv <- file.path(out, paste0("states_", a$stag, ".tsv")); txt <- file.path(out, paste0("states_", a$stag, ".txt"))
    if (file.exists(tsv) || file.exists(txt)) ka4u_fail(paste("refused: the states files exist (never overwritten):", a$stag))
    step <- "units table"
    tab <- ka4u_read_task_table(table_file)
    if (!nrow(tab) || !all(c("row_id", "rate_id", "dataset_id", "arms") %in% names(tab)) || anyDuplicated(tab$row_id)) ka4u_fail("the units table is empty, lacks a column or names a row twice")
    step <- "unit records"
    got <- kl2as_read(tab, root, a$tag)
    step <- "counting"
    j <- kl2as_judge(tab, got)
    step <- "writing"
    head <- sprintf("unit states | label %s | tag %s | table %s | exit %d | %s", basename(root), a$tag, basename(table_file), if (length(j$fail)) 1L else 0L,
                    if (length(j$fail)) paste(j$fail, collapse = "; ") else if (isTRUE(j$n_not_completed > 0L))                        # L2D-A4c fix1 (begin; audit M1 ii)
                      sprintf("no check fails; %d planned record(s) are not completed (named below)", j$n_not_completed) else "all planned records read, no check fails")   # L2D-A4c fix1 (end)
    dir.create(out, showWarnings = FALSE)
    if (!is.null(j$table)) kn_run2_write_tsv(j$table, tsv)
    writeLines(c(head, j$lines), txt)
    cat(paste(c(head, j$lines), collapse = "\n"), "\n", sep = "")
    if (length(j$fail)) 1L else 0L
  }, error = function(e) e)
  if (inherits(res, "error")) {
    if (inherits(res, c("kn_sealed_split_read", "kn_sealed_read", "kn_outside_allowed_read"))) stop(res)
    ka4u_fail(if (inherits(res, c("kn_run2_fail", "ka4u_defect"))) conditionMessage(res) else sprintf("an error of class %s at step `%s` (its text is not printed)", class(res)[1L], step))
  }
  res
}

local({
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  if (!is.na(this) && identical(basename(this), "kn_l2d_a4_unit_states_Ver2.R")) {   # L2D-A4c fix1
    options(warn = -1)                                                        # a warning's text may hold a value
    Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
    source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) kn_guard first
    suppressPackageStartupMessages(library(digest))                                   # (2) packages and sources
    if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
    for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_measures.R", "kn_forecast_measures.R", "kn_e4_lib.R", "kn_e2_lib.R", "kn_l2d_a4_units_lib_Ver2.R", "kn_l2d_a4_units_own_Ver2.R", "kn_l2d_a4_score_lib_Ver3.R", "kn_l2d_a4c_units_settings_Ver2.R"))   # L2D-A4c fix1
      source(file.path(Sys.getenv("KN_STUDY"), "R", f))
    st <- tryCatch(kl2as_main(), error = function(e) e)                                # (3) the split guard starts inside, as the last setup step
    if (inherits(st, "error")) {
      code <- if (inherits(st, c("kn_sealed_split_read", "kn_sealed_read", "kn_outside_allowed_read"))) KR2$exit_guard else if (!is.null(st$exit)) st$exit else 1L
      message("kn_l2d_a4_unit_states: ", if (code == KR2$exit_guard) "GUARD REFUSAL (stop rule of PLAN 13): " else "", conditionMessage(st))
      quit(status = code)
    }
    quit(status = st)
  }
})
