# kn_d5_calibration.R -- the calibration reader of the L2 forms and its analysis (step D6 of karst_next writes it, step 2.6
# runs it; design/D5_L2.md 7.1 to 7.4 and 8.1 item 5).
#
#   Rscript R/kn_d5_calibration.R analyse [--table FILE] [--out DIR] [--partial] [--nd FILE]
#       reads every record of the calibration table (L2-S-cal, L2-T-nu5, -nu7, -nu10) and E2's default record of the same
#       data set and arm; writes the per-row table, the cells, tau, nu, the beside tables and the free check to DIR (default
#       <KN_OUT>/d5_calibration/<stamp>); prints the verdict. Freezes nothing. --partial: missing records are allowed (a
#       look at an unfinished pass, marked "partial", never frozen; never on the pilot's records: note 10.3 reads only their
#       time, memory, status and number of fits).
#   Rscript R/kn_d5_calibration.R freeze --table FILE --nd FILE
#       the full analysis, then writes design/D5_L2_calibration.tsv and design/D5_L2_CALIBRATION.md, once: an existing file
#       is never overwritten (note 7.4: the values are not changed afterwards). Its ledger rows (kind: simulation) are written
#       by the main session before the first D8 fit. Fix round 1 (log/D7.md F4, F5): the freeze refuses, writing nothing,
#       unless (R/kn_d5_analysis_lib.R kn_d5_cal_freeze_problems):
#         - --nd names the N-d quantities at every nu (columns nu, cell, arm, item, value; a row for each nu of the grid);
#         - the table is tasks_d5_cal.tsv as its manifest beside it (d5_tables_manifest_cal.tsv) names it, and each of the four
#           variants has exactly the 2,160 (data set, arm) pairs of the null set (development rows of design/tables/
#           datasets.tsv through kn_dev_rows: two time points, groups ctrl and flat; the default arm, r1 as "both", and the
#           oracle arm at lit1 to lit4);
#         - no record is missing; every L2 record ran under a passed identity gate (extra$identity_gate$verdict PASS), by the
#           build the gate log/gate_d5_identity.txt names (extra$build_sha256), with its variant's arguments (L2-S-cal: tau
#           Inf, max 1; L2-T: its nu);
#         - no cell is empty; every cell meets its target at the frozen tau and nu; the free check holds.
#   FILE defaults to <KN_OUT>/run2/tables/tasks_d5_cal.tsv (R/kn_d5_make_tables.R cal). --nd: a table of the N-d quantities
#   at every nu (columns nu, cell, arm, item, value), made by the score scripts of step 2.6a; copied beside, deciding nothing.
#   KN_D5_DESIGN_ROOT (tests only; R/tests/test_kn_d5.R): the folder whose design/ receives the frozen files (default the study).
#
# The rules (R/kn_d5_analysis_lib.R): a data set whose default fit (E2's record) has a recorded error is out; a task that
# ends with an error where the default fit is "ok" counts as a move or a release (T1 = +Inf); cells C1 (interval x arm,
# lit1 to lit4), C1r (r1 by interval), C2 (rate level x arm, r1 once); at most floor(0.02 n) in every C1 and C1r cell and
# floor(0.05 n) in every C2 cell. L2-S: tau = max(14.006, every cell's (a + 1)-th largest T1), rounded up to 0.1, +Inf =
# not calibratable. L2-T: the smallest nu of {5, 7, 10} such that it and every larger nu meet the target; none = not
# calibratable. Both not calibratable: stop for Tao (note 7.3).
# Free check (note 8.1 item 5, for the calibration pass): every L2-S-cal record moves nothing (threshold Inf), so its
# prediction columns fitness and sd must equal those of E2's default record of the same data set and arm exactly. One
# difference is a failure of the stop rule "bit identity": the script exits 1 and freezes nothing.
#
# Rules (PLAN_Ver6 section 5): kn_boot_guard.R first, then packages and sources, then kn_split_guard_start(<the calibration
# table>) LAST; kn_split_guard_active() before the read loop; the files read are the task table and records whose names
# begin with their row ids (the L2 records and E2's default records, through kn_run2_out_file), and --nd. No other process.
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) the strict guard
suppressPackageStartupMessages(library(digest))                                    # (2) packages and sources
source(file.path(KN_STUDY, "R", "kn_split_guard.R"))
source(file.path(KN_STUDY, "R", "kn_run2_lib.R"))
source(file.path(KN_STUDY, "R", "kn_e2_lib.R"))
source(file.path(KN_STUDY, "R", "kn_d2_lib.R"))
source(file.path(KN_STUDY, "R", "kn_d5_lib.R"))                                    # KD5 (names, release rule, calibration file)
source(file.path(KN_STUDY, "R", "kn_d5_analysis_lib.R"))                           # the rules (pure)
source(file.path(KN_STUDY, "R", "kn_measures.R"))                                  # km_group_of (the null set of the freeze)
a <- commandArgs(trailingOnly = TRUE)
mode <- if (length(a)) a[[1L]] else ""
if (!(mode %in% c("analyse", "freeze"))) stop("usage: kn_d5_calibration.R analyse|freeze [--table FILE] [--out DIR] [--partial] [--nd FILE]", call. = FALSE)
opt <- function(k) if (k %in% a) a[match(k, a) + 1L] else NULL
table_file <- if (is.null(opt("--table"))) file.path(KN_OUT, "run2", "tables", "tasks_d5_cal.tsv") else opt("--table")
partial <- "--partial" %in% a
if (mode == "freeze" && partial) stop("freeze takes no --partial", call. = FALSE)
nd_file <- opt("--nd")
root <- Sys.getenv("KN_RUN2_OUT", file.path(KN_OUT, "run2"))
stamp <- format(Sys.time(), "%Y%m%dT%H%M%S")
out_dir <- if (is.null(opt("--out"))) file.path(KN_OUT, "d5_calibration", stamp) else opt("--out")
if (mode == "freeze" && (is.null(opt("--table")) || is.null(nd_file)))
  stop("freeze needs --table FILE and --nd FILE (fix round 1, F4: the N-d quantities belong to the frozen file)", call. = FALSE)
