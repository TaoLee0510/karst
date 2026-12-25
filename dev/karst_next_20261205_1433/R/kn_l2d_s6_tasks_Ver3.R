# Ver3 of kn_l2d_s6_tasks_Ver2.R (sha256 2caa88a20a3c7e95032d0f93930e91ff3c49702a2ad263690f0431a6224f8557), step 6.6b (L2D_6.6b, 2026-12-20): the build constant of G1 filled in with the 64 digits of build_sha256 of lib_l2d_form3 (c6a5380954188a7b814b8c174779086cce6fff0c9372de6c282060d0d8e2f938, from results_hpc/l2d/l2d_s6_build/L2D_BUILD.tsv, sha256 9d282e8ec3f4b8f204386c62ae620784ef97ea91f0202a2da71a9976224c4a4b, job 25565512); every reference to another stage-6 file names that file's latest version; no other change.   # L2D-S6 build constant filled   # L2D-S6 names
# Ver2 (fix round of L2D_6.3 after audit 6.5, log/L2D_6.5.md; R/kn_l2d_s6_tasks.R is unchanged). Every changed line is marked `L2D-S6 fix1`; the marks of Ver1 (`L2D-S6 change`) stay. Changes: file names (Ver2 files), S4 (the m4 starts of U4 that the assertion refuses are left out of the modes table and listed in l2d_s6_modes_refused.tsv).
# L2D-S6 change (begin; replaces lines 1-52 of the original)
# kn_l2d_s6_tasks_Ver3.R -- the frame of stage 3's lists, the fit task tables and the export task table of stage 6 of line L2d (step 6.3, code A).   # L2D-S6 fix1   # L2D-S6 names
# A MARKED COPY of R/kn_l2d_s4_tasks.R (stage 4's task-table code, sha256 84dcb7b9a75747be1aa29999059447b0ed8052b824cd67e8d4ba0935fb7f6b77, the version in force). Every change is marked
# `L2D-S6 change` (one line, or a block between `L2D-S6 change (begin)` and `L2D-S6 change (end)`); every other line is stage 4's, unchanged.
# Specification: design/D2d_U3U4_r2.md (sha256 083f41fe2e9c026d210a9c741d7444028872b622a2863ffdbf9e3ca7a4fdcb27) sections 12, 13 and 15.3; PLAN_L2d_AMENDMENT_3_r3.md (sha256
# fc19a493724ab69c3fc07dc2a222681824271f3236ca2a4216ac1ecc93fa9416) sections 5.3, 6.1, 7 (steps 6.7, 6.8, 6.10) and 13. Tao at S-6a (2026-12-20): the second export under rule (b) of D4 is run beside.
#
#   Rscript R/kn_l2d_s6_tasks_Ver3.R frame  --l2d-root DIR --s3-dir DIR [--hng-list FILE] [--out DIR]   # L2D-S6 fix1   # L2D-S6 names
#   Rscript R/kn_l2d_s6_tasks_Ver3.R tasks  --l2d-root DIR --s3-dir DIR --baseline TABLE [--hng-list FILE] [--out DIR]   # L2D-S6 fix1   # L2D-S6 names
#   Rscript R/kn_l2d_s6_tasks_Ver3.R export --l2d-root DIR --s3-dir DIR --baseline TABLE [--hng-list FILE] [--out DIR]   # L2D-S6 fix1   # L2D-S6 names
#     --l2d-root  results_hpc/l2d/<label>; its last part must match ^l2d_s6_ (stage 6 has one label and never writes anywhere else)
#     --s3-dir    stage 3's tables folder (l2d_s3_select.tsv, l2d_s3_fits.tsv: tables with no `split` column)
#     --baseline  the stage-2 baseline fit task table (read only through kn_split_guard_start)
#     --hng-list  the rows the rule of step 6.0 drew for stratum `hng` (columns dataset_id, rate_id; oracle arm), when it drew any
#     frame   6.1: the counts of stage 3's lists per stratum and arm against the frame of the amendment (576 rows: 476 oracle, 100 default; the check set 30; the pilot rows 546); exit 1 when a count differs (stop S-6b)
#     tasks   the three fit task tables and their manifest: check (30 rows x 5 variants = 150), modes (15 data sets, oracle arm, 3 forms x 4 starts = 180), pilot (546 rows x 3 forms = 1,638, and `hng`)
#     export  the task table of the second export under rule (b) (15.3): one task per stored fit of a new form (576 per form: 1,728, and `hng`), variants L2d-<F>-xb
# What the frame reads: stage 3's selection table and fits table only (no column with a fitted value); the task tables take the data sets of stage 3's rows, so no new selection is made.
# This file is also sourced by R/kn_l2d_s6_checks_Ver2.R's jobs for its functions; sourcing runs nothing.   # L2D-S6 fix1
# Setup order of rule 1 (PLAN_Ver5 5): kn_boot_guard first, packages and sources, kn_split_guard_start() LAST; kn_run2_assert_guard() before every read.

