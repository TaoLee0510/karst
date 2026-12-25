# L2D-M1 S4_fix (step M1.16, brief L2D_M1.S4_fix): the Ver6 set pointed at hpc/l2d_m1_score_submit_Ver7.sh, hpc/l2d_m1_score_job_Ver6.sh and R/kn_l2d_m1_score_Ver6.R; changed: two cases (a core dry run with the bootstrap, the text of the job refusal); new section 9 (S1-a, S1-b). Everything else is the Ver6 set.
# L2D-M1 S1 (step M1.16, brief L2D_M1.S1): the Ver5 set (unchanged) pointed at hpc/l2d_m1_score_submit_Ver7.sh, hpc/l2d_m1_score_job_Ver6.sh and R/kn_l2d_m1_score_Ver6.R, writing only under tempdir(); plus part 8 for the three new options (--also-label, --interval, --out-tag).
# Ver4 set (L2D-M1 score fix2, step M1.13d): the Ver3 set (unchanged) pointed at hpc/l2d_m1_score_submit_Ver7.sh, hpc/l2d_m1_score_job_Ver6.sh and R/kn_l2d_m1_score_Ver6.R; the line-for-line comparison is Ver4 against Ver3.
# Tests of hpc/l2d_m1_score_submit_Ver7.sh and hpc/l2d_m1_score_job_Ver6.sh (step M1.13, brief L2D_M1.13a): the sbatch wrapper of the M1 scorer.
#   Rscript R/tests/test_kn_l2d_m1_score_submit_Ver7.R
# The submitter is run end to end (not --dry-run) in a scratch study folder with a fake `sbatch` on PATH that records its arguments and whether the estimate line existed at that moment, a `date` function in the
# stub env.sh (the GNU option of the HPC), a stub of hpc/env.sh and stubs of the static checks and the scorer. The job script is run in the same scratch folder with a stub kn_rscript.
# SYNTHETIC only: no population, data set, fit or design table is read; the split guard is not used. Scratch: tempdir(). One R process (the real guard check of section 4b runs as a child process).
args <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args[grep("^--file=", args)])))
study <- normalizePath(file.path(here, "..", ".."))
scratch <- file.path(tempdir(), "test_scratch_m1_score_v6"); unlink(scratch, recursive = TRUE); dir.create(scratch, recursive = TRUE); scratch <- normalizePath(scratch)   # L2D-M1 S1: tempdir(), with symlinks resolved (macOS /var -> /private/var; the scripts print their resolved paths)
fails <- 0L; n_ok <- 0L
ok <- function(cond, msg) { p <- isTRUE(cond); cat(if (p) "PASS " else "FAIL ", msg, "\n", sep = ""); if (p) n_ok <<- n_ok + 1L else fails <<- fails + 1L }
rl <- function(f) readLines(file.path(study, f), warn = FALSE)
sub_sh <- "hpc/l2d_m1_score_submit_Ver7.sh"; job_sh <- "hpc/l2d_m1_score_job_Ver6.sh"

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
  d <- file.path(scratch, name); for (s in c("hpc", "log", "scripts", "R", "bin", "home", file.path("lib_l2d_rate", "karst"))) dir.create(file.path(d, s), recursive = TRUE)
  for (f in c("l2d_m1_score_submit_Ver7.sh", "l2d_m1_score_job_Ver6.sh", "l2d_m1_common.sh")) file.copy(file.path(study, "hpc", f), file.path(d, "hpc", f))
  writeLines(c("KN_DIR=\"$(cd \"$(dirname \"${BASH_SOURCE[0]}\")/..\" && pwd)\"; KN_OUT=\"${KN_DIR}/results\"", "kn_load_hpc() { :; }; kn_verify_sif() { :; }", "KN_EXCLUDE=none",
               "date() { if [[ \"$1\" == --iso-8601=seconds ]]; then command date '+%Y-%m-%dT%H:%M:%S%z'; else command date \"$@\"; fi; }   # GNU option of the HPC; /etc/profile reorders PATH, so a function",
               "kn_rscript() {",
               "  if [[ \"$1\" == R/kn_split_guard_check.R ]]; then",
               "    shift; printf '%s\\n' \"$*\" > \"${KN_DIR}/guard_args.txt\"; local n=0 skip=0 f ex=() fl=0; local -a all=()",
               "    for f in \"$@\"; do if [[ \"${skip}\" == 1 ]]; then ex+=(\"${f}\"); skip=0; elif [[ \"${f}\" == --exclude ]]; then skip=1; else all+=(\"${f}\"); fi; done",
               "    for f in \"${all[@]}\"; do [[ \"$(basename \"${f}\")\" == kn_split_guard.R ]] && continue; [[ \" ${ex[*]-} \" == *\" ${f} \"* ]] && continue; n=$((n + 1)); done",
               "    echo \"kn_split_guard_check: scanned $(( n - ${STUB_SCAN_LESS:-0} )) R file(s); 0 read populations or data sets; 0 call the guard; 0 do not\"",
               "    for f in \"${all[@]}\"; do if [[ \" ${ex[*]-} \" != *\" ${f} \"* && \"${f}\" == \"${STUB_FLAG:-none}\" ]]; then echo \"  NO GUARD: ${f} (stub)\"; return 1; fi; done; return 0; fi",
               "  printf 'R_LIBS=[%s] %s\\n' \"${APPTAINERENV_R_LIBS-unset}\" \"$*\" >> \"${KN_DIR}/rscript_calls.txt\"; return \"${STUB_R_EXIT:-0}\"",
               "}"), file.path(d, "hpc", "env.sh"))
  writeLines(c("#!/bin/bash", "printf '%s\\n' \"$*\" > \"$(dirname \"$0\")/../static_args.txt\"", "[[ -f \"$(dirname \"$0\")/../static_fail\" ]] && exit 1", "exit 0"), file.path(d, "scripts", "kn_static_check.sh"))
  writeLines(c("# stub", ".KSG_CHECK_SKIP <- c(\"kn_split_guard.R\", \"kn_split_guard_check.R\", \"test_kn_split_guard.R\")"), file.path(d, "R", "kn_split_guard_check.R"))
  writeLines("# stub scorer", file.path(d, "R", "kn_l2d_m1_score_Ver6.R"))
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
d <- mk("ok"); r <- run(d, "l2d_m1_score_submit_Ver7.sh", good); cl <- calls(d)
ok(r$status == 0L && length(cl) == 2L, sprintf("pilot: exit 0 and exactly two sbatch calls (the job and its add-hours monitor); got status %d and %d call(s)", r$status, length(cl)))
job_path <- file.path(d, "hpc", "l2d_m1_score_job_Ver6.sh")
ok(length(cl) == 2L && grepl(paste0(job_path, "$"), cl[1L]), "the first call ends with the job script path (hpc/l2d_m1_score_job_Ver6.sh)")
ok(length(cl) == 2L && all(vapply(c("--qos=xxlarge", "--cpus-per-task=1", "--job-name=kn2_l2d_m1_score", "--time=06:00:00", "--mem=64G", "--parsable"), function(p) grepl(p, cl[1L], fixed = TRUE), NA)) &&
     grepl(paste0("--output=", d, "/log/L2d_m1/slurm/kn2_l2d_m1_score_%j.out"), cl[1L], fixed = TRUE) && grepl(paste0("--error=", d, "/log/L2d_m1/slurm/kn2_l2d_m1_score_%j.err"), cl[1L], fixed = TRUE),
   "the job call: qos xxlarge, one CPU, job name kn2_l2d_m1_score, the time and memory asked for, output and error under log/L2d_m1/slurm/")
