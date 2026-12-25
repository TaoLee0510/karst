# kn_d5_make_tables_Ver2.R -- Ver2 of R/kn_d5_make_tables.R (step 2.6a of PLAN_Ver6 11.4, author D5-tab; the old file is unchanged).
# Only changes (log/D7.md F9; brief D5_TAB goal 3): the stage d8 refuses, writing nothing, unless the ledger tie of the main
# session (design/D5_L2_ledger_tie.txt; format and checks in R/kn_d5t_tie_lib.R) holds for the frozen calibration: it names
# the ledger rows of tau and nu, their lines in the ledger, and the sha256 of design/D5_L2_calibration.tsv. The tie file is an
# input of d5_tables_manifest_d8.tsv, and every manifest names this file (not kn_d5_make_tables.R) as its maker; the D5-tab
# score and table scripts refuse d8 tables whose manifest does not (kd5t_d8_manifest_problems). Everything else is the old
# file byte for byte (log/D5_TAB.md gives the diff). Fix round 1 (A2 of log/D5_TAB_A.md): the stage d8 also refuses when
# the output folder already holds a d8 manifest of another maker (D8 fits may have been made from those tables before the tie);
# the D8 pilots and arrays go through hpc/d5_submit_Ver2.sh, which refuses tables not made here under the current tie.
#
# kn_d5_make_tables.R -- the task tables of the L2 forms before DE8 (step D6 of karst_next, PLAN_Ver6 11.4 step 2.3b;
# design/D5_L2.md 7.1, 8.2, 8.3, 8.4, 10.1 and 10.3).
#
#   Rscript R/kn_d5_make_tables.R check                     every count of note 10.1 (a placeholder nu; the modes sample as if
#                                                           every default record were ok); writes nothing
#   Rscript R/kn_d5_make_tables.R cal [--out DIR]           CAL-S and CAL-T (8,640 rows), the pilot-only L2-S table (24), the
#                                                           pilot lists of the calibration rows (108 + 108)
#   Rscript R/kn_d5_make_tables.R modes [--out DIR]         the modes sample (140 data sets; it reads the status of E2's
#                                                           default records), the MM-default table (252), its pilot list (10)
#   Rscript R/kn_d5_make_tables.R d8 [--out DIR]            after the freeze (design/D5_L2_calibration.tsv): D8 null (L2-S),
#                                                           gain and crossed rows of the calibrated forms, the references
#                                                           (B7b and O-L2 alone, default arm; run by stage 2's plug-in), the
#                                                           modes rows of the forms (needs the modes sample); and (fix round 1,
#                                                           log/D7.md F2) a pilot list of each of these three tables
# KN_D5_DESIGN_ROOT (tests only; R/tests/test_kn_d5.R): the folder whose design/ holds the frozen calibration (default the study).
# DIR defaults to <KN_OUT>/run2/tables. Each stage writes its tables, d5_tables_counts_<stage>.tsv,
# d5_tables_check_<stage>.tsv and d5_tables_manifest_<stage>.tsv (sha256 of the inputs, the code and the outputs; the
# manifest hpc/d5_submit.sh compares a table with). Every stage first reproduces every count of note 10.1 (as `check`) and
# exits 1, writing nothing, when one differs.
#
# Rows. design/tables/datasets.tsv through kn_split_guard_start() (the last setup step; development rows only, rule 3),
# design/tables/populations.tsv through kn_dev_rows() (the generating rate). Every table carries the `split` column (all
# "development") and, beside the columns of the stage-2 tables, `interval_days`, `depth` and `group` (km_group_of) for the
# readers. One task = one record (note 10.1); ids and seed keys as RECORD_SPEC 1 (R/kn_run2_lib.R kn_run2_rows); r1 rows are
# filed as "both". Purposes: CAL-S, CAL-T, pilot, D8-null, D8-gain, D8-crossed, D8-modes, D8-ref.
#   null set        two-time-point data sets of the groups ctrl and flat, every rate level (note 1): 1,260
#   CAL-S, CAL-T    L2-S-cal; L2-T-nu5, -nu7, -nu10: the null set in the default arm (r1 as "both") and lit1-4 in the oracle arm
#   pilot-only      L2-S-pilot: chr, oracle arm, the first 2 data sets of each cell rate (lit1, lit2, lit3, r1) x interval
#   pilot lists     the first 4 data sets of each cell rate x interval of the null set, both arms: their L2-S-cal and L2-T-nu5
#                   rows; the first 2 data sets of each rate level of the modes sample: their MM-default rows (default arm)
#   pilot order     within a cell, the hexadecimal SHA-256 of `karst_next|D5|pilot|<dataset_id>` (note 10.3)
#   modes sample    class (chr; null = ctrl and flat; other = the 7 other groups) x rate (5) x interval (3); per cell chr 4,
#                   null 3, other 2, and one more in each "other" cell at 11 days; within a cell ordered by the hexadecimal
#                   SHA-256 of `karst_next|D8|modes|<dataset_id>`, the first data sets whose E2 default fit is "ok" in every
#                   arm it serves (note 8.2). The sample (d5_modes_sample.tsv) is kept for the d8 stage.
#   D8 gain         chr: oracle arm lit1-3 (540) and r1 (180, "both"); default arm lit1-3 (540)
#   D8 crossed      the same rows for <form>+B7b and <form>+O-L2
#   D8 references   B7b and O-L2 alone, default arm, chr lit1-3 (1,080), by stage 2's plug-in and library, unchanged
# Rules (PLAN_Ver6 section 5): kn_boot_guard.R first, then packages and sources, then kn_split_guard_start() LAST; the guard is
# checked before each read; the only files read besides the design tables are the run records (<row id>.rds.run.tsv) of E2's
# default fits (stage modes), named by their row ids, and the frozen calibration (stage d8; no split column).
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) the strict guard
suppressPackageStartupMessages(library(digest))                                    # (2) packages and sources
source(file.path(KN_STUDY, "R", "kn_split_guard.R"))
source(file.path(KN_STUDY, "R", "kn_run2_lib.R"))
source(file.path(KN_STUDY, "R", "kn_measures.R"))                                  # km_group_of (D1 4)
source(file.path(KN_STUDY, "R", "kn_e2_lib.R"))                                    # kn_e2_defect (used by kn_d5_frozen)
source(file.path(KN_STUDY, "R", "kn_d2_lib.R"))                                    # kn_d2_file_sha256 (used by kn_d5_frozen)
source(file.path(KN_STUDY, "R", "kn_d5_lib.R"))                                    # KD5, kn_d5_frozen
source(file.path(KN_STUDY, "R", "kn_d5t_tie_lib.R"))                               # Ver2: KD5TIE, kd5t_tie_problems
a <- commandArgs(trailingOnly = TRUE)
stage <- if (length(a)) a[[1L]] else ""
if (!(stage %in% c("check", "cal", "modes", "d8"))) stop("usage: kn_d5_make_tables_Ver2.R check | cal | modes | d8 [--out DIR] [--nu NU (check only)]", call. = FALSE)
out_dir <- if ("--out" %in% a) a[match("--out", a) + 1L] else file.path(KN_OUT, "run2", "tables")
nu_check <- if ("--nu" %in% a) as.numeric(a[match("--nu", a) + 1L]) else KD5$nu_grid[[1L]]
e2_root <- Sys.getenv("KN_RUN2_OUT", file.path(KN_OUT, "run2"))
tdir <- file.path(KN_STUDY, "design", "tables")
ds <- kn_split_guard_start(file.path(tdir, "datasets.tsv")); kn_run2_assert_guard()                         # (3) LAST setup step
kn_run2_assert_guard()
pops <- kn_dev_rows(utils::read.delim(file.path(tdir, "populations.tsv"), stringsAsFactors = FALSE))
ds <- kn_run2_join_rates(ds, pops)
ds$group <- km_group_of(ds$condition_id)