tab <- kn_split_guard_start(table_file); kn_run2_assert_guard()                                             # (3) LAST setup step
if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)
# the build the L2 identity gate names (fix round 1, F5 a): every L2 record must name it
gate_l2 <- tryCatch(kn_d2_gate_entry(kn_d2_gate_read(file.path(KN_STUDY, KD5$gate)), "l2_build_sha256"), error = function(e) NULL)

KD5C <- list(version = "D6 calibration Ver1", variants = c("L2-S-cal", paste0("L2-T-nu", KD5$nu_grid)))

# One row per task row: the L2 record's status and quantities, E2's default record's status, and the free check.
kn_d5_cal_rows <- function(tab) {
  need <- c("row_id", "dataset_id", "variant", "arm", "rate_id", "interval_days", "depth", "generator", "group", "purpose")
  if (!all(need %in% names(tab))) stop("the calibration table lacks: ", paste(setdiff(need, names(tab)), collapse = ", "), call. = FALSE)
  if (!all(tab$variant %in% KD5C$variants) || !all(tab$purpose %in% c("CAL-S", "CAL-T"))) stop("the calibration table holds rows other than CAL-S and CAL-T", call. = FALSE)
  kn_run2_assert_guard()
  rows <- vector("list", nrow(tab))
  for (i in seq_len(nrow(tab))) {
    if (i %% 500L == 1L) kn_run2_assert_guard()
    r <- tab[i, , drop = FALSE]
    out <- kn_run2_out_file(root, r)
    st <- kn_run2_row_state(out)
    def_id <- kn_run2_fit_id_for(r$dataset_id, "karst", if (r$arm == "both") "default" else r$arm, "default", r$rate_id)
    def_out <- kn_run2_out_file(root, list(kind = "fit", method = "karst", rate_id = r$rate_id, row_id = def_id))
    dst <- kn_run2_row_state(def_out)
    form <- if (r$variant == "L2-S-cal") "S" else "T"
    T1 <- NA_real_; dof1 <- NA_integer_; n_rel <- NA_integer_; r_max <- NA_real_; released <- NA_character_; n_moved <- NA_integer_
    test_status <- NA_character_; free <- NA; gate_ok <- NA; build_ok <- NA; args_ok <- NA
    if (st %in% c("ok", "error")) {
      rec <- readRDS(out)
      l2 <- rec$extra$l2
      # fix round 1 (F5 a): the gate, the build and the arguments of the variant, for every L2 record (ok or error)
      gate_ok <- identical(rec$extra$identity_gate$verdict, "PASS")
      build_ok <- !is.null(gate_l2) && identical(rec$extra$build_sha256, gate_l2)
      args_ok <- identical(rec$variant, r$variant) && !is.null(l2) && if (form == "S") {
        isTRUE(is.infinite(l2$tau) && l2$tau > 0) && (identical(rec$status, "error") || identical(as.integer(l2$max), 1L))
      } else isTRUE(as.numeric(l2$nu) == as.numeric(sub("^L2-T-nu", "", r$variant)))
      if (identical(rec$status, "ok")) {
        if (form == "S") {
          T1 <- as.numeric(l2$T1); dof1 <- as.integer(l2$dof1); n_moved <- as.integer(l2$n_moved)
          if (nrow(l2$stages)) test_status <- l2$stages$status[[1L]]
          if (dst == "ok") {
            def <- readRDS(def_out)
            free <- n_moved == 0L && kn_d5_free_same(rec$prediction, def$prediction)
          }
        } else {
          n_rel <- as.integer(l2$n_released); r_max <- as.numeric(l2$r_max); released <- paste(l2$released, collapse = ",")
        }
      }
    }
    rows[[i]] <- data.frame(row_id = r$row_id, dataset_id = r$dataset_id, form = form, variant = r$variant,
                            nu = if (form == "T") as.numeric(sub("^L2-T-nu", "", r$variant)) else NA_real_,
                            arm = r$arm, rate_id = r$rate_id, interval_days = as.numeric(r$interval_days), depth = as.numeric(r$depth),
                            generator = r$generator, group = r$group,
                            default_status = if (dst %in% c("ok", "error")) dst else NA_character_,
                            status = if (st %in% c("ok", "error")) st else NA_character_,
                            T1 = T1, dof1 = dof1, n_moved = n_moved, test_status = test_status, n_released = n_rel, r_max = r_max,
                            released = released, free_same = free, gate_ok = gate_ok, build_ok = build_ok, args_ok = args_ok,
                            stringsAsFactors = FALSE)
  }
  do.call(rbind, rows)
}

