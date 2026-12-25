# kn_d2_lib.R -- identity of the D2 oracle build and of its patches (step D2 of karst_next; PLAN_Ver5 8.2;
# design/RECORD_SPEC.md 4: an oracle or B7b fit names its patch, its build and its frame).
#
# Pure helpers for the oracle fit plug-in (R/kn_d2_fit.R). The only files read here are code and build records inside
# the study folder: patches/ORDER.tsv, the patch files (hashed), the gate file of the identity check
# (log/gate_d2_identity.txt), and the installed karst library of the session (hashed; its DESCRIPTION through
# utils::packageDescription). No data, no result.
#
# Version 3 (2026-12-12, log/D3_D2.md re-check 1, R1): the gate check reads every gate entry by its exact name and
# refuses a gate without the line `reference_library` (kn_d2_gate_check). Version 2 is kept in log/D2_work/Ver2/R/
# (sha256 bb44b681...).
# Version 2 (2026-12-12, fix round after the D3 audit, log/D3_D2.md F3): the identity of the session's library now
# includes the gate of the identity check. Version 1 is kept in log/D2_work/Ver1/R/ (sha256 4323afe9...).
#
# Needs, loaded by R/kn_d2_plugins.R before this file: R/kn_run2_lib.R (kn_run2_sha_text) and R/kn_e2_lib.R
# (kn_e2_defect: an error of the environment fails the task, it is never a recorded outcome of the method).
#
# The patch stack (patches/ORDER.tsv, written by build/d2/edits/write_order.sh, applied by build/d2/make_src_d2.sh):
#   copied/driver_known.patch                   O-L2: argument driver_chromosomes        (driver study, unchanged)
#   copied/01_common.patch, 02_B4_..., 03_B7_.. B7b: argument initial_prior_override      ("beyond the prior", unchanged)
#   d2/04_d2_common.patch                       as_alfak(xval = FALSE) for a fit with an oracle option
#   d2/05_d2_OL1.patch                          O-L1: arguments residual_wide, residual_wide_sd
#   d2/06_d2_OL3.patch                          O-L3: argument neighbourhood_scale; the parent rule
#   d2/07_d2_OL4.patch                          O-L4: argument parent_shift
# Exact forms: patches/NOTES_D2.md.

KD2 <- list(
  version = "D2 Ver3",
  # the options of a variant, in this order everywhere (ids, hashes, records)
  options = c("O-L1", "O-L2", "O-L3", "O-L4", "B7b"),
  # the patch file that implements each option (the file whose sha256 a fit record names as its patch)
  patch_of = c(`O-L1` = "d2/05_d2_OL1.patch", `O-L2` = "copied/driver_known.patch", `O-L3` = "d2/06_d2_OL3.patch",
               `O-L4` = "d2/07_d2_OL4.patch", B7b = "copied/03_B7_initial_prior_override.patch"),
  # the argument of fit_sparse_joint() each option sets
  argument_of = c(`O-L1` = "residual_wide", `O-L2` = "driver_chromosomes", `O-L3` = "neighbourhood_scale",
                  `O-L4` = "parent_shift", B7b = "initial_prior_override"),
  build = "oracle",                                   # the KnD2Build field of the library the plug-in needs
  # the gate file of the identity check, relative to the study folder (written by hpc/d2_identity.sh on the HPC and
  # by build/d2/identity_local.sh on the Mac; D3 F2, F3): no oracle fit without a PASS for the loaded library
  gate = "log/gate_d2_identity.txt",
  build_files = c("DESCRIPTION", "R/karst.rdb", "R/karst.rdx", "libs/karst.so"),
  # O-L1: the fixed residual scale of a karyotype at the far end of a large step (log birth rate). 1 is the scale
  # driver_known.patch gives a known driver's coefficients (prior N(0, 1)); a x2 step is log 2 = 0.69.
  wide_sd = 1,
  # O-L3: the smallest residual scale given to a neighbourhood: the lower bound of the model's own fitted scales
  # (karst sparse_joint_optimise_scales: lower = log(1e-4)). A true local SD of 0 (flat landscape) takes this value.
  scale_floor = 1e-4,
  # B7b ("beyond the prior" PLAN_Ver4.md, variant table, row B7b; R/bp_variants.R bp_b7_frame, bp_b7b_frame):
  b7b_sd_present = 0.1,                               # a state present in the true population at the first time point
  b7b_sd_absent = 1,                                  # a domain state absent from it
  b7b_absent_cells = 0.5                              # mean log(0.5 x cells sampled at the first time point / true population size)
)

