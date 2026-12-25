# R/tests/test_l2d_a4n_t0_source.R -- L2D-A4n fix2: tests of R/kn_l2d_a4n_t0_source.R (brief L2D_A4_3.1a_fix2). One section, under the Mac R lock:
#   Rscript R/tests/test_l2d_a4n_t0_source.R
# The script is run as the tables job calls it (a fresh Rscript --vanilla), on the study's design folder and on a small made-up one under results_local/l2d_a4n_dev/t0src/ (removed at the end).
# Made-up design tables and counts only; no real data. Exit 0 only if every check holds.
args <- commandArgs(FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args[grep("^--file=", args)])))
study <- normalizePath(file.path(here, "..", ".."))
D <- file.path(study, "results_local", "l2d_a4n_dev", "t0src"); unlink(D, recursive = TRUE); dir.create(D, recursive = TRUE)
rscript <- file.path(R.home("bin"), "Rscript")
fails <- 0L; passes <- 0L
ok <- function(cond, msg) { good <- isTRUE(cond); cat(if (good) "PASS " else "FAIL ", msg, "\n", sep = ""); if (good) passes <<- passes + 1L else fails <<- fails + 1L; invisible(good) }
run <- function(design = NULL) {
  old <- setwd(study); on.exit(setwd(old))
  env <- c(paste0("KN_STUDY=", study), if (!is.null(design)) paste0("KN_CPL_DESIGN_DIR=", design))
  o <- suppressWarnings(system2(rscript, c("--vanilla", "R/kn_l2d_a4n_t0_source.R"), env = env, stdout = TRUE, stderr = TRUE))
  st <- attr(o, "status"); attr(o, "status") <- if (is.null(st)) 0L else st; o
}
st <- function(o) attr(o, "status")
has <- function(o, pattern) any(grepl(pattern, o, fixed = TRUE))
show <- function(o) cat(paste0("     | ", utils::tail(o, 8L)), sep = "\n")
line <- function(o) paste(grep("t0 candidates of the design reader", o, value = TRUE), collapse = " ")
want <- "t0 candidates of the design reader: built-in constants (DESIGN v3: 30 x 2^k, start 60-1920); days 30 60 120 240 480 960 1920 3840; start days 60 120 240 480 960 1920"

Sys.setenv(KN_STUDY = study)
for (f in c("kn_tables_lib.R", "kn_tables_v4.R")) sys.source(file.path(study, "R", f), envir = globalenv())

# 1. the study's own design folder: the candidates file is absent there
ok(!file.exists(file.path(study, "design", "tables", "t0_candidates.tsv")), "1 the study has no design/tables/t0_candidates.tsv")
o <- run()
ok(st(o) == 0L && has(o, "t0 candidates of the design reader: built-in constants"), sprintf("2 on the study's design folder: exit 0, built in [%s]", substr(line(o), 1, 200)))

# 3 to 6. a made-up design folder
d <- file.path(D, "design"); dir.create(d)
# (one sealed id in each table, made up: the split guard is only active when its lookup holds a sealed id)
ids <- c("abm_karst__MG-J3-P4-g__S165001__lit2", "abm_karst__MG-J3-P4-g__S165131__lit2"); half <- c("development", "sealed")
kt_write_tsv(data.frame(landscape_id = c("MG-J3-P4-g__S165001", "MG-J3-P4-g__S165131"), split = half, stringsAsFactors = FALSE), file.path(d, "landscapes.tsv"))
kt_write_tsv(data.frame(population_id = ids, split = half, stringsAsFactors = FALSE), file.path(d, "populations.tsv"))
kt_write_tsv(data.frame(dataset_id = paste0(ids, "__T2-i1-d1"), split = half, stringsAsFactors = FALSE), file.path(d, "datasets.tsv"))
kt_write_tsv(data.frame(bias_dataset_id = "b__1", split = "development", stringsAsFactors = FALSE), file.path(d, "datasets_bias.tsv"))
kt_write_tsv(kt_designs(list(I = c(11, 26, 70), D = c(65, 220, 640), mode = "G", second_source = NULL)), file.path(d, "observation_designs.tsv"))
kt_write_tsv(data.frame(day = c(30, 60), step = KT4$active_step), file.path(d, KT4$active_file))
sys.source(file.path(study, "R", "kn_split_guard.R"), envir = globalenv()); kn_split_guard_start(tables_dir = d)   # this process reads the folder only behind the guard
listing <- function() { f <- list.files(D, recursive = TRUE, all.files = TRUE); paste(f, unname(tools::md5sum(file.path(D, f)))) }
before <- listing(); o <- run(d)
if (st(o) != 0L) show(o)
ok(st(o) == 0L && has(o, "built-in constants"), "3 made-up design folder without the file: exit 0, built in")
ok(identical(before, listing()), "4 the script writes nothing into the folder")
f <- file.path(d, "t0_candidates.tsv")
kt_write_tsv(data.frame(day = c(30, 60), role = c("start", "start")), f); o <- run(d)
ok(st(o) != 0L && has(o, "refused: the candidates of t0 are not the built-in constants") && has(o, "t0_candidates.tsv") && has(o, "days 30 60; start days 30 60"),
   sprintf("5 with a file of other days: stop, the source named [exit %d]", st(o)))
kt_write_tsv(data.frame(day = KT$t0_all, role = ifelse(KT$t0_all %in% KT$t0_start, "start", "widen")), f); o <- run(d)
ok(st(o) != 0L && has(o, "refused: the candidates of t0 are not the built-in constants"), sprintf("6 with a file that repeats the built-in days: stop all the same, the source is the file [exit %d]", st(o)))
# 7. why it matters: with a file of fewer days the first day of the ten new base seeds changes
kt_write_tsv(data.frame(day = c(30, 60), role = c("start", "start")), f)
S <- 169101:169110
a <- kt_t0(S, c(30, 60), kt_t0_candidates(file.path(d, "no_such_file.tsv"))$all); b <- kt_t0(S, c(30, 60), kt_t0_candidates(f)$all)
ok(any(a != b), sprintf("7 such a file changes the first day of %d of the %d base seeds", sum(a != b), length(S)))
unlink(D, recursive = TRUE)
cat(sprintf("test_l2d_a4n_t0_source: %d passed, %d failed\n", passes, fails))
quit(status = if (fails) 1L else 0L)