KL2S6 <- list(
  version = "L2d stage 6 tasks Ver1 (design/D2d_U3U4_r2.md 083f41fe)",
  note_sha256 = "083f41fe2e9c026d210a9c741d7444028872b622a2863ffdbf9e3ca7a4fdcb27",
  label_re = "^l2d_s6_[A-Za-z0-9_.-]+$",
  purposes = c(check = "L2d-s6-check", modes = "L2d-s6-modes", pilot = "L2d-s6-pilot", export = "L2d-s6-xb"),
  tables = c(check = "tasks_l2d_s6_check.tsv", modes = "tasks_l2d_s6_modes.tsv", pilot = "tasks_l2d_s6_pilot.tsv", export = "tasks_l2d_s6_export.tsv"),
  variants_check = c("L2d-U0", "L2d-U2", "L2d-U3", "L2d-U4a", "L2d-U4b"), variants_new = c("L2d-U3", "L2d-U4a", "L2d-U4b"),
  variants_modes = as.vector(outer(c("L2d-U3", "L2d-U4a", "L2d-U4b"), paste0("-m", 1:4), paste0)),
  variants_export = c("L2d-U3-xb", "L2d-U4a-xb", "L2d-U4b-xb"),
  # G1 (stage-4 note 3.1, carried): the build hash of lib_l2d_form3 is a constant, the same full 64-digit hash in this file, in hpc/l2d_s6_submit_Ver3.sh and in hpc/l2d_s6_array_task_Ver3.sh (one line each, marked   # L2D-S6 fix1   # L2D-S6 names
  # `L2D-S6 build constant`). It is not known before the build: the main session pastes build_sha256 of results_hpc/l2d/l2d_s6_build/L2D_BUILD.tsv here after step 6.6. Until then every gate check refuses.
  build_sha256 = "c6a5380954188a7b814b8c174779086cce6fff0c9372de6c282060d0d8e2f938",          # L2D-S6 build constant (full hash, pasted by the main session)   # L2D-S6 build constant filled
  gate_checks = "log/gate_l2d_s6_checks.txt", gate_xb = "log/gate_l2d_s6_xb.txt",
  beta_default = 5e-5,
  # the frame of 6.1 (counts of stage 3's lists; a difference is stop S-6b before the first array)
  expected = c(rows = 576L, rows_oracle = 476L, rows_default = 100L, datasets = 476L, check_datasets = 15L, check_rows = 30L, pilot_rows = 546L,
               avg_datasets = 368L, avg_core_datasets = 100L, evt_datasets = 100L, bkg_datasets = 40L),
  expected_rows = c(check = 150L, modes = 180L, pilot = 1638L, export = 1728L),
  tol_failed = 0.05
)
# L2D-S6 change (end)

# L2D-S6 fix1 (begin; S4): the refused m4 starts of U4 are known from the keys (R/kn_l2d_s6_checks_Ver2.R); the file is sourced for kn_l2d_mode_refused_start()
if (nzchar(Sys.getenv("KN_STUDY")) && !exists("kn_l2d_mode_refused_start", mode = "function")) source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_l2d_s6_checks_Ver2.R"))
# L2D-S6 fix1 (end)
# ---- 1. Refusals the scripts and the tests share (3.1) --------------------------------------------------------------------------------------------
# L2D-S6 change (begin; replaces lines 54-71 of the original)
kn_l2s6_stop <- function(msg, stop = "S-6b") stop(structure(class = c("kn_l2s6_stop", "error", "condition"), list(message = sprintf("stop %s: %s", stop, msg), call = NULL, stop = stop)))
kn_l2s6_label_ok <- function(label) is.character(label) && length(label) == 1L && !is.na(label) && grepl(KL2S6$label_re, label)
# The label of a --l2d-root folder (its last part). Stage 6 has one label; a stage-3 or stage-4 label or any other name is refused.
kn_l2s6_label_of_root <- function(root) {
  lab <- basename(sub("/+$", "", root))
  if (!kn_l2s6_label_ok(lab)) stop(sprintf("refused: the results folder %s is not a stage-6 label folder (l2d_s6_<date>)", root), call. = FALSE)
  lab
}
# KN_SUPERSEDE is refused (G3): a label is never overwritten. `value` is the variable's value; empty is the only accepted value.
kn_l2s6_refuse_supersede <- function(value = Sys.getenv("KN_SUPERSEDE", "")) {
  if (nzchar(value)) stop("refused: KN_SUPERSEDE is set; a stage-6 label is never overwritten (design/D2d_U3U4_r2.md 12; stage-4 note 3.1, G3)", call. = FALSE)
  invisible(TRUE)
}
kn_l2s6_refuse_args <- function(argv) {
  if (any(argv %in% c("--supersede", "--force"))) stop(sprintf("refused: %s is not an option of a stage-6 script", intersect(argv, c("--supersede", "--force"))[1L]), call. = FALSE)
  invisible(TRUE)
}
# L2D-S6 change (end)

