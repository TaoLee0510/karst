# test_kn_l2d_cpl_fc_Ver4.R (the main test of Ver3, run again for step L2D_C.F5r2: the score script is the Ver4 file; every other name is the Ver3 one) -- tests 1 to 10 of design/D2d_COUPLING_FC_r4.md (sha256 729bae6a1673bcb300721c178d30c513ff9a2138d58ac6e8a445994955907ac2) section 7, for the code of step C.F3 of line L2d (stage C's forecast side).
#   Rscript R/tests/test_kn_l2d_cpl_fc_Ver4.R      (KN_L2D_CPLFC_SECTIONS=1,2,... runs some sections only; KN_L2D_CPLFC_SCRATCH names the scratch folder, default <study>/results_local/l2d_cpl_fc_dev/test)
# Sections:
#   1  the files: the originals unchanged (sha256 of code_set_s6_v6.txt), every changed line marked `L2D_C.F3` (diff_marked against each original, made to fail once), shell scripts `bash -n`, parse, codetools::findGlobals,
#      the protocol lists of kl2f_code_files() against the source() loops, the static check and the split-guard check exit 0
#   2  the plan and the task tables with the production counts of note 4 (options B, B0, C, D; A is refused), made-up design tables, through the split guard's reader functions
#   3  test 5 (the words, the rows, the classes of 5.3, every sentence of 5.4, the 5- and the 6-base case, a headroom at 0, both cases of the common margin) and test 7 (the same D / Gamma at every level and a changing Gamma)
#   4  test 8 (the numbers of 5.6 against values worked out by hand on four made-up cases; no output names a cause) and the parts of d
#   5  test 9 (mutations: each must be caught) and test 10 (no group that is empty or one of the study's)
#   6  tests 1, 2, 3, 4 and 6 in fresh `Rscript --vanilla` processes, with the PATCHED simulators built under results_local/l2d_cpl_fc_dev/ (R/kn_l2d_cpl_build_Ver2.R) and the local alfakR as the pinned engine of the tests
# SYNTHETIC fixtures only: made-up design tables, populations, data sets, fits, forecast, target and score records in a scratch folder; no population, data set, fit or forecast of the study is read. One R process at a time
# (the line's Mac lock results_local/l2d_mac_r_lock is the caller's).
args_ <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args_[grep("^--file=", args_)])))
study <- normalizePath(file.path(here, "..", ".."))
Sys.setenv(KN_STUDY = study)
SCR <- Sys.getenv("KN_L2D_CPLFC_SCRATCH", file.path(study, "results_local", "l2d_cpl_fc_dev", "test"))
sections <- as.integer(strsplit(Sys.getenv("KN_L2D_CPLFC_SECTIONS", "1,2,3,4,5,6"), ",", fixed = TRUE)[[1L]])
rscript <- file.path(R.home("bin"), "Rscript")
n_ok <- 0L; fails <- 0L
ok <- function(cond, msg) { p <- isTRUE(cond); cat(if (p) "PASS " else "FAIL ", msg, "\n", sep = ""); if (p) n_ok <<- n_ok + 1L else fails <<- fails + 1L; invisible(p) }
err_msg <- function(expr) tryCatch({ expr; "" }, error = function(e) conditionMessage(e))
rl <- function(f) readLines(file.path(study, f), warn = FALSE)
sha_of <- function(f) digest::digest(file = if (startsWith(f, "/")) f else file.path(study, f), algo = "sha256")
`%||%` <- function(a, b) if (is.null(a)) b else a
MARK <- c("L2D_C\\.F3", "L2D_C\\.F4_fix"); MARK4 <- "L2D_C\\.F4_fix"; MARK5 <- "L2D_C\\.F4_fix2"   # L2D_C.F4_fix: the marks of C.F3 stay; the new ones are L2D_C.F4_fix; L2D_C.F4_fix2 (Ver3): the second fix round
suppressPackageStartupMessages(library(digest))
for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_measures.R", "kn_forecast_measures.R", "kn_e4_lib.R", "kn_e2_lib.R", "kn_run2_truth_lib.R", "kn_l2d_cpl_prefit_Ver2.R", "kn_l2d_cpl_fc_lib_Ver3.R", "kn_l2d_cpl_fc_units_Ver3.R", "kn_l2d_cpl_fc_make_tasks_Ver3.R", "kn_l2d_cpl_fc_score_Ver4.R"))
  source(file.path(study, "R", f))
.ksg_build <- function(...) stop("the tests must not read the design tables (the split guard's lookup)", call. = FALSE); .ksg_lookup <- function(...) stop("the tests must not read the design tables (the split guard's lookup)", call. = FALSE)
kn_dev_rows <- function(t) t[t$split == "development", , drop = FALSE]
kn_run2_assert_guard <- function() invisible(TRUE); kn_assert_dev_path <- function(path) invisible(path)
KL1F$n_boot <- 400L                                   # the tests' bootstrap size (the real one is 10,000); no other constant changes
dir.create(SCR, recursive = TRUE, showWarnings = FALSE)

load_rc <- function() { rcx <- parse(file.path(study, "R", "kn_l2d_cpl_fc_refcheck_Ver3.R")); for (e in rcx) if (is.call(e) && identical(e[[1L]], as.name("<-")) && is.name(e[[2L]]) && grepl("^kl2f_rc_(c1|c3|c4|c2)$", as.character(e[[2L]]))) eval(e, globalenv()) }   # the pure checks of the refcheck script, without running its setup
NEW_R <- c("R/kn_l2d_cpl_fc_lib_Ver3.R", "R/kn_l2d_cpl_fc_plugins_Ver3.R", "R/kn_l2d_cpl_fc_task_Ver3.R", "R/kn_l2d_cpl_fc_make_tasks_Ver3.R", "R/kn_l2d_cpl_fc_units_Ver3.R", "R/kn_l2d_cpl_fc_score_Ver3.R")
NEW_SH <- file.path("hpc", c("l2d_cpl_fc_submit_Ver3.sh", "l2d_cpl_fc_array_task_Ver3.sh", "l2d_cpl_fc_prep_Ver3.sh", "l2d_cpl_fc_job_Ver3.sh", "l2d_cpl_fc_job_submit_Ver3.sh"))
OLD_OF <- c(`R/kn_l2d_cpl_fc_lib_Ver3.R` = "R/kn_l2d_s6_fc_lib.R", `R/kn_l2d_cpl_fc_plugins_Ver3.R` = "R/kn_l2d_s6_fc_plugins.R", `R/kn_l2d_cpl_fc_task_Ver3.R` = "R/kn_l2d_s6_fc_task.R", `R/kn_l2d_cpl_fc_make_tasks_Ver3.R` = "R/kn_l2d_s6_fc_make_tasks_Ver2.R",
            `R/kn_l2d_cpl_fc_units_Ver3.R` = "R/kn_l2d_s6_fc_units_Ver4.R", `R/kn_l2d_cpl_fc_score_Ver3.R` = "R/kn_l2d_s6_fc_score_Ver4.R", `hpc/l2d_cpl_fc_submit_Ver3.sh` = "hpc/l2d_s6_fc_submit_Ver5.sh",
            `hpc/l2d_cpl_fc_array_task_Ver3.sh` = "hpc/l2d_s6_fc_array_task_Ver5.sh", `hpc/l2d_cpl_fc_prep_Ver3.sh` = "hpc/l2d_s6_fc_prep_Ver4.sh", `hpc/l2d_cpl_fc_job_Ver3.sh` = "hpc/l2d_s6_fc_job_Ver5.sh", `hpc/l2d_cpl_fc_job_submit_Ver3.sh` = "hpc/l2d_s6_fc_job_submit_Ver5.sh")

diff_marked <- function(orig_file, new_file, marker = MARK) {
  a <- readLines(file.path(study, orig_file), warn = FALSE); b <- readLines(if (startsWith(new_file, "/")) new_file else file.path(study, new_file), warn = FALSE)
  # L2D_C.F4_fix: one or several marks; the blocks of each mark are counted on their own (a block of C.F4_fix inside a block of C.F3 does not end the outer one)
  has <- rep(FALSE, length(b)); marked <- rep(FALSE, length(b)); balanced_all <- TRUE; nbeg <- 0L; nend <- 0L
  for (mk in marker) {
    h <- grepl(mk, b); isbeg <- grepl(paste0(mk, " \\(begin"), b); isend <- grepl(paste0(mk, " \\(end\\)"), b)
    depth <- cumsum(isbeg) - cumsum(isend) + isend; has <- has | h; marked <- marked | h | depth > 0L; nbeg <- nbeg + sum(isbeg); nend <- nend + sum(isend); balanced_all <- balanced_all && sum(isbeg) == sum(isend)
  }
  n <- length(a); m <- length(b); L <- matrix(0, n + 1L, m + 1L); wj <- 1 + 1e-3 * !marked
  for (i in n:1) for (j in m:1) L[i, j] <- max(if (a[i] == b[j]) L[i + 1L, j + 1L] + wj[j] else 0, L[i + 1L, j], L[i, j + 1L])
  i <- 1L; j <- 1L; matched_b <- logical(m); matched_a <- logical(n)
  while (i <= n && j <= m) { if (a[i] == b[j] && abs(L[i, j] - (L[i + 1L, j + 1L] + wj[j])) < 1e-9) { matched_a[i] <- TRUE; matched_b[j] <- TRUE; i <- i + 1L; j <- j + 1L } else if (L[i + 1L, j] >= L[i, j + 1L]) i <- i + 1L else j <- j + 1L }
  unmarked_new <- which(!matched_b & !marked)
  idx_b <- which(matched_b); pos_b <- integer(n); pos_b[matched_a] <- idx_b
  prev <- 0L; bad_del <- integer(0); i <- 1L
  while (i <= n) {
    if (matched_a[i]) { prev <- pos_b[i]; i <- i + 1L; next }
    k <- i; while (k <= n && !matched_a[k]) k <- k + 1L
    nxt <- if (k <= n) pos_b[k] else m + 1L
    if (!any(marked[seq_len(m) > prev & seq_len(m) < nxt])) bad_del <- c(bad_del, i)
    i <- k
  }
  list(unmarked_new = unmarked_new, bad_del = bad_del, balanced = balanced_all, n_new = sum(!matched_b), kept = sum(matched_a), n_old = n)
}

