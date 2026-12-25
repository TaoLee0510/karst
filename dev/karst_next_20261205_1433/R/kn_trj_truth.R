# kn_trj_truth.R -- the truth step of line TRJ (PLAN_TRJ_AMENDMENT_1 A2; design/DT_TRJ.md rev. 1, 3.2, 5.2, 7.1, 9.2, 15 O15 and O18; step 2.2).
#
#   Rscript R/kn_trj_truth.R TABLE TASK
#     TABLE  tasks_trj_truth.tsv of R/kn_trj_make_tasks.R (one row per population; its dsA, dsB and ds8 are the columns ds_t2, ds_s4, ds_s8)
#     TASK   its `task` number
#
# One task per population. It reads dsA (T2-i2-d2), dsB (S4-d2), ds8 (S8-d2) and the population, and nothing else. No fit, no forecast. It writes, all in
# <KN_TRJ_OUT>/truths/trj/<rate_id>/ (KN_TRJ_OUT = <KN_RUN2_OUT>/trj/<label>, as R/kn_trj_task.R):
#   <dsB>__trj_truth.rds             the run record of the task: status, the identity checks (R2 a, b, c, e and R5), the R5 summary, code hash (result of the run protocol)
#   <dsB>__trjr5.rds                 item R5 in full: the 640-cell and 220-cell draw of every tp day rebuilt from the stored true population (N 5.2), the stored
#                                    draws they were compared with, the collation locale, and (only when R5 failed) the same check with the C-locale name order
#   <dsB>__trjtruth_B.rds, _C.rds    the TRJ truth objects of case B and case C (N 7.1): kn_run2_truth_object on the case's two-column view
#   <dsB>__trjnodes_B.tsv, _C.tsv    their node labels (one column `karyotype`, sorted): what a TRJ fit task reads to predict
# The three truth-object files are written only when every identity check holds (R2, R5): "A failure of any part for any population is stop S-T2 ... No draw of
# that population is used" (N 5.2). A failed check gives status `defect` in the record (completed, so the checks can be read), then the task exits 1. A data set
# without counts (a training day has no cells) gives status `error` as in package E's truth step: no truth object, the checks that can run are recorded.
#
# How the draws are rebuilt (N 5.2, F16) and what R5 needs (O18). The writer of the data sets (R/kn_dataset_task.R lines 54-75) draws, for a day, 640 cells with
#   kn_set_seed("obs|<population_id>|<day>|640"); rmultinom(1, 640, p / sum(p))     (p = the stored snapshot, in its stored order; names of p; positive entries; ordered by name)
# and the 220 cells as a subsample of that draw under kn_set_seed("obs_sub|<population_id>|<day>|220"): sample(rep(names(draw640), draw640), 220). kn_set_seed
# (landscape/code/sim/landscape/kn_landscape.R, loaded by R/kn_task_common.R) calls RNGkind("Mersenne-Twister", "Inversion", "Rejection") and then
# set.seed(kn_seed(key)); kn_seed(key) = the first 8 hex digits of SHA-256 of "karst_next|<key>", modulo 2^31 - 1. So the stream does not depend on the session's
# RNG kind or on the R version (the sample kind is pinned). What it does depend on is the ORDER of the names of the 640-cell draw (it fixes which cell the subsample
# takes), and that order is `order(names(x))` in the session's collation locale: with karyotype labels such as "1.10.2" and "1.1.5" the locale decides. The step runs
# in package E's image with the writer's own function, so the locale is the writer's; R5 decides. The R5 file records Sys.getlocale("LC_COLLATE").
#
# Setup order of rule 1 (PLAN_Ver5 5): R/kn_task_common.R installs kn_guard first and loads the simulators; then the sources; kn_split_guard_start(<task table>) is the
# LAST setup step; kn_split_guard_active() is checked after the setup and before every read. No read in another process. File names begin with their own id.
# Environment: KN_RUN2_OUT, KN_TRJ_OUT, KN_RUN2_DATASETS, KN_RUN2_POPULATIONS, RVSIM_LIB (the simulator library), KN_CODE_HASH, KN_SUPERSEDE=1 is refused.
# Exit codes as R/kn_run2_task.R. A test sets KTRJ_TRUTH_LIB_ONLY <- TRUE before sourcing this file: only the functions are defined then.

