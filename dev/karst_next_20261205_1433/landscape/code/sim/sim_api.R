# The unified ABM of round review_2026_12 (sim/README.md): two simulators,
# one interface.
#
#   abm_alfak  alfak's ABM simulator: alfakR 4ad82b0's src/abm_core.cpp (the
#              ALFA-K paper's simulations) with sim/abm_alfak/extensions.patch,
#              then sim/abm_alfak/speed_B.patch (exact speed-up, same output)
#   abm_karst  KARST's ABM simulator: sim/abm_karst/abm.cpp, a copy of the own
#              benchmark's simulator with the same extensions
#
# rv_sim_run() runs either from a starting population on a landscape of
# sim/landscape/landscape.R and returns the population at requested days and,
# optionally, at every passage (just before thinning, as the paper records).
# Rules that stay different (sim/README.md): divisions per step (alfak:
# Poisson capped at the clone size; KARST: binomial), clones with fitness <= 0
# (alfak: die; KARST: survive without dividing), copy-number limits (alfak:
# zero copies lethal, no upper limit; KARST: outside 1..8 lethal).

rv_round_home <- function() {
  home <- Sys.getenv("ROUND_HOME", "")
  if (nzchar(home)) return(normalizePath(home))
  stop("Set ROUND_HOME to the folder that holds sim/ (karst_next landscape/code).", call. = FALSE)
}

source(file.path(rv_round_home(), "sim", "landscape", "landscape.R"))

# Default settings, as both original simulations: 5e4 founder cells, thinning
# to 1% when the population exceeds 2e6, steps of 0.1 day.
rv_abm_settings <- function(...) {
  utils::modifyList(list(pop_size = 5e4, max_pop = 2e6, culling_survival = 0.01, delta_t = 0.1,
                         karst_min_cn = 1L, karst_max_cn = 8L), list(...))
}

# Apply a unified diff of one file to `file` in place (the image has no
# `patch`). Every hunk must match its context and removed lines exactly at the
# position the diff gives; anything else is an error.
rv_apply_patch <- function(file, patch_file) {
  src <- readLines(file, warn = FALSE)
  diff <- readLines(patch_file, warn = FALSE)
  heads <- grep("^@@ ", diff)
  if (!length(heads)) stop("No hunk in ", patch_file, call. = FALSE)
  out <- character(0)
  pos <- 1L
  for (h in seq_along(heads)) {
    start <- as.integer(sub("^@@ -([0-9]+).*", "\\1", diff[heads[h]]))
    end <- if (h < length(heads)) heads[h + 1L] - 1L else length(diff)
    body <- diff[(heads[h] + 1L):end]
    body <- body[!startsWith(body, "\\")]
    old <- substring(body[!startsWith(body, "+")], 2L)
    new <- substring(body[!startsWith(body, "-")], 2L)
    if (start > pos) out <- c(out, src[pos:(start - 1L)])
    at <- start:(start + length(old) - 1L)
    if (length(old) && !identical(src[at], old)) stop("Patch hunk ", h, " does not match ", file, call. = FALSE)
    out <- c(out, new)
    pos <- start + length(old)
  }
  if (pos <= length(src)) out <- c(out, src[pos:length(src)])
  writeLines(out, file)
  invisible(file)
}

# The sources of the simulators: alfak's ABM (alfakR 4ad82b0's abm_core.cpp
# from the archive in env/src, with abm_alfak/extensions.patch and then
# abm_alfak/speed_B.patch applied in `work_dir`), KARST's ABM, the landscape
# evaluator and the shared header. speed_B.patch (SL2, checked in SL4) is an
# exact speed-up: same draws in the same order, same output (identical() on
# every test; see log/C5b_V4.md). It is part of the build: all three files are
# hashed in rv_sim_source_hashes() and so in the library's sources.tsv.
rv_sim_sources <- function(home = rv_round_home(), work_dir = file.path(tempdir(), "rv_sim_alfak")) {
  dir.create(work_dir, recursive = TRUE, showWarnings = FALSE)
  utils::untar(file.path(home, "env", "src", "alfakR_4ad82b0.tar.gz"), files = "src/abm_core.cpp", exdir = work_dir)
  alfak <- file.path(work_dir, "abm_core.cpp")
  file.copy(file.path(work_dir, "src", "abm_core.cpp"), alfak, overwrite = TRUE)
  rv_apply_patch(alfak, file.path(home, "sim", "abm_alfak", "extensions.patch"))
  rv_apply_patch(alfak, file.path(home, "sim", "abm_alfak", "speed_B.patch"))
  list(abm_alfak = alfak, abm_karst = file.path(home, "sim", "abm_karst", "abm.cpp"),
       landscape_eval = file.path(home, "sim", "landscape", "landscape_eval.cpp"),
       header = file.path(home, "sim", "landscape", "landscape.h"))
}