ok(length(cl) == 2L && grepl(sprintf("--export=ALL,KN_SCORE_FITS=%s,KN_SCORE_STAGE=pilot,KN_SCORE_LABEL=%s ", fitsp, labp), cl[1L], fixed = TRUE), "the job call exports the fits table, the stage and the label")
ok(length(cl) == 2L && grepl("--qos=small", cl[2L], fixed = TRUE) && grepl("--time=3-00:00:00", cl[2L], fixed = TRUE) && grepl("--export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE", cl[2L], fixed = TRUE) &&
     grepl(paste0(file.path(d, "home", "submit_hourly_add_hours.sh"), " 7001 3$"), cl[2L]), "the second call is the add-hours monitor (qos small, 3 days) for the id the first call returned (7001), threshold 3")
ok(length(cl) == 2L && grepl("^EST=[1-9][0-9]* JOBS=no ", cl[1L]), "the estimate line existed (and jobs.tsv did not) when the job was submitted: the estimate comes first")
el <- est_lines(d); ok(length(el) == 1L && grepl("kn2_l2d_m1_score: 1 task, memory 64G, wall time limit 06:00:00, CPU hours at most 6 .*stage pilot, label l2d_m1p_20261218; test estimate", el[1L]), "the estimate line holds job name, tasks, memory, time, CPU hours, stage, label and the text")
jt <- readLines(file.path(d, "log", "L2d_m1", "jobs.tsv")); ok(length(jt) == 2L && grepl("^7001\t.*\tjob\tkn2_l2d_m1_score\thpc/l2d_m1_score_job_Ver6.sh\tstage pilot", jt[1L]) && grepl("^7002\t.*\tmonitor\tof 7001\ttime 3-00:00:00", jt[2L]), "jobs.tsv has the job line (7001) and the monitor line (7002 of 7001)")
sa <- readLines(file.path(d, "static_args.txt")); ok(length(sa) == 1L && grepl("R/kn_l2d_m1_score_Ver6.R", sa, fixed = TRUE) && grepl("hpc/l2d_m1_score_job_Ver6.sh", sa, fixed = TRUE) && grepl("hpc/l2d_m1_score_submit_Ver7.sh", sa, fixed = TRUE) && grepl("R/kn_l2d_rate_plugins_Ver2.R", sa, fixed = TRUE),
   "the static check was run on the job script, the submitter, the scorer and the plug-in file")
