# Tests of L2D-M1 S3 (step M1.16 of line L2d, brief L2D_M1.S3): R/kn_l2d_m1_gates_Ver4.R (gate 6b, gate 8b at r1, the core summary), hpc/l2d_m1_gates_job_Ver4.sh and hpc/l2d_m1_job_submit_Ver4.sh.
#   Rscript R/tests/test_kn_l2d_m1_gates_Ver4.R        (KN_L2D_S3_PARTS=1,2,3 selects parts; default all)
# Part 1 (this process, no simulator): what changed against Ver3 (13 removed lines, all named); the pilot's functions give the same answers; verdict file names; the cell selection of gate 6b for each of the three new cases (ABM-alfak, rate r1,
#   the event condition) on a constructed data-set table; the 8b-at-r1 seed keys, betas and judge on synthetic blocks; the core summary on constructed verdict files (the pilot's files are read, not rewritten).
# Part 2 (child R processes, one after the other; the simulators' own fitness function): gate 6 (old selection) and gate 6b end to end through kn_l2d_g_run_sim() on SYNTHETIC truth records and populations (a toy GRF landscape), with failing cases.
# Part 3 (bash, a fake `sbatch` on PATH): the job script and the submitter end to end in a scratch study folder with stubs.
# SYNTHETIC only: no population, data set, fit, truth object or design table of the study is read; the split guard is NOT started (tripwires); every file is written under tempdir() (part 2 passes it to the child); nothing under the study folder is written.
args <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args[grep("^--file=", args)])))
study <- normalizePath(file.path(here, "..", ".."))
dev <- file.path(study, "results_local", "l2d_m1_dev")
parts <- as.integer(strsplit(Sys.getenv("KN_L2D_S3_PARTS", "1,2,3"), ",", fixed = TRUE)[[1L]])
scratch <- file.path(tempdir(), "test_l2d_m1_gates_Ver4"); unlink(scratch, recursive = TRUE); dir.create(scratch, recursive = TRUE); scratch <- normalizePath(scratch)
fails <- 0L; n_ok <- 0L
ok <- function(cond, msg) { p <- isTRUE(cond); cat(if (p) "PASS " else "FAIL ", msg, "\n", sep = ""); if (p) n_ok <<- n_ok + 1L else fails <<- fails + 1L }
rl <- function(f) readLines(file.path(study, f), warn = FALSE)
suppressPackageStartupMessages(library(digest))
gates4 <- file.path(study, "R", "kn_l2d_m1_gates_Ver4.R"); gates3 <- file.path(study, "R", "kn_l2d_m1_gates_Ver3.R")

