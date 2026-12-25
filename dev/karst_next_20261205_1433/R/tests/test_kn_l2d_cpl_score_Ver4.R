# test_kn_l2d_cpl_score_Ver4.R: Ver4 of R/tests/test_kn_l2d_cpl_score_Ver3.R (unchanged), the fix of step L2D_C.13_fix: the scorer is R/kn_l2d_cpl_score_Ver3.R and the two job scripts are the Ver4 files; the marked-copy pairs Ver2 to Ver3 and Ver3 to Ver4 are added; section 2b tests the frame of the cross-check (changed lines carry `L2D_C.13_fix`).
# test_kn_l2d_cpl_score_Ver3.R: Ver3 of R/tests/test_kn_l2d_cpl_score_Ver2.R (unchanged), the fix of step L2D_C.12d: the task-table script and the four shell scripts are the Ver3 files; the marked-copy pairs compare each Ver3 with its Ver2; nothing else is changed (changed lines carry `L2D_C.12d_fix`).   # L2D_C.12d_fix
# test_kn_l2d_cpl_score_Ver2.R: Ver2 of R/tests/test_kn_l2d_cpl_score.R (unchanged), fix round L2D_C.6bfix of audit L2D_C.6b: the scorer, the task tables and the four shell scripts are the Ver2 files; the marked-copy pairs compare each Ver2 with its Ver1 (marker `L2D_C.6bfix`); nothing else is changed (changed lines carry `L2D_C.6bfix`).   # L2D_C.6bfix
# test_kn_l2d_cpl_score.R -- step C.5 (code C): the curve scorer R/kn_l2d_cpl_score_Ver2.R on SYNTHETIC tables (design/D2d_COUPLING_r2.md 13, 14, 15.7; PLAN_L2d_AMENDMENT_3_r3.md 8.5, 8.6).   # L2D_C.6bfix
#   Rscript R/tests/test_kn_l2d_cpl_score_Ver4.R   # L2D_C.6bfix   # L2D_C.13_fix
# What is tested: 1 the marked copies differ from their originals only in marked lines (the scorer, the task tables, the four shell scripts); 2 the sets, cells and keys of the two readings (curve, cross-check); 3 reading 1 (words along the curve and
# the sentences), reading 2 (the trend within base), reading 3 (U0's adaptation), reading 4 (the displacement and the branch of U4, the beside readings), reading 5 (R and its sentences), the predictions of record, the mode check of U4 by rule M, and
# M3 after the fits, each on a table made here with a known answer; 4 the protocol check names every file the scorer sources. No data set, population, fit or table of the study is read.
args_ <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args_[grep("^--file=", args_)])))
study <- normalizePath(file.path(here, "..", ".."))
n_ok <- 0L; fails <- 0L
ok <- function(cond, msg) { if (isTRUE(cond)) { n_ok <<- n_ok + 1L; cat("PASS", msg, "\n") } else { fails <<- fails + 1L; cat("FAIL", msg, "\n") } }
`%||%` <- function(a, b) if (is.null(a)) b else a
Sys.setenv(KN_STUDY = study)
suppressPackageStartupMessages(library(digest))
if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_measures.R", "kn_d4_score_lib.R", "kn_d4_table_lib.R", "kn_d4b_score_lib.R", "kn_l1e_lib_Ver3.R", "kn_l2d_cpl_lib.R", "kn_l2d_s6_checks_Ver2.R", "kn_l2d_cpl_prefit_Ver2.R", "kn_l2d_cpl_score_Ver3.R", "kn_l2d_cpl_fit_tasks_Ver3.R")) source(file.path(study, "R", f))   # L2D_C.6bfix   # L2D_C.12d_fix   # L2D_C.13_fix
kn_split_guard_start()      # the guard of the study's own design tables (no table of the study is read by this test); the tests read made-up files only
KL2D$n_boot <- 400L; KSC_BASE$n_boot <- 400L; KSC$n_boot <- 400L; KL2DP$n_boot <- 400L
# the marked-copy check of the entry test of stage 6 (a line that is not the original's must carry the marker, or lie between a begin and an end line of it; an unmarked deletion is found too)
diff_marked <- function(orig_file, new_file, marker) {
  a <- readLines(file.path(study, orig_file), warn = FALSE); b <- readLines(file.path(study, new_file), warn = FALSE)
  has <- grepl(marker, b); isbeg <- grepl(paste0(marker, " \\(begin"), b); isend <- grepl(paste0(marker, " \\(end\\)"), b)
  depth <- cumsum(isbeg) - cumsum(isend) + isend; marked <- has | depth > 0L
  n <- length(a); m <- length(b); L <- matrix(0, n + 1L, m + 1L); wj <- 1 + 1e-3 * !marked
  for (i in n:1) for (j in m:1) L[i, j] <- max(if (a[i] == b[j]) L[i + 1L, j + 1L] + wj[j] else 0, L[i + 1L, j], L[i, j + 1L])
  i <- 1L; j <- 1L; matched_b <- logical(m); matched_a <- logical(n)
  while (i <= n && j <= m) { if (a[i] == b[j] && abs(L[i, j] - (L[i + 1L, j + 1L] + wj[j])) < 1e-9) { matched_a[i] <- TRUE; matched_b[j] <- TRUE; i <- i + 1L; j <- j + 1L } else if (L[i + 1L, j] >= L[i, j + 1L]) i <- i + 1L else j <- j + 1L }
  unmarked_new <- which(!matched_b & !marked & nzchar(trimws(b)))
  idx_b <- which(matched_b); pos_b <- integer(n); pos_b[matched_a] <- idx_b
  prev <- 0L; bad_del <- integer(0); i <- 1L
  while (i <= n) {
    if (matched_a[i]) { prev <- pos_b[i]; i <- i + 1L; next }
    k <- i; while (k <= n && !matched_a[k]) k <- k + 1L
    nxt <- if (k <= n) pos_b[k] else m + 1L
    if (!any(marked[seq_len(m) > prev & seq_len(m) < nxt])) bad_del <- c(bad_del, i)
    i <- k
  }
  list(unmarked_new = unmarked_new, bad_del = bad_del, balanced = sum(isbeg) == sum(isend), n_new = sum(!matched_b), kept = sum(matched_a), n_old = n)
}
cat("== 1. the marked copies differ from their originals only in marked lines ==\n")
pairs <- list(c("R/kn_l2d_cpl_score.R", "R/kn_l2d_cpl_score_Ver2.R", "L2D_C.6bfix", "0.9"), c("R/kn_l2d_cpl_fit_tasks_Ver2.R", "R/kn_l2d_cpl_fit_tasks_Ver3.R", "L2D_C.12d_fix", "0.9"),
              c("hpc/l2d_cpl_fit_submit_Ver2.sh", "hpc/l2d_cpl_fit_submit_Ver3.sh", "L2D_C.12d_fix", "0.9"), c("hpc/l2d_cpl_fit_array_task_Ver2.sh", "hpc/l2d_cpl_fit_array_task_Ver3.sh", "L2D_C.12d_fix", "0.9"),
              c("hpc/l2d_cpl_fit_job_Ver2.sh", "hpc/l2d_cpl_fit_job_Ver3.sh", "L2D_C.12d_fix", "0.9"), c("hpc/l2d_cpl_fit_job_submit_Ver2.sh", "hpc/l2d_cpl_fit_job_submit_Ver3.sh", "L2D_C.12d_fix", "0.9"),   # L2D_C.12d_fix (the Ver3 files against their Ver2; the scorer against its Ver1)   # L2D_C.13_fix
              c("R/kn_l2d_cpl_score_Ver2.R", "R/kn_l2d_cpl_score_Ver3.R", "L2D_C.13_fix", "0.9"), c("hpc/l2d_cpl_fit_job_Ver3.sh", "hpc/l2d_cpl_fit_job_Ver4.sh", "L2D_C.13_fix", "0.9"), c("hpc/l2d_cpl_fit_job_submit_Ver3.sh", "hpc/l2d_cpl_fit_job_submit_Ver4.sh", "L2D_C.13_fix", "0.9"))   # L2D_C.13_fix
