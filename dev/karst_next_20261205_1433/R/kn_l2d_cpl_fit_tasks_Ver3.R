# L2D_C.12d_fix (begin; the header of Ver3)
# kn_l2d_cpl_fit_tasks_Ver3.R -- Ver3 of R/kn_l2d_cpl_fit_tasks_Ver2.R (Ver2 is unchanged), the fix of step L2D_C.12d (briefs/L2D_C.12d_fix.md). The stored default record's `convergence` no longer leaves a cross-check data set out:
# stage 1 (l2d_rec_status, l2d_has_prediction) and every scorer use a record of status ok with a prediction on the nodes whatever its convergence, and count the others beside (n_conv_other). The convergence of each stored
# record is written per data set and arm (l2d_cpl_xw_convergence.tsv, no `split` column) and counted per wavelength (n_conv_other, n_conv_other_left_out in l2d_cpl_xw_per_wavelength.tsv). The other items stay: status ok with a
# prediction on the nodes, seed key and seed equal to key0, runner and code hash equal to those of the checked records, both arms. Every changed line is marked `L2D_C.12d_fix`; the marks of Ver2 and Ver1 stay.
# L2D_C.12d_fix (end)
# L2D_C.6bfix (begin; the header of Ver2)
# kn_l2d_cpl_fit_tasks_Ver2.R -- Ver2 of R/kn_l2d_cpl_fit_tasks.R (Ver1 is unchanged, sha256 4c147e81c89b6c4ecf98f21caf84b9f6567aec689ccdd7414c76b82088064300), the fix round L2D_C.6bfix of audit L2D_C.6b (log/L2D_C.6b.md).
# Changes: finding 4 (the cross-check table plans no L2d-U0: a data set without a usable stored default record, in either arm, is left out, listed in l2d_cpl_xw_left_out.tsv and counted per wavelength; stage 1's own
# conditioning then drops the same data sets or the scorer skips them through --left-out); finding 10 (the stored default records are READ here and judged by the per-record items of stage 6's source check: status ok with a prediction
# on the nodes, convergence 0, seed key and seed equal to key0, runner and code hash equal to those of the checked records; the file --stored is replaced by --run2-root and --ref-records); remarks 11 (the links are absolute) and 13 (a table that is not made counts 0).
# Every changed line is marked `L2D_C.6bfix`; the marks of Ver1 (`L2D-CPL change`, `L2D-S6 ...`) stay.
# L2D_C.6bfix (end)
# L2D-CPL change (begin; the header of the copy)
# kn_l2d_cpl_fit_tasks.R -- the fit task tables of stage C of line L2d: the first array, the main arrays, the mode check of U4, the pure-GRF cross-check, and the arrangement of the truth objects (step C.5, code C; L2D_C.5).
# A MARKED COPY of R/kn_l2d_s6_tasks_Ver3.R (stage 6's task-table code, sha256 be5e62300c0d17620455d0889197709861494468994ba3733577ac7e146eeb93, the version in force of code_set_s6_v5.txt). Every change is marked
# `L2D-CPL change` (one line, or a block between `L2D-CPL change (begin)` and `L2D-CPL change (end)`); every other line is stage 6's, unchanged except the names (`kn_l2s6_` -> `kn_l2cf_`, `KL2S6` -> `KL2CF`:
# every such line carries `L2D-CPL names`). Specification: design/D2d_COUPLING_r2.md (sha256 916a25e4fdc5d314021cfbafb3c8ee597ef00eae6e3fdd2024aa6962d32f7f6d) 9 (the cross-check's task table), 15.3, 15.5, 15.7 (rule M);
# PLAN_L2d_AMENDMENT_3_r3.md (sha256 fc19a493724ab69c3fc07dc2a222681824271f3236ca2a4216ac1ecc93fa9416) 8.5, 8.7 (row C.5), 13. Tao at S-C0 (2026-12-20): every recommendation, hinge twin included (11 conditions).
#
#   Rscript R/kn_l2d_cpl_fit_tasks_Ver3.R frame --l2d-root DIR --datasets T --populations T [--production] [--out DIR]   # L2D_C.6bfix   # L2D_C.12d_fix
#   Rscript R/kn_l2d_cpl_fit_tasks_Ver3.R tasks --l2d-root DIR --datasets T --populations T [--production] [--out DIR]   # L2D_C.6bfix   # L2D_C.12d_fix
#   Rscript R/kn_l2d_cpl_fit_tasks_Ver3.R link  --l2d-root DIR --datasets T [--out DIR]   # L2D_C.6bfix   # L2D_C.12d_fix
#   Rscript R/kn_l2d_cpl_fit_tasks_Ver3.R xw    --l2d-root DIR --baseline T --run2-root DIR --ref-records FILE [--u2-have FILE] [--out DIR]   # L2D_C.6bfix   # L2D_C.12d_fix
#     --l2d-root  results_hpc/l2d/<label>; its last part must match ^l2d_cpl_ (stage C has one label and never writes anywhere else); the cross-check writes under <label>/xw/
#     --datasets  l2d_cpl_datasets.tsv of step C.4 (a table with a `split` column: read only through the split guard); --populations  l2d_cpl_populations.tsv (the generating rate of every population)
#     --baseline  the stage-2 baseline fit task table (the stored default rows of the cross-check's data sets), read only through the split guard
#     --run2-root stage 2's results folder: its stored default records of the cross-check's data sets are read (both arms) and judged by the per-record items of stage 6's source check (finding 10)   # L2D_C.6bfix
#     --ref-records stage 6's l2d_s6_chk_source_records.tsv (columns runner_hash, code_hash of the checked records; one value of each): the hashes the stored records must carry   # L2D_C.6bfix
#     --u2-have   optional: the data sets (column dataset_id) whose U2 record of stage 4 exists; the cross-check does not fit U2 there (r3 8.5, review S10)
#     --production  asserts the production counts of note 12.2 (198 data sets of the timing stage and 1,782 of the rest; 1,980 fits in the first array, 17,820 in the main arrays; 90 data sets and 720 starts of the mode check)
#     frame   the counts of the data-set table against the design (the stages, the levels, the conditions, the mode-check data sets); exit 1 when a count differs (stop S-C2); tests: the counts are derived from the table
#     tasks   the fit task tables and their manifest: first (the timing stage, five forms, both arms), modes (the 90 event-free data sets of the first base seed, U4a and U4b, four starts each, oracle arm; the m4 starts that the
#             assertion |u_1 - u_2| >= 0.1 refuses are left out and listed), main (every other data set); purposes L2d-cpl-fit, L2d-cpl-modes
#     link    arranges the truth objects as the runner and stage 1's readers expect them: <label>/truths/truth/<rate_id>/<dataset_id>__truth.rds (+ .run.tsv) and __nodes.tsv, absolute links to step C.4's   # L2D_C.6bfix
#             <label>/truths/<generator>/ files; add-only; exit 1 when a truth object is missing
#     xw      the task table of the pure-GRF cross-check (purpose L2d-cpl-xw) from the stored design table of the baseline: the four controls G-w0p2, G-w0p4, G-w0p8, G-w1p6, rates lit1 to lit3, two-time-point designs, oracle arm;
#             variants L2d-U3, L2d-U4a, L2d-U4b for every data set with a usable stored default record in both arms, L2d-U2 where no stage-4 record exists, never L2d-U0 (the stored default record is U0); the data sets without a usable stored record are listed (l2d_cpl_xw_left_out.tsv) and counted; also writes the counts per wavelength (note 9: the count through the guard)   # L2D_C.6bfix
# What the frame reads: the tables of step C.4 (data sets, populations; with a `split` column: through the guard). No fitted value is read.
# This file is also sourced by the tests for its functions (and may be by R/kn_l2d_cpl_score_Ver2.R); sourcing runs nothing.   # L2D_C.6bfix
# Setup order of rule 1 (PLAN_Ver5 5): kn_boot_guard first, packages and sources, kn_split_guard_start() LAST; kn_run2_assert_guard() before every read.
# L2D-CPL change (end)


