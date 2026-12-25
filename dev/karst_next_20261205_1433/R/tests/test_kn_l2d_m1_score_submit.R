# Tests of hpc/l2d_m1_score_submit.sh and hpc/l2d_m1_score_job.sh (step M1.13, brief L2D_M1.13a): the sbatch wrapper of the M1 scorer.
#   Rscript R/tests/test_kn_l2d_m1_score_submit.R
# The submitter is run end to end (not --dry-run) in a scratch study folder with a fake `sbatch` on PATH that records its arguments and whether the estimate line existed at that moment, a `date` function in the
# stub env.sh (the GNU option of the HPC), a stub of hpc/env.sh and stubs of the static checks and the scorer. The job script is run in the same scratch folder with a stub kn_rscript.
# SYNTHETIC only: no population, data set, fit or design table is read; the split guard is not used. Scratch: results_local/l2d_m1_dev/test_scratch_m1_score. One R process.
args <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args[grep("^--file=", args)])))
study <- normalizePath(file.path(here, "..", ".."))
scratch <- file.path(study, "results_local", "l2d_m1_dev", "test_scratch_m1_score"); unlink(scratch, recursive = TRUE); dir.create(scratch, recursive = TRUE)
fails <- 0L; n_ok <- 0L
ok <- function(cond, msg) { p <- isTRUE(cond); cat(if (p) "PASS " else "FAIL ", msg, "\n", sep = ""); if (p) n_ok <<- n_ok + 1L else fails <<- fails + 1L }
rl <- function(f) readLines(file.path(study, f), warn = FALSE)
sub_sh <- "hpc/l2d_m1_score_submit.sh"; job_sh <- "hpc/l2d_m1_score_job.sh"

cat("== 1. syntax, and no comment line directly after a line that ends in a backslash ==\n")
bad_lines <- function(f) { x <- rl(f); i <- which(grepl("\\\\\\s*$", x)); i[grepl("^\\s*#", x[i + 1L])] + 1L }   # any line ending in a backslash (a comment line too) followed by a comment line
for (f in c(sub_sh, job_sh)) {
  ok(system2("bash", c("-n", shQuote(file.path(study, f)))) == 0L, sprintf("bash -n: %s is valid", f))
  ok(length(bad_lines(f)) == 0L, sprintf("%s has no comment line directly after a line that ends in a backslash", f))
  ok(!any(grepl("\\\\\\s*$", rl(f))), sprintf("%s has no line ending in a backslash at all", f))
}
tmp <- file.path(scratch, "probe.sh"); writeLines(c("echo a \\", "# comment", "echo b"), tmp)
x <- readLines(tmp); i <- which(grepl("\\\\\\s*$", x)); ok(identical(i[grepl("^\\s*#", x[i + 1L])] + 1L, 2L), "the scan finds the pattern in a probe file")

