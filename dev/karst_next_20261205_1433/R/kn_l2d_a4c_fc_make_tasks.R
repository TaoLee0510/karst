# kn_l2d_a4c_fc_make_tasks.R -- the forecast task tables of stage 2 of amendment 4 (line L2d): check, timing, main, the probe and the one more run of the node rule.
# Specification: PLAN_L2d_AMENDMENT_4_r4.md (sha256 e94b702674d092046305d21fe17967eac7b1c42a19e748566e5eefcca1a073b5) 3.19, 6.3, stage 2 step table; design/D2d_COUPLING_FC_r4.md 6 (the probe).
# Originals: the manifest and the guarded readers follow R/kn_l2d_a4o_fc_make_tasks_Ver2.R (sha256 661db09e...); the probe draw is kl2f_probe_pick of R/kn_l2d_cpl_fc_lib_Ver3.R (sha256 46138f1f...)
# with this stage's eligibility; the frame, the check data sets and the counts are R/kn_l2d_a4c_tasks.R. Full hashes: log/L2D_A4_2.1a.md.
#
#   Rscript R/kn_l2d_a4c_fc_make_tasks.R fc    --l2d-root DIR --stagec-root DIR [--out DIR]     check, timing and main tables and the manifest (reads no record)
#   Rscript R/kn_l2d_a4c_fc_make_tasks.R probe --l2d-root DIR --stagec-root DIR [--out DIR]     the probe table (R_LIBS = lib_l2d_form3: it opens fit records)
#   Rscript R/kn_l2d_a4c_fc_make_tasks.R rerun --l2d-root DIR [--out DIR]                       the rows of check 2 that need one more run on the stored side's kind of node
# Setup order of rule 1: kn_boot_guard first, packages and sources, kn_split_guard_start() LAST; kn_run2_assert_guard() before every read. Nothing is overwritten.