# L2D-CPL change (begin; replaces lines 24-43 of the original)
KL2CF <- list(
  version = "L2d cpl fit tasks Ver3 (design/D2d_COUPLING_r2.md 916a25e4)",   # L2D_C.12d_fix
  note_sha256 = "916a25e4fdc5d314021cfbafb3c8ee597ef00eae6e3fdd2024aa6962d32f7f6d",
  label_re = "^l2d_cpl_[A-Za-z0-9_.-]+$",
  purposes = c(first = "L2d-cpl-fit", main = "L2d-cpl-fit", modes = "L2d-cpl-modes", xw = "L2d-cpl-xw"),
  tables = c(first = "tasks_l2d_cpl_first.tsv", modes = "tasks_l2d_cpl_modes.tsv", main = "tasks_l2d_cpl_main.tsv", xw = "tasks_l2d_cpl_xw.tsv"),
  variants_fit = c("L2d-U0", "L2d-U2", "L2d-U3", "L2d-U4a", "L2d-U4b"),
  variants_modes = as.vector(outer(c("L2d-U4a", "L2d-U4b"), paste0("-m", 1:4), paste0)),
  variants_xw = c("L2d-U2", "L2d-U3", "L2d-U4a", "L2d-U4b"),   # L2D_C.6bfix (no L2d-U0: finding 4)
  levels = c("str", "m0p50", "m0p25", "p0p00", "p0p25"), twin = "hng", stages = c("timing", "main"),
  xw_conditions = c("G-w0p2", "G-w0p4", "G-w0p8", "G-w1p6"), xw_rates = c("lit1", "lit2", "lit3"),
  # G1 (stage-4 note 3.1, carried): the build hash of lib_l2d_form3 is a constant, the same full 64-digit hash in this file and in hpc/l2d_cpl_fit_*.sh (one line each, marked `L2D-CPL build constant`)
  build_sha256 = "c6a5380954188a7b814b8c174779086cce6fff0c9372de6c282060d0d8e2f938",          # L2D-CPL build constant: the one of stage 6 (build_sha256 of lib_l2d_form3, step 6.6b)
  gate_checks = "log/gate_l2d_s6_checks.txt", gate_fits = "log/gate_l2d_cpl_fits.txt", gate_modes = "log/gate_l2d_cpl_u4modes.txt",
  beta_default = 5e-5,
  # note 12.2 with every recommendation (the production counts): data sets of the timing stage (11 conditions x 2 simulators x 9 designs), of the main stage, the mode check (5 levels x 2 x 9), fits per data set (5 forms x 2 arms)
  production = c(datasets_timing = 198L, datasets_main = 1782L, fits_first = 1980L, fits_main = 17820L, mode_datasets = 90L, mode_starts = 720L),
  tol_failed = 0.05
)
# L2D-CPL change (end)

# L2D-S6 fix1 (begin; S4): the refused m4 starts of U4 are known from the keys (R/kn_l2d_s6_checks_Ver2.R); the file is sourced for kn_l2d_mode_refused_start()
if (nzchar(Sys.getenv("KN_STUDY")) && !exists("kn_l2d_mode_refused_start", mode = "function")) source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_l2d_s6_checks_Ver2.R"))
# L2D-S6 fix1 (end)

# ---- 1. Refusals the scripts and the tests share (3.1) --------------------------------------------------------------------------------------------
# L2D-CPL change (begin; replaces lines 50-68 of the original)
kn_l2cf_stop <- function(msg, stop = "S-C2") stop(structure(class = c("kn_l2cf_stop", "error", "condition"), list(message = sprintf("stop %s: %s", stop, msg), call = NULL, stop = stop)))
kn_l2cf_label_ok <- function(label) is.character(label) && length(label) == 1L && !is.na(label) && grepl(KL2CF$label_re, label)
# The label of a --l2d-root folder (its last part). Stage C has one label; a stage-3, stage-4 or stage-6 label or any other name is refused.
kn_l2cf_label_of_root <- function(root) {
  lab <- basename(sub("/+$", "", root))
  if (!kn_l2cf_label_ok(lab)) stop(sprintf("refused: the results folder %s is not a stage-C label folder (l2d_cpl_<date>)", root), call. = FALSE)
  lab
}
# KN_SUPERSEDE is refused (G3): a label is never overwritten. `value` is the variable's value; empty is the only accepted value.
kn_l2cf_refuse_supersede <- function(value = Sys.getenv("KN_SUPERSEDE", "")) {
  if (nzchar(value)) stop("refused: KN_SUPERSEDE is set; a stage-C label is never overwritten (design/D2d_COUPLING_r2.md 15.3; stage-4 note 3.1, G3)", call. = FALSE)
  invisible(TRUE)
}
kn_l2cf_refuse_args <- function(argv) {
  if (any(argv %in% c("--supersede", "--force"))) stop(sprintf("refused: %s is not an option of a stage-C script", intersect(argv, c("--supersede", "--force"))[1L]), call. = FALSE)
  invisible(TRUE)
}
# L2D-CPL change (end)

