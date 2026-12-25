# Tests of step 1.3 (D2b): O-L1b as study R code over the unchanged stage-2 oracle build (design/D1b_OL1B.md, sections
# 1.3, 3 and 5.1; brief briefs/D2b.md).
#   KN_D2_LIB_ORACLE=<lib_d2_oracle> KN_D2_LIB_BASE=<lib_d2_base> Rscript R/tests/test_kn_d2b.R
#   (defaults: build/d2/lib_d2_oracle and build/d2/lib_d2_base; the oracle library and a PASS of log/gate_d2_identity.txt
#    for it are needed, as for test_kn_d2.R. KN_D2B_TEST_SECTIONS=1,2,3 runs the sections without fits and without child
#    processes (hpc/d2b_identity.sh, item f); KN_D2B_RVSIM_LIB the simulator library; KN_D2_TMP a folder to keep the results.)
# SYNTHETIC data, as test_kn_d2.R: the dry-run data sets of RUN-2 (the founder and six neighbours with made-up counts on the
# landscapes of the calibration base seeds 160001-160003, the same seed and calls), and hand-made domains. The one read of the
# study's design is the landscape table: one development landscape per kind (chr, ctx, iso), taken through kn_dev_rows and
# built by kn_build_landscape (note 3: `mark_kind` on one real landscape object per kind). No population or data set of the
# study is read. Child processes are runners (each installs both guards) or Rscript -e on made-up counts; one at a time.
#
# Sections
#   1  names, options, patch hash, the plug-in; the stage-2 D2 objects unchanged after the O-L1b files are sourced (no fit)
#   2  the frame on hand-made domains: every case of note 1.3, every stop of note 3 (no fit)
#   3  mark_kind on constructed and real development landscape objects; the dry-run data sets against a slow recomputation (no fit)
#   4  fits in this process: (e) O-L1b with list L = a direct residual_wide = L call; options off = base (base build in a child
#      process); a non-acting O-L1b fit has the default fit's mode (note 5.2)
#   5  the plug-in through the runner (child processes): O-L1 and B7b records equal under D2's plug-in file and under the
#      O-L1b plug-in file; O-L1b records against RECORD_SPEC 4, 11 and 13; O-L1b outside chr, ctx, iso is a defect
#   6  the identity script (R/kn_d2b_identity.R): the sample rule, `sample`, `compare` and `direct` as child processes
# test_kn_d2b_Ver2.R (fix round 2, 2026-12-14): R/tests/test_kn_d2b.R (sha256 26485ecd..., kept unchanged: the HPC copy is
# add-only) with one test changed. In the HPC identity job 25402606 item (f) failed the test "the plug-in's library hash ...
# refused without log/gate_d2b_identity.txt": inside the job the study's gate file exists (the job writes INCOMPLETE at its
# start) and the job sets KN_D2B_IDENTITY_JOB=1. The test now makes its own environment for that one check: KN_STUDY points to
# an empty folder (no gate file) and KN_D2B_IDENTITY_JOB / APPTAINERENV_KN_D2B_IDENTITY_JOB are unset; all three are restored
# after it. It still proves the refusal, and passes whether or not it runs inside the identity job. Run by
# hpc/d2b_identity_Ver2.sh, item (f).
# Version 2 (fix round 1 after the audit of step 1.4, log/D2b_A.md): tests of F1 (library hashes of item d), F4 (required
# fields), F8 (acting in every group), F9 (one-event checks), F11 (extra$record_spec) and of the O-L1b identity gate
# (ruling 1: the plug-in refuses outside the identity job without a PASS of log/gate_d2b_identity.txt). Version 1:
# log/D2b_work/before_fix1/R/tests/ (sha256 03688fc8...).
lib_oracle <- Sys.getenv("KN_D2_LIB_ORACLE", ""); lib_base <- Sys.getenv("KN_D2_LIB_BASE", "")
args <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args[grep("^--file=", args)])))
study <- normalizePath(file.path(here, "..", ".."))
if (!nzchar(lib_oracle)) lib_oracle <- file.path(study, "build", "d2", "lib_d2_oracle")
if (!nzchar(lib_base)) lib_base <- file.path(study, "build", "d2", "lib_d2_base")
if (!dir.exists(file.path(lib_oracle, "karst"))) stop("no oracle library at ", lib_oracle, call. = FALSE)
have_base <- dir.exists(file.path(lib_base, "karst"))
.libPaths(c(lib_oracle, .libPaths()))                                               # before the guard is installed (rule 1)
suppressPackageStartupMessages(requireNamespace("karst"))
suppressPackageStartupMessages(requireNamespace("TMB"))
tmp_out <- if (nzchar(Sys.getenv("KN_D2_TMP"))) Sys.getenv("KN_D2_TMP") else file.path(tempdir(), "d2b_dry")
dir.create(tmp_out, recursive = TRUE, showWarnings = FALSE)
rvsim_v4 <- Sys.getenv("KN_D2B_RVSIM_LIB", file.path(study, "build", "lib_rvsim_kn_V4"))
Sys.setenv(KN_STUDY = study, KN_OUT = tmp_out, RVSIM_LIB = rvsim_v4)
source(file.path(study, "R", "kn_task_common.R"))                  # kn_guard, simulators, landscape code, kn_build_landscape
source(file.path(study, "R", "kn_split_guard.R"))
source(file.path(study, "R", "kn_run2_lib.R"))
source(file.path(study, "R", "kn_d2_plugins.R"))                   # the stage-2 setup and D2's plug-in, as D2's runners have it
# the stage-2 objects before the O-L1b files are sourced (functions by their text, KD2 and the plug-in by value)
d2_snapshot <- function() {
  nm <- sort(ls(globalenv(), pattern = "^(kn_d2_|KD2$|KD2_FIT_STATEMENT$)"))
  out <- lapply(stats::setNames(nm, nm), function(n) { x <- get(n, envir = globalenv()); if (is.function(x)) deparse(x) else x })
  p <- kn_d2_fit_plugin(); p$run <- deparse(p$run); p$predict <- deparse(p$predict); p$library_hash <- deparse(p$library_hash)
  c(out, list(plugin = p))
}
snap_before <- d2_snapshot()
plugin_before <- kn_run2_plugin("fit", "karst")
source(file.path(study, "R", "kn_d2b_plugins.R"))                  # sources kn_d2_plugins.R again, then the O-L1b files; registers
source(file.path(study, "R", "kn_d2b_identity.R"))                 # functions only (it runs only as the script of an Rscript call)
kn_split_guard_start()                                             # last setup step: the guard is on for every read below
stopifnot(isTRUE(kn_split_guard_active()))

sections <- as.integer(strsplit(Sys.getenv("KN_D2B_TEST_SECTIONS", "1,2,3,4,5,6"), ",", fixed = TRUE)[[1L]])
fails <- 0L; n_ok <- 0L; n_skip <- 0L
ok <- function(cond, msg) { p <- isTRUE(cond); cat(if (p) "PASS " else "FAIL ", msg, "\n", sep = ""); if (p) n_ok <<- n_ok + 1L else fails <<- fails + 1L }
skip <- function(msg) { cat("SKIP ", msg, "\n", sep = ""); n_skip <<- n_skip + 1L }
err_msg <- function(expr) tryCatch({ expr; "" }, error = function(e) conditionMessage(e))
err_of <- function(expr) tryCatch({ expr; NULL }, error = function(e) e)
founder_k <- rep(2L, 22)
toy_counts <- cbind(c(120, 30), c(80, 60)); dimnames(toy_counts) <- list(c(paste(founder_k, collapse = "."), paste(replace(founder_k, 3, 3L), collapse = ".")), c("0", "11"))
# fields of the O-L1b record (design/D1b_OL1B.md 3; RECORD_SPEC 13)
l1b_fields <- c("wide", "theta", "n_pairs", "n_steps", "n_large", "n_event_steps", "n_odd_steps", "n_odd_two", "n_large_unmarked", "n_large_same",
                "n_wide", "n_wide_marked", "n_wide_major", "n_wide_observed", "n_wide_up", "n_wide_down", "n_marked", "n_marked_observed",
                "reference_marked", "reference_wide", "mark_kind", "mark_expected", "wide_sd", "acts")