x <- kn_d5_cal_rows(tab)
missing <- sum(is.na(x$status) | is.na(x$default_status))
cat(sprintf("calibration table %s: %d rows; L2 records ok %d, error %d, missing %d; default records ok %d, error %d, missing %d\n",
            basename(table_file), nrow(x), sum(x$status %in% "ok"), sum(x$status %in% "error"), sum(is.na(x$status)),
            sum(x$default_status %in% "ok"), sum(x$default_status %in% "error"), sum(is.na(x$default_status))))
if (missing > 0L && !partial) { cat(sprintf("FAIL: %d rows have a missing L2 or default record (run them, or --partial for a look)\n", missing)); quit(status = 1L) }

tau <- kn_d5_cal_tau(x)
tau13 <- kn_d5_cal_tau(x, main_rates = c("lit1", "lit2", "lit3"))
nu <- kn_d5_cal_nu(x)
beside <- lapply(c("depth", "generator", "group", "interval_days", "rate_id"), function(k) kn_d5_cal_by(x, k, tau$tau))
nd <- if (is.null(nd_file)) NULL else { kn_run2_assert_guard(); utils::read.delim(nd_file, stringsAsFactors = FALSE) }
fc <- x[x$form == "S" & x$status %in% "ok" & x$default_status %in% "ok", , drop = FALSE]
free <- list(n = nrow(fc), differ = sum(!(fc$free_same %in% TRUE)))
long <- kn_d5_cal_long(tau, nu, beside, tau13, nd, free)
both_out <- tau$status != "calibrated" && nu$status != "calibrated"

dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
kn_run2_write_tsv(x, file.path(out_dir, "d5_calibration_rows.tsv"))
kn_run2_write_tsv(tau$cells, file.path(out_dir, "d5_calibration_cells_S.tsv"))
kn_run2_write_tsv(nu$cells, file.path(out_dir, "d5_calibration_cells_T.tsv"))
kn_run2_write_tsv(long, file.path(out_dir, "d5_calibration_long.tsv"))
cat(sprintf("L2-S: tau %s (%s; raw %s); without the lit4 cells %s\n", format(tau$tau), tau$status, format(tau$raw, digits = 8), format(tau13$tau)))
cat(sprintf("L2-T: nu %s (%s); meets the target: %s\n", format(nu$nu), nu$status, paste(names(nu$meets), ifelse(nu$meets, "yes", "no"), sep = " ", collapse = ", ")))
cat(sprintf("free check (note 8.1 item 5): %d L2-S-cal records against E2's default, %d differ: %s\n", free$n, free$differ, if (free$differ == 0L && free$n > 0L) "FREE CHECK PASS" else "FREE CHECK FAIL"))
if (both_out) cat("BOTH FORMS NOT CALIBRATABLE: level L2 has no candidate; stop for Tao (design/D5_L2.md 7.3)\n")
cat(sprintf("written to %s%s\n", out_dir, if (partial && missing > 0L) " (PARTIAL: records missing; not a calibration)" else ""))
cat(sprintf("records: gate not PASS %d, another build %d, other arguments %d; empty cells: L2-S %d, L2-T %d\n",
            sum(x$gate_ok %in% FALSE), sum(x$build_ok %in% FALSE), sum(x$args_ok %in% FALSE), tau$empty_cells, nu$empty_cells))
if (free$differ > 0L) { cat("FAIL: the free check differs (stop rule \"bit identity\"): nothing is frozen\n"); quit(status = 1L) }