if (1L %in% parts) {
cat("== 1a. what changed against Ver3 ==\n")
v3 <- readLines(gates3, warn = FALSE); v4 <- readLines(gates4, warn = FALSE)
removed <- setdiff(v3, v4)
ok(length(removed) == 13L, sprintf("13 lines of Ver3 are not in Ver4 (got %d); every other line of Ver3 is kept as it was", length(removed)))
named <- c("kn_l2d_m1_gates_Ver3.R (L2D-M1 fix3", "hpc/l2d_m1_gates_job_Ver3.sh)", "Rscript R/kn_l2d_m1_gates_Ver3.R <command>", "version = \"L2d M1 gates Ver3", "kn_l2d_g8b_judge <- function(blocks) {",
           "share <- kn_l2d_g8b_sensitivity(lapply(maps, function(m) list(a = m$old, b = m$old12, x0 = m$x0)))", "b <- if (gen == \"abm_alfak\") 1 - truth$beta_own else 1", "usage: kn_l2d_m1_gates_Ver3.R <command> --table TABLE [--key value ...]; bad",
           "f <- c(\"R/kn_l2d_m1_gates_Ver3.R\"", "# Commands that need the simulators (gates 4, 5, 6)", "usage: kn_l2d_m1_gates_Ver3.R <command> --table TABLE [--key value ...]\"", "sim_cmds <- c(\"g4\", \"g5\", \"g6\")", "c(\"g7-engine\", \"g7-image\", \"g8a\", \"g8b-compute\")")
ok(all(vapply(removed, function(l) sum(vapply(named, function(n) grepl(n, l, fixed = TRUE), NA)) == 1L, NA)) && all(vapply(named, function(n) any(grepl(n, removed, fixed = TRUE)), NA)), "the 13 removed lines are exactly the names (Ver3 -> Ver4), the version string, the 8b judge's key argument and its call, the b form, the simulator command list and the alfakR load list")
ok(sum(grepl("L2D-M1 S3", v4, fixed = TRUE)) >= 20L && all(grepl("L2D-M1 S3", v4[grepl("Ver4", v4) & seq_along(v4) > 12L & !grepl("^#   g6b|^#   g8b|^#   core|^# kn_l2d|^# Earlier|^# \\(as", v4)], fixed = TRUE)), "the new and changed lines carry `# L2D-M1 S3`; every code line that names Ver4 is marked")
ok(file.exists(gates3) && identical(unname(tools::md5sum(gates3)), unname(tools::md5sum(file.path(study, "R", "kn_l2d_m1_gates_Ver3.R")))), "Ver3 is untouched (a new file was made, no existing file edited)")

e3 <- new.env(); e4 <- new.env()
Sys.setenv(KN_STUDY = study); source(file.path(study, "R", "kn_run2_lib.R"))
sys.source(gates3, e3, keep.source = FALSE); sys.source(gates4, e4, keep.source = FALSE)
ok(identical(e4$KL2DG$note_sha256, e3$KL2DG$note_sha256) && identical(e4$KL2DG$g8b, e3$KL2DG$g8b) && identical(e4$KL2DG$rates_g2, e3$KL2DG$rates_g2) && grepl("Ver4", e4$KL2DG$version), "the pilot's settings (note sha256, gate 8b, rates of gate 2) are the same; the version string says Ver4")
ok(identical(basename(e4$kn_l2d_g_verdict_path("6b", "x")), "l2d_m1_gate6b.txt") && identical(basename(e4$kn_l2d_g_verdict_path("8b_r1", "x")), "l2d_m1_gate8b_r1.txt") &&
     !basename(e4$kn_l2d_g_verdict_path("6b", "x")) %in% basename(e4$kn_l2d_g_verdict_path(c("6", "8b"), "x")) && !basename(e4$kn_l2d_g_verdict_path("8b_r1", "x")) %in% basename(e4$kn_l2d_g_verdict_path(c("6", "8b"), "x")),
   "the verdict files are l2d_m1_gate6b.txt and l2d_m1_gate8b_r1.txt: never the pilot's l2d_m1_gate6.txt or l2d_m1_gate8b.txt")
ok(identical(e4$KL2DG$core$summary_file, "l2d_m1c_gates_summary.tsv") && !identical(e4$KL2DG$core$summary_file, e4$KL2DG$core$pilot_summary_file), "the core's summary is its own file (l2d_m1c_gates_summary.tsv), not the pilot's l2d_m1_gates_summary.tsv")
ok(e4$kn_l2d_g6_b_form("abm_alfak", 5e-5) == 1 - 5e-5 && e4$kn_l2d_g6_b_form("abm_karst", 5e-5) == 1, "the b form (O-6, log/L2D_M1.S5.md): 1 - beta_own for ABM-alfak, 1 for ABM-Karst")

cat("== 1b. gate 6b: the selection, for each of the three new cases and for all ==\n")
mk_tab <- function(cells) do.call(rbind, lapply(seq_len(nrow(cells)), function(i) do.call(rbind, lapply(c("wuni", "wlin3", "wlen"), function(ru) data.frame(
  base_seed = 165201L, design_id = "T2-i2-d3", generator = cells$generator[i], condition_id = cells$condition_id[i], rate_id = cells$rate_id[i], rule_id = ru,
  dataset_id = sprintf("ds_%s_%s_%s_%s", cells$generator[i], cells$condition_id[i], cells$rate_id[i], ru), population_id = sprintf("pop_%s_%s_%s_%s", cells$generator[i], cells$condition_id[i], cells$rate_id[i], ru), stringsAsFactors = FALSE)))))
allc <- e4$kn_l2d_g6b_cells()
ok(nrow(allc) == 7L && !"abm_karst:G-w0p8:lit2" %in% allc$cell && all(c("abm_alfak:G-w0p8:r1", "abm_karst:MD-G0p8-chr-x1p3:r1", "abm_alfak:MD-G0p8-chr-x1p3:lit2") %in% allc$cell), "the default selection is the seven cells of the core except gate 6's own (abm_karst:G-w0p8:lit2)")
cov_all <- e4$kn_l2d_g6b_coverage(allc); ok(all(unlist(cov_all)), "the default selection covers ABM-alfak, rate r1 and the event condition")
tab_all <- mk_tab(allc); tab_all$split <- "development"                      # a split column is harmless: nothing reads it
cases <- list(alfak = "abm_alfak:G-w0p8:r1", rate_r1 = "abm_karst:G-w0p8:r1", event = "abm_karst:MD-G0p8-chr-x1p3:lit2", alfak_event_r1 = "abm_alfak:MD-G0p8-chr-x1p3:r1")
for (nm in names(cases)) {
  cl <- e4$kn_l2d_g6b_cells(cases[[nm]]); s <- e4$kn_l2d_g6b_select(tab_all, cl)
  ok(nrow(cl) == 1L && nrow(s$sel) == 3L && !length(s$fails) && identical(s$sel$rule_id, c("wuni", "wlin3", "wlen")) && all(s$sel$generator == cl$generator & s$sel$condition_id == cl$condition_id & s$sel$rate_id == cl$rate_id),
     sprintf("case %s (%s): three data-set rows, one per true rule (wuni, wlin3, wlen), all of the cell's generator, condition and rate", nm, cases[[nm]]))
}
cv <- list(e4$kn_l2d_g6b_coverage(e4$kn_l2d_g6b_cells(cases$alfak)), e4$kn_l2d_g6b_coverage(e4$kn_l2d_g6b_cells(cases$rate_r1)), e4$kn_l2d_g6b_coverage(e4$kn_l2d_g6b_cells(cases$event)))
ok(cv[[1L]]$abm_alfak && cv[[1L]]$r1 && !cv[[1L]]$event && !cv[[2L]]$abm_alfak && cv[[2L]]$r1 && !cv[[2L]]$event && !cv[[3L]]$abm_alfak && !cv[[3L]]$r1 && cv[[3L]]$event, "coverage by case: the alfak case covers ABM-alfak and r1, the rate case r1, the event case the event condition; no one case covers all three")
ok(all(unlist(e4$kn_l2d_g6b_coverage(e4$kn_l2d_g6b_cells(paste(cases[c("alfak", "rate_r1", "event")], collapse = ","))))), "the three cases together cover ABM-alfak, rate r1 and the event condition")
tab_few <- tab_all[!(tab_all$cell == "x"), ]; tab_few <- tab_all[!(tab_all$generator == "abm_alfak" & tab_all$condition_id == "MD-G0p8-chr-x1p3" & tab_all$rate_id == "r1" & tab_all$rule_id == "wlen"), ]
s <- e4$kn_l2d_g6b_select(tab_few, allc); ok(length(s$fails) == 1L && grepl("cell abm_alfak:MD-G0p8-chr-x1p3:r1: 2 data-set row", s$fails) && nrow(s$sel) == 18L, "a cell without its three rules is a failure naming the cell (not a skip): 2 rows instead of 3")
tab_other <- tab_all; tab_other$base_seed <- 165202L; s <- e4$kn_l2d_g6b_select(tab_other, allc); ok(length(s$fails) == 7L && nrow(s$sel) == 0L, "rows of another base seed are not selected (base seed 165201 only): all seven cells fail")
tab_dup <- rbind(tab_all, tab_all[1:3, ]); s <- e4$kn_l2d_g6b_select(tab_dup, allc); ok(length(s$fails) == 1L, "a duplicated rule row is a failure, not a silent pick")
er <- tryCatch(e4$kn_l2d_g6b_cells("abm_karst:G-w0p8:lit2"), error = function(e) conditionMessage(e)); ok(is.character(er) && grepl("not a cell of the core", er), "gate 6's own cell is refused as a 6b cell (gate 6 covers it)")
er <- tryCatch(e4$kn_l2d_g6b_cells("abm_x:G-w0p8:r1"), error = function(e) conditionMessage(e)); ok(is.character(er) && grepl("not a cell of the core", er), "an unknown cell is refused")
er <- tryCatch(e4$kn_l2d_g6b_select(tab_all[, setdiff(names(tab_all), "condition_id")], allc), error = function(e) conditionMessage(e)); ok(is.character(er) && grepl("lacks column", er), "a data-set table without a condition_id column stops")

cat("== 1c. gate 8b at r1: seed keys, betas, the judge ==\n")
ok(!identical(e4$kn_l2d_g8b_r1_seed_key("d", "old", 1:3), e4$kn_l2d_g8b_seed_key("d", "old", 1:3)) && grepl("^L2d\\|M1\\|gate8b_r1\\|d\\|old\\|1$", e4$kn_l2d_g8b_r1_seed_key("d", "old", 1L)) && grepl("^L2d\\|M1\\|gate8b\\|d\\|old\\|1$", e4$kn_l2d_g8b_seed_key("d", "old", 1L)), "the r1 replicates have their own seed keys (gate8b_r1), not the pilot's (gate8b)")
ok(!any(kn_run2_seed(e4$kn_l2d_g8b_r1_seed_key("d", "old", 1:200)) %in% kn_run2_seed(e4$kn_l2d_g8b_seed_key("d", "old", 1:200))), "and the 200 seeds of a block are other numbers than the pilot's 200")
calls_eng <- list()
e4$kn_l2d_m1_engine <- function(map, parent, beta, horizons, seeds, keys, rule_id = NULL) { calls_eng[[length(calls_eng) + 1L]] <<- list(beta = beta, rule_id = rule_id, keys = keys, seeds = seeds, horizons = horizons)
  list(replicates = list(), x0 = c(a = 1), engine = list(misseg_path = if (is.null(rule_id)) "scalar" else "chr")) }
e3$kn_l2d_m1_engine <- e4$kn_l2d_m1_engine
item <- list(dataset_id = "toy", parent = "p", map = data.frame(k = "a", mean = 1, in_domain = TRUE))
r_old <- e4$kn_l2d_g8b_r1_compute(item, "old", 1L); r_new <- e4$kn_l2d_g8b_r1_compute(item, "new", 2L); r_12 <- e4$kn_l2d_g8b_r1_compute(item, "old12", 1L)
ok(r_old$beta == 5e-5 && r_new$beta == 5e-5 && abs(r_12$beta - 6e-5) < 1e-18, "the r1 compute runs the engine at 5e-5 (old, new) and at 1.2 x that, 6e-5 (old12)")
ok(is.null(calls_eng[[1L]]$rule_id) && identical(calls_eng[[2L]]$rule_id, "wuni") && is.null(calls_eng[[3L]]$rule_id), "old and old12 run the scalar path (no rule), new runs under wuni (the per-chromosome path)")
ok(length(calls_eng[[2L]]$keys) == 200L && identical(calls_eng[[2L]]$keys, e4$kn_l2d_g8b_r1_seed_key("toy", "new", 201:400)) && identical(calls_eng[[1L]]$keys, e4$kn_l2d_g8b_r1_seed_key("toy", "old", 1:200)), "block 2 is replicates 201 to 400, block 1 replicates 1 to 200, as the pilot's blocks (seed keys by data set, engine and replicate)")
calls_eng <- list(); p_old <- e3$kn_l2d_g8b_compute(item, "old", 1L)
ok(p_old$beta == 0.00049 && identical(calls_eng[[1L]]$keys, e3$kn_l2d_g8b_seed_key("toy", "old", 1:200)), "the pilot's compute (Ver3, unchanged in Ver4) still runs at 0.00049 under the pilot's keys")
calls_eng <- list(); p4 <- e4$kn_l2d_g8b_compute(item, "old", 1L); ok(p4$beta == 0.00049 && identical(calls_eng[[1L]]$keys, e3$kn_l2d_g8b_seed_key("toy", "old", 1:200)), "Ver4's g8b-compute is the pilot's (0.00049, the pilot's keys)")

set.seed(20261218); ks <- paste0("k", 1:30); x0 <- stats::setNames(c(1, rep(0, 29)), ks)
mk_block <- function(n, scale = 1, engine = "old", path = "scalar", beta = 5e-5, dead = 0) {
  mu <- c(0.5, 0.2, 0.1, 0.05, rep(0.01, 26)) * c(1, rep(scale, 29))
  reps <- lapply(seq_len(n), function(i) stats::setNames(lapply(c("11", "26", "70"), function(h) { if (stats::runif(1) < dead) return(NULL)
    v <- pmax(mu * (1 + 0.15 * stats::rnorm(30)), 1e-6); names(v) <- ks; v / sum(v) }), c("11", "26", "70")))
  list(reps = reps, x0 = x0, misseg_path = path, engine = engine, beta = beta)
}
mk_maps <- function(scale_new = 1, scale_12 = 1.2, n = 200L, b_old = 5e-5, b_new = 5e-5, b_12 = 6e-5) lapply(1:2, function(m)
  list(old = list(mk_block(n, 1, "old", "scalar", b_old)), new = list(mk_block(n, scale_new, "new", "chr", b_new)), old12 = list(mk_block(n, scale_12, "old12", "scalar", b_12))))
mp <- mk_maps(); key_r1 <- e4$KL2DG$g8b_r1$boot_key
j3 <- e3$kn_l2d_g8b_judge(mp); j4 <- e4$kn_l2d_g8b_judge(mp)
ok(identical(j3[c("pass", "max_abs_z", "sensitivity_share", "n_comparisons", "z_by_map")], j4[c("pass", "max_abs_z", "sensitivity_share", "n_comparisons", "z_by_map")]), "the pilot's judge, called as before, gives the same answer in Ver4 as in Ver3 (the key argument defaults to the pilot's key)")
jr <- e4$kn_l2d_g8b_judge(mp, boot_key = key_r1)
ok(isTRUE(jr$pass) && jr$max_abs_z == j4$max_abs_z && jr$sensitivity_share >= 0.95 && identical(jr$sensitivity_share, e4$kn_l2d_g8b_judge(mp, boot_key = key_r1)$sensitivity_share), sprintf("the r1 judge passes equal engines with a factor 1.2 in the third pool (largest |z| %.2f, sensitivity share %.3f) and is reproducible under its own key", jr$max_abs_z, jr$sensitivity_share))
ok(e4$kn_l2d_g8b_r1_beta_check(mp) == "", "every block of the synthetic r1 round was made at r1: the beta check is empty")
bad <- e4$kn_l2d_g8b_r1_beta_check(mk_maps(b_old = 0.00049, b_new = 0.00049, b_12 = 0.000588)); ok(nzchar(bad) && grepl("engine old", bad) && grepl("engine new", bad) && grepl("engine old12", bad), "NEGATIVE CONTROL: blocks made at the pilot's 0.00049 are refused as r1 blocks (every engine named)")
bad <- e4$kn_l2d_g8b_r1_beta_check(mk_maps(b_12 = 5e-5)); ok(grepl("engine old12", bad) && !grepl("engine old,|engine new", bad), "NEGATIVE CONTROL: an old12 block made at 5e-5 instead of 6e-5 is refused")
j2 <- e4$kn_l2d_g8b_judge(mk_maps(scale_new = 1.3), boot_key = key_r1); ok(!j2$pass && j2$max_abs_z > 4, "NEGATIVE CONTROL: the new path with every neighbour 30% too frequent fails the r1 judge")
j3b <- e4$kn_l2d_g8b_judge(mk_maps(scale_12 = 1.0), boot_key = key_r1); ok(!j3b$pass && grepl("sensitivity", j3b$why), "NEGATIVE CONTROL: no difference in the third pool: the gate does not see a factor 1.2 at r1 (stop; more blocks)")
ok(grepl("^first test", e4$kn_l2d_g8b_rule(1L)), "the rule text of the verdict (first test, rerun with new seeds, sensitivity step) is the pilot's")

cat("== 1d. the core summary ==\n")
wr <- function(dir, id, pass = TRUE, items = list()) e4$kn_l2d_g_write(file.path(dir, sprintf("l2d_m1_gate%s.txt", id)), id, pass, items)
mk_v <- function(name, pilot_fail = NULL, g6b_cov = c(TRUE, TRUE, TRUE), r1_beta = 5e-5, missing = NULL, g6b_pass = TRUE) {
  d <- file.path(scratch, name); pd <- file.path(d, "pilot"); cd <- file.path(d, "log"); dir.create(pd, recursive = TRUE); dir.create(cd, recursive = TRUE)
  for (id in e4$KL2DG$core$pilot_ids) if (!identical(id, missing)) wr(pd, id, !identical(id, pilot_fail), list(n = 1))
  wr(cd, "6b", g6b_pass, list(covers_abm_alfak = g6b_cov[1L], covers_r1 = g6b_cov[2L], covers_event = g6b_cov[3L], n_objects_checked = 21L))
  wr(cd, "8b_r1", TRUE, list(beta_engine = r1_beta, rule_applied = "first test: block 1 alone (200 replicates per engine)"))
  list(dir = d, pilot = pd, core = cd)
}
sha_of <- function(dir) vapply(sort(list.files(dir, full.names = TRUE)), function(f) digest::digest(file = f, algo = "sha256"), "")
v <- mk_v("sum_ok"); before <- sha_of(v$pilot); mt <- file.mtime(list.files(v$pilot, full.names = TRUE))
t <- e4$kn_l2d_g_core_summary(study = file.path(v$dir, "x"), pilot_dir = v$pilot, core_dir = v$core)
ok(nrow(t) == 12L && all(t$verdict == "PASS") && identical(t$source, c(rep("pilot", 10L), "core", "core")) && identical(t$gate, c(e4$KL2DG$core$pilot_ids, "6b", "8b_r1")), "all PASS: the summary has twelve rows, the pilot's ten then 6b and 8b_r1")
ok(file.exists(file.path(v$core, "l2d_m1c_gates_summary.tsv")) && !file.exists(file.path(v$core, "l2d_m1_gates_summary.tsv")) && identical(sha_of(v$pilot), before) && identical(file.mtime(list.files(v$pilot, full.names = TRUE)), mt), "the core summary is written to l2d_m1c_gates_summary.tsv only; the pilot's ten verdict files are unchanged (sha256 and times) and no pilot summary file is made")
back <- utils::read.delim(file.path(v$core, "l2d_m1c_gates_summary.tsv"), stringsAsFactors = FALSE); ok(identical(back$sha256[1:10], unname(before)) && identical(names(back), c("gate", "source", "verdict", "sha256", "file")), "the summary lists the sha256 of each pilot verdict file as it stands")
chk <- function(label, v, ..., pattern) { r <- tryCatch({ e4$kn_l2d_g_core_summary(study = file.path(v$dir, "x"), pilot_dir = v$pilot, core_dir = v$core, ...); "no error" }, error = function(e) conditionMessage(e)); ok(grepl(pattern, r), sprintf("%s: stops (%s)", label, sub("\n.*", "", substr(r, 1L, 110L)))) }
chk("a pilot gate FAIL", mk_v("sum_p6", pilot_fail = "6"), pattern = "gate 6: line 1 of l2d_m1_gate6.txt is FAIL")
chk("a pilot verdict missing", mk_v("sum_p9", missing = "9"), pattern = "gate 9: verdict file l2d_m1_gate9.txt is missing")
chk("6b says it did not cover the event condition", mk_v("sum_cov", g6b_cov = c(TRUE, TRUE, FALSE)), pattern = "covers_event is not TRUE")
chk("6b FAIL", mk_v("sum_6bf", g6b_pass = FALSE), pattern = "gate 6b: line 1 of l2d_m1_gate6b.txt is FAIL")
chk("8b_r1 made at 0.00049", mk_v("sum_8b", r1_beta = 0.00049), pattern = "did not say|does not say it ran at beta 5e-5")
vm <- mk_v("sum_nocore"); unlink(file.path(vm$core, "l2d_m1_gate8b_r1.txt")); chk("8b_r1 missing", vm, pattern = "gate 8b_r1: verdict file l2d_m1_gate8b_r1.txt is missing")
vs <- mk_v("sum_psum"); sh_vs <- sha_of(vs$pilot); writeLines(c("gate\tverdict\tsha256", paste(sub("^l2d_m1_gate(.*)\\.txt$", "\\1", basename(names(sh_vs))), "PASS", unname(sh_vs), sep = "\t")), file.path(vs$dir, "pilot_summary.tsv"))
r <- tryCatch({ e4$kn_l2d_g_core_summary(study = file.path(vs$dir, "x"), pilot_dir = vs$pilot, core_dir = vs$core, pilot_summary = file.path(vs$dir, "pilot_summary.tsv")); "no error" }, error = function(e) conditionMessage(e))
ok(identical(r, "no error"), "with the pilot's own summary file (gate, verdict, sha256), the files as they stand match it: passes")
writeLines("PASS\nsomething changed after the summary", file.path(vs$pilot, "l2d_m1_gate7.txt"))
r <- tryCatch({ e4$kn_l2d_g_core_summary(study = file.path(vs$dir, "x"), pilot_dir = vs$pilot, core_dir = vs$core, pilot_summary = file.path(vs$dir, "pilot_summary.tsv")); "no error" }, error = function(e) conditionMessage(e))
ok(grepl("gate 7: the sha256 of l2d_m1_gate7.txt is not the one in the pilot's summary", r), "NEGATIVE CONTROL: a pilot verdict file changed after the pilot's summary is refused")
r <- tryCatch(e4$kn_l2d_g_core_summary(study = file.path(v$dir, "x"), pilot_dir = v$pilot, core_dir = v$core, out = file.path(v$core, "l2d_m1_gates_summary.tsv")), error = function(e) conditionMessage(e))
ok(grepl("must not be written to the pilot's summary file", r) && !file.exists(file.path(v$core, "l2d_m1_gates_summary.tsv")), "the core summary refuses to write the pilot's summary file name")
}

