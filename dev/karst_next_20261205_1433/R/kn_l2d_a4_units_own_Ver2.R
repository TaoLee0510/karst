# L2D-A4s fix1: Ver2 of R/kn_l2d_a4_units_own.R (sha256 84593c31db91ae68701ef5d56c1dbfce227a5bbb679bcf05158af52fe8b3e085), which is unchanged; fix round after the audit log/L2D_A4_1.3b.md (finding 2: the stored scores of U2 and
# of the replacement default are those in stage 4's unit records). Changed lines are marked `L2D-A4s fix1`.
# kn_l2d_a4_units_own_Ver2.R -- the unit step of stage 1 of amendment 4 (line L2d) on the study's own landscapes: the units table and one task per data set, both arms (step 1.2 part b, L2D_A4_1.2b).
# It holds the guarded readers of the step (copied and changed from R/kn_l2d_s6_fc_lib.R, sha256 1e3e47a6c33fa2d12e263fd728bc37fdd9c3badaa4e708eb501137de86f9d911; step 2.1 takes them into its copy).
# The task part is a MARKED COPY of R/kn_l2d_s6_fc_units_Ver4.R (sha256 7d6ab538776af669bd29332cfb026ea4706cff7bdde24dea7906ffa2f2ecfd2d; kl2f_units_main and its setup block), changed for the members of
# amendment 4 (K0 or F-L2d-U0, U1 to U4b, both alfak builds, N, T, "no change") and for the check `map_outside_Rd`, which opens the fit records.
#   Rscript R/kn_l2d_a4_units_own_Ver2.R make-tasks --l2d-root DIR          writes <DIR>/tables/tasks_l2d_a4o_units.tsv and its manifest from part a's forecast tables
#   Rscript R/kn_l2d_a4_units_own_Ver2.R TABLE TASK [--stored-units DIR]   one row of the units table (hpc/l2d_a4_units_array_task_Ver2.sh); DIR: stage 4's unit records of record (default <stage 4's folder>/fc_units_u3; never fc_units/)
#   Rscript R/kn_l2d_a4_units_own_Ver2.R --code-hash                       the code hash of the unit step
# Environment of a task: KN_L2D_A4_OUT = <study>/results_hpc/l2d/l2d_a4own_<date> (the new label folder; the unit record is written under <root>/a4_units_<KN_L2D_A4_UNITS_TAG>/ only), KN_L2D_S4_ROOT = stage 4's folder
# (read only; default <study>/results_hpc/l2d/l2d_s4_20261219), KN_RUN2_OUT = package E's run2 folder (read only), KN_L2D_A4_PROTOCOL = the protocol file of the submission (relative to <root>), KN_CODE_HASH, KN_SUPERSEDE (refused).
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
  if (!ref_done) ka4u_fail(paste0("the target record is missing and the true-landscape run has not completed: ", f), KR2$exit_input_missing, "kn_run2_input_missing")
  rr <- kn_run2_read_record(paste0(ref_file, ".run.tsv"))
  if (identical(kn_run2_record_value(rr, "status"), "ok")) ka4u_fail(paste0("the true-landscape run completed ok but its target record is missing: ", f), 1L)
  list(target = NULL, no_target = paste("no target record:", kn_run2_record_value(rr, "message")), sha = paste0("none; reference ", kn_run2_sha256(ref_file)))
}
# The stored score units of a record (read, compared, never used), or NULL: <root>/scores/<method>/<rate_id>/<forecast id>__score.rds.
ka4u_read_stored <- function(root, method, rate_id, fc_id) {
  kn_run2_assert_guard()
  f <- file.path(root, "scores", method, rate_id, paste0(fc_id, "__score.rds"))
  if (!file.exists(f)) return(list(units = NULL, sha = NA_character_))
  list(units = readRDS(f)$units, sha = kn_run2_sha256(f))
}