if (1L %in% sections) {
cat("== 1. names, options, patch hash, the plug-in; the D2 objects unchanged ==\n")
on1 <- kn_d2b_options("O-L1b"); on2 <- kn_d2b_options("O-L1b+B7b")
ok(identical(KD2B$variants, c("O-L1b", "O-L1b+B7b")) && identical(names(on1), c("O-L1", "O-L1b", "O-L2", "O-L3", "O-L4", "B7b")) &&
   identical(unname(on1), c(FALSE, TRUE, FALSE, FALSE, FALSE, FALSE)) && identical(unname(on2), c(FALSE, TRUE, FALSE, FALSE, FALSE, TRUE)),
   "the two variants of note 3; `options` names KD2's options with O-L1b after O-L1; O-L1b+B7b sets O-L1b and B7b")
ok(all(vapply(c("O-L1", "default", "B7b", "O-L1b+B7", "O-L1+O-L1b", "O-all", "O-L1b_B7b"), function(v) grepl("not an O-L1b variant", err_msg(kn_d2b_options(v))), NA)) &&
   nzchar(err_msg(kn_d2_options("O-L1b"))) && nzchar(err_msg(kn_d2_options("O-L1b+B7b"))),
   "only the two names are O-L1b variants; D2's parser refuses them (a D2 row never runs O-L1b, an O-L1b row never runs a D2 variant)")
ok(grepl("O-L1 and O-L1b are both on", err_msg(kn_d2b_check_options(c(`O-L1` = TRUE, `O-L1b` = TRUE, B7b = FALSE)))) && is.null(err_of(kn_d2b_check_options(on2))),
   "stop: O-L1 and O-L1b on together")
idn <- kn_d2_identity(study)
p_ol1 <- idn$patches[["d2/05_d2_OL1.patch"]]; p_b7 <- idn$patches[["copied/03_B7_initial_prior_override.patch"]]
ok(identical(KD2B$patch_of[["O-L1b"]], "d2/05_d2_OL1.patch") && identical(KD2B$argument_of[["O-L1b"]], "residual_wide") && identical(KD2B$wide_sd, 1) &&
   identical(kn_d2b_patch_sha256("O-L1b", idn), paste0("O-L1b:", p_ol1)) && identical(kn_d2b_patch_sha256("O-L1b+B7b", idn), paste0("O-L1b:", p_ol1, ";B7b:", p_b7)) &&
   identical(sub("^O-L1b:", "O-L1:", kn_d2b_patch_sha256("O-L1b", idn)), kn_d2_patch_sha256("O-L1", idn)),
   "patch_of[O-L1b] is O-L1's patch file (no new patch), argument residual_wide, scale 1; patch_sha256 names O-L1's patch hash (and B7b's with +B7b)")
ok(identical(kn_run2_fit_id("D", "karst", "oracle", "O-L1b"), "D__fit__karst__oracle__O-L1b") && identical(kn_run2_fit_id("D", "karst", "both", "O-L1b+B7b"), "D__fit__karst__both__O-L1b_B7b") &&
   identical(kn_run2_fit_seed_key("D", "karst", "O-L1b+B7b"), "fit|D|karst|O-L1b+B7b") && all(kn_run2_id_ok(c("D__fit__karst__oracle__O-L1b", "D__fit__karst__both__O-L1b_B7b"))),
   "ids <data set>__fit__karst__<arm>__O-L1b and __O-L1b_B7b; seed key fit|<data set>|karst|<variant> (note 3, RECORD_SPEC 1)")
snap_after <- d2_snapshot()
ok(identical(snap_before, snap_after) && identical(names(snap_before)[!names(snap_before) %in% c("plugin", "KD2", "KD2_FIT_STATEMENT")], sort(names(snap_before)[startsWith(names(snap_before), "kn_d2_")])) &&
   length(snap_before) > 30L && identical(KD2$options, c("O-L1", "O-L2", "O-L3", "O-L4", "B7b")) && !("O-L1b" %in% names(KD2$patch_of)),
   sprintf("the %d stage-2 D2 objects (every kn_d2_* function by its text, KD2, D2's plug-in) are the same before and after the O-L1b files are sourced; KD2 has no O-L1b", length(snap_before)))
p <- kn_run2_plugin("fit", "karst")
ok(identical(kn_run2_registered(), "fit|karst") && identical(p$variants, c(kn_d2_variants(), "O-L1b", "O-L1b+B7b")) && isTRUE(p$needs_truth) && identical(p$packages, "karst") &&
   all(file.exists(kn_run2_abs(p$code_files, study))) && all(plugin_before$code_files %in% p$code_files) &&
   identical(deparse(p$predict), deparse(plugin_before$predict)) && identical(plugin_before$variants, kn_d2_variants()),
   "one plug-in fit|karst: D2's eleven variants and the two O-L1b variants; D2's code files and three new ones; the same library hash and predict()")
# the O-L1b identity gate (fix round 1, ruling 1): the plug-in's library hash refuses without a PASS, except in the identity job
# fix round 2: this check makes its own environment (an empty study folder: no gate file; the job flag unset) and restores the
# caller's afterwards, so it holds inside the identity job (flag set, the study's gate file reading INCOMPLETE) and outside it
env_keep <- Sys.getenv(c("KN_STUDY", "KN_D2B_IDENTITY_JOB", "APPTAINERENV_KN_D2B_IDENTITY_JOB"), unset = NA)
nogate <- file.path(tmp_out, "study_without_gate"); dir.create(nogate, recursive = TRUE, showWarnings = FALSE)
Sys.unsetenv(c("KN_D2B_IDENTITY_JOB", "APPTAINERENV_KN_D2B_IDENTITY_JOB")); Sys.setenv(KN_STUDY = nogate)
e_lh <- err_of(p$library_hash())
Sys.setenv(KN_D2B_IDENTITY_JOB = "1"); lh_job <- p$library_hash()
for (k in names(env_keep)) if (is.na(env_keep[[k]])) Sys.unsetenv(k) else do.call(Sys.setenv, stats::setNames(list(env_keep[[k]]), k))
ok(!file.exists(file.path(nogate, KD2B$gate)) && inherits(e_lh, "kn_run2_fail") && kn_run2_fatal_error(e_lh) && grepl("no O-L1b fit outside the identity job", conditionMessage(e_lh)) &&
   grepl("no O-L1b identity gate", conditionMessage(e_lh)) && identical(lh_job, idn$build_sha256) &&
   identical(Sys.getenv(names(env_keep), unset = NA), env_keep),
   "the plug-in's library hash (taken by the runner in every task and at submission): refused without log/gate_d2b_identity.txt; with KN_D2B_IDENTITY_JOB=1 the build hash; the caller's environment restored")
gdir <- file.path(tmp_out, "gates_d2b"); dir.create(gdir, recursive = TRUE, showWarnings = FALSE)
fsha <- vapply(KD2B$gate_files, function(f) kn_d2_file_sha256(file.path(study, f)), "")
gl <- c("PASS", paste0("oracle_build_sha256=", idn$build_sha256), paste0(sub("[.]R$", "", basename(KD2B$gate_files)), "_sha256=", fsha), "time=x")
wg <- function(name, lines) { f <- file.path(gdir, name); writeLines(lines, f); f }
ok(nchar(kn_d2b_gate_check(wg("ok.txt", gl), idn$build_sha256, study)) == 64L &&
   grepl("does not read PASS", err_msg(kn_d2b_gate_check(wg("fail.txt", c("FAIL", gl[-1])), idn$build_sha256, study))) &&
   grepl("does not read PASS", err_msg(kn_d2b_gate_check(wg("inc.txt", c("INCOMPLETE", gl[-1])), idn$build_sha256, study))) &&
   grepl("another oracle build", err_msg(kn_d2b_gate_check(wg("ob.txt", gl), paste(rep("0", 64), collapse = ""), study))) &&
   grepl("another version of R/kn_d2b_fit.R", err_msg(kn_d2b_gate_check(wg("fh.txt", sub("^(kn_d2b_fit_sha256=).*$", "\\1abc", gl)), idn$build_sha256, study))) &&
   grepl("another version of R/kn_d2b_oracle.R", err_msg(kn_d2b_gate_check(wg("miss.txt", gl[!startsWith(gl, "kn_d2b_oracle_sha256")]), idn$build_sha256, study))) &&
   grepl("another oracle build", err_msg(kn_d2b_gate_check(wg("dup.txt", c(gl, gl[2])), idn$build_sha256, study))) &&
   grepl("no O-L1b identity gate", err_msg(kn_d2b_gate_check(file.path(gdir, "none.txt"), idn$build_sha256, study))),
   "gate check: PASS for the loaded build and the current four files is accepted; refused: FAIL, INCOMPLETE, another build, another file hash, a missing or repeated line, no file")
# F4: required fields of the identity compare
rq <- kn_d2b_id_compare_records(list(map = NULL, domain = "a", extra = list(oracle = 1)), list(map = NULL, domain = "a", extra = list(oracle = 1)),
                                c("map", "domain", "convergence"), c("oracle", "scales"), required = c("map", "convergence", "oracle", "scales"))
ok(identical(rq$same, c(FALSE, TRUE, FALSE, TRUE, FALSE)) && all(grepl("required", rq$note[!rq$same])),
   "compare (F4): a required field NULL or absent in both records is a difference; a non-required field absent in both is not")
# the sample rule of the identity script (no data): deterministic, seeded from the key, skips rows without a record
x <- data.frame(row_id = sprintf("d%02d__fit", 1:30), g = rep(c("a", "b"), each = 15), stringsAsFactors = FALSE)
d1 <- kn_d2b_id_draw(x, "b", "g"); d2 <- kn_d2b_id_draw(x[30:1, ], "b", "g")
set.seed(kn_run2_seed("d2b_identity|b|a")); want_a <- sort(x$row_id[x$g == "a"], method = "radix")[sample.int(15)]
skip_first <- function(r) r$row_id != want_a[1L]
d3 <- kn_d2b_id_draw(x, "b", "g", skip_first); d4 <- kn_d2b_id_draw(x, "e", "g", NULL, n_take = 20L)
ok(identical(d1$rows$row_id, d2$rows$row_id) && identical(d1$rows$row_id[1L], want_a[1L]) && identical(d1$rule$seed_key, c("d2b_identity|b|a", "d2b_identity|b|b")) &&
   identical(d1$rule$seed, unname(kn_run2_seed(c("d2b_identity|b|a", "d2b_identity|b|b")))) && identical(d3$rows$row_id[1L], want_a[2L]) &&
   nrow(d4$rows) == 30L && identical(d4$rows$rank[1:15], 1:15) && identical(kn_d2b_id_draw(x, "b", "g", function(r) FALSE)$rule$row_id, c("none", "none")),
   "sample rule: one row per cell, the first of the cell's rows (sorted by id) permuted under the seed of d2b_identity|<item>|<cell>, skipping rows without a record; the input order does not matter")
}

