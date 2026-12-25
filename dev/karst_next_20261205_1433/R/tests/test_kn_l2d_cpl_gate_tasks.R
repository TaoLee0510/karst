# test_kn_l2d_cpl_gate_tasks.R -- step C.7t of line L2d (stage C): the maker of the gates' task tables, R/kn_l2d_cpl_gate_tasks.R, and the mode gate_tasks of
# hpc/l2d_cpl_job_submit_Ver3.sh and hpc/l2d_cpl_job_Ver3.sh.
#
#   Rscript R/tests/test_kn_l2d_cpl_gate_tasks.R [--no-gate] [--reuse DIR]
#
#   --no-gate   skip section 6 (it builds the two simulator libraries, about two minutes; take the line's Mac lock results_local/l2d_mac_r_lock for a full run)
#   --reuse DIR a folder with code_old, lib_old, code_new, lib_new of an earlier run of section 6
# Scratch: results_local/l2d_cpl_gt/ (KN_GT_SCRATCH names another; it must lie under the study folder; removed by the caller afterwards).
#
# Every table here is SYNTHETIC: made-up ids (base seeds 990001 and up), made-up design tables with a `split` column (development and sealed rows), made-up population
# files. No table of the study with a `split` column is read by this test itself: the maker reads synthetic design tables through the guard (--design-dir); the gate
# scripts of section 6 start the guard on the study's own design tables, which only the guard reads (the made-up ids are not in them). No real data.
# Sections: 1 files and syntax; 2 the maker in process (guard, development rows only, the rule, the tables); 3 refusals; 4 the maker in a fresh process; 5 the output
# read by the old-path gate (modes values and population) and the law gate in fresh processes; 6 the job mode and the submit script (a made-up study folder with a
# fake env.sh and a fake sbatch); 7 findGlobals; 8 diff_marked() of the two Ver3 scripts; 9 the static checks.
args_ <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args_[grep("^--file=", args_)])))
study <- normalizePath(file.path(here, "..", ".."))
targs <- commandArgs(trailingOnly = TRUE)
no_gate <- "--no-gate" %in% targs
reuse <- if ("--reuse" %in% targs) normalizePath(targs[match("--reuse", targs) + 1L]) else Sys.getenv("KN_CPL_TEST_DIR", "")
scratch <- Sys.getenv("KN_GT_SCRATCH", file.path(study, "results_local", "l2d_cpl_gt")); dir.create(scratch, recursive = TRUE, showWarnings = FALSE)
scratch <- normalizePath(scratch)
stopifnot(startsWith(scratch, study))
rel_study <- function(p) sub(paste0("^", study, "/"), "", normalizePath(p, mustWork = FALSE))
Sys.setenv(KN_STUDY = study)
rscript <- file.path(R.home("bin"), "Rscript")
sub_env <- c(paste0("KN_STUDY=", study), paste0("KN_ALLOW=", normalizePath(tempdir())))
n_ok <- 0L; fails <- 0L
ok <- function(cond, msg) { if (isTRUE(cond)) { n_ok <<- n_ok + 1L; cat("PASS", msg, "\n") } else { fails <<- fails + 1L; cat("FAIL", msg, "\n") } }
sha_of <- function(f) digest::digest(file = f, algo = "sha256", serialize = FALSE)
run_in <- function(dir, cmd, a, env = character(0)) {
  old <- setwd(dir); on.exit(setwd(old))
  o <- suppressWarnings(system2(cmd, a, env = env, stdout = TRUE, stderr = TRUE)); list(status = if (is.null(attr(o, "status"))) 0L else attr(o, "status"), out = o)
}
errmsg <- function(expr) tryCatch({ force(expr); NA_character_ }, error = function(e) conditionMessage(e))

# the guard first (rule 1: guard, then the sources); the tool under test after it
source(file.path(study, "R", "kn_split_guard.R"))
source(file.path(study, "R", "kn_l2d_cpl_gate_tasks.R"))
conds <- KN_GT$conditions

# ============================================================ 1 ====================================================================================================
cat("== 1. files and syntax ==\n")
new_files <- c("R/kn_l2d_cpl_gate_tasks.R", "hpc/l2d_cpl_job_submit_Ver3.sh", "hpc/l2d_cpl_job_Ver3.sh")
ok(all(file.exists(file.path(study, new_files))), "the three new files exist")
ok(all(vapply(file.path(study, new_files[2:3]), function(f) identical(as.integer(system2("bash", c("-n", shQuote(f)))), 0L), NA)), "the two Ver3 scripts pass `bash -n`")
ok(identical(length(KN_GT$conditions), 8L) && setequal(KN_GT$conditions, c("G-w0p2", "G-w0p4", "G-w0p8", "G-w1p6", "MG-J3-P4-g", "MG-J3-global", "MD-J3P4g-chr-x2", "MD-G0p8-iso-x2")), "the eight conditions are those of note 11.0")

