# Tests of fix 2 of L2D_4.3 (defect found on RED, log/L2D_4.6.md): hpc/l2d_s4_job_submit_Ver3.sh and a scan of every stage-4 shell script for a comment line directly after a line that ends in a backslash.
#   Rscript R/tests/test_kn_l2d_s4_Ver3.R
# The submitter is run end to end (not --dry-run) in a temporary study folder with a fake `sbatch` on PATH that records its arguments, a `date` function in the stub env.sh (the GNU option), and stubs of hpc/env.sh and of the static checks.
# SYNTHETIC only: no population, data set, fit or design table is read; the split guard is not used. Scratch: results_local/l2d_s4_dev/test_scratch_v3. One R process.
args <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args[grep("^--file=", args)])))
study <- normalizePath(file.path(here, "..", ".."))
scratch <- file.path(study, "results_local", "l2d_s4_dev", "test_scratch_v3"); unlink(scratch, recursive = TRUE); dir.create(scratch, recursive = TRUE)
fails <- 0L; n_ok <- 0L
ok <- function(cond, msg) { p <- isTRUE(cond); cat(if (p) "PASS " else "FAIL ", msg, "\n", sep = ""); if (p) n_ok <<- n_ok + 1L else fails <<- fails + 1L }
rl <- function(f) readLines(file.path(study, f), warn = FALSE)

cat("== 1. no comment line directly after a line that ends in a backslash ==\n")
# A line that ends in a backslash continues into the next line; if that is a comment line it turns the rest of the command into a comment or a separate command (the defect of Ver2).
bad_lines <- function(f) { x <- rl(f); i <- which(grepl("\\\\\\s*$", x) & !grepl("^\\s*#", x)); i[grepl("^\\s*#", x[i + 1L])] + 1L }
sh <- sort(c(Sys.glob(file.path(study, "hpc", "l2d_s4_*.sh")), Sys.glob(file.path(study, "hpc", "l2d_fc_*.sh")))); sh <- sub(paste0(study, "/"), "", sh, fixed = TRUE)
res <- lapply(sh, bad_lines); names(res) <- sh
offenders <- names(res)[lengths(res) > 0L]
ok(length(sh) >= 15L, sprintf("the scan covers %d stage-4 shell scripts (code A, the audited ones and the Ver2 and Ver3 files, and code B)", length(sh)))
ok(identical(offenders, "hpc/l2d_s4_job_submit_Ver2.sh"), sprintf("the only script with the pattern is the superseded hpc/l2d_s4_job_submit_Ver2.sh (found: %s)", paste(offenders, collapse = ", ")))
ok(identical(res[["hpc/l2d_s4_job_submit_Ver2.sh"]], 101L), "... at its line 101, the comment after the continued sbatch command")
ok(length(bad_lines("hpc/l2d_s4_job_submit_Ver3.sh")) == 0L, "hpc/l2d_s4_job_submit_Ver3.sh has no such line")
tmp <- file.path(scratch, "probe.sh"); writeLines(c("echo a \\", "# comment", "echo b"), tmp)
x <- readLines(tmp); i <- which(grepl("\\\\\\s*$", x) & !grepl("^\\s*#", x)); ok(identical(i[grepl("^\\s*#", x[i + 1L])] + 1L, 2L), "the scan finds the pattern in a probe file")