if (mode == "freeze") {
  # fix round 1 (F4, F5): the checks of the freeze; any problem stops it before a file is written
  kn_run2_assert_guard()
  mfile <- file.path(dirname(table_file), "d5_tables_manifest_cal.tsv")
  mf <- if (file.exists(mfile)) utils::read.delim(mfile, stringsAsFactors = FALSE, colClasses = "character") else NULL
  msha <- if (is.null(mf)) NA_character_ else mf$sha256[mf$role == "output" & basename(mf$file) == basename(table_file)][1L]
  table_ok <- identical(basename(table_file), "tasks_d5_cal.tsv") && isTRUE(msha == kn_run2_sha256(table_file))
  dv <- kn_dev_rows(utils::read.delim(file.path(KN_STUDY, "design", "tables", "datasets.tsv"), stringsAsFactors = FALSE))
  nl <- dv[dv$n_tp == 2L & km_group_of(dv$condition_id) %in% c("ctrl", "flat"), , drop = FALSE]
  expected <- c(paste(nl$dataset_id, kn_run2_arm_key("default", nl$rate_id, "karst"), sep = "|"),
                paste(nl$dataset_id[nl$rate_id != "r1"], "oracle", sep = "|"))
  problems <- c(if (!table_ok) sprintf("the table is not tasks_d5_cal.tsv as %s names it", basename(mfile)),
                kn_d5_cal_freeze_problems(x, tau, nu, expected, x[!is.na(x$status), c("gate_ok", "build_ok", "args_ok")], nd, free))
  if (length(problems)) {
    for (p in problems) cat("FREEZE REFUSED:", p, "\n")
    cat(sprintf("FAIL: %d problem(s); nothing is frozen\n", length(problems))); quit(status = 1L)
  }
  design_root <- Sys.getenv("KN_D5_DESIGN_ROOT", KN_STUDY)
  tsv <- file.path(design_root, KD5$calibration_file)
  md <- file.path(design_root, "design", "D5_L2_CALIBRATION.md")
  dir.create(dirname(tsv), recursive = TRUE, showWarnings = FALSE)
  if (file.exists(tsv) || file.exists(md)) { cat("FAIL: a frozen calibration exists already; it is never overwritten (design/D5_L2.md 7.4)\n"); quit(status = 1L) }
  kn_run2_write_tsv(long, tsv)
  sha <- kn_d2_file_sha256(tsv)
  fmt_cells <- function(d, cols) paste0("| ", apply(d[cols], 1L, function(z) paste(trimws(format(z)), collapse = " | ")), " |")
  lines <- c("# D5_L2_CALIBRATION: the frozen thresholds of the L2 forms",
             "",
             sprintf("Written by `R/kn_d5_calibration.R freeze` (%s, %s) on %s from `%s` (%d rows). Rules: `design/D5_L2.md` 7.2 to 7.4.",
                     KD5C$version, KD5A$version, stamp, basename(table_file), nrow(x)),
             sprintf("The values are in `%s` (sha256 `%s`); every later candidate record carries that sha256. They are not changed afterwards.", KD5$calibration_file, sha),
             "",
             "## Frozen values",
             "",
             sprintf("- **L2-S:** tau = %s (%s). Largest cell value before rounding: %s. Without the lit4 cells (beside): %s.", format(tau$tau), tau$status, format(tau$raw, digits = 8), format(tau13$tau)),
             sprintf("- **L2-T:** nu = %s (%s). Meets the target: %s.", format(nu$nu), nu$status, paste(names(nu$meets), ifelse(nu$meets, "yes", "no"), sep = " ", collapse = ", ")),
             if (both_out) "- **Both forms not calibratable: level L2 has no candidate. Stop for Tao (note 7.3).**",
             sprintf("- Free check (note 8.1 item 5): %d L2-S-cal records equal E2's default records (fitness, sd), %d differ.", free$n, free$differ),
             "",
             "## L2-S cells (T1 of stage 1; moves at tau)",
             "",
             "| cell | arm | rate | interval | n | a | (a+1)-th largest T1 | moves at tau | missing | default error | failed |",
             "|---|---|---|---|---|---|---|---|---|---|---|",
             fmt_cells(tau$cells, c("cell", "arm", "rate_id", "interval_days", "n", "a", "tau_cell", "count", "missing", "default_error", "failed")),
             "",
             "## L2-T cells (releases: a t pair with r > 5 at the mode)",
             "",
             "| nu | cell | arm | rate | interval | n | a | releases | meets |",
             "|---|---|---|---|---|---|---|---|---|",
             fmt_cells(nu$cells, c("nu", "cell", "arm", "rate_id", "interval_days", "n", "a", "count", "meets")),
             "",
             "Beside (deciding nothing): moves and releases by depth, generator, group, interval and rate, tau without the lit4 cells and the",
             "N-d quantities at every nu are rows of section `beside` of the tsv.")
  writeLines(lines, md)
  cat(sprintf("FROZEN: %s (sha256 %s) and %s\n", tsv, sha, md))
}
quit(status = 0L)