# ---- 2. The gate, as the shell scripts read it (3.1); the same rules in R so that the two can be tested against each other --------------------------------
# L2D-S6 change (begin; replaces lines 74-106 of the original: the library is lib_l2d_form3; the gate files are stage 6's)
kn_l2s6_build_sha256 <- function(pkg_dir) {
  rel <- c("DESCRIPTION", "R/karst.rdb", "R/karst.rdx", "libs/karst.so"); rel <- rel[order(rel, method = "radix")]
  f <- file.path(pkg_dir, rel)
  if (!all(file.exists(f))) stop("the library lacks: ", paste(rel[!file.exists(f)], collapse = ", "), call. = FALSE)
  if (exists("kn_split_guard_active", mode = "function") && isTRUE(kn_split_guard_active())) kn_assert_dev_path(f)
  lines <- paste0(vapply(f, function(p) digest::digest(file = p, algo = "sha256"), ""), "  ", rel, "\n")
  digest::digest(enc2utf8(paste(lines, collapse = "")), algo = "sha256", serialize = FALSE)
}
# TRUE when the gate file reads PASS for the build: at least three lines; line 1 trimmed is PASS; line 2 trimmed is build_sha256=<B>; line 3 trimmed is label=<label>. Returns list(ok, why).
kn_l2s6_gate_file <- function(file, build, label) {
  if (!file.exists(file)) return(list(ok = FALSE, why = "the gate file is missing"))
  x <- readLines(file, warn = FALSE)
  if (length(x) < 3L) return(list(ok = FALSE, why = "the gate file has fewer than three lines"))
  if (!identical(trimws(x[[1L]]), "PASS")) return(list(ok = FALSE, why = "line 1 is not PASS"))
  if (!identical(trimws(x[[2L]]), paste0("build_sha256=", build))) return(list(ok = FALSE, why = "line 2 names another build"))
  if (!identical(trimws(x[[3L]]), paste0("label=", label))) return(list(ok = FALSE, why = "line 3 does not name this label"))
  list(ok = TRUE, why = "")
}
# The whole check for one table of one label: label, table name (the file name decides the kind), the build (from the four files, never from the caller), G1, and the gates. The tables `check` and
# `modes` need the library (G1) only: they run before the checks are read. `pilot` and `export` need log/gate_l2d_s6_checks.txt (PASS, the build, the label). The forecast table of the second export
# (kind `fc_xb`, step 6.4) needs in addition log/gate_l2d_s6_xb.txt. A table file name that is none of these is refused.
kn_l2s6_gate_check <- function(study, label, table_name, build_const = KL2S6$build_sha256) {
  no <- function(why) list(ok = FALSE, why = why)
  if (!kn_l2s6_label_ok(label)) return(no("the label is not a stage-6 label (l2d_s6_<date>)"))
  kind <- names(KL2S6$tables)[match(table_name, KL2S6$tables)]
  if (is.na(kind) && identical(table_name, "tasks_l2d_s6_fc_xb.tsv")) kind <- "fc_xb"
  if (is.na(kind)) return(no(sprintf("the table %s is not one of %s", table_name, paste(c(KL2S6$tables, "tasks_l2d_s6_fc_xb.tsv"), collapse = ", "))))
  B <- tryCatch(kn_l2s6_build_sha256(file.path(study, "lib_l2d_form3", "karst")), error = function(e) NULL)
  if (is.null(B)) return(no("the build hash of lib_l2d_form3 cannot be computed"))
  if (!identical(nchar(build_const), 64L) || !identical(B, build_const)) return(no("the build hash is not the constant of G1 (or the constant is not filled in)"))
  if (kind %in% c("pilot", "export", "fc_xb")) { g1 <- kn_l2s6_gate_file(file.path(study, KL2S6$gate_checks), B, label); if (!g1$ok) return(no(paste("checks gate:", g1$why))) }
  if (kind == "fc_xb") { g2 <- kn_l2s6_gate_file(file.path(study, KL2S6$gate_xb), B, label); if (!g2$ok) return(no(paste("export gate:", g2$why))) }
  list(ok = TRUE, why = "", build = B, kind = kind)
}
# L2D-S6 change (end)

# ---- 3. Digests and orders (4.2) ---------------------------------------------------------------------------------------------------------------------
kn_l2s6_digest <- function(key) vapply(key, function(k) digest::digest(enc2utf8(paste0("karst_next|", k)), algo = "sha256", serialize = FALSE), "", USE.NAMES = FALSE)   # L2D-S6 change: renamed
kn_l2s6_order <- function(keys) order(kn_l2s6_digest(keys), method = "radix")   # L2D-S6 change: renamed