if (2L %in% sections) {
cat("== 2. the frame on hand-made domains: the cases of note 1.3, the stops of note 3 ==\n")
mkdom <- function(labels, n_major, total, y0 = total) {
  K <- kn_run2_stt_parse_karyotypes(labels); storage.mode(K) <- "integer"; dimnames(K) <- NULL
  refi <- which.max(total)
  list(labels = labels, karyotypes = K, n_major = n_major, y0 = y0, total = total, reference = refi, parent = NULL,
       distance = as.integer(rowSums(abs(sweep(K, 2L, K[refi, ], "-")))), birth_rate = 1, depth0 = 100)
}
# 7 states on 3 chromosomes; the reference 2.2.2 (most cells, multiplier 1). The 7 pairs one copy apart, with theta 0.1:
#   (2.2.2, 3.2.2)  observed, |0.30| large, multipliers 1 / 2      -> odd step; odd end 3.2.2 (one end marked)
#   (2.2.3, 3.2.3)  observed, |0.15| large, multipliers 0.5 / 2    -> odd step with two odd ends (both marked, different)
#   (1.2.2, 2.2.2)  observed, |0.40| large, multipliers 3 / 1      -> odd step; odd end 1.2.2 (marked, unobserved)
#   (3.2.2, 3.3.2)  observed, |0.01| small, multipliers 2 / 2      -> not large, not an event
#   (2.1.2, 2.2.2)  observed, |0.30| large, multipliers 1 / 1      -> a large step of the background: nothing
#   (2.2.2, 2.2.3)  observed, |0.05| small, multipliers 1 / 0.5    -> an event step below theta: nothing
#   (3.2.2, 3.2.3)  observed, |0.40| large, multipliers 2 / 2      -> both marked with equal multipliers: nothing
lab <- c("2.2.2", "3.2.2", "2.1.2", "3.3.2", "3.2.3", "2.2.3", "1.2.2")
dm <- mkdom(lab, 2L, c(50, 20, 4, 0, 0, 1, 0))
rate <- c(0.50, 0.80, 0.20, 0.81, 0.40, 0.55, 0.10)
mult <- c(1, 2, 1, 2, 2, 0.5, 3)
f <- kn_d2b_frame_L1b(dm, rate, 0.1, mult)
ok(identical(f$wide, c("1.2.2", "2.2.3", "3.2.2", "3.2.3")) && f$n_pairs == 7L && f$n_steps == 7L && f$n_large == 5L && f$n_event_steps == 4L && f$n_odd_steps == 3L &&
   f$n_odd_two == 1L && f$n_large_unmarked == 1L && f$n_large_same == 1L && f$n_large == f$n_odd_steps + f$n_large_unmarked + f$n_large_same,
   "note 1.3: one end marked -> that end; both marked and different -> both; both marked and equal, neither marked, an event step below theta -> nothing")
ok(f$n_wide == 4L && f$n_wide_marked == 4L && f$n_wide_major == 1L && f$n_wide_observed == 2L && f$n_wide_up == 3L && f$n_wide_down == 1L && f$n_marked == 5L &&
   f$n_marked_observed == 2L && identical(f$reference_marked, FALSE) && identical(f$reference_wide, FALSE) && identical(f$theta, 0.1),
   "the counts of note 3: n_wide 4 = n_wide_marked; 1 major, 2 observed, 3 above 1 and 1 below; 5 marked states, 2 of them observed; the unobserved marked end 1.2.2 is widened and counted as not observed")
l1 <- kn_d2_frame_L1(dm, rate, 0.1, mult)
ok(identical(l1$wide, c("1.2.2", "2.1.2", "3.2.2", "3.2.3")) && !("2.1.2" %in% f$wide) && "2.2.3" %in% f$wide,
   "against O-L1 on the same domain: the far end 2.1.2 of the background step is no longer flagged; the near marked end 2.2.3 now is")
dm2 <- dm; dm2$total <- c(50, 20, 4, 0, 0, 0, 0)
ok(identical(kn_d2b_frame_L1b(dm2, rate, 0.1, mult)$wide, c("1.2.2", "3.2.2")), "a pair of two unobserved states is not a step (2.2.3 and 3.2.3 no longer widened)")
m_ref <- mult; m_ref[1] <- 2
fr <- kn_d2b_frame_L1b(dm, rate, 0.1, m_ref)
ok(identical(fr$wide, c("1.2.2", "2.2.2", "2.2.3", "3.2.3")) && isTRUE(fr$reference_marked) && isTRUE(fr$reference_wide) && !("2.1.2" %in% fr$wide) && !("3.2.2" %in% fr$wide) &&
   fr$n_odd_steps == 3L && fr$n_odd_two == 2L,
   "the reference state marked: widened as the marked end of large event steps; its unmarked neighbour 2.1.2 and its equal-multiplier neighbour 3.2.2 are not")
ok(identical(kn_d2b_frame_L1b(dm, rate, 0.4, mult)$wide, "1.2.2") && identical(kn_d2b_frame_L1b(dm, rate, 0.41, mult)$wide, character(0)) &&
   identical(kn_d2b_frame_L1b(dm, rate, NA_real_, mult)$wide, character(0)),
   "a step equal to theta is large (|0.40| at 0.4); above every step or without theta nothing is widened")
f0 <- kn_d2b_frame_L1b(dm, rate, 0.1, rep(1, 7))
ok(identical(f0$wide, character(0)) && f0$n_wide == 0L && f0$n_marked == 0L && f0$n_event_steps == 0L && f0$n_large_unmarked == f0$n_large,
   "no multiplier other than 1 (no driver layer): no event step, nothing widened (the option adds no argument)")
rna <- rate; rna[2] <- NA
ok(identical(kn_d2b_frame_L1b(dm, rna, 0.1, mult)$wide, c("1.2.2", "2.2.3", "3.2.3")), "a state without a true rate makes no step (3.2.2 drops out)")
keep <- lab != "1.2.2"
dm7 <- mkdom(lab[keep], 2L, c(50, 20, 4, 0, 0, 1))
ok(identical(kn_d2b_frame_L1b(dm7, rate[keep], 0.1, mult[keep])$wide, c("2.2.3", "3.2.2", "3.2.3")),
   "a marked karyotype that is not a state of the domain: no step, nothing put in its place")
# the multiplier checks of note 1.1 (a made-up node table)
tn <- list(nodes = data.frame(karyotype = lab[1:5], multiplier = mult[1:5], stringsAsFactors = FALSE))
ends <- 1:7
ok(is.null(err_of(kn_d2b_check_multiplier(dm, mult, tn, ends))) &&
   grepl("differ from the truth object's node table", err_msg(kn_d2b_check_multiplier(dm, replace(mult, 2, 2.0000001), tn, ends))) &&
   grepl("differ from the truth object's node table", err_msg(kn_d2b_check_multiplier(dm, mult, list(nodes = transform(tn$nodes, multiplier = replace(multiplier, 3, NA))), ends))) &&
   grepl("not finite or not above 0", err_msg(kn_d2b_check_multiplier(dm, replace(mult, 7, NA), tn, ends))) &&
   grepl("not finite or not above 0", err_msg(kn_d2b_check_multiplier(dm, replace(mult, 6, 0), tn, ends))) &&
   grepl("not finite or not above 0", err_msg(kn_d2b_check_multiplier(dm, replace(mult, 7, -1), tn, ends))) &&
   is.null(err_of(kn_d2b_check_multiplier(dm, replace(mult, 7, NA), tn, 1:6))) &&
   grepl("no multiplier column", err_msg(kn_d2b_check_multiplier(dm, mult, list(nodes = tn$nodes["karyotype"]), ends))),
   "stops: a multiplier other than the node table's (or another NA pattern), a multiplier at a step end that is NA, 0 or negative, a node table without multipliers; a state off every step is not checked")
ok(is.null(err_of(kn_d2b_check_bounds(f))) &&
   grepl("without the mark", err_msg(kn_d2b_check_bounds(modifyList(f, list(n_wide_marked = 3L))))) &&
   grepl("than n_odd_steps \\+ n_odd_two", err_msg(kn_d2b_check_bounds(modifyList(f, list(n_odd_two = 0L))))) &&
   grepl("than are marked", err_msg(kn_d2b_check_bounds(modifyList(f, list(n_marked = 3L))))),
   "stops (bounds of note 1.4): n_wide_marked != n_wide, n_wide > n_odd_steps + n_odd_two, n_wide > n_marked")
f1e <- list(n_odd_two = 0L, n_wide_down = 0L)
ok(is.null(err_of(kn_d2b_check_one_event(f1e, "chromosome"))) && is.null(err_of(kn_d2b_check_one_event(f1e, "context"))) &&
   grepl("two odd ends", err_msg(kn_d2b_check_one_event(modifyList(f1e, list(n_odd_two = 1L)), "chromosome"))) &&
   grepl("multiplier below 1", err_msg(kn_d2b_check_one_event(modifyList(f1e, list(n_wide_down = 2L)), "context"))) &&
   is.null(err_of(kn_d2b_check_one_event(f, "isolated"))) && grepl("two odd ends", err_msg(kn_d2b_check_one_event(f, "chromosome"))),
   "stops (fix round 1, F9): in chr and ctx no step with two odd ends and no widened state below 1 (one event, D in {1, m}); not checked in iso")
# the mark (note 3, F1)
lv <- function(ctx = integer(0), iso = 0) list(family = "V", drv_ctx = ctx, iso_threshold = iso)
ok(identical(kn_d2b_mark_kind(list(family = "G")), "none") && identical(kn_d2b_mark_kind(list(family = "M")), "none") && identical(kn_d2b_mark_kind(lv(0L)), "chromosome") &&
   identical(kn_d2b_mark_kind(lv(1L)), "context") && identical(kn_d2b_mark_kind(lv(c(1L, 0L))), "chromosome+context") && identical(kn_d2b_mark_kind(lv(iso = 2^31)), "isolated") &&
   identical(kn_d2b_mark_kind(lv(0L, 5)), "chromosome+isolated") && is.na(kn_d2b_mark_kind(lv())) && is.na(kn_d2b_mark_kind(list(family = "V", drv_iso_threshold = 5))),
   "mark_kind from the R object: none off family V; chromosome (drv_ctx 0), context (drv_ctx 1), isolated (iso_threshold > 0), joined by +; the C++ name drv_iso_threshold is not read")
ok(identical(kn_d2b_mark_expected(c("MD-J3P4g-chr-x2", "MD-G0p8-ctx-x1p3", "MD-G0p8-iso-x2", "MG-J3-P4-g", "N-flat", "G-w0p8")), c("chromosome", "context", "isolated", NA, NA, NA)),
   "mark_expected from km_group_of: chr, ctx, iso; NA elsewhere")
o_err <- function(cid, land) err_msg(kn_d2b_oracle("O-L1b", toy_counts, 11, 1e-4, NULL, land, "abm_karst", 1e-4, cid))
ok(grepl("not defined for condition MG-J3-P4-g", o_err("MG-J3-P4-g", lv(0L))) && grepl("not defined for condition N-flat", o_err("N-flat", list(family = "G"))) &&
   grepl("mark mismatch.*'chromosome'.*expects 'context'", o_err("MD-J3P4g-ctx-x2", lv(0L))) && grepl("mark mismatch.*'none'", o_err("MD-J3P4g-iso-x2", list(family = "G"))) &&
   grepl("none of the three kinds", o_err("MD-J3P4g-chr-x2", lv())) && grepl("O-L1b variant", err_msg(kn_d2b_oracle("O-L1", toy_counts, 11, 1e-4, NULL, lv(0L), "abm_karst", 1e-4, "MD-J3P4g-chr-x2"))),
   "stops of the plug-in's frame (before any domain is built): a condition outside chr, ctx, iso; a mark other than the condition's; a V landscape without a mark; a D2 variant name")
}