# ---- 2. The gates, as the shell scripts read them (3.1); the same rules in R so that the two can be tested against each other --------------------------------   # L2D-CPL change: names
# L2D-CPL change (begin; replaces lines 70-106 of the original: the library is lib_l2d_form3 (the build of stage 6); the gate files are stage 6's checks file and stage C's two)
kn_l2cf_build_sha256 <- function(pkg_dir) {
  rel <- c("DESCRIPTION", "R/karst.rdb", "R/karst.rdx", "libs/karst.so"); rel <- rel[order(rel, method = "radix")]
  f <- file.path(pkg_dir, rel)
  if (!all(file.exists(f))) stop("the library lacks: ", paste(rel[!file.exists(f)], collapse = ", "), call. = FALSE)
  if (exists("kn_split_guard_active", mode = "function") && isTRUE(kn_split_guard_active())) kn_assert_dev_path(f)
  lines <- paste0(vapply(f, function(p) digest::digest(file = p, algo = "sha256"), ""), "  ", rel, "\n")
  digest::digest(enc2utf8(paste(lines, collapse = "")), algo = "sha256", serialize = FALSE)
}
# TRUE when the gate file reads PASS for the build: at least three lines; line 1 trimmed is PASS; line 2 is build_sha256=<B>; line 3 is label=<label>. `label`: the text after `label=` that line 3 must have
# (a string), or a regular expression when `label_re` is TRUE (stage 6's checks file names stage 6's label, which the stage-C label cannot equal). Returns list(ok, why).
kn_l2cf_gate_file <- function(file, build, label, label_re = FALSE) {
  if (!file.exists(file)) return(list(ok = FALSE, why = "the gate file is missing"))
  x <- readLines(file, warn = FALSE)
  if (length(x) < 3L) return(list(ok = FALSE, why = "the gate file has fewer than three lines"))
  if (!identical(trimws(x[[1L]]), "PASS")) return(list(ok = FALSE, why = "line 1 is not PASS"))
  if (!identical(trimws(x[[2L]]), paste0("build_sha256=", build))) return(list(ok = FALSE, why = "line 2 names another build"))
  l3 <- trimws(x[[3L]])
  ok3 <- if (label_re) grepl(paste0("^label=", label, "$"), l3) else identical(l3, paste0("label=", label))
  if (!ok3) return(list(ok = FALSE, why = "line 3 does not name this label"))
  list(ok = TRUE, why = "")
}
# The whole check for one table of one label: label, table name (the file name decides the kind), the build (from the four files, never from the caller), G1, and the gates. Every table: the library (G1) and stage 6's checks
# gate (r3 8.5: no fit of stage C runs before log/gate_l2d_s6_checks.txt reads PASS; its line 3 names stage 6's label, l2d_s6_<date>). The table `main` needs in addition log/gate_l2d_cpl_fits.txt and
# log/gate_l2d_cpl_u4modes.txt (PASS, the build, label=<this label>). A table file name that is none of the four is refused.
kn_l2cf_gate_check <- function(study, label, table_name, build_const = KL2CF$build_sha256) {
  no <- function(why) list(ok = FALSE, why = why)
  if (!kn_l2cf_label_ok(label)) return(no("the label is not a stage-C label (l2d_cpl_<date>)"))
  kind <- names(KL2CF$tables)[match(table_name, KL2CF$tables)]
  if (is.na(kind)) return(no(sprintf("the table %s is not one of %s", table_name, paste(KL2CF$tables, collapse = ", "))))
  B <- tryCatch(kn_l2cf_build_sha256(file.path(study, "lib_l2d_form3", "karst")), error = function(e) NULL)
  if (is.null(B)) return(no("the build hash of lib_l2d_form3 cannot be computed"))
  if (!identical(nchar(build_const), 64L) || !identical(B, build_const)) return(no("the build hash is not the constant of G1 (or the constant is not filled in)"))
  g0 <- kn_l2cf_gate_file(file.path(study, KL2CF$gate_checks), B, "l2d_s6_[A-Za-z0-9_.-]+", label_re = TRUE); if (!g0$ok) return(no(paste("checks gate:", g0$why)))
  if (kind == "main") {
    g1 <- kn_l2cf_gate_file(file.path(study, KL2CF$gate_fits), B, label); if (!g1$ok) return(no(paste("fits gate:", g1$why)))
    g2 <- kn_l2cf_gate_file(file.path(study, KL2CF$gate_modes), B, label); if (!g2$ok) return(no(paste("U4 modes gate:", g2$why)))
  }
  list(ok = TRUE, why = "", build = B, kind = kind)
}
# L2D-CPL change (end)


# ---- 3. Digests and orders (4.2) ---------------------------------------------------------------------------------------------------------------------
kn_l2cf_digest <- function(key) vapply(key, function(k) digest::digest(enc2utf8(paste0("karst_next|", k)), algo = "sha256", serialize = FALSE), "", USE.NAMES = FALSE)   # L2D-S6 change: renamed   # L2D-CPL change: names
kn_l2cf_order <- function(keys) order(kn_l2cf_digest(keys), method = "radix")   # L2D-S6 change: renamed   # L2D-CPL change: names

# ---- 4. Readers (guarded) -------------------------------------------------------------------------------------------------------------------------------
kn_l2cf_read_tsv <- function(f, cols = NULL) {            # tables of this study with no `split` column (stage 3's lists, our own check tables)   # L2D-S6 change: renamed   # L2D-CPL change: names
  kn_run2_assert_guard()
  hd <- strsplit(readLines(f, n = 1L, warn = FALSE), "\t", fixed = TRUE)[[1L]]
  cc <- rep("character", length(hd)); names(cc) <- hd
  if (!is.null(cols)) { miss <- setdiff(cols, hd); if (length(miss)) stop(sprintf("%s lacks: %s", basename(f), paste(miss, collapse = ", ")), call. = FALSE); cc[setdiff(hd, cols)] <- "NULL" }
  utils::read.delim(f, stringsAsFactors = FALSE, quote = "", comment.char = "", colClasses = cc, na.strings = "NA")
}

