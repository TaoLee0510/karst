# test_kn_l2d_s6_entry_Ver2.R -- Ver2 of R/tests/test_kn_l2d_s6_entry.R (unchanged), step 6.13fix (L2D_6.13fix) of line L2d (stage 6): the same test for the code set v6 (the unit step and the score step of Ver4, the forecast shell scripts of Ver5 and the prep script of Ver4); section 1 compares them with the set v5. The rest of the text is the earlier test's.
# test_kn_l2d_s6_entry.R -- step 6.12fix of line L2d (stage 6): the real call path of every R script of stage 6's code set, in a fresh R process.
#
#   Rscript R/tests/test_kn_l2d_s6_entry_Ver2.R      (KN_L2D_S6ENTRY_SCRATCH names the scratch folder, else tempdir(); the default macOS tempdir is fine)
#
# Why: two defects of stage 6 were found on RED only (step 6.12): the export task called a function that its script block did not load, and the score script's
# `--presence` mode died on `KL2F`, which a top-level line used before the script block had sourced the library. Every earlier test called functions with the
# environment already loaded. This test runs the scripts as the job scripts run them (`Rscript <file> <mode> ...`, one fresh process per call) on a SYNTHETIC mirror of
# the study (a copy of R/, made-up design tables with made-up ids, a stub package called karst, made-up one-row task tables), and has four kinds of checks:
#   1  the new files: the earlier versions are unchanged (sha256 of the list code_set_s6_v4.txt), every changed line of a new version is marked `L2D-S6 fix3`, and the
#      new versions of the shell scripts differ from their earlier versions in names only (shown by applying the renaming to the earlier text);
#   2  each R script of the set is loaded alone in a fresh process, as the script runs its own top level before the script block (the defect of the score script);
#   3  the unresolved global names of every function of the files that the script block loads (codetools::findGlobals), and which of them a function of the script
#      itself can reach (the defect of the export script);
#   4  every mode of every script run in a fresh process, past the setup and the dispatch, to the mode's own first input (a stop of the script's own, not an error
#      of resolution), and the whole presence mode and the export task up to the gate on a one-row made-up table. Each defect has a "made to fail" check: the earlier
#      version shows it.
# The tests read no data set, population, fit or forecast of the study: every fixture is made here, in the scratch folder. One R process at a time.
args_ <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args_[grep("^--file=", args_)])))
study <- normalizePath(file.path(here, "..", ".."))
scratch <- Sys.getenv("KN_L2D_S6ENTRY_SCRATCH", file.path(tempdir(), "entry_scratch")); unlink(scratch, recursive = TRUE); dir.create(scratch, recursive = TRUE)
scratch <- normalizePath(scratch)
rscript <- file.path(R.home("bin"), "Rscript"); rbin <- file.path(R.home("bin"), "R")
n_ok <- 0L; fails <- 0L
ok <- function(cond, msg) { if (isTRUE(cond)) { n_ok <<- n_ok + 1L; cat("PASS", msg, "\n") } else { fails <<- fails + 1L; cat("FAIL", msg, "\n") } }
rl <- function(f) readLines(file.path(study, f), warn = FALSE)
sha_of <- function(f) digest::digest(file = file.path(study, f), algo = "sha256")
`%||%` <- function(a, b) if (is.null(a)) b else a

new_r <- c("R/kn_l2d_s6_fc_units_Ver4.R", "R/kn_l2d_s6_fc_score_Ver4.R")
new_sh <- file.path("hpc", c("l2d_s6_fc_submit_Ver5.sh", "l2d_s6_fc_array_task_Ver5.sh", "l2d_s6_fc_job_Ver5.sh", "l2d_s6_fc_job_submit_Ver5.sh", "l2d_s6_fc_prep_Ver4.sh"))
all_sh <- file.path("hpc", c("l2d_s6_submit_Ver4.sh", "l2d_s6_array_task_Ver4.sh", "l2d_s6_job_Ver4.sh", "l2d_s6_job_submit_Ver4.sh", "l2d_s6_fc_submit_Ver5.sh", "l2d_s6_fc_array_task_Ver5.sh",
                             "l2d_s6_fc_job_Ver5.sh", "l2d_s6_fc_job_submit_Ver5.sh", "l2d_s6_fc_prep_Ver4.sh", "l2d_s6_xb_dscores_submit_Ver4.sh", "l2d_s6_xb_dscores_job_Ver4.sh"))
