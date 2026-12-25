# L2D-A4c: a MARKED COPY of R/kn_l2d_a4_units_own_Ver2.R (sha256 2399502e947b8add67c66a1d2fb983fb204be789e78db940fce21f31dc4683f9), which is unchanged and audited. Every changed line or
# block is marked `L2D-A4c change` (one marked block runs from `(begin)` to `(end)`). Not carried over: the readers of package E's score records, of the --stored-units folder and of part a's forecast manifest (the coupling study has none of them).
# kn_l2d_a4c_units.R -- the unit step of the coupling study (line L2d, amendment 4, step 2.1 part b, L2D_A4_2.1b): the units table and one task per data set, both arms.   # L2D-A4c change (begin)
# The pure functions of the audited R/kn_l2d_a4_units_lib_Ver2.R are sourced unchanged; the settings are R/kn_l2d_a4c_units_settings_Ver2.R. The unit record is the CONTRACT of log/L2D_A4_1.2b_fix2.md section 2; the frozen scorer reads it.   # L2D-A4c fix1
#   Rscript R/kn_l2d_a4c_units_Ver2.R make-tasks --l2d-root DIR    writes <DIR>/tables/tasks_l2d_a4c_units.tsv and its manifest from stage C's units table (checked against stage C's manifest)   # L2D-A4c fix1
#   Rscript R/kn_l2d_a4c_units_Ver2.R TABLE TASK                   one row of the units table (hpc/l2d_a4c_units_array_task_Ver2.sh)   # L2D-A4c fix1
#   Rscript R/kn_l2d_a4c_units_Ver2.R --code-hash                  the code hash of the unit step   # L2D-A4c fix1
# Environment of a task: KN_L2D_A4_OUT = <study>/results_hpc/l2d/l2d_a4cpl_<date> (the new label folder; the unit record is written under <root>/a4_units_<KN_L2D_A4_UNITS_TAG>/ only), KN_L2D_CPL_ROOT = stage C's folder
# (read only; default <study>/results_hpc/l2d/l2d_cpl_20261220), KN_L2D_A4_PROTOCOL = the protocol file of the submission (relative to <root>), KN_CODE_HASH, KN_SUPERSEDE (refused).
# The file also holds the guarded readers that R/kn_l2d_a4c_rows_Ver2.R uses; sourcing it runs nothing.   # L2D-A4c change (end)   # L2D-A4c fix1
# L2D-A4c fix1 (begin): Ver2 of R/kn_l2d_a4c_units.R (which stays). Changes: while the true-landscape run has not completed every member's units are `missing`, so the frozen scorer holds them open (audit S1); a stored
# unit record that holds a member twice is refused with its file's name (audit remark 4); the settings and the rows job are the _Ver2 files.   # L2D-A4c fix1 (end)
# Setup order of rule 1: kn_boot_guard first, packages and sources, kn_split_guard_start() LAST. Exit codes: 0 done, 1 a defect, 5 a guard refused a read.

# ---- guarded readers ------------------------------------------------------------------------------------------------------------

