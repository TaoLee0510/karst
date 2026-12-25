# Test of R/kn_l2d_cpl_gate_old_Ver2.R (fix round of step C.3): the old-path gate reads a stored population in the layout that stage M1's population task
# Ver2 of R/tests/test_kn_l2d_cpl_gate_Ver2.R (which is unchanged), fix round L2D_C.6afix of audit L2D_C.6a (changed lines carry `L2D_C.6afix`): the build script Ver2, nothing else.   # L2D_C.6afix
# really writes (R/kn_l2d_m1_population_task_Ver2.R), through the split guard.
#
#   Rscript R/tests/test_kn_l2d_cpl_gate_Ver3.R [--reuse DIR]      (DIR: code_old, lib_old, code_new, lib_new of an earlier run; else built in a temp folder)   # L2D_C.6afix
#
# Synthetic numbers and calibration seeds only. The populations here are made by the unpatched library in a separate process, with the fields, names and the
# run record of the real task's result; the real design tables are read only by the guard itself when the gate script starts it (nothing printed).
# Run it under the line's Mac R lock. Exit status 0 only if every check passes.
args <- commandArgs(FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args[grep("^--file=", args)])))
study <- normalizePath(file.path(here, "..", ".."))
Sys.setenv(KN_STUDY = study)
tmp_root <- normalizePath(tempdir())
targs <- commandArgs(trailingOnly = TRUE)
reuse <- if (length(targs) >= 2L && targs[1L] == "--reuse") normalizePath(targs[2L]) else Sys.getenv("KN_CPL_TEST_DIR", "")
rscript <- file.path(R.home("bin"), "Rscript")
sub_env <- c(paste0("KN_STUDY=", study), paste0("KN_ALLOW=", tmp_root))
fails <- 0L
ok <- function(cond, msg) { cat(if (isTRUE(cond)) "PASS " else "FAIL ", msg, "\n", sep = ""); if (!isTRUE(cond)) fails <<- fails + 1L }

tdir <- if (nzchar(reuse) && dir.exists(file.path(reuse, "lib_new"))) reuse else file.path(tmp_root, "cpl_gate_build")
code_old <- file.path(tdir, "code_old"); lib_old <- file.path(tdir, "lib_old"); code_new <- file.path(tdir, "code_new"); lib_new <- file.path(tdir, "lib_new")
if (!dir.exists(lib_new)) {
  dir.create(tdir, recursive = TRUE, showWarnings = FALSE)
  s1 <- system2(rscript, c(shQuote(file.path(study, "R", "kn_l2d_cpl_build_Ver2.R")), "--reference", shQuote(code_old), shQuote(lib_old)), env = sub_env, stdout = FALSE, stderr = FALSE)   # L2D_C.6afix
  s2 <- system2(rscript, c(shQuote(file.path(study, "R", "kn_l2d_cpl_build_Ver2.R")), shQuote(code_new), shQuote(lib_new)), env = sub_env, stdout = FALSE, stderr = FALSE)   # L2D_C.6afix
  ok(identical(s1, 0L) && identical(s2, 0L), "both libraries build")
}

source(file.path(study, "R", "kn_split_guard.R")); kn_split_guard_start()   # the test reads its own synthetic files only; the guard is installed all the same (rule 1)
gd <- file.path(tmp_root, "gate_v2"); unlink(gd, recursive = TRUE); dir.create(gd)
# ---- stored populations in the real layout, made by the unpatched library in a separate process -------------------------------------------------------
mk <- file.path(gd, "make_pops.R")
writeLines(c(
  'a <- commandArgs(TRUE); study <- Sys.getenv("KN_STUDY"); source(file.path(study, "landscape", "code", "kn_launch.R"))',
  'Sys.setenv(ROUND_HOME = a[1], RVSIM_LIB = a[2]); source(file.path(a[1], "sim", "sim_api.R")); source(file.path(a[1], "sim", "landscape", "kn_landscape.R")); rv_load_simulators()',
  'root <- a[3]',
  'ls <- kn_landscape(kn_spec_mixture(J = 3, gate = "softmax", patch = 4, boundary = "gradual", amplitudes = TRUE, eta = 0.5, scale = 1), 160001L)',
  'founder <- stats::setNames(5e4, paste(rep(2L, 22), collapse = "."))   # the founder of the real task: 5e4 diploid cells; a short run (2 days) keeps the test quick',
  'days <- c(0.5, 1, 1.5, 2)',
  'w <- 1 + 0.2 * sin(1:22); beta <- 5e-5; beta_chr <- beta * w / mean(w)       # a rule: 22 rates with the mean beta',
  'for (g in c("abm_karst", "abm_alfak")) {',
  '  use_chr <- g == "abm_alfak"',
  '  run <- if (use_chr) rv_sim_run(g, ls, founder, beta = beta, seed = 11L, record_days = days, passages_until = 0, end_day = max(days), beta_chr = beta_chr)',
  '         else rv_sim_run(g, ls, founder, beta = beta, seed = 11L, record_days = days, passages_until = 0, end_day = max(days))',
  '  pid <- paste0("calib_", g, "__calib_land__lit2")',
  '  row <- data.frame(task = 1L, population_id = pid, generator = g, landscape_id = "calib_land", condition_id = "MG-J3-P4-g", base_seed = 160001L, rate_id = "lit2", beta = beta,',
  '                    pop_seed = 11L, split = "development", end_day = max(days), days_id = "calib_days", stringsAsFactors = FALSE)',
  '  res <- list(row = row, landscape = ls, snapshots = run$snapshots, timeline = data.frame(day = days), first_invalid_day = NA_real_, passages = run$passages,',
  '              missing_days = run$missing_days, digests = data.frame(day = days), record_days = days, settings = run$settings, seconds = 1, rvsim_lib = basename(a[2]),',
  '              rule_id = if (use_chr) "calib_rule" else NA_character_, rate_w = if (use_chr) w else NULL, beta_chr = if (use_chr) beta_chr else NULL)',
  '  dir.create(file.path(root, g), recursive = TRUE, showWarnings = FALSE)',
  '  saveRDS(res, file.path(root, g, paste0(pid, ".rds"))); writeLines("item\tvalue\nstatus\tcomplete", file.path(root, g, paste0(pid, ".rds.run.tsv")))',
  '}'), mk)
