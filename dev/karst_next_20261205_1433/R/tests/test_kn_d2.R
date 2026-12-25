# Tests of step D2: the oracle patches, the two builds and the oracle fit plug-in.
#   KN_D2_LIB_ORACLE=<library with the D2 oracle build of karst> KN_D2_LIB_BASE=<library with the D2 base build> Rscript R/tests/test_kn_d2.R
#   (defaults: build/d2/lib_d2_oracle and build/d2/lib_d2_base, made by build/d2/build_local.sh; without the oracle
#    library the test stops: nothing here can pass without it. KN_D2_TEST_SECTIONS=1,2 runs some sections only.)
#   Before it: KN_D2_REF_LIB=build/d2/lib_d2_base bash build/d2/identity_local.sh (it writes log/gate_d2_identity.txt for
#   the Mac libraries; the plug-in refuses every fit without it, version 2).
# Version 3 (2026-12-12, log/D3_D2.md re-check 1): R1 a gate without the line `reference_library` is refused (the gate
# entries are read by their exact names), R3 E2's function gets the runner's ctx. Version 2: log/D2_work/Ver2/R/tests/
# (sha256 3cde5cbb...).
# Version 2 (2026-12-12, fix round after the D3 audit, log/D3_D2.md): the identity gate (F2, F3), E2's fit function
# extended instead of copied and the fit without a map (F1), the gap of the major levels (F4), the scale of O-L3 on the
# model's scale (F5), the count of flagged driver states (F6), the two stops (F10), the sixth identity fit (F11).
# Version 1: log/D2_work/Ver1/R/tests/test_kn_d2.R (sha256 272c2240...).
# SYNTHETIC data only: the data sets and populations are those of RUN-2's dry run (R/tests/test_kn_run2.R section 5:
# the founder and six of its neighbours with made-up cell counts, on the real landscapes of the calibration base seeds
# 160001-160003, never a design seed), made again here with the same seed and the same calls. No population or data
# set of the study is read. Child processes are the runners themselves (each installs both guards) or Rscript -e on
# made-up counts; one child at a time. KARST fits here take 5 to 40 s each on the Mac.
#
# Sections
#   1  names, patch stack, build identity, the identity gate, E2's fit function extended, frame hashes (no fit)
#   2  each option changes the terms it should and nothing else: the joint objective of the template at random points
#      against the same sum written out in R; every option off = the base build's objective, bit for bit (child process)
#   3  the oracle frames against independent recomputation on made-up cases and on the dry-run data sets
#   4  the plug-in through the runner: records against RECORD_SPEC 4, 10 and 11, the hashes, a fit without a map, series
#      design, wrong library
#   5  identity off = base at the level of the plug-in's own call (the E2 call on the base build, child process), with
#      and without a map; a map outside R_d stays a defect
lib_oracle <- Sys.getenv("KN_D2_LIB_ORACLE", ""); lib_base <- Sys.getenv("KN_D2_LIB_BASE", "")
args <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args[grep("^--file=", args)])))
study <- normalizePath(file.path(here, "..", ".."))
if (!nzchar(lib_oracle)) lib_oracle <- file.path(study, "build", "d2", "lib_d2_oracle")
if (!nzchar(lib_base)) lib_base <- file.path(study, "build", "d2", "lib_d2_base")
if (!dir.exists(file.path(lib_oracle, "karst"))) stop("no oracle library at ", lib_oracle, " (bash build/d2/build_local.sh oracle)", call. = FALSE)
have_base <- dir.exists(file.path(lib_base, "karst"))
.libPaths(c(lib_oracle, .libPaths()))                                               # before the guard is installed (rule 1)
suppressPackageStartupMessages(requireNamespace("karst"))
suppressPackageStartupMessages(requireNamespace("TMB"))
tmp_out <- if (nzchar(Sys.getenv("KN_D2_TMP"))) Sys.getenv("KN_D2_TMP") else file.path(tempdir(), "d2_dry")   # KN_D2_TMP: keep the results for a look afterwards
dir.create(tmp_out, recursive = TRUE, showWarnings = FALSE)
rvsim_v4 <- file.path(study, "build", "lib_rvsim_kn_V4")
Sys.setenv(KN_STUDY = study, KN_OUT = tmp_out, RVSIM_LIB = rvsim_v4)
source(file.path(study, "R", "kn_task_common.R"))                  # kn_guard, simulators, landscape code, kn_guard again
source(file.path(study, "R", "kn_split_guard.R"))
source(file.path(study, "R", "kn_run2_lib.R"))
source(file.path(study, "R", "kn_d2_plugins.R"))                   # kn_measures, truth lib, the E2 functions, the D2 files; registers the plug-in
kn_split_guard_start()                                             # last setup step: the guard is on for every read below
stopifnot(isTRUE(kn_split_guard_active()))

sections <- Sys.getenv("KN_D2_TEST_SECTIONS", "1,2,3,4,5")
sections <- as.integer(strsplit(sections, ",", fixed = TRUE)[[1L]])
fails <- 0L; n_ok <- 0L; n_skip <- 0L
ok <- function(cond, msg) { p <- isTRUE(cond); cat(if (p) "PASS " else "FAIL ", msg, "\n", sep = ""); if (p) n_ok <<- n_ok + 1L else fails <<- fails + 1L }
skip <- function(msg) { cat("SKIP ", msg, "\n", sep = ""); n_skip <<- n_skip + 1L }
err_msg <- function(expr) tryCatch({ expr; "" }, error = function(e) conditionMessage(e))
err_of <- function(expr) tryCatch({ expr; NULL }, error = function(e) e)
ns <- asNamespace("karst")
sha <- function(f) digest::digest(file = f, algo = "sha256")

# ---- shared: a small made-up count matrix (22 chromosomes, 5 majors) and its default problem -----------------------
founder_k <- rep(2L, 22)
lab <- function(k) paste(k, collapse = ".")
mv <- function(k, chr, d) { k[chr] <- k[chr] + d; k }
toy_k <- list(founder_k, mv(founder_k, 3, 1L), mv(founder_k, 7, -1L), mv(mv(founder_k, 3, 1L), 5, 1L), mv(founder_k, 10, 1L), mv(founder_k, 12, -1L), mv(founder_k, 1, 1L))
toy_labels <- vapply(toy_k, lab, "")
toy_counts <- cbind(c(120, 30, 8, 0, 2, 1, 0), c(80, 60, 4, 6, 0, 2, 1)); dimnames(toy_counts) <- list(toy_labels, c("0", "11"))
toy_beta <- 0.00049
toy_fit <- function(...) suppressWarnings(karst::fit_sparse_joint(toy_counts, dt = 11, beta = toy_beta, history = 11, ...))   # one history: one fit, a few seconds

