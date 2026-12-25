# L2D-A4n fix1: R/tests/test_l2d_a4n_data_Ver2.R is a new version of R/tests/test_l2d_a4n_data.R (sha256 1c88d1eb5d943cddc2ee74e71f314650aa96e34b9a3eb94e7750fdcc5d6b4387), which is unchanged.
# Tests of step L2D_A4_3.1a (line L2d, Amendment 4, stage 3, part a): the seed check, the tables, the tasks, the completeness check and the count gate.
#
#   [L2D_A4N_V1=1] Rscript R/tests/test_l2d_a4n_data_Ver2.R SECTION [SECTION ...]   # L2D-A4n fix1: L2D_A4N_V1=1 runs the first version of the completeness, count gate and qualification scripts
#        (under the Mac R lock, results_local/l2d_mac_r_lock; one heavy R process)   # L2D-A4n fix1
#
# Sections, in the order of a first run (each runs by itself on what the earlier ones stored in results_local/l2d_a4n_dev/):
#   libs        the patched code copy, simulator library and measure kernel into the mirror study (code A's build script, unchanged)
#   mirror      the mirror study: copies of the code, small made-up settings, synthetic design tables
#   records     made-up seed records of the calibration seeds 160001 and 160002 (400 karyotypes) by stage C's and by this stage's code; the made-up "stage C" landscape table of the mirror
#   chain_tables, chain_tasks, chain_quals, chain_end      the whole chain on the mirror, each mode in a fresh Rscript --vanilla process as its job calls it   # L2D-A4n fix1
#   complete_neg                              the completeness check and the count gate script on changed copies of the chain's results
#   m1, s1, links, exits                      the fix round: repeatable completeness and newest attempt, the summary that writes nothing; changed content; part b's links; exit 20 against 1   # L2D-A4n fix1
#   seedreal    the seed check on the 20 real seeds with the study's design tables (through the split guard), counts only
#   seedhit     made-up hits of every comparison, empty comparison lists, a block in use
#   tables      the cap, the reserves, the counts of the full tables with stand-ins, the comparison with stage C's builder, the output refusals
#   countfn     the count gate's functions on made-up records
#   globals     codetools::findGlobals on the functions of this stage's R files
# Made-up numbers and calibration or made-up seeds only; no real data; no HPC. Exit 0 only if every check of the run sections holds.
args <- commandArgs(FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args[grep("^--file=", args)])))
study <- normalizePath(file.path(here, "..", ".."))
D <- file.path(study, "results_local", "l2d_a4n_dev"); M <- file.path(D, "mirror")
dir.create(M, recursive = TRUE, showWarnings = FALSE)
D <- normalizePath(D); M <- normalizePath(M)
sections <- commandArgs(trailingOnly = TRUE)
V1 <- identical(Sys.getenv("L2D_A4N_V1"), "1")   # the first version of the three changed scripts, to show that the new tests fail on it   # L2D-A4n fix1
sc <- function(base) paste0("kn_l2d_a4n_", base, if (V1) ".R" else "_Ver2.R")   # L2D-A4n fix1
rscript <- file.path(R.home("bin"), "Rscript")
fails <- 0L; passes <- 0L
ok <- function(cond, msg) { good <- isTRUE(cond); cat(if (good) "PASS " else "FAIL ", msg, "\n", sep = ""); if (good) passes <<- passes + 1L else fails <<- fails + 1L; invisible(good) }
err <- function(expr) { e <- tryCatch({ expr; NULL }, error = function(e) e); if (is.null(e)) "" else conditionMessage(e) }
stops <- function(expr, pattern, msg) { m <- err(expr); if (!ok(grepl(pattern, m, fixed = TRUE), sprintf("%s [reason: %s]", msg, if (nzchar(m)) substr(m, 1, 150) else "none"))) cat("     full reason:", m, "\n") }
t_start <- proc.time()[["elapsed"]]
tick <- function(what) cat(sprintf("   [%5.0f s] %s\n", proc.time()[["elapsed"]] - t_start, what))
label <- "l2d_a4new_20261224"; rd <- file.path("results_hpc", "l2d", label)
libs <- file.path(M, c("lib_l2d_cpl_code", "lib_l2d_cpl_rvsim", "lib_l2d_cpl_measure"))
design_dir <- file.path(M, "design_tables")

mirror_files <- c(file.path("R", c("kn_l2d_a4n_settings.R", "kn_l2d_a4n_task_common.R", "kn_l2d_a4n_tables.R", "kn_l2d_a4n_population_task.R", "kn_l2d_a4n_dataset_task.R", "kn_l2d_a4n_truth_task.R",
  "kn_l2d_a4n_qualify.R", "kn_l2d_a4n_complete.R", "kn_l2d_a4n_count_gate.R", "kn_l2d_cpl_tables_Ver2.R", "kn_l2d_cpl_landscape.R", "kn_l2d_cpl_patch_lib.R", "kn_l2d_cpl_measure.cpp", "kn_boot_guard.R",
  "kn_guard.R", "kn_split_guard.R", "kn_split_guard_check.R", "kn_tables_lib.R", "kn_tables_v4.R", "kn_build.R", "kn_run2_lib.R", "kn_run2_truth_lib.R", "kn_measures.R", "kn_qualify.R", "kn_e2_lib.R",
  "kn_l2d_m1_tables_Ver2.R", "kn_l2d_a4n_settings_Ver2.R", "kn_l2d_a4n_complete_Ver2.R", "kn_l2d_a4n_count_gate_Ver2.R", "kn_l2d_a4n_qualify_Ver2.R")))   # L2D-A4n fix1

mirror_env <- function(extra = character(0), root = rd) {
  c(paste0("KN_STUDY=", M), paste0("KN_OUT=", file.path(M, "results")), paste0("RVSIM_LIB=", libs[2L]), paste0("KN_CPL_CODE=", libs[1L]), paste0("KN_CPL_MEASURE_LIB=", libs[3L]), paste0("KN_CPL_DESIGN_DIR=", design_dir),
    paste0("KN_L2D_CPL_POPULATIONS=", file.path(M, root, "populations")), paste0("KN_L2D_CPL_DATASETS=", file.path(M, root, "datasets")),
    paste0("KN_L2D_CPL_TRUTH=", file.path(M, root, "truths")), paste0("KN_L2D_CPL_QUAL=", file.path(M, root, "qual")), extra)
}
# a mirror script in a fresh process, as the job calls it (`Rscript --vanilla R/<script> <args>` in the study folder)
run <- function(script, ..., env = mirror_env()) {
  old <- setwd(M); on.exit(setwd(old))
  o <- suppressWarnings(system2(rscript, c("--vanilla", file.path("R", script), ...), env = env, stdout = TRUE, stderr = TRUE))
  st <- attr(o, "status"); attr(o, "status") <- if (is.null(st)) 0L else st; o
}
st <- function(o) attr(o, "status")
has <- function(o, pattern) any(grepl(pattern, o, fixed = TRUE))
why <- function(o) paste(utils::tail(o[nzchar(o)], 3L), collapse = " | ")

# the functions of this stage in this process (the study's own code; the mirror's libraries)
unit_env_done <- FALSE
unit_env <- function() {
  if (unit_env_done) return(invisible())
  Sys.setenv(KN_STUDY = study, KN_OUT = file.path(D, "out"), RVSIM_LIB = libs[2L], KN_CPL_CODE = libs[1L], KN_CPL_MEASURE_LIB = libs[3L], KN_CPL_DESIGN_DIR = design_dir)
  g <- globalenv()
  for (f in c("kn_l2d_a4n_task_common.R", "kn_split_guard.R", "kn_l2d_cpl_landscape.R", "kn_l2d_a4n_tables.R", "kn_run2_lib.R", "kn_run2_truth_lib.R", "kn_measures.R", "kn_e2_lib.R")) sys.source(file.path(study, "R", f), envir = g)
  for (f in c("kn_l2d_a4n_complete_Ver2.R", "kn_l2d_a4n_count_gate_Ver2.R")) sys.source(file.path(study, "R", f), envir = g)   # L2D-A4n fix1
  unit_env_done <<- TRUE
}
stage_c_env <- function() { e <- new.env(parent = globalenv()); sys.source(file.path(study, "R", "kn_l2d_cpl_tables_Ver2.R"), envir = e); e }

# synthetic design tables for the guard's lookup (the form of R/tests/test_kn_l2d_cpl_tasks_Ver2.R)
# the folder of the newest completeness attempt of a label (the first version wrote into checks/ itself)   # L2D-A4n fix1
attempts <- function(r) { d <- list.files(file.path(M, r, "checks")); sort(d[grepl("^attempt_[0-9]{3}$", d)]) }   # L2D-A4n fix1
check_dir <- function(r) if (V1) file.path(M, r, "checks") else { x <- attempts(r); file.path(M, r, "checks", if (length(x)) x[length(x)] else "none") }   # L2D-A4n fix1
verdict1 <- function(f) if (file.exists(f)) readLines(f, 1L) else NA_character_   # L2D-A4n fix1
# a completeness run on the label folder r (relative to the mirror)   # L2D-A4n fix1
comp <- function(r, ...) { o <- run(sc("complete"), r, ..., env = mirror_env(root = r)); d <- check_dir(r); p <- file.path(d, "completeness_problems.tsv")   # L2D-A4n fix1
  list(st = st(o), o = o, p = if (file.exists(p)) utils::read.delim(p, stringsAsFactors = FALSE) else NULL, v = file.path(d, "completeness_verdict.txt")) }   # L2D-A4n fix1
