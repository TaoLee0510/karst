# Step 0 checks C0-C7 of the driver-landscape study (brief W0.2) and a few
# extra unit checks (X1-X7). Run from the study folder:
#   Rscript checks/run_step0_checks.R
# Output: checks/out/step0_checks.txt (PASS or FAIL per check, with evidence).
#
# Every run is short (horizons of at most 200 days). Where the plan's day 1440
# matters, a short first-time-point day stands in for it; each check says so.

script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
study <- normalizePath(file.path(dirname(script), ".."))
Sys.setenv(DL_STUDY = study)
for (f in c("dl_landscape.R", "dl_design.R", "dl_generate.R")) source(file.path(study, "R", f))
source(file.path(study, "checks", "check_helpers.R"))
cfg <- dl_config()
dl_load_abm(cfg)
out_dir <- file.path(study, "checks", "out")
dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)

# Every run's largest division probability goes here (check C5).
max_divide_log <- new.env()
max_divide_log$rows <- data.frame(run = character(), max_divide = numeric(), stringsAsFactors = FALSE)
note_trace <- function(trace, run) {
  if (is.null(trace)) return(invisible())
  max_divide_log$rows[nrow(max_divide_log$rows) + 1L, ] <- list(run, max(trace$max_divide, na.rm = TRUE))
}

source(file.path(study, "checks", "checks_c0_c3.R"))
source(file.path(study, "checks", "checks_c4_c7.R"))
source(file.path(study, "checks", "checks_extra.R"))

results <- list()
run_check <- function(id, title, fun) {
  cat(sprintf("[%s] %s ...\n", id, title))
  elapsed <- system.time(res <- tryCatch(fun(), error = function(e) check_result(FALSE, paste("ERROR:", conditionMessage(e)))))
  res$id <- id; res$title <- title; res$seconds <- unname(elapsed[["elapsed"]])
  results[[id]] <<- res
  cat(sprintf("    %s (%.1f s)\n", if (res$pass) "PASS" else "FAIL", res$seconds))
}

total <- system.time({
  run_check("C0", "dl_config() equals the benchmark's constants", c0_config)
  run_check("C1", "no driver (and step with m = 1): counts identical to the benchmark's stt_abm_cpp", c1_identical)
  run_check("C2", "R fitness equals simulator fitness on 10,000 random karyotypes", c2_fitness)
  run_check("C3", "favoured step multiplies fitness by m, other steps by 1 (step) or m, 1/m (linear)", c3_steps)
  run_check("C4", "timing (a), short: arms start from one population and share the t0 samples", c4_timing_a)
  run_check("C6", "snapshot run reproduces trace run; same data set twice is identical", c6_snapshot)
  run_check("C7", "timing (b), short: step with m = 1 equals its control", c7_timing_b)
  run_check("C5", "max_divide < 1 in every run of these checks", c5_max_divide)
  run_check("X1", "seeds: SHA-256 construction, keys", x1_seeds)
  run_check("X2", "driver selection and reference (section 5.2)", x2_selection)
  run_check("X3", "favoured partners and nodes", x3_partners_nodes)
  run_check("X4", "time points from synthetic traces (section 5.3)", x4_timepoints)
  run_check("X5", "data-set ids, count matrix, sampling independent of population order", x5_ids_sampling)
  run_check("X6", "audit F1: fingerprint, background hash, threshold assertion", x6_guards)
  run_check("X7", "audit F2-F5: trace start, moved days, dl_drivers, data-set fields, control cache", x7_fixes)
})
write_report(results, total, file.path(out_dir, "step0_checks.txt"))
cat(readLines(file.path(out_dir, "step0_checks.txt")), sep = "\n")