KD5T <- list(
  version = "D6 tables Ver1",
  null_groups = c("ctrl", "flat"),
  lit13 = c("lit1", "lit2", "lit3"),
  rates = c("r1", "lit1", "lit2", "lit3", "lit4"),
  intervals = c(11, 26, 70),
  pilot_rates_s = c("lit1", "lit2", "lit3", "r1"),
  n_pilot_cal = 4L, n_pilot_s = 2L, n_pilot_modes = 2L,
  n_pilot_d8 = 10L,                                     # fix round 1 (F2): about 10 pilot rows per D8 table
  modes_per_cell = c(chr = 4L, null = 3L, other = 2L), modes_other_extra_at = 11,
  # note 10.1 (and 7.1, 8.2, 10.3): the counts every stage reproduces
  plan = c(null_set = 1260, null_lit1 = 234, null_lit2 = 225, null_lit3 = 198, null_lit4 = 243, null_r1 = 360,
           null_i11 = 420, null_i26 = 420, null_i70 = 420,
           cal_s = 2160, cal_t = 6480, d8_null_s = 2160, d8_gain_per_form = 1260, d8_crossed_b7b_per_form = 1260,
           d8_crossed_ol2_per_form = 1260, d8_references = 1080, modes_sample = 140, modes_chr = 60, modes_null = 45,
           modes_other = 35, modes_per_variant = 252, pilot_cal_s = 108, pilot_cal_t = 108, pilot_modes = 10, pilot_only = 24,
           before_de8 = 20220, de8_per_form = 21960)
)

