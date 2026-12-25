# Common helpers of step 1 of the "beyond the landscape prior" study (brief W1.2).
# Adapted from the driver study's R/dl_task.R helpers (read only there). No R function of
# the driver study is edited; where one is used, this study's copy is named bp_*.

# ---- Places -----------------------------------------------------------------

# The study folder: BP_STUDY, else the folder (or a parent of the working directory)
# that holds PLAN_Ver4.md.
bp_study_dir <- function() {
  env <- Sys.getenv("BP_STUDY", "")
  if (nzchar(env)) return(normalizePath(env, mustWork = TRUE))
  here <- normalizePath(getwd(), mustWork = TRUE)
  repeat {
    if (file.exists(file.path(here, "PLAN_Ver4.md"))) return(here)
    parent <- dirname(here)
    if (identical(parent, here)) stop("Cannot find the study folder; set BP_STUDY.", call. = FALSE)
    here <- parent
  }
}

# The driver study's folder (data sets of TB-D, stored fits), read only. BP_DRV overrides.
bp_drv_dir <- function(study = bp_study_dir()) {
  env <- Sys.getenv("BP_DRV", "")
  if (nzchar(env)) return(normalizePath(env, mustWork = TRUE))
  normalizePath(file.path(study, "..", "driver_landscape_20261204_1610"), mustWork = TRUE)
}

# benchmark_rc (repro.R and the own benchmark's scripts), read only. BRC overrides.
bp_bench_dir <- function(study = bp_study_dir()) {
  env <- Sys.getenv("BRC", "")
  if (nzchar(env)) return(env)
  normalizePath(file.path(study, "..", "..", "benchmark", "benchmark_rc"), mustWork = TRUE)
}

bp_own_dir <- function(bench = bp_bench_dir()) {
  file.path(bench, "Code", "rc", "own", "benchmark", "sparse_two_timepoint")
}

# Source benchmark_rc's repro.R (seeds, rc_task_init, rc_compare) and the own benchmark's
# scripts (the scorer score.R, landscape.R, config.R, methods.R), read only.
bp_source_benchmark <- function(study = bp_study_dir(), bench = bp_bench_dir(study), methods = TRUE) {
  source(file.path(bench, "Code", "common", "repro.R"), local = FALSE)
  own <- bp_own_dir(bench)
  for (f in c("landscape.R", "score.R", if (methods) c("config.R", "methods.R"))) source(file.path(own, f), local = FALSE)
  invisible(bench)
}

# ---- Hashes, arguments ------------------------------------------------------

# SHA-256 of a file: digest if installed, else openssl, else the system's tool.
bp_sha256 <- function(path) {
  if (requireNamespace("digest", quietly = TRUE)) return(digest::digest(path, algo = "sha256", file = TRUE))
  if (requireNamespace("openssl", quietly = TRUE)) return(as.character(openssl::sha256(file(path))))
  tool <- if (nzchar(Sys.which("sha256sum"))) "sha256sum" else c("shasum", "-a", "256")
  out <- system2(tool[[1L]], c(tool[-1L], shQuote(path)), stdout = TRUE)
  sub(" .*", "", out[[1L]])
}

# SHA-256 of an R object by its text form (data frames and vectors only; used for the B7 frame).
bp_sha256_object <- function(x) {
  text <- paste(utils::capture.output(dput(x, control = c("keepNA", "keepInteger", "niceNames", "digits17"))), collapse = "\n")
  digest::digest(enc2utf8(text), algo = "sha256", serialize = FALSE)
}

# An argument list as one line of readable text (for people; R's parser can be one unit in the last place
# off for a double, so the text is NOT what the runner uses) and as an exact hex string of its
# serialisation (what the runner uses: bp_args_pack / bp_args_unpack, base R only).
bp_args_text <- function(args) {
  paste(deparse(args, control = c("keepNA", "keepInteger", "niceNames", "digits17"), width.cutoff = 500L), collapse = "")
}

bp_args_pack <- function(args) {
  hex <- paste(as.character(serialize(args, NULL, version = 2L, xdr = TRUE)), collapse = "")
  if (!identical(bp_args_unpack(hex), args)) stop("The argument list does not survive serialisation.", call. = FALSE)
  hex
}

bp_args_unpack <- function(hex) {
  if (is.na(hex) || !nzchar(hex)) return(list())
  n <- nchar(hex)
  unserialize(as.raw(strtoi(substring(hex, seq(1L, n - 1L, 2L), seq(2L, n, 2L)), 16L)))
}

# The key of a fit: no path anywhere in it. The arguments enter by their hash, so a changed
# argument is another key. `oracle` is the oracle marker of the row ("" or "b7").
bp_task_key <- function(dataset_id, config_id, args_hex, oracle = "") {
  paste("bp_fit", dataset_id, config_id, substr(digest::digest(enc2utf8(paste(args_hex, oracle, sep = "||")),
                                                                algo = "sha256", serialize = FALSE), 1L, 12L), sep = "|")
}

# The seed of a key, as rc_task_init() makes it (needs repro.R).
bp_task_seed <- function(key) rc_seed_of(paste("benchmark_rc", key, sep = "|"))

# Atomic write that never overwrites: the object is written to a temporary file, then hard-linked
# to `path` (fails if `path` exists), then the temporary file is removed. Falls back to
# a check-then-rename where hard links are not allowed. Returns TRUE if written, FALSE if the
# path already existed.
bp_save_new <- function(object, path) {
  dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
  tmp <- paste0(path, ".tmp", Sys.getpid())
  saveRDS(object, tmp)
  on.exit(unlink(tmp), add = TRUE)
  if (file.exists(path)) return(FALSE)
  linked <- suppressWarnings(file.link(tmp, path))
  if (linked) return(TRUE)
  if (file.exists(path)) return(FALSE)
  if (!file.rename(tmp, path)) stop("Could not write ", path, call. = FALSE)
  TRUE
}

# Peak memory of this process in MB. Linux: VmHWM from /proc (a true peak). Elsewhere: the current
# resident set from ps (a lower bound; the kind is returned too).
bp_peak_memory <- function() {
  status <- tryCatch(readLines("/proc/self/status"), error = function(e) NULL)
  if (!is.null(status)) {
    hwm <- grep("^VmHWM:", status, value = TRUE)
    if (length(hwm)) return(list(mb = as.numeric(gsub("[^0-9]", "", hwm[[1L]])) / 1024, kind = "VmHWM"))
  }
  rss <- suppressWarnings(tryCatch(as.numeric(system2("ps", c("-o", "rss=", "-p", Sys.getpid()), stdout = TRUE)), error = function(e) NA_real_))
  list(mb = rss / 1024, kind = "ps-rss-current")
}

# CPU model and host: /proc/cpuinfo on Linux, sysctl on a Mac.
bp_host_cpu_model <- function() {
  cpu <- tryCatch(sub(".*: ", "", grep("^model name", readLines("/proc/cpuinfo"), value = TRUE)[1L]), error = function(e) NA_character_)
  if (is.na(cpu)) cpu <- tryCatch(system2("sysctl", c("-n", "machdep.cpu.brand_string"), stdout = TRUE, stderr = FALSE)[[1L]],
                                  error = function(e) NA_character_, warning = function(w) NA_character_)
  cpu
}