for (p in pairs) {
  d <- diff_marked(p[1L], p[2L], p[3L])
  ok(length(d$unmarked_new) == 0L && length(d$bad_del) == 0L && d$balanced && d$kept > as.numeric(p[4L]) * d$n_old, sprintf("%s: every line that is not %s's is marked `%s` (%d new, %d kept of %d, %d unmarked new, %d unmarked deletions)", p[2L], basename(p[1L]), p[3L], d$n_new, d$kept, d$n_old, length(d$unmarked_new), length(d$bad_del)))
}
gate_txt <- function(f) { x <- readLines(file.path(study, f)); i <- grep("^# L2D-CPL change \\(begin; the gate check of stage C", x); j <- grep("^# L2D-CPL change \\(end\\)", x); j <- j[j > i][1L]; x <- x[(i + 1L):(j - 1L)]; x[seq_len(grep("^# The gate-only mode", x)[1L] - 1L)] }
gt <- lapply(file.path("hpc", c("l2d_cpl_fit_submit_Ver3.sh", "l2d_cpl_fit_array_task_Ver3.sh", "l2d_cpl_fit_job_Ver4.sh", "l2d_cpl_fit_job_submit_Ver4.sh")), gate_txt)   # L2D_C.6bfix   # L2D_C.12d_fix   # L2D_C.13_fix
ok(length(gt[[1L]]) > 20L && all(vapply(gt[-1L], function(z) identical(z, gt[[1L]]), NA)), sprintf("the gate check is the same text in the four scripts (%d lines; the audit compares the texts)", length(gt[[1L]])))
bc <- vapply(file.path("hpc", c("l2d_cpl_fit_submit_Ver3.sh", "l2d_cpl_fit_array_task_Ver3.sh", "l2d_cpl_fit_job_Ver4.sh", "l2d_cpl_fit_job_submit_Ver4.sh")), function(f) sub('^l2d_cpl_build_const="([0-9a-f]{64})".*$', "\\1", grep("^l2d_cpl_build_const=", readLines(file.path(study, f)), value = TRUE)), "")   # L2D_C.6bfix   # L2D_C.12d_fix   # L2D_C.13_fix
ok(all(bc == KL2CF$build_sha256) && grepl("^[0-9a-f]{64}$", bc[[1L]]), "the build constant (64 digits) is the one of stage 6 in the four scripts and in R/kn_l2d_cpl_fit_tasks_Ver3.R")   # L2D_C.6bfix   # L2D_C.12d_fix