# ---- the dry-run data sets of RUN-2: copied from R/tests/test_kn_d2.R (lines 369-414, sha256 of that file below in log/D2b.md), not edited ----
if (any(3:6 %in% sections)) {
cond <- utils::read.delim(file.path(study, "design", "tables", "conditions.tsv"), stringsAsFactors = FALSE)
ls_d <- kn_build_landscape(cond[cond$condition_id == "MD-J3P4g-chr-x2", ], 160001L, cond)
K0 <- matrix(2L, 1, 22); founder <- paste(rep(2, 22), collapse = ".")
nb_all <- kn_run2_stt_format_karyotypes(kn_run2_stt_one_step_neighbours(K0, 1, 8))
ls_g <- kn_build_landscape(cond[cond$condition_id == "G-w0p8", ], 160003L, cond)
set.seed(20261212)
mk_pop <- function(gen, cid, S, rate, landscape) {
  nb <- sample(nb_all, 6)
  snaps <- stats::setNames(lapply(c(0, 30, 41, 56, 100), function(d) { x <- c(5e4 - d * 300, round(stats::runif(6, 10, 50 + 40 * d))); stats::setNames(x, c(founder, nb)) }),
                           c("0", "30", "41", "56", "100"))
  pid <- kt_population_id(gen, kt_landscape_id(cid, S), rate)
  list(row = data.frame(population_id = pid, generator = gen, beta = KR2$beta_levels[[rate]], stringsAsFactors = FALSE), landscape = landscape, snapshots = snaps,
       digests = "synthetic")
}
mk_ds <- function(pop, design, days, depth) {
  cols <- lapply(days, function(d) { s <- pop$snapshots[[as.character(d)]]; x <- stats::rmultinom(1, depth, s / sum(s))[, 1]; x[x > 0] })
  labs <- unique(unlist(lapply(cols, names)))
  m <- vapply(cols, function(x) { o <- stats::setNames(numeric(length(labs)), labs); o[names(x)] <- x; o }, numeric(length(labs)))
  m <- matrix(m, nrow = length(labs), dimnames = list(labs, as.character(days - days[1])))
  list(dataset_id = kt_dataset_id(pop$row$population_id, design), counts = m, days = days, days_rel = days - days[1], depth = depth,
       targets = list(`100` = list(d3 = pop$snapshots[["100"]])), scored_fit = TRUE, scored_forecast = c(`100` = TRUE), first_invalid_day = NA_real_,
       cutoff_day = max(days), t0 = days[1], status = data.frame(day = days, status = "ok"))
}
ls_m <- kn_build_landscape(cond[cond$condition_id == "MG-J3-P4-g", ], 160002L, cond)
P <- list(mk_pop("abm_karst", "MD-J3P4g-chr-x2", 160001L, "r1", ls_d), mk_pop("abm_karst", "MG-J3-P4-g", 160002L, "lit2", ls_m), mk_pop("abm_alfak", "G-w0p8", 160003L, "lit1", ls_g))
D <- list(mk_ds(P[[1]], "T2-i1-d2", c(30, 41), 220), mk_ds(P[[2]], "T2-i2-d2", c(30, 56), 220), mk_ds(P[[3]], "S4-d2", c(0, 30, 56, 100), 220))
dsr <- data.frame(dataset_id = vapply(D, `[[`, "", "dataset_id"), population_id = vapply(P, function(p) p$row$population_id, ""),
                  base_seed = c(160001L, 160002L, 160003L), condition_id = c("MD-J3P4g-chr-x2", "MG-J3-P4-g", "G-w0p8"), set = c("M-D", "M-G patchy", "M-G controls"),
                  rate_id = c("r1", "lit2", "lit1"), generator = c("abm_karst", "abm_karst", "abm_alfak"), design_id = c("T2-i1-d2", "T2-i2-d2", "S4-d2"),
                  split = "development", cutoff_day = c(41, 56, 100), n_tp = c(2L, 2L, 4L), stringsAsFactors = FALSE)
# a fourth data set (after the three, so that their draws stay those of the dry run): population 1 at a depth of 4 cells.
# No karyotype reaches the 10 cells of minobs: the fit has no alfak-format map (RECORD_SPEC 10; D3 F1)
P[[4]] <- P[[1]]
D[[4]] <- mk_ds(P[[1]], "T2-i1-d1", c(30, 41), 4)
dsr <- rbind(dsr, data.frame(dataset_id = D[[4]]$dataset_id, population_id = P[[1]]$row$population_id, base_seed = 160001L, condition_id = "MD-J3P4g-chr-x2", set = "M-D",
                             rate_id = "r1", generator = "abm_karst", design_id = "T2-i1-d1", split = "development", cutoff_day = 41, n_tp = 2L, stringsAsFactors = FALSE))
dsr$beta_own <- KR2$beta_levels[dsr$rate_id]
truth_of <- function(i) kn_run2_truth_object(D[[i]], P[[i]], dsr[i, ])
T1 <- truth_of(1L); T2 <- truth_of(2L)
times_of <- function(i) as.numeric(colnames(D[[i]]$counts))
oracle_of <- function(i, variant, truth = if (i == 1L) T1 else T2) {
  first_day <- format(D[[i]]$days[1L], scientific = FALSE, trim = TRUE)
  kn_d2_oracle(variant, D[[i]]$counts, diff(times_of(i)), dsr$beta_own[i], truth, P[[i]]$landscape, dsr$generator[i], dsr$beta_own[i], P[[i]]$snapshots[[first_day]])
}
}
# two more synthetic data sets (after the four, so that their draws stay those of the dry run): the same founder and
# made-up counts on the context-event and the isolated-karyotype landscapes of the calibration base seed 160001
if (any(3:6 %in% sections)) {
ls_c <- kn_build_landscape(cond[cond$condition_id == "MD-J3P4g-ctx-x2", ], 160001L, cond)
ls_i <- kn_build_landscape(cond[cond$condition_id == "MD-J3P4g-iso-x2", ], 160001L, cond)
P[[5]] <- mk_pop("abm_karst", "MD-J3P4g-ctx-x2", 160001L, "lit1", ls_c); D[[5]] <- mk_ds(P[[5]], "T2-i1-d2", c(30, 41), 220)
P[[6]] <- mk_pop("abm_alfak", "MD-J3P4g-iso-x2", 160001L, "lit3", ls_i); D[[6]] <- mk_ds(P[[6]], "T2-i2-d2", c(30, 56), 220)
dsr <- rbind(dsr, data.frame(dataset_id = c(D[[5]]$dataset_id, D[[6]]$dataset_id), population_id = c(P[[5]]$row$population_id, P[[6]]$row$population_id),
                             base_seed = 160001L, condition_id = c("MD-J3P4g-ctx-x2", "MD-J3P4g-iso-x2"), set = "M-D", rate_id = c("lit1", "lit3"),
                             generator = c("abm_karst", "abm_alfak"), design_id = c("T2-i1-d2", "T2-i2-d2"), split = "development", cutoff_day = c(41, 56), n_tp = 2L,
                             beta_own = KR2$beta_levels[c("lit1", "lit3")], stringsAsFactors = FALSE))
rownames(dsr) <- NULL
TT <- list(T1, T2, NULL, NULL, truth_of(5L), truth_of(6L))
l1b_of <- function(i, variant = "O-L1b", truth = TT[[i]], condition = dsr$condition_id[i]) {
  first_day <- format(D[[i]]$days[1L], scientific = FALSE, trim = TRUE)
  kn_d2b_oracle(variant, D[[i]]$counts, diff(times_of(i)), dsr$beta_own[i], truth, P[[i]]$landscape, dsr$generator[i], dsr$beta_own[i], condition, P[[i]]$snapshots[[first_day]])
}
}

