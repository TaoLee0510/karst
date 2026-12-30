# boot.R -- the first lines of every R entry point of this study: source(file.path(Sys.getenv("CODE"), "R", "boot.R")); ua_acc_boot(...)
# Order (plan 1.4): the strict guard of KARST-next first, then packages, then helper files, then the split guard last; nothing is sourced after it without a new check.
# Environment: CODE, OLD, RESULTS, RUN, BASE (absolute); optional ACC_EXTRA_READ (':'-separated, read only) and RVSIM_LIB.

local({
  need <- c("CODE", "OLD", "RESULTS", "RUN", "BASE")
  v <- Sys.getenv(need)
  if (any(!nzchar(v))) stop("not set: ", paste(need[!nzchar(v)], collapse = ", "), call. = FALSE)
  if (any(!grepl("^/", v[1:4]))) stop("CODE, OLD, RESULTS and RUN must be absolute paths", call. = FALSE)
  Sys.setenv(KN_STUDY = v[["OLD"]], KN_OUT = v[["RUN"]],
             KN_EXTRA_ALLOWED = paste(c(v[["CODE"]], v[["RUN"]], strsplit(Sys.getenv("ACC_EXTRA_READ", ""), ":", fixed = TRUE)[[1L]]), collapse = ":"))
})
source(file.path(Sys.getenv("OLD"), "R", "kn_boot_guard.R"))
source(file.path(Sys.getenv("CODE"), "R", "manifest.R"))
source(file.path(Sys.getenv("CODE"), "R", "guard.R"))

# Files of the old study are read by hash: config/refs.tsv names each one with its sha256 and what it is used for.
ua_acc_refs <- function() ua_acc_read_tsv(file.path(Sys.getenv("CODE"), "config", "refs.tsv"))
ua_acc_source_old <- function(files) {
  refs <- ua_acc_refs()
  for (f in files) {
    want <- refs$sha256[refs$root == "OLD" & refs$path == f]
    if (length(want) != 1L) ua_acc_stop(paste("not a registered file of the old study:", f), "guard")
    p <- file.path(Sys.getenv("OLD"), f)
    if (!identical(ua_acc_sha256(p), want)) ua_acc_stop(paste("a file of the old study differs from its registered hash:", f))
    source(p, local = globalenv())
  }
  invisible(files)
}

# The list for the register: the original, byte for byte, then exactly ten exceptions (Tao, 2026-12-29), each a single registered file of the repository.
ua_acc_sealed_census <- function() {
  o <- file.path(KN_STUDY, "isolation", "SEALED.tsv"); f <- file.path(Sys.getenv("CODE"), "config", "SEALED_census.tsv"); r <- ua_acc_refs()
  if (!identical(ua_acc_sha256(o), r$sha256[r$root == "OLD" & r$path == "isolation/SEALED.tsv"])) ua_acc_stop("the original list of sealed roots changed", "guard")
  a <- readLines(o); b <- readLines(f); x <- strsplit(b[-seq_along(a)], "\t", fixed = TRUE)
  if (!identical(b[seq_along(a)], a) || length(x) != 10L) ua_acc_stop("the list for the register is not the original plus ten rows", "guard")
  p <- vapply(x, `[`, "", 1L); k <- vapply(x, `[`, "", 4L); ref <- file.path(Sys.getenv("ROOT"), r$path[r$root == "ROOT"])
  if (anyDuplicated(p) || !all(k == "allowed_simulation") || !all(p %in% ref) || any(dir.exists(p))) ua_acc_stop("an exception is not a single registered file", "guard")
  f
}

# The landscape code of the simulators. The coupled landscapes need the patched code and its own library; both are the ones that made the data.
ua_acc_load_sim <- function(kind) {
  d <- switch(kind, own = c("landscape/code", "lib_rvsim_kn"), coupled = c("lib_l2d_cpl_code", "lib_l2d_cpl_rvsim"), ua_acc_stop("an unknown simulator", "guard"))
  lib <- file.path(Sys.getenv("OLD"), d[2L]); if (!dir.exists(lib)) lib <- Sys.getenv("RVSIM_LIB")
  Sys.setenv(ROUND_HOME = file.path(Sys.getenv("OLD"), d[1L]), RVSIM_LIB = lib); ua_acc_source_old(file.path(d[1L], "sim", c("sim_api.R", "landscape/kn_landscape.R"))); rv_load_simulators()
  if (kind == "coupled" && !exists("rv_cpl_parts_cpp", mode = "function")) ua_acc_stop("the simulators loaded are not the coupled ones")
  kn_guard_install(sealed = file.path(KN_STUDY, "isolation", "SEALED.tsv"), allowed = KN_ALLOWED, strict = TRUE)
}

# packages: loaded before the helpers. old: files of the old study. own: files of this study's R folder. writes: the parts of the run this process may write.
# sim: "own" or "coupled" loads the simulator code and library of that data root (truth tasks only).
# census: TRUE only for the landscape register, which may also read the ten code files of config/SEALED_census.tsv.
ua_acc_boot <- function(packages = character(0), old = character(0), own = character(0), writes = NULL, split = TRUE, census = FALSE, sim = NULL) {
  ua_acc_set_run(Sys.getenv("RUN"), Sys.getenv("RESULTS"), Sys.getenv("CODE"), Sys.getenv("OLD"), Sys.getenv("BASE"))
  if (!is.null(writes)) ua_acc_narrow_writes(writes)
  for (p in packages) if (!requireNamespace(p, quietly = TRUE)) ua_acc_stop(paste("package not available:", p), "missing_input")
  kn_guard_install(sealed = if (census) ua_acc_sealed_census() else file.path(KN_STUDY, "isolation", "SEALED.tsv"), allowed = KN_ALLOWED, strict = TRUE)
  if (!is.null(sim)) ua_acc_load_sim(sim)
  if (length(old)) ua_acc_source_old(old)
  for (f in own) source(file.path(Sys.getenv("CODE"), "R", f), local = globalenv())
  if (split) { source(file.path(KN_STUDY, "R", "kn_split_guard.R"), local = globalenv()); kn_split_guard_start() }
  invisible(TRUE)
}
# Runs an entry point: the exit code tells a defect (1), a missing input (3), a resource (4) and a guard refusal (5) apart.
ua_acc_main <- function(expr) {
  r <- tryCatch({ force(expr); NULL }, error = function(e) e)
  if (is.null(r)) return(invisible(0L))
  code <- if (inherits(r, c("kn_sealed_split_read", "kn_sealed_read", "kn_outside_allowed_read"))) 5L else if (!is.null(r$exit)) as.integer(r$exit) else
    if (grepl("cannot allocate|out of memory|std::bad_alloc", conditionMessage(r), ignore.case = TRUE)) 4L else 1L
  # a refusal never prints the name it refused: the name of a sealed set is not for the reader either
  message(if (code == 5L && !inherits(r, "ua_acc_error")) paste0("GUARD REFUSAL (", class(r)[1L], "); the name is withheld") else conditionMessage(r))
  quit(status = code)
}