# ============================================================ 1 =====================================================================================================
if (1L %in% sections) {
cat("== 1. the files ==\n")
v6 <- strsplit(readLines(file.path(study, "results_local", "l2d_s6_dev", "code_set_s6_v6.txt")), "  ", fixed = TRUE)
v6h <- stats::setNames(vapply(v6, `[`, "", 1L), vapply(v6, `[`, "", 2L))
ok(all(OLD_OF %in% names(v6h)) && all(vapply(OLD_OF, function(f) identical(sha_of(f), unname(v6h[[f]])), NA)), "every original named by a new file is unchanged: its sha256 is the one of code_set_s6_v6.txt")
FIRST_OF <- stats::setNames(sub("_Ver3\\.", ".", names(OLD_OF)), names(OLD_OF)); FIRST_OF <- FIRST_OF[FIRST_OF != names(FIRST_OF)]
# L2D_C.F4_fix: stage 6's original -> the first version (marked L2D_C.F3), the first version -> the Ver2 file (marked L2D_C.F4_fix): together every line of a Ver2 file that is not stage 6's is marked (the two steps are the chain of the fix round)
for (f in names(OLD_OF)) {
  r <- diff_marked(OLD_OF[[f]], FIRST_OF[[f]], MARK[1L])
  ok(length(r$unmarked_new) == 0L && length(r$bad_del) == 0L && r$balanced && r$kept > 0L, sprintf("%s: every line that is not %s's is marked `%s` (%d new, %d kept of %d, %d unmarked new, %d unmarked deletions)", FIRST_OF[[f]], basename(OLD_OF[[f]]), MARK[1L], r$n_new, r$kept, r$n_old, length(r$unmarked_new), length(r$bad_del)))
}
# L2D_C.F4_fix (begin): the Ver2 files against the FIRST versions: every changed line carries L2D_C.F4_fix; the first versions are unchanged (their sha256 is the one of code_set_cpl_fc_v1.txt)
c1 <- strsplit(readLines(file.path(study, "results_local", "l2d_cpl_dev", "code_set_cpl_fc_v1.txt")), "  ", fixed = TRUE); c1h <- stats::setNames(vapply(c1, `[`, "", 1L), vapply(c1, `[`, "", 2L))
ok(all(FIRST_OF %in% names(c1h)) && all(vapply(FIRST_OF, function(f) identical(sha_of(f), unname(c1h[[f]])), NA)), sprintf("the %d first versions are unchanged: their sha256 is the one of code_set_cpl_fc_v1.txt", length(FIRST_OF)))
for (f in names(FIRST_OF)) {
  r <- diff_marked(FIRST_OF[[f]], f, c(MARK4, MARK5))   # Ver3 files carry both marks
  ok(length(r$unmarked_new) == 0L && length(r$bad_del) == 0L && r$balanced && r$kept > 0L, sprintf("%s: every line that is not the first version's is marked `L2D_C.F4_fix` (%d new, %d kept of %d, %d unmarked new, %d unmarked deletions)", f, r$n_new, r$kept, r$n_old, length(r$unmarked_new), length(r$bad_del)))
}
# L2D_C.F4_fix (end)
# L2D_C.F4_fix2 (begin): the Ver3 files against the Ver2 files: every changed line carries L2D_C.F4_fix2; the Ver2 files are unchanged (their sha256 is the one of code_set_cpl_fc_v2.txt)
c2 <- strsplit(readLines(file.path(study, "results_local", "l2d_cpl_dev", "code_set_cpl_fc_v2.txt")), "  ", fixed = TRUE); c2h <- stats::setNames(vapply(c2, `[`, "", 1L), vapply(c2, `[`, "", 2L))
VER2_OF <- stats::setNames(sub("_Ver3\\.", "_Ver2.", names(OLD_OF)), names(OLD_OF))
ok(all(VER2_OF %in% names(c2h)) && all(vapply(VER2_OF, function(f) identical(sha_of(f), unname(c2h[[f]])), NA)), sprintf("the %d Ver2 files are unchanged: their sha256 is the one of code_set_cpl_fc_v2.txt", length(VER2_OF)))
for (f in names(VER2_OF)) {
  r <- diff_marked(VER2_OF[[f]], f, MARK5)
  ok(length(r$unmarked_new) == 0L && length(r$bad_del) == 0L && r$balanced && r$kept > 0L, sprintf("%s: every line that is not Ver2's is marked `L2D_C.F4_fix2` (%d new, %d kept of %d, %d unmarked new, %d unmarked deletions)", f, r$n_new, r$kept, r$n_old, length(r$unmarked_new), length(r$bad_del)))
}
# L2D_C.F4_fix2 (end)
tmp <- file.path(SCR, "mut.R"); x <- rl("R/kn_l2d_cpl_fc_lib_Ver3.R"); k <- grep("^kl2f_defect <- ", x); x[k] <- paste(x[k], "# unmarked edit"); writeLines(x, tmp)
ok(length(diff_marked("R/kn_l2d_s6_fc_lib.R", tmp)$unmarked_new) >= 1L && length(diff_marked("R/kn_l2d_cpl_fc_lib.R", tmp, MARK4)$unmarked_new) >= 1L, "made to fail: an unmarked edit of the new library is found (against stage 6's and against the first version)")
x <- rl("R/kn_l2d_cpl_fc_lib_Ver3.R"); x <- x[-grep("^kl2f_label_ok <- ", x)[1L]]; writeLines(x, tmp)
ok(length(diff_marked("R/kn_l2d_s6_fc_lib.R", tmp)$bad_del) >= 1L, "made to fail: an unmarked deletion is found (against stage 6's)")
x <- rl("R/kn_l2d_cpl_fc_lib_Ver3.R"); x <- x[-grep("^`%\\|\\|%` <- function", x)[1L]]; writeLines(x, tmp)
ok(length(diff_marked("R/kn_l2d_cpl_fc_lib.R", tmp, MARK4)$bad_del) >= 1L, "made to fail: an unmarked deletion is found (against the first version)")
x <- rl("R/kn_l2d_cpl_fc_lib_Ver3.R"); k <- grep("^kl2f_defect <- ", x); x[k] <- paste(x[k], "# unmarked edit"); writeLines(x, tmp)   # L2D_C.F4_fix2
ok(length(diff_marked("R/kn_l2d_cpl_fc_lib_Ver2.R", tmp, MARK5)$unmarked_new) >= 1L, "made to fail: an unmarked edit of the Ver3 library is found against Ver2 (L2D_C.F4_fix2)")   # L2D_C.F4_fix2
x <- rl("R/kn_l2d_cpl_fc_lib_Ver3.R"); x <- x[-grep("^kl2f_label_ok <- ", x)[1L]]; writeLines(x, tmp)   # L2D_C.F4_fix2
ok(length(diff_marked("R/kn_l2d_cpl_fc_lib_Ver2.R", tmp, MARK5)$bad_del) >= 1L, "made to fail: an unmarked deletion is found against Ver2 (L2D_C.F4_fix2)")   # L2D_C.F4_fix2
ok(all(vapply(c(NEW_SH, "hpc/l2d_cpl_fc_state.sh", "hpc/qos_xlarge_v2/sbatch"), function(f) identical(as.integer(system2("bash", c("-n", shQuote(file.path(study, f))))), 0L), NA)), "the 5 new shell scripts pass `bash -n`")
ok(all(vapply(c(NEW_R, "R/kn_l2d_cpl_fc_refcheck_Ver3.R"), function(f) !inherits(try(parse(file.path(study, f)), silent = TRUE), "try-error"), NA)), "the 6 marked R files and the new refcheck file parse")
# codetools: no function of the new files calls a function that is not defined (the boot guard's names aside)
e <- globalenv(); defined <- ls(e, all.names = TRUE)
miss <- unique(unlist(lapply(grep("kl2f", defined, value = TRUE), function(n) { f <- get(n, e); if (!is.function(f)) return(NULL); g <- codetools::findGlobals(f, merge = FALSE)$functions; g[!vapply(g, exists, NA, envir = e)] })))
ok(all(miss %in% c("kn_guard_install", "kn_split_guard_start", "kn_split_guard_active", "rv_load_simulators")), sprintf("codetools::findGlobals: no undefined function in the new libraries (found: %s)", paste(setdiff(miss, c("kn_guard_install")), collapse = ", ")))
# the protocol lists name every file a script sources
src_loop <- function(f, pat) { x <- rl(f); l <- grep(pat, x, value = TRUE)[1L]; gsub('"', "", unlist(regmatches(l, gregexpr('"[A-Za-z0-9_.]+\\.R"', l)))) }
units_src <- src_loop("R/kn_l2d_cpl_fc_units_Ver3.R", "^    for \\(f in c\\(\"kn_split_guard.R\"")
score_src <- src_loop("R/kn_l2d_cpl_fc_score_Ver4.R", "^    for \\(f in c\\(\"kn_split_guard.R\"")
ok(all(paste0("R/", units_src) %in% kl2f_code_files("units")) && all(paste0("R/", score_src) %in% kl2f_code_files("score")) && "R/kn_l1e_fc_lib.R" %in% kl2f_code_files("units"),
   "the protocol lists name every file the unit step and the score step source (the library's own source of kn_l1e_fc_lib.R included)")
ok(identical(kl2f_code_files("units")[1L], "R/kn_l2d_cpl_fc_units_Ver3.R") && "R/kn_l2d_cpl_fc_make_tasks_Ver3.R" %in% kl2f_code_files("score") && "R/kn_l2d_cpl_fc_refcheck_Ver3.R" %in% kl2f_code_files("refcheck"), "the lists start with their own script; the score list names the make-tasks file it sources")
st <- system2("bash", c(shQuote(file.path(study, "scripts", "kn_static_check.sh")), shQuote(file.path(study, c(NEW_R, "R/kn_l2d_cpl_fc_refcheck_Ver3.R", NEW_SH, "hpc/l2d_cpl_fc_state.sh", "R/tests/test_kn_l2d_cpl_fc_Ver3.R")))), stdout = TRUE, stderr = TRUE)
ok(identical(attr(st, "status") %||% 0L, 0L), sprintf("scripts/kn_static_check.sh on the new files exits 0 (%s)", paste(tail(st, 1L), collapse = " ")))
sg <- system2(rscript, c("--vanilla", shQuote(file.path(study, "R", "kn_split_guard_check.R")), shQuote(file.path(study, c(NEW_R, "R/kn_l2d_cpl_fc_refcheck_Ver3.R")))), stdout = TRUE, stderr = TRUE)
ok(identical(attr(sg, "status") %||% 0L, 0L), sprintf("R/kn_split_guard_check.R on the new R files exits 0 (%s)", paste(tail(sg, 1L), collapse = " ")))
}

# ---------------------------------------------------------------- fixtures: made-up design tables ----------------------------------------------------------------------------
CONDS <- c(paste0("CPL-J3P4g-", KL2F$levels), paste0("CPL-J3P4g-", KL2F$levels, "-chr-x2"), "CPL-J3P4g-hng")
mk_tables <- function() {                                           # production counts: 15 bases, 11 conditions, 9 designs; slots 1 to 5 in both simulators
  rows <- list()
  for (b in 1:15) for (cn in CONDS) for (g in if (b <= 5L) c("abm_karst", "abm_alfak") else "abm_karst") for (dg in sprintf("T2-i%d-d%d", rep(1:3, each = 3L), rep(1:3, 3L))) {
    S <- 169000L + b; pid <- sprintf("%s__%s__S%d__lit2", g, cn, S)
    rows[[length(rows) + 1L]] <- data.frame(dataset_id = paste0(pid, "__", dg), population_id = pid, base_seed = S, condition_id = cn, set = "main", rate_id = "lit2", generator = g, design_id = dg, split = "development",
                                            cutoff_day = 41, n_tp = 2L, stage = if (b == 1L) "timing" else "main", group = kl2f_cond(cn)$group, stringsAsFactors = FALSE)
  }
  ds <- do.call(rbind, rows); pops <- unique(data.frame(population_id = ds$population_id, beta = 0.00049, split = "development", stringsAsFactors = FALSE))
  list(ds = ds, pops = pops)
}