cat("== 2. the submitter end to end (not --dry-run), a fake sbatch on PATH ==\n")
mk <- function(name, scanned_too_few = FALSE, monitor = TRUE) {
  d <- file.path(scratch, name); for (s in c("hpc", "log", "scripts", "R", "bin", "home")) dir.create(file.path(d, s), recursive = TRUE)
  for (f in c("l2d_m1_score_submit.sh", "l2d_m1_score_job.sh", "l2d_m1_common.sh")) file.copy(file.path(study, "hpc", f), file.path(d, "hpc", f))
  writeLines(c("KN_DIR=\"$(cd \"$(dirname \"${BASH_SOURCE[0]}\")/..\" && pwd)\"; KN_OUT=\"${KN_DIR}/results\"", "kn_load_hpc() { :; }; kn_verify_sif() { :; }", "KN_EXCLUDE=none",
               "date() { if [[ \"$1\" == --iso-8601=seconds ]]; then command date '+%Y-%m-%dT%H:%M:%S%z'; else command date \"$@\"; fi; }   # GNU option of the HPC; /etc/profile reorders PATH, so a function",
               "kn_rscript() {",
               "  if [[ \"$1\" == R/kn_split_guard_check.R ]]; then echo \"kn_split_guard_check: scanned $(( $# - 1 - ${STUB_SCAN_LESS:-0} )) R file(s); 0 read populations or data sets; 0 call the guard; 0 do not\"; return 0; fi",
               "  printf 'R_LIBS=[%s] %s\\n' \"${APPTAINERENV_R_LIBS-unset}\" \"$*\" >> \"${KN_DIR}/rscript_calls.txt\"; return \"${STUB_R_EXIT:-0}\"",
               "}"), file.path(d, "hpc", "env.sh"))
  writeLines(c("#!/bin/bash", "printf '%s\\n' \"$*\" > \"$(dirname \"$0\")/../static_args.txt\"", "[[ -f \"$(dirname \"$0\")/../static_fail\" ]] && exit 1", "exit 0"), file.path(d, "scripts", "kn_static_check.sh"))
  writeLines(c("# stub", ".KSG_CHECK_SKIP <- c(\"kn_split_guard.R\", \"kn_split_guard_check.R\", \"test_kn_split_guard.R\")"), file.path(d, "R", "kn_split_guard_check.R"))
  writeLines("# stub scorer", file.path(d, "R", "kn_l2d_m1_score_Ver2.R"))
  if (monitor) { writeLines("#!/bin/bash", file.path(d, "home", "submit_hourly_add_hours.sh")) }
  writeLines(c("#!/bin/bash", "dir=\"$(dirname \"$0\")\"; n=$(( $(cat \"${dir}/counter.txt\" 2>/dev/null || echo 7000) + 1 )); echo \"${n}\" > \"${dir}/counter.txt\"",
               "est=$(wc -l < \"${dir}/../log/L2D_hpc_estimates.md\" 2>/dev/null | tr -d ' ' || true); jt=$([[ -e \"${dir}/../log/L2d_m1/jobs.tsv\" ]] && echo yes || echo no)",
               "printf 'EST=%s JOBS=%s %s\\n' \"${est:-0}\" \"${jt}\" \"$*\" >> \"${dir}/sbatch_calls.txt\"",
               "if [[ -f \"${dir}/fail_second\" && \"${n}\" -eq 7002 ]]; then exit 1; fi", "echo \"${n}\""), file.path(d, "bin", "sbatch"))
  Sys.chmod(file.path(d, "bin", "sbatch"), "0755")
  dir.create(file.path(d, "results_hpc", "l2d", "l2d_m1p_20261218", "tables"), recursive = TRUE); dir.create(file.path(d, "results_hpc", "l2d", "l2d_m1c_20261220", "tables"), recursive = TRUE)
  writeLines("stub", file.path(d, "results_hpc", "l2d", "l2d_m1p_20261218", "tables", "l2d_m1_fits.tsv")); writeLines("stub", file.path(d, "results_hpc", "l2d", "l2d_m1c_20261220", "tables", "l2d_m1_fits.tsv"))
  writeLines("stub", file.path(d, "sacct.tsv"))
  d
}
run <- function(d, script, argv, extra = character(0)) { out <- suppressWarnings(tryCatch(system2("bash", c(shQuote(file.path(d, "hpc", script)), shQuote(argv)), stdout = TRUE, stderr = TRUE,
  env = c(paste0("PATH=", file.path(d, "bin"), ":", Sys.getenv("PATH")), paste0("HOME=", file.path(d, "home")), extra)), error = function(e) structure(conditionMessage(e), status = 99L)))
  list(status = if (is.null(attr(out, "status"))) 0L else attr(out, "status"), out = paste(out, collapse = "\n")) }