if (3L %in% sections) {
cat("== 3. the mark on real development landscape objects; the dry-run data sets against a slow recomputation ==\n")
lt <- kn_dev_rows(utils::read.delim(file.path(study, "design", "tables", "landscapes.tsv"), stringsAsFactors = FALSE))
for (g in c("chr", "ctx", "iso")) {
  y <- lt[km_group_of(lt$condition_id) %in% g, , drop = FALSE]
  y <- y[order(y$landscape_id, method = "radix"), , drop = FALSE][1L, ]
  crow <- cond[cond$condition_id == y$condition_id, ]
  land <- kn_build_landscape(crow, y$base_seed, cond)
  K1 <- rbind(founder_k, kn_run2_stt_one_step_neighbours(matrix(founder_k, 1), 1, 8)); storage.mode(K1) <- "integer"
  m1 <- as.numeric(rv_landscape_parts(land, K1, 0L)$multiplier)
  eff <- as.numeric(crow$effect)
  ok(identical(y$split, "development") && identical(kn_d2b_mark_kind(land), kn_d2b_mark_expected(y$condition_id)) && identical(kn_d2b_mark_kind(land), unname(KD2B$mark_of_group[g])) &&
     identical(crow$drv_kind, unname(KD2B$mark_of_group[g])) && all(m1 %in% c(1, eff, 1 / eff)),
     sprintf("%s: development landscape %s (taken through kn_dev_rows, built by kn_build_landscape): mark_kind '%s' = mark_expected = drv_kind; multipliers of the founder and its %d neighbours in {1, %s%s}",
             g, y$landscape_id, kn_d2b_mark_kind(land), nrow(K1) - 1L, format(eff), if (g == "iso") paste0(", 1/", format(eff)) else ""))
}
# the frame on the dry-run data sets against a slow recomputation (every pair of states by a double loop)
slow_l1b <- function(i) {
  o <- l1b_of(i); dom <- o$domain; land <- P[[i]]$landscape; gen <- dsr$generator[i]
  K <- dom$karyotypes; n <- nrow(K)
  f <- rv_fitness(land, K, rv_grf_style(gen))
  r <- ifelse(is.finite(f) & f > 0 & kn_run2_viable(K, land, gen), log(1 + 0.1 * f * (if (gen == "abm_alfak") 1 - dsr$beta_own[i] else 1)) / 0.1, NA_real_)
  m <- as.numeric(rv_landscape_parts(land, K, rv_grf_style(gen))$multiplier)
  obs <- dom$total > 0; th <- TT[[i]]$summary$theta
  wide <- integer(0); n_odd <- 0L; n_two <- 0L; n_large <- 0L
  for (a in seq_len(n - 1L)) for (b in (a + 1L):n) {
    if (sum(abs(K[a, ] - K[b, ])) != 1L || !(obs[a] || obs[b]) || !is.finite(r[a] - r[b])) next
    if (abs(r[a] - r[b]) < th) next
    n_large <- n_large + 1L
    if (m[a] == m[b]) next
    n_odd <- n_odd + 1L; n_two <- n_two + (m[a] != 1 && m[b] != 1)
    if (m[a] != 1) wide <- c(wide, a)
    if (m[b] != 1) wide <- c(wide, b)
  }
  list(o = o, wide = sort(dom$labels[unique(wide)], method = "radix"), n_odd = n_odd, n_two = n_two, n_large = n_large, n_marked = sum(m != 1), mult = m)
}
for (i in c(1L, 5L, 6L)) {
  s <- slow_l1b(i); x <- s$o$info$`O-L1b`
  ok(identical(x$wide, s$wide) && x$n_odd_steps == s$n_odd && x$n_odd_two == s$n_two && x$n_large == s$n_large && x$n_marked == s$n_marked && identical(s$o$multiplier, s$mult) &&
     identical(x$mark_kind, kn_d2b_mark_expected(dsr$condition_id[i])) && identical(x$mark_expected, x$mark_kind) && identical(x$acts, x$n_wide > 0L) && identical(x$wide_sd, 1) &&
     all(l1b_fields %in% names(x)) && identical(s$o$args$residual_wide, if (x$n_wide > 0L) x$wide else NULL) && identical(names(s$o$info$options), KD2B$options) &&
     identical(s$o$info$acts, c(`O-L1b` = x$n_wide > 0L)),
     sprintf("data set %d (%s, %d states): the frame equals a slow double loop over all pairs (%d large steps, %d odd, %d with two odd ends; %d marked states; %d widened, acts %s)",
             i, dsr$condition_id[i], length(s$o$domain$labels), s$n_large, s$n_odd, s$n_two, s$n_marked, x$n_wide, x$n_wide > 0L))
}
o1 <- l1b_of(1L, "O-L1b+B7b"); od <- oracle_of(1L, "O-L1+B7b")
ok(identical(o1$frame_sha256[["B7b"]], od$frame_sha256[["B7b"]]) && identical(o1$args$initial_prior_override, od$args$initial_prior_override) &&
   identical(o1$info$B7b, od$info$B7b) && identical(o1$info$domain, od$info$domain) && identical(o1$rate, od$rate) && identical(o1$domain, od$domain) &&
   identical(o1$info$`O-L1b`$wide, l1b_of(1L)$info$`O-L1b`$wide) && identical(names(o1$info$acts), c("O-L1b", "B7b")),
   "O-L1b+B7b: the B7b frame, domain and rates are D2's (same hash); the same O-L1b list as O-L1b alone")
x1 <- o1$info$`O-L1b`; l1 <- od$info$`O-L1`
ok(x1$n_wide >= 1L && l1$n_wide_driver >= 1L && x1$n_wide_marked == x1$n_wide && l1$n_large == x1$n_large && l1$n_steps == x1$n_steps,
   sprintf("data set 1 (chr): O-L1b widens %d marked states; O-L1 flagged %d states, %d of them marked (same %d steps, %d large)", x1$n_wide, l1$n_wide, l1$n_wide_driver, x1$n_steps, x1$n_large))
ok(grepl("not defined for condition MG-J3-P4-g", err_msg(l1b_of(2L))) && grepl("mark mismatch", err_msg(l1b_of(1L, condition = "MD-J3P4g-ctx-x2"))) &&
   grepl("mark mismatch", err_msg(l1b_of(5L, condition = "MD-J3P4g-chr-x2"))) && grepl("mark mismatch", err_msg(l1b_of(6L, condition = "MD-J3P4g-ctx-x2"))),
   "the patchy data set 2: O-L1b not defined (a defect stop); a chr, ctx or iso landscape under another group's condition: mark mismatch")
Tbad <- T1; j <- match(o1$domain$labels[o1$domain$n_major + 1L], Tbad$nodes$karyotype)
if (!is.na(j)) Tbad$nodes$multiplier[j] <- Tbad$nodes$multiplier[j] * 1.5
ok(!is.na(j) && grepl("multipliers of the domain states differ", err_msg(l1b_of(1L, truth = Tbad))),
   "a node table whose multiplier differs from the landscape's at a domain state: defect stop")
}