if (2L %in% parts) {
cat("== 2. gates 6 (old selection) and 6b end to end, constructed records, the simulators' fitness function ==\n")
lib_rate_base <- Sys.getenv("KN_L2D_RATE_BASE_LIB", file.path(dev, "lib_base")); lib_rvsim <- Sys.getenv("KN_L2D_M1B_RVSIM_LIB", file.path(dev, "lib_rvsim"))
for (d in c(lib_rate_base, lib_rvsim, file.path(dev, "rvhome"))) if (!dir.exists(d)) stop("a local build is missing (see log/L2D_M1.7.md): ", d, call. = FALSE)
rscript <- file.path(R.home("bin"), "Rscript")
child_code <- '
a <- commandArgs(TRUE); out_rds <- a[1L]
.libPaths(c(Sys.getenv("R_LIBS"), .libPaths())); suppressPackageStartupMessages({ library(digest); library(karst) })
S <- Sys.getenv("KN_STUDY"); home <- file.path(Sys.getenv("KN_DEV"), "rvhome"); Sys.setenv(ROUND_HOME = home, RVSIM_LIB = file.path(Sys.getenv("KN_DEV"), "lib_rvsim"))
source(file.path(home, "sim", "sim_api.R")); source(file.path(home, "sim", "landscape", "kn_landscape.R")); rv_load_simulators()
source(file.path(S, "R", "kn_tables_lib.R")); source(file.path(S, "R", "kn_run2_lib.R")); source(file.path(S, "R", "kn_l2d_rate_plugins_Ver2.R"))
source(file.path(S, "R", "kn_run2_truth_lib.R")); source(file.path(S, "R", "kn_l2d_m1_gates_Ver4.R"))
guard_calls <- 0L; path_checks <- 0L
kn_run2_assert_guard <- function() { guard_calls <<- guard_calls + 1L; invisible(TRUE) }
kn_assert_dev_path <- function(path) { path_checks <<- path_checks + 1L; invisible(TRUE) }
kn_split_guard_start <- function(...) stop("TRIPWIRE: kn_split_guard_start() called in a test", call. = FALSE)
kn_dev_rows <- function(...) stop("TRIPWIRE: kn_dev_rows() called in a test", call. = FALSE)
ls <- rv_landscape_grf(3, 0.8); dip <- rep(2L, 22)
labs <- c(paste(dip, collapse = "."), vapply(1:5, function(c) { v <- dip; v[c] <- 3L; paste(v, collapse = ".") }, ""), vapply(1:3, function(c) { v <- dip; v[c] <- 1L; paste(v, collapse = ".") }, ""))
rules <- c("wuni", "wlin3", "wlen"); ev <- "MD-G0p8-chr-x1p3"
cells_of <- function(spec) { x <- do.call(rbind, strsplit(spec, ":", fixed = TRUE)); data.frame(generator = x[, 1L], condition_id = x[, 2L], rate_id = x[, 3L], stringsAsFactors = FALSE) }
all7 <- cells_of(kn_l2d_g6b_cells()$cell)
build <- function(tmp, cells, mod = NULL, skip_file = NULL, drop_row = NULL) {
  stud <- file.path(tmp, "study"); dir.create(file.path(stud, "log"), recursive = TRUE); troot <- file.path(tmp, "truths"); proot <- file.path(tmp, "populations"); rows <- list()
  for (ci in seq_len(nrow(cells))) {
    gen <- cells$generator[ci]; cond <- cells$condition_id[ci]; rate <- cells$rate_id[ci]
    dir.create(file.path(troot, gen), recursive = TRUE, showWarnings = FALSE); dir.create(file.path(proot, gen), recursive = TRUE, showWarnings = FALSE)
    f <- as.numeric(rv_fitness(ls, labs, rv_grf_style(gen))); beta <- kt_beta(rate)
    for (ru in rules) {
      did <- sprintf("toy_ds_%s_%s_%s_%s", gen, cond, rate, ru); pid <- sprintf("toy_pop_%s_%s_%s_%s", gen, cond, rate, ru); w <- kn_l2d_rate_weights(ru)
      nodes <- data.frame(karyotype = labs, fitness = f, rate = kn_run2_true_rate(f, gen, beta), stringsAsFactors = FALSE)
      truth <- list(dataset_id = did, generator = gen, nodes = nodes, beta_own = beta, rate_id = rate, beta_own_chr = kn_l2d_beta_chr(beta, w), rate_rule_own = ru)
      rec <- list(dataset_id = did, row_id = paste0(did, "__truth"), status = "ok", message = "", truth = truth, seconds = 1, code_hash = "toy")
      pop <- list(row = data.frame(condition_id = cond, generator = gen, rate_id = rate, rule_id = ru, stringsAsFactors = FALSE), landscape = ls)
      if (!is.null(mod)) { m <- mod(rec, pop, gen, cond, rate, ru, f); rec <- m$rec; pop <- m$pop }
      rows[[length(rows) + 1L]] <- data.frame(base_seed = 165201L, design_id = "T2-i2-d3", generator = gen, condition_id = cond, rate_id = rate, rule_id = ru, dataset_id = did, population_id = pid, stringsAsFactors = FALSE)
      if (!is.null(skip_file) && skip_file(gen, cond, rate, ru)) next
      saveRDS(rec, file.path(troot, gen, paste0(did, "__truth.rds"))); saveRDS(pop, file.path(proot, gen, paste0(pid, ".rds")))
    }
  }
  tab <- do.call(rbind, rows); if (!is.null(drop_row)) tab <- tab[!mapply(drop_row, tab$generator, tab$condition_id, tab$rate_id, tab$rule_id), , drop = FALSE]
  list(stud = stud, tab = tab, troot = troot, proot = proot)
}
scn <- list()
run_one <- function(name, cmd, cells, o = list(), ...) {
  tmp <- file.path(Sys.getenv("KN_TMP"), name); unlink(tmp, recursive = TRUE); dir.create(tmp, recursive = TRUE)
  fx <- build(tmp, cells, ...); Sys.setenv(KN_L2D_M1_TRUTH = fx$troot, KN_L2D_M1_POPULATIONS = fx$proot)
  err <- tryCatch({ kn_l2d_g_run_sim(cmd, o, fx$tab, file.path(tmp, "work"), fx$stud, tmp); NA_character_ }, error = function(e) conditionMessage(e))
  vf <- list.files(file.path(fx$stud, "log"), full.names = TRUE)
  scn[[name]] <<- list(error = err, files = basename(vf), verdict = if (length(vf)) readLines(vf[1L]) else character(0))
}
old_cell <- cells_of("abm_karst:G-w0p8:lit2")
run_one("g6_good", "g6", old_cell)
run_one("g6_rate_off", "g6", old_cell, mod = function(rec, pop, gen, cond, rate, ru, f) { if (ru == "wlen") rec$truth$nodes$rate[2L] <- rec$truth$nodes$rate[2L] + 1e-9; list(rec = rec, pop = pop) })
run_one("g6b_all", "g6b", all7)
three <- "abm_alfak:G-w0p8:r1,abm_karst:MD-G0p8-chr-x1p3:r1,abm_karst:MD-G0p8-chr-x1p3:lit2"
run_one("g6b_three", "g6b", cells_of(strsplit(three, ",", fixed = TRUE)[[1L]]), o = list(cells = three))
run_one("g6b_partial", "g6b", cells_of("abm_karst:G-w0p8:r1"), o = list(cells = "abm_karst:G-w0p8:r1"))
run_one("g6b_alfak_wrong_form", "g6b", all7, mod = function(rec, pop, gen, cond, rate, ru, f) { if (gen == "abm_alfak") rec$truth$nodes$rate <- kn_run2_true_rate(f, "abm_karst", rec$truth$beta_own); list(rec = rec, pop = pop) })
run_one("g6b_rate_id_mismatch", "g6b", all7, mod = function(rec, pop, gen, cond, rate, ru, f) { if (gen == "abm_karst" && cond == ev && rate == "r1") {
  b <- kt_beta("lit2"); rec$truth$rate_id <- "lit2"; rec$truth$beta_own <- b; rec$truth$beta_own_chr <- kn_l2d_beta_chr(b, kn_l2d_rate_weights(ru)); rec$truth$nodes$rate <- kn_run2_true_rate(f, gen, b) }; list(rec = rec, pop = pop) })
run_one("g6b_wrong_condition", "g6b", all7, mod = function(rec, pop, gen, cond, rate, ru, f) { if (cond == ev && gen == "abm_alfak" && rate == "r1") pop$row$condition_id <- "G-w0p8"; list(rec = rec, pop = pop) })
run_one("g6b_event_rate_off", "g6b", all7, mod = function(rec, pop, gen, cond, rate, ru, f) { if (cond == ev && ru == "wlen" && gen == "abm_karst" && rate == "lit2") rec$truth$nodes$rate[2L] <- rec$truth$nodes$rate[2L] + 1e-9; list(rec = rec, pop = pop) })
run_one("g6b_chr_off", "g6b", all7, mod = function(rec, pop, gen, cond, rate, ru, f) { if (gen == "abm_alfak" && ru == "wlin3" && rate == "r1" && cond == "G-w0p8") rec$truth$beta_own_chr[3L] <- rec$truth$beta_own_chr[3L] * (1 + 1e-12); list(rec = rec, pop = pop) })
run_one("g6b_status_error", "g6b", all7, mod = function(rec, pop, gen, cond, rate, ru, f) { if (gen == "abm_alfak" && ru == "wuni" && cond == ev && rate == "lit2") { rec$status <- "error"; rec$message <- "data set unusable"; rec$truth <- NULL }; list(rec = rec, pop = pop) })
run_one("g6b_missing_file", "g6b", all7, skip_file = function(gen, cond, rate, ru) gen == "abm_karst" && cond == ev && rate == "r1" && ru == "wlin3")
run_one("g6b_missing_row", "g6b", all7, drop_row = function(gen, cond, rate, ru) gen == "abm_alfak" && cond == ev && rate == "r1" && ru == "wlen")
f_pos <- vapply(c("abm_karst", "abm_alfak"), function(g) any(as.numeric(rv_fitness(ls, labs, rv_grf_style(g))) > 0, na.rm = TRUE), NA)
saveRDS(list(scn = scn, guard_calls = guard_calls, path_checks = path_checks, f_pos = f_pos), out_rds); cat("done\\n")'
cf <- file.path(scratch, "child_g6b.R"); writeLines(child_code, cf); rds <- file.path(scratch, "child_g6b.rds"); ctmp <- file.path(scratch, "child_tmp"); dir.create(ctmp)
out <- suppressWarnings(system2(rscript, c("--vanilla", shQuote(cf), shQuote(rds)), env = c(paste0("R_LIBS=", lib_rate_base), paste0("KN_STUDY=", study), paste0("KN_DEV=", dev), paste0("KN_TMP=", ctmp)), stdout = TRUE, stderr = TRUE))
ok(file.exists(rds), sprintf("the child ran every scenario to the end (%s)", if (file.exists(rds)) "done" else paste(utils::tail(out, 3L), collapse = " | ")))
if (file.exists(rds)) {
  r <- readRDS(rds); s <- r$scn; v1 <- function(x) if (length(x$verdict)) x$verdict[1L] else NA_character_; vtxt <- function(x) paste(x$verdict, collapse = " ")
  ok(all(r$f_pos), "the toy landscape has a node with positive fitness under both simulators' styles (the rate checks are not vacuous)")
  cat("-- gate 6, the old selection, on Ver4 --\n")
  ok(is.na(s$g6_good$error) && identical(v1(s$g6_good), "PASS") && identical(s$g6_good$files, "l2d_m1_gate6.txt") && any(grepl("^n_nodes_checked=27$", s$g6_good$verdict)) && any(grepl("^gates_code_version=L2d M1 gates Ver4", s$g6_good$verdict)) && any(grepl("^sha256:R/kn_l2d_m1_gates_Ver4.R=", s$g6_good$verdict)),
     "gate 6 (old selection: abm_karst, lit2, one data set per true rule) passes on Ver4, writes l2d_m1_gate6.txt only, 27 nodes, and hashes the Ver4 file")
  ok(identical(v1(s$g6_rate_off), "FAIL") && grepl("field rate differs", vtxt(s$g6_rate_off)) && !is.na(s$g6_rate_off$error), "gate 6 still fails a node rate off by 1e-9 (the old negative control)")
  cat("-- gate 6b --\n")
  g <- s$g6b_all
  ok(is.na(g$error) && identical(v1(g), "PASS") && identical(g$files, "l2d_m1_gate6b.txt") && any(grepl("^n_objects_checked=21$", g$verdict)) && any(grepl("^n_nodes_checked=189$", g$verdict)), "all seven cells: PASS, 21 truth objects, 189 nodes; the verdict file is l2d_m1_gate6b.txt and no l2d_m1_gate6.txt is written")
  ok(any(grepl("^covers_abm_alfak=TRUE$", g$verdict)) && any(grepl("^covers_r1=TRUE$", g$verdict)) && any(grepl("^covers_event=TRUE$", g$verdict)) && any(grepl("^cells=abm_karst:G-w0p8:r1;", g$verdict)) && any(grepl("^gates_code_version=L2d M1 gates Ver4", g$verdict)) &&
       sum(grepl("^truth_sha256:toy_ds_", g$verdict)) == 21L && sum(grepl("^population_sha256:toy_pop_", g$verdict)) == 21L && any(grepl("^core_decisions_sha256=", g$verdict)) && any(grepl("^gate=6b$", g$verdict)), "the verdict names the cells, says what it covers, holds the sha256 of the 21 truth objects and populations, the core note's hash field and gate=6b")
  ok(is.na(s$g6b_three$error) && identical(v1(s$g6b_three), "PASS") && any(grepl("^n_objects_checked=9$", s$g6b_three$verdict)), "the three new cases alone (ABM-alfak at r1, the event condition at r1, the event condition at lit2): PASS, 9 truth objects, and they cover all three features")
  ok(identical(v1(s$g6b_partial), "FAIL") && grepl("does not cover abm_alfak, event", vtxt(s$g6b_partial)), "a selection that does not cover ABM-alfak and the event condition fails (a partial run is not a 6b pass)")
  ok(identical(v1(s$g6b_alfak_wrong_form), "FAIL") && grepl("abm_alfak:G-w0p8:r1, rule wuni: the field rate differs from log\\(1 \\+ dt f b\\)", vtxt(s$g6b_alfak_wrong_form)), "NEGATIVE CONTROL: ABM-alfak truth objects whose rate uses b = 1 (the ABM-Karst form) fail, naming the cell and rule")
  ok(identical(v1(s$g6b_rate_id_mismatch), "FAIL") && grepl("abm_karst:MD-G0p8-chr-x1p3:r1, rule wuni: the truth object's rate id is lit2, not the cell's r1", vtxt(s$g6b_rate_id_mismatch)), "NEGATIVE CONTROL: an internally consistent truth object made at lit2 inside an r1 cell fails (the cell's rate is checked, not only the object's own)")
  ok(identical(v1(s$g6b_wrong_condition), "FAIL") && grepl("abm_alfak:MD-G0p8-chr-x1p3:r1, rule wuni: the population row's condition_id is G-w0p8, not the cell's MD-G0p8-chr-x1p3", vtxt(s$g6b_wrong_condition)), "NEGATIVE CONTROL: a population of another condition inside the event cell fails")
  ok(identical(v1(s$g6b_event_rate_off), "FAIL") && grepl("abm_karst:MD-G0p8-chr-x1p3:lit2, rule wlen: the field rate differs", vtxt(s$g6b_event_rate_off)), "NEGATIVE CONTROL: a node rate off by 1e-9 in one event-condition object fails")
  ok(identical(v1(s$g6b_chr_off), "FAIL") && grepl("abm_alfak:G-w0p8:r1, rule wlin3: .*beta_own_chr", vtxt(s$g6b_chr_off)), "NEGATIVE CONTROL: a recorded rate vector off by a factor 1 + 1e-12 in one ABM-alfak object fails")
  ok(identical(v1(s$g6b_status_error), "FAIL") && grepl("abm_alfak:MD-G0p8-chr-x1p3:lit2, rule wuni: the truth file holds no truth object \\(status error\\)", vtxt(s$g6b_status_error)), "NEGATIVE CONTROL: a truth record with status error fails with a clear reason")
  ok(identical(v1(s$g6b_missing_file), "FAIL") && grepl("abm_karst:MD-G0p8-chr-x1p3:r1, rule wlin3: truth object or population is missing", vtxt(s$g6b_missing_file)), "NEGATIVE CONTROL: a missing truth file fails, naming the cell and rule")
  ok(identical(v1(s$g6b_missing_row), "FAIL") && grepl("cell abm_alfak:MD-G0p8-chr-x1p3:r1: 2 data-set row", vtxt(s$g6b_missing_row)), "NEGATIVE CONTROL: a cell without all three true rules in the data-set table fails")
  ok(r$guard_calls >= 150L && r$path_checks >= 150L, sprintf("every read of a truth file, population and hash went through the guard check and the dev-path check (%d and %d calls)", r$guard_calls, r$path_checks))
  ok(!any(grepl("TRIPWIRE", c(out, unlist(lapply(s, function(x) x$error))))), "neither kn_split_guard_start() nor kn_dev_rows() was called")
}
}

