# Step 10.6 (RED): generate one new GRF landscape (patient 1) and its 8 core and 2
# stress datasets with the snapshot's generator, from the frozen configuration.
# Also used for the development smoke test (P2_BASE=p2_smoke, development seeds).
#   Rscript scripts/p2c_generate.R TASK_FILE ID
# Task columns: landscape_id, split, wavelength_class, wavelength, landscape_seed, alias_prefix.
# Dataset seed landscape_seed %% 100000 * 1000 + 20 * patient + scenario number (OLD
# p2_confirm_generate.R, run.R). Fit inputs are written under anonymous ids (alias:
# a hash of the dataset id with a secret salt kept with the key; no lambda, no number)
# and hold id, counts, interval and beta only; the key goes to the scorer's folder.
# Output RUN_RESULTS/<P2_BASE>/gen/{truth,datasets,status}/, fit_inputs/<alias>.rds,
#   key/<landscape_id>.rds
source(file.path(Sys.getenv("RUN_CODE", getwd()), "scripts", "common.R"))
source(file.path(run_code, "scripts", "p2c_common.R"))
load_stt_helpers()
base <- file.path(run_results, Sys.getenv("P2_BASE", "p2_confirm"))
cfg <- p2c_read_config()
task <- task_row(commandArgs(TRUE)[[1]], commandArgs(TRUE)[[2]])
gen <- file.path(base, "gen")
config <- p2c_stt_config(cfg, gen)
landscape <- data.frame(landscape_id = task$landscape_id, split = task$split, wavelength_class = task$wavelength_class,
                        wavelength = as.numeric(task$wavelength), landscape_seed = as.integer(task$landscape_seed),
                        stringsAsFactors = FALSE)
salt <- readLines(file.path(run_results, "p2_salt", "salt.txt"))
t0 <- proc.time()[["elapsed"]]
truth_path <- stt_generate_truth(config, landscape, patient = 1L)
truth <- readRDS(truth_path)
stopifnot(identical(truth$beta, 5e-5))
keep <- c(cfg$scenarios_core, cfg$scenarios_stress)
rows <- list()
for (s in keep) {
  sc <- config$scenarios[s, ]
  seed <- as.integer(landscape$landscape_seed %% 100000L * 1000L + 1L * 20L + s)
  p <- stt_make_dataset(config, truth, sc, config$t0, seed)
  d <- readRDS(p)
  stopifnot(identical(d$beta, 5e-5))
  alias <- paste0("x", substr(obj_hash(paste(salt, d$dataset_id)), 1, 12))
  run_save_rds(list(id = alias, counts = d$counts, interval = d$interval, beta = d$beta), file.path(base, "fit_inputs", paste0(alias, ".rds")))
  rows[[length(rows) + 1L]] <- data.frame(alias = alias, dataset_id = d$dataset_id, landscape_id = d$landscape_id,
                                          wavelength_class = d$wavelength_class, scenario = d$scenario,
                                          role = sc$role, scenario_number = s, seed = d$seed,
                                          depth_t0 = d$depth_t0, depth_t1 = d$depth_t1, stringsAsFactors = FALSE)
}
key <- do.call(rbind, rows)
run_save_rds(key, file.path(base, "key", paste0(task$landscape_id, ".rds")))
run_save_rds(list(landscape = landscape, datasets = key, seconds = proc.time()[["elapsed"]] - t0, truth_beta = truth$beta,
                  centroid_md5 = obj_hash(as.vector(truth$centroids)), host = Sys.info()[["nodename"]], peak_mb = peak_rss_mb()),
             file.path(gen, "status", paste0(task$landscape_id, ".rds")))
cat(task$landscape_id, "done", nrow(key), "datasets\n")