# ============================================================ fixtures ==============================================================================================
# A made-up design: the 8 conditions and two decoy conditions; per condition 6 development and 3 sealed landscapes; populations per landscape (see below).
rank_of <- function(cn, seed) digest::digest(sprintf("cpl|gate_tasks|%s|S%d", cn, as.integer(seed)), algo = "sha256", serialize = FALSE)
pid_of <- function(g, lid, rate) sprintf("%s__%s__%s", g, lid, rate)
mk_fixture <- function(name, shuffle = FALSE, put_file = NULL, drop_alfak = FALSE, sealed_decoy = TRUE) {
  root <- file.path(scratch, name); unlink(root, recursive = TRUE); dir.create(file.path(root, "design", "tables"), recursive = TRUE)
  dev <- 990001:990006; sealed <- c(995001:995002, 995003)
  ls <- list(); ps <- list()
  alfak_seeds <- {                                  # MG-J3-P4-g: only the two landscapes of the HIGHEST rank have a lit2 population of the second simulator
    o <- dev[order(vapply(dev, function(s) rank_of("MG-J3-P4-g", s), ""))]; if (drop_alfak) integer(0) else utils::tail(o, 2L)
  }
  for (cn in c(conds, "G-w0p3", "MF-A-c1")) {
    sd <- if (cn == "G-w0p2" && sealed_decoy) {       # a sealed landscape whose rank is lower than every development rank: it would be chosen if sealed rows were read
      lo <- min(vapply(dev, function(s) rank_of(cn, s), "")); s <- 995001L; while (!(rank_of(cn, s) < lo)) s <- s + 1L; c(995001:995002, s)
    } else sealed
    for (s in dev) ls[[length(ls) + 1L]] <- data.frame(landscape_id = sprintf("%s__S%d", cn, s), condition_id = cn, base_seed = s, split = "development", alfak = cn == "MG-J3-P4-g" && s %in% alfak_seeds, stringsAsFactors = FALSE)
    for (s in sd) ls[[length(ls) + 1L]] <- data.frame(landscape_id = sprintf("%s__S%d", cn, s), condition_id = cn, base_seed = s, split = "sealed", alfak = FALSE, stringsAsFactors = FALSE)
    for (s in c(dev, sd)) {
      lid <- sprintf("%s__S%d", cn, s); sp <- if (s %in% dev) "development" else "sealed"
      gens <- c("abm_karst", if (cn == "MG-J3-P4-g" && s %in% alfak_seeds) "abm_alfak")
      for (g in gens) ps[[length(ps) + 1L]] <- data.frame(population_id = pid_of(g, lid, "lit2"), generator = g, landscape_id = lid, condition_id = cn, rate_id = "lit2", split = sp, base_seed = s, stringsAsFactors = FALSE)
    }
  }
  L <- do.call(rbind, ls); P <- do.call(rbind, ps)
  if (shuffle) { set.seed(5); L <- L[sample(nrow(L)), ]; P <- P[sample(nrow(P)), ] }
  D <- data.frame(dataset_id = paste0(P$population_id, "__d1"), population_id = P$population_id, split = P$split, stringsAsFactors = FALSE)
  B <- data.frame(bias_dataset_id = paste0(P$population_id, "__b1"), fair_dataset_id = paste0(P$population_id, "__f1"), population_id = P$population_id, split = P$split, stringsAsFactors = FALSE)
  wr <- function(x, f) utils::write.table(x, file.path(root, "design", "tables", f), sep = "\t", quote = FALSE, row.names = FALSE)
  wr(L, "landscapes.tsv"); wr(P, "populations.tsv"); wr(D, "datasets.tsv"); wr(B, "datasets_bias.tsv")
  if (!is.null(put_file)) kn_split_guard_start(tables_dir = file.path(root, "design", "tables"))   # copying files goes through the guard's wrapped readers: its lookup must be this fixture's (made-up) one
  pop_root <- file.path(root, "results", "populations")
  for (i in seq_len(nrow(P))) if (P$split[i] == "development") {       # sealed populations get no file
    f <- file.path(pop_root, P$generator[i], paste0(P$population_id[i], ".rds")); dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE)
    if (is.null(put_file)) saveRDS(list(landscape = list(family = "stub")), f) else put_file(f, P$generator[i])
    writeLines("item\tvalue\nstatus\tcomplete", paste0(f, ".run.tsv"))
  }
  list(root = root, design = file.path(root, "design", "tables"), pop_root = rel_study(pop_root), L = L, P = P)
}
expect_pick <- function(fx, cn) {                 # independent of the code under test: the development candidates, the smallest SHA-256
  L <- fx$L[fx$L$condition_id == cn & fx$L$split == "development", ]
  if (cn == "MG-J3-P4-g") L <- L[vapply(L$landscape_id, function(l) all(c("abm_karst", "abm_alfak") %in% fx$P$generator[fx$P$landscape_id == l & fx$P$rate_id == "lit2"]), NA), ]
  L$landscape_id[order(vapply(L$base_seed, function(s) rank_of(cn, s), ""))[1L]]
}

# ============================================================ 2 ====================================================================================================
cat("== 2. the maker in process: the guard, development rows only, the rule, the tables ==\n")
fx <- mk_fixture("fx_a")
out_a <- file.path(fx$root, "out")
cap <- utils::capture.output(res <- kn_gt_run(out_a, study, pop_root = fx$pop_root, design_dir = fx$design, self = file.path(study, "R", "kn_l2d_cpl_gate_tasks.R")))
tk <- utils::read.delim(file.path(out_a, "gate_tasks.tsv"), stringsAsFactors = FALSE, quote = "", comment.char = "")
ok(kn_split_guard_active(), "the split guard is active after the run (the tables were read through kn_split_guard_start)")
ok(identical(names(tk), c("check", "task_id", "condition_id", "landscape_id", "split", "file")) && nrow(tk) == 10L && sum(tk$check == "landscape") == 8L && sum(tk$check == "population") == 2L,
   "gate_tasks.tsv: the columns check, task_id, condition_id, landscape_id, split, file; 8 landscape rows and 2 population rows")
ok(setequal(tk$condition_id[tk$check == "landscape"], conds) && anyDuplicated(tk$task_id) == 0L && all(tk$condition_id[tk$check == "population"] == "MG-J3-P4-g") &&
     setequal(tk$task_id[tk$check == "population"], c("P_abm_karst", "P_abm_alfak")), "one landscape row per condition of 11.0; the two population rows are MG-J3-P4-g, one per simulator")
sealed_ids <- c(fx$L$landscape_id[fx$L$split == "sealed"], fx$P$population_id[fx$P$split == "sealed"], paste0(fx$P$population_id[fx$P$split == "sealed"], c("__d1", "__b1", "__f1")))
ok(all(tk$split == "development") && !any(tk$landscape_id %in% sealed_ids) && !any(vapply(sealed_ids, function(s) any(grepl(s, tk$file, fixed = TRUE)), NA)), "every row is development; no sealed landscape or population id in the table or in a path")
ok(all(tk$landscape_id %in% fx$L$landscape_id[fx$L$split == "development"]) && all(file.exists(file.path(study, tk$file))) && all(file.exists(file.path(study, paste0(tk$file, ".run.tsv")))) &&
     !any(startsWith(tk$file, "/")), "every landscape is a development landscape; every file and its run record exist; no path is absolute")