sha_hex <- function(key) vapply(key, function(k) digest::digest(paste0("karst_next|", k), algo = "sha256", serialize = FALSE), "", USE.NAMES = FALSE)
cls_of <- function(g) ifelse(g == "chr", "chr", ifelse(g %in% KD5T$null_groups, "null", "other"))
two <- ds[ds$n_tp == 2L, , drop = FALSE]
two$class <- cls_of(two$group)
null <- two[two$group %in% KD5T$null_groups, , drop = FALSE]
chr <- two[two$group %in% "chr", , drop = FALSE]
chr_main <- chr[chr$rate_id %in% KD5T$lit13, , drop = FALSE]
chr_gain <- chr[chr$rate_id %in% c(KD5T$lit13, "r1"), , drop = FALSE]

# Rows of one (purpose, arm, variant) on data sets `d`, with the readers' columns added.
rows_of <- function(d, purpose, arm, variant) {
  if (!nrow(d)) return(NULL)
  x <- kn_run2_rows(d, "fit", purpose, "karst", arm, variant)
  m <- match(x$dataset_id, d$dataset_id)
  x$interval_days <- d$interval_days[m]; x$depth <- d$depth[m]; x$group <- d$group[m]
  x
}
# Both arms of a variant on data sets `d`: the default arm on all (r1 as "both"), the oracle arm on lit1-4.
both_arms <- function(d, purpose, variant) list(rows_of(d, purpose, "default", variant), rows_of(d[d$rate_id != "r1", , drop = FALSE], purpose, "oracle", variant))
finish <- function(rows) kn_run2_finish(rows, order_by = c("method", "variant", "rate_id", "arm"))

# The first `n` data sets of each cell (columns `by`) in the order of `key` (hexadecimal SHA-256), among those `ok` allows.
first_in_cells <- function(d, by, n, key, ok = rep(TRUE, nrow(d))) {
  d$.key <- sha_hex(paste0(key, d$dataset_id)); d$.ok <- ok
  cells <- split(seq_len(nrow(d)), d[by], drop = TRUE)
  pick <- unlist(lapply(cells, function(i) { i <- i[order(d$.key[i], method = "radix")]; i <- i[d$.ok[i]]; utils::head(i, n) }), use.names = FALSE)
  out <- d[sort(pick), setdiff(names(d), c(".key", ".ok")), drop = FALSE]
  attr(out, "short") <- vapply(cells, function(i) sum(d$.ok[i]), 0L)
  out
}

# The modes sample (note 8.2). `ok(ds)`: TRUE for a data set whose E2 default fit is "ok" in every arm it serves.
modes_sample <- function(ok) {
  d <- two
  d$.ok <- ok(d)
  d$.key <- sha_hex(paste0("D8|modes|", d$dataset_id))
  cells <- split(seq_len(nrow(d)), d[c("class", "rate_id", "interval_days")], drop = TRUE)
  need <- function(cl, iv) KD5T$modes_per_cell[[cl]] + if (cl == "other" && iv == KD5T$modes_other_extra_at) 1L else 0L
  short <- character(0)
  pick <- unlist(lapply(names(cells), function(nm) {
    i <- cells[[nm]]; cl <- d$class[i[1L]]; iv <- d$interval_days[i[1L]]
    i <- i[order(d$.key[i], method = "radix")]; i <- i[d$.ok[i]]
    k <- need(cl, iv)
    if (length(i) < k) short <<- c(short, sprintf("%s (%d of %d)", nm, length(i), k))
    utils::head(i, k)
  }), use.names = FALSE)
  s <- d[sort(pick), , drop = FALSE]
  s$modes_order <- s$.key
  s <- s[, setdiff(names(s), c(".ok", ".key")), drop = FALSE]
  attr(s, "short") <- short
  s
}