# L2D-A4s fix1 (begin; finding 2): the stored scores of U2 and of the replacement F-L2d-U0 lie in stage 4's unit records (S4 9.6): <dir>/<rate_id>/<data set>__l2d_s4_fc_units.rds with its run record. NULL where the record is
# absent or not completed (the scorer then finds fewer compared than planned); a completed record that differs from its run record is a defect. list(records, sha).
ka4u_read_stored_units <- function(dir, rate_id, dataset_id) {
  kn_run2_assert_guard()
  f <- file.path(dir, rate_id, paste0(dataset_id, "__l2d_s4_fc_units.rds")); rf <- paste0(f, ".run.tsv")
  if (!file.exists(f) || !file.exists(rf)) return(list(records = NULL, sha = NA_character_))
  run <- kn_run2_read_record(rf)
  if (!identical(ka4u_rv(run, "status"), "ok")) return(list(records = NULL, sha = NA_character_))
  sha <- kn_run2_sha256(f)
  if (!identical(sha, ka4u_rv(run, "result_sha256"))) ka4u_defect(sprintf("the stored unit record %s differs from its run record's sha256", basename(f)))
  r <- readRDS(f)
  if (!identical(as.character(r$dataset_id), dataset_id)) ka4u_defect(sprintf("the stored unit record %s holds another data set", basename(f)))
  list(records = r$records, sha = sha)
}
# The stored units of one arm in such records: U2 is the member F-L2d-U2; the replacement default is the member `default` where its source is F-L2d-U0.
ka4u_stored_of <- function(records, arm) {
  out <- list()
  k <- which(vapply(records, function(z) identical(as.character(z$arm), arm), NA))
  if (length(k) != 1L) return(out)
  m <- records[[k]]$members
  u2 <- m[m$member == "F-L2d-U2", , drop = FALSE]; if (nrow(u2)) out$U2 <- u2
  u0 <- m[m$member == "default" & m$source_member %in% KA4U$replacement, , drop = FALSE]; if (nrow(u0)) out$U0r <- u0
  out
}
# `never fc_units/` (the first run of stage 4)
ka4u_stored_dir_ok <- function(dir, base) startsWith(kl1f_norm(dir), paste0(base, "/")) && !identical(basename(sub("/+$", "", dir)), "fc_units")
# L2D-A4s fix1 (end)

# ---- the records of one data set (guarded readers) --------------------------------------------------------------------------------------------

# `row`: a row of the units table. `root`: the new label folder (the forms and the alfak rows made again); `run2_root`: package E's (read only); `root4`: stage 4's (read only); `units4`: the folder of stage 4's unit records of record. list(records, inputs).
ka4u_read_dataset <- function(row, root, run2_root, root4, units4 = file.path(root4, "fc_units_u3")) {   # L2D-A4s fix1
  d <- as.character(row$dataset_id); rate <- as.character(row$rate_id)
  id <- data.frame(dataset_id = d, base_id = as.character(row$base_seed), landscape_set = "own", group = as.character(row$group), level = NA_character_, rate_id = rate, seeds = "old",
                   generator = as.character(row$generator), design_id = as.character(row$design_id), condition_id = as.character(row$condition_id),
                   event = if (row$group %in% KA4U$event_groups) "yes" else "no", twin = "no", beta_own = as.numeric(row$beta_own), stringsAsFactors = FALSE)
  arms <- strsplit(as.character(row$arms), ";", fixed = TRUE)[[1L]]
  if (!length(arms) || !all(arms %in% ka4u_arms_of(rate))) ka4u_defect(sprintf("%s: the units table plans an arm that rate %s does not have, or none", d, rate))
  tg <- ka4u_read_target(run2_root, rate, d)
  inputs <- character(0); put <- function(k, v) if (length(v) == 1L && !is.na(v)) inputs[[k]] <<- v
  put("target", tg$sha)
  s4 <- ka4u_read_stored_units(units4, rate, d)                             # L2D-A4s fix1
  put("stored_units_s4", s4$sha)                                            # L2D-A4s fix1
  recs <- list()
  for (a in arms) {
    where <- list(K0 = run2_root, U0r = root4, U1 = root, U2 = root4, U3 = root, U4a = root, U4b = root, Am = run2_root, Ad = run2_root, N = run2_root, T = run2_root)
    fit_where <- list(default = run2_root, U1 = root, U2 = root4, U3 = root, U4a = root, U4b = root, Am = run2_root, Ad = run2_root)
    for (s in names(KA4U$alfak)) {
      col <- paste0(tolower(s), "_from_", a); v <- as.character(row[[col]])
      if (length(v) != 1L || !(v %in% KA4U$from_values)) ka4u_defect(sprintf("%s: the units table names no source for %s in arm %s", d, s, a))
      if (v != "run2") where[[s]] <- root
      if (v == "new_label") fit_where[[s]] <- root
    }
    places <- ka4u_places(a, rate)
    info <- lapply(stats::setNames(KA4U$slots, KA4U$slots), function(s) ka4u_info(where[[s]], places[[s]][["method"]], rate, ka4u_fc_id(d, a, rate, s)))
    fits <- lapply(stats::setNames(names(fit_where), names(fit_where)), function(s) { f <- ka4u_fit_of(d, a, rate, s); ka4u_fit_info(fit_where[[s]], f$method, rate, f$id) })
    facts <- lapply(fits, ka4u_fit_facts)
    # L2D-A4s fix1 (begin; findings 1, 2): package E's score records for K0, Am, Ad, N, T (only for records that are package E's); stage 4's unit records for U2 and the replacement default
    stored <- ka4u_stored_of(s4$records, a)
    due <- KA4U$stored_members
    for (s in c("K0", "Am", "Ad", "N", "T")) {
      if (s %in% names(KA4U$alfak) && as.character(row[[paste0(tolower(s), "_from_", a)]]) != "run2") { due <- setdiff(due, s); next }   # a record made anew has no stored score
      if (!kl1f_done(info[[s]])) next
      x <- ka4u_read_stored(where[[s]], places[[s]][["method"]], rate, info[[s]]$forecast_id)
      if (!is.null(x$units)) stored[[s]] <- x$units
      put(paste0("score:", s, ":", a), x$sha)
    }
    # L2D-A4s fix1 (end)
    for (s in KA4U$slots) put(paste0("record:", s, ":", a), info[[s]]$sha_now)
    for (s in names(fits)) put(paste0("fit:", s, ":", a), fits[[s]]$sha_now)
    recs[[a]] <- ka4u_record(id, a, info, fits, facts, tg$target, tg$no_target, stored, due)   # L2D-A4s fix1
  }
  list(records = unname(recs), inputs = inputs)
}

