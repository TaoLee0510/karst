# Helpers of W0.4 (measurements on the 15 landscapes). New file; the audited
# code in dl_landscape.R, dl_design.R and dl_generate.R is not changed.
# Needs those three files and the compiled simulator.

# Background of one landscape with a daily trace of the run (the trace only
# adds records; it draws no random numbers), saved as list(population, sha256,
# fingerprint, landscape_id, t0_day, trace) at `path`.
dl_s0_background <- function(landscape, cfg, path) {
  bg <- dl_background(landscape, cfg, out_dir = NULL, trace_days = cfg$t0_day_a)
  bg$path <- NULL
  dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
  saveRDS(bg, path)
  bg
}

# Start of the runs of a timing: list(population, day).
dl_s0_start <- function(timing, background, cfg) {
  if (identical(timing, "a")) list(population = background$population, day = cfg$t0_day_a)
  else list(population = dl_founder(cfg), day = 0)
}

# Median and range as text, "-" when empty.
dl_s0_range <- function(x) {
  x <- x[!is.na(x)]
  if (!length(x)) return("-")
  sprintf("%s (%s-%s)", format(stats::median(x), nsmall = 0), format(min(x)), format(max(x)))
}

# The background's own one-step differences (brief W0.4 step 5). `population`
# is the first time point's population (a: day-1440 background; b: founder).
# Returns a data frame of Delta = log(f(neighbour) / f(karyotype)) for the
# `top` most abundant karyotypes and each of their one-step neighbours inside
# [min_cn, max_cn]; Delta is NA where either fitness is not positive.
dl_s0_steps <- function(population, centroids, wavelength, top = 20L, min_cn = 1L, max_cn = 8L) {
  population <- population[order(-as.numeric(population), names(population), method = "radix")]
  labels <- names(population)[seq_len(min(top, length(population)))]
  kar <- stt_parse_karyotypes(labels)
  rows <- list()
  for (i in seq_along(labels)) {
    base <- kar[i, ]
    nb <- list()
    for (chr in seq_along(base)) for (d in c(-1L, 1L)) {
      v <- base[chr] + d
      if (v < min_cn || v > max_cn) next
      x <- base; x[chr] <- v
      nb[[length(nb) + 1L]] <- x
    }
    nbm <- do.call(rbind, nb)
    f0 <- as.numeric(stt_grf_fitness(matrix(base, 1L), centroids, wavelength))
    f1 <- as.numeric(stt_grf_fitness(nbm, centroids, wavelength))
    delta <- ifelse(f0 > 0 & f1 > 0, log(f1 / f0), NA_real_)
    rows[[i]] <- data.frame(karyotype = labels[i], f0 = f0, f1 = f1, delta = delta, stringsAsFactors = FALSE)
  }
  do.call(rbind, rows)
}