# E2's default fit "ok" in every arm a data set serves: the default arm (r1: "both"), and the oracle arm for lit1-4.
e2_ok <- function(d) {
  kn_run2_assert_guard()
  state <- function(arm) vapply(seq_len(nrow(d)), function(i) {
    id <- kn_run2_fit_id_for(d$dataset_id[i], "karst", arm, "default", d$rate_id[i])
    kn_run2_row_state(kn_run2_out_file(e2_root, list(kind = "fit", method = "karst", rate_id = d$rate_id[i], row_id = id)))
  }, "")
  s_def <- state("default")
  s_or <- ifelse(d$rate_id == "r1", s_def, state("oracle"))
  cat(sprintf("E2 default records read: default arm %s; oracle arm %s\n", paste(names(table(s_def)), table(s_def), sep = " ", collapse = ", "),
              paste(names(table(s_or)), table(s_or), sep = " ", collapse = ", ")))
  s_def == "ok" & s_or == "ok"
}

# Every count of note 10.1 from the rows here (nu a placeholder; `sample` the modes sample).
count_check <- function(sample) {
  forms <- c("L2-S", paste0("L2-T-nu", nu_check))
  cal_s <- finish(both_arms(null, "CAL-S", "L2-S-cal"))
  cal_t <- finish(unlist(lapply(paste0("L2-T-nu", KD5$nu_grid), function(v) both_arms(null, "CAL-T", v)), recursive = FALSE))
  d8_null <- finish(both_arms(null, "D8-null", "L2-S"))
  gain <- function(v) finish(list(rows_of(chr_gain, "D8-gain", "oracle", v), rows_of(chr_main, "D8-gain", "default", v)))
  refs <- finish(list(rows_of(chr_main, "D8-ref", "default", "B7b"), rows_of(chr_main, "D8-ref", "default", "O-L2")))
  modes_n <- nrow(finish(both_arms(sample, "D8-modes", "MM-default")))
  pilot_ds <- first_in_cells(null, c("rate_id", "interval_days"), KD5T$n_pilot_cal, "D5|pilot|")
  pilot_s <- first_in_cells(chr[chr$rate_id %in% KD5T$pilot_rates_s, , drop = FALSE], c("rate_id", "interval_days"), KD5T$n_pilot_s, "D5|pilot|")
  pilot_modes <- first_in_cells(transform(sample, class = "all"), "rate_id", KD5T$n_pilot_modes, "D8|modes|")
  n_gain <- nrow(gain(forms[1L]))
  before <- nrow(cal_s) + nrow(cal_t) + nrow(d8_null) + 2L * 3L * n_gain + nrow(refs) + 3L * modes_n + nrow(pilot_s)
  de8_all <- nrow(two) + sum(two$rate_id != "r1")
  have <- c(null_set = nrow(null), null_lit1 = sum(null$rate_id == "lit1"), null_lit2 = sum(null$rate_id == "lit2"),
            null_lit3 = sum(null$rate_id == "lit3"), null_lit4 = sum(null$rate_id == "lit4"), null_r1 = sum(null$rate_id == "r1"),
            null_i11 = sum(null$interval_days == 11), null_i26 = sum(null$interval_days == 26), null_i70 = sum(null$interval_days == 70),
            cal_s = nrow(cal_s), cal_t = nrow(cal_t), d8_null_s = nrow(d8_null), d8_gain_per_form = n_gain,
            d8_crossed_b7b_per_form = nrow(gain(paste0(forms[1L], "+B7b"))), d8_crossed_ol2_per_form = nrow(gain(paste0(forms[2L], "+O-L2"))),
            d8_references = nrow(refs), modes_sample = nrow(sample), modes_chr = sum(sample$class == "chr"), modes_null = sum(sample$class == "null"),
            modes_other = sum(sample$class == "other"), modes_per_variant = modes_n,
            pilot_cal_s = nrow(finish(both_arms(pilot_ds, "CAL-S", "L2-S-cal"))), pilot_cal_t = nrow(finish(both_arms(pilot_ds, "CAL-T", "L2-T-nu5"))),
            pilot_modes = nrow(pilot_modes), pilot_only = nrow(pilot_s), before_de8 = before,
            de8_per_form = de8_all - nrow(null) - sum(null$rate_id != "r1") - n_gain)
  chk <- data.frame(item = names(KD5T$plan), plan = unname(KD5T$plan), table = unname(have[names(KD5T$plan)]), stringsAsFactors = FALSE)
  chk$status <- ifelse(chk$plan == chk$table, "PASS", "FAIL")
  per_rate <- table(sample$rate_id)
  chk <- rbind(chk, data.frame(item = paste0("modes sample, ", names(per_rate)), plan = 28, table = as.integer(per_rate),
                               status = ifelse(as.integer(per_rate) == 28L, "PASS", "FAIL"), stringsAsFactors = FALSE))
  chk
}