old_of <- function(f) {
  if (f == "R/kn_l2d_s6_fc_units_Ver4.R") return("R/kn_l2d_s6_fc_units_Ver3.R")
  if (f == "R/kn_l2d_s6_fc_score_Ver4.R") return("R/kn_l2d_s6_fc_score_Ver3.R")
  if (f == "hpc/l2d_s6_fc_prep_Ver4.sh") return("hpc/l2d_s6_fc_prep_Ver3.sh")
  sub("_Ver5\\.sh$", "_Ver4.sh", f)
}
MARK <- "L2D_6.13fix"

# ============================================================ 1 ====================================================================================================
cat("== 1. the new files: earlier versions unchanged, every changed line marked, shell scripts differ in names only ==\n")
v5 <- strsplit(readLines(file.path(study, "results_local", "l2d_s6_dev", "code_set_s6_v5.txt")), "  ", fixed = TRUE)
v5h <- stats::setNames(vapply(v5, `[`, "", 1L), vapply(v5, `[`, "", 2L))
olds <- vapply(c(new_r, new_sh), old_of, "")
ok(all(olds %in% names(v5h)) && all(vapply(olds, function(f) identical(sha_of(f), unname(v5h[[f]])), NA)), "the 7 earlier versions replaced in this step are unchanged (sha256 of the list code_set_s6_v5.txt)")
ok(all(vapply(names(v5h), function(f) identical(sha_of(f), unname(v5h[[f]])), NA)), "every file of the list code_set_s6_v5.txt still has its sha256 (nothing was edited)")
diff_marked <- function(orig_file, new_file, marker = MARK) {
  a <- readLines(file.path(study, orig_file), warn = FALSE); b <- readLines(if (startsWith(new_file, "/")) new_file else file.path(study, new_file), warn = FALSE)
  has <- grepl(marker, b); isbeg <- grepl(paste0(marker, " \\(begin"), b); isend <- grepl(paste0(marker, " \\(end\\)"), b)
  depth <- cumsum(isbeg) - cumsum(isend) + isend; marked <- has | depth > 0L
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
  list(unmarked_new = unmarked_new, bad_del = bad_del, balanced = sum(isbeg) == sum(isend), n_new = sum(!matched_b), kept = sum(matched_a), n_old = n)
}
for (f in c(new_r, new_sh)) {
  r <- diff_marked(old_of(f), f)
  ok(length(r$unmarked_new) == 0L && length(r$bad_del) == 0L && r$balanced && r$kept > 0.5 * r$n_old, sprintf("%s: every line that is not %s's is marked `%s` (%d new, %d kept, %d unmarked new, %d unmarked deletions)", f, basename(old_of(f)), MARK, r$n_new, r$kept, length(r$unmarked_new), length(r$bad_del)))
}
tmp <- file.path(scratch, "mut_new.R"); x <- rl("R/kn_l2d_s6_fc_units_Ver4.R"); x[grep("^kl2f_units_main <- ", x)] <- "kl2f_units_main <- function() 0L"; writeLines(x, tmp)
ok(length(diff_marked("R/kn_l2d_s6_fc_units_Ver3.R", tmp)$unmarked_new) >= 1L, "made to fail: an unmarked edit of a new version is found")
# the shell scripts: the earlier text with the names mapped is the new text (marks and the one header line taken away)
name_map <- function(x) {
  x <- gsub("(?<![A-Za-z0-9_])kn_l2d_s6_fc_score_Ver3", "kn_l2d_s6_fc_score_Ver4", x, perl = TRUE)
  x <- gsub("(?<![A-Za-z0-9_])kn_l2d_s6_fc_units_Ver3", "kn_l2d_s6_fc_units_Ver4", x, perl = TRUE)
  x <- gsub("(?<![A-Za-z0-9_])(l2d_s6_fc_(?:submit|array_task|job_submit|job))_Ver4\\.sh", "\\1_Ver5.sh", x, perl = TRUE)
  gsub("(?<![A-Za-z0-9_])l2d_s6_fc_prep_Ver3\\.sh", "l2d_s6_fc_prep_Ver4.sh", x, perl = TRUE)
}
names_only <- function(f) {
  a <- rl(old_of(f)); b <- rl(f)
  b <- sub(paste0("   # ", MARK, "$"), "", b)
  h <- grep("step 6.13fix \\(L2D_6.13fix", b); if (length(h) != 1L) return(FALSE)
  identical(b[-h], c(a[1:3], name_map(a[-(1:3)])))
}
for (f in new_sh) ok(names_only(f), sprintf("%s is %s with the names of the files changed and nothing else (build constant, gates and every command are the earlier text)", f, basename(old_of(f))))
tmp <- file.path(scratch, "mut_job.sh"); x <- rl("hpc/l2d_s6_fc_job_Ver5.sh"); k <- grep("^set -", x)[1L]; x[k] <- paste(x[k], "# extra"); writeLines(x, tmp)
ok({ b <- readLines(tmp); b <- sub(paste0("   # ", MARK, "$"), "", b); b <- b[-grep("step 6.13fix \\(L2D_6.13fix", b)]; !identical(b, c(rl("hpc/l2d_s6_fc_job_Ver4.sh")[1:3], name_map(rl("hpc/l2d_s6_fc_job_Ver4.sh")[-(1:3)]))) }, "made to fail: an extra edit of a new shell script is found by the names-only comparison")
old_names <- "kn_l2d_s6_fc_score_Ver3|kn_l2d_s6_fc_units_Ver3|(?<![A-Za-z0-9_])l2d_s6_fc_(?:submit|array_task|job_submit|job)_Ver4\\.sh|l2d_s6_fc_prep_Ver3\\.sh"
has_old <- function(f) { x <- rl(f); x <- x[!grepl("step 6.1[23]fix \\(L2D_6.(4|13fix)|^# kn_l2d_s6_fc_(units|score)_Ver3\\.R", x)]; any(grepl(old_names, x, perl = TRUE)) }
ok(!any(vapply(c(new_r, new_sh), has_old, NA)), "no new file names a renamed file by its earlier name (the header lines that say what a file is the version of excepted)")
ok(has_old("hpc/l2d_s6_fc_job_Ver4.sh") && has_old("hpc/l2d_s6_fc_submit_Ver4.sh"), "made to fail: the earlier scripts do name the earlier files")
ok(all(vapply(all_sh, function(f) identical(as.integer(system2("bash", c("-n", shQuote(file.path(study, f))))), 0L), NA)) && all(vapply(c(new_r, "R/kn_l2d_s6_export_Ver3.R"), function(f) !inherits(try(parse(file.path(study, f)), silent = TRUE), "try-error"), NA)), "the 11 shell scripts of the set pass `bash -n` and the R files parse")
const_line <- function(f) grep("^l2d_s6_build_const=", rl(f), value = TRUE)
shc <- new_sh[vapply(new_sh, function(f) length(const_line(old_of(f))) > 0L, NA)]
ok(length(shc) == 3L && all(vapply(shc, function(f) identical(sub(paste0("   # ", MARK, "$"), "", const_line(f)), const_line(old_of(f))) && grepl("^l2d_s6_build_const=\"[0-9a-f]{64}\"", const_line(f)), NA)), "the build constant of step 6.6b (64 digits, one line) is the same in each of the 3 new scripts that hold it")