calls <- function(d) { f <- file.path(d, "bin", "sbatch_calls.txt"); if (file.exists(f)) readLines(f) else character(0) }
est_lines <- function(d) { f <- file.path(d, "log", "L2D_hpc_estimates.md"); if (file.exists(f)) readLines(f) else character(0) }
labp <- "l2d_m1p_20261218"; fitsp <- sprintf("results_hpc/l2d/%s/tables/l2d_m1_fits.tsv", labp)
good <- c("--stage", "pilot", "--label", labp, "--fits", fitsp, "--mem", "64G", "--time", "06:00:00", "--estimate", "test estimate")
d <- mk("ok"); r <- run(d, "l2d_m1_score_submit.sh", good); cl <- calls(d)
ok(r$status == 0L && length(cl) == 2L, sprintf("pilot: exit 0 and exactly two sbatch calls (the job and its add-hours monitor); got status %d and %d call(s)", r$status, length(cl)))
job_path <- file.path(d, "hpc", "l2d_m1_score_job.sh")
ok(length(cl) == 2L && grepl(paste0(job_path, "$"), cl[1L]), "the first call ends with the job script path (hpc/l2d_m1_score_job.sh)")
ok(length(cl) == 2L && all(vapply(c("--qos=xxlarge", "--cpus-per-task=1", "--job-name=kn2_l2d_m1_score", "--time=06:00:00", "--mem=64G", "--parsable"), function(p) grepl(p, cl[1L], fixed = TRUE), NA)) &&
     grepl(paste0("--output=", d, "/log/L2d_m1/slurm/kn2_l2d_m1_score_%j.out"), cl[1L], fixed = TRUE) && grepl(paste0("--error=", d, "/log/L2d_m1/slurm/kn2_l2d_m1_score_%j.err"), cl[1L], fixed = TRUE),
   "the job call: qos xxlarge, one CPU, job name kn2_l2d_m1_score, the time and memory asked for, output and error under log/L2d_m1/slurm/")
ok(length(cl) == 2L && grepl(sprintf("--export=ALL,KN_SCORE_FITS=%s,KN_SCORE_STAGE=pilot,KN_SCORE_LABEL=%s ", fitsp, labp), cl[1L], fixed = TRUE), "the job call exports the fits table, the stage and the label")
ok(length(cl) == 2L && grepl("--qos=small", cl[2L], fixed = TRUE) && grepl("--time=3-00:00:00", cl[2L], fixed = TRUE) && grepl("--export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE", cl[2L], fixed = TRUE) &&
     grepl(paste0(file.path(d, "home", "submit_hourly_add_hours.sh"), " 7001 3$"), cl[2L]), "the second call is the add-hours monitor (qos small, 3 days) for the id the first call returned (7001), threshold 3")
ok(length(cl) == 2L && grepl("^EST=[1-9][0-9]* JOBS=no ", cl[1L]), "the estimate line existed (and jobs.tsv did not) when the job was submitted: the estimate comes first")
el <- est_lines(d); ok(length(el) == 1L && grepl("kn2_l2d_m1_score: 1 task, memory 64G, wall time limit 06:00:00, CPU hours at most 6 .*stage pilot, label l2d_m1p_20261218; test estimate", el[1L]), "the estimate line holds job name, tasks, memory, time, CPU hours, stage, label and the text")
jt <- readLines(file.path(d, "log", "L2d_m1", "jobs.tsv")); ok(length(jt) == 2L && grepl("^7001\t.*\tjob\tkn2_l2d_m1_score\thpc/l2d_m1_score_job.sh\tstage pilot", jt[1L]) && grepl("^7002\t.*\tmonitor\tof 7001\ttime 3-00:00:00", jt[2L]), "jobs.tsv has the job line (7001) and the monitor line (7002 of 7001)")
sa <- readLines(file.path(d, "static_args.txt")); ok(length(sa) == 1L && grepl("R/kn_l2d_m1_score_Ver2.R", sa, fixed = TRUE) && grepl("hpc/l2d_m1_score_job.sh", sa, fixed = TRUE) && grepl("hpc/l2d_m1_score_submit.sh", sa, fixed = TRUE) && grepl("R/kn_l2d_rate_plugins_Ver2.R", sa, fixed = TRUE),
   "the static check was run on the job script, the submitter, the scorer and the plug-in file")
ok(length(list.files(file.path(d, "log", "L2d_m1", "submissions"))) == 1L && any(grepl("exit 0", readLines(list.files(file.path(d, "log", "L2d_m1", "submissions"), full.names = TRUE)))), "a submission file records both static checks")