ka4u_rv <- function(run, item) if (is.null(run)) NA_character_ else kn_run2_record_value(run, item)
# copied from kl2f_info. One forecast record: list(rec, status, result_sha, sha_now, parent_sha, node, forecast_id, run, file). `status` is NA unless the run record is completed; a result without a completed
# run record is not a record (rec NULL). A completed record whose file differs from its run record's sha256 is a defect.
ka4u_info <- function(root, method, rate_id, fc_id) {
  kn_run2_assert_guard()
  f <- kn_run2_out_file(root, list(kind = "forecast", method = method, rate_id = rate_id, row_id = fc_id))
  info <- list(rec = NULL, status = NA_character_, result_sha = NA_character_, sha_now = NA_character_, parent_sha = NA_character_, node = NA_character_, forecast_id = fc_id, run = NULL, file = f)
  if (!file.exists(f)) return(info)
  rf <- paste0(f, ".run.tsv")
  if (file.exists(rf)) {
    run <- kn_run2_read_record(rf); info$run <- run
    info$status <- ka4u_rv(run, "status"); info$result_sha <- ka4u_rv(run, "result_sha256"); info$parent_sha <- ka4u_rv(run, "cmp:input_sha256:dataset"); info$node <- ka4u_rv(run, "node")
  }
  info$sha_now <- kn_run2_sha256(f)
  if (!is.na(info$status)) {
    if (!identical(info$sha_now, info$result_sha)) ka4u_defect(sprintf("the forecast record %s differs from its run record's sha256", basename(f)))
    info$rec <- readRDS(f)
  }
  info
}
# copied from kl2f_fit_info (changed: the method is a parameter). list(id, file, sha_now, result_sha, status, completed).
ka4u_fit_info <- function(root, method, rate_id, fit_id) {
  kn_run2_assert_guard()
  f <- kn_run2_out_file(root, list(kind = "fit", method = method, rate_id = rate_id, row_id = fit_id))
  rf <- paste0(f, ".run.tsv")
  run <- if (file.exists(rf)) kn_run2_read_record(rf) else NULL
  list(id = fit_id, file = f, sha_now = if (file.exists(f)) kn_run2_sha256(f) else NA_character_, result_sha = ka4u_rv(run, "result_sha256"), status = ka4u_rv(run, "status"), completed = file.exists(f) && !is.null(run))
}
# What the check `map_outside_Rd` (3.13) needs of a fit record: list(has_map, map_outside_Rd). NA where the fit record is absent or has no completed run record.
ka4u_fit_facts <- function(fit) {
  if (!isTRUE(fit$completed)) return(list(has_map = NA, map_outside_Rd = NA_integer_))
  kn_run2_assert_guard()
  r <- readRDS(fit$file)
  v <- r$extra$map_outside_Rd
  list(has_map = !is.null(r$map), map_outside_Rd = if (is.null(v) || length(v) != 1L) NA_integer_ else as.integer(v))
}
# copied from kl2f_read_target (package E's rule; a data set without a target gets package E's status text).
ka4u_read_target <- function(run2_root, rate_id, dataset_id) {
  kn_run2_assert_guard()
  row <- list(rate_id = rate_id, dataset_id = dataset_id)
  f <- ke4_target_file(run2_root, row); ref_file <- ke4_true_ref_file(run2_root, row)
  if (file.exists(f)) return(list(target = readRDS(f), no_target = NULL, sha = kn_run2_sha256(f)))
  ref_done <- file.exists(ref_file) && file.exists(paste0(ref_file, ".run.tsv"))
  if (!ref_done) return(list(target = NULL, no_target = "no target record: the true-landscape run has not completed", sha = NA_character_, open = TRUE))   # L2D-A4c fix1: a state with its cause, never an error of the task; `open`: not an outcome
  rr <- kn_run2_read_record(paste0(ref_file, ".run.tsv"))
  if (identical(kn_run2_record_value(rr, "status"), "ok")) ka4u_fail(paste0("the true-landscape run completed ok but its target record is missing: ", f), 1L)
  list(target = NULL, no_target = paste("no target record:", kn_run2_record_value(rr, "message")), sha = paste0("none; reference ", kn_run2_sha256(ref_file)))
}
# L2D-A4c change (begin): the stored scores of item S are those of stage C's own unit records, <stage C>/fc_units_u1/<rate_id>/<data set>__l2d_cpl_fc_units.rds with its run record. NULL where the record is absent or
# not completed (the scorer then finds fewer compared than planned); a completed record that differs from its run record is a defect. list(records, sha).
ka4u_read_stored_units <- function(dir, rate_id, dataset_id) {
  kn_run2_assert_guard()
  f <- file.path(dir, rate_id, paste0(dataset_id, KL2A4CU$stored_suffix)); rf <- paste0(f, ".run.tsv")
  if (!file.exists(f) || !file.exists(rf)) return(list(records = NULL, sha = NA_character_))
  run <- kn_run2_read_record(rf)
  if (!identical(ka4u_rv(run, "status"), "ok")) return(list(records = NULL, sha = NA_character_))
  sha <- kn_run2_sha256(f)
  if (!identical(sha, ka4u_rv(run, "result_sha256"))) ka4u_defect(sprintf("the stored unit record %s differs from its run record's sha256", basename(f)))
  r <- readRDS(f)
  if (!identical(as.character(r$dataset_id), dataset_id)) ka4u_defect(sprintf("the stored unit record %s holds another data set", basename(f)))
  for (z in r$records) if (anyDuplicated(paste(z$members$member, z$members$horizon, sep = "\r")))   # L2D-A4c fix1 (begin; audit remark 4)
    ka4u_defect(sprintf("the stored unit record %s holds a member twice (arm %s)", f, z$arm))         # L2D-A4c fix1 (end)
  list(records = r$records, sha = sha)
}
# Stage C's member keys -> the slots of this study. Stage C made the oracle arm only: the oracle arm takes every stored form and T; the default arm takes T alone (the same record). The stored member `default` is
# F-L2d-U0 (slot U0r) where its source says so.
kl2c_stored_of <- function(records, arm) {
  out <- list()
  k <- which(vapply(records, function(z) identical(as.character(z$arm), "oracle"), NA))
  if (length(k) != 1L) return(out)
  m <- records[[k]]$members
  take <- function(sel) m[sel, , drop = FALSE]
  if (arm == "oracle") {
    u0 <- take(m$member == "default" & m$source_member %in% KA4U$replacement); if (nrow(u0)) out$U0r <- u0
    for (f in setdiff(KL2A4CU$stored_forms, "U0")) { z <- take(m$member == KA4U$fc_variant[[f]]); if (nrow(z)) out[[f]] <- z }
  }
  t_rows <- take(m$member == "T"); if (nrow(t_rows)) out$T <- t_rows
  out
}
# The members whose completed record must have a stored score: the old seeds only; a new seed has none.
kl2c_due <- function(arm, seeds) if (seeds != "old") character(0) else if (arm == "default") "T" else c("K0", setdiff(KL2A4CU$stored_forms, "U0"), "T")
# Where each record lies (the brief's table). `root`: the new label folder; `stagec`: stage C's. New seeds: everything under the new label.
kl2c_where <- function(arm, root, stagec, seeds = KL2A4CU$seeds) {
  recs <- stats::setNames(as.list(rep(root, length(KA4U$slots))), KA4U$slots)
  fit_slots <- c("default", KA4U$forms, names(KA4U$alfak))
  fits <- stats::setNames(as.list(rep(root, length(fit_slots))), fit_slots)
  if (seeds == "old") {
    stored <- setdiff(KL2A4CU$stored_forms, "U0")
    recs$T <- stagec
    if (arm == "oracle") recs[c("U0r", stored)] <- stagec
    fits[c("default", stored)] <- stagec
  }
  recs$K0 <- NULL                                             # there is no K0 in the coupling study: the default is F-L2d-U0 (slot U0r)
  list(recs = recs, fits = fits, t = if (seeds == "old") stagec else root)
}
# What the DATA SET says (design/D2d_COUPLING_FC_r4.md 5.3; stage C's kl2f_dsi_of): no cells; which horizons have a valid truth.
kl2c_read_dsi <- function(data_root, generator, dataset_id) {
  kn_run2_assert_guard()
  f <- file.path(data_root, "datasets", generator, paste0(dataset_id, ".rds"))
  if (!(file.exists(f) && file.exists(paste0(f, ".run.tsv")))) ka4u_fail(paste0("the data set is missing or has no completed run record: ", f), KR2$exit_input_missing, "kn_run2_input_missing")
  ds <- readRDS(f)
  if (!identical(ds$dataset_id, dataset_id)) ka4u_defect("the data set file holds another data set")
  key <- function(d) format(d, scientific = FALSE, trim = TRUE)
  list(no_cells = is.null(ds$counts), sha = kn_run2_sha256(f),
       scored = stats::setNames(vapply(KE4$horizons, function(h) isTRUE(unname(ds$scored_forecast[key(ds$cutoff_day + h)])), NA), as.character(KE4$horizons)))
}
# L2D-A4c change (end)