passed <- function(z) z$st == 0L && identical(verdict1(z$v), "PASS") && !is.null(z$p) && !nrow(z$p)   # L2D-A4n fix1
failed <- function(z, what) z$st == 20L && identical(verdict1(z$v), "FAIL") && !is.null(z$p) && any(grepl(what, paste(z$p$kind, z$p$problem), fixed = TRUE))   # L2D-A4n fix1
reason <- function(z) if (!is.null(z$p) && nrow(z$p)) paste(z$p$kind[1L], z$p$problem[1L]) else why(z$o)   # L2D-A4n fix1
gate <- function(r) { o <- run(sc("count_gate"), r, env = mirror_env(root = r)); list(st = st(o), o = o, v = verdict1(file.path(M, r, "count_gate", "count_verdict.txt"))) }   # L2D-A4n fix1
n_variant <- 0L   # L2D-A4n fix1
# a copy of the chain's label folder under another label of this stage   # L2D-A4n fix1
variant <- function(subs = c("tables", "qual", "populations", "datasets", "truths", "checks")) {   # L2D-A4n fix1
  n_variant <<- n_variant + 1L; r <- file.path("results_hpc", "l2d", sprintf("l2d_a4new_%08d", 20270100L + n_variant)); v <- file.path(M, r)   # L2D-A4n fix1
  unlink(v, recursive = TRUE); dir.create(v)   # L2D-A4n fix1
  for (s in subs) stopifnot(file.copy(file.path(M, rd, s), v, recursive = TRUE))   # L2D-A4n fix1
  r   # L2D-A4n fix1
}   # L2D-A4n fix1
clean_variants <- function() for (i in seq_len(n_variant)) unlink(file.path(M, "results_hpc", "l2d", sprintf("l2d_a4new_%08d", 20270100L + i)), recursive = TRUE)   # L2D-A4n fix1
# the tables of the chain and the paths of its results   # L2D-A4n fix1
chain_tabs <- function() { unit_env(); base <- file.path(M, rd, "tables")   # L2D-A4n fix1
  list(l = kn_split_guard_start(file.path(base, "l2d_a4n_landscapes.tsv"), tables_dir = design_dir),   # L2D-A4n fix1
       p = kn_split_guard_start(file.path(base, "l2d_a4n_populations.tsv"), tables_dir = design_dir),   # L2D-A4n fix1
       ds = kn_split_guard_start(file.path(base, "l2d_a4n_datasets.tsv"), tables_dir = design_dir)) }   # L2D-A4n fix1
pf <- function(r, p, k) file.path(M, r, "populations", p$generator[k], paste0(p$population_id[k], ".rds"))   # L2D-A4n fix1
dsf <- function(r, ds, k) file.path(M, r, "datasets", ds$generator[k], paste0(ds$dataset_id[k], ".rds"))   # L2D-A4n fix1
trf <- function(r, ds, k) file.path(M, r, "truths", ds$generator[k], paste0(ds$dataset_id[k], "__truth.rds"))   # L2D-A4n fix1
with_counts <- function(ds) which(vapply(seq_len(nrow(ds)), function(i) !is.null(readRDS(dsf(rd, ds, i))$counts), NA))[1L]   # L2D-A4n fix1

mk_design <- function(dir, extra_sealed = NULL) {
  dir.create(dir, showWarnings = FALSE, recursive = TRUE)
  ls_ <- data.frame(landscape_id = c("MG-J3-P4-g__S165001", "MG-J3-P4-g__S165002", "G-w0p8__S165121", "MG-J3-P4-g__S165131", "SEALEDLS-x__S165900", extra_sealed),
                    split = c("development", "development", "development", "sealed", "sealed", rep("sealed", length(extra_sealed))), stringsAsFactors = FALSE)
  pops <- data.frame(population_id = c("abm_karst__MG-J3-P4-g__S165001__lit2", "abm_karst__MG-J3-P4-g__S165002__lit2", "abm_karst__MG-J3-P4-g__S165131__lit2"), generator = "abm_karst",
                     landscape_id = c("MG-J3-P4-g__S165001", "MG-J3-P4-g__S165002", "MG-J3-P4-g__S165131"), split = c("development", "development", "sealed"), pop_seed = c(111L, 222L, 333L), stringsAsFactors = FALSE)
  dss <- data.frame(dataset_id = paste0(pops$population_id, "__T2-i1-d1"), population_id = pops$population_id, split = c("development", "development", "sealed"), stringsAsFactors = FALSE)
  kt_write_tsv(ls_, file.path(dir, "landscapes.tsv")); kt_write_tsv(pops, file.path(dir, "populations.tsv")); kt_write_tsv(dss, file.path(dir, "datasets.tsv"))
  kt_write_tsv(data.frame(bias_dataset_id = "b__1", split = "development", stringsAsFactors = FALSE), file.path(dir, "datasets_bias.tsv"))
  kt_write_tsv(kt_designs(list(I = c(11, 26, 70), D = c(65, 220, 640), mode = "G", second_source = NULL)), file.path(dir, "observation_designs.tsv"))
  kt_write_tsv(data.frame(day = c(30, 60), step = KT4$active_step), file.path(dir, KT4$active_file))
}
replace1 <- function(x, old, new) { if (sum(grepl(old, x, fixed = TRUE)) != 1L) stop("mirror settings: not exactly one line with ", old); sub(old, new, x, fixed = TRUE) }

# ================================================================================================================================================
sec <- list()

sec$libs <- function() {
  b <- file.path(study, "R", "kn_l2d_cpl_build_Ver2.R"); env <- paste0("KN_STUDY=", study)
  if (!dir.exists(libs[2L])) ok(identical(system2(rscript, c(shQuote(b), shQuote(libs[1L]), shQuote(libs[2L])), env = env, stdout = FALSE, stderr = FALSE), 0L), "the patched code copy and library are built into the mirror")
  if (!dir.exists(libs[3L])) ok(identical(system2(rscript, c(shQuote(b), "--measure", shQuote(libs[3L])), env = env, stdout = FALSE, stderr = FALSE), 0L), "the measure kernel is built into the mirror")
  ok(all(file.exists(file.path(libs[c(1L, 3L)], "BUILD.tsv"))), "both BUILD.tsv exist")
}

sec$mirror <- function() {
  for (f in mirror_files) { dir.create(dirname(file.path(M, f)), recursive = TRUE, showWarnings = FALSE); stopifnot(file.copy(file.path(study, f), file.path(M, f), overwrite = TRUE)) }
  dir.create(file.path(M, "isolation"), showWarnings = FALSE); stopifnot(file.copy(file.path(study, "isolation", "SEALED.tsv"), file.path(M, "isolation", "SEALED.tsv"), overwrite = TRUE))
  s <- readLines(file.path(M, "R", "kn_l2d_a4n_settings.R"))
  s <- replace1(s, "block_origin = 165000L", "block_origin = 180000L")
  s <- replace1(s, "slot_reps = 1:10, reserve_reps = 31:40", "slot_reps = 1L, reserve_reps = 31:32")
  s <- replace1(s, 'levels = c("str", "m0p50", "m0p25", "p0p00", "p0p25")', 'levels = c("str", "m0p25")')
  s <- replace1(s, "counts = list(first = c(landscapes = 20L, populations = 20L, datasets = 180L), main = c(landscapes = 100L, populations = 100L, datasets = 900L))",
                "counts = list(first = c(landscapes = 4L, populations = 4L, datasets = 36L), main = c(landscapes = 4L, populations = 4L, datasets = 36L))")
  s <- replace1(s, "min_usable = 3L, min_bases = 6L", "min_usable = 3L, min_bases = 1L")
  writeLines(s, file.path(M, "R", "kn_l2d_a4n_settings.R"))
  suppressMessages({ Sys.setenv(KN_STUDY = study); sys.source(file.path(study, "R", "kn_tables_lib.R"), envir = globalenv()); sys.source(file.path(study, "R", "kn_tables_v4.R"), envir = globalenv()) })
  unlink(design_dir, recursive = TRUE); mk_design(design_dir)
  unlink(file.path(D, "design_block_used"), recursive = TRUE); mk_design(file.path(D, "design_block_used"), extra_sealed = "MG-J3-P4-g__S169103")
  ok(all(file.exists(file.path(M, mirror_files))) && file.exists(file.path(design_dir, "datasets.tsv")), "the mirror holds the code, small made-up settings and synthetic design tables")
}

sec$records <- function() {
  unit_env(); kn_l2d_cpl_load_kernel(); kn_split_guard_start(tables_dir = design_dir)
  e <- stage_c_env(); seeds <- c(160001L, 160002L)
  rec_new <- stats::setNames(lapply(seeds, kn_l2d_cpl_seed_records, n_solve = 400L), as.character(seeds)); tick("this stage's records")
  rec_c <- stats::setNames(lapply(seeds, e$kn_l2d_cpl_seed_records, n_solve = 400L), as.character(seeds)); tick("stage C's records")
  saveRDS(list(new = rec_new, c = rec_c), file.path(D, "records.rds"))
  design <- kn_l2d_cpl_read_design(design_dir)
  l <- e$kn_l2d_cpl_make_landscapes(rec_c, list(final = seeds, alfak = seeds, block = 41L), design)
  f <- file.path(M, "results_hpc", "l2d", "l2d_cpl_20261220", "tables", "l2d_cpl_landscapes.tsv")
  dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE); kt_write_tsv(l, f)
  ok(file.exists(f) && nrow(l) == 22L, "the made-up stage C landscape table of the mirror (stage C's builder, calibration seeds, 400 karyotypes)")
}