# ---- 5. The frame of the data-set table and the counts (note 12.2) ---------------------------------------------------------------------------------------   # L2D-CPL change
# L2D-CPL change (begin; replaces lines 121-157 of the original: stage C has no stage-3 lists; its frame is the data-set table of step C.4 joined with the populations)
# `ds`: the development rows of l2d_cpl_datasets.tsv; `pops`: of l2d_cpl_populations.tsv. Returns the data sets with the generating rate (beta_own), the fields the fit rows need, and the columns method = "karst",
# variant = "default", arm = "both" (so that kn_l2cf_task_rows() takes each data set once per arm exactly as it takes a baseline row of stage 2).
kn_l2cf_rows <- function(ds, pops) {
  need <- c("dataset_id", "population_id", "base_seed", "condition_id", "set", "rate_id", "generator", "design_id", "split", "cutoff_day", "n_tp", "stage", "group", "cpl_level_id")
  miss <- setdiff(need, names(ds)); if (length(miss)) kn_l2cf_stop(sprintf("the data-set table lacks: %s", paste(miss, collapse = ", ")))
  if (!all(ds$n_tp == 2L)) kn_l2cf_stop("a data set of the table is not a two-time-point data set")
  if (!all(ds$rate_id == "lit2")) kn_l2cf_stop("a data set of the table has another rate than lit2 (15.5: stage C has one rate)")
  x <- kn_run2_join_rates(ds, pops)
  if (anyDuplicated(x$dataset_id)) kn_l2cf_stop("a data set id is in the table twice")
  if (anyNA(x$group) || !all(x$group %in% c("cpl", "cpl-chr", "cpl-hng"))) kn_l2cf_stop("a data set has a group that is not one of cpl, cpl-chr, cpl-hng (G1)")
  x$method <- "karst"; x$variant <- "default"; x$arm <- "both"
  x[order(x$dataset_id, method = "radix"), , drop = FALSE]
}
# The counts: data sets per stage, group and level; the first and the main tables' fits; the mode check's data sets and starts. Returns data.frame(item, value, expected, match); `expected` is derived from the
# table (data sets x 5 forms x 2 arms), or the production counts of note 12.2 when `production` is TRUE.
kn_l2cf_frame_counts <- function(rows, production = FALSE, n_refused = NA_integer_) {
  tim <- rows[rows$stage == "timing", , drop = FALSE]; mn <- rows[rows$stage == "main", , drop = FALSE]
  mo <- tim[tim$group == "cpl", , drop = FALSE]
  v <- c(datasets_timing = nrow(tim), datasets_main = nrow(mn), fits_first = nrow(tim) * length(KL2CF$variants_fit) * 2L, fits_main = nrow(mn) * length(KL2CF$variants_fit) * 2L,
         mode_datasets = nrow(mo), mode_starts = nrow(mo) * length(KL2CF$variants_modes))
  ex <- if (production) KL2CF$production[names(v)] else v
  extra <- data.frame(item = c("conditions_timing", "levels_in_mode_datasets", "generators_in_mode_datasets", "designs_in_mode_datasets", "base_seeds_timing", "refused_m4_starts"),
                      value = c(length(unique(tim$condition_id)), length(unique(mo$cpl_level_id)), length(unique(mo$generator)), length(unique(mo$design_id)), length(unique(tim$base_seed)), n_refused),
                      expected = c(if (production) 11L else NA_integer_, if (production) 5L else NA_integer_, if (production) 2L else NA_integer_, if (production) 9L else NA_integer_, if (production) 1L else NA_integer_, NA_integer_), stringsAsFactors = FALSE)
  extra$match <- is.na(extra$expected) | extra$value == extra$expected
  rbind(data.frame(item = names(v), value = as.integer(v), expected = as.integer(ex), match = as.integer(v) == as.integer(ex), stringsAsFactors = FALSE), extra)
}
# L2D-CPL change (end)