if (3L %in% parts) {
cat("== 3. the job script and the submitter, a fake sbatch on PATH ==\n")
sub_sh <- "hpc/l2d_m1_job_submit_Ver4.sh"; job_sh <- "hpc/l2d_m1_gates_job_Ver4.sh"
bad_lines <- function(f) { x <- rl(f); i <- which(grepl("\\\\\\s*$", x)); i[grepl("^\\s*#", x[i + 1L])] + 1L }
for (f in c(sub_sh, job_sh)) {
  ok(system2("bash", c("-n", shQuote(file.path(study, f)))) == 0L, sprintf("bash -n: %s is valid", f))
  ok(length(bad_lines(f)) == 0L && !any(grepl("\\\\\\s*$", rl(f))), sprintf("%s has no line ending in a backslash (so no comment after one)", f))
  ok(any(grepl("L2D-M1 S3", rl(f), fixed = TRUE)) && !any(grepl("Ver3", rl(f)[!grepl("^#", rl(f))]) & !grepl("build_Ver3|the pilot's groups stand|script name Ver3 -> Ver4", rl(f)[!grepl("^#", rl(f))])), sprintf("%s: changes marked `L2D-M1 S3`; no code line names Ver3 except the build script (build_Ver3.sh) and the refusal message that points to the pilot's job script", f))
}
ok(sum(grepl("l2d_m1_build_Ver3.sh", rl(sub_sh))) >= 1L, "the build mode still names hpc/l2d_m1_build_Ver3.sh (as in Ver3)")
mk <- function(name, monitor = TRUE) {
  d <- file.path(scratch, name); for (s in c("hpc", "log", "scripts", "R", "bin", "home", "design", file.path("lib_l2d_rate_base", "karst"), file.path("lib_l2d_engine", "alfakR"), file.path("results_hpc", "l2d", "l2d_m1g_gates", "gates"))) dir.create(file.path(d, s), recursive = TRUE)
  for (f in c("l2d_m1_job_submit_Ver4.sh", "l2d_m1_gates_job_Ver4.sh", "l2d_m1_common.sh")) file.copy(file.path(study, "hpc", f), file.path(d, "hpc", f))
  writeLines(c("KN_DIR=\"$(cd \"$(dirname \"${BASH_SOURCE[0]}\")/..\" && pwd)\"; KN_OUT=\"${KN_DIR}/results\"", "kn_load_hpc() { :; }; kn_verify_sif() { :; }", "KN_EXCLUDE=none",
               "date() { if [[ \"$1\" == --iso-8601=seconds ]]; then command date '+%Y-%m-%dT%H:%M:%S%z'; else command date \"$@\"; fi; }",
               "kn_rscript() {",
               "  if [[ \"$1\" == R/kn_split_guard_check.R ]]; then",
               "    shift; printf '%s\\n' \"$*\" > \"${KN_DIR}/guard_args.txt\"; local n=0 skip=0 f ex=() fl=0; local -a all=()",
               "    for f in \"$@\"; do if [[ \"${skip}\" == 1 ]]; then ex+=(\"${f}\"); skip=0; elif [[ \"${f}\" == --exclude ]]; then skip=1; else all+=(\"${f}\"); fi; done",
               "    for f in \"${all[@]}\"; do [[ \"$(basename \"${f}\")\" == kn_split_guard.R ]] && continue; [[ \" ${ex[*]-} \" == *\" ${f} \"* ]] && continue; n=$((n + 1)); done",
               "    echo \"kn_split_guard_check: scanned $(( n - ${STUB_SCAN_LESS:-0} )) R file(s); 0 read populations or data sets; 0 call the guard; 0 do not\"",
               "    for f in \"${all[@]}\"; do if [[ \" ${ex[*]-} \" != *\" ${f} \"* && \"${f}\" == \"${STUB_FLAG:-none}\" ]]; then echo \"  NO GUARD: ${f} (stub)\"; return 1; fi; done; return 0; fi",
               "  printf 'R_LIBS=[%s] TRUTH=[%s] POPS=[%s] %s\\n' \"${APPTAINERENV_R_LIBS-unset}\" \"${APPTAINERENV_KN_L2D_M1_TRUTH-unset}\" \"${APPTAINERENV_KN_L2D_M1_POPULATIONS-unset}\" \"$*\" >> \"${KN_DIR}/rscript_calls.txt\"; return \"${STUB_R_EXIT:-0}\"",
               "}"), file.path(d, "hpc", "env.sh"))
  writeLines(c("#!/bin/bash", "printf '%s\\n' \"$*\" > \"$(dirname \"$0\")/../static_args.txt\"", "[[ -f \"$(dirname \"$0\")/../static_fail\" ]] && exit 1", "exit 0"), file.path(d, "scripts", "kn_static_check.sh"))
  writeLines(c("# stub", ".KSG_CHECK_SKIP <- c(\"kn_split_guard.R\", \"kn_split_guard_check.R\", \"test_kn_split_guard.R\")"), file.path(d, "R", "kn_split_guard_check.R"))
  writeLines("# stub", file.path(d, "hpc", "l2d_m1_build_Ver3.sh")); writeLines("# stub patch", file.path(d, "R", "kn_l2d_rate.patch"))
  if (monitor) writeLines("#!/bin/bash", file.path(d, "home", "submit_hourly_add_hours.sh"))
  writeLines(c("#!/bin/bash", "dir=\"$(dirname \"$0\")\"; n=$(( $(cat \"${dir}/counter.txt\" 2>/dev/null || echo 7000) + 1 )); echo \"${n}\" > \"${dir}/counter.txt\"",
               "est=$(wc -l < \"${dir}/../log/L2D_hpc_estimates.md\" 2>/dev/null | tr -d ' ' || true); jt=$([[ -e \"${dir}/../log/L2d_m1/jobs.tsv\" ]] && echo yes || echo no)",
               "printf 'EST=%s JOBS=%s %s\\n' \"${est:-0}\" \"${jt}\" \"$*\" >> \"${dir}/sbatch_calls.txt\"",
               "if [[ -f \"${dir}/fail_second\" && \"${n}\" -eq 7002 ]]; then exit 1; fi", "echo \"${n}\""), file.path(d, "bin", "sbatch"))
  Sys.chmod(file.path(d, "bin", "sbatch"), "0755")
  lab <- "l2d_m1c_20261220"; dir.create(file.path(d, "results_hpc", "l2d", lab, "tables"), recursive = TRUE); writeLines("stub", file.path(d, "results_hpc", "l2d", lab, "tables", "l2d_m1_datasets.tsv"))
  dir.create(file.path(d, "results_hpc", "l2d", "l2d_m1_gates"), recursive = TRUE); writeLines("stub", file.path(d, "gate_table.tsv")); writeLines("stub", file.path(d, "pilot_summary.tsv"))
  d
}
run <- function(d, script, argv, extra = character(0)) { out <- suppressWarnings(tryCatch(system2("bash", c(shQuote(file.path(d, "hpc", script)), shQuote(argv)), stdout = TRUE, stderr = TRUE,
  env = c(paste0("PATH=", file.path(d, "bin"), ":", Sys.getenv("PATH")), paste0("HOME=", file.path(d, "home")), extra)), error = function(e) structure(conditionMessage(e), status = 99L)))
  list(status = if (is.null(attr(out, "status"))) 0L else attr(out, "status"), out = paste(out, collapse = "\n")) }
calls <- function(d) { f <- file.path(d, "bin", "sbatch_calls.txt"); if (file.exists(f)) readLines(f) else character(0) }
est_lines <- function(d) { f <- file.path(d, "log", "L2D_hpc_estimates.md"); if (file.exists(f)) readLines(f) else character(0) }
rcalls <- function(d) { f <- file.path(d, "rscript_calls.txt"); if (file.exists(f)) readLines(f) else character(0) }
lab <- "l2d_m1c_20261220"; tabs <- sprintf("results_hpc/l2d/%s/tables", lab)
g6b_args <- c("gates", "g6b", "--label", lab, "--m1-tables", tabs, "--mem", "16G", "--estimate", "test estimate g6b")

cat("-- the submitter: gate 6b --\n")
d <- mk("g6b"); r <- run(d, "l2d_m1_job_submit_Ver4.sh", g6b_args); cl <- calls(d)
job_path <- file.path(d, "hpc", "l2d_m1_gates_job_Ver4.sh")
ok(r$status == 0L && length(cl) == 2L && grepl(paste0(job_path, "$"), cl[1L]), sprintf("gate 6b: exit 0 and two sbatch calls (the job and its add-hours monitor); the first ends with hpc/l2d_m1_gates_job_Ver4.sh (status %d, %d call(s))", r$status, length(cl)))
ok(length(cl) == 2L && all(vapply(c("--qos=xxlarge", "--cpus-per-task=1", "--job-name=kn2_l2d_m1_gates_g6b", "--time=12:00:00", "--mem=16G", "--parsable"), function(p) grepl(p, cl[1L], fixed = TRUE), NA)) &&
     grepl(sprintf("--export=ALL,KN_GATE_GROUP=g6b,KN_M1_TABLES=%s,KN_L2D_LABEL=%s ", tabs, lab), cl[1L], fixed = TRUE) && !grepl("--array", cl[1L], fixed = TRUE), "the job call: qos xxlarge, one CPU, job name kn2_l2d_m1_gates_g6b, 12:00:00, 16G, the group, the core's tables folder and label exported, no array")
ok(length(cl) == 2L && grepl("--qos=small", cl[2L], fixed = TRUE) && grepl("--time=3-00:00:00", cl[2L], fixed = TRUE) && grepl("THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE", cl[2L], fixed = TRUE) && grepl(" 7001 3$", cl[2L]), "the second call is the add-hours monitor (qos small, 3 days, threshold 3) for the job id the first returned (7001)")
ok(length(cl) == 2L && grepl("^EST=[1-9][0-9]* JOBS=no ", cl[1L]), "the estimate line existed (and jobs.tsv did not) when the job was submitted")
el <- est_lines(d); ok(length(el) == 1L && grepl("kn2_l2d_m1_gates_g6b: 1 task\\(s\\), memory 16G, wall time limit 12:00:00, CPU hours at most 12; test estimate g6b", el[1L]), "the estimate line holds job name, tasks, memory, time, CPU hours and the text")
jt <- readLines(file.path(d, "log", "L2d_m1", "jobs.tsv")); ok(length(jt) == 2L && grepl("^7001\t.*\tjob\tkn2_l2d_m1_gates_g6b\thpc/l2d_m1_gates_job_Ver4.sh", jt[1L]) && grepl("^7002\t.*\tmonitor\tof 7001\ttime 3-00:00:00", jt[2L]), "jobs.tsv has the job (7001) and its monitor (7002 of 7001)")
sa <- readLines(file.path(d, "static_args.txt")); ok(grepl("R/kn_l2d_m1_gates_Ver4.R", sa, fixed = TRUE) && grepl("hpc/l2d_m1_gates_job_Ver4.sh", sa, fixed = TRUE) && grepl("hpc/l2d_m1_job_submit_Ver4.sh", sa, fixed = TRUE) && !grepl("Ver3", sa, fixed = TRUE), "the path check (kn_static_check.sh) was run on the Ver4 gates script, job script and submitter (no Ver3 name in its list)")
ga <- strsplit(readLines(file.path(d, "guard_args.txt")), " ", fixed = TRUE)[[1L]]; ex_pos <- which(ga == "--exclude")
ok(length(ex_pos) == 2L && identical(sort(ga[ex_pos + 1L]), c("R/kn_tables_lib.R", "R/kn_tables_v4.R")) && "R/kn_l2d_m1_gates_Ver4.R" %in% ga && length(ga[-c(ex_pos, ex_pos + 1L)]) == 14L, "the split-guard check got the 14 R files of the job (the Ver4 gates script among them) and exactly two --exclude, the two libraries of Tao's 2026-12-19 exclusion")
sl <- readLines(list.files(file.path(d, "log", "L2d_m1", "submissions"), full.names = TRUE)); ok(any(grepl("## scanned 11 R file(s); 11 must be scanned", sl, fixed = TRUE)) && any(grepl("exit 0", sl)), "the submission file records both checks and the count (11 scanned, 11 must be)")

dd <- mk("g6b_dry"); rd <- run(dd, "l2d_m1_job_submit_Ver4.sh", c(g6b_args, "--dry-run"))
ok(rd$status == 0L && length(calls(dd)) == 0L && length(est_lines(dd)) == 0L && !file.exists(file.path(dd, "log", "L2d_m1", "jobs.tsv")) && grepl("dry run: nothing submitted", rd$out, fixed = TRUE) && grepl("kn2_l2d_m1_gates_g6b", rd$out, fixed = TRUE), "--dry-run: no sbatch call, no estimate line, no jobs.tsv; it prints what it would submit")
dc <- mk("g6b_cells"); rc <- run(dc, "l2d_m1_job_submit_Ver4.sh", c(g6b_args, "--cells", "abm_alfak:G-w0p8:r1,abm_karst:MD-G0p8-chr-x1p3:r1")); ok(rc$status == 0L && grepl("KN_G6B_CELLS=abm_alfak:G-w0p8:r1,abm_karst:MD-G0p8-chr-x1p3:r1", calls(dc)[1L], fixed = TRUE), "--cells is passed to the job as KN_G6B_CELLS")

cat("-- the submitter: gate 8b at r1 (an array), its judge, the core summary --\n")
c8 <- c("gates", "compute8br1", "--table", "gate_table.tsv", "--array", "1-9", "--mem", "16G", "--estimate", "test estimate 8br1")
d8 <- mk("c8"); r8 <- run(d8, "l2d_m1_job_submit_Ver4.sh", c8); cl8 <- calls(d8)
ok(r8$status == 0L && length(cl8) == 2L && grepl("--array=1-9", cl8[1L], fixed = TRUE) && grepl("--job-name=kn2_l2d_m1_gates_compute8br1", cl8[1L], fixed = TRUE) && grepl("KN_GATE_GROUP=compute8br1,KN_GATE_TABLE=gate_table.tsv ", cl8[1L], fixed = TRUE) && grepl(" 7001 3$", cl8[2L]), "gate 8b at r1: one array call (--array=1-9) and ONE monitor for the array, the table exported")
ok(grepl("9 task\\(s\\), memory 16G, wall time limit 12:00:00, CPU hours at most 108; test estimate 8br1", est_lines(d8)), "the estimate line says 9 tasks and at most 108 CPU hours (tasks x 12 h limit) before the text")
dj <- mk("j8"); rj <- run(dj, "l2d_m1_job_submit_Ver4.sh", c("gates", "judge8br1", "--table", "gate_table.tsv", "--blocks", "1", "--mem", "16G", "--estimate", "e")); ok(rj$status == 0L && grepl("KN_GATE_GROUP=judge8br1,KN_GATE_TABLE=gate_table.tsv,KN_GATE_BLOCKS=1 ", calls(dj)[1L], fixed = TRUE), "judge8br1: the blocks are exported as an explicit list")
dsum <- mk("sum"); rs <- run(dsum, "l2d_m1_job_submit_Ver4.sh", c("gates", "coresummary", "--pilot-dir", "results_hpc/l2d/l2d_m1_gates", "--pilot-summary", "pilot_summary.tsv", "--mem", "4G", "--estimate", "e"))
ok(rs$status == 0L && grepl("KN_GATE_GROUP=coresummary,KN_PILOT_VERDICTS=results_hpc/l2d/l2d_m1_gates,KN_PILOT_SUMMARY=pilot_summary.tsv ", calls(dsum)[1L], fixed = TRUE), "coresummary: the pilot's verdict folder and summary file are exported")

cat("-- refusals: exit non-zero, no sbatch call, no estimate line --\n")
refuse <- function(msg, argv, pattern, setup = NULL, extra = character(0), ...) {
  dr <- mk(paste0("ref_", gsub("[^A-Za-z0-9]", "_", msg)), ...); if (!is.null(setup)) setup(dr); rr <- run(dr, "l2d_m1_job_submit_Ver4.sh", argv, extra)
  ok(rr$status != 0L && length(calls(dr)) == 0L && length(est_lines(dr)) == 0L && grepl(pattern, rr$out), sprintf("refused: %s (status %d)", msg, rr$status))
}
sw <- function(from, to) { v <- g6b_args; v[v == from] <- to; v }
refuse("the pilot's label for 6b", sw(lab, "l2d_m1p_20261218"), "core's gates take the core's label")
refuse("a stage-4 label", sw(lab, "l2d_s4_20261219"), "core's gates take the core's label")
refuse("m1-tables of another folder", sw(tabs, "results_hpc/l2d/l2d_m1p_20261218/tables"), "g6b needs --m1-tables")
refuse("6b without a label", g6b_args[!(g6b_args %in% c("--label", lab))], "g6b needs --label")
refuse("a missing datasets table", g6b_args, "l2d_m1_datasets.tsv is missing", setup = function(dr) unlink(file.path(dr, tabs, "l2d_m1_datasets.tsv")))
refuse("cells in a bad form", c(g6b_args, "--cells", "abm_karst G-w0p8 r1"), "--cells must be")
refuse("a pilot group (truth)", c("gates", "truth", "--label", lab, "--m1-tables", tabs, "--mem", "16G", "--estimate", "e"), "gate group truth")
refuse("a pilot group (maps)", c("gates", "maps", "--table", "gate_table.tsv", "--mem", "16G", "--estimate", "e"), "gate group maps")
refuse("a pilot group (judge8b)", c("gates", "judge8b", "--table", "gate_table.tsv", "--blocks", "1", "--mem", "16G", "--estimate", "e"), "gate group judge8b")
refuse("a memory that is not a tier", sw("16G", "100G"), "not a tier")
refuse("no memory", g6b_args[!(g6b_args %in% c("--mem", "16G"))], "--mem is required")
refuse("no estimate text", g6b_args[!(g6b_args %in% c("--estimate", "test estimate g6b"))], "--estimate")
refuse("8b at r1 without an array", c8[!(c8 %in% c("--array", "1-9"))], "needs --array")
refuse("8b at r1 with a throttle", sub("1-9", "1-9%3", c8), "needs --array")
refuse("8b at r1 without a table", c8[!(c8 %in% c("--table", "gate_table.tsv"))], "needs --table")
refuse("the judge without blocks", c("gates", "judge8br1", "--table", "gate_table.tsv", "--mem", "16G", "--estimate", "e"), "explicit list")
refuse("the judge with a bad block list", c("gates", "judge8br1", "--table", "gate_table.tsv", "--blocks", "1;2", "--mem", "16G", "--estimate", "e"), "explicit list")
refuse("a pilot dir with ..", c("gates", "coresummary", "--pilot-dir", "../x", "--mem", "4G", "--estimate", "e"), "relative path")
refuse("an absolute pilot dir", c("gates", "coresummary", "--pilot-dir", "/etc", "--mem", "4G", "--estimate", "e"), "relative path")
refuse("the add-hours monitor script missing", g6b_args, "add-hours monitor", monitor = FALSE)
refuse("a failing static check", g6b_args, "static check failed", setup = function(dr) writeLines("x", file.path(dr, "static_fail")))
refuse("the split-guard check scanned too few files", g6b_args, "scanned too few", extra = "STUB_SCAN_LESS=5")
refuse("the split-guard check flags another file", g6b_args, "NO GUARD: R/kn_measures.R", extra = "STUB_FLAG=R/kn_measures.R")
dfl <- mk("fail_monitor"); writeLines("x", file.path(dfl, "bin", "fail_second")); rf <- run(dfl, "l2d_m1_job_submit_Ver4.sh", g6b_args)
ok(rf$status == 3L && grepl("add-hours monitor of job 7001 was NOT submitted", rf$out, fixed = TRUE) && any(grepl("monitor FAILED", readLines(file.path(dfl, "log", "L2d_m1", "jobs.tsv")), fixed = TRUE)), "when the monitor cannot be submitted the submitter exits 3, prints the command to run by hand and records 'monitor FAILED'")

cat("-- the build mode (as in Ver3) --\n")
if (nzchar(Sys.which("sha256sum"))) {
  db <- mk("build"); psha <- digest::digest(file = file.path(db, "R", "kn_l2d_rate.patch"), algo = "sha256")
  rb <- run(db, "l2d_m1_job_submit_Ver4.sh", c("build", "rate", "--patch-sha", psha, "--estimate", "e", "--dry-run"))
  ok(rb$status == 0L && grepl("hpc/l2d_m1_build_Ver3.sh", rb$out, fixed = TRUE) && grepl("kn2_l2d_m1_build_rate", rb$out, fixed = TRUE) && length(calls(db)) == 0L, "build rate --dry-run still prints the Ver3 build call and submits nothing")
} else cat("SKIP the build-mode dry run (no sha256sum on this machine)\n")

cat("-- the job script, run in the scratch folder with a stub kn_rscript --\n")
jenv <- function(...) c(paste0("KN_GATE_GROUP=", c(...)[1L]), c(...)[-1L])
dj1 <- mk("job_g6b"); rj1 <- run(dj1, "l2d_m1_gates_job_Ver4.sh", character(0), jenv("g6b", paste0("KN_M1_TABLES=", file.path(dj1, tabs)), paste0("KN_L2D_LABEL=", lab))); rc1 <- rcalls(dj1)
ok(rj1$status == 0L && length(rc1) == 1L && grepl("^R_LIBS=\\[.*lib_l2d_rate_base\\] TRUTH=\\[.*results_hpc/l2d/l2d_m1c_20261220/truths\\] POPS=\\[.*results_hpc/l2d/l2d_m1c_20261220/populations\\] R/kn_l2d_m1_gates_Ver4.R g6b --table .*l2d_m1_datasets.tsv --work .*l2d_m1g_gates/gates$", rc1[1L]),
   "job g6b: one R process, base rate library, the core label's truths and populations folders, the Ver4 script, `g6b --table <core tables>/l2d_m1_datasets.tsv`, the pilot's work folder")
ok(!grepl("--cells", rc1[1L], fixed = TRUE), "job g6b without KN_G6B_CELLS passes no --cells (all seven cells)")
dj2 <- mk("job_g6b_cells"); run(dj2, "l2d_m1_gates_job_Ver4.sh", character(0), jenv("g6b", paste0("KN_M1_TABLES=", file.path(dj2, tabs)), paste0("KN_L2D_LABEL=", lab), "KN_G6B_CELLS=abm_alfak:G-w0p8:r1")); ok(grepl("--cells abm_alfak:G-w0p8:r1", rcalls(dj2)[1L], fixed = TRUE), "job g6b with KN_G6B_CELLS passes --cells")
dj3 <- mk("job_g6b_pilotlabel"); rj3 <- run(dj3, "l2d_m1_gates_job_Ver4.sh", character(0), jenv("g6b", paste0("KN_M1_TABLES=", file.path(dj3, tabs)), "KN_L2D_LABEL=l2d_m1p_20261218")); ok(rj3$status != 0L && length(rcalls(dj3)) == 0L && grepl("core's label", rj3$out), "job g6b refuses the pilot's label (no R process)")
for (g in c("maps", "rate", "engine", "sim", "truth", "judge8b", "summary", "nonsense")) { dg <- mk(paste0("job_ref_", g)); rg <- run(dg, "l2d_m1_gates_job_Ver4.sh", character(0), jenv(g, "KN_GATE_TABLE=gate_table.tsv")); ok(rg$status != 0L && length(rcalls(dg)) == 0L && grepl("pilot's groups stand|group", rg$out), sprintf("job refuses the pilot's group %s (no R process, so the pilot's work folder and verdicts cannot be touched)", g)) }
for (t in list(c(1, "map 1 --engine old --block 1"), c(5, "map 2 --engine new --block 1"), c(9, "map 3 --engine old12 --block 1"), c(10, "map 1 --engine old --block 2"), c(27, "map 3 --engine old12 --block 3"))) {
  dk <- mk(paste0("job_c8_", t[1L])); rk <- run(dk, "l2d_m1_gates_job_Ver4.sh", character(0), c(jenv("compute8br1", paste0("KN_GATE_TABLE=", file.path(dk, "gate_table.tsv"))), paste0("SLURM_ARRAY_TASK_ID=", t[1L])))
  ok(rk$status == 0L && length(rcalls(dk)) == 1L && grepl(paste0("lib_l2d_engine\\] TRUTH=.*R/kn_l2d_m1_gates_Ver4.R g8b-r1-compute --table .*gate_table.tsv --", t[2L], " --work "), rcalls(dk)[1L]), sprintf("job compute8br1, array task %s: g8b-r1-compute with %s, in the engine library (the pilot's task numbering: (block - 1) * 9 + engine * 3 + map)", t[1L], t[2L]))
}
dk <- mk("job_c8_noarray"); rk <- run(dk, "l2d_m1_gates_job_Ver4.sh", character(0), jenv("compute8br1", paste0("KN_GATE_TABLE=", file.path(dk, "gate_table.tsv")))); ok(rk$status != 0L && length(rcalls(dk)) == 0L, "job compute8br1 outside an array refuses")
dk <- mk("job_judge"); rk <- run(dk, "l2d_m1_gates_job_Ver4.sh", character(0), jenv("judge8br1", paste0("KN_GATE_TABLE=", file.path(dk, "gate_table.tsv")), "KN_GATE_BLOCKS=1,2")); ok(rk$status == 0L && grepl("g8b-r1-judge --table .*gate_table.tsv --blocks 1,2 --work", rcalls(dk)[1L]), "job judge8br1: g8b-r1-judge with the explicit block list")
dk <- mk("job_judge_nob"); rk <- run(dk, "l2d_m1_gates_job_Ver4.sh", character(0), jenv("judge8br1", paste0("KN_GATE_TABLE=", file.path(dk, "gate_table.tsv")))); ok(rk$status != 0L && length(rcalls(dk)) == 0L, "job judge8br1 without KN_GATE_BLOCKS refuses")
dk <- mk("job_sum"); rk <- run(dk, "l2d_m1_gates_job_Ver4.sh", character(0), jenv("coresummary")); ok(rk$status == 0L && grepl("R/kn_l2d_m1_gates_Ver4.R core-summary --pilot-dir results_hpc/l2d/l2d_m1_gates$", rcalls(dk)[1L]) && grepl("^R_LIBS=\\[unset\\]", rcalls(dk)[1L]), "job coresummary: core-summary with the pilot's verdict folder (default results_hpc/l2d/l2d_m1_gates), the image's own libraries (no R_LIBS), no --work")
dk <- mk("job_sum_ps"); rk <- run(dk, "l2d_m1_gates_job_Ver4.sh", character(0), jenv("coresummary", "KN_PILOT_VERDICTS=results_hpc/l2d/l2d_m1_gates", "KN_PILOT_SUMMARY=pilot_summary.tsv")); ok(grepl("--pilot-summary pilot_summary.tsv", rcalls(dk)[1L], fixed = TRUE), "job coresummary with KN_PILOT_SUMMARY passes --pilot-summary")
dk <- mk("job_sum_nodir"); unlink(file.path(dk, "results_hpc", "l2d", "l2d_m1_gates"), recursive = TRUE); rk <- run(dk, "l2d_m1_gates_job_Ver4.sh", character(0), jenv("coresummary")); ok(rk$status != 0L && length(rcalls(dk)) == 0L && grepl("pilot's verdict folder", rk$out), "job coresummary refuses when the pilot's verdict folder is missing")
dk <- mk("job_nolib"); unlink(file.path(dk, "lib_l2d_engine"), recursive = TRUE); rk <- run(dk, "l2d_m1_gates_job_Ver4.sh", character(0), jenv("judge8br1", paste0("KN_GATE_TABLE=", file.path(dk, "gate_table.tsv")), "KN_GATE_BLOCKS=1")); ok(rk$status == 0L, "the judge needs no built library (as the pilot's judge8b)")
dk <- mk("job_nolib2"); unlink(file.path(dk, "lib_l2d_engine"), recursive = TRUE); rk <- run(dk, "l2d_m1_gates_job_Ver4.sh", character(0), c(jenv("compute8br1", paste0("KN_GATE_TABLE=", file.path(dk, "gate_table.tsv"))), "SLURM_ARRAY_TASK_ID=1")); ok(rk$status != 0L && length(rcalls(dk)) == 0L && grepl("is not built", rk$out), "compute8br1 refuses when the engine library is not built")
dk <- mk("job_nowork"); unlink(file.path(dk, "results_hpc", "l2d", "l2d_m1g_gates"), recursive = TRUE); rk <- run(dk, "l2d_m1_gates_job_Ver4.sh", character(0), jenv("g6b", paste0("KN_M1_TABLES=", file.path(dk, tabs)), paste0("KN_L2D_LABEL=", lab))); ok(rk$status != 0L && length(rcalls(dk)) == 0L && grepl("work folder", rk$out), "the job does not create the pilot's work folder: a missing one is refused")
ok(any(grepl("RECORD at start", readLines(file.path(dj1, "log", "L2D_hpc_estimates.md")), fixed = TRUE)) && any(grepl("kn2_l2d_m1_gates_g6b", readLines(file.path(dj1, "log", "L2D_hpc_actual.md")), fixed = TRUE)), "the job writes its start record (estimates file) and its end record (actual file)")
}

cat(sprintf("\n%d passed, %d failed\n", n_ok, fails))
if (fails > 0L) quit(status = 1L)