sec$chain_tables <- function() {
  unit_env()
  unlink(file.path(M, rd), recursive = TRUE)
  o <- run("kn_l2d_a4n_tables.R", file.path(rd, "seed_check"), "--seeds-only")
  ok(st(o) == 0L && identical(list.files(file.path(M, rd), recursive = TRUE), "seed_check/l2d_a4n_seed_check.tsv"), sprintf("seeds: --seeds-only writes the seed-check table and nothing else (exit %d) %s", st(o), if (st(o)) why(o) else ""))
  sc <- utils::read.delim(file.path(M, rd, "seed_check", "l2d_a4n_seed_check.tsv"), stringsAsFactors = FALSE)
  ok(identical(sc$base_seed, c(184101L, 184131L, 184132L)) && !any(sc$hit), "seeds: the mirror's made-up slot and reserves, no hit")
  tick("seeds")
  # a changed stage C table stops the tables job before anything is written
  f <- file.path(M, "results_hpc", "l2d", "l2d_cpl_20261220", "tables", "l2d_cpl_landscapes.tsv"); keep <- file.path(D, "stagec_keep.tsv"); file.copy(f, keep, overwrite = TRUE)
  t0 <- kn_split_guard_start(f, tables_dir = design_dir); i <- which(t0$slot == 1 & t0$condition_id == "CPL-J3P4g-m0p50"); t0$table_sha256[i] <- paste(rep("0", 64), collapse = ""); kt_write_tsv(t0, f)
  o <- run("kn_l2d_a4n_tables.R", file.path(rd, "tables"), "--n-solve", "400")
  ok(st(o) != 0L && has(o, "table_sha256 differs from stage C's landscape table") && !dir.exists(file.path(M, rd, "tables")), "tables: an old landscape that differs from stage C's table stops the job; nothing is written")
  file.copy(keep, f, overwrite = TRUE); tick("old-landscape stop")
  o <- run("kn_l2d_a4n_tables.R", file.path(rd, "tables"), "--n-solve", "400")
  ok(st(o) == 0L, sprintf("tables: the job's call runs (exit %d) %s", st(o), if (st(o)) why(o) else ""))
  ok(sum(grepl("table_sha256 equals stage C's", o)) == 4L, "tables: four old landscapes (two seeds, two levels each, one with the event) equal stage C's table")
  mf <- utils::read.delim(file.path(M, rd, "tables", "l2d_a4n_manifest.tsv"), stringsAsFactors = FALSE)
  ok(identical(as.integer(mf$rows[match(c("l2d_a4n_landscapes.tsv", "l2d_a4n_populations.tsv", "l2d_a4n_record_days.tsv", "l2d_a4n_datasets.tsv"), mf$table)]), c(4L, 4L, 1L, 36L)), "tables: 4 landscapes, 4 populations, 1 row of record days, 36 data sets")
  ok(all(file.exists(file.path(M, rd, "tables", c("l2d_a4n_seed_check.tsv", "l2d_a4n_selection.tsv", "observation_designs.tsv")))), "tables: seed check, selection and the designs' copy are written")
  o <- run("kn_l2d_a4n_tables.R", file.path(rd, "tables"), "--n-solve", "400")
  ok(st(o) != 0L && has(o, "never overwritten"), "tables: an existing output is refused")
  o <- run("kn_l2d_a4n_tables.R", file.path("results_hpc", "l2d", "l2d_cpl_20261220", "again"), "--n-solve", "400")
  ok(st(o) != 0L && has(o, "is not under a label") && !dir.exists(file.path(M, "results_hpc", "l2d", "l2d_cpl_20261220", "again")), "tables: a write below stage C's label is refused")
  o <- run("kn_l2d_a4n_tables.R", file.path(rd, "tables_c"), "--block", "41")
  ok(st(o) != 0L && has(o, "--block is not an option"), "tables: --block is refused")
  tick("tables")
}

sec$chain_tasks <- function() {
  tdir <- file.path(rd, "tables")
  unlink(file.path(M, rd, c("populations", "datasets", "truths", "qual")), recursive = TRUE)
  many <- function(script, table, n, pattern, extra = NULL) {
    bad <- 0L
    for (i in seq_len(n)) { o <- run(script, if (!is.null(extra)) "task", file.path(tdir, table), i, extra); if (st(o) != 0L || !has(o, pattern)) { bad <- bad + 1L; cat("    task", i, "exit", st(o), why(o), "\n") } }
    ok(bad == 0L, sprintf("%s: %d tasks, each in a fresh process, %d failed", script, n, bad)); tick(script)
  }
  many("kn_l2d_a4n_population_task.R", "l2d_a4n_populations.tsv", 4L, "abm_karst")
  many("kn_l2d_a4n_dataset_task.R", "l2d_a4n_datasets.tsv", 36L, "time points")
  many("kn_l2d_a4n_truth_task.R", "l2d_a4n_datasets.tsv", 36L, ": ok in")
  o <- run("kn_l2d_a4n_population_task.R", file.path(tdir, "l2d_a4n_populations.tsv"), 1L)
  ok(st(o) == 0L && has(o, "EXISTS"), "a finished population task is not rerun")
  o <- run("kn_l2d_a4n_population_task.R", file.path(tdir, "l2d_a4n_populations.tsv"), 1L, env = mirror_env("KN_SUPERSEDE=1"))
  ok(st(o) != 0L && has(o, "KN_SUPERSEDE"), "KN_SUPERSEDE stops a task")
}

# the qualification tasks by themselves (the script of the fix round; the task mode is unchanged but for its own name)   # L2D-A4n fix1
sec$chain_quals <- function() {   # L2D-A4n fix1
  table <- file.path(rd, "tables", "l2d_a4n_landscapes.tsv"); unlink(file.path(M, rd, "qual"), recursive = TRUE); bad <- 0L   # L2D-A4n fix1
  for (i in 1:4) { o <- run(sc("qualify"), "task", table, i, "--n-qual", "400", "--no-own"); if (st(o) != 0L || !has(o, "qualified in")) { bad <- bad + 1L; cat("    task", i, "exit", st(o), why(o), "\n") } }   # L2D-A4n fix1
  ok(bad == 0L, sprintf("%s: 4 tasks, each in a fresh process, %d failed", sc("qualify"), bad))   # L2D-A4n fix1
  rr <- list.files(file.path(M, rd, "qual"), pattern = "[.]run[.]tsv$", full.names = TRUE)   # L2D-A4n fix1
  ok(length(rr) == 4L && all(vapply(rr, function(f) any(utils::read.delim(f, stringsAsFactors = FALSE)$item == paste0("cmp:code_file:R/", sc("qualify"))), NA)), "the four run records name the script that made them")   # L2D-A4n fix1
}   # L2D-A4n fix1

sec$chain_end <- function() {
  tdir <- file.path(rd, "tables"); v <- file.path(M, "gate_qual.txt")
  unlink(c(file.path(M, rd, c("qual_summary", "checks", "count_gate")), v), recursive = TRUE)
  a <- c("summary", file.path(tdir, "l2d_a4n_landscapes.tsv"), "--root", file.path(rd, "qual"), "--out", file.path(rd, "qual_summary"), "--verdict", v)   # L2D-A4n fix1
  o <- run(sc("qualify"), a)   # L2D-A4n fix1
  ok(st(o) == 1L && has(o, "not of production size") && !file.exists(v) && !dir.exists(file.path(M, rd, "qual_summary")), "qualsum: the job's call refuses results that are not of production size, exit 1, and writes nothing")   # L2D-A4n fix1
  o <- run(sc("qualify"), a, "--small-ok")   # L2D-A4n fix1
  ok(file.exists(v) && st(o) == (if (identical(verdict1(v), "PASS")) 0L else 20L) && file.exists(file.path(M, rd, "qual_summary", "qual_gates.tsv")), sprintf("qualsum (--small-ok): a verdict (%s), exit %d, and the gate table", verdict1(v), st(o)))   # L2D-A4n fix1
  z <- comp(rd)   # L2D-A4n fix1
  ok(passed(z) && identical(readLines(z$v, 2L)[2L], "stage main"), sprintf("complete: PASS on the chain's results, stage main (exit %d) %s", z$st, if (z$st) why(z$o) else ""))   # L2D-A4n fix1
  cat(paste("    ", utils::head(if (file.exists(z$v)) readLines(z$v) else z$o, 12L), collapse = "\n"), "\n")   # L2D-A4n fix1
  cn <- utils::read.delim(file.path(dirname(z$v), "completeness.tsv"), stringsAsFactors = FALSE)   # L2D-A4n fix1
  ok(identical(as.integer(cn$found), as.integer(c(4L, 4L, 36L, 36L, 36L, 36L))) && identical(cn$found, cn$expected), "complete: 36 population content hashes and 36 input hashes were compared")   # L2D-A4n fix1
  first <- tools::md5sum(z$v); z2 <- comp(rd)   # L2D-A4n fix1
  ok(passed(z2) && identical(attempts(rd), c("attempt_001", "attempt_002")) && identical(unname(tools::md5sum(z$v)), unname(first)), "complete: a repeat claims attempt_002, passes, and leaves attempt_001 as it was")   # L2D-A4n fix1
  o <- run(sc("count_gate"), rd)   # L2D-A4n fix1
  cv <- file.path(M, rd, "count_gate", "count_verdict.txt")   # L2D-A4n fix1
  ok(file.exists(cv) && ((st(o) == 0L && readLines(cv, 1L) == "PASS") || (st(o) == 20L && startsWith(readLines(cv, 1L), "STOP S-A4-3"))), sprintf("count gate: a verdict (exit %d) %s", st(o), if (!file.exists(cv)) why(o) else ""))   # L2D-A4n fix1
  if (file.exists(cv)) cat(paste("    ", readLines(cv), collapse = "\n"), "\n")   # L2D-A4n fix1
  ok(file.exists(cv) && any(readLines(cv) == "completeness attempt_002"), "count gate: the verdict names the newest attempt")   # L2D-A4n fix1
  cd <- utils::read.delim(file.path(M, rd, "count_gate", "count_datasets.tsv"), stringsAsFactors = FALSE)
  ok(nrow(cd) == 36L && !anyDuplicated(cd$dataset_id) && any(cd$usable) && all(cd$usable == (cd$c_valid & cd$c_cells & cd$c_start & cd$c_domain)), sprintf("count gate: 36 data sets, %d usable; usable = the four conditions", sum(cd$usable)))
  o <- run(sc("count_gate"), rd); ok(st(o) != 0L && has(o, "never overwritten"), "count gate: an existing verdict is refused")   # L2D-A4n fix1
}