write_stage <- function(tabs, extra_inputs = character(0), lists = list()) {
  dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
  for (t in names(tabs)) kn_run2_write_tsv(tabs[[t]], file.path(out_dir, paste0(t, ".tsv")))
  for (l in names(lists)) writeLines(lists[[l]], file.path(out_dir, paste0(l, ".txt")))
  keys <- c("kind", "purpose", "method", "arm", "variant", "rate_id")
  task_tabs <- names(tabs)[vapply(tabs, function(t) all(keys %in% names(t)), NA)]           # the task tables (not the modes sample)
  counts <- do.call(rbind, lapply(task_tabs, function(t) cbind(table = t, kn_run2_counts(tabs[[t]], by = keys))))
  kn_run2_write_tsv(counts, file.path(out_dir, sprintf("d5_tables_counts_%s.tsv", stage)))
  kn_run2_write_tsv(chk, file.path(out_dir, sprintf("d5_tables_check_%s.tsv", stage)))
  ins <- c(file.path(tdir, c("datasets.tsv", "populations.tsv")), extra_inputs,
           file.path(KN_STUDY, "R", c("kn_d5_make_tables_Ver2.R", "kn_d5t_tie_lib.R", "kn_d5_lib.R", "kn_run2_lib.R", "kn_measures.R", "kn_split_guard.R")))
  outs <- c(file.path(out_dir, c(paste0(names(tabs), ".tsv"), if (length(lists)) paste0(names(lists), ".txt"),
                                 sprintf("d5_tables_counts_%s.tsv", stage), sprintf("d5_tables_check_%s.tsv", stage))))
  mf <- data.frame(role = c(rep("input", length(ins)), rep("output", length(outs))),
                   file = sub(paste0("^", KN_STUDY, "/"), "", c(ins, outs)),
                   sha256 = vapply(c(ins, outs), kn_run2_sha256, ""), stringsAsFactors = FALSE)
  kn_run2_write_tsv(mf, file.path(out_dir, sprintf("d5_tables_manifest_%s.tsv", stage)))
  print(mf, row.names = FALSE)
}

task_list <- function(tab, ids, variant) {
  t <- tab$task[tab$dataset_id %in% ids & tab$variant == variant]
  paste(kn_run2_compress(sort(t)), collapse = ",")
}

# ---- the counts, before anything is written ----
sample_check <- modes_sample(function(d) rep(TRUE, nrow(d)))
chk <- count_check(sample_check)
print(chk, row.names = FALSE)
if (length(attr(sample_check, "short"))) cat("modes cells short of data sets (every record ok):", paste(attr(sample_check, "short"), collapse = "; "), "\n")
if (any(chk$status == "FAIL")) { cat("FAIL: a count of design/D5_L2.md 10.1 is not reproduced; nothing written\n"); quit(status = 1L) }
cat("all counts of design/D5_L2.md 10.1 reproduced\n")
if (stage == "check") quit(status = 0L)

