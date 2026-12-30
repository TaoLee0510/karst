# Gate G1 (sim/README.md): alfak's ABM with the round's extensions switched
# off equals the ABM of alfakR 4ad82b0, draw for draw.
#
#   Rscript sim/checks/g1_alfak_identity.R OUT_DIR [days]
#
# Compares, on 10 settings (the paper's settings, other seeds and
# wavelengths, a higher missegregation rate, interval records, many passages,
# the fitness-table mode), run_karyotype_abm() of the unpatched source with
# rv_abm_alfak_cpp() of the patched one:
#   a. extensions off: the whole result list identical;
#   b. the GRF given as a landscape of landscape.h (grf_style 1) instead of
#      grf_centroids: identical;
#   c. requested records at the steps the original records at an interval,
#      and passage records: each snapshot identical to the original's.
# Writes OUT_DIR/g1_alfak_identity.tsv; stops with an error if any differs.
args <- commandArgs(trailingOnly = TRUE)
out_dir <- if (length(args) >= 1L) args[[1L]] else stop("usage: g1_alfak_identity.R OUT_DIR [days]")
days <- if (length(args) >= 2L) as.numeric(args[[2L]]) else 60
home <- Sys.getenv("ROUND_HOME")
source(file.path(home, "sim", "sim_api.R"))
build <- file.path(tempdir(), "g1_build")
rv_load_simulators(build)
orig_dir <- file.path(build, "original")
dir.create(orig_dir, recursive = TRUE, showWarnings = FALSE)
utils::untar(file.path(home, "env", "src", "alfakR_4ad82b0.tar.gz"), files = "src/abm_core.cpp", exdir = orig_dir)
Rcpp::sourceCpp(file.path(orig_dir, "src", "abm_core.cpp"), cacheDir = file.path(build, "cache_original"), env = globalenv())

founder <- paste(rep(2, 22), collapse = ".")
settings <- data.frame(
  id = sprintf("s%02d", 1:10),
  wavelength = c(0.8, 0.2, 0.4, 1.6, 0.8, 0.8, 0.8, 0.8, 0.8, NA),
  beta = c(5e-5, 5e-5, 5e-5, 5e-5, 1e-3, 5e-5, 5e-5, 5e-5, 2e-4, 1e-3),
  seed = c(42L, 42L, 42L, 42L, 42L, 7L, 42L, 42L, 123L, 42L),
  max_pop = c(2e6, 2e6, 2e6, 2e6, 2e6, 2e6, 2e6, 3e5, 2e6, 1e5),
  record = c(-1L, -1L, -1L, -1L, -1L, -1L, 50L, -1L, 30L, 10L),
  landscape_seed = c(101L, 102L, 103L, 104L, 105L, 106L, 107L, 108L, 109L, NA),
  stringsAsFactors = FALSE)
rows <- list()
for (i in seq_len(nrow(settings))) {
  s <- settings[i, ]
  n_steps <- as.integer(round(days / 0.1))
  if (is.na(s$wavelength)) {
    # fitness-table mode, 3 chromosomes, every karyotype up to 4 copies
    grid <- as.matrix(expand.grid(1:4, 1:4, 1:4))
    set.seed(5)
    fmap <- as.list(stats::setNames(stats::runif(nrow(grid), 0.2, 0.8), apply(grid, 1, paste, collapse = ".")))
    init <- list(`2.2.2` = 5e4)
    common <- list(initial_population_r = init, fitness_map_r = fmap, p_missegregation = s$beta, dt = 0.1,
                   n_steps = n_steps, max_population_size = s$max_pop, culling_survival_fraction = 0.01,
                   record_interval = s$record, seed = s$seed,
                   grf_centroids = matrix(numeric(0), 0, 0), grf_lambda = NA_real_)
    ls <- NULL
  } else {
    ls <- rv_landscape_grf(s$landscape_seed, s$wavelength)
    cen <- matrix(as.numeric(ls$centroids), nrow = nrow(ls$centroids))
    init <- stats::setNames(list(5e4), founder)
    common <- list(initial_population_r = init, fitness_map_r = stats::setNames(list(), character(0)),
                   p_missegregation = s$beta, dt = 0.1, n_steps = n_steps, max_population_size = s$max_pop,
                   culling_survival_fraction = 0.01, record_interval = s$record, seed = s$seed,
                   grf_centroids = cen, grf_lambda = s$wavelength)
  }
  t0 <- proc.time()[["elapsed"]]
  original <- do.call(run_karyotype_abm, common)
  t_orig <- proc.time()[["elapsed"]] - t0
  patched <- do.call(rv_abm_alfak_cpp, common)
  a <- identical(original, patched)
  b <- NA
  if (!is.null(ls)) {
    viaLs <- common
    viaLs$grf_centroids <- matrix(numeric(0), 0, 0)
    viaLs$grf_lambda <- NA_real_
    viaLs$landscape_r <- rv_landscape_for_cpp(ls, 1L)
    b <- identical(original, do.call(rv_abm_alfak_cpp, viaLs))
  }
  # c. requested and passage records against the original's records
  req <- common
  steps_orig <- as.integer(names(original))
  if (s$record > 0) {
    req$record_interval <- -1L
    req$record_steps <- steps_orig[steps_orig > 0]
    req$cull_record_max_step <- 0L
    got <- do.call(rv_abm_alfak_cpp, req)
    mine <- got[startsWith(names(got), "s")]
    names(mine) <- sub("^s", "", names(mine))
    want <- original[names(original) != "0"]
  } else {
    req$record_steps <- n_steps + 1L
    got <- do.call(rv_abm_alfak_cpp, req)
    mine <- got[startsWith(names(got), "c")]
    names(mine) <- sub("^c", "", names(mine))
    want <- original[names(original) != "0"]
  }
  c_ok <- identical(unclass(mine), unclass(want)) ||
    (length(mine) == length(want) && all(names(mine) == names(want)) &&
       all(mapply(identical, mine, want)))
  pass_log <- attr(got, "passages")
  rows[[i]] <- data.frame(setting = s$id, wavelength = s$wavelength, beta = s$beta, seed = s$seed,
                          max_pop = s$max_pop, record = s$record, days = days,
                          records = length(original), passages = nrow(pass_log),
                          clones_last = length(original[[length(original)]]),
                          a_off_identical = a, b_landscape_identical = b, c_records_identical = c_ok,
                          seconds_original = round(t_orig, 2))
  cat(sprintf("%s  a=%s b=%s c=%s  records=%d  %.1fs\n", s$id, a, b, c_ok, length(original), t_orig))
}
res <- do.call(rbind, rows)
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
utils::write.table(res, file.path(out_dir, "g1_alfak_identity.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
ok <- all(res$a_off_identical) && all(res$b_landscape_identical %in% c(TRUE, NA)) && all(res$c_records_identical)
cat(if (ok) "G1 PASS\n" else "G1 FAIL\n")
if (!ok) quit(status = 1L)