sec$complete_neg <- function() {
  unit_env()   # L2D-A4n fix1
  base <- file.path(M, rd)   # L2D-A4n fix1
  expect <- function(r, what, msg) { z <- comp(r); ok(failed(z, what), sprintf("%s, exit 20 [reason: %s]", msg, reason(z))) }   # L2D-A4n fix1
  r <- variant(); z <- comp(r); ok(passed(z), "an unchanged copy of the records passes")   # L2D-A4n fix1
  p <- kn_split_guard_start(file.path(base, "tables", "l2d_a4n_populations.tsv"), tables_dir = design_dir)
  ds <- kn_split_guard_start(file.path(base, "tables", "l2d_a4n_datasets.tsv"), tables_dir = design_dir)
  r <- variant(); unlink(pf(r, p, 2L)); expect(r, "population file missing", "a missing population file stops")   # L2D-A4n fix1
  r <- variant(); unlink(trf(r, ds, 7L)); expect(r, "truth file missing", "a missing truth object stops")   # L2D-A4n fix1
  r <- variant(); unlink(paste0(dsf(r, ds, 3L), ".run.tsv")); expect(r, "dataset no completed run record", "a result without its completed record stops")   # L2D-A4n fix1
  r <- variant(); kt_write_tsv(rbind(ds, ds[5L, ]), file.path(M, r, "tables", "l2d_a4n_datasets.tsv")); expect(r, "dataset doubled row", "a doubled row stops")
  r <- variant(); x <- readRDS(pf(r, p, 1L)); x$settings$seed <- x$settings$seed + 1L; saveRDS(x, pf(r, p, 1L)); expect(r, "population differs: population seed", "another population seed stops")   # L2D-A4n fix1
  r <- variant(); x <- readRDS(dsf(r, ds, 1L)); x$row$base_seed <- x$row$base_seed + 1L; saveRDS(x, dsf(r, ds, 1L)); expect(r, "dataset differs: base seed", "another base seed stops")   # L2D-A4n fix1
  r <- variant(); x <- readRDS(dsf(r, ds, 2L)); x$days <- x$days + 1; saveRDS(x, dsf(r, ds, 2L)); expect(r, "dataset differs: training days", "other days stop")   # L2D-A4n fix1
  r <- variant(); x <- readRDS(pf(r, p, 3L)); x$table_sha256 <- paste(rep("0", 64), collapse = ""); saveRDS(x, pf(r, p, 3L)); expect(r, "population differs: landscape hash", "another landscape hash stops")   # L2D-A4n fix1
  r <- variant(); stopifnot(file.copy(pf(r, p, 1L), file.path(dirname(pf(r, p, 1L)), "another.rds"))); expect(r, "population a result file without a table row", "a result file without a row stops")   # L2D-A4n fix1
  tick("completeness cases")
  # the count gate script
  k <- with_counts(ds)   # L2D-A4n fix1
  r <- variant(); z <- gate(r); ok(!is.na(z$v), sprintf("count gate: on an unchanged copy it gives a verdict (%s)", z$v))   # L2D-A4n fix1
  r <- variant(); unlink(trf(r, ds, k)); z <- gate(r); ok(z$st == 1L && is.na(z$v) && has(z$o, "it is not counted as unusable"), "count gate: a missing truth object stops the gate, exit 1; it is not counted as unusable")   # L2D-A4n fix1
  r <- variant(); x <- readRDS(trf(r, ds, k)); x["truth"] <- list(NULL); saveRDS(x, trf(r, ds, k)); z <- gate(r); ok(z$st == 1L && is.na(z$v) && has(z$o, "a defect, not an unusable data set"), "count gate: no truth object though the data set has counts stops")   # L2D-A4n fix1
  r <- variant(); kt_write_tsv(ds[0L, ], file.path(M, r, "tables", "l2d_a4n_datasets.tsv")); z <- gate(r); ok(z$st == 1L && is.na(z$v) && has(z$o, "0 rows (36 expected)"), "count gate: no data set at all stops")   # L2D-A4n fix1
  r <- variant(); for (i in which(ds$cpl_level_id == "m0p25")) { x <- readRDS(dsf(r, ds, i)); if (!is.null(x$counts)) { x$scored_forecast[] <- FALSE; saveRDS(x, dsf(r, ds, i)) } }   # L2D-A4n fix1
  z <- gate(r); before <- gate(variant())$v   # L2D-A4n fix1
  ok(z$st == 20L && !grepl("m0p25", before) && identical(z$v, "STOP S-A4-3 str m0p25"), sprintf("count gate: a level that loses its usable data sets is stop S-A4-3, exit 20, named (unchanged: %s; changed: %s)", before, z$v))   # L2D-A4n fix1
  clean_variants()   # L2D-A4n fix1
}

sec$m1 <- function() {   # L2D-A4n fix1
  t_ <- chain_tabs(); p <- t_$p; ds <- t_$ds; k <- with_counts(ds)   # L2D-A4n fix1
  # missing file, FAIL, file made again, PASS, count gate runs   # L2D-A4n fix1
  r <- variant(); z <- comp(r); ok(passed(z), "m1: before the change the records pass")   # L2D-A4n fix1
  keep <- file.path(D, "truth_keep.rds"); stopifnot(file.copy(trf(r, ds, k), keep, overwrite = TRUE)); unlink(trf(r, ds, k))   # L2D-A4n fix1
  z <- comp(r); ok(failed(z, "truth file missing"), sprintf("m1: a missing truth file is FAIL, exit 20 [%s]", reason(z))); old <- z$v   # L2D-A4n fix1
  g <- gate(r); ok(g$st == 1L && is.na(g$v), sprintf("m1: the count gate refuses after the FAIL [%s]", why(g$o)))   # L2D-A4n fix1
  stopifnot(file.copy(keep, trf(r, ds, k)))   # L2D-A4n fix1
  z <- comp(r); ok(passed(z), sprintf("m1: the file is made again and the repeated check passes under the same label [exit %d %s]", z$st, if (z$st) why(z$o) else ""))   # L2D-A4n fix1
  ok(V1 || (identical(verdict1(old), "FAIL") && z$v != old), "m1: the FAIL of the earlier attempt is still there")   # L2D-A4n fix1
  g <- gate(r); ok(!is.na(g$v), sprintf("m1: and the count gate runs (%s)", g$v))   # L2D-A4n fix1
  # an older PASS followed by a FAIL is refused   # L2D-A4n fix1
  r <- variant(); z <- comp(r); ok(passed(z), "m1: an older PASS"); unlink(pf(r, p, 1L))   # L2D-A4n fix1
  z <- comp(r); ok(failed(z, "population file missing"), sprintf("m1: then a FAIL [%s]", reason(z)))   # L2D-A4n fix1
  g <- gate(r); ok(g$st == 1L && is.na(g$v) && has(g$o, "is not a PASS of the stage main"), sprintf("m1: an older PASS followed by a FAIL: the count gate is refused [%s]", why(g$o)))   # L2D-A4n fix1
  # an attempt without a verdict (a run that died), and a PASS of the first stage only   # L2D-A4n fix1
  r <- variant(); z <- comp(r); ok(passed(z), "m1: a PASS"); dir.create(file.path(M, r, "checks", "attempt_009"), recursive = TRUE)   # L2D-A4n fix1
  g <- gate(r); ok(g$st == 1L && is.na(g$v) && has(g$o, "no verdict"), sprintf("m1: a newer attempt without a verdict: the count gate is refused [%s]", why(g$o)))   # L2D-A4n fix1
  r <- variant(); z <- comp(r, "--stage", "first"); ok(identical(verdict1(z$v), "PASS"), sprintf("m1: a PASS of the first stage (exit %d)", z$st))   # L2D-A4n fix1
  g <- gate(r); ok(g$st == 1L && is.na(g$v) && has(g$o, "stage first"), sprintf("m1: a PASS of the first stage only: the count gate is refused [%s]", why(g$o)))   # L2D-A4n fix1
  r <- variant(subs = c("tables", "qual", "populations", "datasets", "truths")); g <- gate(r); ok(g$st == 1L && is.na(g$v) && has(g$o, "no completeness attempt"), sprintf("m1: no completeness attempt at all: the count gate is refused [%s]", why(g$o)))   # L2D-A4n fix1
  # the summary of the landscape gates writes nothing while a result is missing or not of production size; a real FAIL is final   # L2D-A4n fix1
  tab <- file.path(rd, "tables", "l2d_a4n_landscapes.tsv"); id <- t_$l$landscape_id   # L2D-A4n fix1
  qs <- function(r, ..., table = tab) { v <- file.path(M, r, "gate_qual.txt"); o <- run(sc("qualify"), "summary", table, "--root", file.path(r, "qual"), "--out", file.path(r, "qual_summary"), "--verdict", v, ..., env = mirror_env(root = r))   # L2D-A4n fix1
    g <- file.path(M, r, "qual_summary", "qual_gates.tsv"); list(st = st(o), o = o, v = verdict1(v), made = file.exists(v) || dir.exists(file.path(M, r, "qual_summary")), g = if (file.exists(g)) utils::read.delim(g, stringsAsFactors = FALSE) else NULL) }   # L2D-A4n fix1
  r <- variant(); z <- qs(r, "--small-ok"); ok(!is.na(z$v), sprintf("m1 qualsum: with all results there is a verdict (%s, exit %d)", z$v, z$st))   # L2D-A4n fix1
  g0 <- z$g   # L2D-A4n fix1
  r <- variant(); f <- file.path(M, r, "qual", paste0(id[2L], "__qual.rds")); keep <- file.path(D, "qual_keep.rds"); stopifnot(file.copy(f, keep, overwrite = TRUE)); unlink(f)   # L2D-A4n fix1
  z <- qs(r, "--small-ok"); ok(z$st == 1L && !z$made && has(z$o, "no completed qualification result"), sprintf("m1 qualsum: a missing result: refused, exit 1, nothing written [%s]", why(z$o)))   # L2D-A4n fix1
  stopifnot(file.copy(keep, f)); z <- qs(r, "--small-ok"); ok(!is.na(z$v), sprintf("m1 qualsum: the result is made again and the summary gives its verdict (%s)", z$v))   # L2D-A4n fix1
  r <- variant(); z <- qs(r); ok(z$st == 1L && !z$made && has(z$o, "production size"), sprintf("m1 qualsum: results not of production size: refused, exit 1, nothing written [%s]", why(z$o)))   # L2D-A4n fix1
  r <- variant(); f <- file.path(M, r, "qual", paste0(id[2L], "__qual.rds")); x <- readRDS(f); x$landscape_id <- id[1L]; saveRDS(x, f)   # L2D-A4n fix1
  z <- qs(r, "--small-ok"); ok(z$st == 1L && !z$made && has(z$o, "another landscape"), sprintf("m1 qualsum: a result that holds another landscape: refused, nothing written [%s]", why(z$o)))   # L2D-A4n fix1
  r <- variant(); short <- file.path(r, "tables", "short_landscapes.tsv"); kt_write_tsv(t_$l[-1L, ], file.path(M, short))   # L2D-A4n fix1
  z <- qs(r, "--small-ok", table = short); ok(z$st == 1L && !z$made && has(z$o, "3 rows in the landscape table (4 expected)"), sprintf("m1 qualsum: fewer landscapes than planned: refused, nothing written [%s]", why(z$o)))   # L2D-A4n fix1
  r <- variant(); f <- file.path(M, r, "qual", paste0(id[1L], "__qual.rds")); x <- readRDS(f); x$max_fitness <- 100; saveRDS(x, f)   # L2D-A4n fix1
  z <- qs(r, "--small-ok"); key <- function(g) g$pass[g$gate == "11.5 fitness below 10 per day" & g$group == id[1L]]   # L2D-A4n fix1
  ok(isTRUE(as.logical(key(g0))) && identical(as.logical(key(z$g)), FALSE) && identical(z$v, "FAIL") && z$st == 20L, sprintf("m1 qualsum: a missed gate (that gate passed before the change) is FAIL, exit 20 (got %d)", z$st))   # L2D-A4n fix1
  x$max_fitness <- 1; saveRDS(x, f); z <- qs(r, "--small-ok"); ok(z$st == 1L && identical(z$v, "FAIL") && has(z$o, "never overwritten"), "m1 qualsum: a real FAIL stays final (a second run is refused)")   # L2D-A4n fix1
  clean_variants()   # L2D-A4n fix1
}   # L2D-A4n fix1
   # L2D-A4n fix1