cat("== 2. the cells, sets and keys ==\n")
Kc <- kn_l2d_cpl_ksc("cpl"); Kx <- kn_l2d_cpl_ksc("xw")
ok(length(Kc$cells) == 16L && length(Kc$strata) == 11L && nrow(Kc$readings) == 16L && length(Kc$split_cells) == 5L && all(vapply(Kc$cells[Kc$split_cells], function(z) z$arm == "oracle" && z$set %in% KSCC$levels, NA)), "the curve: 16 cells (five levels each in both arms, the event condition, and the twin), 11 sets, the splits on the five main cells")
ok(length(Kx$cells) == 16L && length(Kx$strata) == 4L && length(Kx$split_cells) == 4L && all(Kx$readings$arm == "oracle"), "the cross-check: four wavelengths, each at lit1 to lit3 pooled and at each rate, oracle arm")
KSC <- Kc
ok(identical(kn_l2d_cell_key("m0p25", "oracle", "lit1-3", "common", "none", "all", "U3", "Cu"), "d1|table|l2d_cpl|cell|m0p25|oracle|lit1-3|common|none|all|U3|Cu"), "a cell key carries the level (the set): d1|table|l2d_cpl|cell|<set>|...")
s1 <- kn_l2d_cpl_sets_of("cpl", "m0p25", "cpl"); s2 <- kn_l2d_cpl_sets_of("cpl-chr", "str", "cpl"); s3 <- kn_l2d_cpl_sets_of("cpl-hng", "hng", "cpl")
ok(sum(s1) == 1L && s1[["m0p25"]] && sum(s2) == 1L && s2[["str_chr"]] && sum(s3) == 1L && s3[["hng"]], "the set of a data set: its level, <level>_chr with the event, hng for the twin; exactly one")
KSC <- Kx; sx <- kn_l2d_cpl_sets_of("bg-G", NA, "xw"); ok(sum(sx) == 1L && sx[["w0p8"]] && kn_l2d_cpl_sets_of("xw-1p6", NA, "xw")[["w1p6"]], "the cross-check's sets: stage 1's bg-G is the wavelength 0.8")
r <- tryCatch(kn_l2d_cpl_sets_of("cpl", "zzz", "xw"), error = function(e) "stopped"); ok(identical(r, "stopped"), "a group that belongs to no set of the reading stops")
KSC <- Kc
files_sourced <- function(f, seen = character(0)) {
  txt <- readLines(file.path(study, "R", f), warn = FALSE); txt <- txt[!grepl("^\\s*#", txt)]
  lb <- grep("^local\\(\\{", txt); txt <- if (!length(seen)) txt[lb[1L]:length(txt)] else if (length(lb)) txt[seq_len(lb[1L] - 1L)] else txt     # the top file: its script block only; a file it sources: what runs when it is sourced (not its own script block)
  k <- grep("source\\(|for \\(f in c\\(", txt); k <- unique(c(k, k + 1L)); k <- k[k <= length(txt)]
  m <- unique(gsub('"', '', unlist(regmatches(txt[k], gregexpr('"(kn_[A-Za-z0-9_]+\\.R)"', txt[k])))))
  src <- setdiff(m, c(f, seen)); src <- src[file.exists(file.path(study, "R", src))]
  unique(c(src, unlist(lapply(src, function(s) files_sourced(s, c(seen, f, src))))))
}
all_src <- sort(unique(c(files_sourced("kn_l2d_cpl_score_Ver3.R"), "kn_boot_guard.R", "kn_l2d_cpl_score_Ver3.R")))   # L2D_C.6bfix   # L2D_C.13_fix
need <- sub("^R/", "", KSC_SOURCED)
ok(all(all_src %in% need) && all(c("kn_l2d_cpl_lib.R", "kn_l2d_s6_checks_Ver2.R", "kn_l2d_cpl_prefit_Ver2.R", "kn_l2d_cpl_score_Ver3.R", "kn_split_guard.R") %in% need), sprintf("the protocol check lists every file the scorer sources, itself included (%d of %d files found by the text scan are listed)", sum(all_src %in% need), length(all_src)))   # L2D_C.6bfix   # L2D_C.13_fix
# the protocol check itself: a listing that is complete passes; a missing line and a changed file are stops
pdir <- tempfile("proto"); dir.create(pdir); pf <- file.path(pdir, "protocol_sha256.txt")
files <- KSC_SOURCED; writeLines(c("# protocol", paste0(vapply(files, function(f) digest::digest(file = file.path(study, f), algo = "sha256"), ""), "  ", files)), pf)
ok(isTRUE(kn_l2d_protocol_check(pf, study, files)), "the protocol check passes on a complete, true listing")
writeLines(readLines(pf)[-3L], file.path(pdir, "p2.txt")); r <- tryCatch(kn_l2d_protocol_check(file.path(pdir, "p2.txt"), study, files), error = function(e) conditionMessage(e)); ok(grepl("not listed", r), "made to fail: a file the scorer sources but the listing does not name is a stop")
x <- readLines(pf); x[3L] <- sub("^[0-9a-f]{64}", strrep("0", 64L), x[3L]); writeLines(x, file.path(pdir, "p3.txt")); r <- tryCatch(kn_l2d_protocol_check(file.path(pdir, "p3.txt"), study, files), error = function(e) conditionMessage(e)); ok(grepl("differs", r), "made to fail: a hash that differs is a stop")