dc <- mk("core"); rc <- run(dc, "l2d_m1_score_submit.sh", c("--stage", "core", "--label", "l2d_m1c_20261220", "--fits", "results_hpc/l2d/l2d_m1c_20261220/tables/l2d_m1_fits.tsv", "--mem", "128G", "--time", "12:00:00", "--estimate", "x", "--sacct", "sacct.tsv")); ccl <- calls(dc)
ok(rc$status == 0L && length(ccl) == 2L && grepl("KN_SCORE_STAGE=core,KN_SCORE_LABEL=l2d_m1c_20261220,KN_SCORE_SACCT=sacct.tsv ", ccl[1L], fixed = TRUE) && grepl("--time=12:00:00", ccl[1L], fixed = TRUE), "core with a core label, 12:00:00 and --sacct: accepted, the sacct file is exported")
dt <- mk("timing"); rt <- run(dt, "l2d_m1_score_submit.sh", sub("pilot", "timing", good)); ok(rt$status == 0L && length(calls(dt)) == 2L && grepl("KN_SCORE_STAGE=timing", calls(dt)[1L], fixed = TRUE), "timing goes with the pilot label (one round under the pilot label)")

cat("== 3. --dry-run submits nothing ==\n")
dd <- mk("dry"); rd <- run(dd, "l2d_m1_score_submit.sh", c(good, "--dry-run"))
ok(rd$status == 0L && length(calls(dd)) == 0L && length(est_lines(dd)) == 0L && !file.exists(file.path(dd, "log", "L2d_m1", "jobs.tsv")) && grepl("dry run: nothing submitted", rd$out, fixed = TRUE), "--dry-run: exit 0, no sbatch call, no estimate line, no jobs.tsv, and it says so")

cat("== 4. the refusals hold: exit non-zero, no sbatch call, no estimate line ==\n")
refuse <- function(msg, argv, pattern, setup = NULL, ...) {
  dr <- mk(paste0("ref_", gsub("[^A-Za-z0-9]", "_", msg)), ...); if (!is.null(setup)) setup(dr); rr <- run(dr, "l2d_m1_score_submit.sh", argv)
  ok(rr$status != 0L && length(calls(dr)) == 0L && length(est_lines(dr)) == 0L && grepl(pattern, rr$out), sprintf("refused: %s (status %d)", msg, rr$status))
}
sw <- function(from, to) { v <- good; v[v == from] <- to; v }
refuse("a stage-4 label", sw(labp, "l2d_s4_20261219"), "refused")
refuse("a label with a space-free bad form", sw(labp, "l2d_m1x_20261218"), "refused")
refuse("stage pilot with a core label", sw(labp, "l2d_m1c_20261220"), "needs --label l2d_m1p_")
refuse("stage core with a pilot label", sw("pilot", "core"), "needs --label l2d_m1c_")
refuse("an unknown stage", sw("pilot", "all"), "refused")
refuse("a memory that is not a tier", sw("64G", "100G"), "not a tier")
refuse("time above 12 hours", sw("06:00:00", "12:00:01"), "above 12:00:00")
refuse("time of one day", sw("06:00:00", "24:00:00"), "above 12:00:00")
refuse("time not HH:MM:SS", sw("06:00:00", "6h"), "HH:MM:SS")
refuse("an absolute fits path", sw(fitsp, "/etc/passwd"), "relative path")
refuse("a fits path with ..", sw(fitsp, "results_hpc/../x.tsv"), "relative path")
refuse("a missing fits table", sw(fitsp, "results_hpc/l2d/l2d_m1p_20261218/tables/none.tsv"), "is missing")
refuse("no estimate text", good[good != "test estimate" & good != "--estimate"], "--estimate")
refuse("a missing sacct file", c(good, "--sacct", "nosuch.tsv"), "sacct file")
refuse("an unknown option", c(good, "--array", "1-3"), "unknown option")
refuse("the add-hours monitor script missing", good, "add-hours monitor", monitor = FALSE)
refuse("a failing static check", good, "static check failed", setup = function(dr) writeLines("x", file.path(dr, "static_fail")))
dscan <- mk("scan_few"); rs <- run(dscan, "l2d_m1_score_submit.sh", good, extra = "STUB_SCAN_LESS=5")
ok(rs$status != 0L && length(calls(dscan)) == 0L && length(est_lines(dscan)) == 0L && grepl("scanned too few", rs$out, fixed = TRUE), "refused: the split-guard check scanned fewer R files than must be scanned")

