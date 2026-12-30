# benchmark_rc: seed records of the WP5 L1 fits (Salehi paper fits at 1/2 and
# 1/4 of the rate; DECISIONS.md 2026-12-04 12:52, Code/common/regen_alfak.R).
# The fits were made by 41_salehi_low_task.R, which runs the paper benchmark's
# scripts/run_task.R inside this round's image with results under
# work/salehi_rate_grid/<LABEL>; the rc image cannot see that folder. This
# script runs the paper benchmark's scripts/regen_alfak.R the same way, with
# karst 1.1.4-rc2 (db9893c, REGEN_KARST_LIB) first on the child's library path:
#   KARST: as_alfak() run again on karst_fit.Rds with the recorded seed,
#     compared with the kept files, karst_rng.Rds added when they agree;
#   alfak: alfak_rng.Rds.
# CHUNK_INDEX (1-based) takes task rows CHUNK * (CHUNK_INDEX - 1) + 1 ..
# CHUNK * CHUNK_INDEX of tasks/salehi_rate_low/<LABEL>/tasks_salehi.tsv.
# Rows go to regen_alfak/wp5_l1_<LABEL>/chunk_<CHUNK_INDEX>.tsv.
#   Rscript wp5_rate/46_salehi_low_regen.R LABEL CHUNK_INDEX CHUNK
args <- commandArgs(trailingOnly = TRUE)
stopifnot(length(args) == 3L)
label <- args[[1L]]
index <- as.integer(args[[2L]])
chunk <- as.integer(args[[3L]])
stopifnot(label %in% c("x1_2", "x1_4"), !is.na(index), index >= 1L, !is.na(chunk), chunk >= 1L)
home <- Sys.getenv("ROUND_HOME")
rc <- Sys.getenv("RC_HOME")
lib <- Sys.getenv("REGEN_KARST_LIB")
if (!nzchar(lib) || !dir.exists(file.path(lib, "karst"))) stop("REGEN_KARST_LIB must hold the karst build to use")
out <- normalizePath(file.path(home, "work", "salehi_rate_grid", label), mustWork = TRUE)
tasks <- file.path(home, "tasks", "salehi_rate_low", label)
task_file <- file.path(tasks, "tasks_salehi.tsv")
stopifnot(file.exists(task_file))
rows_dir <- file.path(home, "regen_alfak", paste0("wp5_l1_", label))
dir.create(rows_dir, recursive = TRUE, showWarnings = FALSE)
Sys.setenv(BENCH_RESULTS = out, BENCH_TASKS = tasks, PAPER_DATA = file.path(rc, "data", "paper"),
           PAPER_REF = file.path(rc, "data", "reference", "paper"), SCORE_METHODS = "", ALIGN = "",
           R_LIBS_USER = paste(c(lib, Sys.getenv("R_LIBS_USER")), collapse = ":"),
           SLURM_ARRAY_TASK_ID = as.character(index))
setwd(file.path(rc, "Code", "paper"))
script <- file.path("scripts", "regen_alfak.R")
call <- c(script, task_file, rows_dir, chunk)
status <- system2(file.path(R.home("bin"), "Rscript"), shQuote(c(rc_child_options, call)), env = rc_child_env(call))
if (status != 0L) stop("regen_alfak.R exited with status ", status)
