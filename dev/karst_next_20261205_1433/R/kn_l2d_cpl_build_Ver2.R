# L2d, stage C, step C.3: build the patched simulators and landscape library in folders of their own.
# Ver2 of R/kn_l2d_cpl_build.R (fix round L2D_C.6afix of audit L2D_C.6a; the first version is unchanged). Changed lines carry `L2D_C.6afix`: (1) every destination is made ABSOLUTE
# before anything is created or any working folder is changed (finding 1: a relative folder name of the job script reached utils::tar() after setwd() and the build died on RED); (2) a folder   # L2D_C.6afix
# of a failed build is removed, so a rerun is possible, and the failure is named; (3) the third mode `--measure`: the measure kernel of 2.2 is compiled ONCE here, as the package cplmeasure   # L2D_C.6afix
# in a folder of its own (finding 5), with its hash in that folder's BUILD.tsv.   # L2D_C.6afix
#
#   Rscript R/kn_l2d_cpl_build_Ver2.R [--reference] CODE_DEST LIB_DEST   # L2D_C.6afix
#   Rscript R/kn_l2d_cpl_build_Ver2.R --measure MEASURE_DEST   # L2D_C.6afix
#
#   --reference  the same build WITHOUT the patch: the study's own code and simulators, built by the same builder into
#                folders of their own (lib_l2d_cpl_ref_*). It is the reference side of the old-path gate (R/kn_l2d_cpl_gate_old.R);
#                the study's own library is never touched.
#   --measure    # L2D_C.6afix  build R/kn_l2d_cpl_measure.cpp once into the installed package `cplmeasure` in MEASURE_DEST (lib_l2d_cpl_measure); the qualification tasks and the tables job load it
#   CODE_DEST  new folder (lib_l2d_cpl_code): the study's landscape code copied and patched (R/kn_l2d_cpl_patch_lib.R)
#   LIB_DEST   new folder (lib_l2d_cpl_rvsim): the installed library `rvsim`, built from CODE_DEST with the study's own
#              builder (landscape/code/build_lib.R LIB HOME), so that rv_load_simulators() can check the library against
#              the sources of CODE_DEST (inst/sources.tsv)
# Refuses to overwrite either folder. Writes CODE_DEST/BUILD.tsv (sha256 of the patch, the code copy's tables, the
# library's sources.tsv and this script). Never touches the study's own library or landscape code.
# The patch adds the family and nothing else is changed; the old-path gates (R/kn_l2d_cpl_gate_old.R) test that.
# A folder that this run created and that is not complete when the run ends is removed (message "removed the partial folder"); a folder that existed at the start is never touched.   # L2D_C.6afix
args <- commandArgs(trailingOnly = TRUE)
reference <- "--reference" %in% args
measure <- "--measure" %in% args   # L2D_C.6afix
args <- setdiff(args, c("--reference", "--measure"))   # L2D_C.6afix
if (reference && measure) stop("--reference and --measure do not go together", call. = FALSE)   # L2D_C.6afix
if (length(args) != (if (measure) 1L else 2L)) stop("usage: Rscript R/kn_l2d_cpl_build_Ver2.R [--reference] CODE_DEST LIB_DEST | --measure MEASURE_DEST", call. = FALSE)   # L2D_C.6afix
study <- Sys.getenv("KN_STUDY", "")
if (!nzchar(study)) stop("Set KN_STUDY to the study folder.", call. = FALSE)
study <- normalizePath(study, mustWork = TRUE)
# an absolute path for a folder that may not exist yet: normalizePath() leaves such a path as it is (relative), and kn_cpl_make_code() changes the working folder   # L2D_C.6afix
kn_cpl_abs_dest <- function(p) {   # L2D_C.6afix
  if (!nzchar(p)) stop("an empty destination", call. = FALSE)   # L2D_C.6afix
  p <- sub("/+$", "", p)   # L2D_C.6afix
  if (!startsWith(p, "/")) p <- file.path(normalizePath(getwd(), mustWork = TRUE), p)   # L2D_C.6afix
  file.path(normalizePath(dirname(p), mustWork = FALSE), basename(p))   # L2D_C.6afix
}   # L2D_C.6afix
dests <- vapply(args, kn_cpl_abs_dest, "", USE.NAMES = FALSE)   # L2D_C.6afix
code_dest <- dests[[1L]]; lib_dest <- if (measure) NA_character_ else dests[[2L]]   # L2D_C.6afix
for (d in dests[!is.na(dests)]) if (file.exists(d)) stop("Refusing to overwrite: ", d, " exists.", call. = FALSE)   # L2D_C.6afix
source(file.path(study, "R", "kn_l2d_cpl_patch_lib.R"))
# the work is one function (body not indented, as in the first version): an error anywhere takes this run's own folders away, because a top-level on.exit() does nothing in a script   # L2D_C.6afix
complete <- FALSE   # L2D_C.6afix
kn_cpl_build_run <- function() {   # L2D_C.6afix

if (measure) {   # L2D_C.6afix
  # ---- the measure kernel as a package, built once (the pattern of landscape/code/sim/build_rvsim.R) ----   # L2D_C.6afix
  src_cpp <- file.path(study, "R", "kn_l2d_cpl_measure.cpp")   # L2D_C.6afix
  pkg <- file.path(tempdir(), "cplmeasure"); unlink(pkg, recursive = TRUE)   # L2D_C.6afix
  dir.create(file.path(pkg, "src"), recursive = TRUE)   # L2D_C.6afix
  file.copy(src_cpp, file.path(pkg, "src", "kn_l2d_cpl_measure.cpp"))   # L2D_C.6afix
  writeLines(c("Package: cplmeasure", "Version: 0.1.0", "Title: The coupling measure of stage C of line L2d", "Description: The sums of design note D2d_COUPLING_r2 2.2.",   # L2D_C.6afix
               "License: MIT", "Imports: Rcpp", "LinkingTo: Rcpp", "Encoding: UTF-8"), file.path(pkg, "DESCRIPTION"))   # L2D_C.6afix
  writeLines(c("useDynLib(cplmeasure, .registration = TRUE)", "importFrom(Rcpp, evalCpp)", "exportPattern(\"^kn_cpl_\")"), file.path(pkg, "NAMESPACE"))   # L2D_C.6afix
  writeLines("CXX_STD = CXX17", file.path(pkg, "src", "Makevars"))   # L2D_C.6afix
  Rcpp::compileAttributes(pkg)   # L2D_C.6afix
  # R's file.access() may report an NFS library as not writable inside the image: install to local disk, then copy (as build_rvsim.R)   # L2D_C.6afix
  local <- file.path(tempdir(), "cplmeasure_lib"); dir.create(local)   # L2D_C.6afix
  status <- system2(file.path(R.home("bin"), "R"), c("CMD", "INSTALL", paste0("--library=", shQuote(local)), shQuote(pkg)))   # L2D_C.6afix
  if (!identical(status, 0L)) stop("R CMD INSTALL of cplmeasure failed (exit ", status, ").", call. = FALSE)   # L2D_C.6afix
  dir.create(code_dest, recursive = TRUE)   # L2D_C.6afix
  if (!all(file.copy(file.path(local, "cplmeasure"), code_dest, recursive = TRUE))) stop("Copy of the installed package failed.", call. = FALSE)   # L2D_C.6afix
  ns <- loadNamespace("cplmeasure", lib.loc = code_dest)   # L2D_C.6afix
  if (!"kn_cpl_sums_cpp" %in% getNamespaceExports(ns)) stop("The built package lacks kn_cpl_sums_cpp.", call. = FALSE)   # L2D_C.6afix
  so <- list.files(file.path(code_dest, "cplmeasure", "libs"), pattern = "\\.(so|dylib)$", full.names = TRUE)   # L2D_C.6afix
  if (length(so) != 1L) stop("Expected one shared library in the installed package.", call. = FALSE)   # L2D_C.6afix
  b <- data.frame(item = c("R/kn_l2d_cpl_measure.cpp", "R/kn_l2d_cpl_build_Ver2.R", "installed shared library"),   # L2D_C.6afix
                  path = c("R/kn_l2d_cpl_measure.cpp", "R/kn_l2d_cpl_build_Ver2.R", file.path("cplmeasure", "libs", basename(so))), stringsAsFactors = FALSE)   # L2D_C.6afix
  b$sha256 <- kn_cpl_sha256_file(c(src_cpp, file.path(study, "R", "kn_l2d_cpl_build_Ver2.R"), so))   # L2D_C.6afix
  utils::write.table(b, file.path(code_dest, "BUILD.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)   # L2D_C.6afix
  print(b)   # L2D_C.6afix
  complete <<- TRUE   # L2D_C.6afix
  cat("measure kernel built:", code_dest, "\nbuild done\n")   # L2D_C.6afix
  return(invisible(TRUE))   # L2D_C.6afix
}   # L2D_C.6afix
   # L2D_C.6afix
made <- kn_cpl_make_code(code_dest, study = study, patch_file = if (reference) NULL else file.path(study, "R", "kn_l2d_cpl_landscape.patch"))
cat("code copy written:", code_dest, if (reference) "(reference: no patch)" else "(patched)", "\n")
if (!reference) print(made$patched)

# the study's own builder, run in a fresh process with the copy as ROUND_HOME (build_lib.R: LIBRARY HOME)
builder <- file.path(study, "landscape", "code", "build_lib.R")
env <- c(paste0("KN_STUDY=", study), paste0("KN_ALLOW=", paste(c(code_dest, dirname(lib_dest)), collapse = ":")))
status <- system2(file.path(R.home("bin"), "Rscript"), c(shQuote(builder), shQuote(lib_dest), shQuote(code_dest)), env = env)
if (!identical(status, 0L)) stop("The library build failed (exit ", status, ").", call. = FALSE)

ns <- loadNamespace("rvsim", lib.loc = lib_dest)
need <- c(if (!reference) "rv_cpl_parts_cpp", "rv_landscape_fitness_cpp", "rv_landscape_parts_cpp", "rv_landscape_viable_cpp", "rv_abm_alfak_cpp", "rv_abm_karst_cpp")
miss <- setdiff(need, getNamespaceExports(ns))
if (length(miss)) stop("The built library lacks: ", paste(miss, collapse = ", "), call. = FALSE)
if (reference && "rv_cpl_parts_cpp" %in% getNamespaceExports(ns)) stop("The reference library must not hold the new function.", call. = FALSE)
cat("library built:", lib_dest, "; exports checked:", paste(need, collapse = ", "), "\n")

src_tsv <- file.path(lib_dest, "rvsim", "sources.tsv")
b <- data.frame(item = c("patch", "R/kn_l2d_cpl_patch_lib.R", "R/kn_l2d_cpl_build_Ver2.R", "SOURCES_ORIGINAL.tsv", "SOURCES_PATCHED.tsv", "library sources.tsv"),   # L2D_C.6afix
                path = c("R/kn_l2d_cpl_landscape.patch", "R/kn_l2d_cpl_patch_lib.R", "R/kn_l2d_cpl_build_Ver2.R",   # L2D_C.6afix
                         file.path(code_dest, "SOURCES_ORIGINAL.tsv"), file.path(code_dest, "SOURCES_PATCHED.tsv"), src_tsv),
                stringsAsFactors = FALSE)
if (reference) b <- b[!b$item %in% c("patch", "SOURCES_PATCHED.tsv"), , drop = FALSE]
b$sha256 <- kn_cpl_sha256_file(ifelse(startsWith(b$path, "/"), b$path, file.path(study, b$path)))
b$path <- ifelse(startsWith(b$path, "/"), basename(b$path), b$path)
utils::write.table(b, file.path(code_dest, "BUILD.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
print(b)
complete <<- TRUE   # L2D_C.6afix
cat("build done\n")
invisible(TRUE)   # L2D_C.6afix
}   # L2D_C.6afix
ok <- tryCatch(kn_cpl_build_run(), error = function(e) { cat("ERROR: ", conditionMessage(e), "\n", sep = ""); FALSE })   # L2D_C.6afix
if (!isTRUE(ok) || !complete) {   # L2D_C.6afix  a failed build leaves no folder behind, so a rerun is possible
  for (d in dests) if (file.exists(d)) { unlink(d, recursive = TRUE); cat("removed the partial folder of a failed build:", d, "\n") }   # L2D_C.6afix
  quit(save = "no", status = 1L)   # L2D_C.6afix
}   # L2D_C.6afix