# ============================================================ 2 ====================================================================================================
cat("== 2. each R script of the set is loaded alone in a fresh process (its own top level runs before its script block) ==\n")
entry_r <- c("R/kn_l2d_s6_checks_Ver2.R", "R/kn_l2d_s6_tasks_Ver3.R", "R/kn_l2d_s6_score_Ver2.R", "R/kn_l2d_s6_export_Ver3.R", "R/kn_l2d_s6_fc_make_tasks_Ver2.R", "R/kn_l2d_s6_fc_units_Ver4.R",
             "R/kn_l2d_s6_fc_score_Ver4.R", "R/kn_l2d_s6_xb_dscores_Ver2.R")
fresh_load <- function(f) {
  o <- suppressWarnings(system2(rscript, c("--vanilla", "-e", shQuote(sprintf("source('%s'); cat('LOADED OK\\n')", file.path(study, f)))), stdout = TRUE, stderr = TRUE, env = c("KN_STUDY=")))
  list(ok = any(o == "LOADED OK") && is.null(attr(o, "status")), out = paste(utils::tail(o, 2L), collapse = " | "))
}
for (f in entry_r) { r <- fresh_load(f); ok(r$ok, sprintf("%s loads alone in a fresh process (%s)", f, if (r$ok) "no error" else r$out)) }
r <- fresh_load("R/kn_l2d_s6_fc_score_Ver2.R")
ok(!r$ok && grepl("KL2F", r$out), "made to fail: the earlier score script does not load alone (object 'KL2F' not found: defect 2 of RED)")