# ============================================================ 2 =====================================================================================================
if (2L %in% sections) {
cat("== 2. the plan and the task tables ==\n")
tb <- mk_tables()
ok(nrow(tb$ds) == 1980L && sum(tb$ds$stage == "timing") == 198L && length(unique(tb$ds$population_id)) == 220L, "the made-up tables have the production counts of note 4: 1,980 data sets, 198 of the timing stage, 220 populations")
for (o in c("B", "B0", "C", "D")) {
  fr <- kl2f_frame(tb$ds, tb$pops, o, assert_counts = TRUE); tabs <- kl2f_make_tables(fr, o, assert_counts = TRUE)
  opt <- KL2F$options[[o]]
  ok(nrow(fr) == opt$n_datasets && nrow(tabs$units) == opt$n_datasets && nrow(tabs$ref_first) == opt$n_timing && nrow(tabs$ref_first) + nrow(tabs$ref_main) == opt$n_datasets,
     sprintf("option %s: %d data sets, T on %d + %d of them, the units table has %d rows", o, nrow(fr), nrow(tabs$ref_first), nrow(tabs$ref_main), nrow(tabs$units)))
}
fB <- kl2f_frame(tb$ds, tb$pops, "B"); tB <- kl2f_make_tables(fB, "B")
ok(nrow(tB$fc_first) == 594L && nrow(tB$fc_first_u4) == 396L && nrow(tB$fc_main) == 5346L && nrow(tB$fc_main_u4) == 3564L && nrow(tB$fc_first) + nrow(tB$fc_first_u4) + nrow(tB$fc_main) + nrow(tB$fc_main_u4) == 9900L,
   "option B: the forms' forecasts are 9,900 rows (U0, U2, U3: 594 + 5,346; U4a, U4b in tables of their own: 396 + 3,564), the references 1,980")
ok(all(tB$fc_first$arm == "oracle") && all(tB$fc_first$beta_fit == 0.00049) && all(tB$ref_first$arm == "both") && all(tB$ref_first$beta_forecast == tB$ref_first$beta_own) && all(tB$ref_first$fit_ids == ""), "oracle arm only; T at the population's own rate in the record `both`, no fit")
ok(all(grepl("__fit__karst__oracle__L2d-U0$", tB$fc_first$fit_ids[tB$fc_first$variant == "F-L2d-U0"])) && all(grepl("__L2d-U4[ab]$", tB$fc_main_u4$fit_ids)), "the default's fit id ends in __L2d-U0 (not __default); the U4 table names the U4 fits")
ok(all(startsWith(tB$units$row_id, tB$units$dataset_id)) && all(tB$units$forms == "U2;U3;U4a;U4b") && all(c("set_id", "level", "event", "stage") %in% names(tB$units)), "the units table: one row per data set with the forms of the option")
ok(grepl("neutral", err_msg(kl2f_option("A"))), "option A (the neutral forecast N, the default arm) is refused, not guessed")
bad <- tb$ds; bad$group[1L] <- "cpl-hng"
ok(grepl("group", err_msg(kl2f_frame(bad, tb$pops, "B"))), "a group that is not the condition id's is a stop")
short <- tb$ds[-1L, ]
ok(grepl("1979", err_msg(kl2f_frame(short, tb$pops, "B"))), "one data set fewer than the option plans is a stop S-CF")
ok(all(kl2f_cond(c("CPL-J3P4g-m0p25-chr-x2", "CPL-J3P4g-hng"))$group == c("cpl-chr", "cpl-hng")) && grepl("not one of stage C", err_msg(kl2f_cond("MG-J3-P4-g"))), "kl2f_cond reads the condition ids and refuses an id of the design")
# the check set and the probe
src <- fB[fB$stage == "timing", ][1:8, ]; src$condition_id <- rep(c("MG-J3-P4-g", "MD-J3P4g-chr-x2"), each = 4L); src$generator <- c("abm_karst", "abm_alfak")   # L2D_C.F4_fix: 8 stored data sets, 2 in each of the 4 cells (audit 16)
src$dataset_id <- paste0("old", 1:8); src$method <- "karst"
fr1 <- data.frame(dataset_id = src$dataset_id, group = rep(c("bg-MG", "chr"), each = 4L), stringsAsFactors = FALSE)
pres <- do.call(rbind, lapply(c("oracle", "default"), function(a) data.frame(dataset_id = src$dataset_id, arm = a, eligible_repro = TRUE, t_completed = TRUE, stringsAsFactors = FALSE)))
ok(grepl("needs 8 stored data sets", err_msg(kl2f_make_check(src[1:6, ], fr1[1:6, ], pres))), "a check set of 6 stored data sets is a stop that says which cell lacks how many (audit 16)")   # L2D_C.F4_fix
ck <- kl2f_make_check(src, fr1, pres)
ok(nrow(ck$chosen) == 8L && nrow(ck$table) == 3L * nrow(ck$chosen) && all(ck$table$purpose == KL2F$purpose_check) && sum(ck$table$variant == KL2F$k0_member) == 2L * nrow(ck$chosen) && all(ck$table$row_id[ck$table$method == "ref_true_landscape"] != ""),
   sprintf("the check table: %d stored data sets, K0 in both arms and T (%d rows, purpose L2d-cpl-fc-check)", nrow(ck$chosen), nrow(ck$table)))
d1 <- kl2f_draw(data.frame(dataset_id = src$dataset_id, group = fr1$group, generator = src$generator, stringsAsFactors = FALSE)); d2 <- kl2f_draw(data.frame(dataset_id = rev(src$dataset_id), group = rev(fr1$group), generator = rev(src$generator), stringsAsFactors = FALSE))
ok(identical(sort(d1$dataset_id), sort(d2$dataset_id)), "the draw does not depend on the order of the rows (the digest's order)")
el <- data.frame(dataset_id = fB$dataset_id[fB$stage == "timing"], set = fB$set_id[fB$stage == "timing"], stringsAsFactors = FALSE)
pk <- kl2f_probe_pick(el)
ok(length(unique(pk$dataset_id)) == 12L && sum(pk$set %in% KL2F$levels) == 10L && sum(grepl("_chr$", pk$set)) == 1L && sum(pk$set == "hng") == 1L, "the probe's data sets: two per event-free level, one with the event in all, one of the twin (12), by the digest")
pr <- kl2f_make_probe(rbind(tB$fc_first, tB$fc_first_u4), tB$units, c(tB$fc_first$fit_ids, tB$fc_first_u4$fit_ids), unique(tB$fc_first$dataset_id)); ok(nrow(pr) == 60L && identical(pr$task, 1:60), "the probe table: 12 data sets x 5 forms = 60 rows, taken from the fc tables")
ok(grepl("variant other than", err_msg(kl2f_check_task_table(transform(tB$fc_first, variant = "F-L2d-K0"), "fc_first"))), "a table with a variant of another table is refused")
}

# ---------------------------------------------------------------- fixtures: records of one data set ---------------------------------------------------------------------------------
UK <- c("2.2.2.2", "3.2.2.2", "2.3.2.2", "1.2.2.2", "4.2.2.2", "2.1.2.2", "2.2.3.2", "2.2.1.2", "3.3.2.2", "5.5.5.5")
KIND <- c("seen", "seen", "seen", "missing", "missing", "missing", "side", "side", "side", "far")
COUNTS <- matrix(c(300, 280, 20, 25, 15, 12), ncol = 2L, byrow = TRUE, dimnames = list(c("2.2.2.2", "3.2.2.2", "2.3.2.2"), c("t0", "t1")))
PARENT <- c(`2.2.2.2` = 900, `3.2.2.2` = 60, `2.3.2.2` = 40)
FIT0 <- c(0.30, 0.31, 0.29, 0.50, 0.10, 0.40, 0.20, 0.35, 0.25, 0.60)         # the true fitness of UK; the start mean f0 is 0.3 (good: above it; poor: at or below it)
seed_of <- function(...) strtoi(substr(digest::digest(paste(..., collapse = "|"), algo = "md5"), 1L, 6L), 16L)
mk_target <- function(d, scored = c(TRUE, TRUE, TRUE), f0 = 0.3) {
  set.seed(seed_of("target", d)); hz <- c("11", "26", "70")
  th <- function(day) { p <- stats::runif(length(UK)); p <- p / sum(p); tr <- as.numeric(stats::rmultinom(1L, 5000L, p)); names(tr) <- UK; dr <- as.numeric(stats::rmultinom(1L, 640L, p)); names(dr) <- UK
                        list(target_day = 41 + day, scored_forecast = TRUE, draw = dr[dr > 0], truth_on_U = tr, truth_out_cells = 0, truth_out_karyotypes = 0, S_size = 30, truth_cells = sum(tr)) }
  hs <- stats::setNames(lapply(c(11, 26, 70), th), hz)[hz[scored]]
  list(dataset_id = d, parent = PARENT, U = UK, ref_set = data.frame(karyotype = UK, fitness = FIT0, viable = TRUE, stringsAsFactors = FALSE), f0 = f0, horizons = hs, unscored_horizons = hz[!scored])
}
mk_map <- function(d, kind, drop = character(0)) {
  set.seed(seed_of("map", d)); base <- 0.3 + stats::rnorm(length(UK), 0, 0.05)
  set.seed(seed_of("map", d, kind)); noise <- stats::rnorm(length(UK), 0, 0.03)
  m <- data.frame(k = UK, mean = switch(kind, default = base, U2 = base + noise, U3 = base + noise, U4a = base + noise, U4b = base + noise, true = base + 2 * noise), in_domain = KIND %in% c("seen", "missing"), stringsAsFactors = FALSE)
  m[!(m$k %in% drop), , drop = FALSE]
}
mk_run <- function(d, method, variant, arm_key, map, beta, fit_id = "", fit_sha = "", status = NULL, tag = "") {
  hz <- c("11", "26", "70")
  if (!is.null(status)) return(list(dataset_id = d, method = method, arm = arm_key, variant = variant, beta_fit = if (nzchar(fit_id)) beta else NA_real_, beta_forecast = beta, fit_ids = data.frame(fit_id = fit_id, sha256 = fit_sha, stringsAsFactors = FALSE)[nzchar(fit_id), , drop = FALSE],
                                    map = map, x0 = NULL, start_share = NA_real_, engine = NULL, replicates = NULL, q = NULL, status = stats::setNames(rep(status, 3L), hz), run_status = "error", message = status, extra = list()))
  set.seed(seed_of("reps", d, paste(map$mean, collapse = ","), tag))
  reps <- lapply(1:5, function(i) stats::setNames(lapply(hz, function(h) { v <- stats::runif(nrow(map)) * pmax(map$mean, 0.01); v <- v / sum(v); stats::setNames(v, map$k) }), hz))
  q <- stats::setNames(lapply(hz, function(h) fm_replicate_mean(lapply(reps, function(r) r[[h]]))), hz)
  x0 <- kn_e2_on(PARENT, map$k); x0 <- x0 / sum(x0)
  want <- as.integer(kn_run2_seed(kn_run2_fc_seed_keys(d)) %% 2147483646L + 1L)
  list(dataset_id = d, method = method, arm = arm_key, variant = variant, beta_fit = if (nzchar(fit_id)) beta else NA_real_, beta_forecast = beta, fit_ids = data.frame(fit_id = fit_id, sha256 = fit_sha, stringsAsFactors = FALSE)[nzchar(fit_id), , drop = FALSE],
       map = map, x0 = x0, start_share = 1, engine = list(name = "alfakR::predict_evo ABM", beta = beta, settings = KE2$abm, replicates = 5L, abm_seeds = want, test_override = FALSE, build = list(package = "alfakR", build_id = "BUILD1")),
       replicates = reps, q = q, status = stats::setNames(rep("ok", 3L), hz), run_status = "ok", message = "", extra = list(), fit_info = list(levels = NULL, reference = "2.2.2.2", form = "U", outside_rule = "continue"))
}
mk_info <- function(rec, id) list(rec = rec, status = rec$run_status, result_sha = "R", sha_now = "R", parent_sha = paste0("PAR_", rec$dataset_id), node = "nodeA", forecast_id = id, run = NULL, file = "f")
# one data set's record: `sp` names the special cases
mk_record <- function(d, base = "169001", set = "m0p25", gen = "abm_karst", sp = character(0), forms = KL2F$forms) {
  arm <- "oracle"; rate <- "lit2"; beta <- 0.00049
  lv <- sub("_chr$", "", set); ev <- grepl("_chr$", set)
  id <- data.frame(dataset_id = d, base_id = base, group = if (set == "hng") "cpl-hng" else if (ev) "cpl-chr" else "cpl", condition_id = paste0("CPL-J3P4g-", lv, if (ev) "-chr-x2" else ""), set_id = set, level = lv, event = ev, rate_id = rate, generator = gen,
                   design_id = "T2-i1-d1", stage = "main", beta_own = beta, stringsAsFactors = FALSE)
  fid <- function(v) kl2f_fit_id(d, arm, rate, v); sha <- function(v) paste0("S_", v)
  all_none <- "nomap_all" %in% sp; nostart <- "nostart" %in% sp
  empty_text <- if (all_none) "fit has no map: the fit holds no map" else if (nostart) "no start cell on the map" else NULL
  mkr <- function(variant, kind, fv, status = NULL) { st <- status %||% empty_text; mk_run(d, "karst", variant, arm, mk_map(d, kind), beta, fid(fv), sha(fv), status = st, tag = variant) }
  recs <- list(`F-L2d-U0` = mk_info(mkr("F-L2d-U0", "default", "L2d-U0", if ("def_fail" %in% sp) "fit failed: nlminb did not converge" else NULL), kl2f_fc_id(d, arm, rate, "F-L2d-U0")))
  for (f in forms) { v <- paste0("F-L2d-", f); fv <- paste0("L2d-", f)
    recs[[v]] <- mk_info(mkr(v, f, fv, if (paste0("fail_", f) %in% sp) "fit failed: nlminb did not converge" else if (paste0("nomap_", f) %in% sp) "fit has no map: the fit holds no map" else NULL), kl2f_fc_id(d, arm, rate, v)) }
  tstat <- if ("lostT" %in% sp) rep("no positive population at 11 (every replicate extinct)", 3L) else NULL
  recs$T <- mk_info(if (!is.null(tstat)) mk_run(d, "ref_true_landscape", "none", "both", mk_map(d, "true"), beta, status = tstat[1L]) else mk_run(d, "ref_true_landscape", "none", "both", mk_map(d, "true"), beta), kn_run2_fc_id(d, "ref_true_landscape", "both", "none"))
  fits <- stats::setNames(lapply(c("L2d-U0", paste0("L2d-", forms)), function(v) list(id = fid(v), sha_now = sha(v), result_sha = sha(v))), c("L2d-U0", paste0("L2d-", forms)))
  scored <- if ("invalid70" %in% sp) c(TRUE, TRUE, FALSE) else c(TRUE, TRUE, TRUE)
  names(scored) <- c("11", "26", "70")
  dsi <- list(no_cells = "no_cells" %in% sp, scored = scored, counts = if ("no_cells" %in% sp) NULL else COUNTS)
  target <- if ("no_target" %in% sp || "no_cells" %in% sp) NULL else mk_target(d, scored, if ("f0" %in% sp) "start mean fitness not positive" else 0.3)
  nt <- if (is.null(target)) "no target record: engine error caught and recorded: boom" else NULL
  kl2f_unit_record(id, arm, recs, fits, target, nt, dsi, paste0("F-L2d-", forms))
}

