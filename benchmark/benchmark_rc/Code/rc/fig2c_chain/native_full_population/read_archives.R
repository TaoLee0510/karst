# The archived inputs of the native full-population analysis, read from A1's
# round folder (was read_archives_red.R, which ran on RED and streamed its
# result to the Mac through fetch_archives.sh). Sourced by forecast.R.
#
# For each window of windows.tsv: KARST's sparse joint fit (every minobs
# folder holds a copy; the copies must agree in summary, data and trend), and
# the mean endpoint frequencies at the evaluation day of the two archived
# forecasts at ALFA-K's minobs: ALFA-K's and KARST's exported landscape
# (five replicates each, f2c_endpoint()).

nfp_read_archives <- function(windows) {
  res <- lapply(seq_len(nrow(windows)), function(i) {
    w <- windows[i, ]
    base <- file.path(F2C$fits, w$window, "ends")
    dirs <- file.path(base, "karst", paste0("minobs_", c(5L, 10L, 20L)))
    ok <- vapply(dirs, function(d) identical(readRDS(f2c_need(d, "run.Rds"))$status, "ok"), logical(1))
    tag <- paste0("minobs_", w$minobs_alfak)
    if (!ok[basename(dirs) == tag]) stop("KARST fit at ALFA-K's minobs did not run ok: ", w$window, call. = FALSE)
    # the copy at ALFA-K's selected minobs is used; the other copies must be the same fit
    files <- c(file.path(dirs[basename(dirs) == tag], "karst_fit.Rds"), file.path(dirs[ok & basename(dirs) != tag], "karst_fit.Rds"))
    fit <- readRDS(f2c_need(files[1]))
    if (!inherits(fit, "karst_sparse_joint_fit")) stop("not a karst_sparse_joint_fit: ", files[1], call. = FALSE)
    # (diagnostics may carry what as_alfak() adds per minobs; fit_verdict comes from the selected copy)
    parts <- c("summary", "data", "trend", "settings")
    for (f in files[-1]) {
      alt <- readRDS(f2c_need(f))
      if (!all(vapply(parts, function(p) identical(alt[[p]], fit[[p]]), logical(1))))
        stop("KARST fit copies differ: ", files[1], " and ", f, call. = FALSE)
    }
    list(karst = fit, alfak = f2c_endpoint(file.path(base, "alfak", tag), w$day),
         karst_export = f2c_endpoint(file.path(base, "karst", tag), w$day),
         n_identical_core_copies = length(files))
  })
  names(res) <- windows$window
  res
}
