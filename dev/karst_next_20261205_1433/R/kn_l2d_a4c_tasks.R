# kn_l2d_a4c_tasks.R -- the frame of stage 2 of amendment 4 (line L2d) and its fit task tables: check, timing and main; new fits are U1, alfak-dev and alfak-main.
# Specification: PLAN_L2d_AMENDMENT_4_r4.md (sha256 e94b702674d092046305d21fe17967eac7b1c42a19e748566e5eefcca1a073b5) 3.19, 6.1 to 6.3.
# Originals of the blocks: readers kn_l2s6_read_tsv and kn_l2a4_read_frame, task rows kn_l2s6_task_rows / kn_l2a4_alfak_table and the manifest kn_l2a4_manifest of R/kn_l2d_a4o_tasks.R
# (sha256 46e84a29...); the data-set frame (join of rates, columns, rate and group checks) is kn_l2cf_rows of R/kn_l2d_cpl_fit_tasks_Ver3.R (sha256 c40b474e...). The 40 data sets and the
# check rows are new. Full hashes of the originals: log/L2D_A4_2.1a.md.
#
#   Rscript R/kn_l2d_a4c_tasks.R fit --l2d-root DIR --stagec-root DIR --s3-root DIR [--out DIR]
#     --l2d-root     results_hpc/l2d/l2d_a4cpl_<date>
#     --stagec-root  stage C's label folder (read only): <it>/tables/{l2d_cpl_datasets,l2d_cpl_populations}.tsv (development rows, through the guard), its manifest, its check table
#     --s3-root      stage 3's label folder (read only): <it>/tables/tasks_l2d_check.tsv (development rows, through the guard)
#   Writes <out>/tasks_l2d_a4c_fit_<check|timing|main>_<u1|alfak_dev|alfak_main>.tsv and run2_tables_manifest.tsv; nothing is overwritten.
# Setup order of rule 1 (PLAN_Ver5 5): kn_boot_guard first, packages and sources, kn_split_guard_start() LAST; kn_run2_assert_guard() before every read.
# The forecast task maker and the check scripts source this file for its functions; sourcing runs nothing.