# The options of a variant name (D1's km_variants without "default"): "O-all" is the four prior oracles, "+B7b" adds
# the initial-state oracle. Returns a named logical vector over KD2$options. An unknown name is an error.
kn_d2_options <- function(variant) {
  stopifnot(is.character(variant), length(variant) == 1L)
  b7b <- grepl("(^|[+])B7b$", variant)
  core <- sub("[+]?B7b$", "", variant)
  on <- stats::setNames(rep(FALSE, length(KD2$options)), KD2$options)
  if (core == "O-all") on[c("O-L1", "O-L2", "O-L3", "O-L4")] <- TRUE
  else if (core %in% c("O-L1", "O-L2", "O-L3", "O-L4")) on[[core]] <- TRUE
  else if (nzchar(core)) stop("not an oracle variant: ", variant, call. = FALSE)
  on[["B7b"]] <- b7b
  if (!any(on)) stop("not an oracle variant: ", variant, call. = FALSE)
  on
}
# All variants the plug-in runs: each prior oracle and O-all, with and without B7b, and B7b alone (11).
kn_d2_variants <- function() {
  core <- c("O-L1", "O-L2", "O-L3", "O-L4", "O-all")
  c(core, paste0(core, "+B7b"), "B7b")
}

kn_d2_file_sha256 <- function(path) digest::digest(file = path, algo = "sha256")

# The patch stack as patches/ORDER.tsv lists it, every patch file hashed and compared with its row. Returns the rows
# with `ok`, and the sha256 of ORDER.tsv itself as attribute `order_sha256`.
kn_d2_order <- function(study) {
  f <- file.path(study, "patches", "ORDER.tsv")
  if (!file.exists(f)) stop("no patch order file: patches/ORDER.tsv", call. = FALSE)
  lines <- readLines(f, warn = FALSE)
  parts <- strsplit(lines, "\t", fixed = TRUE)
  head <- parts[[1L]]
  if (!identical(head[1:4], c("order", "file", "strip", "sha256"))) stop("patches/ORDER.tsv has other columns than expected", call. = FALSE)
  x <- as.data.frame(do.call(rbind, lapply(parts[-1L], function(p) p[1:4])), stringsAsFactors = FALSE)
  names(x) <- head[1:4]
  x$have <- vapply(file.path(study, "patches", x$file), function(p) if (file.exists(p)) kn_d2_file_sha256(p) else NA_character_, "")
  x$ok <- !is.na(x$have) & x$have == x$sha256
  attr(x, "order_sha256") <- kn_d2_file_sha256(f)
  x
}

# The build hash of an installed karst: sha256 over the lines "sha256  file" of its DESCRIPTION, R/karst.rdb,
# R/karst.rdx and libs/karst.so, in this order (the rule of d2_build_sha in build/d2/d2_build_common.sh).
kn_d2_build_sha256 <- function(dir = system.file(package = "karst")) {
  if (!nzchar(dir)) stop("karst is not installed in the session's libraries", call. = FALSE)
  f <- file.path(dir, KD2$build_files)
  if (!all(file.exists(f))) stop("the karst library lacks: ", paste(KD2$build_files[!file.exists(f)], collapse = ", "), call. = FALSE)
  txt <- paste0(vapply(f, kn_d2_file_sha256, ""), "  ", KD2$build_files, "\n", collapse = "")
  digest::digest(txt, algo = "sha256", serialize = FALSE)
}

# The fields build/d2/d2_build_common.sh adds to the DESCRIPTION of a D2 build (NA where the library has none).
kn_d2_build_fields <- function() {
  d <- tryCatch(utils::packageDescription("karst"), error = function(e) NULL)
  get <- function(k) if (is.null(d) || is.null(d[[k]])) NA_character_ else as.character(d[[k]])
  list(version = get("Version"), build = get("KnD2Build"), export_tree_sha256 = get("KnD2ExportTreeSha256"),
       order_sha256 = get("KnD2OrderSha256"), source_tree_sha256 = get("KnD2SourceTreeSha256"), built = get("Built"))
}