cat("== 5. the monitor failing after the job: exit 3, the job is recorded, the warning names the command ==\n")
df <- mk("mon_fail"); invisible(file.create(file.path(df, "bin", "fail_second"))); rf <- run(df, "l2d_m1_score_submit.sh", good)
ok(rf$status == 3L && length(calls(df)) == 2L && grepl("NOT submitted", rf$out, fixed = TRUE) && grepl("--export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE", rf$out, fixed = TRUE) &&
     any(grepl("monitor FAILED", readLines(file.path(df, "log", "L2d_m1", "jobs.tsv")))), "monitor sbatch fails: exit 3, jobs.tsv records the failure, the warning prints the command to run by hand")

cat("== 6. the job script: the scorer's arguments and exit status ==\n")
dj <- mk("job"); rj <- run(dj, "l2d_m1_score_job.sh", character(0), extra = c(paste0("KN_SCORE_FITS=", fitsp), "KN_SCORE_STAGE=pilot", paste0("KN_SCORE_LABEL=", labp)))
rc1 <- file.path(dj, "rscript_calls.txt"); cj <- if (file.exists(rc1)) readLines(rc1) else character(0)
ok(rj$status == 0L && length(cj) == 1L && grepl(sprintf("^R_LIBS=\\[\\] R/kn_l2d_m1_score_Ver2.R --fits %s --stage pilot --label %s --out results_hpc/l2d/%s/score_pilot$", fitsp, labp, labp), cj[1L]), "the job runs the scorer once with --fits, --stage, --label and --out under the label's results folder, with an empty R_LIBS (the image's libraries)")
ok(dir.exists(file.path(dj, "results_hpc", "l2d", labp, "score_pilot")) && any(grepl("exit 0", readLines(file.path(dj, "log", "L2D_hpc_actual.md")))) && any(grepl("RECORD at start", readLines(file.path(dj, "log", "L2D_hpc_estimates.md")))), "the output folder exists; the start record and the actual line (exit 0) are written")
dj2 <- mk("job_fail"); rj2 <- run(dj2, "l2d_m1_score_job.sh", character(0), extra = c(paste0("KN_SCORE_FITS=", fitsp), "KN_SCORE_STAGE=timing", paste0("KN_SCORE_LABEL=", labp), "KN_SCORE_SACCT=sacct.tsv", "STUB_R_EXIT=7"))
cj2 <- readLines(file.path(dj2, "rscript_calls.txt")); ok(rj2$status == 7L && grepl("--stage timing", cj2, fixed = TRUE) && grepl("--sacct sacct.tsv$", cj2) && any(grepl("exit 7", readLines(file.path(dj2, "log", "L2D_hpc_actual.md")))), "the job exits with the scorer's status (7), passes --sacct, and records the exit in the actual line")
for (bad in list(c("KN_SCORE_STAGE=core", "stage core needs"), c("KN_SCORE_STAGE=all", "refused: stage"), c(paste0("KN_SCORE_FITS=/", fitsp), "must be a relative path"))) {
  db <- mk(paste0("job_bad_", gsub("[^A-Za-z0-9]", "_", bad[1L]))); ex <- c(paste0("KN_SCORE_FITS=", fitsp), "KN_SCORE_STAGE=pilot", paste0("KN_SCORE_LABEL=", labp)); ex[startsWith(ex, sub("=.*", "=", bad[1L]))] <- bad[1L]
  rb <- run(db, "l2d_m1_score_job.sh", character(0), extra = ex); ok(rb$status != 0L && !file.exists(file.path(db, "rscript_calls.txt")) && grepl(bad[2L], rb$out, fixed = TRUE), sprintf("the job refuses %s and runs no R", bad[1L]))
}

cat(sprintf("\n%d passed, %d failed\n", n_ok, fails))
quit(status = if (fails) 1L else 0L)