# ---- 7. The task tables (2.2) ---------------------------------------------------------------------------------------------------------------------------------
# Rows for one (arm, variant) on the data sets `ids`: the runner's own kn_run2_rows() on the stage-2 baseline rows (method karst, variant default, two time points), the seed key of the stored
# default fit written over the key the runner gives (route 1 of the plug-in note 3.4), as kn_l2d_task_rows of stage 3 does.
kn_l2cf_task_rows <- function(base, ids, arm, variant, purpose) {   # L2D-S6 change: renamed   # L2D-CPL change: names
  b <- base[base$method == "karst" & base$variant == "default" & base$dataset_id %in% ids & base$n_tp == 2L, , drop = FALSE]
  b <- b[kn_run2_in_arm(b$arm, arm), , drop = FALSE]; b <- b[!duplicated(b$dataset_id), , drop = FALSE]
  if (!nrow(b)) return(NULL)
  r <- kn_run2_rows(b, "fit", purpose, "karst", arm, variant)
  r$seed_key <- sprintf("fit|%s|karst|default", r$dataset_id)
  r
}
# L2D-CPL change (begin; replaces lines 170-231 of the original: the four task tables of stage C)
# `base`: kn_l2cf_rows() (the data sets with beta_own, method karst, variant default, arm both); `rows`: the same. Returns list(first, modes, main, modes_refused) of finished tables. Every assertion is a stop S-C2.
kn_l2cf_task_tables <- function(base, expected_production = FALSE) {
  chk <- function(cond, msg) if (!isTRUE(cond)) kn_l2cf_stop(msg)
  rows <- base
  mk <- function(sub, arm, variants, purpose) lapply(variants, function(v) { if (!nrow(sub)) NULL else kn_l2cf_task_rows(base, sub$dataset_id, arm, v, purpose) })
  flat <- function(l) do.call(rbind, Filter(Negate(is.null), unlist(l, recursive = FALSE)))
  tim <- rows[rows$stage == "timing", , drop = FALSE]; mn <- rows[rows$stage == "main", , drop = FALSE]
  both_arms <- function(sub, variants, purpose) flat(lapply(c("oracle", "default"), function(a) mk(sub, a, variants, purpose)))
  first <- both_arms(tim, KL2CF$variants_fit, KL2CF$purposes[["first"]])
  main <- both_arms(mn, KL2CF$variants_fit, KL2CF$purposes[["main"]])
  mo <- tim[tim$group == "cpl", , drop = FALSE]
  modes <- flat(list(mk(mo, "oracle", KL2CF$variants_modes, KL2CF$purposes[["modes"]])))
  # rule M (note 15.7): the m4 starts of U4 that the assertion |u_1 - u_2| >= 0.1 refuses are not in the modes table (no task would end in a record); they are listed in `refused`, not redrawn
  refused <- NULL
  if (!is.null(modes) && nrow(modes)) {
    is_ref <- vapply(seq_len(nrow(modes)), function(i) grepl("^L2d-U4[ab]-m4$", modes$variant[i]) && kn_l2d_mode_refused_start(modes$dataset_id[i], sub("^L2d-(U4[ab])-m4$", "\\1", modes$variant[i]), "cpl"), NA)
    refused <- modes[is_ref, c("dataset_id", "variant", "arm", "row_id"), drop = FALSE]; modes <- modes[!is_ref, , drop = FALSE]
  }
  n_refused <- if (is.null(refused)) 0L else nrow(refused)
  n <- c(first = if (is.null(first)) 0L else nrow(first), modes = if (is.null(modes)) 0L else nrow(modes), main = if (is.null(main)) 0L else nrow(main))
  tabs <- list(first = first, modes = modes, main = main)
  all_ids <- unlist(lapply(tabs, function(t) if (is.null(t)) NULL else t$row_id))
  chk(!anyDuplicated(all_ids), "a fit id is in two tables")
  for (nm in names(tabs)) { t <- tabs[[nm]]; if (is.null(t)) next
    chk(all(t$purpose == KL2CF$purposes[[nm]]), sprintf("a row of the %s table has another purpose than its table's", nm))
    chk(all(t$seed_key == sprintf("fit|%s|karst|default", t$dataset_id)), "a seed key is not fit|<dataset_id>|karst|default")
    chk(all(ifelse(t$arm == "default" | t$arm == "both", t$beta_fit == KL2CF$beta_default, t$beta_fit == t$beta_own)), "a beta_fit is neither 5e-5 (default arm) nor the population's own rate (oracle arm)")
    chk(all(t$variant %in% (if (nm == "modes") KL2CF$variants_modes else KL2CF$variants_fit)), sprintf("a row of the %s table has a variant that is not its table's", nm)) }
  chk(n[["modes"]] == 0L || all(modes$arm == "oracle"), "a mode row is not in the oracle arm")
  chk(n[["modes"]] == 0L || all(modes$dataset_id %in% mo$dataset_id), "a mode row is on a data set that is not an event-free data set of the timing stage")
  chk(n[["first"]] == 0L || !any(first$dataset_id %in% mn$dataset_id), "a data set of the main stage is in the first table")
  chk(n[["main"]] == 0L || !any(main$dataset_id %in% tim$dataset_id), "a data set of the timing stage is in the main table")
  chk(n[["first"]] == 0L || all(table(first$dataset_id, first$arm, first$variant) == 1L), "the first table does not hold each data set once per arm and form")
  chk(n[["main"]] == 0L || all(table(main$dataset_id, main$arm, main$variant) == 1L), "the main table does not hold each data set once per arm and form")
  fc <- kn_l2cf_frame_counts(rows, production = expected_production, n_refused = n_refused)
  chk(all(fc$match), sprintf("the counts differ from the plan: %s", paste(fc$item[!fc$match], collapse = ", ")))
  chk(n[["first"]] == fc$value[fc$item == "fits_first"] && n[["main"]] == fc$value[fc$item == "fits_main"] && n[["modes"]] + n_refused == fc$value[fc$item == "mode_starts"], "a table has another number of rows than the frame's counts")
  list(first = if (n[["first"]]) kn_run2_finish(list(first)) else NULL, modes = if (n[["modes"]]) kn_run2_finish(list(modes)) else NULL, main = if (n[["main"]]) kn_run2_finish(list(main)) else NULL, modes_refused = refused, counts = fc)
}
# L2D_C.6bfix (begin; findings 4 and 10: the stored default records are read and judged here; the table plans no L2d-U0)
# The hashes the stored records must carry: the runner_hash and the code_hash of the records that stage 6's source check judged (its table l2d_s6_chk_source_records.tsv, columns runner_hash and code_hash; a plain
# table with no `split` column). One value of each is required: the checked records are one set of stage-2 fits. `ref`: that table (or any data frame with the two columns).
kn_l2cf_ref_hashes <- function(ref) {
  if (!is.data.frame(ref) || !all(c("runner_hash", "code_hash") %in% names(ref))) kn_l2cf_stop("the reference table lacks runner_hash or code_hash")
  r <- unique(as.character(ref$runner_hash)); cc <- unique(as.character(ref$code_hash))
  if (length(r) != 1L || is.na(r) || length(cc) != 1L || is.na(cc)) kn_l2cf_stop("the checked records of stage 6 hold more than one runner hash or code hash (or none): the stored records cannot be judged")
  list(runner_hash = r, code_hash = cc)
}
# The items one stored default record must meet (the per-record items of stage 6's source check, items 4 and 5, and stage 1's rule for a record it can use): status ok with a prediction on the nodes (the convergence is not an item);   # L2D_C.12d_fix
# seed_key equal to key0 and seed equal to the seed of key0; runner_hash and code_hash equal to the references. `rec`: the record or NULL. Returns the failed items (character(0) when the record is usable).
kn_l2cf_record_items <- function(rec, dataset_id, ref) {
  if (is.null(rec)) return("no record")
  key0 <- kn_l2d_key0(dataset_id); f <- character(0)
  bad <- function(cond, what) if (!isTRUE(cond)) f <<- c(f, what)
  bad(identical(rec$status, "ok") && !isTRUE(rec$extra$not_defined), "status not ok")
  bad(identical(rec$prediction_on, "nodes") && is.data.frame(rec$prediction) && nrow(rec$prediction) > 0L, "no prediction on the nodes")
  # L2D_C.12d_fix: `convergence` is not an item (stage 1 and the scorers use a record of status ok with a prediction whatever its convergence); kn_l2cf_stored_table() reports it beside
  bad(identical(as.character(rec$seed_key), key0) && length(rec$seed) == 1L && identical(as.integer(rec$seed), as.integer(kn_run2_seed(key0))), "seed key or seed is not key0's")
  bad(identical(as.character(rec$runner_hash), ref$runner_hash), "runner_hash differs from the checked records'")
  bad(identical(as.character(rec$code_hash), ref$code_hash), "code_hash differs from the checked records'")
  f
}
# The stored default record of every data set of `b` (columns dataset_id, rate_id) in both arms, read from stage 2's root through the guard and judged by kn_l2cf_record_items(). One row per data set:
# dataset_id, usable (both records meet every item), why_oracle, why_default (the failed items, separated by "; ").
# L2D_C.12d_fix (begin; the convergence of each stored record is read and reported, not judged)
kn_l2cf_stored_table <- function(b, run2_root, ref) {
  kn_run2_assert_guard()
  one <- function(id, rate, arm) {
    f <- kn_l2d_record_file(run2_root, rate, kn_l2d_fit_id(id, arm, "default"))
    rec <- if (file.exists(f) && file.exists(paste0(f, ".run.tsv"))) kn_l2d_read_rds(f) else NULL
    cv <- if (is.null(rec) || length(rec$convergence) != 1L) NA_integer_ else suppressWarnings(as.integer(rec$convergence))
    list(items = kn_l2cf_record_items(rec, id, ref), conv = cv)
  }
  rows <- lapply(seq_len(nrow(b)), function(i) {
    wo <- one(b$dataset_id[i], b$rate_id[i], "oracle"); wd <- one(b$dataset_id[i], b$rate_id[i], "default")
    data.frame(dataset_id = b$dataset_id[i], usable = !length(wo$items) && !length(wd$items), why_oracle = paste(wo$items, collapse = "; "), why_default = paste(wd$items, collapse = "; "),
               conv_oracle = wo$conv, conv_default = wd$conv, stringsAsFactors = FALSE)
  })
  do.call(rbind, rows)
}
# L2D_C.12d_fix (end)
# The task table of the pure-GRF cross-check (note 9). `base`: development rows of the stage-2 baseline table; `stored`: kn_l2cf_stored_table() of the cross-check's data sets; `u2_have`: data set ids whose U2 record of stage 4
# exists (or NULL). The data sets: the four controls, rates lit1 to lit3, two-time-point designs, karst default rows, taken once per data set (oracle arm). The stored default record is U0 and is never fitted again: a data set whose stored
# records (either arm) do not meet every item is left out of the table, listed and counted. Returns list(table, counts, per_wavelength, left_out).
kn_l2cf_xw_tables <- function(base, stored, u2_have = NULL) {
  chk <- function(cond, msg) if (!isTRUE(cond)) kn_l2cf_stop(msg)
  b <- base[base$method == "karst" & base$variant == "default" & base$n_tp == 2L & base$condition_id %in% KL2CF$xw_conditions & base$rate_id %in% KL2CF$xw_rates, , drop = FALSE]
  b <- b[kn_run2_in_arm(b$arm, "oracle"), , drop = FALSE]; b <- b[!duplicated(b$dataset_id), , drop = FALSE]
  chk(nrow(b) > 0L, "no stored two-time-point data set of the four controls at lit1 to lit3")
  chk(all(b$condition_id %in% KL2CF$xw_conditions), "a data set of another condition than the four controls")
  if (is.function(stored)) stored <- stored(b)   # a function of the data sets: the records are read for exactly these
  chk(is.data.frame(stored) && all(c("dataset_id", "usable") %in% names(stored)) && all(b$dataset_id %in% stored$dataset_id), "the table of the stored records does not cover every data set of the cross-check")
  has_u0 <- b$dataset_id %in% stored$dataset_id[stored$usable %in% TRUE]
  b_all <- b
  left <- b[!has_u0, c("dataset_id", "condition_id", "rate_id", "generator"), drop = FALSE]
  left <- cbind(left, stored[match(left$dataset_id, stored$dataset_id), c("why_oracle", "why_default"), drop = FALSE], stringsAsFactors = FALSE)
  b <- b[has_u0, , drop = FALSE]
  # L2D_C.12d_fix (begin; the convergence of every stored record, per data set and arm: reported, never a reason to leave a data set out)
  conv <- do.call(rbind, lapply(c("oracle", "default"), function(a) data.frame(dataset_id = b_all$dataset_id, condition_id = b_all$condition_id, rate_id = b_all$rate_id, arm = a,
                                                                              convergence = stored[[paste0("conv_", a)]][match(b_all$dataset_id, stored$dataset_id)], planned = has_u0, stringsAsFactors = FALSE)))
  conv <- conv[order(conv$dataset_id, conv$arm, method = "radix"), , drop = FALSE]
  conv_other_ds <- unique(conv$dataset_id[!(conv$convergence %in% 0L)])
  # L2D_C.12d_fix (end)
  chk(nrow(b) > 0L, "no data set of the cross-check has a usable stored default record in both arms")
  has_u2 <- b$dataset_id %in% as.character(u2_have)
  parts <- list()
  add <- function(v, keep) { s <- b[keep, , drop = FALSE]; if (nrow(s)) parts[[length(parts) + 1L]] <<- kn_l2cf_task_rows(b, s$dataset_id, "oracle", v, KL2CF$purposes[["xw"]]) }
  add("L2d-U2", !has_u2); add("L2d-U3", rep(TRUE, nrow(b))); add("L2d-U4a", rep(TRUE, nrow(b))); add("L2d-U4b", rep(TRUE, nrow(b)))
  x <- do.call(rbind, parts)
  chk(!is.null(x) && !anyDuplicated(x$row_id), "the cross-check table has a fit id twice")
  chk(all(x$purpose == KL2CF$purposes[["xw"]]) && all(x$variant %in% KL2CF$variants_xw) && all(x$arm == "oracle"), "a row of the cross-check table has another purpose, variant or arm than its table's")
  chk(!any(x$variant == "L2d-U0") && !any(x$dataset_id %in% left$dataset_id), "the cross-check table plans an L2d-U0 fit or a fit on a data set that was left out")
  chk(all(x$seed_key == sprintf("fit|%s|karst|default", x$dataset_id)), "a seed key is not fit|<dataset_id>|karst|default")
  chk(all(x$beta_fit == x$beta_own), "a beta_fit of the oracle arm is not the population's own rate")
  b_all$wavelength <- sub("^G-", "", b_all$condition_id)
  counts <- as.data.frame(table(condition_id = b$condition_id, rate_id = b$rate_id, generator = b$generator), stringsAsFactors = FALSE); names(counts)[names(counts) == "Freq"] <- "n_datasets"
  counts <- counts[counts$n_datasets > 0L, , drop = FALSE]
  per <- do.call(rbind, lapply(sort(unique(b_all$condition_id), method = "radix"), function(cn) { d <- b[b$condition_id == cn, , drop = FALSE]
    data.frame(condition_id = cn, n_datasets = nrow(d), n_base_seeds = length(unique(d$base_seed)), n_left_out = sum(left$condition_id == cn), n_u2_planned = sum(!has_u2[b$condition_id == cn]),
               n_fits = sum(x$dataset_id %in% d$dataset_id), n_conv_other = sum(d$dataset_id %in% conv_other_ds), n_conv_other_left_out = sum(left$condition_id == cn & left$dataset_id %in% conv_other_ds), stringsAsFactors = FALSE) }))   # L2D_C.12d_fix
  list(table = kn_run2_finish(list(x)), counts = counts, per_wavelength = per, left_out = left, convergence = conv)   # L2D_C.12d_fix
}
# L2D_C.6bfix (end)
# The arrangement of one data set's truth files: the three link names under <root>/truths/truth/<rate_id>/ and the files of step C.4 they point to under <root>/truths/<generator>/. Returns data.frame(link, source).
# The links are absolute (the strict guard of the runner refuses a file.symlink() whose target is a relative path: it resolves it against the working directory).
kn_l2cf_link_plan <- function(root, row) {
  nm <- c(paste0(row$dataset_id, "__truth.rds"), paste0(row$dataset_id, "__truth.rds.run.tsv"), paste0(row$dataset_id, "__nodes.tsv"))
  data.frame(link = file.path(root, "truths", "truth", row$rate_id, nm), source = file.path(root, "truths", row$generator, nm), stringsAsFactors = FALSE)
}
# Makes the links (add-only: a link that exists and points to the same file is left; one that points elsewhere is a stop). Returns list(made, kept, missing).
kn_l2cf_link_make <- function(root, rows) {
  made <- 0L; kept <- 0L; missing <- character(0)
  for (i in seq_len(nrow(rows))) {
    p <- kn_l2cf_link_plan(root, rows[i, , drop = FALSE])
    kn_run2_assert_guard(); for (f in c(p$link, p$source)) kn_assert_dev_path(f)
    if (!all(file.exists(p$source))) { missing <- c(missing, rows$dataset_id[i]); next }
    dir.create(dirname(p$link[1L]), recursive = TRUE, showWarnings = FALSE)
    for (j in seq_len(nrow(p))) {
      target <- normalizePath(p$source[j], mustWork = TRUE)
      cur <- Sys.readlink(p$link[j])
      if (nzchar(cur) && !is.na(cur) || file.exists(p$link[j])) {
        if (!identical(cur, target)) kn_l2cf_stop(sprintf("%s exists and is not the link to %s", p$link[j], target))
        kept <- kept + 1L
      } else { if (!isTRUE(file.symlink(target, p$link[j]))) kn_l2cf_stop(sprintf("could not link %s", p$link[j])); made <- made + 1L }
    }
  }
  list(made = made, kept = kept, missing = missing)
}
# The parent of an old export row is not used in stage C (no export).
# L2D-CPL change (end)