if (any(4:6 %in% sections)) {
row_of <- function(i, v, arm = "oracle") kn_run2_rows(dsr[i, ], "fit", "D2b", "karst", arm, v)
ctx_of <- function(i) list(tmp = tempfile("d2b_"), memory_tier = "", log = function(m) NULL, dataset_full = function() D[[i]], read_population = function() P[[i]])
strip_fit <- function(f) { f$diagnostics$seconds <- NULL; f }
}

if (4L %in% sections) {
cat("== 4. fits in this process: (e), options off = base, a non-acting fit has the default fit's mode ==\n")
for (i in c(1L, 6L)) {
  t0 <- proc.time()[["elapsed"]]
  e <- kn_d2b_id_direct_one(row_of(i, "O-L1"), D[[i]], ctx_of(i))
  ok(nrow(e) == 7L && all(e$same), sprintf("(e) data set %d (%s): O-L1b with its list L = a direct fit_sparse_joint(residual_wide = L, residual_wide_sd = 1) and as_alfak, bit for bit (fit object, map); O-L1b+B7b = D2's fit call with L and D2's B7b frame (%s; %.0f s)",
                                           i, dsr$condition_id[i], paste(e$note[e$note != ""][1:2], collapse = "; "), proc.time()[["elapsed"]] - t0))
  if (!all(e$same)) print(e)
}
# options off = base: O-L1b with nothing to act on (theta above every step) adds no argument; its fit is the default call of
# the oracle build, and that equals E2's call on the base build (child process), as stage 2's identity holds
T1inf <- T1; T1inf$summary$theta <- Inf
b0 <- l1b_of(1L, truth = T1inf)
ok(length(b0$args) == 0L && identical(b0$info$`O-L1b`$acts, FALSE) && identical(b0$info$acts, c(`O-L1b` = FALSE)) && b0$info$`O-L1b`$n_large == 0L && length(b0$frame_sha256) == 0L,
   "O-L1b with nothing to act on: no argument, acts FALSE, no frame hash")
in0 <- kn_d2b_id_input(kn_d2b_id_as_variant(row_of(1L, "O-L1"), "O-L1b"), D[[1]])
if (have_base) {
  ifile <- file.path(tmp_out, "d2b_off_input.rds"); bfile <- file.path(tmp_out, "d2b_off_base.rds")
  saveRDS(list(in0), ifile)
  code <- paste(
    "a <- commandArgs(TRUE); Sys.setenv(KN_STUDY = a[3]); library(digest)",
    "for (f in c('kn_run2_lib.R', 'kn_run2_truth_lib.R', 'kn_e2_lib.R', 'kn_e2_fit.R')) source(file.path(a[3], 'R', f))",
    "x <- readRDS(a[1])",
    "out <- lapply(x, function(i) { r <- suppressWarnings(kn_e2_run_karst(i, NULL)); r$state$fit$diagnostics$seconds <- NULL; r$extra$build <- NULL; r })",
    "saveRDS(list(out = out, build = utils::packageDescription('karst')$KnD2Build), a[2])", sep = "; ")
  o <- system2("Rscript", c("--vanilla", "-e", shQuote(code), ifile, bfile, study), env = paste0("R_LIBS=", lib_base), stdout = TRUE, stderr = TRUE)
  bv <- if (file.exists(bfile)) readRDS(bfile) else NULL
  mine <- suppressWarnings(kn_d2_run_karst(in0, b0$args))
  mine$state$fit$diagnostics$seconds <- NULL; mine$extra$build <- NULL; mine$rebuild_gradient <- NULL
  theirs <- if (is.null(bv)) NULL else bv$out[[1]]
  ok(!is.null(bv) && identical(bv$build, "base") && identical(mine$state$fit, theirs$state$fit) && identical(mine$map, theirs$map) && identical(mine$extra, theirs$extra) &&
     identical(mine$domain, theirs$domain),
     paste0("options off = base: the non-acting O-L1b fit (oracle build, no argument) is identical() to E2's call on the base build (fit object, map, extra)",
            if (is.null(bv)) paste0(": ", paste(utils::tail(o, 3), collapse = " | ")) else ""))
} else skip("options off = base (no base library)")
# note 5.2 (F9): a non-acting O-L1b fit has the mode of the default fit of its data set (the seed feeds only as_alfak's draws).
# The plug-in's own run with theta above every step (the truth object's theta replaced in a copy of the function's scope).
run_inf <- kn_d2b_run; env_inf <- new.env(parent = environment(kn_d2b_run))
env_inf$kn_run2_truth_object <- function(...) { t <- kn_run2_truth_object(...); t$summary$theta <- Inf; t }
environment(run_inf) <- env_inf
r_na <- suppressWarnings(run_inf(in0, ctx_of(1L)))
key_d <- kn_run2_fit_seed_key(dsr$dataset_id[1], "karst", "default")
r_def <- suppressWarnings(kn_e2_run_karst(list(train = in0$train, beta = in0$beta, seed = kn_run2_seed(key_d), seed_key = key_d), NULL))
nodes1 <- sort(T1$nodes$karyotype)
ok(identical(r_na$status, "ok") && identical(r_na$extra$oracle$acts, c(`O-L1b` = FALSE)) && is.null(r_na$extra$oracle_arguments) &&
   identical(kn_e2_predict_karst(r_na$state, nodes1), kn_e2_predict_karst(r_def$state, nodes1)) && identical(r_na$domain, r_def$domain) &&
   identical(r_na$convergence, r_def$convergence) && identical(strip_fit(r_na$state$fit), strip_fit(r_def$state$fit)) && !identical(r_na$map, r_def$map),
   "note 5.2: the plug-in's non-acting O-L1b fit has the default fit's prediction on the node table, domain, convergence and whole fit object (other seed: only the map's draws differ)")
}

if (any(5:6 %in% sections)) {
tdir <- file.path(tmp_out, "tables"); dir.create(tdir, showWarnings = FALSE)
wr_rec <- function(f) writeLines(c("item\tvalue", "status\tsynthetic"), paste0(f, ".run.tsv"))
for (i in c(1L, 2L, 5L, 6L)) {
  g <- P[[i]]$row$generator
  pf <- file.path(tmp_out, "populations", g, paste0(P[[i]]$row$population_id, ".rds")); dir.create(dirname(pf), recursive = TRUE, showWarnings = FALSE); saveRDS(P[[i]], pf); wr_rec(pf)
  df <- file.path(tmp_out, "datasets", g, paste0(D[[i]]$dataset_id, ".rds")); dir.create(dirname(df), recursive = TRUE, showWarnings = FALSE); saveRDS(D[[i]], df); wr_rec(df)
}
R_ <- function(i, v) kn_run2_rows(dsr[i, ], "fit", "D4", "karst", "oracle", v)
fit_tab <- kn_run2_finish(list(R_(1L, "O-L1"), R_(1L, "B7b"), R_(2L, "O-L1"), R_(2L, "B7b"), R_(1L, "O-L1b"), R_(1L, "O-L1b+B7b"), R_(2L, "O-L1b"), R_(1L, "default")))
truth_tab <- kn_run2_table_truth(dsr[c(1L, 2L), ])
kn_run2_write_tsv(fit_tab, file.path(tdir, "d2b_fit.tsv")); kn_run2_write_tsv(truth_tab, file.path(tdir, "d2b_truth.tsv"))
node_root <- file.path(tmp_out, "run2", "truths", "truth")
root_a <- file.path(tmp_out, "run2_d2"); root_b <- file.path(tmp_out, "run2_d2b")
# job = TRUE: the child runs as the identity job does (KN_D2B_IDENTITY_JOB=1); the Mac has no log/gate_d2b_identity.txt
child <- function(script, args, kind = "fit", method = "karst", plugins = "R/kn_d2b_plugins.R", out_root = NULL, env = character(0), libs = lib_oracle, job = TRUE) {
  e <- c(paste0("KN_STUDY=", study), paste0("KN_OUT=", tmp_out), paste0("RVSIM_LIB=", rvsim_v4), paste0("KN_RUN2_PLUGINS=", plugins), paste0("KN_RUN2_KIND=", kind),
         paste0("KN_RUN2_METHOD=", method), paste0("R_LIBS=", libs), paste0("KN_RUN2_NODES=", node_root), "KN_RUN2_REQUIRE_NODES=1",
         if (job) "KN_D2B_IDENTITY_JOB=1" else "KN_D2B_IDENTITY_JOB=", if (!is.null(out_root)) paste0("KN_RUN2_OUT=", out_root), env)
  t0 <- proc.time()[["elapsed"]]
  o <- suppressWarnings(system2("Rscript", c(file.path(study, "R", script), args), stdout = TRUE, stderr = TRUE, env = e))
  list(status = if (is.null(attr(o, "status"))) 0L else attr(o, "status"), out = o, seconds = proc.time()[["elapsed"]] - t0)
}
tk <- function(id) fit_tab$task[fit_tab$row_id == id]
rec_of <- function(root, id) { f <- kn_run2_out_file(root, fit_tab[fit_tab$row_id == id, ]); if (file.exists(f)) readRDS(f) else NULL }
}

