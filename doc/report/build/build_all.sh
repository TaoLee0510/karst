#!/usr/bin/env bash
# Build the KARST report from the results of one round: summaries of KARST's own
# benchmark, every number of the page (data/data.json), then the page itself.
#
#   bash build/build_all.sh Ver2            (from doc/report)
#
# The own benchmark's held-out fits must be in data/own_<own round> (build/fetch_own.sh);
# the paper benchmark and the horizon test are read from this repository's result
# folders (benchmark/paper/results_<round>, validation/sparse_joint/salehi_horizon/results/<round>).
# KARST_ROUND names the round of the paper benchmark and the horizon test (default
# 6ae2a24); KARST_OWN_ROUND the round of KARST's own benchmark (default 6ae2a24: KARST
# 1.1.3, 100 held-out landscapes per wavelength; the page says so).
# OWN_SUMMARIES=keep uses data/own_summary.json and data/own_coverage.json as they are:
# for 500 landscapes they are made on the HPC from the round's folder
# (OWN_CORES workers; README); extract_data.R checks that they are of KARST_OWN_ROUND.
set -euo pipefail
cd "$(dirname "$0")/.."
ver="${1:?give a version, e.g. Ver2}"
shift
export KARST_ROUND="${KARST_ROUND:-6ae2a24}"
export KARST_OWN_ROUND="${KARST_OWN_ROUND:-6ae2a24}"
own="data/own_${KARST_OWN_ROUND}"
[ -d "$own" ] || { echo "missing $own: run build/fetch_own.sh first" >&2; exit 1; }
if [ "${OWN_SUMMARIES:-make}" != keep ]; then
  Rscript build/own_benchmark_summary.R "$own" data/own_summary.json
  Rscript build/own_coverage.R "$own" data/own_coverage.json
fi
Rscript build/extract_data.R
[ -d vendor/node_modules/katex ] || npm ci --prefix vendor
node build/build.js "$ver" "$@"
