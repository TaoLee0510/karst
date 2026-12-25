# kn_task_common.R -- first lines of every C5b task script (and of the tools that run the simulators).
#
#   source(<this file>)   after nothing else: it installs the strict guard first, then loads the study's own
#                         simulator library and landscape code.
#
# Environment (all optional on the Mac; env.sh sets them on the HPC):
#   KN_STUDY      the study folder (default: the parent of this file's folder)
#   KN_OUT        the results root (default: <study>/results_local)
#   RVSIM_LIB     the study's rvsim library (default: <study>/build/lib_rvsim_kn)
#   KN_EXTRA_ALLOWED  further read roots, separated by ':' (the replay gate and the K1 compare)
# Reads nothing but the study folder, the results root, the library and the R installation.
source(file.path(if (nzchar(Sys.getenv("KN_STUDY", ""))) Sys.getenv("KN_STUDY") else normalizePath("."), "R", "kn_boot_guard.R"))   # KN_STUDY: set by the calling script, else the cwd
dir.create(KN_OUT, recursive = TRUE, showWarnings = FALSE); KN_OUT <- normalizePath(KN_OUT); Sys.setenv(KN_OUT = KN_OUT)
KN_ALLOWED[2L] <- KN_OUT
KN_CODE <- file.path(KN_STUDY, "landscape", "code")
Sys.setenv(ROUND_HOME = KN_CODE)
kn_guard_install(sealed = file.path(KN_STUDY, "isolation", "SEALED.tsv"), allowed = KN_ALLOWED, strict = TRUE)
source(file.path(KN_CODE, "sim", "sim_api.R"))
source(file.path(KN_CODE, "sim", "landscape", "kn_landscape.R"))
source(file.path(KN_STUDY, "R", "kn_tables_lib.R"))
source(file.path(KN_STUDY, "R", "kn_build.R"))
rv_load_simulators()
kn_guard_install(sealed = file.path(KN_STUDY, "isolation", "SEALED.tsv"), allowed = KN_ALLOWED, strict = TRUE)  # again, after the packages are loaded

# atomic write of a file through a temporary name in the same folder; stops if the rename fails
kn_atomic_rds <- function(x, file) {
  dir.create(dirname(file), recursive = TRUE, showWarnings = FALSE)
  tmp <- paste0(file, ".tmp", Sys.getpid())
  saveRDS(x, tmp)
  if (!file.rename(tmp, file)) stop("could not write ", file, call. = FALSE)
  invisible(file)
}
# ---- code hash and run records (B3, M3, M7) --------------------------------------------------------------
# The files whose content decides a result: the calling task script, the study's R helpers, the guard, the three R files
# and the sources of the simulators, and the parameter files of the K and S families. One row per file in the run record.
kn_code_files <- function(script = NA_character_) {
  f <- c(if (!is.na(script)) script,
         file.path(KN_STUDY, "R", c("kn_tables_lib.R", "kn_build.R", "kn_task_common.R", "kn_boot_guard.R", "kn_guard.R")),
         file.path(KN_CODE, "sim", c("sim_api.R", "landscape/kn_landscape.R", "landscape/landscape.R", "landscape/landscape.h",
                                     "landscape/landscape_eval.cpp", "abm_karst/abm.cpp", "abm_alfak/extensions.patch",
                                     if (file.exists(file.path(KN_CODE, "sim", "abm_alfak", "speed_B.patch"))) "abm_alfak/speed_B.patch")),   # side line (SL4)
         file.path(KN_CODE, "expansion", "families", "params", c("nk.tsv", "subunit.tsv")))
  stopifnot(all(file.exists(f)))
  data.frame(file = sub(paste0("^", KN_STUDY, "/"), "", normalizePath(f)), sha256 = kt_sha256(f), stringsAsFactors = FALSE)
}
kn_code_hash <- function(script = NA_character_) digest::digest(paste(kn_code_files(script)$sha256, collapse = ""), algo = "sha256", serialize = FALSE)