.ktrj_lib_only <- exists("KTRJ_TRUTH_LIB_ONLY") && isTRUE(get("KTRJ_TRUTH_LIB_ONLY"))
if (!.ktrj_lib_only) {
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
  source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_task_common.R"))                # (1) kn_guard, simulators, kn_guard again
  source(file.path(KN_STUDY, "R", "kn_split_guard.R"))                               # (2) sources (no package is loaded here)
  source(file.path(KN_STUDY, "R", "kn_run2_lib.R"))
  source(file.path(KN_STUDY, "R", "kn_measures.R"))
  source(file.path(KN_STUDY, "R", "kn_forecast_measures.R"))
  source(file.path(KN_STUDY, "R", "kn_run2_truth_lib.R"))
  source(file.path(KN_STUDY, "R", "kn_trj_lib.R"))
}

# ---- pure functions (no file is read; the data sets and the population come in as objects) -----------------------------------------------------------

KTRJT <- list(version = "TRJ truth step Ver1", r5_name = "trjr5")
ktrj_r5_file <- function(root, rate_id, ds_b) file.path(root, "truths", "trj", rate_id, paste0(ds_b, "__", KTRJT$r5_name, ".rds"))
ktrj_truth_dir <- function(root, rate_id) dirname(ktrj_truth_file(root, rate_id, "x", "B"))

# The flags R2 e compares: first_invalid_day, scored_fit, scored_forecast, the training days and whether each has cells.
.ktrj_flags <- function(d) {
  st <- d$status
  has <- if (is.null(st) || !length(d$days)) rep(NA, length(d$days)) else st$status[match(d$days, st$day)] == "ok"
  list(first_invalid_day = d$first_invalid_day, scored_fit = d$scored_fit, scored_forecast = d$scored_forecast, train_days = d$days, train_has_cells = has)
}
# The stored 640-cell and 220-cell draw of a target day of a data set (the `d3` and `d2` of its target), only where the day has status ok; else NULL.
.ktrj_stored_draw <- function(d, day) {
  key <- ktrj_day_key(day)
  tg <- d$targets[[key]]
  st <- d$status
  ok <- is.null(st) || !(key %in% ktrj_day_key(st$day)) || identical(st$status[match(key, ktrj_day_key(st$day))], "ok")
  if (is.null(tg) || is.null(tg$d3) || !ok) return(NULL)
  list(draw640 = tg$d3, draw220 = tg$d2)
}
# The two-column view of case B or C and the row the truth function gets (N 7.1): counts (count_t0 = tp1; count_t1 = tp2 + tp3 + tp4 for B, tp4 for C), the
# case's input days, and scored_fit and first_invalid_day of dsB; the row's dataset_id carries the case tag, which the function uses for the node seed key only.
ktrj_case_view <- function(B, case) {
  m <- as.matrix(B$counts)
  cn <- if (case == "B") cbind(count_t0 = m[, 1L], count_t1 = rowSums(m[, 2:4, drop = FALSE])) else cbind(count_t0 = m[, 1L], count_t1 = m[, 4L])
  rownames(cn) <- rownames(m)
  cn <- cn[rowSums(cn) > 0, , drop = FALSE]
  list(counts = cn, days = if (case == "B") B$days[1:4] else B$days[c(1L, 4L)], scored_fit = B$scored_fit, first_invalid_day = B$first_invalid_day)
}
ktrj_case_row <- function(row, case) { r <- row; r$dataset_id <- paste0(row$dataset_id, "|trj|", case); r }

# One TRJ truth object (N 7.1). Afterwards the object's dataset_id is dsB again and trj_case is added; node_seed_key stays the key that was used.
ktrj_make_truth <- function(B, pop, row, case) {
  truth <- kn_run2_truth_object(ktrj_case_view(B, case), pop, ktrj_case_row(row, case))
  want <- ktrj_node_seed_key(row$ds_t2, row$ds_s4, case)
  if (!identical(truth$node_seed_key, want)) ktrj_defect(sprintf("the node seed key of case %s is %s, not %s", case, truth$node_seed_key, want))
  truth$dataset_id <- row$dataset_id
  truth$trj_case <- case
  truth$trj_input_cols <- if (case == "B") 1:4 else c(1L, 4L)
  truth$trj_input_days <- ktrj_case_view(B, case)$days
  truth
}