# ---- the records of one data set (guarded readers) --------------------------------------------------------------------------------------------

# `row`: a row of the units table. `root`: the new label folder; `stagec`: stage C's (read only). list(records, inputs).   # L2D-A4c change
ka4u_read_dataset <- function(row, root, stagec) {   # L2D-A4c change
  d <- as.character(row$dataset_id); rate <- as.character(row$rate_id)
  seeds <- as.character(row$seeds)   # L2D-A4c change (begin)
  if (!identical(seeds, KL2A4CU$seeds)) ka4u_defect(sprintf("%s: the units table says seeds %s; the settings of this stage say %s", d, seeds, KL2A4CU$seeds))
  id <- data.frame(dataset_id = d, base_id = as.character(row$base_seed), landscape_set = "cpl", group = as.character(row$group), level = as.character(row$level), rate_id = rate, seeds = seeds,
                   generator = as.character(row$generator), design_id = as.character(row$design_id), condition_id = as.character(row$condition_id),
                   event = as.character(row$event), twin = as.character(row$twin), beta_own = as.numeric(row$beta_own), stringsAsFactors = FALSE)
  arms <- strsplit(as.character(row$arms), ";", fixed = TRUE)[[1L]]
  if (!length(arms) || !all(arms %in% KL2A4CU$arms)) ka4u_defect(sprintf("%s: the units table plans no arm, or one that the coupling study does not have", d))
  at <- kl2c_where(arms[1L], root, stagec, seeds)
  data_root <- at$t
  dsi <- kl2c_read_dsi(data_root, as.character(row$generator), d)
  tg <- ka4u_read_target(at$t, rate, d)
  valid <- (!dsi$no_cells && (!is.null(tg$target) || isTRUE(tg$open))) & dsi$scored   # L2D-A4c fix1 (audit S1): while T has not completed, validity is what the data set says (the scorer must not count without it)
  if (!is.null(tg$target) && !identical(unname(ke4_target_horizons(tg$target)$scored), unname(dsi$scored))) ka4u_defect(sprintf("%s: the horizons kept by the target record differ from the data set's scored_forecast", d))
  inputs <- character(0); put <- function(k, v) if (length(v) == 1L && !is.na(v)) inputs[[k]] <<- v
  put("dataset", dsi$sha); put("target", tg$sha)
  st <- if (seeds == "old") ka4u_read_stored_units(file.path(stagec, KL2A4CU$stored_dir), rate, d) else list(records = NULL, sha = NA_character_)
  put("stored_units_stagec", st$sha)
  recs <- list()
  for (a in arms) {
    at <- kl2c_where(a, root, stagec, seeds)
    places <- ka4u_places(a, rate)
    info <- lapply(stats::setNames(names(at$recs), names(at$recs)), function(s) ka4u_info(at$recs[[s]], places[[s]][["method"]], rate, ka4u_fc_id(d, a, rate, s)))
    fits <- lapply(stats::setNames(names(at$fits), names(at$fits)), function(s) {
      f <- ka4u_fit_of(d, a, rate, s)
      if (s == "default") f$id <- kn_run2_fit_id(d, "karst", ka4u_arm_key(a, rate, "karst"), KL2A4CU$default_fit_variant)   # the default of this study is the fit L2d-U0
      ka4u_fit_info(at$fits[[s]], f$method, rate, f$id) })
    facts <- lapply(fits, ka4u_fit_facts)
    stored <- kl2c_stored_of(st$records, a)
    due <- kl2c_due(a, seeds)
    for (s in names(info)) put(paste0("record:", s, ":", a), info[[s]]$sha_now)
    for (s in names(fits)) put(paste0("fit:", s, ":", a), fits[[s]]$sha_now)
    r <- ka4u_record(id, a, info, fits, facts, tg$target, tg$no_target, stored, due)
    # contract point 7: the default's source reads F-L2d-U0 also when its record is missing (the key of its classification row)
    r$members$source_member[r$members$member == "K0"] <- KA4U$replacement
    r$checks$source_member[r$checks$member == "K0"] <- KA4U$replacement
    k <- r$checks$member == "K0" & r$checks$done            # ka4u_default's note about the K0 that this study does not have
    r$checks$reason[k] <- sub("(; )?a: record missing or not completed$", "", r$checks$reason[k])
    r$members$truth_valid <- unname(valid[as.character(r$members$horizon)])   # contract point 8
    # L2D-A4c fix1 (begin; audit S1): while T has not completed there is no target: a member's status would read as a recorded outcome, and the scorer would drop the data set. Every member's units are `missing`
    # instead, so the scorer holds them open (pending). P is not a record: the scorer never counts it as missing, its row is left as it is. A completed T without a target stays an outcome.
    if (isTRUE(tg$open)) r$members$status[r$members$member != "P"] <- "missing"
    # L2D-A4c fix1 (end)
    recs[[a]] <- r
  }   # L2D-A4c change (end)
  list(records = unname(recs), inputs = inputs)
}