# L2D_C.13_fix (begin; the frame of the cross-check: the pure functions)
cat("== 2b. L2D_C.13_fix: the frame of the cross-check (lit1 to lit3, the task table) ==\n")
mk_s1 <- function(ids, rate, kept = TRUE, reason = NA_character_) data.frame(dataset_id = ids, rate_id = rate, kept = kept, drop_reason = reason, stringsAsFactors = FALSE)
s1r <- rbind(mk_s1(paste0("a", 1:6), c("lit1", "lit2", "lit3", "lit1", "lit2", "lit3")), mk_s1(paste0("r", 1:4), "r1"), mk_s1("d1", "lit2", FALSE, "truth_invalid"), mk_s1("d2", "lit1", FALSE, "no_prediction"), mk_s1("lo", "lit3"))
planned0 <- c(paste0("a", 1:6), "d1", "d2")
f0 <- kn_l2d_cpl_xw_frame(s1r, planned0, "lo")
ok(identical(sort(f0$taken$dataset_id), paste0("a", 1:6)) && !length(f0$stop) && all(f0$taken$rate_id %in% c("lit1", "lit2", "lit3")), "the frame: the kept data sets of lit1 to lit3 that are not left out (6 of 11 kept rows; r1 and the left-out one are not taken); no stop")
ok(grepl("4 kept data set\\(s\\) with another rate are NOT taken \\(by rate: r1 4\\)", f0$lines[2L]) && grepl("2 planned but not kept by stage 1 \\(by reason: no_prediction 1, truth_invalid 1\\)", f0$lines[3L]) && grepl("1 of them on the table maker's left-out list; 6 taken", f0$lines[1L]), "the lines: the kept data sets left out by the rate rule are counted per rate, the planned ones that stage 1 did not keep per its reason, the left-out ones counted")
ok(f0$table$n[f0$table$item == "taken"] == 6L && f0$table$n[f0$table$item == "kept_not_taken_by_rate" & f0$table$key == "r1"] == 4L && f0$table$n[f0$table$item == "planned_not_kept_by_reason" & f0$table$key == "truth_invalid"] == 1L && !("split" %in% names(f0$table)), "the table of the counts has no split column")
f1 <- kn_l2d_cpl_xw_frame(s1r, setdiff(planned0, "a3"), "lo")
ok(length(f1$stop) == 1L && grepl("not in the cross-check's task table", f1$stop) && grepl("a3", f1$stop), "made to fail: a data set the step would take that the task table does not plan is a stop with its name")
f2 <- kn_l2d_cpl_xw_frame(s1r, c(planned0, "r2"), "lo")
ok(length(f2$stop) == 1L && grepl("planned data set\\(s\\) that stage 1 kept are not taken", f2$stop) && grepl("r2", f2$stop), "made to fail: a planned data set that stage 1 kept and the step does not take (an r1 one) is a stop with its name")
f3 <- kn_l2d_cpl_xw_frame(s1r, c(planned0, "zz"), "lo")
ok(!length(f3$stop) && grepl("3 planned but not kept by stage 1 \\(by reason: no_prediction 1, not in stage 1's table 1, truth_invalid 1\\)", f3$lines[3L]), "a planned data set that stage 1 has no row for is counted (not in stage 1's table), not a stop")
f4 <- kn_l2d_cpl_xw_frame(s1r, planned0, character(0))
ok(length(f4$stop) == 1L && grepl("lo", f4$stop), "without the left-out list the kept data set the table maker left out is not planned: a stop with its name")
f5 <- kn_l2d_cpl_xw_frame(s1r, c(planned0, "lo"), "lo")
ok(length(f5$stop) == 1L && grepl("lo", f5$stop) && grepl("left-out list", f5$stop), "a data set that is planned and on the left-out list is a stop")
f6 <- kn_l2d_cpl_xw_frame(s1r[s1r$rate_id != "r1", ], planned0, "lo")
ok(!length(f6$stop) && grepl("by rate: none", f6$lines[2L]), "three wavelengths without r1: nothing left out by the rate rule (by rate: none)")
tk_dir <- tempfile("tk"); dir.create(tk_dir); tkf <- file.path(tk_dir, "tasks_l2d_cpl_xw.tsv"); writeLines(c("task\tdataset_id\tsplit", paste0(1:4, "\tds", c(1, 1, 2, 3), "\tdevelopment")), tkf)
ok(identical(kn_l2d_cpl_xw_planned(list(tasks = tkf, l2d = "x")), c("ds1", "ds2", "ds3")), "the planned data sets are the ids of the task table, read through the guard (development rows)")
dir.create(file.path(tk_dir, "xw", "tables"), recursive = TRUE); file.copy(tkf, file.path(tk_dir, "xw", "tables", "tasks_l2d_cpl_xw.tsv"))
ok(identical(kn_l2d_cpl_xw_planned(list(tasks = NULL, l2d = file.path(tk_dir, "xw"))), c("ds1", "ds2", "ds3")), "without --tasks the table is <l2d-root>/tables/tasks_l2d_cpl_xw.tsv (named by the label)")
r <- tryCatch(kn_l2d_cpl_xw_planned(list(tasks = NULL, l2d = file.path(tk_dir, "none"))), error = function(e) conditionMessage(e)); ok(grepl("task table .* does not exist", r), "a task table that does not exist is a stop")
a_cpl <- readLines(file.path(study, "R", "kn_l2d_cpl_score_Ver3.R")); ix_fr <- which(!grepl("^\\s*#", a_cpl) & grepl("kn_l2d_cpl_xw_frame\\(", a_cpl)); ok(length(ix_fr) == 2L && all(grepl("identical\\(A\\$kind, \"xw\"\\)", a_cpl[ix_fr - 1L])), "the frame is used in exactly two places (units, summary), each directly inside `if (identical(A$kind, \"xw\"))`: the path of kind cpl is Ver2's")
# L2D_C.13_fix (end)