# The manifest the submit script reads: one `output` row per task table (file tables/<name>), `input` rows, the build hash and the sha256 of the checks gate file.   # L2D-CPL change
kn_l2cf_manifest <- function(outputs, inputs, build_sha, gate_sha) {   # L2D-S6 change: renamed   # L2D-CPL change: names
  rows <- list()
  for (f in outputs) rows[[length(rows) + 1L]] <- data.frame(role = "output", file = file.path("tables", basename(f)), sha256 = kn_run2_sha256(f), stringsAsFactors = FALSE)
  for (f in inputs) rows[[length(rows) + 1L]] <- data.frame(role = "input", file = f, sha256 = kn_run2_sha256(f), stringsAsFactors = FALSE)
  rows[[length(rows) + 1L]] <- data.frame(role = "build", file = "lib_l2d_form3/karst", sha256 = build_sha, stringsAsFactors = FALSE)   # L2D-S6 change
  rows[[length(rows) + 1L]] <- data.frame(role = "gate", file = KL2CF$gate_checks, sha256 = gate_sha, stringsAsFactors = FALSE)   # L2D-S6 change   # L2D-CPL change: names
  do.call(rbind, rows)
}

# ---- 8. The jobs (run as a script) --------------------------------------------------------------------------------------------------------------------------------
# L2D-CPL change (begin; replaces lines 244-311 of the original)
kn_l2cf_args <- function(a) {
  opt <- function(k, d = NULL) if (k %in% a) a[match(k, a) + 1L] else d
  list(mode = a[1L], l2d = opt("--l2d-root"), datasets = opt("--datasets"), populations = opt("--populations"), baseline = opt("--baseline"), out = opt("--out"), stored = opt("--stored"), run2 = opt("--run2-root"), ref = opt("--ref-records"), u2 = opt("--u2-have"),   # L2D_C.6bfix
       production = "--production" %in% a)
}
kn_l2cf_say <- function(...) cat(sprintf(...), "\n", sep = "")
kn_l2cf_write_tsv <- function(x, f) { kn_run2_write_tsv(x, f); invisible(f) }
# The file name of every table the script reads or names must not hold a sealed id (the guard checks the paths of the reads); the tables themselves are read through kn_split_guard_start() by the caller.
kn_l2cf_main <- function(argv, tab = NULL, pops = NULL, base = NULL) {
  kn_l2cf_refuse_args(argv); kn_l2cf_refuse_supersede()
  A <- kn_l2cf_args(argv)
  if (is.na(A$mode) || !(A$mode %in% c("frame", "tasks", "link", "xw"))) stop("usage: kn_l2d_cpl_fit_tasks_Ver3.R frame|tasks|link|xw ...", call. = FALSE)   # L2D_C.6bfix   # L2D_C.12d_fix
  if (is.null(A$l2d)) stop("--l2d-root is required", call. = FALSE)
  label <- kn_l2cf_label_of_root(A$l2d)
  study <- Sys.getenv("KN_STUDY")
  kn_run2_assert_guard()
  if (A$mode == "xw") {
    out <- if (is.null(A$out)) file.path(A$l2d, "xw", "tables") else A$out
    # L2D_C.6bfix (begin; finding 10: the stored records are read, not listed by hand)
    if (!is.null(A$stored)) stop("refused: --stored is replaced by --run2-root and --ref-records (the stored default records are read and judged by the per-record items of stage 6)", call. = FALSE)
    if (is.null(base) || is.null(A$run2) || is.null(A$ref)) stop("--baseline, --run2-root and --ref-records are required for xw", call. = FALSE)
    abs_study <- function(p) if (grepl("^/", p)) p else file.path(Sys.getenv("KN_STUDY"), p)
    ref <- kn_l2cf_ref_hashes(kn_l2d_read_tsv(abs_study(A$ref)))
    stored <- function(b) kn_l2cf_stored_table(b, abs_study(A$run2), ref)
    # L2D_C.6bfix (end)
    u2 <- if (!is.null(A$u2)) kn_l2cf_read_tsv(A$u2, "dataset_id")$dataset_id else NULL
    g <- kn_l2cf_gate_check(study, label, KL2CF$tables[["xw"]])
    if (!g$ok && !grepl("gate:", g$why) && !grepl("constant", g$why)) kn_l2cf_stop(sprintf("the library of stage 6 does not hold: %s", g$why))   # only the library is judged when the table is made; the gates are judged at the submission
    X <- kn_l2cf_xw_tables(base, stored, u2)
    f <- file.path(out, KL2CF$tables[["xw"]]); kn_run2_write_tsv(X$table, f)
    kn_l2cf_write_tsv(X$counts, file.path(out, "l2d_cpl_xw_counts.tsv")); kn_l2cf_write_tsv(X$per_wavelength, file.path(out, "l2d_cpl_xw_per_wavelength.tsv"))
    kn_l2cf_write_tsv(X$left_out, file.path(out, "l2d_cpl_xw_left_out.tsv"))   # L2D_C.6bfix
    kn_l2cf_write_tsv(X$convergence, file.path(out, "l2d_cpl_xw_convergence.tsv"))   # L2D_C.12d_fix
    gate_sha <- if (file.exists(file.path(study, KL2CF$gate_checks))) kn_run2_sha256(file.path(study, KL2CF$gate_checks)) else NA_character_
    build <- if (g$ok) g$build else tryCatch(kn_l2cf_build_sha256(file.path(study, "lib_l2d_form3", "karst")), error = function(e) NA_character_)
    man <- kn_l2cf_manifest(f, c(A$baseline, A$ref, A$u2), build, gate_sha); kn_run2_write_tsv(man, file.path(out, "run2_tables_manifest.tsv"))   # L2D_C.6bfix
    # L2D_C.6bfix (begin; the data sets left out are counted and named in the output)
    kn_l2cf_say("cross-check table %s: %d rows (%s); %d data sets; per wavelength: %s", basename(f), nrow(X$table), paste(names(table(X$table$variant)), as.vector(table(X$table$variant)), sep = ":", collapse = " "),
                sum(X$per_wavelength$n_datasets), paste(sprintf("%s %d", X$per_wavelength$condition_id, X$per_wavelength$n_datasets), collapse = ", "))
    kn_l2cf_say("cross-check: %d data set(s) LEFT OUT (no usable stored default record in both arms; listed in l2d_cpl_xw_left_out.tsv): %s", nrow(X$left_out), paste(sprintf("%s %d", X$per_wavelength$condition_id, X$per_wavelength$n_left_out), collapse = ", "))
    # L2D_C.6bfix (end)
    kn_l2cf_say("cross-check: data sets planned with a stored record of convergence other than 0 (either arm; kept, reported beside): %s", paste(sprintf("%s %d", X$per_wavelength$condition_id, X$per_wavelength$n_conv_other), collapse = ", "))   # L2D_C.12d_fix
    return(invisible(0L))
  }
  if (is.null(tab)) stop("--datasets is required", call. = FALSE)
  out <- if (is.null(A$out)) file.path(A$l2d, "tables") else A$out
  if (A$mode == "link") {
    rows <- tab[tab$n_tp == 2L, , drop = FALSE]
    r <- kn_l2cf_link_make(A$l2d, rows)
    kn_l2cf_say("link: %d link(s) made, %d already in place, %d data set(s) without their truth files", r$made, r$kept, length(r$missing))
    if (length(r$missing)) { kn_l2cf_write_tsv(data.frame(dataset_id = r$missing, stringsAsFactors = FALSE), file.path(out, "l2d_cpl_link_missing.tsv")); return(invisible(1L)) }
    return(invisible(0L))
  }
  if (is.null(pops)) stop("--populations is required", call. = FALSE)
  rows <- kn_l2cf_rows(tab, pops)
  fc <- kn_l2cf_frame_counts(rows, A$production)
  kn_l2cf_say("L2d stage C %s (%s), label %s: %d data sets", A$mode, KL2CF$version, label, nrow(rows))
  if (A$mode == "frame") {
    kn_l2cf_write_tsv(fc, file.path(out, "l2d_cpl_frame_counts.tsv")); print(fc)
    if (!all(fc$match)) { kn_l2cf_say("STOP S-C2: %d count(s) differ from the note's: %s", sum(!fc$match), paste(fc$item[!fc$match], collapse = ", ")); return(invisible(1L)) }
    return(invisible(0L))
  }
  g <- kn_l2cf_gate_check(study, label, KL2CF$tables[["first"]])
  if (!g$ok && !grepl("gate:", g$why) && !grepl("constant", g$why)) kn_l2cf_stop(sprintf("the library of stage 6 does not hold: %s", g$why))   # only the library is judged when the table is made; the gates are judged at the submission
  build <- if (g$ok) g$build else tryCatch(kn_l2cf_build_sha256(file.path(study, "lib_l2d_form3", "karst")), error = function(e) NA_character_)
  gate_sha <- if (file.exists(file.path(study, KL2CF$gate_checks))) kn_run2_sha256(file.path(study, KL2CF$gate_checks)) else NA_character_
  tabs <- kn_l2cf_task_tables(rows, A$production)
  outs <- character(0)
  for (nm in c("first", "modes", "main")) {
    if (is.null(tabs[[nm]])) next
    f <- file.path(out, KL2CF$tables[[nm]]); kn_run2_write_tsv(tabs[[nm]], f); outs <- c(outs, f)
    kn_l2cf_say("task table %s: %d rows (%s)", basename(f), nrow(tabs[[nm]]), paste(names(table(tabs[[nm]]$arm)), as.vector(table(tabs[[nm]]$arm)), sep = ":", collapse = " "))
  }
  if (!is.null(tabs$modes_refused)) { kn_l2cf_write_tsv(tabs$modes_refused, file.path(out, "l2d_cpl_modes_refused.tsv")); outs <- c(outs, file.path(out, "l2d_cpl_modes_refused.tsv"))
    for (f in c("L2d-U4a-m4", "L2d-U4b-m4")) kn_l2cf_say("refused m4 start %s: %d data set(s) (no start; not redrawn)", f, sum(tabs$modes_refused$variant == f)) }
  kn_l2cf_write_tsv(tabs$counts, file.path(out, "l2d_cpl_frame_counts.tsv")); outs <- c(outs, file.path(out, "l2d_cpl_frame_counts.tsv"))
  man <- kn_l2cf_manifest(outs, c(A$datasets, A$populations), build, gate_sha)
  kn_run2_write_tsv(man, file.path(out, "run2_tables_manifest.tsv"))
  n_rows <- function(x) if (is.null(x)) 0L else nrow(x)   # L2D_C.6bfix (remark 13: a table that is not made counts 0, not an empty field)
  kn_l2cf_say("manifest written with %d row(s); counts reached: first %d, modes %d, main %d", nrow(man), n_rows(tabs$first), n_rows(tabs$modes), n_rows(tabs$main))   # L2D_C.6bfix
  invisible(0L)
}
# L2D-CPL change (end)