# ============================================================ 3 ====================================================================================================
cat("== 3. unresolved global names of the files each script block loads, and whether a function of the script can reach them ==\n")
child_gl <- c(
 'a <- commandArgs(TRUE); study <- a[1]; file <- a[2]; Sys.setenv(KN_STUDY = study); setwd(study)',
 'txt <- readLines(file.path(study, "R", file), warn = FALSE); st <- grep("^local\\\\(\\\\{", txt); blk <- if (length(st)) txt[st[1]:length(txt)] else txt',
 'src <- gsub(\'"\', "", unique(unlist(regmatches(blk, gregexpr(\'"[A-Za-z0-9_]+\\\\.R"\', blk))))); src <- setdiff(src, file)',
 'suppressPackageStartupMessages(library(digest))',
 'for (f in src) if (file.exists(file.path(study, "R", f))) try(source(file.path(study, "R", f)), silent = TRUE)',
 'chain_fns <- ls(globalenv(), all.names = TRUE)',
 'r <- try(source(file.path(study, "R", file)), silent = TRUE); if (inherits(r, "try-error")) cat("SRC_ERROR", conditionMessage(attr(r, "condition")), "\\n")',
 'allf <- Filter(function(n) is.function(get(n, globalenv())) && !is.primitive(get(n, globalenv())), ls(globalenv(), all.names = TRUE))',
 'own <- setdiff(allf, chain_fns)',
 'calls <- lapply(setNames(allf, allf), function(n) intersect(codetools::findGlobals(get(n, globalenv()), merge = TRUE), allf))',
 'reach <- own; repeat { nxt <- union(reach, unlist(calls[reach])); if (length(nxt) == length(reach)) break; reach <- nxt }',
 'for (n in allf) { g <- codetools::findGlobals(get(n, globalenv()), merge = FALSE); for (nm in unique(c(g$functions, g$variables))) if (!exists(nm, envir = globalenv(), inherits = TRUE)) cat("UNRES", nm, if (n %in% reach) "REACHABLE" else "unreached", n, "\\n") }',
 'cat("DONE", length(allf), length(own), "\\n")')
cf <- file.path(scratch, "gl_child.R"); writeLines(child_gl, cf)
run_gl <- function(f) {
  o <- suppressWarnings(system2(rscript, c("--vanilla", shQuote(cf), shQuote(study), shQuote(basename(f))), stdout = TRUE, stderr = TRUE, env = c("KN_STUDY=")))
  u <- grep("^UNRES ", o, value = TRUE); p <- strsplit(u, " ")
  list(done = any(grepl("^DONE", o)), src_error = any(grepl("^SRC_ERROR", o)), names = vapply(p, `[`, "", 2L), reach = vapply(p, `[`, "", 3L), by = vapply(p, `[`, "", 4L))
}
# unresolved names that are known and explained: they are defined by files that the script's chain does not load (the truth, simulator and neighbour helpers of other steps), and no
# function of the script itself reaches them (their callers are functions of the loaded libraries that these scripts never call)
explained <- c("km_check_truth", "km_component_class", "km_edge_truth", "km_group_of", "km_seed", "rv_grf_style", "rv_landscape_parts", "rv_load_simulators", "kl1e_ol1c_group",
               "kn_run2_stt_format_karyotypes", "kn_run2_stt_one_step_neighbours", "kn_run2_stt_parse_karyotypes", "kn_run2_stt_scoring_nodes")
for (f in entry_r) {
  g <- run_gl(f)
  ok(g$done && !g$src_error && !any(g$reach == "REACHABLE") && all(g$names %in% explained), sprintf("%s: no unresolved global that a function of the script can reach; the %d unresolved names left are the explained ones of other steps' libraries%s", f, length(unique(g$names)), if (any(g$reach == "REACHABLE")) paste0(" (REACHABLE: ", paste(unique(g$names[g$reach == "REACHABLE"]), collapse = ","), ")") else ""))
}
g <- run_gl("R/kn_l2d_s6_export_Ver2.R")
ok(g$done && "kn_l2d_build_info" %in% g$names[g$reach == "REACHABLE"], "made to fail: the same check on the earlier export script finds kn_l2d_build_info reachable from kn_l2x_main (defect 1 of RED)")

