# kn_ua_det.R -- the R side of DET (design/D_UA_STAGE2A_r3.md 5.2): the transition table from karst_pij_cpp, the build of src/kn_ua_det.cpp (once, loaded by hash) and the DET engine in the
# form of kn_e2_engine(). A new file of line UA, step 2A.2 part A. Needs, sourced by the caller before a function is called: R/kn_ua_s2a_lib.R, R/kn_e2_lib.R.
#
#   Rscript R/kn_ua_det.R --build        builds into <study>/build/ua_det (on RED as a job only; never on a login node). An existing build of the same source is kept.

# The package's own transition chance (not exported by karst).
kua2_pij <- function() utils::getFromNamespace("karst_pij_cpp", "karst")
# T[m + 1, c + 1] = chance that a daughter has c copies of a chromosome of which the parent has m (rule 5 of spec 5.2), c from 0 to 2 max(m).
kua2_det_table <- function(maxm, beta, pij) {
  t <- matrix(0, maxm + 1L, 2L * maxm + 1L)
  for (m in 0:maxm) for (ch in 0:(2L * m)) t[m + 1L, ch + 1L] <- pij(as.integer(m), as.integer(ch), beta)
  t
}
# Labels "2.3.1" as an integer matrix, one row per karyotype.
kua2_det_parse <- function(keys) {
  parts <- strsplit(as.character(keys), ".", fixed = TRUE)
  p <- unique(lengths(parts))
  if (length(p) != 1L) kua2_defect("karyotype labels of different lengths")
  k <- suppressWarnings(as.integer(unlist(parts, use.names = FALSE)))
  if (anyNA(k) || any(k < 0L)) kua2_defect("a karyotype label is not copy numbers separated by dots")
  matrix(k, ncol = p, byrow = TRUE)
}

# ---- build and load -----------------------------------------------------------------------------------------------------------------------

kua2_det_paths <- function(dir) c(src = file.path(dir, "kn_ua_det.cpp"), lib = file.path(dir, paste0("kn_ua_det", .Platform$dynlib.ext)), man = file.path(dir, "det_manifest.tsv"))

# The manifest of a build, or NULL. Stops when the library differs from it.
kua2_det_manifest <- function(dir) {
  p <- kua2_det_paths(dir)
  if (!file.exists(p[["man"]])) return(NULL)
  m <- utils::read.delim(p[["man"]], stringsAsFactors = FALSE, colClasses = "character")
  v <- stats::setNames(m$sha256, m$file)
  if (!file.exists(p[["lib"]]) || !identical(digest::digest(file = p[["lib"]], algo = "sha256"), v[["lib"]])) kua2_defect("the DET library differs from its build manifest")
  v
}

# Builds `src` into `dir` once. `allowed`: the only folder a build may be written to. One compiler process.
kua2_det_build <- function(src, dir, allowed) {
  if (!identical(dir, allowed)) kua2_defect(sprintf("refused: the DET library is built into %s only, not '%s'", allowed, dir))
  if (!file.exists(src)) kua2_missing(paste("the DET source is missing:", src))
  src_sha <- digest::digest(file = src, algo = "sha256")
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  old <- kua2_det_manifest(dir)
  if (!is.null(old)) {
    if (!identical(old[["source"]], src_sha)) kua2_defect("a DET library of another source is in the build folder; it is not overwritten")
    return(invisible(old))
  }
  p <- kua2_det_paths(dir)
  if (any(file.exists(p[c("src", "lib")]))) kua2_defect("the build folder holds files without a manifest; they are not overwritten")
  file.copy(src, p[["src"]])
  inc <- system.file("include", package = "Rcpp")
  if (!nzchar(inc)) kua2_defect("Rcpp is not installed")
  log <- suppressWarnings(system2(file.path(R.home("bin"), "R"), c("CMD", "SHLIB", "-o", shQuote(p[["lib"]]), shQuote(p[["src"]])),
                                  stdout = TRUE, stderr = TRUE, env = c(paste0("PKG_CPPFLAGS=", shQuote(paste0("-I", inc))), "MAKEFLAGS=-j1")))
  if (!file.exists(p[["lib"]])) kua2_defect(paste(c("the DET library did not build:", log), collapse = "\n"))
  m <- data.frame(file = c("source", "lib"), sha256 = c(src_sha, digest::digest(file = p[["lib"]], algo = "sha256")))
  tmp <- paste0(p[["man"]], ".tmp")
  utils::write.table(m, tmp, sep = "\t", quote = FALSE, row.names = FALSE)
  file.rename(tmp, p[["man"]])
  invisible(stats::setNames(m$sha256, m$file))
}