# Rows of a run record. Items that start with "cmp:" are compared with an existing record; the others are information.
kn_run_info <- function(task_id, seed, script, inputs = character(0), extra = list()) {
  src <- tryCatch(utils::read.delim(file.path(Sys.getenv("RVSIM_LIB"), "rvsim", "sources.tsv"), stringsAsFactors = FALSE),
                  error = function(e) stop("cannot read the rvsim library's sources.tsv in ", Sys.getenv("RVSIM_LIB"), call. = FALSE))
  cf <- kn_code_files(script)
  cmp <- c("cmp:code_hash" = kn_code_hash(script), stats::setNames(cf$sha256, paste0("cmp:code_file:", cf$file)),
           stats::setNames(src$md5, paste0("cmp:rvsim_source:", src$file)),
           if (length(inputs)) stats::setNames(kt_sha256(inputs), paste0("cmp:input_sha256:", sub(paste0("^", KN_STUDY, "/"), "", inputs))),
           if (length(extra)) stats::setNames(vapply(extra, function(v) paste(v, collapse = ","), ""), paste0("cmp:", names(extra))))
  info <- c(task_id = task_id, seed = as.character(seed), R = R.version.string, node = Sys.info()[["nodename"]],
            started = format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z"), slurm_job = Sys.getenv("SLURM_JOB_ID"),
            slurm_array_job = Sys.getenv("SLURM_ARRAY_JOB_ID"), slurm_array_task = Sys.getenv("SLURM_ARRAY_TASK_ID"),
            sif_sha256 = Sys.getenv("KN_SIF_SHA256"), rvsim_lib = Sys.getenv("RVSIM_LIB"),
            patch_sha256 = { pf <- file.path(KN_CODE, "sim", "abm_alfak", "speed_B.patch"); if (file.exists(pf)) kt_sha256(pf) else "none" })   # side line (SL4): the fast simulator's patch
  data.frame(item = c(names(info), names(cmp)), value = c(unname(info), unname(cmp)), stringsAsFactors = FALSE)
}
# Protocol of one attempt. Files: <out> (result), <out>.run.tsv (record of a COMPLETED task), <out>.run.tsv.started (record of an attempt).
#   - a result with a completed record: its "cmp:" items must equal the current ones, else the task stops naming the items
#     (never a silent keep of an old file); equal -> "exists" (the caller reports it and ends with status 0);
#   - anything else (a started record, a record without a result, a result without a record) is an earlier attempt that
#     died or was killed (out of memory, NODE_FAIL requeue, retry): the files are moved aside to <file>.died.<job or time>
#     and the task runs again. fresh = TRUE (replay): an existing result stops.
#   - KN_CODE_HASH (set by hpc/submit.sh for the whole array): the task's hash must equal it.
kn_run_begin <- function(out, info, fresh = FALSE) {
  rec <- paste0(out, ".run.tsv"); st <- paste0(out, ".run.tsv.started")
  want <- Sys.getenv("KN_CODE_HASH", "")
  have <- info$value[info$item == "cmp:code_hash"]
  if (nzchar(want) && !identical(want, have)) stop("the task's code hash ", have, " differs from the array's ", want, " (a file changed during the array)", call. = FALSE)
  if (file.exists(out) && file.exists(rec)) {
    if (fresh) stop("a replica exists (the replay needs a fresh root): ", out, call. = FALSE)
    old <- utils::read.delim(rec, stringsAsFactors = FALSE)
    a <- old[startsWith(old$item, "cmp:"), ]; b <- info[startsWith(info$item, "cmp:"), ]
    m <- merge(a, b, by = "item", all = TRUE, suffixes = c(".old", ".new"))
    bad <- m$item[is.na(m$value.old) | is.na(m$value.new) | m$value.old != m$value.new]
    if (length(bad) && Sys.getenv("KN_SUPERSEDE") == "1") {   # a rerun after a T0 change or a freeze (hpc/submit.sh --supersede): keep the old files
      tag <- format(Sys.time(), "%Y%m%dT%H%M%S"); for (f in c(out, rec)) file.rename(f, paste0(f, ".superseded.", tag))
      message("superseded an existing result (", length(bad), " item(s) differ, e.g. ", paste(utils::head(bad, 3L), collapse = ", "), ")")
      info <- rbind(info, data.frame(item = "superseded", value = paste(bad, collapse = ",")))
      kt_write_tsv(info, st); return("run")
    }
    if (length(bad)) stop("an existing result does not match the current task (", length(bad), " item(s) differ: ",
                          paste(utils::head(bad, 6L), collapse = ", "), "). Not kept silently; look at the cause.", call. = FALSE)
    return("exists")
  }
  tag <- if (nzchar(Sys.getenv("SLURM_JOB_ID"))) Sys.getenv("SLURM_JOB_ID") else format(Sys.time(), "%Y%m%dT%H%M%S")
  moved <- character(0)
  for (f in c(out, rec, st)) if (file.exists(f)) {
    to <- paste0(f, ".died.", tag); k <- 1L
    while (file.exists(to)) { to <- paste0(f, ".died.", tag, ".", k); k <- k + 1L }
    if (!file.rename(f, to)) stop("could not move aside ", f, call. = FALSE)
    moved <- c(moved, basename(to))
  }
  if (length(moved)) message("moved aside an earlier attempt: ", paste(moved, collapse = ", "))
  info <- rbind(info, data.frame(item = "moved_aside", value = paste(moved, collapse = ","), stringsAsFactors = FALSE))
  kt_write_tsv(info, st)
  "run"
}
kn_run_complete <- function(out) {
  st <- paste0(out, ".run.tsv.started")
  x <- utils::read.delim(st, stringsAsFactors = FALSE)
  x <- rbind(x, data.frame(item = "finished", value = format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z")))
  kt_write_tsv(x, st)
  if (!file.rename(st, paste0(out, ".run.tsv"))) stop("could not complete the run record of ", out, call. = FALSE)
}
kn_peak_memory_mb <- function() {   # VmHWM on Linux (the peak); on the Mac the current resident size (no peak is available)
  if (file.exists("/proc/self/status"))
    return(tryCatch(as.numeric(sub("[^0-9]*([0-9]+).*", "\\1", grep("VmHWM", readLines("/proc/self/status"), value = TRUE))) / 1024, error = function(e) NA_real_))
  tryCatch(as.numeric(system2("ps", c("-o", "rss=", "-p", Sys.getpid()), stdout = TRUE)) / 1024, error = function(e) NA_real_, warning = function(w) NA_real_)
}