if (1L %in% sections) {
cat("== 1. names, patch stack, build identity, frame hashes ==\n")
ok(setequal(kn_d2_variants(), setdiff(km_variants, "default")) && setequal(kn_d2_variants(), c(KR2$d4_variants, KR2$d4_chr_variants)) && length(kn_d2_variants()) == 11L,
   "the plug-in's 11 variants are D1's km_variants without `default`, and the runner's D4 variants")
on_all <- kn_d2_options("O-all+B7b")
ok(all(on_all) && identical(names(on_all), KD2$options) && identical(unname(kn_d2_options("O-L3")), c(FALSE, FALSE, TRUE, FALSE, FALSE)) &&
   identical(unname(kn_d2_options("B7b")), c(FALSE, FALSE, FALSE, FALSE, TRUE)) && identical(unname(kn_d2_options("O-L2+B7b")), c(FALSE, TRUE, FALSE, FALSE, TRUE)) &&
   identical(unname(kn_d2_options("O-all")), c(TRUE, TRUE, TRUE, TRUE, FALSE)), "options of a variant: O-all = the four prior oracles; +B7b adds the initial-state oracle")
ok(nzchar(err_msg(kn_d2_options("default"))) && nzchar(err_msg(kn_d2_options("O-L5"))) && nzchar(err_msg(kn_d2_options("O-L1+B7"))), "`default` and unknown names are not oracle variants")
p <- kn_run2_plugin("fit", "karst")
ok(identical(kn_run2_registered(), "fit|karst") && isTRUE(p$needs_truth) && !("default" %in% p$variants) && identical(p$packages, "karst") && is.function(p$predict) && is.function(p$library_hash),
   "kn_d2_plugins.R registers one plug-in: fit karst, needs the truth, no `default` variant")
ok(all(file.exists(kn_run2_abs(p$code_files, study))), "every code file the plug-in names exists (they enter its method hash; the 8 patch files and ORDER.tsv among them)")
ord <- kn_d2_order(study)
ok(nrow(ord) == 8L && all(ord$ok) && identical(ord$file[1:4], c("copied/driver_known.patch", "copied/01_common.patch", "copied/02_B4_initial_centring.patch", "copied/03_B7_initial_prior_override.patch")) &&
   all(unname(KD2$patch_of) %in% ord$file), "patches/ORDER.tsv: 8 patches in order, every file has the sha256 of its row, every option's patch is listed")
repo <- normalizePath(file.path(study, "..", ".."))
orig <- c(file.path(repo, "dev", "driver_landscape_20261204_1610", "patches", "driver_known.patch"),
          file.path(repo, "dev", "beyond_prior_20261205_0433", "patches", c("01_common.patch", "02_B4_initial_centring.patch", "03_B7_initial_prior_override.patch")))
if (all(file.exists(orig))) {
  ok(identical(unname(vapply(orig, sha, "")), ord$sha256[1:4]) &&
     identical(ord$sha256[1:4], c("115c7e963ee74aea72dbf08d452a7d4250c8214606a3f0a729f6982d49693e79", "dd8f921b31437471e765c51a52c45a2331229fa398c1de2467953fba47a52e3b",
                                  "ce392f7584cde8cd3f8919d2add91597834a24f6df81044f49bc2188403ab5ce", "23e5b40d0d24f519494e61037aa8cee4269a60dcaf7866a36ee25f98be26a08b")),
     "the four copied patches have the sha256 of their originals in the driver study and in \"beyond the prior\"")
} else skip("copied patches against their originals (the other studies' folders are not here)")
rec_file <- function(lib) { x <- utils::read.delim(file.path(lib, "D2_BUILD.tsv"), stringsAsFactors = FALSE, colClasses = "character"); stats::setNames(x$value, x$item) }
ro <- rec_file(lib_oracle)
# the identity gate (D3 F2, F3): unit tests on made-up gate files, then the study's own gate
gdir <- file.path(tmp_out, "gates"); dir.create(gdir, showWarnings = FALSE)
mine_sha <- kn_d2_build_sha256(); other <- paste(rep("0", 64), collapse = "")
gate_lines <- function(verdict = "PASS", oracle = mine_sha, ref = "some/lib_d2_base", ref_sha = other)
  c(verdict, paste0("oracle_build_sha256=", oracle), paste0("base_build_sha256=", other), if (!is.null(ref)) paste0("reference_library=", ref),
    if (!is.null(ref_sha)) paste0("reference_build_sha256=", ref_sha), "reference_is_base=yes", "time=2026-12-12T00:00:00-0500")
gate_file <- function(name, ...) { f <- file.path(gdir, name); writeLines(gate_lines(...), f); f }
g_ok <- kn_d2_gate_check(gate_file("ok.txt"), mine_sha)
ok(identical(g_ok[["verdict"]], "PASS") && identical(g_ok[["oracle_build_sha256"]], mine_sha) && identical(g_ok[["reference_library"]], "some/lib_d2_base") && nchar(g_ok[["gate_sha256"]]) == 64L,
   "gate check: PASS with a reference library and the build hash of the loaded library is accepted")
ok(grepl("no gate file", err_msg(kn_d2_gate_check(file.path(gdir, "none.txt"), mine_sha))) &&
   grepl("did not pass", err_msg(kn_d2_gate_check(gate_file("fail.txt", verdict = "FAIL"), mine_sha))) &&
   grepl("no reference library", err_msg(kn_d2_gate_check(gate_file("noref.txt", ref = NULL), mine_sha))) &&
   grepl("no reference library", err_msg(kn_d2_gate_check(gate_file("refnone.txt", ref = "none"), mine_sha))) &&
   grepl("no reference library", err_msg(kn_d2_gate_check(gate_file("norefsha.txt", ref_sha = NULL), mine_sha))) &&
   grepl("another oracle build", err_msg(kn_d2_gate_check(gate_file("other.txt", oracle = other), mine_sha))),
   "gate check refuses: no gate file, verdict FAIL, no reference library (missing, `none`, or without its build hash), a PASS for another oracle build")
# D3 re-check 1, R1: a gate with every line the scripts write (d2_write_gate), and the same gate with one line cut.
# Without its line `reference_library` the gate still holds `reference_library_hash_e2`: read with `$` (which also
# matches the start of a name) the cut gate gave that hash as the reference library and was accepted.
e2_sha <- paste(rep("b", 64), collapse = "")
full_lines <- c("PASS", paste0("oracle_build_sha256=", mine_sha), paste0("base_build_sha256=", other), "reference_library=/x/lib_d2_base",
                paste0("reference_build_sha256=", other), paste0("reference_library_hash_e2=", e2_sha), "reference_is_base=yes",
                "time=2026-12-12T00:00:00-0500", "host=h", "report=/x/report.txt")
gate_full <- function(name, lines) { f <- file.path(gdir, name); writeLines(lines, f); f }
key_of <- function(lines) sub("=.*$", "", lines)
g_full <- err_of(kn_d2_gate_check(gate_full("full.txt", full_lines), mine_sha))
ok(is.null(g_full), "gate check: a gate with every line the identity scripts write is accepted")
cut_ref <- gate_full("cut_reference_library.txt", full_lines[key_of(full_lines) != "reference_library"])
g_cut <- kn_d2_gate_read(cut_ref)
ok(!("reference_library" %in% names(g_cut)) && identical(g_cut[["reference_library_hash_e2"]], e2_sha) && is.null(kn_d2_gate_entry(g_cut, "reference_library")) &&
   identical(kn_d2_gate_entry(g_cut, "reference_library_hash_e2"), e2_sha) && identical(kn_d2_gate_entry(g_cut, "verdict"), "PASS"),
   "a gate entry is read by its exact name: without the line `reference_library` the entry is NULL, not the value of `reference_library_hash_e2`")
ok(grepl("no reference library", err_msg(kn_d2_gate_check(cut_ref, mine_sha))),
   "gate check refuses a gate without the line `reference_library` (every other line there; D3 re-check 1, R1)")
ok(grepl("no reference library", err_msg(kn_d2_gate_check(gate_full("cut_reference_sha.txt", full_lines[key_of(full_lines) != "reference_build_sha256"]), mine_sha))) &&
   grepl("another oracle build", err_msg(kn_d2_gate_check(gate_full("cut_oracle_sha.txt", full_lines[key_of(full_lines) != "oracle_build_sha256"]), mine_sha))) &&
   grepl("no reference library", err_msg(kn_d2_gate_check(gate_full("two_references.txt", c(full_lines, "reference_library=/y/lib")), mine_sha))) &&
   grepl("did not pass", err_msg(kn_d2_gate_check(gate_full("two_verdicts.txt", c("FAIL", full_lines[-1L], "verdict=PASS")), mine_sha))),
   "gate check refuses a gate without the line of the reference build hash or of the oracle build hash, with two `reference_library` lines, or with FAIL on line 1 and a line `verdict=PASS`")
.kn_d2_cache$identity <- NULL
e_cut <- err_of(kn_d2_identity(study, gate = cut_ref))
ok(inherits(e_cut, "kn_run2_fail") && kn_run2_fatal_error(e_cut) && grepl("no oracle fit without a passed identity check", conditionMessage(e_cut)) &&
   grepl("no reference library", conditionMessage(e_cut)) && is.null(.kn_d2_cache$identity),
   "the plug-in's identity check with a gate without the line `reference_library` is a defect (the task fails; nothing is cached)")
.kn_d2_cache$identity <- NULL
e_gate <- err_of(kn_d2_identity(study, gate = gate_file("other2.txt", oracle = other)))
e_none <- err_of(kn_d2_identity(study, gate = file.path(gdir, "none.txt")))
ok(inherits(e_gate, "kn_run2_fail") && kn_run2_fatal_error(e_gate) && grepl("no oracle fit without a passed identity check", conditionMessage(e_gate)) && inherits(e_none, "kn_run2_fail") &&
   is.null(.kn_d2_cache$identity), "the plug-in's identity check with such a gate is a defect (the task fails; nothing is cached)")
.kn_d2_cache$identity <- NULL
idn <- err_of(kn_d2_identity(study))
ok(!inherits(idn, "error"), paste0("the loaded karst passes the identity check of the plug-in with the study's own gate (log/gate_d2_identity.txt)",
                                   if (inherits(idn, "error")) paste0(": ", conditionMessage(idn), " -- run build/d2/identity_local.sh first") else ""))
idn <- kn_d2_identity(study)
gt <- idn$gate
ok(identical(gt$verdict, "PASS") && identical(gt$oracle_build_sha256, idn$build_sha256) && grepl("^[0-9a-f]{64}$", gt$reference_build_sha256) &&
   grepl("^[0-9a-f]{64}$", gt$reference_library_hash_e2) && gt$reference_is_base %in% c("yes", "no") && !("reference_library" %in% names(gt)) &&
   isTRUE(nzchar(kn_d2_gate_entry(kn_d2_gate_read(file.path(study, KD2$gate)), "reference_library"))) && identical(gt$gate_sha256, sha(file.path(study, KD2$gate))),
   "the study's gate: PASS, the loaded oracle build, the reference library with its build hash and its runner library hash; the record's copy holds hashes and no path")
ok(identical(kn_d2_library_hash_e2(), kn_run2_code_hashes(list(packages = "karst", code_files = character(0)), "R/kn_d2_plugins.R", study)$library),
   "the runner library hash of the gate is the runner's own rule for a karst plug-in without a rule (the hash in E2's karst fit records)")
if (have_base && identical(gt$reference_is_base, "yes")) {
  ok(identical(gt$reference_build_sha256, kn_d2_build_sha256(file.path(lib_base, "karst"))) && identical(gt$reference_library_hash_e2, kn_d2_library_hash_e2(file.path(lib_base, "karst"))) &&
     identical(gt$base_build_sha256, gt$reference_build_sha256), "the gate's reference library is the base build: its build hash and runner library hash, as R computes them")
} else skip("the gate's reference hashes against the base library (another reference library, or no base library)")
ok(identical(p$library_hash(), idn$build_sha256), "the plug-in's library hash is the build hash, given only after these checks")
# E2's fit function extended (D3 F1): one statement of its body differs, nothing else
b_e2 <- as.list(body(kn_e2_run_karst)); b_d2 <- as.list(body(kn_d2_e2_karst))
differs <- which(!mapply(identical, b_e2, b_d2))
ok(length(b_e2) == length(b_d2) && length(differs) == 1L && identical(b_e2[[differs]], KD2_FIT_STATEMENT$from) && identical(b_d2[[differs]], KD2_FIT_STATEMENT$to) &&
   identical(names(formals(kn_d2_e2_karst)), c("input", "ctx", "oracle_args")) && identical(environment(kn_d2_e2_karst), environment(kn_e2_run_karst)),
   sprintf("the oracle fit is E2's kn_e2_run_karst with one of its %d statements changed: the fit call also gets the oracle arguments", length(b_e2) - 1L))
e_ext <- err_of(kn_d2_extend_e2(function(input, ctx) { fit <- karst::fit_sparse_joint(input$counts); fit }))
e_ext2 <- err_of(kn_d2_extend_e2(function(input) { fit <- do.call(karst::fit_sparse_joint, args) }))
ok(inherits(e_ext, "kn_run2_fail") && grepl("cannot extend it", conditionMessage(e_ext)) && inherits(e_ext2, "kn_run2_fail"),
   "a fit function without that statement (or with other arguments) cannot be extended: a defect when the plug-in file is sourced")
# D3 re-check 1, R3: the wrapper gives E2's function the ctx it gets, and the plug-in's run gives it the runner's ctx
# (a stand-in for the extended function for one call: no fit here)
env_w <- environment(kn_d2_run_karst); keep_e2 <- get("kn_d2_e2_karst", envir = env_w)
assign("kn_d2_e2_karst", function(input, ctx, oracle_args = list()) list(state = list(fit = NULL), seen = list(input = input, ctx = ctx, oracle_args = oracle_args)), envir = env_w)
r3 <- err_of(r3_ctx <- kn_d2_run_karst("the input", list(a = 1), ctx = "the ctx")); r3b <- err_of(r3_none <- kn_d2_run_karst("the input"))
assign("kn_d2_e2_karst", keep_e2, envir = env_w)
ok(is.null(r3) && is.null(r3b) && identical(r3_ctx$seen, list(input = "the input", ctx = "the ctx", oracle_args = list(a = 1))) &&
   identical(r3_none$seen, list(input = "the input", ctx = NULL, oracle_args = list())) && identical(get("kn_d2_e2_karst", envir = env_w), keep_e2) &&
   grepl("kn_d2_run_karst(input, built$args, ctx)", paste(deparse(body(kn_d2_run), width.cutoff = 500L), collapse = " "), fixed = TRUE) &&
   identical(names(formals(kn_d2_run)), c("input", "ctx")),
   "E2's function gets the ctx the wrapper is given (NULL when none), and the plug-in's run gives the wrapper the runner's ctx")
ok(identical(idn$build$build, "oracle") && identical(idn$order_sha256, sha(file.path(study, "patches", "ORDER.tsv"))) && identical(idn$build$order_sha256, ro[["order_sha256"]]) &&
   identical(idn$build$source_tree_sha256, ro[["source_tree_sha256"]]) && identical(idn$build$export_tree_sha256, ro[["export_tree_sha256"]]),
   "the library's DESCRIPTION names the build: oracle, the patch order of ORDER.tsv, the source and export tree hashes of its build record")
ok(identical(idn$build_sha256, ro[["build_sha256"]]) && identical(kn_d2_build_sha256(file.path(lib_oracle, "karst")), ro[["build_sha256"]]),
   "build_sha256 (DESCRIPTION, karst.rdb, karst.rdx, karst.so) equals the build record's (the shell's rule)")
if (have_base) {
  rb <- rec_file(lib_base)
  ok(identical(kn_d2_build_sha256(file.path(lib_base, "karst")), rb[["build_sha256"]]) && rb[["build_sha256"]] != ro[["build_sha256"]] && rb[["order_sha256"]] == "none" &&
     rb[["source_tree_sha256"]] == rb[["export_tree_sha256"]] && rb[["export_tree_sha256"]] == ro[["export_tree_sha256"]] &&
     identical(strsplit(readLines(file.path(study, "build", "d2", "EXPORT.sha256"), n = 1L), " ", fixed = TRUE)[[1L]][1L], rb[["export_tree_sha256"]]),
     "the base build: the export itself (source tree = export tree = build/d2/EXPORT.sha256), another build hash than the oracle build")
} else skip("base build record (no base library)")
ps <- kn_d2_patch_sha256("O-L1+B7b", idn)
ok(identical(ps, paste0("O-L1:", ord$sha256[ord$file == "d2/05_d2_OL1.patch"], ";B7b:", ord$sha256[ord$file == "copied/03_B7_initial_prior_override.patch"])) &&
   identical(kn_d2_patch_sha256("O-L2", idn), paste0("O-L2:", ord$sha256[1])) && length(strsplit(kn_d2_patch_sha256("O-all+B7b", idn), ";", fixed = TRUE)[[1L]]) == 5L,
   "patch_sha256 of a variant: <option>:<sha256 of its patch file>, one entry per option, one string")
fr <- data.frame(karyotype = c("2.2.3", "2.2.2", "1.2.2"), sd = c(0.1, 0.25, 1 / 3), stringsAsFactors = FALSE)
fr2 <- fr; fr2$sd[3] <- fr2$sd[3] + 1e-15
ok(identical(kn_d2_frame_sha256(fr), kn_d2_frame_sha256(fr[c(3, 1, 2), ])) && !identical(kn_d2_frame_sha256(fr), kn_d2_frame_sha256(fr2)) &&
   identical(kn_d2_frame_sha256(c("b", "a")), kn_d2_frame_sha256(c("a", "b"))) && is.na(kn_d2_frame_sha256(NULL)), "frame hash: independent of the row order, sensitive to a change of one unit in the last place")
ok(isTRUE(all.equal(KD2$scale_floor, exp(eval(formals(ns$sparse_joint_optimise_scales)$lower)))) && KD2$wide_sd == 1 && isTRUE(all.equal(eval(formals(karst::fit_sparse_joint)$residual_wide_sd), KD2$wide_sd)),
   "constants: the scale floor is the lower bound of the model's fitted scales (1e-4); the wide scale is 1, the default of residual_wide_sd")
fm <- names(formals(karst::fit_sparse_joint))
ok(all(c("driver_chromosomes", "initial_prior_override", "residual_wide", "residual_wide_sd", "neighbourhood_scale", "parent_shift") %in% fm) &&
   all(vapply(c("driver_chromosomes", "initial_prior_override", "residual_wide", "neighbourhood_scale", "parent_shift"), function(a) is.null(formals(karst::fit_sparse_joint)[[a]]), NA)),
   "every oracle argument of fit_sparse_joint() exists and is NULL (off) by default")
ok(identical(kn_d2_check_beta(0.00049, "oracle", 0.00049), "own rate") && identical(kn_d2_check_beta(5e-5, "both", 5e-5), "own rate") && identical(kn_d2_check_beta(5e-5, "default", 0.0022), "default rate") &&
   nzchar(err_msg(kn_d2_check_beta(5e-5, "oracle", 0.00049))) && nzchar(err_msg(kn_d2_check_beta(0.00049, "default", 0.00049))) && nzchar(err_msg(kn_d2_check_beta(5e-5, "mixed", 5e-5))),
   "beta check: the oracle arm (and `both`) must give the population's own rate, the default arm 5e-5; anything else stops")
}