# ============================================================ 4 ====================================================================================================
cat("== 4. every mode of every script in a fresh process on a synthetic mirror of the study ==\n")
ms <- file.path(scratch, "mstudy"); dir.create(file.path(ms, "R"), recursive = TRUE)
invisible(file.copy(list.files(file.path(study, "R"), pattern = "\\.(R|patch)$", full.names = TRUE), file.path(ms, "R")))
dir.create(file.path(ms, "isolation")); invisible(file.copy(file.path(study, "isolation", "SEALED.tsv"), file.path(ms, "isolation")))
dir.create(file.path(ms, "design", "tables"), recursive = TRUE)
mk_design <- function(f, idcol, dev, sealed) writeLines(c(paste0(idcol, "\tsplit"), paste0(dev, "\tdevelopment"), paste0(sealed, "\tsealed")), file.path(ms, "design", "tables", f))
mk_design("populations.tsv", "population_id", "syn_pop_dev", "syn_pop_sealed"); mk_design("datasets.tsv", "dataset_id", "syn_ds_dev", "syn_ds_sealed")
mk_design("datasets_bias.tsv", "bias_dataset_id", "syn_bias_dev", "syn_bias_sealed"); mk_design("landscapes.tsv", "landscape_id", "syn_ls_dev", "syn_ls_sealed")
lab <- "l2d_s6_20261220"; L <- file.path(ms, "results_hpc", "l2d", lab); T <- file.path(L, "tables")
S3 <- file.path(ms, "results_hpc", "l2d", "l2d_s3_20261218", "tables"); S1 <- file.path(ms, "results_hpc", "l2d", "l2d_20261217b"); S4 <- file.path(ms, "results_hpc", "l2d", "l2d_s4_20261219")
for (d in c(T, S3, S1, file.path(ms, "results", "run2"), file.path(ms, "log"))) dir.create(d, recursive = TRUE, showWarnings = FALSE)
# a stub package called karst (no code), and one that says KnL2dBuild: form3 under a folder called lib_l2d_form3 (what the export task asks for)
mk_stub <- function(libdir, form3) {
  pk <- file.path(scratch, paste0("stub_", basename(libdir)), "karst"); dir.create(file.path(pk, "R"), recursive = TRUE)
  writeLines(c("Package: karst", "Version: 0.0.1", "Title: Stub", "Description: A stub namespace so that a script can call loadNamespace on karst in a test.", "License: GPL-2", if (form3) "KnL2dBuild: form3"), file.path(pk, "DESCRIPTION"))
  writeLines('exportPattern("^[^.]")', file.path(pk, "NAMESPACE")); writeLines("karst_stub <- function() TRUE", file.path(pk, "R", "a.R"))
  dir.create(libdir, recursive = TRUE, showWarnings = FALSE); suppressWarnings(system2(rbin, c("CMD", "INSTALL", paste0("--library=", shQuote(libdir)), shQuote(pk)), stdout = TRUE, stderr = TRUE))
  if (form3) { dir.create(file.path(libdir, "karst", "libs"), showWarnings = FALSE); writeLines("dummy", file.path(libdir, "karst", "libs", "karst.so")) }
}
mk_stub(file.path(scratch, "lib_stub"), FALSE); mk_stub(file.path(ms, "lib_l2d_form3"), TRUE)
ok(dir.exists(file.path(scratch, "lib_stub", "karst")) && dir.exists(file.path(ms, "lib_l2d_form3", "karst")), "the mirror: a copy of R/, made-up design tables (made-up ids), two stub packages called karst")
writeLines(c("task\tsplit\trow_id\tvariant\tpurpose\tseed_key\tdataset_id\trate_id", "1\tdevelopment\tsyn_ds_dev__fit__karst__oracle__L2d-U3-xb\tL2d-U3-xb\tL2d-s6-xb\tfit|syn_ds_dev|karst|default\tsyn_ds_dev\tlit1"), file.path(T, "tasks_l2d_s6_export.tsv"))
writeLines(c("task\tsplit\trow_id\tkind\tpurpose\tdataset_id\tbase_seed\tgenerator\trate_id\tn_tp\tmethod\tarm\tvariant\tfit_ids\tgroup\tfit_variant", "1\tdevelopment\tsyn_ds_dev__fc__karst__oracle__F-L2d-U3\tforecast\tL2d-s6-fc\tsyn_ds_dev\t301\tgen\tlit1\t2\tkarst\toracle\tF-L2d-U3\tsyn_ds_dev__fit__karst__oracle__L2d-U3\tiso\tL2d-U3"), file.path(T, "tasks_l2d_s6_fc_fc.tsv"))
fresh <- function(script, args = character(), env = character(), libs = file.path(scratch, "lib_stub")) {
  o <- suppressWarnings(system2(rscript, c("--vanilla", shQuote(file.path(ms, "R", script)), vapply(args, shQuote, "")), stdout = TRUE, stderr = TRUE, env = c("KN_STUDY=", paste0("R_LIBS=", libs), env)))
  list(out = paste(o, collapse = "\n"), status = as.integer(attr(o, "status") %||% 0L))
}
resolution <- "could not find function|object '[^']+' not found|unused argument|attempt to apply non-function|argument \".*\" is missing, with no default"
chk <- function(label, script, args, pattern, status = 1L, env = character(), libs = file.path(scratch, "lib_stub")) {
  r <- fresh(script, args, env, libs)
  good <- r$status == status && grepl(pattern, r$out) && !grepl(resolution, r$out)
  ok(good, sprintf("%s %s: stops at its own first input (exit %d; %s)", script, label, r$status, if (good) "no error of resolution" else substr(gsub("\n", " | ", r$out), max(1L, nchar(r$out) - 160L), nchar(r$out))))
  invisible(r)
}
lroot <- c("--l2d-root", L)
for (m in c("rebuild", "rebuild_collect", "identity", "control", "compare", "r8", "source", "modes", "times", "timing", "gate"))
  chk(m, "kn_l2d_s6_checks_Ver2.R", c(m, lroot), "l2d_s3_select\\.tsv")