mk_UFM <- function(nb = 8L, eff = function(f, x) 0, gam = function(x) 0.2, sd = 0.01, sets = KL2F$sets$set[KL2F$sets$event == FALSE & KL2F$sets$set != "hng"], seed = 1L) {
  set.seed(seed); rows <- list()
  for (s in sets) for (b in seq_len(nb)) for (g in c("abm_karst", "abm_alfak")) for (dg in c("d1", "d2")) for (h in c(11, 26, 70)) rows[[length(rows) + 1L]] <- data.frame(dataset_id = paste(s, b, g, dg, sep = "_"), base_key = sprintf("b%02d", b), set = s, generator = g, design_id = dg, horizon = h, stringsAsFactors = FALSE)
  UF <- do.call(rbind, rows); UF$truth_valid <- TRUE; UF$base_id <- UF$base_key; UF$arm <- "oracle"; UF$group <- "cpl"; UF$unit_id <- paste(UF$dataset_id, UF$horizon)
  ax <- stats::setNames(KL2F$sets$axis, KL2F$sets$set)[UF$set]
  mk <- function(base_ls) { x <- data.frame(status = "ok", stringsAsFactors = FALSE)[rep(1L, nrow(UF)), , drop = FALSE]; for (v in KE4$unit_values) x[[v]] <- stats::rnorm(nrow(UF)); x$log_score <- base_ls; x$start_share <- 1; x$coverage <- 0.9; x }
  d0 <- stats::rnorm(nrow(UF), -3, 0.05); M <- list(default = mk(d0), NC = mk(d0 - 0.5), T = mk(d0 + gam(ax) + stats::rnorm(nrow(UF), 0, sd)))
  for (f in KL2F$fit_members) M[[f]] <- mk(d0 + eff(f, ax) + stats::rnorm(nrow(UF), 0, sd))
  list(UF = UF, M = M)
}

# ============================================================ 3 =====================================================================================================
if (3L %in% sections) {
cat("== 3. test 5: the words, the rows, the classes, the sentences; test 7 ==\n")
# ---- the classes of 5.3: one data set per class, and the counts add up
cases <- list(unit = character(0), no_cells = "no_cells", no_target = "no_target", invalid70 = "invalid70", none_both = "nomap_all", form_only = "fail_U2", default_only = "def_fail", lostT = "lostT")
mkid <- function(n, set = "m0p25") sprintf("abm_karst__CPL-J3P4g-%s%s__S169001__lit2__%s", sub("_chr$", "", set), if (grepl("_chr$", set)) "-chr-x2" else "", n)
recs <- lapply(names(cases), function(n) mk_record(mkid(paste0("d_", n)), base = "169001", set = "m0p25", sp = cases[[n]]))
T0 <- kl2f_unit_tables(recs); UF <- T0$UF; M <- T0$M
usable <- stats::setNames(lapply(KL2F$fit_members, function(m) rep(TRUE, nrow(UF))), KL2F$fit_members)
cl <- kl2f_class_units(UF, M, "F-L2d-U2", usable[["F-L2d-U2"]])
byd <- function(d) cl$class[UF$dataset_id == d]
ok(all(byd(mkid("d_unit")) == "unit") && all(byd(mkid("d_no_cells")) == "no_cells") && all(byd(mkid("d_no_target")) == "no_target") && identical(byd(mkid("d_invalid70")), c("unit", "unit", "truth_invalid")) && all(byd(mkid("d_none_both")) == "none_both") &&
   all(byd(mkid("d_form_only")) == "form_only_missing") && all(byd(mkid("d_default_only")) == "default_only_missing") && all(byd(mkid("d_lostT")) == "lost_T"), "5.3: each class is met by its data set (unit, no cells, no target record, truth not valid, neither, form only missing, default only missing, T lost); the class of the first and third kind is read from the data set")
ok(identical(sort(unique(cl$class)), sort(KL2F$classes)), "all eight classes occur")
Cn <- kl2f_unit_class_counts(UF, M, "F-L2d-U2", usable["F-L2d-U2"] |> stats::setNames("F-L2d-U2")); ok(sum(Cn$n) == nrow(UF) && all(Cn$cause[Cn$class == "none_both"] == "no map") && all(grepl("engine error", Cn$cause[Cn$class == "no_target"])) && all(Cn$cause[Cn$class == "form_only_missing"] == "fit failed"), "the counts add up to the planned units; the causes are named (no map, engine error, fit failed)")
ok(all(M[["NC"]]$status[UF$dataset_id == mkid("d_no_target")] == "no target record: engine error caught and recorded: boom") && all(!UF$truth_valid[UF$dataset_id %in% mkid(c("d_no_target", "d_no_cells"))]), "a data set with no target record is `no target record`, never `truth not valid` and never `a training day without cells`")
r1 <- mk_record(mkid("d_x1"), sp = "nomap_U3"); ok(any(r1$pair$one_sided & r1$pair$member == "F-L2d-U3") && grepl("one member only", r1$pair$reason[r1$pair$member == "F-L2d-U3"]), "a no-map outcome in one member of a pair only is flagged (a stop in the assembly)")
ok(grepl("one member only", err_msg(kl2f_assemble(list(r1), data.frame(dataset_id = mkid("d_x1"), set_id = "m0p25", generator = "abm_karst", stringsAsFactors = FALSE)))), "kl2f_assemble stops on it (no table is made)")
# ---- synthetic unit tables for the words and the trends
fm <- mk_UFM(8L, eff = function(f, x) if (f == "F-L2d-U3") 0.05 * (x + 0.6) else 0, gam = function(x) 0.2)
usable <- stats::setNames(lapply(KL2F$fit_members, function(m) rep(TRUE, nrow(fm$UF))), KL2F$fit_members)
pl <- data.frame(set_id = fm$UF$set[!duplicated(fm$UF$dataset_id)], generator = fm$UF$generator[!duplicated(fm$UF$dataset_id)], stringsAsFactors = FALSE)
C <- kl2f_cells(fm$UF, fm$M, KL2F$fit_members, usable, pl)
ok(nrow(C) > 100L && all(c("D", "D_low", "D_high", "gamma", "gamma_low", "key", "seed", "D_all", "main") %in% names(C)) && sum(C$main) == 4L * 5L && all(grepl("^L2F\\|boot\\|U[0-9ab]+-U[0-9ab]+\\|l2d_cpl\\|", C$key)), "the cells: every pair x set x split x measure, with D, Gamma, D_all and the keys of 5.8 (`L2F|boot|<pair>|l2d_cpl|<set>|oracle|lit2|<split>|<at>|<measure>`)")
ok(identical(C$key[1L], kl2f_boot_key("U2-U0", "str", "oracle", "none", "all", "log_score")) && grepl("^L2F\\|boot\\|U2-U0\\|l2d_cpl\\|str\\|oracle\\|lit2\\|none\\|all\\|log_score$", C$key[1L]), "the key of the first cell is the one of the note")
RF <- kl2f_rowF(C, fm$UF, fm$M, usable, list(class_table = TRUE, checks_open = FALSE, stop_open = FALSE, pending = NULL))
mr <- RF[RF$main %in% TRUE & RF$form == "U3", ]; mr0 <- RF[RF$main %in% TRUE & RF$form == "U2", ]
ok(nrow(mr) == 5L && all(mr0$row == "none" | mr0$row == "open") && mr$row[mr$set == "p0p25"] %in% c("help", "open") && mr$D[mr$set == "p0p25"] > mr$D[mr$set == "str"] && all(mr$n_base == 8L), "row F: U3 (an effect rising along the axis) has a larger D at p0p25 than at str; U2 (no effect) is none or open; 8 bases at every level")
rdy <- function(...) modifyList(list(class_table = TRUE, checks_open = FALSE, stop_open = FALSE, pending = NULL), list(...))
ok(all(kl2f_rowF(C, fm$UF, fm$M, usable, rdy(class_table = FALSE))$row == "not_readable") && all(kl2f_rowF(C, fm$UF, fm$M, usable, rdy(checks_open = TRUE))$row == "not_readable") && all(kl2f_rowF(C, fm$UF, fm$M, usable, rdy(stop_open = TRUE))$row == "not_readable"),
   "not_readable while the classification, a check of section 6 or a stop is open")
# each word (kl2f_word) and the row order
st <- list(status = "ok", n_base = 8L, D = 0.02, D_low = 0.015, D_high = 0.025, gamma = 0.1, gamma_low = 0.05, gamma_high = 0.15)
ok(kl2f_word(st) == "help" && kl2f_word(modifyList(st, list(D = -0.02, D_low = -0.025, D_high = -0.015))) == "cost" && kl2f_word(modifyList(st, list(D = 0.001, D_low = -0.005, D_high = 0.005))) == "none" && kl2f_word(modifyList(st, list(D_low = -0.03, D_high = 0.03, D = 0))) == "open" &&
   kl2f_word(modifyList(st, list(gamma_low = -0.01))) == "open" && kl2f_word(modifyList(st, list(n_base = 5L))) == "no word" && kl2f_word(modifyList(st, list(gamma = 0, gamma_low = 0))) == "open", "the words: help, cost, none, open (also where Gamma's interval does not lie above 0: no margin exists), no word under 6 bases, a headroom at 0")
ok(kl2f_row(modifyList(st, list(n_fail_den = 10, n_fail_num = 2)), rdy(), "main", form = "U3")$row == "fail" && kl2f_row(modifyList(st, list(n_base = 5L, n_fail_den = 10, n_fail_num = 0)), rdy(), "main", form = "U3")$row == "open (counts)" && kl2f_row(modifyList(st, list(n_fail_den = 10, n_fail_num = 0)), rdy(), "main", form = "U3")$row == "help",
   "the row, from the top: fail (share above 0.05), open (counts) under 6 bases, then the word")
# the 5- and the 6-base case
f5 <- mk_UFM(5L, eff = function(f, x) 0.05, gam = function(x) 0.2, seed = 3L); u5 <- stats::setNames(lapply(KL2F$fit_members, function(m) rep(TRUE, nrow(f5$UF))), KL2F$fit_members)
f6 <- mk_UFM(6L, eff = function(f, x) 0.05, gam = function(x) 0.2, seed = 3L); u6 <- stats::setNames(lapply(KL2F$fit_members, function(m) rep(TRUE, nrow(f6$UF))), KL2F$fit_members)
pl5 <- data.frame(set_id = f5$UF$set[!duplicated(f5$UF$dataset_id)], generator = f5$UF$generator[!duplicated(f5$UF$dataset_id)], stringsAsFactors = FALSE); pl6 <- data.frame(set_id = f6$UF$set[!duplicated(f6$UF$dataset_id)], generator = f6$UF$generator[!duplicated(f6$UF$dataset_id)], stringsAsFactors = FALSE)
R5 <- kl2f_rowF(kl2f_cells(f5$UF, f5$M, "F-L2d-U3", u5["F-L2d-U3"], pl5), f5$UF, f5$M, u5, rdy()); R6 <- kl2f_rowF(kl2f_cells(f6$UF, f6$M, "F-L2d-U3", u6["F-L2d-U3"], pl6), f6$UF, f6$M, u6, rdy())
ok(all(R5$row[R5$main %in% TRUE] == "open (counts)") && all(R5$fewer_than_10_bases[R5$main %in% TRUE] == FALSE) && all(R6$row[R6$main %in% TRUE] != "open (counts)") && all(R6$fewer_than_10_bases[R6$main %in% TRUE]), "5 bases: open (counts); 6 bases: a word, marked `fewer than 10 bases`")
t1 <- kl2f_trend1(f5$UF, f5$M, "F-L2d-U3", "cpl", u5, "k1"); t6 <- kl2f_trend1(f6$UF, f6$M, "F-L2d-U3", "cpl", u6, "k1")
ok(t1$word == "tl" && t6$word != "tl" && t6$n_base == 6L, "trend 1: 5 bases with a slope is `too little to tell`, 6 is enough")
# ---- the sentences of 5.4: every combination meets exactly one rule
words <- c("tl", "fav", "ag", "none")
table_rule <- function(w1, wp, w2) {                                  # the table of 5.4 written out independently of the code
  if (w1 == "tl") return(1L); if (wp == "tl") return(2L); if (wp != w1) return(3L)
  if (w1 %in% c("fav", "ag")) { if (w2 == "tl") return(4L); if (w2 == w1) return(5L); if (w2 %in% c("fav", "ag")) return(6L); return(7L) }
  if (w2 == "tl") return(8L); if (w2 %in% c("fav", "ag")) return(9L); 10L
}
grid <- expand.grid(w1 = words, wp = words, w2 = words, stringsAsFactors = FALSE)
ok(all(mapply(function(a, b, c) identical(kl2f_trend_rule(a, b, c), table_rule(a, b, c)), grid$w1, grid$wp, grid$w2)) && nrow(grid) == 64L, "every combination of the words of trend 1, the paired slope and trend 2 (64) meets exactly the one line of the table")
mkt <- function(w) list(word = w, slope = 0.1, low = 0.05, high = 0.15, n_base = 8L)
De <- list(first = data.frame(set = "str", axis = -0.593, D = 0.01, D_low = -0.01, D_high = 0.03), last = data.frame(set = "p0p25", axis = 0.054, D = 0.05, D_low = 0.02, D_high = 0.08))
txt <- vapply(seq_len(nrow(grid)), function(i) kl2f_trend_sentence("F-L2d-U3", mkt(grid$w1[i]), mkt(grid$wp[i]), mkt(grid$w2[i]), De)$text, "")
rule_of <- vapply(seq_len(nrow(grid)), function(i) kl2f_trend_rule(grid$w1[i], grid$wp[i], grid$w2[i]), 0L)
want_gain <- (rule_of %in% c(4L, 5L, 7L) & grid$w1 == "fav") | (rule_of == 9L & grid$w2 == "fav")
ok(all(grepl("^`U3`: ", txt)) && all(grepl("D is not resolved at `str` \\(about -0.59\\) and above 0 at `p0p25` \\(about \\+0.05\\)\\.$", txt)) && identical(grepl("The form gains\\.", txt), want_gain),
   "every sentence goes on with D at both ends; `gains` only when the change stated is in favour of the form and D lies above 0 at p0p25")
Dn <- De; Dn$last$D_low <- -0.02; Dn$last$D_high <- 0.02
ok(!grepl("The form gains\\.", kl2f_trend_sentence("F-L2d-U3", mkt("fav"), mkt("fav"), mkt("fav"), Dn)$text) && grepl("The form loses\\.", kl2f_trend_sentence("F-L2d-U3", mkt("ag"), mkt("ag"), mkt("tl"), list(first = De$first, last = data.frame(set = "p0p25", axis = 0.054, D = -0.05, D_low = -0.08, D_high = -0.02)))$text), "no `gains` when D does not lie above 0 at p0p25; `loses` only for a change against the form with D below 0 there")
# ---- test 7: the same D / Gamma at every level and a changing Gamma: trend 1 resolved, trend 2 not
f7 <- mk_UFM(10L, eff = function(f, x) 0.5 * (0.1 + 0.15 * (x + 0.6)) , gam = function(x) 0.1 + 0.15 * (x + 0.6), sd = 0.002, seed = 7L)   # D = 0.5 * Gamma at every level; Gamma rises along the axis
u7 <- stats::setNames(lapply(KL2F$fit_members, function(m) rep(TRUE, nrow(f7$UF))), KL2F$fit_members); pl7 <- data.frame(set_id = f7$UF$set[!duplicated(f7$UF$dataset_id)], generator = f7$UF$generator[!duplicated(f7$UF$dataset_id)], stringsAsFactors = FALSE)
C7 <- kl2f_cells(f7$UF, f7$M, "F-L2d-U3", u7["F-L2d-U3"], pl7); R7 <- kl2f_rowF(C7, f7$UF, f7$M, u7, rdy()); L7 <- kl2f_level_table(R7, f7$UF, f7$M, "F-L2d-U3", u7)
a1 <- kl2f_trend1(f7$UF, f7$M, "F-L2d-U3", "cpl", u7, "k7a"); a2 <- kl2f_trend2(f7$UF, f7$M, "F-L2d-U3", "cpl", u7, L7, "k7b")
ok(a1$word == "fav" && a1$slope > 0 && a2$n_used == 5L && abs(a2$slope) < 0.1 && a2$word == "none", sprintf("test 7: the same D / Gamma (0.5) at every level and a rising Gamma: trend 1 is in favour of the form (slope %.3f), trend 2 is `no trend shown` (slope %.3f, interval [%.3f, %.3f])", a1$slope, a2$slope, a2$low, a2$high))
ok(kl2f_trend_rule(a1$word, "fav", a2$word) == 7L && grepl("changes with the level", kl2f_trend_sentence("F-L2d-U3", a1, a1, a2, list(first = L7[L7$set == "str", ], last = L7[L7$set == "p0p25", ]))$text), "and the sentence is the one of rule 7: the difference in nat per cell changes with the level, relative to the headroom no trend is shown")
# a level with a Gamma interval that reaches 0 is not used by trend 2; the common margin: both cases and the level without headroom
Lz <- L7; Lz$gamma_low[Lz$set == "str"] <- -0.01; Lz$word[Lz$set == "str"] <- "open"
a3 <- kl2f_trend2(f7$UF, f7$M, "F-L2d-U3", "cpl", u7, Lz, "k7b"); ok(a3$n_used == 4L, "trend 2 uses only the levels whose Gamma interval lies above 0")
Lh <- L7; Lh$gamma_low <- -0.01; ok(kl2f_trend2(f7$UF, f7$M, "F-L2d-U3", "cpl", u7, Lh, "k7b")$word == "tl", "fewer than 3 usable levels: too little to tell")
LT <- data.frame(form = "U3", set = KL2F$levels, level = KL2F$levels, axis = unname(KL2F$axis), n_base = 10L, fewer_than_10_bases = FALSE, D = c(0.001, 0.02, 0.02, 0.05, 0.001), D_low = c(-0.001, 0.015, 0.015, 0.04, -0.002), D_high = c(0.003, 0.025, 0.025, 0.06, 0.004),
                 gamma = c(0.4, 0.3, 0.1, 0.1, 0.1), gamma_low = c(0.2, 0.2, 0.05, 0.05, -0.01), gamma_high = c(0.6, 0.4, 0.15, 0.15, 0.2), margin = c(0.04, 0.03, 0.01, 0.01, 0.01), ratio = NA_real_, word = c("none", "help", "help", "help", "open"), row = c("none", "help", "help", "help", "open"), stringsAsFactors = FALSE)
CM <- kl2f_common_margin(LT)
ok(is.finite(CM$table$m0[1L]) && CM$table$word_m0[5L] == "no headroom at this level" && any(CM$sentences$kind == "different words, one word under m0" | CM$sentences$kind == "one word, different words under m0"),
   sprintf("the common margin: m0 from the levels whose Gamma interval lies above 0; the level whose interval reaches 0 has `no headroom at this level`; both kinds of sentence are made (%s)", paste(unique(CM$sentences$kind), collapse = "; ")))
ok(all(CM$sentences$text[CM$sentences$kind == "one word, different words under m0"] != "") && !any(grepl("equal", CM$sentences$text[CM$sentences$kind == "different words, one word under m0"][!grepl("Nothing is said about D being equal", CM$sentences$text[CM$sentences$kind == "different words, one word under m0"])])), "the sentence of case 4 says nothing about D being equal")
LT2 <- LT[LT$set %in% c("str", "m0p50"), ]; ok(all(CM2 <- kl2f_common_margin(LT2)$table$word_m0 == "m0 not formed"), "with fewer than 3 levels m0 is not formed")
fl <- kl2f_first_lines(data.frame(gap_over_bound = TRUE, gap_event_free = 0.2)); ok(grepl("-0.593, -0.537, -0.314, -0.152, \\+0.054", fl[1L]) && grepl("0.743 and span 0.647", fl[1L]) && grepl("20 December 2026", fl[1L]) && length(fl) == 2L, "the first lines of the report hold the five axis values, the missed span and Tao's consent; the gap of the default's share adds one sentence")
}