local({
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  if (!is.na(this) && identical(basename(this), "kn_l2d_cpl_fit_tasks_Ver3.R")) {   # L2D_C.6bfix   # L2D_C.12d_fix
    Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
    source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) kn_guard first
    suppressPackageStartupMessages(library(digest))                                   # (2) packages and sources
    if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
    for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_l2d_s6_checks_Ver2.R"))   # L2D-CPL change: the stage-1 and measures libraries are not needed by the task tables
      source(file.path(Sys.getenv("KN_STUDY"), "R", f))
    argv <- commandArgs(trailingOnly = TRUE)
    if (!length(argv) || !(argv[[1L]] %in% c("frame", "tasks", "link", "xw"))) stop("usage: kn_l2d_cpl_fit_tasks_Ver3.R frame|tasks|link|xw ...", call. = FALSE)   # L2D_C.6bfix   # L2D_C.12d_fix
    opt <- function(k) if (k %in% argv) argv[match(k, argv) + 1L] else NULL   # L2D-CPL change: names
    abs_path <- function(p) if (is.null(p)) NULL else if (grepl("^/", p)) p else file.path(Sys.getenv("KN_STUDY"), p)   # L2D-CPL change: names
    f_ds <- abs_path(opt("--datasets")); f_pop <- abs_path(opt("--populations")); f_base <- abs_path(opt("--baseline"))   # L2D-CPL change: names
    tab <- if (!is.null(f_ds)) kn_split_guard_start(f_ds) else NULL                       # (3) the guard, LAST: the tables of the frame through it   # L2D-CPL change: names
    pops <- if (!is.null(f_pop)) kn_split_guard_start(f_pop) else NULL   # L2D-CPL change: names
    base <- if (!is.null(f_base)) kn_split_guard_start(f_base) else NULL   # L2D-CPL change: names
    if (is.null(tab) && is.null(pops) && is.null(base)) kn_split_guard_start()   # L2D-CPL change: names
    if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)
    quit(status = kn_l2cf_main(argv, tab, pops, base))   # L2D-CPL change
  }
})