chk("bogus mode", "kn_l2d_s6_checks_Ver2.R", c("bogus", lroot), "unknown mode")
for (m in c("frame", "tasks", "export")) chk(m, "kn_l2d_s6_tasks_Ver3.R", c(m, lroot, "--s3-dir", S3), "l2d_s3_select\\.tsv")
chk("bogus mode", "kn_l2d_s6_tasks_Ver3.R", c("bogus", lroot), "usage")
for (m in c("units", "summary")) chk(m, "kn_l2d_s6_score_Ver2.R", c(m, lroot, "--s1-dir", S1, "--run2-root", file.path(ms, "results", "run2"), "--s3-dir", S3, "--s4-root", S4, "--part", "1", "--of", "1"), "protocol hash file .* does not exist")
for (m in c("fc", "xb", "repro", "u0", "units")) chk(m, "kn_l2d_s6_fc_make_tasks_Ver2.R", c(m, lroot, "--s1-dir", S1, "--s3-dir", S3), "no stage-1 data-set table found")
for (m in c("probe", "xbprobe")) chk(m, "kn_l2d_s6_fc_make_tasks_Ver2.R", c(m, lroot, "--s1-dir", S1, "--s3-dir", S3), "l2d_s6_fc_presence\\.tsv")
chk("TABLE TASK", "kn_l2d_s6_fc_units_Ver4.R", c(file.path(T, "tasks_l2d_s6_fc_units.tsv"), "1"), "tasks_l2d_s6_fc_units\\.tsv")
r <- fresh("kn_l2d_s6_fc_units_Ver4.R", "--code-hash"); ok(r$status == 0L && grepl("^[0-9a-f]{64}$", trimws(r$out)), "kn_l2d_s6_fc_units_Ver4.R --code-hash: one line, a sha256, exit 0")
fc_env <- c("KN_RUN2_PLUGINS=R/kn_l2d_s6_fc_plugins.R", "KN_RUN2_METHOD=karst", "KN_RUN2_KIND=forecast", paste0("KN_L2D_S6_OUT=", L))
chk("TABLE TASK, no pinned engine library", "kn_l2d_s6_fc_task.R", c(file.path(T, "tasks_l2d_s6_fc_fc.tsv"), "1"), "pinned engine library lib_alfak_dev_f93b2d2", env = fc_env)
dir.create(file.path(scratch, "pin", "lib_alfak_dev_f93b2d2"), recursive = TRUE)
r <- chk("TABLE TASK, one made-up row, pinned library", "kn_l2d_s6_fc_task.R", c(file.path(T, "tasks_l2d_s6_fc_fc.tsv"), "1"), "data set is missing or has no completed run record", status = 3L, env = fc_env, libs = paste(file.path(scratch, "pin", "lib_alfak_dev_f93b2d2"), file.path(scratch, "lib_stub"), sep = ":"))
r <- fresh("kn_l2d_s6_fc_task.R", c("--code-hash", "forecast", "karst", "R/kn_l2d_s6_fc_plugins.R")); ok(r$status == 0L && any(grepl("^code_file R/kn_l2d_s6_fc_lib.R$", strsplit(r$out, "\n")[[1L]])), "kn_l2d_s6_fc_task.R --code-hash: the code files listed, exit 0")
tt <- file.path(T, "tasks_x.tsv")
for (m in c("--repro", "--probe", "--xbprobe")) chk(m, "kn_l2d_s6_fc_score_Ver4.R", c(m, lroot, "--tasks", tt, "--states", file.path(L, "s.tsv"), "--jobs", file.path(L, "j.tsv")), "tasks_x\\.tsv")
chk("--classify fc", "kn_l2d_s6_fc_score_Ver4.R", c("--classify", "fc", lroot, "--tasks", tt, "--states", file.path(L, "s.tsv"), "--jobs", file.path(L, "j.tsv"), "--presence-file", file.path(T, "p.tsv")), "tasks_x\\.tsv")
chk("--tables", "kn_l2d_s6_fc_score_Ver4.R", c("--tables", lroot, "--units-table", file.path(T, "u.tsv"), "--truth-cells", file.path(T, "c.tsv"), "--score-label", "S", "--units-tag", "u1"), "protocol_sha256_u1\\.txt does not exist")
chk("--dscores-xb", "kn_l2d_s6_fc_score_Ver4.R", c("--dscores-xb", lroot, "--fit-dir", T, "--xb-dir", file.path(L, "xb_dscores"), "--score-label", "S", "--units-tag", "u1"), "protocol_sha256_u1\\.txt does not exist")
chk("--compare", "kn_l2d_s6_fc_score_Ver4.R", c("--compare", T, T), "score folders")
chk("bogus mode", "kn_l2d_s6_fc_score_Ver4.R", c("bogus"), "usage")
for (m in c("units", "collect")) chk(m, "kn_l2d_s6_xb_dscores_Ver2.R", c(m, lroot, "--of", "1"), "protocol_xb_sha256\\.txt does not exist")
# the export task (tests the defect 1): one made-up row, the form3 stub library, up to the gate; the earlier script dies on the missing function
ex_env <- c(paste0("KN_RUN2_OUT=", L), paste0("KN_RUN2_NODES=", file.path(ms, "nodes")))
r3 <- fresh("kn_l2d_s6_export_Ver3.R", c(file.path(T, "tasks_l2d_s6_export.tsv"), "1"), ex_env, libs = file.path(ms, "lib_l2d_form3"))
ok(r3$status == 1L && grepl("gate_l2d_s6_checks\\.txt is not PASS for build [0-9a-f]{64}", r3$out) && !grepl(resolution, r3$out), "kn_l2d_s6_export_Ver3.R: the export task gets past kn_l2d_build_info() and stops at the checks gate (PASS needed) on a one-row made-up table")
r2 <- fresh("kn_l2d_s6_export_Ver2.R", c(file.path(T, "tasks_l2d_s6_export.tsv"), "1"), ex_env, libs = file.path(ms, "lib_l2d_form3"))
ok(r2$status == 1L && grepl("could not find function \"kn_l2d_build_info\"", r2$out), "made to fail: the earlier export script on the same row dies with `could not find function \"kn_l2d_build_info\"` (defect 1 of RED reproduced)")
chk("(no table: Ver3 refuses first)", "kn_l2d_s6_export_Ver3.R", c(file.path(T, "none.tsv"), "1"), "none\\.tsv", env = ex_env, libs = file.path(ms, "lib_l2d_form3"))
# the presence mode of the score script, the whole mode (defect 2): a one-row made-up forecast table, no records on disk: it runs to its end and writes its tables
pr <- fresh("kn_l2d_s6_fc_score_Ver4.R", c("--presence", lroot, "--tasks", file.path(T, "tasks_l2d_s6_fc_fc.tsv"), "--run2-root", file.path(ms, "results", "run2")))
pf <- file.path(T, c("l2d_s6_fc_presence.tsv", "l2d_s6_fc_presence_counts.tsv", "l2d_s6_fc_presence_shares.tsv"))
px <- if (file.exists(pf[1L])) utils::read.delim(pf[1L], stringsAsFactors = FALSE) else NULL
ok(pr$status == 0L && all(file.exists(pf)) && !is.null(px) && nrow(px) == 1L && identical(px$dataset_id, "syn_ds_dev") && isFALSE(as.logical(px$k0_present)) && isFALSE(as.logical(px$k0_ok)), "kn_l2d_s6_fc_score_Ver4.R --presence: the whole mode runs in a fresh process on a one-row made-up table: exit 0, the three presence tables written, K0 absent (not ok)")
pr2 <- fresh("kn_l2d_s6_fc_score_Ver2.R", c("--presence", lroot, "--tasks", file.path(T, "tasks_l2d_s6_fc_fc.tsv"), "--run2-root", file.path(ms, "results", "run2")))
ok(pr2$status == 1L && grepl("object 'KL2F' not found", pr2$out), "made to fail: the earlier score script's --presence dies with `object 'KL2F' not found` (defect 2 of RED reproduced)")
for (m in c("--repro", "--tables")) { r <- fresh("kn_l2d_s6_fc_score_Ver2.R", c(m, lroot)); ok(r$status == 1L && grepl("object 'KL2F' not found", r$out), sprintf("made to fail: the earlier score script dies on KL2F in mode %s too (every mode)", m)) }