if (2L %in% sections) {
cat("== 2. each option changes the terms it should and nothing else (joint objective of the template at random points) ==\n")
base_fit <- toy_fit()
dat <- base_fit$data; st0 <- base_fit$settings
prob0 <- ns$sparse_joint_problem(dat, st0)
n <- length(prob0$domain$labels); nm <- prob0$domain$n_major
labels <- prob0$domain$labels; majors <- labels[seq_len(nm)]
ref <- which.max(prob0$total)
ok(n == 211L && nm == 5L && ref == 1L, sprintf("the made-up counts: %d states, %d majors, the reference state is the first major", n, nm))
ok(all(prob0$tmb_data$residual_scale_mode == 0L) && all(prob0$tmb_data$residual_parent == -1L) && all(prob0$tmb_data$zeta_override == 0L) && all(prob0$tmb_data$coef_group != 3L) &&
   !any(c("residual_wide", "neighbourhood_scale", "parent_shift", "initial_prior_override", "driver_chromosomes") %in% names(st0)),
   "with every option off: all modes 0, no parent, no override, no driver group, nothing stored in the settings")
# joint negative log density at a point: the template with no random effects (map as the problem's: one scale fixed)
joint <- function(prob) TMB::MakeADFun(prob$tmb_data, prob$parameters, map = prob$map, DLL = "karst", silent = TRUE)
o0 <- joint(prob0)
set.seed(11)
pts <- lapply(1:4, function(i) o0$par + stats::rnorm(length(o0$par), 0, 0.3))
pos <- function(o, name) which(names(o$par) == name)
parent <- ns$sparse_joint_parent(prob0$domain, prob0$total)
dn <- function(x, m, s) stats::dnorm(x, m, s, log = TRUE)
# written out: the residual term of the model for given centres and scales
resid_term <- function(g, centre, sdv) -sum(dn(g, centre, sdv))
check_option <- function(settings, what) {
  prob <- ns$sparse_joint_problem(dat, settings)
  o <- joint(prob)
  stopifnot(identical(names(o$par), names(o0$par)))
  d <- vapply(pts, function(x) {
    g <- x[pos(o0, "g")]; rep0 <- o0$report(x); sigma <- exp(x[pos(o0, "log_scale")])   # free scales: dosage, curvature, residual
    s4 <- sigma[3L]; trend <- as.numeric(rep0$trend)
    want <- what(g = g, trend = trend, s4 = s4, x = x, rep0 = rep0, td = prob$tmb_data)
    c(have = o$fn(x) - o0$fn(x), want = want)
  }, c(have = 0, want = 0))
  list(max_err = max(abs(d["have", ] - d["want", ])), size = max(abs(d["want", ])), prob = prob)
}
# O-L1: two listed states (one major, one unobserved neighbour) and a karyotype outside the domain (ignored)
wide <- c(labels[4L], labels[60L], "9.9.9.9.9.9.9.9.9.9.9.9.9.9.9.9.9.9.9.9.9.9")
st <- st0; st$residual_wide <- wide; st$residual_wide_sd <- 1
r <- check_option(st, function(g, trend, s4, ...) { i <- c(4L, 60L); -sum(dn(g[i], trend[i], 1)) + sum(dn(g[i], trend[i], s4)) })
ok(r$max_err < 1e-8 * max(1, r$size) && r$size > 1 && identical(which(r$prob$tmb_data$residual_scale_mode == 1L), c(4L, 60L)) && all(r$prob$tmb_data$residual_scale_value[c(4L, 60L)] == 1) &&
   all(r$prob$tmb_data$residual_parent == -1L), sprintf("O-L1: the objective changes by the residual terms of the 2 listed states only, N(0, s4) -> N(0, 1) (largest error %.1e of %.1f)", r$max_err, r$size))
st$residual_wide_sd <- 0.3
r <- check_option(st, function(g, trend, s4, ...) { i <- c(4L, 60L); -sum(dn(g[i], trend[i], 0.3)) + sum(dn(g[i], trend[i], s4)) })
ok(r$max_err < 1e-8 * max(1, r$size), "O-L1: residual_wide_sd is the scale used")
# O-L3: two majors listed (the reference and the third); every state of their neighbourhoods gets their scale
nscale <- data.frame(karyotype = c(majors[3L], majors[1L], "8.8.8.8.8.8.8.8.8.8.8.8.8.8.8.8.8.8.8.8.8.8"), sd = c(0.02, 0.07, 0.5), stringsAsFactors = FALSE)
st <- st0; st$neighbourhood_scale <- nscale
own <- which(parent %in% c(1L, 3L)); own_sd <- ifelse(parent[own] == 1L, 0.07, 0.02)
r <- check_option(st, function(g, trend, s4, ...) -sum(dn(g[own], trend[own], own_sd)) + sum(dn(g[own], trend[own], s4)))
ok(r$max_err < 1e-8 * max(1, r$size) && identical(which(r$prob$tmb_data$residual_scale_mode == 2L), own) && isTRUE(all.equal(r$prob$tmb_data$residual_scale_value[own], own_sd)) &&
   all(r$prob$tmb_data$residual_scale_mode[-own] == 0L) && length(own) > 60L && length(own) < n,
   sprintf("O-L3: the residual terms of the %d states of the two listed neighbourhoods change to their neighbourhood's scale, nothing else (largest error %.1e)", length(own), r$max_err))
# the parent rule, recomputed by hand
par_hand <- vapply(seq_len(n), function(i) {
  if (i <= nm) return(i)
  nx <- which(vapply(seq_len(nm), function(m) sum(abs(prob0$domain$karyotypes[i, ] - prob0$domain$karyotypes[m, ])) == 1L, NA))
  nx[which.max(prob0$total[nx])]
}, 1L)
n_adj <- vapply(seq_len(n), function(i) sum(vapply(seq_len(nm), function(m) sum(abs(prob0$domain$karyotypes[i, ] - prob0$domain$karyotypes[m, ])) == 1L, NA)), 0L)
ok(identical(as.integer(parent), par_hand) && sum(n_adj[-seq_len(nm)] >= 2L) >= 1L && all(n_adj[-seq_len(nm)] >= 1L),
   sprintf("the parent rule: a major is its own parent; another state has the adjacent major with the most cells (%d states are next to two majors)", sum(n_adj[-seq_len(nm)] >= 2L)))
tie <- prob0$domain; tot_tie <- prob0$total; tot_tie[seq_len(nm)] <- 5
ok(identical(as.integer(ns$sparse_joint_parent(tie, tot_tie)), vapply(seq_len(n), function(i) if (i <= nm) i else which(vapply(seq_len(nm), function(m) sum(abs(tie$karyotypes[i, ] - tie$karyotypes[m, ])) == 1L, NA))[1L], 1L)),
   "the parent rule on a tie: the first adjacent major in the domain's order")
# O-L1 with O-L3: the wide scale wins
st <- st0; st$neighbourhood_scale <- nscale; st$residual_wide <- labels[own[5L]]; st$residual_wide_sd <- 1
r <- check_option(st, function(g, trend, s4, ...) { sdv <- own_sd; sdv[5L] <- 1; -sum(dn(g[own], trend[own], sdv)) + sum(dn(g[own], trend[own], s4)) })
ok(r$max_err < 1e-8 * max(1, r$size) && r$prob$tmb_data$residual_scale_mode[own[5L]] == 1L, "O-L1 with O-L3: a state listed in residual_wide keeps the wide scale")
# O-L4: majors 1, 2 and 4 listed; the states that are not majors and whose parent is listed are centred on the parent's true residual
pshift <- data.frame(karyotype = c(majors[2L], majors[1L], majors[4L]), shift = c(0.11, 0, -0.07), stringsAsFactors = FALSE)
st <- st0; st$parent_shift <- pshift
cen <- which(seq_len(n) > nm & parent %in% c(1L, 2L, 4L)); sh <- c(0, 0.11, NA, -0.07)[parent[cen]]
r <- check_option(st, function(g, trend, s4, ...) -sum(dn(g[cen], trend[cen] + (g[ref] + sh - trend[parent[cen]]), s4)) + sum(dn(g[cen], trend[cen], s4)))
ok(r$max_err < 1e-8 * max(1, r$size) && r$size > 1 && identical(which(r$prob$tmb_data$residual_parent >= 0L), cen) && identical(r$prob$tmb_data$residual_parent[cen] + 1L, parent[cen]) &&
   isTRUE(all.equal(r$prob$tmb_data$residual_shift[cen], sh)) && all(r$prob$tmb_data$residual_parent[seq_len(nm)] == -1L),
   sprintf("O-L4: the residual prior of the %d states next to a listed major is centred on g(reference) + shift - trend(parent); majors and the other states unchanged (largest error %.1e)", length(cen), r$max_err))
# O-L1 + O-L3 + O-L4 together
st <- st0; st$parent_shift <- pshift; st$neighbourhood_scale <- nscale; st$residual_wide <- labels[c(4L, 60L)]; st$residual_wide_sd <- 1
r <- check_option(st, function(g, trend, s4, ...) {
  sdv <- rep(s4, n); sdv[own] <- own_sd; sdv[c(4L, 60L)] <- 1
  centre <- trend; centre[cen] <- trend[cen] + (g[ref] + sh - trend[parent[cen]])
  resid_term(g, centre, sdv) - resid_term(g, trend, rep(s4, n))
})
ok(r$max_err < 1e-8 * max(1, r$size), sprintf("O-L1 + O-L3 + O-L4 together: scale and centre of every state as each option says (largest error %.1e)", r$max_err))
# O-L2 (driver_known.patch): the two coefficients of chromosome 3 leave their groups for N(0, 1); the constant of the fixed scale
st <- st0; st$driver_chromosomes <- 3L
prob2 <- ns$sparse_joint_problem(dat, st)
o2 <- joint(prob2)
cf <- pos(o0, "coef")
d2 <- vapply(pts, function(x) {
  sigma <- exp(x[pos(o0, "log_scale")]); co <- x[cf]; i <- c(1L + 3L, 1L + 22L + 3L)
  want <- -sum(dn(co[i], 0, 1)) + dn(co[i[1L]], 0, sigma[1L]) + dn(co[i[2L]], 0, sigma[2L]) - dn(0, log(0.01), 1.5) + dn(log(0.01), log(0.01), 1.5)
  c(have = o2$fn(x) - o0$fn(x), want = want)
}, c(have = 0, want = 0))
ok(max(abs(d2["have", ] - d2["want", ])) < 1e-8 && identical(which(prob2$tmb_data$coef_group == 3L), c(4L, 26L)), "O-L2: the dosage and curvature coefficients of the listed chromosome get the prior N(0, 1); nothing else changes")
# B7b's patch (initial_prior_override): a major (prior of its kind) and a fed state (balance prior) listed
ov <- data.frame(karyotype = c(labels[2L], labels[70L]), mean = c(log(25), log(0.02)), sd = c(0.1, 1), stringsAsFactors = FALSE)
st <- st0; st$initial_prior_override <- ov
r <- check_option(st, function(x, rep0, ...) {
  z <- x[pos(o0, "zeta")]; td0 <- prob0$tmb_data
  -dn(z[2L], log(25), 0.1) - dn(z[70L], log(0.02), 1) + dn(z[2L], td0$zeta_prior_mean[2L], td0$zeta_prior_sd[2L]) + dn(rep0$balance_residual[70L], 0, td0$balance_sd)
})
ok(r$max_err < 1e-8 * max(1, r$size) && identical(which(r$prob$tmb_data$zeta_override == 1L), c(2L, 70L)), "B7b's patch: a listed state gets N(mean, sd) on its initial abundance in place of its prior (a fed state: in place of the balance prior); nothing else changes")
# an option that names nothing in the domain is refused; malformed frames are refused
bad <- function(...) nzchar(err_msg(toy_fit(...)))
ok(bad(residual_wide = "9.9.9.9.9.9.9.9.9.9.9.9.9.9.9.9.9.9.9.9.9.9") && bad(residual_wide = character(0)) && bad(residual_wide = c(labels[2L], labels[2L])) && bad(residual_wide = labels[2L], residual_wide_sd = 0) &&
   bad(neighbourhood_scale = data.frame(karyotype = labels[100L], sd = 0.1)) && bad(neighbourhood_scale = data.frame(karyotype = majors[1L], sd = 0)) && bad(neighbourhood_scale = data.frame(karyotype = majors[1L])) &&
   bad(parent_shift = data.frame(karyotype = labels[100L], shift = 0.1)) && bad(parent_shift = data.frame(karyotype = majors[1L], shift = NA_real_)) && bad(parent_shift = data.frame(karyotype = majors[c(1L, 1L)], shift = c(0, 0))),
   "refused: a frame that names no state (or no major) of the domain, an empty or repeated list, a scale of 0, a missing shift")
series_counts <- cbind(toy_counts, c(60, 70, 2, 9, 0, 1, 2)); colnames(series_counts) <- c("0", "11", "22")
e3 <- err_msg(suppressWarnings(karst::fit_sparse_joint(series_counts, dt = c(11, 11), beta = toy_beta, residual_wide = labels[2L])))
e4 <- err_msg(toy_fit(parent_shift = pshift, initial_state = "auto"))
e5 <- err_msg(karst::fit_sparse_joint_rates(toy_counts, dt = 11, beta_range = c(1e-5, 1e-3), neighbourhood_scale = nscale))
ok(grepl("two time points", e3) && grepl("auto", e4) && grepl("does not take", e5), "refused: an oracle option with more than two time points, with initial_state = \"auto\", in fit_sparse_joint_rates()")
# fits: the settings hold the options; as_alfak(xval = FALSE) rebuilds the same problem (gradient at the stored mode about 0)
f_all <- toy_fit(residual_wide = labels[c(4L, 60L)], neighbourhood_scale = nscale[1:2, ], parent_shift = pshift, driver_chromosomes = 3L, initial_prior_override = ov)
ok(all(c("residual_wide", "residual_wide_sd", "neighbourhood_scale", "parent_shift", "driver_chromosomes", "initial_prior_override") %in% names(f_all$settings)) &&
   identical(unname(f_all$diagnostics$residual_wide), c(2L, 2L)) && identical(unname(f_all$diagnostics$neighbourhood_scale), c(2L, 2L, length(setdiff(own, c(4L, 60L))))) &&
   identical(unname(f_all$diagnostics$parent_shift), c(3L, 3L, length(cen))) && identical(f_all$summary$karyotype, labels),
   "a fit with every option: the settings hold them, the diagnostics count what each acted on, the domain is the default's")
a_all <- karst::as_alfak(f_all, minobs = 10, nboot = 40, n0 = 5e4, nb = 2e6, correct_efflux = TRUE, first_time = 0, xval = FALSE, seed = 5L)
ok(is.data.frame(a_all$landscape) && all(is.finite(a_all$landscape$mean)) && a_all$rebuild$gradient < 1e-6,
   sprintf("as_alfak(xval = FALSE) of that fit: a landscape; the problem rebuilt from the settings has gradient %.1e at the stored mode (the same objective)", a_all$rebuild$gradient))
st_wrong <- f_all; st_wrong$settings$parent_shift <- NULL
g_wrong <- ns$sparse_joint_rebuild(st_wrong)$solver$gradient
ok(g_wrong > 1e3 * max(a_all$rebuild$gradient, 1e-12), sprintf("(control) without one option in the settings the rebuilt problem is another one: gradient %.1e", g_wrong))
ok(grepl("except with `xval = FALSE`", err_msg(karst::as_alfak(f_all, minobs = 10, nboot = 40, xval = TRUE))) &&
   grepl("initial_centring", err_msg(karst::as_alfak(toy_fit(initial_centring = "none"), minobs = 10, nboot = 40, xval = FALSE))),
   "as_alfak() stays refused with xval = TRUE, and for an option that D2 did not check (initial_centring)")
f1 <- toy_fit(residual_wide = labels[4L])
ok(abs(f1$summary$relative_fitness[4L] - base_fit$summary$relative_fitness[4L]) > 0.01 && f1$summary$log_birth_sd[4L] > base_fit$summary$log_birth_sd[4L],
   sprintf("O-L1 on a major seen only at the second time point: its estimate moves (%.3f -> %.3f per day) and its uncertainty grows", base_fit$summary$relative_fitness[4L], f1$summary$relative_fitness[4L]))
# every option off: the oracle build's objective equals the base build's, bit for bit, at the same points (child process on the base library)
if (have_base) {
  pfile <- file.path(tmp_out, "toy_points.rds"); bfile <- file.path(tmp_out, "toy_base_values.rds")
  saveRDS(list(counts = toy_counts, beta = toy_beta, pts = pts), pfile)
  code <- paste(
    "a <- commandArgs(TRUE); x <- readRDS(a[1]); ns <- asNamespace('karst')",
    "fit <- suppressWarnings(karst::fit_sparse_joint(x$counts, dt = 11, beta = x$beta, history = 11))",
    "prob <- ns$sparse_joint_problem(fit$data, fit$settings)",
    "o <- TMB::MakeADFun(prob$tmb_data, prob$parameters, map = prob$map, DLL = 'karst', silent = TRUE)",
    "fit$diagnostics$seconds <- NULL",
    "saveRDS(list(values = vapply(x$pts, o$fn, 0), gradients = lapply(x$pts, o$gr), fit = fit, build = utils::packageDescription('karst')$KnD2Build), a[2])", sep = "; ")
  st_child <- system2("Rscript", c("--vanilla", "-e", shQuote(code), pfile, bfile), env = paste0("R_LIBS=", lib_base), stdout = TRUE, stderr = TRUE)
  bv <- if (file.exists(bfile)) readRDS(bfile) else NULL
  mine <- base_fit; mine$diagnostics$seconds <- NULL
  ok(!is.null(bv) && identical(bv$build, "base") && identical(bv$values, vapply(pts, o0$fn, 0)) && identical(bv$gradients, lapply(pts, o0$gr)),
     "every option off: the joint objective and its gradient equal the base build's bit for bit at 4 random points")
  ok(!is.null(bv) && identical(bv$fit, mine), "every option off: the fitted object is identical() to the base build's (all fields but the seconds)")
} else skip("objective of the base build (no base library)")
}