rv_sim_source_hashes <- function(home = rv_round_home()) {
  files <- c(archive = file.path(home, "env", "src", "alfakR_4ad82b0.tar.gz"),
             patch = file.path(home, "sim", "abm_alfak", "extensions.patch"),
             abm_karst = file.path(home, "sim", "abm_karst", "abm.cpp"),
             landscape_eval = file.path(home, "sim", "landscape", "landscape_eval.cpp"),
             header = file.path(home, "sim", "landscape", "landscape.h"),
             speed_patch = file.path(home, "sim", "abm_alfak", "speed_B.patch"))
  data.frame(file = names(files), md5 = unname(tools::md5sum(files)))
}

# Make the simulators and the landscape evaluator available in the global
# environment. With RVSIM_LIB set (array tasks), load the prebuilt package
# rvsim (sim/build_rvsim.R) after checking that it was built from the current
# sources; otherwise compile with sourceCpp into `build_dir` (development).
rv_load_simulators <- function(build_dir = file.path(tempdir(), "rv_sim_build"), quiet = TRUE) {
  if (exists("rv_abm_alfak_cpp", mode = "function") && exists("rv_abm_karst_cpp", mode = "function") &&
      exists("rv_landscape_fitness_cpp", mode = "function")) return(invisible(TRUE))
  home <- rv_round_home()
  lib <- Sys.getenv("RVSIM_LIB", "")
  if (nzchar(lib)) {
    built <- utils::read.delim(system.file("sources.tsv", package = "rvsim", lib.loc = lib), stringsAsFactors = FALSE)
    now <- rv_sim_source_hashes(home)
    if (!identical(built$md5, now$md5)) stop("rvsim in ", lib, " was built from other sources; rebuild it.", call. = FALSE)
    ns <- loadNamespace("rvsim", lib.loc = lib)
    for (f in c("rv_abm_alfak_cpp", "rv_abm_karst_cpp", "rv_landscape_fitness_cpp", "rv_landscape_viable_cpp",
                "rv_landscape_parts_cpp", "rv_oaat_hash_cpp", "rv_iso_hash_cpp"))
      assign(f, get(f, envir = ns), envir = globalenv())
    return(invisible(TRUE))
  }
  srcs <- rv_sim_sources(home, file.path(build_dir, "abm_alfak"))
  stage <- function(name, source_file) {
    folder <- file.path(build_dir, name)
    dir.create(folder, recursive = TRUE, showWarnings = FALSE)
    file.copy(srcs$header, folder, overwrite = TRUE)
    target <- file.path(folder, basename(source_file))
    if (normalizePath(source_file) != normalizePath(target, mustWork = FALSE)) file.copy(source_file, target, overwrite = TRUE)
    target
  }
  Rcpp::sourceCpp(stage("abm_alfak", srcs$abm_alfak), cacheDir = file.path(build_dir, "cache_alfak"), env = globalenv(), verbose = !quiet)
  Rcpp::sourceCpp(stage("abm_karst", srcs$abm_karst), cacheDir = file.path(build_dir, "cache_karst"), env = globalenv(), verbose = !quiet)
  Rcpp::sourceCpp(stage("landscape", srcs$landscape_eval), cacheDir = file.path(build_dir, "cache_landscape"), env = globalenv(), verbose = !quiet)
  invisible(TRUE)
}

rv_grf_style <- function(simulator) {
  switch(simulator, abm_alfak = 1L, abm_karst = 0L, stop("Unknown simulator ", simulator, call. = FALSE))
}

