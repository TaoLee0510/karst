# Reproducibility helpers of benchmark_rc (doc/plan/benchmark_rc_plan.md,
# section 5). Loaded by Code/common/rprofile.R into an attached environment
# "rc_repro" before any script runs, so that every R process starts from a
# random state fixed by its task key.
#
#   rc_task_init(key, seed)  RNGkind fixed, set.seed(seed); called by the profile
#   rc_subseed(stage)        31-bit seed from SHA-256 of "benchmark_rc|<task key>|<stage>"
#   rc_set_seed(stage)       set.seed(rc_subseed(stage)), recorded
#   rc_with_seed(stage, e)   evaluate e right after rc_set_seed(stage)
#   rc_task_info()           what a sidecar records
#   rc_save(obj, path)       saveRDS(obj) plus <path>.prov.rds (task info)
#   rc_compare(a, b)         differences between two objects (replay gate)

rc_state <- new.env(parent = emptyenv())

rc_sha256 <- function(x) {
  x <- enc2utf8(as.character(x))
  if (requireNamespace("digest", quietly = TRUE)) return(digest::digest(x, algo = "sha256", serialize = FALSE))
  if (requireNamespace("openssl", quietly = TRUE)) return(as.character(openssl::sha256(x)))
  out <- system2("sha256sum", input = x, stdout = TRUE)
  sub(" .*", "", out[[1L]])
}

# First 8 hex digits of SHA-256, modulo 2^31 - 1 (as Code/env/env.sh bench_seed).
rc_seed_of <- function(x) {
  h <- rc_sha256(x)
  v <- strtoi(substr(h, 1L, 4L), 16L) * 65536 + strtoi(substr(h, 5L, 8L), 16L)
  as.integer(v %% 2147483647)
}

# The seed is RC_TASK_SEED (computed in bash) only for the process's own key;
# a script that re-initialises with another key (e.g. a replay gate whose key
# leaves out the output folder) gets the seed of that key.
rc_task_init <- function(key = Sys.getenv("RC_TASK_KEY", ""), seed = NULL) {
  if (!nzchar(key)) key <- paste("interactive", Sys.getenv("RC_SCRIPT", "none"), sep = "|")
  if (is.null(seed)) {
    env_seed <- Sys.getenv("RC_TASK_SEED", "")
    seed <- if (nzchar(env_seed) && identical(key, Sys.getenv("RC_TASK_KEY"))) as.integer(env_seed) else
      rc_seed_of(paste("benchmark_rc", key, sep = "|"))
  }
  seed <- as.integer(seed)
  RNGkind("Mersenne-Twister", "Inversion", "Rejection")
  set.seed(seed)
  rc_state$task_key <- key
  rc_state$task_seed <- seed
  rc_state$stages <- character(0)
  rc_state$started <- Sys.time()
  invisible(seed)
}

# A child Rscript started by an R process of benchmark_rc (system2): options
# that keep the seeding profile (no --vanilla), and the environment that keys
# the child from its parent's key and its own arguments, without absolute
# paths of benchmark_rc. system2() does not quote env values, hence shQuote.
#   system2(rscript, c(rc_child_options, script, args), env = rc_child_env(c(script, args)))
rc_child_options <- c("--no-save", "--no-restore", "--no-site-file", "--no-environ")
rc_relative <- function(x) {
  home <- Sys.getenv("BENCH_HOME")
  if (!nzchar(home)) return(x)
  for (h in unique(c(home, normalizePath(home, mustWork = FALSE)))) x <- gsub(paste0(h, "/"), "", x, fixed = TRUE)
  x
}
rc_child_env <- function(args) {
  if (is.null(rc_state$task_key)) stop("rc_task_init() has not run", call. = FALSE)
  key <- rc_relative(paste(rc_state$task_key, "child", paste(args, collapse = " "), sep = "|"))
  c(paste0("RC_TASK_KEY=", shQuote(key)), "RC_TASK_SEED=")
}