exp <- vapply(conds, function(cn) expect_pick(fx, cn), "")
ok(identical(unname(tk$landscape_id[tk$check == "landscape"][match(conds, tk$condition_id[tk$check == "landscape"])]), unname(exp)), "the chosen landscape of each condition is the development candidate with the smallest SHA-256 of cpl|gate_tasks|<condition>|S<base seed>")
lo_sealed <- fx$L[fx$L$condition_id == "G-w0p2" & fx$L$split == "sealed", ]
naive_all <- fx$L$landscape_id[fx$L$condition_id == "G-w0p2"][order(vapply(fx$L$base_seed[fx$L$condition_id == "G-w0p2"], function(s) rank_of("G-w0p2", s), ""))[1L]]
ok(naive_all %in% lo_sealed$landscape_id && !(tk$landscape_id[tk$condition_id == "G-w0p2" & tk$check == "landscape"] %in% lo_sealed$landscape_id), "a sealed landscape of G-w0p2 has the lowest rank of all rows, and the maker still takes a development one (sealed rows are not read)")
mg <- fx$L[fx$L$condition_id == "MG-J3-P4-g" & fx$L$split == "development", ]
low_all <- mg$landscape_id[order(vapply(mg$base_seed, function(s) rank_of("MG-J3-P4-g", s), ""))[1L]]
pl <- tk$landscape_id[tk$check == "population"]
ok(length(unique(pl)) == 1L && pl[1L] != low_all && all(c("abm_karst", "abm_alfak") %in% fx$P$generator[fx$P$landscape_id == pl[1L] & fx$P$rate_id == "lit2"]),
   "MG-J3-P4-g: the lowest-rank landscape has no lit2 population of the second simulator and is passed over; the chosen one has both")
ok(all(grepl("__lit2.rds$", tk$file[tk$check == "population"])) && grepl("^.*/abm_karst/abm_karst__", tk$file[tk$task_id == "P_abm_karst"]) && grepl("/abm_alfak/abm_alfak__", tk$file[tk$task_id == "P_abm_alfak"]),
   "the population rows are <root>/<generator>/<population id>.rds at lit2")
fx2 <- mk_fixture("fx_b", shuffle = TRUE); out_b <- file.path(fx2$root, "out")
cap2 <- utils::capture.output(kn_gt_run(out_b, study, pop_root = fx2$pop_root, design_dir = fx2$design, self = file.path(study, "R", "kn_l2d_cpl_gate_tasks.R")))
t2 <- utils::read.delim(file.path(out_b, "gate_tasks.tsv"), stringsAsFactors = FALSE, quote = "", comment.char = "")
ok(identical(tk$landscape_id, t2$landscape_id) && identical(tk$task_id, t2$task_id), "the same rows come out when the design tables are shuffled (no dependence on row order)")
po <- .kn_gt_pop_order(data.frame(population_id = c("p4", "p3", "p2", "p1"), generator = c("abm_alfak", "abm_karst", "abm_karst", "abm_alfak"), rate_id = c("lit2", "lit1", "lit2", "lit1"), stringsAsFactors = FALSE))
ok(identical(po$population_id, c("p2", "p3", "p4", "p1")), "the order of a landscape's populations: abm_karst before abm_alfak, lit2 before the other rates")
man <- utils::read.delim(file.path(out_a, "gate_tasks_manifest.tsv"), stringsAsFactors = FALSE, quote = "", comment.char = "")
ok(man$sha256[man$item == "gate_tasks.tsv rows"] == sha_of(file.path(out_a, "gate_tasks.tsv")) && man$sha256[man$item == "script"] == sha_of(file.path(study, "R", "kn_l2d_cpl_gate_tasks.R")) &&
     all(man$sha256[startsWith(man$item, "design/")] == vapply(KN_GT$design_tables, function(f) sha_of(file.path(fx$design, f)), "")), "the manifest holds the tables' sha256, the script's and the four design tables'")
ok(!any(vapply(tk$landscape_id, function(l) any(grepl(l, unlist(man), fixed = TRUE)), NA)) && sum(grepl("of 6$", man$value[startsWith(man$item, "candidates/")])) == 8L, "the manifest holds counts per condition and no landscape or population id")
ok(any(grepl("kn_l2d_cpl_gate_tasks: 8 conditions", cap)) && !any(vapply(c(tk$landscape_id, basename(tk$file)), function(s) any(grepl(s, cap, fixed = TRUE)), NA)), "what the maker prints is counts and a hash; no landscape or population id")
# the guard refuses a sealed id in a path and a table whose labels contradict the design tables
ok(inherits(tryCatch(kn_assert_dev_path(file.path(fx$pop_root, "abm_karst", paste0(fx$P$population_id[fx$P$split == "sealed"][1L], ".rds"))), error = function(e) e), "kn_sealed_split_read"), "made to fail: a path with a sealed population id is refused by the guard")

