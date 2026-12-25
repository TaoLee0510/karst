#!/bin/bash
# One process at a time: identity tests with both C++ libraries, then the full runs.
cd "$(dirname "$0")/.."
Rscript code/60_identity.R lib_gcc > out/identity_gcc.log 2>&1
Rscript code/60_identity.R lib > out/identity_clang.log 2>&1
bash code/70_full.sh > out/full.log 2>&1
