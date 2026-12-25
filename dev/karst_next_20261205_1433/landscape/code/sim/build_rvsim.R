# Build the simulators as a small R package, rvsim, installed once per
# platform, so that array tasks load it instead of compiling (hundreds of
# tasks compiling at once exhausted a node's open-file table on 2026-11-30).
#
#   Rscript sim/build_rvsim.R LIBRARY
#
# The package holds, unchanged from what sim_api.R compiles otherwise:
#   src/abm_alfak.cpp       alfakR 4ad82b0's src/abm_core.cpp with abm_alfak/extensions.patch, then abm_alfak/speed_B.patch
#   src/abm_karst.cpp       abm_karst/abm.cpp
#   src/landscape_eval.cpp  landscape/landscape_eval.cpp
#   src/landscape.h         landscape/landscape.h
# and records the sha256 of each source in inst/sources.tsv, which
# rv_load_simulators() compares with the current files before using the
# package.
args <- commandArgs(trailingOnly = TRUE)
lib <- args[[1L]]
home <- Sys.getenv("ROUND_HOME")
source(file.path(home, "sim", "sim_api.R"))
pkg <- file.path(tempdir(), "rvsim")
unlink(pkg, recursive = TRUE)
dir.create(file.path(pkg, "src"), recursive = TRUE)
dir.create(file.path(pkg, "R"))
dir.create(file.path(pkg, "inst"))
srcs <- rv_sim_sources(home, file.path(tempdir(), "rvsim_alfak"))
file.copy(srcs$abm_alfak, file.path(pkg, "src", "abm_alfak.cpp"))
file.copy(srcs$abm_karst, file.path(pkg, "src", "abm_karst.cpp"))
file.copy(srcs$landscape_eval, file.path(pkg, "src", "landscape_eval.cpp"))
file.copy(srcs$header, file.path(pkg, "src", "landscape.h"))
writeLines(c("Package: rvsim", "Version: 0.1.0", "Title: Simulators of round review_2026_12",
             "Description: alfak's and KARST's ABM simulators with the round's extensions.",
             "License: MIT", "Imports: Rcpp", "LinkingTo: Rcpp", "Encoding: UTF-8"), file.path(pkg, "DESCRIPTION"))
writeLines(c("useDynLib(rvsim, .registration = TRUE)", "importFrom(Rcpp, evalCpp)", "exportPattern(\"^rv_\")"),
           file.path(pkg, "NAMESPACE"))
writeLines("CXX_STD = CXX17", file.path(pkg, "src", "Makevars"))
utils::write.table(rv_sim_source_hashes(home), file.path(pkg, "inst", "sources.tsv"), sep = "\t",
                   quote = FALSE, row.names = FALSE)
Rcpp::compileAttributes(pkg)
dir.create(lib, recursive = TRUE, showWarnings = FALSE)
# R's file.access() may report an NFS library as not writable inside the
# image: install to local disk, then copy.
local <- file.path(tempdir(), "rvsim_lib")
dir.create(local)
status <- system2(file.path(R.home("bin"), "R"), c("CMD", "INSTALL", paste0("--library=", local), pkg))
if (status != 0) stop("R CMD INSTALL failed", call. = FALSE)
unlink(file.path(lib, "rvsim"), recursive = TRUE)
file.copy(file.path(local, "rvsim"), lib, recursive = TRUE)
library(rvsim, lib.loc = lib)
cat("rvsim installed in", lib, "; exports:", paste(sort(getNamespaceExports("rvsim")), collapse = ", "), "\n")