# ---- the files of the step, the protocol, the task --------------------------------------------------------------------------

ka4u_code_files <- function(mode = "units") {
  common <- c("R/kn_l2d_a4_units_lib_Ver2.R", "R/kn_l1e_fc_lib.R", "R/kn_run2_lib.R", "R/kn_measures.R", "R/kn_forecast_measures.R", "R/kn_e4_lib.R", "R/kn_e2_lib.R", "R/kn_split_guard.R", "R/kn_guard.R", "R/kn_boot_guard.R")
  units <- c("R/kn_l2d_a4c_units_Ver2.R", "R/kn_l2d_a4c_units_settings_Ver2.R")   # L2D-A4c fix1
  switch(mode,
         units = c(units, common),   # L2D-A4c fix1
         rows = c("R/kn_l2d_a4c_rows_Ver2.R", units, "R/kn_l2d_a4_score_lib_Ver3.R", common),   # L2D-A4c fix1 (the rows job reads the scorer's final classes)
         stop("unknown mode ", mode))
}
ka4u_code_hash <- function(study, mode = "units") {
  f <- file.path(study, ka4u_code_files(mode))
  if (!all(file.exists(f))) ka4u_defect(paste("code file(s) missing:", paste(f[!file.exists(f)], collapse = ", ")))
  kn_run2_sha_text(vapply(f, function(x) digest::digest(file = x, algo = "sha256"), ""))
}
# The protocol file of a submission (`<sha256>  <path relative to the study folder>` lines, written by the submit script): every code file of the step must be listed with its sha256 of today.
ka4u_protocol_check <- function(file, study, mode = "units") {
  kn_run2_assert_guard()
  if (!file.exists(file)) ka4u_defect(sprintf("the protocol hash file %s does not exist: no task starts without it", file))
  ln <- readLines(file, warn = FALSE); ln <- ln[nzchar(ln)]
  m <- regmatches(ln, regexec("^([0-9a-f]{64})[ \t]+\\*?(.+)$", ln))
  if (!length(ln) || any(lengths(m) != 3L)) ka4u_defect("a line of the protocol file is not `<sha256>  <path>`")
  listed <- stats::setNames(vapply(m, `[`, "", 2L), vapply(m, `[`, "", 3L))
  for (p in ka4u_code_files(mode)) {
    if (!(p %in% names(listed))) ka4u_defect(sprintf("the protocol file does not list %s", p))
    if (!identical(digest::digest(file = file.path(study, p), algo = "sha256"), listed[[p]])) ka4u_defect(sprintf("%s differs from the protocol file", p))
  }
  length(listed)
}