# The step on objects. A, B, E: dsA, dsB, ds8 (full data-set objects); pop: the population object; row: the task row. Returns
# list(status = "ok"|"defect"|"error", message, checks (item, part, ok, detail), r5 (the R5 file's content), truth = list(B, C) or NULL).
ktrj_truth_step <- function(A, B, E, pop, row, set_seed = NULL, order_fn = function(n) order(n)) {
  T0 <- B$days[1L]
  days <- ktrj_tp_days(T0)
  fi <- if (length(pop$first_invalid_day) == 1L) pop$first_invalid_day else NA_real_
  # R2 (N 3.2): a, b, c, e. Part d is the unit step's (it needs the target records).
  view_C <- if (!is.null(B$counts)) ktrj_view(list(counts = B$counts, days = B$days, days_rel = B$days_rel), KTRJ$cases$C$cols) else NULL
  chk <- list()
  tag <- function(x, item) if (is.null(x)) NULL else cbind(item = item, x, stringsAsFactors = FALSE)
  chk$r2a <- tag(ktrj_r2_a(A, B, E, T0), "R2")
  chk$r2b <- tag(ktrj_r2_b(A, B, E, view_C), "R2")
  # R5 (N 5.2): the draws rebuilt from the stored snapshots, against column k of ds8 (a), the stored draws at tp3 of dsA and tp5 of dsB (b), dsA and dsB (c)
  stored <- list(A = .ktrj_stored_draw(A, days[3L]), B = .ktrj_stored_draw(B, days[5L]))
  r5 <- ktrj_r5(pop$snapshots, row$population_id, T0, list(counts = E$counts, days = E$days), list(counts = A$counts, days = A$days),
                list(counts = B$counts, days = B$days), stored, set_seed, order_fn)
  chk$r5 <- tag(r5$checks, "R5")
  # R2 c on the rebuilt draws of every tp day and on the stored draws
  rc <- lapply(seq_along(days), function(k) { x <- ktrj_r2_c(r5$rebuilt[[k]]$draw640, r5$rebuilt[[k]]$draw220); x$part <- sprintf("c_nesting_rebuilt_tp%d", k); x })
  chk$r2c <- tag(do.call(rbind, rc), "R2")
  for (nm in c("A", "B")) {
    st <- stored[[nm]]
    x <- if (is.null(st)) ktrj_r2_c(NULL, NULL) else ktrj_r2_c(st$draw640, st$draw220)
    x$part <- sprintf("c_nesting_stored_%s", nm); chk[[paste0("r2c_", nm)]] <- tag(x, "R2")
  }
  # R2 e: the scored flag of N 5.3 against scored_forecast of the base data set at the days both name
  by_day <- function(case, base_ds) {
    cd <- ktrj_case_days(case, T0)
    v <- vapply(cd$day, function(d) { s <- pop$snapshots[[ktrj_day_key(d)]]
      isTRUE(ktrj_day_scored(d, fi, isTRUE(base_ds$scored_fit), !is.null(s) && length(s) > 0L && sum(s) > 0)$scored) }, NA)
    stats::setNames(v, ktrj_day_key(cd$day))
  }
  fA <- .ktrj_flags(A); fB <- .ktrj_flags(B); fE <- .ktrj_flags(E)
  chk$r2e <- tag(ktrj_r2_e(fA, fB, fE, fi, list(A = by_day("A", A), B = by_day("B", B))), "R2")
  checks <- do.call(rbind, Filter(Negate(is.null), chk)); rownames(checks) <- NULL
  r5_ok <- ktrj_checks_pass(checks[checks$item == "R5", , drop = FALSE])
  r2_ok <- ktrj_checks_pass(checks[checks$item == "R2", , drop = FALSE])
  r5_out <- list(population_id = row$population_id, dataset_ids = c(A = row$ds_t2, B = row$ds_s4, E = row$ds_s8), T0 = T0, days = days, rebuilt = r5$rebuilt, stored = stored,
                 checks = r5$checks, collation = Sys.getlocale("LC_COLLATE"), R = R.version.string, rng_note = "kn_set_seed pins RNGkind(Mersenne-Twister, Inversion, Rejection)",
                 order_note = "names ordered by order(names) in the session locale (KTRJT: R5 decides)", alt_radix = NULL)
  if (!r5_ok) {                                       # only when R5 failed: is the C-locale name order the writer's? (O18; a diagnostic, never a pass)
    alt <- ktrj_r5(pop$snapshots, row$population_id, T0, list(counts = E$counts, days = E$days), list(counts = A$counts, days = A$days),
                   list(counts = B$counts, days = B$days), stored, set_seed, function(n) order(n, method = "radix"))
    r5_out$alt_radix <- list(pass = ktrj_checks_pass(alt$checks), checks = alt$checks)
  }
  res <- list(status = "ok", message = "", checks = checks, r5 = r5_out, r2_ok = r2_ok, r5_ok = r5_ok, truth = NULL)
  if (!r2_ok || !r5_ok) {
    bad <- checks[checks$ok %in% FALSE, , drop = FALSE]
    res$status <- "defect"
    res$message <- sprintf("stop S-T2: identity check(s) failed: %s%s", paste(paste0(bad$item, ":", bad$part), collapse = ", "),
                           if (!r5_ok && !is.null(r5_out$alt_radix)) sprintf(" (R5 with the C-locale name order: %s)", if (r5_out$alt_radix$pass) "passes" else "fails too") else "")
    return(res)
  }
  if (is.null(B$counts)) { res$status <- "error"; res$message <- "data set unusable: a training day has no cells"; return(res) }
  res$truth <- list(B = ktrj_make_truth(B, pop, row, "B"), C = ktrj_make_truth(B, pop, row, "C"))
  res
}

