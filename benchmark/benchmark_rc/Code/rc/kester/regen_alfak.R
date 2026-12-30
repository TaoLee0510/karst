# benchmark_rc: seed records of Kester's alfak-format outputs (DECISIONS.md
# 2026-12-04 12:52; Code/common/regen_alfak.R), one task of kester_task.R's
# table: in each minobs folder of OUT_DIR/fits/<input>/x<mm>/<method>/,
#   KARST: as_alfak() run again on karst_fit.Rds with R/paper/fit.R fit_karst()'s
#     arguments and the recorded seed (karst 1.1.4-rc2, KARST_LIB karst_db9893c),
#     compared with the kept files; karst_rng.Rds added when they agree;
#   alfak: alfak_rng.Rds (the seed rc_set_seed() set before alfakR::alfak()).
# The task key is made as kester_task.R makes it and must equal run.Rds's.
# Rows go to Results/00_provenance/regen_alfak/kester/task_<ID>.tsv.
#   Rscript kester/regen_alfak.R TASK_FILE ID OUT_DIR
args <- commandArgs(TRUE)
here <- normalizePath(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1]))))
for (f in list.files(file.path(here, "R", "paper"), full.names = TRUE)) source(f)
source(file.path(Sys.getenv("RC_HOME"), "Code", "common", "regen_alfak.R"))
if (!"seed" %in% names(formals(karst::as_alfak))) stop("this karst build has no as_alfak(seed =)")
tasks <- utils::read.delim(args[[1]], stringsAsFactors = FALSE, colClasses = c(minobs = "character"))
task <- tasks[tasks$task == as.integer(args[[2]]), ]; stopifnot(nrow(task) == 1L)
out <- args[[3]]
pm <- 5e-5 * task$multiple; n0 <- 1e5; nb <- 1e7
outdir <- file.path(out, "fits", task$input, sprintf("x%02d", task$multiple), task$method)
minobs <- as.numeric(strsplit(task$minobs, ",")[[1]])
key <- paste("kester_fit", task$input, format(pm, digits = 15), task$method, format(n0, digits = 15),
             format(nb, digits = 15), sep = "|")
cat("karst", regen_karst_build(), "| task", args[[2]], key, "\n")
rows <- list()
if (task$method == "alfak") {
  for (m in minobs) {
    dir <- file.path(outdir, paste0("minobs_", m))
    rows[[length(rows) + 1L]] <- regen_alfak_record(dir, file.path(dir, "run.Rds"), paste0("alfak/minobs_", m), key)
  }
} else {
  inp <- readRDS(file.path(out, "inputs", paste0(task$input, ".rds")))
  times <- input_times(inp$yi)
  for (m in minobs) {
    dir <- file.path(outdir, paste0("minobs_", m))
    a <- list(minobs = m, nboot = bench_settings$nboot, n0 = n0, nb = nb, correct_efflux = bench_settings$correct_efflux,
              first_time = times[1])
    rows[[length(rows) + 1L]] <- regen_karst_dir(dir, file.path(dir, "run.Rds"), paste0("as_alfak/minobs_", m), a, key)
  }
}
regen_write_rows(rows, file.path(Sys.getenv("RC_HOME"), "Results", "00_provenance", "regen_alfak", "kester",
                                 sprintf("task_%04d.tsv", as.integer(args[[2]]))))