sec$s1 <- function() {   # L2D-A4n fix1
  t_ <- chain_tabs(); p <- t_$p; ds <- t_$ds; k <- with_counts(ds)   # L2D-A4n fix1
  r <- variant(); z <- comp(r); ok(passed(z), "s1: before the change the records pass")   # L2D-A4n fix1
  r <- variant(); x <- readRDS(dsf(r, ds, k)); x$counts[1L, 1L] <- x$counts[1L, 1L] + 1; saveRDS(x, dsf(r, ds, k))   # L2D-A4n fix1
  z <- comp(r); ok(failed(z, "truth differs: input hash of its run record against the data set file") && nrow(z$p) == 1L, sprintf("s1: the counts of a data set changed after its truth was made: FAIL [%s]", reason(z)))   # L2D-A4n fix1
  change_snapshot <- function(x) { i <- which(vapply(x$snapshots, length, 1L) > 0L); i <- i[length(i)]; x$snapshots[[i]][1L] <- x$snapshots[[i]][1L] + 1; list(x = x, i = i) }   # L2D-A4n fix1
  r <- variant(); y <- change_snapshot(readRDS(pf(r, p, 1L))); saveRDS(y$x, pf(r, p, 1L))   # L2D-A4n fix1
  z <- comp(r); ok(failed(z, "population differs: content: the snapshots against the stored content hashes"), sprintf("s1: the content of a population changed after its data sets were made: FAIL [%s]", reason(z)))   # L2D-A4n fix1
  r <- variant(); y <- change_snapshot(readRDS(pf(r, p, 1L))); x <- y$x; x$digests$md5[y$i] <- unname(kn_l2d_a4n_digests(x$snapshots[y$i])); saveRDS(x, pf(r, p, 1L))   # L2D-A4n fix1
  z <- comp(r); ok(failed(z, "dataset differs: population content hash of its run record") && sum(z$p$kind == "dataset") == sum(ds$population_id == p$population_id[1L]),   # L2D-A4n fix1
     sprintf("s1: a population made again with other content (its stored hashes follow): FAIL for each of its data sets [%s]", reason(z)))   # L2D-A4n fix1
  r <- variant(); f <- paste0(trf(r, ds, k), ".run.tsv"); x <- utils::read.delim(f, stringsAsFactors = FALSE); kt_write_tsv(x[x$item != "cmp:input_sha256:dataset", ], f)   # L2D-A4n fix1
  z <- comp(r); ok(failed(z, "truth differs: input hash"), "s1: a truth record without the input hash is not passed over")   # L2D-A4n fix1
  r <- variant(); f <- paste0(dsf(r, ds, k), ".run.tsv"); x <- utils::read.delim(f, stringsAsFactors = FALSE); kt_write_tsv(x[x$item != "cmp:population_content_md5", ], f)   # L2D-A4n fix1
  z <- comp(r); ok(failed(z, "dataset differs: population content hash"), "s1: a data set record without the population hash is not passed over")   # L2D-A4n fix1
  clean_variants()   # L2D-A4n fix1
}   # L2D-A4n fix1
   # L2D-A4n fix1
sec$links <- function() {   # L2D-A4n fix1
  t_ <- chain_tabs(); p <- t_$p; ds <- t_$ds   # L2D-A4n fix1
  add_links <- function(r) { tr <- normalizePath(file.path(M, r, "truths")); d <- file.path(tr, "truth", "lit2"); dir.create(d, recursive = TRUE)   # L2D-A4n fix1
    one <- basename(trf(r, ds, 1L)); two <- basename(trf(r, ds, 2L))   # L2D-A4n fix1
    stopifnot(file.symlink(file.path(tr, ds$generator[1L], one), file.path(d, one)), file.symlink(file.path(tr, ds$generator[1L]), file.path(tr, "truth", "all")))   # L2D-A4n fix1
    here_ <- setwd(d); on.exit(setwd(here_))   # a relative link, made from its own folder (the guard reads a link's target against the working folder)   # L2D-A4n fix1
    stopifnot(file.symlink(file.path("..", "..", ds$generator[2L], two), two))   # L2D-A4n fix1
    d }   # L2D-A4n fix1
  r <- variant(); z <- comp(r); ok(passed(z), "links: before the link step the records pass")   # L2D-A4n fix1
  add_links(r); z <- comp(r); ok(passed(z), sprintf("links: a repeat with links to truth files of the table (file links, absolute and relative, and a folder link) passes [%s]", reason(z)))   # L2D-A4n fix1
  g <- gate(r); ok(!is.na(g$v), sprintf("links: and the count gate runs after it (%s)", g$v))   # L2D-A4n fix1
  bad <- function(what, make) { r <- variant(); d <- add_links(r); z <- comp(r); before <- passed(z); make(r, d); z <- comp(r)   # L2D-A4n fix1
    ok(before && failed(z, "a result file without a table row"), sprintf("links: %s is refused (the links alone pass) [%s]", what, reason(z))) }   # L2D-A4n fix1
  bad("a link to a data set file", function(r, d) stopifnot(file.symlink(normalizePath(dsf(r, ds, 1L)), file.path(d, "x__truth.rds"))))   # L2D-A4n fix1
  bad("a copy of a truth file (not a link)", function(r, d) stopifnot(file.copy(trf(r, ds, 1L), file.path(d, "copy__truth.rds"))))   # L2D-A4n fix1
  bad("a link to nothing", function(r, d) stopifnot(file.symlink(file.path(d, "nothing.rds"), file.path(d, "dangling__truth.rds"))))   # L2D-A4n fix1
  bad("a link to a truth file of another label", function(r, d) stopifnot(file.symlink(normalizePath(trf(rd, ds, 1L)), file.path(d, "other__truth.rds"))))   # L2D-A4n fix1
  bad("a link to a truth file among the populations", function(r, d) stopifnot(file.symlink(normalizePath(trf(r, ds, 1L)), file.path(M, r, "populations", "x.rds"))))   # L2D-A4n fix1
  clean_variants()   # L2D-A4n fix1
}   # L2D-A4n fix1
   # L2D-A4n fix1