# The development rows through the split guard. A row that names a sealed id keeps the guard's refusal and takes the guard's exit code (PLAN 13: the line stops).
ka4u_dev_rows <- function(x)
  tryCatch(kn_dev_rows(x), error = function(e) { m <- conditionMessage(e)
    if (!grepl("sealed id", m, fixed = TRUE)) stop(e)
    stop(structure(class = c("kn_sealed_split_read", "error", "condition"), list(message = m, call = NULL))) })
# A table with a `split` column: the development rows only. Read as text (a base seed of 100000 must not become "1e+05"); the numeric columns are converted.
ka4u_read_task_table <- function(f) {
  kn_run2_assert_guard()
  x <- utils::read.delim(f, stringsAsFactors = FALSE, quote = "", comment.char = "", colClasses = "character", na.strings = "NA")
  x <- ka4u_dev_rows(x)
  for (cn in intersect(c("task", "n_tp", "chunk"), names(x))) x[[cn]] <- as.integer(x[[cn]])
  for (cn in intersect(c("beta_own", "beta_fit", "beta_forecast", "cutoff_day"), names(x))) x[[cn]] <- as.numeric(x[[cn]])
  for (cn in intersect(grep("_from_", names(x), value = TRUE), names(x))) x[[cn]][is.na(x[[cn]])] <- ""
  x
}
ka4u_read_plain <- function(f) {
  kn_run2_assert_guard()
  hd <- strsplit(readLines(f, n = 1L, warn = FALSE), "\t", fixed = TRUE)[[1L]]
  if ("split" %in% hd) ka4u_defect(sprintf("%s has a `split` column: it must be read through the guard", basename(f)))
  utils::read.delim(f, stringsAsFactors = FALSE, quote = "", comment.char = "", colClasses = "character", na.strings = "NA")
}