# ---- 4. Readers (guarded) -------------------------------------------------------------------------------------------------------------------------------
kn_l2s6_read_tsv <- function(f, cols = NULL) {            # tables of this study with no `split` column (stage 3's lists, our own check tables)   # L2D-S6 change: renamed
  kn_run2_assert_guard()
  hd <- strsplit(readLines(f, n = 1L, warn = FALSE), "\t", fixed = TRUE)[[1L]]
  cc <- rep("character", length(hd)); names(cc) <- hd
  if (!is.null(cols)) { miss <- setdiff(cols, hd); if (length(miss)) stop(sprintf("%s lacks: %s", basename(f), paste(miss, collapse = ", ")), call. = FALSE); cc[setdiff(hd, cols)] <- "NULL" }
  utils::read.delim(f, stringsAsFactors = FALSE, quote = "", comment.char = "", colClasses = cc, na.strings = "NA")
}

# ---- 5. The frame of stage 3's lists and the counts of 6.1 --------------------------------------------------------------------------------------------   # L2D-S6 change (S1)
# L2D-S6 change (begin; replaces lines 139-186 and 188-237 of the original: stage 6 has no frame of its own and no identity set)
# The rows of the pilot: one per (data set, arm) of stage 3's U2 fits (the carry-over rows of stage 4: 576). `sel`: l2d_s3_select.tsv (dataset_id, rate_id, stratum, arms); `fits`: l2d_s3_fits.tsv (fit_id, dataset_id, arm,
# variant). Returns data.frame(dataset_id, rate_id, arm, fit_id, in_check, stratum_avg, ... ) with one row per (data set, arm), the stored default fit id and the strata as a text.
kn_l2s6_rows <- function(sel, fits, hng = NULL) {
  u2 <- fits[fits$variant == "L2d-U2", c("fit_id", "dataset_id", "arm"), drop = FALSE]
  if (anyDuplicated(paste(u2$dataset_id, u2$arm))) kn_l2s6_stop("stage 3's fits table lists a (data set, arm) twice for L2d-U2")
  rate <- sel$rate_id[match(u2$dataset_id, sel$dataset_id)]
  if (anyNA(rate)) kn_l2s6_stop("a data set of stage 3's U2 fits is not in its selection table")
  x <- data.frame(dataset_id = u2$dataset_id, rate_id = rate, arm = u2$arm, u2_fit_id = u2$fit_id, stored_fit_id = kn_run2_fit_id(u2$dataset_id, "karst", u2$arm, "default"), hng = FALSE, stringsAsFactors = FALSE)
  chk <- unique(sel$dataset_id[sel$stratum == "check"])
  x$in_check <- x$dataset_id %in% chk
  x$strata <- vapply(seq_len(nrow(x)), function(i) paste(sort(unique(sel$stratum[sel$dataset_id == x$dataset_id[i] & vapply(strsplit(sel$arms, ",", fixed = TRUE), function(z) x$arm[i] %in% z, NA)])), collapse = ";"), "")
  if (!is.null(hng) && nrow(hng)) {
    h <- data.frame(dataset_id = hng$dataset_id, rate_id = hng$rate_id, arm = "oracle", u2_fit_id = NA_character_, stored_fit_id = kn_run2_fit_id(hng$dataset_id, "karst", "oracle", "default"), hng = TRUE, in_check = FALSE, strata = "hng", stringsAsFactors = FALSE)
    if (any(paste(h$dataset_id, h$arm) %in% paste(x$dataset_id, x$arm))) kn_l2s6_stop("a data set of the hng list is already a row of the pilot (stage 3's rows are not drawn again)")
    x <- rbind(x, h)
  }
  x <- x[order(x$dataset_id, x$arm, method = "radix"), , drop = FALSE]; rownames(x) <- NULL
  x
}
# 6.1: the counts of the frame, per stratum and arm; returns list(table = data sets and rows per stratum and arm, totals = item / value / expected / match). The `hng` rows are not part of the expected totals.
kn_l2s6_frame_counts <- function(rows, sel, expected = KL2S6$expected) {
  r <- rows[!rows$hng, , drop = FALSE]
  tab <- do.call(rbind, lapply(sort(unique(sel$stratum), method = "radix"), function(s) {
    ids <- unique(sel$dataset_id[sel$stratum == s])
    data.frame(stratum = s, n_datasets = length(ids), n_rows_oracle = sum(r$dataset_id %in% ids & r$arm == "oracle"), n_rows_default = sum(r$dataset_id %in% ids & r$arm == "default"), stringsAsFactors = FALSE)
  }))
  avg <- unique(sel$dataset_id[sel$stratum %in% c("avg_core", "avg_ext")])
  v <- c(rows = nrow(r), rows_oracle = sum(r$arm == "oracle"), rows_default = sum(r$arm == "default"), datasets = length(unique(r$dataset_id)), check_datasets = length(unique(r$dataset_id[r$in_check])),
         check_rows = sum(r$in_check), pilot_rows = sum(!r$in_check), avg_datasets = length(avg), avg_core_datasets = length(unique(sel$dataset_id[sel$stratum == "avg_core"])),
         evt_datasets = length(unique(sel$dataset_id[sel$stratum == "evt"])), bkg_datasets = length(unique(sel$dataset_id[sel$stratum == "bkg"])))
  ex <- expected[names(v)]
  totals <- data.frame(item = names(v), value = as.integer(v), expected = as.integer(ex), match = !is.na(ex) & as.integer(v) == as.integer(ex), stringsAsFactors = FALSE)
  list(table = tab, totals = totals)
}
# L2D-S6 change (end)