sec$exits <- function() {   # L2D-A4n fix1
  t_ <- chain_tabs(); p <- t_$p; ds <- t_$ds   # L2D-A4n fix1
  r <- variant(); z <- comp(r); ok(passed(z), "exits: unchanged records: exit 0")   # L2D-A4n fix1
  unlink(pf(r, p, 1L)); z <- comp(r); ok(z$st == 20L, sprintf("exits: completeness FAIL (a missed gate) is exit 20 (got %d)", z$st))   # L2D-A4n fix1
  r <- variant(); writeLines("not an R object", pf(r, p, 1L)); z <- comp(r); ok(z$st == 1L && !file.exists(z$v), sprintf("exits: completeness crash is exit 1 and leaves no verdict (got %d)", z$st))   # L2D-A4n fix1
  g <- gate(r); ok(g$st == 1L && is.na(g$v), "exits: and after the crash the count gate is refused, exit 1")   # L2D-A4n fix1
  clean_variants()   # L2D-A4n fix1
}   # L2D-A4n fix1

sec$seedreal <- function() {
  unit_env(); Sys.unsetenv("KN_CPL_DESIGN_DIR")
  kn_split_guard_start()
  seeds <- c(169101:169110, 169131:169140)
  cl <- kn_l2d_a4n_compare_lists()
  ok(identical(cl$stage_c$seeds, c(169001:169015, 169031:169040)) && identical(cl$m1$seeds, as.integer(165201:165215)), sprintf("comparison lists: stage C %d seeds and %d keys, stage M1 %d seeds and %d keys", length(cl$stage_c$seeds), length(cl$stage_c$keys), length(cl$m1$seeds), length(cl$m1$keys)))
  ok(isTRUE(kn_l2d_a4n_block_free(42L)), "block 42 is free (no id of the study's design tables on its replicates)")
  ck <- kn_l2d_cpl_seed_check(seeds)
  ok(nrow(ck$per_seed) == 20L && !any(ck$per_seed$hit), "the seed check of 169101 to 169110 and 169131 to 169140 finds no hit (register, stage C, stage M1, the study's design tables)")
  print(ck$summary, row.names = FALSE); tick("real seeds")
  Sys.setenv(KN_CPL_DESIGN_DIR = design_dir)
}

stand_in <- function() {
  recs <- readRDS(file.path(D, "records.rds"))$new
  calls <- new.env(); calls$evaluate <- 0L; calls$records <- 0L
  list(calls = calls,
       records = function(S, share, n_solve) { calls$records <- calls$records + 1L; recs[[(S %% 2L) + 1L]] },
       evaluate = function(fail) function(S, share, n_solve) { calls$evaluate <- calls$evaluate + 1L; list(S = S, pass = !(S %in% fail), reasons = if (S %in% fail) "unreachable" else character(0), bg_cpl = -0.5) })
}
# one full build with stand-ins; returns the output folder, the error text, the messages
full_run <- function(out, si, fail = integer(0), dd = design_dir, seeds_only = FALSE) {
  unlink(out, recursive = TRUE); msg <- character(0)
  e <- withCallingHandlers(err(kn_l2d_cpl_run(out, evaluate = si$evaluate(fail), records_of = si$records, design_dir = dd, path_check = FALSE, old_check = function(...) invisible(0L), seeds_only = seeds_only)),
                           message = function(m) { msg <<- c(msg, conditionMessage(m)); invokeRestart("muffleMessage") })
  list(out = out, error = e, msg = msg, files = if (dir.exists(out)) sort(list.files(out)) else character(0))
}

sec$seedhit <- function() {
  unit_env(); kn_l2d_cpl_load_kernel(); kn_split_guard_start(tables_dir = design_dir)
  si <- stand_in(); W <- file.path(D, "seedhit")
  z <- full_run(file.path(W, "clean"), si, seeds_only = TRUE)
  ok(!nzchar(z$error) && identical(z$files, "l2d_a4n_seed_check.tsv"), "without a change the check passes (--seeds-only writes its table only)")
  orig_cmp <- kn_l2d_a4n_compare_lists; orig_reg <- .kn_cpl_register
  cl <- orig_cmp(); reg <- orig_reg()
  kk <- function(S, kind) kn_l2d_cpl_keys(S)$seed[kn_l2d_cpl_keys(S)$kind == kind][1L]
  set_cmp <- function(which, part, value) { x <- cl; x[[which]][[part]] <- c(x[[which]][[part]], value); assign("kn_l2d_a4n_compare_lists", function(...) x, envir = globalenv()) }
  set_reg <- function(part, value) { x <- reg; x[[part]] <- c(x[[part]], value); assign(".kn_cpl_register", function() x, envir = globalenv()) }
  restore <- function() { assign("kn_l2d_a4n_compare_lists", orig_cmp, envir = globalenv()); assign(".kn_cpl_register", orig_reg, envir = globalenv()) }
  hit <- function(seed, change, what) {
    change()
    si$calls$evaluate <- 0L; si$calls$records <- 0L
    z <- full_run(file.path(W, "hit"), si)
    restore()
    ok(grepl(sprintf("STOP S-A4-1: the seed check hits 1 seed(s): %d.", seed), z$error, fixed = TRUE) && !dir.exists(z$out) && si$calls$evaluate == 0L && si$calls$records == 0L,
       sprintf("%s: stop, nothing written, no reserve taken [reason: %s]", what, substr(z$error, 1, 90)))
    tick(what)
  }
  hit(169101L, function() set_reg("hist_ls", 169101L), "(i) register, a base seed")
  hit(169102L, function() set_reg("old_landscape", kk(169102L, "comp")), "(i) register, a derived key")
  hit(169103L, function() set_cmp("stage_c", "seeds", 169103L), "(ii) stage C, a base seed")
  hit(169104L, function() set_cmp("stage_c", "keys", kk(169104L, "cpl")), "(ii) stage C, a derived key")
  hit(169105L, function() set_cmp("m1", "seeds", 169105L), "(iii) stage M1, a base seed")
  hit(169106L, function() set_cmp("m1", "keys", kk(169106L, "pop")), "(iii) stage M1, a derived key")
  hit(169131L, function() set_cmp("m1", "keys", 169131L), "(iii) a reserve that equals a derived key of stage M1")
  # empty comparison lists
  empty <- function(change, what) { change(); m <- err(kn_l2d_cpl_seed_check(c(169101:169110, 169131:169140), design_dir)); restore(); ok(grepl("empty comparison list", m, fixed = TRUE), sprintf("%s: a check that compares nothing fails [%s]", what, substr(m, 1, 80))) }
  empty(function() { x <- cl; x$m1$seeds <- integer(0); assign("kn_l2d_a4n_compare_lists", function(...) x, envir = globalenv()) }, "no stage M1 seed")
  empty(function() { x <- cl; x$stage_c$keys <- numeric(0); assign("kn_l2d_a4n_compare_lists", function(...) x, envir = globalenv()) }, "no stage C key")
  empty(function() assign("kn_l2d_a4n_compare_lists", function(...) list(), envir = globalenv()), "no list at all")
  empty(function() { x <- reg; x$hist_ls <- numeric(0); assign(".kn_cpl_register", function() x, envir = globalenv()) }, "an empty register")
  orig_count <- kn_l2d_cpl_design_count
  assign("kn_l2d_cpl_design_count", function(seeds, tables_dir = NULL, by_seed = FALSE) if (by_seed) data.frame(base_seed = seeds, ids_development = 0L, ids_sealed = 0L) else data.frame(n_seeds = length(seeds), ids_checked_development = 0L, ids_checked_sealed = 0L, ids_on_these_seeds_development = 0L, ids_on_these_seeds_sealed = 0L), envir = globalenv())
  m <- err(kn_l2d_a4n_block_free(42L, design_dir)); ok(grepl("empty comparison list", m, fixed = TRUE), "no id in the design tables: the block check fails")
  m <- err(kn_l2d_cpl_seed_check(169101L, design_dir)); ok(grepl("empty comparison list", m, fixed = TRUE), "no id in the design tables: the seed check fails")
  assign("kn_l2d_cpl_design_count", orig_count, envir = globalenv())
  keep <- L2DA4N$stagec_check; L2DA4N$stagec_check <<- keep[0L, ]
  stops(kn_l2d_a4n_old_check(design_dir, kn_l2d_cpl_read_design(design_dir), KN_CPL$share, 400L, table = file.path(M, "results_hpc", "l2d", "l2d_cpl_20261220", "tables", "l2d_cpl_landscapes.tsv")), "empty comparison list", "no old landscape to compare: the check fails")
  L2DA4N$stagec_check <<- keep
  # a block in use
  dd <- file.path(D, "design_block_used"); kn_split_guard_start(tables_dir = dd)
  si$calls$evaluate <- 0L; z <- full_run(file.path(W, "used"), si, dd = dd)
  ok(grepl("STOP S-A4-1: the block 42 is in use", z$error, fixed = TRUE) && !dir.exists(z$out) && si$calls$evaluate == 0L, "an id of a design table on a replicate of block 42: stop, nothing written, no other block")
}