if (5L %in% sections) {
cat("== 5. the plug-in through the runner (child processes) ==\n")
for (i in seq_len(nrow(truth_tab))) { r <- child("kn_run2_truth.R", c(file.path(tdir, "d2b_truth.tsv"), truth_tab$task[i]), kind = "truth", method = "none"); ok(r$status == 0L, sprintf("truth object of data set %s: exit 0", truth_tab$dataset_id[i])) }
# O-L1 and B7b: D2's plug-in file (stage 2) and the O-L1b plug-in file give the same records
ids_d2 <- fit_tab$row_id[fit_tab$variant %in% c("O-L1", "B7b")]
for (id in ids_d2) {
  ra <- child("kn_run2_task.R", c(file.path(tdir, "d2b_fit.tsv"), tk(id)), plugins = "R/kn_d2_plugins.R", out_root = root_a)
  rb <- child("kn_run2_task.R", c(file.path(tdir, "d2b_fit.tsv"), tk(id)), plugins = "R/kn_d2b_plugins.R", out_root = root_b)
  a <- rec_of(root_a, id); b <- rec_of(root_b, id)
  same <- !is.null(a) && !is.null(b) && identical(a$status, "ok") && all(vapply(c("status", "map", "prediction", "domain", "convergence", "extra", "seed", "seed_key", "beta_given", "library_hash"),
                                                                                function(k) identical(a[[k]], b[[k]]), NA))
  ok(ra$status == 0L && rb$status == 0L && same && !identical(a$method_hash, b$method_hash),
     sprintf("%s: the record under D2's plug-in file and under the O-L1b plug-in file is the same (map, prediction, domain, convergence, all of extra, seed; %.0f s + %.0f s)", id, ra$seconds, rb$seconds))
}
# the default fit of data set 1 (item d of the identity): E2's plug-in on the base build (as stage 2) into root A, on the oracle build into root B
id_def <- kn_run2_fit_id_for(dsr$dataset_id[1], "karst", "oracle", "default", dsr$rate_id[1])
rda <- child("kn_run2_task.R", c(file.path(tdir, "d2b_fit.tsv"), tk(id_def)), plugins = "R/kn_e2_plugins.R", out_root = root_a, libs = lib_base, job = FALSE)
rdb <- child("kn_run2_task.R", c(file.path(tdir, "d2b_fit.tsv"), tk(id_def)), plugins = "R/kn_e2_plugins.R", out_root = root_b, libs = lib_oracle, job = FALSE)
da <- rec_of(root_a, id_def); db <- rec_of(root_b, id_def)
ok(rda$status == 0L && rdb$status == 0L && !is.null(da) && !is.null(db) && identical(da$map, db$map) && identical(da$prediction, db$prediction) &&
   !identical(da$library_hash, db$library_hash) && identical(db$library_hash, kn_d2_library_hash_e2(file.path(lib_oracle, "karst"))),
   "the default fit of data set 1 by E2's plug-in: base build and oracle build give the same map and prediction; the library hashes differ (the base's, the oracle's)")
# the O-L1b identity gate in the runner path (ruling 1): without KN_D2B_IDENTITY_JOB and without a PASS gate the task refuses
id1 <- kn_run2_fit_id_for(dsr$dataset_id[1], "karst", "oracle", "O-L1b", dsr$rate_id[1])
root_r <- file.path(tmp_out, "run2_refused")
rr <- child("kn_run2_task.R", c(file.path(tdir, "d2b_fit.tsv"), tk(id1)), out_root = root_r, job = FALSE)
ok(rr$status == 1L && is.null(rec_of(root_r, id1)) && any(grepl("without a passed O-L1b identity check", rr$out)),
   "an O-L1b task outside the identity job with no log/gate_d2b_identity.txt: exit 1, no record, the message names the gate")
spec4 <- c("dataset_id", "population_id", "base_seed", "base_id", "condition_id", "set", "rate_id", "rate_level", "generator", "design_id", "split", "cutoff_day", "n_tp",
           "fit_id", "row_id", "method", "variant", "arm", "arms_served", "plugin", "beta_given", "status", "message", "convergence", "minobs", "minobs_source", "map", "domain",
           "prediction", "prediction_on", "extra", "state", "seed", "seed_key", "scored_fit", "seconds", "peak_memory", "memory_tier", "code_hash", "runner_hash", "method_hash",
           "library_hash", "node", "truth_read", "warnings", "record_spec", "runner_version", "map_status", "no_map_reason")
spec11 <- c("patch_sha256", "build_sha256", "oracle", "oracle_arguments", "oracle_frame_sha256", "rebuild_gradient", "identity_gate", "patch_order_sha256", "patches", "d2_build",
            "d2_version", "d2b_version", "record_spec", "scales", "history", "option_diagnostics")
idn <- kn_d2_identity(study)
l1b_rec <- list()
for (v in c("O-L1b", "O-L1b+B7b")) {
  id <- kn_run2_fit_id_for(dsr$dataset_id[1], "karst", "oracle", v, dsr$rate_id[1])
  r <- child("kn_run2_task.R", c(file.path(tdir, "d2b_fit.tsv"), tk(id)), out_root = root_b)
  f <- rec_of(root_b, id); l1b_rec[[v]] <- f
  ok(r$status == 0L && !is.null(f) && identical(f$status, "ok"), sprintf("%s on data set 1 through the runner: exit 0, status ok (%.0f s)", v, r$seconds))
  if (is.null(f) || !identical(f$status, "ok")) { cat(utils::tail(r$out, 5), sep = "\n"); next }
  ex <- f$extra; x <- ex$oracle$`O-L1b`; on <- kn_d2b_options(v)
  ok(all(spec4 %in% names(f)) && all(spec11 %in% names(ex)) && all(l1b_fields %in% names(x)) && f$variant == v && f$arm == "both" && grepl(paste0("__", kn_run2_vtag(v), "$"), f$fit_id) &&
     f$seed == kn_run2_seed(kn_run2_fit_seed_key(dsr$dataset_id[1], "karst", v)) && isTRUE(f$truth_read) && is.null(f$state) && f$beta_given == dsr$beta_own[1],
     sprintf("  %s: every field of RECORD_SPEC 4, of section 11 (but O-L1) and of section 13; id tag %s, seed of the variant's key, arm both (r1)", v, kn_run2_vtag(v)))
  ok(identical(ex$patch_sha256, kn_d2b_patch_sha256(v, idn)) && identical(ex$build_sha256, idn$build_sha256) && identical(f$library_hash, idn$build_sha256) &&
     identical(ex$identity_gate$verdict, "PASS") && identical(ex$d2b_version, KD2B$version) && identical(ex$record_spec, KD2B$record_spec) && grepl("10-13", ex$record_spec) && identical(ex$oracle$options, on) &&
     identical(names(ex$oracle$acts), names(on)[on]) && (if (on[["B7b"]]) identical(ex$frame_sha256, unname(l1b_of(1L, v)$frame_sha256[["B7b"]])) else is.null(ex$frame_sha256)),
     sprintf("  %s: patch_sha256 names O-L1's patch, build_sha256 = the library hash = the gate's; options and acts named as note 3%s", v, if (on[["B7b"]]) "; frame_sha256 of the B7b frame" else ""))
  want <- l1b_of(1L, v)
  ok(identical(x$wide, want$info$`O-L1b`$wide) && identical(x[setdiff(l1b_fields, "acts")], want$info$`O-L1b`[setdiff(l1b_fields, "acts")]) && isTRUE(x$acts) &&
     identical(ex$oracle_arguments, names(want$args)) && identical(ex$oracle_frame_sha256, want$frame_sha256) &&
     identical(unname(ex$option_diagnostics$residual_wide), c(length(x$wide), length(x$wide))) && ex$rebuild_gradient < 1e-5 && identical(f$map_status, "ok") &&
     identical(f$prediction_on, "nodes") && is.null(err_of(km_check_prediction(f$prediction))),
     sprintf("  %s: the record's O-L1b fields are the frame builder's (%d widened, mark %s), the package widened them (option diagnostics), prediction on the nodes", v, x$n_wide, x$mark_kind))
}
if (length(l1b_rec) == 2L && !is.null(l1b_rec[[1]]) && !is.null(l1b_rec[[2]])) {
  a <- l1b_rec[[1]]$extra; b <- l1b_rec[[2]]$extra
  ok(identical(a$oracle$`O-L1b`$wide, b$oracle$`O-L1b`$wide) && identical(a$oracle$`O-L1b`$acts, b$oracle$`O-L1b`$acts) &&
     identical(a$oracle_frame_sha256[["O-L1b"]], b$oracle_frame_sha256[["O-L1b"]]) && !identical(l1b_rec[[1]]$prediction, l1b_rec[[2]]$prediction),
     "O-L1b and O-L1b+B7b of one data set: the same list, acts and frame hash (note 4.2); different fits")
}
id2 <- kn_run2_fit_id_for(dsr$dataset_id[2], "karst", "oracle", "O-L1b", dsr$rate_id[2])
r2 <- child("kn_run2_task.R", c(file.path(tdir, "d2b_fit.tsv"), tk(id2)), out_root = root_b)
ok(r2$status == 1L && is.null(rec_of(root_b, id2)) && any(grepl("not defined for condition MG-J3-P4-g", r2$out)),
   "O-L1b on the patchy data set: a defect (exit 1), no record, the message names the condition")
}