# ---- the files of the step, the protocol, the task --------------------------------------------------------------------------

ka4u_code_files <- function(mode = "units") {
  common <- c("R/kn_l2d_a4_units_lib_Ver2.R", "R/kn_l1e_fc_lib.R", "R/kn_run2_lib.R", "R/kn_measures.R", "R/kn_forecast_measures.R", "R/kn_e4_lib.R", "R/kn_e2_lib.R", "R/kn_split_guard.R", "R/kn_guard.R", "R/kn_boot_guard.R")
  switch(mode,
         units = c("R/kn_l2d_a4_units_own_Ver2.R", common),                                                                      # L2D-A4s fix1
         score = c("R/kn_l2d_a4_score_Ver2.R", "R/kn_l2d_a4_score_lib_Ver2.R", "R/kn_l2d_a4_units_own_Ver2.R", common),            # L2D-A4s fix1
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

KA4U_TABLES <- list(units = "tasks_l2d_a4o_units.tsv", manifest = "tasks_l2d_a4o_units_manifest.tsv",
                    fc_first = "tasks_l2d_a4o_fc_first.tsv", fc_rest = "tasks_l2d_a4o_fc_rest.tsv", fc_manifest = "tasks_l2d_a4o_fc_manifest.tsv",
                    alfak = c(`alfak-dev` = "tasks_l2d_a4o_fc_alfak_dev.tsv", `alfak-main` = "tasks_l2d_a4o_fc_alfak_main.tsv"))

# make-tasks: part a's two form tables give the (data set, arm) rows; part a's forecast manifest says which alfak tables exist (none: every alfak row is package E's).
ka4u_make_tasks <- function(l2d, expected = KA4U$expected) {
  label <- basename(sub("/+$", "", l2d))
  if (!ka4u_label_ok(label)) ka4u_fail(sprintf("refused: %s is not a label folder of stage 1 (l2d_a4own_<date>)", l2d))
  tabs <- file.path(l2d, "tables")
  out <- file.path(tabs, KA4U_TABLES$units); mf <- file.path(tabs, KA4U_TABLES$manifest)
  if (file.exists(out) || file.exists(mf)) ka4u_fail("refused: the units table or its manifest exists already (never overwritten)")
  fm <- ka4u_read_plain(file.path(tabs, KA4U_TABLES$fc_manifest))
  outputs <- fm[fm$role == "output", , drop = FALSE]
  take <- function(name) {
    f <- file.path(tabs, name)
    k <- which(basename(outputs$file) == name)
    if (length(k) != 1L) ka4u_fail(sprintf("%s is not one output of the forecast manifest", name))
    if (!identical(kn_run2_sha256(f), outputs$sha256[k])) ka4u_fail(sprintf("%s differs from the forecast manifest", name))
    ka4u_read_task_table(f)
  }
  fc <- rbind(take(KA4U_TABLES$fc_first), take(KA4U_TABLES$fc_rest))
  alfak <- list(); used <- c(KA4U_TABLES$fc_first, KA4U_TABLES$fc_rest)
  for (m in names(KA4U_TABLES$alfak)) if (KA4U_TABLES$alfak[[m]] %in% basename(outputs$file)) { alfak[[m]] <- take(KA4U_TABLES$alfak[[m]]); used <- c(used, KA4U_TABLES$alfak[[m]]) }
  u <- ka4u_units_table(fc, alfak, expected)
  kn_run2_write_tsv(u, out)
  files <- c(out, file.path(tabs, used), file.path(tabs, KA4U_TABLES$fc_manifest))
  m <- data.frame(role = c("output", rep("input", length(files) - 1L)), file = file.path("tables", basename(files)), sha256 = vapply(files, kn_run2_sha256, ""), stringsAsFactors = FALSE)
  rownames(m) <- NULL
  extra <- data.frame(role = c("provisional", "tasks"), file = c("no", as.character(nrow(u))), sha256 = "NA", stringsAsFactors = FALSE)   # `tasks`: the number of task rows, so that no script parses the table
  kn_run2_write_tsv(rbind(m, extra), mf)
  cat(sprintf("units table %s: %d data sets, %d (data set, arm) rows; alfak forecast tables used: %s\n", basename(out), nrow(u), sum(lengths(strsplit(u$arms, ";", fixed = TRUE))), paste(names(alfak), collapse = ", ")))
  invisible(u)
}

ka4u_units_main <- function(argv = commandArgs(trailingOnly = TRUE)) {
  study <- Sys.getenv("KN_STUDY")
  if (identical(argv, "--code-hash")) { cat(ka4u_code_hash(study, "units"), "\n", sep = ""); return(invisible(0L)) }
  if (nzchar(Sys.getenv("KN_SUPERSEDE")) || any(argv %in% c("--supersede", "--force"))) ka4u_fail("refused: KN_SUPERSEDE / --supersede is not an option here: a label is never overwritten")
  make <- length(argv) == 3L && identical(argv[1:2], c("make-tasks", "--l2d-root"))
  stored_units <- NULL                                                      # L2D-A4s fix1
  if (!make && length(argv) == 4L && argv[3L] == "--stored-units") { stored_units <- argv[4L]; argv <- argv[1:2] }   # L2D-A4s fix1
  if (!make && length(argv) != 2L) ka4u_fail("usage: kn_l2d_a4_units_own_Ver2.R make-tasks --l2d-root DIR | TABLE TASK [--stored-units DIR] | --code-hash")
  abs_of <- function(p) if (grepl("^/", p)) p else file.path(study, p)
  kn_guard_install(sealed = file.path(study, "isolation", "SEALED.tsv"), allowed = KN_ALLOWED, strict = TRUE)
  kn_split_guard_start()                                                     # the LAST setup step
  if (!isTRUE(kn_split_guard_active())) ka4u_fail("the split guard is not active after the setup")
  if (make) {
    small <- identical(Sys.getenv("KN_L2D_TEST"), "1") && identical(Sys.getenv("KN_L2D_TEST_SMALL"), "1")
    ka4u_make_tasks(abs_of(argv[3L]), if (small) NULL else KA4U$expected)
    return(invisible(0L))
  }
  table_file <- abs_of(argv[1L])
  task_no <- suppressWarnings(as.integer(argv[2L]))
  if (is.na(task_no)) ka4u_fail("TASK must be an integer")
  base <- file.path(kl1f_norm(study), "results_hpc", "l2d")
  run2_root <- Sys.getenv("KN_RUN2_OUT", file.path(KN_OUT, "run2"))
  root <- Sys.getenv("KN_L2D_A4_OUT", "")
  if (!nzchar(root) || !startsWith(kl1f_norm(root), paste0(base, "/")) || !ka4u_label_ok(basename(sub("/+$", "", root))))
    ka4u_fail("KN_L2D_A4_OUT must be set, lie below <study>/results_hpc/l2d/ and end in a label l2d_a4own_<date>")
  if (startsWith(kl1f_norm(root), paste0(kl1f_norm(run2_root), "/"))) ka4u_fail("KN_L2D_A4_OUT must not lie below KN_RUN2_OUT")
  root4 <- Sys.getenv("KN_L2D_S4_ROOT", file.path(base, KA4U$s4_label))
  if (!startsWith(kl1f_norm(root4), paste0(base, "/")) || !grepl(KA4U$s4_label_re, basename(sub("/+$", "", root4))))
    ka4u_fail("KN_L2D_S4_ROOT must lie below <study>/results_hpc/l2d/ and end in a label l2d_s4_<...> (stage 4's folder, read only)")
  units4 <- if (is.null(stored_units)) file.path(root4, "fc_units_u3") else abs_of(stored_units)   # L2D-A4s fix1
  if (!ka4u_stored_dir_ok(units4, base)) ka4u_fail("the folder of the stored unit records must lie below <study>/results_hpc/l2d/ and is never fc_units/ (the first run)")   # L2D-A4s fix1
  if (!dir.exists(units4)) ka4u_fail(paste("the folder of the stored unit records does not exist:", units4))   # L2D-A4s fix1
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
  if (row$kind != "units" || row$purpose != KA4U$purpose) ka4u_fail(sprintf("row %s is not a units row of amendment 4", row$row_id))
  out <- ka4u_units_file(root, tag, row$rate_id, row$row_id)
  if (!startsWith(kl1f_norm(dirname(out)), paste0(kl1f_norm(root), "/a4_units_", tag, "/"))) ka4u_fail(paste0("the unit record lies outside KN_L2D_A4_OUT/a4_units_", tag, ": ", out))
  kn_run2_assert_guard()
  res <- ka4u_read_dataset(row, root, run2_root, root4, units4)   # L2D-A4s fix1
  row_md5 <- digest::digest(paste(unlist(row[setdiff(names(row), "task")]), collapse = "|"), algo = "md5", serialize = FALSE)
  cmp <- c(code_hash = code_hash, row_md5 = row_md5, stats::setNames(res$inputs, paste0("input_sha256:", names(res$inputs))))
  info <- rbind(kn_run2_info(row_id = row$row_id, task = task_no, table = basename(table_file), kind = row$kind, purpose = row$purpose, memory_tier = kn_run2_memory_tier(),
                             node = Sys.info()[["nodename"]], R = R.version.string, started = format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z"), slurm_job = Sys.getenv("SLURM_JOB_ID"), protocol_files_checked = n_prot),
                data.frame(item = paste0("cmp:", names(cmp)), value = kn_run2_clean(cmp), stringsAsFactors = FALSE))
  if (kn_run2_begin(out, info) == "exists") { cat(sprintf("EXISTS, not rerun (record verifies): %s\n", row$row_id)); return(invisible(0L)) }
  t0 <- proc.time()[["elapsed"]]
  rec <- list(format = KA4U$format, unit_id = row$row_id, dataset_id = row$dataset_id, rate_id = row$rate_id, records = res$records, inputs = res$inputs, code_hash = code_hash, version = KA4U$version)
  kn_run2_atomic_rds(rec, out)
  secs <- proc.time()[["elapsed"]] - t0
  kn_run2_complete(out, kn_run2_info(status = "ok", message = "", seconds = sprintf("%.3f", secs), peak_memory_mb = sprintf("%.1f", kn_run2_peak_memory_mb()), result_sha256 = kn_run2_sha256(out)))
  cat(sprintf("%s: ok in %.1f s (%d arm record(s))\n", row$row_id, secs, length(res$records)))
  invisible(0L)
}

local({
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  if (!is.na(this) && identical(basename(this), "kn_l2d_a4_units_own_Ver2.R")) {
    Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
    source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) kn_guard first
    suppressPackageStartupMessages(library(digest))                                   # (2) packages and sources
    if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
    for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_measures.R", "kn_forecast_measures.R", "kn_e4_lib.R", "kn_e2_lib.R", "kn_l2d_a4_units_lib_Ver2.R"))   # L2D-A4s fix1
      source(file.path(Sys.getenv("KN_STUDY"), "R", f))
    st <- tryCatch(ka4u_units_main(), error = function(e) e)                           # (3) the split guard starts inside, as the last setup step
    if (inherits(st, "error")) {
      code <- if (inherits(st, c("kn_sealed_split_read", "kn_sealed_read", "kn_outside_allowed_read"))) KR2$exit_guard else if (!is.null(st$exit)) st$exit else 1L
      message("kn_l2d_a4_units_own_Ver2: ", if (code == KR2$exit_guard) "GUARD REFUSAL (stop rule of PLAN 13): " else "", conditionMessage(st))
      quit(status = code)
    }
    quit(status = st)
  }
})