cat("== 3. the curve, on tables with a known answer ==\n")
set.seed(5)
nb <- 12L; bases <- sprintf("b%02d", seq_len(nb)); levs <- KSCC$levels
axis0 <- c(str = -0.82, m0p50 = -0.5, m0p25 = -0.25, p0p00 = 0, p0p25 = 0.25)
ax <- do.call(rbind, lapply(bases, function(b) data.frame(base_id = b, level_id = levs, axis = unname(axis0) + c(rnorm(1, 0, 0.02), 0, 0, 0, 0), stringsAsFactors = FALSE)))
ax$pi_add <- c(0.79, 0.41, 0.12, -0.19, -0.53)[match(ax$level_id, levs)]
cell_of <- function(base) {
  keys <- unique(base[, c("stratum_set", "arm", "rate_set", "unit_set", "split_by", "level", "form", "measure")])
  do.call(rbind, lapply(seq_len(nrow(keys)), function(i) { k <- keys[i, ]; b <- base[base$stratum_set == k$stratum_set & base$arm == k$arm & base$unit_set == k$unit_set & base$form == k$form & base$measure == k$measure, ]
    key <- kn_l2d_cell_key(k$stratum_set, k$arm, k$rate_set, k$unit_set, k$split_by, k$level, k$form, k$measure); cs <- kn_l2d_cell_stat(b$base_id, b$value, key)
    cbind(k, data.frame(n_base = cs$n_base, n_base_lt10 = cs$n_base_lt10, n_units = 100L, n_datasets = 30L, median = cs$median, lo = cs$lo, hi = cs$hi, pooled = NA_real_, status = cs$status, key = cs$key, seed = cs$seed, stringsAsFactors = FALSE)) }))
}
mk_base <- function(form, measure, f, arm = "oracle", cond = "cpl", sd = 0.004) do.call(rbind, lapply(levs, function(l) data.frame(stratum_set = kn_l2d_cpl_set_of(l, cond == "cpl-chr"), arm = arm, rate_set = "lit1-3", unit_set = "common", split_by = "none", level = "all", form = form, measure = measure,
                                                                                                                              base_id = bases, value = f(axis0[[l]]) * exp(rnorm(nb, 0, sd)), n_sides = 30L, n_units = 30L, n_datasets = 6L, stringsAsFactors = FALSE)))
# U3 against U0: cost at str, none at -0.5 and -0.25, help from 0 up (note 13.4); Ci unchanged; U4a: none everywhere; the sign changes
cu_u3 <- function(a) c(`-0.82` = 1.25, `-0.5` = 1.0, `-0.25` = 1.0, `0` = 0.9, `0.25` = 0.85)[[as.character(a)]]
base <- rbind(mk_base("U3", "Cu", cu_u3), mk_base("U3", "Ci", function(a) 1.0), mk_base("U4a", "Cu", function(a) 1.0), mk_base("U4a", "Ci", function(a) 1.0),
              mk_base("U0", "m2_split", function(a) -0.4 + 0.5 * (a + 0.82)), mk_base("U3", "Cu", cu_u3, arm = "default"), mk_base("U3", "Cu", function(a) 1.1 - 0.2 * (a + 0.82), cond = "cpl-chr"))
cell <- cell_of(base); words <- kn_l2d_words_table(cell)
sets_main <- stats::setNames(kn_l2d_cpl_set_of(levs, FALSE), levs)
cw <- kn_l2d_cpl_curve_words(words, sets_main, "oracle", forms = c("U3", "U4a"))
wu <- cw[cw$form == "U3" & cw$ratio == "Cu", ]
ok(identical(wu$word[match(levs, wu$level_id)], c("cost", "none", "none", "help", "help")), "reading 1: the words of Cu of U3 along the curve are cost, none, none, help, help (the known answer)")
sen <- kn_l2d_cpl_curve_sentences(cw)
s_cu <- sen$sentence[sen$form == "U3" & sen$ratio == "Cu"]
ok(any(grepl("pays from level 0 ", s_cu, fixed = TRUE)) && any(grepl("costs up to level str ", s_cu, fixed = TRUE)), "the sentences: \"Uncoupling pays from level 0\" and \"costs up to level str\" and no other break-even number")
ok(identical(kn_l2d_cpl_words_along(data.frame(level_id = levs, word = c("cost", "help", "help", "help", "help")))$pays_from, "m0p50") && is.na(kn_l2d_cpl_words_along(data.frame(level_id = levs, word = c("help", "none", "help", "help", "help")))$pays_from) == FALSE &&
   identical(kn_l2d_cpl_words_along(data.frame(level_id = levs, word = c("help", "help", "none", "help", "help")))$pays_from, "p0p00") && is.na(kn_l2d_cpl_words_along(data.frame(level_id = levs, word = rep("none", 5L)))$pays_from) &&
   identical(kn_l2d_cpl_words_along(data.frame(level_id = levs, word = rep("help", 5L)))$pays_from, "str") && is.na(kn_l2d_cpl_words_along(data.frame(level_id = levs, word = rep("help", 5L)))$costs_up_to), "\"pays from x\" needs `help` at x and at every level above x; \"costs up to y\" needs `cost` at y and at every level below (made-up words)")