# ---- the dry-run data sets of RUN-2 (R/tests/test_kn_run2.R sections 4 and 5: the same seed, the same calls) ---------
if (any(3:5 %in% sections)) {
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

if (3L %in% sections) {
cat("== 3. the oracle frames: made-up cases with known answers, and the dry-run data sets against recomputation ==\n")
# 3a. made-up domain of 3 chromosomes: reference r = (2,2,2) with the most cells
mkdom <- function(labels, n_major, total, y0 = total) {
  K <- kn_run2_stt_parse_karyotypes(labels); storage.mode(K) <- "integer"; dimnames(K) <- NULL
  refi <- which.max(total)
  list(labels = labels, karyotypes = K, n_major = n_major, y0 = y0, total = total, reference = refi, parent = NULL,
       distance = as.integer(rowSums(abs(sweep(K, 2L, K[refi, ], "-")))), birth_rate = 1, depth0 = 100)
}
dm <- mkdom(c("2.2.2", "3.2.2", "2.1.2", "3.3.2", "1.2.2", "2.2.3", "3.2.3"), 2L, c(50, 20, 4, 0, 0, 1, 0), y0 = c(30, 10, 0, 0, 0, 1, 0))
rate <- c(0.50, 0.80, 0.51, 0.81, 0.20, 0.49, 0.30)
l1 <- kn_d2_frame_L1(dm, rate, theta = 0.1)
# pairs one copy apart: (1,2) large, far end 2; (1,3) small; (2,4) small; (1,5) large, far end 5 (unobserved, the near end is observed);
# (1,6) small; (2,7) large, far end 7; (6,7) large, far end 7; (4,?) none. 3.3.2 - 3.2.2 = (2,4): |0.01| small.
ok(identical(l1$wide, c("1.2.2", "3.2.2", "3.2.3")) && l1$n_large == 4L && l1$n_wide == 3L && l1$n_wide_major == 1L && l1$n_wide_observed == 1L && !("2.2.2" %in% l1$wide),
   "O-L1, made-up case: the far ends of the 4 large steps are flagged (3 karyotypes); the reference state and the near ends are not")
ok(is.na(l1$n_wide_driver) && kn_d2_frame_L1(dm, rate, theta = 0.1, multiplier = c(1, 2, 1, 2, 1, 1, 2))$n_wide_driver == 2L && kn_d2_frame_L1(dm, rate, theta = 0.1, multiplier = rep(1, 7))$n_wide_driver == 0L,
   "O-L1: the count of flagged states that carry a driver multiplier (2 of the 3 here; 0 without a driver layer)")
dm2 <- dm; dm2$total <- c(50, 20, 4, 0, 0, 0, 0)       # 2.2.3 and 3.2.3 both unobserved: their step has no observed end
l1b <- kn_d2_frame_L1(dm2, rate, theta = 0.1)
ok(identical(l1b$wide, c("1.2.2", "3.2.2", "3.2.3")) && l1b$n_large == 3L, "O-L1: a step between two unobserved states does not count (3.2.3 stays flagged through its observed neighbour 3.2.2)")
rate_na <- rate; rate_na[2L] <- NA
l1c <- kn_d2_frame_L1(dm, rate_na, theta = 0.1)
ok(identical(l1c$wide, c("1.2.2", "3.2.3")) && identical(kn_d2_frame_L1(dm, rate, theta = NA_real_)$wide, character(0)) && identical(kn_d2_frame_L1(dm, rate, theta = 0.51)$wide, character(0)) &&
   identical(kn_d2_frame_L1(dm, rate, theta = 0.5)$wide, "3.2.3"),
   "O-L1: a state without a true rate makes no step; no threshold or no step at or above it: nothing flagged; a step equal to the threshold is large")
dm$parent <- c(1L, 2L, 1L, 2L, 1L, 1L, 2L)
l4 <- kn_d2_frame_L4(dm, rate)
ok(identical(l4$frame$karyotype, c("2.2.2", "3.2.2")) && isTRUE(all.equal(l4$frame$shift, c(0, log(1.3)))) && l4$n_centred == 5L && l4$reference == "2.2.2" && l4$reference_is_major,
   "O-L4, made-up case: shift = log(1 + (r_major - r_reference) / birth_rate); the reference has shift 0; 5 states will be centred on a parent")
dm_b <- dm; dm_b$birth_rate <- 2
ok(isTRUE(all.equal(kn_d2_frame_L4(dm_b, rate)$frame$shift, c(0, log(1 + 0.3 / 2)))) && nrow(kn_d2_frame_L4(dm, c(NA, rate[-1L]))$frame) == 0L &&
   identical(kn_d2_frame_L4(dm, c(1.9, 0.5, rate[-(1:2)]))$frame$karyotype, "2.2.2"),
   "O-L4: the shift scales with the assumed birth rate; no true rate of the reference: nothing listed; a major more than the baseline below the reference is not listed")
ok(isTRUE(all.equal(kn_d2_gamma(c(0.5, 0.8, NA, -0.6), 0.5, 1), c(0, log(1.3), NA, NA))) && isTRUE(all.equal(kn_d2_gamma(0.8, 0.5, 2), log(1.15))),
   "the model's scale: gamma(D) = log(1 + D / birth_rate) above the reference; not defined without a rate or when the argument is not above 0")
# the gap between fitted and true major levels (D3 F4): majors 1 (reference) and 2; fitted difference 0.02 above the true one
gp <- kn_d2_major_gap(dm, rate, c(0.10, 0.10 + log(1.3) + 0.02, 0, 0, 0, 0, 0))
dm1 <- mkdom(dm$labels, 1L, dm$total, dm$y0)
ok(gp$n_major == 2L && gp$n_listed == 2L && gp$n_gap == 1L && isTRUE(all.equal(gp$median_abs, 0.02)) && isTRUE(all.equal(gp$max_abs, 0.02)) && gp$reference_is_major &&
   identical(kn_d2_major_gap(dm1, rate, rep(0, 7))[c("n_listed", "n_gap")], list(n_listed = 1L, n_gap = 0L)) && is.na(kn_d2_major_gap(dm1, rate, rep(0, 7))$median_abs) &&
   kn_d2_major_gap(dm, c(rate[1], NA, rate[-(1:2)]), rep(0, 7))$n_listed == 1L,
   "the gap of the major levels: |(fitted major - fitted reference) - shift| over the listed majors other than the reference; none with one major")
# O-L3 on the model's scale (D3 F5): neighbours of major 1 (the reference, level 1) and of major 2 (rate 0.8, level 1.3)
nb <- list(rate = c(0.55, 0.45, 0.50, 0.80, 0.80, 0.93, 0.67), owner = c(1L, 1L, 1L, 2L, 2L, 2L, 2L))
lc <- kn_d2_local(dm, rate, nb); l3 <- kn_d2_frame_L3(dm, lc)
ok(identical(lc$karyotype, c("2.2.2", "3.2.2")) && isTRUE(all.equal(lc$rug_r, c(stats::sd(c(0.05, -0.05, 0)), stats::sd(c(0, 0, 0.13, -0.13))))) && isTRUE(all.equal(lc$level, c(1, 1.3))) &&
   isTRUE(all.equal(lc$scale, c(stats::sd(log(c(1.05, 0.95, 1))), stats::sd(log(c(1.3, 1.3, 1.43, 1.17) / 1.3))))) && identical(l3$frame$sd, lc$scale) && l3$n_listed == 2L && l3$n_floor == 0L &&
   all(abs(lc$scale / (lc$rug_r / lc$level) - 1) < 0.01) && abs(lc$scale[2] / lc$rug_r[2] - 1) > 0.2,
   "O-L3, made-up case: the scale is the SD of log((level + r(k') - r(major)) / level), level = birth_rate + r(major) - r(reference); within 1% of rug_r / level here, 23% below rug_r / birth_rate for the major above the reference")
lc0 <- kn_d2_local(dm, rate, list(rate = c(0.5, 0.5, 0.5, 0.8, NA, 0.8), owner = c(1L, 1L, 1L, 2L, 2L, 2L)))
lcx <- kn_d2_local(dm, c(1.9, 0.5, rate[-(1:2)]), list(rate = c(1.9, 1.95, 0.5, 0.6), owner = c(1L, 1L, 2L, 2L)))
lcd <- kn_d2_local(dm, rate, list(rate = c(0.55, 0.45, NA, -0.6, 0.8), owner = c(1L, 1L, 1L, 1L, 2L)))
ok(identical(kn_d2_frame_L3(dm, lc0)$frame$sd, c(1e-4, 1e-4)) && kn_d2_frame_L3(dm, lc0)$n_floor == 2L && lc0$n_neighbours[2] == 2L &&
   identical(kn_d2_frame_L3(dm, lcx)$frame$karyotype, "2.2.2") && lcx$level[2] < 0 && is.na(lcx$scale[2]) &&
   nrow(kn_d2_frame_L3(dm, kn_d2_local(dm, c(NA, rate[-1L]), nb))$frame) == 0L && lcd$n_neighbours[1] == 3L && lcd$n_used[1] == 2L && is.na(lcd$scale[2]) &&
   isTRUE(all.equal(kn_d2_local(dm_b, rate, nb)$scale[1], stats::sd(log(c(2.05, 1.95, 2) / 2)))),
   "O-L3: a spread of 0 takes the floor 1e-4; not listed: a major below the model's zero, fewer than 2 neighbours; nothing listed without a true rate of the reference; a neighbour below the model's zero is left out; the level scales with birth_rate")
b7 <- kn_d2_frame_B7b(dm, c(`2.2.2` = 6000, `3.2.2` = 3000, `2.2.3` = 999, `7.7.7` = 1), depth0 = 100)
ok(grepl("1 state\\(s\\) with cells at the first time point are not in the true population", err_msg(kn_d2_frame_B7b(dm, c(`2.2.2` = 6000, `3.2.2` = 3000, `7.7.7` = 1000), depth0 = 100))),
   "B7b stops when a state with cells at the first time point is not in the snapshot (a label mismatch or another day)")
ok(identical(b7$frame$karyotype, dm$labels) && isTRUE(all.equal(b7$frame$mean, c(log(0.6 * 100), log(0.3 * 100), log(0.5 * 100 / 1e4), log(0.5 * 100 / 1e4), log(0.5 * 100 / 1e4), log(0.0999 * 100), log(0.5 * 100 / 1e4)))) &&
   identical(b7$frame$sd, c(0.1, 0.1, 1, 1, 1, 0.1, 1)) && b7$n_present == 3L && b7$n_absent == 4L && b7$population_size == 1e4 && nzchar(err_msg(kn_d2_frame_B7b(dm, NULL, 100))),
   "B7b, made-up case: present states at log(true frequency x cells sampled), sd 0.1; absent states at log(0.5 x cells sampled / population size), sd 1; every domain state once")
ok(identical(kn_d2_event_chromosomes(ls_d), as.integer(ls_d$drv_chr)) && length(ls_d$drv_chr) == 1L && all(ls_d$drv_ctx == 0L) && identical(kn_d2_event_chromosomes(ls_g), integer(0)) &&
   identical(kn_d2_event_chromosomes(ls_m), integer(0)) && identical(kn_d2_event_chromosomes(kn_build_landscape(cond[cond$condition_id == "MD-J3P4g-ctx-x2", ], 160001L, cond)), integer(0)) &&
   identical(kn_d2_event_chromosomes(kn_build_landscape(cond[cond$condition_id == "MD-J3P4g-iso-x2", ], 160001L, cond)), integer(0)),
   sprintf("O-L2: the chromosome of the chromosome event (%d) on the chr landscape; none on a GRF control, a patchy mixture, a context-event or an isolated-karyotype landscape", ls_d$drv_chr[1L]))

# 3b. the dry-run data set 1 (driver landscape, r1) and 2 (patchy mixture, lit2): frames against a slow recomputation
for (i in 1:2) {
  tr <- if (i == 1L) T1 else T2
  o <- oracle_of(i, "O-all+B7b", tr); dom <- o$domain; land <- P[[i]]$landscape; gen <- dsr$generator[i]; style <- rv_grf_style(gen)
  fq <- formals(karst::fit_sparse_joint)
  # the domain by hand: majors (share >= 1% at a time point and >= 3 cells), then their one-step neighbours with copy numbers 1..max+1
  cnt <- D[[i]]$counts; share <- pmax(cnt[, 1] / sum(cnt[, 1]), cnt[, 2] / sum(cnt[, 2])); maj <- rownames(cnt)[share >= 0.01 & rowSums(cnt) >= 3]
  nbm <- setdiff(kn_run2_stt_format_karyotypes(kn_run2_stt_one_step_neighbours(kn_run2_stt_parse_karyotypes(maj), 1, max(kn_run2_stt_parse_karyotypes(rownames(cnt))) + 1)), maj)
  ok(setequal(dom$labels, c(maj, nbm)) && identical(sort(dom$labels[seq_len(dom$n_major)]), sort(maj)) && dom$reference == which.max(dom$total) && dom$labels[dom$reference] == founder && dom$birth_rate == 1 &&
     dom$depth0 == 220, sprintf("data set %d: the frame's domain is the default call's (%d majors, %d states), the reference state is the founder", i, dom$n_major, length(dom$labels)))
  Kd <- dom$karyotypes
  f <- rv_fitness(land, Kd, style); r_slow <- ifelse(is.finite(f) & f > 0 & kn_run2_viable(Kd, land, gen), log(1 + 0.1 * f * (if (gen == "abm_alfak") 1 - dsr$beta_own[i] else 1)) / 0.1, NA_real_)
  rate <- kn_d2_true_rate(Kd, land, gen, dsr$beta_own[i])
  ok(isTRUE(all.equal(rate, r_slow, tolerance = 1e-14)) && o$info$domain$n_in_node_table > 0.9 * length(dom$labels) && identical(o$info$truth, NULL),
     sprintf("data set %d: true rates of the domain states = log(1 + 0.1 f) / 0.1 of the landscape's fitness (%d of %d states are nodes of the truth object, equal there)", i, o$info$domain$n_in_node_table, length(dom$labels)))
  # O-L1 by a double loop over all pairs
  th <- tr$summary$theta; obs <- dom$total > 0; flagged <- character(0); nl <- 0L
  for (a in seq_along(dom$labels)) for (b in seq_len(a - 1L)) {
    if (sum(abs(Kd[a, ] - Kd[b, ])) != 1L || !(obs[a] || obs[b]) || !is.finite(rate[a] - rate[b]) || abs(rate[a] - rate[b]) < th) next
    nl <- nl + 1L
    da <- sum(abs(Kd[a, ] - Kd[dom$reference, ])); db <- sum(abs(Kd[b, ] - Kd[dom$reference, ]))
    flagged <- c(flagged, dom$labels[if (da > db) a else b])
  }
  ok(identical(o$args$residual_wide, sort(unique(flagged), method = "radix")) && o$info$`O-L1`$n_large == nl && identical(o$info$`O-L1`$theta, th) && isTRUE(all.equal(th, attr(km_edge_truth(tr), "theta"))) &&
     !(founder %in% o$args$residual_wide) && o$args$residual_wide_sd == 1 && length(flagged) > 0L,
     sprintf("data set %d: O-L1 flags the far ends of the %d large steps of the domain (theta %.4f of the truth object = D1's km_edge_truth): %d karyotypes", i, nl, th, length(unique(flagged))))
  mult <- rv_landscape_parts(land, kn_run2_stt_parse_karyotypes(unique(flagged)), style)$multiplier
  ok(o$info$`O-L1`$n_wide_driver == sum(mult != 1) && (if (i == 1L) sum(mult != 1) >= 1L else sum(mult != 1) == 0L),
     sprintf("data set %d: %d of the flagged karyotypes carry a driver multiplier%s", i, sum(mult != 1), if (i == 1L) " (a chromosome-event landscape)" else " (no driver layer)"))
  # O-L3: rug_r of each major by hand
  bnd <- kn_run2_bounds(land)
  by_hand <- t(vapply(seq_len(dom$n_major), function(m) {
    k <- Kd[m, ]; x <- numeric(0)
    for (chr in 1:22) for (d in c(-1L, 1L)) { kk <- k; kk[chr] <- kk[chr] + d; if (kk[chr] < bnd$lo[chr] || kk[chr] > bnd$hi[chr]) next
      x <- c(x, kn_d2_true_rate(matrix(kk, 1L), land, gen, dsr$beta_own[i]) - rate[m]) }
    x <- x[is.finite(x)]; level <- 1 + rate[m] - rate[dom$reference]; y <- level + x
    c(rug = if (length(x) < 2L) NA_real_ else stats::sd(x), level = level, scale = if (sum(y > 0) < 2L) NA_real_ else stats::sd(log(y[y > 0] / level)))
  }, c(rug = 0, level = 0, scale = 0)))
  fr3 <- o$args$neighbourhood_scale; loc <- o$info$`O-L3`$local
  ok(isTRUE(all.equal(fr3$sd, pmax(by_hand[, "scale"], 1e-4))) && identical(fr3$karyotype, dom$labels[seq_len(dom$n_major)]) && isTRUE(all.equal(loc$rug_r, unname(by_hand[, "rug"]))) &&
     isTRUE(all.equal(loc$level, unname(by_hand[, "level"]))) && all(fr3$sd > 0.001 & fr3$sd < 1) && all(abs(fr3$sd / (loc$rug_r / loc$level) - 1) < 0.3),
     sprintf("data set %d: O-L3 gives each major the SD of the one-step differences of the log birth rate on the model's scale (%.3f to %.3f; within %.0f%% of the first-order rug_r / level; rug_r of DEFINITION 8 %.3f to %.3f per day)",
             i, min(fr3$sd), max(fr3$sd), 100 * max(abs(fr3$sd / (loc$rug_r / loc$level) - 1)), min(loc$rug_r), max(loc$rug_r)))
  fr4 <- o$args$parent_shift
  ok(isTRUE(all.equal(fr4$shift, log(1 + (rate[seq_len(dom$n_major)] - rate[dom$reference])))) && fr4$shift[fr4$karyotype == founder] == 0 && o$info$`O-L4`$n_centred == length(dom$labels) - dom$n_major,
     sprintf("data set %d: O-L4 gives each major log(1 + r_major - r_founder); every state that is not a major will be centred on its parent", i))
  ok(if (i == 1L) identical(o$args$driver_chromosomes, as.integer(ls_d$drv_chr)) && isTRUE(o$info$`O-L2`$acts) else is.null(o$args$driver_chromosomes) && identical(o$info$`O-L2`$acts, FALSE),
     if (i == 1L) "data set 1: O-L2 gives the chromosome of the event" else "data set 2 (no chromosome event): O-L2 adds no argument and is recorded as not acting")
  s0 <- P[[i]]$snapshots[["30"]]; fb <- o$args$initial_prior_override; pres <- fb$karyotype %in% names(s0)
  ok(identical(fb$karyotype, dom$labels) && isTRUE(all.equal(fb$mean[pres], log(as.numeric(s0[fb$karyotype[pres]]) / sum(s0) * 220))) && all(fb$mean[!pres] == log(0.5 * 220 / sum(s0))) &&
     all(fb$sd[pres] == 0.1) && all(fb$sd[!pres] == 1) && sum(pres) == 7L && identical(names(o$frame_sha256), c("O-L1", if (i == 1L) "O-L2", "O-L3", "O-L4", "B7b")),
     sprintf("data set %d: B7b lists every domain state (%d present in the true population of the first time point, %d absent); a hash per frame given", i, sum(pres), sum(!pres)))
}
o1 <- oracle_of(1L, "O-L1")
ok(identical(names(o1$args), c("residual_wide", "residual_wide_sd")) && identical(names(o1$info$options)[o1$info$options], "O-L1") && identical(unname(o1$info$acts), TRUE) &&
   identical(names(oracle_of(1L, "B7b")$args), "initial_prior_override") && identical(names(oracle_of(2L, "O-L3+B7b")$args), c("neighbourhood_scale", "initial_prior_override")),
   "a variant adds the arguments of its own options only")
Tflat <- T1; Tflat$summary$theta <- Inf
of <- oracle_of(1L, "O-L1", Tflat)
ok(length(of$args) == 0L && identical(unname(of$info$acts), FALSE) && of$info$`O-L1`$n_wide == 0L, "O-L1 with no large step (as on the flat landscape): no argument, recorded as not acting (the fit is then the default fit)")
# the flat landscape (N-flat: O-all runs there; D1 4.2, RUN-2 open point 4): no large step, every local SD 0, every shift 0
ls_flat <<- kn_build_landscape(cond[cond$condition_id == "N-flat", ], 160001L, cond)
PF <- P[[1]]; PF$landscape <- ls_flat; rowF <- dsr[1, ]; rowF$condition_id <- "N-flat"; rowF$set <- "M-G controls"
TF <- kn_run2_truth_object(D[[1]], PF, rowF)
oflat <<- kn_d2_oracle("O-all", D[[1]]$counts, diff(times_of(1L)), dsr$beta_own[1], TF, ls_flat, "abm_karst", dsr$beta_own[1], NULL)
ok(TF$summary$theta == 0.005 && TF$summary$n_large_all == 0L && identical(names(oflat$args), c("neighbourhood_scale", "parent_shift")) && all(oflat$args$neighbourhood_scale$sd == 1e-4) &&
   all(oflat$args$parent_shift$shift == 0) && identical(unname(oflat$info$acts), c(FALSE, FALSE, TRUE, TRUE)) && oflat$info$`O-L3`$n_floor == oflat$domain$n_major,
   "O-all on the flat landscape: O-L1 and O-L2 do not act; O-L3 gives every neighbourhood the floor 1e-4 (true local SD 0); O-L4 gives every major the shift 0")
# the other generator (ABM-alfak: true rate log(1 + 0.1 f (1 - beta)) / 0.1) on a two-time-point data set of population 3
DA <- mk_ds(P[[3]], "T2-i1-d2", c(0, 30), 220); rowA <- dsr[3, ]; rowA$design_id <- "T2-i1-d2"; rowA$n_tp <- 2L; rowA$dataset_id <- DA$dataset_id; rowA$cutoff_day <- 30
TA <- kn_run2_truth_object(DA, P[[3]], rowA)
oa <- kn_d2_oracle("O-all+B7b", DA$counts, 30, dsr$beta_own[3], TA, ls_g, "abm_alfak", dsr$beta_own[3], P[[3]]$snapshots[["0"]])
fa <- rv_fitness(ls_g, oa$domain$karyotypes, rv_grf_style("abm_alfak")); ra <- log(1 + 0.1 * fa * (1 - dsr$beta_own[3])) / 0.1; ra[!(is.finite(fa) & fa > 0)] <- NA
ok(isTRUE(all.equal(kn_d2_true_rate(oa$domain$karyotypes, ls_g, "abm_alfak", dsr$beta_own[3]), ra, tolerance = 1e-14)) &&
   isTRUE(all.equal(oa$args$parent_shift$shift, log(1 + ra[seq_len(oa$domain$n_major)] - ra[oa$domain$reference]))) && nrow(oa$args$initial_prior_override) == length(oa$domain$labels) &&
   identical(names(oa$args), c("residual_wide", "residual_wide_sd", "neighbourhood_scale", "parent_shift", "initial_prior_override")),
   "ABM-alfak: the frames use its true-rate formula (1 - beta inside the log); O-all+B7b gives every frame but O-L2's on a GRF control")
Tbad <- T1; Tbad$nodes$rate[match(founder, Tbad$nodes$karyotype)] <- Tbad$nodes$rate[match(founder, Tbad$nodes$karyotype)] + 1e-9
ok(grepl("differ from the truth object", err_msg(oracle_of(1L, "O-L4", Tbad))), "a truth object whose node rates are not the landscape's stops the frame builder")
Tnone <- T1; Tnone$nodes$karyotype <- paste0("0.", Tnone$nodes$karyotype)
Pbad <- P[[1]]; names(Pbad$snapshots[["30"]]) <- paste0("0.", names(Pbad$snapshots[["30"]]))
ok(grepl("no state of the domain is a node of the truth object", err_msg(oracle_of(1L, "O-L3", Tnone))) &&
   grepl("not in the true population of that day", err_msg(kn_d2_oracle("B7b", D[[1]]$counts, diff(times_of(1L)), dsr$beta_own[1], T1, ls_d, "abm_karst", dsr$beta_own[1], Pbad$snapshots[["30"]]))),
   "stops (D3 F10): no domain state is a node of the truth object; a state with cells at the first time point is missing from the snapshot")
}

if (any(4:5 %in% sections)) {
tdir <- file.path(tmp_out, "tables"); dir.create(tdir, showWarnings = FALSE)
wr_rec <- function(f) writeLines(c("item\tvalue", "status\tsynthetic"), paste0(f, ".run.tsv"))
for (i in 1:4) {
  g <- P[[i]]$row$generator
  pf <- file.path(tmp_out, "populations", g, paste0(P[[i]]$row$population_id, ".rds")); dir.create(dirname(pf), recursive = TRUE, showWarnings = FALSE); saveRDS(P[[i]], pf); wr_rec(pf)
  df <- file.path(tmp_out, "datasets", g, paste0(D[[i]]$dataset_id, ".rds")); dir.create(dirname(df), recursive = TRUE, showWarnings = FALSE); saveRDS(D[[i]], df); wr_rec(df)
}
}

if (4L %in% sections) {
cat("== 4. the plug-in through the runner (child processes; records against RECORD_SPEC 4) ==\n")
R_ <- function(ds, ...) kn_run2_rows(ds, ...)
v1 <- c("O-L1", "O-L2", "O-L3", "O-L4", "O-all", "B7b", "O-all+B7b")
fit_tab <- kn_run2_finish(c(lapply(v1, function(v) R_(dsr[1, ], "fit", "D4", "karst", "oracle", v)),
                            list(R_(dsr[2, ], "fit", "D4", "karst", "oracle", "O-L3+B7b"), R_(dsr[2, ], "fit", "E4", "karst", "default", "B7b"), R_(dsr[2, ], "fit", "D4", "karst", "oracle", "O-L2"),
                                 R_(dsr[3, ], "fit", "E4", "karst", "default", "B7b"), R_(dsr[1, ], "fit", "test", "karst", "oracle", "default"),
                                 R_(dsr[4, ], "fit", "D4", "karst", "oracle", "O-all+B7b"))))
truth_tab <- kn_run2_table_truth(dsr)
kn_run2_write_tsv(fit_tab, file.path(tdir, "d2_fit.tsv")); kn_run2_write_tsv(truth_tab, file.path(tdir, "d2_truth.tsv"))
child <- function(script, table, task, kind, method, libs = lib_oracle, env = character(0), plugins = "R/kn_d2_plugins.R", out_root = NULL) {
  e <- c(paste0("KN_STUDY=", study), paste0("KN_OUT=", tmp_out), paste0("RVSIM_LIB=", rvsim_v4), paste0("KN_RUN2_PLUGINS=", plugins), paste0("KN_RUN2_KIND=", kind), paste0("KN_RUN2_METHOD=", method),
         paste0("R_LIBS=", paste(libs, collapse = ":")), if (!is.null(out_root)) paste0("KN_RUN2_OUT=", out_root), env)
  t0 <- proc.time()[["elapsed"]]
  o <- suppressWarnings(system2("Rscript", c(file.path(study, "R", script), file.path(tdir, table), task), stdout = TRUE, stderr = TRUE, env = e))
  list(status = if (is.null(attr(o, "status"))) 0L else attr(o, "status"), out = o, seconds = proc.time()[["elapsed"]] - t0)
}
tk <- function(id) fit_tab$task[fit_tab$row_id == id]
out_of <- function(tab, id, root = file.path(tmp_out, "run2")) kn_run2_out_file(root, tab[tab$row_id == id, ])
for (i in c(1L, 2L, 4L)) { r <- child("kn_run2_truth.R", "d2_truth.tsv", truth_tab$task[truth_tab$dataset_id == dsr$dataset_id[i]], "truth", "none"); ok(r$status == 0L, sprintf("truth object %d: exit 0", i)) }
tobj <- lapply(c(1L, 2L, 4L), function(i) readRDS(out_of(truth_tab, paste0(dsr$dataset_id[i], "__truth")))$truth)
tobj <- list(tobj[[1]], tobj[[2]], NULL, tobj[[3]])                                 # by data set number
ok(identical(tobj[[1]]$nodes, T1$nodes) && identical(tobj[[1]]$summary, T1$summary) && identical(tobj[[2]]$nodes, T2$nodes),
   "the truth object the plug-in rebuilds in memory is the stored one (same nodes, same theta)")
spec4 <- c("dataset_id", "population_id", "base_seed", "base_id", "condition_id", "set", "rate_id", "rate_level", "generator", "design_id", "split", "cutoff_day", "n_tp",
           "fit_id", "row_id", "method", "variant", "arm", "arms_served", "plugin", "beta_given", "status", "message", "convergence", "minobs", "minobs_source", "map", "domain",
           "prediction", "prediction_on", "extra", "state", "seed", "seed_key", "scored_fit", "seconds", "peak_memory", "memory_tier", "code_hash", "runner_hash", "method_hash",
           "library_hash", "node", "truth_read", "warnings", "record_spec", "runner_version", "map_status", "no_map_reason")
idn <- kn_d2_identity(study)
fits <- list()
jobs <- c(lapply(v1, function(v) list(1L, "oracle", v)), list(list(2L, "oracle", "O-L3+B7b"), list(2L, "default", "B7b"), list(2L, "oracle", "O-L2")))
for (j in jobs) {
  i <- j[[1]]; arm <- j[[2]]; v <- j[[3]]
  id <- kn_run2_fit_id_for(dsr$dataset_id[i], "karst", arm, v, dsr$rate_id[i])
  r <- child("kn_run2_task.R", "d2_fit.tsv", tk(id), "fit", "karst", env = "KN_RUN2_REQUIRE_NODES=1")
  cat(sprintf("   | %s: exit %d in %.0f s; %s\n", id, r$status, r$seconds, utils::tail(r$out, 1)))
  f <- if (file.exists(out_of(fit_tab, id))) readRDS(out_of(fit_tab, id)) else NULL
  fits[[paste(i, arm, v)]] <- f
  tag <- sprintf("%s on data set %d (%s arm)", v, i, arm)
  ok(r$status == 0L && !is.null(f) && identical(f$status, "ok"), sprintf("fit %s: exit 0, status ok (%s)", tag, if (is.null(f)) paste(utils::tail(r$out, 2), collapse = " | ") else f$message))
  if (is.null(f) || !identical(f$status, "ok")) next
  on <- kn_d2_options(v); ex <- f$extra
  ok(all(spec4 %in% names(f)) && f$method == "karst" && f$variant == v && f$plugin == "karst" && isTRUE(f$truth_read) && is.null(f$state) &&
     f$beta_given == (if (arm == "oracle") dsr$beta_own[i] else 5e-5) && f$arm == (if (dsr$rate_id[i] == "r1") "both" else arm) && f$seed == kn_run2_seed(kn_run2_fit_seed_key(dsr$dataset_id[i], "karst", v)) &&
     f$minobs == 10L, sprintf("  %s: every field of RECORD_SPEC 4; beta given = %s; truth_read TRUE; seed from the key of the variant", tag, format(f$beta_given)))
  ok(identical(ex$patch_sha256, kn_d2_patch_sha256(v, idn)) && identical(ex$build_sha256, idn$build_sha256) && identical(f$library_hash, idn$build_sha256) && identical(ex$patch_order_sha256, idn$order_sha256) &&
     identical(ex$d2_build$build, "oracle") && identical(ex$identity_gate$verdict, "PASS") && identical(ex$identity_gate$oracle_build_sha256, ex$build_sha256) && identical(ex$identity_gate, idn$gate) && (if (on[["B7b"]]) is.character(ex$frame_sha256) && nchar(ex$frame_sha256) == 64L && identical(ex$frame_sha256, unname(ex$oracle_frame_sha256[["B7b"]])) else is.null(ex$frame_sha256)),
     sprintf("  %s: patch_sha256, build_sha256 (= the library hash of the run record, = the gate's oracle build)%s", tag, if (on[["B7b"]]) ", frame_sha256 of the B7b frame" else "; no frame hash without B7b"))
  want_args <- unname(c(if (on[["O-L1"]]) c("residual_wide", "residual_wide_sd"), if (on[["O-L2"]] && i == 1L) "driver_chromosomes", if (on[["O-L3"]]) "neighbourhood_scale", if (on[["O-L4"]]) "parent_shift",
                        if (on[["B7b"]]) "initial_prior_override"))
  ok(identical(ex$oracle_arguments, if (length(want_args)) want_args else NULL) && identical(ex$oracle$variant, v) && identical(ex$oracle$options, on) && identical(ex$oracle$beta$check, if (arm == "oracle") "own rate" else "default rate") &&
     ex$oracle$beta$own == dsr$beta_own[i] && isTRUE(all.equal(ex$oracle$truth$theta, tobj[[i]]$summary$theta)) && ex$rebuild_gradient < 1e-5 && ex$map_outside_Rd == 0L && identical(f$map_status, "ok"),
     sprintf("  %s: the arguments given (%s), the beta check, theta of the stored truth object, rebuild gradient %.1e", tag, paste(ex$oracle_arguments, collapse = ", "), ex$rebuild_gradient))
  mg <- ex$oracle$major_gap
  ok(is.list(mg) && mg$n_major == 7L && mg$n_listed == 7L && mg$n_gap == 6L && is.finite(mg$median_abs) && mg$max_abs >= mg$median_abs && isTRUE(mg$reference_is_major),
     sprintf("  %s: the gap between the fitted and the true levels of the 6 majors beside the reference: median %.3f, largest %.3f (log birth rate)", tag, mg$median_abs, mg$max_abs))
  nodes <- tobj[[i]]$nodes$karyotype; pr <- f$prediction; mp <- f$map
  ok(f$prediction_on == "nodes" && setequal(pr$karyotype, nodes) && all(is.finite(pr$fitness)) && all(is.finite(pr$sd)) && is.logical(mp$in_domain) && !anyNA(mp$in_domain) && all(is.finite(mp$mean)) &&
     is.character(f$domain) && identical(sort(f$domain), sort(oracle_of(i, v)$domain$labels)) && is.null(err_of(km_check_prediction(pr))) && is.finite(km_fit_measures(tobj[[i]], pr)$rmse_d1),
     sprintf("  %s: prediction on the %d nodes (D1's km_check_prediction passes, km_fit_measures gives an RMSE at distance 1), map on R_d with in_domain, the domain of the frames", tag, length(nodes)))
}
g <- function(key) fits[[key]]
if (!is.null(g("1 oracle O-L1")) && !is.null(g("1 oracle O-all"))) {
  a <- g("1 oracle O-L1")$extra; b <- g("1 oracle O-all")$extra; o <- oracle_of(1L, "O-all+B7b")
  ok(identical(a$oracle$`O-L1`$wide, o$args$residual_wide) && identical(a$oracle_frame_sha256[["O-L1"]], o$frame_sha256[["O-L1"]]) && identical(b$oracle_frame_sha256, o$frame_sha256[c("O-L1", "O-L2", "O-L3", "O-L4")]) &&
     identical(unname(a$option_diagnostics$residual_wide), c(length(o$args$residual_wide), length(o$args$residual_wide))) && identical(b$oracle$`O-L2`$chromosomes, as.integer(ls_d$drv_chr)) &&
     identical(g("1 oracle O-all+B7b")$extra$frame_sha256, o$frame_sha256[["B7b"]]),
     "the frames in the records are those the frame builder gives for the data set (same hashes); O-all carries all four")
  m <- function(key) { p <- g(key)$prediction; stats::setNames(p$fitness, p$karyotype) }
  d <- vapply(c("1 oracle O-L1", "1 oracle O-L2", "1 oracle O-L3", "1 oracle O-L4", "1 oracle B7b"), function(k) max(abs(m(k) - m("1 oracle O-all")[names(m(k))])), 0)
  ok(all(d > 1e-6) && length(unique(vapply(c("1 oracle O-L1", "1 oracle O-L2", "1 oracle O-L3", "1 oracle O-L4", "1 oracle B7b", "1 oracle O-all", "1 oracle O-all+B7b"), function(k) digest::digest(m(k)), ""))) == 7L,
     "the seven variants give seven different predictions on the same data set")
}
if (!is.null(g("2 oracle O-L2"))) {
  ex <- g("2 oracle O-L2")$extra
  ok(is.null(ex$oracle_arguments) && identical(unname(ex$oracle$acts), FALSE) && nchar(ex$patch_sha256) > 64L, "O-L2 on a landscape without a chromosome event: a fit with no oracle argument, recorded as not acting")
}
if (!is.null(g("1 oracle O-L4")) && !is.null(g("1 oracle O-L1"))) {
  gap4 <- g("1 oracle O-L4")$extra$oracle$major_gap; l4 <- g("1 oracle O-L4")$extra$oracle$`O-L4`; l1 <- g("1 oracle O-L1")$extra$oracle$`O-L1`; l3 <- g("1 oracle O-L3")$extra$oracle$`O-L3`
  ok(l4$n_listed == gap4$n_listed && isTRUE(l4$acts) && is.numeric(l1$n_wide_driver) && l1$n_wide_driver >= 1L && l1$n_wide_driver <= l1$n_wide && is.data.frame(l3$local) &&
     all(c("rug_r", "level", "scale") %in% names(l3$local)) && l3$n_listed == 7L,
     sprintf("the records name what RECORD_SPEC 11 lists: n_listed of O-L4 (%d), the flagged states with a driver multiplier (%d of %d), the local table of O-L3", l4$n_listed, l1$n_wide_driver, l1$n_wide))
}
# a fit without an alfak-format map (D3 F1; RECORD_SPEC 10): data set 4, O-all+B7b, through the runner
id4 <- kn_run2_fit_id_for(dsr$dataset_id[4], "karst", "oracle", "O-all+B7b", dsr$rate_id[4])
r <- child("kn_run2_task.R", "d2_fit.tsv", tk(id4), "fit", "karst", env = "KN_RUN2_REQUIRE_NODES=1")
cat(sprintf("   | %s: exit %d in %.0f s; %s\n", id4, r$status, r$seconds, utils::tail(r$out, 1)))
f4 <- if (file.exists(out_of(fit_tab, id4))) readRDS(out_of(fit_tab, id4)) else NULL
ok(r$status == 0L && !is.null(f4) && identical(f4$status, "ok") && is.null(f4$map) && identical(f4$map_status, "none") && grepl("no frequent karyotypes", f4$no_map_reason) && max(rowSums(D[[4]]$counts)) < 10,
   sprintf("an oracle fit of a data set where no karyotype has 10 cells: a scored fit, status ok, no map, the reason recorded (%s)", if (is.null(f4)) paste(utils::tail(r$out, 2), collapse = " | ") else f4$no_map_reason))
if (!is.null(f4) && identical(f4$status, "ok")) {
  ex <- f4$extra; pr <- f4$prediction
  ok(f4$prediction_on == "nodes" && setequal(pr$karyotype, tobj[[4]]$nodes$karyotype) && all(is.finite(pr$fitness)) && is.character(f4$domain) && length(f4$domain) > 0L && isTRUE(ex$no_map),
     sprintf("  the fit without a map has its prediction on the %d nodes and its domain: package D scores it", nrow(pr)))
  ok(identical(ex$patch_sha256, kn_d2_patch_sha256("O-all+B7b", idn)) && identical(ex$build_sha256, idn$build_sha256) && nchar(ex$frame_sha256) == 64L && identical(ex$oracle$variant, "O-all+B7b") &&
     all(c("residual_wide", "neighbourhood_scale", "parent_shift", "initial_prior_override") %in% ex$oracle_arguments) && is.list(ex$oracle$major_gap) && ex$oracle$major_gap$n_gap == ex$oracle$major_gap$n_listed - 1L &&
     is.finite(ex$rebuild_gradient), "  it carries the D2 hashes, the frame hash, what the oracle gave and the gap, as every oracle record")
}
# a series design: recorded as "not defined", no fit
id3 <- kn_run2_fit_id_for(dsr$dataset_id[3], "karst", "default", "B7b", dsr$rate_id[3])
r <- child("kn_run2_task.R", "d2_fit.tsv", tk(id3), "fit", "karst")
f3 <- if (file.exists(out_of(fit_tab, id3))) readRDS(out_of(fit_tab, id3)) else NULL
ok(r$status == 0L && !is.null(f3) && f3$status == "error" && grepl("^not defined: the oracle variant B7b needs two time points", f3$message) && is.null(f3$map) && isTRUE(f3$extra$not_defined) && nchar(f3$extra$build_sha256) == 64L,
   "B7b on a four-time-point design: the recorded outcome `error: not defined ... needs two time points`, no fit, no map")
# the default variant is not this plug-in's; another karst library is a defect
r <- child("kn_run2_task.R", "d2_fit.tsv", tk(kn_run2_fit_id(dsr$dataset_id[1], "karst", "both", "default")), "fit", "karst")
ok(r$status == 1L && any(grepl("does not run variant default", r$out)), "the `default` variant is refused by the oracle plug-in (E2's plug-in runs it)")
if (have_base) {
  r <- child("kn_run2_task.R", "d2_fit.tsv", tk(kn_run2_fit_id_for(dsr$dataset_id[1], "karst", "oracle", "O-L1", "r1")), "fit", "karst", libs = lib_base, out_root = file.path(tmp_out, "run2_wrong"))
  ok(r$status == 1L && any(grepl("need the D2 oracle build", r$out)) && !file.exists(out_of(fit_tab, kn_run2_fit_id_for(dsr$dataset_id[1], "karst", "oracle", "O-L1", "r1"), file.path(tmp_out, "run2_wrong"))),
     "the base build first in R_LIBS: the task fails (exit 1, a defect), no record")
} else skip("wrong library (no base library)")
# a rerun skips; determinism into a new results root
id1 <- kn_run2_fit_id_for(dsr$dataset_id[1], "karst", "oracle", "O-L4", "r1")
r <- child("kn_run2_task.R", "d2_fit.tsv", tk(id1), "fit", "karst", env = "KN_RUN2_REQUIRE_NODES=1")
ok(r$status == 0L && any(grepl("^EXISTS", r$out)), "a rerun of a finished oracle fit is skipped (its record verifies)")
alt <- file.path(tmp_out, "run2_again")
r <- child("kn_run2_task.R", "d2_fit.tsv", tk(id1), "fit", "karst", env = c("KN_RUN2_REQUIRE_NODES=1", paste0("KN_RUN2_NODES=", file.path(tmp_out, "run2", "truths", "truth"))), out_root = alt)
f_again <- if (file.exists(out_of(fit_tab, id1, alt))) readRDS(out_of(fit_tab, id1, alt)) else NULL
f_first <- g("1 oracle O-L4")
ok(r$status == 0L && !is.null(f_again) && !is.null(f_first) && identical(f_again$map, f_first$map) && identical(f_again$prediction, f_first$prediction) && identical(f_again$extra$oracle, f_first$extra$oracle),
   "the same oracle fit into a new results root: identical map, prediction and oracle record")
}

if (5L %in% sections) {
cat("== 5. identity off = base at the level of the plug-in's own call ==\n")
if (have_base) {
  # the E2 call (kn_e2_run_karst) on the base build, in a child process, against kn_d2_run_karst with no oracle argument here (oracle build)
  inp <- lapply(1:4, function(i) { key <- kn_run2_fit_seed_key(dsr$dataset_id[i], "karst", "default")
    list(train = list(counts = D[[i]]$counts), beta = dsr$beta_own[i], seed = kn_run2_seed(key), seed_key = key) })
  ifile <- file.path(tmp_out, "identity_inputs.rds"); bfile <- file.path(tmp_out, "identity_base.rds")
  saveRDS(inp, ifile)
  code <- paste(
    "a <- commandArgs(TRUE); Sys.setenv(KN_STUDY = a[3]); library(digest)",
    "for (f in c('kn_run2_lib.R', 'kn_run2_truth_lib.R', 'kn_e2_lib.R', 'kn_e2_fit.R')) source(file.path(a[3], 'R', f))",
    "x <- readRDS(a[1])",
    "out <- lapply(x, function(i) { r <- suppressWarnings(kn_e2_run_karst(i, NULL)); r$state$fit$diagnostics$seconds <- NULL; r$extra$build <- NULL; r })",
    "saveRDS(list(out = out, build = utils::packageDescription('karst')$KnD2Build), a[2])", sep = "; ")
  o <- system2("Rscript", c("--vanilla", "-e", shQuote(code), ifile, bfile, study), env = paste0("R_LIBS=", lib_base), stdout = TRUE, stderr = TRUE)
  bv <- if (file.exists(bfile)) readRDS(bfile) else NULL
  ok(!is.null(bv) && identical(bv$build, "base"), paste0("the E2 call ran on the base build in a child process", if (is.null(bv)) paste0(": ", paste(utils::tail(o, 3), collapse = " | ")) else ""))
  for (i in 1:4) {
    mine <- suppressWarnings(kn_d2_run_karst(inp[[i]], list()))
    grad <- mine$rebuild_gradient
    mine$state$fit$diagnostics$seconds <- NULL; mine$extra$build <- NULL; mine$rebuild_gradient <- NULL
    theirs <- if (is.null(bv)) NULL else bv$out[[i]]
    if (i == 4L) {
      # the data set without a map (D3 F1): the same scored fit from both, status ok, map NULL, the same reason
      ok(!is.null(theirs) && identical(mine$status, "ok") && is.null(mine$map) && is.null(theirs$map) && identical(mine$no_map_reason, theirs$no_map_reason) && grepl("no frequent karyotypes", mine$no_map_reason) &&
         identical(mine$domain, theirs$domain) && identical(names(mine), names(theirs)),
         "data set 4 (no karyotype with 10 cells): E2's call on the base build and the oracle build with no option give the same fit without a map (status ok, map NULL, the reason)")
    } else {
      ok(!is.null(theirs) && identical(mine$map, theirs$map) && identical(mine$domain, theirs$domain) && identical(mine$convergence, theirs$convergence),
         sprintf("data set %d (%d time points, beta %s): the map of the oracle build with no option is identical() to E2's call on the base build", i, ncol(D[[i]]$counts), format(dsr$beta_own[i])))
    }
    ok(!is.null(theirs) && identical(mine$state$fit, theirs$state$fit) && identical(mine$extra, theirs$extra) && is.finite(grad) && grad < 1e-5,
       sprintf("  data set %d: the whole fit object (all fields but the seconds) and E2's extra fields are identical(); rebuild gradient %.1e", i, grad))
    if (i != 3L && !is.null(theirs)) {
      nodes <- sort((if (i == 1L) T1 else if (i == 2L) T2 else truth_of(4L))$nodes$karyotype)
      ok(identical(kn_e2_predict_karst(mine$state, nodes), kn_e2_predict_karst(theirs$state, nodes)), sprintf("  data set %d: the prediction on the node table is identical()", i))
    }
  }
  # in this session (one build): the extended function with no oracle argument against E2's own function
  e2_here <- suppressWarnings(kn_e2_run_karst(inp[[4]], NULL)); d2_here <- suppressWarnings(kn_d2_e2_karst(inp[[4]], NULL))
  e2_here$state$fit$diagnostics$seconds <- NULL; d2_here$state$fit$diagnostics$seconds <- NULL
  ok(identical(e2_here, d2_here), "in one session: E2's function and the extended function with no oracle argument return identical() results")
} else skip("identity against the base build (no base library)")
# a map outside R_d stays E2's defect in the extended function (D3 F1): R_d made empty for one call
g_out <- kn_d2_e2_karst; env_out <- new.env(parent = environment(kn_d2_e2_karst)); env_out$kn_e2_Rd <- function(...) character(0); environment(g_out) <- env_out
key <- kn_run2_fit_seed_key(dsr$dataset_id[1], "karst", "O-L1")
e_out <- err_of(suppressWarnings(g_out(list(train = list(counts = toy_counts), beta = toy_beta, seed = kn_run2_seed(key), seed_key = key), NULL, oracle_args = list(residual_wide = toy_labels[4L]))))
ok(inherits(e_out, "kn_run2_fail") && kn_run2_fatal_error(e_out) && grepl("outside R_d", conditionMessage(e_out)),
   "a map with karyotypes outside R_d is a defect in the oracle fit as in E2's (the plug-in passes it on: the task fails)")
# O-all on the flat landscape runs (the scales at the floor 1e-4): one fit with the plug-in's own call
if (exists("oflat")) {
  key <- kn_run2_fit_seed_key(dsr$dataset_id[1], "karst", "O-all")
  ff <- err_of(rflat <- suppressWarnings(kn_d2_run_karst(list(train = list(counts = D[[1]]$counts), beta = dsr$beta_own[1], seed = kn_run2_seed(key), seed_key = key), oflat$args)))
  ok(is.null(ff) && identical(rflat$status, "ok") && all(is.finite(rflat$map$mean)) && rflat$rebuild_gradient < 1e-4 &&
     identical(unname(rflat$state$fit$diagnostics$neighbourhood_scale[["states"]]), length(oflat$domain$labels)),
     sprintf("O-all with the flat landscape's frames: the fit runs (every state at the scale 1e-4; convergence code %s)", if (is.null(ff)) format(rflat$convergence) else conditionMessage(ff)))
} else skip("O-all on the flat landscape (section 3 not run)")
# the identity script (R/kn_d2_identity.R; run once per library by build/d2/identity_local.sh and hpc/d2_identity.sh)
source(file.path(study, "R", "kn_d2_identity.R"))                    # functions only: it runs only as the script of an Rscript call
ids <- kn_d2_identity_datasets()
ok(length(ids) == 4L && all(vapply(1:3, function(i) identical(ids[[i]]$counts, D[[i]]$counts), NA)) && identical(ids[[2]]$betas, c(5e-5, 0.00049)) && identical(ids[[3]]$betas, c(5e-5, 0.00011)) &&
   identical(ids[[1]]$betas, 5e-5) && identical(ids[[4]]$counts, D[[2]]$counts) && identical(ids[[4]]$betas, 0.0022) && sum(lengths(lapply(ids, `[[`, "betas"))) == 6L,
   "the identity script's data sets are the dry-run data sets (identical counts); 6 fits: each at 5e-5, at its level's rate where that differs, and the second once more at 0.0022")
fake <- function(v) list(info = list(build = "x", so_sha256 = "0", R = "R", platform = "p"),
                         fits = list(case1 = list(fit = list(a = 1, b = v), landscape = data.frame(k = "2.2", mean = 0.5), bootstrap_res = list(1), prediction = data.frame(k = "2.2", f = v))))
fa <- file.path(tmp_out, "id_a.rds"); fb <- file.path(tmp_out, "id_b.rds"); fc <- file.path(tmp_out, "id_c.rds")
saveRDS(fake(0.25), fa); saveRDS(fake(0.25), fb); saveRDS(fake(0.25 + 1e-16 * 4), fc)
cmp <- function(...) { o <- suppressWarnings(system2("Rscript", c("--vanilla", file.path(study, "R", "kn_d2_identity.R"), "compare", ...), stdout = TRUE, stderr = TRUE,
                                                     env = c(paste0("KN_STUDY=", study), paste0("KN_OUT=", tmp_out)))); list(status = if (is.null(attr(o, "status"))) 0L else attr(o, "status"), out = o) }
c1 <- cmp(fa, fb, "--out", file.path(tmp_out, "id_ab.tsv")); c2 <- cmp(fa, fb, fc)
ok(c1$status == 0L && any(grepl("^IDENTITY PASS: 4 of 4", c1$out)) && file.exists(file.path(tmp_out, "id_ab.tsv")) && c2$status == 1L && any(grepl("^IDENTITY FAIL: 6 of 8", c2$out)) &&
   any(grepl("^DIFF id_c.rds vs id_a.rds \\| case1 \\| fit \\(differs in: b\\)", c2$out)),
   "the identity script's compare: exit 0 and IDENTITY PASS when every object is identical(); exit 1 and IDENTITY FAIL on a difference of one unit in the last place, naming the field")
}

cat(sprintf("\n%d passed, %d failed, %d skipped\n", n_ok, fails, n_skip))
if (fails > 0L) quit(status = 1L)
