# P2 confirmation: generate one new GRF landscape (patient 1) and its datasets
# with the own benchmark's generator (snapshot of benchmark/sparse_two_timepoint).
# Run only after the development verdict and the freeze (p2/freeze/).
#   Rscript scripts/p2_confirm_generate.R TASK_FILE ID
# Task columns: landscape_id, split, wavelength_class, wavelength, landscape_seed.
# Scenarios: the 8 core ones and shift_500_700_360d (11), turned_3000_100_360d
# (14), with their numbers in the full configuration; dataset seed
# landscape_seed %% 100000 * 1000 + 20 * patient + scenario number (run.R).
# Output RUN_RESULTS/p2/confirm/gen/{truth,datasets}/ (generator layout),
#   .../fit_inputs/<dataset_id>.rds (counts, interval, beta, id only),
#   .../nodes/<dataset_id>.rds (stt_scoring_nodes()).
source(file.path(Sys.getenv("RUN_CODE", getwd()), "scripts", "common.R"))
load_stt_helpers()
args <- commandArgs(TRUE)
task <- task_row(args[[1]], args[[2]])
gen <- file.path(run_results, "p2", "confirm", "gen")
config <- stt_config(output_dir = gen)
landscape <- data.frame(landscape_id = task$landscape_id, split = task$split, wavelength_class = task$wavelength_class,
                        wavelength = as.numeric(task$wavelength), landscape_seed = as.integer(task$landscape_seed),
                        stringsAsFactors = FALSE)
# one compile cache per process (shared caches collide on a node)
cache <- file.path(tempdir(), "stt_cpp"); dir.create(cache, showWarnings = FALSE)
Rcpp::sourceCpp(file.path(snap, "benchmark", "sparse_two_timepoint", "abm.cpp"), cacheDir = cache, env = globalenv())
t0 <- proc.time()[["elapsed"]]
truth_path <- stt_generate_truth(config, landscape, patient = 1L)
truth <- readRDS(truth_path)
keep <- c(which(config$scenarios$role == "core"), match(c("shift_500_700_360d", "turned_3000_100_360d"), config$scenarios$scenario))
stopifnot(length(keep) == 10L, identical(keep[9:10], c(11L, 14L)))
rows <- list()
for (s in keep) {
  sc <- config$scenarios[s, ]
  seed <- as.integer(landscape$landscape_seed %% 100000L * 1000L + 1L * 20L + s)
  p <- stt_make_dataset(config, truth, sc, config$t0, seed)
  d <- readRDS(p)
  run_save_rds(list(dataset_id = d$dataset_id, counts = d$counts, interval = d$interval, beta = d$beta),
               file.path(gen, "fit_inputs", paste0(d$dataset_id, ".rds")))
  nodes <- stt_scoring_nodes(d$counts, config$scoring$min_cn, config$scoring$max_cn, config$scoring$d1_cap,
                             config$scoring$d2_cap, d$seed)
  run_save_rds(nodes, file.path(gen, "nodes", paste0(d$dataset_id, ".rds")))
  rows[[length(rows) + 1L]] <- data.frame(dataset_id = d$dataset_id, landscape_id = d$landscape_id,
                                          wavelength_class = d$wavelength_class, scenario = d$scenario,
                                          role = sc$role, scenario_number = s, seed = d$seed,
                                          depth_t0 = d$depth_t0, depth_t1 = d$depth_t1, stringsAsFactors = FALSE)
}
run_save_rds(list(landscape = landscape, datasets = do.call(rbind, rows), seconds = proc.time()[["elapsed"]] - t0,
                  centroid_md5 = obj_hash(as.vector(truth$centroids))),
             file.path(gen, "status", paste0(task$landscape_id, ".rds")))
cat(task$landscape_id, "done\n")
