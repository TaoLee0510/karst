# W0.4: measurements on the 15 landscapes, both timings.
#   Rscript scripts/w04_measure.R main      # plan rule (10% ceiling), steps 1-6
#   Rscript scripts/w04_measure.R explore   # exploratory: 1% ceiling, timing (a) only (steps 2-6)
# Output: results/step0/ (main) or results/step0/explore_ceiling_1pct/ (explore).
script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
study <- normalizePath(file.path(dirname(script), ".."))
Sys.setenv(DL_STUDY = study)
for (f in c("dl_landscape.R", "dl_design.R", "dl_generate.R", "dl_step0.R")) source(file.path(study, "R", f))
options(warn = 1)   # added after the first run, to print warnings as they occur
mode <- commandArgs(TRUE)[1L]
stopifnot(mode %in% c("main", "explore"))
cfg <- dl_config()
if (mode == "explore") cfg$max_fraction_a <- 0.01   # the only change
dl_load_abm(cfg)
root <- file.path(study, "results", "step0")
out <- if (mode == "main") root else file.path(root, "explore_ceiling_1pct")
for (d in c("trace")) dir.create(file.path(out, d), recursive = TRUE, showWarnings = FALSE)
timings <- if (mode == "main") c("a", "b") else "a"
arms <- dl_arms(); lands <- dl_landscapes()
t_start <- Sys.time()
log_line <- function(...) cat(format(Sys.time(), "%H:%M:%S"), sprintf(...), "\n")

design <- list(); drv_rows <- list(); step_rows <- list(); bgmax <- list(); wall <- list()
for (i in seq_len(nrow(lands))) {
  L <- lands[i, ]; id <- L$landscape_id; cen <- dl_centroids(L)
  t1 <- Sys.time()
  # Step 1: background (the main run makes it; the exploratory run reads it).
  bgfile <- file.path(root, "background", paste0(id, ".rds"))
  if (mode == "main") bg <- dl_s0_background(L, cfg, bgfile) else bg <- readRDS(bgfile)
  bgmax[[id]] <- data.frame(landscape_id = id, max_divide = max(bg$trace$max_divide, na.rm = TRUE),
                            cells = sum(bg$population), clones = length(bg$population), sha256 = bg$sha256)
  for (timing in timings) {
    drivers <- dl_drivers(id, timing, if (timing == "a") bg$population else NULL, cfg)
    start <- dl_s0_start(timing, bg, cfg)
    # Step 2: driver record.
    fav0 <- if (timing == "a") vapply(seq_along(drivers$chr), function(k)
      dl_favoured_fraction(bg$population, drivers$chr[k], drivers$dir[k], drivers$ref[k]), numeric(1)) else rep(NA_real_, length(drivers$chr))
    drv_rows[[length(drv_rows) + 1L]] <- data.frame(
      landscape_id = id, timing = timing, driver = paste0("c", seq_along(drivers$chr)),
      chr = drivers$chr, dir = drivers$dir, ref = drivers$ref, favoured_fraction_1440 = fav0,
      skipped = if (nrow(drivers$skipped)) paste(sprintf("chr%d [%s]", drivers$skipped$chromosome, drivers$skipped$reason), collapse = " | ") else "",
      stringsAsFactors = FALSE)
    # Step 3: traces of A0-A6; the control A0 is traced once.
    for (a in seq_len(nrow(arms))) {
      arm <- arms[a, ]
      tr <- dl_trace_arm(L, timing, arm, drivers, start, cfg, cen)
      saveRDS(tr, file.path(out, "trace", sprintf("%s_%s_%s.rds", id, timing, arm$arm)))
      if (arm$arm == "A0") next
      tp <- dl_timepoints(tr, timing, cfg)
      nd <- dl_arm_driver(arm, drivers)$chr
      row <- data.frame(
        landscape_id = id, wavelength_class = L$wavelength_class, timing = timing, arm = arm$arm,
        drivers = paste(nd, collapse = ","), directions = paste(drivers$dir[seq_along(nd)], collapse = ","),
        references = paste(drivers$ref[seq_along(nd)], collapse = ","),
        no_sweep = tp$no_sweep, max_divide = max(tr$max_divide, na.rm = TRUE), stringsAsFactors = FALSE)
      if (tp$no_sweep) {
        row$fav1_first <- NA_real_
        row$first <- if (is.na(tp$first)) NA_real_ else tp$first
      } else {
        row$first <- tp$first
        row$fav1_first <- tr$fav_1[tr$day == tp$first][1L]
        for (lab in c("T15", "T50", "T85", "Tfin")) {
          row[[paste0(lab, "_raw")]] <- unname(tp$raw[[lab]])
          row[[paste0(lab, "_used")]] <- unname(tp$days[[lab]])
          row[[paste0(lab, "_moved")]] <- unname(tp$moved[[lab]])
          row[[paste0(lab, "_forecast")]] <- unname(tp$forecast[[lab]])
          row[[paste0("int_", lab)]] <- unname(tp$days[[lab]] - tp$first)
        }
        row$any_moved <- any(tp$moved[!is.na(tp$moved)] != 0)
        row$n_moved <- sum(tp$moved[!is.na(tp$moved)] != 0)
        row$t85_missing <- tp$t85_missing
      }
      design[[length(design) + 1L]] <- row
    }
    # Step 5: the background's own one-step differences at the first time point.
    pop0 <- if (timing == "a") bg$population else dl_founder(cfg)
    st <- dl_s0_steps(pop0, cen, L$wavelength)
    step_rows[[length(step_rows) + 1L]] <- data.frame(
      landscape_id = id, timing = timing, wavelength_class = L$wavelength_class,
      n_karyotypes = length(unique(st$karyotype)), n_pairs = nrow(st), n_nonpositive = sum(is.na(st$delta)),
      q50 = unname(stats::quantile(abs(st$delta), 0.50, na.rm = TRUE)),
      q90 = unname(stats::quantile(abs(st$delta), 0.90, na.rm = TRUE)),
      q99 = unname(stats::quantile(abs(st$delta), 0.99, na.rm = TRUE)), stringsAsFactors = FALSE)
  }
  wall[[id]] <- as.numeric(difftime(Sys.time(), t1, units = "secs"))
  log_line("%s done in %.1f s", id, wall[[id]])
}
bind <- function(x) { cols <- unique(unlist(lapply(x, names))); do.call(rbind, lapply(x, function(r) { for (c in setdiff(cols, names(r))) r[[c]] <- NA; r[cols] })) }
design <- bind(design); drivers_tab <- bind(drv_rows); steps <- bind(step_rows); bgmax <- bind(bgmax)
wr <- function(x, f) utils::write.table(x, file.path(out, f), sep = "\t", quote = FALSE, row.names = FALSE, na = "NA")
wr(design, "design.tsv"); wr(drivers_tab, "drivers.tsv"); wr(bgmax, "background_summary.tsv")
steps$effect_0.0953 <- 0.0953; steps$effect_0.262 <- 0.262; steps$effect_0.693 <- 0.693
wr(steps, "background_steps.tsv")
saveRDS(list(design = design, drivers = drivers_tab, steps = steps, bg = bgmax, cfg = cfg, mode = mode,
             seconds = as.numeric(difftime(Sys.time(), t_start, units = "secs"))), file.path(out, "measure.rds"))
log_line("total %.1f s", as.numeric(difftime(Sys.time(), t_start, units = "secs")))
