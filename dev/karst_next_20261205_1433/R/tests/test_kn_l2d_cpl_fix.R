# test_kn_l2d_cpl_fix.R -- the fix round L2D_C.6afix of audit L2D_C.6a (line L2d, stage C): findings 1, 2, 3, 5 and the job-form runs of the scripts of codes A and B.
#
#   Rscript R/tests/test_kn_l2d_cpl_fix.R        (scratch: results_local/l2d_cpl_fix/fix, made anew; removed by the caller)
#
# Run it under the line's Mac R lock (mkdir results_local/l2d_mac_r_lock). One heavy R process at a time. Exit 0 only if every check passes. Synthetic data only: calibration seeds, made-up design tables
# (ids with the form of the real ones, a split column made here), no real data, no card, no HPC. The study's own design tables are not read: a MIRROR of the study (a copy of R/, landscape/code, the sealed list,
# the scripts under test and a made-up design/tables) is the study folder of the job-form runs.
#   1  the earlier versions are unchanged (sha256 of code_set_cpl_v1.txt); every changed line of a Ver2 file is marked `L2D_C.6afix`; the four marked copies differ from their originals only where a line is
#      marked `[L2D_C.4]` and from their first versions in names only (finding 3), with made-to-fail checks of the checker
#   2  finding 1: the build job body runs exactly as on RED (relative folder names, the study folder as working folder, Rscript --vanilla, a cleaned environment as kn_rscript gives it): it passes; the first
#      version fails in that form (made to fail); a failed build removes its own folder and a rerun works
#   3  finding 5: the measure kernel is built once, its hash is in the build record, it is loaded (not compiled) and gives the numbers of the compiled source; a library of another source is refused
#   4  the scripts of codes A and B in the form of their job scripts, past their first input: the tables job, the arrays of populations, data sets, truths and qualifications, the summary and the
#      data-set qualification, with a compiler that cannot compile (no task compiles anything); `--card` is refused (finding 2)
#   5  codetools::findGlobals on every function and script block of the changed R files, with the code set loaded as the scripts load it
args_ <- commandArgs(FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args_[grep("^--file=", args_)])))
study <- normalizePath(file.path(here, "..", ".."))
scratch <- file.path(study, "results_local", "l2d_cpl_fix", "fix"); unlink(scratch, recursive = TRUE); dir.create(scratch, recursive = TRUE); scratch <- normalizePath(scratch)
rscript <- file.path(R.home("bin"), "Rscript")
n_ok <- 0L; fails <- 0L
ok <- function(cond, msg) { if (isTRUE(cond)) { n_ok <<- n_ok + 1L; cat("PASS", msg, "\n") } else { fails <<- fails + 1L; cat("FAIL", msg, "\n") } }
rl <- function(f, root = study) readLines(file.path(root, f), warn = FALSE)
sha_of <- function(f, root = study) digest::digest(file = file.path(root, f), algo = "sha256")
t_start <- proc.time()[["elapsed"]]; tick <- function(w) cat(sprintf("   [%5.0f s] %s\n", proc.time()[["elapsed"]] - t_start, w))

