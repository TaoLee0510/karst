# Rscript 20_build.R NAME SOURCE [gcc]   builds package NAME from src/SOURCE into lib/ (or lib_gcc/ with g++-15 and libstdc++)
a <- commandArgs(TRUE); D <- "/Users/4482173/Documents/GitHub/karst/dev/karst_next_20261205_1433/sideline_alfak_lit4/speed"
gcc <- length(a) > 2; lib <- file.path(D, if (gcc) "lib_gcc" else "lib"); dir.create(lib, FALSE)
p <- file.path(tempdir(), a[1]); dir.create(file.path(p, "src"), recursive = TRUE); dir.create(file.path(p, "R"))
file.copy(file.path(D, "src", a[2]), file.path(p, "src/abm_alfak.cpp")); file.copy(file.path(D, "src/landscape.h"), file.path(p, "src"))
writeLines(c(paste("Package:", a[1]), "Version: 0.1.0", "Title: T", "Description: D.", "License: MIT", "Imports: Rcpp", "LinkingTo: Rcpp"), file.path(p, "DESCRIPTION"))
writeLines(c(sprintf("useDynLib(%s, .registration = TRUE)", a[1]), "importFrom(Rcpp, evalCpp)", "exportPattern(\"^rv_\")"), file.path(p, "NAMESPACE"))
writeLines("CXX_STD = CXX17", file.path(p, "src/Makevars"))
if (gcc) { mk <- tempfile(); writeLines(c("CXX17=/opt/homebrew/bin/g++-15", "CXX17FLAGS=-g -O2", "CXX17STD=-std=gnu++17",
  "SHLIB_CXX17LD=/opt/homebrew/bin/g++-15", "LDFLAGS="), mk); Sys.setenv(R_MAKEVARS_USER = mk) }
Rcpp::compileAttributes(p)
st <- system2(file.path(R.home("bin"), "R"), c("CMD", "INSTALL", "--no-docs", "--no-test-load", paste0("--library=", lib), p)); if (st) stop("build failed")
