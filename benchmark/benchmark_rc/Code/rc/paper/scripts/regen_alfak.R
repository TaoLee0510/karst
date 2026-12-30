# benchmark_rc: seed records of the paper benchmark's alfak-format outputs
# (DECISIONS.md 2026-12-04 12:52; Code/common/regen_alfak.R). For each task of
# a task table (rows CHUNK * (i - 1) + 1 .. CHUNK * i, i = the array task id),
# every minobs folder under BENCH_RESULTS:
#   KARST methods: as_alfak() run again on karst_fit.Rds with the arguments of
#     R/fit.R fit_karst() and the recorded seed (karst 1.1.4-rc2, KARST_LOCK
#     karst_db9893c), compared with the kept files; karst_rng.Rds added when
#     they agree;
#   alfak: alfak_rng.Rds (the seed rc_set_seed() set before alfakR::alfak()).
# The task key is made as scripts/run_task.R makes it and must equal the key
# in run.Rds. Rows go to OUT_DIR/chunk_<i>.tsv.
#
#   Rscript scripts/regen_alfak.R TASK_FILE OUT_DIR CHUNK
# The review round's WP5 L1 fits (paper fits at 1/2 and 1/4 of the rate, in
# Results/review) are reached through wp5_rate/46_salehi_low_regen.R, which
# runs this script inside the review image.
args <- commandArgs(TRUE)
stopifnot(length(args) == 3L)
for (f in list.files("R", full.names = TRUE)) source(f)
# BENCH_HOME is benchmark_rc in both images (rc: = RC_HOME; review: RC_HOME is the round's view of Code/rc)
source(file.path(Sys.getenv("BENCH_HOME"), "Code", "common", "regen_alfak.R"))
if (!"seed" %in% names(formals(karst::as_alfak))) stop("this karst build has no as_alfak(seed =)")
if (nzchar(Sys.getenv("ABM_CELLS"))) stop("ABM_CELLS is set: not handled")
paths <- bench_paths()
tasks <- utils::read.delim(args[[1]], stringsAsFactors = FALSE, colClasses = c(minobs = "character"))
chunk <- as.integer(args[[3]])
i <- as.integer(Sys.getenv("SLURM_ARRAY_TASK_ID"))
rows <- seq(chunk * (i - 1L) + 1L, min(chunk * i, nrow(tasks)))
cat("karst", regen_karst_build(), "| rows", min(rows), "-", max(rows), "of", nrow(tasks), "\n")
out <- list()
for (r in rows) {
  task <- tasks[r, ]
  if (!is.null(task$beta_multiple) && !is.na(task$beta_multiple)) task$pm <- karst_beta_default * task$beta_multiple
  candidate <- !is.null(task$beta_label) && !is.na(task$beta_label) && nzchar(task$beta_label)
  fit_key <- paste("paper_fit", task$source, task$dataset, task$design, task$method,
                   if (candidate) task$beta_label else "-",
                   format(task$pm, digits = 15), format(task$n0, digits = 15), format(task$nb, digits = 15), sep = "|")
  outdir <- if (candidate) {
    file.path(paths$results, "candidates", task$source, task$dataset, task$design, task$beta_label)
  } else {
    file.path(paths$results, "fits", task$source, task$dataset, task$design, task$method)
  }
  minobs <- as.numeric(strsplit(task$minobs, ",", fixed = TRUE)[[1]])
  if (task$method == "alfak") {
    for (m in minobs) {
      dir <- file.path(outdir, paste0("minobs_", m))
      out[[length(out) + 1L]] <- regen_alfak_record(dir, file.path(dir, "run.Rds"), paste0("alfak/minobs_", m), fit_key)
    }
    next
  }
  # the input's times, as run_task.R reads the input
  yi <- if (task$source %in% c("abm", "misseg")) {
    sim <- read_abm_sim(task$dataset, if (task$source == "abm") paths$abm_raw else paths$misseg_raw)
    abm_input(sim, abm_designs[abm_designs$design == task$design, ])
  } else {
    salehi_input(task$dataset, ends = task$design == "ends", paths)
  }
  times <- input_times(yi)
  for (m in minobs) {
    dir <- file.path(outdir, paste0("minobs_", m))
    a <- list(minobs = m, nboot = bench_settings$nboot, n0 = task$n0, nb = task$nb,
              correct_efflux = bench_settings$correct_efflux, first_time = times[1])
    row <- tryCatch(regen_karst_dir(dir, file.path(dir, "run.Rds"), paste0("as_alfak/minobs_", m), a, fit_key),
                    error = function(e) {
                      if (grepl("cannot allocate|memory exhausted|bad_alloc", conditionMessage(e))) stop(e)
                      regen_row(dir, "karst", paste0("as_alfak/minobs_", m), result = "error",
                                detail = conditionMessage(e))
                    })
    out[[length(out) + 1L]] <- row
  }
}
regen_write_rows(out, file.path(args[[2]], sprintf("chunk_%04d.tsv", i)))