# The library hash the stage-2 runner gives a plug-in of package karst that has no rule of its own (R/kn_run2_lib.R,
# kn_run2_code_hashes): the `cmp:library_hash` of the run records of E2's karst fits. The gate file holds it for the
# reference library, so that the library the default fits loaded can be compared with the one the identity check used.
kn_d2_library_hash_e2 <- function(dir = system.file(package = "karst")) {
  f <- c(file.path(dir, "DESCRIPTION"), file.path(dir, "R", "karst.rdb"))
  if (!all(file.exists(f))) stop("no karst library at ", dir, call. = FALSE)
  kn_run2_sha_text(paste0("karst:", vapply(f, kn_d2_file_sha256, "")))
}

# The gate file of the identity check: line 1 the verdict (PASS or FAIL), then lines `key=value`.
# Returns a list: `verdict`, then one entry per key. Read an entry with kn_d2_gate_entry() or `[[` (exact name), never
# with `$`: on a list `$` also matches the start of a name, so `$reference_library` of a gate without that line gives
# the value of `reference_library_hash_e2` (D3 re-check 1, R1).
kn_d2_gate_read <- function(file) {
  if (!file.exists(file)) stop("no gate file of the identity check: ", KD2$gate, " (hpc/d2_identity.sh writes it)", call. = FALSE)
  lines <- readLines(file, warn = FALSE)
  if (!length(lines)) stop("the gate file of the identity check is empty", call. = FALSE)
  kv <- lines[-1L][grepl("=", lines[-1L], fixed = TRUE)]
  c(list(verdict = lines[[1L]]), as.list(stats::setNames(sub("^[^=]*=", "", kv), sub("=.*$", "", kv))))
}
# One entry of a gate by its exact name: NULL when the gate has no such line (or has it more than once, which the
# scripts never write: such an entry is not taken as given).
kn_d2_gate_entry <- function(g, name) {
  if (sum(names(g) == name) == 1L) g[[name, exact = TRUE]] else NULL
}
# The gate against the loaded library (D3 F2, F3; stop rule "bit identity" of PLAN_Ver5 13). Stops unless
#   * the verdict is PASS,
#   * the check had a reference library (the karst library the default fits load) with its build hash, and
#   * the gate's oracle build hash is `build_sha256`, the build hash of the library of this session.
# Returns the gate's entries and the sha256 of the gate file.
kn_d2_gate_check <- function(file, build_sha256) {
  g <- kn_d2_gate_read(file)
  hex <- function(x) is.character(x) && length(x) == 1L && grepl("^[0-9a-f]{64}$", x)
  # every entry by its exact name (R1): a missing line is NULL here, never the value of a longer name
  verdict <- kn_d2_gate_entry(g, "verdict")
  reference <- kn_d2_gate_entry(g, "reference_library")
  reference_sha <- kn_d2_gate_entry(g, "reference_build_sha256")
  oracle_sha <- kn_d2_gate_entry(g, "oracle_build_sha256")
  if (!identical(verdict, "PASS")) stop("the identity check of the D2 builds did not pass (", KD2$gate, " reads ", verdict, ")", call. = FALSE)
  if (is.null(reference) || !nzchar(reference) || identical(reference, "none") || !hex(reference_sha))
    stop("the identity check had no reference library (", KD2$gate, " has no line `reference_library` with a library, or no build hash of it): ",
         "run it with KN_D2_REF_LIB = the karst library the default fits load", call. = FALSE)
  if (!hex(oracle_sha) || !identical(oracle_sha, build_sha256))
    stop("the identity check passed for another oracle build (", KD2$gate, ": ", substr(paste0(oracle_sha, ""), 1L, 12L),
         "...) than the library of this session (", substr(build_sha256, 1L, 12L), "...)", call. = FALSE)
  c(g, list(gate_sha256 = kn_d2_file_sha256(file)))
}