ok(length(list.files(file.path(d, "log", "L2d_m1", "submissions"))) == 1L && any(grepl("exit 0", readLines(list.files(file.path(d, "log", "L2d_m1", "submissions"), full.names = TRUE)))), "a submission file records both static checks")

dc <- mk("core"); rc <- run(dc, "l2d_m1_score_submit_Ver7.sh", c("--stage", "core", "--label", "l2d_m1c_20261220", "--fits", "results_hpc/l2d/l2d_m1c_20261220/tables/l2d_m1_fits.tsv", "--mem", "128G", "--time", "12:00:00", "--estimate", "x", "--sacct", "sacct.tsv")); ccl <- calls(dc)
ok(rc$status == 0L && length(ccl) == 2L && grepl("KN_SCORE_STAGE=core,KN_SCORE_LABEL=l2d_m1c_20261220,KN_SCORE_SACCT=sacct.tsv ", ccl[1L], fixed = TRUE) && grepl("--time=12:00:00", ccl[1L], fixed = TRUE), "core with a core label, 12:00:00 and --sacct: accepted, the sacct file is exported")
dt <- mk("timing"); rt <- run(dt, "l2d_m1_score_submit_Ver7.sh", sub("pilot", "timing", good)); ok(rt$status == 0L && length(calls(dt)) == 2L && grepl("KN_SCORE_STAGE=timing", calls(dt)[1L], fixed = TRUE), "timing goes with the pilot label (one round under the pilot label)")

cat("== 3. --dry-run submits nothing ==\n")
dd <- mk("dry"); rd <- run(dd, "l2d_m1_score_submit_Ver7.sh", c(good, "--dry-run"))
ok(rd$status == 0L && length(calls(dd)) == 0L && length(est_lines(dd)) == 0L && !file.exists(file.path(dd, "log", "L2d_m1", "jobs.tsv")) && grepl("dry run: nothing submitted", rd$out, fixed = TRUE), "--dry-run: exit 0, no sbatch call, no estimate line, no jobs.tsv, and it says so")