if (stage == "cal") {
  cal <- finish(c(both_arms(null, "CAL-S", "L2-S-cal"), unlist(lapply(paste0("L2-T-nu", KD5$nu_grid), function(v) both_arms(null, "CAL-T", v)), recursive = FALSE)))
  pilot_ds <- first_in_cells(null, c("rate_id", "interval_days"), KD5T$n_pilot_cal, "D5|pilot|")
  pilot_s <- first_in_cells(chr[chr$rate_id %in% KD5T$pilot_rates_s, , drop = FALSE], c("rate_id", "interval_days"), KD5T$n_pilot_s, "D5|pilot|")
  ponly <- finish(list(rows_of(pilot_s, "pilot", "oracle", "L2-S-pilot")))
  lists <- list(d5_pilot_cal_S = task_list(cal, pilot_ds$dataset_id, "L2-S-cal"), d5_pilot_cal_T = task_list(cal, pilot_ds$dataset_id, "L2-T-nu5"),
                d5_pilot_only = paste(kn_run2_compress(ponly$task), collapse = ","))
  stopifnot(nrow(cal) == KD5T$plan[["cal_s"]] + KD5T$plan[["cal_t"]], nrow(ponly) == KD5T$plan[["pilot_only"]],
            sum(cal$dataset_id %in% pilot_ds$dataset_id & cal$variant == "L2-S-cal") == KD5T$plan[["pilot_cal_s"]],
            sum(cal$dataset_id %in% pilot_ds$dataset_id & cal$variant == "L2-T-nu5") == KD5T$plan[["pilot_cal_t"]])
  write_stage(list(tasks_d5_cal = cal, tasks_d5_pilot_only = ponly), lists = lists)
}

if (stage == "modes") {
  smp <- modes_sample(e2_ok)
  if (length(attr(smp, "short"))) { cat("FAIL: modes cells without enough data sets whose default fit is ok:", paste(attr(smp, "short"), collapse = "; "), "\n"); quit(status = 1L) }
  stopifnot(nrow(smp) == KD5T$plan[["modes_sample"]])
  mm <- finish(both_arms(smp, "D8-modes", "MM-default"))
  pm <- first_in_cells(transform(smp, class = "all"), "rate_id", KD5T$n_pilot_modes, "D8|modes|")
  mdef <- mm[mm$arm %in% c("default", "both"), , drop = FALSE]
  lists <- list(d5_pilot_modes = task_list(mdef, pm$dataset_id, "MM-default"))
  stopifnot(nrow(mm) == KD5T$plan[["modes_per_variant"]], length(kn_run2_expand(lists$d5_pilot_modes)) == KD5T$plan[["pilot_modes"]])
  smp_out <- smp[, c("dataset_id", "population_id", "condition_id", "set", "split", "base_seed", "rate_id", "generator", "design_id",
                     "interval_days", "depth", "group", "class", "modes_order")]
  write_stage(list(tasks_d5_modes_default = mm, d5_modes_sample = smp_out), lists = lists)
}