# ============================================================ 3 ====================================================================================================
cat("== 3. refusals ==\n")
fresh <- function(nm, ...) mk_fixture(nm, ...)
go <- function(fx, out = file.path(fx$root, "o"), ...) kn_gt_run(out, study, pop_root = fx$pop_root, design_dir = fx$design, ...)
quiet <- function(expr) { r <- NULL; utils::capture.output(r <- errmsg(expr)); r }
# a chosen file absent
f3 <- fresh("fx_r1"); ch <- tk$file[tk$task_id == "L_G-w0p4"]; ch3 <- sub(fx$pop_root, f3$pop_root, ch, fixed = TRUE); unlink(file.path(study, ch3))
m <- quiet(go(f3)); ok(!is.na(m) && grepl(basename(ch3), m, fixed = TRUE) && grepl("absent", m), "an absent stored population stops the maker and names the file")
ok(!dir.exists(file.path(f3$root, "o")) || !length(list.files(file.path(f3$root, "o"))), "nothing is written when a file is absent")
# the run record absent, and two absent at once
f3 <- fresh("fx_r2"); ch3 <- sub(fx$pop_root, f3$pop_root, tk$file[tk$task_id == "L_G-w1p6"], fixed = TRUE); unlink(file.path(study, paste0(ch3, ".run.tsv")))
ch3b <- sub(fx$pop_root, f3$pop_root, tk$file[tk$task_id == "P_abm_alfak"], fixed = TRUE); unlink(file.path(study, ch3b))
m <- quiet(go(f3)); ok(!is.na(m) && grepl(paste0(basename(ch3), ".run.tsv"), m, fixed = TRUE) && grepl(basename(ch3b), m, fixed = TRUE), "an absent run record and a second absent file are both named (every absent file, not the first only)")
# no development landscape for a condition; landscapes without a population; no second-simulator population at all
f3 <- fresh("fx_r3"); utils::write.table(f3$L[f3$L$condition_id != "MG-J3-global", ], file.path(f3$design, "landscapes.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
m <- quiet(go(f3)); ok(!is.na(m) && grepl("MG-J3-global", m) && grepl("no development landscape", m), "a condition without a development landscape is refused and named")
f3 <- fresh("fx_r4"); utils::write.table(f3$P[f3$P$condition_id != "G-w0p8", ], file.path(f3$design, "populations.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
m <- quiet(go(f3)); ok(!is.na(m) && grepl("G-w0p8", m) && grepl("development population", m), "a condition whose landscapes have no development population is refused and named")
f3 <- fresh("fx_r5", drop_alfak = TRUE); m <- quiet(go(f3)); ok(!is.na(m) && grepl("MG-J3-P4-g", m) && grepl("both simulators", m), "MG-J3-P4-g without a lit2 population of the second simulator is refused")
# missing column; no split column; design table absent
f3 <- fresh("fx_r6"); x <- f3$L; x$base_seed <- NULL; utils::write.table(x, file.path(f3$design, "landscapes.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
m <- quiet(go(f3)); ok(!is.na(m) && grepl("base_seed", m), "a design table without a needed column is refused and the column named")
f3 <- fresh("fx_r7"); x <- f3$P; x$split <- NULL; utils::write.table(x, file.path(f3$design, "populations.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
m <- quiet(go(f3)); ok(!is.na(m) && grepl("no `split` column", m), "a design table without a `split` column is refused by the guard")
f3 <- fresh("fx_r8"); unlink(file.path(f3$design, "datasets_bias.tsv")); m <- quiet(go(f3)); ok(!is.na(m) && grepl("design table not found", m), "an absent design table is refused by the guard")
# the labels contradict the design tables: a development landscape whose id is sealed in populations.tsv
f3 <- fresh("fx_r9"); x <- f3$P; k <- which(x$split == "development" & x$landscape_id == "G-w0p4__S990001")[1L]; x$split[k] <- "sealed"; utils::write.table(x, file.path(f3$design, "populations.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
m <- quiet(go(f3)); ok(!is.na(m) && grepl("sealed id", m), "a landscape labelled development in one table and sealed in another is refused (sealed wins)")
# output exists, bad roots
f3 <- fresh("fx_r10"); dir.create(file.path(f3$root, "o")); writeLines("x", file.path(f3$root, "o", "gate_tasks.tsv")); m <- quiet(go(f3)); ok(!is.na(m) && grepl("nothing is overwritten", m), "an existing output file is never overwritten")
f3 <- fresh("fx_r11"); ok(grepl("relative path", quiet(kn_gt_run(file.path(f3$root, "o"), study, pop_root = "/abs/place", design_dir = f3$design))) && grepl("relative path", quiet(kn_gt_run(file.path(f3$root, "o"), study, pop_root = "a/../b", design_dir = f3$design))),
                           "an absolute --pop-root and one with .. are refused")
m <- quiet(kn_gt_run(file.path(f3$root, "o"), study, pop_root = "results_local/l2d_cpl_gt/none_here", design_dir = f3$design)); ok(grepl("population root is absent", m), "an absent population root is refused")
ok(grepl("go together", quiet(kn_gt_run(file.path(f3$root, "o2"), study, pop_root = f3$pop_root, design_dir = f3$design, stage_c_populations = "x.tsv"))), "--stage-c-populations without --stage-c-pop-root is refused")

# ============================================================ 4 ====================================================================================================
cat("== 4. the maker in a fresh process, as the job calls it ==\n")
fx4 <- mk_fixture("fx_p")
sc_root <- file.path(fx4$root, "stagec"); dir.create(sc_root, recursive = TRUE)
sc <- data.frame(population_id = c(sprintf("abm_karst__CPLA__S%d__m0p25", 1:3), sprintf("abm_alfak__CPLA__S%d__m0p25", 1:2), "abm_karst__CPLA__S9__m0p25"), generator = c(rep("abm_karst", 3), rep("abm_alfak", 2), "abm_karst"),
                 landscape_id = c(sprintf("CPLA__S%d", c(1:3, 1:2)), "CPLA__S9"), split = c(rep("development", 5), "sealed"), stringsAsFactors = FALSE)
utils::write.table(sc, file.path(sc_root, "l2d_cpl_populations.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
for (i in 1:5) { f <- file.path(sc_root, "populations", sc$generator[i], paste0(sc$population_id[i], ".rds")); dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE); saveRDS(list(landscape = list(family = "stub")), f); writeLines("x", paste0(f, ".run.tsv")) }
out_p <- file.path(fx4$root, "out")
a4 <- c("--vanilla", shQuote(file.path(study, "R", "kn_l2d_cpl_gate_tasks.R")), "--out", shQuote(rel_study(out_p)), "--pop-root", shQuote(fx4$pop_root), "--design-dir", shQuote(fx4$design),
        "--stage-c-populations", shQuote(rel_study(file.path(sc_root, "l2d_cpl_populations.tsv"))), "--stage-c-pop-root", shQuote(rel_study(file.path(sc_root, "populations"))))
r <- run_in(study, rscript, a4, sub_env)
ok(r$status == 0L && any(grepl("^kn_l2d_cpl_gate_tasks: 8 conditions", r$out)), "a fresh process (working folder = the study folder, --vanilla) makes the tables")
tp <- utils::read.delim(file.path(out_p, "gate_tasks.tsv"), stringsAsFactors = FALSE, quote = "", comment.char = ""); lp <- utils::read.delim(file.path(out_p, "gate_landscapes.tsv"), stringsAsFactors = FALSE, quote = "", comment.char = "")
ok(identical(tp$landscape_id, tk$landscape_id[match(tp$task_id, tk$task_id)]) && identical(names(lp), c("task_id", "landscape_id", "split", "file")), "the fresh process makes the same rows as the in-process run, and gate_landscapes.tsv has the columns task_id, landscape_id, split, file")
ok(nrow(lp) == 3L && setequal(lp$landscape_id, c("CPLA__S1", "CPLA__S2", "CPLA__S3")) && all(lp$split == "development") && !any(grepl("S9", unlist(lp))) && all(grepl("/abm_karst/", lp$file[lp$landscape_id == "CPLA__S1"])),
   "the stage-C table: one stored population per development landscape (abm_karst first), the sealed row dropped")
ok(!any(vapply(c(tp$landscape_id, lp$landscape_id), function(s) any(grepl(s, r$out, fixed = TRUE)), NA)), "the fresh process prints counts and hashes only")
r2 <- run_in(study, rscript, a4, sub_env); ok(r2$status != 0L && any(grepl("nothing is overwritten", r2$out)), "a second run into the same folder is refused")
r3 <- run_in(study, rscript, c("--vanilla", shQuote(file.path(study, "R", "kn_l2d_cpl_gate_tasks.R")), "--out", "x", "--frobnicate", "1"), sub_env); ok(r3$status != 0L && any(grepl("unknown option", r3$out)), "an unknown option is refused")

# ============================================================ 5 ====================================================================================================
cat("== 5. the output read by the old-path gate and the law gate in fresh processes ==\n")
gate <- file.path(study, "R", "kn_l2d_cpl_gate_old_Ver2.R"); law <- file.path(study, "R", "kn_l2d_cpl_gate_law.R")
if (no_gate) cat("   (skipped: --no-gate)\n") else {
  tdir <- if (nzchar(reuse) && dir.exists(file.path(reuse, "lib_new"))) reuse else file.path(scratch, "libs")
  code_old <- file.path(tdir, "code_old"); lib_old <- file.path(tdir, "lib_old"); code_new <- file.path(tdir, "code_new"); lib_new <- file.path(tdir, "lib_new")
  if (!dir.exists(lib_new)) {
    dir.create(tdir, recursive = TRUE, showWarnings = FALSE)
    s1 <- system2(rscript, c(shQuote(file.path(study, "R", "kn_l2d_cpl_build_Ver2.R")), "--reference", shQuote(code_old), shQuote(lib_old)), env = sub_env, stdout = FALSE, stderr = FALSE)
    s2 <- system2(rscript, c(shQuote(file.path(study, "R", "kn_l2d_cpl_build_Ver2.R")), shQuote(code_new), shQuote(lib_new)), env = sub_env, stdout = FALSE, stderr = FALSE)
    ok(identical(s1, 0L) && identical(s2, 0L), "both synthetic libraries build (the reference and the patched one, as the gate's own test makes them)")
  }
  # two small stored populations in the real layout, made by the unpatched library in a separate process (the gate test's way); copied to every file the maker names
  gd <- file.path(scratch, "gate_run"); unlink(gd, recursive = TRUE); dir.create(gd)
  mk <- file.path(gd, "make_pops.R")
  writeLines(c(
    'a <- commandArgs(TRUE); study <- Sys.getenv("KN_STUDY"); source(file.path(study, "landscape", "code", "kn_launch.R"))',
    'Sys.setenv(ROUND_HOME = a[1], RVSIM_LIB = a[2]); source(file.path(a[1], "sim", "sim_api.R")); source(file.path(a[1], "sim", "landscape", "kn_landscape.R")); rv_load_simulators()',
    'root <- a[3]',
    'ls <- kn_landscape(kn_spec_mixture(J = 3, gate = "softmax", patch = 4, boundary = "gradual", amplitudes = TRUE, eta = 0.5, scale = 1), 160001L)',
    'founder <- stats::setNames(5e4, paste(rep(2L, 22), collapse = ".")); days <- c(0.5, 1, 1.5, 2)',
    'w <- 1 + 0.2 * sin(1:22); beta <- 5e-5; beta_chr <- beta * w / mean(w)',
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
    '  saveRDS(res, file.path(root, g, paste0(pid, ".rds")))',
    '}'), mk)
  st <- system2(rscript, c(shQuote(mk), shQuote(code_old), shQuote(lib_old), shQuote(file.path(gd, "base"))), env = sub_env, stdout = TRUE, stderr = TRUE)
  bp <- c(abm_karst = file.path(gd, "base", "abm_karst", "calib_abm_karst__calib_land__lit2.rds"), abm_alfak = file.path(gd, "base", "abm_alfak", "calib_abm_alfak__calib_land__lit2.rds"))
  if (!all(file.exists(bp))) cat(utils::tail(st, 8L), sep = "\n")
  ok(all(file.exists(bp)), "two stored populations (the real layout of the design's population task) were made with the unpatched library")
  fxg <- mk_fixture("fx_g", put_file = function(f, g) file.copy(bp[[g]], f))
  out_g <- file.path(fxg$root, "out")
  # the stage-C stand-ins: the same two files under made-up stage-C names
  scg <- file.path(fxg$root, "stagec"); dir.create(scg, recursive = TRUE)
  scp <- data.frame(population_id = c("abm_karst__CPLA__S1__m0p25", "abm_karst__CPLA__S2__m0p25"), generator = "abm_karst", landscape_id = c("CPLA__S1", "CPLA__S2"), split = "development", stringsAsFactors = FALSE)
  utils::write.table(scp, file.path(scg, "l2d_cpl_populations.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
  for (i in 1:2) { f <- file.path(scg, "populations", "abm_karst", paste0(scp$population_id[i], ".rds")); dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE); file.copy(bp[["abm_karst"]], f); writeLines("x", paste0(f, ".run.tsv")) }
  ag <- c("--vanilla", shQuote(file.path(study, "R", "kn_l2d_cpl_gate_tasks.R")), "--out", shQuote(rel_study(out_g)), "--pop-root", shQuote(fxg$pop_root), "--design-dir", shQuote(fxg$design),
          "--stage-c-populations", shQuote(rel_study(file.path(scg, "l2d_cpl_populations.tsv"))), "--stage-c-pop-root", shQuote(rel_study(file.path(scg, "populations"))))
  rm <- run_in(study, rscript, ag, sub_env); ok(rm$status == 0L, "the maker runs on the made-up design with real small population files")
  tasks_g <- rel_study(file.path(out_g, "gate_tasks.tsv")); og <- rel_study(file.path(gd, "out"))
  g_run <- function(a) run_in(study, rscript, c("--vanilla", shQuote(gate), a), sub_env)
  r1 <- g_run(c("--mode", "values", "--side", "old", "--home", shQuote(code_old), "--lib", shQuote(lib_old), "--tasks", shQuote(tasks_g), "--out", shQuote(og)))
  r2 <- g_run(c("--mode", "values", "--side", "new", "--home", shQuote(code_new), "--lib", shQuote(lib_new), "--tasks", shQuote(tasks_g), "--out", shQuote(og)))
  r3 <- g_run(c("--mode", "population", "--home", shQuote(code_new), "--lib", shQuote(lib_new), "--tasks", shQuote(tasks_g), "--out", shQuote(og)))
  ok(r1$status == 0L && r2$status == 0L && any(grepl("8 landscape task\\(s\\) evaluated", r1$out)), "the old-path gate, --mode values (old and new side), reads the table: past the guard start and past the first stored object, all 8 landscape tasks evaluated")
  ok(r3$status == 0L && any(grepl("population: 2 task\\(s\\); identical: TRUE,TRUE", r3$out)), "the old-path gate, --mode population, reads the two population rows and re-runs them identically (both simulators)")
  r4 <- g_run(c("--mode", "compare", "--out", shQuote(og), "--verdict", shQuote(file.path(og, "verdict.txt"))))
  tl <- utils::read.delim(file.path(study, og, "old_path_gate.tsv"), stringsAsFactors = FALSE)
  ok(r4$status == 0L && identical(readLines(file.path(study, og, "verdict.txt"), n = 1L), "PASS") && sum(tl$check == "landscape") == 16L && sum(tl$check == "parts") == 16L && sum(tl$check == "population") == 2L && all(tl$identical), "the comparison is PASS with the three checks present: 8 landscapes x 2 styles for the fitness and for the parts, and the 2 populations, all identical")
  law_out <- rel_study(file.path(gd, "law"))
  rl <- run_in(study, rscript, c("--vanilla", shQuote(law), "--out", shQuote(law_out), "--layers", "40", "--landscapes", shQuote(rel_study(file.path(out_g, "gate_landscapes.tsv")))), sub_env)
  ok(rl$status != 0L && any(grepl("Not a family-C landscape", rl$out)), "the law gate reads gate_landscapes.tsv through the guard and opens the first stored landscape (it stops there, as it must: these stand-ins are family M, not C)")
}

# ============================================================ 6 ====================================================================================================
cat("== 6. the job mode and the submit script (a made-up study folder, a fake env.sh, a fake sbatch) ==\n")
mr <- file.path(scratch, "mirror"); unlink(mr, recursive = TRUE); dir.create(file.path(mr, "hpc"), recursive = TRUE); dir.create(file.path(mr, "log"))
fx6 <- mk_fixture("fx_m")
for (d in c("R", "scripts", "isolation")) invisible(file.symlink(file.path(study, d), file.path(mr, d)))
invisible(file.symlink(file.path(fx6$root, "design"), file.path(mr, "design"))); invisible(file.symlink(file.path(fx6$root, "results"), file.path(mr, "results")))
for (f in c("l2d_cpl_job_submit_Ver3.sh", "l2d_cpl_job_Ver3.sh", "l2d_cpl_gates_submit_Ver3.sh", "l2d_cpl_gates_job_Ver3.sh")) file.copy(file.path(study, "hpc", f), file.path(mr, "hpc", f))
writeLines(c('KN_DIR="__MR__"; KN_OUT="${KN_DIR}/results"; KN_EXCLUDE="none"',
             'kn_load_hpc() { :; }; kn_verify_sif() { :; }',
             'kn_rscript() { ( cd "${KN_DIR}" && KN_STUDY="${KN_DIR}" KN_OUT="${KN_OUT}" "__RS__" --vanilla "$@" ); }'), file.path(mr, "hpc", "env.sh"))
x <- readLines(file.path(mr, "hpc", "env.sh")); writeLines(sub("__RS__", rscript, sub("__MR__", mr, x, fixed = TRUE), fixed = TRUE), file.path(mr, "hpc", "env.sh"))
bindir <- file.path(scratch, "bin"); dir.create(bindir, showWarnings = FALSE); home <- file.path(scratch, "home"); dir.create(home, showWarnings = FALSE)
writeLines("#!/bin/bash\n:", file.path(home, "submit_hourly_add_hours.sh"))
writeLines(c("#!/bin/bash", paste0('echo "sbatch $*" >> "', file.path(scratch, "sbatch_calls.txt"), '"'),
             paste0('env | grep "^KN_CPL_" | sort >> "', file.path(scratch, "sbatch_env.txt"), '"'), 'echo 424242'), file.path(bindir, "sbatch")); Sys.chmod(file.path(bindir, "sbatch"), "755")
unlink(file.path(scratch, c("sbatch_calls.txt", "sbatch_env.txt")))
bash_env <- c(paste0("PATH=", bindir, ":", Sys.getenv("PATH")), paste0("HOME=", home))
sub_sh <- function(script, a, extra = character(0)) run_in(mr, "bash", c(script, a), c(bash_env, extra))
ev <- "gate_tasks: 10 rows, 0.1 CPU-h"
d1 <- sub_sh("hpc/l2d_cpl_job_submit_Ver3.sh", c("gate_tasks", "--label", "l2d_cpl_gt", "--estimate", shQuote(ev), "--dry-run"))
ok(d1$status == 0L && any(grepl("dry run: nothing submitted", d1$out)) && any(grepl("kn2_l2d_cpl_job_gate_tasks", d1$out)), "submit Ver3, KIND gate_tasks, --dry-run: both static checks pass (with R/kn_l2d_cpl_gate_tasks.R in the list) and the estimate line is written; no library folder is needed")
ok(any(grepl("scanned 6 R file", d1$out)) && any(grepl("kn_static_check: clean", d1$out)), "the guard check scanned the six R files (the five of the line and the new one); the static check is clean")
d1b <- sub_sh("hpc/l2d_cpl_job_submit_Ver3.sh", c("tables", "--label", "l2d_cpl_gt", "--estimate", shQuote(ev), "--dry-run"))
ok(d1b$status != 0L && any(grepl("lib_l2d_cpl_code is missing", d1b$out)), "KIND tables still needs the libraries (unchanged behaviour: refused without lib_l2d_cpl_code)")
for (bad_a in list(c("--pop-root", "/abs"), c("--pop-root", "a/../b"), c("--stage-c-populations", "x.tsv"), c("--stage-c-pop-root", "y"))) {
  d <- sub_sh("hpc/l2d_cpl_job_submit_Ver3.sh", c("gate_tasks", "--label", "l2d_cpl_gt", "--estimate", shQuote(ev), "--dry-run", bad_a))
  ok(d$status != 0L && any(grepl("refused", d$out)), sprintf("submit Ver3 refuses `%s`", paste(bad_a, collapse = " ")))
}
d <- sub_sh("hpc/l2d_cpl_job_submit_Ver3.sh", c("qualsum", "--label", "l2d_cpl_gt", "--estimate", shQuote(ev), "--dry-run", "--pop-root", "results/other")); ok(d$status != 0L && any(grepl("belong to KIND gate_tasks", d$out)), "--pop-root with another KIND is refused")
d2 <- sub_sh("hpc/l2d_cpl_job_submit_Ver3.sh", c("gate_tasks", "--label", "l2d_cpl_gt", "--estimate", shQuote(ev), "--pop-root", "results/populations"))
cl <- if (file.exists(file.path(scratch, "sbatch_calls.txt"))) readLines(file.path(scratch, "sbatch_calls.txt")) else character(0)
ev_ <- if (file.exists(file.path(scratch, "sbatch_env.txt"))) readLines(file.path(scratch, "sbatch_env.txt")) else character(0)
ok(d2$status == 0L && length(cl) == 2L && grepl("--job-name=kn2_l2d_cpl_job_gate_tasks", cl[1L], fixed = TRUE) && grepl("hpc/l2d_cpl_job_Ver3.sh$", cl[1L]) && grepl("--qos=xxlarge", cl[1L], fixed = TRUE) && grepl("--qos=small", cl[2L], fixed = TRUE),
   "a real submission (fake sbatch): the job script is hpc/l2d_cpl_job_Ver3.sh, name kn2_l2d_cpl_job_gate_tasks, qos xxlarge, then the add-hours monitor in qos small")
ok(any(ev_ == "KN_CPL_JOB=gate_tasks") && any(ev_ == "KN_CPL_POP_ROOT=results/populations") && any(ev_ == "KN_CPL_LABEL=l2d_cpl_gt"), "the job's environment carries KN_CPL_JOB=gate_tasks, KN_CPL_POP_ROOT and the label")
ok(any(grepl("kn2_l2d_cpl_job_gate_tasks: 1 task\\(s\\)", readLines(file.path(mr, "log", "L2D_hpc_estimates.md")))), "the estimate line was written before the sbatch")
# the job body, in a fresh bash process, as sbatch runs it
j1 <- run_in(mr, "bash", c("hpc/l2d_cpl_job_Ver3.sh"), c(bash_env, "KN_CPL_JOB=gate_tasks", "KN_CPL_LABEL=l2d_cpl_gt", "KN_CPL_POP_ROOT=results/populations", "KN_CPL_STAGEC_POPS=", "KN_CPL_STAGEC_ROOT="))
jt <- file.path(mr, "results_hpc", "l2d", "l2d_cpl_gt", "gate_tasks")
ok(j1$status == 0L && file.exists(file.path(jt, "gate_tasks.tsv")) && file.exists(file.path(jt, "gate_tasks_manifest.tsv")) && !file.exists(file.path(jt, "gate_landscapes.tsv")) && any(grepl("job: exit 0", j1$out)),
   "the job body (fresh bash, fake env.sh, `Rscript --vanilla` as kn_rscript) makes the tables into results_hpc/l2d/<label>/gate_tasks/ with no library folder in sight")
tj <- utils::read.delim(file.path(jt, "gate_tasks.tsv"), stringsAsFactors = FALSE, quote = "", comment.char = "")
ok(identical(tj$landscape_id[tj$check == "landscape"], unname(vapply(conds, function(cn) expect_pick(fx6, cn), ""))[match(tj$condition_id[tj$check == "landscape"], conds)]) && all(startsWith(tj$file, "results/populations/")),
   "the job's table has the rule's choice and paths relative to the study folder")
j2 <- run_in(mr, "bash", c("hpc/l2d_cpl_job_Ver3.sh"), c(bash_env, "KN_CPL_JOB=gate_tasks", "KN_CPL_LABEL=l2d_cpl_gt")); ok(j2$status != 0L && any(grepl("gate_tasks exists", j2$out)), "a second job into the same label is refused")
j3 <- run_in(mr, "bash", c("hpc/l2d_cpl_job_Ver3.sh"), c(bash_env, "KN_CPL_JOB=gate_tasks", "KN_CPL_LABEL=l2d_cpl_gt2", "KN_SUPERSEDE=1")); ok(j3$status != 0L && any(grepl("KN_SUPERSEDE", j3$out)), "KN_SUPERSEDE is refused")
j4 <- run_in(mr, "bash", c("hpc/l2d_cpl_job_Ver3.sh"), c(bash_env, "KN_CPL_JOB=gate_tasks", "KN_CPL_LABEL=l2d_cpl_gt3", "KN_CPL_POP_ROOT=/abs")); ok(j4$status != 0L && any(grepl("relative path", j4$out)), "an absolute KN_CPL_POP_ROOT is refused by the job")
j5 <- run_in(mr, "bash", c("hpc/l2d_cpl_job_Ver3.sh"), c(bash_env, "KN_CPL_JOB=qualds", "KN_CPL_LABEL=l2d_cpl_gt4")); ok(j5$status != 0L && any(grepl("lib_l2d_cpl_code is missing", j5$out)), "the job mode qualds still needs the libraries (unchanged)")
j6 <- run_in(mr, "bash", c("hpc/l2d_cpl_job_Ver3.sh"), c(bash_env, "KN_CPL_JOB=gate_tasks", "KN_CPL_LABEL=l2d_cpl_gt5", "KN_CPL_POP_ROOT=results/none")); ok(j6$status != 0L && any(grepl("job: exit 1", j6$out)), "a job whose population root is absent ends with exit 1 (the maker's own refusal)")
# the gates' submit script accepts the made table (dry run); it needs the four library folders, which are empty stand-ins here
for (d in c("lib_l2d_cpl_code", "lib_l2d_cpl_rvsim", "lib_l2d_cpl_ref_code", "lib_l2d_cpl_ref_rvsim")) dir.create(file.path(mr, d))
g1 <- sub_sh("hpc/l2d_cpl_gates_submit_Ver3.sh", c("--label", "l2d_cpl_gt", "--tasks", "results_hpc/l2d/l2d_cpl_gt/gate_tasks/gate_tasks.tsv", "--estimate", shQuote("gates: 0.2 CPU-h"), "--dry-run"))
ok(g1$status == 0L && any(grepl("dry run: nothing submitted", g1$out)), "the gates' submit script (Ver3, unchanged) takes --tasks results_hpc/l2d/<label>/gate_tasks/gate_tasks.tsv (dry run)")

# ============================================================ 7 ====================================================================================================
cat("== 7. codetools::findGlobals of the maker ==\n")
env <- new.env(); sys.source(file.path(study, "R", "kn_split_guard.R"), env); sys.source(file.path(study, "R", "kn_l2d_cpl_gate_tasks.R"), env)
fns <- Filter(function(n) is.function(get(n, env)), grep("kn_gt", ls(env, all.names = TRUE), value = TRUE))
unres <- unlist(lapply(fns, function(n) { g <- codetools::findGlobals(get(n, env), merge = FALSE)$functions; g[!vapply(g, exists, NA, envir = env) ] }))
unres <- setdiff(unique(unres), c("$<-", "[<-", "[[<-"))
ok(length(fns) >= 10L && !length(unres), sprintf("no unresolved global function in the %d functions of the maker (checked against the guard and the maker's own definitions; unresolved: %s)", length(fns), if (length(unres)) paste(unres, collapse = " ") else "none"))
vars <- unique(unlist(lapply(fns, function(n) codetools::findGlobals(get(n, env), merge = FALSE)$variables)))
ok(!length(setdiff(vars[!vapply(vars, exists, NA, envir = env)], c("T", "F"))), "no unresolved global variable in the maker's functions")
# the script block: its own names
blk <- parse(file.path(study, "R", "kn_l2d_cpl_gate_tasks.R")); last <- blk[[length(blk)]]
gb <- codetools::findGlobals(eval(call("function", NULL, last)), merge = FALSE)
ok(!length(setdiff(c(gb$functions, gb$variables)[!vapply(c(gb$functions, gb$variables), exists, NA, envir = env)], c("args", "opt", "known", "flags", "self", "study", "out"))), "the script block uses only names that the guard file and the maker define (or its own locals)")

# ============================================================ 8 ====================================================================================================
cat("== 8. diff_marked() of the two Ver3 scripts against Ver2 ==\n")
MARK <- "L2D_C.7t"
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
for (p in list(c("hpc/l2d_cpl_job_submit_Ver2.sh", "hpc/l2d_cpl_job_submit_Ver3.sh"), c("hpc/l2d_cpl_job_Ver2.sh", "hpc/l2d_cpl_job_Ver3.sh"))) {
  r <- diff_marked(p[1L], p[2L])
  ok(length(r$unmarked_new) == 0L && length(r$bad_del) == 0L && r$balanced && r$kept > 0.8 * r$n_old, sprintf("%s: every line that is not %s's is marked `%s` (%d new, %d kept of %d, %d unmarked new, %d unmarked deletions)", p[2L], basename(p[1L]), MARK, r$n_new, r$kept, r$n_old, length(r$unmarked_new), length(r$bad_del)))
}
tmp <- file.path(scratch, "mut_Ver3.sh"); x <- readLines(file.path(study, "hpc/l2d_cpl_job_Ver3.sh")); k <- grep("^set -", x)[1L]; x[k] <- paste(x[k], "# extra"); writeLines(x, tmp)
ok(length(diff_marked("hpc/l2d_cpl_job_Ver2.sh", tmp)$unmarked_new) >= 1L, "made to fail: an unmarked edit of a Ver3 script is found")
tmp2 <- file.path(scratch, "mut_Ver3b.sh"); x <- readLines(file.path(study, "hpc/l2d_cpl_job_Ver3.sh")); x <- x[!grepl("kn_verify_sif$|^kn_load_hpc; kn_verify_sif", x)]; writeLines(x, tmp2)
ok(length(diff_marked("hpc/l2d_cpl_job_Ver2.sh", tmp2)$bad_del) >= 1L, "made to fail: an unmarked deletion is found")
o2 <- readLines(file.path(study, "hpc/l2d_cpl_job_Ver2.sh")); ok(any(grepl("Ver2", o2)) && identical(sha_of(file.path(study, "hpc/l2d_cpl_job_Ver2.sh")), "df766699bbf966efa62c0cf3ee711d3f840a67761c8ca9833b5f53e9a171cfda") &&
     identical(sha_of(file.path(study, "hpc/l2d_cpl_job_submit_Ver2.sh")), "145e06dc4fe7d4e3b6f94f8ec359f87cb4d97707803de3cdfa543f50adc11db9"), "the two Ver2 scripts are unchanged (sha256 of the code_set_cpl_v2 list)")

# ============================================================ 9 ====================================================================================================
cat("== 9. static checks ==\n")
sc1 <- run_in(study, "bash", c("scripts/kn_static_check.sh", new_files)); ok(sc1$status == 0L && any(grepl("kn_static_check: clean", sc1$out)), paste("scripts/kn_static_check.sh:", paste(sc1$out, collapse = " ")))
sc2 <- run_in(study, rscript, c("R/kn_split_guard_check.R", "R/kn_l2d_cpl_gate_tasks.R", "--exclude", "R/tests/test_kn_l2d_cpl_gate_tasks.R")); ok(sc2$status == 0L && any(grepl("1 call the guard; 0 do not", sc2$out)), paste("R/kn_split_guard_check.R:", paste(sc2$out, collapse = " ")))

cat(sprintf("\n%d check(s) passed, %d failed\n", n_ok, fails))
quit(status = if (fails == 0L) 0L else 1L)