FIX <- "L2D_C.6afix"; C4 <- "\\[L2D_C\\.4\\]"
# ---- the changed lines checker (the algorithm of diff_marked() of R/tests/test_kn_l2d_s6_entry.R, with the marker as an argument) ----------------------------------------------------------------
diff_marked <- function(a, b, marker) {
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
clean_diff <- function(a, b, marker) { r <- diff_marked(a, b, marker); length(r$unmarked_new) == 0L && length(r$bad_del) == 0L && r$balanced && r$kept > 0.5 * r$n_old }

# ============================================================ 1 ====================================================================================================
cat("== 1. earlier versions unchanged; every changed line marked; the four marked copies (finding 3) ==\n")
v1 <- strsplit(readLines(file.path(study, "results_local", "l2d_cpl_dev", "code_set_cpl_v1.txt")), "  ", fixed = TRUE)
v1h <- stats::setNames(vapply(v1, `[`, "", 1L), vapply(v1, `[`, "", 2L))
ok(length(v1h) == 45L && all(vapply(names(v1h), function(f) identical(sha_of(f), unname(v1h[[f]])), NA)), "every file of the list code_set_cpl_v1.txt (45 files) still has its sha256: no earlier version was edited")
pairs <- list(  # new version, earlier version
  c("R/kn_l2d_cpl_build_Ver2.R", "R/kn_l2d_cpl_build.R"), c("R/kn_l2d_cpl_tables_Ver2.R", "R/kn_l2d_cpl_tables.R"), c("R/kn_l2d_cpl_qualify_Ver2.R", "R/kn_l2d_cpl_qualify.R"),
  c("R/kn_l2d_cpl_task_common_Ver2.R", "R/kn_l2d_cpl_task_common.R"), c("R/kn_l2d_cpl_population_task_Ver2.R", "R/kn_l2d_cpl_population_task.R"),
  c("R/kn_l2d_cpl_dataset_task_Ver2.R", "R/kn_l2d_cpl_dataset_task.R"), c("R/kn_l2d_cpl_truth_task_Ver2.R", "R/kn_l2d_cpl_truth_task.R"),
  c("hpc/l2d_cpl_build_Ver3.sh", "hpc/l2d_cpl_build_Ver2.sh"), c("hpc/l2d_cpl_build_job_Ver3.sh", "hpc/l2d_cpl_build_job_Ver2.sh"),
  c("hpc/l2d_cpl_gates_submit_Ver3.sh", "hpc/l2d_cpl_gates_submit_Ver2.sh"), c("hpc/l2d_cpl_gates_job_Ver3.sh", "hpc/l2d_cpl_gates_job_Ver2.sh"),
  c("hpc/l2d_cpl_job_submit_Ver2.sh", "hpc/l2d_cpl_job_submit.sh"), c("hpc/l2d_cpl_job_Ver2.sh", "hpc/l2d_cpl_job.sh"), c("hpc/l2d_cpl_submit_Ver2.sh", "hpc/l2d_cpl_submit.sh"),
  c("hpc/l2d_cpl_array_task_Ver2.sh", "hpc/l2d_cpl_array_task.sh"),
  c("R/tests/test_kn_l2d_cpl_landscape_Ver2.R", "R/tests/test_kn_l2d_cpl_landscape.R"), c("R/tests/test_kn_l2d_cpl_gate_Ver3.R", "R/tests/test_kn_l2d_cpl_gate_Ver2.R"),
  c("R/tests/test_kn_l2d_cpl_tasks_Ver2.R", "R/tests/test_kn_l2d_cpl_tasks.R"), c("R/tests/test_kn_l2d_cpl_group_Ver2.R", "R/tests/test_kn_l2d_cpl_group.R"),
  c("R/tests/test_kn_l2d_cpl_prefit_Ver2.R", "R/tests/test_kn_l2d_cpl_prefit.R"), c("R/tests/l2d_cpl_fake_sbatch_Ver3.sh", "R/tests/l2d_cpl_fake_sbatch_Ver2.sh"),
  c("R/tests/l2d_cpl_fake_sbatch_tasks_Ver2.sh", "R/tests/l2d_cpl_fake_sbatch_tasks.sh"))
for (p in pairs) {
  r <- diff_marked(rl(p[2]), rl(p[1]), FIX)
  ok(length(r$unmarked_new) == 0L && length(r$bad_del) == 0L && r$kept > 0.5 * r$n_old, sprintf("%s: every changed line against %s is marked `%s` (%d changed or new, %d kept, %d unmarked, %d unmarked deletions)", p[1], basename(p[2]), FIX, r$n_new, r$kept, length(r$unmarked_new), length(r$bad_del)))
}
# the four marked copies against their originals of the study (finding 3)
orig <- c("R/kn_l2d_cpl_task_common_Ver2.R" = "R/kn_task_common.R", "R/kn_l2d_cpl_population_task_Ver2.R" = "R/kn_l2d_m1_population_task_Ver2.R",
          "R/kn_l2d_cpl_dataset_task_Ver2.R" = "R/kn_l2d_m1_dataset_task_Ver2.R", "R/kn_l2d_cpl_truth_task_Ver2.R" = "R/kn_l2d_m1_truth_task_Ver2.R")
orig_sha <- c("R/kn_task_common.R" = "e4088a28b88e92181dd8a08ea492d54c7694a1ba4638b0910504aebe44591c2c", "R/kn_l2d_m1_population_task_Ver2.R" = "030635859e96f789fdfd5f0cfbed28455820de94253ccaddb320d7fed8975ffd",
              "R/kn_l2d_m1_dataset_task_Ver2.R" = "8b24bca40fe1ed279b3460336070f5b402f489681ff26d6c6169331f58bb1e5d", "R/kn_l2d_m1_truth_task_Ver2.R" = "f41e5e6117b8dd67fe69058c312748b554711bed4cd90748e88f6fc39a7284fe")
ok(all(vapply(names(orig_sha), function(f) identical(sha_of(f), unname(orig_sha[[f]])), NA)), "the four originals of the marked copies are unchanged (sha256 of the C.4 log)")
for (f in names(orig)) {
  r <- diff_marked(rl(orig[[f]]), rl(f), C4)
  ok(length(r$unmarked_new) == 0L && length(r$bad_del) == 0L && r$balanced && r$kept > 20L, sprintf("%s: every line that is not %s's is marked `[L2D_C.4]` (%d new, %d kept, %d unmarked new, %d unmarked deletions)", f, basename(orig[[f]]), r$n_new, r$kept, length(r$unmarked_new), length(r$bad_del)))
}
# the Ver2 copies are the first versions with the names of the Ver2 files and marks, and nothing else
name_map <- function(x) {
  r <- function(x, from, to) gsub(from, to, x, perl = TRUE); b <- "(?<![A-Za-z0-9_])"
  x <- r(x, paste0(b, "kn_l2d_cpl_(build|tables|task_common|population_task|dataset_task|truth_task|qualify)\\.R"), "kn_l2d_cpl_\\1_Ver2.R")
  x <- r(x, paste0(b, "l2d_cpl_build_job_Ver2\\.sh"), "l2d_cpl_build_job_Ver3.sh"); x <- r(x, paste0(b, "l2d_cpl_build_Ver2\\.sh"), "l2d_cpl_build_Ver3.sh")
  r(x, paste0(b, "l2d_cpl_(job_submit|job|submit|array_task)\\.sh"), "l2d_cpl_\\1_Ver2.sh")
}
strip_marks <- function(x) { x <- sub(paste0("   # \\[L2D_C\\.4\\] ", FIX, "$"), "", x); x <- sub(paste0("   # ", FIX, "$"), "", x); x[!grepl("^# \\[L2D_C\\.4\\] \\(L2D_C\\.6afix note\\)", x)] }
for (f in names(orig)) {
  a <- name_map(rl(sub("_Ver2\\.R$", ".R", f))); b <- strip_marks(rl(f))
  ok(identical(a, b), sprintf("%s is %s with the file names of the Ver2 files and the marks added, and nothing else (no change of behaviour)", f, basename(sub("_Ver2\\.R$", ".R", f))))
}
# made to fail: the checker sees an unmarked edit and an unmarked deletion
x <- rl("R/kn_l2d_cpl_population_task_Ver2.R"); k <- grep("^    b <- if \\(t\\$generator == \"abm_alfak\"\\) 1 - t\\$beta else 1$", x); stopifnot(length(k) == 1L); x[k] <- sub("1 - t\\$beta", "1 + t$beta", x[k])
ok(length(diff_marked(rl(orig[["R/kn_l2d_cpl_population_task_Ver2.R"]]), x, C4)$unmarked_new) >= 1L, "made to fail: an unmarked edit of a line of a marked copy is found")
x <- rl("R/kn_l2d_cpl_dataset_task_Ver2.R"); k <- grep("^kn_l2d_cpl_dataset_build <- ", x); y <- x[-k]
ok(!clean_diff(rl(orig[["R/kn_l2d_cpl_dataset_task_Ver2.R"]]), y, C4), "made to fail: a copy with a marked line taken out (the original's line is then deleted with no mark) is found")
x <- rl("R/kn_l2d_cpl_truth_task_Ver2.R"); y <- x[!grepl("^# \\[L2D_C\\.4\\] \\(L2D_C\\.6afix note\\)", x)]
ok(length(diff_marked(rl(orig[["R/kn_l2d_cpl_truth_task_Ver2.R"]]), y, C4)$bad_del) >= 1L, "made to fail: without its marked note line the one deletion of the truth copy (the original's rule-pop helper) is an unmarked deletion")
x <- rl("R/kn_l2d_cpl_task_common_Ver2.R"); x <- sub("   # \\[L2D_C\\.4\\] L2D_C\\.6afix$", "", x)
ok(length(diff_marked(rl("R/kn_task_common.R"), x, C4)$unmarked_new) >= 1L, "made to fail: with the marks taken off a copy, its changed lines are found")
tick("section 1")

# ============================================================ 2 ====================================================================================================
cat("== 2. finding 1: the build job body as on RED ==\n")
M <- file.path(scratch, "mirror"); dir.create(M)
invisible(file.copy(file.path(study, "R"), M, recursive = TRUE)); dir.create(file.path(M, "landscape")); invisible(file.copy(file.path(study, "landscape", "code"), file.path(M, "landscape"), recursive = TRUE))
dir.create(file.path(M, "isolation")); invisible(file.copy(file.path(study, "isolation", "SEALED.tsv"), file.path(M, "isolation"))); dir.create(file.path(M, "hpc")); dir.create(file.path(M, "home"))
for (s in c("l2d_cpl_build_job_Ver3.sh", "l2d_cpl_job_Ver2.sh", "l2d_cpl_array_task_Ver2.sh")) invisible(file.copy(file.path(study, "hpc", s), file.path(M, "hpc", s)))
writeLines(c(
  'KN_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"; KN_OUT="${KN_DIR}/results"; KN_EXCLUDE=none; KN_LIB="${KN_DIR}/lib_rvsim_kn"',
  sprintf('KN_RSCRIPT="%s"', rscript),
  'kn_load_hpc() { :; }; kn_verify_sif() { :; }',
  '# kn_rscript as hpc/env.sh gives it, without the container: Rscript --vanilla from KN_DIR with a cleaned environment (KN_STUDY, KN_OUT, RVSIM_LIB, one thread, the APPTAINERENV_ variables passed on)',
  'kn_rscript() {',
  '  ( envv=(); while IFS="=" read -r k v; do envv+=("${k#APPTAINERENV_}=${v}"); done < <(env | grep "^APPTAINERENV_" || true)',
  '    cd "${KN_DIR}"',
  '    exec env -i PATH="${PATH}" HOME="${KN_DIR}/home" TMPDIR="${TMPDIR:-/tmp}" R_MAKEVARS_USER="${FAKE_R_MAKEVARS_USER:-}" KN_STUDY="${KN_DIR}" KN_OUT="${KN_OUT}" RVSIM_LIB="${KN_LIB}" \\',
  '      SLURM_JOB_ID="${SLURM_JOB_ID:-}" SLURM_ARRAY_TASK_ID="${SLURM_ARRAY_TASK_ID:-}" OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1 ${envv[@]+"${envv[@]}"} "${KN_RSCRIPT}" --vanilla "$@" )',
  '}'), file.path(M, "hpc", "env.sh"))
sh <- function(cmd, root = M, env = character(0)) {
  o <- suppressWarnings(system2("bash", c("-c", shQuote(cmd)), env = c(paste0("SLURM_SUBMIT_DIR=", root), "SLURM_JOB_ID=4242", env), stdout = TRUE, stderr = TRUE))
  list(status = if (is.null(attr(o, "status"))) 0L else attr(o, "status"), out = o)
}
r <- sh(sprintf("cd %s && bash hpc/l2d_cpl_build_job_Ver3.sh", shQuote(M)))
cat(paste0("   | ", utils::tail(r$out, 4)), sep = "\n")
ok(r$status == 0L, sprintf("the build job body (hpc/l2d_cpl_build_job_Ver3.sh) runs to the end exactly as on RED: relative folder names, the mirror of the study as working folder, Rscript --vanilla, a cleaned environment (exit %d)", r$status))
built <- c("lib_l2d_cpl_ref_code", "lib_l2d_cpl_code", "lib_l2d_cpl_measure"); ok(all(file.exists(file.path(M, built, "BUILD.tsv"))) && dir.exists(file.path(M, "lib_l2d_cpl_rvsim", "rvsim")) && dir.exists(file.path(M, "lib_l2d_cpl_ref_rvsim", "rvsim")), "the five folders of the build exist and each build record (BUILD.tsv) is written")
ok(file.exists(file.path(M, "log", "L2d_cpl", "build_done_4242.txt")) && any(grepl("lib_l2d_cpl_measure/BUILD.tsv", readLines(file.path(M, "log", "L2d_cpl", "build_done_4242.txt")))), "the job's done record lists the hash of the measure kernel's build record")
# made to fail: the first version of the build script in the same form
M1 <- file.path(scratch, "mirror_v1"); dir.create(M1); invisible(file.copy(file.path(M, c("R", "landscape", "isolation", "hpc", "home")), M1, recursive = TRUE))
r <- sh(sprintf("cd %s && source hpc/env.sh && kn_rscript R/kn_l2d_cpl_build.R lib_l2d_cpl_code lib_l2d_cpl_rvsim", shQuote(M1)), M1)
ok(r$status != 0L && any(grepl("cannot open", r$out)) && dir.exists(file.path(M1, "lib_l2d_cpl_code")), "made to fail: the first version of the build script, called as the job calls it (relative folder names), dies in the tar step and leaves its folder behind (finding 1 as found)")
# a failed build removes its own folder: a patch that does not apply
M2 <- file.path(scratch, "mirror_bad"); dir.create(M2); invisible(file.copy(file.path(M, c("R", "landscape", "isolation", "hpc", "home")), M2, recursive = TRUE))
pf <- file.path(M2, "R", "kn_l2d_cpl_landscape.patch"); pl <- readLines(pf); k <- grep("^-[^-]", pl)[1L]; pl[k] <- paste0(pl[k], " (broken)"); writeLines(pl, pf)
r <- sh(sprintf("cd %s && source hpc/env.sh && kn_rscript R/kn_l2d_cpl_build_Ver2.R lib_l2d_cpl_code lib_l2d_cpl_rvsim", shQuote(M2)), M2)
ok(r$status != 0L && !dir.exists(file.path(M2, "lib_l2d_cpl_code")) && !dir.exists(file.path(M2, "lib_l2d_cpl_rvsim")) && any(grepl("removed the partial folder", r$out)) && any(grepl("does not match", r$out)), sprintf("a build that fails (a patch that does not apply) names its error, removes the partial folder it made and exits non-zero (exit %d)", r$status))
writeLines(readLines(file.path(study, "R", "kn_l2d_cpl_landscape.patch")), pf)
r <- sh(sprintf("cd %s && source hpc/env.sh && kn_rscript R/kn_l2d_cpl_build_Ver2.R lib_l2d_cpl_code lib_l2d_cpl_rvsim", shQuote(M2)), M2)
ok(r$status == 0L && file.exists(file.path(M2, "lib_l2d_cpl_code", "BUILD.tsv")), sprintf("with the patch restored the rerun in the same folder builds (a rerun is possible after a failed build; exit %d)", r$status))
r <- sh(sprintf("cd %s && source hpc/env.sh && kn_rscript R/kn_l2d_cpl_build_Ver2.R lib_l2d_cpl_code lib_l2d_cpl_rvsim", shQuote(M2)), M2)
ok(r$status != 0L && any(grepl("Refusing to overwrite", r$out)) && file.exists(file.path(M2, "lib_l2d_cpl_code", "BUILD.tsv")), "a folder that exists is never overwritten and never removed by a refusal")
unlink(c(M1, M2), recursive = TRUE)
tick("section 2")

# ============================================================ 3 ====================================================================================================
cat("== 3. finding 5: the measure kernel is built once and loaded ==\n")
bt <- utils::read.delim(file.path(M, "lib_l2d_cpl_measure", "BUILD.tsv"), stringsAsFactors = FALSE)
ok(identical(bt$sha256[bt$item == "R/kn_l2d_cpl_measure.cpp"], sha_of("R/kn_l2d_cpl_measure.cpp")) && nrow(bt) == 3L && all(nchar(bt$sha256) == 64L), "the measure kernel's build record holds the sha256 of R/kn_l2d_cpl_measure.cpp, of the build script and of the installed shared library")
code_lines <- function(f) sub("#.*$", "", rl(f))
no_cpp <- c("R/kn_l2d_cpl_tables_Ver2.R", "R/kn_l2d_cpl_qualify_Ver2.R", "R/kn_l2d_cpl_task_common_Ver2.R", "R/kn_l2d_cpl_population_task_Ver2.R", "R/kn_l2d_cpl_dataset_task_Ver2.R", "R/kn_l2d_cpl_truth_task_Ver2.R")
ok(!any(vapply(no_cpp, function(f) any(grepl("sourceCpp\\(", code_lines(f))), NA)), "no file of the tables job and of the tasks (Ver2) calls sourceCpp: the kernel is loaded from its folder")
ok(sum(grepl("sourceCpp\\(", code_lines("R/kn_l2d_cpl_landscape.R"))) == 1L, "the one sourceCpp left is kn_cpl_setup() of the constructor file (used by the gate jobs and the tests, one process each, never by the 165 tasks)")
ex <- parse(file.path(study, "R", "kn_l2d_cpl_tables_Ver2.R")); fdef <- Filter(function(e) is.call(e) && identical(e[[1L]], as.name("<-")) && identical(e[[2L]], as.name("kn_l2d_cpl_load_kernel")), as.list(ex))[[1L]]
ldr <- eval(fdef[[3L]]); environment(ldr) <- globalenv()
assign("rv_cpl_parts_cpp", function(...) NULL, envir = globalenv())
mlib <- file.path(M, "lib_l2d_cpl_measure")
ok(isTRUE(ldr(study = study, lib = mlib)) && exists("kn_cpl_sums_cpp", mode = "function") && nzchar(Sys.getenv("KN_CPL_MEASURE_SHA256")) && identical(Sys.getenv("KN_CPL_MEASURE_SHA256"), sha_of("R/kn_l2d_cpl_measure.cpp")), "kn_l2d_cpl_load_kernel() loads the built package and records the source's hash for the run records")
set.seed(1); g <- matrix(rnorm(200 * 22), 200, 22); l <- matrix(rnorm(200 * 22), 200, 22); g[sample(length(g), 300)] <- NA; l[sample(length(l), 300)] <- NA
e2 <- new.env(); Rcpp::sourceCpp(file.path(study, "R", "kn_l2d_cpl_measure.cpp"), cacheDir = file.path(scratch, "cache_ref"), env = e2)
ok(identical(kn_cpl_sums_cpp(g, l), e2$kn_cpl_sums_cpp(g, l)), "the loaded kernel gives exactly the numbers of the kernel compiled from the same source (200 x 22 random steps with missing values)")
rm(kn_cpl_sums_cpp, envir = globalenv())
Sys.unsetenv("KN_CPL_MEASURE_SHA256")
S2 <- file.path(scratch, "study_other"); dir.create(file.path(S2, "R"), recursive = TRUE); writeLines(c(rl("R/kn_l2d_cpl_measure.cpp"), "// another source"), file.path(S2, "R", "kn_l2d_cpl_measure.cpp"))
e <- tryCatch(ldr(study = S2, lib = mlib), error = function(e) conditionMessage(e))
ok(is.character(e) && grepl("sha256 differs", e) && !exists("kn_cpl_sums_cpp", mode = "function"), "a built kernel of another source is refused by name (its hash is not the source's)")
e <- tryCatch(ldr(study = study, lib = file.path(scratch, "no_such_lib")), error = function(e) conditionMessage(e))
ok(is.character(e) && grepl("not built", e), "a missing kernel folder is refused with the way to build it")
rm(rv_cpl_parts_cpp, envir = globalenv())
tick("section 3")

# ============================================================ 4 ====================================================================================================
cat("== 4. the scripts of codes A and B as their job scripts call them, past their first input ==\n")
# made-up design tables for the guard's lookup and the design readers (ids of the real form; a split column made here)
dd <- file.path(M, "design", "tables"); dir.create(dd, recursive = TRUE)
source(file.path(study, "R", "kn_tables_lib.R")); source(file.path(study, "R", "kn_tables_v4.R"))
ls_ <- data.frame(landscape_id = c("MG-J3-P4-g__S165001", "MG-J3-P4-g__S165002", "MG-J3-P4-g__S165131", "SEALEDLS-x__S165900"), split = c("development", "development", "sealed", "sealed"), stringsAsFactors = FALSE)
pops <- data.frame(population_id = c("abm_karst__MG-J3-P4-g__S165001__lit2", "abm_karst__MG-J3-P4-g__S165002__lit2", "abm_karst__MG-J3-P4-g__S165131__lit2"), generator = "abm_karst",
                   landscape_id = c("MG-J3-P4-g__S165001", "MG-J3-P4-g__S165002", "MG-J3-P4-g__S165131"), split = c("development", "development", "sealed"), pop_seed = c(111L, 222L, 333L), stringsAsFactors = FALSE)
dss <- data.frame(dataset_id = paste0(pops$population_id, "__T2-i1-d1"), population_id = pops$population_id, split = c("development", "development", "sealed"), stringsAsFactors = FALSE)
kt_write_tsv(ls_, file.path(dd, "landscapes.tsv")); kt_write_tsv(pops, file.path(dd, "populations.tsv")); kt_write_tsv(dss, file.path(dd, "datasets.tsv"))
kt_write_tsv(data.frame(bias_dataset_id = "b__1", split = "development", stringsAsFactors = FALSE), file.path(dd, "datasets_bias.tsv"))
kt_write_tsv(kt_designs(list(I = c(11, 26, 70), D = c(65, 220, 640), mode = "G", second_source = NULL)), file.path(dd, "observation_designs.tsv"))
kt_write_tsv(data.frame(day = c(30, 60), step = KT4$active_step), file.path(dd, KT4$active_file))
label <- "l2d_cpl_20261221"; rd <- file.path("results_hpc", "l2d", label)
job <- function(kind, ..., env = character(0)) sh(sprintf("cd %s && %s bash hpc/l2d_cpl_job_Ver2.sh", shQuote(M), paste(c(sprintf("KN_CPL_JOB=%s KN_CPL_LABEL=%s", kind, label), ...), collapse = " ")), env = env)
tsk <- function(kind, table, n, env = character(0)) sh(sprintf("cd %s && KN_CPL_KIND=%s KN_TABLE=%s KN_L2D_LABEL=%s SLURM_ARRAY_TASK_ID=%d bash hpc/l2d_cpl_array_task_Ver2.sh", shQuote(M), kind, file.path(rd, "tables", table), label, n), env = env)
r <- job("tables", "KN_CPL_BLOCK=41 KN_CPL_NSOLVE=400 KN_CPL_STAGE=timing")
cat(paste0("   | ", utils::tail(r$out, 3)), sep = "\n")
tabs <- file.path(M, rd, "tables")
ok(r$status == 0L && file.exists(file.path(tabs, "l2d_cpl_landscapes.tsv")) && file.exists(file.path(tabs, "l2d_cpl_manifest.tsv")), sprintf("the tables job (hpc/l2d_cpl_job_Ver2.sh tables: block 41, 400 karyotypes, the timing stage) runs on the mirror's made-up design tables (exit %d)", r$status))
nl <- length(readLines(file.path(tabs, "l2d_cpl_landscapes.tsv"))) - 1L; npop <- length(readLines(file.path(tabs, "l2d_cpl_populations.tsv"))) - 1L; nds <- length(readLines(file.path(tabs, "l2d_cpl_datasets.tsv"))) - 1L
ok(nl == 11L && npop == 22L && nds == 198L, sprintf("the timing stage's tables hold 11 landscapes, 22 populations and 198 data sets (%d, %d, %d)", nl, npop, nds))
sc <- utils::read.delim(file.path(tabs, "l2d_cpl_seed_check.tsv"), stringsAsFactors = FALSE)
ok(nrow(sc) == 25L && !any(sc$hit), "the seed check of the 25 seeds of block 41 ran through the guard: no hit")
# a compiler that cannot compile: any task that calls sourceCpp would fail
mk <- file.path(scratch, "Makevars_nocompile"); writeLines(c("CXX=/nonexistent/g++", "CXX11=/nonexistent/g++", "CXX14=/nonexistent/g++", "CXX17=/nonexistent/g++", "CXX20=/nonexistent/g++", "CC=/nonexistent/gcc"), mk)
nc <- paste0("FAKE_R_MAKEVARS_USER=", mk)
res <- vapply(1:11, function(i) tsk("qual", "l2d_cpl_landscapes.tsv", i, nc)$status, 0L)
ok(all(res == 0L), sprintf("the qualification array task (hpc/l2d_cpl_array_task_Ver2.sh qual) runs for every one of the 11 landscapes of the table at production size with a compiler that cannot compile: the kernel is loaded, never compiled (%d of 11 exit 0)", sum(res == 0L)))
ok(length(list.files(file.path(M, rd, "qual"), pattern = "__qual\\.rds$")) == 11L, "eleven qualification results are written")
r <- tsk("qual", "l2d_cpl_landscapes.tsv", 1L, nc); ok(r$status == 0L && any(grepl("EXISTS", r$out)), "a second run of a finished qualification task is skipped (the record matches)")
r <- job("qualsum"); ok(r$status %in% c(0L, 1L) && file.exists(file.path(M, "log", "L2d_cpl", paste0("gate_qual_", label, ".txt"))) && file.exists(file.path(M, rd, "qual_summary", "qual_gates.tsv")), sprintf("the summary job (qualsum) runs on the 11 results and writes its verdict file and its gate table (verdict %s, exit %d)", readLines(file.path(M, "log", "L2d_cpl", paste0("gate_qual_", label, ".txt")))[1L], r$status))
gt <- utils::read.delim(file.path(M, rd, "qual_summary", "qual_gates.tsv"), stringsAsFactors = FALSE)
ok(any(gt$gate == "11.5 founder rule") && any(gt$gate == "11.5 founder share, stored equals recomputed") && all(gt$pass[gt$gate == "11.5 founder share, stored equals recomputed"]), "the founder gates of 11.5 are in the table; the stored share equals the recomputed one on all 11 landscapes (finding 4, job form)")
op <- tsk("population", "l2d_cpl_populations.tsv", 1L, nc); ok(op$status == 0L, sprintf("the population array task (population 1) runs (exit %d)", op$status))
op2 <- tsk("population", "l2d_cpl_populations.tsv", 2L, nc); ok(op2$status == 0L, sprintf("the population array task (population 2) runs (exit %d)", op2$status))
od <- tsk("dataset", "l2d_cpl_datasets.tsv", 1L, nc); ok(od$status == 0L, sprintf("the data-set array task (data set 1) runs (exit %d)", od$status))
ot <- tsk("truth", "l2d_cpl_datasets.tsv", 1L, nc); ok(ot$status == 0L, sprintf("the truth array task (data set 1) runs (exit %d)", ot$status))
r <- job("qualds"); ok(r$status == 0L && file.exists(file.path(M, rd, "qual_dataset", "qual_populations.tsv")) && any(grepl("span check: not part of this line", r$out)), sprintf("the data-set qualification job (qualds) runs on the two populations that exist and states that the span check is not part of this line (exit %d)", r$status))
# --card: refused by the job, by the script, in every mode
r <- job("qualds", "KN_CPL_CARD=x.tsv"); ok(r$status == 1L && any(grepl("KN_CPL_CARD is set", r$out)), "the job script refuses a KN_CPL_CARD in its environment")
for (md in list(c("task", file.path(rd, "tables", "l2d_cpl_landscapes.tsv"), "1"), c("summary", file.path(rd, "tables", "l2d_cpl_landscapes.tsv")), c("dataset", file.path(rd, "tables", "l2d_cpl_datasets.tsv")))) {
  r <- sh(sprintf("cd %s && source hpc/env.sh && kn_rscript R/kn_l2d_cpl_qualify_Ver2.R %s --card x.tsv", shQuote(M), paste(md, collapse = " ")))
  ok(r$status != 0L && any(grepl("--card is refused", r$out)), sprintf("finding 2: `--card` is refused by the qualification script in mode %s (exit %d)", md[1L], r$status))
}
cards <- c(Sys.glob(file.path(study, "R", "kn_l2d_cpl_*_Ver2.R")), Sys.glob(file.path(study, "hpc", "l2d_cpl_*_Ver[23].sh")), file.path(study, "R", "tests", c("test_kn_l2d_cpl_fix.R")))
hits <- unlist(lapply(setdiff(cards, file.path(study, "R", "tests", "test_kn_l2d_cpl_fix.R")), function(f) { x <- readLines(f, warn = FALSE); grep("cards/|\\.card|card_args|opt\\(\"card\"\\)|kn_span_production|KN_CPL_CARD=\"\\$\\{card\\}\"", x, value = TRUE) }))
ok(length(hits) == 0L, sprintf("finding 2: no new file holds a path to a card, a card variable passed on or the span production (%d lines)", length(hits)))
tick("section 4")

# ============================================================ 5 ====================================================================================================
cat("== 5. codetools::findGlobals on the changed R files, with the code set loaded as the scripts load it ==\n")
fg <- file.path(M, "R", "fix_findglobals.R")
writeLines(c(
  'this_files <- strsplit(Sys.getenv("FG_FILES"), ",", fixed = TRUE)[[1L]]',
  'source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_l2d_cpl_task_common_Ver2.R")); source(file.path(KN_STUDY, "R", "kn_split_guard.R")); source(file.path(KN_STUDY, "R", "kn_l2d_cpl_landscape.R"))',
  'source(file.path(KN_STUDY, "R", "kn_l2d_cpl_tables_Ver2.R")); source(file.path(KN_STUDY, "R", "kn_qualify.R")); source(file.path(KN_STUDY, "R", "kn_run2_lib.R")); source(file.path(KN_STUDY, "R", "kn_run2_truth_lib.R"))',
  'source(file.path(KN_STUDY, "R", "kn_measures.R")); source(file.path(KN_STUDY, "R", "kn_l2d_cpl_truth_task_Ver2.R")); source(file.path(KN_STUDY, "R", "kn_l2d_cpl_population_task_Ver2.R")); source(file.path(KN_STUDY, "R", "kn_l2d_cpl_dataset_task_Ver2.R"))',
  'source(file.path(KN_STUDY, "R", "kn_l2d_cpl_qualify_Ver2.R")); source(file.path(KN_STUDY, "R", "kn_pilot_lib.R")); source(file.path(KN_STUDY, "R", "kn_rules_v4.R"))',
  'res <- list()',
  'for (f in this_files) {',
  '  ex <- parse(file.path(KN_STUDY, f), keep.source = FALSE)',
  '  for (e in ex) {',
  '    if (is.call(e) && identical(e[[1L]], as.name("<-")) && is.call(e[[3L]]) && identical(e[[3L]][[1L]], as.name("function"))) { fn <- eval(e[[3L]], globalenv()); nm <- as.character(e[[2L]]) }',
  '    else if (is.call(e) && identical(e[[1L]], as.name("if")) && grepl("sys.nframe", deparse(e[[2L]])[1L], fixed = TRUE)) { fn <- eval(call("function", NULL, e[[3L]]), globalenv()); nm <- "<script block>" }',
  '    else next',
  '    g <- codetools::findGlobals(fn, merge = FALSE)',
  '    miss <- setdiff(g$functions, c(ls(globalenv(), all.names = TRUE), ls(baseenv(), all.names = TRUE)))',
  '    miss <- miss[!vapply(miss, function(n) exists(n, mode = "function"), NA)]',
  '    if (length(miss)) res[[length(res) + 1L]] <- data.frame(file = f, fn = nm, unresolved = paste(miss, collapse = " "), stringsAsFactors = FALSE)',
  '  }',
  '}',
  'out <- if (length(res)) do.call(rbind, res) else data.frame(file = character(), fn = character(), unresolved = character())',
  'write.table(out, file.path(Sys.getenv("FG_OUT")), sep = "\\t", quote = FALSE, row.names = FALSE); cat("findGlobals done:", nrow(out), "function(s) with unresolved names\\n")'), fg)
chg <- c("R/kn_l2d_cpl_tables_Ver2.R", "R/kn_l2d_cpl_qualify_Ver2.R", "R/kn_l2d_cpl_task_common_Ver2.R", "R/kn_l2d_cpl_population_task_Ver2.R", "R/kn_l2d_cpl_dataset_task_Ver2.R", "R/kn_l2d_cpl_truth_task_Ver2.R", "R/kn_l2d_cpl_build_Ver2.R")
out_fg <- file.path(M, "findglobals.tsv")
r <- sh(sprintf("cd %s && source hpc/env.sh && export APPTAINERENV_KN_CPL_CODE=%s APPTAINERENV_FG_FILES=%s APPTAINERENV_FG_OUT=%s && export KN_LIB=%s && kn_rscript R/fix_findglobals.R", shQuote(M), shQuote(file.path(M, "lib_l2d_cpl_code")), shQuote(paste(setdiff(chg, "R/kn_l2d_cpl_build_Ver2.R"), collapse = ",")), shQuote(out_fg), shQuote(file.path(M, "lib_l2d_cpl_rvsim"))))
cat(paste0("   | ", utils::tail(r$out, 2)), sep = "\n")
ok(r$status == 0L && file.exists(out_fg), sprintf("findGlobals ran on every function and script block of the six changed R files in a fresh process with the code set loaded (exit %d)", r$status))
if (file.exists(out_fg)) { u <- utils::read.delim(out_fg, stringsAsFactors = FALSE); if (nrow(u)) print(u); ok(nrow(u) == 0L, sprintf("no unresolved function name in the changed files (%d function(s) with one)", nrow(u))) }
bx <- parse(file.path(study, "R", "kn_l2d_cpl_build_Ver2.R"), keep.source = FALSE); bf <- Filter(function(e) is.call(e) && identical(e[[1L]], as.name("<-")) && identical(e[[2L]], as.name("kn_cpl_build_run")), as.list(bx))[[1L]]
gb <- codetools::findGlobals(eval(bf[[3L]], globalenv()), merge = FALSE)$functions
ok(all(vapply(setdiff(gb, c("kn_cpl_make_code", "kn_cpl_sha256_file")), function(n) exists(n, mode = "function"), NA)), sprintf("findGlobals on the build script's work function: only functions of base R and the two of the patch library remain (%s)", paste(intersect(gb, c("kn_cpl_make_code", "kn_cpl_sha256_file")), collapse = ", ")))
tick("section 5")

cat(sprintf("\n%d check(s) passed, %d failed (%.0f s)\n", n_ok, fails, proc.time()[["elapsed"]] - t_start))
quit(status = if (fails == 0L) 0L else 1L)