# ============================================================ 4 =====================================================================================================
if (4L %in% sections) {
cat("== 4. test 8: the numbers of 5.6 against values worked out by hand; the parts of d ==\n")
# four made-up missing sides (two good, two poor); the truth holds 1,000 cells; p is the true share of each side
mk_th <- function(p) { ks <- c("m1", "m2", "m3", "m4", "other"); tr <- c(p, 1 - sum(p)) * 1000; names(tr) <- ks; list(truth_on_U = tr, truth_cells = 1000, truth_out_cells = 0, S_size = 20) }
mf <- data.frame(karyotype = c("m1", "m2", "m3", "m4"), good = c(TRUE, TRUE, FALSE, FALSE), in_map = TRUE, stringsAsFactors = FALSE)
th1 <- mk_th(c(0.10, 0.06, 0.04, 0.02))
qdef <- c(m1 = 0.02, m2 = 0.01, m3 = 0.04, m4 = 0.02, other = 0.91)                  # the default puts too little on the good sides only
q_good <- c(m1 = 0.10, m2 = 0.06, m3 = 0.04, m4 = 0.02, other = 0.78)                # case 1: a form that corrects only the good sides: it reaches the truth's shares
q_alike <- c(m1 = 0.13, m2 = 0.09, m3 = 0.07, m4 = 0.05, other = 0.66)               # case 2: a form that adds the same 0.03 to every side, good and poor alike
th3 <- mk_th(c(0.10, 0.06, 0.08, 0.07)); q_alike3 <- c(m1 = 0.13, m2 = 0.09, m3 = 0.11, m4 = 0.10, other = 0.57)   # case 3: the truth itself holds a real share (0.15) on the poor sides; the same 0.03 is added to each
q_true <- c(m1 = 0.10, m2 = 0.06, m3 = 0.04, m4 = 0.02, other = 0.78)                # case 4: the forecast from the truth
hand <- list(
  def = c(p_good = 0.16, p_poor = 0.06, q_good = 0.03, q_poor = 0.06, little_good = 0.13, little_poor = 0, much_good = 0, much_poor = 0),
  c1 = c(little_good = 0, little_poor = 0, much_good = 0, much_poor = 0, q_good = 0.16, q_poor = 0.06),
  c2 = c(little_good = 0, little_poor = 0, much_good = 0.06, much_poor = 0.06, q_good = 0.22, q_poor = 0.12),
  c4 = c(little_good = 0, little_poor = 0, much_good = 0, much_poor = 0, q_good = 0.16, q_poor = 0.06))
chk <- function(got, want) all(abs(got[names(want)] - want) < 1e-12)
hand_ok <- function() {
  a <- kl2f_miss_numbers(th1, qdef, mf); b <- kl2f_miss_numbers(th1, q_good, mf); c <- kl2f_miss_numbers(th1, q_alike, mf); d <- kl2f_miss_numbers(th1, q_true, mf)
  e <- kl2f_miss_numbers(th3, q_alike3, mf)
  chk(a, hand$def) && chk(b, hand$c1) && chk(c, hand$c2) && chk(d, hand$c4) &&
    abs(e[["much_poor"]] - 0.06) < 1e-12 && abs(e[["p_poor"]] - 0.15) < 1e-12 && abs(e[["much_good"]] - 0.06) < 1e-12 && abs(e[["little_good"]]) < 1e-12 &&
    abs((a[["little_good"]] + a[["little_poor"]] + a[["much_good"]] + a[["much_poor"]]) - 0.13) < 1e-12 && abs((c[["little_good"]] + c[["little_poor"]] + c[["much_good"]] + c[["much_poor"]]) - 0.12) < 1e-12
}
ok(hand_ok(), "5.6 by hand, four cases: the default puts 0.13 too little on the good sides; a form that corrects only the good sides has no error; one that adds 0.03 to every side puts 0.06 too much on the good and 0.06 on the poor sides (total 0.12); where the truth holds 0.15 on the poor sides the same addition costs the same 0.06; the forecast from the truth has no error")
nm <- names(kl2f_miss_numbers(th1, qdef, mf)); ok(!any(grepl("because|cause|reason|due|put_low|wrongly", nm)) && !any(grepl("because|cause|reason", unlist(kl2f_first_lines()))), "no output of any case names a cause")
nomap <- mf; nomap$in_map[c(2L, 4L)] <- FALSE; z <- kl2f_miss_numbers(th1, qdef, nomap)
ok(z[["n_with"]] == 2L && z[["n_nomap_good"]] == 1L && z[["n_nomap_poor"]] == 1L && abs(z[["p_nomap_good"]] - 0.06) < 1e-12 && abs(z[["p_nomap_poor"]] - 0.02) < 1e-12 && abs(z[["p_good"]] - 0.10) < 1e-12, "sides without a map value are counted apart and carry their true share; the numbers use the sides with a map value only")
# the parts of d add up to d
kinds <- stats::setNames(c("seen", "missing", "missing", "side", "far"), c("m1", "m2", "m3", "m4", "other"))
thp <- th1; thp$truth_out_cells <- 0
pp <- kl2f_parts_one(thp, q_alike, qdef, kinds); dd <- fm_log_score(thp$truth_on_U, q_alike, thp$S_size, 0) - fm_log_score(thp$truth_on_U, qdef, thp$S_size, 0)
ok(abs(pp[["d"]] - dd) < 1e-12 && abs(sum(pp[c("seen", "missing", "side", "far", "out")]) - dd) < 1e-12 && pp[["out"]] == 0, "the parts of d (seen, missing, side, far, out) add up to d exactly; the part for true cells outside the support is 0")
# a record: the good/poor split by the TRUTH, the kinds by the COUNTS, one definition of the majors
r <- mk_record("abm_karst__CPL-J3P4g-m0p25__S169001__lit2__T2-i1-d1", sp = character(0)); ms <- r$miss
ok(!is.null(ms) && all(c("truth", "default", "NC", "T", paste0("F-L2d-", KL2F$forms)) %in% ms$member) && all(ms$n_with[ms$member == "truth"] == 3L) && all(ms$n_good[ms$member == "truth"] == 2L) && all(ms$n_poor[ms$member == "truth"] == 1L), "a record: the three missing sides (1.2.2.2, 4.2.2.2, 2.1.2.2) are found by the counts; two are good (true fitness above f0 = 0.3), one poor")
nc <- ms[ms$member == "NC" & ms$horizon == 11, ]; ok(nc$q_good == 0 && nc$q_poor == 0 && abs(nc$little_good - nc$p_good) < 1e-12 && nc$much_good == 0, "`no change` has q = 0 on every missing side: its `too little` is the whole good share")
ok(identical(unname(kl2f_k_kinds(UK, COUNTS)), KIND) && all(r$parts$member %in% c(paste0("F-L2d-", KL2F$forms), "T")) && all(abs(r$parts$d - (r$members$log_score[match(paste(r$parts$member, r$parts$horizon), paste(r$members$member, r$members$horizon))] - r$members$log_score[match(paste("default", r$parts$horizon), paste(r$members$member, r$members$horizon))])) < 1e-9), "the kinds of the karyotypes are the counts' (seen, missing, side, far); the parts of d of every form and of T add up to its d")
rf0 <- mk_record("abm_karst__CPL-J3P4g-m0p25__S169001__lit2__T2-i1-d2", sp = "f0"); ok(isTRUE(rf0$f0_left_out) && (is.null(rf0$miss) || !nrow(rf0$miss)), "a start mean fitness that is not positive: the unit is left out of the numbers of 5.6 and counted")
# the tables of 5.6 on a few records: sign words, per-set medians
rs <- lapply(1:7, function(b) mk_record(sprintf("abm_karst__CPL-J3P4g-m0p25__S16900%d__lit2__T2-i1-d1", b), base = sprintf("16900%d", b), sp = character(0)))
MT <- kl2f_miss_tables(rs, KL2F$fit_members)
ok(!is.null(MT$missing) && all(c("U0", "U2", "U3", "T", "NC", "truth") %in% MT$missing$member) && any(MT$missing_beside <- MT$pairs$sign_word != "") && all(MT$pairs$sign_word[MT$pairs$group == "all" & MT$pairs$quantity == "total"] %in% c("lower", "higher", "no difference shown", "too little to tell")) &&
   all(MT$pairs$sign_word[!(MT$pairs$group == "all" & MT$pairs$quantity == "total")] == ""), "the tables: per set and member the medians over bases; a sign word on the TOTAL error only (form minus default), none on the other numbers")
ok(all(grepl("^L2F\\|stake\\|", MT$missing$key)) && all(grepl("\\|oracle\\|", MT$missing$key)) && all(MT$missing$n_base == 7L | MT$missing$n_base == 0L), "the keys of 5.6 are `L2F|stake|<member>|l2d_cpl|<set>|oracle|<split>|<at>|<group>|<quantity>`")
}

