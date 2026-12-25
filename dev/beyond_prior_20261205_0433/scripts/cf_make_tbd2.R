# TB-D2 data sets (brief W3.5m, part 1), made on the Mac with the driver study's audited generator, sourced and NOT changed.
#   Rscript scripts/cf_make_tbd2.R tbd2  [drv2_L01 ...]        the 15 new landscapes drv2_L01-L15 (landscape seeds 105001-105015)
#   Rscript scripts/cf_make_tbd2.R repro drv_L01:a drv_L02:b   reproduction check: the driver study's own ids and seeds (93001-93015),
#                                                                 units "<landscape>:<timing>", written to results/step3/confirm/tbd2_repro/
# How the id and the seed enter the generator (nothing else differs from the driver study's step 0 + step 1):
#   * dl_landscapes() (R/dl_landscape.R) hard-codes ids drv_L01-L15 and landscape_seed = 93000 + index. It is redefined in this session only:
#     ids drv2_L01-L15, landscape_seed = 105000 + index, same wavelength classes in the same order (3 each of w0.4, w0.8, w1.2, w1.6, w0.2).
#   * landscape_seed -> dl_centroids() (set.seed(landscape_seed), then the benchmark's stt_generate_centroids): the GRF background.
#   * landscape_id enters every other random stream through the keys of R/dl_design.R: the run keys (drv|<id>|founder, drv|<id>|a|restart), the sampling
#     keys (drv|<id>|<timing>|t0sample|..., |t1sample|...), the node key (<dataset_id>|nodes) and the driver draw (key "<id> drivers"), each hashed by dl_seed().
#     So drv2_* streams differ from drv_* streams although the code is the same.
#   * dl_load_abm() is redefined only to compile the driver study's src/abm_driver.cpp into THIS study's cache (nothing is written under the driver study).
# Arms A1-A3 only (the frame uses A1-A3; each arm and the control use their own keys, so skipping A4-A6 changes no data set of A1-A3).
# A (landscape, timing) unit with a record in <out>/units/ is skipped, so an interrupted run can be repeated. At most 2 such processes at a time.
script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
study <- normalizePath(file.path(dirname(script), ".."))
drv <- normalizePath(file.path(study, "..", "driver_landscape_20261204_1610"), mustWork = TRUE)
Sys.setenv(DL_STUDY = drv, DL_REPO = normalizePath(file.path(study, "..", "..")))
for (f in c("dl_landscape.R", "dl_design.R", "dl_generate.R", "dl_step0.R")) source(file.path(drv, "R", f))
dl_source_benchmark()
args <- commandArgs(TRUE)
mode <- args[[1L]]; stopifnot(mode %in% c("tbd2", "repro")); only <- args[-1L]
cache_dir <- file.path(study, "build", "cpp_cache_cf"); dir.create(cache_dir, recursive = TRUE, showWarnings = FALSE)
dl_load_abm <- function(cfg = dl_config()) {
  if (exists("dl_abm_cpp", mode = "function")) return(invisible(TRUE))
  Rcpp::sourceCpp(file.path(drv, "src", "abm_driver.cpp"), cacheDir = cache_dir, env = globalenv())
  invisible(TRUE)
}
if (mode == "tbd2") {
  dl_landscapes <- function() {
    classes <- data.frame(wavelength_class = c("w0.4", "w0.8", "w1.2", "w1.6", "w0.2"), wavelength = c(0.4, 0.8, 1.2, 1.6, 0.2), stringsAsFactors = FALSE)
    grid <- classes[rep(seq_len(nrow(classes)), each = 3L), ]
    index <- seq_len(nrow(grid))
    data.frame(landscape_id = sprintf("drv2_L%02d", index), wavelength_class = grid$wavelength_class, wavelength = grid$wavelength,
               landscape_seed = 105000L + index, stringsAsFactors = FALSE, row.names = NULL)
  }
}
cfg <- dl_config()
dl_load_abm(cfg)
arms <- dl_arms(); lands <- dl_landscapes()
out <- file.path(study, "results", "step3", "confirm", if (mode == "tbd2") "tbd2" else "tbd2_repro")
for (d in c("units", "datasets", "background", "trace")) dir.create(file.path(out, d), recursive = TRUE, showWarnings = FALSE)
units <- if (mode == "tbd2") {
  g <- expand.grid(timing = c("a", "b"), id = lands$landscape_id, stringsAsFactors = FALSE)
  g <- g[g$id %in% (if (length(only)) only else lands$landscape_id), ]
  paste(g$id, g$timing, sep = ":")
} else only
log_line <- function(...) cat(format(Sys.time(), "%H:%M:%S"), sprintf(...), "\n", sep = " ")
fp_text <- function(fp) paste0(fp$os, " / ", fp$cpp)
mismatch <- 0L
for (u in units) {
  id <- strsplit(u, ":", fixed = TRUE)[[1L]][[1L]]; timing <- strsplit(u, ":", fixed = TRUE)[[1L]][[2L]]
  L <- lands[lands$landscape_id == id, ]; stopifnot(nrow(L) == 1L)
  unit_file <- file.path(out, "units", sprintf("%s_%s.rds", id, timing))
  if (file.exists(unit_file)) { log_line("%s %s: already done", id, timing); next }
  t1 <- Sys.time()
  cen <- dl_centroids(L)
  bgfile <- file.path(out, "background", paste0(id, ".rds"))
  bg <- if (file.exists(bgfile)) readRDS(bgfile) else dl_s0_background(L, cfg, bgfile)   # step 0: the day-1440 background (with its daily trace, as W0.4 made it)
  drivers <- dl_drivers(id, timing, if (timing == "a") bg$population else NULL, cfg)
  start <- dl_s0_start(timing, bg, cfg)
  cache <- dl_new_cache()
  rows <- list(); controls <- list(); n_no_sweep <- 0L; seen <- character(); design <- list()
  for (a in 2:4) {
    arm <- arms[a, ]
    tr <- dl_trace_arm(L, timing, arm, drivers, start, cfg, cen)               # step 0: the daily trace of the arm
    saveRDS(tr, file.path(out, "trace", sprintf("%s_%s_%s.rds", id, timing, arm$arm)))
    tp <- dl_timepoints(tr, timing, cfg)
    design[[length(design) + 1L]] <- data.frame(landscape_id = id, timing = timing, arm = arm$arm, no_sweep = tp$no_sweep,
      first = if (is.null(tp$first)) NA_real_ else tp$first,
      T15 = if (tp$no_sweep) NA_real_ else unname(tp$days[["T15"]]), T50 = if (tp$no_sweep) NA_real_ else unname(tp$days[["T50"]]),
      T85 = if (tp$no_sweep) NA_real_ else unname(tp$days[["T85"]]), Tfin = if (tp$no_sweep) NA_real_ else unname(tp$days[["Tfin"]]), stringsAsFactors = FALSE)
    if (tp$no_sweep) { n_no_sweep <- n_no_sweep + 1L; next }
    ds <- dl_arm_datasets(L, timing, arm, drivers, start, tp, cfg, cen, cache = cache)   # threshold assertions on
    for (nm in names(ds)) {
      d <- ds[[nm]]
      if (identical(d$role, "control")) {
        if (!is.null(controls[[nm]])) {
          if (!identical(controls[[nm]], d)) { mismatch <- mismatch + 1L; log_line("MISMATCH: control %s differs between arms", nm) }
          next
        }
        controls[[nm]] <- d
      }
      stopifnot(!(nm %in% seen)); seen <- c(seen, nm)
      f <- file.path(out, "datasets", paste0(nm, ".rds"))
      stopifnot(!file.exists(f))
      saveRDS(d, f)
      rows[[length(rows) + 1L]] <- data.frame(
        dataset_id = nm, set = "main", role = d$role, landscape = id, wavelength_class = d$wavelength_class,
        timing = timing, arm = d$arm, timepoint_label = d$timepoint_label, depth = d$depth_label,
        t0_day = d$t0_day, t1_day = d$t1_day, interval = d$interval, control_id = d$control_id,
        t1_day_was_moved = d$t1_day_was_moved, observed_karyotypes = nrow(d$counts), scored_karyotypes = nrow(d$nodes),
        file = file.path("datasets", paste0(nm, ".rds")),
        sha256 = digest::digest(f, algo = "sha256", file = TRUE), fingerprint = fp_text(d$fingerprint),
        stringsAsFactors = FALSE)
    }
    rm(ds); gc(FALSE)
  }
  unit <- if (length(rows)) do.call(rbind, rows) else data.frame()
  attr(unit, "no_sweep_arms") <- n_no_sweep; attr(unit, "control_runs") <- cache$runs
  attr(unit, "design") <- do.call(rbind, design); attr(unit, "drivers") <- data.frame(landscape_id = id, timing = timing, driver = paste0("c", seq_along(drivers$chr)), chr = drivers$chr, dir = drivers$dir, ref = drivers$ref)
  saveRDS(unit, unit_file)
  log_line("%s %s: %d data sets (%d driver, %d control), %d arms without sweep, %d control runs, %.1f s",
           id, timing, nrow(unit), sum(unit$role == "driver"), sum(unit$role == "control"), n_no_sweep, cache$runs,
           as.numeric(difftime(Sys.time(), t1, units = "secs")))
  rm(rows, controls, cache, bg); gc(FALSE)
}
log_line("%s: control mismatches %d", mode, mismatch)