cat("== 4. the refusals hold: exit non-zero, no sbatch call, no estimate line ==\n")
refuse <- function(msg, argv, pattern, setup = NULL, ...) {
  dr <- mk(paste0("ref_", gsub("[^A-Za-z0-9]", "_", msg)), ...); if (!is.null(setup)) setup(dr); rr <- run(dr, "l2d_m1_score_submit_Ver7.sh", argv)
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
dscan <- mk("scan_few"); rs <- run(dscan, "l2d_m1_score_submit_Ver7.sh", good, extra = "STUB_SCAN_LESS=5")
ok(rs$status != 0L && length(calls(dscan)) == 0L && length(est_lines(dscan)) == 0L && grepl("scanned too few", rs$out, fixed = TRUE), "refused: the split-guard check scanned fewer R files than must be scanned")

cat("== 4b. Ver2 (Tao's exclusion, 2026-12-19): exactly R/kn_tables_lib.R and R/kn_tables_v4.R are left out of the split-guard scan ==\n")
two <- c("R/kn_tables_lib.R", "R/kn_tables_v4.R")
ga <- strsplit(readLines(file.path(d, "guard_args.txt")), " ", fixed = TRUE)[[1L]]
ex_pos <- which(ga == "--exclude"); ex_val <- ga[ex_pos + 1L]
ok(length(ex_pos) == 2L && identical(sort(ex_val), two), sprintf("the guard check got exactly two --exclude, with exactly %s (got: %s)", paste(two, collapse = " and "), paste(ex_val, collapse = ", ")))
ok(all(two %in% ga[-c(ex_pos, ex_pos + 1L)]) && length(ga[-c(ex_pos, ex_pos + 1L)]) == 13L, "both libraries still appear in the list of R files given to the guard check (13 R files in all); the exclusion is the option, not a shortened list")
sa2 <- readLines(file.path(d, "static_args.txt")); ok(all(vapply(two, function(p) grepl(p, sa2, fixed = TRUE), NA)) && !grepl("--exclude", sa2, fixed = TRUE), "the path check (kn_static_check.sh) scans both libraries and is given no --exclude")
sl <- readLines(list.files(file.path(d, "log", "L2d_m1", "submissions"), full.names = TRUE)); ok(any(grepl("## scanned 10 R file(s); 10 must be scanned", sl, fixed = TRUE)), "the count that must be scanned is 10: 13 R files, minus 1 skipped by the checker's own list, minus exactly 2 excluded")
src <- rl(sub_sh); ok(sum(grepl("--exclude \"", src, fixed = TRUE) & !grepl("^\\s*#", src)) == 1L && any(grepl("^excl=\\(R/kn_tables_lib.R R/kn_tables_v4.R\\);", src)) && any(grepl("n_skip - ${#excl[@]} ))", src, fixed = TRUE)), "in the script the exclusion is one line of exactly those two paths, and the expected count is lowered by the length of that list")
ok(any(grepl("Tao", src) & grepl("2026-12-19", src)), "the script names Tao's decision and the date as the reason")
dfl <- mk("flag_other"); rfl <- run(dfl, "l2d_m1_score_submit_Ver7.sh", good, extra = "STUB_FLAG=R/kn_measures.R")
ok(rfl$status != 0L && length(calls(dfl)) == 0L && length(est_lines(dfl)) == 0L && grepl("static check failed", rfl$out, fixed = TRUE) && grepl("NO GUARD: R/kn_measures.R", rfl$out, fixed = TRUE), "any other file the guard check flags (stub flags R/kn_measures.R) still refuses: no sbatch, no estimate line")
dfx <- mk("flag_excluded"); rfx <- run(dfx, "l2d_m1_score_submit_Ver7.sh", good, extra = "STUB_FLAG=R/kn_tables_lib.R"); ok(rfx$status == 0L && length(calls(dfx)) == 2L, "(control) the stub flags an excluded file only if it is scanned: it is not, and the submission goes through")
# the real checker on the real files
own_txt <- paste(src[grep("^own=\\(", src):(grep("^own=\\(", src) + 1L)], collapse = " "); own_r <- regmatches(own_txt, gregexpr("R/[A-Za-z0-9_]+\\.R", own_txt))[[1L]]
run_guard <- function(extra) { out <- suppressWarnings(system2("bash", c("-c", shQuote(sprintf("cd %s && Rscript R/kn_split_guard_check.R %s %s", shQuote(study), paste(own_r, collapse = " "), extra))), stdout = TRUE, stderr = TRUE)); list(status = if (is.null(attr(out, "status"))) 0L else attr(out, "status"), out = paste(out, collapse = "\n")) }
g_no <- run_guard(""); g_ex <- run_guard(paste("--exclude", two, collapse = " "))
ok(length(own_r) == 13L && g_ex$status == 0L && grepl("scanned 10 R file(s)", g_ex$out, fixed = TRUE), sprintf("the REAL guard check on the 13 R files of the job, with the two exclusions: exit 0, scanned 10 (%s)", sub("\n.*", "", g_ex$out)))
ok(g_no$status == 1L && grepl("NO GUARD: R/kn_tables_lib.R", g_no$out, fixed = TRUE) && grepl("NO GUARD: R/kn_tables_v4.R", g_no$out, fixed = TRUE) && !grepl("NO GUARD: R/kn_(?!tables)", g_no$out, perl = TRUE), "(control) without the exclusions the real check exits 1 and names exactly those two files")

cat("== 4c. Ver3 (L2D-M1 score fix1): the job script sets R_LIBS to lib_l2d_rate exactly ==\n")
jsrc <- rl(job_sh); code <- jsrc[!grepl("^\\s*#", jsrc)]
ok(sum(grepl("APPTAINERENV_R_LIBS=", code, fixed = TRUE)) == 1L && any(grepl("^APPTAINERENV_R_LIBS=\"\\$\\{KN_DIR\\}/lib_l2d_rate\" kn_rscript R/kn_l2d_m1_score_Ver6.R ", code)), "in the job script exactly one line sets APPTAINERENV_R_LIBS, to \"${KN_DIR}/lib_l2d_rate\", for the scorer's kn_rscript")
ok(!any(grepl("lib_l2d_rate_base|lib_l2d_engine|APPTAINERENV_R_LIBS=\"\"", code)), "no other library and no empty R_LIBS in the code of the job script")
ok(any(grepl("L2D-M1 score fix1", jsrc, fixed = TRUE)) && any(grepl("L2D-M1 score fix3", rl(sub_sh), fixed = TRUE)), "the job script keeps its `L2D-M1 score fix1` marks and the Ver4 submitter names `L2D-M1 score fix3`")
dnl <- mk("job_nolib"); unlink(file.path(dnl, "lib_l2d_rate"), recursive = TRUE)
rnl <- run(dnl, "l2d_m1_score_job_Ver6.sh", character(0), extra = c(paste0("KN_SCORE_FITS=", fitsp), "KN_SCORE_STAGE=pilot", paste0("KN_SCORE_LABEL=", labp)))
ok(rnl$status != 0L && !file.exists(file.path(dnl, "rscript_calls.txt")) && grepl("lib_l2d_rate/karst is missing", rnl$out, fixed = TRUE), "the job refuses before R starts when the rate library is missing")
v5s <- readLines(file.path(study, "hpc", "l2d_m1_score_submit_Ver5.sh")); v6s <- readLines(file.path(study, "hpc", "l2d_m1_score_submit_Ver7.sh")); keep <- function(x) x[grepl("^excl=|--exclude|n_skip|skip_list|r_paths|re_path=", x) & !grepl("^\\s*#", x)]
ok(length(keep(v6s)) >= 6L && identical(keep(v6s), keep(v5s)), "Tao's exclusions and the split-guard bookkeeping (excl=, --exclude, n_skip, skip_list, r_paths) are the Ver5 submitter's lines, unchanged")
ok(identical(sub("R/kn_l2d_m1_score_Ver6.R", "R/kn_l2d_m1_score_Ver4.R", sub("hpc/l2d_m1_score_job_Ver6.sh hpc/l2d_m1_score_submit_Ver7.sh", "hpc/l2d_m1_score_job_Ver4.sh hpc/l2d_m1_score_submit_Ver5.sh", paste(v6s[grep("^own=\\(", v6s) + 0:1], collapse = " "), fixed = TRUE), fixed = TRUE), paste(v5s[grep("^own=\\(", v5s) + 0:1], collapse = " ")), "the list of files the job runs is Ver5's with the scorer, the job script and the submitter renamed, nothing added or dropped")

cat("== 5. the monitor failing after the job: exit 3, the job is recorded, the warning names the command ==\n")
df <- mk("mon_fail"); invisible(file.create(file.path(df, "bin", "fail_second"))); rf <- run(df, "l2d_m1_score_submit_Ver7.sh", good)
ok(rf$status == 3L && length(calls(df)) == 2L && grepl("NOT submitted", rf$out, fixed = TRUE) && grepl("--export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE", rf$out, fixed = TRUE) &&
     any(grepl("monitor FAILED", readLines(file.path(df, "log", "L2d_m1", "jobs.tsv")))), "monitor sbatch fails: exit 3, jobs.tsv records the failure, the warning prints the command to run by hand")

cat("== 6. the job script: the scorer's arguments and exit status ==\n")
dj <- mk("job"); rj <- run(dj, "l2d_m1_score_job_Ver6.sh", character(0), extra = c(paste0("KN_SCORE_FITS=", fitsp), "KN_SCORE_STAGE=pilot", paste0("KN_SCORE_LABEL=", labp)))
rc1 <- file.path(dj, "rscript_calls.txt"); cj <- if (file.exists(rc1)) readLines(rc1) else character(0)
ok(rj$status == 0L && length(cj) == 1L && grepl(sprintf("^R_LIBS=\\[%s/lib_l2d_rate\\] R/kn_l2d_m1_score_Ver6.R --fits %s --stage pilot --label %s --out results_hpc/l2d/%s/score_pilot$", dj, fitsp, labp, labp), cj[1L]), "the job runs the scorer once with --fits, --stage, --label and --out under the label's results folder, with R_LIBS exactly the study folder's lib_l2d_rate")
ok(dir.exists(file.path(dj, "results_hpc", "l2d", labp, "score_pilot")) && any(grepl("exit 0", readLines(file.path(dj, "log", "L2D_hpc_actual.md")))) && any(grepl("RECORD at start", readLines(file.path(dj, "log", "L2D_hpc_estimates.md")))), "the output folder exists; the start record and the actual line (exit 0) are written")
dj2 <- mk("job_fail"); rj2 <- run(dj2, "l2d_m1_score_job_Ver6.sh", character(0), extra = c(paste0("KN_SCORE_FITS=", fitsp), "KN_SCORE_STAGE=timing", paste0("KN_SCORE_LABEL=", labp), "KN_SCORE_SACCT=sacct.tsv", "STUB_R_EXIT=7"))
cj2 <- readLines(file.path(dj2, "rscript_calls.txt")); ok(rj2$status == 7L && grepl("--stage timing", cj2, fixed = TRUE) && grepl("--sacct sacct.tsv$", cj2) && any(grepl("exit 7", readLines(file.path(dj2, "log", "L2D_hpc_actual.md")))), "the job exits with the scorer's status (7), passes --sacct, and records the exit in the actual line")
for (bad in list(c("KN_SCORE_STAGE=core", "stage core needs"), c("KN_SCORE_STAGE=all", "refused: stage"), c(paste0("KN_SCORE_FITS=/", fitsp), "must be a relative path"))) {
  db <- mk(paste0("job_bad_", gsub("[^A-Za-z0-9]", "_", bad[1L]))); ex <- c(paste0("KN_SCORE_FITS=", fitsp), "KN_SCORE_STAGE=pilot", paste0("KN_SCORE_LABEL=", labp)); ex[startsWith(ex, sub("=.*", "=", bad[1L]))] <- bad[1L]
  rb <- run(db, "l2d_m1_score_job_Ver6.sh", character(0), extra = ex); ok(rb$status != 0L && !file.exists(file.path(db, "rscript_calls.txt")) && grepl(bad[2L], rb$out, fixed = TRUE), sprintf("the job refuses %s and runs no R", bad[1L]))
}

cat("== 8. L2D-M1 S1: --also-label, --interval, --out-tag ==\n")
labc <- "l2d_m1c_20261220"; fitsc <- sprintf("results_hpc/l2d/%s/tables/l2d_m1_fits.tsv", labc)
goodc <- c("--stage", "core", "--label", labc, "--fits", fitsc, "--mem", "128G", "--time", "12:00:00", "--estimate", "core estimate")
d8 <- mk("also"); r8 <- run(d8, "l2d_m1_score_submit_Ver7.sh", c(goodc, "--also-label", labp)); c8 <- calls(d8)
ok(r8$status == 0L && length(c8) == 2L && grepl(sprintf("--export=ALL,KN_SCORE_FITS=%s,KN_SCORE_STAGE=core,KN_SCORE_LABEL=%s,KN_SCORE_ALSO_LABEL=%s ", fitsc, labc, labp), c8[1L], fixed = TRUE), "core with --also-label (the pilot label): accepted, the job call exports KN_SCORE_ALSO_LABEL")
ok(grepl("also-label l2d_m1p_20261218", est_lines(d8)[1L], fixed = TRUE), "the estimate line names the also-label")
d8b <- mk("opts"); r8b <- run(d8b, "l2d_m1_score_submit_Ver7.sh", c(good, "--interval", "exact", "--out-tag", "v5exact")); c8b <- calls(d8b)
ok(r8b$status == 0L && grepl("KN_SCORE_INTERVAL=exact,KN_SCORE_OUT_TAG=v5exact ", c8b[1L], fixed = TRUE) && !grepl("KN_SCORE_ALSO_LABEL", c8b[1L], fixed = TRUE), "pilot with --interval exact and --out-tag v5exact: both exported, no also-label")
ok(grepl("interval exact, out-tag v5exact", est_lines(d8b)[1L], fixed = TRUE) && grepl("--also-label none --interval exact --out-tag v5exact", paste(readLines(list.files(file.path(d8b, "log", "L2d_m1", "submissions"), full.names = TRUE)), collapse = "\n"), fixed = TRUE), "the estimate line and the submission file record the options")
dd8b <- mk("dryopts2"); rd8b <- run(dd8b, "l2d_m1_score_submit_Ver7.sh", c(goodc, "--also-label", labp, "--interval", "exact", "--out-tag", "t1", "--dry-run"))
ok(rd8b$status == 0L && length(calls(dd8b)) == 0L && grepl(sprintf("KN_SCORE_LABEL=%s,KN_SCORE_ALSO_LABEL=%s,KN_SCORE_INTERVAL=exact,KN_SCORE_OUT_TAG=t1", labc, labp), rd8b$out, fixed = TRUE), "--dry-run prints the sbatch export with the three options and calls nothing")
sw2 <- function(v, from, to) { v[v == from] <- to; v }
refuse2 <- function(msg, argv, pattern, setup = NULL) { dr <- mk(paste0("r8_", gsub("[^A-Za-z0-9]", "_", msg))); if (!is.null(setup)) setup(dr); rr <- run(dr, "l2d_m1_score_submit_Ver7.sh", argv)
  ok(rr$status != 0L && length(calls(dr)) == 0L && length(est_lines(dr)) == 0L && grepl(pattern, rr$out), sprintf("refused: %s (status %d)", msg, rr$status)) }
refuse2("an also-label that is a core label", c(goodc, "--also-label", labc), "pilot label")
refuse2("an also-label of another form", c(goodc, "--also-label", "l2d_s4_20261219"), "pilot label")
refuse2("an also-label equal to the label", c(good, "--also-label", labp), "must differ")
refuse2("an also-label whose folder is missing", c(goodc, "--also-label", "l2d_m1p_20261230"), "is missing")
refuse2("an unknown interval rule", c(good, "--interval", "mc"), "auto, bootstrap or exact")
refuse2("an out-tag with a slash", c(good, "--out-tag", "a/b"), "out-tag")
refuse2("an out-tag with .. and a space", c(good, "--out-tag", "a b"), "out-tag")
refuse2("an out-tag whose output folder exists", c(good, "--out-tag", "old"), "exists", setup = function(dr) dir.create(file.path(dr, "results_hpc", "l2d", labp, "score_pilot_old"), recursive = TRUE))
refuse2("--also-label without a value", c(good, "--also-label"), "usage")
# the job script
jenv <- function(...) c(paste0("KN_SCORE_FITS=", fitsc), "KN_SCORE_STAGE=core", paste0("KN_SCORE_LABEL=", labc), ...)
dj8 <- mk("job_also"); rj8 <- run(dj8, "l2d_m1_score_job_Ver6.sh", character(0), extra = jenv("KN_SCORE_ALSO_LABEL=l2d_m1p_20261218", "KN_SCORE_INTERVAL=exact", "KN_SCORE_OUT_TAG=chk"))
cj8 <- readLines(file.path(dj8, "rscript_calls.txt"))
ok(rj8$status == 0L && length(cj8) == 1L && grepl(sprintf("R/kn_l2d_m1_score_Ver6.R --fits %s --stage core --label %s --out results_hpc/l2d/%s/score_core_chk --also-label l2d_m1p_20261218 --interval exact$", fitsc, labc, labc), cj8[1L]), "the job passes --also-label and --interval to the scorer and writes under score_core_chk")
ok(dir.exists(file.path(dj8, "results_hpc", "l2d", labc, "score_core_chk")) && any(grepl("second label l2d_m1p_20261218", readLines(file.path(dj8, "log", "L2D_hpc_estimates.md")), fixed = TRUE)), "the tagged output folder is made and the start record names the second label")
dj8b <- mk("job_plain"); rj8b <- run(dj8b, "l2d_m1_score_job_Ver6.sh", character(0), extra = jenv()); cj8b <- readLines(file.path(dj8b, "rscript_calls.txt"))
ok(rj8b$status == 0L && !grepl("--also-label|--interval", cj8b[1L]) && grepl(sprintf("--out results_hpc/l2d/%s/score_core$", labc), cj8b[1L]), "without the options the scorer's arguments are Ver4's (no --also-label, no --interval, the default output folder)")
jref <- function(msg, ex, pattern, setup = NULL) { dj <- mk(paste0("j8_", gsub("[^A-Za-z0-9]", "_", msg))); if (!is.null(setup)) setup(dj); rj <- run(dj, "l2d_m1_score_job_Ver6.sh", character(0), extra = jenv(ex))
  ok(rj$status != 0L && !file.exists(file.path(dj, "rscript_calls.txt")) && grepl(pattern, rj$out), sprintf("the job refuses %s and runs no R", msg)) }
jref("a core also-label", "KN_SCORE_ALSO_LABEL=l2d_m1c_20261220", "pilot label")
jref("an also-label of another form", "KN_SCORE_ALSO_LABEL=l2d_s4_20261219", "pilot label")
jref("an also-label with a missing folder", "KN_SCORE_ALSO_LABEL=l2d_m1p_20261230", "is missing")
jref("an unknown interval", "KN_SCORE_INTERVAL=mc", "auto, bootstrap or exact")
jref("an out-tag with a slash", "KN_SCORE_OUT_TAG=a/b", "KN_SCORE_OUT_TAG")
jref("an existing tagged output folder", "KN_SCORE_OUT_TAG=old", "no run overwrites", setup = function(dj) dir.create(file.path(dj, "results_hpc", "l2d", labc, "score_core_old"), recursive = TRUE))
dj8c <- mk("job_pil"); rj8c <- run(dj8c, "l2d_m1_score_job_Ver6.sh", character(0), extra = c(paste0("KN_SCORE_FITS=", fitsp), "KN_SCORE_STAGE=pilot", paste0("KN_SCORE_LABEL=", labp), paste0("KN_SCORE_ALSO_LABEL=", labp)))
ok(rj8c$status != 0L && grepl("must differ", rj8c$out, fixed = TRUE) && !file.exists(file.path(dj8c, "rscript_calls.txt")), "the job refuses an also-label equal to the label")

cat("== 9. L2D-M1 S4_fix: S1-a (no overwrite, a non-default interval needs a tag) and S1-b (core takes no bootstrap) ==\n")
exist_dir <- function(dr, lab, sub) dir.create(file.path(dr, "results_hpc", "l2d", lab, sub), recursive = TRUE)
# S1-a, submitter
refuse2("pilot with --interval exact and no --out-tag (S1-a)", c(good, "--interval", "exact"), "needs --out-tag")
refuse2("pilot with --interval exact, no tag, score_pilot exists (S1-a)", c(good, "--interval", "exact"), "needs --out-tag|exists", setup = function(dr) exist_dir(dr, labp, "score_pilot"))
refuse2("the default pilot output folder exists, no options (S1-a)", good, "exists", setup = function(dr) exist_dir(dr, labp, "score_pilot"))
refuse2("the default core output folder exists, no options (S1-a)", goodc, "exists", setup = function(dr) exist_dir(dr, labc, "score_core"))
refuse2("a timing run whose default folder exists (S1-a)", sub("pilot", "timing", good), "exists", setup = function(dr) exist_dir(dr, labp, "score_timing"))
refuse2("core with --interval bootstrap and no tag (S1-b)", c(goodc, "--interval", "bootstrap"), "stage core does not take")
refuse2("core with --interval bootstrap and a tag (S1-b)", c(goodc, "--interval", "bootstrap", "--out-tag", "t9"), "stage core does not take")
refuse2("core with --interval bootstrap, --dry-run (S1-b)", c(goodc, "--interval", "bootstrap", "--out-tag", "t9", "--dry-run"), "stage core does not take")
refuse2("core with --interval bootstrap and an also-label (S1-b)", c(goodc, "--also-label", labp, "--interval", "bootstrap", "--out-tag", "t9"), "stage core does not take")
# controls: what stays allowed
dok1 <- mk("s4_ctl1"); rok1 <- run(dok1, "l2d_m1_score_submit_Ver7.sh", c(good, "--interval", "bootstrap")); ok(rok1$status == 0L && length(calls(dok1)) == 2L, "(control) pilot with --interval bootstrap (its own default) and no tag is accepted when score_pilot does not exist")
dok2 <- mk("s4_ctl2"); rok2 <- run(dok2, "l2d_m1_score_submit_Ver7.sh", c(goodc, "--interval", "exact")); ok(rok2$status == 0L && length(calls(dok2)) == 2L, "(control) core with --interval exact (its own default) and no tag is accepted")
dok3 <- mk("s4_ctl3"); rok3 <- run(dok3, "l2d_m1_score_submit_Ver7.sh", c(goodc, "--interval", "auto")); ok(rok3$status == 0L && length(calls(dok3)) == 2L, "(control) --interval auto without a tag is accepted")
dok4 <- mk("s4_ctl4", ); exist_dir(dok4, labp, "score_pilot"); rok4 <- run(dok4, "l2d_m1_score_submit_Ver7.sh", c(good, "--interval", "exact", "--out-tag", "rep1")); ok(rok4$status == 0L && length(calls(dok4)) == 2L, "(control) pilot with --interval exact and a new tag is accepted although score_pilot exists; score_pilot is untouched")
ok(length(list.files(file.path(dok4, "results_hpc", "l2d", labp, "score_pilot"))) == 0L, "score_pilot is left as it was (the submitter writes no output folder)")
# S1-a and S1-b, job script (the scorer is not reached)
jenvp <- function(...) c(paste0("KN_SCORE_FITS=", fitsp), "KN_SCORE_STAGE=pilot", paste0("KN_SCORE_LABEL=", labp), ...)
jref2 <- function(msg, ev, pattern, setup = NULL) { dj <- mk(paste0("j9_", gsub("[^A-Za-z0-9]", "_", msg))); if (!is.null(setup)) setup(dj); rj <- run(dj, "l2d_m1_score_job_Ver6.sh", character(0), extra = ev)
  ok(rj$status != 0L && !file.exists(file.path(dj, "rscript_calls.txt")) && grepl(pattern, rj$out), sprintf("the job refuses %s and runs no R", msg)); invisible(dj) }
jref2("a pilot interval exact without a tag (S1-a)", jenvp("KN_SCORE_INTERVAL=exact"), "needs KN_SCORE_OUT_TAG")
jref2("the default pilot output folder when it exists (S1-a)", jenvp(), "no run overwrites", setup = function(dj) exist_dir(dj, labp, "score_pilot"))
jref2("a pilot interval exact without a tag when score_pilot exists (S1-a)", jenvp("KN_SCORE_INTERVAL=exact"), "needs KN_SCORE_OUT_TAG|no run overwrites", setup = function(dj) exist_dir(dj, labp, "score_pilot"))
jref2("a core with interval bootstrap and no tag (S1-b)", jenv("KN_SCORE_INTERVAL=bootstrap"), "stage core does not take")
jref2("a core with interval bootstrap and a tag (S1-b)", jenv("KN_SCORE_INTERVAL=bootstrap", "KN_SCORE_OUT_TAG=t9"), "stage core does not take")
djc <- mk("j9_ctl"); rjc <- run(djc, "l2d_m1_score_job_Ver6.sh", character(0), extra = jenvp("KN_SCORE_INTERVAL=exact", "KN_SCORE_OUT_TAG=rep1")); ok(rjc$status == 0L && file.exists(file.path(djc, "rscript_calls.txt")), "(control) the job runs a pilot with interval exact and a tag")
djd <- mk("j9_ctl2"); rjd <- run(djd, "l2d_m1_score_job_Ver6.sh", character(0), extra = jenv("KN_SCORE_INTERVAL=exact")); ok(rjd$status == 0L && file.exists(file.path(djd, "rscript_calls.txt")), "(control) the job runs a core with its own default interval and no tag")
ok(sum(grepl("L2D-M1 S4_fix", rl("hpc/l2d_m1_score_submit_Ver7.sh"), fixed = TRUE)) >= 3L && sum(grepl("L2D-M1 S4_fix", rl("hpc/l2d_m1_score_job_Ver6.sh"), fixed = TRUE)) >= 3L, "the changed places are marked (# L2D-M1 S4_fix)")

cat(sprintf("\n%d passed, %d failed\n", n_ok, fails))
quit(status = if (fails) 1L else 0L)