st <- system2(rscript, c(shQuote(mk), shQuote(code_old), shQuote(lib_old), shQuote(file.path(gd, "pops"))), env = sub_env, stdout = TRUE, stderr = TRUE)
if (!file.exists(file.path(gd, "pops", "abm_alfak", "calib_abm_alfak__calib_land__lit2.rds"))) cat(utils::tail(st, 8L), sep = "\n")
pf <- c(abm_karst = file.path(gd, "pops", "abm_karst", "calib_abm_karst__calib_land__lit2.rds"), abm_alfak = file.path(gd, "pops", "abm_alfak", "calib_abm_alfak__calib_land__lit2.rds"))
ok(all(file.exists(pf)) && all(file.exists(paste0(pf, ".run.tsv"))), "two stored populations in the real layout (row, landscape, snapshots, record_days, settings, rvsim_lib, run record) were made with the unpatched library")
tab <- data.frame(check = c("population", "population", "landscape", "landscape"), task_id = c("P_karst", "P_alfak", "L_karst", "L_alfak"), condition_id = "MG-J3-P4-g",
                  landscape_id = "calib_land", split = "development", file = c(pf, pf), stringsAsFactors = FALSE)
tasks <- file.path(gd, "gate_tasks.tsv"); utils::write.table(tab, tasks, sep = "\t", quote = FALSE, row.names = FALSE)
gate <- file.path(study, "R", "kn_l2d_cpl_gate_old_Ver2.R")
run_gate <- function(a) { o <- suppressWarnings(system2(rscript, c(shQuote(gate), a), env = sub_env, stdout = TRUE, stderr = TRUE)); list(status = if (is.null(attr(o, "status"))) 0L else attr(o, "status"), out = o) }
out <- file.path(gd, "out")
r1 <- run_gate(c("--mode", "values", "--side", "old", "--home", shQuote(code_old), "--lib", shQuote(lib_old), "--tasks", shQuote(tasks), "--out", shQuote(out)))
r2 <- run_gate(c("--mode", "values", "--side", "new", "--home", shQuote(code_new), "--lib", shQuote(lib_new), "--tasks", shQuote(tasks), "--out", shQuote(out)))
r3 <- run_gate(c("--mode", "population", "--home", shQuote(code_new), "--lib", shQuote(lib_new), "--tasks", shQuote(tasks), "--out", shQuote(out)))
ok(r1$status == 0L && r2$status == 0L && r3$status == 0L, "the gate reads populations in the real layout through the guard (values old, values new, population)")
r4 <- run_gate(c("--mode", "compare", "--out", shQuote(out), "--verdict", shQuote(file.path(out, "verdict.txt"))))
res <- readRDS(file.path(out, "population_new.rds")); tf <- utils::read.delim(file.path(out, "task_files_population.tsv"), stringsAsFactors = FALSE)
ok(r4$status == 0L && identical(readLines(file.path(out, "verdict.txt"), n = 1L), "PASS"), "the verdict is PASS: both stored populations are reproduced identically by the patched library")
ok(all(vapply(res, function(r) r$layout, "") == "m1_population_task") && all(tf$layout == "m1_population_task") && all(tf$stored_rvsim_lib == basename(lib_old)), "the layout is recognised as stage M1's and the stored library name is recorded")
ok(isTRUE(res$P_alfak$identical) && isTRUE(res$P_karst$identical) && res$P_karst$n_days == 4L, "the days are the stored record days; the simulator is the row's generator; beta_chr (a rule) is passed on")
vt <- readLines(file.path(out, "verdict.txt"))
ok(any(grepl("stored object \\(population\\) P_alfak sha256", vt)) && any(grepl("stored object \\(new\\) L_karst sha256", vt)) && any(grepl("input \\(new\\) library sources.tsv", vt)), "the verdict file carries the hashes of the stored objects and of the inputs")
tl <- utils::read.delim(file.path(out, "old_path_gate.tsv")); ok(sum(tl$check == "landscape") == 4L && sum(tl$check == "parts") == 4L && all(tl$identical), "a population file serves as the stored landscape of the landscape check (its `landscape` field)")
# without the completed run record the population is refused
invisible(file.rename(paste0(pf[["abm_karst"]], ".run.tsv"), file.path(gd, "moved.run.tsv")))
r5 <- run_gate(c("--mode", "population", "--home", shQuote(code_new), "--lib", shQuote(lib_new), "--tasks", shQuote(tasks), "--out", shQuote(file.path(gd, "out_b"))))
ok(r5$status != 0L && any(grepl("no completed run record", r5$out)), "a stored population without its completed run record is refused")
invisible(file.rename(file.path(gd, "moved.run.tsv"), paste0(pf[["abm_karst"]], ".run.tsv")))
# a missing field stops the gate
o <- readRDS(pf[["abm_karst"]]); o$record_days <- NULL; bad <- file.path(gd, "pops", "abm_karst", "calib_bad__calib_land__lit2.rds"); saveRDS(o, bad); writeLines("x", paste0(bad, ".run.tsv"))
tb <- tab[tab$task_id == "P_karst", ]; tb$file <- bad; tb$task_id <- "P_bad"; tbf <- file.path(gd, "gate_tasks_bad.tsv"); utils::write.table(tb, tbf, sep = "\t", quote = FALSE, row.names = FALSE)
r6 <- run_gate(c("--mode", "population", "--home", shQuote(code_new), "--lib", shQuote(lib_new), "--tasks", shQuote(tbf), "--out", shQuote(file.path(gd, "out_c"))))
ok(r6$status != 0L && any(grepl("lacks: record_days", r6$out)), "a stored population that lacks a field of the real layout stops the gate and names it")
# a stored cell that differs fails the comparison
o <- readRDS(pf[["abm_alfak"]]); nm1 <- names(o$snapshots[[3L]])[1L]; o$snapshots[[3L]][[nm1]] <- o$snapshots[[3L]][[nm1]] + 1; saveRDS(o, pf[["abm_alfak"]])
r7 <- run_gate(c("--mode", "population", "--home", shQuote(code_new), "--lib", shQuote(lib_new), "--tasks", shQuote(tasks), "--out", shQuote(out)))
r8 <- run_gate(c("--mode", "compare", "--out", shQuote(out), "--verdict", shQuote(file.path(out, "verdict2.txt"))))
ok(r8$status == 1L && identical(readLines(file.path(out, "verdict2.txt"), n = 1L), "FAIL"), "a stored population that differs by one cell fails the gate")
# the older layout of the review round's trajectory object still reads
tr <- list(simulator = "abm_karst", landscape = readRDS(pf[["abm_karst"]])$landscape, snapshots = readRDS(pf[["abm_karst"]])$snapshots, settings = readRDS(pf[["abm_karst"]])$settings,
           initial = stats::setNames(5e4, paste(rep(2L, 22), collapse = ".")))
trf <- file.path(gd, "pops", "traj.rds"); saveRDS(tr, trf); writeLines("x", paste0(trf, ".run.tsv"))
tt <- tab[tab$task_id == "P_karst", ]; tt$file <- trf; tt$task_id <- "P_traj"; ttf <- file.path(gd, "gate_tasks_traj.tsv"); utils::write.table(tt, ttf, sep = "\t", quote = FALSE, row.names = FALSE)
r9 <- run_gate(c("--mode", "population", "--home", shQuote(code_new), "--lib", shQuote(lib_new), "--tasks", shQuote(ttf), "--out", shQuote(file.path(gd, "out_d"))))
ok(r9$status == 0L && identical(readRDS(file.path(gd, "out_d", "population_new.rds"))$P_traj$layout, "trajectory") && isTRUE(readRDS(file.path(gd, "out_d", "population_new.rds"))$P_traj$identical), "the older trajectory layout is still read (layout recorded as such)")
cat(sprintf("\n%d check(s) failed\n", fails))
quit(status = if (fails == 0L) 0L else 1L)
