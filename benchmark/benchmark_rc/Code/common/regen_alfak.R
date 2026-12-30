# benchmark_rc: seed records of every alfak-format output (Tao 2026-12-04,
# DECISIONS.md 2026-12-04 12:52). Sourced by the family drivers
# (Code/rc/paper/scripts/regen_alfak.R, Code/rc/kester/regen_alfak.R,
# Code/review/lib/regen_alfak_task.R), after Code/common/repro.R.
#
# KARST: karst 1.1.4-rc1 (50e5889) drew as_alfak()'s posterior draws from the
# caller's random stream, which the fit scripts seeded just before the call
# (rc_set_seed("as_alfak/minobs_<m>")); the seed is in run.Rds (prov$stages) but
# not beside the alfak files. karst 1.1.4-rc2 takes `seed` and returns `rng`.
# regen_karst_dir() runs as_alfak() again on the kept fit (karst_fit.Rds), with
# the arguments of the original call and the recorded seed, writes the outputs
# to a scratch folder and compares each alfak file with the kept one
# (identical, or equal within rc_compare()'s tolerance). When every file
# agrees, karst_rng.Rds (as_alfak()'s `rng` and the benchmark's record) is added
# to the folder and nothing else changes; otherwise the folder is left as it
# is and the row says "differs".
#
# ALFA-K: alfakR::alfak() takes no seed; its draws follow rc_set_seed(stage)
# just before the call. regen_alfak_record() writes alfak_rng.Rds: that seed,
# the generator kinds, the stage and the task key, so that set.seed(seed)
# with those kinds before the same call reproduces the fit.
#
# A recorded seed is checked against the task key (rc_seed_of(benchmark_rc |
# key | stage)); a folder that already holds its record is skipped.

regen_files <- c("bootstrap_res.Rds", "landscape.Rds", "landscape_posterior_samples.Rds", "xval.Rds")
regen_kind <- c("Mersenne-Twister", "Inversion", "Rejection")

# The karst build in use: version, library folder and the commit its folder
# names (karst_<commit>). rc_package_build() keeps only the folder above the
# build's and so cannot tell two builds apart.
regen_karst_build <- function() {
  lib <- dirname(find.package("karst"))
  c(version = as.character(utils::packageVersion("karst")), library = lib, commit = sub("^karst_", "", basename(lib)))
}

regen_row <- function(dir, kind, stage, seed = NA_integer_, result, detail = "") {
  data.frame(dir = dir, kind = kind, stage = stage, seed = seed, result = result, detail = detail,
             stringsAsFactors = FALSE)
}

# The seed of `stage` recorded in a run's provenance, checked against its key.
regen_recorded_seed <- function(prov, stage) {
  if (is.null(prov) || is.null(prov$stages) || !stage %in% names(prov$stages)) return(NA_integer_)
  seed <- as.integer(prov$stages[[stage]])
  expected <- rc_seed_of(paste("benchmark_rc", prov$task_key, stage, sep = "|"))
  if (!identical(as.integer(expected), seed)) {
    stop("recorded seed of ", stage, " (", seed, ") does not follow from the task key ", prov$task_key, call. = FALSE)
  }
  seed
}

regen_save <- function(object, path) {
  tmp <- file.path(dirname(path), paste0(".", basename(path), ".", Sys.getpid(), ".tmp"))
  saveRDS(object, tmp)
  if (!file.rename(tmp, path)) stop("could not write ", path, call. = FALSE)
  invisible(path)
}

# Same object (identical), or equal within rc_compare()'s tolerance.
regen_compare <- function(kept, new) {
  a <- readRDS(kept); b <- readRDS(new)
  if (identical(a, b)) return(c(result = "identical", detail = ""))
  d <- rc_compare(a, b)
  if (!nrow(d)) return(c(result = "equal", detail = ""))
  c(result = "differs", detail = paste(utils::head(paste(d$path, d$problem, d$detail), 3L), collapse = "; "))
}