# Identity of the session's karst library and of the patch files, checked once per process:
#   * the library is the D2 oracle build (KnD2Build), made from the patch stack that patches/ORDER.tsv lists now
#     (KnD2OrderSha256 = sha256 of ORDER.tsv), and every patch file has the sha256 of its row;
#   * fit_sparse_joint() has the argument of every option;
#   * the identity check passed for exactly this library, with a reference library (kn_d2_gate_check).
# A failed check is a defect of the environment (wrong library, a patch changed after the build, no passed identity
# check): the task fails, and so does the code hash of an array at its submission (the plug-in's library hash calls this).
# `gate`: the gate file (the study's own; another file only in tests).
.kn_d2_cache <- new.env(parent = emptyenv())
kn_d2_identity <- function(study = Sys.getenv("KN_STUDY"), gate = file.path(study, KD2$gate)) {
  if (!is.null(.kn_d2_cache$identity)) return(.kn_d2_cache$identity)
  ord <- kn_d2_order(study)
  if (!all(ord$ok)) kn_e2_defect(paste0("a patch file does not have the sha256 of patches/ORDER.tsv: ", paste(ord$file[!ord$ok], collapse = ", ")))
  miss <- setdiff(unname(KD2$patch_of), ord$file)
  if (length(miss)) kn_e2_defect(paste0("patches/ORDER.tsv does not list: ", paste(miss, collapse = ", ")))
  b <- kn_d2_build_fields()
  if (!identical(b$build, KD2$build)) kn_e2_defect(paste0("the oracle variants need the D2 oracle build of karst; the loaded karst has KnD2Build = ", b$build,
                                                           " (put lib_d2_oracle first in R_LIBS / KN_RUN2_LIBS)"))
  if (!identical(b$order_sha256, attr(ord, "order_sha256"))) kn_e2_defect("the loaded karst was built from another patch stack than patches/ORDER.tsv lists now (KnD2OrderSha256 differs)")
  need <- c(unname(KD2$argument_of), "residual_wide_sd")
  have <- names(formals(karst::fit_sparse_joint))
  if (!all(need %in% have)) kn_e2_defect(paste0("fit_sparse_joint() of the loaded karst lacks: ", paste(setdiff(need, have), collapse = ", ")))
  build_sha256 <- kn_d2_build_sha256()
  g <- tryCatch(kn_d2_gate_check(gate, build_sha256), error = function(e) e)
  if (inherits(g, "error")) kn_e2_defect(paste0("no oracle fit without a passed identity check: ", conditionMessage(g)))
  id <- list(order_sha256 = attr(ord, "order_sha256"), patches = stats::setNames(ord$sha256, ord$file),
             build_sha256 = build_sha256, build = b,
             # the gate's entries for the fit records: hashes and flags, no path (the reference library's path is in the gate file)
             gate = g[intersect(c("verdict", "oracle_build_sha256", "base_build_sha256", "reference_build_sha256",
                                  "reference_library_hash_e2", "reference_is_base", "time", "gate_sha256"), names(g))])
  .kn_d2_cache$identity <- id
  id
}

# The `patch_sha256` of a variant's fit record: for each of its options, in the order of KD2$options,
# "<option>:<sha256 of the option's patch file>", joined by ";". One string (the runner asks for one).
kn_d2_patch_sha256 <- function(variant, identity) {
  on <- kn_d2_options(variant)
  opt <- names(on)[on]
  paste(paste0(opt, ":", unname(identity$patches[KD2$patch_of[opt]])), collapse = ";")
}

# sha256 of a frame (a data frame of karyotype labels and numbers, or a character vector of labels): its rows sorted
# by karyotype (radix order, locale-free), numbers written with 17 significant digits. No row names, no attributes.
kn_d2_frame_sha256 <- function(frame) {
  if (is.null(frame)) return(NA_character_)
  if (is.character(frame)) return(digest::digest(paste(sort(frame, method = "radix"), collapse = "\n"), algo = "sha256", serialize = FALSE))
  stopifnot(is.data.frame(frame), "karyotype" %in% names(frame))
  o <- order(frame$karyotype, method = "radix")
  cols <- lapply(names(frame), function(k) { v <- frame[[k]][o]; if (is.numeric(v)) formatC(v, digits = 17, format = "g") else as.character(v) })
  txt <- c(paste(names(frame), collapse = "\t"), do.call(paste, c(cols, sep = "\t")))
  digest::digest(paste(txt, collapse = "\n"), algo = "sha256", serialize = FALSE)
}