ok(identical(kn_l2d_cpl_words_along(data.frame(level_id = levs, word = c("cost", "cost", "none", "cost", "help")))$costs_up_to, "m0p50") && identical(kn_l2d_cpl_words_along(data.frame(level_id = levs, word = c("cost", "cost", "cost", "cost", "cost")))$costs_up_to, "p0p25"), "\"costs up to y\" stops at the first level that is not `cost`")
sg <- kn_l2d_cpl_words_along(data.frame(level_id = levs, sign_word = c("higher", "higher", "no difference shown", "lower", "lower")), "sign_word")
ok(identical(sg$change_between, c("m0p50", "p0p00")) && identical(kn_l2d_cpl_words_along(data.frame(level_id = levs, sign_word = c("higher", "lower", "higher", "lower", "lower")), "sign_word")$change_between, c("str", "p0p00")) && is.null(kn_l2d_cpl_words_along(data.frame(level_id = levs, sign_word = rep("higher", 5L)), "sign_word")$change_between), "the sign of a ratio changes between a and b only when `higher` holds at a and at every level below and `lower` at b and at every level above (a and b the nearest such levels)")
tr <- kn_l2d_cpl_trends(base, ax, "oracle", "cpl", forms = c("U3", "U4a"))
t_u3 <- tr[tr$form == "U3" & tr$measure == "Cu" & tr$x == "axis", ]; t_u4 <- tr[tr$form == "U4a" & tr$measure == "Cu", ]
ok(t_u3$word == "falls with weaker coupling" && t_u3$n_base == nb && t_u3$hi < 0 && t_u4$word == "no trend shown" && t_u3$key == "d1|table|l2d_cpl|slope|U3|Cu|oracle|cpl", sprintf("reading 2: log Cu of U3 falls with the axis value (slope %.3f [%.3f, %.3f], %d bases); U4a's flat Cu shows no trend; the key is d1|table|l2d_cpl|slope|<form>|<measure>|<arm>|<condition>", t_u3$median_slope, t_u3$lo, t_u3$hi, t_u3$n_base))
tr_up <- kn_l2d_cpl_trends(mk_base("U3", "Cu", function(a) exp(0.5 * a)) , ax, "oracle", "cpl", forms = "U3"); ok(tr_up$word[tr_up$measure == "Cu"] == "rises" && abs(tr_up$median_slope[tr_up$measure == "Cu"] - 0.5) < 0.05, "a Cu that rises with the axis value is told `rises`, with the slope of the made-up law")
few <- kn_l2d_cpl_trends(base[as.character(base$base_id) %in% bases[1:4], ], ax, "oracle", "cpl", forms = "U3"); ok(all(few$word == "too little to tell") && all(few$n_base == 4L), "fewer than 5 bases with a slope: too little to tell")
lv2 <- base[base$stratum_set %in% c("str", "p0p25"), ]; ok(all(kn_l2d_cpl_trends(lv2, ax, "oracle", "cpl", forms = "U3")$word == "too little to tell"), "a base needs a value at 3 levels or more: two levels give no slope")
u0 <- kn_l2d_cpl_u0_adapt(base, ax, "oracle", "cpl"); ok(u0$word == "U0's fitted coupling follows the truth" && u0$median_slope > 0, "reading 3: U0's m2_split rising with the axis value is told \"U0's fitted coupling follows the truth\" (interval wholly above 0)")
u0f <- kn_l2d_cpl_u0_adapt(mk_base("U0", "m2_split", function(a) -0.4), ax, "oracle", "cpl"); ok(u0f$word == "no trend shown", "a flat m2_split is not said to follow")
tr_c <- kn_l2d_cpl_trends(base, ax, "oracle", "cpl-chr", forms = "U3"); ok(any(tr_c$condition == "cpl-chr" & tr_c$word == "falls with weaker coupling"), "the event condition has its own rows (set <level>_chr, condition cpl-chr)")
real <- ax; real$axis <- ax$axis * 0.9 + 0.05; trr <- kn_l2d_cpl_trends(base, ax, "oracle", "cpl", forms = "U3", realised = real); ok(sum(trr$x == "realised") == 2L && all(grepl("\\|realised$", trr$key[trr$x == "realised"])), "the same trend against the realised coupling is written beside, with a key of its own")
cp <- kn_l2d_cpl_cu_predictions(cw, u0_follows = FALSE); ok(identical(cp$held, rep(TRUE, 5L)) && identical(cp$predicted, c("cost", "none", "none", "help", "help")), "note 13.4: the predicted words of Cu of U3 (cost, none, none, then help if U0 does not adapt) are compared with the found ones")
cp2 <- kn_l2d_cpl_cu_predictions(cw, u0_follows = TRUE); ok(identical(cp2$predicted[4:5], c("none", "none")) && !any(cp2$held[4:5]), "if U0 adapts, the prediction at 0 and +0.25 is `none`, and the found `help` is then a miss of the prediction")

