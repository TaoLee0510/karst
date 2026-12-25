#!/bin/bash
# Runs the checks K1-K6 of package C2 one after another (one R process at a time).
# Builds first: Rscript ../code/build_lib.R (new) and ../code/build_lib.R <build>/lib_rvsim_old ../code/orig (old).
set -u
cd "$(dirname "$0")"
export KN_STUDY="$(cd ../.. && pwd)"
for s in "K1_part.R old" "K1_part.R new" K1.R K2.R K2_examples.R K3.R K4.R K5.R K6.R; do
  echo "== $s"; Rscript $s 2>&1 | tail -3
done