# For a file or test that sources this one (it has set KN_STUDY): the definitions needed here. Run as a script, this block is skipped and the script
# block at the end sources everything in the order of rule 1 (kn_boot_guard first; kn_run2_lib.R before any file that needs it when it is sourced).
if (!identical(basename(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "kn_l2d_a4c_tasks.R")) {
  if (!exists("KL2A4C", inherits = FALSE)) source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_l2d_a4c_settings.R"))
}

# stage C's data-set and population tables (read through the split guard only; they stand here, not in the settings file, which calls no guard)
.kn_a4c_stagec_design <- c("l2d_cpl_datasets.tsv", "l2d_cpl_populations.tsv")
kn_a4c_stop <- function(msg, stop = "S-A4-2") base::stop(structure(class = c("kn_a4c_stop", "error", "condition"), list(message = sprintf("stop %s: %s", stop, msg), call = NULL, stop = stop)))
kn_a4c_say <- function(...) cat(sprintf(...), "\n", sep = "")
# TRUE only in tests on small made-up tables: the counts of the settings are then not asserted (no shell script passes these variables into a task or a job).
kn_a4c_small <- function() identical(Sys.getenv("KN_L2D_TEST"), "1") && identical(Sys.getenv("KN_L2D_TEST_SMALL"), "1")
kn_a4c_chk <- function(cond, msg, stop = "S-A4-2") if (!isTRUE(cond)) kn_a4c_stop(msg, stop)
# An asserted count of the settings.
kn_a4c_count <- function(what, got, want) {
  if (got < 1L) kn_a4c_stop(sprintf("%s: nothing (%d expected)", what, want))
  if (!kn_a4c_small() && got != want) kn_a4c_stop(sprintf("%s: %d, expected %d", what, got, want))
  invisible(got)
}
# A path with its links resolved as far as it exists.
kn_a4c_full_path <- function(path) if (file.exists(path)) normalizePath(path) else if (identical(dirname(path), path)) path else file.path(kn_a4c_full_path(dirname(path)), basename(path))
# No script of this stage writes below a folder that is only read: stage C's label, stage 3's label, package E's run2.
kn_a4c_write_ok <- function(dir) {
  parts <- strsplit(kn_a4c_full_path(dir), "/", fixed = TRUE)[[1L]]
  if (any(parts %in% c(KL2A4C$data_label, KL2A4C$s3_label, "run2", ".."))) stop(sprintf("refused: a write below stage C's, stage 3's or package E's folder, or a path with `..`: %s", dir), call. = FALSE)
  invisible(dir)
}
# The label of a --l2d-root folder (its last part); a label of another stage, and a folder below a read folder, are refused.
kn_a4c_label_of_root <- function(root) {
  lab <- basename(sub("/+$", "", root))
  if (!grepl(KL2A4C$label_re, lab)) stop(sprintf("refused: %s is not a label folder of stage 2 of amendment 4 (%s)", root, KL2A4C$label_re), call. = FALSE)
  kn_a4c_write_ok(root)
  lab
}
kn_a4c_named_root <- function(root, label, what) {
  if (is.null(root) || !identical(basename(sub("/+$", "", root)), label)) stop(sprintf("refused: %s is not the folder %s", what, label), call. = FALSE)
  if (!dir.exists(root)) stop(sprintf("refused: %s does not exist: %s", what, root), call. = FALSE)
  sub("/+$", "", root)
}
kn_a4c_refuse <- function(argv) {
  if (any(argv %in% c("--supersede", "--force")) || nzchar(Sys.getenv("KN_SUPERSEDE", ""))) stop("refused: --supersede, --force and KN_SUPERSEDE are not accepted: a label is never overwritten", call. = FALSE)
  invisible(TRUE)
}
# ---- readers (guarded) --------------------------------------------------------------------------------------------------------
# A table with a `split` column: the development rows only, every column as text.
kn_a4c_read_split <- function(f) {
  kn_run2_assert_guard()
  if (!file.exists(f)) kn_a4c_stop(paste("the table is missing:", f))
  x <- utils::read.delim(f, stringsAsFactors = FALSE, quote = "", comment.char = "", colClasses = "character", na.strings = "NA")
  x <- kn_dev_rows(x)
  for (cn in intersect(c("task", "n_tp"), names(x))) x[[cn]] <- as.integer(x[[cn]])
  for (cn in intersect(c("beta_own", "beta_fit", "beta_forecast", "cutoff_day", "beta", "interval_days", "depth"), names(x))) x[[cn]] <- as.numeric(x[[cn]])
  x
}
# A table without a `split` column.
kn_a4c_read_plain <- function(f) {
  kn_run2_assert_guard()
  if (!file.exists(f)) kn_a4c_stop(paste("the table is missing:", f))
  hd <- strsplit(readLines(f, n = 1L, warn = FALSE), "\t", fixed = TRUE)[[1L]]
  if ("split" %in% hd) kn_a4c_stop(sprintf("%s has a `split` column: it must be read through the guard", basename(f)))
  utils::read.delim(f, stringsAsFactors = FALSE, quote = "", comment.char = "", colClasses = "character", na.strings = "NA")
}
# The sha256 of stage C's tables against stage C's own manifest. `name_col`, `sha_col`: the manifest's columns.
kn_a4c_against_manifest <- function(manifest, files, name_col, sha_col = "sha256") {
  m <- kn_a4c_read_plain(manifest)
  if ("role" %in% names(m)) m <- m[m$role == "output", , drop = FALSE]
  kn_a4c_chk(all(c(name_col, sha_col) %in% names(m)), sprintf("%s lacks the column %s or %s", basename(manifest), name_col, sha_col))
  for (f in files) {
    i <- which(basename(m[[name_col]]) == basename(f))
    kn_a4c_chk(length(i) == 1L, sprintf("%s does not name %s exactly once", basename(manifest), basename(f)))
    kn_a4c_chk(identical(kn_run2_sha256(f), m[[sha_col]][i]), sprintf("%s differs from the sha256 of stage C's manifest", basename(f)))
  }
  invisible(length(files))
}
# ---- the frame ----------------------------------------------------------------------------------------------------------------
# `ds`, `pops`: development rows of stage C's data-set and population tables. One row per data set with beta_own, level, event, set and group.
kn_a4c_frame <- function(ds, pops) {
  need <- c("dataset_id", "population_id", "base_seed", "condition_id", "set", "rate_id", "generator", "design_id", "split", "cutoff_day", "n_tp", "stage", "group", "cpl_level_id", "interval_days", "depth")
  miss <- setdiff(need, names(ds)); kn_a4c_chk(!length(miss), sprintf("the data-set table lacks: %s", paste(miss, collapse = ", ")))
  x <- kn_run2_join_rates(ds, pops)
  kn_a4c_chk(!anyDuplicated(x$dataset_id), "a data set id is in the table twice")
  kn_a4c_chk(all(x$n_tp == 2L), "a data set of the table is not a two-time-point data set")
  kn_a4c_chk(all(x$rate_id == KL2A4C$rate_id), "a data set of the table has another rate than lit2")
  kn_a4c_chk(all(x$generator %in% KL2A4C$generators), "a data set has another generator than the two simulators")
  kn_a4c_chk(all(x$group %in% KL2A4C$groups) && all(grepl(KL2A4C$condition_re, x$condition_id)), "a condition or a group is not one of stage C")
  x$level <- sub(KL2A4C$condition_re, "\\1", x$condition_id)
  x$event <- grepl("-chr-x2$", x$condition_id)
  x$set_id <- ifelse(x$level == KL2A4C$twin, KL2A4C$twin, ifelse(x$event, paste0(x$level, "_chr"), x$level))
  kn_a4c_count("data sets of stage C's table", nrow(x), KL2A4C$n_datasets)
  kn_a4c_count("base seeds of stage C's table", length(unique(x$base_seed)), KL2A4C$n_base_seeds)
  x[order(x$dataset_id, method = "radix"), , drop = FALSE]
}
# 3.19: the first bases by SHA-256 of `L2A|timing|<base_seed>` among the base seeds other than slot 1's occupant; KARST's simulator; the five levels and both event conditions; the two
# intervals at 220 cells; no twin. Returns list(bases, ids).
kn_a4c_timing_sets <- function(frame) {
  slot1 <- unique(frame$base_seed[frame$stage == KL2A4C$first_stage])
  kn_a4c_chk(length(slot1) == 1L, sprintf("stage C's table marks %d base seeds as slot 1, not one", length(slot1)))
  rest <- setdiff(unique(as.character(frame$base_seed)), as.character(slot1))
  h <- vapply(rest, function(s) digest::digest(enc2utf8(paste0(KL2A4C$timing_prefix, s)), algo = "sha256", serialize = FALSE), "")
  kn_a4c_chk(length(rest) >= KL2A4C$timing_n_bases, "fewer base seeds than the timing batch takes")
  bases <- unname(rest[order(h, method = "radix")][seq_len(KL2A4C$timing_n_bases)])
  i <- as.character(frame$base_seed) %in% bases & frame$generator == KL2A4C$timing_generator & frame$level %in% KL2A4C$levels &
       frame$interval_days %in% KL2A4C$timing_intervals & frame$depth == KL2A4C$timing_depth
  ids <- frame$dataset_id[i]
  kn_a4c_count("data sets of the timing batch", length(ids), KL2A4C$n_timing)
  kn_a4c_chk(!anyDuplicated(frame[i, c("base_seed", "level", "event", "interval_days")]), "two data sets of the timing batch share base seed, level, event condition and interval")
  list(bases = bases, ids = ids)
}
# Package E's check data sets as stage C's own check table holds them (the rows of method karst: the forecast of the stored default fit, each data set in each arm).
kn_a4c_check_sets <- function(tab) {
  x <- tab[tab$method == "karst", , drop = FALSE]
  kn_a4c_chk(nrow(x) > 0L, "stage C's check table holds no karst row")
  x <- x[!duplicated(paste(x$dataset_id, x$arm)), c(KR2$id_fields, "n_tp", "beta_own", "arm"), drop = FALSE]
  kn_a4c_count("check data sets (stage C's check table)", length(unique(x$dataset_id)), KL2A4C$n_check_sets)
  x[order(x$dataset_id, x$arm, method = "radix"), , drop = FALSE]
}
# ---- rows -----------------------------------------------------------------------------------------------------------------------
# Fit rows on the (data set, arm) rows `ds` (id fields, n_tp, beta_own, arm in oracle|default|both). karst: the seed key of the stored default fit (route 1 of the plug-in note 3.4).
kn_a4c_fit_rows <- function(ds, method, variants, purpose) {
  if (!nrow(ds)) return(NULL)
  one <- function(d, a, v) if (nrow(d)) kn_run2_rows(d, "fit", purpose, method, a, v) else NULL
  r <- do.call(rbind, unlist(lapply(variants, function(v) list(one(ds[ds$arm %in% c("default", "both"), , drop = FALSE], "default", v), one(ds[ds$arm == "oracle", , drop = FALSE], "oracle", v))), recursive = FALSE))
  if (method == "karst") r$seed_key <- sprintf("fit|%s|karst|default", r$dataset_id)
  r
}
kn_a4c_both_arms <- function(frame) rbind(cbind(frame, arm = rep("oracle", nrow(frame))), cbind(frame, arm = rep("default", nrow(frame))))
# The plug-in file and purpose of a karst variant; a variant that the settings refuse in this stage stops.
kn_a4c_variant_plugin <- function(variant) {
  if (!(variant %in% KL2A4C$fit_variants_allowed)) stop(sprintf("refused: variant %s is not fitted in this stage (settings: %s)", variant, paste(KL2A4C$fit_variants_allowed, collapse = ", ")), call. = FALSE)
  if (variant == "L2d-U1") KL2A4C$plugin_u1 else if (grepl("-m[1-4]$", variant)) KL2A4C$plugin_modes else KL2A4C$plugin_forms
}
kn_a4c_fit_table_name <- function(kind, member) sprintf("tasks_l2d_a4c_fit_%s_%s.tsv", kind, member)
# The nine fit tables. `frame`: kn_a4c_frame(); `timing`: ids of the timing batch; `check`: kn_a4c_check_sets(); `s3`: stage 3's check table (development rows).
kn_a4c_fit_tables <- function(frame, timing, check, s3, variants = paste0("L2d-", KL2A4C$new_fit_forms)) {
  for (v in variants) kn_a4c_variant_plugin(v)
  u1 <- s3[s3$variant == "L2d-U1" & s3$method == "karst", , drop = FALSE]
  kn_a4c_count("L2d-U1 rows of stage 3's check table", nrow(u1), KL2A4C$n_check_u1)
  u1ds <- u1[, c(KR2$id_fields, "n_tp", "beta_own", "arm"), drop = FALSE]
  chk_u1 <- kn_a4c_fit_rows(u1ds, "karst", "L2d-U1", KL2A4C$plugin_u1[["purpose"]])
  kn_a4c_chk(setequal(chk_u1$row_id, u1$row_id), "the check fits of U1 do not have the ids of stage 3's check rows (their stored records would not be found)")
  tim <- frame[frame$dataset_id %in% timing, , drop = FALSE]; mn <- frame[!(frame$dataset_id %in% timing), , drop = FALSE]
  alf <- function(ds, m) kn_a4c_fit_rows(ds, m, "default", KL2A4C$fit_alfak_purpose)
  kar <- function(ds) do.call(rbind, lapply(variants, function(v) kn_a4c_fit_rows(ds, "karst", v, kn_a4c_variant_plugin(v)[["purpose"]])))
  out <- list(check = list(alfak_dev = alf(check, "alfak-dev"), alfak_main = alf(check, "alfak-main"), u1 = chk_u1),
              timing = list(u1 = kar(kn_a4c_both_arms(tim)), alfak_dev = alf(kn_a4c_both_arms(tim), "alfak-dev"), alfak_main = alf(kn_a4c_both_arms(tim), "alfak-main")),
              main = list(u1 = kar(kn_a4c_both_arms(mn)), alfak_dev = alf(kn_a4c_both_arms(mn), "alfak-dev"), alfak_main = alf(kn_a4c_both_arms(mn), "alfak-main")))
  for (kind in names(out)) for (m in names(out[[kind]])) {
    t <- out[[kind]][[m]]; t <- kn_run2_finish(list(t))
    kn_a4c_count(sprintf("rows of the %s %s fit table", kind, m), nrow(t), KL2A4C$fit_counts[[kind]][[m]])
    kn_a4c_chk(all(ifelse(t$arm %in% c("default", "both"), t$beta_fit == KL2A4C$beta_default, t$beta_fit == t$beta_own)), "a beta_fit is neither 5e-5 (default arm) nor the population's own rate (oracle arm)")
    if (kind != "check") kn_a4c_chk(all(t$dataset_id %in% if (kind == "timing") timing else mn$dataset_id), sprintf("a row of the %s table is on a data set of another batch", kind))
    out[[kind]][[m]] <- t
  }
  ids <- unlist(lapply(c("timing", "main"), function(k) unlist(lapply(out[[k]], function(t) t$row_id))))
  kn_a4c_chk(!anyDuplicated(ids), "a fit id is in two tables")
  if (!kn_a4c_small()) kn_a4c_chk(nrow(out$timing$u1) + nrow(out$main$u1) == KL2A4C$totals[["u1_fits"]] &&
                                  sum(vapply(out[c("timing", "main")], function(z) nrow(z$alfak_dev) + nrow(z$alfak_main), 0L)) == KL2A4C$totals[["alfak_fits"]], "the totals of the new fits are not 3,960 and 7,920")
  out
}
# The manifest the submit script reads: one `output` row per table (file tables/<name>) and the `input` rows.
kn_a4c_manifest <- function(outputs, inputs, f) {
  rows <- rbind(data.frame(role = "output", file = file.path("tables", basename(outputs)), sha256 = vapply(outputs, kn_run2_sha256, ""), stringsAsFactors = FALSE),
                data.frame(role = "input", file = inputs, sha256 = vapply(inputs, kn_run2_sha256, ""), stringsAsFactors = FALSE))
  rownames(rows) <- NULL
  kn_run2_write_tsv(rows, f)
  invisible(rows)
}
# Stage C's tables, checked against its manifest, and the frame.
kn_a4c_stagec_frame <- function(stagec) {
  td <- file.path(stagec, "tables")
  files <- file.path(td, .kn_a4c_stagec_design)
  for (f in files) kn_a4c_chk(file.exists(f), paste("the table is missing:", f))
  kn_a4c_against_manifest(file.path(td, KL2A4C$stagec_manifest), files, "table")
  list(frame = kn_a4c_frame(kn_a4c_read_split(files[1L]), kn_a4c_read_split(files[2L])), inputs = c(file.path(td, KL2A4C$stagec_manifest), files))
}
kn_a4c_stagec_check <- function(stagec) {
  td <- file.path(stagec, "tables"); f <- file.path(td, KL2A4C$stagec_check_table)
  kn_a4c_chk(file.exists(f), paste("the table is missing:", f))
  kn_a4c_against_manifest(file.path(td, KL2A4C$stagec_fc_manifest), f, "file")
  list(check = kn_a4c_check_sets(kn_a4c_read_split(f)), inputs = c(file.path(td, KL2A4C$stagec_fc_manifest), f))
}
kn_a4c_tasks_main <- function(argv) {
  kn_a4c_refuse(argv)
  opt <- function(k) if (k %in% argv) argv[match(k, argv) + 1L] else NULL
  if (!length(argv) || argv[[1L]] != "fit") stop("usage: kn_l2d_a4c_tasks.R fit --l2d-root DIR --stagec-root DIR --s3-root DIR [--out DIR]", call. = FALSE)
  root <- opt("--l2d-root")
  if (is.null(root)) stop("--l2d-root is required", call. = FALSE)
  label <- kn_a4c_label_of_root(root)
  stagec <- kn_a4c_named_root(opt("--stagec-root"), KL2A4C$data_label, "--stagec-root")
  s3root <- kn_a4c_named_root(opt("--s3-root"), KL2A4C$s3_label, "--s3-root")
  out <- if (is.null(opt("--out"))) file.path(root, "tables") else opt("--out")
  kn_a4c_write_ok(out)
  files <- unlist(lapply(names(KL2A4C$fit_counts), function(k) file.path(out, kn_a4c_fit_table_name(k, names(KL2A4C$fit_counts[[k]])))))
  man <- file.path(out, "run2_tables_manifest.tsv")
  if (any(file.exists(c(files, man)))) stop(sprintf("refused: %s exists already (a table of a label is never overwritten)", c(files, man)[file.exists(c(files, man))][1L]), call. = FALSE)
  f <- kn_a4c_stagec_frame(stagec)
  cs <- kn_a4c_stagec_check(stagec)
  s3f <- file.path(s3root, "tables", KL2A4C$s3_check_table)
  s3 <- kn_a4c_read_split(s3f)
  tm <- kn_a4c_timing_sets(f$frame)
  tabs <- kn_a4c_fit_tables(f$frame, tm$ids, cs$check, s3)
  kn_a4c_say("L2d a4 cpl fit tables (%s), label %s: %d data sets, %d base seeds; timing batch base seeds %s, %d data sets; check data sets %d",
             KL2A4C$version, label, nrow(f$frame), length(unique(f$frame$base_seed)), paste(tm$bases, collapse = " and "), length(tm$ids), length(unique(cs$check$dataset_id)))
  for (k in names(tabs)) for (m in names(tabs[[k]])) {
    fn <- file.path(out, kn_a4c_fit_table_name(k, m)); kn_run2_write_tsv(tabs[[k]][[m]], fn)
    kn_a4c_say("task table %s: %d rows (%s)", basename(fn), nrow(tabs[[k]][[m]]), paste(names(table(tabs[[k]][[m]]$arm)), as.integer(table(tabs[[k]][[m]]$arm)), sep = " ", collapse = ", "))
  }
  kn_a4c_manifest(files, c(f$inputs, cs$inputs, s3f), man)
  invisible(0L)
}
local({
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  if (!is.na(this) && identical(basename(this), "kn_l2d_a4c_tasks.R")) {
    Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
    source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) kn_guard first
    suppressPackageStartupMessages(library(digest))                                   # (2) packages and sources
    for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_l2d_a4c_settings.R")) source(file.path(Sys.getenv("KN_STUDY"), "R", f))
    argv <- commandArgs(trailingOnly = TRUE)
    kn_split_guard_start()                                                             # (3) the guard, LAST
    if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)
    quit(status = kn_a4c_tasks_main(argv))
  }
})