cat("== 4. reading 4 (U4), reading 5 (R), the predictions of record, the mode check ==\n")
set.seed(9)
mk_fits <- function() {
  rows <- list()
  for (b in bases) for (l in levs) for (j in 1:6) {
    a <- axis0[[l]]
    for (st in c("U4a", "U4b")) {
      if (st == "U4b") { flag <- "one"; kind <- NA_character_; disp <- -0.5 * a + rnorm(1, 0, 0.03); total <- 0.06 + rnorm(1, 0, 0.003); ref <- 0.3 }
      else { p_up <- 0.5 - 0.45 * (a + 0.285) / 0.535; flag <- if (runif(1) < p_up) "upper" else "lower"; kind <- NA_character_; disp <- 0.02; total <- 0.04 + rnorm(1, 0, 0.002); ref <- if (flag == "upper") 0.8 else 0.2 }
      rows[[length(rows) + 1L]] <- data.frame(dataset_id = sprintf("%s_%s_%d", b, l, j), base_id = b, arm = "oracle", level_id = l, cond_group = "cpl", form = "U4", setting = st, file_state = "ok", total = total, share = ref + disp, flag = flag, flag_kind = kind, pi_ref = ref,
                                              displacement = if (flag == "one") disp else NA_real_, branch = if (flag %in% c("upper", "lower")) flag else "none", stringsAsFactors = FALSE)
    }
  }
  do.call(rbind, rows)
}
fits <- mk_fits()
u4 <- kn_l2d_cpl_u4(fits, ax, "oracle", "cpl")
wd <- u4$words
ok(wd$word[wd$setting == "U4b" & wd$reading == "displacement"] == "follows" && wd$median_slope[wd$setting == "U4b" & wd$reading == "displacement"] < -0.3 && wd$n_base[wd$setting == "U4b" & wd$reading == "displacement"] == nb, "reading 4, the displacement of U4b (fits flagged `one`): a displacement that falls with the level (slope -0.5) is told \"follows\"")
ok(wd$word[wd$setting == "U4a" & wd$reading == "branch"] == "the branch follows" && wd$median_slope[wd$setting == "U4a" & wd$reading == "branch"] < 0, "reading 4, the branch of U4a (fits above the band): a share on the upper branch that falls with the level is told \"the branch follows\"")
ok(wd$word[wd$setting == "U4a" & wd$reading == "displacement"] == "too little to tell" && wd$word[wd$setting == "U4b" & wd$reading == "branch"] == "too little to tell", "where there are no fits of the kind (U4a flagged `one`, U4b on a branch), the word is \"too little to tell\"")
ok(all(grepl("^d1\\|table\\|l2d_cpl\\|slope\\|U4[ab]\\|(displacement|branch)\\|oracle\\|cpl$", wd$key)), "the keys of the two words are d1|table|l2d_cpl|slope|<setting>|<reading>|<arm>|<condition>")
lv_tab <- u4$levels; ok(all(c("share", "total", "displacement") %in% lv_tab$stat) && all(lv_tab$n_one[lv_tab$setting == "U4b"] == 6L * nb | lv_tab$n_fits[lv_tab$setting == "U4b"] == 0L) && all(lv_tab$n_upper[lv_tab$setting == "U4b"] == 0L), "the table per level and setting holds the counts per flag and the medians with intervals")
bs <- u4$beside; ok(any(bs$reading == "share" & bs$x == "axis" & is.na(bs$word)) && any(bs$reading == "pi_ref" & bs$x == "pi_add") && all(is.na(bs$word)), "beside, without a word: the slope of the plain pi-hat and of pi0(T-hat) on the axis value and on pi_add")
# the displacement is judged on the levels at or below 0 only (str, -0.5, -0.25, 0): a made-up displacement that jumps at +0.25 only leaves the word alone
fj <- fits; fj$displacement[fj$level_id == "p0p25" & fj$setting == "U4b"] <- 5; ok(kn_l2d_cpl_u4(fj, ax, "oracle", "cpl")$words$word[2L] == wd$word[2L], "the level +0.25 is outside U4's range: it does not enter the slope of the displacement")
# saddle fits are left out of the plain pi-hat on the main reading
fs <- fits; k <- which(fs$setting == "U4a" & fs$level_id == "str")[1:3]; fs$flag[k] <- "edge"; fs$flag_kind[k] <- "saddle"; fs$share[k] <- 0.5
ok(sum(kn_l2d_cpl_u4(fs, ax, "oracle", "cpl")$levels$n_fits[kn_l2d_cpl_u4(fs, ax, "oracle", "cpl")$levels$setting == "U4a" & kn_l2d_cpl_u4(fs, ax, "oracle", "cpl")$levels$level_id == "str" & kn_l2d_cpl_u4(fs, ax, "oracle", "cpl")$levels$stat == "share"]) == sum(fits$setting == "U4a" & fits$level_id == "str") - 3L, "the fits of kind `saddle` are left out of the main reading of pi-hat (Tao at S-6a)")
share_tab <- function(lo, hi) data.frame(stratum_set = rep(levs, each = 1L), arm = "oracle", rate_set = "lit1-3", saddle = "out", item = "R", setting = "U4a-U4b", level = "all", value = 0.5 * (lo + hi), lo = lo, hi = hi, n_base = nb, stringsAsFactors = FALSE)
rs1 <- kn_l2d_cpl_R_sentences(share_tab(rep(0.5, 5L), rep(0.8, 5L)), wd[wd$reading %in% c("displacement", "branch"), ], sets_main)
ok(all(grepl("reads the data", rs1$sentence)) && all(rs1$R_below_1), "reading 5: a word \"follows\" or \"the branch follows\" with R's interval wholly below 1 at every level: \"U4 reads the data\" for the setting")
wn <- wd; wn$word <- "no trend shown"
rs2 <- kn_l2d_cpl_R_sentences(share_tab(rep(0.8, 5L), rep(1.2, 5L)), wn, sets_main); ok(all(grepl("do not hold the answer", rs2$sentence)), "no word shows a trend and R's interval includes 1: \"Data of this kind do not hold the answer\"")
rs3 <- kn_l2d_cpl_R_sentences(share_tab(rep(0.5, 5L), rep(0.8, 5L)), wn, sets_main); ok(all(grepl("no summary sentence", rs3$sentence)), "no trend but R below 1: no summary sentence, the readings are reported one by one")
pr <- kn_l2d_cpl_predictions(fits, ax)
g <- function(item, st, arm = "oracle", lv = "all") pr$held[pr$item == item & pr$setting == st & pr$arm == arm & pr$level_id == lv]
ok(isTRUE(g("13.2-1 T-hat does not move with the level", "U4b")) && isTRUE(g("13.2-3 flags", "U4a")) && isTRUE(g("13.2-3 flags", "U4b")) && isTRUE(g("13.2-2 T-hat in the stated range", "U4a", lv = "str")) && isFALSE(g("13.2-2 T-hat in the stated range", "U4b", lv = "str")), "note 13.2: the predictions are checked against the stated range, the shares per flag at 4 of 5 levels and the flat T-hat: held / not held as made up")
ok(is.na(g("13.2-3 flags", "U4a", "default")) || nrow(pr[pr$arm == "default", ]) == 0L, "no fits in the default arm: the predictions of that arm are not decided (NA), not failed")
# the mode check: rule M for U4a, r3's rule for U4b
mk_modes <- function(lower_u4b = 0L, lower_u4a_out = 0L, lower_u4a_saddle = 0L, n_read = 18L, level = "m0p25") {
  rows <- list(); std <- list(); ids <- sprintf("%s_%02d", level, 1:18)
  for (i in 1:18) for (fm in c("U4a", "U4b")) {
    lowered <- (fm == "U4b" && i <= lower_u4b) || (fm == "U4a" && i <= lower_u4a_out) || (fm == "U4a" && i > 18L - lower_u4a_saddle)
    for (k in 0:4) rows[[length(rows) + 1L]] <- data.frame(dataset_id = ids[i], level_id = level, form = fm, k = k, J = if (k == 0L) (if (i > n_read) NA_real_ else 100) else if (lowered && k == 1L) 99.9 else 100.001, refused_start = k == 4L && i %% 9L == 0L, stringsAsFactors = FALSE)
    if (fm == "U4a") std[[length(std) + 1L]] <- data.frame(dataset_id = ids[i], saddle_stay = i > 18L - lower_u4a_saddle, stringsAsFactors = FALSE)
  }
  list(tab = do.call(rbind, rows), standard = do.call(rbind, std))
}
m0 <- mk_modes(); r0 <- kn_l2d_cpl_modes_reading(m0$tab, m0$standard); ok(!r0$stop && r0$message == "no stop" && all(r0$counts$n_reading == 18L) && all(r0$counts$n_refused_starts == 2L), "the mode check, no lower start: no stop; the refused m4 starts (2 of 18 data sets per form) are not counted as starts")
m1 <- mk_modes(lower_u4b = 6L); r1 <- kn_l2d_cpl_modes_reading(m1$tab, m1$standard); ok(r1$stop && r1$counts$stop_lower[r1$counts$form == "U4b"] && !r1$counts$stop_lower[r1$counts$form == "U4a"], "U4b: 6 of 18 data sets with a lower start is stop S-C2 (r3's rule, 6 of 18 as 5 of 15)")
m1b <- mk_modes(lower_u4b = 5L); ok(!kn_l2d_cpl_modes_reading(m1b$tab, m1b$standard)$stop, "U4b: 5 of 18 is no stop")
m2 <- mk_modes(lower_u4a_out = 6L); r2 <- kn_l2d_cpl_modes_reading(m2$tab, m2$standard); ok(r2$stop && r2$counts$stop_lower[r2$counts$form == "U4a"], "U4a: 6 of 18 data sets with a lower start outside saddle_stay is stop S-C2")
m3 <- mk_modes(lower_u4a_out = 5L); ok(!kn_l2d_cpl_modes_reading(m3$tab, m3$standard)$stop, "U4a: 5 of 18 outside saddle_stay is no stop")
m4 <- mk_modes(lower_u4a_saddle = 5L); r4 <- kn_l2d_cpl_modes_reading(m4$tab, m4$standard); ok(!r4$stop && r4$counts$c_by_prior_shape[r4$counts$form == "U4a"] == 5L && r4$counts$c_outside_saddle[r4$counts$form == "U4a"] == 0L, "rule M: a lower start in a data set that stayed on the saddle is counted apart (by the prior's shape) and not towards the stop")
m5 <- mk_modes(lower_u4a_saddle = 6L); r5 <- kn_l2d_cpl_modes_reading(m5$tab, m5$standard); ok(r5$stop && r5$saddle_question && !r5$stop_lower_or_readings && grepl("question to Tao", r5$message), "case (iii): saddle_stay in 6 of 18 is a stop with the question the forms note fixed (read U4a as it is, drop the readings of pi-hat, or change the start)")
m6 <- mk_modes(n_read = 14L); r6 <- kn_l2d_cpl_modes_reading(m6$tab, m6$standard); ok(r6$stop && all(r6$counts$stop_few_readings) && grepl("fewer than 15 of 18", r6$message), "fewer than 15 of 18 readings is stop S-C2 for both settings")

cat(sprintf("\n%d passed, %d failed\n", n_ok, fails))
quit(status = if (fails > 0L) 1L else 0L)