# Run a simulator.
#   initial         named cell counts (karyotype labels)
#   beta            missegregation rate per chromosome copy and division
#   beta_chr        NULL, or one rate per chromosome (then `beta` is ignored by
#                   KARST's ABM; alfak's ABM uses `beta` only for its draw of
#                   lost cells per step, see sim/README.md, and gets mean(beta_chr))
#   record_days     days at which the population is returned (after that day's
#                   thinning, if any)
#   passages_until  day up to which the population is also returned at every
#                   passage, before thinning (0: none)
#   end_day         last day simulated (default: the last requested record)
# Returns list(snapshots = list of named counts by day, passages = data.frame
# (step, day, total_before, total_after) of every thinning, passage_snapshots
# = list of named counts by passage day, extinct_day).
rv_sim_run <- function(simulator, landscape, initial, beta, seed, record_days = numeric(0),
                       passages_until = 0, end_day = max(c(record_days, passages_until)),
                       beta_chr = NULL, abm = rv_abm_settings()) {
  rv_load_simulators()
  dt <- abm$delta_t
  record_steps <- sort(unique(as.integer(round(record_days / dt))))
  record_steps <- record_steps[record_steps > 0]
  n_steps <- as.integer(round(end_day / dt))
  pass_max <- as.integer(round(passages_until / dt))
  ls_cpp <- rv_landscape_for_cpp(landscape, rv_grf_style(simulator))
  chr <- if (is.null(beta_chr)) numeric(0) else as.numeric(beta_chr)
  initial <- initial[initial > 0]
  if (simulator == "abm_alfak") {
    raw <- rv_abm_alfak_cpp(
      initial_population_r = as.list(stats::setNames(as.numeric(initial), names(initial))),
      fitness_map_r = stats::setNames(list(), character(0)),
      p_missegregation = if (length(chr)) mean(chr) else beta, dt = dt, n_steps = n_steps,
      max_population_size = abm$max_pop, culling_survival_fraction = abm$culling_survival,
      record_interval = -1L, seed = as.integer(seed),
      grf_centroids = matrix(numeric(0), 0, 0), grf_lambda = NA_real_, landscape_r = ls_cpp, record_steps = if (length(record_steps)) record_steps else n_steps + 1L,
      cull_record_max_step = if (pass_max > 0) pass_max else 0L, beta_chr = chr)
    labels <- names(raw)
    passages <- attr(raw, "passages")
    snaps <- raw[startsWith(labels, "s")]
    names(snaps) <- as.character(as.integer(sub("^s", "", names(snaps))) * dt)
    psnaps <- raw[startsWith(labels, "c")]
    names(psnaps) <- as.character(as.integer(sub("^c", "", names(psnaps))) * dt)
  } else if (simulator == "abm_karst") {
    k <- rv_parse_karyotypes(names(initial))
    cen <- if (landscape$family == "G") landscape$centroids else matrix(0, 0L, ncol(k))
    raw <- rv_abm_karst_cpp(
      initial_karyotypes = k, initial_counts = as.numeric(initial),
      centroids = matrix(as.numeric(cen), nrow = nrow(cen)), wavelength = landscape$lambda,
      beta = beta, delta_t = dt, n_steps = n_steps, record_steps = record_steps,
      max_population = abm$max_pop, culling_survival = abm$culling_survival,
      min_cn = abm$karst_min_cn, max_cn = abm$karst_max_cn, seed = seed,
      landscape_r = ls_cpp, record_passages = pass_max > 0,
      passage_record_max_step = if (pass_max > 0) pass_max else -1L, beta_chr = chr)
    split_kind <- function(kind) {
      use <- raw$kind == kind
      out <- split(stats::setNames(raw$count[use], raw$karyotype[use]), raw$step[use])
      names(out) <- as.character(as.integer(names(out)) * dt)
      out
    }
    snaps <- split_kind(0L)
    psnaps <- split_kind(1L)
    passages <- raw$passages
  } else {
    stop("Unknown simulator ", simulator, call. = FALSE)
  }
  passages$day <- passages$step * dt
  wanted <- as.character(record_steps * dt)
  missing <- setdiff(wanted, names(snaps))
  list(simulator = simulator, snapshots = snaps[intersect(wanted, names(snaps))],
       passages = passages[, c("step", "day", "total_before", "total_after")],
       passage_snapshots = psnaps, missing_days = as.numeric(missing),
       settings = list(beta = beta, beta_chr = beta_chr, seed = seed, abm = abm, end_day = end_day))
}