sec$tables <- function() {
  unit_env(); kn_l2d_cpl_load_kernel(); kn_split_guard_start(tables_dir = design_dir)
  si <- stand_in(); W <- file.path(D, "tables"); slots <- 169101:169110
  cache <- kn_l2d_cpl_seed_check(c(slots, 169131:169140), design_dir)          # the seed check has its own section; here its clean result is reused
  orig <- kn_l2d_cpl_seed_check; assign("kn_l2d_cpl_seed_check", function(seeds, tables_dir = NULL, ...) cache, envir = globalenv())
  tabs_of <- function(out) lapply(KL2DC$files[c("landscapes", "populations", "record_days", "datasets")], function(f) kn_split_guard_start(file.path(out, f), tables_dir = design_dir))
  final_of <- function(tb) tb$landscapes$base_seed[match(1:10, tb$landscapes$slot)]
  six <- c("observation_designs.tsv", sort(unname(KL2DC$files[setdiff(names(KL2DC$files), "designs")])))
  # cap 0
  z <- full_run(file.path(W, "cap0"), si); tb <- tabs_of(z$out)
  ok(!nzchar(z$error) && setequal(z$files, six), paste("0 replaced: the tables are written", z$error))
  l <- tb$landscapes; p <- tb$populations; ds <- tb$datasets
  ok(identical(c(nrow(l), nrow(p), nrow(ds), nrow(tb$record_days)), c(100L, 100L, 900L, 10L)), "100 landscapes, 100 populations, 900 data sets, 10 rows of record days")
  f <- "first"
  ok(identical(c(sum(l$stage == f), sum(p$stage == f), sum(ds$stage == f)), c(20L, 20L, 180L)), "the first stage holds 20, 20, 180")
  ok(all(l$stage[1:20] == f) && all(p$stage[1:20] == f) && all(ds$stage[1:180] == f) && all(l$slot[l$stage == f] %in% 1:2), "first-stage rows first (slots 1 and 2)")
  ok(!any(as.logical(l$alfak)) && !any(l$cpl_level_id == "hng") && all(l$block_id == "CPL42") && all(p$generator == "abm_karst") && all(ds$generator == "abm_karst"), "alfak FALSE everywhere, no twin, block_id CPL42, ABM-Karst only")
  ok(identical(as.integer(p$task), seq_len(100L)) && identical(as.integer(ds$dataset_task), seq_len(900L)) && identical(as.integer(l$task), seq_len(100L)), "task numbers run 1 to n in table order")
  ok(identical(sort(unique(table(ds$base_seed, ds$cpl_level_id))), 18L), "18 data sets per base seed and level (both event conditions)")
  ok(all(tapply(p$pop_seed, p$base_seed, function(v) length(unique(v))) == 1L) && length(unique(p$pop_seed)) == 10L, "one population seed per base seed, shared by its ten conditions")
  nc <- tabs_of(z$out); nc <- kn_l2d_cpl_stage_subset(nc, "first")
  ok(identical(c(nrow(nc$landscapes), nrow(nc$populations), nrow(nc$datasets)), c(20L, 20L, 180L)) && isTRUE(kn_l2d_cpl_check(nc, upto = "first", path_check = FALSE)), "--stage first: 20, 20, 180 pass the check")
  ok(isTRUE(kn_l2d_cpl_check(tb, path_check = TRUE)), "every id passes kn_assert_dev_path in every file-name form")
  stops(kn_l2d_cpl_check(list(landscapes = l[-1L, ], populations = p[p$landscape_id != l$landscape_id[1L], ], record_days = tb$record_days, datasets = ds[ds$landscape_id != l$landscape_id[1L], ]), path_check = FALSE),
        "the row counts", "a missing landscape fails the count check")
  t1 <- tb; t1$landscapes$alfak[3L] <- TRUE; stops(kn_l2d_cpl_check(t1, path_check = FALSE), "an ABM-alfak or twin row", "an ABM-alfak row fails the check")
  t1 <- tb; t1$landscapes <- l[c(21:100, 1:20), ]; stops(kn_l2d_cpl_check(t1, path_check = FALSE), "first stage are not first", "first-stage rows out of order fail the check")
  stops(kn_l2d_cpl_run(z$out, evaluate = si$evaluate(integer(0)), records_of = si$records, design_dir = design_dir, path_check = FALSE, old_check = function(...) 0L), "never overwritten", "an existing output is refused")
  tick("cap 0")
  # cap 1, 2, reserves passed over, ascending order
  case <- function(name, fail, want, n_counted) {
    z <- full_run(file.path(W, name), si, fail = fail); tb <- tabs_of(z$out)
    named <- all(vapply(fail, function(s) any(grepl(sprintf("not used: seed %d ", s), z$msg, fixed = TRUE) & grepl("unreachable", z$msg, fixed = TRUE) & grepl("background cpl", z$msg, fixed = TRUE)), NA))
    ok(!nzchar(z$error) && identical(as.integer(final_of(tb)), as.integer(want)) && named && any(grepl(sprintf("%d counted towards the cap of 2", n_counted), z$msg, fixed = TRUE)) && nrow(tb$datasets) == 900L,
       sprintf("%s: passes, slots %s, the replaced seeds are named with reason and background", name, paste(want[want != slots], "in", which(want != slots), collapse = ", ")))
    sel <- utils::read.delim(file.path(z$out, "l2d_a4n_selection.tsv"), stringsAsFactors = FALSE); ok(all(fail %in% sel$seed[sel$kind != "ok"]), paste(name, ": the selection table holds them"))
    tick(name)
  }
  w <- slots; w[2L] <- 169131L; case("cap1", 169102L, w, 1L)
  w <- slots; w[2L] <- 169131L; w[4L] <- 169132L; case("cap2_ascending", c(169104L, 169102L), w, 2L)
  w <- slots; w[2L] <- 169132L; case("cap2_reserve_passed_over", c(169102L, 169131L), w, 2L)
  for (cs in list(list("cap3", c(169101L, 169102L, 169103L)), list("cap3_by_a_reserve", c(169102L, 169104L, 169131L)))) {
    z <- full_run(file.path(W, cs[[1L]]), si, fail = cs[[2L]])
    ok(grepl("STOP S-A4-1", z$error, fixed = TRUE) && identical(z$files, "l2d_a4n_selection.tsv"), sprintf("%s: stop, only the selection table is written [%s]", cs[[1L]], substr(z$error, 1, 90)))
    tick(cs[[1L]])
  }
  assign("kn_l2d_cpl_seed_check", orig, envir = globalenv())
  # unchanged against stage C's builder for one old (calibration) seed
  e <- stage_c_env(); recs <- readRDS(file.path(D, "records.rds")); S <- 160001L; design <- kn_l2d_cpl_read_design(design_dir)
  a <- kn_l2d_cpl_keys(c(S, 169101L)); b <- e$kn_l2d_cpl_keys(c(S, 169101L))
  ok(identical(a[order(a$key), c("kind", "S", "key", "seed")], b[order(b$key), c("kind", "S", "key", "seed")]) || identical(sort(a$key), sort(b$key)) && identical(a$seed[order(a$key)], b$seed[order(b$key)]), "keys and derived seeds are stage C's")
  ok(identical(kn_l2d_cpl_t0(S, design), e$kn_l2d_cpl_t0(S, design)) && identical(kn_l2d_cpl_end_day(30), e$kn_l2d_cpl_end_day(30)) && identical(kn_l2d_cpl_pop_seed(S, "abm_karst"), e$kn_l2d_cpl_pop_seed(S, "abm_karst")), "T0, end day and population seed are stage C's")
  ok(identical(KL2DC$levels, e$KL2DC$levels) && identical(KL2DC$rate_id, e$KL2DC$rate_id) && identical(formals(kn_l2d_cpl_seed_records)[c("share", "region_W", "n_solve")], formals(e$kn_l2d_cpl_seed_records)[c("share", "region_W", "n_solve")]) && identical(KL2DC$days_after_t0, e$KL2DC$days_after_t0),
     "levels, rate, share, region, solve size and days after T0 are stage C's")
  r1 <- recs$new[[1L]]$rows; r2 <- recs$c[[1L]]$rows; r2 <- r2[r2$cpl_level_id != "hng", ]
  ok(identical(`rownames<-`(r1, NULL), `rownames<-`(r2[match(r1$cpl_level_id, r2$cpl_level_id), ], NULL)) && identical(recs$new[[1L]]$event, recs$c[[1L]]$event), "the seed's records (five levels, event) equal stage C's")
  seeds <- c(160001L, 160002L)
  t_new <- kn_l2d_cpl_build_tables(recs$new, list(final = seeds, block = 42L), design, check_counts = FALSE, path_check = FALSE)
  t_old <- e$kn_l2d_cpl_build_tables(recs$c, list(final = seeds, alfak = seeds, block = 41L), design, check_counts = FALSE, path_check = FALSE)
  same_cols <- function(n, o, id, cols) { m <- match(n[[id]], o[[id]]); !anyNA(m) && all(cols %in% names(n)) && all(cols %in% names(o)) && all(vapply(cols, function(c) identical(as.vector(n[[c]]), as.vector(o[[c]][m])), NA)) }
  cl <- setdiff(names(t_new$landscapes), c("task", "set", "block_id", "slot", "replicate", "alfak", "stage", "purpose"))
  ok(same_cols(t_new$landscapes, t_old$landscapes, "landscape_id", cl), sprintf("landscape table: %d columns of every row equal stage C's (all but task, block id, replicate, alfak, stage)", length(cl)))
  ok(same_cols(t_new$datasets, t_old$datasets, "dataset_id", c("design_id", "train_days", "target_days", "cutoff_day", "t0", "depth", "interval_days", "beta", "group", "cpl_level", "days_id")) && nrow(t_new$datasets) == sum(t_old$datasets$generator == "abm_karst" & t_old$datasets$cpl_level_id != "hng"),
     "data sets: the nine designs, their days, depths and beta equal stage C's on every ABM-Karst row but the twin's")
  ok(same_cols(t_new$populations, t_old$populations, "population_id", c("pop_seed", "beta", "t0", "end_day", "days_id")) && identical(`rownames<-`(t_new$record_days[, c("base_seed", "t0", "end_day", "record_days")], NULL), `rownames<-`(t_old$record_days[, c("base_seed", "t0", "end_day", "record_days")], NULL)), "populations and record days equal stage C's")
  # labels
  for (lab in c("l2d_cpl_20261220", "l2d_a4cpl_20261223", "l2d_20261217b", "l2d_s3_20261218", "l2d_a4new_2026", "l2d_a4new_20261224_b"))
    stops(kn_l2d_a4n_assert_out(file.path(D, "results_hpc", "l2d", lab, "tables")), "is not under a label", paste("output under", lab, "is refused"))
  stops(kn_l2d_a4n_assert_out(file.path(D, "results_hpc", "l2d", "l2d_a4new_20261224", "..", "l2d_cpl_20261220")), "is not under a label", "a .. out of the label is refused")
  ok(identical(err(kn_l2d_a4n_assert_out(file.path(D, "results_hpc", "l2d", "l2d_a4new_20261224", "tables"))), ""), "output under a label of this stage passes")
  stops(kn_l2d_cpl_run(file.path(D, "other"), block = 41L), "runs the block 42 only", "block 41 is refused")
}

