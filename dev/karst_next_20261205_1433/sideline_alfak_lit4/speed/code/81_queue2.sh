#!/bin/bash
# After the full runs: unpatched snapshot cost against clones, and unpatched reference runs.
cd "$(dirname "$0")/.."
while pgrep -f "bash code/70_full.sh" >/dev/null; do sleep 3; done
Rscript code/80_big_record.R lib_gcc 35 45 55 65 70 75 > out/big_record.tsv 2>&1
Rscript code/80_big_record.R lib 65 >> out/big_record.tsv 2>&1
Rscript code/40_profile.R kprof lib_gcc MG-cont-P4-g lit3 120 > out/ref_mg_lit3.log 2>&1
Rscript code/40_profile.R kprof lib_gcc N-flat lit3 120 > out/ref_flat_lit3.log 2>&1
Rscript code/80_big_record.R lib_gcc 80 >> out/big_record.tsv 2>&1