# For a file or test that sources this one (it has set KN_STUDY): the definitions needed here. Run as a script, this block is skipped and the script
# block at the end sources everything in the order of rule 1 (kn_boot_guard first; kn_run2_lib.R before any file that needs it when it is sourced).
if (!identical(basename(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "kn_l2d_a4c_fc_make_tasks.R")) {
  if (!exists("kn_a4c_stop", mode = "function")) source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_l2d_a4c_tasks.R"))
  if (!exists("kn_a4c_fc_rows", mode = "function")) source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_l2d_a4c_fc_lib.R"))
}

# The forecast tables of mode fc. `frame`: kn_a4c_frame(); `timing`: ids; `check`: kn_a4c_check_sets().
kn_a4c_fc_tables <- function(frame, timing, check) {
  check$group <- "check"
  tim <- kn_a4c_both_arms(frame[frame$dataset_id %in% timing, , drop = FALSE]); mn <- kn_a4c_both_arms(frame[!(frame$dataset_id %in% timing), , drop = FALSE])
  all2 <- kn_a4c_both_arms(frame)
  forms <- function() {
    new <- lapply(paste0("F-L2d-", KL2A4C$new_fit_forms), function(v) kn_a4c_fc_rows(mn, "karst", v))
    stored <- lapply(paste0("F-L2d-", KL2A4C$stored_forms), function(v) kn_a4c_fc_rows(all2[all2$arm == "default", , drop = FALSE], "karst", v))   # their oracle forecasts exist in stage C
    c(new, stored)
  }
  out <- list(
    check_alfak_dev = list(kn_a4c_fc_rows(check, "alfak-dev", check = TRUE)), check_alfak_main = list(kn_a4c_fc_rows(check, "alfak-main", check = TRUE)),
    check_neutral = list(kn_a4c_fc_rows(check, "ref_neutral", check = TRUE)),
    timing_u1 = list(kn_a4c_fc_rows(tim, "karst", "F-L2d-U1")), timing_alfak_dev = list(kn_a4c_fc_rows(tim, "alfak-dev")), timing_alfak_main = list(kn_a4c_fc_rows(tim, "alfak-main")),
    timing_neutral = list(kn_a4c_fc_rows(tim, "ref_neutral")),
    main_forms = forms(), main_alfak_dev = list(kn_a4c_fc_rows(mn, "alfak-dev")), main_alfak_main = list(kn_a4c_fc_rows(mn, "alfak-main")), main_neutral = list(kn_a4c_fc_rows(mn, "ref_neutral")))
  out <- stats::setNames(lapply(names(out), function(n) kn_a4c_fc_finish(out[[n]], n)), names(out))
  want <- list(check_alfak_dev = c("check", "alfak_dev"), check_alfak_main = c("check", "alfak_main"), check_neutral = c("check", "neutral"),
               timing_u1 = c("timing", "u1"), timing_alfak_dev = c("timing", "alfak_dev"), timing_alfak_main = c("timing", "alfak_main"), timing_neutral = c("timing", "neutral"),
               main_forms = c("main", "forms"), main_alfak_dev = c("main", "alfak_dev"), main_alfak_main = c("main", "alfak_main"), main_neutral = c("main", "neutral"))
  for (n in names(out)) kn_a4c_count(sprintf("rows of the %s forecast table", n), nrow(out[[n]]), KL2A4C$fc_counts[[want[[n]][1L]]][[want[[n]][2L]]])
  ids <- unlist(lapply(out, function(t) t$row_id)); kn_a4c_chk(!anyDuplicated(ids), "a forecast id is in two tables")
  if (!kn_a4c_small()) {
    f <- function(ns) sum(vapply(out[ns], nrow, 0L))
    kn_a4c_chk(f(c("timing_u1", "main_forms")) == KL2A4C$totals[["form_fc"]] && f(c("timing_alfak_dev", "timing_alfak_main", "main_alfak_dev", "main_alfak_main")) == KL2A4C$totals[["alfak_fc"]] &&
               f(c("timing_neutral", "main_neutral")) == KL2A4C$totals[["neutral_fc"]], "the totals of the forecasts are not 13,860, 7,920 and 3,960")
  }
  out
}
# FC 6's draw: per event-free level the first `probe_per_level` in the order of SHA-256(prefix + set|dataset_id), then with the event, then of the twin. `elig`: dataset_id, set_id.
kn_a4c_probe_pick <- function(elig) {
  elig$hash <- vapply(seq_len(nrow(elig)), function(i) digest::digest(enc2utf8(paste0(KL2A4C$probe_prefix, elig$set_id[i], "|", elig$dataset_id[i])), algo = "sha256", serialize = FALSE), "")
  elig <- elig[order(elig$hash, method = "radix"), , drop = FALSE]
  c(unlist(lapply(KL2A4C$levels, function(l) utils::head(elig$dataset_id[elig$set_id == l], KL2A4C$probe_per_level))),
    utils::head(elig$dataset_id[grepl("_chr$", elig$set_id)], KL2A4C$probe_event), utils::head(elig$dataset_id[elig$set_id == KL2A4C$twin], KL2A4C$probe_twin))
}
# The probe's rows. `tabs`: list(main_forms, timing_u1); `frame` with set_id; `timing`: ids; `fit_ok`: fit ids that are ok with a map; `t_done`: data sets with a stored T record.
kn_a4c_probe_table <- function(tabs, frame, timing, fit_ok, t_done) {
  stored <- tabs$main_forms[tabs$main_forms$variant %in% paste0("F-L2d-", KL2A4C$stored_forms) & tabs$main_forms$arm == "default", , drop = FALSE]
  u1 <- tabs$timing_u1
  ok_of <- function(rows) { by <- split(rows$fit_ids %in% fit_ok, rows$dataset_id); names(by)[vapply(by, all, NA)] }
  elig_t <- intersect(intersect(intersect(ok_of(stored), ok_of(u1)), timing), t_done)
  elig_w <- intersect(intersect(ok_of(stored), frame$dataset_id[frame$set_id == KL2A4C$twin]), t_done)
  elig <- frame[frame$dataset_id %in% c(elig_t, elig_w), c("dataset_id", "set_id"), drop = FALSE]
  kn_a4c_chk(nrow(elig) > 0L, "no data set is eligible for the probe (every fit ok with a map and a stored T record)")
  pick <- kn_a4c_probe_pick(elig)
  sets <- elig$set_id[match(pick, elig$dataset_id)]
  if (!kn_a4c_small()) {
    short <- c(unlist(lapply(KL2A4C$levels, function(l) if (sum(sets == l) < KL2A4C$probe_per_level) l)), if (sum(grepl("_chr$", sets)) < KL2A4C$probe_event) "with the event", if (sum(sets == KL2A4C$twin) < KL2A4C$probe_twin) "the twin")
    kn_a4c_chk(!length(short), paste("the probe lacks data sets of:", paste(short, collapse = ", ")))
  }
  p <- rbind(stored[stored$dataset_id %in% pick, , drop = FALSE], u1[u1$dataset_id %in% pick, , drop = FALSE])
  p$task <- seq_len(nrow(p)); rownames(p) <- NULL
  kn_a4c_count("rows of the probe", nrow(p), KL2A4C$fc_counts$probe[["probe"]])
  kn_a4c_check_fc_table(p, "probe")
  p
}
# ---- files ----------------------------------------------------------------------------------------------------------------------
# The manifest (role, file, sha256) with the rows of the tables just written; kl2f_manifest_update of the sourced library.
kn_a4c_fc_write <- function(tabs, out, man_name = KL2F$manifest) {
  files <- file.path(out, KL2F$tables[names(tabs)])
  if (any(file.exists(files))) stop(sprintf("refused: %s exists already (never overwritten)", files[file.exists(files)][1L]), call. = FALSE)
  for (i in seq_along(tabs)) kn_run2_write_tsv(tabs[[i]], files[i])
  new <- data.frame(role = "output", file = file.path("tables", basename(files)), sha256 = vapply(files, kn_run2_sha256, ""), stringsAsFactors = FALSE)
  rownames(new) <- NULL
  mf <- file.path(out, man_name)
  if (file.exists(mf)) stop(sprintf("refused: %s exists already (never overwritten)", mf), call. = FALSE)
  kn_run2_write_tsv(kl2f_manifest_update(NULL, new), mf)
  for (i in seq_along(tabs)) kn_a4c_say("forecast table %s: %d rows (%s)", basename(files[i]), nrow(tabs[[i]]), paste(names(table(tabs[[i]]$variant)), as.integer(table(tabs[[i]]$variant)), sep = " ", collapse = ", "))
  invisible(files)
}
kn_a4c_fit_ok <- function(files) {
  vapply(files, function(f) {
    if (!file.exists(f) || !file.exists(paste0(f, ".run.tsv"))) return(FALSE)
    kn_run2_assert_guard(); r <- readRDS(f)
    identical(r$status, "ok") && !is.null(r$map)
  }, NA)
}
kn_a4c_fc_make_main <- function(argv) {
  kn_a4c_refuse(argv)
  mode <- if (length(argv)) argv[[1L]] else ""
  if (!(mode %in% c("fc", "probe", "rerun"))) stop("usage: kn_l2d_a4c_fc_make_tasks.R fc|probe|rerun --l2d-root DIR [--stagec-root DIR] [--out DIR]", call. = FALSE)
  opt <- function(k) if (k %in% argv) argv[match(k, argv) + 1L] else NULL
  root <- opt("--l2d-root"); if (is.null(root)) stop("--l2d-root is required", call. = FALSE)
  label <- kn_a4c_label_of_root(root)
  out <- if (is.null(opt("--out"))) file.path(root, "tables") else opt("--out")
  kn_a4c_write_ok(out)
  kn_run2_assert_guard()
  kn_a4c_say("L2d a4 cpl forecast tables %s, label %s", mode, label)
  if (mode == "rerun") {
    rr <- kn_a4c_read_plain(file.path(out, "l2d_a4c_check_fc_rerun_rows.tsv"))
    kn_a4c_chk(nrow(rr) > 0L, "there is no row that needs one more run")
    tabs <- list()
    for (n in unique(rr$table_name)) {
      kn_a4c_chk(n %in% .kn_a4c_check_tables, paste("not a check table:", n))
      src <- kn_a4c_read_split(file.path(out, KL2F$tables[[n]]))
      p <- src[src$row_id %in% rr$row_id[rr$table_name == n], , drop = FALSE]
      kn_a4c_chk(nrow(p) == sum(rr$table_name == n), "a rerun row is not a row of its check table")
      p$write_sub <- "check_rerun"; p$task <- seq_len(nrow(p)); rownames(p) <- NULL
      kn_a4c_check_fc_table(p, paste0("rerun_", n))
      tabs[[paste0("rerun_", n)]] <- p
    }
    kn_a4c_fc_write(tabs, out, "tasks_l2d_a4c_fc_manifest_rerun.tsv")
    return(invisible(0L))
  }
  stagec <- kn_a4c_named_root(opt("--stagec-root"), KL2A4C$data_label, "--stagec-root")
  f <- kn_a4c_stagec_frame(stagec)
  tm <- kn_a4c_timing_sets(f$frame)
  if (mode == "fc") {
    cs <- kn_a4c_stagec_check(stagec)
    kn_a4c_fc_write(kn_a4c_fc_tables(f$frame, tm$ids, cs$check), out)
    return(invisible(0L))
  }
  tabs <- list(main_forms = kn_a4c_read_split(file.path(out, KL2F$tables[["main_forms"]])), timing_u1 = kn_a4c_read_split(file.path(out, KL2F$tables[["timing_u1"]])))
  rows <- rbind(tabs$main_forms[tabs$main_forms$variant %in% paste0("F-L2d-", KL2A4C$stored_forms), ], tabs$timing_u1)
  twin <- f$frame$dataset_id[f$frame$set_id == KL2A4C$twin]
  rows <- rows[rows$arm == "default" | rows$variant == "F-L2d-U1", , drop = FALSE]
  rows <- rows[rows$dataset_id %in% c(tm$ids, twin), , drop = FALSE]
  files <- vapply(seq_len(nrow(rows)), function(i) kn_run2_out_file(if (rows$fit_from[i] == "stagec") stagec else root, list(kind = "fit", method = "karst", rate_id = rows$rate_id[i], row_id = rows$fit_ids[i])), "")
  u <- !duplicated(files)
  okf <- kn_a4c_fit_ok(files[u])
  fit_ok <- rows$fit_ids[u][okf]
  t_file <- file.path(stagec, "forecasts", "ref_true_landscape", KL2A4C$rate_id, paste0(rows$dataset_id, "__fc_targets.rds"))
  t_done <- unique(rows$dataset_id[file.exists(t_file)])
  kn_a4c_say("probe: %d fit(s) looked at, %d ok with a map; %d data set(s) with a stored T record", sum(u), sum(okf), length(t_done))
  p <- kn_a4c_probe_table(tabs, f$frame, tm$ids, fit_ok, t_done)
  kn_a4c_fc_write(list(probe = p), out, "tasks_l2d_a4c_fc_manifest_probe.tsv")
  invisible(0L)
}
local({
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  if (!is.na(this) && identical(basename(this), "kn_l2d_a4c_fc_make_tasks.R")) {
    Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
    source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
    suppressPackageStartupMessages(library(digest))
    for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_e2_lib.R", "kn_l2d_a4c_tasks.R", "kn_l2d_a4c_fc_lib.R")) source(file.path(Sys.getenv("KN_STUDY"), "R", f))
    argv <- commandArgs(trailingOnly = TRUE)
    kn_split_guard_start()                                                             # LAST setup step
    if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)
    quit(status = kn_a4c_fc_make_main(argv))
  }
})
