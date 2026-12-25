#!/usr/bin/env bash
# SL4: compiler, flags and Rcpp version of the image (what hpc/build_lib.sh compiles with)
#SBATCH --job-name=sl_info
source /share/lab_crd/taoli/Project/karst_dev/karst_next_20261205_1433_sideline/sl/sl_common.sh
sl_rscript -e '
cat(R.version.string, "\n"); cat("Rcpp", as.character(packageVersion("Rcpp")), " digest", as.character(packageVersion("digest")), "\n")
for (v in c("CXX17", "CXX17STD", "CXX17FLAGS", "CXXFLAGS", "CPPFLAGS", "SHLIB_CXX17LD", "LDFLAGS")) cat(v, "=", system2(file.path(R.home("bin"), "R"), c("CMD", "config", v), stdout = TRUE), "\n")
cx <- system2(file.path(R.home("bin"), "R"), c("CMD", "config", "CXX17"), stdout = TRUE)
print(system(paste(cx, "--version"), intern = TRUE)); print(Sys.info()[c("nodename", "machine")])
mk <- file.path(R.home("etc"), "Makeconf"); x <- readLines(mk); cat(grep("^(CXX17|CXX17FLAGS|CXX17STD|CXXFLAGS|CPPFLAGS|SHLIB_CXX17LD|LDFLAGS|FC|FCFLAGS) *=", x, value = TRUE), sep = "\n")
'
grep -m1 "model name" /proc/cpuinfo; grep -m1 flags /proc/cpuinfo | tr ' ' '\n' | grep -c "fma\|avx2" 