cat("== 2. hpc/l2d_s4_job_submit_Ver3.sh against hpc/l2d_s4_job_submit_Ver2.sh and its original ==\n")
ok(system2("bash", c("-n", shQuote(file.path(study, "hpc", "l2d_s4_job_submit_Ver3.sh")))) == 0L, "bash -n: the syntax is valid")
diff_new <- function(a_f, b_f, pat) {
  a <- rl(a_f); b <- rl(b_f); n <- length(a); m <- length(b); L <- matrix(0L, n + 1L, m + 1L)
  for (i in n:1) for (j in m:1) L[i, j] <- if (a[i] == b[j]) L[i + 1L, j + 1L] + 1L else max(L[i + 1L, j], L[i, j + 1L])
  i <- 1L; j <- 1L; mb <- logical(m); while (i <= n && j <= m) { if (a[i] == b[j]) { mb[j] <- TRUE; i <- i + 1L; j <- j + 1L } else if (L[i + 1L, j] >= L[i, j + 1L]) i <- i + 1L else j <- j + 1L }
  depth <- cumsum(grepl(paste0("L2D-S4 (", pat, ") \\(begin"), b)) - cumsum(grepl(paste0("L2D-S4 (", pat, ") \\(end\\)"), b)) + grepl(paste0("L2D-S4 (", pat, ") \\(end\\)"), b)
  which(!mb & !(grepl(paste0("L2D-S4 (", pat, ")"), b) | depth > 0L))
}
ok(length(diff_new("hpc/l2d_s4_job_submit_Ver2.sh", "hpc/l2d_s4_job_submit_Ver3.sh", "fix2")) == 0L, "every line of Ver3 that is not Ver2's is marked `L2D-S4 fix2` (the header note, three self-references, the moved comment lines)")
ok(length(diff_new("hpc/l2d_form_job_submit_Ver4.sh", "hpc/l2d_s4_job_submit_Ver3.sh", "change|fix1|fix2")) == 0L, "every line of Ver3 that is not the stage-3 original's is marked (`L2D-S4 change`, `fix1` or `fix2`)")
v2 <- rl("hpc/l2d_s4_job_submit_Ver2.sh"); v3 <- rl("hpc/l2d_s4_job_submit_Ver3.sh"); strip <- function(x) gsub("Ver[23]\\.sh", "VerN.sh", x[!grepl("L2D-S4 fix[12] \\((begin|end)", x) & !grepl("^# Ver3 \\(fix 2", x)])
ok(identical(sub("\\s+# L2D-S4 fix2$", "", strip(v3)), strip(v2)), "apart from the markers, the note and the three self-references Ver3 is Ver2 (nothing else changed)")

cat("== 3. the submitter end to end (not --dry-run), a fake sbatch on PATH ==\n")
mk <- function(name) {
  d <- file.path(scratch, name); dir.create(file.path(d, "hpc"), recursive = TRUE); dir.create(file.path(d, "log"), recursive = TRUE); dir.create(file.path(d, "scripts")); dir.create(file.path(d, "R")); dir.create(file.path(d, "bin")); dir.create(file.path(d, "home"))
  for (f in c("l2d_s4_job_submit_Ver2.sh", "l2d_s4_job_submit_Ver3.sh", "l2d_s4_job_Ver2.sh")) file.copy(file.path(study, "hpc", f), file.path(d, "hpc", f))
  writeLines(c("KN_DIR=\"$(cd \"$(dirname \"${BASH_SOURCE[0]}\")/..\" && pwd)\"", "kn_load_hpc() { :; }; kn_verify_sif() { :; }", "KN_EXCLUDE=none; KN_TIERS=(4G 8G)", "date() { if [[ \"$1\" == --iso-8601=seconds ]]; then command date '+%Y-%m-%dT%H:%M:%S%z'; else command date \"$@\"; fi; }   # GNU option of the HPC; /etc/profile reorders PATH, so a function",
               "kn_rscript() { if [[ \"$1\" == R/kn_split_guard_check.R ]]; then echo \"kn_split_guard_check: scanned $(( $# - 1 )) R file(s); 0 read populations or data sets; 0 call the guard; 0 do not\"; fi; }"), file.path(d, "hpc", "env.sh"))
  writeLines("exit 0", file.path(d, "scripts", "kn_static_check.sh")); writeLines("# stub", file.path(d, "R", "kn_split_guard_check.R")); writeLines("#!/bin/bash", file.path(d, "home", "submit_hourly_add_hours.sh"))
  writeLines(c("#!/bin/bash", "dir=\"$(dirname \"$0\")\"", "printf '%s\\n' \"$*\" >> \"${dir}/sbatch_calls.txt\"", "n=$(( $(cat \"${dir}/counter.txt\" 2>/dev/null || echo 4000) + 1 )); echo \"${n}\" > \"${dir}/counter.txt\"", "echo \"${n}\""), file.path(d, "bin", "sbatch"))
  Sys.chmod(file.path(d, "bin", "sbatch"), "0755")
  d
}
run <- function(d, script, argv) { out <- suppressWarnings(tryCatch(system2("bash", c(shQuote(file.path(d, "hpc", script)), shQuote(argv)), stdout = TRUE, stderr = TRUE, env = c(paste0("PATH=", file.path(d, "bin"), ":", Sys.getenv("PATH")), paste0("HOME=", file.path(d, "home")))), error = function(e) structure(conditionMessage(e), status = 99L))); list(status = if (is.null(attr(out, "status"))) 0L else attr(out, "status"), out = paste(out, collapse = "\n")) }
calls <- function(d) { f <- file.path(d, "bin", "sbatch_calls.txt"); if (file.exists(f)) readLines(f) else character(0) }
lab <- "l2d_s4_20261219"; a <- c("--job", "frame", "--label", lab, "--mem", "4G", "--estimate", "test estimate", "--", "--s1-dir", "tables/s1", "--s3-dir", "tables/s3")
d3 <- mk("v3"); r3 <- run(d3, "l2d_s4_job_submit_Ver3.sh", a); c3 <- calls(d3)
ok(r3$status == 0L && length(c3) == 2L, sprintf("Ver3, job frame: exit 0 and exactly two sbatch calls (the job and its add-hours monitor); got status %d and %d call(s)", r3$status, length(c3)))
ok(length(c3) == 2L && grepl(paste0(file.path(d3, "hpc", "l2d_s4_job_Ver2.sh"), "$"), c3[1L]) && grepl("--qos=xxlarge", c3[1L], fixed = TRUE) && grepl("--job-name=kn2_l2d_s4_frame", c3[1L], fixed = TRUE) && grepl("--export=ALL", c3[1L], fixed = TRUE) && grepl("--output=.*slurm/kn2_l2d_s4_frame_%A_%a.out", c3[1L]) && grepl("--error=", c3[1L], fixed = TRUE) && grepl("--cpus-per-task=1", c3[1L], fixed = TRUE),
   "the first call is the job: it ends with the job script path (hpc/l2d_s4_job_Ver2.sh) and carries --qos=xxlarge, the job name, --export=ALL, --output and --error")