# L2D-A4c change (begin): the units table from the data sets of stage C's units table (or, for new seeds, of the new label's table), and its counts.
# The units table (pure): contract point 3. Level and event are read from the condition id; the source table's own columns, where it has them, must agree row by row. `s`: the settings.
kl2c_units_table <- function(x, s = KL2A4CU) {
  need <- c(KR2$id_fields, "n_tp", "beta_own")
  miss <- setdiff(need, names(x)); if (length(miss)) ka4u_defect(paste("the source table lacks:", paste(miss, collapse = ", ")))
  if (!all(x$split == "development")) ka4u_defect("a row of the source table is not development")
  if (!all(x$rate_id == s$rate_id)) ka4u_defect(paste("a row of the source table has another rate than", s$rate_id))
  if (!all(x$generator %in% s$generators)) ka4u_defect("an unknown simulator in the source table")
  if (!all(grepl(s$condition_re, x$condition_id))) ka4u_defect("a level id that is not known (a condition id of the source table does not match the pattern)")
  if (anyDuplicated(x$dataset_id)) ka4u_defect("a data set is twice in the source table")
  if (!all(vapply(seq_len(nrow(x)), function(i) grepl(x$condition_id[i], x$dataset_id[i], fixed = TRUE), NA))) ka4u_defect("a data set id does not name its row's condition id")
  level <- sub(s$condition_re, "\\1", x$condition_id)
  event <- ifelse(grepl("-chr-x2$", x$condition_id), "yes", "no")
  twin <- level == s$twin
  if (!all(level %in% c(s$levels, s$twin)) || !all(event %in% s$events)) ka4u_defect("a level id that is not known, or an event condition this stage does not have")
  group <- ifelse(twin, "cpl-hng", ifelse(event == "yes", "cpl-chr", "cpl"))
  if (!is.null(x$level) && !identical(as.character(x$level), level)) ka4u_defect("the source table's level is not its condition id's")
  if (!is.null(x$event) && !identical(toupper(as.character(x$event)) %in% c("TRUE", "YES"), event == "yes")) ka4u_defect("the source table's event is not its condition id's")
  if (!is.null(x$group) && !identical(as.character(x$group), group)) ka4u_defect("the source table's group is not its condition id's")
  o <- order(x$dataset_id, method = "radix")
  out <- data.frame(task = seq_along(o), chunk = seq_along(o), row_id = paste0(x$dataset_id[o], s$suffix), kind = "units", purpose = s$purpose, x[o, KR2$id_fields], n_tp = x$n_tp[o], beta_own = x$beta_own[o],
                    group = group[o], level = level[o], event = event[o], seeds = s$seeds, twin = ifelse(twin[o], "yes", "no"), arms = paste(sort(s$arms, method = "radix"), collapse = ";"), stringsAsFactors = FALSE)
  rownames(out) <- NULL
  # the counts of the frame
  is <- function(what, have, want) if (!identical(as.integer(have), as.integer(want))) ka4u_defect(sprintf("%s: %d, the frame has %d", what, as.integer(have), as.integer(want)), "S-A4-2")
  is("data sets", nrow(out), s$n_datasets)
  is("data sets of the hinge twin", sum(out$twin == "yes"), s$n_twin)
  is("base seeds", length(unique(out$base_seed)), s$n_bases)
  is("(data set, arm) rows", nrow(out) * length(s$arms), s$n_rows)
  cells <- expand.grid(level = s$levels, event = s$events, stringsAsFactors = FALSE)
  if (s$n_twin > 0L) cells <- rbind(cells, data.frame(level = s$twin, event = "no", stringsAsFactors = FALSE))
  for (i in seq_len(nrow(cells))) {
    k <- out$level == cells$level[i] & out$event == cells$event[i]
    is(sprintf("data sets of level %s, event %s", cells$level[i], cells$event[i]), sum(k), s$n_per_cell)
    is(sprintf("base seeds of level %s, event %s", cells$level[i], cells$event[i]), length(unique(out$base_seed[k])), s$n_bases_per_cell)
  }
  is("data sets outside the frame's cells", sum(!(paste(out$level, out$event) %in% paste(cells$level, cells$event))), 0L)
  out
}
ka4u_make_tasks <- function(root, stagec) {
  if (!(KL2A4CU$seeds %in% KL2A4CU$seeds_allowed)) ka4u_fail(sprintf("refused: seeds %s is not allowed by the settings of this stage", KL2A4CU$seeds))
  tabs <- file.path(root, "tables")
  out <- file.path(tabs, KL2A4CU$units_table); mf <- file.path(tabs, KL2A4CU$units_manifest)
  if (file.exists(out) || file.exists(mf)) ka4u_fail("refused: the units table or its manifest exists already (never overwritten)")
  sroot <- if (KL2A4CU$seeds == "old") stagec else root
  src <- file.path(sroot, "tables", KL2A4CU$source_table); sm <- file.path(sroot, "tables", KL2A4CU$source_manifest)
  if (!file.exists(src) || !file.exists(sm)) ka4u_fail(paste("the source table or its manifest is missing:", src))
  m <- ka4u_read_plain(sm)
  k <- which(m$role == "output" & basename(m$file) == KL2A4CU$source_table)
  if (length(k) != 1L) ka4u_fail(sprintf("%s is not one output of %s", KL2A4CU$source_table, KL2A4CU$source_manifest))
  src_sha <- kn_run2_sha256(src)
  if (!identical(src_sha, m$sha256[k])) ka4u_fail(sprintf("%s differs from its manifest", KL2A4CU$source_table))
  u <- kl2c_units_table(ka4u_read_task_table(src))
  kn_run2_write_tsv(u, out)
  rel <- function(f) file.path("results_hpc", "l2d", basename(sroot), "tables", basename(f))
  man <- data.frame(role = c("output", "input", "input", "provisional", "tasks"), file = c(file.path("tables", basename(out)), rel(src), rel(sm), "no", as.character(nrow(u))),
                    sha256 = c(kn_run2_sha256(out), src_sha, kn_run2_sha256(sm), "NA", "NA"), stringsAsFactors = FALSE)   # `tasks`: the number of task rows, so that no script parses the table
  kn_run2_write_tsv(man, mf)
  cat(sprintf("units table %s: %d data sets, %d of the hinge twin, %d base seeds, %d (data set, arm) rows; source %s sha256 %s\n",
              basename(out), nrow(u), sum(u$twin == "yes"), length(unique(u$base_seed)), sum(lengths(strsplit(u$arms, ";", fixed = TRUE))), KL2A4CU$source_table, src_sha))
  invisible(u)
}
# One row of the units table: the record and its run record. `n_prot`: files of the protocol checked (recorded).
kl2c_run_row <- function(row, root, stagec, tag, code_hash, n_prot, table_name, task_no) {
  if (row$kind != "units" || row$purpose != KL2A4CU$purpose) ka4u_fail(sprintf("row %s is not a units row of this stage", row$row_id))
  out <- ka4u_units_file(root, tag, row$rate_id, row$row_id)
  if (!startsWith(kl1f_norm(dirname(out)), paste0(kl1f_norm(root), "/a4_units_", tag, "/"))) ka4u_fail(paste0("the unit record lies outside KN_L2D_A4_OUT/a4_units_", tag, ": ", out))
  if (startsWith(kl1f_norm(out), paste0(kl1f_norm(stagec), "/"))) ka4u_fail("refused: a write below stage C's folder")
  kn_run2_assert_guard()
  res <- ka4u_read_dataset(row, root, stagec)
  row_md5 <- digest::digest(paste(unlist(row[setdiff(names(row), "task")]), collapse = "|"), algo = "md5", serialize = FALSE)
  cmp <- c(code_hash = code_hash, row_md5 = row_md5, stats::setNames(res$inputs, paste0("input_sha256:", names(res$inputs))))
  info <- rbind(kn_run2_info(row_id = row$row_id, task = task_no, table = table_name, kind = row$kind, purpose = row$purpose, memory_tier = kn_run2_memory_tier(),
                             node = Sys.info()[["nodename"]], R = R.version.string, started = format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z"), slurm_job = Sys.getenv("SLURM_JOB_ID"), protocol_files_checked = n_prot),
                data.frame(item = paste0("cmp:", names(cmp)), value = kn_run2_clean(cmp), stringsAsFactors = FALSE))
  if (kn_run2_begin(out, info) == "exists") { cat(sprintf("EXISTS, not rerun (record verifies): %s\n", row$row_id)); return(invisible(0L)) }
  t0 <- proc.time()[["elapsed"]]
  rec <- list(format = KA4U$format, unit_id = row$row_id, dataset_id = row$dataset_id, rate_id = row$rate_id, records = res$records, inputs = res$inputs, code_hash = code_hash, version = KL2A4CU$version)
  kn_run2_atomic_rds(rec, out)
  secs <- proc.time()[["elapsed"]] - t0
  kn_run2_complete(out, kn_run2_info(status = "ok", message = "", seconds = sprintf("%.3f", secs), peak_memory_mb = sprintf("%.1f", kn_run2_peak_memory_mb()), result_sha256 = kn_run2_sha256(out)))
  cat(sprintf("%s: ok in %.1f s (%d arm record(s))\n", row$row_id, secs, length(res$records)))
  invisible(0L)
}
# The two folders of a run, checked: the write root is a label of this study below results_hpc/l2d/, stage C's folder is stage C's label and is never written.
kl2c_roots <- function(study, root) {
  base <- file.path(kl1f_norm(study), "results_hpc", "l2d")
  if (!nzchar(root) || !startsWith(kl1f_norm(root), paste0(base, "/")) || !ka4u_label_ok(basename(sub("/+$", "", root)), KL2A4CU$label_re))
    ka4u_fail(paste("the label folder must lie below <study>/results_hpc/l2d/ and end in a label", KL2A4CU$label_word))   # L2D-A4c fix1
  stagec <- Sys.getenv("KN_L2D_CPL_ROOT", file.path(base, KL2A4CU$data_label))
  if (!startsWith(kl1f_norm(stagec), paste0(base, "/")) || !identical(basename(sub("/+$", "", stagec)), KL2A4CU$data_label))
    ka4u_fail(sprintf("KN_L2D_CPL_ROOT must lie below <study>/results_hpc/l2d/ and end in %s (stage C's folder, read only)", KL2A4CU$data_label))
  if (identical(kl1f_norm(root), kl1f_norm(stagec)) || startsWith(kl1f_norm(root), paste0(kl1f_norm(stagec), "/"))) ka4u_fail("refused: a write below stage C's folder")
  list(root = root, stagec = stagec)
}
# L2D-A4c change (end)

ka4u_units_main <- function(argv = commandArgs(trailingOnly = TRUE)) {
  study <- Sys.getenv("KN_STUDY")
  if (identical(argv, "--code-hash")) { cat(ka4u_code_hash(study, "units"), "\n", sep = ""); return(invisible(0L)) }
  if (nzchar(Sys.getenv("KN_SUPERSEDE")) || any(argv %in% c("--supersede", "--force"))) ka4u_fail("refused: KN_SUPERSEDE / --supersede is not an option here: a label is never overwritten")
  make <- length(argv) == 3L && identical(argv[1:2], c("make-tasks", "--l2d-root"))
  if (!make && length(argv) != 2L) ka4u_fail("usage: kn_l2d_a4c_units_Ver2.R make-tasks --l2d-root DIR | TABLE TASK | --code-hash")   # L2D-A4c fix1
  abs_of <- function(p) if (grepl("^/", p)) p else file.path(study, p)
  kn_guard_install(sealed = file.path(study, "isolation", "SEALED.tsv"), allowed = KN_ALLOWED, strict = TRUE)
  kn_split_guard_start()                                                     # the LAST setup step
  if (!isTRUE(kn_split_guard_active())) ka4u_fail("the split guard is not active after the setup")
  if (make) {
    at <- kl2c_roots(study, abs_of(argv[3L]))   # L2D-A4c change (begin)
    ka4u_make_tasks(at$root, at$stagec)   # L2D-A4c change (end)
    return(invisible(0L))
  }
  table_file <- abs_of(argv[1L])
  task_no <- suppressWarnings(as.integer(argv[2L]))
  if (is.na(task_no)) ka4u_fail("TASK must be an integer")
  at <- kl2c_roots(study, Sys.getenv("KN_L2D_A4_OUT", ""))   # L2D-A4c change
  root <- at$root   # L2D-A4c change
  tag <- Sys.getenv("KN_L2D_A4_UNITS_TAG", "")
  if (!ka4u_tag_ok(tag)) ka4u_fail("KN_L2D_A4_UNITS_TAG must be set to u followed by digits")
  prot <- Sys.getenv("KN_L2D_A4_PROTOCOL", "")
  if (!grepl("^protocol_sha256_a4u_u[0-9]+\\.txt$", prot)) ka4u_fail("KN_L2D_A4_PROTOCOL must name protocol_sha256_a4u_<tag>.txt")
  n_prot <- ka4u_protocol_check(file.path(root, prot), study, "units")
  code_hash <- ka4u_code_hash(study, "units")
  want <- Sys.getenv("KN_CODE_HASH", "")
  if (nzchar(want) && !identical(want, code_hash)) ka4u_fail(sprintf("the task's code hash %s differs from the array's %s", code_hash, want))
  tab <- ka4u_read_task_table(table_file)
  row <- tab[tab$task == task_no, , drop = FALSE]
  if (nrow(row) != 1L) ka4u_fail(sprintf("task %d is not exactly one development row of %s", task_no, basename(table_file)))
  kl2c_run_row(row, root, at$stagec, tag, code_hash, n_prot, basename(table_file), task_no)   # L2D-A4c change
}

local({
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  if (!is.na(this) && identical(basename(this), "kn_l2d_a4c_units_Ver2.R")) {   # L2D-A4c fix1
    Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
    source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) kn_guard first
    suppressPackageStartupMessages(library(digest))                                   # (2) packages and sources
    if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
    for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_measures.R", "kn_forecast_measures.R", "kn_e4_lib.R", "kn_e2_lib.R", "kn_l2d_a4_units_lib_Ver2.R", "kn_l2d_a4c_units_settings_Ver2.R"))   # L2D-A4c fix1
      source(file.path(Sys.getenv("KN_STUDY"), "R", f))
    st <- tryCatch(ka4u_units_main(), error = function(e) e)                           # (3) the split guard starts inside, as the last setup step
    if (inherits(st, "error")) {
      code <- if (inherits(st, c("kn_sealed_split_read", "kn_sealed_read", "kn_outside_allowed_read"))) KR2$exit_guard else if (!is.null(st$exit)) st$exit else 1L
      message("kn_l2d_a4c_units: ", if (code == KR2$exit_guard) "GUARD REFUSAL (stop rule of PLAN 13): " else "", conditionMessage(st))   # L2D-A4c change
      quit(status = code)
    }
    quit(status = st)
  }
})
