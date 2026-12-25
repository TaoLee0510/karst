# Step 06.1 (RED): rebuild the truth of a development landscape that has no
# truth file (dev_L13-L15, wavelength 0.2) with stt_generate_truth() of the
# snapshot (same landscape id, landscape seed and ABM seed landscape_seed * 100 + 1).
#   Rscript scripts/o_truth.R TASK_FILE ID      (task column: landscape_id)
# Output RUN_RESULTS/p1_oracle/truth/<landscape_id>_P01.rds and a record of the run.
source(file.path(Sys.getenv("RUN_CODE", getwd()), "scripts", "common.R"))
load_stt_helpers()
task <- task_row(commandArgs(TRUE)[[1]], commandArgs(TRUE)[[2]])
cfg <- stt_config(output_dir = file.path(run_results, "p1_oracle"))
land <- cfg$landscapes[cfg$landscapes$landscape_id == task$landscape_id, ]
stopifnot(nrow(land) == 1L, land$split == "dev")
t0 <- proc.time()[["elapsed"]]
path <- stt_generate_truth(cfg, land, 1L)
tr <- readRDS(path)
run_save_rds(list(landscape_id = land$landscape_id, path = path, seconds = proc.time()[["elapsed"]] - t0, host = Sys.info()[["nodename"]],
                  platform = R.version$platform, peak_mb = peak_rss_mb(), beta = tr$beta, wavelength = tr$wavelength,
                  n_snapshots = length(tr$snapshots), cells_1440 = sum(tr$snapshots[["1440"]])),
             file.path(run_results, "p1_oracle", "truth", paste0(land$landscape_id, "_record.rds")))
cat(land$landscape_id, "done\n")
