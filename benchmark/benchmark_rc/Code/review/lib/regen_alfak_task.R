# benchmark_rc: seed records of the review round's and part E's alfak-format
# outputs (DECISIONS.md 2026-12-04 12:52; Code/common/regen_alfak.R). LIST_FILE
# holds one fit folder of lib/methods.R rv_fit_method() per line (its run.Rds
# with method, settings and provenance); this task takes lines FROM..TO (one
# row of the task table brc_review.sh regen_alfak writes). In each minobs folder:
#   KARST methods: as_alfak() run again on karst_fit.Rds with rv_fit_method()'s
#     arguments (nboot 500, the run's n0 and nb, correct_efflux TRUE, first_time =
#     the first column time of the counts the fit received: 0 for part E, whose
#     columns are days since the first visit; the dataset's for the simulations;
#     the culture's for Curtis) and the recorded seed, compared with the kept
#     files; karst_rng.Rds added when they agree;
#   alfak_dev, alfak_main: alfak_rng.Rds (the seed rc_set_seed() set before alfakR::alfak()).
# KARST comes from REGEN_KARST_LIB (karst 1.1.4-rc2, db9893c), put first on the
# library path here: round_env.sh fixes the round's build for every other job.
# Rows go to OUT_DIR/chunk_<FROM>.tsv.
#
#   Rscript lib/regen_alfak_task.R LIST_FILE OUT_DIR FROM TO
args <- commandArgs(trailingOnly = TRUE)
stopifnot(length(args) == 4L)
lib <- Sys.getenv("REGEN_KARST_LIB")
if (!nzchar(lib) || !dir.exists(file.path(lib, "karst"))) stop("REGEN_KARST_LIB must hold the karst build to use")
if ("karst" %in% loadedNamespaces()) stop("karst was loaded before its library could be chosen")
.libPaths(c(lib, .libPaths()))
if (!identical(normalizePath(dirname(find.package("karst"))), normalizePath(lib))) stop("karst not taken from ", lib)
if (!"seed" %in% names(formals(karst::as_alfak))) stop("this karst build has no as_alfak(seed =)")
source(file.path(Sys.getenv("BENCH_HOME"), "Code", "common", "regen_alfak.R"))
dirs <- readLines(args[[1L]])
dirs <- dirs[nzchar(dirs)]
take <- seq(as.integer(args[[3L]]), min(as.integer(args[[4L]]), length(dirs)))
cat("karst", regen_karst_build(), "| folders", min(take), "-", max(take), "of", length(dirs), "\n")
karst_methods <- c("karst", "karst_pairwise", "karst_state_space")
# The time of the first column of the counts rv_fit_method() received (its
# `times[1L]`): the fit keeps the counts with columns t0, t1, ... only.
first_time_of <- function(run) {
  s <- run$settings
  home <- Sys.getenv("ROUND_HOME")
  x <- if (!is.null(s$expansion)) {
    return(0)  # expansion/fits/20_fit_task.R: days since the first visit (checked there: rel[1] == 0)
  } else if (s$origin %in% c("sim", "paper")) {
    id <- s$dataset_id
    parts <- strsplit(id, "__", fixed = TRUE)[[1L]]
    readRDS(file.path(home, "data", "sim", parts[[1L]], "datasets", parts[[2L]], paste0(id, ".rds")))$counts
  } else if (identical(s$origin, "real")) {
    if (!exists("curtis_read", mode = "function")) source(file.path(home, "wp3_curtis", "pilot_lib.R"))
    parts <- strsplit(s$dataset_id, "__", fixed = TRUE)[[1L]]
    curtis_read(parts[[1L]], parts[[2L]])
  } else stop("no rule for the first time of origin ", s$origin)
  first <- as.numeric(colnames(x))[1L]
  if (!is.finite(first)) stop("no column time in the input of ", s$dataset_id)
  first
}
out <- list()
for (d in dirs[take]) {
  run_file <- file.path(d, "run.Rds")
  if (!file.exists(run_file)) {
    out[[length(out) + 1L]] <- regen_row(d, NA_character_, NA_character_, result = "no run.Rds")
    next
  }
  run <- readRDS(run_file)
  if (!identical(run$status, "ok")) {
    out[[length(out) + 1L]] <- regen_row(d, run$method, NA_character_, result = "fit not ok")
    next
  }
  for (m in run$settings$minobs) {
    dir <- file.path(d, paste0("minobs_", m))
    if (run$method %in% karst_methods) {
      stage <- paste0("as_alfak/minobs_", m)
      row <- tryCatch({
        first <- first_time_of(run)
        a <- list(minobs = m, nboot = 500, n0 = run$settings$n0, nb = run$settings$nb, correct_efflux = TRUE,
                  first_time = first)
        regen_karst_dir(dir, run_file, stage, a)
      }, error = function(e) {
        if (grepl("cannot allocate|memory exhausted|bad_alloc", conditionMessage(e))) stop(e)
        regen_row(dir, "karst", stage, result = "error", detail = conditionMessage(e))
      })
    } else {
      row <- regen_alfak_record(dir, run_file, paste0("alfak/", run$method, "/minobs_", m))
    }
    out[[length(out) + 1L]] <- row
  }
}
regen_write_rows(out, file.path(args[[2L]], sprintf("chunk_%06d.tsv", min(take))))
