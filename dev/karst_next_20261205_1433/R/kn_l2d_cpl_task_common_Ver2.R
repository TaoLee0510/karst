# kn_l2d_cpl_task_common_Ver2.R -- marked copy of R/kn_task_common.R (sha256 e4088a28b88e92181dd8a08ea492d54c7694a1ba4638b0910504aebe44591c2c) for stage C of line L2d   # [L2D_C.4] L2D_C.6afix
# (step C.4; design/D2d_COUPLING_r2.md 15.5; PLAN_L2d_AMENDMENT_3_r3.md 13). The original is unchanged. It differs from the original ONLY where a line carries the marker   # [L2D_C.4] L2D_C.6afix
# `[L2D_C.4]`: (1) the landscape code that is sourced is the PATCHED copy lib_l2d_cpl_code (R/kn_l2d_cpl_landscape.patch), not landscape/code, and the simulator library
# must be the one built from it (lib_l2d_cpl_rvsim); both are recorded by folder name; (2) the code hash and the run records name the patched copy's files and the files of   # [L2D_C.4] L2D_C.6afix
# stage C. Setup order, guard and every function are the original's.   # [L2D_C.4] L2D_C.6afix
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
KN_CODE <- Sys.getenv("KN_CPL_CODE", file.path(KN_STUDY, "lib_l2d_cpl_code"))   # [L2D_C.4] the patched copy of landscape/code (hpc/l2d_cpl_build_Ver3.sh), never landscape/code itself   # L2D_C.6afix
if (!dir.exists(KN_CODE) || !file.exists(file.path(KN_CODE, "BUILD.tsv"))) stop("kn_l2d_cpl_task_common: the patched landscape code is missing or has no BUILD.tsv: ", KN_CODE, call. = FALSE)   # [L2D_C.4]
KN_CODE <- normalizePath(KN_CODE)   # [L2D_C.4]
if (basename(KN_CODE) != "lib_l2d_cpl_code" || basename(Sys.getenv("RVSIM_LIB")) != "lib_l2d_cpl_rvsim")   # [L2D_C.4] L2D_C.6afix
  stop("kn_l2d_cpl_task_common: stage C runs the patched code (folder lib_l2d_cpl_code) with its own library (folder lib_l2d_cpl_rvsim), not ", KN_CODE, " with ", Sys.getenv("RVSIM_LIB"), call. = FALSE)   # [L2D_C.4]
Sys.setenv(ROUND_HOME = KN_CODE)
kn_guard_install(sealed = file.path(KN_STUDY, "isolation", "SEALED.tsv"), allowed = KN_ALLOWED, strict = TRUE)
source(file.path(KN_CODE, "sim", "sim_api.R"))
source(file.path(KN_CODE, "sim", "landscape", "kn_landscape.R"))
source(file.path(KN_STUDY, "R", "kn_tables_lib.R"))
source(file.path(KN_STUDY, "R", "kn_tables_v4.R"))   # DESIGN 4.1 functions (the rate draw, the version-4 populations, the active set); added beside kn_tables_lib.R, which a pilot manifest hashes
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
# ---- truth validity of a population (DESIGN 11, Part 1, version 4.1) ----------------------------------------------------
# snaps: the population's snapshots (named cell counts by record day, in day order); fit_of: labels -> fitness (the population task's own).
# Per record day: phi_1pct = KT$dt x the largest fitness among the karyotypes that held at least 1% of the cells on this or an earlier record day
# (NA while no karyotype has, and on a day without cells); phi_all = KT$dt x the largest fitness among the clones present; share_phi_gt1 = the share of the cells on this day in
# karyotypes with KT$dt x fitness > 1. The bound is on the division probability, before ABM-alfak's extra loss: no factor 1 - beta. A day without cells gives NA.
kn_validity_columns <- function(snaps, fit_of, dt = KT$dt) {
  run_max <- NA_real_   # the largest fitness among the karyotypes that held 1% on this or an earlier day (fitness is a pure function of the karyotype: the running maximum of the daily maxima)
  rows <- lapply(snaps, function(pop) {
    if (!length(pop) || sum(pop) <= 0) return(data.frame(phi_1pct = NA_real_, phi_all = NA_real_, share_phi_gt1 = NA_real_))
    p <- pop / sum(pop); f <- fit_of(names(pop))
    big <- p >= 0.01
    if (any(big)) run_max <<- max(c(run_max, f[big]), na.rm = TRUE)
    data.frame(phi_1pct = if (is.na(run_max)) NA_real_ else dt * run_max, phi_all = dt * max(f), share_phi_gt1 = sum(p[!is.na(f) & dt * f > 1]))
  })
  do.call(rbind, rows)
}
# The first record day on which the population is truth-invalid: phi_1pct > 1, or at least 1% of the cells are in karyotypes with KT$dt x fitness > 1
# (the second condition contains the first, so the day can only be the same or earlier). NA when there is none.
kn_first_invalid_day <- function(timeline, share_limit = 0.01) {
  bad <- (!is.na(timeline$phi_1pct) & timeline$phi_1pct > 1) | (!is.na(timeline$share_phi_gt1) & timeline$share_phi_gt1 >= share_limit)
  if (any(bad)) timeline$day[which(bad)[1L]] else NA_real_
}
# ---- code hash and run records (B3, M3, M7) --------------------------------------------------------------
# The files whose content decides a result: the calling task script, the study's R helpers, the guard, the three R files
# and the sources of the simulators, and the parameter files of the K and S families. One row per file in the run record.
kn_code_files <- function(script = NA_character_) {
  f <- c(if (!is.na(script)) script,
         file.path(KN_STUDY, "R", c("kn_tables_lib.R", "kn_tables_v4.R", "kn_build.R", "kn_l2d_cpl_task_common_Ver2.R", "kn_boot_guard.R", "kn_guard.R",   # [L2D_C.4] kn_l2d_cpl_task_common_Ver2.R in place of kn_task_common.R   # L2D_C.6afix
                                    "kn_l2d_cpl_landscape.R", "kn_l2d_cpl_patch_lib.R", "kn_l2d_cpl_tables_Ver2.R")), file.path(KN_CODE, "BUILD.tsv"),   # [L2D_C.4] the constructor, the patch applier, the tables file, the build record   # L2D_C.6afix
         file.path(KN_CODE, "sim", c("sim_api.R", "landscape/kn_landscape.R", "landscape/landscape.R", "landscape/landscape.h",
                                     "landscape/landscape_eval.cpp", "abm_karst/abm.cpp", "abm_alfak/extensions.patch",
                                     "abm_alfak/speed_B.patch")),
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
            patch_sha256 = kt_sha256(file.path(KN_CODE, "sim", "abm_alfak", "speed_B.patch")))   # the fast ABM-alfak simulator's patch (same item name as the side line's records)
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