if (stage == "d8") {
  design_root <- Sys.getenv("KN_D5_DESIGN_ROOT", KN_STUDY)
  fz <- kn_d5_frozen(study = design_root)
  if (is.null(fz)) { cat("FAIL: no frozen calibration (", KD5$calibration_file, "): the d8 tables come after the freeze\n", sep = ""); quit(status = 1L) }
  # Ver2 (log/D7.md F9): no d8 table before the main session tied the frozen values to their ledger rows
  old_mf <- file.path(out_dir, "d5_tables_manifest_d8.tsv")
  if (file.exists(old_mf) && !any(basename(utils::read.delim(old_mf, stringsAsFactors = FALSE, colClasses = "character", quote = "")$file) == "kn_d5_make_tables_Ver2.R")) {
    cat("FAIL:", old_mf, "was written by another maker (D8 fits may exist from its tables): tell the main session; nothing written\n"); quit(status = 1L)
  }
  tie_problems <- kd5t_tie_problems(design_root)
  if (length(tie_problems)) { for (p in tie_problems) cat("TIE REFUSED:", p, "\n"); cat("FAIL: the ledger tie does not hold; nothing written\n"); quit(status = 1L) }
  cat(sprintf("ledger tie %s holds (sha256 %s)\n", KD5TIE$file, digest::digest(file = file.path(design_root, KD5TIE$file), algo = "sha256")))
  smp_file <- file.path(out_dir, "d5_modes_sample.tsv")
  if (!file.exists(smp_file)) { cat("FAIL: no modes sample (run the modes stage first):", smp_file, "\n"); quit(status = 1L) }
  kn_run2_assert_guard()
  smp_ids <- kn_dev_rows(utils::read.delim(smp_file, stringsAsFactors = FALSE))$dataset_id
  smp <- two[match(smp_ids, two$dataset_id), , drop = FALSE]                    # the full rows of the sampled data sets
  if (anyNA(smp$dataset_id) || nrow(smp) != KD5T$plan[["modes_sample"]]) { cat("FAIL: the modes sample does not name", KD5T$plan[["modes_sample"]], "two-time-point development data sets\n"); quit(status = 1L) }
  forms <- c(if (identical(fz$tau_status, "calibrated")) "L2-S", if (identical(fz$nu_status, "calibrated")) paste0("L2-T-nu", fz$nu))
  if (!length(forms)) { cat("FAIL: neither form is calibratable (design/D5_L2.md 7.3: stop for Tao)\n"); quit(status = 1L) }
  gain <- function(v, purpose) list(rows_of(chr_gain, purpose, "oracle", v), rows_of(chr_main, purpose, "default", v))
  rows <- c(if ("L2-S" %in% forms) both_arms(null, "D8-null", "L2-S"),
            unlist(lapply(forms, function(f) c(gain(f, "D8-gain"), gain(paste0(f, "+B7b"), "D8-crossed"), gain(paste0(f, "+O-L2"), "D8-crossed"))), recursive = FALSE))
  d8 <- finish(rows)
  refs <- finish(list(rows_of(chr_main, "D8-ref", "default", "B7b"), rows_of(chr_main, "D8-ref", "default", "O-L2")))
  mf <- finish(unlist(lapply(paste0(KD5$modes_prefix, forms), function(v) both_arms(smp, "D8-modes", v)), recursive = FALSE))
  n_form <- function(f) sum(d8$variant %in% c(f, paste0(f, c("+B7b", "+O-L2"))) & d8$purpose != "D8-null")
  stopifnot(nrow(refs) == KD5T$plan[["d8_references"]], nrow(mf) == length(forms) * KD5T$plan[["modes_per_variant"]],
            all(vapply(forms, n_form, 0L) == 3L * KD5T$plan[["d8_gain_per_form"]]),
            sum(d8$purpose == "D8-null") == if ("L2-S" %in% forms) KD5T$plan[["d8_null_s"]] else 0L)
  cat(sprintf("frozen calibration %s: forms %s\n", substr(fz$sha256, 1L, 12L), paste(forms, collapse = ", ")))
  # fix round 1 (log/D7.md F2, main session's ruling): a small pilot for each of the three tables, rows of the production
  # table (kept), in the order of the hexadecimal SHA-256 of `karst_next|D5|pilot|<row id>`: the first ceiling(10 / v) rows of
  # each of its v variants (about 10 rows per table). An addition to note 10.3.
  pilot_rows <- function(tab) {
    k <- ceiling(KD5T$n_pilot_d8 / length(unique(tab$variant)))
    key <- sha_hex(paste0("D5|pilot|", tab$row_id))
    pick <- unlist(lapply(split(seq_len(nrow(tab)), tab$variant), function(i) utils::head(i[order(key[i], method = "radix")], k)), use.names = FALSE)
    paste(kn_run2_compress(tab$task[pick]), collapse = ",")
  }
  lists <- list(d5_pilot_d8 = pilot_rows(d8), d5_pilot_ref = pilot_rows(refs), d5_pilot_modes_forms = pilot_rows(mf))
  cat(sprintf("pilot rows: d8 %d, references %d, modes forms %d\n", length(kn_run2_expand(lists$d5_pilot_d8)), length(kn_run2_expand(lists$d5_pilot_ref)),
              length(kn_run2_expand(lists$d5_pilot_modes_forms))))
  write_stage(list(tasks_d5_d8 = d8, tasks_d5_d8_ref = refs, tasks_d5_modes_forms = mf), extra_inputs = c(file.path(design_root, KD5$calibration_file), file.path(design_root, KD5TIE$file), smp_file),
              lists = lists)
}
cat("done:", stage, "\n")
