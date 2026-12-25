# SL4 step 2b: rerun one finished ABM-alfak pilot population with patch B at full length and compare with the stored result of the old folder.
#   Rscript sl_full.R STEM ID        STEM = pilot_rate_lit | pilot_rate_probe, ID = population id. Prints only TRUE/FALSE, run time and memory.
# Same call as R/kn_population_task.R (rv_sim_run with the stored landscape, the row's beta and pop_seed, the stored record days, passages_until 0).
# Nothing of the stored result is printed or summarised.
a <- commandArgs(TRUE); stem <- a[1]; id <- a[2]
SIDE <- Sys.getenv("SL_SIDE"); OLD <- Sys.getenv("SL_OLD"); lib <- Sys.getenv("SL_LIB"); tree <- Sys.getenv("SL_TREE")
Sys.setenv(ROUND_HOME = file.path(tree, "landscape", "code"), RVSIM_LIB = lib, KN_STUDY = tree)
source(file.path(tree, "landscape", "code", "sim", "sim_api.R"))
source(file.path(tree, "landscape", "code", "sim", "landscape", "kn_landscape.R"))
stored_file <- file.path(OLD, "results", stem, "abm_alfak", paste0(id, ".rds"))
stopifnot(file.exists(stored_file), file.exists(paste0(stored_file, ".run.tsv")))
st <- readRDS(stored_file)
t <- st$row; days <- st$record_days; end_day <- max(days)
founder <- stats::setNames(5e4, paste(rep(2L, 22), collapse = "."))
vmhwm <- function() as.numeric(sub("[^0-9]*([0-9]+).*", "\\1", grep("VmHWM", readLines("/proc/self/status"), value = TRUE))) / 1024
t0 <- proc.time()[["elapsed"]]
run <- rv_sim_run(t$generator, st$landscape, founder, beta = t$beta, seed = t$pop_seed, record_days = days, passages_until = 0, end_day = end_day)
sec <- proc.time()[["elapsed"]] - t0
i_snap <- identical(run$snapshots, st$snapshots); i_pass <- identical(run$passages, st$passages); i_miss <- identical(run$missing_days, st$missing_days)
i_bytes <- identical(serialize(run$snapshots, NULL), serialize(st$snapshots, NULL))
cat(sprintf("%s\t%s\tsnapshots=%s\tbytes=%s\tpassages=%s\tmissing_days=%s\tALL=%s\tseconds_new=%.1f\tseconds_stored=%.1f\tpeak_mb=%.0f\n", stem, id, i_snap, i_bytes, i_pass, i_miss,
            i_snap && i_pass && i_miss, sec, st$seconds, vmhwm()))