# ---- 7. The task tables (2.2) ---------------------------------------------------------------------------------------------------------------------------------
# Rows for one (arm, variant) on the data sets `ids`: the runner's own kn_run2_rows() on the stage-2 baseline rows (method karst, variant default, two time points), the seed key of the stored
# default fit written over the key the runner gives (route 1 of the plug-in note 3.4), as kn_l2d_task_rows of stage 3 does.
kn_l2s6_task_rows <- function(base, ids, arm, variant, purpose) {   # L2D-S6 change: renamed
  b <- base[base$method == "karst" & base$variant == "default" & base$dataset_id %in% ids & base$n_tp == 2L, , drop = FALSE]
  b <- b[kn_run2_in_arm(b$arm, arm), , drop = FALSE]; b <- b[!duplicated(b$dataset_id), , drop = FALSE]
  if (!nrow(b)) return(NULL)
  r <- kn_run2_rows(b, "fit", purpose, "karst", arm, variant)
  r$seed_key <- sprintf("fit|%s|karst|default", r$dataset_id)
  r
}
# L2D-S6 change (begin; replaces lines 250-287 of the original: the three fit tables of stage 6 and the export table)
# `base`: development rows of the baseline table; `rows`: kn_l2s6_rows(); `stored`: the stored table (fit ids with status; may be NULL); `expected`: the row counts (NULL: not asserted).
# Returns list(check, modes, pilot) of finished tables. Every assertion is a stop S-6b.
kn_l2s6_task_tables <- function(base, rows, stored = NULL, expected = KL2S6$expected_rows[c("check", "modes", "pilot")]) {
  chk <- function(cond, msg) if (!isTRUE(cond)) kn_l2s6_stop(msg)
  mk <- function(sub, arm, variants, purpose) lapply(variants, function(v) { s <- sub[sub$arm == arm, , drop = FALSE]; if (!nrow(s)) NULL else kn_l2s6_task_rows(base, s$dataset_id, arm, v, purpose) })
  flat <- function(l) do.call(rbind, Filter(Negate(is.null), unlist(l, recursive = FALSE)))
  rc <- rows[rows$in_check & !rows$hng, , drop = FALSE]; rp <- rows[!rows$in_check, , drop = FALSE]
  check <- flat(lapply(c("oracle", "default"), function(a) mk(rc, a, KL2S6$variants_check, KL2S6$purposes[["check"]])))
  modes <- flat(list(mk(rc, "oracle", KL2S6$variants_modes, KL2S6$purposes[["modes"]])))
  pilot <- flat(lapply(c("oracle", "default"), function(a) mk(rp, a, KL2S6$variants_new, KL2S6$purposes[["pilot"]])))
  # L2D-S6 fix1 (begin; S4): the m4 starts of U4 that the assertion |u_1 - u_2| >= 0.1 refuses are not in the modes table (no task would end in a record); they are listed in `refused`. Main-session ruling of 2026-12-20: no start, not redrawn.
  refused <- NULL
  if (!is.null(modes) && nrow(modes)) {
    is_ref <- vapply(seq_len(nrow(modes)), function(i) grepl("^L2d-U4[ab]-m4$", modes$variant[i]) && kn_l2d_mode_refused_start(modes$dataset_id[i], sub("^L2d-(U4[ab])-m4$", "\\1", modes$variant[i]), "s6"), NA)
    refused <- modes[is_ref, c("dataset_id", "variant", "arm", "row_id"), drop = FALSE]; modes <- modes[!is_ref, , drop = FALSE]
  }
  n_refused <- if (is.null(refused)) 0L else nrow(refused)
  # L2D-S6 fix1 (end)
  n <- c(check = if (is.null(check)) 0L else nrow(check), modes = if (is.null(modes)) 0L else nrow(modes), pilot = if (is.null(pilot)) 0L else nrow(pilot))
  all_ids <- c(if (n[["check"]]) check$row_id, if (n[["modes"]]) modes$row_id, if (n[["pilot"]]) pilot$row_id)
  chk(!anyDuplicated(all_ids), "a fit id is in two tables")
  chk(n[["check"]] == 0L || all(check$purpose == KL2S6$purposes[["check"]]), "a row of the check table has another purpose than its table's")
  chk(n[["modes"]] == 0L || all(modes$purpose == KL2S6$purposes[["modes"]]), "a row of the modes table has another purpose than its table's")
  chk(n[["pilot"]] == 0L || all(pilot$purpose == KL2S6$purposes[["pilot"]]), "a row of the pilot table has another purpose than its table's")
  chk(all(c(if (n[["check"]]) check$seed_key, if (n[["modes"]]) modes$seed_key, if (n[["pilot"]]) pilot$seed_key) == sprintf("fit|%s|karst|default", c(if (n[["check"]]) check$dataset_id, if (n[["modes"]]) modes$dataset_id, if (n[["pilot"]]) pilot$dataset_id))),
      "a seed key is not fit|<dataset_id>|karst|default")
  chk(n[["check"]] == 0L || all(check$variant %in% KL2S6$variants_check), "a row of the check table has a variant that is not its table's")
  chk(n[["modes"]] == 0L || all(modes$variant %in% KL2S6$variants_modes), "a row of the modes table has a variant that is not its table's")
  chk(n[["pilot"]] == 0L || all(pilot$variant %in% KL2S6$variants_new), "a pilot row has a variant that is not one of the three new forms")
  for (tb in list(check, modes, pilot)) if (!is.null(tb))
    chk(all(ifelse(tb$arm == "default" | tb$arm == "both", tb$beta_fit == KL2S6$beta_default, tb$beta_fit == tb$beta_own)), "a beta_fit is neither 5e-5 (default arm) nor the population's own rate (oracle arm)")
  chk(n[["modes"]] == 0L || all(modes$arm == "oracle"), "a mode row is not in the oracle arm")
  chk(n[["check"]] == 0L || sum(check$variant == "L2d-U3") == nrow(rc), "the check table does not hold each of the check set's rows once per variant")
  chk(n[["pilot"]] == 0L || !any(pilot$dataset_id %in% rc$dataset_id & pilot$arm %in% unique(rc$arm)), "a row of the check set is in the pilot table (its three fits are in the first array)")
  if (!is.null(stored)) {
    st <- stored$status[match(rows$stored_fit_id, stored$stored_fit_id)]
    chk(!anyNA(st) && all(st == "ok"), sprintf("%d planned row(s) have no stored record with a completed run record of status ok", sum(is.na(st) | st != "ok")))
  }
  if (!is.null(expected)) {
    n_hng <- 3L * sum(rows$hng)
    for (k in names(expected)) chk(is.na(expected[[k]]) || identical(as.integer(n[[k]] + if (k == "modes") n_refused else 0L), as.integer(expected[[k]] + if (k == "pilot") n_hng else 0L)), sprintf("the %s table has %d rows%s, the plan has %d", k, n[[k]], if (k == "modes") sprintf(" and %d refused starts", n_refused) else "", expected[[k]] + if (k == "pilot") n_hng else 0L))   # L2D-S6 fix1 (S4)
  }
  list(check = if (n[["check"]]) kn_run2_finish(list(check)) else NULL, modes = if (n[["modes"]]) kn_run2_finish(list(modes)) else NULL, pilot = if (n[["pilot"]]) kn_run2_finish(list(pilot)) else NULL, modes_refused = refused)   # L2D-S6 fix1 (S4)
}
# The export table (15.3): one task per stored fit of a new form (576 per form, the check set's rows included, and the hng rows), with the variants L2d-<F>-xb. The row id is the id of the NEW record the export writes;
# the parent's id is the row id without the `-xb`. Same columns as every fit table, so that the task goes through the split guard like a fit.
kn_l2s6_export_table <- function(base, rows, expected = KL2S6$expected_rows[["export"]]) {
  chk <- function(cond, msg) if (!isTRUE(cond)) kn_l2s6_stop(msg)
  parts <- lapply(c("oracle", "default"), function(a) lapply(KL2S6$variants_export, function(v) { s <- rows[rows$arm == a, , drop = FALSE]; if (!nrow(s)) NULL else kn_l2s6_task_rows(base, s$dataset_id, a, v, KL2S6$purposes[["export"]]) }))
  x <- do.call(rbind, Filter(Negate(is.null), unlist(parts, recursive = FALSE)))
  chk(!is.null(x) && !anyDuplicated(x$row_id), "the export table has a fit id twice")
  chk(all(x$purpose == KL2S6$purposes[["export"]]) && all(x$variant %in% KL2S6$variants_export), "an export row has another purpose or variant than its table's")
  chk(all(x$seed_key == sprintf("fit|%s|karst|default", x$dataset_id)), "a seed key is not fit|<dataset_id>|karst|default")
  chk(all(grepl("-xb$", x$row_id)), "an export row id does not end in -xb")
  want <- expected + 3L * sum(rows$hng)
  chk(is.na(expected) || nrow(x) == want, sprintf("the export table has %d rows, the plan has %d", nrow(x), want))
  kn_run2_finish(list(x))
}
# The parent's fit id of an export row (the stored record of the new form), and the variant of the form.
kn_l2s6_parent_id <- function(row_id) sub("-xb$", "", row_id)
# L2D-S6 change (end)

