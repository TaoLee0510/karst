# Gate G2 (sim/README.md): KARST's ABM with the round's extensions switched
# off reproduces the own benchmark's stored truth populations, draw for draw.
# Run on the HPC, in the image: the populations were made there, and the C++
# standard library's distributions differ between platforms.
#
#   Rscript sim/checks/g2_karst_identity.R OUT_DIR [n_landscapes] [last_day]
#
# For held-out landscapes L16, L65, ... (spread over the five wavelengths),
# patient 1: the stored truth (rc freeze, part2_own/round_6ae2a24/truth) is
# compared at days 60, 120, ..., last_day with
#   a. stt_abm_cpp of the frozen own benchmark source (the as-run code);
#   b. rv_abm_karst_cpp, extensions off;
#   c. rv_abm_karst_cpp with the GRF given as a landscape (grf_style 0);
#   d. rv_abm_karst_cpp with passage records on: same snapshots.
# Writes OUT_DIR/g2_karst_identity.tsv; exits with status 1 if any differs.
args <- commandArgs(trailingOnly = TRUE)
out_dir <- args[[1L]]
n_land <- if (length(args) >= 2L) as.integer(args[[2L]]) else 10L
last_day <- if (length(args) >= 3L) as.numeric(args[[3L]]) else 600
home <- Sys.getenv("ROUND_HOME")
rc <- Sys.getenv("RC_HOME")
source(file.path(home, "sim", "sim_api.R"))
build <- file.path(tempdir(), "g2_build")
rv_load_simulators(build)
own_src <- file.path(rc, "Code", "own", "benchmark", "sparse_two_timepoint", "abm.cpp")
dir.create(file.path(build, "own"), recursive = TRUE, showWarnings = FALSE)
file.copy(own_src, file.path(build, "own", "abm.cpp"), overwrite = TRUE)
Rcpp::sourceCpp(file.path(build, "own", "abm.cpp"), cacheDir = file.path(build, "cache_own"), env = globalenv())

truth_dir <- file.path(rc, "results_rc", "part2_own", "round_6ae2a24", "truth")
ids <- round(seq(16, 500, length.out = n_land))
sorted <- function(x) x[order(names(x))]
same_snap <- function(a, b) identical(sorted(a), sorted(b))
rows <- list()
for (L in ids) {
  path <- file.path(truth_dir, sprintf("heldout_L%02d_P01.rds", L))
  truth <- readRDS(path)
  seed <- (82000 + L) * 100 + 1
  days <- seq(60, last_day, by = 60)
  steps <- as.integer(round(days / 0.1))
  founder <- matrix(rep(2L, 22), nrow = 1L)
  cen <- truth$centroids
  common <- list(initial_karyotypes = founder, initial_counts = 5e4, centroids = cen, wavelength = truth$wavelength,
                 beta = 5e-5, delta_t = 0.1, n_steps = max(steps), record_steps = steps,
                 max_population = 2e6, culling_survival = 0.01, min_cn = 1L, max_cn = 8L, seed = seed)
  as_snaps <- function(raw, kind = NULL) {
    use <- if (is.null(kind)) rep(TRUE, length(raw$step)) else raw$kind == kind
    out <- split(stats::setNames(raw$count[use], raw$karyotype[use]), raw$step[use])
    names(out) <- as.character(as.integer(names(out)) * 0.1)
    out
  }
  t0 <- proc.time()[["elapsed"]]
  own <- as_snaps(do.call(stt_abm_cpp, common))
  secs <- proc.time()[["elapsed"]] - t0
  off <- as_snaps(do.call(rv_abm_karst_cpp, common), 0L)
  ls <- rv_landscape_empty("G", 22L); ls$centroids <- cen; ls$lambda <- truth$wavelength
  via <- common; via$landscape_r <- rv_landscape_for_cpp(ls, 0L)
  via_snaps <- as_snaps(do.call(rv_abm_karst_cpp, via), 0L)
  pas <- common; pas$record_passages <- TRUE
  pas_raw <- do.call(rv_abm_karst_cpp, pas)
  pas_snaps <- as_snaps(pas_raw, 0L)
  stored <- truth$snapshots[as.character(days)]
  cmp <- function(x) all(vapply(as.character(days), function(d) same_snap(x[[d]], stored[[d]]), logical(1)))
  rows[[length(rows) + 1L]] <- data.frame(
    landscape = sprintf("heldout_L%02d", L), wavelength = truth$wavelength, days = last_day,
    a_asrun_vs_stored = cmp(own), b_off_vs_stored = cmp(off), c_landscape_vs_stored = cmp(via_snaps),
    d_passages_vs_stored = cmp(pas_snaps), b_off_vs_asrun_order = identical(own, off),
    passages = nrow(pas_raw$passages), seconds = round(secs, 1))
  print(rows[[length(rows)]])
}
res <- do.call(rbind, rows)
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
utils::write.table(res, file.path(out_dir, "g2_karst_identity.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
ok <- all(res$b_off_vs_stored & res$c_landscape_vs_stored & res$d_passages_vs_stored)
cat(if (ok) "G2 PASS\n" else "G2 FAIL\n")
if (!ok) quit(status = 1L)