# ============================================================ 5 =====================================================================================================
if (5L %in% sections) {
cat("== 5. test 9: mutations (each must be caught); test 10: no group that is empty or one of the study's ==\n")
fn_swap <- function(name, new, expr) { old <- get(name, envir = globalenv()); assign(name, new, envir = globalenv()); on.exit(assign(name, old, envir = globalenv())); expr }
# 1. arm swapped: a record of the oracle arm read as the default arm's
did <- "abm_karst__CPL-J3P4g-m0p25__S169001__lit2__T2-i1-d1"
r0 <- mk_record(did)
recs0 <- function() { arm <- "oracle"; list() }
bad_arm <- tryCatch({ x <- mk_record(did); x$arm <- "default"; kl2f_unit_record(x$id, "default", list(`F-L2d-U0` = mk_info(mk_run(did, "karst", "F-L2d-U0", "oracle", mk_map(did, "default"), 0.00049, kl2f_fit_id(did, "oracle", "lit2", "L2d-U0"), "S"), "x"), T = mk_info(mk_run(did, "ref_true_landscape", "none", "both", mk_map(did, "true"), 0.00049), "t")), list(), mk_target(did), NULL, list(no_cells = FALSE, scored = c(`11` = TRUE, `26` = TRUE, `70` = TRUE), counts = COUNTS), character(0)) ; "not caught" }, error = function(e) conditionMessage(e))
ok(grepl("not the record of its place", bad_arm), "mutation: arm swapped (an oracle record where the default arm's is wanted): the place check of the unit record stops")
# 2. level swapped: the data set id carries another condition than its set
bad_lv <- tryCatch({ mk_record("abm_karst__CPL-J3P4g-str__S169001__lit2__T2-i1-d1", set = "m0p25"); "not caught" }, error = function(e) conditionMessage(e))
ok(grepl("level|condition", bad_lv), "mutation: level swapped (a data set of another level labelled m0p25): the unit record stops on the id")
# 3. sign of d flipped: the parts then do not add up to d
parts_orig <- kl2f_parts_one; flip <- function(th, qx, qy, kinds, eps = fm_rules$eps) -parts_orig(th, qx, qy, kinds, eps)
bad_sign <- fn_swap("kl2f_parts_one", flip, tryCatch({ mk_record("abm_karst__CPL-J3P4g-m0p25__S169001__lit2__T2-i1-d3"); "not caught" }, error = function(e) conditionMessage(e)))
ok(grepl("do not add up", bad_sign), "mutation: the sign of d flipped: the parts of d no longer add up to d and the unit record stops")
# 4. good and poor swapped: the hand-worked numbers no longer hold
swp <- function(th, q, mf) { mf$good <- !mf$good; get("kl2f_miss_numbers_orig", envir = globalenv())(th, q, mf) }
assign("kl2f_miss_numbers_orig", kl2f_miss_numbers, envir = globalenv())
th1 <- { ks <- c("m1", "m2", "m3", "m4", "other"); tr <- c(c(0.10, 0.06, 0.04, 0.02), 0.78) * 1000; names(tr) <- ks; list(truth_on_U = tr, truth_cells = 1000, truth_out_cells = 0, S_size = 20) }
mf4 <- data.frame(karyotype = c("m1", "m2", "m3", "m4"), good = c(TRUE, TRUE, FALSE, FALSE), in_map = TRUE, stringsAsFactors = FALSE)
q4 <- c(m1 = 0.02, m2 = 0.01, m3 = 0.04, m4 = 0.02, other = 0.91)
good_ok <- function() isTRUE(abs(kl2f_miss_numbers(th1, q4, mf4)[["little_good"]] - 0.13) < 1e-12)
ok(good_ok() && !fn_swap("kl2f_miss_numbers", swp, good_ok()), "mutation: good and poor swapped: the numbers worked out by hand no longer hold")
# 5. the set level put in the place of the realised coupling
ok(identical(unname(KL2F$axis), c(-0.593, -0.537, -0.314, -0.152, 0.054)) && !identical(c(-0.5, -0.5, -0.25, 0, 0.25), unname(KL2F$axis)) && identical(names(KL2F$axis), KL2F$levels), "mutation: the set level in the place of the realised coupling: the five axis constants of the note are asserted and differ from the set levels (-0.5 ... +0.25)")
# 6. a unit of the class `neither` in the denominator of `fail`
fm6 <- mk_UFM(6L, eff = function(f, x) 0, gam = function(x) 0.1, seed = 11L); u6 <- stats::setNames(lapply(KL2F$fit_members, function(m) rep(TRUE, nrow(fm6$UF))), KL2F$fit_members)
fm6$M[["F-L2d-U2"]]$status[1:6] <- "fit failed: x"; fm6$M[["default"]]$status[1:6] <- "fit failed: x"            # six units where neither has a forecast
pl6 <- data.frame(set_id = fm6$UF$set[!duplicated(fm6$UF$dataset_id)], generator = fm6$UF$generator[!duplicated(fm6$UF$dataset_id)], stringsAsFactors = FALSE)
C6 <- kl2f_cells(fm6$UF, fm6$M, "F-L2d-U2", u6["F-L2d-U2"], pl6)
den_of <- function() { R <- kl2f_rowF(C6, fm6$UF, fm6$M, u6, list(class_table = TRUE, checks_open = FALSE, stop_open = FALSE, pending = NULL)); R$n_fail_den[R$set == "str" & R$split_by == "none"] }
ev_all <- function(M, member, ms) rep(TRUE, length(M[[member]]$status))
ok(den_of() == sum(fm6$UF$set == "str") - sum(fm6$UF$set == "str" & seq_len(nrow(fm6$UF)) <= 6L) && fn_swap(".kl2f_ev", ev_all, den_of()) != den_of(), "mutation: a unit of the class `neither` in the denominator of `fail`: the denominator without it differs from the one with it")
# 7. T's rate set to the arm's rate
bad_t <- tryCatch({ x <- mk_record("abm_karst__CPL-J3P4g-m0p25__S169001__lit2__T2-i1-d4"); did4 <- "abm_karst__CPL-J3P4g-m0p25__S169001__lit2__T2-i1-d4"
  rec <- mk_run(did4, "ref_true_landscape", "none", "both", mk_map(did4, "true"), 5e-5); tinfo <- mk_info(rec, "t")
  fx <- mk_info(mk_run(did4, "karst", "F-L2d-U3", "oracle", mk_map(did4, "U3"), 0.00049, "a", "b"), "f"); fy <- mk_info(mk_run(did4, "karst", "F-L2d-U0", "oracle", mk_map(did4, "default"), 0.00049, "a", "b"), "g")
  kl2f_id_b(fx$rec, fy$rec, did4, 0.00049, fx$parent_sha, fy$parent_sha, tinfo$parent_sha, T_done = TRUE, Trec = tinfo$rec, beta_own = 0.00049)$reason }, error = function(e) conditionMessage(e))
ok(grepl("b1T", bad_t), "mutation: T's rate set to the arm's rate (5e-5 instead of the own rate): check (b) names it (b1T)")
# 8. a target of another day (the pure checks of the refcheck script are defined without running the script: its definitions only)
load_rc()
tg <- mk_target("x"); ds8 <- list(cutoff_day = 41, scored_forecast = c(`52` = TRUE, `67` = TRUE, `111` = TRUE), counts = cbind(c(`2.2.2.2` = 1, `3.2.2.2` = 1), c(`2.2.2.2` = 900, `3.2.2.2` = 60)), targets = list())
tg$parent <- c(`2.2.2.2` = 900, `3.2.2.2` = 60); tg$horizons <- lapply(tg$horizons, function(h) { h$target_day <- h$target_day + 1; h })
bad_day <- kl2f_rc_c3(tg, ds8, list(snapshots = list())); ok("day 11" %in% bad_day || any(grepl("^day", bad_day)), "mutation: a target of another day (every day one later): C3 names the day")
# test 10: no group that is empty or one of the study's
tb <- mk_tables(); fr <- kl2f_frame(tb$ds, tb$pops, "B"); tabs <- kl2f_make_tables(fr, "B")
groups_of <- unlist(lapply(tabs, function(t) as.character(t$group)))
ok(!anyNA(groups_of) && all(nzchar(groups_of)) && all(groups_of %in% KL2F$groups) && !any(groups_of %in% c("iso", "chr", "ctx", "bg-G", "bg-MG", "ctrl", "patchy")) && identical(sort(unique(groups_of)), sort(KL2F$groups)), "test 10: every task table has a group of stage C (cpl, cpl-chr, cpl-hng), none empty, none of the study's")
rr <- mk_record("abm_karst__CPL-J3P4g-hng__S169001__lit2__T2-i1-d1", set = "hng"); ok(rr$id$group == "cpl-hng" && all(rr$pair$group == "cpl-hng"), "a unit record and its pair rows carry the group of stage C")
}