# The manifest the submit script reads: one `output` row per task table (file tables/<name>), `input` rows, the build hash and the sha256 of the checks gate file.   # L2D-S6 change (S1)
kn_l2s6_manifest <- function(outputs, inputs, build_sha, gate_sha) {   # L2D-S6 change: renamed
  rows <- list()
  for (f in outputs) rows[[length(rows) + 1L]] <- data.frame(role = "output", file = file.path("tables", basename(f)), sha256 = kn_run2_sha256(f), stringsAsFactors = FALSE)
  for (f in inputs) rows[[length(rows) + 1L]] <- data.frame(role = "input", file = f, sha256 = kn_run2_sha256(f), stringsAsFactors = FALSE)
  rows[[length(rows) + 1L]] <- data.frame(role = "build", file = "lib_l2d_form3/karst", sha256 = build_sha, stringsAsFactors = FALSE)   # L2D-S6 change
  rows[[length(rows) + 1L]] <- data.frame(role = "gate", file = KL2S6$gate_checks, sha256 = gate_sha, stringsAsFactors = FALSE)   # L2D-S6 change
  do.call(rbind, rows)
}

# ---- 8. The jobs (run as a script) --------------------------------------------------------------------------------------------------------------------------------
# L2D-S6 change (begin; replaces lines 300-371 of the original)
kn_l2s6_args <- function(a) {
  opt <- function(k, d = NULL) if (k %in% a) a[match(k, a) + 1L] else d
  list(mode = a[1L], l2d = opt("--l2d-root"), s3 = opt("--s3-dir"), baseline = opt("--baseline"), out = opt("--out"), stored = opt("--stored"), hng = opt("--hng-list"))
}
kn_l2s6_say <- function(...) cat(sprintf(...), "\n", sep = "")
kn_l2s6_write_tsv <- function(x, f) { kn_run2_write_tsv(x, f); invisible(f) }
kn_l2s6_s3_inputs <- function(s3_dir, hng = NULL) {
  sel <- kn_l2s6_read_tsv(file.path(s3_dir, "l2d_s3_select.tsv"), c("stratum", "dataset_id", "rate_id", "arms"))
  fits <- kn_l2s6_read_tsv(file.path(s3_dir, "l2d_s3_fits.tsv"), c("fit_id", "dataset_id", "arm", "variant"))
  h <- if (!is.null(hng)) kn_l2s6_read_tsv(hng, c("dataset_id", "rate_id")) else NULL
  list(sel = sel, fits = fits, hng = h, rows = kn_l2s6_rows(sel, fits, h))
}