sec$countfn <- function() {
  unit_env()
  lab <- function(x) paste(x, collapse = "."); k0 <- lab(rep(2L, 22)); k1 <- lab(c(3L, rep(2L, 21))); far <- lab(c(4L, 4L, 4L, rep(2L, 19)))
  mk <- function(counts, scored = c(TRUE, TRUE, TRUE), nodes = counts) {
    cn <- 60; counts <- as.matrix(counts)
    list(ds = list(dataset_id = "x", counts = counts, days = c(49, cn), cutoff_day = cn, scored_forecast = stats::setNames(scored, c("71", "86", "130"))),
         truth = list(nodes = data.frame(karyotype = rownames(nodes), count_t0 = nodes[, 1L], count_t1 = nodes[, 2L], stringsAsFactors = FALSE)))
  }
  m <- function(...) { x <- rbind(...); colnames(x) <- c("t0", "t1"); x }
  u <- function(z) kn_l2d_a4n_usable(z$ds, z$truth)
  cnd <- function(r) unlist(r[1L, c("c_valid", "c_cells", "c_start", "c_domain", "usable")])
  want <- function(v) stats::setNames(v, c("c_valid", "c_cells", "c_start", "c_domain", "usable"))
  good <- mk(`rownames<-`(m(c(100, 80), c(0, 20)), c(k0, k1)))
  ok(identical(cnd(u(good)), want(c(TRUE, TRUE, TRUE, TRUE, TRUE))), "a data set that meets the four conditions is usable")
  ok(identical(cnd(u(mk(good$ds$counts, scored = c(FALSE, FALSE, FALSE)))), want(c(FALSE, TRUE, TRUE, TRUE, FALSE))), "condition 1 alone (no valid truth on any day): unusable")
  ok(u(mk(good$ds$counts, scored = c(FALSE, FALSE, TRUE)))$usable, "valid truth on one of the three days is enough")
  orig_rd <- kn_e2_Rd
  few <- mk(`rownames<-`(m(c(4, 4), c(0, 3)), c(k0, k1)))
  ok(identical(cnd(u(few)), want(c(TRUE, FALSE, FALSE, TRUE, FALSE))), "no karyotype with 10 training cells: unusable (R_d is then empty, so condition 3 fails with it)")
  assign("kn_e2_Rd", function(counts, ...) rownames(counts), envir = globalenv())
  ok(identical(cnd(u(few)), want(c(TRUE, FALSE, TRUE, TRUE, FALSE))), "condition 2 alone (R_d replaced by a stand-in that holds the start cells): unusable")
  assign("kn_e2_Rd", orig_rd, envir = globalenv())
  away <- mk(`rownames<-`(m(c(50, 0), c(0, 5)), c(k0, far)))
  ok(identical(cnd(u(away)), want(c(TRUE, TRUE, FALSE, TRUE, FALSE))), "condition 3 alone (the start cell is not in R_d): unusable")
  orig_dom <- kn_cpl_domain
  assign("kn_cpl_domain", function(counts, ...) list(labels = far), envir = globalenv())
  ok(identical(cnd(u(good)), want(c(TRUE, TRUE, TRUE, FALSE, FALSE))) && !u(good)$start_cell_in_domain, "condition 4 alone (domain replaced by a stand-in without a training cell): unusable")
  assign("kn_cpl_domain", orig_dom, envir = globalenv())
  ok(!u(list(ds = list(dataset_id = "x", counts = NULL, cutoff_day = 60), truth = NULL))$usable && u(list(ds = list(dataset_id = "x", counts = NULL, cutoff_day = 60), truth = NULL))$no_counts, "a data set without counts is unusable and counted as such")
  stops(kn_l2d_a4n_usable(good$ds, NULL), "no truth object", "no truth object though there are counts: a stop")
  bad <- good; bad$ds$scored_forecast <- bad$ds$scored_forecast[1:2]; stops(u(bad), "no forecast flag", "a day without a forecast flag: a stop")
  # the gate over the bases: 10 bases, 5 levels, 18 data sets each
  lv <- L2DA4N$levels
  rows <- function(n_bases) {      # n_bases: named by level, the number of bases with 3 usable data sets (the others have 2)
    do.call(rbind, lapply(lv, function(v) do.call(rbind, lapply(1:10, function(b) {
      nu <- if (b <= n_bases[[v]]) 3L else 2L
      data.frame(dataset_id = sprintf("%s_%d_%d", v, b, 1:18), base_seed = 169100L + b, level_id = v, usable = 1:18 <= nu, no_counts = FALSE, c_valid = 1:18 <= nu, c_cells = TRUE, c_start = TRUE, c_domain = TRUE,
                 valid_11 = 1:18 <= nu, valid_26 = FALSE, valid_70 = FALSE, start_cell_in_domain = TRUE, stringsAsFactors = FALSE)
    }))))
  }
  six <- stats::setNames(rep(6L, 5L), lv)
  res <- kn_l2d_a4n_count_tables(rows(six), n_per = 18L)
  ok(res$pass && all(res$levels$bases_counted == 6L) && all(res$levels$bases == 10L) && all(res$levels$no_valid_truth == res$levels$datasets - res$levels$usable), "6 of 10 bases with 3 usable data sets passes at every level; reason counts given")
  f5 <- six; f5[["p0p00"]] <- 5L; res <- kn_l2d_a4n_count_tables(rows(f5), n_per = 18L)
  ok(!res$pass && identical(res$missed, "p0p00"), "5 of 10 stops and names the level")
  stops(kn_l2d_a4n_count_tables(rows(six)[0L, ], n_per = 18L), "no data set", "no data set at all stops")
  stops(kn_l2d_a4n_count_tables(rows(six)[-1L, ], n_per = 18L), "17 data sets, 18 expected", "a base with a data set short stops")
  stops(kn_l2d_a4n_count_tables(rbind(rows(six), rows(six)[1L, ]), n_per = 18L), "counted twice", "a data set twice stops")
  x <- rows(six); x <- x[x$base_seed <= 169105L, ]; stops(kn_l2d_a4n_count_tables(x, n_per = 18L), "fewer than the 6", "fewer base seeds than the gate asks for stops")
  x <- rows(six); set.seed(1); ok(identical(kn_l2d_a4n_count_tables(x[sample(nrow(x)), ], n_per = 18L)$levels, kn_l2d_a4n_count_tables(x, n_per = 18L)$levels), "the order of the rows does not matter (joined by id)")
}

sec$globals <- function() {
  suppressPackageStartupMessages(library(codetools))
  unit_env()
  for (f in c("kn_l2d_a4n_population_task.R", "kn_l2d_a4n_dataset_task.R", "kn_l2d_a4n_truth_task.R", "kn_l2d_a4n_qualify_Ver2.R", "kn_qualify.R")) sys.source(file.path(study, "R", f), envir = globalenv())   # L2D-A4n fix1
  miss <- character(0); n <- 0L
  for (f in file.path(study, "R", c("kn_l2d_a4n_settings.R", "kn_l2d_a4n_settings_Ver2.R", "kn_l2d_a4n_task_common.R", "kn_l2d_a4n_tables.R", "kn_l2d_a4n_population_task.R", "kn_l2d_a4n_dataset_task.R", "kn_l2d_a4n_truth_task.R", "kn_l2d_a4n_qualify_Ver2.R", "kn_l2d_a4n_complete_Ver2.R", "kn_l2d_a4n_count_gate_Ver2.R"))) {   # L2D-A4n fix1
    for (ex in parse(f, keep.source = FALSE)) if (is.call(ex) && identical(ex[[1L]], as.name("<-")) && is.call(ex[[3L]]) && identical(ex[[3L]][[1L]], as.name("function"))) {
      name <- as.character(ex[[2L]]); n <- n + 1L
      g <- findGlobals(eval(ex[[3L]], globalenv()), merge = FALSE)
      for (v in c(g$functions, g$variables)) if (!exists(v, envir = globalenv()) && !v %in% c("rv_cpl_parts_cpp", "kn_cpl_sums_cpp")) miss <- c(miss, paste0(basename(f), ":", name, " -> ", v))
    }
  }
  if (length(miss)) cat(paste("    ", unique(miss), collapse = "\n"), "\n")
  ok(n > 30L && !length(miss), sprintf("findGlobals: %d functions of this stage's R files, %d names that are not defined", n, length(unique(miss))))
}

if (!length(sections) || !all(sections %in% names(sec))) stop("usage: test_l2d_a4n_data_Ver2.R SECTION [SECTION ...]; sections: ", paste(names(sec), collapse = " "), call. = FALSE)   # L2D-A4n fix1
for (s in sections) {
  cat("== section", s, "\n")
  e <- tryCatch({ sec[[s]](); "" }, error = function(e) conditionMessage(e))
  if (nzchar(e)) { cat("FAIL section", s, "ended with an error:", e, "\n"); fails <- fails + 1L }
}
cat(sprintf("\nsections %s: %d passed, %d failed (%.0f s)\n", paste(sections, collapse = " "), passes, fails, proc.time()[["elapsed"]] - t_start))
quit(status = if (fails == 0L) 0L else 1L)