# ---- the task -----------------------------------------------------------------------------------------------------------------------------------------

if (!.ktrj_lib_only) {
  args <- commandArgs(trailingOnly = TRUE)
  if (length(args) != 2L) stop("usage: kn_trj_truth.R TABLE TASK", call. = FALSE)
  table_file <- if (grepl("^/", args[[1L]])) args[[1L]] else file.path(KN_STUDY, args[[1L]])
  task_no <- as.integer(args[[2L]])
  if (is.na(task_no)) stop("TASK must be an integer", call. = FALSE)
  truth_files <- file.path(KN_STUDY, "R", c("kn_trj_truth.R", "kn_trj_lib.R", "kn_run2_truth_lib.R", "kn_run2_lib.R", "kn_measures.R", "kn_forecast_measures.R", "kn_split_guard.R"))
  code_hash <- kn_run2_sha_text(c(kn_code_hash(file.path(KN_STUDY, "R", "kn_trj_truth.R")),     # simulators, landscape code, guards (kn_code_files)
                                  vapply(truth_files, function(f) digest::digest(file = f, algo = "sha256"), "")))
  tab <- kn_split_guard_start(table_file); kn_run2_assert_guard()                                             # (3) kn_split_guard_start(): LAST setup step
  if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)   # rule 2

  out_root <- Sys.getenv("KN_RUN2_OUT", file.path(KN_OUT, "run2"))
  trj_root <- Sys.getenv("KN_TRJ_OUT", "")
  trj_base <- file.path(ktrj_norm(out_root), "trj")
  if (!nzchar(trj_root) || !identical(ktrj_norm(dirname(trj_root)), trj_base) || !ktrj_label_ok(basename(trj_root)))
    stop("KN_TRJ_OUT must be set and be exactly <KN_RUN2_OUT>/trj/<label> (a label of letters, digits, _ . -)", call. = FALSE)
  trj_root <- file.path(trj_base, basename(trj_root))
  if (Sys.getenv("KN_SUPERSEDE") == "1") stop("KN_SUPERSEDE=1 is refused: a TRJ label is never overwritten", call. = FALSE)
  ds_root <- Sys.getenv("KN_RUN2_DATASETS", file.path(KN_OUT, "datasets"))
  pop_root <- Sys.getenv("KN_RUN2_POPULATIONS", file.path(KN_OUT, "populations"))
  fail <- function(msg, code, class = "kn_run2_fail") stop(structure(class = unique(c(class, "kn_run2_fail", "error", "condition")), list(message = msg, call = NULL, exit = code)))
  assert_trj_write <- function(path) {
    if (!startsWith(ktrj_norm(path), paste0(trj_root, "/"))) fail(paste0("a write outside KN_TRJ_OUT is refused: ", path), 1L)
    invisible(path)
  }

  main <- function() {
    row <- tab[tab$task == task_no, , drop = FALSE]
    if (nrow(row) != 1L || row$kind != "truth") fail(sprintf("task %d is not exactly one truth row of %s", task_no, basename(table_file)), 1L)
    if (row$purpose != KTRJ$purpose || !identical(row$row_id, ktrj_truth_row_id(row$ds_s4)) || !identical(row$dataset_id, row$ds_s4) || !identical(row$design_id, KTRJ$designs[["B"]]))
      fail(sprintf("row %s is not a TRJ truth row of its population", row$row_id), 1L)
    if (!identical(row$node_seed_key_B, ktrj_node_seed_key(row$ds_t2, row$ds_s4, "B")) || !identical(row$node_seed_key_C, ktrj_node_seed_key(row$ds_t2, row$ds_s4, "C")))
      fail(sprintf("row %s: the node seed keys of the table are not the note's (N 10)", row$row_id), 1L)
    tdir <- ktrj_truth_dir(trj_root, row$rate_id)
    out <- file.path(tdir, paste0(row$row_id, ".rds"))
    ds_files <- stats::setNames(file.path(ds_root, row$generator, paste0(c(row$ds_t2, row$ds_s4, row$ds_s8), ".rds")), c("A", "B", "E"))
    pop_file <- file.path(pop_root, row$generator, paste0(row$population_id, ".rds"))
    assert_trj_write(out); assert_trj_write(paste0(out, ".run.tsv")); assert_trj_write(paste0(out, ".run.tsv.started"))    # before the begin step
    kn_run2_assert_guard()
    for (f in c(ds_files, pop_file)) if (!file.exists(f) || !file.exists(paste0(f, ".run.tsv"))) fail(paste0("input missing or not completed: ", f), KR2$exit_input_missing, "kn_run2_input_missing")
    cmp <- c(code_hash = code_hash, row_md5 = digest::digest(paste(unlist(row[setdiff(names(row), "task")]), collapse = "|"), algo = "md5", serialize = FALSE),
             `input_sha256:dataset_A` = kn_run2_sha256(ds_files[["A"]]), `input_sha256:dataset_B` = kn_run2_sha256(ds_files[["B"]]), `input_sha256:dataset_E` = kn_run2_sha256(ds_files[["E"]]),
             `input_sha256:population_record` = kn_run2_sha256(paste0(pop_file, ".run.tsv")))
    info <- rbind(kn_run2_info(row_id = row$row_id, task = task_no, table = basename(table_file), kind = "truth", purpose = row$purpose, trj_label = basename(trj_root),
                               trj_note_sha256 = KTRJ$note_sha256, memory_tier = kn_run2_memory_tier(),
                               node = Sys.info()[["nodename"]], R = R.version.string, collation = Sys.getlocale("LC_COLLATE"), started = format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z"),
                               slurm_job = Sys.getenv("SLURM_JOB_ID"), slurm_array_job = Sys.getenv("SLURM_ARRAY_JOB_ID"), slurm_array_task = Sys.getenv("SLURM_ARRAY_TASK_ID"),
                               rvsim_lib = Sys.getenv("RVSIM_LIB")),
                  data.frame(item = paste0("cmp:", names(cmp)), value = unname(cmp), stringsAsFactors = FALSE))
    if (kn_run2_begin(out, info) == "exists") {
      old <- kn_run2_record_value(kn_run2_read_record(paste0(out, ".run.tsv")), "status")
      if (identical(old, "defect")) fail(sprintf("%s: the completed record says defect (an identity check failed; stop S-T2): see its message", row$row_id), 1L)
      cat(sprintf("EXISTS, not rerun (record verifies): %s\n", row$row_id)); return(invisible(0L))
    }
    t0 <- proc.time()[["elapsed"]]
    kn_run2_assert_guard(); A <- readRDS(ds_files[["A"]])
    kn_run2_assert_guard(); B <- readRDS(ds_files[["B"]])
    kn_run2_assert_guard(); E <- readRDS(ds_files[["E"]])
    kn_run2_assert_guard(); pop <- readRDS(pop_file)
    if (!identical(A$dataset_id, row$ds_t2) || !identical(B$dataset_id, row$ds_s4) || !identical(E$dataset_id, row$ds_s8) || !identical(pop$row$population_id, row$population_id))
      fail("an input file holds another id", 1L)
    res <- ktrj_truth_step(A, B, E, pop, row)
    r5_f <- assert_trj_write(ktrj_r5_file(trj_root, row$rate_id, row$ds_s4))
    kn_run2_atomic_rds(res$r5, r5_f)
    ex <- paste0(basename(r5_f), "=", kn_run2_sha256(r5_f))
    sm <- list()
    if (!is.null(res$truth)) for (case in c("B", "C")) {
      tr <- res$truth[[case]]
      f_o <- assert_trj_write(ktrj_truth_file(trj_root, row$rate_id, row$ds_s4, case))
      f_n <- assert_trj_write(file.path(tdir, ktrj_nodes_file(row$ds_s4, case)))
      kn_run2_atomic_rds(list(dataset_id = row$ds_s4, row_id = ktrj_truth_obj_id(row$ds_s4, case), trj_case = case, status = "ok", truth = tr), f_o)
      kn_run2_write_tsv(data.frame(karyotype = sort(tr$nodes$karyotype), stringsAsFactors = FALSE), f_n)
      ex <- c(ex, paste0(basename(f_o), "=", kn_run2_sha256(f_o)), paste0(basename(f_n), "=", kn_run2_sha256(f_n)))
      sm[[case]] <- tr$summary
    }
    secs <- proc.time()[["elapsed"]] - t0
    rec <- list(dataset_id = row$ds_s4, row_id = row$row_id, population_id = row$population_id, status = res$status, message = res$message, checks = res$checks,
                r2_ok = res$r2_ok, r5_ok = res$r5_ok, collation = res$r5$collation, seconds = secs, peak_memory = kn_run2_peak_memory_mb(),
                memory_tier = kn_run2_memory_tier(), code_hash = code_hash)
    assert_trj_write(out)
    kn_run2_atomic_rds(rec, out)
    fiv <- pop$first_invalid_day
    items <- kn_run2_info(status = res$status, message = res$message, seconds = sprintf("%.3f", secs), peak_memory_mb = sprintf("%.1f", rec$peak_memory),
                          result_sha256 = kn_run2_sha256(out), extra_outputs = paste(ex, collapse = ";"), scored_fit_B = isTRUE(B$scored_fit),
                          first_invalid_day = if (length(fiv) == 1L) fiv else NA, r2_pass = res$r2_ok, r5_pass = res$r5_ok, r5_collation = res$r5$collation,
                          r5_alt_radix_pass = if (is.null(res$r5$alt_radix)) NA else res$r5$alt_radix$pass,
                          n_checks = nrow(res$checks), n_checks_failed = sum(res$checks$ok %in% FALSE), n_checks_na = sum(is.na(res$checks$ok)))
    for (case in names(sm)) items <- rbind(items, data.frame(item = paste0("summary_", case, ":", names(sm[[case]])), value = vapply(sm[[case]], function(v) as.character(v), ""), stringsAsFactors = FALSE))
    kn_run2_complete(out, items)
    cat(sprintf("%s: %s in %.1f s%s\n", row$row_id, res$status, secs, if (nzchar(res$message)) paste0(" (", res$message, ")") else ""))
    if (identical(res$status, "defect")) fail(res$message, 1L)
    invisible(0L)
  }

  r <- tryCatch(main(), error = function(e) e)
  if (inherits(r, "error")) {
    code <- if (inherits(r, c("kn_sealed_split_read", "kn_sealed_read", "kn_outside_allowed_read"))) KR2$exit_guard else
            if (grepl(KR2$resource_error, conditionMessage(r), ignore.case = TRUE)) KR2$exit_memory else
            if (!is.null(r$exit)) r$exit else 1L
    message("kn_trj_truth: ", if (code == KR2$exit_guard) "GUARD REFUSAL (stop rule of PLAN 13): " else "", conditionMessage(r))
    quit(status = code)
  }
}