# ============================================================ 6 =====================================================================================================
if (6L %in% sections) {
cat("== 6. tests 1, 2, 3, 4 and 6 in fresh processes (the PATCHED simulators, the local alfakR as the pinned engine) ==\n")
source(file.path(here, "kn_l2d_cpl_fc_mirror_Ver3.R"))
ms <- file.path(SCR, "s6ms"); unlink(ms, recursive = TRUE); mirror_study(ms, study, 22L, 11L)   # L2D_C.F4_fix: two bases, so that the table of the references of the main stage exists (the fixed list names it)
W <- mirror_world(study, ms, bases = 160001:160002, special = list(`5` = "nomap")); root <- W$root; tabs <- file.path(root, "tables"); run2 <- file.path(ms, "run2"); dir.create(run2, showWarnings = FALSE, recursive = TRUE)
alfak_real <- normalizePath(system.file(package = "alfakR")); eng <- file.path(ms, "lib_alfak_dev_f93b2d2")
base_env <- c("KN_STUDY=", paste0("KN_RUN2_OUT=", run2), paste0("KN_EXTRA_ALLOWED=", alfak_real, ":", eng))
fresh <- function(script, args = character(), env = character()) {
  o <- suppressWarnings(system2(rscript, c("--vanilla", shQuote(file.path(ms, "R", script)), vapply(args, shQuote, "")), stdout = TRUE, stderr = TRUE, env = c(base_env, env)))
  list(out = paste(o, collapse = "\n"), status = as.integer(attr(o, "status") %||% 0L))
}
task_env <- function(method, label = MIRROR_LABEL, extra = character(), libs = eng) c(paste0("R_LIBS=", libs), "KN_RUN2_KIND=forecast", paste0("KN_RUN2_METHOD=", method), "KN_RUN2_PLUGINS=R/kn_l2d_cpl_fc_plugins_Ver3.R", paste0("KN_L2D_CPL_OUT=", file.path(ms, "results_hpc", "l2d", label)),
                                                                                  "KN_MEM_TIER=8G", paste0("RVSIM_LIB=", file.path(ms, "lib_l2d_cpl_rvsim")), paste0("KN_CPL_CODE=", file.path(ms, "lib_l2d_cpl_code")), extra)
D <- file.path("design", "tables")
for (k in c("ref_first", "ref_main", "fc_first", "fc_first_u4", "fc_main", "fc_main_u4", "units")) fresh("kn_l2d_cpl_fc_make_tasks_Ver3.R", c(k, "--l2d-root", root, "--datasets", file.path(tabs, "l2d_cpl_datasets.tsv"), "--populations", file.path(tabs, "l2d_cpl_populations.tsv")))   # L2D_C.F4_fix: the tables of the label folder
tb <- function(k) utils::read.delim(file.path(tabs, KL2F$tables[[k]]), stringsAsFactors = FALSE, colClasses = "character")
ref <- tb("ref_first"); fcf <- tb("fc_first")
ev_row <- which(grepl("CPL-J3P4g-str-chr-x2", ref$dataset_id))[1L]; bare_row <- which(grepl("CPL-J3P4g-str__", ref$dataset_id))[1L]; tab_ref <- file.path(tabs, KL2F$tables[["ref_first"]])
# ---- test 1: a family-C landscape, bare and under a driver layer, through the reference plug-in with a small engine population
for (i in c(bare_row, ev_row)) {
  r <- fresh("kn_l2d_cpl_fc_task_Ver3.R", c(tab_ref, ref$task[i]), task_env("ref_true_landscape"))
  f <- file.path(root, "forecasts", "ref_true_landscape", "lit2", paste0(ref$row_id[i], ".rds")); rec <- if (file.exists(f)) readRDS(f) else NULL
  pop <- readRDS(file.path(root, "populations", ref$generator[i], paste0(ref$population_id[i], ".rds")))
  want <- if (!is.null(rec)) rv_fitness(pop$landscape, rec$map$k, rv_grf_style(ref$generator[i])) else NA
  ok(r$status == 0L && !is.null(rec) && identical(rec$method, "ref_true_landscape") && isTRUE(rec$patched$has_family_c) && identical(rec$patched$code, "lib_l2d_cpl_code") && identical(rec$patched$library, "lib_l2d_cpl_rvsim") && isTRUE(all.equal(rec$map$mean, want, tolerance = 1e-12)) &&
       file.exists(file.path(dirname(f), paste0(ref$dataset_id[i], "__fc_targets.rds"))), sprintf("test 1: %s landscape of family C through the reference plug-in: exit 0, the map is the true fitness (recompiled), the record names the patched code and library, the target record is written", if (i == ev_row) "a driver layer on a" else "a bare"))
}
r <- fresh("kn_l2d_cpl_fc_task_Ver3.R", c(tab_ref, ref$task[bare_row]), task_env("ref_true_landscape", extra = paste0("KN_CPL_CODE=", file.path(study, "landscape", "code"))))
ok(r$status != 0L && grepl("lib_l2d_cpl_code", r$out), "test 1, the study's unpatched code in its place: the task stops (the patched code folder lib_l2d_cpl_code is required)")
r <- fresh("kn_l2d_cpl_fc_task_Ver3.R", c(tab_ref, ref$task[bare_row]), task_env("ref_true_landscape", extra = paste0("RVSIM_LIB=", file.path(study, "build", "lib_rvsim_kn"))))
ok(r$status != 0L && grepl("lib_l2d_cpl_rvsim", r$out), "test 1, the study's own library in its place: the task stops (RVSIM_LIB must be the patched library)")
# ---- test 2: package E's file first, or a library built from other sources, stops
drv <- function(pre, env) { f <- tempfile(fileext = ".R"); writeLines(c(sprintf('Sys.setenv(KN_STUDY = "%s")', ms), sprintf('source("%s")', file.path(ms, "R", "kn_run2_lib.R")), pre, sprintf('source("%s")', file.path(ms, "R", "kn_l2d_cpl_fc_plugins_Ver3.R")), 'cat("LOADED\\n")'), f)
  o <- suppressWarnings(system2(rscript, c("--vanilla", shQuote(f)), stdout = TRUE, stderr = TRUE, env = env)); list(out = paste(o, collapse = "\n"), status = as.integer(attr(o, "status") %||% 0L)) }
renv <- c("KN_RUN2_KIND=forecast", "KN_RUN2_METHOD=ref_true_landscape", paste0("RVSIM_LIB=", file.path(ms, "lib_l2d_cpl_rvsim")), paste0("KN_CPL_CODE=", file.path(ms, "lib_l2d_cpl_code")), paste0("R_LIBS=", eng))
r <- drv(sprintf('source("%s")', file.path(ms, "R", "kn_e2_lib.R")), renv); ok(r$status != 0L && grepl("loaded before the patched code", r$out), "test 2: package E's file loaded first (kn_e2_load_sim is defined): the plug-in file stops before it loads anything")
other <- file.path(SCR, "other", "lib_l2d_cpl_rvsim"); dir.create(dirname(other), recursive = TRUE, showWarnings = FALSE); system2("cp", c("-R", shQuote(file.path(study, "build", "lib_rvsim_kn")), shQuote(other)))
r <- drv(character(0), c(renv[1:2], paste0("RVSIM_LIB=", other), renv[4:5])); ok(r$status != 0L && grepl("built from other sources", r$out), "test 2: a library built from other sources stops (rv_load_simulators refuses it)")
r <- drv(character(0), renv); ok(r$status == 0L && grepl("LOADED", r$out), "test 2, control: the patched code and its own library load")
r <- drv(character(0), c("KN_RUN2_KIND=forecast", "KN_RUN2_METHOD=karst", paste0("R_LIBS=", eng))); ok(r$status == 0L && grepl("LOADED", r$out), "a forecast of a FIT never loads truth code: the plug-in file loads without RVSIM_LIB")
# ---- test 3: a fit record with its stored state is read without lib_l2d_form3 on the path
fcr <- fcf[fcf$variant == "F-L2d-U3", ][1L, ]; tab_fc <- file.path(tabs, KL2F$tables[["fc_first"]])
fitf <- file.path(root, "fits", "karst", "lit2", paste0(fcr$fit_ids, ".rds")); fr <- readRDS(fitf)
r <- fresh("kn_l2d_cpl_fc_task_Ver3.R", c(tab_fc, fcr$task), task_env("karst"))
rec <- readRDS(file.path(root, "forecasts", "karst", "lit2", paste0(fcr$row_id, ".rds")))
ok(identical(class(fr$state), "kn_mirror_state") && r$status == 0L && identical(rec$run_status, "ok") && identical(rec$fit_ids$sha256, digest::digest(file = fitf, algo = "sha256")) && !any(grepl("lib_l2d", strsplit(task_env("karst")[1L], ":")[[1L]])) && !("karst" %in% loadedNamespaces()),
   "test 3: the fit record (with its stored state) is read by the forecast task with only the pinned engine on the library path; the forecast is ok and names the fit's sha256")
# ---- test 4: every refusal
bad_env <- function(...) task_env("karst", ...)
ok(fresh("kn_l2d_cpl_fc_task_Ver3.R", c(tab_fc, fcr$task), task_env("karst", label = "l2d_s6_20261220"))$status != 0L, "test 4: another label (l2d_s6_...) is refused")
ok(grepl("pinned engine", fresh("kn_l2d_cpl_fc_task_Ver3.R", c(tab_fc, fcr$task), task_env("karst", libs = file.path(ms, "lib_x")))$out), "test 4: no pinned engine library on the library path is refused")
ok(grepl("stage library", fresh("kn_l2d_cpl_fc_task_Ver3.R", c(tab_fc, fcr$task), task_env("karst", libs = paste(eng, file.path(ms, "lib_l2d_form3"), sep = ":")))$out), "test 4: a stage library (lib_l2d_*) on the library path is refused")
ok(grepl("KN_SUPERSEDE", fresh("kn_l2d_cpl_fc_task_Ver3.R", c(tab_fc, fcr$task), task_env("karst", extra = "KN_SUPERSEDE=1"))$out), "test 4: a set KN_SUPERSEDE is refused")
tx <- tb("fc_first"); tx$fit_ids[tx$task == fcr$task] <- sub("__L2d-U3$", "__default", tx$fit_ids[tx$task == fcr$task]); tf <- file.path(tabs, "tab_bad_end.tsv"); utils::write.table(tx, tf, sep = "\t", quote = FALSE, row.names = FALSE)
ok(grepl("does not end in", fresh("kn_l2d_cpl_fc_task_Ver3.R", c(tf, fcr$task), task_env("karst"))$out), "test 4: a fit id with another ending than its variant's (__default for F-L2d-U3) is refused")
tx <- tb("fc_first"); tx$variant[tx$task == fcr$task] <- "F-L2d-K0"; tf <- file.path(tabs, "tab_bad_var.tsv"); utils::write.table(tx, tf, sep = "\t", quote = FALSE, row.names = FALSE)
ok(grepl("not a stage-C forecast row", fresh("kn_l2d_cpl_fc_task_Ver3.R", c(tf, fcr$task), task_env("karst"))$out), "test 4: a variant of the check set under the forecast purpose is refused (the fit root comes from the row's variant)")
r <- fresh("kn_l2d_cpl_fc_task_Ver3.R", c(tab_fc, fcr$task), c(task_env("karst")[-1L], "R_LIBS=")); ok(r$status != 0L, "test 4: no R_LIBS at all is refused")
# the gates (shell, the gate-only mode of the submit and the array script; hpc/ of the mirror)
gate <- function(script, table, label = MIRROR_LABEL, libs = eng, which = c("submit", "array")) {
  env <- c("KN_L2D_CPLFC_GATE_ONLY=1", paste0("KN_L2D_LABEL=", label), paste0("KN_TABLE=", table), paste0("KN_RUN2_LIBS=", libs))
  if (script == "submit") as.integer(system2("bash", c(shQuote(file.path(ms, "hpc", "l2d_cpl_fc_submit_Ver3.sh")), "forecast", table, "--fc-label", label, "--lib", libs), env = c("KN_L2D_CPLFC_GATE_ONLY=1"), stdout = FALSE, stderr = FALSE))
  else as.integer(system2("bash", shQuote(file.path(ms, "hpc", "l2d_cpl_fc_array_task_Ver3.sh")), env = env, stdout = FALSE, stderr = FALSE))
}
pf <- file.path(root, "protocol_fc_sha256.txt"); dir.create(file.path(ms, "log"), showWarnings = FALSE)
hash1 <- function(f) digest::digest(file = f, algo = "sha256")
code_b <- hash1(file.path(ms, "lib_l2d_cpl_code", "BUILD.tsv")); lib_b <- hash1(file.path(ms, "lib_l2d_cpl_rvsim", "rvsim", "sources.tsv")); eng_b <- paste0(hash1(file.path(alfak_real, "DESCRIPTION")), ";", hash1(file.path(alfak_real, "R", "alfakR.rdb")))
# L2D_C.F4_fix (begin; the protocol file from the ONE fixed list by the mode `protocol` (after the axis check), the gate files, stage C's own form for the fits and the U4 gate)
mirror_prefit(root)
r <- fresh("kn_l2d_cpl_fc_make_tasks_Ver3.R", c("protocol", "--l2d-root", root)); ok(r$status == 0L && file.exists(pf) && grepl("axis check: axis str", r$out), "the protocol file is written from the fixed list by the mode `protocol`, after the axis check")
r <- fresh("kn_l2d_cpl_fc_make_tasks_Ver3.R", c("protocol", "--l2d-root", root)); ok(r$status != 0L && grepl("never overwritten", r$out), "a protocol file is never overwritten")
fixed <- kl2f_protocol_files(ms, MIRROR_LABEL); listed <- kl2f_protocol_parse(readLines(pf))
ok(setequal(listed$path, fixed$path[!fixed$optional | file.exists(file.path(ms, fixed$path))]) && all(c("R/kn_l2d_cpl_fc_task_Ver3.R", "R/kn_l2d_cpl_fc_plugins_Ver3.R", "R/kn_e4_task_list.R", "R/kn_run2_arrays.R", "hpc/l2d_cpl_fc_submit_Ver3.sh", paste0("results_hpc/l2d/", MIRROR_LABEL, "/tables/l2d_cpl_landscapes.tsv")) %in% listed$path),
   sprintf("the protocol file names every file of the fixed list (%d lines), the task script, the plug-in, the five shell scripts, the two scripts of the array pieces and the landscape table among them", nrow(listed)))
prot_b <- hash1(pf)
wg <- function(name, label = MIRROR_LABEL, code = code_b, lib = lib_b, engine = eng_b, prot = prot_b) writeLines(c("PASS", paste0("label=", label), paste0("code_build=", code), paste0("library_build=", lib), paste0("engine_build=", engine), paste0("protocol_sha256=", prot), "what was read: a test"), file.path(ms, "log", name))
wc <- function(name, label = MIRROR_LABEL, build = KL2F$form3_build, line1 = "PASS") writeLines(c(line1, paste0("build_sha256=", build), paste0("label=", label), "2026-12-21T00:00:00-0500", "written by a test, in stage C's own form"), file.path(ms, "log", name))
# L2D_C.F4_fix (end)
gates <- c("gate_l2d_cpl_fc_ref.txt", "gate_l2d_cpl_fc.txt", "gate_l2d_cpl_u4modes.txt", "gate_l2d_cpl_fits.txt")
for (g in gates) unlink(file.path(ms, "log", g))
nm <- function(k) KL2F$tables[[k]]
ok(gate("array", nm("ref_main")) != 0L && gate("submit", nm("ref_main")) != 0L, "test 4: the gate of the references of the other slots is missing: refused (the submit script and the array script alike)")
wg("gate_l2d_cpl_fc_ref.txt"); ok(gate("array", nm("ref_main")) == 0L && gate("submit", nm("ref_main")) == 0L, "the gate of the references in place (the label, the code, library and engine builds, the protocol file): accepted")
wg("gate_l2d_cpl_fc_ref.txt", label = "l2d_cpl_20990101"); ok(gate("array", nm("ref_main")) != 0L, "the gate is for another label: refused")
wg("gate_l2d_cpl_fc_ref.txt", code = strrep("0", 64)); ok(gate("array", nm("ref_main")) != 0L, "the gate names another build of the patched code: refused")
wg("gate_l2d_cpl_fc_ref.txt", engine = "x;y"); ok(gate("array", nm("ref_main")) != 0L, "the gate names another engine build: refused")
wg("gate_l2d_cpl_fc_ref.txt", prot = strrep("1", 64)); ok(gate("array", nm("ref_main")) != 0L, "the gate names another protocol file: refused")
wg("gate_l2d_cpl_fc_ref.txt"); ok(gate("array", nm("fc_first")) != 0L && gate("array", nm("fc_first_u4")) != 0L, "the form tables need the gate of the forms: refused without it")
wg("gate_l2d_cpl_fc.txt"); ok(gate("array", nm("fc_first")) != 0L && gate("submit", nm("fc_first")) != 0L, "the form tables also need log/gate_l2d_cpl_fits.txt (stage C's own form): refused with the six-line gate alone (audit 3)")
wc("gate_l2d_cpl_fits.txt"); ok(gate("array", nm("fc_first")) == 0L && gate("array", nm("fc_main")) == 0L && gate("submit", nm("fc_first")) == 0L && gate("array", nm("fc_first_u4")) != 0L && gate("array", nm("fc_main_u4")) != 0L, "with the gate of the forms and the fits gate in stage C's own form the U0, U2, U3 tables pass; the two U4 tables still wait for the gate of the mode check")
wc("gate_l2d_cpl_fits.txt", build = strrep("0", 64)); ok(gate("array", nm("fc_first")) != 0L, "the fits gate names another build than lib_l2d_form3's constant: refused"); wc("gate_l2d_cpl_fits.txt", label = "l2d_cpl_20990101"); ok(gate("array", nm("fc_first")) != 0L, "the fits gate is for another label: refused"); wc("gate_l2d_cpl_fits.txt", line1 = "FAIL"); ok(gate("array", nm("fc_first")) != 0L, "the fits gate does not read PASS: refused"); wc("gate_l2d_cpl_fits.txt")
wg("gate_l2d_cpl_u4modes.txt"); ok(gate("array", nm("fc_first_u4")) != 0L, "the U4 mode gate in the six-line form is refused: stage C's file has its own form and is never rewritten (audit 3)")
wc("gate_l2d_cpl_u4modes.txt"); ok(gate("array", nm("fc_first_u4")) == 0L && gate("array", nm("fc_main_u4")) == 0L && gate("submit", nm("fc_main_u4")) == 0L, "with the mode gate in stage C's own form the U4 tables pass")
for (g in gates) unlink(file.path(ms, "log", g))
ok(all(vapply(c("check", "ref_first", "probe", "units"), function(k) gate("array", nm(k)) == 0L, NA)), "the check, slot 1's reference, probe and units tables need no gate beyond the protocol file")
ok(gate("array", "tasks_l2d_cpl_fc_other.tsv") != 0L && gate("array", nm("check"), label = "l2d_s6_20261220") != 0L, "a table of another name and a label of another stage are refused")
orig_prot <- readLines(pf)
x <- orig_prot; x[1L] <- sub("^[0-9a-f]{64}", strrep("0", 64), x[1L]); writeLines(x, pf); ok(gate("array", nm("check")) != 0L, "a protocol file that lists another hash than the file has: every table is refused")
writeLines(orig_prot[1L], pf); ok(gate("array", nm("check")) != 0L && gate("submit", nm("check")) != 0L, "a protocol file with ONE line (all hashes right) is refused: it lacks names of the fixed list (audit 5b)")
x <- orig_prot[!grepl("kn_e4_task_list", orig_prot)]; writeLines(x, pf); ok(gate("array", nm("check")) != 0L, "a protocol file that lacks one name of the fixed list is refused")
writeLines(orig_prot, pf); ok(gate("array", nm("check")) == 0L, "control: the whole protocol file is accepted")
unlink(pf); ok(gate("array", nm("check")) != 0L, "no protocol file: refused"); writeLines(orig_prot, pf)
txt <- function(f) { x <- readLines(file.path(study, "hpc", f)); a <- grep("^l2d_cpl_sha\\(\\)", x)[1L]; b <- grep("^l2d_cpl_fc_gate_check\\(\\)", x)[1L]; e <- b + which(x[b:length(x)] == "}")[1L] - 1L; x[a:e] }
ok(identical(txt("l2d_cpl_fc_submit_Ver3.sh"), txt("l2d_cpl_fc_array_task_Ver3.sh")) && length(txt("l2d_cpl_fc_submit_Ver3.sh")) > 30L, "the gate function is the same text in the submit script and in the array script")
# ---- test 6: a reference whose landscape evaluation fails inside the call
load_rc()
bad_i <- which(grepl("CPL-J3P4g-m0p25__", ref$dataset_id))[1L]; popf <- file.path(root, "populations", ref$generator[bad_i], paste0(ref$population_id[bad_i], ".rds")); pp <- readRDS(popf); pp$landscape <- list(family = "C", n_chr = 22L); saveRDS(pp, popf)
r <- fresh("kn_l2d_cpl_fc_task_Ver3.R", c(tab_ref, ref$task[bad_i]), task_env("ref_true_landscape")); bf <- file.path(root, "forecasts", "ref_true_landscape", "lit2", paste0(ref$row_id[bad_i], ".rds")); brec <- if (file.exists(bf)) readRDS(bf) else NULL
ok(r$status == 0L && !is.null(brec) && all(grepl("^engine error caught and recorded", brec$status)) && !file.exists(file.path(dirname(bf), paste0(ref$dataset_id[bad_i], "__fc_targets.rds"))), "test 6: a reference whose landscape evaluation fails inside the call: the task ends normally (exit 0) with the recorded error and writes no target record")
tg <- kl2f_read_target(root, "lit2", ref$dataset_id[bad_i]); info <- kl2f_info(root, "ref_true_landscape", "lit2", ref$row_id[bad_i])
ok(is.null(tg$target) && grepl("^no target record: ", tg$no_target) && grepl("engine error", tg$no_target) && length(kl2f_rc_c4(info, FALSE)) > 0L && "no target record" %in% kl2f_rc_c4(info, FALSE), "test 6: the unit step's reader gives `no target record` with the recorded cause; check C4 stops on it (a recorded engine error, no target)")
}

cat(sprintf("\n%d passed, %d failed\n", n_ok, fails))
quit(status = if (fails) 1L else 0L)