rc_subseed <- function(stage) {
  if (is.null(rc_state$task_key)) stop("rc_task_init() has not run", call. = FALSE)
  rc_seed_of(paste("benchmark_rc", rc_state$task_key, stage, sep = "|"))
}

rc_set_seed <- function(stage) {
  s <- rc_subseed(stage)
  RNGkind("Mersenne-Twister", "Inversion", "Rejection")
  set.seed(s)
  rc_state$stages <- c(rc_state$stages, stats::setNames(as.character(s), stage))
  invisible(s)
}

rc_with_seed <- function(stage, expr) {
  rc_set_seed(stage)
  force(expr)
}

rc_package_build <- function(pkg) {
  if (!requireNamespace(pkg, quietly = TRUE)) return(NA_character_)
  d <- utils::packageDescription(pkg)
  paste(d$Version, d$RemoteSha %||% d$GithubSHA1 %||% "", dirname(dirname(system.file(package = pkg))), sep = " ")
}

`%||%` <- function(a, b) if (is.null(a)) b else a

rc_task_info <- function() {
  cpu <- tryCatch(sub(".*: ", "", grep("^model name", readLines("/proc/cpuinfo"), value = TRUE)[1L]),
                  error = function(e) NA_character_)
  list(task_key = rc_state$task_key, task_seed = rc_state$task_seed, stages = rc_state$stages,
       rng_kind = RNGkind(), script = Sys.getenv("RC_SCRIPT"), alfak = Sys.getenv("ALFAK"),
       builds = c(karst = rc_package_build("karst"), alfakR = rc_package_build("alfakR"),
                  rvsim = rc_package_build("rvsim")),
       code_hash = Sys.getenv("RC_CODE_HASH"), sif_sha256 = Sys.getenv("RC_SIF_SHA256"),
       r_version = R.version.string, node = Sys.info()[["nodename"]], cpu = cpu,
       threads = Sys.getenv(c("OMP_NUM_THREADS", "OPENBLAS_NUM_THREADS", "MKL_NUM_THREADS")),
       slurm = Sys.getenv(c("SLURM_JOB_ID", "SLURM_ARRAY_JOB_ID", "SLURM_ARRAY_TASK_ID")),
       started = format(rc_state$started, "%Y-%m-%dT%H:%M:%S%z"),
       written = format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z"))
}

rc_save <- function(obj, path) {
  dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
  tmp <- paste0(path, ".tmp", Sys.getpid())
  saveRDS(obj, tmp)
  file.rename(tmp, path)
  saveRDS(rc_task_info(), paste0(path, ".prov.rds"))
  invisible(path)
}

# Fields that describe a run rather than its result; rc_compare() skips them.
# rc_provenance_names are skipped whatever their value; rc_provenance_text
# only when the value is not numeric. Dates and times are compared unless their
# name is a provenance name; proc_time values are skipped.
rc_provenance_names <- c("seconds", "peak_mb", "peak_memory_mb", "started", "finished", "written", "recorded",
                         "timestamp", "session_info", "sessionInfo", "runtime", "wall", "slurm", "job_id", "pid",
                         "prov")
rc_provenance_text <- c("host", "node", "cpu", "session")
rc_provenance_suffix <- "(_seconds|_secs|_time_s|_elapsed|_peak_mb|_rss_mb)$"

# Differences between two objects: names, classes, types and discrete values
# must be equal, non-finite values identical (NA, NaN, Inf, -Inf); finite
# numbers within tol_abs or tol_rel. Returns a data frame (empty if equal).
rc_compare <- function(a, b, tol_abs = 1e-10, tol_rel = 1e-8, path = "", skip = rc_provenance_names) {
  out <- list()
  add <- function(p, what, detail) out[[length(out) + 1L]] <<- data.frame(path = p, problem = what, detail = detail)
  walk <- function(x, y, p) {
    if (is.function(x) || is.environment(x) || typeof(x) %in% c("externalptr", "weakref", "bytecode")) return(invisible())
    # clock values of a run (proc_time) are provenance; dates and times that are
    # data (e.g. sampling dates) are compared; the run's own time stamps are
    # skipped by name (started, finished, written, recorded, ...)
    if (inherits(x, "proc_time")) return(invisible())
    if (inherits(x, c("POSIXt", "Date", "difftime"))) {
      if (!identical(class(x), class(y)) || !identical(as.numeric(unclass(x)), as.numeric(unclass(y))))
        add(p, "time value", class(x)[1])
      return(invisible())
    }
    if (!identical(class(x), class(y))) return(add(p, "class", paste(class(x)[1], class(y)[1])))
    if (is.list(x) || is.list(y)) {
      if (!is.list(x) || !is.list(y)) return(add(p, "type", paste(class(x)[1], class(y)[1])))
      nx <- names(x); ny <- names(y)
      if (!identical(nx, ny)) return(add(p, "names", paste(setdiff(union(nx, ny), intersect(nx, ny)), collapse = ";")))
      if (length(x) != length(y)) return(add(p, "length", paste(length(x), length(y))))
      if (is.data.frame(x) && !identical(attr(x, "row.names"), attr(y, "row.names"))) return(add(p, "row.names", ""))
      for (i in seq_along(x)) {
        n <- if (is.null(nx)) as.character(i) else nx[[i]]
        if (!is.null(nx) && (n %in% skip || grepl(rc_provenance_suffix, n) ||
                             (n %in% rc_provenance_text && !is.numeric(x[[i]])))) next
        walk(x[[i]], y[[i]], paste0(p, "/", n))
      }
      return(invisible())
    }
    if (!identical(dim(x), dim(y))) return(add(p, "dim", paste(paste(dim(x), collapse = "x"), paste(dim(y), collapse = "x"))))
    if (!identical(dimnames(x), dimnames(y))) return(add(p, "dimnames", ""))
    if (!identical(names(x), names(y))) return(add(p, "names", ""))
    if (!identical(levels(x), levels(y))) return(add(p, "levels", ""))
    if (is.double(x) && is.double(y)) {
      if (length(x) != length(y)) return(add(p, "length", paste(length(x), length(y))))
      fx <- is.finite(x); fy <- is.finite(y)
      if (any(fx != fy)) return(add(p, "non-finite pattern", sum(fx != fy)))
      if (!identical(as.vector(x[!fx]), as.vector(y[!fy]))) return(add(p, "non-finite values", sum(!fx)))
      d <- abs(x[fx] - y[fy]); s <- pmax(abs(x[fx]), abs(y[fy]))
      bad <- !(d <= tol_abs | d <= tol_rel * s)
      if (any(bad)) add(p, "numeric", sprintf("%d values; max abs %.3g", sum(bad), max(d[bad])))
      return(invisible())
    }
    if (!identical(unclass(x), unclass(y))) add(p, "value", class(x)[1])
    invisible()
  }
  walk(a, b, path)
  if (!length(out)) return(data.frame(path = character(0), problem = character(0), detail = character(0)))
  do.call(rbind, out)
}

# Inputs may come only from Data/ and Results/ of benchmark_rc; Data/reference
# only for the scripts listed in Code/common/reference_readers.txt.
rc_guard <- function(path, reference = FALSE) {
  home <- normalizePath(Sys.getenv("BENCH_HOME"), mustWork = TRUE)
  p <- normalizePath(path, mustWork = FALSE)
  inside <- startsWith(p, file.path(home, "Data")) || startsWith(p, file.path(home, "Results"))
  if (!inside) stop("input outside benchmark_rc/Data and Results: ", path, call. = FALSE)
  if (startsWith(p, file.path(home, "Data", "reference")) && !reference)
    stop("Data/reference is read only by the reproduction check and labelled reference panels: ", path, call. = FALSE)
  invisible(p)
}