# One minobs folder of a KARST fit. `run_file` holds the run's status and
# provenance (the folder's run.Rds, or the fit folder's for the review round);
# `args` are as_alfak()'s arguments of the original call, without the fit.
regen_karst_dir <- function(dir, run_file, stage, args, key = NULL) {
  if (!file.exists(run_file)) return(regen_row(dir, "karst", stage, result = "no run.Rds"))
  run <- readRDS(run_file)
  if (!identical(run$status, "ok")) return(regen_row(dir, "karst", stage, result = "fit not ok"))
  if (file.exists(file.path(dir, "karst_rng.Rds"))) return(regen_row(dir, "karst", stage, result = "recorded before"))
  if (!is.null(key) && !identical(run$prov$task_key, key)) {
    return(regen_row(dir, "karst", stage, result = "key differs", detail = paste(run$prov$task_key, "vs", key)))
  }
  seed <- regen_recorded_seed(run$prov, stage)
  if (is.na(seed)) return(regen_row(dir, "karst", stage, result = "no recorded seed"))
  fit <- readRDS(file.path(dir, "karst_fit.Rds"))
  out <- do.call(karst::as_alfak, c(list(fit), args, list(seed = seed)))
  scratch <- file.path(tempdir(), "regen_alfak", sprintf("%s_%d", basename(dir), Sys.getpid()))
  unlink(scratch, recursive = TRUE)
  on.exit(unlink(scratch, recursive = TRUE), add = TRUE)
  karst::write_alfak_outputs(out, scratch)
  checks <- vapply(regen_files, function(f) {
    if (!file.exists(file.path(dir, f))) return(c(result = "missing", detail = f))
    regen_compare(file.path(dir, f), file.path(scratch, f))
  }, character(2))
  results <- checks["result", ]
  verdict <- if (all(results == "identical")) "identical" else if (all(results %in% c("identical", "equal"))) "equal" else
    "differs"
  detail <- paste(sprintf("%s: %s %s", colnames(checks), results, checks["detail", ])[results != "identical"],
                  collapse = " | ")
  if (verdict != "differs") {
    record <- c(out$rng, list(benchmark = list(
      stage = stage, task_key = run$prov$task_key, args = args, compared = stats::setNames(results, regen_files),
      regenerated_with = regen_karst_build(), regenerated = format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z"),
      note = paste("as_alfak() rerun on karst_fit.Rds with this seed reproduces the files of this folder",
                   "(made by the fit's own call: rc_set_seed(stage) then as_alfak())"))))
    regen_save(record, file.path(dir, "karst_rng.Rds"))
  }
  regen_row(dir, "karst", stage, seed, verdict, detail)
}

# One minobs folder of an ALFA-K fit.
regen_alfak_record <- function(dir, run_file, stage, key = NULL) {
  if (!file.exists(run_file)) return(regen_row(dir, "alfak", stage, result = "no run.Rds"))
  run <- readRDS(run_file)
  if (!identical(run$status, "ok")) return(regen_row(dir, "alfak", stage, result = "fit not ok"))
  if (file.exists(file.path(dir, "alfak_rng.Rds"))) return(regen_row(dir, "alfak", stage, result = "recorded before"))
  if (!is.null(key) && !identical(run$prov$task_key, key)) {
    return(regen_row(dir, "alfak", stage, result = "key differs", detail = paste(run$prov$task_key, "vs", key)))
  }
  seed <- regen_recorded_seed(run$prov, stage)
  if (is.na(seed)) return(regen_row(dir, "alfak", stage, result = "no recorded seed"))
  regen_save(list(seed = seed, kind = regen_kind, stage = stage, task_key = run$prov$task_key,
                  alfakR = run$package %||% NA_character_,
                  note = paste("alfakR::alfak() takes no seed: RNGkind(kind); set.seed(seed) just before the same call",
                               "reproduces this folder")),
             file.path(dir, "alfak_rng.Rds"))
  regen_row(dir, "alfak", stage, seed, "recorded")
}

# Rows of a driver, written to OUT (a .tsv) atomically.
regen_write_rows <- function(rows, out) {
  dir.create(dirname(out), recursive = TRUE, showWarnings = FALSE)
  # no folder to record (e.g. C5 tasks of horizon > 1): a header-only table
  tab <- if (length(rows)) do.call(rbind, rows) else
    regen_row(character(0), character(0), character(0), integer(0), result = character(0), detail = character(0))
  tmp <- paste0(out, ".tmp", Sys.getpid())
  utils::write.table(tab, tmp, sep = "\t", quote = FALSE, row.names = FALSE, na = "NA")
  if (!file.rename(tmp, out)) stop("could not write ", out, call. = FALSE)
  cat(sprintf("%d rows: %s\n", nrow(tab), paste(names(table(tab$result)), table(tab$result), collapse = ", ")))
  invisible(tab)
}