if (6L %in% sections) {
cat("== 6. the identity script: compare, sample, direct (child processes) ==\n")
idsc <- function(args, extra_env = character(0)) child("kn_d2b_identity.R", args, env = extra_env)
cmp_tab <- fit_tab[fit_tab$variant %in% c("O-L1", "B7b"), ]; cmp_tab$task <- seq_len(nrow(cmp_tab))
kn_run2_write_tsv(cmp_tab, file.path(tdir, "d2b_cmp.tsv"))
c1 <- idsc(c("compare", file.path(tdir, "d2b_cmp.tsv"), root_b, "--old", root_a, "--out", file.path(tmp_out, "cmp_ab.tsv")))
ok(c1$status == 0L && any(grepl("^D2B IDENTITY PASS: ", c1$out)) && any(grepl("^SAME .* \\| \\(a\\) build_sha256 = gate", c1$out)) && !any(grepl("^DIFF", c1$out)),
   sprintf("compare: the 4 records of section 5 under the two plug-in files: exit 0, D2B IDENTITY PASS, item (a) holds (%s)", utils::tail(c1$out, 1)))
root_c <- file.path(tmp_out, "run2_perturbed")
for (id in cmp_tab$row_id) { fb <- kn_run2_out_file(root_b, cmp_tab[cmp_tab$row_id == id, ]); fc <- kn_run2_out_file(root_c, cmp_tab[cmp_tab$row_id == id, ])
  dir.create(dirname(fc), recursive = TRUE, showWarnings = FALSE); file.copy(fb, fc, overwrite = TRUE) }
idp <- cmp_tab$row_id[1L]; fp <- kn_run2_out_file(root_c, cmp_tab[1L, ]); xp <- readRDS(fp)
xp$map$mean[1L] <- xp$map$mean[1L] * (1 + .Machine$double.eps); saveRDS(xp, fp)
c2 <- idsc(c("compare", file.path(tdir, "d2b_cmp.tsv"), root_c, "--old", root_a, "--out", file.path(tmp_out, "cmp_ac.tsv")))
ok(c2$status == 1L && any(grepl("^D2B IDENTITY FAIL: ", c2$out)) && any(grepl(paste0("^DIFF ", idp, " \\| map( |$)"), c2$out)) && sum(grepl("^DIFF", c2$out)) == 1L,
   "compare: one map value changed by one unit in the last place: exit 1, D2B IDENTITY FAIL, the one DIFF line names the record and `map`")
# item (d), fix round 1 F1: the default row, stage-2 record by the base build (root A), rerun on the oracle build (root B)
cmp_d <- fit_tab[fit_tab$variant == "default", ]; cmp_d$task <- seq_len(nrow(cmp_d))
kn_run2_write_tsv(cmp_d, file.path(tdir, "d2b_cmp_d.tsv"))
e2_oracle <- kn_d2_library_hash_e2(file.path(lib_oracle, "karst"))
c5 <- idsc(c("compare", file.path(tdir, "d2b_cmp_d.tsv"), root_b, "--old", root_a, "--expect-library-e2", e2_oracle, "--out", file.path(tmp_out, "cmp_d.tsv")))
c6 <- idsc(c("compare", file.path(tdir, "d2b_cmp_d.tsv"), root_b, "--old", root_a, "--out", file.path(tmp_out, "cmp_d0.tsv")))
c7 <- idsc(c("compare", file.path(tdir, "d2b_cmp_d.tsv"), root_a, "--old", root_a, "--expect-library-e2", e2_oracle, "--out", file.path(tmp_out, "cmp_d1.tsv")))
ok(c5$status == 0L && any(grepl("^D2B IDENTITY PASS", c5$out)) && any(grepl("^SAME .*\\(d\\) library_hash", c5$out)) &&
   c6$status == 1L && any(grepl("^DIFF .*\\(d\\) library_hash", c6$out)) && c7$status == 1L && any(grepl("^DIFF .*\\(d\\) library_hash", c7$out)),
   "compare, item (d) (F1): the rerun default record must carry the E2 hash of lib_d2_oracle and the stage-2 one the gate's reference_library_hash_e2: PASS; without --expect-library-e2, or a rerun on the base build, FAIL")
# sample: a stage-2 folder made of the dry-run rows, with records under root A for data sets 1 and 2 (O-L1, B7b) only
s2 <- file.path(tmp_out, "stage2_fake", "tables"); dir.create(s2, recursive = TRUE, showWarnings = FALSE)
d4t <- kn_run2_table_fit_d4(dsr[c(1L, 2L, 5L, 6L), ], km_group_of); blt <- kn_run2_table_fit_baseline(dsr[c(1L, 2L, 5L, 6L), ])
kn_run2_write_tsv(d4t, file.path(s2, "tasks_run2_fit_d4.tsv")); kn_run2_write_tsv(blt, file.path(s2, "tasks_run2_fit_baseline.tsv"))
sdir <- file.path(tmp_out, "d2b_sample")
c3 <- idsc(c("sample", sdir, "--old", root_a, "--d4", file.path(s2, "tasks_run2_fit_d4.tsv"), "--baseline", file.path(s2, "tasks_run2_fit_baseline.tsv")))
rule <- if (file.exists(file.path(sdir, "sample_rule.tsv"))) utils::read.delim(file.path(sdir, "sample_rule.tsv"), stringsAsFactors = FALSE) else NULL
tb <- if (file.exists(file.path(sdir, "tasks_d2b_id_b.tsv"))) kn_dev_rows(utils::read.delim(file.path(sdir, "tasks_d2b_id_b.tsv"), stringsAsFactors = FALSE)) else NULL
te <- if (file.exists(file.path(sdir, "tasks_d2b_id_e.tsv"))) kn_dev_rows(utils::read.delim(file.path(sdir, "tasks_d2b_id_e.tsv"), stringsAsFactors = FALSE)) else NULL
want_b <- sort(cmp_tab$row_id[cmp_tab$variant == "O-L1"])
cols <- setdiff(names(d4t), "task")
rows_same <- !is.null(tb) && { u <- tb[order(tb$row_id), cols]; d4f <- kn_dev_rows(utils::read.delim(file.path(s2, "tasks_run2_fit_d4.tsv"), stringsAsFactors = FALSE)); z <- d4f[d4f$row_id %in% want_b, cols]; z <- z[order(z$row_id), ]; rownames(u) <- NULL; rownames(z) <- NULL
  isTRUE(all.equal(u, z, check.attributes = FALSE)) }
ok(c3$status == 1L && !is.null(rule) && !is.null(tb) && setequal(tb$row_id, want_b) && rows_same &&
   identical(rule$row_id[rule$item == "d" & rule$cell == "chr|r1"], id_def) && all(rule$row_id[rule$item == "d" & rule$cell != "chr|r1"] == "none") &&
   identical(sort(rule$cell[rule$item == "b"]), sort(c("chr|abm_karst|r1", "ctx|abm_karst|lit1", "iso|abm_alfak|lit3", "patchy|abm_karst|lit2"))) &&
   all(rule$row_id[rule$item == "b" & rule$cell %in% c("ctx|abm_karst|lit1", "iso|abm_alfak|lit3")] == "none") &&
   identical(rule$seed, unname(kn_run2_seed(rule$seed_key))) && !is.null(te) && setequal(te$variant, "O-L1b") && nrow(te) == 3L,
   "sample: (b) one O-L1 row per group x generator x rate with a complete record (the stage-2 rows as they are, the runner's run records read); cells without one listed as none and the exit is 1; (e) O-L1b candidates per group x generator; seeds from the keys")
# direct (item e) as a child, on the chr cell only
if (!is.null(te)) {
  te1 <- te[te$cell == "chr|abm_karst", , drop = FALSE]; te1$task <- seq_len(nrow(te1))
  kn_run2_write_tsv(te1, file.path(tdir, "d2b_direct1.tsv"))
  c4 <- idsc(c("direct", file.path(tdir, "d2b_direct1.tsv"), "--out", file.path(tmp_out, "direct1.tsv")))
  ok(c4$status == 1L && any(grepl("^D2B DIRECT FAIL: 7 of 7 checks the same over 1 cells \\(O-L1b acting in 1; groups without an acting cell: ctx, iso\\)", c4$out)),
     sprintf("direct (F8) on the chr cell only: every check the same, but FAIL (no acting cell in ctx and iso): %s", utils::tail(c4$out, 1)))
  c8 <- idsc(c("direct", file.path(sdir, "tasks_d2b_id_e.tsv"), "--out", file.path(tmp_out, "direct.tsv")))
  ok(c8$status == 0L && any(grepl("^D2B DIRECT PASS: 21 of 21 checks the same over 3 cells \\(O-L1b acting in 3; groups without an acting cell: none\\)", c8$out)),
     sprintf("direct (item e) as the HPC script runs it, on the chr, ctx and iso cells: %s", utils::tail(c8$out, 1)))
} else skip("direct (no candidate table)")
}

cat(sprintf("\n%d passed, %d failed, %d skipped\n", n_ok, fails, n_skip))
if (fails > 0L) quit(status = 1L)
