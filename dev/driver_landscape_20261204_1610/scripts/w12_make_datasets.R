# W1.2 part A: all step-1 data sets, made on this Mac (the HPC only fits).
#   Rscript scripts/w12_make_datasets.R main      [landscape ...]   # the main set (10% rule)
#   Rscript scripts/w12_make_datasets.R sens1pct  [landscape ...]   # sensitivity set (1% rule, L07 L08 L10, timing a)
# Optional landscape arguments (for example drv_L01) restrict the run; without them every
# landscape of the set is made. A (landscape, timing) unit that has a record in
# <out>/units/ is skipped, so an interrupted run can be repeated.
#
# main:     data sets in results/step1/datasets/<dataset_id>.rds, from the saved step-0
#           traces (results/step0/trace) and the plan's rule (max_fraction_a = 0.10).
# sens1pct: data sets in results/step1/datasets_sens1pct/, ids "drvs1_L07_a_...". Every
#           key of the set carries an added element "sens1pct" (run, both samples, node
#           subsample), the ceiling is 1%, and the traces are re-run under the new keys,
#           so that no key and no id collides with the main set. The start (the day-1440
#           background of step 0) is shared; it is not a new simulation.
# Both write units/<landscape>_<timing>.rds (the manifest rows of the unit).
# The audited study code is sourced and not changed; the sens1pct key functions are
# redefined in this session only.
script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
study <- normalizePath(file.path(dirname(script), ".."))
Sys.setenv(DL_STUDY = study)
for (f in c("dl_landscape.R", "dl_design.R", "dl_generate.R", "dl_step0.R")) source(file.path(study, "R", f))
dl_source_benchmark()
args <- commandArgs(TRUE)
set <- args[[1L]]
stopifnot(set %in% c("main", "sens1pct"))
only <- args[-1L]
cfg <- dl_config()
if (set == "sens1pct") {
  cfg$max_fraction_a <- 0.01
  local({
    suffix <- function(key) paste(key, "sens1pct", sep = "|")
    orig <- list(restart = dl_key_restart, t0 = dl_key_t0sample, t1 = dl_key_t1sample,
                 nodes = dl_key_nodes, ids = dl_dataset_ids)
    dl_key_restart <<- function(landscape_id) suffix(orig$restart(landscape_id))
    dl_key_t0sample <<- function(...) suffix(orig$t0(...))
    dl_key_t1sample <<- function(...) suffix(orig$t1(...))
    dl_key_nodes <<- function(dataset_id) suffix(orig$nodes(dataset_id))
    dl_dataset_ids <<- function(...) {
      r <- orig$ids(...)
      list(dataset_id = sub("^drv_", "drvs1_", r$dataset_id), control_id = sub("^drv_", "drvs1_", r$control_id))
    }
  })
}
dl_load_abm(cfg)
arms <- dl_arms(); lands <- dl_landscapes()
root <- file.path(study, "results", "step1")
out <- file.path(root, if (set == "main") "datasets" else "datasets_sens1pct")
dir.create(file.path(out, "units"), recursive = TRUE, showWarnings = FALSE)
trace_dir <- file.path(root, "sens1pct_trace")
if (set == "sens1pct") dir.create(trace_dir, recursive = TRUE, showWarnings = FALSE)
timings <- if (set == "main") c("a", "b") else "a"
if (set == "sens1pct") {
  # Confirm from the exploratory 1% run which landscapes change c1 (and report c2, c3).
  d10 <- utils::read.delim(file.path(study, "results/step0/drivers.tsv"), stringsAsFactors = FALSE)
  d01 <- utils::read.delim(file.path(study, "results/step0/explore_ceiling_1pct/drivers.tsv"), stringsAsFactors = FALSE)
  d10 <- d10[d10$timing == "a", ]; d01 <- d01[d01$timing == "a", ]
  key <- function(d) paste(d$landscape_id, d$driver)
  m <- merge(transform(d10, k = key(d10)), transform(d01, k = key(d01)), by = "k", all = TRUE, suffixes = c("_10", "_1"))
  m$changed <- is.na(m$chr_10) | is.na(m$chr_1) | m$chr_10 != m$chr_1 | m$dir_10 != m$dir_1 | m$ref_10 != m$ref_1
  chg <- m[m$changed %in% TRUE, c("k", "chr_10", "dir_10", "chr_1", "dir_1")]
  utils::write.table(chg, file.path(root, "sens1pct_changed_slots.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
  c1 <- sort(unique(sub(" c1$", "", m$k[m$changed %in% TRUE & grepl(" c1$", m$k)])))
  cat("landscapes whose c1 changes under the 1% ceiling:", c1, "\n")
  stopifnot(identical(c1, c("drv_L07", "drv_L08", "drv_L10")))
  lands <- lands[lands$landscape_id %in% c1, ]
}
if (length(only)) lands <- lands[lands$landscape_id %in% only, ]
log_line <- function(...) cat(format(Sys.time(), "%H:%M:%S"), sprintf(...), "\n", sep = " ")
fp_text <- function(fp) paste0(fp$os, " / ", fp$cpp)
t_all <- Sys.time()
mismatch <- 0L
for (i in seq_len(nrow(lands))) for (timing in timings) {
  L <- lands[i, ]; id <- L$landscape_id
  unit_file <- file.path(out, "units", sprintf("%s_%s.rds", id, timing))
  if (file.exists(unit_file)) { log_line("%s %s: already done", id, timing); next }
  t1 <- Sys.time()
  cen <- dl_centroids(L)
  bg <- readRDS(file.path(study, "results/step0/background", paste0(id, ".rds")))
  drivers <- dl_drivers(id, timing, if (timing == "a") bg$population else NULL, cfg)
  start <- dl_s0_start(timing, bg, cfg)
  cache <- dl_new_cache()
  rows <- list(); controls <- list(); n_no_sweep <- 0L; dsets_seen <- character()
  for (a in 2:nrow(arms)) {
    arm <- arms[a, ]
    tr <- if (set == "main") readRDS(file.path(study, "results/step0/trace", sprintf("%s_%s_%s.rds", id, timing, arm$arm))) else {
      tf <- file.path(trace_dir, sprintf("%s_%s_%s.rds", id, timing, arm$arm))
      if (file.exists(tf)) readRDS(tf) else { x <- dl_trace_arm(L, timing, arm, drivers, start, cfg, cen); saveRDS(x, tf); x }
    }
    tp <- dl_timepoints(tr, timing, cfg)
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
      stopifnot(!(nm %in% dsets_seen)); dsets_seen <- c(dsets_seen, nm)
      f <- file.path(out, paste0(nm, ".rds"))
      stopifnot(!file.exists(f))
      saveRDS(d, f)
      rows[[length(rows) + 1L]] <- data.frame(
        dataset_id = nm, set = set, role = d$role, landscape = id, wavelength_class = d$wavelength_class,
        timing = timing, arm = d$arm, timepoint_label = d$timepoint_label, depth = d$depth_label,
        t0_day = d$t0_day, t1_day = d$t1_day, interval = d$interval, control_id = d$control_id,
        t1_day_was_moved = d$t1_day_was_moved, observed_karyotypes = nrow(d$counts), scored_karyotypes = nrow(d$nodes),
        file = file.path(basename(out), paste0(nm, ".rds")),
        sha256 = digest::digest(f, algo = "sha256", file = TRUE), fingerprint = fp_text(d$fingerprint),
        stringsAsFactors = FALSE)
    }
    rm(ds); gc(FALSE)
  }
  unit <- if (length(rows)) do.call(rbind, rows) else data.frame()
  attr(unit, "no_sweep_arms") <- n_no_sweep
  attr(unit, "control_runs") <- cache$runs
  saveRDS(unit, unit_file)
  log_line("%s %s: %d data sets (%d driver, %d control), %d arms without sweep, %d control runs, %.1f s",
           id, timing, nrow(unit), sum(unit$role == "driver"), sum(unit$role == "control"), n_no_sweep, cache$runs,
           as.numeric(difftime(Sys.time(), t1, units = "secs")))
  rm(rows, controls, cache, bg); gc(FALSE)
}
log_line("%s set done: control mismatches %d; total %.1f s", set, mismatch,
         as.numeric(difftime(Sys.time(), t_all, units = "secs")))