ok(length(c3) == 2L && grepl("--qos=small", c3[2L], fixed = TRUE) && grepl("--time=3-00:00:00", c3[2L], fixed = TRUE) && grepl(paste0(file.path(d3, "home", "submit_hourly_add_hours.sh"), " 4001 3$"), c3[2L]), "the second call is the add-hours monitor (qos small, 3 days) for the job id the first call returned (4001), threshold 3")
jt <- readLines(file.path(d3, "log", "L2d_s4", "jobs.tsv")); ok(length(jt) == 2L && grepl("^4001\t.*\tjob\tframe", jt[1L]) && grepl("^4002\t.*\tmonitor\tof 4001", jt[2L]), "jobs.tsv has the job line (4001) and the monitor line (4002 of 4001)")
ok(any(grepl("kn2_l2d_s4_frame", readLines(file.path(d3, "log", "L2D_hpc_estimates.md")))), "an estimate line was written before sbatch")
d3u <- mk("v3u"); r3u <- run(d3u, "l2d_s4_job_submit_Ver3.sh", c("--job", "units", "--label", lab, "--mem", "4G", "--estimate", "x", "--array", "1-20", "--", "--of", "20", "--s1-dir", "tables/s1")); c3u <- calls(d3u)
ok(r3u$status == 0L && length(c3u) == 2L && grepl("--array=1-20", c3u[1L], fixed = TRUE) && grepl("l2d_s4_job_Ver2.sh$", c3u[1L]) && grepl("--qos=small", c3u[2L], fixed = TRUE), "job units with --array 1-20: the job call carries --array=1-20 and the job script path; the monitor follows")
d3m <- mk("v3m"); dir.create(file.path(d3m, "log", "L2d_s4"), recursive = TRUE); tbl <- sprintf("results_hpc/l2d/%s/tables/tasks_l2d_s4_fit.tsv", lab); writeLines(paste("1111", "t", "array", tbl, "0", "1-3", "3", "mem 4G", sep = "\t"), file.path(d3m, "log", "L2d_s4", "jobs.tsv"))
writeLines(c("#!/bin/bash", "echo '1111_1|COMPLETED|4G|0:0'"), file.path(d3m, "bin", "sacct")); Sys.chmod(file.path(d3m, "bin", "sacct"), "0755")
r3m <- run(d3m, "l2d_s4_job_submit_Ver3.sh", c("--job", "missing", "--label", lab, "--mem", "4G", "--estimate", "x", "--", tbl)); c3m <- calls(d3m)
ok(r3m$status == 0L && length(c3m) == 2L && grepl("l2d_s4_job_Ver2.sh$", c3m[1L]), "job missing end to end: the usage files are written by the script and the job is submitted with its script path")

cat("== 4. the negative control: the same run with the defective Ver2 file ==\n")
d2 <- mk("v2"); r2 <- run(d2, "l2d_s4_job_submit_Ver2.sh", a); c2 <- calls(d2)
ok(!(length(c2) >= 1L && grepl(paste0(file.path(d2, "hpc", "l2d_s4_job_Ver2.sh"), "$"), c2[1L])), "Ver2: the job script path is NOT passed to sbatch (the defect), so the end-to-end test of section 3 catches this class of defect")

cat(sprintf("\n%d passed, %d failed\n", n_ok, fails))
quit(status = if (fails) 1L else 0L)