# ============================================================ 5 ====================================================================================================
cat("== 5. the static checks ==\n")
rs <- c("R/kn_l2d_s6_plugins_Ver2.R", "R/kn_l2d_s6_checks_Ver2.R", "R/kn_l2d_s6_tasks_Ver3.R", "R/kn_l2d_s6_score_Ver2.R", "R/kn_l2d_s6_export_Ver3.R", "R/kn_l2d_s6_fc_lib.R", "R/kn_l2d_s6_fc_plugins.R", "R/kn_l2d_s6_fc_task.R",
        "R/kn_l2d_s6_fc_make_tasks_Ver2.R", "R/kn_l2d_s6_fc_units_Ver4.R", "R/kn_l2d_s6_fc_score_Ver4.R", "R/kn_l2d_s6_xb_dscores_Ver2.R")
o <- suppressWarnings(system2("bash", c(file.path(study, "scripts", "kn_static_check.sh"), file.path(study, c(rs, all_sh))), stdout = TRUE, stderr = TRUE))
ok(is.null(attr(o, "status")) && any(grepl("clean", o)), sprintf("kn_static_check.sh on the 12 R files and the 11 new shell scripts: %s", utils::tail(o, 1L)))
o <- suppressWarnings(system2(rscript, c("--vanilla", file.path(study, "R", "kn_split_guard_check.R"), file.path(study, rs)), stdout = TRUE, stderr = TRUE))
ok(is.null(attr(o, "status")) && any(grepl("0 do not", o)), sprintf("kn_split_guard_check.R on the 12 R files: %s", utils::tail(o, 1L)))

# ============================================================ 6 ====================================================================================================
cat("== 6. the shell end to end against a fake sbatch, with the new scripts (R/tests/l2d_s6_fc_fake_sbatch_Ver6.sh) ==\n")
bash5 <- "/opt/homebrew/bin/bash"
if (!file.exists(bash5)) cat("SKIP no bash 4 or later at /opt/homebrew/bin/bash: the end-to-end script is not run here\n") else {
  o <- suppressWarnings(system2(bash5, c(shQuote(file.path(study, "R", "tests", "l2d_s6_fc_fake_sbatch_Ver6.sh")), shQuote(file.path(scratch, "fake_e2e"))), stdout = TRUE, stderr = TRUE)); st <- attr(o, "status") %||% 0L
  fl <- grep("^FAIL", o, value = TRUE); if (length(fl)) cat(fl, sep = "\n")
  ok(identical(as.integer(st), 0L) && any(grepl("^[0-9]+ passed, 0 failed", o)), sprintf("the shell end to end with the Ver5 scripts, Ver4 prep and the Ver4 unit and score scripts: %s", tail(o, 1L)))
}

cat(sprintf("\n%d passed, %d failed\n", n_ok, fails))
quit(status = if (fails > 0L) 1L else 0L)