# Loads the built library by hash: the source in the study must be the one it was built from.
kua2_det_load <- function(dir, src) {
  m <- kua2_det_manifest(dir)
  if (is.null(m)) kua2_missing(paste("the DET library is not built:", dir))
  if (!identical(m[["source"]], digest::digest(file = src, algo = "sha256"))) kua2_defect("the DET library was built from another source than the study's")
  dll <- dyn.load(kua2_det_paths(dir)[["lib"]])
  list(kernel = getNativeSymbolInfo("kn_ua_det_kernel", dll), run = getNativeSymbolInfo("kn_ua_det_run", dll), source_sha256 = m[["source"]], lib_sha256 = m[["lib"]])
}

# ---- kernel and steps ---------------------------------------------------------------------------------------------------------------------

# Q over the karyotypes `keys` (the map's nodes) as compressed rows, 0-based columns. `pij`: karst_pij_cpp.
kua2_det_kernel <- function(det, keys, beta, pij, cut = KUA2$cut) {
  K <- kua2_det_parse(keys)
  .Call(det$kernel, K, kua2_det_table(max(K), beta, pij), cut)
}
# x (expected cells, unscaled by exp(log_scale)) and the running sums at the steps `read`.
kua2_det_steps <- function(det, Q, f, x0, read, dt = KUA2$dt, rescale_at = KUA2$rescale_at) {
  .Call(det$run, Q$ptr, Q$col, Q$val, as.numeric(f), as.numeric(x0), dt, as.integer(read), rescale_at)
}
# The step of a forecast day.
kua2_det_day_steps <- function(horizons, dt = KUA2$dt) {
  s <- horizons / dt
  if (any(abs(s - round(s)) > 1e-8)) kua2_defect("a forecast day is not a whole number of steps")
  as.integer(round(s))
}

# DET as an engine with the signature and the result form of kn_e2_engine(). Start: the parent's cells on the map as shares. q: x / sum(x) per day, positive entries; NULL when nothing is left.
# extra$lost: per day, daughters off the map or below the cut as a share of all daughters born up to that day.
kua2_det_engine <- function(det, pij, pij_build = NA_character_) {
  function(map, parent, beta, horizons, seeds, seed_keys, extra = list()) {
    hz <- as.character(horizons)
    base <- function(status, ...) {
      res <- list(map = map, x0 = NULL, start_share = NA_real_, engine = NULL, replicates = NULL, q = NULL, status = stats::setNames(rep(status, length(hz)), hz), extra = extra)
      given <- list(...)
      res[names(given)] <- given
      res
    }
    if (!is.finite(beta) || beta <= 0) kua2_defect("the forecast needs a positive beta_forecast")
    if (is.null(map) || !nrow(map) || any(!is.finite(map$mean)) || anyDuplicated(map$k)) return(base("map empty or not finite"))
    keys <- as.character(map$k)
    x0 <- kn_e2_on(parent, keys)
    start_share <- sum(x0) / sum(parent)
    if (sum(x0) <= 0) return(base(KUA2$no_start, start_share = start_share))
    x0 <- x0 / sum(x0)
    Q <- kua2_det_kernel(det, keys, beta, pij)
    days <- kua2_det_day_steps(horizons)
    o <- order(days)
    run <- kua2_det_steps(det, Q, map$mean, x0, days[o])
    q <- stats::setNames(vector("list", length(hz)), hz)
    status <- stats::setNames(rep("ok", length(hz)), hz)
    lost <- stats::setNames(rep(NA_real_, length(hz)), hz)
    for (i in seq_along(o)) {
      h <- hz[o[i]]
      x <- run$x[, i]; s <- sum(x)
      lost[h] <- if (run$born[i] > 0) run$lost[i] / run$born[i] else 0
      if (is.finite(s) && s > 0) { v <- stats::setNames(x / s, keys); q[[h]] <- v[v > 0] }
      else status[h] <- sprintf("no positive population at %s", h)
    }
    extra$lost <- lost
    extra$kernel_entries <- length(Q$val)
    list(map = map, x0 = x0, start_share = start_share,
         engine = list(name = "DET", beta = beta, settings = list(dt = KUA2$dt, cut = KUA2$cut, rescale_at = KUA2$rescale_at, steps = days), replicates = 0L,
                       build = list(det_source_sha256 = det$source_sha256, det_lib_sha256 = det$lib_sha256, pij_build_id = pij_build)),
         replicates = NULL, q = q, status = status, extra = extra)
  }
}

# ---- the build, as a script ---------------------------------------------------------------------------------------------------------------

if (identical(basename(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])), "kn_ua_det.R")) {
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  study <- normalizePath(file.path(dirname(this), ".."))
  if (!identical(commandArgs(trailingOnly = TRUE), "--build")) stop("usage: Rscript R/kn_ua_det.R --build", call. = FALSE)
  suppressPackageStartupMessages(library(digest))
  source(file.path(study, "R", "kn_ua_s2a_lib.R"))
  out <- file.path(study, "build", "ua_det")
  m <- kua2_det_build(file.path(study, "src", "kn_ua_det.cpp"), out, out)
  cat(sprintf("DET library in %s: source %s, lib %s\n", out, m[["source"]], m[["lib"]]))
}