kn_l2s6_main <- function(argv) {
  kn_l2s6_refuse_args(argv); kn_l2s6_refuse_supersede()
  A <- kn_l2s6_args(argv)
  if (is.na(A$mode) || !(A$mode %in% c("frame", "tasks", "export"))) stop("usage: kn_l2d_s6_tasks_Ver3.R frame|tasks|export ...", call. = FALSE)   # L2D-S6 fix1   # L2D-S6 names
  if (is.null(A$l2d) || is.null(A$s3)) stop("--l2d-root and --s3-dir are required", call. = FALSE)
  label <- kn_l2s6_label_of_root(A$l2d)
  out <- if (is.null(A$out)) file.path(A$l2d, "tables") else A$out
  kn_run2_assert_guard()
  s3 <- kn_l2s6_s3_inputs(A$s3, A$hng)
  kn_l2s6_say("L2d stage 6 %s (%s), label %s: %d rows from stage 3's lists (%d of the hng list)", A$mode, KL2S6$version, label, nrow(s3$rows), sum(s3$rows$hng))
  fc <- kn_l2s6_frame_counts(s3$rows, s3$sel)
  if (A$mode == "frame") {
    kn_l2s6_write_tsv(fc$table, file.path(out, "l2d_s6_frame_counts.tsv")); kn_l2s6_write_tsv(fc$totals, file.path(out, "l2d_s6_frame_totals.tsv"))
    print(fc$totals)
    if (!all(fc$totals$match)) { kn_l2s6_say("STOP S-6b: %d total(s) differ from the amendment's: %s", sum(!fc$totals$match), paste(fc$totals$item[!fc$totals$match], collapse = ", ")); return(invisible(1L)) }
    return(invisible(0L))
  }
  if (is.null(A$baseline)) stop("--baseline is required", call. = FALSE)
  if (!all(fc$totals$match)) kn_l2s6_stop(sprintf("the frame differs from the amendment's counts: %s", paste(fc$totals$item[!fc$totals$match], collapse = ", ")))
  base <- kn_split_guard_start(A$baseline)
  study <- Sys.getenv("KN_STUDY")
  stored_f <- if (is.null(A$stored)) file.path(out, "l2d_s6_stored.tsv") else A$stored
  st <- if (file.exists(stored_f)) kn_l2s6_read_tsv(stored_f, c("stored_fit_id", "status")) else NULL
  ins <- c(A$baseline, file.path(A$s3, c("l2d_s3_select.tsv", "l2d_s3_fits.tsv")), if (!is.null(A$hng)) A$hng)
  g <- kn_l2s6_gate_check(study, label, KL2S6$tables[[if (A$mode == "export") "export" else "check"]])
  if (A$mode == "export" && !g$ok) kn_l2s6_stop(sprintf("the gate does not hold, no export table is written: %s", g$why))
  if (A$mode == "tasks" && !g$ok && !grepl("constant", g$why)) kn_l2s6_stop(sprintf("the library of stage 6 does not hold: %s", g$why))
  build <- if (g$ok) g$build else tryCatch(kn_l2s6_build_sha256(file.path(study, "lib_l2d_form3", "karst")), error = function(e) NA_character_)
  gate_sha <- if (file.exists(file.path(study, KL2S6$gate_checks))) kn_run2_sha256(file.path(study, KL2S6$gate_checks)) else NA_character_
  if (A$mode == "tasks") {
    tabs <- kn_l2s6_task_tables(base, s3$rows, st)
    outs <- character(0)
    for (nm in c("check", "modes", "pilot")) {
      if (is.null(tabs[[nm]])) next
      f <- file.path(out, KL2S6$tables[[nm]]); kn_run2_write_tsv(tabs[[nm]], f); outs <- c(outs, f)
      kn_l2s6_say("task table %s: %d rows (%s)", basename(f), nrow(tabs[[nm]]), paste(names(table(tabs[[nm]]$arm)), as.vector(table(tabs[[nm]]$arm)), sep = ":", collapse = " "))
    }
    # L2D-S6 fix1 (begin; S4): the refused starts are listed beside the table, with their count per form
    if (!is.null(tabs$modes_refused)) { kn_l2s6_write_tsv(tabs$modes_refused, file.path(out, "l2d_s6_modes_refused.tsv")); outs <- c(outs, file.path(out, "l2d_s6_modes_refused.tsv"))
      for (f in c("L2d-U4a-m4", "L2d-U4b-m4")) kn_l2s6_say("refused m4 start %s: %d data set(s) (no start; not redrawn)", f, sum(tabs$modes_refused$variant == f)) }
    # L2D-S6 fix1 (end)
    man <- kn_l2s6_manifest(outs, ins, build, gate_sha)
    kn_run2_write_tsv(man, file.path(out, "run2_tables_manifest.tsv"))
    kn_l2s6_say("manifest written with %d row(s); counts reached: check %d, modes %d, pilot %d", nrow(man), nrow(tabs$check), nrow(tabs$modes), nrow(tabs$pilot))
    return(invisible(0L))
  }
  tab <- kn_l2s6_export_table(base, s3$rows)
  f <- file.path(out, KL2S6$tables[["export"]]); kn_run2_write_tsv(tab, f)
  man <- kn_l2s6_manifest(f, ins, build, gate_sha)
  kn_run2_write_tsv(man, file.path(out, "run2_export_manifest.tsv"))
  kn_l2s6_say("export table %s: %d rows (%s); manifest written", basename(f), nrow(tab), paste(names(table(tab$variant)), as.vector(table(tab$variant)), sep = ":", collapse = " "))
  invisible(0L)
}
# L2D-S6 change (end)

local({
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  if (!is.na(this) && identical(basename(this), "kn_l2d_s6_tasks_Ver3.R")) {   # L2D-S6 change   # L2D-S6 fix1   # L2D-S6 names
    Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
    source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) kn_guard first
    suppressPackageStartupMessages(library(digest))                                   # (2) packages and sources
    if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
    for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_l2d_s6_checks_Ver2.R"))   # L2D-S6 change: the stage-1 and measures libraries are not needed by the task tables   # L2D-S6 fix1 (S4): the checks file for the refused starts
      source(file.path(Sys.getenv("KN_STUDY"), "R", f))
    argv <- commandArgs(trailingOnly = TRUE)
    if (!length(argv) || !(argv[[1L]] %in% c("frame", "tasks", "export"))) stop("usage: kn_l2d_s6_tasks_Ver3.R frame|tasks|export ...", call. = FALSE)   # L2D-S6 change   # L2D-S6 fix1   # L2D-S6 names
    kn_split_guard_start()                                                             # (3) the guard, LAST
    if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)
    quit(status = kn_l2s6_main(argv))   # L2D-S6 change
  }
})
