# W0.5 step 2: the 10 pilot data sets. Rscript scripts/w05_make.R
script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
study <- normalizePath(file.path(dirname(script), ".."))
Sys.setenv(DL_STUDY = study)
for (f in c("dl_landscape.R", "dl_design.R", "dl_generate.R", "dl_step0.R")) source(file.path(study, "R", f))
cfg <- dl_config(); dl_load_abm(cfg)
arms <- dl_arms(); lands <- dl_landscapes()
out <- file.path(study, "results", "pilot", "datasets"); dir.create(out, recursive = TRUE, showWarnings = FALSE)
jobs <- list(list("drv_L01", c("a", "b"), "T50"), list("drv_L10", c("a", "b"), "T50"), list("drv_L07", "a", "T15"))
made <- character()
for (j in jobs) for (timing in j[[2]]) {
  id <- j[[1]]; L <- lands[lands$landscape_id == id, ]; cen <- dl_centroids(L)
  bg <- readRDS(file.path(study, "results/step0/background", paste0(id, ".rds")))
  drivers <- dl_drivers(id, timing, if (timing == "a") bg$population else NULL, cfg)
  start <- dl_s0_start(timing, bg, cfg)
  tr <- readRDS(file.path(study, "results/step0/trace", sprintf("%s_%s_A3.rds", id, timing)))
  tp <- dl_timepoints(tr, timing, cfg)
  stopifnot(!tp$no_sweep)
  cache <- dl_new_cache()
  ds <- dl_arm_datasets(L, timing, arms[arms$arm == "A3", ], drivers, start, tp, cfg, cen, cache = cache)
  want <- sprintf("%s_%s_A3_%s_main", id, timing, j[[3]])
  stopifnot(want %in% names(ds))
  for (nm in c(want, ds[[want]]$control_id)) {
    saveRDS(ds[[nm]], file.path(out, paste0(nm, ".rds"))); made <- c(made, nm)
    cat(nm, "interval", ds[[nm]]$interval, "nodes", nrow(ds[[nm]]$nodes), "\n")
  }
}
writeLines(made, file.path(out, "..", "datasets.txt"))
